class_name ChalkView
extends Node3D
## Draws the Mechanical Menagerie's chalk pathing (ChalkPaths): for every nest
## the route tonight's machines take to the vault, as dashed hand-drawn chalk
## lying just above the floor. Cream chalk in the open; warm gold where the
## route crosses a trap (the killbox works); red for a sealed route, with a red
## X on the block the machines chew first; a small down arrow where the route
## drops two to four blocks; in a tunnel, the dashes on the tunnel floor and a
## faint see-through dotted line at the surface above, with an arrow at the
## tunnel mouth, so a rat on the surface can tell where they run underground.
## One ArrayMesh (two surfaces: the chalk, depth-tested, and the ghost line,
## drawn through the ground), rebuilt only when ChalkPaths.version changes.
## When night falls (or the match ends) the chalk blows away like dust: the
## shaders' `fade` lifts and scatters the strokes over FADE_T seconds.

const HOVER := 0.05           # above the floor
const WIDTH := 0.13           # stroke width (jittered)
const DASH := 0.5
const GAP := 0.35
const FADE_T := 1.2           # seconds the chalk takes to blow away
const CREAM := Color(0.96, 0.94, 0.86, 0.95)
const GOLD := Color(0.98, 0.78, 0.3, 0.95)
const RED := Color(0.9, 0.22, 0.18, 0.95)
const GHOST := Color(0.96, 0.94, 0.86, 0.42)
const GHOST_RED := Color(0.9, 0.22, 0.18, 0.5)

var paths: ChalkPaths
var _mi: MeshInstance3D
var _chalk_mat: ShaderMaterial
var _ghost_mat: ShaderMaterial
var _version := -1
var _fade := 1.0              # 1: gone; 0: fully drawn
var _rng := RandomNumberGenerator.new()
var _chalk: SurfaceTool
var _ghost: SurfaceTool
var _quads := 0               # strokes in the current mesh (tests, perf)


func _init(p_paths: ChalkPaths) -> void:
	paths = p_paths


func _ready() -> void:
	_mi = MeshInstance3D.new()
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chalk_mat = ShaderMaterial.new()
	_chalk_mat.shader = load("res://assets/shaders/chalk.gdshader")
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = load("res://assets/shaders/chalk_ghost.gdshader")
	add_child(_mi)
	_mi.visible = false


func _process(dt: float) -> void:
	if paths == null:
		return
	var want_shown := paths.active and not paths.routes.is_empty()
	if want_shown and _version != paths.version:
		_rebuild()
	if want_shown:
		_fade = maxf(0.0, _fade - dt * 4.0)   # drawn in quickly
	else:
		_fade = minf(1.0, _fade + dt / FADE_T)
	var gone := _fade >= 1.0
	_mi.visible = not gone and _mi.mesh != null
	if _mi.visible:
		_chalk_mat.set_shader_parameter("fade", _fade)
		_ghost_mat.set_shader_parameter("fade", _fade)
	elif gone and not want_shown and _mi.mesh != null:
		_mi.mesh = null   # blown away: drop the geometry; a new day rebuilds it
		_version = -1


# ---------------------------------------------------------------- the mesh

func _rebuild() -> void:
	_version = paths.version
	_quads = 0
	_rng.seed = 7
	_chalk = SurfaceTool.new()
	_chalk.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ghost = SurfaceTool.new()
	_ghost.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: ChalkPaths.Route in paths.routes.values():
		_draw_route(r)
	var mesh := ArrayMesh.new()
	if _quads > 0:
		_chalk.commit(mesh)
		mesh.surface_set_material(0, _chalk_mat)
		var g := _ghost.commit()
		if g != null and g.get_surface_count() > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g.surface_get_arrays(0))
			mesh.surface_set_material(1, _ghost_mat)
	_mi.mesh = mesh if _quads > 0 else null
	_chalk = null
	_ghost = null


func _draw_route(r: ChalkPaths.Route) -> void:
	if r.cells.size() < 2:
		if r.sealed and r.breach.y >= 0:
			_breach_x(r.breach)
		return
	# the polyline: cell centres, corners rounded with a midpoint curve
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	var ghost_pts: Array[Vector3] = []
	var ghost_cols: Array[Color] = []
	var roofed := false
	for i in r.cells.size():
		var c := r.cells[i]
		var f := r.flag(i)
		var p := Vector3(c) + Vector3(0.5, HOVER, 0.5)
		var col := CREAM
		if f & ChalkPaths.F_SEALED:
			col = RED
		elif f & ChalkPaths.F_TRAP:
			col = GOLD
		if i > 0 and i < r.cells.size() - 1:
			var a := Vector3(r.cells[i - 1]) + Vector3(0.5, HOVER, 0.5)
			var b := Vector3(r.cells[i + 1]) + Vector3(0.5, HOVER, 0.5)
			var da := (p - a)
			var db := (b - p)
			da.y = 0.0
			db.y = 0.0
			if da.length() > 0.01 and db.length() > 0.01 and absf(da.normalized().dot(db.normalized())) < 0.9:
				# a corner: curve through it rather than turn on the spot
				var mid_a := (a + p) * 0.5
				var mid_b := (p + b) * 0.5
				mid_a.y = p.y
				mid_b.y = p.y
				pts.append(mid_a)
				cols.append(col)
				pts.append(mid_a.lerp(p, 0.5).lerp(p.lerp(mid_b, 0.5), 0.5))
				cols.append(col)
				pts.append(mid_b)
				cols.append(col)
				_ghost_point(ghost_pts, ghost_cols, c, f, col, roofed)
				roofed = (f & ChalkPaths.F_ROOF) != 0
				continue
		pts.append(p)
		cols.append(col)
		if f & ChalkPaths.F_DROP and i > 0:
			_drop_arrow(r.cells[i - 1], c, col)
		_ghost_point(ghost_pts, ghost_cols, c, f, col, roofed)
		if (f & ChalkPaths.F_MOUTH) and not roofed:
			_mouth_arrow(c, col)
		roofed = (f & ChalkPaths.F_ROOF) != 0
	_dashes(_chalk, pts, cols, DASH, GAP, WIDTH)
	if ghost_pts.size() >= 2:
		_dashes(_ghost, ghost_pts, ghost_cols, 0.22, 0.3, 0.1)
	if r.sealed and r.breach.y >= 0:
		_breach_x(r.breach)


func _ghost_point(pts: Array[Vector3], cols: Array[Color], c: Vector3i, f: int, col: Color, was_roofed: bool) -> void:
	## Under a roof the ghost line runs at the surface above the cell; the
	## first cell back in the open ends the run with a break in the line.
	if f & ChalkPaths.F_ROOF:
		var sy := paths.m.world.surface_y(c.x, c.z)
		pts.append(Vector3(c.x + 0.5, sy + 1.0 + HOVER, c.z + 0.5))
		cols.append(GHOST_RED if (f & ChalkPaths.F_SEALED) else GHOST)
	elif was_roofed and not pts.is_empty():
		pts.append(pts[-1])   # (a doubled point: the dash loop skips zero-length runs)
		cols.append(Color(col, 0.0))


func _dashes(st: SurfaceTool, pts: Array[Vector3], cols: Array[Color], dash: float, gap: float, width: float) -> void:
	## Hand-drawn dashes along the polyline: each a flat quad, slightly askew.
	var left := 0.0           # distance into the current dash/gap cycle
	var on := true
	var seg_start := 0.0
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		var len := seg.length()
		if len < 0.001:
			left = 0.0
			on = true
			continue
		var dir := seg / len
		var t := 0.0
		while t < len:
			var run := (dash if on else gap) - left
			var step := minf(run, len - t)
			if on:
				# (a dash into or out of a trap cell is gold too: the warning reads at a glance)
				var col := cols[i]
				if cols[i + 1] == GOLD and col == CREAM:
					col = GOLD
				_stroke(st, a + dir * t, a + dir * (t + step), dir, width, col)
			t += step
			left += step
			if left >= (dash if on else gap) - 0.0001:
				left = 0.0
				on = not on
		seg_start += len


func _stroke(st: SurfaceTool, a: Vector3, b: Vector3, dir: Vector3, width: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * width * _rng.randf_range(0.8, 1.2)
	var wob := side * _rng.randf_range(-0.25, 0.25)
	var r := Vector2(_rng.randf(), _rng.randf())
	_quad(st, a - side + wob, a + side + wob, b + side - wob, b - side - wob, col, r)


func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, r: Vector2) -> void:
	## p0..p3 anticlockwise: start-left, start-right, end-right, end-left.
	st.set_color(col)
	st.set_uv2(r)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(0, 1)); st.add_vertex(p1)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p2)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p2)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p3)
	_quads += 1


func _drop_arrow(from: Vector3i, to: Vector3i, col: Color) -> void:
	## A small chalk arrow pointing down, on the ledge the route drops from.
	var top := Vector3(from) + Vector3(0.5, HOVER, 0.5)
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var edge := top + dir * 0.5
	var side := dir.cross(Vector3.UP).normalized()
	var depth := float(from.y - to.y)
	# the shaft runs down the face of the ledge, the head at the bottom
	var foot := edge + Vector3(0, -depth + 0.1, 0) + dir * HOVER
	var shaft_top := edge + Vector3(0, -0.1, 0) + dir * HOVER
	_quad(_chalk, shaft_top - side * 0.06, shaft_top + side * 0.06, foot + side * 0.06, foot - side * 0.06, col, Vector2(_rng.randf(), _rng.randf()))
	var head := foot + Vector3(0, 0.45, 0)
	_quad(_chalk, head - side * 0.3, head - side * 0.18, foot + side * 0.03, foot - side * 0.06, col, Vector2(_rng.randf(), _rng.randf()))
	_quad(_chalk, head + side * 0.18, head + side * 0.3, foot + side * 0.06, foot - side * 0.03, col, Vector2(_rng.randf(), _rng.randf()))


func _mouth_arrow(c: Vector3i, col: Color) -> void:
	## At a tunnel mouth: a see-through arrow at the surface pointing down into
	## the ground where the route goes under.
	var sy := paths.m.world.surface_y(c.x, c.z)
	var top := Vector3(c.x + 0.5, sy + 1.0 + HOVER, c.z + 0.5)
	var gc := Color(col, 0.75)
	var tip := top
	var tail := top + Vector3(0, 0.0, 0.9)
	_quad(_ghost, tail + Vector3(-0.07, 0, 0), tail + Vector3(0.07, 0, 0), tip + Vector3(0.07, 0, 0.3), tip + Vector3(-0.07, 0, 0.3), gc, Vector2(_rng.randf(), _rng.randf()))
	_quad(_ghost, tip + Vector3(-0.38, 0, 0.45), tip + Vector3(-0.26, 0, 0.5), tip + Vector3(0.05, 0, 0), tip + Vector3(-0.05, 0, 0), gc, Vector2(_rng.randf(), _rng.randf()))
	_quad(_ghost, tip + Vector3(0.26, 0, 0.5), tip + Vector3(0.38, 0, 0.45), tip + Vector3(0.05, 0, 0), tip + Vector3(-0.05, 0, 0), gc, Vector2(_rng.randf(), _rng.randf()))
	# and a ring on the ground round the mouth
	var n := 10
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 0.6) / n
		var p0 := top + Vector3(cos(a0), 0, sin(a0)) * 0.6
		var p1 := top + Vector3(cos(a1), 0, sin(a1)) * 0.6
		var d := (p1 - p0).normalized()
		var s := d.cross(Vector3.UP).normalized() * 0.05
		_quad(_ghost, p0 - s, p0 + s, p1 + s, p1 - s, gc, Vector2(_rng.randf(), _rng.randf()))


func _breach_x(c: Vector3i) -> void:
	## A red chalk X on the block the machines chew first: on its top and on
	## each side face, so it reads from wherever the colony looks at its wall,
	## and a see-through copy for when it is out of sight.
	var centre := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	var col := RED
	var faces := [
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK],
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
		[Vector3.LEFT, Vector3.UP, Vector3.BACK],
		[Vector3.BACK, Vector3.UP, Vector3.RIGHT],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o := centre + n * (0.5 + HOVER)
		for st: SurfaceTool in [_chalk, _ghost]:
			var cc := col if st == _chalk else GHOST_RED
			for sgn: float in [1.0, -1.0]:
				var a := o + (u * sgn + v) * 0.42
				var b := o - (u * sgn + v) * 0.42
				var d := (b - a).normalized()
				var s := d.cross(n).normalized() * 0.08
				_quad(st, a - s, a + s, b + s, b - s, cc, Vector2(_rng.randf(), _rng.randf()))
