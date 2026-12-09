extends ArenaKit
## Stoner's Basement. A concrete floor, cinder-block walls. In the middle, the
## long coffee table, 13 blocks up, with the bong standing in its centre and
## an ashtray at each end - climbed by a wobbly stack of magazines and pizza
## boxes, or a ladder up a leg. Each team has a couch facing the table (room
## to chase about under it; cheese and coins lost down the cushions), an old
## CRT TV glowing on its stand (VHS tapes inside; climb up on top), and a
## peace-sign poster on its wall.
##   fixed: table, bong, ashtrays, couches, TVs, posters, the climbs
##   shuffled: what's lost in the couch, the bean bag, the lava lamp, pizza
##   boxes, beer cans (scrap), laundry, the sump drains


func build() -> void:
	ground(F - 1, Blocks.STONE, Blocks.DIRT, Blocks.STONE, 14)
	worms(7, 6, F - 6, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 12, [Blocks.STONE], 2)
	box(0, F, 0, 1, F + 30, SZ - 1, Blocks.BRICK)
	box(0, F, 0, HALF - 1, F + 30, 1, Blocks.BRICK)
	box(0, F, SZ - 2, HALF - 1, F + 30, SZ - 1, Blocks.BRICK)
	base_pocket(Blocks.STONE, 10, 22)
	_table()
	_couch()
	_tv()
	_poster(37, F + 19)
	# shuffled stuff lying about
	var bag: Vector2i = pick([Vector2i(30, 8), Vector2i(10, 40), Vector2i(26, 100)])
	ball(bag.x + 0.5, F + 2, bag.y + 0.5, 5.0, paint(PURPLE), 0.6)
	_bean_bag(bag)
	var lamp: Vector2i = pick([Vector2i(30, 42), Vector2i(18, 84)])
	box(lamp.x - 2, F, lamp.y - 2, lamp.x + 2, F + 6, lamp.y + 2, Blocks.WOOD)     # a side table
	_drawer(lamp)
	cyl(lamp.x + 0.5, lamp.y + 0.5, 1.2, F + 7, F + 13, paint(29))                 # orange glass...
	put(lamp.x, F + 9, lamp.y, Blocks.GLOW)                                          # ...with blobs glowing in it
	put(lamp.x, F + 11, lamp.y, Blocks.GLOW)
	for p: Vector2i in pick_n([Vector2i(24, 70), Vector2i(48, 100), Vector2i(10, 116), Vector2i(36, 14)], 2):
		box(p.x, F, p.y, p.x + 9, F, p.y + 9, paint(WHITE))
		box(p.x + 1, F + 1, p.y + 1, p.x + 8, F + 1, p.y + 8, paint(ORANGE))
		put(p.x + 4, F + 2, p.y + 4, Blocks.CHEESE)
		poi(p.x + 4, F + 2, p.y + 4)
	for p: Vector2i in pick_n([Vector2i(32, 30), Vector2i(20, 60), Vector2i(50, 44), Vector2i(36, 92), Vector2i(14, 104), Vector2i(56, 116)], 3):
		cyl(p.x + 0.5, p.y + 0.5, 1.0, F, F + 3, Blocks.SCRAP)                    # empty cans
	for p: Vector2i in pick_n([Vector2i(8, 50), Vector2i(40, 110), Vector2i(54, 20)], 2):
		ball(p.x + 0.5, F, p.y + 0.5, 3.5, paint(pick([BLUE, LIME, PINK, GREY])), 0.6, [Blocks.AIR])   # laundry
	for p: Vector2i in pick_n([Vector2i(30, 50), Vector2i(12, 92), Vector2i(44, 118), Vector2i(56, 34)], 2):
		box(p.x, F - 6, p.y, p.x + 1, F - 1, p.y + 1, Blocks.AIR)                # a sump drain to the tunnels
		box(p.x, F - 7, p.y, p.x + 1, F - 7, p.y + 1, Blocks.STONE)
		ladder(p.x, p.y, F - 6, F - 1)
		walk_tunnel(Vector3(p.x, F - 6, p.y), Vector3(p.x + 8, F - 8, p.y + 6), 2, 1)


func _table() -> void:
	## The coffee table (the copy completes it), the bong in its middle, an
	## ashtray at this end, and two ways up.
	box(42, F + 12, 50, HALF - 1, F + 13, 77, Blocks.WOOD)
	for p: Vector2i in [Vector2i(42, 50), Vector2i(42, 76)]:
		box(p.x, F, p.y, p.x + 1, F + 11, p.y + 1, Blocks.WOOD)
	ladder(41, 52, F, F + 13)
	stairs(28, F, 62, 1, 0, 7, 3, paint(RED), F)                       # magazines...
	stairs(35, F + 7, 62, 1, 0, 7, 3, paint(WHITE), F)                 # ...and pizza boxes
	# a bong either side of the table's middle (the middle itself is left open
	# to the sky: the Celestial Moon Cheese lands on the table top there)
	var c := 63.5
	for bz: float in [56.5, 70.5]:
		var out := -1 if bz < c else 1                                    # (the stem points away from the middle)
		cyl(c, bz, 4.0, F + 14, F + 17, paint(GREEN_GLASS))            # the bong: a flask...
		cyl(c, bz, 2.8, F + 15, F + 16, Blocks.WATER)                  # ...of water...
		tube(c, bz, 2.0, 1.0, F + 18, F + 30, paint(GREEN_GLASS), Blocks.AIR)   # ...and a tall neck
		tube(c, bz, 2.4, 1.0, F + 30, F + 30, paint(CYAN_GLASS), -1)
		var z0 := int(bz) + out * 4
		for i in 4:                                                      # the stem and bowl
			put(63, F + 17 + i, z0 + out * i, Blocks.SCRAP)
		box(62, F + 21, mini(z0 + out * 3, z0 + out * 5), 63, F + 21, maxi(z0 + out * 3, z0 + out * 5), paint(DGREY))
	# the ashtray, butts and ash in it
	cyl(50.5, 58.5, 3.0, F + 14, F + 14, paint(DGREY))
	tube(50.5, 58.5, 3.0, 2.2, F + 15, F + 15, paint(DGREY), -1)
	box(49, F + 15, 57, 51, F + 15, 57, paint(WHITE))
	put(52, F + 15, 57, paint(ORANGE))
	put(50, F + 15, 59, paint(BLACK))
	put(49, F + 15, 60, paint(GREY))
	put(56, F + 14, 66, Blocks.CHEESE)
	poi(56, F + 14, 64)


func _couch() -> void:
	## A couch facing the table: on legs with 3 blocks to chase about under
	## it, the seat 7 up, pillows to climb, things lost down the cushions.
	box(38, F + 3, 27, HALF - 1, F + 6, 36, paint(MAROON))             # seat
	box(38, F + 3, 24, HALF - 1, F + 16, 26, paint(MAROON))            # back
	box(38, F + 7, 24, 40, F + 9, 36, paint(MAROON))                   # arms
	box(HALF - 3, F + 7, 24, HALF - 1, F + 9, 36, paint(MAROON))
	for p: Vector2i in [Vector2i(38, 24), Vector2i(HALF - 2, 24), Vector2i(38, 35), Vector2i(HALF - 2, 35)]:
		box(p.x, F, p.y, p.x + 1, F + 2, p.y + 1, Blocks.WOOD)
	for x in range(44, HALF - 3, 7):
		box(x, F + 6, 27, x, F + 6, 36, paint(16))                      # cushion seams
	stairs(48, F, 43, 0, -1, 7, 3, paint(ORANGE), F)                   # pillows up to the seat
	var spots := pick_n([Vector2i(42, 30), Vector2i(47, 33), Vector2i(52, 29), Vector2i(56, 34), Vector2i(59, 30)], 4)
	put(spots[0].x, F + 6, spots[0].y, Blocks.CHEESE)
	put(spots[1].x, F + 6, spots[1].y, Blocks.CHEESE)
	put(spots[2].x, F + 6, spots[2].y, Blocks.SCRAP)
	put(spots[3].x, F + 6, spots[3].y, Blocks.SCRAP)
	put(50, F, 30, Blocks.CHEESE)                                       # one rolled right under
	poi(50, F, 30)
	# inside the couch: a den in the seat between the springs (a ladder up
	# through a hole gnawed in its underside), a shaft up the back to a hole
	# on top, a peephole out the front
	box(39, F + 4, 28, HALF - 2, F + 5, 35, Blocks.AIR)
	for x in range(42, HALF - 2, 5):
		box(x, F + 4, 28, x, F + 5, 28, Blocks.SCRAP)                   # the springs
	gnaw_hole(52, F + 3, 32, 52, F + 3, 32)
	ladder(52, 32, F, F + 3)
	box(45, F + 4, 25, 46, F + 15, 25, Blocks.AIR)
	box(45, F + 4, 26, 45, F + 5, 27, Blocks.AIR)
	ladder(45, 25, F + 4, F + 16)
	box(45, F + 16, 25, 45, F + 16, 25, Blocks.LADDER)
	gnaw_hole(57, F + 4, 36, 58, F + 5, 36)
	den(39, F + 4, 29, HALF - 2, F + 5, 35, "fabric", 1)
	for k in 3:                                                          # coins and crumbs down the back of the cushions
		put(rng.randi_range(40, HALF - 3), F + 4, 29, pick([Blocks.SCRAP, paint(GOLD), paint(PEACH)]))


func _tv() -> void:
	## An old CRT TV on a stand of VHS tapes against the side wall; a cable
	## to climb onto the stand, a ladder up its side to the top.
	box(2, F, 56, 14, F + 8, 71, Blocks.WOOD)
	box(3, F + 1, 57, 14, F + 7, 70, Blocks.AIR)
	for z in range(58, 70, 2):
		box(3, F + 1, z, 5, F + 3, z, paint(BLACK))                       # the tapes
	box(2, F + 9, 57, 13, F + 22, 70, paint(CHARCOAL))
	box(13, F + 11, 59, 13, F + 20, 68, Blocks.GLOW)                     # the screen
	for i in 8:                                                          # rabbit ears
		put(7, F + 23 + i, 63 - i, Blocks.SCRAP)
		put(7, F + 23 + i, 64 + i, Blocks.SCRAP)
	# inside the set: valves, wires and old parts (scrap, stone, obsidian) with
	# cheese hidden in it; a panel off the back by the ladder to climb in at
	box(3, F + 10, 58, 12, F + 21, 69, Blocks.AIR)
	stash(3, F + 10, 58, 12, F + 13, 69, {Blocks.SCRAP: 4, Blocks.STONE: 3, paint(BLACK): 2, Blocks.OBSIDIAN: 1}, 3)
	box(4, F + 14, 57, 11, F + 18, 57, Blocks.AIR)
	put(6, F + 19, 63, Blocks.GLOW)
	den(4, F + 14, 59, 11, F + 21, 68, "electronics")
	for z: int in [59, 64, 68]:
		wire(Vector3i(2, F + 10, z), Vector3i(2, F + 21, z), pick([RED, YELLOW, BLUE]))    # cables down the back of the set
	gnaw_hole(10, F + 22, 66, 10, F + 22, 66)                           # a hole chewed in the top: drop in
	ladder(8, 55, F, F + 8)
	ladder(8, 56, F + 9, F + 22)
	put(int(pick([5, 9])), F + 23, int(pick([60, 66])), Blocks.CHEESE)
	poi(8, F + 23, 60)


func _poster(cx: int, cy: int) -> void:
	## A peace-sign poster on the back wall.
	box(cx - 11, cy - 11, 2, cx + 11, cy + 11, 2, paint(PURPLE))
	for y in range(cy - 11, cy + 12):
		for x in range(cx - 11, cx + 12):
			var d := Vector2(x - cx, y - cy)
			var ring := d.length() >= 7.6 and d.length() <= 9.0
			var stem := x == cx and d.length() <= 9.0
			var legs := y < cy and absi(absi(x - cx) - (cy - y)) == 0 and d.length() <= 8.5
			if ring or stem or legs:
				put(x, y, 2, paint(WHITE))


func _bean_bag(p: Vector2i) -> void:
	## The bean bag's been chewed open and lived in: a hollow full of beans.
	ball(p.x + 0.5, F + 3.0, p.y + 0.5, 3.6, Blocks.AIR)
	box(p.x - 4, F - 1, p.y - 4, p.x + 4, F - 1, p.y + 4, paint(PURPLE))   # (its bottom: the floor stays a floor)
	for dx in range(1, 7):
		box(p.x + dx, F, p.y, p.x + dx, F + 2, p.y, Blocks.AIR)           # the way in, chewed through the side
	bedding(p.x - 3, F, p.y - 3, p.x + 3, p.y - 2, [WHITE, LGREY], 0.6)   # spilled beans (clear of the way in)
	put(p.x - 1, F, p.y + 1, Blocks.CHEESE)
	put(p.x - 2, F, p.y, paint(PINK))
	put(p.x - 2, F, p.y + 1, paint(PINK))
	record_den(p.x - 2, F, p.y - 2, p.x + 2, p.y + 2)


func _drawer(p: Vector2i) -> void:
	## The side table's drawer, pulled half out and full of junk: batteries
	## (scrap), a lighter, a snack.
	box(p.x - 1, F + 1, p.y - 1, p.x + 1, F + 3, p.y + 1, Blocks.AIR)
	gnaw_hole(p.x + 2, F + 1, p.y, p.x + 2, F + 2, p.y)
	box(p.x + 3, F, p.y - 1, p.x + 3, F, p.y + 1, Blocks.WOOD)           # the drawer front, on the floor
	put(p.x - 1, F + 1, p.y - 1, Blocks.SCRAP)
	put(p.x - 1, F + 1, p.y + 1, Blocks.SCRAP)
	put(p.x - 1, F + 2, p.y - 1, paint(RED))
	put(p.x, F + 1, p.y + 1, Blocks.CHEESE)
	put(p.x + 1, F + 3, p.y, Blocks.GLOW)
	secrets.append(["den", Vector3i(p.x, F + 1, p.y)])
