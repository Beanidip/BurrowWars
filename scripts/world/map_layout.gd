class_name MapLayout
## Where the two bases and the spawn points of the map in play are.
##
## Every generated map and arena has them in the same two corners (reset()).
## A map made in the level editor (LevelEditor, Free Build) can move them:
## its save keeps pack() under "layout" (MapExtra), Match.setup puts it back,
## and players online get it in the match settings and in snapshots ("ly").
##
## MapGenerator.base_zone, base_center, approach_point, spawn_yaw... all read
## from here, so everything that asks for a base finds the moved one. There is
## one map in play at a time, so this is static. The generators build for the
## standard corners: Main and Match.setup reset() before any map is made.
##
## Blue's base stays on the west half (x < 64) and Red's on the east half: the
## Setup Phase wall and the bots count on it.

const DEF_BASE: Array[Vector3i] = [Vector3i(6, 32, 6), Vector3i(114, 32, 114)]   # (MapGenerator.BASE_MIN, GROUND and their 180-degree twin)
const DEF_TURN: Array[int] = [3, 1]        # quarter turns of yaw: the way out of each base
const MAX_SPAWNS := 16                      # a team
const LOW := 5                              # the lowest and highest floor a base may have
const HIGH := VoxelWorld.SY - 12

static var base: Array[Vector3i] = DEF_BASE.duplicate()   # each platform's lowest corner, at standing height
static var turn: Array[int] = DEF_TURN.duplicate()
static var spawns: Array = [[], []]                       # per team: [[feet cell, yaw], ...]; none = the base's own


static func reset() -> void:
	base = DEF_BASE.duplicate()
	turn = DEF_TURN.duplicate()
	spawns = [[], []]


static func moved() -> bool:
	return base != DEF_BASE or turn != DEF_TURN


static func custom() -> bool:
	return moved() or not (spawns[0] as Array).is_empty() or not (spawns[1] as Array).is_empty()


static func pack() -> Dictionary:
	## {} for the standard layout.
	if not custom():
		return {}
	return {"base": Array(base), "turn": Array(turn), "spawns": spawns.duplicate(true)}


static func unpack(raw: Variant) -> void:
	## The layout from a save or off the wire: checked, and anything wrong with
	## the bases gives the standard ones. {} or null: the standard layout.
	reset()
	if not (raw is Dictionary):
		return
	var b: Variant = (raw as Dictionary).get("base")
	var t: Variant = (raw as Dictionary).get("turn")
	if b is Array and t is Array and (b as Array).size() == 2 and (t as Array).size() == 2 \
			and b[0] is Vector3i and b[1] is Vector3i and t[0] is int and t[1] is int \
			and base_ok(0, b[0]) and base_ok(1, b[1]):
		base = [b[0], b[1]]
		turn = [posmod(t[0], 4), posmod(t[1], 4)]
	var s: Variant = (raw as Dictionary).get("spawns")
	if s is Array and (s as Array).size() == 2:
		for team in 2:
			if not (s[team] is Array):
				continue
			for e: Variant in s[team]:
				if (spawns[team] as Array).size() < MAX_SPAWNS and e is Array and (e as Array).size() == 2 and e[0] is Vector3i \
						and VoxelWorld.in_bounds(e[0]) and e[1] is float and is_finite(e[1]):
					(spawns[team] as Array).append([e[0], e[1]])


static func base_ok(team: int, at: Vector3i) -> bool:
	## May that team's platform have its lowest corner here? (On its own half,
	## clear of the middle wall and of the map's edge.)
	var size := MapGenerator.BASE_SIZE
	var x := at.x if team == 0 else VoxelWorld.SX - size - at.x
	return x >= 2 and x + size <= MapGenerator.HALF - 3 and at.z >= 2 and at.z + size <= VoxelWorld.SZ - 2 \
		and at.y >= LOW and at.y <= HIGH


static func twin(at: Vector3i) -> Vector3i:
	## The lowest corner of the same platform turned round onto the other half.
	return Vector3i(VoxelWorld.SX - MapGenerator.BASE_SIZE - at.x, at.y, VoxelWorld.SZ - MapGenerator.BASE_SIZE - at.z)


static func mirror() -> void:
	## Red gets Blue's layout, turned round.
	base[1] = twin(base[0])
	turn[1] = posmod(turn[0] + 2, 4)
	spawns[1] = (spawns[0] as Array).map(func(e: Array) -> Array: return [MapGenerator.rot_cell(e[0]), wrapf(float(e[1]) + PI, -PI, PI)])


static func way(team: int) -> Vector3:
	## Out of that base.
	var a := turn[team] * PI * 0.5
	return Vector3(-roundf(sin(a)), 0, -roundf(cos(a)))


static func base_cells(world: VoxelWorld, team: int) -> Dictionary:
	## The base as blocks: cell -> block (platform, four posts, the ring on
	## top, clear air inside, and earth where there is none underneath).
	var out := {}
	var o := base[team]
	var id := Blocks.BASE_BLUE if team == 0 else Blocks.BASE_RED
	var last := MapGenerator.BASE_SIZE - 1
	for x in last + 1:
		for z in last + 1:
			for y in range(-4, -1):
				var under := o + Vector3i(x, y, z)
				if under.y >= 1 and Blocks.SOLID[world.get_cell(under)] == 0:
					out[under] = Blocks.DIRT
			out[o + Vector3i(x, -1, z)] = id
			var edge := x == 0 or x == last or z == 0 or z == last
			var post := (x == 0 or x == last) and (z == 0 or z == last)
			for y in 6:
				out[o + Vector3i(x, y, z)] = id if (post and y < 4) or (edge and y == 4) else Blocks.AIR
	return out
