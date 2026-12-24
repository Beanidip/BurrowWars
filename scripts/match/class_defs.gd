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
		"blurb": "Hauls 3 cheese and digs faster. Super Dig smashes the aimed block twice as hard and chews the 3x3x3 around it. Starts with highways, ladders and pitfalls for a fast, guarded tunnel home.",
		"abilities": [["superdig", "Super Dig", 2.5, 12.0]],
		"kit": {"highway": 8, "ladder": 4, "pitfall": 4},
	},
	"scout": {
		"name": "Scout", "speed": 1.25, "stamina": 100.0, "carry": 2, "brush": 0, "water": 1.0,
		"remote_shop": false, "fly": false,
		"blurb": "Fast, swims at full speed, sniffs out cheese and drops team beacons. Snatching a loose cheese out of the air gives a burst of speed and stamina. Starts with grape jam, an angle spring and a squeaker alarm.",
		"abilities": [["sniff", "Sniff", 6.0, 15.0], ["beacon", "Beacon", 10.0, 10.0]],
		"kit": {"jam": 2, "aspring": 1, "squeaker": 1},
	},
	"builder": {
		"name": "Builder", "speed": 1.0, "stamina": 100.0, "carry": 2, "brush": 0, "water": 0.5,
		"remote_shop": true, "fly": false,
		"blurb": "Patches walls in stone, starts with belts, elbows, team blocks, two gates and tape for a first cheese line, buys team gates cheap and shops from anywhere.",
		"abilities": [["patch", "Patch 3x3", 5.0, 25.0]],
		"discount": {"gate": 3},
		"kit": {"teamblock": 8, "gate": 2, "conveyor": 3, "elbow": 2, "tape": 4},
	},
	"saboteur": {
		"name": "Saboteur", "speed": 1.05, "stamina": 100.0, "carry": 2, "brush": 0, "water": 0.5,
		"remote_shop": false, "fly": false,
		"blurb": "Throws a free Mobile TNT every few seconds, buys TNT, Impulse Grenades and mouse traps cheap, and sets the whole chain off remotely. Starts with TNT, mouse traps, Impulse Grenades and a Cheese Decoy.",
		"abilities": [["detonate", "Detonate", 1.0, 0.0], ["free_tnt", "Free Mobile TNT", Config.SABOTEUR_TNT_CD, Config.SABOTEUR_TNT_STAMINA]],
		"discount": {"tnt": 5, "impulse": 5, "trap": 3},
		"kit": {"tnt": 2, "trap": 2, "impulse": 2, "decoy": 1},
	},
	# Free Build only: handed out by the host/authority, never selectable by a client.
	"maestro": {
		"name": "Chisel Maestro", "speed": 1.3, "stamina": 1000.0, "carry": 6, "brush": 0, "water": 1.0,
		"remote_shop": true, "fly": true,
		"blurb": "Creative class: flight, unlimited materials and gadgets.",
		"abilities": [["detonate", "Detonate", 0.5, 0.0], ["patch", "Patch 3x3", 0.5, 0.0]],
		"kit": {},
	},
}

# Workshop stock. kind "gadget" goes in its home pocket, "mat" to materials, "gear" on the Gear badge.
# Each item's category comes from its pocket (category()), never from this table.
# Descriptions name keys as {action}: describe() fills in the current binding.
const SHOP := [
	{"id": "ladder", "name": "Ladder x3", "kind": "gadget", "qty": 3, "cost": 4,
		"desc": "Climb with {jump}, descend with {descend}. Aim at a ladder's top or bottom half and press {place} to extend the stack that way."},
	{"id": "spring", "name": "Spring", "kind": "gadget", "qty": 1, "cost": 6,
		"desc": "Trampoline. Launches anything that lands on it - friend or foe."},
	{"id": "aspring", "name": "Angle Spring", "kind": "gadget", "qty": 1, "cost": 7,
		"desc": "Launch ramp. Throws anything that lands on it up and forward, toward the bright edge of the square you aim at when you place it."},
	{"id": "fan", "name": "Desk Fan", "kind": "gadget", "qty": 1, "cost": 9,
		"desc": "A wind tunnel 7 blocks long. Carries loose cheese along its stream, lifts a Paper Airplane and pushes rats back. Blows out from a wall, toward the bright edge of a floor square, or straight up when you aim at the square's middle."},
	{"id": "grabber", "name": "Scissor Grabber", "kind": "gadget", "qty": 1, "cost": 9,
		"desc": "An accordion claw. Snatches any cheese that comes within 2 blocks of its front, however fast, and sets it down on the block behind it. Ignores rats."},
	{"id": "stickyhand", "name": "Sticky Hand", "kind": "gadget", "qty": 1, "cost": 8,
		"desc": "A rubber hand on a spool. Slaps onto cheese passing within 2 blocks of its front and flicks it back over the spool - and yanks in any rat that jumps or falls past."},
	{"id": "catapult", "name": "Binder-Clip Catapult", "kind": "gadget", "qty": 1, "cost": 10, "max": 10,
		"desc": "A big binder clip. Catches the first cheese, Moon Cheese, rat, Mobile TNT or small machine that lands on it, holds it for 1.2 s, then SNAPs it high and steep toward the arrow - over walls and pits. A rat in its jaws can jump out."},
	{"id": "elbow", "name": "Paper-Towel Elbow x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "Half a paper-towel tube laid on the floor. Cheese that rolls onto it, from any side, comes out toward the bright edge at the same speed - corners stop costing momentum. Rats riding it are steered the same way."},
	{"id": "pinwheel", "name": "Pinwheel x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "A paper pinwheel on the floor that works like a conveyor belt, but sideways: whatever lands on it (cheese, rats, machines) is carried to the left of the way you placed it, the next one to the right, then left again. One feed splits into two lanes."},
	{"id": "longhand", "name": "Long Sticky Hand", "kind": "gadget", "qty": 1, "cost": 10,
		"desc": "A big sticky hand on a long rubber band. Reaches 5 blocks any way but straight ahead (it needs a clear line) to slap loose cheese or Moon Cheese and sets it down just in front of itself, moving the way it faces. Cheese only: it ignores rats."},
	{"id": "tape", "name": "Reinforcing Tape x4", "kind": "gadget", "qty": 4, "cost": 4, "max": 16,
		"desc": "Masking tape for your own gizmos (springs, belts, fans, grabbers, sticky hands, catapults, clotheslines, teleporters). Aim at one and use it: enemies need 2x the hits to break it, blasts and machines 2.5x. Once per gizmo."},
	{"id": "highway", "name": "Highway x4", "kind": "gadget", "qty": 4, "cost": 5,
		"desc": "Plank road, laid on the floor you aim at. Rats run 60% faster on it, even hauling cheese."},
	{"id": "conveyor", "name": "Conveyor x3", "kind": "gadget", "qty": 3, "cost": 6,
		"desc": "A thin belt laid on the floor you aim at: low enough to work in a tunnel one block tall. Runs toward the bright edge of your target square; hold the button and sweep along the floor to lay a line."},
	{"id": "trap", "name": "Mouse Trap", "kind": "gadget", "qty": 1, "cost": 5,
		"desc": "Snaps on enemy rats: short stun and they drop a cheese."},
	{"id": "tnt", "name": "TNT", "kind": "gadget", "qty": 1, "cost": 8,
		"desc": "Hit it to light a 2 s fuse. Blows up Team Blocks and cracks Team Gates (two blasts break one). Saboteurs detonate remotely. Chains."},
	{"id": "teamblock", "name": "Team Block x4", "kind": "gadget", "qty": 4, "cost": 4,
		"desc": "A block in team colours: solid floor or wall for your team, thin air for enemies (and nothing they can dig). Placed TNT blows it up; Mobile TNT can't. Dig it to take it back."},
	{"id": "stash", "name": "Team Stash", "kind": "gadget", "qty": 1, "cost": 12, "max": 2,
		"desc": "Place it anywhere outside the bases. Your team deposits and takes scrap, dirt, stone, ice, obsidian and crystal here (or at base) with B. Only 5 TNT blasts break it - and the shared pool survives."},
	{"id": "gate", "name": "Team Gate", "kind": "gadget", "qty": 1, "cost": 7,
		"desc": "See-through door. Your team walks through. Two placed-TNT blasts (or ten wrecking-ball hits) break it - Mobile TNT can't; cracks show the damage."},
	{"id": "dynamite", "name": "Mobile TNT x2", "kind": "gadget", "qty": 2, "cost": 7,
		"desc": "Bouncy dynamite stick, 3 s fuse: a TNT blast wherever it ends up (Team Blocks and Gates shrug it off: only placed TNT and siege machines break those). {place} throws it, {descend} + {place} sets it down gently. Springs launch it, conveyors carry it, ice lets it slide."},
	{"id": "impulse", "name": "Impulse Grenade x2", "kind": "gadget", "qty": 2, "cost": 8,
		"desc": "{place} throws it; it sticks to whatever it hits - ground, wall or rat (springs and wall springs bounce it on, conveyors carry it along) - and a moment later bursts, throwing everyone near it away (you too), with loose cheese, dynamite and wind-ups. It damages nothing and nobody drops cheese. {descend} + {place} drops it at your feet: launch yourself."},
	{"id": "sticky", "name": "Sticky Trap x2", "kind": "gadget", "qty": 2, "cost": 4,
		"desc": "Glue pad. Enemy rats wade through at half speed; rolling dynamite stops dead."},
	{"id": "pitfall", "name": "Pitfall x2", "kind": "gadget", "qty": 2, "cost": 5,
		"desc": "Fake turf: lay it over a hole (dig one first). Solid for your team, a hole for everyone and everything else."},
	{"id": "wallspring", "name": "Wall Spring", "kind": "gadget", "qty": 1, "cost": 6,
		"desc": "Sideways bumper block. Its four sides (north, south, east, west) shove away any rat or cheese beside them, and fling back dynamite that runs into it. Its corners do nothing."},
	{"id": "cannon", "name": "Scrap Cannon", "kind": "gadget", "qty": 1, "cost": 26, "max": 2,
		"desc": "{interact} to pilot it, mouse to aim, {dig} to fire (2 scrap a shot). Blasts a 3x3x3 hole - 3 dig hits in the middle - and throws enemies near it."},
	{"id": "crane", "name": "Wrecking Crane", "kind": "gadget", "qty": 1, "cost": 30, "max": 2,
		"desc": "{interact} to pilot it, mouse to turn, {dig} to pump the swing. The ball smashes through block after block; the faster it swings, the harder it hits."},
	{"id": "dozer", "name": "Bulldozer", "kind": "gadget", "qty": 1, "cost": 28, "max": 2,
		"desc": "{interact} to pilot it, {left} / {right} to turn it, {dig} to ram the blade: 3 wide, 2 high. Has no engine - feed it conveyors."},
	{"id": "scrap_sentry", "name": "Scrap Sentry", "kind": "gadget", "qty": 1, "cost": 50, "max": 3, "menagerie": true,
		"desc": "An automatic turret that shoots scrap at automatons. Whack it with the Tinker Wrench to repair it (1 scrap) or, in full repair, upgrade it: twin barrels (75 scrap), then a rotary cannon (150 scrap)."},
	{"id": "glue_sentry", "name": "Glue Sentry", "kind": "gadget", "qty": 1, "cost": 50, "max": 3, "menagerie": true,
		"desc": "Sprays glue that slows automatons down. Upgrade with the Tinker Wrench: a wide spray (75 scrap), then glue that pools on the ground and keeps slowing everything that walks through (150 scrap)."},
	{"id": "stapler_sentry", "name": "Stapler Sentry", "kind": "gadget", "qty": 1, "cost": 45, "max": 3, "menagerie": true,
		"desc": "Fires metal staples at automatons: a hit pins a lightweight machine (a Hound, Pouncer Cat, Cheese Fox, Clamper, Inkling or Clockwork Rat) to the spot for 1.5 s; heavy ones only take the hit. Whack it with the Tinker Wrench to repair it, or in full repair to upgrade it: twin staples (75 scrap), then a staple storm that pins three at once for 2 s (150 scrap)."},
	{"id": "pump_speed", "name": "Pump Speed", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Upgrades your Pump Gun, 3 tiers: each tier pumps faster and swells a machine more with every pump, so it bursts sooner - and a boss loses more hp each time you blow it up."},
	{"id": "pump_blast", "name": "Burst Blast", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Upgrades your Pump Gun, 3 tiers: a machine you pump till it bursts blasts a wider area round it (3.6 blocks, then 4.6, 5.6, 6.6) and hits harder each tier."},
	{"id": "wrench_swing", "name": "Wrench Swing", "kind": "upgrade", "qty": 1, "cost": Config.MM_UP_COST[0], "tiers": Config.MM_UP_COST, "menagerie": true,
		"desc": "Upgrades your Tinker Wrench, 3 tiers: every whack also hits the machines round the one you strike (a wider swing each tier), throws them all back harder and does more damage."},
	{"id": "paperweight", "name": "Paperweight x2", "kind": "gadget", "qty": 2, "cost": 7,
		"desc": "A glass paperweight hung from a ceiling: aim at the underside of a block. An enemy rat or an automaton walking under it brings it down, up to 4 blocks, and is squished flat for 1.5 s: enemy rats drop a cheese, machines take a hit. It winds back up to the ceiling over 10 s and waits again. Your own team walks under it safely."},
	{"id": "whiteout", "name": "White-Out x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "A bottle of correction fluid. {place} throws it; where it splashes, every cracked block and Team Gate in a 3x3x3 patch is as good as new, and a battered sentry gets 60 hp back."},
	{"id": "jam", "name": "Grape Jam Jar x2", "kind": "gadget", "qty": 2, "cost": 6,
		"desc": "A little jar of grape jam. {place} throws it; it shatters on the first thing it hits and gums up every enemy gizmo within %d blocks for %d s: springs stick flat, belts stop, fans, arms and catapults hold still. They are not hurt, and one bonk from their own team wipes one clean. Enemy rats in the splash get sticky paws (slower for %d s)." % [int(Config.JAM_RADIUS), int(Config.JAM_TIME), int(Config.JAM_PAWS_TIME)]},
	{"id": "ice", "name": "Ice x4", "kind": "mat", "qty": 4, "cost": 3,
		"desc": "Slippery block. Flip to it in your Blocks pocket (3), place with right mouse."},
	{"id": "crystal", "name": "Glow Crystal x2", "kind": "mat", "qty": 2, "cost": 4,
		"desc": "A white crystal that glows and lights the cave round it. Flip to it in your Blocks pocket (3) and place it, then dye it any colour with the Colour Brush. Digging a crystal, any colour, gives you a white one back."},
	{"id": "jetpack", "name": "Jetpack", "kind": "gear", "qty": 1, "cost": 14,
		"desc": "Wear it, then press {gear}: a burst of thrust lifts you over trenches and up cliffs, half as high while you carry cheese. 5 s to cool down after each burst. One piece of gear at a time."},
	{"id": "bubbles", "name": "Bubble Shoes", "kind": "gear", "qty": 1, "cost": 10,
		"desc": "Press {gear} to switch them on or off. While on, stepping off an edge blows a bubble under your feet instead of falling: a bridge as you walk, each bubble 2 scrap, popping after 10 s. Jump to drop off on purpose. One piece of gear at a time."},
	{"id": "decoy", "name": "Cheese Decoy", "kind": "gadget", "qty": 1, "cost": 12,
		"desc": "Looks exactly like Golden Cheese - even its name, to the other team. An enemy who digs it gets a face full of stink and is dazed. Single use. Dig your own to take it back."},
	{"id": "teleporter", "name": "Teleporter Set", "kind": "gadget", "qty": 2, "cost": 16, "max": 2,
		"desc": "A one-way pair of pads. {place} puts down the entrance, then {place} again the exit. Your team stands on the entrance for half a second and pops out at the exit; then it recharges for 6 s. Cheese can't go through. One set per rat: dig a pad of yours to pick it up and move it; if one gets broken, buying tops you up for half price."},
	{"id": "zipline", "name": "Clothesline", "kind": "gadget", "qty": 1, "cost": 10, "max": 3,
		"desc": "A clothespin zip-line. {place} sticks the first pushpin in a block face, then {place} again the far end, up to 28 blocks away with a clear run between. Loose cheese that touches the first pin or the twine is pinched and carried along; rats jump into the twine (or press {interact} at the first pin) to ride, and let go with Jump. Downhill is fast; flat or a little uphill a spool winds you along. One Cheese Express gizmo. Break either pin and everything on the line drops."},
	{"id": "windup", "name": "Wind-up Decoy", "kind": "gadget", "qty": 1, "cost": 14,
		"desc": "A clockwork rat in your colours, wearing your name and holding a Golden Cheese high. {place} sets it marching the way you face: it hops up steps, turns at walls and drops crumbs like a real carrier. An enemy who bonks it gets a TNT blast. Left alone it goes off after 20 s."},
	{"id": "squeaker", "name": "Squeaker Pad", "kind": "gadget", "qty": 1, "cost": 15,
		"desc": "An alarm on the floor: when an enemy steps on it, it squeaks for everyone nearby and drops a beacon your team sees for 8 s. Three squeaks, then it's spent."},
	{"id": "magnet", "name": "Magnet", "kind": "gear", "qty": 1, "cost": Config.MAGNET_COST,
		"desc": "An office horseshoe magnet. Press {gear}: for a moment every loose scrap and dropped cheese within 6 blocks flies straight to you, and the clockwork machines near you are tugged off balance toward you (onto your Pitfalls, under your Paperweights). 5 s to recharge. One piece of gear at a time."},
	{"id": "shroombag", "name": "Mushroom Bag", "kind": "gear", "qty": 1, "cost": Config.SHROOM_BAG_COST,
		"desc": "Comes with 5 mushrooms and holds up to 10. Breaking mushroom blocks fills it (instead of the boost there and then). Press {gear} to eat one: 6 s of faster running and quick stamina. One piece of gear at a time."},
	{"id": "gloves", "name": "Rat Grapple Gloves", "kind": "gear", "qty": 1, "cost": Config.GLOVES_COST,
		"desc": "Press {gear} to take them in hand, then {place} beside a teammate picks them up (enemies can't be grabbed) - or a lit Mobile TNT stick, Impulse Grenade or Wind-up Decoy (anyone's: the fuse keeps burning), or yanks loose cheese, scrap or a stash up to 5 blocks off into your arms. Hold {place} to charge a throw - an arc shows where it'll land - and let go to throw. After letting go, 5 s before you can pick anyone up again. You walk a bit slower while carrying; they keep any cheese, and can break free by pressing jump three times quickly. One piece of gear at a time."},
	{"id": "glider", "name": "Paper Airplane", "kind": "gear", "qty": 1, "cost": Config.GLIDER_COST,
		"desc": "Folded from a map. Two states: press {gear} to OPEN it - every fall becomes a glide that you steer by looking - and {gear} again to CLOSE it for an ordinary fall (and your double jump). Leap off a peak, a counter or a bumper and sail across the arena. Carrying cheese makes the glide much steeper - good for an escape, not for crossing the map. Springs, cannons and Low Gravity send it further. One piece of gear at a time."},
	{"id": "shield", "name": "Rat Knight Shield", "kind": "gear", "qty": 1, "cost": 12,
		"desc": "Wear it, then press {gear} to raise it for 5 s: bonks and cannonballs bounce off, so nobody knocks the cheese out of your paws. Hauling cheese behind it you move a quarter slower. 8 s to ready it again. One piece of gear at a time."},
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
