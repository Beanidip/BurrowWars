class_name BotMoon
extends RefCounted
## A bot's Moon Cheese job (BotBrain mode "moon"): go to the cheese, build the
## gizmo that throws it on toward our base, follow it to where it lands, and
## again until it banks. MoonPath works out the hops; every gizmo is bought,
## carried and placed under the same rules as a player's.
##
## About half a team's bots take the job (on_job()), one bot a cheese. What
## they build stays standing, so the next drop rides the same line by itself.
## A bot that will need its last spring (or catapult) again digs it up once the
## cheese has gone and carries it on to the next hop. Shortly before a drop they wait by the
## middle and the side spot nearer home, and dig out a gizmo of the other team's
## that lies in wait there.

const NONE := Vector3i(-9999, -9999, -9999)
const KINDS: Array[String] = ["aspring", "catapult", "conveyor"]
const CLEAR := 1.5        # stand this far off (flat) from what it builds, or it goes for a ride too

var _brain: WeakRef                # (weak: two that hold each other are never freed, and every bot leaked)
var b: BotBrain:
	get:
		return _brain.get_ref()
var m: Match
var rat: Rat
var plan: MoonPath                 # the search it goes by: its own, or its team's from a drop spot (_team_plan)
var _own: MoonPath
var _avoid := {}                   # cell -> true: building there failed for this cheese
var _tried := {}                   # the throws this cheese has had already (MoonPath.tried)
var uid := -1                       # the Moon Cheese (Match.Pickup.uid) this bot is seeing home
var route: Array[MoonPath.Hop] = []
var waiting := false                # on its way to a drop spot, or standing by there, for the next drop
var _wait_at := Vector3.ZERO
var _wait_spot := 0                 # ...the drop spot (MoonCheese.spots)
var salvage := NONE                 # its last gizmo, to dig up again once the cheese has left it
var salvage_floor := false          # ...which was laid into the floor (fill the hole after it)
var salvage_t := 0.0
var _planned := NONE                # the cell the route starts from
var _asked := false                 # ...which is still being worked out
var _look_t := 0.0                  # how long it has stood ready to build
var _odd_t := 0.0                   # the cheese lies on a gizmo that isn't taking it on
var _fails := 0
var _skip := {}                     # uid -> match time till it looks at that one again
var _went := NONE                   # where the walking route goes (a new one when the cheese has moved)


func _init(p_brain: BotBrain) -> void:
	_brain = weakref(p_brain)
	m = p_brain.m
	rat = p_brain.rat
	_own = MoonPath.new(m, rat.team)
	plan = _own


# ---------------------------------------------------------------- who, and which

func on_job() -> bool:
	## Is this one of the bots that go for Moon Cheese? The first half of the
	## team's bots (at least one).
	if not m.moon.on:
		return false
	var before := 0
	var all := 0
	for o in m.bots:
		if o.rat.team == rat.team:
			all += 1
			if o.rat.id < rat.id:
				before += 1
	return before < ceili(all / 2.0)


func kit() -> Array[String]:
	## What it has in its pack to throw a cheese on with. Belts only help a
	## launcher along: a bot with nothing but belts has no kit.
	var out: Array[String] = []
	for g in KINDS:
		if m.unlimited() or int(rat.gadgets.get(g, 0)) > 0:
			out.append(g)
	if not out.has("aspring") and not out.has("catapult"):
		out.clear()
	return out


func wants() -> String:
	## What the workshop should sell it next for the job ("" for nothing): a
	## spring, some belts and a catapult (the first two get home from most drops,
	## all three from nearly every one), then, once it has its gear, a second spring.
	if not on_job():
		return ""
	for g: String in ["aspring", "conveyor", "catapult"]:
		if int(rat.gadgets.get(g, 0)) <= 0:
			return g
	if rat.gear == "":
		return ""
	return "aspring" if int(rat.gadgets.get("aspring", 0)) < Config.BOT_MOON_KIT else ""


func purse() -> int:
	## What it can spend on the job: its own scrap, and the team pool's (every
	## Moon Cheese banked pays into that) down to what is kept for the players.
	return rat.scrap + maxi(0, int(m.team_bank[rat.team].get("scrap", 0)) - Config.BOT_MOON_POOL_KEEP)


func buy(what: String) -> bool:
	## At base: the workshop's `what`, with the pool making up the difference.
	var cost := m.price(rat, what)
	if purse() < cost:
		return false
	if rat.scrap < cost and m.stash_move(rat, "scrap", rat.scrap - cost) != "":
		return false
	return m.try_buy(rat, what) == ""


func needs_shop() -> bool:
	## (not seeing a Moon Cheese home just now) Home to buy the spring it
	## lacks, or belts or a catapult when home is near.
	var want := _lacks()
	if want == "" or purse() < m.price(rat, want):
		return false
	return want == "aspring" or _flat(rat.position, MapGenerator.base_center(rat.team)) < Config.BOT_MOON_SHOP


func needs_scrap() -> bool:
	## Still short of the price of its spring, catapult or belts.
	var want := _lacks()
	return want != "" and purse() < m.price(rat, want)


func _lacks() -> String:
	## The part of its kit it hasn't got (and isn't about to dig up again).
	var want := wants() if salvage == NONE else ""
	return want if int(rat.gadgets.get(want, 0)) <= 0 else ""


func pick() -> bool:
	## Something to do about a Moon Cheese? Sets the brain's mode and target.
	if not on_job():
		drop_job()
		return false
	if salvage != NONE:
		_aim(Vector3(salvage) + Vector3(0.5, 1.0, 0.5))
		return true
	waiting = false
	if kit().is_empty() or (uid < 0 and needs_shop()):
		drop_job()   # (with a part missing it mostly ends up in a pit halfway: buy that first)
		return false
	var best: Match.Pickup = null
	var best_cost := INF
	for p in m.pickups:
		if not MoonCheese.is_moon(p.kind) or not _ours_to_take(p):
			continue
		var d := p.pos.distance_to(rat.position)
		if rat.carried > 0 and p.uid != uid and (rat.carried >= rat.capacity() or d > Config.BOT_MOON_CARRY):
			continue   # (hauling: only for one close by, else home first)
		var cost := d - 12.0 * MoonCheese.points(p.kind) - (25.0 if p.uid == uid else 0.0)
		if cost < best_cost:
			best_cost = cost
			best = p
	if best != null:
		if best.uid != uid:
			_take(best.uid)
		_aim(best.pos)
		return true
	if uid >= 0:
		_take(-1)
	return rat.carried == 0 and _wait_for_drop()


func drop_job() -> void:
	uid = -1
	waiting = false
	salvage = NONE
	route = []
	_planned = NONE


func _take(id: int) -> void:
	uid = id
	route = []
	_planned = NONE
	_avoid = {}
	_tried = {}
	_look_t = 0.0
	_odd_t = 0.0
	_fails = 0


func _ours_to_take(p: Match.Pickup) -> bool:
	if p.uid != uid and float(_skip.get(p.uid, -1.0)) > m.time:
		return false
	if p.kind == MoonCheese.BIG and float(_skip.get(_spot_key(MoonCheese.CENTER), -1.0)) > m.time and _flat(p.pos, m.moon.middle()) < Config.BOT_DROP_FOE:
		return false   # (just bonked off it)
	# (well on its way into the other team's base, or their side's drop: let it go)
	if _flat(p.pos, MapGenerator.base_center(rat.team)) - _flat(p.pos, MapGenerator.base_center(1 - rat.team)) > Config.BOT_MOON_OURS:
		return false
	for o in m.bots:
		if o != b and o.rat.team == rat.team and o.moon.uid == p.uid \
				and (o.moon.salvage != NONE or o.rat.position.distance_to(p.pos) < rat.position.distance_to(p.pos) + Config.BOT_MOON_NEARER):
			return false   # (a teammate is on it, and not much further off than we are)
	return true


func _wait_for_drop() -> bool:
	## The next drop is close: be there first, at the middle or (a teammate has
	## that) at the side spot nearer home. A cheese crumbles before a bot that
	## only sets off when it has landed can cross the map.
	var mm := m.moon
	if mm.spots.is_empty() or (mm._pending < 0.0 and mm.next_drop - m.time > Config.BOT_MOON_LEAD):
		return false
	var base := MapGenerator.base_center(rat.team)
	for spot: int in [MoonCheese.CENTER, _side_spot()]:
		if _covered(spot) or float(_skip.get(_spot_key(spot), -1.0)) > m.time:
			continue
		waiting = true
		_wait_spot = spot
		var home := base - mm.spots[spot]
		home.y = 0.0
		_wait_at = mm.spots[spot] + home.normalized() * 2.5
		_aim(_wait_at)
		if m.home_field.is_empty():
			b._walk_round()
		return true
	return false


func _side_spot() -> int:
	## The side drop spot nearer home.
	var base := MapGenerator.base_center(rat.team)
	return 1 if _flat(m.moon.spots[1], base) < _flat(m.moon.spots[2], base) else 2


func _spot_key(spot: int) -> int:
	return -10 - spot   # (in _skip, beside the uids of cheeses)


func _covered(spot: int) -> bool:
	## Nothing to wait for at that drop spot: its last cheese is still about, a
	## teammate stands by there, or our own gizmo lies there and takes it on
	## without us.
	if m.moon.active_on(spot):
		return true
	for o in m.bots:
		if o != b and o.rat.team == rat.team and o.moon.waiting and o.moon._wait_spot == spot:
			return true
	var trap := _gizmo_at(_spot_cell(spot))
	return trap != NONE and int(m.gizmo_team.get(trap, -1)) != 1 - rat.team


func _spot_cell(spot: int) -> Vector3i:
	return Vector3i(m.moon.spots[spot].floor())


func _gizmo_at(c: Vector3i) -> Vector3i:
	## The gizmo a cheese lying in c is on (NONE for none).
	for q: Vector3i in [c, c + BotBrain.DOWN]:
		if GizmoArcs.is_mover(m.world.get_cell(q)):
			return q
	return NONE


func _aim(at: Vector3) -> void:
	b.mode = "moon"
	b.target = at


# ---------------------------------------------------------------- at work

func work(dt: float) -> bool:
	## Each tick of the job. true: busy where it stands (the brain does no
	## walking); false: walk to `b.target`.
	if b.mode != "moon":
		return false
	if salvage != NONE:
		return _salvage(dt)
	if waiting:
		return _stand_by()
	var p := _cheese()
	if p == null:
		_done()   # (banked, crumbled, or gone into the other base)
		return false
	var foe := _rival(p.pos, Config.BOT_WORK_FOE) if not p.express or p.express_team != rat.team else null
	if foe != null:   # (once it's on its way home, keep it going)
		b.target = foe.position
		return false
	if not _at_rest(p):
		_look_t = 0.0
		_odd_t = 0.0
		if p.rig or p.zip >= 0:
			_go(p.pos)
			return false
		var land: Variant = GizmoArcs.cheese_run(m, p.pos, p.vel)
		var to: Vector3 = land if land != null else p.pos
		if route.is_empty() and not p.express:
			_think_ahead(_rest_cell(to))   # (falling from the sky: plan while it does)
		_go(to)
		return _near(to, 3.0) and _hold_still()
	var cell := _rest_cell(p.pos)
	_go(p.pos)
	# on a gizmo that should take it on by itself: give it a moment
	if _gizmo_at(cell) != NONE:
		_odd_t += dt
		if _odd_t > 4.0:
			_give_up()
		return _near(p.pos, 4.0) and _hold_still()
	_odd_t = 0.0
	_think_ahead(cell)
	if plan.searching:
		return _near(p.pos, 3.0) and _hold_still()
	if route.is_empty() or (not plan.complete and _lacks() != ""):
		_give_up()   # (no way home from there, or not with half a kit: get the rest first)
		return false
	return _build(route[0], dt)


func _build(hop: MoonPath.Hop, dt: float) -> bool:
	## In reach of the next hop's place: look, step clear of it, build.
	var at := Vector3(hop.seat) + Vector3(0.5, 0.5, 0.5)
	var see := Vector3(hop.cell) + Vector3(0.5, 0.3, 0.5)
	if rat.eye().distance_to(at) > Config.BOT_MOON_REACH or not m.world.line_of_sight(rat.eye(), see):
		return false
	if not rat.on_floor and not rat.in_water:
		return false   # (mid-hop: carry on to where it can stand)
	var off := rat.position - at
	off.y = 0.0
	if off.length() < CLEAR and _look_t < 3.0 and rat.position.y > hop.cell.y - 0.9:   # (from a block below, it's clear already)
		var back := _step_back(at, off.normalized() if off.length() > 0.1 else Vector3(-hop.dir))
		if back != Vector3.ZERO:
			_look_t += dt
			rat.wish = back   # (too close: step back)
			b._face(-off)
			return true
		if off.length() < 0.9:
			return false   # (standing on it, with a drop all round: get off first)
		# on top of something small, it builds from right there (it used to step off the edge, climb up and step off again until the cheese crumbled)
	b._face(at - rat.eye())
	_look_t += dt
	_hold_still()
	if _look_t < Config.BOT_MOON_REACT + 0.5 * float(m.settings.get("bot_rest", 0.0)):
		return true
	_look_t = 0.0
	if not m.unlimited() and int(rat.gadgets.get(hop.gadget, 0)) <= 0:
		_planned = NONE   # (used its last one of those: another way, with what it has)
		return true
	if m.try_place_gadget(rat, hop.seat, hop.gadget, Vector3(hop.dir), -1.0, hop.seat != hop.cell) != "":
		_avoid[hop.cell] = true
		if plan != _own:
			_plans().clear()   # (things have changed since the team's routes were worked out)
		_planned = NONE
		_fails += 1
		if _fails >= 3:
			_give_up()
		return true
	_fails = 0
	route.remove_at(0)
	_tried[[hop.cell, hop.gadget, hop.dir]] = true   # (thrown from there that way once: never again, or a cheese could go back and forth for ever)
	_planned = hop.to
	if int(rat.gadgets.get(hop.gadget, 0)) <= 0 and not m.unlimited() \
			and (kit().is_empty() or route.any(func(h: MoonPath.Hop) -> bool: return h.gadget == hop.gadget)):
		salvage = hop.seat   # (its last one, and the way on needs another: it comes along)
		salvage_floor = hop.seat != hop.cell
		salvage_t = 0.0
	return true


func _step_back(from: Vector3, want: Vector3) -> Vector3:
	## The way to step clear of `from` with floor under it: straight back if it
	## can, else the nearest turn that leads away. ZERO: a drop whichever way.
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1]:
		var dir := want.rotated(Vector3.UP, turn)
		var to := rat.position + dir * 0.8
		if _flat(to, from) <= _flat(rat.position, from):
			continue
		if m.world.solid_point(to + Vector3(0, 0.4, 0)) or m.world.solid_point(to + Vector3(0, 1.2, 0)):
			continue
		if m.world.solid_point(to - Vector3(0, 0.3, 0)) or m.world.solid_point(to - Vector3(0, 1.2, 0)):
			return dir
	return Vector3.ZERO


func _salvage(dt: float) -> bool:
	## Dig the gizmo it just used up again, once the cheese is off it.
	salvage_t += dt
	var on_it := m.pickups.any(func(p: Match.Pickup) -> bool:
		return MoonCheese.is_moon(p.kind) and absf(p.pos.x - salvage.x - 0.5) < 1.0 and absf(p.pos.z - salvage.z - 0.5) < 1.0 \
			and p.pos.y > salvage.y and p.pos.y < salvage.y + 2.5)
	if on_it and salvage_t < 6.0:
		return _hold_still()
	if not GizmoArcs.is_mover(m.world.get_cell(salvage)):
		if salvage_floor and m.world.get_cell(salvage) == Blocks.AIR:
			m.try_place_mat(rat, salvage, "dirt")   # (leave no hole behind)
		_salvaged()
		return false
	if salvage_t > 10.0 or m.bot_spares(salvage, rat.team):
		_salvaged()
		return false
	var at := Vector3(salvage) + Vector3(0.5, 0.5, 0.5)
	if rat.eye().distance_to(at) > Config.DIG_REACH:
		_go(at + Vector3(0, 0.5, 0))
		return false
	b._face(at - rat.eye())
	m.try_dig(rat, salvage)
	return _hold_still()


func _salvaged() -> void:
	salvage = NONE
	b.retarget_t = 0.0
	if kit().is_empty():
		drop_job()


func _stand_by() -> bool:
	## By a drop spot before the drop. A gizmo of the other team's lying there
	## would send it to them: out with it.
	if m.moon.active_on(_wait_spot):
		waiting = false
		b.retarget_t = 0.0
		return false
	_think_ahead(_spot_cell(_wait_spot))
	if not plan.searching and not plan.complete and _lacks() != "":
		_skip[_spot_key(_wait_spot)] = m.time + Config.BOT_MOON_GIVE_UP   # (no way home with half a kit: get the rest first)
		waiting = false
		b.retarget_t = 0.0
		return false
	var trap := _gizmo_at(_spot_cell(_wait_spot))
	if trap != NONE and int(m.gizmo_team.get(trap, -1)) == 1 - rat.team and not m.reinforced.has(trap) and m.hits_for(rat, trap, m.world.get_cell(trap)) > 0:
		var at := Vector3(trap) + Vector3(0.5, 0.5, 0.5)
		if rat.eye().distance_to(at) <= Config.DIG_REACH:
			b._face(at - rat.eye())
			m.try_dig(rat, trap)
			return _hold_still()
		return false
	var foe := _rival(m.moon.spots[_wait_spot])
	if foe != null:
		b.target = foe.position   # (the middle isn't shared: the brain bonks whoever it reaches)
		return false
	b.target = _wait_at
	return _near(_wait_at, 1.5) and _hold_still()


func leave_middle() -> void:
	## It lost the fight there (BotBrain._count_bonks): this one is theirs. Off to the
	## side one (two bots fought there for a minute and a half, and it crumbled).
	if b.mode != "moon" or _flat(rat.position, m.moon.middle()) > Config.BOT_DROP_FOE * 2.0:
		return
	_skip[_spot_key(MoonCheese.CENTER)] = m.time + Config.BOT_DROP_LEAVE
	waiting = false
	if uid >= 0:
		_skip[uid] = m.time + Config.BOT_DROP_LEAVE
		_done()
	b.retarget_t = 0.0


func _rival(spot: Vector3, reach := Config.BOT_DROP_FOE) -> Rat:
	## An enemy by the same drop, or at work on the same cheese, to be bonked off it
	## (between bonks it gets on with the job).
	if not b.bold() or rat.bonk_cd > 0.3:
		return null
	var best: Rat = null
	var best_d := reach
	for o in m.rats:
		if o.team == rat.team or o.stun > 0.0 or o.knock > 0.0 or absf(o.position.y - rat.position.y) > 2.5:
			continue
		var d := maxf(_flat(o.position, spot), _flat(o.position, rat.position) - 2.0)
		if d < best_d:
			best_d = d
			best = o
	return best


func state() -> String:
	## What it is up to, for the dev rigs' logs.
	var p := _cheese()
	return "cheese %s%s, %s, %d hops, look %.1f, fails %d%s%s" % [
		str(p.pos.snapped(Vector3.ONE * 0.1)) if p != null else "gone", " at rest" if p != null and _at_rest(p) else "",
		"thinking" if plan.searching else ("way home" if plan.complete else "part of the way"), route.size(), _look_t, _fails,
		", waiting" if waiting else "", ", salvaging" if salvage != NONE else ""]


func _cheese() -> Match.Pickup:
	for p in m.pickups:
		if p.uid == uid:
			return p
	return null


func _at_rest(p: Match.Pickup) -> bool:
	if p.rig or p.zip >= 0 or p.vel.length() >= 0.3:
		return false
	if m.world.solid_point(p.pos - Vector3(0, 0.3, 0)):
		return true
	# bobbing in a puddle one block deep: a gizmo put there still takes it (the bots used to stand by and watch it crumble)
	return m.world.block_at(p.pos) == Blocks.WATER and m.world.solid_point(p.pos - Vector3.UP)


func _think_ahead(from: Vector3i) -> void:
	## Keep a route from `from` in hand: start looking for one when there is
	## none, and search on, a few throws a tick shared by every bot.
	if from != _planned:
		_planned = from
		_asked = true
		route = []
		if _avoid.is_empty() and _tried.is_empty() and _is_spot(from):
			plan = _team_plan(from, kit())   # (often worked out already)
		else:
			plan = _own
			plan.team = rat.team   # (an admin may have switched it since)
			plan.avoid = _avoid
			plan.tried = _tried
			plan.begin(from, kit())
	if plan.searching:
		m.set_meta("bot_moon_busy", m.time)
		_search()
	if _asked and not plan.searching:
		_asked = false
		route = plan.route()


func foresee() -> void:
	## Every tick, while no bot waits for a route: work out the team's ways
	## home from the drop spots it goes for, with a full kit, so they are ready
	## before anybody needs them.
	if not on_job() or m.moon.spots.is_empty() or m.time - float(m.get_meta("bot_moon_busy", -1.0)) < 0.5:
		return
	var had := plan
	for spot: int in [MoonCheese.CENTER, _side_spot()]:
		plan = _team_plan(_spot_cell(spot), KINDS)
		if plan.searching:
			_search()
			break
	plan = had


func _rest_cell(at: Vector3) -> Vector3i:
	## The cell a cheese lying at `at` is in. (A landing worked out a hair low
	## is in the floor: by a drop spot it is the spot's own cell.)
	var c := Vector3i((at + Vector3(0, 0.05, 0)).floor())
	return c + Vector3i.UP if _is_spot(c + Vector3i.UP) else c


func _is_spot(c: Vector3i) -> bool:
	for spot in m.moon.spots.size():
		if c == _spot_cell(spot):
			return true
	return false


func _plans() -> Dictionary:
	## The team's searches from the drop spots, shared by its bots: [cell, kit] -> MoonPath.
	var key := "bot_moon_plans_%d" % rat.team
	if not m.has_meta(key):
		m.set_meta(key, {})
	return m.get_meta(key)


func _team_plan(from: Vector3i, kinds: Array[String]) -> MoonPath:
	var plans := _plans()
	var key := [from, ",".join(kinds)]
	if not plans.has(key):
		var p := MoonPath.new(m, rat.team)
		p.begin(from, kinds)
		plans[key] = p
	return plans[key]


func _search() -> void:
	var share: Array = m.get_meta("bot_moon_share", [-1.0, 0])
	if float(share[0]) != m.time:
		share = [m.time, Config.BOT_MOON_SLICE]
	share[1] = int(share[1]) - plan.advance(int(share[1]))
	m.set_meta("bot_moon_share", share)


func _give_up() -> void:
	_skip[uid] = m.time + Config.BOT_MOON_GIVE_UP
	_done()


func _done() -> void:
	_take(-1)
	b.retarget_t = 0.0


func _go(to: Vector3) -> void:
	## Walk there; a planned walking route to where the cheese used to be is
	## no use any more.
	var c := Vector3i(to.floor())
	if absi(c.x - _went.x) + absi(c.y - _went.y) + absi(c.z - _went.z) > 3:
		_went = c
		b.path.clear()
		b.planner.searching = false
		# a way round to one that landed far off (straight there is through every hill on the way, a block a second)
		# (not in an arena: its own ladders and stairs lead there, BotBrain._climbing)
		b.want_plan = m.home_field.is_empty() and _flat(rat.position, to) > Config.BOT_MOON_ROUTE
		b.plan_cd = 0.0
	b.target = to


func _near(to: Vector3, r: float) -> bool:
	return _flat(rat.position, to) < r and absf(rat.position.y - to.y) < 4.0


func _hold_still() -> bool:
	## Standing here on purpose: not stuck.
	b.stuck_t = 0.0
	b.stuck_count = 0
	return true


static func _flat(a: Vector3, c: Vector3) -> float:
	return Vector2(a.x - c.x, a.z - c.z).length()
