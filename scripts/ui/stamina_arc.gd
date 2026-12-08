class_name StaminaArc
extends Control
## The stamina meter hugging the right of the crosshair: a thin curved arc,
## orange while it drains or refills, pink (with little mushroom dots) on a
## mushroom boost. Full, it fades away in Config.STAMINA_FADE_S; spent, it
## fades back in at once - so it is only on screen while it matters.

const C_TRACK := Color(0.08, 0.06, 0.05, 0.55)
const C_FILL := Color(1.0, 0.58, 0.16)        # orange
const C_BOOST := Color(1.0, 0.55, 0.82)       # pink (mushroom)
const C_EDGE := Color(0.10, 0.07, 0.05, 0.85)
const SPAN := deg_to_rad(110.0)               # the arc's sweep, centred on the right

var frac := 1.0       # stamina left, 0..1
var boost := false
var alpha := 0.0      # what's drawn (faded)
var radius := 24.0
var width := 4.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var a0 := -SPAN * 0.5
	# the track, bottom to top, then the fill from the bottom up
	draw_arc(Vector2.ZERO, radius, a0, a0 + SPAN, 32, C_EDGE, width + 3.0, true)
	draw_arc(Vector2.ZERO, radius, a0, a0 + SPAN, 32, C_TRACK, width, true)
	if frac > 0.0:
		var col := C_BOOST if boost else C_FILL
		# (angles grow clockwise in screen space: the bottom end is a0 + SPAN)
		draw_arc(Vector2.ZERO, radius, a0 + SPAN, a0 + SPAN - SPAN * frac, maxi(3, ceili(32 * frac)), col, width, true)
	if boost:
		# tiny mushroom accents just outside the arc
		for i in 3:
			var a := a0 + SPAN * (0.2 + 0.3 * i)
			var p := Vector2(cos(a), sin(a)) * (radius + 7.0)
			draw_circle(p + Vector2(0, -1.5), 2.6, C_BOOST)
			draw_rect(Rect2(p + Vector2(-0.8, 0.0), Vector2(1.6, 2.6)), Color(1, 0.95, 0.9))
