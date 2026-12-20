extends ArenaKit
## Garage Workbench. A concrete garage floor split down the middle by a deep
## canyon (a crack in the slab) with a sawdust sub-floor at its bottom. Each
## team has a massive wooden workbench on its side of the canyon; two
## destructible yardstick bridges join the bench tops across it, each with a
## Highway strip down its middle. On each bench sits the team's Scrap Cannon,
## aimed across the canyon. In the canyon a paint can stands as an island
## with a neutral Wrecking Crane on each side of its lid, swinging distance
## from the bridges: whoever takes one can knock a bridge down. Jar-coil
## springs launch you up to the pegboard catwalks on the walls. Ladders all
## along the canyon walls and up the can keep the map whole if both bridges
## go. The team's vault is a giant red toolbox with hollow drawers.
##   fixed: benches, canyon, bridges and highways, cannons, paint can and
##   cranes, pegboard catwalks and their springs, toolbox, the ladders
##   shuffled: screws and nuts (scrap) on the bench, rags, sawdust heaps,
##   cheese on the bench, catwalks and in the toolbox drawers


const BENCH_Y := F + 8      # the bench top's layer (stand at BENCH_Y + 1)
const BENCH_X0 := 24
const BENCH_X1 := 47
const CANYON_X := 52        # the canyon starts here (the copy makes it 24 wide)
const SAW := F - 9          # the sawdust floor's layer (stand at SAW + 1)
const CAN_TOP := F + 5      # the paint can's lid
const BRIDGES := [58, 67]   # z of each bridge's first square (3 wide; the copy swaps them)


func build() -> void:
	ground(F - 1, paint(GREY), Blocks.DIRT, Blocks.STONE, 12)
	for z in SZ:
		for x in HALF:
			if (x * 5 + z * 11) % 23 == 0:
				w.set_raw(x, F - 1, z, paint(DGREY))   # oil spots and grit
	worms(6, 6, F - 14, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 14, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 8, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 24, SZ - 1, paint(WHITE))
	box(0, F, 0, HALF - 1, F + 24, 0, paint(PEACH))           # the pegboard walls
	box(0, F, SZ - 1, HALF - 1, F + 24, SZ - 1, paint(PEACH))
	for x in range(2, HALF, 3):
		for y in range(F + 2, F + 22, 3):
			w.set_raw(x, y, 0, paint(BROWN))
			w.set_raw(x, y, SZ - 1, paint(BROWN))
	base_pocket(paint(GREY), 12, 22)
	_canyon()
	_bench()
	_bridges()
	_paint_can()
	_catwalk(0)
	_catwalk(1)
	_toolbox(10, 30)
	# shuffled garage clutter
	for p: Vector2i in pick_n([Vector2i(14, 60), Vector2i(40, 6), Vector2i(18, 120), Vector2i(36, 118), Vector2i(48, 40)], 3):
		box(p.x, F, p.y, p.x + 3, F, p.y + 2, paint(pick([RED, SKY, WHITE])))   # a rag
	for p: Vector2i in pick_n([Vector2i(56, 20), Vector2i(58, 100), Vector2i(54, 44), Vector2i(56, 86)], 2):
		dome(p.x + 0.5, SAW + 1, p.y + 0.5, 2.6, 1.2, paint(PEACH))   # a heap of sawdust in the canyon
		put(p.x, SAW + 1, p.y, Blocks.SCRAP)


func _canyon() -> void:
	## The crack down the middle: from the slab down to the sawdust floor,
	## with ladders up its wall every so often.
	box(CANYON_X, SAW + 1, 1, HALF - 1, F - 1, SZ - 2, Blocks.AIR)
	box(CANYON_X, SAW, 1, HALF - 1, SAW, SZ - 2, paint(PEACH))          # the sawdust sub-floor
	for z: int in [14, 38, 88, 112]:
		ladder(CANYON_X, z, SAW + 1, F - 1)
	poi(CANYON_X + 4, SAW + 1, 30)
	poi(CANYON_X + 4, SAW + 1, 100)


func _bench() -> void:
	## The workbench: a thick top on legs, a shelf under it, stairs of offcuts
	## up from the base end, ladders up two legs, the team's cannon at its
	## canyon edge, scrap (screws and nuts) on the top.
	box(BENCH_X0, BENCH_Y - 1, 12, BENCH_X1, BENCH_Y, 115, paint(BROWN))
	for z: int in [12, 60, 113]:
		for x: int in [BENCH_X0, BENCH_X1 - 1]:
			box(x, F, z, x + 1, BENCH_Y - 2, z + 2, paint(BROWN))
	box(BENCH_X0 + 2, F + 2, 20, BENCH_X1 - 2, F + 2, 50, paint(PEACH))   # the shelf under it
	for i in 9:   # offcut stairs up to the bench, at its base end
		box(BENCH_X0 + 1, F + i - 1, 3 + i, BENCH_X0 + 3, F + i, 3 + i, paint(PEACH if i % 2 == 0 else BROWN))
	ladder(BENCH_X0 - 1, 61, F, BENCH_Y)
	ladder(BENCH_X1 + 1, 30, F, BENCH_Y)
	ladder(BENCH_X1 + 1, 98, F, BENCH_Y)
	mg_machine(Vector3i(BENCH_X1 - 1, BENCH_Y + 1, 63), Blocks.CANNON, -PI / 2.0, 0)
	for p: Vector2i in pick_n([Vector2i(30, 30), Vector2i(40, 50), Vector2i(28, 90), Vector2i(42, 104), Vector2i(34, 76)], 3):
		put(p.x, BENCH_Y + 1, p.y, Blocks.SCRAP)
		poi(p.x, BENCH_Y + 1, p.y)
	put(36, BENCH_Y + 1, 63, Blocks.CHEESE)
	poi(36, BENCH_Y + 1, 63)
	# a coffee can of screws under the bench, gnawed open: a den
	tube(33.5, 80.5, 3.6, 2.6, F, F + 5, paint(NAVY))
	box(36, F, 80, 37, F + 1, 81, Blocks.AIR)
	den(31, F, 78, 35, F + 3, 82, "junk", 0, 0.3)
	poi(33, F, 80)


func _bridges() -> void:
	## Two wooden yardsticks from the bench's canyon edge to the middle (the
	## copy makes the rest), each with a Highway strip down its middle.
	for z0: int in BRIDGES:
		box(BENCH_X1 + 1, BENCH_Y, z0, HALF - 1, BENCH_Y, z0 + 2, paint(YELLOW))
		for x in range(BENCH_X1 + 2, HALF, 2):
			put(x, BENCH_Y, z0, paint(BLACK))                           # the inch marks
		mg_highway(BENCH_X1 + 1, z0 + 1, HALF - 1, z0 + 1, BENCH_Y + 1, 0)
		poi(56, BENCH_Y + 1, z0 + 1)


func _paint_can() -> void:
	## A paint can standing in the canyon (the copy makes the other half), a
	## ladder up its side from the sawdust, a neutral crane on its lid.
	cyl(63.5, 63.5, 5.0, SAW + 1, CAN_TOP, paint(SKY))
	cyl(63.5, 63.5, 5.0, CAN_TOP, CAN_TOP, paint(LGREY))
	tube(63.5, 63.5, 5.0, 4.4, CAN_TOP + 1, CAN_TOP + 1, paint(LGREY))   # its rim
	box(58, CAN_TOP + 1, 63, 59, CAN_TOP + 1, 63, Blocks.AIR)            # a dent in the rim to climb in by
	ladder(57, 63, SAW + 1, CAN_TOP + 1)
	mg_machine(Vector3i(61, CAN_TOP + 1, 62), Blocks.CRANE, -PI / 2.0, NEUTRAL)
	poi(62, CAN_TOP + 1, 63)


func _catwalk(side: int) -> void:
	## A pegboard catwalk along the wall, a jar of springs under its end.
	var z0 := 2 if side == 0 else SZ - 5
	box(26, F + 5, z0, 46, F + 5, z0 + 2, paint(BROWN))
	var jar_z := z0 + 4 if side == 0 else z0 - 2
	tube(36.5, jar_z + 0.5, 1.8, 1.0, F, F, paint(GLASS))
	mg_block(Vector3i(36, F, jar_z), Blocks.SPRING, 0)
	put(44, F + 6, z0 + 1, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(40, F + 6, z0 + 1)


func _toolbox(x0: int, z0: int) -> void:
	## The team's giant red toolbox: hollow, three drawers pulled out in steps
	## (each a den or a stash), a ladder up its side, the handle on top.
	shell(x0, F - 1, z0, x0 + 10, F + 9, z0 + 8, paint(RED))
	for k in 3:
		var y := F + 3 * k
		box(x0 + 11, y, z0 + 1, x0 + 11 + (3 - k), y, z0 + 7, paint(RED))   # the drawers, stepped
	box(x0 + 10, F, z0 + 3, x0 + 10, F + 2, z0 + 5, Blocks.AIR)
	box(x0 + 3, F + 10, z0 + 4, x0 + 7, F + 11, z0 + 4, paint(CHARCOAL))   # the handle
	ladder(x0 - 1, z0 + 4, F, F + 9)
	den(x0 + 1, F, z0 + 1, x0 + 9, F + 3, z0 + 7, "junk", 1, 0.35)
	put(x0 + 12, F + 4, z0 + 4, Blocks.CHEESE)
	poi(x0 + 5, F + 10, z0 + 2)
