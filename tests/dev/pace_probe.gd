extends Node
## How a match paces itself: bots play whole matches with no pictures, and one
## JSON line a match says when things happened. The times on docs/ONE_PAGE.html
## come from here (tools/pace_table.py adds the lines up).
##
##   SEEDS=1,2,3 godot --headless --path . res://tests/dev/pace_probe.tscn
##
## Env: SEEDS=1,2 (generated maps), ARENAS=garden,kitchen (instead: one match on each, SEED=n),
## MODE=race, GOAL=8, SIZE=2 (rats a team), REST=3 (the bots' rest: 7 relaxed, 3 normal, 0 sharp),
## MAX=1200 (game seconds), SETTINGS={"rulez": {...}} (JSON, over the rest).

const DT := 1.0 / 60.0

var _m: Match
var _label := ""
var _src := {}        # how each point came in: dug, stolen back from a vault, express, moon
var _log: Array = []  # [time, blue, red]
var _middles := {}    # every middle Moon Cheese there was
var _n := {}          # fx kind -> how many
var _first := {}      # fx kind -> when first


func _ready() -> void:
	_run.call_deferred()


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


func _run() -> void:
	var base := {"mode": _env("MODE", "race"), "goal": int(_env("GOAL", "8")), "bot_rest": float(_env("REST", "3")),
		"team_size": int(_env("SIZE", "2")), "seed": int(_env("SEED", "4242"))}
	var more: Variant = JSON.parse_string(_env("SETTINGS", "{}"))
	if more is Dictionary:
		base.merge(more, true)
	if _env("ARENAS", "") != "":
		for id: String in _env("ARENAS", "").split(",", false):
			var s := base.duplicate(true)
			s["arena"] = id
			_play(id, s)
			await get_tree().process_frame
	else:
		for n: String in _env("SEEDS", "1").split(",", false):
			var s := base.duplicate(true)
			s["seed"] = int(n)
			_play("seed %s" % n, s)
			await get_tree().process_frame
	get_tree().quit()


func _on_fx(kind: String, _pos: Vector3, _data: Variant) -> void:
	_n[kind] = int(_n.get(kind, 0)) + 1
	if not _first.has(kind):
		_first[kind] = snappedf(_m.time, 0.1)
	if kind in ["deposit", "express_bank", "moon_bank"]:
		_src[kind] = int(_src.get(kind, 0)) + 1
	if kind == "moon_bank" and _data is Dictionary and bool((_data as Dictionary).get("big", false)):
		_src["middle_bank"] = int(_src.get("middle_bank", 0)) + 1
	if kind.begins_with("moon_"):
		for p in _m.pickups:
			if p.kind == MoonCheese.BIG:
				_middles[p.uid] = true   # (one that fell off the map drops again: still the same one)


func _on_score() -> void:
	_log.append([snappedf(_m.time, 0.1), _m.scores[0], _m.scores[1]])


func _each_tick() -> void:
	pass   # (meet_probe looks closer)


func _story() -> void:
	pass


func _play(label: String, settings: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	_label = label
	_src = {}
	_middles = {}
	_log = []
	_n = {}
	_first = {}
	_m = Match.new()
	_m.auto_step = false
	add_child(_m)
	_m.setup(settings, false)
	_m.fx.connect(_on_fx)
	_m.score_changed.connect(_on_score)
	var size := int(settings["team_size"])
	for team: int in 2:
		for i: int in size:
			_m.spawn_rat(team, ClassDefs.ORDER[(i + team) % 4], true)
	var most := float(_env("MAX", "1200"))
	var wealth: Array = []   # every minute: scrap in all paws and pools, gizmos standing
	var next := 60.0
	while _m.time < most and not _m.over:
		_m.step(DT)
		_each_tick()
		if _m.time >= next:
			next += 60.0
			var scrap := int(_m.team_bank[0]["scrap"]) + int(_m.team_bank[1]["scrap"])
			for r: Rat in _m.rats:
				scrap += r.scrap
			wealth.append([scrap, _m.placed_team.size()])
	var out := {"map": label, "over": _m.over, "t": snappedf(_m.time, 0.1), "score": _m.scores.duplicate(), "log": _log,
		"middles": _middles.size(), "src": _src, "n": _n, "first": _first, "wealth": wealth, "goal": _m.goal, "real": (Time.get_ticks_msec() - t0) / 1000.0}
	var tallies := {}
	for r: Rat in _m.rats:
		for k: String in r.stats:
			tallies[k] = int(tallies.get(k, 0)) + int(r.stats[k])
	out["tally"] = tallies
	print("PACE %s" % JSON.stringify(out))
	_story()
	remove_child(_m)
	_m.free()
