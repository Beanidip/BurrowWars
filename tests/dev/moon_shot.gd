extends Node
## The sky by day and by night (Mechanical Menagerie): the camera looks at the
## sun, then at the cheese moon that takes its place (OUT=dir).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://moon"
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "mm_days": 3, "mm_day_len": 900.0})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	var s: GameSession = main.session
	var mm := s.m.menagerie
	s.m.auto_step = false
	var home := MapGenerator.spawn_point(0)
	home.y = s.m.world.surface_y(int(home.x), int(home.z)) + 6.0
	s.player.position = home
	s.player.flying = true
	var to_light := s.get_node("Sun").global_transform.basis.z as Vector3   # (towards the light)
	s.ctl.yaw = atan2(-to_light.x, -to_light.z)
	s.ctl.pitch = asin(clampf(to_light.y, -1.0, 1.0)) - 0.12
	s.ctl.first_person = true
	for i in 600:   # (until the loading screen has lifted)
		await get_tree().process_frame
	for pass_night: bool in [false, true]:
		mm.night = pass_night
		mm.phase_t = 30.0 if pass_night else 600.0
		for i in 30:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/sky_%s.png" % [out, "night" if pass_night else "day"])
		print("night amount %.2f" % mm.night_amount())
	get_tree().quit()
