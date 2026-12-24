extends Node
## The Setup Phase wall coming down: the wall, then the moments after GO, seen
## from one side (OUT=dir, SIDE=0 or 1, LEVEL=low for Potato, REDUCED=1 for
## Reduced motion, SEED, Z and UP: where the camera stands). Prints the frame times round GO.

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
	var tag := OS.get_environment("LEVEL")
	var side := int(OS.get_environment("SIDE"))
	var was: Variant = Config.get_value("graphics")
	var was_calm: Variant = Config.get_value("reduced_motion")
	if tag != "":
		Config.set_value("graphics", tag)
	Config.set_value("reduced_motion", OS.get_environment("REDUCED") == "1")
	var sd := OS.get_environment("SEED")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "race", "seed": int(sd) if sd != "" else 4242, "team": 0, "class": "digger", "team_size": 1, "rulez": {"setup_phase": 75}})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	await frames(40)
	m.auto_step = false
	s.ctl.spectate("free")
	var x := 64.0 - 17.0 if side == 0 else 64.0 + 17.0
	var z := float(OS.get_environment("Z"))
	if OS.get_environment("Z") == "":   # (the flattest, most open strip up to the wall)
		var best := INF
		for tz in range(16, 100, 2):
			var lo := 99
			var hi := 0
			for tx in range(int(minf(x, 64.0)), int(maxf(x, 64.0)), 2):
				for dz in range(0, 14, 3):
					var y := m.world.surface_y(tx if tx < 63 or tx > 64 else (62 if side == 0 else 66), tz + dz)
					lo = mini(lo, y)
					hi = maxi(hi, y)
			if hi - lo < best:
				best = hi - lo
				z = tz
	var eye := Vector3(x, m.world.surface_y(int(x), int(z)) + (float(OS.get_environment("UP")) if OS.get_environment("UP") != "" else 3.0), z)
	var look := (Vector3(64, eye.y + (float(OS.get_environment("AIM")) if OS.get_environment("AIM") != "" else 1.0), z + 14.0) - eye).normalized()
	s.player.position = eye - Vector3(0, 2.0, 0)   # (effects are drawn for the rat's surroundings)
	for i in 30:
		s.ctl.spec.pos = eye
		s.ctl.yaw = atan2(-look.x, -look.z)
		s.ctl.pitch = asin(look.y)
		await get_tree().process_frame
	await snap("0_wall%s%d" % [tag, side], out)
	m.setup_phase.finish()
	var t0 := Time.get_ticks_msec()
	var k := 1
	var last := Time.get_ticks_usec()
	var worst := 0
	for at: int in [120, 400, 650, 850, 1000, 1200, 1500, 2000]:
		while Time.get_ticks_msec() - t0 < at:
			await get_tree().process_frame
			worst = maxi(worst, Time.get_ticks_usec() - last)
			last = Time.get_ticks_usec()
		await snap("%d_%s%d" % [k, tag, side], out)
		t0 += Time.get_ticks_msec() - t0 - at   # (the picture's own cost isn't game time)
		last = Time.get_ticks_usec()
		k += 1
	print("worst frame round GO: %.1f ms" % (worst / 1000.0))
	Config.set_value("graphics", was)
	Config.set_value("reduced_motion", was_calm)
	get_tree().quit()
