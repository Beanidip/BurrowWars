extends Node
## Cheese Express: a glowing express cheese in flight (confetti trail, combo
## tag) and the callout on the sticky note when one banks (OUT=dir).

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
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	await frames(150)
	# one in flight: up in the open air above the player, 4 gizmos so far
	var at := s.player.position + Vector3(0, 6.0, -6.0)
	var p := m.spawn_pickup("cheese", at, Vector3(0, 9.0, 0))
	for k in 4:
		CheeseExpress.touch(m, p, Vector3i(k, 0, 0), 0)
	p.express_start = at + Vector3(40, 0, 25)
	s.ctl.spectate("free")
	s.hud.hud_hidden = true
	for i in 22:
		look_at_from(p.pos + Vector3(2.2, 0.6, 3.2), p.pos)
		await get_tree().process_frame
	await snap("express_flight", out)
	# and one coming home: the callout and the vault confetti
	s.ctl.spectate("")
	s.hud.hud_hidden = false
	var home := CheeseExpress.base_spot(0) + Vector3(0, 1.0, 0)
	var q := m.spawn_pickup("cheese", home, Vector3.ZERO)
	q.from_team = 0
	q.from_rat = s.player.id
	for k in 5:
		CheeseExpress.touch(m, q, Vector3i(k, 9, 0), 0)
	q.express_start = home + Vector3(52, 0, 30)
	s.ctl.pitch = 0.25
	await frames(12)
	await snap("express_bank", out)
	get_tree().quit()
