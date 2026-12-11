class_name WindKeyView
extends Node3D
## The brass key in a Wind-up Decoy's back (STYLE_GUIDE: the key spins faster
## and faster as the fuse runs down, into the "!!"). Shown only to the decoy's
## own team, so it never gives the disguise away. It counts its own age, so it
## needs nothing from the network: replicas start it when the decoy appears.

const BRASS := Color(0.86, 0.66, 0.3)

static var _mat: StandardMaterial3D

var age := 0.0
var _pivot := Node3D.new()
var fuse := Config.WINDUP_FUSE


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = BRASS
		_mat.roughness = 0.45
		_mat.metallic = 0.35
	return _mat


func _ready() -> void:
	position = Vector3(0, 0.62, 0.22)
	rotation.x = PI / 2   # (sticking out of its back; the pivot turns about the shaft)
	add_child(_pivot)
	for part in [[Vector3(0.035, 0.12, 0.035), Vector3(0, 0.06, 0)],
			[Vector3(0.1, 0.1, 0.025), Vector3(-0.06, 0.16, 0)],
			[Vector3(0.1, 0.1, 0.025), Vector3(0.06, 0.16, 0)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.position = part[1]
		mi.material_override = material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pivot.add_child(mi)


static func spin_speed(left: float, total: float) -> float:
	## Radians a second: a lazy turn at first, a blur by the end.
	var k := clampf(1.0 - left / maxf(total, 0.01), 0.0, 1.0)
	return lerpf(2.0, 22.0, k * k)


func _process(delta: float) -> void:
	age += delta
	_pivot.rotation.y += delta * spin_speed(fuse - age, fuse)
