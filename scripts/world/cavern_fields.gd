class_name CavernFields
## The Cavern Fields: the Mechanical Menagerie's own map (settings "mm_map":
## "cavern", the default for that mode). A wide, open, gently rolling
## battlefield with the colony in the near corner, ringed on its far sides by
## a ridge of cliffs. Six great cave mouths open in the ridge; deep inside
## each is a chamber, lit red by lava, where the automatons' nests hide.
## Tunnels run from the chambers under the field and break out in sinkholes,
## so the machines can come up anywhere. Dirt paths lead from the colony to
## each cave; ruins with scrap and cheese and the odd watchtower are
## scattered across the field, with more cheese and scrap underground.
##
## Same 128 x 64 x 128 world as every other map. Deterministic per seed.

const RIDGE_AT := 92.0        # distance from the colony where the cliffs rise
const RIDGE_H := 13           # how high the ridge stands above the field
const CAVES := 6
const MOUTH_W := 4.0          # half-width of a cave mouth
const MOUTH_H := 6.0          # its height
const FIELD_RUINS := 9
const TOWERS := 6
const CHEESE_UNDER := 34      # cheese buried under the field
const G := MapGenerator.GROUND


static func colony() -> Vector3:
	return MapGenerator.base_center(0)


static func generate(world: VoxelWorld, map_seed: int) -> Array[Vector3i]:
	## Build the map. Returns the nest slots, deep in the caves (the first
	## nests go there; later ones fill the rest).
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed * 31 + 5
	world.data.fill(Blocks.AIR)
	world.micro.clear()
	world.gates.clear()
	world.points_of_interest.clear()
	var hills := FastNoiseLite.new()
	hills.seed = map_seed
	hills.frequency = 0.035
	var crag := FastNoiseLite.new()
	crag.seed = map_seed + 9
	crag.frequency = 0.09
	var home := colony()
	var heights := PackedInt32Array()
	heights.resize(VoxelWorld.SX * VoxelWorld.SZ)
	# the land: a flat field that rises into a ridge of cliffs on the far sides
	for x in VoxelWorld.SX:
		for z in VoxelWorld.SZ:
			var d := Vector2(x - home.x, z - home.z).length()
			var h := float(G) + hills.get_noise_2d(x, z) * 1.6
			if d < 24.0:
				h = lerpf(float(G), h, clampf((d - 16.0) / 8.0, 0.0, 1.0))   # level round the colony
			var rise := clampf((d - RIDGE_AT) / 6.0, 0.0, 1.0)
			h += rise * (RIDGE_H + crag.get_noise_2d(x, z) * 4.0)
			# the island's edge: the outermost columns drop away to the sea
			var edge := mini(mini(x, z), mini(VoxelWorld.SX - 1 - x, VoxelWorld.SZ - 1 - z))
			if edge < 2:
				h = float(G) - 6.0
			var top := clampi(roundi(h), 4, VoxelWorld.SY - 6)
			heights[x + VoxelWorld.SX * z] = top
			for y in top:
				var id := Blocks.STONE
				if y == 0:
					id = Blocks.BEDROCK
				elif y >= top - 1:
					id = Blocks.GRASS if rise < 0.5 else (Blocks.GRASS if crag.get_noise_2d(x * 2, z * 2) > 0.1 else Blocks.STONE)
				elif y >= top - 4 and rise < 0.9:
					id = Blocks.DIRT
				world.set_raw(x, y, z, id)
	# scrap seams and buried cheese under the field
	for i in 26:
		var c := _field_spot(rng, home, 26.0, RIDGE_AT - 6.0)
		var y := rng.randi_range(6, G - 6)
		MapGenerator._blob(world, Vector3i(c.x, y, c.y), rng.randi_range(2, 4), Blocks.SCRAP)
	for i in CHEESE_UNDER:
		var c := _field_spot(rng, home, 20.0, RIDGE_AT - 4.0)
		world.set_raw(c.x, rng.randi_range(8, G - 4), c.y, Blocks.CHEESE)
	for i in 10:
		var c := _field_spot(rng, home, 26.0, RIDGE_AT)
		MapGenerator._blob(world, Vector3i(c.x, rng.randi_range(4, 14), c.y), 3, Blocks.OBSIDIAN)
	# the caves: mouths spread round the arc facing the colony
	var slots: Array[Vector3i] = []
	for k in CAVES:
		var ang := deg_to_rad(lerpf(8.0, 82.0, (float(k) + 0.5) / CAVES) + rng.randf_range(-4.0, 4.0))
		var dir := Vector2(cos(ang), sin(ang))
		slots.append_array(_cave(world, rng, home, dir, heights))
	# the colony, the paths out to the caves, ruins, watchtowers, trees
	MapGenerator._base(world)
	for k in CAVES:
		var ang := deg_to_rad(lerpf(8.0, 82.0, (float(k) + 0.5) / CAVES))
		_path(world, home, Vector2(cos(ang), sin(ang)), heights)
	for i in FIELD_RUINS:
		var c := _field_spot(rng, home, 28.0, RIDGE_AT - 10.0)
		_ruin(world, rng, Vector3i(c.x, world.surface_y(c.x, c.y), c.y))
	for i in TOWERS:
		var c := _field_spot(rng, home, 22.0, RIDGE_AT - 8.0)
		_tower(world, Vector3i(c.x, world.surface_y(c.x, c.y), c.y))
	for i in 18:
		var c := _field_spot(rng, home, 26.0, RIDGE_AT - 4.0)
		_tree(world, rng, c.x, c.y)
	MapGenerator._seal_liquids(world)
	world.reindex()
	return slots


static func _field_spot(rng: RandomNumberGenerator, home: Vector3, near: float, far: float) -> Vector2i:
	for attempt in 60:
		var x := rng.randi_range(4, VoxelWorld.SX - 5)
		var z := rng.randi_range(4, VoxelWorld.SZ - 5)
		var d := Vector2(x - home.x, z - home.z).length()
		if d >= near and d <= far:
			return Vector2i(x, z)
	return Vector2i(int(home.x) + 30, int(home.z) + 30)


static func _cave(world: VoxelWorld, rng: RandomNumberGenerator, home: Vector3, dir: Vector2, _heights: PackedInt32Array) -> Array[Vector3i]:
	## A cave: a tall arched mouth in the ridge, a passage running back into
	## it, and a chamber at the end with a lava pool and the nest slots. A
	## tunnel then dives from the chamber under the field and comes up in a
	## sinkhole partway to the colony.
	var floor_y := G
	var start := RIDGE_AT - 8.0
	var depth := rng.randf_range(20.0, 26.0)
	var p := Vector2(home.x, home.z)
	# the passage: an arch, a little wider at the mouth
	var t := start
	while t < RIDGE_AT + depth:
		var c := p + dir * t
		var w := MOUTH_W * (1.25 if t < RIDGE_AT + 2.0 else 1.0)
		_arch(world, Vector3(c.x, floor_y, c.y), dir, w, MOUTH_H)
		t += 0.7
	# the chamber
	var end := p + dir * (RIDGE_AT + depth)
	var room := Vector3(end.x, floor_y, end.y)
	_dome(world, room, 7.5, 7.0)
	# a lava pool at the back (the red glow), set below the floor
	var back := room + Vector3(dir.x, 0, dir.y) * 4.5
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				var lx := int(back.x) + dx
				var lz := int(back.z) + dz
				world.set_raw(lx, floor_y - 1, lz, Blocks.LAVA)
				world.set_raw(lx, floor_y - 2, lz, Blocks.STONE)
	# a pocket of cheese and scrap in each chamber: worth the trip by day
	for i in 2:
		var s := room + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		world.set_raw(int(s.x), floor_y, int(s.z), Blocks.CHEESE if i == 0 else Blocks.SCRAP)
	# the nest slots: on the chamber floor, to either side
	var side := Vector2(-dir.y, dir.x)
	var out: Array[Vector3i] = []
	for o: float in [0.0, 3.5, -3.5]:
		var s := room + Vector3(side.x, 0, side.y) * o + Vector3(dir.x, 0, dir.y) * 1.5
		out.append(Vector3i(int(s.x), floor_y, int(s.z)))
	# the deep tunnel: down under the field, back up in a sinkhole
	var hole := p + dir * rng.randf_range(48.0, 66.0) + side * rng.randf_range(-10.0, 10.0)
	var a := room + Vector3(0, -1, 0)
	var mid := Vector3(lerpf(room.x, hole.x, 0.5), floor_y - 9, lerpf(room.z, hole.y, 0.5))
	var b := Vector3(hole.x, float(world.surface_y(int(hole.x), int(hole.y))) + 1.0, hole.y)
	_tube(world, a, mid, 2.2)
	_tube(world, mid, b, 2.2)
	world.points_of_interest.append(Vector3(hole.x, G, hole.y))
	return out


static func _arch(world: VoxelWorld, c: Vector3, dir: Vector2, half_w: float, h: float) -> void:
	## Carve one slice of an arched passage across `dir`.
	var side := Vector2(-dir.y, dir.x)
	var w := ceili(half_w)
	for o in range(-w, w + 1):
		var col := Vector2(c.x, c.z) + side * float(o)
		var top := h * sqrt(maxf(0.0, 1.0 - pow(float(o) / (half_w + 0.5), 2.0)))
		for dy in range(0, ceili(top)):
			_air(world, int(col.x), int(c.y) + dy, int(col.y))
		# a level floor of trodden dirt
		var fx := int(col.x)
		var fz := int(col.y)
		if VoxelWorld.in_bounds(Vector3i(fx, int(c.y) - 1, fz)) and Blocks.SOLID[world.get_block(fx, int(c.y) - 1, fz)] == 0:
			world.set_raw(fx, int(c.y) - 1, fz, Blocks.DIRT)


static func _dome(world: VoxelWorld, c: Vector3, r: float, h: float) -> void:
	var ir := ceili(r)
	for dx in range(-ir, ir + 1):
		for dz in range(-ir, ir + 1):
			var d := Vector2(dx, dz).length()
			if d > r:
				continue
			var top := h * sqrt(maxf(0.0, 1.0 - pow(d / r, 2.0)))
			for dy in range(0, ceili(top)):
				_air(world, int(c.x) + dx, int(c.y) + dy, int(c.z) + dz)


static func _tube(world: VoxelWorld, a: Vector3, b: Vector3, r: float) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 0.8))
	for i in n + 1:
		var c := a.lerp(b, float(i) / n)
		var ir := ceili(r)
		for dx in range(-ir, ir + 1):
			for dy in range(-ir, ir + 1):
				for dz in range(-ir, ir + 1):
					if Vector3(dx, dy * 1.2, dz).length() <= r:
						_air(world, int(c.x) + dx, int(c.y) + dy, int(c.z) + dz)


static func _air(world: VoxelWorld, x: int, y: int, z: int) -> void:
	if y < 2 or not VoxelWorld.in_bounds(Vector3i(x, y, z)):
		return
	var id := world.get_block(x, y, z)
	if id == Blocks.BEDROCK or Blocks.is_team_block(id) or id == Blocks.BASE_BLUE:
		return
	world.set_raw(x, y, z, Blocks.AIR)


static func _path(world: VoxelWorld, home: Vector3, dir: Vector2, _heights: PackedInt32Array) -> void:
	## A trodden dirt path from the colony toward a cave mouth.
	var t := 13.0
	while t < RIDGE_AT - 6.0:
		var c := Vector2(home.x, home.z) + dir * t + Vector2(-dir.y, dir.x) * sin(t * 0.08) * 3.0
		for o in [-1, 0, 1]:
			var x := int(c.x + -dir.y * o)
			var z := int(c.y + dir.x * o)
			var y := world.surface_y(x, z) - 1
			if y > 0 and world.get_block(x, y, z) == Blocks.GRASS:
				world.set_raw(x, y, z, Blocks.DIRT)
		t += 0.8


static func _ruin(world: VoxelWorld, rng: RandomNumberGenerator, c: Vector3i) -> void:
	## Broken brick walls round a scrap heap, a cheese or two inside: cover and loot.
	var w := rng.randi_range(2, 3)
	for dx in range(-w, w + 1):
		for dz in range(-w, w + 1):
			var wall := absi(dx) == w or absi(dz) == w
			if not wall:
				continue
			var tall := rng.randi_range(0, 3)
			for dy in tall:
				world.set_raw(c.x + dx, c.y + dy, c.z + dz, Blocks.BRICK)
	world.set_raw(c.x, c.y, c.z, Blocks.SCRAP)
	world.set_raw(c.x + 1, c.y, c.z, Blocks.SCRAP)
	world.set_raw(c.x, c.y + 1, c.z, Blocks.SCRAP)
	world.set_raw(c.x - 1, c.y, c.z + 1, Blocks.CHEESE)
	world.points_of_interest.append(Vector3(c))


static func _tower(world: VoxelWorld, c: Vector3i) -> void:
	## A wooden watchtower: four posts, a platform, a lamp on top.
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			for dy in 6:
				world.set_raw(c.x + dx, c.y + dy, c.z + dz, Blocks.WOOD)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			world.set_raw(c.x + dx, c.y + 6, c.z + dz, Blocks.WOOD)
	world.set_raw(c.x, c.y + 7, c.z, Blocks.GLOW)
	for dy in 6:
		world.set_raw(c.x, c.y + dy, c.z - 1, Blocks.LADDER)


static func _tree(world: VoxelWorld, rng: RandomNumberGenerator, x: int, z: int) -> void:
	var gy := world.surface_y(x, z)
	if world.get_block(x, gy - 1, z) != Blocks.GRASS:
		return
	var h := rng.randi_range(3, 5)
	for y in h:
		world.set_raw(x, gy + y, z, Blocks.WOOD)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for dy in 2:
				world.set_raw(x + dx, gy + h - 1 + dy, z + dz, Blocks.LEAVES)
	world.set_raw(x, gy + h + 1, z, Blocks.LEAVES)
