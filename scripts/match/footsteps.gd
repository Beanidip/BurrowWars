class_name Footsteps
extends RefCounted
## Paw pats: rats walking and running make tiny footsteps, each kind of floor
## its own pitter-patter: dirt, grass, stone, wood, metal, crystal, card and
## squish (docs/SOUND_LIST.md: step_<surface>_1..3, made by tools/make_sfx.py). Looks and sounds only, each player's own speakers:
## it reads rats (position, on_floor) and never writes them.
##
## One step per STRIDE blocks walked on the floor, judged from how far each
## rat moved since the last frame (so it works the same for remote rats on a
## client). Only your own rat and the OTHERS nearest others within REACH
## step, so a crowd never floods the sound pool.

const STRIDE := 0.9          # blocks between steps
const MIN_SPEED := 0.8       # blocks a second: slower than this is shuffling, not stepping
const JUMP_CUT := 2.0        # moved further than this in one frame: a teleport or respawn, no step
const REACH := 12.0          # others farther than this from you make no steps
const OTHERS := 2            # at most this many other rats step at once
const VARIANTS := 3
const OWN_GAIN := -16.0      # dB: your own paws, quiet
const OTHER_GAIN := -13.0    # dB: someone else's (then fading with distance)

const SURFACES := ["dirt", "grass", "stone", "wood", "metal", "crystal", "card", "squish"]
## dB per surface, so a bright tink or a wet squelch sits as loud as a pat.
const SURFACE_GAIN := {"dirt": 0.0, "grass": -1.0, "stone": 1.0, "wood": 0.0, "metal": -1.0,
	"crystal": -3.0, "card": 0.0, "squish": -2.0}

var _last: Dictionary = {}     # rat instance id -> position last frame
var _walked: Dictionary = {}   # rat instance id -> blocks walked since its last step


static func surface(id: int) -> String:
	## Which of the SURFACES a paw makes on block `id`. Natural ground by what it
	## is; colour blocks, team blocks and paper gizmos are card; anything made
	## of metal clinks. Unknown or new blocks fall back to card (the office floor).
	if Blocks.is_paint(id):
		return "crystal" if Blocks.is_glass(id) else "card"
	if Blocks.is_crystal(id):
		return "crystal"
	match id:
		Blocks.DIRT, Blocks.AIR: return "dirt"
		Blocks.GRASS, Blocks.LEAVES, Blocks.PAPER_SNOW: return "grass"
		Blocks.STONE, Blocks.BRICK, Blocks.OBSIDIAN, Blocks.BEDROCK, Blocks.SETUP_WALL: return "stone"
		Blocks.WOOD, Blocks.LADDER, Blocks.HIGHWAY, Blocks.SHROOM_STEM, Blocks.TRAP_BLUE, Blocks.TRAP_RED: return "wood"
		Blocks.ICE: return "crystal"
		Blocks.CHEESE, Blocks.SHROOM_CAP, Blocks.STICKY_BLUE, Blocks.STICKY_RED, Blocks.BUBBLE: return "squish"
		Blocks.SCRAP, Blocks.SPRING, Blocks.WALL_SPRING, Blocks.CANNON, Blocks.CRANE, Blocks.DOZER, \
				Blocks.CONV_XP, Blocks.CONV_XN, Blocks.CONV_ZP, Blocks.CONV_ZN, \
				Blocks.ASPRING_XP, Blocks.ASPRING_XN, Blocks.ASPRING_ZP, Blocks.ASPRING_ZN, \
				Blocks.CLIP_XP, Blocks.CLIP_XN, Blocks.CLIP_ZP, Blocks.CLIP_ZN, \
				Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER, Blocks.SPAWNER, \
				Blocks.TELE_IN_BLUE, Blocks.TELE_IN_RED, Blocks.TELE_OUT_BLUE, Blocks.TELE_OUT_RED, \
				Blocks.PAPERWEIGHT_BLUE, Blocks.PAPERWEIGHT_RED, Blocks.ZIP_ANCHOR: return "metal"
	return "card"


func step(rats: Array, me: Node3D, delta: float, cell_under: Callable, ear := Vector3.INF) -> Array:
	## The steps to play this frame: [[sound, position, gain_db], ...].
	## `cell_under.call(pos)` gives the block id under a rat's feet; `ear` is
	## where they are heard from (your own rat when left out).
	var out: Array = []
	var from := ear if ear.is_finite() or me == null else me.position
	if delta <= 0.0:
		return out
	var who: Array = []
	var others: Array = []
	for r: Variant in rats:
		if r == null or not is_instance_valid(r) or not (r is Node3D) or not (r as Node3D).visible:
			continue
		if r == me:
			who.append(r)
		elif me != null and (r as Node3D).position.distance_to(from) <= REACH:
			others.append([(r as Node3D).position.distance_squared_to(from), r])
	others.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(OTHERS, others.size()):
		who.append(others[i][1])
	var seen := {}
	for r: Node3D in who:
		var id := r.get_instance_id()
		seen[id] = true
		var pos := r.position
		var was: Vector3 = _last.get(id, pos)
		_last[id] = pos
		var moved := Vector2(pos.x - was.x, pos.z - was.z).length()
		var grounded: bool = r.get("on_floor") == true
		if moved > JUMP_CUT or not grounded or moved / delta < MIN_SPEED:
			if moved > JUMP_CUT or not grounded:
				_walked[id] = STRIDE * 0.5   # (the first step after landing or a jump comes a little early)
			continue
		var w := float(_walked.get(id, 0.0)) + moved
		if w >= STRIDE:
			w -= STRIDE
			var kind := surface(int(cell_under.call(pos)))
			var n := randi_range(1, VARIANTS)
			out.append(["step_%s_%d" % [kind, n], pos, (OWN_GAIN if r == me else OTHER_GAIN) + float(SURFACE_GAIN[kind])])
		_walked[id] = w
	for id: int in _last.keys():   # (forget rats that left the set: no stale positions)
		if not seen.has(id):
			_last.erase(id)
			_walked.erase(id)
	return out
