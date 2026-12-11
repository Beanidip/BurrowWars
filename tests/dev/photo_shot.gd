extends Node
## Dev shot for the photorealism pass: one arena, one or more camera marks,
## saved as PNGs (the verification loop in docs/PHOTOREALISM.md).
##   OUT=dir NAME=prefix ARENA=id [MODE=race|menagerie|capture] [GFX=photo|high|...]
##   SHOTS="name:fx,fy,fz:ax,ay,az;name2:..." [PAWS=1] [HUD=1] [WAIT=frames] [ITEM=pocket item]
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
	if OS.get_environment("ITEM") != "":
		s.player.equipped = OS.get_environment("ITEM")
	var paws := OS.get_environment("PAWS") == "1"
	for c in s.ctl.cam.get_children():
		if c is ViewModel and not paws:
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.visible = false
	if OS.get_environment("HUD") != "1" and s.hud != null:
		s.hud.process_mode = Node.PROCESS_MODE_DISABLED
		s.hud.visible = false
	var wait := int(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 24
	for shot: String in OS.get_environment("SHOTS").split(";", false):
		var p := shot.split(":")
		_from = _vec(p[1])
		_at = _vec(p[2])
		if OS.get_environment("RAT") != "":   # a bot posed side-on at the look-at point (RAT=<facing in degrees>)
			_model = s.m.rats[1]
			_model_at = _at
		for i in wait:
			_aim()
			await get_tree().process_frame
		_aim()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, prefix, p[0]])
		print("shot ", p[0], " from ", _from, " ground at centre ", _ground(VoxelWorld.SX / 2, VoxelWorld.SZ / 2))
	get_tree().quit()
