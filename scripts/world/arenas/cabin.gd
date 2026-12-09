extends ArenaKit
## Cabin in the Woods. A log cabin stands in a clearing in the middle of the
## woods, up on posts: under it a crawlspace you get into through gaps in the
## skirting, or down a trapdoor from inside. Inside: the stone chimney and its
## fire in the middle, bunk beds, a pantry of cheese; porch steps up to a door
## on each team's side. Round it pine woods over rolling ground, a creek with a
## log bridge, and a tool shed by each base.
##   fixed: the cabin (floor, walls, roof, chimney, doors, porches, bunks,
##   pantry), the creek and bridge, the sheds, the lie of the land
##   shuffled: where the pines and boulders stand, gaps in the skirting,
##   trapdoors, the pantry's stock, the shed's tools (scrap), toadstools


const CX0 := 44           # the cabin's footprint (x 44..83, z 48..79; the copy makes x >= 64)
const CZ0 := 48
const CZ1 := 79
const FLOOR := F + 4      # the cabin floor's top block (the crawlspace is under it)


func build() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.04
	for z in SZ:
		for x in HALF:
			var calm := clampf((Vector2(x - 10, z - 10).length() - 22.0) / 12.0, 0.0, 1.0)
			if x >= CX0 - 6 and z >= CZ0 - 8 and z <= CZ1 + 8:
				calm = 0.0                                                    # (a level clearing round the cabin)
			var h := F - 1 + int(round(noise.get_noise_2d(x, z) * 3.0 * calm))
			for y in range(1, h + 1):
				w.set_raw(x, y, z, Blocks.STONE if y < 14 else (Blocks.GRASS if y == h else Blocks.DIRT))
	worms(6, 6, F - 6, 1.4)
	scatter(Blocks.CHEESE, 7, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 13, [Blocks.STONE], 2)
	base_pocket(Blocks.GRASS, 10, 22)
	_creek()
	_cabin()
	_shed(28, 24)
	# the woods (shuffled): pines on the free spots, a few boulders, toadstools
	var sites: Array = []
	for z in range(6, SZ - 6, 9):
		for x in range(6, CX0 - 6, 9):
			if Vector2(x - 10, z - 10).length() > 26.0 and absi(z - _creek_z(x)) > 4 and not (x > 22 and x < 40 and z > 16 and z < 34):
				sites.append(Vector2i(x + rng.randi_range(-2, 2), z + rng.randi_range(-2, 2)))
	for p: Vector2i in pick_n(sites, int(sites.size() * 0.6)):
		var gy := w.surface_y(p.x, p.y)
		if at(p.x, gy - 1, p.y) == Blocks.GRASS:
			pine(p.x, gy, p.y, rng.randi_range(14, 22))
	for p: Vector2i in pick_n([Vector2i(30, 50), Vector2i(12, 60), Vector2i(36, 96), Vector2i(20, 112), Vector2i(50, 112), Vector2i(34, 8)], 3):
		ball(p.x + 0.5, w.surface_y(p.x, p.y), p.y + 0.5, rng.randf_range(2.5, 3.5), Blocks.STONE, 0.8)
	for p: Vector2i in pick_n([Vector2i(24, 44), Vector2i(8, 88), Vector2i(40, 120), Vector2i(16, 30)], 2):
		toadstool(p.x, w.surface_y(p.x, p.y), p.y, rng.randi_range(3, 5), 2.5)


func _creek_z(x: int) -> int:
	return 100 + int(8.0 * sin(x * 0.12))


func _creek() -> void:
	## A creek across the woods, two deep, with a log laid over it for a bridge.
	for x in range(1, HALF):
		var z := _creek_z(x)
		box(x, F - 4, z - 2, x, F + 6, z + 2, Blocks.AIR)
		box(x, F - 5, z - 2, x, F - 5, z + 2, Blocks.STONE)
		box(x, F - 4, z - 2, x, F - 3, z + 2, Blocks.WATER)
		box(x, F - 4, z - 3, x, F - 1, z - 3, Blocks.DIRT)
		box(x, F - 4, z + 3, x, F - 1, z + 3, Blocks.DIRT)
		put(x, F - 1, z - 3, Blocks.GRASS)                               # (grassy banks)
		put(x, F - 1, z + 3, Blocks.GRASS)
	var bx := 30
	hcyl("z", _creek_z(bx) - 5, _creek_z(bx) + 5, F - 0.5, bx + 0.5, 1.6, Blocks.WOOD)
	box(bx - 1, F, _creek_z(bx) - 5, bx + 1, F, _creek_z(bx) + 5, Blocks.AIR)
	box(bx - 1, F - 1, _creek_z(bx) - 5, bx + 1, F - 1, _creek_z(bx) + 5, Blocks.WOOD)
	poi(bx, F, _creek_z(bx))


func _cabin() -> void:
	# posts, skirting with gaps (shuffled), the floor
	box(CX0, F - 1, CZ0, HALF - 1, F - 1, CZ1, paint(BROWN))       # packed earth (loose dirt means something's under it)
	box(CX0, F, CZ0, HALF - 1, FLOOR + 30, CZ1, Blocks.AIR)
	for x in [CX0, CX0 + 8, CX0 + 16]:
		for z in range(CZ0, CZ1, 8):
			box(x, F, z, x + 1, FLOOR - 1, z + 1, Blocks.WOOD)
	box(CX0, F, CZ0, HALF - 1, FLOOR - 1, CZ0, Blocks.WOOD)
	box(CX0, F, CZ1, HALF - 1, FLOOR - 1, CZ1, Blocks.WOOD)
	box(CX0, F, CZ0, CX0, FLOOR - 1, CZ1, Blocks.WOOD)
	for gap: Vector2i in pick_n([Vector2i(CX0, 54), Vector2i(CX0, 66), Vector2i(CX0, 74), Vector2i(50, CZ0), Vector2i(58, CZ0)], 3):
		if gap.x == CX0:
			box(CX0, F, gap.y, CX0, F + 2, gap.y + 1, Blocks.AIR)
		else:
			box(gap.x, F, CZ0, gap.x + 1, F + 2, CZ0, Blocks.AIR)
	box(CX0, FLOOR, CZ0, HALF - 1, FLOOR, CZ1, Blocks.WOOD)
	# the log walls and the door on this side, porch steps up to it
	box(CX0, FLOOR + 1, CZ0, CX0 + 1, FLOOR + 12, CZ1, Blocks.WOOD)
	box(CX0, FLOOR + 1, CZ0, HALF - 1, FLOOR + 12, CZ0 + 1, Blocks.WOOD)
	box(CX0, FLOOR + 1, CZ1 - 1, HALF - 1, FLOOR + 12, CZ1, Blocks.WOOD)
	for y in range(FLOOR + 3, FLOOR + 12, 3):
		box(CX0, y, CZ0, CX0, y, CZ1, paint(BROWN))                     # the logs' grooves
	box(52, FLOOR + 1, CZ0, 55, FLOOR + 6, CZ0 + 1, Blocks.AIR)        # the door
	stairs(52, F, CZ0 - 5, 0, 1, 5, 4, Blocks.WOOD, F - 1)             # porch steps
	box(CX0, FLOOR + 5, 58, CX0 + 1, FLOOR + 8, 62, paint(GLASS))      # windows
	box(CX0, FLOOR + 5, 66, CX0 + 1, FLOOR + 8, 70, paint(GLASS))
	# the gable roof (ridge along x over the middle) and the gable end
	var mid := 63.5
	for z in range(CZ0 - 2, CZ1 + 3):
		var ry := FLOOR + 13 + int((15.5 - absf(z + 0.5 - mid)) * 0.75)
		box(CX0 - 2, ry, z, HALF - 1, ry, z, paint(MAROON))
		if z >= CZ0 and z <= CZ1:
			box(CX0, FLOOR + 13, z, CX0, ry - 1, z, Blocks.WOOD)               # the gable end
	# the chimney and fire in the middle (the copy completes them)
	# (the flue is open to the sky, so the Celestial Moon Cheese comes down
	# the chimney onto the hearth stones in the very middle)
	tube(mid, mid, 3.5, 1.5, FLOOR + 1, SY - 2, Blocks.STONE, Blocks.AIR)
	box(60, FLOOR + 1, 62, 62, FLOOR + 4, 65, Blocks.AIR)              # the hearth
	for z: int in [62, 65]:
		box(61, FLOOR + 1, z, 62, FLOOR + 1, z, Blocks.LAVA)           # the fire, either side of the way in
	box(60, FLOOR + 1, 62, 60, FLOOR + 1, 62, Blocks.STONE)            # its lip
	box(60, FLOOR + 1, 65, 60, FLOOR + 1, 65, Blocks.STONE)
	# bunk beds, a ladder up them
	# (the lumpy mattresses are stuffed with scrap, stones, obsidian - and a cheese)
	for y in [FLOOR + 4, FLOOR + 10]:
		box(46, y, 50, 51, y, 58, Blocks.WOOD)
		stash(46, y + 1, 50, 51, y + 2, 57, {paint(pick([RED, BLUE, GREEN])): 4, Blocks.SCRAP: 3, Blocks.STONE: 2, Blocks.OBSIDIAN: 1}, 1)
	ladder(52, 54, FLOOR + 1, FLOOR + 12)
	nest(48, FLOOR + 1, 54, SHREDS["fabric"])                           # a nest under the bottom bunk
	put(47, FLOOR + 1, 56, Blocks.SCRAP)
	put(49, FLOOR + 2, 51, Blocks.GLOW)
	secrets.append(["den", Vector3i(48, FLOOR + 1, 54)])
	# the pantry on the end wall: shelves, cheese on them (shuffled)
	for y in [FLOOR + 3, FLOOR + 7]:
		box(46, y, CZ1 - 3, 56, y, CZ1 - 2, Blocks.WOOD)
	for k in rng.randi_range(2, 3):
		put(rng.randi_range(47, 55), pick([FLOOR + 4, FLOOR + 8]), CZ1 - 2, Blocks.CHEESE)
	# trapdoors down to the crawlspace (shuffled)
	for p: Vector2i in pick_n([Vector2i(50, 64), Vector2i(56, 72), Vector2i(48, 70), Vector2i(56, 54)], 2):
		box(p.x, FLOOR, p.y, p.x + 1, FLOOR, p.y + 1, Blocks.AIR)
		ladder(p.x, p.y, F, FLOOR)
	put(52, F, 60, Blocks.CHEESE)
	poi(52, F, 60)
	den(54, F, 66, 58, F + 3, 76, "junk", 0, 0.6)                       # squatters in the crawlspace
	poi(50, FLOOR + 1, 64)


func _shed(x0: int, z0: int) -> void:
	## A tool shed: old tools in it (scrap), the door toward the cabin.
	var gy := w.surface_y(x0 + 3, z0 + 3)
	box(x0, gy - 1, z0, x0 + 8, gy - 1, z0 + 8, Blocks.WOOD)
	shell(x0, gy, z0, x0 + 8, gy + 8, z0 + 8, Blocks.WOOD)
	box(x0 + 8, gy, z0 + 3, x0 + 8, gy + 3, z0 + 5, Blocks.AIR)
	for i in 3:
		box(x0 + 1 + i * 2, gy, z0 + 1, x0 + 1 + i * 2, gy + rng.randi_range(2, 5), z0 + 1, Blocks.SCRAP)
	put(x0 + 4, gy, z0 + 6, Blocks.CHEESE)
	poi(x0 + 4, gy, z0 + 4)
	den(x0 + 2, gy + 1, z0 + 3, x0 + 6, gy + 6, z0 + 7, "junk", 0, 1.0)   # a nest among the tools (the shed's floor is at gy)
	wire(Vector3i(x0, gy + 4, z0 + 1), Vector3i(x0, gy + 4, z0 + 7), ORANGE)   # an extension lead, chewed
