class_name GrappleSystem
## Rat Grapple Gloves (gear). Wearing them, R picks up the nearest teammate
## in reach (never an enemy) and carries them overhead - or a live hazard:
## a lit Mobile TNT stick or Impulse Grenade, or a Wind-up Decoy (anyone's;
## its fuse keeps burning in your hands), or it yanks loose cheese, scrap
## or a stash a few blocks off (a ledge, a pit) flying into your arms. In the
## Mechanical Menagerie they also pick up a machine (never a boss): it drops
## any cheese it carries, can't fight while held, wriggles free after
## GRAB_MOB_FREE s, and thrown it hurts itself and whatever it lands among.
## Hold R to charge a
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
	if rat.hands_full() or rat.held_by >= 0 or rat.stun > 0.0:
		return ""
	if m.capture.carrying(rat):
		return "Your paws are full of cheese"
	if rat.gear_cd > m.cd_slack(rat):
		return "Grapple Gloves recharging (%.0f s)" % ceilf(rat.gear_cd)
	var best: Rat = null
	var best_d := Config.GRAB_REACH
	var face := Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	var thing: Variant = _nearest_thing(rat, face)
	if thing != null:
		best_d = minf(best_d, rat.center().distance_to(_thing_pos(thing)))
	for t in m.rats:
		if t == rat or t.team != rat.team or t.held_by >= 0 or t.holding >= 0 or t.operating != -1 or t.printing > 0.0:
			continue
		var to := t.center() - rat.center()
		var d := to.length()
		if d > best_d:
			continue
		if d > 0.6 and Vector3(to.x, 0, to.z).normalized().dot(face) < -0.2:
			continue   # (not right behind us)
		if not m.in_view(rat, t) or not (_clear_line(rat.eye(), t.center()) or _clear_line(rat.eye(), t.eye())):
			continue   # (nor through a wall)
		best = t
		best_d = d
	if best == null and thing != null:
		return _grab_thing(rat, thing)
	if best == null:
		return "Nothing close enough to grab (teammates, machines, lit TNT, wind-ups, loose cheese - never enemies)"
	m.siege.release(best)
	rat.holding = best.id
	best.held_by = rat.id
	best.held_t = 0.0
	best.vel = Vector3.ZERO
	best.position = hold_point(rat)
	best.clip_t = 0.0   # (out of a catapult's jaws)
	rat.play_action("use", 0.3)
	m.fx.emit("grab", best.position, best.id)
	return ""


func throw_held(rat: Rat, dir: Vector3, charge: float) -> String:
	if m.remote != null:
		rat.gear_cd = Config.GRAB_COOLDOWN   # (the server starts the same cooldown)
		return m.remote.act("throw", [dir, clampf(charge, 0.0, 1.0)])
	if rat.held_obj != "":
		return _throw_thing(rat, dir, charge)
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


# ---------------------------------------------------------------- live hazards and loose loot

func _nearest_thing(rat: Rat, face: Vector3) -> Variant:
	## The closest thing other than a teammate the gloves could take: a
	## Mobile TNT stick (or Impulse Grenade not stuck to a rat), a Wind-up
	## Decoy, or loose cheese / scrap / a stash to yank. null if none.
	var best: Variant = null
	var best_d := INF
	var eye := rat.center()
	for s in m.dynamite.sticks:
		if s.held_by >= 0 or s.stuck_to != null:
			continue
		var d := eye.distance_to(s.pos)
		if d <= Config.GRAB_ITEM_REACH and d < best_d and _in_front(rat, face, s.pos) and _clear_line(eye, s.pos):
			best = s
			best_d = d
	for w in m.windup.walkers:
		if w.held_by >= 0:
			continue
		var d := eye.distance_to(w.body.center())
		if d <= Config.GRAB_ITEM_REACH and d < best_d and _in_front(rat, face, w.body.center()) and _clear_line(eye, w.body.center()):
			best = w
			best_d = d
	if m.menagerie != null and m.menagerie.live():
		for au in m.menagerie.autos:
			if not grabbable(au):
				continue
			var d := eye.distance_to(au.center()) - au.body_r
			if d <= Config.GRAB_MOB_REACH and d < best_d and _in_front(rat, face, au.center()) and m.world.line_of_sight(eye, au.center()):
				best = au
				best_d = d
	for p in m.pickups:
		if p.relay_to >= 0 or p.rig or (p.lock_id == rat.id and p.lock_t > 0.0) or MoonCheese.is_moon(p.kind):
			continue   # (Celestial Moon Cheese: far too hot to grab)
		if p.kind == "cheese" and rat.carried >= rat.capacity():
			continue
		var d := eye.distance_to(p.pos)
		if d <= Config.GRAB_YANK_REACH and d < best_d and _in_front(rat, face, p.pos) and _clear_line(eye, p.pos):
			best = p
			best_d = d
	return best


static func grabbable(a: Automaton) -> bool:
	## A machine the gloves can pick up: not a boss, not clipped onto a rat,
	## not already in someone's hands.
	return a.hp > 0.0 and not a.is_boss() and a.mites_on < 0 and a.held_by < 0


func _in_front(rat: Rat, face: Vector3, at: Vector3) -> bool:
	var to := at - rat.center()
	return Vector2(to.x, to.z).length() < 0.6 or Vector3(to.x, 0, to.z).normalized().dot(face) > 0.2


func _clear_line(a: Vector3, b: Vector3) -> bool:
	## Nothing solid between the gloves and what they yank.
	var n := maxi(1, ceili(a.distance_to(b) / 0.3))
	for i in range(1, n):
		if m.world.solid_point(a.lerp(b, float(i) / float(n))):
			return false
	return true


static func _thing_pos(thing: Variant) -> Vector3:
	if thing is Automaton:
		return (thing as Automaton).center()
	if thing is DynamiteSystem.Stick:
		return (thing as DynamiteSystem.Stick).pos
	if thing is WindupSystem.Walker:
		return (thing as WindupSystem.Walker).body.center()
	return (thing as Match.Pickup).pos


func _grab_thing(rat: Rat, thing: Variant) -> String:
	if thing is Match.Pickup:
		# loose loot: a yank sends it flying into your arms (caught like a pass)
		var p := thing as Match.Pickup
		p.relay_to = rat.id
		p.relay_t = 0.0
		p.yank = true
		CheeseExpress.clear(p)   # (in a rat's paws, as good as: the Express streak ends)
		p.vel = m.relay_velocity(p.pos, rat.center())
		rat.gear_cd = Config.GRAB_YANK_COOLDOWN
		rat.play_action("use", 0.3)
		m.fx.emit("yank", p.pos, rat.team)
		return ""
	m.siege.release(rat)
	if thing is DynamiteSystem.Stick:
		var s := thing as DynamiteSystem.Stick
		s.held_by = rat.id
		s.clip = false   # (out of a catapult's jaws)
		s.stuck = false
		s.resting = false
		s.vel = Vector3.ZERO
		rat.held_obj = "tnt"
		rat.held_uid = s.uid
	elif thing is Automaton:
		var au := thing as Automaton
		au.held_by = rat.id
		au.held_t = 0.0
		au.thrown_by = -1
		au.vel = Vector3.ZERO
		au.state = ""
		au.bite_t = 0.0
		au.build_t = 0.0
		au.provoked_by = rat.id
		au.provoked_t = m.time
		if au.cheese > 0:
			m.menagerie.drop_cheese(au)
			m.toast.emit(MenagerieSystem.LOOSE_LINE, -1)
		rat.held_obj = "mob"
		rat.held_uid = au.uid
	else:
		var w := thing as WindupSystem.Walker
		w.held_by = rat.id
		w.body.vel = Vector3.ZERO
		rat.held_obj = "windup"
		rat.held_uid = w.uid
	_pin_thing(rat)
	rat.play_action("use", 0.3)
	m.fx.emit("grab", hold_point(rat), -1)
	return ""


func _held_thing(rat: Rat) -> Variant:
	## The stick or wind-up this rat holds, or null (it went off, or was let go).
	if rat.held_obj == "tnt":
		for s in m.dynamite.sticks:
			if s.uid == rat.held_uid and s.held_by == rat.id:
				return s
	elif rat.held_obj == "windup":
		var w := m.windup.by_uid(rat.held_uid)
		if w != null and w.held_by == rat.id:
			return w
	elif rat.held_obj == "mob" and m.menagerie != null:
		var au := m.menagerie.by_uid(rat.held_uid)
		if au != null and au.hp > 0.0 and au.held_by == rat.id:
			return au
	return null


func _pin_thing(rat: Rat) -> void:
	var thing: Variant = _held_thing(rat)
	var at := hold_point(rat)
	if thing is DynamiteSystem.Stick:
		var s := thing as DynamiteSystem.Stick
		s.pos = at + Vector3(0, 0.25, 0)
		s.vel = rat.vel
	elif thing is WindupSystem.Walker:
		var b := (thing as WindupSystem.Walker).body
		b.position = at
		if b.blocked():
			b.position = rat.position + Vector3(-sin(rat.yaw), 0, -cos(rat.yaw)) * 0.65
		b.vel = rat.vel
		b.on_floor = false
		b.yaw = rat.yaw
	elif thing is Automaton:
		var au := thing as Automaton
		au.position = at
		if au.blocked():
			au.position = rat.position + Vector3(-sin(rat.yaw), 0, -cos(rat.yaw)) * 0.65
			if au.blocked():
				au.position = rat.position
		au.vel = rat.vel
		au.on_floor = false
		au.yaw = rat.yaw
		au.wish = Vector3.ZERO
		au.stun = maxf(au.stun, 0.2)   # (held: it can't think or bite)


func _clear_thing(rat: Rat) -> void:
	rat.held_obj = ""
	rat.held_uid = -1


func _throw_thing(rat: Rat, dir: Vector3, charge: float) -> String:
	var thing: Variant = _held_thing(rat)
	_clear_thing(rat)
	rat.gear_cd = Config.GRAB_COOLDOWN
	if thing == null:
		return ""
	var v := throw_velocity(dir, charge)
	if thing is DynamiteSystem.Stick:
		var s := thing as DynamiteSystem.Stick
		s.held_by = -1
		s.owner = rat.id   # (whipped back: the blast is the thrower's now)
		s.vel = v
		s.age = 0.0
		if m.world.solid_point(s.pos):
			s.pos = rat.eye()
	elif thing is Automaton:
		var au := thing as Automaton
		au.held_by = -1
		au.held_t = 0.0
		au.vel = v
		au.on_floor = false
		au.knock = 0.5
		au.stun = maxf(au.stun, 0.5)
		au.thrown_by = rat.id
		au.thrown_t = 0.0
		if au.blocked():
			au.position = rat.position
			au.unstick()
	else:
		var w := thing as WindupSystem.Walker
		w.held_by = -1
		var flat := Vector3(dir.x, 0, dir.z)
		if flat.length() > 0.05:
			w.dir = flat.normalized()   # it marches on the way it was thrown
		w.body.vel = v
		w.body.on_floor = false
		w.body.knock = 0.25
		if w.body.blocked():
			w.body.position = rat.position
			w.body.unstick()
	rat.play_action("attack", 0.3)
	m.fx.emit("throw", hold_point(rat), null)
	return ""


func drop_obj(rat: Rat) -> void:
	## Bonked, stunned, sent home...: the stick or wind-up falls where it is.
	var thing: Variant = _held_thing(rat)
	_clear_thing(rat)
	rat.gear_cd = Config.GRAB_COOLDOWN
	if thing is DynamiteSystem.Stick:
		var s := thing as DynamiteSystem.Stick
		s.held_by = -1
		s.vel = Vector3(0, 2.0, 0)
		if m.world.solid_point(s.pos):
			s.pos = rat.eye()
	elif thing is WindupSystem.Walker:
		var w := thing as WindupSystem.Walker
		w.held_by = -1
		w.body.vel = Vector3(0, 2.0, 0)
		if w.body.blocked():
			w.body.position = rat.position
			w.body.unstick()
	elif thing is Automaton:
		var au := thing as Automaton
		au.held_by = -1
		au.held_t = 0.0
		au.vel = Vector3(0, 2.0, 0)
		au.stun = maxf(au.stun, 0.3)
		if au.blocked():
			au.position = rat.position
			au.unstick()


func step(dt: float) -> void:
	## Authority: carried rats ride over their carriers; carriers who get
	## knocked about drop them; bots wriggle free.
	for c in m.rats:
		if c.held_obj == "":
			continue
		if _held_thing(c) == null:
			_clear_thing(c)   # (it went off in your hands, or was blown away)
		elif c.stun > 0.0 or c.knock > 0.0 or c.gear != "gloves" or c.operating != -1 or c.in_barrel != -1:
			drop_obj(c)
		else:
			var held: Variant = _held_thing(c)
			if held is Automaton:
				(held as Automaton).held_t += dt
				if (held as Automaton).held_t > Config.GRAB_MOB_FREE:
					drop_obj(c)   # (it wriggled free)
					m.fx.emit("break_free", (held as Automaton).position, null)
					continue
			_pin_thing(c)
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
