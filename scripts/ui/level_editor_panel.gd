class_name LevelEditorPanel
## The level editor's card (F8, or Esc > Level editor; Free Build only). Left:
## the map (its name, saving, your maps). Right: the pieces for the Sandbox
## Stamp, whose gizmos you build, the whole-map tools, and a test match.
## The rules are LevelEditor's; this only asks.

const PIECES := [["sb_base_blue", "Blue base"], ["sb_base_red", "Red base"], ["sb_spawn_blue", "Blue spawn"], ["sb_spawn_red", "Red spawn"]]
const MODES := [["race", "Cheese Race"], ["scrap", "Scrap Race"], [CaptureSystem.MODE, "Capture the Cheese"], ["menagerie", "Menagerie"]]

static var _mode := "race"


static func fill(v: VBoxContainer, hud: Hud) -> void:
	hud._dialog_header(v, "Level editor", Inputs.key_name("level_editor"))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for c: VBoxContainer in [left, right]:
		c.add_theme_constant_override("separation", 10)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = 1.0
		cols.add_child(c)
	_map_card(left, hud)
	_pieces(right, hud)
	_whole_map(right, hud)
	_try(right, hud)


static func _card(col: VBoxContainer, title: String, grow := false) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 14, 10))
	if grow:
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(card)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	card.add_child(inner)
	inner.add_child(UiKit.heading(title, 19))
	return inner


static func _row(box: VBoxContainer) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	return h


static func _done(hud: Hud, why: String, said: String) -> void:
	hud._say_note(why if why != "" else said)


# ---------------------------------------------------------------- your maps

static func _map_card(col: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var box := _card(col, "Your maps", true)
	if m.replica:
		box.add_child(UiKit.wrapped("The host's game holds the map: they save and open maps. You can place everything on the right.", 15, UiKit.INK_MUTED))
		return
	var h := _row(box)
	var edit := LineEdit.new()
	edit.name = "MapName"
	edit.placeholder_text = "Name this map"
	edit.max_length = LevelEditor.NAME_MAX
	edit.text = hud.map_name
	edit.custom_minimum_size = Vector2(0, 40)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(edit)
	var save := UiKit.button("Save", func() -> void: pass, Vector2(110, 40))
	save.name = "SaveMap"
	var go := func() -> void: _save(hud, edit, save)
	save.pressed.connect(go)
	edit.text_submitted.connect(func(_t: String) -> void: go.call())
	edit.text_changed.connect(func(_t: String) -> void: save.text = "Save")
	h.add_child(save)
	var sc := UiKit.scroll(200)
	(sc[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sc[0])
	var list: VBoxContainer = sc[1]
	list.name = "MapList"
	var maps := VoxelWorld.list_maps()
	if maps.is_empty():
		list.add_child(UiKit.wrapped("Nothing saved yet. Saved maps show up here and under My Maps when you set up a game.", 15, UiKit.INK_MUTED))
	for path in maps:
		var title := path.get_file().get_basename()
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		var l := UiKit.label(title, 16)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.tooltip_text = title
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(l)
		var open := _offline(UiKit.button("Open", func() -> void:
			var why := LevelEditor.open(m, path)
			if why == "":
				hud.map_name = title
			hud.close_dialog()
			_done(hud, why, "Opened %s." % title), Vector2(84, 34)), m)
		r.add_child(open)
		var del := UiKit.sticker(UiKit.button("Delete", func() -> void: pass, Vector2(92, 34)), 15)
		del.pressed.connect(func() -> void:
			if del.text != "Sure?":   # (asks once: a deleted map is gone)
				del.text = "Sure?"
				return
			var err := DirAccess.remove_absolute(path)
			_done(hud, "" if err == OK else "Couldn't delete %s" % title, "Deleted %s." % title)
			hud.open_dialog("editor"))
		r.add_child(del)
		list.add_child(r)
	var flat := _offline(UiKit.button("New flat map", func() -> void:
		var why := LevelEditor.new_flat(m)
		if why == "":
			hud.map_name = ""
		hud.close_dialog()
		_done(hud, why, "A new flat map. Undo brings the last one back."), Vector2(180, 38)), m)
	flat.name = "NewFlat"
	flat.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(flat)


static func _save(hud: Hud, edit: LineEdit, save: Button) -> void:
	var title := LevelEditor.clean_name(edit.text)
	if title == "":
		save.text = "Name it"
		edit.grab_focus()
		return
	var path := LevelEditor.path_of(title)
	if title != hud.map_name and FileAccess.file_exists(path) and save.text != "Replace?":
		save.text = "Replace?"   # (another map has that name: asks once)
		return
	var ok := hud.m.world.save_to(path, hud.m.save_extra())
	if ok:
		hud.map_name = title
		hud.open_dialog("editor")
	_done(hud, "" if ok else "Couldn't save the map (see the log)", "Saved %s. %s saves it again." % [title, Inputs.key_name("save_map")])


static func _offline(b: Button, m: Match) -> Button:
	if m.networked:
		b.disabled = true
		b.tooltip_text = LevelEditor.OFFLINE_ONLY
	return b


# ---------------------------------------------------------------- pieces

static func _pieces(col: VBoxContainer, hud: Hud) -> void:
	var box := _card(col, "Place")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for e: Array in PIECES:
		var id := String(e[0])
		var b := Icons.on_button(UiKit.button(String(e[1]), func() -> void:
			hud.close_dialog()
			hud._buy(id)
			hud._say_note("%s on your Sandbox Stamp: %s places it." % [e[1], Inputs.key_name("place")]), Vector2(218, 40)), id)
		b.name = id
		b.tooltip_text = ClassDefs.describe(id)
		grid.add_child(b)
	for e: Array in [["gizmos", "Gizmos...", "spring"], ["sandbox", "Blocks and props...", "sandbox"]]:
		var page := String(e[0])
		grid.add_child(Icons.on_button(UiKit.deeper(UiKit.button(String(e[1]), func() -> void:
			hud.shop_page = page
			hud.open_dialog("workshop"), Vector2(218, 40))), String(e[2])))
	if hud.m.replica:
		return
	var h := _row(box)
	var l := UiKit.label("Build gizmos for")
	l.tooltip_text = "Whose traps, gates and gizmos you build. Your printers stay when you swap, so each team can have a pair."
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	var group := ButtonGroup.new()
	for t in 2:
		var b := UiKit.button(Match.TEAM_NAMES[t], func() -> void: LevelEditor.build_as(hud.m, hud.rat, t), Vector2(96, 36))
		b.name = "As" + String(Match.TEAM_NAMES[t])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = hud.rat.team == t
		h.add_child(b)


# ---------------------------------------------------------------- the whole map

static func _whole_map(col: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	if m.replica:
		return
	var box := _card(col, "Whole map", true)
	var h := _row(box)
	var mir := _offline(UiKit.button("Copy Blue's half to Red", func() -> void:
		var why := LevelEditor.mirror(m)
		hud.close_dialog()
		_done(hud, why, "Red's half is now Blue's, turned round. Undo takes it back."), Vector2(218, 38)), m)
	mir.name = "Mirror"
	if not m.networked:
		mir.tooltip_text = "Everything on the west half replaces the east half, turned round, with the colours swapped"
	h.add_child(mir)
	var un := _offline(UiKit.button("Undo", func() -> void:
		var what := LevelEditor.undo_what
		var why := LevelEditor.undo(m)
		hud.close_dialog()
		_done(hud, why, "Back to before: %s. Undo again to redo it." % what), Vector2(218, 38)), m)
	un.name = "Undo"
	un.text = "Undo %s" % LevelEditor.undo_what if LevelEditor.undo_what != "" and not m.networked else "Undo"
	if LevelEditor.undo_what == "":
		un.disabled = true
	if un.tooltip_text == "":
		un.tooltip_text = "Bases, mirroring, opened and new maps. Blocks placed since then go too; Undo again brings them back."
	h.add_child(un)
	var h2 := _row(box)
	var lines := VBoxContainer.new()
	lines.name = "CheckLines"
	lines.add_theme_constant_override("separation", 1)
	var chk := UiKit.button("Check map", func() -> void:
		for c in lines.get_children():
			c.queue_free()
		for e: Array in LevelEditor.check(m):
			lines.add_child(UiKit.wrapped(("" if e[0] else "!  ") + String(e[1]), 14, UiKit.INK if e[0] else UiKit.team_ink(1))), Vector2(218, 38))
	chk.name = "CheckMap"
	h2.add_child(chk)
	var clr := UiKit.button("Clear spawns", func() -> void:
		hud._say_note("%d spawn points removed: rats start in their bases." % LevelEditor.clear_spawns(m)), Vector2(218, 38))
	h2.add_child(clr)
	box.add_child(lines)


static func _try(col: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	if m.networked:
		return
	var box := _card(col, "Try it")
	var h := _row(box)
	var pick := OptionButton.new()
	pick.name = "TestMode"
	pick.custom_minimum_size = Vector2(218, 42)
	for e: Array in MODES:
		pick.add_item(String(e[1]))
		if e[0] == _mode:
			pick.selected = pick.item_count - 1
	pick.item_selected.connect(func(i: int) -> void: _mode = String(MODES[i][0]))
	h.add_child(pick)
	var b := UiKit.primary(UiKit.deeper(UiKit.button("Play vs bots", func() -> void:
		var s := LevelEditor.test_settings(m, hud.rat, hud.map_name, _mode)
		if s.is_empty():
			_done(hud, "Couldn't save the map for a test (see the log)", "")
			return
		hud.play_requested.emit(s), Vector2(218, 42))), 19)
	b.name = "PlayTest"
	b.tooltip_text = "2 vs 2 on this map as it is now. Esc brings you back here."
	h.add_child(b)
