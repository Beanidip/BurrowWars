class_name CommsInput
extends RefCounted
## The comms keys for the player's rat: Squeak Ping and emotes.
##
##  * Squeak Ping (MMB / Z, controller Y): a tap pings what's under the
##    crosshair (Pings.quick); held past INPUT_WHEEL_HOLD_S it opens the
##    6-slice ping wheel, and letting go picks the slice under the stick or
##    mouse (or nothing, inside RADIAL_DEADZONE). RB while the wheel is open
##    flips it to the Emote Wheel and back.
##  * Emotes (H): a tap plays the last emote again, a hold opens the emote
##    wheel.
## While a wheel is open the mouse and sticks pick a slice instead of
## turning the camera or moving the rat.

const WHEEL_PX := 90.0   # the mouse travel that reaches a wheel's rim

var pc: PlayerController
var wheel := ""                 # "", "ping" or "emote": the wheel on screen
var wheel_dir := Vector2.ZERO   # the pick direction, -1..1 each way (screen space, y down)
var last_emote := "cheer"
var _down := ""                 # the comms action being held ("comms_ping" / "emote_wheel")
var _down_t := 0.0


func _init(p_pc: PlayerController) -> void:
	pc = p_pc


func items() -> Array:
	return Pings.WHEEL if wheel == "ping" else Match.EMOTES


func pick() -> int:
	## The slice under the stick or mouse, -1 inside the dead zone. Slices go
	## clockwise from the top, the first centred straight up.
	return slice_at(wheel_dir, items().size())


static func slice_at(dir: Vector2, n: int) -> int:
	if dir.length() < Config.RADIAL_DEADZONE or n <= 0:
		return -1
	var ang := fposmod(atan2(dir.x, -dir.y), TAU)   # 0 = up, growing clockwise
	return int(round(ang / (TAU / n))) % n


func slice_ok(i: int) -> bool:
	## Whether a slice can be picked now (cheese in paw: only Cheer and Taunt).
	if wheel != "emote" or i < 0:
		return i >= 0
	return pc.m.emote_ok(pc.rat, String(Match.EMOTES[i]))


func press(action: String) -> void:
	_down = action
	_down_t = 0.0


func release(action: String) -> void:
	if action != _down:
		return
	_down = ""
	if wheel != "":
		var i := pick()
		var kind := wheel
		var list := items()
		close()
		if i >= 0 and slice_ok(i):
			if kind == "ping":
				wheel_ping(String(list[i]))
			else:
				emote(String(list[i]))
		return
	# a tap
	if action == "comms_ping":
		quick_ping()
	else:
		emote(last_emote)


func step(dt: float) -> void:
	## Called every frame: a held key opens its wheel; the left stick picks.
	if _down != "":
		if not Input.is_action_pressed(_down):
			release(_down)   # (the release went to a menu or got lost)
		else:
			_down_t += dt
			if wheel == "" and _down_t >= Config.INPUT_WHEEL_HOLD_S:
				open("ping" if _down == "comms_ping" else "emote")
	if wheel != "" and Inputs.pad_active:
		var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		var s := stick if stick.length() >= look.length() else look
		if s.length() > 0.2:
			wheel_dir = s


func open(kind: String) -> void:
	wheel = kind
	wheel_dir = Vector2.ZERO


func close() -> void:
	wheel = ""
	wheel_dir = Vector2.ZERO


func let_go() -> void:
	## A menu took over: what was held, or half picked, does nothing.
	_down = ""
	close()


func flip() -> void:
	## RB with a wheel open: pings <-> emotes.
	if wheel != "":
		wheel = "emote" if wheel == "ping" else "ping"
		wheel_dir = Vector2.ZERO


func mouse(rel: Vector2) -> void:
	wheel_dir = (wheel_dir + rel / WHEEL_PX).limit_length(1.0)


func quick_ping() -> void:
	var t := pc.m.pings.quick(pc.rat, pc.eye_point(), pc.forward())
	pc.say_ping(pc.m.pings.send(pc.rat, String(t["kind"]), t["pos"], int(t["follow"])))


func wheel_ping(kind: String) -> void:
	var t := pc.m.pings.wheel_target(pc.rat, kind, pc.eye_point(), pc.forward())
	pc.say_ping(pc.m.pings.send(pc.rat, kind, t["pos"], int(t["follow"])))


func emote(kind: String) -> void:
	if pc.m.emote(pc.rat, kind):
		last_emote = kind
	elif not pc.m.emote_ok(pc.rat, kind):
		pc.say_ping("Paws full: only Cheer and Taunt with cheese" if pc.rat.carried > 0 else "Can't emote right now")
