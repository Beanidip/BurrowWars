class_name ArenaKit
extends RefCounted
## The toolkit the themed arenas are built with (scripts/world/arenas/*.gd),
## and the build pipeline they share (Arenas.generate).
##
## Scale: a rat is one block tall (about 5 cm), so a couch seat is ~8 blocks
## up with 3 blocks of crawl space under it, a kitchen counter ~18 blocks.
##
## Fairness: like the generated island, an arena builds only team 0's half
## (x < HALF, the whole z range) and Arenas.generate turns it 180 degrees onto
## the other half. Both teams get identical terrain, resources, hazards and
## routes; anything that crosses the middle (a coffee table, the volcano) is
## built as its x < HALF part and completed by the copy. While building, writes
## to x >= HALF are ignored.
##
## Shuffling: `rng` is seeded from the match seed. Each arena keeps its base
## sites, landmarks and main routes fixed and only lets the rng choose among
## handpicked spots (tunnel openings, deposits, clutter, small points of
## interest), so a map stays recognisable from match to match.

const SX := VoxelWorld.SX
const SY := VoxelWorld.SY
const SZ := VoxelWorld.SZ
const HALF := MapGenerator.HALF
const F := MapGenerator.GROUND          # the walking level of the bases (their platform is F - 1)

# palette paint blocks (Blocks.PAINT_0 + index), by name
const RED := 0
const ORANGE := 1
const YELLOW := 2
const LIME := 3
const GREEN := 4
const TEAL := 5
const SKY := 6
const BLUE := 7
const PURPLE := 8
const PINK := 9
const WHITE := 10
const CHARCOAL := 11
const LGREY := 12
const GREY := 13
const DGREY := 14
const BLACK := 15
const MAROON := 16
const CORAL := 17
const PEACH := 18
const GOLD := 19
const OLIVE := 20
const MINT := 21
const NAVY := 22
const LAVENDER := 23
const MAGENTA := 24
const BROWN := 25
const GLASS := 26
const SMOKE_GLASS := 27
const GREEN_GLASS := 31
const CYAN_GLASS := 32

var w: VoxelWorld
var rng := RandomNumberGenerator.new()
var half_only := true


static func paint(i: int) -> int:
	return Blocks.PAINT_0 + i


# ---------------------------------------------------------------- to override

func build() -> void:
	## Team 0's half: everything at x < HALF (the copy makes the rest).
	pass


func extra_resources() -> Array[int]:
	## Block ids (besides dirt and stone) the cheese top-up may turn into cheese.
	return []


# ---------------------------------------------------------------- writing

func put(x: int, y: int, z: int, id: int) -> void:
	if half_only and x >= HALF:
		return
	w.set_raw(x, y, z, id)


func at(x: int, y: int, z: int) -> int:
	return w.get_block(x, y, z)


func box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	## Fill the box between two corners (inclusive).
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), mini(maxi(x0, x1), SX - 1 if not half_only else HALF - 1) + 1):
				w.set_raw(x, y, z, id)


func box_if(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int, only: Array) -> void:
	## Like box(), but only over the listed block ids.
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), maxi(x0, x1) + 1):
				if only.has(at(x, y, z)):
					put(x, y, z, id)


func shell(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int, inside := Blocks.AIR) -> void:
	## A hollow box: walls, floor and lid of `id`, `inside` within (-1: leave it).
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var edge := x == x0 or x == x1 or y == y0 or y == y1 or z == z0 or z == z1
				if edge:
					put(x, y, z, id)
				elif inside >= 0:
					put(x, y, z, inside)


func cyl(cx: float, cz: float, r: float, y0: int, y1: int, id: int) -> void:
	## A solid upright cylinder.
	for y in range(y0, y1 + 1):
		for z in range(floori(cz - r), ceili(cz + r) + 1):
			for x in range(floori(cx - r), ceili(cx + r) + 1):
				if Vector2(x + 0.5 - cx, z + 0.5 - cz).length() <= r:
					put(x, y, z, id)


func tube(cx: float, cz: float, r_out: float, r_in: float, y0: int, y1: int, id: int, inside := Blocks.AIR) -> void:
	## An upright hollow cylinder: a wall between r_in and r_out.
	for y in range(y0, y1 + 1):
		for z in range(floori(cz - r_out), ceili(cz + r_out) + 1):
			for x in range(floori(cx - r_out), ceili(cx + r_out) + 1):
				var d := Vector2(x + 0.5 - cx, z + 0.5 - cz).length()
				if d <= r_out:
					if d > r_in:
						put(x, y, z, id)
					elif inside >= 0:
						put(x, y, z, inside)


func hcyl(axis: String, a0: int, a1: int, c1: float, c2: float, r: float, id: int, hollow_r := -1.0) -> void:
	## A lying cylinder along x ("x": c1 = y, c2 = z) or z ("z": c1 = y, c2 = x),
	## optionally hollow inside hollow_r (a pipe, a can, a log).
	for t in range(mini(a0, a1), maxi(a0, a1) + 1):
		for u in range(floori(c1 - r), ceili(c1 + r) + 1):
			for v in range(floori(c2 - r), ceili(c2 + r) + 1):
				var dd := Vector2(u + 0.5 - c1, v + 0.5 - c2).length()
				if dd > r:
					continue
				var id2 := id if dd > hollow_r else Blocks.AIR
				if axis == "x":
					put(t, u, v, id2)
				else:
					put(v, u, t, id2)


func ball(cx: float, cy: float, cz: float, r: float, id: int, ys := 1.0, only: Array = []) -> void:
	## A sphere (ys squashes it up and down), optionally only over some ids.
	var ry := r * ys
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for z in range(floori(cz - r), ceili(cz + r) + 1):
			for x in range(floori(cx - r), ceili(cx + r) + 1):
				var v := Vector3((x + 0.5 - cx) / r, (y + 0.5 - cy) / ry, (z + 0.5 - cz) / r)
				if v.length() <= 1.0 and y >= 1:
					if only.is_empty() or only.has(at(x, y, z)):
						put(x, y, z, id)


func dome(cx: float, y0: int, cz: float, r: float, h: float, id: int) -> void:
	## The top half of a squashed sphere, sitting on y0 (a mushroom cap, a mound).
	for y in range(y0, y0 + ceili(h) + 1):
		for z in range(floori(cz - r), ceili(cz + r) + 1):
			for x in range(floori(cx - r), ceili(cx + r) + 1):
				var v := Vector3((x + 0.5 - cx) / r, (y + 0.5 - y0) / maxf(h, 0.5), (z + 0.5 - cz) / r)
				if v.length() <= 1.0:
					put(x, y, z, id)


func tunnel(a: Vector3, b: Vector3, r: float, id := Blocks.AIR) -> void:
	## Carve a capsule from a to b (never the bedrock floor at y = 0).
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3.ONE * (r + 1)
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3.ONE * (r + 1)
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	for y in range(maxi(1, floori(lo.y)), mini(SY - 1, ceili(hi.y)) + 1):
		for z in range(floori(lo.z), ceili(hi.z) + 1):
			for x in range(floori(lo.x), ceili(hi.x) + 1):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5)
				var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
				if p.distance_to(a + ab * t) <= r and at(x, y, z) != Blocks.BEDROCK:
					put(x, y, z, id)


func walk_tunnel(a: Vector3, b: Vector3, h := 2, half_w := 1) -> void:
	## A flat-floored passage a rat can walk (and carry cheese) along: h tall,
	## 2 * half_w + 1 wide, stepping at most one block at a time.
	var steps := ceili(maxf(absf(b.x - a.x), absf(b.z - a.z)))
	steps = maxi(steps, ceili(absf(b.y - a.y)) * 2)
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1))
		var fy := floori(p.y)
		for dz in range(-half_w, half_w + 1):
			for dx in range(-half_w, half_w + 1):
				for dy in h:
					var c := Vector3i(floori(p.x) + dx, fy + dy, floori(p.z) + dz)
					if at(c.x, c.y, c.z) != Blocks.BEDROCK:
						put(c.x, c.y, c.z, Blocks.AIR)


func stairs(x: int, y: int, z: int, dx: int, dz: int, steps: int, width: int, id: int, base_y := -1) -> void:
	## A staircase climbing one block per step along (dx, dz), `width` wide,
	## filled down to base_y (default: just the step itself and one under it).
	for i in steps:
		var sx := x + dx * i
		var sz := z + dz * i
		var top := y + i
		for k in width:
			var wx := sx + (k if dz != 0 else 0)
			var wz := sz + (k if dx != 0 else 0)
			for yy in range(base_y if base_y >= 0 else top - 1, top + 1):
				put(wx, yy, wz, id)
			put(wx, top + 1, wz, Blocks.AIR)
			put(wx, top + 2, wz, Blocks.AIR)


func ladder(x: int, z: int, y0: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		put(x, y, z, Blocks.LADDER)


func deposit(cx: int, cy: int, cz: int, size: int, id: int, into: Array = [Blocks.DIRT, Blocks.STONE]) -> void:
	## A small blob of a resource set into the ground.
	for dx in size:
		for dy in size:
			for dz in size:
				var x := cx + dx
				var y := cy + dy
				var z := cz + dz
				if y >= 1 and into.has(at(x, y, z)) and (dx + dy + dz) % 3 != 2:
					put(x, y, z, id)


func pick(arr: Array) -> Variant:
	return arr[rng.randi() % arr.size()]


func pick_n(arr: Array, n: int) -> Array:
	## n different entries, shuffled with the match's rng.
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a.slice(0, mini(n, a.size()))


func poi(x: float, y: float, z: float) -> void:
	## A point of interest (bots like to explore these).
	if x < HALF:
		w.points_of_interest.append(Vector3(x, y, z))


# ---------------------------------------------------------------- common pieces

func ground(top_y: int, top_id: int, fill_id: int, deep_id: int, deep_below := 16) -> void:
	## The half's ground: bedrock at the bottom, deep_id below deep_below,
	## fill_id above it and top_id as the top layer.
	for y in range(1, top_y + 1):
		var id := deep_id if y < deep_below else (top_id if y == top_y else fill_id)
		box(0, y, 0, HALF - 1, y, SZ - 1, id)


func base_pocket(floor_id: int, height := 10, size := 22) -> void:
	## The corner team 0's base stands in: level floor at F - 1 and open air
	## above it (Arenas.generate stamps the platform itself).
	box(1, F - 1, 1, size, F - 1, size, floor_id)
	box(1, F, 1, size, F + height, size, Blocks.AIR)
	box_if(1, F - 4, 1, size, F - 2, size, Blocks.DIRT, [Blocks.AIR])


func worms(count: int, y0: int, y1: int, r: float, region := Rect2i(2, 2, HALF - 4, SZ - 4)) -> void:
	## Wandering tunnels underground (a different set every match).
	for i in count:
		var p := Vector3(rng.randi_range(region.position.x, region.end.x), rng.randi_range(y0, y1), rng.randi_range(region.position.y, region.end.y))
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 0.25), rng.randf_range(-1, 1)).normalized()
		for s in rng.randi_range(6, 12):
			var q := p + dir * rng.randf_range(4.0, 7.0)
			q.y = clampf(q.y, y0, y1)
			q.x = clampf(q.x, 2, HALF + 2)
			q.z = clampf(q.z, 2, SZ - 3)
			tunnel(p, q, r)
			p = q
			dir = (dir + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.6, 0.6))).normalized()


func scatter(id: int, count: int, y0: int, y1: int, into: Array = [Blocks.DIRT, Blocks.STONE], size := 2, region := Rect2i(2, 2, HALF - 4, SZ - 4)) -> void:
	## Resource deposits spread over a region of the half (away from the base corner).
	var placed := 0
	var guard := 0
	while placed < count and guard < count * 40:
		guard += 1
		var x := rng.randi_range(region.position.x, region.end.x)
		var z := rng.randi_range(region.position.y, region.end.y)
		if x < 26 and z < 26:
			continue
		var y := rng.randi_range(y0, y1)
		if into.has(at(x, y, z)):
			deposit(x, y, z, size, id, into)
			placed += 1


func tree(x: int, y: int, z: int, h: int, r: float) -> void:
	## A broadleaf tree: a trunk with a ladder of vines up one side, a round crown.
	cyl(x + 0.5, z + 0.5, 1.2 if h > 10 else 0.6, y, y + h, Blocks.WOOD)
	ladder(x + 2 if h > 10 else x + 1, z, y, y + h - 1)
	ball(x + 0.5, y + h + r * 0.4, z + 0.5, r, Blocks.LEAVES, 0.7, [Blocks.AIR])


func pine(x: int, y: int, z: int, h: int) -> void:
	cyl(x + 0.5, z + 0.5, 0.6, y, y + h, Blocks.WOOD)
	ladder(x + 1, z, y, y + h - 4)
	for k in range(4, h + 2):
		var r := maxf(0.8, (h + 2 - k) * 0.38)
		for dz in range(-ceili(r), ceili(r) + 1):
			for dx in range(-ceili(r), ceili(r) + 1):
				if Vector2(dx, dz).length() <= r and at(x + dx, y + k, z + dz) == Blocks.AIR:
					put(x + dx, y + k, z + dz, Blocks.LEAVES)


func toadstool(x: int, y: int, z: int, h: int, r: float) -> void:
	## A small mushroom (solid stem, domed cap).
	cyl(x + 0.5, z + 0.5, maxf(0.6, r * 0.3), y, y + h - 1, Blocks.SHROOM_STEM)
	dome(x + 0.5, y + h, z + 0.5, r, maxf(1.0, r * 0.5), Blocks.SHROOM_CAP)


# ---------------------------------------------------------------- underground and riches (every arena)
# Run by Arenas.generate after build(): the same kind of caves as the
# generated map, worming through the solid ground under the floor, with
# ladder shafts down into them; the riches set into the cave walls where you
# can see them, in every 16 x 16 sector (a scrap vein, a cheese with a glow
# crystal by it, sometimes an obsidian seam); small mushrooms (break one for a
# burst of speed) up top and down below.

const CAVE_SYSTEMS := 9         # cave networks per half
const CAVE_DOORS := 3           # ladder shafts from the floor down into them
const SECTOR := 16

var cave_rooms: Array[Vector3] = []


func cave_top() -> int:
	## The highest a cave may reach (floors, crawlspaces and drains above stay whole).
	return F - 9


func cave_ground() -> Array:
	## What the caves may carve through, and the riches be set into.
	return [Blocks.DIRT, Blocks.STONE, Blocks.GRASS] + extra_resources()


func cave_links() -> Array:
	## Points on the arena's own tunnels to dig a tunnel from to the nearest
	## cave room (for arenas with too little open floor for shafts).
	return []


func underground() -> void:
	_caves()
	_cave_doors()
	_riches()
	small_mushrooms(8, F - 2, F + 2)
	small_mushrooms(6, 3, cave_top())


func _far_from_base(x: float, z: float, r: float) -> bool:
	var b := MapGenerator.base_center(0)
	return Vector2(x + 0.5 - b.x, z + 0.5 - b.z).length() >= r


func _caves() -> void:
	## Cave networks: a room somewhere in the deep sending two or three tunnels
	## off, which wander, rise and fall a little and fork.
	var ground := cave_ground()
	var jobs: Array = []
	var tries := 0
	while cave_rooms.size() < CAVE_SYSTEMS and tries < 400:
		tries += 1
		var c := Vector3(rng.randf_range(6, HALF - 3), rng.randf_range(6, cave_top() - 3), rng.randf_range(6, SZ - 6))
		if not _far_from_base(c.x, c.z, 28.0) or not ground.has(at(floori(c.x), floori(c.y), floori(c.z))):
			continue
		var apart := true
		for o: Vector3 in cave_rooms:
			apart = apart and o.distance_to(c) >= 16.0
		if not apart:
			continue
		cave_rooms.append(c)
		_hollow(c, rng.randf_range(3.2, 4.6), rng.randf_range(2.2, 2.8), ground)
		var yaw := rng.randf() * TAU
		var arms := rng.randi_range(2, 3)
		for b in arms:
			jobs.append([c, yaw + b * TAU / arms + rng.randf_range(-0.5, 0.5), rng.randi_range(40, 75), rng.randf_range(0.8, 1.5), 0])
	while not jobs.is_empty():
		var j: Array = jobs.pop_back()
		_cave_worm(j[0], j[1], j[2], j[3], j[4], jobs, ground)


func _cave_worm(pos: Vector3, yaw: float, steps: int, width: float, forks: int, jobs: Array, ground: Array) -> void:
	var yaw_v := 0.0
	var rise := 0.0
	var fork_at := rng.randi_range(steps / 4, steps * 3 / 4) if forks < 2 and rng.randf() < 0.6 else -1
	for i in steps:
		var r := 1.4 + sin(PI * float(i) / float(steps)) * width
		pos += Vector3(cos(yaw), rise, sin(yaw))
		yaw_v = yaw_v * 0.75 + (rng.randf() - rng.randf()) * rng.randf() * 4.0
		yaw += yaw_v * 0.1
		rise = clampf(rise * 0.8 + rng.randf_range(-0.12, 0.12), -0.35, 0.35)
		if pos.y > cave_top() - 1.5:
			rise = -0.3
		elif pos.y < 4.5:
			rise = 0.3
		if pos.x < 1.0 or pos.x > HALF + 3.0 or pos.z < 2.0 or pos.z > SZ - 3.0:
			return
		if i == fork_at:
			for side: float in [-1.0, 1.0]:
				jobs.append([pos, yaw + side * (PI * 0.5 + rng.randf_range(-0.3, 0.3)), steps - i, width * rng.randf_range(0.6, 1.0), forks + 1])
			return
		_hollow(pos, r, maxf(1.1, r * 0.8), ground)


func _hollow(c: Vector3, r: float, ry: float, ground: Array) -> void:
	## Hollow out an ellipsoid of natural ground (never next to water; the
	## very bottom fills with lava, as in the generated map's depths).
	for x in range(floori(c.x - r), floori(c.x + r) + 1):
		if x < 1 or x >= HALF:
			continue
		for z in range(floori(c.z - r), floori(c.z + r) + 1):
			if z < 1 or z >= SZ - 1 or not _far_from_base(x, z, 22.0):
				continue
			for y in range(maxi(2, floori(c.y - ry)), mini(cave_top(), floori(c.y + ry)) + 1):
				var dx := (x + 0.5 - c.x) / r
				var dy := (y + 0.5 - c.y) / ry
				var dz := (z + 0.5 - c.z) / r
				if dx * dx + dy * dy + dz * dz > 1.0 or not ground.has(at(x, y, z)) or _wet(x, y, z):
					continue
				put(x, y, z, Blocks.LAVA if y <= 3 else Blocks.AIR)


func _wet(x: int, y: int, z: int) -> bool:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, 2, 0), Vector3i(0, -1, 0)]:
		if at(x + d.x, y + d.y, z + d.z) == Blocks.WATER:
			return true
	return false


func _cave_doors() -> void:
	## Shafts from the walking floor down into the caves: a ladder down one
	## corner, a tunnel from the bottom to the nearest cave room, and a stone
	## rim with obsidian corners and a glow lamp round the top, so they're
	## easy to spot.
	if cave_rooms.is_empty():
		return
	for p: Vector3 in cave_links():
		var near := cave_rooms[0]
		for r: Vector3 in cave_rooms:
			if r.distance_to(p) < near.distance_to(p):
				near = r
		walk_tunnel(p, Vector3(near.x, floorf(near.y) - 2.0, near.z), 3, 1)
	var spots: Array[Vector3i] = []
	for z in range(5, SZ - 6, 3):
		for x in range(5, HALF - 5, 3):
			if _far_from_base(x, z, 30.0):
				var y := _door_floor(x, z)
				if y > 0:
					spots.append(Vector3i(x, y, z))
	var doors: Array[Vector3i] = []
	for s: Vector3i in pick_n(spots, spots.size()):
		if doors.size() >= CAVE_DOORS:
			break
		var apart := true
		for d: Vector3i in doors:
			apart = apart and Vector2(s.x - d.x, s.z - d.z).length() >= 26.0
		if not apart:
			continue
		var room := cave_rooms[0]
		for r: Vector3 in cave_rooms:
			if Vector2(r.x - s.x, r.z - s.z).length() < Vector2(room.x - s.x, room.z - s.z).length():
				room = r
		var bottom := clampi(floori(room.y) - 2, 4, s.y - 6)   # (level with the room's floor)
		box(s.x, bottom, s.z, s.x + 1, s.y - 1, s.z + 1, Blocks.AIR)
		walk_tunnel(Vector3(s.x + 0.5, bottom, s.z + 0.5), Vector3(room.x, bottom, room.z), 3, 1)
		ladder(s.x, s.z, bottom, s.y - 1)                      # (after the tunnel, which would cut its foot off)
		for dx in range(-1, 3):
			for dz in range(-1, 3):
				if (dx == -1 or dx == 2 or dz == -1 or dz == 2) and dx != -1:   # (the ladder's side stays open, to step off it)
					var corner := (dx == 2) and (dz == -1 or dz == 2)
					put(s.x + dx, s.y, s.z + dz, Blocks.OBSIDIAN if corner else Blocks.STONE)
		put(s.x + 2, s.y + 1, s.z + 2, Blocks.GLOW)
		put(s.x + 1, s.y - 1, s.z + 1, Blocks.AIR)
		put(s.x + 1, bottom - 1, s.z + 1, Blocks.GLOW)   # (a lamp in the shaft's floor)
		poi(s.x, s.y, s.z)
		doors.append(s)


func _door_floor(x: int, z: int) -> int:
	## The walking-floor height for a 2 x 2 shaft at (x, z) with room round it
	## (open 4 x 4 above a solid floor, nothing wet below), or -1.
	for y in range(F + 2, F - 9, -1):
		var ok := true
		for dx in range(-2, 4):
			for dz in range(-2, 4):
				var floor_id := at(x + dx, y - 1, z + dz)
				if Blocks.SOLID[floor_id] == 0 or floor_id == Blocks.BASE_BLUE or floor_id == Blocks.BASE_RED or floor_id == Blocks.WALL_SPRING \
						or at(x + dx, y, z + dz) != Blocks.AIR or at(x + dx, y + 1, z + dz) != Blocks.AIR or at(x + dx, y + 2, z + dz) != Blocks.AIR:
					ok = false
					break
			if not ok:
				break
		if not ok:
			continue
		for dy in range(1, 8):
			for dx in range(-1, 3):
				for dz in range(-1, 3):
					var id := at(x + dx, y - dy, z + dz)
					if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.LADDER:
						return -1
		return y
	return -1


func _riches() -> void:
	## In every sector away from the base: a scrap vein in a cave wall, a
	## cheese in a cave wall with a glow crystal over it, and in half of them
	## a seam of obsidian - all where they show.
	var ground := cave_ground()
	for sx in HALF / SECTOR:
		for sz in SZ / SECTOR:
			if not _far_from_base(sx * SECTOR + 8, sz * SECTOR + 8, 18.0):
				continue
			var vein := _wall_spot(sx, sz, ground)
			if vein.y > 0:
				deposit(vein.x, vein.y, vein.z, 2, Blocks.SCRAP, ground)
			var spot := _wall_spot(sx, sz, ground)
			if spot.y > 0:
				put(spot.x, spot.y, spot.z, Blocks.CHEESE)
				if ground.has(at(spot.x, spot.y + 1, spot.z)):
					put(spot.x, spot.y + 1, spot.z, Blocks.GLOW)
			if rng.randf() < 0.5:
				var seam := _wall_spot(sx, sz, ground)
				if seam.y > 0:
					deposit(seam.x, seam.y, seam.z, 3, Blocks.OBSIDIAN, ground)


func _wall_spot(sx: int, sz: int, ground: Array) -> Vector3i:
	## Natural ground in this sector, under the floor, with open cave beside it
	## (and no lava or water), or y = -1.
	for t in 60:
		var c := Vector3i(sx * SECTOR + rng.randi_range(1, SECTOR - 2), rng.randi_range(4, cave_top() + 1), sz * SECTOR + rng.randi_range(1, SECTOR - 2))
		if not ground.has(at(c.x, c.y, c.z)) or not _far_from_base(c.x, c.z, 20.0):
			continue
		var open := false
		var hot := false
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			var id := at(c.x + d.x, c.y + d.y, c.z + d.z)
			hot = hot or id == Blocks.LAVA or id == Blocks.WATER
			open = open or id == Blocks.AIR
		if open and not hot:
			return c
	return Vector3i(0, -1, 0)


func small_mushrooms(count: int, y0: int, y1: int) -> void:
	## Little mushrooms on open floor between y0 and y1: a stem one to three
	## high under a 3 x 3 cap. Only where there's room all round, so they
	## never block a way through.
	var placed := 0
	for t in count * 60:
		if placed >= count:
			return
		var x := rng.randi_range(3, HALF - 3)
		var z := rng.randi_range(3, SZ - 4)
		var y := rng.randi_range(y0, y1)
		if not _far_from_base(x, z, 16.0):
			continue
		var floor_id := at(x, y - 1, z)
		if Blocks.SOLID[floor_id] == 0 or floor_id == Blocks.BASE_BLUE or floor_id == Blocks.BASE_RED or floor_id == Blocks.WALL_SPRING:
			continue
		var h := rng.randi_range(1, 3)
		var room := true
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for dy in range(0, h + 3):
					if at(x + dx, y + dy, z + dz) != Blocks.AIR:
						room = false
		if not room:
			continue
		box(x, y, z, x, y + h - 1, z, Blocks.SHROOM_STEM)
		box(x - 1, y + h, z - 1, x + 1, y + h, z + 1, Blocks.SHROOM_CAP)
		put(x, y + h + 1, z, Blocks.SHROOM_CAP)
		placed += 1


func stash(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, mix: Dictionary, cheese := 0) -> void:
	## Fill a box with a jumble of `mix` (block id -> weight) and `cheese`
	## cheese: the contents of a TV, a mattress, a crate.
	jumble(x0, y0, z0, x1, y1, z1, [], mix, cheese)


func jumble(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, from: Array, mix: Dictionary, cheese := 0) -> void:
	## Turn the cells of the box that are `from` (empty: all of them) into a
	## jumble of `mix` (block id -> weight), then set `cheese` cheese among
	## them, where they show if possible.
	var total := 0
	for id: int in mix:
		total += int(mix[id])
	var cells: Array[Vector3i] = []
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), mini(maxi(x0, x1), HALF - 1) + 1):
				if not from.is_empty() and not from.has(at(x, y, z)):
					continue
				cells.append(Vector3i(x, y, z))
				var roll := rng.randi_range(1, total)
				for id: int in mix:
					roll -= int(mix[id])
					if roll <= 0:
						put(x, y, z, id)
						break
	var showing: Array[Vector3i] = []
	for c: Vector3i in cells:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]:
			if Blocks.SOLID[at(c.x + d.x, c.y + d.y, c.z + d.z)] == 0 or Blocks.is_glass(at(c.x + d.x, c.y + d.y, c.z + d.z)):
				showing.append(c)
				break
	var pool: Array = showing if showing.size() >= cheese else cells
	for c: Vector3i in pick_n(pool, mini(cheese, pool.size())):
		put(c.x, c.y, c.z, Blocks.CHEESE)


func clear_at(x: int, z: int, r: int, h: int, y := F) -> bool:
	## Open floor round (x, z): (2r + 1) squared of solid floor at y - 1 with
	## h of air over it.
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			if Blocks.SOLID[at(x + dx, y - 1, z + dz)] == 0:
				return false
			for dy in h:
				if at(x + dx, y + dy, z + dz) != Blocks.AIR:
					return false
	return true


func free_spot(cands: Array, r: int, h: int) -> Vector2i:
	## The first of the candidates (shuffled) with open floor round it, or (-1, -1).
	for p: Vector2i in pick_n(cands, cands.size()):
		if clear_at(p.x, p.y, r, h):
			return p
	return Vector2i(-1, -1)


func bin(x: int, z: int, size: int, y: int, wall: int, mix: Dictionary, cheese: int, lamp := true) -> void:
	## An open-top container, size x size and 2 high, heaped full of `mix`
	## with `cheese` cheese showing on top; a step up on the front and back,
	## a glow lamp on one corner so you can spot it from across the room.
	box_if(x, y - 4, z, x + size - 1, y - 1, z + size - 1, wall, [Blocks.AIR])   # (a foot where the floor dips)
	box(x, y, z, x + size - 1, y + 1, z + size - 1, wall)
	stash(x + 1, y, z + 1, x + size - 2, y + 1, z + size - 2, mix, cheese)
	for sz: int in [z - 1, z + size]:
		if at(x + size / 2, y, sz) == Blocks.AIR:
			put(x + size / 2, y, sz, wall)
	if lamp:
		put(x, y + 2, z, Blocks.GLOW)
	poi(x + size / 2, y + 2, z + size / 2)


func bin_somewhere(cands: Array, size: int, wall: int, mix: Dictionary, cheese: int, y := -1) -> bool:
	## A bin at the first of the candidate corners (shuffled) with room round
	## it, standing on the floor there (or at y). False if none had room.
	for p: Vector2i in pick_n(cands, cands.size()):
		var fy := y
		if fy < 0:
			fy = F + 4
			while fy > 2 and Blocks.SOLID[at(p.x + size / 2, fy - 1, p.y + size / 2)] == 0:
				fy -= 1
		if Blocks.SOLID[at(p.x + size / 2, fy - 1, p.y + size / 2)] == 0:
			continue
		var room := true
		for dx in range(-1, size + 1):
			for dz in range(-1, size + 1):
				for dy in range(1, 4):   # (a bump in the floor is fine: the bin goes over it)
					room = room and at(p.x + dx, fy + dy, p.y + dz) == Blocks.AIR
		if room:
			bin(p.x, p.y, size, fy, wall, mix, cheese)
			return true
	return false
