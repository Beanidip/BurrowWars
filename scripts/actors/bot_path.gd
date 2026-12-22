class_name BotPath
extends RefCounted
## A bot's route finder: a bounded A* search over the voxel grid with a rat's
## moves (walk, hop up one block, drop a few, climb a ladder, swim, or dig
## through a block it is allowed to). It keeps off the other team's traps
## (mouse traps, sticky pads, squeakers, pitfalls), goes through its own
## team's gates, never through blocks its teammates built, and steers clear
## of cells it has lately got stuck at. BotBrain asks for a route when the
## simple way (straight at the goal, digging) gets it nowhere, or when an
## enemy trap is in the way, and walks it cell by cell.

const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const UP := Vector3i(0, 1, 0)
const DOWN := Vector3i(0, -1, 0)
const MAX_DROP := 4
const TRAP_COST := 60.0     # stepping on an enemy trap: only if there is truly no other way
const SPRING_COST := 4.0    # next to a wall spring (it shoves you off the route)
const AVOID_COST := 25.0    # a cell it got stuck at lately
const DIG_COST := 3.0       # digging through a block (plus its toughness)
const PILLAR_COST := 3.5    # building straight up on dirt (out of a hole, up a cliff)
const BRIDGE_COST := 2.5    # a dirt block laid over a gap to walk across
const FILL_COST := 40.0     # building into a hole a teammate player dug (their shaft or moat): a last resort
const SPRING_RIDE_COST := 2.0    # bouncing off a spring already there up onto a ledge
const SPRING_LAY_COST := 6.0     # laying its own spring into the floor to bounce up a cliff
const GLIDE_COST := 0.6          # each block flown on the Paper Airplane
const GLIDE_MAX := 28            # the longest glide it plans (blocks forward)
const TELE_COST := 3.0           # stepping through one of its team's teleporters
const ZIP_COST := 3.0            # hooking on to one of its team's clotheslines...
const ZIP_BLOCK_COST := 0.25     # ...and each block of twine ridden (quicker than running)

var builds := true          # it carries dirt to pillar and bridge with (bots always do)
# what else this bot can get about with (set before each search by BotBrain)
var springs := 0            # springs it carries: lays one into the floor to bounce up a cliff
var glide_ratio := 0.0      # Paper Airplane: blocks forward per block down (0: no airplane)
var carrying := false       # cheese in its paws: teleporters won't take it
var heavy := false          # the Giant Cheese Wheel: no clothespin holds it
var spring_rise := 5        # the highest ledge it trusts a spring to throw it onto
var trap_spot := 1.0        # chance it notices a given enemy trap, pad or pitfall (Config.BOT_TRAP_SPOT; 1: every one)
var spot_seed := 0          # which ones this bot misses: fixed for the match

# how the route gets into each special cell (spring, lay_spring, glide, tele, zip);
# ordinary steps are left out
var kinds: Array[String] = []

static var stats := [0, 0]   # (searches finished, microseconds spent: for perf checks)

var m: Match
var team := 0
var avoid: Dictionary = {}  # Vector3i -> seconds left to keep off it


func _init(p_match: Match, p_team: int) -> void:
	m = p_match
	team = p_team


func tick(dt: float) -> void:
	for c: Vector3i in avoid.keys():
		avoid[c] = float(avoid[c]) - dt
		if float(avoid[c]) <= 0.0:
			avoid.erase(c)


# per-team lookups by block id, made once per search (the search does tens of
# thousands of these tests: straight off the world's block array, not
# through VoxelWorld's general calls)
var _data: PackedByteArray
var _lut_team := -1
var _lut_solid := PackedByteArray()   # 1: solid to this team's rats
var _lut_cost := PackedFloat32Array() # stepping into it: an enemy trap
var _lut_pad := PackedFloat32Array()  # standing on it: an enemy sticky pad
var _lut_plain := PackedByteArray()   # 1: plain ground to walk across (no gizmo, pad or machine)
var _gates := false                   # gates holding gadgets about (rare: then the slow test)
var _tele := {}                       # this team's teleporter entrances -> their exits (pads are thin: a rat stands in the pad's cell)
var _zips := {}                       # this team's clotheslines: a cell to hook on from -> [where it lets go and lands, cost]


func _prep() -> void:
	_data = m.world.data
	_gates = not m.world.gates.is_empty()
	_tele.clear()
	if not carrying:
		var ins := {}
		var outs := {}
		for pad: Array in m.tele_pads():
			if int(pad[2]) != team:
				continue
			if bool(pad[1]):
				outs[int(pad[4])] = pad[0]
			else:
				ins[int(pad[4])] = pad[0]
		for owner: int in ins:
			if outs.has(owner):
				_tele[ins[owner]] = Vector3i(outs[owner])   # (a rat stands in the pad's cell)
	_prep_lut()
	_zips.clear()
	if not heavy and m.zip != null:
		for line: ZiplineSystem.Line in m.zip.lines.values():
			if line.team == team:
				_add_zip(line)   # (after the lookups: it tests cells)


func _prep_lut() -> void:
	if _lut_team == team:
		return
	_lut_team = team
	_lut_solid.resize(256)
	_lut_cost.resize(256)
	_lut_pad.resize(256)
	_lut_plain.resize(256)
	for id in 256:
		var known := id < Blocks.SOLID.size()
		_lut_solid[id] = 1 if (known and Blocks.solid_for(id, team)) or not known else 0
		var trap := known and (Blocks.is_trap(id) or Blocks.is_sticky(id) or Blocks.is_squeaker(id)) and Blocks.trap_team(id) != team
		_lut_cost[id] = TRAP_COST if trap else 0.0
		_lut_pad[id] = TRAP_COST if known and Blocks.is_sticky(id) and Blocks.trap_team(id) != team else 0.0
		_lut_plain[id] = 1 if known and Blocks.SOLID[id] == 1 and not String(Blocks.DEFS[id][5]).begins_with("item:") \
			and not Blocks.is_machine(id) and id != Blocks.LAVA else 0


func _fresh() -> void:
	## The world's blocks as they are now, for a test made outside a search.
	_data = m.world.data
	_gates = not m.world.gates.is_empty()
	_prep_lut()


func _id(c: Vector3i) -> int:
	if c.y >= VoxelWorld.SY:
		return Blocks.AIR
	if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= VoxelWorld.SX or c.z >= VoxelWorld.SZ:
		return Blocks.BEDROCK
	return _data[c.x + VoxelWorld.SX * (c.z + VoxelWorld.SZ * c.y)]


func _solid(c: Vector3i) -> bool:
	if _gates and m.world.gates.has(c):
		return m.world.solid_for_at(c, team)
	return _lut_solid[_id(c)] == 1


func _clear(c: Vector3i) -> bool:
	if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= VoxelWorld.SX or c.z >= VoxelWorld.SZ or c.y >= VoxelWorld.SY:
		return false
	var id: int = _data[c.x + VoxelWorld.SX * (c.z + VoxelWorld.SZ * c.y)]
	if _gates and m.world.gates.has(c):
		return not m.world.solid_for_at(c, team) and id != Blocks.LAVA
	return _lut_solid[id] == 0 and id != Blocks.LAVA


func _held(c: Vector3i) -> bool:
	## Something holds a rat up in c: solid ground under it, a ladder, water.
	var id := _id(c)
	return id == Blocks.LADDER or id == Blocks.WATER or _solid(c + DOWN)


func walk_cell(c: Vector3i) -> bool:
	## Whether a rat walking a straight line may cross c: open with headroom,
	## plain ground under it (no lava, gizmo, pad or enemy trap), not water or
	## a ladder, and not a cell it is keeping off.
	_fresh()
	if not _clear(c) or not _clear(c + UP) or c.y < 1:
		return false
	var id := _id(c)
	if id != Blocks.AIR or _id(c + UP) == Blocks.WATER:
		return false   # (anything in the cell itself: a pad, trap, ladder, water...)
	if _lut_plain[_id(c + DOWN)] == 0:
		return false
	return avoid.is_empty() or not avoid.has(c)


func diggable(c: Vector3i) -> bool:
	## Whether this team's bot may dig through c (never a teammate's build).
	if not VoxelWorld.in_bounds(c) or c.y <= 0:
		return false
	if not searching:
		_fresh()   # (asked between searches: look at the world as it is now)
	var id := _id(c)
	if m.bot_spares(c, team):
		return false   # (a teammate's build, or what holds one up)
	if m.reinforced.has(c) or m.abandoned.has(c):
		return false   # (a taped gizmo: three times the work; an abandoned one: anyone's to finish - go round)
	if id == Blocks.LAVA or Blocks.HITS[id] <= 0:
		return false
	# (never dig open a pocket of lava)
	for n: Vector3i in [c + UP, c + DIRS[0], c + DIRS[1], c + DIRS[2], c + DIRS[3]]:
		if _id(n) == Blocks.LAVA:
			return false
	return true


func enemy_trap(c: Vector3i) -> bool:
	## A trap of the other team's in c (stepping in it snaps, sticks or squeaks).
	var id := m.world.get_cell(c)
	if Blocks.is_trap(id) or Blocks.is_sticky(id) or Blocks.is_squeaker(id):
		return Blocks.trap_team(id) != team
	return false


func spots(c: Vector3i) -> bool:
	## Whether this bot has noticed the enemy trap in c. Each bot misses its own
	## share of traps (1 - trap_spot), the same ones all match long.
	if trap_spot >= 1.0:
		return true
	var h := hash([c.x, c.y, c.z, spot_seed])
	return float(h & 0xFFFF) / 65535.0 < trap_spot


func _pit_spotted(c: Vector3i) -> bool:
	## An enemy pitfall in c that this bot has noticed: a route steps round it.
	var id := _id(c)
	return Blocks.is_pit(id) and Blocks.trap_team(id) != team and spots(c)


func _penalty(n: Vector3i) -> float:
	var p := 0.0
	var trap: float = _lut_cost[_id(n)]
	if trap > 0.0 and spots(n):
		p += trap
	var pad: float = _lut_pad[_id(n + DOWN)]
	if pad > 0.0 and spots(n + DOWN):
		p += pad
	for d: Vector3i in DIRS:
		if _id(n + d) == Blocks.WALL_SPRING:
			p += SPRING_COST
			break
	if not avoid.is_empty() and avoid.has(n):
		p += AVOID_COST
	return p


func _land(c: Vector3i) -> Vector3i:
	## Where a rat stepping off into c ends up: down to the first cell that
	## holds it (an enemy pitfall is thin air: it falls through). y < 0: too far
	## to fall, or into lava.
	var y := c
	for k in MAX_DROP + 1:
		if not _clear(y):
			return Vector3i(-1, -1, -1)
		if _held(y):
			return y
		y += DOWN
	return Vector3i(-1, -1, -1)


# a search in progress (begin / advance / route): spread over several ticks
var _from := Vector3i.ZERO
var _goal := AABB()
var _g := {}
var _came := {}
var _closed := {}
var _heap: Array = []      # [f, tiebreak, cell] min-heap
var _seq := 0
var _best := Vector3i.ZERO
var _best_h := 0.0
var _expanded := 0
var _budget := 0
var _how := {}             # cell -> how the best way found so far gets into it (special moves only)
var searching := false
var done := false
var _reached := false


func find(from: Vector3i, goal: AABB, budget := 1500) -> Array[Vector3i]:
	## The whole search at once (see begin).
	begin(from, goal, budget)
	while not advance(100000):
		pass
	return route()


func begin(from: Vector3i, goal: AABB, budget := 1500) -> void:
	## Start looking for the cells to walk through from `from` into `goal` (a
	## zone), cheapest first; advance() it a slice at a time, then route().
	_prep()
	_from = from
	_goal = goal
	_g = {from: 0.0}
	_came = {}
	_how = {}
	_closed = {}
	_heap = []
	_seq = 0
	_best = from
	_best_h = _h(from, goal)
	_expanded = 0
	_budget = budget
	_reached = false
	searching = VoxelWorld.in_bounds(from)
	done = not searching
	if searching:
		_push(_heap, [_best_h, 0, from])


func advance(slice: int) -> bool:
	## Up to `slice` more cells searched. true when the search is over.
	if done:
		return true
	var t0 := Time.get_ticks_usec()
	_prep()
	var n := 0
	while not _heap.is_empty() and _expanded < _budget and n < slice:
		var top: Array = _pop(_heap)
		var c: Vector3i = top[2]
		if _closed.has(c):
			continue
		_closed[c] = true
		_expanded += 1
		n += 1
		if _goal.has_point(Vector3(c) + Vector3(0.5, 0.3, 0.5)):
			_best = c
			_reached = true
			break
		var h := _h(c, _goal)
		if h < _best_h:
			_best_h = h
			_best = c
		var gcur := float(_g[c])
		for d: Vector3i in DIRS:
			var step: Array = _move(c, d)
			if step.is_empty():
				continue
			_relax(c, step[0], gcur + float(step[1]))
		# straight up: a ladder or water, or a dirt pillar under itself
		var id := _id(c)
		if _clear(c + UP) and c.y + 1 < VoxelWorld.SY - 1:
			if id == Blocks.LADDER or id == Blocks.WATER:
				_relax(c, c + UP, gcur + 1.2)
			elif builds and _solid(c + DOWN):
				_relax(c, c + UP, gcur + PILLAR_COST + _fill(c))
		_special_moves(c, gcur)
	stats[1] += Time.get_ticks_usec() - t0
	if _reached or _heap.is_empty() or _expanded >= _budget:
		done = true
		searching = false
		stats[0] += 1
	return done


func _special_moves(c: Vector3i, gcur: float) -> void:
	## The ways on that take a gizmo or gear: bounce off a spring (one already
	## there, or one it lays into the floor) up onto a ledge, glide off an
	## edge on the Paper Airplane, step through a teleporter of its team's, or
	## ride one of its team's clotheslines.
	var floor_id := _id(c + DOWN)
	var on_spring := floor_id == Blocks.SPRING
	if on_spring or (springs > 0 and builds and _layable(c + DOWN)):
		for d: Vector3i in DIRS:
			if not on_spring and not (_solid(c + d) and _solid(c + d + UP)):
				continue   # (laying a spring only pays at a cliff: two blocks or more)
			for h in range(2, spring_rise + 1):
				if not _clear(c + UP * h):
					break
				var t := c + d + UP * h
				if _clear(t) and _clear(t + UP) and _solid(t + DOWN):
					if on_spring:
						_relax(c, t, gcur + SPRING_RIDE_COST + 0.3 * h, "spring")
					else:
						_relax(c, t, gcur + SPRING_LAY_COST + 0.3 * h, "lay_spring")
					break
	if glide_ratio > 0.0:
		for d: Vector3i in DIRS:
			var n := c + d
			if not _clear(n) or _held(n) or not _clear(n + UP):
				continue   # (only off an edge)
			for k in range(2, GLIDE_MAX + 1):
				var x := c + d * k
				x.y = c.y - int(float(k) / glide_ratio)
				if x.y < 1 or not VoxelWorld.in_bounds(x) or not _clear(x) or not _clear(x + UP):
					break   # (flown into something: no landing this way)
				if _solid(x + DOWN):
					if k >= 3:
						_relax(c, x, gcur + 2.0 + GLIDE_COST * k, "glide")
					break
	if _tele.has(c):
		var out: Vector3i = _tele[c]
		if VoxelWorld.in_bounds(out) and _clear(out):
			_relax(c, out, gcur + TELE_COST, "tele")
	if _zips.has(c):
		var ride: Array = _zips[c]
		_relax(c, ride[0], gcur + float(ride[1]), "zip")


func _add_zip(line: ZiplineSystem.Line) -> void:
	## Where a rat can stand to hook on (within reach of the Start Anchor), and
	## where it comes down after the pin lets it go just short of the End
	## Anchor (carried on a little the way the line runs, then dropped).
	var a := line.a()
	var board := Vector3i(-1, -1, -1)
	var best := Config.ZIP_BOARD_REACH - 0.3
	var ac := Vector3i(a.floor())
	for dy in range(-3, 1):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var c := ac + Vector3i(dx, dy, dz)
				if not VoxelWorld.in_bounds(c) or not _clear(c) or not _clear(c + UP) or not _solid(c + DOWN):
					continue
				var d := (Vector3(c) + Vector3(0.5, Rat.HEIGHT * 0.5, 0.5)).distance_to(a)
				if d < best:
					best = d
					board = c
	if board.y < 0:
		return
	var dir := line.dir()
	var flat := Vector3(dir.x, 0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.05 else Vector3.ZERO
	var land := Vector3i(-1, -1, -1)
	for ahead: float in [1.2, 0.4]:
		var c := Vector3i((line.b() - dir * ZiplineSystem.STOP + flat * ahead + Vector3(0, -Rat.HEIGHT, 0)).floor())
		if not VoxelWorld.in_bounds(c) or not _clear(c):
			continue
		for i in 16:
			if not _clear(c + DOWN) or c.y <= 1:
				break
			c += DOWN
		if _clear(c) and _clear(c + UP) and _solid(c + DOWN):
			land = c
			break
	if land.y < 0 or land == board:
		return
	var cost := ZIP_COST + ZIP_BLOCK_COST * line.length()
	if not _zips.has(board) or float(_zips[board][1]) > cost:
		_zips[board] = [land, cost]


func _layable(c: Vector3i) -> bool:
	## A floor block a spring can be laid into (as Match allows), outside a base.
	var id := _id(c)
	return (id == Blocks.DIRT or id == Blocks.GRASS or id == Blocks.STONE or id == Blocks.BRICK or id == Blocks.ICE) \
		and not m.world.has_micro(c) and not MapGenerator.in_any_base(c, 0.5) and not m.bot_spares(c, team)


func _fill(c: Vector3i) -> float:
	## The extra a route pays to build dirt into c: a lot when a teammate
	## player dug it open on purpose.
	return FILL_COST if m.teammate_dug(c, team) else 0.0


func _relax(c: Vector3i, nb: Vector3i, base: float, how := "") -> void:
	if _closed.has(nb):
		return
	var ng := base + _penalty(nb)
	if ng < float(_g.get(nb, 1e18)):
		_g[nb] = ng
		_came[nb] = c
		if how != "":
			_how[nb] = how
		else:
			_how.erase(nb)
		_seq += 1
		_push(_heap, [ng + _h(nb, _goal) * 1.2, _seq, nb])


func route() -> Array[Vector3i]:
	## The finished search's route: into the goal, or (out of budget) to the
	## cell it got nearest the goal. Empty: nowhere better to go.
	var out: Array[Vector3i] = []
	kinds.clear()
	if _best == _from:
		return out
	var c2: Vector3i = _best
	while c2 != _from:
		out.push_front(c2)
		kinds.push_front(String(_how.get(c2, "")))
		c2 = _came[c2]
	return out


func _move(c: Vector3i, d: Vector3i) -> Array:
	## The cell one move from c towards d, with its cost ([] if none).
	var n := c + d
	if not VoxelWorld.in_bounds(n):
		return []
	if _clear(n):
		if _held(n):
			return [n, 1.0]
		var l := _land(n)
		if l.y >= 0:
			# (an enemy pitfall it has noticed: as costly as any trap, not a free drop)
			return [l, 1.0 + 0.4 * (n.y - l.y) + (TRAP_COST if _pit_spotted(n + DOWN) else 0.0)]
		if builds:
			return [n, BRIDGE_COST + _fill(n + DOWN)]     # (too far down, or lava: bridge it)
		return []
	if _clear(c + UP) and _clear(n + UP) and _held(n + UP):
		return [n + UP, 1.6]            # hop up a step
	if (_solid(n + DOWN) or _held(n)) and diggable(n):
		return [n, DIG_COST + float(Blocks.HITS[_id(n)])]   # dig through
	return []


static func _h(c: Vector3i, goal: AABB) -> float:
	var dx := maxf(0.0, maxf(goal.position.x - (c.x + 0.5), (c.x + 0.5) - goal.end.x))
	var dz := maxf(0.0, maxf(goal.position.z - (c.z + 0.5), (c.z + 0.5) - goal.end.z))
	var dy := maxf(0.0, maxf(goal.position.y - c.y, c.y - goal.end.y))
	return dx + dz + dy * 0.5


static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if _less(heap[i], heap[p]):
			var t: Array = heap[i]
			heap[i] = heap[p]
			heap[p] = t
			i = p
		else:
			break


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i := 0
		var n := heap.size()
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var s := i
			if l < n and _less(heap[l], heap[s]):
				s = l
			if r < n and _less(heap[r], heap[s]):
				s = r
			if s == i:
				break
			var t: Array = heap[i]
			heap[i] = heap[s]
			heap[s] = t
			i = s
	return top


static func _less(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1]))
