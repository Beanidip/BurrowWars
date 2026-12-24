class_name Ambience
extends Node
## The ambience bed under a match: a soft breeze in the open
## (amb_surface), a low hollow tone with slow drips underground (amb_cave),
## crossfaded by how far under the surface your camera's rat is. Two
## looping players on the SFX bus, very quiet; sound only, your own speakers.

const SURFACE_DB := -24.0    # the breeze at full
const CAVE_DB := -22.0       # the cave tone at full
const SILENT_DB := -60.0
const DEPTH_FULL := 4.0      # this many blocks under the surface: all cave
const FADE := 1.2            # seconds to swing from one to the other
const CHECK := 0.25          # how often to look where the rat is (s)

var m: Match
var listener: Callable       # () -> Node3D: the rat the camera follows (may be null)
var _surface: AudioStreamPlayer
var _cave: AudioStreamPlayer
var under := 0.0             # 0 in the open .. 1 deep underground (eased)
var _want := 0.0
var _check_t := 0.0


static func looping(path: String) -> AudioStream:
	## The loop at `path`, set to repeat end to start (a copy: the cached
	## one-shot stays as it is).
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		return w
	return s


static func depth_mix(depth: float) -> float:
	## How much of the cave tone at `depth` blocks under the surface (0..1).
	return clampf(depth / DEPTH_FULL, 0.0, 1.0)


static func gains(u: float) -> Vector2:
	## (breeze dB, cave dB) for an underground share `u` (equal-power).
	var a := cos(u * PI * 0.5)
	var b := sin(u * PI * 0.5)
	return Vector2(SURFACE_DB + linear_to_db(maxf(a, 0.001)) if a > 0.01 else SILENT_DB,
		CAVE_DB + linear_to_db(maxf(b, 0.001)) if b > 0.01 else SILENT_DB)


func _ready() -> void:
	name = "Ambience"
	_surface = _player("res://assets/sfx/amb_surface.wav")
	_cave = _player("res://assets/sfx/amb_cave.wav")
	_apply()


func _player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = looping(path)
	p.volume_db = SILENT_DB
	add_child(p)
	if p.stream != null:
		p.play()
	return p


func _process(delta: float) -> void:
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = CHECK
		var r: Node3D = listener.call() if listener.is_valid() else null
		if r != null and is_instance_valid(r) and m != null and m.world != null:
			var p := r.global_position
			var top := m.world.surface_y(floori(p.x), floori(p.z))
			_want = depth_mix(float(top) - p.y - 1.0)
	under = move_toward(under, _want, delta / FADE)
	_apply()


func _apply() -> void:
	var g := gains(under)
	if _surface != null:
		_surface.volume_db = g.x
	if _cave != null:
		_cave.volume_db = g.y
