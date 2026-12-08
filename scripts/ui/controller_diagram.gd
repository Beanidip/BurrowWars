class_name ControllerDiagram
extends Control
## Esc > Controls > Controller Layout: a cut-paper controller on a cutting
## mat, every button labelled with what it does, leader lines to the button.
## The button names come from the live bindings (Inputs.pad_name), so a
## remap shows here at once, in Xbox or PlayStation names as the pad is.

const SIZE := Vector2(860, 470)
const C_MAT := Color(0.80, 0.66, 0.47)        # kraft
const C_GRID := Color(0.70, 0.56, 0.38, 0.55)
const C_PAD := Color(0.95, 0.92, 0.84)        # the card controller
const C_PAD_EDGE := Color(0.55, 0.45, 0.32)
const C_DARK := Color(0.22, 0.18, 0.15)
const C_TAG := Color(0.98, 0.95, 0.88)
const C_INK := Color(0.18, 0.13, 0.09)
const C_LINE := Color(0.32, 0.24, 0.16, 0.9)
const FACE := {"y": Color(0.95, 0.78, 0.2), "x": Color(0.25, 0.5, 0.9), "b": Color(0.85, 0.25, 0.22), "a": Color(0.3, 0.7, 0.3)}

## [action, what it does, anchor on the controller (in SIZE space)]
const LEFT := [
	["place", "Place / Throw / Grab", Vector2(300, 124)],
	["pocket_prev", "Prev Pocket", Vector2(305, 141)],
	["workshop", "Workshop", Vector2(386, 190)],
	["move_forward", "Move / Auto-Sprint", Vector2(316, 196)],
	["drop_cheese", "Drop / Pass Cheese", Vector2(316, 214)],
	["quick_ability_1", "Ability 1", Vector2(365, 252)],
	["pocket_flip_prev", "Flip Item in Pocket", Vector2(352, 270)],
	["quick_ability_2", "Ability 2", Vector2(365, 290)],
]
const RIGHT := [
	["pause", "Pause", Vector2(474, 190)],
	["dig", "Dig / Bonk / Fire", Vector2(560, 124)],
	["pocket_next", "Next Pocket", Vector2(555, 141)],
	["comms_ping", "Tap: Ping  |  Hold: Wheel", Vector2(522, 166)],
	["dash", "Dash  |  Hold: Dive", Vector2(550, 194)],
	["interact", "Use Gear / Machine", Vector2(494, 194)],
	["jump", "Jump", Vector2(522, 222)],
	["look_left", "Look / Aim", Vector2(494, 270)],
	["camera_toggle", "1st / 3rd Person", Vector2(494, 286)],
]
const ROW_Y0 := 92.0
const ROW_H := 42.0

var _font: Font


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Inputs.device_changed.connect(func(_pad: bool) -> void: queue_redraw())


static func button_label(action: String) -> String:
	## "[LT]", "[Y]", "[D-Pad Left / Right]" - from the live bindings.
	if action == "pocket_flip_prev":
		var a := Inputs.pad_name("pocket_flip_prev")
		var b := Inputs.pad_name("pocket_flip_next")
		if a.begins_with("D-pad ") and b.begins_with("D-pad "):
			b = b.trim_prefix("D-pad ")   # ("[D-pad Left / Right]")
		return "[%s / %s]" % [a, b]
	if action == "move_forward":
		return "[Left Stick]"
	if action == "look_left":
		return "[Right Stick]"
	var n := Inputs.pad_name(action)
	if action == "drop_cheese" and n != "":
		return "[%s Hold]" % n
	return "[%s]" % n if n != "" else "[-]"


static func entries() -> Array:
	## Every labelled line: [side, "[button] what it does"].
	var out := []
	for e: Array in LEFT:
		out.append(["left", "%s %s" % [button_label(e[0]), e[1]]])
	for e: Array in RIGHT:
		out.append(["right", "%s %s" % [button_label(e[0]), e[1]]])
	return out


func _draw() -> void:
	if _font == null:
		_font = get_theme_default_font()
	# the cutting mat
	draw_rect(Rect2(Vector2.ZERO, SIZE), C_MAT)
	for x in range(0, int(SIZE.x), 24):
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), C_GRID, 1.0)
	for y in range(0, int(SIZE.y), 24):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), C_GRID, 1.0)
	_text("CONTROLLER LAYOUT", Vector2(SIZE.x * 0.5, 40), 26, C_INK, true)
	_text("LEFT SIDE", Vector2(120, 72), 15, C_PAD_EDGE, true)
	_text("RIGHT SIDE", Vector2(SIZE.x - 120, 72), 15, C_PAD_EDGE, true)
	_controller()
	# the tags and their leader lines
	for i in LEFT.size():
		var e: Array = LEFT[i]
		var y := ROW_Y0 + ROW_H * i
		var label := "%s %s" % [button_label(e[0]), e[1]]
		var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
		var tag := Rect2(Vector2(250 - w, y - 13), Vector2(w, 26))
		_leader(Vector2(tag.end.x, y), e[2])
		_tag(tag, label)
	for i in RIGHT.size():
		var e: Array = RIGHT[i]
		var y := ROW_Y0 + ROW_H * i * 0.92
		var label := "%s %s" % [button_label(e[0]), e[1]]
		var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
		var tag := Rect2(Vector2(SIZE.x - 250, y - 13), Vector2(w, 26))
		_leader(Vector2(tag.position.x, y), e[2])
		_tag(tag, label)


func _controller() -> void:
	## A card controller: body, grips, sticks, D-pad, face buttons, bumpers.
	var c := Vector2(430, 215)
	var body := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var p := Vector2(cos(a) * 150.0, sin(a) * 78.0)
		if p.y > 0.0:
			p.y += absf(p.x) * 0.45   # (the grips hang down at the sides)
			p.x *= 1.0 - 0.18 * (p.y / 140.0)
		body.append(c + p)
	var shadow := PackedVector2Array()
	for p in body:
		shadow.append(p + Vector2(5, 7))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.25))
	# bumpers and triggers behind the body
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(c + Vector2(s * 112.0 - 28.0, -98.0), Vector2(56, 22)), C_DARK)
		draw_rect(Rect2(c + Vector2(s * 112.0 - 34.0, -82.0), Vector2(68, 14)), C_PAD_EDGE)
	draw_colored_polygon(body, C_PAD)
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, C_PAD_EDGE, 3.0, true)
	# sticks
	for p: Vector2 in [c + Vector2(-112, -18), c + Vector2(64, 55)]:
		draw_circle(p, 26.0, C_PAD_EDGE)
		draw_circle(p, 19.0, C_DARK)
		draw_circle(p, 12.0, C_DARK.lightened(0.15))
	# D-pad
	var d := c + Vector2(-64, 55)
	draw_rect(Rect2(d + Vector2(-9, -26), Vector2(18, 52)), C_DARK)
	draw_rect(Rect2(d + Vector2(-26, -9), Vector2(52, 18)), C_DARK)
	# face buttons
	var f := c + Vector2(92, -22)
	for k: String in FACE:
		var off: Vector2 = {"y": Vector2(0, -26), "x": Vector2(-26, 0), "b": Vector2(26, 0), "a": Vector2(0, 26)}[k]
		draw_circle(f + off, 12.0, FACE[k])
		draw_arc(f + off, 12.0, 0.0, TAU, 20, C_DARK, 1.5, true)
		_text(face_name(k), f + off + Vector2(0, 5), 13, Color.WHITE, true)
	# view / start
	draw_circle(c + Vector2(-44, -25), 8.0, C_PAD_EDGE)
	draw_circle(c + Vector2(44, -25), 8.0, C_PAD_EDGE)


static func face_name(k: String) -> String:
	var b: int = {"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y}[k]
	var n := Inputs.button_name(b)
	return n.substr(0, 1) if n.length() > 1 and Inputs.glyph_mode() != "playstation" else n.substr(0, 2)


func _leader(from: Vector2, to: Vector2) -> void:
	var mid := Vector2(lerpf(from.x, to.x, 0.55), from.y)
	draw_polyline(PackedVector2Array([from, mid, to]), C_LINE, 1.6, true)
	draw_circle(to, 3.0, C_LINE)


func _tag(r: Rect2, label: String) -> void:
	## A taped paper tag.
	draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.2))
	draw_rect(r, C_TAG)
	draw_rect(r, C_PAD_EDGE, false, 1.0)
	draw_circle(r.position + Vector2(5, 5), 1.6, C_PAD_EDGE)
	draw_circle(r.end - Vector2(5, 5), 1.6, C_PAD_EDGE)
	draw_string(_font, r.position + Vector2(9, 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, C_INK)


func _text(t: String, at: Vector2, fs: int, col: Color, centre := false) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(_font, Vector2(at.x - (w * 0.5 if centre else 0.0), at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
