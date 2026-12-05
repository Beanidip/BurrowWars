extends ArenaKit
## Giant Kitchen. A tiled floor; along each team's wall a run of cabinets
## 18 blocks tall under a granite counter, with a toe-kick tunnel under them
## and doors left open into their shelves. The counter holds the sink (full of
## water) and the stove; the fridge stands open at the end of the run; open
## shelving hangs above the counter; a round table stands in the middle.
## Raid at every height: the floor, inside the cabinets, along the counter,
## up on the shelves, in the fridge.
##   fixed: cabinets, counter, sink, stove, fridge, upper shelves, table, the
##   cookbook stairs and the towel ladder up to the counter
##   shuffled: which cabinet doors are open and what's inside, which burners
##   are on (lava), the cheese in the fridge, clutter on the floor


const CAB := [[29, 40], [42, 53], [55, 66], [68, 79], [81, 92], [94, 110]]


func build() -> void:
	ground(F - 1, paint(WHITE), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if (x / 3 + z / 3) % 2 == 1:
				w.set_raw(x, F - 1, z, paint(LGREY))
	worms(6, 6, F - 6, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 12, [Blocks.STONE], 2)
	box(0, F, 0, 1, SY - 4, SZ - 1, paint(PEACH))
	box(0, F, 0, HALF - 1, SY - 4, 1, paint(PEACH))
	box(0, F, SZ - 2, HALF - 1, SY - 4, SZ - 1, paint(PEACH))
	base_pocket(paint(WHITE), 12, 22)
	_cabinets()
	_sink()
	_stove()
	_fridge()
	_upper()
	_table()
	# up to the counter: a stack of cookbooks on a step stool, and a towel hung on the oven
	stairs(34, F, 36, -1, 0, 9, 3, paint(RED), F)
	stairs(25, F + 9, 36, -1, 0, 9, 3, paint(BLUE), F)
	ladder(17, 86, F, F + 18)
	bin_somewhere([Vector2i(8, 40), Vector2i(8, 48), Vector2i(8, 96), Vector2i(8, 104)], 5, paint(TEAL),
			{Blocks.SCRAP: 6, Blocks.STONE: 1, Blocks.OBSIDIAN: 1}, 2, F + 19)   # a caddy of cutlery on the counter
	# clutter on the floor (shuffled)
	var bowl: Vector2i = pick([Vector2i(30, 60), Vector2i(40, 100), Vector2i(50, 30)])
	tube(bowl.x + 0.5, bowl.y + 0.5, 3.5, 2.4, F, F + 1, paint(RED), Blocks.WATER)
	for p: Vector2i in pick_n([Vector2i(24, 50), Vector2i(36, 80), Vector2i(46, 112), Vector2i(28, 24), Vector2i(56, 96)], 2):
		put(p.x, F, p.y, Blocks.CHEESE)
		poi(p.x, F, p.y)
	var spill: Vector2i = pick([Vector2i(40, 46), Vector2i(26, 104), Vector2i(52, 120)])
	for k in 12:
		put(spill.x + rng.randi_range(-3, 3), F, spill.y + rng.randi_range(-3, 3), paint(YELLOW))
	var bucket: Vector2i = pick([Vector2i(52, 12), Vector2i(30, 118)])
	tube(bucket.x + 0.5, bucket.y + 0.5, 3.5, 2.5, F, F + 6, paint(YELLOW), -1)
	cyl(bucket.x + 0.5, bucket.y + 0.5, 2.5, F, F + 3, Blocks.WATER)


func _cabinets() -> void:
	## Lower cabinets along the wall, a toe-kick tunnel under their fronts,
	## a shelf inside each, some doors open (shuffled), the counter on top.
	box(2, F, 28, 15, F + 17, 111, Blocks.WOOD)
	box(14, F, 28, 15, F + 1, 111, Blocks.AIR)                         # toe kick
	box(2, F + 18, 27, 16, F + 18, 112, paint(DGREY))                  # granite counter (overhanging)
	var open := pick_n(range(CAB.size()), 3)
	for i in CAB.size():
		var z0: int = CAB[i][0]
		var z1: int = CAB[i][1]
		box(3, F + 2, z0, 13, F + 16, z1, Blocks.AIR)
		box(3, F + 9, z0, 13, F + 9, z1, Blocks.WOOD)
		if open.has(i) and i != 3:
			box(14, F + 2, z0 + 1, 15, F + 15, z1 - 1, Blocks.AIR)
			box(4, F + 2, z0 + 2, 6, F + 4, z0 + 3, Blocks.SCRAP)          # tins on the bottom
			put(rng.randi_range(4, 12), F + 10, rng.randi_range(z0 + 1, z1 - 1), Blocks.CHEESE)
			box(8, F + 10, z1 - 4, 11, F + 15, z1 - 2, paint(pick([ORANGE, YELLOW, RED])))   # a cereal box
			poi(10, F + 2, (z0 + z1) / 2)
	_cabinet_burrows(open)


func _cabinet_burrows(open: Array) -> void:
	## The rats have joined the cabinets into one burrow: a hole gnawed up
	## from the toe kick into each, holes through the walls between them low
	## and above the shelf, a way up through each shelf. The closed ones are
	## lived in (a den, cheese in the larder), under the sink is the junk.
	for i in CAB.size():
		var z0: int = CAB[i][0]
		var z1: int = CAB[i][1]
		var zc := (z0 + z1) / 2
		box(13, F, zc, 13, F + 1, zc, Blocks.AIR)                      # up from the toe kick
		ladder(13, zc, F, F + 1)
		if i != 3:                                                       # (not under the sink: the basin sits on that shelf)
			put(3, F + 9, z0, Blocks.AIR)
			ladder(3, z0, F + 2, F + 9)                                  # up through the shelf
		if i + 1 < CAB.size():                                           # through the wall to the next cabinet
			var wz: int = CAB[i + 1][0] - 1
			gnaw_hole(6, F + 2, wz, 7, F + 3, wz)
			if i != 3 and i + 1 != 3:
				gnaw_hole(9, F + 10, wz, 10, F + 11, wz)
		if open.has(i) and i != 3:
			continue
		if i == 3:   # under the sink: the pipes, a leak's mould, sponges and bottle caps
			box(8, F + 2, zc, 8, F + 10, zc, paint(LGREY))
			box(8, F + 4, zc, 11, F + 4, zc, paint(LGREY))
			den(4, F + 2, z0 + 1, 12, F + 7, z1 - 1, "junk")
		else:
			den(4, F + 2, z0 + 1, 12, F + 8, z1 - 1, "kitchen")
			for k in 2:                                                  # the larder shelf above: crackers, a cheese rind
				var c := Vector3i(rng.randi_range(5, 12), F + 10, rng.randi_range(z0 + 1, z1 - 1))
				if at(c.x, c.y, c.z) == Blocks.AIR:
					put(c.x, c.y, c.z, paint(pick([PEACH, YELLOW, GOLD])))


func _sink() -> void:
	box(3, F + 11, 68, 13, F + 11, 79, paint(LGREY))                   # the basin's bottom
	box(4, F + 12, 69, 13, F + 18, 78, Blocks.AIR)
	box(4, F + 12, 69, 13, F + 15, 78, Blocks.WATER)
	ladder(13, 73, F + 12, F + 18)                                     # climb out up the plughole chain
	box(2, F + 19, 73, 2, F + 27, 74, Blocks.SCRAP)                    # the tap
	box(2, F + 27, 73, 8, F + 27, 74, Blocks.SCRAP)
	box(8, F + 24, 73, 8, F + 26, 74, Blocks.SCRAP)


func _stove() -> void:
	## Four burners in the counter; one or two of them are on (lava).
	var burners := [Vector2i(6, 84), Vector2i(6, 90), Vector2i(12, 84), Vector2i(12, 90)]
	var lit := pick_n(range(4), rng.randi_range(1, 2))
	for i in 4:
		var b: Vector2i = burners[i]
		tube(b.x + 0.5, b.y + 0.5, 2.4, 1.3, F + 18, F + 18, paint(CHARCOAL), -1)
		if lit.has(i):
			cyl(b.x + 0.5, b.y + 0.5, 1.3, F + 18, F + 18, Blocks.LAVA)


func _fridge() -> void:
	## The fridge, door open: glass shelves with cheese on them, a ladder up
	## the front edge.
	shell(2, F, 113, 17, F + 30, 125, paint(WHITE))
	box(17, F + 1, 114, 17, F + 29, 124, Blocks.AIR)
	for y in [F + 8, F + 16, F + 24]:
		box(3, y, 114, 16, y, 124, paint(GLASS))
	for y: int in pick_n([F + 1, F + 9, F + 17, F + 25], 3):
		for k in 2:
			put(rng.randi_range(4, 14), y, rng.randi_range(115, 123), Blocks.CHEESE)
	ladder(17, 118, F, F + 24)
	poi(10, F + 9, 118)


func _upper() -> void:
	## Open shelving above the counter, reached by a ladder from the counter.
	shell(2, F + 22, 28, 8, F + 30, 60, Blocks.WOOD)
	box(8, F + 23, 29, 8, F + 29, 59, Blocks.AIR)
	box(3, F + 26, 29, 7, F + 26, 59, Blocks.WOOD)
	for p: int in pick_n([32, 38, 44, 50, 56], 3):
		box(3, F + 23, p, 4, F + 24, p + 1, Blocks.SCRAP)
	put(5, F + 27, pick([34, 46, 54]), Blocks.CHEESE)
	ladder(9, 44, F + 19, F + 22)
	poi(6, F + 23, 44)


func _table() -> void:
	## A round table in the middle of the kitchen (the copy completes it); a
	## chair at each team's side, a ladder from its seat to the tabletop.
	var c := 63.5
	cyl(c, c, 2.5, F, F + 14, Blocks.WOOD)
	cyl(c, c, 14.0, F + 15, F + 15, paint(WHITE))
	box(44, F + 7, 60, 49, F + 7, 67, Blocks.WOOD)                     # the chair's seat
	for p: Vector2i in [Vector2i(44, 60), Vector2i(49, 60), Vector2i(44, 67), Vector2i(49, 67)]:
		box(p.x, F, p.y, p.x, F + 6, p.y, Blocks.WOOD)
	box(44, F + 8, 60, 44, F + 16, 67, Blocks.WOOD)                    # its back
	stairs(46, F, 52, 0, 1, 8, 3, paint(GREEN), F)                     # a stool up to the seat (from the side)
	ladder(49, 63, F + 8, F + 15)
	put(60, F + 16, 60, Blocks.CHEESE)
	poi(c, F + 16, c)
