class_name MapGizmoView
extends Node3D
## The map's own gizmos, drawn (MapGizmos, Match.mapg): presentation only.
##   - Sabotage levers: a hazard-striped base plate, a dowel stick and a red
##     knob; the stick swings over when the lever is pulled and wobbles while
##     it rests.
##   - Neutral gizmos wear a band of hazard tape (brass yellow and ink black)
##     round their base, so either team reads them as anyone's.
##   - Gizmo Anchors: the broken gizmo's own model as a see-through chalk
##     ghost (GizmoArcView.ghost_mesh and pin_material, the hover-ghost look),
##     breathing gently; brass for a neutral one, chalk blue for a team's.
## Two MultiMeshes of paper boxes (levers every frame, tape on change) and a
## small pool of ghost meshes: a few draw calls, no lights, no new shaders,
## the same on every graphics level (Potato skips the dust and the breathing).

const HOOKS := {
	"lever_flip": ["card_thock", 0.8, -2.0],
	"map_rebuild": ["mm_repair", 1.0, -3.0],
	"map_respawn": ["discovery_chime", 1.15, -6.0],
	"beaker_pop": ["pop", 1.35, -3.0],
	"siege_claim": ["desk_bell", 0.9, -6.0],
}
const HAZARD := Color(0.97, 0.80, 0.18)
const INK := Color(0.16, 0.14, 0.13)
const DOWEL := Color(0.78, 0.6, 0.38)
const KNOB := Color(0.86, 0.22, 0.2)
const CHALK := Color(0.6, 0.78, 1.0)
const LEVER_TILT := 0.65       # radians the stick leans either way
const MAX_LEVERS := 64
const PER_LEVER := 6
const PER_BAND := 8
const MAX_BANDS := 512
const MAX_GHOSTS := 48

var m: Match
var view: MatchView
var _levers: MultiMeshInstance3D
var _bands: MultiMeshInstance3D
var _ghosts: Array[MeshInstance3D] = []
var _ghost_mat: StandardMaterial3D
var _ghost_mat_neutral: StandardMaterial3D
var _ver := -1
var _angle: Dictionary = {}    # lever id -> the stick's drawn angle (eases to its side)
var _t := 0.0


func _ready() -> void:
	_levers = _multimesh(MAX_LEVERS * PER_LEVER, "Levers")
	_bands = _multimesh(MAX_BANDS * PER_BAND, "Hazard tape")
	_ghost_mat = GizmoArcView.pin_material(0.4, CHALK)
	_ghost_mat_neutral = GizmoArcView.pin_material(0.4, MapGizmos.BRASS)


func _multimesh(count: int, label: String) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = label
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = count
	mm.visible_instance_count = 0
	mi.multimesh = mm
	mi.material_override = RubeView.paper()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ZERO, Vector3(VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ))
	add_child(mi)
	return mi


func on_fx(kind: String, pos: Vector3, _data: Variant) -> void:
	var hook: Array = HOOKS[kind]
	if view == null:
		return
	view._sound(String(hook[0]), pos, float(hook[1]) * (randf_range(0.92, 1.08) if kind == "beaker_pop" else 1.0), float(hook[2]))
	if kind == "beaker_pop":
		view._sound("mm_pop", pos, 1.6, -8.0)   # (a second, smaller bubble)
	if Graphics.fx() > 0.3:
		view._sprite("poof" if kind != "lever_flip" else "dust", pos + Vector3(0, 0.2, 0), 0.3 if kind == "lever_flip" else 0.45)


func _process(delta: float) -> void:
	if m == null or m.mapg == null:
		return
	_t += delta
	_draw_levers(delta)
	if _ver != m.mapg.ver:
		_ver = m.mapg.ver
		_draw_bands()
		_draw_ghosts()
	if Graphics.fx() > 0.3:   # (the ghosts breathe; Potato keeps them still)
		var a := 0.32 + 0.1 * sin(_t * 2.4)
		_ghost_mat.albedo_color.a = a
		_ghost_mat_neutral.albedo_color.a = a


func _draw_levers(delta: float) -> void:
	var mm := _levers.multimesh
	var n := 0
	for l: Array in m.mapg.levers:
		if n + PER_LEVER > mm.instance_count:
			break
		var id := int(l[0])
		var c: Vector3i = l[1]
		var want := LEVER_TILT * (1.0 if bool(l[3]) else -1.0)
		var ang := lerpf(float(_angle.get(id, want)), want, minf(1.0, delta * 14.0))
		_angle[id] = ang
		var cd := float(l[4])
		var wob := 0.06 * sin(_t * 18.0) * clampf(cd / Config.MAP_LEVER_CD, 0.0, 1.0) if cd > 0.0 else 0.0
		var base := Vector3(c) + Vector3(0.5, 0.0, 0.5)
		# the base plate in hazard stripes
		_put(mm, n, Transform3D(Basis.IDENTITY.scaled(Vector3(0.56, 0.1, 0.4)), base + Vector3(0, 0.05, 0)), INK)
		for k in 2:
			_put(mm, n + 1 + k, Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(0.1, 0.104, 0.5)), base + Vector3(-0.12 + 0.24 * k, 0.05, 0)), HAZARD)
		# the stick, pivoting at the plate's top
		var b := Basis(Vector3.RIGHT, ang + wob)
		var pivot := base + Vector3(0, 0.1, 0)
		_put(mm, n + 3, Transform3D(b.scaled(Vector3(0.08, 0.56, 0.08)), pivot + b * Vector3(0, 0.28, 0)), DOWEL)
		_put(mm, n + 4, Transform3D(b.scaled(Vector3(0.18, 0.16, 0.18)), pivot + b * Vector3(0, 0.6, 0)), KNOB if cd <= 0.0 else KNOB.darkened(0.35))
		_put(mm, n + 5, Transform3D(Basis.IDENTITY.scaled(Vector3(0.14, 0.12, 0.2)), pivot + Vector3(0, 0.02, 0)), INK)
		n += PER_LEVER
	mm.visible_instance_count = n


func _draw_bands() -> void:
	## Hazard tape round every neutral gizmo still standing: four strips, each
	## half brass and half ink, a little outside the block.
	var mm := _bands.multimesh
	var n := 0
	for c: Vector3i in m.mapg.neutral_cells:
		if n + PER_BAND > mm.instance_count:
			break
		var id := m.world.get_cell(c)
		var h := (Blocks.BELT_H + 0.03) if Blocks.is_strip(id) or id == Blocks.HIGHWAY else 0.14
		var mid := Vector3(c) + Vector3(0.5, 0.02 + h * 0.5, 0.5)
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var off := -0.26 + 0.52 * k
				var col := HAZARD if k == 0 else INK
				_put(mm, n, Transform3D(Basis.IDENTITY.scaled(Vector3(0.52, h, 0.02)), mid + Vector3(off * s, 0, s * 0.515)), col)
				_put(mm, n + 1, Transform3D(Basis.IDENTITY.scaled(Vector3(0.02, h, 0.52)), mid + Vector3(s * 0.515, 0, -off * s)), col)
				n += 2
	mm.visible_instance_count = n


func _draw_ghosts() -> void:
	var used := 0
	for a: Array in m.mapg.anchor_list:
		var own := int(a[1])
		for part: Array in a[4]:
			if used >= MAX_GHOSTS:
				break
			var mi := _ghost(used)
			var block := int(part[1])
			var mesh: Mesh = GizmoArcView.ghost_mesh(block, maxi(own, 0))
			if mesh == null or mesh.get_surface_count() == 0:
				var box := BoxMesh.new()
				box.size = Vector3(0.6, 0.6, 0.6)
				mesh = box
			mi.mesh = mesh
			mi.material_override = _ghost_mat_neutral if own < 0 else _ghost_mat
			mi.position = Vector3(part[0] as Vector3i) + Vector3(0.5, 0.0, 0.5)
			mi.rotation = Vector3(0, float(part[2]), 0)
			mi.visible = true
			used += 1
	for i in range(used, _ghosts.size()):
		_ghosts[i].visible = false


func _ghost(i: int) -> MeshInstance3D:
	while _ghosts.size() <= i:
		var mi := MeshInstance3D.new()
		mi.name = "Anchor ghost %d" % _ghosts.size()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_ghosts.append(mi)
	return _ghosts[i]


static func _put(mm: MultiMesh, i: int, t: Transform3D, col: Color) -> void:
	mm.set_instance_transform(i, t)
	mm.set_instance_color(i, col)
