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

const HOOKS := {"tape_apply": ["belt_snap", 0.55, -4.0]}   # the tear (docs/SOUND_LIST.md)
const CREAM := Color(0.95, 0.9, 0.74)
const WEATHERED := Color(0.6, 0.48, 0.32)   # (old kraft tape, sun-faded)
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


func _process(delta: float) -> void:
	if m == null:
		return
	var moving := not _slaps.is_empty()
	for c: Vector3i in _slaps.keys():
		_slaps[c] = float(_slaps[c]) + delta
		if float(_slaps[c]) > SLAP:
			_slaps.erase(c)
	if _ver == m.reinforced_ver and not moving:
		return
	_ver = m.reinforced_ver
	var n := 0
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
