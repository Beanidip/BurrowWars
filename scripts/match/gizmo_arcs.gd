class_name GizmoArcs
## Gizmo paths: where a gizmo that moves things (springs, angle springs, wall
## springs, conveyors, cannons, Desk Fans, Scissor Grabbers, Sticky Hands,
## teleporters) will send a rat, a mob or a cheese. GizmoArcView draws them in
## rainbow chalk: bright while you place one (and while you aim a cannon),
## softer for every placed gizmo near you while the paths are on (R, or hold
## Back on a controller; Settings > Show gizmo paths).
##
## A rat's path is not worked out with a formula: a hidden "ghost" rat is
## dropped onto the gizmo and run through the real Rat movement code (the same
## springs, air drag, fans and walls a real rat meets), so the chalk can't
## drift away from what actually happens. Mobs and loose cheese follow the
## same path: every spring gives a fixed throw from the middle of its square
## (Rat.angle_launch / spring_launch / wall_kick), and a thrown rat or cheese
## flies with the same gravity. Where a cheese would still land more than a
## block from the rat's landing, a cheese-coloured dot marks it.
##
## Everything here only READS the world. A preview of a gizmo you haven't
## placed yet writes its block into the world data for the length of one call
## (no signals, no remesh) and puts the old byte back before returning.

const STEP := 1.0 / 60.0      # the match's tick
const RECORD_EVERY := 2       # a path point every 2 ticks (30 a second)
const MAX_TIME := 4.0         # seconds a ghost is followed at most
const BELT_MOST := 48         # belt cells followed along one line
const CHEESE_GAP := 1.0       # blocks between the rat's and the cheese's landing before the dot shows
const LIFT := 0.12            # the chalk runs this far above a rat's feet (it lands ON the floor)

const GHOST_ID := -999


static func is_mover(id: int) -> bool:
	## Does a block of this id move rats, mobs or cheese (a gizmo with a path)?
	return id == Blocks.SPRING or id == Blocks.WALL_SPRING or Blocks.is_angle_spring(id) \
		or Blocks.is_conveyor(id) or Blocks.is_rube(id) or Blocks.is_elbow(id) or Blocks.is_pinwheel(id)


static func has_preview(gadget: String) -> bool:
	## Gadgets in hand that get a placing preview (the cannon's arc shows while you aim it).
	return gadget in ["spring", "aspring", "wallspring", "conveyor", "fan", "grabber", "stickyhand", "catapult", "longhand", "elbow"]


# ---------------------------------------------------------------- paths

static func path_for(m: Match, cell: Vector3i, team := 0) -> Dictionary:
	## The path of the gizmo in `cell` (as the world has it now). Returns
	## {"lines": [PackedVector3Array, ...], "cheese": Vector3 or null, "end": bool};
	## empty for a block that moves nothing. "end" marks the last point of the
	## first line as a landing (a small chalk ring is drawn there).
	var id := m.world.get_cell(cell)
	var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	if id == Blocks.SPRING:
		# dropped straight onto it: the rise to the top of the bounce
		var pts := ghost_run(m, top + Vector3(0, 0.02, 0), Vector3(0, -1.0, 0), 0.0, Vector3.ZERO, team, true)
		return {"lines": [_apex_only(pts)], "cheese": null, "end": false}
	if Blocks.is_angle_spring(id):
		var out := Blocks.angle_spring_dir(id)
		var pts := ghost_run(m, top + Vector3(0, 0.02, 0), Vector3(0, -1.0, 0), 0.0, Vector3.ZERO, team)   # (a rat that doesn't steer: it flies as the cheese does)
		var dot: Variant = cheese_run(m, top + Vector3(0, 0.15, 0), Rat.angle_launch(out, _super(m)))
		return {"lines": [pts], "cheese": _far_dot(pts, dot), "end": true}
	if id == Blocks.WALL_SPRING:
		# one shove out of each open side a rat can stand beside
		var lines: Array = []
		for side: Vector3i in Blocks.SIDES:
			var c := cell + side
			if Blocks.SOLID[m.world.get_cell(c)] == 1 or Blocks.SOLID[m.world.get_cell(c + Vector3i.UP)] == 1:
				continue
			var push := Vector3(side)
			var start := Vector3(cell) + Vector3(0.5, 0.0, 0.5) + push * (0.5 + Rat.RADIUS + 0.02)
			start.y = m.world.top_of(c + Vector3i.DOWN) if Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] == 1 else float(cell.y)
			var pts := ghost_run(m, start, -push * 0.5, 0.0, Vector3.ZERO, team)
			if pts.size() >= 2:
				lines.append(pts)
		return {"lines": lines, "cheese": null, "end": lines.size() == 1}
	if Blocks.is_conveyor(id):
		return _belt_path(m, cell, team)
	if Blocks.is_fan(id):
		var d := Blocks.rube_dir(id)
		var reach := RubeSystem.reach_from(m.world, cell, d)
		if reach <= 0.0:
			return {}
		var mid := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
		return {"lines": [PackedVector3Array([mid + Vector3(d) * 0.55, mid + Vector3(d) * reach])], "cheese": null, "end": false}
	if Blocks.is_catapult(id):
		# the steep throw: a rat's arc, and where a cheese would come down
		var v := m.rube.clip_launch(Blocks.rube_dir(id))
		var seat := RubeSystem.clip_seat(cell)
		var pts := ghost_run(m, seat + Vector3(0, 0.05, 0), v, 0.25, Vector3.ZERO, team, false, true)
		var dot: Variant = cheese_run(m, seat + Vector3(0, 0.3, 0), v)
		return {"lines": [pts], "cheese": _far_dot(pts, dot), "end": true}
	if Blocks.is_elbow(id):
		# whatever rolls on comes out this way, at its own speed, and coasts on a little
		var out := Vector3(Blocks.elbow_dir(id))
		var mid := Vector3(cell) + Vector3(0.5, Blocks.BELT_H + 0.05, 0.5)
		return {"lines": [PackedVector3Array([mid, mid + out * exit_reach()])], "cheese": null, "end": false}
	if Blocks.is_pinwheel(id):
		# carried off to one side, the next visitor to the other: both lanes
		var mid := Vector3(cell) + Vector3(0.5, Blocks.BELT_H + 0.05, 0.5)
		return {"lines": [PackedVector3Array([mid, mid + Blocks.pinwheel_way(id, false) * exit_reach()]),
			PackedVector3Array([mid, mid + Blocks.pinwheel_way(id, true) * exit_reach()])], "cheese": null, "end": false}
	if Blocks.is_long_hand(id):
		# set down at its front, moving the way it faces: where that cheese comes to rest
		var d := Vector3(Blocks.rube_dir(id))
		var put := RubeSystem.long_put_point(cell, Blocks.rube_dir(id))
		var land: Variant = cheese_run(m, put, d * Config.LONG_HAND_PUT + Vector3(0, Config.LONG_HAND_PUT_UP, 0))
		var mid := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
		var lines: Array = [_curve(mid + d * 0.4, put, 0.3)]
		if land != null:
			lines[0] = _curve(put, Vector3(land), 0.5)
		return {"lines": lines, "cheese": null, "end": land != null}
	if Blocks.is_grabber(id) or Blocks.is_hand(id):
		var d := Blocks.rube_dir(id)
		var zone := RubeSystem.zone_box(cell, d)
		var from := zone.get_center()
		var to: Vector3
		if Blocks.is_grabber(id):
			if RubeSystem.drop_cell(m.world, cell, d) == RubeSystem.NONE:
				return {}
			to = RubeSystem.drop_point(m.world, cell, d)
		else:
			to = Vector3(cell) + Vector3(0.5, 1.35, 0.5) - Vector3(d) * 0.6   # reeled over the spool, flicked back
		return {"lines": [_curve(from, to, 0.9)], "cheese": null, "end": true}
	return {}


static func cannon_path(m: Match, mc: SiegeSystem.Machine, team := 0) -> Dictionary:
	## Where a rat fired from this cannon at its current aim comes down.
	var d := SiegeSystem.aim_dir(mc)
	var start := SiegeSystem.muzzle(mc) - Vector3(0, Rat.HEIGHT * 0.5, 0)
	var flat := Vector3(d.x, 0, d.z)
	var pts := ghost_run(m, start, SiegeSystem.launch_velocity(mc), Config.CANNON_RAT_KNOCK,
		flat.normalized() if flat.length() > 0.05 else Vector3.ZERO, team, false, true)
	return {"lines": [pts], "cheese": null, "end": true}


static func tele_paths(m: Match, team: int) -> Array:
	## [entrance, exit] pairs of `team`'s printers (each rat's own set).
	var ins := {}
	var outs := {}
	for p: Array in m.tele_pads():
		if int(p[2]) != team:
			continue
		if bool(p[1]):
			outs[int(p[4])] = Vector3i(p[0])
		else:
			ins[int(p[4])] = Vector3i(p[0])
	var out: Array = []
	for owner: int in ins:
		if outs.has(owner):
			out.append([Vector3(ins[owner]) + Vector3(0.5, 1.1, 0.5), Vector3(outs[owner]) + Vector3(0.5, 1.1, 0.5)])
	return out


static func preview(m: Match, cell: Vector3i, block: int, team := 0) -> Dictionary:
	## The path a gizmo would have if `block` were placed in `cell` now. The
	## block goes into the world data for this call only (no signal, no remesh)
	## and the old byte is put back before returning.
	if not VoxelWorld.in_bounds(cell) or not is_mover(block):
		return {}
	var i := cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y)
	var old := m.world.data[i]
	m.world.data[i] = block
	var out := path_for(m, cell, team)
	m.world.data[i] = old
	return out


static func snap_to_landing(m: Match, at: Vector3, within: float, team := 0, scan := 12) -> Dictionary:
	## Where a placed gizmo near `at` sends things: the landing tile nearest
	## `at` (within `within` blocks), for a pinned ghost to snap onto. Returns
	## {"cell": the air cell sitting on the landing face, "dir": the way things
	## arrive there, "incoming": the last stretch of that path} or {}.
	var best := {}
	var best_d := within
	var c0 := Vector3i(at.floor())
	for y in range(maxi(1, c0.y - scan), mini(VoxelWorld.SY, c0.y + scan + 1)):
		for z in range(maxi(0, c0.z - scan), mini(VoxelWorld.SZ, c0.z + scan + 1)):
			for x in range(maxi(0, c0.x - scan), mini(VoxelWorld.SX, c0.x + scan + 1)):
				var c := Vector3i(x, y, z)
				if not is_mover(m.world.get_cell(c)):
					continue
				var res := path_for(m, c, team)
				for land: Dictionary in landings(res):
					var p: Vector3 = land["point"]
					var d := p.distance_to(at)
					if d < best_d:
						best_d = d
						best = {"cell": Vector3i((p + Vector3(0, 0.05, 0)).floor()), "dir": land["dir"], "incoming": land["incoming"]}
	return best


static func landings(res: Dictionary) -> Array:
	## The places a path ends on a floor: the cheese's landing and the end of
	## a landing line, each {"point", "dir" (arriving), "incoming" (its last
	## few points)}.
	var out: Array = []
	if res.is_empty():
		return out
	var lines: Array = res["lines"]
	var first: PackedVector3Array = lines[0] if not lines.is_empty() else PackedVector3Array()
	if bool(res.get("end", false)) and first.size() >= 2:
		out.append(_landing(first, first[first.size() - 1] - Vector3(0, LIFT, 0)))
	if res.get("cheese") != null:
		out.append(_landing(first, res["cheese"] as Vector3))
	return out


static func _landing(line: PackedVector3Array, point: Vector3) -> Dictionary:
	var tail := PackedVector3Array()
	for i in range(maxi(0, line.size() - 6), line.size()):
		tail.append(line[i])
	var dir := Vector3.ZERO
	if tail.size() >= 2:
		dir = (tail[tail.size() - 1] - tail[0]).normalized()
	if tail.size() >= 1:
		tail[tail.size() - 1] = point + Vector3(0, 0.25, 0)   # (it arrives at the landing itself)
	return {"point": point, "dir": dir, "incoming": tail}


static func cheese_line(m: Match, start: Vector3, vel: Vector3) -> PackedVector3Array:
	## cheese_run's flight as points (a point every RECORD_EVERY ticks), for
	## the pinned ghost's cheese to follow; ends where it comes to rest.
	var pts := PackedVector3Array([start])
	var p := start
	var v := vel
	var t := 0.0
	var gr := m.loose_gravity()
	var k := 0
	while t < MAX_TIME:
		v.y = maxf(v.y - gr * STEP, -Config.MAX_FALL_SPEED)
		var np := p + v * STEP
		if v.y > 0.0 and m.world.solid_point(Vector3(p.x, np.y, p.z)):
			np.y = p.y
			v.y = 0.0
		if v.y <= 0.0 and m.world.solid_point(Vector3(p.x, np.y - 0.15, p.z)):
			pts.append(_touch_down(m, p, np))
			return pts
		if m.world.solid_point(Vector3(np.x, np.y, p.z)):
			np.x = p.x
			v.x = 0.0
		if m.world.solid_point(Vector3(np.x, np.y, np.z)):
			np.z = p.z
			v.z = 0.0
		p = np
		t += STEP
		k += 1
		if k % RECORD_EVERY == 0:
			pts.append(p)
		if p.y < 1.0 or not VoxelWorld.in_bounds(Vector3i(p.floor())):
			break
	return pts


static func ghost_cheese(m: Match, cell: Vector3i, team := 0) -> PackedVector3Array:
	## Where a cheese dropped onto the gizmo in `cell` goes: the points of its
	## run out of the gizmo (empty when the gizmo only moves rats). Used by the
	## pinned ghost's looping cheese.
	var id := m.world.get_cell(cell)
	var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	if id == Blocks.SPRING:
		return cheese_line(m, top + Vector3(0, 0.15, 0), Vector3(0, Rat.spring_launch(m.spring_scale()), 0))
	if Blocks.is_angle_spring(id):
		return cheese_line(m, top + Vector3(0, 0.15, 0), Rat.angle_launch(Blocks.angle_spring_dir(id), _super(m)))
	if Blocks.is_catapult(id):
		return cheese_line(m, RubeSystem.clip_seat(cell) + Vector3(0, 0.3, 0), m.rube.clip_launch(Blocks.rube_dir(id)))
	var res := path_for(m, cell, team)
	if res.is_empty() or (res["lines"] as Array).is_empty():
		return PackedVector3Array()
	return (res["lines"] as Array)[0]   # (a belt, a fan, a grabber, a hand, a wall spring: it rides the path)


const CHAIN_HOPS := 6    # gizmos followed after the first, at most
const NO_CELL := Vector3i(-1, -1, -1)


static func chain(m: Match, cell: Vector3i, block: int, team := 0) -> Dictionary:
	## A whole contraption, from the gizmo `block` would be in `cell` (built or
	## not: like preview(), it goes into the world data for this call only):
	## a cheese's run out of it, then on through each gizmo it lands or rolls
	## on (a belt, spring, launcher, fan, elbow, or a grabber or hand whose
	## catch zone it comes to rest in), up to CHAIN_HOPS of them. Returns
	## {"lines": [each LATER gizmo's run, and any drop between, ...],
	## "home": the team whose base it gets into (-1: none), "hops": gizmos
	## followed after the first, "end": where it stops (Vector3, or null),
	## "first": the cheese's run out of the gizmo itself}.
	var out := {"lines": [], "home": -1, "hops": 0, "end": null, "first": PackedVector3Array()}
	if not VoxelWorld.in_bounds(cell) or not is_mover(block):
		return out
	var i := cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y)
	var old := m.world.data[i]
	m.world.data[i] = block
	var seen := {cell: true}
	var run := _chain_run(m, cell, team)
	out["first"] = run
	var lines: Array = []
	var hops := 0
	while not run.is_empty():
		var last := run[run.size() - 1]
		var home := home_of(m, run)
		if home < 0 and not m.world.solid_point(last - Vector3(0, 0.2, 0)):
			# it leaves the gizmo in the air (a fan's stream, an arm's drop): it falls
			var fall := cheese_line(m, last, Vector3.ZERO)
			if fall.size() >= 2:
				lines.append(fall)
				last = fall[fall.size() - 1]
				home = home_of(m, fall)
		out["end"] = last
		if home >= 0:
			out["home"] = home
			break
		if hops >= CHAIN_HOPS:
			break
		var nxt := _gizmo_under(m, last, seen)
		if nxt == NO_CELL:
			break
		seen[nxt] = true
		hops += 1
		run = _chain_run(m, nxt, team)
		if run.size() >= 2:
			lines.append(run)
	m.world.data[i] = old
	out["lines"] = lines
	out["hops"] = hops
	return out


static func _chain_run(m: Match, cell: Vector3i, team: int) -> PackedVector3Array:
	## A cheese's run out of the gizmo in `cell`, for chain(): ghost_cheese,
	## except that off a belt line it rolls on the way cheese does (Pickup.coast:
	## about 1.3 blocks at a belt's speed, so across a one-block gap), not the
	## way a rat would, and drops off an edge it rolls over.
	var id := m.world.get_cell(cell)
	if not Blocks.is_conveyor(id):
		return ghost_cheese(m, cell, team)
	var line := m.belt_line(cell, BELT_MOST)
	var pts := PackedVector3Array()
	for c: Vector3i in line:
		pts.append(Vector3(c) + Vector3(0.5, Blocks.BELT_H + 0.05, 0.5))
	if line.is_empty():
		return pts
	var last: Vector3i = line[line.size() - 1]
	var d := Blocks.conveyor_dir(m.world.get_cell(last))
	var p := pts[pts.size() - 1]
	var rolled := 0.0
	var reach := 0.5 + coast_len(Config.CONVEYOR_SPEED)
	while rolled < reach:
		var np := p + d * 0.1
		if m.world.solid_point(np + Vector3(0, 0.1, 0)):
			break   # (a wall: it stops against it)
		p = np
		rolled += 0.1
		if not m.world.solid_point(p - Vector3(0, 0.3, 0)):
			pts.append(p)
			pts.append_array(cheese_line(m, p, d * Config.CONVEYOR_SPEED * 0.5))   # (over an edge: it falls)
			return pts
	pts.append(p)
	return pts


static func home_of(m: Match, run: PackedVector3Array) -> int:
	## The team whose base a cheese on this run gets into (it banks there), or -1.
	for p: Vector3 in run:
		for t in ([0] if m.menagerie.on else [0, 1]):
			if MapGenerator.base_zone(t).grow(0.01).has_point(p):
				return t
	return -1


static func _gizmo_under(m: Match, p: Vector3, seen: Dictionary) -> Vector3i:
	## The next gizmo a cheese resting at `p` meets: one in its own cell (a
	## belt, an elbow) or under it (a spring, a launcher), else a grabber or
	## sticky hand whose catch zone holds it. NO_CELL for none.
	var c := Vector3i((p + Vector3(0, 0.05, 0)).floor())
	for q: Vector3i in [c, c + Vector3i.DOWN]:
		if VoxelWorld.in_bounds(q) and not seen.has(q) and is_mover(m.world.get_cell(q)):
			return q
	for dy in range(-1, 2):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var q := c + Vector3i(dx, dy, dz)
				if seen.has(q) or not VoxelWorld.in_bounds(q):
					continue
				var id := m.world.get_cell(q)
				if (Blocks.is_grabber(id) or Blocks.is_hand(id)) and RubeSystem.zone_box(q, Blocks.rube_dir(id)).has_point(p):
					return q
	return NO_CELL


static func ghost_cheese_preview(m: Match, cell: Vector3i, block: int, team := 0) -> PackedVector3Array:
	## ghost_cheese as if `block` were in `cell` (the pinned ghost isn't built).
	if not VoxelWorld.in_bounds(cell) or not is_mover(block):
		return PackedVector3Array()
	var i := cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y)
	var old := m.world.data[i]
	m.world.data[i] = block
	var out := ghost_cheese(m, cell, team)
	m.world.data[i] = old
	return out


# ---------------------------------------------------------------- the ghosts

static func ghost_run(m: Match, start: Vector3, vel: Vector3, knock: float, steer: Vector3, team: int,
		up_only := false, launched := false) -> PackedVector3Array:
	## Follow a hidden rat from `start` (its feet) with `vel`, holding `steer`
	## (a rat keeps running the way it was thrown). Stops when it lands after
	## its launch, meets a second launcher, stops dead, drowns, falls in lava or
	## leaves the map. `up_only`: a plain spring, stop at the top of the bounce.
	var g := Rat.new()
	g.setup(m.world, GHOST_ID, team, "scout", true)
	g.position = start
	if g.blocked():
		g.unstick()   # (as a cannon does with a rat it fires)
	g.vel = vel
	g.knock = knock
	g.flung = launched   # (thrown by a catapult: it coasts like the cheese does)
	g.wish = steer
	g.winds = m.rube.winds if m.rube != null else []
	g.gravity_scale = m.gravity()
	g.spring_scale = _super(m)
	var pts := PackedVector3Array()
	pts.append(start + Vector3(0, LIFT, 0))
	var springs := 0
	var air := false   # (been off the ground since the start: a belt's rider falling off its end)
	var still := 0.0
	var t := 0.0
	var n := 0
	while t < MAX_TIME:
		var was_up := g.vel.y
		g.step(STEP)
		t += STEP
		n += 1
		if g.landed_on_spring:
			springs += 1
			launched = true
			if springs >= 2:
				pts.append(g.position + Vector3(0, LIFT, 0))
				break   # (on to the next launcher: that one draws its own path)
		if n % RECORD_EVERY == 0:
			pts.append(g.position + Vector3(0, LIFT, 0))
		if up_only and launched and was_up > 0.0 and g.vel.y <= 0.0:
			pts.append(g.position + Vector3(0, LIFT, 0))
			break   # (the top of a plain spring's bounce)
		if not g.on_floor:
			air = true
		if (launched or air) and g.on_floor and not g.landed_on_spring:
			pts.append(g.position + Vector3(0, LIFT, 0))
			break   # (landed)
		still = still + STEP if g.vel.length() < 0.3 else 0.0
		if still > 0.3 or g.in_water or g.position.y < 1.0 or not VoxelWorld.in_bounds(g.feet_cell()) \
				or m.world.block_at(g.position - Vector3(0, 0.1, 0)) == Blocks.LAVA:
			pts.append(g.position + Vector3(0, LIFT, 0))
			break
	g.free()
	return pts


static func cheese_run(m: Match, start: Vector3, vel: Vector3) -> Variant:
	## Where a loose cheese thrown from `start` with `vel` first comes to rest
	## on something (Match._step_pickups' gravity and walls); null if it leaves the map.
	var p := start
	var v := vel
	var t := 0.0
	var gr := m.loose_gravity()
	while t < MAX_TIME:
		v.y = maxf(v.y - gr * STEP, -Config.MAX_FALL_SPEED)
		var np := p + v * STEP
		if v.y > 0.0 and m.world.solid_point(Vector3(p.x, np.y, p.z)):
			np.y = p.y
			v.y = 0.0
		if v.y <= 0.0 and m.world.solid_point(Vector3(p.x, np.y - 0.15, p.z)):
			return _touch_down(m, p, np)
		if m.world.solid_point(Vector3(np.x, np.y, p.z)):
			np.x = p.x
			v.x = 0.0
		if m.world.solid_point(Vector3(np.x, np.y, np.z)):
			np.z = p.z
			v.z = 0.0
		p = np
		t += STEP
		if p.y < 1.0 or not VoxelWorld.in_bounds(Vector3i(p.floor())):
			return null
	return null


static func _touch_down(m: Match, p: Vector3, np: Vector3) -> Vector3:
	## Where a cheese that lands this tick lies: Match moves it along for the
	## whole tick before it stops (a sixth of a block off an Angle Spring:
	## enough to be the next cell), unless a wall is there.
	var at := Vector3(p.x, np.y, p.z)
	if not m.world.solid_point(Vector3(np.x, np.y, at.z)):
		at.x = np.x
	if not m.world.solid_point(Vector3(at.x, np.y, np.z)):
		at.z = np.z
	return at


# ---------------------------------------------------------------- helpers

static func coast_len(speed: float) -> float:
	## How far cheese rolling off a floor gizmo at `speed` coasts before it
	## stops (Match: Pickup.coast, Config.CHEESE_COAST_GRIP).
	return speed * speed / (2.0 * Config.CHEESE_COAST_GRIP)


static func exit_reach() -> float:
	## From the middle of an Elbow or Pinwheel to where its cheese comes to rest
	## at a belt's speed: half a block to the edge, then the coast.
	return 0.5 + coast_len(Config.CONVEYOR_SPEED)


static func _belt_path(m: Match, cell: Vector3i, team: int) -> Dictionary:
	## Along the belt line from `cell`, then off its far end.
	var line := m.belt_line(cell, BELT_MOST)
	if line.is_empty():
		return {}
	var pts := PackedVector3Array()
	for c: Vector3i in line:
		pts.append(Vector3(c) + Vector3(0.5, Blocks.BELT_H + LIFT, 0.5))
	var last: Vector3i = line[line.size() - 1]
	var d := Blocks.conveyor_dir(m.world.get_cell(last))
	var start := Vector3(last) + Vector3(0.5, Blocks.BELT_H + 0.01, 0.5) + d * 0.45
	var off := ghost_run(m, start, d * Config.CONVEYOR_SPEED, 0.0, Vector3.ZERO, team)
	var airborne := false
	for i in range(1, off.size()):
		if absf(off[i].y - off[0].y) > 0.05:
			airborne = true
		pts.append(off[i])
	return {"lines": [pts], "cheese": null, "end": airborne}


static func _apex_only(pts: PackedVector3Array) -> PackedVector3Array:
	## A plain spring's column: straight up from the pad to the top of the bounce.
	if pts.size() < 2:
		return pts
	var top := pts[0]
	for p: Vector3 in pts:
		if p.y > top.y:
			top = p
	return PackedVector3Array([pts[0], Vector3(pts[0].x, top.y, pts[0].z)])


static func _far_dot(pts: PackedVector3Array, dot: Variant) -> Variant:
	if dot == null or pts.is_empty():
		return null
	var land := pts[pts.size() - 1]
	return dot if Vector2(land.x, land.z).distance_to(Vector2((dot as Vector3).x, (dot as Vector3).z)) > CHEESE_GAP else null


static func _curve(a: Vector3, b: Vector3, lift: float) -> PackedVector3Array:
	## A soft arc from a to b, lifted in the middle.
	var out := PackedVector3Array()
	var mid := (a + b) * 0.5 + Vector3(0, lift, 0)
	for i in 13:
		var k := float(i) / 12.0
		out.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
	return out


static func _super(m: Match) -> float:
	return m.spring_scale()
