class_name PhotoProps
extends Node3D
## Photo level (docs/PHOTOREALISM.md): sculpted stand-ins for gizmos the chunk
## mesh draws out of boxes on the other levels. So far the Spring: a plywood
## square with a real brass coil on it (PhotoModels, props.glb). While these
## are on, ChunkMesher leaves the Spring's boxes out (sculpted_springs()); this
## node finds every Spring in the world, follows block changes, and squashes
## a coil when its spring fires. It only reads the world.

const BOUNCE_TIME := 0.45

static var _have := 0   # 0 not looked yet, 1 the models are there, 2 they are not

var m: Match
var _on := false
var _t := 0.0
var _springs: Dictionary = {}   # cell -> Node3D
var _bounce: Dictionary = {}    # cell -> when it fired


static func sculpted_springs() -> bool:
	## True when the Photo level draws Springs from the sculpted model (the
	## chunk mesher asks from its worker threads: this only reads).
	if not PhotoLook.on():
		return false
	if _have == 0:
		_have = 1 if ResourceLoader.exists(PhotoModels.DIR + "props.glb") else 2
	return _have == 1


static func wood() -> StandardMaterial3D:
	var mat := RatBody.std("photo_ply", Color.WHITE, 0.72)
	mat.vertex_color_use_as_albedo = true   # (the plies on the cut edge are painted in the sculpt)
	return mat


static func brass() -> StandardMaterial3D:
	return RatBody.std("photo_brass_coil", Color(0.86, 0.63, 0.24), 0.26, 1.0)


func _ready() -> void:
	m.world.block_changed.connect(_changed)


func _process(delta: float) -> void:
	_t += delta
	var on := sculpted_springs() and PhotoModels.has("props", "spring_coil")
	if on != _on:
		_on = on
		_rebuild()
	for cell: Vector3i in _bounce.keys():
		var node := _springs.get(cell) as Node3D
		var k := (_t - float(_bounce[cell])) / BOUNCE_TIME
		if node == null or k >= 1.0:
			_bounce.erase(cell)
			if node != null:
				(node.get_node("Coil") as Node3D).scale = Vector3.ONE
			continue
		var sq := GizmoJuice.spring_squash(k)
		(node.get_node("Coil") as Node3D).scale = Vector3(1.0 + (1.0 - sq.y) * 0.12, sq.y, 1.0 + (1.0 - sq.y) * 0.12)


func bounce(cell: Vector3i) -> void:
	if _springs.has(cell):
		_bounce[cell] = _t


func count() -> int:
	return _springs.size()


func _rebuild() -> void:
	for node: Node3D in _springs.values():
		node.queue_free()
	_springs.clear()
	_bounce.clear()
	if not _on:
		return
	var data := m.world.data
	var i := data.find(Blocks.SPRING)
	while i >= 0:
		@warning_ignore("integer_division")
		_add(Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ))
		i = data.find(Blocks.SPRING, i + 1)


func _changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if not _on or old_id == new_id:
		return
	if old_id == Blocks.SPRING and _springs.has(cell):
		(_springs[cell] as Node3D).queue_free()
		_springs.erase(cell)
	if new_id == Blocks.SPRING:
		_add(cell)


func _add(cell: Vector3i) -> void:
	if _springs.has(cell):
		return
	var node := Node3D.new()
	node.position = Vector3(cell)
	node.add_child(PhotoModels.part("props", "spring_base", wood()))
	var coil := PhotoModels.part("props", "spring_coil", brass())
	coil.name = "Coil"
	node.add_child(coil)
	add_child(node)
	_springs[cell] = node
