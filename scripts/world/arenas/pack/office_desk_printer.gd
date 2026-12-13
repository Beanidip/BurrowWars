extends PackArena
## Office Desk: Printer Pads (map pack 5). A teal cutting mat with its grid,
## split by canyons of stacked hardcover books (ladders up their spines,
## sticky-note bridges across the tops). On each team's flank a desktop
## printer: stairs up to its lid, where an angle spring in the paper tray
## launches a rat down the long open alley toward the middle - glide on in
## with the Paper Airplane. The middle of the mat stays clear.
##   fixed: the book canyons and bridges, the printer
##   shuffled: which book stacks are taller, the cheese left out, props


func build() -> void:
	floor_and_riches(paint(TEAL))
	for z in range(0, SZ, 8):   # the cutting mat's grid
		box(0, F - 1, z, HALF - 1, F - 1, z, paint(MINT))
	for x in range(0, HALF, 8):
		box(x, F - 1, 0, x, F - 1, SZ - 1, paint(MINT))
	base_pocket(paint(TEAL), 12, 22)
	_books(30, 26, 58)
	_books(30, 70, 104)
	_books(44, 30, 50)
	_books(44, 78, 100)
	box(36, F + 11, 40, 43, F + 11, 42, paint(YELLOW))          # sticky-note bridges
	box(36, F + 11, 88, 43, F + 11, 90, paint(YELLOW))
	_printer()
	surface_cheese([Vector2i(24, 40), Vector2i(38, 64), Vector2i(52, 64), Vector2i(24, 112), Vector2i(56, 112), Vector2i(40, 116)], 3)
	hollow_segments(30, 35, F, F + 11, [34, 44], 7, Vector2i(-1, 0), "paper", 1)
	hollow_segments(30, 35, F, F + 11, [78, 88], 7, Vector2i(-1, 0), "paper", 1)
	hollow_segments(44, 49, F, F + 11, [34, 40], 7, Vector2i(1, 0), "paper", 1)
	hollow_segments(44, 49, F, F + 11, [82, 88], 7, Vector2i(1, 0), "paper", 1)
	hollow(Vector3i(4, F, 56), Vector3i(14, F + 5, 70), Vector2i(0, -1), "paper", 2, 3)
	dress_set()
	burrow_dens("paper")


func _books(x0: int, z0: int, z1: int) -> void:
	## A row of hardcover books lying in a stack 12 high, cloth colours in
	## bands, a ladder up its spine at each end.
	var colours := [RED, NAVY, GREEN, MAROON, OLIVE, PURPLE]
	var top := F + 11
	for y in range(F, top + 1, 2):
		box(x0, y, z0, x0 + 5, mini(y + 1, top), z1, paint(pick(colours)))
		box(x0 + 5, y, z0, x0 + 5, mini(y + 1, top), z1, paint(WHITE))   # the page edges
	ladder(x0 - 1, z0 + 2, F, top)
	ladder(x0 - 1, z1 - 2, F, top)
	poi(x0 + 2, top + 1, (z0 + z1) / 2)


func _printer() -> void:
	## The printer on the flank: stairs up to its lid, the output tray, and an
	## angle spring in the paper tray pointing down the alley.
	box(4, F, 56, 14, F + 6, 70, paint(WHITE))
	box(5, F + 6, 57, 13, F + 6, 69, paint(LGREY))
	box(15, F + 2, 58, 17, F + 2, 68, paint(LGREY))             # the output tray
	box(15, F + 3, 59, 16, F + 3, 67, paint(WHITE))             # paper in it
	put(13, F + 3, 69, paint(LIME))                             # its light
	stairs(21, F, 52, -1, 0, 7, 3, paint(LGREY), F)
	box(14, F + 7, 52, 14, F + 9, 54, Blocks.AIR)
	put(12, F + 7, 63, Blocks.ASPRING_XP)
	poi(9, F + 7, 63)
