extends Node
## The admin panel, the Spectate card, the spectator follow camera, first
## person out of a rat's eyes and the free camera with the HUD hidden (OUT=dir).

var s: GameSession


func snap(n: String, out: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 3})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	await frames(60)
	s.hud.open_dialog("admin")
	await frames(10)
	await snap("admin_panel", out)
	s.hud.close_dialog()
	print(s.ctl.spectate("follow"))
	s.ctl.pitch = -0.35
	await frames(40)
	await snap("spectate_follow", out)
	for i in 4:   # (the others too: one may be out in the open)
		print(s.ctl.spec.step_target(s.m, s.player, true, 1).display_name)
		await frames(15)
		await snap("spectate_follow_%d" % i, out)
	s.hud.open_dialog("spectate")
	await frames(10)
	await snap("spectate_card", out)
	s.hud.close_dialog()
	print(s.ctl.spectate("eyes"))
	for i in 3:
		await frames(30)
		await snap("spectate_eyes_%d" % i, out)
		print(s.ctl.spec.step_target(s.m, s.player, true, 1).display_name)
	print(s.ctl.spectate("free"))
	s.ctl.spec.pos = s.player.position + Vector3(6, 9, 10)
	s.ctl.yaw = 0.5
	s.ctl.pitch = -0.6
	s.hud.hud_hidden = true
	await frames(20)
	await snap("free_cam_no_hud", out)
	get_tree().quit()
