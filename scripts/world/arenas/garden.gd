extends ArenaKit
## Garden. A lawn over deep soil full of worm tunnels, raised wooden beds with
## plants towering over the rats (sunflowers whose heads are platforms, bean
## poles to climb), a compost heap stuffed with scraps, a big oak, stepping
## stones from the base, and a birdbath in the middle of the garden.
##   fixed: beds and their sunflowers, the oak, the compost heap, the birdbath,
##   the stepping-stone path, the fence
##   shuffled: tunnel openings, puddles, toadstools, the gnome, the watering
##   can (scrap), flower clumps, deposits


func build() -> void:
	ground(F - 1, Blocks.GRASS, Blocks.DIRT, Blocks.STONE, 12)
	worms(10, 8, F - 6, 1.5)
	scatter(Blocks.CHEESE, 8, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	# the fence round the garden
	for z in range(0, SZ):
		if z % 3 != 2:
			box(0, F, z, 0, F + 12, z, Blocks.WOOD)
	for x in range(0, HALF):
		if x % 3 != 2:
			box(x, F, 0, x, F + 12, 0, Blocks.WOOD)
			box(x, F, SZ - 1, x, F + 12, SZ - 1, Blocks.WOOD)
	box(0, F + 9, 0, HALF - 1, F + 9, 0, Blocks.WOOD)
	box(0, F + 9, SZ - 1, HALF - 1, F + 9, SZ - 1, Blocks.WOOD)
	box(0, F + 9, 0, 0, F + 9, SZ - 1, Blocks.WOOD)
	base_pocket(Blocks.GRASS, 10, 22)
	# worm-hole openings down to the tunnels (shuffled)
	for p: Vector2i in pick_n([Vector2i(30, 14), Vector2i(14, 32), Vector2i(46, 40), Vector2i(26, 70), Vector2i(52, 92),
			Vector2i(10, 104), Vector2i(26, 110), Vector2i(58, 60)], 4):   # (clear of the compost heap's way in)
		walk_tunnel(Vector3(p.x, F, p.y), Vector3(p.x + 6, F - 8, p.y + 4), 2, 1)
		poi(p.x, F, p.y)
	# stepping stones from the base toward the middle
	for i in 9:
		cyl(24 + i * 4.5, 12 + i * 5.5, 1.8, F - 1, F - 1, Blocks.STONE)
	_bed(26, 32, 44, 50, true)
	_bed(4, 60, 22, 82, false)
	_bed(30, 86, 50, 108, true)
	_oak(48, 70)
	_compost()
	_birdbath()
	# shuffled small things
	for p: Vector2i in pick_n([Vector2i(40, 24), Vector2i(12, 46), Vector2i(56, 34), Vector2i(20, 94), Vector2i(54, 118)], 2):
		ball(p.x + 0.5, F - 1, p.y + 0.5, 3.5, Blocks.WATER, 0.5, [Blocks.GRASS, Blocks.DIRT])   # puddles
	for p: Vector2i in pick_n([Vector2i(34, 6), Vector2i(8, 40), Vector2i(42, 58), Vector2i(24, 116), Vector2i(58, 100), Vector2i(16, 124)], 3):
		toadstool(p.x, F, p.y, rng.randi_range(4, 7), rng.randf_range(2.5, 3.5))
	bin_somewhere([Vector2i(20, 40), Vector2i(54, 50), Vector2i(10, 116), Vector2i(26, 62), Vector2i(54, 78), Vector2i(40, 60)],
			6, paint(ORANGE), {Blocks.DIRT: 3, Blocks.SCRAP: 4, Blocks.STONE: 2, Blocks.OBSIDIAN: 1}, 2)   # a big pot of junk and soil
	_gnome(pick([Vector2i(44, 16), Vector2i(10, 90), Vector2i(56, 122)]))
	var can: Vector2i = pick([Vector2i(36, 60), Vector2i(14, 112), Vector2i(58, 46)])
	hcyl("x", can.x, can.x + 6, F + 2.5, can.y + 0.5, 2.5, Blocks.SCRAP, 1.5)   # the watering can, on its side
	for p: Vector2i in pick_n([Vector2i(28, 26), Vector2i(50, 22), Vector2i(8, 56), Vector2i(40, 80), Vector2i(26, 122), Vector2i(60, 76)], 4):
		var colour: int = pick([RED, YELLOW, PINK, PURPLE, ORANGE, WHITE])
		for k in 5:
			var fx := p.x + rng.randi_range(-2, 2)
			var fz := p.y + rng.randi_range(-2, 2)
			var h := rng.randi_range(3, 6)
			box(fx, F, fz, fx, F + h - 1, fz, paint(GREEN))
			put(fx, F + h, fz, paint(colour))


func _bed(x0: int, z0: int, x1: int, z1: int, sunflowers: bool) -> void:
	## A raised wooden bed, 4 up, soil inside; stones up to it on two sides.
	box(x0, F, z0, x1, F + 3, z1, Blocks.WOOD)
	box(x0 + 1, F, z0 + 1, x1 - 1, F + 2, z1 - 1, Blocks.DIRT)
	box(x0 + 1, F + 3, z0 + 1, x1 - 1, F + 3, z1 - 1, Blocks.GRASS)
	stairs(x0 - 4, F, (z0 + z1) / 2, 1, 0, 4, 2, Blocks.STONE, F)
	stairs((x0 + x1) / 2, F, z1 + 4, 0, -1, 4, 2, Blocks.STONE, F)
	# a rat's larder dug into the soil, under a patch of turned earth (shuffled)
	for k in 12:
		var px := rng.randi_range(x0 + 3, x1 - 3)
		var pz := rng.randi_range(z0 + 3, z1 - 3)
		if absi(px - (x0 + 5)) <= 2 and absi(pz - (z0 + 5)) <= 2 or absi(px - (x1 - 5)) <= 2 and absi(pz - (z1 - 5)) <= 2:
			continue   # (not under a sunflower)
		box(px - 1, F, pz - 1, px + 1, F + 1, pz + 1, Blocks.AIR)
		jumble(px - 1, F, pz - 1, px + 1, F, pz + 1, [Blocks.AIR], {Blocks.AIR: 4, paint(OLIVE): 2, Blocks.SCRAP: 2}, 1)
		box(px - 1, F + 3, pz - 1, px + 1, F + 3, pz + 1, Blocks.DIRT)
		secrets.append(["cache", Vector3i(px, F + 4, pz)])
		break
	var top := F + 4
	if sunflowers:
		# two sunflowers: a stalk with leaves to climb, a head 20+ up you can stand on
		for k in 2:
			var sx := x0 + 5 + k * (x1 - x0 - 10)
			var sz := z0 + 5 + k * (z1 - z0 - 10)
			var h := 20 + k * 4
			cyl(sx + 0.5, sz + 0.5, 1.0, top, top + h, paint(GREEN))
			for y in range(top + 5, top + h - 2, 5):
				box(sx - 3, y, sz, sx - 1, y, sz + 1, Blocks.LEAVES)
			cyl(sx + 0.5, sz + 0.5, 5.5, top + h + 1, top + h + 1, paint(YELLOW))
			cyl(sx + 0.5, sz + 0.5, 3.0, top + h + 1, top + h + 1, paint(BROWN))
			ladder(sx + 2, sz, top, top + h + 1)          # (up through the flower head, onto it)
			put(sx, top + h + 2, sz, Blocks.CHEESE)
			poi(sx, top + h + 2, sz)
	else:
		# a bean row up poles and a tomato bush
		for i in 3:
			var bx := x0 + 4 + i * 6
			box(bx, top, z0 + 4, bx, top + 18, z0 + 4, Blocks.WOOD)
			ladder(bx + 1, z0 + 4, top, top + 17)
			ball(bx + 0.5, top + 14, z0 + 4.5, 2.5, Blocks.LEAVES, 1.2, [Blocks.AIR])
		ball(x0 + 9.5, top + 4, z1 - 6.5, 5.0, Blocks.LEAVES, 0.9, [Blocks.AIR])
		for k in 4:
			ball(x0 + 7.5 + rng.randf_range(-3, 3), top + 4 + rng.randf_range(-2, 3), z1 - 6.5 + rng.randf_range(-3, 3), 1.3, paint(RED))


func _oak(x: int, z: int) -> void:
	cyl(x + 0.5, z + 0.5, 2.2, F, F + 22, Blocks.WOOD)
	ladder(x + 3, z + 1, F, F + 21)
	# the trunk is hollow: a gnawed way in at the roots, a den inside, a rope
	# up to a knothole onto the ivy
	box(x - 1, F, z - 1, x + 1, F + 14, z + 1, Blocks.AIR)
	gnaw_hole(x - 2, F, z, x - 2, F + 1, z)
	ladder(x + 1, z + 1, F, F + 14)
	box(x + 2, F + 14, z + 1, x + 2, F + 15, z + 1, Blocks.AIR)
	put(x - 1, F, z - 1, Blocks.CHEESE)
	put(x, F, z - 1, paint(OLIVE))
	put(x + 1, F, z - 1, Blocks.SCRAP)
	put(x - 1, F, z + 1, paint(BROWN))
	put(x - 2, F + 3, z - 1, Blocks.GLOW)
	chew(x - 2, F, z - 2, x + 2, F + 14, z + 2, 6, PEACH)
	secrets.append(["den", Vector3i(x, F, z)])
	ball(x + 0.5, F + 26, z + 0.5, 9.0, Blocks.LEAVES, 0.6, [Blocks.AIR])
	box(x - 6, F + 21, z, x + 6, F + 21, z, Blocks.WOOD)                    # a bough to walk along
	box(x - 6, F + 22, z, x + 6, F + 23, z + 1, Blocks.AIR)                 # (room on it, through the leaves)
	box(x + 3, F + 22, z + 1, x + 3, F + 23, z + 1, Blocks.AIR)
	put(x - 5, F + 22, z, Blocks.CHEESE)
	poi(x, F + 22, z)


func _compost() -> void:
	## A heap of rotting scraps: dirt with cheese rinds all through it.
	dome(46.5, F, 118.5, 10.0, 7.0, Blocks.DIRT)
	for i in 6:
		put(rng.randi_range(40, 52), F + rng.randi_range(1, 4), rng.randi_range(112, 124), Blocks.CHEESE)
	walk_tunnel(Vector3(36, F, 118), Vector3(46, F, 118), 2, 0)
	poi(46, F, 118)
	# a warm chamber in the heap's heart, where the rats sleep
	ball(46.5, F + 1.5, 118.5, 2.6, Blocks.AIR, 0.8, [Blocks.DIRT, Blocks.CHEESE])
	box(44, F - 1, 116, 49, F - 1, 121, Blocks.DIRT)
	bedding(47, F, 116, 49, 121, SHREDS["garden"], 0.5)   # (past the end of the way in: the tunnel stays clear)
	put(48, F + 2, 118, Blocks.GLOW)
	record_den(44, F, 116, 49, 121)


func _birdbath() -> void:
	## In the middle of the garden (the copy completes it): a stone pedestal
	## with ivy to climb, and a shallow basin of water on top.
	var c := 63.5
	cyl(c, c, 2.5, F, F + 12, Blocks.STONE)
	cyl(c, c, 8.0, F + 13, F + 13, Blocks.STONE)
	tube(c, c, 8.0, 6.5, F + 14, F + 14, Blocks.STONE, -1)
	cyl(c, c, 6.4, F + 14, F + 14, Blocks.WATER)
	ladder(55, 63, F, F + 14)                                   # ivy up the side, to the rim
	poi(c, F + 15, c)


func _gnome(p: Vector2i) -> void:
	cyl(p.x + 0.5, p.y + 0.5, 2.0, F, F + 4, paint(BLUE))            # coat
	# hollow (he's plaster): a gnawed hole in the back, a stash inside
	box(p.x - 1, F, p.y - 1, p.x + 1, F + 2, p.y + 1, Blocks.AIR)
	gnaw_hole(p.x - 2, F, p.y, p.x - 2, F + 1, p.y)
	put(p.x + 1, F, p.y - 1, Blocks.CHEESE)
	put(p.x + 1, F, p.y + 1, Blocks.SCRAP)
	put(p.x, F, p.y + 1, paint(OLIVE))
	put(p.x + 1, F + 2, p.y, Blocks.GLOW)
	record_den(p.x - 1, F, p.y - 1, p.x + 1, p.y + 1)
	ball(p.x + 0.5, F + 6, p.y + 0.5, 1.8, paint(PEACH))              # face
	ball(p.x + 1.5, F + 5, p.y + 0.5, 1.5, paint(WHITE))              # beard
	for y in 5:                                                         # pointy hat
		cyl(p.x + 0.5, p.y + 0.5, 2.0 - y * 0.4, F + 8 + y, F + 8 + y, paint(RED))
