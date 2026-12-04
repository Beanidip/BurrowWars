extends Node
## The Graphics levels side by side in one match (switched live): a
## screenshot and the average / worst frame time of each (OUT=dir,
## MODE=race|menagerie). With software rendering the frame time is mostly
## the GPU's work, so it shows what each level costs a slow machine.

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 2})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 600:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	var s: GameSession = main.session
	s.ctl.first_person = false
	var was: Variant = Config.get_value("graphics")
	var levels := OS.get_environment("LEVELS").split(",") if OS.get_environment("LEVELS") != "" else PackedStringArray(["high", "lite", "medium", "low"])
	for level: String in levels:
		Config.set_value("graphics", level)
		for i in 30:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var last := t0
		var worst := 0
		for i in 60:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
		print("%-6s avg %5.1f ms  worst %5.1f ms  draws %d" % [level, (last - t0) / 60000.0, worst / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/look_%s_%s.png" % [out, mode, level])
	Config.set_value("graphics", was)
	get_tree().quit()
