extends Node
## The match recorder (autoload `MatchRecorder`). The authority (solo, the
## host, a dedicated server) records every real match as a ReplayLog: events,
## not video. Match.setup calls begin(); the match's own hooks (Match.tally,
## count, try_bonk, respawn, _break, blast, _mark_placed, the gear and ability
## calls, SetupPhase.finish) write into `Match.rec`; this node listens for
## the rest (block changes, score changes, fx, the win). At the win the log
## is closed, kept as `last` for the results screen, saved under
## user://replays/ (the newest KEEP files stay) and, when hosting, sent to
## every player once (Net.send_replay). Players' games never record; they
## get the finished log (received()).
##
## Debug: fake_log(minutes, seed) builds a made-up match on a real seed map,
## through the same hooks, so the replay and the highlight reel can be
## tried without playing ("Fake 10-min match" on the Replays page in a debug
## build, the replay_shot rig, and the tests).

signal replay_ready(log: ReplayLog)   # a finished log is here (recorded, or received from the server)

const DIR := "user://replays/"
const EXT := ".bwreplay"
const KEEP := 20

var save_files := true        # (the tests turn saving off)
var dir := DIR                # (the tests use their own folder)
var last: ReplayLog           # the newest finished log (the results screen's highlight reel reads it)
var last_path := ""           # where it was saved ("" when not saved)
var last_match: WeakRef       # the match `last` was recorded from (null for one received from a server)
var last_at := 0              # Time.get_ticks_msec() when `last` came
var _m: Match                 # the match being recorded
var _quiet := false           # (building a map for a replay: that headless match isn't recorded)
var _log: ReplayLog


func begin(m: Match) -> ReplayLog:
	## Start recording `m` (called at the end of Match.setup). Replicas, the
	## lobby, Free Build and Learn to Play are not recorded.
	if _quiet or m.replica or m.lobby or m.free_mode or bool(m.settings.get("tutorial", false)):
		return null
	_detach()
	_m = m
	_log = ReplayLog.new()
	_log.begin(m)
	m.rec = _log
	m.world.block_changed.connect(_log.on_block)
	m.score_changed.connect(_log.on_score)
	m.fx.connect(_log.on_fx)
	m.won.connect(_on_won.bind(m))
	m.tree_exiting.connect(_on_gone.bind(m))
	return _log


func recorded(m: Match) -> bool:
	## Is `last` this match's log (the authority recorded it)?
	return m != null and last != null and last_match != null and last_match.get_ref() == m


func received_for(m: Match, within_ms := 30000) -> bool:
	## (a player's game) Is `last` the server's log of this match? It can come
	## a moment before the ending itself (both are sent at the win).
	return m != null and m.replica and last != null and last_match == null and Time.get_ticks_msec() - last_at <= within_ms \
		and int(last.meta.get("seed", -1)) == int(m.settings.get("seed", -2))


func recording(m: Match) -> bool:
	return m != null and _m == m and _log != null


func _detach() -> void:
	if _m != null and is_instance_valid(_m):
		if _m.world != null and _m.world.block_changed.is_connected(_log.on_block):
			_m.world.block_changed.disconnect(_log.on_block)
		if _m.score_changed.is_connected(_log.on_score):
			_m.score_changed.disconnect(_log.on_score)
		if _m.fx.is_connected(_log.on_fx):
			_m.fx.disconnect(_log.on_fx)
		_m.rec = null
	_m = null
	_log = null


func _on_gone(m: Match) -> void:
	if m == _m:
		_detach()   # (left before the end: nothing is kept)


func _on_won(_team: int, m: Match) -> void:
	if m != _m or _log == null:
		return
	var log := _log
	log.finish(m)
	_detach()
	last_match = weakref(m)
	keep(log)
	if Net.role == Net.Role.SERVER:
		Net.send_replay(log.to_bytes())


func keep(log: ReplayLog) -> void:
	last = log
	last_at = Time.get_ticks_msec()
	last_path = save(log) if save_files else ""
	replay_ready.emit(log)


func received(bytes: PackedByteArray) -> void:
	## (a player's game) The finished log from the server.
	var log := ReplayLog.from_bytes(bytes)
	if log == null:
		Log.warn("replay: the log from the server did not decode")
		return
	last_match = null
	keep(log)


# ---------------------------------------------------------------- files

func save(log: ReplayLog) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var stamp := Time.get_datetime_string_from_system(false).replace(":", "").replace("-", "").replace("T", "-")
	var path := dir + "%s_%s_%d%s" % [stamp, String(log.meta.get("mode", "race")), int(log.meta.get("seed", 0)), EXT]
	var n := 1
	while FileAccess.file_exists(path):
		n += 1
		path = dir + "%s_%s_%d_%d%s" % [stamp, String(log.meta.get("mode", "race")), int(log.meta.get("seed", 0)), n, EXT]
	var bytes := log.to_bytes()
	var err := Config.write_atomic(path, func(tmp: String) -> int:
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return FileAccess.get_open_error()
		f.store_buffer(bytes)
		f.close()
		return OK)
	if err != OK:
		Log.warn("replay: could not save %s (%s)" % [path, error_string(err)])
		return ""
	prune()
	Log.info("replay saved: %s (%d KB)" % [path, bytes.size() / 1024])
	return path


func list() -> Array[String]:
	## Saved replays, newest first.
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(EXT):
			out.append(dir + f)
	out.sort()
	out.reverse()
	return out


func prune() -> void:
	var files := list()
	for i in range(KEEP, files.size()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(files[i]))


func load_file(path: String) -> ReplayLog:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var b := f.get_buffer(mini(f.get_length(), ReplayLog.MAX_BYTES))
	return ReplayLog.from_bytes(b)


static func start_map(log: ReplayLog) -> PackedByteArray:
	## The map as the recording began, rebuilt from the seed (a headless match
	## with the logged settings; nothing drawn). Empty if it can't be built.
	var s: Dictionary = (log.meta.get("settings", {}) as Dictionary).duplicate(true)
	var m := Match.new()
	m.auto_step = false
	MatchRecorder._quiet = true
	m.setup(s, false)
	MatchRecorder._quiet = false
	var data := m.world.data.duplicate()
	m.free()
	return data


# ---------------------------------------------------------------- debug: a made-up match

func fake_log(minutes := 10.0, map_seed := 4242) -> ReplayLog:
	## A made-up match on a real seed map, through the real hooks: eight bots
	## dig tunnels from their bases, bonk whoever they meet, bank cheese,
	## hurt machines, fall, and the Blue team snatches it at the end with a
	## late steal. Deterministic for a given seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	var m := Match.new()
	m.auto_step = false
	_quiet = true   # (a live recording, if any, carries on untouched)
	m.setup({"mode": "race", "seed": map_seed, "goal": 10, "moon_cheese": false, "team_size": 4}, false)
	_quiet = false
	var log := ReplayLog.new()
	log.begin(m)
	m.rec = log
	m.world.block_changed.connect(log.on_block)
	m.score_changed.connect(log.on_score)
	m.fx.connect(log.on_fx)
	var rats: Array[Rat] = []
	var names := ["Whiskers", "Nibbles", "Pip", "Crumb", "Sprocket", "Mabel", "Gristle", "Truffle"]
	for i in 8:
		var r := m.spawn_rat(i % 2, ["digger", "builder", "scout", "saboteur"][(i / 2) % 4], true)
		r.display_name = names[i]
		rats.append(r)
	var heading: Array[Vector3] = []
	var depth: Array[float] = []
	for r in rats:
		heading.append(Vector3(1.0 if r.team == 0 else -1.0, 0, 1.0 if r.team == 0 else -1.0).normalized())
		depth.append(rng.randf_range(16.0, float(MapGenerator.GROUND)))
	var total := minutes * 60.0
	var dt := 1.0 / 20.0
	# the score script: Red leads for most of it, Blue turns it round late
	var banks: Array = []   # [time, team, kind]
	var red_t := 40.0
	for i in 8:
		banks.append([red_t, 1, "bank"])
		red_t += total * 0.09
	var blue_t := 70.0
	for i in 7:
		banks.append([blue_t, 0, "bank"])
		blue_t += total * 0.1
	banks.append([total * 0.93, 0, "steal"])
	banks.append([total * 0.96, 0, "bank"])
	banks.append([total - 1.0, 0, "bank"])
	banks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var bi := 0
	var step := 0
	while m.time < total and not m.over:
		m.time += dt
		step += 1
		if step % 15 == 0:   # (a dig step every 0.75 s)
			for i in rats.size():
				var r := rats[i]
				if rng.randf() < 0.03:
					depth[i] = rng.randf_range(12.0, float(MapGenerator.GROUND))
				heading[i] = heading[i].rotated(Vector3.UP, rng.randf_range(-0.35, 0.35))
				var p := r.position + heading[i]
				p.y = move_toward(r.position.y, depth[i], 1.0)
				p.x = clampf(p.x, 2.0, VoxelWorld.SX - 3.0)
				p.z = clampf(p.z, 2.0, VoxelWorld.SZ - 3.0)
				if p.x <= 2.0 or p.x >= VoxelWorld.SX - 3.0 or p.z <= 2.0 or p.z >= VoxelWorld.SZ - 3.0:
					heading[i] = -heading[i]
				for dy in 1:
					var c := Vector3i(floori(p.x), floori(p.y) + dy, floori(p.z))
					var id := m.world.get_cell(c)
					if Blocks.SOLID[id] != 0 and not MapGenerator.in_any_base(c):
						m.edit_by = r.id
						m.world.set_block(c, Blocks.AIR)
						m.edit_by = -1
						m.tally(r, "blocks")
				r.position = p
				# a fall now and then (Longest Fall)
				if rng.randf() < 0.006:
					r.position.y = maxf(6.0, r.position.y - rng.randf_range(5.0, 14.0))
					depth[i] = r.position.y
		if step % 10 == 0:
			for a in rats:
				for b in rats:
					if a.team != b.team and a.position.distance_to(b.position) < 6.0 and rng.randf() < 0.25:
						m.tally(a, "bonks")
						m.tally(b, "bonked")
						log.bonk(a, b)
			if rng.randf() < 0.05:
				var r := rats[rng.randi() % rats.size()]
				m.tally(r, "mob_dmg", rng.randi_range(10, 60))
			if rng.randf() < 0.02:
				var r := rats[rng.randi() % rats.size()]
				m.count(r, "dropped")
			if rng.randf() < 0.01:
				var r := rats[rng.randi() % rats.size()]
				log.death(r)
				r.position = m.spawn_point(r.team, r.id % 16)
		while bi < banks.size() and m.time >= float(banks[bi][0]):
			var team := int(banks[bi][1])
			var who := rats[team + 2 * (rng.randi() % 4)]
			if String(banks[bi][2]) == "steal" and m.scores[1 - team] > 0:
				m.scores[1 - team] -= 1
				m.scores[team] += 1
				m.tally(who, "stolen")
				m.fx.emit("pickup", who.position, team)
			else:
				m.scores[team] += 1
				m.tally(who, "banked")
				if rng.randf() < 0.5:
					m.tally(who, "express", rng.randi_range(4, 30))
					_fake_express(log, rng, m.time, team, bi)
				m.fx.emit("deposit", who.position, team)
			m.score_changed.emit()
			bi += 1
			if m.scores[team] >= m.goal:
				m.over = true
				m.winner = team
		log.tick(m)
	if not m.over:
		m.over = true
		m.winner = 0 if m.scores[0] >= m.scores[1] else 1
	log.finish(m)
	m.rec = null
	m.free()
	return log


func _fake_express(log: ReplayLog, rng: RandomNumberGenerator, at: float, team: int, run: int) -> void:
	## A made-up Cheese Express run for the fake match, ending in `team`'s
	## base at `at`: a few spring hops from out in the burrow, then a belt.
	var home := CheeseExpress.base_spot(team)
	var from := Vector3(home.x + (1.0 if team == 0 else -1.0) * rng.randf_range(18.0, 34.0), rng.randf_range(minf(12.0, home.y), home.y), home.z)
	var secs := rng.randf_range(3.0, 5.0)
	var hops := rng.randi_range(2, 4)
	var n := maxi(2, floori(secs * 1000.0 / float(ReplayLog.SAMPLE_MS)))
	var t0 := roundi((at - secs) * 1000.0)
	for k in n + 1:
		var f := float(k) / float(n)
		var p := from.lerp(home, f)
		p.y += absf(sin(f * PI * hops)) * rng.randf_range(4.0, 5.0) * (1.0 - f * 0.5)
		log.cheese_row(t0 + k * ReplayLog.SAMPLE_MS, run, p, team, mini(1 + floori(f * float(hops)), hops))
