class_name SpectatorCam
extends RefCounted
## The spectator camera (PlayerController.spectate, F6 or Pause > Spectate).
## Presentation only: it moves the camera, never your rat, which stands where
## you left it.
##
##  - "follow": orbits another rat. The mouse buttons (LB / RB on a
##    controller) pick the next / previous one. Teammates only, unless free
##    camera is allowed (below). It comes on by itself while you're knocked
##    out in the Menagerie, and goes when you're back.
##  - "eyes": first person, out of the watched rat's eyes. Same rats and
##    buttons as "follow"; V (R3) swaps between the two. The mouse turns the
##    head a little way off where the rat faces, and the view drifts back
##    once you let go.
##  - "free": flies anywhere. WASD / left stick to move, Space / A up,
##    Ctrl / B down, Shift / L3 fast, the mouse wheel sets the speed. Offline,
##    for the host, and for admins only (online it would show you the whole
##    map). For trailers and screenshots, F1 hides the HUD.

const SPEEDS := [2.0, 4.0, 8.0, 16.0, 32.0]   # blocks per second, mouse wheel
const FAST := 3.0                             # Shift / L3
const FOLLOW_DIST := 4.5                      # blocks behind the rat
const MARGIN := 24.0                          # how far outside the map the free camera may go
const EYES_HEIGHT := 0.72                     # eyes view: above the rat's feet (as your own first person)
const EYES_TURN := 1.2                        # eyes view: how far the mouse may turn the head off the rat's facing (radians)
const EYES_PITCH := -0.12                     # eyes view: the resting tilt (the rat's own aim isn't sent)
const EYES_SETTLE := 0.8                      # eyes view: seconds after the mouse stops before the head drifts back

var mode := ""           # "" (playing), "follow", "eyes" or "free"
var target := -1         # follow: the rat's id
var pos := Vector3.ZERO  # free: where the camera is
var speed_i := 2         # free: index into SPEEDS
var auto := false        # came on by itself (knocked out): goes again by itself
var eyes_yaw := 0.0      # eyes: the watched rat's facing, smoothed
var look_yaw := 0.0      # eyes: the head turned off that facing by the mouse
var look_pitch := EYES_PITCH
var _look_idle := 0.0
var _last := Vector2.INF # eyes: the controller's (pitch, yaw) last frame; INF = start afresh


func active() -> bool:
	return mode != ""


func watching() -> bool:
	## Watching another rat, over its shoulder or out of its eyes.
	return mode == "follow" or mode == "eyes"


func speed() -> float:
	return float(SPEEDS[speed_i])


func change_speed(step: int) -> void:
	speed_i = clampi(speed_i + step, 0, SPEEDS.size() - 1)


static func candidates(m: Match, me: Rat, any_team: bool) -> Array[Rat]:
	## Who may be followed: everyone else on your team, or (free camera
	## allowed) everyone.
	var out: Array[Rat] = []
	for r in m.rats:
		if r != me and (any_team or r.team == me.team):
			out.append(r)
	return out


func step_target(m: Match, me: Rat, any_team: bool, step: int) -> Rat:
	## The next (step 1) or previous (-1) rat to follow; stays on the current
	## one when it's the only one. null when there's nobody.
	var list := candidates(m, me, any_team)
	if list.is_empty():
		target = -1
		return null
	var i := -1
	for k in list.size():
		if list[k].id == target:
			i = k
	if i < 0:
		i = 0 if step >= 0 else list.size() - 1
	else:
		i = (i + step + list.size()) % list.size()
	if list[i].id != target:
		_last = Vector2.INF   # (a new rat: the eyes view starts on its facing)
	target = list[i].id
	return list[i]


func followed(m: Match) -> Rat:
	return m.rat_by_id(target) if target >= 0 else null


func fly(delta: float, yaw: float, pitch: float, input: Vector2, up: float, fast: bool) -> void:
	## Free camera: move along the view (input.y < 0 is forward), up and down
	## straight, kept within reach of the map.
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0))
	var v := basis * Vector3(input.x, 0, input.y) + Vector3.UP * up
	if v.length() > 1.0:
		v = v.normalized()
	pos += v * speed() * (FAST if fast else 1.0) * delta
	pos = pos.clamp(Vector3(-MARGIN, -4.0, -MARGIN),
		Vector3(VoxelWorld.SX + MARGIN, VoxelWorld.SY + MARGIN, VoxelWorld.SZ + MARGIN))


func fresh_eyes() -> void:
	## The eyes view starts again on the rat's own facing, head straight.
	_last = Vector2.INF


func eyes_angles(delta: float, rat_yaw: float, ctl_pitch: float, ctl_yaw: float) -> Vector2:
	## Eyes view: the camera's (pitch, yaw). Follows the rat's facing (smoothed,
	## so network updates don't judder); the mouse or right stick (the change in
	## the controller's own pitch / yaw) turns the head up to EYES_TURN off it.
	if _last == Vector2.INF:
		eyes_yaw = rat_yaw
		look_yaw = 0.0
		look_pitch = EYES_PITCH
		_look_idle = EYES_SETTLE
	else:
		eyes_yaw = lerp_angle(eyes_yaw, rat_yaw, 1.0 - exp(-12.0 * delta))
		var turn := Vector2(ctl_pitch, ctl_yaw) - _last
		if not turn.is_zero_approx():
			look_pitch = clampf(look_pitch + turn.x, -1.4, 1.4)
			look_yaw = clampf(look_yaw + wrapf(turn.y, -PI, PI), -EYES_TURN, EYES_TURN)
			_look_idle = 0.0
		else:
			_look_idle += delta
			if _look_idle > EYES_SETTLE:
				var k := 1.0 - exp(-3.0 * delta)
				look_yaw = lerpf(look_yaw, 0.0, k)
				look_pitch = lerpf(look_pitch, EYES_PITCH, k)
	_last = Vector2(ctl_pitch, ctl_yaw)
	return Vector2(look_pitch, eyes_yaw + look_yaw)
