class_name PaperProps
extends Node3D
## Papercraft set dressing (experimental branch), presentation only: paper
## cut-out clouds hung on strings over the diorama, swaying a little, like a
## stop-motion set's rigging. Nothing here has collision or touches gameplay.

const CLOUDS := 16
const STRING_LEN := 60.0

var _clouds: Array[Node3D] = []
var _phase: Array[float] = []
static var _string_mat: StandardMaterial3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7071
	if _string_mat == null:
		_string_mat = StandardMaterial3D.new()
		_string_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_string_mat.albedo_color = Color(0.32, 0.28, 0.26)
	var mid := Vector3(VoxelWorld.SX * 0.5, 0, VoxelWorld.SZ * 0.5)
	for i in CLOUDS:
		# a ring of clouds round and over the island, higher toward the outside
		var a := TAU * float(i) / CLOUDS + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(30.0, 95.0)
		var pos := mid + Vector3(cos(a) * r, MapGenerator.GROUND + rng.randf_range(24.0, 34.0) + r * 0.08, sin(a) * r)
		var rig := Node3D.new()            # hangs from the top of its string; sways about it
		rig.position = pos + Vector3(0, STRING_LEN, 0)
		add_child(rig)
		var card := Sprite3D.new()
		card.texture = load("res://assets/props/cloud_%d.png" % (i % 3))
		card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		card.shaded = false
		card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.pixel_size = rng.randf_range(0.024, 0.04)
		card.position = Vector3(0, -STRING_LEN - 2.5, 0)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(card)
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.05, STRING_LEN, 0.05)
		box.material = _string_mat
		line.mesh = box
		line.position = Vector3(0, -STRING_LEN * 0.5, 0)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(line)
		_clouds.append(rig)
		_phase.append(rng.randf() * TAU)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _clouds.size():
		_clouds[i].rotation = Vector3(sin(t * 0.35 + _phase[i]) * 0.012, 0, cos(t * 0.27 + _phase[i]) * 0.012)
