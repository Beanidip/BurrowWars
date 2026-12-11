class_name GizmoModels
## The craft-drawer looks of the small gizmos the chunk mesher draws
## (docs/STYLE_GUIDE.md section 1): balsa and popsicle sticks, brass coils,
## paperclips, twine, masking tape, rubber and kraft cardboard, with the team
## colour only as an accent. Each model is a list of boxes,
## [min corner, max corner, colour, paper code], inside the unit cell (or on
## an opaque cube's faces), so it merges straight into the chunk mesh: no
## nodes, no extra draw calls. Collision is unchanged (Blocks decides it).

const KRAFT := Color(0.71, 0.53, 0.33)
const BALSA := Color(0.88, 0.76, 0.54)
const BRASS := Color(0.88, 0.68, 0.27)
const STEEL := Color(0.76, 0.77, 0.82)
const TAPE := Color(0.94, 0.88, 0.68)
const TWINE := Color(0.8, 0.68, 0.46)
const INK := Color(0.16, 0.12, 0.1)
const CREAM := Color(0.97, 0.94, 0.86)
const RUBBER := Color(1.0, 0.83, 0.24)
const TARGET := Color(0.86, 0.22, 0.2)
const FLYPAPER := Color(0.97, 0.86, 0.4)

const STICKS := ChunkMesher.PAPER_STICKS
const FOIL := ChunkMesher.PAPER_FOIL
const CARD := ChunkMesher.PAPER_CARDBOARD
const PLAIN := ChunkMesher.PAPER_PLAIN
const FELT := ChunkMesher.PAPER_FELT


static func has(id: int) -> bool:
	return id == Blocks.SPRING or Blocks.is_angle_spring(id) or id == Blocks.WALL_SPRING or id == Blocks.TNT or id == Blocks.HIGHWAY \
		or id == Blocks.TRAP_BLUE or id == Blocks.TRAP_RED or id == Blocks.SQUEAK_BLUE or id == Blocks.SQUEAK_RED \
		or id == Blocks.STICKY_BLUE or id == Blocks.STICKY_RED or id == Blocks.STASH_BLUE or id == Blocks.STASH_RED \
		or id == Blocks.SPAWNER


static func team_of(id: int) -> int:
	match id:
		Blocks.TRAP_RED, Blocks.SQUEAK_RED, Blocks.STICKY_RED, Blocks.STASH_RED:
			return 1
	return 0


static func accent(id: int) -> Color:
	## The team accent: a tape strip, a ring, a pip.
	return Blocks.COLOR[Blocks.BASE_RED if team_of(id) == 1 else Blocks.BASE_BLUE]


static func boxes(id: int) -> Array:
	var out: Array = []
	match id:
		Blocks.SPRING:
			_spring(out)
		Blocks.ASPRING_XP, Blocks.ASPRING_XN, Blocks.ASPRING_ZP, Blocks.ASPRING_ZN:
			_angle_spring(out, Blocks.angle_spring_dir(id))
		Blocks.WALL_SPRING:
			_wall_spring(out)
		Blocks.TNT:
			_tnt(out)
		Blocks.HIGHWAY:
			_highway(out)
		Blocks.TRAP_BLUE, Blocks.TRAP_RED:
			_trap(out, accent(id))
		Blocks.SQUEAK_BLUE, Blocks.SQUEAK_RED:
			_squeaker(out, accent(id))
		Blocks.STICKY_BLUE, Blocks.STICKY_RED:
			_sticky(out, accent(id))
		Blocks.STASH_BLUE, Blocks.STASH_RED:
			_stash(out, accent(id))
		Blocks.SPAWNER:
			_nest(out)
	return out


static func _b(out: Array, a: Vector3, b: Vector3, col: Color, code: int) -> void:
	out.append([a, b, col, code])


static func _ring(out: Array, c: Vector3, half: float, thick: float, y0: float, y1: float, col: Color, code: int) -> void:
	## A square ring round (c.x, c.z) from y0 to y1: four bars.
	_b(out, Vector3(c.x - half, y0, c.z - half), Vector3(c.x + half, y1, c.z - half + thick), col, code)
	_b(out, Vector3(c.x - half, y0, c.z + half - thick), Vector3(c.x + half, y1, c.z + half), col, code)
	_b(out, Vector3(c.x - half, y0, c.z - half + thick), Vector3(c.x - half + thick, y1, c.z + half - thick), col, code)
	_b(out, Vector3(c.x + half - thick, y0, c.z - half + thick), Vector3(c.x + half, y1, c.z + half - thick), col, code)


static func _tape_corners(out: Array, y: float, inset: float, size: float) -> void:
	for cx: float in [inset, 1.0 - inset - size]:
		for cz: float in [inset, 1.0 - inset - size]:
			_b(out, Vector3(cx, y, cz), Vector3(cx + size, y + 0.015, cz + size), TAPE, PLAIN)


static func _spring(out: Array) -> void:
	## A brass coil on a balsa square, masking tape on its corners, and a
	## kraft top pad with a red target ring (rats land on y = 1).
	_b(out, Vector3(0.08, 0.0, 0.08), Vector3(0.92, 0.14, 0.92), BALSA, STICKS)
	_tape_corners(out, 0.14, 0.08, 0.16)
	var c := Vector3(0.5, 0, 0.5)
	for i in 4:
		var y0 := 0.16 + 0.155 * i
		var sway := 0.025 if i % 2 == 0 else -0.025     # (a coil leans as it turns)
		_ring(out, c + Vector3(sway, 0, -sway), 0.25, 0.06, y0, y0 + 0.07, BRASS, FOIL)
	_b(out, Vector3(0.47, 0.14, 0.47), Vector3(0.53, 0.84, 0.53), BRASS * 0.85, FOIL)    # the centre post
	_b(out, Vector3(0.05, 0.84, 0.05), Vector3(0.95, 1.0, 0.95), KRAFT, CARD)
	_ring(out, c, 0.33, 0.07, 1.0, 1.012, TARGET, PLAIN)
	_b(out, Vector3(0.43, 1.0, 0.43), Vector3(0.57, 1.012, 0.57), TARGET, PLAIN)


static func _angle_spring(out: Array, dir: Vector3) -> void:
	## A launch ramp: a balsa square, two brass coils (a tall one at the back,
	## a short one at the front) and a stepped kraft pad that leans toward the
	## way it throws, with a red arrow painted down it. Built facing +X, then
	## turned to face `dir`.
	var parts: Array = []
	_b(parts, Vector3(0.08, 0.0, 0.08), Vector3(0.92, 0.14, 0.92), BALSA, STICKS)
	_tape_corners(parts, 0.14, 0.08, 0.16)
	for k in 3:
		_ring(parts, Vector3(0.24, 0, 0.5), 0.17, 0.05, 0.18 + 0.2 * k, 0.25 + 0.2 * k, BRASS, FOIL)    # the tall coil
	_ring(parts, Vector3(0.76, 0, 0.5), 0.17, 0.05, 0.18, 0.25, BRASS, FOIL)                              # the short one
	_ring(parts, Vector3(0.76, 0, 0.5), 0.17, 0.05, 0.36, 0.43, BRASS, FOIL)
	_b(parts, Vector3(0.21, 0.14, 0.47), Vector3(0.27, 0.86, 0.53), BRASS * 0.85, FOIL)
	_b(parts, Vector3(0.73, 0.14, 0.47), Vector3(0.79, 0.6, 0.53), BRASS * 0.85, FOIL)
	for i in 4:
		var x0 := 0.05 + 0.225 * i
		var top := 1.0 - 0.09 * i
		_b(parts, Vector3(x0, top - 0.13, 0.05), Vector3(x0 + 0.225, top, 0.95), KRAFT if i % 2 == 0 else KRAFT * 0.93, CARD)
		# the arrow: a red stripe that narrows to a point at the front
		var half := 0.07 if i < 3 else 0.0
		var head := [0.0, 0.0, 0.3, 0.12][i] as float
		var w := maxf(half, head)
		_b(parts, Vector3(x0 + 0.02, top, 0.5 - w), Vector3(x0 + 0.205, top + 0.012, 0.5 + w), TARGET, PLAIN)
	for b: Array in parts:
		var a := _turn(b[0], dir)
		var c := _turn(b[1], dir)
		out.append([Vector3(minf(a.x, c.x), a.y, minf(a.z, c.z)), Vector3(maxf(a.x, c.x), c.y, maxf(a.z, c.z)), b[2], b[3]])


static func _turn(p: Vector3, dir: Vector3) -> Vector3:
	## Turn a point of a model built facing +X about the cell's middle, to face `dir`.
	var u := p.x - 0.5
	var v := p.z - 0.5
	if dir.x < -0.5:
		return Vector3(0.5 - u, p.y, 0.5 - v)
	if dir.z > 0.5:
		return Vector3(0.5 - v, p.y, 0.5 + u)
	if dir.z < -0.5:
		return Vector3(0.5 + v, p.y, 0.5 - u)
	return p


static func _wall_spring(out: Array) -> void:
	## A balsa block with a brass coil and a rubber bumper pad on each side.
	for f in 4:
		var n: Vector3 = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][f]
		var side := Vector3(absf(n.z), 0, absf(n.x))
		var ctr := Vector3(0.5, 0.5, 0.5) + n * 0.5
		var thin := n.abs() * 0.015
		# brass frame round the pad, then the pad standing proud of it
		for e: Array in [[Vector3(0, 0.3, 0), side * 0.34 + Vector3(0, 0.04, 0)], [Vector3(0, -0.3, 0), side * 0.34 + Vector3(0, 0.04, 0)],
				[side * 0.3, side * 0.04 + Vector3(0, 0.26, 0)], [-side * 0.3, side * 0.04 + Vector3(0, 0.26, 0)]]:
			var mid: Vector3 = ctr + n * 0.015 + e[0]
			_b(out, mid - e[1] - thin, mid + e[1] + thin, BRASS, FOIL)
		var pad := ctr + n * 0.035
		var ph := side * 0.24 + Vector3(0, 0.24, 0) + n.abs() * 0.02
		_b(out, pad - ph, pad + ph, RUBBER * Color(1.0, 0.62, 0.55), PLAIN)
		var dot := pad + n * 0.021
		_b(out, dot - side * 0.08 - Vector3(0, 0.08, 0) - n.abs() * 0.002, dot + side * 0.08 + Vector3(0, 0.08, 0) + n.abs() * 0.002, INK, PLAIN)


static func _tnt(out: Array) -> void:
	## Red paper sticks (the textured cube) bound with two twine bands, a
	## cardboard alarm clock on the front and a twisted paper fuse on top.
	for y: float in [0.2, 0.68]:
		_b(out, Vector3(-0.012, y, -0.012), Vector3(1.012, y + 0.09, 1.012), TWINE, STICKS)
	_b(out, Vector3(0.3, 0.33, 1.0), Vector3(0.7, 0.62, 1.04), KRAFT, CARD)               # the clock
	_b(out, Vector3(0.34, 0.37, 1.04), Vector3(0.66, 0.58, 1.05), CREAM, PLAIN)
	_b(out, Vector3(0.49, 0.47, 1.05), Vector3(0.51, 0.56, 1.058), INK, PLAIN)           # hands
	_b(out, Vector3(0.49, 0.47, 1.05), Vector3(0.6, 0.49, 1.058), INK, PLAIN)
	_b(out, Vector3(0.33, 0.62, 1.0), Vector3(0.39, 0.67, 1.04), BRASS, FOIL)            # bells
	_b(out, Vector3(0.61, 0.62, 1.0), Vector3(0.67, 0.67, 1.04), BRASS, FOIL)
	_b(out, Vector3(0.44, 1.0, 0.44), Vector3(0.56, 1.1, 0.56), CREAM, PLAIN)            # fuse, twisted
	_b(out, Vector3(0.47, 1.1, 0.47), Vector3(0.59, 1.2, 0.59), CREAM * 0.92, PLAIN)
	_b(out, Vector3(0.5, 1.2, 0.5), Vector3(0.58, 1.26, 0.58), INK, PLAIN)


static func _highway(out: Array) -> void:
	## Popsicle-stick planks laid on the floor, held by two strips of tape.
	for pl in 4:
		var px := 0.04 + 0.24 * pl
		var tone := 1.0 if pl % 2 == 0 else 0.92
		_b(out, Vector3(px, 0.0, 0.02), Vector3(px + 0.2, 0.06, 0.98), BALSA * tone, STICKS)
	for tz: float in [0.16, 0.74]:
		_b(out, Vector3(0.0, 0.06, tz), Vector3(1.0, 0.07, tz + 0.1), TAPE, PLAIN)


static func _trap(out: Array, team: Color) -> void:
	## A balsa mouse trap: a steel paperclip bar, a brass spring, a cheese
	## crumb for bait and a team-colour tape strip.
	_b(out, Vector3(0.14, 0.0, 0.1), Vector3(0.86, 0.07, 0.9), BALSA, STICKS)
	_b(out, Vector3(0.14, 0.07, 0.1), Vector3(0.86, 0.075, 0.18), team, PLAIN)          # tape strip
	_b(out, Vector3(0.22, 0.07, 0.24), Vector3(0.27, 0.11, 0.76), STEEL, FOIL)           # paperclip bar
	_b(out, Vector3(0.73, 0.07, 0.24), Vector3(0.78, 0.11, 0.76), STEEL, FOIL)
	_b(out, Vector3(0.22, 0.07, 0.24), Vector3(0.78, 0.11, 0.29), STEEL, FOIL)
	_b(out, Vector3(0.36, 0.07, 0.42), Vector3(0.64, 0.13, 0.52), BRASS, FOIL)           # the spring
	_b(out, Vector3(0.44, 0.07, 0.6), Vector3(0.58, 0.18, 0.72), Color(1.0, 0.84, 0.22), PLAIN)   # bait


static func _squeaker(out: Array, team: Color) -> void:
	## A yellow rubber dome on a cardboard (octagonal) base with a team ring.
	_b(out, Vector3(0.18, 0.0, 0.08), Vector3(0.82, 0.08, 0.92), KRAFT, CARD)
	_b(out, Vector3(0.08, 0.0, 0.18), Vector3(0.92, 0.08, 0.82), KRAFT, CARD)
	_ring(out, Vector3(0.5, 0, 0.5), 0.34, 0.05, 0.08, 0.095, team, PLAIN)
	_b(out, Vector3(0.24, 0.08, 0.24), Vector3(0.76, 0.16, 0.76), RUBBER, PLAIN)
	_b(out, Vector3(0.31, 0.16, 0.31), Vector3(0.69, 0.23, 0.69), RUBBER, PLAIN)
	_b(out, Vector3(0.39, 0.23, 0.39), Vector3(0.61, 0.28, 0.61), RUBBER * 1.04, PLAIN)


static func _sticky(out: Array, team: Color) -> void:
	## A sheet of yellow flypaper taped down at the corners, a glossy blob of
	## glue in the middle and a team-colour tape strip on one edge.
	_b(out, Vector3(0.06, 0.0, 0.06), Vector3(0.94, 0.03, 0.94), FLYPAPER, PLAIN)
	_tape_corners(out, 0.03, 0.04, 0.14)
	_b(out, Vector3(0.3, 0.03, 0.32), Vector3(0.66, 0.06, 0.7), Color(0.97, 0.96, 0.9), PLAIN)
	_b(out, Vector3(0.4, 0.06, 0.42), Vector3(0.56, 0.09, 0.58), Color(1.0, 1.0, 0.96), PLAIN)
	_b(out, Vector3(0.06, 0.03, 0.86), Vector3(0.94, 0.04, 0.94), team, PLAIN)


static func _stash(out: Array, team: Color) -> void:
	## On the crate's faces: a band of team tape and brass corner fasteners.
	_b(out, Vector3(-0.012, 0.42, -0.012), Vector3(1.012, 0.58, 1.012), team, PLAIN)
	for cx: float in [0.04, 0.84]:
		for cz: float in [0.04, 0.84]:
			_b(out, Vector3(cx, 1.0, cz), Vector3(cx + 0.12, 1.02, cz + 0.12), BRASS, FOIL)


static func _nest(out: Array) -> void:
	## An automaton nest: a cardboard kennel with a glowing red slit on each
	## side and a tin gear on top.
	for f in 4:
		var n: Vector3 = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][f]
		var w := Vector3(0.36, 0.1, 0.02) if n.z != 0 else Vector3(0.02, 0.1, 0.36)
		var c := Vector3(0.5, 0.62, 0.5) + n * 0.51
		_b(out, c - w * 0.5, c + w * 0.5, Color(1.0, 0.16, 0.08), PLAIN)
	var tin := Color(0.66, 0.66, 0.7)
	_b(out, Vector3(0.28, 1.0, 0.28), Vector3(0.72, 1.12, 0.72), tin, FOIL)
	_b(out, Vector3(0.44, 1.12, 0.2), Vector3(0.56, 1.2, 0.8), tin, FOIL)
	_b(out, Vector3(0.2, 1.12, 0.44), Vector3(0.8, 1.2, 0.56), tin, FOIL)
