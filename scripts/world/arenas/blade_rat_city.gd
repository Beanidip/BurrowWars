extends ArenaKit
## Blade-Rat City. A rain-wet rat megacity at night: dark brutalist tenements
## four and five storeys tall packed close along neon-lit avenues and tight
## alleys (every roof standable, the tallest at y 57), skywalk bridges on
## three tiers between them, and in the middle the Moon Cheese Drop Well: an
## open-sky canyon courtyard walled in by neon facades, with four street-level
## alley exits (west and east, north and south). Under the main avenue runs a
## level 3 x 3 cyber-sewer a conveyor can run along, storm grates (ramps and a
## ladder) down to it from the street, side passages on into the caves.
## Carved cyber props dress the streets: vertical neon signs over the
## avenues, spinner cars parked on the corners, noodle kiosks and AC units on
## the facades. Each team's base sits behind a checkpoint wall with two wide
## gates (one on to the avenue, one on to the cross street).
##   fixed: the street grid, the well, the tenements, bridges, the sewer
##   shuffled: which floors hold dens, lit windows, cheese on the roofs and in
##   the kiosk alcoves, a street bin of scrap
## The night look (indigo sky, teal haze, moonlight) is GameSession's, from
## Arenas.night(); the neon light comes from glow crystals (CrystalGlow's
## budgeted light pool) and painted neon, no lights of its own.


const STOREY := 5
const AVE_A := [23, 28]           # the main avenue's x range (runs the length of the map)
const AVE_B := [44, 48]           # the second avenue
const CROSS := [[23, 28], [99, 104]]   # cross streets' z ranges (x 1 to the middle)
const SPINE := 62                 # the centre alley: x 62..63 (the copy makes it 4 wide)
const WEST_EXIT := [62, 65]       # the well's west exit alley's z range (x 29 to the well)
const WELL := [57, 57, 70]        # the well: its x0, z0 and z1 (x 57..63 here, 57..70 with the copy)
const ALLEYS := [[29, 43, 44, 47], [29, 43, 81, 84], [1, 21, 51, 53], [1, 21, 77, 80]]   # [x0, x1, z0, z1]
# the tenements: [x0, z0, x1, z1, storeys, door sides]
const TOWERS := [
	[1, 29, 21, 50, 5, ["x1", "z1"]],
	[1, 54, 21, 76, 4, ["x1", "z0"]],
	[1, 81, 21, 98, 5, ["x1", "z1"]],
	[1, 105, 21, 126, 3, ["x1", "z0"]],
	[29, 1, 43, 22, 3, ["x0", "x1"]],
	[29, 29, 43, 43, 4, ["x0", "z0"]],
	[29, 48, 43, 61, 5, ["x1", "z1"]],
	[29, 66, 43, 80, 4, ["x0", "z0"]],
	[29, 85, 43, 98, 5, ["x0", "x1"]],
	[29, 105, 43, 126, 4, ["x1", "z0"]],
	[49, 1, 61, 22, 4, ["x0", "x1"]],
	[49, 29, 61, 56, 5, ["x0", "x1", "z0"]],
	[49, 57, 56, 61, 2, ["z1", "x1"]],
	[49, 66, 56, 70, 2, ["z0", "x1"]],
	[49, 71, 61, 98, 5, ["x0", "x1", "z1"]],
	[49, 105, 61, 126, 3, ["x0", "z0"]],
]
const NEON := [24, 32, 8, 35, 5]   # palette: magenta, cyan glass, purple, pink glass, teal
# the skywalks: [x0, x1, z, deck y] across the avenues (3 wide in z from z), [x, z0, z1, deck y] along z
const SKYWALKS_X := [[22, 28, 35, F + 10], [44, 48, 52, F + 10], [22, 28, 89, F + 15], [44, 48, 88, F + 15],
	[22, 28, 40, F + 20], [44, 48, 72, F + 20]]
const SKYWALKS_Z := [[35, 44, 47, F + 15]]
const LINKS := [56, 96]           # where the sewer's side passages lead off (z)

var _dens: Array = []             # the landings to furnish as dens: [x0, y, z0, x1, y top, z1]


func build() -> void:
	ground(F - 1, paint(CHARCOAL), Blocks.DIRT, Blocks.STONE, 14)
	worms(6, 6, F - 11, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 11, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	# the city wall round the map
	box(0, F, 0, 0, F + 9, SZ - 1, paint(DGREY))
	box(0, F, 0, HALF - 1, F + 9, 0, paint(DGREY))
	box(0, F, SZ - 1, HALF - 1, F + 9, SZ - 1, paint(DGREY))
	base_pocket(paint(DGREY), 12, 22)
	_streets()
	_checkpoint()
	for t: Array in TOWERS:
		_tenement(t[0], t[1], t[2], t[3], t[4], t[5])
	_well()
	_skywalks()
	_sewer()
	_dress_streets()
	for d: Array in _dens:   # (furnished after the street props, which get the prop budget first)
		den(d[0], d[1], d[2], d[3], d[4], d[5], "junk", 0, 0.3)
	bin_somewhere([Vector2i(24, 50), Vector2i(46, 30), Vector2i(26, 96), Vector2i(46, 120), Vector2i(10, 102)],
			3, paint(TEAL), {Blocks.SCRAP: 5, paint(DGREY): 2}, 1)


# ---------------------------------------------------------------- streets

func _street(x0: int, z0: int, x1: int, z1: int) -> void:
	## Wet asphalt: charcoal with puddles of navy and teal (the neon's
	## reflection), a dashed lane line down the middle.
	box(x0, F - 1, z0, x1, F - 1, z1, paint(CHARCOAL))
	box(x0, F, z0, x1, F + 30, z1, Blocks.AIR)
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var k := (x * 13 + z * 7) % 11
			if k == 0:
				put(x, F - 1, z, paint(NAVY))
			elif k == 5 and (x + z) % 3 == 0:
				put(x, F - 1, z, paint(TEAL))
	var along_z := z1 - z0 > x1 - x0
	if along_z:
		var mx := (x0 + x1) / 2
		for z in range(z0, z1 + 1):
			if z % 4 < 2:
				put(mx, F - 1, z, paint(YELLOW))
	else:
		var mz := (z0 + z1) / 2
		for x in range(x0, x1 + 1):
			if x % 4 < 2:
				put(x, F - 1, mz, paint(YELLOW))


func _streets() -> void:
	_street(AVE_A[0], 1, AVE_A[1], SZ - 2)
	_street(AVE_B[0], 1, AVE_B[1], SZ - 2)
	for c: Array in CROSS:
		_street(1, c[0], HALF - 1, c[1])
	_street(SPINE, 1, HALF - 1, SZ - 2)
	_street(29, WEST_EXIT[0], WELL[0] - 1, WEST_EXIT[1])
	for a: Array in ALLEYS:
		_street(a[0], a[2], a[1], a[3])
	# the kerbs: a sidewalk strip down each side of the avenues
	box(22, F - 1, 29, 22, F - 1, 98, paint(DGREY))
	box(22, F - 1, 105, 22, F - 1, 126, paint(DGREY))


func _checkpoint() -> void:
	## The base's checkpoint: a low wall round the pocket with two wide gates
	## (on to the avenue and on to the cross street), neon on the gateposts.
	var wall := paint(DGREY)
	box(22, F, 1, 22, F + 3, 22, wall)
	box(1, F, 22, 22, F + 3, 22, wall)
	box(22, F, 6, 22, F + 3, 13, Blocks.AIR)
	box(6, F, 22, 13, F + 3, 22, Blocks.AIR)
	box(22, F + 4, 5, 22, F + 4, 14, paint(MAGENTA))   # (lintel bars)
	box(5, F + 4, 22, 14, F + 4, 22, paint(CYAN_GLASS))
	for p: Vector3i in [Vector3i(22, F + 3, 5), Vector3i(22, F + 3, 14), Vector3i(5, F + 3, 22), Vector3i(14, F + 3, 22)]:
		put(p.x, p.y, p.z, Blocks.GLOW)


# ---------------------------------------------------------------- the tenements

func _tenement(x0: int, z0: int, x1: int, z1: int, storeys: int, doors: Array) -> void:
	## A hollow brutalist tenement: dark concrete walls (stone, so they can
	## be dug through), a floor every STOREY blocks with a ladder up through
	## each (alternate corners, the top rung flush), a hatch to the roof,
	## windows lit at random, chiselled doorways (3 wide, 3 tall) on the
	## street sides, vertical neon strips and a glow crystal up the street
	## corners, a den on one or two of the landings.
	var roof := F + storeys * STOREY
	shell(x0, F - 1, z0, x1, roof, z1, Blocks.STONE)
	box(x0, F, z0, x1, roof, z0, paint(DGREY))       # (the facades read as dark concrete; the stone core shows when dug)
	box(x0, F, z1, x1, roof, z1, paint(DGREY))
	box(x0, F, z0, x0, roof, z1, paint(DGREY))
	box(x1, F, z0, x1, roof, z1, paint(DGREY))
	box(x0 + 1, F - 1, z0 + 1, x1 - 1, F - 1, z1 - 1, paint(GREY))
	for i in range(1, storeys):
		box(x0 + 1, F + i * STOREY, z0 + 1, x1 - 1, F + i * STOREY, z1 - 1, paint(GREY))
	for i in range(1, storeys + 1):
		var c := Vector2i(x0 + 1, z0 + 1) if i % 2 == 1 else Vector2i(x1 - 1, z1 - 1)
		var slab := F + i * STOREY
		put(c.x, slab, c.y, Blocks.AIR)
		ladder(c.x, c.y, F if i == 1 else F + (i - 1) * STOREY + 1, slab)
	# windows: smoked glass, some lit warm or neon
	for i in storeys:
		var y := F + i * STOREY + 2
		for z in range(z0 + 3, z1 - 2, 3):
			put(x0, y, z, _window())
			put(x1, y, z, _window())
		for x in range(x0 + 3, x1 - 2, 3):
			put(x, y, z0, _window())
			put(x, y, z1, _window())
	# doorways on the street sides
	var mx := (x0 + x1) / 2
	var mz := (z0 + z1) / 2
	for d: String in doors:
		match d:
			"x0": box(x0, F, mz - 1, x0, F + 2, mz + 1, Blocks.AIR)
			"x1": box(x1, F, mz - 1, x1, F + 2, mz + 1, Blocks.AIR)
			"z0": box(mx - 1, F, z0, mx + 1, F + 2, z0, Blocks.AIR)
			"z1": box(mx - 1, F, z1, mx + 1, F + 2, z1, Blocks.AIR)
	# neon strips up two street corners, a glow crystal every other storey
	var neon: int = NEON[(x0 * 3 + z0) % NEON.size()]
	for corner: Vector2i in [Vector2i(x1, z0), Vector2i(x1, z1)]:
		for y in range(F + 3, roof):
			put(corner.x, y, corner.y, paint(neon))
		for i in range(1, storeys, 2):
			put(corner.x, F + i * STOREY + 3, corner.y, Blocks.GLOW)
	# the parapet round the roof, a gap on each side
	var top := roof + 1
	for x in range(x0, x1 + 1):
		if absi(x - mx) > 1:
			put(x, top, z0, paint(DGREY))
			put(x, top, z1, paint(DGREY))
	for z in range(z0, z1 + 1):
		if absi(z - mz) > 1:
			put(x0, top, z, paint(DGREY))
			put(x1, top, z, paint(DGREY))
	# dens on some landings (shuffled), a cheese on the roof now and then
	for i: int in pick_n(range(storeys), mini(2, storeys)):
		var y := F + i * STOREY + 1 if i > 0 else F
		if x1 - x0 >= 8 and z1 - z0 >= 8:
			_dens.append([x0 + 3, y, z0 + 3, x1 - 3, y + 2, z1 - 3])
	if rng.randf() < 0.5:
		put(mx + 2, roof + 1, mz, Blocks.CHEESE)
	poi(mx, roof + 1, mz)
	poi(mx, F, mz)


func _window() -> int:
	var r := rng.randf()
	if r < 0.22:
		return paint(YELLOW_GLASS)
	if r < 0.34:
		return paint(CYAN_GLASS)
	if r < 0.42:
		return paint(PINK_GLASS)
	return paint(SMOKE_GLASS)


# ---------------------------------------------------------------- the well

func _well() -> void:
	## The Moon Cheese Drop Well: an open-sky courtyard in the middle, walled
	## in by the tenements' neon facades. The floor is a ring of neon tiles
	## round a white pad; nothing ever roofs it over.
	var c := 63.5
	for z in range(WELL[1], WELL[2] + 1):
		for x in range(WELL[0], HALF):
			var d := Vector2(x + 0.5 - c, z + 0.5 - c).length()
			var ring := int(d) % 3
			put(x, F - 1, z, paint(NAVY if ring == 0 else (MAGENTA if ring == 1 else CHARCOAL)))
			box(x, F, z, x, SY - 2, z, Blocks.AIR)
	cyl(c, c, 2.0, F - 1, F - 1, paint(WHITE))
	# neon up the facades that face it: the tenement to the south (z 56) and the wings (x 56)
	for x in range(WELL[0], SPINE):
		for y in range(F + 3, F + 5 * STOREY, 2):
			if at(x, y, WELL[1] - 1) == paint(DGREY):
				put(x, y, WELL[1] - 1, paint(MAGENTA if (x + y) % 4 == 0 else CYAN_GLASS))
	for z in range(WELL[1], WELL[2] + 1):
		if at(WELL[0] - 1, F + 4, z) == paint(DGREY):
			put(WELL[0] - 1, F + 4, z, paint(CYAN_GLASS))
	for p: Vector3i in [Vector3i(WELL[0], F + 12, WELL[1] - 1), Vector3i(SPINE - 1, F + 18, WELL[1] - 1), Vector3i(WELL[0] - 1, F + 6, WELL[1] + 1)]:
		put(p.x, p.y, p.z, Blocks.GLOW)
	poi(c, F, c)


# ---------------------------------------------------------------- skywalks

func _skywalks() -> void:
	## Bridges between the tenements on three tiers (y F + 10, F + 15 and
	## F + 20 or a roof): a charcoal deck 3 wide with neon rails, doorways
	## through both walls, three blocks of headroom.
	for s: Array in SKYWALKS_X:
		var y: int = s[3]
		var z: int = s[2]
		box(s[0], y, z - 1, s[1], y, z + 3, paint(CHARCOAL))
		box(s[0] - 1, y + 1, z, s[1] + 1, y + 3, z + 2, Blocks.AIR)   # (through both walls)
		box(s[0], y + 1, z - 1, s[1], y + 1, z - 1, paint(CYAN_GLASS))
		box(s[0], y + 1, z + 3, s[1], y + 1, z + 3, paint(MAGENTA))
		put((s[0] + s[1]) / 2, y - 1, z + 1, Blocks.GLOW)   # (a light under the middle)
	for s: Array in SKYWALKS_Z:
		var y: int = s[3]
		var x: int = s[0]
		box(x - 1, y, s[1], x + 3, y, s[2], paint(CHARCOAL))
		box(x, y + 1, s[1] - 1, x + 2, y + 3, s[2] + 1, Blocks.AIR)
		box(x - 1, y + 1, s[1], x - 1, y + 1, s[2], paint(MAGENTA))
		box(x + 3, y + 1, s[1], x + 3, y + 1, s[2], paint(CYAN_GLASS))


# ---------------------------------------------------------------- the cyber-sewer

func _sewer() -> void:
	## Under the main avenue: a dead-level 3 x 3 sewer (stone walls, a strip
	## of glow crystals) a conveyor can run along, storm-grate ramps down from
	## the street at each end and a ladder grate halfway; side passages west
	## to where the caves join on (cave_links).
	var x := (int(AVE_A[0]) + int(AVE_A[1])) / 2     # (the middle of the three: x - 1 .. x + 1)
	box(x - 2, F - 9, 36, x + 2, F - 5, 118, paint(DGREY))   # (not cave ground: the caves never hole it)
	box(x - 1, F - 8, 37, x + 1, F - 6, 117, Blocks.AIR)
	for z in range(39, 117, 8):
		put(x - 2, F - 7, z, Blocks.GLOW)
		put(x + 2, F - 7, z + 4, paint(CYAN_GLASS))
	walk_tunnel(Vector3(x + 0.5, F, 31), Vector3(x + 0.5, F - 8, 47), 3, 1)
	walk_tunnel(Vector3(x + 0.5, F, 124), Vector3(x + 0.5, F - 8, 108), 3, 1)
	for z: int in [31, 124]:                          # the storm grates round the ramps' mouths
		box(x - 2, F - 1, z, x - 2, F - 1, z, paint(BLACK))
		box(x + 2, F - 1, z, x + 2, F - 1, z, paint(BLACK))
	var g := Vector2i(x - 1, 78)
	box(g.x, F - 5, g.y, g.x, F - 1, g.y, Blocks.AIR)
	ladder(g.x, g.y, F - 8, F - 1)
	box(x, F - 1, 77, x + 1, F - 1, 79, paint(BLACK))
	for z: int in LINKS:
		walk_tunnel(Vector3(x - 0.5, F - 8, z + 0.5), Vector3(x - 6.5, F - 11, z + 0.5), 3, 1)
	poi(x, F - 8, 64)


func cave_links() -> Array:
	var x := (int(AVE_A[0]) + int(AVE_A[1])) / 2
	return LINKS.map(func(z: int) -> Vector3: return Vector3(x - 6.5, F - 11, z + 0.5))


# ---------------------------------------------------------------- the cyber props

func _hang(prop_id: String, origin: Vector3i, rot: int) -> bool:
	## A prop on a wall (no floor under it): its box must be air, and the
	## half must have room (keeping the settlement's reserve).
	if props.size() >= PROPS_PER_HALF - PROP_RESERVE:
		return false
	var size := MicroProps.size_of(prop_id, rot)
	for y in size.y:
		for z in size.z:
			for x in size.x:
				if at(origin.x + x, origin.y + y, origin.z + z) != Blocks.AIR:
					return false
	return stamp_microvoxel_prop(prop_id, origin, rot)


func _dress_streets() -> void:
	## Nine carved cyber props a half (the settlement may add three more):
	## neon signs over the avenues, AC units on the facades, spinner cars
	## parked on corners, a noodle kiosk on the cross street and one in the
	## well. Turns: 0 backs on to -z, 1 on to +x, 2 on to +z, 3 on to -x.
	_hang("vertical_neon_sign", Vector3i(22, F + 4, 45), 3)     # on the west tenements, over the avenue
	_hang("vertical_neon_sign", Vector3i(44, F + 4, 57), 3)     # on the tenement by the well, over the second avenue
	_hang("vertical_neon_sign", Vector3i(48, F + 5, 92), 1)
	_hang("ac_pipe_cluster", Vector3i(22, F, 70), 3)
	_hang("ac_pipe_cluster", Vector3i(28, F, 76), 1)
	dress("cyber_spinner_car", Vector3i(27, F, 52), 0)
	dress("cyber_spinner_car", Vector3i(8, F, 100), 1)
	dress("noodle_kiosk_vending", Vector3i(40, F, 27), 2)
	if dress("noodle_kiosk_vending", Vector3i(WELL[0] + 1, F, WELL[1]), 0) and rng.randf() < 0.5:
		put(WELL[0] + 2, F, WELL[1] + 3, Blocks.CHEESE)
	for p: Vector2i in pick_n([Vector2i(25, 60), Vector2i(46, 40), Vector2i(52, 64), Vector2i(36, 101)], 2):
		if at(p.x, F, p.y) == Blocks.AIR:
			put(p.x, F, p.y, Blocks.CHEESE)
			poi(p.x, F, p.y)
