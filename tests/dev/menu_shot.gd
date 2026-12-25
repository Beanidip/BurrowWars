extends Node
## Screenshots of menu pages (OUT=dir): the Game Setup page in each mode (its
## title must stay put), Achievements, Customize Rat with locked hats, Online,
## hosting, Free Build, Settings, Credits, a message, and Home.

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var menu: MainMenu = main.menu
	for mode: String in ["race", "scrap", "menagerie"]:
		menu._mode = mode
		menu._show_setup()
		await _shot(out + "/menu_setup_%s.png" % mode)
	menu._show_achievements()
	await _shot(out + "/menu_achievements.png")
	menu._show_customize()
	await _shot(out + "/menu_customize.png")
	menu._show_online()
	await _shot(out + "/menu_online.png")
	menu._show_host_setup()
	await _shot(out + "/menu_host_setup.png")
	menu._show_free()
	await _shot(out + "/menu_free_build.png")
	menu._show_online()
	menu._host_free()
	await _shot(out + "/menu_host_free_build.png")
	menu._show_settings()
	await _shot(out + "/menu_settings.png")
	for tab: String in ["video", "sound", "controller"]:
		menu._show_settings(tab)
		await _shot(out + "/menu_settings_%s.png" % tab)
	menu._show_settings("help")
	await _shot(out + "/menu_help.png")
	for topic: String in OS.get_environment("HELP").split(",", false):   # (HELP=RAIDS,TRAPS: those topics too)
		for b: Button in menu._page.find_children("*", "Button", true, false):
			if b.has_meta("help_topic") and String(b.get_meta("help_topic")) == topic:
				b.pressed.emit()
				await _shot(out + "/menu_help_%s.png" % topic.to_lower().replace(" ", "_"))
	menu._show_credits()
	await _shot(out + "/menu_credits.png")
	menu.show_message("Couldn't reach the server. Check the address and try again.")
	await _shot(out + "/menu_message.png")
	menu._show_home()
	await _shot(out + "/menu_home.png")
	get_tree().quit()


func _shot(path: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
