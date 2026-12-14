extends Node
## Dev screenshots of the phone layout (docs/MOBILE.md): the touch controls
## over a live match at a phone's shape, a finger on the stick and on DIG.
##   OUT=dir [W=2400 H=1080] xvfb-run -a -s "-screen 0 2400x1080x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/touch_shot.tscn

var out := ""


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func settle(frames := 8) -> void:
	for i in frames:
		await get_tree().process_frame


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://touch_shots"
	DirAccess.make_dir_recursive_absolute(out)
	var w := int(OS.get_environment("W")) if OS.get_environment("W") != "" else 2400
	var h := int(OS.get_environment("H")) if OS.get_environment("H") != "" else 1080
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(w, h))
	Config.set_value("graphics", "low")
	Inputs.set_touch_prompts(true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await settle(10)
	await shot("menu")
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 2, "moon_cheese": false})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	var s: GameSession = main.session
	await settle(30)
	await shot("hud")
	var t := s.hud.touch
	t.touch_down(0, t.stick_home())
	t.touch_drag(0, t.stick_home() + Vector2(40, -50), Vector2(40, -50))
	t.touch_down(1, t.button_center(TouchControls.BUTTONS[0]))
	await settle(4)
	await shot("hud_fingers")
	t.release_all()
	s.hud.open_dialog("pause")
	await settle(10)
	await shot("pause")
	get_tree().quit()
