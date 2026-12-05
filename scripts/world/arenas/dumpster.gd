extends ArenaKit
## Giant Dumpster. Both bases inside a towering green steel bin. The floor is
## a bed of packed trash; on it lie cardboard boxes you walk through, cans and
## a bottle lying on their sides (tunnels), heaped bin bags, flattened
## cardboard sheets propped up as a second level with ramps up to them, and a
## stack of old tyres in the middle.
##   fixed: the walls, the trash bed's shape, the boxes, cans, bottle, the
##   cardboard deck and its ramps, the tyre stack
##   shuffled: pizza boxes (cheese), banana peels, extra bags, scrap (bottle
##   caps, foil), deposits in the trash bed


const JUNK := [BROWN, GREY, OLIVE, DGREY, PEACH]


func build() -> void:
	# the trash bed: packed junk with a gently rolling top
	var noise := FastNoiseLite.new()
	noise.seed = 7               # (the shape is fixed: only the details are shuffled)
	noise.frequency = 0.035
	for z in SZ:
		for x in HALF:
			var calm := clampf((Vector2(x - 10, z - 10).length() - 22.0) / 14.0, 0.0, 1.0)   # (level round the base)
			var h := F - 1 + int(round(noise.get_noise_2d(x, z) * 2.5 * calm))
			for y in range(1, h + 1):
				var id := Blocks.STONE if y < 12 else Blocks.DIRT
				if y == h:
					id = paint(JUNK[(x * 31 + z * 17) % JUNK.size()])
				w.set_raw(x, y, z, id)
	worms(6, 6, F - 8, 1.4)
	scatter(Blocks.CHEESE, 8, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 8, 4, F - 6, [Blocks.DIRT, Blocks.STONE], 2)
	# the bin's walls: green steel with ribs
	for side: Array in [[0, 0, 2, SZ - 1], [0, 0, HALF - 1, 2], [0, SZ - 3, HALF - 1, SZ - 1]]:
		box(side[0], 1, side[1], side[2], SY - 4, side[3], paint(GREEN))
		for y in range(F + 6, SY - 4, 8):
			box(side[0], y, side[1], side[2], y, side[3], paint(OLIVE))
	base_pocket(paint(GREY), 10, 22)
	_box_room(26, 30, 44, 44)
	_box_room(6, 70, 24, 88)
	_can(30, 60, 74, "x")
	_can(44, 96, 112, "z")
	hcyl("x", 8, 26, F + 3.0, 110.5, 3.5, paint(GREEN_GLASS), 2.5)      # the bottle
	hcyl("x", 4, 8, F + 3.0, 110.5, 1.6, paint(GREEN_GLASS), 0.6)      # its neck
	ball(26.5, F, 52.5, 6.0, paint(BLACK), 0.6, [Blocks.AIR])          # bin bags
	ball(48.5, F, 20.5, 5.0, paint(BLACK), 0.6, [Blocks.AIR])
	_lived_in_bag(26, 52, 6)
	_lived_in_bag(48, 20, 5)
	_deck()
	_tyres()
	# shuffled bits of rubbish
	var pizza: Vector2i = pick([Vector2i(30, 100), Vector2i(10, 46), Vector2i(48, 80)])
	box(pizza.x, F, pizza.y, pizza.x + 9, F, pizza.y + 9, paint(BROWN))
	box(pizza.x + 1, F + 1, pizza.y + 1, pizza.x + 8, F + 1, pizza.y + 8, paint(ORANGE))
	for i in 3:
		put(pizza.x + rng.randi_range(2, 7), F + 2, pizza.y + rng.randi_range(2, 7), Blocks.CHEESE)
	poi(pizza.x + 4, F + 2, pizza.y + 4)
	for p: Vector2i in pick_n([Vector2i(40, 12), Vector2i(14, 30), Vector2i(36, 50), Vector2i(20, 120), Vector2i(56, 44)], 2):
		for k in 6:                                                          # banana peels
			put(p.x + k, F + (1 if k == 0 or k == 5 else 0), p.y + absi(k - 3), paint(YELLOW))
	for p: Vector2i in pick_n([Vector2i(56, 10), Vector2i(36, 120), Vector2i(8, 60), Vector2i(58, 90)], 2):
		ball(p.x + 0.5, F, p.y + 0.5, rng.randf_range(4.0, 6.0), paint(BLACK), 0.6, [Blocks.AIR])
	bin_somewhere([Vector2i(40, 22), Vector2i(14, 50), Vector2i(50, 48), Vector2i(36, 84), Vector2i(14, 96), Vector2i(50, 116), Vector2i(36, 6)],
			6, paint(BROWN), {Blocks.SCRAP: 5, paint(GREY): 2, Blocks.STONE: 1, Blocks.OBSIDIAN: 1}, 2)   # a carton of caps and cans
	for p: Vector2i in pick_n([Vector2i(34, 10), Vector2i(18, 40), Vector2i(50, 64), Vector2i(30, 90), Vector2i(12, 100), Vector2i(54, 120)], 4):
		box(p.x, F, p.y, p.x + 1, F, p.y + 1, Blocks.SCRAP)               # bottle caps, crushed foil


func _box_room(x0: int, z0: int, x1: int, z1: int) -> void:
	## A cardboard box standing open-topped on the trash: a room with a
	## doorway on each side, a flap to climb to its rim.
	shell(x0, F - 1, z0, x1, F + 9, z1, paint(PEACH))
	box(x0 + 1, F + 9, z0 + 1, x1 - 1, F + 9, z1 - 1, Blocks.AIR)       # open top
	var mz := (z0 + z1) / 2
	var mx := (x0 + x1) / 2
	box(x0, F, mz - 1, x0, F + 2, mz + 1, Blocks.AIR)
	box(x1, F, mz - 1, x1, F + 2, mz + 1, Blocks.AIR)
	box(mx - 1, F, z0, mx + 1, F + 2, z0, Blocks.AIR)
	box(mx - 1, F, z1, mx + 1, F + 2, z1, Blocks.AIR)
	stairs(x1 + 9, F, z0 + 2, -1, 0, 9, 2, paint(BROWN), F - 1)        # a folded flap up to the rim
	put(mx, F, mz, Blocks.CHEESE)
	poi(mx, F, mz)
	den(x0 + 2, F, z0 + 2, x1 - 2, F + 7, z1 - 2, "paper", 0, 0.5)    # a cardboard squat
	chew(x0, F, z0, x1, F + 8, z1, 8, BROWN)


func _can(x: int, z0: int, z1: int, axis: String) -> void:
	## A can lying on its side: a tunnel with a red label round it and a
	## scrap ring-pull at one end.
	if axis == "x":
		hcyl("x", x, x + 14, F + 3.5, z0 + 0.5, 4.0, paint(LGREY), 3.0)
		hcyl("x", x + 4, x + 10, F + 3.5, z0 + 0.5, 4.0, paint(RED), 3.0)
		box(x, F - 1, z0 - 2, x + 14, F - 1, z0 + 3, paint(LGREY))
		box(x + 14, F + 6, z0, x + 14, F + 7, z0 + 1, Blocks.SCRAP)
	else:
		hcyl("z", z0, z1, F + 3.5, x + 0.5, 4.0, paint(LGREY), 3.0)
		hcyl("z", z0 + 5, z1 - 5, F + 3.5, x + 0.5, 4.0, paint(BLUE), 3.0)
		box(x - 2, F - 1, z0, x + 3, F - 1, z1, paint(LGREY))
		box(x, F + 6, z1, x + 1, F + 7, z1, Blocks.SCRAP)
	poi(x, F, z0)


func _deck() -> void:
	## Flattened cardboard propped on junk: a second level, 7 up, with ramps.
	box(30, F + 6, 76, 58, F + 6, 92, paint(PEACH))
	for p: Vector2i in [Vector2i(30, 76), Vector2i(57, 76), Vector2i(30, 91), Vector2i(57, 91)]:
		box(p.x, F, p.y, p.x, F + 5, p.y, paint(BROWN))
	stairs(30, F, 70, 0, 1, 7, 3, paint(BROWN), F - 1)              # up from the near side (onto the deck's edge)
	stairs(50, F, 99, 0, -1, 7, 3, paint(BROWN), F - 1)             # and from the far side
	box(42, F + 7, 82, 43, F + 7, 83, Blocks.CHEESE)
	poi(44, F + 7, 84)


func _tyres() -> void:
	## Three old tyres stacked in the middle of the bin (the copy completes
	## them): climb the treads, drop into the hollow middle.
	var c := 63.5
	for k in 3:
		var y0 := F + k * 4
		tube(c, c, 10.0, 4.5, y0, y0 + 3, paint(BLACK), -1)
		tube(c, c, 10.0, 9.0, y0 + 3, y0 + 3, paint(DGREY), -1)     # (the seam between two tyres)
	ladder(52, 63, F, F + 11)                                         # a frayed rope up the stack
	box(54, F, 63, 59, F + 2, 64, Blocks.AIR)                         # a split in the bottom tyre
	put(63, F, 63, Blocks.CHEESE)
	poi(c, F, c)


func _lived_in_bag(x: int, z: int, r: int) -> void:
	## A bin bag chewed open and lived in: a hollow of rubbish with a nest,
	## leftovers and bottle caps.
	ball(x + 0.5, F, z + 0.5, r - 1.8, Blocks.AIR, 0.6, [paint(BLACK)])
	for dx in range(2, r + 2):
		box(x + dx, F, z, x + dx, F + 1, z, Blocks.AIR)                  # the way in, through a tear
	bedding(x - r + 2, F, z - r + 2, x + r - 2, z + r - 2, [BROWN, PEACH, GREY, WHITE], 0.5)
	put(x - 1, F, z - 1, Blocks.CHEESE)
	put(x, F, z + 1, Blocks.SCRAP)
	put(x - 1, F, z + 1, Blocks.SCRAP)
	record_den(x - 2, F, z - 2, x + 2, z + 2)
