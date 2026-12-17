class_name Rulez
## The match rules a host picks on Game Setup's Rulez screen: ONE dictionary,
## rule id -> value, used by the setup page, Match (`m.rulez`), the server and
## the lobby. Every rule has a default that is standard Burrow Wars (DEFS);
## a match's settings carry only what differs, as `settings["rulez"]`
## (overrides), and so does a saved preset file:
##   { "name", "description", "version", "overrides": { id: value, ... } }
## so presets keep working when rules are added later. Unknown ids and bad
## values are dropped on the way in (clean), never trusted.
##
## The old Extras / Modifiers ids (Mutators) are still what the match systems
## ask for (Match.has_mutator): mutators() derives them from a Rulez
## dictionary, and from_settings() reads the old settings keys ("mutators",
## "moon_cheese", "map_cheese", "start_scrap") for saves, tests and
## `--mutators`. Free Build, the tutorial and the lobby ignore Rulez.
##
## To add a rule: a DEFS row (and its Config tunable), then act on
## `m.rulez[id]` where it applies. The Rulez screen, presets, the lobby
## summary and the wire pick it up from DEFS.

const TABS := ["presets", "gizmos", "movement", "world", "extras"]
const TAB_NAMES := {"presets": "Presets", "gizmos": "Gizmos & Economy", "movement": "Movement & Physics",
	"world": "World & Cheese", "extras": "Extras"}
const DIR := "user://rule_presets"
const NAME_MAX := 32
const NOTE_MAX := 120

## Rule definitions, in screen order. kind: "bool", "choice" (opts: [value,
## label] pairs) or "range" (min..max whole numbers).
const DEFS: Array[Dictionary] = [
	# ---- Gizmos & Economy
	{"id": "start_scrap", "tab": "gizmos", "name": "Starting Scrap", "kind": "range", "def": Config.START_SCRAP, "min": 0, "max": Config.START_SCRAP_MAX,
		"blurb": "Scrap every rat starts the match with."},
	{"id": "scrap_mult", "tab": "gizmos", "name": "Scrap Multiplier", "kind": "choice", "def": 1,
		"opts": [[1, "1x"], [2, "2x"], [3, "3x"]],
		"blurb": "Every scrap block dug is worth this many times as much."},
	{"id": "workshop_sale", "tab": "gizmos", "name": "Workshop Sale", "kind": "choice", "def": "standard",
		"opts": [["standard", "Standard (100%)"], ["half", "Half-Off (50%)"], ["clearance", "Clearance Bin (25%)"], ["free", "Free Gizmos"]],
		"blurb": "Workshop prices. Free Gizmos: every cheese-moving gizmo costs nothing, and each rat keeps at most 15 standing (the oldest pops when you place one more)."},
	{"id": "gizmo_durability", "tab": "gizmos", "name": "Gizmo Durability", "kind": "choice", "def": "standard",
		"opts": [["fragile", "Fragile (1 hit)"], ["standard", "Standard (12)"], ["tough", "Tough (24)"], ["indestructible", "Indestructible"]],
		"blurb": "Hits the other team needs to break a gizmo (twice that with Reinforcing Tape). Its own team always takes it back quickly."},
	{"id": "gizmo_refund", "tab": "gizmos", "name": "Enemy-Break Scrap Refund", "kind": "bool", "def": true,
		"blurb": "A gizmo broken by the other team pays its builder back what it cost in this match."},
	{"id": "jam_mode", "tab": "gizmos", "name": "Grape Jam Mode", "kind": "choice", "def": "standard",
		"opts": [["standard", "Standard (10 s)"], ["contagious", "Contagious"], ["permanent", "Permanent Clog"], ["flip", "Jelly Flip"]],
		"blurb": "Contagious: the jam creeps on to 3 more gizmos joined to the ones it hit. Permanent Clog: it stays until a teammate bonks it clean or uses White-Out. Jelly Flip: belts, elbows, angle springs and pinwheels run backwards for 15 s instead."},
	{"id": "jam_cheap", "tab": "gizmos", "name": "Cheap Grape Jam", "kind": "bool", "def": false,
		"blurb": "Grape Jam Jars cost 2 scrap."},
	{"id": "abandoned_gizmos", "tab": "gizmos", "name": "Abandoned Gizmos", "kind": "bool", "def": false,
		"blurb": "Half-finished gizmo lines are scattered across the map: plug in the missing pieces to finish a Cheese Express chain."},
	# ---- Movement & Physics
	{"id": "gravity", "tab": "movement", "name": "Gravity", "kind": "choice", "def": "normal",
		"opts": [["low", "0.4x (Low)"], ["normal", "1.0x (Normal)"], ["heavy", "1.3x (Heavy)"]],
		"blurb": "How hard rats, cheese, TNT and siege shots fall."},
	{"id": "spring_power", "tab": "movement", "name": "Spring Power", "kind": "choice", "def": "normal",
		"opts": [["normal", "1.0x"], ["strong", "1.5x"], ["super", "3.0x (Super)"]],
		"blurb": "How high springs throw rats and cheese."},
	{"id": "carry", "tab": "movement", "name": "Carry Slowdown", "kind": "choice", "def": "standard",
		"opts": [["brutal", "Brutal"], ["standard", "Standard"], ["light", "Light"], ["none", "None"]],
		"blurb": "How much carrying cheese slows a rat down."},
	{"id": "knockback", "tab": "movement", "name": "Bonk & Blast Knockback", "kind": "choice", "def": "normal",
		"opts": [["normal", "1.0x"], ["strong", "1.5x"], ["slapstick", "2.0x (Slapstick)"]],
		"blurb": "How far a bonk, a blast or a cannonball throws a rat."},
	# ---- World & Cheese
	{"id": "terrain", "tab": "world", "name": "Terrain Durability", "kind": "choice", "def": "standard",
		"opts": [["standard", "Standard"], ["paper", "Paper-Thin Walls"], ["fragile", "Fragile World"]],
		"blurb": "Paper-Thin Walls: every block takes half the hits. Fragile World: everything breaks in one hit."},
	{"id": "map_cheese", "tab": "world", "name": "Cheese in Ground", "kind": "bool", "def": true,
		"blurb": "Cheese blocks buried round the map to dig out. Off: a game with only Celestial Moon Cheese (Cheese Race and Scrap Race)."},
	{"id": "moon_cheese", "tab": "world", "name": "Celestial Moon Cheese", "kind": "bool", "def": true,
		"blurb": "Moon cheese falls in the middle and on each side. Paws can't hold it: send it home with gizmos (Cheese Race and Scrap Race)."},
	{"id": "moon_interval", "tab": "world", "name": "Moon Cheese Drop Interval", "kind": "choice", "def": int(Config.MOON_EVERY),
		"opts": [[30, "30 s"], [45, "45 s"], [60, "60 s"], [90, "90 s"]],
		"blurb": "Seconds between Moon Cheese drops."},
	{"id": "setup_phase", "tab": "world", "name": "Setup Phase", "kind": "choice", "def": 0,
		"opts": [[0, "Off"], [45, "45 s"], [75, "75 s"]],
		"blurb": "The match opens with building time behind a wall down the middle, and everyone gets 20 scrap to build with."},
	{"id": "class_roulette", "tab": "world", "name": "Class Roulette", "kind": "bool", "def": false,
		"blurb": "Every 2 minutes everyone becomes a random different class."},
	{"id": "cheese_rush", "tab": "world", "name": "Cheese Rush", "kind": "bool", "def": false,
		"blurb": "Twice a match, for 30 seconds, every cheese banked counts double."},
	{"id": "underdog", "tab": "world", "name": "Underdog", "kind": "bool", "def": false,
		"blurb": "A team 3 or more points behind gets +1 scrap each every 10 seconds."},
	{"id": "tnt_madness", "tab": "world", "name": "TNT Madness", "kind": "bool", "def": false,
		"blurb": "TNT and Mobile TNT cost a quarter of the usual price."},
	{"id": "cheese_rain", "tab": "world", "name": "Cheese Rain", "kind": "bool", "def": false,
		"blurb": "Cheese falls from the sky at random every so often."},
	# ---- Extras (match events)
	{"id": "meteors", "tab": "extras", "name": "Meteor Shower", "kind": "bool", "def": false,
		"blurb": "Meteors fall through the match: a red ring warns where, then a crater and a chunk of scrap."},
	{"id": "lava_rise", "tab": "extras", "name": "Lava Rise", "kind": "bool", "def": false,
		"blurb": "Lava creeps up from the bottom of the map until it's just under the bases."},
	{"id": "flash_freeze", "tab": "extras", "name": "Flash Freeze", "kind": "bool", "def": false,
		"blurb": "At 45 seconds a cold snap turns every drop of water to ice."},
	{"id": "fungal", "tab": "extras", "name": "Fungal Outbreak", "kind": "bool", "def": false,
		"blurb": "Giant mushrooms sprout across the battlefield through the match."},
	{"id": "cat_attack", "tab": "extras", "name": "Cat Attack", "kind": "bool", "def": false,
		"blurb": "A giant cat paw swipes down at rats out in the open."},
	{"id": "blizzard", "tab": "extras", "name": "Paper Shredder Blizzard", "kind": "bool", "def": false,
		"blurb": "Shredded paper buries open lanes under 1-hit paper snow. Dig it for stray paperclips (+1 scrap)."},
	{"id": "dog_sniff", "tab": "extras", "name": "Dog Sniff", "kind": "bool", "def": false,
		"blurb": "A giant dog nose inhales loose cheese and nearby rats, then sneezes them back out."},
	{"id": "event_freq", "tab": "extras", "name": "Event Frequency", "kind": "choice", "def": "normal",
		"opts": [["chill", "Chill (1.5x intervals)"], ["normal", "Normal (1.0x)"], ["chaos", "Chaos (0.6x intervals)"]],
		"blurb": "How often meteors, cat paws, blizzards, dog sniffs, mushrooms and cheese rain come."},
]

## The built-in presets (read-only). "overrides" is all a preset is.
const OFFICIAL: Array[Dictionary] = [
	{"id": "standard", "name": "Standard Burrow", "description": "Burrow Wars as it comes: every rule at its usual setting.", "overrides": {}},
	{"id": "jam_factory", "name": "Jam Factory", "description": "Free gizmos that can't be broken, and 2-scrap Grape Jam that runs them backwards. Build big, sabotage bigger.",
		"overrides": {"workshop_sale": "free", "gizmo_durability": "indestructible", "jam_mode": "flip", "jam_cheap": true, "moon_cheese": true}},
	{"id": "express_engineers", "name": "Express Engineers", "description": "No cheese in the ground: only Moon Cheese, every 45 s. Half-price gizmos and abandoned lines to finish.",
		"overrides": {"map_cheese": false, "moon_cheese": true, "moon_interval": 45, "abandoned_gizmos": true, "workshop_sale": "half"}},
	{"id": "paper_thin_siege", "name": "Paper-Thin Siege", "description": "75 s to build, then walls that fold in half the hits and TNT at a quarter of the price.",
		"overrides": {"terrain": "paper", "tnt_madness": true, "setup_phase": 75, "workshop_sale": "half"}},
	{"id": "kitchen_chaos", "name": "Kitchen Chaos", "description": "Low gravity, super springs, slapstick knockback, and the cat, the dog and the shredder all turned up.",
		"overrides": {"gravity": "low", "spring_power": "super", "knockback": "slapstick", "cat_attack": true, "dog_sniff": true, "blizzard": true, "event_freq": "chaos"}},
	{"id": "clearance_bin", "name": "Clearance Bin", "description": "Everything in the workshop at a quarter of the price, triple scrap, and 50 to start with.",
		"overrides": {"workshop_sale": "clearance", "scrap_mult": 3, "start_scrap": 50}},
]

## Old Mutators id -> [rule id, the value that switches it on].
const LEGACY := {"meteors": ["meteors", true], "lava_rise": ["lava_rise", true], "flash_freeze": ["flash_freeze", true],
	"fungal": ["fungal", true], "cat_attack": ["cat_attack", true], "blizzard": ["blizzard", true], "dog_sniff": ["dog_sniff", true],
	"setup_phase": ["setup_phase", int(Config.SETUP_TIME)], "super_springs": ["spring_power", "super"], "low_gravity": ["gravity", "low"],
	"tnt_madness": ["tnt_madness", true], "class_roulette": ["class_roulette", true], "scrap_rush": ["scrap_mult", Config.SCRAP_RUSH],
	"fragile_world": ["terrain", "fragile"], "cheese_rain": ["cheese_rain", true], "underdog": ["underdog", true],
	"cheese_rush": ["cheese_rush", true], "abandoned_gizmos": ["abandoned_gizmos", true]}

static var _by_id: Dictionary = {}


# ------------------------------------------------------------------ the model

static func def(id: String) -> Dictionary:
	if _by_id.is_empty():
		for d: Dictionary in DEFS:
			_by_id[String(d["id"])] = d
	return _by_id.get(id, {})


static func defaults() -> Dictionary:
	## Standard Burrow Wars: every rule at its default.
	var out := {}
	for d: Dictionary in DEFS:
		out[String(d["id"])] = d["def"]
	return out


static func ids(tab := "") -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in DEFS:
		if tab == "" or String(d["tab"]) == tab:
			out.append(String(d["id"]))
	return out


static func valid(id: String, v: Variant) -> Variant:
	## `v` as this rule's kind of value, or null when it isn't one (a wrong
	## type, a choice that isn't offered, a JSON 3.0 for 3 is fine).
	var d := def(id)
	if d.is_empty():
		return null
	match String(d["kind"]):
		"bool":
			return v if v is bool else null
		"range":
			if (v is int or v is float) and is_equal_approx(float(v), roundf(float(v))):
				return clampi(int(roundf(float(v))), int(d["min"]), int(d["max"]))
			return null
		_:
			for o: Array in d["opts"]:
				if typeof(o[0]) == TYPE_STRING:
					if v is String and String(v) == String(o[0]):
						return o[0]
				elif (v is int or v is float) and is_equal_approx(float(v), float(o[0])):
					return o[0]
	return null


static func clean(v: Variant) -> Dictionary:
	## A whole Rulez dictionary from anything: a full one, overrides only, a
	## parsed JSON file, something off the network. Missing rules are their
	## defaults; unknown ids and bad values are dropped.
	var out := defaults()
	if v is Dictionary:
		for key: Variant in (v as Dictionary):
			if not (key is String or key is StringName):
				continue
			var val: Variant = valid(String(key), (v as Dictionary)[key])
			if val != null:
				out[String(key)] = val
	return fix(out)


static func fix(r: Dictionary) -> Dictionary:
	## The one rule between rules: there must be some cheese to win with.
	if not bool(r.get("map_cheese", true)) and not bool(r.get("moon_cheese", true)):
		r["moon_cheese"] = true
	return r


static func overrides(r: Dictionary) -> Dictionary:
	## Only what differs from the defaults (what is saved and sent).
	var out := {}
	var full := clean(r)
	for d: Dictionary in DEFS:
		var id := String(d["id"])
		if full[id] != d["def"]:
			out[id] = full[id]
	return out


static func is_modified(r: Dictionary) -> bool:
	## Anything other than Standard Burrow?
	return not overrides(r).is_empty()


static func same(a: Dictionary, b: Dictionary) -> bool:
	return overrides(a) == overrides(b)


static func label(id: String, v: Variant) -> String:
	## A rule's value as the screen words it: "On", "Half-Off (50%)", "50".
	var d := def(id)
	if d.is_empty():
		return str(v)
	match String(d["kind"]):
		"bool":
			return "On" if bool(v) else "Off"
		"range":
			return str(int(v))
	for o: Array in d["opts"]:
		if o[0] == v:
			return String(o[1])
	return str(v)


static func changes(r: Dictionary) -> Array[String]:
	## One line per rule that isn't standard: "Workshop Sale: Free Gizmos".
	var out: Array[String] = []
	var over := overrides(r)
	for d: Dictionary in DEFS:
		var id := String(d["id"])
		if not over.has(id):
			continue
		if String(d["kind"]) == "bool":
			out.append(String(d["name"]) if bool(over[id]) else "No " + String(d["name"]))
		else:
			out.append("%s: %s" % [d["name"], label(id, over[id])])
	return out


static func summary(r: Dictionary, most := 4) -> String:
	## A compact read-only line: the first few changes, "+N more" for the rest.
	var all := changes(r)
	if all.is_empty():
		return "Standard rules"
	if all.size() <= most:
		return ", ".join(all)
	return ", ".join(all.slice(0, most)) + ", +%d more" % (all.size() - most)


# ------------------------------------------------------------- old settings

static func mutators(r: Dictionary) -> Array[String]:
	## The old Extras / Modifiers ids this Rulez dictionary switches on (what
	## Match.has_mutator answers from).
	var out: Array[String] = []
	for id: String in Mutators.LIST:
		var pair: Array = LEGACY[id]
		var v: Variant = r.get(String(pair[0]))
		if id == "setup_phase":
			if int(v) > 0:
				out.append(id)
		elif v == pair[1]:
			out.append(id)
	return out


static func with_mutators(r: Dictionary, list: Variant) -> Dictionary:
	## `r` with these old ids switched on as well (an arena's own rules, a save).
	var out := r.duplicate()
	for id: String in Mutators.clean(list):
		var pair: Array = LEGACY[id]
		out[String(pair[0])] = pair[1]
	return fix(out)


static func from_settings(settings: Dictionary) -> Dictionary:
	## The rules of a match with these settings. The old keys first ("mutators",
	## "moon_cheese", "map_cheese", "start_scrap": saves, tests, --mutators),
	## then "rulez" (overrides) on top.
	var out := with_mutators(defaults(), settings.get("mutators", []))
	if settings.get("moon_cheese") is bool:
		out["moon_cheese"] = settings["moon_cheese"]
	if settings.get("map_cheese") is bool:
		out["map_cheese"] = settings["map_cheese"]
	if settings.get("start_scrap") is int or settings.get("start_scrap") is float:
		out["start_scrap"] = clampi(int(settings["start_scrap"]), 0, Config.START_SCRAP_MAX)
	if settings.get("rulez") is Dictionary:
		for key: Variant in (settings["rulez"] as Dictionary):
			if key is String or key is StringName:
				var val: Variant = valid(String(key), (settings["rulez"] as Dictionary)[key])
				if val != null:
					out[String(key)] = val
	if out["moon_cheese"] == false and out["map_cheese"] == false:
		# (the old settings let Moon Cheese be off while "map_cheese" was too:
		# then the ground cheese stayed. Keep that: tests and old saves rely on it.)
		if settings.get("rulez") is Dictionary and (settings["rulez"] as Dictionary).get("map_cheese") == false:
			out["moon_cheese"] = true
		else:
			out["map_cheese"] = true
	return out


# ------------------------------------------------------------------ presets

static func official(id: String) -> Dictionary:
	for p: Dictionary in OFFICIAL:
		if String(p["id"]) == id:
			return p
	return {}


static func find_official(text: String) -> Dictionary:
	## By id or name, however it is typed ("jam_factory", "Jam Factory").
	var want := text.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	for p: Dictionary in OFFICIAL:
		if String(p["id"]) == want or String(p["name"]).to_lower().replace(" ", "_").replace("-", "_") == want:
			return p
	return {}


static func preset_name(r: Dictionary, customs: Array = []) -> String:
	## The preset these rules are exactly ("Jam Factory", a saved one's name),
	## or "" when they are nobody's.
	var over := overrides(r)
	for p: Dictionary in OFFICIAL:
		if overrides(clean(p["overrides"])) == over:
			return String(p["name"])
	for p: Variant in customs:
		if p is Dictionary and overrides(clean((p as Dictionary).get("overrides", {}))) == over:
			return String((p as Dictionary).get("name", ""))
	return ""


static func badge(r: Dictionary, customs: Array = []) -> String:
	## What the Rulez button wears: the preset's name, or "MODIFIED".
	var n := preset_name(r, customs)
	return n if n != "" else "MODIFIED"


static func sanitize(preset: String) -> String:
	## A preset's name as a safe file name: letters, digits, "-" and "_".
	var out := ""
	for ch in preset.strip_edges().to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "-" or ch == "_":
			if out != "" and not out.ends_with("_"):
				out += "_"
	out = out.trim_suffix("_").left(40)
	return out if out != "" else "preset"


static func tidy_name(text: String) -> String:
	## A name or note as it is stored: one line, no control characters.
	var out := ""
	for ch in text:
		if ch.unicode_at(0) >= 32 and ch != "\u007f":
			out += ch
	return out.strip_edges()


static func to_json(preset: String, note: String, r: Dictionary) -> String:
	return JSON.stringify({"name": tidy_name(preset).left(NAME_MAX), "description": tidy_name(note).left(NOTE_MAX),
		"version": Config.RULEZ_VERSION, "overrides": overrides(r)}, "\t")


static func from_json(text: String) -> Dictionary:
	## A preset from a file's text: {name, description, version, overrides}
	## with the overrides cleaned, or {} when it isn't one.
	var json := JSON.new()
	if text.length() > 65536 or json.parse(text) != OK or not (json.data is Dictionary):
		return {}
	var d: Dictionary = json.data
	if not (d.get("overrides") is Dictionary):
		return {}
	var preset := tidy_name(str(d.get("name", ""))).left(NAME_MAX)
	if preset == "":
		return {}
	return {"name": preset, "description": tidy_name(str(d.get("description", ""))).left(NOTE_MAX),
		"version": int(d.get("version", 1)) if (d.get("version") is int or d.get("version") is float) else 1,
		"overrides": overrides(clean(d["overrides"]))}


static func path_of(preset: String, dir := DIR) -> String:
	return dir.path_join(sanitize(preset) + ".json")


static func preset_exists(preset: String, dir := DIR) -> bool:
	return FileAccess.file_exists(path_of(preset, dir))


static func is_official_name(preset: String) -> bool:
	return not find_official(preset).is_empty()


static func save_preset(preset: String, note: String, r: Dictionary, dir := DIR) -> String:
	## Write (or overwrite) `dir/<sanitized name>.json`. "" when saved, else why not.
	var clean_name := tidy_name(preset).left(NAME_MAX)
	if clean_name == "":
		return "Give the preset a name"
	if is_official_name(clean_name):
		return "That name belongs to an official preset"
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return "Couldn't make the presets folder"
	var text := to_json(clean_name, note, r)
	var err := Config.write_atomic(path_of(clean_name, dir), func(tmp: String) -> int:
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return FileAccess.get_open_error()
		f.store_string(text)
		f.close()
		return OK)
	return "" if err == OK else "Couldn't save the preset (error %d)" % err


static func load_presets(dir := DIR) -> Array[Dictionary]:
	## Every saved preset, by name. Files that aren't presets are skipped.
	var out: Array[Dictionary] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	var files := d.get_files()
	files.sort()
	for f: String in files:
		if f.get_extension().to_lower() != "json":
			continue
		var p := from_json(FileAccess.get_file_as_string(dir.path_join(f)))
		if p.is_empty():
			Log.warn("rulez: skipped %s (not a preset)" % f)
			continue
		p["file"] = dir.path_join(f)
		out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0)
	return out


static func delete_preset(preset: String, dir := DIR) -> bool:
	var path := path_of(preset, dir)
	return FileAccess.file_exists(path) and DirAccess.remove_absolute(path) == OK


# ------------------------------------------------------------- remembered

static func remembered() -> Dictionary:
	## The rules last chosen on this machine. The first time, the old Extras,
	## Modifiers, cheese ticks are carried over.
	if bool(Config.get_value("rulez_saved")):
		return clean(Config.get_value("rulez"))
	return clean(overrides(from_settings({"mutators": Config.get_value("mutators"),
		"moon_cheese": Config.get_value("moon_cheese"), "map_cheese": Config.get_value("map_cheese")})))


static func remember(r: Dictionary) -> void:
	Config.set_value("rulez", overrides(r))
	Config.set_value("rulez_saved", true)
	# (the old keys too, so an older build on the same settings file still makes sense)
	Config.set_value("mutators", mutators(r))
	Config.set_value("moon_cheese", bool(r.get("moon_cheese", true)))
	Config.set_value("map_cheese", bool(r.get("map_cheese", true)))
