class_name ScrapPool
extends MultiMeshInstance3D
## Every loose bit of paper in the air, in ONE draw call: confetti, torn
## cardboard scraps and dust motes for the big moments (a blast, a chain
## reaction, a Ground Slam, a win).
##
## One MultiMesh of small quads with a colour each. All the room is made
## once (`capacity` bits; a quarter of it on Potato) and reused round a
## ring, so a burst makes no node, no material and no array: nothing for the
## garbage collector to trip over in the middle of a TNT chain. The bits are
## opaque (they shrink away instead of fading), so there is no blending and
## no sorting, and they cast no shadow.
##
## Looks only: MatchView feeds it from the effects it already hears.
## Stepped like the other hand-made effects (SteppedTime, 12 fps).

enum { CONFETTI, SCRAP, DUST }

const CAPACITY := 384
const POTATO_CAPACITY := 96
## For each kind: [size (blocks), speed out, lift, gravity, drag a second, life (s), spin (rad / s)]
const KINDS := [
	[0.09, 4.5, 3.5, -5.0, 2.6, 1.6, 9.0],     # confetti: light, flutters down
	[0.13, 5.5, 3.0, -12.0, 1.2, 1.1, 14.0],   # cardboard scraps: heavier, tumble
	[0.07, 1.6, 0.6, 0.5, 3.5, 0.7, 2.0],      # dust: a low ring that drifts up and thins
]
const FLOATS := 16      # a MultiMesh instance: 12 for its 3x4 transform, 4 for its colour

var capacity := CAPACITY
var live := 0                            # bits in the air right now
var _next := 0
var _acc := 0.0
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _axis := PackedVector3Array()
var _turn := PackedFloat32Array()        # how far round its axis each bit has spun
var _age := PackedFloat32Array()         # < 0: free
var _kind := PackedByteArray()
var _color := PackedColorArray()
var _buf := PackedFloat32Array()
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


func _init(room := -1) -> void:
	name = "ScrapPool"
	capacity = room if room > 0 else (POTATO_CAPACITY if Graphics.fx() < 1.0 else CAPACITY)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = capacity
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0          # (the bits fly anywhere; never culled as one box at the origin)
	_pos.resize(capacity)
	_vel.resize(capacity)
	_axis.resize(capacity)
	_turn.resize(capacity)
	_age.resize(capacity)
	_age.fill(-1.0)
	_kind.resize(capacity)
	_color.resize(capacity)
	_buf.resize(capacity * FLOATS)       # (all zero: every bit starts with no size)
	multimesh.buffer = _buf
	visible = false


static func warm() -> Node3D:
	## One bit, for GameSession._warm_shaders (a MultiMesh is its own shader variant).
	var pool := ScrapPool.new(4)
	pool.burst(SCRAP, Vector3.ZERO, Color(0.71, 0.53, 0.33), 1)
	pool.step(0.0)
	pool.set_process(false)
	return pool


func burst(kind: int, at: Vector3, color: Color, amount: int, power := 1.0) -> int:
	## Throw `amount` bits of `kind` from `at`. Returns how many it threw.
	## When the pool is full the oldest bits are reused: it never grows.
	var row: Array = KINDS[kind]
	var n := clampi(amount, 0, capacity)
	for i: int in n:
		var k := _next
		_next = (_next + 1) % capacity
		if _age[k] < 0.0:
			live += 1
		var around := randf() * TAU
		var out := Vector3(cos(around), 0.0, sin(around)) * float(row[1]) * power * randf_range(0.45, 1.0)
		_pos[k] = at + out * 0.02
		_vel[k] = out + Vector3.UP * float(row[2]) * power * randf_range(0.5, 1.0)
		_axis[k] = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
		_turn[k] = around
		_age[k] = 0.0
		_kind[k] = kind
		_color[k] = color.lightened(randf() * 0.18) if i % 2 == 0 else color.darkened(randf() * 0.12)
	if n > 0:
		visible = true
	return n


func place(k: int) -> Vector3:
	## Where bit `k` is drawn (as last sent to the GPU).
	return Vector3(_buf[k * FLOATS + 3], _buf[k * FLOATS + 7], _buf[k * FLOATS + 11])


func drawn_size(k: int) -> float:
	## How big bit `k` is drawn (0: not at all).
	return Vector3(_buf[k * FLOATS], _buf[k * FLOATS + 4], _buf[k * FLOATS + 8]).length()


func _process(delta: float) -> void:
	if live <= 0:
		return
	var fps := SteppedTime.rate()
	if fps > 0.0:                        # on twos, like the burst pool: sim and draw at the step rate
		_acc += delta
		if _acc < 1.0 / fps:
			return
		delta = _acc
		_acc = 0.0
	step(delta)


func step(dt: float) -> void:
	## Move every bit in the air and send the lot to the GPU in one call.
	for k: int in capacity:
		var age := _age[k]
		if age < 0.0:
			continue
		var row: Array = KINDS[_kind[k]]
		var life: float = row[5]
		age += dt
		var o := k * FLOATS
		if age >= life:
			_age[k] = -1.0
			live -= 1
			for j: int in 12:
				_buf[o + j] = 0.0
			continue
		_age[k] = age
		var v := _vel[k]
		v.y += float(row[3]) * dt
		v *= maxf(0.0, 1.0 - float(row[4]) * dt)
		_vel[k] = v
		var p := _pos[k] + v * dt
		_pos[k] = p
		_turn[k] += float(row[6]) * dt
		var left := 1.0 - age / life
		var s := float(row[0]) * minf(1.0, left * 3.0)      # shrinks away over its last third
		var b := Basis(_axis[k], _turn[k]).scaled(Vector3(s, s, s))
		_buf[o] = b.x.x
		_buf[o + 1] = b.y.x
		_buf[o + 2] = b.z.x
		_buf[o + 3] = p.x
		_buf[o + 4] = b.x.y
		_buf[o + 5] = b.y.y
		_buf[o + 6] = b.z.y
		_buf[o + 7] = p.y
		_buf[o + 8] = b.x.z
		_buf[o + 9] = b.y.z
		_buf[o + 10] = b.z.z
		_buf[o + 11] = p.z
		var c := _color[k]
		_buf[o + 12] = c.r
		_buf[o + 13] = c.g
		_buf[o + 14] = c.b
		_buf[o + 15] = 1.0
	multimesh.buffer = _buf
	if live <= 0:
		live = 0
		visible = false
