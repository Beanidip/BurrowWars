extends Node
## How a Mechanical Menagerie game goes: bots play whole games with no pictures, and one JSON
## line a game says what each day and night did. tools/menagerie_table.py adds the lines up.
##
##   SEEDS=1,2,3 godot --headless --path . res://tests/dev/menagerie_probe.tscn
##
## Env: SEEDS=1,2, ARENA=garden, SIZE=2 (rats), DAYS=5, DIFF=normal, REST=3 (the bots' rest),
## WRECK=1 (the first rat does nothing by day but wreck nests), SETTINGS={"mm_day_len": 60} (JSON, over the rest).

const DT := 1.0 / 60.0


class Wrecker extends BotBrain:
	## Goes from nest to nest by day. Fights like any bot by night.
	func _retarget() -> void:
		var mm := m.menagerie
		if mm.night or mm.nests.is_empty():
			super()
			return
		_far_scrap = Vector3.INF
		_guarding = false
		target_cell = Vector3i(-1, -1, -1)
		var bd := INF
		for c: Vector3i in mm.nests:
			var p := Vector3(c) + Vector3(0.5, 0.0, 0.5)
			if p.distance_to(rat.position) < bd:
				bd = p.distance_to(rat.position)
				target = p
				target_cell = c
		mode = "seek"


var _m: Match
var _now := {}           # the day or night being counted
var _log: Array = []     # one row each


func _ready() -> void:
	_run.call_deferred()


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


func _run() -> void:
	for n: String in _env("SEEDS", "1").split(",", false):
		var s := {"mode": "menagerie", "seed": int(n), "mm_days": int(_env("DAYS", "5")), "mm_difficulty": _env("DIFF", "normal"),
			"bot_rest": float(_env("REST", "3"))}
		if _env("ARENA", "") != "":
			s["arena"] = _env("ARENA", "")
		var more: Variant = JSON.parse_string(_env("SETTINGS", "{}"))
		if more is Dictionary:
			s.merge(more, true)
		_play(int(n), s)
		await get_tree().process_frame
	get_tree().quit()


func _on_fx(kind: String, _pos: Vector3, data: Variant) -> void:
	if not kind.begins_with("mm_"):
		return
	if kind == "mm_dusk" or kind == "mm_dawn":
		_end()
		_begin()
	_now[kind] = int(_now.get(kind, 0)) + 1
	if kind == "mm_stolen":
		_now["lost"] = int(_now.get("lost", 0)) + int(data)
	if kind == "mm_nest_down":
		var at: Array = _now.get("nest_at", [])
		at.append(snappedf(_m.time - float(_now["from"]), 1.0))
		_now["nest_at"] = at
	if (kind == "mm_spawn" or kind == "mm_scrapped") and String(data) in ["iron_tom", "shredder"]:
		_now[("boss_" if kind == "mm_spawn" else "boss_down_") + String(data)] = snappedf(_m.time - float(_now["from"]), 1.0)


func _begin() -> void:
	var mm := _m.menagerie
	_now = {"night": mm.night, "day": mm.day, "raid": -1, "from": _m.time, "vault": _m.scores[0], "nests": mm.nests.size(),
		"sentries": mm.sentries.size(), "killed": mm.killed}


func _end() -> void:
	var mm := _m.menagerie
	_now["secs"] = snappedf(_m.time - float(_now["from"]), 0.1)
	_now["vault_end"] = _m.scores[0]
	_now["scrapped"] = mm.killed - int(_now["killed"])
	_now["nests_end"] = mm.nests.size()
	_log.append(_now)


func _play(n: int, settings: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	_log = []
	_m = Match.new()
	_m.auto_step = false
	add_child(_m)
	_m.setup(settings, false)
	_m.fx.connect(_on_fx)
	for i: int in int(_env("SIZE", "2")):
		_m.spawn_rat(0, ClassDefs.ORDER[i % 4], true)
	if _env("WRECK", "") != "":
		_m.bots[0] = Wrecker.new(_m, _m.bots[0].rat, n)
	var mm := _m.menagerie
	_begin()
	while not _m.over and _m.time < 4000.0:
		_m.step(DT)
		_now["peak"] = maxi(int(_now.get("peak", 0)), mm.autos.size())
		if mm.night and int(_now["raid"]) < 0:
			_now["raid"] = mm.wave_left
			_now["theme"] = mm.theme
	_end()
	print("MENAGERIE %s" % JSON.stringify({"seed": n, "won": _m.winner == 0, "over": _m.over, "nights": mm.nights_done, "vault": _m.scores[0],
		"t": snappedf(_m.time, 0.1), "log": _log, "real": (Time.get_ticks_msec() - t0) / 1000.0}))
	remove_child(_m)
	_m.free()
