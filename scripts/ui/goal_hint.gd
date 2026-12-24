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


static func _race(m: Match, rat: Rat) -> String:
	if rat.carried > 0 and rat.carried >= rat.capacity():
		return "paws full! Take the cheese home to bank it"
	if rat.carried > 0:
		return "take your cheese home, or grab one more"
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
		return "defend the vault: stop machines stealing cheese"
	if rat.carried > 0:
		return "put the cheese in your vault before night"
	return "build sentries and walls before night falls"
