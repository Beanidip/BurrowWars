extends Node
## Chalk pathing screenshot rig: a Menagerie match by day, the chalk routes
## from the nests to the vault, then a sealed colony (red chalk, breach X).
##   OUT=dir xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --path . res://tests/dev/chalk_shot.tscn

var main: Node
var s: GameSession
var out := ""


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://chalk_shot"
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func snap(n: String, frames := 10) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot %s  (%d fps)" % [n, Engine.get_frames_per_second()])


func look(from: Vector3, at: Vector3, first := false) -> void:
	s.player.position = from
	s.player.vel = Vector3.ZERO
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = first


func settle(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += get_process_delta_time()
		await get_tree().process_frame


func _run() -> void:
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 1,
		"mm_days": 3, "mm_day_len": 400.0, "mm_night_len": 60.0})
	for i in 1800:
		s = main.session
		if s != null and s.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var m := s.m
	var mm := m.menagerie
	var view: MenagerieView = _find_view(s)
	var home := MapGenerator.base_center(0)
	# wait for the routes
	for i in 900:
		await get_tree().process_frame
		if view != null and view.chalk != null and not view.chalk.routes.is_empty() and not view.chalk.pending():
			break
	await settle(0.5)
	var worst := 0.0
	# overview from above the colony
	look(home + Vector3(-6, 30, -6), home + Vector3(20, MapGenerator.GROUND - 30, 20))
	await snap("00_overview", 4)
	# along a route near the vault
	if view != null and view.chalk != null and not view.chalk.routes.is_empty():
		var r: ChalkPaths.Route = view.chalk.routes.values()[0]
		var k := maxi(0, r.cells.size() - 14)
		var c := Vector3(r.cells[k]) + Vector3(0.5, 0, 0.5)
		var ahead := Vector3(r.cells[r.cells.size() - 1]) + Vector3(0.5, 0, 0.5)
		look(c + Vector3(0, 2.4, 0) - (ahead - c).normalized() * 3.0, ahead, true)
		await snap("01_route_near_vault", 4)
		# a nest's end
		var c0 := Vector3(r.cells[0]) + Vector3(0.5, 0, 0.5)
		var c1 := Vector3(r.cells[mini(8, r.cells.size() - 1)]) + Vector3(0.5, 0, 0.5)
		look(c0 + Vector3(0, 3.0, 0) - (c1 - c0).normalized() * 4.0, c1, true)
		await snap("02_route_from_nest", 4)
		print("route cells %d sealed %s flags: trap %d roof %d drop %d mouth %d" % [r.cells.size(), r.sealed,
			_count(r, ChalkPaths.F_TRAP), _count(r, ChalkPaths.F_ROOF), _count(r, ChalkPaths.F_DROP), _count(r, ChalkPaths.F_MOUTH)])
		# a trap on the route: gold
		var tm := r.cells[r.cells.size() / 2]
		m.world.set_block(tm, Blocks.TRAP_BLUE)
		m.world.set_block(tm + Vector3i(1, 0, 0), Blocks.TRAP_BLUE)
		m.world.set_block(tm + Vector3i(-1, 0, 0), Blocks.TRAP_BLUE)
		for i in 240:
			await get_tree().process_frame
			if not view.chalk.pending() and i > 40:
				break
		look(Vector3(tm) + Vector3(0.5, 3.0, 0.5) + Vector3(2, 0, 3), Vector3(tm) + Vector3(0.5, 0, 0.5), true)
		await snap("03_trap_gold", 4)
		# a stretch of route under a roof (a tunnel): from the sky it must not show
		# through the ground; from inside the tunnel it does
		for rr: ChalkPaths.Route in view.chalk.routes.values():
			var ki := -1
			for j in rr.cells.size():
				if j < rr.flags.size() and (int(rr.flags[j]) & ChalkPaths.F_ROOF) != 0 and j > 2:
					ki = j
					break
			if ki < 0:
				continue
			var tc := Vector3(rr.cells[ki]) + Vector3(0.5, 0, 0.5)
			var top := tc.y
			for y in range(int(tc.y) + 1, 63):
				if Blocks.SOLID[m.world.get_block(int(tc.x), y, int(tc.z))] != 0:
					top = float(y + 1)
			look(Vector3(tc.x + 6.0, maxf(top, tc.y) + 10.0, tc.z + 6.0), tc, false)
			await snap("08_tunnel_route_from_above", 6)
			var tn := Vector3(rr.cells[mini(ki + 4, rr.cells.size() - 1)]) + Vector3(0.5, 0, 0.5)
			look(tc + Vector3(0, 0.2, 0) - (tn - tc).normalized() * 0.6, tn, true)
			await snap("09_tunnel_route_inside", 6)
			print("tunnel cell %s depth below surface %.1f" % [rr.cells[ki], top - tc.y])
			break
	# wall the vault in: red chalk, breach X
	var zone := MapGenerator.base_zone(0)
	var x0 := int(zone.position.x) - 2
	var x1 := int(zone.end.x) + 1
	var z0 := int(zone.position.z) - 2
	var z1 := int(zone.end.z) + 1
	var t_spam0 := Time.get_ticks_usec()
	var frames := 0
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			if x == x0 or x == x1 or z == z0 or z == z1:
				for y in range(MapGenerator.GROUND - 2, MapGenerator.GROUND + 5):
					var c := Vector3i(x, y, z)
					if m.world.get_cell(c) != Blocks.SPAWNER:
						m.world.set_block(c, Blocks.TEAM_BLUE)
						m.placed_team[c] = 0
				var f0 := Time.get_ticks_usec()
				await get_tree().process_frame
				worst = maxf(worst, (Time.get_ticks_usec() - f0) / 1000.0)
				frames += 1
	print("walling in: %d frames, worst frame %.1f ms, %d ms total" % [frames, worst, (Time.get_ticks_usec() - t_spam0) / 1000])
	for i in 600:
		await get_tree().process_frame
		if view != null and view.chalk != null and not view.chalk.pending() and i > 60:
			break
	await settle(0.5)
	look(home + Vector3(-6, 30, -6), home + Vector3(20, MapGenerator.GROUND - 30, 20))
	await snap("04_sealed_overview", 4)
	if view != null and view.chalk != null:
		for r: ChalkPaths.Route in view.chalk.routes.values():
			print("sealed %s breach %s cells %d" % [r.sealed, r.breach, r.cells.size()])
			if r.sealed and r.breach.y >= 0:
				var b := Vector3(r.breach) + Vector3(0.5, 0.5, 0.5)
				var outward := (b - home)
				outward.y = 0.0
				look(b + outward.normalized() * 5.0 + Vector3(0, 2.0, 0), b, true)
				await snap("05_breach_x", 4)
				break
	# night falls: the chalk blows away
	mm._dusk()
	look(home + Vector3(-6, 30, -6), home + Vector3(20, MapGenerator.GROUND - 30, 20))
	await snap("06_dusk_fading", 20)
	await snap("07_night_gone", 70)
	get_tree().quit()


func _count(r: ChalkPaths.Route, bit: int) -> int:
	var n := 0
	for i in r.flags.size():
		if r.flag(i) & bit:
			n += 1
	return n


func _find_view(root: Node) -> MenagerieView:
	for c in root.get_children():
		if c is MenagerieView:
			return c
		var f := _find_view(c)
		if f != null:
			return f
	return null
