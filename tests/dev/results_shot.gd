extends Node
## The Results screen after a made-up match: $OUT/results.png (xvfb + --rendering-driver opengl3).
## MODE=race|scrap|capture_the_cheese, SIZE=2 (rats a team), WON=0|1, STORY=t,blue,red,t,blue,red,...

func _ready() -> void:
	PlayerController.loadouts_on = false
	var env := func(key: String, fallback: String) -> String:
		return OS.get_environment(key) if OS.get_environment(key) != "" else fallback
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var mode: String = env.call("MODE", "race")
	main.start_match({"mode": mode, "seed": 4242, "goal": 300 if mode == "scrap" else (3 if mode == CaptureSystem.MODE else 8), "team": 0, "class": "builder",
		"team_size": int(env.call("SIZE", "2"))})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	var m: Match = main.session.m
	m.bots_paused = true
	var raw: String = env.call("STORY", "10,1,0,11,1,1,62,1,2,95,1,3,140,2,3,171,2,5,200,2,4,214,3,4,250,4,4,262,5,4,300,6,4,322,6,5,349,8,5")
	var s := raw.split(",")
	for i in range(0, s.size() - 2, 3):
		m.time = float(s[i])
		m.scores[0] = int(s[i + 1])
		m.scores[1] = int(s[i + 2])
		m.score_changed.emit()
	for r in m.rats:
		r.stats["banked"] = 1 + r.id
		r.stats["bonks"] = 5 - r.id
	if OS.get_environment("BEST") != "":
		m.best_delivery = {"team": 0, "scrap": 18, "gizmos": 4, "dist": 48, "who": "Gouda Gus", "kind": "cheese",
			"path": PackedVector2Array([Vector2(90, 90), Vector2(60, 70), Vector2(40, 40), Vector2(12, 12)])}
	m.over = true
	m.winner = int(env.call("WON", "0"))
	m.won.emit(m.winner)
	for i in 240:
		await get_tree().process_frame
		if main.session.hud.results != null and i > 60:
			for c: Node in main.session.hud.results.get_children():
				if c is HighlightReel:
					c.visible = false
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT").path_join("results.png"))
	get_tree().quit()
