extends PackArena
## Kitchen Counter: Toaster Wars (map pack 1). The whole arena is a granite
## worktop. Two raised counter lanes run the length of each half, with steps
## at both ends; a stainless sink is sunk into the counter, half full of
## water; a cabinet run along the back wall has a toe-kick hollow with
## dirt-plugged cubbies behind it. Each team's chrome toaster tower stands on
## its flank: climb the ladder inside to the top deck, where an angle spring
## in the toast slot flings you across the counter. A wooden cutting board
## fills the middle (the Celestial Moon Cheese lands on it).
##   fixed: the lanes, sink, cabinet run, toaster, cutting board
##   shuffled: which cubbies hold what, the cheese left out, the props


func build() -> void:
	floor_and_riches(paint(DGREY))
	for z in SZ:   # granite speckle
		for x in HALF:
			if (x * 7 + z * 13) % 11 == 0:
				w.set_raw(x, F - 1, z, paint(LGREY))
			elif (x * 5 + z * 3) % 17 == 0:
				w.set_raw(x, F - 1, z, paint(GREY))
	box(0, F, 0, 1, F + 24, SZ - 1, paint(WHITE))              # the tiled backsplash
	box(0, F, 0, HALF - 1, F + 24, 1, paint(WHITE))
	box(0, F, SZ - 2, HALF - 1, F + 24, SZ - 1, paint(WHITE))
	for y in range(F + 2, F + 24, 4):
		box(0, y, 2, 1, y, SZ - 3, paint(LGREY))                  # grout lines
	base_pocket(paint(DGREY), 12, 22)
	_cabinets()
	_lanes()
	_sink()
	_toaster()
	box(52, F - 1, 54, HALF - 1, F - 1, 73, Blocks.WOOD)        # the cutting board (the copy completes it)
	box(52, F - 1, 54, 52, F - 1, 73, paint(BROWN))
	surface_cheese([Vector2i(24, 40), Vector2i(36, 30), Vector2i(44, 100), Vector2i(56, 40), Vector2i(20, 112), Vector2i(48, 60)], 3)
	var crumbs: Vector2i = pick([Vector2i(40, 46), Vector2i(34, 96), Vector2i(54, 116)])
	for k in 10:
		var c := Vector2i(crumbs.x + rng.randi_range(-3, 3), crumbs.y + rng.randi_range(-3, 3))
		if at(c.x, F, c.y) == Blocks.AIR:
			put(c.x, F, c.y, paint(PEACH))
	hollow_segments(26, 31, F, F + 5, [34, 76, 88], 7, Vector2i(1, 0), "kitchen", 2)
	hollow_segments(40, 45, F, F + 5, [54, 70, 86], 7, Vector2i(-1, 0), "kitchen", 2)
	stock_room(Vector3i(16, F, 81), Vector3i(23, F, 91), 1, 2)
	dress_set()
	burrow_dens("kitchen")


func _cabinets() -> void:
	## A cabinet run along the back wall under a granite top, a toe-kick
	## hollow along its front, cubbies behind it plugged with dirt (shuffled
	## contents), a step stool of cookbooks up to the top.
	box(2, F, 30, 9, F + 8, 100, Blocks.WOOD)
	box(2, F + 9, 29, 10, F + 9, 101, paint(DGREY))
	box(8, F, 30, 9, F + 1, 100, Blocks.AIR)
	for z: int in pick_n([34, 46, 58, 70, 82, 94], 4):
		box(4, F, z, 7, F + 1, z + 2, Blocks.AIR)
		put(7, F, z + 1, Blocks.DIRT)
		put(7, F + 1, z + 1, Blocks.DIRT)
		put(4, F, z + 1, pick([Blocks.SCRAP, Blocks.CHEESE]))
		put(5, F, z, Blocks.SCRAP)
	stairs(20, F, 44, -1, 0, 10, 3, paint(RED), F)


func _lanes() -> void:
	## Two raised counter lanes (6 high) with steps up at both ends.
	for x0: int in [26, 40]:
		box(x0, F, 28, x0 + 5, F + 5, 102, paint(DGREY))
		box(x0, F + 5, 28, x0 + 5, F + 5, 102, paint(LGREY))
		stairs(x0, F, 22, 0, 1, 6, 6, paint(GREY), F)
		stairs(x0, F, 108, 0, -1, 6, 6, paint(GREY), F)
	box(32, F + 5, 62, 39, F + 5, 65, Blocks.WOOD)              # a breadboard bridge between them
	box(26, F, 60, 31, F + 1, 67, Blocks.AIR)                   # an arch under the first lane
	box(40, F, 40, 45, F + 1, 46, Blocks.AIR)                   # and under the second


func _sink() -> void:
	## A stainless basin sunk into the counter, half full of water, a ladder
	## up its side and a tall faucet arching over it.
	shell(48, F - 7, 80, 60, F - 1, 94, paint(LGREY))
	box(49, F - 6, 81, 59, F - 1, 93, Blocks.AIR)
	box(49, F - 6, 81, 59, F - 4, 93, Blocks.WATER)
	ladder(49, 87, F - 6, F - 1)
	ladder(59, 87, F - 6, F - 1)
	box(47, F, 87, 47, F + 12, 88, paint(LGREY))
	box(47, F + 12, 87, 53, F + 12, 88, paint(LGREY))
	box(53, F + 10, 87, 53, F + 11, 88, paint(LGREY))


func _toaster() -> void:
	## The chrome toaster tower: a ladder up inside it to the top deck, toast
	## sticking up out of the slots, and an angle spring in the open slot that
	## throws a rat out across the counter.
	shell(14, F, 80, 24, F + 16, 92, paint(LGREY))
	box(24, F, 85, 24, F + 1, 87, Blocks.AIR)                   # the way in
	ladder(15, 86, F, F + 16)
	box(17, F + 16, 82, 21, F + 16, 83, Blocks.AIR)             # a slot with toast in it
	box(17, F + 13, 82, 21, F + 15, 83, paint(PEACH))
	box(17, F + 17, 82, 21, F + 18, 83, paint(ORANGE))
	box(17, F + 16, 89, 21, F + 16, 90, Blocks.AIR)             # and another
	box(17, F + 15, 89, 21, F + 15, 90, paint(DGREY))
	put(22, F + 17, 86, Blocks.ASPRING_XP)                      # out of the toaster, over the counter
	box(25, F + 10, 85, 25, F + 11, 86, paint(BLACK))           # the lever
	poi(19, F + 17, 86)
