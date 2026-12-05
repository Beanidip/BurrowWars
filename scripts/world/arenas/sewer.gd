extends ArenaKit
## Underground Sewer. Brick and stone under a city street. Each team's base
## sits in a brick chamber; a pipe and a side passage lead to the main drain -
## a big round tunnel with a water channel down the middle and ledges either
## side - which runs to the great cistern under the middle of the map: a
## round chamber with a ledge ring over a deep pool. An overflow chamber
## holds junk; manhole shafts climb to the street on top.
##   fixed: base chamber, main drain, cistern, overflow chamber, the pipes
##   shuffled: side tunnels, which manholes are open, plank crossings, junk
##   (scrap) piles, cheese on the ledges, lamps


const TOP := F + 16          # the street


func extra_resources() -> Array[int]:
	return [Blocks.BRICK]


func build() -> void:
	box(0, 1, 0, HALF - 1, 13, SZ - 1, Blocks.STONE)
	box(0, 14, 0, HALF - 1, TOP, SZ - 1, Blocks.BRICK)
	box(0, TOP, 0, HALF - 1, TOP, SZ - 1, paint(DGREY))                 # the street (asphalt)
	for z in range(4, SZ, 16):
		box(20, TOP, z, 21, TOP, z + 7, paint(WHITE))                     # road markings
	scatter(Blocks.SCRAP, 6, 3, 12, [Blocks.STONE], 2)
	scatter(Blocks.CHEESE, 8, 3, F - 6, [Blocks.STONE], 2)
	# the base chamber, and its two ways out
	base_pocket(Blocks.BRICK, 9, 22)
	hcyl("x", 18, 34, F + 2.5, 12.5, 2.6, Blocks.AIR)                     # a pipe to the drain
	box(18, F - 1, 10, 34, F - 1, 15, Blocks.BRICK)
	walk_tunnel(Vector3(14, F, 20), Vector3(33, F, 44), 3, 1)               # a passage to the drain
	# the main drain: a round tunnel along z with a water channel and ledges
	hcyl("z", 4, SZ - 5, F + 5.0, 38.5, 7.5, Blocks.AIR)
	box(31, F - 3, 4, 46, F - 1, SZ - 5, Blocks.BRICK)
	# the cross drain to the cistern, along the middle of the map
	hcyl("x", 44, HALF - 1, F + 4.0, 63.5, 6.0, Blocks.AIR)
	# the overflow chamber, off the far end of the drain
	box(8, F, 92, 28, F + 10, 120, Blocks.AIR)
	walk_tunnel(Vector3(28, F, 106), Vector3(32, F, 106), 3, 1)
	for y in [F + 4, F + 8]:
		box(8, y, 92, 11, y, 120, Blocks.BRICK)                           # ledges up the walls
	ladder(12, 100, F, F + 8)
	# rats' lodgings on the ledges: nests of sodden paper, a stash, a lamp
	for y: int in [F + 5, F + 9]:
		var nz := rng.randi_range(102, 106)
		for z in range(nz - 2, nz + 3):
			if rng.randf() < 0.8:
				put(8, y, z, paint(pick([WHITE, LGREY, OLIVE])))        # (against the wall: the ledge stays a path)
		put(8, y, nz + 3, Blocks.SCRAP)
		put(7, y + 1, nz, Blocks.GLOW)                                   # (a lamp in the wall)
		secrets.append(["den", Vector3i(10, y, nz)])
	put(9, F + 9, rng.randi_range(94, 98), Blocks.CHEESE)
	# side tunnels (shuffled)
	worms(6, F, F + 10, 1.3, Rect2i(6, 24, 50, 96))
	box_if(1, F - 1, 1, HALF - 1, F - 1, SZ - 2, Blocks.BRICK, [Blocks.AIR])   # (no holes in the walking floor)
	# the drain's channel and plank crossings (shuffled)
	box(36, F - 3, 4, 41, F - 1, SZ - 5, Blocks.WATER)
	for z: int in pick_n([26, 40, 52, 76, 90, 104, 116], 3):
		box(36, F - 1, z, 41, F - 1, z + 2, Blocks.WOOD)
	bin_somewhere([Vector2i(18, 96), Vector2i(20, 110), Vector2i(16, 104)], 6, paint(OLIVE),
			{Blocks.SCRAP: 5, Blocks.STONE: 2, Blocks.BRICK: 1, Blocks.OBSIDIAN: 1}, 2, F)   # a skip of junk in the overflow chamber
	_cistern()
	# manholes up to the street (shuffled), each a shaft with a ladder
	for p: Vector2i in pick_n([Vector2i(20, 20), Vector2i(33, 64), Vector2i(44, 30), Vector2i(44, 96), Vector2i(18, 108), Vector2i(56, 20)], 3):
		box(p.x, F, p.y, p.x + 1, TOP, p.y + 1, Blocks.AIR)
		ladder(p.x, p.y, F, TOP)
		poi(p.x, TOP + 1, p.y)
	# junk piles and cheese on the ledges, lamps on the walls
	for p: Vector2i in pick_n([Vector2i(33, 20), Vector2i(44, 50), Vector2i(33, 84), Vector2i(44, 112), Vector2i(14, 96), Vector2i(24, 116), Vector2i(50, 60)], 4):
		box(p.x, F, p.y, p.x + 1, F + rng.randi_range(0, 1), p.y + 2, Blocks.SCRAP)
	for p: Vector2i in pick_n([Vector2i(32, 30), Vector2i(45, 70), Vector2i(32, 100), Vector2i(20, 110), Vector2i(60, 58)], 3):
		put(p.x, F, p.y, Blocks.CHEESE)
		poi(p.x, F, p.y)
	for z in range(10, SZ - 8, 14):
		put(30, F + 6, z, Blocks.GLOW)
		put(47, F + 6, z + 7, Blocks.GLOW)


func _cistern() -> void:
	## The great cistern under the middle (the copy completes the circle): a
	## deep pool, a ledge ring at the floor level of the drains, four pillars,
	## and a ladder out of the water.
	var c := 63.5
	cyl(c, c, 17.0, F - 14, F + 12, Blocks.AIR)
	cyl(c, c, 17.0, F - 15, F - 15, Blocks.STONE)
	cyl(c, c, 12.0, F - 14, F - 6, Blocks.WATER)
	tube(c, c, 17.0, 12.0, F - 14, F - 1, Blocks.BRICK, -1)               # the ledge ring
	for p: Vector2 in [Vector2(52, 52), Vector2(52, 75)]:
		cyl(p.x, p.y, 1.6, F - 14, F + 12, Blocks.BRICK)
	ladder(52, 63, F - 5, F - 1)
	for a in 8:
		var ang := a * TAU / 8.0
		put(int(c + cos(ang) * 16.5), F + 4, int(c + sin(ang) * 16.5), Blocks.GLOW)
	poi(c - 14, F, c)
