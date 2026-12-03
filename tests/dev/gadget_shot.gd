extends Node
## Every trap, gadget and Menagerie block in a row, with a few machines,
## pickups and a siege machine, for checking the papercraft look (OUT=dir).

var s: GameSession


func snap(n: String, out: String, frames := 20) -> void:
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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "mm_map": "island", "mm_day_len": 900.0})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var w := s.m.world
	var home := MapGenerator.spawn_point(0)
	var row1 := [Blocks.HIGHWAY, Blocks.LADDER, Blocks.SPRING, Blocks.TNT, Blocks.TRAP_BLUE, Blocks.CONV_XP, Blocks.GATE_BLUE,
		Blocks.STICKY_BLUE, Blocks.PIT_BLUE, Blocks.WALL_SPRING]
	var row2 := [Blocks.TEAM_BLUE, Blocks.STASH_BLUE, Blocks.DECOY_BLUE, Blocks.SQUEAK_BLUE, Blocks.TELE_IN_BLUE, Blocks.TELE_OUT_BLUE,
		Blocks.SPAWNER, Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.BUBBLE]
	var x0 := int(home.x) + 14
	var z0 := int(home.z) - 4
	var gy := MapGenerator.GROUND
	for dx in range(-3, 24):
		for dz in range(-4, 12):
			for y in range(gy, gy + 6):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	for i in row1.size():
		w.set_block(Vector3i(x0 + i * 2, gy, z0), row1[i])
	for i in row2.size():
		w.set_block(Vector3i(x0 + i * 2, gy, z0 + 3), row2[i])
	for i in 4:
		var p := s.m.spawn_pickup(["cheese", "scrap", "mats", "cheese"][i], Vector3(x0 + i * 1.2, gy + 0.3, z0 + 6), Vector3.ZERO)
		if i == 2:
			p.mats = {"dirt": 3}
	var mm := s.m.menagerie
	for i in 4:
		var a := mm.spawn(["clock_rat", "scrapclaw", "cheese_fox", "clock_rat"][i], Vector3i(x0 + 10 + i * 2, gy - 1, z0 + 7))
		a.position = Vector3(x0 + 10.5 + i * 2.2, gy, z0 + 7.5)
		a.yaw = PI + 0.4 * (i - 1.5)
		a.stun = 999.0
	w.set_block(Vector3i(x0 + 21, gy, z0 + 1), Blocks.CANNON)
	s.m.siege.register(Vector3i(x0 + 21, gy, z0 + 1), Blocks.CANNON, s.player)
	w.set_block(Vector3i(x0 + 21, gy, z0 + 5), Blocks.CRANE)
	s.m.siege.register(Vector3i(x0 + 21, gy, z0 + 5), Blocks.CRANE, s.player)
	s.player.equipped = "wrench"
	if OS.get_environment("NIGHT") != "":
		mm.night = true
		mm.phase_t = 300.0
		for a in mm.autos:
			a.stun = 999.0
	look(Vector3(x0 + 9.5, gy + 6.5, z0 + 12.5), Vector3(x0 + 9.5, gy, z0 + 3.0))
	await snap("gadgets_wide", out, 40)
	look(Vector3(x0 + 4.5, gy + 3.2, z0 + 6.5), Vector3(x0 + 4.5, gy, z0 + 1.5))
	await snap("gadgets_close_a", out)
	look(Vector3(x0 + 14.5, gy + 3.2, z0 + 6.5), Vector3(x0 + 14.5, gy, z0 + 1.5))
	await snap("gadgets_close_b", out)
	look(Vector3(x0 + 14.5, gy + 1.6, z0 + 11.5), Vector3(x0 + 14.5, gy + 0.4, z0 + 7.5))
	await snap("machines_close", out)
	s.player.equipped = "pumpgun"
	look(Vector3(x0 + 13.5, gy + 0.2, z0 + 11.0), Vector3(x0 + 13.5, gy + 0.6, z0 + 7.5))
	await snap("fp_pumpgun", out)
	get_tree().quit()
