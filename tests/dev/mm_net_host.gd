extends Node
## Mechanical Menagerie over the network, hosting half (pair: mm_net_client).
## The host plays a Menagerie with a short day; a client joins, and both
## check the machines, the clock and the tools travel.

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
		await get_tree().create_timer(0.1, true, true).timeout
		t += 0.1
	return bool(cond.call())


func _run() -> void:
	Net.player_name = "Hosty"
	main.start_match({"mode": "menagerie", "seed": 777, "team": 0, "class": "builder", "team_size": 3,
		"net": "host", "port": 24610, "mm_day_len": 4.0, "mm_night_len": 90.0, "mm_days": 3})
	await wait_for(func() -> bool: return main.session != null and is_instance_valid(main.session) and main.session.loaded, 60.0)
	var s: GameSession = main.session
	check(s != null and s.m.menagerie.on, "hosting a Mechanical Menagerie")
	var joined := await wait_for(func() -> bool: return (s.net as NetServer).player_count() > 0, 40.0)
	check(joined, "a player joined the colony")
	for r in s.m.rats:
		if r.net_peer != 0:
			check(r.team == 0, "the player is on the colony team")
	# (nest guards are out by day, so wait for the night itself, and for the player to have loaded)
	await wait_for(func() -> bool: return s.m.menagerie.night, 40.0)
	await get_tree().create_timer(5.0, true, true).timeout
	await wait_for(func() -> bool: return s.m.menagerie.autos.size() >= 3, 40.0)
	check(s.m.menagerie.autos.size() >= 3, "night fell and machines are out (%d)" % s.m.menagerie.autos.size())
	# the news travels: a low vault and a wrecked sentry
	var mm := s.m.menagerie
	var cell := Vector3i(s.player.position.floor()) + Vector3i(3, 0, 0)
	s.m.world.set_block(cell, Blocks.SENTRY_GLUE)
	mm.sentries[cell].hp = 1.0
	s.m.scores[0] = MenagerieNews.LOW
	mm._hit_sentry(mm.autos[0], mm.sentries[cell])
	print("still to come, host: ", mm.news.coming())
	await get_tree().create_timer(50.0, true, true).timeout   # (the client checks and pumps meanwhile)
	print("---- mm net host: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
