extends ArenaKit
## The Bowling Alley. Three polished wood-grain lanes run from each team's
## shoe-rental counter to the pinsetter pit in the middle (the Moon Cheese
## lands in the pit). Deep gutter trenches divide the lanes; a Highway runs
## down the middle of every lane (sprint a cheese home), and gutter springs
## every 12 blocks bounce a rat who fell in back up onto the lanes. Giant
## hollow bowling pins stand by the pit; tucked behind one is the team's
## Pinsetter Teleporter, straight back to the shoe counter (a lever beside
## it scrambles it). Under the centre lane runs the dark Ball-Return Chute,
## from a dirt patch by the counter up into the pinsetter pit. The team's
## vault is a hollow bowling-ball rack by the base.
##   fixed: lanes, gutters and their springs, highways, the pit, the pins and
##   the teleporter, the chute, the counter, the rack
##   shuffled: which pin holds a den, dropped scorecards and shoes, cheese and
##   scrap in the pit, the gutters and the counter


const LANES := [[49, 55], [60, 67], [72, 78]]          # z ranges of the three lanes (each half has all three)
const GUTTERS := [[45, 48], [56, 59], [68, 71], [79, 82]]   # ...and of the gutters between them
const LANE_X0 := 26
const LANE_X1 := 58
const PIT_X := 59                        # the pinsetter pit from here to the middle
const GUTTER := F - 5                    # a gutter's floor (stand at it)
const PIT := F - 3                       # the pit's floor (stand at it)
const CHUTE := F - 8


func build() -> void:
	ground(F - 1, paint(PEACH), Blocks.DIRT, Blocks.STONE, 12)
	worms(6, 6, F - 14, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 14, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 20, SZ - 1, paint(NAVY))
	box(0, F, 0, HALF - 1, F + 20, 0, paint(NAVY))
	box(0, F, SZ - 1, HALF - 1, F + 20, SZ - 1, paint(NAVY))
	for x in range(4, HALF, 8):
		box(x, F + 14, 0, x + 3, F + 15, 0, paint(MAGENTA))   # the retro wall stripes
		box(x, F + 14, SZ - 1, x + 3, F + 15, SZ - 1, paint(CYAN_GLASS))
	base_pocket(paint(PEACH), 12, 22)
	_rack(10, 28)
	_lanes()
	_pit()
	var dens: Array = pick_n([0, 1], 1)
	_pin(54, 38, dens.has(0))
	_pin(54, 88, dens.has(1))
	mg_printer(Vector3i(51, F, 40), Vector3i(24, F, 52), 0, "pin")
	mg_lever(Vector3i(51, F, 42), "pin", "tele")
	_counter()
	_chute()
	for p: Vector2i in pick_n([Vector2i(36, 20), Vector2i(48, 110), Vector2i(14, 100), Vector2i(30, 120)], 2):
		box(p.x, F, p.y, p.x + 3, F, p.y + 1, paint(pick([RED, SKY, LIME])))   # a dropped bowling shoe
		put(p.x + 1, F + 1, p.y, Blocks.CHEESE)
		poi(p.x + 1, F + 1, p.y)


func _rack(x0: int, z0: int) -> void:
	## A bowling-ball rack by the base, hollow: the vault; balls on top.
	shell(x0, F - 1, z0, x0 + 12, F + 5, z0 + 7, paint(CHARCOAL))
	box(x0 + 12, F, z0 + 3, x0 + 12, F + 2, z0 + 4, Blocks.AIR)
	ladder(x0 - 1, z0 + 3, F, F + 5)
	for k in 3:
		ball(x0 + 2.5 + k * 4, F + 7.5, z0 + 3.5, 1.9, paint([NAVY, RED, PURPLE][k]))
	den(x0 + 1, F, z0 + 1, x0 + 11, F + 3, z0 + 6, "junk", 1, 0.3)
	poi(x0 + 6, F, z0 + 3)


func _lanes() -> void:
	## The lanes in wood grain, a Highway down each one's middle; the gutters
	## dug four deep with a spring every 12 blocks and steps out at each end.
	for l: Array in LANES:
		for z in range(int(l[0]), int(l[1]) + 1):
			for x in range(LANE_X0, LANE_X1 + 1):
				put(x, F - 1, z, paint(GOLD if (x / 2 + z) % 3 != 0 else PEACH))
		var mid := (int(l[0]) + int(l[1])) / 2
		mg_highway(LANE_X0, mid, LANE_X1, mid, F, 0)
		if int(l[1]) == 67:
			mg_highway(LANE_X0, mid + 1, LANE_X1, mid + 1, F, 0)   # (the centre lane: both middle planks)
		for x in range(LANE_X0 + 4, LANE_X1, 6):
			put(x, F - 1, int(l[0]) + 1, paint(BLACK))                 # the aiming arrows
	for g: Array in GUTTERS:
		var z0 := int(g[0])
		var z1 := int(g[1])
		box(LANE_X0, GUTTER, z0, LANE_X1, F - 1, z1, Blocks.AIR)
		box(LANE_X0, GUTTER - 1, z0, LANE_X1, GUTTER - 1, z1, paint(DGREY))
		for x in range(LANE_X0 + 4, LANE_X1, 12):
			mg_block(Vector3i(x, GUTTER, (z0 + z1) / 2), Blocks.SPRING, 0)
		for i in 5:   # steps up out of each end
			box(LANE_X0 - 1 - i, GUTTER + i, z0, LANE_X0 - 1 - i, F - 1, z1, Blocks.AIR)
			box(LANE_X0 - 1 - i, GUTTER - 1, z0, LANE_X0 - 1 - i, GUTTER + i - 1, z1, paint(DGREY))
		poi(LANE_X0 + 10, GUTTER, z0 + 1)


func _pit() -> void:
	## The pinsetter pit in the middle: dug three deep, the machinery's boxes
	## and a sweep bar, steps up onto the lanes; the gutters run into it.
	box(PIT_X, PIT, 42, HALF - 1, F - 1, 85, Blocks.AIR)
	box(PIT_X, PIT - 1, 42, HALF - 1, PIT - 1, 85, paint(DGREY))
	for g: Array in GUTTERS:   # the gutters step up into the pit
		box(PIT_X, GUTTER, int(g[0]), PIT_X, PIT - 1, int(g[1]), paint(DGREY))
		box(LANE_X1, GUTTER, int(g[0]), LANE_X1, GUTTER, int(g[1]), paint(DGREY))
	for z: int in [44, 83]:
		stairs(PIT_X, PIT, z, -1, 0, 3, 2, paint(LGREY), PIT - 1)          # steps up out of the pit
	box(PIT_X + 1, PIT, 50, PIT_X + 2, PIT + 2, 54, paint(CHARCOAL))     # the machinery
	box(PIT_X + 1, PIT, 74, PIT_X + 2, PIT + 2, 78, paint(CHARCOAL))
	box(PIT_X, F + 6, 42, HALF - 1, F + 6, 43, paint(LGREY))             # the sweep bar overhead
	box(PIT_X, F, 42, PIT_X, F + 5, 42, paint(LGREY))
	put(61, PIT, 58, Blocks.CHEESE)
	put(61, PIT, 69, Blocks.SCRAP)
	poi(61, PIT, 63)


func _pin(x0: int, z0: int, lived: bool) -> void:
	## A giant hollow bowling pin: white with two red stripes at its neck, a
	## door at its foot (a den inside on some).
	var radii := [2.4, 2.8, 3.0, 2.9, 2.6, 2.1, 1.6, 1.4, 1.5, 1.9, 2.1, 2.0, 1.6, 1.0]
	var cx := x0 + 0.5
	var cz := z0 + 0.5
	for k in radii.size():
		var col := RED if k == 8 or k == 9 else WHITE
		tube(cx, cz, radii[k], maxf(radii[k] - 1.0, 0.0), F + k, F + k, paint(col))
	cyl(cx, cz, radii[radii.size() - 1], F + radii.size(), F + radii.size(), paint(WHITE))
	box(x0 - 3, F, z0, x0 - 1, F + 1, z0, Blocks.AIR)                    # the door, round the back
	if lived:
		den(x0 - 1, F, z0 - 1, x0 + 1, F + 2, z0 + 1, "junk", 0, 0.0)
	poi(cx, F + 15, cz)


func _counter() -> void:
	## The shoe-rental counter at the head of the lanes: a long counter with
	## pigeonholes of shoes, a gap to walk round, cheese on top.
	box(12, F, 44, 16, F + 3, 83, paint(MAROON))
	box(12, F + 4, 44, 16, F + 4, 83, paint(GOLD))
	for z in range(46, 82, 4):
		box(16, F + 1, z, 16, F + 2, z + 1, Blocks.AIR)                  # the shoe holes
		put(15, F + 1, z, paint(pick([RED, SKY, LIME])))
	box(12, F, 60, 16, F + 3, 67, Blocks.AIR)                             # a gap through it by the centre lane
	ladder(11, 50, F, F + 4)
	put(14, F + 5, 76, Blocks.CHEESE)
	poi(14, F + 5, 76)


func _chute() -> void:
	## The Ball-Return Chute: a dirt patch by the counter, a ladder down, the
	## dark chute under the centre lane to the middle (the copy joins it on),
	## a ladder up into the pinsetter pit.
	dirt_hatch(23, 62, F, CHUTE)
	walk_tunnel(Vector3(23.5, CHUTE, 63.5), Vector3(63.5, CHUTE, 63.5))
	box(60, CHUTE, 66, 60, PIT - 1, 66, Blocks.AIR)
	walk_tunnel(Vector3(60.5, CHUTE, 63.5), Vector3(60.5, CHUTE, 66.5), 2, 0)
	ladder(60, 66, CHUTE, PIT - 1)
	poi(40, CHUTE, 63)
