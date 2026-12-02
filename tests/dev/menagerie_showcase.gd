extends Node
## Mechanical Menagerie screenshot rig: a real match, short days.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --path . res://tests/dev/menagerie_showcase.tscn     (OUT=dir)

var main: Node
var s: GameSession
var out := ""


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://mm_showcase"
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func snap(n: String, frames := 10) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot %s  (%d fps, %d machines)" % [n, Engine.get_frames_per_second(), s.m.menagerie.autos.size()])


func look(from: Vector3, at: Vector3, first := false) -> void:
	s.player.position = from
	s.player.vel = Vector3.ZERO
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = first


func _run() -> void:
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 3,
		"mm_days": 3, "mm_day_len": 20.0, "mm_night_len": 60.0})
	for i in 1800:
		s = main.session
		if s != null and s.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var mm := s.m.menagerie
	var home := MapGenerator.spawn_point(0)
	# the map: overview from above the colony, then inside a cave
	look(home + Vector3(-2, 26, -2), Vector3(84, MapGenerator.GROUND, 84))
	await snap("00_overview", 3)
	look(home + Vector3(-2, 26, -2), Vector3(84, MapGenerator.GROUND, 84))
	if not mm.nests.is_empty():
		var nest: Vector3i = mm.nests.keys()[0]
		var toward := (home - Vector3(nest)).normalized()
		look(Vector3(nest) + toward * 7.0 + Vector3(0.5, 0.2, 0.5), Vector3(nest) + Vector3(0.5, 0.5, 0.5))
		await snap("00_cave", 4)
	# every automaton, four to a shot, frozen in place in front of the colony
	var kinds := MenagerieSystem.ROSTER.keys()
	for g in 4:
		var row := Vector3(home.x + 12, 0, home.z - 6 + g * 7)
		var spawned: Array = []
		for i in range(g * 4, mini(g * 4 + 4, kinds.size())):
			var p := Vector3(row.x + (i % 4) * 1.9, 0, row.z)
			p.y = s.m.world.surface_y(int(p.x), int(p.z))
			var a := mm.spawn(String(kinds[i]), Vector3i(p.floor()) + Vector3i.DOWN)
			a.position = p + Vector3(0.5, 0.1, 0.5)
			a.yaw = -0.6
			a.stun = 999.0
			spawned.append(a)
		var gy := float(s.m.world.surface_y(int(row.x + 3), int(row.z)))
		look(Vector3(row.x + 3.4, gy + 0.6, row.z + 4.2), Vector3(row.x + 3.4, gy + 0.3, row.z + 0.5))
		await snap("01_roster_%d" % g, 20)
		for a: Variant in spawned:
			if is_instance_valid(a):
				mm._remove(a, false)
	# sentries in all three tiers, by the colony
	var sc := Vector3i(int(home.x) + 8, 0, int(home.z) + 6)
	for k in 2:
		for t in 3:
			var c := Vector3i(sc.x + t * 2, 0, sc.z + k * 2)
			c.y = s.m.world.surface_y(c.x, c.z)
			s.m.world.set_block(c, Blocks.SENTRY_SCRAP if k == 0 else Blocks.SENTRY_GLUE)
			mm.sentries[c].tier = t + 1
	var sy := s.m.world.surface_y(sc.x + 2, sc.z + 1)
	look(Vector3(sc.x + 2.5, sy + 1.5, sc.z + 6.5), Vector3(sc.x + 2.5, sy + 0.4, sc.z + 1.0))
	await snap("02_sentries", 20)
	for a in mm.autos:
		a.stun = 0.0
	# skip to night and watch the raid come in
	mm.phase_t = 0.5
	for i in 60 * 25:
		await get_tree().process_frame
		if i == 60 * 8:
			look(home + Vector3(-2, 2.5, 6), home + Vector3(8, 0.5, -4))
			await snap("03_night_raid", 2)
		if i == 60 * 16:
			await snap("04_night_raid_later", 2)
	look(home + Vector3(0, 0.2, 0), home + Vector3(10, 0.6, -3), true)
	await snap("05_first_person", 4)
	print("vault %d, machines %d, scrapped %d, night %s day %d" % [s.m.scores[0], mm.autos.size(), mm.killed, mm.night, mm.day])
	get_tree().quit()
