extends ArenaKit
## The Bedroom. Floorboards over a joist crawlspace, wallpapered walls with
## a baseboard (mouse-holes in it drop to the crawlspace, which runs on into
## the caves). Along each team's side: a giant bed (blanket top 16 up) with a
## pleated blanket draped down as a ramp, a ladder up a leg and a dark
## under-bed hollow full of dust bunnies; a dresser with its drawers pulled
## out in steps (sock-drawer dens, ladders from drawer to drawer); a stack of
## hardcover books with a den hollowed in it; toy-block towers joined by a
## ruler bridge; a shoebox den; a toy chest by the base; and a desk lamp
## whose head is an overlook. The woven rug in the middle is left open for
## the Celestial Moon Cheese.
## The furniture's insides are painted blocks (dyed dirt): rats can tunnel
## and chisel through the mattress, the books and the boxes.
##   fixed: bed, dresser, lamp, books, toy blocks, shoebox, toy chest, rug,
##   crawlspace
##   shuffled: which drawers are dens, dust bunnies, dice on the rug, cheese
##   on the furniture


const BED := [3, 38, 23, 74]          # x0, z0, x1, z1
const CRAWL_Y := F - 3                # where a rat stands in the joist crawlspace


func build() -> void:
	ground(F - 1, Blocks.WOOD, Blocks.DIRT, Blocks.STONE, 14)
	for z in range(0, SZ, 4):
		box(0, F - 1, z, HALF - 1, F - 1, z, paint(BROWN))   # the gaps between the boards
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	# the walls: wallpaper over a white baseboard
	box(0, F, 0, 1, F + 28, SZ - 1, paint(LAVENDER))
	box(0, F, 0, HALF - 1, F + 28, 1, paint(LAVENDER))
	box(0, F, SZ - 2, HALF - 1, F + 28, SZ - 1, paint(LAVENDER))
	box(1, F, 2, 1, F + 1, SZ - 3, paint(WHITE))
	box(2, F, 1, HALF - 1, F + 1, 1, paint(WHITE))
	box(2, F, SZ - 2, HALF - 1, F + 1, SZ - 2, paint(WHITE))
	base_pocket(Blocks.WOOD, 12, 21)
	_crawlspace()
	_rug()
	_bed()
	_dresser()
	_lamp()
	_books(8, 96)
	_toy_blocks()
	_shoebox(40, 104)
	_toy_chest()
	for p: Vector2i in pick_n([Vector2i(28, 30), Vector2i(36, 72), Vector2i(26, 112), Vector2i(56, 28), Vector2i(40, 90)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)


func _crawlspace() -> void:
	## The joist crawlspace under the boards: corridors 3 wide and 2 tall,
	## joists across them, mouse-holes in the baseboard ramping down into it.
	for c: Array in [[7, 9, 24, 122], [44, 46, 26, 122]]:
		box(c[0], CRAWL_Y, c[2], c[1], CRAWL_Y + 1, c[3], Blocks.AIR)
		box(c[0], CRAWL_Y - 1, c[2], c[1], CRAWL_Y - 1, c[3], Blocks.WOOD)
	for z: int in [64, 110]:
		box(7, CRAWL_Y, z, 46, CRAWL_Y + 1, z + 2, Blocks.AIR)
		box(7, CRAWL_Y - 1, z, 46, CRAWL_Y - 1, z + 2, Blocks.WOOD)
	for z in range(26, 122, 6):   # joist posts along the walls
		put(6, CRAWL_Y, z, Blocks.WOOD)
		put(10, CRAWL_Y, z, Blocks.WOOD)
		put(43, CRAWL_Y, z, Blocks.WOOD)
		put(47, CRAWL_Y, z, Blocks.WOOD)
	for z in range(28, 122, 12):
		put(6, CRAWL_Y + 1, z, Blocks.GLOW)
	for z: int in [52, 114]:      # mouse-holes in the baseboard
		walk_tunnel(Vector3(2.5, F, z + 0.5), Vector3(8.5, CRAWL_Y, z + 0.5), 2, 1)
	poi(8, CRAWL_Y, 64)


func cave_links() -> Array:
	return [Vector3(8.5, CRAWL_Y, 90.5), Vector3(45.5, CRAWL_Y, 40.5)]


func _rug() -> void:
	## The woven rug round the middle (the copy completes it): diamonds in red,
	## blue, yellow and teal; dice tossed on it (shuffled).
	var c := 63.5
	for z in range(44, 84):
		for x in range(44, HALF):
			var d := absf(x + 0.5 - c) + absf(z + 0.5 - c)
			put(x, F - 1, z, paint([RED, BLUE, YELLOW, TEAL, CORAL][int(d / 3.0) % 5]))
	box(44, F - 1, 44, 44, F - 1, 83, paint(WHITE))          # the fringe
	for p: Vector2i in pick_n([Vector2i(48, 72), Vector2i(54, 46), Vector2i(46, 60), Vector2i(56, 80)], 2):
		box(p.x, F, p.y, p.x + 2, F + 2, p.y + 2, paint(WHITE))
		put(p.x + 1, F + 2, p.y + 1, paint(BLACK))          # a pip on top, one on a side
		put(p.x, F + 1, p.y + 1, paint(BLACK))
	poi(c, F, c)


func _bed() -> void:
	## A giant bed: legs, slats, a mattress (diggable all through), a blanket
	## (top at F + 16) draped down the side as a ramp, a pillow, a headboard
	## you can climb to its lookout, and the dark hollow under it.
	var x0: int = BED[0]
	var z0: int = BED[1]
	var x1: int = BED[2]
	var z1: int = BED[3]
	for d: Vector2i in [Vector2i(x0, z0), Vector2i(x1 - 1, z0), Vector2i(x0, z1 - 1), Vector2i(x1 - 1, z1 - 1)]:
		box(d.x, F, d.y, d.x + 1, F + 5, d.y + 1, Blocks.WOOD)
	box(x0, F + 6, z0, x1, F + 7, z1, Blocks.WOOD)
	box(x0, F + 8, z0, x1, F + 13, z1, paint(WHITE))
	box(x0, F + 14, z0 + 6, x1, F + 16, z1, paint(BLUE))
	for z in range(z0 + 6, z1 + 1, 3):
		box(x0, F + 16, z, x1, F + 16, z, paint(SKY))        # the pleats
	box(x0 + 2, F + 14, z0 + 1, x1 - 2, F + 17, z0 + 5, paint(WHITE))   # the pillow
	box(x0 - 1, F, z0 - 2, x1 + 1, F + 22, z0 - 1, Blocks.WOOD)        # the headboard
	for x in range(x0 - 1, x1 + 2, 2):
		put(x, F + 23, z0 - 2, Blocks.WOOD)                  # its lookout rail
	ladder(12, z0, F + 14, F + 22)                           # up from the pillow to it
	box(x0 - 1, F, z1 + 1, x1 + 1, F + 17, z1 + 1, Blocks.WOOD)        # the footboard
	box(x0 + 2, F, z1 + 1, x0 + 4, F + 2, z1 + 1, Blocks.AIR)          # a gnawed hole under it
	# the blanket draped down the side, a ladder up a leg
	stairs(x1 + 17, F, 56, -1, 0, 17, 4, paint(BLUE))
	ladder(x1 + 1, z1 - 4, F, F + 16)
	# under the bed: dust bunnies (shuffled), a den
	for p: Vector2i in pick_n([Vector2i(8, 44), Vector2i(18, 48), Vector2i(10, 66), Vector2i(19, 70), Vector2i(6, 58)], 3):
		ball(p.x + 0.5, F + 1.0, p.y + 0.5, 1.4, paint(LGREY), 0.7)
	den(9, F, 52, 17, F + 4, 62, "fabric", 1, 0.5)
	if rng.randf() < 0.6:
		put(rng.randi_range(x0 + 3, x1 - 3), F + 17, rng.randi_range(z0 + 8, z1 - 2), Blocks.CHEESE)
	poi((x0 + x1) / 2.0, F + 17, (z0 + z1) / 2.0)
	poi((x0 + x1) / 2.0, F, (z0 + z1) / 2.0)


func _dresser() -> void:
	## A dresser against the wall, its four drawers pulled out further the
	## lower they are: climb from drawer to drawer by the ladders on their
	## fronts, and up to the top; some drawers are sock-drawer dens.
	var x0 := 30
	var x1 := 44
	box(x0, F, 2, x1, F + 24, 12, paint(PEACH))
	box(x0 + 1, F, 3, x1 - 1, F + 23, 12, Blocks.AIR)
	var dens := pick_n(range(4), 2)
	for k in 4:
		var y0 := F + 6 * k
		var z1 := 12 + 8 - 2 * k
		if k < 3:
			box(x0 + 1, y0 + 5, 3, x1 - 1, y0 + 5, 12, paint(PEACH))   # the rail over it
		box(x0 + 1, y0, 3, x1 - 1, y0, z1, paint(BROWN))
		box(x0 + 1, y0 + 1, 3, x0 + 1, y0 + 4, z1, paint(BROWN))
		box(x1 - 1, y0 + 1, 3, x1 - 1, y0 + 4, z1, paint(BROWN))
		box(x0 + 1, y0 + 1, z1, x1 - 1, y0 + 4, z1, paint(BROWN))
		box(x0 + 1, y0 + 1, 3, x1 - 1, y0 + 4, 3, paint(BROWN))
		put(34, y0 + 2, z1 + 1, paint(GOLD))                 # the knobs
		put(40, y0 + 2, z1 + 1, paint(GOLD))
		ladder(37, z1 + 1, F if k == 0 else y0 - 5, y0 + 4)
		if dens.has(k):
			den(x0 + 3, y0 + 1, 5, x1 - 3, y0 + 3, z1 - 2, "fabric", 0, 0.3)
		poi(37, y0 + 1, (3 + z1) / 2.0)
	ladder(37, 13, F + 19, F + 24)                           # out of the top drawer to the top
	put(32, F + 25, 6, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(37, F + 25, 7)


func _lamp() -> void:
	## A desk lamp near the rug: a ladder up its stem to the lookout at its
	## joint (F + 25), the arm reaching toward the middle, a lit shade.
	var c := Vector2(50.5, 50.5)
	cyl(c.x, c.y, 3.0, F, F, paint(CHARCOAL))
	box(50, F + 1, 50, 50, F + 24, 50, paint(LGREY))
	box(49, F + 25, 49, 51, F + 25, 51, paint(LGREY))
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		put(50 + d.x, F + 26, 50 + d.y, paint(LGREY))           # the lookout's corner posts
	ladder(50, 48, F + 1, F + 25)
	for i in 6:   # the arm, down toward the middle
		put(52 + i, F + 25 - i, 52 + i, paint(LGREY))
	tube(58.5, 58.5, 3.0, 2.0, F + 17, F + 20, paint(LGREY), Blocks.AIR)
	cyl(58.5, 58.5, 2.0, F + 20, F + 20, paint(LGREY))
	put(58, F + 19, 58, Blocks.GLOW)
	poi(50, F + 26, 50)


func _books(x0: int, z0: int) -> void:
	## A stack of hardcover books, each a little askew; a den hollowed into
	## the lower ones (a gnawed way in), a ladder up the side to the top.
	var cols := [RED, NAVY, GREEN, MAROON, OLIVE, PURPLE]
	for i in 6:
		var o := (i % 3) - 1
		box(x0 + o, F + i * 2, z0, x0 + 9 + o, F + i * 2 + 1, z0 + 9, paint(cols[i]))
		box(x0 + o + 1, F + i * 2, z0 + 9, x0 + 8 + o, F + i * 2 + 1, z0 + 9, paint(WHITE))   # the page edges
	box(x0 + 2, F, z0 + 2, x0 + 7, F + 3, z0 + 7, Blocks.AIR)
	gnaw_hole(x0 + 9, F, z0 + 4, x0 + 10, F + 1, z0 + 5)
	box(x0 + 8, F, z0 + 4, x0 + 9, F + 1, z0 + 5, Blocks.AIR)
	den(x0 + 2, F, z0 + 2, x0 + 7, F + 3, z0 + 7, "paper", 1, 0.5)
	ladder(x0 + 11, z0 + 8, F, F + 11)
	poi(x0 + 5, F + 12, z0 + 5)


func _toy_blocks() -> void:
	## Two towers of letter blocks joined at the top by a wooden ruler.
	var cols := [RED, YELLOW, BLUE, GREEN, ORANGE, PINK]
	for t: int in [80, 96]:
		for k in 3:
			var col: int = cols[(k + t) % cols.size()]
			box(30, F + 4 * k, t, 33, F + 4 * k + 3, t + 3, paint(col))
			box(31, F + 4 * k + 1, t, 32, F + 4 * k + 2, t, paint(WHITE))      # a letter on its face
		ladder(34, t + 1, F, F + 11)
	box(31, F + 11, 84, 32, F + 11, 95, paint(YELLOW))
	for z in range(84, 96, 2):
		put(31, F + 11, z, paint(BLACK))
	put(31, F + 12, 98, Blocks.CHEESE)
	poi(31, F + 12, 90)


func _shoebox(x0: int, z0: int) -> void:
	## A shoebox den: cardboard walls (diggable), a door gnawed in its end, a
	## lid a little too big, a ladder up the side to it.
	shell(x0, F, z0, x0 + 14, F + 6, z0 + 12, paint(ORANGE))
	box(x0 - 1, F + 7, z0 - 1, x0 + 15, F + 7, z0 + 13, paint(WHITE))
	gnaw_hole(x0, F, z0 + 5, x0, F + 2, z0 + 7)
	den(x0 + 2, F + 1, z0 + 2, x0 + 12, F + 4, z0 + 10, "paper", 1, 0.4)
	ladder(x0 + 16, z0 + 6, F, F + 7)
	poi(x0 + 7, F + 8, z0 + 6)


func _toy_chest() -> void:
	## A toy chest by the base, lid propped open: a den inside, stepped
	## blocks up to its rim.
	shell(3, F, 24, 14, F + 7, 32, paint(TEAL), Blocks.AIR)
	box(4, F + 7, 25, 13, F + 7, 31, Blocks.AIR)
	box(3, F + 8, 33, 14, F + 14, 33, paint(TEAL))          # the lid, standing open
	box(3, F + 7, 24, 14, F + 7, 24, paint(GOLD))
	box(14, F + 1, 27, 14, F + 3, 29, Blocks.AIR)            # a door in its end (a step up over the sill)
	stairs(22, F, 30, -1, 0, 8, 2, paint(YELLOW))
	den(5, F + 1, 26, 12, F + 5, 30, "fabric", 1, 0.4)
	poi(9, F + 1, 28)
