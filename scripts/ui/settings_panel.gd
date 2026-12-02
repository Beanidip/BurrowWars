class_name SettingsPanel
extends VBoxContainer
## Settings + key rebinding, shared by the main menu and the pause menu.

signal changed

var _waiting_action := ""
var _waiting_button: Button
var _notice: Label
var sliders: Dictionary = {}     # Config key -> its HSlider (so other controls can keep them in step)
var _preview_t := 0


## Which part to show: "" for everything (the main menu's Settings page), or
## one of SECTIONS (the pause menu gives each its own page).
var section := ""

const SECTIONS := ["video", "sound", "controls", "controller"]


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var all := section == ""
	if all or section == "video":
		_video(all)
	if all or section == "sound":
		_sound(all)
	if all or section == "controls":
		_controls(all)
	if all or section == "controller":
		_controller(all)


func _heading(text: String, show: bool) -> void:
	if show:
		add_child(UiKit.label(text, 18, UiKit.BRASS))


func _video(headed: bool) -> void:
	_heading("Display", headed)
	if Config.display_supported():
		_choice_row("Window", "window_mode", Config.WINDOW_MODES, ["Windowed", "Fullscreen", "Exclusive fullscreen"])
		_check("V-Sync (no tearing; caps the frame rate at the screen's)", "vsync")
	_check("Event alerts: show CAT! and METEOR! warnings on screen (the shadows still show)", "event_alerts")
	var fps_names: Array = []
	for cap: int in Config.FPS_CAPS:
		fps_names.append("No limit" if cap == 0 else "%d fps" % cap)
	_choice_row("Frame rate limit", "max_fps", Config.FPS_CAPS, fps_names)
	_slider_row("3D resolution (lower is faster; the HUD stays sharp)", "render_scale", 0.5, 1.0, 0.05)
	_slider_row("Field of view", "fov", 60.0, 110.0, 1.0)
	if headed:
		return
	# on its own page: how the game is actually running
	var card := _card()
	var info := UiKit.label("", 17, UiKit.PAPER)
	card.add_child(info)
	var refresh := func() -> void:
		if not is_instance_valid(info):
			return
		var win := DisplayServer.window_get_size() if Config.display_supported() else Vector2i(1280, 720)
		var scale := float(Config.get_value("render_scale"))
		info.text = "Running at %d fps     Window %d x %d     3D drawn at %d x %d (%d%%)" % [
			Engine.get_frames_per_second(), win.x, win.y, roundi(win.x * scale), roundi(win.y * scale), roundi(scale * 100.0)]
	refresh.call()
	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.timeout.connect(refresh)
	add_child(t)


func _sound(headed: bool) -> void:
	_heading("Audio", headed)
	_slider_row("Master volume", "master_volume", 0.0, 1.0, 0.01)
	_slider_row("Music volume", "music_volume", 0.0, 1.0, 0.01)
	_slider_row("Effects volume", "sfx_volume", 0.0, 1.0, 0.01)
	if headed:
		return
	# on its own page: what's playing, and a way to hear the effects level
	var card := _card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiKit.heading("Now playing", 20))
	var now := UiKit.label(Sfx.track_name(Sfx.music_path), 18, UiKit.PAPER)
	col.add_child(now)
	row.add_child(col)
	var skip := UiKit.button("Next song", func() -> void:
		Sfx.next_track()
		now.text = Sfx.track_name(Sfx.music_path), Vector2(170, 44))
	skip.disabled = Sfx._playlist.is_empty()
	row.add_child(skip)
	row.add_child(UiKit.button("Test sound", func() -> void: Sfx.play("discovery_chime", 0.0, 1.0, 0.0), Vector2(170, 44)))


func _controls(headed: bool) -> void:
	_heading("Mouse & camera", headed)
	_slider_row("Mouse sensitivity", "mouse_sensitivity", 0.0005, 0.008, 0.0001)
	_slider_row("Third-person camera distance", "camera_distance", 2.0, 7.0, 0.1)
	_check("Invert look up/down (mouse and stick)", "invert_y")
	_heading("Keys  (click a key, then press the new one)", true)
	_notice = UiKit.label("", 15, UiKit.TEAM[1])
	add_child(_notice)
	var done: Dictionary = {}
	for group: Array in KEY_GROUPS:
		var card := _card(String(group[0]))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 6)
		card.add_child(grid)
		var actions: Array = group[1]
		if actions.is_empty():   # (anything not in a group goes in the last one)
			actions = Inputs.KEYS.keys().filter(func(a: String) -> bool: return not done.has(a))
		for action: String in actions:
			if not Inputs.KEYS.has(action):
				continue
			done[action] = true
			var l := UiKit.label(Inputs.KEYS[action][1], 15)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(150, 0)
			grid.add_child(l)
			var b := _key_button(Inputs.key_name(action))
			b.pressed.connect(_begin_rebind.bind(action, b))
			grid.add_child(b)
		if group[0] == "Movement":
			for mouse: Array in [["Dig / bonk", "Left mouse"], ["Place block", "Right mouse"]]:
				var l := UiKit.label(String(mouse[0]), 15)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(l)
				var mb := _key_button(String(mouse[1]))
				mb.disabled = true
				grid.add_child(mb)


func _controller(headed: bool) -> void:
	_heading("Controller", headed)
	_check("Controller: show controller buttons (A, B, LB, Start...) in prompts instead of keys", "controller")
	_slider_row("Stick look speed", "stick_sensitivity", 0.8, 6.0, 0.1)
	_check("Vibration", "vibration")
	if not headed:
		_check("Invert look up/down (mouse and stick)", "invert_y")   # (on its own page too)
	var card := _card("Buttons")
	var pads := GridContainer.new()
	pads.columns = 4
	pads.add_theme_constant_override("h_separation", 14)
	pads.add_theme_constant_override("v_separation", 6)
	card.add_child(pads)
	for action: String in Inputs.PAD_LABELS:
		var l := UiKit.wrapped(Inputs.PAD_LABELS[action], 15)
		l.custom_minimum_size = Vector2(150, 0)
		pads.add_child(l)
		var b := _key_button(Inputs.pad_name(action))
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (shown like the keyboard's keys; the layout is fixed)
		pads.add_child(b)


## The keyboard keys, grouped on the Controls page ([] = everything else).
const KEY_GROUPS := [
	["Movement", ["move_forward", "move_back", "move_left", "move_right", "jump", "descend", "dash"]],
	["Abilities & gear", ["ability_1", "ability_2", "gear", "gadget", "cycle_gadget", "drop_cheese", "interact"]],
	["Building", ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5", "color_picker", "chisel", "pantograph",
		"rotate_blueprint", "mirror_blueprint", "flip_blueprint", "invert_blueprint"]],
	["Interface", []],
]


func _card(title := "") -> VBoxContainer:
	## A darker box grouping a few settings, with a heading.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.55), UiKit.BRASS.darkened(0.45), 8, 2, 12))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	if title != "":
		v.add_child(UiKit.heading(title, 19))
	return v


func _key_button(text: String) -> Button:
	## A key (or controller button) in the bindings lists: all drawn alike.
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 32)
	b.add_theme_font_size_override("font_size", 17)
	return b


func _check(text: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (long ones wrap rather than widen the page)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(200, 0)
	c.button_pressed = bool(Config.get_value(key))
	c.toggled.connect(func(on: bool) -> void: _store(key, on))
	add_child(c)


func _slider_row(text: String, key: String, lo: float, hi: float, step: float) -> void:
	## A setting with a slider and its value written beside it.
	var value := UiKit.label(shown_value(key, float(Config.get_value(key))), 16, UiKit.BRASS.lightened(0.25))
	value.custom_minimum_size = Vector2(64, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var s := UiKit.slider(lo, hi, step, float(Config.get_value(key)), func(v: float) -> void:
		_store(key, v)
		value.text = shown_value(key, v))
	s.custom_minimum_size = Vector2(280, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sliders[key] = s
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.add_child(s)
	right.add_child(value)
	add_child(UiKit.row(UiKit.label(text, 16), right))


static func shown_value(key: String, v: float) -> String:
	## How a slider's value reads next to it.
	match key:
		"master_volume", "music_volume", "sfx_volume", "render_scale":
			return "%d%%" % roundi(v * 100.0)
		"fov":
			return "%d deg" % roundi(v)
		"camera_distance":
			return "%.1f" % v
		"mouse_sensitivity":
			return "%.1f" % (v * 1000.0)
		"stick_sensitivity":
			return "%.1f" % v
	return str(snappedf(v, 0.01))


func _choice_row(text: String, key: String, values: Array, names: Array) -> void:
	var pick := OptionButton.new()
	for i in names.size():
		pick.add_item(String(names[i]), i)
	pick.selected = maxi(0, values.find(Config.get_value(key)))
	pick.custom_minimum_size = Vector2(220, 32)
	pick.item_selected.connect(func(i: int) -> void: _store(key, values[i]))
	add_child(UiKit.row(UiKit.label(text, 15), pick))


func _store(key: String, value: Variant) -> void:
	Config.set_value(key, value)
	Config.save()
	Config.apply_audio()
	if key == "music_volume":
		Sfx.set_music_volume(float(value))
	if key == "sfx_volume" or key == "master_volume":
		preview_sound()
	if key in ["window_mode", "vsync", "max_fps", "render_scale"]:
		Config.apply_display()
	if key == "controller":
		Inputs.set_controller_prompts(bool(value))
	changed.emit()


func preview_sound() -> void:
	## A short chime while an effects slider moves, so you hear the new level
	## (at most a few a second while dragging).
	var now := Time.get_ticks_msec()
	if now - _preview_t > 180:
		_preview_t = now
		Sfx.play("discovery_chime", -4.0, 1.2, 0.0)


func _begin_rebind(action: String, button: Button) -> void:
	_waiting_action = action
	_waiting_button = button
	button.text = "press a key..."
	_notice.text = ""


func waiting_for_key() -> bool:
	return _waiting_action != ""


func _input(event: InputEvent) -> void:
	if _waiting_action != "" and event is InputEventJoypadButton and event.is_pressed():
		# a gamepad can't type a key: any button cancels the rebind
		get_viewport().set_input_as_handled()
		_waiting_button.text = Inputs.key_name(_waiting_action)
		_waiting_action = ""
		return
	if _waiting_action == "" or not (event is InputEventKey) or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var key := (event as InputEventKey).physical_keycode
	var action := _waiting_action
	_waiting_action = ""
	if key != KEY_ESCAPE or action == "pause":
		var clash := Inputs.rebind(action, key)
		if clash != "":
			_notice.text = "%s is already used by \"%s\"" % [OS.get_keycode_string(key), clash]
	_waiting_button.text = Inputs.key_name(action)
	changed.emit()
