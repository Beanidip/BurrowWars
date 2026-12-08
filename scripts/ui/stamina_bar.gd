class_name StaminaBar
extends Control
## The stamina bar: a slim horizontal bar at the bottom centre, just above
## the pockets (the middle of the screen stays clear but for the crosshair).
## A kraft groove filling orange (#E88B28); pink (#F06EAA, with little
## mushroom dots) on a mushroom boost. Full, it fades away over
## Config.STAMINA_FADE_S; spent, it is back at once - so it is only on screen
## while it matters. It keeps its room either way, so nothing below it moves.

const C_TRACK := Color("8f7556")
const C_EDGE := Color(0.14, 0.1, 0.07, 0.75)
const C_FILL := UiKit.STAMINA
const C_BOOST := UiKit.BOOST
const SIZE := Vector2(280, 14)

var frac := 1.0       # stamina left, 0..1
var boost := false
var alpha := 0.0      # what's drawn (faded)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modulate.a = 0.0


func update(stamina: float, max_stamina: float, p_boost: bool, dt: float) -> void:
	var f := clampf(stamina / maxf(max_stamina, 1.0), 0.0, 1.0)
	var target := 0.0 if f >= 0.999 else 1.0
	# fading out is gentle (STAMINA_FADE_S), fading in is near instant
	var rate := 1.0 / maxf(Config.STAMINA_FADE_S, 0.01) if target < alpha else 12.0
	alpha = move_toward(alpha, target, rate * dt)
	modulate.a = alpha
	if not is_equal_approx(f, frac) or p_boost != boost:
		frac = f
		boost = p_boost
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var rad := size.y * 0.5
	# a soft shadow, the groove, then the fill from the left
	draw_style_box(UiKit.box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), int(rad), 0, 0), r.grow(1.5).grow_side(SIDE_BOTTOM, 1.5))
	draw_style_box(UiKit.box(C_TRACK, C_EDGE, int(rad), 2, 0), r)
	if frac > 0.0:
		var w := maxf(size.y, (size.x - 4.0) * frac)
		var col := C_BOOST if boost else C_FILL
		draw_style_box(UiKit.box(col, col.darkened(0.25), int(rad - 2.0), 1, 0), Rect2(Vector2(2, 2), Vector2(w, size.y - 4.0)))
		# a paper sheen along the top
		draw_line(Vector2(rad, 4.0), Vector2(maxf(rad, w - 2.0), 4.0), Color(1, 1, 1, 0.28), 1.5)
	if boost:
		# tiny mushroom accents above the bar
		for i in 3:
			var p := Vector2(size.x * (0.25 + 0.25 * i), -5.0)
			draw_circle(p, 3.0, C_BOOST)
			draw_rect(Rect2(p + Vector2(-1.0, 0.5), Vector2(2.0, 3.0)), Color(1, 0.95, 0.9))
