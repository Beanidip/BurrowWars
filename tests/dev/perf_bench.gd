extends Node
## Frame-cost benchmark (run under xvfb; numbers are relative - software GL).
## ARENA=<id> picks a themed arena, LEVEL=low|medium|lite|high the graphics level. Prints per scenario: frame ms, process ms, physics ms, draw calls, primitives,
## objects, and the Menagerie's own step cost.
##   MACHINES=80  QUALITY=high|medium|low (if the setting exists)
##   KEEP=1: machines are healed every frame, so the count holds through the measurement

var s: GameSession
var main: Node


func measure(label: String, frames := 240) -> void:
	for i in 6:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var proc := 0.0
	var phys := 0.0
	var draws := 0.0
	var prims := 0.0
	var objs := 0.0
	var mm := s.m.menagerie
	var mm0: int = mm.perf[0]
	var think0: int = mm.perf[2]
	var body0: int = mm.perf[3]
	var keep := OS.get_environment("KEEP") != ""   # (KEEP=1: machines can't be destroyed, so the count holds for a fair before/after)
	for i in frames:
		await get_tree().process_frame
		if keep:
			for a: Automaton in mm.autos:
				a.hp = a.max_hp
				a.pumps = 0.0
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	print("BENCH %-14s frame %6.1f ms | process %5.2f ms | physics %5.2f ms | draws %5d | prims %7d | objects %5d | machines %d | mm step %.2f ms/frame" % [
		label, ms, proc / frames * 1000.0, phys / frames * 1000.0, int(draws / frames), int(prims / frames), int(objs / frames),
		mm.autos.size(), (mm.perf[0] - mm0) / 1000.0 / frames])
	print("BENCH   minds %.2f ms/frame, bodies %.2f ms/frame" % [(mm.perf[2] - think0) / 1000.0 / frames, (mm.perf[3] - body0) / 1000.0 / frames])


func proc_ms(frames := 60) -> float:
	var t := 0.0
	for i in frames:
		await get_tree().process_frame
		t += Performance.get_monitor(Performance.TIME_PROCESS)
	return t / frames * 1000.0


func breakdown(root: Node) -> void:
	## Switch each part's _process off in turn: what it costs.
	var base := await proc_ms()
	print("BREAK base %.2f ms" % base)
	var nodes: Array[Node] = []
	for n in root.get_children():
		nodes.append(n)
	for n in s.m.world.get_children().slice(0, 1):
		nodes.append(n)
	for n in nodes:
		var all := n.find_children("*", "Node", true, false)
		all.append(n)
		var was: Array = []
		for c in all:
			was.append(c.is_processing())
			c.set_process(false)
		var without := await proc_ms()
		for i in all.size():
			all[i].set_process(was[i])
		print("BREAK %-24s %-20s saves %7.2f ms (%d nodes)" % [n.name, n.get_class(), base - without, all.size()])


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var q := OS.get_environment("LEVEL")   # (low = Potato, medium = Smooth, lite, high = Papercraft)
	if q != "":
		Config.set_value("graphics", q)
	var opts := {"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 3, "mm_day_len": 900.0, "mm_night_len": 900.0}
	if OS.get_environment("ARENA") != "":
		opts["arena"] = OS.get_environment("ARENA")   # (ARENA=blade_rat_city ...)
	main.start_match(opts)
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	s.ctl.first_person = false
	var home := MapGenerator.spawn_point(0)
	s.player.position = home
	s.ctl.yaw = -2.4
	s.ctl.pitch = -0.25
	await measure("day")
	if OS.get_environment("BREAKDOWN") != "":
		await breakdown(s)
	var mm := s.m.menagerie
	var n := int(OS.get_environment("MACHINES")) if OS.get_environment("MACHINES") != "" else 80
	var kinds := ["hound", "pouncer", "rhino", "cheese_fox", "staplejaw", "clock_rat", "inkling", "clamper"]
	for i in n:
		var a := mm.spawn(String(kinds[i % kinds.size()]), mm.nests.keys()[i % mm.nests.size()])
		var p := home + Vector3(8 + (i % 10) * 1.6, 0, -6 + (i / 10) * 1.6)
		p.y = s.m.world.surface_y(int(p.x), int(p.z))
		a.position = p
		a.unstick()
	mm.night = true
	mm.phase_t = 400.0
	await measure("night_%d" % n, 240)
	get_tree().quit()
