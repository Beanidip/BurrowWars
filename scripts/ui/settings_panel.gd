class_name SettingsPanel
extends VBoxContainer
## Settings + key rebinding, shared by the main menu and the pause menu.

signal changed

var _waiting_action := ""
var _waiting_button: Button
var _notice: Label
var sliders: Dictionary = {}     # Config key -> its HSlider (so other controls can keep them in step)
var _preview_t := 0
var _key_buttons: Dictionary = {}   # action -> its key Button
var _pad_buttons: Dictionary = {}   # action -> its controller Button
# "Remap all": one action after another
var _seq: Array = []                # the actions to go through
var _seq_i := -1                    # which one now (-1: not remapping)
var _seq_pad := false               # controller buttons (else keys)
var _seq_layer: CanvasLayer
var _seq_title: Label
var _seq_text: Label
var _seq_note: Label
var _pad_down := -1                 # controller button held right now (remapping), and since when
var _pad_down_t := 0.0
var _axis_armed := true             # a trigger must come back to rest before it can be picked again
const HOLD_TO_EXIT := 1.0


var _into: Container               # where the row helpers put their rows (null: the panel itself)
var troubleshooting: VBoxContainer # Video page: the folded diagnostics


var layout_button: Button          # Controls page: shows / hides the controller diagram
var layout_view: ControllerDiagram


func toggle_layout() -> void:
	## Esc > Controls > Controller Layout: the diagram, in place.
	if layout_view == null:
		return
	layout_view.visible = not layout_view.visible
	layout_button.set_pressed_no_signal(layout_view.visible)
	layout_view.queue_redraw()


## Which part to show: "" for everything (the main menu's Settings page), or
## one of SECTIONS (the pause menu gives each its own page).
var section := ""

const SECTIONS := ["video", "sound", "controls", "controller"]


func _ready() -> void:
	Config.setting_changed.connect(_on_config)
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
		add_child(UiKit.heading(text, 21))


func _video(headed: bool) -> void:
	## Four small cards of everyday settings, short names with a one-line hint
	## under each, and the diagnostics folded away under Troubleshooting.
	_heading("Display", headed)
	_into = _card("" if headed else "Display")
	if Config.display_supported():
		_choice_row("Window", "window_mode", Config.WINDOW_MODES, ["Windowed", "Fullscreen", "Exclusive fullscreen"])
		_check("V-Sync", "vsync", "No tearing; caps the frame rate at the screen's.")
	var fps_names: Array = []
	for cap: int in Config.FPS_CAPS:
		fps_names.append("No limit" if cap == 0 else "%d fps" % cap)
	_choice_row("Frame rate limit", "max_fps", Config.FPS_CAPS, fps_names)
	_into = _card("Graphics")
	_choice_row("Quality preset", "graphics", Config.GRAPHICS, ["Potato", "Smooth", "Paper Lite", "Papercraft"],
		"Lower is faster. Potato for old laptops, Papercraft for the full look.")
	_slider_row("3D resolution", "render_scale", 0.5, 1.0, 0.05, "Lower is faster; the HUD stays sharp. Potato draws at most 75%.")
	_check("Diorama blur", "diorama_blur", "Softens the top and bottom of the screen, like a photo of a model (not on Potato).")
	_into = _card("Camera & comfort")
	_slider_row("Field of view", "fov", 60.0, 110.0, 1.0)
	_slider_row("Camera shake", "camera_shake", 0.0, Config.SHAKE_MAX_SETTING, 0.05, "Screen shake and the view's punch on big hits; 0% is off.")
	_check("Reduced motion", "reduced_motion", "No camera shake, no drifting paper, and placed things appear in place.")
	_into = _card("On-screen help")
	_check("Quick tips", "quick_tips", "How-to notes above the pockets: what's in hand and how to use it.")
	_check("Show gizmo paths", "gizmo_paths", "Rainbow chalk showing where springs, belts, cannons and fans send things (R; controller: hold Back).")
	_into = _card("Little touches")
	# (menus: the ants)
	_check("Desk ants", "desk_ants", "Ants steal crumbs beside the menus. Try to catch one (not on Potato or with Reduced motion).")
	# (matches: the pencil tallies)
	_check("Tally marks", "ink_tallies", "A pencil stroke on every gizmo that helped bring a cheese home (not on Potato).")
	# (title screen: your record)
	_check("Record on the title screen", "title_record", "Your best Cheese Express run, sketched on a card.")
	_into = null
	_troubleshooting(headed)


func _troubleshooting(headed: bool) -> void:
	## Diagnostics for bug reports, folded shut until asked for.
	var box := _card()
	var open := UiKit.button("Troubleshooting  +", func() -> void: pass, Vector2(240, 36))
	open.toggle_mode = true
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(open)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.visible = false
	box.add_child(inner)
	open.toggled.connect(func(on: bool) -> void:
		inner.visible = on
		open.text = "Troubleshooting  -" if on else "Troubleshooting  +")
	troubleshooting = inner
	_into = inner
	_check("Performance readout (F3)", "perf_readout", "fps, frame time, draw calls and lights in the top-left corner.")
	_check("Record every match", "frame_record_auto", "Frame times and hitches to a log file you can send in (F4 starts and stops it by hand).")
	_into = null
	if not OS.has_feature("web"):   # (in the browser the log downloads instead)
		var logs := HBoxContainer.new()
		logs.add_theme_constant_override("separation", 12)
		logs.add_child(UiKit.button("Open frame logs", func() -> void:
			DirAccess.make_dir_recursive_absolute(FrameRecorder.DIR)
			OS.shell_open(FrameRecorder.folder()), Vector2(200, 36)))
		var where := UiKit.label(FrameRecorder.folder(), 13, UiKit.INK_MUTED)
		where.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		logs.add_child(where)
		inner.add_child(logs)
	if headed:
		return
	# on its own page: how the game is actually running
	var info := UiKit.label("", 15, UiKit.INK)
	inner.add_child(info)
	var refresh := func() -> void:
		if not is_instance_valid(info):
			return
		var win := DisplayServer.window_get_size() if Config.display_supported() else Vector2i(1280, 720)
		var scale := Graphics.render_scale()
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
	var songs: Array = [""]
	var song_names: Array = ["Let the game choose"]
	for p: String in Sfx.SONGS:
		songs.append(p)
		song_names.append(Sfx.track_name(p))
	_choice_row("Song (plays first, in menus and matches)", "music_song", songs, song_names)
	_check("Loop: the song that's playing repeats", "music_loop")
	_check("Shuffle: the next song is picked at random", "music_shuffle")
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
	var now := UiKit.label(Sfx.track_name(Sfx.music_path), 18, UiKit.INK)
	col.add_child(now)
	row.add_child(col)
	var skip := UiKit.button("Next song", Sfx.next_track, Vector2(170, 44))
	skip.disabled = not Sfx.can_skip()
	_now_playing = now
	_skip_song = skip
	if not Sfx.track_changed.is_connected(_on_track_changed):
		Sfx.track_changed.connect(_on_track_changed)   # (a method: it lets go when the panel does)
	row.add_child(skip)
	row.add_child(UiKit.button("Test sound", func() -> void: Sfx.play("discovery_chime", 0.0, 1.0, 0.0), Vector2(170, 44)))


var _now_playing: Label
var _skip_song: Button


func _on_track_changed(path: String) -> void:
	if is_instance_valid(_now_playing):
		_now_playing.text = Sfx.track_name(path)
	if is_instance_valid(_skip_song):
		_skip_song.disabled = not Sfx.can_skip()


func _controls(headed: bool) -> void:
	_heading("Mouse & camera", headed)
	_slider_row("Mouse sensitivity", "mouse_sensitivity", 0.0005, 0.008, 0.0001)
	_slider_row("Third-person camera distance", "camera_distance", 2.0, 7.0, 0.1)
	_check("Invert look up/down (mouse and stick)", "invert_y")
	_check("Auto-Sprint: pushing forward with empty paws sprints while you have stamina (off: Caps Lock / L3 toggles sprint)", "auto_sprint")
	_choice_row("Sprint key (Caps Lock)", "sprint_mode", ["toggle", "hold"],
		["Toggle: press for on / off", "Hold: sprint while held"])
	_choice_row("Button prompts", "prompt_icons", ["auto", "keyboard", "controller"],
		["Automatic (whatever you touch last)", "Always keyboard keys", "Always controller buttons"])
	# the Controller Layout diagram, a button away
	var lay := HBoxContainer.new()
	lay.add_theme_constant_override("separation", 10)
	add_child(lay)
	layout_button = UiKit.deeper(UiKit.button("Controller Layout", toggle_layout, Vector2(220, 36)))
	layout_button.toggle_mode = true
	lay.add_child(layout_button)
	lay.add_child(UiKit.label("every controller button and what it does", 14, UiKit.INK_MUTED))
	layout_view = ControllerDiagram.new()
	layout_view.visible = false
	layout_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(layout_view)
	_heading("Keys  (click a key, then press the new one)", true)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	add_child(tools)
	var all_keys := UiKit.button("Remap all keys", start_remap_all.bind(false), Vector2(200, 36))
	tools.add_child(all_keys)
	var reset_keys := UiKit.button("Reset keys to default", _reset.bind(false), Vector2(220, 36))
	tools.add_child(reset_keys)
	_notice = UiKit.label("", 15, UiKit.STICKER)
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
			var b := _key_button(Inputs.key_label(Inputs.key_of(action)))
			b.pressed.connect(_begin_rebind.bind(action, b))
			grid.add_child(b)
			_key_buttons[action] = b
		if group[0] == "Movement":
			for mouse: Array in [["Use (dig / bonk, or the tool's main action)", "Left mouse"], ["Use (place / deploy, or the tool's second action)", "Right mouse"],
					["Next / previous pocket", "Mouse wheel"], ["Squeak Ping", "Middle mouse"], ["Camera distance", "Alt + wheel"]]:
				var l := UiKit.wrapped(String(mouse[0]), 15)   # (wrapped like the keys above: the long ones pushed the page's right edge off the board)
				l.custom_minimum_size = Vector2(150, 0)
				grid.add_child(l)
				var mb := _key_button(String(mouse[1]))
				mb.disabled = true
				grid.add_child(mb)


func _controller(headed: bool) -> void:
	_heading("Controller", headed)
	if not headed:   # (on its own page: the prompts choice is on the Controls page too)
		_choice_row("Button prompts", "prompt_icons", ["auto", "keyboard", "controller"],
			["Automatic (whatever you touch last)", "Always keyboard keys", "Always controller buttons"])
	_slider_row("Stick look speed", "stick_sensitivity", 0.8, 6.0, 0.1)
	_check("Vibration", "vibration")
	if not headed:
		_check("Invert look up/down (mouse and stick)", "invert_y")   # (on its own page too)
	var diagram := ControllerDiagram.new()   # (on the controller page it's always shown)
	diagram.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(diagram)
	var card := _card("Buttons")
	var ptools := HBoxContainer.new()
	ptools.add_theme_constant_override("separation", 10)
	card.add_child(ptools)
	var all_pad := UiKit.button("Remap all buttons", start_remap_all.bind(true), Vector2(200, 36))
	ptools.add_child(all_pad)
	var reset_pad := UiKit.button("Reset buttons to default", _reset.bind(true), Vector2(240, 36))
	ptools.add_child(reset_pad)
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
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (changed with "Remap all buttons")
		pads.add_child(b)
		_pad_buttons[action] = b


## The keyboard keys, grouped on the Controls page ([] = everything else).
const KEY_GROUPS := [
	["Movement", ["move_forward", "move_back", "move_left", "move_right", "jump", "descend", "dash"]],
	["Pockets, abilities and gear", ["pocket_1", "pocket_2", "pocket_3", "pocket_4", "pocket_flip_prev", "pocket_flip_next",
		"quick_ability_1", "quick_ability_2", "gear", "tool_config", "inventory"]],
	["Actions and comms", ["interact", "drop_cheese", "comms_ping", "emote_wheel", "sprint"]],
	["Interface", []],
]


func _card(title := "") -> VBoxContainer:
	## A darker box grouping a few settings, with a heading.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.sheet(12))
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


func _put(c: Control, hint := "") -> void:
	## A row into the current card (or the panel), with a muted one-line hint under it.
	var into: Container = _into if _into != null else self
	if hint == "":
		into.add_child(c)
		return
	var pair := VBoxContainer.new()   # (the hint sits tight under its setting)
	pair.add_theme_constant_override("separation", -4)
	pair.add_child(c)
	var h := UiKit.wrapped(hint, 13, UiKit.INK_MUTED)
	if c is CheckBox:
		var pad := MarginContainer.new()   # line up under the box's text, not the box
		pad.add_theme_constant_override("margin_left", 36)
		pad.add_child(h)
		pair.add_child(pad)
	else:
		pair.add_child(h)
	into.add_child(pair)


func _check(text: String, key: String, hint := "") -> void:
	var c := CheckBox.new()
	c.text = text
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (long ones wrap rather than widen the page)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(200, 0)
	c.button_pressed = bool(Config.get_value(key))
	c.toggled.connect(func(on: bool) -> void: _store(key, on))
	_shown[key] = [c]
	_put(c, hint)


func _slider_row(text: String, key: String, lo: float, hi: float, step: float, hint := "") -> void:
	## A setting with a slider and its value written beside it.
	var value := UiKit.label(shown_value(key, float(Config.get_value(key))), 16, UiKit.AMBER)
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
	_put(UiKit.row(UiKit.label(text, 16), right), hint)


static func shown_value(key: String, v: float) -> String:
	## How a slider's value reads next to it.
	match key:
		"master_volume", "music_volume", "sfx_volume", "render_scale", "camera_shake":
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


var _shown: Dictionary = {}   # setting -> [its control, its values]


func _on_config(key: String) -> void:
	## Changed by a key (F11, F3) while the page is open: the row follows.
	var row: Array = _shown.get(key, [null])
	if not is_instance_valid(row[0]):
		return
	if row[0] is OptionButton:
		(row[0] as OptionButton).select(maxi(0, (row[1] as Array).find(Config.get_value(key))))
	else:
		(row[0] as CheckBox).set_pressed_no_signal(bool(Config.get_value(key)))


func _choice_row(text: String, key: String, values: Array, names: Array, hint := "") -> void:
	var pick := OptionButton.new()
	for i in names.size():
		pick.add_item(String(names[i]), i)
	pick.selected = maxi(0, values.find(Config.get_value(key)))
	pick.custom_minimum_size = Vector2(220, 32)
	pick.item_selected.connect(func(i: int) -> void: _store(key, values[i]))
	_shown[key] = [pick, values]
	_put(UiKit.row(UiKit.label(text, 16), pick), hint)


func _store(key: String, value: Variant) -> void:
	Config.set_value(key, value)
	Config.save()
	Config.apply_audio()
	if key == "music_volume":
		Sfx.set_music_volume(float(value))
	if key in ["music_song", "music_loop", "music_shuffle"]:
		Sfx.apply_music_settings()
	if key == "sfx_volume" or key == "master_volume":
		preview_sound()
	if key in ["window_mode", "vsync", "max_fps", "render_scale"]:
		Config.apply_display()
	if key == "prompt_icons":
		Inputs.apply_prompt_setting()
	changed.emit()


func preview_sound() -> void:
	## A short chime while an effects slider moves, so you hear the new level
	## (at most a few a second while dragging).
	var now := Time.get_ticks_msec()
	if now - _preview_t > 180:
		_preview_t = now
		Sfx.play("discovery_chime", -4.0, 1.2, 0.0)


func _begin_rebind(action: String, button: Button) -> void:
	_refresh_bindings()   # (another key was waiting? it shows what it has again)
	_waiting_action = action
	_waiting_button = button
	button.text = "press a key..."
	_notice.text = ""


func waiting_for_key() -> bool:
	return _waiting_action != "" or _seq_i >= 0


# ---------------------------------------------------------------- remap all

func start_remap_all(pad: bool) -> void:
	## Every key (or controller button) in turn: the overlay says which action
	## is being mapped and what it is on now, its button in the list lights
	## up; press the new key / button. Skip keeps it, Exit stops (already
	## mapped ones stay), Reset to default puts the whole set back.
	_seq_pad = pad
	_seq.clear()
	if pad:
		for a: String in Inputs.PAD_REMAP:
			_seq.append(a)
	else:
		for group: Array in KEY_GROUPS:
			for a: String in (group[1] as Array):
				if Inputs.KEYS.has(a) and not _seq.has(a):
					_seq.append(a)
		for a: String in Inputs.KEYS:
			if not _seq.has(a):
				_seq.append(a)
	_waiting_action = ""
	_pad_down = -1
	_axis_armed = true
	_build_seq_overlay()
	_seq_i = 0
	_seq_show("")


func _build_seq_overlay() -> void:
	if _seq_layer != null:
		_seq_layer.visible = true
		return
	_seq_layer = CanvasLayer.new()
	_seq_layer.layer = 90
	add_child(_seq_layer)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.paper("card", 26, 22))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 24
	p.custom_minimum_size = Vector2(620, 0)
	_seq_layer.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	_seq_title = UiKit.label("", 17, UiKit.AMBER)
	_seq_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_seq_title)
	_seq_text = UiKit.label("", 24, UiKit.INK)
	_seq_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seq_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_seq_text)
	_seq_note = UiKit.label("", 15, UiKit.INK_MUTED)
	_seq_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seq_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_seq_note)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for pair: Array in [["Skip", _seq_skip], ["Reset to default", _seq_reset], ["Exit", _seq_exit]]:
		var b := UiKit.button(String(pair[0]), pair[1], Vector2(160, 40))
		b.focus_mode = Control.FOCUS_NONE   # (a controller's buttons are being listened to, not pressing these)
		h.add_child(b)


func _seq_show(note: String) -> void:
	_refresh_bindings()
	if _seq_i < 0 or _seq_i >= _seq.size():
		return
	var action: String = _seq[_seq_i]
	var label := String(Inputs.PAD_LABELS.get(action, Inputs.KEYS.get(action, [0, action])[1])) if _seq_pad else String(Inputs.KEYS[action][1])
	var now := Inputs.pad_name(action) if _seq_pad else Inputs.key_label(Inputs.key_of(action))
	_seq_title.text = "REMAP ALL %s   -   %d of %d" % ["CONTROLLER BUTTONS" if _seq_pad else "KEYS", _seq_i + 1, _seq.size()]
	_seq_text.text = "%s\nnow on:  %s" % [label, now]
	var how := "Press the new button or trigger.  Hold any button %d s to exit." % int(HOLD_TO_EXIT) if _seq_pad \
		else "Press the new key.  Skip keeps this one; Exit%s stops here (what you've mapped stays)." % ("" if action == "pause" else " (or Esc)")
	_seq_note.text = (note + "\n" if note != "" else "") + how
	var b: Button = (_pad_buttons if _seq_pad else _key_buttons).get(action)
	if b != null:
		b.modulate = Color(1.0, 0.82, 0.25)
		b.text = "> %s <" % now
		var sc := Inputs.scroll_near(b)
		if sc is ScrollContainer:
			(sc as ScrollContainer).ensure_control_visible(b)


func _refresh_bindings() -> void:
	for a: String in _key_buttons:
		var b: Button = _key_buttons[a]
		b.modulate = Color.WHITE
		b.text = Inputs.key_label(Inputs.key_of(a))
	for a: String in _pad_buttons:
		var b: Button = _pad_buttons[a]
		b.modulate = Color.WHITE
		b.text = Inputs.pad_name(a)


func _seq_assigned(swapped: String, what: String) -> void:
	_seq_i += 1
	changed.emit()
	if _seq_i >= _seq.size():
		_seq_end("All done: every %s is set." % ("button" if _seq_pad else "key"))
		return
	_seq_show(("%s - swapped with \"%s\"" % [what, swapped]) if swapped != "" else "")


func _seq_skip() -> void:
	if _seq_i < 0:
		return
	_seq_assigned("", "")


func _seq_reset() -> void:
	_reset(_seq_pad)
	_seq_i = 0
	_seq_show("Everything is back to the defaults; carry on from the start, or Exit.")


func _seq_exit() -> void:
	_seq_end("Stopped: what you mapped is kept.")


func _seq_end(msg: String) -> void:
	_seq_i = -1
	_pad_down = -1
	if _seq_layer != null:
		_seq_layer.visible = false
	_refresh_bindings()
	if _notice != null:
		_notice.text = msg
	changed.emit()


func _reset(pad: bool) -> void:
	if pad:
		Inputs.reset_pad()
	else:
		Inputs.reset_keys()
	_refresh_bindings()
	if _notice != null and _seq_i < 0:
		_notice.text = "Controller buttons back to the defaults." if pad else "Keys back to the defaults."
	changed.emit()


func _process(_delta: float) -> void:
	# (remapping a controller: a button held long enough means "exit")
	if _seq_i >= 0 and _seq_pad and _pad_down >= 0 and Time.get_ticks_msec() / 1000.0 - _pad_down_t >= HOLD_TO_EXIT:
		_pad_down = -1
		_seq_exit()


func _seq_input(event: InputEvent) -> void:
	if Inputs.is_pull(event):
		get_viewport().set_input_as_handled()   # (the trigger's own motion maps it, below)
		return
	if _seq_pad:
		if event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
			var jb := event as InputEventJoypadButton
			if jb.pressed:
				_pad_down = jb.button_index
				_pad_down_t = Time.get_ticks_msec() / 1000.0
			elif _pad_down == jb.button_index:
				_pad_down = -1
				var swapped := Inputs.rebind_pad(_seq[_seq_i], ["b", jb.button_index])
				_seq_assigned(swapped, Inputs.button_name(jb.button_index))
		elif event is InputEventJoypadMotion:
			var jm := event as InputEventJoypadMotion
			if jm.axis != JOY_AXIS_TRIGGER_LEFT and jm.axis != JOY_AXIS_TRIGGER_RIGHT:
				return   # (sticks stay as they are)
			get_viewport().set_input_as_handled()
			if jm.axis_value < 0.2:
				Inputs.end_pull(jm)
				_axis_armed = true
			elif jm.axis_value > 0.6 and _axis_armed:
				_axis_armed = false
				Inputs.note_pull(event as InputEventJoypadMotion)   # (this pull is spent: it doesn't press what it was just given)
				var spec := ["a", jm.axis, 1]
				var swapped := Inputs.rebind_pad(_seq[_seq_i], spec)
				_seq_assigned(swapped, Inputs.pad_name(_seq[_seq_i]))
		elif event is InputEventKey:
			get_viewport().set_input_as_handled()   # (keys don't map controller buttons)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE and _seq[_seq_i] != "pause":
			_seq_exit()   # (the buttons here take no focus: without a mouse this is the way out)
			return
		if key == KEY_F11 and not OS.has_feature("web"):
			_seq_show("F11 always switches the window: pick another key")
			return
		var swapped := Inputs.rebind_swap(_seq[_seq_i], key)
		_seq_assigned(swapped, Inputs.key_label(key))


func _input(event: InputEvent) -> void:
	if _seq_i >= 0:
		_seq_input(event)
		return
	if _waiting_action != "" and event is InputEventJoypadButton and event.is_pressed():
		# a gamepad can't type a key: any button cancels the rebind
		get_viewport().set_input_as_handled()
		_waiting_action = ""
		_refresh_bindings()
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
			_notice.text = "%s is already used by \"%s\"" % [Inputs.key_label(key), clash]
	_refresh_bindings()
	changed.emit()
