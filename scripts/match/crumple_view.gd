class_name CrumpleView
extends MultiMeshInstance3D
## The crumpled-paper damage overlay: every damaged block (a dig, a blast, a
## machine's chewing, a cracked Team Gate) wears a crumpled-paper skin that
## folds deeper the closer it is to breaking, so block health reads at a
## glance. One MultiMesh of slightly-enlarged boxes, one per damaged cell
## (a carved block's box hugs the microvoxels it has left, so the skin sits
## on the carving instead of floating round a whole cube); the damage ratio
## and a seed go in each instance's custom data for
## assets/shaders/crumple.gdshader, which pins its pattern to the block's own
## faces (model-space normals: nothing swims or flickers as the camera moves). Fed by the "hit" effect (which carries
## the ratio, host and clients alike); a cell is cleared when its block
## changes (dug, broken, built over) or a White-Out splash repairs it.
## Presentation only: it never reads or writes gameplay damage.

const GROW := 1.016   # (must match GROW in crumple.gdshader: 0.008 clear of each face, no z-fighting)

var m: Match
var cells: Dictionary = {}      # Vector3i -> ratio (0..1)
var _dirty := false


func _init(p_match: Match) -> void:
	m = p_match
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * GROW
	multimesh.mesh = box
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/crumple.gdshader")
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if m != null and m.world != null:
		m.world.block_changed.connect(_on_block_changed)
		m.world.micro_changed.connect(_on_micro_changed)


func set_ratio(cell: Vector3i, ratio: float) -> void:
	cells[cell] = clampf(ratio, 0.0, 1.0)
	_dirty = true


func erase(cell: Vector3i) -> void:
	if cells.erase(cell):
		_dirty = true


func clear_around(cell: Vector3i, r := 1) -> void:
	## A White-Out splash: every cell in the (2r+1)^3 patch is as new.
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				erase(cell + Vector3i(dx, dy, dz))


func _on_block_changed(cell: Vector3i, _old: int, _new: int) -> void:
	erase(cell)


func _on_micro_changed(cell: Vector3i) -> void:
	if cells.has(cell):
		_dirty = true   # (the carving changed: refit its skin)


func cell_box(c: Vector3i) -> AABB:
	## Where the skin goes: the whole block, or the box round what is left of
	## a carved one (in block space, 0..1 on each axis).
	var mask: Variant = m.world.micro_mask(c) if m != null and m.world != null else null
	if mask == null:
		return AABB(Vector3.ZERO, Vector3.ONE)
	var bytes := mask as PackedByteArray
	var n := Blocks.MICRO
	var lo := Vector3i(n, n, n)
	var hi := Vector3i(-1, -1, -1)
	for y in n:
		for z in n:
			for x in n:
				if bytes[x + n * (z + n * y)] != 0:
					lo = Vector3i(mini(lo.x, x), mini(lo.y, y), mini(lo.z, z))
					hi = Vector3i(maxi(hi.x, x), maxi(hi.y, y), maxi(hi.z, z))
	if hi.x < 0:
		return AABB(Vector3.ZERO, Vector3.ONE)
	return AABB(Vector3(lo) / float(n), Vector3(hi - lo + Vector3i.ONE) / float(n))


func _process(_dt: float) -> void:
	if _dirty:
		rebuild()


func rebuild() -> void:
	_dirty = false
	multimesh.instance_count = cells.size()
	var i := 0
	for c: Vector3i in cells:
		var box := cell_box(c)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(box.size), Vector3(c) + box.get_center()))
		var seed := float(((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)) & 1023) / 1023.0   # (0..1: the shader's hash needs small numbers)
		multimesh.set_instance_custom_data(i, Color(float(cells[c]), seed, 0.0, 0.0))
		i += 1
	visible = i > 0
