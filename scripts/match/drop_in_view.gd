class_name DropInView
extends Node3D
## Drop-in placement (docs/STYLE_GUIDE.md section 4a): a block, gizmo or stone
## patch someone places falls the last few inches into its cell, lands with a
## hollow cardboard THOCK, squashes, springs back once and puffs a little chalk
## dust. View only: the block is already in the world (and on the server) the
## moment it is placed. A pooled stand-in mesh does the drop while the cell's
## chunk holds its remesh (VoxelWorld.hold_remesh); once it lands, the real mesh
## takes over and the stand-in goes back to the pool.
##
## Cells set in the same frame as the "place" event (a Builder patch, a paste)
## drop together as one piece with one THOCK and one puff. Machines and
## Menagerie sentries are their own nodes: their views call pose() on them.
## Settings > Reduced motion: no drop, squash or bounce; the THOCK stays.

const CHALK := Color(0.95, 0.94, 0.9)
const REST_GROW := 1.008       # the stand-in at rest, a hair over its cell (no z-fight while the real mesh comes in)
const LINGER_MAX := 0.6        # a landed stand-in waits at most this long for its cell's new mesh
const GROUP_REACH := 9         # cells set this frame up to this far from the event drop with it (a paste is at most 9 wide)

var view: MatchView
var _mat: Material
var _meshes: Dictionary = {}   # cache key -> ArrayMesh (one per block id, printer pose)
var _pool: Array[Node3D] = []
var _live: Array = []          # [root, t, cells, landed]
var thocks := 0                # THOCKs played (tests)


static func duration() -> float:
	return Config.DROP_FALL + Config.DROP_POP + Config.DROP_SETTLE


static func enabled() -> bool:
	return not bool(Config.get_value("reduced_motion"))


static func pose(t: float) -> Array:
	## [lift above the cell, scale] `t` seconds after the piece was placed
	## (scaled about the piece's base). Done (and at rest) after duration().
	var fall := Config.DROP_FALL
	var sq: Vector2 = Config.DROP_SQUASH
	if t < 0.0:
		return [Config.DROP_LIFT, Vector3(0.94, 1.08, 0.94)]
	if t < fall:   # (1) anticipation: falling in, a little stretched, ease-in
		var k := t / fall
		return [Config.DROP_LIFT * (1.0 - k * k), Vector3(0.94, 1.08, 0.94).lerp(Vector3.ONE, k * 0.5)]
	t -= fall
	if t < Config.DROP_POP:   # (2) the pop: flat on the floor, squashed
		return [0.0, Vector3(sq.x, sq.y, sq.x)]
	t -= Config.DROP_POP
	if t < Config.DROP_SETTLE:   # (3) settle: back to shape with one small overshoot
		var k := t / Config.DROP_SETTLE
		var w := cos(k * PI * 1.5) * (1.0 - k)   # 1 -> 0 -> -0.33 -> 0
		return [0.0, Vector3(1.0 + (sq.x - 1.0) * w, 1.0 + (sq.y - 1.0) * w, 1.0 + (sq.x - 1.0) * w)]
	return [0.0, Vector3.ONE]


func _ready() -> void:
	_mat = PaperKit.vertex_mat(PaperKit.AUTO, 2.0)   # (card and paper, like the machines)


func busy() -> int:
	## Stand-ins in the air or waiting for their mesh (tests).
	return _live.size()


func on_place(pos: Vector3, id: int) -> String:
	## The "place" event. Returns what it did: "drop" (a stand-in drops in),
	## "machine" (a machine or sentry: its own view animates it), "still"
	## (reduced motion, too many at once, or nothing to draw: it just appears),
	## "" (no block there: a dropped cheese).
	var w := view.m.world
	var cell := Vector3i(pos.round())
	if Blocks.is_machine(id) or Blocks.is_sentry(id):
		_land_fx(Vector3(cell) + Vector3(0.5, 0, 0.5), Config.DROP_FALL if enabled() else 0.0)
		return "machine"
	if w.get_cell(cell) != id:
		return ""
	var cells := _group(cell, id)
	if not enabled() or _live.size() >= Config.DROP_MAX or cells.is_empty():
		_land_fx(_base(cells if not cells.is_empty() else [cell]), 0.0)
		return "still"
	var root := _take()
	_fill(root, cells)
	root.position = _base(cells)
	var p := pose(0.0)
	root.position.y += float(p[0])
	root.scale = p[1]
	root.visible = true
	for c: Vector3i in cells:
		w.hold_remesh(c, duration())
	_live.append([root, 0.0, cells, false])
	return "drop"


func _group(cell: Vector3i, id: int) -> Array[Vector3i]:
	## The cells dropping with this event: everything solid set this frame near
	## it (a patch, a paste), or just this cell. Empty: nothing to draw a stand-in of.
	var out: Array[Vector3i] = []
	if _boxes(cell, id).is_empty():
		return out
	out.append(cell)
	var w := view.m.world
	for c: Vector3i in w.changed_this_frame():
		if c == cell or out.size() >= Config.DROP_GROUP_MAX:
			continue
		if absi(c.x - cell.x) > GROUP_REACH or absi(c.y - cell.y) > GROUP_REACH or absi(c.z - cell.z) > GROUP_REACH:
			continue
		var b := w.get_cell(c)
		if b == Blocks.AIR or b == Blocks.WATER or b == Blocks.LAVA or Blocks.is_machine(b) or Blocks.is_sentry(b):
			continue
		if not _boxes(c, b).is_empty():
			out.append(c)
	return out


func _base(cells: Array) -> Vector3:
	## The bottom middle of the cells: the drop scales about it.
	var lo := Vector3(cells[0])
	var hi := lo
	for c: Vector3i in cells:
		lo = lo.min(Vector3(c))
		hi = hi.max(Vector3(c))
	return Vector3((lo.x + hi.x + 1.0) * 0.5, lo.y, (lo.z + hi.z + 1.0) * 0.5)


func _boxes(cell: Vector3i, id: int) -> Array:
	## [min, max, colour, terrain UV tag] boxes in the cell (0..1) the stand-in
	## is made of: the same craft models and paper tags the chunk mesher draws
	## (GizmoModels, PrinterModel), on the block's cube when it is one, so the
	## stand-in shades exactly like the block it becomes.
	var out: Array = []
	if Blocks.is_teleporter(id):
		for bx: Array in PrinterModel.boxes(not Blocks.is_tele_in(id), PrinterModel.facing(cell)):
			out.append([bx[0], bx[1], PrinterModel.color(bx[2], Blocks.tele_team(id)), Vector2.ZERO])
		return out
	var parts: Array = GizmoModels.boxes(id)
	var def: Array = Blocks.DEFS[id]
	if bool(def[4]) or (bool(def[3]) and parts.is_empty()):
		var mode := ChunkMesher.shade_mode(id)
		out.append([Vector3.ZERO, Vector3.ONE, Blocks.COLOR[id], Vector2(ChunkMesher.paper_code(id), 2 if mode == 2 else 1)])
	for bx: Array in parts:
		out.append([bx[0], bx[1], bx[2], Vector2(int(bx[3]), 0)])
	return out


func _fill(root: Node3D, cells: Array[Vector3i]) -> void:
	var mi := root.get_child(0) as MeshInstance3D
	var w := view.m.world
	if cells.size() == 1:
		var c := cells[0]
		var id := w.get_cell(c)
		var key := "%d|%d" % [id, PrinterModel.facing(c) if Blocks.is_teleporter(id) else 0]
		if not _meshes.has(key):
			_meshes[key] = _mesh([[Vector3.ZERO, _boxes(c, id)]])
		mi.mesh = _meshes[key]
		mi.position = Vector3(-0.5, 0, -0.5)
		return
	# a patch or a paste: one mesh for the lot, built once (it plays once)
	var base := _base(cells)
	var parts: Array = []
	for c: Vector3i in cells:
		parts.append([Vector3(c) - base, _boxes(c, w.get_cell(c))])
	mi.mesh = _mesh(parts)
	mi.position = Vector3.ZERO


func _mesh(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	for part: Array in parts:
		var at: Vector3 = part[0]
		for b: Array in part[1]:
			var s0 := v.size()
			ChunkMesher._box(v, col, at + (b[0] as Vector3), at + (b[1] as Vector3), b[2])
			for i in v.size() - s0:
				uv.append(b[3])
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	uv2.fill(Vector2(1.0, 0.0))     # (no corner shading, not dug)
	var mesh := ArrayMesh.new()
	ChunkMesher._commit(mesh, v, col, _material(), uv, ChunkMesher.face_normals(v), uv2)
	return mesh


func _material() -> Material:
	## The world's own terrain material (it follows the Graphics look), so the
	## stand-in matches the block it becomes; a card material without a world.
	var m: Material = view.m.world.terrain_material() if view != null and view.m != null and view.m.world != null else null
	return m if m != null else _mat


func _take() -> Node3D:
	if not _pool.is_empty():
		return _pool.pop_back()
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	add_child(root)
	return root


func _land_fx(base: Vector3, delay: float) -> void:
	## The THOCK and the chalk puff, when the piece lands.
	if delay > 0.0:
		get_tree().create_timer(delay, false).timeout.connect(_land_fx.bind(base, 0.0))
		return
	thocks += 1
	view._sound("card_thock", base + Vector3(0, 0.3, 0), randf_range(0.92, 1.08))
	if String(Config.get_value("graphics")) != "low":   # (Potato: no puff)
		view._burst(base + Vector3(0, 0.08, 0), CHALK, Graphics.fx_amount(5), 1.4, 0.45)


func _process(delta: float) -> void:
	var i := 0
	while i < _live.size():
		var e: Array = _live[i]
		var root: Node3D = e[0]
		var t := float(e[1]) + delta
		e[1] = t
		var cells: Array = e[2]
		var base := _base(cells)
		if not bool(e[3]) and t >= Config.DROP_FALL:
			e[3] = true
			_land_fx(base, 0.0)
		var done := false
		if t < duration():
			var p := pose(t)
			root.position = base + Vector3(0, float(p[0]), 0)
			root.scale = p[1]
		else:
			root.position = base
			root.scale = Vector3.ONE * REST_GROW
			# (at rest until the real mesh is in: no gap, no flicker)
			var waiting := false
			for c: Vector3i in cells:
				if view.m.world.chunk_waiting(c):
					waiting = true
					break
			done = not waiting or t >= duration() + LINGER_MAX
		if done:
			root.visible = false
			_pool.append(root)
			_live.remove_at(i)
		else:
			i += 1
