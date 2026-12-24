class_name ZiplineView
extends Node3D
## Draws the Clothespin Zip-Lines (ZiplineSystem): the two pushpin anchors
## (a wind-up spool on the first), the twine, little paper pennants that
## point from start to end, a wooden clothespin over every rider, and the
## dotted placement preview for the far end. Reads m.zip every frame;
## presentation only.
##
## Everything is one mesh rebuilt each frame (two with the preview), so a
## map full of lines is still a couple of draw calls. No particles, nothing
## that blinks; all of it is depth-tested.

const TWINE := Color(0.86, 0.78, 0.60)
const TWINE_D := Color(0.62, 0.53, 0.38)
const PIN_RED := Color(0.84, 0.26, 0.22)
const STEEL := Color(0.70, 0.72, 0.76)
const WOOD := Color(0.80, 0.62, 0.38)
const WOOD_D := Color(0.60, 0.44, 0.26)
const KRAFT := Color(0.72, 0.56, 0.38)
const BRASS := Color(0.86, 0.66, 0.26)
const BAD := Color(0.90, 0.22, 0.18, 0.9)
const GOOD := Color(0.98, 0.92, 0.70, 0.9)
const SEGMENTS := 10
const DRAW_FAR := 48.0   # blocks: a clothesline further than this from the camera is not drawn

var m: Match
var ctl: PlayerController

var _mesh: ImmediateMesh        # what moves: the spools' keys, clothespins, a line still shaking
var _still: ImmediateMesh       # every other line in sight, built again only when that set changes
var _still_key := ""
var _out: ImmediateMesh         # the one being drawn into
var _preview: ImmediateMesh
var _preview_node: MeshInstance3D
var _twang: Dictionary = {}     # line id -> seconds of vibration left
var _dip: Dictionary = {}       # line id -> [how far along (0..1), seconds left]: a pin just bit
var _t := 0.0
var hooks: Array[String] = []   # (tests) the audio hooks fired, newest last


func _ready() -> void:
	_mesh = ImmediateMesh.new()
	_still = ImmediateMesh.new()
	for im: ImmediateMesh in [_mesh, _still]:
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = PaperKit.vertex_mat(PaperKit.AUTO, 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_preview = ImmediateMesh.new()
	_preview_node = MeshInstance3D.new()
	_preview_node.mesh = _preview
	_preview_node.material_override = preview_mat()
	_preview_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview_node)
	if m != null:
		m.fx.connect(_on_fx)


static func preview_mat() -> StandardMaterial3D:
	## The dotted placing preview: flat colour, see-through, depth-tested.
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.vertex_color_use_as_albedo = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	return pm


static func warm_model() -> Node3D:
	## One quad in each of the two materials, for the loading screen's shader warm-up.
	var root := Node3D.new()
	for mat: Material in [PaperKit.vertex_mat(PaperKit.AUTO, 2.0), preview_mat()]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.2, 0.2)
		q.mesh = qm
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(q)
	return root


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	## The audio hooks: placeholder sounds until the final ones are in
	## (docs/SOUND_LIST.md names each: zip_pin, zip_twang, zip_clack, zip_ping, zip_snap).
	if not kind.begins_with("zip_"):
		return
	hooks.append(kind)
	if hooks.size() > 32:
		hooks.pop_front()
	var id := int(data) if data is int else -1
	match kind:
		"zip_pin":
			_play("tick", pos, 0.8, 2.0)            # thumbtack thunk
		"zip_twang":
			_twang[id] = 0.6
			_play("boing", pos, 1.9, -4.0)         # the twine pulled taut
		"zip_catch":
			var line: ZiplineSystem.Line = m.zip.lines.get(id)
			if line != null:
				_dip[id] = [clampf(line.a().distance_to(pos) / maxf(line.length(), 0.01), 0.0, 1.0), 0.35]
			_play("tick", pos, 1.25, 3.0)           # wooden CLACK
		"zip_release":
			_play("tick", pos, 1.9, 0.0)            # the pin pops open: PING
		"zip_knock":
			_play("bonk", pos, 1.6, -4.0)
		"zip_snap":
			_twang.erase(id)
			_play("boing", pos, 0.6, -2.0)


func _play(sound: String, pos: Vector3, pitch: float, gain: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ear := ctl.cam.global_position if ctl != null and ctl.cam != null else pos
	var d := ear.distance_to(pos)
	if d < 40.0:
		Sfx.play(sound, gain - d * 0.7, pitch)


func hum_pitch() -> float:
	## The transit hum hook (zip_hum): 0 when nothing is sliding, else a pitch
	## that rises with the fastest pin (1.0 at spool speed).
	var fastest := 0.0
	for line: ZiplineSystem.Line in m.zip.lines.values():
		for rd in line.riders:
			fastest = maxf(fastest, rd.v)
	return fastest / Config.ZIP_SPOOL_SPEED


func _process(dt: float) -> void:
	if m == null or m.zip == null:
		return
	_t += dt
	_mesh.clear_surfaces()
	_preview.clear_surfaces()
	for id: int in _twang.keys():
		_twang[id] = float(_twang[id]) - dt
		if float(_twang[id]) <= 0.0:
			_twang.erase(id)
	for id: int in _dip.keys():
		_dip[id][1] = float(_dip[id][1]) - dt
		if float(_dip[id][1]) <= 0.0:
			_dip.erase(id)
	var eye: Variant = ctl.cam.global_position if ctl != null and ctl.cam != null and ctl.cam.is_inside_tree() else null
	var seen: Array = m.zip.lines.values().filter(func(l: ZiplineSystem.Line) -> bool: return eye == null or in_view(l.a(), l.b(), eye as Vector3))
	_draw_still(seen.filter(func(l: ZiplineSystem.Line) -> bool: return not _shaking(l)))
	if m.zip.lines.is_empty() and m.zip.pending.is_empty():
		return
	if m.zip.pending.is_empty() and seen.is_empty():
		_draw_preview()
		return   # (all of them too far to see: an empty surface is an engine error, every frame)
	var picks := {}
	_out = _mesh
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: ZiplineSystem.Line in seen:
		if picks.is_empty() and not m.pickups.is_empty():
			for p in m.pickups:
				picks[p.uid] = p
		if _shaking(line):
			_line(line)
		_key(line.a_cell, line.a_n)
		for rd in line.riders:
			var hang := line.point(rd.s)
			if rd.pick >= 0 and picks.has(rd.pick):
				_clothespin(hang, (picks[rd.pick] as Match.Pickup).pos, line.dir())
			elif rd.rat >= 0:
				var r := m.rat_by_id(rd.rat)
				if r != null:
					_clothespin(hang, r.draw_pos() + Vector3(0, Rat.HEIGHT, 0), line.dir())
	for id: int in m.zip.pending:
		_anchor(m.zip.pending[id]["cell"], m.zip.pending[id]["n"], true)
		_key(m.zip.pending[id]["cell"], m.zip.pending[id]["n"])
	_mesh.surface_end()
	_draw_preview()


func _shaking(line: ZiplineSystem.Line) -> bool:
	return _twang.has(line.id) or _dip.has(line.id)


func _line(line: ZiplineSystem.Line) -> void:
	_anchor(line.a_cell, line.a_n, true)
	_anchor(line.b_cell, line.b_n, false)
	_twine(line)
	_pennants(line)


func _draw_still(lines: Array) -> void:
	var key := ""
	for line: ZiplineSystem.Line in lines:
		key += "%d:%s:%s:%d " % [line.id, line.a_cell, line.b_cell, line.team]
	if key == _still_key:
		return
	_still_key = key
	_still.clear_surfaces()
	if lines.is_empty():
		return
	_out = _still
	_still.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: ZiplineSystem.Line in lines:
		_line(line)
	_still.surface_end()


static func in_view(a: Vector3, b: Vector3, eye: Vector3) -> bool:
	## Is any part of the line a..b within DRAW_FAR of the camera?
	var ab := b - a
	var t := clampf((eye - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return eye.distance_squared_to(a + ab * t) <= DRAW_FAR * DRAW_FAR


# ---------------------------------------------------------------- parts

func sag(line: ZiplineSystem.Line, f: float) -> Vector3:
	## The twine at `f` (0..1) along the line as it is drawn: the rule's
	## straight line plus a touch of vibration (just pulled taut) and the
	## dip-and-rebound where a pin has just bitten. (Riders follow the
	## straight line; this is only for the eye.)
	var at := line.a().lerp(line.b(), f)
	var mid := sin(f * PI)
	var tw := float(_twang.get(line.id, 0.0))
	if tw > 0.0:
		at += line.side() * sin(_t * 38.0 + f * 9.0) * 0.035 * mid * (tw / 0.6)
	var dip: Variant = _dip.get(line.id)
	if dip != null:
		var left := float(dip[1]) / 0.35
		var near := maxf(0.0, 1.0 - absf(f - float(dip[0])) * 6.0)
		at.y -= 0.10 * near * mid * sin(left * PI) * left
	return at


func _twine(line: ZiplineSystem.Line) -> void:
	var prev := sag(line, 0.0)
	for i in range(1, SEGMENTS + 1):
		var at := sag(line, float(i) / SEGMENTS)
		_strand(prev, at, 0.022, TWINE if i % 2 == 0 else TWINE_D)
		prev = at


func _pennants(line: ZiplineSystem.Line) -> void:
	## Paper pennants in the builder's colours, each cut to point at the End Anchor.
	var total := line.length()
	var n := maxi(1, int(total / 2.5))
	var col: Color = Blocks.COLOR[Blocks.TEAM_BLUE if line.team == 0 else Blocks.TEAM_RED]
	var d := line.dir()
	for i in n:
		var f := (float(i) + 0.5) / float(n)
		var top := sag(line, f)
		var back := top - d * 0.16
		var tip := top + d * 0.16 - Vector3(0, 0.13, 0)
		var low := back - Vector3(0, 0.24, 0)
		_tri(back, tip, low, col if i % 2 == 0 else col.lightened(0.35))


func _anchor(cell: Vector3i, n: Vector3i, spool: bool) -> void:
	## A chunky pushpin stuck in the block behind it; the first has the wind-up spool.
	var c := ZiplineSystem.tie(cell)
	var out := Vector3(n)
	var base := c - out * 0.5
	_strand(base, c + out * 0.02, 0.035, STEEL)                 # the pin's shank
	_cube(c + out * 0.08, _basis(out), Vector3(0.13, 0.13, 0.10), PIN_RED)   # its head
	_cube(base + out * 0.04, _basis(out), Vector3(0.22, 0.22, 0.04), KRAFT)  # a folded card washer
	if spool:
		_cube(c - out * 0.14, _basis(out), Vector3(0.17, 0.17, 0.08), WOOD)


func _key(cell: Vector3i, n: Vector3i) -> void:
	## The spool's key, turning slowly.
	var out := Vector3(n)
	_cube(ZiplineSystem.tie(cell) - out * 0.14, _basis(out).rotated(out, _t * 1.3), Vector3(0.05, 0.24, 0.03), BRASS)


func _clothespin(at: Vector3, load: Vector3, along: Vector3) -> void:
	## Two wooden jaws astride the twine and a short thread down to what it holds.
	var b := _basis(along)
	_cube(at + b.x * 0.035 - Vector3(0, 0.07, 0), b, Vector3(0.03, 0.2, 0.05), WOOD)
	_cube(at - b.x * 0.035 - Vector3(0, 0.07, 0), b, Vector3(0.03, 0.2, 0.05), WOOD_D)
	_cube(at - Vector3(0, 0.02, 0), b, Vector3(0.11, 0.03, 0.06), STEEL)
	var hold := at - Vector3(0, 0.17, 0)
	if load.distance_to(hold) > 0.08 and load.distance_to(hold) < 2.0:
		_strand(hold, load, 0.012, TWINE_D)


func _draw_preview() -> void:
	## The far end, before the second click: a dotted line from the first pin
	## to the face under the crosshair, twine-coloured when it will hold and
	## red when it won't (too far, too steep, something in the way).
	_preview_node.visible = false
	if ctl == null or ctl.rat == null or ctl.aim.is_empty() or ctl.ui_open or ctl.current() != "zipline":
		return
	var start: Variant = m.zip.pending.get(ctl.rat.id)
	if start == null:
		return
	var to := Vector3i(ctl.aim["cell"]) + Vector3i(ctl.aim["normal"])
	if Vector3i(ctl.aim["cell"]) == Vector3i(start["cell"]):
		return
	var ok := ctl.zip_why() == ""
	var a := ZiplineSystem.tie(start["cell"])
	var b := ZiplineSystem.tie(to)
	var span := a.distance_to(b)
	if span < 0.5:
		return
	var d := (b - a) / span
	var col := GOOD if ok else BAD
	_preview.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 0.0
	var k := 0
	while s < span:
		var e := minf(s + 0.3, span)
		_ribbon(_preview, a + d * s, a + d * e, 0.07, col)
		_ribbon(_preview, a + d * s, a + d * e, 0.07, col, true)
		if ok and k % 4 == 1:
			# a little arrowhead: which way things will travel
			var mid := a + d * (s + 0.15)
			var side := d.cross(Vector3.UP)
			side = side.normalized() * 0.1 if side.length() > 0.05 else Vector3(0.1, 0, 0)
			_preview.surface_set_color(col)
			_preview.surface_add_vertex(mid + d * 0.2)
			_preview.surface_add_vertex(mid + side)
			_preview.surface_add_vertex(mid - side)
		s += 0.6
		k += 1
	_ribbon(_preview, b - Vector3(0.12, 0, 0), b + Vector3(0.12, 0, 0), 0.12, col)   # where the far pin will go
	_preview.surface_end()
	_preview_node.visible = true


# ---------------------------------------------------------------- geometry

static func _basis(forward: Vector3) -> Basis:
	## A basis whose z runs along `forward`.
	var z := forward.normalized()
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	return Basis(x, z.cross(x), z)


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	for flip in 2:   # (paper: seen from both sides)
		_out.surface_set_normal(n if flip == 0 else -n)
		_out.surface_set_color(col)
		_out.surface_add_vertex(a)
		_out.surface_add_vertex(b if flip == 0 else c)
		_out.surface_add_vertex(c if flip == 0 else b)


func _strand(a: Vector3, b: Vector3, width: float, col: Color) -> void:
	## A length of string: two crossed ribbons, so it has some body from any side.
	_ribbon(_out, a, b, width, col)
	_ribbon(_out, a, b, width, col.darkened(0.12), true)


static func _ribbon(im: ImmediateMesh, a: Vector3, b: Vector3, width: float, col: Color, turned := false) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var side := d.cross(up).normalized()
	if turned:
		side = d.cross(side).normalized()
	side *= width * 0.5
	var n := side.cross(d).normalized()
	var v := [a - side, a + side, b + side, a - side, b + side, b - side]
	for flip in 2:
		for i in 6:
			im.surface_set_normal(n if flip == 0 else -n)
			im.surface_set_color(col)
			im.surface_add_vertex(v[i] if flip == 0 else v[5 - i])


func _cube(c: Vector3, b: Basis, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var o := n * h
		var du := u * h
		var dw := w * h
		var q := [o - du - dw, o + du - dw, o + du + dw, o - du - dw, o + du + dw, o - du + dw]
		var shade := 0.82 + 0.18 * maxf(0.0, (b * n).dot(Vector3(0.3, 0.9, 0.2).normalized()))
		for flip in 2:   # (both windings: the shared material may cull either)
			for i in 6:
				_out.surface_set_normal((b * n) if flip == 0 else -(b * n))
				_out.surface_set_color(Color(col.r * shade, col.g * shade, col.b * shade))
				_out.surface_add_vertex(c + b * (q[i] if flip == 0 else q[5 - i]))
