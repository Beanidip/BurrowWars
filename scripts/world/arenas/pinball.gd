extends ArenaKit
## Pinball Arcade. A carpeted arcade floor; along each team's wall stand tall
## arcade cabinets - a coin door into each (a room full of coins), a control
## panel ledge to climb onto, a glowing screen. In the middle stands a
## two-ended pinball table, 13 blocks up on its legs: ramps up from the floor
## at each end, flippers guarding a drain hole (a quick way down), bumpers
## that shove you about (wall springs), a raised ramp lane over the middle,
## glass rails. A claw machine in the corner holds plush toys and cheese.
##   fixed: cabinets, the pinball table and everything on it, the ramps up,
##   the claw machine
##   shuffled: the steel balls on the playfield (scrap), spilled popcorn,
##   coins under the cabinets, gum, soda puddles, deposits


const PLAY := F + 12          # the playfield's top block
const PZ0 := 40               # the table's long sides (z 40..87; x 34..93 with the copy)
const PZ1 := 87


func build() -> void:
	ground(F - 1, paint(NAVY), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			var k := (x * 7 + z * 11) % 23
			if k == 0:
				w.set_raw(x, F - 1, z, paint(PURPLE))
			elif k == 7:
				w.set_raw(x, F - 1, z, paint(TEAL))
	worms(6, 6, F - 6, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 12, [Blocks.STONE], 2)
	box(0, F, 0, 1, F + 30, SZ - 1, paint(BLACK))
	box(0, F, 0, HALF - 1, F + 30, 1, paint(BLACK))
	box(0, F, SZ - 2, HALF - 1, F + 30, SZ - 1, paint(BLACK))
	for y in [F + 20, F + 26]:
		box(2, y, 2, 2, y, SZ - 3, Blocks.GLOW)                            # neon strips
	base_pocket(paint(NAVY), 12, 22)
	_cabinet(30, PURPLE)
	_cabinet(46, RED)
	_cabinet(92, BLUE)
	_table()
	_claw(18, 106)
	bin_somewhere([Vector2i(30, 66), Vector2i(22, 88), Vector2i(44, 116), Vector2i(52, 26), Vector2i(12, 74), Vector2i(26, 28)],
			5, paint(RED), {Blocks.SCRAP: 6, paint(GOLD): 2, Blocks.OBSIDIAN: 1}, 2)   # a bucket of tokens
	# shuffled bits on the floor
	for p: Vector2i in pick_n([Vector2i(24, 36), Vector2i(26, 56), Vector2i(20, 96), Vector2i(40, 112), Vector2i(50, 24), Vector2i(30, 76)], 3):
		for k in 10:                                                          # spilled popcorn
			put(p.x + rng.randi_range(-3, 3), F, p.y + rng.randi_range(-3, 3), paint(pick([WHITE, YELLOW])))
	for p: Vector2i in pick_n([Vector2i(28, 14), Vector2i(48, 108), Vector2i(10, 70)], 2):
		ball(p.x + 0.5, F - 1, p.y + 0.5, 2.5, Blocks.WATER, 0.4, [paint(NAVY), paint(PURPLE), paint(TEAL)])   # soda
	for p: Vector2i in pick_n([Vector2i(36, 20), Vector2i(22, 84), Vector2i(54, 116), Vector2i(14, 60)], 2):
		ball(p.x + 0.5, F, p.y + 0.5, 1.2, paint(PINK))                      # gum


func _cabinet(z0: int, colour: int) -> void:
	## An arcade cabinet, 30 tall, against the wall: a coin door into a room
	## of coins, a stool up to the control panel, the screen above it.
	var z1 := z0 + 11
	var zc := (z0 + z1) / 2
	shell(2, F, z0, 13, F + 29, z1, paint(colour))
	box(3, F + 1, z0 + 1, 12, F + 9, z1 - 1, Blocks.AIR)                   # the coin room
	box(13, F, zc - 1, 13, F + 1, zc, Blocks.AIR)                          # the coin door
	for k in rng.randi_range(3, 5):
		box(rng.randi_range(4, 10), F, rng.randi_range(z0 + 2, z1 - 3), rng.randi_range(4, 10) + 1, F, rng.randi_range(z0 + 2, z1 - 3) + 1, Blocks.SCRAP)
	box(14, PLAY - 1, z0, 17, PLAY - 1, z1, paint(BLACK))                  # the control panel
	box(15, PLAY, zc, 15, PLAY + 1, zc, Blocks.SCRAP)                      # the joystick
	put(16, PLAY, z0 + 2, paint(RED))
	put(16, PLAY, z1 - 2, paint(YELLOW))
	box(13, PLAY + 4, z0 + 2, 13, PLAY + 13, z1 - 2, Blocks.GLOW)          # the screen
	box(13, F + 26, z0 + 1, 13, F + 28, z1 - 1, paint(WHITE))              # the marquee
	stairs(29, F, zc - 1, -1, 0, 12, 3, paint(RED), F)                     # a stool up to the panel
	poi(15, PLAY, zc)
	_cabinet_inside(z0, z1)


func _cabinet_inside(z0: int, z1: int) -> void:
	## The rats live in the cabinet: from the coin room a ladder climbs through
	## a gnawed hole to the circuit board floor (a hole chewed out onto the
	## control panel), another to the nest under the marquee, and a last one
	## out through the roof.
	var b1 := F + 11                        # the board's top (rats stand at PLAY)
	var b2 := F + 20                        # the nest floor (rats stand at F + 21)
	box(3, F + 10, z0 + 1, 12, b1, z1 - 1, paint(GREEN))                  # the circuit board
	for k in 4:                                                           # its copper traces
		var tz := rng.randi_range(z0 + 2, z1 - 2)
		box(4, b1, tz, 11, b1, tz, Blocks.SCRAP if k % 2 == 0 else paint(GOLD))
	for k in 3:                                                           # chips on it
		var cx := rng.randi_range(5, 9)
		var cz := rng.randi_range(z0 + 3, z1 - 4)
		box(cx, PLAY, cz, cx + 1, PLAY, cz + 1, paint(BLACK))
	box(3, b2, z0 + 1, 12, b2, z1 - 1, paint(BROWN))                      # the nest's floor (a cardboard shelf)
	box(3, F + 10, z0 + 1, 3, b1, z0 + 1, Blocks.AIR)
	ladder(3, z0 + 1, F + 1, b1)
	box(3, b2, z1 - 1, 3, b2, z1 - 1, Blocks.AIR)
	ladder(3, z1 - 1, PLAY, b2)
	box(12, F + 29, z0 + 1, 12, F + 29, z0 + 1, Blocks.AIR)
	ladder(12, z0 + 1, F + 21, F + 29)
	gnaw_hole(13, PLAY, z0 + 3, 13, PLAY + 1, z0 + 4)                     # out onto the control panel
	# the board floor: a workshop among the wires; the nest: shredded tickets
	wire(Vector3i(2, PLAY + 2, z0 + 1), Vector3i(2, PLAY + 2, z1 - 1), RED)
	wire(Vector3i(2, PLAY + 5, z0 + 1), Vector3i(2, PLAY + 5, z1 - 1), YELLOW)
	wire(Vector3i(4, F + 9, z0), Vector3i(11, F + 9, z0), BLUE)
	den(5, PLAY, z0 + 2, 12, PLAY + 6, z1 - 2, "electronics")
	den(4, F + 21, z0 + 2, 11, F + 27, z1 - 2, "paper", 0, 0.6)
	for k in 8:                                                           # prize tickets everywhere
		var t := Vector3i(rng.randi_range(4, 11), F + 21, rng.randi_range(z0 + 2, z1 - 2))
		if at(t.x, t.y, t.z) == Blocks.AIR and Blocks.SOLID[at(t.x, t.y - 1, t.z)] == 1 and _clear_for_heap(t.x, t.y, t.z):
			put(t.x, t.y, t.z, paint(pick([PINK, ORANGE, YELLOW])))


func _table() -> void:
	## The pinball table in the middle (the copy makes the other end): a ramp
	## up, flippers and the drain, slingshots, bumpers, the raised lane, rails.
	box(34, PLAY - 1, PZ0, HALF - 1, PLAY, PZ1, paint(SKY))
	for p: Vector2i in [Vector2i(34, PZ0), Vector2i(34, PZ1 - 1)]:
		box(p.x, F, p.y, p.x + 1, PLAY - 2, p.y + 1, paint(BLACK))
	# glass rails along the sides (a gap at the ramp), a back rail
	box(34, PLAY + 1, PZ0, HALF - 1, PLAY + 2, PZ0, paint(GLASS))
	box(34, PLAY + 1, PZ1, HALF - 1, PLAY + 2, PZ1, paint(GLASS))
	box(34, PLAY + 1, PZ0, 34, PLAY + 2, PZ1, paint(GLASS))
	box(34, PLAY + 1, 44, 34, PLAY + 2, 47, Blocks.AIR)
	stairs(21, F, 44, 1, 0, 13, 4, paint(LGREY), F)                        # the ramp up from the floor
	# the flippers and the drain between them (a hole down to the floor)
	for i in 9:
		box(36 + i, PLAY + 1, 52 + i / 2, 36 + i, PLAY + 2, 53 + i / 2, paint(WHITE))
		box(36 + i, PLAY + 1, 75 - i / 2, 36 + i, PLAY + 2, 74 - i / 2, paint(WHITE))
	box(35, PLAY - 1, 60, 38, PLAY, 67, Blocks.AIR)
	# slingshots
	for i in 4:
		box(40 + i, PLAY + 1, 48, 40 + i, PLAY + 1 + (3 - i), 48, paint(RED))
		box(40 + i, PLAY + 1, 79, 40 + i, PLAY + 1 + (3 - i), 79, paint(RED))
	# bumpers: a drum of wall springs (touch it and it shoves you off) under a painted cap
	for b: Vector2 in [Vector2(52.5, 54.5), Vector2(52.5, 73.5), Vector2(58.5, 63.5)]:
		cyl(b.x, b.y, 2.6, PLAY + 1, PLAY + 2, Blocks.WALL_SPRING)
		cyl(b.x, b.y, 2.6, PLAY + 3, PLAY + 3, paint(pick([RED, YELLOW, ORANGE])))
		put(floori(b.x), PLAY + 4, floori(b.y), Blocks.GLOW)
	# the raised lane over the middle
	stairs(44, PLAY + 1, 61, 1, 0, 5, 6, paint(ORANGE), PLAY + 1)
	box(49, PLAY + 5, 61, HALF - 1, PLAY + 5, 66, paint(ORANGE))
	put(56, PLAY + 6, 63, Blocks.CHEESE)
	# the steel balls (shuffled)
	for p: Vector2 in pick_n([Vector2(46.5, 58.5), Vector2(48.5, 70.5), Vector2(56.5, 46.5), Vector2(56.5, 82.5), Vector2(60.5, 56.5)], 2):
		ball(p.x, PLAY + 2.5, p.y, 1.8, Blocks.SCRAP)
	poi(50, PLAY + 1, 63)


func _claw(x0: int, z0: int) -> void:
	## A claw machine: a glass case of plush toys and cheese, crawl in through
	## the prize chute at the bottom.
	shell(x0, F, z0, x0 + 12, F + 22, z0 + 12, paint(PINK))
	box(x0 + 1, F + 6, z0, x0 + 11, F + 20, z0, paint(CYAN_GLASS))
	box(x0 + 12, F + 6, z0 + 1, x0 + 12, F + 20, z0 + 11, paint(CYAN_GLASS))
	box(x0 + 1, F + 1, z0 + 1, x0 + 11, F + 20, z0 + 11, Blocks.AIR)
	box(x0 + 1, F + 1, z0 + 1, x0 + 11, F + 5, z0 + 11, Blocks.AIR)
	for k in 6:
		ball(x0 + rng.randf_range(3, 9), F + 2, z0 + rng.randf_range(3, 9), 1.6, paint(pick([PINK, LAVENDER, YELLOW, MINT, SKY])))
	for k in 2:
		put(x0 + rng.randi_range(2, 10), F + 1, z0 + rng.randi_range(2, 10), Blocks.CHEESE)
	box(x0 + 12, F, z0 + 5, x0 + 12, F + 1, z0 + 6, Blocks.AIR)            # the prize chute
	box(x0 + 5, F + 21, z0 + 5, x0 + 6, F + 21, z0 + 6, Blocks.SCRAP)      # the claw
	poi(x0 + 6, F + 1, z0 + 6)
