extends Node
## First-person paw props: one shot per prop, plus the mallet mid-swing and a
## cube being placed (OUT=dir).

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
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	await frames(60)
	s.ctl.first_person = true
	for mat: String in ["dirt", "stone", "ice", "obsidian"]:
		s.player.mats[mat] = 9
	for g: String in PlayerController.GIZMOS + ["teamblock", "gate"]:
		s.player.gadgets[g] = 3
	s.player.mats["chisel"] = 1
	s.ctl.pitch = -0.15
	for it: String in ["bonk", "dirt", "teamblock", "gate", "chisel", "paintbrush", "pantograph"] + PlayerController.GIZMOS:
		s.ctl.hand = it
		await frames(24)
		await snap("paw_" + it, out)
	s.ctl.hand = "bonk"
	await frames(12)
	s.player.play_action("attack", 0.3)
	await frames(6)
	await snap("paw_bonk_swing", out)
	s.ctl.hand = "dirt"
	await frames(14)
	s.player.play_action("build", 0.3)
	await frames(5)
	await snap("paw_dirt_place", out)
	get_tree().quit()
