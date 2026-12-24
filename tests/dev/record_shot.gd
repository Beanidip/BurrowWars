extends Node
## The title screen with a record pinned to it (OUT=dir).

func _ready() -> void:
	Career.reset_for_tests("user://record_shot.cfg")
	var way := PackedVector2Array()
	for k in 40:
		var u := k / 39.0
		way.append(Vector2(100, 88).lerp(Vector2(13, 12), u) + Vector2(sin(u * 9.0) * 14.0, cos(u * 7.0) * 12.0) * sin(u * PI))
	Career.keep_best_run({"team": 0, "scrap": 42, "gizmos": 6, "dist": 96, "path": way})
	Career._file().set_value("totals", "games", 3)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/title_record.png")
	main.menu._show_settings("video")
	for sc: ScrollContainer in main.menu.find_children("*", "ScrollContainer", true, false):
		sc.set_deferred("scroll_vertical", 500)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/little_touches.png")
	get_tree().quit()
