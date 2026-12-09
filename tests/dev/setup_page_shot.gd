extends Node
## Screenshot of the Game Setup page in each mode (OUT=dir).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var menu: MainMenu = main.menu
	for shot: String in ["race", "scrap", "capture_the_cheese", "menagerie", "host_race", "host_capture_the_cheese", "host_menagerie"]:
		var mode := shot.trim_prefix("host_")
		menu._mode = mode
		menu._hosting = shot.begins_with("host_")
		menu._setup_page()
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/setup_%s.png" % [out, shot])
		print("shot ", shot)
	get_tree().quit()
