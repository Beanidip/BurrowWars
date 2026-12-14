class_name TouchControls
extends Control
## On-screen controls for phones and tablets (docs/MOBILE.md). Everything they
## do goes through the game's own input actions (Inputs.KEYS / PAD), so the
## PlayerController, the HUD prompts and every menu work exactly as they do
## with a keyboard or a controller:
## - left side: a floating stick (it appears where the thumb lands) presses
##   move_* with the tilt as the strength;
## - right side: a drag anywhere turns the camera (Inputs.add_touch_look), and
##   so does a drag that starts on DIG or PLACE (aim while you work);
## - a thumb cluster of paper buttons bottom right, a row of small ones top
##   left, and a tap on a HUD pocket card picks that pocket (again: flips it).
## Multi-touch: each finger is tracked on its own. Drawn as cream paper discs
## with ink labels (the Office-Supply look); nothing blinks.

const STICK_ZONE := 0.42       # the left share of the screen that starts the stick
const STICK_R := 74.0          # how far the knob travels (logical px)
const KNOB_R := 32.0
const DEAD := 0.12             # stick dead zone (share of STICK_R)
const HIT_SLOP := 1.18         # a button's touch area is this much bigger than its disc
const SPRINT_PUSH := 0.92      # the stick pushed this far forward (to the rim) sprints

## id, actions pressed, label, corner (br = bottom right, tl = top left,
## bc = bottom centre), centre offset from that corner, radius, drag looks /
## drives a wheel. Every controller button has one (test_touch_controls checks
## Inputs.PAD against this list). The bottom-right ones sit above the HUD's
## context card, the PREV / NEXT pocket buttons beside the pocket row.
const BUTTONS := [
	["dig", ["dig"], "DIG", "br", Vector2(-112, -180), 60.0, "look"],
	["jump", ["jump"], "JUMP", "br", Vector2(-272, -168), 46.0, ""],
	["place", ["place"], "PLACE", "br", Vector2(-196, -305), 44.0, "look"],
	["dash", ["dash", "descend"], "DASH", "br", Vector2(-72, -330), 38.0, ""],
	["gear", ["gear"], "GEAR", "br", Vector2(-402, -150), 30.0, ""],
	["use", ["interact"], "USE", "br", Vector2(-398, -258), 30.0, ""],
	["skill", ["quick_ability_1"], "SKILL", "br", Vector2(-318, -390), 30.0, ""],
	["skill2", ["quick_ability_2"], "SKILL 2", "br", Vector2(-178, -440), 30.0, ""],
	["menu", ["pause"], "MENU", "tl", Vector2(46, 42), 28.0, ""],
	["shop", ["workshop"], "SHOP", "tl", Vector2(112, 42), 28.0, ""],
	["pack", ["inventory"], "PACK", "tl", Vector2(178, 42), 28.0, ""],
	["ping", ["comms_ping", "tool_config"], "PING", "tl", Vector2(244, 42), 28.0, "wheel"],
	["drop", ["drop_cheese"], "DROP", "tl", Vector2(310, 42), 28.0, ""],
	["cam", ["camera_toggle"], "CAM", "tl", Vector2(376, 42), 28.0, ""],
	["emote", ["emote_wheel"], "EMOTE", "tl", Vector2(46, 108), 28.0, "wheel"],
	["paths", ["gizmo_paths"], "PATHS", "tl", Vector2(112, 108), 28.0, ""],
	["start", ["start_match"], "START", "tl", Vector2(196, 112), 34.0, ""],
	["prev", ["pocket_prev"], "PREV", "bc", Vector2(-262, -62), 26.0, ""],
	["next", ["pocket_next"], "NEXT", "bc", Vector2(262, -62), 26.0, ""],
	["flip_prev", ["pocket_flip_prev"], "<", "bc", Vector2(-262, -124), 24.0, ""],
	["flip_next", ["pocket_flip_next"], ">", "bc", Vector2(262, -124), 24.0, ""],
]

var hud: Hud
var _fingers: Dictionary = {}  # touch index -> {kind: "stick" | "look" | "button", id, origin}
var _stick := Vector2.ZERO     # -1..1 each way
var _stick_origin := Vector2.ZERO
var _down: Dictionary = {}     # button id -> true while a finger holds it


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # (fingers are read in _input, so several at once work)
	visibility_changed.connect(func() -> void:
		if not visible:
			release_all())


func button_center(b: Array) -> Vector2:
	var off: Vector2 = b[4]
	var inset := safe_inset()
	match String(b[3]):
		"br": return Vector2(size.x - inset.z, size.y - inset.w) + off
		"bc": return Vector2((size.x + inset.x - inset.z) * 0.5, size.y - inset.w) + off
		_: return Vector2(inset.x, inset.y) + off


func stick_home() -> Vector2:
	## Where the stick's resting ring is drawn: over the class ID card.
	return Vector2(safe_inset().x + 160.0, size.y - safe_inset().w - 215.0)


func safe_inset() -> Vector4:
	## The phone's notch and rounded corners (left, top, right, bottom), in
	## this control's pixels: buttons stay inside the safe area.
	if not Config.is_mobile():
		return Vector4.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var k := size / Vector2(win)
	return Vector4(safe.position.x * k.x, safe.position.y * k.y,
		(win.x - safe.end.x) * k.x, (win.y - safe.end.y) * k.y)


func shown(b: Array) -> bool:
	## START only in the lobby, for whoever runs it.
	if String(b[0]) == "start":
		return hud != null and hud.m != null and hud.m.lobby and not hud.m.replica
	return true


func button_at(p: Vector2) -> Array:
	for b: Array in BUTTONS:
		if shown(b) and p.distance_to(button_center(b)) <= float(b[5]) * HIT_SLOP:
			return b
	return []


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if touch_down(t.index, t.position):
				get_viewport().set_input_as_handled()
		elif _fingers.has(t.index):
			touch_up(t.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _fingers.has(d.index):
			touch_drag(d.index, d.position, d.relative)
			get_viewport().set_input_as_handled()


func touch_down(index: int, p: Vector2) -> bool:
	## A finger landed. Returns whether the controls took it.
	var b := button_at(p)
	if not b.is_empty():
		_fingers[index] = {"kind": "button", "id": b[0], "b": b}
		_down[b[0]] = true
		for action: String in b[1]:
			_press(action, true)
		queue_redraw()
		return true
	var pk := hud.pocket_at(p) if hud != null else ""
	if pk != "":
		_tap(pk)   # (a pocket already in hand: the controller flips it)
		return true
	if p.x < size.x * STICK_ZONE and p.y > size.y * 0.3 and not _has_kind("stick"):
		_fingers[index] = {"kind": "stick"}
		_stick_origin = p
		_stick = Vector2.ZERO
		queue_redraw()
		return true
	if p.x >= size.x * STICK_ZONE:
		_fingers[index] = {"kind": "look"}
		return true
	return false


func touch_drag(index: int, p: Vector2, rel: Vector2) -> void:
	var f: Dictionary = _fingers[index]
	match String(f["kind"]):
		"stick":
			var v := (p - _stick_origin) / STICK_R
			_stick = v.limit_length(1.0)
			_apply_stick()
			queue_redraw()
		"look":
			Inputs.add_touch_look(rel)
		"button":
			var b: Array = f["b"]
			if String(b[6]) == "look":
				Inputs.add_touch_look(rel)
			elif String(b[6]) == "wheel" and hud != null and hud.ctl != null and hud.ctl.comms.wheel != "":
				hud.ctl.comms.mouse(rel)   # (held PING: the ping wheel opens; the drag picks a slice)


func touch_up(index: int) -> void:
	var f: Dictionary = _fingers[index]
	_fingers.erase(index)
	match String(f["kind"]):
		"stick":
			_stick = Vector2.ZERO
			_apply_stick()
		"button":
			var b: Array = f["b"]
			if not _held_by_other(String(b[0])):
				_down.erase(b[0])
				for action: String in b[1]:
					_press(action, false)
	queue_redraw()


func release_all() -> void:
	## Let go of everything (the controls hid: a menu opened, the match ended).
	for index: int in _fingers.keys():
		touch_up(index)
	_fingers.clear()
	_down.clear()
	_stick = Vector2.ZERO
	_apply_stick()


func stick() -> Vector2:
	return _stick


static func sprinting(move: Vector2) -> bool:
	## On a phone you sprint by pushing the stick all the way forward (to the
	## rim of its ring), and only then; ease off and you walk. (move: the
	## move vector, -y forward.)
	return move.y <= -SPRINT_PUSH


func held(id: String) -> bool:
	return _down.has(id)


func _has_kind(kind: String) -> bool:
	for f: Dictionary in _fingers.values():
		if String(f["kind"]) == kind:
			return true
	return false


func _held_by_other(id: String) -> bool:
	var n := 0
	for f: Dictionary in _fingers.values():
		if String(f["kind"]) == "button" and String(f["id"]) == id:
			n += 1
	return n > 0


func _apply_stick() -> void:
	var v := _stick if _stick.length() > DEAD else Vector2.ZERO
	_axis("move_left", "move_right", v.x)
	_axis("move_forward", "move_back", v.y)


func _axis(neg: String, pos: String, x: float) -> void:
	if x < 0.0:
		Input.action_press(neg, -x)
		Input.action_release(pos)
	elif x > 0.0:
		Input.action_press(pos, x)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _press(action: String, on: bool) -> void:
	## An action press or release, as a real event: polled reads
	## (Input.is_action_pressed) and event handlers both see it.
	if action == "dash" and on and _climbing():
		return   # (on a ladder, in water or flying the button goes down, like a controller's B)
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = on
	ev.strength = 1.0 if on else 0.0
	Input.parse_input_event(ev)


func _tap(action: String) -> void:
	_press(action, true)
	_press(action, false)


func _climbing() -> bool:
	var r: Rat = hud.rat if hud != null else null
	return r != null and (r.on_ladder or r.in_water or r.flying)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var font := get_theme_default_font()
	for b: Array in BUTTONS:
		if not shown(b):
			continue
		var c := button_center(b)
		var r := float(b[5])
		var on := _down.has(b[0])
		draw_circle(c + Vector2(2, 3), r, Color(0, 0, 0, 0.18))   # (a soft drop shadow: paper lifted off the screen)
		draw_circle(c, r, Color(UiKit.STICKY, 0.92) if on else Color(UiKit.CREAM, 0.62))
		draw_arc(c, r, 0.0, TAU, 40, Color(UiKit.INK, 0.85), 2.5, true)
		var label := String(b[2])
		var fs := 15 if r < 34.0 else (19 if r < 50.0 else 22)
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		while w > r * 1.6 and fs > 10:   # (a long word on a small disc: smaller type, never past the rim)
			fs -= 1
			w = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, c + Vector2(-w * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, UiKit.INK)
	if _has_kind("stick"):
		draw_circle(_stick_origin, STICK_R, Color(UiKit.CREAM, 0.28))
		draw_arc(_stick_origin, STICK_R, 0.0, TAU, 48, Color(UiKit.INK, 0.6), 2.0, true)
		var k := _stick_origin + _stick * STICK_R
		draw_circle(k, KNOB_R, Color(UiKit.STICKY, 0.92) if sprinting(_stick) else Color(UiKit.CREAM, 0.85))   # (yellow knob: sprinting)
		draw_arc(k, KNOB_R, 0.0, TAU, 32, UiKit.INK, 2.5, true)
	else:
		# where the stick lives: a faint ring, so a new player knows
		var home := stick_home()
		draw_arc(home, STICK_R, 0.0, TAU, 48, Color(UiKit.INK, 0.25), 2.0, true)
		draw_circle(home, KNOB_R, Color(UiKit.CREAM, 0.35))
