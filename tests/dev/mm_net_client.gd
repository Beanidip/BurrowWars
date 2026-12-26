extends Node
## Mechanical Menagerie over the network, joining half (pair: mm_net_host).

var main: Node
var _fails := 0


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func wait_for(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await get_tree().create_timer(0.05, true, true).timeout
		t += 0.05
	return bool(cond.call())


func _run() -> void:
	var s: GameSession = null
	for attempt in 30:
		Net.join("127.0.0.1", 24610, {"name": "Tester", "team": 1, "class": "digger"})
		await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session.player != null, 6.0)
		if main.session != null and is_instance_valid(main.session) and main.session.player != null:
			s = main.session
			break
		await get_tree().create_timer(0.5, true, true).timeout
	check(s != null, "joined the hosted Menagerie")
	if s == null:
		get_tree().quit(1)
		return
	await wait_for(func() -> bool: return s.loaded, 30.0)
	var m := s.m
	var me := s.player
	var lines: Array[String] = []
	m.toast.connect(func(t: String, _team: int) -> void: lines.append(t))
	var heard: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: heard.append(kind))
	var marked := [false]
	var watch := func() -> void:
		if m.markers.any(func(mk: Dictionary) -> bool: return String(mk["text"]) == "Glue Sentry wrecked"):
			marked[0] = true
	get_tree().process_frame.connect(watch)
	check(m.menagerie.on and me.team == 0, "it's a Menagerie on our screen too, and we're in the colony")
	check(int(me.gadgets.get("pumpgun", 0)) == 1 and int(me.gadgets.get("wrench", 0)) == 1, "our kit has the Pump Gun and the Tinker Wrench")
	var night := await wait_for(func() -> bool: return m.menagerie.night, 20.0)
	check(night, "the host's night reaches us")
	var seen := await wait_for(func() -> bool: return m.menagerie.autos.size() >= 3, 40.0)
	check(seen, "the machines are on our screen (%d)" % m.menagerie.autos.size())
	await wait_for(func() -> bool: return marked[0] and heard.has("mm_low"), 10.0)
	get_tree().process_frame.disconnect(watch)
	check(marked[0] and lines.has("Your Glue Sentry is wrecked! Fix it with the wrench."), "a wrecked sentry is named and marked for us too")
	check(heard.has("mm_low") and lines.any(func(t: String) -> bool: return t.begins_with("VAULT LOW!")), "and the low vault is said and heard")
	check(m.menagerie.news.coming() > 0 and m.menagerie.joined_at == 0, "we can tell how many are still to come (%d)" % m.menagerie.news.coming())
	var a: Automaton = m.menagerie.autos[0] if not m.menagerie.autos.is_empty() else null
	if a != null:
		var p0 := a.position
		await get_tree().create_timer(1.5, true, true).timeout
		var still := m.menagerie.by_uid(a.uid)
		check(still != null and still.position.distance_to(p0) > 0.3, "and they move (%.1f blocks)" % (still.position.distance_to(p0) if still != null else -1.0))
		# wait for a machine to come close (they hunt rats), then pump it through the server
		m.set_equipped(me, "pumpgun")
		var tethered := false
		for i in 120:
			var near: Automaton = null
			for o in m.menagerie.autos:
				if o.center().distance_to(me.eye()) < Config.MM_PUMP_RANGE - 2.0 and m.world.line_of_sight(me.eye(), o.center()):
					near = o
			if near != null:
				m.try_use_equipped(me, {}, (near.center() - me.eye()).normalized(), false)
			await get_tree().create_timer(0.25, true, true).timeout
			if m.menagerie.tethers.has(me.id):
				tethered = true
				break
		check(tethered, "the Pump Gun's nozzle latches on through the server")
	print("---- mm net client: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
