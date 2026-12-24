class_name Pings
extends RefCounted
## Squeak Ping: team callouts that sit in the world as cut-paper pins.
##
## A tap pings what's under the crosshair, by priority (quick()): an enemy
## rat in sight ("Enemy Spotted!", tracks them 2 s), an enemy trap / TNT /
## decoy, cheese or a vault, your own base while it's raided, empty ground
## while you carry cheese ("Need escort!", rides over you 5 s), else "Dig /
## Go here!". Held, a 6-slice wheel offers Build Here, Raiding, Stash,
## Squeak!, Defend and Escort. One pin per player (a new one replaces it),
## each lasting PING_PIN_TIME; three pings in five seconds, then a short
## hoarse spell. Escort and Defend call on a teammate bot.
##
## Pins are Match.markers entries with a "ping" kind, so every player gets
## them in the snapshots like any other marker.

const QUICK := ["enemy", "trap", "cheese", "defend", "escort", "go"]
## The wheel's slices, clockwise from the top.
const WHEEL := ["build", "raid", "stash", "squeak", "defend", "escort"]
const TEXT := {"enemy": "Enemy Spotted!", "trap": "Trap! Watch out!", "cheese": "Cheese here!",
	"defend": "Defend the vault!", "escort": "Need escort!", "go": "Dig / Go here!",
	"build": "Build here", "raid": "Raiding!", "stash": "Stash here", "squeak": "Squeak!",
	"jam": "Jammed!"}   # ("jam": not a player's ping; Match._jam_alert pins it on a team's jammed gizmo)
const WHEEL_NAMES := {"build": "Build Here", "raid": "Raiding", "stash": "Stash", "squeak": "Squeak!",
	"defend": "Defend", "escort": "Escort"}
const ICON := {"enemy": "raid", "trap": "trap", "cheese": "cheese", "defend": "shield", "escort": "cheese",
	"go": "beacon", "build": "teamblock", "raid": "raid", "stash": "stash", "squeak": "squeaker", "jam": "jam"}
const COLOR := {"enemy": Color(1.0, 0.35, 0.3), "trap": Color(1.0, 0.6, 0.15), "cheese": Color(1.0, 0.83, 0.25),
	"defend": Color(0.55, 0.8, 1.0), "escort": Color(1.0, 0.83, 0.25), "go": Color(0.95, 0.95, 0.9),
	"build": Color(1.0, 0.83, 0.25), "raid": Color(1.0, 0.45, 0.4), "stash": Color(0.6, 0.9, 0.6),
	"squeak": Color(1.0, 0.9, 0.5), "jam": Color(0.72, 0.45, 0.95)}

var m: Match
var _clock := 0.0
var _times: Dictionary = {}    # rat id -> Array of recent ping times
var _hoarse: Dictionary = {}   # rat id -> when the hoarse spell ends


func _init(p_m: Match) -> void:
	m = p_m


static func ttl_for(kind: String) -> float:
	match kind:
		"enemy": return Config.PING_ENEMY_TIME
		"escort": return Config.PING_ESCORT_TIME
	return Config.PING_PIN_TIME


func quick(rat: Rat, eye: Vector3, dir: Vector3) -> Dictionary:
	## What a tap pings: {kind, pos, follow} (follow: a rat id to track, or -1).
	var d := dir.normalized()
	# 1. an enemy rat you can see, near the line of the crosshair
	var best: Rat = null
	var best_along := Config.PING_RANGE
	for r in m.rats:
		if r.team == rat.team or r == rat:
			continue
		var to := r.center() - eye
		var along := to.dot(d)
		if along <= 0.5 or along > Config.PING_RANGE:
			continue
		if (to - d * along).length() > maxf(1.2, along * 0.06):
			continue
		if along < best_along and GameSession.name_visible(m.world, eye, rat.team, r):
			best_along = along
			best = r
	if best != null:
		return {"kind": "enemy", "pos": best.center() + Vector3(0, 1.4, 0), "follow": best.id}
	var hit := m.world.raycast(eye, d, Config.PING_RANGE)
	var pos := eye + d * 20.0
	if not hit.is_empty():
		var cell: Vector3i = hit["cell"]
		pos = Vector3(cell) + Vector3(0.5, 0.5, 0.5) + Vector3(Vector3i(hit["normal"])) * 0.5
		var id := int(hit["id"])
		# 2. an enemy trap, TNT or decoy (on the block hit, or lying on it)
		var on_top := cell + Vector3i(hit["normal"])
		for c: Vector3i in [cell, on_top]:
			var cid := m.world.get_cell(c)
			var tt := Blocks.trap_team(cid)
			if cid == Blocks.TNT or (tt >= 0 and tt != rat.team):
				return {"kind": "trap", "pos": Vector3(c) + Vector3(0.5, 1.3, 0.5), "follow": -1}
		# 3. cheese, loose cheese, or a vault
		if id == Blocks.CHEESE or _cheese_near(pos) or (id == Blocks.OBSIDIAN and _in_any_base(pos)):
			return {"kind": "cheese", "pos": pos + Vector3(0, 0.8, 0), "follow": -1}
	# 4. your own base, while it's being raided
	if not m.free_mode and MapGenerator.base_zone(rat.team).has_point(pos) and raided(rat.team):
		return {"kind": "defend", "pos": pos + Vector3(0, 0.8, 0), "follow": -1}
	# 5. cheese in paw: call for an escort (over your own head)
	if rat.carried > 0:
		return {"kind": "escort", "pos": rat.center() + Vector3(0, 1.4, 0), "follow": rat.id}
	# 6. anywhere else
	return {"kind": "go", "pos": pos + Vector3(0, 0.8, 0), "follow": -1}


func wheel_target(rat: Rat, kind: String, eye: Vector3, dir: Vector3) -> Dictionary:
	## Where a wheel slice pins: the crosshair's spot (Defend: your vault;
	## Escort: over you).
	match kind:
		"escort":
			return {"kind": kind, "pos": rat.center() + Vector3(0, 1.4, 0), "follow": rat.id}
		"defend":
			return {"kind": kind, "pos": MapGenerator.base_center(rat.team) + Vector3(0, 3.0, 0), "follow": -1}
	var hit := m.world.raycast(eye, dir.normalized(), Config.PING_RANGE)
	var pos := eye + dir.normalized() * 20.0
	if not hit.is_empty():
		pos = Vector3(Vector3i(hit["cell"])) + Vector3(0.5, 0.5, 0.5) + Vector3(Vector3i(hit["normal"])) * 0.5
	return {"kind": kind, "pos": pos + Vector3(0, 0.8, 0), "follow": -1}


func raided(team: int) -> bool:
	for r in m.rats:
		if r.team != team and m.in_base(r, team):
			return true
	return false


func _in_any_base(p: Vector3) -> bool:
	return MapGenerator.base_zone(0).has_point(p) or MapGenerator.base_zone(1).has_point(p)


func _cheese_near(p: Vector3) -> bool:
	for pk in m.pickups:
		if pk.kind == "cheese" and pk.pos.distance_to(p) < 2.0:
			return true
	return false


func hoarse(rat: Rat) -> bool:
	return _clock < float(_hoarse.get(rat.id, -1.0))


func send(rat: Rat, kind: String, pos: Vector3, follow := -1) -> String:
	## Place this rat's pin (replacing its last one). "" when it went up,
	## else why not. Online, the server decides.
	if m.remote != null:
		return m.remote.act("ping", [kind, pos, follow])
	if rat == null or not (TEXT.has(kind)):
		return "No such ping"
	if m.over:
		return "Match is over"
	# anti-spam: PING_MAX_BURST inside PING_WINDOW_S, then hoarse for a while
	if hoarse(rat):
		m.fx.emit("ping_hoarse", rat.center(), rat.team)
		return "Too hoarse to squeak - %d s" % ceili(float(_hoarse[rat.id]) - _clock)
	var times: Array = (_times.get(rat.id, []) as Array).filter(func(t: float) -> bool: return _clock - t < Config.PING_WINDOW_S)
	times.append(_clock)
	_times[rat.id] = times
	if times.size() > Config.PING_MAX_BURST:
		_hoarse[rat.id] = _clock + Config.PING_COOLDOWN_S
		_times[rat.id] = []
		m.fx.emit("ping_hoarse", rat.center(), rat.team)
		return "Too hoarse to squeak - %d s" % ceili(Config.PING_COOLDOWN_S)
	if pos.distance_to(rat.center()) > Config.PING_RANGE + 24.0:
		pos = rat.center() + (pos - rat.center()).normalized() * Config.PING_RANGE   # (a forged far-off pin is pulled in)
	if kind == "squeak":
		# a morale salute: no pin, a class-pitched squeak and some music notes
		m.fx.emit("ping_salute", rat.center(), rat.class_id)
		rat.play_action("use", 0.5)
		return ""
	clear(rat.id)
	var follow_ok := follow >= 0 and m.rat_by_id(follow) != null
	m.markers.append({"pos": pos, "text": String(TEXT[kind]), "team": rat.team, "ttl": ttl_for(kind),
		"ping": kind, "owner": rat.id, "follow": follow if follow_ok else -1})
	m.fx.emit("ping", pos, {"kind": kind, "team": rat.team})
	_call_bots(rat, kind)
	return ""


const SIGHT_RANGE := 40.0   # how far a team can keep an Enemy Spotted pin on a rat in plain sight


func clear(owner: int) -> void:
	for i in range(m.markers.size() - 1, -1, -1):
		if int(m.markers[i].get("owner", -2)) == owner and m.markers[i].has("ping"):
			m.markers.remove_at(i)


func step(dt: float) -> void:
	## Pins that follow a rat ride over it (an enemy one only while still in
	## sight of the pinger's team: otherwise it stays where it was last seen).
	_clock += dt
	for mk in m.markers:
		var f := int(mk.get("follow", -1))
		if f < 0:
			continue
		var r := m.rat_by_id(f)
		if r == null:
			continue
		if r.team != int(mk["team"]) and not seen_by_team(r, int(mk["team"])):
			mk["follow"] = -1   # (out of sight: the pin stays where it was last seen)
			continue
		mk["pos"] = r.center() + Vector3(0, 1.4, 0)


func seen_by_team(r: Rat, team: int) -> bool:
	## Can any rat of `team` see `r` (a clear line within SIGHT_RANGE blocks)?
	for o in m.rats:
		if o.team != team or o.eye().distance_to(r.center()) > SIGHT_RANGE:
			continue
		if m.world.line_of_sight(o.eye(), r.center()):
			return true
	return false


func _call_bots(rat: Rat, kind: String) -> void:
	## Bot hooks: Escort - the nearest free teammate bot follows you for
	## BOT_ESCORT_TIME; Defend - one bot heads home (unless one already is).
	if kind == "escort":
		var best: BotBrain = null
		var bd := 1e9
		for b in m.bots:
			if b.rat.team != rat.team or b.rat == rat or b.errand_t > 0.0 or b.rat.carried > 0 or m.capture.carrying(b.rat):
				continue
			var d := b.rat.position.distance_to(rat.position)
			if d < bd:
				bd = d
				best = b
		if best != null:
			best.start_errand("escort", Config.BOT_ESCORT_TIME, rat.id)
	elif kind == "defend":
		for b in m.bots:
			if b.rat.team == rat.team and b.errand == "home" and b.errand_t > 0.0:
				return
		var pick: BotBrain = null
		var pd := 1e9
		var home := MapGenerator.base_center(rat.team)
		for b in m.bots:
			if b.rat.team != rat.team or b.rat.carried > 0 or b.errand_t > 0.0 or m.capture.carrying(b.rat):
				continue
			var d := b.rat.position.distance_to(home)
			if d < pd:
				pd = d
				pick = b
		if pick != null:
			pick.start_errand("home", Config.BOT_ESCORT_TIME, -1)
