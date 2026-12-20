class_name VisualSwitches
## Hidden debug switches, one per costly visual feature, so each can be
## turned off mid-match to see what it costs on real hardware (Shift+F3 in a
## match; the visual benchmark flips them one by one, see VisualBench).
## Every switch starts on; they are never saved, so a normal game always
## looks as the Graphics level says. A switch only takes something away:
## features the current level already leaves out stay out.
##
## GameSession.apply_graphics reads them (shadows, terrain, draw distance,
## backdrop, props, sky, water, sea, grading); MatchView reads "fx";
## CrumpleView "crumple"; RatSprite / MatchView "rim".

const LIST := [
	["shadows", "Sun shadows"],
	["terrain_detail", "Paper terrain detail (relief, sheets, corrugation)"],
	["terrain_grid", "Corner shading, fold lines and inked cut edges"],
	["far", "Long draw distance (off: 85 blocks)"],
	["backdrop", "Backdrop rings and trees"],
	["flowers", "Paper flowers and grass tufts (and their sway)"],
	["motes", "Paper motes drifting in the air"],
	["clouds", "Clouds and team banners"],
	["sky", "Painted sky (off: flat colour)"],
	["water", "Paper water and lava (off: smooth)"],
	["sea", "Paper sea"],
	["fx", "Paper break effects"],
	["crumple", "Crumpled-paper damage skin"],
	["rim", "Rim light on rats and cheese"],
	["grading", "Colour grading and haze"],
]

static var _off: Dictionary = {}   # id -> true while switched off
static var changed := 0            # bumped on every change (views that cache can compare)


static func on(id: String) -> bool:
	return not _off.has(id)


static func set_on(id: String, value: bool) -> void:
	if value:
		_off.erase(id)
	else:
		_off[id] = true
	changed += 1


static func reset() -> void:
	_off.clear()
	changed += 1


static func off_list() -> PackedStringArray:
	var out := PackedStringArray()
	for e: Array in LIST:
		if not on(String(e[0])):
			out.append(String(e[0]))
	return out


static func label(id: String) -> String:
	for e: Array in LIST:
		if String(e[0]) == id:
			return String(e[1])
	return id
