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
## The owner of a game can also change the rules while it runs, from the
## admin panel (AdminTools "rulez", Match.set_rulez): most take effect at
## once; the few that only count at the start of a match wait for the next.
##
## To add a rule: a DEFS row (a slider's ends and step in Config.RULEZ_RANGE),
## then act on `m.rulez[id]` where it applies. The Rulez screen, presets, the lobby
## summary and the wire pick it up from DEFS.

const TABS := ["presets", "gizmos", "movement", "world", "extras"]
const TAB_NAMES := {"presets": "Presets", "gizmos": "Gizmos & Economy", "movement": "Movement & Physics",
	"world": "World & Cheese", "extras": "Extras"}
const DIR := "user://rule_presets"
const NAME_MAX := 32
const NOTE_MAX := 120

## Rule definitions, in screen order. kind: "bool", "choice" (opts: [value,
## label] pairs) or "range" (a slider: its lowest, highest and step are in
## Config.RULEZ_RANGE, see span(); "unit" is what the number is shown with;
## "zero" is what the lowest value is called, e.g. "Off").
## "when": "start" marks a rule that only counts when a match starts: changed
## from the admin panel mid-match, it waits for the next match (start_only()).
const DEFS: Array[Dictionary] = [
	# ---- Gizmos & Economy
	{"id": "start_scrap", "tab": "gizmos", "name": "Starting Scrap", "kind": "range", "def": Config.START_SCRAP, "when": "start",
		"blurb": "Scrap every rat starts the match with."},
	{"id": "scrap_mult", "tab": "gizmos", "name": "Scrap Multiplier", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "Every scrap block dug is worth this many times as much."},
	{"id": "price_pct", "tab": "gizmos", "name": "Workshop Prices", "kind": "range", "def": 100, "unit": "%",
		"blurb": "Every Workshop price, as a share of the usual one (never under 1 scrap)."},
	{"id": "free_gizmos", "tab": "gizmos", "name": "Free Gizmos", "kind": "bool", "def": false,
		"blurb": "Every cheese-moving gizmo costs nothing. Each rat keeps only so many standing (the next rule): place one more and its oldest pops."},
	{"id": "free_gizmo_cap", "tab": "gizmos", "name": "Free Gizmo Limit", "kind": "range", "def": Config.FREE_GIZMO_CAP,
		"blurb": "With Free Gizmos on: how many free gizmos one rat may have standing."},
	{"id": "gizmo_hits", "tab": "gizmos", "name": "Gizmo Durability", "kind": "range", "def": Config.GIZMO_HITS_ENEMY, "unit": " hits",
		"blurb": "Hits the other team needs to break a gizmo (twice that with Reinforcing Tape). Its own team always takes it back quickly."},
	{"id": "gizmo_unbreakable", "tab": "gizmos", "name": "Indestructible Gizmos", "kind": "bool", "def": false,
		"blurb": "The other team, blasts and siege machines can't break gizmos at all."},
	{"id": "refund_pct", "tab": "gizmos", "name": "Enemy-Break Scrap Refund", "kind": "range", "def": 100, "unit": "%", "zero": "Off",
		"blurb": "A gizmo broken by the other team pays its builder back this share of what it cost in this match."},
	{"id": "jam_mode", "tab": "gizmos", "name": "Grape Jam Mode", "kind": "choice", "def": "standard",
		"opts": [["standard", "Standard"], ["contagious", "Contagious"], ["permanent", "Permanent Clog"], ["flip", "Jelly Flip"]],
		"blurb": "Contagious: the jam creeps on to more gizmos joined to the ones it hit. Permanent Clog: it stays until a teammate bonks it clean or uses White-Out. Jelly Flip: belts, elbows, angle springs and pinwheels run backwards instead."},
	{"id": "jam_time", "tab": "gizmos", "name": "Grape Jam Time", "kind": "range", "def": int(Config.JAM_TIME), "unit": " s",
		"blurb": "Seconds a jammed gizmo stays stuck."},
	{"id": "jam_spread", "tab": "gizmos", "name": "Contagious Jam Spread", "kind": "range", "def": Config.JAM_SPREAD, "unit": " gizmos",
		"blurb": "Contagious jam: how many more joined gizmos it creeps on to."},
	{"id": "jam_flip_time", "tab": "gizmos", "name": "Jelly Flip Time", "kind": "range", "def": int(Config.JAM_FLIP_TIME), "unit": " s",
		"blurb": "Jelly Flip: seconds a gizmo runs backwards."},
	{"id": "jam_cheap", "tab": "gizmos", "name": "Cheap Grape Jam", "kind": "bool", "def": false,
		"blurb": "Grape Jam Jars cost 2 scrap."},
	{"id": "abandoned_gizmos", "tab": "gizmos", "name": "Abandoned Gizmos", "kind": "bool", "def": false, "when": "start",
		"blurb": "Half-finished gizmo lines are scattered across the map: plug in the missing pieces to finish a Cheese Express chain."},
	# ---- Movement & Physics
	{"id": "gravity", "tab": "movement", "name": "Gravity", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How hard rats, cheese, TNT and siege shots fall. 0.4x is the old Low Gravity."},
	{"id": "spring_power", "tab": "movement", "name": "Spring Power", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How high springs throw rats and cheese. 3x is the old Super Springs."},
	{"id": "jump_power", "tab": "movement", "name": "Jump Height", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How high a rat's own jump and double jump go. A jump always clears one block, however heavy the gravity."},
	{"id": "run_speed", "tab": "movement", "name": "Run Speed", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How fast every rat and bot walks and sprints."},
	{"id": "carry_pct", "tab": "movement", "name": "Carry Slowdown", "kind": "range", "def": 100, "unit": "%", "zero": "None",
		"blurb": "How much carrying cheese slows a rat down: 0% is no slowdown, 200% is twice the usual."},
	{"id": "knockback", "tab": "movement", "name": "Bonk & Blast Knockback", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How far a bonk, a blast or a cannonball throws a rat."},
	{"id": "dig_speed", "tab": "movement", "name": "Dig Speed", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "How fast every rat swings when digging."},
	# ---- World & Cheese
	{"id": "block_toughness", "tab": "world", "name": "Terrain Durability", "kind": "range", "def": 100, "unit": "%",
		"blurb": "Hits every block takes, as a share of the usual (at least 1). 50% is Paper-Thin Walls."},
	{"id": "fragile_world", "tab": "world", "name": "Fragile World", "kind": "bool", "def": false,
		"blurb": "Everything breaks in one hit, gizmos too."},
	{"id": "map_cheese", "tab": "world", "name": "Cheese in Ground", "kind": "bool", "def": true, "when": "start",
		"blurb": "Cheese blocks buried round the map to dig out. Off: a game with only Celestial Moon Cheese (Cheese Race and Scrap Race)."},
	{"id": "moon_cheese", "tab": "world", "name": "Celestial Moon Cheese", "kind": "bool", "def": true, "when": "start",
		"blurb": "Moon cheese falls in the middle and on each side. Paws can't hold it: send it home with gizmos (Cheese Race and Scrap Race)."},
	{"id": "moon_interval", "tab": "world", "name": "Moon Cheese Drop Interval", "kind": "range", "def": int(Config.MOON_EVERY), "unit": " s",
		"blurb": "Seconds between Moon Cheese drops."},
	{"id": "setup_phase", "tab": "world", "name": "Setup Phase", "kind": "range", "def": 0, "unit": " s", "zero": "Off", "when": "start",
		"blurb": "The match opens with this much building time behind a wall down the middle."},
	{"id": "setup_scrap", "tab": "world", "name": "Setup Phase Scrap", "kind": "range", "def": Config.SETUP_STIPEND, "when": "start",
		"blurb": "Scrap every rat is handed to build with when a Setup Phase starts."},
	{"id": "time_cap", "tab": "world", "name": "Time Limit", "kind": "range", "def": Config.TIME_CAP_MIN, "unit": " min", "zero": "Off",
		"blurb": "When the clock reaches this, the team ahead wins. A tie goes to Sudden Death: one cheese drops in the middle and the next cheese banked wins."},
	{"id": "class_roulette", "tab": "world", "name": "Class Roulette", "kind": "bool", "def": false,
		"blurb": "Every so often everyone becomes a random different class."},
	{"id": "roulette_every", "tab": "world", "name": "Class Roulette Interval", "kind": "range", "def": int(Config.ROULETTE_EVERY), "unit": " s",
		"blurb": "Seconds between Class Roulette spins."},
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
	{"id": "event_gap", "tab": "extras", "name": "Time Between Events", "kind": "range", "def": 1.0, "unit": "x",
		"blurb": "The gaps between meteors, cat paws, blizzards, dog sniffs, mushrooms and cheese rain. Lower is more often: 0.5x is twice as many."},
]

## The built-in presets (read-only). "overrides" is all a preset is.
const OFFICIAL: Array[Dictionary] = [
	{"id": "standard", "name": "Standard Burrow", "description": "Burrow Wars as it comes: every rule at its usual setting.", "overrides": {}},
	{"id": "jam_factory", "name": "Jam Factory", "description": "Free gizmos that can't be broken, and 2-scrap Grape Jam that runs them backwards. Build big, sabotage bigger.",
		"overrides": {"free_gizmos": true, "gizmo_unbreakable": true, "jam_mode": "flip", "jam_cheap": true, "moon_cheese": true}},
	{"id": "express_engineers", "name": "Express Engineers", "description": "No cheese in the ground: only Moon Cheese, every 45 s. Half-price gizmos and abandoned lines to finish.",
		"overrides": {"map_cheese": false, "moon_cheese": true, "moon_interval": 45, "abandoned_gizmos": true, "price_pct": 50}},
	{"id": "paper_thin_siege", "name": "Paper-Thin Siege", "description": "75 s to build, then walls that fold in half the hits and TNT at a quarter of the price.",
		"overrides": {"block_toughness": 50, "tnt_madness": true, "setup_phase": 75, "price_pct": 50}},
	{"id": "kitchen_chaos", "name": "Kitchen Chaos", "description": "Low gravity, super springs, slapstick knockback, and the cat, the dog and the shredder all turned up.",
		"overrides": {"gravity": 0.4, "spring_power": 3.0, "knockback": 2.0, "cat_attack": true, "dog_sniff": true, "blizzard": true, "event_gap": 0.6}},
	{"id": "clearance_bin", "name": "Clearance Bin", "description": "Everything in the workshop at a quarter of the price, triple scrap, and 50 to start with.",
		"overrides": {"price_pct": 25, "scrap_mult": 3.0, "start_scrap": 50}},
]

## Old Mutators id -> [rule id, the value that switches it on].
const LEGACY := {"meteors": ["meteors", true], "lava_rise": ["lava_rise", true], "flash_freeze": ["flash_freeze", true],
	"fungal": ["fungal", true], "cat_attack": ["cat_attack", true], "blizzard": ["blizzard", true], "dog_sniff": ["dog_sniff", true],
	"setup_phase": ["setup_phase", int(Config.SETUP_TIME)], "super_springs": ["spring_power", Config.SUPER_SPRING_HEIGHT], "low_gravity": ["gravity", Config.LOW_GRAVITY],
	"tnt_madness": ["tnt_madness", true], "class_roulette": ["class_roulette", true], "scrap_rush": ["scrap_mult", float(Config.SCRAP_RUSH)],
	"fragile_world": ["fragile_world", true], "cheese_rain": ["cheese_rain", true], "underdog": ["underdog", true],
	"cheese_rush": ["cheese_rush", true], "abandoned_gizmos": ["abandoned_gizmos", true]}

## Rules from the first Rulez version (fixed levels) -> today's sliders, so a
## preset saved then still loads: old rule id -> { old value: { rule: value } }.
const MIGRATE := {
	"workshop_sale": {"standard": {}, "half": {"price_pct": 50}, "clearance": {"price_pct": 25}, "free": {"free_gizmos": true}},
	"gizmo_durability": {"fragile": {"gizmo_hits": 1}, "standard": {}, "tough": {"gizmo_hits": 24}, "indestructible": {"gizmo_unbreakable": true}},
	"gizmo_refund": {true: {}, false: {"refund_pct": 0}},
	"gravity": {"low": {"gravity": 0.4}, "normal": {}, "heavy": {"gravity": 1.3}},
	"spring_power": {"normal": {}, "strong": {"spring_power": 1.5}, "super": {"spring_power": 3.0}},
	"carry": {"brutal": {"carry_pct": 150}, "standard": {}, "light": {"carry_pct": 50}, "none": {"carry_pct": 0}},
	"knockback": {"normal": {}, "strong": {"knockback": 1.5}, "slapstick": {"knockback": 2.0}},
	"terrain": {"standard": {}, "paper": {"block_toughness": 50}, "fragile": {"fragile_world": true}},
	"event_freq": {"chill": {"event_gap": 1.5}, "normal": {}, "chaos": {"event_gap": 0.6}},
}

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


static func span(id: String) -> Array:
	## A slider rule's [lowest, highest, step] (Config.RULEZ_RANGE).
	return Config.RULEZ_RANGE.get(id, [0, 1, 1])


static func whole(id: String) -> bool:
	## A slider that counts in whole numbers (scrap, seconds, hits, percent).
	var sp := span(id)
	return is_equal_approx(float(sp[2]), roundf(float(sp[2]))) and is_equal_approx(float(sp[0]), roundf(float(sp[0])))


static func start_only() -> Array[String]:
	## Rules that only count when a match starts (the map, the Setup Phase,
	## starting scrap): changed mid-match, they wait for the next one.
	var out: Array[String] = []
	for d: Dictionary in DEFS:
		if String(d.get("when", "")) == "start":
			out.append(String(d["id"]))
	return out


static func migrate(v: Dictionary) -> Dictionary:
	## `v` with any rule of the first Rulez version (a fixed level by name)
	## turned into today's rule and number. A rule given both ways keeps the
	## new one.
	var out := {}
	for key: Variant in v:
		if not (key is String or key is StringName):
			continue
		var id := String(key)
		var val: Variant = v[key]
		if MIGRATE.has(id) and (val is String or val is bool) and (MIGRATE[id] as Dictionary).has(val):
			var to: Dictionary = MIGRATE[id][val]
			for k: String in to:
				if not v.has(k) or k == id:
					out[k] = to[k]
		elif not out.has(id) or not MIGRATE.has(id):
			out[id] = val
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
			if not (v is int or v is float) or not is_finite(float(v)):
				return null
			# onto the slider: inside its ends, on one of its steps
			var sp := span(id)
			var lo := float(sp[0])
			var step := maxf(float(sp[2]), 0.0001)
			var x := lo + roundf((clampf(float(v), lo, float(sp[1])) - lo) / step) * step
			x = clampf(x, lo, float(sp[1]))
			if whole(id):
				return int(roundf(x))
			return snappedf(x, 0.0001)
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
		var given := migrate(v as Dictionary)
		for id: String in given:
			var val: Variant = valid(id, given[id])
			if val != null:
				out[id] = val
	return fix(out)


static func fix(r: Dictionary) -> Dictionary:
	## The rules between rules: there must be some cheese to win with, and
	## springs can't throw anything off the map.
	if not bool(r.get("map_cheese", true)) and not bool(r.get("moon_cheese", true)):
		r["moon_cheese"] = true
	return clamp_launch(r)


static func clamp_launch(r: Dictionary) -> Dictionary:
	## Spring Power over Gravity is how many times as high a spring (or a
	## catapult) throws: never more than Config.LAUNCH_HEIGHT_MAX, or rats and
	## cheese sail off the map (Spring Power is lowered, on its own steps).
	var g := float(r.get("gravity", 1.0))
	var sp := float(r.get("spring_power", 1.0))
	if g > 0.0 and sp / g > Config.LAUNCH_HEIGHT_MAX + 0.001:
		var span_sp := span("spring_power")
		var step := float(span_sp[2])
		r["spring_power"] = snappedf(maxf(float(span_sp[0]), floorf(Config.LAUNCH_HEIGHT_MAX * g / step) * step), 0.0001)
	return r


static func overrides(r: Dictionary) -> Dictionary:
	## Only what differs from the defaults (what is saved and sent).
	var out := {}
	var full := clean(r)
	for d: Dictionary in DEFS:
		var id := String(d["id"])
		if not eq(full[id], d["def"]):
			out[id] = full[id]
	return out


static func eq(a: Variant, b: Variant) -> bool:
	## Two rule values the same (numbers by value: 3 is 3.0).
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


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
			return number_text(id, v)
	for o: Array in d["opts"]:
		if o[0] == v:
			return String(o[1])
	return str(v)


static func number_text(id: String, v: Variant) -> String:
	## A slider's value as it is shown: "1.5x", "45 s", "50%", "Off".
	var d := def(id)
	var sp := span(id)
	if d.has("zero") and is_equal_approx(float(v), float(sp[0])):
		return String(d["zero"])
	var n := str(int(roundf(float(v)))) if whole(id) else ("%.2f" % float(v)).rstrip("0").rstrip(".")
	return n + String(d.get("unit", ""))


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
		elif v != null and eq(v, pair[1]):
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
		var given := migrate(settings["rulez"] as Dictionary)
		for id: String in given:
			var val: Variant = valid(id, given[id])
			if val != null:
				out[id] = val
	if out["moon_cheese"] == false and out["map_cheese"] == false:
		# (the old settings let Moon Cheese be off while "map_cheese" was too:
		# then the ground cheese stayed. Keep that: tests and old saves rely on it.)
		if settings.get("rulez") is Dictionary and (settings["rulez"] as Dictionary).get("map_cheese") == false:
			out["moon_cheese"] = true
		else:
			out["map_cheese"] = true
	return clamp_launch(out)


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
