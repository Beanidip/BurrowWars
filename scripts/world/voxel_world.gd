class_name VoxelWorld
extends Node3D
## Authoritative voxel grid + chunked visuals.
## Gameplay only ever touches the grid API (get/set/raycast). Chunk meshes are
## pure presentation and are skipped entirely when `visual` is false, which is
## how the headless tests and a future dedicated server run.

signal block_changed(cell: Vector3i, old_id: int, new_id: int)
signal micro_changed(cell: Vector3i)
signal gate_layer_changed(cell: Vector3i)

const SX := 128
const SY := 64
const SZ := 128
const CHUNK := 16
const SAVE_MAGIC := "BWJAM1"
const SAVE_VERSION := 2            # what a map's tail holds (its "v"; 1: everything before 2026-12-24). A newer one is refused
const SAVE_SUM := "BWSUM"          # ...then this and an MD5 of all before it, so a damaged file is told apart from a good one
const M := Blocks.MICRO

var data := PackedByteArray()
var damage: Dictionary = {}        # Vector3i -> accumulated hits
var wheel_flip: Dictionary = {}    # Vector3i -> true when the Pinwheel there carries its next visitor to the right (it takes turns)
var jam: Dictionary = {}           # Vector3i -> match time the Grape Jam on the gizmo there peels off (a jammed gizmo does not act)
var flip: Dictionary = {}          # Vector3i -> true: the jam there is a Jelly Flip (the gizmo runs backwards instead of stopping)
var cheese_cells: Dictionary = {}  # Vector3i -> true (kept in sync by set_block)
# Microvoxels: only chiseled blocks carry a 343-entry mask.
# 0 = empty, 1 = the block's own material, 2 + k = painted in palette colour k.
# Untouched blocks cost nothing; micro_flag gives hot loops an O(1) test.
var micro: Dictionary = {}         # Vector3i -> PackedByteArray(343)
var micro_flag := PackedByteArray()
## Team gates that also hold a gadget: cell -> team. The block id in such a
## cell is the gadget (a spring, ladder, conveyor...); the gate is a layer
## that keeps the other team out. Removing the gadget leaves the plain gate.
var gates: Dictionary = {}
var barrier_x := -1               # Setup Phase: an invisible wall at x in [barrier_x, barrier_x + 2), all the way up (-1: none)
var loaded_extra: Dictionary = {}  # non-terrain data from the last load (machines...)
var load_error := ""               # why the last load_from refused its file, for the player ("" = it didn't)
var points_of_interest: Array[Vector3] = []
var visual := true

signal prebuilt                   # start_prebuild finished: every chunk has its mesh

var prebuild_progress := 1.0       # 0..1 while start_prebuild is meshing the map

var _dirty: Dictionary = {}
var _held: Dictionary = {}        # chunk -> Vector2i(first hold, until) in msec: a placed piece is still dropping in (DropInView), so its chunk waits to remesh
var _recent: Dictionary = {}      # cell -> true: cells changed this frame (DropInView drops a patch or a paste as one piece)
var _recent_frame := -1
var _chunks: Dictionary = {}
var _pre_keys: Array[Vector3i] = []
var _pre_results: Array = []
var _pre_lock: Mutex
var _pre_task := -1
var _pre_snap: VoxelWorld
var _pre_next := 0
var _pre_front := 0               # how many of _pre_keys are the front group (seen from above, in view)
var _pre_done := 0
## Loading-screen timings for the log: chunk count, when the workers finished
## meshing and the last chunk went in (msec since start_prebuild), the time
## spent placing chunks on the main thread, the slowest one, and how many
## frames found the next chunk not meshed yet.
var pre_stats := {}
# runtime re-meshing after edits: batches of dirty chunks meshed on worker threads
static var remesh_batch := 12     # dirty chunks meshed per worker batch (Graphics "remesh_batch")
static var remesh_place := 12     # finished chunk meshes put in per frame (Graphics "remesh_place": 2 on Potato)
var _place_queue: Array = []      # [chunk key, surfaces] finished by the workers, waiting to go in
var threaded_remesh := true        # false: mesh dirty chunks on the main thread, 6 a frame (as before)
var _job := -1                     # WorkerThreadPool group task, or -1
var _job_keys: Array[Vector3i] = []
var _job_results: Array = []
var _job_lock := Mutex.new()
var _job_snap: VoxelWorld
const TERRAIN_SHADER := preload("res://assets/shaders/terrain.gdshader")
var _mat_opaque: ShaderMaterial
var _mat_trans: ShaderMaterial
const WATER_SHADER := preload("res://assets/shaders/paper_water.gdshader")


func live(cell: Vector3i) -> int:
	## The block in `cell` as a gizmo: a gizmo gummed up with Grape Jam is
	## just a block (plain stone) to whatever would have been moved by it; a
	## Jelly-Flipped one (the Rulez jam mode) is itself turned right round.
	if not jam.is_empty() and jam.has(cell):
		return Blocks.flipped(get_cell(cell)) if flip.has(cell) else Blocks.STONE
	return get_cell(cell)


func live_at(p: Vector3) -> int:
	return live(Vector3i(p.floor()))


func terrain_material() -> ShaderMaterial:
	return _mat_opaque


const SMOOTH_SHADER := preload("res://assets/shaders/terrain_smooth.gdshader")
const SMOOTH_WATER := preload("res://assets/shaders/water_smooth.gdshader")
const LITE_SHADER := preload("res://assets/shaders/terrain_lite.gdshader")
const LITE_WATER := preload("res://assets/shaders/water_lite.gdshader")
var look := "paper"                # "paper" (Papercraft), "lite" (Papercraft Lite) or "smooth" (Smooth, Potato)
var paper_water := true            # (VisualSwitches "water": off draws Papercraft's water and lava with the smooth shader)
var smooth := false               # any look but "paper": no block grid needed on the GPU
var orig_data := PackedByteArray()   # the map as it was made (meshing marks dug-open faces from it)
var edited: Dictionary = {}          # cell index -> the block it held when the match began (since mark_original)


func set_look(which: String) -> void:
	## Swap the terrain's shaders live: the full papercraft ones, the baked
	## paper atlas (Lite) or the smooth ones. Only the full look reads the
	## block grid, so otherwise it stops being uploaded (changed layers queue
	## up for when it's back).
	look = which
	smooth = which != "paper"
	if _mat_opaque != null:
		_mat_opaque.shader = {"paper": TERRAIN_SHADER, "lite": LITE_SHADER}.get(which, SMOOTH_SHADER)
		_mat_trans.shader = {"paper": WATER_SHADER if paper_water else SMOOTH_WATER, "lite": LITE_WATER}.get(which, SMOOTH_WATER)
		if which == "lite":
			for mat: ShaderMaterial in [_mat_opaque, _mat_trans]:
				mat.set_shader_parameter("atlas", PaperLite.atlas())


func _init(allocate := true) -> void:
	if allocate:   # (a frozen copy for the meshing workers shares the live arrays instead)
		data.resize(SX * SY * SZ)
		micro_flag.resize(SX * SY * SZ)


func _ready() -> void:
	_mat_opaque = ShaderMaterial.new()      # merged faces get their per-block shading here
	_mat_opaque.shader = TERRAIN_SHADER
	_mat_trans = ShaderMaterial.new()       # water as tissue paper, glass as cellophane
	_mat_trans.shader = WATER_SHADER
	_mat_opaque.set_shader_parameter("scrap_tex", load("res://assets/blocks/scrap_paper.png"))
	# (the shaders read nothing from the block grid: what a face needs to know
	# about its neighbours, ChunkMesher bakes into the mesh - so a dug block
	# re-uploads nothing, it only re-meshes its own chunk)


func mark_as_made() -> void:
	## Keep "the map as made" (orig_data), which tells dug-out faces from
	## natural ones when meshing.
	if not visual:
		return
	orig_data = data.duplicate()
	for i: int in edited:
		orig_data[i] = int(edited[i])   # (cells changed since the match began: as they were made)


static func in_bounds(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < SX and c.y < SY and c.z < SZ


func get_block(x: int, y: int, z: int) -> int:
	if y >= SY:
		return Blocks.AIR
	if x < 0 or z < 0 or y < 0 or x >= SX or z >= SZ:
		return Blocks.BEDROCK
	return data[x + SX * (z + SZ * y)]


func get_cell(c: Vector3i) -> int:
	return get_block(c.x, c.y, c.z)


func row_has(from: Vector3i, length: int, id: int) -> bool:
	## Is block `id` anywhere in the row of `length` cells going +x from `from`?
	if from.y < 0 or from.y >= SY or from.z < 0 or from.z >= SZ:
		return false
	var x0 := maxi(from.x, 0)
	var x1 := mini(from.x + length, SX)
	var row := (from.y * SZ + from.z) * SX
	return x1 > x0 and data.slice(row + x0, row + x1).has(id)


func block_at(p: Vector3) -> int:
	return get_block(floori(p.x), floori(p.y), floori(p.z))


func set_raw(x: int, y: int, z: int, id: int) -> void:
	## Generator-only write: no signals, no dirty tracking.
	if x < 0 or z < 0 or y < 0 or x >= SX or z >= SZ or y >= SY:
		return
	data[x + SX * (z + SZ * y)] = id


func set_block(c: Vector3i, id: int) -> void:
	if not in_bounds(c):
		return
	if not gates.is_empty() and gates.has(c):
		var team := int(gates[c])
		if id == Blocks.AIR:
			id = Blocks.GATE_BLUE if team == 0 else Blocks.GATE_RED   # the gadget goes, the gate stays
		if not Blocks.GATE_GADGETS.has(id):
			gates.erase(c)
			gate_layer_changed.emit(c)
	var i := c.x + SX * (c.z + SZ * c.y)
	var old := data[i]
	if old == id:
		return
	if not edited.has(i):
		edited[i] = old   # (the map as made: a player joining later is sent these)
	data[i] = id
	damage.erase(c)
	if micro_flag[i] == 1:
		# replacing a block always discards its carving: nothing can float behind
		micro_flag[i] = 0
		micro.erase(c)
	if old == Blocks.CHEESE:
		cheese_cells.erase(c)
	if id == Blocks.CHEESE:
		cheese_cells[c] = true
	_mark_dirty(c)
	block_changed.emit(c, old, id)


func reindex() -> void:
	## Rebuild derived indexes after bulk writes (generation / map load).
	cheese_cells.clear()
	damage.clear()
	micro_flag.fill(0)
	for mc: Vector3i in micro:
		micro_flag[mc.x + SX * (mc.z + SZ * mc.y)] = 1
	var i := data.find(Blocks.CHEESE)
	while i >= 0:
		cheese_cells[Vector3i(i % SX, i / (SX * SZ), (i / SX) % SZ)] = true
		i = data.find(Blocks.CHEESE, i + 1)
	mark_all_dirty()


func surface_y(x: int, z: int) -> int:
	## Y of the first free cell above the highest solid block in a column.
	for y in range(SY - 1, -1, -1):
		if Blocks.SOLID[get_block(x, y, z)] == 1:
			return y + 1
	return 0


# ---------------------------------------------------------------- raycast

func raycast(origin: Vector3, dir: Vector3, max_dist: float, solid_only := false) -> Dictionary:
	## Voxel DDA. Returns {} on a miss, else {cell, normal, id, dist}.
	## The cell containing the origin is never reported, so a rat standing in a
	## ladder or trap can still dig what is in front of it.
	if dir.length_squared() < 0.000001:
		return {}
	var d := dir.normalized()
	var cell := Vector3i(floori(origin.x), floori(origin.y), floori(origin.z))
	var step := Vector3i.ZERO
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for a in 3:
		if absf(d[a]) < 0.0000001:
			t_max[a] = INF
			t_delta[a] = INF
			step[a] = 0
		else:
			step[a] = 1 if d[a] > 0.0 else -1
			var bound := float(cell[a] + (1 if d[a] > 0.0 else 0))
			t_max[a] = (bound - origin[a]) / d[a]
			t_delta[a] = absf(1.0 / d[a])
	var normal := Vector3i.ZERO
	var t := 0.0
	if not solid_only and d.y < -0.0001 and is_belt(cell):
		# the belt we stand on: it lies in our own cell, so look down at it
		var t_belt := (float(cell.y) + Blocks.BELT_H - origin.y) / d.y
		if t_belt >= 0.0 and t_belt <= max_dist and t_belt <= minf(t_max.x, t_max.z):
			return {"cell": cell, "normal": Vector3i(0, 1, 0), "id": get_cell(cell), "dist": t_belt}
	for i in 200:
		if i > 0:
			var id := get_cell(cell)
			var hit := (Blocks.SOLID[id] == 1 or (not gates.is_empty() and gates.has(cell))) if solid_only else (Blocks.TARGETABLE[id] == 1)
			if hit and Blocks.is_strip(id) and not gates.has(cell):
				# a belt is only the thin strip on its cell's floor: the ray has
				# to dip into it (a little slack, so it is easy to point at)
				var y_in := origin.y + d.y * t
				var y_out := origin.y + d.y * minf(t_max.x, minf(t_max.y, t_max.z))
				var top := float(cell.y) + Blocks.BELT_H + 0.06
				hit = minf(y_in, y_out) < top
				if hit and y_in > top:
					normal = Vector3i(0, 1, 0)   # (it came down onto the belt from above)
			if hit:
				return {"cell": cell, "normal": normal, "id": id, "dist": t}
		var axis := 0
		if t_max.y < t_max.x and t_max.y <= t_max.z:
			axis = 1
		elif t_max.z < t_max.x and t_max.z < t_max.y:
			axis = 2
		t = t_max[axis]
		if t > max_dist:
			return {}
		cell[axis] += step[axis]
		t_max[axis] += t_delta[axis]
		normal = Vector3i.ZERO
		normal[axis] = -step[axis]
	return {}


# ---------------------------------------------------------------- microvoxels

func has_micro(c: Vector3i) -> bool:
	return in_bounds(c) and micro_flag[c.x + SX * (c.z + SZ * c.y)] == 1


func micro_count(c: Vector3i) -> int:
	## Microvoxels present in a block: 343 for an uncarved solid block.
	if not has_micro(c):
		return Blocks.MICRO_COUNT if get_cell(c) != Blocks.AIR else 0
	return Blocks.MICRO_COUNT - (micro[c] as PackedByteArray).count(0)


func micro_at(c: Vector3i, mv: Vector3i) -> bool:
	if not has_micro(c):
		return Blocks.TARGETABLE[get_cell(c)] == 1
	return (micro[c] as PackedByteArray)[mv.x + M * (mv.z + M * mv.y)] != 0


func set_micro(c: Vector3i, mv: Vector3i, on: bool, new_block := Blocks.AIR, value := 1) -> void:
	## Sets one microvoxel. Carving the last one removes the parent block;
	## filling the last gap turns it back into a plain block. `new_block` is
	## the material used when adding into an empty cell.
	if not in_bounds(c):
		return
	var i := c.x + SX * (c.z + SZ * c.y)
	var mask: PackedByteArray
	if micro_flag[i] == 1:
		mask = (micro[c] as PackedByteArray).duplicate()   # (a new mask: a remesh may be reading the old one)
	elif data[i] == Blocks.AIR:
		if not on or new_block == Blocks.AIR:
			return
		set_block(c, new_block)
		mask = PackedByteArray()
		mask.resize(Blocks.MICRO_COUNT)
	else:
		mask = PackedByteArray()
		mask.resize(Blocks.MICRO_COUNT)
		mask.fill(1)
	mask[mv.x + M * (mv.z + M * mv.y)] = clampi(value, 1, 1 + Blocks.PALETTE_SIZE) if on else 0
	if mask.count(0) == Blocks.MICRO_COUNT:
		set_block(c, Blocks.AIR)
		return
	if mask.count(1) == Blocks.MICRO_COUNT:
		micro.erase(c)
		micro_flag[i] = 0
	else:
		micro[c] = mask
		micro_flag[i] = 1
	damage.erase(c)
	_mark_dirty(c)
	micro_changed.emit(c)


func set_mask(c: Vector3i, block: int, mask: PackedByteArray) -> void:
	## Writes a whole carved block at once (pantograph paste, map load).
	set_block(c, block)
	if mask.size() != Blocks.MICRO_COUNT or mask.count(1) == Blocks.MICRO_COUNT:
		clear_micro(c)   # (a whole plain block: any old carving goes, even when the material stays)
		return
	if mask.count(0) == Blocks.MICRO_COUNT:
		set_block(c, Blocks.AIR)
		return
	micro[c] = mask.duplicate()
	micro_flag[c.x + SX * (c.z + SZ * c.y)] = 1
	_mark_dirty(c)
	micro_changed.emit(c)


func set_shape(c: Vector3i, block: int, mask: Variant) -> void:
	## The authoritative material AND shape of a cell in one go (what the
	## server sends): a carving mask, or null for a whole plain block - which
	## clears an old carving even when the material is the same.
	if mask is PackedByteArray:
		set_mask(c, block, mask)
	else:
		set_block(c, block)
		clear_micro(c)


func clear_micro(c: Vector3i) -> void:
	## Drop a cell's carving (it becomes a whole block of its material).
	if not has_micro(c):
		return
	micro.erase(c)
	micro_flag[c.x + SX * (c.z + SZ * c.y)] = 0
	damage.erase(c)
	_mark_dirty(c)
	micro_changed.emit(c)


func top_of(c: Vector3i) -> float:
	## The height something resting on block c rests at: a full block's top,
	## or the top of a conveyor belt lying on the floor of its cell.
	return float(c.y) + (Blocks.BELT_H if is_belt(c) else 1.0)


func is_belt(c: Vector3i) -> bool:
	## A thin conveyor belt lying in cell c (a conveyor inside a team gate is
	## the gate's top instead: that cell is a full block).
	return Blocks.is_strip(get_cell(c)) and not (not gates.is_empty() and gates.has(c))


func belt_under(p: Vector3, slack := 0.06) -> Vector3i:
	## The conveyor cell whose belt a thing resting at point p stands on (p
	## within `slack` of the belt's top), or (-1, -1, -1).
	var c := Vector3i(floori(p.x), floori(p.y + 0.02), floori(p.z))
	if p.y - float(c.y) <= Blocks.BELT_H + slack and is_belt(c):
		return c
	return Vector3i(-1, -1, -1)


func solid_point(p: Vector3) -> bool:
	## Point test against solid terrain, honouring carved blocks.
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var id := get_cell(c)
	if Blocks.SOLID[id] == 0:
		if not gates.is_empty() and gates.has(c):
			return true   # a gate holding a ladder or highway is still a wall to loose things
		return Blocks.is_strip(id) and p.y - float(c.y) < Blocks.BELT_H   # (a belt, elbow or pinwheel: only the thin strip on the cell's floor)
	if not has_micro(c):
		return true
	var mx := clampi(int((p.x - c.x) * M), 0, M - 1)
	var my := clampi(int((p.y - c.y) * M), 0, M - 1)
	var mz := clampi(int((p.z - c.z) * M), 0, M - 1)
	return (micro[c] as PackedByteArray)[mx + M * (mz + M * my)] != 0   # (painted microvoxels are values 2+)


func micro_box_hit(c: Vector3i, mn: Vector3, mx: Vector3) -> bool:
	## Does the box [mn, mx] touch any microvoxel of carved block c?
	var mask: PackedByteArray = micro[c]
	var x0 := clampi(floori((mn.x - c.x) * M), 0, M - 1)
	var x1 := clampi(ceili((mx.x - c.x) * M) - 1, 0, M - 1)
	var y0 := clampi(floori((mn.y - c.y) * M), 0, M - 1)
	var y1 := clampi(ceili((mx.y - c.y) * M) - 1, 0, M - 1)
	var z0 := clampi(floori((mn.z - c.z) * M), 0, M - 1)
	var z1 := clampi(ceili((mx.z - c.z) * M) - 1, 0, M - 1)
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if mask[x + M * (z + M * y)] != 0:
					return true
	return false


func raycast_micro(origin: Vector3, dir: Vector3, max_dist: float) -> Dictionary:
	## DDA at microvoxel resolution. Returns {} or
	## {cell, micro, normal, id, dist}: the block, the microvoxel inside it,
	## the face normal and the block id. Uncarved blocks count as fully solid.
	if dir.length_squared() < 0.000001:
		return {}
	var d := dir.normalized()
	var o := origin * float(M)
	var g := Vector3i(floori(o.x), floori(o.y), floori(o.z))
	var start_cell := Vector3i(floori(origin.x), floori(origin.y), floori(origin.z))
	var step := Vector3i.ZERO
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for a in 3:
		if absf(d[a]) < 0.0000001:
			t_max[a] = INF
			t_delta[a] = INF
		else:
			step[a] = 1 if d[a] > 0.0 else -1
			t_max[a] = (float(g[a] + (1 if d[a] > 0.0 else 0)) - o[a]) / d[a]
			t_delta[a] = absf(1.0 / d[a])
	var normal := Vector3i.ZERO
	var t := 0.0
	var limit := max_dist * float(M)
	for i in 1500:
		var c := Vector3i(floori(g.x / float(M)), floori(g.y / float(M)), floori(g.z / float(M)))
		if c != start_cell or has_micro(c):
			var id := get_cell(c)
			if Blocks.TARGETABLE[id] == 1:
				var mv := g - c * M
				if Blocks.is_strip(id) and mv.y > 0 and not gates.has(c):
					pass   # (a belt: only the bottom layer of its cell)
				elif not has_micro(c) or (micro[c] as PackedByteArray)[mv.x + M * (mv.z + M * mv.y)] != 0:
					if normal != Vector3i.ZERO:
						return {"cell": c, "micro": mv, "normal": normal, "id": id, "dist": t / float(M)}
		var axis := 0
		if t_max.y < t_max.x and t_max.y <= t_max.z:
			axis = 1
		elif t_max.z < t_max.x and t_max.z < t_max.y:
			axis = 2
		t = t_max[axis]
		if t > limit:
			return {}
		g[axis] += step[axis]
		t_max[axis] += t_delta[axis]
		normal = Vector3i.ZERO
		normal[axis] = -step[axis]
	return {}


# ---------------------------------------------------------------- visuals

func _mark_dirty(c: Vector3i) -> void:
	if not visual:
		return
	var f := Engine.get_process_frames()
	if f != _recent_frame:
		_recent.clear()
		_recent_frame = f
	_recent[c] = true
	# every chunk that holds this cell or one of its 26 neighbours (liquid
	# surfaces read their diagonal neighbours too)
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector3i(dx, dy, dz)
				if n.x >= 0 and n.y >= 0 and n.z >= 0:
					_dirty[Vector3i(n.x / CHUNK, n.y / CHUNK, n.z / CHUNK)] = true


func mark_all_dirty() -> void:
	if not visual:
		return
	for cy in SY / CHUNK:
		for cz in SZ / CHUNK:
			for cx in SX / CHUNK:
				_dirty[Vector3i(cx, cy, cz)] = true


func rebuild_near(p: Vector3, radius: float) -> void:
	## Build the chunks around a point right away; the rest stream in over the
	## next frames (6 per frame), so a big map does not stall the first frame.
	for k: Vector3i in _dirty.keys():
		var centre := (Vector3(k) + Vector3(0.5, 0.5, 0.5)) * float(CHUNK)
		if Vector2(centre.x - p.x, centre.z - p.z).length() <= radius:
			_dirty.erase(k)
			_rebuild_chunk(k)


const HOLD_MAX_MS := 400   # a chunk never waits longer than this from its first hold (steady building can't freeze it)


func hold_remesh(cell: Vector3i, secs: float) -> void:
	## View only (DropInView): the chunks round `cell` wait up to `secs` to
	## remesh, so a stand-in can drop into the cell before the real block shows.
	## The block is already in the world: only its drawing waits.
	if not visual:
		return
	var now := Time.get_ticks_msec()
	for k in _chunks_round(cell):
		var h: Vector2i = _held.get(k, Vector2i(now, now))
		h.y = mini(maxi(h.y, now + int(secs * 1000.0)), h.x + HOLD_MAX_MS)
		_held[k] = h


func _chunks_round(c: Vector3i) -> Array[Vector3i]:
	## The chunks _mark_dirty touches for this cell.
	var out: Array[Vector3i] = []
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector3i(dx, dy, dz)
				if n.x >= 0 and n.y >= 0 and n.z >= 0:
					var k := Vector3i(n.x / CHUNK, n.y / CHUNK, n.z / CHUNK)
					if not out.has(k):
						out.append(k)
	return out


func _held_now(k: Vector3i) -> bool:
	if not _held.has(k):
		return false
	if Time.get_ticks_msec() < (_held[k] as Vector2i).y:
		return true
	_held.erase(k)
	return false


func chunk_waiting(cell: Vector3i) -> bool:
	## The chunk drawing this cell has a new mesh still to come (held, dirty,
	## being meshed or queued to go in).
	var k := Vector3i(cell.x / CHUNK, cell.y / CHUNK, cell.z / CHUNK)
	if _held_now(k) or _dirty.has(k) or _job_keys.has(k):
		return true
	for e: Array in _place_queue:
		if e[0] == k:
			return true
	return false


func changed_this_frame() -> Array:
	## Cells set this frame (empty on another frame).
	return _recent.keys() if _recent_frame == Engine.get_process_frames() else []


func rebuild_dirty(budget: int) -> void:
	var done := 0
	for k: Vector3i in _dirty.keys():
		if _held_now(k):
			continue
		_dirty.erase(k)
		if k.x < 0 or k.y < 0 or k.z < 0 or k.x >= SX / CHUNK or k.y >= SY / CHUNK or k.z >= SZ / CHUNK:
			continue
		_rebuild_chunk(k)
		done += 1
		if done >= budget:
			return


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.world", pt)


func _process_body(_delta: float) -> void:
	if _pre_task >= 0:
		_prebuild_place()
		return
	if not visual:
		return
	# finished meshes go in a few a frame (a TNT blast or a big paste can
	# finish a dozen at once); the next batch starts only when they are all in,
	# so an older mesh never lands on top of a newer one
	if not _place_queue.is_empty():
		_drain_places(remesh_place)
		if not _place_queue.is_empty():
			return
	if _job >= 0:
		if not WorkerThreadPool.is_group_task_completed(_job):
			return
		_finish_job(true)
		_drain_places(remesh_place)
		if not _place_queue.is_empty():
			return
	if not _dirty.is_empty():
		if threaded_remesh:
			_start_job()
		else:
			rebuild_dirty(6)


func remesh_busy() -> bool:
	## Chunks waiting for (or getting) a new mesh.
	return _job >= 0 or not _dirty.is_empty() or not _place_queue.is_empty()


func _start_job() -> void:
	## Dig, blast or flow: mesh the dirty chunks nearest the camera on worker
	## threads, from a frozen copy of the world (the arrays are copy-on-write,
	## so this costs nothing until the next edit). Edits made meanwhile mark
	## their chunks dirty again for the next batch, so nothing is lost.
	var keys: Array[Vector3i] = []
	for k: Vector3i in _dirty.keys():
		if _held_now(k):
			continue   # (a placed piece is still dropping in: DropInView)
		if k.x >= 0 and k.y >= 0 and k.z >= 0 and k.x < SX / CHUNK and k.y < SY / CHUNK and k.z < SZ / CHUNK:
			keys.append(k)
		else:
			_dirty.erase(k)
	if keys.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and keys.size() > remesh_batch:
		var eye := cam.global_position
		keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return ((Vector3(a) + Vector3(0.5, 0.5, 0.5)) * CHUNK).distance_squared_to(eye) \
				< ((Vector3(b) + Vector3(0.5, 0.5, 0.5)) * CHUNK).distance_squared_to(eye))
	keys.resize(mini(keys.size(), maxi(1, remesh_batch)))
	for k in keys:
		_dirty.erase(k)
	_job_snap = _frozen_copy()
	_job_keys = keys
	_job_results = []
	_job_results.resize(keys.size())
	_job = WorkerThreadPool.add_group_task(_remesh_one.bind(keys.duplicate(), _job_snap), keys.size(), -1, true)


func _remesh_one(i: int, keys: Array[Vector3i], snap: VoxelWorld) -> void:
	var surfaces := ChunkMesher.build_arrays(snap, keys[i])
	_job_lock.lock()
	_job_results[i] = surfaces
	_job_lock.unlock()


func _finish_job(queue_only := false) -> void:
	## The batch's meshes: into the place queue (queue_only: put in a few a
	## frame by _process), or all of them now.
	if _job >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_job)
		_job = -1
		for i in _job_keys.size():
			if _job_results[i] != null:
				_place_queue.append([_job_keys[i], _job_results[i]])
	if not queue_only:
		_drain_places(-1)
	_job_keys = []
	_job_results = []
	if _job_snap != null:
		_job_snap.free()
		_job_snap = null


func _drain_places(most: int) -> void:
	## Put in up to `most` finished meshes (-1: all of them), oldest first.
	var n := 0
	while not _place_queue.is_empty() and (most < 0 or n < maxi(1, most)):
		var e: Array = _place_queue.pop_front()
		_place_chunk(e[0], e[1])
		n += 1


func _frozen_copy() -> VoxelWorld:
	## A detached, read-only copy for worker threads to mesh from.
	var snap := VoxelWorld.new(false)
	snap.visual = false
	# real copies: Godot passes packed arrays by reference, so sharing them let
	# carving during a remesh show the worker a carved flag with no mask yet
	snap.data = data.duplicate()
	snap.micro_flag = micro_flag.duplicate()
	snap.micro = micro.duplicate()      # (the masks themselves are replaced, never edited, when carving)
	snap.gates = gates.duplicate()
	snap.orig_data = orig_data   # (never edited after the start: shared)
	return snap


func _rebuild_chunk(k: Vector3i) -> void:
	if not _place_queue.is_empty():   # (an older queued mesh of this chunk must not land on top later)
		_place_queue = _place_queue.filter(func(e: Array) -> bool: return e[0] != k)
	_place_chunk(k, ChunkMesher.build_arrays(self, k))


func _place_chunk(k: Vector3i, surfaces: Array) -> void:
	var mi: MeshInstance3D = _chunks.get(k)
	if mi == null:
		mi = MeshInstance3D.new()
		add_child(mi)
		_chunks[k] = mi
	# (the paper sun casts soft shadows; a chunk buried under a lid of ground
	# casts none: the ground above already shades everything under it, and
	# the shadow pass skips the whole chunk)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lidded(k) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.mesh = ChunkMesher.make_mesh(surfaces, _mat_opaque, _mat_trans)
	mi.visibility_range_end = _chunk_far()


var terrain_far := 0.0   # Graphics.terrain_far(): chunks further than this stop drawing (0: no limit)


func set_terrain_far(d: float) -> void:
	if is_equal_approx(d, terrain_far):
		return
	terrain_far = d
	for mi: MeshInstance3D in _chunks.values():
		mi.visibility_range_end = _chunk_far()


func _chunk_far() -> float:
	## (measured to the chunk's middle: half a chunk more, so a chunk any of
	## which is inside the range still draws)
	return terrain_far + CHUNK * 0.5 if terrain_far > 0.0 else 0.0


const LID_MARGIN := 4   # columns round a chunk that must be roofed too (the sun comes in at a slant)


func lidded(k: Vector3i) -> bool:
	## Underground: every column over the chunk (and LID_MARGIN round it) has
	## solid ground somewhere above the chunk's top. Stops at the first open
	## column, so a surface chunk costs a read or two; a buried one about a
	## read per column (the rock is right on top of it).
	var top := (k.y + 1) * CHUNK
	if top >= SY:
		return false
	for x in range(maxi(0, k.x * CHUNK - LID_MARGIN), mini(SX, (k.x + 1) * CHUNK + LID_MARGIN)):
		for z in range(maxi(0, k.z * CHUNK - LID_MARGIN), mini(SZ, (k.z + 1) * CHUNK + LID_MARGIN)):
			var roofed := false
			for y in range(top, SY):
				if Blocks.SOLID[data[x + SX * (z + SZ * y)]] == 1:
					roofed = true
					break
			if not roofed:
				return false
	return true


# ---------------------------------------------------------------- loading

func start_prebuild(centre: Vector3, view_radius := 0.0) -> void:
	## Mesh every waiting chunk on all CPU cores while a loading screen is up.
	## What a camera above `centre` can see goes first: the chunks that hold
	## the map's surface within `view_radius` of it, the middle first (the
	## loading screen's diorama shows as soon as those are in, see
	## prebuild_ready_near). The buried chunks - caves, the ground under the
	## hills - and the rest of the map follow, nearest first. Workers read a
	## frozen copy of the world (edits meanwhile are safe: they mark chunks
	## dirty again for later); finished meshes go in a few at a time each
	## frame; then `prebuilt`.
	BlockTextures.flags()            # its lazy set-up must not race on the workers
	mark_as_made()
	_finish_job()
	_pre_keys.clear()
	for k: Vector3i in _dirty.keys():
		if k.x >= 0 and k.y >= 0 and k.z >= 0 and k.x < SX / CHUNK and k.y < SY / CHUNK and k.z < SZ / CHUNK:
			_pre_keys.append(k)
	_dirty.clear()
	if _pre_keys.is_empty():
		prebuild_progress = 1.0
		prebuilt.emit.call_deferred()
		return
	# each chunk's place in the queue: seen-from-above chunks in view, by how
	# far out they are; then everything else, by distance
	var span := surface_spans() if view_radius > 0.0 else {}
	var rank := {}
	_pre_front = 0
	for k: Vector3i in _pre_keys:
		var mid := (Vector3(k) + Vector3(0.5, 0.5, 0.5)) * CHUNK
		var flat := Vector2(mid.x - centre.x, mid.z - centre.z).length()
		var lo_hi: Vector2i = span.get(Vector2i(k.x, k.z), Vector2i(0, -1))
		var seen := (k.y + 1) * CHUNK > lo_hi.x and k.y * CHUNK <= lo_hi.y
		if seen and flat - CHUNK * 0.71 <= view_radius:
			rank[k] = flat
			_pre_front += 1
		else:
			rank[k] = 100000.0 + mid.distance_to(centre) + (0.0 if seen else 1000.0)
	var first := func(a: Vector3i, b: Vector3i) -> bool:
		return float(rank[a]) < float(rank[b])
	_pre_keys.sort_custom(first)
	_pre_snap = _frozen_copy()
	_pre_results = []
	_pre_results.resize(_pre_keys.size())
	_pre_lock = Mutex.new()
	_pre_next = 0
	_pre_done = 0
	pre_stats = {"chunks": _pre_keys.size(), "t0": Time.get_ticks_msec(), "meshed": -1, "placed": -1,
		"place_ms": 0, "worst_chunk": 0, "waits": 0, "front": _pre_front, "front_ms": -1}
	prebuild_progress = 0.0
	# high priority: Godot runs low-priority tasks on only about a third of its threads
	_pre_task = WorkerThreadPool.add_group_task(_prebuild_one.bind(_pre_keys.duplicate(), _pre_snap), _pre_keys.size(), -1, true)


func prebuild_ready_near(at: Vector3, radius: float) -> bool:
	## Is what a camera above the map's middle sees in place yet? With a
	## view radius given to start_prebuild that is its front group (the
	## surface chunks in view); without one, every chunk within `radius` of
	## `at` (which should be the centre start_prebuild was given).
	if prebuild_progress >= 1.0 or _pre_keys.is_empty():
		return true
	if _pre_front > 0:
		return _pre_next >= _pre_front
	var n := 0
	while n < _pre_keys.size() and (Vector3(_pre_keys[n]) * CHUNK).distance_to(at) <= radius:
		n += 1
	return _pre_next >= n


func surface_spans() -> Dictionary:
	## For each chunk column (Vector2i chunk x, z): the heights (lowest,
	## highest) between which something can be seen from above - from the
	## lowest ground in or right beside the column (a cliff next to a valley
	## shows down to the valley floor) up to its highest block. Every other
	## column is sampled, plus the column's edges.
	var heights := PackedInt32Array()
	var n := SX / 2
	heights.resize(n * (SZ / 2))
	for hz in SZ / 2:
		for hx in n:
			heights[hx + n * hz] = surface_y(hx * 2, hz * 2)
	var out := {}
	var per := CHUNK / 2
	for cz in SZ / CHUNK:
		for cx in SX / CHUNK:
			var lo := SY
			var hi := 0
			for hz in range(maxi(0, cz * per - 1), mini(SZ / 2, (cz + 1) * per + 1)):
				for hx in range(maxi(0, cx * per - 1), mini(n, (cx + 1) * per + 1)):
					var h := heights[hx + n * hz]
					lo = mini(lo, h)
					hi = maxi(hi, h)
			out[Vector2i(cx, cz)] = Vector2i(lo - 2, hi)
	return out


func _prebuild_one(i: int, keys: Array[Vector3i], snap: VoxelWorld) -> void:
	var surfaces := ChunkMesher.build_arrays(snap, keys[i])
	_pre_lock.lock()
	_pre_results[i] = surfaces
	_pre_done += 1
	if _pre_done == keys.size():
		pre_stats["meshed"] = Time.get_ticks_msec() - int(pre_stats.get("t0", 0))
	_pre_lock.unlock()


func _prebuild_place() -> void:
	var t0 := Time.get_ticks_msec()
	while _pre_next < _pre_keys.size() and Time.get_ticks_msec() - t0 < 10:
		_pre_lock.lock()
		var surfaces: Variant = _pre_results[_pre_next]
		_pre_results[_pre_next] = null
		_pre_lock.unlock()
		if surfaces == null:
			pre_stats["waits"] = int(pre_stats.get("waits", 0)) + 1
			break             # the workers haven't got to this one yet
		var c0 := Time.get_ticks_msec()
		_place_chunk(_pre_keys[_pre_next], surfaces)
		var took := Time.get_ticks_msec() - c0
		pre_stats["place_ms"] = int(pre_stats.get("place_ms", 0)) + took
		pre_stats["worst_chunk"] = maxi(int(pre_stats.get("worst_chunk", 0)), took)
		_pre_next += 1
		if _pre_next == _pre_front:
			pre_stats["front_ms"] = Time.get_ticks_msec() - int(pre_stats.get("t0", 0))
	prebuild_progress = float(_pre_next) / float(_pre_keys.size())
	if _pre_next >= _pre_keys.size():
		pre_stats["placed"] = Time.get_ticks_msec() - int(pre_stats.get("t0", 0))
		_end_prebuild()
		prebuilt.emit()


func _end_prebuild() -> void:
	if _pre_task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_pre_task)
		_pre_task = -1
	if _pre_snap != null:
		_pre_snap.free()
		_pre_snap = null
	_pre_results = []


func _exit_tree() -> void:
	_end_prebuild()      # leaving mid-load (quit to menu): let the workers finish, then tidy up
	_finish_job()


# ---------------------------------------------------------------- persistence

func save_to(path: String, extra: Dictionary = {}) -> bool:
	## Format: header, sizes, zstd block data, then one Variant holding the
	## carved-block masks and any extra state (siege machines).
	## Written to a temporary file first and swapped in, so a crash mid-save
	## never leaves a broken map. Last come SAVE_SUM and a checksum: builds
	## before it stop reading at the Variant and never see them.
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var masks := {}
	for c: Vector3i in micro:
		masks[c.x + SX * (c.z + SZ * c.y)] = micro[c]
	var tail := {"v": SAVE_VERSION, "micro": masks, "gates": _gates_by_index(), "extra": extra}
	var err := Config.write_atomic(path, func(tmp: String) -> int:
		var f := FileAccess.open(tmp, FileAccess.WRITE_READ)
		if f == null:
			return FileAccess.get_open_error()
		f.store_pascal_string(SAVE_MAGIC)
		f.store_32(SX)
		f.store_32(SY)
		f.store_32(SZ)
		var packed := data.compress(FileAccess.COMPRESSION_ZSTD)
		f.store_32(packed.size())
		f.store_buffer(packed)
		f.store_var(tail, false)
		var body := f.get_position()
		f.seek(0)
		var sum := _md5(f.get_buffer(body))
		f.store_buffer(SAVE_SUM.to_ascii_buffer())
		f.store_buffer(sum)
		var bad := f.get_error()
		f.close()
		return bad)
	if err != OK:
		Log.warn("map save failed: %s (error %d)" % [path, err])
		return false
	return true


static func _md5(bytes: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(bytes)
	return h.finish()


func mark_original() -> void:
	## The map as it stands is "as made" (the match begins): from now on each
	## changed cell remembers what it held, for dug faces to look dug to a
	## player who joins later as well.
	edited.clear()


func snapshot() -> Dictionary:
	## The whole terrain (blocks + carvings) as one compact Variant, for a
	## player joining a networked match - with what each changed cell held
	## when the match began.
	var masks := {}
	for c: Vector3i in micro:
		masks[c.x + SX * (c.z + SZ * c.y)] = micro[c]
	var orig := PackedInt32Array()   # (index, block) pairs, packed: liquids alone change a lot of cells
	for i: int in edited:
		orig.append(i)
		orig.append(int(edited[i]))
	var packed := orig.to_byte_array()
	return {"d": data.compress(FileAccess.COMPRESSION_ZSTD), "m": masks, "g": _gates_by_index(),
		"o": packed.compress(FileAccess.COMPRESSION_ZSTD), "on": packed.size()}


func apply_snapshot(snap: Variant) -> bool:
	## Validates like load_from: a bad snapshot is rejected, never half-applied.
	if not (snap is Dictionary) or not (snap.get("d") is PackedByteArray) or not (snap.get("m") is Dictionary):
		return false
	var raw: PackedByteArray = (snap["d"] as PackedByteArray).decompress(SX * SY * SZ, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != SX * SY * SZ:
		return false
	for i in raw.size():
		if raw[i] >= Blocks.COUNT:
			return false
	var new_micro := {}
	var masks: Dictionary = snap["m"]
	for key: Variant in masks:
		var mask: Variant = masks[key]
		if not (key is int) or not (mask is PackedByteArray) or int(key) < 0 or int(key) >= raw.size() \
				or (mask as PackedByteArray).size() != Blocks.MICRO_COUNT or raw[int(key)] == Blocks.AIR:
			return false
		var idx := int(key)
		new_micro[Vector3i(idx % SX, idx / (SX * SZ), (idx / SX) % SZ)] = mask
	var new_gates: Variant = _read_gates(snap.get("g", {}), raw)
	if new_gates == null:
		return false
	var new_edited := {}
	if snap.get("o") is PackedByteArray and snap.get("on") is int and int(snap["on"]) > 0 and int(snap["on"]) % 8 == 0 and int(snap["on"]) <= raw.size() * 8:
		var pairs := (snap["o"] as PackedByteArray).decompress(int(snap["on"]), FileAccess.COMPRESSION_ZSTD).to_int32_array()
		for k in range(0, pairs.size() - 1, 2):
			if pairs[k] >= 0 and pairs[k] < raw.size() and pairs[k + 1] >= 0 and pairs[k + 1] < Blocks.COUNT:
				new_edited[pairs[k]] = pairs[k + 1]
	data = raw
	micro = new_micro
	gates = new_gates
	edited = new_edited
	reindex()
	return true


func _gates_by_index() -> Dictionary:
	var out := {}
	for c: Vector3i in gates:
		out[c.x + SX * (c.z + SZ * c.y)] = int(gates[c])
	return out


static func _read_gates(raw_gates: Variant, raw: PackedByteArray) -> Variant:
	## Validated gate layers, or null if the data is malformed.
	if not (raw_gates is Dictionary):
		return null
	var out := {}
	for key: Variant in raw_gates:
		var team: Variant = raw_gates[key]
		if not (key is int) or not (team is int) or int(key) < 0 or int(key) >= raw.size() or (int(team) != 0 and int(team) != 1) \
				or not Blocks.GATE_GADGETS.has(int(raw[int(key)])):
			return null
		var idx := int(key)
		out[Vector3i(idx % SX, idx / (SX * SZ), (idx / SX) % SZ)] = int(team)
	return out


func line_of_sight(a: Vector3, b: Vector3) -> bool:
	## True when nothing opaque lies between two points. Glass, water, team
	## gates, gadgets and holes chiselled through a block do not block sight.
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return true
	var dir := d / length
	var cell := Vector3i(floori(a.x), floori(a.y), floori(a.z))
	var goal := Vector3i(floori(b.x), floori(b.y), floori(b.z))
	var step := Vector3i.ZERO
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for k in 3:
		if absf(dir[k]) < 0.0000001:
			t_max[k] = INF
			t_delta[k] = INF
		else:
			step[k] = 1 if dir[k] > 0.0 else -1
			t_max[k] = (float(cell[k] + (1 if dir[k] > 0.0 else 0)) - a[k]) / dir[k]
			t_delta[k] = absf(1.0 / dir[k])
	var t := 0.0
	for i in 400:
		if cell == goal:
			return true
		var axis := 0
		if t_max.y < t_max.x and t_max.y <= t_max.z:
			axis = 1
		elif t_max.z < t_max.x and t_max.z < t_max.y:
			axis = 2
		var t_next: float = minf(t_max[axis], length)
		if cell != Vector3i(floori(a.x), floori(a.y), floori(a.z)) and Blocks.OPAQUE[get_cell(cell)] == 1:
			if not has_micro(cell):
				return false
			# a carved block: blocked only if the line actually meets a microvoxel
			if _micro_segment_hits(cell, a + dir * t, a + dir * t_next):
				return false
		t = t_max[axis]
		if t > length:
			return true
		cell[axis] += step[axis]
		t_max[axis] += t_delta[axis]
	return true


func _micro_segment_hits(c: Vector3i, p0: Vector3, p1: Vector3) -> bool:
	## Does the segment p0-p1 (inside carved block c) pass through any of its
	## microvoxels? Steps through every microvoxel it crosses (a 7 x 7 x 7 DDA),
	## so a thin carved sheet stops a line at any depth.
	var mask: PackedByteArray = micro[c]
	var o := (p0 - Vector3(c)) * float(M)
	var e := (p1 - Vector3(c)) * float(M)
	var d := e - o
	var length := d.length()
	var g := Vector3i(clampi(floori(o.x), 0, M - 1), clampi(floori(o.y), 0, M - 1), clampi(floori(o.z), 0, M - 1))
	if length < 0.000001:
		return mask[g.x + M * (g.z + M * g.y)] != 0
	var dir := d / length
	var step := Vector3i.ZERO
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for k in 3:
		if absf(dir[k]) < 0.0000001:
			t_max[k] = INF
			t_delta[k] = INF
		else:
			step[k] = 1 if dir[k] > 0.0 else -1
			t_max[k] = (float(g[k] + (1 if dir[k] > 0.0 else 0)) - o[k]) / dir[k]
			t_delta[k] = absf(1.0 / dir[k])
	for i in 3 * M + 3:
		if mask[g.x + M * (g.z + M * g.y)] != 0:
			return true
		var axis := 0
		if t_max.y < t_max.x and t_max.y <= t_max.z:
			axis = 1
		elif t_max.z < t_max.x and t_max.z < t_max.y:
			axis = 2
		if t_max[axis] > length:
			return false
		g[axis] += step[axis]
		if g[axis] < 0 or g[axis] >= M:
			return false
		t_max[axis] += t_delta[axis]
	return false


func gate_at(c: Vector3i) -> int:
	## Team of the gate in this cell, plain or holding a gadget; -1 if none.
	var id := get_cell(c)
	if Blocks.is_gate(id):
		return Blocks.gate_team(id)
	return int(gates.get(c, -1))


func layered_gate(c: Vector3i) -> int:
	## Team of a gate that holds a gadget in this cell, or -1.
	return int(gates.get(c, -1)) if not gates.is_empty() else -1


func set_gate_layer(c: Vector3i, team: int) -> void:
	## team -1 removes the layer (the block id is left as it is).
	if team < 0:
		if gates.erase(c):
			_mark_dirty(c)
			gate_layer_changed.emit(c)
		return
	gates[c] = team
	_mark_dirty(c)
	gate_layer_changed.emit(c)


func solid_for_at(c: Vector3i, team: int) -> bool:
	## Collision for a rat of `team`, including gates that hold gadgets.
	if not gates.is_empty() and gates.has(c) and int(gates[c]) != team:
		return true
	return Blocks.solid_for(get_cell(c), team)


func micro_mask(c: Vector3i) -> Variant:
	## The carving of one cell, or null when it is a plain block.
	return micro[c] if has_micro(c) else null


const MAPS_DIR := "user://maps"


static func file_ok(path: String) -> bool:
	## Quick header check (magic + size) without loading the whole map.
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var ok := f.get_length() > 16 and f.get_32() == SAVE_MAGIC.length()   # (first, or a junk file's first bytes read as a huge text)
	f.seek(0)
	ok = ok and f.get_pascal_string() == SAVE_MAGIC and f.get_32() == SX and f.get_32() == SY and f.get_32() == SZ
	f.close()
	return ok


static func list_maps() -> Array[String]:
	## Saved / exported maps this version can load, newest first.
	var out: Array[String] = []
	var d := DirAccess.open(MAPS_DIR)
	if d == null:
		return out
	var found: Array = []
	for f in d.get_files():
		if f.ends_with(".bwmap") and file_ok(MAPS_DIR + "/" + f):
			found.append([FileAccess.get_modified_time(MAPS_DIR + "/" + f), f])
	found.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	for e: Array in found:
		out.append(MAPS_DIR + "/" + String(e[1]))
	return out


func _refuse(path: String, why: String, detail: String) -> bool:
	load_error = why
	Log.warn("map load rejected (%s): %s" % [detail, path])
	return false


const MAP_DAMAGED := "That map file is damaged"
const MAP_TOO_NEW := "That map was made in a newer version of Burrow Wars"
const MAP_NOT_ONE := "That file isn't a Burrow Wars map"


func load_from(path: String) -> bool:
	## Rejects malformed or mismatched saves instead of corrupting the world:
	## nothing changes unless the whole file is good. `load_error` says why.
	load_error = ""
	if not FileAccess.file_exists(path):
		return _refuse(path, "That map file isn't there any more", "no such file")
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return _refuse(path, MAP_DAMAGED, "empty or unreadable")
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _refuse(path, "That map file can't be opened", "error %d" % FileAccess.get_open_error())
	if bytes.size() < 24 or bytes.decode_u32(0) != SAVE_MAGIC.length() or f.get_pascal_string() != SAVE_MAGIC:
		return _refuse(path, MAP_NOT_ONE, "bad header")
	if f.get_32() != SX or f.get_32() != SY or f.get_32() != SZ:
		return _refuse(path, "That map is a different size from the ones this version plays", "size mismatch")
	var n := f.get_32()
	if n <= 0 or n > 8 * SX * SY * SZ or f.get_position() + n > bytes.size():
		return _refuse(path, MAP_DAMAGED, "bad length")
	var after := f.get_position() + n
	# (the checksum first: it finds damage no other check would, a changed block say)
	var end := bytes.size() - SAVE_SUM.length() - 16
	var summed := end > after and bytes.slice(end, end + SAVE_SUM.length()) == SAVE_SUM.to_ascii_buffer()
	if summed and _md5(bytes.slice(0, end)) != bytes.slice(end + SAVE_SUM.length()):
		return _refuse(path, MAP_DAMAGED, "bad checksum")
	var raw := f.get_buffer(n).decompress(SX * SY * SZ, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != SX * SY * SZ:
		return _refuse(path, MAP_DAMAGED, "corrupt data")
	var new_micro := {}
	var new_gates: Variant = {}
	var extra := {}
	var tail: Variant = {}
	if after < bytes.size():   # older saves simply end here
		if after + 4 > bytes.size() or after + 4 + bytes.decode_u32(after) > bytes.size():
			return _refuse(path, MAP_DAMAGED, "cut short")
		tail = f.get_var(false)
		if not (tail is Dictionary) or not ((tail as Dictionary).get("micro", {}) is Dictionary):
			return _refuse(path, MAP_DAMAGED, "bad carving data")
	var made: Variant = (tail as Dictionary).get("v", 1)
	if not (made is int) or int(made) > SAVE_VERSION:
		return _refuse(path, MAP_TOO_NEW, "version %s" % str(made))
	for i in raw.size():
		if raw[i] >= Blocks.COUNT:
			return _refuse(path, MAP_TOO_NEW, "unknown block id %d" % raw[i])
	if int(made) >= 2 and not summed:   # (this format always ends in one)
		return _refuse(path, MAP_DAMAGED, "no checksum")
	var masks: Dictionary = (tail as Dictionary).get("micro", {})
	for key: Variant in masks:
		var mask: Variant = masks[key]
		if not (key is int) or not (mask is PackedByteArray) or int(key) < 0 or int(key) >= raw.size() \
				or (mask as PackedByteArray).size() != Blocks.MICRO_COUNT or raw[int(key)] == Blocks.AIR:
			return _refuse(path, MAP_DAMAGED, "bad carving entry")
		var idx := int(key)
		new_micro[Vector3i(idx % SX, idx / (SX * SZ), (idx / SX) % SZ)] = mask
	if (tail as Dictionary).get("extra", {}) is Dictionary:
		extra = (tail as Dictionary).get("extra", {})
	new_gates = _read_gates((tail as Dictionary).get("gates", {}), raw)
	if new_gates == null:
		return _refuse(path, MAP_DAMAGED, "bad gate data")
	edited.clear()   # (a loaded map is a fresh start)
	data = raw
	micro = new_micro
	gates = new_gates
	loaded_extra = extra
	reindex()
	return true
