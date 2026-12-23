class_name MoonPath
extends RefCounted
## A bot's plan for sending a Moon Cheese home: a bounded A* over the cells a
## cheese would come to rest in. Each hop is one gizmo, built where the cheese
## lies (an Angle Spring, a Binder-Clip Catapult or a belt) or already standing
## there, and its throw is the real one: GizmoArcs' ghost cheese, the same path
## the chalk draws for players. BotMoon asks for a route and builds it a hop at
## a time.
##
## It only reads the world (GizmoArcs writes a previewed block into the world
## data for the length of one call and puts the old one back).

const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const DOWN := Vector3i(0, -1, 0)
const NOWHERE := Vector3i(-1, -1, -1)
## What a bot sends a Moon Cheese on with, and what one costs a route (in Angle Springs).
const COST := {"aspring": 1.0, "catapult": 1.5, "conveyor": 0.5}
const RIDE_COST := 0.1       # a gizmo already standing there: nothing to build
const ON_TOP_COST := 0.2     # stood on the floor (it won't take one laid into it)
const CLIMB_COST := 0.5      # it lands well above or below: a longer way for the bot to follow
const AVOID_COST := 4.0      # a cell it failed to build at
const GREED := 1.4           # leans the search toward home: a good route soon beats the best one late
const THROW := 10.0          # blocks an Angle Spring throws, about

const WALK := 2.2            # how much a detour on foot counts, against the straight way
const DOOR := 12.0           # steps from the base's edge to its door, about
const LOST := 3.0            # somewhere no rat walks: the bot can't follow it there


class Hop:
	var cell := NOWHERE      # where the cheese rests (the air cell)
	var seat := NOWHERE      # the block the gizmo goes in (or stands in)
	var gadget := ""         # what to build there ("": it is there already)
	var dir := Vector3i.ZERO
	var to := NOWHERE        # the cell it comes to rest in next
	var home := false        # it gets into our base on the way: banked


var m: Match
var team := 0
var kinds: Array[String] = []     # the gizmos it may build with
var avoid: Dictionary = {}        # cell -> true: building there failed
var tried := {}                   # [cell, gadget, dir] -> true: thrown that way already (note())
var searching := false
var complete := false             # the route found gets all the way home

var _g := {}
var _came := {}                   # cell -> the Hop that got there
var _closed := {}
var _heap: Array = []
var _jobs: Array = []              # throws lined up from the cell being looked at
var _seq := 0
var _left := 0
var _from := NOWHERE
var _best := NOWHERE
var _best_h := 0.0
var _last: Hop = null             # the hop into the base


func _init(p_match: Match, p_team: int) -> void:
	m = p_match
	team = p_team


func note(hop: Hop) -> void:
	## This hop has been built and used for this cheese.
	tried[[hop.cell, hop.gadget, hop.dir]] = true


func begin(from: Vector3i, p_kinds: Array[String]) -> void:
	kinds = p_kinds
	_from = from
	_g = {from: 0.0}
	_came = {}
	_closed = {}
	_heap = []
	_jobs = []
	_seq = 0
	_left = Config.BOT_MOON_SEARCH
	_best = from
	_best_h = _h(from)
	_last = null
	complete = false
	searching = VoxelWorld.in_bounds(from)
	if searching:
		BotPath._push(_heap, [_best_h, 0, from])


func advance(throws: int) -> int:
	## Try up to `throws` more throws (a dozen a resting place, a fraction of a
	## millisecond each). Returns how many it made; `searching` says if it goes on.
	var n := 0
	while searching and n < throws:
		if not _jobs.is_empty():
			_try(_jobs.pop_back())
			n += 1
			continue
		if _heap.is_empty() or _left <= 0:
			searching = false
			break
		var top: Array = BotPath._pop(_heap)
		var c: Vector3i = top[2]
		if _closed.has(c):
			continue
		_closed[c] = true
		_left -= 1
		if c == NOWHERE:   # (the way home came up cheapest)
			complete = true
			searching = false
			break
		var h := _h(c)
		if h < _best_h:
			_best_h = h
			_best = c
		_expand(c)
	return n


func route() -> Array[Hop]:
	## The hops found, in order: all the way home, or (nothing gets there)
	## to the place nearest home, when that is a fair way on. Empty: no use.
	var out: Array[Hop] = []
	var at := NOWHERE if complete else _best
	if not complete and _h(_from) - _best_h < 0.6:
		return out
	while at != _from:
		var hop: Hop = _last if at == NOWHERE else _came[at]
		out.push_front(hop)
		at = hop.cell
	return out


func _h(c: Vector3i) -> float:
	## Angle Springs still to go, about: they throw along the grid.
	var zone := MapGenerator.base_zone(team)
	var dx := maxf(maxf(zone.position.x - c.x, c.x + 1.0 - zone.end.x), 0.0)
	var dz := maxf(maxf(zone.position.z - c.z, c.z + 1.0 - zone.end.z), 0.0)
	var flat := dx + dz
	if m.home_field.is_empty():
		return flat / THROW + maxf(0.0, MapGenerator.GROUND - 2.0 - c.y) * 0.3   # (down a pit is a long way from anywhere)
	# an arena knows the way on foot: right over a roofed base, or in a trench
	# beside it, is still a long way off
	var walk := _steps(c)
	if walk <= 0:
		return flat / THROW + LOST
	return (flat + maxf(0.0, walk - flat - DOOR) * WALK) / THROW


func _steps(c: Vector3i) -> int:
	## Steps on foot from c to our door (Match.home_field, which is team 0's:
	## team 1 reads it turned round). 0: no rat walks there.
	for q: Vector3i in [c, c + DOWN, c + Vector3i.UP]:
		if team == 1:
			q = Vector3i(VoxelWorld.SX - 1 - q.x, q.y, VoxelWorld.SZ - 1 - q.z)
		if VoxelWorld.in_bounds(q) and m.home_field[Arenas._idx(q)] > 0:
			return m.home_field[Arenas._idx(q)]
	return 0


func _expand(c: Vector3i) -> void:
	## Line up every throw there is from c: [cell, seat, gadget, dir, block, cost].
	var under := c + DOWN
	var here := m.world.get_cell(c)
	var floor_id := m.world.get_cell(under)
	# a gizmo is there already: that is where it goes, whoever built it
	if GizmoArcs.is_mover(here) or GizmoArcs.is_mover(floor_id):
		var seat := c if GizmoArcs.is_mover(here) else under
		var id := here if seat == c else floor_id
		if Blocks.is_conveyor(id) or Blocks.is_angle_spring(id) or Blocks.is_catapult(id):
			_jobs.append([c, seat, "", Vector3i.ZERO, id, RIDE_COST])
		return   # (a Spring's bounce is anybody's guess)
	var spared := here != Blocks.AIR or m.bot_spares(c, team)
	var into := m._is_floor_material(under) and not m.bot_spares(under, team)
	var extra := AVOID_COST if avoid.has(c) else 0.0
	for kind: String in kinds:
		var belt := kind == "conveyor"
		var seat := under if into and not belt else c
		if (seat == c and spared) or MapGenerator.in_any_base(seat, 0.0 if belt else 0.5):
			continue
		var cost: float = COST[kind] + extra + (ON_TOP_COST if seat == c and not belt else 0.0)
		for d: Vector3i in DIRS:
			if belt and Vector3i(m.snap_conveyor(c, Vector3(d))) != d:
				continue
			if tried.has([c, kind, d]):
				continue
			_jobs.append([c, seat, kind, d, ClassDefs.gadget_block(kind, team, Vector3(d)), cost])


func _try(job: Array) -> void:
	var seat: Vector3i = job[1]
	var block := int(job[4])
	var run := _belt_run(seat, block) if Blocks.is_conveyor(block) else GizmoArcs.ghost_cheese_preview(m, seat, block, team)
	_relax(job[0], seat, job[2], job[3], run, float(job[5]))


func _belt_run(cell: Vector3i, block: int) -> PackedVector3Array:
	## A cheese's run off a belt laid in `cell` (GizmoArcs' own, coast and all).
	var i := cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y)
	var old := m.world.data[i]
	m.world.data[i] = block
	var run := GizmoArcs._chain_run(m, cell, team)
	m.world.data[i] = old
	return run


func _relax(c: Vector3i, seat: Vector3i, gadget: String, d: Vector3i, run: PackedVector3Array, cost: float) -> void:
	## A hop from c along `run`: kept if it ends somewhere of use, and this is
	## the cheapest way there so far.
	if run.size() < 2:
		return
	var to := NOWHERE
	for p: Vector3 in run:
		var q := Vector3i(p.floor())
		if not VoxelWorld.in_bounds(q):
			return
		if MapGenerator.base_zone(1 - team).has_point(p):
			return   # (that would bank it for them)
		if MapGenerator.base_zone(team).has_point(p):
			break
		var id := m.world.get_cell(q)
		if id == Blocks.LAVA or id == Blocks.WATER:
			return
	var home := GizmoArcs.home_of(m, run) == team
	if not home:
		var last := run[run.size() - 1]
		if not m.world.solid_point(last - Vector3(0, 0.25, 0)):
			return   # (off the map, or still falling)
		to = Vector3i((last + Vector3(0, 0.05, 0)).floor())
		if to == c or _closed.has(to):
			return
		if absi(to.y - c.y) > 4:
			cost += CLIMB_COST
	elif _closed.has(NOWHERE):
		return
	var g := float(_g[c]) + cost
	if g >= float(_g.get(to, INF)):
		return
	_g[to] = g
	var hop := Hop.new()
	hop.cell = c
	hop.seat = seat
	hop.gadget = gadget
	hop.dir = d
	hop.to = to
	hop.home = home
	if home:
		_last = hop
	else:
		_came[to] = hop
	_seq += 1
	BotPath._push(_heap, [g + (0.0 if home else _h(to) * GREED), _seq, to])
