extends ArenaKit
## Mushroom Forest. A mossy fairy-tale forest of giant mushrooms. Each giant's
## stem is hollow: a doorway at the foot, rooms one above another (a ladder
## up through them), little windows - and the ladder comes out through a
## hatch onto the cap, broad enough to build a home on. The greatest of them
## stands in the middle of the forest. Fallen hollow logs to crawl through,
## glowing fungi, a fairy ring, glow-lit caves underground.
##   fixed: the giant mushrooms (sizes, rooms, ladders, doors), the fairy ring
##   shuffled: which windows are open and what's in the rooms, fallen logs,
##   glowing fungi, small toadstools, the spring pool, deposits


const GIANTS := [
	# centre x, z, stem height, stem radius, cap radius, door side (x direction)
	[24.5, 44.5, 16, 5.0, 10.0, 1],
	[40.5, 104.5, 22, 6.0, 13.0, 1],
	[10.5, 80.5, 12, 4.0, 7.0, 1],
	[63.5, 63.5, 20, 7.0, 16.0, -1],
]


func build() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.05
	for z in SZ:
		for x in HALF:
			var calm := clampf((Vector2(x - 10, z - 10).length() - 22.0) / 12.0, 0.0, 1.0)
			for g: Array in GIANTS:
				if Vector2(x + 0.5 - g[0], z + 0.5 - g[1]).length() < float(g[3]) + 4.0:
					calm = 0.0                                              # (level round each giant's foot)
			var h := F - 1 + int(round(noise.get_noise_2d(x, z) * 2.0 * calm))
			for y in range(1, h + 1):
				w.set_raw(x, y, z, Blocks.STONE if y < 14 else (Blocks.GRASS if y == h else Blocks.DIRT))
	worms(8, 6, F - 6, 1.6)
	scatter(Blocks.CHEESE, 7, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 13, [Blocks.STONE], 2)
	scatter(Blocks.GLOW, 8, 4, F - 6, [Blocks.DIRT, Blocks.STONE], 1)
	base_pocket(Blocks.GRASS, 10, 22)
	for g: Array in GIANTS:
		_giant(g[0], g[1], g[2], g[3], g[4], g[5])
	_fairy_ring(36, 74)
	# shuffled forest floor
	for p: Array in pick_n([[30, 22, "x"], [8, 60, "z"], [44, 30, "z"], [22, 118, "x"], [52, 84, "x"]], 2):
		hcyl(p[2], (p[0] if p[2] == "x" else p[1]), (p[0] if p[2] == "x" else p[1]) + 11, F + 1.6, (p[1] if p[2] == "x" else p[0]) + 0.5, 2.6, Blocks.WOOD, 1.6)
		poi(p[0], F, p[1])
		# someone lives in the log: moss bedding, a cheese, gnawed bark
		var lx0: int = p[0] if p[2] == "x" else p[0] - 1
		var lz0: int = p[1] - 1 if p[2] == "x" else p[1]
		var lx1: int = p[0] + 11 if p[2] == "x" else p[0] + 1
		var lz1: int = p[1] + 1 if p[2] == "x" else p[1] + 11
		bedding(lx0 + 2, F, lz0, lx1 - 2, lz1, SHREDS["garden"], 0.4)
		var mid := Vector3i((lx0 + lx1) / 2, F, (lz0 + lz1) / 2)
		if at(mid.x, mid.y, mid.z) == Blocks.AIR:
			put(mid.x, mid.y, mid.z, Blocks.CHEESE)
		chew(lx0, F, lz0 - 2, lx1, F + 4, lz1 + 2, 5, PEACH)
		record_den(lx0 + 1, F, lz0, lx1 - 1, lz1)
	for p: Vector2i in pick_n([Vector2i(34, 12), Vector2i(14, 30), Vector2i(48, 48), Vector2i(26, 90), Vector2i(56, 98),
			Vector2i(12, 108), Vector2i(30, 124), Vector2i(58, 36), Vector2i(22, 64), Vector2i(50, 122)], 6):
		var gy := w.surface_y(p.x, p.y)
		toadstool(p.x, gy, p.y, rng.randi_range(3, 6), rng.randf_range(1.8, 3.0))
	for p: Vector2i in pick_n([Vector2i(40, 20), Vector2i(18, 56), Vector2i(32, 88), Vector2i(54, 112), Vector2i(8, 120), Vector2i(46, 70)], 4):
		var gy := w.surface_y(p.x, p.y)
		for k in 3:
			put(p.x + rng.randi_range(-1, 1), gy + k / 2, p.y + rng.randi_range(-1, 1), Blocks.GLOW)
	bin_somewhere([Vector2i(30, 30), Vector2i(14, 44), Vector2i(44, 40), Vector2i(26, 104), Vector2i(52, 104), Vector2i(10, 94)],
			6, Blocks.WOOD, {Blocks.SCRAP: 4, Blocks.STONE: 2, Blocks.OBSIDIAN: 1, Blocks.DIRT: 2, Blocks.SHROOM_CAP: 1}, 2)   # a hollow stump full of finds
	var pool: Vector2i = pick([Vector2i(34, 36), Vector2i(20, 98), Vector2i(54, 22)])
	ball(pool.x + 0.5, F - 1, pool.y + 0.5, 3.5, Blocks.WATER, 0.6, [Blocks.GRASS, Blocks.DIRT])


func _giant(cx: float, cz: float, h: int, r: float, cap: float, door: int) -> void:
	## A giant mushroom: a hollow stem with rooms up it and a ladder through
	## them onto the cap.
	var top := F + h
	tube(cx, cz, r, r - 1.6, F, top, Blocks.SHROOM_STEM, Blocks.AIR)
	var levels: Array[int] = []
	for y in range(F + 7, top - 2, 7):
		cyl(cx, cz, r - 1.6, y, y, Blocks.WOOD)
		levels.append(y)
	dome(cx, top + 1, cz, cap, cap * 0.45, Blocks.SHROOM_CAP)
	# white spots on the cap
	for k in int(cap * 2):
		var a := rng.randf() * TAU
		var d := rng.randf() * cap * 0.85
		var sx := floori(cx + cos(a) * d)
		var sz := floori(cz + sin(a) * d)
		put(sx, w.surface_y(sx, sz) - 1, sz, paint(WHITE))
	# the doorway, toward the middle of the forest
	var dx := floori(cx + door * (r - 0.8))
	box(dx - 1, F, floori(cz) - 1, dx + 1, F + 3, floori(cz) + 1, Blocks.AIR)
	# the ladder up through the rooms and out onto the cap
	var lx := floori(cx)
	var lz := floori(cz + r - 2.6)
	var cap_top := top + 1
	while at(lx, cap_top + 1, lz) == Blocks.SHROOM_CAP or at(lx, cap_top + 1, lz) == paint(WHITE):
		cap_top += 1
	ladder(lx, lz, F, cap_top)
	# windows (shuffled) and something in the rooms
	for y in levels:
		for k in 2:
			var a := rng.randf() * TAU
			var wx := floori(cx + cos(a) * (r - 0.8))
			var wz := floori(cz + sin(a) * (r - 0.8))
			box(wx, y + 2, wz, wx, y + 3, wz, Blocks.AIR)
		put(floori(cx) - 1, y + 3, floori(cz) - 2, Blocks.GLOW)
	# the rats live in the stem: bedding round every floor, a nest at the top,
	# something odd at the bottom
	var inner := r - 2.0
	for y: int in [F] + levels.map(func(l: int) -> int: return l + 1):
		bedding(floori(cx - inner), y, floori(cz - inner), floori(cx + inner), floori(cz + inner), SHREDS["garden"], 0.3)
	if not levels.is_empty():
		nest(floori(cx), levels[-1] + 1, floori(cz) - 1, SHREDS["garden"])
		record_den(floori(cx - inner), levels[-1] + 1, floori(cz - inner), floori(cx + inner), floori(cz + inner))
	if r >= 5.0:
		curio(floori(cx) - 1, F, floori(cz) - 2)
	if not levels.is_empty():
		var room: int = pick(levels)
		put(floori(cx) + 1, room + 1, floori(cz) - 1, Blocks.CHEESE)
		box(floori(cx) - 2, room + 1, floori(cz), floori(cx) - 1, room + 1, floori(cz) + 1, Blocks.WOOD)   # a little table
		poi(cx, room + 1, cz)
	poi(cx, cap_top + 1, cz)


func _fairy_ring(x: int, z: int) -> void:
	for k in 12:
		var a := k * TAU / 12.0
		var mx := floori(x + cos(a) * 5.0)
		var mz := floori(z + sin(a) * 5.0)
		put(mx, F, mz, Blocks.SHROOM_STEM)
		put(mx, F + 1, mz, Blocks.SHROOM_CAP)
	put(x, F, z, Blocks.CHEESE)
	poi(x, F, z)
