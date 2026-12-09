extends Node
## Pop-out lighting: rats and loose cheese with and without the warm rim
## (OUT=dir).

var s: GameSession


func snap(n: String, out: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func sprites(n: Node, out: Array) -> void:
	if n is RatSprite:
		out.append(n)
	for c in n.get_children():
		sprites(c, out)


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
	await frames(30)
	var m: Match = s.m
	s.ctl.first_person = false
	s.ctl.cam_dist = 4.5
	s.ctl.pitch = -0.3
	var p := s.player
	var fwd := Vector3(-sin(s.ctl.yaw), 0, -cos(s.ctl.yaw))
	var right := fwd.cross(Vector3.UP)
	var k := 0
	for r: Rat in m.rats:
		if r == p:
			continue
		r.position = p.position + fwd * (3.0 + k) + right * (k - 1.5) * 1.4
		r.vel = Vector3.ZERO
		r.is_bot = false
		k += 1
		if k >= 4:
			break
	for i in 3:
		m.spawn_pickup("cheese", p.position + fwd * 3.0 + right * (i - 1) * 0.8 + Vector3(0, 0.5, 0), Vector3.ZERO)
	await frames(40)
	print("pickups ", m.pickups.size())
	await snap("rim_on", out)
	var all: Array = []
	sprites(s, all)
	for sp: RatSprite in all:
		sp._rim.set_shader_parameter("strength", 0.0)
	(MatchView.cheese_material().next_pass as ShaderMaterial).set_shader_parameter("strength", 0.0)
	await frames(2)
	await snap("rim_off", out)
	get_tree().quit()
