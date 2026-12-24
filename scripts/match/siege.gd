class_name SiegeSystem
extends RefCounted
## Siege machinery: Scrap Cannon, Wrecking Crane, Bulldozer.
## A machine occupies one grid cell as a solid block (so terrain collision,
## placement rules and the pantograph treat it like any obstacle) plus a
## Machine record with its aim, operator and motion. Machines never drive:
## conveyors under or beside them shove them along one block at a time, and
## ice lets them keep sliding. Everything here is deterministic kinematics -
## no rigid bodies - so it cannot explode, jitter or desync.

const CRANE_MAST := 3.6      # pivot height above the machine cell
const CRANE_REACH := 2.5     # boom length
const CRANE_CABLE := 3.0
const BALL_RADIUS := 0.45
const SHOT_GRAVITY := 14.0


class Machine:
	var uid := 0
	var kind := Blocks.CANNON
	var cell := Vector3i.ZERO
	var team := 0
	var owner := -1
	var yaw := 0.0
	var pitch := 0.35
	var operator := -1
	var cd := 0.0
	var move_cd := 0.0
	var slide := Vector3i.ZERO
	var under := Blocks.AIR          # what the machine is parked on top of (AIR or a HIGHWAY layer)
	var theta := 0.0      # crane swing angle (0 = hanging straight down)
	var omega := 0.0
	var smashed: Dictionary = {}   # crane: cells the ball already hit on this pass (Vector3i -> true)
	var recoil := 0.0     # presentation hint
	var passenger := -1   # cannon: the rat curled up in the barrel, waiting to be fired
	var neutral := false  # a map's neutral machine (MapGizmos): whoever takes its controls claims it for their team
	var bolted := false   # part of the map: it can't be picked up


class Shot:
	var uid := 0
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var owner := -1
	var team := 0
	var life := 6.0


var m: Match
var machines: Dictionary = {}     # Vector3i cell -> Machine
var shots: Array[Shot] = []
var _moving := false


func _init(p_match: Match) -> void:
	m = p_match


# ---------------------------------------------------------------- lifecycle

func register(cell: Vector3i, kind: int, rat: Rat) -> Machine:
	var mc := Machine.new()
	mc.uid = m.take_uid()
	mc.kind = kind
	mc.cell = cell
	mc.team = rat.team
	mc.owner = rat.id
	mc.yaw = rat.yaw if kind != Blocks.DOZER else snappedf(rat.yaw, PI / 2.0)   # a bulldozer faces a grid side
	machines[cell] = mc
	return mc


func add_fixed(cell: Vector3i, kind: int, yaw: float) -> Machine:
	## A machine that comes with the map (the lobby's cannon battery): anyone
	## may operate it there, nobody owns it.
	var mc := Machine.new()
	mc.uid = m.take_uid()
	mc.kind = kind
	mc.cell = cell
	mc.yaw = yaw
	machines[cell] = mc
	return mc


func on_block_changed(cell: Vector3i, _old: int, new_id: int) -> void:
	if _moving or not machines.has(cell):
		return
	var mc: Machine = machines[cell]
	if new_id != mc.kind:
		_free_operator(mc)
		_eject(mc)
		machines.erase(cell)


func by_uid(uid: int) -> Machine:
	for mc: Machine in machines.values():
		if mc.uid == uid:
			return mc
	return null


func try_pickup(rat: Rat, cell: Vector3i) -> String:
	var mc: Machine = machines.get(cell)
	if mc == null:
		return "That machine is jammed"
	if mc.bolted:
		return "It's bolted to the map"
	if mc.team != rat.team:
		return "That's the other team's machine - blow up its conveyors instead"
	if mc.operator != -1:
		return "Someone is operating it"
	var item: String = {Blocks.CANNON: "cannon", Blocks.CRANE: "crane", Blocks.DOZER: "dozer"}[mc.kind]
	if int(rat.gadgets.get(item, 0)) >= 2 and not m.free_mode:
		return "You can't carry another one"
	var under := mc.under
	m.world.set_block(cell, Blocks.AIR)
	if under == Blocks.HIGHWAY:
		m.world.set_block(cell, Blocks.HIGHWAY)
	rat.gadgets[item] = int(rat.gadgets.get(item, 0)) + 1
	m.fx.emit("break", Vector3(cell), mc.kind)
	return ""


func try_operate(rat: Rat, cell: Vector3i) -> String:
	if m.remote != null:
		return m.remote.act("operate", [cell])
	var mc: Machine = machines.get(cell)
	if mc == null:
		return "Nothing to operate there"
	if m.over or rat.stun > 0.0 or rat.held_by >= 0:
		return "Can't do that right now"
	if mc.team != rat.team and not m.lobby and not mc.neutral:
		return "That machine belongs to the other team"
	if mc.operator != -1 and mc.operator != rat.id:
		return "Someone else is at the controls"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.center()) > 3.2:
		return "Get closer to operate it"
	release(rat)
	_claim(mc, rat)
	mc.operator = rat.id
	rat.operating = mc.uid
	m.fx.emit("ability", rat.position, "operate")
	return ""


func _claim(mc: Machine, rat: Rat) -> void:
	## A neutral machine (MapGizmos) is whoever's took it last: its shots, ball
	## and blade side with that team until the other side takes it back.
	if not mc.neutral or mc.team == rat.team or m.lobby:
		return
	mc.team = rat.team
	m.fx.emit("siege_claim", Vector3(mc.cell) + Vector3(0.5, 1.0, 0.5), rat.team)
	m.toast.emit("%s claimed the %s for %s!" % [rat.display_name, Blocks.block_name(mc.kind), Match.TEAM_NAMES[rat.team]], -1)


func release(rat: Rat) -> void:
	if rat.in_barrel != -1 and m.remote == null:
		var bmc := by_uid(rat.in_barrel)
		if bmc != null and bmc.passenger == rat.id:
			_eject(bmc)
		rat.in_barrel = -1
	if rat.operating == -1:
		return
	if m.remote != null:
		m.remote.act("release", [])
		return
	var mc := by_uid(rat.operating)
	if mc != null and mc.operator == rat.id:
		mc.operator = -1
	rat.operating = -1


func _free_operator(mc: Machine) -> void:
	if mc.operator != -1:
		var r := m.rat_by_id(mc.operator)
		if r != null:
			r.operating = -1
		mc.operator = -1


# ---------------------------------------------------------------- the barrel

func try_climb_in(rat: Rat, cell: Vector3i) -> String:
	## Rat-launching: curl up in your team's Scrap Cannon (with one cheese at
	## most) so a teammate at the controls can fire you across the map.
	if m.remote != null:
		return m.remote.act("barrel_in", [cell])
	if rat.zip >= 0:
		return "Let go of the clothesline first"
	var mc: Machine = machines.get(cell)
	if mc == null or mc.kind != Blocks.CANNON:
		return "Only a Scrap Cannon has a barrel to climb into"
	if m.over or rat.stun > 0.0 or rat.knock > 0.0:
		return "Can't do that right now"
	if mc.team != rat.team and not m.lobby and not (mc.neutral and mc.operator == -1):
		return "That cannon belongs to the other team"
	if mc.operator == rat.id:
		return "You're at its controls - a teammate has to fire you"
	if mc.passenger != -1 and mc.passenger != rat.id:
		return "Someone is already in the barrel"
	if rat.carried > Config.BARREL_MAX_CHEESE:
		return "Too much cheese to fit in the barrel - %d at most" % Config.BARREL_MAX_CHEESE
	if rat.hands_full() or rat.held_by >= 0 or rat.flying:
		return "Can't squeeze in like that"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.center()) > 3.2:
		return "Get closer to climb in"
	release(rat)
	_claim(mc, rat)
	mc.passenger = rat.id
	rat.in_barrel = mc.uid
	rat.spring_skid = false
	rat.vel = Vector3.ZERO
	pin_passenger(mc, rat)
	m.fx.emit("barrel_in", barrel_seat(mc), rat.team)
	return ""


func climb_out(rat: Rat) -> String:
	if m.remote != null:
		return m.remote.act("barrel_out", [])
	var mc := by_uid(rat.in_barrel)
	if mc == null or mc.passenger != rat.id:
		rat.in_barrel = -1
		return ""
	_eject(mc)
	return ""


func _eject(mc: Machine) -> void:
	## The passenger hops out on top of the cannon (it moved, broke, the rat
	## got bonked or just wanted out).
	if mc.passenger == -1:
		return
	var r := m.rat_by_id(mc.passenger)
	mc.passenger = -1
	if r == null or r.in_barrel != mc.uid:
		return
	r.in_barrel = -1
	r.position = Vector3(mc.cell) + Vector3(0.5, 1.02, 0.5)
	r.vel = Vector3(0, 5.0, 0)
	r.on_floor = false
	r.unstick()


static func barrel_seat(mc: Machine) -> Vector3:
	## Where a passenger's feet sit: curled up in the barrel, ears poking out.
	return Vector3(mc.cell) + Vector3(0.5, 0.75, 0.5)


func pin_passenger(mc: Machine, r: Rat) -> void:
	r.position = barrel_seat(mc)
	r.vel = Vector3.ZERO
	r.on_floor = true
	r.yaw = mc.yaw


static func launch_velocity(mc: Machine) -> Vector3:
	return aim_dir(mc) * Config.CANNON_RAT_SPEED


func _launch(mc: Machine, r: Rat, gunner: Rat) -> void:
	mc.passenger = -1
	r.in_barrel = -1
	r.position = muzzle(mc) - Vector3(0, Rat.HEIGHT * 0.5, 0)
	if r.blocked():
		r.unstick()
	r.vel = launch_velocity(mc)
	r.on_floor = false
	m.count(r, "cannon")
	r.knock = Config.CANNON_RAT_KNOCK   # (momentum, not steering, for the first stretch)
	r.flung = true   # (thrown by a gizmo: it coasts as a cheese would, as every launcher's throw does)
	r.yaw = mc.yaw
	m.fx.emit("rat_launch", muzzle(mc), {"team": mc.team, "rat": r.id, "by": gunner.id})


func _machine_of(rat: Rat) -> Machine:
	if rat.operating == -1:
		return null
	var mc := by_uid(rat.operating)
	return mc if (mc != null and mc.operator == rat.id) else null


# ---------------------------------------------------------------- controls

func aim(rat: Rat, yaw: float, pitch: float) -> void:
	if m.remote != null:
		m.remote.aim_machine(yaw, pitch)
		return
	var mc := _machine_of(rat)
	if mc == null:
		return
	if mc.kind == Blocks.DOZER:
		return   # the bulldozer is turned with turn(), not by looking around
	mc.yaw = yaw
	mc.pitch = clampf(pitch, -0.15, 1.2)


func turn(rat: Rat, step: int) -> String:
	## Bulldozer: a quarter turn left (-1) or right (+1). The pilot's A / D.
	if m.remote != null:
		return m.remote.act("turn_machine", [step])
	var mc := _machine_of(rat)
	if mc == null or mc.kind != Blocks.DOZER or step == 0:
		return ""
	mc.yaw = snappedf(mc.yaw, PI / 2.0) - signf(step) * PI / 2.0   # yaw grows to the left
	m.fx.emit("dozer_turn", Vector3(mc.cell) + Vector3(0.5, 0.5, 0.5), null)
	return ""


static func ball_power(id: int) -> int:
	## Dig-hit damage of one solid wrecking-ball impact, by material:
	## dirt and other soft stuff go in one, stone-like blocks in two,
	## obsidian in four. (Gates are handled separately: Config.GATE_HP hits.)
	var h := int(Blocks.HITS[id])
	if h <= 0:
		return 0
	if id == Blocks.OBSIDIAN:
		return (h + 3) / 4
	if h <= 3:
		return h
	return (h + 1) / 2


func fire(rat: Rat) -> String:
	## Primary action of whatever the rat is operating. "wait" = on cooldown.
	if m.remote != null:
		return m.remote.act("fire", [])
	var mc := _machine_of(rat)
	if mc == null:
		return "You aren't operating a machine"
	if m.over:
		return "Match is over"
	if mc.cd > 0.0:
		return "wait"
	if mc.kind == Blocks.CANNON and mc.passenger == -1:
		var loaded := barrel_cheese(mc)
		if not loaded.is_empty():
			# loose cheese sitting in the barrel: fire it instead of a ball (free) - Cheese Express
			mc.cd = Config.CANNON_COOLDOWN
			mc.recoil = 1.0
			for p in loaded:
				p.pos = muzzle(mc)
				p.vel = aim_dir(mc) * Config.EXPRESS_CANNON_SPEED
				CheeseExpress.touch(m, p, "c%d" % mc.uid, mc.team, rat.id)
			m.fx.emit("cannon", muzzle(mc), null)
			return ""
	match mc.kind:
		Blocks.CANNON when mc.passenger != -1:
			# a teammate is in the barrel: fire them instead of a ball (free)
			var r := m.rat_by_id(mc.passenger)
			if r == null or r.in_barrel != mc.uid:
				mc.passenger = -1
				return "The barrel is empty"
			mc.cd = Config.CANNON_COOLDOWN
			mc.recoil = 1.0
			_launch(mc, r, rat)
		Blocks.CANNON:
			if not m.unlimited():
				if m.menagerie.available(rat) < Config.CANNON_SCRAP:
					return "Each shot costs %d scrap - mine some first" % Config.CANNON_SCRAP
				m._pay(rat, Config.CANNON_SCRAP)
			mc.cd = Config.CANNON_COOLDOWN
			mc.recoil = 1.0
			var s := Shot.new()
			s.uid = m.take_uid()
			s.pos = muzzle(mc)
			s.vel = aim_dir(mc) * Config.CANNON_SPEED
			s.owner = rat.id
			s.team = mc.team
			shots.append(s)
			m.fx.emit("cannon", s.pos, null)
		Blocks.CRANE:
			mc.cd = 0.45
			# pump the swing in whichever way the ball is already travelling
			var push := 1.0 if mc.omega >= -0.15 else -1.0
			mc.omega = clampf(mc.omega + push * 1.5, -3.4, 3.4)
			m.fx.emit("crane", ball_pos(mc), null)
		Blocks.DOZER:
			mc.cd = Config.DOZER_COOLDOWN
			mc.recoil = 1.0
			var hit := 0
			for c in dozer_cells(mc):
				var id := m.world.get_cell(c)
				if m.damage_block(rat, c, m.gizmo_hit(c, Config.DOZER_HIT, Config.DOZER_GIZMO_HIT), true):
					hit += 1
					m.fx.emit("break", Vector3(c), id)
				elif m.world.damage.has(c):
					m.fx.emit("hit", Vector3(c), {"id": m.world.get_cell(c), "ratio": 0.5})
			m.fx.emit("dozer", Vector3(mc.cell) + Vector3(facing(mc)), hit)
	return ""


func barrel_cheese(mc: Machine) -> Array[Match.Pickup]:
	## Loose cheese resting in (on top of) a cannon's barrel: the next shot
	## fires it (up to BARREL_MAX_CHEESE at once).
	var out: Array[Match.Pickup] = []
	var c := Vector3(mc.cell) + Vector3(0.5, 0.0, 0.5)
	for p in m.pickups:
		if not CheeseExpress.expressable(p) or p.relay_to >= 0 or p.rig or p.zip >= 0 or out.size() >= Config.BARREL_MAX_CHEESE:
			continue
		var dy := p.pos.y - c.y
		if Vector2(p.pos.x - c.x, p.pos.z - c.z).length() < 0.75 and dy > -0.2 and dy < 1.8:
			out.append(p)
	return out


static func aim_dir(mc: Machine) -> Vector3:
	return Vector3(-sin(mc.yaw) * cos(mc.pitch), sin(mc.pitch), -cos(mc.yaw) * cos(mc.pitch))


static func muzzle(mc: Machine) -> Vector3:
	return Vector3(mc.cell) + Vector3(0.5, 1.25, 0.5) + aim_dir(mc) * 1.0


static func facing(mc: Machine) -> Vector3i:
	## Yaw snapped to the four grid directions (bulldozer blade).
	var f := Vector3(-sin(mc.yaw), 0, -cos(mc.yaw))
	if absf(f.x) >= absf(f.z):
		return Vector3i(1 if f.x > 0.0 else -1, 0, 0)
	return Vector3i(0, 0, 1 if f.z > 0.0 else -1)


static func dozer_cells(mc: Machine) -> Array[Vector3i]:
	var f := facing(mc)
	var side := Vector3i(f.z, 0, f.x)
	var out: Array[Vector3i] = []
	for w in range(-1, 2):
		for h in 2:
			out.append(mc.cell + f + side * w + Vector3i(0, h, 0))
	return out


static func ball_pos(mc: Machine) -> Vector3:
	var fwd := Vector3(-sin(mc.yaw), 0, -cos(mc.yaw))
	var tip := Vector3(mc.cell) + Vector3(0.5, CRANE_MAST, 0.5) + fwd * CRANE_REACH
	return tip + (fwd * sin(mc.theta) - Vector3.UP * cos(mc.theta)) * CRANE_CABLE


func predict(mc: Machine, points := 14) -> Array[Vector3]:
	## Cannon aiming preview: the arc the next shot would fly.
	var out: Array[Vector3] = []
	var p := muzzle(mc)
	var v := aim_dir(mc) * Config.CANNON_SPEED
	var g := SHOT_GRAVITY * m.gravity()
	var rider: Rat = m.rat_by_id(mc.passenger) if mc.passenger != -1 else null
	var every := 4
	if rider == null and not barrel_cheese(mc).is_empty():
		v = aim_dir(mc) * Config.EXPRESS_CANNON_SPEED   # (cheese in the barrel flies as loose cheese does)
		g = m.loose_gravity()
	if rider != null:
		v = launch_velocity(mc)   # a loaded rat flies its own (rat-gravity) arc
		g = Rat.GRAVITY * rider.gravity_scale
		every = 8   # (a rat flies much further: the dots spread out to cover it)
	for i in points * every:
		v.y -= g * 0.03
		if rider != null:   # (the speed above a run bleeds off in the air, as it does for the rat)
			var hv := Vector2(v.x, v.z)
			if hv.length() > Config.MAX_RUN_SPEED * 0.25:
				hv = hv.normalized() * maxf(Config.MAX_RUN_SPEED * 0.25, hv.length() - Config.MOMENTUM_AIR_DRAG * 0.03)
				v.x = hv.x
				v.z = hv.y
		p += v * 0.03
		if i % every == every - 1:
			out.append(p)
		if m.world.solid_point(p):
			out.append(p)
			break
	return out


# ---------------------------------------------------------------- simulation

func step(dt: float) -> void:
	for mc: Machine in machines.values():
		mc.cd = maxf(0.0, mc.cd - dt)
		mc.move_cd = maxf(0.0, mc.move_cd - dt)
		mc.recoil = maxf(0.0, mc.recoil - dt * 4.0)
		if mc.operator != -1:
			var r := m.rat_by_id(mc.operator)
			if r == null or r.stun > 0.0 or r.knock > 0.0 or (Vector3(mc.cell) + Vector3(0.5, 0.5, 0.5)).distance_to(r.center()) > 4.0:
				_free_operator(mc)
		if mc.passenger != -1:
			var p := m.rat_by_id(mc.passenger)
			if p == null or p.in_barrel != mc.uid:
				mc.passenger = -1
			elif p.stun > 0.0 or p.knock > 0.0 or p.carried > Config.BARREL_MAX_CHEESE or p.held_by >= 0:
				_eject(mc)
			else:
				pin_passenger(mc, p)
		if mc.kind == Blocks.CRANE:
			_swing(mc, dt)
		if mc.move_cd <= 0.0:
			_transport(mc)
	for i in range(shots.size() - 1, -1, -1):
		if _fly(shots[i], dt):
			shots.remove_at(i)


func _transport(mc: Machine) -> void:
	var w := m.world
	var below := w.get_cell(mc.cell + Vector3i(0, -1, 0))
	# gravity first: a machine with nothing under it drops a block
	if Blocks.SOLID[below] == 0 and not Blocks.is_conveyor(below) and mc.cell.y > 1:
		if _relocate(mc, mc.cell + Vector3i(0, -1, 0), 0.12):
			mc.slide = Vector3i.ZERO
		return
	var dir := Vector3i.ZERO
	var under := w.live(mc.cell + Vector3i(0, -1, 0))   # (a jammed belt moves nothing)
	if Blocks.is_conveyor(under):
		dir = Vector3i(Blocks.conveyor_dir(under))
	elif not w.jam.has(mc.cell + Vector3i(0, -1, 0)):
		# a conveyor beside the machine also drives it: either standing next to
		# it, or laid into the floor next to it (the usual way conveyors are placed)
		for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
				Vector3i(1, -1, 0), Vector3i(-1, -1, 0), Vector3i(0, -1, 1), Vector3i(0, -1, -1)]:
			var id := w.live(mc.cell + n)
			if Blocks.is_conveyor(id):
				dir = Vector3i(Blocks.conveyor_dir(id))
				break
	if dir == Vector3i.ZERO and mc.slide != Vector3i.ZERO and below == Blocks.ICE:
		dir = mc.slide   # still gliding across ice
	if dir == Vector3i.ZERO or not _relocate(mc, mc.cell + dir, Config.MACHINE_MOVE_TIME):
		mc.slide = Vector3i.ZERO
		return
	mc.slide = dir if w.get_cell(mc.cell + Vector3i(0, -1, 0)) == Blocks.ICE else Vector3i.ZERO


func _relocate(mc: Machine, dest: Vector3i, time: float) -> bool:
	## Moves a machine one cell if the destination is clear. Ownership, aim,
	## swing state and operator all travel with it.
	var w := m.world
	var onto := w.get_cell(dest)
	if not VoxelWorld.in_bounds(dest) or dest.y < 1 or (onto != Blocks.AIR and onto != Blocks.HIGHWAY):
		return false
	if MapGenerator.in_any_base(dest, 0.5):
		return false
	var rider: Rat = m.rat_by_id(mc.operator) if mc.operator != -1 else null
	for r in m.rats:
		if r.id != mc.passenger and r.overlaps_cell(dest):
			return false
	var delta := Vector3(dest - mc.cell)
	_moving = true
	w.set_block(mc.cell, mc.under if Blocks.SOLID[w.get_cell(mc.cell + Vector3i.DOWN)] == 1 else Blocks.AIR)     # a highway it was parked on reappears behind it
	mc.under = onto
	machines.erase(mc.cell)
	mc.cell = dest
	machines[dest] = mc
	w.set_block(dest, mc.kind)
	_moving = false
	mc.move_cd = time
	if rider != null and not rider.blocked_at(rider.position + delta):
		rider.position += delta   # the operator rides along
	return true


const BALL_KEEP_BROKE := 0.85     # swing speed kept after smashing a block to pieces
const BALL_KEEP_HELD := 0.6       # ...after hitting one that held (it still goes through)


func _swing(mc: Machine, dt: float) -> void:
	## Damped pendulum, integrated in small fixed slices. The ball never
	## bounces off or sticks: it smashes through whatever is in its way, block
	## after block. Each block it meets is hit once per pass, in proportion to
	## its speed, and each costs it some of that speed; a slow ball passes
	## through without harm.
	var slices := 3
	var h := dt / float(slices)
	for i in slices:
		var was := mc.omega
		mc.omega += (-(SHOT_GRAVITY * m.gravity() / CRANE_CABLE) * sin(mc.theta) - 0.22 * mc.omega) * h
		mc.theta = clampf(mc.theta + mc.omega * h, -1.45, 1.45)
		if signf(mc.omega) != signf(was):
			mc.smashed.clear()   # turned round: the next pass hits everything afresh
		if absf(mc.omega) < 0.25:
			continue
		var ball := ball_pos(mc)
		var fwd := Vector3(-sin(mc.yaw), 0, -cos(mc.yaw))
		var tangent := (fwd * cos(mc.theta) + Vector3.UP * sin(mc.theta)) * signf(mc.omega)
		var side := fwd.cross(Vector3.UP)
		var up := tangent.cross(side).normalized()
		var speed := absf(mc.omega) * CRANE_CABLE
		# the ball's leading face: its front point and four around it
		var lead := ball + tangent * BALL_RADIUS
		for probe: Vector3 in [lead, lead + side * 0.3, lead - side * 0.3, lead + up * 0.3, lead - up * 0.3]:
			if not m.world.solid_point(probe):
				continue
			var cell := Vector3i(floori(probe.x), floori(probe.y), floori(probe.z))
			if cell == mc.cell or mc.smashed.has(cell):
				continue
			mc.smashed[cell] = true
			if speed < Config.CRANE_MIN_SPEED:
				continue   # too slow to hurt anything: it just passes
			var id := m.world.get_cell(cell)
			var broke := false
			if m.world.gate_at(cell) >= 0:
				m.hit_gate(cell, 1)   # the gate takes the blow, not whatever is inside it
				m.fx.emit("clang", Vector3(cell), id)
			elif ball_power(id) > 0:
				# (a team's gizmo takes far more: CRANE_GIZMO_HIT, up to ..._MAX at a full swing)
				var vs_gizmo := roundi(lerpf(Config.CRANE_GIZMO_HIT, Config.CRANE_GIZMO_HIT_MAX, clampf(inverse_lerp(Config.CRANE_MIN_SPEED, 3.4 * CRANE_CABLE, speed), 0.0, 1.0)))
				broke = m.damage_block(m.rat_by_id(mc.operator if mc.operator >= 0 else mc.owner), cell, m.gizmo_hit(cell, ball_power(id), vs_gizmo), true)
				if broke:
					m.fx.emit("break", Vector3(cell), id)
				else:
					m.fx.emit("hit", Vector3(cell), {"id": id, "ratio": float(m.world.damage.get(cell, 0)) / maxf(1.0, float(Blocks.HITS[id]))})
			m.fx.emit("thud", ball, speed)
			mc.omega *= BALL_KEEP_BROKE if broke else BALL_KEEP_HELD
			speed = absf(mc.omega) * CRANE_CABLE
		if speed > 2.5 and m.menagerie.live():
			# the wrecking ball through a pack of machines
			for a: Automaton in m.menagerie.autos.duplicate():
				if a.knock <= 0.0 and a.center().distance_to(ball) < BALL_RADIUS + a.body_r + 0.2:
					a.vel = tangent * minf(speed, 9.0) + Vector3(0, 4.0, 0)
					a.knock = 0.5
					m.menagerie.damage_auto(a, Config.MM_BALL_DMG * minf(speed / 6.0, 1.5), m.rat_by_id(mc.operator if mc.operator >= 0 else mc.owner))
		if speed > 2.5:
			for r in m.rats:
				var foe := r.team != mc.team or (m.lobby and r.id != mc.operator)
				if foe and r.knock <= 0.0 and r.shield_t <= 0.0 and r.center().distance_to(ball) < BALL_RADIUS + 0.45:
					r.vel = (tangent * minf(speed, 9.0) + Vector3(0, 5.0, 0)) * m.launch_power()
					r.knock = 0.5
					r.on_floor = false
					m.knock_loose(r)
					m.fx.emit("bonk", r.position, null)


func _fly(s: Shot, dt: float) -> bool:
	## Returns true when the shot is spent.
	s.life -= dt
	if s.life <= 0.0:
		return true
	var steps := maxi(1, ceili(s.vel.length() * dt / 0.25))
	var h := dt / float(steps)
	for i in steps:
		s.vel.y -= SHOT_GRAVITY * m.gravity() * h
		s.pos += s.vel * h
		if s.pos.y < -4.0:
			return true
		if m.world.barrier_x >= 0 and s.pos.x >= m.world.barrier_x and s.pos.x < m.world.barrier_x + 2:
			m.fx.emit("impact", s.pos, Blocks.SETUP_WALL)   # (the Setup Phase wall, all the way up)
			return true
		for r in m.rats:
			var foe := r.team != s.team or (m.lobby and r.id != s.owner)   # in the playground, anyone but the gunner
			if foe and r.center().distance_to(s.pos) < 0.6:
				if r.shield_t > 0.0:
					m.fx.emit("shield_block", r.position, null)   # the ball glances off the shield
					return true
				r.vel = (s.vel.normalized() * Config.CANNON_PUSH + Vector3(0, Config.CANNON_LIFT, 0)) * m.launch_power()
				r.knock = 0.6
				r.on_floor = false
				m.knock_loose(r)
				m.fx.emit("bonk", r.position, null)
				return true
		if m.menagerie.live():
			# Mechanical Menagerie: a cannonball that hits a machine hurts it
			for a: Automaton in m.menagerie.autos:
				if a.center().distance_to(s.pos) < a.body_r + 0.45:
					a.vel = s.vel.normalized() * 7.0 + Vector3(0, 3.0, 0)
					a.knock = 0.4
					m.menagerie.damage_auto(a, Config.MM_CANNON_DMG, m.rat_by_id(s.owner))
					_impact(s)
					return true
		if m.world.solid_point(s.pos):
			_impact(s)
			return true
	return false


func _impact(s: Shot) -> void:
	var cell := Vector3i(floori(s.pos.x), floori(s.pos.y), floori(s.pos.z))
	var shooter := m.rat_by_id(s.owner)
	m.fx.emit("impact", s.pos, m.world.get_cell(cell))
	if m.lobby and cell == MapGenerator.LOBBY_BULL:
		m.bullseye(shooter)
	# a 3x3x3 blast: the struck block takes CANNON_HIT dig hits, the six
	# touching it two, the edges and corners one
	# (a team's gizmo anywhere in the splash takes CANNON_GIZMO_HIT instead)
	m.damage_block(shooter, cell, m.gizmo_hit(cell, Config.CANNON_HIT, Config.CANNON_GIZMO_HIT), true)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				var n := absi(dx) + absi(dy) + absi(dz)
				if n > 0:
					var near := cell + Vector3i(dx, dy, dz)
					m.damage_block(shooter, near, m.gizmo_hit(near, 2 if n == 1 else 1, Config.CANNON_GIZMO_HIT), true)
	# and it shoves the other team's rats near it away
	var centre := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	m.menagerie.on_blast(centre, Config.CANNON_SPLASH, 0.8, s.owner)   # (machines nearby: hurt and thrown)
	for r in m.rats:
		var foe := r.team != s.team or (m.lobby and r.id != s.owner)
		var d := r.center().distance_to(centre)
		if not foe or d > Config.CANNON_SPLASH or r.shield_t > 0.0 or r.operating != -1:
			continue
		var away := (r.center() - centre)
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3(-s.vel.x, 0, -s.vel.z).normalized()
		var f := 1.0 - 0.5 * d / Config.CANNON_SPLASH   # full right by it, half at the edge
		r.vel = (away * Config.CANNON_PUSH * 0.75 + Vector3(0, Config.CANNON_LIFT, 0)) * f * m.launch_power()
		r.knock = maxf(r.knock, 0.4)
		r.on_floor = false
		m.knock_loose(r)   # (the splash bonks: one cheese, or the wheel, flies loose)
		m.fx.emit("bonk", r.position, null)


# ---------------------------------------------------------------- persistence

func to_save() -> Array:
	var out := []
	for mc: Machine in machines.values():
		out.append({"kind": mc.kind, "cell": mc.cell, "team": mc.team, "owner": mc.owner, "yaw": mc.yaw, "pitch": mc.pitch, "under": mc.under,
			"neutral": mc.neutral, "bolted": mc.bolted})
	return out


static func _angle(v: Variant, instead: float) -> float:
	return v if v is float and is_finite(v) else instead


func from_save(list: Variant) -> void:
	## Rebuilds machine records after a map load; ignores anything malformed
	## or not backed by a matching machine block in the grid.
	machines.clear()
	shots.clear()
	for r in m.rats:
		r.operating = -1
	if list is Array:
		for e: Variant in list:
			if not (e is Dictionary) or not (e.get("cell") is Vector3i) or not (e.get("kind") is int):
				continue
			var cell: Vector3i = e["cell"]
			if not VoxelWorld.in_bounds(cell) or m.world.get_cell(cell) != int(e["kind"]) or not Blocks.is_machine(int(e["kind"])):
				continue
			var mc := Machine.new()
			mc.uid = m.take_uid()
			mc.kind = int(e["kind"])
			mc.cell = cell
			mc.neutral = is_same(e.get("neutral"), true)   # (the map's own machine: anyone's until somebody takes it)
			mc.bolted = is_same(e.get("bolted"), true)
			mc.team = clampi(NetServer.whole(e.get("team"), 0), -1 if mc.neutral else 0, 1)
			mc.owner = NetServer.whole(e.get("owner"), -1)
			mc.yaw = _angle(e.get("yaw"), 0.0)
			mc.pitch = _angle(e.get("pitch"), 0.35)
			var under := NetServer.whole(e.get("under"), Blocks.AIR)   # (a highway it was parked on; older saves: air)
			mc.under = under if under == Blocks.HIGHWAY else Blocks.AIR
			machines[cell] = mc
	# a machine block without a record would be an unusable ghost: remove it
	for id: int in [Blocks.CANNON, Blocks.CRANE, Blocks.DOZER]:
		for cell2: Vector3i in m.find_blocks(id):
			if not machines.has(cell2):
				m.world.set_block(cell2, Blocks.AIR)
