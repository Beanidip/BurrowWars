extends Node
## The level editor in the real app (OUT=dir): the card, the base ghost, the
## bases and spawn flags, then a test match and the way back. Prints OK / BAD.

var main: Node


func ready_session() -> void:
	for i in 3000:
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = false   # (needs --fixed-fps 60: nothing drawn while it waits)
		if main.session != null and is_instance_valid(main.session) and main.session.loaded and main.session.loading == null:
			break
	RenderingServer.render_loop_enabled = true
	for i in 10:
		await get_tree().process_frame


func snap(tag: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/editor_%s.png" % [OS.get_environment("OUT"), tag])


func say(ok: bool, what: String) -> void:
	print("%s  %s" % ["OK" if ok else "BAD", what])


func look_at_point(from: Vector3, to: Vector3) -> void:
	var ctl: PlayerController = main.session.ctl
	var d := to - (from + Vector3(0, 0.72, 0))
	ctl.first_person = true
	main.session.player.flying = true
	ctl.yaw = atan2(-d.x, -d.z)
	ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	for i in 20:
		main.session.player.position = from
		main.session.player.vel = Vector3.ZERO
		await get_tree().process_frame


func _ready() -> void:
	PlayerController.loadouts_on = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match(MainMenu.free_settings(5, "", "", true))
	await ready_session()
	var s: GameSession = main.session
	s.hud._buy("sb_base_blue")
	await look_at_point(Vector3(40.5, 38, 58.5), Vector3(40.5, 32, 43.5))
	await snap("ghost")
	s.ctl.m.try_use_equipped(s.player, s.ctl.aim, s.ctl.forward(), false)
	LevelEditor.place_spawn(s.m, 0, Vector3i(36, 32, 34), Vector3(1, 0, 0))
	LevelEditor.place_spawn(s.m, 0, Vector3i(38, 32, 34), Vector3(1, 0, 0))
	LevelEditor.place_spawn(s.m, 1, Vector3i(42, 32, 34), Vector3(0, 0, 1))
	await look_at_point(Vector3(30.5, 41, 26.5), Vector3(40, 32, 42))
	await snap("placed")
	s.hud.open_dialog("editor")
	(s.hud._dialog.find_child("CheckMap", true, false) as Button).pressed.emit()
	await snap("card")
	s.hud.close_dialog()
	s.hud.open_dialog("pause")
	await snap("pause")
	s.hud.close_dialog()
	s.hud.map_name = "Attic"
	s.hud.open_dialog("editor")
	(s.hud._dialog.find_child("PlayTest", true, false) as Button).pressed.emit()
	for i in 10:
		await get_tree().process_frame
	await ready_session()
	s = main.session
	say(not s.m.free_mode and s.m.rats.size() == 4 and MapLayout.moved(), "a test match on the map, bases where they were put")
	say(s.player.position.distance_to(Vector3(36.5, 32, 34.5)) < 6.0, "you start on a spawn point (%s)" % s.player.position)
	var t0 := {}
	for r: Rat in s.m.rats:
		t0[r.id] = r.position
	RenderingServer.render_loop_enabled = false
	for i in 300:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	say(s.m.rats.any(func(r: Rat) -> bool: return r.is_bot and r.position.distance_to(t0[r.id]) > 2.0), "the bots are about")
	await snap("test_match")
	s.hud.open_dialog("pause")
	await snap("test_pause")
	(s.hud._dialog.find_child("BackToEditor", true, false) as Button).pressed.emit()
	for i in 10:
		await get_tree().process_frame
	await ready_session()
	s = main.session
	say(s.m.free_mode and s.hud.map_name == "Attic" and MapLayout.moved() and s.m.has_bases(), "back in the editor, on the same map")
	say(LevelEditor.undo_what != "", "Undo still knows the last change (%s)" % LevelEditor.undo_what)
	get_tree().quit()
