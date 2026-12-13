class_name PackProps
extends RefCounted
## The map pack's carved props: ten per pack arena, written as data instead
## of code so hundreds of them stay easy to read and change. MicroProps
## (the chisel-art library) asks here for any id it doesn't know itself, so
## a pack prop stamps, turns, mirrors, copies with the Pantograph and shows
## in Free Build's Sandbox exactly like the hand-sculpted ones.
##
## A prop is [title, size in blocks (Vector3i), shapes]. Each shape is drawn
## in order on the prop's microvoxel canvas (7 per block edge, so a 2 x 1 x 1
## prop is 14 x 7 x 7), later shapes over earlier ones:
##   ["box", x0, y0, z0, x1, y1, z1, colour]    a solid box (corners included)
##   ["cyl", cx, cz, r, y0, y1, colour]         an upright cylinder
##   ["tube", cx, cz, r_out, r_in, y0, y1, colour]   an upright pipe (a mug, a pot)
##   ["xcyl", cy, cz, r, x0, x1, colour]        a cylinder lying along x
##   ["zcyl", cx, cy, r, z0, z1, colour]        a cylinder lying along z
##   ["ball", cx, cy, cz, rx, ry, rz, colour]   an ellipsoid
##   ["rod", ax, ay, az, bx, by, bz, r, colour] a rod from a to b
## A colour is a palette name ("red", "light_grey", "cyan_glass"...), a
## chiselable material ("stone", "brick", "obsidian", "dirt", "grass", "ice")
## or "air", which carves away what is there.
##
## The data lives in scripts/world/props/pack_props_NN.gd (one file per batch
## of five arenas): DEFS (id -> prop) and SETS (arena id -> its ten prop ids,
## in the order the Prop Gallery shows them). A prop shared by several
## arenas (a coffee mug) is defined once and listed in each set.

const BATCHES := [
	preload("res://scripts/world/props/pack_props_01.gd"),
]
const MATERIALS := {"stone": Blocks.STONE, "brick": Blocks.BRICK, "obsidian": Blocks.OBSIDIAN,
	"dirt": Blocks.DIRT, "grass": Blocks.GRASS, "ice": Blocks.ICE}

static var _defs: Dictionary = {}
static var _sets: Dictionary = {}
static var _order: Array[String] = []
static var _colours: Dictionary = {}
static var _lock := Mutex.new()


static func _load() -> void:
	if not _order.is_empty():
		return
	_lock.lock()   # (arenas are built on worker threads: load once)
	if not _order.is_empty():
		_lock.unlock()
		return
	for i in Blocks.PALETTE_NAMES.size():
		_colours[String(Blocks.PALETTE_NAMES[i]).to_lower().replace(" ", "_")] = MicroProps.paint(i)
	for k: String in MATERIALS:
		_colours[k] = MicroProps.mat(int(MATERIALS[k]))
	_colours["air"] = 0
	for b: GDScript in BATCHES:
		var defs: Dictionary = b.get_script_constant_map()["DEFS"]
		var sets: Dictionary = b.get_script_constant_map()["SETS"]
		for id: String in defs:
			_defs[id] = defs[id]
		for a: String in sets:
			_sets[a] = sets[a]
			for id: String in sets[a]:
				if not _order.has(id):
					_order.append(id)
	_lock.unlock()


static func has(id: String) -> bool:
	_load()
	return _defs.has(id)


static func ids() -> Array[String]:
	## Every pack prop, in gallery order (arena by arena).
	_load()
	return _order.duplicate()


static func set_of(arena_id: String) -> Array[String]:
	## The ten props an arena is dressed with.
	_load()
	var out: Array[String] = []
	out.assign(_sets.get(arena_id, []))
	return out


static func arenas() -> Array[String]:
	_load()
	var out: Array[String] = []
	out.assign(_sets.keys())
	return out


static func title(id: String) -> String:
	_load()
	return String((_defs[id] as Array)[0]) if _defs.has(id) else id


static func size(id: String) -> Vector3i:
	_load()
	return (_defs[id] as Array)[1]


static func colour(name: String) -> int:
	## A shape's colour as a canvas value (-1: not a known colour).
	_load()
	return int(_colours.get(name, -1))


static func sculpt(id: String) -> MicroProps.Canvas:
	_load()
	var d: Array = _defs[id]
	var cv := MicroProps.Canvas.new(d[1])
	for s: Array in d[2]:
		draw(cv, s)
	return cv


static func draw(cv: MicroProps.Canvas, s: Array) -> void:
	var c := colour(String(s[s.size() - 1]))
	if c < 0:
		push_error("PackProps: unknown colour %s" % s[s.size() - 1])
		return
	match String(s[0]):
		"box":
			cv.fill(int(s[1]), int(s[2]), int(s[3]), int(s[4]), int(s[5]), int(s[6]), c)
		"cyl":
			cv.cyl(float(s[1]), float(s[2]), float(s[3]), int(s[4]), int(s[5]), c)
		"tube":
			cv.cyl(float(s[1]), float(s[2]), float(s[3]), int(s[5]), int(s[6]), c)
			cv.cyl(float(s[1]), float(s[2]), float(s[4]), int(s[5]), int(s[6]), 0)
		"xcyl":
			for x in range(mini(int(s[4]), int(s[5])), maxi(int(s[4]), int(s[5])) + 1):
				_disc(cv, Vector3(x, s[1], s[2]), float(s[3]), "x", c)
		"zcyl":
			for z in range(mini(int(s[4]), int(s[5])), maxi(int(s[4]), int(s[5])) + 1):
				_disc(cv, Vector3(s[1], s[2], z), float(s[3]), "z", c)
		"ball":
			cv.ellipsoid(Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), c)
		"rod":
			cv.line(Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), float(s[7]), c)
		_:
			push_error("PackProps: unknown shape %s" % s[0])


static func _disc(cv: MicroProps.Canvas, p: Vector3, r: float, axis: String, c: int) -> void:
	## One slice of a lying cylinder: the cells within r of its axis.
	for a in range(floori(-r - 1), ceili(r + 1) + 1):
		for b in range(floori(-r - 1), ceili(r + 1) + 1):
			if axis == "x":
				var y := floori(p.y) + a
				var z := floori(p.z) + b
				if Vector2(y + 0.5 - p.y, z + 0.5 - p.z).length() <= r:
					cv.put(int(p.x), y, z, c)
			else:
				var x := floori(p.x) + a
				var y2 := floori(p.y) + b
				if Vector2(x + 0.5 - p.x, y2 + 0.5 - p.y).length() <= r:
					cv.put(x, y2, int(p.z), c)
