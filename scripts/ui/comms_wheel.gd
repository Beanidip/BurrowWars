class_name CommsWheel
extends Control
## The radial wheel for Squeak Ping and emotes, drawn round the crosshair
## while the ping key (or H) is held: six cut-paper slices clockwise from the
## top (five for emotes), the one under the stick or mouse lifted and lit.
## A pill underneath says how to use it ("[RB] Switch to Emotes | Left Stick
## to Pick" on a controller).

const R_OUT := 118.0
const R_IN := 34.0
const C_SLICE := Color(UiKit.CREAM, 0.96)         # cream index card
const C_EDGE := UiKit.INK
const C_PICK := Color(UiKit.STICKY, 0.99)         # the slice under the stick: a yellow Post-it
const C_OFF := Color(UiKit.KRAFT, 0.8)
const EMOTE_NAMES := {"cheer": "Cheer", "dance": "Dance", "taunt": "Taunt", "flop": "Flop", "flip": "Flip"}

var kind := ""            # "ping" / "emote"
var list: Array = []
var pick := -1
var ok: Array[bool] = []
var hint := ""
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS   # (pixel icons crisp, the pictures of models shrunk)


func sync(comms: CommsInput) -> void:
	var on := comms != null and comms.wheel != ""
	visible = on
	if not on:
		return
	var n_kind := comms.wheel
	var n_pick := comms.pick()
	var n_ok: Array[bool] = []
	for i in comms.items().size():
		n_ok.append(comms.slice_ok(i))
	var n_hint := pad_hint(n_kind) if Inputs.using_pad else "Move the mouse to pick - let go to send"
	if n_kind != kind or n_pick != pick or n_ok != ok or n_hint != hint:
		kind = n_kind
		list = comms.items()
		pick = n_pick
		ok = n_ok
		hint = n_hint
		queue_redraw()


static func pad_hint(k: String) -> String:
	var rb := Inputs.pad_name("pocket_next")
	return "[%s] Switch to %s  |  Left Stick to Pick" % [rb if rb != "" else "RB", "Emotes" if k == "ping" else "Pings"]


static func slice_name(k: String, id: String) -> String:
	return String(Pings.WHEEL_NAMES.get(id, id)) if k == "ping" else String(EMOTE_NAMES.get(id, id.capitalize()))


func _draw() -> void:
	if list.is_empty():
		return
	if _font == null:
		_font = get_theme_default_font()
	var n := list.size()
	var step := TAU / n
	for i in n:
		# angle 0 = up, clockwise; Godot's draw angles start at +x, so shift by -90 degrees
		var mid := -PI * 0.5 + step * i
		var lift := 8.0 if i == pick else 0.0
		var off := Vector2(cos(mid), sin(mid)) * lift
		var a0 := mid - step * 0.5 + 0.03
		var a1 := mid + step * 0.5 - 0.03
		var pts := PackedVector2Array()
		for j in 13:
			var a := lerpf(a0, a1, j / 12.0)
			pts.append(off + Vector2(cos(a), sin(a)) * R_OUT)
		for j in 13:
			var a := lerpf(a1, a0, j / 12.0)
			pts.append(off + Vector2(cos(a), sin(a)) * R_IN)
		var col := C_PICK if i == pick and ok[i] else (C_SLICE if ok[i] else C_OFF)
		# a drop shadow first (paper on the table), then the slice and its edge
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(3, 4))
		draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
		draw_colored_polygon(pts, col)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, C_EDGE, 2.0, true)
		# the icon and the name
		var id := String(list[i])
		var c := off + Vector2(cos(mid), sin(mid)) * (R_IN + R_OUT) * 0.5
		var tex: Texture2D = Icons.tex(String(Pings.ICON.get(id, ""))) if kind == "ping" else null
		var ty := c.y + 4.0
		if tex != null:
			draw_texture_rect(tex, Rect2(c + Vector2(-13, -24), Vector2(26, 26)), false, Color.WHITE if ok[i] else Color(1, 1, 1, 0.5))
			ty = c.y + 18.0
		var label := slice_name(kind, id)
		var fs := 14
		var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, Vector2(c.x - w * 0.5, ty), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C_EDGE)
	# the middle: what this wheel is
	draw_circle(Vector2.ZERO, R_IN - 6.0, Color(UiKit.KRAFT, 0.95))
	draw_arc(Vector2.ZERO, R_IN - 6.0, 0.0, TAU, 32, UiKit.INK, 1.5, true)
	var mid_t := "PING" if kind == "ping" else "EMOTE"
	var mw := _font.get_string_size(mid_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(_font, Vector2(-mw * 0.5, 5), mid_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.INK)
	# the how-to pill
	var hw := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var pill := Rect2(Vector2(-hw * 0.5 - 12, R_OUT + 22), Vector2(hw + 24, 26))
	draw_style_box(UiKit.box(UiKit.CREAM, UiKit.INK_MUTED, 6, 1, 4), pill)
	draw_string(_font, Vector2(-hw * 0.5, R_OUT + 40), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.INK)
