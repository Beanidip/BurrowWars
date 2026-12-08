extends Node
## Centralized input-action registry. Every binding in the game is declared
## here exactly once, so two unrelated behaviours can never share a key by
## accident. Keys are remappable (pause menu -> Controls) and persisted.

# action -> [default physical keycode, label]. Mouse actions are listed below.
const KEYS := {
	"move_forward": [KEY_W, "Move forward"],
	"move_back": [KEY_S, "Move back"],
	"move_left": [KEY_A, "Move left"],
	"move_right": [KEY_D, "Move right"],
	"jump": [KEY_SPACE, "Jump / double jump / climb up / swim up"],
	"descend": [KEY_CTRL, "Sprint (climb down on ladders, in water, flying)"],
	"dash": [KEY_SHIFT, "Dash"],
	"camera_toggle": [KEY_V, "First / third person"],
	# the quick keys beside the bar (the D-pad in a +)
	"item_prev": [KEY_Q, "Selected slot: previous item of its kind from the Pack"],
	"item_next": [KEY_E, "Selected slot: next item of its kind from the Pack"],
	"weapon": [KEY_R, "Weapon: take up your last Bonk / Wrench / Pump Gun"],
	"quick_ability_1": [KEY_T, "Class ability 1"],
	"gear": [KEY_TAB, "Gear: use it (the Grapple Gloves: take them in hand)"],
	# the hotbar: nine slots (the mouse wheel steps through them all)
	"item_1": [KEY_1, "Hotbar slot 1"],
	"item_2": [KEY_2, "Hotbar slot 2"],
	"item_3": [KEY_3, "Hotbar slot 3"],
	"item_4": [KEY_4, "Hotbar slot 4"],
	"item_5": [KEY_5, "Hotbar slot 5"],
	"item_6": [KEY_6, "Hotbar slot 6"],
	"item_7": [KEY_7, "Hotbar slot 7"],
	"item_8": [KEY_8, "Hotbar slot 8"],
	"item_9": [KEY_9, "Hotbar slot 9"],
	"tool_config": [KEY_C, "Tool settings (paint colour, turn / mirror / flip a blueprint)"],
	"quick_ability_2": [KEY_X, "Class ability 2"],
	"interact": [KEY_F, "Use / pilot a machine (Menagerie by day: ready for night)"],
	"drop_cheese": [KEY_G, "Drop one cheese"],
	"workshop": [KEY_B, "Workshop"],
	"inventory": [KEY_I, "Pack: everything you have; put it on the hotbar"],
	"respawn": [KEY_K, "Respawn at base (with Ctrl)"],
	"fly": [KEY_N, "Free Build: toggle flight"],
	"save_map": [KEY_F5, "Free Build: save map"],
	"load_map": [KEY_F9, "Free Build: load map"],
	"start_match": [KEY_ENTER, "Lobby: start the match (host)"],
	"pause": [KEY_ESCAPE, "Pause"],
}

const MOUSE := {
	"dig": MOUSE_BUTTON_LEFT,
	"place": MOUSE_BUTTON_RIGHT,
}

## Gamepad layout (Xbox names; the Steam Deck's buttons are labelled the same).
## Each entry: ["b", button] or ["a", axis, direction]. Actions that exist
## only on a gamepad (look, next/previous slot) are added here as well.
const PAD := {
	"move_forward": [["a", JOY_AXIS_LEFT_Y, -1]],
	"move_back": [["a", JOY_AXIS_LEFT_Y, 1]],
	"move_left": [["a", JOY_AXIS_LEFT_X, -1]],
	"move_right": [["a", JOY_AXIS_LEFT_X, 1]],
	"look_left": [["a", JOY_AXIS_RIGHT_X, -1]],
	"look_right": [["a", JOY_AXIS_RIGHT_X, 1]],
	"look_up": [["a", JOY_AXIS_RIGHT_Y, -1]],
	"look_down": [["a", JOY_AXIS_RIGHT_Y, 1]],
	"jump": [["b", JOY_BUTTON_A]],
	"dash": [["b", JOY_BUTTON_B]],
	"descend": [["b", JOY_BUTTON_B]],          # held: climb down / swim down / fly down
	"interact": [["b", JOY_BUTTON_X]],
	"tool_config": [["b", JOY_BUTTON_Y]],
	"dig": [["a", JOY_AXIS_TRIGGER_RIGHT, 1]],
	"place": [["a", JOY_AXIS_TRIGGER_LEFT, 1]],
	"next_item": [["b", JOY_BUTTON_RIGHT_SHOULDER]],
	"prev_item": [["b", JOY_BUTTON_LEFT_SHOULDER]],
	"quick_ability_1": [["b", JOY_BUTTON_DPAD_UP]],
	"item_prev": [["b", JOY_BUTTON_DPAD_LEFT]],
	"item_next": [["b", JOY_BUTTON_DPAD_RIGHT]],
	"weapon": [["b", JOY_BUTTON_DPAD_DOWN]],
	"drop_cheese": [["b", JOY_BUTTON_LEFT_STICK]],   # tap: sprint on / off; hold: drop one cheese
	"camera_toggle": [["b", JOY_BUTTON_RIGHT_STICK]],
	"pause": [["b", JOY_BUTTON_START]],
	"workshop": [["b", JOY_BUTTON_BACK]],
}
const PAD_DEADZONE := 0.2
## Controller actions the "Remap all" walk goes through, in order (the sticks
## stay as they are; "descend" always shares "dash"'s button: PAD_LINKED).
const PAD_REMAP := ["jump", "dash", "interact", "tool_config", "dig", "place", "next_item", "prev_item",
	"quick_ability_1", "item_prev", "item_next", "weapon", "drop_cheese", "camera_toggle", "workshop", "pause"]
const PAD_LINKED := {"dash": "descend"}
var pad_map: Dictionary = {}    # action -> [spec, ...]: PAD with the player's remaps on top
const PAD_LABELS := {"move_forward": "Move", "look_left": "Look", "jump": "Jump / double jump", "dash": "Dash (climb down on ladders, in water or flying)",
	"interact": "Use / pilot a machine; otherwise your gear", "tool_config": "Tool settings (paint colour, blueprint)", "dig": "Left-hand use: dig / bonk / the tool's main action",
	"place": "Right-hand use: place / deploy / the tool's second action", "next_item": "Next hotbar slot", "prev_item": "Previous hotbar slot",
	"quick_ability_1": "Class ability 1", "item_prev": "Selected slot: previous item of its kind", "item_next": "Selected slot: next item of its kind",
	"weapon": "Weapon: your last Bonk / Wrench / Pump Gun", "drop_cheese": "Tap: sprint on / off. Hold: drop one cheese", "camera_toggle": "First / third person",
	"pause": "Menu", "workshop": "Workshop (your pack when away from base)"}

signal device_changed(pad: bool)

var using_pad := false          # prompts show controller buttons (the Controller setting), not keys
var pad_device := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	using_pad = bool(Config.get_value("controller"))
	# (older settings: T used machines, but T is the class ability now - F uses them)
	if Config.get_key("interact", KEY_F) == KEY_T and Config.get_key("quick_ability_1", -1) == -1:
		Config.set_key("interact", KEY_F)
	for action: String in KEYS:
		_bind_key(action, Config.get_key(action, KEYS[action][0]))
	for action: String in MOUSE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE[action]
		InputMap.action_add_event(action, ev)
	_bind_pad()


func _bind_pad() -> void:
	pad_map = PAD.duplicate(true)
	for action: String in PAD:
		var saved := Config.get_pad(action)
		if saved.size() >= 2:
			pad_map[action] = [saved]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_set_deadzone(action, PAD_DEADZONE)
		_apply_pad(action)
	# menus: A confirms, B goes back (directions already include the D-pad and stick)
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var ev := InputEventJoypadButton.new()
		ev.device = -1
		ev.button_index = pair[1]
		InputMap.action_add_event(pair[0], ev)


func _apply_pad(action: String) -> void:
	## Swap an action's controller events for its pad_map entry (keys and mouse stay).
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			InputMap.action_erase_event(action, ev)
	for spec: Array in pad_map.get(action, []):
		InputMap.action_add_event(action, _pad_event(spec))


func pad_spec(action: String) -> Array:
	var specs: Array = pad_map.get(action, [])
	return specs[0] if not specs.is_empty() else []


func rebind_pad(action: String, spec: Array) -> String:
	## Puts a controller button (or trigger) on an action. If another action
	## had it, the two swap. Returns the label of the action it swapped with, or "".
	var old := pad_spec(action)
	var swapped := ""
	for other: String in PAD_REMAP:
		if other != action and pad_spec(other) == spec:
			_set_pad(other, old)
			swapped = String(PAD_LABELS.get(other, KEYS.get(other, [0, other])[1]))
	_set_pad(action, spec)
	Config.save()
	return swapped


func _set_pad(action: String, spec: Array) -> void:
	pad_map[action] = [spec]
	_apply_pad(action)
	Config.set_pad(action, spec)
	if PAD_LINKED.has(action):
		var linked: String = PAD_LINKED[action]
		pad_map[linked] = [spec]
		_apply_pad(linked)
		Config.set_pad(linked, spec)


func reset_pad() -> void:
	## Every controller button back to the default layout.
	Config.clear_pads()
	pad_map = PAD.duplicate(true)
	for action: String in PAD:
		_apply_pad(action)
	Config.save()


func reset_keys() -> void:
	## Every key back to its default.
	Config.clear_keys()
	for action: String in KEYS:
		_bind_key(action, KEYS[action][0])
	Config.save()


func rebind_swap(action: String, keycode: int) -> String:
	## Like rebind(), but a key another action had moves over to this action's
	## old key instead of refusing (for "Remap all", where clashes are
	## temporary). Returns the label of the action it swapped with, or "".
	var old := key_of(action)
	var swapped := ""
	for other: String in KEYS:
		if other != action and key_of(other) == keycode:
			_bind_key(other, old)
			Config.set_key(other, old)
			swapped = String(KEYS[other][1])
	_bind_key(action, keycode)
	Config.set_key(action, keycode)
	Config.save()
	return swapped


static func _pad_event(spec: Array) -> InputEvent:
	if spec[0] == "b":
		var b := InputEventJoypadButton.new()
		b.device = -1          # any controller
		b.button_index = spec[1]
		return b
	var a := InputEventJoypadMotion.new()
	a.device = -1
	a.axis = spec[1]
	a.axis_value = float(spec[2])
	return a


func _input(event: InputEvent) -> void:
	# (which controller to rumble: the one last used)
	if event is InputEventJoypadButton and event.is_pressed():
		pad_device = event.device
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		pad_device = event.device


func set_controller_prompts(on: bool) -> void:
	## The Controller setting: every prompt shows controller buttons (on) or
	## keyboard keys (off). Both work either way; this is only what's shown.
	if on != using_pad:
		using_pad = on
		device_changed.emit(on)


const NAV_DELAY := 0.4          # hold up / down this long in a menu and the focus starts to repeat
const NAV_REPEAT := 0.11
const SCROLL_SPEED := 1100.0    # right stick scrolling of long pages, pixels per second
var _nav_held := 0.0


func _process(delta: float) -> void:
	## Menu helpers for a controller: holding up or down keeps moving the focus
	## (Godot moves it once per push), and the right stick scrolls the page.
	if not using_pad:
		_nav_held = 0.0
		return
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null:
		_nav_held = 0.0
		return
	var dir := 1 if Input.is_action_pressed("ui_down") else (-1 if Input.is_action_pressed("ui_up") else 0)
	if dir == 0:
		_nav_held = 0.0
	else:
		_nav_held += delta
		if _nav_held >= NAV_DELAY:
			_nav_held -= NAV_REPEAT
			var next := owner.find_valid_focus_neighbor(SIDE_BOTTOM if dir > 0 else SIDE_TOP)
			if next != null:
				next.grab_focus()
	var scroll := Input.get_axis("look_up", "look_down")
	if absf(scroll) > 0.05:
		var step := roundi(scroll * absf(scroll) * SCROLL_SPEED * delta)
		var sc := scroll_near(owner)
		if sc is ScrollContainer:
			(sc as ScrollContainer).scroll_vertical += step
		elif sc is RichTextLabel:
			(sc as RichTextLabel).get_v_scroll_bar().value += step


static func _scrolls(c: Node) -> bool:
	if not (c is Control) or not (c as Control).is_visible_in_tree():
		return false
	return c is ScrollContainer or (c is RichTextLabel and (c as RichTextLabel).scroll_active)


static func scroll_near(c: Node) -> Control:
	## The scrolling list or text closest to a control: one it sits in, or else
	## the nearest one beside it (a page's Back button and its help text).
	var at := c
	while at != null and at is Control:
		if _scrolls(at):
			return at
		for found in at.find_children("*", "", true, false):
			if _scrolls(found):
				return found
		at = at.get_parent()
	return null


func rumble(weak: float, strong: float, seconds: float) -> void:
	## A short buzz on the controller in use (if the player allows it).
	if using_pad and bool(Config.get_value("vibration")):
		Input.start_joy_vibration(pad_device, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), seconds)


func pad_name(action: String) -> String:
	## The controller button for an action, by the controller's own labels.
	if not pad_map.has(action) and not PAD.has(action):
		return ""
	var spec: Array = pad_spec(action) if pad_map.has(action) else PAD[action][0]
	if spec.size() < 2:
		return ""
	var sony := _is_sony()
	if spec[0] == "a":
		match int(spec[1]):
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				return "Left stick"
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				return "Right stick"
			JOY_AXIS_TRIGGER_LEFT:
				return "L2" if sony else "LT"
			JOY_AXIS_TRIGGER_RIGHT:
				return "R2" if sony else "RT"
		return "Stick"
	return button_name(int(spec[1]))


func button_name(button: int) -> String:
	## A controller button by the controller's own labels.
	var sony := _is_sony()
	match button:
		JOY_BUTTON_A: return "Cross" if sony else "A"
		JOY_BUTTON_B: return "Circle" if sony else "B"
		JOY_BUTTON_X: return "Square" if sony else "X"
		JOY_BUTTON_Y: return "Triangle" if sony else "Y"
		JOY_BUTTON_LEFT_SHOULDER: return "L1" if sony else "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "R1" if sony else "RB"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_START: return "Options" if sony else "Menu"
		JOY_BUTTON_BACK: return "Create" if sony else "View"
		JOY_BUTTON_DPAD_UP: return "D-pad Up"
		JOY_BUTTON_DPAD_DOWN: return "D-pad Down"
		JOY_BUTTON_DPAD_LEFT: return "D-pad Left"
		JOY_BUTTON_DPAD_RIGHT: return "D-pad Right"
	return "Button %d" % button


func pad_help() -> String:
	## The controller layout as a short paragraph for the help pages.
	var parts: Array[String] = []
	for action: String in PAD_LABELS:
		parts.append("%s: %s" % [pad_name(action), String(PAD_LABELS[action]).to_lower()])
	return "CONTROLLER  " + ". ".join(parts) + ". In menus %s picks and %s goes back; %s / %s switch the workshop, pack and colour tabs. Respawn, flight and Free Build saves are buttons in the %s menu. Text boxes need an on-screen keyboard (Steam Deck: Steam + X)." % [
		button_name(JOY_BUTTON_A), button_name(JOY_BUTTON_B), button_name(JOY_BUTTON_LEFT_SHOULDER),
		button_name(JOY_BUTTON_RIGHT_SHOULDER), pad_name("pause")]


func back_name() -> String:
	## What backs out of a menu or dialog on the device in use.
	return button_name(JOY_BUTTON_B) if using_pad else OS.get_keycode_string(KEY_ESCAPE)


func _is_sony() -> bool:
	var n := Input.get_joy_name(pad_device).to_lower()
	return n.contains("ps4") or n.contains("ps5") or n.contains("dualsense") or n.contains("dualshock") \
		or n.contains("sony") or n.contains("playstation")


func _bind_key(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for old in InputMap.action_get_events(action):
		if old is InputEventKey:
			InputMap.action_erase_event(action, old)   # (keys only: the controller's button stays)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode as Key
	InputMap.action_add_event(action, ev)
	if action == "pause" and OS.has_feature("web"):
		# in a browser Esc first gives the mouse back to the page (the game
		# pauses when that happens, see Hud), so P pauses too
		var p := InputEventKey.new()
		p.physical_keycode = KEY_P
		InputMap.action_add_event(action, p)


func rebind(action: String, keycode: int) -> String:
	## Returns "" on success, or the label of the conflicting action.
	if OS.has_feature("web") and keycode == KEY_P and action != "pause":
		return String(KEYS["pause"][1])
	for other: String in KEYS:
		if other != action and key_of(other) == keycode:
			return KEYS[other][1]
	_bind_key(action, keycode)
	Config.set_key(action, keycode)
	Config.save()
	return ""


func key_of(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return (ev as InputEventKey).physical_keycode
	return 0


func key_name(action: String) -> String:
	## What to press, on the device the player is using right now.
	if using_pad and action == "gear":
		return pad_name("interact")   # (X: gear, unless there's a machine to use)
	if using_pad and PAD.has(action):
		return pad_name(action)
	if MOUSE.has(action):
		return "LMB" if MOUSE[action] == MOUSE_BUTTON_LEFT else "RMB"
	if action == "pause" and OS.has_feature("web"):
		return "%s / P" % OS.get_keycode_string(key_of(action))
	return OS.get_keycode_string(key_of(action))
