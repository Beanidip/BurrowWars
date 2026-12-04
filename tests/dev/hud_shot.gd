extends Node
## Screenshot of the in-game HUD for a mode (MODE=race|menagerie, OUT=dir).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 2})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	main.session.ctl.first_person = false
	if OS.get_environment("STRESS") != "":
		# the widest the bar's text gets
		var r: Rat = main.session.player
		r.scrap = 99999
		r.mites = 5
		r.equipped = "scrap_sentry" if mode == "menagerie" else "teleporter"
		main.session.m.scores[0] = 9999
		main.session.m.team_bank[0]["scrap"] = 99999
	if OS.get_environment("WHEEL") != "":
		# the hold-to-pick wheel, open on the Equipment
		var c: PlayerController = main.session.ctl
		c._cat_down["equipment"] = Time.get_ticks_msec() / 1000.0 - 1.0
		c._process(0.01)
	if OS.get_environment("WIDTH") != "":
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(int(OS.get_environment("WIDTH")), 720)
	for i in 90:
		await get_tree().process_frame
	if OS.get_environment("PAUSE") != "":
		main.session.hud.open_dialog("pause")
		for i in 10:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hud_%s%s.png" % [out, mode, OS.get_environment("TAG")])
	print("shot ", mode)
	get_tree().quit()
