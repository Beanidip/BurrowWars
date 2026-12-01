class_name GrappleSystem
## Rat Grapple Gloves (gear). Wearing them, R picks up the nearest teammate
## in reach (never an enemy) and carries them overhead; hold R to charge a
## throw (an arc shows where they'll fly) and let go to throw. Letting go (a throw,
## a drop, a break-free) starts a GRAB_COOLDOWN before the next pickup.
## The carrier walks a little slower. The rat being carried keeps any cheese
## it holds, and breaks free by pressing jump GRAB_BREAK_PRESSES times within
## GRAB_BREAK_WINDOW seconds (bots wriggle free after a few seconds).
##
## The authority decides who holds whom; a player's own game is told through
## its private data and follows (the carried player's game pins its rat over
## the carrier, the carrier's shows the arc).

var m: Match


func _init(p_match: Match) -> void:
	m = p_match


static func throw_velocity(dir: Vector3, charge: float) -> Vector3:
	## Where a throw sends the carried rat: along the aim, harder the longer
	## R was held, always with a little lift.
	var d := dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, -1)
	var speed := lerpf(Config.THROW_MIN_SPEED, Config.THROW_MAX_SPEED, clampf(charge, 0.0, 1.0))
	return d * speed + Vector3(0, Config.THROW_LIFT, 0)


static func predict(world: VoxelWorld, carrier: Rat, dir: Vector3, charge: float, points: int) -> Array[Vector3]:
	## The arc a throw would take right now: one point every 0.07 s until it
	## meets the ground (for the preview dots).
	var out: Array[Vector3] = []
	var p := hold_point(carrier) + Vector3(0, Rat.HEIGHT * 0.5, 0)
	var v := throw_velocity(dir, charge)
	var g := Rat.GRAVITY * carrier.gravity_scale
	for i in points * 3:
		var dt := 0.07
		p += v * dt
		v.y -= g * dt
		if world.solid_point(p) or p.y < 0.0:
			out.append(p)
			break
		if i % 3 == 2 or i < 3:
			out.append(p)
		if out.size() >= points:
			break
	return out


static func hold_point(carrier: Rat) -> Vector3:
	return carrier.position + Vector3(0, Rat.HEIGHT + 0.12, 0)


func try_grab(rat: Rat) -> String:
	if m.remote != null:
		return m.remote.act("grab", [])
	if rat.gear != "gloves":
		return "You need the Rat Grapple Gloves"
	if rat.holding >= 0 or rat.held_by >= 0 or rat.stun > 0.0:
		return ""
	if rat.gear_cd > m.cd_slack(rat):
		return "Grapple Gloves recharging (%.0f s)" % ceilf(rat.gear_cd)
	var best: Rat = null
	var best_d := Config.GRAB_REACH
	var face := Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	for t in m.rats:
		if t == rat or t.team != rat.team or t.held_by >= 0 or t.holding >= 0 or t.operating != -1:
			continue
		var to := t.center() - rat.center()
		var d := to.length()
		if d > best_d:
			continue
		if d > 0.6 and Vector3(to.x, 0, to.z).normalized().dot(face) < -0.2:
			continue   # (not right behind us)
		best = t
		best_d = d
	if best == null:
		return "No teammate close enough to grab (enemies can't be grabbed)"
	m.siege.release(best)
	rat.holding = best.id
	best.held_by = rat.id
	best.held_t = 0.0
	best.vel = Vector3.ZERO
	best.position = hold_point(rat)
	rat.play_action("use", 0.3)
	m.fx.emit("grab", best.position, best.id)
	return ""


func throw_held(rat: Rat, dir: Vector3, charge: float) -> String:
	if m.remote != null:
		rat.gear_cd = Config.GRAB_COOLDOWN   # (the server starts the same cooldown)
		return m.remote.act("throw", [dir, clampf(charge, 0.0, 1.0)])
	var t := m.rat_by_id(rat.holding)
	if t == null:
		rat.holding = -1
		return ""
	_let_go(rat, t)
	if t.blocked():
		t.position = rat.position   # (held in a low tunnel: thrown from where the carrier stands)
		t.unstick()
	t.vel = throw_velocity(dir, charge)
	t.on_floor = false
	t.knock = 0.25
	rat.play_action("attack", 0.3)
	m.fx.emit("throw", t.position, null)
	return ""


func break_free(rat: Rat) -> String:
	if m.remote != null:
		return m.remote.act("break_free", [])
	var c := m.rat_by_id(rat.held_by)
	if c == null:
		rat.held_by = -1
		return ""
	_let_go(c, rat)
	var away := Vector3(-sin(c.yaw), 0, -cos(c.yaw))
	rat.vel = away * 3.0 + Vector3(0, 6.0, 0)
	rat.on_floor = false
	m.fx.emit("break_free", rat.position, null)
	return ""


func drop(carrier: Rat) -> void:
	## The carrier was bonked, stunned, sent home...: the carried rat falls.
	var t := m.rat_by_id(carrier.holding)
	if t == null:
		carrier.holding = -1
		return
	_let_go(carrier, t)
	t.vel = Vector3(0, 2.0, 0)
	if t.blocked():
		t.position = carrier.position
		t.unstick()


func _let_go(carrier: Rat, held: Rat) -> void:
	carrier.holding = -1
	carrier.gear_cd = Config.GRAB_COOLDOWN   # no picking up again for a moment
	held.held_by = -1
	held.held_t = 0.0
	held.free_presses = 0


func step(dt: float) -> void:
	## Authority: carried rats ride over their carriers; carriers who get
	## knocked about drop them; bots wriggle free.
	for r in m.rats:
		if r.held_by >= 0:
			var holder := m.rat_by_id(r.held_by)
			if holder == null or holder.holding != r.id:
				r.held_by = -1   # (the carrier left, or let go some other way)
				r.held_t = 0.0
	for c in m.rats:
		if c.holding < 0:
			continue
		var t := m.rat_by_id(c.holding)
		if t == null or t.held_by != c.id:
			c.holding = -1
			continue
		if c.stun > 0.0 or c.knock > 0.0 or c.gear != "gloves" or c.operating != -1:
			drop(c)
			continue
		if not can_pin(t, c):
			_let_go(c, t)   # (a Scout can't carry a teammate through the Setup Phase wall: they're left on this side)
			t.vel = Vector3.ZERO
			continue
		t.held_t += dt
		if t.is_bot and t.net_peer == 0 and t.held_t > Config.BOT_BREAK_FREE:
			break_free(t)
			continue
		pin(t, c)


func can_pin(held: Rat, carrier: Rat) -> bool:
	## During the Setup Phase a rat that can't pass the wall can't be carried
	## into it or to the other side of it.
	if m.world.barrier_x < 0 or held.wall_pass:
		return true
	var to := hold_point(carrier)
	var bx := float(m.world.barrier_x)
	var in_wall := to.x + Rat.RADIUS > bx and to.x - Rat.RADIUS < bx + 2.0
	return not in_wall and SetupPhase.side(to) == SetupPhase.side(held.position)


func pin(held: Rat, carrier: Rat) -> void:
	## Over the carrier's head (or beside it, under a low ceiling).
	held.position = hold_point(carrier)
	if held.blocked():
		held.position = carrier.position + Vector3(-sin(carrier.yaw), 0, -cos(carrier.yaw)) * 0.65
		if held.blocked():
			held.position = carrier.position
	held.vel = carrier.vel
	held.on_floor = false
	held.yaw = carrier.yaw


func note_jump(rat: Rat, now_s: float) -> void:
	## A carried rat pressed jump: GRAB_BREAK_PRESSES of them inside
	## GRAB_BREAK_WINDOW seconds breaks free.
	if now_s - rat.free_first > Config.GRAB_BREAK_WINDOW:
		rat.free_first = now_s
		rat.free_presses = 0
	rat.free_presses += 1
	if rat.free_presses >= Config.GRAB_BREAK_PRESSES:
		rat.free_presses = 0
		break_free(rat)
