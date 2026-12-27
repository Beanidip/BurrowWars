class_name HelpView
## How to Play as topics: a list down the left (an icon and a name each), the
## picked topic on the right in a calm reading pane. Built from MainMenu.HELP,
## whose paragraphs each start with their name in capitals ("DIG  Hold..."), one fact a line.

const ICONS := {"GOAL": "cheese", "MAPS": "map", "DIG": "pickaxe", "CHEESE": "cheese", "SPRINT": "highway",
	"BONK": "shield", "GROUND SLAM": "dirt", "SCRAP": "scrap", "COLOUR": "paint",
	"RAIDS": "raid", "GATES": "gate", "CLASSES": "helmet", "GIZMOS": "spring", "CHEESE EXPRESS": "conveyor", "MOON CHEESE": "moon", "TRAPS": "trap", "LAVA": "drop", "CONTROLS": "book", "CHISEL": "chisel", "PANTOGRAPH": "pantograph",
	"MOBILE TNT": "dynamite", "SIEGE": "cannon", "CONTROLLER": "pad"}


static func topics() -> Array:
	## [[name, text], ...] in the help's own order, plus the controller layout.
	var out: Array = []
	for part: String in MainMenu.HELP.split("\n\n", false):
		var cut := part.find("  ")
		if cut < 0:
			out.append(["MORE", part.strip_edges()])
			continue
		out.append([part.substr(0, cut).strip_edges(), part.substr(cut).strip_edges()])
	var pad: Array = ["CONTROLLER", Inputs.pad_help().trim_prefix("CONTROLLER").strip_edges()]
	if Inputs.using_pad:
		out.push_front(pad)
	else:
		out.append(pad)
	return out


static func icon_for(name: String) -> String:
	var key := name.get_slice(" (", 0)
	return String(ICONS.get(key, "book"))


static func _fill(box: VBoxContainer, text: String) -> void:
	## One row a line, each with a dot in front.
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for line: String in text.split("\n", false):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(UiKit.heading("-", 18, UiKit.INK_MUTED))
		var l := UiKit.wrapped(line, 18, UiKit.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		box.add_child(row)


static func build(height := 420.0) -> Control:
	var list := topics()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, height)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# the topics
	var sc := UiKit.scroll(height)
	(sc[0] as Control).custom_minimum_size = Vector2(230, height)
	(sc[0] as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var nav: VBoxContainer = sc[1]
	nav.add_theme_constant_override("separation", 5)
	row.add_child(sc[0])
	# the reading pane
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UiKit.sheet(18))
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pane)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	pane.add_child(body)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var pic := Icons.rect("", 48)
	head.add_child(pic)
	var title := UiKit.heading("", 26)
	head.add_child(title)
	body.add_child(head)
	body.add_child(HSeparator.new())
	# (the text scrolls inside the pane: a long topic must not make the page
	# taller, or it pushes the Back button off the fixed-size board)
	var reader: ScrollContainer = UiKit.scroll(0)[0]
	reader.name = "HelpText"
	reader.add_to_group(Inputs.READER_GROUP)
	body.add_child(reader)
	var gap := MarginContainer.new()   # (keeps the words clear of the scroll bar)
	gap.add_theme_constant_override("margin_right", 10)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 14)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ways := ScoreWays.list({}, 18)   # (the Goal topic: the five ways to score)
	words.add_child(ways)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 9)
	words.add_child(lines)
	gap.add_child(words)
	reader.get_child(0).add_child(gap)
	var buttons: Array[Button] = []
	var show := func(i: int) -> void:
		Icons.put(pic, Icons.tex(icon_for(String(list[i][0]))))
		title.text = String(list[i][0]).capitalize()
		_fill(lines, String(list[i][1]))
		ways.visible = String(list[i][0]) == "GOAL"
		reader.scroll_vertical = 0
		for k in buttons.size():
			buttons[k].set_pressed_no_signal(k == i)
	for i in list.size():
		var name := String(list[i][0])
		var b := Icons.on_button(UiKit.button(name.capitalize(), show.bind(i), Vector2(214, 38)), icon_for(name))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_meta("help_topic", name)
		nav.add_child(b)
		buttons.append(b)
	show.call(0)
	return row
