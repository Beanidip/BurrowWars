extends Node
## A rough, rendered play-through that leans on the newest features, to
## catch script errors a real player would hit (MODE=menagerie|race|scrap,
## SECS=how long). In the Menagerie: machines spawned right in front of you,
## pumped till they burst, wrenched, bonked, lured by decoys and wind-ups,
## blown up by TNT, a night raid; everywhere: the Graphics level flipped
## through all four looks mid-fight, the Esc menu opened and closed, and the
## match played to its end (results, career, the win / lose sting).
## Watch the log for "SCRIPT ERROR" / "ERROR:".

var main: Node
var s: GameSession


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _run() -> void:
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "menagerie"
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 60.0
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": mode, "seed": 4242, "goal": 40, "team": 0, "class": "builder", "team_size": 3,
		"mm_days": 1, "mm_day_len": 25.0, "mm_night_len": 40.0})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	s = main.session
	var m: Match = s.m
	var r: Rat = s.player
	var looks := ["low", "medium", "lite", "high"]
	var was: Variant = Config.get_value("graphics")
	var t0 := Time.get_ticks_msec()
	var step := 0
	print("play_check %s: start" % mode)
	while (Time.get_ticks_msec() - t0) / 1000.0 < secs and not m.over:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(r):
			r = s.player
		step += 1
		var fwd := Vector3(-sin(s.ctl.yaw), 0, -cos(s.ctl.yaw))
		if step % 20 == 0:
			Config.set_value("graphics", looks[(step / 20) % looks.size()])   # (a live switch mid-fight)
		if step % 37 == 0 and s.hud != null:
			s.hud.open_dialog("pause")
			await get_tree().process_frame
			await get_tree().process_frame
			s.hud.close_dialog()
		if m.menagerie.on:
			var mm := m.menagerie
			r.mm_grace = 0.0
			r.stun = 0.0
			if mm.autos.size() < 10 and not mm.nests.is_empty() and step % 3 == 0:
				var kinds: Array = MenagerieSystem.ROSTER.keys().filter(func(k: String) -> bool: return not bool(MenagerieSystem.ROSTER[k].get("boss", false)))
				var a := mm.spawn(kinds[step % kinds.size()], mm.nests.keys()[0])
				if a != null:
					a.position = r.position + fwd * (4.0 + randf() * 3.0) + Vector3(randf_range(-2, 2), 0.5, 0)
					a.unstick()
			var target: Automaton = null
			var bd := 99.0
			for a in mm.autos:
				var d := a.position.distance_to(r.position)
				if d < bd:
					bd = d
					target = a
			if target != null:
				var look := (target.center() - r.eye()).normalized()
				match step % 4:
					0, 1:
						mm.use_pump(r, look)
						mm.tool_cd[r.id] = 0.0
					2:
						r.bonk_cd = 0.0
						mm.bonk_auto(r, target)
					3:
						mm.use_wrench(r, look)
						mm.tool_cd[r.id] = 0.0
			if step % 25 == 5:   # a Cheese Decoy in their way
				var c := Vector3i((r.position + fwd * 6.0).floor())
				c.y = m.world.surface_y(c.x, c.z)
				if m.world.get_cell(c) == Blocks.AIR:
					m.world.set_block(c, Blocks.DECOY_BLUE)
			if step % 25 == 15 and m.windup.walkers.size() < 3:
				m.windup.spawn(0, r.id, r.class_id, r.display_name, r.position + fwd * 3.0 + Vector3(0, 0.5, 0), fwd)
		if step % 30 == 10:   # TNT right in front
			var c := Vector3i((r.position + fwd * 5.0).floor())
			c.y = m.world.surface_y(c.x, c.z)
			if m.world.get_cell(c) == Blocks.AIR:
				m.world.set_block(c, Blocks.TNT)
				m.tnt[c] = m._tnt_entry(c, r.id)
				m.light_tnt(c, 1.0)
		s.ctl.yaw += 0.05
	if not m.over:
		# play it to the end: results screen, career totals, the sting
		if m.menagerie.on:
			m.menagerie._finish(0, "Checked.")
		else:
			m.scores[0] = m.goal
			m.over = true
			m.winner = 0
			m.won.emit(0)
	for i in 120:
		await get_tree().process_frame
	Config.set_value("graphics", was)
	print("play_check %s: done after %d steps, %d machines scrapped" % [mode, step, m.menagerie.killed if m.menagerie.on else 0])
	get_tree().quit()
