class_name Highlights
extends RefCounted
## The end-of-match highlight reel's awards, worked out from a ReplayLog
## (pure data: no nodes, so the tests can drive it). pick(log) returns the
## reel in play order: the stat awards, two or three funny ones, the Pivotal
## Moment, then the timelapse of the wrecked burrow. Each entry:
##   {"id", "title", "rat" (-1 for a team moment), "name", "team", "value",
##    "line" (the stat, written out), "at" (ms, the moment's middle),
##    "t0", "t1" (the clip), "since" (when the player first reached the value)}
##
## Rules (the design brief):
##  - an award whose stat is zero for everyone is skipped;
##  - a tie goes to whoever got there first (the earliest time their running
##    total reached the winning value)...
##  - ...except that a player who already holds two awards gives a tie to a
##    tied player who doesn't, so one rat can't sweep three or more on ties;
##  - each clip is centred on that player's best CLIP_WINDOW for the stat
##    (most bonks in a burst, the biggest damage spike, ...);
##  - the Pivotal Moment is the score change with the biggest swing: the change
##    in lead over the goal, weighted up late in the match, and more again
##    for a lead change, a steal or capture, a last-minute steal and the score
##    that decided the result.

const CLIP_WINDOW := 5000      # ms: the best burst is looked for in windows this long
const CLIP_HALF := 2000        # ms either side of the moment (a 4 s clip)
const FUNNY_MAX := 3
const FALL_SPEED := 4.0         # blocks/s down: faster than a glide, a ladder or a printer

## [id, title, stat key, line]: in reel order
const AWARDS := [
	["express", "CHEESE EXPRESS CHAMPION", "express", "%d bonus scrap by Cheese Express"],
	["exterminator", "EXTERMINATOR", "mob_dmg", "%d damage dealt to machines"],
	["bonk_king", "BONK KING", "bonks", "%d bonks landed"],
	["digger", "MASTER DIGGER", "blocks", "%d blocks dug"],
]
## the funny ones, first come first served, up to FUNNY_MAX ("" key: worked out from positions)
const FUNNY := [
	["longest_fall", "LONGEST FALL", "", "Fell %d blocks in one go"],
	["most_bonked", "MOST BONKED", "bonked", "Bonked %d times"],
	["butterpaws", "BUTTERPAWS", "dropped", "Dropped the cheese %d times"],
	["homesick", "FREQUENT RETURNER", "", "Sent back to base %d times"],
]
## score causes, for the Pivotal Moment: the stat keys that move a score
const SCORE_CAUSES := ["stolen", "captures", "express", "banked", "scrapbank", "returns"]


static func pick(log: ReplayLog) -> Array:
	var out: Array = []
	var held: Dictionary = {}   # rat id -> awards so far
	for a: Array in AWARDS:
		var e := _award(log, a, _stat_series(log, String(a[2])), held)
		if not e.is_empty():
			out.append(e)
	var funny := 0
	var funny_max := FUNNY_MAX if out.size() < AWARDS.size() else FUNNY_MAX - 1   # (two or three: the reel stays under 45 s)
	for a: Array in FUNNY:
		if funny >= funny_max:
			break
		var series: Dictionary
		match String(a[0]):
			"longest_fall": series = _falls(log)
			"homesick": series = _deaths(log)
			_: series = _stat_series(log, String(a[2]))
		var e := _award(log, a, series, held)
		if not e.is_empty():
			out.append(e)
			funny += 1
	var piv := pivotal(log)
	if not piv.is_empty():
		out.append(piv)
	out.append({"id": "timelapse", "title": "THE WRECKED BURROW", "rat": -1, "name": "", "team": -1, "value": 0,
		"line": "The whole match in a few seconds", "at": log.duration_ms(), "t0": 0, "t1": log.duration_ms(), "since": 0})
	return out


# ---------------------------------------------------------------- one award

static func _stat_series(log: ReplayLog, key: String) -> Dictionary:
	## rat id -> Array of [ms, amount] (in time order)
	var out: Dictionary = {}
	for r: Array in log.stat_rows(key):
		if not out.has(r[1]):
			out[r[1]] = []
		(out[r[1]] as Array).append([int(r[0]), int(r[2])])
	return out


static func _deaths(log: ReplayLog) -> Dictionary:
	var out: Dictionary = {}
	for r: Array in log.rows(ReplayLog.K_DEATH):
		if not out.has(r[1]):
			out[r[1]] = []
		(out[r[1]] as Array).append([int(r[0]), 1])
	return out


static func _falls(log: ReplayLog) -> Dictionary:
	## Each rat's single longest fall (in whole blocks, at least 3), from the
	## 5 Hz positions: a run of samples going down at falling speed (gliding,
	## ladders and printers are slower), broken by a rise or a teleport (more
	## than 6 blocks sideways, or further down than a fall can go: a respawn).
	## "Series" of one entry: [middle of the fall, blocks] - its "total" is
	## the longest fall, not a sum.
	var out: Dictionary = {}
	for id: int in log.track_ids():
		var tr := log.track(id)
		var t: PackedInt32Array = tr["t"]
		var p: PackedVector3Array = tr["p"]
		var best := 0.0
		var best_at := 0
		var top := 0
		var was := 0.0
		for i in range(1, p.size()):
			var flat := Vector2(p[i].x - p[i - 1].x, p[i].z - p[i - 1].z).length()
			var speed := (p[i - 1].y - p[i].y) * 1000.0 / maxf(1.0, t[i] - t[i - 1])
			var steady := speed < 10.0 and speed - was < 1.0   # (a fall gets faster; a glide with cheese or a printer doesn't)
			was = speed
			if speed < FALL_SPEED or speed > Config.MAX_FALL_SPEED * 1.5 or flat > 6.0 or steady:
				top = i - 1 if speed > 0.25 and speed < FALL_SPEED and flat <= 6.0 else i   # (a fall starts slow: that sample counts once it gets going)
				continue
			var drop := p[top].y - p[i].y
			if drop > best:
				best = drop
				best_at = (t[top] + t[i]) / 2
		if best >= 3.0:
			out[id] = [[best_at, int(best)]]
	return out


static func _award(log: ReplayLog, a: Array, series: Dictionary, held: Dictionary) -> Dictionary:
	var best_v := 0
	var cand: Array = []   # [rat, total, since]
	var single := String(a[0]) == "longest_fall"
	for id: int in series:
		var list: Array = series[id]
		var total := 0
		for e: Array in list:
			total = maxi(total, int(e[1])) if single else total + int(e[1])
		var since := _since(list, total, single)
		if total <= 0 or (log.player(id).is_empty() and log.track(id).is_empty()):
			continue
		cand.append([id, total, since])
		best_v = maxi(best_v, total)
	if best_v <= 0:
		return {}   # (zero for everyone: skipped)
	var tied := cand.filter(func(c: Array) -> bool: return int(c[1]) == best_v)
	tied.sort_custom(func(x: Array, y: Array) -> bool:
		var hx := 1 if int(held.get(x[0], 0)) >= 2 else 0
		var hy := 1 if int(held.get(y[0], 0)) >= 2 else 0
		if hx != hy:
			return hx < hy   # (spread: a rat with two awards gives a tie away)
		if int(x[2]) != int(y[2]):
			return int(x[2]) < int(y[2])   # (earliest achievement)
		return int(x[0]) < int(y[0]))
	var w: Array = tied[0]
	var id := int(w[0])
	held[id] = int(held.get(id, 0)) + 1
	var at := _best_window(series[id], single)
	return {"id": String(a[0]), "title": String(a[1]), "rat": id, "name": log.name_of(id), "team": log.team_of(id),
		"value": best_v, "line": String(a[3]) % best_v, "at": at,
		"t0": maxi(0, at - CLIP_HALF), "t1": mini(maxi(log.duration_ms(), at), at + CLIP_HALF), "since": int(w[2])}


static func _since(list: Array, total: int, single: bool) -> int:
	## When this rat's running total first reached `total` (or, for a single
	## best like a fall, when it happened).
	var run := 0
	for e: Array in list:
		run = maxi(run, int(e[1])) if single else run + int(e[1])
		if run >= total:
			return int(e[0])
	return 1 << 30


static func _best_window(list: Array, single: bool) -> int:
	## The middle of this rat's best CLIP_WINDOW for the stat (two pointers
	## over the events, which are in time order). A single best: its moment.
	if list.is_empty():
		return 0
	if single:
		var top: Array = list[0]
		for e: Array in list:
			if int(e[1]) > int(top[1]):
				top = e
		return int(top[0])
	var best := -1
	var best_mid := int(list[0][0])
	var sum := 0
	var lo := 0
	for hi in list.size():
		sum += int(list[hi][1])
		while int(list[hi][0]) - int(list[lo][0]) > CLIP_WINDOW:
			sum -= int(list[lo][1])
			lo += 1
		if sum > best:
			best = sum
			best_mid = (int(list[lo][0]) + int(list[hi][0])) / 2
	return best_mid


# ---------------------------------------------------------------- the Pivotal Moment

static func swing(before: Vector2i, after: Vector2i, at: int, dur: int, goal: int, cause: String, decided: bool) -> float:
	## How much one score change swung the match: the change in lead over the
	## goal, x up to 3 late in the match, x2 for a lead change (or a tie made
	## or broken), x1.5 for a steal or a capture, x1.5 more for a steal in the
	## last tenth, x1.5 for the score that decided it.
	var lead0 := before.x - before.y
	var lead1 := after.x - after.y
	var d := absf(float(lead1 - lead0)) / float(maxi(1, goal))
	var late := clampf(float(at) / float(maxi(1, dur)), 0.0, 1.0)
	var s := d * (1.0 + 2.0 * late * late)
	if signi(lead0) != signi(lead1):
		s *= 2.0
	if cause == "stolen" or cause == "captures":
		s *= 1.5
		if cause == "stolen" and late >= 0.9:
			s *= 1.5
	if decided:
		s *= 1.5
	return s


static func pivotal(log: ReplayLog) -> Dictionary:
	var scores := log.rows(ReplayLog.K_SCORE)
	if scores.is_empty() or String(log.meta.get("mode", "")) == "menagerie":   # (one colony: no lead to swing)
		return {}
	var dur := maxi(1, log.duration_ms())
	var goal := int(log.meta.get("goal", 10))
	var winner := int(log.meta.get("winner", -1))
	# the score that decided it: the last time the winner went from not
	# leading to leading (they never trailed or drew after it)
	var decided_i := -1
	var prev := Vector2i.ZERO
	for i in scores.size():
		var now := Vector2i(int(scores[i][1]), int(scores[i][2]))
		var lead_w_before := (prev.x - prev.y) * (1 if winner == 0 else -1)
		var lead_w_after := (now.x - now.y) * (1 if winner == 0 else -1)
		if winner >= 0 and lead_w_before <= 0 and lead_w_after > 0:
			decided_i = i
		prev = now
	var causes := _causes(log)
	var best := -1.0
	var best_e: Dictionary = {}
	prev = Vector2i.ZERO
	for i in scores.size():
		var at := int(scores[i][0])
		var now := Vector2i(int(scores[i][1]), int(scores[i][2]))
		var c: Array = _cause_at(causes, at)
		var s := swing(prev, now, at, dur, goal, String(c[1]) if not c.is_empty() else "", i == decided_i)
		if s > best + 0.000001:
			best = s
			var rat := int(c[0]) if not c.is_empty() else -1
			var team := 0 if now.x - now.y > prev.x - prev.y else 1
			best_e = {"id": "pivotal", "title": "PIVOTAL MOMENT", "rat": rat, "name": log.name_of(rat) if rat >= 0 else String(Match.TEAM_NAMES[team]),
				"team": team, "value": roundi(s * 1000.0), "line": _pivot_line(log.shown_scores(prev.x, prev.y), log.shown_scores(now.x, now.y), at, String(c[1]) if not c.is_empty() else ""),
				"at": at, "t0": maxi(0, at - CLIP_HALF - 1000), "t1": mini(dur, at + CLIP_HALF), "since": at, "swing": s}
		prev = now
	return best_e


static func _causes(log: ReplayLog) -> Array:
	## [ms, rat, key] for every stat that moves a score, in time order.
	var out: Array = []
	var ids: Dictionary = {}
	for k: String in SCORE_CAUSES:
		var i := log.keys.find(k)
		if i >= 0:
			ids[i] = k
	for i in range(0, log.ev.size(), ReplayLog.EV_W):
		if log.ev[i + 1] == ReplayLog.K_STAT and ids.has(log.ev[i + 3]):
			out.append([log.ev[i], log.ev[i + 2], String(ids[log.ev[i + 3]])])
	return out


static func _cause_at(causes: Array, at: int) -> Array:
	## The rat and stat behind a score change at `at` (same moment, within a
	## tick or two); a steal or capture wins over a plain bank.
	var found: Array = []
	for c: Array in causes:
		if absi(int(c[0]) - at) <= 50:
			if found.is_empty() or c[2] == "stolen" or c[2] == "captures" \
					or (c[2] == "express" and found[1] == "banked"):   # (an Express counts as a bank too)
				found = [int(c[1]), String(c[2])]
	return found


static func _pivot_line(before: Vector2i, after: Vector2i, at: int, cause: String) -> String:
	var clock := "%d:%02d" % [at / 60000, (at / 1000) % 60]
	var what := "scored"
	match cause:
		"stolen": what = "stole a cheese"
		"captures": what = "captured the wheel"
		"express": what = "landed a Cheese Express"
		"banked": what = "banked cheese"
		"scrapbank": what = "banked scrap"
	var lead := "took the lead" if signi(before.x - before.y) != signi(after.x - after.y) and after.x != after.y else "swung it"
	if after.x == after.y:
		lead = "drew level"
	return "%s %s at %s: Blue %d - %d Red" % [what.left(1).to_upper() + what.substr(1), "and " + lead, clock, after.x, after.y]
