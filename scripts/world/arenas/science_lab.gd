extends ArenaKit
## The Science Lab. A school lab at rat scale: each team has a long lab bench
## (railed all round), whose main stairs are guarded by the team's own
## pre-wired Team Gate: your team walks straight through, the other team
## must find another way up. Towers of stacked textbooks, giant beakers and a
## chalkboard down the side wall; a sunken sink / spill basin in the middle
## (the Moon Cheese lands in it). A Beaker Teleporter pair (the team's: a
## bubble and a pop on every trip) jumps across the basin's end, with a lever
## to scramble it. Springs climb the chalkboard in a chain of ledges up to a
## high Paper Airplane launch perch. A floor-drain dirt patch by each bench
## drops into a crawlspace that comes up through the bench's cabinet, behind
## the gate. The team's vault is a hollow microscope case by the base.
##   fixed: benches, rails, gates, stairs, crawlspace, beakers and their
##   teleporters, the chalkboard chain, the basin, the book towers, the case
##   shuffled: which book tower is lived in, test tubes and spills, cheese
##   and scrap on the benches and towers


const BENCH := Rect2i(26, 24, 19, 17)   # x 26..44, z 24..40
const TOP := F + 6                      # the bench top's layer (stand at TOP + 1)
const STAIR_Z := 31                     # the stairs (3 wide) climb to the bench at z 31..33
const CRAWL := F - 3


func build() -> void:
	ground(F - 1, paint(WHITE), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if (x / 3 + z / 3) % 2 == 0:
				w.set_raw(x, F - 1, z, paint(LGREY))
	worms(6, 6, F - 12, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 12, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 22, SZ - 1, paint(MINT))
	box(0, F, 0, HALF - 1, F + 22, 0, paint(MINT))
	box(0, F, SZ - 1, HALF - 1, F + 22, SZ - 1, paint(MINT))
	base_pocket(paint(WHITE), 12, 22)
	_case(12, 26)
	_bench()
	_basin()
	_beaker_pair()
	_chalkboard()
	var towers := [Vector2i(14, 60), Vector2i(30, 104), Vector2i(50, 22)]
	var lived: int = rng.randi() % towers.size()
	for i in towers.size():
		_book_tower(towers[i].x, towers[i].y, i == lived)
	for p: Vector2i in pick_n([Vector2i(20, 84), Vector2i(48, 116), Vector2i(10, 110), Vector2i(36, 70)], 2):
		box(p.x, F, p.y, p.x + 3, F, p.y + 2, paint(pick([GREEN_GLASS, PINK_GLASS, CYAN_GLASS])))   # a spill
		if at(p.x + 1, F + 1, p.y + 1) == Blocks.AIR:
			put(p.x + 1, F + 1, p.y + 1, Blocks.CHEESE)
			poi(p.x + 1, F + 1, p.y + 1)


func _case(x0: int, z0: int) -> void:
	## A hollow microscope case by the base (the vault), the microscope on top.
	shell(x0, F - 1, z0, x0 + 10, F + 7, z0 + 8, paint(NAVY))
	box(x0 + 10, F, z0 + 3, x0 + 10, F + 2, z0 + 5, Blocks.AIR)
	ladder(x0 - 1, z0 + 4, F, F + 7)
	box(x0 + 3, F + 8, z0 + 3, x0 + 5, F + 13, z0 + 5, paint(CHARCOAL))   # the microscope's arm
	box(x0 + 2, F + 14, z0 + 2, x0 + 7, F + 15, z0 + 5, paint(DGREY))     # ...and its head
	den(x0 + 1, F, z0 + 1, x0 + 9, F + 3, z0 + 7, "electronics", 1, 0.3)
	poi(x0 + 7, F + 8, z0 + 6)


func _bench() -> void:
	## The lab bench: cabinets under a railed top, stairs up its middle end
	## with the team's gate at the top, a sink and a Bunsen burner on it, and
	## the crawlspace from a floor drain up through a cabinet behind the gate.
	var x0 := BENCH.position.x
	var z0 := BENCH.position.y
	var x1 := BENCH.end.x - 1
	var z1 := BENCH.end.y - 1
	shell(x0, F - 1, z0, x1, TOP, z1, paint(BROWN))
	box(x0, TOP, z0, x1, TOP, z1, paint(CHARCOAL))                       # the black worktop
	for x in range(x0 + 2, x1, 4):
		box(x, F + 1, z0, x + 1, F + 3, z0, paint(PEACH))                # cabinet doors (shut)
	# the rail round the top, two high, and the gate where the stairs arrive
	for y: int in [TOP + 1, TOP + 2]:
		box(x0, y, z0, x1, y, z0, paint(LGREY))
		box(x0, y, z1, x1, y, z1, paint(LGREY))
		box(x0, y, z0, x0, y, z1, paint(LGREY))
		box(x1, y, z0, x1, y, z1, paint(LGREY))
		for dz in 3:
			mg_block(Vector3i(x1, y, STAIR_Z + dz), Blocks.GATE_BLUE, 0)
	stairs(x1 + 7, F, STAIR_Z, -1, 0, 7, 3, paint(LGREY), F - 1)
	# on top: a sink, a Bunsen burner, cheese and scrap
	box(x0 + 3, TOP, z0 + 4, x0 + 6, TOP, z0 + 7, paint(CYAN_GLASS))
	box(x0 + 12, TOP + 1, z0 + 10, x0 + 12, TOP + 3, z0 + 10, paint(GREY))
	put(x0 + 12, TOP + 4, z0 + 10, Blocks.GLOW)
	put(x0 + 8, TOP + 1, z0 + 12, Blocks.CHEESE)
	put(x0 + 14, TOP + 1, z0 + 4, Blocks.SCRAP if rng.randf() < 0.6 else Blocks.CHEESE)
	poi(x0 + 8, TOP + 1, z0 + 12)
	# the floor drain and the crawlspace up behind the gate
	dirt_hatch(x1 + 3, z1 + 4, F, CRAWL)
	walk_tunnel(Vector3(x1 + 3.5, CRAWL, z1 + 4.5), Vector3(x1 - 4.5, CRAWL, z1 + 4.5))
	walk_tunnel(Vector3(x1 - 4.5, CRAWL, z1 + 4.5), Vector3(x1 - 4.5, CRAWL, z1 - 4.5))
	box(x1 - 5, F - 1, z1 - 5, x1 - 5, TOP, z1 - 5, Blocks.AIR)
	ladder(x1 - 5, z1 - 5, CRAWL, TOP)
	lantern(x1 - 3, CRAWL, z1 + 4)
	poi(x1 - 5, TOP + 1, z1 - 5)


func _basin() -> void:
	## The spill basin in the middle: three rings stepping down one block each
	## to a drain grate; the Moon Cheese lands at the bottom.
	cyl(63.5, 63.5, 11.0, F - 1, F - 1, Blocks.AIR)
	cyl(63.5, 63.5, 11.0, F - 2, F - 2, paint(LGREY))
	cyl(63.5, 63.5, 7.5, F - 2, F - 2, Blocks.AIR)
	cyl(63.5, 63.5, 7.5, F - 3, F - 3, paint(WHITE))
	cyl(63.5, 63.5, 4.0, F - 3, F - 3, Blocks.AIR)
	cyl(63.5, 63.5, 4.0, F - 4, F - 4, paint(CYAN_GLASS))
	box(62, F - 4, 62, HALF - 1, F - 4, 65, paint(DGREY))               # the drain grate
	poi(60, F - 3, 63)


func _beaker_pair() -> void:
	## Two giant beakers at the basin's end, a Beaker Teleporter in each (the
	## team's own: entrance in one, exit across the basin in the other), and
	## the lever that scrambles it.
	for z: int in [46, 80]:
		tube(48.5, z + 0.5, 3.2, 2.3, F, F + 9, paint(GLASS))
		box(51, F, z, 51, F + 1, z, Blocks.AIR)                          # the beaker's spout, a way in
		tube(48.5, z + 0.5, 3.2, 2.3, F + 10, F + 10, paint(CYAN_GLASS))
		box(46, F + 3, z, 46, F + 3, z, paint(WHITE))                    # graduation marks
		box(46, F + 6, z, 46, F + 6, z, paint(WHITE))
	mg_printer(Vector3i(48, F, 46), Vector3i(48, F, 80), 0, "beaker", "beaker")
	mg_lever(Vector3i(53, F, 46), "beaker", "tele")
	poi(48, F, 46)
	poi(48, F, 80)


func _chalkboard() -> void:
	## The chalkboard on the side wall, and a chain of springs up ledges on it
	## to a high perch with a chalk arrow: a Paper Airplane launch.
	box(24, F + 2, 1, 52, F + 20, 1, paint(GREEN))
	for k in 5:
		box(26 + k * 5, F + 16, 2, 28 + k * 5, F + 16, 2, paint(WHITE))     # sums in chalk
	mg_block(Vector3i(28, F, 4), Blocks.SPRING, 0)
	box(29, F + 4, 2, 32, F + 4, 4, paint(BROWN))
	mg_block(Vector3i(32, F + 5, 3), Blocks.SPRING, 0)
	box(33, F + 9, 2, 36, F + 9, 4, paint(BROWN))
	mg_block(Vector3i(36, F + 10, 3), Blocks.SPRING, 0)
	box(37, F + 14, 2, 48, F + 14, 5, paint(BROWN))                      # the perch
	for i in 4:
		put(40 + i, F + 14, 4, paint(WHITE))                             # the chalk arrow
	put(43, F + 14, 3, paint(WHITE))
	put(43, F + 14, 5, paint(WHITE))
	put(46, F + 15, 3, Blocks.CHEESE)
	poi(44, F + 15, 3)


func _book_tower(x0: int, z0: int, lived: bool) -> void:
	## Textbooks stacked into a tower: two-block books in turns of colour, a
	## hollow middle (a den on some), a ladder up its side, a lookout on top.
	var cols := [RED, NAVY, GREEN, MAROON, ORANGE, PURPLE, BROWN]
	for k in 7:
		var y := F + k * 2
		var shift := k % 2
		shell(x0 + shift, y, z0, x0 + 6 + shift, y + 1, z0 + 8, paint(cols[k % cols.size()]), -1)
		box(x0 + shift, y, z0 + 8, x0 + 6 + shift, y + 1, z0 + 8, paint(WHITE))   # the page edges
	box(x0 + 2, F, z0 + 2, x0 + 5, F + 10, z0 + 6, Blocks.AIR)
	box(x0, F, z0 + 3, x0 + 1, F + 1, z0 + 4, Blocks.AIR)
	ladder(x0 - 1, z0 + 5, F, F + 13)
	if lived:
		den(x0 + 2, F, z0 + 2, x0 + 5, F + 3, z0 + 6, "paper", 0, 0.3)
	put(x0 + 3, F + 14, z0 + 4, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(x0 + 3, F + 14, z0 + 4)
