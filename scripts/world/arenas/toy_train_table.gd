extends ArenaKit
## The Toy Train Table (a playroom). The arena is a giant wooden train table
## with painted paper hills, wooden blocks, a tunnel through a hill and a
## little station in the middle. A continuous oval Train Track ringing the
## whole table is one neutral belt loop: ride it for a fast heist, or drop a
## cheese on it and let it carry (a lever on each side turns the whole track
## round). At its corners, angle-spring "switches" bounce riders off toward
## the team's castle. Each team's vault is a hollow cardboard castle tower by
## its base. Under the table, a storage crawlspace cuts diagonally across the
## oval, from a dirt patch by each castle to the middle.
##   fixed: the track, its switches and levers, the castles, the hills, the
##   station, the crawlspace
##   shuffled: wooden blocks, toy cars, which castle room is lived in, cheese
##   on the hills and blocks


const LANE := 26            # the track's long sides run along z 26 (and z 101), its end along x 26
const CRAWL := F - 4


func build() -> void:
	ground(F - 1, paint(BROWN), Blocks.DIRT, Blocks.STONE, 14)
	for z in SZ:
		for x in HALF:
			if z % 5 == 0:
				w.set_raw(x, F - 1, z, paint(MAROON))   # the planks' seams
	worms(6, 6, F - 12, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 12, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 7, 3, 14, [Blocks.STONE], 2)
	box(0, F, 0, 0, F + 3, SZ - 1, paint(BROWN))              # the table's lip
	box(0, F, 0, HALF - 1, F + 3, 0, paint(BROWN))
	box(0, F, SZ - 1, HALF - 1, F + 3, SZ - 1, paint(BROWN))
	base_pocket(paint(BROWN), 12, 22)
	_castle(12, 30)
	_hill(40, 64, 8.0, 6.0, true)
	_hill(16, 92, 6.0, 4.0, false)
	_hill(46, 112, 5.0, 3.0, false)
	_station()
	_track()
	_crawlspace()
	var blocks := [Vector2i(36, 40), Vector2i(48, 86), Vector2i(14, 70), Vector2i(34, 118), Vector2i(52, 40)]
	for p: Vector2i in pick_n(blocks, 3):
		var h := rng.randi_range(2, 3)
		box(p.x, F, p.y, p.x + 2, F + h - 1, p.y + 2, paint(pick([RED, BLUE, YELLOW, GREEN])))
		put(p.x + 1, F + h, p.y + 1, Blocks.CHEESE if rng.randf() < 0.4 else Blocks.SCRAP)
		poi(p.x + 1, F + h, p.y + 1)
	for p: Vector2i in pick_n([Vector2i(30, 50), Vector2i(20, 110), Vector2i(52, 96)], 2):
		_toy_car(p.x, p.y)


func _castle(x0: int, z0: int) -> void:
	## A hollow cardboard castle tower: the vault. Battlements on top, a door,
	## two floors, a ladder up through them.
	tube(x0 + 4.5, z0 + 4.5, 5.0, 4.0, F - 1, F + 14, paint(LGREY))
	cyl(x0 + 4.5, z0 + 4.5, 4.0, F - 1, F - 1, paint(LGREY))
	cyl(x0 + 4.5, z0 + 4.5, 4.0, F + 6, F + 6, paint(PEACH))            # the upper floor
	cyl(x0 + 4.5, z0 + 4.5, 4.9, F + 14, F + 14, paint(LGREY))          # the roof
	for a in 8:
		var ang := a * TAU / 8.0
		put(floori(x0 + 4.5 + cos(ang) * 4.6), F + 15, floori(z0 + 4.5 + sin(ang) * 4.6), paint(LGREY))   # battlements
	box(x0 + 9, F, z0 + 3, x0 + 9, F + 2, z0 + 5, Blocks.AIR)            # the door, toward the middle
	put(x0 + 2, F + 6, z0 + 4, Blocks.AIR)
	ladder(x0 + 2, z0 + 4, F, F + 6)
	put(x0 + 6, F + 14, z0 + 4, Blocks.AIR)
	ladder(x0 + 6, z0 + 4, F + 7, F + 14)
	box(x0 + 3, F + 16, z0 + 4, x0 + 3, F + 19, z0 + 4, paint(CHARCOAL))   # the flagpole...
	box(x0 + 4, F + 18, z0 + 4, x0 + 6, F + 19, z0 + 4, paint(SKY))        # ...and its flag
	den(x0 + 2, F, z0 + 2, x0 + 7, F + 3, z0 + 7, "junk", 1, 0.3)
	den(x0 + 2, F + 7, z0 + 2, x0 + 7, F + 10, z0 + 7, "paper", 0, 0.3)
	poi(x0 + 4, F + 15, z0 + 4)


func _hill(cx: int, cz: int, r: float, h: float, tunnel_through: bool) -> void:
	## A painted paper hill (a mound in steps, green with a lime top), with a
	## train tunnel through the big one.
	for k in int(h):
		var rr := r * (1.0 - float(k) / h)
		cyl(cx + 0.5, cz + 0.5, rr, F + k, F + k, paint(GREEN if k < h - 1 else LIME))
	if tunnel_through:
		box(cx - int(r) - 1, F, cz - 1, cx + int(r) + 1, F + 2, cz + 1, Blocks.AIR)
		box(cx - int(r) - 1, F + 3, cz - 2, cx - int(r) + 1, F + 3, cz + 2, paint(GREY))   # the portal's stones
	put(cx, F + int(h), cz, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(cx, F + int(h), cz)


func _station() -> void:
	## A little station in the middle: a platform one step up with a canopy
	## at its back (the copy makes the rest); the Moon Cheese lands on it.
	box(54, F, 54, HALF - 1, F, 73, paint(LGREY))
	box(54, F + 1, 54, 55, F + 4, 55, paint(RED))
	box(54, F + 1, 72, 55, F + 4, 73, paint(RED))
	box(54, F + 5, 54, 57, F + 5, 73, paint(RED))
	poi(60, F + 1, 63)


func _track() -> void:
	## The oval track: one neutral belt loop round the table (the copy closes
	## it). Out along z 26 toward the end, along x 26, back along z 101; a
	## lever by each long side works the whole track ("*track"); an angle
	## spring "switch" at each corner bounces riders toward the castle.
	var lane_far := SZ - 1 - LANE
	mg_belt(Vector3i(HALF - 1, F, LANE), Vector3i(-1, 0, 0), HALF - 1 - LANE, NEUTRAL, "*track")
	mg_belt(Vector3i(LANE, F, LANE), Vector3i(0, 0, 1), lane_far - LANE, NEUTRAL, "*track")
	mg_belt(Vector3i(LANE, F, lane_far), Vector3i(1, 0, 0), HALF - LANE, NEUTRAL, "*track")
	for x in range(LANE + 4, HALF, 6):
		put(x, F - 1, LANE - 1, paint(CHARCOAL))                       # sleepers beside the rails
		put(x, F - 1, lane_far + 1, paint(CHARCOAL))
	mg_lever(Vector3i(44, F, LANE + 2), "*track", "belt")
	mg_block(Vector3i(LANE - 2, F, LANE + 2), Blocks.ASPRING_ZN, 0)     # the corner switches, toward the castle
	mg_block(Vector3i(LANE - 2, F, lane_far - 2), Blocks.ASPRING_ZN, 0)
	poi(LANE, F, 63)


func _crawlspace() -> void:
	## The under-table storage crawlspace: a dirt patch by the castle, a
	## short drop, a crawl cutting diagonally across under the oval to the
	## middle, where it meets the other team's (the copy).
	dirt_hatch(24, 44, F, CRAWL)
	walk_tunnel(Vector3(24.5, CRAWL, 44.5), Vector3(63.5, CRAWL, 63.5))
	lantern(40, CRAWL, 52)
	poi(44, CRAWL, 54)


func _toy_car(x: int, z: int) -> void:
	box(x, F, z, x + 4, F + 1, z + 2, paint(pick([RED, SKY, YELLOW])))
	box(x + 1, F + 2, z, x + 2, F + 2, z + 2, paint(CYAN_GLASS))
	for c: Vector2i in [Vector2i(0, -1), Vector2i(3, -1), Vector2i(0, 3), Vector2i(3, 3)]:
		put(x + c.x, F, z + c.y, paint(BLACK))
