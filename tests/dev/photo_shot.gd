extends Node
## Dev shot for the photorealism pass: one arena, one or more camera marks,
## saved as PNGs (the verification loop in docs/PHOTOREALISM.md).
##   OUT=dir NAME=prefix ARENA=id [MODE=race|menagerie|capture] [GFX=photo|high|...]
##   SHOTS="name:fx,fy,fz:ax,ay,az;name2:..." [PAWS=1] [HUD=1] [WAIT=frames] [ITEM=pocket item] [POCKET=0..3] [PICK=item the pocket is flipped to] [LIGHTER=1]
##   [NIGHT=1] Menagerie: the dead of night. A mark named "cave" finds a crystal-lit cave;
##   a mark named "tunnel" digs a bent 1-wide tunnel five blocks down and looks along it
##   (no sky, no crystals: what a player sees in their own dig)
##   [RAT=yaw] a bot posed at the look-at point; [STAGE=x,z] a hero set laid out
##   round that column (conveyor, spring, printer, Moon Cheese, cheese; in
##   Menagerie a sentry and four machines too)
##   xvfb-run -a -s "-screen 0 1280x720x24" $G --rendering-method forward_plus --rendering-driver vulkan \
##     --path . res://tests/dev/photo_shot.tscn
## A mark's numbers are blocks; "c" in place of a number means the map's middle
## on that axis and "g" the ground height there plus the offset after it (g+2).

var s: GameSession
var _from := Vector3.ZERO
var _at := Vector3.ZERO
var _model: Rat
var _model_at := Vector3.ZERO


func _aim() -> void:
	s.player.position = _from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := _at - (_from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true
	if _model != null:
		_model.position = _model_at
		_model.vel = Vector3.ZERO
		_model.yaw = deg_to_rad(float(OS.get_environment("RAT")))
		_model.on_floor = true


func _ground(x: int, z: int) -> int:
	return s.m.world.surface_y(x, z) + 1


func _num(t: String, axis: int, x: float, z: float) -> float:
	t = t.strip_edges()
	if t.begins_with("c"):
		return [VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ][axis] * 0.5 + (float(t.substr(1)) if t.length() > 1 else 0.0)
	if t.begins_with("g"):
		return _ground(int(x), int(z)) + (float(t.substr(1)) if t.length() > 1 else 0.0)
	return float(t)


func _vec(t: String) -> Vector3:
	var p := t.split(",")
	var x := _num(p[0], 0, 0, 0)
	var z := _num(p[2], 2, 0, 0)
	return Vector3(x, _num(p[1], 1, x, z), z)


func _clear(a: Vector3, b: Vector3) -> bool:
	var w := s.m.world
	var n := int(a.distance_to(b) * 3.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if w.get_block(int(p.x), int(p.y), int(p.z)) != Blocks.AIR:
			return false
	return true


func _find_cave() -> Array:
	## The roomiest crystal-lit cave on our half: [camera position, look-at].
	## (A mark named "cave" in SHOTS uses it in place of its own numbers.)
	var w := s.m.world
	var best := []
	var best_room := 0
	var top := _ground(VoxelWorld.SX / 2, VoxelWorld.SZ / 2) - 6
	for x in range(8, VoxelWorld.SX - 8, 1):
		for z in range(8, VoxelWorld.SZ - 8, 1):
			for y in range(4, top):
				if w.get_block(x, y, z) != Blocks.GLOW or w.get_block(x + 1, y, z) != Blocks.AIR:
					continue
				var start := Vector3i(x + 1, y, z)
				var seen := {start: true}
				var todo: Array[Vector3i] = [start]
				var i := 0
				while i < todo.size() and todo.size() < 700:
					var c := todo[i]
					i += 1
					for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
						var q := c + d
						if not seen.has(q) and w.get_block(q.x, q.y, q.z) == Blocks.AIR and absi(q.x - x) < 14 and absi(q.z - z) < 14 and absi(q.y - y) < 5:
							seen[q] = true
							todo.append(q)
				if todo.size() <= best_room:
					continue
				var at := Vector3(x + 0.5, y + 0.5, z + 0.5)
				var cam := Vector3.ZERO
				var far := 0.0
				for c: Vector3i in todo:
					var p := Vector3(c) + Vector3(0.5, 0.2, 0.5)
					var dist := p.distance_to(at)
					if dist > far and dist < 11.0 and w.get_block(c.x, c.y - 1, c.z) != Blocks.AIR and w.get_block(c.x, c.y + 1, c.z) == Blocks.AIR and _clear(p + Vector3(0, 0.7, 0), at + Vector3(0.6, 0, 0)):
						far = dist
						cam = p
				if far > 5.0:
					best_room = todo.size()
					best = [cam, at]
	return best


func _floor(c: Vector3i) -> Vector3i:
	## The standing cell in this column nearest c.y (air over something solid).
	var w := s.m.world
	for dy: int in [0, -1, 1, -2, 2, -3, 3]:
		if w.get_block(c.x, c.y + dy, c.z) == Blocks.AIR and w.get_block(c.x, c.y + dy - 1, c.z) != Blocks.AIR:
			return Vector3i(c.x, c.y + dy, c.z)
	return Vector3i(c.x, -1, c.z)


func _dig_tunnel() -> Array:
	## A player's dig: steps down from the surface, a level run, a bend. [feet, look-at]
	var w := s.m.world
	var x0 := VoxelWorld.SX / 2 + 14
	var z0 := VoxelWorld.SZ / 2 + 5
	var y0 := maxi(4, _ground(x0, z0) - 5)
	for i in 5:
		for dy in 3:
			w.set_block(Vector3i(x0 + i, y0 + 4 - i + dy, z0), Blocks.AIR)
	for i in range(5, 15):
		for dy in 2:
			w.set_block(Vector3i(x0 + i, y0 + dy, z0), Blocks.AIR)
	for j in range(1, 7):
		for dy in 2:
			w.set_block(Vector3i(x0 + 14, y0 + dy, z0 + j), Blocks.AIR)
	return [Vector3(x0 + 8.5, y0, z0 + 0.5), Vector3(x0 + 14.5, y0 + 0.8, z0 + 0.5)]


var _keep_clear := Vector3.INF   # nothing is staged within 3.5 blocks of this (the cave camera)


func _put(c: Vector3i, id: int) -> void:
	var f := _floor(c)
	if f.y > 0 and Vector3(f).distance_to(_keep_clear) > 3.5:
		s.m.world.set_block(f, id)


func _stage(at: Vector3) -> void:
	## The hero props the references show, side by side on the floor at `at`
	## (at.y 0 = on the surface; in a cave, each lands on the floor near at.y).
	var m := s.m
	var c := Vector3i(int(at.x), int(at.y), int(at.z))
	if at.y < 0.5:
		c.y = _ground(c.x, c.z)
	for i in 3:
		_put(c + Vector3i(2 + i, 0, 1), Blocks.CONV_XP)
	_put(c + Vector3i(-2, 0, 1), Blocks.SPRING)
	_put(c + Vector3i(3, 0, -1), Blocks.TELE_IN_BLUE)
	_put(c + Vector3i(-3, 0, -2), Blocks.STASH_BLUE)
	var mf := _floor(c)
	if mf.y > 0:
		var moon := m.spawn_pickup(MoonCheese.BIG, Vector3(mf) + Vector3(0.5, 0.6, 0.5), Vector3.ZERO)
		moon.moon_idle = 9999.0
	for i in 3:
		var cf := _floor(c + Vector3i(-1 + i, 0, -2))
		if cf.y > 0:
			m.spawn_pickup("cheese", Vector3(cf) + Vector3(0.5, 0.4, 0.5), Vector3.ZERO)
	if m.menagerie.on:
		_put(c + Vector3i(-2, 0, -1), Blocks.SENTRY_SCRAP)
		var kinds := ["hound", "inkling", "clock_rat", "clamper"]
		for i in kinds.size():
			var af := _floor(c + Vector3i(1 + i, 0, -3))
			if af.y < 0:
				continue
			var a := m.menagerie.spawn(kinds[i], af + Vector3i(0, -1, 0), true)
			if a != null:
				a.position = Vector3(af) + Vector3(0.5, 0, 0.5)
				a.yaw = PI * 0.9


func _ready() -> void:
	var out := OS.get_environment("OUT")
	var prefix := OS.get_environment("NAME")
	DirAccess.make_dir_recursive_absolute(out)
	var gfx := OS.get_environment("GFX") if OS.get_environment("GFX") != "" else "photo"
	Config.set_value("graphics", gfx)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	main.start_match({"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 2,
		"arena": OS.get_environment("ARENA")})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	if OS.get_environment("POCKET") != "":   # (which pocket is in hand: 0 Tools, 1 Favorites, 2 Blocks, 3 Gizmos)
		s.ctl.sel = int(OS.get_environment("POCKET"))
	if OS.get_environment("ITEM") != "":
		s.player.equipped = OS.get_environment("ITEM")
	if OS.get_environment("PICK") != "":     # (which item the pocket in hand is flipped to, e.g. POCKET=0 PICK=wrench)
		s.ctl.picks[s.ctl.sel] = OS.get_environment("PICK")
	if OS.get_environment("LIGHTER") == "1":  # (the flip lighter out and lit in the left hand)
		s.ctl.lighter_on = true
	var paws := OS.get_environment("PAWS") == "1"
	for c in s.ctl.cam.get_children():
		if c is ViewModel and not paws:
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.visible = false
	if OS.get_environment("HUD") != "1" and s.hud != null:
		s.hud.process_mode = Node.PROCESS_MODE_DISABLED
		s.hud.visible = false
	if OS.get_environment("STAGE") != "" and OS.get_environment("STAGE") != "cave":
		var st := OS.get_environment("STAGE").split(",")
		_stage(Vector3(_num(st[0], 0, 0, 0), 0, _num(st[1], 2, 0, 0)))
		for i in 30:
			await get_tree().process_frame
	var wait := int(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 24
	for shot: String in OS.get_environment("SHOTS").split(";", false):
		var p := shot.split(":")
		if p[0].begins_with("cave"):
			var cave := _find_cave()
			if cave.is_empty():
				print("no cave found")
				continue
			_from = cave[0] + Vector3(0, 0.7, 0)
			_at = cave[1] + Vector3(0, -0.8, 0)
			if OS.get_environment("STAGE") == "cave":
				_keep_clear = _from
				_stage(cave[0].lerp(cave[1], 0.7))
		elif p[0].begins_with("tunnel"):
			var dig := _dig_tunnel()
			_from = dig[0]
			_at = dig[1]
		else:
			_from = _vec(p[1])
			_at = _vec(p[2])
		if OS.get_environment("RAT") != "":   # a bot posed side-on at the look-at point (RAT=<facing in degrees>)
			_model = s.m.rats[1]
			_model_at = _at
		for i in wait:
			_aim()
			if OS.get_environment("NIGHT") == "1" and s.m.menagerie.on:
				s.m.menagerie.night = true
				s.m.menagerie.phase_t = maxf(s.m.menagerie.phase_t, 30.0)
			await get_tree().process_frame
		_aim()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, prefix, p[0]])
		print("shot ", p[0], " from ", _from, " ground at centre ", _ground(VoxelWorld.SX / 2, VoxelWorld.SZ / 2))
	get_tree().quit()
