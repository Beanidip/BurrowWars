class_name Juice
## Small shared pieces of game feel. Looks only: nothing here touches a rat,
## the match or the network, and every screen has its own.
##
## - `spring`: one step of a damped spring (a squash that overshoots once and
##   settles, instead of easing flat).
## - `hitstop` / `frozen`: the beat of freeze on a heavy hit. PlayerController
##   holds the camera; rat cards (RatSprite) hold their pose and place for the
##   same beat. The rats themselves, and every tick, carry on underneath.

static var _hold_until_ms := 0


static func spring(x: float, v: float, target: float, hz: float, damping: float, dt: float) -> Vector2:
	## One step of a damped spring pulling `x` (moving at `v`) to `target`:
	## `hz` swings a second, `damping` 1 = no overshoot, under 1 = bouncy.
	## Returns (x, v). Long frames are cut into steps of 1/60 s so a slow
	## frame can never blow it up.
	var w := TAU * hz
	var left := clampf(dt, 0.0, 0.25)
	while left > 0.0:
		var h := minf(left, 1.0 / 60.0)
		v += (-w * w * (x - target) - 2.0 * damping * w * v) * h
		x += v * h
		left -= h
	return Vector2(x, v)


static func hitstop_for(kind: String) -> float:
	## How long the beat is for this effect (Config.HITSTOP), never more than
	## Config.HITSTOP_MAX.
	return minf(float(Config.HITSTOP.get(kind, Config.HIT_HITSTOP)), Config.HITSTOP_MAX)


static func hitstop(seconds: float, now_ms := -1) -> void:
	## Hold the picture this long from now (a longer hold already running wins).
	var now := Time.get_ticks_msec() if now_ms < 0 else now_ms
	_hold_until_ms = maxi(_hold_until_ms, now + roundi(minf(seconds, Config.HITSTOP_MAX) * 1000.0))


static func frozen(now_ms := -1) -> bool:
	return (Time.get_ticks_msec() if now_ms < 0 else now_ms) < _hold_until_ms


static func clear() -> void:
	_hold_until_ms = 0
