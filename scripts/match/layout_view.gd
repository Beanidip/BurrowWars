class_name LayoutView
extends Node3D
## Free Build: a paper flag on every spawn point the level editor put down,
## pointing the way the rat will face. (The bases are blocks, and need none.)

var m: Match


func _ready() -> void:
	name = "LayoutView"
	m.layout_changed.connect(refresh)
	refresh()


func refresh() -> void:
	for c in get_children():
		c.queue_free()
	for team in 2:
		var ink := _mat(UiKit.TEAM_TAG[team])
		var wood := _mat(Color(0.55, 0.36, 0.2))
		for e: Array in MapLayout.spawns[team]:
			var flag := Node3D.new()
			flag.position = Vector3(e[0]) + Vector3(0.5, 0, 0.5)
			flag.rotation.y = float(e[1])
			add_child(flag)
			_box(flag, Vector3(0.7, 0.04, 0.7), Vector3(0, 0.02, 0), ink)
			_box(flag, Vector3(0.06, 1.5, 0.06), Vector3(0, 0.75, 0), wood)
			var cloth := MeshInstance3D.new()   # (a pennant: its point is the way they face)
			var prism := PrismMesh.new()
			prism.size = Vector3(0.45, 0.8, 0.05)
			cloth.mesh = prism
			cloth.material_override = ink
			cloth.rotation = Vector3(-PI * 0.5, 0, 0)
			cloth.rotation_order = EULER_ORDER_YXZ
			cloth.position = Vector3(0, 1.3, -0.42)
			cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var up := Node3D.new()   # (stood on edge)
			up.add_child(cloth)
			flag.add_child(up)


static func _mat(c: Color) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mt


static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
