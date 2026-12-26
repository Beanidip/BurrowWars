extends "res://tests/dev/pico_shot.gd"
## Beani's Conveyor on trial: big in each look, then a line of it laid over
## real belts in a match (OUT=dir; Vulkan or not). The game itself doesn't use it.

const LOOKS := [0, 11, 12, 13]


func tile(height: float, on: Node) -> MeshInstance3D:
	## One block long and wide, its bottom at y 0, its arrows along +X.
	var mi := MeshInstance3D.new()
	mi.mesh = PicoModels.mesh(PicoModels.CONVEYOR, 0.25)
	mi.material_override = PicoModels.material(PicoModels.CONVEYOR)
	mi.basis = Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.0, height / 0.25, 1.0))
	mi.position.y = height * 0.5
	on.add_child(mi)
	return mi


func _cheese(x0: int, gy: int, z0: int) -> Array:
	return [2.5, 4.5].map(func(x: float): return s.m.spawn_pickup("cheese", Vector3(x0 + x, gy + 0.3, z0 + 3.5), Vector3.ZERO))


func _ready() -> void:
	out = OS.get_environment("OUT")
	var stage := Node3D.new()
	add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.80, 0.86, 0.72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.76, 0.70, 0.84)
	e.ambient_light_energy = Graphics.AMBIENT
	env.environment = e
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.1
	sun.rotation = Vector3(-0.8, 0.55, 0)
	stage.add_child(sun)
	PaperKit.set_look(Graphics.look())
	var turn := Node3D.new()
	turn.rotation = Vector3(0.62, 0.5, 0)
	stage.add_child(turn)
	tile(0.25, turn).position.y = 0.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3.6)
	cam.fov = 17
	stage.add_child(cam)
	cam.make_current()
	for i: int in LOOKS:
		PicoLooks.pick(i)
		await snap("big_%d" % (i + 1), 4)
	stage.queue_free()
	PicoLooks.pick(0)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var w := s.m.world
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 14
	var z0 := int(home.z) - 4
	var gy := MapGenerator.GROUND
	for dx in range(-6, 14):
		for dz in range(-6, 12):
			for y in range(gy, gy + 8):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	for dx in 7:
		w.set_block(Vector3i(x0 + dx, gy, z0 + 3), Blocks.CONV_XP)
	s.ctl.hold("bonk")
	var from := Vector3(x0 + 2.6, gy + 0.55, z0 + 5.7)
	var at := Vector3(x0 + 3.5, gy + 0.15, z0 + 3.4)
	look(from, at)
	await snap("wait", 90)
	s.m.process_mode = Node.PROCESS_MODE_DISABLED
	var cheese := _cheese(x0, gy, z0)
	look(from, at)
	await snap("line_today", 30)
	# the same line in Beani's model
	for dx in 7:
		w.set_block(Vector3i(x0 + dx, gy, z0 + 3), Blocks.AIR)
	for c: Variant in cheese:
		s.m.pickups.erase(c)
	s.m.process_mode = Node.PROCESS_MODE_INHERIT   # (so the ground is drawn again without them)
	await snap("wait", 60)
	s.m.process_mode = Node.PROCESS_MODE_DISABLED
	cheese = _cheese(x0, gy, z0)
	var line := Node3D.new()
	add_child(line)
	for h: Array in [["flat", 0.12, 0.0], ["sunk", 0.25, -0.15], ["full", 0.25, 0.0]]:
		for c in line.get_children():
			c.free()
		for dx in 7:
			var t := tile(float(h[1]), line)
			t.position += Vector3(x0 + dx + 0.5, gy + float(h[2]), z0 + 3.5)
		for i: int in LOOKS:
			if h[0] != "flat" and i != 13:
				continue
			PicoLooks.pick(i)
			look(from, at)
			await snap("line_%s_%d" % [h[0], i + 1], 20)
	get_tree().quit()
