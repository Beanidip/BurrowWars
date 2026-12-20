class_name CheeseLanding
extends RefCounted
## Loose cheese that falls and lands (knocked out of someone's paws, thrown,
## dropped) lands with a soft PLOP and a squash that wobbles back, instead of
## just stopping. Looks and sound only: it reads pickups, never writes them.
##
## A landing is a pickup that has fallen at least MIN_FALL blocks since it
## last rested or rose, and now has solid ground right under it. Judged from
## positions alone, so it works the same on a client (whose pickups jump from
## snapshot to snapshot and carry no velocity).

const MIN_FALL := 0.4        # blocks: smaller drops (a hop on a belt) don't plop
const SQUASH := 0.3          # the landing squash (a share of its height)...
const SQUASH_TIME := 0.32    # ...wobbling back to round over this long
const GROUND_PROBE := 0.15   # how far under the pickup to look for ground

var _y: Dictionary = {}      # uid -> y last frame
var _fell: Dictionary = {}   # uid -> blocks fallen since it last rested or rose
var _since: Dictionary = {}  # uid -> seconds since it landed (only while squashing)


func note(uid: int, pos: Vector3, grounded: bool) -> bool:
	## One pickup this frame; `grounded`: solid ground just under it.
	## True on the frame it lands.
	var was: float = _y.get(uid, pos.y)
	_y[uid] = pos.y
	var fell: float = _fell.get(uid, 0.0)
	if pos.y < was - 0.001:
		fell += was - pos.y
	elif pos.y > was + 0.001:
		fell = 0.0
	if grounded and fell >= MIN_FALL:
		_fell[uid] = 0.0
		_since[uid] = 0.0
		return true
	_fell[uid] = 0.0 if grounded else fell
	return false


func squash(uid: int, dt: float) -> Vector3:
	## The pickup's scale now (ONE when it isn't squashing): squashed flat
	## and wide on landing, one bounce a little tall, then round.
	if not _since.has(uid):
		return Vector3.ONE
	var t: float = float(_since[uid]) + dt
	if t >= SQUASH_TIME or bool(Config.get_value("reduced_motion")):
		_since.erase(uid)
		return Vector3.ONE
	_since[uid] = t
	var a := SQUASH * exp(-t / 0.08) * cos(t * TAU / 0.22)
	return Vector3(1.0 + a * 0.8, 1.0 - a, 1.0 + a * 0.8)


func forget(uid: int) -> void:
	_y.erase(uid)
	_fell.erase(uid)
	_since.erase(uid)
