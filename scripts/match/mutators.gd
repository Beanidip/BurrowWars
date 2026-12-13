class_name Mutators
## Match options you can switch on for a Cheese Race or a Scrap Race, in two
## drop-downs on the setup page: EXTRAS (events that happen during the match)
## and MODIFIERS (rule changes for the whole match). A match's settings carry
## them together as "mutators": an array of ids from LIST. Add one here, give
## it a name and a line of description, and check Match.has_mutator(id) where
## it acts.

const EXTRAS := ["meteors", "lava_rise", "flash_freeze", "fungal", "cat_attack", "blizzard", "dog_sniff"]
const MODIFIERS := ["setup_phase", "super_springs", "low_gravity", "tnt_madness", "class_roulette", "scrap_rush", "fragile_world", "cheese_rain", "underdog", "cheese_rush", "abandoned_gizmos"]
const LIST := EXTRAS + MODIFIERS
const NAMES := {"meteors": "Meteor Shower", "lava_rise": "Lava Rise", "flash_freeze": "Flash Freeze", "fungal": "Fungal Outbreak", "cat_attack": "Cat Attack", "blizzard": "Paper Shredder Blizzard", "dog_sniff": "Dog Sniff",
	"setup_phase": "Setup Phase", "super_springs": "Super Springs", "low_gravity": "Low Gravity", "tnt_madness": "TNT Madness", "class_roulette": "Class Roulette",
	"scrap_rush": "Scrap Rush", "fragile_world": "Fragile World", "cheese_rain": "Cheese Rain",
	"underdog": "Underdog", "cheese_rush": "Cheese Rush", "abandoned_gizmos": "Abandoned Gizmos"}
const BLURBS := {
	"meteors": "Meteors fall at random through the match: a red ring warns where, then the blast digs a crater, bonks anyone caught in it, and leaves a chunk of scrap.",
	"lava_rise": "Lava creeps up from the bottom of the map, 5 blocks a minute from 1 minute in, until it's just under the bases.",
	"flash_freeze": "At 45 seconds a cold snap turns every drop of water on the map to ice.",
	"fungal": "Giant mushrooms sprout across the battlefield through the match: new platforms, and new obstacles.",
	"cat_attack": "A giant cat paw swipes down at rats out in the open: get out from under its shadow, or get squished flat, drop your cheese and go back to base.",
	"blizzard": "Shredded strips of office paper drift down across the arena, burying open lanes and traps under 1-hit paper snow. Dig through it to find stray paperclips (+1 scrap).",
	"dog_sniff": "A giant dog nose pokes into the arena, inhaling loose cheese and nearby rats toward it before sneezing them all back out.",
	"setup_phase": "The match opens with 75 seconds of building behind a wall down the middle, and everyone gets 20 scrap to build with. No cheese until it drops. 30 s in, Scouts can slip through to lay traps on the other side.",
	"super_springs": "Springs launch rats three times higher.",
	"low_gravity": "Higher jumps, slower falls, and ridiculous siege physics.",
	"tnt_madness": "TNT and Mobile TNT cost a quarter of the usual price.",
	"class_roulette": "Every 2 minutes everyone becomes a random different class.",
	"scrap_rush": "Every scrap block is worth three times as much.",
	"fragile_world": "Every block breaks in one hit.",
	"cheese_rain": "Cheese falls from the sky at random every so often.",
	"underdog": "A team 3 or more points behind gets +1 scrap each every 10 seconds, to build its way back.",
	"cheese_rush": "Twice a match, for 30 seconds, every cheese banked counts double.",
	"abandoned_gizmos": "Pre-built, half-finished gizmo lines spawn across the map—discover them and plug in the missing pieces to complete a Cheese Express chain.",
}


static func clean(v: Variant) -> Array[String]:
	## Known ids only, each once, in LIST order (from settings, a save or the network).
	var out: Array[String] = []
	if v is PackedStringArray:
		v = Array(v)   # (e.g. a server's --mutators list)
	if v is Array:
		for id: String in LIST:
			if (v as Array).has(id):
				out.append(id)
	return out


static func describe(ids: Array) -> String:
	## "Meteor Shower" / "" for none.
	var names: Array[String] = []
	for id: String in clean(ids):
		names.append(String(NAMES[id]))
	return ", ".join(names)
