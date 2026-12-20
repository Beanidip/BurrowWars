extends ArenaKit
## The Attic Craft Table. Bare attic floorboards under a sloping roof, the
## clutter of a craft hobby spread over them: stacked shoebox forts, giant
## thread spools standing on end, a button jar knocked on its side with the
## buttons spilled out, and a mason jar in the middle with a neutral Crane
## bolted to its lid (it swings at anyone who walks under it).
## Overhead, two wooden rafters run the length of each half; Clothespin
## Zip-Lines criss-cross between them (neutral: anyone rides). The spool tops
## are Launch Pads: chalk arrows point the glide toward the mason jar for a
## Paper Airplane. Loose floorboards and the button jar's mouth hide dirt
## patches that drop straight down to the basement caves.
## The team's vault is a hollow shoebox by the base.
##   fixed: rafters, ziplines, posts and ladders, spools and their arrows, the
##   mason jar and its crane, the button jar, the shoebox vault and forts, the
##   floorboard shafts
##   shuffled: which forts are dens, spilled buttons, pin cushions, cheese and
##   scrap on the spools and in the forts


const RAFT := F + 16                     # the rafters' top layer (walk on RAFT + 1)
const RAFTERS := [34, 54]                # x of each rafter beam (2 wide), z 30..97
const LID := F + 10                      # the mason jar's lid
const SPOOLS := [Vector2i(42, 36), Vector2i(42, 90)]
const HATCHES := [Vector2i(30, 50), Vector2i(30, 76), Vector2i(14, 110)]


func build() -> void:
	ground(F - 1, paint(PEACH), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if z % 5 == 0:
				w.set_raw(x, F - 1, z, paint(BROWN))   # the gaps between the boards
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 24, SZ - 1, paint(BROWN))
	box(0, F, 0, HALF - 1, F + 24, 0, paint(BROWN))
	box(0, F, SZ - 1, HALF - 1, F + 24, SZ - 1, paint(BROWN))
	base_pocket(paint(PEACH), 12, 22)
	_shoebox_vault(12, 28)
	_rafters()
	for s: Vector2i in SPOOLS:
		_spool(s.x, s.y)
	_mason_jar()
	_button_jar(8, 104)
	var dens: Array = pick_n([0, 1], 1)
	_shoebox_fort(24, 14, dens.has(0))
	_shoebox_fort(24, 100, dens.has(1))
	for g: Vector2i in HATCHES:
		dirt_hatch(g.x, g.y, F, F - 12)
		poi(g.x, F - 12, g.y)
	for p: Vector2i in pick_n([Vector2i(48, 20), Vector2i(20, 82), Vector2i(50, 108), Vector2i(46, 62)], 2):
		_pin_cushion(p.x, p.y)


func _shoebox_vault(x0: int, z0: int) -> void:
	## A shoebox by the base, hollow: the team's vault. Its lid sits askew on
	## top, a door cut in the end, a ladder up the side, a den inside.
	shell(x0, F - 1, z0, x0 + 10, F + 6, z0 + 7, paint(ORANGE))
	box(x0 - 1, F + 7, z0 - 1, x0 + 9, F + 7, z0 + 8, paint(WHITE))     # the lid, pushed back a bit
	box(x0 + 1, F + 3, z0, x0 + 8, F + 4, z0, paint(WHITE))             # the label
	box(x0 + 10, F, z0 + 3, x0 + 10, F + 2, z0 + 4, Blocks.AIR)
	ladder(x0 + 11, z0 + 6, F, F + 7)
	den(x0 + 1, F, z0 + 1, x0 + 9, F + 3, z0 + 6, "fabric", 1, 0.3)
	poi(x0 + 5, F + 8, z0 + 4)


func _shoebox_fort(x0: int, z0: int, den_inside: bool) -> void:
	## Two shoeboxes stacked crosswise: a fort, a ladder up the side, the top
	## box's roof as a lookout with a post up to the rafter above it.
	var cols := [PINK, SKY, LIME, LAVENDER]
	var c0: int = pick(cols)
	shell(x0, F - 1, z0, x0 + 8, F + 5, z0 + 12, paint(c0))
	box(x0 + 8, F, z0 + 5, x0 + 8, F + 2, z0 + 7, Blocks.AIR)          # the way in
	shell(x0 + 1, F + 6, z0 + 2, x0 + 13, F + 10, z0 + 10, paint(pick(cols)))
	box(x0 + 13, F + 7, z0 + 5, x0 + 13, F + 8, z0 + 7, Blocks.AIR)     # a window in the top box
	ladder(x0 - 1, z0 + 6, F, F + 5)
	ladder(x0 + 14, z0 + 3, F, F + 10)
	if den_inside:
		den(x0 + 1, F, z0 + 1, x0 + 7, F + 3, z0 + 11, "junk", 1, 0.35)
	else:
		stash(x0 + 2, F, z0 + 2, x0 + 6, F, z0 + 10, {Blocks.SCRAP: 3, Blocks.DIRT: 2}, 1)
	put(x0 + 6, F + 11, z0 + 6, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(x0 + 6, F + 11, z0 + 6)


func _rafters() -> void:
	## Two wooden rafters running down the half, a post with a ladder up to
	## each from the floor, and the criss-cross clothesline zip lines strung
	## from one rafter to the other.
	for x0: int in RAFTERS:
		box(x0, RAFT, 30, x0 + 1, RAFT, 97, paint(BROWN))
		for z: int in [30, 97]:
			box(x0, F, z, x0 + 1, RAFT - 1, z, paint(BROWN))           # the posts at the ends
		ladder(x0 - 1, 31, F, RAFT)
		ladder(x0 - 1, 96, F, RAFT)
		poi(x0, RAFT + 1, 63)
	var a0: int = RAFTERS[0] + 1
	var b0: int = RAFTERS[1]
	for pair: Array in [[34, 52], [52, 34], [75, 93], [93, 75]]:
		var a := Vector3i(a0, RAFT + 1, int(pair[0]))
		var b := Vector3i(b0, RAFT + 1, int(pair[1]))
		mg_zip(a, a - Vector3i(0, 1, 0), b, b - Vector3i(0, 1, 0), NEUTRAL)


func _spool(cx: int, cz: int) -> void:
	## A giant thread spool standing on end: flanges top and bottom, thread
	## wound round the middle, a ladder up it. The top is a Launch Pad: a
	## chalk arrow points the glide toward the mason jar.
	var fx := cx + 0.5
	var fz := cz + 0.5
	cyl(fx, fz, 4.0, F, F, paint(BROWN))
	cyl(fx, fz, 3.0, F + 1, F + 6, paint(pick([RED, NAVY, GREEN, PURPLE])))
	cyl(fx, fz, 4.0, F + 7, F + 7, paint(BROWN))
	ladder(cx - 5, cz, F, F + 7)
	var toward := 1 if cz < 63 else -1
	for k in 3:
		put(cx + k - 1, F + 7, cz, paint(WHITE))                       # the arrow's shaft
	put(cx + 1, F + 7, cz + toward, paint(WHITE))                      # its head, angled to the jar
	put(cx, F + 7, cz + toward, paint(WHITE))
	put(cx - 2, F + 8, cz, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(cx, F + 8, cz)


func _mason_jar() -> void:
	## The big mason jar in the middle (the copy makes the other half): glass
	## sides, a gold screw lid, a ladder up its side, a neutral Crane bolted
	## to the lid.
	tube(63.5, 63.5, 6.0, 5.0, F, LID - 2, paint(GLASS))
	cyl(63.5, 63.5, 6.0, LID - 1, LID, paint(GOLD))
	put(63, F, 63, Blocks.CHEESE)
	poi(62, F, 62)
	box(58, F, 63, 58, F + 2, 64, Blocks.AIR)                            # a crack to squeeze in by
	ladder(57, 60, F, LID)
	mg_machine(Vector3i(61, LID + 1, 62), Blocks.CRANE, -PI / 2.0, NEUTRAL)
	poi(62, LID + 1, 63)


func _button_jar(x0: int, z0: int) -> void:
	## A jar of buttons knocked over on its side, the buttons spilled out in
	## front of its mouth; a dirt patch inside it drops to the caves.
	hcyl("x", x0, x0 + 9, F + 3.5, z0 + 6.5, 4.0, paint(GLASS), 3.0)
	box(x0, F, z0 + 4, x0, F + 6, z0 + 9, paint(GOLD))                  # the base of the jar
	for i in 10:
		var p := Vector3i(x0 + 10 + rng.randi_range(0, 6), F, z0 + rng.randi_range(2, 11))
		if at(p.x, p.y, p.z) == Blocks.AIR:
			put(p.x, p.y, p.z, paint(pick([RED, SKY, YELLOW, PINK, LIME, NAVY])))
	box(x0 + 6, F, z0 + 6, x0 + 7, F, z0 + 7, Blocks.AIR)              # the dirt patch shows through a crack
	poi(x0 + 6, F + 1, z0 + 6)


func _pin_cushion(x: int, z: int) -> void:
	## A tomato pin cushion: a red dome stuck with pins.
	dome(x + 0.5, F, z + 0.5, 3.0, 3.0, paint(RED))
	for c: Vector2i in [Vector2i(-1, 0), Vector2i(1, 1), Vector2i(0, -1)]:
		put(x + c.x, F + 3, z + c.y, paint(LGREY))
	put(x, F + 4, z, Blocks.CHEESE if rng.randf() < 0.4 else Blocks.SCRAP)
	poi(x, F + 4, z)


func cave_links() -> Array:
	var out: Array = []
	for g: Vector2i in HATCHES:
		out.append(Vector3(g.x + 0.5, F - 12, g.y + 0.5))
	return out
