class_name MatchBeats
extends RefCounted
## The moments a match turns on, said out loud: the lead changes, a team is one
## trip from winning, the winning cheese is picked up. docs/ONE_PAGE.html asks
## "can you tell what just happened?"; this answers.
##
## The authority watches the score and the carriers and tells everyone with the
## usual toasts and effects ("lead", "last_trip", "winner_up"), so a joined
## player hears them too. Nothing here changes a rule. Every game keeps `story`,
## the score over time, for the results screen.

const MARK := "Winning cheese"       # the marker the other team gets on it

var m: Match
var on := false                      # a race with a goal (not Free Build, the playground, the tutorial or the Menagerie)
var leader := -1                     # the last team to be ahead (a draw keeps it)
var runner: Array[int] = [-1, -1]    # each team's rat with the winning cheese, or -1
var story: Array = []                # [seconds, blue, red] at every change of score
var whole := true                    # false: a player who joined late, whose story starts in the middle
var _told := [false, false]          # "last trip" said for this team (until it falls back)
var _lead_t := -100.0                # when a new leader was last said
var _run_t: Array[float] = [-100.0, -100.0]   # ...and a winning cheese, per team
var _mark_t := 0.0


func _init(p_match: Match) -> void:
	m = p_match
	on = not m.free_mode and not m.lobby and not m.menagerie.on and m.goal > 0 and not bool(m.settings.get("tutorial", false))
	m.score_changed.connect(_note_score)


func _note_score() -> void:
	if not on:
		return
	var now := [m.time, m.scores[0], m.scores[1]]
	if not story.is_empty() and is_equal_approx(float(story[-1][0]), m.time):
		story[-1] = now   # (two banks in one tick are one step)
	else:
		story.append(now)


# ---------------------------------------------------------------- who is close

func to_go(team: int) -> int:
	return maxi(0, m.goal - m.scores[team])


func last_trip(team: int) -> bool:
	## One good trip from winning: Config.HURRY_POINTS cheese or fewer to go in a
	## Cheese Race, HURRY_SCRAP_SHARE of the goal in a Scrap Race, one wheel in
	## Capture the Cheese.
	if not on or m.over or m.scores[team] <= 0:
		return false
	var near := Config.HURRY_POINTS
	if m.scrap_race:
		near = ceili(m.goal * Config.HURRY_SCRAP_SHARE)
	elif m.capture.on:
		near = 1
	return to_go(team) <= near


func needs_text() -> String:
	## The middle of the scoreboard once a team is on its last trip ("" before).
	var a := last_trip(0)
	var b := last_trip(1)
	if a and b:
		if to_go(0) == to_go(1):
			return "BOTH NEED %d" % to_go(0)
		return ("BLUE %d, RED %d TO GO" if maxi(to_go(0), to_go(1)) < 100 else "%d / %d TO GO") % [to_go(0), to_go(1)]
	if a or b:
		var t := 0 if a else 1
		return "%s NEEDS %d" % [String(Match.TEAM_NAMES[t]).to_upper(), to_go(t)]
	return ""


func _what(n: int) -> String:
	if m.scrap_race:
		return "scrap"
	if m.capture.on:
		return "wheel" if n == 1 else "wheels"
	return "cheese"


# ---------------------------------------------------------------- the authority

func step(dt: float) -> void:
	if not on or m.replica or m.over:
		return
	_watch_lead(_watch_last_trip())
	_watch_runners(dt)


func _watch_lead(hushed: bool) -> void:
	## (`hushed`: a last trip was said this very tick. Its sound is enough.)
	var now := -1 if m.scores[0] == m.scores[1] else (0 if m.scores[0] > m.scores[1] else 1)
	if now < 0 or now == leader:
		return
	var first := leader < 0
	leader = now
	if first or m.time - _lead_t < Config.BEAT_GAP:
		return   # (somebody has to go first: that isn't news)
	_lead_t = m.time
	if not hushed:
		m.fx.emit("lead", MapGenerator.base_center(now), now)
	m.toast.emit("%s takes the lead!  %d-%d" % [Match.TEAM_NAMES[now], m.shown_points(now), m.shown_points(1 - now)], -1)


func _watch_last_trip() -> bool:
	var said := false
	for t in 2:
		var near := last_trip(t)
		if near and not _told[t]:
			_told[t] = true
			said = true
			m.fx.emit("last_trip", MapGenerator.base_center(t), t)
			m.toast.emit("LAST TRIP! %s needs just %d more %s." % [Match.TEAM_NAMES[t], to_go(t), _what(to_go(t))], -1)
		elif not near:
			_told[t] = false   # (raided back: it can be said again)
	return said


func carries_win(r: Rat) -> bool:
	## A Cheese Race: enough cheese in these paws to win on the spot.
	if not on or m.over or m.scrap_race or m.capture.on or r.carried <= 0:
		return false
	return r.carried * (2 if m.extras.rush_on() else 1) >= to_go(r.team)


func _watch_runners(dt: float) -> void:
	_mark_t -= dt
	var mark := _mark_t <= 0.0
	if mark:
		_mark_t = Config.BEAT_MARK_EVERY
	for t in 2:
		var r := m.rat_by_id(runner[t]) if runner[t] >= 0 else null
		if r == null or r.team != t or not carries_win(r):
			r = null
			for o in m.rats:
				if o.team == t and carries_win(o):
					r = o
					break
			runner[t] = r.id if r != null else -1
			if r != null and m.time - _run_t[t] >= Config.BEAT_GAP:
				_run_t[t] = m.time
				m.fx.emit("winner_up", r.position, t)
				m.toast.emit("%s picked up the winning cheese! Get it home!" % r.display_name, t)
				m.toast.emit("%s picked up the winning cheese! Stop them!" % r.display_name, 1 - t)
		if r != null and mark and Config.WINNER_MARK:
			# the other team sees where: the last cheese is a chase, not a surprise
			m.add_marker(r.position + Vector3(0, 1.6, 0), MARK, 1 - t, Config.BEAT_MARK_EVERY + 0.1)
