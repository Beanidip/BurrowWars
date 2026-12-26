class_name MoonCheese
extends RefCounted
## Celestial Moon Cheese: sizzling cheese that falls from the sky and can only
## be moved by gizmos, built on Cheese Express.
##
## Every drop lands on the centre of one voxel column (x + 0.5, z + 0.5), so a
## single conveyor or spring built there takes it. Three drop spots: the Main
## Celestial Cheese always lands on the middle column, (63.5, 63.5) (spot 0, worth 2 cheese and 2x the Express bonus), and each team's half
## gets one Side Moon Cheese (spots 1 and 2, worth 1 cheese and 1.5x), picked
## from open ground by the match seed and mirrored 180 degrees, so both sides
## are always fair. The first drop comes MOON_FIRST s in (or MOON_AFTER_SETUP s
## after a Setup Phase), then every MOON_EVERY s; a spot whose moon cheese is
## still about gets no second one. Each drop is announced MOON_WARN s ahead
## with a golden landing ring round a flat moon icon on the ground; while any
## moon cheese drops straight down, that icon lies where it will land. One no gizmo touches within MOON_IDLE s of
## landing crumbles away (fading calmly for the last MOON_FADE s); the first
## gizmo puts it in Express State, which cancels that for good.
##
## A moon cheese is a `Match.Pickup` of kind "moon_big" (centre) or "moon"
## (side). Paws, gloves, magnets and bots ignore it (walking into it only puffs
## "HOT!"); springs, wall springs, conveyors, Impulse Grenades, TNT blasts and
## cannons move it, and the first of them puts it in Express State. Lava
## bounces it out; out of the map it drops again at its own spot. Banking is
## CheeseExpress.bank (the points and the multiplier come from here).
##
## On in Cheese Race and Scrap Race unless `settings.moon_cheese` is false;
## the authority runs it, clients only see the pickups and the effects.

const BIG := "moon_big"
const SIDE := "moon"
const CENTER := 0

var m: Match
var on := false
var _middle := Vector3.INF
var spots: Array[Vector3] = []     # landing points: [centre, team 0's side, team 1's side]
var drop_from: Array[float] = []   # height above each spot it falls from (under a roof: just below it)
var pads: Array[Vector3i] = []     # a themed arena's side pads in team 0's half (ArenaKit.moon_pads), standing cells
var pad_floor: Array[Dictionary] = []   # (authority) per spot: the 3x3 floor under it at the start, cell -> block id
var next_drop := 0.0               # (authority) m.time of the next drop warning
var _pending := -1.0               # (authority) m.time the warned drop falls, or -1


static func is_moon(kind: String) -> bool:
	return kind == BIG or kind == SIDE


static func points(kind: String) -> int:
	## Cheese it is worth when it banks.
	return Config.MOON_BIG_POINTS if kind == BIG else Config.MOON_SIDE_POINTS


static func mult(kind: String) -> float:
	## Multiplier on top of the Cheese Express bonus scrap.
	return Config.MOON_BIG_MULT if kind == BIG else Config.MOON_SIDE_MULT


static func enabled(settings: Dictionary) -> bool:
	var mode := String(settings.get("mode", "race"))
	return (mode == "race" or mode == "scrap") and bool(Rulez.from_settings(settings)["moon_cheese"]) \
		and not bool(settings.get("tutorial", false))


func _init(p_match: Match) -> void:
	m = p_match
	on = enabled(m.settings) and not m.lobby and not m.free_mode


func prepare() -> void:
	## (authority) Once the map is built: the drop spots and the first drop time.
	if not on:
		return
	_find_spots()
	next_drop = first_drop()


func first_drop() -> float:
	## When the first landing rings show (the cheese falls MOON_WARN later).
	if m.setup_phase.enabled():
		return m.setup_time() + Config.MOON_AFTER_SETUP - Config.MOON_WARN
	return minf(Config.MOON_FIRST, m.moon_every()) - Config.MOON_WARN


func falls_in() -> float:
	## Seconds until the next Moon Cheese falls, for the clock on the
	## scoreboard (0 while it is on its way down, -1: none to come). A joined
	## player's game isn't sent the time: it keeps the same beat, set right by
	## every "moon_inbound" it hears.
	if not on or m.over:
		return -1.0
	if _pending >= m.time:
		return _pending - m.time
	if m.replica:
		if next_drop <= 0.0:
			next_drop = first_drop()
		while next_drop <= m.time - 1.0:   # (the drop's own message is a moment behind)
			next_drop += m.moon_every()
	return maxf(0.0, next_drop + Config.MOON_WARN - m.time)


func soon() -> bool:
	## Time to set off for the next one (sooner under a short Drop Interval rule, or it would always be time).
	var left := falls_in()
	return left >= 0.0 and left <= minf(Config.MOON_SOON, m.moon_every() * 0.4)


func middle_taken() -> bool:
	## The last big one still lies there: none falls on top of it.
	for p in m.pickups:
		if p.kind == BIG and p.pos.distance_to(middle()) < 3.0:
			return true
	return false


func middle() -> Vector3:
	## Where the big one lands. (A joined player's game has no spots: it looks at its own map, once.)
	if not spots.is_empty():
		return spots[CENTER]
	if _middle == Vector3.INF:
		var c := center_xz()
		_middle = Vector3(c.x, pad_y(m.world, c.x, c.y), c.y)
	return _middle


func heard_inbound() -> void:
	## (a joined player's game) The rings just showed: the next ones are one interval off.
	_pending = m.time + Config.MOON_WARN
	next_drop = m.time + m.moon_every()


# ------------------------------------------------------------------ spots

static func center_xz() -> Vector2:
	## The centre of the middle voxel column, (63.5, 63.5): every drop lands
	## on the middle of one block, so a single conveyor or spring there takes it.
	return Vector2(MapGenerator.HALF - 0.5, MapGenerator.MID_Z - 0.5)


static func snap(at: Vector3) -> Vector3:
	## The centre of the voxel column `at` is in.
	return Vector3(floorf(at.x) + 0.5, at.y, floorf(at.z) + 0.5)


func _find_spots() -> void:
	spots.clear()
	drop_from.clear()
	var c := center_xz()
	var y := pad_y(m.world, c.x, c.y)
	spots.append(Vector3(c.x, y, c.y))
	var side := _pick_side_spot()
	spots.append(side)
	spots.append(MapGenerator.rot_point(side))
	for s in spots:
		drop_from.append(_headroom(s))
	pad_floor.clear()
	for s in spots:
		var under := {}
		var mid := Vector3i(floori(s.x), floori(s.y) - 1, floori(s.z))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cell := mid + Vector3i(dx, 0, dz)
				var id := m.world.get_cell(cell)
				if Blocks.SOLID[id] != 0:
					under[cell] = Blocks.STONE if id == Blocks.CHEESE or id == Blocks.SCRAP else id   # (mended as plain ground: loot doesn't grow back)
		pad_floor.append(under)


static func pad_y(world: VoxelWorld, x: float, z: float) -> float:
	## Where the centre drop lands: the top of whatever stands in the column,
	## open to the sky (the arenas lay a pad there; see ArenaKit.moon_pads), or
	## floor_y() when the top is no place to stand.
	var cx := floori(x)
	var cz := floori(z)
	for yy in range(VoxelWorld.SY - 2, 0, -1):
		if world.get_cell(Vector3i(cx, yy, cz)) != Blocks.AIR:
			if _standable(world, Vector3i(cx, yy + 1, cz)):
				return float(yy + 1) + 0.15
			break
	return floor_y(world, x, z)


static func floor_y(world: VoxelWorld, x: float, z: float) -> float:
	## The floor a sky drop at (x, z) lands on: of every spot in the column a
	## rat could stand on (solid below, two open cells above, no liquid), the
	## one nearest the base platform level, MapGenerator.GROUND. In a roofed
	## arena that is the room's floor, not the roof.
	var cx := floori(x)
	var cz := floori(z)
	var best := -1
	for yy in range(1, VoxelWorld.SY - 2):
		if _standable(world, Vector3i(cx, yy, cz)):
			if best < 0 or absi(yy - MapGenerator.GROUND) < absi(best - MapGenerator.GROUND):
				best = yy
	if best < 0:
		return float(MapGenerator.GROUND) + 0.15
	return float(best) + 0.15


static func ground_below(world: VoxelWorld, at: Vector3, reach := 64) -> float:
	## (views) The top of the first solid block (or pool) straight down from
	## `at`: where a moon cheese dropping there lands, for its ground marker.
	## NAN when nothing is within `reach` blocks.
	var c := Vector3i(floori(at.x), mini(floori(at.y), VoxelWorld.SY - 1), floori(at.z))
	if c.x < 0 or c.z < 0 or c.x >= VoxelWorld.SX or c.z >= VoxelWorld.SZ:
		return NAN   # (knocked off the map: it drops again at its own spot)
	for dy in reach:
		var id := world.get_cell(c - Vector3i(0, dy, 0))
		if Blocks.SOLID[id] or id == Blocks.LAVA or id == Blocks.WATER:
			return float(c.y - dy + 1)
		if c.y - dy <= 0:
			break
	return NAN


static func _standable(world: VoxelWorld, c: Vector3i) -> bool:
	var below := world.get_cell(c + Vector3i.DOWN)
	if below == Blocks.LAVA or below == Blocks.WATER or not Blocks.SOLID[below]:
		return false
	for dy in 2:
		var id := world.get_cell(c + Vector3i(0, dy, 0))
		if Blocks.SOLID[id] or id == Blocks.LAVA or id == Blocks.WATER:
			return false
	return true


func _headroom(at: Vector3) -> float:
	## How far above `at` the drop starts: MOON_SKY blocks, or just under the
	## first solid block above (a roofed arena's ceiling "skylight").
	var c := Vector3i(floori(at.x), floori(at.y), floori(at.z))
	for dy in range(2, int(Config.MOON_SKY) + 1):
		if Blocks.SOLID[m.world.get_cell(c + Vector3i(0, dy, 0))]:
			return float(dy) - 1.2
	return Config.MOON_SKY


func _pick_side_spot() -> Vector3:
	## Team 0's side spot: open ground in its half, away from its base, the
	## middle and the edges, chosen by the match seed (team 1's is its 180-degree
	## twin, so both are equally good).
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m.settings.get("seed", 1)) * 7919 + 4111
	var usable: Array[Vector3i] = []   # a themed arena's side pads, still clear
	for p: Vector3i in pads:
		if _standable(m.world, p):
			usable.append(p)
	if not usable.is_empty():
		var p := usable[rng.randi() % usable.size()]
		return Vector3(p.x + 0.5, p.y + 0.15, p.z + 0.5)
	var base := MapGenerator.base_center(0)
	var mid := center_xz()
	var fallback := Vector3.ZERO
	var roofed := Vector3.ZERO
	for attempt in 400:
		var x := rng.randi_range(10, MapGenerator.HALF - 8)
		var z := rng.randi_range(10, VoxelWorld.SZ - 11)
		var p2 := Vector2(x + 0.5, z + 0.5)
		if p2.distance_to(Vector2(base.x, base.z)) < Config.MOON_BASE_CLEAR or p2.distance_to(mid) < Config.MOON_MID_CLEAR:
			continue
		var y := floor_y(m.world, p2.x, p2.y)
		var c := Vector3i(x, floori(y), z)
		if not _standable(m.world, c) or MapGenerator.in_any_base(c, 3.0):
			continue
		var at := Vector3(p2.x, y, p2.y)
		if fallback == Vector3.ZERO:
			fallback = at
		if absf(y - MapGenerator.GROUND) <= Config.MOON_SIDE_HEIGHT:   # (rather on the main level than down a pit)
			if _headroom(at) >= Config.MOON_SKY:
				return at
			if roofed == Vector3.ZERO:
				roofed = at   # (a cave inside a hill: only when there is nowhere under the sky)
	if roofed != Vector3.ZERO:
		return roofed
	if fallback != Vector3.ZERO:
		return fallback
	var c2 := snap(Vector3(base.x + 20.0, 0.0, base.z + 20.0))
	return Vector3(c2.x, floor_y(m.world, c2.x, c2.z), c2.z)


# ------------------------------------------------------------------ drops

func active_on(spot: int) -> bool:
	for p in m.pickups:
		if is_moon(p.kind) and p.moon_spot == spot:
			return true
	return false


func step(_dt: float) -> void:
	if not on or m.replica or m.over:
		return
	if _pending >= 0.0:
		if m.time >= _pending:
			_pending = -1.0
			_fall()
		return
	if m.time < next_drop:
		return
	next_drop = m.time + m.moon_every()
	var free: Array = []
	for i in spots.size():
		if not active_on(i):
			free.append(i)
	if free.is_empty():
		return
	_pending = m.time + Config.MOON_WARN
	var rings: Array = []
	for i: int in free:
		rings.append([spots[i], i == CENTER, drop_from[i]])
	m.fx.emit("moon_inbound", spots[free[0]], rings)
	m.toast.emit("CELESTIAL MOON CHEESE INBOUND!", -1)


func _fall() -> void:
	for i in spots.size():
		if not active_on(i):
			drop(i)


func _mend_pad(spot: int) -> void:
	## A blast cratered the drop pad: the floor under it comes back as the
	## cheese falls, so it lands on the pad, not in a pit it can't leave.
	## (Only holes; whatever a player put there stays. Never on a rat.)
	if spot >= pad_floor.size():
		return
	for cell: Vector3i in pad_floor[spot]:
		if m.world.get_cell(cell) != Blocks.AIR:
			continue
		var box := AABB(Vector3(cell), Vector3.ONE)
		if m.rats.any(func(r: Rat) -> bool: return box.has_point(r.position) or box.has_point(r.position + Vector3(0, 0.5, 0))):
			continue
		m.world.set_block(cell, int(pad_floor[spot][cell]))


func drop(spot: int) -> Match.Pickup:
	## A moon cheese falls onto `spot` (it lands MOON_FALL_SPEED fast; no blast).
	_mend_pad(spot)
	var p := m.spawn_pickup(BIG if spot == CENTER else SIDE, spots[spot] + Vector3(0, drop_from[spot], 0), Vector3(0, -Config.MOON_FALL_SPEED, 0))
	p.moon_spot = spot
	p.moon_idle = _idle_budget(spot)
	m.fx.emit("moon_fall", p.pos, spot == CENTER)
	return p


func _idle_budget(spot: int) -> float:
	## MOON_IDLE seconds from the moment it lands (the fall is added on).
	return Config.MOON_IDLE + drop_from[spot] / Config.MOON_FALL_SPEED


func idle_out(p: Match.Pickup, dt: float) -> bool:
	## (authority, each step) The 30 s untouched timer. A gizmo puts the cheese
	## in Express State, which cancels it; true when it has run out (the caller
	## removes the pickup). An Express cheese that then sits still for
	## MOON_STALL s (stranded off its route) crumbles too, so its drop spot is
	## free for the next drop. (A Sandbox cheese, from no spot, never does.)
	if p.express:
		if p.moon_spot < 0 or p.rig or p.zip >= 0 or p.express_n != p.moon_stall_n \
				or p.pos.distance_to(p.moon_stall_at) > Config.MOON_STALL_MOVE:
			p.moon_stall = 0.0
			p.moon_stall_at = p.pos
			p.moon_stall_n = p.express_n
		else:
			p.moon_stall += dt
		var left := Config.MOON_STALL - p.moon_stall
		p.moon_idle = left if left < Config.MOON_FADE else -1.0   # (clients fade it calmly over the last seconds)
		if left > 0.0:
			return false
		m.fx.emit("moon_fade", p.pos, p.kind == BIG)
		return true
	if p.moon_idle < 0.0:
		return false
	p.moon_idle -= dt
	if p.moon_idle > 0.0:
		return false
	m.fx.emit("moon_fade", p.pos, p.kind == BIG)
	return true


# ------------------------------------------------------------------ physics hooks (Match._step_pickups)

func lava_bounce(p: Match.Pickup) -> void:
	## Already piping hot: lava throws it straight back out, a little sideways.
	var ang := m._rng.randf() * TAU
	p.vel = Vector3(cos(ang) * Config.MOON_LAVA_SIDE, Config.MOON_LAVA_UP, sin(ang) * Config.MOON_LAVA_SIDE)
	p.pos.y = floorf(p.pos.y) + 1.2
	m.fx.emit("sizzle", p.pos, 0.8)


func out_of_bounds(p: Match.Pickup) -> bool:
	return p.pos.y < -4.0 or p.pos.x < 0.0 or p.pos.z < 0.0 or p.pos.x > VoxelWorld.SX or p.pos.z > VoxelWorld.SZ


func redrop(p: Match.Pickup) -> void:
	## Knocked off the map: it falls again at its own spot, a fresh start.
	var spot := maxi(p.moon_spot, CENTER)
	CheeseExpress.clear(p)
	if spot >= spots.size():
		# (no drop spots: a Moon Cheese from Free Build's Sandbox. Back over the middle of the map.)
		p.pos = Vector3(VoxelWorld.SX * 0.5, 60.0, VoxelWorld.SZ * 0.5)
		p.vel = Vector3(0, -Config.MOON_FALL_SPEED, 0)
		return
	p.pos = spots[spot] + Vector3(0, drop_from[spot], 0)
	p.vel = Vector3(0, -Config.MOON_FALL_SPEED, 0)
	p.moon_idle = _idle_budget(spot)
	m.fx.emit("moon_fall", p.pos, spot == CENTER)


func too_hot(p: Match.Pickup, r: Rat) -> void:
	## A rat walked into it: no pickup, just a puff of steam (now and then).
	if m.time < float(p.hot_until.get(r.id, -10.0)):
		return
	p.hot_until[r.id] = m.time + Config.MOON_HOT_EVERY
	m.fx.emit("moon_hot", p.pos, r.id)


static func callout(kind: String, scrap: int, hijack: bool, worth := -1, scrap_race := false) -> String:
	## The sticky-note line when a moon cheese banks (`worth`: what it scored, when a rule changed that).
	var pts := worth if worth >= 0 else points(kind)
	if scrap_race:   # (banked cheese raises the scrap's worth there, not the score)
		return "%s +%d CHEESE • +%d SCRAP" % ["CELESTIAL MOON CHEESE!" if kind == BIG else "MOON CHEESE HIJACKED!" if hijack else "MOON CHEESE BANKED!", pts, scrap]
	if kind == BIG:
		return "CELESTIAL MOON CHEESE! +%d PTS • +%d SCRAP" % [pts, scrap]
	if hijack:
		return "MOON CHEESE HIJACKED! +%d PT • +%d SCRAP" % [pts, scrap]
	return "MOON CHEESE BANKED! +%d PT • +%d SCRAP" % [pts, scrap]


static func side_team(spot: int) -> int:
	## Which team's half a side spot is on (-1 for the centre).
	return -1 if spot == CENTER else spot - 1
