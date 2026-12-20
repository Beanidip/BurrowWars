class_name Footsteps
extends RefCounted
## Paw pats: rats walking and running make tiny footsteps, soft on grass,
## felt and dirt, a dry tap on card, stone, wood and the bases
## (docs/SOUND_LIST.md: step_soft_1..3, step_hard_1..3, made by
## tools/make_sfx.py). Looks and sounds only, each player's own speakers:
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

const HARD := [Blocks.STONE, Blocks.BRICK, Blocks.ICE, Blocks.GLOW, Blocks.OBSIDIAN, Blocks.BEDROCK,
	Blocks.BASE_BLUE, Blocks.BASE_RED, Blocks.GATE_BLUE, Blocks.GATE_RED, Blocks.WOOD, Blocks.LADDER,
	Blocks.HIGHWAY, Blocks.SCRAP]

var _last: Dictionary = {}     # rat instance id -> position last frame
var _walked: Dictionary = {}   # rat instance id -> blocks walked since its last step


static func surface(id: int) -> String:
	## "hard" for card-hard blocks (stone, wood, the bases...), else "soft".
	return "hard" if HARD.has(id) else "soft"


func step(rats: Array, me: Node3D, delta: float, cell_under: Callable) -> Array:
	## The steps to play this frame: [[sound, position, gain_db], ...].
	## `cell_under.call(pos)` gives the block id under a rat's feet.
	var out: Array = []
	if delta <= 0.0:
		return out
	var who: Array = []
	var others: Array = []
	for r: Variant in rats:
		if r == null or not is_instance_valid(r) or not (r is Node3D) or not (r as Node3D).visible:
			continue
		if r == me:
			who.append(r)
		elif me != null and (r as Node3D).position.distance_to(me.position) <= REACH:
			others.append([(r as Node3D).position.distance_squared_to(me.position), r])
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
			out.append(["step_%s_%d" % [kind, n], pos, OWN_GAIN if r == me else OTHER_GAIN])
		_walked[id] = w
	for id: int in _last.keys():   # (forget rats that left the set: no stale positions)
		if not seen.has(id):
			_last.erase(id)
			_walked.erase(id)
	return out
