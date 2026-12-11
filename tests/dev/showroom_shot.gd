extends Node
## Dev shot for the Showroom arena: an overview and a walk down each section.
##   OUT=dir [GFX=high|lite|medium|low] [ONLY=name,name] xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/showroom_shot.tscn

var s: GameSession
var only: PackedStringArray = []
var _from := Vector3.ZERO
var _at := Vector3.ZERO


func snap(n: String, out: String, frames := 14) -> void:
	if not only.is_empty() and not only.has(n):
		return
	for i in frames:
		_aim()
		await get_tree().process_frame
	_aim()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func look(from: Vector3, at: Vector3) -> void:
	_from = from
	_at = at
	_aim()


func _aim() -> void:
	s.player.position = _from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := _at - (_from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://showroom_shots"
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("ONLY") != "":
		only = OS.get_environment("ONLY").split(",")
	var gfx := OS.get_environment("GFX")
	var was: Variant = Config.get_value("graphics")
	if gfx != "":
		Config.set_value("graphics", gfx)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "arena": "showroom", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	s.hud.hud_hidden = true
	var m := s.m
	m.auto_step = false
	for r in m.rats:
		if r != s.player:
			r.position = Vector3(4.5, 60, 4.5)
	for c in s.ctl.cam.get_children():
		if c is ViewModel:
			c.visible = false
	var f := float(MapGenerator.GROUND)
	look(Vector3(8, f + 26, 2), Vector3(44, f, 52))
	await snap("overview", out, 60)
	look(Vector3(24.5, f + 3.5, 5.5), Vector3(42, f + 0.5, 14))
	await snap("blocks", out, 30)
	look(Vector3(33.5, f + 1.5, 26.5), Vector3(33, f + 1.5, 22))
	await snap("paint", out)
	look(Vector3(24.5, f + 4.0, 26.5), Vector3(42, f + 0.5, 34))
	await snap("gizmos", out, 30)
	look(Vector3(30.5, f + 1.2, 33.2), Vector3(37, f + 0.6, 30))
	await snap("gizmos_close", out)
	look(Vector3(30.5, f + 1.6, 39.2), Vector3(40, f + 0.8, 36))
	await snap("traps_close", out)
	look(Vector3(30.5, f + 1.8, 46.0), Vector3(42, f + 0.8, 42))
	await snap("machines", out)
	look(Vector3(18.5, f + 3.0, 50.5), Vector3(27, f + 1.6, 56))
	await snap("bay", out)
	look(Vector3(49.5, f + 3.2, 58.5), Vector3(57.5, f + 3.4, 68))
	await snap("zipline", out)
	look(Vector3(51.5, f + 2.4, 92.5), Vector3(57.5, f + 3.0, 76))
	await snap("zipline_end", out)
	look(Vector3(25.5, f + 2.0, 71.5), Vector3(40, f + 1.0, 69))
	await snap("tools", out)
	look(Vector3(29.5, f + 1.4, 70.6), Vector3(33.5, f + 1.4, 68))
	await snap("tools_close", out)
	look(Vector3(28.5, f + 1.6, 76.0), Vector3(36, f + 1.4, 73))
	await snap("gear", out)
	look(Vector3(24.5, f + 4.0, 76.5), Vector3(42, f + 1.0, 85))
	await snap("props", out, 30)
	look(Vector3(24.5, f + 4.0, 94.5), Vector3(42, f + 1.0, 101))
	await snap("mobs", out, 30)
	look(Vector3(30.5, f + 1.6, 101.2), Vector3(36, f + 1.6, 98))
	await snap("mobs_close", out)
	look(Vector3(120, f + 26, 126), Vector3(84, f, 76))
	await snap("other_side", out, 60)
	if gfx != "":
		Config.set_value("graphics", was)
	get_tree().quit()
