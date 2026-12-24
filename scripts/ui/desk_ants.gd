class_name DeskAnts
extends Control
## Ants on the menu's desk. Now and then a short line of them comes out from
## under the board carrying cheese crumbs, wanders across the cutting mat and
## goes back under. Bring the cursor near and they bolt for cover, and one
## drops its crumb. Drawn with code, behind the board, never over a button.
## Off with Reduced motion, on Potato or Settings > Video > Desk ants.

const FIRST := 5.0                 # s after the menu opens
const EVERY := Vector2(14.0, 30.0) # s between lines
const WALK := 34.0                 # px a second...
const BOLT := 210.0                # ...and with a cursor after them
const SCARE := 70.0                # px from the cursor
const GAP := 26.0                  # px between ants in a line
const SIZE := 1.0
const INK := Color(0.16, 0.1, 0.07)
const CRUMB := Color(0.98, 0.78, 0.26)


class Ant:
	var way := PackedVector2Array()   # the path, both ends under the board
	var at := 0.0                     # px along it (below 0: still under)
	var back := false                 # running home the way it came
	var scared := false
	var crumb := true
	var step := 0.0                   # leg swing


var board: Control                 # they come from under this
var ants: Array[Ant] = []
var crumbs: Array[Vector2] = []    # dropped, until the menu closes
var _next := FIRST
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()


static func wanted() -> bool:
	return bool(Config.get_value("desk_ants")) and not bool(Config.get_value("reduced_motion")) and Graphics.fx() >= 1.0


func _process(delta: float) -> void:
	if not wanted():
		if not ants.is_empty() or not crumbs.is_empty():
			ants.clear()
			crumbs.clear()
			queue_redraw()
		return
	if get_parent() != null and get_parent().get_children().any(func(n: Node) -> bool: return n is ReplayScreen):
		return   # (a replay covers the menu)
	step(delta, get_local_mouse_position() if not Inputs.pad_active else Vector2(-9999, -9999))   # (a pad's pointer just lies there)


func step(delta: float, cursor: Vector2) -> void:
	if ants.is_empty():
		_next -= delta
		if _next <= 0.0:
			_next = _rng.randf_range(EVERY.x, EVERY.y)
			send(_rng.randi_range(2, 4))
		return
	for a in ants:
		var p := where(a)
		if not a.scared and a.at > 0.0 and p.distance_to(cursor) < SCARE:
			_bolt(a, p, cursor)
		var v := BOLT if a.scared else WALK
		a.at += v * delta * (-1.0 if a.back else 1.0)
		a.step += v * delta
	ants = ants.filter(func(a: Ant) -> bool: return a.at <= length(a.way) if not a.back else a.at > 0.0)
	queue_redraw()


func _bolt(a: Ant, p: Vector2, cursor: Vector2) -> void:
	## Off to the end that is further from the cursor.
	a.scared = true
	a.back = a.way[0].distance_to(cursor) > a.way[a.way.size() - 1].distance_to(cursor)
	if a.crumb and crumbs.size() < 12 and _rng.randf() < 0.5:
		a.crumb = false
		crumbs.append(p)
	Sfx.play("ant_patter", -16.0, 1.0, 0.08)


func send(n: int) -> void:
	## A line of n ants out of one side of the board and back under it.
	if board == null or size.x < 10.0:
		return
	var box := Rect2(board.global_position - global_position, board.size)
	var left := _rng.randf() < 0.5
	var room := box.position.x if left else size.x - box.end.x
	if room < 40.0:
		return   # (no desk to be seen beside the board)
	var y0 := _rng.randf_range(box.position.y + 90.0, box.end.y - 90.0)
	var y1 := clampf(y0 + _rng.randf_range(120.0, 260.0) * (1.0 if y0 < size.y * 0.5 else -1.0), 60.0, size.y - 60.0)
	var edge := box.position.x if left else box.end.x
	var out := -1.0 if left else 1.0
	var way := PackedVector2Array()
	for k in 25:
		var u := k / 24.0
		var bow := sin(u * PI)
		way.append(Vector2(edge - out * 16.0 + out * bow * (room * 0.62 + 16.0) + sin(u * TAU * 1.5 + y0) * 7.0 * bow, lerpf(y0, y1, u)))
	for k in n:
		var a := Ant.new()
		a.way = way
		a.at = -GAP * k
		a.crumb = k % 2 == 0 or n < 3
		ants.append(a)


static func length(way: PackedVector2Array) -> float:
	var out := 0.0
	for i in way.size() - 1:
		out += way[i].distance_to(way[i + 1])
	return out


static func where(a: Ant) -> Vector2:
	return _along(a.way, a.at)


static func _along(way: PackedVector2Array, d: float) -> Vector2:
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if d <= l:
			return way[i].lerp(way[i + 1], maxf(d, 0.0) / maxf(l, 0.001))
		d -= l
	return way[way.size() - 1]


func _draw() -> void:
	for c in crumbs:
		_crumb(c, 3.2)
	for a in ants:
		if a.at <= 0.0:
			continue
		var p := where(a)
		var ahead := _along(a.way, a.at + 3.0) - _along(a.way, a.at - 3.0)
		_ant(p, ahead.angle() + (PI if a.back else 0.0), a.step, a.crumb)


func _crumb(p: Vector2, r: float) -> void:
	draw_circle(p + Vector2(1.0, 1.4), r, Color(0, 0, 0, 0.22))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-r, -r * 0.5), p + Vector2(r * 0.4, -r), p + Vector2(r, r * 0.3), p + Vector2(-r * 0.3, r)]), CRUMB)


func _ant(p: Vector2, dir: float, walked: float, crumb: bool) -> void:
	for pass_i in 2:   # (a soft shadow, then the ant)
		var col := Color(0, 0, 0, 0.18) if pass_i == 0 else INK
		draw_set_transform(p + (Vector2(1.5, 2.5) if pass_i == 0 else Vector2.ZERO), dir, Vector2.ONE * SIZE)
		for k in 3:
			for side: float in [-1.0, 1.0]:
				var swing := sin(walked * 0.55 + k * 2.1 + (PI if side > 0.0 else 0.0)) * 2.4
				var root := Vector2(2.0 - k * 2.0, 0)
				var knee := root + Vector2((1 - k) * 2.6 + swing * 0.5, side * 4.2)
				draw_line(root, knee, col, 1.2, true)
				draw_line(knee, knee + Vector2((1 - k) * 1.8 + swing * 0.5, side * 3.2), col, 1.0, true)
		draw_circle(Vector2(-6.5, 0), 3.9, col, true, -1.0, true)
		draw_circle(Vector2(-3.8, 0), 3.0, col, true, -1.0, true)
		draw_circle(Vector2(0, 0), 2.4, col, true, -1.0, true)
		draw_circle(Vector2(4.6, 0), 2.9, col, true, -1.0, true)
		var wave := sin(walked * 0.2) * 1.2
		draw_line(Vector2(6.4, -1.0), Vector2(11.0, -4.0 + wave), col, 1.0, true)
		draw_line(Vector2(6.4, 1.0), Vector2(11.0, 4.0 + wave), col, 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if crumb:
		_crumb(p + Vector2.from_angle(dir) * 9.5, 3.4)
