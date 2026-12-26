class_name BotBrain
extends RefCounted
## Bot AI for destructible terrain. There is no navmesh to rebuild: a bot
## reasons only about the handful of cells around its feet ("can I step
## there? do I need to dig, build a stair, or bridge a gap?") and tunnels
## axis-aligned toward its goal. Bots play by the same Match rules as humans.

const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
const SCRAP_REACH := 5            # how far a bot looks for scrap to mine on the side
const MOON_SCRAP_REACH := 16       # ...and while it is short of a part of its Moon Cheese kit
const SCRAP_ENOUGH := 40          # a bot this rich stops detouring for scrap

var m: Match
var rat: Rat
var rng := RandomNumberGenerator.new()

var mode := "seek"               # seek | home | scrap | defend | raid | tinker (Menagerie: fixing or upgrading a sentry) | moon (BotMoon)
var tinker_cell := Vector3i(-1, -1, -1)   # the sentry a colony bot is on its way to
var errand := ""                 # a teammate's Squeak Ping: "escort" (follow errand_rat) or "home" (guard the vault)
var errand_t := 0.0
var errand_rat := -1
var target := Vector3.ZERO
var target_cell := Vector3i(-1, -1, -1)
var _chase_rat := -1             # Capture the Cheese: the rat a "chase" is after
var _door_t := -100.0              # when it got to the other team's door, to meet the winning cheese there
var _door_off := -100.0            # waited there long enough: not again until then
var _guarding := false           # standing guard over our team's cheese on its gizmos (a "chase" is then after _chase_rat too)
var retarget_t := 0.0
var detour_t := 0.0
var detour_dir := Vector3i(1, 0, 0)
var use_x := true
var stuck_t := 0.0
var stuck_pos := Vector3.ZERO
var stuck_count := 0
var surface_t := 0.0              # in water and getting nowhere: seconds left to swim up
var climb_t := 0.0             # seconds left pillaring up (stuck: going over the top)
var jitter := 0.0
var final_run := false
var rest_t := 0.0
var last_carried := 0
var _bonked := 0                  # bonks taken so far (Rat.stats), as of the last look
var _losing := 0                  # ...in the fight it is in
var _hit_t := -100.0              # ...and when the last one came
var _beaten_t := 0.0              # it lost a fight: match time till it goes for a carrier or loose cheese again
var last_scrap := -1
var mined := 0                    # scrap dug since the last visit to a stash or base
var _bank_at := 0.0               # (looking for a stash nearby means searching ~700 cells: a few times a second is plenty)
var on_route := false             # carrying home (or climbing to a Moon Cheese) along an arena's walking route (Match.home_field)
var _up_to := Vector3i(-1, -1, -1)   # the cell _up_way leads to
var _up_off := {}                 # cells it is no short walk to _up_way from
var _up_end := NOWHERE           # the last cell of _up_way (the one with no next cell)
var _join_t := 0.0                # when it may next look for such a walk
var _up_next := Vector3.INF       # ...and the waypoint it gave last
var _far_scrap := Vector3.INF     # scrap across the map it is off to, for its Moon Cheese kit (INF: none)
var _going_up := false
var _up_look := 0.0               # when it next looks whether that way is worth it
var _up_way := {}                 # cell -> the next one, from our door up to _up_to (_route_up)
# a planned route (BotPath) round walls and traps: asked for when the simple
# way gets nowhere, or an enemy trap lies ahead
const NOWHERE := Vector3i(-1, -1, -1)
const ROUTE_LONG := 1.8          # ...unless that is this many times the straight way
const ROUTE_FAR := 30.0           # ...or this far off on the level
const ROUTE_ANY := 40.0           # ...a walk this short always beats digging (right under it, say)
const JOIN_REACH := 250           # cells looked through for a short walk on to that way
const ROUTE_UP := 4.0             # a Moon Cheese this far above or below it: take the arena's own ladders and stairs (_route_up)
const PATH_MODES := ["home", "raid", "seek", "scrap", "tinker", "moon"]
## Menagerie: the order a colony bot buys its tool upgrades in (the lowest tier first)
const MM_UPGRADE_ORDER := ["wrench_swing", "pump_speed", "pump_blast"]
const MM_SENTRY_ORDER := ["scrap_sentry", "stapler_sentry", "scrap_sentry", "glue_sentry"]   # (...and its sentries)
var _nest_cell := Vector3i(-1, -1, -1)     # the nest it is off to wreck today
var _nest_day := 0                          # the day it last wrecked one (or was knocked out trying)
var _sentry_spot := Vector3i(-1, -1, -1)   # where the sentry in its paws goes
var planner: BotPath
var moon: BotMoon                 # sending the Moon Cheese home with gizmos
var path: Array[Vector3i] = []
var path_i := 0
var path_mode := ""
var path_stuck := 0.0             # seconds without reaching the next cell of the route
var _straight_i := -1     # the waypoint a straight run across open ground is heading for (the grid zig-zag to it skipped)
var _straight_t := 0.0    # till it looks for a longer straight run again
const STRAIGHT_AHEAD := 10  # how many waypoints ahead a straight run may reach
var want_plan := false
var plan_cd := 0.0
var _prog_t := 0.0
var _prog_pos := Vector3.ZERO
var _dug_at := -9.0          # match time of the last dig swing (hard ground takes its time: that isn't being stuck)
var _dug := false                 # dug something since the last progress check (that's progress too)
var path_kinds: Array[String] = []   # how each cell of the route is reached ("" walking; spring, lay_spring, glide, tele)
var pref_gear := "jetpack"        # the gear it saves up for: half the bots fly a jetpack, half a Paper Airplane
var _spring_t := 0.0              # just bounced off a spring: steer onto the ledge, don't pillar
var _glide_t := 0.0               # gliding on purpose: wings open until it has landed
var _zip_rode := false            # hung on a clothesline this route step (let go: carry on from where it lands)
var _glide_dir := Vector3.ZERO


func _init(p_match: Match, p_rat: Rat, p_seed: int) -> void:
	m = p_match
	rat = p_rat
	rng.seed = p_seed
	jitter = rng.randf_range(0.0, 1000.0)
	stuck_pos = rat.position
	planner = BotPath.new(m, rat.team)
	moon = BotMoon.new(self)
	pref_gear = "glider" if rng.randf() < 0.5 else "jetpack"


func start_errand(kind: String, seconds: float, who: int) -> void:
	## Answer a teammate's ping: escort them, or head home to defend.
	errand = kind
	errand_t = seconds
	errand_rat = who
	retarget_t = 0.0


func think(dt: float) -> void:
	errand_t = maxf(0.0, errand_t - dt)
	rat.wish = Vector3.ZERO
	rat.jump_held = false
	rat.down_held = false
	_spring_t = maxf(0.0, _spring_t - dt)
	_wings(dt)
	if rat.stun > 0.0 or rat.knock > 0.0:
		return
	if rat.zip >= 0:
		_zip_rode = true   # riding a clothesline: hang on (Jump would let go) until it sets us down
		return
	if _glide_t > 0.0 and not rat.on_floor:
		_steer_glide()
		return
	if _dodge_meteor():
		return
	if m.setup_phase.active:
		_setup_build(dt)
		return
	rat.mats["dirt"] = maxi(int(rat.mats["dirt"]), Config.BOT_STAIR_DIRT)  # bots always have stair dirt
	_try_bonk()
	_count_bonks()
	_count_scrap()
	_bank_scrap()
	_shop()
	# skill knob: lower-skill bots pause to celebrate every pickup and deposit
	if rat.carried != last_carried:
		last_carried = rat.carried
		rest_t = float(m.settings.get("bot_rest", 0.0))
	if rest_t > 0.0 and _foe_within(Config.BOT_REST_ALONE):
		rest_t = 0.0   # (not in a fight: two bots passed one cheese to and fro for minutes, each resting on every grab)
	if rest_t > 0.0:
		rest_t -= dt
		return
	retarget_t -= dt
	if retarget_t <= 0.0:
		retarget_t = 0.8 + rng.randf() * 0.4
		_retarget()
	if mode == "chase" and (m.capture.on or _guarding):
		var prey := m.rat_by_id(_chase_rat)   # (Capture the Cheese, or guarding a delivery: whoever we went after)
		if prey != null:
			target = prey.position
	elif mode == "chase":
		var carrier: Variant = _pick_carrier()   # keep up with it between retargets
		if carrier != null:
			target = carrier
	if _tinker():
		return   # (at the sentry, working: stand still)
	_set_sentry()
	moon.foresee()
	if moon.work(dt):
		return   # (at the Moon Cheese, building: likewise)
	_track_stuck(dt)
	planner.team = rat.team
	planner.tick(dt)
	plan_cd -= dt
	if mode in PATH_MODES:
		_watch_progress(dt)
		_look_for_traps()
		if want_plan and plan_cd <= 0.0:
			_plan()
		if _follow_path(dt):
			return
	else:
		path.clear()
		want_plan = false
		planner.searching = false
		planner.done = true
	if climb_t > 0.0:
		# stuck: build straight up (a dirt pillar), then carry on from the top
		climb_t -= dt
		_vertical(rat.feet_cell(), 1.0)
		return
	if detour_t > 0.0:
		detour_t -= dt
		_step_level(detour_dir)
		return
	on_route = false
	if mode == "scrap" and _far_scrap != Vector3.INF:
		target = _far_scrap   # (not the waypoint of a tick ago)
	if not m.home_field.is_empty() and ((mode == "home" and not final_run) or _climbing()):
		var wp: Variant = _route_home() if mode == "home" else _route_up()
		if wp != null:
			target = wp
			on_route = true
	_navigate()


# ---------------------------------------------------------------- goals

func _retarget() -> void:
	_far_scrap = Vector3.INF
	target_cell = Vector3i(-1, -1, -1)
	_guarding = false
	if errand_t > 0.0 and rat.carried == 0 and not m.capture.carrying(rat):
		# a teammate pinged for help: stay close behind them, or guard home
		var who: Rat = m.rat_by_id(errand_rat) if errand == "escort" else null
		if errand == "escort" and who != null:
			mode = "defend"
			var back := Vector3(sin(who.yaw), 0.0, cos(who.yaw)) * 2.5
			target = who.position + back
			return
		if errand == "home":
			mode = "defend"
			target = MapGenerator.base_center(rat.team) + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
			return
		errand_t = 0.0
	if m.menagerie.on and rat.carried == 0:
		# Mechanical Menagerie, at night: chase down machines hauling cheese
		# off, else the nearest machine near the colony; then (day or night)
		# see to a sentry that wants repairing or upgrading; else stand guard
		var mm := m.menagerie
		var home := MapGenerator.base_center(0)
		if mm.night:
			var best: Variant = null
			var bd := 1e9
			for a in mm.autos:
				var d := a.position.distance_to(rat.position) - (40.0 if a.cheese > 0 else 0.0)
				if (a.cheese > 0 or a.position.distance_to(home) < 26.0) and d < bd:
					bd = d
					best = a.position
			if best != null:
				mode = "defend"
				target = best
				return
		var s := _sentry_to_tinker()
		if s != null:
			mode = "tinker"
			tinker_cell = s.cell
			target = _tinker_spot(s.cell)
			return
		if mm.night:
			mode = "defend"
			target = home + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
			return
		if _sentry_in_paws() != "" and _pick_sentry_spot():
			mode = "defend"
			target = Vector3(_sentry_spot) + Vector3(0.5, 0.0, 0.5)
			return
		if _pick_nest():
			mode = "seek"
			target = Vector3(target_cell) + Vector3(0.5, 0.0, 0.5)
			_walk_round()
			return
	if m.capture.on and not m.free_mode:
		_capture_retarget()
		return
	var enemy := 1 - rat.team
	if not m.free_mode and rat.carried == 0:
		# defend: someone is in our vault and we are close enough to matter
		for other in m.rats:
			if other.team == enemy and m.in_base(other, rat.team) and other.position.distance_to(rat.position) < 30.0 and m.cheese_in_vault(rat.team) > 0:
				mode = "defend"
				target = other.position
				return
	if not m.free_mode and rat.carried == 0 and _stop_the_winner():
		return
	# chase: an enemy hauling cheese close by (or a Wind-up Decoy - bots can't tell)
	if not m.free_mode and rat.carried == 0:
		var carrier: Variant = _pick_carrier()
		if carrier != null:
			mode = "chase"
			target = carrier
			return
	# a Moon Cheese: paws can't hold it, so send it home with gizmos
	if not m.free_mode and moon.pick():
		return
	if moon.needs_shop():
		_head_home()
		return
	if rat.carried == 0 and moon.needs_scrap():
		var bit: Variant = _scan_scrap(MOON_SCRAP_REACH, null)
		if bit == null:
			bit = _nearest_scrap(true)   # (some arenas keep theirs well away from the bases)
			if bit != null:
				_far_scrap = bit
		if bit != null:
			mode = "scrap"
			target = bit
			return
	# guard: our team's cheese is riding its gizmos home (Cheese Express, or a
	# Moon Cheese on its way): see it in, and bonk whoever comes for it
	if not m.free_mode and rat.carried == 0 and mode != "raid" and _guard_delivery():
		return
	# raid: when clearly behind, half the team goes for the enemy vault instead of digging -
	# unless someone has been standing guard in it for a while: then it's not worth it
	var behind := m.scores[enemy] - m.scores[rat.team]
	var far_behind := 40 if m.scrap_race else 2   # (a Scrap Race raid steals cheese: their scrap value)
	if not m.scrap_race and bold() and m.beats.last_trip(enemy):
		far_behind = 1   # (one trip from losing: take one back)
	var guarded := m.guard_t[enemy] >= Config.BOT_RAID_GUARDED
	if not m.free_mode and m.cheese_in_vault(enemy) > 0 and rat.carried < rat.capacity() and not guarded \
			and ((mode == "raid" and behind >= 0) or (behind >= far_behind and rat.id % 2 == 0 and rat.carried == 0)):
		mode = "raid"
		var ez := MapGenerator.base_zone(enemy)
		target = ez.position + Vector3(ez.size.x * 0.5, 0.0, ez.size.z * 0.5)
		_walk_round()
		return
	var cheese: Variant = _pick_cheese()
	var full := rat.carried >= rat.capacity()
	# (carrying already: only stop for one close by at about this level, never
	# a dig down into the caves or up into the furniture for it)
	var far := cheese == null or (cheese as Vector3).distance_to(rat.position) > 12.0 \
		or (rat.carried > 0 and absf((cheese as Vector3).y - rat.position.y) > 3.0)
	var hauling := m.scrap_race and rat.scrap_held >= Config.BOT_SCRAP_HAUL   # Scrap Race: time to bank it
	if (rat.carried > 0 and (full or far or mode == "raid")) or hauling:
		_head_home()
		return
	final_run = false
	var cheese_cell := target_cell
	var scrap: Variant = _pick_scrap(cheese)
	if scrap != null:
		mode = "scrap"
		target = scrap
		return
	target_cell = cheese_cell
	mode = "seek"
	if cheese != null:
		target = cheese
		return
	# nothing to fetch by paw (a Moon Cheese only moves by gizmo: BotMoon): mine scrap for the team instead, wherever it is
	if rat.carried == 0 and not m.unlimited():
		var ore: Variant = _nearest_scrap()
		if ore != null:
			mode = "scrap"
			target = ore
			return
	# (nothing at all: mill about our own side, never on the Moon Cheese pad in the middle)
	target = MapGenerator.approach_point(rat.team) + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))


func _walk_round() -> void:
	## A long way to go: plan the walk (straight there is through every hill
	## on the way, a block a second). Relaxed bots don't.
	if bold() and path.is_empty() and Vector2(target.x - rat.position.x, target.z - rat.position.z).length() > Config.BOT_WALK_ROUND:
		want_plan = true


func _head_home() -> void:
	## Carrying something home: to the gate in front of our base, then
	## straight onto the platform.
	mode = "home"
	var zone := MapGenerator.base_zone(rat.team)
	var gate := MapGenerator.approach_point(rat.team)
	# front edge of the platform: the first spot that counts as "home"
	var door := Vector3(clampf(gate.x, zone.position.x + 0.5, zone.end.x - 0.5), zone.position.y,
		clampf(gate.z, zone.position.z + 0.5, zone.end.z - 0.5))
	var flat := Vector2(rat.position.x - gate.x, rat.position.z - gate.z).length()
	var to_door := Vector2(rat.position.x - door.x, rat.position.z - door.z).length()
	if not final_run and flat < 1.5 and rat.position.y > MapGenerator.GROUND - 0.5:
		final_run = true
	elif final_run and to_door > (5.0 if rat.position.y < MapGenerator.GROUND - 1.5 else 12.0):
		final_run = false   # fell into a hole, or set off again since: to the gate first
	# (fallen in close to the door, e.g. a moat dug around the base: keep
	# heading for the door and build, jump or jet up out of it)
	target = door if final_run else gate


func _capture_retarget() -> void:
	## Capture the Cheese: every bot takes a role each retarget, from where
	## the two wheels are.
	##  - Carrying the enemy wheel: home (it scores on our pedestal).
	##  - Our wheel taken: Defense chases its carrier down; our wheel loose:
	##    the nearest go and touch it (it snaps home).
	##  - A teammate hauling theirs: the nearest go Escort (close enough to
	##    count for Team Haul, bonking chasers on the way).
	##  - Otherwise Offense goes for the enemy wheel (on its pedestal: a run at
	##    their base; loose: grab it), and Defense guards our pedestal.
	var cap := m.capture
	var enemy := 1 - rat.team
	var ours: CaptureSystem.Wheel = cap.wheels[rat.team]
	var theirs: CaptureSystem.Wheel = cap.wheels[enemy]
	if cap.carrying(rat):
		_head_home()
		return
	final_run = false
	var role := _capture_role()
	if ours.state == CaptureSystem.CARRIED:
		var thief := m.rat_by_id(ours.carrier)
		# (our carrier already home, waiting for our wheel: everyone goes to get it back)
		var waiting := theirs.state == CaptureSystem.CARRIED and m.rat_by_id(theirs.carrier) != null \
			and m.in_base(m.rat_by_id(theirs.carrier), rat.team)
		if thief != null and (role != "offense" or waiting or thief.position.distance_to(rat.position) < 20.0):
			mode = "chase"
			_chase_rat = thief.id
			target = thief.position
			return
	if ours.state == CaptureSystem.LOOSE and (role != "offense" or ours.pos.distance_to(rat.position) < 25.0):
		mode = "seek"
		target = ours.pos
		return
	if theirs.state == CaptureSystem.CARRIED:
		var mate := m.rat_by_id(theirs.carrier)
		if mate != null and role != "defense":
			# Escort: bonk anyone closing in on the carrier first...
			var chaser := _capture_foe_near(mate.position, Config.BOT_CTC_INTERCEPT)
			if chaser != null:
				mode = "chase"
				_chase_rat = chaser.id
				target = chaser.position
				return
			# ...else hug the carrier (just behind, a little to one side)
			mode = "defend"
			var back := Vector3(sin(mate.yaw), 0.0, cos(mate.yaw)) * 1.6
			var side := Vector3(-back.z, 0.0, back.x) * (0.6 if rat.id % 2 == 0 else -0.6)
			target = mate.position + back + side
			return
	if role == "defense":
		mode = "defend"
		var c := MapGenerator.base_center(rat.team)
		target = c + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		return
	# Offense: go and take their wheel
	if theirs.state == CaptureSystem.LOOSE:
		mode = "seek"
		target = theirs.pos
		return
	if theirs.state == CaptureSystem.HOME:
		var zone := MapGenerator.base_zone(enemy)
		# a guard on their pedestal: bonk it out of the way first (a stunned
		# guard can't snap the wheel back)
		var guard := _capture_foe_near(theirs.pos, Config.BOT_CTC_INTERCEPT * 0.6)
		if guard != null and guard.position.distance_to(rat.position) < 14.0:
			mode = "chase"
			_chase_rat = guard.id
			target = guard.position
			return
		if zone.grow(0.5).has_point(rat.position + Vector3(0, 0.3, 0)):
			mode = "defend"   # (in their base: straight at the pedestal)
		else:
			mode = "raid"
		target = CaptureSystem.home_spot(enemy) - Vector3(0, 1.0, 0)
		return
	mode = "defend"
	target = MapGenerator.base_center(rat.team)


func _capture_foe_near(p: Vector3, radius: float) -> Rat:
	## The nearest enemy on its feet within `radius` of p (not stunned).
	var best: Rat = null
	var bd := radius
	for o in m.rats:
		if o.team == rat.team or o.stun > 0.0 or o.knock > 0.0:
			continue
		var d := o.position.distance_to(p)
		if d < bd:
			bd = d
			best = o
	return best


func _capture_role() -> String:
	## About a third of the team (at least one, when there are three or more)
	## stays back on Defense; the rest play Offense (and Escort a carrier).
	var mates: Array[int] = []
	for o in m.rats:
		if o.team == rat.team and o.is_bot:
			mates.append(o.id)
	mates.sort()
	var i := mates.find(rat.id)
	var n := mates.size()
	var defenders := 0 if n < 3 else maxi(1, n / 3)
	return "defense" if i >= n - defenders else "offense"


var _build_t := 0.0
var _builds := 0
var _waypoint := Vector3.INF


func _setup_build(dt: float) -> void:
	## The Setup Phase: roam our own half laying highways, with a conveyor
	## pointing home every so often and the odd spring beside the road; and
	## bonk any enemy Scout that gets across.
	_try_bonk()
	var flat := Vector2(rat.position.x - _waypoint.x, rat.position.z - _waypoint.z).length() if _waypoint != Vector3.INF else 0.0
	if _waypoint == Vector3.INF or flat < 2.0 or stuck_t > 4.0:
		_waypoint = _setup_waypoint()
		stuck_t = 0.0
	mode = "seek"
	target = _waypoint
	_track_stuck(dt)
	if detour_t > 0.0:
		detour_t -= dt
		_step_level(detour_dir)
	else:
		_navigate()
	_build_t -= dt
	if _build_t > 0.0 or not rat.on_floor:
		return
	_build_t = Config.SETUP_BOT_BUILD_EVERY * rng.randf_range(0.7, 1.3)
	_builds += 1
	var dir := Vector3(rat.wish.x, 0, rat.wish.z)
	if dir.length() < 0.1:
		dir = Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	dir = dir.normalized()
	var kind := "conveyor" if _builds % 4 == 0 else ("spring" if _builds % 7 == 0 else "highway")
	if int(rat.gadgets.get(kind, 0)) <= 0:
		kind = "highway"
	if int(rat.gadgets.get(kind, 0)) <= 0:
		return
	var under := rat.feet_cell() + Vector3i(0, -1, 0)
	match kind:
		"highway":
			m.try_place_gadget(rat, under, "highway", dir, -1.0, true)
		"conveyor":
			var zone := MapGenerator.base_zone(rat.team)
			var home := zone.position + zone.size * 0.5 - rat.position
			home.y = 0.0
			m.try_place_gadget(rat, rat.feet_cell(), "conveyor", home.normalized())   # (a belt on the floor here, that helps carry cheese home)
		"spring":
			var side := Vector3(-dir.z, 0, dir.x) * (2.0 if rng.randf() < 0.5 else -2.0)
			m.try_place_gadget(rat, rat.feet_cell() + Vector3i(roundi(side.x), 0, roundi(side.z)), "spring")


func _setup_waypoint() -> Vector3:
	## A spot on our own half, between our base and the wall.
	var lo := MapGenerator.BASE_MIN + MapGenerator.BASE_SIZE + 2
	var hi := MapGenerator.HALF - 5
	var x := rng.randi_range(lo, hi)
	if rat.team == 1:
		x = VoxelWorld.SX - 1 - x
	var z := rng.randi_range(8, VoxelWorld.SZ - 9)
	return Vector3(x + 0.5, m.meteors.surface(x, z), z + 0.5)


func _dodge_meteor() -> bool:
	## A meteor ring under or near us: run out of it (bots see the warning too).
	for mt in m.meteors.list:
		var away := rat.position - mt.target
		away.y = 0.0
		if away.length() < Config.METEOR_RADIUS + 2.5 and absf(rat.position.y - mt.target.y) < Config.METEOR_RADIUS + 2.0:
			rat.wish = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
			if rat.on_floor and rng.randf() < 0.05:
				rat.jump_pressed = true
			return true
	for p in m.cats.list:
		if p.slammed:
			continue
		var out := rat.position - p.target
		out.y = 0.0
		if out.length() < Config.CAT_RADIUS + 2.0 and absf(rat.position.y - p.target.y) < 3.0:
			rat.wish = out.normalized() if out.length() > 0.1 else Vector3(0, 0, 1)   # out from under the shadow
			return true
	return false


func _pick_carrier() -> Variant:
	## The nearest enemy carrying cheese within Config.WINDUP_CHASE, at about
	## our height (no chasing someone across a cliff). The other team's
	## wind-ups count: to a bot they look just the same.
	if m.time < _beaten_t:
		return null
	var best: Variant = null
	var best_d := Config.WINDUP_CHASE
	var spots: Array[Vector3] = []
	var thief: Variant = null
	var thief_d := Config.BOT_THIEF_CHASE if bold() and not moon.on_job() and not m.capture.on else 0.0
	for other in m.rats:
		if other.team != rat.team and (other.carried > 0 or m.capture.carrying(other)):
			spots.append(other.position)
			var away := other.position.distance_to(rat.position)
			if away < thief_d and _on_our_half(other.position):
				thief_d = away
				thief = other.position
	for w in m.windup.walkers:
		if w.team != rat.team:
			spots.append(w.body.position)
	for p in spots:
		var d := p.distance_to(rat.position)
		if d < best_d and absf(p.y - rat.position.y) < 3.0:
			best_d = d
			best = p
	return best if best != null else thief   # (one leaving our half with cheese: worth a longer run)


func _on_our_half(p: Vector3) -> bool:
	return p.distance_to(MapGenerator.base_center(rat.team)) < p.distance_to(MapGenerator.base_center(1 - rat.team))


func delivery() -> Match.Pickup:
	## The nearest cheese of ours that is riding gizmos home (in Express
	## State, credited to our team) within Config.BOT_GUARD_RANGE, or null.
	var best: Match.Pickup = null
	var best_d := Config.BOT_GUARD_RANGE
	for p in m.pickups:
		if not p.express or p.express_team != rat.team or CheeseExpress.stalled(p):
			continue   # (a stranded one is no delivery: _pick_cheese fetches it)
		var d := p.pos.distance_to(rat.position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _foe_within(dist: float) -> bool:
	for o in m.rats:
		if o.team != rat.team and o.position.distance_squared_to(rat.position) < dist * dist:
			return true
	return false


func bold() -> bool:
	## Normal and Sharp bots fight for the drop and run down the winning cheese.
	## Relaxed ones leave that to you.
	return float(m.settings.get("bot_rest", 0.0)) < Config.BOT_RELAXED_REST


func _stop_the_winner() -> bool:
	## The other team is carrying the winning cheese home: run them down when
	## they're near, else be at their door first (they haul at half speed).
	var enemy := 1 - rat.team
	var w := m.rat_by_id(m.beats.runner[enemy]) if m.beats.runner[enemy] >= 0 else null
	if w == null or not bold() or m.time < _beaten_t:
		return false
	if w.position.distance_to(rat.position) < Config.BOT_STOP_NEAR and absf(w.position.y - rat.position.y) < 4.0:
		_guarding = true   # (a chase after this one rat)
		mode = "chase"
		_chase_rat = w.id
		target = w.position
		return true
	if m.time < _door_off:
		return false
	var door := MapGenerator.approach_point(enemy)
	var mine := Vector2(rat.position.x - door.x, rat.position.z - door.z).length() / maxf(rat.move_speed(), 1.0)
	var theirs := Vector2(w.position.x - door.x, w.position.z - door.z).length() / maxf(w.move_speed(), 1.0)
	if mine > theirs:
		return false   # (too late)
	if mine > 0.4:
		_door_t = m.time
		mode = "raid"
		target = door
		_walk_round()
		return true
	# there first: hold the door, but not all day (they may never come)
	if m.time - _door_t > Config.BOT_DOOR_WAIT:
		_door_off = m.time + Config.BOT_DOOR_OFF
		return false
	mode = "defend"
	target = door
	return true


func _guard_delivery() -> bool:
	## Stand guard over our team's cheese on its gizmos: two bots in three
	## (the rest keep fetching and mining), and anyone right beside it. Bonk
	## an enemy who comes near it; else keep a couple of blocks off (never on
	## the belt: a paw on the cheese would end its Express run).
	var p := delivery()
	if p == null:
		return false
	if rat.id % 3 == 0 and p.pos.distance_to(rat.position) > 8.0:
		return false
	_guarding = true
	var foe: Rat = null
	var foe_d := Config.BOT_GUARD_FOE
	for other in m.rats:
		if other.team == rat.team or other.stun > 0.0:
			continue
		var d := other.position.distance_to(p.pos)
		if d < foe_d and other.position.distance_to(rat.position) < Config.BOT_GUARD_RANGE:
			foe_d = d
			foe = other
	if foe != null:
		mode = "chase"
		_chase_rat = foe.id
		target = foe.position
		return true
	mode = "defend"
	var side := Vector3(p.vel.z, 0.0, -p.vel.x)   # beside its path, not in it
	if side.length() < 0.2:
		side = rat.position - p.pos
		side.y = 0.0
	if side.length() < 0.2:
		side = Vector3(1, 0, 0)
	if side.dot(rat.position - p.pos) < 0.0:
		side = -side
	target = p.pos + side.normalized() * Config.BOT_GUARD_STANDOFF
	if absf(target.y - rat.position.y) > Config.BOT_GUARD_STEP:
		target.y = rat.position.y   # (on a pin or a fan stream overhead, or in a tunnel below: no pillar, no shaft)
	return true


func _pick_cheese() -> Variant:
	var best: Variant = null
	var best_cost := INF
	for p in m.pickups:
		if m.time < _beaten_t:
			break
		if p.kind != "cheese" or (p.lock_id == rat.id and p.lock_t > 0.0):
			continue
		if p.express and p.express_team == rat.team and not CheeseExpress.stalled(p):
			continue   # (our own delivery, riding its gizmos: hands off; a stranded one is fetched by paw)
		var d := p.pos.distance_to(rat.position)
		if d < 22.0 and d < best_cost:
			best_cost = d
			best = p.pos
	if best != null:
		return best
	var spots: Array[Vector3i] = []
	spots.assign(m.world.cheese_cells.keys())
	for c: Vector3i in m.decoys:
		if int(m.decoys[c]) != rat.team:
			spots.append(c)      # the other team's Cheese Decoys look like cheese to us too
	for c: Vector3i in spots:
		if c.y <= m.extras.lava_level:
			continue   # (Lava Rise: under the lava now)
		var p2 := Vector3(c) + Vector3(0.5, 0.0, 0.5)
		# per-bot preference noise so teammates spread over different deposits
		var noise := fmod(absf(float(c.x * 31 + c.y * 17 + c.z * 13) + jitter), 9.0)
		var cost := p2.distance_to(rat.position) + noise + absf(p2.y - rat.position.y) * 0.5
		if cost < best_cost and not m.bot_spares(c, rat.team):
			best_cost = cost
			best = p2
			target_cell = c
	return best


func cheese_runner() -> bool:
	## Scrap Race: one bot in three keeps fetching cheese (it raises the
	## team's scrap value); the rest mine scrap.
	return rat.id % 3 == 0


func _pick_scrap(cheese: Variant) -> Variant:
	## Scrap close by, when we aren't hauling cheese: worth a short detour.
	## In a Scrap Race (miners): the main job - the nearest scrap anywhere.
	## Sets target_cell to the block to mine.
	if m.scrap_race and not cheese_runner():
		if rat.carried > 0:
			return null
		var near_cheese: Variant = cheese if cheese != null and (cheese as Vector3).distance_to(rat.position) < 6.0 else null
		var local: Variant = _scan_scrap(8, near_cheese)
		return local if local != null or near_cheese != null else _nearest_scrap()
	if m.unlimited() or rat.carried > 0 or rat.scrap >= _scrap_enough():
		return null
	return _scan_scrap(SCRAP_REACH, cheese)


func _scrap_enough() -> int:
	## A bot this rich stops detouring for scrap. A colony bot wants enough
	## for the next tier of its tools (and its reserve) as well.
	if m.menagerie.on:
		var want := _sentry_to_buy()
		if want == "":
			want = _next_upgrade()
		if want != "":
			return maxi(SCRAP_ENOUGH, m.price(rat, want) + Config.BOT_MM_RESERVE)
	return SCRAP_ENOUGH


func _nearest_scrap(in_open := false) -> Variant:
	## Anywhere on the map (Match keeps an index of scrap blocks). `in_open`:
	## only a block with a bare face, no tunnelling for it.
	var best: Variant = null
	var best_cost := INF
	for c: Vector3i in m.scrap_cells:
		if c.y <= m.extras.lava_level:
			continue
		if absf(c.x + 0.5 - rat.position.x) >= best_cost or absf(c.z + 0.5 - rat.position.z) >= best_cost:
			continue   # (too far already: nearly all of them, once one is found)
		var p := Vector3(c) + Vector3(0.5, 0.0, 0.5)
		var noise := fmod(absf(float(c.x * 31 + c.y * 17 + c.z * 13) + jitter), 9.0)
		var cost := p.distance_to(rat.position) + noise + absf(p.y - rat.position.y) * (2.5 if in_open else 0.5)   # (up on a shelf it means a long climb)
		if cost < best_cost and not (in_open and _buried(c)) and not m.bot_spares(c, rat.team):
			best_cost = cost
			best = p
			target_cell = c
	return best


func _buried(c: Vector3i) -> bool:
	## No bare face; on an arena, none a rat can walk up to.
	for d: Vector3i in [UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		if not m.world.solid_for_at(c + d, rat.team) and (m.home_field.is_empty() or _route_field(c + d) > 0):
			return false
	return true


func _scan_scrap(reach: int, cheese: Variant) -> Variant:
	var f := rat.feet_cell()
	var best: Variant = null
	var best_d := reach + 0.5
	if cheese != null:
		best_d = minf(best_d, (cheese as Vector3).distance_to(rat.position))   # cheese right there comes first
	for dy in range(-2, 4):
		for dz in range(-reach, reach + 1):
			if not m.world.row_has(f + Vector3i(-reach, dy, dz), 2 * reach + 1, Blocks.SCRAP):
				continue
			for dx in range(-reach, reach + 1):
				var c := f + Vector3i(dx, dy, dz)
				if m.world.get_cell(c) != Blocks.SCRAP:
					continue
				var p := Vector3(c) + Vector3(0.5, 0.0, 0.5)
				var d := p.distance_to(rat.position)
				if d < best_d and not m.bot_spares(c, rat.team):
					best_d = d
					best = p
					target_cell = c
	return best


func _count_scrap() -> void:
	## Scrap that came in since last time was mined (spending only lowers it).
	if last_scrap >= 0 and rat.scrap > last_scrap:
		mined += rat.scrap - last_scrap
	last_scrap = rat.scrap


func _bank_scrap() -> void:
	## At base or beside a team stash: half of what we mined goes to the team.
	if mined < 2 or m.scrap_race:
		return   # (in a Scrap Race it all goes on the scoreboard instead)
	if m.time < _bank_at:
		return
	_bank_at = m.time + 0.3 + 0.02 * float(rat.id % 5)   # (spread out, so the bots don't all look on the same tick)
	if not m.can_use_stash(rat):
		return
	var put := mini(mined / 2, rat.scrap)
	mined = 0
	if put > 0 and m.stash_move(rat, "scrap", put) == "":
		last_scrap = rat.scrap


func _shop() -> void:
	## Bots buy gear too: a jetpack, once they can afford it at base. Colony
	## bots (Menagerie) also buy their own tool upgrades, one tier at a time,
	## out of their own pocket - the shared pool is left to the players.
	if m.free_mode or not m.can_shop(rat):
		return
	var want_moon := moon.wants()
	if want_moon != "" and moon.buy(want_moon):
		last_scrap = rat.scrap   # (anything left of what it drew from the pool wasn't mined)
		return
	if want_moon == "" and rat.gear == "" and rat.scrap >= m.price(rat, pref_gear):
		m.try_buy(rat, pref_gear)
		return
	# a couple of springs to bounce up cliffs with (never out of a Scrap
	# Race's points or a colony's tool money, and only once the gear is paid for)
	if rat.gear != "" and not m.scrap_race and not m.menagerie.on and int(rat.gadgets.get("spring", 0)) < Config.BOT_SPRINGS \
			and rat.scrap >= m.price(rat, "spring") + Config.BOT_SPRING_RESERVE:
		m.try_buy(rat, "spring")
	if m.menagerie.on:
		var sentry := _sentry_to_buy()
		if sentry != "":
			if _purse() >= m.price(rat, sentry) + Config.BOT_MM_RESERVE:
				m.try_buy(rat, sentry)
			return   # (a sentry first, then tools)
		var want := _next_upgrade()
		if want != "" and rat.scrap >= m.price(rat, want) + Config.BOT_MM_RESERVE:
			m.try_buy(rat, want)


func _next_upgrade() -> String:
	## The tool upgrade a colony bot buys next: its lowest tier, in
	## MM_UPGRADE_ORDER; "" once everything is at the top tier.
	var best := ""
	var bt := ClassDefs.UPGRADE_TIERS
	for id: String in MM_UPGRADE_ORDER:
		if rat.up(id) < bt:
			bt = rat.up(id)
			best = id
	return best


# ---------------------------------------------------------------- Menagerie: nests by day, and sentries of their own

func _pick_nest() -> bool:
	## By day every other colony bot (not a Relaxed one) goes and wrecks the nearest nest,
	## one a day. Knocked out over it, it leaves it till tomorrow. Sets target_cell.
	var mm := m.menagerie
	if _nest_cell.y >= 0 and (not mm.nests.has(_nest_cell) or mm.downed.has(rat.id) or rat.mm_grace > 0.0):
		_nest_cell = Vector3i(-1, -1, -1)
		_nest_day = mm.day
	if not bold() or _nest_day == mm.day or mm.nests.is_empty() or mm.phase_t < Config.BOT_MM_NEST_TIME:
		return false
	var nth := 0
	for b in m.bots:
		if b == self:
			break
		nth += 1
	if nth % 2 != 0:
		return false
	if _nest_cell.y < 0:
		var bd := INF
		for c: Vector3i in mm.nests:
			var d := Vector3(c).distance_to(rat.position)
			if d < bd:
				bd = d
				_nest_cell = c
	target_cell = _nest_cell
	return true


func _purse() -> int:
	## What it may spend: its own scrap, and the pool above what it leaves the players.
	return rat.scrap + maxi(0, int(m.team_bank[0].get("scrap", 0)) - Config.BOT_MM_POOL_KEEP)


func _sentry_in_paws() -> String:
	for id: String in MM_SENTRY_ORDER:
		if int(rat.gadgets.get(id, 0)) > 0:
			return id
	return ""


func _sentry_to_buy() -> String:
	## The colony should have one sentry on day 1 and one more each day, up to
	## BOT_MM_SENTRIES (yours count): the kind of the next one, or "".
	var mm := m.menagerie
	var have := mm.sentries.size()
	for b in m.bots:
		if b._sentry_in_paws() != "":
			have += 1
	if not bold() or have >= mini(mm.day, Config.BOT_MM_SENTRIES):
		return ""
	return String(MM_SENTRY_ORDER[have % MM_SENTRY_ORDER.size()])


func _pick_sentry_spot() -> bool:
	## Open floor a few blocks out from the vault, on the side the machines come from.
	if _sentry_spot.y >= 0 and m.world.get_cell(_sentry_spot) == Blocks.AIR:
		return true
	var mm := m.menagerie
	var home := MapGenerator.base_center(0)
	for attempt in 24:
		var gate := Vector3(mm.gates[(mm.sentries.size() + attempt) % mm.gates.size()]) if not mm.gates.is_empty() else MapGenerator.approach_point(0)
		var out := (gate - home) * Vector3(1, 0, 1)
		var at := home + out.normalized().rotated(Vector3.UP, rng.randf_range(-0.35, 0.35)) * rng.randf_range(6.5, 9.5)
		var c := Vector3i(floori(at.x), 0, floori(at.z))
		c.y = m.world.surface_y(c.x, c.z)
		if absi(c.y - MapGenerator.GROUND) > 3 or _near_sentry(c) or m.world.get_cell(c) != Blocks.AIR or not _solid(c + DOWN):
			continue
		_sentry_spot = c
		return true
	return false


func _near_sentry(c: Vector3i) -> bool:
	for o: Vector3i in m.menagerie.sentries:
		if Vector3(o - c).length() < 3.0:
			return true
	return false


func _set_sentry() -> void:
	## At the spot: put the sentry down.
	if _sentry_spot.y < 0 or m.menagerie.night or (Vector3(_sentry_spot) + Vector3(0.5, 0.0, 0.5)).distance_to(rat.position) > 3.0:
		return
	var id := _sentry_in_paws()
	if id != "" and _sentry_spot != rat.feet_cell():
		m.try_place_gadget(rat, _sentry_spot, id)
	_sentry_spot = Vector3i(-1, -1, -1)
	retarget_t = 0.0


# ---------------------------------------------------------------- Menagerie: tinkering with sentries

func _sentry_to_tinker() -> MenagerieSystem.Sentry:
	## The nearest colony sentry this bot can do something for: a wrecked
	## one first, then a damaged one, then one it can afford to upgrade.
	var best: MenagerieSystem.Sentry = null
	var best_cost := INF
	for s: MenagerieSystem.Sentry in m.menagerie.sentries.values():
		if not _needs_tinker(s):
			continue
		var cost := Vector3(s.cell).distance_to(rat.position) - (60.0 if s.hp <= 0.0 else (20.0 if s.hp < Config.MM_SENTRY_HP - 0.5 else 0.0))
		if cost < best_cost:
			best_cost = cost
			best = s
	return best


func _needs_tinker(s: MenagerieSystem.Sentry) -> bool:
	## Repairs come out of the bot's own scrap (1 a whack). An upgrade is
	## paid like a player's - own scrap first, then the colony pool - but a
	## bot never draws the pool below BOT_MM_POOL_KEEP: that scrap is the
	## players' to spend.
	if s.hp < Config.MM_SENTRY_HP - 0.5:
		return rat.scrap >= 1 or m.unlimited()
	if s.tier >= 3:
		return false
	if m.unlimited():
		return true
	var cost: int = Config.MM_UPGRADE[s.tier]
	var pool := int(m.team_bank[0].get("scrap", 0))
	return rat.scrap + maxi(0, pool - Config.BOT_MM_POOL_KEEP) >= cost


func _tinker_spot(cell: Vector3i) -> Vector3:
	## Where to stand to work on a sentry: the open cell beside it nearest us
	## (the sentry itself is a block), or just in front of it.
	var best := Vector3(cell) + Vector3(0.5, 0.0, 1.5)
	var bd := INF
	for dir: Vector3i in BotPath.DIRS:
		for dy in [0, -1, 1]:
			var c := cell + dir + Vector3i(0, dy, 0)
			if _solid(c) or _solid(c + UP) or not _solid(c + DOWN):
				continue
			var p := Vector3(c) + Vector3(0.5, 0.0, 0.5)
			var d := p.distance_to(rat.position)
			if d < bd:
				bd = d
				best = p
	return best


func _tinker() -> bool:
	## On the way to a sentry: once it is in reach and in sight, face it and
	## work the wrench (repair, or upgrade). true while the bot is working,
	## so it stands still; false to keep walking (or when the job is done).
	if mode != "tinker":
		return false
	var mm := m.menagerie
	var s: MenagerieSystem.Sentry = mm.sentries.get(tinker_cell)
	if s == null or not _needs_tinker(s):
		mode = "seek"
		retarget_t = 0.0   # (done, or someone else got there first: find the next thing to do)
		return false
	var centre := Vector3(s.cell) + Vector3(0.5, 0.5, 0.5)
	var to := centre - rat.eye()
	if to.length() > 2.6 or mm._sentry_in_front(rat, to.normalized()) != s:
		return false   # (out of reach or sight, or another one is nearer: the wrench would go to that)
	_face(to)
	if float(mm.tool_cd.get(rat.id, 0.0)) <= 0.0 and rat.stun <= 0.0:
		mm.use_wrench(rat, to.normalized(), true)
	return true


func _jet_if_needed(dy: float) -> void:
	## Fire the jetpack when the way on is well above us.
	if rat.gear == "jetpack" and rat.gear_cd <= 0.0 and dy > 1.4:
		rat.gear_pressed = true


func _count_bonks() -> void:
	## Bonked three times in one fight: it lost. It leaves them to it for a while (two
	## bots bonked one cheese to and fro, or fought over the middle, for a minute and more).
	var now := int(rat.stats.get("bonked", 0))
	if now == _bonked:
		return
	_bonked = now
	_losing = _losing + 1 if m.time - _hit_t < Config.BOT_FIGHT_GAP else 1
	_hit_t = m.time
	if _losing < Config.BOT_FIGHT_LOST:
		return
	_losing = 0
	_beaten_t = m.time + Config.BOT_FIGHT_OFF
	retarget_t = 0.0
	moon.leave_middle()


func _try_bonk() -> void:
	if rat.bonk_cd > 0.0:
		return
	for other in m.rats:
		if other.team != rat.team and other.center().distance_to(rat.center()) < 1.9:
			if m.try_bonk(rat, other):
				return
	for w in m.windup.walkers:
		if w.team != rat.team and w.body.center().distance_to(rat.center()) < 1.9:
			m.windup.try_bonk(rat, w)     # it looked like a carrier...
			return


# ---------------------------------------------------------------- movement

func _navigate() -> void:
	var c := rat.feet_cell()
	var d := target - rat.position
	if rat.in_water:
		rat.jump_held = d.y > -0.5
		if stuck_t > 2.0 and rat.position.distance_to(stuck_pos) < 0.8:
			surface_t = 4.0
		if surface_t > 0.0:
			rat.jump_held = true     # (getting nowhere down there: surface and climb out onto the bank)
			rat.jump_pressed = true
	if rat.on_ladder:
		rat.jump_held = d.y > (0.05 if on_route else 0.4)   # (right to the ladder's top: any lower and it hangs there)
		rat.down_held = d.y < -0.4
	# cheese (or scrap) block within paw's reach: mine it
	var goal := m.world.get_cell(target_cell) if target_cell.y >= 0 else Blocks.AIR
	if (mode == "seek" or mode == "scrap") and (goal == Blocks.CHEESE or goal == Blocks.SCRAP or Blocks.is_decoy(goal)):
		var to_cheese := Vector3(target_cell) + Vector3(0.5, 0.5, 0.5) - rat.eye()
		if to_cheese.length() < 2.1:
			# only when nothing is in between; otherwise walk (and dig) toward it like anyone else
			var seen := m.world.raycast(rat.eye(), to_cheese, to_cheese.length() + 0.5)
			if not seen.is_empty() and Vector3i(seen["cell"]) == target_cell:
				_face(to_cheese)
				if m.try_dig(rat, target_cell):
					_dug = true
					_dug_at = m.time
				return
	var ax := absf(d.x)
	var az := absf(d.z)
	# close underneath (or on top of) the goal: go straight up or down
	if mode == "home" or (ax < 3.0 and az < 3.0):
		_jet_if_needed(d.y)
	if (ax < 0.45 and az < 0.45) or (d.y > 0.6 and ax < 2.5 and az < 2.5 and mode == "home" and not on_route):
		_vertical(c, d.y)
		return
	# stay on one axis until it is used up: keeps tunnels straight
	if use_x and ax < 0.45:
		use_x = false
	elif not use_x and az < 0.45:
		use_x = true
	var dir := Vector3i(1 if d.x > 0.0 else -1, 0, 0) if use_x else Vector3i(0, 0, 1 if d.z > 0.0 else -1)
	if d.y > 0.6:
		_step_up(c, dir)
	elif d.y < -0.6:
		_step_down(c, dir)
	else:
		_step_level(dir)


func _route_field(c: Vector3i) -> int:
	## Steps from c to our own door along the arena's walking routes (0: off
	## them).
	return m.home_field[Arenas._idx(_turned(c))] if VoxelWorld.in_bounds(c) else 0


func _route_home() -> Variant:
	## The next waypoint home along the arena's routes. null when off the
	## routes (dug into new ground): then it digs straight home.
	return _along(_step_home)


func _climbing() -> bool:
	## On the way to a Moon Cheese well above or below it, by the arena's own
	## ladders, stairs and shafts: from the first look until it is there (or that is off).
	var off := target - rat.position
	if (mode != "moon" and not (mode == "scrap" and _far_scrap != Vector3.INF)) or (absf(off.y) < 1.6 and rat.on_floor and Vector2(off.x, off.z).length() < 4.0):   # (not on the ladder's last rungs: it would step off and fall)
		_going_up = false
	elif (absf(off.y) > ROUTE_UP or Vector2(off.x, off.z).length() > ROUTE_FAR) and not _going_up and m.time >= _up_look:
		_up_look = m.time + 1.5
		var steps := _steps_up()
		_going_up = steps > 0 and steps < maxf(ROUTE_ANY, (absf(off.x) + absf(off.y) + absf(off.z)) * ROUTE_LONG)
	return _going_up


func _steps_up() -> int:
	## How long the walk _route_up() leads it on is (0: there is none).
	_find_way_up()
	var c := _route_cell()
	var n := 0
	if c.y < 0:
		return 0
	_join_way(c)
	while not _up_way.has(c):
		c = _step_out(c)
		if c.y < 0:
			return 0
		n += 1
	while _up_way.has(c):
		c = _up_way[c]
		n += 1
	return n


func _find_way_up() -> void:
	var goal := Vector3i(target.floor())
	if absi(goal.x - _up_to.x) + absi(goal.y - _up_to.y) + absi(goal.z - _up_to.z) > 3:
		_up_to = goal
		_up_way = _way_up(goal)
		_up_off = {}


func _route_up() -> Variant:
	## The next waypoint to `target`, well above or below: along the walk out there
	## from our door. Off that way it heads for home until it joins it.
	## null when there is no such way.
	_find_way_up()
	if _up_way.is_empty():
		return null
	_join_way(_route_cell())
	var wp: Variant = _along(_step_out)
	if wp == null and not rat.on_floor and _up_next != Vector3.INF:
		return _up_next   # (in the air between two cells, off a ladder's top say: carry on over)
	_up_next = wp if wp != null else Vector3.INF
	return wp


func _step_out(c: Vector3i) -> Vector3i:
	## The next cell from c to the Moon Cheese: along _up_way, or home until
	## they meet.
	if c == _up_end:
		return NOWHERE   # (there)
	return _up_way[c] if _up_way.has(c) else _step_home(c)


func _join_way(from: Vector3i) -> void:
	## Off _up_way (fallen off a ladder, say): add a short walk from `from` on
	## to it, or straight to its end by some other ladder, if the JOIN_REACH cells
	## likeliest to lead there turn one up. It looks once a second at most, and
	## notes in _up_off where there is none.
	if _up_way.is_empty() or _up_way.has(from) or from == _up_end or from.y < 0 or _up_off.has(from) or m.time < _join_t:
		return
	if float(m.get_meta("bot_join_t", -1.0)) == m.time:
		return   # (one bot a tick: each look takes several milliseconds)
	m.set_meta("bot_join_t", m.time)
	_join_t = m.time + 1.0
	var came := {from: from}
	var steps := {from: 0}
	var heap: Array = []
	BotPath._push(heap, [0.0, 0, from])
	var seen := 0
	while not heap.is_empty() and seen < JOIN_REACH:
		var c: Vector3i = BotPath._pop(heap)[2]
		seen += 1
		for dir: Vector3i in Arenas.DIRS:
			var n := Arenas._move(m.world, c, dir)
			if n.y < 0 or came.has(n):
				continue
			came[n] = c
			steps[n] = int(steps[c]) + 1
			if _up_way.has(n) or n == _up_end:
				while n != from:
					_up_way[came[n]] = n
					n = came[n]
				return
			var to_go := absi(n.x - _up_end.x) + absi(n.y - _up_end.y) + absi(n.z - _up_end.z)
			BotPath._push(heap, [float(int(steps[n]) + to_go), came.size(), n])
	_up_off[from] = true
	if heap.is_empty():
		for c: Vector3i in came:
			_up_off[c] = true   # (nowhere it can get to from here leads there)


func _way_up(goal: Vector3i) -> Dictionary:
	## Cell -> next cell, from our door out to `goal` (Match.out_field, followed
	## back from the goal). Empty when a rat can't walk there and home again.
	var way := {}
	var cur := goal
	# (a landing worked out a hair low is in the floor; it may lie on a belt, or
	# be a little in the air; scrap is a block, with the way there beside it)
	for d: Vector3i in [Vector3i.ZERO, UP, DOWN, DOWN * 2, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		cur = goal + d
		if _route_field(cur) > 0:
			break
	_up_end = cur
	if _route_field(cur) == 0:
		return way
	while true:
		var before := _cell_before(cur)
		if before == cur or before.y < 0:
			break
		way[before] = cur
		cur = before
	return way


func _cell_before(c: Vector3i) -> Vector3i:
	## The cell before c on the walk out from our door (the door: itself).
	var e := m.out_field[Arenas._idx(_turned(c))] - 1
	if e < 0:
		return NOWHERE
	return _turned(Vector3i(e % VoxelWorld.SX, e / (VoxelWorld.SX * VoxelWorld.SZ), (e / VoxelWorld.SX) % VoxelWorld.SZ))


func _turned(c: Vector3i) -> Vector3i:
	## A cell as the arena's walking fields have it: they are team 0's, and
	## team 1 reads them turned round, as the arena is the same both ways.
	return c if rat.team == 0 else Vector3i(VoxelWorld.SX - 1 - c.x, c.y, VoxelWorld.SZ - 1 - c.z)


func _step_home(c: Vector3i) -> Vector3i:
	## The next cell home from c along the arena's routes (NOWHERE: none).
	var best := NOWHERE
	var bd := _route_field(c)
	for dir: Vector3i in Arenas.DIRS:
		var n := Arenas._move(m.world, c, dir)
		if n.y >= 0:
			var f := _route_field(n)
			if f > 0 and f < bd:
				bd = f
				best = n
	return best


func _route_cell() -> Vector3i:
	## The cell of the arena's walking routes it is in (NOWHERE: off them): its
	## feet's, the one below (mid-hop), or, standing on a block's edge with its
	## middle out over the side, that block's.
	var c := rat.feet_cell()
	for q: Vector3i in [c, c + DOWN]:
		if _route_field(q) > 0:
			return q
	if rat.on_floor:
		for dir: Vector3i in BotPath.DIRS:
			var q := Vector3i((rat.position + Vector3(dir) * Rat.RADIUS).floor())
			if q != c and _route_field(q) > 0:
				return q
		if (mode == "moon" or mode == "scrap") and Arenas._standable(m.world, c):
			return c   # (in a hole somebody dug since: _join_way finds the way out)
	return NOWHERE


func _along(next: Callable) -> Variant:
	## The next waypoint along a walking route (`next`: the cell after a cell):
	## up to a few steps on, stopping at a turn, a step up or down, or a
	## ladder's end - so the ordinary stepping below can walk, hop, climb or
	## drop to it. null when off the routes.
	var c := _route_cell()
	if c.y < 0:
		return null
	var cur := c
	var heading := Vector3i.ZERO
	for k in 5:
		var best: Vector3i = next.call(cur)
		if best.y < 0:
			break
		var step := best - cur
		var flat := Vector3i(signi(step.x), 0 if step.x != 0 or step.z != 0 else signi(step.y), signi(step.z))
		var sideways := step.x != 0 or step.z != 0
		if k == 0:
			heading = flat
		elif flat != heading or (sideways and step.y != 0):
			break   # (a turn, or a step up or a drop further on: get there first)
		cur = best
		if sideways and step.y != 0:
			break   # (the step up or the drop itself: take it, then look again)
	if cur == c:
		return null
	return Vector3(cur) + Vector3(0.5, 0.0, 0.5)


func _vertical(c: Vector3i, dy: float) -> void:
	if dy > 0.6:
		if _solid(c + UP):
			_dig(c + UP)
			return
		if rat.on_ladder or rat.in_water:
			rat.jump_held = true   # (climbing or swimming up: no pillar)
			if rat.on_ladder:
				_centre_on(c)   # (off-centre its head catches on the edge of the hole the ladder goes up through)
			return
		if rat.on_floor:
			rat.jump_pressed = true
		elif rat.vel.y < 2.0 and not _solid(c + DOWN) and absf(rat.position.y - floorf(rat.position.y)) > 0.05 and _may_fill(c + DOWN):
			m.try_place_mat(rat, c + DOWN, "dirt")   # pillar up
	elif dy < -0.6:
		var below := c + DOWN
		if m.world.get_cell(below + DOWN) == Blocks.LAVA or m.world.get_cell(below) == Blocks.LAVA:
			_start_detour()
		elif _solid(below):
			_dig(below)
		else:
			_centre_on(c)   # (an open shaft below: step in over it, or it stands on the lip)


func _centre_on(c: Vector3i) -> void:
	## Drift over the middle of cell c. The body is wider than the slack left
	## by "close enough" (|dx| < 0.45), so a bot standing off-centre over a
	## one-block shaft rests on the next block's edge and never drops in.
	var off := Vector3(c.x + 0.5 - rat.position.x, 0.0, c.z + 0.5 - rat.position.z)
	if absf(off.x) <= 0.5 - Rat.RADIUS - 0.05 and absf(off.z) <= 0.5 - Rat.RADIUS - 0.05:
		return
	rat.wish = Vector3(clampf(off.x * 4.0, -1.0, 1.0), 0.0, clampf(off.z * 4.0, -1.0, 1.0))


func _under_moon(c: Vector3i) -> bool:
	## Is c the block a Moon Cheese lies on?
	for p in m.pickups:
		if MoonCheese.is_moon(p.kind) and absf(p.pos.x - c.x - 0.5) < 1.0 and absf(p.pos.z - c.z - 0.5) < 1.0 \
				and p.pos.y - c.y > 0.9 and p.pos.y - c.y < 1.6:
			return true
	return false


func _diggable(c: Vector3i) -> bool:
	## Whether this bot may dig its way through c (not a teammate's build, not unbreakable).
	var id := m.world.get_cell(c)
	if not VoxelWorld.in_bounds(c) or m.bot_spares(c, rat.team) or int(m.gizmo_team.get(c, -1)) == rat.team:
		return false   # (nor its own team's springs and belts: they carry the Moon Cheese)
	if _under_moon(c):
		return false   # (nor the floor from under one: in water it floats off for good)
	if on_route and _going_up and _up_way.has(c + UP):
		return false   # (nor the very steps it is climbing)
	var own_gate := Blocks.is_gate(id) and Blocks.gate_team(id) == rat.team
	return Blocks.HITS[id] > 0 or own_gate or id == Blocks.TNT


func _climb(c: Vector3i, dir: Vector3i) -> bool:
	## A wall ahead it can't or mustn't dig through: hop onto it if it's one
	## block high, otherwise pillar up with dirt beside it until it can step
	## across. Returns false when there's no way up (then it goes round).
	var ahead := c + dir
	if _solid(c + UP) and not _diggable(c + UP):
		return false   # (no headroom either)
	if _solid(c + UP):
		_dig(c + UP)
		return true
	if not _solid(ahead + UP):
		# one block high: jump onto it
		if rat.on_floor:
			rat.jump_pressed = true
		_walk(dir)
		return true
	# taller: bounce up it off a spring if it carries one, else build up
	# under itself (jump, then dirt into the cell it left)
	if _spring_up(c, dir):
		return true
	if rat.on_floor:
		rat.jump_pressed = true
	elif rat.vel.y < 2.0 and not _solid(c + DOWN) and absf(rat.position.y - floorf(rat.position.y)) > 0.05:
		if not _may_fill(c + DOWN) or m.try_place_mat(rat, c + DOWN, "dirt") != "":
			return false   # (out of dirt, not allowed here, or a teammate's shaft)
	rat.wish = Vector3.ZERO
	_face(Vector3(dir))
	return true


func _step_up(c: Vector3i, dir: Vector3i) -> void:
	var ahead := c + dir
	if _solid(c + UP):
		_dig(c + UP)
		return
	if _solid(ahead + UP):
		if not _diggable(ahead + UP):
			if not _climb(c, dir):
				_start_detour()
			return
		_dig(ahead + UP)
		return
	if not _solid(ahead) and rat.on_floor and _may_fill(ahead):
		# nothing to climb onto: build a dirt stair (falls back to walking if refused)
		if m.try_place_mat(rat, ahead, "dirt") == "":
			return
	if rat.on_floor and _solid(ahead):
		rat.jump_pressed = true
	elif _solid(ahead) and (rat.in_water or m.world.block_at(rat.position + Vector3(0, 0.1, 0)) == Blocks.WATER):
		rat.jump_held = true      # (swimming: rise to the surface and kick out onto the bank)
		rat.jump_pressed = true
	_walk(dir)


func _step_down(c: Vector3i, dir: Vector3i) -> void:
	var ahead := c + dir
	if _solid(ahead):
		_dig(ahead)
		return
	var lower := ahead + DOWN
	if rat.on_floor and not _solid(lower) and not _solid(lower + DOWN * 2) and not _solid(lower + DOWN * 4) and _glide_off(dir):
		return   # (a long way down and further on: glide it)
	if _is_lava(lower) or _is_lava(lower + DOWN):
		_step_level(dir)
		return
	if _solid(lower):
		_dig(lower)
		return
	_walk(dir)


func _step_level(dir: Vector3i) -> void:
	var c := rat.feet_cell()
	var ahead := c + dir
	if _solid(ahead):
		if not _diggable(ahead):
			# a wall it mustn't break: over it
			if not _climb(c, dir):
				_start_detour()
			return
		_dig(ahead)
		return
	var below := ahead + DOWN
	var chasm := not _solid(below) and not _solid(below + DOWN) and not _solid(below + DOWN * 2)
	# carrying cheese home, any gap is worth bridging rather than dropping into
	var gap := mode == "home" and not _solid(below) and rat.feet_cell().y >= MapGenerator.GROUND - 1
	if (_is_lava(below) or chasm) and rat.on_floor and _glide_off(dir, true):
		return   # (a long way to go and a drop or lava ahead: fly over it)
	if _is_lava(below) or ((chasm or gap) and rat.on_floor and _may_fill(below)):
		m.try_place_mat(rat, below, "dirt")   # bridge hazards, holes and deep drops
	# a long clear run: dash (bots manage stamina like anyone)
	var dist := Vector2(target.x - rat.position.x, target.z - rat.position.z).length()
	var cost := Config.DASH_CARRY_COST if rat.carried > 0 else Config.DASH_COST
	if rat.on_floor and dist > 10.0 and rat.dash_cd <= 0.0 and rat.stamina >= cost + rat.max_stamina() * 0.4 \
			and _solid(below) and not _solid(ahead + UP):
		rat.dash_pressed = true
	_walk(dir)


func _walk(dir: Vector3i) -> void:
	var w := Vector3(dir)
	# drift toward the middle of the lane so the body fits one-block tunnels
	if dir.x != 0:
		w.z = clampf((floorf(rat.position.z) + 0.5 - rat.position.z) * 3.0, -0.6, 0.6)
	else:
		w.x = clampf((floorf(rat.position.x) + 0.5 - rat.position.x) * 3.0, -0.6, 0.6)
	rat.wish = w
	_face(Vector3(dir))


func _face(v: Vector3) -> void:
	if absf(v.x) + absf(v.z) > 0.01:
		rat.yaw = atan2(-v.x, -v.z)


func _solid(c: Vector3i) -> bool:
	return m.world.solid_for_at(c, rat.team)


func _is_lava(c: Vector3i) -> bool:
	return m.world.get_cell(c) == Blocks.LAVA


func _dig(c: Vector3i) -> void:
	var id := m.world.get_cell(c)
	# never open a tunnel straight into lava: plug it first
	for n: Vector3i in [c + UP, c + DOWN, c + Vector3i(1, 0, 0), c + Vector3i(-1, 0, 0), c + Vector3i(0, 0, 1), c + Vector3i(0, 0, -1)]:
		if _is_lava(n):
			if m.try_place_mat(rat, n, "dirt") == "":
				return
	var own_gate := Blocks.is_gate(id) and Blocks.gate_team(id) == rat.team
	if m.bot_spares(c, rat.team) or int(m.gizmo_team.get(c, -1)) == rat.team or m.reinforced.has(c) or m.abandoned.has(c):
		_start_detour()   # a teammate built that (or it holds their build up), or it is taped: go round, never through
		return
	if (m.hits_for(rat, c, id) == 0 and not own_gate and id != Blocks.TNT) or not VoxelWorld.in_bounds(c):
		_start_detour()
		return
	_face(Vector3(c) + Vector3(0.5, 0.5, 0.5) - rat.eye())
	if m.try_dig(rat, c):
		_dug = true
		_dug_at = m.time


func _may_fill(c: Vector3i) -> bool:
	## Whether it may build dirt into c: never into a hole a teammate player dug
	## on purpose (their shaft, moat or tunnel) - unless it has been stuck a
	## while and that is the only way on.
	return not m.teammate_dug(c, rat.team) or stuck_count >= 1


func _start_detour() -> void:
	## Something in the way it can't (or mustn't) go through: find a route
	## round it, if it is going somewhere; else just try a random way.
	if mode in PATH_MODES and path.is_empty() and plan_cd <= 0.0:
		want_plan = true
		return
	_random_detour()


func _random_detour() -> void:
	detour_t = 1.0 + rng.randf()
	var options: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	detour_dir = options[rng.randi() % 4]


func _track_stuck(dt: float) -> void:
	surface_t = maxf(0.0, surface_t - dt)
	if (m.capture.carrying(rat) and m.in_base(rat)) or ((errand_t > 0.0 or m.capture.on or m.time - _door_t < Config.BOT_DOOR_WAIT + 1.0) and mode == "defend" and rat.position.distance_to(target) < 1.5) or m.time - _dug_at < 1.5:
		stuck_t = 0.0   # (home with their wheel, waiting for ours; or beside whoever it escorts)
		stuck_count = 0
		return
	stuck_t += dt
	if stuck_t < 6.0:
		return
	stuck_t = 0.0
	if rat.position.distance_to(stuck_pos) > 0.8:
		stuck_count = 0
	else:
		stuck_count += 1
		if mode in PATH_MODES and stuck_count <= 2:
			if not path.is_empty() and path_i < path.size():
				planner.avoid[path[path_i]] = 20.0
			path.clear()
			want_plan = true
			plan_cd = 0.0
		elif stuck_count == 1:
			climb_t = 2.5   # (first try: build up and over whatever is in the way)
		else:
			_start_detour()
		if rat.on_floor:
			rat.jump_pressed = true
		if stuck_count >= 4:
			stuck_count = 0
			m.respawn(rat)
	stuck_pos = rat.position


# ---------------------------------------------------------------- planned routes

func _goal_zone() -> AABB:
	## Where the current errand ends, as a zone the route must get into.
	if mode == "home":
		return MapGenerator.base_zone(rat.team)
	if mode == "raid":
		return MapGenerator.base_zone(1 - rat.team)
	var c := target_cell if target_cell.y >= 0 else Vector3i(target.floor())
	return AABB(Vector3(c) - Vector3(1.4, 1.4, 1.4), Vector3(3.8, 3.8, 3.8))


func _plan() -> void:
	## Look for a route, a slice a tick: the match shares out BOT_PLAN_SLICE
	## searched cells a tick among the bots that are looking (so a few bots
	## replanning at once never stall a frame). It keeps going the simple way
	## meanwhile.
	if not planner.searching:
		planner.springs = int(rat.gadgets.get("spring", 0))
		planner.glide_ratio = _glide_ratio()
		planner.carrying = rat.carried > 0
		planner.heavy = m.capture.carrying(rat)
		planner.spring_rise = _spring_rise()
		planner.begin(rat.feet_cell(), _goal_zone())
		path_mode = mode
	var share: Array = m.get_meta("bot_plan_share", [-1.0, 0])
	if float(share[0]) != m.time:
		share = [m.time, Config.BOT_PLAN_SLICE]
	var slice := mini(int(share[1]), Config.BOT_PLAN_SLICE / 2)
	if slice <= 0:
		return
	share[1] = int(share[1]) - slice
	m.set_meta("bot_plan_share", share)
	if not planner.advance(slice):
		return
	want_plan = false
	plan_cd = 1.5
	if path_mode != mode:
		return   # (its errand changed while it looked: never mind)
	path = planner.route()
	path_kinds = planner.kinds.duplicate()
	path_i = 0
	_straight_i = -1
	path_stuck = 0.0
	if path.is_empty():
		_random_detour()


func _heading() -> Vector3i:
	## The one-axis step towards the target.
	var d := target - rat.position
	if absf(d.x) >= absf(d.z):
		return Vector3i(1 if d.x > 0.0 else -1, 0, 0)
	return Vector3i(0, 0, 1 if d.z > 0.0 else -1)


func _watch_progress(dt: float) -> void:
	## Not getting anywhere for a couple of seconds while trying to: look for
	## another way (and keep off the spot it was stuck at).
	_prog_t += dt
	if _prog_t < 2.5:
		return
	_prog_t = 0.0
	var moved := rat.position.distance_to(_prog_pos)
	_prog_pos = rat.position
	var dug := _dug
	_dug = false
	var d := target - rat.position
	if moved < 1.0 and not dug and absf(d.x) + absf(d.z) > 1.5 and plan_cd <= 0.0 and detour_t <= 0.0 and climb_t <= 0.0:
		planner.avoid[rat.feet_cell() + _heading()] = 15.0
		if not path.is_empty() and path_i < path.size():
			planner.avoid[path[path_i]] = 20.0
		path.clear()
		want_plan = true


func _look_for_traps() -> void:
	## An enemy trap just ahead on the way (and no route planned round it yet):
	## plan one - walking into a mouse trap drops the cheese.
	if not path.is_empty() or plan_cd > 0.0:
		return
	var d := target - rat.position
	if absf(d.x) + absf(d.z) < 1.0:
		return
	var dir := _heading()
	var c := rat.feet_cell()
	for k in [1, 2, 3]:
		var a: Vector3i = c + dir * k
		if planner.enemy_trap(a) or planner.enemy_trap(a + UP) or planner.enemy_trap(a + DOWN):
			want_plan = true
			return
		var below := m.world.get_cell(a + DOWN)
		if (Blocks.is_sticky(below) or Blocks.is_pit(below)) and Blocks.trap_team(below) != rat.team:
			want_plan = true
			return


func _follow_path(dt: float) -> bool:
	## Walk the planned route a cell at a time. false: no route (or done with it).
	if path.is_empty():
		return false
	if path_mode != mode:
		path.clear()
		return false
	var c := rat.feet_cell()
	# reached the next cell (or one a little further on): on to the next
	for k in range(mini(path.size() - 1, path_i + 4), path_i - 1, -1):
		var w0 := path[k]
		if c == w0 or (c.x == w0.x and c.z == w0.z and absi(c.y - w0.y) <= 1 and not rat.on_floor):
			path_i = k + 1
			path_stuck = 0.0
			break
	if path_i >= path.size():
		path.clear()
		return false
	_straighten(c, dt)
	var w := path[path_i]
	var how := path_kinds[path_i] if path_i < path_kinds.size() else ""
	if how != "":
		return _follow_special(how, c, w, dt)
	var run := path_i == _straight_i
	if (absi(c.x - w.x) + absi(c.z - w.z) > 2 and not run) or c.y - w.y > BotPath.MAX_DROP + 1 or w.y - c.y > 2:
		path.clear()      # knocked off it: plan again
		want_plan = true
		return false
	path_stuck = 0.0 if _dug else path_stuck + dt   # (digging through is getting on)
	if path_stuck > 3.0 + (0.4 * Vector2(w.x - c.x, w.z - c.z).length() if run else 0.0):
		planner.avoid[w] = 20.0
		path.clear()
		want_plan = true
		return false
	target = Vector3(w) + Vector3(0.5, 0.0, 0.5)
	if rat.in_water:
		rat.jump_held = w.y >= c.y
	if rat.on_ladder:
		rat.jump_held = w.y > c.y
		rat.down_held = w.y < c.y
	var dx := w.x - c.x
	var dz := w.z - c.z
	if dx == 0 and dz == 0:
		_vertical(c, float(w.y - c.y))
		return true
	if absi(dx) + absi(dz) > 1:
		var flat := Vector3(target.x - rat.position.x, 0.0, target.z - rat.position.z)
		rat.wish = flat.normalized()
		_face(flat)
		if w.y > c.y and rat.on_floor:
			rat.jump_pressed = true
		return true
	var dir := Vector3i(dx, 0, dz)
	if w.y > c.y:
		_step_up(c, dir)
	elif w.y < c.y:
		if _solid(c + dir):
			_dig(c + dir)
		else:
			_walk(dir)   # (a drop on the route: step off, no bridging)
	else:
		_step_level(dir)
	return true


# ---------------------------------------------------------------- gizmos and gear on the way

func _straighten(c: Vector3i, dt: float) -> void:
	## A planned route steps a cell at a time along the grid, so across open
	## ground it would zig-zag like a staircase. Instead head for the furthest
	## waypoint ahead it can walk to in a straight line on the same level -
	## plain floor all the way, nothing in the way, no lava, trap, pad or
	## water - and walk (or run) there directly.
	_straight_t -= dt
	if _straight_t > 0.0 or not rat.on_floor or rat.in_water or rat.on_ladder:
		return
	_straight_t = 0.2
	var last := mini(path.size() - 1, path_i + STRAIGHT_AHEAD)
	var k := path_i - 1
	while k + 1 <= last and path[k + 1].y == c.y and (k + 1 >= path_kinds.size() or path_kinds[k + 1] == ""):
		k += 1
	for j in range(k, path_i, -1):
		if absi(path[j].x - c.x) + absi(path[j].z - c.z) < 2:
			break   # (close enough already: the plain steps do it)
		if _clear_run(path[j]):
			path_i = j
			_straight_i = j
			path_stuck = 0.0
			return


func _clear_run(w: Vector3i) -> bool:
	## Whether the rat's body can walk straight from where it stands to the
	## middle of w: every cell its width sweeps over is open and plainly floored.
	var a := Vector2(rat.position.x, rat.position.z)
	var b := Vector2(w.x + 0.5, w.z + 0.5)
	var d := b - a
	var n := d.length()
	if n < 0.01:
		return true
	var side := Vector2(-d.y, d.x) / n * (Rat.RADIUS + 0.05)
	var seen := {}
	var s := 0.0
	while true:
		var p := a + d * minf(s / n, 1.0)
		for q: Vector2 in [p, p + side, p - side]:
			var cell := Vector3i(floori(q.x), w.y, floori(q.y))
			if not seen.has(cell):
				seen[cell] = true
				if not planner.walk_cell(cell):
					return false
		if s >= n:
			break
		s += 0.3
	return true


func _glide_ratio() -> float:
	## Blocks a Paper Airplane flies forward for each block it sinks, with a
	## margin (0: no airplane).
	if rat.gear != "glider":
		return 0.0
	return Config.GLIDER_SPEED / maxf(0.1, rat.glide_sink()) * 0.8


func _spring_rise() -> int:
	return floori(Config.BOT_SPRING_RISE * minf(1.0, float(m.rulez["spring_power"]) / maxf(float(m.rulez["gravity"]), 0.05)))


func _wings(dt: float) -> void:
	## The Paper Airplane opens only for a glide it means to take, and folds
	## once it has landed (open, every hop would turn into a glide).
	if rat.gear != "glider":
		_glide_t = 0.0
		return
	if rat.on_ladder or rat.in_water:
		_glide_t = 0.0
	if _glide_t > 0.0 and rat.on_floor:
		_glide_t = maxf(0.0, _glide_t - dt)
	var want := _glide_t > 0.0
	if rat.glider_open != want:
		rat.gear_pressed = true


func _glide_off(dir: Vector3i, level := false) -> bool:
	## At an edge (a long drop, or lava): fly off it when it is going a fair
	## way and the glide lands somewhere (`level`: across a gap, landing no
	## lower than it could step down). false: no airplane, or not worth it.
	if rat.gear != "glider":
		return false
	var goal := target
	if mode == "home" or mode == "raid":
		goal = MapGenerator.base_zone(rat.team if mode == "home" else 1 - rat.team).get_center()
	var d := goal - rat.position
	if Vector2(d.x, d.z).length() < Config.BOT_GLIDE_MIN or d.y > 0.5:
		return false
	var land := _glide_landing(dir)
	if land.y < 0 or (level and land.y < rat.feet_cell().y - BotPath.MAX_DROP):
		return false
	_start_glide(Vector3(dir))
	return true


func _glide_landing(dir: Vector3i) -> Vector3i:
	## Where a glide straight off along dir comes down (y < 0: it would fly
	## into something first).
	var ratio := _glide_ratio()
	if ratio <= 0.0:
		return Vector3i(-1, -1, -1)
	var c := rat.feet_cell()
	for k in range(1, BotPath.GLIDE_MAX + 1):
		var x := c + dir * k
		x.y = c.y - int(float(k) / ratio)
		if not VoxelWorld.in_bounds(x) or _solid(x) or _solid(x + UP):
			return Vector3i(-1, -1, -1)
		if _solid(x + DOWN):
			return x if k >= 2 else Vector3i(-1, -1, -1)
	return Vector3i(-1, -1, -1)


func _start_glide(dir: Vector3) -> void:
	_glide_t = 0.5
	_glide_dir = dir.normalized()
	rat.wish = _glide_dir
	_face(_glide_dir)
	if rat.on_floor:
		rat.jump_pressed = true   # (a hop off the edge: the wings catch the fall)


func _steer_glide() -> void:
	## In the air on the airplane: bank toward the target, or along the
	## planned line if there's one.
	var to := target - rat.position
	var flat := Vector3(to.x, 0.0, to.z)
	var aim := flat.normalized() if flat.length() > 1.0 else _glide_dir
	if aim.length() < 0.1:
		aim = Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	rat.wish = aim
	_face(aim)


func _spring_up(c: Vector3i, dir: Vector3i) -> bool:
	## A cliff too tall to hop: lay a spring into the floor and bounce up it
	## (then keep pushing at the ledge). false: no spring, or the floor won't take one.
	if m.world.get_cell(c + DOWN) == Blocks.SPRING or _spring_t > 0.0:
		_spring_t = maxf(_spring_t, 0.2)
		_walk(dir)
		if rat.on_floor:
			rat.jump_pressed = true   # (hop: the landing on the spring throws us up)
		return true
	if int(rat.gadgets.get("spring", 0)) <= 0 or not rat.on_floor:
		return false
	var h := 0
	while h < _spring_rise() + 1 and _solid(c + dir + UP * (h + 1)):
		h += 1
	if h > _spring_rise():
		return false   # (too tall for one bounce)
	if m.try_place_gadget(rat, c + DOWN, "spring", Vector3(dir), -1.0, true) != "":
		return false
	_spring_t = 1.5
	_walk(dir)
	rat.jump_pressed = true
	return true


func _follow_special(how: String, c: Vector3i, w: Vector3i, dt: float) -> bool:
	## The route's next cell needs a gizmo or gear: a spring (one there, or one
	## we lay), a glide, a teleporter or a clothesline.
	target = Vector3(w) + Vector3(0.5, 0.0, 0.5)
	var from := path[path_i - 1] if path_i > 0 else c
	var flat := Vector3(w.x - from.x, 0, w.z - from.z)
	var dir := Vector3i(signi(int(flat.x)), 0, signi(int(flat.z)))
	match how:
		"spring", "lay_spring":
			if c.y >= w.y - 0.5 and absi(c.x - w.x) + absi(c.z - w.z) <= 1 and rat.on_floor:
				path_i += 1   # (up there)
				return true
			if rat.on_floor and c == from and m.world.get_cell(c + DOWN) != Blocks.SPRING:
				if how == "spring" or not _spring_up(c, dir):
					_give_up_on(w)
					return false
				path_stuck = 0.0
				return true
			if rat.on_floor and c != from and c.y < w.y - 1:
				target = Vector3(from) + Vector3(0.5, 0.0, 0.5)   # (fell off it: back to the spring)
				_step_level(Vector3i(signi(from.x - c.x), 0, signi(from.z - c.z)) if from.x != c.x else Vector3i(0, 0, signi(from.z - c.z)))
				path_stuck += dt
				if path_stuck > 4.0:
					_give_up_on(w)
				return true
			_spring_t = maxf(_spring_t, 0.3)
			_walk(dir)
			if rat.on_floor:
				rat.jump_pressed = true
			return true
		"glide":
			if rat.on_floor and _glide_t <= 0.0 and c == from:
				_start_glide(Vector3(dir))
				return true
			if rat.on_floor and c != from:
				# landed: near enough the planned spot, carry on from there
				for k in range(path_i, mini(path.size(), path_i + 6)):
					if absi(path[k].x - c.x) + absi(path[k].z - c.z) <= 3 and absi(path[k].y - c.y) <= 2:
						path_i = k + 1
						path_stuck = 0.0
						return true
				path.clear()
				want_plan = true
				return false
			if not rat.on_floor:
				path_stuck = 0.0
				_steer_glide()
				return true
			_walk(dir)
			return true
		"tele":
			if c == w:
				path_i += 1
				return true
			if c == from:
				rat.wish = Vector3.ZERO   # (on the entrance pad: wait to be sent)
				path_stuck = minf(path_stuck, 2.0) if path_stuck < 8.0 else path_stuck
				path_stuck += dt
				if path_stuck > 8.0:
					_give_up_on(w)
				return true
			target = Vector3(from) + Vector3(0.5, 0.0, 0.5)
			var to := Vector3(from) - Vector3(c)
			_step_level(Vector3i(signi(int(to.x)), 0, 0) if to.x != 0 else Vector3i(0, 0, signi(int(to.z))))
			return true
		"zip":
			if _zip_rode:
				if not rat.on_floor:
					return true   # (let go: still coming down)
				_zip_rode = false
				# set down: near enough the planned spot, carry on from there
				for k in range(path_i, mini(path.size(), path_i + 6)):
					if absi(path[k].x - c.x) + absi(path[k].z - c.z) <= 3 and absi(path[k].y - c.y) <= 2:
						path_i = k + 1
						path_stuck = 0.0
						return true
				path.clear()
				want_plan = true
				return false
			if c == from and rat.on_floor:
				rat.wish = Vector3.ZERO   # (at the Start Anchor: hook on)
				m.zip.try_board(rat)
				path_stuck += dt
				if path_stuck > 3.0:
					_give_up_on(w)
				return true
			if absi(c.x - from.x) + absi(c.z - from.z) > 3 or absi(c.y - from.y) > 2:
				path.clear()   # (knocked away from the pin: plan again)
				want_plan = true
				return false
			target = Vector3(from) + Vector3(0.5, 0.0, 0.5)
			var tf := Vector3(from) - Vector3(c)
			_step_level(Vector3i(signi(int(tf.x)), 0, 0) if tf.x != 0 else Vector3i(0, 0, signi(int(tf.z))))
			path_stuck += dt
			if path_stuck > 4.0:
				_give_up_on(w)
			return true
	return false


func _give_up_on(w: Vector3i) -> void:
	planner.avoid[w] = 20.0
	path.clear()
	want_plan = true
