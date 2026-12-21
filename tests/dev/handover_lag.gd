extends Node
## The hand-over from the loading screen to the game, frame by frame: every
## frame from the match starting until SECS after the cover is gone, with the
## loading phase it fell in (map; warm: the picture, map meshing; held: the picture, map ready, warm-up
## still drawing; live: the diorama; settle: the diorama, match ready; flying; lifted) and,
## for each slow one, the Prof sections that ran in it. Playtest report:
## "a brief freeze when first loading into the map".
##   MAP=<arena id> (garage_workbench) MODE=race SIZE=2 (per team) GFX=high SECS=4 SLOW_MS=40
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tests/dev/handover_lag.tscn
## (headless for the CPU side only)

var main: Node


func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d


func _ready() -> void:
	PlayerController.loadouts_on = false
	Config.set_value("graphics", _env("GFX", "high"))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	Prof.on = true
	main.start_match({"mode": _env("MODE", "race"), "seed": 4242, "goal": 12, "team": 0, "class": "builder",
		"team_size": int(_env("SIZE", "2")), "arena": _env("MAP", "garage_workbench")})
	var slow_ms := float(_env("SLOW_MS", "40"))
	var secs_after := float(_env("SECS", "4"))
	var last := Time.get_ticks_usec()
	var t0 := last
	var gone_at := -1
	var per_phase := {}
	var lines: Array[String] = []
	while true:
		Prof.frame.clear()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var ph := _phase()
		var p: Array = per_phase.get(ph, [0, 0.0, 0.0])
		per_phase[ph] = [int(p[0]) + 1, maxf(float(p[1]), ms), float(p[2]) + ms]
		if ms >= slow_ms:
			lines.append("  +%5d ms  %-9s %6.1f ms  %s" % [(now - t0) / 1000, ph, ms, _top()])
		if ph == "lifted" and gone_at < 0:
			gone_at = now
		if gone_at > 0 and now - gone_at > secs_after * 1000000.0:
			break
		if now - t0 > 180000000:
			print("HANDOVER timed out")
			break
	print("HANDOVER slow frames (>= %d ms):" % roundi(slow_ms))
	for l in lines:
		print(l)
	for ph in ["map", "warm", "held", "live", "settle", "flying", "lifted"]:
		if per_phase.has(ph):
			var p: Array = per_phase[ph]
			print("HANDOVER %-7s frames %4d  worst %6.1f ms  mean %5.1f ms" % [ph, p[0], p[1], float(p[2]) / float(p[0])])
	get_tree().quit()


func _phase() -> String:
	var s = main.get("session")
	if s == null:
		return "map"
	var cover: LoadingScreen = s.loading if s.loading != null and is_instance_valid(s.loading) else null
	if cover == null:
		for c in main.get_children():
			if c is LoadingScreen:
				cover = c
	if cover == null:
		return "lifted"
	if cover.get("_closing"):
		return "flying"
	if cover.is_live():
		return "settle" if s.loaded else "live"
	return "held" if s.loaded else "warm"


func _top() -> String:
	var keys := Prof.frame.keys()
	keys.sort_custom(func(a, b): return int(Prof.frame[a]) > int(Prof.frame[b]))
	var out: Array[String] = []
	for i in mini(5, keys.size()):
		out.append("%s %.0f" % [keys[i], int(Prof.frame[keys[i]]) / 1000.0])
	return ", ".join(out)
