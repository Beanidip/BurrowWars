extends Node
## Screenshot of the in-game HUD for a mode (MODE=race|menagerie, OUT=dir).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 2})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	main.session.ctl.first_person = false
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hud_%s.png" % [out, mode])
	print("shot ", mode)
	get_tree().quit()
