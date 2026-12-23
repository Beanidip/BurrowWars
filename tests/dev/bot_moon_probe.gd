extends Node
## Can bots send the Moon Cheese home? Prints, for each map, the route MoonPath
## finds from every drop spot a team would go for, and what the search cost.
##   godot --headless --path . res://tests/dev/bot_moon_probe.tscn
## Env: BW_MAPS=seed:4242,arena:office_desk (default: a few seeds and every
## arena), BW_KINDS=aspring,conveyor,catapult
## BW_PLAY=300 plays that many seconds of a bots-only race on each map instead
## (BW_BOTS=3 a team) and counts what became of every Moon Cheese; BW_LOG=1 also
## prints each gizmo a bot builds; BW_NO_MOON=1 plays without Moon Cheese (to compare),
## BW_WHERE=1 prints where the bots on the job are, every 3 s; BW_SEED=n plays an arena's match another way.

func _ready() -> void:
	var maps := OS.get_environment("BW_MAPS").split(",", false)
	if maps.is_empty():
		maps = PackedStringArray(["seed:4242", "seed:1337", "seed:7", "seed:99", "seed:2024"])
		for id: String in Arenas.ids():
			maps.append("arena:" + id)
	var ks := OS.get_environment("BW_KINDS").split(",", false)
	if ks.is_empty():
		ks = PackedStringArray(["aspring", "conveyor", "catapult"])
	var kinds: Array[String] = []
	kinds.assign(Array(ks))
	var found := 0
	var tried := 0
	for map: String in maps:
		var parts := map.split(":")
		var s := {"mode": "race", "goal": 99, "moon_cheese": OS.get_environment("BW_NO_MOON") == "", "seed": 4242 + int(OS.get_environment("BW_SEED"))}
		if parts[0] == "seed":
			s["seed"] = int(parts[1])
		else:
			s["arena"] = parts[1]
		var m := Match.new()
		m.auto_step = false
		add_child(m)
		m.setup(s, false)
		if OS.get_environment("BW_PLAY") != "":
			_play(m, map, float(OS.get_environment("BW_PLAY")))
			remove_child(m)
			m.free()
			await get_tree().process_frame
			continue
		var line := "%-28s" % map
		for job: Array in [[0, 0], [0, 1], [1, 0], [1, 2]]:
			var plan := MoonPath.new(m, int(job[0]))
			var at := m.moon.spots[int(job[1])]
			var t0 := Time.get_ticks_usec()
			var worst := 0
			var n := 0
			plan.begin(Vector3i(at.floor()), kinds)
			while plan.searching:
				var t1 := Time.get_ticks_usec()
				n += plan.advance(Config.BOT_MOON_SLICE)
				worst = maxi(worst, Time.get_ticks_usec() - t1)
			tried += 1
			found += 1 if plan.complete else 0
			var kit := {}
			for h: MoonPath.Hop in plan.route():
				kit[h.gadget] = int(kit.get(h.gadget, 0)) + 1
			line += " | t%d s%d %s %s %d throws %.0f ms (worst %.1f)" % [job[0], job[1], "HOME" if plan.complete else "no", str(kit), n, (Time.get_ticks_usec() - t0) / 1000.0, worst / 1000.0]
		print(line)
		remove_child(m)
		m.free()
		await get_tree().process_frame
	if tried > 0:
		print("---- %d of %d routes get home ----" % [found, tried])
	get_tree().quit()


func _play(m: Match, map: String, secs: float) -> void:
	var bots := int(OS.get_environment("BW_BOTS")) if OS.get_environment("BW_BOTS") != "" else 3
	for team in 2:
		for i in bots:
			m.spawn_rat(team, ["scout", "digger", "builder"][i % 3], true)
	var say := OS.get_environment("BW_LOG") != ""
	var n := {"fell": 0, "crumbled": 0, "banked": [0, 0], "built": [0, 0], "respawns": 0}
	m.fx.connect(_note.bind(m, n, say))
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var steps := 0
	while m.time < secs and not m.over:
		var t1 := Time.get_ticks_usec()
		m.step(1.0 / 60.0)
		if say and steps % 90 == 0:
			for b: BotBrain in m.bots:
				if b.mode == "moon" and b.moon.uid >= 0 and b.moon._cheese() != null and b.moon._cheese().pos.distance_to(b.rat.position) < 9.0:
					print("%6.1f    bot %d at %s: %s" % [m.time, b.rat.id, str(b.rat.position.snapped(Vector3.ONE * 0.1)), b.moon.state()])
		if OS.get_environment("BW_WHERE") != "" and steps % 180 == 0:
			for b: BotBrain in m.bots:
				if b.moon.on_job():
					print("%6.1f  @%d %s %s -> %s%s%s cheese %d %s" % [m.time, b.rat.id, b.mode, str(b.rat.position.floor()), str(b.target.floor()), " by route" if b._going_up else "", " waiting" if b.moon.waiting else "", b.moon.uid, b.moon.state()])
		worst = maxi(worst, Time.get_ticks_usec() - t1)
		steps += 1
	print("%-24s %3.0f s  score %d-%d  moon: %s  | %.2f ms a step, worst %.1f" % [map, m.time, m.scores[0], m.scores[1], str(n), (Time.get_ticks_msec() - t0) / float(steps), worst / 1000.0])


func _note(kind: String, pos: Vector3, info: Variant, m: Match, n: Dictionary, say: bool) -> void:
	var line := ""
	if kind == "moon_fall":
		n["fell"] += 1
		line = "falls at %s" % str(pos.floor())
	elif kind == "moon_fade":
		n["crumbled"] += 1
		line = "CRUMBLED at %s:" % str(pos.floor())
		for b: BotBrain in m.bots:
			if b.moon.on_job():
				line += " [bot %d t%d %s, %d off, cheese %d, scrap %d, kit %s%s]" % [b.rat.id, b.rat.team, b.mode, roundi(b.rat.position.distance_to(pos)),
					b.rat.carried, b.rat.scrap, ",".join(b.moon.kit()), ", salvaging" if b.moon.salvage != BotMoon.NONE else ""]
	elif kind == "moon_bank":
		n["banked"][int(info["team"])] += 1
		line = "BANKED by team %d (%s)" % [int(info["team"]), "big" if info["big"] else "side"]
	elif kind == "respawn":
		n["respawns"] += 1
	elif kind == "place" and GizmoArcs.is_mover(int(info)):
		for b: BotBrain in m.bots:
			if b.mode == "moon" and b.rat.eye().distance_to(pos) < 6.5:
				n["built"][b.rat.team] += 1
				line = "bot %d (team %d) builds %s at %s" % [b.rat.id, b.rat.team, Blocks.block_name(int(info)), str(pos)]
				break
	if say and line != "":
		print("%6.1f  %s" % [m.time, line])
