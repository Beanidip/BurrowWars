extends Node
## Stutter hunt: a long bot match watched by the player's camera, measured
## frame by frame.
##   1. Judder: how evenly the camera moves from frame to frame while the rat
##      runs (MAX_FPS frames a second against the 60 Hz physics tick).
##      NO_SMOOTH=1 draws without the in-between-ticks smoothing, to compare.
##   2. Spikes: every frame slower than SPIKE_MS (default 3x the median, at
##      least 25 ms), with what ran in it: the Prof sections, physics ticks,
##      match events, new nodes, remesh queue.
## RECORD=1: let the in-game frame recorder (F4) measure instead, and print its log's path.
## Env: MODE=race|scrap|menagerie|capture_the_cheese, SECS=90, SIZE=4 (per team),
##      LEVEL=low|medium|lite|high, MAP=<arena id>, SEED=4242, MAX_FPS=144.
## Run headless for CPU spikes, or under xvfb with --rendering-driver opengl3
## to include the renderer.

var main: Node
var s: GameSession
var events: Array[String] = []
var _last := LastInFrame.new()


class LastInFrame extends Node:
	## Runs after every other node's _process (lowest priority runs last).
	signal ran

	func _init() -> void:
		process_priority = 1_000_000

	func _process(_d: float) -> void:
		ran.emit()


func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	add_child(_last)
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = int(_env("MAX_FPS", "144"))
	Rat.interpolate = _env("NO_SMOOTH", "") == ""
	Config.set_value("graphics", _env("LEVEL", "lite"))
	for i in 5:
		await get_tree().process_frame
	var settings := {"mode": _env("MODE", "race"), "seed": int(_env("SEED", "4242")), "goal": 60, "team": 0,
		"class": "scout", "team_size": int(_env("SIZE", "4")), "mm_days": 2, "mm_day_len": 30.0, "mm_night_len": 60.0}
	if _env("MAP", "") != "":
		settings["arena"] = _env("MAP", "")
	main.start_match(settings)
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	var m: Match = s.m
	s.ctl.set_physics_process(false)   # (a bot drives the player's rat; the camera follows it as in play)
	s.ctl.first_person = false
	m.make_bot(s.player)
	var secs := float(_env("SECS", "90"))
	if _env("RECORD", "") != "":   # RECORD=1: let the in-game frame recorder (F4) do it, and print where its log went
		s.hud.recorder.start()
		var t_rec := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_rec < secs * 1000.0 and not m.over:
			await get_tree().process_frame
		print("HUNT frame log: ", s.hud.recorder.stop())
		get_tree().quit()
		return
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: events.append(kind))
	Prof.on = true
	var frames: Array[float] = []
	var steps: Array[float] = []        # camera travel per frame / frame time (speed seen on screen)
	var still := 0
	var moving := 0
	var spikes: Array[String] = []
	var totals := {}
	var peaks := {}
	var last := Time.get_ticks_usec()
	var sprite := s.player.get_node("Sprite") as Node3D
	var cam_last := sprite.global_position
	var phys_last := Engine.get_physics_frames()
	var nodes_last := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var t0 := last
	var warm := 60
	while (Time.get_ticks_usec() - t0) / 1e6 < secs and not m.over:
		Prof.frame.clear()
		events.clear()
		await _last.ran   # (after every other _process: what is about to be drawn)
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if not is_instance_valid(sprite):
			sprite = s.player.get_node("Sprite") as Node3D
		var cam := sprite.global_position   # (the rat as drawn: the camera rides on it)
		var travel := Vector2(cam.x - cam_last.x, cam.z - cam_last.z).length()
		cam_last = cam
		var ticks := Engine.get_physics_frames() - phys_last
		phys_last = Engine.get_physics_frames()
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var dn := nodes - nodes_last
		nodes_last = nodes
		if warm > 0:
			warm -= 1
			continue
		frames.append(ms)
		if _env("DEBUG", "") != "" and frames.size() % 50 < 12 and frames.size() < 2000:
			print("DBG f=%d ms=%.1f ticks=%d frac=%.2f travel=%.3f vel=%.2f prev=%s pos=%s draw=%s" % [frames.size(), ms, ticks,
				Engine.get_physics_interpolation_fraction(), travel, Vector2(s.player.vel.x, s.player.vel.z).length(),
				str(s.player.prev_pos.snappedf(0.01)), str(s.player.position.snappedf(0.01)), str(s.player.draw_pos().snappedf(0.01))])
		for k: String in Prof.frame:
			totals[k] = int(totals.get(k, 0)) + int(Prof.frame[k])
			peaks[k] = maxi(int(peaks.get(k, 0)), int(Prof.frame[k]))
		var speed := Vector2(s.player.vel.x, s.player.vel.z).length()
		if speed > 2.0 and travel < 3.0 and ticks <= 2:
			moving += 1
			if travel < 0.001:
				still += 1
			steps.append(travel / maxf(ms / 1000.0, 0.0001) / speed)   # (1.0 = drawn exactly at its true speed)
		if frames.size() > 120:
			var sorted := frames.slice(frames.size() - 120)
			sorted.sort()
			var limit := maxf(float(_env("SPIKE_MS", "0")), maxf(25.0, sorted[60] * 3.0))
			if ms > limit:
				var parts: Array = []
				for k: String in Prof.frame:
					if int(Prof.frame[k]) > 1000:
						parts.append([int(Prof.frame[k]), k])
				parts.sort()
				parts.reverse()
				var txt := ""
				for p: Array in parts.slice(0, 5):
					txt += " %s %.1f" % [p[1], p[0] / 1000.0]
				var ev := {}
				for e in events:
					ev[e] = int(ev.get(e, 0)) + 1
				spikes.append("SPIKE t=%5.1fs %6.1f ms ticks=%d process %.1f physics %.1f nodes%+d queue=%d |%s | events %s" % [
					(now - t0) / 1e6, ms, ticks, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
					Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, dn,
					m.world._place_queue.size() + m.world._dirty.size(), txt, str(ev)])
	Prof.on = false
	frames.sort()
	var n := frames.size()
	print("HUNT mode=%s level=%s smooth=%s max_fps=%d frames=%d" % [_env("MODE", "race"), _env("LEVEL", "lite"), Rat.interpolate, Engine.max_fps, n])
	if n > 0:
		print("HUNT frame ms: median %.1f  p95 %.1f  p99 %.1f  max %.1f" % [frames[n / 2], frames[int(n * 0.95)], frames[int(n * 0.99)], frames[n - 1]])
	if moving > 0:
		steps.sort()
		var even := 0
		for v in steps:
			if absf(v - 1.0) < 0.25:
				even += 1
		print("HUNT judder: %d running frames, %.0f%% drawn standing still, %.0f%% within 25%% of the rat's true speed (on-screen/true speed p10 %.2f  median %.2f  p90 %.2f)" % [
			moving, 100.0 * still / moving, 100.0 * even / moving, steps[int(steps.size() * 0.1)], steps[steps.size() / 2], steps[int(steps.size() * 0.9)]])
	var keys := totals.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(totals[a]) > int(totals[b]))
	for k: String in keys:
		print("HUNT section %-18s avg %6.3f ms/frame  worst %6.1f ms" % [k, int(totals[k]) / 1000.0 / maxf(n, 1), int(peaks[k]) / 1000.0])
	print("HUNT spikes: %d" % spikes.size())
	for line in spikes.slice(0, 40):
		print(line)
	get_tree().quit()
