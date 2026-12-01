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
	var fps_names: Array = []
	for cap: int in Config.FPS_CAPS:
		fps_names.append("No limit" if cap == 0 else "%d fps" % cap)
	_choice_row("Frame rate limit", "max_fps", Config.FPS_CAPS, fps_names)
	_slider_row("3D resolution (lower is faster; the HUD stays sharp)", "render_scale", 0.5, 1.0, 0.05)
	_slider_row("Field of view", "fov", 60.0, 110.0, 1.0)


func _sound(headed: bool) -> void:
	_heading("Audio", headed)
	_slider_row("Master volume", "master_volume", 0.0, 1.0, 0.01)
	_slider_row("Music volume", "music_volume", 0.0, 1.0, 0.01)
	_slider_row("Effects volume", "sfx_volume", 0.0, 1.0, 0.01)


func _controls(headed: bool) -> void:
	_heading("Mouse & camera", headed)
	_slider_row("Mouse sensitivity", "mouse_sensitivity", 0.0005, 0.008, 0.0001)
	_slider_row("Third-person camera distance", "camera_distance", 2.0, 7.0, 0.1)
	_check("Invert look up/down (mouse and stick)", "invert_y")
	_heading("Keys  (click a key, then press the new one)", true)
	_notice = UiKit.label("", 14, UiKit.TEAM[1])
	add_child(_notice)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	add_child(grid)
	for action: String in Inputs.KEYS:
		var l := UiKit.label(Inputs.KEYS[action][1], 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var b := Button.new()
		b.text = Inputs.key_name(action)
		b.custom_minimum_size = Vector2(130, 30)
		b.pressed.connect(_begin_rebind.bind(action, b))
		grid.add_child(b)
	grid.add_child(UiKit.label("Dig / bonk", 15))
	grid.add_child(UiKit.label("Left mouse", 15, UiKit.BRASS))
	grid.add_child(UiKit.label("Place selected material", 15))
	grid.add_child(UiKit.label("Right mouse", 15, UiKit.BRASS))


func _controller(headed: bool) -> void:
	_heading("Controller", headed)
	_check("Controller: show controller buttons (A, B, LB, Start...) in prompts instead of keys", "controller")
	_slider_row("Stick look speed", "stick_sensitivity", 0.8, 6.0, 0.1)
	_check("Vibration", "vibration")
	if not headed:
		_check("Invert look up/down (mouse and stick)", "invert_y")   # (on its own page too)
	_heading("Buttons", not headed)
	var pads := GridContainer.new()
	pads.columns = 2
	pads.add_theme_constant_override("h_separation", 16)
	for action: String in Inputs.PAD_LABELS:
		var l := UiKit.wrapped(Inputs.PAD_LABELS[action], 15)
		l.custom_minimum_size = Vector2(200, 0)
		pads.add_child(l)
		pads.add_child(UiKit.label(Inputs.pad_name(action), 15, UiKit.BRASS))
	add_child(pads)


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
