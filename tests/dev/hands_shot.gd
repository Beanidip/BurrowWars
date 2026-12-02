extends Node
## First- and third-person tool / paw shots for the Menagerie (OUT=dir).

var s: GameSession


func snap(n: String, out: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func hold(action: String, t: float, frames: int) -> void:
	for i in frames:
		s.player.play_action(action, t)
		await get_tree().process_frame


func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 1})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	s.ctl.first_person = true
	s.ctl.pitch = -0.25
	s.player.equipped = "pumpgun"
	for i in 30:
		await get_tree().process_frame
	await snap("fp_pumpgun", out)
	for i in 4:
		s.player.play_action("use", 0.25)
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	await snap("fp_pumpgun_pumping", out)
	s.player.equipped = "wrench"
	for i in 20:
		await get_tree().process_frame
	await snap("fp_wrench", out)
	s.player.play_action("attack", 0.3)
	for i in 8:
		await get_tree().process_frame
	await snap("fp_wrench_swing", out)
	s.player.equipped = "ladder"
	s.ctl.pitch = -0.7
	for i in 6:
		s.player.play_action("dig", 0.28)
		await get_tree().process_frame
	await snap("fp_claws_dig", out)
	s.player.equipped = "pumpgun"
	s.ctl.first_person = false
	s.ctl.pitch = -0.2
	for i in 20:
		await get_tree().process_frame
	await snap("tp_pumpgun", out)
	get_tree().quit()
