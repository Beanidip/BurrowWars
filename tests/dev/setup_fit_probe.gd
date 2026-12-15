extends Node
## Prints, for each Game Setup page, the room the page has and how wide and
## tall its rows want to be (a row wider than the room is clipped on screen).

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var menu: MainMenu = main.menu
	for shot: String in ["race", "scrap", "capture_the_cheese", "menagerie", "host_race", "host_menagerie"]:
		menu._mode = shot.trim_prefix("host_")
		menu._hosting = shot.begins_with("host_")
		menu._setup_page()
		for i in 6:
			await get_tree().process_frame
		var room: Vector2 = (menu._page.get_parent() as Control).size
		var need := menu._page.get_combined_minimum_size()
		print("PAGE %s room=%s need=%s" % [shot, room, need])
		for c in menu._page.get_children():
			var w := (c as Control).get_combined_minimum_size().x
			if w > room.x:
				print("   too wide: %s %.0f" % [c.get_class(), w])
	get_tree().quit()
