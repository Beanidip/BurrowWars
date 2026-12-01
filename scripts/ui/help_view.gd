class_name HelpView
## How to Play as topics: a list down the left (an icon and a name each), the
## picked topic on the right in a calm reading pane. Built from MainMenu.HELP,
## whose paragraphs each start with their name in capitals ("DIG  Hold...").

const ICONS := {"GOAL": "cheese", "MAPS": "map", "DIG": "pickaxe", "CHEESE": "cheese", "SPRINT": "spring",
	"BONK": "shield", "GROUND POUND": "dirt", "SNEAKY STUFF": "decoy", "SCRAP": "scrap", "COLOUR": "paint",
	"RAIDS": "raid", "GATES": "gate", "CLASSES": "helmet", "CHISEL": "chisel", "PANTOGRAPH": "pantograph",
	"MOBILE TNT": "dynamite", "SIEGE": "cannon", "ALSO": "book", "CONTROLLER": "pad"}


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


static func build(height := 420.0) -> Control:
	var list := topics()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, height)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# the topics
	var sc := UiKit.scroll(height)
	(sc[0] as Control).custom_minimum_size = Vector2(230, height)
	(sc[0] as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var nav: VBoxContainer = sc[1]
	nav.add_theme_constant_override("separation", 5)
	row.add_child(sc[0])
	# the reading pane
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.6), UiKit.BRASS.darkened(0.45), 8, 2, 18))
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
	var text := UiKit.wrapped("", 17, UiKit.PAPER)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(text)
	var buttons: Array[Button] = []
	var show := func(i: int) -> void:
		pic.texture = Icons.tex(icon_for(String(list[i][0])))
		title.text = String(list[i][0]).capitalize()
		text.text = String(list[i][1])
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
