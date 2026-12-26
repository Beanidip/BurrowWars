class_name MenagerieSystem
## Mechanical Menagerie: the co-op PvE mode (settings "mode": "menagerie").
## Every rat is on one colony team (team 0, shown magenta) against clockwork
## automatons. Day: gather, build, hunt the automaton nests. Night: the nests
## send raids at the colony's cheese vault; the vault running dry loses the
## game, surviving the set number of nights wins it (or play endless).
##
## Server-authoritative like every other system: the authority runs step();
## players' games mirror the state from snapshots (snapshot / apply) and glide
## the automatons between them. Automatons are Rat bodies (Automaton), so
## springs, conveyors, sticky pads, pitfalls, TNT and terrain all just work.
##
## Navigation: one flow field (NavField) from the vault outwards over the
## cells an automaton can stand in, rebuilt a slice at a time, so it follows
## the terrain as it is dug and built. Automatons walk downhill on it; hunters
## steer straight at nearby rats; anything stuck chews through what is in its
## way (some much faster than others).

# ---------------------------------------------------------------- the roster
# hp, speed (x rat base speed), damage, reach, attack cooldown, body radius /
# height, role, extra scrap, first night it can appear, how common, abilities.
const LOOSE_LINE := "Cheese knocked loose! Take it home."   # (one line for any cheese a machine lets go of)
const ROSTER := {
	# followers: most of every raid
	"hound": {"name": "Hound", "hp": 40, "speed": 1.05, "dmg": 9, "reach": 1.2, "cd": 0.9, "r": 0.3, "h": 0.7, "role": "hunter",
		"loot": 1, "day": 1, "weight": 10},
	"pouncer": {"name": "Pouncer Cat", "hp": 34, "speed": 1.15, "dmg": 9, "reach": 1.2, "cd": 1.0, "r": 0.3, "h": 0.7, "role": "hunter",
		"loot": 1, "day": 1, "weight": 7},
	"cheese_fox": {"name": "Cheese Fox", "hp": 45, "speed": 1.2, "dmg": 6, "reach": 1.2, "cd": 1.0, "r": 0.3, "h": 0.75, "role": "thief",
		"loot": 2, "day": 1, "weight": 5, "haul": 0.85},
	# specialists
	"clamper": {"name": "Clamper", "hp": 8, "speed": 1.25, "dmg": 0, "reach": 0.8, "cd": 0.5, "r": 0.18, "h": 0.3, "role": "hunter",
		"loot": 0, "day": 1, "weight": 5, "group": 3, "carry": 0},
	"inkling": {"name": "Inkling", "hp": 40, "speed": 1.0, "dmg": 6, "reach": 1.2, "cd": 1.1, "r": 0.3, "h": 0.45, "role": "disruptor",
		"loot": 2, "day": 2, "weight": 5},
	# breachers: few, but they get through walls
	"staplejaw": {"name": "Staplejaw Tiger", "hp": 80, "speed": 0.9, "dmg": 14, "reach": 1.4, "cd": 1.2, "r": 0.4, "h": 0.9, "role": "breaker",
		"loot": 4, "day": 2, "weight": 4},
	"rhino": {"name": "Stampede Rhino", "hp": 105, "speed": 0.85, "dmg": 16, "reach": 1.4, "cd": 1.3, "r": 0.45, "h": 1.0, "role": "breaker",
		"loot": 4, "day": 3, "weight": 3},
	"clock_rat": {"name": "Clockwork Rat", "hp": 40, "speed": 1.1, "dmg": 7, "reach": 1.2, "cd": 1.0, "r": 0.26, "h": 0.6, "role": "thief",
		"loot": 2, "day": 1, "weight": 4, "builder": true},
	# bosses (one on every third night, taking turns)
	"iron_tom": {"name": "Iron Tom", "hp": 675, "speed": 0.75, "dmg": 24, "reach": 2.2, "cd": 1.4, "r": 0.48, "h": 1.6, "role": "breaker",
		"loot": 30, "day": 3, "weight": 0, "boss": true},
	"shredder": {"name": "The Shredder", "hp": 600, "speed": 0.7, "dmg": 20, "reach": 2.0, "cd": 1.3, "r": 0.55, "h": 1.5, "role": "breaker",
		"loot": 30, "day": 3, "weight": 0, "boss": true},
}
## The sentries' upgrade tiers (Scrap Sentry: single -> twin -> rotary;
## Glue Sentry: single target -> wide spray -> lasting glue pools).
const SCRAP_TIERS := [
	{"dmg": 14.0, "range": 10.0, "rate": 0.6, "barrels": 1},
	{"dmg": 12.0, "range": 12.0, "rate": 0.85, "barrels": 2},
	{"dmg": 12.0, "range": 14.0, "rate": 3.0, "barrels": 6},
]
const GLUE_TIERS := [
	{"range": 9.0, "rate": 0.35, "glue": 2.5, "spray": 0.0, "pool": 0.0},
	{"range": 10.0, "rate": 0.4, "glue": 3.0, "spray": 2.2, "pool": 0.0},
	{"range": 11.0, "rate": 0.4, "glue": 3.5, "spray": 2.6, "pool": 6.0},
]
## Stapler Sentry: metal staples that pin a lightweight machine (Automaton.is_light)
## to the spot for `pin` seconds (stunned as long); heavy ones only take the
## damage. Tiers: one staple -> twin staples -> a staple storm (three targets, 2 s).
const STAPLE_TIERS := [
	{"dmg": 4.0, "range": 9.0, "rate": 0.7, "pin": 1.5, "targets": 1},
	{"dmg": 5.0, "range": 10.0, "rate": 0.8, "pin": 1.5, "targets": 2},
	{"dmg": 6.0, "range": 11.0, "rate": 1.0, "pin": 2.0, "targets": 3},
]
## The three kinds of machine a raid is made of. Followers keep to the
## routes (so mazes, trenches and kill zones work on them); specialists
## steal and disrupt; breachers tear through or get round walls.
const CATEGORY := {
	"hound": "follower", "pouncer": "follower", "cheese_fox": "follower",
	"clamper": "specialist", "inkling": "specialist",
	"staplejaw": "breacher", "rhino": "breacher", "clock_rat": "breacher",
	"iron_tom": "boss", "shredder": "boss",
}
## The mix by night (follower / specialist / breacher share), in between interpolated.
## Breachers start rare (about 5%) and grow a little every night.
const MIX := [[1, 0.73, 0.22, 0.05], [3, 0.67, 0.24, 0.09], [5, 0.61, 0.26, 0.13], [10, 0.52, 0.28, 0.20]]
## The night's three waves: [start, end] as a share of the night, and the share of its machines.
const WAVES := [["opening", 0.02, 0.25, 0.45], ["siege", 0.35, 0.62, 0.30], ["frenzy", 0.72, 0.9, 0.25]]
## Themed nights (from night 3, now and then): a name, and the machines half the raid comes from.
const THEMES := {
	"great_hunt": ["THE GREAT HUNT", ["hound", "pouncer"]],
	"clamp_swarm": ["CLAMPER SWARM", ["clamper"]],
	"fox_raid": ["FOX RAID", ["cheese_fox"]],
	"ink_storm": ["INK STORM", ["inkling"]],
	"stampede": ["THE STAMPEDE", ["rhino", "staplejaw"]],
}
## Blocks the followers and specialists can chew through (everything else
## stops them: only breachers get through stone, scrap, obsidian and team walls).
const SOFT := [Blocks.DIRT, Blocks.GRASS, Blocks.LEAVES, Blocks.SHROOM_CAP, Blocks.SHROOM_STEM]
## What a machine's attack does to a rat: no damage, only disruption. Every
## hit knocks the rat away (knock sideways, lift up), staggers it (stun; a
## long one is a restraint) and may slow it; it drops one carried cheese.
const ATTACKS := {
	"default": {"knock": 4.5, "lift": 3.5, "stun": 0.15},
	"hound": {"knock": 5.5, "lift": 3.5, "stun": 0.15},                      # moderate knockback
	"pouncer": {"knock": 10.0, "lift": 4.5, "stun": 0.2},                    # powerful, along its pounce
	"rhino": {"knock": 11.0, "lift": 7.0, "stun": 0.3},                      # bowled away
	"staplejaw": {"knock": 6.0, "lift": 3.0, "stun": 0.35},                  # a chomp
	"inkling": {"knock": 3.0, "lift": 2.0, "stun": 0.1, "slow": 1.5},        # a splash of ink
	"iron_tom": {"knock": 15.0, "lift": 8.0, "stun": 0.35},                  # massive, all round him
	"shredder": {"knock": 12.0, "lift": 6.0, "stun": 0.3},
	"debris": {"knock": 6.0, "lift": 4.0, "stun": 0.25},                     # the Shredder's spat-out scraps
	"shove": {"knock": 4.0, "lift": 2.0, "stun": 0.1},                       # a rat in the way, knocked aside
}
const DIFFICULTY := {"easy": 0.7, "normal": 1.0, "hard": 1.45}
const WRECK_STANDS := 20.0           # seconds before a breacher will break up a wrecked sentry in its way
const GRAB_TIME := 0.5               # seconds a machine at the vault takes to prise its cheese loose


class Sentry:
	var cell := Vector3i.ZERO
	var kind := "scrap"          # "scrap" | "glue" | "stapler"
	var tier := 1
	var hp := Config.MM_SENTRY_HP
	var wrecked_at := -99.0      # m.time a machine wrecked it
	var cd := 0.0
	var jammed := 0.0            # seconds switched off (an Inkling inked it)
	var mites := 0               # (Clampers no longer clip onto sentries: always 0, kept for the snapshot layout)
	var yaw := 0.0
	var fired := 0.0             # seconds since the last shot (view: recoil / muzzle)
	var owner := -1              # rat id that placed it (its kills go to them)


class NavField:
	## Steps to the vault for every cell an automaton can stand in, built
	## breadth-first from the vault outwards a slice at a time, then swapped
	## in. Moves: to a neighbouring column one block up, level, or up to three
	## down (so the search, running backwards, goes up to three up or one down).
	var w: VoxelWorld
	var dist := PackedInt32Array()
	var _next := PackedInt32Array()
	var _queue := PackedInt32Array()
	var _head := 0
	var building := false
	var ready := false
	var rest := 0.0
	var goals: Array[Vector3i] = []
	var dirty := true             # the terrain (or the goals) changed since the last build
	var rest_after := 3.0         # seconds a fresh build holds before the next
	var keep_out := PackedByteArray()   # (approach fields) columns the field never goes through: 1 = kept out

	func keep_out_round(c: Vector3, radius: float) -> void:
		## Keep the field out of every column within radius of c (the vault):
		## an approach route goes round the colony, never across its front.
		keep_out.resize(VoxelWorld.SX * VoxelWorld.SZ)
		for z in VoxelWorld.SZ:
			for x in VoxelWorld.SX:
				keep_out[x + VoxelWorld.SX * z] = 1 if Vector2(x + 0.5 - c.x, z + 0.5 - c.z).length() < radius else 0
	const STEPS_PER_TICK := 260   # (a full rebuild spreads over ~2 s: no frame spikes)

	func _init(p_world: VoxelWorld) -> void:
		w = p_world
		dist.resize(VoxelWorld.SX * VoxelWorld.SY * VoxelWorld.SZ)
		dist.fill(-1)
		_next.resize(dist.size())

	static func idx(x: int, y: int, z: int) -> int:
		return x + VoxelWorld.SX * (z + VoxelWorld.SZ * y)

	func standable(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or y < 1 or x >= VoxelWorld.SX or z >= VoxelWorld.SZ or y >= VoxelWorld.SY - 1:
			return false
		if not w.gates.is_empty() and w.gates.has(Vector3i(x, y, z)):
			return false   # (a gate with a gadget in it)
		var here := w.get_block(x, y, z)
		return not MenagerieSystem.solid_to_autos(here) and not Blocks.is_pit(here) and MenagerieSystem.looks_like_floor(w.get_block(x, y - 1, z))

	func at(c: Vector3i) -> int:
		if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= VoxelWorld.SX or c.z >= VoxelWorld.SZ or c.y >= VoxelWorld.SY:
			return -1
		return dist[idx(c.x, c.y, c.z)]

	func step(dt: float, wanted := true) -> void:
		if not building and goals.is_empty():
			ready = false   # (nowhere to go - the last nest wrecked: the old field leads nowhere now)
			dirty = true
			return
		if not building:
			rest -= dt
			if rest > 0.0 or goals.is_empty() or not wanted or not dirty:
				return   # (nothing changed: the field still holds - no rebuild)
			dirty = false
			_next.fill(-1)
			_queue.clear()
			_head = 0
			for g in goals:
				if standable(g.x, g.y, g.z):
					_next[idx(g.x, g.y, g.z)] = 0
					_queue.append(idx(g.x, g.y, g.z))
			building = true
		# (hot loop: straight into the voxel array through a solidity table)
		var data := w.data
		if not w.gates.is_empty():   # (a gate with a gadget in it is still a gate: seen as one, in a COPY: packed arrays are shared)
			data = data.duplicate()
		for c: Vector3i in w.gates:
			data[idx(c.x, c.y, c.z)] = Blocks.GATE_BLUE
		var lut := MenagerieSystem.solid_lut()
		var sx := VoxelWorld.SX
		var sz := VoxelWorld.SZ
		var top := VoxelWorld.SY - 1
		var plane := sx * sz
		var n := 0
		var col := PackedByteArray()
		col.resize(7)
		var above := PackedByteArray()   # this column's cells 1..3 above here: 1 open (a machine can drop through them)
		above.resize(4)
		var kept := not keep_out.is_empty()
		while _head < _queue.size() and n < STEPS_PER_TICK:
			var i := _queue[_head]
			_head += 1
			n += 1
			var y := i / plane
			var r := i - y * plane
			var z := r / sx
			var x := r - z * sx
			var d := _next[i] + 1
			for k in range(1, 4):
				above[k] = 1 if y + k < VoxelWorld.SY and lut[data[i + plane * k]] != 1 else 0
			for k in 4:
				var nx := x + (1 if k == 0 else (-1 if k == 1 else 0))
				var nz := z + (1 if k == 2 else (-1 if k == 3 else 0))
				if nx < 0 or nz < 0 or nx >= sx or nz >= sz:
					continue
				var base := nx + sx * nz
				if kept and keep_out[base] == 1:
					continue
				# solidity of this column from y-2 to y+4
				for c in 7:
					var cy := y - 2 + c
					col[c] = 1 if cy < 0 else (0 if cy >= VoxelWorld.SY else lut[data[base + plane * cy]])
				for c in range(1, 6):          # ny = y-1 .. y+3: open here, floor (or a pitfall) below
					var ny := y - 2 + c
					if ny < 1 or ny >= top or col[c] != 0 or col[c - 1] == 0:
						continue
					# ...and the move from there to here must be clear: a step up
					# needs headroom over it to jump, a drop needs this column
					# open all the way down (not a room under the floor)
					if ny == y - 1 and col[2] == 1:
						continue
					if ny > y and (above[1] == 0 or (ny > y + 1 and above[2] == 0) or (ny > y + 2 and above[3] == 0)):
						continue
					var j := base + plane * ny
					if _next[j] < 0:
						_next[j] = d
						_queue.append(j)
		if _head >= _queue.size():
			var t := dist
			dist = _next
			_next = t
			building = false
			ready = true
			rest = rest_after

	func downhill(from: Vector3i) -> Variant:
		## The neighbouring standing cell closest to the vault that a machine
		## can actually get to from here, or null.
		var o := _anchor(from)
		var here := at(o)
		var best: Variant = null
		var best_d := here if here >= 0 else 1 << 30
		for k in 4:
			var nx := o.x + (1 if k == 0 else (-1 if k == 1 else 0))
			var nz := o.z + (1 if k == 2 else (-1 if k == 3 else 0))
			for ny in range(o.y - 3, o.y + 2):
				var to := Vector3i(nx, ny, nz)
				var d := at(to)
				if d >= 0 and d < best_d and standable(nx, ny, nz) and can_move(from, to):
					best_d = d
					best = to
		return best

	func planned_step(from: Vector3i) -> Variant:
		## The neighbour the field was built to lead to from here (lower, no
		## check that it is still reachable), or null. When the way on got
		## blocked since the field was built (a machine chewed, a rat built),
		## pushing on along it - hopping, then chewing a stair - beats
		## wandering off the field and being sent straight back.
		var o := _anchor(from)
		var here := at(o)
		if here <= 0:
			return null
		var best: Variant = null
		var best_d := here
		for k in 4:
			var nx := o.x + (1 if k == 0 else (-1 if k == 1 else 0))
			var nz := o.z + (1 if k == 2 else (-1 if k == 3 else 0))
			for ny in range(o.y - 3, o.y + 2):
				var d := at(Vector3i(nx, ny, nz))
				if d >= 0 and d < best_d:
					best_d = d
					best = Vector3i(nx, ny, nz)
		return best

	func _anchor(from: Vector3i) -> Vector3i:
		## Where on the field a machine is. Off it, but just under a cell that
		## is on it: the floor the field was built on has been dug out from
		## under the machine (it chews, rats dig), so it carries on from where
		## the floor was, rather than turning back to the last cell that still
		## has a number (and being sent straight back again).
		if at(from) < 0 and at(from + Vector3i.UP) >= 0:
			return from + Vector3i.UP
		return from

	func _clear(x: int, y: int, z: int) -> bool:
		return y >= 0 and y < VoxelWorld.SY and not MenagerieSystem.solid_to_autos(w.get_block(x, y, z)) \
			and (w.gates.is_empty() or not w.gates.has(Vector3i(x, y, z)))

	func can_move(from: Vector3i, to: Vector3i) -> bool:
		## A step to the next column: up one needs headroom to jump; down
		## (up to three) needs that column open all the way from here to there
		## - a room under the floor is no way down. The same rule the field is
		## built with, so a machine never walks back and forth between two
		## cells each pointing at the other.
		var dy := to.y - from.y
		if dy > 1:
			return false
		if dy == 1:
			return _clear(from.x, from.y + 1, from.z)
		for y in range(to.y + 1, from.y + 1):
			if not _clear(to.x, y, to.z):
				return false
		return true


var m: Match
var on := false
var sandbox := false                 # Free Build: no day or night, no vault - only what the Sandbox Stamp puts down (Sandbox)
var _sandbox_nest_t := 0.0           # (sandbox) until the nests each send their next machine
var day := 1
var night := false
var phase_t := Config.MM_DAY         # seconds left in this day or night
var days_goal := Config.MM_DAYS      # nights to survive (0: endless)
var difficulty := 1.0
var nights_done := 0
var autos: Array[Automaton] = []
var nests: Dictionary = {}           # Vector3i -> seconds before it can send the next automaton
var cave_slots: Array[Vector3i] = []  # The Cavern Fields: nest spots deep in the caves (filled first)
var wrecked: Dictionary = {}         # Vector3i -> (0.0) where a nest was wrecked: no new nest goes there
var sentries: Dictionary = {}        # Vector3i -> Sentry
var _tick := 0                        # server ticks, for the staggered thinking
var _pack_t := 0.0                    # until the Hound packs are counted again
const GLUE_GRID := 4.0                # cell size of the glue-pool bucket grid
var glue_pools: Array = []           # [pos: Vector3, radius: float, seconds left]
var tethers: Dictionary = {}         # rat id -> automaton uid on the end of its Pump Gun
var recent_hits: Dictionary = {}     # rat id -> match times of the machines' recent hits on it
var downed: Dictionary = {}          # rat id -> seconds before it is back at the colony
var nest_threat: Dictionary = {}     # rat id -> [nest cell, match time]: a rat hitting a nest
var tool_cd: Dictionary = {}         # rat id -> seconds before its wrench / pump works again
var wave_left := 0                   # automatons still to come out tonight
var queue: Dictionary = {}           # nest cell -> seconds into the night of each of its spawns still to come
var night_len_now := 0.0             # how long tonight is
var raid_phase := ""                 # "opening", "siege", "frenzy" (for the toasts and the view)
var theme := ""                      # tonight's theme (THEMES key), or ""
var heat := PackedFloat32Array()    # death heat map: machine deaths per HEAT_CELL x HEAT_CELL column, fading
var _heat_t := 0.0
var _heat_any := false
var _deaths: Array = []              # [position, seconds left in the window] of each recent machine death
const HEAT_CELL := 4
var ready_votes: Dictionary = {}     # rat id -> true: voted to start the night early (F)
var _last_theme := ""
var _call_cd: Dictionary = {}        # nest cell -> match time it may send out another guard
var boss_tonight := false
var killed := 0
var _nav_turn := false
var perf := [0, 0, 0, 0]            # usec: whole step, the flow fields, the minds, the bodies (dev measurements)
var _dead: Array[Automaton] = []     # removed this tick: freed at its end (nothing may touch a freed one mid-tick)
var nav: NavField
var nest_nav: NavField                # a second field leading to the nests: how carriers get the cheese home
var approach: Array[NavField] = []    # one field to each approach gate (see _make_gates)
var gates: Array[Vector3i] = []       # where the approach gates are
var _gate_turn := 0                   # which approach field builds next
var _empty_warned := false            # the colony has been told the vault is empty (and the machines are after them)
var _uid := 1
var news: MenagerieNews               # what the colony is told: tonight's raid, a low vault, a wrecked sentry
var joined_at := -1                   # (a joined player) nights already survived when they came in
var _rng := RandomNumberGenerator.new()


func _init(p_match: Match) -> void:
	m = p_match
	news = MenagerieNews.new(m)
	on = String(m.settings.get("mode", "")) == "menagerie"
	sandbox = String(m.settings.get("mode", "")) == "free" and not bool(m.settings.get("tutorial", false))
	Rat.carry_ease = Config.MM_CARRY_EASE if on else 1.0   # (host and players alike, so movement agrees)
	_rng.seed = int(m.settings.get("seed", 1)) * 131 + 7
	m.world.gate_layer_changed.connect(func(_c: Vector3i) -> void: _routes_changed())   # (a gate with a gadget in it, broken through)
	days_goal = int(m.settings.get("mm_days", Config.MM_DAYS))
	difficulty = float(DIFFICULTY.get(String(m.settings.get("mm_difficulty", "normal")), 1.0))
	phase_t = float(m.settings.get("mm_day_len", Config.MM_DAY))


static var _lut := PackedByteArray()


static func solid_lut() -> PackedByteArray:
	## solid_to_autos for every block id, as a table (the flow field's hot
	## loop): 1 solid, 0 open, 2 a pitfall - open to fall through, but it
	## looks like floor, so the field leads machines straight over it.
	if _lut.is_empty():
		_lut.resize(256)
		for id in Blocks.COUNT:
			_lut[id] = 2 if Blocks.is_pit(id) else (1 if solid_to_autos(id) else 0)
	return _lut


static func looks_like_floor(id: int) -> bool:
	## What a machine thinks it can stand on: real ground, and pitfalls
	## (it can't tell one from the floor round it - that's the trap).
	return solid_to_autos(id) or Blocks.is_pit(id)


static func solid_to_autos(id: int) -> bool:
	## What an automaton bumps into: anything solid, the colony's Team Blocks
	## and gates included; pitfalls are thin air.
	if Blocks.is_team_block(id) or Blocks.is_gate(id):
		return true
	return Blocks.solid_for(id, Automaton.TEAM)


static var _body_hits := PackedByteArray()


static func body_hits() -> PackedByteArray:
	## solid_to_autos for every block at once (Automaton.blocked_at): 1 solid.
	if _body_hits.is_empty():
		for id in Blocks.SOLID.size():
			_body_hits.append(1 if solid_to_autos(id) else 0)
	return _body_hits


func live() -> bool:
	## Whether machines, nests and sentries can exist in this match: the
	## Mechanical Menagerie, and Free Build (its Sandbox).
	return on or sandbox


func begin() -> void:
	## The authority, once the map exists: the colony vault's opening stock,
	## the first nests, and the flow field toward the vault.
	if not on:
		return
	m.scores[0] = Config.MM_START_CHEESE
	m.goal = 9999
	_begin_fields()
	for i in maxi(0, Config.MM_SPAWNERS - nests.size()):   # (an imported map's own nests count)
		_new_nest()
	_post_guards()


func _begin_fields() -> void:
	## The flow fields the machines walk by (toward the base, the nests and the approach gates).
	nav = NavField.new(m.world)
	var z := MapGenerator.base_zone(0)
	for x in range(int(z.position.x), int(z.end.x)):
		for zz in range(int(z.position.z), int(z.end.z)):
			nav.goals.append(Vector3i(x, MapGenerator.GROUND, zz))
	nest_nav = NavField.new(m.world)
	_make_gates()
	heat.resize((VoxelWorld.SX / HEAT_CELL) * (VoxelWorld.SZ / HEAT_CELL))
	heat.fill(0.0)


func index_world() -> void:
	## Nests and sentries straight from the terrain (an imported map, a
	## quick-load: a whole-world load sends no block change per cell).
	if not live():
		return
	nests.clear()
	sentries.clear()
	for c: Vector3i in m.find_blocks(Blocks.SPAWNER):
		nests[c] = 0.0
		wrecked.erase(c)
	for id: int in [Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER]:
		for c: Vector3i in m.find_blocks(id):
			var s := Sentry.new()
			s.cell = c
			s.kind = sentry_kind(id)
			sentries[c] = s
	if nav != null:
		nav.dirty = true
		nest_nav.dirty = true
		for f: NavField in approach:
			f.dirty = true


func kit(rat: Rat) -> void:
	## Every colony rat carries the Tinker Wrench and the Pump Gun.
	if not on:
		return
	rat.gadgets["pumpgun"] = 1
	rat.gadgets["wrench"] = 1
	rat.equipped = "pumpgun"
	rat.mm_hits = 0
	rat.mats["dirt"] = maxi(int(rat.mats.get("dirt", 0)), Config.MM_START_DIRT)
	rat.mats["stone"] = maxi(int(rat.mats.get("stone", 0)), Config.MM_START_STONE)


func night_length(n: int) -> float:
	## Every night is longer than the one before (up to MM_NIGHT_MAX).
	var first := float(m.settings.get("mm_night_len", Config.MM_NIGHT))
	return minf(first + Config.MM_NIGHT_GROWTH * (n - 1), maxf(first, Config.MM_NIGHT_MAX))


func night_amount() -> float:
	## 0 in full daylight, 1 in the dead of night, easing in and out at dusk and dawn.
	if not on:
		return 0.0
	var day_len := float(m.settings.get("mm_day_len", Config.MM_DAY))
	if night:
		return clampf(phase_t / 6.0, 0.0, 1.0)   # (dark from dusk - which fell over the day's last seconds - until dawn)
	return clampf(1.0 - phase_t / 6.0, 0.0, 1.0) if day_len > 0.0 else 0.0   # (dusk falls over the day's last seconds)


func status_text() -> String:
	var goal := "endless" if days_goal <= 0 else "survive %d" % days_goal
	var gone := in_transit()
	return "%s %d  -  %d:%02d  -  vault %d cheese%s  -  %d machines  (%s)" % [
		"NIGHT" if night else "DAY", day, int(phase_t) / 60, int(phase_t) % 60, m.scores[0],
		("  (%d being carried off!)" % gone) if gone > 0 else "", autos.size(), goal]


# ---------------------------------------------------------------- the clock

func step(dt: float) -> void:
	if not live() or m.replica:
		return
	if m.over:
		_bury()
		return
	if sandbox:
		# Free Build: nothing to do until something is put down
		if autos.is_empty() and nests.is_empty() and sentries.is_empty() and glue_pools.is_empty() and downed.is_empty() and _dead.is_empty():
			return
		if nav == null:
			_begin_fields()
	else:
		if not m.setup_phase.active:   # (the first day waits for the Setup wall)
			phase_t -= dt
		if phase_t <= 0.0:
			if night:
				_dawn()
				if m.over:   # (the last sunrise ends it: nothing else happens this tick)
					_bury()
					return
			else:
				_dusk()
		if vault_empty():
			if night and not _empty_warned:
				_empty_warned = true
				m.toast.emit("Nothing left to steal: the machines want YOU!", -1)
		else:
			_empty_warned = false
		news.step()
	var t0 := Time.get_ticks_usec()
	# the two flow fields never rebuild in the same tick (each is a few ms of work)
	_nav_turn = not _nav_turn
	var want_nest := in_transit() > 0 or (night and not nest_nav.ready)
	if not (want_nest and nest_nav.building and nav.building and _nav_turn):
		nav.step(dt, night or _raiders() or phase_t < 20.0 or not nav.ready)
	if want_nest and not (nav.building and nest_nav.building and not _nav_turn):
		if not nest_nav.building:
			_nest_goals()   # (goals only change between builds)
		nest_nav.step(dt)
	_step_approach(dt, want_nest)
	perf[1] += Time.get_ticks_usec() - t0
	if sandbox:
		_sandbox_nests(dt)
	else:
		_step_nests(dt)
	_step_rats(dt)
	var t1 := Time.get_ticks_usec()
	_tick += 1
	_pack_t -= dt
	if _pack_t <= 0.0:
		_pack_t = Config.MM_PACK_EVERY
		_count_packs()
	# A big night thinks in thirds: each machine decides every
	# MM_THINK_EVERY ticks (20 Hz) with its timers advanced by the time it
	# skipped, while _step_autos still moves every body every tick (60 Hz).
	var every := Config.MM_THINK_EVERY if autos.size() >= Config.MM_THINK_STAGGER_MIN else 1
	for a: Automaton in autos.duplicate():
		if a.hp > 0.0 and (every == 1 or (a.uid + _tick) % every == 0):   # (_remove zeroes hp - cheaper than searching the list)
			_think(a, dt * float(every))
	var t2 := Time.get_ticks_usec()
	perf[2] += t2 - t1
	_step_autos(dt)
	perf[3] += Time.get_ticks_usec() - t2
	_step_heat(dt)
	for a: Automaton in autos.duplicate():
		if a.winding > 0.0:
			a.winding -= dt
			if a.winding <= 0.0:
				_remove(a, false)
	_step_sentries(dt)
	_step_pools(dt)
	if on:
		_check_end()
	_bury()
	perf[0] += Time.get_ticks_usec() - t0


func _raiders() -> bool:
	## Any machine out that walks the routes (a nest's guards don't).
	for a in autos:
		if not a.guard:
			return true
	return false


func _count_packs() -> void:
	## Hounds hunt in packs: each pack-mate within 6 blocks makes them faster.
	## Counted for every Hound together a few times a second, not per Hound
	## per tick (that was N squared on a big night).
	var hounds: Array[Automaton] = []
	for a in autos:
		if a.kind == "hound" and a.hp > 0.0:
			hounds.append(a)
	for a in hounds:
		a.pack = 0
	for i in hounds.size():
		for j in range(i + 1, hounds.size()):
			if hounds[i].position.distance_to(hounds[j].position) < 6.0:
				hounds[i].pack += 1
				hounds[j].pack += 1


func boss_night(n: int) -> bool:
	## Every third night, and the last one.
	return n >= 3 and (n % 3 == 0 or n == days_goal)


func _pick_theme() -> String:
	## Night 4, 7, 10... is a themed one, the others from night 3 now and then; never a
	## boss night, and never the same theme twice running.
	if day < 3 or boss_night(day) or (day % 3 != 1 and _rng.randf() >= 0.3):
		return ""
	var pool: Array = THEMES.keys().filter(func(t: String) -> bool: return t != _last_theme)
	_last_theme = String(pool[_rng.randi() % pool.size()])
	return _last_theme


func _dusk() -> void:
	night = true
	phase_t = night_length(day)
	night_len_now = phase_t
	ready_votes.clear()
	raid_phase = ""
	queue.clear()
	wave_left = 0
	m.fx.emit("mm_dusk", Vector3.ZERO, day)
	if nests.is_empty():
		# every nest wrecked: a peaceful night (new ones turn up in the morning)
		boss_tonight = false
		theme = ""
		if boss_night(day):   # (a boss needs no nest)
			boss_tonight = true
			m.toast.emit("NIGHT %d: no nests, but here comes %s!" % [day, String(ROSTER[boss_kind()]["name"]).to_upper()], -1)
		else:
			m.toast.emit("NIGHT %d: no nests, no machines. Sleep well!" % day, -1)
		return
	boss_tonight = boss_night(day)
	theme = _pick_theme()
	# each nest sends its own share, in three waves through the night
	var ni := 0
	for c: Vector3i in nests:
		var share := nest_share(nests.size(), ni)
		ni += 1
		share = maxi(0, share - _guards_of(c))   # (its guards are the first of its share)
		var times: Array = []
		for i in share:
			var roll := _rng.randf()
			var w: Array = WAVES[2]
			if roll < float(WAVES[0][3]):
				w = WAVES[0]
			elif roll < float(WAVES[0][3]) + float(WAVES[1][3]):
				w = WAVES[1]
			times.append(_rng.randf_range(float(w[1]), float(w[2])) * night_len_now)
		times.sort()
		queue[c] = times
		wave_left += share
	for a in autos:
		a.guard = false   # (off to the vault with the rest)
	news.dusk()


func heat_at(p: Vector3) -> float:
	## How many machines died round here lately (each fading out over MM_HEAT_WINDOW s).
	if heat.is_empty():
		return 0.0
	var x := floori(p.x / HEAT_CELL)
	var z := floori(p.z / HEAT_CELL)
	var n := VoxelWorld.SX / HEAT_CELL
	if x < 0 or z < 0 or x >= n or z >= VoxelWorld.SZ / HEAT_CELL:
		return 0.0
	return heat[x + z * n]


func _add_heat(p: Vector3) -> void:
	## A machine died here: this spot (and, if more die, round it) is hot for
	## the next MM_HEAT_WINDOW seconds.
	if heat.is_empty():
		return
	_deaths.append([p, Config.MM_HEAT_WINDOW])
	_paint_heat(p, 1.0)
	_heat_any = true


func _paint_heat(p: Vector3, w: float) -> void:
	var n := VoxelWorld.SX / HEAT_CELL
	var cx := floori(p.x / HEAT_CELL)
	var cz := floori(p.z / HEAT_CELL)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var z := cz + dz
			if x >= 0 and z >= 0 and x < n and z < VoxelWorld.SZ / HEAT_CELL:
				heat[x + z * n] += w if dx == 0 and dz == 0 else w * 0.35


func _step_heat(dt: float) -> void:
	## Twice a second the map is redrawn from the deaths still in the window:
	## a fresh death counts 1, fading to a half by the end of the window
	## (MM_HEAT_WINDOW s), when it drops off.
	if not _heat_any:
		_heat_t = 0.0
		return
	_heat_t += dt
	if _heat_t < 0.5:
		return
	var step := _heat_t
	_heat_t = 0.0
	heat.fill(0.0)
	var keep: Array = []
	for d: Array in _deaths:
		d[1] = float(d[1]) - step
		if float(d[1]) > 0.0:
			keep.append(d)
			_paint_heat(d[0], 0.5 + 0.5 * float(d[1]) / Config.MM_HEAT_WINDOW)
	_deaths = keep
	_heat_any = not keep.is_empty()


func _reroute(a: Automaton, field: NavField, feet: Vector3i, dt: float) -> void:
	## Now and then a machine looks down its route (to the vault, or a
	## carrier's to its nest); where machines died in the last half minute it
	## goes round: to a point on the field off to the cooler side of the hot
	## spot and a little past it, then on along the route from there. A hot
	## spot right at the end of the route (the vault, the nest) it walks into
	## anyway - that's where it is going.
	a.reroute_t -= dt
	if a.reroute_t > 0.0 or a.detour_goal_t > 0.0 or field == null or not field.ready or not _heat_any:
		return
	# 0.4-0.6 s, spread by machine so a crowd doesn't all look ahead on the same tick
	a.reroute_t = 0.4 + 0.2 * fposmod(a.uid * 0.618, 1.0)
	var c: Variant = feet
	var hot := 0.0
	var hot_cell := feet
	for i in 16:
		c = field.downhill(c as Vector3i)
		if c == null:
			break
		var h := heat_at(Vector3(c as Vector3i))
		if h > hot:
			hot = h
			hot_cell = c
	if hot < Config.MM_HEAT_AVOID or field.at(hot_cell) < 8:
		return
	var hot_at := Vector3(hot_cell) + Vector3(0.5, 0, 0.5)
	var away := hot_at - a.position
	away.y = 0.0
	if away.length() < 0.5:
		away = Vector3(-sin(a.yaw), 0, -cos(a.yaw))
	var fwd := away.normalized()
	var side := Vector3(-fwd.z, 0, fwd.x)
	var best: Variant = null
	var best_score := 1e9
	for r: float in [7.0, 10.0, 13.0]:
		for s: float in [1.0, -1.0]:
			var q := hot_at + side * s * r + fwd * 2.0
			var cell: Variant = _field_cell_near(field, q, hot_cell.y)
			if cell == null:
				continue
			var h := heat_at(Vector3(cell as Vector3i))
			if h >= Config.MM_HEAT_AVOID * 0.5:
				continue
			# cool, and not far out of the way
			var score := h * 10.0 + float(field.at(cell as Vector3i)) * 0.5 + r * 0.3 + _rng.randf() * 0.5
			if score < best_score:
				best_score = score
				best = cell
	if best == null:
		return
	a.detour_goal = Vector3(best as Vector3i) + Vector3(0.5, 0, 0.5)
	a.detour_goal_t = 8.0


func _field_cell_near(field: NavField, q: Vector3, y0: int) -> Variant:
	## A cell of the field in the column at q, near height y0 (the field is
	## where a machine can stand and still get where it's going).
	var x := floori(q.x)
	var z := floori(q.z)
	if x < 1 or z < 1 or x >= VoxelWorld.SX - 1 or z >= VoxelWorld.SZ - 1:
		return null
	for dy: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
		var cell := Vector3i(x, y0 + dy, z)
		if field.at(cell) >= 0:
			return cell
	return null


func _loose_cheese(p: Vector3, radius: float) -> Match.Pickup:
	var best: Match.Pickup = null
	var bd := radius
	for pk in m.pickups:
		if pk.kind == "cheese" and not pk.rig and pk.pos.y - p.y < 2.5:   # (an arm holding it holds on; up on a pillar it's out of reach)
			var d := pk.pos.distance_to(p)
			if d < bd:
				bd = d
				best = pk
	return best


func bonk_auto(rat: Rat, a: Automaton) -> bool:
	## A bonk shoves a machine back, dazes it for a moment (MM_BONK_STUN; a
	## boss shrugs it off quicker), knocks any cheese it carries loose and
	## dents it a little (MM_BONK_DAMAGE). It does notice who did it.
	if a == null or not autos.has(a) or rat.bonk_cd > m.cd_slack(rat) or rat.stun > 0.0 or rat.mm_grace > 0.0:
		return false
	if rat.center().distance_to(a.center()) > Config.BONK_RANGE + a.body_r + (0.7 if rat.net_peer != 0 else 0.0) or not m.in_view(rat, a):
		return false
	rat.bonk_cd = Config.BONK_COOLDOWN
	rat.dig_cd = 1.0 / Config.DIG_RATE
	rat.play_action("attack", 0.3)
	if m.replica:
		m.remote.act("bonk_auto", [a.uid])
		return true
	var dir := a.position - rat.position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	var heft := 0.15 if a.is_boss() else clampf(0.3 / maxf(a.body_r, 0.1), 0.45, 1.3)   # (big machines budge less)
	a.vel = dir * Config.MM_BONK_PUSH * heft + Vector3(0, 3.0 * heft, 0)
	a.knock = 0.35
	a.on_floor = false
	a.provoked_by = rat.id
	a.provoked_t = m.time
	m.tally(rat, "bonks")   # (a shove landed; scrapping a machine counts under "machines")
	if a.state == "windup" or a.state == "build":
		a.state = ""   # (a Clockwork Rat knocked off its building)
		a.build_t = 0.0
	a.stun = maxf(a.stun, Config.MM_BONK_STUN_BOSS if a.is_boss() else Config.MM_BONK_STUN)
	a.wish = Vector3.ZERO
	if a.cheese > 0:
		drop_cheese(a)
		m.toast.emit(LOOSE_LINE, -1)
	m.fx.emit("mm_bonked", a.center(), a.kind)
	damage_auto(a, Config.MM_BONK_DAMAGE, rat)   # (last: a dent can scrap a Clamper)
	return true


func _decoy_near(a: Automaton) -> Array:
	## The nearest decoy a machine would chase: [where, "block", cell] or
	## [where, "windup", walker]; [] when none is in range.
	var best: Array = []
	var bd := Config.MM_DECOY_RANGE
	for cell: Vector3i in m.decoys:
		var p := Vector3(cell) + Vector3(0.5, 0.0, 0.5)
		var d := p.distance_to(a.position)
		if d < bd and absf(p.y - a.position.y) < 2.5:   # (not one stuck up a wall)
			bd = d
			best = [p, "block", cell]
	for w: WindupSystem.Walker in m.windup.walkers:
		if is_instance_valid(w.body):
			var d := w.body.position.distance_to(a.position)
			if d < bd:
				bd = d
				best = [w.body.position, "windup", w]
	return best


func _spring_decoy(a: Automaton, lure: Array) -> void:
	if lure[1] == "block":
		var cell: Vector3i = lure[2]
		m.world.set_block(cell, Blocks.AIR)
		m.decoys.erase(cell)
		a.stun = maxf(a.stun, Config.MM_DECOY_DAZE)
		a.state = "dazed"
		a.state_t = Config.MM_DECOY_DAZE
		m.fx.emit("decoy", Vector3(cell), null)
		m.fx.emit("mm_decoyed", a.center(), a.kind)
	else:
		m.windup.explode(lure[2])   # (a TNT-sized blast right in among them)


func raid_size() -> float:
	## Machines a night sends from MM_SPAWNERS nests: more every night, more for a
	## bigger colony and on harder settings, and most of all on the last night.
	var crowd := 1.0 + Config.MM_PLAYER_SCALE * (maxi(1, m.rats.size()) - 1)
	var last := Config.MM_LAST_NIGHT if days_goal > 1 and day == days_goal else 1.0
	return (Config.MM_WAVE_BASE + Config.MM_WAVE_PER_DAY * (day - 1)) * difficulty * crowd * last


func raid_total(count: int) -> int:
	## How many machines `count` nests send tonight between them. Up to
	## MM_SPAWNERS nests each send an equal part of raid_size() (wreck one,
	## the raid shrinks); the nests that turn up every dawn beyond those add
	## only MM_WAVE_PER_NEST each to the whole - a new nest is another way in,
	## not another whole raid on top. At least one machine a nest.
	var spawners := float(Config.MM_SPAWNERS)
	var total := raid_size() * (minf(count, spawners) / spawners) * (1.0 + Config.MM_WAVE_PER_NEST * maxf(0.0, count - spawners))
	return maxi(count, roundi(total))


func nest_share(count: int, i := 0) -> int:
	## The machines nest `i` of `count` sends: raid_total() shared out evenly,
	## the first few nests taking one more for the remainder (rounded once, so
	## the raid still grows a little every night).
	var total := raid_total(count)
	var c := maxi(count, 1)
	return total / c + (1 if i < total % c else 0)


func vote_ready(rat: Rat) -> String:
	## T in daylight: ready for nightfall. When the whole colony (its players;
	## bots always agree) is ready, dusk falls straight away.
	if m.replica:
		return m.remote.act("mm_ready", [])
	if not on or night or m.over or m.setup_phase.active:
		return "You can only be ready for night by day"
	if ready_votes.has(rat.id):
		ready_votes.erase(rat.id)
	else:
		ready_votes[rat.id] = true
	_check_ready()   # (no toast per vote: the status line shows Ready n/m)
	return ""


func seat_changed(rat: Rat) -> void:
	## A player took a seat or left it (a bot takes over): their vote goes
	## with them, and the rest may now be everyone.
	ready_votes.erase(rat.id)
	if on and not m.replica and not night and not m.over:
		_check_ready()


func _check_ready() -> Vector2i:
	## (players, ready); when every player is ready, night falls.
	var need := 0
	var have := 0
	for r in m.rats:
		if not r.is_bot:
			need += 1
			if ready_votes.has(r.id):
				have += 1
	if need > 0 and have >= need and phase_t > Config.MM_READY_DUSK:
		phase_t = Config.MM_READY_DUSK   # (the NIGHT line follows at once)
	return Vector2i(need, have)


func _dawn() -> void:
	night = false
	nights_done += 1
	m.fx.emit("mm_dawn", Vector3.ZERO, day)
	if days_goal > 0 and nights_done >= days_goal:
		_finish(0, "")
		return
	day += 1
	phase_t = float(m.settings.get("mm_day_len", Config.MM_DAY))
	# what is still out at sunrise winds down and seizes up (eyes flickering out)
	for a: Automaton in autos:
		drop_cheese(a)
		a.winding = Config.MM_WINDDOWN
		a.state = "winddown"
		a.state_t = 99.0
		a.wish = Vector3.ZERO
	for r in m.rats:
		r.mites = 0   # (Clampers clipped on wind down too)
	queue.clear()
	wave_left = 0
	raid_phase = ""
	# one new nest, and never fewer than the first morning had (wrecking one is for tonight)
	var more := nests.size() < Config.MM_SPAWNERS_MAX
	if more:
		_new_nest()
	for i in Config.MM_SPAWNERS - nests.size():
		_new_nest()
	_post_guards()
	m.toast.emit("DAY %d: you made it! %d nests are out there." % [day, nests.size()], -1)


func _check_end() -> void:
	## The vault at 0 is the end, even with stolen cheese still on its way to
	## a nest (the first night's protected last cheese can't be taken).
	if m.scores[0] <= 0 and nights_done >= Config.MM_GRACE_DAYS:
		_finish(1, "")


func _finish(team: int, text: String) -> void:
	if m.over:
		return   # (one ending only)
	m.over = true
	m.winner = team
	m.end_note = text   # (on the results screen: a toast would be hidden under it)
	m.won.emit(team)
	Log.info("menagerie over: %s after %d nights, %d machines scrapped" % ["won" if team == 0 else "lost", nights_done, killed])


func vault_empty() -> bool:
	## Nothing left in the vault the machines can take (the starting
	## protection keeps the last cheese until the first night has passed).
	return m.scores[0] <= (1 if nights_done < Config.MM_GRACE_DAYS else 0)


func take_cheese(n: int) -> int:
	## Cheese grabbed out of the vault; the starting protection
	## keeps the last one until the first night has passed.
	var floor_ := 1 if nights_done < Config.MM_GRACE_DAYS else 0
	var took := clampi(m.scores[0] - floor_, 0, n)
	m.scores[0] -= took
	if took > 0:
		m.score_changed.emit()
	return took


# ---------------------------------------------------------------- nests and raids

func cavern() -> bool:
	## The Cavern Fields map (the mode's default) rather than the island.
	return String(m.settings.get("mm_map", "cavern")) == "cavern" and String(m.settings.get("map_file", "")) == "" \
		and not Arenas.has(String(m.settings.get("arena", "")))


func _new_nest() -> void:
	## A new automaton nest, as far round the colony as it can be from the
	## nests already out there (by the angle they are seen at from the vault),
	## so the raids come in from several sides. The Cavern Fields (and the
	## arenas) have their nest slots in caves; otherwise open ground well away
	## from the colony. (Each slot is checked again now: the floor under it may
	## have been dug out since the map was made, or the way in blocked.)
	var free := _free_slots()
	if free.is_empty() and not wrecked.is_empty():
		wrecked.clear()   # (every cave used up: back into the wrecked ones)
		free = _free_slots()
	if free.is_empty():
		var home := MapGenerator.base_center(0)
		for attempt in 160:
			if free.size() >= 24:
				break
			var x := _rng.randi_range(6, VoxelWorld.SX - 7)
			var z := _rng.randi_range(6, VoxelWorld.SZ - 7)
			if Vector2(x - home.x, z - home.z).length() < 38.0:
				continue
			var y := m.world.surface_y(x, z)
			var c := Vector3i(x, y, z)
			if y < 3 or y >= VoxelWorld.SY - 3 or MapGenerator.in_any_base(c, 3.0) or nests.has(c):
				continue
			var below := m.world.get_cell(c + Vector3i.DOWN)
			if below == Blocks.WATER or below == Blocks.LAVA:
				continue
			free.append(c)
	var best: Variant = null
	var best_gap := -1.0
	for c in free:
		var gap := _nest_gap(c)
		if gap > best_gap + 0.001:
			best_gap = gap
			best = c
	if best != null:
		m.world.set_block(best as Vector3i, Blocks.SPAWNER)
		nests[best] = 0.0


func _free_slots() -> Array[Vector3i]:
	var free: Array[Vector3i] = []
	for c in cave_slots:
		if not nests.has(c) and not wrecked.has(c) and m.world.get_cell(c) == Blocks.AIR \
				and Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] == 1 and Arenas.passable(m.world.get_cell(c + Vector3i.UP)):
			free.append(c)
	return free


func _nest_gap(c: Vector3i) -> float:
	## How far round (radians, as seen from the vault) a nest at c would be
	## from the nearest nest already out: bigger is better spread.
	var home := MapGenerator.base_center(0)
	var ang := Vector2(c.x - home.x, c.z - home.z).angle()
	var gap := PI
	for n: Vector3i in nests:
		gap = minf(gap, absf(angle_difference(ang, Vector2(n.x - home.x, n.z - home.z).angle())))
	return gap


func _make_gates() -> void:
	## The approach gates: points MM_GATE_RANGE out from the vault on the side
	## the map opens towards - straight in, and MM_GATE_SPREAD degrees either
	## side - each with a flow field of its own. Most machines make for one of
	## them first and only then go in, so a raid comes at the colony from
	## several sides instead of all down the one shortest route.
	approach.clear()
	gates.clear()
	var home := MapGenerator.base_center(0)
	var mid := Vector2(VoxelWorld.SX * 0.5 - home.x, VoxelWorld.SZ * 0.5 - home.z).angle()
	for deg: float in [-Config.MM_GATE_SPREAD, 0.0, Config.MM_GATE_SPREAD]:
		var ang := mid + deg_to_rad(deg)
		var cell: Variant = _gate_cell(Vector2(home.x, home.z) + Vector2(cos(ang), sin(ang)) * Config.MM_GATE_RANGE)
		if cell == null:
			continue
		gates.append(cell)
		var f := NavField.new(m.world)
		f.keep_out_round(home, Config.MM_GATE_RANGE * 0.7)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				f.goals.append((cell as Vector3i) + Vector3i(dx, 0, dz))
		approach.append(f)


func _gate_cell(want: Vector2) -> Variant:
	## The open ground nearest `want` (within 8 columns) a machine can stand
	## on: the top standing cell of a column, near ground level, dry, and not
	## in a base.
	var best: Variant = null
	var best_s := 1e9
	for dx in range(-8, 9):
		for dz in range(-8, 9):
			var x := roundi(want.x) + dx
			var z := roundi(want.y) + dz
			if x < 3 or z < 3 or x >= VoxelWorld.SX - 3 or z >= VoxelWorld.SZ - 3:
				continue
			for y in range(VoxelWorld.SY - 2, 0, -1):
				if MenagerieSystem.solid_to_autos(m.world.get_block(x, y - 1, z)) or m.world.get_block(x, y - 1, z) == Blocks.WATER:
					if nav.standable(x, y, z) and m.world.get_block(x, y, z) != Blocks.WATER \
							and not MapGenerator.in_any_base(Vector3i(x, y, z), 2.0):
						var s := Vector2(dx, dz).length() + 2.0 * absf(y - MapGenerator.GROUND)
						if s < best_s:
							best_s = s
							best = Vector3i(x, y, z)
					break
	return best


func _step_approach(dt: float, want_nest: bool) -> void:
	## The approach fields build one at a time, and only on ticks the vault
	## and nest fields leave free (no extra cost at the busiest moments).
	if approach.is_empty():
		return
	var cur: NavField = approach[_gate_turn % approach.size()]
	for f: NavField in approach:
		if f != cur and not f.building:
			f.step(dt, false)   # (just counts down its rest)
	if not (nav.building or (want_nest and nest_nav.building)):
		cur.step(dt, night or _raiders() or phase_t < 20.0)
	if not cur.building:
		_gate_turn += 1


func _flank_for(a: Automaton, k: int) -> int:
	## Which approach gate a machine makes for (-1: straight in). Spread
	## evenly over the gates and the straight way, by its id.
	return (a.uid + k) % (gates.size() + 1) - 1


func on_remote_block(cell: Vector3i, old_id: int, new_id: int) -> void:
	## A joined player's game: just which nests stand (the chalk routes).
	if new_id == Blocks.SPAWNER:
		nests[cell] = 0.0
	elif old_id == Blocks.SPAWNER:
		nests.erase(cell)


func _routes_changed() -> void:
	## The way round has changed: rebuild the fields when next due.
	if nav == null:
		return
	nav.dirty = true
	nest_nav.dirty = true
	for f: NavField in approach:
		f.dirty = true


func on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if not live():
		return
	if MenagerieSystem.solid_to_autos(old_id) != MenagerieSystem.solid_to_autos(new_id):
		_routes_changed()
	if old_id == Blocks.SPAWNER and new_id != Blocks.SPAWNER:
		var was := news.tonight()
		var lost := 0
		nests.erase(cell)
		wrecked[cell] = 0.0
		if queue.has(cell):
			# its share of tonight's raid never comes
			lost = (queue[cell] as Array).size()
			wave_left -= lost
			queue.erase(cell)
		# the nest bursts into scrap for the colony (exactly MM_SPAWNER_SCRAP, in five)
		for i in 5:
			var p := m.spawn_pickup("scrap", Vector3(cell) + Vector3(0.5, 0.6, 0.5),
				Vector3(_rng.randf_range(-3, 3), 5.0, _rng.randf_range(-3, 3)))
			p.mats = {"scrap": Config.MM_SPAWNER_SCRAP / 5 + (1 if i < Config.MM_SPAWNER_SCRAP % 5 else 0)}
			p.earned = true
		m.fx.emit("mm_nest_down", Vector3(cell), null)
		news.nest_down(was, lost)
	elif new_id == Blocks.SPAWNER:
		nests[cell] = 0.0
		wrecked.erase(cell)
	if Blocks.is_sentry(new_id):
		var s := Sentry.new()
		s.cell = cell
		s.kind = sentry_kind(new_id)
		sentries[cell] = s
	elif sentries.has(cell) and new_id != old_id:
		sentries.erase(cell)


func _sandbox_nests(dt: float) -> void:
	## Free Build: every nest put down sends one machine of the ordinary
	## raid mix every SANDBOX_NEST_EVERY seconds, while there is room.
	if nests.is_empty():
		return
	_sandbox_nest_t -= dt
	if _sandbox_nest_t > 0.0:
		return
	_sandbox_nest_t = Config.SANDBOX_NEST_EVERY
	for c: Vector3i in nests.keys():
		if autos.size() >= Config.SANDBOX_MAX_MOBS:
			return
		var kinds: Array = ROSTER.keys().filter(func(k: String) -> bool: return not bool(ROSTER[k].get("boss", false)))
		spawn(String(kinds[_rng.randi() % kinds.size()]), c)


func spawn_at(kind: String, feet: Vector3) -> Automaton:
	## (the Sandbox) One machine standing at `feet`; null at the sandbox's cap.
	if not ROSTER.has(kind) or autos.size() >= Config.SANDBOX_MAX_MOBS:
		return null
	if nav == null:
		_begin_fields()
	var cell := Vector3i(floori(feet.x), floori(feet.y) - 1, floori(feet.z))
	var a := spawn(kind, cell, true)
	if a != null:
		a.position = feet + Vector3(0, 0.05, 0)
		a.unstick()
	return a


func clear_machines() -> int:
	## (the Sandbox) Every machine wound down and put away; how many there were.
	var n := 0
	for a: Automaton in autos.duplicate():
		if a.hp > 0.0:
			_remove(a, false)
			n += 1
	tethers.clear()
	for r in m.rats:
		r.mites = 0
	return n


func _step_nests(_dt: float) -> void:
	if not night:
		return
	if boss_tonight:
		boss_tonight = false
		var from: Array = nests.keys() if not nests.is_empty() else wrecked.keys()   # (no nest left: out of a wrecked one)
		if not from.is_empty():
			spawn(boss_kind(), from[_rng.randi() % from.size()], true)
	if nests.is_empty():
		return
	var elapsed := night_len_now - phase_t
	var wave := "opening"
	for w: Array in WAVES:
		if elapsed >= float(w[1]) * night_len_now:
			wave = String(w[0])
	if wave != raid_phase:
		raid_phase = wave
		if wave_left > 0:   # (nobody left to come: nothing to say)
			m.fx.emit("mm_phase", Vector3.ZERO, wave)
			news.wave(wave)
	for c: Vector3i in queue.keys():
		if not nests.has(c):
			# wrecked: the rest of its share never comes
			wave_left -= (queue[c] as Array).size()
			queue.erase(c)
			continue
		var q: Array = queue[c]
		while not q.is_empty() and float(q[0]) <= elapsed and autos.size() < Config.MM_MAX_ALIVE:
			q.pop_front()
			wave_left -= 1
			var kind := pick_kind()
			for n in int(ROSTER[kind].get("group", 1)):
				if spawn(kind, c) == null:
					break   # (the population cap: the rest of the group never comes)


func boss_kind() -> String:
	## Tonight's boss: Iron Tom and the Shredder take turns (Iron Tom first).
	var nth := day / 3 + (1 if day == days_goal and day % 3 != 0 else 0)   # (the last night's is one more)
	return "iron_tom" if nth % 2 == 1 or day < 3 else "shredder"


func category_mix(n: int) -> Vector3:
	## Follower / specialist / breacher shares on night n.
	var lo: Array = MIX[0]
	var hi: Array = MIX[MIX.size() - 1]
	for row: Array in MIX:
		if int(row[0]) <= n:
			lo = row
		if int(row[0]) >= n:
			hi = row
			break
	var t := 0.0 if int(hi[0]) == int(lo[0]) else float(n - int(lo[0])) / float(int(hi[0]) - int(lo[0]))
	return Vector3(lerpf(lo[1], hi[1], t), lerpf(lo[2], hi[2], t), lerpf(lo[3], hi[3], t))


func wave_mix(n: int, wave: String) -> Vector3:
	## category_mix in one wave of the night: the opening leans on followers, the
	## midnight siege on specialists and breachers. (Shares: they need not add up to 1.)
	var mix := category_mix(n)
	if wave == "opening" or wave == "":
		mix.x += 0.15
	elif wave == "siege":
		mix.y *= 1.4
		mix.z *= 1.6
	return mix


func pick_kind() -> String:
	## A machine for tonight's raid: its category by the night's mix (the
	## opening wave leans on followers, the midnight siege on specialists and
	## breachers), then one of that category's machines that is out by now.
	if theme != "" and _rng.randf() < 0.5:
		var pool: Array = THEMES[theme][1]
		return String(pool[_rng.randi() % pool.size()])
	var mix := wave_mix(day, raid_phase)
	var roll := _rng.randf() * (mix.x + mix.y + mix.z)
	var cat := "follower" if roll < mix.x else ("specialist" if roll < mix.x + mix.y else "breacher")
	var pick := _pick_in(cat)
	return pick if pick != "" else _pick_in("follower")


func _pick_in(cat: String) -> String:
	var total := 0
	for k: String in ROSTER:
		if CATEGORY.get(k, "") == cat and int(ROSTER[k]["day"]) <= day and int(ROSTER[k]["weight"]) > 0:
			total += int(ROSTER[k]["weight"])
	if total <= 0:
		return ""
	var roll := _rng.randi_range(1, total)
	for k: String in ROSTER:
		if CATEGORY.get(k, "") == cat and int(ROSTER[k]["day"]) <= day and int(ROSTER[k]["weight"]) > 0:
			roll -= int(ROSTER[k]["weight"])
			if roll <= 0:
				return k
	return ""


func spawn(kind: String, at_nest: Vector3i, force := false) -> Automaton:
	## A new machine, or null at the population cap (MM_MAX_ALIVE; only the
	## boss is let through, so a boss night always has its boss).
	if autos.size() >= Config.MM_MAX_ALIVE and not force:
		return null
	var a := Automaton.new()
	a.setup_auto(m.world, _uid, kind)
	a.winds = m.rube.winds   # (Desk Fans carry machines as they carry rats and cheese)
	_uid += 1
	a.nest = at_nest
	a.flank = _flank_for(a, 0)
	a.max_hp *= hp_mult()
	a.hp = a.max_hp
	a.position = Vector3(at_nest) + Vector3(0.5 + _rng.randf_range(-0.3, 0.3), 1.05, 0.5 + _rng.randf_range(-0.3, 0.3))
	a.unstick()
	autos.append(a)
	m.fx.emit("mm_spawn", a.position, kind)
	if a.is_boss():
		var boss := String(a.def["name"]).to_upper()
		m.toast.emit("%s is here! %s" % [boss, "Pump it, wrench it, blow it up!" if a.kind == "iron_tom" else "It eats walls: keep it away!"], -1)
		m.add_marker(a.position + Vector3(0, 3, 0), boss, 0, 10.0)
	return a


func hp_mult() -> float:
	## Machines start at double hp, and get 5% tougher every night (up to +75%).
	return Config.MM_HP_MULT * (1.0 + minf(Config.MM_HP_GROWTH * (day - 1), Config.MM_HP_GROWTH_MAX))


func by_uid(id: int) -> Automaton:
	for a in autos:
		if a.uid == id:
			return a
	return null


# ---------------------------------------------------------------- the machines' minds

func _think(a: Automaton, dt: float) -> void:
	a.tick_status(dt)
	a.wish = Vector3.ZERO
	a.jump_pressed = false
	a.jump_held = false
	if a.hp <= 0.0 or a.stun > 0.0 or a.winding > 0.0:
		return   # (dazed: a mouse trap, a shake-off; or winding down at sunrise)
	if a.mites_on >= 0:
		return   # (clinging to a rat: moves with it)
	if a.guard:
		_guard(a, dt)
		return
	var role := String(a.def["role"])
	var goal: Variant = null      # where it is heading
	var target: Rat = null
	# Hounds hunt in packs: each pack-mate nearby makes them faster
	# (a.pack is counted for every Hound at once by _count_packs, every MM_PACK_EVERY)
	# The vault comes first; a rat is only worth going after for a reason
	# (see _pick_target): it carries cheese, it hit this machine, it is
	# wrecking a nest - or the machine is a Hound or Pouncer, which hunt anyone.
	target = _pick_target(a)
	a.target_rat = target.id if target != null else -1
	if role == "disruptor" and a.cheese == 0:
		# the Inkling goes for the colony's sentries: close enough to squirt
		var ts := _nearest_sentry(a.position, Config.MM_INK_SEEK)
		if ts != null and ts.jammed <= 0.5:
			var sp := Vector3(ts.cell) + Vector3(0.5, 0, 0.5)
			if sp.distance_to(a.position) > Config.MM_INK_RANGE * 0.8 or not m.world.line_of_sight(a.eye(), sp + Vector3(0, 0.7, 0)):
				goal = sp
	if a.kind == "shredder" and a.cheese == 0 and goal == null:
		# the Shredder makes for the nearest thing the colony built
		var prey: Variant = _built_near(a)
		if prey != null:
			goal = prey
	if role == "breaker":
		var s := _nearest_sentry(a.position, 6.0)    # (a sentry in the way; they don't go hunting for them)
		if s != null and _in_reach_y(a, s.cell.y):
			goal = Vector3(s.cell) + Vector3(0.5, 0, 0.5)
			if a.position.distance_to(goal) < float(a.def["reach"]) + 0.8:
				_hit_sentry(a, s)
	# decoys: an empty-handed machine can't resist a Cheese Decoy (it bites in
	# and is left dazed) or a Wind-up Decoy (it catches it - and it goes off)
	if a.cheese == 0:
		var lure: Array = _decoy_near(a)
		if not lure.is_empty():
			goal = lure[0]
			target = null
			if (lure[0] as Vector3).distance_to(a.position) < 1.3 + a.body_r:
				_spring_decoy(a, lure)
				if a.hp <= 0.0 or not autos.has(a):
					return
	# loose cheese on the ground: an empty-handed machine goes for it (and any
	# machine with room grabs what it runs over); off it goes to a nest
	if a.cheese < a.carry_cap():
		var loose := _loose_cheese(a.center(), Config.MM_LOOSE_RANGE if a.cheese == 0 else 1.4 + a.body_r)
		if loose != null:
			if loose.pos.distance_to(a.center()) < 1.0 + a.body_r:
				m.pickups.erase(loose)
				a.cheese += 1
				if loose.vault:
					a.vault_cheese += 1
				a.carrying = true
				m.fx.emit("mm_steal", a.position, 1)
				if a.cheese == 1:
					m.toast.emit(MenagerieNews.thief(a, "took loose cheese! Stop it!"), -1)
			elif a.cheese == 0:
				goal = loose.pos
				target = null
	# hauling stolen cheese: straight home to a nest, ignoring rats; only
	# cheese delivered to a nest is lost for good
	if a.cheese > 0:
		var home: Variant = _home_nest(a)
		target = null
		if home == null:
			goal = Vector3(VoxelWorld.SX - 8, 0, VoxelWorld.SZ - 8)   # (no nests left: off into the wilds)
		else:
			goal = Vector3(home as Vector3i) + Vector3(0.5, 1, 0.5)
			a.state = "carry"
			var at_nest := false
			for c: Vector3i in nests:
				if (Vector3(c) + Vector3(0.5, 1, 0.5)).distance_to(a.position) < 2.2:
					at_nest = true
					break
			if at_nest:
				# delivered: the cheese is gone for good - and it heads back for more
				m.fx.emit("mm_stolen", a.position, a.cheese)
				m.toast.emit(MenagerieNews.thief(a, "got away with %d cheese! It's gone." % a.cheese), -1)
				a.cheese = 0
				a.vault_cheese = 0
				a.carrying = false
				a.state = ""
				a.flank = _flank_for(a, int(m.time))   # (back for more: maybe from another side)
				a.flank_off = 0.0
				goal = null
	_abilities(a, target, dt)
	if a.hp <= 0.0 or not autos.has(a):
		return
	# in the colony: prise a cheese out of the vault, then lug it off for
	# home - rats standing on the vault don't stop it (it swipes at them as it works)
	var in_vault := MapGenerator.base_zone(0).grow(0.5).has_point(a.position + Vector3(0, 0.3, 0))
	if in_vault and a.cheese == 0 and a.carry_cap() > 0 and not vault_empty():
		var pest := _nearest_rat(a.position, float(a.def["reach"]))
		if pest != null and a.attack_cd <= 0.0:
			_attack_rat(a, pest)
			if not autos.has(a):
				return
		a.wish = Vector3.ZERO
		a.grab_t += dt * (2.0 if role == "thief" else 1.0)
		a.state = "grab"
		a.state_t = 0.3
		if a.grab_t >= GRAB_TIME:
			a.grab_t = 0.0
			var took := take_cheese(a.carry_cap())
			if took > 0:
				a.cheese = took
				a.vault_cheese = took
				a.carrying = true
				m.fx.emit("mm_steal", a.position, took)
				m.toast.emit(MenagerieNews.thief(a, "stole a cheese! Stop it!"), -1)
				m.add_marker(a.position + Vector3(0, 2, 0), "THIEF!", 0, 6.0)
		return
	if target != null and goal == null:
		var dist := a.position.distance_to(target.position)
		if dist <= float(a.def["reach"]) and a.attack_cd <= 0.0:
			_attack_rat(a, target)
			if not autos.has(a):
				return   # (a Clamper that clipped on)
		# close in to arm's length and stop there - only Clampers clip right on
		var stop := 0.0 if a.kind == "clamper" else a.body_r + Rat.RADIUS + 0.45
		if dist <= stop:
			var to := target.position - a.position
			a.yaw = atan2(-to.x, -to.z)
			a.wish = Vector3.ZERO
			return
		goal = target.position
	_steer(a, goal, dt)


# ---------------------------------------------------------------- the nests' guards (by day)

func guard_count() -> int:
	## Guards at each nest today.
	return mini(Config.MM_GUARDS + (day - 1) / Config.MM_GUARD_DAYS + (1 if m.rats.size() >= 4 else 0), Config.MM_GUARDS_MAX)


func _guards_of(c: Vector3i) -> int:
	var n := 0
	for a in autos:
		if a.guard and a.nest == c and a.hp > 0.0:
			n += 1
	return n


func _post_guards() -> void:
	## Every morning: machines round each nest, so wrecking one is a fight.
	if not bool(m.settings.get("mm_guards", true)):
		return   # (tests)
	for c: Vector3i in nests:
		for i in guard_count() - _guards_of(c):
			_post_guard(c, i)


func _post_guard(c: Vector3i, i: int) -> void:
	var kind := "pouncer" if i % 2 == 1 else "hound"
	if i == 2 and day >= int(ROSTER["rhino"]["day"]):
		kind = "rhino"
	var a := spawn(kind, c)
	if a != null:
		a.guard = true


func _guard(a: Automaton, dt: float) -> void:
	## Stays by its nest and goes for any rat that comes near. No stealing.
	var home := Vector3(a.nest) + Vector3(0.5, 1.0, 0.5)
	var off := a.position.distance_to(home)
	if off > Config.MM_GUARD_LEASH + 6.0:   # (blown or thrown a long way off: it walks out of its nest again)
		a.position = home + Vector3(0, 0.05, 0)
		a.unstick()
		return
	var foe: Rat = null
	var bd := Config.MM_GUARD_SIGHT
	for r in m.rats:
		var d := r.position.distance_to(a.position)
		var hit_me := r.id == a.provoked_by and m.time - a.provoked_t < Config.MM_RETALIATE
		if _targetable(r) and r.position.distance_to(home) < Config.MM_GUARD_LEASH and (d < bd or (hit_me and foe == null)):
			bd = minf(d, bd)
			foe = r
	a.target_rat = foe.id if foe != null else -1
	_abilities(a, foe, dt)
	if a.hp <= 0.0 or not autos.has(a):
		return
	if foe == null:
		# a slow turn round the nest, stopping now and then
		var ang := float(a.uid) * 2.4 + floorf(m.time / 4.0 + float(a.uid) * 0.37) * 1.3
		var post := home + Vector3(cos(ang), 0, sin(ang)) * 3.0
		var flat := Vector2(post.x - a.position.x, post.z - a.position.z).length()
		if flat > 0.8 and a.stuck_t < 1.0:
			_steer(a, post, dt)
			a.wish = Vector3.ZERO if _bad_step(a, 1) else a.wish * 0.5
		return
	var dist := a.position.distance_to(foe.position)
	if dist <= float(a.def["reach"]) and a.attack_cd <= 0.0:
		_attack_rat(a, foe)
	if dist <= a.body_r + Rat.RADIUS + 0.45:
		var to := foe.position - a.position
		a.yaw = atan2(-to.x, -to.z)
		return
	_steer(a, foe.position, dt)
	if _bad_step(a, 2):
		a.wish = Vector3.ZERO


func _bad_step(a: Automaton, drop: int) -> bool:
	## A guard knows its cave: no walking into the lava pool, or off a ledge more
	## than `drop` blocks down.
	if a.wish == Vector3.ZERO:
		return false
	for reach: float in [0.6, 1.4]:
		var c := Vector3i((a.position + a.wish.normalized() * reach + Vector3(0, 0.2, 0)).floor())
		var floored := false
		for dy in drop + 2:
			var id := m.world.get_cell(c + Vector3i(0, -dy, 0))
			if id == Blocks.LAVA:
				return true
			if MenagerieSystem.solid_to_autos(id):
				floored = true
				break
		if not floored:
			return true
	return false


func _nest_goals() -> void:
	## The open cells around every nest: where the nest field starts from.
	var g: Array[Vector3i] = []
	for c: Vector3i in nests:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]:
			g.append(c + d)
	if g != nest_nav.goals:
		nest_nav.dirty = true
	nest_nav.goals = g


func _steer(a: Automaton, goal: Variant, dt: float) -> void:
	var dir := Vector3.ZERO
	var feet := Vector3i(floori(a.position.x), floori(a.position.y + 0.05), floori(a.position.z))
	var field := nest_nav if a.cheese > 0 and nest_nav != null and nest_nav.ready else nav
	# making for its approach gate first (see _make_gates): that gate's field
	# until it gets there - or can't (stuck, or off that field a while)
	if a.cheese == 0 and a.flank >= 0 and goal == null and a.flank < approach.size():
		var af: NavField = approach[a.flank]
		if af.ready:
			var d := af.at(feet)
			if (d >= 0 and d <= 3) or a.stuck_t > 6.0 or a.flank_off > 4.0:
				a.flank = -1
			else:
				a.flank_off = 0.0 if d >= 0 or not a.on_floor else a.flank_off + dt
				field = af
	# on its route (to the vault, or a carrier's home to a nest): round any
	# spot where machines died in the last half minute
	var detouring := false
	if (a.cheese == 0 and goal == null and field != nest_nav) or (a.cheese > 0 and field == nest_nav):
		_reroute(a, field, feet, dt)
		if a.detour_goal_t > 0.0:
			a.detour_goal_t -= dt
			var dg := a.detour_goal - a.position
			dg.y = 0.0
			if dg.length() < 1.5 or a.stuck_t > 1.5:
				if a.stuck_t > 1.5:
					a.reroute_t = 4.0   # (no way through over there: back on the route for a bit)
				a.detour_goal_t = 0.0
			else:
				detouring = true
	# the field's next step from here, if it has one (if the way on is
	# blocked since it was built: on along it anyway, hopping and chewing)
	var nxt: Variant = null
	if field != null and field.ready:
		# in the air over a cell the field has: steer on from where it jumped
		# (mid-hop onto a step its feet are in a cell off the field, and the
		# field from there points somewhere else - it would fall back and hop
		# again forever)
		if not a.on_floor and field.at(feet) < 0:
			for k in [1, 2]:
				if field.at(feet - Vector3i(0, k, 0)) >= 0:
					feet -= Vector3i(0, k, 0)
					break
		nxt = field.downhill(feet)
		if nxt == null:
			nxt = field.planned_step(feet)
	if a.cheese > 0 and field == nest_nav and field.at(feet) > 1 and nxt != null:
		goal = null   # carrying cheese: follow the nest field all the way home (no shortcuts through walls)
	if detouring:
		goal = a.detour_goal
	var climb := false    # the way on is upward: dig a stair, not a tunnel
	if goal != null and (detouring or (goal as Vector3).distance_to(a.position) < 18.0 or field == nav and a.cheese > 0):
		dir = (goal as Vector3) - a.position
		climb = (goal as Vector3).y > a.position.y + 0.6
		if climb and a.on_floor:
			a.jump_pressed = true
	elif nxt != null:
		dir = Vector3(nxt) + Vector3(0.5, 0, 0.5) - a.position
		climb = (nxt as Vector3i).y > feet.y
		if climb and a.on_floor:
			a.jump_pressed = true
	else:
		# off the field (walled in, in a hole, no field yet): straight for where
		# it was going (a carrier its nest; otherwise the vault), digging
		var aim: Vector3 = goal if goal != null else MapGenerator.base_center(0)
		if goal == null and field != nav and field != nest_nav and a.flank >= 0:
			aim = Vector3(gates[a.flank]) + Vector3(0.5, 0, 0.5)   # (off its gate's field: straight for the gate)
		dir = aim - a.position
		climb = aim.y > a.position.y + 0.6
	# in deep water it sinks unless it swims: up when the way on is up (or
	# it's stuck at a bank), so a route across water doesn't strand it on
	# the bottom at the foot of the far side
	a.jump_held = a.in_water and (climb or a.stuck_t > 0.2)
	dir.y = 0.0
	if dir.length() < 0.05:
		return
	dir = dir.normalized()
	# a rat standing in its way: knocked aside (that's all - it isn't chased)
	if a.stuck_t > 0.4 and a.attack_cd <= 0.0 and a.kind != "clamper":
		for r in m.rats:
			var to := r.position - a.position
			to.y = 0.0
			if _targetable(r) and to.length() < a.body_r + Rat.RADIUS + 0.7 and absf(r.position.y - a.position.y) < 1.2 \
					and to.normalized().dot(dir) > 0.3:
				var side := Vector3(-dir.z, 0, dir.x)
				if side.dot(to) < 0.0:
					side = -side
				a.attack_cd = Config.MM_ATTACK_CD
				a.play_action("attack", 0.3)
				hit_rat(r, a.position, "shove", (side + dir * 0.3).normalized())
				break
	# stuck a long while (something it can't chew, or a corner): try a sidestep
	if a.stuck_t > 3.5 and a.detour_t <= 0.0:
		var side := Vector3(-dir.z, 0, dir.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
		a.detour = (side * 0.85 + dir * 0.15).normalized()
		a.detour_t = 1.4
		a.stuck_t = 1.0
	if a.detour_t > 0.0:
		a.detour_t -= dt
		dir = a.detour
	a.wish = dir
	a.yaw = atan2(-dir.x, -dir.z)
	# climbers walk up walls; everyone else hops, then chews through
	if a.stuck_t > 0.25:
		if bool(a.def.get("climb", false)):
			a.vel.y = 4.0
		elif a.on_floor:
			a.jump_pressed = true
	if a.kind == "staplejaw" and _staple(a, dir, dt):
		a.wish = Vector3.ZERO   # (winding up its jaws: stands still, rattling)
		return
	if bool(a.def.get("builder", false)) and _build_dirt(a, dir, climb, dt):
		a.wish = Vector3.ZERO   # (winding up to build: stands still, rattling)
		return
	var digger := bool(a.def.get("builder", false))   # (the Clockwork Rat digs fastest of all)
	# breachers tear in quickly; everyone else keeps to the routes, and only
	# gnaws soft dirt after a long while stuck
	var chew_after := 0.25 if digger else (0.5 if breacher(a) else 2.5)
	if a.stuck_t > chew_after and a.attack_cd <= 0.0 and a.kind != "staplejaw" and not a.guard:   # (guards leave their cave whole)
		if not _chew(a, dir, climb):
			a.attack_cd = 0.15 if digger else 0.4   # (clawing a sentry has its own, longer wait)


func _staple(a: Automaton, dir: Vector3, dt: float) -> bool:
	## The Staplejaw Tiger up against a wall: it stops and winds its jaws back
	## (MM_BITE_WINDUP s, clicking - a hit in that time stops it), then bites a
	## chunk out. true while winding up.
	if a.bite_t > 0.0:
		a.bite_t -= dt
		a.state = "windup"
		a.state_t = 0.2
		if a.bite_t > 0.0:
			return true
		_bite(a, a.bite_dir)
		a.skill_cd = Config.MM_BITE_CD
		return false
	if a.skill_cd > 0.0 or a.stuck_t < 0.3:
		return false
	# a wall (or a sentry) right in front?
	var wall := false
	for dy in [0.3, 1.2]:
		var c := Vector3i((a.position + dir * (a.body_r + 0.6) + Vector3(0, dy, 0)).floor())
		var id := m.world.get_cell(c)
		if sentries.has(c) or m.world.gate_at(c) >= 0 or Blocks.is_team_block(id) \
				or (Blocks.SOLID[id] == 1 and int(Blocks.HITS[id]) > 0 and id != Blocks.SPAWNER):
			wall = true
	if not wall:
		return false
	a.bite_t = Config.MM_BITE_WINDUP
	a.bite_dir = dir
	a.state = "windup"
	a.state_t = 0.2
	m.fx.emit("mm_windup", a.center(), a.uid)
	return true


func _build_dirt(a: Automaton, dir: Vector3, climb: bool, dt: float) -> bool:
	## The Clockwork Rat builds its way: a dirt step to hop up when the way
	## on is up (a pillar under itself when it is boxed in), and a dirt
	## bridge over a gap in front of it. Never in the colony's base. Each
	## build is telegraphed: it stops and winds itself up for MM_RAT_WINDUP s
	## first (rattling, key spinning), and a hit in that time stops it.
	## Returns true while it is busy winding up (it stands still).
	a.build_cd = maxf(0.0, a.build_cd - dt)
	if not autos.has(a):
		return false
	if a.build_t > 0.0:
		a.build_t -= dt
		a.state = "windup"
		a.state_t = 0.2
		if a.build_t > 0.0:
			return true
		# wound up: build it
		if a.build_kind == "pillar":
			if a.on_floor:
				a.vel.y = 6.5
				a.on_floor = false
				a.pillar = Vector3i(a.position.floor())
		elif _buildable(a.build_cell) and not a.overlaps_cell(a.build_cell):
			_place_dirt(a, a.build_cell)
		a.build_kind = ""
		return false
	if a.pillar.y >= 0 and a.position.y > a.pillar.y + 1.05:
		if _buildable(a.pillar) and not a.overlaps_cell(a.pillar):
			_place_dirt(a, a.pillar)
		a.pillar = Vector3i(-1, -1, -1)
		return false
	if a.build_cd > 0.0:
		return false
	var ahead := Vector3i((a.position + dir * (a.body_r + 0.5)).floor())
	var kind := ""
	var cell := Vector3i(-1, -1, -1)
	if climb and a.stuck_t > 0.3:
		# a step in front, if there's room on top of it; else a pillar under itself
		if _buildable(ahead) and _buildable(ahead + Vector3i.UP) and _buildable(ahead + Vector3i(0, 2, 0)) \
				and Blocks.SOLID[m.world.get_cell(ahead + Vector3i.DOWN)] == 1:
			kind = "step"
			cell = ahead
		elif a.on_floor:
			kind = "pillar"
	elif a.on_floor and not climb and Blocks.SOLID[m.world.get_cell(ahead + Vector3i.DOWN)] != 1 \
			and _buildable(ahead + Vector3i.DOWN) and Blocks.SOLID[m.world.get_cell(ahead + Vector3i(0, -2, 0))] != 1:
		kind = "bridge"      # a gap: bridge it
		cell = ahead + Vector3i.DOWN
	if kind == "":
		return false
	a.build_kind = kind
	a.build_cell = cell
	a.build_t = Config.MM_RAT_WINDUP
	a.build_cd = Config.MM_RAT_BUILD_CD + Config.MM_RAT_WINDUP
	a.state = "windup"
	a.state_t = 0.2
	m.fx.emit("mm_windup", a.center(), a.uid)
	return true


func _place_dirt(a: Automaton, cell: Vector3i) -> void:
	m.world.set_block(cell, Blocks.DIRT)
	a.state = "build"
	a.state_t = 0.3
	m.fx.emit("mm_build", Vector3(cell) + Vector3(0.5, 0.5, 0.5), null)


func breacher(a: Automaton) -> bool:
	return CATEGORY.get(a.kind, "") == "breacher" or a.is_boss()


func _buildable(c: Vector3i) -> bool:
	if c.y < 1 or c.y >= VoxelWorld.SY - 1 or c.x < 0 or c.z < 0 or c.x >= VoxelWorld.SX or c.z >= VoxelWorld.SZ:
		return false
	if m.world.get_cell(c) != Blocks.AIR or MapGenerator.in_any_base(c, 1.0):
		return false
	for r in m.rats:
		if Vector3(c) .distance_to(r.position) < 1.2:
			return false
	return true


func _chew(a: Automaton, dir: Vector3, climb := false) -> bool:
	## Break into whatever is in the way (sentries get clawed instead). When
	## the way on is upward it digs a stair: headroom above itself, then the
	## block above the one in front (so it can hop up), before the wall itself.
	## True when it clawed a sentry.
	var power := 1
	if String(a.def["role"]) == "breaker":
		power = 2
	if bool(a.def.get("builder", false)):
		power = 3
	if a.is_boss():
		power = 5
	var spots: Array[Vector3] = []
	var ahead := dir * (a.body_r + 0.5)
	if climb:
		spots.append(Vector3(0, a.body_h + 0.4, 0))              # headroom over it
		spots.append(ahead + Vector3(0, a.body_h + 0.9, 0))      # headroom over the step
		spots.append(ahead + Vector3(0, 1.3, 0))                 # the space on top of the step
	for dy in [0.3, 0.9, 1.4]:
		if dy <= a.body_h + 0.2:
			spots.append(ahead + Vector3(0, dy, 0))
	for off in spots:
		var c := Vector3i((a.position + off).floor())
		if sentries.has(c):
			var s: Sentry = sentries[c]
			if s.hp > 0.0:
				_hit_sentry(a, s)
				return true
			if m.time - s.wrecked_at < WRECK_STANDS:
				continue   # (just wrecked: time to get there and fix it)
		var id := m.world.get_cell(c)
		if m.world.layered_gate(c) >= 0:   # (a gate with a gadget in it: the gate gives first)
			if breacher(a):
				m.hit_gate(c, power)
				a.state = "dig"
				a.state_t = 0.4
				return false
			continue
		if Blocks.SOLID[id] == 1 and int(Blocks.HITS[id]) <= 0 and not Blocks.is_team_block(id) and not Blocks.is_gate(id):
			continue   # (unbreakable: try the next spot; a long stick sends it on a sidestep)
		if not breacher(a) and (Blocks.SOLID[id] == 1 or Blocks.is_team_block(id) or Blocks.is_gate(id)) and not SOFT.has(id):
			continue   # (stone, scrap, obsidian, ice, team walls: only breachers get through)
		if Blocks.SOLID[id] == 1 or Blocks.is_team_block(id) or Blocks.is_gate(id):
			if Blocks.is_gate(id):
				m.hit_gate(c, power)
			else:
				m.damage_block(null, c, power)
			a.state = "dig"
			a.state_t = 0.4
			return false
	return false


func _abilities(a: Automaton, target: Rat, dt: float) -> void:
	match a.kind:
		"pouncer":
			# leaps over whatever is between it and a rat, and pounces
			if target != null and a.skill_cd <= 0.0 and a.on_floor:
				var d := target.position - a.position
				if d.length() < 7.0 and d.length() > 1.5:
					var flat := Vector3(d.x, 0, d.z).normalized()
					a.vel = flat * 9.0 + Vector3(0, 7.5, 0)
					a.knock = 0.6
					a.on_floor = false
					a.skill_cd = 3.5
					a.state = "leap"
					a.state_t = 0.8
		"rhino":
			# charges in a straight line, smashing weak structures and bowling rats over
			if a.state == "charge":
				for r in m.rats:
					if r.position.distance_to(a.position) < 1.3 and r.stun <= 0.0:
						hit_rat(r, a.position, "rhino")
				var way := a.wish if a.wish.length() > 0.1 else Vector3(-sin(a.yaw), 0, -cos(a.yaw))   # (_think has just cleared the wish)
				for dy in [0.3, 1.1]:
					var ahead := Vector3i((a.position + Vector3(0, dy, 0) + way * (a.body_r + 0.5)).floor())
					var id := m.world.get_cell(ahead)
					if int(Blocks.HITS[id]) in [1, 2] or Blocks.is_team_block(id):
						m.damage_block(null, ahead, 3)
						a.state_t = maxf(a.state_t - 0.15, 0.0)
					if sentries.has(ahead):
						_hit_sentry(a, sentries[ahead], 2.0)
			elif a.skill_cd <= 0.0:
				var aim := target if target != null else _prey(a.position, 12.0)
				if aim != null and aim.position.distance_to(a.position) < 11.0:
					a.state = "charge"
					a.state_t = 1.6
					a.skill_cd = 6.0
		"inkling":
			# squirts ink at a sentry it can see: blinded (jammed) for a while
			if a.skill_cd <= 0.0:
				var best: Sentry = null
				var bd := Config.MM_INK_RANGE
				for st: Sentry in sentries.values():
					var sp := Vector3(st.cell) + Vector3(0.5, 0.7, 0.5)
					var d := sp.distance_to(a.eye())
					if st.hp > 0.0 and st.jammed <= 0.5 and d < bd and m.world.line_of_sight(a.eye(), sp):
						bd = d
						best = st
				if best != null:
					best.jammed = Config.MM_INK_BLIND
					a.skill_cd = Config.MM_INK_CD
					a.state = "ink"
					a.state_t = 0.5
					a.yaw = atan2(-(best.cell.x + 0.5 - a.position.x), -(best.cell.z + 0.5 - a.position.z))
					m.fx.emit("mm_ink", Vector3(best.cell) + Vector3(0.5, 0.7, 0.5), a.eye())
		"shredder":
			_shred(a, dt)
		"iron_tom":
			a.rage = a.hp < a.max_hp * 0.4
			if a.skill_cd <= 0.0 and target != null and target.position.distance_to(a.position) < 5.0:
				_slam(a)
				a.skill_cd = 3.5 if a.rage else 6.0
			# calls up his pack now and then: two Hounds at his side
			if a.state_t <= 0.0 and _rng.randf() < dt / 14.0 and autos.size() < Config.MM_MAX_ALIVE:
				for i in 2:
					var k := spawn("hound", Vector3i(a.position.floor()) + Vector3i(0, -1, 0))
					if k == null:
						break
					k.position = a.position + Vector3(_rng.randf_range(-1, 1), 0.5, _rng.randf_range(-1, 1))
				m.fx.emit("mm_summon", a.position, null)


func _built_near(a: Automaton) -> Variant:
	## Where the colony built something near the Shredder (a sentry, or a
	## block a player placed), looked up every couple of seconds.
	if m.time - a.prey_at < 2.0:
		return a.prey_goal
	a.prey_at = m.time
	a.prey_goal = null
	var bd := Config.MM_SHRED_SEEK
	for st: Sentry in sentries.values():
		var d := Vector3(st.cell).distance_to(a.position)
		if d < bd and st.hp > 0.0 and _in_reach_y(a, st.cell.y):
			bd = d
			a.prey_goal = Vector3(st.cell) + Vector3(0.5, 0, 0.5)
	var n := 0
	for c: Vector3i in m.placed_team:
		n += 1
		if n > 4000:
			break
		var d := Vector3(c).distance_to(a.position)
		if d >= bd or not _in_reach_y(a, c.y):
			continue
		var id := m.world.get_cell(c)
		if int(Blocks.HITS[id]) <= 0 and not Blocks.is_team_block(id) and not Blocks.is_gate(id):
			continue   # (it can't chew that: it would stand there all night)
		if not (sentries.has(c) and (sentries[c] as Sentry).hp <= 0.0):   # (a wrecked sentry stands there until it's fixed)
			bd = d
			a.prey_goal = Vector3(c) + Vector3(0.5, 0, 0.5)
	return a.prey_goal


func _in_reach_y(a: Automaton, y: int) -> bool:
	## Not under the floor it walks on, nor too high to bite.
	return y > a.position.y - 0.9 and y < a.position.y + 3.0


func _shred(a: Automaton, dt: float) -> void:
	## The Shredder: it makes for what the colony built (walls, sentries,
	## traps) and chews everything in front of it to scraps, then spits the
	## debris at rats round it.
	a.rage = a.hp < a.max_hp * 0.4
	a.shred_t -= dt
	if a.shred_t <= 0.0:
		a.shred_t = 0.5 if a.rage else 0.7
		var fwd := Vector3(-sin(a.yaw), 0, -cos(a.yaw))
		var side := Vector3(-fwd.z, 0, fwd.x)
		var chewed := 0
		for w in [-1.0, 0.0, 1.0]:
			for dy in [0.3, 1.2, 2.1]:
				var c := Vector3i((a.position + fwd * (a.body_r + 0.6) + side * w * 0.9 + Vector3(0, dy, 0)).floor())
				if sentries.has(c):
					_hit_sentry(a, sentries[c], 2.0)
					chewed += 1
					continue
				var id := m.world.get_cell(c)
				var built := m.placed_team.has(c)
				if id == Blocks.AIR or id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.SPAWNER:
					continue
				if not built and a.stuck_t < 0.3:
					continue   # (the map's own ground only when it is in the way)
				if m.world.gate_at(c) >= 0:
					m.hit_gate(c, 6)
				elif int(Blocks.HITS[id]) > 0 or Blocks.is_team_block(id):
					m.damage_block(null, c, 6, true)
				else:
					continue
				chewed += 1
		if chewed > 0:
			a.state = "shred"
			a.state_t = 0.5
			m.fx.emit("mm_shred", a.center() + Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * (a.body_r + 0.6), chewed)
	# spits the debris
	if a.skill_cd <= 0.0:
		var hit := 0
		for r in m.rats:
			if hit >= 3:
				break
			if r.position.distance_to(a.position) < Config.MM_DEBRIS_RANGE and m.world.line_of_sight(a.eye(), r.center()):
				if hit_rat(r, a.position, "debris"):
					m.fx.emit("mm_debris", r.center(), a.eye())
					hit += 1
		if hit > 0:
			a.skill_cd = 2.5 if a.rage else 4.0


func _bite(a: Automaton, dir: Vector3) -> void:
	## The Staplejaw Tiger's bite, after its wind-up: it sinks its jaws into
	## the wall in front and tears a chunk out (two wide, two high). Stone,
	## Team Blocks and gates included; never the unbreakable.
	var side := Vector3(-dir.z, 0, dir.x)
	var torn := 0
	var seen := {}
	for w in [-0.5, 0.0, 0.5]:   # (two cells wide wherever it stands; each cell bitten once)
		for dy in [0.3, 1.2]:
			var c := Vector3i((a.position + dir * (a.body_r + 0.6) + side * w + Vector3(0, dy, 0)).floor())
			if seen.has(c):
				continue
			seen[c] = true
			if sentries.has(c):
				_hit_sentry(a, sentries[c])
				torn += 1
				continue
			var id := m.world.get_cell(c)
			if m.world.gate_at(c) >= 0:
				m.hit_gate(c, Config.MM_BITE_POWER)
				torn += 1
			elif id != Blocks.SPAWNER and (Blocks.SOLID[id] == 1 or Blocks.is_team_block(id)) and (int(Blocks.HITS[id]) > 0 or Blocks.is_team_block(id)):
				m.damage_block(null, c, Config.MM_BITE_POWER, true)
				torn += 1
	a.state = "bite"
	a.state_t = 0.4
	a.play_action("attack", 0.3)
	m.fx.emit("mm_bite", a.position + dir * (a.body_r + 0.6) + Vector3(0, 0.8, 0), torn)


func _slam(a: Automaton) -> void:
	## Iron Tom's ground slam: knocks back and hurts everyone close, cracks the ground.
	a.state = "slam"
	a.state_t = 0.7
	m.fx.emit("mm_slam", a.position, 4.0)
	for r in m.rats:
		var d := r.position.distance_to(a.position)
		if d < 4.5:
			hit_rat(r, a.position, "iron_tom")
	var c0 := Vector3i(a.position.floor()) + Vector3i.DOWN
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				m.damage_block(null, c0 + Vector3i(dx, 0, dz), 1, true)


func _attack_rat(a: Automaton, r: Rat) -> void:
	a.attack_cd = maxf(Config.MM_ATTACK_CD, float(a.def["cd"]) * (0.7 if a.rage else 1.0))
	a.play_action("attack", 0.3)
	if a.kind == "clamper":
		# they don't bite: they cling on and weigh you down
		if r.mites < 5:
			r.mites += 1
			m.fx.emit("mm_mite", r.center(), r.id)
			_remove(a, false)
		return
	var dir := Vector3.ZERO
	if a.kind == "pouncer":
		dir = Vector3(-sin(a.yaw), 0, -cos(a.yaw))   # (along its pounce)
	hit_rat(r, a.position, a.kind, dir)


func forget(r: Rat) -> void:
	## This rat has left the match.
	downed.erase(r.id)
	recent_hits.erase(r.id)
	tethers.erase(r.id)


func hit_rat(r: Rat, from: Vector3, kind: String, dir := Vector3.ZERO) -> bool:
	## A machine's attack lands on a rat: rats have no hp in this mode. The
	## hit knocks it away (each machine its own way: ATTACKS), staggers it and
	## knocks one carried cheese loose. MM_HITS_HOME hits inside MM_HIT_WINDOW
	## sends it back to base. Right after a hit it can't be hit again for a
	## moment, and a dash or double jump dodges. Returns true if it landed.
	if downed.has(r.id) or m.over or r.flying or r.mm_grace > 0.0 or r.mm_immune > 0.0 or r.mm_evade > 0.0:
		return false
	var fx: Dictionary = ATTACKS.get(kind, ATTACKS["default"])
	var away := dir
	if away.length() < 0.05:
		away = r.position - from
		away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	var shield := 0.5 if r.shield_t > 0.0 else 1.0
	r.vel = away * float(fx["knock"]) * shield + Vector3(0, float(fx["lift"]) * shield, 0)
	r.knock = 0.3
	r.on_floor = false
	r.net_kick += 1
	r.stun = maxf(r.stun, float(fx["stun"]))
	if fx.has("slow"):
		r.slow = maxf(r.slow, float(fx["slow"]))
	r.mm_immune = Config.MM_HIT_IMMUNE
	if r.shield_t <= 0.0:   # (a raised shield keeps the cheese in its paws)
		m.knock_loose(r)   # (one cheese knocked loose)
	m.fx.emit("hit_from", r.position, [r.id, from])
	var hits: Array = recent_hits.get(r.id, [])
	hits = hits.filter(func(t: float) -> bool: return m.time - t < Config.MM_HIT_WINDOW)
	hits.append(m.time)
	recent_hits[r.id] = hits
	r.mm_hits = hits.size()
	m.fx.emit("mm_hurt", r.center(), r.id)
	if hits.size() >= Config.MM_HITS_HOME:
		_send_home(r, from)
	return true


func _send_home(r: Rat, from: Vector3) -> void:
	## One knock too many: back to base after MM_RESPAWN s, dropping every
	## cheese it still carried; then a moment's protection.
	recent_hits.erase(r.id)
	r.mm_hits = 0
	downed[r.id] = Config.MM_RESPAWN
	m.zip.drop(r)
	m.siege.release(r)
	m.release_grip(r)
	if r.carried > 0:
		m.drop_carried(r, r.carried, 1.0)
	r.stun = Config.MM_RESPAWN + 0.2
	r.mites = 0
	tethers.erase(r.id)
	m.tally(r, "bonked")
	m.fx.emit("mm_down", r.position, r.id)
	m.toast.emit("%s was knocked out by %s!" % [r.display_name, MenagerieNews.a(a_name_near(from))], -1)


func nest_hit(r: Rat, cell: Vector3i) -> void:
	## A rat is hitting a nest: the machines near it come to defend it.
	if not live() or m.replica:
		return
	nest_threat[r.id] = [cell, m.time]
	if on and not night and bool(m.settings.get("mm_guards", true)) and m.time >= float(_call_cd.get(cell, 0.0)):
		# by day it calls for help: another guard climbs out every few seconds
		_call_cd[cell] = m.time + Config.MM_NEST_CALL
		if _guards_of(cell) < Config.MM_NEST_CALL_MAX:
			_post_guard(cell, _uid % 2)


func _targetable(r: Rat) -> bool:
	return not downed.has(r.id) and r.mm_grace <= 0.0 and not r.flying


func _pick_target(a: Automaton) -> Rat:
	## Who a machine goes after, in order: a rat carrying cheese; the rat that
	## just hit it (retaliation); a rat wrecking a nest nearby; and - only for
	## Hounds, Pouncer Cats, Clampers and the bosses - any rat at all. Otherwise rats
	## minding their own business (building, repairing) are left alone - until
	## the vault is empty: then every machine goes for the colony's rats.
	if a.cheese > 0:
		return null
	if vault_empty():
		var anyone := _nearest_rat(a.position, Config.MM_EMPTY_HUNT)
		if anyone != null:
			return anyone
	var best: Rat = null
	var bd := INF
	for r in m.rats:
		if r.carried > 0 and _targetable(r):
			var d := r.position.distance_to(a.position)
			if d < _sight(a, r) and d < bd:
				bd = d
				best = r
	if best != null:
		return best
	if a.provoked_by >= 0 and m.time - a.provoked_t < Config.MM_RETALIATE:
		var foe := m.rat_by_id(a.provoked_by)
		if foe != null and _targetable(foe) and foe.position.distance_to(a.position) < 14.0:
			return foe
	for rid: int in nest_threat.keys():
		var e: Array = nest_threat[rid]
		if m.time - float(e[1]) > Config.MM_NEST_DEFEND:
			nest_threat.erase(rid)
			continue
		var nc := Vector3(e[0] as Vector3i)
		var foe := m.rat_by_id(rid)
		if foe != null and _targetable(foe) and foe.position.distance_to(nc) < 12.0 \
				and foe.position.distance_to(a.position) < _sight(a, foe):
			return foe
	if a.kind == "hound" or a.kind == "pouncer" or a.kind == "clamper" or a.is_boss():
		for r in m.rats:
			var d := r.position.distance_to(a.position)
			if _targetable(r) and d < _sight(a, r) and d < bd:
				bd = d
				best = r
		return best
	return null


func _sight(a: Automaton, r: Rat) -> float:
	## How close a machine notices rat r: MM_SIGHT (Hounds see a little
	## further), or MM_SIGHT_KEEP for the rat it is already after.
	var s := Config.MM_SIGHT * (1.4 if a.kind == "hound" else 1.0)
	return maxf(s, Config.MM_SIGHT_KEEP) if r.id == a.target_rat else s


func a_name_near(p: Vector3) -> String:
	var best := "machine"
	var bd := 3.0
	for a in autos:
		var d := a.position.distance_to(p)
		if d < bd:
			bd = d
			best = String(a.def["name"])
	return best


func _step_rats(dt: float) -> void:
	for r in m.rats:
		if downed.has(r.id):
			downed[r.id] = float(downed[r.id]) - dt
			if float(downed[r.id]) <= 0.0:
				downed.erase(r.id)
				recent_hits.erase(r.id)
				r.mm_hits = 0
				r.mm_grace = Config.MM_GRACE   # (a moment's safety: no hurting, no being hurt)
				m.send_home(r)
			continue
		r.mm_grace = maxf(0.0, r.mm_grace - dt)
		r.mm_immune = maxf(0.0, r.mm_immune - dt)
		r.mm_evade = maxf(0.0, r.mm_evade - dt)
		if r.dash_t > 0.0 or r.double_jumped:
			r.mm_evade = maxf(r.mm_evade, Config.MM_EVADE * 0.5)   # (dashing / double-jumping: untouchable)
		if r.mm_hits > 0 and recent_hits.has(r.id):
			var hs: Array = (recent_hits[r.id] as Array).filter(func(t: float) -> bool: return m.time - t < Config.MM_HIT_WINDOW)
			recent_hits[r.id] = hs
			r.mm_hits = hs.size()
		tool_cd[r.id] = maxf(0.0, float(tool_cd.get(r.id, 0.0)) - dt)
		if r.is_bot and not m.bots_held() and float(tool_cd[r.id]) <= 0.0:
			_bot_fight(r)
		# a dash or a double jump shakes the Clampers off
		if r.mites > 0 and (r.dash_t > 0.0 or r.double_jumped):
			shake_mites(r)
	# Pump Gun nozzles: held while pumping, slowly let go when not
	for rid: int in tethers.keys():
		var a := by_uid(int(tethers[rid]))
		var r := m.rat_by_id(rid)
		if a == null or r == null or r.position.distance_to(a.position) > Config.MM_PUMP_RANGE * 1.4:
			tethers.erase(rid)
	for a in autos:
		if a.deflate_t > 0.0:
			# blown up and survived: shrinking back to its own size
			a.deflate_t -= dt
			a.pumps = a.pumps_needed() * maxf(0.0, a.deflate_t / Config.MM_PUMP_DEFLATE)
			continue
		if a.pumps > 0.0:
			a.pump_idle += dt
			var held := holder(a) >= 0
			if a.pump_idle > Config.MM_PUMP_HOLD or not held:
				a.pumps = maxf(0.0, a.pumps - dt / Config.MM_PUMP_DECAY)
				if a.pumps <= 0.0 and held:
					tethers.erase(holder(a))


func holder(a: Automaton) -> int:
	## The rat whose Pump Gun nozzle is on this machine, or -1. `tethers` is
	## the one record of who is hooked to what (a handful of entries at most),
	## so the two ends of a tether can never disagree.
	for rid: int in tethers:
		if int(tethers[rid]) == a.uid:
			return rid
	return -1


func _bot_fight(r: Rat) -> void:
	## Colony bots defend themselves: a wrench for machines in reach, the Pump
	## Gun for ones a little further off; Clampers get shaken off with a dash.
	if r.mites >= 2 and r.dash_cd <= 0.0:
		r.dash_pressed = true
	var near: Automaton = null
	var bd := 9.0
	for a in autos:
		var d := a.center().distance_to(r.eye())
		if d < bd:
			bd = d
			near = a
	if near == null:
		return
	var look := (near.center() - r.eye()).normalized()
	r.yaw = atan2(-look.x, -look.z)
	if bd < Config.MM_WRENCH_REACH and not (tethers.has(r.id) and by_uid(int(tethers[r.id])) != null):
		use_wrench(r, look)
	elif m.world.line_of_sight(r.eye(), near.center()):
		use_pump(r, look)


func shake_mites(r: Rat) -> void:
	## Shaken off: they tumble away, dazed (and fair game for a wrench).
	var n := r.mites
	r.mites = 0
	if n <= 0:
		return
	m.fx.emit("mm_shake", r.center(), n)
	for i in n:
		var a := spawn("clamper", Vector3i(r.position.floor()) + Vector3i.DOWN)
		if a == null:
			break   # (at the population cap the rest fall to bits: the rat is free all the same)
		a.position = r.position + Vector3(_rng.randf_range(-1.2, 1.2), 0.4, _rng.randf_range(-1.2, 1.2))
		a.unstick()
		a.stun = 1.5
		a.vel = Vector3(_rng.randf_range(-3, 3), 3.0, _rng.randf_range(-3, 3))


func on_motion(r: Rat, kind: String) -> void:
	## A player's game reported a dash or a double jump (the server doesn't move their rat itself).
	if live() and (kind == "dash" or kind == "double_jump"):
		r.mm_evade = Config.MM_EVADE
		if r.mites > 0:
			shake_mites(r)


func _step_autos(dt: float) -> void:
	for a: Automaton in autos.duplicate():
		if a.mites_on >= 0 or a.held_by >= 0:
			continue   # (clipped onto a rat, or in a rat's Grapple Gloves: they move it)
		a.step(dt)
		if a.thrown_by >= 0:
			_step_thrown(a, dt)
			if a.hp <= 0.0:
				continue
		var here := m.world.block_at(a.position + Vector3(0, 0.2, 0))
		if here == Blocks.LAVA:
			damage_auto(a, 45.0 * dt, null)
			if a.hp <= 0.0:
				continue   # (melted: nothing below may touch it again)
		if Blocks.is_trap(here):
			# the colony's mouse traps snap shut on them (the kill is the placer's)
			var tc := Vector3i((a.position + Vector3(0, 0.2, 0)).floor())
			var placer := m.rat_by_id(int(m.trap_placer.get(tc, -1)))
			m.world.set_block(tc, Blocks.AIR)
			a.stun = 2.0
			damage_auto(a, 20.0, placer)
			m.fx.emit("trap", a.position, null)
		elif Blocks.is_squeaker(here):
			m.squeak(a, Vector3i((a.position + Vector3(0, 0.2, 0)).floor()), here)   # (the colony hears it coming)
		if a.position.y < -4.0:
			_remove(a, false)
	# glue pools: the machines are bucketed into GRID-block cells once, and
	# each pool only looks in the cells its circle touches
	if not glue_pools.is_empty():
		var grid := {}
		for a in autos:
			var k := Vector2i(floori(a.position.x / GLUE_GRID), floori(a.position.z / GLUE_GRID))
			if grid.has(k):
				grid[k].append(a)
			else:
				grid[k] = [a]
		for g: Array in glue_pools:
			var c: Vector3 = g[0]
			var r := float(g[1])
			for gx in range(floori((c.x - r) / GLUE_GRID), floori((c.x + r) / GLUE_GRID) + 1):
				for gz in range(floori((c.z - r) / GLUE_GRID), floori((c.z + r) / GLUE_GRID) + 1):
					for a: Automaton in grid.get(Vector2i(gx, gz), []):
						if a.position.distance_to(c) < r:
							a.glued = maxf(a.glued, 0.4)


func _step_thrown(a: Automaton, dt: float) -> void:
	## A machine thrown with the Grapple Gloves lands, hits a wall or flies
	## into another machine: it takes GRAB_MOB_DMG and bowls over every
	## machine round where it hits.
	a.thrown_t += dt
	var flat := Vector2(a.vel.x, a.vel.z).length()
	var struck := false
	for o in autos:
		if o != a and o.hp > 0.0 and o.held_by < 0 and o.center().distance_to(a.center()) < a.body_r + o.body_r + 0.25:
			struck = true   # (thrown straight into another machine)
			break
	if a.thrown_t < 0.1 or not (struck or a.on_floor or flat < 0.5 or a.thrown_t > 3.0):
		return
	var by := m.rat_by_id(a.thrown_by)
	a.thrown_by = -1
	m.fx.emit("mm_sweep", a.center(), Config.GRAB_MOB_RADIUS)
	m.fx.emit("mm_whack", a.center(), a.kind)
	for o in autos.duplicate():
		if o == a or o.hp <= 0.0 or o.held_by >= 0 or o.center().distance_to(a.center()) > Config.GRAB_MOB_RADIUS + o.body_r:
			continue
		var away := Vector3(o.position.x - a.position.x, 0, o.position.z - a.position.z)
		var dir := away.normalized() if away.length() > 0.05 else Vector3(1, 0, 0)
		var heft := 0.2 if o.is_boss() else 1.0
		o.vel = dir * 6.0 * heft + Vector3(0, 3.0 * heft, 0)
		o.knock = 0.3
		o.on_floor = false
		if by != null:
			o.provoked_by = by.id
			o.provoked_t = m.time
		damage_auto(o, Config.GRAB_MOB_SPLASH, by)
	damage_auto(a, Config.GRAB_MOB_DMG, by)


func damage_auto(a: Automaton, dmg: float, by: Rat) -> void:
	if a.hp <= 0.0:
		return
	a.hp -= dmg
	a.last_hit = 0.0
	if by != null:
		a.last_by = by.id
		m.tally(by, "mob_dmg", maxi(1, roundi(dmg)))   # (damage dealt to machines: the Exterminator award)
	if a.bite_t > 0.0:
		# knocked out of its wind-up: no bite this time
		a.bite_t = 0.0
		a.skill_cd = 1.5
	if a.build_t > 0.0:
		# knocked out of its wind-up: no building this time
		a.build_t = 0.0
		a.build_kind = ""
		a.build_cd = 1.5
	if a.hp <= 0.0:
		_kill(a, by, 1.0)


func _kill(a: Automaton, by: Rat, loot_mult: float) -> void:
	killed += 1
	# the kill goes to whoever (or whose sentry, trap, TNT or siege machine)
	# dealt the blow; lava or a fall finishing off a machine a rat hurt in the
	# last 8 s counts for that rat
	if by == null and a.last_by >= 0 and a.last_hit < 8.0:
		by = m.rat_by_id(a.last_by)
	m.tally(by, "machines")
	_add_heat(a.position)
	var loot := roundi((Config.MM_LOOT_BASE + int(a.def["loot"])) * loot_mult)
	if a.kind == "clamper":
		loot = 1 if _rng.randf() < 0.5 else 0
	if loot > 0:
		var p := m.spawn_pickup("scrap", a.center(), Vector3(_rng.randf_range(-2, 2), 4.0, _rng.randf_range(-2, 2)))
		p.mats = {"scrap": loot}
		p.earned = true
	if a.cheese > 0:
		drop_cheese(a)
		m.toast.emit(LOOSE_LINE, -1)
	m.fx.emit("mm_scrapped", a.center(), a.kind)
	if a.is_boss():
		m.toast.emit("%s is scrap!" % String(a.def["name"]).to_upper(), -1)
	_remove(a, true)


func drop_cheese(a: Automaton) -> void:
	## A carrier scrapped (or seized up at sunrise): its cheese falls where it is.
	for i in a.cheese:
		var p := m.spawn_pickup("cheese", a.center() + Vector3(0, 0.2, 0), Vector3(_rng.randf_range(-1.5, 1.5), 3.5, _rng.randf_range(-1.5, 1.5)))
		p.vault = i < a.vault_cheese
	a.cheese = 0
	a.vault_cheese = 0
	a.carrying = false


func vault_cheese_out() -> int:
	## Vault cheese that is out but not yet lost: on a machine, loose on the
	## ground, or in a rat's arms. Only cheese delivered to a nest is gone.
	var n := 0
	for a in autos:
		n += mini(a.vault_cheese, a.cheese)
	for r in m.rats:
		n += mini(r.vault_cheese, r.carried)
	for p in m.pickups:
		if p.kind == "cheese" and p.vault:
			n += 1
	return n


func in_transit() -> int:
	## Cheese the machines are carrying off right now (still winnable back).
	var n := 0
	for a in autos:
		n += a.cheese
	return n


func _home_nest(a: Automaton) -> Variant:
	## Its own nest, or the nearest one left if that was wrecked.
	if nests.has(a.nest):
		return a.nest
	var best: Variant = null
	var bd := 1e9
	for c: Vector3i in nests:
		var d := Vector3(c).distance_to(a.position)
		if d < bd:
			bd = d
			best = c
	return best


func _remove(a: Automaton, _scrapped: bool) -> void:
	if not autos.has(a):
		return
	autos.erase(a)
	tethers.erase(holder(a))
	a.hp = 0.0
	_dead.append(a)


func _bury() -> void:
	for a in _dead:
		a.free()
	_dead.clear()


func teardown() -> void:
	## The match is going away: free every machine body, alive or just
	## removed (they live outside the scene tree, so nothing else would).
	for a in autos:
		if is_instance_valid(a):
			a.free()
	autos.clear()
	tethers.clear()
	_bury()


func jam_splash(pos: Vector3, reach: float) -> void:
	## A Grape Jam Jar bursts on the machines: a breacher there loses its
	## wall-chewing wind-up and has to start it again.
	if not on:
		return
	for a in autos:
		if breacher(a) and a.center().distance_to(pos) <= reach + a.body_r:
			a.stuck_t = 0.0
			a.attack_cd = maxf(a.attack_cd, Config.JAM_BREACH_PAUSE)
			m.fx.emit("mm_whack", a.center(), a.kind)


func on_blast(origin: Vector3, radius: float, power: float, by := -1) -> void:
	## TNT, Mobile TNT, cannonballs: blasts hurt automatons (never rats) and throw them.
	if not live():
		return
	for a: Automaton in autos.duplicate():
		var d := a.center().distance_to(origin)
		if d > radius + 1.0:
			continue
		var k := 1.0 - d / (radius + 1.0)
		var away := (a.center() - origin)
		away = away.normalized() if away.length() > 0.05 else Vector3.UP
		a.vel = away * 9.0 * k + Vector3(0, 6.0 * k, 0)
		a.knock = 0.5
		damage_auto(a, minf(30.0 * power, Config.MM_BLAST_MAX) * k * (Config.MM_BLAST_BOSS if a.is_boss() else 1.0), m.rat_by_id(by))


func on_slam(at: Vector3, by: Rat) -> void:
	## A Ground Slam's splash: machines around the landing take damage (full
	## at the centre, half at the rim) and are shoved away. Bosses barely budge.
	if not live():
		return
	for a: Automaton in autos.duplicate():
		var d := a.center().distance_to(at + Vector3(0, 0.5, 0))
		if d > Config.SLAM_RADIUS:
			continue
		var k := 1.0 - 0.5 * d / Config.SLAM_RADIUS
		var away := Vector3(a.center().x - at.x, 0.0, a.center().z - at.z)
		away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
		var shove := 0.25 if a.is_boss() else 1.0
		a.vel = away * 6.0 * k * shove + Vector3(0, 4.0 * k * shove, 0)
		a.knock = 0.4
		damage_auto(a, Config.SLAM_DAMAGE * k, by)


# ---------------------------------------------------------------- the colony's tools

func use_wrench(rat: Rat, look: Vector3, fix := false) -> String:
	## The Tinker Wrench: a solid whack at an automaton; at a sentry it repairs
	## it (1 scrap a whack), and at a sentry in full repair it upgrades it.
	## fix (right click): only the sentry part - repair / upgrade, never a whack.
	if float(tool_cd.get(rat.id, 0.0)) > 0.0 or rat.stun > 0.0:
		return "wait"
	if rat.mm_grace > 0.0:
		return "Just back at the colony: you can't fight for %.0f s" % ceilf(rat.mm_grace)
	tool_cd[rat.id] = Config.MM_WRENCH_CD
	rat.play_action("attack", 0.3)
	var best: Automaton = null
	var bd := Config.MM_WRENCH_REACH + 0.4
	for a in (autos if not fix else []):
		var to := a.center() - rat.eye()
		var d := to.length() - a.body_r
		if d < bd and to.normalized().dot(look) > 0.45 and m.world.line_of_sight(rat.eye(), a.center()):
			bd = d   # (only what the wrench can actually reach: never through a wall)
			best = a
	if best != null:
		# Wrench Swing upgrades: more damage, a harder throw, and the machines
		# round the one you whack get hit too (MM_UP_WRENCH_*)
		var t := rat.up("wrench_swing")
		var dmg: float = Config.MM_UP_WRENCH_DMG[t]
		var throw: float = Config.MM_UP_WRENCH_PUSH[t]
		var aoe: float = Config.MM_UP_WRENCH_AOE[t]
		var push := Vector3(look.x, 0, look.z).normalized()
		var hit: Array[Automaton] = [best]
		if aoe > 0.0:
			for o in autos:
				if o != best and o.center().distance_to(best.center()) < aoe + o.body_r \
						and m.world.line_of_sight(rat.eye(), o.center()):
					hit.append(o)
		if t > 0:
			m.fx.emit("mm_sweep", best.center(), aoe)
		for o: Automaton in hit:
			var away := Vector3(o.center().x - rat.position.x, 0, o.center().z - rat.position.z)
			var dir := away.normalized() if o != best and away.length() > 0.05 else push
			o.vel = dir * (2.0 + 0.4 * t if o.is_boss() else throw) + Vector3(0, 3.0, 0)
			o.knock = 0.3
			m.fx.emit("mm_whack", o.center(), o.kind)
			o.provoked_by = rat.id
			o.provoked_t = m.time
			damage_auto(o, dmg if o == best else dmg * Config.MM_UP_WRENCH_SPLASH, rat)
		return ""
	var s := _sentry_in_front(rat, look)
	if s == null and fix:
		tool_cd[rat.id] = 0.2
		return "Aim at a sentry to repair or upgrade it"
	if s == null:
		m.fx.emit("mm_swing", rat.eye() + look, null)
		tool_cd[rat.id] = Config.MM_MISS_CD   # a miss: a second to recover
		return ""
	if s.hp < Config.MM_SENTRY_HP:
		if not spend(rat, 1):
			return "Need 1 scrap to repair"
		s.hp = minf(Config.MM_SENTRY_HP, s.hp + Config.MM_REPAIR)
		m.fx.emit("mm_repair", Vector3(s.cell) + Vector3(0.5, 0.8, 0.5), null)
		return ""
	if s.tier >= 3:
		return "This sentry is fully upgraded"
	var cost: int = Config.MM_UPGRADE[s.tier]
	if not spend(rat, cost):
		return "Upgrading costs %d scrap" % cost
	s.tier += 1
	m.fx.emit("mm_upgrade", Vector3(s.cell) + Vector3(0.5, 1.0, 0.5), s.tier)
	return ""


func use_pump(rat: Rat, look: Vector3, toggle := false) -> String:
	## The Pump Gun: the first press fires the tethered nozzle into an
	## automaton and holds it still; every press after inflates it, until it
	## bursts into scrap. Stop pumping and it slowly deflates and breaks free.
	if float(tool_cd.get(rat.id, 0.0)) > 0.0 or rat.stun > 0.0:
		return "wait"
	if rat.mm_grace > 0.0:
		return "Just back at the colony: you can't fight for %.0f s" % ceilf(rat.mm_grace)
	tool_cd[rat.id] = Config.MM_UP_PUMP_CD[rat.up("pump_speed")]   # (Pump Speed upgrades: faster)
	var a := by_uid(int(tethers.get(rat.id, -1)))
	if toggle and a != null:
		# right click with the nozzle on: let go
		tethers.erase(rat.id)
		m.fx.emit("mm_tether", a.center(), -1)
		return ""
	if a == null:
		a = _aimed_auto(rat, look)
		if a == null:
			m.fx.emit("mm_pump_miss", rat.eye() + look * 4.0, null)
			tool_cd[rat.id] = Config.MM_MISS_CD   # a miss: a second to recover
			return "No machine in range"
		tethers.erase(holder(a))   # (someone else's nozzle on this one comes off; ours moves over)
		tethers[rat.id] = a.uid
		m.fx.emit("mm_tether", a.center(), rat.id)
		if toggle:
			return ""   # (right click: hooked on, no pump yet)
	rat.play_action("use", 0.2)
	a.pump_idle = 0.0
	a.provoked_by = rat.id
	a.provoked_t = m.time
	if a.deflate_t > 0.0:
		return ""   # (Iron Tom shrinking back: the nozzle can't get a grip yet)
	a.pumps += Config.MM_UP_PUMP_GAIN[rat.up("pump_speed")]   # (Pump Speed upgrades: each pump swells it more)
	m.fx.emit("mm_pump", a.center(), minf(1.0, a.pumps / a.pumps_needed()))
	if a.pumps < a.pumps_needed():
		return ""
	tethers.erase(rat.id)
	if a.is_boss():
		# Iron Tom blown up full: a big chunk of his hp, then he shrinks back
		a.pumps = a.pumps_needed()
		a.deflate_t = Config.MM_PUMP_DEFLATE
		m.fx.emit("mm_pop", a.center(), a.kind)
		damage_auto(a, a.max_hp * Config.MM_PUMP_BOSS * Config.MM_UP_PUMP_BOSS[rat.up("pump_speed")], rat)
	else:
		burst(a, rat)
	return ""


func burst(a: Automaton, by: Rat) -> void:
	## Pumped till it bursts, whatever its hp: it pops for 1.5x scrap and the
	## blast hits the machines packed round it (so pump the one in the crowd).
	m.fx.emit("mm_pop", a.center(), a.kind)
	var at := a.center()
	# Burst Blast upgrades: a wider, harder blast (MM_UP_BLAST_*)
	var t := by.up("pump_blast") if by != null else 0
	var radius: float = Config.MM_UP_BLAST_RADIUS[t]
	var blast: float = Config.MM_UP_BLAST_DMG[t]
	if t > 0:
		m.fx.emit("mm_blast", at, radius)
	a.hp = 0.0
	_kill(a, by, 1.5)
	for o: Automaton in autos.duplicate():
		if o == a or not autos.has(o):
			continue
		var d := o.center().distance_to(at)
		if d < radius:
			var push := (o.center() - at)
			push.y = 0.0
			o.vel = push.normalized() * (1.5 if o.is_boss() else 6.0) + Vector3(0, 3.5, 0)
			o.knock = 0.3
			damage_auto(o, blast * (1.0 - 0.5 * d / radius), by)


func _aimed_auto(rat: Rat, look: Vector3) -> Automaton:
	var best: Automaton = null
	var score := -1.0
	for a in autos:
		var to := a.center() - rat.eye()
		var d := to.length()
		if d > Config.MM_PUMP_RANGE:
			continue
		var c := to.normalized().dot(look)
		if c < 0.94 - 0.2 / maxf(d, 1.0):
			continue
		if not m.world.line_of_sight(rat.eye(), a.center()):
			continue
		if c - d * 0.01 > score:
			score = c - d * 0.01
			best = a
	return best


func _sentry_in_front(rat: Rat, look: Vector3) -> Sentry:
	var best: Sentry = null
	var bd := 3.2
	for s: Sentry in sentries.values():
		var to := Vector3(s.cell) + Vector3(0.5, 0.5, 0.5) - rat.eye()
		if to.length() < bd and to.normalized().dot(look) > 0.5 and m.world.line_of_sight(rat.eye(), Vector3(s.cell) + Vector3(0.5, 0.5, 0.5)):
			bd = to.length()
			best = s
	return best


func spend(rat: Rat, cost: int) -> bool:
	## The colony shares its scrap: what you carry first, then the colony pool.
	if m.unlimited():
		return true
	var bank := int(m.team_bank[0].get("scrap", 0))
	if rat.scrap + bank < cost:
		return false
	var mine := mini(rat.scrap, cost)
	rat.scrap -= mine
	m.team_bank[0]["scrap"] = bank - (cost - mine)
	return true


func available(rat: Rat) -> int:
	return rat.scrap + (int(m.team_bank[0].get("scrap", 0)) if on else 0)


# ---------------------------------------------------------------- sentries

static func sentry_kind(id: int) -> String:
	match id:
		Blocks.SENTRY_SCRAP: return "scrap"
		Blocks.SENTRY_GLUE: return "glue"
		Blocks.SENTRY_STAPLER: return "stapler"
	return ""


static func sentry_tiers(kind: String) -> Array:
	match kind:
		"glue": return GLUE_TIERS
		"stapler": return STAPLE_TIERS
	return SCRAP_TIERS


const SENTRY_IDLE_RETRY := 0.1   # an idle sentry looks for a target this often (seconds), not every tick


func _step_sentries(dt: float) -> void:
	for s: Sentry in sentries.values():
		s.jammed = maxf(0.0, s.jammed - dt)
		s.fired += dt
		if s.hp <= 0.0 or s.jammed > 0.0:
			continue
		s.cd -= dt * (1.0 - 0.18 * s.mites)
		if s.cd > 0.0:
			continue
		var st: Dictionary = sentry_tiers(s.kind)[s.tier - 1]
		var muzzle := Vector3(s.cell) + Vector3(0.5, 0.85, 0.5)
		if s.kind == "stapler":
			_fire_staples(s, st, muzzle)
			continue
		var target: Automaton = null
		var bd := float(st["range"])
		for a in autos:
			if s.kind == "glue" and a.glued > 1.0:
				continue
			var d := a.center().distance_to(muzzle)
			if d < bd and m.world.line_of_sight(muzzle, a.center()):
				bd = d
				target = a
		if target == null:
			s.cd = SENTRY_IDLE_RETRY   # (nothing in sight: look again shortly, not every tick)
			continue
		s.cd = 1.0 / float(st["rate"])
		s.fired = 0.0
		var to := target.center() - muzzle
		s.yaw = atan2(-to.x, -to.z)
		if s.kind == "scrap":
			m.fx.emit("mm_shot", muzzle, [target.center(), s.tier])
			damage_auto(target, float(st["dmg"]) * float(st["barrels"] if s.tier == 2 else 1), m.rat_by_id(s.owner))
		else:
			m.fx.emit("mm_glue", muzzle, [target.center(), s.tier])
			var spray := float(st["spray"])
			for a in autos:
				if a == target or (spray > 0.0 and a.center().distance_to(target.center()) < spray):
					a.glued = maxf(a.glued, float(st["glue"]))
			if float(st["pool"]) > 0.0:
				glue_pools.append([target.position, 2.4, float(st["pool"])])


func _fire_staples(s: Sentry, st: Dictionary, muzzle: Vector3) -> void:
	## The Stapler Sentry: up to `targets` machines in range and sight, the
	## lightweights it hasn't pinned yet first, then the rest by distance.
	var cands: Array[Automaton] = []
	var dist := {}
	for a in autos:
		var d := a.center().distance_to(muzzle)
		if d < float(st["range"]) and m.world.line_of_sight(muzzle, a.center()):
			cands.append(a)
			dist[a] = d
	if cands.is_empty():
		s.cd = SENTRY_IDLE_RETRY
		return
	cands.sort_custom(func(x: Automaton, y: Automaton) -> bool:
		var xl := x.is_light() and x.pinned <= 0.0
		var yl := y.is_light() and y.pinned <= 0.0
		if xl != yl:
			return xl
		return float(dist[x]) < float(dist[y]))
	s.cd = 1.0 / float(st["rate"])
	s.fired = 0.0
	var first := cands[0].center() - muzzle
	s.yaw = atan2(-first.x, -first.z)
	var owner := m.rat_by_id(s.owner)
	for i in mini(int(st["targets"]), cands.size()):
		var a := cands[i]
		m.fx.emit("mm_staple", muzzle, [a.center(), s.tier])
		if a.is_light():
			a.pinned = maxf(a.pinned, float(st["pin"]))
			a.stun = maxf(a.stun, float(st["pin"]))
			a.vel = Vector3(0, minf(a.vel.y, 0.0), 0)
		damage_auto(a, float(st["dmg"]), owner)


func _hit_sentry(a: Automaton, s: Sentry, mult := 1.0) -> void:
	if a.attack_cd > 0.0 or s.hp <= 0.0:
		return
	a.attack_cd = maxf(Config.MM_ATTACK_CD, float(a.def["cd"]))
	var dmg := float(a.def["dmg"]) * mult * (2.5 if a.kind == "staplejaw" else 1.0)
	s.hp = maxf(0.0, s.hp - dmg)
	m.fx.emit("mm_claw", Vector3(s.cell) + Vector3(0.5, 0.6, 0.5), s.hp)
	if s.hp <= 0.0:
		s.wrecked_at = m.time
		news.sentry_down(s)


func _step_pools(dt: float) -> void:
	for i in range(glue_pools.size() - 1, -1, -1):
		glue_pools[i][2] = float(glue_pools[i][2]) - dt
		if float(glue_pools[i][2]) <= 0.0:
			glue_pools.remove_at(i)


# ---------------------------------------------------------------- lookups

func _nearest_rat(p: Vector3, radius: float) -> Rat:
	var best: Rat = null
	var bd := radius
	for r in m.rats:
		if downed.has(r.id) or r.mm_grace > 0.0 or r.flying:
			continue
		var d := r.position.distance_to(p)
		if d < bd:
			bd = d
			best = r
	return best


func _prey(p: Vector3, radius: float) -> Rat:
	## The nearest rat carrying cheese within radius (the threat rules: cheese makes you a target).
	var best: Rat = null
	var bd := radius
	for r in m.rats:
		if downed.has(r.id) or r.mm_grace > 0.0 or r.flying or r.carried <= 0:
			continue
		var d := r.position.distance_to(p)
		if d < bd:
			bd = d
			best = r
	return best


func _nearest_sentry(p: Vector3, radius: float) -> Sentry:
	var best: Sentry = null
	var bd := radius
	for s: Sentry in sentries.values():
		if s.hp <= 0.0:
			continue
		var d := Vector3(s.cell).distance_to(p)
		if d < bd:
			bd = d
			best = s
	return best


# ---------------------------------------------------------------- online

func snapshot() -> Dictionary:
	var al: Array = []
	for a in autos:
		al.append([a.uid, a.kind, a.position, a.yaw, a.hp / a.max_hp, a.state, a.pumps / a.pumps_needed(), a.vel, a.cheese, snappedf(maxf(a.stun, 0.0), 0.05),
			snappedf(a.pinned, 0.05)])
	var sl: Array = []
	for s: Sentry in sentries.values():
		sl.append([s.cell, s.kind, s.tier, s.hp, s.jammed, s.yaw, s.mites, s.fired])
	var te: Array = []
	for rid: int in tethers:
		te.append([rid, int(tethers[rid])])
	var rm := {}
	for r in m.rats:
		if r.mites > 0 or downed.has(r.id):
			rm[r.id] = [r.mites, float(downed.get(r.id, 0.0))]   # (seconds left knocked out, so a joining player's countdown is right)
	return {"d": day, "n": night, "t": phase_t, "g": days_goal, "nd": nights_done, "k": killed, "rv": ready_votes.keys(), "rp": raid_phase, "th": theme, "a": al, "s": sl, "te": te, "gp": glue_pools, "rm": rm}


func apply(raw: Variant) -> void:
	if not (raw is Dictionary):
		return
	var s: Dictionary = raw
	day = int(s.get("d", day))
	night = bool(s.get("n", night))
	phase_t = float(s.get("t", phase_t))
	days_goal = int(s.get("g", days_goal))
	nights_done = int(s.get("nd", nights_done))
	if joined_at < 0:
		joined_at = nights_done
	killed = int(s.get("k", killed))
	ready_votes.clear()
	for id: Variant in s.get("rv", []):
		ready_votes[int(id)] = true
	raid_phase = String(s.get("rp", raid_phase))
	theme = String(s.get("th", theme))
	var by := {}
	for a in autos:
		by[a.uid] = a
	var keep: Array[Automaton] = []
	for e: Variant in s.get("a", []):
		if not (e is Array) or (e as Array).size() < 9:
			continue
		var a: Automaton = by.get(int(e[0]))
		if a == null:
			a = Automaton.new()
			a.setup_auto(m.world, int(e[0]), String(e[1]))
		by.erase(int(e[0]))
		a.position = e[2]
		a.yaw = float(e[3])
		a.hp = float(e[4]) * a.max_hp
		a.state = String(e[5])
		a.pumps = float(e[6]) * a.pumps_needed()
		a.vel = e[7]
		a.cheese = int(e[8])
		a.carrying = a.cheese > 0
		a.stun = float(e[9]) if (e as Array).size() > 9 else 0.0
		a.pinned = float(e[10]) if (e as Array).size() > 10 else 0.0
		keep.append(a)
	for a: Automaton in by.values():
		a.free()
	autos = keep
	sentries.clear()
	for e: Variant in s.get("s", []):
		var st := Sentry.new()
		st.cell = e[0]
		st.kind = String(e[1])
		st.tier = int(e[2])
		st.hp = float(e[3])
		st.jammed = float(e[4])
		st.yaw = float(e[5])
		st.mites = int(e[6])
		st.fired = float(e[7])
		sentries[st.cell] = st
	tethers.clear()
	for e: Variant in s.get("te", []):
		tethers[int(e[0])] = int(e[1])
	glue_pools = s.get("gp", [])
	var rm: Dictionary = s.get("rm", {})
	downed.clear()
	for r in m.rats:
		var v: Array = rm.get(r.id, [0, 0])
		r.mites = int(v[0])
		if float(v[1]) > 0.0:
			downed[r.id] = float(v[1])


func glide(dt: float) -> void:
	## Between snapshots, players' games slide the automatons along.
	if not live():
		return
	if not m.setup_phase.active:
		phase_t = maxf(0.0, phase_t - dt)
	for a in autos:
		a.pinned = maxf(0.0, a.pinned - dt)
		a.position += Vector3(a.vel.x, 0, a.vel.z) * dt
