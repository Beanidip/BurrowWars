extends Node
## A few machines at night in front of the camera: their eyes light the
## ground (OUT=dir; LIGHTS=0 to compare without the eye lights).

func _ready() -> void:
	var out := OS.get_environment("OUT")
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
	var spot := home + Vector3(0, 0, -9)
	spot.y = s.m.world.surface_y(int(spot.x), int(spot.z))
	for k in 5:
		var a := mm.spawn(["hound", "bulldog", "pouncer", "hound", "clock_rat"][k], mm.nests.keys()[0])
		a.position = spot + Vector3((k - 2) * 1.6, 0, -float(k % 2) * 1.5)
		a.yaw = 0.0
	s.player.position = home + Vector3(0, 0.5, -2)
	s.ctl.yaw = 0.0
	s.ctl.pitch = -0.25
	s.ctl.first_person = true
	for i in 600:   # (until the loading screen has lifted)
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/eye_lights%s.png" % OS.get_environment("LIGHTS"))
	get_tree().quit()
