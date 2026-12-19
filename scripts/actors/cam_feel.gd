class_name CamFeel
extends RefCounted
## The player's camera feedback, in one place: trauma-based screen shake and a
## field-of-view punch. Looks only: nothing here touches the rat, the match or
## the network, and every screen has its own.
##
## Trauma is a 0..1 amount that events add to (`add`) and that drains away at
## Config.SHAKE_DECAY a second. The shake drawn is trauma SQUARED, so a small
## knock barely moves the view and a blast next to you throws it. The motion
## is smooth (summed sines, not a new random jump each frame). A punch widens
## the field of view by some degrees and eases back.
##
## How much each effect adds is the table Config.FEEL; how much the player
## sees is Settings > Video > Camera shake (0% to 150%), and Reduced motion
## switches it off altogether.

var trauma := 0.0
var fov_kick := 0.0            # degrees still added to the field of view
var _t := 0.0


static func amount() -> float:
	## The player's own strength for all of it (0 = none).
	if bool(Config.get_value("reduced_motion")):
		return 0.0
	return clampf(float(Config.get_value("camera_shake")), 0.0, Config.SHAKE_MAX_SETTING)


static func falloff(distance: float, reach: float) -> float:
	## 1 on top of the effect, 0 at `reach` blocks and beyond.
	return clampf(1.0 - distance / maxf(reach, 0.01), 0.0, 1.0)


func add(more: float) -> void:
	trauma = clampf(trauma + maxf(more, 0.0), 0.0, 1.0)


func punch(degrees: float) -> void:
	fov_kick = maxf(fov_kick, degrees)


func feel(kind: String, near := 1.0) -> void:
	## An effect from Config.FEEL, `near` 0..1 for how close it was.
	var row: Array = Config.FEEL.get(kind, [])
	if row.is_empty() or near <= 0.0:
		return
	add(float(row[0]) * near)
	if near >= Config.FOV_PUNCH_NEAR:
		punch(float(row[1]))


func step(dt: float) -> void:
	_t += dt
	trauma = maxf(0.0, trauma - Config.SHAKE_DECAY * dt)
	fov_kick *= exp(-Config.FOV_PUNCH_BACK * dt)   # (ease-out: fast at first, then settling)
	if fov_kick < 0.02:
		fov_kick = 0.0


func shake() -> float:
	## What is drawn: trauma squared, times the player's setting.
	return trauma * trauma * amount()


func offset() -> Vector3:
	## Where the camera sits off its spot this frame, in its own axes
	## (x right, y up, z back), in blocks.
	var s := shake()
	if s <= 0.0:
		return Vector3.ZERO
	var w := _t * TAU * Config.SHAKE_HZ
	return Vector3(sin(w) + 0.5 * sin(w * 2.3 + 1.7), sin(w * 1.3 + 4.1) + 0.5 * sin(w * 2.9 + 0.3), 0.6 * sin(w * 0.7 + 2.2)) \
		* (Config.SHAKE_OFFSET * s / 1.5)


func roll() -> float:
	## A little tilt with the shake, in radians.
	var s := shake()
	return 0.0 if s <= 0.0 else sin(_t * TAU * Config.SHAKE_HZ * 0.9 + 0.9) * Config.SHAKE_ROLL * s


func fov_add() -> float:
	return fov_kick * amount()
