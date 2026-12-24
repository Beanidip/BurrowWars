class_name CrumpleView
extends MultiMeshInstance3D
## The crumpled-paper damage overlay: every damaged block (a dig, a blast, a
## machine's chewing, a cracked Team Gate) wears a crumpled-paper skin that
## folds deeper the closer it is to breaking, so block health reads at a
## glance. One MultiMesh of block-sized boxes (drawn on the faces themselves), one per damaged cell
## (a carved block's box hugs the microvoxels it has left, so the skin sits
## on the carving instead of floating round a whole cube); the damage ratio
## and a seed go in each instance's custom data for
## assets/shaders/crumple.gdshader, which pins its pattern to the block's own
## faces (model-space normals: nothing swims or flickers as the camera moves). Fed by the "hit" effect (which carries
## the ratio, host and clients alike); a cell is cleared when its block
## changes (dug, broken, built over) or a White-Out splash repairs it.
## Presentation only: it never reads or writes gameplay damage.

const GROW := 1.0     # (must match GROW in crumple.gdshader: the skin lies on the faces; the shader pulls it toward the camera, so no z-fighting)

var m: Match
var cells: Dictionary = {}      # Vector3i -> ratio (0..1)
## Updated in place: each damaged cell keeps its own instance slot (a TNT
## blast touches only the cells it hit, not the whole overlay); a cleared
## cell's slot is filled by the last one (swap-remove).
var _slot: Dictionary = {}      # Vector3i -> instance index
var _order: Array[Vector3i] = []   # instance index -> cell
var writes := 0                 # instance writes so far (tests)


func _init(p_match: Match) -> void:
	m = p_match
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = 64
	multimesh.visible_instance_count = 0
	visible = false
	var box := BoxMesh.new()
	box.size = Vector3.ONE * GROW
	multimesh.mesh = box
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/crumple.gdshader")
	mat.set_shader_parameter("sheets", load("res://assets/fx/crumple_sheets.png"))   # (tools/make_crumple_sheets.py)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if m != null and m.world != null:
		m.world.block_changed.connect(_on_block_changed)
		m.world.micro_changed.connect(_on_micro_changed)
		m.world_replaced.connect(_on_new_world)


func set_ratio(cell: Vector3i, ratio: float) -> void:
	cells[cell] = clampf(ratio, 0.0, 1.0)
	if _slot.has(cell):
		_write_data(int(_slot[cell]), cell)   # (deeper folds: only its ratio changes)
		return
	if _order.size() >= multimesh.instance_count:
		_grow()
	_slot[cell] = _order.size()
	_order.append(cell)
	_write(_order.size() - 1, cell)
	multimesh.visible_instance_count = _order.size()
	visible = true


func erase(cell: Vector3i) -> void:
	if not cells.erase(cell):
		return
	var i := int(_slot[cell])
	_slot.erase(cell)
	var last: Vector3i = _order.pop_back()
	if last != cell:
		_order[i] = last
		_slot[last] = i
		_write(i, last)
	multimesh.visible_instance_count = _order.size()
	visible = not _order.is_empty()


func clear_around(cell: Vector3i, r := 1) -> void:
	## A White-Out splash: every cell in the (2r+1)^3 patch is as new.
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for dz in range(-r, r + 1):
				erase(cell + Vector3i(dx, dy, dz))


func _on_block_changed(cell: Vector3i, old: int, id: int) -> void:
	if id != Blocks.AIR and Blocks.tapeable(old) and Blocks.block_name(old) == Blocks.block_name(id):
		return   # (only turned with the Wrench: the cracks stay)
	erase(cell)


func _on_new_world() -> void:
	## A quick-load: that map's own cracks.
	cells.clear()
	_slot.clear()
	_order.clear()
	for c: Vector3i in m.world.damage:
		var hits := m.hits_for(null, c, m.world.get_cell(c))
		if hits > 0 and int(m.world.damage[c]) > 0:
			set_ratio(c, float(m.world.damage[c]) / float(hits))
	rebuild()


func _on_micro_changed(cell: Vector3i) -> void:
	if _slot.has(cell):
		_write(int(_slot[cell]), cell)   # (the carving changed: refit its skin)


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


func _write(i: int, c: Vector3i) -> void:
	var box := cell_box(c)
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(box.size), Vector3(c) + box.get_center()))
	_write_data(i, c)


func _write_data(i: int, c: Vector3i) -> void:
	var seed := float(((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)) & 1023) / 1023.0   # (0..1: the shader's hash needs small numbers)
	multimesh.set_instance_custom_data(i, Color(float(cells[c]), seed, 0.0, 0.0))
	writes += 1


func _grow() -> void:
	## More room (doubled): a new instance count clears the buffer, so every
	## slot is written again (rare: 64, 128, 256... damaged cells).
	multimesh.instance_count = maxi(64, multimesh.instance_count * 2)
	rebuild()


func rebuild() -> void:
	## Every slot written again (after a resize).
	for i in _order.size():
		_write(i, _order[i])
	multimesh.visible_instance_count = _order.size()
	visible = not _order.is_empty()
