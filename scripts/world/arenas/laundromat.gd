extends ArenaKit
## The Laundromat. A tiled floor with a row of giant front-loading washers and
## dryers down each team's side (hollow, their round doors open on some),
## rolling laundry carts, stacked folded-towel forts in the middle, and the
## long folding table across the centre (the Moon Cheese lands on it).
## Each washer has a detergent shelf on its front; a Clothespin Zip-Line runs
## from above that shelf down to the folding table (neutral: anyone rides).
## Springs hidden in floor laundry baskets launch you up onto the shelves.
## Behind the dryers, a dirt patch drops down the Lint-Trap Tunnel into the
## basement caves: the slow way round for a hauler dodging the ziplines.
## The team's vault is a hollow detergent box by the base.
##   fixed: washers, dryers, shelves, ziplines, baskets and springs, folding
##   table, towel forts, the detergent box, the lint traps
##   shuffled: which washer drums are open dens, carts, odd socks, cheese and
##   scrap in the drums and on the towels


const UNITS := [[26, 30, false, 41], [26, 46, false, 55], [26, 80, true, 80], [26, 96, true, 86]]   # [x0, z0, dryer, where its line meets the table]
const TABLE_Y := F + 4      # the folding table's top layer (stand on it at TABLE_Y + 1)
const SHELF_Y := F + 5      # a washer's detergent shelf
const LINT := [Vector2i(23, 84), Vector2i(23, 100)]


func build() -> void:
	ground(F - 1, paint(WHITE), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if x % 6 == 0 or z % 6 == 0:
				w.set_raw(x, F - 1, z, paint(SKY))   # the grout
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 22, SZ - 1, paint(MINT))
	box(0, F, 0, HALF - 1, F + 22, 0, paint(MINT))
	box(0, F, SZ - 1, HALF - 1, F + 22, SZ - 1, paint(MINT))
	base_pocket(paint(WHITE), 12, 22)
	_detergent_box(12, 28)
	var open: Array = pick_n([0, 1, 2, 3], 2)
	for i in UNITS.size():
		var u: Array = UNITS[i]
		_unit(int(u[0]), int(u[1]), bool(u[2]), open.has(i), int(u[3]))
	_table()
	_towel_fort(40, 58)
	_towel_fort(44, 76)
	for g: Vector2i in LINT:
		dirt_hatch(g.x, g.y, F, F - 12)
		poi(g.x, F - 12, g.y)
	for p: Vector2i in pick_n([Vector2i(44, 20), Vector2i(16, 66), Vector2i(48, 112), Vector2i(36, 120)], 2):
		_cart(p.x, p.y)
	for p: Vector2i in pick_n([Vector2i(20, 50), Vector2i(50, 40), Vector2i(18, 118), Vector2i(54, 100)], 2):
		box(p.x, F, p.y, p.x + 2, F, p.y, paint(pick([RED, PINK, LIME, NAVY])))   # an odd sock
		if at(p.x + 1, F + 1, p.y) == Blocks.AIR:
			put(p.x + 1, F + 1, p.y, Blocks.CHEESE)
			poi(p.x + 1, F + 1, p.y)


func _detergent_box(x0: int, z0: int) -> void:
	## A giant detergent box by the base, hollow: the team's vault. A scoop
	## door, a den inside, a ladder to its top.
	shell(x0, F - 1, z0, x0 + 9, F + 10, z0 + 7, paint(ORANGE))
	box(x0 + 1, F + 6, z0, x0 + 8, F + 8, z0, paint(BLUE))             # the label
	box(x0 + 9, F, z0 + 3, x0 + 9, F + 2, z0 + 4, Blocks.AIR)
	ladder(x0 + 10, z0 + 6, F, F + 10)
	den(x0 + 1, F, z0 + 1, x0 + 8, F + 3, z0 + 6, "fabric", 1, 0.3)
	poi(x0 + 5, F + 11, z0 + 4)


func _unit(x0: int, z0: int, dryer: bool, open: bool, table_z: int) -> void:
	## A front-loading washer (or dryer): a tall hollow box, a round door on
	## its front (open on some: a den in the drum), a detergent shelf on the
	## front, a basket spring under the shelf, the zip line from the shelf to
	## the folding table, a ladder up its side to the top.
	var col := LGREY if dryer else WHITE
	var x1 := x0 + 9
	var z1 := z0 + 10
	var zc := z0 + 5
	shell(x0, F - 1, z0, x1, F + 15, z1, paint(col))
	box(x0 + 1, F + 13, z0 + 1, x1 - 1, F + 14, z0 + 3, paint(DGREY))   # the control panel
	for dy in range(-3, 4):
		for dz in range(-3, 4):
			var d := Vector2(dy, dz).length()
			if d <= 3.2:
				put(x1, F + 6 + dy, zc + dz, paint(CHARCOAL) if d > 2.3 else (Blocks.AIR if open else paint(GLASS)))
	if open:
		box(x1 - 1, F + 4, zc - 2, x1 - 1, F + 8, zc + 2, Blocks.AIR)
		den(x0 + 1, F, z0 + 1, x1 - 1, F + 3, z1 - 1, "fabric", 1, 0.35)
		box(x0 + 1, F + 3, z0 + 1, x1 - 1, F + 3, z1 - 1, paint(col))   # the drum's floor (the den is under it)
		box(x1, F, zc - 1, x1, F + 2, zc + 1, Blocks.AIR)                # and a gnawed way into the den
	# the detergent shelf on the front, and its spring in a basket
	box(x1 + 1, SHELF_Y, zc - 2, x1 + 3, SHELF_Y, zc + 4, paint(BROWN))
	_basket(x1 + 5, zc)
	# the clothesline: pinned to the washer's face beside its door, over the
	# shelf's end, down to the table
	var a := Vector3i(x1 + 1, SHELF_Y + 2, zc + 4)
	mg_zip(a, a + Vector3i(-1, 0, 0), Vector3i(53, TABLE_Y + 1, table_z), Vector3i(53, TABLE_Y, table_z), NEUTRAL)
	ladder(x0 - 1, zc, F, F + 15)
	put(x0 + 4, F + 16, zc, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(x0 + 4, F + 16, zc)
	poi(x1 + 2, SHELF_Y + 1, zc)


func _basket(cx: int, cz: int) -> void:
	## A laundry basket on the floor with a spring hidden in the washing.
	tube(cx + 0.5, cz + 0.5, 2.6, 1.6, F, F, paint(WHITE))
	mg_block(Vector3i(cx, F, cz), Blocks.SPRING, NEUTRAL)
	put(cx + 1, F, cz, paint(PINK))
	put(cx - 1, F, cz + 1, paint(SKY))


func _table() -> void:
	## The long folding table across the middle (the copy makes the rest), on
	## four legs, with ladders up two of them; its top is the Moon Cheese pad.
	box(52, TABLE_Y, 40, HALF - 1, TABLE_Y, 87, paint(LGREY))
	for z: int in [40, 87]:
		box(52, F, z, 53, TABLE_Y - 1, z, paint(DGREY))
	ladder(51, 41, F, TABLE_Y)
	ladder(51, 86, F, TABLE_Y)
	box(56, TABLE_Y + 1, 60, 60, TABLE_Y + 2, 66, paint(PINK))          # a folded towel pile on it
	put(58, TABLE_Y + 3, 63, Blocks.CHEESE)
	poi(58, TABLE_Y + 3, 63)


func _towel_fort(x0: int, z0: int) -> void:
	## Folded towels stacked into a little fort: walls of towel stacks with a
	## gap to get in, a towel roof over half.
	var cols := [SKY, PINK, LIME, LAVENDER, PEACH]
	for k in 4:
		box(x0, F + k, z0, x0 + 6, F + k, z0, paint(cols[k % cols.size()]))
		box(x0, F + k, z0 + 6, x0 + 6, F + k, z0 + 6, paint(cols[(k + 2) % cols.size()]))
		box(x0, F + k, z0, x0, F + k, z0 + 6, paint(cols[(k + 1) % cols.size()]))
	box(x0, F, z0 + 2, x0, F + 2, z0 + 4, Blocks.AIR)                   # the way in
	box(x0, F + 4, z0, x0 + 3, F + 4, z0 + 6, paint(WHITE))
	put(x0 + 3, F, z0 + 3, Blocks.SCRAP if rng.randf() < 0.5 else Blocks.CHEESE)
	poi(x0 + 3, F, z0 + 3)


func _cart(x: int, z: int) -> void:
	## A rolling laundry cart: a wire basket on wheels, open on top.
	for c: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4)]:
		put(x + c.x, F, z + c.y, paint(CHARCOAL))
	shell(x, F + 1, z, x + 4, F + 4, z + 4, paint(LGREY))
	box(x + 1, F + 4, z + 1, x + 3, F + 4, z + 3, Blocks.AIR)
	put(x + 2, F + 2, z + 2, paint(PINK))


func cave_links() -> Array:
	var out: Array = []
	for g: Vector2i in LINT:
		out.append(Vector3(g.x + 0.5, F - 12, g.y + 0.5))
	return out
