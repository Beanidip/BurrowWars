extends Node
## Screenshots of the highlight colours (OUT=dir): on the Game Setup page a
## mode tab (yellow switch), "Start digging!" (blue deeper) and "Back" (red),
## and "Play Online" on Home (blue).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var menu: MainMenu = main.menu
	menu._show_setup()
	for pick: Array in [["Scrap Race", "switch"], ["Start digging!", "deeper"], ["Back", "back"]]:
		await _focus_shot(menu, pick[0], out + "/highlight_%s.png" % pick[1])
	menu._show_home()
	await _focus_shot(menu, "Play Online", out + "/highlight_home_deeper.png")
	get_tree().quit()


func _focus_shot(root: Node, text: String, path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var b := _find(root, text)
	if b == null:
		push_warning("no button '%s'" % text)
		return
	b.grab_focus()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _find(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text and (n as Button).is_visible_in_tree():
		return n
	for c in n.get_children():
		var f := _find(c, text)
		if f != null:
			return f
	return null
