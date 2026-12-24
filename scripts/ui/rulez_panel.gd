class_name RulezPanel
extends Control
## The Rulez screen: a manila folder with five tabbed pages (Presets, Gizmos &
## Economy, Movement & Physics, World & Cheese, Extras) over everything else.
## It edits one Rulez dictionary (`rulez`, every rule) and hands it back with
## `closed` when the player is done. Game Setup opens it from its Rulez
## button; the game's owner can open it in the lobby (pause menu) and while a
## match runs (the admin panel), where `live` tags the rules that wait for
## the next match.
##
## Every row is built from Rulez.DEFS, so a new rule needs nothing here: a
## tick, a strip of choices, or a slider between the ends in
## Config.RULEZ_RANGE (with - and + to step it).
## Mouse and keyboard, or a controller: LB / RB (Q / E) switch tabs, the stick
## or D-pad moves between rows and along a row's choices or slider, A picks,
## X (R) resets to Standard, B (Esc) is Done.

signal closed(rulez: Dictionary)

const WIDTH := 1060.0
const HEIGHT := 664.0
const BODY_H := 404.0

var rulez: Dictionary = Rulez.defaults()
var mode := "race"                 # the setup page's mode (what "standard" starting scrap is)
var live := false                  # opened while a match runs: start-only rules are tagged NEXT MATCH
var presets_dir := Rulez.DIR       # (tests point this somewhere else)
var tab := "presets"
var _tabs: Dictionary = {}         # tab id -> its button
var _body: VBoxContainer
var _scroll: ScrollContainer   # the page inside the folder (long pages scroll)
var _badge: Label
var _picked := "official:standard" # Presets tab: the row looked at ("official:<id>" or "custom:<name>")
var _customs: Array[Dictionary] = []
var _saving := false               # Presets tab: the name / note form is open
var _name_edit: LineEdit
var _note_edit: LineEdit
var _note: Label                   # Presets tab: what just happened ("Saved", why not)
var _note_text := ""
var _confirm := ""                 # the preset name waiting for a second press to overwrite / delete ("del:<name>")


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rulez = Rulez.clean(rulez)
	_customs = Rulez.load_presets(presets_dir)
	_picked = _row_of(Rulez.preset_name(rulez, _customs))
	var v := UiKit.center_panel(self, WIDTH, HEIGHT)
	v.add_theme_constant_override("separation", 6)
	# the label on the folder, and the sticky note that says what is in it
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var title := UiKit.heading("Rulez", 30)
	head.add_child(title)
	var about := UiKit.label("Changes count when you press Done. Rules tagged NEXT MATCH wait for the next one." if live
		else "The rules of the match. Everyone who joins plays by them.", 15, UiKit.INK_MUTED)
	about.name = "About"
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(about)
	var note := PanelContainer.new()
	note.name = "Badge"
	note.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 14, 5))
	note.rotation_degrees = -1.5
	_badge = UiKit.heading("", 17)
	note.add_child(_badge)
	head.add_child(note)
	v.add_child(head)
	# staggered coloured tabs over the pages
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	var i := 0
	for t: String in Rulez.TABS:
		var b := UiKit.tab_button(UiKit.button(String(Rulez.TAB_NAMES[t]), show_tab.bind(t), Vector2(196, 40)), String(UiKit.TAB_COLORS[i % UiKit.TAB_COLORS.size()]))
		b.add_theme_font_size_override("font_size", 16)
		b.toggle_mode = true
		b.name = "Tab_" + t
		_tabs[t] = b
		tabs.add_child(b)
		i += 1
	v.add_child(tabs)
	var folder := PanelContainer.new()
	folder.name = "Folder"
	folder.add_theme_stylebox_override("panel", UiKit.paper("manila", 16, 12))
	folder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(folder)
	var sc := UiKit.scroll(BODY_H)
	_scroll = sc[0]
	_body = sc[1]
	_body.add_theme_constant_override("separation", 6)
	folder.add_child(sc[0])
	# along the bottom: how to get about, Reset and Done
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	var hint := UiKit.label(_hint_text(), 14, UiKit.INK_MUTED)
	hint.name = "Hint"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	var reset := UiKit.button("Reset to Standard", reset_to_standard, Vector2(210, 44))
	reset.name = "Reset"
	foot.add_child(reset)
	var done := UiKit.primary(UiKit.button("Done", close, Vector2(180, 46)), 22)
	done.name = "Done"
	foot.add_child(done)
	v.add_child(foot)
	show_tab(tab)


func _hint_text() -> String:
	if Inputs.using_pad:
		return "%s / %s switch tabs   -   %s reset   -   %s done" % [Inputs.button_name(JOY_BUTTON_LEFT_SHOULDER),
			Inputs.button_name(JOY_BUTTON_RIGHT_SHOULDER), Inputs.button_name(JOY_BUTTON_X), Inputs.button_name(JOY_BUTTON_B)]
	return "Q / E switch tabs   -   R reset   -   Esc done"


func close() -> void:
	closed.emit(Rulez.clean(rulez))
	queue_free()


func reset_to_standard() -> void:
	rulez = Rulez.defaults()
	_picked = "official:standard"
	_say("Back to Standard Burrow.")
	show_tab(tab)


func _say(text: String) -> void:
	_note_text = text
	if _note != null and is_instance_valid(_note):
		_note.text = text


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return f is LineEdit


func _input(event: InputEvent) -> void:
	if not visible or is_queued_for_deletion():
		return
	var step := 0
	var reset := false
	if Inputs.is_trigger_motion(event):
		return   # (its pull comes as one press)
	var jb := event as InputEventJoypadButton
	var key := event as InputEventKey
	if jb != null and jb.pressed:
		if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
		elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
		elif jb.button_index == JOY_BUTTON_X:
			reset = true
	elif key != null and key.pressed and not key.echo and not _typing():
		if key.keycode == KEY_Q or key.keycode == KEY_PAGEUP:
			step = -1
		elif key.keycode == KEY_E or key.keycode == KEY_PAGEDOWN:
			step = 1
		elif key.keycode == KEY_R:
			reset = true
	if step != 0:
		get_viewport().set_input_as_handled()
		var at := Rulez.TABS.find(tab)
		show_tab(String(Rulez.TABS[posmod(at + step, Rulez.TABS.size())]))
	elif reset:
		get_viewport().set_input_as_handled()
		reset_to_standard()
	elif event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		if _saving:
			_saving = false
			show_tab("presets")
		else:
			close()
	elif UiKit.is_pad_nav(event) and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()
		(_tabs[tab] as Button).grab_focus()


# ------------------------------------------------------------------- pages

func show_tab(t: String) -> void:
	tab = t if Rulez.TABS.has(t) else "presets"
	for id: String in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == tab)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_note = null
	if tab == "presets":
		_presets_page()
	else:
		for id: String in Rulez.ids(tab):
			_body.add_child(_rule_row(id))
	_refresh_badge()
	if is_inside_tree():
		(_tabs[tab] as Button).grab_focus()


func _refresh_badge() -> void:
	if _badge != null:
		_badge.text = Rulez.badge(rulez, _customs)


func set_rule(id: String, value: Variant) -> void:
	## One rule changed on a page. The cheese pair is kept honest (there is
	## always some cheese to win with), which can move the other tick.
	var checked: Variant = Rulez.valid(id, value)
	if checked == null:
		return
	rulez[id] = checked
	if id == "map_cheese" and not bool(checked):
		rulez["moon_cheese"] = true
	elif id == "moon_cheese" and not bool(checked):
		rulez["map_cheese"] = true
	_refresh_badge()
	if id == "map_cheese" or id == "moon_cheese":
		var keep := id
		show_tab(tab)
		var again := _body.find_child("Rule_" + keep, true, false)
		if again != null:
			UiKit.focus_first(again)


func _rule_row(id: String) -> Control:
	## A rule on its page: its name and what it does on the left, its control
	## (a tick, a strip of choices, or a slider) on the right.
	var d := Rulez.def(id)
	var card := PanelContainer.new()
	card.name = "Rule_" + id
	card.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 12, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.add_child(UiKit.heading(String(d["name"]), 17))
	if live and String(d.get("when", "")) == "start":
		# (a running match keeps what it started with)
		var chip := PanelContainer.new()
		chip.name = "NextMatch"
		chip.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 8, 1))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.add_child(UiKit.label("NEXT MATCH", 12))
		name_row.add_child(chip)
	words.add_child(name_row)
	var blurb := UiKit.wrapped(String(d["blurb"]), 13, UiKit.INK_MUTED)
	blurb.custom_minimum_size = Vector2(300, 0)
	words.add_child(blurb)
	row.add_child(words)
	match String(d["kind"]):
		"bool":
			var tick := CheckBox.new()
			tick.name = "Pick"
			tick.text = "On" if bool(rulez[id]) else "Off"
			tick.button_pressed = bool(rulez[id])
			tick.custom_minimum_size = Vector2(90, 36)
			tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tick.toggled.connect(func(on: bool) -> void:
				tick.text = "On" if on else "Off"
				set_rule(id, on))
			row.add_child(tick)
		"range":
			var sp := Rulez.span(id)
			var step := float(sp[2])
			var value := UiKit.label("", 16)
			value.name = "Value"
			value.custom_minimum_size = Vector2(150, 0)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var slide := UiKit.slider(float(sp[0]), float(sp[1]), step, float(rulez[id]), func(n: float) -> void:
				set_rule(id, n)
				value.text = _range_text(id, rulez[id]))
			slide.name = "Pick"
			slide.custom_minimum_size = Vector2(250, 28)
			slide.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			value.text = _range_text(id, rulez[id])
			row.add_child(value)
			# - and + step it once (a mouse's fine control; a controller steps the slider itself)
			for dir: int in [-1, 1]:
				var nudge := UiKit.button("-" if dir < 0 else "+", func() -> void: slide.value += step * dir, Vector2(34, 32))
				nudge.name = "Less" if dir < 0 else "More"
				nudge.focus_mode = Control.FOCUS_NONE
				nudge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				if dir > 0:
					row.add_child(slide)
				row.add_child(nudge)
		_:
			var strip := HBoxContainer.new()
			strip.name = "Pick"
			strip.add_theme_constant_override("separation", 4)
			strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var group := ButtonGroup.new()
			for o: Array in d["opts"]:
				var value: Variant = o[0]
				var b := UiKit.button(String(o[1]), func() -> void: set_rule(id, value), Vector2(0, 36))
				b.add_theme_font_size_override("font_size", 14)
				b.toggle_mode = true
				b.button_group = group
				b.set_pressed_no_signal(rulez[id] == value)
				b.set_meta("value", value)
				strip.add_child(b)
			row.add_child(strip)
	return card


func _range_text(id: String, n: Variant) -> String:
	## A slider's value as the row shows it: "1.5x", "45 s", "Off", and
	## "(standard)" on the usual one.
	var usual := Rulez.eq(n, Rulez.def(id)["def"])
	if id == "start_scrap" and usual:
		return "%d (standard)" % Config.start_scrap_default(mode)   # (the Menagerie's standard is its own)
	return Rulez.number_text(id, n) + (" (standard)" if usual else "")


# ----------------------------------------------------------------- presets

func _row_of(preset: String) -> String:
	for p: Dictionary in Rulez.OFFICIAL:
		if String(p["name"]) == preset:
			return "official:" + String(p["id"])
	for p: Dictionary in _customs:
		if String(p["name"]) == preset:
			return "custom:" + preset
	return _picked


func _preset(row: String) -> Dictionary:
	if row.begins_with("official:"):
		return Rulez.official(row.substr(9))
	for p: Dictionary in _customs:
		if "custom:" + String(p["name"]) == row:
			return p
	return {}


func _presets_page() -> void:
	if _preset(_picked).is_empty():
		_picked = "official:standard"
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# the list: official ones, then the player's own
	var list := VBoxContainer.new()
	list.name = "List"
	list.add_theme_constant_override("separation", 4)
	list.custom_minimum_size = Vector2(330, 0)
	split.add_child(list)
	list.add_child(UiKit.caption("OFFICIAL PRESETS"))
	var group := ButtonGroup.new()
	for p: Dictionary in Rulez.OFFICIAL:
		list.add_child(_preset_button("official:" + String(p["id"]), String(p["name"]), group))
	list.add_child(UiKit.caption("YOUR PRESETS" if not _customs.is_empty() else "YOUR PRESETS  (none saved yet)"))
	for p: Dictionary in _customs:
		list.add_child(_preset_button("custom:" + String(p["name"]), String(p["name"]), group))
	# the one looked at: what it is and what it changes
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 16, 12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var p := _preset(_picked)
	var custom := _picked.begins_with("custom:")
	v.add_child(UiKit.heading(String(p["name"]), 22))
	var blurb := String(p.get("description", ""))
	v.add_child(UiKit.wrapped(blurb if blurb != "" else ("Your own preset." if custom else ""), 15, UiKit.INK_MUTED))
	v.add_child(UiKit.divider())
	var lines := Rulez.changes(Rulez.clean(p["overrides"]))
	var preview := UiKit.wrapped("Every rule at its usual setting." if lines.is_empty() else "- " + "\n- ".join(lines), 15)
	preview.name = "Preview"
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(preview)
	_note = UiKit.wrapped(_note_text, 14, UiKit.AMBER)
	_note.name = "Note"
	_note.custom_minimum_size = Vector2(0, 20)
	v.add_child(_note)
	if _saving:
		v.add_child(_save_form())
		return
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	var apply := UiKit.stamp(UiKit.button("Apply Preset", apply_preset.bind(_picked), Vector2(170, 44)), 18)
	apply.name = "Apply"
	acts.add_child(apply)
	var save := UiKit.deeper(UiKit.button("Save Current as Preset...", func() -> void:
		_saving = true
		_confirm = ""
		show_tab("presets")
		if _name_edit != null:
			_name_edit.grab_focus(), Vector2(250, 44)))
	save.name = "Save"
	acts.add_child(save)
	if custom:
		var del := UiKit.sticker(UiKit.button("Delete?" if _confirm == "del:" + String(p["name"]) else "Delete", delete_preset.bind(String(p["name"])), Vector2(120, 44)), 16)
		del.name = "Delete"
		acts.add_child(del)
	v.add_child(acts)


func _preset_button(row: String, text: String, group: ButtonGroup) -> Button:
	var b := UiKit.button(text, func() -> void:
		_picked = row
		_confirm = ""
		_say("")
		show_tab("presets")
		var again := _body.find_child("Preset_" + row.validate_node_name(), true, false) as Button
		if again != null:
			again.grab_focus(), Vector2(320, 38))
	b.name = "Preset_" + row.validate_node_name()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.toggle_mode = true
	b.button_group = group
	b.set_pressed_no_signal(row == _picked)
	return b


func _save_form() -> Control:
	var form := VBoxContainer.new()
	form.name = "SaveForm"
	form.add_theme_constant_override("separation", 6)
	_name_edit = LineEdit.new()
	_name_edit.name = "Name"
	_name_edit.placeholder_text = "Preset name"
	_name_edit.max_length = Rulez.NAME_MAX
	_name_edit.custom_minimum_size = Vector2(0, 36)
	_note_edit = LineEdit.new()
	_note_edit.name = "NoteEdit"
	_note_edit.placeholder_text = "A short note (optional)"
	_note_edit.max_length = Rulez.NOTE_MAX
	_note_edit.custom_minimum_size = Vector2(0, 36)
	form.add_child(_name_edit)
	form.add_child(_note_edit)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	var ok := UiKit.stamp(UiKit.button("Save", func() -> void: save_preset(_name_edit.text, _note_edit.text), Vector2(150, 42)), 18)
	ok.name = "SaveOk"
	acts.add_child(ok)
	acts.add_child(UiKit.button("Cancel", func() -> void:
		_saving = false
		_confirm = ""
		show_tab("presets"), Vector2(130, 42)))
	form.add_child(acts)
	_name_edit.text_submitted.connect(func(_t: String) -> void: save_preset(_name_edit.text, _note_edit.text))
	return form


func apply_preset(row: String) -> void:
	var p := _preset(row)
	if p.is_empty():
		return
	rulez = Rulez.clean(p["overrides"])
	_picked = row
	_say("%s applied." % String(p["name"]))
	_refresh_badge()


func save_preset(preset: String, note: String) -> String:
	## Save the rules as they stand under `preset`. A name already taken asks
	## once more ("Overwrite?") before it replaces the file. Returns what the
	## note says.
	var clean_name := Rulez.tidy_name(preset).left(Rulez.NAME_MAX)
	if clean_name != "" and not Rulez.is_official_name(clean_name) and Rulez.preset_exists(clean_name, presets_dir) and _confirm != clean_name:
		_confirm = clean_name
		_say("\"%s\" is already saved. Save again to replace it." % clean_name)
		return _note_text
	_confirm = ""
	var why := Rulez.save_preset(clean_name, note, rulez, presets_dir)
	if why != "":
		_say(why)
		return why
	_customs = Rulez.load_presets(presets_dir)
	_saving = false
	_picked = "custom:" + clean_name
	_note_text = "Saved \"%s\"." % clean_name
	if _body != null:
		show_tab("presets")
	return _note_text


func delete_preset(preset: String) -> void:
	## A saved preset goes on the second press (official ones never do).
	if _confirm != "del:" + preset:
		_confirm = "del:" + preset
		_say("Delete \"%s\"? Press Delete again." % preset)
		show_tab("presets")
		var again := _body.find_child("Delete", true, false) as Button
		if again != null:
			again.grab_focus()
		return
	_confirm = ""
	Rulez.delete_preset(preset, presets_dir)
	_customs = Rulez.load_presets(presets_dir)
	_picked = "official:standard"
	_note_text = "Deleted \"%s\"." % preset
	show_tab("presets")
