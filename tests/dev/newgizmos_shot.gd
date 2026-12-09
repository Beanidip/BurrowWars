extends Node
## The 2026-12 gizmos in one place, for checking the papercraft look (OUT=dir):
## paperweights hung under a slab (one armed, one down), a stapler sentry
## beside the other two, a cracked wall wearing the crumple overlay, a
## White-Out bottle in the air, pinned machines, and the new paw props.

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
	var m := s.m
	var w := m.world
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 14
	var z0 := int(home.z) - 4
	var gy := MapGenerator.GROUND
	for dx in range(-3, 24):
		for dz in range(-4, 12):
			for y in range(gy, gy + 8):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	# a slab on two posts, paperweights under it
	for dx in range(0, 5):
		w.set_block(Vector3i(x0 + dx, gy + 5, z0), Blocks.STONE)
	for y in range(gy, gy + 5):
		w.set_block(Vector3i(x0, y, z0), Blocks.STONE)
		w.set_block(Vector3i(x0 + 4, y, z0), Blocks.STONE)
	w.set_block(Vector3i(x0 + 1, gy + 4, z0), Blocks.PAPERWEIGHT_BLUE)
	w.set_block(Vector3i(x0 + 3, gy + 4, z0), Blocks.PAPERWEIGHT_BLUE)
	var down: PaperweightSystem.Weight = m.paperweights.list[Vector3i(x0 + 3, gy + 4, z0)]
	down.state = PaperweightSystem.REST
	down.fall_to = 4.0
	down.drop = 4.0
	down.t = 999.0
	# the three sentries
	for i in 3:
		var id: int = [Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER][i]
		w.set_block(Vector3i(x0 + 7 + i * 2, gy, z0), id)
		m.menagerie.sentries[Vector3i(x0 + 7 + i * 2, gy, z0)].tier = i + 1   # (shows the tier marks too)
	# a wall, cracked more and more along its length
	for dx in range(0, 6):
		for dy in 3:
			w.set_block(Vector3i(x0 + 14 + dx, gy + dy, z0), Blocks.STONE)
	for i in 5:
		m.fx.emit("hit", Vector3(Vector3i(x0 + 14 + i, gy + 1, z0)), {"id": Blocks.STONE, "ratio": 0.15 + 0.2 * i})
	m.fx.emit("hit", Vector3(Vector3i(x0 + 15, gy, z0)), {"id": Blocks.STONE, "ratio": 0.5})
	m.fx.emit("hit", Vector3(Vector3i(x0 + 17, gy + 2, z0)), {"id": Blocks.STONE, "ratio": 0.8})
	w.set_block(Vector3i(x0 + 20, gy, z0), Blocks.GATE_BLUE)
	m.hit_gate(Vector3i(x0 + 20, gy, z0), 1)
	s.player.gadgets["whiteout"] = 3
	s.player.gadgets["paperweight"] = 2
	s.player.gadgets["stapler_sentry"] = 1
	s.player.gear = "magnet"
	# wide
	look(Vector3(x0 + 10.5, gy + 6.5, z0 + 13.5), Vector3(x0 + 10.5, gy + 1, z0 + 2.0))
	await snap("new_wide", out, 150)
	look(Vector3(x0 + 2.0, gy + 2.6, z0 + 6.5), Vector3(x0 + 2.0, gy + 2.5, z0 + 0.5))
	await snap("paperweights", out)
	look(Vector3(x0 + 9.0, gy + 1.8, z0 + 4.5), Vector3(x0 + 9.0, gy + 0.3, z0 + 0.5))
	await snap("sentries", out)
	look(Vector3(x0 + 17.0, gy + 1.8, z0 + 5.5), Vector3(x0 + 17.0, gy + 1.0, z0 + 0.5))
	await snap("crumple", out)
	# pinned machines (the sentries wrecked for the moment, or they shoot them)
	var mm := m.menagerie
	for st: MenagerieSystem.Sentry in mm.sentries.values():
		st.hp = 0.0
	for i in 3:
		var a := mm.spawn(["clamper", "clock_rat", "hound"][i], Vector3i(x0 + 8 + i * 2, gy - 1, z0 + 6))
		a.position = Vector3(x0 + 8.5 + i * 2.2, gy, z0 + 6.5)
		a.yaw = PI + 0.4 * (i - 1)
		a.stun = 999.0
		a.pinned = 999.0
	look(Vector3(x0 + 10.5, gy + 1.4, z0 + 10.5), Vector3(x0 + 10.5, gy + 0.3, z0 + 6.5))
	await snap("pinned", out)
	for a in mm.autos:
		mm._remove(a, false)
	for st: MenagerieSystem.Sentry in mm.sentries.values():
		st.hp = Config.MM_SENTRY_HP
	# a bottle in the air, and the magnet's pull
	s.ctl.hold("whiteout")
	look(Vector3(x0 + 17.0, gy + 0.2, z0 + 7.0), Vector3(x0 + 17.0, gy + 1.2, z0 + 0.5))
	await snap("fp_whiteout", out)
	m.dynamite.try_throw(s.player, (Vector3(x0 + 17.5, gy + 1.5, z0 + 0.5) - s.player.eye()).normalized(), false, "whiteout")
	await snap("whiteout_flight", out, 6)
	await snap("whiteout_splash", out, 30)
	s.ctl.hold("paperweight")
	await snap("fp_paperweight", out)
	s.ctl.hold("stapler_sentry")
	await snap("fp_stapler", out)
	for i in 3:
		m.spawn_pickup(["cheese", "scrap", "cheese"][i], Vector3(x0 + 15.0 + i * 1.5, gy + 0.3, z0 + 3.5), Vector3.ZERO)
	s.ctl.hold("wrench")
	s.player.flying = false
	s.player.gear_pressed = true
	await snap("magnet", out, 8)
	get_tree().quit()
