extends Node
## Screenshot of the in-game HUD for a mode (MODE=race|scrap|menagerie|lobby|free|tutorial, OUT=dir; DIALOG, AWAY, PAUSE).

func _ready() -> void:
	PlayerController.loadouts_on = false   # (a saved loadout from play must not change what the tests expect)
	var out := OS.get_environment("OUT")
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	# MODE=race|scrap|menagerie|lobby|free, or tutorial (a race with the tutorial on)
	var s := {"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 2}
	if mode == "tutorial":
		s = {"mode": "race", "seed": 4242, "goal": 1, "team": 0, "class": "digger", "team_size": 1, "tutorial": true, "bot_rest": 0.0}
	elif mode == "lobby":
		s = Match.lobby_settings(s)
	elif mode == "free":
		s["class"] = "maestro"
		s["team_size"] = 1
	if OS.get_environment("CLASS") != "":
		s["class"] = OS.get_environment("CLASS")
	main.start_match(s)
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
	if OS.get_environment("REC") != "":   # REC=1: the F3 card and the frame recorder's REC card (top left)
		Config.set_value("perf_readout", true)
		main.session.hud.recorder.start()
	if OS.get_environment("STEP") != "":   # STEP=1: the tutorial on that step (0 based; MODE=tutorial)
		(main.session.get_node("Tutorial") as TutorialGuide)._begin(int(OS.get_environment("STEP")))
	if OS.get_environment("SCORES") != "":   # SCORES=1,2,...: blue,red each time (SCORES=3,1,3,2: two changes), GOAL=8, TIME=30 (match seconds)
		var sc := OS.get_environment("SCORES").split(",")
		main.session.m.goal = int(OS.get_environment("GOAL")) if OS.get_environment("GOAL") != "" else 8
		if OS.get_environment("TIME") != "":
			main.session.m.time = float(OS.get_environment("TIME"))
		for i in range(0, sc.size() - 1, 2):
			main.session.m.scores[0] = int(sc[i])
			main.session.m.scores[1] = int(sc[i + 1])
			main.session.m.score_changed.emit()
			for k in 80:
				await get_tree().process_frame
		if OS.get_environment("CARRY") != "":   # CARRY=2: the first enemy holds that many, in front of you
			for r2: Rat in main.session.m.rats:
				if r2.team != main.session.player.team:
					r2.carried = int(OS.get_environment("CARRY"))
					r2.position = Vector3(26.5, 33.0, 12.5)   # (in front of the blue base, held there)
					main.session.m.bots_paused = true
					break
	if OS.get_environment("PACK") != "":
		main.session.hud.open_dialog("inventory")
	if OS.get_environment("WORKSHOP") != "":   # WORKSHOP=all|gizmos|consumables...: the Workshop on that chip
		main.session.player.scrap = int(OS.get_environment("SCRAP")) if OS.get_environment("SCRAP") != "" else 120
		main.session.hud.shop_page = OS.get_environment("WORKSHOP")
		main.session.hud.open_dialog("workshop")
	if OS.get_environment("WIDTH") != "":
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(int(OS.get_environment("WIDTH")), 720)
	for i in 90:
		await get_tree().process_frame
	if OS.get_environment("GEAR") != "":
		main.session.player.gear = OS.get_environment("GEAR")   # (GEAR=jetpack: the gear slot filled)
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("LOOK") != "":   # LOOK=x,y,z,tx,ty,tz: fly the camera there, looking at the target (e.g. the lobby gallery)
		var v := OS.get_environment("LOOK").split_floats(",")
		var ctl: PlayerController = main.session.ctl
		var from := Vector3(v[0], v[1], v[2])
		var d := Vector3(v[3], v[4], v[5]) - (from + Vector3(0, 0.72, 0))
		main.session.player.flying = true
		main.session.player.position = from
		ctl.yaw = atan2(-d.x, -d.z)
		ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
		ctl.first_person = true
		for i in 20:
			main.session.player.position = from
			main.session.player.vel = Vector3.ZERO
			await get_tree().process_frame
	if OS.get_environment("AWAY") != "":   # AWAY=scout: out in the field with that class picked (the ID card's corner, the CLASS tab's "next, at base")
		var ar: Rat = main.session.player
		ar.position = Vector3(20.5, main.session.m.world.surface_y(20, 30), 30.5)
		main.session.m.try_change_class(ar, OS.get_environment("AWAY"))
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("DIALOG") != "":   # DIALOG=class (or any open_dialog kind)
		main.session.hud.open_dialog(OS.get_environment("DIALOG"))
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("PAUSE") != "":
		main.session.hud.open_dialog("pause")
		if Hud.PAUSE_PAGES.has(OS.get_environment("PAUSE")):   # PAUSE=help (or any page): the Esc menu on that page
			main.session.hud.show_pause_page(OS.get_environment("PAUSE"))
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("SIZES") != "":
		var h: Hud = main.session.hud
		print("card ", (h._pockets[0].card as Control).size, " bar ", h._hotbar.size)
		h.open_dialog("inventory")
		for i in 5:
			await get_tree().process_frame
		print("packslot ", h._pack_bar[0].size, " packpad ", (h._pack_pad["up"] as Control).size)
		h.close_dialog()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hud_%s%s.png" % [out, mode, OS.get_environment("TAG")])
	print("shot ", mode)
	get_tree().quit()
