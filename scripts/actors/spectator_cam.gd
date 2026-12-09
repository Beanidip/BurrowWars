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
##  - "free": flies anywhere. WASD / left stick to move, Space / A up,
##    Ctrl / B down, Shift / L3 fast, the mouse wheel sets the speed. Offline,
##    for the host, and for admins only (online it would show you the whole
##    map). For trailers and screenshots, F1 hides the HUD.

const SPEEDS := [2.0, 4.0, 8.0, 16.0, 32.0]   # blocks per second, mouse wheel
const FAST := 3.0                             # Shift / L3
const FOLLOW_DIST := 4.5                      # blocks behind the rat
const MARGIN := 24.0                          # how far outside the map the free camera may go

var mode := ""           # "" (playing), "follow" or "free"
var target := -1         # follow: the rat's id
var pos := Vector3.ZERO  # free: where the camera is
var speed_i := 2         # free: index into SPEEDS
var auto := false        # came on by itself (knocked out): goes again by itself


func active() -> bool:
	return mode != ""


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
