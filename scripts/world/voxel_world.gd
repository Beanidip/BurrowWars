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
const M := Blocks.MICRO

var data := PackedByteArray()
var damage: Dictionary = {}        # Vector3i -> accumulated hits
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
var points_of_interest: Array[Vector3] = []
var visual := true

signal prebuilt                   # start_prebuild finished: every chunk has its mesh

var prebuild_progress := 1.0       # 0..1 while start_prebuild is meshing the map

var _dirty: Dictionary = {}
var _chunks: Dictionary = {}
var _pre_keys: Array[Vector3i] = []
var _pre_results: Array = []
var _pre_lock: Mutex
var _pre_task := -1
var _pre_snap: VoxelWorld
var _pre_next := 0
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
# Papercraft: the block grid as two 3D textures the terrain shaders read, so a
# face knows its neighbours (soft ambient occlusion in corners, edge lines only
# on real corners) and whether it was dug out (the air in front of it was solid
# when the map was made: cut cardboard shows its corrugated inside). One layer
# per y, SX x SZ texels of raw block ids.
var _vox_now: Texture2DArray
var _vox_orig: Texture2DArray
var _vox_layers: Array[Image] = []
var _vox_dirty: Dictionary = {}    # y -> true: layers to upload
var _vox_wait := 0.0
const VOX_UPLOAD_GAP := 0.12       # seconds between uploads while blocks are changing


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
	var lut := PackedFloat32Array()
	lut.resize(128)
	for id in Blocks.COUNT:
		lut[id] = float(Blocks.OPAQUE[id])
	_mat_opaque.set_shader_parameter("scrap_tex", load("res://assets/blocks/scrap_paper.png"))
	for mat: ShaderMaterial in [_mat_opaque, _mat_trans]:
		mat.set_shader_parameter("opaque_lut", lut)
		mat.set_shader_parameter("world_size", Vector3(SX, SY, SZ))


func _vox_layer(y: int) -> Image:
	return Image.create_from_data(SX, SZ, false, Image.FORMAT_R8, data.slice(SX * SZ * y, SX * SZ * (y + 1)))


func build_vox_textures() -> void:
	## The block grid for the shaders, as it is now; also kept as "the map as
	## made", which tells dug-out faces from natural ones.
	if not visual:
		return
	orig_data = data.duplicate()
	for i: int in edited:
		orig_data[i] = int(edited[i])   # (cells changed since the match began: as they were made)
	_vox_layers.clear()
	for y in SY:
		_vox_layers.append(_vox_layer(y))
	# (layered textures, one layer per block height: a change re-uploads
	# only its own 16 KB layer, not the whole 1 MB grid)
	_vox_now = Texture2DArray.new()
	_vox_now.create_from_images(_vox_layers)
	_vox_orig = Texture2DArray.new()
	_vox_orig.create_from_images(_vox_layers)
	_vox_dirty.clear()
	for mat: ShaderMaterial in [_mat_opaque, _mat_trans]:
		mat.set_shader_parameter("vox_now", _vox_now)
		mat.set_shader_parameter("vox_orig", _vox_orig)


func _vox_upload(delta: float) -> void:
	_vox_wait -= delta
	if _vox_dirty.is_empty() or _vox_now == null or _vox_wait > 0.0:
		return
	if smooth:
		return   # (nothing reads the grid; dirty layers wait)
	for y: int in _vox_dirty:
		_vox_layers[y] = _vox_layer(y)
		_vox_now.update_layer(_vox_layers[y], y)
	_vox_dirty.clear()
	_vox_wait = VOX_UPLOAD_GAP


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
	if visual:
		_vox_dirty[c.y] = true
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
	for i in 200:
		if i > 0:
			var id := get_cell(cell)
			var hit := (Blocks.SOLID[id] == 1 or (not gates.is_empty() and gates.has(cell))) if solid_only else (Blocks.TARGETABLE[id] == 1)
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


func solid_point(p: Vector3) -> bool:
	## Point test against solid terrain, honouring carved blocks.
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var id := get_cell(c)
	if Blocks.SOLID[id] == 0:
		return not gates.is_empty() and gates.has(c)   # a gate holding a ladder or highway is still a wall to loose things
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
				if not has_micro(c) or (micro[c] as PackedByteArray)[mv.x + M * (mv.z + M * mv.y)] != 0:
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


func rebuild_dirty(budget: int) -> void:
	var done := 0
	for k: Vector3i in _dirty.keys():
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
	_vox_upload(_delta)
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

func start_prebuild(centre: Vector3) -> void:
	## Mesh every waiting chunk on all CPU cores, nearest to `centre` first,
	## while a loading screen is up. Workers read a frozen copy of the world
	## (edits meanwhile are safe: they mark chunks dirty again for later);
	## finished meshes go in a few at a time each frame; then `prebuilt`.
	BlockTextures.flags()            # its lazy set-up must not race on the workers
	build_vox_textures()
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
	var near := func(a: Vector3i, b: Vector3i) -> bool:
		return (Vector3(a) * CHUNK).distance_squared_to(centre) < (Vector3(b) * CHUNK).distance_squared_to(centre)
	_pre_keys.sort_custom(near)
	_pre_snap = _frozen_copy()
	_pre_results = []
	_pre_results.resize(_pre_keys.size())
	_pre_lock = Mutex.new()
	_pre_next = 0
	prebuild_progress = 0.0
	# high priority: Godot runs low-priority tasks on only about a third of its threads
	_pre_task = WorkerThreadPool.add_group_task(_prebuild_one.bind(_pre_keys.duplicate(), _pre_snap), _pre_keys.size(), -1, true)


func prebuild_ready_near(at: Vector3, radius: float) -> bool:
	## Have all the chunks within `radius` of `at` been placed yet? (`at` should
	## be the centre start_prebuild was given: the chunks go in nearest first.)
	if prebuild_progress >= 1.0 or _pre_keys.is_empty():
		return true
	var n := 0
	while n < _pre_keys.size() and (Vector3(_pre_keys[n]) * CHUNK).distance_to(at) <= radius:
		n += 1
	return _pre_next >= n


func _prebuild_one(i: int, keys: Array[Vector3i], snap: VoxelWorld) -> void:
	var surfaces := ChunkMesher.build_arrays(snap, keys[i])
	_pre_lock.lock()
	_pre_results[i] = surfaces
	_pre_lock.unlock()


func _prebuild_place() -> void:
	var t0 := Time.get_ticks_msec()
	while _pre_next < _pre_keys.size() and Time.get_ticks_msec() - t0 < 10:
		_pre_lock.lock()
		var surfaces: Variant = _pre_results[_pre_next]
		_pre_results[_pre_next] = null
		_pre_lock.unlock()
		if surfaces == null:
			break             # the workers haven't got to this one yet
		_place_chunk(_pre_keys[_pre_next], surfaces)
		_pre_next += 1
	prebuild_progress = float(_pre_next) / float(_pre_keys.size())
	if _pre_next >= _pre_keys.size():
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
	## never leaves a broken map.
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var masks := {}
	for c: Vector3i in micro:
		masks[c.x + SX * (c.z + SZ * c.y)] = micro[c]
	var tail := {"micro": masks, "gates": _gates_by_index(), "extra": extra}
	var err := Config.write_atomic(path, func(tmp: String) -> int:
		var f := FileAccess.open(tmp, FileAccess.WRITE)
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
		var bad := f.get_error()
		f.close()
		return bad)
	if err != OK:
		Log.warn("map save failed: %s (error %d)" % [path, err])
		return false
	return true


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
	var ok := f.get_length() > 16 and f.get_pascal_string() == SAVE_MAGIC and f.get_32() == SX and f.get_32() == SY and f.get_32() == SZ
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


func load_from(path: String) -> bool:
	## Rejects malformed or mismatched saves instead of corrupting the world.
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	if f.get_pascal_string() != SAVE_MAGIC:
		Log.warn("map load rejected (bad header): " + path)
		return false
	if f.get_32() != SX or f.get_32() != SY or f.get_32() != SZ:
		Log.warn("map load rejected (size mismatch): " + path)
		return false
	var n := f.get_32()
	if n <= 0 or n > 8 * SX * SY * SZ:
		Log.warn("map load rejected (bad length): " + path)
		return false
	var raw := f.get_buffer(n).decompress(SX * SY * SZ, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != SX * SY * SZ:
		Log.warn("map load rejected (corrupt data): " + path)
		return false
	for i in raw.size():
		if raw[i] >= Blocks.COUNT:
			Log.warn("map load rejected (unknown block id): " + path)
			return false
	var new_micro := {}
	var new_gates: Variant = {}
	var extra := {}
	if f.get_position() < f.get_length():   # older saves simply end here
		var tail: Variant = f.get_var(false)
		if not (tail is Dictionary) or not (tail.get("micro", {}) is Dictionary):
			Log.warn("map load rejected (bad carving data): " + path)
			return false
		var masks: Dictionary = tail["micro"]
		for key: Variant in masks:
			var mask: Variant = masks[key]
			if not (key is int) or not (mask is PackedByteArray) or int(key) < 0 or int(key) >= raw.size() \
					or (mask as PackedByteArray).size() != Blocks.MICRO_COUNT or raw[int(key)] == Blocks.AIR:
				Log.warn("map load rejected (bad carving entry): " + path)
				return false
			var idx := int(key)
			new_micro[Vector3i(idx % SX, idx / (SX * SZ), (idx / SX) % SZ)] = mask
		if tail.get("extra", {}) is Dictionary:
			extra = tail["extra"]
		new_gates = _read_gates(tail.get("gates", {}), raw)
		if new_gates == null:
			Log.warn("map load rejected (bad gate data): " + path)
			return false
	edited.clear()   # (a loaded map is a fresh start)
	data = raw
	micro = new_micro
	gates = new_gates
	loaded_extra = extra
	reindex()
	return true
