extends Node
## Frame times for the first seconds of a match, from the moment the loading
## screen lifts (MODE=race|scrap|menagerie). Prints each second's frame count
## and worst frame, to see what a player feels right after loading.

func _ready() -> void:
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "race"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	main.start_match({"mode": mode, "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 4})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	print("loaded after %d ms" % (Time.get_ticks_msec() - t0))
	var cover_gone := false
	for sec in int(OS.get_environment("SECS") if OS.get_environment("SECS") != "" else "12"):
		var start := Time.get_ticks_usec()
		var worst := 0
		var frames := 0
		var last := start
		while Time.get_ticks_usec() - start < 1000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			frames += 1
		var covered := false
		for c in main.get_children():
			if c is LoadingScreen:
				covered = true
		var top := []
		for k in Engine.get_meta_list():
			if String(k).begins_with("prof_"):
				top.append("%s %.0f" % [String(k).substr(5), Engine.get_meta(k) / 1000.0])
				Engine.set_meta(k, 0)
		print("    ", top)
		print("s%-2d frames %3d worst %5.1f ms%s" % [sec, frames, worst / 1000.0, "  (loading screen up)" if covered else ""])
	get_tree().quit()
