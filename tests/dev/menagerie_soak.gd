extends Node
## Mechanical Menagerie soak: a whole game of bots, headless, full-length
## days and nights, printing the state each dawn and dusk and the cost of a tick.
##   godot --headless --path . res://tests/dev/menagerie_soak.tscn   (DAYS=n DIFF=normal SIZE=4)

func _ready() -> void:
	var days := int(OS.get_environment("DAYS")) if OS.get_environment("DAYS") != "" else 3
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup({"mode": OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "menagerie", "seed": 777, "mm_days": days,
		"mm_difficulty": OS.get_environment("DIFF") if OS.get_environment("DIFF") != "" else "normal"}, false)
	var size := int(OS.get_environment("SIZE")) if OS.get_environment("SIZE") != "" else 4
	for i in size:
		m.spawn_rat(0, ClassDefs.ORDER[i % 4], true)
	var mm := m.menagerie
	var dt := 1.0 / 60.0
	var worst := 0
	var total := 0
	var steps := 0
	var was_night := mm.night
	var peak := 0
	var t0 := Time.get_ticks_msec()
	var limit := int(OS.get_environment("STEPS")) if OS.get_environment("STEPS") != "" else 60 * 60 * 40
	while not m.over and steps < limit:
		var a := Time.get_ticks_usec()
		var p0: Array = mm.perf.duplicate()
		m.step(dt)
		var us := Time.get_ticks_usec() - a
		if us > 8000:
			# a slow tick: where did it go?
			print("SLOW tick %.1f ms at t=%.0f: menagerie %.1f (flow %.1f, minds %.1f, bodies %.1f)  machines %d" % [us / 1000.0, m.time,
				(mm.perf[0] - p0[0]) / 1000.0, (mm.perf[1] - p0[1]) / 1000.0, (mm.perf[2] - p0[2]) / 1000.0, (mm.perf[3] - p0[3]) / 1000.0, mm.autos.size()])
		total += us
		worst = maxi(worst, us)
		steps += 1
		peak = maxi(peak, mm.autos.size())
		if mm.night != was_night:
			was_night = mm.night
			print("t=%4ds  %s %d  vault %d  machines %d (peak %d)  scrapped %d  nests %d  avg tick %.2f ms  worst %.1f ms" % [
				int(m.time), "NIGHT" if mm.night else "DAY", mm.day, m.scores[0], mm.autos.size(), peak, mm.killed, mm.nests.size(),
				total / 1000.0 / steps, worst / 1000.0])
			peak = 0
	print("menagerie step %.2f ms/tick, flow field %.2f ms/tick" % [mm.perf[0] / 1000.0 / steps, mm.perf[1] / 1000.0 / steps])
	print("END after %ds sim (%.0fs real): over=%s winner=%d vault=%d nights=%d scrapped=%d  avg tick %.2f ms worst %.1f ms" % [
		int(m.time), (Time.get_ticks_msec() - t0) / 1000.0, m.over, m.winner, m.scores[0], mm.nights_done, mm.killed, total / 1000.0 / steps, worst / 1000.0])
	get_tree().quit()
