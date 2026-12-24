class_name AntiCheat
extends RefCounted
## Server-side checks on what a player's game reports, for public servers.
##
## A player's own rat moves on their machine (so it feels instant) and the
## server is told where it went. These checks make sure those moves could have
## happened under the game's own physics:
##  - no standing inside solid ground, and no passing through it between two
##    reports (noclip);
##  - no rising higher than jumps, double jumps, springs, a jetpack or a blast
##    could carry you, and no hanging in the air longer than a fall allows
##    (fly and hover hacks);
##  - stamina only refills as fast as it really does;
##  - requests and movement reports are rate limited (token buckets), so a
##    flood is dropped instead of slowing the server.
## Blocks built in the last FRESH seconds don't count against anyone: a
## player's game may not know about them yet, walk into one, and then lift
## itself out of it (that happens to honest players building as they go).
## A failed check puts the rat back where the server last saw it legally and
## costs a strike. Strikes fade (one every STRIKE_FADE seconds); a player who
## piles up STRIKE_LIMIT is removed, if `kick_out` is on (dedicated servers).
## The thresholds are generous on purpose: lag and edge cases must never cost
## an honest player more than a rare correction.

const STRIKE_LIMIT := 8.0
const STRIKE_FADE := 30.0          # seconds per strike forgiven
const INSIDE_GRACE := 0.5          # seconds a rat may report itself inside a block (a lagging game; leaving it is still checked)
const TUNNEL_RUN := 0.45           # blocks of solid ground a move may cut through before it's noclip
const LAG_GRACE := 0.75            # seconds of extra air time, for reports that arrive in a bunch
const RISE_SLACK := 0.8            # blocks
const JUMP_RISE := 3.4             # jump + double jump + a ledge step
const SPRING_RISE := 6.8           # a plain spring, then a double jump (see spring_rise())
const DASH_FLOAT := 0.4            # an air dash holds you up this long, in seconds
const JET_RISE := 11.8             # a jetpack's thrust and what it carries you after
const SUPPORT_PROBE := 0.15
# token buckets: [per second, burst]
const RATES := {"act": [30.0, 60.0], "input": [45.0, 90.0], "aim": [45.0, 90.0]}
const FLOOD_STRIKE := 60           # dropped messages per strike
const FRESH := 2.0                 # seconds a newly solid block is forgiven (it may not have reached a laggy player yet)
# sideways speed (speed hacks): a budget of blocks that refills at the fastest
# a rat can run right now and is spent by every reported move across
const RUN_SLACK := 1.25            # x the rat's fastest sprint, for lag and rounding
const RUN_BURST := 16.0            # blocks banked: dashes, step-ups, reports arriving in a bunch
const STALL_FROM := 250            # ms without a report that count as a hang...
const STALL_MOST := 2000           # ...forgiven up to this many ms from each take-off
const LAUNCH_GRACE := 4.0          # seconds after a spring, belt, ice, fan or a server push when sideways speed isn't checked

var kick_out := false              # remove players who reach STRIKE_LIMIT (dedicated servers)
var log_violations := true
var _peers: Dictionary = {}        # peer id -> state Dictionary
var _fresh: Dictionary = {}        # Vector3i -> msec it became solid
var _swept := 0
var _changed: Dictionary = {}      # Vector3i -> msec of its last change of any kind (for the log)


func _state(id: int, rat: Rat, now: int) -> Dictionary:
	if not _peers.has(id):
		_peers[id] = {"good": rat.position, "inside": 0.0, "last": now, "strikes": 0.0, "struck": now,
			"base_y": rat.position.y, "base_t": now, "allow": JUMP_RISE, "jet": 0.0, "dropped": 0,
			"buckets": {}, "log": [], "run": RUN_BURST, "launch": now}
	return _peers[id]


func note_block(cell: Vector3i, new_id: int, now: int = -1) -> void:
	## The world changed (NetServer forwards every block change).
	if now < 0:
		now = Time.get_ticks_msec()
	_changed[cell] = now
	if _changed.size() > 20000:
		_changed.clear()
	if new_id != Blocks.AIR and new_id != Blocks.WATER and new_id != Blocks.LAVA:
		_fresh[cell] = now
	if _fresh.size() > 4096 and now - _swept > 500:   # keep it small: drop the stale ones (not for every block of a big change)
		_swept = now
		for c: Vector3i in _fresh.keys():
			if now - int(_fresh[c]) > FRESH * 1000.0:
				_fresh.erase(c)


func fresh(cell: Vector3i, now: int) -> bool:
	return _fresh.has(cell) and now - int(_fresh[cell]) < FRESH * 1000.0


func blocked_only_by_fresh(rat: Rat, pos: Vector3, now: int) -> bool:
	## True when everything the rat's body overlaps at `pos` was only just
	## built (so its game may not have it yet).
	var w: VoxelWorld = rat._world
	var any := false
	for y in range(floori(pos.y + 0.001), floori(pos.y + Rat.HEIGHT - 0.001) + 1):
		for z in range(floori(pos.z - Rat.RADIUS), floori(pos.z + Rat.RADIUS) + 1):
			for x in range(floori(pos.x - Rat.RADIUS), floori(pos.x + Rat.RADIUS) + 1):
				var c := Vector3i(x, y, z)
				var id := w.get_cell(c)
				if id == Blocks.SETUP_WALL and rat.wall_pass:
					continue   # (a Scout crossing the Setup Phase wall)
				if Blocks.solid_for(id, rat.team) or (not w.gates.is_empty() and int(w.gates.get(c, rat.team)) != rat.team):
					if not fresh(c, now):
						return false
					any = true
	return any


func moved_by_world(id: int, rat: Rat, pos: Vector3, now: int = -1) -> void:
	## The ground filled in where the rat stood and its game stepped it to
	## the nearest free spot, exactly where the server would put it: legal.
	if now < 0:
		now = Time.get_ticks_msec()
	var st := _state(id, rat, now)
	st.erase("fresh")
	st["good"] = pos
	st["inside"] = 0.0
	st["last"] = now
	_support(st, rat, pos, now, JUMP_RISE)


func forget(id: int) -> void:
	_peers.erase(id)


func strikes(id: int) -> float:
	return float(_peers[id]["strikes"]) if _peers.has(id) else 0.0


func good_position(id: int, rat: Rat) -> Vector3:
	## Where the rat last was legally (where a correction puts it back).
	if _peers.has(id) and not _peers[id].has("fresh"):
		return _peers[id]["good"]
	return rat.position


func recent(id: int) -> Array:
	## The last few violations, newest last (for logs and tests).
	return _peers[id]["log"] if _peers.has(id) else []


# ---------------------------------------------------------------- rate limits

func allow(id: int, kind: String, now: int = -1) -> bool:
	## Takes a token for one message of this kind; false = drop the message.
	if now < 0:
		now = Time.get_ticks_msec()
	if not _peers.has(id):
		_peers[id] = {"good": Vector3.ZERO, "inside": 0.0, "last": now, "strikes": 0.0, "struck": now,
			"base_y": 0.0, "base_t": now, "allow": JUMP_RISE, "jet": 0.0, "dropped": 0, "buckets": {}, "log": [], "fresh": true}
	var st: Dictionary = _peers[id]
	var rate: Array = RATES.get(kind, [30.0, 60.0])
	var b: Array = st["buckets"].get(kind, [float(rate[1]), now])
	var tokens := minf(float(rate[1]), float(b[0]) + float(rate[0]) * float(now - int(b[1])) / 1000.0)
	if tokens < 1.0:
		st["buckets"][kind] = [tokens, now]
		st["dropped"] = int(st["dropped"]) + 1
		if int(st["dropped"]) % FLOOD_STRIKE == 0:
			strike(id, "flooding the server with %s messages" % kind, 1.0, now)
		return false
	st["buckets"][kind] = [tokens - 1.0, now]
	return true


# ---------------------------------------------------------------- strikes

func strike(id: int, reason: String, weight: float = 1.0, now: int = -1) -> bool:
	## Records a violation. Returns true when the player should be removed.
	if now < 0:
		now = Time.get_ticks_msec()
	if not _peers.has(id):
		return false
	var st: Dictionary = _peers[id]
	var faded := float(now - int(st["struck"])) / 1000.0 / STRIKE_FADE
	st["strikes"] = maxf(0.0, float(st["strikes"]) - faded) + weight
	st["struck"] = now
	var lg: Array = st["log"]
	lg.append(reason)
	if lg.size() > 8:
		lg.remove_at(0)
	if log_violations:
		Log.info("anti-cheat: peer %d: %s (%.1f strikes)" % [id, reason, float(st["strikes"])])
	return kick_out and float(st["strikes"]) >= STRIKE_LIMIT


# ---------------------------------------------------------------- movement

func reset(id: int, rat: Rat, now: int = -1) -> void:
	## The server itself just put the rat somewhere (spawn, respawn, teleport,
	## knockback...): that is the new legal position, and it may fly as high
	## as the velocity the server gave it allows.
	if now < 0:
		now = Time.get_ticks_msec()
	var st := _state(id, rat, now)
	if st.has("fresh"):
		st.erase("fresh")
	st["good"] = rat.position
	st["inside"] = 0.0
	st["run"] = RUN_BURST
	st["launch"] = now   # (a bonk, a sneeze, a catapult: it may fly sideways for a while)
	var up := maxf(0.0, rat.vel.y)
	_support(st, rat, rat.position, now, up * up / (2.0 * Rat.GRAVITY) + JUMP_RISE)   # (_support scales it for Low Gravity)


func _support(st: Dictionary, rat: Rat, pos: Vector3, now: int, allow: float) -> void:
	st["base_y"] = pos.y
	st["base_t"] = now
	var jet := rat.gear == "jetpack"
	# (Low Gravity: everything rises higher and falls slower, in proportion)
	# (heavier gravity shrinks it only so far: a mantle lifts a rat the same
	# under any gravity; the Jump Height rule raises it by the height it adds)
	var lift := maxf(1.0 / maxf(rat.gravity_scale, 0.05), 0.75) * maxf(1.0, rat.jump_scale * rat.jump_scale)
	st["allow"] = allow * lift + (JET_RISE * maxf(lift, 1.0) if jet else 0.0)   # (its thrust is the same in heavy gravity)
	st["g"] = Rat.GRAVITY * rat.gravity_scale
	st["jet"] = Config.JETPACK_TIME if jet else 0.0
	st["dash"] = 0.0
	st["stall"] = 0
	# (Paper Airplane: a glide sinks no faster than this, so it falls slower than the curve below)
	st["glide"] = Config.GLIDER_SINK * rat.gravity_scale if rat.gear == "glider" else 0.0


func check_move(id: int, rat: Rat, pos: Vector3, now: int = -1) -> String:
	## "" when `pos` is a move the rat could have made since its last report,
	## else what was wrong with it (the caller puts the rat back).
	if now < 0:
		now = Time.get_ticks_msec()
	var st := _state(id, rat, now)
	if st.has("fresh"):   # rate-limit state came first: start from where the server has the rat
		st.erase("fresh")
		st["good"] = rat.position
		_support(st, rat, rat.position, now, JUMP_RISE)
	var dt := clampf(float(now - int(st["last"])) / 1000.0, 0.0, 1.0)
	var gap := now - maxi(int(st["last"]), int(st["base_t"]))
	if gap > STALL_FROM:   # (its game or the link hung: a rat in mid-air didn't fall meanwhile)
		var give := mini(gap - 100, STALL_MOST - int(st.get("stall", 0)))
		st["base_t"] = int(st["base_t"]) + give
		st["stall"] = int(st.get("stall", 0)) + give
	st["last"] = now
	if rat.operating != -1:
		st["good"] = pos
		_support(st, rat, pos, now, JUMP_RISE)
		return ""
	# -- solid ground --------------------------------------------------
	if rat.blocked_at(pos) and not blocked_only_by_fresh(rat, pos, now):
		st["inside"] = float(st["inside"]) + minf(dt, 0.25)   # (one report after a hang isn't a second in the wall)
		if float(st["inside"]) > INSIDE_GRACE:
			return "inside solid ground for %.1f s" % float(st["inside"])
		return ""   # for a moment: someone may just have built there
	var good: Vector3 = st["good"]
	var run := solid_run(rat, good, pos, now)
	if run > TUNNEL_RUN:
		return "moved through %.1f blocks of solid ground%s" % [run, _what_was_there(rat, good, pos, now)]
	st["inside"] = 0.0
	# -- height --------------------------------------------------------
	if bool(rat.cls["fly"]):
		st["good"] = pos
		_support(st, rat, pos, now, JUMP_RISE)
		return ""
	var boost := _boost_near(rat, pos)
	var why := _run_check(st, rat, good, pos, dt, now, boost > 0.0)
	if why != "":
		return why
	if boost > 0.0:
		_support(st, rat, pos, now, boost)
	elif _supported(rat, pos):
		_support(st, rat, pos, now, JUMP_RISE)
	elif not rat.winds.is_empty() and RubeSystem.wind_at(rat.winds, pos + Vector3(0, Rat.HEIGHT * 0.5, 0)) != Vector3.ZERO:
		_support(st, rat, pos, now, JUMP_RISE + 2.0)   # (in a Desk Fan's stream: it carries rats up a shaft or hovers them across a gap)
	else:
		_note_dash(st, rat, good, pos, dt, now)
		var top := ceiling(st, now)
		if pos.y > top:
			return "%.1f blocks higher than a rat can get there" % (pos.y - top)
	st["good"] = pos
	return ""


func _run_check(st: Dictionary, rat: Rat, good: Vector3, pos: Vector3, dt: float, now: int, boosted: bool) -> String:
	## Sideways distance against a budget that refills at the fastest this rat
	## can run right now (its class, cheese, mushroom, Relay Boost... all known
	## to the server). Anything that legitimately throws a rat faster - springs,
	## belts, highways, ice, a fan, a glider, a jetpack, or a push from the
	## server - opens LAUNCH_GRACE seconds where the budget just refills.
	# (gear only counts while it can be doing something: in the air. On the
	# ground a glider or jetpack is dead weight, and the budget applies.)
	var gear_flight := (rat.gear == "glider" or rat.gear == "jetpack") and _aloft(rat, pos)
	if boosted or gear_flight or _momentum_near(rat, pos) \
			or (not rat.winds.is_empty() and RubeSystem.wind_at(rat.winds, pos + Vector3(0, Rat.HEIGHT * 0.5, 0)) != Vector3.ZERO):
		st["launch"] = now
	var cap := run_cap(rat)
	var run := minf(RUN_BURST, float(st.get("run", RUN_BURST)) + cap * dt)
	if float(now - int(st.get("launch", now))) / 1000.0 < LAUNCH_GRACE:
		st["run"] = RUN_BURST
		return ""
	run -= Vector2(pos.x - good.x, pos.z - good.z).length()
	if run < 0.0:
		st["run"] = RUN_BURST   # (put back: start the next stretch with a full budget)
		return "ran faster than a rat can (%.1f blocks over, at most %.1f blocks/s)" % [-run, cap]
	st["run"] = run
	return ""


func _note_dash(st: Dictionary, rat: Rat, good: Vector3, pos: Vector3, dt: float, now: int) -> void:
	## An air dash stops the fall for a moment: seen as a burst sideways,
	## faster than a sprint, and allowed for as often as its stamina buys.
	var burst := Vector2(pos.x - good.x, pos.z - good.z).length()
	if burst / maxf(dt, 0.03) > maxf(Config.BASE_SPEED, rat.move_speed()) * Config.SPRINT_SPEED * 1.1 and now - int(st.get("dash_t", 0)) > 500 \
			and float(st.get("dash", 0.0)) < DASH_FLOAT * minf(6.0, floorf(rat.max_stamina() / Config.DASH_COST)):
		st["dash_t"] = now
		st["dash"] = float(st.get("dash", 0.0)) + DASH_FLOAT


static func run_cap(rat: Rat) -> float:
	## The fastest sideways speed a rat could hold on its own feet right now.
	var s := maxf(rat.move_speed(), Config.BASE_SPEED * float(rat.cls["speed"]) * 0.5)
	return s * Config.SPRINT_SPEED * RUN_SLACK + 1.0


func _momentum_near(rat: Rat, pos: Vector3) -> bool:
	## A belt, highway or ice under or beside the rat (they carry it faster
	## than it runs, and it keeps that speed stepping off).
	var w: VoxelWorld = rat._world
	var f := Vector3i(floori(pos.x), floori(pos.y), floori(pos.z))
	for dy in range(-2, 1):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var id := w.get_cell(f + Vector3i(dx, dy, dz))
				if Blocks.is_conveyor(id) or Blocks.is_elbow(id) or id == Blocks.HIGHWAY or id == Blocks.ICE or id == Blocks.CANNON:
					return true
	return false


func ceiling(st: Dictionary, now: int) -> float:
	## The highest a rat can be, `now`, since it last stood on something:
	## up to its allowance while it could still be rising, then falling.
	var allow := float(st["allow"])
	var t := float(now - int(st["base_t"])) / 1000.0 - LAG_GRACE
	var g := float(st.get("g", Rat.GRAVITY))
	var t_up := sqrt(2.0 * allow / g) * 1.5 + float(st["jet"]) + float(st.get("dash", 0.0)) + 0.3
	var top := float(st["base_y"]) + allow + RISE_SLACK
	if t > t_up:
		var fall := 0.5 * g * (t - t_up) * (t - t_up)
		var glide := float(st.get("glide", 0.0))
		if glide > 0.0:
			fall = minf(fall, glide * 0.8 * (t - t_up))   # (it may have glided all the way down)
		top -= fall
	return top


func _aloft(rat: Rat, pos: Vector3) -> bool:
	## Really in the air: nothing to stand on here or within a block below
	## (a hop along the ground is not a flight).
	return not _supported(rat, pos) and not rat.blocked_at(pos - Vector3(0, 1.0, 0))


func _supported(rat: Rat, pos: Vector3) -> bool:
	## Standing on something, climbing or swimming.
	if rat.blocked_at(pos - Vector3(0, SUPPORT_PROBE, 0)):
		return true
	var w: VoxelWorld = rat._world
	for p: Vector3 in [pos + Vector3(0, 0.1, 0), pos + Vector3(0, Rat.HEIGHT * 0.5, 0), pos - Vector3(0, 0.1, 0)]:
		var id := w.block_at(p)
		if id == Blocks.LADDER or id == Blocks.WATER or id == Blocks.LAVA:
			return true
	return false


func _boost_near(rat: Rat, pos: Vector3) -> float:
	## A spring or wall spring right by the rat: it may be flung up from here.
	var w: VoxelWorld = rat._world
	var f := Vector3i(floori(pos.x), floori(pos.y), floori(pos.z))
	var best := 0.0
	for dy in range(-2, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var id := w.get_cell(f + Vector3i(dx, dy, dz))
				if id == Blocks.SPRING or Blocks.is_angle_spring(id):
					return spring_rise(rat)
				if id == Blocks.WALL_SPRING:
					best = JUMP_RISE + 1.0
	return best


static func spring_rise(rat: Rat) -> float:
	## The highest the server accepts a spring sending this rat: a launch of
	## SPRING_MAX_UP (x Super Springs; a real Spring throws less, a fixed
	## Rat.SPRING_SPEED), plus a double jump at the top.
	var up := Config.SPRING_MAX_UP * rat.spring_scale
	return up * up / (2.0 * Rat.GRAVITY) + JUMP_RISE


func _what_was_there(rat: Rat, from: Vector3, to: Vector3, now: int) -> String:
	## For the log: the solid blocks along a rejected move, and how long ago
	## each last changed (so a too-strict check shows itself).
	var seen := {}
	var parts: Array[String] = []
	for i in range(0, 21):
		var p := from.lerp(to, i / 20.0) + Vector3(0, 0.45, 0)
		var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
		if seen.has(c) or not _solid_point(rat, p):
			continue
		seen[c] = true
		var age := "old" if not _changed.has(c) else "%.1fs" % ((now - int(_changed[c])) / 1000.0)
		parts.append("%s@%d,%d,%d changed %s" % [Blocks.block_name(rat._world.get_cell(c)), c.x, c.y, c.z, age])
		if parts.size() >= 4:
			break
	return "" if parts.is_empty() else " [" + ", ".join(parts) + "]"


func solid_run(rat: Rat, from: Vector3, to: Vector3, now: int = -1) -> float:
	## How much of the straight line from `from` to `to` (at knee and chest
	## height) runs through ground solid for this rat, in blocks. A real move
	## between two reports only ever grazes a corner.
	var d := from.distance_to(to)
	if d < 0.05:
		return 0.0
	var steps := ceili(d / 0.1)
	var worst := 0.0
	for h: float in [0.25, Rat.HEIGHT * 0.75]:
		var run := 0.0
		var best := 0.0
		for i in range(1, steps):
			var p := from.lerp(to, float(i) / float(steps)) + Vector3(0, h, 0)
			if _solid_point(rat, p) and not fresh(Vector3i(floori(p.x), floori(p.y), floori(p.z)), now):
				run += d / float(steps)
				best = maxf(best, run)
			else:
				run = 0.0
		worst = maxf(worst, best)
	return worst


static func _solid_point(rat: Rat, p: Vector3) -> bool:
	var w: VoxelWorld = rat._world
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	if not w.in_bounds(c):
		return false
	if not w.gates.is_empty() and int(w.gates.get(c, rat.team)) != rat.team:
		return true
	var id := w.get_cell(c)
	if id == Blocks.SETUP_WALL and rat.wall_pass:
		return false   # (a Scout crossing the Setup Phase wall: not tunnelling)
	if not Blocks.solid_for(id, rat.team):
		return false
	if not w.has_micro(c):
		return true
	var e := Vector3(0.02, 0.02, 0.02)
	return w.micro_box_hit(c, p - e, p + e)
