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
const RED_GLASS := 28
const YELLOW_GLASS := 30
const GREEN_GLASS := 31
const CYAN_GLASS := 32
const BLUE_GLASS := 33
const PURPLE_GLASS := 34
const PINK_GLASS := 35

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


# ---------------------------------------------------------------- microvoxel props

const PROPS_PER_HALF := 12        # stamped chisel-art props per half at most (each side gets the same)
var props: Array = []             # [prop id, origin Vector3i, size Vector3i] stamped in team 0's half


func stamp_microvoxel_prop(prop_id: String, origin: Vector3i, rotation_steps := 0, force := false) -> bool:
	## Stamp a prebuilt chisel-art prop (MicroProps) with its lowest corner at
	## `origin`, turned `rotation_steps` quarter turns: genuine carved blocks
	## (the material plus painted microvoxels), which the 180-degree copy turns
	## round with the rest (blocks to 127 - x, 127 - z; microvoxels to 6 - mx,
	## 6 - mz). False (and nothing written) when it would cross into the other
	## half, leave the world, or go past PROPS_PER_HALF (`force` skips the cap,
	## for the lobby gallery).
	if not MicroProps.has(prop_id):
		return false
	if not force and props.size() >= PROPS_PER_HALF:
		return false
	var size := MicroProps.size_of(prop_id, rotation_steps)
	var top := origin + size - Vector3i.ONE
	if origin.x < 0 or origin.y < 1 or origin.z < 0 or top.y >= SY - 1 or top.z >= SZ or (half_only and top.x >= HALF) or top.x >= SX:
		return false
	MicroProps.stamp(w, prop_id, origin, rotation_steps)
	props.append([prop_id, origin, size])
	return true


func prop_fits(prop_id: String, origin: Vector3i, rotation_steps := 0) -> bool:
	## Is the prop's box all air, inside team 0's half, on solid ground?
	var size := MicroProps.size_of(prop_id, rotation_steps)
	for y in size.y:
		for z in size.z:
			for x in size.x:
				if at(origin.x + x, origin.y + y, origin.z + z) != Blocks.AIR:
					return false
	for z in size.z:
		for x in size.x:
			if Blocks.SOLID[at(origin.x + x, origin.y - 1, origin.z + z)] == 0:
				return false
	return origin.x + size.x <= HALF if half_only else true


const PROP_RESERVE := 3           # kept back for the settlement's shrine and its arches

func stamp_ok(prop_id: String, origin: Vector3i, rotation_steps := 0) -> bool:
	return props.size() < PROPS_PER_HALF and prop_fits(prop_id, origin, rotation_steps)


func dress(prop_id: String, origin: Vector3i, rotation_steps := 0, reserve := PROP_RESERVE) -> bool:
	## Stamp a prop if it fits (air, solid floor) and the half has room for it
	## (keeping `reserve` back for the props placed later).
	if props.size() >= PROPS_PER_HALF - reserve or not prop_fits(prop_id, origin, rotation_steps):
		return false
	return stamp_microvoxel_prop(prop_id, origin, rotation_steps)


func dress_wall(prop_id: String, c: Vector3i) -> bool:
	## A 1 x 1 x 1 piece hung on a wall (a gargoyle bracket): c must be air
	## with solid ground beside it and two blocks of headroom left under it.
	if props.size() >= PROPS_PER_HALF - PROP_RESERVE or at(c.x, c.y, c.z) != Blocks.AIR or at(c.x, c.y - 1, c.z) != Blocks.AIR or at(c.x, c.y - 2, c.z) != Blocks.AIR:
		return false
	for d: Vector2i in DIRS4:
		if cave_ground().has(at(c.x + d.x, c.y, c.z + d.y)):
			return stamp_microvoxel_prop(prop_id, c)
	return false


func dress_floor(prop_id: String, c: Vector3i) -> bool:
	## A 1 x 1 x 1 piece set into the floor (a mosaic tile) at c, a block of
	## natural ground with open air over it.
	if props.size() >= PROPS_PER_HALF - PROP_RESERVE or not cave_ground().has(at(c.x, c.y, c.z)) or at(c.x, c.y + 1, c.z) != Blocks.AIR:
		return false
	return stamp_microvoxel_prop(prop_id, c)


func furnish(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	## Carved furniture for a den or hideout (x0..x1, z0..z1 inside, y0 where
	## a rat stands): a chair, stool or workbench by a wall, a gargoyle over
	## the room, a mosaic tile in the floor - as far as the prop budget goes.
	var piece: String = pick(["armchair", "stool", "anvil_bench", "table_mug"])
	for corner: Vector3i in pick_n([Vector3i(x0, y0, z0), Vector3i(x1, y0, z0), Vector3i(x0, y0, z1), Vector3i(x1 - 1, y0, z1)], 4):
		if dress(piece, corner):
			break
	if y1 - y0 >= 2:
		for c: Vector3i in pick_n([Vector3i(x0, y0 + 2, (z0 + z1) / 2), Vector3i(x1, y0 + 2, (z0 + z1) / 2), Vector3i((x0 + x1) / 2, y0 + 2, z0), Vector3i((x0 + x1) / 2, y0 + 2, z1)], 4):
			if dress_wall("gargoyle", c):
				break
	dress_floor("floor_mosaic", Vector3i((x0 + x1) / 2, y0 - 1, (z0 + z1) / 2))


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
				if p.distance_to(a + ab * t) <= r and at(x, y, z) != Blocks.BEDROCK and (at(x, y, z) != Blocks.LADDER or id != Blocks.AIR):
					put(x, y, z, id)   # (carving leaves ladders where they are)


func walk_tunnel(a: Vector3, b: Vector3, h := 2, half_w := 1) -> void:
	## A flat-floored passage a rat can walk (and carry cheese) along: h tall,
	## 2 * half_w + 1 wide, stepping at most one block at a time.
	var steps := ceili(maxf(absf(b.x - a.x), absf(b.z - a.z)))
	steps = maxi(steps, ceili(absf(b.y - a.y)) * 2)
	var last := Vector3i(-999, 0, 0)
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1))
		var here := Vector3i(floori(p.x), floori(p.y), floori(p.z))
		_carve_slot(here.x, here.y, here.z, h, half_w)
		if last.x != -999 and last.x != here.x and last.z != here.z:
			# (a diagonal step: carve the corner too, as a rat can't walk diagonally)
			_carve_slot(here.x, mini(here.y, last.y), last.z, h + absi(here.y - last.y), half_w)
		last = here


func _carve_slot(x: int, y: int, z: int, h: int, half_w: int) -> void:
	for dz in range(-half_w, half_w + 1):
		for dx in range(-half_w, half_w + 1):
			for dy in h:
				var id := at(x + dx, y + dy, z + dz)
				if id != Blocks.BEDROCK and id != Blocks.LADDER:   # (a tunnel crossing a ladder leaves it climbable)
					put(x + dx, y + dy, z + dz, Blocks.AIR)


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

const CAVE_SYSTEMS := 15        # cave networks per half (upper crawlspaces + mid caverns + deep chambers)
const UPPER_NETS := 5
const MID_NETS := 6
const DEEP_NETS := 4
const CAVE_DOORS := 5           # marked ladder shafts from the floor down into them
const DOOR_GAP := 20.0
const CHIMNEYS := 2             # ladder chimneys from upper crawlspaces down to the caverns
const SECTOR := 16
const BIOMES := ["geode", "grotto", "cistern", "mine", "magma"]
const BIOME_WEIGHTS := {        # arena id -> biome weights (others: even)
	"mushroom": {"grotto": 4, "geode": 2},
	"garden": {"grotto": 3, "cistern": 1},
	"ocean": {"cistern": 3, "geode": 2, "magma": 2},
	"sewer": {"cistern": 4, "mine": 2},
	"basement": {"mine": 3, "cistern": 1},
	"cabin": {"mine": 3, "geode": 1},
	"dumpster": {"mine": 3, "magma": 1},
	"kitchen": {"geode": 2, "mine": 2},
	"house": {"mine": 2, "geode": 2},
	"pinball": {"geode": 3, "magma": 1},
	"rat_metropolis": {"mine": 3, "cistern": 2},
	"cheese_moon": {"geode": 4, "magma": 3},
	"the_bedroom": {"grotto": 2, "mine": 2},
	"the_office_desk": {"mine": 3, "geode": 2},
	"blade_rat_city": {"cistern": 3, "mine": 3, "geode": 2},
	"starter_island": {"mine": 4, "grotto": 2, "cistern": 2},
}

var arena_id := ""
var cave_rooms: Array[Vector3] = []   # each network's room (x, its floor + 2, z)
var cave_feet: Array[Vector3] = []    # the foot of each ladder shaft down from the floor
var cave_networks: Array = []         # [tier, biome, room Vector3, half-width, height] per network
var cave_arteries: Array = []         # [from Vector3, to Vector3]: level 3 x 3 runs (conveyor-ready)
var _caverns: Array = []              # the mid and deep rooms: [Vector3 floor centre, r, h, biome]


func cave_top() -> int:
	## The highest a cave may reach (floors, crawlspaces and drains above stay whole).
	return F - 9


func cave_ground() -> Array:
	## What the caves may carve through, and the riches be set into.
	return [Blocks.DIRT, Blocks.STONE, Blocks.GRASS] + extra_resources()


func cave_links() -> Array:
	## Points on the arena's own tunnels to dig a tunnel from to the nearest
	## cave room (for arenas with too little open floor for shafts); each one
	## also gets a small dry pocket with crystal light.
	return []


func underground() -> void:
	_caves()
	_cave_doors()
	_biomes()
	_riches()
	small_mushrooms(8, F - 2, F + 2)
	small_mushrooms(6, 3, cave_top())
	rat_secrets()
	_dress_caverns()
	lay_moon_pads()


func _far_from_base(x: float, z: float, r: float) -> bool:
	var b := MapGenerator.base_center(0)
	return Vector2(x + 0.5 - b.x, z + 0.5 - b.z).length() >= r


func tiers() -> Dictionary:
	## The three cave levels for this arena's cave_top(): the floor heights of
	## the deep chambers, the mid caverns and the upper crawlspaces, and the
	## tallest room each may have.
	var top := cave_top()
	var upper := top - 2
	var mid := 4 + int((top - 4) * 0.42)
	return {"deep": 4, "deep_h": clampi(mid - 6, 3, 5), "mid": mid, "mid_h": clampi(upper - 2 - mid, 3, 7), "upper": upper, "upper_h": 2}


func _caves() -> void:
	## Fifteen cave networks per half on three levels:
	##   upper crawlspaces just under the floor - small rooms with wandering
	##     2-high flanking tunnels;
	##   mid grand caverns (7-12 wide, 4-7 tall, flat floors) all at one
	##     level, looped together by 3 x 3 tunnels, one or two of them dead
	##     level (arteries a conveyor can run along);
	##   deep chambers near the lava, reached by natural stairs.
	## Ladder chimneys and stair tunnels tie the levels together; each mid and
	## deep room gets one of five biomes (see _biomes), seeded and themed.
	var ground := cave_ground()
	var t := tiers()
	var jobs: Array = []
	var mids: Array = []
	var deeps: Array = []
	var uppers: Array = []
	_place_rooms(MID_NETS, "mid", t, ground, mids, 15.0)
	_place_rooms(DEEP_NETS, "deep", t, ground, deeps, 14.0)
	_place_rooms(UPPER_NETS, "upper", t, ground, uppers, 13.0)
	# biomes: one of each first (the magma chasm always deep), then by theme
	var weights: Dictionary = BIOME_WEIGHTS.get(arena_id, {})
	var order := pick_n(["geode", "grotto", "cistern", "mine"], 4)
	for i in mids.size():
		mids[i][3] = order[i] if i < order.size() else _weighted_biome(weights, ["geode", "grotto", "cistern", "mine"])
	for i in deeps.size():
		deeps[i][3] = "magma" if i == 0 else _weighted_biome(weights, ["magma", "geode", "mine"])
	for room: Array in mids + deeps:
		_cavern(room[0], room[1], room[2], ground)
	# mid caverns: loops of 3 x 3 tunnels to the two nearest, level arteries
	var linked := {}
	for a: Array in mids:
		var near := mids.duplicate()
		near.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] as Vector3).distance_to(a[0]) < (q[0] as Vector3).distance_to(a[0]))
		var made := 0
		for b: Array in near:
			if b == a or made >= 2:
				continue
			made += 1
			var key := "%s|%s" % [mini(mids.find(a), mids.find(b)), maxi(mids.find(a), mids.find(b))]
			if linked.has(key):
				continue
			linked[key] = true
			var pa: Vector3 = a[0]
			var pb: Vector3 = b[0]
			walk_tunnel(pa, pb, 3, 1)
			if is_equal_approx(pa.y, pb.y) and cave_arteries.size() < 2 and pa.distance_to(pb) >= 14.0:
				cave_arteries.append([pa, pb])
	# deep chambers: natural stairs up to the nearest cavern (and the next)
	for d: Array in deeps:
		var near := mids.duplicate()
		near.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] as Vector3).distance_to(d[0]) < (q[0] as Vector3).distance_to(d[0]))
		for i in mini(2, near.size()):
			walk_tunnel(d[0], near[i][0], 3, 1)
	# upper crawlspaces: a little room each, wandering flanking tunnels, and a
	# stair tunnel down to the nearest cavern (the first few by ladder chimney)
	var chimneys := 0
	for u: Array in uppers:
		var c: Vector3 = u[0]
		_cavern(c, u[1], u[2], ground)
		var yaw := rng.randf() * TAU
		for b in 2:
			jobs.append([c + Vector3(0, 1, 0), yaw + b * PI + rng.randf_range(-0.5, 0.5), rng.randi_range(30, 55), rng.randf_range(0.2, 0.6), 1])
		if mids.is_empty():
			continue
		var near := mids.duplicate()
		near.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] as Vector3).distance_to(c) < (q[0] as Vector3).distance_to(c))
		var m: Vector3 = near[0][0]
		if chimneys < CHIMNEYS and _chimney_down(c, m):
			chimneys += 1
		else:
			walk_tunnel(c, m, 2, 0)
	while not jobs.is_empty():
		var j: Array = jobs.pop_back()
		_cave_worm(j[0], j[1], j[2], j[3], j[4], jobs, ground, t["upper"] + 0.5, cave_top() - 0.5)
	# the arena's own tunnels, each with a dry pocket lit by crystals
	for p: Vector3 in cave_links():
		_cavern(p, 2.6, 3, ground)
		for k in 4:
			_crystal_in_wall(p, 3.5, 3, ground)
		var near: Vector3 = mids[0][0] if not mids.is_empty() else p
		for m: Array in mids:
			if (m[0] as Vector3).distance_to(p) < near.distance_to(p):
				near = m[0]
		walk_tunnel(p, near, 3, 1)
	for room: Array in mids + deeps + uppers:
		var c: Vector3 = room[0]
		cave_rooms.append(Vector3(c.x, c.y + 2.0, c.z))
		cave_networks.append([room[4], room[3], c, room[1], room[2]])
		if room[4] != "upper":
			_caverns.append(room)


func _place_rooms(count: int, tier: String, t: Dictionary, ground: Array, out: Array, gap: float) -> void:
	var tries := 0
	while out.size() < count and tries < 500:
		tries += 1
		var r := rng.randf_range(3.5, 6.0) if tier == "mid" else (rng.randf_range(3.0, 4.5) if tier == "deep" else rng.randf_range(1.6, 2.6))
		var h: int = clampi(rng.randi_range(4, 7), 3, t["mid_h"]) if tier == "mid" else (clampi(rng.randi_range(3, 5), 3, t["deep_h"]) if tier == "deep" else 2 + (1 if rng.randf() < 0.3 and t["upper"] + 3 <= cave_top() else 0))
		var fy: int = t[tier] + (rng.randi_range(0, 1) if tier == "upper" and t["upper"] + h + 1 <= cave_top() else 0)
		var c := Vector3(floorf(rng.randf_range(4 + r, HALF - 2 - r)) + 0.5, fy, floorf(rng.randf_range(4 + r, SZ - 4 - r)) + 0.5)
		if not _far_from_base(c.x, c.z, 24.0 + r) or not ground.has(at(floori(c.x), fy + 1, floori(c.z))) or _wet(floori(c.x), fy, floori(c.z)):
			continue
		var apart := true
		for o: Array in out:
			apart = apart and Vector2(c.x - o[0].x, c.z - o[0].z).length() >= gap + r
		if apart:
			out.append([c, r, h, "", tier])


func _weighted_biome(weights: Dictionary, allowed: Array) -> String:
	var total := 0
	for b: String in allowed:
		total += int(weights.get(b, 1))
	var roll := rng.randi_range(1, total)
	for b: String in allowed:
		roll -= int(weights.get(b, 1))
		if roll <= 0:
			return b
	return allowed[0]


func _cavern(c: Vector3, r: float, h: int, ground: Array) -> void:
	## A room with a flat floor at c.y, r across from its middle and h tall in
	## the middle, domed to 2 high at the rim (natural ground only, never by
	## water or near a base).
	var fy := floori(c.y)
	for x in range(floori(c.x - r), floori(c.x + r) + 1):
		if x < 1 or x >= HALF:
			continue
		for z in range(floori(c.z - r), floori(c.z + r) + 1):
			if z < 1 or z >= SZ - 1 or not _far_from_base(x, z, 22.0):
				continue
			var d := Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length() / r
			if d > 1.0:
				continue
			var top := fy + maxi(2, roundi(h * sqrt(1.0 - d * d * 0.85)))
			for y in range(maxi(2, fy), mini(cave_top(), top - 1) + 1):
				if ground.has(at(x, y, z)) and not _wet(x, y, z):
					put(x, y, z, Blocks.AIR)


func _chimney_down(from: Vector3, to: Vector3) -> bool:
	## A 2 x 2 ladder chimney from an upper crawlspace's floor down to a
	## cavern's level, then a walking tunnel across to it.
	var x := floori(from.x)
	var z := floori(from.z)
	var top := floori(from.y)
	var bottom := floori(to.y)
	if top - bottom < 4:
		return false
	for y in range(bottom, top):
		for dx in 2:
			for dz in 2:
				var id := at(x + dx, y, z + dz)
				if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.LADDER:
					return false
	box(x, bottom, z, x + 1, top - 1, z + 1, Blocks.AIR)
	walk_tunnel(Vector3(x + 0.5, bottom, z + 0.5), to, 3, 1)
	ladder(x, z, bottom, top - 1)
	put(x + 1, bottom - 1, z + 1, Blocks.GLOW)
	return true


func _cave_worm(pos: Vector3, yaw: float, steps: int, width: float, forks: int, jobs: Array, ground: Array, y_lo := 4.5, y_hi := -1.0) -> void:
	var hi := y_hi if y_hi > 0.0 else cave_top() - 1.5
	var yaw_v := 0.0
	var rise := 0.0
	var fork_at := rng.randi_range(steps / 4, steps * 3 / 4) if forks < 2 and rng.randf() < 0.6 else -1
	for i in steps:
		var r := 1.4 + sin(PI * float(i) / float(steps)) * width
		pos += Vector3(cos(yaw), rise, sin(yaw))
		yaw_v = yaw_v * 0.75 + (rng.randf() - rng.randf()) * rng.randf() * 4.0
		yaw += yaw_v * 0.1
		rise = clampf(rise * 0.8 + rng.randf_range(-0.12, 0.12), -0.35, 0.35)
		if pos.y > hi:
			rise = -0.3
		elif pos.y < y_lo:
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
	## Shafts from the walking floor down into the caverns: a ladder down one
	## corner, a tunnel from the bottom to the nearest cavern, and a stone
	## rim with obsidian corners and a glow lamp round the top, so they're
	## easy to spot.
	if cave_rooms.is_empty():
		return
	var targets: Array[Vector3] = []
	for room: Array in _caverns:
		if room[4] == "mid":
			targets.append(Vector3(room[0].x, room[0].y + 2.0, room[0].z))
	if targets.is_empty():
		targets = cave_rooms.duplicate()
	var spots: Array[Vector3i] = []
	for z in range(5, SZ - 6, 3):
		for x in range(5, HALF - 5, 3):
			if _far_from_base(x, z, 30.0):
				var y := _door_floor(x, z)
				if y > 0:
					spots.append(Vector3i(x, y, z))
	var doors: Array[Vector3i] = []
	for gap: float in [26.0, DOOR_GAP, 14.0, 9.0]:
		for s: Vector3i in pick_n(spots, spots.size()):
			if doors.size() >= CAVE_DOORS:
				break
			var apart := true
			for d: Vector3i in doors:
				apart = apart and Vector2(s.x - d.x, s.z - d.z).length() >= gap
			if not apart:
				continue
			var room := targets[0]
			for r: Vector3 in targets:
				if Vector2(r.x - s.x, r.z - s.z).length() < Vector2(room.x - s.x, room.z - s.z).length():
					room = r
			var bottom := clampi(floori(room.y) - 2, 4, s.y - 6)   # (level with the room's floor)
			var clear := true
			for yy in range(bottom, s.y):
				for dx in 2:
					for dz in 2:
						var id := at(s.x + dx, yy, s.z + dz)
						clear = clear and id != Blocks.WATER and id != Blocks.LAVA and id != Blocks.LADDER
			if not clear:
				continue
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
			if doors.size() < 3:   # (the first few framed by a lantern arch on the ladder side)
				dress("beveled_arch_lantern", Vector3i(s.x - 1, s.y, s.z - 1), 1)
			poi(s.x, s.y, s.z)
			doors.append(s)
			cave_feet.append(Vector3(s.x + 0.5, bottom, s.z + 0.5))


# ---------------------------------------------------------------- cave biomes
# Each mid and deep room is dressed as one of five biomes after all the
# carving is done (so nothing cuts into the water or lava afterwards):
#   geode   - a vaulted dome studded with glow crystals, obsidian seams and a
#             cheese up on a stone pedestal;
#   grotto  - mossy terraced floor, a big 5 x 5 mushroom and small ones,
#             light shafts of glow in the ceiling;
#   cistern - a sealed water channel 2 deep across the floor with stone
#             stepping piers, a dry brick catwalk and a stash alcove;
#   mine    - timber-framed walls, crate stacks, exposed scrap veins and a
#             dirt-plugged cache;
#   magma   - a lava floor round obsidian stepping pillars, a narrow stone
#             bridge across, obsidian and cheese seams in the walls.

func _biomes() -> void:
	var ground := cave_ground()
	for room: Array in _caverns:
		match String(room[3]):
			"geode": _biome_geode(room, ground)
			"grotto": _biome_grotto(room, ground)
			"cistern": _biome_cistern(room, ground)
			"mine": _biome_mine(room, ground)
			"magma": _biome_magma(room, ground)
	for a: Array in cave_arteries:
		_timber_frames(a[0], a[1], ground)


# ---------------------------------------------------------------- Moon Cheese pads
# Celestial Moon Cheese falls on the dead-centre column and on one side pad
# per half. The centre pad is the top of whatever stands in the middle (open
# to the sky by definition): a basin of water or a lava lake gets a stone pad
# at its surface and a causeway to its shore. The side pads are level 3 x 3
# patches of open-sky floor near the base level, away from the base and the
# middle, so a side drop never lands on a thin ledge or under a roof.

const MOON_PADS := 4
const MOON_PAD_GAP := 18.0
var centre_pad := Vector3i(-1, -1, -1)   # where a rat stands on the centre pad
var moon_pads: Array[Vector3i] = []      # the side pads' middles (standing cells) in team 0's half


func lay_moon_pads() -> void:
	_centre_pad()
	var found: Array[Vector3i] = []
	var higher: Array[Vector3i] = []   # (pads well above or below the base level: only if there's too few near it)
	for z in range(6, SZ - 6, 2):
		for x in range(6, HALF - 4, 2):
			if not _far_from_base(x, z, 26.0) or Vector2(x + 0.5 - 63.5, z + 0.5 - 63.5).length() < 16.0:
				continue
			var y := open_pad(x, z)
			if y > 0:
				(found if absi(y - F) <= 6 else higher).append(Vector3i(x, y, z))
	# a few spare (Arenas keeps the first MOON_PADS a rat can walk to and back from)
	for p: Vector3i in pick_n(found, found.size()) + pick_n(higher, higher.size()):
		if moon_pads.size() >= MOON_PADS * 2:
			break
		var apart := true
		for q: Vector3i in moon_pads:
			apart = apart and Vector2(p.x - q.x, p.z - q.z).length() >= MOON_PAD_GAP
		if apart:
			moon_pads.append(p)


func top_at(x: int, z: int) -> int:
	## The highest block of anything in a column (-1: open to the bedrock).
	for y in range(SY - 2, 0, -1):
		if at(x, y, z) != Blocks.AIR:
			return y
	return -1


func open_pad(x: int, z: int) -> int:
	## Where a rat stands on a level 3 x 3 of plain floor round (x, z) with
	## nothing over it up to the sky, or -1.
	var h := top_at(x, z)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var id := at(x + dx, h, z + dz)
			if top_at(x + dx, z + dz) != h or Blocks.SOLID[id] == 0 or id == Blocks.LADDER or id == Blocks.LEAVES \
					or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or Blocks.is_trap(id) or id == Blocks.SPRING or id == Blocks.WALL_SPRING:
				return -1
	return h + 1


func _centre_pad() -> void:
	## The top of whatever stands in the middle. A liquid there (a birdbath, a
	## crater's lava) gets a stone pad at its surface (obsidian in lava) and a
	## causeway from it to the shore.
	var top := top_at(63, 63)
	if top < 1:
		return
	var id := at(63, top, 63)
	if id == Blocks.WATER or id == Blocks.LAVA:
		var pad := Blocks.OBSIDIAN if id == Blocks.LAVA else Blocks.STONE
		for x: int in [62, 63]:
			for z in range(62, 66):
				if at(x, top, z) == id:
					put(x, top, z, pad)
		for z: int in [63, 64]:
			for x in range(61, 1, -1):
				if at(x, top, z) != id:
					break
				put(x, top, z, pad)
	centre_pad = Vector3i(63, top + 1, 63)


const PROPS_AT_LEAST := 8


func _dress_caverns() -> void:
	## Top the half up to PROPS_AT_LEAST carved props: a cheese-king statue or
	## a furniture set by the wall of the mid caverns (geodes and mines first).
	var rooms := _caverns.filter(func(r: Array) -> bool: return r[4] == "mid")
	rooms.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3] in ["geode", "mine"]) > int(b[3] in ["geode", "mine"]))
	for room: Array in rooms:
		if props.size() >= PROPS_AT_LEAST:
			return
		var c: Vector3 = room[0]
		var r: float = room[1]
		var fy := floori(c.y)
		for id: String in ["cheese_king_statue", "rat_furniture_set", "trim_gargoyle_mosaic"]:
			var placed := false
			for k in 16:
				var a := TAU * k / 16.0
				var o := Vector3i(floori(c.x + cos(a) * r * 0.55), fy, floori(c.z + sin(a) * r * 0.55))
				if dress(id, o, k % 4, 0):
					placed = true
					break
			if placed:
				break


func _floor_cells(room: Array, frac := 1.0) -> Array[Vector3i]:
	## The walkable floor cells of a room within frac of its radius.
	var c: Vector3 = room[0]
	var r: float = room[1]
	var fy := floori(c.y)
	var out: Array[Vector3i] = []
	for x in range(floori(c.x - r), floori(c.x + r) + 1):
		for z in range(floori(c.z - r), floori(c.z + r) + 1):
			if Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length() > r * frac:
				continue
			if at(x, fy, z) == Blocks.AIR and at(x, fy + 1, z) == Blocks.AIR and Blocks.SOLID[at(x, fy - 1, z)] == 1 and at(x, fy - 1, z) != Blocks.LADDER:
				out.append(Vector3i(x, fy, z))
	return out


func _crystal_in_wall(c: Vector3, r: float, h: int, ground: Array) -> bool:
	for k in 30:
		var p := Vector3i(floori(c.x + rng.randf_range(-r, r)), floori(c.y) + rng.randi_range(0, h + 1), floori(c.z + rng.randf_range(-r, r)))
		if not ground.has(at(p.x, p.y, p.z)) or p.x >= HALF:
			continue
		for d: Vector3i in Arenas.DIRS:
			if at(p.x + d.x, p.y + d.y, p.z + d.z) == Blocks.AIR:
				put(p.x, p.y, p.z, Blocks.GLOW)
				return true
	return false


func _biome_geode(room: Array, ground: Array) -> void:
	var c: Vector3 = room[0]
	var r: float = room[1]
	var h: int = room[2]
	_cavern(c, r * 0.8, h + 1, ground)   # (the vault: a little taller in the middle)
	for k in roundi(6 + r * 1.5):
		_crystal_in_wall(c, r + 0.5, h, ground)
	for k in 2:
		var s := _wall_near(c, r + 1.0, h, ground)
		if s.y > 0:
			deposit(s.x, s.y, s.z, 2, Blocks.OBSIDIAN, ground)
	var x := floori(c.x)
	var z := floori(c.z)
	var fy := floori(c.y)
	if at(x, fy + 3, z) == Blocks.AIR and at(x, fy + 4, z) == Blocks.AIR:
		put(x, fy, z, Blocks.STONE)
		put(x, fy + 1, z, Blocks.OBSIDIAN)
		put(x, fy + 2, z, Blocks.CHEESE)
		for d: Vector2i in DIRS4:
			if at(x + d.x, fy, z + d.y) == Blocks.AIR:
				put(x + d.x, fy, z + d.y, Blocks.STONE)   # (steps up to it)


func _biome_grotto(room: Array, ground: Array) -> void:
	var c: Vector3 = room[0]
	var r: float = room[1]
	var h: int = room[2]
	var fy := floori(c.y)
	for cell: Vector3i in _floor_cells(room):
		put(cell.x, fy - 1, cell.z, Blocks.GRASS)
		var d := Vector2(cell.x + 0.5 - c.x, cell.z + 0.5 - c.z).length() / r
		if d > 0.75 and at(cell.x, fy + 2, cell.z) == Blocks.AIR and (cell.x + cell.z) % 3 != 0:
			put(cell.x, fy, cell.z, Blocks.GRASS)   # (a mossy terrace round the edge)
	# a big mushroom off-centre (5 x 5 cap), if the room is tall enough
	var mx := floori(c.x + r * 0.35)
	var mz := floori(c.z)
	if h >= 5:
		var room_ok := true
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for dy in range(0, 5):
					room_ok = room_ok and at(mx + dx, fy + dy, mz + dz) == Blocks.AIR
		if room_ok:
			box(mx, fy, mz, mx, fy + 2, mz, Blocks.SHROOM_STEM)
			box(mx - 2, fy + 3, mz - 2, mx + 2, fy + 3, mz + 2, Blocks.SHROOM_CAP)
	var smalls := 0
	for cell: Vector3i in pick_n(_floor_cells(room, 0.7), 12):
		if smalls >= 2:
			break
		var ok := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for dy in range(0, 4):
					ok = ok and at(cell.x + dx, fy + dy, cell.z + dz) == Blocks.AIR
		if ok:
			put(cell.x, fy, cell.z, Blocks.SHROOM_STEM)
			box(cell.x - 1, fy + 1, cell.z - 1, cell.x + 1, fy + 1, cell.z + 1, Blocks.SHROOM_CAP)
			smalls += 1
	# light shafts: glow set into the ceiling
	for k in 3:
		var x := floori(c.x + rng.randf_range(-r * 0.5, r * 0.5))
		var z := floori(c.z + rng.randf_range(-r * 0.5, r * 0.5))
		for y in range(fy + 2, mini(cave_top() + 1, fy + h + 2)):
			if at(x, y, z) != Blocks.AIR:
				if ground.has(at(x, y, z)):
					put(x, y, z, Blocks.GLOW)
				break


func _biome_cistern(room: Array, ground: Array) -> void:
	## A water channel 2 deep across the floor, only where it's sealed by solid
	## ground all round and nowhere near lava; stone piers to hop along, a brick
	## catwalk over the middle and a stash alcove off to the side.
	var c: Vector3 = room[0]
	var r: float = room[1]
	var fy := floori(c.y)
	var cz := floori(c.z)
	var cells: Array[Vector3i] = []
	for off: int in [0, -2, 2, -3, 3, -1, 1]:   # (the row with the most sound floor: stair tunnels can cut into it)
		var row: Array[Vector3i] = []
		var z0 := floori(c.z) + off
		for x in range(floori(c.x - r * 0.8), floori(c.x + r * 0.8) + 1):
			for z in [z0, z0 + 1]:
				if at(x, fy, z) == Blocks.AIR and _sealed(x, fy - 1, z, [Vector2i(x, z0), Vector2i(x, z0 + 1)] as Array[Vector2i], ground) and _sealed(x, fy - 2, z, [Vector2i(x, z0), Vector2i(x, z0 + 1)] as Array[Vector2i], ground):
					row.append(Vector3i(x, fy, z))
		if row.size() > cells.size():
			cells = row
			cz = z0
	if cells.size() < 4:
		return
	for cell: Vector3i in cells:
		put(cell.x, fy - 1, cell.z, Blocks.WATER)
		put(cell.x, fy - 2, cell.z, Blocks.WATER)
	for cell: Vector3i in cells:
		if cell.x % 3 == 0 and cell.z == cz:
			put(cell.x, fy - 1, cell.z, Blocks.STONE)   # stepping piers
		if cell.x == floori(c.x):
			put(cell.x, fy - 1, cell.z, Blocks.BRICK)   # the catwalk
	var s := _wall_near(c, r + 1.0, 2, ground)
	if s.y >= fy and s.y <= fy + 1:
		stash(s.x, fy, s.z, s.x, fy + 1, s.z, {Blocks.SCRAP: 2, Blocks.DIRT: 1}, 1)


func _sealed(x: int, y: int, z: int, channel: Array[Vector2i], ground: Array) -> bool:
	## True when water at (x, y, z) would sit in solid natural ground (or more
	## of the channel), with no lava within three blocks.
	if not ground.has(at(x, y, z)) or y < 2:
		return false
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, -1, 0)]:
		var n := Vector3i(x, y, z) + d
		if d.y == 0 and channel.has(Vector2i(n.x, n.z)):
			continue
		var id := at(n.x, n.y, n.z)
		if Blocks.SOLID[id] == 0 or id == Blocks.LADDER or n.x >= HALF:
			return false
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			for dy in range(-3, 2):
				if at(x + dx, y + dy, z + dz) == Blocks.LAVA:
					return false
	return true


func _biome_mine(room: Array, ground: Array) -> void:
	var c: Vector3 = room[0]
	var r: float = room[1]
	var fy := floori(c.y)
	# timber posts in the walls round the room, every third cell
	for k in 24:
		var a := TAU * k / 24.0
		var x := floori(c.x + cos(a) * (r + 0.3))
		var z := floori(c.z + sin(a) * (r + 0.3))
		if k % 3 == 0 and ground.has(at(x, fy, z)) and ground.has(at(x, fy + 1, z)):
			put(x, fy, z, Blocks.WOOD)
			put(x, fy + 1, z, Blocks.WOOD)
	# crate stacks against the walls (never in the way: only beside a wall)
	var crates := 0
	for cell: Vector3i in pick_n(_floor_cells(room), 40):
		if crates >= 3:
			break
		var walls := 0
		for d: Vector2i in DIRS4:
			if Blocks.SOLID[at(cell.x + d.x, fy, cell.z + d.y)] == 1:
				walls += 1
		if walls == 1 and Vector2(cell.x + 0.5 - c.x, cell.z + 0.5 - c.z).length() > r * 0.6:
			put(cell.x, fy, cell.z, Blocks.WOOD)
			if rng.randf() < 0.5 and at(cell.x, fy + 2, cell.z) == Blocks.AIR:
				put(cell.x, fy + 1, cell.z, Blocks.WOOD)
			crates += 1
	for k in 2:
		var s := _wall_near(c, r + 1.0, 3, ground)
		if s.y > 0:
			deposit(s.x, s.y, s.z, 2, Blocks.SCRAP, ground)
	# a cache behind a dirt plug
	var s := _wall_near(c, r + 1.0, 1, ground)
	if s.y >= fy and s.y <= fy + 1:
		stash(s.x, fy, s.z, s.x, fy + 1, s.z, {Blocks.SCRAP: 3, Blocks.DIRT: 1}, 1)


func _biome_magma(room: Array, ground: Array) -> void:
	## A lava floor in the middle of a deep chamber: the rim stays walkable,
	## obsidian pillars stand in the lava to hop across and a 1-wide stone
	## bridge runs over it.
	var c: Vector3 = room[0]
	var r: float = room[1]
	var fy := floori(c.y)
	var cx := floori(c.x)
	var pool: Array[Vector3i] = []
	for cell: Vector3i in _floor_cells(room, 0.6):
		var ok := ground.has(at(cell.x, fy - 1, cell.z)) and Blocks.SOLID[at(cell.x, fy - 2, cell.z)] == 1 and at(cell.x, fy - 2, cell.z) != Blocks.WATER
		for d: Vector2i in DIRS4:
			var n := at(cell.x + d.x, fy - 1, cell.z + d.y)
			ok = ok and Blocks.SOLID[n] == 1 and n != Blocks.LADDER and n != Blocks.WATER and cell.x + d.x < HALF
		if ok:
			pool.append(cell)
	for cell: Vector3i in pool:
		if cell.x == cx:
			put(cell.x, fy - 1, cell.z, Blocks.STONE)        # the bridge
		elif (cell.x * 7 + cell.z * 3) % 5 == 0:
			put(cell.x, fy - 1, cell.z, Blocks.OBSIDIAN)     # a stepping pillar
		else:
			put(cell.x, fy - 1, cell.z, Blocks.LAVA)
	for k in 2:
		var s := _wall_near(c, r + 1.0, 3, ground)
		if s.y > 0:
			deposit(s.x, s.y, s.z, 2, Blocks.OBSIDIAN, ground)
	var s := _wall_near(c, r + 1.0, 3, ground)
	if s.y > 0:
		put(s.x, s.y, s.z, Blocks.CHEESE)


func _wall_near(c: Vector3, r: float, h: int, ground: Array) -> Vector3i:
	## Natural ground round a room (between its floor and h up) with the room's
	## air beside it, or y = -1.
	for k in 40:
		var a := rng.randf() * TAU
		var p := Vector3i(floori(c.x + cos(a) * r), floori(c.y) + rng.randi_range(0, h), floori(c.z + sin(a) * r))
		if p.x >= HALF or not ground.has(at(p.x, p.y, p.z)):
			continue
		for d: Vector2i in DIRS4:
			if at(p.x + d.x, p.y, p.z + d.y) == Blocks.AIR:
				return p
	return Vector3i(0, -1, 0)


func _timber_frames(a: Vector3, b: Vector3, ground: Array) -> void:
	## Mine-style frames every four blocks along a level artery: posts in the
	## walls either side and a beam over the top (all set into the rock, so
	## the 3 x 3 way stays clear for conveyors).
	var along := Vector2(b.x - a.x, b.z - a.z)
	var n := ceili(along.length())
	var side := Vector2(-along.y, along.x).normalized()
	for i in range(4, n - 3, 4):
		var p := a.lerp(b, float(i) / n)
		var y := floori(a.y)
		for s: float in [-2.0, 2.0]:
			var x := floori(p.x + side.x * s)
			var z := floori(p.z + side.y * s)
			for dy in 3:
				if ground.has(at(x, y + dy, z)):
					put(x, y + dy, z, Blocks.WOOD)
		for s: float in [-1.0, 0.0, 1.0]:
			var x := floori(p.x + side.x * s)
			var z := floori(p.z + side.y * s)
			if ground.has(at(x, y + 3, z)):
				put(x, y + 3, z, Blocks.WOOD)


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
	## A cave wall in this sector, or failing that the wall of a little sealed
	## pocket dug for it at cave depth (a sector the caves miss still gets its
	## riches, out of sight of the floor).
	var p := _wall_spot_in(sx, sz, ground, cave_top() + 1)
	if p.y > 0:
		return p
	for t in 80:
		var c := Vector3i(sx * SECTOR + rng.randi_range(2, SECTOR - 4), rng.randi_range(6, cave_top() - 3), sz * SECTOR + rng.randi_range(2, SECTOR - 4))
		if not _far_from_base(c.x, c.z, 22.0):
			continue
		var solid := true
		for dx in range(-1, 3):
			for dy in range(-1, 3):
				for dz in range(-1, 3):
					solid = solid and ground.has(at(c.x + dx, c.y + dy, c.z + dz)) and c.x + dx < HALF
		if solid:
			box(c.x, c.y, c.z, c.x + 1, c.y + 1, c.z + 1, Blocks.AIR)
			return Vector3i(c.x - 1, c.y, c.z)
	return Vector3i(0, -1, 0)


func _wall_spot_in(sx: int, sz: int, ground: Array, y_hi: int) -> Vector3i:
	## Natural ground in this sector, under the floor, with open cave beside it
	## (and no lava or water), or y = -1.
	for t in 160:
		var c := Vector3i(sx * SECTOR + rng.randi_range(1, SECTOR - 2), rng.randi_range(4, y_hi), sz * SECTOR + rng.randi_range(1, SECTOR - 2))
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


# ---------------------------------------------------------------- rat civilisation (every arena)
# The human world is the terrain; the rats' world is the level. Helpers for
# dens in furniture and appliances (gnawed doorways, nests, stashes, wires,
# curiosities), and the secrets pass, which gives every arena the same
# language: LOOSE DIRT ON A FLOOR ALWAYS MEANS SOMETHING IS UNDER IT. Dig it
# and a stair leads down to a cache, an abandoned hideout, a shortcut to the
# caves, emergency supplies by the base, the smugglers' run to the middle, or
# the way down to a rat settlement.

const SHREDS := {                 # nest bedding: shredded whatever the rats found
	"paper": [WHITE, LGREY, PEACH],
	"fabric": [WHITE, YELLOW, PEACH],
	"electronics": [WHITE, LGREY, PINK],
	"kitchen": [WHITE, YELLOW, PEACH],
	"junk": [BROWN, PEACH, GREY],
	"garden": [OLIVE, BROWN, LIME],
}
const STASHES := {                # what a den keeps, by where it is (block id -> weight)
	"paper": {Blocks.SCRAP: 2, 10000: 2},                 # (10000: the theme's bedding colour)
	"fabric": {Blocks.SCRAP: 2, 10000: 3},
	"electronics": {Blocks.SCRAP: 6, 10001: 2},           # (10001: green circuit board)
	"kitchen": {Blocks.SCRAP: 1, 10000: 2},
	"junk": {Blocks.SCRAP: 5, 10000: 1},
	"garden": {Blocks.SCRAP: 1, Blocks.DIRT: 2, 10000: 1},
}
const DEN_CHEESE := {"paper": 1, "fabric": 1, "electronics": 0, "kitchen": 2, "junk": 1, "garden": 1}
const DIRS4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SECRET_GAP := 13.0          # dirt secrets at least this far apart

var secrets: Array = []           # [kind, Vector3i a rat stands at] in team 0's half (Arenas copies and turns them)
var _taken: Array[Vector3i] = []


func chew(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, count: int, colour: int) -> void:
	## Gnaw marks: a few exposed faces in the box nibbled to a paler shade.
	for k in count * 6:
		if count <= 0:
			return
		var c := Vector3i(rng.randi_range(mini(x0, x1), maxi(x0, x1)), rng.randi_range(mini(y0, y1), maxi(y0, y1)), rng.randi_range(mini(z0, z1), maxi(z0, z1)))
		var id := at(c.x, c.y, c.z)
		if Blocks.SOLID[id] == 0 or _sacred(id) or Blocks.is_glass(id):
			continue
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]:
			if at(c.x + d.x, c.y + d.y, c.z + d.z) == Blocks.AIR:
				put(c.x, c.y, c.z, paint(colour))
				count -= 1
				break


func _sacred(id: int) -> bool:
	## Blocks the rats leave alone: resources, bases, liquids, ladders, lamps.
	return id == Blocks.CHEESE or id == Blocks.SCRAP or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or id == Blocks.WATER \
		or id == Blocks.LAVA or id == Blocks.LADDER or Blocks.is_crystal(id) or id == Blocks.BEDROCK or id == Blocks.WALL_SPRING


func gnaw_hole(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	## A doorway chewed through a wall: the box opened, its rim nibbled ragged
	## (never below the sill, so it doesn't trip anyone).
	box(x0, y0, z0, x1, y1, z1, Blocks.AIR)
	var thin_x := x0 == x1
	for k in rng.randi_range(2, 4):
		var c: Vector3i
		if rng.randf() < 0.5:
			c = Vector3i(rng.randi_range(x0, x1), y1 + 1, rng.randi_range(z0, z1))
		elif thin_x:
			c = Vector3i(x0, rng.randi_range(y0 + 1, y1), z0 - 1 if rng.randf() < 0.5 else z1 + 1)
		else:
			c = Vector3i(x0 - 1 if rng.randf() < 0.5 else x1 + 1, rng.randi_range(y0 + 1, y1), z0)
		if Blocks.SOLID[at(c.x, c.y, c.z)] == 1 and not _sacred(at(c.x, c.y, c.z)):
			put(c.x, c.y, c.z, Blocks.AIR)


func bedding(x0: int, y: int, z0: int, x1: int, z1: int, colours: Array, density := 0.45, walls_only := true) -> void:
	## Shredded nest stuff one deep on the floor (y: where a rat stands),
	## along the walls only unless asked, so it never blocks a way through.
	for z in range(mini(z0, z1), maxi(z0, z1) + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if at(x, y, z) != Blocks.AIR or Blocks.SOLID[at(x, y - 1, z)] == 0 or at(x, y + 1, z) != Blocks.AIR or rng.randf() > density:
				continue
			if walls_only:
				var by_wall := false
				for d: Vector2i in DIRS4:
					by_wall = by_wall or (Blocks.SOLID[at(x + d.x, y, z + d.y)] == 1 and at(x + d.x, y, z + d.y) != Blocks.LADDER)
				if not by_wall:
					continue
			put(x, y, z, paint(pick(colours)))


func nest(cx: int, y: int, cz: int, colours: Array) -> void:
	## A round rat's nest on the floor: a ring of bedding (one high, so you
	## can step over it) round a soft hollow, with a way in on one side.
	var door: Vector2i = pick(DIRS4)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var d := Vector2(dx, dz).length()
			if d > 2.4 or at(cx + dx, y, cz + dz) != Blocks.AIR or Blocks.SOLID[at(cx + dx, y - 1, cz + dz)] == 0:
				continue
			if Vector2(dx, dz).dot(Vector2(door)) > d * 0.7:
				continue   # (the way in)
			if d >= 1.4 and rng.randf() < 0.8 and at(cx + dx, y + 1, cz + dz) == Blocks.AIR and at(cx + dx, y + 2, cz + dz) == Blocks.AIR:
				put(cx + dx, y, cz + dz, paint(pick(colours)))


func wire(a: Vector3i, b: Vector3i, colour: int) -> void:
	## A chewed cable run along a wall: a coloured stripe set into the solid
	## surface from a to b (one axis), the bare copper showing every few blocks
	## (scrap: worth digging out).
	var d := (b - a).sign()
	var n := maxi(maxi(absi(b.x - a.x), absi(b.y - a.y)), absi(b.z - a.z))
	for i in n + 1:
		var c := a + d * i
		var id := at(c.x, c.y, c.z)
		if Blocks.SOLID[id] == 1 and not _sacred(id) and not Blocks.is_glass(id):
			put(c.x, c.y, c.z, Blocks.SCRAP if i % 5 == 2 else paint(colour))


func lantern(x: int, y: int, z: int) -> void:
	## A matchstick post with a glow crystal on it (y: where it stands).
	if at(x, y, z) == Blocks.AIR and at(x, y + 1, z) == Blocks.AIR and Blocks.SOLID[at(x, y - 1, z)] == 1:
		put(x, y, z, Blocks.WOOD)
		put(x, y + 1, z, Blocks.GLOW)


func curio(x: int, y: int, z: int, kind := "") -> void:
	## Something odd the rats left behind (y: where it stands), in a 3 x 3 spot.
	if kind == "":
		kind = pick(["shrine", "hoard", "library", "trap"])
	match kind:
		"shrine":   # a cheese on a matchbox altar between two glow-crystal candles
			put(x, y, z, paint(RED))
			put(x, y + 1, z, Blocks.CHEESE)
			for dx: int in [-1, 1]:
				if at(x + dx, y, z) == Blocks.AIR:
					put(x + dx, y, z, Blocks.GLOW)
		"hoard":    # shiny things: gold foil, glass beads, a scrap crown
			for k in 5:
				var c := Vector3i(x + rng.randi_range(-1, 1), y, z + rng.randi_range(-1, 1))
				if at(c.x, c.y, c.z) == Blocks.AIR:
					put(c.x, c.y, c.z, pick([paint(GOLD), paint(GOLD), paint(CYAN_GLASS), Blocks.SCRAP]))
		"library":  # stacks of postage-stamp books
			for k in 3:
				var c := Vector3i(x + rng.randi_range(-1, 1), y, z + rng.randi_range(-1, 1))
				for h in rng.randi_range(1, 2):
					if at(c.x, c.y + h, c.z) == Blocks.AIR or h == 0:
						put(c.x, c.y + h, c.z, paint(pick([RED, NAVY, OLIVE, MAROON, TEAL])))
				if at(c.x, c.y, c.z) == Blocks.AIR:
					put(c.x, c.y, c.z, paint(pick([RED, NAVY, OLIVE, MAROON, TEAL])))
		"trap":     # a sprung mousetrap, kept as a trophy, the bait still on it
			for dx in range(-1, 2):
				if at(x + dx, y, z) == Blocks.AIR:
					put(x + dx, y, z, Blocks.WOOD)
			if at(x, y + 1, z) == Blocks.AIR:
				put(x, y + 1, z, Blocks.SCRAP)
			if at(x + 1, y + 1, z) == Blocks.AIR:
				put(x + 1, y + 1, z, Blocks.CHEESE)


func _stash_id(id: int, theme: String) -> int:
	if id == 10000:
		return paint(pick(SHREDS[theme]))
	if id == 10001:
		return paint(GREEN)
	return id


func _clear_for_heap(x: int, y: int, z: int) -> bool:
	## A 2 x 2 heap at (x, y, z) wouldn't sit on or beside a ladder or in a doorway.
	for dz in range(-1, 3):
		for dx in range(-1, 3):
			if at(x + dx, y, z + dz) == Blocks.LADDER or at(x + dx, y - 1, z + dz) == Blocks.LADDER:
				return false
			if dx >= 0 and dx <= 1 and dz >= 0 and dz <= 1 and (at(x + dx, y, z + dz) != Blocks.AIR or Blocks.SOLID[at(x + dx, y - 1, z + dz)] == 0):
				return false
	return true


func den(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, theme: String, extra_cheese := 0, curio_odds := 0.35) -> void:
	## Furnish a hollow (x0..x1, z0..z1 inside; y0 where a rat stands, y1 the
	## top air layer) as a rat den: bedding along the walls, a nest if there's
	## head room, a stash in a corner (what it holds depends on where it is:
	## electronics keep scrap, kitchens cheese, furniture nesting stuff), a glow
	## crystal, gnaw marks, sometimes a curiosity.
	var cols: Array = SHREDS[theme]
	var mx := (x0 + x1) / 2
	var mz := (z0 + z1) / 2
	bedding(x0, y0, z0, x1, z1, cols, 0.35)
	if y1 - y0 >= 2 and x1 - x0 >= 4 and z1 - z0 >= 4:
		nest(mx, y0, mz, cols)
	# the stash: a corner heap, its cheese on top where it shows
	var sx := -1
	var sz := -1
	for corner: Vector2i in pick_n([Vector2i(x0, z0), Vector2i(x1 - 1, z0), Vector2i(x0, z1 - 1), Vector2i(x1 - 1, z1 - 1)], 4):
		if _clear_for_heap(corner.x, y0, corner.y):
			sx = corner.x
			sz = corner.y
			break
	var mix := {}
	for id: int in STASHES[theme]:
		mix[_stash_id(id, theme)] = int(mix.get(_stash_id(id, theme), 0)) + int(STASHES[theme][id])
	var cheese := int(DEN_CHEESE[theme]) + extra_cheese
	if sx >= 0:
		jumble(sx, y0, sz, sx + 1, y0, sz + 1, [Blocks.AIR] + cols.map(func(c: int) -> int: return paint(c)), mix, cheese)
	else:   # (no corner free of ladders and doorways: just the cheese, by a wall)
		for k in 30:
			if cheese <= 0:
				break
			var c := Vector3i(rng.randi_range(x0, x1), y0, rng.randi_range(z0, z1))
			if at(c.x, c.y, c.z) == Blocks.AIR and Blocks.SOLID[at(c.x, c.y - 1, c.z)] == 1 and at(c.x, c.y - 1, c.z) != Blocks.LADDER \
					and at(c.x + 1, c.y, c.z) != Blocks.LADDER and at(c.x - 1, c.y, c.z) != Blocks.LADDER and at(c.x, c.y, c.z + 1) != Blocks.LADDER and at(c.x, c.y, c.z - 1) != Blocks.LADDER:
				put(c.x, c.y, c.z, Blocks.CHEESE)
				cheese -= 1
	if theme == "electronics":
		for k in 2:
			var y := rng.randi_range(y0, y1)
			wire(Vector3i(x0 - 1, y, z0), Vector3i(x0 - 1, y, z1), pick([RED, YELLOW, BLUE]))
			wire(Vector3i(x0, y1 + 1, rng.randi_range(z0, z1)), Vector3i(x1, y1 + 1, rng.randi_range(z0, z1)), pick([RED, YELLOW, BLUE]))
	# a glow crystal on the wall, gnaw marks round the room
	var lamp := Vector3i(x1 + 1, mini(y0 + 2, y1), mz)
	if Blocks.SOLID[at(lamp.x, lamp.y, lamp.z)] == 1 and not _sacred(at(lamp.x, lamp.y, lamp.z)):
		put(lamp.x, lamp.y, lamp.z, Blocks.GLOW)
	chew(x0 - 1, y0, z0 - 1, x1 + 1, y1 + 1, z1 + 1, 4, PEACH)
	if rng.randf() < curio_odds and x1 - x0 >= 4 and z1 - z0 >= 4:
		curio(pick([x0 + 1, x1 - 1]), y0, pick([z0 + 1, z1 - 1]))
	if props.size() < 4:   # (the first few dens get a carved piece too)
		var piece: String = pick(["armchair", "stool", "table_mug", "anvil_bench"])
		for corner: Vector3i in pick_n([Vector3i(x0, y0, z0), Vector3i(x1, y0, z1), Vector3i(x0, y0, z1), Vector3i(x1, y0, z0)], 4):
			if dress(piece, corner):
				break
	secrets.append(["den", _open_spot(x0, y0, z0, x1, z1)])


func record_den(x0: int, y: int, z0: int, x1: int, z1: int) -> void:
	## Note a hand-made den (its open spot nearest the middle) with the secrets.
	secrets.append(["den", _open_spot(x0, y, z0, x1, z1)])


func side_den(a: Vector3i, b: Vector3i, door: Vector3, theme: String) -> bool:
	## A den dug out of solid ground (a..b inside, a.y where a rat stands) with
	## a passage from its middle to `door`, if it's all dry there.
	for y in range(a.y - 1, b.y + 3):
		for z in range(a.z - 2, b.z + 3):
			for x in range(a.x - 2, b.x + 3):
				var id := at(x, y, z)
				if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or x >= HALF:
					return false
	var mid := Vector3((a.x + b.x) / 2.0, a.y, (a.z + b.z) / 2.0)
	if not _dry_line(mid, door):
		return false
	box(a.x, a.y, a.z, b.x, b.y, b.z, Blocks.AIR)
	box(a.x, a.y - 1, a.z, b.x, a.y - 1, b.z, Blocks.STONE)
	walk_tunnel(mid, door, 2, 0)
	den(a.x, a.y, a.z, b.x, b.y, b.z, theme, 0, 0.6)
	return true


func _open_spot(x0: int, y: int, z0: int, x1: int, z1: int) -> Vector3i:
	## The open floor spot nearest the middle of a room (where a rat could
	## stand), for the record.
	var mid := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
	var best := Vector3i((x0 + x1) / 2, y, (z0 + z1) / 2)
	var bd := 1e9
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			if at(x, y, z) == Blocks.AIR and Blocks.SOLID[at(x, y - 1, z)] == 1 and at(x, y + 1, z) == Blocks.AIR:
				var d := Vector2(x, z).distance_to(mid)
				if d < bd:
					bd = d
					best = Vector3i(x, y, z)
	return best


# --- the secrets pass: dirt-plugged stairs down to something


func rat_secrets() -> void:
	## Run by underground(): each kind where there's room for it, every one a
	## floor spot with a dirt-plugged stair down (the escape tunnel is left
	## open, so it can be used in a hurry).
	var spots := _secret_spots()
	var b := MapGenerator.base_center(0)
	var near_base: Array = []
	var mid: Array = []
	var far: Array = []
	for s: Vector3i in spots:
		var d := Vector2(s.x - b.x, s.z - b.z).length()
		if d >= 21.0 and d <= 30.0:
			near_base.append(s)
		elif d > 30.0 and d <= 52.0:
			mid.append(s)
		if d > 30.0:
			far.append(s)
	var nearest_first := spots.duplicate()
	nearest_first.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return Vector2(p.x - b.x, p.z - b.z).length() < Vector2(q.x - b.x, q.z - b.z).length())
	for kind: String in ["escape", "supplies"]:   # (near the base; further out if there's no room)
		if not _place_secret(kind, near_base):
			_place_secret(kind, nearest_first)
	if not _place_secret("run", mid):
		_place_secret("run", far)
	for k in 2:
		_place_secret("shortcut", far)
	for k in 2:
		_place_secret("hideout", far)
	for k in 3:
		_place_secret("cache", far)
	if rng.randf() < 0.75:
		_settlement()


var _walk := PackedByteArray()   # where a rat can walk from its base, when the secrets pass starts


func _secret_spots() -> Array:
	## Floor spots a rat can walk to from its base.
	_walk = Arenas.reach(w, [Vector3i(MapGenerator.approach_point(0).floor())] as Array[Vector3i])
	var walk := _walk
	var out: Array = []
	for z in range(4, SZ - 4, 3):
		for x in range(4, HALF - 3, 3):
			if _far_from_base(x, z, 20.0):
				var y := _secret_floor(x, z)
				if y > 0 and walk[Arenas._idx(Vector3i(x, y, z))] == 1:
					out.append(Vector3i(x, y, z))
	return pick_n(out, out.size())


func _secret_floor(x: int, z: int) -> int:
	## The floor height at (x, z) if a rat could stand there with a little
	## room round it (open 3 x 3, 3 high, on solid floor), or -1.
	for y in range(F + 2, F - 10, -1):
		var ok := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var floor_id := at(x + dx, y - 1, z + dz)
				if Blocks.SOLID[floor_id] == 0 or floor_id == Blocks.BASE_BLUE or floor_id == Blocks.BASE_RED or floor_id == Blocks.WALL_SPRING \
						or floor_id == Blocks.LADDER or at(x + dx, y, z + dz) != Blocks.AIR or at(x + dx, y + 1, z + dz) != Blocks.AIR or at(x + dx, y + 2, z + dz) != Blocks.AIR:
					ok = false
					break
			if not ok:
				break
		if ok:
			return y
	return -1


func _place_secret(kind: String, spots: Array) -> bool:
	for s: Vector3i in spots:
		var ok := true
		for t: Vector3i in _taken:
			ok = ok and Vector2(s.x - t.x, s.z - t.z).length() >= SECRET_GAP
		if not ok:
			continue
		for dir: Vector2i in pick_n(DIRS4, 4):
			if _try_secret(kind, s, dir):
				_taken.append(s)
				return true
	return false


func _nearest_room(p: Vector3) -> Vector3:
	var best := Vector3(-1, -1, -1)
	for r: Vector3 in cave_rooms:
		if best.x < 0 or r.distance_to(p) < best.distance_to(p):
			best = r
	return best


func _try_secret(kind: String, s: Vector3i, dir: Vector2i) -> bool:
	match kind:
		"cache", "supplies":
			var end := _ramp_end(s, dir, s.y - 3)
			if end.y < 0 or not _room_ok(end, dir, 3, 3, 2):
				return false
			_ramp(s, dir, s.y - 3, 4)
			var room := _room(end, dir, 3, 3, 2)
			if kind == "supplies":   # emergency supplies by the base: scrap to build with (no cheese: too near a door)
				jumble(room[0].x, room[0].y, room[0].z, room[1].x, room[0].y, room[1].z, [Blocks.AIR], {Blocks.SCRAP: 5, Blocks.WOOD: 1}, 0)
			else:
				var back := end + Vector3i(dir.x * 3, 0, dir.y * 3)
				jumble(back.x - absi(dir.y), back.y, back.z - absi(dir.x), back.x + absi(dir.y), back.y, back.z + absi(dir.x), [Blocks.AIR], {Blocks.SCRAP: 3, paint(PEACH): 1, paint(WHITE): 1}, 1)
			secrets.append([kind, s])
			return true
		"hideout":
			var end := _ramp_end(s, dir, s.y - 4)
			if end.y < 0 or not _room_ok(end, dir, 5, 5, 3):
				return false
			_ramp(s, dir, s.y - 4, 4)
			var room := _room(end, dir, 5, 5, 3)
			den(room[0].x, room[0].y, room[0].z, room[1].x, room[1].y, room[1].z, pick(["paper", "fabric", "junk"]), 0, 1.0)
			secrets.pop_back()   # (recorded as the hideout instead)
			furnish(room[0].x, room[0].y, room[0].z, room[1].x, room[1].y, room[1].z)
			# a little table: a matchstick leg under a bottle-cap top
			var t := Vector3i((room[0].x + room[1].x) / 2, room[0].y, (room[0].z + room[1].z) / 2) + Vector3i(dir.x, 0, dir.y)
			if at(t.x, t.y, t.z) == Blocks.AIR and at(t.x, t.y + 1, t.z) == Blocks.AIR:
				put(t.x, t.y, t.z, Blocks.WOOD)
				put(t.x, t.y + 1, t.z, Blocks.SCRAP)
			# a back door into the caves, when there are caves near
			var cave := _nearest_room(Vector3(t))
			if cave.x >= 0 and cave.distance_to(Vector3(t)) < 26.0 and _dry_line(Vector3(t), Vector3(cave.x, t.y, cave.z)):
				walk_tunnel(Vector3(t.x, t.y, t.z), Vector3(cave.x, t.y, cave.z), 2, 0)
			secrets.append(["hideout", s])
			return true
		"shortcut", "escape":
			var cave := _nearest_room(Vector3(s))
			if cave.x < 0 or Vector2(cave.x - s.x, cave.z - s.z).length() > 40.0:
				return false
			var to_y := clampi(floori(cave.y) - 2, 4, s.y - 3)
			var end := _ramp_end(s, dir, to_y)
			if end.y < 0 or not _dry_line(Vector3(end), Vector3(cave.x, to_y, cave.z)):
				return false
			_ramp(s, dir, to_y, 0 if kind == "escape" else 4)
			walk_tunnel(Vector3(end), Vector3(cave.x, to_y, cave.z), 2, 0)
			if kind == "escape":   # marked by a lantern, so you find it in a hurry
				var side := Vector2i(-dir.y, dir.x)
				lantern(s.x + side.x * 2, s.y, s.z + side.y * 2)
			secrets.append([kind, s])
			return true
		"run":
			# the smugglers' run: down, then straight under everything to the
			# middle of the map, where it meets the other team's run
			for to_y: int in [cave_top() - 3, cave_top() - 7, 8]:
				var end := _ramp_end(s, dir, to_y)
				var mid := Vector3(63, to_y, 63)
				if end.y < 0 or not _dry_line(Vector3(end), mid):
					continue
				_ramp(s, dir, to_y, 4)
				walk_tunnel(Vector3(end), mid, 2, 0)
				_frame(s, dir)
				# a smuggler's cubby halfway: dropped goods
				var half := (Vector3(end) + mid) * 0.5
				var c := Vector3i(floori(half.x), to_y, floori(half.z) + 1)
				if not _wet(c.x, c.y, c.z):
					box(c.x, c.y, c.z, c.x + 1, c.y + 1, c.z + 1, Blocks.AIR)
					put(c.x + 1, c.y, c.z + 1, Blocks.SCRAP)
					put(c.x, c.y, c.z + 1, Blocks.SCRAP)
				secrets.append(["run", s])
				return true
			return false
	return false


func _frame(s: Vector3i, dir: Vector2i) -> bool:
	## A lantern arch over a secret's way in at s (the stair going off along dir):
	## three wide across the way, the rat walking through its middle.
	if dir.x != 0:
		return dress("beveled_arch_lantern", Vector3i(s.x, s.y, s.z - 1), 1)
	return dress("beveled_arch_lantern", Vector3i(s.x - 1, s.y, s.z), 0)


func _ramp_cells(s: Vector3i, dir: Vector2i, to_y: int) -> Array:
	## The standing spots of a stair down from s (one block down every two
	## steps, so it walks both ways) until it reaches to_y.
	var out: Array = []
	var n := (s.y - to_y) * 2
	for i in range(1, n + 1):
		out.append(Vector3i(s.x + dir.x * i, s.y - (i + 1) / 2, s.z + dir.y * i))
	return out


func _ramp_end(s: Vector3i, dir: Vector2i, to_y: int) -> Vector3i:
	## Where the stair ends, or y = -1 if it can't be dug there.
	if to_y >= s.y:
		return Vector3i(0, -1, 0)
	var cells := _ramp_cells(s, dir, to_y)
	for c: Vector3i in cells:
		if c.x < 2 or c.x > HALF - 2 or c.z < 2 or c.z > SZ - 3 or c.y < 3 or not _far_from_base(c.x, c.z, 20.0):
			return Vector3i(0, -1, 0)
		for y in range(c.y - 1, c.y + 3):
			var id := at(c.x, y, c.z)
			if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.LADDER or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or id == Blocks.BEDROCK:
				return Vector3i(0, -1, 0)
		if _wet(c.x, c.y, c.z) or _wet(c.x, c.y + 1, c.z):
			return Vector3i(0, -1, 0)
	return cells[-1]


func _ramp(s: Vector3i, dir: Vector2i, to_y: int, plug: int) -> void:
	## Dig the stair (2 high, 1 wide, a solid step under every spot), then plug
	## its top with loose dirt and scuff a dirt patch round the opening: the
	## sign that something is down there.
	var cells := _ramp_cells(s, dir, to_y)
	for c: Vector3i in cells:
		put(c.x, c.y, c.z, Blocks.AIR)
		put(c.x, c.y + 1, c.z, Blocks.AIR)
		if Blocks.SOLID[at(c.x, c.y - 1, c.z)] == 0:
			put(c.x, c.y - 1, c.z, Blocks.STONE)
	for i in mini(plug, cells.size()):
		var c: Vector3i = cells[i]
		for y in [c.y, c.y + 1]:
			if y <= s.y - 1:
				put(c.x, y, c.z, Blocks.DIRT)
	if plug > 0:
		for i in range(0, 3):
			var p := Vector2(s.x + dir.x * (i + 1), s.z + dir.y * (i + 1))
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if absi(dx) + absi(dz) == 2 and rng.randf() < 0.6:
						continue
					var x := int(p.x) + dx
					var z := int(p.y) + dz
					var id := at(x, s.y - 1, z)
					if Blocks.SOLID[id] == 1 and not _sacred(id) and at(x, s.y, z) == Blocks.AIR:
						put(x, s.y - 1, z, Blocks.DIRT)


func _room_box(end: Vector3i, dir: Vector2i, w: int, d: int, h: int) -> Array:
	## The corners (inside) of a room ahead of a stair's end.
	var side := Vector2i(absi(dir.y), absi(dir.x))
	var a := Vector3i(end.x + dir.x, end.y, end.z + dir.y) - Vector3i(side.x, 0, side.y) * (w / 2)
	var b := a + Vector3i(dir.x * (d - 1), 0, dir.y * (d - 1)) + Vector3i(side.x, 0, side.y) * (w - 1)
	return [Vector3i(mini(a.x, b.x), end.y, mini(a.z, b.z)), Vector3i(maxi(a.x, b.x), end.y + h - 1, maxi(a.z, b.z))]


func _room_ok(end: Vector3i, dir: Vector2i, w: int, d: int, h: int) -> bool:
	## Room for a hidden room there: in bounds, dry, away from the base, and
	## mostly solid now (so it really is hidden, not a hole in something).
	var r := _room_box(end, dir, w, d, h)
	var solid := 0
	var all := 0
	for y in range(r[0].y - 1, r[1].y + 2):
		for z in range(r[0].z - 1, r[1].z + 2):
			for x in range(r[0].x - 1, r[1].x + 2):
				if x < 1 or x > HALF - 2 or z < 1 or z > SZ - 2 or y < 2 or not _far_from_base(x, z, 20.0):
					return false
				var id := at(x, y, z)
				if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.LADDER or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or id == Blocks.BEDROCK and y > 0:
					return false
				all += 1
				solid += Blocks.SOLID[id]
	return solid >= all * 0.7


func _room(end: Vector3i, dir: Vector2i, w: int, d: int, h: int) -> Array:
	var r := _room_box(end, dir, w, d, h)
	box(r[0].x, r[0].y, r[0].z, r[1].x, r[1].y, r[1].z, Blocks.AIR)
	for z in range(r[0].z, r[1].z + 1):
		for x in range(r[0].x, r[1].x + 1):
			if Blocks.SOLID[at(x, r[0].y - 1, z)] == 0:
				put(x, r[0].y - 1, z, Blocks.STONE)
	return r


func _dry_line(a: Vector3, b: Vector3) -> bool:
	## A flat 2-high, 1-wide tunnel from a to b would stay clear of water, lava,
	## ladders and the base.
	var steps := ceili(maxf(absf(b.x - a.x), absf(b.z - a.z)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1))
		var x := floori(p.x)
		var z := floori(p.z)
		var y := floori(p.y)
		if x < 1 or z < 1 or z > SZ - 2 or (x < HALF and not _far_from_base(x, z, 20.0)):
			return false
		for yy in range(y - 1, y + 3):
			var id := at(x, yy, z)
			if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.LADDER or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED:
				return false
		if _wet(x, y, z) or _wet(x, y + 1, z):
			return false
	return true


func _settlement() -> void:
	## A rat settlement in a cave chamber deep under the map: matchbox huts, a
	## storeroom, a scrap workshop, lanterns, a shrine; tunnels on to the
	## nearest caves.
	var b := MapGenerator.base_center(0)
	for room: Vector3 in pick_n(cave_rooms, cave_rooms.size()):
		if Vector2(room.x - b.x, room.z - b.z).length() < 36.0 or room.y > cave_top() - 4:
			continue
		var y := maxi(5, floori(room.y) - 2)
		var x0 := floori(room.x) - 6
		var z0 := floori(room.z) - 5
		var x1 := x0 + 12
		var z1 := z0 + 10
		if x0 < 2 or x1 > HALF - 2 or z0 < 2 or z1 > SZ - 3:
			continue
		var dry := true
		for yy in range(y - 1, y + 6):
			for z in range(z0 - 1, z1 + 2):
				for x in range(x0 - 1, x1 + 2):
					var id := at(x, yy, z)
					dry = dry and id != Blocks.WATER and id != Blocks.LAVA and id != Blocks.BASE_BLUE and id != Blocks.BASE_RED
		if not dry:
			continue
		var chimney := _chimney_spot(x0, y, z0, x1, z1)   # (a settlement always has its way up to the floor)
		if chimney.y < 0:
			continue
		box(x0, y, z0, x1, y + 4, z1, Blocks.AIR)
		box(x0, y - 1, z0, x1, y - 1, z1, Blocks.STONE)
		# matchbox huts in three corners, doors toward the middle
		var corners := [[x0, z0, 1], [x1 - 3, z0, 1], [x0, z1 - 3, -1]]
		for c: Array in corners:
			var hx: int = c[0]
			var hz: int = c[1]
			var col: int = pick([RED, BLUE, YELLOW, GREEN])
			shell(hx, y, hz, hx + 3, y + 2, hz + 3, paint(col))
			box(hx, y + 2, hz, hx + 3, y + 2, hz + 3, paint(WHITE))          # (the striker strip roof)
			var dz: int = hz + 3 if int(c[2]) > 0 else hz
			box(hx + 1, y, dz, hx + 2, y + 1, dz, Blocks.AIR)               # the door
			put(hx + 1, y, hz + 1 if int(c[2]) > 0 else hz + 2, paint(pick(SHREDS["fabric"])))   # a bed
		# the storeroom bench (cheese) and the workshop heap (scrap)
		box(x1 - 3, y, z1, x1, y, z1, Blocks.WOOD)
		put(x1 - 2, y + 1, z1, Blocks.CHEESE)
		put(x1, y + 1, z1, Blocks.CHEESE)
		jumble(x1 - 1, y, z1 - 3, x1, y, z1 - 2, [Blocks.AIR], {Blocks.SCRAP: 4, Blocks.WOOD: 1}, 0)
		# lanterns round the square, a shrine at its head
		for p: Vector2i in [Vector2i(x0 + 5, z0 + 2), Vector2i(x1 - 5, z1 - 2), Vector2i(x0 + 5, z1 - 2), Vector2i(x1 - 5, z0 + 2)]:
			lantern(p.x, y, p.y)
		# streets out to the caves
		var others: Array = cave_rooms.duplicate()
		others.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.distance_to(room) < q.distance_to(room))
		var linked := 0
		for o: Vector3 in others:
			if linked >= 2 or o.distance_to(room) < 1.0:
				continue
			if _dry_line(Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0), Vector3(o.x, y, o.z)):
				walk_tunnel(Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0), Vector3(o.x, y, o.z), 2, 0)
				linked += 1
		walk_tunnel(Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0), Vector3(room.x, y, room.z), 2, 0)
		# and a road to the foot of the nearest shaft down from the floor, so
		# the settlement is always somewhere you can walk to
		var feet: Array = cave_feet.duplicate()
		var mid := Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0)
		feet.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.distance_to(mid) < q.distance_to(mid))
		for foot: Vector3 in feet:
			if _dry_line(Vector3(x1 + 1, y, (z0 + z1) / 2.0), foot):
				walk_tunnel(Vector3(x1, y, (z0 + z1) / 2.0), foot, 2, 0)
				break
		box(x0 + 1, y, z0 + 4, x1 - 4, y + 4, z1 - 4, Blocks.AIR)   # (the square, clear of the roads' leftovers)
		# the shrine at its head: the carved altar between two lantern arches
		# (the old matchbox altar if there's no room for it)
		var sx := (x0 + x1) / 2
		var sz := (z0 + z1) / 2
		if stamp_ok("cheese_shrine_altar", Vector3i(sx - 1, y, sz)):
			stamp_microvoxel_prop("cheese_shrine_altar", Vector3i(sx - 1, y, sz))
			for ax: int in [sx - 5, sx + 3]:
				if stamp_ok("beveled_arch_lantern", Vector3i(ax, y, sz + 1)):
					stamp_microvoxel_prop("beveled_arch_lantern", Vector3i(ax, y, sz + 1))
		else:
			curio(sx, y, sz, "shrine")
		box(chimney.x, y, chimney.z, chimney.x + 1, chimney.y - 2, chimney.z + 1, Blocks.AIR)
		ladder(chimney.x, chimney.z, y, chimney.y - 2)
		box(chimney.x, chimney.y - 1, chimney.z, chimney.x + 1, chimney.y - 1, chimney.z + 1, Blocks.DIRT)
		secrets.append(["chimney", Vector3i(chimney.x + 1, chimney.y, chimney.z + 1)])
		secrets.append(["settlement", Vector3i((x0 + x1) / 2 + 2, y, (z0 + z1) / 2)])
		return


func _chimney_spot(x0: int, y: int, z0: int, x1: int, z1: int) -> Vector3i:
	## Where the settlement's way up goes: a 2 x 2 ladder shaft from its square
	## to the floor above (x, the floor's height, z), its top to be plugged with
	## loose dirt; y = -1 if there's nowhere dry for one.
	var mx := (x0 + x1) / 2
	var mz := (z0 + z1) / 2
	for k in 40:
		var x := rng.randi_range(x0 + 1, x1 - 5)
		var z := rng.randi_range(z0 + 4, z1 - 5)
		if absi(x - mx) <= 2 and absi(z - mz) <= 2:
			continue
		var top := _secret_floor(x, z)
		if top < 0 or top - y < 6 or not _far_from_base(x, z, 21.0) or _walk.is_empty() or _walk[Arenas._idx(Vector3i(x + 1, top, z + 1))] == 0:
			continue
		var dry := true
		for yy in range(y, top):
			for dz in range(-1, 3):
				for dx in range(-1, 3):
					var id := at(x + dx, yy, z + dz)
					dry = dry and id != Blocks.WATER and id != Blocks.LAVA and id != Blocks.LADDER and id != Blocks.BASE_BLUE and id != Blocks.BASE_RED
		if dry and not _wet(x, top - 1, z) and not _wet(x + 1, top - 1, z + 1):
			return Vector3i(x, top, z)
	return Vector3i(0, -1, 0)


# ---------------------------------------------------------------- map gizmos
# Gizmos that come with the map (MapGizmos, scripts/match/map_gizmos.gd):
# each is written into team 0's half and recorded here; Arenas.generate
# turns every record round for the other half (team 0's become team 1's,
# neutral ones stay neutral) and stamps the blocks again after the caves are
# dug, so a shaft can never break one. Ownership: 0 / 1 a team's (its tint,
# its durability), NEUTRAL anyone's (hazard-yellow tape, rebuilds itself).

const NEUTRAL := -1
var map_gizmos: Array = []   # Dictionary records (MapGizmos.KINDS), team 0's half


func mg_block(c: Vector3i, id: int, own := 0, group := "") -> void:
	## One gizmo block (a spring, a belt square, a highway plank, a gate...).
	if c.x >= HALF:
		return
	put(c.x, c.y, c.z, id)
	map_gizmos.append({"kind": "block", "cell": c, "block": id, "own": own, "group": group})


func mg_belt(from: Vector3i, dir: Vector3i, n: int, own := 0, group := "") -> Array[Vector3i]:
	## A straight conveyor run of n squares from `from` along dir (one of the
	## four sides), laid on the floor; returns its cells.
	var id := Blocks.CONV_XP
	if dir.x < 0:
		id = Blocks.CONV_XN
	elif dir.z > 0:
		id = Blocks.CONV_ZP
	elif dir.z < 0:
		id = Blocks.CONV_ZN
	var out: Array[Vector3i] = []
	for i in n:
		var c := from + dir * i
		if c.x >= HALF:
			break
		mg_block(c, id, own, group)
		out.append(c)
	return out


func mg_highway(x0: int, z0: int, x1: int, z1: int, y: int, own := 0) -> void:
	## A plank road laid on the floor whose walking level is y.
	for z in range(mini(z0, z1), maxi(z0, z1) + 1):
		for x in range(mini(x0, x1), mini(maxi(x0, x1), HALF - 1) + 1):
			if Blocks.SOLID[at(x, y - 1, z)] == 1:
				mg_block(Vector3i(x, y, z), Blocks.HIGHWAY, own)


func mg_machine(c: Vector3i, id: int, yaw: float, own := 0) -> void:
	## A siege machine (CANNON, CRANE, DOZER) parked in the map.
	if c.x >= HALF:
		return
	put(c.x, c.y, c.z, id)
	map_gizmos.append({"kind": "machine", "cell": c, "block": id, "own": own, "yaw": yaw})


func mg_zip(a: Vector3i, a_support: Vector3i, b: Vector3i, b_support: Vector3i, own := NEUTRAL) -> void:
	## A Clothespin Zip-Line pinned between two faces (a pin cell and the
	## solid block it is stuck into). The pins are put on at match start.
	if a.x >= HALF or b.x >= HALF:
		return
	put(a.x, a.y, a.z, Blocks.AIR)
	put(b.x, b.y, b.z, Blocks.AIR)
	map_gizmos.append({"kind": "zip", "a": a, "as": a_support, "b": b, "bs": b_support, "own": own})


func mg_printer(entrance: Vector3i, exit: Vector3i, own := 0, group := "", style := "") -> void:
	## A team's teleporter pair (a printer, a pneumatic tube, a beaker...): the
	## pads stand on the floor; `style` picks its own sound ("beaker").
	if entrance.x >= HALF or exit.x >= HALF:
		return
	put(entrance.x, entrance.y, entrance.z, Blocks.TELE_IN_BLUE)
	put(exit.x, exit.y, exit.z, Blocks.TELE_OUT_BLUE)
	map_gizmos.append({"kind": "tele", "in": entrance, "out": exit, "own": own, "group": group, "style": style})


func mg_lever(c: Vector3i, group: String, what: String) -> void:
	## A sabotage lever standing at c (a cell a rat can stand in, next to the
	## gizmos it works): one bonk reverses every belt in `group` ("belt") or
	## scrambles the teleporters in it ("tele"). Anyone may pull it. It is
	## drawn, not built: nothing can dig it away.
	if c.x >= HALF:
		return
	map_gizmos.append({"kind": "lever", "cell": c, "group": group, "what": what})


func restamp_gizmos() -> void:
	## (after the caves and secrets) Put every map gizmo's blocks back and
	## clear headroom round the levers.
	for r: Dictionary in map_gizmos:
		match String(r["kind"]):
			"block", "machine":
				var c: Vector3i = r["cell"]
				put(c.x, c.y, c.z, int(r["block"]))
			"tele":
				var a: Vector3i = r["in"]
				var b: Vector3i = r["out"]
				put(a.x, a.y, a.z, Blocks.TELE_IN_BLUE)
				put(b.x, b.y, b.z, Blocks.TELE_OUT_BLUE)
			"zip":
				for k: String in ["a", "b"]:
					var p: Vector3i = r[k]
					put(p.x, p.y, p.z, Blocks.AIR)


func dirt_hatch(x: int, z: int, floor_y: int, bottom_y: int) -> void:
	## A floor dirt patch (the dirt rule: something is under it): a 2 x 2
	## ladder shaft from the floor at floor_y - 1 down to bottom_y, its top
	## plugged with loose dirt. Dig one block and climb down.
	box(x, bottom_y, z, x + 1, floor_y - 2, z + 1, Blocks.AIR)
	ladder(x, z, bottom_y, floor_y - 2)
	box(x, floor_y - 1, z, x + 1, floor_y - 1, z + 1, Blocks.DIRT)
