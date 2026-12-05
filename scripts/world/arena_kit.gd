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
