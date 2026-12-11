extends Node
## Clothespin Zip-Line: a line with its pennants, a rat and two cheeses
## riding it, and the dotted placing preview, good and refused (OUT=dir,
## LEVEL=potato for the Potato preset).

var s: GameSession


func snap(n: String, out: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func look_at_from(from: Vector3, at: Vector3) -> void:
	var d := (at - from).normalized()
	s.ctl.spec.pos = from
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(d.y)


func aim_at(point: Vector3) -> void:
	var d := point - (s.player.position + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))


func _ready() -> void:
	var out := OS.get_environment("OUT")
	var tag := OS.get_environment("LEVEL")
	var was: Variant = Config.get_value("graphics")
	if tag != "":
		Config.set_value("graphics", tag)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "free", "seed": 4242, "team": 0, "class": "builder", "team_size": 1})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	var w := m.world
	await frames(60)
	# a yard in the sky above the base: a floor, a tall post and a short one
	var o := Vector3i(s.player.position.floor()) + Vector3i(0, 12, 0)
	for dx in range(-4, 24):
		for dz in range(-4, 5):
			w.set_block(o + Vector3i(dx, -1, dz), Blocks.GRASS)
			for dy in 9:
				w.set_block(o + Vector3i(dx, dy, dz), Blocks.AIR)
	for dy in 7:
		w.set_block(o + Vector3i(0, dy, 0), Blocks.STONE)
	for dy in 3:
		w.set_block(o + Vector3i(18, dy, 0), Blocks.BRICK)
	var r := s.player
	r.gadgets["zipline"] = 3
	r.equipped = "zipline"
	r.position = Vector3(o) + Vector3(2.5, 0, 0.5)
	m.try_use_equipped(r, {"cell": o + Vector3i(0, 6, 0), "normal": Vector3i(1, 0, 0), "id": Blocks.STONE}, Vector3.FORWARD, false)
	r.position = Vector3(o) + Vector3(16.5, 0, 0.5)
	print("line: ", m.try_use_equipped(r, {"cell": o + Vector3i(18, 2, 0), "normal": Vector3i(-1, 0, 0), "id": Blocks.BRICK}, Vector3.FORWARD, false), " lines ", m.zip.lines.size())
	var line: ZiplineSystem.Line = m.zip.lines.values()[0]
	await frames(10)
	# riders: a cheese, the player, another cheese (stepped by hand: game
	# time, not however long this machine takes to draw a frame)
	m.auto_step = false
	m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	for i in 30:
		m.step(1.0 / 60.0)
	r.position = line.a() + Vector3(0.8, -1.6, 0)
	r.zip_until = 0.0
	print("board: ", m.zip.try_board(r))
	for i in 30:
		m.step(1.0 / 60.0)
	m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	for i in 10:
		m.step(1.0 / 60.0)
	print("riders: ", line.riders.size(), " rat on line ", r.zip)
	s.ctl.spectate("free")
	s.hud.hud_hidden = true
	for i in 14:
		look_at_from(Vector3(o) + Vector3(9.0, 5.0, 9.5), Vector3(o) + Vector3(9.0, 3.6, 0.5))
		await get_tree().process_frame
	await snap("zip_line" + tag, out)
	for i in 3:
		look_at_from(r.position + Vector3(1.6, 1.3, 2.6), r.position + Vector3(0, 0.9, 0))
		await get_tree().process_frame
	await snap("zip_riders" + tag, out)
	# the placing preview: a first pin in, aiming at a good far end, then a bad one
	m.auto_step = true
	m.zip.take_back(r, line.a_cell)
	s.ctl.spectate("")
	s.hud.hud_hidden = false
	s.ctl.first_person = true
	w.set_block(o + Vector3i(6, 0, -3), Blocks.STONE)
	w.set_block(o + Vector3i(6, 1, -3), Blocks.STONE)
	w.set_block(o + Vector3i(6, 2, -3), Blocks.STONE)
	r.position = Vector3(o) + Vector3(4.5, 0, -2.5)
	r.vel = Vector3.ZERO
	s.ctl.select("gadgets", "zipline")
	m.try_use_equipped(r, {"cell": o + Vector3i(6, 2, -3), "normal": Vector3i(-1, 0, 0), "id": Blocks.STONE}, Vector3.FORWARD, false)
	r.position = Vector3(o) + Vector3(1.5, 0, 2.5)
	for i in 12:
		aim_at(Vector3(o) + Vector3(-1.5, 0.0, 3.5))
		await get_tree().process_frame
	print("hint: ", s.ctl.place_hint())
	await snap("zip_preview_ok" + tag, out)
	for i in 12:
		aim_at(Vector3(o) + Vector3(-1.5, 0.0, 1.5))
		await get_tree().process_frame
	print("hint: ", s.ctl.place_hint())
	await snap("zip_preview_bad" + tag, out)
	Config.set_value("graphics", was)
	get_tree().quit()
