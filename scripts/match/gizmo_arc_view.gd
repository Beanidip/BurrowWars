class_name GizmoArcView
extends Node3D
## Gizmo paths in rainbow chalk (GizmoArcs works them out; this draws them).
##
## - While you place a gizmo that moves things, its path is drawn bright and
##   thick from the aimed spot (`preview`, set every frame by
##   PlayerController._update_tool_visuals). (A cannon you're aiming already
##   shows its flight as dots: ContraptionView.)
## - With the paths on (R, or hold Back on a controller; Settings > Show gizmo
##   paths: Config "gizmo_paths"), every placed gizmo within RANGE blocks gets
##   a softer, thinner path: at most MAX_PATHS, nearest first. Your team's
##   printers (teleporters) get a dashed link from entrance to exit.
##
## Each game draws its own from the world it has, so nothing goes over the
## network. A path is worked out once and kept until a block changes near it
## (at most PER_FRAME new ones a frame); cannons are looked at again every
## CANNON_EVERY s, as their aim moves. Two meshes in all, depth-tested: a path
## behind a wall stays hidden behind it.

const RANGE := 32.0
const MAX_PATHS := 64
const PER_FRAME := 1         # (about 1-2 ms each: the 64 nearest fill in within a second)
const PICK_EVERY := 0.5       # s between choosing which gizmos are near enough
const CANNON_EVERY := 0.5
const RESCAN_EVERY := 10.0    # s between full re-reads of the world (a safety net: block_changed keeps it current)
const WIDE := 0.22            # ribbon width while placing
const THIN := 0.13            # ribbon width for placed gizmos
const STRONG := 0.95
const SOFT := 0.65
const CHEESE_COL := Color(1.0, 0.8, 0.22)
const MOVER_IDS := [Blocks.SPRING, Blocks.WALL_SPRING]

static var preview: Dictionary = {}   # {"cell": Vector3i, "block": int}; {} for none

var m: Match
var view: MatchView
var cells: Dictionary = {}     # every mover block in the world: Vector3i -> true
var paths: Dictionary = {}     # Vector3i -> GizmoArcs.path_for result + "box": AABB
var shown: Array = []          # the cells drawn now (nearest first)

var _placed: MeshInstance3D
var _live: MeshInstance3D
var _mat: ShaderMaterial
var _dirty: Dictionary = {}    # cell -> true: work its path out again
var _mesh_dirty := false
var _pick_t := 0.0
var _cannon_t := 0.0
var _scan_t := 0.0
var _live_key := ""
var _was_on := false
var _edits := 0                # blocks changed so far (any change re-works the preview)
var _cannons: Array = []       # [path dict, ...] for the cannons in range
var _cannon_cache: Dictionary = {}   # machine uid -> [its aim and the world's edit count, its path]
var _teles: Array = []


static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/rainbow_chalk.gdshader") as Shader
	mat.set_shader_parameter("drift", 0.1 if Graphics.trails() else 0.0)   # (still on Potato)
	return mat


func _ready() -> void:
	_mat = material()
	_placed = MeshInstance3D.new()
	_placed.name = "Placed paths"
	_live = MeshInstance3D.new()
	_live.name = "Preview path"
	for mi: MeshInstance3D in [_placed, _live]:
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
	m.world.block_changed.connect(_on_block_changed)


func _exit_tree() -> void:
	preview = {}


static func on() -> bool:
	return bool(Config.get_value("gizmo_paths"))


func _team() -> int:
	return view.ctl.rat.team if view != null and view.ctl != null and view.ctl.rat != null else 0


func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam != null else Vector3(VoxelWorld.SX * 0.5, 30, VoxelWorld.SZ * 0.5)


func _process(dt: float) -> void:
	_draw_preview()
	var is_on := on()
	if is_on != _was_on:
		_was_on = is_on
		if is_on:
			rescan()
		_placed.visible = is_on
		if not is_on:
			paths.clear()
			shown.clear()
			_cannons.clear()
			_cannon_cache.clear()
			_teles.clear()
			_placed.mesh = null
	if not is_on:
		return
	_scan_t += dt
	if _scan_t >= RESCAN_EVERY:
		rescan()
	_pick_t -= dt
	if _pick_t <= 0.0:
		_pick_t = PICK_EVERY
		_pick()
	_cannon_t -= dt
	if _cannon_t <= 0.0:
		_cannon_t = CANNON_EVERY
		_refresh_cannons_and_printers()
	var done := 0
	for c: Vector3i in shown:
		if done >= PER_FRAME:
			break
		if paths.has(c) and not _dirty.has(c):
			continue
		_work_out(c)
		done += 1
	if _mesh_dirty:
		_mesh_dirty = false
		_placed.mesh = _build_placed()


# ---------------------------------------------------------------- the index

func rescan() -> void:
	## Every mover block in the world (the paths turned on; a world that arrived whole).
	_scan_t = 0.0
	cells.clear()
	var data := m.world.data
	var ids: Array = MOVER_IDS.duplicate()
	for id in range(Blocks.ASPRING_XP, Blocks.ASPRING_ZN + 1):
		ids.append(id)
	for id in range(Blocks.CONV_XP, Blocks.CONV_ZN + 1):
		ids.append(id)
	for id in range(Blocks.FAN_XP, Blocks.HAND_ZN + 1):
		ids.append(id)
	for id in range(Blocks.CLIP_XP, Blocks.CLIP_ZN + 1):
		ids.append(id)
	for id: int in ids:
		var i := data.find(id)
		while i >= 0:
			var x := i % VoxelWorld.SX
			var rest := i / VoxelWorld.SX
			var c := Vector3i(x, rest / VoxelWorld.SZ, rest % VoxelWorld.SZ)
			if not Blocks.is_conveyor(id) or _belt_head(c):
				cells[c] = true
			i = data.find(id, i + 1)
	for c: Vector3i in paths.keys():
		if not cells.has(c):
			paths.erase(c)
	_pick()


func _belt_head(c: Vector3i) -> bool:
	## A belt line is drawn once, from its first cell (no belt feeds into it).
	for side: Vector3i in Blocks.SIDES:
		var id := m.world.get_cell(c - side)
		if Blocks.is_conveyor(id) and Vector3i(Blocks.conveyor_dir(id)) == side:
			return false
	return true


func _on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	_edits += 1   # (the preview is worked out again: a block it passes may have changed)
	if not on():
		return
	var was := GizmoArcs.is_mover(old_id)
	var now := GizmoArcs.is_mover(new_id)
	if was and not now:
		cells.erase(cell)
		paths.erase(cell)
		_mesh_dirty = true
	if now:
		if not Blocks.is_conveyor(new_id) or _belt_head(cell):
			cells[cell] = true
			_dirty[cell] = true
	if Blocks.is_conveyor(old_id) or Blocks.is_conveyor(new_id):
		# a belt laid or lifted can make or end a line: its neighbours' heads change
		for side: Vector3i in Blocks.SIDES:
			var n := cell + side
			if Blocks.is_conveyor(m.world.get_cell(n)):
				if _belt_head(n):
					cells[n] = true
				else:
					cells.erase(n)
					paths.erase(n)
				_dirty[n] = true
		_mesh_dirty = true
	# any path that runs through or beside this block may run differently now
	var p := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	for c: Vector3i in paths:
		if (paths[c]["box"] as AABB).grow(1.5).has_point(p):
			_dirty[c] = true


func _pick() -> void:
	## The gizmos near enough to draw: nearest first, MAX_PATHS at most.
	var eye := _eye()
	var near: Array = []
	for c: Vector3i in cells:
		var d := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_squared_to(eye)
		if d <= RANGE * RANGE:
			near.append([d, c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var pick: Array = []
	for i in mini(near.size(), MAX_PATHS):
		pick.append(near[i][1])
	if pick != shown:
		shown = pick
		_mesh_dirty = true


func _work_out(c: Vector3i) -> void:
	_dirty.erase(c)
	var res := GizmoArcs.path_for(m, c, _team())
	if res.is_empty():
		paths.erase(c)
	else:
		var box := AABB(Vector3(c), Vector3.ONE)
		for line: PackedVector3Array in res["lines"]:
			for q: Vector3 in line:
				box = box.expand(q)
		res["box"] = box
		paths[c] = res
	_mesh_dirty = true


func _refresh_cannons_and_printers() -> void:
	## A cannon's flight is worked out again only when its aim (or a block
	## near its flight) has changed, and one cannon per look at most (a long
	## flight costs a few ms); the rest keep last time's until the next look.
	var eye := _eye()
	var keep: Dictionary = {}
	var worked := false
	for mc: SiegeSystem.Machine in m.siege.machines.values():
		if mc.kind != Blocks.CANNON or Vector3(mc.cell).distance_to(eye) > RANGE:
			continue
		var key := "%.2f:%.2f:%d" % [mc.yaw, mc.pitch, _edits]
		var had: Array = _cannon_cache.get(mc.uid, [])
		if not had.is_empty() and (had[0] == key or worked):
			keep[mc.uid] = had
			continue
		if had.is_empty() and worked:
			continue
		keep[mc.uid] = [key, GizmoArcs.cannon_path(m, mc, _team())]
		worked = true
	_cannon_cache = keep
	_cannons.clear()
	for uid: int in keep:
		_cannons.append(keep[uid][1])
	_teles = GizmoArcs.tele_paths(m, _team())
	_mesh_dirty = true


# ---------------------------------------------------------------- the preview

func _draw_preview() -> void:
	if preview.is_empty():
		if _live_key != "":
			_live_key = ""
			_live.mesh = null
		return
	# worked out again only when the aim moves to another cell or way (or the world changes there)
	var key := "%s:%d:%d" % [preview["cell"], int(preview["block"]), _edits]
	if key == _live_key:
		return
	var res := GizmoArcs.preview(m, Vector3i(preview["cell"]), int(preview["block"]), _team())
	_live_key = key
	var st := _begin()
	if not res.is_empty():
		_add_path(st, res, WIDE, STRONG)
	_live.mesh = _end(st)


# ---------------------------------------------------------------- the mesh

func _build_placed() -> ArrayMesh:
	var st := _begin()
	for c: Vector3i in shown:
		if paths.has(c):
			_add_path(st, paths[c], THIN, SOFT)
	for res: Dictionary in _cannons:
		_add_path(st, res, THIN, SOFT)
	for pair: Array in _teles:
		_dashed(st, pair[0], pair[1], THIN, SOFT)
	return _end(st)


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _end(st: SurfaceTool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arr := st.commit_to_arrays()
	var verts: Variant = arr[Mesh.ARRAY_VERTEX]
	if not verts is PackedVector3Array or (verts as PackedVector3Array).is_empty():
		return null   # (nothing to draw)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _add_path(st: SurfaceTool, res: Dictionary, width: float, alpha: float) -> void:
	var lines: Array = res["lines"]
	for li in lines.size():
		var line: PackedVector3Array = lines[li]
		if line.size() < 2:
			continue
		_ribbon(st, line, width, alpha, float(li) * 0.37 + 0.1)
		if bool(res.get("end", false)) and li == 0:
			_ring(st, line[line.size() - 1], 0.32, width, Color(1, 1, 1, alpha), false)
	if res.get("cheese") != null:
		_ring(st, res["cheese"] as Vector3 + Vector3(0, 0.05, 0), 0.16, 0.16, Color(CHEESE_COL, alpha), true)


func _ribbon(st: SurfaceTool, line: PackedVector3Array, width: float, alpha: float, seed: float) -> void:
	## Two crossed strips along the line (a flat one and an upright one), so it
	## reads from any side. UV.x runs 0 -> 1 along the whole path.
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	if total < 0.05:
		return
	var run := 0.0
	var col := Color(1, 1, 1, alpha)
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var seg := b - a
		var l := seg.length()
		if l < 0.001:
			continue
		var d := seg / l
		var side := d.cross(Vector3.UP)
		if side.length() < 0.2:
			side = Vector3.RIGHT
		side = side.normalized()
		var up := side.cross(d).normalized()
		var u0 := run / total
		run += l
		var u1 := run / total
		for w: Vector3 in [side * width * 0.5, up * width * 0.5]:
			_quad(st, a - w, b - w, b + w, a + w, Vector2(u0, 0), Vector2(u1, 1), col, Vector2(0, seed))


func _ring(st: SurfaceTool, at: Vector3, radius: float, width: float, col: Color, solid: bool) -> void:
	## A small flat chalk circle (a landing mark), or a filled dot (the cheese).
	var n := 12
	var inner := 0.0 if solid else maxf(0.0, radius - width)
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		_quad(st, at + o0 * inner, at + o0 * radius, at + o1 * radius, at + o1 * inner,
			Vector2(1.0, 0.0), Vector2(1.0, 1.0), col, Vector2(1.0 if solid else 0.0, 0.5))


func _dashed(st: SurfaceTool, a: Vector3, b: Vector3, width: float, alpha: float) -> void:
	## A printer's link: a lifted, dashed arc from its entrance to its exit.
	var lift := clampf(a.distance_to(b) * 0.25, 1.0, 6.0)
	var arc := GizmoArcs._curve(a, b, lift)
	var dense := PackedVector3Array()
	for i in range(1, arc.size()):
		for k in 4:
			dense.append(arc[i - 1].lerp(arc[i], float(k) / 4.0))
	dense.append(arc[arc.size() - 1])
	var total := 0.0
	for i in range(1, dense.size()):
		total += dense[i].distance_to(dense[i - 1])
	var run := 0.0
	for i in range(1, dense.size()):
		var l := dense[i].distance_to(dense[i - 1])
		run += l
		if fmod(run, 0.9) < 0.5:   # (dashes 0.5 long, gaps 0.4)
			var piece := PackedVector3Array([dense[i - 1], dense[i]])
			var u := run / maxf(total, 0.01)
			_ribbon_piece(st, piece, width, alpha, u)


func _ribbon_piece(st: SurfaceTool, piece: PackedVector3Array, width: float, alpha: float, u: float) -> void:
	var a := piece[0]
	var b := piece[1]
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.2 else Vector3.RIGHT
	var up := side.cross(d).normalized()
	for w: Vector3 in [side * width * 0.5, up * width * 0.5]:
		_quad(st, a - w, b - w, b + w, a + w, Vector2(u, 0), Vector2(u, 1), Color(1, 1, 1, alpha), Vector2(0, 0.7))


func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv_lo: Vector2, uv_hi: Vector2,
		col: Color, uv2: Vector2) -> void:
	## p0-p1 run along one edge (UV.y = uv_lo.y), p3-p2 along the other.
	var uvs := [Vector2(uv_lo.x, uv_lo.y), Vector2(uv_hi.x, uv_lo.y), Vector2(uv_hi.x, uv_hi.y), Vector2(uv_lo.x, uv_hi.y)]
	var ps := [p0, p1, p2, p3]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_uv(uvs[k])
		st.set_uv2(uv2)
		st.add_vertex(ps[k])
