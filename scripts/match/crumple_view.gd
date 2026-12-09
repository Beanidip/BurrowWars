class_name CrumpleView
extends MultiMeshInstance3D
## The crumpled-paper damage overlay: every damaged block (a dig, a blast, a
## machine's chewing, a cracked Team Gate) wears a crumpled-paper skin that
## folds deeper the closer it is to breaking, so block health reads at a
## glance. One MultiMesh of slightly-enlarged boxes, one per damaged cell;
## the damage ratio and a seed go in each instance's custom data for
## assets/shaders/crumple.gdshader. Fed by the "hit" effect (which carries
## the ratio, host and clients alike); a cell is cleared when its block
## changes (dug, broken, built over) or a White-Out splash repairs it.
## Presentation only: it never reads or writes gameplay damage.

const GROW := 1.012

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


func _process(_dt: float) -> void:
	if _dirty:
		rebuild()


func rebuild() -> void:
	_dirty = false
	multimesh.instance_count = cells.size()
	var i := 0
	for c: Vector3i in cells:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c) + Vector3(0.5, 0.5, 0.5)))
		var seed := float((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791) & 1023) / 1023.0
		multimesh.set_instance_custom_data(i, Color(float(cells[c]), seed, 0.0, 0.0))
		i += 1
	visible = i > 0
