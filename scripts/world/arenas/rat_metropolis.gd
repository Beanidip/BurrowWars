extends ArenaKit
## Rat Metropolis. A rat-built city on cobbles: a wide boulevard and cross
## streets made for Cheese Express conveyor runs, hollow brick tenements two
## to four storeys tall (ladders up through every floor, dens on the landings,
## roofs you can walk), matchbox skybridges between the roofs, a clocktower,
## a tin-can water tower, and in the middle the Grand Cheese Plaza: a gold
## mosaic ring round an open centre pad for the Celestial Moon Cheese, with a
## carved fountain and a Cheese-King statue on each side. Street grates drop
## into brick storm-drain catacombs that run on into the caves. Each team's
## base is a tin-can citadel with two wide gates.
##   fixed: streets, plaza, tenements and their bridges, clocktower, citadel,
##   storm drains
##   shuffled: market stalls, which tenement floors hold dens, street bins,
##   cheese on the stalls and roofs, the water tower's roof


const STOREY := 5                 # floor to floor in a tenement
# the tenements: [x0, z0, x1, z1, storeys, wall block, door sides]
const BLOCKS := [
	[3, 34, 22, 56, 3, Blocks.BRICK, ["x1", "z0"]],
	[3, 70, 22, 92, 4, Blocks.BRICK, ["x1", "z1"]],
	[3, 104, 22, 124, 2, Blocks.STONE, ["x1", "z0"]],
	[34, 34, 46, 55, 3, Blocks.STONE, ["x0", "z1"]],
	[34, 70, 46, 92, 4, Blocks.BRICK, ["x0", "z0"]],
	[34, 104, 58, 124, 2, Blocks.BRICK, ["x0", "z0"]],
	[34, 3, 58, 21, 3, Blocks.STONE, ["x0", "z1"]],
]
const BOULEVARD := [25, 31]       # the boulevard's x range (it runs the length of the map)
const CROSS := [[25, 31], [61, 66], [96, 101]]   # cross streets' z ranges (x 0 to the plaza)


func build() -> void:
	ground(F - 1, paint(GREY), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if (x * 7 + z * 3) % 5 == 0:
				w.set_raw(x, F - 1, z, paint(LGREY))   # cobbles
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	# the city wall round the map
	box(0, F, 0, 0, F + 9, SZ - 1, Blocks.BRICK)
	box(0, F, 0, HALF - 1, F + 9, 0, Blocks.BRICK)
	box(0, F, SZ - 1, HALF - 1, F + 9, SZ - 1, Blocks.BRICK)
	base_pocket(paint(LGREY), 12, 21)
	_streets()
	_citadel()
	for b: Array in BLOCKS:
		_tenement(b[0], b[1], b[2], b[3], b[4], b[5], b[6])
	_skybridges()
	_clocktower(38, 84)
	_water_tower()
	_storm_drain()
	_plaza()
	# street furniture (shuffled): bins of scrap, a crate of cheese
	bin_somewhere([Vector2i(24, 58), Vector2i(32, 68), Vector2i(24, 102), Vector2i(32, 60), Vector2i(48, 100)],
			3, paint(GREEN), {Blocks.SCRAP: 5, paint(BROWN): 2}, 1)
	for p: Vector2i in pick_n([Vector2i(24, 40), Vector2i(32, 88), Vector2i(12, 98), Vector2i(50, 28), Vector2i(20, 64)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)


func _street(x0: int, z0: int, x1: int, z1: int, along_z: bool) -> void:
	## Asphalt with a dashed yellow line down the middle.
	box(x0, F - 1, z0, x1, F - 1, z1, paint(DGREY))
	if along_z:
		var mx := (x0 + x1) / 2
		for z in range(z0, z1 + 1):
			if z % 4 < 2:
				put(mx, F - 1, z, paint(YELLOW))
	else:
		var mz := (z0 + z1) / 2
		for x in range(x0, x1 + 1):
			if x % 4 < 2:
				put(x, F - 1, mz, paint(YELLOW))


func _streets() -> void:
	_street(BOULEVARD[0], 22, BOULEVARD[1], SZ - 2, true)
	for c: Array in CROSS:
		_street(22, c[0], 48, c[1], false)
	box(1, F - 1, 61, 24, F - 1, 66, paint(DGREY))        # the side street on to the west wall
	# zebra crossings where the cross streets meet the boulevard
	for c: Array in CROSS:
		for z in range(c[0], c[1] + 1):
			if z % 2 == 0:
				box(BOULEVARD[0] - 2, F - 1, z, BOULEVARD[0] - 1, F - 1, z, paint(WHITE))


func _citadel() -> void:
	## The base's tin-can citadel: a crenellated wall round the pocket with two
	## wide gates (one facing the approach, one up the boulevard) and a hollow
	## can tower at the corner, a ladder up inside it to the battlements.
	var can := paint(LGREY)
	box(22, F, 1, 23, F + 6, 23, can)
	box(1, F, 22, 23, F + 6, 23, can)
	for i in range(1, 24, 2):
		put(22, F + 7, i, can)
		put(i, F + 7, 22, can)
	box(22, F, 5, 23, F + 4, 14, Blocks.AIR)                 # the gate toward the approach
	box(5, F, 22, 14, F + 4, 23, Blocks.AIR)                 # the gate toward the boulevard
	box(22, F + 5, 5, 23, F + 5, 14, paint(GOLD))            # gilded lintels
	box(5, F + 5, 22, 14, F + 5, 23, paint(GOLD))
	tube(23.0, 23.0, 3.5, 2.0, F, F + 11, can, Blocks.AIR)
	cyl(23.0, 23.0, 3.5, F + 12, F + 12, can)
	box(22, F, 20, 22, F + 2, 21, Blocks.AIR)                # its door from inside the citadel
	box(20, F, 22, 21, F + 2, 22, Blocks.AIR)
	ladder(22, 22, F, F + 12)
	box(22, F + 13, 22, 22, F + 15, 22, paint(CHARCOAL))     # the flagpole
	box(23, F + 14, 22, 24, F + 15, 22, paint(GOLD))         # the cheese pennant


func _tenement(x0: int, z0: int, x1: int, z1: int, storeys: int, wall: int, doors: Array) -> void:
	## A hollow tenement: walls of `wall`, a wooden floor every STOREY blocks,
	## a ladder up through each floor (alternate corners, top rung flush), a
	## hatch to the roof, glass windows, chiselled doorways (3 wide, 3 tall) on
	## the street sides, a den on one or two of the landings.
	var roof := F + storeys * STOREY
	shell(x0, F - 1, z0, x1, roof, z1, wall)
	box(x0 + 1, F - 1, z0 + 1, x1 - 1, F - 1, z1 - 1, Blocks.WOOD)
	for i in range(1, storeys):
		box(x0 + 1, F + i * STOREY, z0 + 1, x1 - 1, F + i * STOREY, z1 - 1, Blocks.WOOD)
	for i in range(1, storeys + 1):
		var c := Vector2i(x0 + 1, z0 + 1) if i % 2 == 1 else Vector2i(x1 - 1, z1 - 1)
		var slab := F + i * STOREY
		put(c.x, slab, c.y, Blocks.AIR)
		ladder(c.x, c.y, F if i == 1 else F + (i - 1) * STOREY + 1, slab)
	# windows on every storey
	for i in storeys:
		var y := F + i * STOREY + 2
		for z in range(z0 + 3, z1 - 2, 4):
			put(x0, y, z, paint(GLASS))
			put(x1, y, z, paint(GLASS))
		for x in range(x0 + 3, x1 - 2, 4):
			put(x, y, z0, paint(GLASS))
			put(x, y, z1, paint(GLASS))
	# doorways on the street sides
	var mx := (x0 + x1) / 2
	var mz := (z0 + z1) / 2
	for d: String in doors:
		match d:
			"x0": box(x0, F, mz - 1, x0, F + 2, mz + 1, Blocks.AIR)
			"x1": box(x1, F, mz - 1, x1, F + 2, mz + 1, Blocks.AIR)
			"z0": box(mx - 1, F, z0, mx + 1, F + 2, z0, Blocks.AIR)
			"z1": box(mx - 1, F, z1, mx + 1, F + 2, z1, Blocks.AIR)
	# the parapet round the roof, a gap on each side
	var top := roof + 1
	for x in range(x0, x1 + 1):
		if absi(x - mx) > 1:
			put(x, top, z0, wall)
			put(x, top, z1, wall)
	for z in range(z0, z1 + 1):
		if absi(z - mz) > 1:
			put(x0, top, z, wall)
			put(x1, top, z, wall)
	# dens on some landings (shuffled), a cheese on the roof now and then
	for i: int in pick_n(range(storeys), mini(2, storeys)):
		var y := F + i * STOREY + 1 if i > 0 else F
		den(x0 + 3, y, z0 + 3, x1 - 3, y + 2, z1 - 3, "paper", 0, 0.3)
	if rng.randf() < 0.5:
		put(mx + 2, roof + 1, mz, Blocks.CHEESE)
	poi(mx, roof + 1, mz)
	poi(mx, F, mz)


func _skybridges() -> void:
	## Matchbox skybridges between the roofs over the boulevard: 3 wide, a
	## striker-red rail each side.
	_bridge(22, 34, F + 3 * STOREY, 44)
	_bridge(22, 34, F + 4 * STOREY, 80)


func _bridge(xa: int, xb: int, y: int, z: int) -> void:
	box(xa, y, z, xb, y, z + 2, paint(ORANGE))
	box(xa, y + 1, z - 1, xb, y + 1, z - 1, paint(RED))
	box(xa, y + 1, z + 3, xb, y + 1, z + 3, paint(RED))
	box(xa, y + 1, z, xb, y + 3, z + 2, Blocks.AIR)


func _clocktower(x: int, z: int) -> void:
	## A hollow clocktower on a tenement's roof: a doorway from the roof, a
	## ladder to the clock room (a den with a lookout), a clock face each side.
	var base := F + 4 * STOREY + 1
	shell(x, base - 1, z, x + 5, base + 9, z + 5, Blocks.BRICK)
	box(x + 2, base, z, x + 3, base + 1, z, Blocks.AIR)
	box(x + 1, base + 5, z + 1, x + 4, base + 5, z + 4, Blocks.WOOD)
	put(x + 4, base + 5, z + 4, Blocks.AIR)
	ladder(x + 4, z + 4, base, base + 5)
	for f: Vector3i in [Vector3i(x - 1, base + 7, z + 2), Vector3i(x + 6, base + 7, z + 2)]:
		box(f.x, f.y - 1, f.z, f.x, f.y + 1, f.z + 1, paint(WHITE))
		put(f.x, f.y, f.z, paint(BLACK))
	box(x + 2, base + 7, z, x + 3, base + 8, z, paint(GLASS))
	den(x + 1, base + 6, z + 1, x + 3, base + 8, z + 3, "junk", 1, 0.0)


func _water_tower() -> void:
	## A tin-can water tower on stilts on the low tenement's roof; a ladder up
	## a leg to the lid (shuffled: the lid holds a cheese or a scrap pile).
	var roof := F + 2 * STOREY + 1
	var c := Vector2(13.5, 114.5)
	for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		box(int(c.x) + d.x, roof, int(c.y) + d.y, int(c.x) + d.x, roof + 4, int(c.y) + d.y, Blocks.WOOD)
	cyl(c.x, c.y, 3.5, roof + 5, roof + 5, Blocks.SCRAP)
	tube(c.x, c.y, 3.5, 2.5, roof + 6, roof + 9, Blocks.SCRAP, Blocks.WATER)
	cyl(c.x, c.y, 3.5, roof + 10, roof + 10, Blocks.SCRAP)
	ladder(int(c.x) - 4, int(c.y), roof, roof + 10)
	put(int(c.x), roof + 11, int(c.y), Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(c.x, roof + 11, c.y)


func _storm_drain() -> void:
	## Brick catacombs under the boulevard: a 5-wide vaulted drain with a
	## gutter of water down the middle, grates (ramps) down from the street
	## at each end and a ladder grate halfway; the caves join it (cave_links).
	var x0: int = BOULEVARD[0]
	var x1: int = BOULEVARD[1]
	box(x0, F - 9, 34, x1, F - 3, 118, Blocks.BRICK)
	box(x0 + 1, F - 8, 35, x1 - 1, F - 5, 117, Blocks.AIR)
	box(x0 + 3, F - 9, 35, x0 + 3, F - 9, 117, Blocks.WATER)
	box(x0 + 3, F - 10, 35, x0 + 3, F - 10, 117, Blocks.BRICK)
	for z in range(36, 117, 8):
		put(x0, F - 6, z, Blocks.GLOW)
	walk_tunnel(Vector3(x0 + 2.5, F, 26), Vector3(x0 + 2.5, F - 8, 42), 3, 1)
	walk_tunnel(Vector3(x0 + 4.5, F, 124), Vector3(x0 + 4.5, F - 8, 108), 3, 1)
	var g := Vector2i(x0 + 1, 80)
	box(g.x, F - 4, g.y, g.x, F - 1, g.y, Blocks.AIR)
	ladder(g.x, g.y, F - 8, F - 1)
	box(x0 + 2, F - 1, 79, x0 + 2, F - 1, 81, paint(CHARCOAL))   # the grate round it
	for z: int in LINKS:   # side passages west, down to where the caves join on
		walk_tunnel(Vector3(x0 + 1.5, F - 8, z + 0.5), Vector3(x0 - 4.5, F - 11, z + 0.5), 3, 1)
	poi(x0 + 3, F - 8, 60)


const LINKS := [56, 100]          # where the drain's side passages lead off (z)


func cave_links() -> Array:
	return LINKS.map(func(z: int) -> Vector3: return Vector3(BOULEVARD[0] - 4.5, F - 11, z + 0.5))


func _plaza() -> void:
	## The Grand Cheese Plaza: a gold mosaic ring (the copy completes it) round
	## an open centre pad, the carved fountain and a Cheese-King statue on its
	## plinth, two lantern arches at the side street's mouth, market stalls.
	var c := 63.5
	for z in range(44, 84):
		for x in range(44, HALF):
			var d := Vector2(x + 0.5 - c, z + 0.5 - c).length()
			if d <= 17.0:
				var ring := int(d) % 4
				put(x, F - 1, z, paint(GOLD if ring == 0 else (YELLOW if ring == 2 else PEACH)))
				box(x, F, z, x, F + 6, z, Blocks.AIR)
	cyl(c, c, 3.0, F - 1, F - 1, paint(WHITE))               # the centre pad
	box(54, F, 72, 57, F, 75, Blocks.STONE)                  # the statue's plinth
	dress("cheese_king_statue", Vector3i(55, F + 1, 73), 1, 0)
	dress("cheese_fountain_signpost", Vector3i(51, F, 52), 0, 0)
	dress("beveled_arch_lantern", Vector3i(47, F, 59), 0, 0)
	dress("beveled_arch_lantern", Vector3i(47, F, 67), 0, 0)
	poi(c, F, c)
	for p: Vector2i in pick_n([Vector2i(56, 47), Vector2i(48, 70), Vector2i(58, 80), Vector2i(50, 46)], 2):
		_stall(p.x, p.y)


func _stall(x: int, z: int) -> void:
	## A market stall: four posts, a striped awning, a counter with cheese.
	if not clear_at(x + 1, z + 1, 1, 4):
		return
	for d: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
		box(x + d.x, F, z + d.y, x + d.x, F + 2, z + d.y, Blocks.WOOD)
	var stripe: int = pick([RED, GREEN, BLUE, ORANGE])
	for k in 3:
		box(x + k, F + 3, z, x + k, F + 3, z + 2, paint(stripe if k % 2 == 0 else WHITE))
	put(x + 1, F, z + 1, Blocks.WOOD)
	put(x + 1, F + 1, z + 1, Blocks.CHEESE)
	poi(x + 1, F, z + 1)
