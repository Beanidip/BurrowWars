extends ArenaKit
## The Cheese Moon. A crust of porous yellow cheese-rock over the dirt and
## stone below: Swiss-cheese craters, hollowed cheese-rock mesas with arches
## through them, a canyon crossed by cheese bridges, and in the middle the
## terraced Meteor Impact Crater, its floor the open centre pad for the
## Celestial Moon Cheese, with a road ramp out of it toward each base. A
## cardboard moonbase dome, solar panels and a radio mast stand by each
## base; a lunar lander and a moon rover lie wrecked on the plain (both
## hollow dens); two crater sinkholes drop by ladder into crystal-lit pockets
## the caves join on to.
##   fixed: the impact crater and its ramps, the canyon and bridges, the
##   mesas, the dome, the wrecks, the crater field
##   shuffled: which craters are sinkholes, Swiss holes in the mesas, cheese
##   in the craters, the rover's cargo


const CRATERS := [Vector2i(20, 70), Vector2i(48, 34), Vector2i(12, 118), Vector2i(52, 116), Vector2i(12, 84)]
const MESAS := [[36, 6, 50, 20, 7], [6, 44, 19, 58, 8], [38, 94, 48, 106, 6], [4, 92, 16, 106, 6]]
const CANYON := [26, 31, 37, 106]     # x0, x1, z0, z1
var _sinks: Array = []


func build() -> void:
	ground(F - 1, paint(YELLOW), Blocks.DIRT, Blocks.STONE, 14)
	box(0, F - 3, 0, HALF - 1, F - 2, SZ - 1, paint(YELLOW))   # the cheese-rock crust
	for z in SZ:
		for x in HALF:
			if (x * 11 + z * 5) % 13 == 0:
				w.set_raw(x, F - 1, z, paint(GOLD))
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 7, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	scatter(Blocks.OBSIDIAN, 3, 3, 10, [Blocks.STONE], 2)
	# a low cheese-rock ridge round the map's edge
	box(0, F, 0, 0, F + 5, SZ - 1, paint(GOLD))
	box(0, F, 0, HALF - 1, F + 5, 0, paint(GOLD))
	box(0, F, SZ - 1, HALF - 1, F + 5, SZ - 1, paint(GOLD))
	base_pocket(paint(LGREY), 12, 21)
	_impact_crater()
	_canyon()
	for m: Array in MESAS:
		_mesa(m[0], m[1], m[2], m[3], m[4])
	_sinks = pick_n(range(CRATERS.size()), 2)
	for i in CRATERS.size():
		var c: Vector2i = CRATERS[i]
		_bowl(c.x + 0.5, c.y + 0.5, 6.0, 3, _sinks.has(i))
	_moonbase()
	_lander(5, 64)
	_rover(34, 24)


func _bowl(cx: float, cz: float, r: float, depth: int, sinkhole: bool) -> void:
	## A Swiss-cheese crater: a smooth bowl (never more than a step between
	## neighbours) with a raised rim; a sinkhole drops from its middle by
	## ladder to a crystal pocket the caves join (cave_links).
	var floor_y := F - 1 - depth
	for z in range(floori(cz - r - 2), ceili(cz + r + 2)):
		for x in range(floori(cx - r - 2), ceili(cx + r + 2)):
			if x < 1 or x >= HALF or z < 1 or z >= SZ - 1:
				continue
			var d := Vector2(x + 0.5 - cx, z + 0.5 - cz).length()
			if d <= r:
				var top := F - 1 - roundi(depth * (1.0 - (d / r) * (d / r)))
				box(x, top + 1, z, x, F + 4, z, Blocks.AIR)
				put(x, top, z, paint(YELLOW))
			elif d <= r + 1.5 and at(x, F, z) == Blocks.AIR:
				put(x, F, z, paint(GOLD))
	var ix := floori(cx)
	var iz := floori(cz)
	if sinkhole:
		cyl(cx, cz, 1.6, F - 12, floor_y, Blocks.AIR)
		ladder(ix - 1, iz, F - 12, floor_y)
		poi(cx, F - 12, cz)
	elif rng.randf() < 0.6:
		put(ix + 1, floor_y + 1, iz, Blocks.CHEESE)
		poi(cx, floor_y + 1, cz)


func cave_links() -> Array:
	var out: Array = []
	for i: int in _sinks:
		var c: Vector2i = CRATERS[i]
		out.append(Vector3(c.x + 0.5, F - 12, c.y + 0.5))
	return out


func _impact_crater() -> void:
	## The Meteor Impact Crater in the middle (the copy completes it): four
	## terraces one block apart down to a flat floor at F - 5, a raised rim,
	## and a road ramp straight out of it toward the base (the copy makes the
	## other one). The very middle is open sky: the Moon Cheese drops there.
	var c := 63.5
	for z in range(36, 92):
		for x in range(36, HALF):
			var d := Vector2(x + 0.5 - c, z + 0.5 - c).length()
			if d <= 20.0:
				var step := clampi(ceili((20.0 - d) / 3.0), 0, 4)
				var top := F - 1 - step
				box(x, top + 1, z, x, F + 8, z, Blocks.AIR)
				put(x, top, z, paint(YELLOW) if step < 4 else paint(LGREY))
			elif d <= 23.0:
				put(x, F, z, paint(GOLD))
				if d <= 21.5:
					put(x, F + 1, z, paint(YELLOW))
	# the road ramp out toward this side: a level 4-wide cut through the rim
	for x in range(36, 50):
		for z in range(62, 66):
			var d := absf(x + 0.5 - c)
			var top := F - 1 - clampi(ceili((20.0 - d) / 3.0), 0, 4)
			box(x, top + 1, z, x, F + 8, z, Blocks.AIR)
			put(x, top, z, paint(LGREY))
	cyl(c, c, 2.5, F - 5, F - 5, paint(WHITE))               # the impact point
	for k in 3:   # scorched shards round the floor
		var a := rng.randf() * TAU
		var p := Vector2(c + cos(a) * 7.0, c + sin(a) * 7.0)
		if p.x < HALF - 1:
			put(int(p.x), F - 4, int(p.y), Blocks.OBSIDIAN)
	poi(c, F - 4, c)


func _canyon() -> void:
	## A canyon down the plain, 6 wide and 5 deep, stairs up at each end and
	## two Swiss-cheese bridges over it.
	var x0: int = CANYON[0]
	var x1: int = CANYON[1]
	var z0: int = CANYON[2]
	var z1: int = CANYON[3]
	box(x0, F - 6, z0, x1, F + 6, z1, Blocks.AIR)
	box(x0, F - 7, z0, x1, F - 7, z1, paint(GOLD))
	stairs(x0, F - 6, z0 + 5, 0, -1, 5, x1 - x0 + 1, paint(YELLOW), F - 7)
	stairs(x0, F - 6, z1 - 5, 0, 1, 5, x1 - x0 + 1, paint(YELLOW), F - 7)
	for bz: int in [55, 82]:
		box(x0, F - 1, bz, x1, F - 1, bz + 2, paint(YELLOW))
		for k in 2:
			put(rng.randi_range(x0 + 1, x1 - 1), F - 1, bz + 1, Blocks.AIR)   # Swiss holes in the deck
		box(x0, F - 2, bz, x0, F - 2, bz + 2, paint(YELLOW))
		box(x1, F - 2, bz, x1, F - 2, bz + 2, paint(YELLOW))
	put(x0 + 2, F - 6, (z0 + z1) / 2, Blocks.CHEESE)
	poi((x0 + x1) / 2.0, F - 6, (z0 + z1) / 2.0)


func _mesa(x0: int, z0: int, x1: int, z1: int, h: int) -> void:
	## A hollowed cheese-rock mesa: Swiss holes through it, an arch tunnel
	## right through (3 wide, 3 tall), a den hollowed inside, stairs up the
	## side to its top.
	box(x0, F, z0, x1, F + h - 1, z1, paint(YELLOW))
	for k in 6:   # Swiss holes in the sides (shuffled)
		var side := rng.randi_range(0, 3)
		var hx := rng.randi_range(x0 + 2, x1 - 2) if side < 2 else (x0 if side == 2 else x1)
		var hz := rng.randi_range(z0 + 2, z1 - 2) if side >= 2 else (z0 if side == 0 else z1)
		ball(hx + 0.5, F + rng.randi_range(3, h - 2) + 0.5, hz + 0.5, rng.randf_range(1.0, 1.8), Blocks.AIR)
	var mz := (z0 + z1) / 2
	var mx := (x0 + x1) / 2
	box(x0, F, mz - 1, x1, F + 2, mz + 1, Blocks.AIR)       # the arch through
	box(x0, F + 3, mz - 1, x1, F + 3, mz + 1, paint(GOLD))
	box(mx - 2, F, z0 + 1, mx + 2, F + 2, mz - 2, Blocks.AIR)   # a den off the arch
	den(mx - 2, F, z0 + 1, mx + 2, F + 2, mz - 2, "junk", 1, 0.4)
	var steps := h
	for i in steps:   # a stair up the side, one block a step
		var sz := z1 - steps + 1 + i
		box(x0 - 2, F - 1, sz, x0 - 1, F + i, sz, paint(GOLD))
		box(x0 - 2, F + i + 1, sz, x0 - 1, F + i + 2, sz, Blocks.AIR)
	put(mx, F + h, mz + 2, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(mx, F + h, mz)
	poi(mx, F, mz)


func _moonbase() -> void:
	## A cardboard moonbase dome beside the base (a den inside), solar panels
	## on posts, a radio mast with a dish.
	var c := Vector2(10.5, 32.5)
	dome(c.x, F, c.y, 7.0, 7.0, paint(WHITE))
	dome(c.x, F, c.y, 6.0, 6.0, Blocks.AIR)
	box(16, F, 31, 17, F + 2, 33, Blocks.AIR)                # its door, facing the plain
	box(9, F - 1, 29, 12, F - 1, 36, paint(LGREY))
	den(7, F, 29, 13, F + 3, 36, "electronics", 1, 0.5)
	for p: Vector2i in [Vector2i(26, 4), Vector2i(26, 12)]:  # solar panels
		box(p.x, F, p.y, p.x, F + 1, p.y, paint(LGREY))
		box(p.x + 4, F, p.y, p.x + 4, F + 1, p.y, paint(LGREY))
		box(p.x - 1, F + 2, p.y - 2, p.x + 5, F + 2, p.y + 2, paint(NAVY))
		for x in range(p.x - 1, p.x + 6, 2):
			box(x, F + 2, p.y - 2, x, F + 2, p.y + 2, paint(SKY))
	box(24, F, 22, 24, F + 12, 22, paint(LGREY))             # the radio mast
	cyl(24.5, 22.5, 2.2, F + 13, F + 13, paint(WHITE))


func _lander(x0: int, z0: int) -> void:
	## A wrecked cardboard lunar lander on four legs: a hollow cabin (a den)
	## reached by a ladder up one leg, foil panels, an aerial.
	var y0 := F + 3
	for d: Vector2i in [Vector2i(0, 0), Vector2i(6, 0), Vector2i(0, 6), Vector2i(6, 6)]:
		box(x0 + d.x, F, z0 + d.y, x0 + d.x, y0 - 1, z0 + d.y, paint(LGREY))
	shell(x0, y0, z0, x0 + 6, y0 + 5, z0 + 6, paint(BROWN))
	for y in [y0 + 2, y0 + 3]:
		put(x0 + 6, y, z0 + 2, paint(GOLD))
		put(x0 + 6, y, z0 + 4, paint(GOLD))
	box(x0 + 6, y0 + 1, z0 + 3, x0 + 6, y0 + 3, z0 + 3, Blocks.AIR)   # the hatch
	ladder(x0 + 7, z0 + 3, F, y0)
	den(x0 + 1, y0 + 1, z0 + 1, x0 + 5, y0 + 4, z0 + 5, "electronics", 1, 0.3)
	box(x0 + 3, y0 + 6, z0 + 3, x0 + 3, y0 + 9, z0 + 3, paint(LGREY))
	poi(x0 + 3, y0 + 1, z0 + 3)


func _rover(x0: int, z0: int) -> void:
	## A wrecked moon rover: a hollow body on big wheels (a den you crawl into
	## from the back), its dish bent over; the cargo bay holds scrap or cheese.
	shell(x0, F + 1, z0, x0 + 7, F + 4, z0 + 4, paint(LGREY))
	for wx: int in [x0 + 1, x0 + 6]:
		hcyl("z", z0 - 1, z0 - 1, F + 1.0, wx + 0.5, 1.6, paint(CHARCOAL))
		hcyl("z", z0 + 5, z0 + 5, F + 1.0, wx + 0.5, 1.6, paint(CHARCOAL))
	box(x0, F + 2, z0 + 1, x0, F + 3, z0 + 3, Blocks.AIR)    # the back hatch
	box(x0 - 1, F, z0 + 1, x0 - 1, F, z0 + 3, paint(LGREY))  # a step up to it
	den(x0 + 1, F + 2, z0 + 1, x0 + 6, F + 3, z0 + 3, "junk", 0, 0.0)
	put(x0 + 5, F + 2, z0 + 2, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	box(x0 + 6, F + 5, z0 + 2, x0 + 6, F + 6, z0 + 2, paint(LGREY))
	cyl(x0 + 5.5, z0 + 2.5, 1.2, F + 7, F + 7, paint(WHITE))
	poi(x0 + 3, F + 2, z0 + 2)
