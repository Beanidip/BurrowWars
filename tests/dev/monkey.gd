extends Node
## A monkey at the keyboard: the real game, headless, with random actions held
## and tapped, dialogs opened, and any button in sight pressed. Looking for
## script errors, not for good play.
##   godot --headless --path . res://tests/dev/monkey.tscn
## Env: SEED=1, ROUNDS=4, SECS=25 (a match), MODE=<one mode only>, BIG=1 (Papercraft),
## URL=127.0.0.1 PORT=24700 (join that server for every round instead).

const MODES := ["race", "scrap", "capture_the_cheese", "menagerie", "free"]
const NOT := ["Quit", "Open frame logs", "Join", "Refresh", "Host", "Start the server", "Invite", "Record"]   # (leaves the game or this machine)

var rng := RandomNumberGenerator.new()
var main: Node
var held: Array[String] = []
var actions: Array[StringName] = []


func _ready() -> void:
	MatchRecorder.save_files = false
	PlayerController.loadouts_on = false
	Career.reset_for_tests("user://monkey_career.cfg")
	Config.set_value("graphics", "high" if OS.get_environment("BIG") != "" else "lite")
	for a: StringName in InputMap.get_actions():
		if not String(a).begins_with("ui_") or a in [&"ui_accept", &"ui_cancel", &"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_focus_next"]:
			actions.append(a)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _num(key: String, d: int) -> int:
	return int(OS.get_environment(key)) if OS.get_environment(key) != "" else d


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	await frames(10)
	for i in _num("ROUNDS", 4):
		var sd := _num("SEED", 1) + i
		rng.seed = sd
		seed(sd)
		await _menus(60)
		await _match(sd)
	print("---- monkey: done ----")
	get_tree().quit()


func _tap(root: Node) -> void:
	## Press one enabled button in sight (or nudge a slider or a drop-down).
	var found := root.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool:
		return b.is_visible_in_tree() and not b.disabled and not (b is Button and NOT.any(func(t: String) -> bool: return (b as Button).text.begins_with(t))))
	if found.is_empty():
		return
	var b: BaseButton = found[rng.randi() % found.size()]
	if b is OptionButton and (b as OptionButton).item_count > 0:
		var o := b as OptionButton
		o.select(rng.randi() % o.item_count)
		o.item_selected.emit(o.selected)
	elif b.toggle_mode:
		b.button_pressed = not b.button_pressed
	else:
		b.pressed.emit()


func _menus(n: int) -> void:
	if main.menu == null or not is_instance_valid(main.menu):
		main.show_menu()
		await frames(3)
	for i in n:
		if main.menu == null or not is_instance_valid(main.menu) or (main.session != null and is_instance_valid(main.session)):
			break   # (it started something)
		_tap(main.menu)
		if main.menu != null and is_instance_valid(main.menu):
			for s: Slider in main.menu.find_children("*", "Slider", true, false):
				if rng.randf() < 0.05:
					s.value = rng.randf_range(s.min_value, s.max_value)
			for l: LineEdit in main.menu.find_children("*", "LineEdit", true, false):
				if rng.randf() < 0.05 and l.is_visible_in_tree():
					l.text = ["", "-5", "99999999999", "abc", "Ünï"][rng.randi() % 5]
					l.text_changed.emit(l.text)
		await frames(1)


func _match(sd: int) -> void:
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else String(MODES[rng.randi() % MODES.size()])
	var s := {"mode": mode, "seed": rng.randi_range(1, 9999), "goal": 5, "team": rng.randi() % 2 if mode != "menagerie" and mode != "free" else 0,
		"class": ClassDefs.ORDER[rng.randi() % ClassDefs.ORDER.size()], "team_size": 2}
	print("monkey %d: %s" % [sd, JSON.stringify(s)])
	if OS.get_environment("URL") != "":
		Net.join(OS.get_environment("URL"), _num("PORT", 24700), {"name": "Monkey %d" % sd, "team": sd % 2, "class": s["class"]})
	else:
		main.start_match(s)
	for i in 3600:
		if main.session != null and is_instance_valid(main.session) and main.session.loaded:
			break
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var n := 0
	while (Time.get_ticks_msec() - t0) / 1000.0 < _num("SECS", 25):
		var g: GameSession = main.session if main.session != null and is_instance_valid(main.session) else null
		if g == null or g.m == null:
			break   # (quit to the menu)
		n += 1
		if n % 400 == 0 and g.player != null and OS.get_environment("URL") == "":   # (online that would be cheating)
			for k: String in ClassDefs.GADGETS:
				g.player.gadgets[k] = 9
			g.player.scrap = 200
			g.player.gear = ["", "jetpack", "glider", "gloves", "bubbles", "knight", "shroombag"][rng.randi() % 7]
		if rng.randf() < 0.3:
			_key(g)
		if rng.randf() < 0.05 and g.hud != null and is_instance_valid(g.hud):
			_tap(g.hud)
		if rng.randf() < 0.05 and g.ctl != null:
			g.ctl.yaw = rng.randf() * TAU
			g.ctl.pitch = rng.randf_range(-1.4, 1.2)
		await get_tree().process_frame
	for a in held:
		_send(a, false)
	held.clear()
	print("ok    monkey %d: %d frames" % [sd, n])
	get_tree().paused = false
	main.show_menu()
	await frames(5)


func _key(_g: GameSession) -> void:
	if not held.is_empty() and rng.randf() < 0.6:
		_send(held.pop_at(rng.randi() % held.size()), false)
		return
	var a := String(actions[rng.randi() % actions.size()])
	if not held.has(a):
		held.append(a)
		_send(a, true)


func _send(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)
