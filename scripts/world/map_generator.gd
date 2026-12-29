class_name MapGenerator
## Procedural Cheese Race maps. Bases sit in opposite corners. Every seed makes
## a different map, but every map has exact 180-degree rotational symmetry about
## its centre: only team 0's half (x < HALF) is generated, and the other half is
## that same half turned around. Both teams therefore always get identical
## terrain, scrap, cheese, lava, water and landmarks, just on the far side of
## the map and facing the other way.
##
## Terrain is three noise layers: a large "continent" layer chooses plains,
## mountain ranges and valleys; ridged noise shapes the peaks; small hills roll
## everything. Valleys below the water line hold lakes. The ground is levelled
## around each base. Resources are scattered by sector (the half is cut into a
## grid and every sector gets its share) so they are spread across the whole
## map instead of clumping.
##
## Underground, Minecraft-style "worm" caves wander through the lower third of
## the map: tunnels that swell and narrow, fork into branches and open into
## rooms, a few of them climbing out to the surface. Their deepest stretches
## (and some rooms) hold lava lakes, and the lower third is richer: extra scrap
## and cheese, much of it set into cave walls where it shows, and lava pockets.

const GROUND := 32                 # base platform level; plains sit around here
const WATER_LEVEL := GROUND - 5    # only the deepest valley floors hold lakes
const HALF := VoxelWorld.SX / 2
const MID_Z := VoxelWorld.SZ / 2
const ISLAND_R := 4                # an island this wide (each way) in a lake over the middle
const BASE_MIN := 6                # base platform corner (team 0)
const BASE_SIZE := 8
const FLAT_RADIUS := 22.0          # terrain is levelled this far around a base (fully flat for 70% of it)
const SECTOR := 16                 # resource scattering grid
const DEEP_TOP := VoxelWorld.SY / 3   # 21: the lower third, where the caves, lava and riches are
const CAVE_SYSTEMS := 11           # tunnel networks per half
const CAVE_ENTRANCES := 3          # tunnels per half that climb out to the surface
const CAVE_LAVA_Y := 4             # cave cells this deep fill with lava

static var _cache: Dictionary = {}   # seed -> [data, points of interest]
## How far a map being built has got, for the loading screen's card (written by the
## worker thread, read by the main one): see STAGES. It only goes up while building.
static var build_stage := 0
const STAGES := ["Building Arena...", "Carving Caves...", "Mirroring World..."]


static func clear_cache() -> void:
	_cache.clear()


# ---------------------------------------------------------------- geometry

static func rot_cell(c: Vector3i) -> Vector3i:
	## The matching cell on the other team's side.
	return Vector3i(VoxelWorld.SX - 1 - c.x, c.y, VoxelWorld.SZ - 1 - c.z)


static func rot_point(p: Vector3) -> Vector3:
	return Vector3(VoxelWorld.SX - p.x, p.y, VoxelWorld.SZ - p.z)


static func base_center(team: int) -> Vector3:
	return Vector3(MapLayout.base[team]) + Vector3(BASE_SIZE * 0.5, 0, BASE_SIZE * 0.5)


static func base_zone(team: int) -> AABB:
	## Deposit / workshop / class-change volume above the base platform.
	return AABB(Vector3(MapLayout.base[team]), Vector3(BASE_SIZE, 4, BASE_SIZE))


static func in_any_base(cell: Vector3i, margin := 0.5) -> bool:
	## True when the centre of `cell` is inside either team's base (grown
	## sideways by `margin`, never downward). The single rule for "bases are
	## protected". The ground beside a base stays buildable, so a moat dug
	## around a base can always be filled back in.
	var p := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	for t in 2:
		var z := base_zone(t)
		if p.y >= z.position.y and p.y <= z.end.y + margin \
				and p.x >= z.position.x - margin and p.x <= z.end.x + margin \
				and p.z >= z.position.z - margin and p.z <= z.end.z + margin:
			return true
	return false


static func spawn_point(team: int, slot := 0) -> Vector3:
	## Sixteen spots on a 4x4 grid in the middle of the base: the first four
	## are the middle 2x2, the rest ring them (16v16 on a dedicated server).
	const OFF := [0.0, 1.2, -1.2, 2.4]
	var gx: float = OFF[slot % 2 + 2 * ((slot / 4) % 2)]
	var gz: float = OFF[(slot / 2) % 2 + 2 * ((slot / 8) % 2)]
	var p := Vector3(3.5 + gx, 0, 3.5 + gz)
	return Vector3(MapLayout.base[team]) + (p if team == 0 else Vector3(BASE_SIZE, 0, BASE_SIZE) - p)


static func spawn_yaw(team: int) -> float:
	## Facing out of the base's open side (toward its approach point).
	return wrapf(MapLayout.turn[team] * PI * 0.5, -PI, PI)


static func approach_point(team: int) -> Vector3:
	## A spot on open ground in front of the base's open side; bots walk here first.
	return base_center(team) + MapLayout.way(team) * (BASE_SIZE * 0.5 + 4.5)


# ---------------------------------------------------------------- generation

const CHEESE_PER_GOAL := 2.5       # a race map always holds at least this many cheese per point of goal


static func min_cheese(goal: int) -> int:
	return ceili(float(goal) * CHEESE_PER_GOAL)


static func generate(world: VoxelWorld, map_seed: int, cheese_at_least := 0) -> void:
	var key := "%d:%d" % [map_seed, cheese_at_least]
	if _cache.has(key):
		var hit: Array = _cache[key]
		world.data = (hit[0] as PackedByteArray).duplicate()
		world.points_of_interest.assign(hit[1])
		world.micro.clear()
		world.gates.clear()
		world.reindex()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	world.data.fill(Blocks.AIR)
	world.micro.clear()
	world.gates.clear()
	world.points_of_interest.clear()
	build_stage = 0
	var heights := _terrain(world, map_seed)
	build_stage = 1
	_caves(world, map_seed, heights)
	_landmarks(world, rng, heights)
	_resources(world, rng, heights)
	_deep_riches(world, map_seed, heights)
	_surface(world, rng, heights)
	_island(world)
	_base(world)
	_more_cheese(world, rng, heights, (cheese_at_least + 1) / 2)
	build_stage = 2
	_rotate_copy(world)
	_seal_liquids(world)
	world.reindex()
	if _cache.size() >= 3:
		_cache.clear()
	_cache[key] = [world.data.duplicate(), world.points_of_interest.duplicate()]


static func flat(world: VoxelWorld) -> void:
	## Free Build's empty build plot: level grass at GROUND over a little dirt,
	## then stone down to a bedrock floor. No caves, cheese, scrap or bases.
	world.data.fill(Blocks.AIR)
	world.micro.clear()
	world.gates.clear()
	world.points_of_interest.clear()
	const LAYER := VoxelWorld.SX * VoxelWorld.SZ   # (the data is stored layer by layer, y outermost)
	for y in GROUND:
		var id := Blocks.BEDROCK if y == 0 else (Blocks.GRASS if y == GROUND - 1 else (Blocks.DIRT if y >= GROUND - 4 else Blocks.STONE))
		for i in range(y * LAYER, (y + 1) * LAYER):
			world.data[i] = id
	world.reindex()


static func warm(map_seed: int, cheese_at_least: int) -> void:
	## Generate a map into the cache (run on a worker thread behind the loading
	## screen); the match's own generate() then just copies it.
	var w := VoxelWorld.new()
	w.visual = false
	generate(w, map_seed, cheese_at_least)
	w.free()


static func _seal_liquids(world: VoxelWorld) -> void:
	## Generated water and lava always sit in something: any open air beside or
	## under them (a pond on a slope, the sewer channel over a cave, a lava pool
	## against a tunnel) becomes a bank - dirt by water, stone by lava (stone
	## wins where both meet). Purely local, so the map stays symmetric.
	var banks := {}
	for liquid: int in [Blocks.WATER, Blocks.LAVA]:
		var i := world.data.find(liquid)
		while i >= 0:
			var c := Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ)
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, -1, 0)]:
				var n := c + d
				if VoxelWorld.in_bounds(n) and world.get_cell(n) == Blocks.AIR and n.y >= 1:
					if liquid == Blocks.LAVA or not banks.has(n):
						banks[n] = Blocks.STONE if liquid == Blocks.LAVA else Blocks.DIRT
			i = world.data.find(liquid, i + 1)
	for n: Vector3i in banks:
		world.set_raw(n.x, n.y, n.z, banks[n])


static func _more_cheese(world: VoxelWorld, rng: RandomNumberGenerator, heights: PackedInt32Array, half_target: int) -> void:
	## Big goals need more cheese: add it underground, a sector at a time, so
	## it stays spread over the whole map (the other half gets the same).
	var have := 0
	var i := world.data.find(Blocks.CHEESE)
	while i >= 0:
		if i % VoxelWorld.SX < HALF:
			have += 1
		i = world.data.find(Blocks.CHEESE, i + 1)
	var cols := HALF / SECTOR
	var rows := VoxelWorld.SZ / SECTOR
	var k := 0
	var guard := 0
	while have < half_target and guard < half_target * 40 + 400:
		guard += 1
		var sx := k % cols
		var sz := (k / cols) % rows
		k += 1
		var p := _sector_spot(rng, sx, sz, 1)
		if _near_base(p.x, p.y, 16.0):
			continue
		var y := rng.randi_range(3, maxi(4, surface(heights, p.x, p.y) - 3))
		var cur := world.get_block(p.x, y, p.y)
		if cur == Blocks.STONE or cur == Blocks.DIRT:
			world.set_raw(p.x, y, p.y, Blocks.CHEESE)
			have += 1


static func prepare_imported(world: VoxelWorld, map_seed: int, cheese_at_least: int) -> int:
	## A map loaded from a file, made ready for a Cheese Race: both base
	## platforms are stamped back in, and cheese is topped up in matching
	## pairs (a cell and its turned-around twin) until there is enough.
	## Returns the cheese now on the map.
	if MapLayout.moved():   # (made in the level editor: each base where it was put)
		for team in 2:
			var cells := MapLayout.base_cells(world, team)
			for c: Vector3i in cells:
				world.set_raw(c.x, c.y, c.z, cells[c])
				world.micro.erase(c)
				world.gates.erase(c)
	else:
		_stamp_corner_bases(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	world.reindex()
	var have := world.cheese_cells.size()
	var guard := 0
	while have < cheese_at_least and guard < cheese_at_least * 60 + 600:
		guard += 1
		var c := Vector3i(rng.randi_range(2, VoxelWorld.SX - 3), rng.randi_range(3, GROUND - 3), rng.randi_range(2, VoxelWorld.SZ - 3))
		var t := rot_cell(c)
		if _near_any_base(c, 16.0) or _near_any_base(t, 16.0) or c == t:
			continue
		var a := world.get_cell(c)
		var b := world.get_cell(t)
		if (a == Blocks.STONE or a == Blocks.DIRT) and (b == Blocks.STONE or b == Blocks.DIRT) and not world.has_micro(c) and not world.has_micro(t):
			world.set_raw(c.x, c.y, c.z, Blocks.CHEESE)
			world.set_raw(t.x, t.y, t.z, Blocks.CHEESE)
			have += 2
	# a built map with little natural ground (a timber floor...): cheese set
	# down on its floors instead, in matching pairs, replacing nothing
	guard = 0
	while have < cheese_at_least and guard < cheese_at_least * 80 + 2000:
		guard += 1
		var c := Vector3i(rng.randi_range(2, VoxelWorld.SX - 3), rng.randi_range(2, VoxelWorld.SY - 4), rng.randi_range(2, VoxelWorld.SZ - 3))
		var t := rot_cell(c)
		if _near_any_base(c, 16.0) or _near_any_base(t, 16.0) or c == t:
			continue
		if _floor_spot(world, c) and _floor_spot(world, t):
			world.set_raw(c.x, c.y, c.z, Blocks.CHEESE)
			world.set_raw(t.x, t.y, t.z, Blocks.CHEESE)
			have += 2
	world.reindex()
	return world.cheese_cells.size()


static func _stamp_corner_bases(world: VoxelWorld) -> void:
	_base(world)
	for x in range(BASE_MIN, BASE_MIN + BASE_SIZE):
		for z in range(BASE_MIN, BASE_MIN + BASE_SIZE):
			for y in range(GROUND - 4, GROUND + 6):
				world.set_raw(VoxelWorld.SX - 1 - x, y, VoxelWorld.SZ - 1 - z, Blocks.rotate180(world.get_block(x, y, z)))
				# the stamped cells are plain blocks now: a carving or a gate
				# layer the file had there would no longer match them
				for c: Vector3i in [Vector3i(x, y, z), Vector3i(VoxelWorld.SX - 1 - x, y, VoxelWorld.SZ - 1 - z)]:
					world.micro.erase(c)
					world.gates.erase(c)


static func _floor_spot(world: VoxelWorld, c: Vector3i) -> bool:
	## Open air on a solid, dry floor with room above: somewhere to leave a cheese.
	var below := world.get_cell(c + Vector3i.DOWN)
	return world.get_cell(c) == Blocks.AIR and world.get_cell(c + Vector3i.UP) == Blocks.AIR \
		and Blocks.SOLID[below] == 1 and below != Blocks.CHEESE and not world.has_micro(c + Vector3i.DOWN) \
		and not world.gates.has(c) and not world.gates.has(c + Vector3i.DOWN)


static func _noise(seed_value: int, freq: float, fractal := FastNoiseLite.FRACTAL_FBM, octaves := 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_type = fractal
	n.fractal_octaves = octaves
	return n


static func height_at(cont: FastNoiseLite, ridge: FastNoiseLite, hills: FastNoiseLite, x: float, z: float) -> float:
	## Raw terrain height before symmetry and base levelling.
	var c := cont.get_noise_2d(x, z)                       # -1..1: valley < plains < mountains
	var mountains := smoothstep(0.06, 0.42, c)
	var valleys := smoothstep(-0.2, -0.55, c)
	var peaks := 1.0 - absf(ridge.get_noise_2d(x, z))      # sharp ridgelines
	var h := float(GROUND) + hills.get_noise_2d(x, z) * 3.0
	h += mountains * (5.0 + peaks * peaks * 19.0)
	h -= valleys * (6.0 + 5.0 * (hills.get_noise_2d(z * 0.7, x * 0.7) * 0.5 + 0.5))
	return h


static func _terrain(world: VoxelWorld, map_seed: int) -> PackedInt32Array:
	var cont := _noise(map_seed + 11, 0.0135, FastNoiseLite.FRACTAL_FBM, 2)
	var ridge := _noise(map_seed + 23, 0.022, FastNoiseLite.FRACTAL_RIDGED, 3)
	var hills := _noise(map_seed + 37, 0.045, FastNoiseLite.FRACTAL_FBM, 2)
	var caves := _noise(map_seed + 101, 0.07, FastNoiseLite.FRACTAL_NONE, 1)
	var veins := _noise(map_seed + 202, 0.11, FastNoiseLite.FRACTAL_NONE, 1)
	var magma := _noise(map_seed + 303, 0.05, FastNoiseLite.FRACTAL_NONE, 1)
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var heights := PackedInt32Array()
	heights.resize(HALF * sz)
	var base := base_center(0)
	var d := world.data
	for x in HALF:
		# near the middle line, blend with the turned-around side so the two
		# halves meet without a cliff
		var w := 0.5 * maxf(0.0, 1.0 - absf(float(x) + 0.5 - float(HALF)) / 10.0)
		for z in sz:
			var h := height_at(cont, ridge, hills, x, z)
			if w > 0.0:
				h = lerpf(h, height_at(cont, ridge, hills, sx - 1 - x, sz - 1 - z), w)
			var dist := Vector2(x + 0.5 - base.x, z + 0.5 - base.z).length()
			h = lerpf(h, float(GROUND), smoothstep(FLAT_RADIUS, FLAT_RADIUS * 0.7, dist))
			var top := clampi(roundi(h), 10, VoxelWorld.SY - 6)
			heights[x * sz + z] = top
			var m := magma.get_noise_2d(x, z)
			var deep := dist > 26.0
			var rocky := top >= GROUND + 9
			var under_water := top < WATER_LEVEL
			for y in top:
				var id := Blocks.STONE
				if y == 0:
					id = Blocks.BEDROCK
				elif y == top - 1:
					if under_water:
						id = Blocks.DIRT
					elif top >= GROUND + 19:
						id = Blocks.ICE           # icy peaks
					elif rocky:
						id = Blocks.STONE
					else:
						id = Blocks.GRASS
				elif y >= top - (2 if rocky else 5):
					id = Blocks.DIRT
				elif veins.get_noise_3d(x, y, z) > 0.32:
					id = Blocks.DIRT
				if y >= 1 and y <= 4 and deep:
					if m > 0.3:
						id = Blocks.LAVA if y <= 2 else Blocks.AIR
					elif m > 0.18 and y <= 3:
						id = Blocks.OBSIDIAN
				elif y >= 6 and y < top - 6 and deep and caves.get_noise_3d(x, y * 1.4, z) > 0.53:
					id = Blocks.AIR
				d[x + sx * (z + sz * y)] = id
			for y in range(top, WATER_LEVEL):
				d[x + sx * (z + sz * y)] = Blocks.WATER
	world.data = d
	return heights


static func surface(heights: PackedInt32Array, x: int, z: int) -> int:
	return heights[x * VoxelWorld.SZ + z]


# --- the lobby playground ------------------------------------------------------

const LOBBY_CENTER := Vector3i(HALF, GROUND, MID_Z)
const LOBBY_R := 19                # radius of the flat top of the island
const LOBBY_SEA := GROUND - 4      # top water layer of the lake around it
const LOBBY_BULL := Vector3i(HALF + 17, GROUND + 5, MID_Z)   # the bullseye's centre block
const LOBBY_CANNONS: Array[Vector3i] = [Vector3i(HALF - 9, GROUND, MID_Z - 3), Vector3i(HALF - 9, GROUND, MID_Z), Vector3i(HALF - 9, GROUND, MID_Z + 3)]


static func lobby_spawn(team: int, slot := 0) -> Vector3:
	## Around the plaza in the middle of the playground, Blue on one side, Red on the other.
	var a := float(slot) * 0.9 + (PI if team == 1 else 0.0) + 0.4
	return Vector3(LOBBY_CENTER) + Vector3(0.5 + cos(a) * 2.5, 0.0, 0.5 + sin(a) * 2.5)


static func lobby_yaw() -> float:
	return -PI * 0.5    # facing the bullseye


static func lobby(world: VoxelWorld) -> Dictionary:
	## The playground friends wait in before a hosted match: a round grassy
	## island in a lake, with a trampoline park, a conveyor loop round the
	## plaza, a cannon battery, a launch lane, a bullseye wall to fling each
	## other at, a lava hot tub, a tower of coloured blocks to knock down and
	## a pier with a diving tower. Returns the cells that are part of the
	## playground's fixtures (they cannot be dug, blasted or picked up); the
	## island itself can be burrowed into.
	world.data.fill(Blocks.AIR)
	world.micro.clear()
	world.gates.clear()
	world.points_of_interest.clear()
	var props := {}
	var c := LOBBY_CENTER
	var g := GROUND
	var lake_floor := GROUND - 9
	# the island and the lake
	for x in VoxelWorld.SX:
		for z in VoxelWorld.SZ:
			var d := Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length()
			var top := g - 1 if d < LOBBY_R else maxi(lake_floor, g - 1 - ceili((d - LOBBY_R) / 1.5))
			for y in top + 1:
				var id := Blocks.STONE
				if y == 0:
					id = Blocks.BEDROCK
				elif y == top:
					id = Blocks.GRASS if top > LOBBY_SEA else Blocks.DIRT
				elif y >= top - 2:
					id = Blocks.DIRT
				world.set_raw(x, y, z, id)
			for y in range(top + 1, LOBBY_SEA + 1):
				world.set_raw(x, y, z, Blocks.WATER)
	var put := func(cell: Vector3i, id: int) -> void:
		world.set_raw(cell.x, cell.y, cell.z, id)
		props[cell] = true
	# the plaza
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			put.call(c + Vector3i(dx, -1, dz), Blocks.BRICK)
	put.call(c + Vector3i(0, -1, 0), Blocks.GLOW)
	# a conveyor loop round the plaza, clockwise seen from above
	for k in range(-6, 7):
		put.call(c + Vector3i(k, 0, -6), Blocks.CONV_XP if k < 6 else Blocks.CONV_ZP)
		put.call(c + Vector3i(6, 0, k), Blocks.CONV_ZP if k < 6 else Blocks.CONV_XN)
		put.call(c + Vector3i(-k, 0, 6), Blocks.CONV_XN if k < 6 else Blocks.CONV_ZN)
		put.call(c + Vector3i(-6, 0, -k), Blocks.CONV_ZN if k < 6 else Blocks.CONV_XP)
	# trampoline park: a checkerboard of springs
	for dx in range(-13, -6):
		for dz in range(-13, -6):
			if (dx + dz) % 2 == 0:
				put.call(c + Vector3i(dx, -1, dz), Blocks.SPRING)
	# launch lane towards the bullseye: conveyors, then a row of springs
	for dx in range(8, 13):
		for dz in range(-1, 2):
			put.call(c + Vector3i(dx, 0, dz), Blocks.CONV_XP)
	for dz in range(-1, 2):
		put.call(c + Vector3i(13, -1, dz), Blocks.SPRING)
	# the bullseye wall
	for x in [LOBBY_BULL.x, LOBBY_BULL.x + 1]:
		for y in range(g, g + 11):
			for z in range(LOBBY_BULL.z - 5, LOBBY_BULL.z + 6):
				var r := Vector2(y + 0.5 - (LOBBY_BULL.y + 0.5), z + 0.5 - (LOBBY_BULL.z + 0.5)).length()
				var id := Blocks.STONE
				if r < 0.8:
					id = Blocks.PAINT_0 + 19        # gold
				elif r < 2.0 or (r >= 3.2 and r < 4.4):
					id = Blocks.PAINT_0              # red
				elif r < 3.2:
					id = Blocks.PAINT_0 + 10         # white
				put.call(Vector3i(x, y, z), id)
	# the cannon battery (the machines themselves are set up by the match)
	for cell: Vector3i in LOBBY_CANNONS:
		put.call(cell, Blocks.CANNON)
		put.call(cell + Vector3i(0, -1, 0), Blocks.BRICK)
	# the lava hot tub, with a low rim
	for dx in range(7, 12):
		for dz in range(-13, -8):
			var rim := dx == 7 or dx == 11 or dz == -13 or dz == -9
			put.call(c + Vector3i(dx, -1, dz), Blocks.BRICK if rim else Blocks.LAVA)
			if rim:
				put.call(c + Vector3i(dx, 0, dz), Blocks.BRICK)
	# a tower of coloured blocks to knock down (not a fixture: it is meant to go)
	for dx in range(9, 12):
		for dz in range(8, 11):
			for dy in 8:
				world.set_raw(c.x + dx, g + dy, c.z + dz, Blocks.PAINT_0 + (dx * 7 + dz * 3 + dy * 5) % 26)
	# the pier and the diving tower, out over deep water
	for dz in range(16, 28):
		for dx in range(-1, 2):
			put.call(c + Vector3i(dx, -1, dz), Blocks.WOOD)
		if dz % 4 == 0:
			for y in range(lake_floor + 1, g - 1):
				for sx: int in [c.x - 1, c.x + 1]:
					var cur := world.get_block(sx, y, c.z + dz)
					if cur == Blocks.WATER or cur == Blocks.AIR:
						put.call(Vector3i(sx, y, c.z + dz), Blocks.WOOD)
	for dx in range(-1, 2):
		for dz in range(25, 28):
			for y in range(1, g + 9):
				put.call(Vector3i(c.x + dx, y, c.z + dz), Blocks.BRICK)
	for y in range(g, g + 10):
		put.call(Vector3i(c.x, y, c.z + 24), Blocks.LADDER)
	for dx in range(-2, 3):
		for dz in range(23, 28):
			if world.get_block(c.x + dx, g + 9, c.z + dz) != Blocks.LADDER:
				put.call(Vector3i(c.x + dx, g + 9, c.z + dz), Blocks.WOOD)
	for dz in range(28, 33):
		put.call(Vector3i(c.x, g + 9, c.z + dz), Blocks.WOOD)   # the diving board
	_lobby_gallery(world, props)
	world.reindex()
	return props


## The lobby's Chisel Art Gallery: every signature chisel-art prop on a
## pedestal ([prop id, origin offset from LOBBY_CENTER, quarter turns]), on a
## brick terrace off the island's north-west shore, and the four cyber props
## in the cyber wing behind it (a dark floor with neon trim against a back
## wall). MatchView puts a label over each; the heap of stone beside it is
## free to dig for carving.
const LOBBY_GALLERY := [
	["cheese_king_statue", Vector3i(-20, 1, 14), 2],
	["cheese_shrine_altar", Vector3i(-17, 1, 14), 2],
	["beveled_arch_lantern", Vector3i(-13, 1, 15), 2],
	["cheese_fountain_signpost", Vector3i(-9, 1, 13), 2],
	["rat_furniture_set", Vector3i(-20, 1, 9), 2],
	["trim_gargoyle_mosaic", Vector3i(-14, 1, 9), 2],
	["vertical_neon_sign", Vector3i(-21, 1, 22), 2],
	["cyber_spinner_car", Vector3i(-18, 1, 19), 2],
	["noodle_kiosk_vending", Vector3i(-14, 1, 20), 2],
	["ac_pipe_cluster", Vector3i(-10, 1, 22), 2],
]
const LOBBY_CYBER_WING := [18, 23]   # (the cyber wing's dz range: its back wall stands on the last row)
const LOBBY_FREE_STONE := Vector3i(-6, 0, 9)   # (offset of the heap's corner: free carving stone)


static func _lobby_gallery(world: VoxelWorld, props: Dictionary) -> void:
	var c := LOBBY_CENTER
	var g := GROUND
	# the terrace: brick floor over stone, out over the lake
	for dx in range(-22, -3):
		for dz in range(7, int(LOBBY_CYBER_WING[1]) + 1):
			var x := c.x + dx
			var z := c.z + dz
			for y in range(1, g - 1):
				var cur := world.get_block(x, y, z)
				if cur == Blocks.WATER or cur == Blocks.AIR:
					world.set_raw(x, y, z, Blocks.STONE)
			world.set_raw(x, g - 1, z, Blocks.BRICK)
			props[Vector3i(x, g - 1, z)] = true
			for y in range(g, g + 6):
				if world.get_block(x, y, z) != Blocks.AIR:
					world.set_raw(x, y, z, Blocks.AIR)
	# the cyber wing: a dark floor with a cyan kerb line, a back wall with neon trim
	for dx in range(-22, -3):
		for dz in range(int(LOBBY_CYBER_WING[0]), int(LOBBY_CYBER_WING[1])):
			world.set_raw(c.x + dx, g - 1, c.z + dz, Blocks.PAINT_0 + (5 if dz == LOBBY_CYBER_WING[0] else 11))
		var bz := c.z + int(LOBBY_CYBER_WING[1])
		for y in range(g - 1, g + 4):
			world.set_raw(c.x + dx, y, bz, Blocks.PAINT_0 + (24 if y == g + 3 else 22))
			props[Vector3i(c.x + dx, y, bz)] = true
	# a pedestal under each prop, then the prop
	for e: Array in LOBBY_GALLERY:
		var id := String(e[0])
		var o: Vector3i = c + (e[1] as Vector3i) + Vector3i(0, g - c.y - 1, 0)
		var size := MicroProps.size_of(id, int(e[2]))
		for x in range(o.x, o.x + size.x):
			for z in range(o.z, o.z + size.z):
				world.set_raw(x, o.y - 1, z, Blocks.OBSIDIAN)
				props[Vector3i(x, o.y - 1, z)] = true
		for cell: Vector3i in MicroProps.stamp(world, id, o, int(e[2])):
			props[cell] = true
	# free stone, brick and obsidian to carve (not fixtures: dig away)
	var h := c + LOBBY_FREE_STONE + Vector3i(0, g - c.y, 0)
	for dx in 2:
		for dz in 3:
			for dy in 2:
				world.set_raw(h.x + dx, h.y + dy, h.z + dz, [Blocks.STONE, Blocks.BRICK, Blocks.OBSIDIAN][(dx + dz + dy) % 3])


# --- caves --------------------------------------------------------------------

static func _caves(world: VoxelWorld, map_seed: int, heights: PackedInt32Array) -> void:
	## Worm caves, carved into team 0's half (the other half gets the same,
	## turned around). Each network starts somewhere in the depths, sometimes
	## in a room, and sends two or three tunnels off in different directions;
	## tunnels fork as they go. A few more start at the surface and wind down.
	## Has its own random stream, so the rest of a seed's map stays the same.
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed + 505
	var jobs: Array = []    # tunnels still to dig: [start, yaw, pitch, steps, width, forks so far, from the surface]
	var systems := 0
	var tries := 0
	while systems < CAVE_SYSTEMS and tries < 200:
		tries += 1
		var start := Vector3(rng.randf_range(6.0, HALF - 4.0), rng.randf_range(6.0, DEEP_TOP + 2.0), rng.randf_range(6.0, VoxelWorld.SZ - 6.0))
		if _near_base(int(start.x), int(start.z), 30.0):
			continue
		systems += 1
		if rng.randf() < 0.5:
			_room(world, heights, start, rng.randf_range(3.0, 5.0), rng.randf_range(2.0, 3.0), start.y < 13.0 and rng.randf() < 0.6)
		var yaw := rng.randf() * TAU
		var arms := rng.randi_range(2, 3)
		for b in arms:
			jobs.append([start, yaw + b * TAU / arms + rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.3),
				rng.randi_range(70, 130), rng.randf_range(1.0, 2.2), 0, false])
	var entrances := 0
	tries = 0
	while entrances < CAVE_ENTRANCES and tries < 300:
		tries += 1
		var x := rng.randi_range(8, HALF - 8)
		var z := rng.randi_range(8, VoxelWorld.SZ - 9)
		var top := surface(heights, x, z)
		if _near_base(x, z, 38.0) or top < WATER_LEVEL + 2 or top > GROUND + 14 or _water_near(world, x, top, z, 4):
			continue
		entrances += 1
		jobs.append([Vector3(x + 0.5, top + 0.5, z + 0.5), rng.randf() * TAU, -0.6, rng.randi_range(70, 100), rng.randf_range(0.9, 1.5), 0, true])
	while not jobs.is_empty():
		var j: Array = jobs.pop_back()
		_worm(world, rng, heights, jobs, j[0], j[1], j[2], j[3], j[4], j[5], j[6])


static func _worm(world: VoxelWorld, rng: RandomNumberGenerator, heights: PackedInt32Array, jobs: Array,
		pos: Vector3, yaw: float, pitch: float, steps: int, width: float, forks: int, from_surface: bool) -> void:
	## One tunnel: a step at a time, turning and tilting smoothly, wide in the
	## middle and narrow at the ends. Partway along it may fork in two.
	var yaw_v := 0.0
	var pitch_v := 0.0
	var fork_at := rng.randi_range(steps / 4, steps * 3 / 4) if forks < 2 and rng.randf() < 0.75 else -1
	for i in steps:
		var r := (1.6 if from_surface else 1.3) + sin(PI * float(i) / float(steps)) * width
		pos += Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch))
		pitch *= 0.92 if from_surface else 0.7
		pitch += pitch_v * 0.1
		yaw += yaw_v * 0.1
		pitch_v = pitch_v * 0.9 + (rng.randf() - rng.randf()) * rng.randf() * 2.0
		yaw_v = yaw_v * 0.75 + (rng.randf() - rng.randf()) * rng.randf() * 4.0
		if from_surface:
			if pos.y > DEEP_TOP:
				pitch = minf(pitch, -0.35)   # wind down into the depths...
			else:
				from_surface = false         # ...then carry on as an ordinary tunnel
		elif pos.y > DEEP_TOP + 4.0:
			pitch -= 0.08                    # caves keep to the lower third
		if pos.y < 3.0:
			pitch += 0.15
		if pos.x < -4.0 or pos.x > HALF + 4.0 or pos.z < -4.0 or pos.z > VoxelWorld.SZ + 4.0:
			return
		if i == fork_at:
			for side: float in [-1.0, 1.0]:
				jobs.append([pos, yaw + side * (PI * 0.5 + rng.randf_range(-0.3, 0.3)), pitch / 3.0,
					steps - i, width * rng.randf_range(0.6, 1.0), forks + 1, false])
			return
		if rng.randf() < 0.15:
			continue                         # skipped steps leave the walls rough
		_carve(world, heights, pos, r, r * 0.8, from_surface)


static func _carve(world: VoxelWorld, heights: PackedInt32Array, c: Vector3, r: float, ry: float, open_top: bool) -> void:
	## Hollow out an ellipsoid of natural ground. Keeps a roof of at least four
	## blocks under the surface (so tunnels never break into lakes or the
	## open) unless `open_top`, for the tunnels that start at the surface.
	## Cells at the very bottom become lava instead of air.
	for x in range(floori(c.x - r), floori(c.x + r) + 1):
		if x < 1 or x >= HALF:
			continue
		for z in range(floori(c.z - r), floori(c.z + r) + 1):
			if z < 1 or z >= VoxelWorld.SZ - 1 or _near_base(x, z, 22.0):
				continue
			var roof := surface(heights, x, z) - (0 if open_top else 4)
			for y in range(maxi(1, floori(c.y - ry)), mini(roof, floori(c.y + ry) + 1)):
				var dx := (x + 0.5 - c.x) / r
				var dy := (y + 0.5 - c.y) / ry
				var dz := (z + 0.5 - c.z) / r
				if dx * dx + dy * dy + dz * dz > 1.0:
					continue
				var cur := world.get_block(x, y, z)
				if cur != Blocks.STONE and cur != Blocks.DIRT and cur != Blocks.GRASS:
					continue
				if open_top and _water_near(world, x, y, z, 1):
					continue
				world.set_raw(x, y, z, Blocks.LAVA if y <= CAVE_LAVA_Y else Blocks.AIR)


static func _room(world: VoxelWorld, heights: PackedInt32Array, c: Vector3, r: float, ry: float, lava_lake: bool) -> void:
	## A wide chamber. A deep one may hold a lava lake across its floor.
	_carve(world, heights, c, r, ry, false)
	if not lava_lake:
		return
	var level := floori(c.y - ry * 0.35)
	for y in range(maxi(1, floori(c.y - ry)), level + 1):
		for x in range(floori(c.x - r), floori(c.x + r) + 1):
			for z in range(floori(c.z - r), floori(c.z + r) + 1):
				if x < HALF and world.get_block(x, y, z) == Blocks.AIR and world.get_block(x, y - 1, z) != Blocks.AIR:
					world.set_raw(x, y, z, Blocks.LAVA)


static func _water_near(world: VoxelWorld, x: int, y: int, z: int, r: int) -> bool:
	for dx in range(-r, r + 1):
		for dy in range(-1, 2):
			for dz in range(-r, r + 1):
				if world.get_block(x + dx, y + dy, z + dz) == Blocks.WATER:
					return true
	return false


static func _deep_riches(world: VoxelWorld, map_seed: int, _heights: PackedInt32Array) -> void:
	## The lower third pays for the trip down: in every sector, lava pockets
	## (sometimes), extra scrap veins, a scrap vein and a cheese set into a
	## cave wall where they show (or buried, if the sector has no cave).
	## Its own random stream, like the caves.
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed + 606
	for sx in HALF / SECTOR:
		for sz in VoxelWorld.SZ / SECTOR:
			var mid := Vector2i(sx * SECTOR + SECTOR / 2, sz * SECTOR + SECTOR / 2)
			if not _near_base(mid.x, mid.y, 30.0) and rng.randf() < 0.5:
				var p := _sector_spot(rng, sx, sz, 3)
				_lava_pocket(world, rng, Vector3i(p.x, rng.randi_range(5, 15), p.y))
			for i in (1 if _near_base(mid.x, mid.y, 20.0) else 2):
				var p := _sector_spot(rng, sx, sz)
				_blob(world, Vector3i(p.x, rng.randi_range(3, DEEP_TOP), p.y), rng.randi_range(2, 3), Blocks.SCRAP)
			var wall := _wall_spot(world, rng, sx, sz)
			if wall.y > 0:
				_blob(world, wall, 2, Blocks.SCRAP)
			if _near_base(mid.x, mid.y, 22.0):
				continue
			var spot := _wall_spot(world, rng, sx, sz)
			for t in 20:
				if spot.y > 0:
					break
				var p := _sector_spot(rng, sx, sz, 2)
				var q := Vector3i(p.x, rng.randi_range(3, DEEP_TOP), p.y)
				var cur := world.get_block(q.x, q.y, q.z)
				if (cur == Blocks.STONE or cur == Blocks.DIRT) and not _near_base(q.x, q.z, 22.0):
					spot = q
			if spot.y > 0:
				world.set_raw(spot.x, spot.y, spot.z, Blocks.CHEESE)


static func _wall_spot(world: VoxelWorld, rng: RandomNumberGenerator, sx: int, sz: int) -> Vector3i:
	## A stone or dirt cell in the lower third of this sector with open cave
	## beside it (and no lava), or y = -1 if none was found.
	for t in 40:
		var p := _sector_spot(rng, sx, sz, 1)
		var c := Vector3i(p.x, rng.randi_range(CAVE_LAVA_Y + 1, DEEP_TOP), p.y)
		var cur := world.get_block(c.x, c.y, c.z)
		if (cur != Blocks.STONE and cur != Blocks.DIRT) or _near_base(c.x, c.z, 22.0):
			continue
		var open := false
		for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]:
			var id := world.get_block(c.x + n.x, c.y + n.y, c.z + n.z)
			if id == Blocks.LAVA:
				open = false
				break
			if id == Blocks.AIR:
				open = true
		if open:
			return c
	return Vector3i(0, -1, 0)


static func _lava_pocket(world: VoxelWorld, rng: RandomNumberGenerator, c: Vector3i) -> void:
	## A small hidden pool: a layer or two of lava under a pocket of air, in
	## plain rock (it never cuts into bricks, cheese or other structures).
	var r := rng.randf_range(1.5, 2.6)
	var deep := rng.randi_range(1, 2)
	var ir := ceili(r)
	for dx in range(-ir, ir + 1):
		for dz in range(-ir, ir + 1):
			if float(dx * dx + dz * dz) > r * r:
				continue
			for dy in range(0, deep + 1):
				var x := c.x + dx
				var y := c.y + dy
				var z := c.z + dz
				var cur := world.get_block(x, y, z)
				if x >= HALF or (cur != Blocks.STONE and cur != Blocks.DIRT):
					continue
				var floor_id := world.get_block(x, y - 1, z)
				if dy < deep and floor_id != Blocks.AIR:
					world.set_raw(x, y, z, Blocks.LAVA)
				elif dy == deep:
					world.set_raw(x, y, z, Blocks.AIR)


static func _sector_spot(rng: RandomNumberGenerator, sx: int, sz: int, margin := 2) -> Vector2i:
	return Vector2i(sx * SECTOR + rng.randi_range(margin, SECTOR - 1 - margin), sz * SECTOR + rng.randi_range(margin, SECTOR - 1 - margin))


static func _near_base(x: int, z: int, r: float) -> bool:
	var b := base_center(0)
	return Vector2(x + 0.5 - b.x, z + 0.5 - b.z).length() < r


static func _near_any_base(c: Vector3i, r: float) -> bool:
	var red := base_center(1)
	return _near_base(c.x, c.z, r) or Vector2(c.x + 0.5 - red.x, c.z + 0.5 - red.z).length() < r


static func _landmarks(world: VoxelWorld, rng: RandomNumberGenerator, heights: PackedInt32Array) -> void:
	# --- the sewer: brick tunnels from just outside the base to the centre ---
	var sy0 := GROUND - 15
	var leg_x := BASE_MIN + BASE_SIZE + 2
	for z in range(leg_x - 2, MID_Z + 3):       # leg 1: out of the base corner along z
		_sewer_slice(world, leg_x, sy0, z, true)
	for x in range(leg_x - 2, HALF):            # leg 2: along x to the chapel
		_sewer_slice(world, x, sy0, MID_Z, false)
	for y in range(sy0 + 2, surface(heights, leg_x, leg_x - 1)):   # manhole with a ladder
		world.set_raw(leg_x, y, leg_x - 1, Blocks.LADDER)
	# --- mushroom chapel at the centre (turns into one symmetric hall) ---
	var cy := GROUND - 15
	for x in range(HALF - 11, HALF):
		for z in range(MID_Z - 6, MID_Z + 6):
			for y in range(cy, cy + 9):
				var wall := x == HALF - 11 or z == MID_Z - 6 or z == MID_Z + 5
				var id := Blocks.AIR
				if y == cy:
					id = Blocks.BRICK
				elif y == cy + 8:
					id = Blocks.SHROOM_CAP
				elif wall:
					id = Blocks.BRICK
				world.set_raw(x, y, z, id)
	for z in range(MID_Z - 2, MID_Z + 2):
		for y in range(cy + 1, cy + 4):
			world.set_raw(HALF - 11, y, z, Blocks.AIR)   # doorway from the sewer
	for zz: int in [MID_Z - 4, MID_Z + 3]:
		for y in range(cy + 1, cy + 8):
			world.set_raw(HALF - 8, y, zz, Blocks.SHROOM_STEM)
	for zz: int in [MID_Z - 3, MID_Z - 1, MID_Z + 2]:
		world.set_raw(HALF - 1, cy + 1, zz, Blocks.GLOW)
		world.set_raw(HALF - 1, cy + 2, zz, Blocks.CHEESE)
	world.points_of_interest.append(Vector3(HALF, cy + 3, MID_Z))
	# --- molten basins: deep, far from the base; they sit still until opened ---
	var placed := 0
	var tries := 0
	while placed < 4 and tries < 60:
		tries += 1
		var lc := Vector3i(rng.randi_range(8, HALF - 8), rng.randi_range(7, 14), rng.randi_range(8, VoxelWorld.SZ - 9))
		if _near_base(lc.x, lc.z, 34.0) or absi(lc.z - MID_Z) < 6:
			continue
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				for dy in range(-2, 3):
					if float(dx * dx) / 10.0 + float(dz * dz) / 10.0 + float(dy * dy) / 4.5 > 1.0 or lc.y + dy < 2:
						continue
					world.set_raw(lc.x + dx, lc.y + dy, lc.z + dz, Blocks.LAVA if dy < 0 else Blocks.AIR)
		world.points_of_interest.append(Vector3(lc) + Vector3(0.5, 0.5, 0.5))
		placed += 1
	# --- ruins (one is a scrap laboratory) ---
	placed = 0
	tries = 0
	while placed < 6 and tries < 80:
		tries += 1
		var rx := rng.randi_range(6, HALF - 6)
		var rz := rng.randi_range(6, VoxelWorld.SZ - 7)
		if _near_base(rx, rz, 24.0) or absi(rz - MID_Z) < 8:
			continue
		var top := surface(heights, rx, rz)
		var rc := Vector3i(rx, rng.randi_range(8, maxi(9, mini(top - 8, GROUND - 6))), rz)
		_ruin(world, rng, rc, placed == 2)
		world.points_of_interest.append(Vector3(rc) + Vector3(0.5, 1.5, 0.5))
		placed += 1


static func _sewer_slice(world: VoxelWorld, x: int, y0: int, z: int, along_z: bool) -> void:
	## One cross-section of a 6-wide brick tunnel with a water channel down the middle.
	for k in range(-3, 3):
		for y in range(y0, y0 + 5):
			var edge := k == -3 or k == 2 or y == y0 or y == y0 + 4
			var cx := x + (k if along_z else 0)
			var cz := z + (0 if along_z else k)
			if cx >= HALF:
				continue
			var cur := world.get_block(cx, y, cz)
			if cur == Blocks.AIR and edge:
				continue    # never brick up a tunnel that crosses this one
			world.set_raw(cx, y, cz, Blocks.BRICK if edge else Blocks.AIR)
	var wx := x
	var wz := z
	if wx < HALF:
		world.set_raw(wx, y0 + 1, wz, Blocks.WATER)
		if along_z:
			world.set_raw(wx - 1, y0 + 1, wz, Blocks.BRICK)
			world.set_raw(wx + 1, y0 + 1, wz, Blocks.BRICK)
		else:
			world.set_raw(wx, y0 + 1, wz - 1, Blocks.BRICK)
			world.set_raw(wx, y0 + 1, wz + 1, Blocks.BRICK)


static func _resources(world: VoxelWorld, rng: RandomNumberGenerator, heights: PackedInt32Array) -> void:
	var cols := HALF / SECTOR
	var rows := VoxelWorld.SZ / SECTOR
	# --- scrap: every sector gets its share, at a random spot and depth ---
	for sx in cols:
		for sz in rows:
			var blobs := 1 if _near_base(sx * SECTOR + 8, sz * SECTOR + 8, 20.0) else 2
			for i in blobs:
				var p := _sector_spot(rng, sx, sz)
				var top := surface(heights, p.x, p.y)
				var y := rng.randi_range(4, maxi(5, top - 3))
				_blob(world, Vector3i(p.x, y, p.y), rng.randi_range(2, 3), Blocks.SCRAP)
	# a few starter veins just outside the base
	for i in 3:
		var a := rng.randf_range(0.0, PI * 0.5)
		var r := rng.randf_range(12.0, 18.0)
		var b := base_center(0)
		_blob(world, Vector3i(int(b.x + cos(a) * r), GROUND - rng.randi_range(3, 7), int(b.z + sin(a) * r)), 2, Blocks.SCRAP)
	# --- loose cheese, one per sector away from the base ---
	for sx in cols:
		for sz in rows:
			var p := _sector_spot(rng, sx, sz, 3)
			if _near_base(p.x, p.y, 22.0):
				continue
			var top := surface(heights, p.x, p.y)
			var y := rng.randi_range(5, maxi(6, top - 4))
			world.set_raw(p.x, y, p.y, Blocks.CHEESE)
	# --- obsidian vaults: cheese sealed in obsidian ---
	var placed := 0
	var tries := 0
	while placed < 3 and tries < 60:
		tries += 1
		var c := Vector3i(rng.randi_range(6, HALF - 6), rng.randi_range(6, 14), rng.randi_range(6, VoxelWorld.SZ - 7))
		if _near_base(c.x, c.z, 34.0) or absi(c.z - MID_Z) < 7:
			continue
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					world.set_raw(c.x + dx, c.y + dy, c.z + dz, Blocks.OBSIDIAN)
		world.set_raw(c.x, c.y, c.z, Blocks.CHEESE)
		world.points_of_interest.append(Vector3(c) + Vector3(0.5, 0.5, 0.5))
		placed += 1
	# --- obsidian dikes: dark ribs that force a detour, a long dig, or explosives ---
	for i in 5:
		var oc := Vector3i(rng.randi_range(8, HALF - 6), rng.randi_range(5, 14), rng.randi_range(6, VoxelWorld.SZ - 7))
		if _near_base(oc.x, oc.z, 24.0):
			continue
		for dy in rng.randi_range(3, 5):
			_blob(world, oc + Vector3i(0, dy, 0), 2, Blocks.OBSIDIAN)


static func _island(world: VoxelWorld) -> void:
	## A lake over the middle: a little island in it, for the big Moon Cheese to
	## land on (it fell into the chapel under the lake, where nobody saw it).
	if world.get_block(HALF - 1, WATER_LEVEL - 1, MID_Z - 1) != Blocks.WATER:
		return
	for x in range(HALF - ISLAND_R, HALF):
		for z in range(MID_Z - ISLAND_R, MID_Z + ISLAND_R):
			if Vector2(x + 0.5 - HALF, z + 0.5 - MID_Z).length() > ISLAND_R:
				continue
			var y := WATER_LEVEL - 1
			while y > 0 and world.get_block(x, y, z) == Blocks.WATER:
				world.set_raw(x, y, z, Blocks.GRASS if y == WATER_LEVEL - 1 else Blocks.DIRT)
				y -= 1


static func _surface(world: VoxelWorld, rng: RandomNumberGenerator, heights: PackedInt32Array) -> void:
	# houses on the plains near home
	var houses := 0
	var tries := 0
	while houses < 2 and tries < 40:
		tries += 1
		var hx := rng.randi_range(14, 40)
		var hz := rng.randi_range(14, 52)
		if _near_base(hx, hz, 16.0) or absi(surface(heights, hx, hz) - GROUND) > 2:
			continue
		_house(world, hx, hz)
		houses += 1
	# trees and mushrooms across the plains, by sector so every area gets some
	for sx in HALF / SECTOR:
		for sz in VoxelWorld.SZ / SECTOR:
			for i in 2:
				var p := _sector_spot(rng, sx, sz, 1)
				if _near_base(p.x, p.y, 15.0):
					continue
				if rng.randf() < 0.3:
					_mushroom(world, rng, p.x, p.y)
				else:
					_tree(world, rng, p.x, p.y)
	# stone boulders: early stone without digging deep
	for i in 10:
		var bx := rng.randi_range(4, HALF - 4)
		var bz := rng.randi_range(4, VoxelWorld.SZ - 5)
		if _near_base(bx, bz, 14.0):
			continue
		var by := world.surface_y(bx, bz)
		if world.get_block(bx, by - 1, bz) != Blocks.GRASS:
			continue
		for dx in range(-1, 2):
			for dy in range(0, 2):
				for dz in range(-1, 2):
					if absi(dx) + dy + absi(dz) <= 2 and world.get_block(bx + dx, by + dy, bz + dz) == Blocks.AIR:
						world.set_raw(bx + dx, by + dy, bz + dz, Blocks.STONE)
	# a pond near home
	for i in 20:
		var px := rng.randi_range(18, 34)
		var pz := rng.randi_range(18, 34)
		if _near_base(px, pz, 14.0) or world.get_block(px, world.surface_y(px, pz) - 1, pz) != Blocks.GRASS:
			continue
		var py := world.surface_y(px, pz) - 1
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if absi(dx) + absi(dz) > 3:
					continue
				for y in range(py - 1, py + 4):
					world.set_raw(px + dx, y, pz + dz, Blocks.WATER if y <= py else Blocks.AIR)
				world.set_raw(px + dx, py - 2, pz + dz, Blocks.DIRT)
		break
	# a visible "this is cheese" teaser on a plinth just outside the base
	var t := approach_point(0) + Vector3(3, 0, -2)
	var ty := world.surface_y(int(t.x), int(t.z))
	world.set_raw(int(t.x), ty, int(t.z), Blocks.BRICK)
	world.set_raw(int(t.x), ty + 1, int(t.z), Blocks.CHEESE)


static func _base(world: VoxelWorld) -> void:
	var a := BASE_MIN
	var b := BASE_MIN + BASE_SIZE - 1
	for x in range(a, b + 1):
		for z in range(a, b + 1):
			for y in range(GROUND - 4, GROUND - 1):
				if world.get_block(x, y, z) == Blocks.AIR or world.get_block(x, y, z) == Blocks.WATER:
					world.set_raw(x, y, z, Blocks.DIRT)    # solid ground under the platform
			world.set_raw(x, GROUND - 1, z, Blocks.BASE_BLUE)
			for y in range(GROUND, GROUND + 6):
				world.set_raw(x, y, z, Blocks.AIR)
			if x == a or x == b or z == a or z == b:
				world.set_raw(x, GROUND + 4, z, Blocks.BASE_BLUE)
	for cx: int in [a, b]:
		for cz: int in [a, b]:
			for y in range(GROUND, GROUND + 4):
				world.set_raw(cx, y, cz, Blocks.BASE_BLUE)


static func _rotate_copy(world: VoxelWorld) -> void:
	## Replace the x >= HALF half with team 0's half turned 180 degrees, then
	## give the copied team-coloured and directional blocks to the other side.
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var src := world.data
	var out := PackedByteArray()
	out.resize(src.size())
	for y in VoxelWorld.SY:
		for z in sz:
			var row := y * sx * sz + z * sx
			var turned := y * sx * sz + (sz - 1 - z) * sx
			for x in HALF:
				var id := src[row + x]
				out[row + x] = id
				out[turned + sx - 1 - x] = Blocks.rotate180(id)
	world.data = out
	var n := world.points_of_interest.size()
	for i in n:
		world.points_of_interest.append(rot_point(world.points_of_interest[i]))
	# carved blocks (an arena's microvoxel props) turn round with the rest:
	# the block goes to (127 - x, y, 127 - z) and each microvoxel inside it to
	# (6 - mx, my, 6 - mz); a carving left on a cell later passes rewrote is dropped
	var turned_micro := {}
	for c: Vector3i in world.micro:
		if c.x >= HALF:
			continue
		var id := world.get_block(c.x, c.y, c.z)
		if not micro_ok(id):
			continue
		turned_micro[c] = world.micro[c]
		turned_micro[Vector3i(sx - 1 - c.x, c.y, sz - 1 - c.z)] = rotate_mask(world.micro[c])
	world.micro = turned_micro


static func micro_ok(id: int) -> bool:
	## May a block of this material keep a carving mask?
	return Blocks.CHISELABLE.has(id) or Blocks.is_paint(id)


static func rotate_mask(mask: PackedByteArray) -> PackedByteArray:
	## A carving mask turned 180 degrees about the up axis: (mx, my, mz) ->
	## (6 - mx, my, 6 - mz).
	const M := Blocks.MICRO
	var out := PackedByteArray()
	out.resize(mask.size())
	for my in M:
		for mz in M:
			for mx in M:
				out[(M - 1 - mx) + M * ((M - 1 - mz) + M * my)] = mask[mx + M * (mz + M * my)]
	return out


static func _blob(world: VoxelWorld, c: Vector3i, size: int, id: int) -> void:
	for dx in size:
		for dy in size:
			for dz in size:
				var x := c.x + dx
				var y := c.y + dy
				var z := c.z + dz
				if x >= HALF or y < 1:
					continue
				var cur := world.get_block(x, y, z)
				if cur == Blocks.STONE or cur == Blocks.DIRT:
					world.set_raw(x, y, z, id)


static func _ruin(world: VoxelWorld, rng: RandomNumberGenerator, c: Vector3i, lab: bool) -> void:
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in 5:
				var x := c.x + dx
				var y := c.y + dy
				var z := c.z + dz
				if x >= HALF:
					continue
				var shell := absi(dx) == 2 or absi(dz) == 2 or dy == 0 or dy == 4
				var id := Blocks.AIR
				if shell:
					id = Blocks.BRICK
					if lab:
						id = Blocks.SCRAP if (dx + dz + dy) % 3 == 0 else Blocks.WOOD
					if dy > 0 and rng.randf() < 0.14:
						id = Blocks.AIR if dy < 4 else Blocks.DIRT
				world.set_raw(x, y, z, id)
	var spots := [Vector3i(-1, 1, -1), Vector3i(1, 1, 1), Vector3i(1, 1, -1), Vector3i(-1, 1, 1)]
	var count := 2 if lab else rng.randi_range(2, 3)
	for i in count:
		var s: Vector3i = spots[i]
		world.set_raw(c.x + s.x, c.y + s.y, c.z + s.z, Blocks.CHEESE)
	world.set_raw(c.x, c.y + 1, c.z, Blocks.TNT if lab else Blocks.GLOW)
	if lab:
		world.set_raw(c.x - 1, c.y + 1, c.z, Blocks.CONV_XP)   # (thin belts lying on the lab's floor)
		world.set_raw(c.x + 1, c.y + 1, c.z, Blocks.CONV_XN)


static func _house(world: VoxelWorld, cx: int, cz: int) -> void:
	var gy := world.surface_y(cx, cz)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for y in range(gy - 3, gy):
				if world.get_block(cx + dx, y, cz + dz) == Blocks.AIR:
					world.set_raw(cx + dx, y, cz + dz, Blocks.DIRT)
			world.set_raw(cx + dx, gy - 1, cz + dz, Blocks.WOOD)
			for dy in 5:
				var wall := absi(dx) == 2 or absi(dz) == 2
				var id := Blocks.AIR
				if dy == 3:
					id = Blocks.WOOD
				elif dy == 4:
					id = Blocks.SHROOM_CAP if (absi(dx) < 2 and absi(dz) < 2) else Blocks.AIR
				elif wall:
					id = Blocks.WOOD
				world.set_raw(cx + dx, gy + dy, cz + dz, id)
	world.set_raw(cx + 2, gy, cz, Blocks.AIR)       # door
	world.set_raw(cx + 2, gy + 1, cz, Blocks.AIR)
	world.set_raw(cx - 2, gy + 1, cz, Blocks.ICE)   # window
	world.set_raw(cx - 1, gy, cz - 1, Blocks.SCRAP) # a little starter scrap


static func _tree(world: VoxelWorld, rng: RandomNumberGenerator, x: int, z: int) -> void:
	var gy := world.surface_y(x, z)
	if world.get_block(x, gy - 1, z) != Blocks.GRASS or x + 1 >= HALF:
		return
	var h := rng.randi_range(3, 5)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for dy in 2:
				world.set_raw(x + dx, gy + h - 1 + dy, z + dz, Blocks.LEAVES)
	world.set_raw(x, gy + h + 1, z, Blocks.LEAVES)
	for y in h:
		world.set_raw(x, gy + y, z, Blocks.WOOD)


static func _mushroom(world: VoxelWorld, rng: RandomNumberGenerator, x: int, z: int) -> void:
	var gy := world.surface_y(x, z)
	if world.get_block(x, gy - 1, z) != Blocks.GRASS or x + 1 >= HALF:
		return
	var h := rng.randi_range(2, 4)
	for y in h:
		world.set_raw(x, gy + y, z, Blocks.SHROOM_STEM)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			world.set_raw(x + dx, gy + h, z + dz, Blocks.SHROOM_CAP)
	world.set_raw(x, gy + h + 1, z, Blocks.SHROOM_CAP)
