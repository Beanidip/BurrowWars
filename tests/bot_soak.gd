extends Node
## Headless bot soak: do bots keep moving, or does one end up stuck in a pit
## or a crevice?
##
##   godot --headless --path . res://tests/bot_soak.tscn
##
## For each map in the list it sets up a real Match with no pictures and bots
## on both teams, steps it for SECS of game time (as fast as the machine
## goes), and watches every bot:
##   - STUCK: a bot that stays within STUCK_RADIUS blocks of one spot for more
##     than STUCK_SECS, while it is free to move (not stunned or knocked
##     down), fails the run, with where it was and what its brain was doing.
##     A bot's own way out of a hole (BotBrain._track_stuck: 6 s looks, then a
##     pillar up, then a respawn at about 24 s: docs/KNOWN_ISSUES.md) can take
##     most of half a minute, so STUCK_SECS is past that:
##     this catches a bot that never gets out. A wait over SLOW_SECS is
##     printed as "slow" and does not fail.
##   - LOST: a bot whose place is not a number, or that is under the map.
##   - Each team's bots, between them, must have gone somewhere (TRAVEL blocks).
## It exits 1 on any of those. tools/check.sh also fails the step on any
## script error printed while it ran.
##
## Env: BW_SOAK_SECS=60 (game seconds a map), BW_SOAK_MAPS=seed:4242,arena:starter_island
## (a comma list of seed:<n> for a generated map or arena:<id>), BW_SOAK_BOTS=3 (a team),
## BW_SOAK_SETTINGS={"mode": "scrap", "rulez": {...}} (JSON, over the usual match settings).

const DT := 1.0 / 60.0
const STUCK_RADIUS := 1.5
const STUCK_SECS := 45.0
const SLOW_SECS := 15.0
const TRAVEL := 12.0
const CLASSES: Array[String] = ["scout", "digger", "builder"]
const DEFAULT_MAPS := "seed:4242,seed:1337,arena:starter_island"

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


func _run() -> void:
	var secs := float(_env("BW_SOAK_SECS", "60"))
	var per_team := int(_env("BW_SOAK_BOTS", "3"))
	for map: String in _env("BW_SOAK_MAPS", DEFAULT_MAPS).split(",", false):
		var parts := map.split(":")
		var settings := {"mode": "race", "goal": 99, "moon_cheese": true, "seed": 4242}
		if parts.size() == 2 and parts[0] == "seed":
			settings["seed"] = int(parts[1])
		elif parts.size() == 2 and parts[0] == "arena" and Arenas.has(parts[1]):
			settings["arena"] = parts[1]
		else:
			check(false, "%s: not a map (seed:<n> or arena:<id>)" % map)
			continue
		var more: Variant = JSON.parse_string(_env("BW_SOAK_SETTINGS", "{}"))
		if more is Dictionary:
			settings.merge(more, true)
		_soak(map, settings, secs, per_team)
		await get_tree().process_frame
	print("---- bot soak: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _soak(label: String, settings: Dictionary, secs: float, per_team: int) -> void:
	var t0 := Time.get_ticks_msec()
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup(settings, false)
	var bots: Array[Rat] = []
	for team: int in 2:
		for i: int in per_team:
			bots.append(m.spawn_rat(team, CLASSES[i % CLASSES.size()], true))
	var anchor: Array[Vector3] = []
	var held: Array[float] = []        # seconds each bot has stayed by its anchor, free to move
	var worst: Array[float] = []
	var worst_at: Array[Vector3] = []
	var worst_doing: Array[String] = []
	var last: Array[Vector3] = []
	var travel: Array[float] = [0.0, 0.0]
	for b: Rat in bots:
		anchor.append(b.position)
		last.append(b.position)
		held.append(0.0)
		worst.append(0.0)
		worst_at.append(b.position)
		worst_doing.append("")
	var lost := ""
	var floor_y := -8.0
	var t := 0.0
	while t < secs and not m.over:
		m.step(DT)
		t += DT
		for i: int in bots.size():
			var b := bots[i]
			var p := b.position
			if not p.is_finite() or p.y < floor_y:
				lost = "%s bot %d at %s" % [b.class_id, b.id, str(p)]
				continue
			var hop := p.distance_to(last[i])
			if hop < 3.0:                      # (a respawn or a teleporter is not travel)
				travel[b.team] += hop
			last[i] = p
			if p.distance_to(anchor[i]) > STUCK_RADIUS or not _free(b):
				anchor[i] = p
				held[i] = 0.0
				continue
			held[i] += DT
			if held[i] > worst[i]:
				worst[i] = held[i]
				worst_at[i] = p
				worst_doing[i] = _doing(m, b)
	var longest := 0
	for i: int in bots.size():
		if worst[i] > worst[longest]:
			longest = i
	check(lost == "", "%s: no bot left the map%s" % [label, "" if lost == "" else " (%s)" % lost])
	check(worst[longest] <= STUCK_SECS, "%s: no bot stuck (the longest wait: %s bot %d, %.1f s at %s, %s)" % [
		label, bots[longest].class_id, bots[longest].id, worst[longest], str(worst_at[longest].floor()), worst_doing[longest]])
	for i: int in bots.size():
		if worst[i] > SLOW_SECS and worst[i] <= STUCK_SECS:
			print("slow  %s: %s bot %d took %.1f s to get clear of %s (%s)" % [label, bots[i].class_id, bots[i].id, worst[i], str(worst_at[i].floor()), worst_doing[i]])
	check(travel[0] >= TRAVEL and travel[1] >= TRAVEL, "%s: both teams' bots got about (%.0f and %.0f blocks)" % [label, travel[0], travel[1]])
	print("bots: %s  %.0f s of play in %.1f s, score %d-%d" % [label, t, (Time.get_ticks_msec() - t0) / 1000.0, m.scores[0], m.scores[1]])
	remove_child(m)
	m.free()


static func _doing(m: Match, b: Rat) -> String:
	## What the bot's brain was up to, for the report.
	for brain: BotBrain in m.bots:
		if brain.rat == b:
			return "mode %s, carrying %d, %s, resting %.1f s, climbing %.1f s, stuck count %d" % [
				brain.mode, b.carried, "on the floor" if b.on_floor else "in the air", brain.rest_t, brain.climb_t, brain.stuck_count]
	return "no brain"


static func _free(b: Rat) -> bool:
	## Could this bot walk right now? (Stunned or knocked down: no.)
	return b.stun <= 0.0 and b.knock <= 0.0
