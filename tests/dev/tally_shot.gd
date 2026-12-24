extends Node
## Pencil tallies on gizmos that brought a cheese home (OUT=dir, LEVEL=high).

var s: GameSession


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var out := OS.get_environment("OUT")
	if OS.get_environment("LEVEL") != "":
		Config.set_value("graphics", OS.get_environment("LEVEL"))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "race", "seed": 4242, "goal": 60, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	m.bots.clear()
	var at := Vector3i(MapGenerator.approach_point(0).floor()) + Vector3i(6, 0, 6)
	at.y = m.world.surface_y(at.x, at.z)
	for x in range(-2, 8):
		for z in range(-3, 4):
			m.world.set_block(at + Vector3i(x, -1, z), Blocks.GRASS)
			for y in 4:
				m.world.set_block(at + Vector3i(x, y, z), Blocks.AIR)
	var kinds := ["spring", "aspring", "conveyor", "fan", "catapult", "grabber"]
	for i in kinds.size():
		var c := at + Vector3i(i, 0, 0)
		m.world.set_block(c, ClassDefs.gadget_block(kinds[i], 0, Vector3(0, 0, -1)))
		for k in [1, 5, 10, 3, 7, 6][i]:
			s._view.tallies._stroke(c)
	s._view.tallies._fresh.clear()
	s._view.tallies._build()
	await frames(110)   # (the loading cover folds away)
	s.ctl.spectate("free")
	s.hud.hud_hidden = true
	for shot: Array in [["near", Vector3(2.6, 1.3, 3.6), Vector3(2.4, 0.2, 0)], ["close", Vector3(-0.6, 0.9, 2.4), Vector3(1.2, 0.2, 0)], ["far", Vector3(-1.5, 3.0, 7.5), Vector3(2.6, 0.2, 0)]]:
		var d := ((shot[2] as Vector3) - (shot[1] as Vector3)).normalized()
		s.ctl.spec.pos = Vector3(at) + shot[1] + Vector3(0.5, 0, 0.5)
		s.ctl.yaw = atan2(-d.x, -d.z)
		s.ctl.pitch = asin(d.y)
		await frames(12)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/tally_%s.png" % [out, shot[0]])
	get_tree().quit()
