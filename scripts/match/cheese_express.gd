class_name CheeseExpress
extends RefCounted
## Cheese Express: loose cheese sent home by contraptions, nobody carrying it.
##
## The first mobility gizmo that touches or moves a loose cheese (a Spring, a
## Wall Spring, a Conveyor, an Impulse Grenade's shove or a Scrap Cannon's
## barrel) puts it in Express State: where it started, which gizmos it has
## met (each one counted once; a run of conveyor belt is one gizmo) and whose
## delivery it is (the team that dropped or threw it, else the team that
## built that first gizmo). It glows until it rolls or flies into a base,
## which banks it at once with bonus scrap for that team's pool, or until a
## rat picks it up, which ends the streak. There is no time limit.
##
## The authority (Match) runs all of this; replicas only see `express`,
## `express_n` and `express_dist` (NetServer snapshot) to draw it.

const NEAR := [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	Vector3i(1, 1, 0), Vector3i(-1, 1, 0), Vector3i(0, 1, 1), Vector3i(0, 1, -1),
	Vector3i(1, -1, 0), Vector3i(-1, -1, 0), Vector3i(0, -1, 1), Vector3i(0, -1, -1),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
]

enum Tier { EXPRESS, TRICK, RUBE, HIJACK }


static func mult(gizmos: int) -> float:
	## 1 gizmo 1.5x, 2 gizmos 2.0x, 4 gizmos 3.0x; capped at EXPRESS_GIZMO_CAP (5.0x).
	return 1.0 + float(mini(gizmos, Config.EXPRESS_GIZMO_CAP)) * Config.EXPRESS_GIZMO_STEP


static func bonus(net_dist: float, gizmos: int) -> int:
	## Bonus scrap: the net straight-line distance (so loops earn nothing)
	## times the unique-gizmo multiplier, clamped.
	var base := maxi(1, roundi(net_dist / Config.EXPRESS_DIST_STEP))
	return clampi(roundi(float(base) * mult(gizmos)), Config.EXPRESS_MIN, Config.EXPRESS_MAX)


static func tier(gizmos: int, hijack: bool) -> Tier:
	if hijack:
		return Tier.HIJACK
	if gizmos >= Config.EXPRESS_RUBE:
		return Tier.RUBE
	if gizmos >= Config.EXPRESS_TRICK:
		return Tier.TRICK
	return Tier.EXPRESS


static func callout(gizmos: int, dist: int, scrap: int, hijack: bool) -> String:
	## The line on the top-right sticky note when it banks.
	var how := "(%dm × %.1f)" % [dist, mult(gizmos)]
	match tier(gizmos, hijack):
		Tier.HIJACK:
			return "PIPELINE HIJACKED! +%d SCRAP" % scrap
		Tier.RUBE:
			return "RUBE GOLDBERG! %s +%d SCRAP" % [how, scrap]
		Tier.TRICK:
			return "TRICK SHOT! %s +%d SCRAP" % [how, scrap]
	return "EXPRESS DELIVERY! +%d SCRAP" % scrap


static func tag(dist: int, gizmos: int) -> String:
	## The little paper combo tag floating over an express cheese.
	return "%dm × %d" % [dist, gizmos]


static func base_spot(team: int) -> Vector3:
	## Where a base "is" for the distance: the middle of its floor.
	var zone := MapGenerator.base_zone(team)
	return Vector3(zone.position.x + zone.size.x * 0.5, zone.position.y, zone.position.z + zone.size.z * 0.5)


static func expressable(p: Match.Pickup) -> bool:
	## Loose cheese and Celestial Moon Cheese ride the Express.
	return p.kind == "cheese" or MoonCheese.is_moon(p.kind)


static func live(m: Match) -> bool:
	return not m.replica and not m.lobby and not m.free_mode and not m.over and not m.capture.on


static func touch(m: Match, p: Match.Pickup, key: Variant, team := -1, by := -1) -> void:
	## `p` met a mobility gizmo (`key`: a cell, or a string id for a grenade or a
	## cannon shot). The first one starts Express State; each new one counts.
	## `team` / `by`: who built or used the gizmo (-1 when nobody knows).
	p.skid = false   # (an Angle Spring's throw is over once any gizmo takes it on; the spring sets it again after this call)
	if not expressable(p) or p.yank or not live(m):
		return
	if not p.express:
		p.express = true
		p.express_start = p.pos
		p.express_team = p.from_team if p.from_team >= 0 else team
		p.express_rat = p.from_rat if p.from_team >= 0 else by
		p.express_gizmos = {}
		p.express_belts = {}
		p.express_dist = 0
		p.express_still = 0.0
		p.express_still_at = p.pos
		p.express_still_n = 0
	if p.express_gizmos.has(key):
		return
	p.express_gizmos[key] = true
	p.express_n = p.express_gizmos.size()
	m.fx.emit("express", p.pos, p.express_n)


static func touch_belt(m: Match, p: Match.Pickup, cell: Vector3i, team := -1) -> void:
	## A conveyor cell. A whole connected run of belt is one gizmo: a cell
	## touching one it has already ridden joins that run instead of counting.
	p.skid = false   # (a belt's speed is kept as it rolls off: no Angle Spring skid braking after it)
	if not expressable(p) or p.yank or not live(m):
		return
	if p.express and p.express_belts.has(cell):
		return
	if p.express:
		for d: Vector3i in NEAR:
			if p.express_belts.has(cell + d):
				p.express_belts[cell] = true
				return
	touch(m, p, cell, team)
	p.express_belts[cell] = true


static func watch(p: Match.Pickup, dt: float) -> void:
	## (authority, each step) How long an Express cheese has sat still: no new
	## gizmo, not on an arm or a pin, not moved Config.MOON_STALL_MOVE blocks.
	## The run itself never times out (a gizmo can pick it up again whenever);
	## this only tells the bots when a delivery has stopped being one.
	if p.rig or p.zip >= 0 or p.express_n != p.express_still_n \
			or p.pos.distance_to(p.express_still_at) > Config.MOON_STALL_MOVE:
		p.express_still = 0.0
		p.express_still_at = p.pos
		p.express_still_n = p.express_n
	else:
		p.express_still += dt


static func stalled(p: Match.Pickup) -> bool:
	## Stranded off its route: in Express State but still for EXPRESS_STALL s.
	return p.express and p.express_still >= Config.EXPRESS_STALL


static func clear(p: Match.Pickup) -> void:
	## A rat has it in its paws (or is yanking it there): the streak is over.
	p.express = false
	p.express_still = 0.0
	p.express_gizmos = {}
	p.express_belts = {}
	p.express_n = 0
	p.express_dist = 0
	p.express_team = -1
	p.express_rat = -1


static func bank_team(m: Match, p: Match.Pickup) -> int:
	## The base an express cheese is inside (-1: none). The Menagerie has one
	## base, the colony vault.
	if not p.express or not expressable(p):
		return -1
	for t in ([0] if m.menagerie.on else [0, 1]):
		if MapGenerator.base_zone(t).grow(0.01).has_point(p.pos):
			return t
	return -1


static func bank(m: Match, p: Match.Pickup, team: int) -> int:
	## Auto-bank an express cheese for `team`: the point, the bonus scrap to
	## the team pool, the ribbon counter, the callout. Returns the bonus.
	## (The caller removes the pickup.)
	var gizmos := p.express_gizmos.size()
	var dist := p.express_start.distance_to(base_spot(team))
	var scrap := bonus(dist, gizmos)
	var hijack := p.express_team >= 0 and p.express_team != team
	var moon := MoonCheese.is_moon(p.kind)
	var worth := 1
	if moon:
		# Celestial Moon Cheese: more cheese and a multiplier on top of the bonus;
		# a side one is hijacked when it banks for the team whose half it didn't fall on
		worth = MoonCheese.points(p.kind)
		scrap = roundi(float(scrap) * MoonCheese.mult(p.kind))
		var side := MoonCheese.side_team(p.moon_spot)
		hijack = side >= 0 and side != team
	if m.scrap_race:
		m.vault[team] += worth
	else:
		m.scores[team] += worth
	m.team_bank[team]["scrap"] = int(m.team_bank[team]["scrap"]) + scrap
	m.express_scrap[team] += scrap
	var r := m.rat_by_id(p.express_rat)
	if r != null and r.team == team:
		m.tally(r, "banked")
		m.count(r, "engineer", float(scrap))
	m.score_changed.emit()
	var t := tier(gizmos, hijack)
	if moon:
		m.fx.emit("moon_bank", p.pos, {"big": p.kind == MoonCheese.BIG, "team": team, "scrap": scrap, "hijack": hijack})
		m.toast.emit(MoonCheese.callout(p.kind, scrap, hijack), -1)
	else:
		m.fx.emit("express_bank", p.pos, {"tier": int(t), "team": team, "scrap": scrap})
		if tier(gizmos, hijack) != Tier.EXPRESS:   # (a plain 1-2 gizmo delivery is sound only: no toast)
			m.toast.emit(callout(gizmos, roundi(dist), scrap, hijack), -1)
	Log.info("express: %s banked by %s, %d gizmos, %.0fm, +%d scrap%s" % [
		p.kind, Match.TEAM_NAMES[team], gizmos, dist, scrap, " (hijack)" if hijack else ""])
	m._check_win(team)
	return scrap
