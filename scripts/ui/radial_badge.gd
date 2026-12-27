class_name RadialBadge
extends Control
## A round HUD badge (the class ability, the worn gear): an icon on a round
## cardboard coaster with stitched edges, its key on a cream key cap under it,
## and while it recharges a dark ink clock-wipe over the coaster with the
## seconds left in bold. A gold ring while it's on (a raised shield, an open
## glider, bubble shoes on). An optional small satellite coaster at the lower
## right shows a second ability the same way.

const C_DISC := UiKit.KRAFT
const C_RIM := Color("7a5a36")
const C_WIPE := Color(0.14, 0.11, 0.08, 0.62)
const C_GLOW := UiKit.GOLD

static var _coaster: Texture2D

var icon: Texture2D
var key := ""            # the key / button that fires it
var frac := 0.0          # cooldown left, 0..1 (0 = ready)
var secs := 0.0          # seconds left (shown while frac > 0)
var glow := false
var dim := false         # nothing to use (no gear worn, no ability)
var caption := ""        # a word under the disc when there's no icon ("No gear")
var count := ""          # a small count at the lower left (mushrooms left)
## the satellite: a second ability, or null
var sat_icon: Texture2D
var sat_key := ""
var sat_frac := 0.0
var sat_secs := 0.0
var radius := 32.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radius * 2.0 + 30.0, radius * 2.0 + 22.0)


func set_state(p_icon: Texture2D, p_key: String, p_frac: float, p_secs: float, p_glow: bool, p_dim: bool,
		p_caption := "", p_count := "") -> void:
	## Only a change redraws.
	var sig := [p_icon, p_key, snappedf(p_frac, 0.01), ceilf(p_secs * 10.0), p_glow, p_dim, p_caption, p_count]
	if get_meta("sig", []) == sig:
		return
	set_meta("sig", sig)
	icon = p_icon
	texture_filter = Icons.filter(icon)
	key = p_key
	frac = p_frac
	secs = p_secs
	glow = p_glow
	dim = p_dim
	caption = p_caption
	count = p_count
	queue_redraw()


func set_satellite(p_icon: Texture2D, p_key: String, p_frac: float, p_secs: float) -> void:
	var sig := [p_icon, p_key, snappedf(p_frac, 0.01), ceilf(p_secs * 10.0)]
	if get_meta("sat", []) == sig:
		return
	set_meta("sat", sig)
	sat_icon = p_icon
	sat_key = p_key
	sat_frac = p_frac
	sat_secs = p_secs
	queue_redraw()


static func seconds_text(s: float) -> String:
	## "3.2s" under ten seconds, "12s" above.
	return ("%.1fs" % s) if s < 10.0 else ("%ds" % ceili(s))


func _disc(c: Vector2, r: float, tex: Texture2D, f: float, s: float, lit: bool, faded: bool, font_px: int) -> void:
	if lit:
		for i in 4:
			draw_circle(c, r + 8.0 - i * 1.5, Color(C_GLOW, 0.10 + i * 0.06))
	if _coaster == null:
		_coaster = UiKit.tex("coaster.png")
	if _coaster != null:
		# the coaster art has a little shadow round it: drawn a touch larger than the disc
		var e := r * 1.12
		draw_texture_rect(_coaster, Rect2(c - Vector2(e, e), Vector2(e, e) * 2.0), false, Color(0.7, 0.68, 0.64) if faded else Color.WHITE)
	else:
		draw_circle(c, r + 3.0, C_RIM)
		draw_circle(c, r, C_DISC if not faded else C_DISC.darkened(0.3))
	if tex != null:
		var side := r * 1.25
		draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false,
			Color(1, 1, 1, 0.35) if faded else Color.WHITE)
	if f > 0.0:
		# the clock wipe: what's left of the cooldown, dark, running clockwise from 12
		var pts := PackedVector2Array([c])
		var n := maxi(3, ceili(48.0 * f))
		for i in n + 1:
			var a := -PI / 2.0 + TAU * f * float(i) / float(n)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, C_WIPE)
		var font := UiKit.display_font()
		var txt := seconds_text(s)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
		draw_string_outline(font, c + Vector2(-w * 0.5, font_px * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, 5, UiKit.INK)
		draw_string(font, c + Vector2(-w * 0.5, font_px * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, Color.WHITE)
	if lit:
		draw_arc(c, r + 1.5, 0.0, TAU, 48, C_GLOW, 2.5, true)


func _draw() -> void:
	var font := UiKit.display_font()
	var c := Vector2(size.x * 0.5, radius + 6.0)
	_disc(c, radius, icon, frac, secs, glow, dim, 20)
	if caption != "" and icon == null:
		var cw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-cw * 0.5, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.INK)
	if count != "":
		draw_string_outline(font, c + Vector2(-radius - 2, radius), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, UiKit.CREAM)
		draw_string(font, c + Vector2(-radius - 2, radius), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.INK)
	if sat_icon != null:
		var sc := c + Vector2(radius * 0.95, radius * 0.75)
		_disc(sc, radius * 0.42, sat_icon, sat_frac, sat_secs, false, false, 11)
		if sat_key != "":
			var sp := sc + Vector2(radius * 0.42 + 4.0, 4.0)
			var sg := UiKit.glyph(sat_key)
			if sg != null:
				draw_texture_rect(sg, Rect2(sp + Vector2(0, -12), Vector2(14, 14)), false)
			else:
				draw_string_outline(font, sp, sat_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, UiKit.CREAM)
				draw_string(font, sp, sat_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.INK)
	# the key, in a little cap under the disc (a D-pad arm drawn, not spelled
	# out, so the cap is the same size on a controller as on a keyboard)
	if key != "":
		var g := UiKit.glyph(key)
		var kw := 16.0 if g != null else font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var kr := Rect2(Vector2(c.x - kw * 0.5 - 6.0, c.y + radius + 2.0), Vector2(kw + 12.0, 18.0))
		draw_style_box(UiKit.paper("keycap", 0, 0), kr)
		if g != null:
			draw_texture_rect(g, Rect2(kr.position + Vector2(6.0, 1.0), Vector2(16, 16)), false)
		else:
			draw_string(font, Vector2(kr.position.x + 6.0, kr.position.y + 14.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.INK)
