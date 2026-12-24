extends Node
## Leak check: five matches back to back through the real menu. After the
## second, nodes, objects and orphans must stay flat.
##   godot --headless --path . res://tests/leak_runner.tscn
##   BW_LEAK=race,menagerie: those modes only.

const MODES := ["race", "capture_the_cheese", "menagerie", "free"]
const ROUNDS := 5
const SETTLED := 2          # matches before the counts must hold still (caches fill on the first)
const SLACK := 6            # objects that may come and go between two menus (sounds, tweens)

var main: Node
var _fails := 0


func _ready() -> void:
	PlayerController.loadouts_on = false
	MatchRecorder.save_files = false
	Career.reset_for_tests("user://leak_career.cfg")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _match(mode: String) -> void:
	var how := {"mode": mode, "seed": 4242, "goal": 20, "team": 0, "class": "digger", "team_size": 2,
		"rulez": {"setup_phase": 30} if mode == "race" else {}}
	main.start_match(how)
	main.start_match(how)   # (twice at once, as a quick double press or a server's next round can: the first one gives way)
	for i in 3600:
		if main.session != null and is_instance_valid(main.session) and main.session.loaded:
			break
		await get_tree().process_frame
	var s: GameSession = main.session
	await frames(30)
	if s.m.setup_phase.enabled() and s.m.setup_phase.left > 0.0:
		s.m.setup_phase.finish()   # (the wall comes down)
	# a bit of everything that makes nodes: menus, blocks, a blast, loose cheese
	s.hud.open_dialog("workshop")
	await frames(5)
	s.hud.close_dialog()
	var at := s.player.position + Vector3(6, 0, 6)
	var cell := Vector3i(at.floor())
	cell.y = s.m.world.surface_y(cell.x, cell.z)
	for g: String in ["conveyor", "fan", "spring"]:
		s.m.world.set_block(cell, ClassDefs.gadget_block(g, 0, Vector3(1, 0, 0)))
		await frames(3)
	s.m.dynamite.spawn(at + Vector3(0, 2, 0), Vector3.ZERO, s.player.id, 0.3)
	s.m.spawn_pickup("cheese", at + Vector3(0, 3, 0), Vector3.ZERO)
	await get_tree().create_timer(3.0, true, true).timeout
	main.show_menu()
	await frames(20)


func _counts() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"MB": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)}


func _run() -> void:
	await frames(10)
	var only := OS.get_environment("BW_LEAK")
	for mode: String in (only.split(",") if only != "" else PackedStringArray(MODES)):
		var base := {}
		var ok := true
		for i in ROUNDS:
			await _match(mode)
			var now := _counts()
			print("leak  %s %d: %s" % [mode, i + 1, now])
			if i + 1 == SETTLED:
				base = now
			elif i + 1 > SETTLED:
				ok = ok and int(now["nodes"]) <= int(base["nodes"]) and int(now["orphans"]) <= int(base["orphans"]) \
					and int(now["objects"]) <= int(base["objects"]) + SLACK
		print("%s  %s: %d matches, counts flat after match %d" % ["ok  " if ok else "FAIL", mode, ROUNDS, SETTLED])
		if not ok:
			_fails += 1
			for id in Node.get_orphan_node_ids():
				var n := instance_from_id(id) as Node
				print("orphan  %s '%s' script=%s children=%d" % [n.get_class(), n.name, (n.get_script() as Script).resource_path if n.get_script() != null else "-", n.get_child_count()])
	print("---- leaks: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
