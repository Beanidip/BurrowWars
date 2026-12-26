class_name Career
## Lifetime totals over every finished match on this computer
## (user://career.cfg): cheese banked, scrap earned, games, wins, machines
## scrapped, bonks; and your bests (delivery, Menagerie nights). The Achievements page shows them, and hats unlock as the
## cheese and scrap add up (Hats.UNLOCK). Lobby and tutorial games don't count.

const PATH := "user://career.cfg"
const KEYS := ["games", "wins", "cheese", "scrap", "machines", "bonks", "placed"]
const NAMES := {"games": "Games finished", "wins": "Wins", "cheese": "Cheese banked", "scrap": "Scrap earned",
	"machines": "Machines scrapped", "bonks": "Bonks landed", "placed": "Blocks & gadgets placed"}
## Milestones: [name, what, total key, amount].
const ACHIEVEMENTS := [
	["First Nibble", "Bank your first cheese", "cheese", 1],
	["Cheese Hoarder", "Bank 100 cheese", "cheese", 100],
	["The Big Cheese", "Bank 1,000 cheese", "cheese", 1000],
	["Tinkerer", "Earn 100 scrap", "scrap", 100],
	["Junk Baron", "Earn 1,000 scrap", "scrap", 1000],
	["First Victory", "Win a match", "wins", 1],
	["Champion", "Win 25 matches", "wins", 25],
	["Regular", "Finish 10 matches", "games", 10],
	["Veteran", "Finish 50 matches", "games", 50],
	["Spanner in the Works", "Scrap 50 machines", "machines", 50],
	["Scrap-Heap Hero", "Scrap 500 machines", "machines", 500],
	["Bonk Master", "Land 100 bonks", "bonks", 100],
]

## Starter goals: offered over a new player's first STARTER_GAMES matches.
## [rat stat key, what to do]. Doing all of them (in any of those matches)
## earns the Starter Rat sticker on the HUD's ID card.
const STARTER := [["banked", "Bank a cheese at your base"], ["placed", "Place a block or gizmo"], ["bonks", "Bonk an enemy rat"]]
const STARTER_GAMES := 3

static var _cfg: ConfigFile
static var path := PATH          # (tests point this elsewhere)


static func _file() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(path)   # (no file yet: all zero)
	return _cfg


static func total(key: String) -> int:
	return int(_file().get_value("totals", key, 0))


static func record(rat: Rat, won: bool) -> Array[String]:
	## A match finished: add this rat's haul. Returns the hats (and Paper
	## Stocks, as "stock:<id>") it unlocked.
	var before: Array[String] = Hats.unlocked_list()
	var stocks_before: Array[String] = PaperStocks.unlocked_list()
	## Only what this player did counts: a seat taken over from a bot starts
	## from what the bot had (Rat.career_base).
	var mine := func(key: String) -> int: return maxi(0, int(rat.stats.get(key, 0)) - int(rat.career_base.get(key, 0)))
	var add := {"games": 1, "wins": 1 if won else 0, "cheese": mine.call("banked"),
		"scrap": mine.call("scrap"), "machines": mine.call("machines"), "bonks": mine.call("bonks"), "placed": mine.call("placed")}
	var f := _file()
	var offered := starter_offered()   # (before this match counts as one of the first three)
	var had_sticker := has_sticker()
	if offered:
		for g: Array in STARTER:
			if mine.call(String(g[0])) > 0:
				f.set_value("starter", String(g[0]), true)
	for k: String in add:
		f.set_value("totals", k, total(k) + int(add[k]))
	var err := Config.write_atomic(path, func(tmp: String) -> int: return f.save(tmp))
	if err != OK:
		Log.warn("could not save the career totals (error %d)" % err)
	var fresh: Array[String] = []
	for id in Hats.unlocked_list():
		if not before.has(id):
			fresh.append(id)
	for id in PaperStocks.unlocked_list():
		if not stocks_before.has(id):
			fresh.append("stock:" + id)
	if has_sticker() and not had_sticker:
		fresh.append("sticker:starter")
	return fresh


static func keep_best_run(d: Dictionary) -> bool:
	## Your best Cheese Express delivery ever (most bonus scrap, then gizmos):
	## kept with its route, for the title screen. True when `d` beats it.
	if (d.get("path") as PackedVector2Array).size() < 2:
		return false
	var best := best_run()
	if not best.is_empty() and (int(d["scrap"]) < int(best["scrap"]) or (int(d["scrap"]) == int(best["scrap"]) and int(d["gizmos"]) <= int(best["gizmos"]))):
		return false
	var f := _file()
	f.set_value("best_run", "run", {"team": int(d["team"]), "scrap": int(d["scrap"]), "gizmos": int(d["gizmos"]), "dist": int(d["dist"]), "path": d["path"]})
	var err := Config.write_atomic(path, func(tmp: String) -> int: return f.save(tmp))
	if err != OK:
		Log.warn("could not save the best delivery (error %d)" % err)
	return true


static func best_run() -> Dictionary:
	## {} when there is none (or the file was tampered with).
	var d: Variant = _file().get_value("best_run", "run", {})
	if not (d is Dictionary) or not ((d as Dictionary).get("path") is PackedVector2Array):
		return {}
	for k: String in ["team", "scrap", "gizmos", "dist"]:
		if not ((d as Dictionary).get(k) is int):
			return {}
	return d


static func best_night(difficulty: String) -> int:
	## The most nights this player has survived in one Menagerie game (0: none yet).
	return maxi(0, int(_file().get_value("best_night", difficulty, 0)))


static func keep_best_night(difficulty: String, nights: int) -> bool:
	## True when `nights` beats it.
	if nights <= best_night(difficulty):
		return false
	var f := _file()
	f.set_value("best_night", difficulty, nights)
	var err := Config.write_atomic(path, func(tmp: String) -> int: return f.save(tmp))
	if err != OK:
		Log.warn("could not save the best night (error %d)" % err)
	return true


static func starter_done(key: String) -> bool:
	return bool(_file().get_value("starter", key, false))


static func has_sticker() -> bool:
	## All the starter goals done: the Starter Rat sticker on the ID card.
	for g: Array in STARTER:
		if not starter_done(String(g[0])):
			return false
	return true


static func starter_offered() -> bool:
	## The starter goals are shown during a new player's first matches until done.
	return total("games") < STARTER_GAMES and not has_sticker()


static func starter_line() -> String:
	## "Starter goals (2 of 3): [x] Bank a cheese at your base  [ ] ..." for the
	## match-start hand note and the Results screen.
	var parts: Array[String] = []
	var n := 0
	for g: Array in STARTER:
		var done := starter_done(String(g[0]))
		n += 1 if done else 0
		parts.append(("[x] " if done else "[ ] ") + String(g[1]))
	return "Starter goals (%d of %d): %s" % [n, STARTER.size(), "   ".join(parts)]


static func starter_live(rat: Rat) -> Array:
	## The starter goals as they stand mid-match: [what to do, done?] each, done
	## in an earlier match or already in this one (only what this player did:
	## a seat taken over from a bot starts from the bot's tallies).
	var out: Array = []
	for g: Array in STARTER:
		var key := String(g[0])
		var now := rat != null and int(rat.stats.get(key, 0)) - int(rat.career_base.get(key, 0)) > 0
		out.append([String(g[1]), starter_done(key) or now])
	return out


static func starter_note(rat: Rat) -> String:
	## The pinned checklist on the HUD's sticky note while the starter goals are
	## offered: "Starter goals (1 of 3)" over a "[x]" or "[ ]" line for each.
	## Empty once every goal is done (or they aren't offered).
	if not starter_offered():
		return ""
	var lines: Array[String] = []
	var n := 0
	for g: Array in starter_live(rat):
		n += 1 if bool(g[1]) else 0
		lines.append(("[x] " if bool(g[1]) else "[ ] ") + String(g[0]))
	if n >= STARTER.size():
		return ""
	return "Starter goals (%d of %d)\n%s" % [n, STARTER.size(), "\n".join(lines)]


static func hint_uses(id: String) -> int:
	## Just-in-time hints (JitHints): how many times the player has done what
	## the hint asked. At Config.HINT_RETIRE_USES it never shows again.
	return int(_file().get_value("hints_seen", id, 0))


static func hint_used(id: String) -> void:
	var f := _file()
	f.set_value("hints_seen", id, hint_uses(id) + 1)
	var err := Config.write_atomic(path, func(tmp: String) -> int: return f.save(tmp))
	if err != OK:
		Log.warn("could not save the hints seen (error %d)" % err)


static func stars(class_id: String, defaults: Array = []) -> Array:
	## The starred entries (the Favorites pocket) saved for a class, in the
	## order starred; a class never changed by the player gets `defaults`.
	var f := _file()
	if not f.has_section_key("favorites", class_id):
		return defaults.duplicate()
	var v: Variant = f.get_value("favorites", class_id, [])
	return (v as Array).duplicate() if v is Array else defaults.duplicate()


static func set_stars(class_id: String, list: Array) -> void:
	var f := _file()
	f.set_value("favorites", class_id, Array(list).duplicate())   # (a copy: never the caller's live list)
	var err := Config.write_atomic(path, func(tmp: String) -> int: return f.save(tmp))
	if err != OK:
		Log.warn("could not save the starred items (error %d)" % err)


static func reset_for_tests(p: String) -> void:
	path = p
	_cfg = null
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
