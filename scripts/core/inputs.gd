extends Node
## Centralized input-action registry. Every binding in the game is declared
## here exactly once, so two unrelated behaviours can never share a key by
## accident. Keys are remappable (pause menu -> Controls) and persisted.

# action -> [default physical keycode, label]. Mouse actions are listed below.
const KEYS := {
	"move_forward": [KEY_W, "Move forward (auto-sprints while there's stamina)"],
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
	"sprint": [KEY_CAPSLOCK, "Sprint on / off (Auto-Sprint is off by default)"],
	"workshop": [KEY_B, "Workshop"],
	"gizmo_paths": [KEY_R, "Gizmo paths: where springs, belts, cannons and fans send things, on / off (controller: hold Back)"],
	"inventory": [KEY_I, "Manage Pockets (choose each pocket's item)"],
	"respawn": [KEY_K, "Respawn at base (with Ctrl)"],
	"fly": [KEY_N, "Free Build: toggle flight"],
	"save_map": [KEY_F5, "Free Build: save map"],
	"load_map": [KEY_F9, "Free Build: load map"],
	"start_match": [KEY_ENTER, "Lobby: start the match (host)"],
	"spectate": [KEY_F6, "Spectator camera: follow a rat, then free camera (offline, host, admins)"],
	"hide_hud": [KEY_F1, "Hide the HUD (screenshots and trailers)"],
	"admin_panel": [KEY_F7, "Admin panel (kick, teams, bots, free camera)"],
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
const PAD_LINKED := {"dash": "descend", "comms_ping": "tool_config"}
var pad_map: Dictionary = {}    # action -> [spec, ...]: PAD with the player's remaps on top
const PAD_LABELS := {"move_forward": "Move (auto-sprint)", "look_left": "Look", "jump": "Jump / double jump", "dash": "Tap: dash. Hold: down / dive / gentle place",
	"interact": "Aimed at a machine: pilot it / hop in. Otherwise: your gear", "comms_ping": "Tap: ping (paint / blueprint tool: its settings). Hold: ping wheel, RB for emotes",
	"dig": "Dig / bonk / fire", "place": "Place / throw / grab", "pocket_next": "Next pocket", "pocket_prev": "Previous pocket",
	"quick_ability_1": "Class ability 1", "quick_ability_2": "Class ability 2", "pocket_flip_prev": "Flip the pocket: previous item",
	"pocket_flip_next": "Flip the pocket: next item", "drop_cheese": "Hold: drop / relay-pass a cheese", "camera_toggle": "First / third person",
	"pause": "Menu", "workshop": "Tap: Workshop. Hold: gizmo paths on / off"}

signal device_changed(pad: bool)
signal input_glyph_mode_changed(mode: String)   # "kbm", "xbox" or "playstation": every prompt swaps its icons

var using_pad := false          # prompts show controller buttons (the last thing touched was a controller), not keys
var using_touch := false        # the last thing touched was the screen: TouchControls show and prompts name its buttons
var _touch_look := Vector2.ZERO # pixels dragged on the look side since the controller last turned the camera
## What each action's on-screen button is called (TouchControls draws these;
## prompts say "Hold PLACE to throw").
const TOUCH_LABELS := {"dig": "DIG", "place": "PLACE", "jump": "JUMP", "dash": "DASH", "descend": "DASH",
	"gear": "GEAR", "interact": "USE", "quick_ability_1": "SKILL", "quick_ability_2": "SKILL 2",
	"workshop": "SHOP", "inventory": "PACK", "comms_ping": "PING", "tool_config": "PING", "drop_cheese": "DROP",
	"camera_toggle": "CAM", "pause": "MENU", "gizmo_paths": "PATHS", "start_match": "START",
	"pocket_1": "1", "pocket_2": "2", "pocket_3": "3", "pocket_4": "4",   # (tap the card)
	"pocket_flip_next": ">", "pocket_flip_prev": "<", "pocket_next": "NEXT",
	"pocket_prev": "PREV", "move_forward": "the stick", "move_back": "the stick", "move_left": "the stick",
	"move_right": "the stick", "sprint": "the stick, all the way forward", "emote_wheel": "EMOTE", "respawn": "MENU",
	"fly": "MENU", "save_map": "MENU", "load_map": "MENU"}
var pad_device := 0
var _forced := false            # a test (or the setting) pinned the prompts; touching a device doesn't swap them


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var icons := String(Config.get_value("prompt_icons"))
	using_pad = icons == "controller"
	using_touch = Config.is_mobile() and not using_pad
	if Config.is_mobile():
		# the system Back button / gesture: the same as Esc (pause, close a menu)
		get_tree().quit_on_go_back = false
		# a match has long stretches with no touch (waiting to respawn, watching a
		# contraption): keep the phone from dimming and locking mid-game
		DisplayServer.screen_set_keep_on(true)
	# (older settings: T used machines, but T is the class ability now - F uses them)
	if Config.get_key("interact", KEY_F) == KEY_T and Config.get_key("quick_ability_1", -1) == -1:
		Config.set_key("interact", KEY_F)
	for action: String in KEYS:
		var old := String(MIGRATE.get(action, ""))
		var fallback: int = Config.get_key(old, KEYS[action][0]) if old != "" else KEYS[action][0]
		_bind_key(action, Config.get_key(action, fallback))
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
	## Live device detection: whatever was touched last decides the prompts -
	## a controller button or a stick pushed past PAD_DEVICE_DEADZONE swaps
	## every prompt to that controller's buttons (Xbox / Steam Deck or
	## PlayStation, by its name), a key or a mouse button swaps them back.
	var pad := -1
	if event is InputEventScreenTouch and event.is_pressed():
		_show_touch(true)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_show_touch(false)
	elif event is InputEventMouseButton and event.is_pressed() and event.device != InputEvent.DEVICE_ID_EMULATION:
		_show_touch(false)   # (a real mouse; a finger's emulated click is not one)
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return   # (a tap: don't switch the prompts to the keyboard)
	if event is InputEventJoypadButton and event.is_pressed():
		pad_device = event.device
		pad = 1
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > Config.PAD_DEVICE_DEADZONE:
		pad_device = event.device
		pad = 1
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		pad = 0
	if pad >= 0 and not _forced and String(Config.get_value("prompt_icons")) == "auto":
		_show_pad(pad == 1)


func _show_pad(on: bool) -> void:
	var was := glyph_mode()
	if on != using_pad:
		using_pad = on
		device_changed.emit(on)
	if glyph_mode() != was:
		input_glyph_mode_changed.emit(glyph_mode())


func _show_touch(on: bool) -> void:
	if on == using_touch or _forced:
		return
	using_touch = on
	if on and using_pad:
		using_pad = false
	device_changed.emit(using_pad)   # (the prompts redraw: they name the on-screen buttons now)


func touch_on() -> bool:
	## The on-screen controls are showing (Settings: Touch controls).
	match String(Config.get_value("touch_controls")):
		"on": return true
		"off": return false
	return using_touch


func set_touch_prompts(on: bool) -> void:
	## Tests and screenshots: pin the prompts (and TouchControls) to touch.
	_forced = false
	_show_touch(on)
	_forced = true


func add_touch_look(rel: Vector2) -> void:
	_touch_look += rel


func take_touch_look() -> Vector2:
	## The drag since last frame, in pixels (PlayerController turns the camera by it).
	var v := _touch_look
	_touch_look = Vector2.ZERO
	return v


func aim_live() -> bool:
	## In play with the crosshair live: the mouse captured, or a controller,
	## or the on-screen controls (a phone never captures a mouse).
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or using_pad or touch_on()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android Back: press and let go of Esc, so every menu and the pause
		# menu treat it exactly as they treat Esc
		for down: bool in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_ESCAPE
			k.physical_keycode = KEY_ESCAPE
			k.pressed = down
			Input.parse_input_event(k)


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
	return "CONTROLLER  " + ". ".join(parts) + ". In menus %s picks and %s goes back; %s / %s switch the workshop's tabs. Respawn, flight and Free Build saves are buttons in the %s menu. Text boxes need an on-screen keyboard (Steam Deck: Steam + X)." % [
		button_name(JOY_BUTTON_A), button_name(JOY_BUTTON_B), button_name(JOY_BUTTON_LEFT_SHOULDER),
		button_name(JOY_BUTTON_RIGHT_SHOULDER), pad_name("pause")]


func back_name() -> String:
	## What backs out of a menu or dialog on the device in use.
	if touch_on() and not using_pad:
		return "Back"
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
	if touch_on() and not using_pad and TOUCH_LABELS.has(action):
		return String(TOUCH_LABELS[action])
	if using_pad and action == "gear":
		return pad_name("interact")   # (X: gear, unless there's a machine to use)
	if using_pad and PAD.has(action):
		return pad_name(action)
	if action == "comms_ping":
		return "MMB / %s" % OS.get_keycode_string(key_of(action))
	if MOUSE.has(action):
		return "LMB" if MOUSE[action] == MOUSE_BUTTON_LEFT else "RMB"
	if action == "pause" and OS.has_feature("web"):
		return "%s / P" % OS.get_keycode_string(key_of(action))
	return OS.get_keycode_string(key_of(action))
