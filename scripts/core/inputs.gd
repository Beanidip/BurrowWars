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
	"descend": [KEY_CTRL, "Down: climb / swim / fly down, dive (with right mouse: set a gadget down gently)"],
	"dash": [KEY_SHIFT, "Dash"],
	"camera_toggle": [KEY_V, "First / third person"],
	# the 4 Smart Pockets: 1 Tools, 2 Favorites, 3 Blocks, 4 Gizmos
	"pocket_1": [KEY_1, "Pocket 1: Tools (again: the next one)"],
	"pocket_2": [KEY_2, "Pocket 2: Favorites - what you starred (again: the next one)"],
	"pocket_3": [KEY_3, "Pocket 3: Blocks and block tools (again: the next one)"],
	"pocket_4": [KEY_4, "Pocket 4: Gizmos (again: the next one)"],
	"pocket_flip_prev": [KEY_Q, "Flip the pocket: previous item"],
	"pocket_flip_next": [KEY_E, "Flip the pocket: next item"],
	"quick_ability_1": [KEY_T, "Class ability 1"],
	"quick_ability_2": [KEY_X, "Class ability 2"],
	"gear": [KEY_TAB, "Gear: use or toggle it (the Grapple Gloves: take them in hand)"],
	"tool_config": [KEY_C, "Tool settings (paint colour, turn / mirror / flip a blueprint)"],
	"interact": [KEY_F, "Pilot a machine / hop in a cannon (Menagerie by day: ready for night)"],
	"drop_cheese": [KEY_G, "Drop a cheese (looking at a teammate: relay pass)"],
	"comms_ping": [KEY_Z, "Squeak Ping (tap: quick ping; hold: the ping wheel)"],
	"emote_wheel": [KEY_H, "Emotes (hold: the emote wheel; tap: the last emote again)"],
	"sprint": [KEY_CAPSLOCK, "Sprint (toggle or hold: Settings > Controls; Auto-Sprint is off by default)"],
	"workshop": [KEY_B, "Workshop"],
	"gizmo_paths": [KEY_R, "Gizmo paths: where springs, belts, cannons and fans send things, on / off (controller: hold Back)"],
	"inventory": [KEY_I, "Manage Pockets (choose each pocket's item)"],
	"respawn": [KEY_K, "Respawn at base (with Ctrl)"],
	"fly": [KEY_N, "Free Build: toggle flight"],
	"save_map": [KEY_F5, "Free Build: save map"],
	"load_map": [KEY_F9, "Free Build: load map"],
	"level_editor": [KEY_F8, "Free Build: level editor (bases, spawns, your maps, test matches)"],
	"start_match": [KEY_ENTER, "Lobby: start the match (host)"],
	"spectate": [KEY_F6, "Spectator camera: follow a rat, then its eyes (first person), then free camera (offline, host, admins)"],
	"hide_hud": [KEY_F1, "Hide the HUD (screenshots and trailers)"],
	"admin_panel": [KEY_F7, "Admin panel (kick, teams, bots, free camera)"],
	"debug_menu": [KEY_F2, "Debug menu (Free Build; elsewhere the host enters its code first)"],
	"perf_readout": [KEY_F3, "Performance readout (fps, draw calls, lights) on / off"],
	"record_frames": [KEY_F4, "Frame recorder: start / stop a frame-time log to send in"],
	"pause": [KEY_ESCAPE, "Pause"],
}

const MOUSE := {
	"dig": MOUSE_BUTTON_LEFT,
	"place": MOUSE_BUTTON_RIGHT,
	"comms_ping": MOUSE_BUTTON_MIDDLE,   # (as well as its key)
}

## Old action names whose saved key / button carries over to the new one.
const MIGRATE := {"pocket_1": "item_1", "pocket_2": "item_2", "pocket_3": "item_3", "pocket_4": "item_4",
	"pocket_flip_prev": "item_prev", "pocket_flip_next": "item_next", "pocket_next": "next_item", "pocket_prev": "prev_item"}

## Gamepad layout (Xbox names; the Steam Deck's buttons are labelled the same).
## Each entry: ["b", button] or ["a", axis, direction]. Actions that exist
## only on a gamepad (look, next/previous pocket) are added here as well.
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
	"dash": [["b", JOY_BUTTON_B]],               # tap: dash
	"descend": [["b", JOY_BUTTON_B]],            # held: down / dive / gentle place
	"interact": [["b", JOY_BUTTON_X]],           # a machine under the crosshair; otherwise your gear
	"comms_ping": [["b", JOY_BUTTON_Y]],         # tap: ping; hold: the wheel (RB flips it to emotes)
	"tool_config": [["b", JOY_BUTTON_Y]],        # ...but with the paint or blueprint tool in hand: its settings
	"dig": [["a", JOY_AXIS_TRIGGER_RIGHT, 1]],
	"place": [["a", JOY_AXIS_TRIGGER_LEFT, 1]],
	"pocket_next": [["b", JOY_BUTTON_RIGHT_SHOULDER]],
	"pocket_prev": [["b", JOY_BUTTON_LEFT_SHOULDER]],
	"quick_ability_1": [["b", JOY_BUTTON_DPAD_UP]],
	"quick_ability_2": [["b", JOY_BUTTON_DPAD_DOWN]],
	"pocket_flip_prev": [["b", JOY_BUTTON_DPAD_LEFT]],
	"pocket_flip_next": [["b", JOY_BUTTON_DPAD_RIGHT]],
	"drop_cheese": [["b", JOY_BUTTON_LEFT_STICK]],   # hold: drop / relay pass (a tap: sprint on / off, Auto-Sprint off)
	"camera_toggle": [["b", JOY_BUTTON_RIGHT_STICK]],
	"pause": [["b", JOY_BUTTON_START]],
	"workshop": [["b", JOY_BUTTON_BACK]],
}
const PAD_DEADZONE := 0.2
## Controller actions the "Remap all" walk goes through, in order (the sticks
## stay as they are; a linked action always shares its button: PAD_LINKED).
const PAD_REMAP := ["jump", "dash", "interact", "comms_ping", "dig", "place", "pocket_next", "pocket_prev",
	"quick_ability_1", "quick_ability_2", "pocket_flip_prev", "pocket_flip_next", "drop_cheese", "camera_toggle", "workshop", "pause"]
const TRIGGER_BUTTON := 100    # + the trigger's axis: a button number no controller has, standing for a pull of it
const PAD_LINKED := {"dash": "descend", "comms_ping": "tool_config"}
var pad_map: Dictionary = {}    # action -> [spec, ...]: PAD with the player's remaps on top
const PAD_LABELS := {"move_forward": "Move", "look_left": "Look", "jump": "Jump / double jump", "dash": "Tap: dash. Hold: down / dive / gentle place",
	"interact": "Aimed at a machine: pilot it / hop in. Otherwise: your gear", "comms_ping": "Tap: ping (paint / blueprint tool: its settings). Hold: ping wheel, RB for emotes",
	"dig": "Dig / bonk / fire", "place": "Place / throw / grab", "pocket_next": "Next pocket", "pocket_prev": "Previous pocket",
	"quick_ability_1": "Class ability 1", "quick_ability_2": "Class ability 2", "pocket_flip_prev": "Flip the pocket: previous item",
	"pocket_flip_next": "Flip the pocket: next item", "drop_cheese": "Hold: drop / relay-pass a cheese", "camera_toggle": "First / third person",
	"pause": "Menu", "workshop": "Tap: Workshop. Hold: gizmo paths on / off"}

signal device_changed(pad: bool)
signal input_glyph_mode_changed(mode: String)   # "kbm", "xbox" or "playstation": every prompt swaps its icons

var pad_active := false         # a controller was touched last, whatever the prompts show: what play and menus go by
var using_pad := false:         # prompts show controller buttons (the last thing touched was a controller), not keys
	set(v):
		using_pad = v
		pad_active = v
var pad_device := 0
var _forced := false            # a test (or the setting) pinned the prompts; touching a device doesn't swap them


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_pad_gone)
	var icons := String(Config.get_value("prompt_icons"))
	using_pad = icons == "controller"
	# (older settings: T used machines, but T is the class ability now - F uses them)
	if Config.get_key("interact", KEY_F) == KEY_T and Config.get_key("quick_ability_1", -1) == -1:
		Config.set_key("interact", KEY_F)
	_bind_keys()
	for action: String in MOUSE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE[action]
		InputMap.action_add_event(action, ev)
	_bind_pad()


func _bind_keys() -> void:
	var taken := {}
	for action: String in KEYS:
		taken[Config.get_key(action, Config.get_key(String(MIGRATE.get(action, "")), KEY_NONE))] = true
	taken.erase(KEY_NONE)
	for action: String in KEYS:
		var old := String(MIGRATE.get(action, ""))
		var fallback: int = Config.get_key(old, KEYS[action][0]) if old != "" else KEYS[action][0]
		if Config.get_key(action, -1) == -1 and fallback == int(KEYS[action][0]) and Config.get_key(old, -1) == -1 and taken.has(fallback):
			fallback = KEY_NONE   # (an update put this action on a key you had already given to another one: yours stays)
		_bind_key(action, Config.get_key(action, fallback))


func _bind_pad() -> void:
	pad_map = PAD.duplicate(true)
	for action: String in PAD:
		var saved := Config.get_pad(action)
		if saved.size() < 2 and MIGRATE.has(action):
			saved = Config.get_pad(String(MIGRATE[action]))   # (a remap made under the old name)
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
		if is_trigger(spec):
			InputMap.action_add_event(action, _pad_event(["b", TRIGGER_BUTTON + int(spec[1])]))


static func is_trigger(spec: Array) -> bool:
	return spec.size() > 1 and String(spec[0]) == "a" and (int(spec[1]) == JOY_AXIS_TRIGGER_LEFT or int(spec[1]) == JOY_AXIS_TRIGGER_RIGHT)


static func trigger_press(axis: int, down: bool) -> InputEventJoypadButton:
	## A trigger pulled (or let go) as one button press, for whatever action
	## is on it.
	var e := InputEventJoypadButton.new()
	e.button_index = (TRIGGER_BUTTON + axis) as JoyButton
	e.pressed = down
	return e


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
	if keycode == KEY_F11 and not OS.has_feature("web"):
		return ""   # (F11 always switches the window: the old key stays)
	var old := key_of(action)
	var swapped := ""
	if old == KEY_NONE:   # (nothing to give in exchange: the other one takes this action's usual key if that's free, or none)
		old = int(KEYS[action][0])
		if old == keycode or KEYS.keys().any(func(a: String) -> bool: return key_of(a) == old):
			old = KEY_NONE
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


var _pulled := {}              # [device, trigger axis] -> true while it's pulled

func _pull(event: InputEventJoypadMotion) -> void:
	## A trigger pulled past halfway, or let go: sent on as one button press,
	## so whatever action is on it is pressed once, like on any button. (The
	## motion itself arrives many times a pull: nothing acts on it.)
	if not is_trigger_motion(event):
		return
	var key := [event.device, event.axis]
	var down := event.axis_value > 0.5
	if down == _pulled.has(key):
		return
	if down:
		_pulled[key] = true
	else:
		_pulled.erase(key)
	var e := trigger_press(event.axis, down)
	e.device = event.device
	Input.parse_input_event(e)


func note_pull(event: InputEventJoypadMotion) -> void:
	_pulled[[event.device, event.axis]] = true


func end_pull(event: InputEventJoypadMotion) -> void:
	## Let go while something else took the motion: still a release.
	var key := [event.device, event.axis]
	if _pulled.has(key):
		_let_go(key)


func _let_go(key: Array) -> void:
	_pulled.erase(key)
	var e := trigger_press(int(key[1]), false)
	e.device = int(key[0])
	Input.parse_input_event(e)


func _pad_gone(device: int, connected: bool) -> void:
	## A controller unplugged with a trigger held: let it go.
	if connected:
		return
	for key: Array in _pulled.keys():
		if int(key[0]) == device:
			_let_go(key)


static func is_trigger_motion(event: InputEvent) -> bool:
	return event is InputEventJoypadMotion and ((event as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_LEFT or (event as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_RIGHT)


static func is_pull(event: InputEvent) -> bool:
	## The press _pull sends (Remap all listens to the trigger itself).
	return event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index >= TRIGGER_BUTTON


func _input(event: InputEvent) -> void:
	## Live device detection: whatever was touched last decides the prompts -
	## a controller button or a stick pushed past PAD_DEVICE_DEADZONE swaps
	## every prompt to that controller's buttons (Xbox / Steam Deck or
	## PlayStation, by its name), a key or a mouse button swaps them back.
	var pad := -1
	if event is InputEventJoypadMotion:
		_pull(event as InputEventJoypadMotion)
	if event is InputEventJoypadButton and event.is_pressed():
		pad_device = event.device
		pad = 1
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > Config.PAD_DEVICE_DEADZONE:
		pad_device = event.device
		pad = 1
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		pad = 0
	if pad >= 0 and not _forced:
		if String(Config.get_value("prompt_icons")) == "auto":
			_show_pad(pad == 1)
		pad_active = pad == 1   # (prompts pinned to keys or buttons: both devices go on working)


func _show_pad(on: bool) -> void:
	var was := glyph_mode()
	if on != using_pad:
		using_pad = on
		device_changed.emit(on)
	if glyph_mode() != was:
		input_glyph_mode_changed.emit(glyph_mode())


func glyph_mode() -> String:
	## Which icons the prompts use right now: "kbm", "xbox" (Steam Deck too) or "playstation".
	if not using_pad:
		return "kbm"
	return "playstation" if _is_sony() else "xbox"


func set_controller_prompts(on: bool) -> void:
	## Pin the prompts to controller buttons (on) or keys (off) - the tests
	## and screenshots do; play swaps them by itself (see _input). Both
	## devices work either way; this is only what's shown.
	_forced = true
	_show_pad(on)


func release_prompts() -> void:
	## Back to swapping the prompts with whatever is touched.
	_forced = false


func apply_prompt_setting() -> void:
	## The Controls page's "Button prompts" choice changed.
	match String(Config.get_value("prompt_icons")):
		"keyboard": _show_pad(false)
		"controller": _show_pad(true)


const NAV_DELAY := 0.4          # hold up / down this long in a menu and the focus starts to repeat
const NAV_REPEAT := 0.11
const READER_GROUP := "page_reader"   # a page's reading text: the right stick scrolls it wherever the focus is
const SCROLL_SPEED := 1100.0    # right stick scrolling of long pages, pixels per second
var _nav_held := 0.0


func _process(delta: float) -> void:
	## Menu helpers for a controller: holding up or down keeps moving the focus
	## (Godot moves it once per push), and the right stick scrolls the page.
	if not pad_active:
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
	## A page with a reading pane (READER_GROUP) always scrolls that.
	if c != null and c.is_inside_tree():
		for reader in c.get_tree().get_nodes_in_group(READER_GROUP):
			if _scrolls(reader):
				return reader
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
	if pad_active and bool(Config.get_value("vibration")):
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
	return "CONTROLLER  " + ". ".join(parts) + ". In menus %s picks and %s goes back; %s / %s switch the workshop's tabs. Respawn, flight and Free Build saves are buttons in the %s menu. Text boxes need an on-screen keyboard (Steam Deck: Steam + X)." % [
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
	if keycode == KEY_NONE:
		return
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
	if keycode == KEY_F11 and not OS.has_feature("web"):
		return "Fullscreen"   # (F11 always switches the window)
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


static func key_label(code: int) -> String:
	## What's printed on a key. Keys are kept by where they sit, so on an
	## AZERTY keyboard the one at Q reads A.
	if code == KEY_NONE:
		return "not set"
	if code > KEY_SPACE and code < KEY_BRACELEFT and not (code >= KEY_0 and code <= KEY_9) \
			and DisplayServer.get_name() in ["X11", "Wayland", "Windows", "macOS"]:
		var there := int(DisplayServer.keyboard_get_keycode_from_physical(code as Key))
		if there != KEY_NONE:
			code = there
	return OS.get_keycode_string(code)


func key_name(action: String) -> String:
	## What to press, on the device the player is using right now.
	if using_pad and action == "gear":
		return pad_name("interact")   # (X: gear, unless there's a machine to use)
	if using_pad and PAD.has(action):
		return pad_name(action)
	if action == "comms_ping":
		return "MMB / %s" % key_label(key_of(action))
	if MOUSE.has(action):
		return "LMB" if MOUSE[action] == MOUSE_BUTTON_LEFT else "RMB"
	if action == "pause" and OS.has_feature("web"):
		return "%s / P" % key_label(key_of(action))
	return key_label(key_of(action))
