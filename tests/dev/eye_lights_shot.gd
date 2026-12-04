extends Node
## A few machines at night in front of the camera: their eyes light the
## ground (OUT=dir; LIGHTS=0 to compare without the eye lights).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	if OS.get_environment("GRAPHICS") != "":
		Config.set_value("graphics", OS.get_environment("GRAPHICS"))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "mm_days": 3, "mm_day_len": 900.0})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	var s: GameSession = main.session
	var mm := s.m.menagerie
	if OS.get_environment("LIGHTS") == "0":
		MenagerieView.eye_lights = 0
	mm.night = true
	mm.phase_t = 30.0
	s.m.auto_step = false
	var home := MapGenerator.spawn_point(0)
	var spot := home + Vector3(30, 0, 30)   # (open ground, away from the colony's walls)
	spot.y = s.m.world.surface_y(int(spot.x), int(spot.z))
	for k in 5:
		var a := mm.spawn(["hound", "bulldog", "pouncer", "hound", "clock_rat"][k], mm.nests.keys()[0])
		a.position = spot + Vector3((k - 2) * 1.6, 0, -float(k % 2) * 1.5)
		a.position.y = s.m.world.surface_y(int(a.position.x), int(a.position.z))
		a.yaw = 0.0
	var eye := spot + Vector3(0, 0, 6)
	eye.y = s.m.world.surface_y(int(eye.x), int(eye.z)) + 1.5
	s.player.position = eye
	s.player.flying = true   # (held where it is put)
	var d := spot + Vector3(0, 0.5, -0.7) - (eye + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true
	for i in 600:   # (until the loading screen has lifted)
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s.player.position = eye
	for i in 20:
		await get_tree().process_frame
	var mv: MenagerieView = s.get_node_or_null("MenagerieView") if s.has_node("MenagerieView") else s._mview
	print("autos %d models %d night %.2f lights %d player %s cam %s" % [mm.autos.size(), mv._models.size(), mm.night_amount(),
		mv._lights.filter(func(l: OmniLight3D) -> bool: return l.visible).size(), s.player.position, s.ctl.cam.global_position])
	for a in mm.autos:
		print("  ", a.kind, " ", a.position)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/eye_lights%s%s.png" % [OS.get_environment("LIGHTS"), OS.get_environment("GRAPHICS")])
	get_tree().quit()
