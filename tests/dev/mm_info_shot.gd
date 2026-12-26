extends Node
## Pictures of what the Menagerie tells you: the day box, the night box, a low
## vault, a wrecked sentry's marker, your best night (setup page, results). OUT=dir.

var out := OS.get_environment("OUT")


func _shot(tag: String, frames := 20) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/mm_%s.png" % [out, tag])
	print("shot ", tag)


func _ready() -> void:
	PlayerController.loadouts_on = false
	Career.reset_for_tests("user://test_mm_info.cfg")
	Career.keep_best_night("normal", 2)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	main.menu._mode = "menagerie"
	main.menu._setup_page()
	await _shot("setup_best")
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 2, "mm_days": 3})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	var m: Match = main.session.m
	var mm := m.menagerie
	var me: Rat = main.session.player
	m.bots_paused = true
	main.session.ctl.first_person = false
	await _shot("day", 150)
	# the guards at a nest
	var home := me.position
	var nest: Vector3i = mm.nests.keys()[0]
	var spot := Vector3(nest) + Vector3(0.5, 0.0, 0.5)
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		if m.world.line_of_sight(spot + Vector3(0, 1.3, 0), spot + d * 9.0 + Vector3(0, 1.3, 0)):
			me.position = spot + d * 9.0 + Vector3(0, 0.6, 0)
			main.session.ctl.yaw = atan2(d.x, d.z)
			break
	me.mm_grace = 60.0
	main.session.ctl.first_person = true
	await _shot("guards", 90)
	main.session.ctl.first_person = false
	me.position = home
	m.world.set_block(nest, Blocks.AIR)
	await _shot("day_nest_wrecked", 6)
	mm.day = 3
	mm._dusk()
	await _shot("dusk", 6)
	mm.phase_t = mm.night_len_now * 0.66
	await _shot("night", 30)
	mm.phase_t = mm.night_len_now * 0.645
	await _shot("night_siege", 6)
	mm.phase_t = mm.night_len_now * 0.27
	await _shot("night_rush", 6)
	m.scores[0] = MenagerieNews.LOW
	await _shot("vault_low", 6)
	for a: Automaton in mm.autos.duplicate():
		mm._remove(a, false)
	mm.queue.clear()
	mm.wave_left = 0
	var ahead := -Vector3(sin(main.session.ctl.yaw), 0, cos(main.session.ctl.yaw))
	var cell := Vector3i((me.position + ahead * 7.0).floor()) + Vector3i(2, 0, 0)
	cell.y = m.world.surface_y(cell.x, cell.z)
	m.world.set_block(cell, Blocks.SENTRY_GLUE)
	var claw := mm.spawn("staplejaw", cell + Vector3i(3, 0, 0))
	var s: MenagerieSystem.Sentry = mm.sentries[cell]
	s.hp = 1.0
	mm._hit_sentry(claw, s)
	mm._remove(claw, false)
	await _shot("sentry_wrecked", 6)
	main.session.ctl.yaw += PI
	await _shot("sentry_wrecked_behind", 30)
	m.scores[0] = 0
	mm.nights_done = 4
	mm._finish(1, "")
	await _shot("results", 240)
	get_tree().quit()
