class_name GoalHint
extends RefCounted
## "What now?": one short line for the context card when nothing is aimed at,
## so a new player always knows the next useful thing to do in this mode.
## Read-only: it only looks at the match and the rat. The HUD shows it when
## Quick Tips is on and the card has nothing else to say.

const PREFIX := "Next: "


static func line(m: Match, rat: Rat) -> String:
	if m == null or rat == null or m.over or m.lobby or m.free_mode:
		return ""
	if bool(m.settings.get("tutorial", false)):
		return ""   # (the tutorial has its own steps)
	if m.setup_phase != null and m.setup_phase.active:
		return PREFIX + "build defences before the wall drops"
	if m.menagerie.on:
		return PREFIX + _menagerie(m, rat)
	if m.capture.on:
		return PREFIX + _capture(m, rat)
	if m.scrap_race:
		return PREFIX + _scrap(m, rat)
	return PREFIX + _race(m, rat)


## Gizmos that throw or carry a Moon Cheese: with one in the pack, the next drop is worth being at.
const MOON_MOVERS: Array[String] = ["aspring", "catapult", "conveyor", "wallspring", "fan", "longhand"]
const BEHIND := 2   # this many cheese down, the vault is the quick way back


static func _urgent(m: Match, rat: Rat) -> String:
	## What can't wait in a race: the winning cheese, a raid at home.
	if m.beats.carries_win(rat):
		return "that's the winning cheese! Get it home"
	for r in m.rats:
		if r.team != rat.team and m.beats.carries_win(r):
			return "stop %s: they have the winning cheese" % r.display_name
	if m.cheese_in_vault(rat.team) > 0:
		for r in m.rats:
			if r.team != rat.team and m.in_base(r, rat.team):
				return "bonk the raider in your base" if m.in_base(rat) else "your vault is being raided: get home"
	return ""


static func _moon_soon(m: Match, rat: Rat) -> String:
	## A Moon Cheese is about to fall and there's something in the pack to send it with.
	var left := m.moon.falls_in()
	if left < 0.0 or left > Config.MOON_SOON or rat.carried > 0:
		return ""
	for g in MOON_MOVERS:
		if int(rat.gadgets.get(g, 0)) > 0:
			return "take your %s to the middle: Moon Cheese in %d s" % [ClassDefs.GADGET_NAME.get(g, "gizmo"), ceili(left)]
	return ""


static func raid_now(m: Match, rat: Rat) -> bool:
	## Time to go for their vault: well behind, or they need one more trip (the HUD marks it then).
	if m.capture.on or m.menagerie.on or m.lobby or m.free_mode or rat.carried > 0 or m.cheese_in_vault(1 - rat.team) <= 0:
		return false
	if m.scrap_race:
		return false   # (their vault holds cheese, not the scrap they win with)
	if m.beats.last_trip(1 - rat.team):
		return true
	return m.scores[1 - rat.team] - m.scores[rat.team] >= BEHIND


static func moon_spot(m: Match) -> bool:
	## The next Moon Cheese is about to fall: the HUD marks the middle.
	return m.moon.soon() and not m.moon.middle_taken()


static func _race(m: Match, rat: Rat) -> String:
	var now := _urgent(m, rat)
	if now != "":
		return now
	if rat.carried > 0 and rat.carried >= rat.capacity():
		return "paws full! Take the cheese home to bank it"
	if rat.carried > 0:
		return "take your cheese home, or grab one more"
	now = _moon_soon(m, rat)
	if now != "":
		return now
	var down := m.scores[1 - rat.team] - m.scores[rat.team]
	if down >= BEHIND:
		return "you're %d behind: raid their vault%s" % [down, ", or dig gold cheese" if m.map_cheese() else ""]
	if m.cheese_in_vault(1 - rat.team) > 0:
		return "dig gold cheese, or raid their vault" if m.map_cheese() else "send Moon Cheese home with gizmos, or raid their vault"
	if not m.map_cheese():
		return "send Moon Cheese home with gizmos: paws can't hold it"
	return "dig gold cheese blocks and bring them home"


static func _scrap(m: Match, rat: Rat) -> String:
	if rat.carried > 0:
		return "take the cheese home: it raises your scrap value"
	if rat.scrap_held >= 10:
		return "bank your %d scrap at home" % rat.scrap_held
	return "mine scrap veins and bank them at home"


static func _capture(m: Match, rat: Rat) -> String:
	var mine: CaptureSystem.Wheel = m.capture.wheels[rat.team]
	var theirs: CaptureSystem.Wheel = m.capture.wheels[1 - rat.team]
	if m.capture.carrying(rat):
		if mine.state == CaptureSystem.HOME:
			return "bring their wheel onto your pedestal"
		return "hold on: your own wheel must be home to score"
	if mine.state == CaptureSystem.LOOSE:
		return "touch your dropped wheel to send it home"
	if mine.state == CaptureSystem.CARRIED:
		return "stop their carrier: bonk them to drop your wheel"
	if theirs.state == CaptureSystem.CARRIED:
		return "stay close to your carrier: more paws haul faster"
	if theirs.state == CaptureSystem.LOOSE:
		return "grab their dropped wheel before it goes home"
	return "steal their wheel from their base"


static func _menagerie(m: Match, rat: Rat) -> String:
	if m.menagerie.night:
		if rat.carried > 0:
			return "put the cheese back in your vault"
		if m.menagerie.news.vault_low():
			return "guard the vault: only %d cheese left" % m.scores[0]
		return "defend the vault: stop machines stealing cheese"
	if rat.carried > 0:
		return "put the cheese in your vault before night"
	if m.menagerie.phase_t < 45.0:
		return "back to the vault: night is close"
	if m.menagerie.sentries.is_empty():
		return "put up a sentry before night (%d scrap)" % m.price(rat, "scrap_sentry")
	if not m.menagerie.nests.is_empty():
		return "wreck a guarded nest for a smaller raid, or build"
	return "build sentries and walls"
