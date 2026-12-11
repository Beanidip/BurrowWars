class_name PrinterModel
## The teleporter as a little cardboard office printer, one block across and
## low enough to walk onto. The entrance is a scanner (glass bed on top, its
## lid propped open at the back, a paper feed tray at the side); the exit is a
## printer (a paper chute on top, an output tray sticking out of the front).
## One list of boxes, used by the chunk mesher (the pads in the world), the
## held prop (PawProps) and the warm-up. The LED and the moving parts (the
## scan bar, the paper sliding out) are drawn by TeleporterView.
##
## Boxes are [min, max, role] inside a unit cell, front facing -Z; each pad is
## turned to one of four facings from its cell (facing()), so a row of them
## doesn't all look one way. Pure data: safe on the mesher's threads.

const BODY := Color(0.82, 0.70, 0.52)       # beige kraft card
const BODY_D := Color(0.66, 0.54, 0.38)
const BODY_L := Color(0.90, 0.81, 0.64)
const GLASS := Color(0.15, 0.19, 0.23)
const SCREEN := Color(0.46, 0.72, 0.70)
const KEY := Color(0.44, 0.36, 0.28)
const PAPER := Color(0.97, 0.96, 0.92)
const INK := Color(0.36, 0.36, 0.40)
const TOP := 0.26                            # the body's height (the glass bed / top deck)

## Where the status LED sits (the view draws it: emissive, no light).
const LED := Vector3(0.17, TOP + 0.04, 0.16)
## The glass bed the scan bar sweeps across (entrance), front to back.
const GLASS_MIN := Vector3(0.2, TOP, 0.34)
const GLASS_MAX := Vector3(0.8, TOP + 0.015, 0.8)
## The output slot (exit): where the folded rat slides out, and which way.
const SLOT := Vector3(0.5, 0.1, 0.12)


static func facing(cell: Vector3i) -> int:
	## 0..3 quarter turns, fixed per cell.
	return (cell.x * 7 + cell.z * 13 + cell.y * 3) & 3


static func turn(p: Vector3, f: int) -> Vector3:
	## A point in the unit cell, turned f quarter turns about the cell's centre.
	var x := p.x - 0.5
	var z := p.z - 0.5
	for i in f:
		var t := x
		x = -z
		z = t
	return Vector3(x + 0.5, p.y, z + 0.5)


static func front(f: int) -> Vector3:
	## The way the printer's front faces.
	return turn(Vector3(0.5, 0, -0.5), f) - Vector3(0.5, 0, 0.5)


static func color(role: String, team: int) -> Color:
	match role:
		"body": return BODY
		"body_d": return BODY_D
		"body_l": return BODY_L
		"glass": return GLASS
		"screen": return SCREEN
		"key": return KEY
		"paper": return PAPER
		"ink": return INK
		"tape": return Color(0.36, 0.56, 0.95) if team == 0 else Color(0.95, 0.40, 0.36)
	return BODY


static func parts(exit: bool) -> Array:
	var out: Array = [
		# the body, a drawer line and the team's tape round its middle
		[Vector3(0.1, 0, 0.14), Vector3(0.9, TOP, 0.86), "body"],
		[Vector3(0.14, 0.05, 0.135), Vector3(0.86, 0.065, 0.14), "body_d"],
		[Vector3(0.095, 0.12, 0.42), Vector3(0.905, 0.17, 0.58), "tape"],
		# the control panel along the front: a little screen and keys
		[Vector3(0.12, TOP, 0.14), Vector3(0.88, TOP + 0.045, 0.3), "body_l"],
		[Vector3(0.26, TOP + 0.045, 0.17), Vector3(0.46, TOP + 0.052, 0.26), "screen"],
	]
	for i in 3:
		out.append([Vector3(0.54 + i * 0.1, TOP + 0.045, 0.18), Vector3(0.61 + i * 0.1, TOP + 0.065, 0.24), "key"])
	if not exit:
		out.append_array([
			# the scanner: a dark glass bed, its lid propped up at the back
			[GLASS_MIN, GLASS_MAX, "glass"],
			[Vector3(0.14, TOP, 0.84), Vector3(0.86, 0.62, 0.9), "body"],
			[Vector3(0.18, TOP + 0.04, 0.835), Vector3(0.82, 0.58, 0.84), "body_d"],
			[Vector3(0.13, 0.46, 0.83), Vector3(0.87, 0.51, 0.905), "tape"],
			# a paper feed tray on the side, with a stack of sheets
			[Vector3(0.9, 0.05, 0.3), Vector3(0.99, 0.08, 0.7), "body_d"],
			[Vector3(0.9, 0.08, 0.34), Vector3(0.975, 0.13, 0.66), "paper"],
		])
	else:
		out.append_array([
			# the printer: a raised paper chute on top, its dark slot facing forward
			[Vector3(0.12, TOP, 0.3), Vector3(0.88, TOP + 0.03, 0.86), "body_l"],
			[Vector3(0.16, TOP + 0.03, 0.56), Vector3(0.84, TOP + 0.16, 0.86), "body"],
			[Vector3(0.22, TOP + 0.06, 0.552), Vector3(0.78, TOP + 0.1, 0.56), "glass"],
			[Vector3(0.24, TOP + 0.16, 0.6), Vector3(0.76, TOP + 0.175, 0.84), "body_d"],
			# the output tray sticking out of the front, a freshly printed sheet in it
			[Vector3(0.2, 0.04, 0.0), Vector3(0.8, 0.07, 0.14), "body_d"],
			[Vector3(0.2, 0.07, 0.0), Vector3(0.8, 0.1, 0.02), "body_d"],
			[Vector3(0.26, 0.07, 0.03), Vector3(0.74, 0.078, 0.2), "paper"],
			[Vector3(0.32, 0.078, 0.06), Vector3(0.68, 0.081, 0.075), "ink"],
			[Vector3(0.32, 0.078, 0.1), Vector3(0.6, 0.081, 0.115), "ink"],
			# the output slot in the body above the tray
			[Vector3(0.24, 0.1, 0.135), Vector3(0.76, 0.14, 0.14), "glass"],
		])
	return out


static func boxes(exit: bool, f: int) -> Array:
	## parts(), turned to facing f: [min, max, role] (min/max re-sorted).
	var out: Array = []
	for p: Array in parts(exit):
		var a := turn(p[0], f)
		var b := turn(p[1], f)
		out.append([Vector3(minf(a.x, b.x), a.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), b.y, maxf(a.z, b.z)), p[2]])
	return out
