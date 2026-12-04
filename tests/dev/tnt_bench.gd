extends Node
## TNT going off next to the player: how long the blast itself takes, and
## the worst frames just after (views, effects, re-meshing). N=how many TNT.

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 1})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 120:
		await get_tree().process_frame
	var s = main.session
	var m: Match = s.m
	var p: Rat = s.player
	var n := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 1
	for k in n:
		var c := Vector3i(int(p.position.x) + 5 + k * 2, int(p.position.y) - 1, int(p.position.z) + 3)
		m.world.set_block(c, Blocks.TNT)
		m.tnt[c] = m._tnt_entry(c, p.id)
	for i in 30:
		await get_tree().process_frame
	var cells: Array = m.tnt.keys()
	var t0 := Time.get_ticks_usec()
	for c: Vector3i in cells:
		m._explode(c)
	print("blast() calls: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var last := Time.get_ticks_usec()
	var worst := 0
	var frames := []
	for i in 60:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append(snappedf((now - last) / 1000.0, 0.1))
		worst = maxi(worst, now - last)
		last = now
	print("worst frame after: %.1f ms" % (worst / 1000.0))
	print("first frames: ", frames.slice(0, 12))
	get_tree().quit()
