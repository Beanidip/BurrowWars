class_name ScoreWays
## The five ways to score in a Cheese Race, one line each: an icon, what you
## do, what it's worth. On the loading screen's note and in How to Play > Goal.
## The same five rows as docs/ONE_PAGE.html.


static func rows(settings: Dictionary = {}) -> Array:
	## [[icon, what to do, worth], ...] under this match's rules; [] outside a Cheese Race.
	if String(settings.get("mode", "race")) != "race" or bool(settings.get("tutorial", false)):
		return []
	var r := Rulez.from_settings(settings)
	var out: Array = []
	if bool(r.get("map_cheese", true)):
		out.append(["pickaxe", "Dig cheese, carry it home", "+1"])
		out.append(["cheese", "Bonk a carrier, grab the drop", "+1"])
	out.append(["raid", "Raid their vault", "+1, them -1"])
	if bool(r.get("map_cheese", true)):
		out.append(["conveyor", "Let gizmos carry it", "+1 and scrap"])
	if bool(r.get("moon_cheese", true)):
		out.append(["moon", "Moon Cheese: gizmos only", "+%d" % Config.MOON_BIG_POINTS])
	return out


static func list(settings: Dictionary = {}, size := 16) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "Ways"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	for w: Array in rows(settings):
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		var pic := Icons.rect(String(w[0]), size + 6.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var what := UiKit.label(String(w[1]), size, UiKit.INK)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		row.add_child(UiKit.heading(String(w[2]), size, UiKit.INK))
		col.add_child(row)
	return col
