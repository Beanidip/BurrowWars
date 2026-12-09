extends ArenaKit
## Volcanic Ocean. Open sea over a sand floor; each base on a sand island.
## Coral reefs rise to just above the water as causeways - the way home with
## cheese - some arched into coral tunnels. In the middle of the sea stands
## the volcano: caves wind through it, lava pockets glow in their alcoves and
## a lava lake fills the crater. A wreck lies on an islet; a tunnel under the
## seabed runs from each island toward the volcano.
##   fixed: islands, the main reef causeways, the volcano and its tunnels,
##   the crater, the wreck islet, the undersea tunnel
##   shuffled: which reef stretches are tunnels, the lava pockets in the
##   volcano, the wreck's cargo (scrap), cheese in the reef, coral heads


const SEA := F - 2                 # top water layer (the causeways stand one block above it)
const REEF := [CORAL, PINK, ORANGE, PURPLE, MAGENTA]


func cave_top() -> int:
	return F - 15                  # (under the seabed: the sea stays in its bed)


func cave_links() -> Array:
	# four dry pockets under the seabed, crystal-lit: two off the undersea
	# tunnel, two further out under the reefs (each tunnelled to a cavern)
	return [Vector3(30, F - 20, 22), Vector3(40, F - 20, 40), Vector3(50, F - 20, 62), Vector3(30, F - 20, 84)]


func build() -> void:
	ground(F - 12, paint(PEACH), Blocks.DIRT, Blocks.STONE, 10)
	box(0, F - 11, 0, HALF - 1, SEA, SZ - 1, Blocks.WATER)
	scatter(Blocks.CHEESE, 6, 4, F - 14, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 10, [Blocks.STONE], 2)
	# the base island
	ball(12.5, F - 6, 12.5, 18.0, paint(PEACH), 0.45, [Blocks.WATER])
	box(1, F - 11, 1, 24, F - 1, 24, paint(PEACH))
	base_pocket(paint(PEACH), 10, 22)
	_volcano()
	_hermit()
	# reef causeways (fixed routes), some stretches arched into coral tunnels (shuffled)
	var routes := [
		[Vector2(22, 12), Vector2(34, 22), Vector2(42, 40), Vector2(46, 50)],
		[Vector2(12, 22), Vector2(16, 46), Vector2(24, 70), Vector2(40, 82), Vector2(47, 76)],
		[Vector2(24, 70), Vector2(20, 96)],
		[Vector2(40, 82), Vector2(56, 100), Vector2(HALF + 2, 104)],
	]
	var tunnels := pick_n(range(8), 3)
	var seg := 0
	for r: Array in routes:
		for i in r.size() - 1:
			_reef(r[i], r[i + 1], tunnels.has(seg))
			seg += 1
	# the wreck islet
	ball(20.5, F - 6, 102.5, 12.0, paint(PEACH), 0.5, [Blocks.WATER])
	box(12, F - 11, 94, 28, F - 1, 110, paint(PEACH))
	_wreck(20, 102)
	# the undersea tunnel: a shaft on the island down to a tunnel under the seabed
	box(20, F - 20, 4, 21, F - 1, 5, Blocks.AIR)
	ladder(20, 4, F - 20, F - 1)
	walk_tunnel(Vector3(20, F - 20, 5), Vector3(40, F - 20, 40), 3, 1)
	side_den(Vector3i(32, F - 20, 18), Vector3i(36, F - 18, 23), Vector3(29.5, F - 20, 20.5), "junk")   # a smugglers' den off it
	walk_tunnel(Vector3(40, F - 20, 40), Vector3(48, F - 8, 50), 3, 1)   # (climbing gently, under the volcano's foot)
	walk_tunnel(Vector3(48, F - 8, 50), Vector3(53, F, 57), 3, 1)
	# coral heads and loose cheese on the reefs (shuffled)
	for p: Vector2i in pick_n([Vector2i(30, 34), Vector2i(8, 60), Vector2i(34, 64), Vector2i(50, 30), Vector2i(10, 116), Vector2i(40, 120), Vector2i(56, 118)], 4):
		cyl(p.x + 0.5, p.y + 0.5, 2.5, F - 11, F + rng.randi_range(-4, 2), paint(pick(REEF)))
	for p: Vector2 in pick_n([Vector2(34, 22), Vector2(16, 46), Vector2(24, 70), Vector2(56, 100)], 2):
		put(int(p.x), F, int(p.y) + 2, Blocks.CHEESE)


func _reef(a: Vector2, b: Vector2, arched: bool) -> void:
	## A coral causeway from a to b: 4 wide, up from the seabed to one block
	## above the sea; an arched stretch is a coral tunnel you walk through.
	var steps := ceili(a.distance_to(b))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1))
		for dz in range(-2, 2):
			for dx in range(-2, 2):
				var x := floori(p.x) + dx
				var z := floori(p.y) + dz
				for y in range(F - 11, F):
					if at(x, y, z) == Blocks.WATER or at(x, y, z) == Blocks.AIR:
						put(x, y, z, paint(REEF[(x * 7 + z * 13 + y) % REEF.size()]))
				if arched:
					box(x, F, z, x, F + 4, z, paint(REEF[(x + z) % REEF.size()]))
	if arched:
		walk_tunnel(Vector3(a.x, F, a.y), Vector3(b.x, F, b.y), 3, 1)


func _volcano() -> void:
	## A cone in the middle of the sea (the copy completes it): caves inside,
	## lava pockets in alcoves (they move every match), a lava lake in the crater.
	var c := 63.5
	for y in range(F - 11, F + 27):
		var r := 30.0 - (y - (F - 11)) * 0.62
		cyl(c, c, r, y, y, Blocks.STONE)
		tube(c, c, r, r - 1.2, y, y, Blocks.OBSIDIAN, -1)
	# the crater and its lava lake
	for y in range(F + 18, F + 27):
		cyl(c, c, 4.0 + (y - (F + 18)) * 0.6, y, y, Blocks.AIR)
	cyl(c, c, 4.5, F + 17, F + 18, Blocks.LAVA)
	# lava-red streaks down the outside (just paint: no burns), two blocks wide
	for deg: float in [150.0, 197.0, 243.0]:
		for y in range(F - 1, F + 27):
			var a := deg_to_rad(deg + sin(y * 0.5 + deg) * 3.0)
			for k in [-0.7, 0.7]:
				var dir := Vector2(cos(a), sin(a)).rotated(k / 12.0)
				for step in range(34, 0, -1):   # (in from outside: the first solid block is the surface)
					var px := floori(c + dir.x * step * 0.9)
					var pz := floori(c + dir.y * step * 0.9)
					var here := at(px, y, pz)
					if here == Blocks.OBSIDIAN:
						put(px, y, pz, paint([RED, ORANGE, ORANGE, YELLOW][(y + int(deg)) % 4]))
						break
					if Blocks.SOLID[here] == 1 and here != Blocks.OBSIDIAN:
						break
	# the caves: tunnels in from the reefs, a ring gallery, a climb to an upper gallery
	walk_tunnel(Vector3(40, F, 42), Vector3(54, F, 56), 3, 1)        # (from out on the reef)
	walk_tunnel(Vector3(40, F, 81), Vector3(54, F, 70), 3, 1)
	var pts := 24
	for i in pts:
		var a0 := i * TAU / pts
		var a1 := (i + 1) * TAU / pts
		walk_tunnel(Vector3(c + cos(a0) * 12.0, F, c + sin(a0) * 12.0), Vector3(c + cos(a1) * 12.0, F, c + sin(a1) * 12.0), 3, 1)
		walk_tunnel(Vector3(c + cos(a0) * 8.0, F + 8, c + sin(a0) * 8.0), Vector3(c + cos(a1) * 8.0, F + 8, c + sin(a1) * 8.0), 3, 1)
	box(51, F, 63, 51, F + 8, 63, Blocks.AIR)
	ladder(51, 63, F, F + 8)
	walk_tunnel(Vector3(52, F + 8, 63), Vector3(56, F + 8, 63), 3, 1)   # (the ladder's top to the upper gallery)
	for deg: int in pick_n([110, 135, 160, 200, 225, 250], 3):
		# an alcove off the ring gallery with a pool of lava in its floor
		var ax := int(c + cos(deg_to_rad(deg)) * 14.5)
		var az := int(c + sin(deg_to_rad(deg)) * 14.5)
		box(ax - 1, F, az - 1, ax + 1, F + 2, az + 1, Blocks.AIR)
		box(ax - 1, F - 1, az - 1, ax + 1, F - 1, az + 1, Blocks.LAVA)
	for deg: int in pick_n([120, 150, 210, 240], 2):
		put(int(c + cos(deg_to_rad(deg)) * 8.0), F + 8, int(c + sin(deg_to_rad(deg)) * 8.0), Blocks.CHEESE)
	put(int(c - 12), F + 3, int(c), Blocks.GLOW)
	poi(c - 12, F, c)


func _hermit() -> void:
	## A hermit rat's den in the volcano's wall, off the lower ring gallery.
	for a: Vector3i in [Vector3i(44, F, 60), Vector3i(46, F, 52), Vector3i(46, F, 70)]:
		if side_den(a, a + Vector3i(4, 2, 4), Vector3(51.5, F, a.z + 2.5), "junk"):
			return


func _wreck(x: int, z: int) -> void:
	## An old wooden hull on its side, cargo spilling out of it.
	hcyl("z", z - 9, z + 9, F + 2.0, x + 0.5, 5.0, Blocks.WOOD, 4.0)
	box(x - 5, F - 1, z - 9, x + 5, F + 1, z + 9, Blocks.WOOD)
	box(x - 4, F, z - 8, x + 4, F + 1, z + 8, Blocks.AIR)
	box(x - 1, F, z - 9, x + 1, F + 2, z - 9, Blocks.AIR)              # the way in
	box(x, F + 6, z - 2, x, F + 18, z - 2, Blocks.WOOD)                 # the broken mast
	# its cargo: two crates of salvage (the order they lie in is shuffled)
	var crates := [Vector2i(x - 4, z - 5), Vector2i(x, z + 1)]
	if rng.randf() < 0.5:
		crates = [Vector2i(x, z - 5), Vector2i(x - 4, z + 1)]
	for c: Vector2i in crates:
		bin(c.x, c.y, 5, F, Blocks.WOOD, {Blocks.SCRAP: 5, Blocks.WOOD: 1, Blocks.OBSIDIAN: 1, Blocks.STONE: 1}, 1, false)
	put(x - 4, F + 3, z, Blocks.GLOW)
	put(x, F, z + 6, Blocks.CHEESE)
	poi(x, F, z)
	# the bow's lived in: a sailcloth nest, the rats' pirate hoard
	box(x - 3, F, z + 8, x + 3, F, z + 8, paint(WHITE))                 # a sailcloth bed across the bow
	put(x - 2, F + 1, z + 8, paint(PEACH))
	curio(x + 3, F, z + 7, "hoard")
	chew(x - 5, F, z - 9, x + 5, F + 5, z + 9, 8, PEACH)
	record_den(x - 3, F, z + 5, x + 3, z + 7)
