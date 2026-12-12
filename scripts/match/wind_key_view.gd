class_name WindKeyView
extends Node3D
## The brass key in a Wind-up Decoy's back (STYLE_GUIDE: the key spins faster
## and faster as the fuse runs down, into the "!!"). Shown only to the decoy's
## own team, so it never gives the disguise away. It counts its own age, so it
## needs nothing from the network: replicas start it when the decoy appears.
##
## The same key, turning slowly, sticks out of the back of every bot rat
## (`follow`): clockwork rats, readable at a glance. It is one merged mesh,
## one draw call a key.

const BRASS := Color(0.86, 0.66, 0.3)

static var _mat: StandardMaterial3D
static var _mesh: ArrayMesh

var age := 0.0
var _pivot := Node3D.new()
var fuse := Config.WINDUP_FUSE
var follow: Rat = null    # (a bot's key: shown while the rat is a bot, in its back)


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = BRASS
		_mat.roughness = 0.45
		_mat.metallic = 0.35
	return _mat


static func mesh() -> ArrayMesh:
	## The shaft and the two-winged bow, as one mesh.
	if _mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in [[Vector3(0.035, 0.12, 0.035), Vector3(0, 0.06, 0)],
				[Vector3(0.1, 0.1, 0.025), Vector3(-0.06, 0.16, 0)],
				[Vector3(0.1, 0.1, 0.025), Vector3(0.06, 0.16, 0)]]:
			var bm := BoxMesh.new()
			bm.size = part[0]
			st.append_from(bm, 0, Transform3D(Basis(), part[1]))
		_mesh = st.commit()
	return _mesh


func _ready() -> void:
	position = Vector3(0, 0.62, 0.22)
	rotation.x = PI / 2   # (sticking out of its back; the pivot turns about the shaft)
	add_child(_pivot)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(mi)
	if follow != null:
		visible = false
		scale = Vector3.ONE * 1.5   # (a bigger key: it has to read at a distance)


const BOT_BACK := 0.24     # (how far behind the card's middle the key sits)
const BOT_HEIGHT := 0.42
const BOT_SPIN := 2.5


const SPIN_MAX := PI       # rad/s: half a turn a second at most (the two-winged bow repeats every half turn: 1 Hz)
const GROW_MAX := 1.5      # how big the key gets as the fuse runs out


static func spin_speed(left: float, total: float) -> float:
	## Radians a second: a lazy turn at first, quicker toward the end, but never
	## a blur (docs/STYLE_GUIDE.md section 4: urgency is size and sound, not speed).
	var k := clampf(1.0 - left / maxf(total, 0.01), 0.0, 1.0)
	return lerpf(1.2, SPIN_MAX, k * k)


static func key_scale(left: float, total: float) -> float:
	## The key swells as the fuse runs down: that is the warning.
	var k := clampf(1.0 - left / maxf(total, 0.01), 0.0, 1.0)
	return lerpf(1.0, GROW_MAX, k * k)


func _process(delta: float) -> void:
	age += delta
	if follow != null:
		# a bot's key: in the middle of its back, turning lazily
		visible = follow.is_bot
		if not visible:
			return
		var back := Vector3(sin(follow.yaw), 0, cos(follow.yaw))
		position = back * BOT_BACK + Vector3(0, BOT_HEIGHT, 0)
		rotation = Vector3(PI / 2, follow.yaw, 0)
		_pivot.rotation.y += delta * BOT_SPIN
		return
	_pivot.rotation.y += delta * spin_speed(fuse - age, fuse)
	_pivot.scale = Vector3.ONE * key_scale(fuse - age, fuse)
