class_name CaptureSystem
extends RefCounted
## Capture the Cheese: each base pedestal holds one Giant Cheese Wheel. Steal
## the enemy's, haul it home (slowly: teammates close by speed you up, "Team
## Haul"), and score by setting it on your own pedestal while your own wheel is
## home. A bonk, a trap, lava or a hazard knocks the wheel loose; a defender who
## touches their own loose wheel snaps it straight home, and an untouched one
## rolls home by itself after Config.CTC_RETURN_TIME. If both wheels stay away
## from home for Config.CTC_STALEMATE, both get a through-wall spotlight for the
## rest of the match and their carriers lose dash stamina.
##
## Match owns the instance (m.capture) and the authority runs every rule here;
## a replica only mirrors the wheels from the server's snapshots (apply()).

const MODE := "capture_the_cheese"
const HOME := 0
const CARRIED := 1
const LOOSE := 2


class Wheel:
	var team := 0               # whose wheel it is (Blue 0, Red 1)
	var state := HOME
	var carrier := -1           # rat id holding it overhead (CARRIED)
	var pos := Vector3.ZERO     # where it is now (its centre)
	var vel := Vector3.ZERO     # (LOOSE) rolling / falling
	var loose_t := 0.0          # (LOOSE) seconds since it was dropped: rolls home at CTC_RETURN_TIME
	var lock_id := -1           # a rat that may not take it yet (dropped it, or just shoved it)
	var lock_t := 0.0
	var paws := 0               # (CARRIED) rats hauling it, the carrier included
	var helpers: Array[int] = []   # (CARRIED) the teammates helping haul (for the helper lines)
	var pulse_t := 0.0          # (CARRIED) seconds to the next pulsing marker
	var shoved := false         # (LOOSE) rolling from a Heavy Shove


var m: Match
var on := false
var wheels: Array[Wheel] = []
var stalemate_t := 0.0         # seconds both wheels have been away from home
var spotlight := false         # the stalemate rule fired: both wheels show through walls for good
var _hinted: Array[bool] = [false, false]   # (authority) told "your own wheel has to be home" on this visit home
var _knocks := {}               # (authority) carrier rat id -> times of enemy Impulse Grenade knocks (the Menagerie's knock counter)


func _init(match_ref: Match) -> void:
	m = match_ref
	on = String(m.settings.get("mode", "race")) == MODE and not m.lobby
	if not on:
		return
	for t in 2:
		var w := Wheel.new()
		w.team = t
		w.pos = home_spot(t)
		wheels.append(w)


static func is_mode(s: Dictionary) -> bool:
	return String(s.get("mode", "race")) == MODE


static func home_spot(team: int) -> Vector3:
	## The top of a team's pedestal, in the middle of its base.
	return MapGenerator.base_center(team) + Vector3(0, 1.3, 0)


static func haul_speed(paws: int) -> float:
	## Team Haul: the carrier's share of full speed with this many rats hauling
	## (the carrier counts as one).
	if paws <= 0:
		return 1.0
	return float(Config.CTC_HAUL[mini(paws, Config.CTC_HAUL.size()) - 1])


func wheel_of(rat: Rat) -> Wheel:
	## The wheel this rat is carrying, or null.
	if not on or rat == null:
		return null
	for w in wheels:
		if w.state == CARRIED and w.carrier == rat.id:
			return w
	return null


func carrying(rat: Rat) -> bool:
	return wheel_of(rat) != null


func home(team: int) -> bool:
	return on and wheels[team].state == HOME


# ---------------------------------------------------------------- the authority's rules

func step(dt: float) -> void:
	if not on or m.replica:
		return
	_step_knocks()
	for w in wheels:
		w.lock_t = maxf(0.0, w.lock_t - dt)
		match w.state:
			CARRIED:
				_step_carried(w, dt)
			LOOSE:
				_step_loose(w, dt)
	if m.over:
		return
	for w in wheels:
		_touches(w)
	# anti-stalemate: both wheels away from home for long enough
	if wheels[0].state != HOME and wheels[1].state != HOME:
		stalemate_t += dt
		if stalemate_t >= Config.CTC_STALEMATE and not spotlight:
			spotlight = true
			m.toast.emit("STALEMATE! Both wheels are spotlighted through walls, and carriers can't dash.", -1)
			m.fx.emit("stalemate", wheels[0].pos, null)
			Log.info("capture: stalemate spotlight at t=%.1fs" % m.time)
	else:
		stalemate_t = 0.0
	for w in wheels:
		var r := m.rat_by_id(w.carrier) if w.state == CARRIED else null
		if r != null:
			r.haul_tired = spotlight


func _step_carried(w: Wheel, dt: float) -> void:
	var r := m.rat_by_id(w.carrier)
	if r == null or r.team == w.team:
		_loosen(w, w.pos, Vector3.ZERO, -1)
		return
	if r.held_by >= 0 or r.in_barrel >= 0:
		drop(r)   # grabbed by Grapple Gloves, or climbed into a cannon: it falls
		return
	w.pos = r.position + Vector3(0, 1.7, 0)   # (overhead)
	# Team Haul: teammates moving close by take some of the weight
	w.helpers.clear()
	for o in m.rats:
		if o == r or o.team != r.team or o.stun > 0.0 or o.in_barrel >= 0 or o.held_by >= 0:
			continue
		if o.position.distance_to(r.position) <= Config.CTC_HAUL_RADIUS:
			w.helpers.append(o.id)
	w.paws = 1 + w.helpers.size()
	r.haul = haul_speed(w.paws)
	w.pulse_t -= dt
	if w.pulse_t <= 0.0:
		w.pulse_t = Config.CTC_PULSE
		m.fx.emit("wheel_pulse", w.pos, w.team)
	if m.over:
		return
	# scoring: the enemy wheel onto your own pedestal, while your own wheel is home
	if m.in_base(r, r.team) and not m.setup_phase.active:
		if wheels[r.team].state == HOME:
			_score(w, r)
		elif not _hinted[r.team]:
			_hinted[r.team] = true   # (once per visit home, not every few seconds)
			m.toast.emit("Your own wheel has to be home before you can score!", r.team)
	else:
		_hinted[r.team] = false


func _step_loose(w: Wheel, dt: float) -> void:
	w.loose_t += dt
	if w.loose_t >= Config.CTC_RETURN_TIME:
		_return_home(w, null)
		return
	var world := m.world
	var here := world.block_at(w.pos)
	if here == Blocks.LAVA or w.pos.y < -4.0:
		_return_home(w, null)   # (melted or lost: it's put back on its pedestal)
		return
	if here == Blocks.WATER:
		w.vel.y = move_toward(w.vel.y, 1.5, 20.0 * dt)   # a wheel of cheese floats
		w.vel.x = move_toward(w.vel.x, 0.0, 4.0 * dt)
		w.vel.z = move_toward(w.vel.z, 0.0, 4.0 * dt)
		var wp := w.pos + w.vel * dt
		if w.vel.y > 0.0 and world.block_at(wp + Vector3(0, 0.3, 0)) != Blocks.WATER:
			wp.y = w.pos.y
			w.vel.y = 0.0
		if not world.solid_point(wp):
			w.pos = wp
		return
	if world.solid_point(w.pos):
		w.pos.y = floorf(w.pos.y) + 1.15   # (pushed out of a block that grew round it)
		w.vel = Vector3.ZERO
	w.vel.y = maxf(w.vel.y - 20.0 * m.gravity() * dt, -20.0)
	var np := w.pos + w.vel * dt
	var below := world.block_at(Vector3(w.pos.x, np.y - 0.15, w.pos.z))
	var belt_c := world.belt_under(Vector3(w.pos.x, np.y - 0.15, w.pos.z))   # (a belt lying in its own cell)
	if belt_c.y >= 0:
		below = world.get_cell(belt_c)
	if Blocks.is_angle_spring(below) and w.vel.y <= 0.0:
		# (heavy: a shorter throw than loose cheese)
		w.vel = Blocks.angle_spring_dir(below) * Config.ANGLE_SPRING_OUT * 0.8 \
			+ Vector3(0, 10.0 * (Config.SUPER_SPRING if m.has_mutator("super_springs") else 1.0), 0)
		np.y = w.pos.y
		m.fx.emit("spring", w.pos, null)
	elif below == Blocks.SPRING and w.vel.y <= 0.0:
		w.vel.y = 11.0 * (Config.SUPER_SPRING if m.has_mutator("super_springs") else 1.0)   # (heavy: a lower bounce than loose cheese)
		if Vector2(w.vel.x, w.vel.z).length() < 1.5:
			var ang := m._rng.randf() * TAU   # (nudged sideways, so it hops off rather than bouncing forever)
			w.vel.x = cos(ang) * 2.0
			w.vel.z = sin(ang) * 2.0
		np.y = w.pos.y
		m.fx.emit("spring", w.pos, null)
	elif (belt_c.y >= 0 or world.solid_point(Vector3(w.pos.x, np.y - 0.15, w.pos.z))) and w.vel.y <= 0.0:
		var under := belt_c if belt_c.y >= 0 else Vector3i(floori(w.pos.x), floori(np.y - 0.15), floori(w.pos.z))
		np.y = w.pos.y if world.has_micro(under) else world.top_of(under) + 0.15
		w.vel.y = 0.0
		var grip := 0.6 if below == Blocks.ICE else Config.CTC_ROLL_FRICTION
		var flat := Vector2(w.vel.x, w.vel.z)
		flat = flat.move_toward(Vector2.ZERO, grip * dt)
		w.vel.x = flat.x
		w.vel.z = flat.y
		if flat.length() < 0.05:
			w.shoved = false
		if Blocks.is_conveyor(below):
			var push := Blocks.conveyor_dir(below) * 3.0 * dt
			np.x += push.x
			np.z += push.z
		var beside: Variant = m._spring_beside(Vector3i(floori(w.pos.x), floori(np.y), floori(w.pos.z)))
		if beside != null:
			var away := Vector3(w.pos.x, 0, w.pos.z) - Vector3((beside as Vector3).x, 0, (beside as Vector3).z)
			away = away.normalized() if away.length() > 0.05 else Vector3(1, 0, 0)
			w.vel = away * 3.5 + Vector3(0, Config.SPRING_SIDE_SPEED * 0.8, 0)
			m.fx.emit("spring", w.pos, null)
	for axis in [0, 2]:
		var probe := Vector3(np.x, np.y, w.pos.z) if axis == 0 else np
		if world.solid_point(probe):
			var step_up := probe + Vector3(0, 1.0, 0)
			if world.block_at(probe) == Blocks.WALL_SPRING:
				if axis == 0:
					w.vel.x = -signf(np.x - w.pos.x) * 8.0
				else:
					w.vel.z = -signf(np.z - w.pos.z) * 8.0
				w.vel.y = maxf(w.vel.y, 4.0)
				m.fx.emit("spring", w.pos, null)
			elif w.vel.y <= 0.0 and not world.solid_point(step_up) and absf(np.y - floorf(np.y) - 0.15) < 0.2:
				np.y += 1.0   # a rolling wheel bumps up a one-block step
				continue
			elif axis == 0:
				w.vel.x = 0.0
			else:
				w.vel.z = 0.0
			if axis == 0:
				np.x = w.pos.x
			else:
				np.z = w.pos.z
	w.pos = np


func _touches(w: Wheel) -> void:
	## Rats touching a wheel: an enemy takes it (from its pedestal, or loose);
	## its own team snaps a loose one straight home.
	if w.state == CARRIED:
		return
	for r in m.rats:
		if r.stun > 0.0 or r.knock > 0.0 or r.held_by >= 0 or r.in_barrel >= 0:
			continue
		if w.lock_id == r.id and w.lock_t > 0.0:
			continue
		if r.center().distance_to(w.pos) > Config.CTC_GRAB_RADIUS:
			continue
		if r.team == w.team:
			if w.state == LOOSE:
				m.tally(r, "returns")
				_return_home(w, r)
				return
			continue
		if m.setup_phase.active or wheel_of(r) != null or r.holding >= 0:
			continue
		grab(w, r)
		return


func grab(w: Wheel, r: Rat) -> void:
	var from_home := w.state == HOME
	w.state = CARRIED
	w.carrier = r.id
	w.vel = Vector3.ZERO
	w.loose_t = 0.0
	w.shoved = false
	w.pulse_t = 0.0
	w.paws = 1
	r.haul = haul_speed(1)
	r.haul_tired = spotlight
	m.release_grip(r)   # (gloves off: paws full of cheese)
	m.fx.emit("wheel_grab", w.pos, r.team)
	if from_home:
		m.toast.emit("%s took %s's wheel!" % [Match.TEAM_NAMES[r.team], Match.TEAM_NAMES[w.team]], -1)
	else:
		m.toast.emit("%s picked up %s's wheel!" % [r.display_name, Match.TEAM_NAMES[w.team]], -1)
	m.score_changed.emit()


func impulse_knock(r: Rat, by_team: int) -> void:
	## An enemy Impulse Grenade shoves a wheel carrier: a shove, not a hit, so
	## the wheel stays put - but it counts on the carrier's knock counter (the
	## Menagerie's, shown as "Knocks n/4"). CTC_KNOCKS_DROP knocks inside
	## CTC_KNOCK_WINDOW s shake the wheel loose. Your own team's grenades
	## (boosting the carrier along) never count.
	if not on or m.replica or not carrying(r) or by_team < 0 or by_team == r.team:
		return
	var hits: Array = _live_knocks(r.id)
	hits.append(m.time)
	_knocks[r.id] = hits
	r.mm_hits = hits.size()
	m.fx.emit("wheel_knock", r.center() + Vector3(0, 1.2, 0), hits.size())
	if hits.size() >= Config.CTC_KNOCKS_DROP:
		m.toast.emit("%s was knocked about once too often and lost %s's wheel!" % [r.display_name, Match.TEAM_NAMES[wheel_of(r).team]], -1)
		drop(r)
		_knocks.erase(r.id)
		r.mm_hits = 0


func _live_knocks(id: int) -> Array:
	var hits: Array = _knocks.get(id, [])
	return hits.filter(func(t: float) -> bool: return m.time - t < Config.CTC_KNOCK_WINDOW)


func _step_knocks() -> void:
	## Old knocks fall out of the window; a rat without a wheel has none.
	for r in m.rats:
		if carrying(r):
			var hits := _live_knocks(r.id)
			_knocks[r.id] = hits
			r.mm_hits = hits.size()
		else:
			_knocks.erase(r.id)
			r.mm_hits = 0


func drop(r: Rat) -> void:
	## Knocked loose (a bonk, a trap, lava, a blast...): it pops off the
	## carrier, who can't take it back for Config.CTC_DROP_LOCK.
	var w := wheel_of(r)
	if w == null or m.replica:
		return
	var pop := Vector3(m._rng.randf_range(-1.0, 1.0), 0, m._rng.randf_range(-1.0, 1.0)).normalized() * 1.5 + Vector3(0, 3.0, 0)
	_loosen(w, r.position + Vector3(0, 1.0, 0), pop, r.id)
	w.lock_t = Config.CTC_DROP_LOCK
	r.haul = 0.0
	r.haul_tired = false
	m.fx.emit("wheel_drop", w.pos, w.team)
	m.toast.emit("%s dropped %s's wheel!" % [r.display_name, Match.TEAM_NAMES[w.team]], -1)


func shove(r: Rat, look: Vector3) -> bool:
	## Heavy Shove (G / hold L3): roll the wheel 5-6 blocks forward, onto a
	## spring or a conveyor, or into a teammate's paws.
	var w := wheel_of(r)
	if w == null:
		return false
	if m.remote != null:
		m.remote.act("drop_cheese", [{}, look])
		return true
	var f := Vector3(look.x, 0, look.z)
	if f.length() < 0.1:
		f = Vector3(-sin(r.yaw), 0, -cos(r.yaw))
	f = f.normalized()
	var start := r.position + Vector3(0, 0.6, 0) + f * 0.6
	if m.world.solid_point(start):
		start = r.position + Vector3(0, 0.6, 0)
	_loosen(w, start, f * Config.CTC_SHOVE_SPEED + Vector3(0, Config.CTC_SHOVE_LIFT, 0), r.id)
	w.lock_t = Config.CTC_SHOVE_LOCK
	w.shoved = true
	r.haul = 0.0
	r.haul_tired = false
	m.fx.emit("wheel_shove", w.pos, r.team)
	return true


func _loosen(w: Wheel, at: Vector3, v: Vector3, by: int) -> void:
	var r := m.rat_by_id(w.carrier)
	if r != null:
		r.haul = 0.0
		r.haul_tired = false
	w.state = LOOSE
	w.carrier = -1
	w.pos = at
	w.vel = v
	w.loose_t = 0.0
	w.lock_id = by
	w.paws = 0
	w.helpers.clear()
	m.score_changed.emit()


func _return_home(w: Wheel, by: Rat) -> void:
	var r := m.rat_by_id(w.carrier)
	if r != null:
		r.haul = 0.0
		r.haul_tired = false
	w.state = HOME
	w.carrier = -1
	w.pos = home_spot(w.team)
	w.vel = Vector3.ZERO
	w.loose_t = 0.0
	w.lock_t = 0.0
	w.paws = 0
	w.helpers.clear()
	w.shoved = false
	m.fx.emit("wheel_return", w.pos, w.team)
	if by != null:
		m.toast.emit("%s snapped %s's wheel back home!" % [by.display_name, Match.TEAM_NAMES[w.team]], -1)
	else:
		m.toast.emit("%s's wheel rolled back home." % Match.TEAM_NAMES[w.team], -1)
	m.score_changed.emit()


func _score(w: Wheel, r: Rat) -> void:
	m.scores[r.team] += 1
	m.tally(r, "captures")
	m.fx.emit("wheel_capture", home_spot(r.team), r.team)
	m.toast.emit("%s CAPTURED %s's wheel for %s!  (%d-%d)" % [r.display_name, Match.TEAM_NAMES[w.team], Match.TEAM_NAMES[r.team],
		m.scores[0], m.scores[1]], -1)
	_return_home(w, null)   # (the captured wheel goes back on its own pedestal, ready to steal again)
	m.score_changed.emit()
	m._check_win(r.team)


# ---------------------------------------------------------------- network

func snapshot() -> Array:
	## [team, state, carrier, x, y, z, paws, helpers, loose_t] per wheel, then
	## [stalemate_t, spotlight].
	var out: Array = []
	for w in wheels:
		out.append([w.team, w.state, w.carrier, snappedf(w.pos.x, 0.01), snappedf(w.pos.y, 0.01), snappedf(w.pos.z, 0.01),
			w.paws, w.helpers.duplicate(), snappedf(w.loose_t, 0.1)])
	out.append([snappedf(stalemate_t, 0.1), spotlight])
	return out


func apply(data: Variant) -> void:
	if not on or not (data is Array) or (data as Array).size() < 3:
		return
	var a: Array = data
	for i in 2:
		var e: Array = a[i]
		var w := wheels[int(e[0])]
		w.state = int(e[1])
		w.carrier = int(e[2])
		w.pos = Vector3(float(e[3]), float(e[4]), float(e[5]))
		w.paws = int(e[6])
		w.helpers.assign(e[7])
		w.loose_t = float(e[8])
	stalemate_t = float(a[2][0])
	spotlight = bool(a[2][1])
	# (each rat's carrying shows from the wheels: the haul share itself only
	# matters to the carrier's own game, which gets it in its private packet)
	for r in m.rats:
		if not r.net_local:
			var cw := wheel_of(r)
			r.haul = haul_speed(cw.paws) if cw != null else 0.0
