class_name RubeSystem
extends RefCounted
## The transport gizmos: the Desk Fan (a wind tunnel), the Scissor Grabber
## (an accordion claw that takes cheese out of the air and sets it down
## behind itself), the Sticky Hand (slaps onto cheese and rats passing its
## front and reels them in) and the Binder-Clip Catapult (catches the first
## thing that lands on it - loose cheese, Moon Cheese, a rat, a lit Mobile
## TNT stick or a light machine - holds it CLIP_HOLD s, tensing, then snaps
## it up in a steep arc the way it faces).
##
## Each is a block (Blocks.FAN_* / GRAB_* / HAND_*, one per direction), so
## where they are and which way they face travels with the world. This keeps
## a list of them (rescan / on_block_changed, on servers and replicas alike),
## measures every fan's stream, and on the authority runs the arms.
##
## Fans move rats inside Rat.step (every Rat holds `winds`, so an online
## player's own game predicts it) and loose cheese in blow(), called from
## Match._step_pickups. Whatever an arm holds has `rig` set: no physics, and
## nobody picks it up, until the arm lets go.
##
## Effects (m.fx), which are also the audio hooks: "fan_boost", "scissor_extend",
## "scissor_clack", "scissor_drop", "sticky_whip", "sticky_schlack",
## "sticky_reel", "sticky_flick", "clip_catch", "clip_snap". RubeView animates
## the arms from them.

const KINDS := ["fan", "grabber", "stickyhand", "catapult", "longhand"]
const NONE := Vector3i(-9999, 0, 0)
const UP_ZONE := 0.22          # aim this close to the middle of a floor square: the fan blows straight up
const MID := Vector3(0.5, 0.5, 0.5)


class Arm:
	var kind := ""
	var cell := Vector3i.ZERO
	var dir := Vector3i.ZERO
	var cd := 0.0
	var phase := ""                    # "" waiting; "out" / "in" (grabber); "whip" / "reel" (sticky hand)
	var t := 0.0
	var pick: Match.Pickup = null      # the cheese it holds
	var rat := -1                      # (sticky hand) the rat it has slapped onto
	var from := Vector3.ZERO           # where it caught its target
	var reel := 0.3                    # (sticky hand) seconds this reel takes (a rat's: the time to the top of its yank)
	var busy: Dictionary = {}          # (sticky hand) target -> m.time it may be grabbed again
	var stick: DynamiteSystem.Stick = null   # (catapult) the lit Mobile TNT it holds
	var auto: Automaton = null         # (catapult) the machine it holds


var m: Match
var winds: Array = []          # every fan's stream: [origin, way it blows, reach, cell]; every Rat holds this same Array
var fans: Dictionary = {}      # cell -> Vector3i, the way it blows
var grabbers: Dictionary = {}  # cell -> Arm
var hands: Dictionary = {}     # cell -> Arm
var catapults: Dictionary = {} # cell -> Arm
var longhands: Dictionary = {} # cell -> Arm (the Long Sticky Hand)
var pinwheels: Dictionary = {} # cell -> true (Pinwheels: Match turns the cheese; RubeView spins the blades)
var _wind_t := 0.0
var _boosted: Dictionary = {}  # rat id -> true while its Paper Airplane is in a stream (one "fan_boost" per visit)


func _init(match_: Match) -> void:
	m = match_
	m.world.block_changed.connect(on_block_changed)


# ---------------------------------------------------------------- placing

static func facing(kind: String, aim: Dictionary, edge: Vector3, look: Vector3) -> Vector3:
	## Which way a gizmo placed at this aim will face: out from a wall; on a
	## floor or under a ceiling, toward the bright edge of the square (as
	## conveyors do); and a fan aimed at the middle of a floor square blows
	## straight up. The preview, the context card and the server all ask here.
	var n := Vector3(Vector3i(aim.get("normal", Vector3i.UP)))
	if absf(n.y) < 0.5:
		return n
	if kind == "fan" and n.y > 0.5 and aim.has("point"):
		var off := Vector3(aim["point"]) - (Vector3(Vector3i(aim["cell"])) + Vector3(0.5, 0.0, 0.5))
		if maxf(absf(off.x), absf(off.z)) < UP_ZONE:
			return Vector3.UP
	var flat := Vector3(edge.x, 0, edge.z)
	if flat.length() < 0.5:
		flat = Vector3(look.x, 0, look.z)
	if absf(flat.x) >= absf(flat.z):
		return Vector3(1 if flat.x >= 0.0 else -1, 0, 0)
	return Vector3(0, 0, 1 if flat.z >= 0.0 else -1)


static func walled(world: VoxelWorld, c: Vector3i) -> bool:
	## Is `c` a wall to air and to an arm: solid ground, or a Team Gate (even
	## one holding a ladder or a belt; a gate is a wall to anything loose).
	return Blocks.SOLID[world.get_cell(c)] == 1 or world.gate_at(c) >= 0


static func reach_from(world: VoxelWorld, cell: Vector3i, dir: Vector3i) -> float:
	## How far a fan in `cell` blowing along `dir` reaches: to the far side of
	## the last open block before solid ground or a gate, FAN_LEN blocks at
	## most. 0 when the block right in front of it is one.
	var open := 0
	for i in range(1, Config.FAN_LEN + 1):
		if walled(world, cell + dir * i):
			break
		open = i
	return float(open) + 0.5 if open > 0 else 0.0


static func stream_at(ws: Array, p: Vector3) -> int:
	## Which fan's stream `p` is in (an index into `ws`; -1: none). Where two
	## streams cross, the nearer fan wins: that is how one fan hands on to the next.
	var best := -1
	var best_f := INF
	for i in ws.size():
		var w: Array = ws[i]
		var far: float = w[2]
		if far <= 0.0:
			continue
		var rel: Vector3 = p - (w[0] as Vector3)
		var d: Vector3 = w[1]
		var f := rel.dot(d)
		if f < 0.3 or f > far or f >= best_f:
			continue
		if (rel - d * f).length_squared() > Config.FAN_RADIUS * Config.FAN_RADIUS:
			continue
		best = i
		best_f = f
	return best


static func carry_at(ws: Array, p: Vector3) -> Variant:
	## The velocity a fan's stream draws anything at `p` toward (along the
	## stream at FAN_CARRY, pulled to its middle line), or null outside every
	## stream. Loose cheese, rats and machines all use this, so they ride a
	## stream alike: it hovers them across a gap or carries them up a shaft.
	var i := stream_at(ws, p)
	if i < 0:
		return null
	var w: Array = ws[i]
	var rel: Vector3 = p - (w[0] as Vector3)
	var d: Vector3 = w[1]
	var lat := rel - d * rel.dot(d)
	return d * Config.FAN_CARRY - lat * Config.FAN_CENTER


static func wind_at(ws: Array, p: Vector3) -> Vector3:
	## The way the air blows at `p` (zero outside every fan's stream).
	if ws.is_empty():
		return Vector3.ZERO
	var i := stream_at(ws, p)
	return ws[i][1] if i >= 0 else Vector3.ZERO


static func zone_box(cell: Vector3i, dir: Vector3i) -> AABB:
	## A grabber's sensor zone / a sticky hand's strike zone, as a box (for the preview).
	var d := Vector3(dir)
	var side := Vector3(-d.z, 0, d.x)
	var c := Vector3(cell) + MID
	var a := c + d * Config.CLAW_NEAR - side * Config.CLAW_SIDE + Vector3(0, Config.CLAW_LOW, 0)
	var b := c + d * Config.CLAW_FAR + side * Config.CLAW_SIDE + Vector3(0, Config.CLAW_HIGH, 0)
	return AABB(a, Vector3.ZERO).expand(b)


static func drop_cell(world: VoxelWorld, cell: Vector3i, dir: Vector3i) -> Vector3i:
	## Where a Scissor Grabber sets cheese down: the block behind it; if that
	## is walled, on top of it; if that is walled too, on top of the grabber.
	## NONE when all three are (it then leaves cheese alone: set down inside a
	## block, the cheese would pop out through its top).
	var rear := cell - dir
	for c: Vector3i in [rear, rear + Vector3i.UP, cell + Vector3i.UP]:
		if not walled(world, c):
			return c
	return NONE


static func drop_point(world: VoxelWorld, cell: Vector3i, dir: Vector3i) -> Vector3:
	return Vector3(drop_cell(world, cell, dir)) + Vector3(0.5, 0.45, 0.5)


# ---------------------------------------------------------------- the list

func rescan() -> void:
	## Find every transport gizmo in the world (a new map, a loaded one, a
	## world that just arrived from the server).
	for a: Arm in grabbers.values() + hands.values() + catapults.values() + longhands.values():
		_let_go(a)
	fans.clear()
	grabbers.clear()
	hands.clear()
	catapults.clear()
	longhands.clear()
	pinwheels.clear()
	var data := m.world.data
	var at := data.find(Blocks.PINWHEEL)
	while at >= 0:
		var px := at % VoxelWorld.SX
		var prest := at / VoxelWorld.SX
		pinwheels[Vector3i(px, prest / VoxelWorld.SZ, prest % VoxelWorld.SZ)] = true
		at = data.find(Blocks.PINWHEEL, at + 1)
	for id in range(Blocks.FAN_XP, Blocks.HAND_ZN + 1) + range(Blocks.CLIP_XP, Blocks.CLIP_ZN + 1) + range(Blocks.LHAND_XP, Blocks.LHAND_ZN + 1):
		var i := data.find(id)
		while i >= 0:
			var x := i % VoxelWorld.SX
			var rest := i / VoxelWorld.SX
			_add(Vector3i(x, rest / VoxelWorld.SZ, rest % VoxelWorld.SZ), id)
			i = data.find(id, i + 1)
	_measure()


func on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if old_id == Blocks.PINWHEEL:
		pinwheels.erase(cell)
		m.pinwheel_flip.erase(cell)
	if new_id == Blocks.PINWHEEL:
		pinwheels[cell] = true
	if Blocks.is_rube(old_id):
		_forget(cell)
	if Blocks.is_rube(new_id):
		_add(cell, new_id)
	if Blocks.is_fan(old_id) or Blocks.is_fan(new_id):
		_measure()
	elif not fans.is_empty():
		_wind_t = 0.0   # (the ground changed: the streams are measured again next step)


func _add(cell: Vector3i, id: int) -> void:
	var dir := Blocks.rube_dir(id)
	if Blocks.is_fan(id):
		fans[cell] = dir
		return
	var a := Arm.new()
	a.kind = Blocks.rube_kind(id)
	a.cell = cell
	a.dir = dir
	if a.kind == "grabber":
		grabbers[cell] = a
	elif a.kind == "catapult":
		catapults[cell] = a
	elif a.kind == "longhand":
		longhands[cell] = a
	else:
		hands[cell] = a


func _forget(cell: Vector3i) -> void:
	fans.erase(cell)
	for book: Dictionary in [grabbers, hands, catapults, longhands]:
		if book.has(cell):
			_let_go(book[cell])
			book.erase(cell)


func _let_go(a: Arm) -> void:
	## Whatever the arm holds falls from where it is.
	if a.pick != null:
		a.pick.rig = false
		a.pick = null
	if a.stick != null:
		a.stick.clip = false
		a.stick = null
	if a.auto != null:
		a.auto.pinned = 0.0
		a.auto = null
	if a.rat >= 0 and a.kind == "catapult":
		var r := m.rat_by_id(a.rat)
		if r != null and r.clip_t > 0.0:
			r.clip_t = 0.0
			r.net_dirty = true
	a.rat = -1
	a.phase = ""
	a.t = 0.0


func _measure() -> void:
	## Every fan's stream, cut short by solid ground. `winds` is refilled in
	## place: the rats hold this very Array.
	winds.clear()
	for cell: Vector3i in fans:
		var dir: Vector3i = fans[cell]
		winds.append([Vector3(cell) + MID, Vector3(dir), reach_from(m.world, cell, dir), cell])


func reach(cell: Vector3i) -> float:
	for w: Array in winds:
		if Vector3i(w[3]) == cell:
			return w[2]
	return 0.0


# ---------------------------------------------------------------- each step

func step(dt: float) -> void:
	_wind_t -= dt
	if _wind_t <= 0.0:
		_wind_t = 0.25
		if not fans.is_empty():
			_measure()
	if m.replica:
		return
	for a: Arm in grabbers.values():
		_step_grabber(a, dt)
	for a: Arm in hands.values():
		_step_hand(a, dt)
	for a: Arm in catapults.values():
		_step_catapult(a, dt)
	for a: Arm in longhands.values():
		_step_long(a, dt)
	if fans.is_empty():
		_boosted.clear()
		return
	for r in m.rats:
		# a Paper Airplane sailing into a stream: the whoosh, once per visit
		var wind := Vector3.ZERO
		if r.gear == "glider" and r.glider_open and not r.on_floor:
			wind = wind_at(winds, r.center())
		if wind != Vector3.ZERO:
			if not _boosted.has(r.id):
				_boosted[r.id] = true
				m.fx.emit("fan_boost", r.center(), wind)
		else:
			_boosted.erase(r.id)


func blow(p: Match.Pickup, dt: float) -> bool:
	## Loose cheese (anything loose) in a fan's stream is carried along it at a
	## steady speed and drawn to its middle line: it hovers across a gap or up
	## a shaft, with no gravity while it is in there. True when `p` is in one.
	if winds.is_empty():
		return false
	var i := stream_at(winds, p.pos)
	if i < 0:
		p.fan = NONE
		return false
	var w: Array = winds[i]
	var d: Vector3 = w[1]
	p.vel = p.vel.move_toward(carry_at(winds, p.pos), Config.FAN_GRIP * dt)
	var cell: Vector3i = w[3]
	if p.fan != cell:
		p.fan = cell
		m.fx.emit("fan_boost", p.pos, d)
	_touched(p, cell)
	return true


func _touched(p: Match.Pickup, cell: Vector3i) -> void:
	## A transport gizmo handled this cheese: one more Cheese Express gizmo
	## (once each), and a Moon Cheese's 30 s untouched timer starts over.
	if MoonCheese.is_moon(p.kind) and p.moon_idle >= 0.0 and not p.express:
		p.moon_idle = Config.MOON_IDLE   # (in Express, MoonCheese.idle_out owns the timer: its stall fade must show)
	CheeseExpress.touch(m, p, cell, int(m.gizmo_team.get(cell, -1)))


func _in_zone(a: Arm, p: Vector3) -> bool:
	## Is `p` in the two blocks in front of the arm, with nothing solid between?
	var d := Vector3(a.dir)
	var rel := p - (Vector3(a.cell) + MID)
	var f := rel.dot(d)
	if f < Config.CLAW_NEAR or f > Config.CLAW_FAR:
		return false
	if rel.y < Config.CLAW_LOW or rel.y > Config.CLAW_HIGH:
		return false
	if absf(rel.dot(Vector3(-d.z, 0, d.x))) > Config.CLAW_SIDE:
		return false
	if walled(m.world, a.cell + a.dir):
		return false
	if f > 1.5 and walled(m.world, a.cell + a.dir * 2):
		return false
	return true


func _hold(a: Arm, p: Match.Pickup) -> void:
	a.pick = p
	a.from = p.pos
	if p.zip >= 0:
		m.zip.snatch(p)   # (plucked off a Clothespin Zip-Line's pin)
	p.rig = true
	p.vel = Vector3.ZERO
	p.relay_to = -1
	p.fan = NONE


func _holding(a: Arm) -> bool:
	## Still got it? (Banked, eaten by lava or scored while it hung there: no.)
	if a.pick != null and m.pickups.has(a.pick):
		return true
	_let_go(a)
	return false


func grab_path(a: Arm, k: float) -> Vector3:
	## Where the grabber's claw is, `k` (0..1) of the way through folding back:
	## from the catch, up over its base, down to the drop behind.
	var over := Vector3(a.cell) + Vector3(0.5, 1.2, 0.5)
	if k < 0.7:
		return a.from.lerp(over, k / 0.7)
	return over.lerp(drop_point(m.world, a.cell, a.dir), (k - 0.7) / 0.3)


func _step_grabber(a: Arm, dt: float) -> void:
	match a.phase:
		"":
			a.cd = maxf(0.0, a.cd - dt)
			if a.cd > 0.0 or drop_cell(m.world, a.cell, a.dir) == NONE:
				return
			for p in m.pickups:
				# cheese only: a rat in the zone is none of its business
				if p.rig or p.yank or not CheeseExpress.expressable(p) or not _in_zone(a, p.pos):
					continue
				_hold(a, p)   # (whatever speed it came in at is gone)
				a.phase = "out"
				a.t = 0.0
				_touched(p, a.cell)
				m.fx.emit("scissor_extend", Vector3(a.cell) + MID, [a.cell, a.from])
				return
		"out":
			if not _holding(a):
				return
			a.t += dt
			a.pick.pos = a.from
			a.pick.vel = Vector3.ZERO
			if a.t >= Config.CLAW_OUT:
				a.phase = "in"
				a.t = 0.0
				m.fx.emit("scissor_clack", a.from, a.cell)
		"in":
			if not _holding(a):
				return
			a.t += dt
			var k := minf(a.t / Config.CLAW_IN, 1.0)
			a.pick.pos = grab_path(a, k)
			a.pick.vel = Vector3.ZERO
			if k >= 1.0:
				var p := a.pick
				_touched(p, a.cell)
				m.fx.emit("scissor_drop", p.pos, a.cell)
				_let_go(a)
				a.cd = Config.CLAW_COOLDOWN


func _step_hand(a: Arm, dt: float) -> void:
	var d := Vector3(a.dir)
	match a.phase:
		"":
			a.cd = maxf(0.0, a.cd - dt)
			if a.cd > 0.0:
				return
			var roofed := walled(m.world, a.cell + Vector3i.UP)   # (no room over the spool to reel cheese up to)
			for p in m.pickups:
				if roofed or p.rig or p.yank or not CheeseExpress.expressable(p) or float(a.busy.get(p.uid, 0.0)) > m.time \
						or not _in_zone(a, p.pos):
					continue
				_hold(a, p)
				a.phase = "whip"
				a.t = 0.0
				_touched(p, a.cell)
				m.fx.emit("sticky_whip", Vector3(a.cell) + MID, [a.cell, a.from, -1])
				return
			for r in m.rats:
				# rats too, either team - but only ones in the air (jumping or falling past)
				if r.on_floor or r.on_ladder or r.in_water or r.flying or r.held_by >= 0 or r.in_barrel >= 0 or r.zip >= 0 \
						or r.operating != -1 or float(a.busy.get("r%d" % r.id, 0.0)) > m.time or not _in_zone(a, r.center()):
					continue
				a.rat = r.id
				a.from = r.center()
				a.phase = "whip"
				a.t = 0.0
				m.fx.emit("sticky_whip", Vector3(a.cell) + MID, [a.cell, a.from, r.id])
				return
		"whip":
			a.t += dt
			if a.rat < 0:
				if not _holding(a):
					return
				a.pick.pos = a.from
				a.pick.vel = Vector3.ZERO
			if a.t < Config.HAND_WHIP:
				return
			a.phase = "reel"
			a.t = 0.0
			if a.rat >= 0:
				var r := m.rat_by_id(a.rat)
				if r == null or r.held_by >= 0 or r.in_barrel >= 0:
					_let_go(a)
					a.cd = Config.HAND_REST
					return
				# the yank: up, to just over the top of the spool, and in toward it -
				# slowly enough to clear its edge on the way (the flick comes at the top)
				var rise := maxf(0.0, float(a.cell.y) + 1.15 - r.position.y) + Config.HAND_YANK_RISE
				var g := Rat.GRAVITY * r.gravity_scale
				var up := sqrt(2.0 * g * rise)
				a.reel = clampf(up / g, 0.12, 0.5)
				var edge := maxf(0.05, (r.center() - (Vector3(a.cell) + MID)).dot(d) - 0.5 - Rat.RADIUS)
				r.vel = -d * clampf(edge / (a.reel * 0.7), 2.5, Config.HAND_YANK) + Vector3(0, up, 0)
				r.knock = a.reel + 0.3
				r.on_floor = false
				r.slamming = false
				r.net_dirty = true
				a.busy["r%d" % r.id] = m.time + Config.HAND_TARGET_CD
				m.fx.emit("sticky_schlack", r.center(), a.cell)
				m.fx.emit("sticky_reel", Vector3(a.cell) + MID, [a.cell, r.id])
			else:
				m.fx.emit("sticky_schlack", a.from, a.cell)
				m.fx.emit("sticky_reel", Vector3(a.cell) + MID, [a.cell, -1])
		"reel":
			a.t += dt
			var k := minf(a.t / (Config.HAND_REEL if a.rat < 0 else a.reel), 1.0)
			if a.rat < 0:
				if not _holding(a):
					return
				a.pick.pos = a.from.lerp(Vector3(a.cell) + Vector3(0.5, 1.35, 0.5), k)
				a.pick.vel = Vector3.ZERO
			if k < 1.0:
				return
			if a.rat < 0:
				# the flick: a light toss back over the spool
				var p := a.pick
				a.busy[p.uid] = m.time + Config.HAND_TARGET_CD
				_touched(p, a.cell)
				_let_go(a)
				p.vel = -d * Config.HAND_FLICK + Vector3(0, Config.HAND_FLICK_UP, 0)
				m.fx.emit("sticky_flick", p.pos, a.cell)
			else:
				# a rat at the top of its yank: flicked on across the spool, onto the ledge behind
				var r := m.rat_by_id(a.rat)
				if r != null and r.held_by < 0 and r.in_barrel < 0 and not r.on_floor:
					r.vel = -d * Config.HAND_YANK_OVER + Vector3(0, maxf(r.vel.y, 1.0), 0)
					r.knock = 0.3
					r.net_dirty = true
					m.fx.emit("sticky_flick", r.center(), a.cell)
				_let_go(a)
			a.cd = Config.HAND_REST
			for key: Variant in a.busy.keys():
				if float(a.busy[key]) <= m.time:
					a.busy.erase(key)


# ---------------------------------------------------------------- the long sticky hand

const LONG_LIFT := 1.2    # how high the Long Sticky Hand lifts cheese over itself on the reel in
const LONG_CLEAR := 0.6   # how far over its block a yanked rat's lob goes


static func long_put_point(cell: Vector3i, dir: Vector3i) -> Vector3:
	## Where a Long Sticky Hand lets go of what it reeled in: just over the
	## front edge of its own block, the way it faces.
	return Vector3(cell) + MID + Vector3(dir) * 0.75 + Vector3(0, 0.45, 0)


func long_target_ok(a: Arm, p: Vector3) -> bool:
	## Can the Long Sticky Hand in `a` reach `p`: within LONG_HAND_REACH, not
	## in the lane in front of it (where it puts things down: it would only
	## grab them again), and nothing solid between.
	var mid := Vector3(a.cell) + MID
	var rel := p - mid
	if rel.length() > Config.LONG_HAND_REACH or rel.length() < 0.4:
		return false
	var d := Vector3(a.dir)
	var f := rel.dot(d)
	var side := (rel - d * f)
	side.y = 0.0
	if f > 0.2 and side.length() < 1.2:
		return false
	return clear_line(m.world, mid, p, a.cell)


static func clear_line(world: VoxelWorld, from: Vector3, to: Vector3, skip: Vector3i) -> bool:
	## Nothing solid (and no gate) on the straight line from `from` to `to`,
	## leaving out the cell `skip` and the cell `to` is in.
	var span := from.distance_to(to)
	var steps := maxi(1, ceili(span / 0.25))
	var end := Vector3i(to.floor())
	for i in range(1, steps):
		var c := Vector3i(from.lerp(to, float(i) / float(steps)).floor())
		if c != skip and c != end and walled(world, c):
			return false
	return true


func _long_rat_ok(a: Arm, r: Rat) -> bool:
	## Rats it may yank: an enemy of whoever built it whenever it is in reach;
	## a teammate (or anyone, for a gizmo nobody owns) only while in the air,
	## so it never drags your own side about as they walk past.
	if r.held_by >= 0 or r.in_barrel >= 0 or r.zip >= 0 or r.operating != -1 or r.on_ladder or r.in_water:
		return false
	var team := int(m.gizmo_team.get(a.cell, -1))
	if team < 0 or r.team == team:
		return not r.on_floor
	return true


func _step_long(a: Arm, dt: float) -> void:
	var d := Vector3(a.dir)
	match a.phase:
		"":
			a.cd = maxf(0.0, a.cd - dt)
			if a.cd > 0.0:
				return
			var mid := Vector3(a.cell) + MID
			var best_d := INF
			var best_p: Match.Pickup = null
			var best_r: Rat = null
			for p in m.pickups:
				if p.rig or p.yank or not CheeseExpress.expressable(p) or float(a.busy.get(p.uid, 0.0)) > m.time:
					continue
				var dist := mid.distance_to(p.pos)
				if dist < best_d and long_target_ok(a, p.pos):
					best_d = dist
					best_p = p
			for r in m.rats:
				if float(a.busy.get("r%d" % r.id, 0.0)) > m.time or not _long_rat_ok(a, r):
					continue
				var dist := mid.distance_to(r.center())
				if dist < best_d and long_target_ok(a, r.center()):
					best_d = dist
					best_r = r
					best_p = null
			if best_r != null:
				a.rat = best_r.id
				a.from = best_r.center()
			elif best_p != null:
				_hold(a, best_p)
				_touched(best_p, a.cell)
			else:
				return
			a.phase = "whip"
			a.t = 0.0
			a.reel = clampf(Config.LONG_HAND_REEL * best_d / Config.LONG_HAND_REACH, 0.18, Config.LONG_HAND_REEL)
			m.fx.emit("long_whip", Vector3(a.cell) + MID, [a.cell, a.from, a.rat, a.reel])
		"whip":
			a.t += dt
			if a.rat < 0:
				if not _holding(a):
					return
				a.pick.pos = a.from
				a.pick.vel = Vector3.ZERO
			if a.t < Config.LONG_HAND_WHIP:
				return
			a.phase = "reel"
			a.t = 0.0
			if a.rat >= 0:
				var r := m.rat_by_id(a.rat)
				if r == null or r.held_by >= 0 or r.in_barrel >= 0:
					_let_go(a)
					a.cd = Config.LONG_HAND_REST
					return
				# the yank: a throw that lands it on the square in front of the hand,
				# still moving the way the hand faces
				var land := Vector3(a.cell + a.dir) + Vector3(0.5, 0.0, 0.5)
				if walled(m.world, a.cell + a.dir):
					land.y += 1.0   # (a block in front: onto it)
				# (a lob high enough to clear the hand's own block on the way over)
				var g := Rat.GRAVITY * r.gravity_scale
				var apex := maxf(maxf(r.position.y, land.y), float(a.cell.y) + 1.0) + LONG_CLEAR
				var vy := sqrt(2.0 * g * maxf(apex - r.position.y, 0.05))
				var tt := vy / g + sqrt(2.0 * maxf(apex - land.y, 0.0) / g)
				var flat := Vector3(land.x - r.position.x, 0, land.z - r.position.z) / tt
				var v := flat + Vector3(0, vy, 0) + d * 1.0   # (still moving the way the hand faces as it lands)
				r.vel = v.limit_length(Config.MAX_FALL_SPEED)
				r.knock = tt + 0.15
				r.on_floor = false
				r.slamming = false
				r.net_dirty = true
				a.busy["r%d" % r.id] = m.time + Config.LONG_HAND_TARGET_CD
				m.fx.emit("sticky_schlack", r.center(), a.cell)
				m.fx.emit("long_reel", Vector3(a.cell) + MID, [a.cell, r.id])
			else:
				m.fx.emit("sticky_schlack", a.from, a.cell)
				m.fx.emit("long_reel", Vector3(a.cell) + MID, [a.cell, -1])
		"reel":
			a.t += dt
			var k := minf(a.t / (a.reel if a.rat < 0 else Config.LONG_HAND_RAT_AIR), 1.0)
			if a.rat < 0:
				if not _holding(a):
					return
				var put := long_put_point(a.cell, a.dir)
				var lift := Vector3(0, sin(k * PI) * LONG_LIFT, 0)   # (an arc up over the reel on the way in)
				a.pick.pos = a.from.lerp(put, k) + lift
				a.pick.vel = Vector3.ZERO
			if k < 1.0:
				return
			if a.rat < 0:
				# set down at its front, moving the way it faces
				var p := a.pick
				a.busy[p.uid] = m.time + Config.LONG_HAND_TARGET_CD
				_touched(p, a.cell)
				_let_go(a)
				p.vel = d * Config.LONG_HAND_PUT + Vector3(0, Config.LONG_HAND_PUT_UP, 0)
				m.fx.emit("long_put", p.pos, a.cell)
			else:
				_let_go(a)
			a.cd = Config.LONG_HAND_REST
			for key: Variant in a.busy.keys():
				if float(a.busy[key]) <= m.time:
					a.busy.erase(key)


# ---------------------------------------------------------------- the catapult

static func clip_seat(cell: Vector3i) -> Vector3:
	## Where a Binder-Clip Catapult holds what it caught: in its jaws, on top.
	return Vector3(cell) + Vector3(0.5, 1.0, 0.5)


static func on_clip(cell: Vector3i, p: Vector3) -> bool:
	## Is `p` (a rat's feet, a cheese, a stick) resting on the catapult in `cell`?
	var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	return absf(p.x - top.x) < 0.55 and absf(p.z - top.z) < 0.55 and p.y > top.y - 0.15 and p.y < top.y + 0.75


func clip_launch(dir: Vector3i) -> Vector3:
	## The catapult's throw: steep, up and a little forward.
	var up := Config.CLIP_UP * (Config.SUPER_SPRING if m.has_mutator("super_springs") else 1.0)
	return Vector3(dir) * Config.CLIP_OUT + Vector3(0, up, 0)


func _step_catapult(a: Arm, dt: float) -> void:
	var seat := clip_seat(a.cell)
	match a.phase:
		"":
			a.cd = maxf(0.0, a.cd - dt)
			if a.cd > 0.0 or walled(m.world, a.cell + Vector3i.UP):
				return
			for p in m.pickups:
				if p.rig or p.yank or p.vel.y > 1.0 or not CheeseExpress.expressable(p) or not on_clip(a.cell, p.pos):
					continue
				_hold(a, p)
				_clip_caught(a, p.pos)
				_touched(p, a.cell)
				return
			for r in m.rats:
				if r is Automaton or r.held_by >= 0 or r.in_barrel >= 0 or r.zip >= 0 or r.operating != -1 or r.flying \
						or r.printing > 0.0 or r.clip_t > 0.0 or r.vel.y > 1.0 or not on_clip(a.cell, r.position):
					continue
				a.rat = r.id
				r.clip_t = Config.CLIP_HOLD
				r.clip_at = seat
				r.position = seat
				r.vel = Vector3.ZERO
				r.slamming = false
				r.net_dirty = true
				_clip_caught(a, seat)
				return
			for s: DynamiteSystem.Stick in m.dynamite.sticks:
				if s.impulse or s.whiteout or s.held_by >= 0 or s.clip or s.vel.y > 1.0 or not on_clip(a.cell, s.pos):
					continue
				a.stick = s
				s.clip = true
				s.vel = Vector3.ZERO
				s.resting = false
				_clip_caught(a, seat)
				return
			if m.menagerie.live():
				for au: Automaton in m.menagerie.autos:
					if au.hp <= 0.0 or au.is_boss() or au.held_by >= 0 or au.vel.y > 1.0 or not on_clip(a.cell, au.position):
						continue
					a.auto = au
					au.pinned = Config.CLIP_HOLD + 0.1
					au.stun = maxf(au.stun, Config.CLIP_HOLD + 0.1)
					au.vel = Vector3.ZERO
					_clip_caught(a, seat)
					return
		"hold":
			a.t += dt
			# keep what it holds in its jaws (a rat that pressed Jump has broken free)
			if a.pick != null:
				if not _holding(a):
					_clip_reset(a)
					return
				a.pick.pos = seat + Vector3(0, 0.15, 0)
				a.pick.vel = Vector3.ZERO
			elif a.rat >= 0:
				var r := m.rat_by_id(a.rat)
				if r == null or r.clip_t <= 0.0:
					a.rat = -1
					_clip_reset(a)
					return
				r.position = seat
				r.vel = Vector3.ZERO
			elif a.stick != null:
				if not m.dynamite.sticks.has(a.stick):
					a.stick = null
					_clip_reset(a)
					return
				a.stick.pos = seat + Vector3(0, 0.12, 0)
				a.stick.vel = Vector3.ZERO
			elif a.auto != null:
				if a.auto.hp <= 0.0 or not m.menagerie.autos.has(a.auto):
					a.auto = null
					_clip_reset(a)
					return
				a.auto.position = seat
				a.auto.vel = Vector3.ZERO
			else:
				_clip_reset(a)
				return
			if a.t >= Config.CLIP_HOLD:
				_clip_fire(a)
		"settle":
			a.t += dt
			if a.t >= Config.CLIP_RESET:
				a.phase = ""
				a.t = 0.0


func _clip_caught(a: Arm, at: Vector3) -> void:
	a.phase = "hold"
	a.t = 0.0
	a.from = at
	m.fx.emit("clip_catch", Vector3(a.cell) + MID, [a.cell, a.rat])


func _clip_reset(a: Arm) -> void:
	## Nothing left to throw (a rat jumped out, the cheese was banked...): the
	## handles fold back, and it waits CLIP_RESET before catching again.
	_let_go(a)
	a.phase = "settle"
	a.t = 0.0
	a.cd = 0.0
	m.fx.emit("clip_free", clip_seat(a.cell), [a.cell, -1])


func _clip_fire(a: Arm) -> void:
	var v := clip_launch(a.dir)
	var seat := clip_seat(a.cell)
	var who := -1
	if a.pick != null:
		var p := a.pick
		_touched(p, a.cell)
		a.pick.rig = false
		a.pick = null
		p.pos = seat + Vector3(0, 0.3, 0)
		p.vel = v
		p.skid = true
	elif a.rat >= 0:
		var r := m.rat_by_id(a.rat)
		if r != null:
			who = r.id
			r.clip_t = 0.0
			r.position = seat + Vector3(0, 0.05, 0)
			r.vel = v
			r.flung = true        # (it flies like a thrown cheese: no air drag unless steered)
			r.spring_skid = true  # (and skids to a stop on landing, as thrown cheese does)
			r.knock = 0.25
			r.on_floor = false
			r.jumps_left = 1   # (the double jump is still there at the top)
			r.net_dirty = true
		a.rat = -1
	elif a.stick != null:
		a.stick.clip = false
		a.stick.pos = seat + Vector3(0, 0.3, 0)
		a.stick.vel = v
		a.stick.resting = false
		a.stick.spring_cd = 0.3
		a.stick = null
	elif a.auto != null:
		var au := a.auto
		au.pinned = 0.0
		au.stun = 0.0
		au.position = seat + Vector3(0, 0.05, 0)
		au.vel = v   # (the same throw as everything else)
		au.flung = true
		au.spring_skid = true
		au.knock = 1.2
		au.on_floor = false
		a.auto = null
	m.fx.emit("clip_snap", seat, [a.cell, who])
	a.phase = "settle"
	a.t = 0.0
