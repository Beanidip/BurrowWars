class_name TutorialGuide
extends CanvasLayer
## Learn to Play: a short guided first match. A quiet goal-2 game with no bots
## playing, a practice rat standing outside your base and a cheese buried just
## past it. A panel walks you through moving, buying a Spring, taking it from
## the Gizmos pocket, deploying it, digging, flipping the Blocks pocket to the Chisel,
## Bonking the practice rat, finding cheese and bringing it home, then
## dropping a second cheese on a ready-made conveyor belt that carries it into
## the base on its own (a Cheese Express delivery); each step ticks off when you
## have done it. The match is goal 2: the second cheese banked wins it, which
## ends the tutorial. Key names come from Inputs, so they follow the player's
## own bindings (and change with the device in hand).

signal finished

const STEPS := ["move", "shop", "assign", "deploy", "dig", "chisel", "bonk", "cheese", "home", "express"]
const BELT_LEN := 7           # belts from just inside the base out to where the second cheese waits
const MARK_TTL := 1.0e9

var m: Match
var rat: Rat
var ctl: PlayerController     # (the slot and Chisel steps read it; without one they tick off by themselves)
var hud: Hud                  # (the assign step waits for the Pack to have been opened)
var step := 0
var dummy: Rat
var cheese_cell := Vector3i(-1, -1, -1)
var belt: Array[Vector3i] = []   # the starter conveyor line, base end first
var express_cheese: Match.Pickup   # the second cheese, waiting by the belt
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
	m.world.set_block(cheese_cell, Blocks.CHEESE)
	_lay_belt(out)
	rat.scrap = maxi(rat.scrap, 12)   # (enough for the Spring)
	_begin(0)


func _lay_belt(out: Vector3) -> void:
	## A straight conveyor line running home: its last belt sits just inside
	## the base, so a cheese riding it banks itself. Laid at base level on a
	## levelled strip beside the base's middle (clear of where rats spawn).
	var zone := MapGenerator.base_zone(rat.team)
	var z := floori(zone.position.z + 1.0) if rat.team == 0 else floori(zone.end.z - 2.0)
	var dir := Vector3i(int(-signf(out.x)), 0, 0)
	if dir.x == 0:
		dir = Vector3i(-1, 0, 0)
	var id := Blocks.CONV_XN if dir.x < 0 else Blocks.CONV_XP
	var inside := floori(zone.end.x - 1.0) if dir.x < 0 else floori(zone.position.x)   # (the base's edge row)
	var y := MapGenerator.GROUND
	belt.clear()
	for i in BELT_LEN:
		var c := Vector3i(inside - dir.x * i, y, z)
		if Blocks.SOLID[m.world.get_cell(c - Vector3i(0, 1, 0))] == 0:
			m.world.set_block(c - Vector3i(0, 1, 0), Blocks.DIRT)
		m.world.set_block(c + Vector3i(0, 1, 0), Blocks.AIR)
		m.world.set_block(c + Vector3i(0, 2, 0), Blocks.AIR)
		m.world.set_block(c, id)
		belt.append(c)


func belt_start() -> Vector3i:
	## The far end of the belt, where the second cheese waits.
	return belt[belt.size() - 1] if not belt.is_empty() else Vector3i(MapGenerator.approach_point(rat.team))


func _drop_keys() -> String:
	return "hold %s" % Inputs.pad_name("drop_cheese") if Inputs.using_pad else "press %s" % Inputs.key_name("drop_cheese")


func _ready() -> void:
	layer = 5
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
			return "Back on your base, press %s for the Workshop and buy a Spring." % k.call("workshop")
		"assign":
			var take: String = "%s / %s step to it" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else "Press %s" % k.call("pocket_4")
			return "Everything you own sorts itself into four pockets, and the Spring went into pocket 4, Gizmos. %s to take that pocket in hand (flip with %s / %s if something else is showing)." % [
				take, k.call("pocket_flip_prev"), k.call("pocket_flip_next")]
		"deploy":
			return "Aim at the ground and press %s to put the Spring down. Then jump on it!" % k.call("place")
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
			return "Golden cheese is buried just outside your base (marked). Dig down to it and walk into it to pick it up."
		"home":
			return "Carry it home! Cheese slows you down, so keep away from enemies. Step onto your base to bank it."
		"express":
			if rat.carried > 0:
				return "Now let a gizmo do the carrying: look at the conveyor belt (marked) and %s to drop the cheese on it." % _drop_keys()
			if express_cheese != null and express_cheese.express:
				return "Cheese Express! Gizmos carry it home on their own: it glows gold, and banks for bonus scrap. Chain more gizmos for a bigger bonus."
			return "One more cheese is waiting by the end of the conveyor belt (marked). Walk into it to pick it up."
	return ""


func _begin(i: int) -> void:
	step = i
	_start = rat.position
	_scrap0 = rat.scrap
	_mats0 = _mat_total()
	_placed = 0
	_bonked = false
	_springs0 = int(rat.gadgets.get("spring", 0))
	_clear_markers()
	match STEPS[clampi(step, 0, STEPS.size() - 1)]:
		"bonk":
			if dummy != null:
				m.add_marker(dummy.position + Vector3(0, 1.2, 0), "Practice Rat", rat.team, MARK_TTL)
		"cheese":
			m.add_marker(Vector3(cheese_cell) + Vector3(0.5, 1.5, 0.5), "Cheese here", rat.team, MARK_TTL)
		"home":
			var zone := MapGenerator.base_zone(rat.team)
			m.add_marker(zone.get_center() + Vector3(0, 1.0, 0), "Home", rat.team, MARK_TTL)
		"express":
			_spawn_express_cheese()
			m.add_marker(Vector3(belt_start()) + Vector3(0.5, 1.4, 0.5), "Drop it on the belt", rat.team, MARK_TTL)
	_refresh()


func _spawn_express_cheese() -> void:
	## The second cheese, just past the far end of the belt (not on it: the
	## lesson is putting it there).
	var s := belt_start()
	var past := s + (s - belt[0]).sign() if belt.size() > 1 else s + Vector3i(1, 0, 0)
	express_cheese = m.spawn_pickup("cheese", Vector3(past) + Vector3(0.5, 0.4, 0.5), Vector3.ZERO)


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
		_text.text = "You banked a cheese by paw and one by Cheese Express. In a real match the first team to the goal wins. %s > Quit to menu, then try a Cheese Race against bots." % Inputs.key_name("pause")
		return
	_title.text = "Learn to Play  -  step %d of %d" % [step + 1, STEPS.size()]
	_text.text = text_for(step)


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
			ok = int(rat.gadgets.get("spring", 0)) > _springs0
		"assign":
			ok = ctl == null or ((ctl.sel == 3 or ctl.sel == PlayerController.FAV) and ctl.current() == "spring")
		"deploy":
			ok = int(rat.gadgets.get("spring", 0)) < _springs0
		"dig":
			ok = _mat_total() >= _mats0 + 3
		"chisel":
			ok = ctl == null or ctl.tool == PlayerController.Tool.CHISEL
		"bonk":
			ok = _bonked
		"cheese":
			ok = rat.carried > 0
		"home":
			if m.scores[rat.team] >= 1:
				ok = true
			elif rat.carried == 0:
				_begin(STEPS.find("cheese"))   # dropped it: go and get it again
				return
		"express":
			if m.scores[rat.team] >= 2:
				ok = true   # (banked: by the belt, as the lesson goes, or carried home all the same)
			else:
				if express_cheese == null or not m.pickups.has(express_cheese):
					express_cheese = null
					for p: Match.Pickup in m.pickups:   # (dropped again: follow the new one)
						if p.kind == "cheese":
							express_cheese = p
							break
				if rat.carried == 0 and express_cheese == null:
					_spawn_express_cheese()   # (it's gone - off the map, or eaten by lava: another waits by the belt)
				_refresh()   # (the note follows along: pick it up, drop it on the belt, watch it go)
	if not ok:
		return
	if step + 1 >= STEPS.size():
		_done = true
		_clear_markers()
		Config.set_value("tutorial_done", true)
		Config.save()
		_refresh()
		finished.emit()
	else:
		Sfx.play("discovery_chime", -6.0, 1.2, 0.0)
		_begin(step + 1)


func _process(delta: float) -> void:
	_poll_t -= delta
	if _poll_t <= 0.0 and m != null and rat != null:
		_poll_t = 0.2
		poll()
