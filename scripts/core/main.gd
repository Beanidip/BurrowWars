extends Node
## Application root: owns scene transitions between the menu and a session,
## and between rounds of an online game. Started with `-- --server` it runs a
## headless dedicated server instead (see DedicatedServer).

var menu: MainMenu
var session: GameSession
var dedicated: DedicatedServer
var _last_settings: Dictionary = {}
var _pending: Dictionary = {}    # the match a hosted lobby is waiting to start
var _cover: LoadingScreen        # the loading screen while a session is being built
var _launches := 0               # a newer launch supersedes one still loading


func _ready() -> void:
	Log.info("Burrow Wars %s on Godot %s" % [
		ProjectSettings.get_setting("application/config/version"), Engine.get_version_info()["string"]])
	Net.joined.connect(_on_joined)
	Net.join_failed.connect(_on_net_problem)
	Net.disconnected.connect(_on_net_problem)
	SteamLink.invite_accepted.connect(_on_steam_invite)
	SteamLink.lobby_ready.connect(_on_steam_lobby)
	SteamLink.lobby_failed.connect(_on_steam_failed)
	var args := DedicatedServer.parse_args()
	if args.has("server"):
		dedicated = DedicatedServer.new()
		dedicated.options = args
		add_child(dedicated)
		return
	if ShaderProbe.wanted():   # (-- --shader-probe: time each shader's compile, then quit)
		add_child(ShaderProbe.new())
		return
	var bench := VisualBench.cmdline()
	if not bench.is_empty():   # (-- --bench: the visual benchmark, then quit)
		bench["quit"] = true
		_bench_opts = bench
		start_match(VisualBench.match_settings(String(bench.get("map", ""))))
		return
	show_menu()
	var invited := SteamLink.launch_lobby()   # (Steam started the game for an accepted invite)
	if invited != 0:
		_on_steam_invite(invited)


var _bench_opts: Dictionary = {}


func _exit_tree() -> void:
	# The game is closing: let go of the shared texture and map caches, so the
	# engine shuts down cleanly instead of reporting them as leaked.
	RatSprite.clear_caches()
	Icons.clear_cache()
	FxSprite.clear_cache()
	BlockTextures.clear_cache()
	UiKit.clear_cache()
	MapGenerator.clear_cache()


func show_menu(message := "") -> void:
	_clear()
	if Net.is_online():
		Net.close()
	Sfx.title_theme()
	menu = MainMenu.new()
	menu.start_requested.connect(start_match)
	add_child(menu)
	if message != "":
		menu.show_message(message)


static func open_net(settings: Dictionary) -> String:
	## Hosting opens the server; a match on your own closes whatever was open.
	## "" or why not.
	if String(settings.get("net", "")) != "host":
		Net.close()   # (a join given up on, through Steam too, still trying: its answer would end this match, or replace it)
		return ""
	if Net.role == Net.Role.SERVER:
		return ""
	return Net.host(int(settings.get("port", Net.DEFAULT_PORT)), {"transport": "steam"} if bool(settings.get("steam", false)) else {})


func start_match(settings: Dictionary) -> void:
	var err := open_net(settings)
	if err != "":
		show_menu(err)
		return
	_last_settings = settings
	if String(settings.get("net", "")) == "host" and bool(settings.get("lobby", false)):
		# everyone gathers in the playground until the host starts the match
		_pending = settings
		_launch(Match.lobby_settings(settings))
	else:
		_pending = {}
		_launch(settings)


func _launch(settings: Dictionary) -> void:
	## Put up the loading screen, generate the map on a worker thread (so the
	## cheese keeps spinning), then build the session behind the screen.
	_clear()
	Sfx.game_music()   # (from the loading screen on)
	var me := _launches
	var cover := _show_cover(settings)
	await get_tree().process_frame
	await get_tree().process_frame
	if me != _launches:
		return                # (within these two frames already: our cover is gone)
	MapLayout.reset()         # (the generators build for the standard corners)
	await _warm_map(settings, cover)
	if me != _launches:
		return                # something newer started (or we went back to the menu) meanwhile
	session = GameSession.new()
	session.settings = settings
	session.bench_opts = _bench_opts
	session.loading = cover
	session.exit_requested.connect(show_menu.bind(""), CONNECT_DEFERRED)
	session.rematch_requested.connect(_rematch, CONNECT_DEFERRED)
	session.first_match_requested.connect(func() -> void: start_match(MainMenu.first_match_settings()), CONNECT_DEFERRED)
	session.start_requested.connect(_start_pending, CONNECT_DEFERRED)
	session.play_requested.connect(start_match, CONNECT_DEFERRED)
	session.rulez_changed.connect(_set_pending_rulez)
	session.jump_requested.connect(start_match, CONNECT_DEFERRED)
	add_child(session)
	_cover = null             # the session owns it now and lifts it when the world is ready


func _show_cover(settings: Dictionary) -> LoadingScreen:
	var cover := LoadingScreen.new()
	add_child(cover)
	cover.setup(settings)
	_cover = cover
	return cover


func _warm_map(settings: Dictionary, cover: LoadingScreen) -> void:
	## A generated map is made on a worker thread into the generator's cache.
	var mode := String(settings.get("mode", "race"))
	if mode == "lobby" or String(settings.get("net", "")) == "client" or String(settings.get("map_file", "")) != "" \
			or Match.flat_plot(settings):
		return   # (nothing to build ahead: a flat plot is quick)
	var need := Match.cheese_needed(settings)
	var arena := String(settings.get("arena", ""))
	var job := MapGenerator.warm.bind(int(settings.get("seed", 1)), need)
	if Arenas.has(arena):   # a themed arena, its nests and the bots' routes
		job = Arenas.warm.bind(arena, int(settings.get("seed", 1)), need, mode == "menagerie", mode != "free")
	elif mode == "menagerie" and String(settings.get("mm_map", "cavern")) == "cavern":
		return   # (the Cavern Fields is quick to build in the match itself)
	MapGenerator.build_stage = 0
	var task := WorkerThreadPool.add_task(job, true)
	var t := 0.0
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
		t += get_process_delta_time()
		if is_instance_valid(cover):
			cover.progress = maxf(0.3 * (1.0 - exp(-t * 1.5)), [0.0, 0.1, 0.22][clampi(MapGenerator.build_stage, 0, 2)])
	WorkerThreadPool.wait_for_task_completion(task)


func _set_pending_rulez(r: Dictionary) -> void:
	## The owner changed the Rulez: in the lobby the match it starts plays by
	## them; mid-match (the admin panel) the next match does. Either way they
	## are remembered, like a choice on Game Setup.
	if _pending.is_empty() and _last_settings.is_empty():
		return
	# (a copy: the running match's own settings say what IT plays by)
	var s := (_pending if not _pending.is_empty() else _last_settings).duplicate()
	for old: String in ["mutators", "moon_cheese", "map_cheese", "start_scrap", "next_rulez"]:
		s.erase(old)   # (the Rulez say it all now)
	s["rulez"] = Rulez.overrides(r)
	if not _pending.is_empty():
		_pending = s
	_last_settings = s
	Rulez.remember(r)
	Config.save()


func class_now(s: Dictionary) -> String:
	## The class you start the next game as: the one you play (or picked) now.
	var was := String(s.get("class", ""))
	if session == null or not is_instance_valid(session) or session.player == null or bool(s.get("tutorial", false)):
		return was
	var p := session.player
	var now := p.next_class if p.next_class != "" else p.class_id
	return now if ClassDefs.ORDER.has(now) else was


func team_now(s: Dictionary) -> int:
	## The team you start the next game on: the one you are on now (an admin
	## may have moved you).
	var was := int(s.get("team", 0))
	if session == null or not is_instance_valid(session) or session.player == null or bool(s.get("tutorial", false)) \
			or String(s.get("mode", "")) in ["menagerie", "free"]:
		return was
	return session.player.team


func _start_pending() -> void:
	## The host pressed start in the lobby: the real match begins for everyone.
	if _pending.is_empty():
		return
	var s := _pending
	_pending = {}
	if session != null and is_instance_valid(session) and session.m != null and session.m.lobby:
		s["infinite"] = session.m.infinite_next   # the cheat code typed in the playground
		_last_settings["infinite"] = s["infinite"]  # (and the next lobby remembers it)
		s["class"] = class_now(s)
		s["team"] = team_now(s)
		_last_settings["class"] = s["class"]
		_last_settings["team"] = s["team"]
	_launch(s)


func _on_joined(info: Dictionary) -> void:
	## The server seated us: a fresh session for the first round and every round after.
	var s: Dictionary = (info.get("settings", {}) as Dictionary).duplicate()
	s["net"] = "client"
	_clear()
	Sfx.game_music()
	session = GameSession.new()
	session.settings = s
	session.net_info = info
	session.loading = _show_cover(s)
	_cover = null
	session.exit_requested.connect(show_menu.bind(""), CONNECT_DEFERRED)
	add_child(session)


func _on_steam_invite(lobby_id: int) -> void:
	## The player accepted a friend's Steam invite (or pressed Join Game on
	## them): leave whatever is running and go to that game.
	if dedicated != null:
		return
	show_menu("Joining your friend's game through Steam ...")
	SteamLink.join_lobby(lobby_id)


func _on_steam_lobby(host_id: int) -> void:
	## We are in the friend's lobby: connect to its host.
	if dedicated != null:
		return
	if Net.player_name == "":
		var saved := Net.clean_name(Config.get_value("player_name"))
		Net.player_name = saved if saved != "" else (SteamLink.persona if SteamLink.persona != "" else MainMenu.suggested_name())
	var err := Net.join_steam(host_id, {"name": Net.player_name, "team": int(Config.get_value("last_team")),
		"class": String(Config.get_value("last_class")), "hat": Hats.worn(), "stock": PaperStocks.worn()})
	if err != "":
		show_menu(err)


func _on_steam_failed(reason: String) -> void:
	if dedicated != null:
		return
	if Net.role == Net.Role.SERVER:
		return   # a host whose lobby wouldn't open: the game goes on, and the host is told why (SteamLink.host_line)
	show_menu(reason)


func _on_net_problem(reason: String) -> void:
	if dedicated != null:
		return
	show_menu(reason)


func _rematch(to_lobby := false) -> void:
	## The results screen: the next game on a new map, or (an online host)
	## everyone back to the playground first. Players stay connected either way.
	var s := _last_settings.duplicate()
	s.erase("debug")   # (the debug menu's jump: an ordinary rematch counts again)
	s["class"] = class_now(s)
	s["team"] = team_now(s)
	if not bool(s.get("tutorial", false)):
		s["seed"] = randi_range(1, 999999)   # (Learn to Play keeps its own map)
	if String(s.get("net", "")) == "host":
		s["lobby"] = to_lobby
	start_match(s)


func _clear() -> void:
	_launches += 1           # any launch still loading is now out of date
	get_tree().paused = false
	if menu != null:
		menu.queue_free()
		menu = null
	if session != null:
		if session.loading != null and is_instance_valid(session.loading):
			session.loading.queue_free()
		session.queue_free()
		session = null
	if _cover != null and is_instance_valid(_cover):
		_cover.queue_free()
	_cover = null
