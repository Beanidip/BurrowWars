extends Node
## Dev shot for the gizmo paths (GizmoArcs / GizmoArcView): a row of placed
## gizmos with the paths on (R), plus the bright preview of the Angle Spring in hand.
##   OUT=dir [GFX=high|lite|medium|low] xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/arc_shot.tscn

var s: GameSession
var _from := Vector3.ZERO
var _at := Vector3.ZERO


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
		out = "user://arc_shots"
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("GFX") != "":
		Config.set_value("graphics", OS.get_environment("GFX"))
	var keep: Variant = Config.get_value("gizmo_paths")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	s.hud.hud_hidden = true
	var m := s.m
	var w := m.world
	m.auto_step = false
	for r in m.rats:
		if r != s.player:
			r.position = Vector3(4.5, 60, 4.5)
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 12
	var z0 := int(home.z) - 6
	var gy := MapGenerator.GROUND
	for dx in range(-3, 30):
		for dz in range(-3, 22):
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
			for y in range(gy, gy + 10):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
	w.set_block(Vector3i(x0 + 2, gy, z0 + 4), Blocks.ASPRING_XP)
	w.set_block(Vector3i(x0 + 2, gy, z0 + 9), Blocks.SPRING)
	w.set_block(Vector3i(x0 + 6, gy, z0 + 13), Blocks.WALL_SPRING)
	for dy in 3:   # (a belt on a ledge, running off its end)
		for i in 4:
			w.set_block(Vector3i(x0 + 12 + i, gy + dy, z0 + 9), Blocks.STONE)
	for i in 4:
		w.set_block(Vector3i(x0 + 12 + i, gy + 3, z0 + 9), Blocks.CONV_XP)
	Config.set_value("gizmo_paths", true)
	s.player.gadgets["aspring"] = 3
	s.player.equipped = "aspring"
	_from = Vector3(x0 + 4.5, gy + 7.0, z0 - 4.0)
	_at = Vector3(x0 + 7.0, gy - 1.0, z0 + 3.5)
	for i in 90:
		_aim()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/paths.png" % out)
	print("shot paths")
	Config.set_value("gizmo_paths", keep)
	get_tree().quit()
