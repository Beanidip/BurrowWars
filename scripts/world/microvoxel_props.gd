class_name MicroProps
extends RefCounted
## Prebuilt chisel-art props: rat-kingdom sculptures carved at microvoxel
## resolution (7 x 7 x 7 per block), in the chiselable materials (stone,
## obsidian, brick, dirt, grass, ice and the solid paint blocks) with painted
## microvoxels for the details. Arenas stamp them with
## ArenaKit.stamp_microvoxel_prop; the lobby shows them all in its Chisel Art
## Gallery. Every prop fits inside the Pantograph's 9 x 9 x 9 blocks, so a
## player can copy any of them whole.
##
## A prop is sculpted on a Canvas, a grid of microvoxels the size of its
## footprint. Each microvoxel is empty, a material (block id) or a paint
## (palette index). `blocks()` turns it into the cells a world takes: each
## block gets the material most of its microvoxels are made of, its other
## microvoxels become painted ones (another material is painted the nearest
## palette colour), and a block left whole is written plain.
##
## Turning: `rot` (0-3) turns a prop by quarter turns about the up axis
## before it is cut into blocks. The 180-degree copy of an arena turns every
## carved block the same way (MapGenerator.rotate_mask).

const M := Blocks.MICRO
const MAT := 1000                  # canvas values >= MAT are a material: MAT + block id
# palette indices (Blocks.PALETTE_NAMES)
const RED := 0
const ORANGE := 1
const YELLOW := 2
const LIME := 3
const GREEN := 4
const TEAL := 5
const SKY := 6
const BLUE := 7
const PINK := 9
const WHITE := 10
const CHARCOAL := 11
const LGREY := 12
const GREY := 13
const DGREY := 14
const BLACK := 15
const MAROON := 16
const CORAL := 17
const PEACH := 18
const GOLD := 19
const NAVY := 22
const BROWN := 25
const YELLOW_GLASS := 30
const CYAN_GLASS := 32
const BLUE_GLASS := 33

# What a material looks like painted (when it shares a block with another).
const LOOKS := {Blocks.STONE: LGREY, Blocks.OBSIDIAN: CHARCOAL, Blocks.BRICK: MAROON, Blocks.DIRT: BROWN,
	Blocks.GRASS: GREEN, Blocks.ICE: SKY}

## id -> [title, size in blocks (Vector3i)] (sculpt() builds each). The six
## signature props first, then the single pieces the sets are made of.
const LIST := {
	"cheese_king_statue": ["Heroic Cheese-King Rat Statue", Vector3i(2, 3, 2)],
	"cheese_shrine_altar": ["Cheese Shrine & Altar", Vector3i(3, 3, 2)],
	"beveled_arch_lantern": ["Beveled Arch & Lantern", Vector3i(3, 4, 1)],
	"rat_furniture_set": ["Rat-Scale Carved Furniture", Vector3i(5, 1, 1)],
	"cheese_fountain_signpost": ["Plaza Fountain & Signpost", Vector3i(4, 3, 3)],
	"trim_gargoyle_mosaic": ["Trim, Gargoyle & Mosaic", Vector3i(4, 1, 1)],
	"armchair": ["Chiseled Armchair", Vector3i(1, 1, 1)],
	"anvil_bench": ["Anvil Workbench", Vector3i(1, 1, 1)],
	"table_mug": ["Carved Table & Mug", Vector3i(2, 1, 1)],
	"stool": ["Stool", Vector3i(1, 1, 1)],
	"fountain": ["Cheese-Wheel Fountain", Vector3i(3, 3, 3)],
	"signpost": ["Painted Signpost", Vector3i(1, 2, 1)],
	"corner_trim": ["Beveled Corner Trim", Vector3i(1, 1, 1)],
	"gargoyle": ["Rat Gargoyle Bracket", Vector3i(1, 1, 1)],
	"window_frame": ["Chamfered Window Frame", Vector3i(1, 1, 1)],
	"floor_mosaic": ["Inlaid Floor Mosaic", Vector3i(1, 1, 1)],
}
const SIGNATURE: Array[String] = ["cheese_king_statue", "cheese_shrine_altar", "beveled_arch_lantern",
	"rat_furniture_set", "cheese_fountain_signpost", "trim_gargoyle_mosaic"]

static var _cache: Dictionary = {}   # "id:rot" -> blocks() result
static var _lock := Mutex.new()


static func title(id: String) -> String:
	return String((LIST[id] as Array)[0]) if LIST.has(id) else id


static func size_of(id: String, rot := 0) -> Vector3i:
	## Footprint in blocks after `rot` quarter turns.
	var s: Vector3i = (LIST[id] as Array)[1]
	return Vector3i(s.z, s.y, s.x) if rot % 2 == 1 else s


static func cells(id: String, rot := 0) -> Dictionary:
	## The prop cut into blocks: block offset (Vector3i) -> [block id,
	## PackedByteArray mask or null for a whole plain block]. Cached.
	var key := "%s:%d" % [id, posmod(rot, 4)]
	_lock.lock()
	var hit: Variant = _cache.get(key)
	_lock.unlock()
	if hit != null:
		return hit
	var cv := sculpt(id)
	for i in posmod(rot, 4):
		cv = cv.turned()
	var out := cv.blocks()
	_lock.lock()
	_cache[key] = out
	_lock.unlock()
	return out


static func stamp(world: VoxelWorld, id: String, origin: Vector3i, rot := 0) -> Array[Vector3i]:
	## Write the prop into a world with its lowest corner at `origin`
	## (raw writes, for map building: call world.reindex() after). Returns
	## the cells it filled.
	var out: Array[Vector3i] = []
	var cs := cells(id, rot)
	for off: Vector3i in cs:
		var c := origin + off
		var e: Array = cs[off]
		world.set_raw(c.x, c.y, c.z, int(e[0]))
		if e[1] == null:
			world.micro.erase(c)
		else:
			world.micro[c] = e[1]
		out.append(c)
	return out


static func sculpt(id: String) -> Canvas:
	var s: Vector3i = (LIST[id] as Array)[1]
	var cv := Canvas.new(s)
	match id:
		"cheese_king_statue": _statue(cv, 0)
		"cheese_shrine_altar": _shrine(cv)
		"beveled_arch_lantern": _arch(cv)
		"rat_furniture_set":
			_armchair(cv, 0)
			_anvil(cv, 7)
			_table(cv, 14)
			_stool(cv, 28)
		"cheese_fountain_signpost":
			_fountain(cv, 0, 0)
			_signpost(cv, 21, 7)
		"trim_gargoyle_mosaic":
			_corner_trim(cv, 0)
			_gargoyle(cv, 7)
			_window(cv, 14)
			_mosaic(cv, 21)
		"armchair": _armchair(cv, 0)
		"anvil_bench": _anvil(cv, 0)
		"table_mug": _table(cv, 0)
		"stool": _stool(cv, 0)
		"fountain": _fountain(cv, 0, 0)
		"signpost": _signpost(cv, 0, 0)
		"corner_trim": _corner_trim(cv, 0)
		"gargoyle": _gargoyle(cv, 0)
		"window_frame": _window(cv, 0)
		"floor_mosaic": _mosaic(cv, 0)
	return cv


static func mat(id: int) -> int:
	return MAT + id


static func paint(k: int) -> int:
	return 1 + k


# ---------------------------------------------------------------- the canvas

class Canvas:
	extends RefCounted
	var size: Vector3i       # in blocks
	var dim: Vector3i        # in microvoxels
	var v := PackedInt32Array()

	func _init(s: Vector3i) -> void:
		size = s
		dim = s * M
		v.resize(dim.x * dim.y * dim.z)

	func _i(x: int, y: int, z: int) -> int:
		return x + dim.x * (z + dim.z * y)

	func put(x: int, y: int, z: int, val: int) -> void:
		if x < 0 or y < 0 or z < 0 or x >= dim.x or y >= dim.y or z >= dim.z:
			return
		v[_i(x, y, z)] = val

	func get_v(x: int, y: int, z: int) -> int:
		if x < 0 or y < 0 or z < 0 or x >= dim.x or y >= dim.y or z >= dim.z:
			return 0
		return v[_i(x, y, z)]

	func fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, val: int) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put(x, y, z, val)

	func ellipsoid(c: Vector3, r: Vector3, val: int) -> void:
		for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
			for z in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
				for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
					var d := Vector3((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y, (z + 0.5 - c.z) / r.z)
					if d.length_squared() <= 1.0:
						put(x, y, z, val)

	func cyl(cx: float, cz: float, r: float, y0: int, y1: int, val: int) -> void:
		## An upright cylinder.
		for y in range(y0, y1 + 1):
			for z in range(floori(cz - r), ceili(cz + r) + 1):
				for x in range(floori(cx - r), ceili(cx + r) + 1):
					if Vector2(x + 0.5 - cx, z + 0.5 - cz).length() <= r:
						put(x, y, z, val)

	func line(a: Vector3, b: Vector3, r: float, val: int) -> void:
		## A rod from a to b, radius r.
		var n := maxi(1, ceili(a.distance_to(b) * 2.0))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			if r < 0.6:
				put(floori(p.x), floori(p.y), floori(p.z), val)
			else:
				ellipsoid(p, Vector3(r, r, r), val)

	func turned() -> Canvas:
		## A quarter turn about the up axis: (x, z) -> (dz - 1 - z, x).
		var out := Canvas.new(Vector3i(size.z, size.y, size.x))
		for y in dim.y:
			for z in dim.z:
				for x in dim.x:
					out.put(dim.z - 1 - z, y, x, get_v(x, y, z))
		return out

	func blocks() -> Dictionary:
		## Cut into blocks: offset -> [block id, mask or null].
		var out := {}
		for by in size.y:
			for bz in size.z:
				for bx in size.x:
					var counts := {}
					var paints := {}
					var filled := 0
					for my in M:
						for mz in M:
							for mx in M:
								var val := get_v(bx * M + mx, by * M + my, bz * M + mz)
								if val == 0:
									continue
								filled += 1
								if val >= MAT:
									counts[val - MAT] = int(counts.get(val - MAT, 0)) + 1
								elif val - 1 < Blocks.PALETTE_SOLID:
									paints[val - 1] = int(paints.get(val - 1, 0)) + 1
					if filled == 0:
						continue
					var block := -1
					var best := 0
					for id: int in counts:
						if int(counts[id]) > best:
							best = counts[id]
							block = id
					if block < 0:   # (all paint: a block of the commonest solid paint)
						for k: int in paints:
							if int(paints[k]) > best:
								best = paints[k]
								block = Blocks.PAINT_0 + k
					if block < 0:
						block = Blocks.STONE
					var mask := PackedByteArray()
					mask.resize(Blocks.MICRO_COUNT)
					var plain := filled == Blocks.MICRO_COUNT
					for my in M:
						for mz in M:
							for mx in M:
								var val := get_v(bx * M + mx, by * M + my, bz * M + mz)
								var mv := 0
								if val >= MAT:
									mv = 1 if val - MAT == block else 2 + int(LOOKS.get(val - MAT, LGREY))
								elif val > 0:
									mv = 1 if Blocks.PAINT_0 + val - 1 == block else 2 + val - 1
								plain = plain and mv == 1
								mask[mx + M * (mz + M * my)] = mv
					out[Vector3i(bx, by, bz)] = [block, null if plain else mask]
		return out


# ---------------------------------------------------------------- the sculptures

static func _statue(cv: Canvas, ox: int) -> void:
	## A rat knight in stone on a beveled obsidian pedestal, holding a golden
	## cheese wedge aloft, with a little gold crown. 14 x 21 x 14 microvoxels.
	var ob := mat(Blocks.OBSIDIAN)
	var st := mat(Blocks.STONE)
	# the pedestal: a plinth, a recessed band of stone, a beveled cap
	cv.fill(ox, 0, 0, ox + 13, 1, 13, ob)
	cv.fill(ox + 1, 2, 1, ox + 12, 4, 12, ob)
	cv.fill(ox + 1, 3, 1, ox + 12, 3, 12, st)
	cv.fill(ox, 5, 0, ox + 13, 5, 13, ob)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(13, 0), Vector2i(0, 13), Vector2i(13, 13)]:
		cv.put(ox + c.x, 5, c.y, 0)
		cv.put(ox + c.x, 0, c.y, 0)
	# feet and legs
	cv.fill(ox + 4, 6, 6, ox + 5, 7, 9, st)
	cv.fill(ox + 8, 6, 6, ox + 9, 7, 9, st)
	# the armoured body, a belt, a breastplate
	cv.ellipsoid(Vector3(ox + 7, 11, 7), Vector3(3.2, 3.9, 2.6), st)
	cv.fill(ox + 4, 9, 5, ox + 10, 9, 10, paint(BROWN))
	cv.fill(ox + 5, 11, 9, ox + 9, 13, 9, paint(GREY))
	# the head: snout, pink nose, black eyes, round ears
	cv.ellipsoid(Vector3(ox + 7, 16, 7), Vector3(2.4, 2.3, 2.3), st)
	cv.ellipsoid(Vector3(ox + 7, 15.5, 9.6), Vector3(1.3, 1.1, 1.6), st)
	cv.put(ox + 7, 15, 11, paint(PINK))
	cv.put(ox + 6, 16, 9, paint(BLACK))
	cv.put(ox + 8, 16, 9, paint(BLACK))
	cv.ellipsoid(Vector3(ox + 4.6, 18.2, 6.5), Vector3(1.2, 1.2, 0.7), st)
	cv.ellipsoid(Vector3(ox + 9.4, 18.2, 6.5), Vector3(1.2, 1.2, 0.7), st)
	cv.put(ox + 4, 18, 7, paint(PINK))
	cv.put(ox + 9, 18, 7, paint(PINK))
	# the crown: a gold band with points
	for x in range(ox + 5, ox + 10):
		for z in range(5, 10):
			if x == ox + 5 or x == ox + 9 or z == 5 or z == 9:
				cv.put(x, 18, z, paint(GOLD))
				if (x + z) % 2 == 0:
					cv.put(x, 19, z, paint(GOLD))
	# the raised arm and the cheese wedge
	cv.line(Vector3(ox + 9.5, 12.5, 7), Vector3(ox + 11.5, 17.5, 8), 0.8, st)
	cv.fill(ox + 10, 18, 6, ox + 13, 18, 10, paint(GOLD))
	cv.fill(ox + 11, 19, 7, ox + 13, 19, 10, paint(YELLOW))
	cv.fill(ox + 12, 20, 8, ox + 13, 20, 10, paint(YELLOW))
	cv.put(ox + 12, 19, 9, 0)
	cv.put(ox + 13, 18, 7, 0)
	# the sword in the other paw, point down
	cv.line(Vector3(ox + 3.5, 6.5, 10), Vector3(ox + 3.5, 12.5, 10), 0.4, paint(LGREY))
	cv.fill(ox + 2, 12, 10, ox + 4, 12, 10, paint(BROWN))
	cv.fill(ox + 3, 13, 9, ox + 3, 14, 10, paint(BROWN))
	# the tail, curling round the back
	cv.line(Vector3(ox + 7, 8, 4), Vector3(ox + 8, 6.5, 1.5), 0.4, paint(PINK))
	cv.line(Vector3(ox + 8, 6.5, 1.5), Vector3(ox + 11, 6.5, 1.5), 0.4, paint(PINK))


static func _shrine(cv: Canvas) -> void:
	## A beveled stone arch round a niche with a cyan crystal, a stepped
	## brick altar with candles and a cheese offering. 21 x 21 x 14.
	var st := mat(Blocks.STONE)
	var br := mat(Blocks.BRICK)
	# the floor slab and the back wall
	cv.fill(0, 0, 0, 20, 1, 13, st)
	cv.fill(0, 2, 0, 20, 20, 5, st)
	# the arch's beveled outline: the top corners stepped off
	for k in 5:
		cv.fill(0, 20 - k, 0, 4 - k, 20 - k, 5, 0)
		cv.fill(16 + k, 20 - k, 0, 20, 20 - k, 5, 0)
	# the niche, round-topped
	for y in range(6, 19):
		for x in range(5, 16):
			var top := y > 13 and Vector2(x + 0.5 - 10.5, y + 0.5 - 13.0).length() > 5.2
			if not top:
				cv.fill(x, y, 3, x, y, 5, 0)
	# an inset frame round the niche
	for y in range(5, 20):
		for x in range(4, 17):
			if cv.get_v(x, y, 5) == st and Vector2(x + 0.5 - 10.5, maxf(y + 0.5 - 13.0, 0.0)).length() > 5.2 \
					and Vector2(x + 0.5 - 10.5, maxf(y + 0.5 - 13.0, 0.0)).length() < 6.3 and y >= 6:
				cv.put(x, y, 5, paint(GREY))
	# the cyan crystal in the niche's back wall
	cv.fill(10, 11, 2, 10, 16, 2, paint(CYAN_GLASS))
	cv.fill(9, 12, 2, 11, 15, 2, paint(CYAN_GLASS))
	cv.put(10, 17, 2, paint(CYAN_GLASS))
	# little carved rats either side of the niche
	for x: int in [6, 14]:
		cv.ellipsoid(Vector3(x + 0.5, 7.5, 3.5), Vector3(0.9, 1.3, 0.8), st)
		cv.put(x, 9, 3, st)
	# the stepped brick altar
	cv.fill(3, 2, 6, 17, 4, 13, br)
	cv.fill(4, 5, 6, 16, 7, 11, br)
	cv.fill(4, 3, 13, 16, 3, 13, paint(CYAN_GLASS))
	cv.put(10, 6, 12, paint(CYAN_GLASS))
	cv.put(7, 6, 12, paint(CYAN_GLASS))
	cv.put(13, 6, 12, paint(CYAN_GLASS))
	# candles: white wax, an orange flame
	for c: Vector2i in [Vector2i(5, 8), Vector2i(15, 8), Vector2i(6, 10), Vector2i(14, 10)]:
		var h := 3 if c.y == 8 else 2
		cv.fill(c.x, 8, c.y, c.x, 7 + h, c.y, paint(WHITE))
		cv.put(c.x, 8 + h, c.y, paint(ORANGE))
	# the cheese offering on a little plate
	cv.fill(8, 8, 7, 12, 8, 10, paint(LGREY))
	cv.fill(8, 9, 7, 12, 10, 10, paint(GOLD))
	cv.fill(9, 11, 7, 12, 11, 9, paint(YELLOW))
	cv.put(10, 10, 10, 0)
	cv.put(12, 9, 9, 0)


static func _arch(cv: Canvas) -> void:
	## A brick arch on chamfered stone pillars, stone caps on top, and a glass
	## lantern hanging from the keystone. A rat walks through the middle
	## block; there are two whole blocks of headroom under the lantern.
	## 21 x 28 x 7.
	var st := mat(Blocks.STONE)
	var br := mat(Blocks.BRICK)
	for px: int in [0, 15]:
		cv.fill(px, 0, 0, px + 5, 20, 6, st)
		for y in range(0, 21):          # chamfered edges
			cv.put(px, y, 0, 0)
			cv.put(px + 5, y, 0, 0)
			cv.put(px, y, 6, 0)
			cv.put(px + 5, y, 6, 0)
		cv.fill(px, 0, 0, px + 5, 1, 6, st)   # (a square plinth)
	# the brick span over the doorway, cut into a round arch
	cv.fill(0, 14, 0, 20, 24, 6, br)
	for y in range(14, 21):
		for x in range(6, 15):
			if Vector2(x + 0.5 - 10.5, y + 0.5 - 14.0).length() < 6.6:
				cv.fill(x, y, 0, x, y, 6, 0)
	# a mortar course of paint, the stone caps and the keystone
	cv.fill(0, 19, 0, 5, 19, 6, paint(LGREY))
	cv.fill(15, 19, 0, 20, 19, 6, paint(LGREY))
	cv.fill(0, 25, 0, 6, 27, 6, st)
	cv.fill(14, 25, 0, 20, 27, 6, st)
	cv.fill(9, 21, 0, 11, 24, 6, st)
	# the lantern: a chain from the keystone, a dark frame, yellow glass
	cv.fill(10, 18, 3, 10, 20, 3, paint(CHARCOAL))
	cv.fill(9, 15, 2, 11, 17, 4, paint(YELLOW_GLASS))
	cv.fill(9, 17, 2, 11, 17, 4, paint(CHARCOAL))
	cv.fill(9, 14, 2, 11, 14, 4, paint(CHARCOAL))
	# moss at the foot of the pillars
	for p: Vector3i in [Vector3i(1, 2, 1), Vector3i(2, 2, 5), Vector3i(16, 2, 1), Vector3i(19, 3, 5), Vector3i(4, 2, 6)]:
		cv.put(p.x, p.y, p.z, paint(GREEN))


static func _armchair(cv: Canvas, ox: int) -> void:
	## A chiseled wooden armchair with a woven cushion. 7 x 7 x 7.
	var wood := paint(BROWN)
	for c: Vector2i in [Vector2i(0, 1), Vector2i(6, 1), Vector2i(0, 6), Vector2i(6, 6)]:
		cv.fill(ox + c.x, 0, c.y, ox + c.x, 2, c.y, wood)
	cv.fill(ox, 2, 1, ox + 6, 2, 6, wood)
	cv.fill(ox + 1, 3, 2, ox + 5, 3, 6, paint(CORAL))
	cv.put(ox + 2, 3, 3, paint(PEACH))
	cv.put(ox + 4, 3, 5, paint(PEACH))
	cv.fill(ox, 3, 0, ox + 6, 6, 1, wood)         # the back
	cv.fill(ox + 1, 4, 1, ox + 5, 6, 1, paint(CORAL))
	cv.fill(ox + 3, 6, 0, ox + 3, 6, 0, 0)
	cv.fill(ox, 3, 1, ox, 4, 6, wood)             # the arms
	cv.fill(ox + 6, 3, 1, ox + 6, 4, 6, wood)


static func _anvil(cv: Canvas, ox: int) -> void:
	## A miniature anvil on a tree-stump workbench. 7 x 7 x 7.
	cv.cyl(ox + 3.5, 3.5, 3.0, 0, 3, paint(BROWN))
	cv.cyl(ox + 3.5, 3.5, 2.2, 3, 3, paint(PEACH))   # (the stump's rings)
	cv.cyl(ox + 3.5, 3.5, 1.2, 3, 3, paint(BROWN))
	cv.fill(ox + 2, 4, 2, ox + 4, 4, 4, paint(DGREY))
	cv.fill(ox + 1, 5, 1, ox + 6, 6, 5, paint(CHARCOAL))
	cv.fill(ox + 6, 6, 2, ox + 6, 6, 4, 0)
	cv.put(ox, 6, 3, paint(CHARCOAL))                 # the horn


static func _table(cv: Canvas, ox: int) -> void:
	## A carved table with a tankard and a wedge of cheese. 14 x 7 x 7.
	var wood := paint(BROWN)
	cv.fill(ox, 4, 0, ox + 13, 4, 6, wood)
	cv.fill(ox, 4, 0, ox + 13, 4, 0, paint(PEACH))
	for c: Vector2i in [Vector2i(1, 1), Vector2i(12, 1), Vector2i(1, 5), Vector2i(12, 5)]:
		cv.fill(ox + c.x, 0, c.y, ox + c.x, 3, c.y, wood)
	cv.fill(ox + 1, 1, 1, ox + 12, 1, 1, wood)
	cv.fill(ox + 3, 5, 2, ox + 4, 6, 3, paint(LGREY))   # the tankard
	cv.put(ox + 5, 6, 2, paint(LGREY))
	cv.put(ox + 3, 6, 2, paint(WHITE))
	cv.fill(ox + 8, 5, 2, ox + 11, 5, 4, paint(GOLD))   # the cheese
	cv.fill(ox + 9, 6, 2, ox + 11, 6, 3, paint(YELLOW))
	cv.put(ox + 10, 5, 4, 0)


static func _stool(cv: Canvas, ox: int) -> void:
	## A three-legged stool. 7 x 7 x 7.
	cv.cyl(ox + 3.5, 3.5, 2.6, 3, 3, paint(BROWN))
	for c: Vector2i in [Vector2i(2, 2), Vector2i(5, 2), Vector2i(3, 5)]:
		cv.fill(ox + c.x, 0, c.y, ox + c.x, 2, c.y, paint(BROWN))


static func _fountain(cv: Canvas, ox: int, oz: int) -> void:
	## A round stone basin of water with a standing cheese wheel on a
	## pedestal, water spouting from its middle hole. 21 x 21 x 21.
	var st := mat(Blocks.STONE)
	cv.cyl(ox + 10.5, oz + 10.5, 10.4, 0, 4, st)
	cv.cyl(ox + 10.5, oz + 10.5, 9.0, 2, 4, paint(BLUE_GLASS))
	cv.cyl(ox + 10.5, oz + 10.5, 10.4, 5, 5, st)
	cv.cyl(ox + 10.5, oz + 10.5, 9.4, 5, 5, 0)
	cv.cyl(ox + 10.5, oz + 10.5, 9.0, 4, 4, 0)
	cv.cyl(ox + 10.5, oz + 10.5, 2.0, 2, 8, st)        # the pedestal
	cv.cyl(ox + 10.5, oz + 10.5, 3.0, 8, 8, st)
	# the cheese wheel, standing on edge facing +z, holes right through
	for y in range(9, 21):
		for x in range(4, 18):
			var r := Vector2(x + 0.5 - (ox + 10.5 - ox), y + 0.5 - 14.5).length()
			if r <= 5.8:
				var k := paint(GOLD) if r > 4.9 else paint(YELLOW)
				cv.fill(ox + x, y, oz + 9, ox + x, y, oz + 12, k)
	for h: Vector3 in [Vector3(8, 16, 0), Vector3(13, 13, 0), Vector3(9, 11, 0), Vector3(12.5, 17.5, 0)]:
		cv.ellipsoid(Vector3(ox + h.x, h.y, oz + 10.5), Vector3(0.9, 0.9, 2.5), 0)
	# the spout: from the wheel's middle down into the basin
	cv.fill(ox + 10, 14, oz + 12, ox + 11, 14, oz + 14, paint(CYAN_GLASS))
	cv.fill(ox + 10, 5, oz + 15, ox + 11, 14, oz + 15, paint(CYAN_GLASS))
	cv.fill(ox + 9, 5, oz + 14, ox + 12, 5, oz + 17, paint(SKY))


static func _signpost(cv: Canvas, ox: int, oz: int) -> void:
	## A wooden post with three painted arrow boards: NEST (lime), CHEESE
	## (gold), VAULT (red). 7 x 14 x 7.
	cv.fill(ox + 3, 0, oz + 3, ox + 3, 13, oz + 3, paint(BROWN))
	cv.fill(ox + 2, 0, oz + 2, ox + 4, 0, oz + 4, paint(BROWN))
	cv.fill(ox, 11, oz + 3, ox + 5, 12, oz + 3, paint(LIME))       # NEST, pointing -x
	cv.put(ox, 13, oz + 3, 0)
	cv.fill(ox + 3, 8, oz, ox + 3, 9, oz + 6, paint(GOLD))         # CHEESE, pointing +z
	cv.put(ox + 3, 9, oz + 6, 0)
	cv.fill(ox + 1, 5, oz + 3, ox + 6, 6, oz + 3, paint(RED))      # VAULT, pointing +x
	cv.put(ox + 6, 6, oz + 3, 0)
	for y: int in [6, 9, 12]:                                     # (the lettering: a dark stripe)
		cv.put(ox + 2, y - 1 if y != 9 else y - 1, oz + 3, paint(CHARCOAL))


static func _corner_trim(cv: Canvas, ox: int) -> void:
	## A beveled stone block with a recessed panel. 7 x 7 x 7.
	var st := mat(Blocks.STONE)
	cv.fill(ox, 0, 0, ox + 6, 6, 6, st)
	for k in 7:   # all twelve edges bevelled
		for e: Vector3i in [Vector3i(k, 0, 0), Vector3i(k, 6, 0), Vector3i(k, 0, 6), Vector3i(k, 6, 6),
				Vector3i(0, k, 0), Vector3i(6, k, 0), Vector3i(0, k, 6), Vector3i(6, k, 6),
				Vector3i(0, 0, k), Vector3i(6, 0, k), Vector3i(0, 6, k), Vector3i(6, 6, k)]:
			cv.put(ox + e.x, e.y, e.z, 0)
	cv.fill(ox + 2, 2, 6, ox + 4, 4, 6, 0)
	cv.fill(ox + 2, 2, 5, ox + 4, 4, 5, paint(GREY))
	cv.put(ox + 3, 3, 5, paint(LGREY))


static func _gargoyle(cv: Canvas, ox: int) -> void:
	## A carved stone rat crouched on a wall bracket. 7 x 7 x 7.
	var st := mat(Blocks.STONE)
	cv.fill(ox, 0, 0, ox + 6, 6, 1, st)                         # the wall plate
	cv.fill(ox + 2, 0, 2, ox + 4, 1, 4, st)                     # the bracket
	cv.put(ox + 3, 0, 4, 0)
	cv.ellipsoid(Vector3(ox + 3.5, 3.2, 3.2), Vector3(2.0, 1.6, 1.6), st)   # the body
	cv.ellipsoid(Vector3(ox + 3.5, 4.6, 4.6), Vector3(1.4, 1.2, 1.4), st)   # the head
	cv.put(ox + 3, 4, 6, paint(PINK))
	cv.put(ox + 2, 5, 5, paint(BLACK))
	cv.put(ox + 4, 5, 5, paint(BLACK))
	cv.put(ox + 2, 6, 4, st)
	cv.put(ox + 4, 6, 4, st)


static func _window(cv: Canvas, ox: int) -> void:
	## A chamfered stone window frame round panes of glass. 7 x 7 x 7, a
	## frame two microvoxels deep at the back of the block.
	var st := mat(Blocks.STONE)
	cv.fill(ox, 0, 0, ox + 6, 6, 1, st)
	cv.fill(ox + 1, 1, 0, ox + 5, 5, 1, paint(SKY))
	cv.fill(ox + 1, 1, 1, ox + 5, 5, 1, 0)
	cv.fill(ox + 3, 1, 0, ox + 3, 5, 0, paint(BROWN))           # the muntins
	cv.fill(ox + 1, 3, 0, ox + 5, 3, 0, paint(BROWN))
	cv.put(ox + 1, 5, 0, st)
	cv.put(ox + 5, 5, 0, st)
	cv.put(ox, 6, 0, 0)
	cv.put(ox + 6, 6, 0, 0)
	cv.fill(ox, 0, 2, ox + 6, 0, 2, st)                         # the sill


static func _mosaic(cv: Canvas, ox: int) -> void:
	## A floor tile inlaid with a rat and a cheese. 7 x 2 x 7 of a block.
	var st := mat(Blocks.STONE)
	cv.fill(ox, 0, 0, ox + 6, 0, 6, st)
	for z in 7:
		for x in 7:
			var k := LGREY if (x + z) % 2 == 0 else WHITE
			if x == 0 or z == 0 or x == 6 or z == 6:
				k = MAROON
			cv.put(ox + x, 1, z, paint(k))
	for p: Vector2i in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(2, 4)]:
		cv.put(ox + p.x, 1, p.y, paint(GREY))     # the rat
	cv.put(ox + 4, 1, 2, paint(PINK))
	cv.put(ox + 4, 1, 4, paint(GOLD))             # the cheese
	cv.put(ox + 5, 1, 4, paint(GOLD))
	cv.put(ox + 5, 1, 5, paint(YELLOW))
