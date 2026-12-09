class_name ChalkPaths
extends RefCounted
## The Mechanical Menagerie's day-phase "chalk pathing": for every nest, the
## route tonight's machines take to the vault, worked out with the machines'
## own rule - a MenagerieSystem.NavField flow field from the vault, the very
## class and moves the raid steers by - so the chalk shows what the machines
## will do, traps and pitfalls included (machines don't avoid traps: a route
## through one is a killbox, and the chalk turns gold there).
##
## Presentation only. It has a field of its own (host and client alike; the
## authority's fields are never touched) and never writes gameplay state.
## Cheap by design: one route per nest, redone only when something changed -
## a block or gadget placed or broken (debounced DEBOUNCE s of quiet), a nest
## appearing or going, or a new day - with the field rebuilt a slice a tick
## (NavField.STEPS_PER_TICK) and one nest traced a tick. By night there are
## no routes. ChalkView draws them; the tests read `routes`.

const DEBOUNCE := 0.4           # seconds of quiet after a block change before the routes are redone
const MAX_STEPS := 1200         # the longest route traced (cells)
const ROOF_LOOK := 10           # a solid block this far above a route cell makes it a tunnel
const BREACH_LOOK := 140        # how far the straight line toward the vault is searched for the wall a sealed nest chews
const RESUME_LOOK := 8          # cells past the breach searched for the field again

## Route flags, one byte a cell.
const F_TRAP := 1               # a trap in the cell, or a pitfall under it: the machines walk straight into it (gold)
const F_ROOF := 2               # under a roof: a tunnel or a cave
const F_DROP := 4               # reached by a drop of two to four blocks
const F_MOUTH := 8              # the first roofed cell after open sky: a tunnel mouth
const F_SEALED := 16            # the straight dig toward the vault (no walkable way from here)


class Route:
	var nest := Vector3i.ZERO
	var cells: Array[Vector3i] = []     # standing cells, the nest's end first; the last is on the vault platform
	var flags := PackedByteArray()      # F_* bits for each cell
	var sealed := false                 # no walkable way from the nest: the machines chew straight toward the vault
	var breach := Vector3i(-1, -1, -1)  # (sealed) the wall block they start on: a player's wall or gate if one is in the way, else the first solid block

	func flag(i: int) -> int:
		return flags[i] if i >= 0 and i < flags.size() else 0


var m: Match
var field: MenagerieSystem.NavField
var routes: Dictionary = {}         # nest cell -> Route
var version := 0                    # bumps whenever `routes` changed (the view rebuilds its mesh)
var active := false                 # the Menagerie's day: routes kept up to date and shown
var work := 0                       # field steps and traces done by the last step() (perf checks)
var _quiet := -1.0                  # seconds since the last block change (-1: nothing pending)
var _want := false                  # a rebuild is due
var _queue: Array[Vector3i] = []    # nests still to trace after a field build
var _fresh: Dictionary = {}         # routes traced since the field last built (swapped into `routes` once all are done)
var _nests_sig := 0                 # the nest set the routes were made for
var _was_active := false
var _connected := false


func _init(p_match: Match) -> void:
	m = p_match
	field = MenagerieSystem.NavField.new(m.world)
	field.rest_after = 0.0
	var z := MapGenerator.base_zone(0)
	for x in range(int(z.position.x), int(z.end.x)):
		for zz in range(int(z.position.z), int(z.end.z)):
			field.goals.append(Vector3i(x, MapGenerator.GROUND, zz))
	m.world.block_changed.connect(on_block_changed)
	_connected = true


func close() -> void:
	if _connected and is_instance_valid(m) and m.world != null:
		m.world.block_changed.disconnect(on_block_changed)
	_connected = false


func on_block_changed(_cell: Vector3i, old_id: int, new_id: int) -> void:
	## Anything placed or broken may change where the machines walk, what they
	## walk into, or what they must chew: redo the routes after a quiet spell.
	if old_id != new_id:
		_quiet = 0.0


func pending() -> bool:
	## Something changed and the routes don't show it yet.
	return _quiet >= 0.0 or _want or field.building or not _queue.is_empty()


func step(dt: float) -> void:
	work = 0
	var mm := m.menagerie
	active = mm.on and not mm.night and not m.over
	if not active:
		if not routes.is_empty():
			routes = {}
			version += 1
		_queue.clear()
		_fresh.clear()
		_was_active = false
		return
	if not _was_active:
		_was_active = true
		_quiet = DEBOUNCE   # a new day: the night's chewing and the dawn's new nest are in - redo at once
	var sig := _nests_sig_now(mm)
	if sig != _nests_sig and _quiet < 0.0 and not _want and _queue.is_empty():
		_quiet = DEBOUNCE   # a nest wrecked or appeared: redo at once
	if _quiet >= 0.0:
		_quiet += dt
		if _quiet >= DEBOUNCE:
			_quiet = -1.0
			field.dirty = true
			_want = true
	if _want or field.building:
		var was_building := field.building
		var starting := _want and not was_building and field.dirty
		field.step(dt, true)
		work += 1
		if (was_building or starting) and not field.building and field.ready:
			# a build finished: trace every nest on it, one a tick
			_queue.assign(mm.nests.keys())
			_fresh = {}
			_nests_sig = sig
			_want = field.dirty   # (changed again while it built: once more after this)
			if _queue.is_empty():
				routes = {}
				version += 1
	if not _queue.is_empty():
		var n: Vector3i = _queue.pop_back()
		if mm.nests.has(n):
			_fresh[n] = _trace(n)
		work += 1
		if _queue.is_empty():
			routes = _fresh
			_fresh = {}
			version += 1


func _nests_sig_now(mm: MenagerieSystem) -> int:
	var keys := mm.nests.keys()
	keys.sort()
	return hash(keys)


# ---------------------------------------------------------------- tracing

func _trace(nest: Vector3i) -> Route:
	var r := Route.new()
	r.nest = nest
	var start := _start_cell(nest)
	if start.y < 0:
		_seal(r, nest + Vector3i.UP)   # (no way on from the nest at all: a straight dig from on top of it)
	else:
		_follow(r, start)
	_flag(r)
	return r


func _start_cell(nest: Vector3i) -> Vector3i:
	## Where a machine stands when it leaves the nest and is on the field: on
	## top of the nest (where it spawns), else the nearest cell beside it.
	var best := Vector3i(-1, -1, -1)
	var bd := 1 << 30
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(-1, 3):
				var c := nest + Vector3i(dx, dy, dz)
				var d := field.at(c)
				if d < 0 or not field.standable(c.x, c.y, c.z):
					continue
				var cost := d * 4 + absi(dx) + absi(dz) + (0 if dy == 1 else 1)
				if cost < bd:
					bd = cost
					best = c
	return best


func _follow(r: Route, start: Vector3i) -> void:
	## Downhill on the field, the way _steer sends a machine, until the vault.
	var cur := start
	for i in MAX_STEPS:
		r.cells.append(cur)
		if field.at(cur) == 0:
			return
		var nxt: Variant = field.downhill(cur)
		if nxt == null:
			nxt = field.planned_step(cur)
		if nxt == null:
			_seal(r, cur)   # (the field runs out here: the machines chew on toward the vault)
			return
		cur = nxt as Vector3i


func _seal(r: Route, from: Vector3i) -> void:
	## No walkable way: machines off the field make straight for the vault and
	## chew what is in the way (_steer's last resort). The line from here
	## toward the vault, until the wall they start on: a player's block, gate
	## or sentry if the line meets one, else the first solid block; then, if
	## the field is found again just past it, on along the field.
	r.sealed = true
	var home := MapGenerator.base_center(0)
	var p := Vector3(from) + Vector3(0.5, 0.5, 0.5)
	# (they aim at the vault's centre; lower down they climb as they go, so the
	# line rises to the platform's standing level)
	var dir := Vector3(home.x, MapGenerator.GROUND + 1.5, home.z) - p
	if Vector2(dir.x, dir.z).length() < 0.5:
		return
	dir = dir.normalized()
	var line: Array[Vector3i] = []
	var last := Vector3i(-1, -1, -1)
	var first_solid := Vector3i(-1, -1, -1)
	var t := 0.0
	while t < BREACH_LOOK:
		var c := Vector3i((p + dir * t).floor())
		t += 0.2
		if c == last or not VoxelWorld.in_bounds(c):
			continue
		last = c
		var id := m.world.get_cell(c)
		if id == Blocks.SPAWNER:
			continue
		var solid := MenagerieSystem.solid_to_autos(id)
		if solid and first_solid.y < 0:
			first_solid = c
		var built := m.placed_team.has(c) or Blocks.is_team_block(id) or Blocks.is_gate(id) or m.menagerie.sentries.has(c)
		if solid and built:
			r.breach = c   # the colony's wall: the block of theirs the dig reaches first
			break
		if not solid:
			line.append(c)
	if r.breach.y < 0:
		r.breach = first_solid   # (no wall of the colony's on the line: the first thing they chew)
	# the straight dig: the open cells up to the wall
	var sealed_from := r.cells.size()
	for c in line:
		if r.breach.y >= 0 and (Vector3(c) - Vector3(from)).length() > (Vector3(r.breach) - Vector3(from)).length():
			break
		r.cells.append(c)
	r.set_meta("sealed_from", sealed_from)
	if r.breach.y < 0:
		return
	# past the wall: back on the field, if it is there
	for k in range(1, RESUME_LOOK + 1):
		var c := Vector3i((Vector3(r.breach) + Vector3(0.5, 0.5, 0.5) + dir * k).floor())
		for dy in [0, 1, -1, -2]:
			var cc := c + Vector3i(0, dy, 0)
			if field.at(cc) >= 0 and field.standable(cc.x, cc.y, cc.z):
				_follow_after_breach(r, cc)
				return


func _follow_after_breach(r: Route, start: Vector3i) -> void:
	var cur := start
	for i in MAX_STEPS:
		r.cells.append(cur)
		if field.at(cur) == 0:
			return
		var nxt: Variant = field.downhill(cur)
		if nxt == null:
			nxt = field.planned_step(cur)
		if nxt == null:
			return
		cur = nxt as Vector3i


func _flag(r: Route) -> void:
	r.flags.resize(r.cells.size())
	var sealed_from: int = int(r.get_meta("sealed_from", 1 << 30))
	var prev_roof := false
	for i in r.cells.size():
		var c := r.cells[i]
		var f := 0
		var here := m.world.get_cell(c)
		if Blocks.is_trap(here) or Blocks.is_sticky(here) or Blocks.is_squeaker(here) or Blocks.is_pit(m.world.get_cell(c + Vector3i.DOWN)):
			f |= F_TRAP
		var roof := false
		for dy in range(2, ROOF_LOOK + 1):
			var above := c + Vector3i(0, dy, 0)
			if above.y >= VoxelWorld.SY:
				break
			if Blocks.SOLID[m.world.get_cell(above)] == 1:
				roof = true
				break
		if roof:
			f |= F_ROOF
			if not prev_roof:
				f |= F_MOUTH
		prev_roof = roof
		if i > 0 and c.y <= r.cells[i - 1].y - 2:
			f |= F_DROP
		if r.sealed and i >= sealed_from:
			f |= F_SEALED
		r.flags[i] = f
