extends Node
## The debug menu in the real app: the code typed in a race, its menu, then a
## jump to the Menagerie, a machine spawned there, and Free Build's menu (OUT=dir).

var main: Node


func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), n])
	RenderingServer.render_loop_enabled = false   # (nothing between shots is drawn: run with --fixed-fps 60; no GPU particles here)
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func ready_session(old: Object = null) -> GameSession:
	while true:
		if main.session != null and main.session != old and main.session.loaded and not main.session.m.bot_holds.has("local"):
			break
		await get_tree().process_frame
	await frames(20)
	return main.session


func press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func jump(s: GameSession, mode: int) -> GameSession:
	var pick := s.hud._dialog.find_child("JumpMode", true, false) as OptionButton
	pick.select(mode)
	pick.item_selected.emit(mode)
	(s.hud._dialog.find_child("JumpGo", true, false) as Button).pressed.emit()
	return await ready_session(s)


func _ready() -> void:
	PlayerController.loadouts_on = false
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "race", "seed": 4242, "goal": 8, "team": 0, "class": "builder", "team_size": 2})
	var s := await ready_session()
	for k: Key in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		await press(k)
	await frames(10)
	print("opened by the code: ", s.hud._dialog_kind == "debug")
	await snap("debug_race")
	s = await jump(s, 3)
	print("jumped to: ", s.m.mode_name(), " debug ", s.m.debug_on)
	await press(KEY_F2)
	await frames(10)
	await snap("debug_menagerie")
	s.ctl.pitch = -0.3
	(s.hud._dialog.find_child("sb_mob_hound", true, false) as Button).pressed.emit()
	print("machines: ", s.m.menagerie.autos.size())
	DebugTools.toggle_machines(s.m, s.player)
	await frames(20)
	await snap("debug_spawned")
	await press(KEY_F2)
	s = await jump(s, 4)
	print("jumped to: ", s.m.mode_name())
	await press(KEY_F2)
	await frames(10)
	await snap("debug_free")
	get_tree().quit()
