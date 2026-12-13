extends PackArena
## Living Room: Cat Attack (map pack 3; the Cat Attack modifier is always on
## here). A plank floor walled in by the room: a long sofa against each
## team's wall (tunnels through its cushions, dirt-plugged at the front), a
## coffee table standing on legs as a cliff-top lookout, and a conveyor lane
## down the middle of each half carrying cheese back toward the team's side
## (a Cheese Express already half built). The middle stays open floor.
##   fixed: the sofa, the coffee table, the conveyor lanes, the rug
##   shuffled: the cushion tunnels' contents, cheese left out, props


func build() -> void:
	floor_and_riches(paint(BROWN))
	for z in range(0, SZ, 4):   # the floorboards
		box(0, F - 1, z, HALF - 1, F - 1, z, paint(MAROON))
	box(0, F, 0, 1, F + 26, SZ - 1, paint(CORAL))               # wallpaper
	box(0, F, 0, HALF - 1, F + 26, 1, paint(CORAL))
	box(0, F, SZ - 2, HALF - 1, F + 26, SZ - 1, paint(CORAL))
	box(0, F + 14, 2, 1, F + 14, SZ - 3, paint(WHITE))          # a picture rail
	base_pocket(paint(BROWN), 12, 22)
	box(30, F - 1, 74, 46, F - 1, 106, paint(RED))              # a rug
	box(32, F - 1, 76, 44, F - 1, 104, paint(GOLD))
	_sofa()
	_table()
	for x in range(26, 61):                                     # the conveyor lane, home-bound
		put(x, F, 52, Blocks.CONV_XN)
		put(x, F, 53, Blocks.CONV_XN)
	surface_cheese([Vector2i(30, 30), Vector2i(50, 40), Vector2i(36, 112), Vector2i(56, 100), Vector2i(24, 70)], 3)
	hollow_segments(2, 6, F + 8, F + 16, [36, 52, 70, 84], 7, Vector2i(1, 0), "fabric", 3)
	box(42, F, 84, 49, F + 5, 91, paint(MAROON))                # an ottoman, hollow
	box(42, F + 5, 84, 49, F + 5, 91, paint(PINK))
	hollow(Vector3i(42, F, 84), Vector3i(49, F + 5, 91), Vector2i(-1, 0), "fabric")
	dress_set()
	burrow_dens("fabric")


func _sofa() -> void:
	## A long sofa against the wall: seat, back and arms; a tunnel through
	## the cushions end to end, its doors plugged with dirt; a stack of
	## magazines up to the seat.
	box(2, F, 30, 16, F + 7, 98, paint(BLUE))
	box(2, F + 8, 30, 6, F + 16, 98, paint(NAVY))
	box(2, F + 8, 30, 16, F + 11, 33, paint(NAVY))
	box(2, F + 8, 95, 16, F + 11, 98, paint(NAVY))
	box(7, F + 7, 34, 16, F + 7, 94, paint(SKY))                # the cushions
	walk_tunnel(Vector3(11, F, 36), Vector3(11, F, 92))
	for z: int in [40, 64, 88]:
		walk_tunnel(Vector3(16, F, z), Vector3(11, F, z), 2, 0)
		box(16, F, z, 16, F + 1, z, Blocks.DIRT)
	for z: int in pick_n([44, 54, 74, 84], 2):
		put(10, F, z, Blocks.SCRAP)
		put(12, F, z + 1, pick([Blocks.CHEESE, Blocks.SCRAP]))
	stairs(24, F, 62, -1, 0, 8, 3, paint(YELLOW), F)
	poi(11, F + 8, 64)


func _table() -> void:
	## A coffee table on four legs (a cliff over the room), a ladder up one
	## leg, a mug and a book on top.
	box(34, F + 10, 30, 50, F + 10, 46, Blocks.WOOD)
	for p: Vector2i in [Vector2i(34, 30), Vector2i(50, 30), Vector2i(34, 46), Vector2i(50, 46)]:
		box(p.x, F, p.y, p.x, F + 9, p.y, Blocks.WOOD)
	ladder(33, 38, F, F + 10)
	box(38, F + 11, 33, 42, F + 11, 38, paint(GREEN))           # a book on it
	put(46, F + 11, 42, Blocks.CHEESE)
	poi(42, F + 11, 40)
