class_name TutorialGuide
extends CanvasLayer
## Learn to Play: a short guided first match. A quiet goal-2 game with no bots
## playing, a practice rat standing outside your base and a cheese buried just
## past it. A panel walks you through moving, buying a Spring, taking it from
## the Gizmos pocket, deploying it, digging, flipping the Blocks pocket to the Chisel,
## Bonking the practice rat, finding cheese and bringing it home, then
## a Moon Cheese that lands just past the end of a ready-made conveyor belt:
## paws can't hold it, so you lay one free Conveyor under it and the belt
## carries it into the base on its own (a Cheese Express delivery). Each step
## ticks off when you have done it. The match is goal 2: the Moon Cheese is
## worth 1, so banking it wins the match and ends the tutorial. Key names come
## from Inputs, so they follow the player's own bindings (and change with the
## device in hand).
##
## The step reached is saved (Config "tutorial_step"), so quitting half-way
## picks up there next time (resume_step: a step that needs something from an
## earlier one starts where that is set up again). The last line is on the
## Results screen, whose first button is the one it names.

signal finished

const STEPS := ["move", "shop", "assign", "deploy", "dig", "chisel", "bonk", "cheese", "home", "express"]
const BELT_LEN := 7           # belts from just inside the base out to where the second cheese waits
const MARK_TTL := 1.0e9
const REHINT_AFTER := 40.0    # seconds on one step before its extra hint shows
## A step's extra hint, for a player who has been on it a while.
const HELP := {
	"move": "Any direction will do: just walk a few steps.",
	"shop": "The Workshop only opens on your own base: follow the Home marker.",
	"assign": "The pocket in hand is the raised card at the bottom of the screen.",
	"deploy": "Follow the marker out onto the grass and aim at flat ground close by, with the Spring in hand.",
	"dig": "Dig outside: a base can't be dug. Keep the button held, as harder blocks take a moment longer.",
	"chisel": "The name of what's in hand is shown under the pockets.",
	"bonk": "Get right up close: a Bonk only reaches a couple of blocks.",
	"cheese": "Follow the marker and dig straight down onto it.",
	"home": "Follow the Home marker.",
	"express": "The Conveyor goes on the bare spot right at the end of the belt, under the Moon Cheese. Aim at the side of that square nearest your base: the bright edge is the way it runs.",
}
## Where a saved step starts again: one that needs what an earlier one set up
## (a Spring bought, a cheese in paw) goes back to where that happens.
const RESUME_AT := {"deploy": "assign", "home": "cheese"}
## The closing line, on the Results screen (the tutorial's own note steps
## aside for it): its first button is the one this names.
const DONE_LINE := "Learn to Play done! You banked a cheese by paw and one by Cheese Express. In a real match the first team to the goal wins. Next: Play your first match, against easy bots."

var m: Match
var rat: Rat
var ctl: PlayerController     # (the slot and Chisel steps read it; without one they tick off by themselves)
var hud: Hud                  # (the assign step waits for the Pack to have been opened)
var step := 0
var dummy: Rat
var cheese_cell := Vector3i(-1, -1, -1)
var belt: Array[Vector3i] = []   # the starter conveyor line, base end first
var _belt_id := Blocks.CONV_XN    # the belt's block: which way home is
var express_cheese: Match.Pickup   # the Moon Cheese, waiting just past the belt
var _start := Vector3.ZERO
var _scrap0 := 0
var _mats0 := 0
var _placed := 0
var _bonked := false
var _springs0 := 0
var _poll_t := 0.0
var _title: Label
var _text: Label
var _done := false
var _step_t := 0.0             # seconds on this step (REHINT_AFTER)
var _dropped: Match.Pickup     # a cheese dropped on the way home: the cheese step points at it
var _wrong_polls := 0          # polls (5 a second) a belt has lain under the Moon Cheese running away from home
## A belt laid the wrong way under the Moon Cheese: the note says how to turn
## it with the Tinker Wrench (or take it back and lay it again); after this
## many polls (about 20 s) the tutorial turns it for you, so nobody is stuck.
const WRONG_POLLS := 100


func setup() -> void:
	## Make the map tutorial-friendly. Call once, before the world is meshed.
	m.bots.clear()   # nobody else plays: the rats just stand where they are
	var front := MapGenerator.approach_point(rat.team)
	var out := Vector3(signf(front.x - rat.position.x), 0, signf(front.z - rat.position.z))
	for r in m.rats:
		if r.team != rat.team and dummy == null:
			dummy = r
	if dummy != null:
		var at := Vector3i(floori(front.x + out.x * 3.0), 0, floori(front.z + 2.0))
		dummy.position = Vector3(at.x + 0.5, m.world.surface_y(at.x, at.z), at.z + 0.5)
		dummy.display_name = "Practice Rat"
	var c := Vector3i(floori(front.x + out.x * 7.0), 0, floori(front.z - 2.0))
	cheese_cell = Vector3i(c.x, m.world.surface_y(c.x, c.z) - 2, c.z)   # one block of ground over it
	# (the map's own cheese goes: banking two at once would end the lesson early)
	for old: Vector3i in m.world.cheese_cells.keys():
		m.world.set_block(old, Blocks.DIRT)
	m.world.set_block(cheese_cell, Blocks.CHEESE)
	_lay_belt(out)
	rat.scrap = maxi(rat.scrap, 12)   # (enough for the Spring)
	var at := resume_step()
	if at > STEPS.find("shop") and at <= STEPS.find("deploy"):
		rat.gadgets["spring"] = int(rat.gadgets.get("spring", 0)) + 1   # (bought last time)
	if at > STEPS.find("home"):
		m.scores[rat.team] = maxi(m.scores[rat.team], 1)   # (the cheese banked last time: the Moon Cheese still wins it)
	_begin(at)


static func resume_step() -> int:
	## The step to start on: the one saved last time (0 once the tutorial was
	## finished), moved back to where it can be done from scratch.
	var i := clampi(int(Config.get_value("tutorial_step")), 0, STEPS.size() - 1)
	var id := String(STEPS[i])
	return STEPS.find(RESUME_AT[id]) if RESUME_AT.has(id) else i


func _lay_belt(out: Vector3) -> void:
	## A straight conveyor line running home: its last belt lies against the
	## base, as near as a match allows, and hands the cheese straight in. Laid at base level on a
	## levelled strip beside the base's middle (clear of where rats spawn).
	var zone := MapGenerator.base_zone(rat.team)
	var z := floori(zone.position.z + 1.0) if rat.team == 0 else floori(zone.end.z - 2.0)
	var dir := Vector3i(int(-signf(out.x)), 0, 0)
	if dir.x == 0:
		dir = Vector3i(-1, 0, 0)
	var id := Blocks.CONV_XN if dir.x < 0 else Blocks.CONV_XP
	var edge := floori(zone.end.x) if dir.x < 0 else floori(zone.position.x) - 1   # (the first row outside)
	var y := MapGenerator.GROUND
	_belt_id = id
	belt.clear()
	for i in BELT_LEN:
		var c := Vector3i(edge - dir.x * i, y, z)
		if Blocks.SOLID[m.world.get_cell(c - Vector3i(0, 1, 0))] == 0:
			m.world.set_block(c - Vector3i(0, 1, 0), Blocks.DIRT)
		m.world.set_block(c + Vector3i(0, 1, 0), Blocks.AIR)
		m.world.set_block(c + Vector3i(0, 2, 0), Blocks.AIR)
		m.world.set_block(c, id)
		belt.append(c)
	# one more levelled cell past the far end, left bare: the Moon Cheese lands on it and the player lays the last belt
	var gap := moon_cell()
	if Blocks.SOLID[m.world.get_cell(gap - Vector3i(0, 1, 0))] == 0:
		m.world.set_block(gap - Vector3i(0, 1, 0), Blocks.DIRT)
	for h in 3:
		m.world.set_block(gap + Vector3i(0, h, 0), Blocks.AIR)


func belt_start() -> Vector3i:
	## The far end of the belt, where the second cheese waits.
	return belt[belt.size() - 1] if not belt.is_empty() else Vector3i(MapGenerator.approach_point(rat.team))


func moon_cell() -> Vector3i:
	## The bare cell just past the belt's far end: where the Moon Cheese waits
	## and the player's own Conveyor goes.
	var s := belt_start()
	return s + (s - belt[0]).sign() if belt.size() > 1 else s + Vector3i(1, 0, 0)


func spring_cell() -> Vector3i:
	## Open ground in front of the base, where the deploy step sends you: bases
	## are protected, so the Spring can't go down where it was bought.
	var p := MapGenerator.approach_point(rat.team)
	return Vector3i(floori(p.x), m.world.surface_y(floori(p.x), floori(p.z)), floori(p.z))


func wrong_way() -> bool:
	## A belt under the Moon Cheese that doesn't run toward the base.
	var here := m.world.get_cell(moon_cell()) if not belt.is_empty() else Blocks.AIR
	return Blocks.is_conveyor(here) and here != belt_id()


func belt_id() -> int:
	## The starter belt's block (all of it runs toward the base).
	return _belt_id


func _ready() -> void:
	layer = 0   # (under the HUD's layer 1, so the pause menu lies on top: a paused tree never runs the hide in _process)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.paper("sticky", 18, 16))   # (a yellow Post-it, taped up)
	panel.position = Vector2(16, 110)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	UiKit.tape(panel, Vector2(0.5, 0.0), Vector2(80, 24), -3.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_title = UiKit.heading("", 18, UiKit.INK)
	v.add_child(_title)
	_text = UiKit.wrapped("", 16)
	_text.custom_minimum_size = Vector2(340, 0)
	v.add_child(_text)
	_refresh()


func text_for(i: int) -> String:
	var k := func(action: String) -> String: return Inputs.key_name(action)
	match STEPS[clampi(i, 0, STEPS.size() - 1)]:
		"move":
			if Inputs.using_pad:
				return "Walk with the left stick and look around with the right stick. %s jumps; press it again in the air to double jump, and a third time to Ground Slam." % k.call("jump")
			return "Look around with the mouse and walk with %s %s %s %s. %s jumps; press it again in the air to double jump, and a third time to Ground Slam." % [
				k.call("move_forward"), k.call("move_left"), k.call("move_back"), k.call("move_right"), k.call("jump")]
		"shop":
			return "Back on your base (marked Home), press %s for the Workshop and buy a Spring." % k.call("workshop")
		"assign":
			var starred := ctl != null and ctl.is_starred("spring")
			if Inputs.using_pad:
				var take := "%s / %s step to it" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")]
				if starred:
					return "Everything you own sorts itself into four pockets. The Spring went into pocket 4, Gizmos, and as your first gizmo it's starred into pocket 2, Favorites, too. %s to take either in hand." % take
				return "Everything you own sorts itself into four pockets, and the Spring went into pocket 4, Gizmos. %s to take that pocket in hand (flip with %s / %s if something else is showing)." % [
					take, k.call("pocket_flip_prev"), k.call("pocket_flip_next")]
			if starred:
				return "Everything you own sorts itself into four pockets. The Spring went into pocket 4, Gizmos, and as your first gizmo it's starred into pocket 2, Favorites, too. Press %s (or %s) to take it in hand." % [
					k.call("pocket_2"), k.call("pocket_4")]
			return "Everything you own sorts itself into four pockets, and the Spring went into pocket 4, Gizmos. Press %s to take that pocket in hand (flip with %s / %s if something else is showing)." % [
				k.call("pocket_4"), k.call("pocket_flip_prev"), k.call("pocket_flip_next")]
		"deploy":
			return "Nothing can be built on a base, so walk out onto the grass (marked). Aim at the ground there and press %s to put the Spring down. Then jump on it!" % k.call("place")
		"dig":
			return "Hold %s on the ground to dig. Dig 3 blocks: the dirt and stone go into your Blocks pocket (3), where %s / %s flip between them." % [
				k.call("dig"), k.call("pocket_flip_prev"), k.call("pocket_flip_next")]
		"chisel":
			var three: String = "%s / %s to pocket 3" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else String(k.call("pocket_3"))
			return "Pocket 3 holds your blocks and the block tools. Press %s, then flip with %s / %s until the Chisel is in hand: it carves fine detail out of blocks." % [
				three, k.call("pocket_flip_prev"), k.call("pocket_flip_next")]
		"bonk":
			var one: String = "%s / %s to pocket 1" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else String(k.call("pocket_1"))
			return "A Practice Rat is waiting outside your base (marked). Bonk lives in your Tools pocket: press %s, walk up to it and press %s. A bonked rat drops a cheese if it carries one." % [
				one, k.call("dig")]
		"cheese":
			if _dropped != null:
				return "You dropped the cheese! It's lying where it fell (marked): walk into it to pick it up again."
			return "Golden cheese is buried just outside your base (marked). Dig down to it and walk into it to pick it up."
		"home":
			return "Carry it home! Cheese slows you down, so keep away from enemies. Step onto your base to bank it."
		"express":
			if express_cheese != null and express_cheese.express:
				return "Cheese Express! Gizmos carry it home on their own: it glows gold, and banks for bonus scrap. Chain more gizmos for a bigger bonus."
			if wrong_way():
				var one: String = "%s / %s to pocket 1" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else String(k.call("pocket_1"))
				return "That belt runs away from home. Turn it: the Tinker Wrench is in your Tools pocket (%s, then %s to flip to it); aim at the belt and press %s until it runs toward your base. Or hit it with %s to take it back and lay it again." % [
					one, k.call("pocket_flip_next"), k.call("place"), k.call("dig")]
			var four: String = "%s / %s to pocket 4" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else String(k.call("pocket_4"))
			return "A Moon Cheese landed by the end of the conveyor belt (marked). It's too hot for paws: only gizmos move it. Here's a free Conveyor: press %s, aim at the ground under the Moon Cheese, on the side nearest your base, and press %s to lay it. It runs toward the bright edge, and the see-through one shows the way first." % [
				four, k.call("place")]
	return ""


func _begin(i: int) -> void:
	step = i
	_step_t = 0.0
	if int(Config.get_value("tutorial_step")) != i:
		Config.set_value("tutorial_step", i)   # (picked up here next time)
		Config.save()
	_start = rat.position
	_scrap0 = rat.scrap
	_mats0 = _mat_total()
	_placed = 0
	_bonked = false
	_springs0 = int(rat.gadgets.get("spring", 0))
	_clear_markers()
	# ("shop" and "home" add no marker: the HUD always draws the player's own Home icon)
	match STEPS[clampi(step, 0, STEPS.size() - 1)]:
		"deploy":
			m.add_marker(Vector3(spring_cell()) + Vector3(0.5, 1.0, 0.5), "Spring here", rat.team, MARK_TTL)
		"bonk":
			if dummy != null:
				m.add_marker(dummy.position + Vector3(0, 1.2, 0), "Practice Rat", rat.team, MARK_TTL)
		"cheese":
			if _dropped != null:
				m.add_marker(_dropped.pos + Vector3(0, 1.0, 0), "Your cheese", rat.team, MARK_TTL)
			else:
				m.add_marker(Vector3(cheese_cell) + Vector3(0.5, 1.5, 0.5), "Cheese here", rat.team, MARK_TTL)
		"express":
			rat.gadgets["conveyor"] = int(rat.gadgets.get("conveyor", 0)) + 1   # (the free Conveyor)
			for c in belt:   # (dug up or turned since: whole again for the lesson)
				if m.world.get_cell(c) != _belt_id:
					m.world.set_block(c, _belt_id)
			_spawn_express_cheese()
			m.add_marker(Vector3(moon_cell()) + Vector3(0.5, 1.4, 0.5), "Lay a Conveyor here", rat.team, MARK_TTL)
	_refresh()


func _spawn_express_cheese() -> void:
	## A Moon Cheese, dropped on the bare cell just past the belt's far end (not
	## on the belt: the lesson is laying the last piece under it). It never
	## fades here, and has no drop spot of its own.
	if express_cheese != null:
		m.pickups.erase(express_cheese)
	express_cheese = m.spawn_pickup(MoonCheese.SIDE, Vector3(moon_cell()) + Vector3(0.5, 1.2, 0.5), Vector3(0, -2.0, 0))
	express_cheese.moon_idle = -1.0


func _clear_markers() -> void:
	for i in range(m.markers.size() - 1, -1, -1):
		if float(m.markers[i]["ttl"]) > MARK_TTL * 0.5:
			m.markers.remove_at(i)


func _mat_total() -> int:
	var n := 0
	for k: String in rat.mats:
		n += int(rat.mats[k])
	return n


func _refresh() -> void:
	if _title == null:
		return
	if _done:
		_title.text = "Learn to Play - done!"
		_text.text = DONE_LINE
		return
	var title := "Learn to Play  -  step %d of %d" % [step + 1, STEPS.size()]
	var text := text_for(step)
	if _step_t >= REHINT_AFTER and HELP.has(STEPS[step]):
		text += "\n\nTip: " + String(HELP[STEPS[step]])
	if _title.text != title:
		_title.text = title
	if _text.text != text:
		_text.text = text


func on_fx(kind: String, pos: Vector3, _data: Variant) -> void:
	## Placing and bonking are seen through the match's effect events.
	if kind == "place" and (pos + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) < 8.0:
		_placed += 1
	elif kind == "bonk" and dummy != null and pos.distance_to(dummy.position) < 2.5:
		_bonked = true


func poll() -> void:
	## Has the current step been done? (Called a few times a second.)
	if _done:
		return
	var ok := false
	match STEPS[step]:
		"move":
			ok = Vector2(rat.position.x - _start.x, rat.position.z - _start.z).length() > 3.0
		"shop":
			ok = int(rat.gadgets.get("spring", 0)) > 0   # (bought before the step asked counts too)
			if not ok:
				# spent the scrap on something else: enough again for the Spring, so nobody is stuck
				var cost := m.price(rat, "spring")
				if rat.scrap < cost:
					rat.scrap = cost
		"assign":
			ok = ctl == null or ((ctl.sel == 3 or ctl.sel == PlayerController.FAV) and ctl.current() == "spring")
		"deploy":
			var have := int(rat.gadgets.get("spring", 0))
			ok = have < _springs0
			_springs0 = have   # (one more bought meanwhile: putting either down does it)
		"dig":
			ok = _mat_total() >= _mats0 + 3
		"chisel":
			ok = ctl == null or ctl.tool == PlayerController.Tool.CHISEL
		"bonk":
			ok = _bonked
		"cheese":
			ok = rat.carried > 0 or m.scores[rat.team] >= 1   # (dropped by the belt or tossed in: it got home without them)
			if ok:
				_dropped = null
		"home":
			if m.scores[rat.team] >= 1:
				ok = true
			elif rat.carried == 0:
				# dropped it: go and get it again, from where it fell (not the empty hole)
				_dropped = _nearest_cheese()
				_begin(STEPS.find("cheese"))
				return
		"express":
			if m.scores[rat.team] >= 2:
				ok = true   # (the Moon Cheese banked: by gizmo, the only way it can)
			else:
				var gap := moon_cell()
				if wrong_way():
					# laid running away from home: the note says how to turn it with the
					# wrench or take it back; after a while the tutorial turns it for you
					_wrong_polls += 1
					if _wrong_polls >= WRONG_POLLS:
						m.world.set_block(gap, belt_id())
				if _wrong_polls > 0 and not wrong_way():
					# put right (turned, or taken back and laid again): the Moon Cheese the
					# wrong belt carried off lands on the spot again
					_wrong_polls = 0
					if express_cheese != null and Vector2(express_cheese.pos.x - gap.x - 0.5, express_cheese.pos.z - gap.z - 0.5).length() > 0.6:
						_spawn_express_cheese()
				if express_cheese == null or not m.pickups.has(express_cheese) \
						or express_cheese.pos.distance_to(Vector3(gap) + Vector3(0.5, 0.5, 0.5)) > float(BELT_LEN) + 6.0:
					express_cheese = null
					_spawn_express_cheese()   # (knocked away or gone: another lands by the belt)
				else:
					express_cheese.moon_idle = -1.0
				if int(rat.gadgets.get("conveyor", 0)) == 0 and not Blocks.is_conveyor(m.world.get_cell(gap)):
					rat.gadgets["conveyor"] = 1   # (used it somewhere else: here's another)
				_refresh()
	if not ok:
		return
	if step + 1 >= STEPS.size():
		_done = true
		_clear_markers()
		Config.set_value("tutorial_done", true)
		Config.set_value("tutorial_step", 0)   # (a replay starts from the top)
		Config.save()
		_refresh()
		finished.emit()
	else:
		Sfx.play("discovery_chime", -6.0, 1.2, 0.0)
		_begin(step + 1)


func _process(delta: float) -> void:
	# (the Post-it is part of the HUD: it steps aside for the Workshop, the
	# pause menu and the Results screen instead of lying on top of them)
	if m != null:
		visible = not m.over and (hud == null or (hud._dialog == null and not hud.hud_hidden))
	_poll_t -= delta
	if not _done and visible:
		_step_t += delta
	if _poll_t <= 0.0 and m != null and rat != null:
		_poll_t = 0.2
		poll()
		if not _done:
			_refresh()   # (the extra hint after a while; the keys again if the device changed)


func _nearest_cheese() -> Match.Pickup:
	## The loose cheese nearest the player (the one just dropped), or null.
	var best: Match.Pickup = null
	for p in m.pickups:
		if p.kind == "cheese" and (best == null or p.pos.distance_to(rat.position) < best.pos.distance_to(rat.position)):
			best = p
	return best if best != null and best.pos.distance_to(rat.position) < 30.0 else null
