extends Node
## Celestial Moon Cheese: the landing rings, the landing icon under a falling one, the big centre moon and a side one
## with its through-wall marker, and the callout when one banks (OUT=dir).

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
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": true})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	await frames(120)
	var mid: Vector3 = m.moon.spots[0]
	s.ctl.spectate("free")
	s.hud.hud_hidden = true
	# the warning: golden rings where they will land
	m.moon.next_drop = m.time
	for i in 30:
		look_at_from(mid + Vector3(7, 6, 9), mid)
		await get_tree().process_frame
	await snap("moon_rings", out)
	# falling: the flat moon icon on the ground where it will land
	for p in m.pickups.duplicate():
		if p.kind == MoonCheese.BIG:
			m.pickups.erase(p)
	var drop := m.moon.drop(0)
	for i in 600:
		look_at_from(mid + Vector3(7, 6, 9), mid + Vector3(0, 2.0, 0))
		await get_tree().process_frame
		if drop.pos.y < mid.y + 7.0:
			break
	await snap("moon_falling", out)
	# landed: the Celestial Cheese in the middle
	for i in 260:
		look_at_from(mid + Vector3(3.5, 2.2, 4.5), mid + Vector3(0, 0.6, 0))
		await get_tree().process_frame
	await snap("moon_center", out)
	# a side one, from far off: the marker through the hills
	var side: Vector3 = m.moon.spots[1]
	for i in 20:
		look_at_from(side + Vector3(-14, 9, -14), side)
		await get_tree().process_frame
	await snap("moon_side", out)
	# banked: the callout on the sticky note
	s.ctl.spectate("")
	s.hud.hud_hidden = false
	var home := CheeseExpress.base_spot(0) + Vector3(0, 1.0, 0)
	for p in m.pickups:
		if p.kind == MoonCheese.BIG:
			p.pos = home
			CheeseExpress.touch(m, p, Vector3i(1, 9, 0), 0)
			CheeseExpress.touch(m, p, Vector3i(2, 9, 0), 0)
			CheeseExpress.touch(m, p, Vector3i(3, 9, 0), 0)
			p.express_start = home + Vector3(54, 0, 54)
	s.ctl.pitch = 0.25
	await frames(14)
	await snap("moon_bank", out)
	get_tree().quit()
