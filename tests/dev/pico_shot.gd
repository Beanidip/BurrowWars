extends Node
## Beani's picoCAD models (PicoModels), each where a player meets it: in the
## paw, on the off paw, thrown, loose, on a rat's head (OUT=dir).

var s: GameSession
var out := ""


func snap(n: String, frames := 30) -> void:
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
	out = OS.get_environment("OUT")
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
	var m := s.m
	var w := m.world
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 14
	var z0 := int(home.z) - 4
	var gy := MapGenerator.GROUND
	for dx in range(-6, 14):
		for dz in range(-6, 12):
			for y in range(gy, gy + 8):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	for g: String in ["decoy", "whiteout", "jam"]:
		s.player.gadgets[g] = 3
	var at := Vector3(x0 + 4.0, gy + 0.6, z0 + 1.0)
	look(Vector3(x0 + 4.0, gy + 0.2, z0 + 7.0), at)
	await snap("empty", 120)
	for it: String in ["decoy", "whiteout", "jam", "bonk"]:
		s.ctl.hold(it)
		await snap("held_" + it)
	s.ctl.hold("bonk")
	s.player.gear = "shield"
	await snap("held_shield")
	s.player.gear = ""
	# another rat with three cheese on its head
	var other: Rat = null
	for r in m.rats:
		if r != s.player:
			other = r
	look(Vector3(x0 + 3.0, gy + 0.5, z0 + 5.8), Vector3(x0 + 3.0, gy + 1.0, z0 + 3.0))
	s.ctl.hold("bonk")
	for i in 40:
		other.position = Vector3(x0 + 3.0, gy, z0 + 3.0)
		other.vel = Vector3.ZERO
		other.carried = 3
		await get_tree().process_frame
	await snap("carried", 0)
	other.carried = 0
	m.process_mode = Node.PROCESS_MODE_DISABLED   # (everything holds still; the views keep drawing)
	# loose cheese on the ground
	for i in 3:
		m.spawn_pickup("cheese", Vector3(x0 + 7.0 + i * 1.1, gy + 0.2, z0 + 3.0 - i * 0.4), Vector3.ZERO)
	look(Vector3(x0 + 8.0, gy + 0.6, z0 + 5.6), Vector3(x0 + 8.0, gy + 0.3, z0 + 3.0))
	await snap("loose")
	# both bottles in the air
	for i in 2:
		var b := m.dynamite.spawn(Vector3(x0 + 2.6 + i * 0.9, gy + 1.1, z0 - 1.5), Vector3.ZERO, s.player.id, 99.0)
		b.whiteout = true
		b.jam = i == 1
	look(Vector3(x0 + 3.05, gy + 0.4, z0 + 0.6), Vector3(x0 + 3.05, gy + 1.1, z0 - 1.5))
	await snap("thrown")
	get_tree().quit()
