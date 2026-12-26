extends "res://tests/dev/pico_shot.gd"
## Looks FROM to TO (numbers as F8 shows them) in a match: the shield and the
## mallet in the paws, a cheese on another rat (OUT=dir: hand_N.png).


func _ready() -> void:
	out = OS.get_environment("OUT")
	var first := maxi(1, int(OS.get_environment("FROM")))
	var last := int(OS.get_environment("TO"))
	if last <= 0:
		last = PicoLooks.LIST.size()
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
	for dx in range(-5, 11):
		for dz in range(-3, 9):
			for y in range(gy, gy + 8):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	var other: Rat = null
	for r in s.m.rats:
		if r.team == 1:
			other = r
	s.player.gear = "shield"
	look(Vector3(x0 + 3.0, gy + 0.35, z0 + 5.6), Vector3(x0 + 3.0, gy + 0.72, z0 + 2.0))
	s.ctl.hold("bonk")
	for i in 70:
		other.position = Vector3(x0 + 2.6, gy, z0 + 3.0)
		other.vel = Vector3.ZERO
		other.carried = 1
		await get_tree().process_frame
	s.m.process_mode = Node.PROCESS_MODE_DISABLED
	for n in range(first, last + 1):
		PicoLooks.pick(n - 1)
		await snap("hand_%d" % n, 8)
	get_tree().quit()
