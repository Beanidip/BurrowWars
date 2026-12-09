extends ArenaKit
## The Office Desk. A kraft-paper desktop: each team's base is an inbox tray
## with two wide gaps. Around it: stacked cardboard boxes (hollow dens, a
## ladder up through them to a lookout), a stapler and a tape dispenser, a
## pencil cup bristling with pencils, a monitor riser (an overpass on legs,
## Post-it note ramps up each end), a giant keyboard whose keycaps are
## stepping stones, a hollow coffee mug (a den at the bottom, a ladder up to
## the rim), a file organizer whose slots are dens, binder-clip arches over
## a cable tray, and cable-tray highways: long, flat, rimmed runs made for
## Cheese Express conveyors. The teal cutting mat in the middle is left open
## for the Celestial Moon Cheese. Desk grommets drop by ladder to the
## under-desk caves.
## The props' insides are painted blocks (dyed dirt): rats can tunnel and
## chisel through boxes, keys and mugs.
##   fixed: every prop, the trays and the mat
##   shuffled: which box floors hold dens, paper balls and clips, cheese and
##   scrap on the props, which file slots are dens


const GROMMETS := [Vector2i(36, 30), Vector2i(16, 114)]


func build() -> void:
	ground(F - 1, paint(PEACH), Blocks.DIRT, Blocks.STONE, 14)
	box(0, F - 2, 0, HALF - 1, F - 2, SZ - 1, paint(BROWN))  # the desk's board under the kraft
	for z in SZ:
		for x in HALF:
			if (x + z * 3) % 17 == 0:
				w.set_raw(x, F - 1, z, paint(BROWN))       # flecks in the kraft
	worms(6, 6, F - 10, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 10, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 6, 3, 14, [Blocks.STONE], 2)
	# the cubicle's felt panels round the desk
	box(0, F, 0, 0, F + 16, SZ - 1, paint(GREY))
	box(0, F, 0, HALF - 1, F + 16, 0, paint(GREY))
	box(0, F, SZ - 1, HALF - 1, F + 16, SZ - 1, paint(GREY))
	base_pocket(paint(PEACH), 12, 21)
	_inbox_tray()
	_cutting_mat()
	_cable_trays()
	_boxes()
	_stapler()
	_tape()
	_pencil_cup(52.5, 24.5)
	_monitor_riser()
	_keyboard()
	_mug(28.5, 100.5)
	_file_organizer()
	for g: Vector2i in GROMMETS:
		_grommet(g)
	# paper balls and clips on the desk (shuffled)
	for p: Vector2i in pick_n([Vector2i(30, 60), Vector2i(50, 90), Vector2i(20, 80), Vector2i(36, 120), Vector2i(56, 36)], 3):
		ball(p.x + 0.5, F + 1.2, p.y + 0.5, 1.6, paint(WHITE))
	for p: Vector2i in pick_n([Vector2i(16, 30), Vector2i(26, 88), Vector2i(48, 118), Vector2i(58, 40)], 2):
		box(p.x, F, p.y, p.x + 4, F, p.y, paint(LGREY))
		box(p.x, F, p.y + 2, p.x + 4, F, p.y + 2, paint(LGREY))
		put(p.x, F, p.y + 1, paint(LGREY))
	for p: Vector2i in pick_n([Vector2i(22, 40), Vector2i(48, 60), Vector2i(14, 96), Vector2i(36, 92)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)


func _inbox_tray() -> void:
	## The base's inbox tray: a low wall round it, a 10-wide gap on each side.
	box(22, F, 1, 22, F + 2, 22, paint(SKY))
	box(1, F, 22, 22, F + 2, 22, paint(SKY))
	box(22, F, 5, 22, F + 2, 14, Blocks.AIR)
	box(5, F, 22, 14, F + 2, 22, Blocks.AIR)


func _cutting_mat() -> void:
	## The teal cutting mat round the middle (the copy completes it), with its
	## grid; the open centre is where the Moon Cheese lands.
	for z in range(44, 84):
		for x in range(44, HALF):
			var line := (x - 44) % 5 == 0 or (z - 44) % 5 == 0
			put(x, F - 1, z, paint(MINT if line else TEAL))
	poi(63.5, F, 63.5)


func _tray(x0: int, z0: int, x1: int, z1: int, along_z: bool) -> void:
	## A cable tray: a flat 3-wide floor with a 1-high rim each side (rats step
	## over it; conveyors lie flat inside it) and two cables run down it.
	box(x0, F - 1, z0, x1, F - 1, z1, paint(DGREY))
	if along_z:
		box(x0 - 1, F, z0, x0 - 1, F, z1, paint(LGREY))
		box(x1 + 1, F, z0, x1 + 1, F, z1, paint(LGREY))
		box(x0, F - 1, z0, x0, F - 1, z1, paint(RED))
		box(x1, F - 1, z0, x1, F - 1, z1, paint(BLUE))
	else:
		box(x0, F, z0 - 1, x1, F, z0 - 1, paint(LGREY))
		box(x0, F, z1 + 1, x1, F, z1 + 1, paint(LGREY))
		box(x0, F - 1, z0, x1, F - 1, z0, paint(RED))
		box(x0, F - 1, z1, x1, F - 1, z1, paint(BLUE))


func _cable_trays() -> void:
	_tray(23, 34, 62, 36, false)
	_tray(8, 40, 10, 122, true)
	for bz: int in [60, 104]:
		_binder_clip(bz)


func _binder_clip(z: int) -> void:
	## A binder clip standing over the tray as an arch, its handles up.
	for h in 7:
		var lx := 5 + h / 2
		var rx := 13 - h / 2
		box(lx, F + h, z, lx, F + h, z + 2, paint(BLACK))
		box(rx, F + h, z, rx, F + h, z + 2, paint(BLACK))
	box(8, F + 6, z, 10, F + 6, z + 2, paint(BLACK))
	box(7, F + 7, z + 1, 7, F + 9, z + 1, paint(LGREY))
	box(11, F + 7, z + 1, 11, F + 9, z + 1, paint(LGREY))
	box(7, F + 10, z + 1, 11, F + 10, z + 1, paint(LGREY))


func _boxes() -> void:
	## Two kraft boxes stacked: a door into the lower, a ladder up through the
	## lid into the upper, another to its top (a lookout); dens inside.
	shell(30, F, 4, 44, F + 9, 18, paint(PEACH))
	box(30, F + 1, 10, 30, F + 3, 12, Blocks.AIR)
	shell(32, F + 9, 6, 42, F + 17, 16, paint(ORANGE))
	box(36, F + 9, 4, 36, F + 9, 18, paint(SKY))             # packing tape over the lids
	box(36, F + 17, 6, 36, F + 17, 16, paint(SKY))
	put(33, F + 9, 7, Blocks.AIR)
	ladder(33, 7, F + 1, F + 9)
	put(41, F + 17, 15, Blocks.AIR)
	ladder(41, 15, F + 10, F + 17)
	if rng.randf() < 0.7:
		den(35, F + 1, 8, 42, F + 5, 16, "paper", 1, 0.4)
	den(34, F + 10, 8, 40, F + 13, 14, "paper", 0, 0.3)
	put(37, F + 18, 11, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(37, F + 18, 11)


func _stapler() -> void:
	## A stapler lying on the desk: a base, its arm one step up, the hinge.
	box(24, F, 22, 34, F, 26, paint(CHARCOAL))
	box(25, F + 1, 23, 33, F + 2, 25, paint(CHARCOAL))
	box(25, F + 2, 24, 32, F + 2, 24, paint(LGREY))
	box(34, F + 1, 22, 34, F + 3, 26, paint(DGREY))


func _tape() -> void:
	## A tape dispenser with its roll on top.
	box(40, F, 22, 46, F + 3, 28, paint(CHARCOAL))
	hcyl("x", 41, 45, F + 6.5, 25.5, 2.5, paint(GLASS), 1.3)
	box(46, F + 4, 25, 47, F + 4, 26, paint(LGREY))
	put(43, F + 4, 25, Blocks.SCRAP)


func _pencil_cup(cx: float, cz: float) -> void:
	## A pencil cup: a hollow tube with pencils standing in it, scrap at the
	## bottom, a ladder up the outside to the rim.
	tube(cx, cz, 3.0, 2.0, F, F + 9, paint(NAVY), Blocks.AIR)
	var ix := floori(cx)
	var iz := floori(cz)
	box(ix - 1, F, iz, ix - 1, F + 18, iz, paint(YELLOW))
	put(ix - 1, F + 19, iz, paint(BLACK))
	box(ix + 1, F, iz - 1, ix + 1, F + 15, iz - 1, paint(BLUE))
	box(ix, F, iz + 1, ix, F + 13, iz + 1, paint(RED))
	put(ix + 1, F, iz + 1, Blocks.SCRAP)
	ladder(ix - 4, iz, F, F + 9)
	poi(cx, F + 10, cz)


func _monitor_riser() -> void:
	## A monitor riser: a deck on two legs (an overpass rats walk over and
	## under), the monitor at its back, Post-it note ramps up both ends.
	box(24, F, 44, 26, F + 7, 56, paint(DGREY))
	box(38, F, 44, 40, F + 7, 56, paint(DGREY))
	box(24, F + 8, 44, 40, F + 8, 56, paint(DGREY))
	box(26, F + 9, 55, 38, F + 22, 56, paint(CHARCOAL))      # the monitor
	box(27, F + 10, 54, 37, F + 21, 54, paint(NAVY))         # its screen
	var cols := [YELLOW, PINK, LIME, ORANGE]
	for i in 4:   # Post-it pads, two steps each
		stairs(16 + 2 * i, F + 2 * i, 46, 1, 0, 2, 3, paint(cols[i]), F - 1)
		stairs(48 - 2 * i, F + 2 * i, 50, -1, 0, 2, 3, paint(cols[3 - i]), F - 1)
	put(32, F + 9, 48, Blocks.CHEESE)
	poi(32, F + 9, 48)
	poi(32, F, 50)


func _keyboard() -> void:
	## A giant keyboard: keycaps one or two high on a low tray, a gap between
	## each, so they make stepping stones; a long space bar.
	box(24, F, 64, 44, F, 80, paint(DGREY))
	for kx in range(25, 43, 3):
		for kz in range(65, 77, 3):
			var h := 1 + ((kx + kz) / 3) % 2
			box(kx, F + 1, kz, kx + 1, F + h, kz + 1, paint(WHITE if h == 1 else LGREY))
	box(28, F + 1, 78, 39, F + 1, 79, paint(WHITE))          # the space bar
	put(43, F + 1, 66, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(34, F + 2, 72)


func _mug(cx: float, cz: float) -> void:
	## A hollow coffee mug: a door gnawed at the bottom facing the middle, a
	## den inside, a ladder up the inside to the rim, the handle.
	tube(cx, cz, 5.0, 4.0, F, F + 14, paint(WHITE), Blocks.AIR)
	var ix := floori(cx)
	var iz := floori(cz)
	box(ix + 5, F, iz - 1, ix + 5, F + 2, iz + 1, Blocks.AIR)
	ladder(ix - 4, iz, F, F + 14)
	box(ix - 1, F + 4, iz - 7, ix + 1, F + 4, iz - 6, paint(WHITE))   # the handle
	box(ix - 1, F + 10, iz - 7, ix + 1, F + 10, iz - 6, paint(WHITE))
	box(ix - 1, F + 4, iz - 7, ix + 1, F + 10, iz - 7, paint(WHITE))
	box(ix - 2, F + 13, iz - 2, ix - 2, F + 13, iz + 2, paint(BROWN))  # a coffee ring on the inside
	den(ix - 2, F, iz - 2, ix + 2, F + 3, iz + 2, "kitchen", 1, 0.3)
	put(ix + 3, F + 15, iz, Blocks.CHEESE)
	poi(cx, F, cz)
	poi(cx, F + 15, cz)


func _file_organizer() -> void:
	## A file organizer: dividers make four slots open at the front (two of
	## them dens), a shelf over the back half, a ladder up to it.
	box(40, F, 96, 56, F, 110, paint(BROWN))
	for x: int in [40, 44, 48, 52, 56]:
		box(x, F + 1, 96, x, F + 10, 110, paint(BROWN))
	box(40, F + 1, 110, 56, F + 10, 110, paint(BROWN))
	box(40, F + 11, 104, 56, F + 11, 110, paint(BROWN))
	for k in 4:   # folders leaning in the slots
		var x := 41 + 4 * k
		box(x, F + 1, 106, x + 2, F + 7, 106, paint([SKY, PINK, LIME, YELLOW][k]))
	for k: int in pick_n(range(4), 2):
		var x := 41 + 4 * k
		den(x, F + 1, 97, x + 2, F + 4, 104, "paper", 0, 0.0)
	ladder(46, 103, F + 1, F + 11)
	put(50, F + 12, 107, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP)
	poi(50, F + 12, 107)


func _grommet(g: Vector2i) -> void:
	## A desk grommet: a ringed hole straight down, a ladder down its side to
	## a crystal pocket the caves join on to (cave_links).
	cyl(g.x + 0.5, g.y + 0.5, 2.6, F - 1, F - 1, paint(CHARCOAL))
	cyl(g.x + 0.5, g.y + 0.5, 1.6, F - 12, F - 1, Blocks.AIR)
	ladder(g.x - 1, g.y, F - 12, F - 1)
	poi(g.x + 0.5, F - 12, g.y + 0.5)


func cave_links() -> Array:
	var out: Array = []
	for g: Vector2i in GROMMETS:
		out.append(Vector3(g.x + 0.5, F - 12, g.y + 0.5))
	return out
