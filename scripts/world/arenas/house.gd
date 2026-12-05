extends ArenaKit
## Inside a House. Each team's half: a living room (with the base in its
## corner) and a dining room behind it, both opening onto a long hallway down
## the middle of the house. Under the floorboards runs a crawlspace between
## the joists; the walls are hollow, with mouse holes into the cavity.
##   fixed: rooms, hallway, doorways, couch, dining table and chairs, bookshelf
##   shuffled: floor hatches into the crawlspace, mouse holes, cheese lost
##   under the couch, toy blocks, the potted plant, radiator scrap, deposits


func extra_resources() -> Array[int]:
	return []


func build() -> void:
	# --- foundation, crawlspace and floorboards (floor top at F - 1)
	ground(F - 1, Blocks.WOOD, Blocks.DIRT, Blocks.STONE, 14)
	box(0, F - 2, 0, HALF - 1, F - 1, SZ - 1, Blocks.WOOD)
	box(2, F - 6, 2, HALF - 1, F - 3, SZ - 3, Blocks.AIR)          # the crawlspace, 4 high
	for z in range(6, SZ - 4, 9):                                   # joists, with gaps to crawl through
		box(2, F - 6, z, HALF - 1, F - 3, z, Blocks.WOOD)
		for x in range(5, HALF, 11):
			box(x, F - 6, z, x + 2, F - 4, z, Blocks.AIR)
	worms(7, 6, F - 9, 1.4)
	scatter(Blocks.CHEESE, 8, 4, F - 8, [Blocks.DIRT, Blocks.STONE], 2)
	scatter(Blocks.SCRAP, 6, 4, F - 8, [Blocks.DIRT, Blocks.STONE], 2)
	# --- outer walls
	box(0, F, 0, 1, SY - 4, SZ - 1, Blocks.BRICK)
	box(0, F, 0, HALF - 1, SY - 4, 1, Blocks.BRICK)
	box(0, F, SZ - 2, HALF - 1, SY - 4, SZ - 1, Blocks.BRICK)
	# --- the hallway wall (x 48..51, hollow) and the wall between the rooms (z 60..63, hollow)
	_hollow_wall_x(48, 2, SZ - 3)
	_hollow_wall_z(60, 2, 47)
	# doorways (fixed): living room -> hallway, dining room -> hallway, between the rooms
	box(48, F, 26, 51, F + 15, 33, Blocks.AIR)
	box(48, F, 94, 51, F + 15, 101, Blocks.AIR)
	box(28, F, 60, 35, F + 15, 63, Blocks.AIR)
	# mouse holes into the wall cavities (shuffled)
	for z: int in pick_n([10, 18, 42, 52, 70, 80, 110, 118], 4):
		box(48, F, z, 48, F + 1, z + 1, Blocks.AIR)       # room side
		chew(47, F, z - 1, 48, F + 2, z + 2, 3, PEACH)
	for z: int in pick_n([22, 46, 76, 104], 2):          # nests in the wall cavity: shredded drywall paper, a stash
		for k in 10:
			var c := Vector3i(rng.randi_range(49, 50), F, z + rng.randi_range(-3, 3))
			if at(c.x, c.y, c.z) == Blocks.AIR and at(c.x, c.y + 1, c.z) == Blocks.AIR:
				put(c.x, c.y, c.z, paint(pick([WHITE, LGREY, PEACH])))
		put(49, F, z, Blocks.CHEESE)
		put(50, F, z + 1, Blocks.SCRAP)
		put(50, F + 2, z, Blocks.GLOW)
		secrets.append(["den", Vector3i(49, F + 1, z)])
	for z: int in pick_n([14, 38, 56, 66, 86, 106, 122], 4):
		box(51, F, z, 51, F + 1, z + 1, Blocks.AIR)       # hallway side
	for x: int in pick_n([6, 14, 22, 40, 44], 3):
		box(x, F, 60, x + 1, F + 1, 60, Blocks.AIR)
		box(x, F, 63, x + 1, F + 1, 63, Blocks.AIR)
	# --- floor hatches down to the crawlspace (shuffled), each with a ladder back up
	for p: Vector2i in pick_n([Vector2i(30, 12), Vector2i(40, 44), Vector2i(12, 50), Vector2i(20, 74), Vector2i(40, 116),
			Vector2i(56, 20), Vector2i(58, 80), Vector2i(56, 110)], 4):
		box(p.x, F - 2, p.y, p.x + 1, F - 1, p.y + 1, Blocks.AIR)
		ladder(p.x, p.y, F - 6, F - 1)
		poi(p.x, F, p.y)
	# --- the base corner of the living room
	base_pocket(Blocks.WOOD, 12, 22)
	_rug(18, 18, 42, 40, RED)
	_couch()
	_toys()
	_plant()
	# the toy chest, spilling over with scrap and odds and ends (somewhere open)
	bin_somewhere([Vector2i(30, 24), Vector2i(36, 32), Vector2i(6, 30), Vector2i(26, 68), Vector2i(38, 74), Vector2i(6, 100), Vector2i(40, 110)],
			6, paint(RED), {Blocks.SCRAP: 5, paint(YELLOW): 1, paint(BLUE): 1, paint(LIME): 1, Blocks.STONE: 2, Blocks.OBSIDIAN: 1}, 2)
	_dining()
	_bookshelf()
	# the hallway: a long runner rug and radiators (a little scrap each)
	_rug(54, 6, HALF - 1, SZ - 7, NAVY)
	for z: int in pick_n([16, 40, 72, 100], 2):
		box(53, F, z, 54, F + 5, z + 5, Blocks.SCRAP)
	poi(58, F, 64)


func _hollow_wall_x(x0: int, z0: int, z1: int) -> void:
	## A 4-thick drywall wall along z at x0..x0+3: two painted faces and a
	## cavity a rat can run along inside.
	box(x0, F, z0, x0 + 3, F + 26, z1, paint(WHITE))
	box(x0 + 1, F, z0, x0 + 2, F + 25, z1, Blocks.AIR)
	for z in range(z0 + 6, z1, 12):                                  # studs, with a gap at the bottom
		box(x0 + 1, F + 3, z, x0 + 2, F + 25, z, Blocks.WOOD)


func _hollow_wall_z(z0: int, x0: int, x1: int) -> void:
	box(x0, F, z0, x1, F + 26, z0 + 3, paint(WHITE))
	box(x0, F, z0 + 1, x1, F + 25, z0 + 2, Blocks.AIR)
	for x in range(x0 + 6, x1, 12):
		box(x, F + 3, z0 + 1, x, F + 25, z0 + 2, Blocks.WOOD)


func _rug(x0: int, z0: int, x1: int, z1: int, colour: int) -> void:
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var border := x == x0 or x == x1 or z == z0 or z == z1
			if at(x, F - 1, z) == Blocks.WOOD:
				put(x, F - 1, z, paint(GOLD if border else colour))


func _couch() -> void:
	## The couch: up on stubby legs with 3 blocks to chase about under it, the
	## seat 8 blocks up, a pillow stack to climb, cheese lost underneath.
	var x0 := 18
	var x1 := 40
	var z0 := 44
	var z1 := 55
	box(x0, F + 3, z0, x1, F + 6, z1 - 3, paint(TEAL))          # seat
	box(x0, F + 3, z1 - 2, x1, F + 14, z1, paint(TEAL))         # back
	box(x0, F + 7, z0, x0 + 2, F + 9, z1, paint(TEAL))          # arms
	box(x1 - 2, F + 7, z0, x1, F + 9, z1, paint(TEAL))
	for p: Vector2i in [Vector2i(x0, z0), Vector2i(x1 - 1, z0), Vector2i(x0, z1 - 1), Vector2i(x1 - 1, z1 - 1)]:
		box(p.x, F, p.y, p.x + 1, F + 2, p.y + 1, Blocks.WOOD)  # legs
	for x in range(x0 + 3, x1 - 2, 6):                             # cushion seams
		box(x, F + 6, z0, x, F + 6, z1 - 3, paint(SKY))
	stairs(x0 + 6, F, z0 - 7, 0, 1, 7, 3, paint(PEACH), F)       # the pillow stack up to the front of the seat
	for p: Vector2i in pick_n([Vector2i(24, 47), Vector2i(30, 50), Vector2i(35, 46), Vector2i(21, 52)], 2):
		put(p.x, F, p.y, Blocks.CHEESE)
	poi(29, F, 49)
	# inside: a den in the seat (a ladder up through a hole gnawed in its
	# underside), a shaft up inside the back to a hole on top, a peephole out
	# the front
	box(x0 + 1, F + 4, z0 + 1, x1 - 1, F + 5, z1 - 4, Blocks.AIR)
	gnaw_hole(27, F + 3, 48, 27, F + 3, 48)
	ladder(27, 48, F, F + 3)
	box(31, F + 4, z1 - 3, 31, F + 5, z1 - 2, Blocks.AIR)
	box(31, F + 4, z1 - 1, 32, F + 13, z1 - 1, Blocks.AIR)
	ladder(31, z1 - 1, F + 4, F + 14)
	gnaw_hole(35, F + 4, z0, 36, F + 5, z0)
	den(x0 + 2, F + 4, z0 + 1, x1 - 2, F + 5, z1 - 4, "fabric", 1)
	for k in 3:                                                    # lost down the cushions
		put(rng.randi_range(x0 + 2, x1 - 2), F + 4, z1 - 4, pick([Blocks.SCRAP, paint(GOLD), paint(YELLOW)]))


func _toys() -> void:
	var colours := [RED, YELLOW, BLUE, LIME, ORANGE, PURPLE]
	for p: Vector2i in pick_n([Vector2i(28, 8), Vector2i(36, 14), Vector2i(10, 34), Vector2i(26, 30), Vector2i(42, 24),
			Vector2i(14, 90), Vector2i(40, 76), Vector2i(8, 112)], 4):
		var s := rng.randi_range(2, 3)
		box(p.x, F, p.y, p.x + s - 1, F + s - 1, p.y + s - 1, paint(pick(colours)))


func _plant() -> void:
	var p: Vector2i = pick([Vector2i(42, 6), Vector2i(6, 38), Vector2i(42, 118)])
	shell(p.x, F, p.y, p.x + 4, F + 4, p.y + 4, paint(ORANGE), Blocks.DIRT)
	box(p.x + 1, F + 4, p.y + 1, p.x + 3, F + 4, p.y + 3, Blocks.GRASS)
	put(p.x + 2, F + 2, p.y + 2, Blocks.CHEESE)                     # a stash buried in the soil
	put(p.x + 1, F + 1, p.y + 3, Blocks.SCRAP)
	put(p.x + 3, F + 3, p.y + 1, Blocks.SCRAP)
	put(p.x + 2, F + 4, p.y + 2, Blocks.DIRT)                       # (the soil's been turned over: a sign)
	box(p.x + 4, F, p.y + 2, p.x + 4, F + 1, p.y + 2, Blocks.AIR)   # a hole gnawed in the pot
	put(p.x + 3, F, p.y + 2, Blocks.AIR)
	put(p.x + 3, F + 1, p.y + 2, Blocks.AIR)
	cyl(p.x + 2.5, p.y + 2.5, 0.6, F + 5, F + 12, paint(GREEN))
	ball(p.x + 2.5, F + 14, p.y + 2.5, 4.0, Blocks.LEAVES, 0.8, [Blocks.AIR])


func _dining() -> void:
	## The dining table, 15 blocks up, reached from a chair: a book stack to
	## the seat, a ladder up the chair back to the table edge. Cheese on top.
	var tx0 := 14
	var tx1 := 38
	var tz0 := 84
	var tz1 := 106
	var top := F + 14
	box(tx0, top, tz0, tx1, top + 1, tz1, paint(BROWN))
	for p: Vector2i in [Vector2i(tx0 + 1, tz0 + 1), Vector2i(tx1 - 2, tz0 + 1), Vector2i(tx0 + 1, tz1 - 2), Vector2i(tx1 - 2, tz1 - 2)]:
		box(p.x, F, p.y, p.x + 1, top - 1, p.y + 1, Blocks.WOOD)
	# the rats' own way up: a groove gnawed up the far leg, with a rope in it
	ladder(tx1 - 2, tz1 - 1, F, top + 1)
	chew(tx1 - 3, F, tz1 - 2, tx1 - 1, top - 1, tz1, 6, PEACH)
	# a chair at the near end: seat 7 up, back rising beside the table edge
	var cx := 22
	var cz := tz0 - 7
	box(cx, F + 6, cz, cx + 6, F + 6, cz + 5, Blocks.WOOD)
	for p: Vector2i in [Vector2i(cx, cz), Vector2i(cx + 6, cz), Vector2i(cx, cz + 5), Vector2i(cx + 6, cz + 5)]:
		box(p.x, F, p.y, p.x, F + 5, p.y, Blocks.WOOD)
	box(cx, F + 7, cz + 5, cx + 6, top, cz + 5, Blocks.WOOD)
	ladder(cx + 3, cz + 4, F + 7, top + 1)                          # up the chair back...
	box(cx + 2, top + 1, cz + 5, cx + 4, top + 1, tz0 - 1, paint(BROWN))   # ...onto a placemat bridge level with the tabletop
	stairs(cx - 7, F, cz + 2, 1, 0, 7, 2, paint(pick([NAVY, MAROON, OLIVE])), F)   # the book stack to the seat
	for i in 3:
		put(rng.randi_range(tx0 + 3, tx1 - 3), top + 2, rng.randi_range(tz0 + 3, tz1 - 3), Blocks.CHEESE)
	poi(26, top + 2, 95)


func _bookshelf() -> void:
	## A bookshelf on the outer wall, climbed by a ladder; books on its shelves,
	## a little scrap (paperclips) on one.
	var z0 := 112
	var z1 := 124
	box(2, F, z0, 7, F + 26, z1, Blocks.WOOD)
	for y in range(F + 1, F + 26, 6):
		box(3, y, z0 + 1, 7, y + 4, z1 - 1, Blocks.AIR)
		for z in range(z0 + 1, z1, 2):
			box(3, y, z, 4, y + rng.randi_range(2, 4), z, paint(pick([RED, NAVY, OLIVE, MAROON, TEAL])))
	box(3, F + 13, z1 - 2, 4, F + 13, z1 - 1, Blocks.SCRAP)
	den(5, F + 19, z0 + 1, 7, F + 23, z1 - 1, "paper", 0, 1.0)      # a reading nook on the top shelf
	ladder(8, z0 + 6, F, F + 25)
