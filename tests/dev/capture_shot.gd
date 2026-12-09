extends Node
## Capture the Cheese: Red's wheel on its pedestal, the same wheel hauled
## overhead with a "x3 PAWS" badge and helper lines, the stalemate
## spotlight, and the HUD's wheel line under the scoreboard (OUT=dir).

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


func _ready() -> void:
	var out := OS.get_environment("OUT")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": CaptureSystem.MODE, "seed": 4242, "goal": 3, "team": 0, "class": "builder", "team_size": 3})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	m.bots_paused = true
	await frames(120)
	# 1: a wheel on its pedestal
	var home := CaptureSystem.home_spot(1)
	s.ctl.spectate("free")
	s.hud.hud_hidden = true
	for i in 30:
		look_at_from(home + Vector3(-3.0, 1.2, -3.2), home)
		await get_tree().process_frame
	await snap("ctc_pedestal", out)
	# 2: hauled by the player with two teammates close by
	var w: CaptureSystem.Wheel = m.capture.wheels[1]
	var me := s.player
	# (a cleared patch of ground mid-map: away from both bases and the trees)
	var c := Vector3i(VoxelWorld.SX / 2, 0, VoxelWorld.SZ / 2 - 20)
	c.y = int(m.meteors.surface(c.x, c.z))
	for dx in range(-7, 8):
		for dz in range(-7, 8):
			m.world.set_block(c + Vector3i(dx, -1, dz), Blocks.GRASS)
			for dy in 10:
				m.world.set_block(c + Vector3i(dx, dy, dz), Blocks.AIR)
	me.position = Vector3(c) + Vector3(0.5, 0, 0.5)
	m.capture.grab(w, me)
	var n := 0
	for r in m.rats:
		if r.team == 0 and r != me and n < 2:
			n += 1
			r.position = me.position + Vector3(1.8 * n - 2.7, 0, 1.6)
	await frames(10)
	for i in 30:
		look_at_from(me.position + Vector3(4.5, 3.0, 3.5), me.position + Vector3(0, 1.2, 0))
		await get_tree().process_frame
	await snap("ctc_team_haul", out)
	# 3: the stalemate spotlight, seen from far off
	m.capture.spotlight = true
	for i in 30:
		look_at_from(me.position + Vector3(26, 7, 20), me.position + Vector3(0, 2, 0))
		await get_tree().process_frame
	await snap("ctc_spotlight", out)
	# 4: the player's view with the HUD (scoreboard + wheel line)
	s.ctl.spectate("")
	s.hud.hud_hidden = false
	await frames(30)
	await snap("ctc_hud", out)
	get_tree().quit()
