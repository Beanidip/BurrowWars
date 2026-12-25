class_name Arenas
## The themed arenas picked from the map dropdown (Game Setup > Map): fifteen
## handmade settings at rat scale and the Showroom (a labelled catalogue of
## every block, gizmo, machine, tool and prop), playable in every mode. Each is built by a
## script in scripts/world/arenas/ (an ArenaKit) and run through generate():
##
##   1. the arena builds team 0's half; its rng (from the match seed) picks
##      among handpicked spots for the details that change every match
##   2. both base platforms are stamped in (the fixed corners every mode uses)
##   3. cheese and scrap are topped up to what the match needs
##   4. the half is turned 180 degrees onto the other half: both teams get
##      identical terrain, resources, hazards and routes, whatever the roll
##   5. liquids are sealed into their banks
##   6. Mechanical Menagerie: one of the two bases is picked at random for the
##      colony (the map is turned round so it is team 0's corner) and nest
##      sites are chosen around the other one, each with a walking route to
##      the colony's vault
##
## The host builds the map; online players are sent the finished world
## (NetClient), so everyone - late joiners included - gets the same layout
## and every change made to it since.

const LIST := [
	["house", "Inside a House", preload("res://scripts/world/arenas/house.gd")],
	["garden", "Garden", preload("res://scripts/world/arenas/garden.gd")],
	["sewer", "Underground Sewer", preload("res://scripts/world/arenas/sewer.gd")],
	["ocean", "Volcanic Ocean", preload("res://scripts/world/arenas/ocean.gd")],
	["dumpster", "Giant Dumpster", preload("res://scripts/world/arenas/dumpster.gd")],
	["kitchen", "Giant Kitchen", preload("res://scripts/world/arenas/kitchen.gd")],
	["basement", "Stoner's Basement", preload("res://scripts/world/arenas/basement.gd")],
	["cabin", "Cabin in the Woods", preload("res://scripts/world/arenas/cabin.gd")],
	["mushroom", "Mushroom Forest", preload("res://scripts/world/arenas/mushroom.gd")],
	["pinball", "Pinball Arcade", preload("res://scripts/world/arenas/pinball.gd")],
	["rat_metropolis", "Rat Metropolis", preload("res://scripts/world/arenas/rat_metropolis.gd")],
	["cheese_moon", "The Cheese Moon", preload("res://scripts/world/arenas/cheese_moon.gd")],
	["the_bedroom", "The Bedroom", preload("res://scripts/world/arenas/the_bedroom.gd")],
	["the_office_desk", "The Office Desk", preload("res://scripts/world/arenas/the_office_desk.gd")],
	["blade_rat_city", "Blade-Rat City", preload("res://scripts/world/arenas/blade_rat_city.gd")],
	["checkout_lanes", "Checkout Lanes", preload("res://scripts/world/arenas/checkout_lanes.gd")],
	["laundromat", "The Laundromat", preload("res://scripts/world/arenas/laundromat.gd")],
	["mailroom", "The Mailroom", preload("res://scripts/world/arenas/mailroom.gd")],
	["garage_workbench", "Garage Workbench", preload("res://scripts/world/arenas/garage_workbench.gd")],
	["science_lab", "The Science Lab", preload("res://scripts/world/arenas/science_lab.gd")],
	["toy_train_table", "The Toy Train Table", preload("res://scripts/world/arenas/toy_train_table.gd")],
	["bowling_alley", "The Bowling Alley", preload("res://scripts/world/arenas/bowling_alley.gd")],
	["attic_craft_table", "The Attic Craft Table", preload("res://scripts/world/arenas/attic_craft_table.gd")],
	["starter_island", "Starter Island", preload("res://scripts/world/arenas/starter_island.gd")],
	["showroom", "The Showroom (one of everything)", preload("res://scripts/world/arenas/showroom.gd")],
	["prop_gallery", "The Prop Gallery (every map-pack prop)", preload("res://scripts/world/arenas/prop_gallery.gd")],
	# the map pack (scripts/world/arenas/pack/; their carved props: PackProps)
	["giant_kitchen_toaster", "Kitchen Counter: Toaster Wars", preload("res://scripts/world/arenas/pack/giant_kitchen_toaster.gd")],
	["bedroom_underbed", "Under the Bed", preload("res://scripts/world/arenas/pack/bedroom_underbed.gd")],
	["inside_house_cat_attack", "Living Room: Cat Attack", preload("res://scripts/world/arenas/pack/inside_house_cat_attack.gd")],
	["garden_gnome_cannon", "Garden: Gnome Cannons", preload("res://scripts/world/arenas/pack/garden_gnome_cannon.gd")],
	["office_desk_printer", "Office Desk: Printer Pads", preload("res://scripts/world/arenas/pack/office_desk_printer.gd")],
]
## The gizmo-first arenas (MapGizmos): built round the gizmos they come with.
const GIZMO_ARENAS := ["checkout_lanes", "laundromat", "mailroom", "garage_workbench", "science_lab", "toy_train_table", "bowling_alley", "attic_craft_table"]
## Gizmo Spotlight: the two hooks each arena is built round, shown under the
## Map pick in Game Setup ([icon id, label] twice).
const SPOTLIGHT := {
	"house": [["ladder", "Ladders"], ["spring", "Springs"]],
	"garden": [["spring", "Springs"], ["highway", "Highways"]],
	"sewer": [["conveyor", "Conveyors"], ["ladder", "Ladders"]],
	"ocean": [["zipline", "Ziplines"], ["spring", "Springs"]],
	"dumpster": [["spring", "Springs"], ["ladder", "Ladders"]],
	"kitchen": [["ladder", "Ladders"], ["aspring", "Angle Springs"]],
	"basement": [["ladder", "Ladders"], ["conveyor", "Conveyors"]],
	"cabin": [["ladder", "Ladders"], ["zipline", "Ziplines"]],
	"mushroom": [["ladder", "Ladders"], ["spring", "Springs"]],
	"pinball": [["spring", "Springs"], ["wallspring", "Wall Springs"]],
	"rat_metropolis": [["conveyor", "Conveyors"], ["highway", "Highways"]],
	"cheese_moon": [["spring", "Springs"], ["ladder", "Ladders"]],
	"the_bedroom": [["ladder", "Ladders"], ["zipline", "Ziplines"]],
	"the_office_desk": [["conveyor", "Conveyors"], ["teleporter", "Printers"]],
	"blade_rat_city": [["conveyor", "Conveyors"], ["zipline", "Ziplines"]],
	"checkout_lanes": [["conveyor", "Conveyors"], ["spring", "Springs"]],
	"laundromat": [["zipline", "Ziplines"], ["spring", "Springs"]],
	"mailroom": [["teleporter", "Teleporters"], ["dozer", "Bulldozer"]],
	"garage_workbench": [["cannon", "Cannons"], ["crane", "Crane"]],
	"science_lab": [["teleporter", "Beakers"], ["gate", "Gates"]],
	"toy_train_table": [["conveyor", "Train Track"], ["aspring", "Springs"]],
	"bowling_alley": [["highway", "Highways"], ["spring", "Springs"]],
	"attic_craft_table": [["zipline", "Ziplines"], ["crane", "Crane"]],
	"starter_island": [["catapult", "Catapults"], ["fan", "Fans"]],
	"showroom": [["spring", "Every gizmo"], ["cannon", "Machines"]],
	"prop_gallery": [["chisel", "Carved props"], ["pantograph", "Pantograph"]],
	"giant_kitchen_toaster": [["spring", "Springs"], ["ladder", "Ladders"]],
	"bedroom_underbed": [["ladder", "Ladders"], ["spring", "Springs"]],
	"inside_house_cat_attack": [["ladder", "Ladders"], ["wallspring", "Cat dodging"]],
	"garden_gnome_cannon": [["aspring", "Angle Springs"], ["ladder", "Ladders"]],
	"office_desk_printer": [["teleporter", "Printers"], ["ladder", "Ladders"]],
}
## Seconds the winners took for each cheese, 2 vs 2 with Normal bots (tests/dev/pace_probe.tscn, two matches
## each): how long a match on it lasts, for the setup page. Not in here: a generated map.
const CHEESE_SECONDS := {
	"garden": 23, "house": 30, "dumpster": 26, "ocean": 34, "basement": 17, "kitchen": 20,
	"sewer": 57, "cabin": 24, "mushroom": 25, "pinball": 21, "cheese_moon": 16, "the_bedroom": 20,
	"rat_metropolis": 38, "the_office_desk": 23, "blade_rat_city": 26, "checkout_lanes": 30, "laundromat": 27, "mailroom": 26,
	"science_lab": 25, "garage_workbench": 25, "toy_train_table": 19, "attic_craft_table": 22, "bowling_alley": 28, "starter_island": 23,
	"giant_kitchen_toaster": 21, "bedroom_underbed": 22, "inside_house_cat_attack": 23, "garden_gnome_cannon": 28, "office_desk_printer": 25,
}
const SIZE_SHARE: Array[float] = [1.8, 1.0, 0.65, 0.57, 0.5, 0.45, 0.45, 0.45]   # ...x this with 1, 2, 3... rats a team (1, 2, 3 and 5 were timed)
const SCRAP_SECONDS := 2.4         # a Scrap Race on a generated map: seconds for each scrap of the goal (6 matches)
const CAPTURE_SECONDS := 260.0     # Capture the Cheese there: seconds for each capture of the goal (4 matches)
const CHEESE_SECONDS_NEW := 42     # a generated map (24 matches): bigger, so the walks are longer
const NIGHT := ["blade_rat_city"]   # arenas played at night (GameSession: indigo sky, teal haze, moonlight)
## Modifiers an arena always plays with, whatever was ticked in Game Setup
## (Match.setup adds them).
const RULES := {
	"inside_house_cat_attack": ["cat_attack"],
}

const MIN_SCRAP_HALF := 60          # scrap blocks per half at least (a Scrap Race needs plenty)
const NEST_SLOTS := 10              # Menagerie: nest sites offered round the far base
const NEST_MIN := 8.0               # ...this far from its centre at least
const NEST_MAX := 30.0              # ...and at most

static var _cache: Dictionary = {}  # generate()'s arguments -> [world data, points of interest, result] (warm())
static var _cache_lock := Mutex.new()


static func ids() -> Array[String]:
	var out: Array[String] = []
	for a: Array in LIST:
		out.append(String(a[0]))
	return out


static func core_ids() -> Array[String]:
	## The fifteen handmade arenas, the Showroom and the Prop Gallery (not the map pack).
	var out: Array[String] = []
	for id in ids():
		if not is_pack(id):
			out.append(id)
	return out


static func pack_ids() -> Array[String]:
	var out: Array[String] = []
	for id in ids():
		if is_pack(id):
			out.append(id)
	return out


static func is_pack(id: String) -> bool:
	return not PackProps.set_of(id).is_empty()


static func forced_mutators(id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(RULES.get(id, []))
	return out


static func name_of(id: String) -> String:
	for a: Array in LIST:
		if a[0] == id:
			return String(a[1])
	return ""


static func spotlight(id: String) -> Array:
	## The arena's two Gizmo Spotlight tags ([icon id, label] each), or [].
	return SPOTLIGHT.get(id, [])


static func spotlight_text(id: String) -> String:
	## "Conveyors • Springs" (the tags' labels), or "".
	var parts: Array = []
	for t: Array in spotlight(id):
		parts.append(String(t[1]))
	return " • ".join(parts)


static func match_minutes(id: String, goal: int, team_size := 2) -> int:
	## About how long a Cheese Race to `goal` lasts there ("" = a generated map), in whole minutes.
	var share: float = SIZE_SHARE[clampi(team_size, 1, SIZE_SHARE.size()) - 1]
	return maxi(1, roundi(goal * share * float(CHEESE_SECONDS.get(id, CHEESE_SECONDS_NEW)) / 60.0))


static func night(id: String) -> bool:
	return NIGHT.has(id)


static func has(id: String) -> bool:
	return name_of(id) != ""


static func clear_cache() -> void:
	_cache_lock.lock()
	_cache.clear()
	_cache_lock.unlock()


static func warm(id: String, map_seed: int, cheese_at_least: int, menagerie: bool, routes: bool) -> void:
	## Build an arena into the cache (on a worker thread behind the loading
	## screen); the match's own generate() then just copies it.
	var w := VoxelWorld.new()
	w.visual = false
	generate(w, id, map_seed, cheese_at_least, menagerie, routes)
	w.free()


static func generate(world: VoxelWorld, id: String, map_seed: int, cheese_at_least := 0, menagerie := false, routes := false) -> Dictionary:
	## Build arena `id` into the world. Returns {"nests": [cells]} (Menagerie
	## nest sites round team 1's base; empty otherwise), {"secrets": [...]}
	## and, with `routes`, {"routes": , "routes_out": } (routes() from team 0's door) for
	## the bots. (The arena is the same turned round, so the colony always
	## takes team 0's corner: the other would play exactly the same.)
	var key := "%s:%d:%d:%s:%s" % [id, map_seed, cheese_at_least, menagerie, routes]
	_cache_lock.lock()
	var hit: Array = _cache.get(key, [])
	_cache_lock.unlock()
	if not hit.is_empty():
		world.data = (hit[0] as PackedByteArray).duplicate()
		world.points_of_interest.assign(hit[1])
		world.micro = (hit[3] as Dictionary).duplicate()   # (masks are replaced, never edited, so sharing them is safe)
		world.gates.clear()
		world.reindex()
		return hit[2]
	var built := _build(world, id, map_seed, cheese_at_least, menagerie, routes)
	_cache_lock.lock()
	if _cache.size() >= 2:
		_cache.clear()
	_cache[key] = [world.data.duplicate(), world.points_of_interest.duplicate(), built, world.micro.duplicate()]
	_cache_lock.unlock()
	return built


static func _build(world: VoxelWorld, id: String, map_seed: int, cheese_at_least: int, menagerie: bool, routes: bool) -> Dictionary:
	var script: GDScript = null
	for a: Array in LIST:
		if a[0] == id:
			script = a[2]
	if script == null:
		MapGenerator.generate(world, map_seed, cheese_at_least)
		return _ways(world, {"nests": [] as Array[Vector3i], "secrets": []}, RandomNumberGenerator.new() if menagerie else null, routes)
	var kit: ArenaKit = script.new()
	kit.w = world
	kit.arena_id = id
	kit.rng.seed = hash("%s:%d" % [id, map_seed])
	world.data.fill(Blocks.AIR)
	world.micro.clear()
	world.gates.clear()
	world.points_of_interest.clear()
	kit.box(0, 0, 0, ArenaKit.HALF - 1, 0, ArenaKit.SZ - 1, Blocks.BEDROCK)
	MapGenerator.build_stage = 0
	kit.build()
	MapGenerator.build_stage = 1
	kit.underground()   # (caves, ladder shafts, riches in the cave walls, small mushrooms)
	kit.restamp_gizmos()   # (the map's own gizmos, put back where a cave or secret cut through them)
	MapGenerator._base(world)
	_top_up(kit, Blocks.CHEESE, (cheese_at_least + 1) / 2)
	_top_up(kit, Blocks.SCRAP, MIN_SCRAP_HALF)
	MapGenerator.build_stage = 2
	MapGenerator._rotate_copy(world)
	MapGenerator._seal_liquids(world)
	world.reindex()
	# the rats' secrets in both halves ([kind, Vector3i a rat stands at]); the
	# copy is the 180-degree turn, and turning the map round only swaps the sets
	var secrets: Array = []
	for s: Array in kit.secrets:
		var c: Vector3i = s[1]
		secrets.append([s[0], c])
		secrets.append([s[0], Vector3i(ArenaKit.SX - 1 - c.x, c.y, ArenaKit.SZ - 1 - c.z)])
	var out := _ways(world, {"nests": [] as Array[Vector3i], "secrets": secrets, "map_gizmos": MapGizmos.both_halves(kit.map_gizmos), "caves": kit.cave_networks, "arteries": kit.cave_arteries, "shafts": kit.cave_feet.size(), "props": kit.props, "centre_pad": kit.centre_pad, "hollows": kit.get("hollows") if kit is PackArena else []}, kit.rng if menagerie else null, routes)
	# the Moon Cheese side pads: the first few a rat can walk to and back from
	# (all of them when no routes were worked out)
	var home: PackedInt32Array = out.get("routes", PackedInt32Array())
	var pads: Array[Vector3i] = []
	for p: Vector3i in kit.moon_pads:
		if pads.size() < ArenaKit.MOON_PADS and (home.is_empty() or home[_idx(p)] > 0):
			pads.append(p)
	out["moon_pads"] = pads
	return out


static func _ways(world: VoxelWorld, built: Dictionary, nest_rng: RandomNumberGenerator, routes: bool) -> Dictionary:
	## The ways round a built map: with `routes`, the bots' way home from team
	## 0's door; with `nest_rng` (a themed arena in the Menagerie), the nest
	## sites, which reuse that same walking field (see nest_sites).
	var home := PackedInt32Array()
	if routes:
		var both := routes(world, Vector3i(MapGenerator.approach_point(0).floor()))
		home = both[0]
		built["routes"] = home
		built["routes_out"] = both[1]
	if nest_rng != null:
		built["nests"] = nest_sites(world, nest_rng, home)
	return built


static func _count_half(world: VoxelWorld, id: int) -> int:
	var n := 0
	var i := world.data.find(id)
	while i >= 0:
		if i % VoxelWorld.SX < MapGenerator.HALF:
			n += 1
		i = world.data.find(id, i + 1)
	return n


static func _top_up(kit: ArenaKit, id: int, half_target: int) -> void:
	## Turn buried dirt / stone (or the arena's own stash material) into `id`
	## until the half holds enough, spread over the whole half and kept well
	## away from the base. The copy then gives the other team the same.
	var have := _count_half(kit.w, id)
	var into: Array = [Blocks.DIRT, Blocks.STONE] + kit.extra_resources()
	var guard := 0
	while have < half_target and guard < half_target * 80 + 600:
		guard += 1
		var x := kit.rng.randi_range(2, ArenaKit.HALF - 2)
		var z := kit.rng.randi_range(2, ArenaKit.SZ - 3)
		if Vector2(x - 10, z - 10).length() < 18.0:
			continue
		var y := kit.rng.randi_range(2, ArenaKit.SY - 4)
		if into.has(kit.at(x, y, z)) and _buried(kit, x, y, z):
			kit.put(x, y, z, id)
			have += 1


static func _buried(kit: ArenaKit, x: int, y: int, z: int) -> bool:
	## Touching open air on exactly one side (set into a wall or floor, so it
	## shows but doesn't float).
	var open := 0
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		if Blocks.SOLID[kit.at(x + d.x, y + d.y, z + d.z)] == 0:
			open += 1
	return open == 1


static func nest_sites(world: VoxelWorld, rng: RandomNumberGenerator, home := PackedInt32Array()) -> Array[Vector3i]:
	## Menagerie nest sites round the far base (team 1's corner): open floor,
	## outside both bases, each with a walking route to the colony's vault.
	## (The vault's route to the far base, turned round, is the far base's
	## route to the vault - the map is symmetric - so a nest needs only to be
	## somewhere a walker gets to from the far base and back again.)
	var far := MapGenerator.base_center(1)
	var out: Array[Vector3i] = []
	var far_door := _settle(world, Vector3i(MapGenerator.approach_point(1).floor()))
	var vault_door := _settle(world, Vector3i(MapGenerator.approach_point(0).floor()))
	if far_door.y < 0 or vault_door.y < 0:
		return out
	# (out from the far base and back again on foot. `home`, the vault's own
	# field, is the very same set whenever the far door is in it: places you
	# can walk both ways between - so it is used rather than built again)
	var near_far := home if not home.is_empty() and home[_idx(far_door)] > 0 else routes_home(world, far_door)
	if near_far[_idx(vault_door)] == 0:
		return out   # (no route between the bases at all: no nests)
	var cands: Array[Vector3i] = []
	for z in range(int(far.z - NEST_MAX), int(far.z + NEST_MAX) + 1):
		for x in range(int(far.x - NEST_MAX), int(far.x + NEST_MAX) + 1):
			var dist := Vector2(x - far.x, z - far.z).length()
			if dist < NEST_MIN or dist > NEST_MAX:
				continue
			for y in range(2, VoxelWorld.SY - 3):
				var c := Vector3i(x, y, z)
				if not _standable(world, c) or not passable(world.get_cell(c + Vector3i.UP)):
					continue
				if MapGenerator.in_any_base(c, 3.0) or world.get_cell(c) != Blocks.AIR:
					continue
				if near_far[_idx(c)] > 0:
					cands.append(c)
	if cands.is_empty():
		return out
	out.append(cands[rng.randi() % cands.size()])
	while out.size() < NEST_SLOTS:
		# the candidate furthest from those already chosen: spread round the base
		var best := cands[0]
		var best_d := -1.0
		for i in range(0, cands.size(), 3):
			var c: Vector3i = cands[i]
			var md := 1e9
			for o: Vector3i in out:
				md = minf(md, Vector3(c - o).length())
			if md > best_d:
				best_d = md
				best = c
		if best_d < 4.0:
			break
		cands.erase(best)
		out.append(best)
	return out


static func walks_to(world: VoxelWorld, from: Vector3i, goal: Vector3, within: float, budget := 1 << 30) -> bool:
	## A short search on foot from `from` to anywhere within `within` of goal.
	var seen := {}
	var queue: Array[Vector3i] = [from]
	seen[from] = true
	var head := 0
	while head < queue.size() and head < budget:
		var c := queue[head]
		head += 1
		if Vector3(c).distance_to(goal) <= within:
			return true
		for d: Vector3i in DIRS:
			var n := _move(world, c, d)
			if n.y >= 0 and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return false


# ---------------------------------------------------------------- walking routes
# A rat (or a machine) on foot, carrying cheese: walks, steps up one block,
# drops any height, climbs ladders and swims; never digs, builds or double
# jumps. Used to check every arena's routes, and to choose nest sites.

static func _idx(c: Vector3i) -> int:
	return c.x + VoxelWorld.SX * (c.z + VoxelWorld.SZ * c.y)


static func passable(id: int) -> bool:
	return Blocks.SOLID[id] == 0 and id != Blocks.LAVA


static func _standable(world: VoxelWorld, c: Vector3i) -> bool:
	var id := world.get_cell(c)
	if not passable(id):
		return false
	if id == Blocks.LADDER or id == Blocks.WATER:
		return true
	var below := world.get_cell(c + Vector3i.DOWN)
	return Blocks.SOLID[below] == 1 or below == Blocks.LADDER


static func _move(world: VoxelWorld, c: Vector3i, d: Vector3i) -> Vector3i:
	## Where a step from c in direction d (sideways, or up / down a ladder or
	## through water) ends; Vector3i(-1, -1, -1) when it can't be taken.
	const NONE := Vector3i(-1, -1, -1)
	if d.y != 0:
		var here := world.get_cell(c)
		var n := c + d
		if n.y >= VoxelWorld.SY:
			return NONE
		if d.y > 0 and (here == Blocks.LADDER or here == Blocks.WATER) and passable(world.get_cell(n)):
			return n if _standable(world, n) or world.get_cell(n) == Blocks.AIR else NONE
		if d.y < 0 and n.y >= 1 and passable(world.get_cell(n)):
			# down a ladder, or diving: to the next spot to stand below
			var y := n.y
			while y >= 1:
				var f := Vector3i(n.x, y, n.z)
				if not passable(world.get_cell(f)):
					return NONE
				if _standable(world, f):
					return f
				y -= 1
		return NONE
	var n := c + d
	if not VoxelWorld.in_bounds(n):
		return NONE
	if passable(world.get_cell(n)):
		if _standable(world, n):
			return n
		var y := n.y - 1
		while y >= 1:   # off an edge: fall to whatever is below
			var f := Vector3i(n.x, y, n.z)
			if not passable(world.get_cell(f)):
				return NONE   # (lava, or nothing: never fall into lava)
			if _standable(world, f):
				return f
			y -= 1
		return NONE
	# a step up: one block, with head room over both
	var up := n + Vector3i.UP
	if passable(world.get_cell(c + Vector3i.UP)) and passable(world.get_cell(up)) and _standable(world, up):
		return up
	return NONE


const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]


static func reach(world: VoxelWorld, from: Array[Vector3i]) -> PackedByteArray:
	## Every standing spot reachable on foot from `from`. 1 = reachable, by _idx().
	var seen := PackedByteArray()
	seen.resize(VoxelWorld.SX * VoxelWorld.SY * VoxelWorld.SZ)
	var queue := PackedInt32Array()
	for c in from:
		var s := _settle(world, c)
		if s.y >= 0 and seen[_idx(s)] == 0:
			seen[_idx(s)] = 1
			queue.append(_idx(s))
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var c := Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ)
		for d: Vector3i in DIRS:
			var n := _move(world, c, d)
			if n.y >= 0 and seen[_idx(n)] == 0:
				seen[_idx(n)] = 1
				queue.append(_idx(n))
	return seen


static func routes_home(world: VoxelWorld, start: Vector3i) -> PackedInt32Array:
	return routes(world, start)[0]


static func routes(world: VoxelWorld, start: Vector3i) -> Array[PackedInt32Array]:
	## The walking routes of a map, two fields by _idx(): [home, out].
	## out: 1 + the _idx() of the cell before it on a shortest walk out from
	## `start` (0: can't be reached; `start` comes from itself). Bots climbing to
	## a Moon Cheese follow it (Match.out_field).
	## home: every standing spot you can walk to from `start` AND walk back from:
	## 0 = no, otherwise 1 + the steps it takes to walk back to `start` (by
	## _idx()). The walk out records each step taken, then the steps are
	## followed backwards from `start`. The bots carrying cheese home on an
	## arena follow this downhill (Match.home_field).
	var n_cells := VoxelWorld.SX * VoxelWorld.SY * VoxelWorld.SZ
	var seen := PackedByteArray()
	seen.resize(n_cells)
	var out := PackedInt32Array()
	out.resize(n_cells)
	var into := PackedInt32Array()       # the last step recorded arriving at each cell (-1 none)...
	into.resize(n_cells)
	into.fill(-1)
	var step_from := PackedInt32Array()  # ...and per step: where it came from, the step before it into the same cell
	var step_next := PackedInt32Array()
	var dist := PackedInt32Array()
	dist.resize(n_cells)
	var s := _settle(world, start)
	if s.y < 0:
		return [dist, out]
	var queue := PackedInt32Array([_idx(s)])
	seen[_idx(s)] = 1
	out[_idx(s)] = _idx(s) + 1
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var c := Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ)
		for d: Vector3i in DIRS:
			var n := _move(world, c, d)
			if n.y < 0:
				continue
			var j := _idx(n)
			step_from.append(i)
			step_next.append(into[j])
			into[j] = step_from.size() - 1
			if seen[j] == 0:
				seen[j] = 1
				out[j] = i + 1
				queue.append(j)
	dist[_idx(s)] = 1
	queue = PackedInt32Array([_idx(s)])
	head = 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		var e := into[here]
		while e >= 0:
			var p := step_from[e]
			if dist[p] == 0:
				dist[p] = dist[here] + 1
				queue.append(p)
			e = step_next[e]
	return [dist, out]


static func dig_to_hollow(world: VoxelWorld, c: Vector3i, reach := 10) -> int:
	## The fewest blocks of dirt (or the resources the rats left in it) a rat
	## standing at c has to dig to break into a hollow at least 3 below its
	## feet, going down from where it stands, or -1. (Loose dirt on a floor
	## means something's under it: this measures that it is.)
	var cost := {c: 0}
	var front: Array[Vector3i] = [c]
	var next: Array[Vector3i] = []
	var spent := 0
	while spent <= reach:
		while not front.is_empty():
			var p: Vector3i = front.pop_back()
			if p.y <= c.y - 3 and (world.get_cell(p) == Blocks.AIR or world.get_cell(p) == Blocks.LADDER):
				return spent
			for d: Vector3i in DIRS:
				var q := p + d
				if cost.has(q) or q.y < maxi(1, c.y - 14) or q.y > c.y or absi(q.x - c.x) > reach or absi(q.z - c.z) > reach:
					continue
				if q.y == c.y and (absi(q.x - c.x) > 1 or absi(q.z - c.z) > 1):
					continue
				var id := world.get_cell(q)
				if id == Blocks.AIR or id == Blocks.LADDER:
					cost[q] = spent
					front.append(q)
				elif id == Blocks.DIRT or id == Blocks.CHEESE or id == Blocks.SCRAP:
					cost[q] = spent + 1
					next.append(q)
		front = next
		next = []
		spent += 1
	return -1


static func _settle(world: VoxelWorld, c: Vector3i) -> Vector3i:
	## The standing spot at or below c (a start point given at head height).
	var y := c.y
	while y >= 1:
		var s := Vector3i(c.x, y, c.z)
		if _standable(world, s):
			return s
		if not passable(world.get_cell(s)):
			return Vector3i(-1, -1, -1)
		y -= 1
	return Vector3i(-1, -1, -1)
