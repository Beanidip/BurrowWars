extends ArenaKit
## The Mailroom. A kraft-paper floor; a labyrinth of corrugated shipping boxes
## (hollow, some lived in) between each base and the middle; a tall wall of
## mail-sorting cubbies along the side wall, its top a rafter walk; tape
## dispensers; and each team's Priority Mail crate (two floors, hollow: the
## vault). Under the floor, a sorting room in the basement: a Pneumatic Tube
## teleporter (the team's) shoots you from there up to the top of the
## cubbies, with a sabotage lever that scrambles it.
## In the middle: a neutral sorting loop of belts runs round the bulldozer bay
## (it carries loose cheese, scrap and lit Mobile TNT; a lever on each side
## turns the whole loop round), and inside it a ring of soft cardboard walls
## where a neutral Bulldozer waits on each side for whoever takes it. Shipping
## tubes under the floor run from a dirt patch on each flank and come up in
## the bay.
##   fixed: the cubbies, the crate, the box labyrinth, the loop, the bay and
##   its bulldozers, the tube and its sorting room, the shipping tubes
##   shuffled: which boxes are lived in, parcels and tape rolls, cheese and
##   scrap in the cubbies and boxes


const SORT_Y := F - 11      # the basement sorting room's floor (stand at it)
const LOOP_A := 52          # z of the loop's outbound lane (the copy makes z 75 its other)
const LOOP_X := 44          # x of the loop's far side
const TUBE_Y := F - 4       # the shipping tubes' floor


func build() -> void:
	ground(F - 1, paint(PEACH), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if (x * 7 + z * 3) % 19 == 0:
				w.set_raw(x, F - 1, z, paint(BROWN))
	worms(6, 6, F - 14, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 14, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 20, SZ - 1, paint(LGREY))
	box(0, F, 0, HALF - 1, F + 20, 0, paint(LGREY))
	box(0, F, SZ - 1, HALF - 1, F + 20, SZ - 1, paint(LGREY))
	base_pocket(paint(PEACH), 12, 22)
	_crate(12, 26)
	_cubbies()
	_sorting_room()
	_labyrinth()
	_loop()
	_bay()
	_shipping_tube(30, 40)
	for p: Vector2i in pick_n([Vector2i(30, 20), Vector2i(50, 30), Vector2i(20, 104), Vector2i(48, 116)], 2):
		_tape_dispenser(p.x, p.y)
	for p: Vector2i in pick_n([Vector2i(14, 60), Vector2i(36, 110), Vector2i(54, 96), Vector2i(26, 92)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)


func _crate(x0: int, z0: int) -> void:
	## The team's Priority Mail crate, hollow: two floors of dens, a ladder up
	## through them and out on top. The vault.
	shell(x0, F - 1, z0, x0 + 10, F + 11, z0 + 9, paint(WHITE))
	box(x0, F + 3, z0, x0 + 10, F + 4, z0, paint(BLUE))                 # the blue band
	box(x0, F + 9, z0 + 9, x0 + 10, F + 9, z0 + 9, paint(RED))
	box(x0 + 1, F + 5, z0 + 1, x0 + 9, F + 5, z0 + 8, paint(PEACH))     # the middle floor
	box(x0 + 10, F, z0 + 4, x0 + 10, F + 2, z0 + 5, Blocks.AIR)
	put(x0 + 1, F + 5, z0 + 1, Blocks.AIR)
	ladder(x0 + 1, z0 + 1, F, F + 5)
	put(x0 + 9, F + 11, z0 + 8, Blocks.AIR)
	ladder(x0 + 9, z0 + 8, F + 6, F + 11)
	den(x0 + 2, F, z0 + 2, x0 + 9, F + 3, z0 + 8, "paper", 1, 0.3)
	den(x0 + 2, F + 6, z0 + 2, x0 + 8, F + 9, z0 + 7, "paper", 0, 0.3)
	poi(x0 + 5, F + 12, z0 + 4)


func _cubbies() -> void:
	## Mail-sorting cubbies along the side wall: shelves every three blocks,
	## dividers every four, a ladder up the end; the top is the rafter walk.
	const X0 := 1
	const X1 := 5
	box(X0, F, 30, X1, F + 12, 100, paint(BROWN))
	for y in [F, F + 3, F + 6, F + 9]:
		for z in range(31, 100, 4):
			box(X0, y, z, X1 - 1, y + 1, z + 2, Blocks.AIR)              # the pigeonholes
			if rng.randf() < 0.25:
				put(X0 + 1, y, z + 1, Blocks.SCRAP if rng.randf() < 0.7 else Blocks.CHEESE)
	ladder(X1 + 1, 30, F, F + 12)
	ladder(X1 + 1, 100, F, F + 12)
	box(X0, F + 13, 62, X0, F + 15, 62, paint(GLASS))                   # the tube's glass, up the cubbies
	poi(3, F + 13, 64)


func _sorting_room() -> void:
	## The basement sorting room: an open shaft down to it, the tube's
	## entrance, its lever, a den of dead letters. The exit is on the cubbies.
	box(30, SORT_Y, 56, 40, SORT_Y + 3, 70, Blocks.AIR)
	box(30, SORT_Y - 1, 56, 40, SORT_Y - 1, 70, paint(GREY))
	box(31, F - 1, 58, 32, F - 1, 59, Blocks.AIR)
	box(31, SORT_Y, 58, 32, F - 2, 59, Blocks.AIR)
	ladder(31, 58, SORT_Y, F - 1)
	mg_printer(Vector3i(36, SORT_Y, 66), Vector3i(3, F + 13, 66), 0, "tube")
	mg_lever(Vector3i(38, SORT_Y, 66), "tube", "tele")
	den(33, SORT_Y, 60, 39, SORT_Y + 2, 64, "paper", 1, 0.3)
	poi(35, SORT_Y, 63)


func _labyrinth() -> void:
	## Corrugated shipping boxes stacked into a maze between the base and the
	## middle: each a hollow box with a door or two, some lived in.
	var boxes := [Vector3i(24, 26, 7), Vector3i(34, 30, 6), Vector3i(24, 40, 5), Vector3i(36, 44, 6), Vector3i(20, 90, 7),
		Vector3i(32, 94, 5), Vector3i(42, 104, 6), Vector3i(22, 108, 6), Vector3i(48, 18, 5)]
	var lived: Array = pick_n(range(boxes.size()), 3)
	for i in boxes.size():
		var b: Vector3i = boxes[i]
		var s := b.z
		shell(b.x, F - 1, b.y, b.x + s, F + s - 1, b.y + s, paint(PEACH if i % 2 == 0 else ORANGE))
		box(b.x + s / 2, F + s - 1, b.y, b.x + s / 2, F + s - 1, b.y + s, paint(SKY))   # packing tape
		box(b.x + s, F, b.y + s / 2 - 1, b.x + s, F + 1, b.y + s / 2, Blocks.AIR)    # doors
		box(b.x, F, b.y + s / 2 - 1, b.x, F + 1, b.y + s / 2, Blocks.AIR)
		if lived.has(i):
			den(b.x + 1, F, b.y + 1, b.x + s - 1, F + mini(s - 3, 3), b.y + s - 1, "paper", 0, 0.3)
		poi(b.x + s / 2, F, b.y + s / 2)


func _loop() -> void:
	## The neutral sorting loop round the middle: out along z 52, round the
	## far side at x 44, back along z 75; the copy closes it. Anyone's; a
	## lever on each side turns the whole loop round ("*sort").
	mg_belt(Vector3i(HALF - 1, F, LOOP_A), Vector3i(-1, 0, 0), HALF - 1 - LOOP_X, NEUTRAL, "*sort")
	mg_belt(Vector3i(LOOP_X, F, LOOP_A), Vector3i(0, 0, 1), SZ - 1 - LOOP_A - LOOP_A, NEUTRAL, "*sort")
	mg_belt(Vector3i(LOOP_X, F, SZ - 1 - LOOP_A), Vector3i(1, 0, 0), HALF - LOOP_X, NEUTRAL, "*sort")
	mg_lever(Vector3i(LOOP_X + 2, F, 63), "*sort", "belt")
	poi(LOOP_X, F, 63)


func _bay() -> void:
	## The bulldozer bay: a ring of soft cardboard walls round the middle,
	## gaps on each side, a neutral Bulldozer parked in it facing the other.
	tube(63.5, 63.5, 8.0, 7.0, F, F + 2, paint(PEACH))
	box(55, F, 61, 57, F + 2, 66, Blocks.AIR)                           # the bay's gaps
	box(61, F, 55, 66, F + 2, 57, Blocks.AIR)
	mg_machine(Vector3i(59, F, 63), Blocks.DOZER, -PI / 2.0, NEUTRAL)
	poi(60, F, 63)


func _shipping_tube(x: int, z: int) -> void:
	## A shipping tube under the floor: a dirt patch on the flank, a short
	## drop, a tube to under the bay, then up a ladder through its floor.
	dirt_hatch(x, z, F, TUBE_Y)
	walk_tunnel(Vector3(x + 0.5, TUBE_Y, z + 0.5), Vector3(x + 0.5, TUBE_Y, 60.5))
	walk_tunnel(Vector3(x + 0.5, TUBE_Y, 60.5), Vector3(60.5, TUBE_Y, 60.5))
	put(61, F - 1, 60, Blocks.AIR)
	box(61, TUBE_Y, 60, 61, F - 2, 60, Blocks.AIR)
	ladder(61, 60, TUBE_Y, F - 1)
	poi(x, TUBE_Y, 50)


func _tape_dispenser(x: int, z: int) -> void:
	box(x, F, z, x + 5, F + 2, z + 3, paint(CHARCOAL))
	hcyl("x", x + 1, x + 4, F + 4.5, z + 1.5, 2.0, paint(GLASS), 1.0)
	put(x + 2, F + 3, z + 1, Blocks.SCRAP)
	poi(x + 2, F + 3, z + 1)


func cave_links() -> Array:
	return [Vector3(35.5, SORT_Y, 68.5)]
