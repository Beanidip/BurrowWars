class_name CameraFeel
extends RefCounted
## Camera juice for the local player: presentation only, never touches a Rat.
##
## PlayerController owns one, feeds it events (add_trauma, kick, punch_fov)
## and the rat's motion each drawn frame (step), then adds what it reads back
## (offset, rot, fov_add) on top of the camera it has already placed.
##
##  - Shake: "trauma" (0..1) decays in a straight line; the shake is its
##    square, so small knocks barely move the view and big blasts rattle it.
##    It turns the view (pitch / yaw / roll) more than it moves it, on smooth
##    noise rather than a new random spot every frame, so it reads as a rattle
##    and not as static.
##  - Kick: a damped spring on pitch and roll (a dig hit nods the view, a
##    bonk taken rolls it).
##  - Dip: a damped spring on height (a landing sinks the view and it bobs
##    back up).
##  - Lean: the view rolls a little into a strafe.
##  - FOV: opens up with speed above a run (dash, springs, cannon flights),
##    plus one-off punches.
##
## Everything is scaled by the "screen_shake" setting (0 = a perfectly still
## camera, for anyone it bothers), read live.

const TRAUMA_DECAY := 1.25       # trauma lost a second
const SHAKE_FREQ := 19.0         # how fast the noise is read (higher = a tighter rattle)
const SHAKE_PITCH := 0.045       # radians at full trauma
const SHAKE_YAW := 0.035
const SHAKE_ROLL := 0.07
const SHAKE_MOVE := 0.11         # blocks at full trauma
const SPRING_K := 150.0          # kick and dip springs: stiffness...
const SPRING_DAMP := 15.0        # ...and damping (a touch under critical: one small overshoot)
const DIP_MAX := 0.32            # blocks: the deepest a landing sinks the view
const DIP_FROM := 7.0            # a fall slower than this (blocks/s) does not dip the view
const DIP_PER_SPEED := 0.014     # blocks of dip for each block/s of fall past DIP_FROM
const LEAN := 0.022              # radians of roll at a full strafe
const LEAN_RATE := 9.0
const FOV_FROM := 7.5            # blocks/s: faster than this (about a sprint) the view starts to open
const FOV_PER_SPEED := 0.75      # degrees for each block/s past FOV_FROM...
const FOV_MAX := 11.0            # ...up to this many
const FOV_RATE := 7.0
const KICK_MAX := 0.12           # radians: the kick spring is held inside this

var trauma := 0.0
var scale := 1.0                 # the "screen_shake" setting
var offset := Vector3.ZERO       # add to the camera's position, in the camera's own axes
var rot := Vector3.ZERO          # add to the camera's rotation: pitch, yaw, roll
var fov_add := 0.0               # add to the camera's field of view, degrees

var _noise := FastNoiseLite.new()
var _t := 0.0
var _kick := Vector2.ZERO        # x pitch, y roll
var _kick_v := Vector2.ZERO
var _dip := 0.0
var _dip_v := 0.0
var _lean := 0.0
var _fov := 0.0
var _punch := 0.0
var _was_floor := true
var _fall := 0.0                 # the fastest downward speed seen since leaving the ground


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = 7
	scale = clampf(float(Config.get_value("screen_shake")), 0.0, 1.5)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + maxf(amount, 0.0), 0.0, 1.0)


func kick(pitch: float, roll := 0.0) -> void:
	## A shove on the view that springs back (radians a second of push; about
	## 1.0 is a small nod).
	_kick_v += Vector2(pitch, roll)


func punch_fov(degrees: float) -> void:
	## The view opens by this much at once and eases back.
	_punch = maxf(_punch, degrees)


func land(fall_speed: float) -> void:
	## Feet on the ground after falling this fast (blocks/s).
	if fall_speed > DIP_FROM:
		_dip_v -= clampf((fall_speed - DIP_FROM) * DIP_PER_SPEED, 0.0, DIP_MAX) * 22.0


static func falloff(dist: float, reach: float) -> float:
	## 1 right on top of it, 0 at `reach` blocks and beyond.
	return clampf(1.0 - dist / maxf(reach, 0.01), 0.0, 1.0)


func step(delta: float, on_floor: bool, vel: Vector3, strafe: float, steady := false) -> void:
	## Once a drawn frame. `on_floor` and `vel` are the rat's; `strafe` is the
	## sideways input (-1 left .. 1 right); `steady` (a machine's controls,
	## the spectator camera) keeps only the shake.
	delta = minf(delta, 0.1)
	_t += delta
	# landings, from the rat's own motion (so it is the same online and off)
	if not on_floor:
		_fall = maxf(_fall, -vel.y)
	elif not _was_floor:
		if not steady:
			land(_fall)
		_fall = 0.0
	_was_floor = on_floor
	# springs
	_kick_v += (-_kick * SPRING_K - _kick_v * SPRING_DAMP) * delta
	_kick += _kick_v * delta
	_kick = _kick.limit_length(KICK_MAX)
	_dip_v += (-_dip * SPRING_K - _dip_v * SPRING_DAMP) * delta
	_dip = clampf(_dip + _dip_v * delta, -DIP_MAX, DIP_MAX * 0.4)
	# lean and speed
	var blend := 1.0 - exp(-LEAN_RATE * delta)
	_lean = lerpf(_lean, 0.0 if steady else -clampf(strafe, -1.0, 1.0) * LEAN, blend)
	var speed := Vector2(vel.x, vel.z).length()
	var want := 0.0 if steady else clampf((speed - FOV_FROM) * FOV_PER_SPEED, 0.0, FOV_MAX)
	_fov = lerpf(_fov, want, 1.0 - exp(-FOV_RATE * delta))
	_punch = maxf(0.0, _punch - delta * 22.0)
	# shake
	trauma = maxf(0.0, trauma - TRAUMA_DECAY * delta)
	var shake := trauma * trauma
	var n := _t * SHAKE_FREQ
	var sx := _noise.get_noise_2d(n, 0.0)
	var sy := _noise.get_noise_2d(n, 31.7)
	var sz := _noise.get_noise_2d(n, 77.3)
	var s := scale
	rot = Vector3(sx * SHAKE_PITCH * shake + _kick.x, sy * SHAKE_YAW * shake, sz * SHAKE_ROLL * shake + _kick.y + _lean) * s
	offset = Vector3(sy * SHAKE_MOVE * shake, sx * SHAKE_MOVE * shake + _dip, 0.0) * s
	fov_add = (_fov + _punch) * minf(s, 1.0)


func still() -> bool:
	## Nothing left to add (tests; a camera at rest).
	return rot.length() < 0.0005 and offset.length() < 0.0005 and absf(fov_add) < 0.01
