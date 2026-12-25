class_name ClassDefs
## Data-driven class and workshop definitions. Balance lives in these tables.

const ORDER := ["digger", "scout", "builder", "saboteur"]

# kit: the class's starting gadgets {id: count}, handed over once per match (Rat.set_class:
# only the first kit a rat is offered counts, so switching class never stacks kits). Every class
# has its own and no item is in two kits (test_class_kits_distinct); the class pick card and the
# Game Setup page draw it from here (Icons.kit_strip).
# speed: multiplier on Config.BASE_SPEED. brush: dig radius in blocks (0 = single block).
# power: dig hits per swing on the aimed block (default 1; brush neighbours always take 1).
# dig: multiplier on Config.DIG_RATE, swings per second (default 1).
# abilities: [id, label, cooldown seconds, stamina cost]
const CLASSES := {
	"digger": {
		"name": "Digger", "speed": 0.85, "stamina": 150.0, "carry": 3, "brush": 0, "water": 0.5, "dig": 1.35,
		"remote_shop": false, "fly": false,
		"blurb": "Hauls 3 cheese and digs faster. Super Dig smashes a 3x3x3.",
		"abilities": [["superdig", "Super Dig", 2.5, 12.0]],
		"kit": {"highway": 8, "ladder": 4, "pitfall": 4},
	},
	"scout": {
		"name": "Scout", "speed": 1.25, "stamina": 100.0, "carry": 2, "brush": 0, "water": 1.0,
		"remote_shop": false, "fly": false,
		"blurb": "Fastest rat, on land and in water. Sniffs out cheese. Catch one in the air for a burst of speed.",
		"abilities": [["sniff", "Sniff", 6.0, 15.0], ["beacon", "Beacon", 10.0, 10.0]],
		"kit": {"jam": 2, "aspring": 1, "squeaker": 1},
	},
	"builder": {
		"name": "Builder", "speed": 1.0, "stamina": 100.0, "carry": 2, "brush": 0, "water": 0.5,
		"remote_shop": true, "fly": false,
		"blurb": "Patches walls. Cheap team gates. Shops from anywhere.",
		"abilities": [["patch", "Patch 3x3", 5.0, 25.0]],
		"discount": {"gate": 3},
		"kit": {"teamblock": 8, "gate": 2, "conveyor": 3, "elbow": 2, "tape": 4},
	},
	"saboteur": {
		"name": "Saboteur", "speed": 1.05, "stamina": 100.0, "carry": 2, "brush": 0, "water": 0.5,
		"remote_shop": false, "fly": false,
		"blurb": "Free Mobile TNT every few seconds. Cheap TNT and traps. Sets it all off from afar.",
		"abilities": [["detonate", "Detonate", 1.0, 0.0], ["free_tnt", "Free Mobile TNT", Config.SABOTEUR_TNT_CD, Config.SABOTEUR_TNT_STAMINA]],
		"discount": {"tnt": 5, "impulse": 5, "trap": 3},
		"kit": {"tnt": 2, "trap": 2, "impulse": 2, "decoy": 1},
	},
	# Free Build only: handed out by the host/authority, never selectable by a client.
	"maestro": {
		"name": "Chisel Maestro", "speed": 1.3, "stamina": 1000.0, "carry": 6, "brush": 0, "water": 1.0,
		"remote_shop": true, "fly": true,
		"blurb": "Free Build: fly, and everything is free.",
		"abilities": [["detonate", "Detonate", 0.5, 0.0], ["patch", "Patch 3x3", 0.5, 0.0]],
		"kit": {},
	},
}

# Workshop stock. kind "gadget" goes in its home pocket, "mat" to materials, "gear" on the Gear badge.
# Each item's category comes from its pocket (category()), never from this table.
# Descriptions name keys as {action}: describe() fills in the current binding.
const SHOP := [
	{"id": "ladder", "name": "Ladder x3", "kind": "gadget", "qty": 3, "cost": 4,
		"desc": "Climb with {jump}, go down with {descend}. Aim at a ladder and press {place} to make it longer."},
	{"id": "spring", "name": "Spring", "kind": "gadget", "qty": 1, "cost": 6,
		"desc": "Launches whatever lands on it. Friend or foe."},
	{"id": "aspring", "name": "Angle Spring", "kind": "gadget", "qty": 1, "cost": 7,
		"desc": "Throws what lands on it 9 blocks toward the bright edge. Rats, cheese and Moon Cheese."},
	{"id": "fan", "name": "Desk Fan", "kind": "gadget", "qty": 1, "cost": 9,
		"desc": "Blows cheese, gliders and enemies 7 blocks along. Put it on a wall, or on the floor toward the bright edge. Aim at the middle of a square to blow straight up."},
	{"id": "grabber", "name": "Scissor Grabber", "kind": "gadget", "qty": 1, "cost": 9,
		"desc": "Catches cheese in front and puts it down behind. Reaches 2 blocks. Ignores rats."},
	{"id": "stickyhand", "name": "Sticky Hand", "kind": "gadget", "qty": 1, "cost": 8,
		"desc": "Grabs passing cheese and flicks it back over itself. Reaches 2 blocks in front. Yanks in rats that jump past."},
	{"id": "catapult", "name": "Binder-Clip Catapult", "kind": "gadget", "qty": 1, "cost": 10, "max": 10,
		"desc": "Throws whatever lands on it high over walls. Takes cheese, Moon Cheese, rats, TNT and small machines. Holds it 1.2 s, then snaps it toward the arrow. A rat can jump out."},
	{"id": "elbow", "name": "Paper-Towel Elbow x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "Turns a corner without losing speed. Cheese that rolls in comes out toward the bright edge."},
	{"id": "pinwheel", "name": "Pinwheel x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "Splits one belt into two. Sends the first thing left, the next one right, and so on."},
	{"id": "longhand", "name": "Long Sticky Hand", "kind": "gadget", "qty": 1, "cost": 10,
		"desc": "Reaches 5 blocks and brings cheese to its front. Moon Cheese too. Needs a clear line. Works any way but straight ahead. Ignores rats."},
	{"id": "tape", "name": "Reinforcing Tape x4", "kind": "gadget", "qty": 4, "cost": 4, "max": 16,
		"desc": "Your gizmo takes 2x the hits. Aim at one of yours and use it. Once per gizmo."},
	{"id": "highway", "name": "Highway x4", "kind": "gadget", "qty": 4, "cost": 5,
		"desc": "Run 60% faster on it, with cheese too. Lay it on the floor you aim at."},
	{"id": "conveyor", "name": "Conveyor x3", "kind": "gadget", "qty": 3, "cost": 6,
		"desc": "Carries cheese and rats toward the bright edge. Hold the button and sweep to lay a line. Fits a tunnel one block tall."},
	{"id": "trap", "name": "Mouse Trap", "kind": "gadget", "qty": 1, "cost": 5,
		"desc": "Stuns an enemy who steps on it. They drop a cheese."},
	{"id": "tnt", "name": "TNT", "kind": "gadget", "qty": 1, "cost": 8,
		"desc": "Blows up Team Blocks and cracks Team Gates. Hit it to light a 2 s fuse. Two blasts break a gate. A Saboteur sets it off from afar."},
	{"id": "teamblock", "name": "Team Block x4", "kind": "gadget", "qty": 4, "cost": 4,
		"desc": "Solid for your team, thin air for enemies. They can't dig it. Placed TNT breaks it, Mobile TNT can't."},
	{"id": "stash", "name": "Team Stash", "kind": "gadget", "qty": 1, "cost": 12, "max": 2,
		"desc": "A bank away from home. Your team puts in and takes out scrap and blocks here (B). 5 TNT blasts break it. What's in it is safe."},
	{"id": "gate", "name": "Team Gate", "kind": "gadget", "qty": 1, "cost": 7,
		"desc": "A door only your team walks through. Two placed TNT blasts break it. Mobile TNT can't."},
	{"id": "dynamite", "name": "Mobile TNT x2", "kind": "gadget", "qty": 2, "cost": 7,
		"desc": "TNT you can throw, 3 s fuse. {place} throws it, {descend} + {place} sets it down. Springs launch it, belts carry it, ice lets it slide. Team Blocks and Gates shrug it off: only placed TNT and siege machines break those."},
	{"id": "impulse", "name": "Impulse Grenade x2", "kind": "gadget", "qty": 2, "cost": 8,
		"desc": "Throws everyone near it away, you too. No damage. {place} throws it. It sticks where it lands. {descend} + {place} drops it at your feet: launch yourself."},
	{"id": "sticky", "name": "Sticky Trap x2", "kind": "gadget", "qty": 2, "cost": 4,
		"desc": "Enemies go half speed on it. Stops rolling TNT."},
	{"id": "pitfall", "name": "Pitfall x2", "kind": "gadget", "qty": 2, "cost": 5,
		"desc": "Looks like grass. Enemies fall through. Dig a hole first, then lay it on top. Solid for your team."},
	{"id": "wallspring", "name": "Wall Spring", "kind": "gadget", "qty": 1, "cost": 6,
		"desc": "Shoves rats and cheese away from its four sides. Sends TNT back too."},
	{"id": "cannon", "name": "Scrap Cannon", "kind": "gadget", "qty": 1, "cost": 26, "max": 2,
		"desc": "Blasts a 3x3x3 hole. {interact} to pilot it, mouse to aim, {dig} to fire (2 scrap a shot). Throws enemies too."},
	{"id": "crane", "name": "Wrecking Crane", "kind": "gadget", "qty": 1, "cost": 30, "max": 2,
		"desc": "Swings a ball through walls. {interact} to pilot it, mouse to turn, {dig} to swing. Faster hits harder."},
	{"id": "dozer", "name": "Bulldozer", "kind": "gadget", "qty": 1, "cost": 28, "max": 2,
		"desc": "Pushes through walls, 3 wide. {interact} to pilot it, {left} / {right} to turn, {dig} to ram. No engine: put conveyors under it."},
	{"id": "scrap_sentry", "name": "Scrap Sentry", "kind": "gadget", "qty": 1, "cost": 50, "max": 3, "menagerie": true,
		"desc": "Shoots machines by itself. The Tinker Wrench repairs it (1 scrap), or upgrades it: twin barrels (75 scrap), then a rotary cannon (150 scrap)."},
	{"id": "glue_sentry", "name": "Glue Sentry", "kind": "gadget", "qty": 1, "cost": 50, "max": 3, "menagerie": true,
		"desc": "Slows machines down. The Tinker Wrench upgrades it: a wide spray (75 scrap), then glue that stays on the ground (150 scrap)."},
	{"id": "stapler_sentry", "name": "Stapler Sentry", "kind": "gadget", "qty": 1, "cost": 45, "max": 3, "menagerie": true,
		"desc": "Pins light machines to the spot for 1.5 s. The Tinker Wrench repairs it, or upgrades it: twin staples (75 scrap), then a storm that pins three (150 scrap)."},
	{"id": "pump_speed", "name": "Pump Speed", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Your Pump Gun bursts machines sooner. 3 tiers. Bosses lose more hp too."},
	{"id": "pump_blast", "name": "Burst Blast", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Machines you pump till they burst blast a wider area. 3 tiers: 4.6, 5.6, then 6.6 blocks."},
	{"id": "wrench_swing", "name": "Wrench Swing", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Your Tinker Wrench hits every machine near the one you strike. 3 tiers: wider and harder each time."},
	{"id": "paperweight", "name": "Paperweight x2", "kind": "gadget", "qty": 2, "cost": 7,
		"desc": "Hangs from a ceiling and squashes enemies who walk under. Reaches 4 blocks down. Rats drop a cheese and lie flat for 1.5 s. Winds back up in 10 s. Your team is safe."},
	{"id": "whiteout", "name": "White-Out x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "Mends cracked blocks and Team Gates, 3x3x3. {place} throws it. A sentry gets 60 hp back."},
	{"id": "jam", "name": "Grape Jam Jar x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "Stops enemy gizmos. {place} throws it: every enemy gizmo within %d blocks sticks for %d s, and enemy rats there are slow for %d s. A bonk from their team cleans one." % [int(Config.JAM_RADIUS), int(Config.JAM_TIME), int(Config.JAM_PAWS_TIME)]},
	{"id": "ice", "name": "Ice x4", "kind": "mat", "qty": 4, "cost": 3,
		"desc": "Slippery block. Place it from your Blocks pocket (3)."},
	{"id": "crystal", "name": "Glow Crystal x2", "kind": "mat", "qty": 2, "cost": 4,
		"desc": "A light for the caves. Place it from your Blocks pocket (3). Dye it with the Colour Brush."},
	{"id": "jetpack", "name": "Jetpack", "kind": "gear", "qty": 1, "cost": 14,
		"desc": "One burst up a cliff or over a trench. {gear} fires it. Half as high with cheese. 5 s to recharge."},
	{"id": "bubbles", "name": "Bubble Shoes", "kind": "gear", "qty": 1, "cost": 10,
		"desc": "Walk on air. {gear} switches them on: stepping off an edge blows a bubble under your feet. 2 scrap a bubble. Each pops after 10 s. Jump to drop off."},
	{"id": "decoy", "name": "Cheese Decoy", "kind": "gadget", "qty": 1, "cost": 12,
		"desc": "Looks like cheese to the other team. Dazes whoever digs it. Works once. Dig your own to take it back."},
	{"id": "teleporter", "name": "Teleporter Set", "kind": "gadget", "qty": 2, "cost": 16, "max": 2,
		"desc": "Your team steps on one pad and comes out at the other. {place} puts down the way in, {place} again the way out. No cheese. 6 s to recharge. Dig one of yours to move it."},
	{"id": "zipline", "name": "Clothesline", "kind": "gadget", "qty": 1, "cost": 10, "max": 3,
		"desc": "A line that carries cheese and rats. {place} pins one end to a block, {place} again the other, up to 28 blocks off. {interact} at the first pin rides it, Jump lets go. Break a pin and everything drops."},
	{"id": "windup", "name": "Wind-up Decoy", "kind": "gadget", "qty": 1, "cost": 14,
		"desc": "A clockwork you that looks like it has cheese. {place} sets it marching the way you face. Bonk it and it blows up. So it does by itself after 20 s."},
	{"id": "squeaker", "name": "Squeaker Pad", "kind": "gadget", "qty": 1, "cost": 15,
		"desc": "Tells your team when an enemy steps on it. A marker shows for 8 s. Works three times."},
	{"id": "magnet", "name": "Magnet", "kind": "gear", "qty": 1, "cost": Config.MAGNET_COST,
		"desc": "Pulls loose cheese and scrap to you from 6 blocks. {gear} switches it on for a moment. Tugs machines too. 5 s to recharge."},
	{"id": "shroombag", "name": "Mushroom Bag", "kind": "gear", "qty": 1, "cost": Config.SHROOM_BAG_COST,
		"desc": "Eat a mushroom any time: 6 s of speed. {gear} eats one. Comes with 5, holds 10. Break mushroom blocks to fill it."},
	{"id": "gloves", "name": "Rat Grapple Gloves", "kind": "gear", "qty": 1, "cost": Config.GLOVES_COST,
		"desc": "Pick up a teammate and throw them. {gear} takes the gloves in hand, {place} grabs. Hold {place} to throw further. Also grabs lit TNT, and loose cheese and scrap 5 blocks off. Jump three times to break free."},
	{"id": "glider", "name": "Paper Airplane", "kind": "gear", "qty": 1, "cost": Config.GLIDER_COST,
		"desc": "Glide when you fall. {gear} opens and closes it. Steer by looking. Cheese makes you sink faster. Springs and cannons send you further."},
	{"id": "shield", "name": "Rat Knight Shield", "kind": "gear", "qty": 1, "cost": 12,
		"desc": "No bonk can touch you for 5 s. {gear} raises it. You're a quarter slower with cheese behind it. 8 s to recharge."},
]

const MATS := ["dirt", "stone", "ice", "obsidian", "crystal"]
const MAT_BLOCK := {"dirt": Blocks.DIRT, "stone": Blocks.STONE, "ice": Blocks.ICE, "obsidian": Blocks.OBSIDIAN, "crystal": Blocks.GLOW}
## Gadgets that can go inside your own team gate (see Blocks.GATE_GADGETS).
const GATE_GADGETS := ["ladder", "spring", "highway", "conveyor", "wallspring"]
## The Workshop's and the Pack's categories, in this order: an item's
## category is its home pocket on the HUD, Consumables (the Gizmos pocket's
## use-up things), or Gear (PlayerController.shop_category,
## the one mapping everything uses).
const SHOP_CATS := ["tools", "blocks", "gizmos", "consumables", "gear", "upgrades", "sandbox"]   # ("sandbox": Free Build only, see Sandbox)
const CAT_NAMES := {"all": "All", "tools": "Tools", "blocks": "Blocks", "gizmos": "Gizmos", "consumables": "Consumables", "gear": "Gear", "upgrades": "Upgrades", "sandbox": "Sandbox"}


static func kit_worth(class_id: String) -> int:
	## What a class's starting kit would cost that class in the Workshop (its own
	## discounts applied), rounded: keeps the four kits about even.
	var cls: Dictionary = CLASSES[class_id]
	var total := 0.0
	var kit: Dictionary = cls["kit"]
	for g: String in kit:
		var item := shop_item(g)
		total += float(price(cls, g, false)) / float(maxi(1, int(item.get("qty", 1)))) * float(kit[g])
	return roundi(total)


static func category(id: String) -> String:
	return PlayerController.shop_category(id)


static func shop_in_order(menagerie := false, sandbox := false) -> Array:
	## SHOP grouped by category (SHOP_CATS order), items keeping their order
	## within a category; anything with no category comes last.
	## Mechanical Menagerie items only show in that mode; Free Build
	## (sandbox) also has them, and the Sandbox's own list after everything.
	var out: Array = []
	var sold := SHOP.filter(func(it: Dictionary) -> bool: return not it.has("menagerie") or bool(it["menagerie"]) == (menagerie or sandbox))
	if sandbox:
		sold = sold + Sandbox.items()
	for cat: String in SHOP_CATS:
		for item: Dictionary in sold:
			if category(String(item["id"])) == cat:
				out.append(item)
	for item: Dictionary in sold:
		if not SHOP_CATS.has(category(String(item["id"]))):
			out.append(item)
	return out


const GADGETS := ["ladder", "spring", "aspring", "highway", "conveyor", "trap", "tnt", "dynamite", "impulse", "sticky", "pitfall", "wallspring", "decoy", "windup", "squeaker", "gate", "teamblock", "stash", "teleporter", "zipline", "cannon", "crane", "dozer", "scrap_sentry", "glue_sentry", "wrench", "pumpgun", "paperweight", "whiteout", "jam", "stapler_sentry", "fan", "grabber", "stickyhand", "catapult", "elbow", "pinwheel", "longhand", "tape"]
const GADGET_NAME := {
	"ladder": "Ladder", "spring": "Spring", "aspring": "Angle Spring", "highway": "Highway", "conveyor": "Conveyor",
	"fan": "Desk Fan", "grabber": "Scissor Grabber", "stickyhand": "Sticky Hand", "catapult": "Binder-Clip Catapult", "tape": "Reinforcing Tape",
	"elbow": "Paper-Towel Elbow", "pinwheel": "Pinwheel", "longhand": "Long Sticky Hand",
	"trap": "Mouse Trap", "tnt": "TNT", "gate": "Team Gate",
	"dynamite": "Mobile TNT", "impulse": "Impulse Grenade", "sticky": "Sticky Trap", "pitfall": "Pitfall", "wallspring": "Wall Spring",
	"cannon": "Scrap Cannon", "crane": "Wrecking Crane", "dozer": "Bulldozer", "teamblock": "Team Block", "stash": "Team Stash",
	"decoy": "Cheese Decoy", "squeaker": "Squeaker Pad", "windup": "Wind-up Decoy", "teleporter": "Teleporter",
	"scrap_sentry": "Scrap Sentry", "glue_sentry": "Glue Sentry", "wrench": "Tinker Wrench", "pumpgun": "Pump Gun",
	"paperweight": "Paperweight", "whiteout": "White-Out", "jam": "Grape Jam Jar", "stapler_sentry": "Stapler Sentry",
	"zipline": "Clothesline",
}


## Upgrades (the Workshop's Upgrades tab): bought in tiers, kept for the match (Rat.upgrades). id -> the tool it upgrades.
const UPGRADES := {"pump_speed": "Pump Gun", "pump_blast": "Pump Gun", "wrench_swing": "Tinker Wrench"}
const UPGRADE_TIERS := 3   # (the Menagerie tool upgrades; each item's own count is tiers_of)


static func tiers_of(id: String) -> int:
	## How many tiers an upgrade has (its "tiers" price list).
	var item := shop_item(id)
	return (item["tiers"] as Array).size() if item.has("tiers") else 0

## Gear: one piece worn at a time in the gear slot (Tab uses it; X on a controller).
const GEAR := {"jetpack": "Jetpack", "shield": "Rat Knight Shield", "bubbles": "Bubble Shoes", "gloves": "Rat Grapple Gloves", "shroombag": "Mushroom Bag", "glider": "Paper Airplane", "magnet": "Magnet"}


static func price(cls: Dictionary, item_id: String, free_mode: bool) -> int:
	## What this class pays for an item (Builders get team gates cheap).
	if free_mode:
		return 0
	var discount: Dictionary = cls.get("discount", {})
	if discount.has(item_id):
		return int(discount[item_id])
	return int(shop_item(item_id).get("cost", 0))


static func describe(id: String) -> String:
	## A workshop item's text with every {key} filled in from the current
	## bindings (keyboard or controller), so a remap changes it too.
	var text := String(shop_item(id).get("desc", ""))
	var keys := {"place": "place", "dig": "dig", "jump": "jump", "descend": "descend", "interact": "interact",
		"left": "move_left", "right": "move_right", "gear": "gear"}
	for k: String in keys:
		text = text.replace("{%s}" % k, Inputs.key_name(String(keys[k])))
	return text


static func shop_item(id: String) -> Dictionary:
	for item: Dictionary in SHOP:
		if item["id"] == id:
			return item
	return Sandbox.item(id) if Sandbox.is_entry(id) else {}


static func gadget_block(id: String, team: int, facing: Vector3) -> int:
	match id:
		"ladder": return Blocks.LADDER
		"zipline": return Blocks.ZIP_ANCHOR
		"spring": return Blocks.SPRING
		"highway": return Blocks.HIGHWAY
		"tnt": return Blocks.TNT
		"trap": return Blocks.TRAP_BLUE if team == 0 else Blocks.TRAP_RED
		"gate": return Blocks.GATE_BLUE if team == 0 else Blocks.GATE_RED
		"teamblock": return Blocks.TEAM_BLUE if team == 0 else Blocks.TEAM_RED
		"stash": return Blocks.STASH_BLUE if team == 0 else Blocks.STASH_RED
		"sticky": return Blocks.STICKY_BLUE if team == 0 else Blocks.STICKY_RED
		"pitfall": return Blocks.PIT_BLUE if team == 0 else Blocks.PIT_RED
		"wallspring": return Blocks.WALL_SPRING
		"decoy": return Blocks.DECOY_BLUE if team == 0 else Blocks.DECOY_RED
		"squeaker": return Blocks.SQUEAK_BLUE if team == 0 else Blocks.SQUEAK_RED
		"cannon": return Blocks.CANNON
		"crane": return Blocks.CRANE
		"dozer": return Blocks.DOZER
		"scrap_sentry": return Blocks.SENTRY_SCRAP
		"glue_sentry": return Blocks.SENTRY_GLUE
		"stapler_sentry": return Blocks.SENTRY_STAPLER
		"paperweight": return Blocks.PAPERWEIGHT_BLUE if team == 0 else Blocks.PAPERWEIGHT_RED
		"conveyor":
			if absf(facing.x) >= absf(facing.z):
				return Blocks.CONV_XP if facing.x >= 0.0 else Blocks.CONV_XN
			return Blocks.CONV_ZP if facing.z >= 0.0 else Blocks.CONV_ZN
		"aspring":
			if absf(facing.x) >= absf(facing.z):
				return Blocks.ASPRING_XP if facing.x >= 0.0 else Blocks.ASPRING_XN
			return Blocks.ASPRING_ZP if facing.z >= 0.0 else Blocks.ASPRING_ZN
		"fan", "grabber", "stickyhand", "catapult", "longhand":
			return Blocks.rube_block(id, facing)
		"elbow":
			return Blocks.elbow_block(facing)
		"pinwheel":
			return Blocks.pinwheel_block(facing)
	return Blocks.AIR
