extends Node
## Follow a cheese-carrying bot from the enemy's door home on an arena
## (ARENA=id, SECS=150): prints where it is every few seconds.

func _ready() -> void:
	var id := OS.get_environment("ARENA") if OS.get_environment("ARENA") != "" else "sewer"
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup({"mode": "race", "seed": 4242, "goal": 3, "arena": id}, false)
	var bot := m.spawn_rat(0, "scout", true)
	bot.position = MapGenerator.approach_point(1) + Vector3(-2, 0, -2)
	bot.carried = 1
	var t := 0.0
	var next := 0.0
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 150.0
	while t < secs and m.scores[0] == 0:
		if t >= next:
			next += float(OS.get_environment("EVERY")) if OS.get_environment("EVERY") != "" else 3.0
			var brain: BotBrain = m.bots[-1]
			var fc := bot.feet_cell()
			print("%5.1f  %s  %s route=%s target=%s field=%d  floor=%s ladder=%s water=%s" % [t, str(bot.position.snappedf(0.1)), brain.mode, brain.on_route, str(brain.target.snappedf(0.1)), brain._route_field(fc), bot.on_floor, bot.on_ladder, bot.in_water])
		m.step(1.0 / 30.0)
		t += 1.0 / 30.0
	print("scored=%d at %.0f s" % [m.scores[0], t])
	get_tree().quit()
