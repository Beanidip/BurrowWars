class_name TapeView
extends Node3D
## Reinforcing Tape, drawn: a band of cream masking tape round the base of
## every taped gizmo, with two strips crossed over each side. One MultiMesh of
## paper boxes for the whole map (one draw call, no shadows, no lights),
## rebuilt only when the set of taped gizmos changes. Putting tape on plays a
## three-beat moment: a tear, the strips slapping down (they start a little
## big and settle), and a puff of dust. Presentation only (Match.reinforced).
## The Abandoned Gizmos modifier's leftovers wear the same band in old,
## weathered kraft (Match.abandoned): nobody's, no team colour.
## It also draws Grape Jam (world.jam): a chunky purple slab over the top of
## every jammed gizmo with drips down its sides, in the same MultiMesh, and
## the purple pawprints of rats with sticky paws (Rat.jam_t).

const HOOKS := {"tape_apply": ["belt_snap", 0.55, -4.0]}   # the tear (docs/SOUND_LIST.md)
const CREAM := Color(0.95, 0.9, 0.74)
const WEATHERED := Color(0.6, 0.48, 0.32)   # (old kraft tape, sun-faded)
const JELLY := Color(0.55, 0.2, 0.75)
const JELLY_DARK := Color(0.4, 0.13, 0.6)
const PER_JAM := 6             # boxes per jammed gizmo
const SPLAT := 0.3             # s the jelly takes to settle
const PAW_EVERY := 0.35        # s between a sticky-pawed rat's pawprints
const PER := 8                 # boxes per taped gizmo
const MAX := 512 * PER
const SLAP := 0.18             # s the strips take to settle
const BAND_Y := 0.03
const BAND_H := 0.13

var m: Match
var view: MatchView
var _mm: MultiMeshInstance3D
var _ver := -1
var _slaps: Dictionary = {}    # cell -> seconds since its tape went on
var _jam_ver := -1
var _splat_t := 99.0           # seconds since the last Grape Jam splash (the jelly lands big and settles)
var _paw_t := 0.0


func _ready() -> void:
	_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	_mm.multimesh = mm
	_mm.material_override = RubeView.paper()
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.custom_aabb = AABB(Vector3.ZERO, Vector3(VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ))
	add_child(_mm)


func on_fx(kind: String, pos: Vector3, _data: Variant) -> void:
	var hook: Array = HOOKS[kind]
	if view != null:
		view._sound(String(hook[0]), pos, float(hook[1]), float(hook[2]))
		if Graphics.fx() > 0.3:
			view._sprite("dust", pos + Vector3(0.5, 0.25, 0.5), 0.35)
	_slaps[Vector3i(pos.floor())] = 0.0
	_ver = -1


func on_jam(_pos: Vector3) -> void:
	_splat_t = 0.0


func _pawprints(delta: float) -> void:
	_paw_t -= delta
	if _paw_t > 0.0:
		return
	_paw_t = PAW_EVERY
	if view == null or Graphics.fx() <= 0.3:
		return
	for r in m.rats:
		if r.jam_t > 0.0 and r.on_floor and Vector2(r.vel.x, r.vel.z).length() > 0.5:
			view._sprite("poof", r.position + Vector3(0, 0.06, 0), 0.22, null, -1.0, JELLY)


func _process(delta: float) -> void:
	if m == null:
		return
	_pawprints(delta)
	_splat_t += delta
	var moving := not _slaps.is_empty() or _splat_t < SPLAT + delta
	for c: Vector3i in _slaps.keys():
		_slaps[c] = float(_slaps[c]) + delta
		if float(_slaps[c]) > SLAP:
			_slaps.erase(c)
	if _ver == m.reinforced_ver and _jam_ver == m.jam_ver and not moving:
		return
	_ver = m.reinforced_ver
	_jam_ver = m.jam_ver
	var n := 0
	var plop := 1.0 + 0.35 * (1.0 - ease(clampf(_splat_t / SPLAT, 0.0, 1.0), 0.4))   # (lands a little big, settles)
	for c: Vector3i in m.world.jam:
		if n + PER_JAM > MAX:
			break
		n = _jelly(c, plop, n)
	for c: Vector3i in m.reinforced:
		if n + PER > MAX:
			break
		var grow := 1.0
		if _slaps.has(c):
			grow = 1.0 + 0.3 * (1.0 - ease(float(_slaps[c]) / SLAP, 0.4))   # (slaps down a little big, settles)
		n = _strips(c, grow, n, CREAM)
	for c: Vector3i in m.abandoned:
		if n + PER > MAX:
			break
		if not m.reinforced.has(c):
			n = _strips(c, 1.0, n, WEATHERED)
	_mm.multimesh.visible_instance_count = n


func _strips(c: Vector3i, grow: float, n: int, col: Color) -> int:
	## The band round the base (four strips just outside the block) and a
	## cross of two strips over the middle of the band on two opposite sides.
	## A thin conveyor gets a low band round its rails and a tab of tape
	## folded over each corner instead (a full band would dwarf it).
	if Blocks.is_conveyor(m.world.get_cell(c)):
		return _belt_strips(c, grow, n, col)
	var mid := Vector3(c) + Vector3(0.5, BAND_Y + BAND_H * 0.5, 0.5)
	var half := 0.51 * grow
	var h := BAND_H * grow
	var mm := _mm.multimesh
	for s: float in [-1.0, 1.0]:
		_put(mm, n, Transform3D(Basis.IDENTITY.scaled(Vector3(1.04 * grow, h, 0.02)), mid + Vector3(0, 0, s * half)), col)
		_put(mm, n + 1, Transform3D(Basis.IDENTITY.scaled(Vector3(0.02, h, 1.04 * grow)), mid + Vector3(s * half, 0, 0)), col)
		n += 2
	for s: float in [-1.0, 1.0]:
		for tilt: float in [-0.6, 0.6]:
			var b := Basis(Vector3(0, 0, 1), tilt).scaled(Vector3(0.42 * grow, 0.07, 0.025))
			_put(mm, n, Transform3D(b, mid + Vector3(0, 0.04, s * (half + 0.01))), col)
			n += 1
	return n


func _jelly(c: Vector3i, grow: float, n: int) -> int:
	## Grape Jam over a jammed gizmo: a slab sagging over its top, a lump on
	## it and a drip down each side (lower on a thin belt).
	var id := m.world.get_cell(c)
	var top := (Blocks.BELT_H if Blocks.is_strip(id) else 1.0) + 0.012
	var mm := _mm.multimesh
	var mid := Vector3(c) + Vector3(0.5, top, 0.5)
	_put(mm, n, Transform3D(Basis.IDENTITY.scaled(Vector3(0.9 * grow, 0.05, 0.84 * grow)), mid + Vector3(0, 0.025, 0)), JELLY)
	_put(mm, n + 1, Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3(0.46 * grow, 0.07, 0.4 * grow)), mid + Vector3(0.08, 0.07, -0.05)), JELLY_DARK)
	n += 2
	var drop := minf(top, 0.42)
	for k in 4:
		var side: Vector3i = Blocks.SIDES[k]
		var drip := drop * (0.55 + 0.15 * float((c.x * 3 + c.z * 5 + k * 7) % 4))   # (each drip its own length)
		var size := Vector3(0.16 if side.x == 0 else 0.03, drip, 0.03 if side.x == 0 else 0.16)
		var off := Vector3(side.x * 0.515, -drip * 0.5, side.z * 0.515) + Vector3(side.z, 0, side.x) * (0.18 - 0.12 * float(k % 3))
		_put(mm, n, Transform3D(Basis.IDENTITY.scaled(size), mid + off), JELLY)
		n += 1
	return n


func _belt_strips(c: Vector3i, grow: float, n: int, col: Color) -> int:
	var h := (Blocks.BELT_H + 0.03) * grow
	var mid := Vector3(c) + Vector3(0.5, h * 0.5, 0.5)
	var half := 0.51 * grow
	var mm := _mm.multimesh
	for s: float in [-1.0, 1.0]:
		_put(mm, n, Transform3D(Basis.IDENTITY.scaled(Vector3(1.04 * grow, h, 0.02)), mid + Vector3(0, 0, s * half)), col)
		_put(mm, n + 1, Transform3D(Basis.IDENTITY.scaled(Vector3(0.02, h, 1.04 * grow)), mid + Vector3(s * half, 0, 0)), col)
		n += 2
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, PI * 0.25 * sx * sz).scaled(Vector3(0.28 * grow, 0.012, 0.07))
			_put(mm, n, Transform3D(b, Vector3(c) + Vector3(0.5 + sx * 0.4, Blocks.BELT_H + 0.008, 0.5 + sz * 0.4)), col)
			n += 1
	return n


static func _put(mm: MultiMesh, i: int, t: Transform3D, col: Color) -> void:
	mm.set_instance_transform(i, t)
	mm.set_instance_color(i, col)
