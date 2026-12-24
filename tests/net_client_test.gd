extends Node
## End-to-end network test, the client half. Needs a dedicated server running:
##   godot --headless --path . -- --server --port 24599 --seed 777 --goal 3 --team-size 2
##   BW_PORT=24599 godot --headless --path . res://tests/net_client_test.tscn
## tools/check.sh starts both. Exit code 0 = every check passed.
## Drives the real application (main.tscn): join from the menu flow, play
## through the replica Match, and verify the server's answers come back.

var _fails := 0
var main: Node
var _notices: Array[String] = []


func _ready() -> void:
	MatchRecorder.save_files = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func wait_for(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await wait(0.05)
		t += 0.05
	return bool(cond.call())


func port() -> int:
	var p := OS.get_environment("BW_PORT")
	return p.to_int() if p.is_valid_int() else 24599


func join_server() -> GameSession:
	for attempt in 20:
		var failed := [false]
		var on_fail := func(_r: String) -> void: failed[0] = true
		Net.join_failed.connect(on_fail)
		var url := OS.get_environment("BW_URL")   # a ws:// or wss:// server instead of ENet
		Net.tls_unsafe = OS.get_environment("BW_TLS_UNSAFE") == "1"   # the test's self-signed certificate
		Net.join(url if url != "" else "127.0.0.1", port(), {"name": "Watcher" if OS.get_environment("BW_NET_TEST") == "watch" else "Tester", "team": 1, "class": "digger"})
		await wait_for(func() -> bool: return failed[0] or (main.session != null and is_instance_valid(main.session) and main.session.m != null), 6.0)
		Net.join_failed.disconnect(on_fail)
		if main.session != null and is_instance_valid(main.session) and main.session.player != null:
			await wait_for(func() -> bool: return is_instance_valid(main.session) and main.session.loaded, 30.0)
			return main.session
		await wait(0.5)
	return null


func _run() -> void:
	if OS.get_environment("BW_NET_TEST") == "round":
		await _run_round()
		return
	if OS.get_environment("BW_NET_TEST") == "lobby":
		await _run_lobby()
		return
	if OS.get_environment("BW_NET_TEST") == "traps":
		await _run_traps()
		return
	if OS.get_environment("BW_NET_TEST") == "watch":
		await _run_watch()
		return
	if OS.get_environment("BW_NET_TEST") == "browser":
		await _run_browser()
		return
	var s := await join_server()
	check(s != null, "joined the dedicated server and got a session")
	if s == null:
		get_tree().quit(1)
		return
	if OS.get_environment("BW_URL") != "":
		var wsp := Net.transport == Net.Transport.WEBSOCKET and multiplayer.multiplayer_peer is WebSocketMultiplayerPeer
		check(wsp, "connected over WebSocket (%s)" % OS.get_environment("BW_URL"))
	if OS.get_environment("BW_NET_TEST") == "join":
		check(s.m.world.get_cell(Vector3i(VoxelWorld.SX / 2, 1, VoxelWorld.SZ / 2)) != Blocks.AIR, "the map arrived whole")
		if OS.get_environment("BW_EXPECT_MODE") == "scrap":
			check(s.m.scrap_race and s.m.goal == 500, "it's a Scrap Race to 500 on our screen too")
			var st: Array = await fetch(OS.get_environment("BW_URL").replace("ws://", "http://").replace(":24588", ":24589") + "/status")
			check(st[1] is Dictionary and String(st[1].get("mode", "")) == "scrap", "the status page says Scrap Race (%s)" % str(st[1]))
		var want := OS.get_environment("BW_EXPECT_RATS")
		if want != "":
			await wait(1.0)
			check(s.m.rats.size() == want.to_int(), "all %s rats are on our screen (%d)" % [want, s.m.rats.size()])
			var named := 0
			for r in s.m.rats:
				named += 1 if r.display_name != "Rat" and r.display_name != "" else 0
			check(named == s.m.rats.size(), "every rat has its name (%d of %d)" % [named, s.m.rats.size()])
			check(s.player.display_name == "Tester", "ours too")
			var moved := 0
			var before := {}
			for r in s.m.rats:
				before[r.id] = r.position
			await wait(3.0)
			for r in s.m.rats:
				moved += 1 if r != s.player and before.has(r.id) and r.position.distance_to(before[r.id]) > 0.5 else 0
			check(moved >= 10, "and they move (%d of %d)" % [moved, s.m.rats.size() - 1])
		print("---- net join: %d failed ----" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	var m := s.m
	var me := s.player
	s.net.notice.connect(func(t: String) -> void: _notices.append(t))
	check(m.replica and m.remote != null, "the client runs a replica Match that forwards requests")
	check(me.display_name == "Tester" and me.team == 1 and not me.is_bot, "seated on the requested team under our name")
	check(m.rats.size() == 4, "the server's 2v2 rats are all present (%d)" % m.rats.size())
	var bots := 0
	for r in m.rats:
		if r.is_bot:
			bots += 1
	var want_bots := 3 if OS.get_environment("BW_EXPECT_BOTS") == "" else OS.get_environment("BW_EXPECT_BOTS").to_int()
	check(bots == want_bots, "the other seats are bots (%d, expected %d)" % [bots, want_bots])
	var ref := VoxelWorld.new()
	ref.visual = false
	MapGenerator.generate(ref, int(m.settings["seed"]))
	# the bots start digging as soon as we connect (and, hosted, were already
	# playing), and our loading screen is up for a moment first
	var diff := 0
	for i in m.world.data.size():
		if m.world.data[i] != ref.data[i]:
			diff += 1
	check(diff < 2000, "the world snapshot is the seed's map plus the bots' digging (%d cells changed)" % diff)
	ref.free()
	# our seat's class kit is ours (a Digger joining a server; whatever the host seated us as otherwise)
	var my_kit: Dictionary = ClassDefs.CLASSES[me.class_id]["kit"]
	var kitted := await wait_for(func() -> bool: return my_kit.keys().any(func(g: String) -> bool: return int(me.gadgets.get(g, 0)) > 0), 3.0)
	check(kitted, "our class's starting kit arrives (%s: %s)" % [me.class_id, me.gadgets])
	m.try_change_class(me, "builder")   # at home, so allowed (one kit a match: no Builder kit on top)
	var built := await wait_for(func() -> bool: return me.class_id == "builder", 3.0)
	check(built, "a class change is applied by the server")
	m.try_buy(me, "gate")   # (a Builder shops anywhere and pays 3 for a gate)
	var bought := await wait_for(func() -> bool: return int(me.gadgets.get("gate", 0)) > 0, 3.0)
	check(bought, "a gate bought through the server arrives (%s, %d scrap)" % [me.gadgets, me.scrap])

	# the server steps the match once a player is in: bots move
	var before := {}
	for r in m.rats:
		before[r.id] = r.position
	var count_moved := func() -> int:
		var n := 0
		for r in m.rats:
			if r != me and r.position.distance_to(before[r.id]) > 1.0:
				n += 1
		return n
	await wait_for(func() -> bool: return count_moved.call() >= 1, 10.0)   # bots may be busy digging for a few seconds
	var moved: int = count_moved.call()
	var detail := ""
	for r in m.rats:
		if r != me:
			detail += " [%d %s %s->%s]" % [r.id, "bot" if r.is_bot else "human", str(before[r.id]), str(r.position)]
	check(moved >= 1, "other rats move on our screen (%d of 3)%s" % [moved, detail if moved == 0 else ""])

	# cheating is corrected: a 30-block teleport is put back by the server
	await wait_for(func() -> bool: return me.on_floor, 3.0)
	var home := me.position
	me.position += Vector3(0, 0, 30)
	var corrected := await wait_for(func() -> bool: return me.position.distance_to(home) < 3.0, 3.0)
	check(corrected, "an impossible jump is snapped back by the authority")

	# walk out of the base toward the middle of the map
	var start := me.position
	var to_mid := Vector3(VoxelWorld.SX * 0.5, start.y, VoxelWorld.SZ * 0.5) - start
	s.ctl.yaw = atan2(-to_mid.x, -to_mid.z)
	Input.action_press("move_forward")
	await wait(2.0)
	Input.action_release("move_forward")
	await wait(0.4)
	check(me.position.distance_to(start) > 4.0, "our rat walks locally (%.1f blocks)" % me.position.distance_to(start))

	# dig a block the server can only reach if it accepted our movement
	var target := Vector3i(-1, -1, -1)
	var eye := me.eye()
	var best := 99.0
	for dx in range(-3, 4):
		for dy in range(-2, 3):
			for dz in range(-3, 4):
				var c := Vector3i(floori(eye.x) + dx, floori(eye.y) + dy, floori(eye.z) + dz)
				var id := m.world.get_cell(c)
				if id != Blocks.DIRT and id != Blocks.GRASS:
					continue
				if Vector2(c.x + 0.5 - me.position.x, c.z + 0.5 - me.position.z).length() < 0.9:
					continue      # not the ground under our own feet: we'd drop into the hole and block the refill
				var d := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(eye)
				var from_start := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(start + Vector3(0, 0.7, 0))
				if d < 3.2 and from_start > Config.DIG_REACH + 1.2 and d < best:
					best = d
					target = c
	check(target.x >= 0, "found dirt next to us that is out of reach from the spawn")
	if target.x >= 0:
		var dirt_before := int(me.mats["dirt"])
		var dug := false
		for i in 120:
			if me.dig_cd <= 0.0:
				m.try_dig(me, target)
			await wait(0.05)
			if m.world.get_cell(target) == Blocks.AIR:
				dug = true
				break
		check(dug, "digging through the server removes the block on our screen")
		await wait_for(func() -> bool: return int(me.mats["dirt"]) > dirt_before, 2.0)
		check(int(me.mats["dirt"]) > dirt_before, "the dug dirt arrives in our stash (%d -> %d)" % [dirt_before, int(me.mats["dirt"])])
		check(m.try_place_mat(me, target, "dirt") == "", "placing is forwarded")
		var placed := await wait_for(func() -> bool: return m.world.get_cell(target) == Blocks.DIRT, 2.0)
		check(placed, "the placed block appears")
		# a gate on top of it, then a gadget from our kit inside that gate (a Digger's ladder, a Builder's belt)
		var gate_cell := target + Vector3i(0, 1, 0)
		m.set_equipped(me, "gate")
		await wait(0.3)
		m.try_use_equipped(me, {"cell": target, "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false)
		var gated := await wait_for(func() -> bool: return m.world.get_cell(gate_cell) == Blocks.GATE_RED, 2.0)
		check(gated, "our team gate appears")
		var inside := ""
		for g: String in ClassDefs.GATE_GADGETS:
			if inside == "" and int(me.gadgets.get(g, 0)) > 0:
				inside = g
		check(inside != "", "our kit holds a gadget that fits in a gate (%s)" % me.gadgets)
		m.set_equipped(me, inside)
		await wait(0.3)
		m.try_use_equipped(me, {"cell": gate_cell, "normal": Vector3i(-1, 0, 0)}, Vector3(1, 0, 0), false)
		var held := await wait_for(func() -> bool: return m.world.get_cell(gate_cell) != Blocks.GATE_RED and m.world.layered_gate(gate_cell) == 1, 2.0)
		check(held, "a %s placed inside the gate arrives with its gate layer" % inside)
	m.try_place_mat(me, Vector3i(2, 30, 2), "dirt")
	var refused := await wait_for(func() -> bool: return _notices.size() > 0, 2.0)
	# (out of reach - or, if our seat came with no dirt, out of dirt: either way the server says why)
	check(refused and (_notices[-1] == "Too far" or _notices[-1].begins_with("No dirt")), "a refused request comes back as a notice (%s)" % str(_notices))

	# authority-side moves reach us: Ctrl+K respawn puts us back in base
	m.respawn(me)
	var home_again := await wait_for(func() -> bool: return m.in_base(me), 3.0)
	check(home_again, "a server-side respawn moves our rat home")

	# leave and come back: a bot held the seat, nobody duplicated
	Net.close()
	main.show_menu()
	await wait(1.0)
	s = await join_server()
	check(s != null, "rejoined")
	if s != null:
		check(s.m.rats.size() == 4, "rejoining reuses a seat instead of adding a rat (%d)" % s.m.rats.size())
		check(s.player.display_name == "Tester", "and keeps our name")
	Net.close()
	print("---- net: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _run_round() -> void:
	## Dedicated server with a 1-cheese goal: when a team wins, the server
	## starts a new map and carries every connected player into it.
	var s := await join_server()
	check(s != null, "joined")
	if s == null:
		get_tree().quit(1)
		return
	if s.m.lobby:
		check(s.m.lobby_left > 0.0 and s.hud.lobby_text().contains("starts in"), "a server opens with a timed playground (%s)" % s.hud.lobby_text())
		var lobby_id := s.get_instance_id()
		var raced := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session.get_instance_id() != lobby_id \
				and main.session.player != null and not main.session.m.lobby, 30.0)
		check(raced, "then the round starts by itself")
		s = main.session
	var first_seed := int(s.m.settings["seed"])
	var round_ref: WeakRef = weakref(s)
	var replay_before := MatchRecorder.last
	var won := await wait_for(func() -> bool:
		var live: GameSession = round_ref.get_ref()
		return live != null and live.m.over, 120.0)
	check(won, "the round ends with a winner on our screen")
	if won:
		var live: GameSession = round_ref.get_ref()
		var shown := await wait_for(func() -> bool:
			return live != null and is_instance_valid(live) and live.hud.results != null and live.hud.results.status_text().begins_with("Next round in"), 5.0)
		check(shown, "the results screen counts down to the next round (%s)" % (live.hud.results.status_text() if live != null and is_instance_valid(live) and live.hud.results != null else "-"))
		if live != null and is_instance_valid(live):
			var tallied := 0   # (any tally: a Moon Cheese sent home by gizmos can win it with no cheese "banked" by a rat)
			for r in live.m.rats:
				for k: String in Match.STATS:
					tallied += int(r.stats.get(k, 0))
			check(tallied >= 1, "with everyone's tallies from the server (%d in all)" % tallied)
			check(live.hud.results != null and live.hud.results.first_button().text.begins_with("Leave"), "and a way to leave; the next round isn't ours to start")
			var got := await wait_for(func() -> bool: return MatchRecorder.last != replay_before and MatchRecorder.last != null, 10.0)
			var rl := MatchRecorder.last
			check(got and rl.finished and int(rl.meta.get("seed", -1)) == first_seed and rl.track_ids().size() >= 2 and rl.player_named("Tester"),
				"the server's replay of the round arrives once, at the end (%d KB)" % (rl.to_bytes().size() / 1024 if rl != null else 0))
			check(live.hud.results != null and live.hud.results._log == rl and not live.hud.results._start_map.is_empty(),
				"the results screen has it: the Ant Farm button and the highlight reel")
	var next := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) \
			and main.session != s and main.session.player != null, 40.0)
	if next and main.session.m.lobby:
		check(true, "between rounds everyone waits in the playground")
		var lob: GameSession = main.session
		next = await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) \
				and main.session != lob and main.session.player != null and not main.session.m.lobby, 40.0)
	check(next, "the server moves us into the next round")
	if next:
		var s2: GameSession = main.session
		check(int(s2.m.settings["seed"]) != first_seed, "on a new map (seed %d -> %d)" % [first_seed, int(s2.m.settings["seed"])])
		check(s2.player.display_name == "Tester" and not s2.m.over and s2.m.scores == [0, 0], "fresh scores, same player")
	Net.close()
	print("---- net round: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _run_lobby() -> void:
	## A friend's hosted lobby: play in the playground until the host starts.
	var s := await join_server()
	check(s != null and s.m.lobby, "joined the host's playground lobby")
	if s == null:
		get_tree().quit(1)
		return
	check(s.player.gear == "jetpack" and s.player.team == 1 and s.m.lobby_left < 0.0, "with a jetpack, waiting on the host")
	check(s.hud.lobby_text().contains("waiting for the host"), "we're told the host starts it (%s)" % s.hud.lobby_text())
	var c := Vector3(MapGenerator.LOBBY_CENTER)
	check(s.player.position.distance_to(c) < 5.0 and s.m.world.get_cell(MapGenerator.LOBBY_BULL) != Blocks.AIR, "the playground arrived (we stand on its plaza)")
	await type_contra_code()
	check(toast_says(s.hud, "only the host") and not s.m.infinite_next, "our cheat code gets a 'nice try': only the host's counts")
	var ref: WeakRef = weakref(s)
	var saw := await wait_for(func() -> bool:
		var live: GameSession = ref.get_ref()
		return live != null and live.m.infinite_next and live.hud.lobby_text().contains("CHEAT"), 30.0)
	check(saw, "when the host types it, our banner shows it")
	var lobby_id := s.get_instance_id()   # (the lobby session is freed once the match starts)
	var started := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session.get_instance_id() != lobby_id \
			and main.session.player != null and not main.session.m.lobby, 40.0)
	check(started, "the host started the match and we were carried into it")
	if started:
		var race: GameSession = main.session
		check(race.player.display_name == "Tester" and race.player.team == 1 and race.m.rats.size() == 4, "same name and team, in a full 2v2 match")
		check(race.m.infinite and race.m.unlimited() and toast_says(race.hud, "infinite"), "with infinite resources for us too, and we're told")
		# the host wins it: the results screen, our emote, then the host's choices
		var rref: WeakRef = weakref(race)
		var over := await wait_for(func() -> bool:
			var live: GameSession = rref.get_ref()
			return live != null and live.m.over and live.hud.results != null, 40.0)
		check(over, "the match ends and the results screen opens")
		if over:
			check(race.hud.results.status_text().contains("Waiting for the host"), "we wait for the host (%s)" % race.hud.results.status_text())
			var host_rat: Rat = null
			for r in race.m.rats:
				if r.team == 0 and not r.is_bot:
					host_rat = r
			var got := await wait_for(func() -> bool: return host_rat != null and int(host_rat.stats.get("banked", 0)) == race.m.goal, 5.0)
			check(got, "the host's tallies reached us (%s banked)" % (host_rat.stats.get("banked", "?") if host_rat != null else "-"))
			# the server's replay arrives a moment after the end and starts the
			# highlight reel, which takes the keys until any key skips it
			var rs := race.hud.results
			await wait_for(func() -> bool: return rs == null or not is_instance_valid(rs) or rs._log != null, 10.0)
			if rs != null and is_instance_valid(rs) and rs._overlay_open():
				await wait(HighlightReel.HANDS_OFF + 0.2)   # (its first moment ignores hands still playing)
				var skip := InputEventKey.new()
				skip.keycode = KEY_X
				skip.pressed = true
				Input.parse_input_event(skip)
				await wait(0.1)
				var up := InputEventKey.new()
				up.keycode = KEY_X
				Input.parse_input_event(up)
				await wait_for(func() -> bool: return not is_instance_valid(rs) or not rs._overlay_open(), 3.0)
			var ev := InputEventAction.new()
			ev.action = "move_forward"
			ev.pressed = true
			Input.parse_input_event(ev)
			await wait(0.2)
			check(race.player.emote == "cheer", "W: our rat cheers")
		var back := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session != rref.get_ref() \
				and main.session.player != null and main.session.m.lobby, 40.0)
		check(back, "the host took everyone back to the lobby, us included")
		if back:
			var lob: GameSession = main.session
			var again := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session != lob \
					and main.session.player != null and not main.session.m.lobby, 40.0)
			check(again, "and started another match from it")
			if again:
				var r2ref: WeakRef = weakref(main.session)
				var ended := await wait_for(func() -> bool:
					var live: GameSession = r2ref.get_ref()
					return live != null and live.m.over, 40.0)
				var third := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session != r2ref.get_ref() \
						and main.session.player != null and not main.session.m.lobby and not main.session.m.over, 40.0)
				check(ended and third, "after that one, the host's Next game took us straight into a new match")
				await wait(12.0)   # (so the host, still building its map, sees us there)
		await wait(1.0)
	Net.close()
	print("---- net lobby: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func fetch(url: String) -> Array:
	## [http code, parsed JSON or null]
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var out := [0, null]
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		out[0] = code
		out[1] = JSON.parse_string(body.get_string_from_utf8()) if body.size() > 0 else null)
	if http.request(url) != OK:
		return out
	await wait_for(func() -> bool: return int(out[0]) != 0, 6.0)
	http.queue_free()
	return out


func _run_browser() -> void:
	## The server list (BW_SERVER_LIST, a local servers.json naming our test
	## server) shows the server's live status and ping, and joins it.
	var menu: MainMenu = main.menu
	# the list asks each server once, so wait until ours has finished building its map
	var status_url := ServerList.status_url_for(OS.get_environment("BW_URL"))
	for _i: int in 30:
		if int((await fetch(status_url))[0]) == 200:
			break
		await get_tree().create_timer(1.0).timeout
	menu._show_online()
	await wait_for(func() -> bool:
		return menu._server_rows.size() == 1 and String((menu._server_rows[0][1] as Label).text).contains("players"), 8.0)
	var rows: Array = menu._server_rows
	check(rows.size() == 1, "the list shows our test server (%d rows)" % rows.size())
	if rows.size() != 1:
		print("---- net browser: %d failed ----" % _fails)
		get_tree().quit(1)
		return
	var state: Label = rows[0][1]
	var ping: Label = rows[0][2]
	var join: Button = rows[0][3]
	check(state.text.begins_with("0/31 players") and state.text.contains("Cheese Race"), "with its live status (%s)" % state.text)
	check(ping.text.begins_with("~") and ping.text.ends_with(" ms"), "and a ping (%s)" % ping.text)
	check(not join.disabled and join.text == "Join", "it can be joined")
	var st: Array = await fetch(String(rows[0][0]["status"]))
	check(int(st[0]) == 200 and st[1] is Dictionary and st[1].get("game") == "Burrow Wars" and int(st[1].get("protocol", 0)) == Net.PROTOCOL
		and st[1].get("transport") == "ws", "the status page answers JSON (%s)" % str(st[1]))
	var nope: Array = await fetch(String(rows[0][0]["status"]).replace("/status", "/secret"))
	check(int(nope[0]) == 404, "and nothing else (%d)" % int(nope[0]))
	join.pressed.emit()
	var joined := await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session.player != null and main.session.loaded, 30.0)
	check(joined, "Join on the list takes us into the game")
	if joined:
		check(main.session.player.display_name != "" and not main.session.player.is_bot, "seated as a player")
		var st2: Array = await fetch(String(rows[0][0]["status"]) if is_instance_valid(menu) else ServerList.status_url_for(OS.get_environment("BW_URL")))
		check(st2[1] is Dictionary and int(st2[1].get("players", 0)) == 1, "the status page now counts us (%s)" % str(st2[1]))
	print("---- net browser: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)

func type_contra_code() -> void:
	## Up Up Down Down Left Right Left Right B A, as real key presses.
	for k: int in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
		var u := InputEventKey.new()
		u.keycode = k as Key
		u.physical_keycode = k as Key
		u.pressed = false
		Input.parse_input_event(u)
		await get_tree().process_frame


func toast_says(hud: Hud, text: String) -> bool:
	for c in hud._toasts.get_children():
		if c is Label and (c as Label).text.contains(text):
			return true
	return false


func _place(m: Match, me: Rat, g: String, floor_cell: Vector3i, dir := Vector3(1, 0, 0)) -> void:
	m.set_equipped(me, g)
	await wait(0.2)
	m.try_use_equipped(me, {"cell": floor_cell, "normal": Vector3i(0, 1, 0)}, dir, false, dir)
	await wait(0.2)


func _throw(m: Match, me: Rat, g: String, look: Vector3) -> void:
	m.set_equipped(me, g)
	await wait(0.6)   # (the throw's cooldown)
	m.try_use_equipped(me, {}, look, false)


func _run_traps() -> void:
	## Awkward moments, with a second player watching (_run_watch): changing
	## class, turning a gizmo with the wrench and throwing Consumables while
	## dying, and leaving with all of it still going off; then joining late
	## into what is left. BW_FREE=1: a Free Build server.
	var free := OS.get_environment("BW_FREE") == "1"
	var s := await join_server()
	check(s != null, "joined")
	if s == null:
		get_tree().quit(1)
		return
	var m := s.m
	var me := s.player
	s.net.notice.connect(func(t: String) -> void: _notices.append(t))
	var others := func() -> Array: return m.rats.filter(func(r: Rat) -> bool: return r != me and not r.is_bot)
	check(await wait_for(func() -> bool: return not others.call().is_empty(), 60.0), "the watcher is here")
	await wait(2.0)   # (it looks out of our eyes from here on)
	# outside the base, on flat ground: a belt, turned
	var out := MapGenerator.approach_point(me.team)
	if not free:
		m.try_change_class(me, "builder")
		check(await wait_for(func() -> bool: return me.class_id == "builder", 3.0), "a Builder")
		m.try_buy(me, "conveyor")
		check(await wait_for(func() -> bool: return int(me.gadgets.get("conveyor", 0)) > 0, 3.0), "with a belt")
	s.ctl.yaw = atan2(-(out - me.position).x, -(out - me.position).z)
	Input.action_press("move_forward")
	await wait_for(func() -> bool: return Vector2(me.position.x - out.x, me.position.z - out.z).length() < 1.0, 6.0)
	Input.action_release("move_forward")
	await wait(0.4)
	var spot := Vector3i(-1, -1, -1)
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 1), Vector3i(-1, 0, -1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1)]:
		var c := Vector3i(me.position.floor()) + d * 2
		c.y = m.world.surface_y(c.x, c.z)
		if absi(c.y - floori(me.position.y)) <= 1 and m.world.get_cell(c) == Blocks.AIR and not MapGenerator.in_any_base(c):
			spot = c
			break
	check(spot.x >= 0, "a flat cell by the base")
	await _place(m, me, "conveyor", spot + Vector3i.DOWN)
	check(await wait_for(func() -> bool: return m.world.get_cell(spot) == Blocks.CONV_XP, 3.0), "a belt laid (%s, %s, %s)" % [Blocks.block_name(m.world.get_cell(spot)), me.gadgets, _notices])
	m.set_equipped(me, "wrench")
	await wait(0.3)
	for turn in 2:
		m.try_use_equipped(me, {"cell": spot, "normal": Vector3i(0, 1, 0)}, Vector3.DOWN, true)
		await wait(0.6)
	check(await wait_for(func() -> bool: return m.world.get_cell(spot) == Blocks.CONV_XN, 3.0), "and turned round with the wrench (%s)" % Blocks.block_name(m.world.get_cell(spot)))
	# a class picked in the middle of it all
	m.try_change_class(me, "saboteur" if not free else "scout")
	# Consumables, thrown while going down: the respawn comes between the throws
	if free:
		for g: String in ["windup", "jam", "whiteout", "impulse", "dynamite"]:
			await _throw(m, me, g, (Vector3(spot) + Vector3(0.5, 0, 0.5) - me.eye()).normalized() if g != "impulse" else Vector3(0.2, 0.9, 0))
			if g == "jam":
				check(await wait_for(func() -> bool: return m.windup.walkers.size() >= 1, 3.0), "the Wind-up Decoy marches on our screen")
			if g == "whiteout":
				m.respawn(me)
		check(await wait_for(func() -> bool: return not m.dynamite.sticks.is_empty(), 2.0), "a throw is in the air on our screen")
	else:
		check(me.next_class == "saboteur" or await wait_for(func() -> bool: return me.next_class == "saboteur", 2.0), "away from home the new class waits")
	# ...and out of the door with the wrench half turned
	m.set_equipped(me, "wrench")
	m.try_use_equipped(me, {"cell": spot, "normal": Vector3i(0, 1, 0)}, Vector3.DOWN, true)
	await wait(0.05)
	Net.close()
	main.show_menu()
	_notices.clear()
	await wait(6.0)   # (what we threw goes off with nobody behind it; the watcher sees us gone)
	s = await join_server()
	check(s != null, "joined again, late")
	if s != null:
		m = s.m
		me = s.player
		s.net.notice.connect(func(t: String) -> void: _notices.append(t))
		check(Blocks.is_conveyor(m.world.get_cell(spot)) or free, "the belt is still there (%s)" % Blocks.block_name(m.world.get_cell(spot)))
		await wait(2.0)
		check(me.class_id == ("maestro" if free else "digger") and me.next_class == "", "as the class we asked for, not the one picked last time (%s, next '%s')" % [me.class_id, me.next_class])
		var seen: Array = m.rats.filter(func(r: Rat) -> bool: return r != me and not r.is_bot)
		check(seen.size() == 1 and seen[0].class_id == "scout", "the watcher's own class change is on our screen (%s)" % (seen[0].class_id if seen.size() == 1 else "nobody"))
		check(is_instance_valid(s) and s.hud != null and _notices.is_empty(), "no complaints (%s)" % str(_notices))
		await wait(3.0)
	Net.close()
	print("---- net traps: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _run_watch() -> void:
	## The second player: looks out of the first one's eyes while they change
	## class, die and leave.
	var free := OS.get_environment("BW_FREE") == "1"
	var s := await join_server()
	check(s != null, "joined to watch")
	if s == null:
		get_tree().quit(1)
		return
	var m := s.m
	var me := s.player
	m.try_change_class(me, "scout")
	check(await wait_for(func() -> bool: return me.class_id == "scout", 3.0), "a Scout")
	var them: Array[Rat] = []
	check(await wait_for(func() -> bool:
		for r in m.rats:
			if r != me and not r.is_bot:
				them.assign([r])
				return true
		return false, 60.0), "the other player is here")
	var friend := them[0]
	var id := friend.id
	check(friend.team == me.team, "on our team")
	s.ctl.follow(id)
	if s.ctl.spec.mode != "eyes":
		s.ctl.swap_watch_view()
	await wait(0.2)
	check(s.ctl.spec.mode == "eyes" and s.ctl.spec.followed(m) == friend, "looking out of their eyes (%s)" % s.ctl.spec.mode)
	var near := true
	var belts := func() -> int:
		var n := 0
		if not is_instance_valid(friend):
			return n
		for x in range(-6, 7):
			for y in range(-2, 3):
				for z in range(-6, 7):
					n += 1 if m.world.get_cell(Vector3i(friend.position.floor()) + Vector3i(x, y, z)) == Blocks.CONV_XN else 0
		return n
	check(await wait_for(func() -> bool:
		if is_instance_valid(friend):
			near = near and s.ctl.cam.position.distance_to(friend.position) < 6.0
		return belts.call() > 0, 30.0), "their belt turns on our screen")
	check(near, "the camera stays in their head")
	if free:
		check(await wait_for(func() -> bool: return m.windup.walkers.size() >= 1, 10.0), "their Wind-up Decoy marches here too")
	check(await wait_for(func() -> bool: return m.rat_by_id(id) == null or m.rat_by_id(id).is_bot, 30.0), "they left")
	await wait(1.0)
	var on := s.ctl.spec.followed(m) if s.ctl.spec.mode != "" else null
	check(is_instance_valid(s) and s.ctl.cam != null and (on == null or is_instance_valid(on)), "the camera let go cleanly (%s)" % (on.display_name if on != null else "back to our rat"))
	check(m.rats.has(me) and me.sprite != null, "our own rat is fine")
	await wait(1.0)
	if s.ctl.spec.mode == "":
		check((me.sprite as Node3D) != null, "and ours again to play")
	await wait(14.0)   # (still here while they join again)
	Net.close()
	print("---- net watch: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
