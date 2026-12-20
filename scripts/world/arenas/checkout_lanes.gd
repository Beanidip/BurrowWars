extends ArenaKit
## Checkout Lanes (a supermarket). Each team's checkout lane runs from its
## cash register (a hollow register by the base: the team's vault) toward the
## deli counter in the middle. Two belts in each lane, the team's own: the
## outbound belt to the deli and the return belt home, each with a sabotage
## lever at the deli end (one bonk turns a belt round). A bagging-area spring
## at the end of each belt: ride the return belt, bounce off the spring, dash
## onto the register counter (Conveyor -> Spring -> Dash). Giant cereal boxes
## (hollow, two storeys) and a candy rack are the cover. The floor dirt patch
## under the candy rack drops into the Under-Belt Maintenance Trench: it runs
## under your own return belt, through the middle and on under the other
## team's, for planting TNT beneath their belt.
##   fixed: the lanes, belts, springs, levers, registers, deli, cereal boxes,
##   candy rack, the trench
##   shuffled: which cereal box is lived in, candy and cheese on the shelves,
##   shopping baskets, spills


const LANE_OUT := 40        # z of the outbound belt (to the deli)
const LANE_BACK := 44       # z of the return belt (home)
const BELT_X0 := 26
const BELT_X1 := 52
const TRENCH := F - 3       # the trench's floor (its roof is the shop floor itself: one block)


func build() -> void:
	ground(F - 1, paint(WHITE), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if ((x / 4) + (z / 4)) % 2 == 0:
				w.set_raw(x, F - 1, z, paint(LGREY))   # the lino's checks
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 18, SZ - 1, paint(PEACH))            # the shop's walls
	box(0, F, 0, HALF - 1, F + 18, 0, paint(PEACH))
	box(0, F, SZ - 1, HALF - 1, F + 18, SZ - 1, paint(PEACH))
	box(0, F + 6, 0, HALF - 1, F + 6, 0, paint(RED))          # a stripe round them
	box(0, F + 6, SZ - 1, HALF - 1, F + 6, SZ - 1, paint(RED))
	base_pocket(paint(WHITE), 12, 22)
	_register(14, 38)
	_lane()
	_deli()
	_cereal_box(30, 60, YELLOW, true)
	_cereal_box(42, 104, ORANGE, rng.randf() < 0.6)
	_candy_rack()
	_trench()
	# shopping baskets and spills (shuffled)
	for p: Vector2i in pick_n([Vector2i(20, 70), Vector2i(48, 88), Vector2i(14, 110), Vector2i(36, 30), Vector2i(56, 18)], 3):
		shell(p.x, F, p.y, p.x + 3, F + 2, p.y + 3, paint(BLUE))
		box(p.x + 1, F + 2, p.y + 1, p.x + 2, F + 2, p.y + 2, Blocks.AIR)
		put(p.x + 1, F + 1, p.y + 1, Blocks.SCRAP)
		put(p.x + 2, F + 3, p.y + 1, Blocks.AIR)
	for p: Vector2i in pick_n([Vector2i(24, 92), Vector2i(52, 30), Vector2i(10, 50), Vector2i(30, 120)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)


func _register(x0: int, z0: int) -> void:
	## The team's cash register, hollow: the vault. A door on the lane side, a
	## den inside, the keypad and till drawer on top, a ladder up its back.
	shell(x0, F - 1, z0, x0 + 9, F + 4, z0 + 10, paint(GREY))
	box(x0 + 9, F, z0 + 4, x0 + 9, F + 2, z0 + 6, Blocks.AIR)            # the door, onto the lane
	box(x0 + 2, F + 5, z0 + 2, x0 + 6, F + 5, z0 + 4, paint(DGREY))      # the keypad
	box(x0 + 2, F + 6, z0 + 3, x0 + 6, F + 6, z0 + 3, paint(LIME))       # its display
	box(x0 + 1, F + 5, z0 + 7, x0 + 8, F + 5, z0 + 9, paint(LGREY))      # the till drawer
	put(x0 + 4, F + 6, z0 + 8, Blocks.CHEESE)
	ladder(x0 - 1, z0 + 5, F, F + 4)
	den(x0 + 1, F, z0 + 1, x0 + 8, F + 3, z0 + 9, "electronics", 1, 0.3)
	poi(x0 + 5, F, z0 + 5)
	poi(x0 + 4, F + 6, z0 + 8)


func _lane() -> void:
	## The checkout lane: the low lane divider, the outbound belt to the deli,
	## the return belt home, a bagging-area spring at each belt's end and a
	## lever at the deli end of each belt.
	box(BELT_X0, F, LANE_OUT + 2, BELT_X1, F, LANE_OUT + 2, paint(CHARCOAL))   # the lane divider (step over it)
	box(BELT_X0, F - 1, LANE_OUT - 1, BELT_X1, F - 1, LANE_BACK + 1, paint(DGREY))   # the lane's floor
	mg_belt(Vector3i(BELT_X0, F, LANE_OUT), Vector3i(1, 0, 0), BELT_X1 - BELT_X0 + 1, 0, "out")
	mg_belt(Vector3i(BELT_X1, F, LANE_BACK), Vector3i(-1, 0, 0), BELT_X1 - BELT_X0 + 1, 0, "back")
	mg_block(Vector3i(BELT_X1 + 1, F, LANE_OUT), Blocks.SPRING, 0)      # bagging spring by the deli
	mg_block(Vector3i(BELT_X0 - 1, F, LANE_BACK), Blocks.SPRING, 0)     # ...and by the register
	mg_lever(Vector3i(BELT_X1 + 1, F, LANE_OUT - 2), "out", "belt")
	mg_lever(Vector3i(BELT_X1 + 1, F, LANE_BACK + 2), "back", "belt")
	poi(BELT_X0, F, LANE_BACK)
	poi(BELT_X1, F, LANE_OUT)


func _deli() -> void:
	## The deli counter in the middle (the copy makes the other half): a long
	## glass-fronted counter, hollow, cheese inside; stairs of crates up its
	## end. Its top is the Moon Cheese's pad.
	shell(56, F - 1, 50, 63, F + 4, 77, paint(WHITE))
	box(56, F + 1, 52, 56, F + 3, 75, paint(GLASS))                     # the glass front
	box(56, F, 60, 56, F + 2, 62, Blocks.AIR)                          # a gap behind the scales
	box(57, F + 4, 51, 63, F + 4, 51, paint(RED))
	stairs(57, F, 46, 0, 1, 4, 3, paint(BROWN), F - 1)                 # crates up to the top
	den(57, F, 52, 62, F + 3, 58, "kitchen", 1, 0.3)
	poi(60, F + 5, 63)


func _cereal_box(x0: int, z0: int, colour: int, lived: bool) -> void:
	## A giant cereal box: two storeys of cover, a door, windows, a ladder up
	## through the middle floor and out onto the top.
	shell(x0, F - 1, z0, x0 + 6, F + 15, z0 + 5, paint(colour))
	box(x0 + 1, F + 7, z0 + 1, x0 + 5, F + 7, z0 + 4, paint(PEACH))     # the middle floor
	box(x0 + 6, F, z0 + 2, x0 + 6, F + 2, z0 + 3, Blocks.AIR)            # the door
	box(x0, F + 9, z0 + 2, x0, F + 10, z0 + 3, Blocks.AIR)               # windows
	box(x0 + 6, F + 9, z0 + 2, x0 + 6, F + 10, z0 + 3, Blocks.AIR)
	put(x0 + 1, F + 7, z0 + 1, Blocks.AIR)
	ladder(x0 + 1, z0 + 1, F, F + 7)
	put(x0 + 5, F + 15, z0 + 4, Blocks.AIR)
	ladder(x0 + 5, z0 + 4, F + 8, F + 15)
	box(x0, F + 12, z0 - 1, x0 + 6, F + 13, z0 - 1, paint(WHITE))       # the bowl on the front
	if lived:
		den(x0 + 1, F + 8, z0 + 1, x0 + 5, F + 11, z0 + 4, "paper", 0, 0.3)
	put(x0 + 3, F + 16, z0 + 2, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(x0 + 3, F + 16, z0 + 2)


func _candy_rack() -> void:
	## A candy rack by the lane: uprights, three shelves of sweets, open at the
	## bottom; the dirt patch under it is the way into the trench.
	for x: int in [32, 46]:
		box(x, F, 50, x, F + 11, 52, paint(CHARCOAL))
	for y: int in [F + 4, F + 8, F + 11]:
		box(32, y, 50, 46, y, 52, paint(LGREY))
	for x in range(33, 46, 2):
		put(x, F + 5, 51, paint(pick([RED, PINK, LIME, YELLOW, PURPLE])))
		put(x, F + 9, 51, paint(pick([RED, PINK, ORANGE, SKY])))
	ladder(47, 51, F, F + 11)
	put(39, F + 12, 51, Blocks.CHEESE)
	poi(39, F + 12, 51)


func _trench() -> void:
	## The Under-Belt Maintenance Trench: a dirt patch under the candy rack,
	## a short drop, then a crawlway under your own return belt and on through
	## the middle, where it joins the other team's (the copy): straight under
	## their return belt. Its roof is one block of shop floor.
	dirt_hatch(39, 51, F, TRENCH)
	walk_tunnel(Vector3(39.5, TRENCH, 51.5), Vector3(39.5, TRENCH, LANE_BACK + 0.5))
	walk_tunnel(Vector3(BELT_X0 + 0.5, TRENCH, LANE_BACK + 0.5), Vector3(BELT_X1 + 0.5, TRENCH, LANE_BACK + 0.5))
	walk_tunnel(Vector3(BELT_X1 + 0.5, TRENCH, LANE_BACK + 0.5), Vector3(BELT_X1 + 0.5, TRENCH, 63.5))
	walk_tunnel(Vector3(BELT_X1 + 0.5, TRENCH, 63.5), Vector3(63.5, TRENCH, 63.5))
	lantern(BELT_X1, TRENCH, 46)
	poi(40, TRENCH, LANE_BACK)
