extends Node
## Playtest: Moon Cheese delivery routes on The Office Desk, built only out of
## gizmos, run in the game's own simulation (docs/PLAYTEST_MOON_ROUTES.md).
##
## A real Match (Cheese Race, Moon Cheese on, fixed seed). A builder rat on
## Blue places every block and gizmo through the same calls a player's click
## uses (try_use_equipped, try_place_mat, try_dig), Moon Cheese falls from the
## Moon Cheese system, and the match is stepped. Nothing moves the cheese by
## hand. The builder is put next to each thing it places (a player would walk
## there); it is given the gadgets and blocks instead of buying them.
##
## Headless (the log and results only):
##   OUT=dir $G --headless --path . res://tests/dev/moon_route_playtest.tscn
## With screenshots (xvfb + opengl3):
##   SHOTS=1 OUT=dir xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/moon_route_playtest.tscn
## NO_CLEAR=1 leaves the raider's wall spring in place (it then knocks later
## cheese off Route 1). Results: OUT/playtest.log and OUT/results.json.

const DT := 1.0 / 60.0
const SETTINGS := {"mode": "race", "seed": 4242, "goal": 30, "arena": "the_office_desk", "moon_cheese": true,
	"team": 0, "class": "builder", "team_size": 1}

var m: Match
var s: GameSession          # (shots only)
var b: Rat                  # the builder (Blue)
var out := ""
var shots := false
var lines: PackedStringArray = []
var toasts: Array = []      # [time, text]
var fxlog: Array = []       # [time, kind, pos]
var used: Dictionary = {}   # gizmo -> [route, job]
var results: Array = []
var _cam_from := Vector3.ZERO
var _cam_at := Vector3.ZERO


# ------------------------------------------------------------------ log

func say(t: String) -> void:
	var line := "[%6.1f] %s" % [m.time if m != null else 0.0, t]
	print(line)
	lines.append(line)


func use(g: String, route: String, job: String) -> void:
	if not used.has(g):
		used[g] = []
	used[g].append([route, job])


# ------------------------------------------------------------------ world

func top(x: int, z: int) -> int:
	## The highest solid block in a column (below the sky).
	for y in range(60, 0, -1):
		if Blocks.SOLID[m.world.get_cell(Vector3i(x, y, z))] != 0:
			return y
	return 0


func stand(cell: Vector3i) -> void:
	## Put the builder within reach of `cell` (a player would walk there),
	## a little to one side so it is never in the way of what it places.
	b.position = Vector3(cell) + Vector3(0.5, 1.3, -1.2)
	b.vel = Vector3.ZERO
	b.stun = 0.0
	b.throw_cd = 0.0


func aim_at(cell: Vector3i, n: Vector3i) -> Dictionary:
	return {"cell": cell, "normal": n, "point": Vector3(cell) + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.5}


func place(g: String, aimed: Vector3i, n: Vector3i, edge := Vector3.ZERO, route := "", job := "") -> bool:
	## A click with gizmo `g` at the face `n` of block `aimed` (edge: the
	## direction a conveyor, angle spring or floor gizmo faces).
	stand(aimed + n)
	b.equipped = g
	b.gadgets[g] = 99
	var look := (Vector3(aimed) + Vector3(0.5, 0.5, 0.5) - b.eye()).normalized()
	var why := m.try_use_equipped(b, aim_at(aimed, n), look, false, edge)
	if why != "":
		say("  PLACE FAIL %s at %s+%s: %s" % [g, aimed, n, why])
		return false
	if route != "":
		use(g, route, job)
	return true


func floor_gizmo(g: String, cell: Vector3i, edge := Vector3.ZERO, route := "", job := "") -> bool:
	## A gizmo standing in `cell`, on the block under it.
	return place(g, cell + Vector3i.DOWN, Vector3i.UP, edge, route, job)


func block(cell: Vector3i, mat := "stone") -> bool:
	stand(cell)
	b.mats[mat] = 99
	var why := m.try_place_mat(b, cell, mat)
	if why != "":
		say("  BLOCK FAIL %s at %s: %s" % [mat, cell, why])
		return false
	return true


func dig(cell: Vector3i) -> bool:
	## Dig a block out (as many hits as it takes).
	stand(cell + Vector3i.UP)
	for i in 40:
		if Blocks.SOLID[m.world.get_cell(cell)] == 0 and m.world.get_cell(cell) == Blocks.AIR:
			return true
		b.dig_cd = 0.0
		m.try_dig(b, cell)
	var ok := m.world.get_cell(cell) == Blocks.AIR
	if not ok:
		say("  DIG FAIL at %s (%s)" % [cell, Blocks.block_name(m.world.get_cell(cell))])
	return ok


func belt(from: Vector3i, to: Vector3i, route := "", job := "") -> int:
	## A straight run of conveyor from `from` to `to` (cells the belt lies in),
	## running toward `to`. Returns how many went down.
	var d := to - from
	var step := Vector3i(signi(d.x), 0, signi(d.z))
	var dir := Vector3(step)
	var c := from
	var n := 0
	while true:
		if floor_gizmo("conveyor", c, dir):
			n += 1
		if c == to:
			break
		c += step
	if route != "":
		use("conveyor", route, job)
	return n


func throw(g: String, from: Vector3, at: Vector3, route := "", job := "", gentle := false) -> bool:
	b.position = from
	b.vel = Vector3.ZERO
	b.throw_cd = 0.0
	b.equipped = g
	b.gadgets[g] = 99
	var look := (at - b.eye()).normalized()
	var why := m.try_use_equipped(b, {}, look, gentle)
	if why != "":
		say("  THROW FAIL %s: %s" % [g, why])
		return false
	if route != "":
		use(g, route, job)
	return true


func park() -> void:
	## The builder waits inside its own base, out of the way.
	b.flying = false
	b.position = MapGenerator.spawn_point(0) + Vector3(0, 0.1, 0)
	b.vel = Vector3.ZERO


func step(seconds: float) -> void:
	for i in int(seconds / DT):
		m.step(DT)


# ------------------------------------------------------------------ watching a moon cheese

func moons() -> Array:
	var outp: Array = []
	for p in m.pickups:
		if MoonCheese.is_moon(p.kind):
			outp.append(p)
	return outp


func wait_drop(spot: int, max_s := 70.0) -> Match.Pickup:
	## Step the match until the Moon Cheese system drops one on `spot`.
	for i in int(max_s / DT):
		m.step(DT)
		for p: Match.Pickup in moons():
			if p.moon_spot == spot:
				return p
	return null


func follow(p: Match.Pickup, label: String, max_s := 90.0) -> Dictionary:
	## Step until `p` banks, crumbles or gets stuck; log its trip.
	var r := {"route": label, "kind": p.kind, "banked": false, "t0": m.time, "events": [], "path": []}
	var scores_before := [m.scores[0], m.scores[1]]
	var bank_before := [int(m.team_bank[0]["scrap"]), int(m.team_bank[1]["scrap"])]
	var toast_from := toasts.size()
	var fx_from := fxlog.size()
	var still := 0.0
	var last := p.pos
	var gone := false
	var peak_n := 0
	var idle_seen := p.moon_idle
	var idle_cancel_at := -1.0
	for i in int(max_s / DT):
		m.step(DT)
		if not m.pickups.has(p):
			gone = true
			break
		peak_n = maxi(peak_n, p.express_n)
		if idle_cancel_at < 0.0 and p.express:
			idle_cancel_at = m.time - float(r["t0"])
		if i % 15 == 0:
			r["path"].append([snappedf(m.time - float(r["t0"]), 0.01), p.pos.snapped(Vector3.ONE * 0.01), p.express_n, p.zip >= 0, p.rig])
		var moved := p.pos.distance_to(last)
		last = p.pos
		still = still + DT if moved < 0.002 and not p.rig and p.zip < 0 else 0.0
		if still > 6.0:
			r["stuck"] = p.pos.snapped(Vector3.ONE * 0.01)
			say("  %s: STUCK at %s (express %s, %d gizmos, idle %.1f)" % [label, p.pos.snapped(Vector3.ONE * 0.01), p.express, p.express_n, p.moon_idle])
			break
	r["time"] = snappedf(m.time - float(r["t0"]), 0.1)
	r["gizmos"] = peak_n
	r["idle_cancelled_after"] = snappedf(idle_cancel_at, 0.01)
	r["idle_budget_at_start"] = snappedf(idle_seen, 0.1)
	r["end_pos"] = p.pos.snapped(Vector3.ONE * 0.01)
	r["points"] = [m.scores[0] - int(scores_before[0]), m.scores[1] - int(scores_before[1])]
	r["scrap"] = [int(m.team_bank[0]["scrap"]) - int(bank_before[0]), int(m.team_bank[1]["scrap"]) - int(bank_before[1])]
	r["banked"] = gone and (int(r["points"][0]) + int(r["points"][1])) > 0
	r["crumbled"] = false
	for f: Array in fxlog.slice(fx_from):
		r["events"].append("%.1f %s" % [float(f[0]) - float(r["t0"]), f[1]])
		if f[1] == "moon_fade":
			r["crumbled"] = true
	r["toasts"] = []
	for t: Array in toasts.slice(toast_from):
		r["toasts"].append(t[1])
	say("  %s: %s after %.1f s, %d gizmos, points %s, scrap %s, end %s%s" % [label,
		"BANKED" if r["banked"] else ("CRUMBLED" if r["crumbled"] else ("GONE" if gone else "NOT BANKED")),
		r["time"], peak_n, r["points"], r["scrap"], r["end_pos"],
		"" if r["toasts"].is_empty() else "  toasts: " + str(r["toasts"])])
	return r


# ------------------------------------------------------------------ screenshots

func shot(n: String, from: Vector3, at: Vector3, frames := 20) -> void:
	if not shots:
		return
	_cam_from = from
	_cam_at = at
	for i in frames:
		_aim()
		await get_tree().process_frame
	_aim()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	say("  shot %s" % n)


func _aim() -> void:
	s.player.position = _cam_from
	s.player.prev_pos = _cam_from     # (drawn between ticks; the match isn't stepping during a shot)
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	for c in s.ctl.cam.get_children():
		if c is ViewModel:
			c.visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var d := _cam_at - (_cam_from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


# ------------------------------------------------------------------ setup

func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://moon_routes"
	DirAccess.make_dir_recursive_absolute(out)
	shots = OS.get_environment("SHOTS") != ""
	if shots:
		var main: Node = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		for i in 5:
			await get_tree().process_frame
		main.start_match(SETTINGS)
		while main.session == null or not main.session.loaded:
			await get_tree().process_frame
		for i in 900:
			await get_tree().process_frame
			if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
				break
		s = main.session
		s.hud.hud_hidden = true
		m = s.m
		m.auto_step = false
	else:
		m = Match.new()
		m.auto_step = false
		add_child(m)
		m.setup(SETTINGS, false)
	m.toast.connect(func(t: String, team: int) -> void:
		toasts.append([m.time, t])
		say("  toast (team %d): %s" % [team, t]))
	m.fx.connect(func(k: String, pos: Vector3, _d: Variant) -> void:
		if raid_log.has("start") and m.time < float(raid_log["start"]) + 9.0 and not k.begins_with("moon") and not k.begins_with("express"):
			if not raid_log.has("fx"):
				raid_log["fx"] = []
			(raid_log["fx"] as Array).append("%.1f %s %s" % [m.time - float(raid_log["start"]), k, pos.snapped(Vector3.ONE * 0.1)])
		if k.begins_with("moon") or k.begins_with("zip") or k.begins_with("scissor") or k.begins_with("sticky") \
				or k == "fan_boost" or k == "spring" or k == "express" or k == "express_bank" or k == "tele_jam":
			fxlog.append([m.time, k, pos]))
	# just us: the builder (and, for the hijack route, a scripted enemy)
	for r in m.rats.duplicate():
		if r.is_bot or (s != null and r != s.player):
			m.remove_rat(r)
	b = s.player if s != null else m.spawn_rat(0, "builder", false)
	b.scrap = 999
	say("Moon route playtest: %s, seed %d. Moon spots %s. Blue base zone %s" % [SETTINGS["arena"], SETTINGS["seed"], m.moon.spots, MapGenerator.base_zone(0)])
	say("solid? fan %d grabber %d hand %d zip anchor %d teleporter %d aspring %d spring %d highway %d" % [
		Blocks.SOLID[Blocks.FAN_XP], Blocks.SOLID[Blocks.GRAB_XP], Blocks.SOLID[Blocks.HAND_XP], Blocks.SOLID[Blocks.ZIP_ANCHOR],
		Blocks.SOLID[Blocks.TELE_IN_BLUE], Blocks.SOLID[Blocks.ASPRING_XP], Blocks.SOLID[Blocks.SPRING], Blocks.SOLID[Blocks.HIGHWAY]])
	await build_all()
	await run_match()
	_write()
	get_tree().quit()


# ------------------------------------------------------------------ the builds

const UP := Vector3i.UP
const BLUE_TRAP_Z := 50     # the enemy raider's lane (z = 50) toward the x = 63 belt


func build_all() -> void:
	var R1 := "1 centre"
	# Route 1: the centre Celestial Moon Cheese to the Blue base, 14 gizmos.
	floor_gizmo("aspring", Vector3i(63, 32, 63), Vector3(0, 0, -1), R1, "throws the landed Celestial cheese north onto the belt")
	# (the belt runs from z = 60 so the red-side zip-line of Route 3 can drop onto it too)
	belt(Vector3i(63, 32, 60), Vector3i(63, 32, 45), R1, "the north run from the centre pad")
	floor_gizmo("wallspring", Vector3i(64, 32, 44), Vector3.ZERO, R1, "kicks the cheese west at the end of the north run")
	belt(Vector3i(57, 32, 44), Vector3i(42, 32, 44), R1, "three west lanes catch the wall-spring kick")
	floor_gizmo("conveyor", Vector3i(41, 32, 44), Vector3(0, 0, -1))
	belt(Vector3i(57, 32, 43), Vector3i(38, 32, 43))
	belt(Vector3i(57, 32, 42), Vector3i(40, 32, 42))
	floor_gizmo("conveyor", Vector3i(39, 32, 42), Vector3(0, 0, 1))
	dig(Vector3i(37, 31, 43))
	floor_gizmo("spring", Vector3i(37, 31, 43), Vector3.ZERO, R1, "launches the cheese straight up beside the big box")
	block(Vector3i(35, 32, 43)); block(Vector3i(34, 32, 43)); block(Vector3i(34, 32, 42))
	floor_gizmo("grabber", Vector3i(35, 33, 43), Vector3(1, 0, 0), R1, "catches the spring launch and sets it on the raised track")
	place("conveyor", Vector3i(34, 32, 43), UP, Vector3(0, 0, -1))
	place("fan", Vector3i(33, 31, 42), UP, Vector3.UP, R1, "blows the cheese up the side of the box")
	place("conveyor", Vector3i(34, 32, 42), UP, Vector3(-1, 0, 0))
	place("stickyhand", Vector3i(33, 40, 44), Vector3i(0, 0, -1), Vector3.ZERO, R1, "reels the cheese off the fan stream onto the box top")
	place("ladder", Vector3i(30, 32, 44), Vector3i(0, 0, -1), Vector3.ZERO, R1, "lets the builder climb the box to build on top")
	belt(Vector3i(33, 41, 45), Vector3i(25, 41, 45), R1, "the box-top run to the zip-line")
	place("zipline", Vector3i(24, 40, 45), UP, Vector3.ZERO, R1, "start anchor on the box edge")
	block(Vector3i(11, 32, 31)); block(Vector3i(11, 33, 31))
	place("zipline", Vector3i(11, 33, 31), Vector3i(1, 0, 0), Vector3.ZERO, R1, "end anchor on a post, over the home belt (downhill ride)")
	belt(Vector3i(12, 32, 31), Vector3i(12, 32, 16), R1, "the home run south")
	dig(Vector3i(12, 31, 15))
	floor_gizmo("aspring", Vector3i(12, 31, 15), Vector3(0, 0, -1), R1, "throws the cheese over the base frame into the vault zone")

	# Route 2: the Blue side cheese, blasted west onto a belt that joins the
	# home run (impulse on drop 1, Mobile TNT on drop 2, a TNT block on drop 3).
	var R2 := "2 blue side"
	belt(Vector3i(35, 32, 40), Vector3i(13, 32, 40), R2, "catches the blasted side cheese and runs it west")
	belt(Vector3i(12, 32, 40), Vector3i(12, 32, 32), R2, "turns south and joins the Route 1 home run")

	# Route 3: the Red side cheese hijacked to Blue: belts out of the red
	# spot, a flat zip-line across the middle, onto Route 1's north run.
	var R3 := "3 red side (long, hijack)"
	var red := Vector3i(m.moon.spots[2].floor())
	say("red side spot cell %s, blue side %s" % [red, Vector3i(m.moon.spots[1].floor())])
	floor_gizmo("conveyor", red, Vector3(0, 0, 1), R3, "a belt laid right on the red drop pad")
	belt(Vector3i(red.x, 32, 88), Vector3i(71, 32, 88), R3, "the long run west")
	belt(Vector3i(70, 32, 88), Vector3i(70, 32, 87), R3, "turns south into the zip-line start anchor")
	place("zipline", Vector3i(70, 31, 86), UP, Vector3.ZERO, R3, "start anchor on the floor at the belt's end")
	block(Vector3i(65, 32, 60)); block(Vector3i(65, 33, 60))
	place("zipline", Vector3i(65, 33, 60), Vector3i(-1, 0, 0), Vector3.ZERO, R3, "end anchor on a post (flat line, spool-driven) over the north run")
	floor_gizmo("conveyor", Vector3i(64, 32, 60), Vector3(-1, 0, 0), R3, "drops the zip-line's cheese onto the north run")
	floor_gizmo("conveyor", Vector3i(64, 32, 59), Vector3(-1, 0, 0))   # (a second catch cell: the zip throws cheese past one)

	# Route 4 defences: traps on the lane a raider takes to the north run.
	var R4 := "4 raid defence"
	floor_gizmo("squeaker", Vector3i(71, 32, BLUE_TRAP_Z), Vector3.ZERO, R4, "warns Blue when the raider steps on it")
	floor_gizmo("trap", Vector3i(70, 32, BLUE_TRAP_Z), Vector3.ZERO, R4, "snaps the raider")
	floor_gizmo("sticky", Vector3i(69, 32, BLUE_TRAP_Z), Vector3.ZERO, R4, "glues the raider")
	floor_gizmo("pitfall", Vector3i(68, 32, BLUE_TRAP_Z), Vector3.ZERO, R4, "drops the raider into a pit")
	block(Vector3i(67, 32, BLUE_TRAP_Z + 1)); block(Vector3i(67, 33, BLUE_TRAP_Z + 1)); block(Vector3i(67, 34, BLUE_TRAP_Z + 1))
	block(Vector3i(66, 34, BLUE_TRAP_Z + 1)); block(Vector3i(66, 34, BLUE_TRAP_Z))
	place("paperweight", Vector3i(66, 34, BLUE_TRAP_Z), Vector3i.DOWN, Vector3.ZERO, R4, "hangs over the lane and squishes the raider")
	floor_gizmo("decoy", Vector3i(74, 32, 46), Vector3.ZERO, R4, "fake cheese off to the side to pull a red bot away from the route")
	floor_gizmo("stash", Vector3i(58, 32, 47), Vector3.ZERO, R4, "the builder's team stash by the build site")
	floor_gizmo("highway", Vector3i(62, 32, 47), Vector3(1, 0, 0), R4, "a fast lane for the builder back to the north run (rats only)")
	# Route 5 prep: a teleporter pair so the builder gets home from the build site
	place("teleporter", Vector3i(60, 31, 47), UP, Vector3.ZERO, "5 broken", "entrance by the build site; the builder rides it home")
	place("teleporter", Vector3i(16, 31, 16), UP, Vector3.ZERO, "5 broken", "exit by the base")
	park()
	say("build done: %d gizmo kinds used" % used.size())


# ------------------------------------------------------------------ the match

var tracks: Array = []        # [{p, label, t0, path, ...}]
var drop_no := 0
var raider: Rat
var red_bot: Rat
var raid_log: Dictionary = {}
var done_events: Dictionary = {}


func label_for(p: Match.Pickup) -> String:
	match p.moon_spot:
		0:
			return ["1 centre", "4 centre under raid", "5 broken: zip anchor dug out mid-ride", "centre (drop 4)"][mini(drop_no - 1, 3)]
		1:
			return ["2 blue side + impulse", "2 blue side + Mobile TNT", "2 blue side + TNT block", "5 broken: blue side + impulse through a belt gap"][mini(drop_no - 1, 3)]
		_:
			return "5 broken: red side through a belt gap" if drop_no == 3 else "3 red side (long, hijack) #%d" % drop_no


func once(key: String) -> bool:
	if done_events.has(key):
		return false
	done_events[key] = true
	return true


func run_match() -> void:
	var last_drop_t := -100.0
	while m.time < 292.0:
		var before := [m.scores[0], m.scores[1], int(m.team_bank[0]["scrap"]), int(m.team_bank[1]["scrap"])]
		var toast_from := toasts.size()
		m.step(DT)
		# new moons
		for p: Match.Pickup in moons():
			if tracks.any(func(t: Dictionary) -> bool: return t["p"] == p):
				continue
			if m.time - last_drop_t > 5.0:
				drop_no += 1
				last_drop_t = m.time
				say("DROP #%d" % drop_no)
			var t := {"p": p, "label": label_for(p), "kind": p.kind, "t0": m.time, "path": [], "max_n": 0,
				"idle_start": snappedf(p.moon_idle, 0.1), "idle_cancel": -1.0, "landed": -1.0, "still": 0.0, "last": p.pos, "events": []}
			tracks.append(t)
			say("  new %s on spot %d -> %s" % [p.kind, p.moon_spot, t["label"]])
		# per-moon tracking
		var vanished: Array = []
		for t: Dictionary in tracks:
			if t.has("end"):
				continue
			var p: Match.Pickup = t["p"]
			if not m.pickups.has(p):
				vanished.append(t)
				continue
			t["max_n"] = maxi(int(t["max_n"]), p.express_n)
			if float(t["idle_cancel"]) < 0.0 and p.express:
				t["idle_cancel"] = snappedf(m.time - float(t["t0"]), 0.01)
			if float(t["landed"]) < 0.0 and p.vel.length() < 0.05 and p.pos.y < 34.0:
				t["landed"] = m.time
			if int(m.time * 60.0) % 15 == 0:
				t["path"].append([snappedf(m.time - float(t["t0"]), 0.01), p.pos.snapped(Vector3.ONE * 0.01), p.express_n, p.zip >= 0, p.rig])
			var moved: float = p.pos.distance_to(t["last"])
			t["last"] = p.pos
			t["still"] = float(t["still"]) + DT if moved < 0.002 and not p.rig and p.zip < 0 else 0.0
			if float(t["still"]) > 8.0 and p.express and not t.has("stuck"):
				t["stuck"] = p.pos.snapped(Vector3.ONE * 0.01)
				say("  %s: STUCK at %s after %.1f s (express, %d gizmos, idle timer %.1f, spot still taken: %s)" % [t["label"], t["stuck"],
					m.time - float(t["t0"]), p.express_n, p.moon_idle, m.moon.active_on(p.moon_spot)])
		for t: Dictionary in vanished:
			var p: Match.Pickup = t["p"]
			t["end"] = m.time
			t["time"] = snappedf(m.time - float(t["t0"]), 0.1)
			t["end_pos"] = p.pos.snapped(Vector3.ONE * 0.01)
			var share := 1.0 / vanished.size()
			t["points"] = [m.scores[0] - int(before[0]), m.scores[1] - int(before[1])]
			t["scrap"] = [int(m.team_bank[0]["scrap"]) - int(before[2]), int(m.team_bank[1]["scrap"]) - int(before[3])]
			t["banked"] = (int(t["points"][0]) + int(t["points"][1])) > 0
			t["toasts"] = []
			for x: Array in toasts.slice(toast_from):
				t["toasts"].append(x[1])
			t["crumbled"] = not t["banked"]
			say("  %s: %s after %.1f s, %d gizmos, points %s, scrap %s, end %s %s%s" % [t["label"], "BANKED" if t["banked"] else "GONE (crumbled/redropped)",
				t["time"], t["max_n"], t["points"], t["scrap"], t["end_pos"], "" if share == 1.0 else "(shared frame) ", t["toasts"]])
		_events()
		if shots:
			await _maybe_shot()
	await paw_check()
	# whatever is still out at the end
	for t: Dictionary in tracks:
		if not t.has("end"):
			var p: Match.Pickup = t["p"]
			t["time"] = snappedf(m.time - float(t["t0"]), 0.1)
			t["end_pos"] = p.pos.snapped(Vector3.ONE * 0.01)
			t["banked"] = false
			t["still_out"] = true
			t["express_at_end"] = p.express
			t["idle_left"] = snappedf(p.moon_idle, 0.1)
			say("  %s: STILL OUT at the end at %s (express %s, %d gizmos, idle left %.1f)" % [t["label"], t["end_pos"], p.express, p.express_n, p.moon_idle])
	for t: Dictionary in tracks:
		var r := t.duplicate()
		r.erase("p")
		r.erase("last")
		r["t0"] = snappedf(float(r["t0"]), 0.1)
		results.append(r)
	results.append({"route": "raid", "log": raid_log})


# [time, file name, target (Vector3, "raider", or a route label prefix), camera offset from the target]
const SHOTS := [
	[1.0, "01_route1_overview", Vector3(38, 36, 44), Vector3(16, 22, 28)],
	[46.9, "02_centre_angle_spring_throw", "1 centre", Vector3(8, 4, 6)],
	[54.3, "03_red_side_zipline_ride", "3 red side", Vector3(-6, 4, 5)],
	[55.2, "04_spring_and_scissor_grabber", "1 centre", Vector3(6, 4, -6)],
	[57.6, "05_fan_lift_and_sticky_hand", "1 centre", Vector3(-5, 3, -6)],
	[62.0, "06_zipline_downhill", "1 centre", Vector3(6, 3, -6)],
	[66.5, "07_home_run", "1 centre", Vector3(5, 5, 5)],
	[68.7, "08_bank_into_base", Vector3(10, 33, 10), Vector3(10, 8, 6)],
	[106.6, "09_raider_in_the_traps", "raider", Vector3(4, 4, -7)],
	[168.5, "10_tnt_block_blast", Vector3(37, 32.5, 40.5), Vector3(7, 6, -7)],
	[183.0, "11_zip_anchor_dug_out_fall", "5 broken: zip", Vector3(6, 4, -6)],
	[200.0, "12_stuck_at_belt_gap", Vector3(12.6, 32.2, 24.4), Vector3(4, 4, 4)],
	[290.0, "13_stranded_on_box_top", Vector3(24.4, 41.2, 45.1), Vector3(5, 4, 5)],
	[290.5, "14_stranded_after_tnt", Vector3(30.2, 32.2, 42.9), Vector3(5, 4, -5)],
]
var _shot_i := 0


func _maybe_shot() -> void:
	while _shot_i < SHOTS.size() and m.time >= float(SHOTS[_shot_i][0]):
		var e: Array = SHOTS[_shot_i]
		_shot_i += 1
		var at := Vector3.ZERO
		var target: Variant = e[2]
		if target is Vector3:
			at = target
		elif target == "raider":
			if raider == null:
				continue
			at = raider.position
		else:
			var found := false
			for t: Dictionary in tracks:
				if String(t["label"]).begins_with(String(target)) and not t.has("end"):
					at = (t["p"] as Match.Pickup).pos
					found = true
			if not found:
				continue
		await shot(e[1], at + Vector3(e[3]), at)
		park()


func paw_check() -> void:
	## Rat paws can't pick Moon Cheese up: walk the builder into a stranded one.
	for t: Dictionary in tracks:
		if t.has("end") or t.has("paw"):
			continue
		var p: Match.Pickup = t["p"]
		var was := p.pos
		var hot_before := fxlog.filter(func(f: Array) -> bool: return f[1] == "moon_hot").size()
		b.position = p.pos + Vector3(1.2, 0.2, 0)
		b.vel = Vector3.ZERO
		for i in 90:
			b.wish = (p.pos - b.position).normalized() * Vector3(1, 0, 1)
			m.step(DT)
		b.wish = Vector3.ZERO
		t["paw"] = {"still_on_map": m.pickups.has(p), "moved": snappedf(p.pos.distance_to(was), 0.01),
			"hot_puffs": fxlog.filter(func(f: Array) -> bool: return f[1] == "moon_hot").size() - hot_before}
		say("  paw check on %s: %s" % [t["label"], t["paw"]])
		park()
		break


func _moon_on(spot: int) -> Match.Pickup:
	for p: Match.Pickup in moons():
		if p.moon_spot == spot:
			return p
	return null


func _events() -> void:
	## The schedule: what the builder (and the raider) do, keyed on the drops.
	var blue := _moon_on(1)
	if blue != null and blue.vel.length() < 0.05 and not blue.express:
		if (drop_no == 1 and once("impulse")) or (drop_no == 4 and once("impulse4")):
			say("  builder sets an Impulse Grenade at its feet just east of the blue side cheese")
			throw("impulse", blue.pos + Vector3(1.1, 0.15, 0), blue.pos + Vector3(-1, 0, 0), "2 blue side", "blasts the landed side cheese west onto the belt", true)
			park()
		elif drop_no == 2 and once("dynamite"):
			say("  builder lobs Mobile TNT just east of the blue side cheese")
			throw("dynamite", blue.pos + Vector3(2.5, 0.2, 0), blue.pos + Vector3(-0.2, -0.6, 0), "2 blue side", "blast the side cheese west (3 s fuse)", true)
			park()
		elif drop_no == 3 and once("tnt"):
			say("  builder puts a TNT block east of the blue side cheese and lights it")
			if floor_gizmo("tnt", Vector3i(39, 32, 39), Vector3.ZERO, "2 blue side", "a TNT block blasts the side cheese west"):
				stand(Vector3i(39, 32, 39))
				b.dig_cd = 0.0
				m.try_dig(b, Vector3i(39, 32, 39))   # (hitting a TNT block lights it)
				say("  TNT lit: %s" % m.tnt.has(Vector3i(39, 32, 39)))
			park()
	# after the Mobile TNT: white-out the cracked blocks round the blast
	if done_events.has("dynamite") and not done_events.has("whiteout") and m.time > float(_t_of("dynamite")) + 6.0:
		once("whiteout")
		var cracked := _cracked_near(Vector3i(36, 32, 40), 4)
		say("  cracked blocks round the Mobile TNT blast: %d; builder throws White-Out" % cracked)
		throw("whiteout", Vector3(39.5, 33.3, 38.5), Vector3(36.5, 31.5, 40.5), "2 blue side", "mends the blocks the blasts cracked next to the belt")
		park()
		raid_log["whiteout_cracked_before"] = cracked
	if done_events.has("whiteout") and not done_events.has("whiteout_after") and m.time > float(_t_of("whiteout")) + 3.0:
		once("whiteout_after")
		raid_log["whiteout_cracked_after"] = _cracked_near(Vector3i(36, 32, 40), 4)
		raid_log["crater_cells_filled"] = fill_pad()
		say("  cracked blocks after White-Out: %d" % int(raid_log["whiteout_cracked_after"]))
	# drop 2: the raid on the centre route
	if drop_no == 2 and once("raid"):
		raider = m.spawn_rat(1, "builder", false)
		raider.position = Vector3(76.5, 32.3, BLUE_TRAP_Z + 0.5)
		raider.display_name = "Raider"
		raid_log["start"] = m.time
		red_bot = m.spawn_rat(1, "scout", true)
		red_bot.position = Vector3(80.5, 32.3, 46.5)
		raid_log["bot_min_to_decoy"] = 999.0
		say("  a red Raider walks west along z = %d toward the north run; a red bot spawns near the decoy" % BLUE_TRAP_Z)
		# the builder winds up a decoy rat walking toward the red side as bait
		b.position = Vector3(66.5, 32.3, 44.5)
		b.throw_cd = 0.0
		b.equipped = "windup"
		b.gadgets["windup"] = 9
		var why := m.try_use_equipped(b, {}, Vector3(1, 0, 0.2).normalized(), false)
		say("  wind-up decoy: %s" % ("set off east" if why == "" else why))
		if why == "":
			use("windup", "4 raid defence", "a wind-up rat marching east as bait for red")
		park()
	if raider != null and m.rats.has(raider):
		_drive_raider()
	# counterplay: the builder digs the raider's wall spring back out
	if OS.get_environment("NO_CLEAR") == "" and raid_log.has("reached") and m.time > float(raid_log["start"]) + float(raid_log["reached"]) + 3.0 and once("unhijack"):
		raid_log["spring_cleared_at"] = snappedf(m.time - float(raid_log["start"]), 0.1)
		say("  builder digs the raider's wall spring out: %s" % dig(Vector3i(62, 32, BLUE_TRAP_Z)))
		park()
	if red_bot != null and m.rats.has(red_bot):
		raid_log["bot_min_to_decoy"] = minf(float(raid_log["bot_min_to_decoy"]), red_bot.position.distance_to(Vector3(74.5, 32.2, 46.5)))
	if done_events.has("tnt") and m.time > float(_t_of("tnt")) + 8.0 and once("tnt_fill"):
		raid_log["crater_cells_filled_after_tnt"] = fill_pad()
	# drop 3: dig the zip start anchor out mid-ride; drop 4: a belt gap on the home run
	if drop_no == 3 and once("gap"):
		dig(Vector3i(12, 32, 24))
		floor_gizmo("highway", Vector3i(12, 32, 24), Vector3(0, 0, -1), "5 broken", "lies in the belt gap: carries rats, not cheese")
		say("  Route 5: belt cell (12,32,24) dug out, a highway laid in the gap")
		park()
	var c := _moon_on(0)
	if drop_no == 3 and c != null and c.zip >= 0 and c.pos.x < 19.0 and once("snap"):
		say("  Route 5: the centre cheese is riding the zip-line at %s: builder digs out the start anchor" % c.pos.snapped(Vector3.ONE * 0.01))
		dig(Vector3i(24, 41, 45))
		raid_log["zip_snap_at"] = c.pos.snapped(Vector3.ONE * 0.01)
		park()
	# the builder rides the teleporter home once (rats only)
	if drop_no == 1 and m.time > 60.0 and once("tele"):
		b.position = Vector3(60.5, 32.05, 47.5)
		b.vel = Vector3.ZERO
		raid_log["tele_start"] = m.time
	if done_events.has("tele") and not done_events.has("tele_done"):
		b.vel.x = 0.0
		b.vel.z = 0.0
		b.wish = Vector3.ZERO
		if b.position.distance_to(Vector3(16.5, 32, 16.5)) < 1.5:
			once("tele_done")
			raid_log["tele_trip_s"] = snappedf(m.time - float(raid_log["tele_start"]), 0.1)
			say("  builder came out of the teleporter exit after %.1f s" % float(raid_log["tele_trip_s"]))
			park()
		elif m.time - float(raid_log["tele_start"]) > 12.0:
			once("tele_done")
			raid_log["tele_trip_s"] = -1.0
			say("  builder did NOT get teleported (at %s)" % b.position.snapped(Vector3.ONE * 0.01))
			park()


var _event_t: Dictionary = {}


func fill_pad() -> int:
	## A blast dug a crater in the blue drop pad: the builder fills it in.
	var filled := 0
	for x in range(33, 42):
		for z in range(37, 43):
			if m.world.get_cell(Vector3i(x, 31, z)) == Blocks.AIR and block(Vector3i(x, 31, z), "dirt"):
				filled += 1
	say("  builder fills %d crater cells round the blue drop pad" % filled)
	park()
	return filled


func _t_of(key: String) -> float:
	if not _event_t.has(key):
		_event_t[key] = m.time
	return float(_event_t[key])


func _cracked_near(c: Vector3i, r: int) -> int:
	var n := 0
	for x in range(c.x - r, c.x + r + 1):
		for y in range(c.y - 2, c.y + 3):
			for z in range(c.z - r, c.z + r + 1):
				if m.world.damage.has(Vector3i(x, y, z)):
					n += 1
	return n


func _drive_raider() -> void:
	var goal := Vector3(60.9, 32.0, BLUE_TRAP_Z + 0.5)   # across the belt: a wall spring west of it kicks the cheese east
	var d := goal - raider.position
	d.y = 0.0
	if not raid_log.has("stunned_by"):
		raid_log["stunned_by"] = []
	if raider.stun > 0.0 and (raid_log["stunned_by"] as Array).size() < 12 and not raid_log.has("stun_now"):
		raid_log["stun_now"] = true
		(raid_log["stunned_by"] as Array).append("%.1f s: stun %.1f at %s" % [m.time - float(raid_log["start"]), raider.stun, raider.position.snapped(Vector3.ONE * 0.1)])
	if raider.stun <= 0.0:
		raid_log.erase("stun_now")
	if d.length() < 0.6 and not raid_log.has("reached"):
		raid_log["reached"] = snappedf(m.time - float(raid_log["start"]), 0.1)
		raider.wish = Vector3.ZERO
		raider.equipped = "wallspring"
		raider.gadgets["wallspring"] = 9
		raider.vel = Vector3.ZERO
		var aimed := Vector3i(62, 31, BLUE_TRAP_Z)
		var look := (Vector3(aimed) + Vector3(0.5, 0.5, 0.5) - raider.eye()).normalized()
		var why := m.try_use_equipped(raider, aim_at(aimed, UP), look, false)
		raid_log["hijack_place"] = "placed a wall spring west of the north run (kicks cheese east)" if why == "" else why
		say("  Raider reached the north run after %.1f s: %s" % [float(raid_log["reached"]), raid_log["hijack_place"]])
		return
	if raid_log.has("reached"):
		raider.wish = Vector3.ZERO
		return
	raider.wish = d.normalized()
	raider.yaw = atan2(-d.x, -d.z)


func _write() -> void:
	var f := FileAccess.open("%s/playtest.log" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	var j := FileAccess.open("%s/results.json" % out, FileAccess.WRITE)
	j.store_string(JSON.stringify({"routes": results, "used": used}, "  "))
	say("wrote %s/playtest.log and results.json" % out)


