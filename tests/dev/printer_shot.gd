extends Node
## Dev shot: the office-printer teleporters. A scanner (entrance) and a
## printer (exit) in all four facings, then a trip in slow motion: the card
## folding into the scanner under the scan bar, the sheet sliding out of the
## exit and the rat unfolding, and a paper jam's red LED (OUT=dir).
##   OUT=dir xvfb-run -a $G --rendering-driver opengl3 --path . res://tests/dev/printer_shot.tscn

var s: GameSession


func snap(n: String, out: String, frames := 12) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func look(from: Vector3, at: Vector3) -> void:
	s.player.position = from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://printer_shots"
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 2, "moon_cheese": false})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	var w := m.world
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 12
	var z0 := int(home.z) - 2
	var gy := MapGenerator.GROUND
	for dx in range(-4, 14):
		for dz in range(-4, 10):
			for y in range(gy, gy + 7):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	# a row of each, so all four facings show (the facing comes from the cell)
	for i in 4:
		w.set_block(Vector3i(x0 + i * 2, gy, z0), Blocks.TELE_IN_BLUE)
		w.set_block(Vector3i(x0 + i * 2, gy, z0 + 3), Blocks.TELE_OUT_BLUE)
	# one live set, owned by the player, so the LEDs light
	var a := Vector3i(x0, gy, z0)
	var b := Vector3i(x0, gy, z0 + 3)
	m.tele_owner[a] = s.player.id
	m.tele_owner[b] = s.player.id
	m.tele_out[s.player.id] = b
	for i in range(1, 4):
		m.tele_owner[Vector3i(x0 + i * 2, gy, z0)] = s.player.id
	var mate: Rat = null
	for r in m.rats:
		if r != s.player and r.team == 0:
			mate = r
	if mate != null:
		m.bots_paused = true   # (stand still for the camera)
		mate.position = Vector3(x0 + 2.5, gy, z0 + 1.5)
	# no block outline or placement preview over the printers
	for n: Node3D in [s.ctl._highlight, s.ctl._ghost]:
		if n != null and n.get_parent() != null:
			n.get_parent().remove_child(n)
	for i in 240:   # (the loading cover lifts)
		await get_tree().process_frame
	look(Vector3(x0 + 3.5, gy + 2.6, z0 + 7.5), Vector3(x0 + 3.5, gy + 0.2, z0 + 1.5))
	await snap("printers", out, 30)
	look(Vector3(x0 + 0.5, gy + 1.0, z0 + 1.9), Vector3(x0 + 0.5, gy + 0.2, z0 + 0.5))
	await snap("scanner_close", out)
	look(Vector3(x0 + 0.5, gy + 1.0, z0 + 4.9), Vector3(x0 + 0.5, gy + 0.2, z0 + 3.5))
	await snap("printer_close", out)
	# a trip, frozen (time_scale 0) and stepped by hand so each stage shows
	if mate != null:
		var view: TeleporterView = s._view.teleporters
		var sprite := mate.get_node_or_null("Sprite") as RatSprite
		mate.position = Vector3(a) + Vector3(0.5, 0, 0.5)
		look(Vector3(x0 + 0.5, gy + 1.3, z0 + 2.4), Vector3(x0 + 0.5, gy + 0.45, z0 + 0.5))
		await snap("before_fold", out, 20)
		Engine.time_scale = 0.0
		view.fold(a, sprite)
		var i := 0
		var prev := 0.0
		for k: float in [0.1, 0.22, 0.3, 0.42, 0.5, 0.6, 0.66, 0.85]:
			sprite._fold_t = k * Config.TELE_FOLD
			view._step_anims(k * Config.TELE_FOLD - prev)
			prev = k * Config.TELE_FOLD
			i += 1
			await snap("fold_%d" % i, out, 3)
		view._step_anims(1.0)
		sprite._fold_t = -1.0
		Engine.time_scale = 1.0
		mate.position = Vector3(b) + Vector3(0.5, 0, 0.5)
		look(Vector3(x0 + 0.5, gy + 1.3, z0 + 5.6), Vector3(x0 + 0.5, gy + 0.45, z0 + 3.5))
		await snap("before_print", out, 20)
		Engine.time_scale = 0.0
		view.print_out(b)
		sprite.unfold()
		i = 0
		prev = 0.0
		for k: float in [0.32, 0.38, 0.44, 0.5, 0.56, 0.64, 0.7, 0.82]:
			sprite._unfold_t = k * Config.TELE_PRINT
			view._step_anims(k * Config.TELE_PRINT - prev)
			prev = k * Config.TELE_PRINT
			i += 1
			await snap("print_%d" % i, out, 3)
		Engine.time_scale = 1.0
		await snap("after_print", out, 10)
		view.jam(a)
		look(Vector3(x0 + 0.5, gy + 1.0, z0 + 1.9), Vector3(x0 + 0.5, gy + 0.2, z0 + 0.5))
		await snap("jam", out, 8)
	get_tree().quit()
