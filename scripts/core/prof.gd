class_name Prof
## Dev-only section timer for hunting stutter (tests/dev/stutter_hunt.tscn).
## Off by default: each call is one bool check. Usage:
##   var t := Prof.t()
##   ... work ...
##   t = Prof.lap("bots", t)       # adds the time since t to "bots" this frame
## `frame` holds this frame's microseconds per section; the hunt reads and
## clears it every frame.

static var on := false
static var frame: Dictionary = {}


static func t() -> int:
	return Time.get_ticks_usec() if on else 0


static func lap(section: String, since: int) -> int:
	if not on:
		return 0
	var now := Time.get_ticks_usec()
	frame[section] = int(frame.get(section, 0)) + now - since
	return now


static func peak(section: String, usec: int) -> void:
	## Keep the largest single value this frame (e.g. the slowest bot).
	if on and usec > int(frame.get(section, 0)):
		frame[section] = usec
