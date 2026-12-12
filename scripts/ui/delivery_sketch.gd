class_name DeliverySketch
extends Control
## The Results screen's "Best Delivery": a top-down pencil sketch of the map
## on graph paper, both bases in their team colours, and the route the
## match's best Cheese Express run took drawn in rainbow chalk (start dot,
## end star). One still drawing, made once: no replay, no 3D.

const PAD := 8.0

var path := PackedVector2Array()   # world x/z points, start to finish
var team := 0                       # who banked it (the end's colour)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(210, 150)


static func to_local_point(world: Vector2, box: Vector2) -> Vector2:
	## Map x/z (0..SX, 0..SZ) into a box of `box` pixels, PAD in from its edges.
	var inner := box - Vector2(PAD, PAD) * 2.0
	return Vector2(PAD + world.x / float(VoxelWorld.SX) * inner.x, PAD + world.y / float(VoxelWorld.SZ) * inner.y)


static func chalk(i: int, n: int) -> Color:
	## The rainbow along the route: red at the start round to violet at the end.
	return Color.from_hsv(0.82 * float(i) / float(maxi(n - 1, 1)), 0.72, 0.9)


func _draw() -> void:
	var box := size
	draw_rect(Rect2(Vector2.ZERO, box), UiKit.CREAM)
	var grid := Color(UiKit.INK, 0.08)
	for k in 9:   # (graph paper)
		var fx := PAD + (box.x - PAD * 2.0) * float(k) / 8.0
		var fy := PAD + (box.y - PAD * 2.0) * float(k) / 8.0
		draw_line(Vector2(fx, PAD), Vector2(fx, box.y - PAD), grid, 1.0)
		draw_line(Vector2(PAD, fy), Vector2(box.x - PAD, fy), grid, 1.0)
	draw_rect(Rect2(Vector2(PAD, PAD), box - Vector2(PAD, PAD) * 2.0), Color(UiKit.INK, 0.5), false, 1.5)
	for t in 2:
		var z := MapGenerator.base_zone(t)
		var a := to_local_point(Vector2(z.position.x, z.position.z), box)
		var b := to_local_point(Vector2(z.end.x, z.end.z), box)
		draw_rect(Rect2(a, b - a), Color(UiKit.TEAM[t], 0.35))
		draw_rect(Rect2(a, b - a), Color(UiKit.TEAM[t], 0.9), false, 1.5)
	if path.size() < 2:
		return
	var n := path.size()
	for i in n - 1:
		var p0 := to_local_point(path[i], box)
		var p1 := to_local_point(path[i + 1], box)
		draw_line(p0, p1, Color(UiKit.INK, 0.35), 5.0)    # (a soft pencil shadow under the chalk)
		draw_line(p0, p1, chalk(i, n - 1), 3.0)
	draw_circle(to_local_point(path[0], box), 4.0, chalk(0, 2))
	_star(to_local_point(path[n - 1], box), 7.0, UiKit.TEAM[clampi(team, 0, 1)])


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + PI * float(k) / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, UiKit.INK, 1.0)
