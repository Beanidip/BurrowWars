extends PackArena
## Under the Bed (map pack 2). A carpeted floor; most of each half lies under
## a bed frame whose slats leave gaps of open sky between them. Along the
## wall the mattress sits on the slats, with a quilt hanging down to the floor
## as a ramp up to the overlook on top. Dust bunnies (soft, diggable), lost
## socks and shoebox bunkers clutter the dark underneath; the open floor round
## the middle is where the Celestial Moon Cheese comes down.
##   fixed: the bed frame, slats, mattress and quilt ramp, bedposts
##   shuffled: the shoeboxes and what's in them, the dust bunnies, cheese, props

const SLATS_X := [23, 56]   # the bare slats run between these (the mattress covers the rest)


func build() -> void:
	floor_and_riches(paint(LAVENDER))
	for z in SZ:   # the carpet's woven rows
		for x in HALF:
			if (x + z * 2) % 9 == 0:
				w.set_raw(x, F - 1, z, paint(PURPLE))
	box(0, F, 0, 1, F + 26, SZ - 1, paint(PEACH))               # the bedroom walls
	box(0, F, 0, HALF - 1, F + 26, 1, paint(PEACH))
	box(0, F, SZ - 2, HALF - 1, F + 26, SZ - 1, paint(PEACH))
	box(0, F, 2, 1, F + 1, SZ - 3, paint(WHITE))                # the skirting board
	base_pocket(paint(LAVENDER), 12, 22)
	_bed()
	_shoeboxes()
	for k in 5:   # dust bunnies: soft grey drifts, dig straight through them
		var x := rng.randi_range(26, 54)
		var z := rng.randi_range(30, 100)
		if absi(z - 61) > 4:
			ball(x + 0.5, F + 0.5, z + 0.5, rng.randf_range(1.6, 2.4), paint(LGREY), 0.7, [Blocks.AIR])
	surface_cheese([Vector2i(30, 34), Vector2i(44, 50), Vector2i(36, 90), Vector2i(52, 76), Vector2i(58, 112), Vector2i(26, 112)], 3)
	hollow_segments(4, 14, F + 11, F + 15, [30, 70, 88], 9, Vector2i.ZERO, "fabric", 3)
	dress_set()
	burrow_dens("fabric")


func _bed() -> void:
	## Four posts, side rails, slats with sky between them, the mattress and
	## quilt along the wall, a quilt ramp from the floor to its top.
	for p: Vector2i in [Vector2i(2, 24), Vector2i(55, 24), Vector2i(2, 104), Vector2i(55, 104)]:
		box(p.x, F, p.y, p.x + 1, F + 10, p.y + 1, Blocks.WOOD)
	box(2, F + 9, 24, 56, F + 10, 25, Blocks.WOOD)              # the rails
	box(2, F + 9, 104, 56, F + 10, 105, Blocks.WOOD)
	for z in range(26, 104, 7):                                  # the slats
		box(2, F + 10, z, SLATS_X[1], F + 10, z + 2, Blocks.WOOD)
	box(2, F + 11, 24, 22, F + 15, 105, paint(WHITE))           # the mattress
	box(2, F + 15, 24, 22, F + 15, 105, paint(SKY))             # the quilt on top
	for z in range(27, 104, 8):
		box(2, F + 15, z, 22, F + 15, z, paint(BLUE))           # its stitching
	stairs(38, F, 60, -1, 0, 16, 3, paint(BLUE), F)             # the quilt hanging down: a ramp up
	box(23, F + 11, 59, 23, F + 15, 63, Blocks.AIR)
	poi(12, F + 16, 61)


func _shoeboxes() -> void:
	## Cardboard shoebox bunkers under the bed: a doorway at one end, lids
	## on, something kept inside (shuffled), one of them plugged with dirt.
	var spots := [Vector2i(28, 36), Vector2i(28, 84), Vector2i(44, 30), Vector2i(44, 92), Vector2i(36, 70)]
	var chosen := pick_n(spots, 3)
	for i in chosen.size():
		var p: Vector2i = chosen[i]
		shell(p.x, F, p.y, p.x + 7, F + 4, p.y + 5, paint(BROWN))
		box(p.x, F + 4, p.y, p.x + 7, F + 4, p.y + 5, paint(PEACH))   # the lid
		box(p.x, F, p.y + 2, p.x, F + 1, p.y + 3, Blocks.AIR)
		if i == 0:
			box(p.x, F, p.y + 2, p.x, F + 1, p.y + 3, Blocks.DIRT)
		put(p.x + 5, F, p.y + 2, Blocks.SCRAP)
		put(p.x + 6, F, p.y + 3, pick([Blocks.CHEESE, Blocks.SCRAP]))
		poi(p.x + 3, F, p.y + 3)
