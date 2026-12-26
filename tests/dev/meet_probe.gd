extends "res://tests/dev/pace_probe.gd"
## What bots do in those matches: a MEET line after each PACE line. Do the teams
## meet, what became of each raid, and of each Moon Cheese by its drop spot.
## Same env as pace_probe. TRACE=1 also prints where every bot is, every 5 s.

const NEAR := 8.0    # two enemies this close have met

var _modes := {}     # bot -> mode -> seconds
var _raids: Array = []
var _raid := {}      # rat id -> its raid so far
var _meets := 0
var _met := {}       # pair -> in sight of each other just now
var _fights: Array = []   # bonks one after the other
var _moons := {}     # uid -> its story
var _closest := INF


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	super(kind, pos, data)
	if kind == "bonk":
		if not _fights.is_empty() and _m.time - float(_fights[-1]["t1"]) < 6.0:
			_fights[-1]["n"] += 1
		else:
			var modes := _m.bots.map(func(b: BotBrain) -> String: return b.mode + ("*" if b.moon.waiting else ""))
			_fights.append({"t": snappedf(_m.time, 0.1), "n": 1, "mid": snappedf(pos.distance_to(_m.moon.middle()), 1.0), "modes": modes})
		_fights[-1]["t1"] = snappedf(_m.time, 0.1)
	if kind == "moon_bank":
		for uid: int in _moons:
			var s: Dictionary = _moons[uid]
			if not s.has("end") and _pos_of(uid) == Vector3.INF and _m.time - float(s["last"]) < 0.2:
				s["end"] = "bank"
				s["t1"] = snappedf(_m.time, 0.1)


func _pos_of(uid: int) -> Vector3:
	for p in _m.pickups:
		if p.uid == uid:
			return p.pos
	return Vector3.INF


func _look() -> void:
	for b in _m.bots:
		var r := b.rat
		var by: Dictionary = _modes.get_or_add(r.id, {})
		var key := b.mode
		if b.mode == "moon":
			key = "moon_wait" if b.moon.waiting else ("moon_dig" if b.moon.salvage != BotMoon.NONE else "moon")
		by[key] = float(by.get(key, 0.0)) + 0.1
		var enemy := 1 - r.team
		if b.mode == "raid" and r.carried < r.capacity():
			if not _raid.has(r.id):
				_raid[r.id] = {"id": r.id, "t": snappedf(_m.time, 0.1), "score": _m.scores.duplicate(), "from": snappedf(r.position.distance_to(MapGenerator.base_center(enemy)), 1.0), "in": 0.0, "stolen": int(r.stats.get("stolen", 0)), "best": 999.0}
			var it: Dictionary = _raid[r.id]
			it["best"] = minf(float(it["best"]), snappedf(r.position.distance_to(MapGenerator.base_center(enemy)), 0.1))
			if _m.in_base(r, enemy):
				it["in"] = float(it["in"]) + 0.1
				it["locked"] = float(it.get("locked", 0.0)) + (0.1 if _m.vault_contested(enemy) else 0.0)
		elif _raid.has(r.id):
			var it: Dictionary = _raid[r.id]
			_raid.erase(r.id)
			it["for"] = snappedf(_m.time - float(it["t"]), 0.1)
			it["then"] = b.mode
			it["got"] = int(r.stats.get("stolen", 0)) - int(it["stolen"])
			_raids.append(it)
	for a in _m.rats:
		for o in _m.rats:
			if a.team == 0 and o.team == 1:
				var d := a.position.distance_to(o.position)
				_closest = minf(_closest, d)
				var k := "%d-%d" % [a.id, o.id]
				if d < NEAR and not _met.has(k):
					_met[k] = true
					_meets += 1
				elif d > NEAR * 2.0:
					_met.erase(k)
	for p in _m.pickups:
		if not MoonCheese.is_moon(p.kind):
			continue
		var s: Dictionary = _moons.get_or_add(p.uid, {"spot": p.moon_spot, "t": snappedf(_m.time, 0.1), "touched": false, "near": 999.0})
		s["touched"] = bool(s["touched"]) or p.express
		s["team"] = p.express_team
		s["last"] = snappedf(_m.time, 0.1)
		for b in _m.bots:
			if b.rat.team == p.moon_spot - 1 or p.moon_spot == 0:
				s["near"] = minf(float(s["near"]), snappedf(b.rat.position.distance_to(p.pos), 0.1))


func _play(label: String, settings: Dictionary) -> void:
	_modes = {}
	_raids = []
	_raid = {}
	_meets = 0
	_met = {}
	_fights = []
	_moons = {}
	_closest = INF
	super(label, settings)


func _each_tick() -> void:
	if int(_m.time * 60.0 + 0.5) % 6 == 0:
		_look()
	if _env("TRACE", "") != "" and int(_m.time * 60.0 + 0.5) % 300 == 0:
		var row := "%5.1f %d:%d" % [_m.time, _m.scores[0], _m.scores[1]]
		for b in _m.bots:
			var r := b.rat
			row += "  %d%s %s c%d s%d (%d,%d,%d)>(%d,%d,%d)" % [r.id, "BR"[r.team], b.mode + ("*" if b.moon.waiting else ""), r.carried, r.scrap,
				int(r.position.x), int(r.position.y), int(r.position.z), int(b.target.x), int(b.target.y), int(b.target.z)]
			if b.mode == "moon" and _env("TRACE", "") == "2":
				row += " [%s %s]" % [b.moon.state(), r.gadgets]
		print("TRACE ", row)


func _story() -> void:
	for uid: int in _moons:
		var s: Dictionary = _moons[uid]
		if not s.has("end"):
			s["end"] = "crumbled" if not s["touched"] else "lost"
	print("MEET ", JSON.stringify({"map": _label, "closest": snappedf(_closest, 0.1), "meets": _meets, "modes": _modes, "raids": _raids, "fights": _fights, "moons": _moons.values()}))
