# Balance chart

Every number that shapes how Burrow Wars plays, what it does, and where to change it.
**Generated from the code** by `tools/balance_sheet.py`: after changing a value, run
`python3 tools/balance_sheet.py` and this chart (and `docs/balance.csv`, the same rows for a
spreadsheet, with a Notes column) shows what the game really uses.

- **Value** is exactly as written in the code. Speeds are blocks per second; times are seconds.
- **In play** is worked out from the values where it helps (heights, times, rates).
- **Where** is the file and line to edit. Change the value, save, and the game uses it next run.
- Online, the server's values win: players only see a change once your server runs it.

## Contents

- [Workshop prices](#workshop-prices)
- [Classes](#classes)
- [Block toughness](#block-toughness)
- [Economy and scrap](#economy-and-scrap)
- [Movement and stamina](#movement-and-stamina)
- [Digging and building](#digging-and-building)
- [Cheese, bonks and raids](#cheese-bonks-and-raids)
- [Traps and tricks](#traps-and-tricks)
- [Explosives](#explosives)
- [Gear](#gear)
- [Siege machines](#siege-machines)
- [Bots](#bots)
- [Map](#map)
- [Map gizmos](#map-gizmos)
- [Rulez (match rules)](#rulez-match-rules)
- [Online: server checks (change with care)](#online-server-checks-change-with-care)
- [Rulez sliders](#rulez-sliders)
- [Written into the code](#written-into-the-code)

## Workshop prices

In `scripts/match/class_defs.gd` (`SHOP`): **cost** is scrap for one purchase of **qty** pieces; **max** caps how many you can hold
(otherwise 10). Builders pay less for some items (see Classes). The category is the item's
pocket (`PlayerController.shop_category`). Tool upgrades list their three tier prices; *Menagerie* items are only sold there.

| Item | Category | Cost | Qty | Scrap each | Max | What it does | Line |
|---|---|---:|---:|---:|---:|---|---:|
| Team Block x4 | blocks | 4 | 4 | 1.0 | - | Solid for your team, thin air for enemies. They can't dig it. Placed TNT breaks it, Mobile TNT can't. | 89 |
| Team Gate | blocks | 7 | 1 | 7.0 | - | A door only your team walks through. Two placed TNT blasts break it. Mobile TNT can't. | 93 |
| Ice x4 | blocks | 3 | 4 | 0.8 | - | Slippery block. Place it from your Blocks pocket (3). | 129 |
| Glow Crystal x2 | blocks | 4 | 2 | 2.0 | - | A light for the caves. Place it from your Blocks pocket (3). Dye it with the Colour Brush. | 131 |
| Ladder x3 | gizmos | 4 | 3 | 1.3 | - | Climb with {jump}, go down with {descend}. Aim at a ladder and press {place} to make it longer. | 59 |
| Spring | gizmos | 6 | 1 | 6.0 | - | Launches whatever lands on it. Friend or foe. | 61 |
| Angle Spring | gizmos | 6 | 1 | 6.0 | - | Throws what lands on it 9 blocks toward the bright edge. Rats, cheese and Moon Cheese. | 63 |
| Desk Fan | gizmos | 9 | 1 | 9.0 | - | Blows cheese, gliders and enemies 7 blocks along. Put it on a wall, or on the floor toward the bright edge. Aim at the middle of a square to blow straight up. | 65 |
| Scissor Grabber | gizmos | 9 | 1 | 9.0 | - | Catches cheese in front and puts it down behind. Reaches 2 blocks. Ignores rats. | 67 |
| Sticky Hand | gizmos | 8 | 1 | 8.0 | - | Grabs passing cheese and flicks it back over itself. Reaches 2 blocks in front. Yanks in rats that jump past. | 69 |
| Binder-Clip Catapult | gizmos | 10 | 1 | 10.0 | 10 | Throws whatever lands on it high over walls. Takes cheese, Moon Cheese, rats, TNT and small machines. Holds it 1.2 s, then snaps it toward the arrow. A rat can jump out. | 71 |
| Paper-Towel Elbow x2 | gizmos | 6 | 2 | 3.0 | - | Turns a corner without losing speed. Cheese that rolls in comes out toward the bright edge. | 73 |
| Pinwheel x2 | gizmos | 6 | 2 | 3.0 | - | Splits one belt into two. Sends the first thing left, the next one right, and so on. | 75 |
| Long Sticky Hand | gizmos | 10 | 1 | 10.0 | - | Reaches 5 blocks and brings cheese to its front. Moon Cheese too. Needs a clear line. Works any way but straight ahead. Ignores rats. | 77 |
| Reinforcing Tape x4 | gizmos | 4 | 4 | 1.0 | 16 | Your gizmo takes 2x the hits. Aim at one of yours and use it. Once per gizmo. | 79 |
| Highway x4 | gizmos | 5 | 4 | 1.2 | - | Run 60% faster on it, with cheese too. Lay it on the floor you aim at. | 81 |
| Conveyor x3 | gizmos | 6 | 3 | 2.0 | - | Carries cheese and rats toward the bright edge. Hold the button and sweep to lay a line. Fits a tunnel one block tall. | 83 |
| Mouse Trap | gizmos | 5 | 1 | 5.0 | - | Stuns an enemy who steps on it. They drop a cheese. | 85 |
| TNT | gizmos | 8 | 1 | 8.0 | - | Blows up Team Blocks and cracks Team Gates. Hit it to light a 2 s fuse. Two blasts break a gate. A Saboteur sets it off from afar. | 87 |
| Team Stash | gizmos | 12 | 1 | 12.0 | 2 | A bank away from home. Your team puts in and takes out scrap and blocks here (B). 5 TNT blasts break it. What's in it is safe. | 91 |
| Mobile TNT x2 | gizmos | 7 | 2 | 3.5 | - | TNT you can throw, 3 s fuse. {place} throws it, {descend} + {place} sets it down. Springs launch it, belts carry it, ice lets it slide. Team Blocks and Gates shrug it off: only placed TNT and siege machines break those. | 95 |
| Impulse Grenade x2 | gizmos | 8 | 2 | 4.0 | - | Throws everyone near it away, you too. No damage. {place} throws it. It sticks where it lands. {descend} + {place} drops it at your feet: launch yourself. | 97 |
| Sticky Trap x2 | gizmos | 4 | 2 | 2.0 | - | Enemies go half speed on it. Stops rolling TNT. | 99 |
| Pitfall x2 | gizmos | 5 | 2 | 2.5 | - | Looks like grass. Enemies fall through. Dig a hole first, then lay it on top. Solid for your team. | 101 |
| Wall Spring | gizmos | 6 | 1 | 6.0 | - | Shoves rats and cheese away from its four sides. Sends TNT back too. | 103 |
| Scrap Cannon | gizmos | 26 | 1 | 26.0 | 2 | Blasts a 3x3x3 hole. {interact} to pilot it, mouse to aim, {dig} to fire (2 scrap a shot). Throws enemies too. | 105 |
| Wrecking Crane | gizmos | 30 | 1 | 30.0 | 2 | Swings a ball through walls. {interact} to pilot it, mouse to turn, {dig} to swing. Faster hits harder. | 107 |
| Bulldozer | gizmos | 28 | 1 | 28.0 | 2 | Pushes through walls, 3 wide. {interact} to pilot it, {left} / {right} to turn, {dig} to ram. No engine: put conveyors under it. | 109 |
| Scrap Sentry | gizmos (Menagerie) | 50 | 1 | 50.0 | 3 | Shoots machines by itself. The Tinker Wrench repairs it (1 scrap), or upgrades it: twin barrels (75 scrap), then a rotary cannon (150 scrap). | 111 |
| Glue Sentry | gizmos (Menagerie) | 50 | 1 | 50.0 | 3 | Slows machines down. The Tinker Wrench upgrades it: a wide spray (75 scrap), then glue that stays on the ground (150 scrap). | 113 |
| Stapler Sentry | gizmos (Menagerie) | 45 | 1 | 45.0 | 3 | Pins light machines to the spot for 1.5 s. The Tinker Wrench repairs it, or upgrades it: twin staples (75 scrap), then a storm that pins three (150 scrap). | 115 |
| Paperweight x2 | gizmos | 7 | 2 | 3.5 | - | Hangs from a ceiling and squashes enemies who walk under. Reaches 4 blocks down. Rats drop a cheese and lie flat for 1.5 s. Winds back up in 10 s. Your team is safe. | 123 |
| White-Out x2 | gizmos | 6 | 2 | 3.0 | - | Mends cracked blocks and Team Gates, 3x3x3. {place} throws it. A sentry gets 60 hp back. | 125 |
| Grape Jam Jar x2 | gizmos | 6 | 2 | 3.0 | - |  | 127 |
| Cheese Decoy | gizmos | 12 | 1 | 12.0 | - | Looks like cheese to the other team. Dazes whoever digs it. Works once. Dig your own to take it back. | 137 |
| Teleporter Set | gizmos | 16 | 2 | 8.0 | 2 | Your team steps on one pad and comes out at the other. {place} puts down the way in, {place} again the way out. No cheese. 6 s to recharge. Dig one of yours to move it. | 139 |
| Clothesline | gizmos | 10 | 1 | 10.0 | 3 | A line that carries cheese and rats. {place} pins one end to a block, {place} again the other, up to 28 blocks off. {interact} at the first pin rides it, Jump lets go. Break a pin and everything drops. | 141 |
| Wind-up Decoy | gizmos | 14 | 1 | 14.0 | - | A clockwork you that looks like it has cheese. {place} sets it marching the way you face. Bonk it and it blows up. So it does by itself after 20 s. | 143 |
| Squeaker Pad | gizmos | 15 | 1 | 15.0 | - | Tells your team when an enemy steps on it. A marker shows for 8 s. Works three times. | 145 |
| Jetpack | gear | 14 | 1 | 14.0 | - | One burst up a cliff or over a trench. {gear} fires it. Half as high with cheese. 5 s to recharge. | 133 |
| Bubble Shoes | gear | 10 | 1 | 10.0 | - | Walk on air. {gear} switches them on: stepping off an edge blows a bubble under your feet. 2 scrap a bubble. Each pops after 10 s. Jump to drop off. | 135 |
| Magnet | gear | 12 | 1 | 12.0 | - | Pulls loose cheese and scrap to you from 6 blocks. {gear} switches it on for a moment. Tugs machines too. 5 s to recharge. | 147 |
| Mushroom Bag | gear | 25 | 1 | 25.0 | - | Eat a mushroom any time: 6 s of speed. {gear} eats one. Comes with 5, holds 10. Break mushroom blocks to fill it. | 149 |
| Rat Grapple Gloves | gear | 12 | 1 | 12.0 | - | Pick up a teammate and throw them. {gear} takes the gloves in hand, {place} grabs. Hold {place} to throw further. Also grabs lit TNT, and loose cheese and scrap 5 blocks off. Jump three times to break free. | 151 |
| Paper Airplane | gear | 12 | 1 | 12.0 | - | Glide when you fall. {gear} opens and closes it. Steer by looking. Cheese makes you sink faster. Springs and cannons send you further. | 153 |
| Rat Knight Shield | gear | 12 | 1 | 12.0 | - | No bonk can touch you for 5 s. {gear} raises it. You're a quarter slower with cheese behind it. 8 s to recharge. | 155 |
| Pump Speed | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Your Pump Gun bursts machines sooner. 3 tiers. Bosses lose more hp too. | 117 |
| Burst Blast | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Machines you pump till they burst blast a wider area. 3 tiers: 4.6, 5.6, then 6.6 blocks. | 119 |
| Wrench Swing | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Your Tinker Wrench hits every machine near the one you strike. 3 tiers: wider and harder each time. | 121 |

## Classes

In `scripts/match/class_defs.gd` (`CLASSES`). Speed multiplies the base walking speed (5.5 blocks/s).
Abilities are listed as cooldown seconds / stamina cost.

| Class | Speed | Walks at | With 1 / 2 / 3 cheese | Stamina | Carries | Swims | Abilities | Starts with | Notes | Line |
|---|---:|---:|---|---:|---:|---:|---|---|---|---:|
| Digger | 0.85 | 4.7 | 2.4 / 1.9 / 1.4 | 150 | 3 | 0.5 | Super Dig 2.5 s / 12 | highway x 8, ladder x 4, pitfall x 4 | - | 15 |
| Scout | 1.25 | 6.9 | 3.6 / 2.8 / 2.1 | 100 | 2 | 1 | Sniff 6 s / 15; Beacon 10 s / 10 | jam x 2, aspring x 1, squeaker x 1 | - | 22 |
| Builder | 1 | 5.5 | 2.9 / 2.2 / 1.6 | 100 | 2 | 0.5 | Patch 3x3 5 s / 25 | teamblock x 8, gate x 2, conveyor x 3, elbow x 2, tape x 4 | pays less: gate = 3, shops anywhere | 29 |
| Saboteur | 1.05 | 5.8 | 3.0 / 2.3 / 1.7 | 100 | 2 | 0.5 | Detonate 1 s / 0 | tnt x 2, trap x 2, impulse x 2, decoy x 1 | pays less: tnt = 5, impulse = 5, trap = 3 | 37 |
| Chisel Maestro | 1.3 | 7.2 | 3.7 / 2.9 / 2.1 | 1000 | 6 | 1 | Detonate 0.5 s / 0; Patch 3x3 0.5 s / 0 | - | shops anywhere, flies (Free Build only) | 46 |

## Block toughness

In `scripts/world/blocks.gd` (`DEFS`, the second column). Dig time at 3 hits a second; the wrecking ball's
hits per blow come from its own rule (soft blocks in one blow, stone-like in two, obsidian in four).

| Block | Dig hits | Dig time | Wrecking ball blows | Line |
|---|---:|---:|---:|---:|
| Dirt | 2 | 0.67 s | 1 | 37 |
| Grass | 2 | 0.67 s | 1 | 38 |
| Stone | 4 | 1.33 s | 2 | 39 |
| Scrap | 5 | 1.67 s | 2 | 40 |
| Obsidian | 12 | 4.00 s | 4 | 41 |
| Wood | 3 | 1.00 s | 1 | 42 |
| Ice | 2 | 0.67 s | 1 | 43 |
| Water | can't be dug: liquid | - | - | 44 |
| Lava | can't be dug: liquid (sends rats home) | - | - | 45 |
| Golden Cheese | 3 | 1.00 s | 1 | 46 |
| Bedrock | can't be dug: the map floor | - | - | 47 |
| Blue Base | can't be dug: base platform | - | - | 48 |
| Red Base | can't be dug: base platform | - | - | 49 |
| Ruin Brick | 4 | 1.33 s | 2 | 50 |
| Leaves | 1 | 0.33 s | 1 | 51 |
| Mushroom Cap | 1 | 0.33 s | 1 | 52 |
| Mushroom Stem | 1 | 0.33 s | 1 | 53 |
| Glow Crystal | 3 | 1.00 s | 1 | 56 |
| Highway | 2 | 0.67 s | 1 | 57 |
| Ladder | 1 | 0.33 s | 1 | 58 |
| Spring | 2 | 0.67 s | 1 | 59 |
| TNT | 1 | 0.33 s | 1 | 60 |
| Mouse Trap | 1 | 0.33 s | 1 | 61 |
| Conveyor | 2 | 0.67 s | 1 | 63 |
| Team Gate | can't be dug: broken by 10 wrecking-ball hits or 2 TNT blasts (GATE_HP) | - | - | 67 |
| Sticky Trap | 1 | 0.33 s | 1 | 69 |
| Pitfall | 1 | 0.33 s | 1 | 71 |
| Wall Spring | 2 | 0.67 s | 1 | 73 |
| Scrap Cannon | can't be dug: picked up by its owner, not dug | - | - | 74 |
| Wrecking Crane | can't be dug: picked up by its owner, not dug | - | - | 75 |
| Bulldozer | can't be dug: picked up by its owner, not dug | - | - | 76 |
| Team Block | 1 | 0.33 s | 1 | 78 |
| Team Stash | can't be dug: broken by 5 TNT blasts (STASH_BLASTS) | - | - | 120 |
| Bubble | 1 | 0.33 s | 1 | 123 |
| Cheese Decoy | 3 | 1.00 s | 1 | 125 |
| Squeaker Pad | 1 | 0.33 s | 1 | 128 |
| Teleporter Entrance | 1 | 0.33 s | 1 | 132 |
| Teleporter Exit | 1 | 0.33 s | 1 | 134 |
| Setup Wall | can't be dug: - | - | - | 136 |
| Scrap Sentry | 3 | 1.00 s | 1 | 139 |
| Glue Sentry | 3 | 1.00 s | 1 | 140 |
| Paperweight | 1 | 0.33 s | 1 | 142 |
| Stapler Sentry | 3 | 1.00 s | 1 | 145 |
| Angle Spring | 2 | 0.67 s | 1 | 147 |
| Desk Fan | 2 | 0.67 s | 1 | 153 |
| Scissor Grabber | 2 | 0.67 s | 1 | 158 |
| Sticky Hand | 2 | 0.67 s | 1 | 162 |
| Clothesline Pin | 1 | 0.33 s | 1 | 167 |
| Binder-Clip Catapult | 2 | 0.67 s | 1 | 169 |
| Paper Snow | 1 | 0.33 s | 1 | 174 |
| Paper-Towel Elbow | 2 | 0.67 s | 1 | 178 |
| Pinwheel | 2 | 0.67 s | 1 | 182 |
| Long Sticky Hand | 2 | 0.67 s | 1 | 184 |
| Cyan Glow Crystal | 3 | 1.00 s | 1 | 194 |
| Red Glow Crystal | 3 | 1.00 s | 1 | 195 |
| Orange Glow Crystal | 3 | 1.00 s | 1 | 196 |
| Yellow Glow Crystal | 3 | 1.00 s | 1 | 197 |
| Lime Glow Crystal | 3 | 1.00 s | 1 | 198 |
| Green Glow Crystal | 3 | 1.00 s | 1 | 199 |
| Sky Glow Crystal | 3 | 1.00 s | 1 | 200 |
| Blue Glow Crystal | 3 | 1.00 s | 1 | 201 |
| Purple Glow Crystal | 3 | 1.00 s | 1 | 202 |
| Pink Glow Crystal | 3 | 1.00 s | 1 | 203 |
| Magenta Glow Crystal | 3 | 1.00 s | 1 | 204 |

## Economy and scrap

Scrap is the money; cheese banked by either team makes every scrap block worth more.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2` | `BASE_SCRAP_PER_BLOCK` |  | Scrap you get for mining one scrap block, before the multiplier. | `scripts/core/config.gd:208` |
| `1.5` | `GROWTH_BONUS` |  | How fast scrap gains value as cheese is banked. Value = 1 + (cheese banked by both teams / goal) x this. At 1.5, scrap is worth 2.5x by the time a team wins. | `scripts/core/config.gd:535` |
| `10` | `STACK_MAX` |  | Most of one gadget you can carry (a workshop item can set a lower 'max'). | `scripts/core/config.gd:536` |
| `3.5` | `STASH_REACH` |  | How close (blocks) you must stand to a Team Stash to use it. | `scripts/core/config.gd:52` |
| `5` | `STASH_BLASTS` |  | TNT blasts that break a Team Stash. | `scripts/core/config.gd:51` |
| `2.5` | `CHEESE_PER_GOAL` |  | A Cheese Race map always holds at least this many cheese per point of goal (goal 8 -> 20+ cheese). | `scripts/world/map_generator.gd:108` |

## Movement and stamina

Speeds are in blocks per second; 1 block is about one rat tall.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `5.5` | `BASE_SPEED` | see the class table for each class's speed | Walking speed at class speed 1.0 (each class multiplies it). | `scripts/core/config.gd:16` |
| `[1.0, 0.52, 0.4, 0.3]` | `CARRY_SPEED` |  | Speed multiplier while carrying 0, 1, 2 and 3+ cheese. | `scripts/core/config.gd:17` |
| `24.0` | `GRAVITY` |  | How fast everything falls (also sets jump heights). | `scripts/actors/rat.gd:12` |
| `8.3` | `JUMP_SPEED` | jumps 1.4 blocks high | Upward speed of a jump. | `scripts/actors/rat.gd:13` |
| `7.6` | `DOUBLE_JUMP_SPEED` | +1.2 blocks from the top of a jump | Upward speed of the double jump (costs stamina, see below). | `scripts/actors/rat.gd:14` |
| `10.0` | `DOUBLE_JUMP_COST` |  | Stamina a double jump costs. | `scripts/core/config.gd:159` |
| `11.25` | `DASH_SPEED` |  | Speed of a dash burst. | `scripts/actors/rat.gd:15` |
| `25.0` | `DASH_COST` | 4 dashes from a full 100 stamina (6 for the Digger's 150) | Stamina a dash costs when you carry no cheese. | `scripts/core/config.gd:46` |
| `[1.0, 0.5, 0.4, 0.3]` | `DASH_CARRY` |  | Dash strength while carrying 0, 1, 2 and 3+ cheese. | `scripts/core/config.gd:47` |
| `40.0` | `DASH_CARRY_COST` |  | Stamina a dash costs while carrying any cheese. | `scripts/core/config.gd:48` |
| `14.0` | `STAMINA_REGEN` | a 100-stamina rat refills in 7 s | Stamina regained per second (not while dashing). | `scripts/core/config.gd:160` |
| `15.5` | `SPRING_SPEED` | about 5.0 blocks up | How hard a Spring launches whoever lands on it. | `scripts/actors/rat.gd:16` |
| `13.0` | `WALL_SPRING_SPEED` |  | How hard a Wall Spring shoves anyone within a block of it. | `scripts/core/config.gd:57` |
| `12.0` | `SLAM_SPEED` |  | Ground Slam (jump, double jump, jump again in mid-air): the drop starts at least this fast. | `scripts/core/config.gd:155` |
| `1.5` | `SLAM_GRAVITY` |  | Ground Slam: falls this many times harder than a plain fall. | `scripts/core/config.gd:156` |
| `2.5` | `SLAM_RADIUS` |  | Ground Slam: machines within this many blocks of the landing take the splash. | `scripts/core/config.gd:157` |
| `20.0` | `SLAM_DAMAGE` |  | Ground Slam: splash damage at the centre (half at the rim). | `scripts/core/config.gd:158` |
| `0.6` | `POUND_COOLDOWN` |  | Seconds between ground pounds. | `scripts/core/config.gd:154` |

## Digging and building

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `3.0` | `DIG_RATE` | dirt in 0.67 s, stone in 1.33 s | Dig hits per second while holding dig. | `scripts/core/config.gd:8` |
| `4.5` | `DIG_REACH` |  | How far (blocks) you can dig, build and bonk from your eyes. | `scripts/core/config.gd:9` |
| `12` | `OBSIDIAN_HITS` |  | Dig hits to break obsidian (other blocks are in the block table below). | `scripts/world/blocks.gd:29` |
| `4.0` | `CHISEL_RATE` |  | Chisel edits (one microvoxel each) per second. | `scripts/core/config.gd:540` |
| `9` | `PANTOGRAPH_MAX` |  | Biggest blueprint the pantograph copies, in blocks per side. | `scripts/core/config.gd:570` |

## Cheese, bonks and raids

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2.0` | `BONK_COOLDOWN` |  | Seconds between your bonks. | `scripts/core/config.gd:21` |
| `2.4` | `BONK_RANGE` |  | How close (blocks) a rat must be to bonk it. | `scripts/core/config.gd:41` |
| `7.0` | `BONK_PUSH` |  | How hard a bonk shoves the bonked rat away (x Launch Power). | `scripts/core/config.gd:42` |
| `5.0` | `BONK_POP` |  | How high a bonk pops the bonked rat (x Launch Power). | `scripts/core/config.gd:43` |
| `2.0` | `BONK_PICKUP_LOCK` |  | Seconds a bonked rat can't pick its dropped cheese back up. | `scripts/core/config.gd:45` |
| `3.0` | `RAID_TIME` |  | Seconds you stand in the enemy base to steal one cheese they banked (a defender in their base stops it). | `scripts/core/config.gd:20` |
| `2.0` | `LOBBY_LAUNCH` |  | In the playground lobby, bonks and cannonballs throw rats this many times harder. | `scripts/core/config.gd:44` |
| `1.4` | `CRUMB_EVERY` |  | Blocks a cheese carrier walks between the crumbs they drop. | `scripts/core/config.gd:149` |
| `25.0` | `CRUMB_TIME` |  | Seconds a crumb stays on the ground. | `scripts/core/config.gd:150` |

## Traps and tricks

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `5` | `TRAP_HITS_OWN` |  | Dig hits for a team to clear its own trap. | `scripts/core/config.gd:49` |
| `15` | `TRAP_HITS_ENEMY` |  | Dig hits for the other team to clear a trap (a blast counts too). | `scripts/core/config.gd:50` |
| `1.5` | `DECOY_STUN` |  | Seconds an enemy is dazed after digging a Cheese Decoy. | `scripts/core/config.gd:131` |
| `3` | `SQUEAKER_USES` |  | Squeaks before a Squeaker Pad is spent. | `scripts/core/config.gd:132` |
| `2.0` | `SQUEAKER_REST` |  | Seconds between squeaks from one pad. | `scripts/core/config.gd:133` |
| `8.0` | `SQUEAKER_MARK` |  | Seconds the beacon a squeak drops for its team lasts. | `scripts/core/config.gd:134` |
| `20.0` | `WINDUP_FUSE` |  | Seconds a Wind-up Decoy marches before going off by itself. | `scripts/core/config.gd:151` |
| `1.5` | `BLINK` |  | Seconds of '!!' warning before a Wind-up goes off by itself. | `scripts/match/windup.gd:17` |
| `8` | `WINDUP_MAX_ACTIVE` |  | Wind-ups marching at once (both teams). | `scripts/core/config.gd:152` |
| `0.5` | `TELE_WAIT` |  | Seconds standing on a charged teleporter entrance before it sends you. | `scripts/core/config.gd:135` |
| `6.0` | `TELE_CHARGE` | one trip every 6.5 s per entrance | Seconds an entrance recharges after each trip. | `scripts/core/config.gd:148` |

## Explosives

Blast power is in dig hits at the centre, falling to nothing at the radius.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2.9` | `TNT_RADIUS` |  | Placed TNT: blast radius in blocks. | `scripts/core/config.gd:543` |
| `10.0` | `TNT_POWER` |  | Placed TNT: dig hits at the centre. | `scripts/core/config.gd:544` |
| `2.4` | `DYNAMITE_RADIUS` |  | Mobile TNT: blast radius in blocks. | `scripts/core/config.gd:545` |
| `6.5` | `DYNAMITE_POWER` |  | Mobile TNT: dig hits at the centre. | `scripts/core/config.gd:546` |
| `3.0` | `DYNAMITE_FUSE` |  | Mobile TNT: seconds from throw to boom. | `scripts/core/config.gd:547` |
| `12.0` | `DYNAMITE_THROW_SPEED` |  | Mobile TNT and Impulse Grenades: how hard they're thrown. | `scripts/core/config.gd:548` |
| `16` | `DYNAMITE_MAX_ACTIVE` |  | Sticks and grenades in the air at once (everyone together). | `scripts/core/config.gd:549` |
| `0.4` | `IMPULSE_FUSE` |  | Impulse Grenade: seconds from sticking to bursting. | `scripts/core/config.gd:550` |
| `2.5` | `IMPULSE_FLIGHT` |  | Impulse Grenade: bursts in mid-air after this long if it hits nothing. | `scripts/core/config.gd:551` |
| `4.0` | `IMPULSE_RADIUS` |  | Impulse Grenade: blocks it pushes things within. | `scripts/core/config.gd:552` |
| `13.0` | `IMPULSE_PUSH` |  | Impulse Grenade: speed it throws a rat at right beside it (half at the edge). | `scripts/core/config.gd:553` |
| `8.0` | `IMPULSE_LIFT` |  | Impulse Grenade: extra upward speed, scaled the same way. | `scripts/core/config.gd:554` |
| `14.0` | `IMPULSE_MAX_UP` | about 4.1 blocks up at most | Impulse Grenade: the most upward speed it can give. | `scripts/core/config.gd:555` |
| `0.6` | `IMPULSE_CARRY` |  | Impulse Grenade: a cheese carrier is pushed this much as hard. | `scripts/core/config.gd:556` |
| `10` | `GATE_HP` |  | Hits a Team Gate takes before breaking: wrecking ball hits count 1, a TNT blast 5. | `scripts/core/config.gd:18` |

## Gear

One piece worn at a time; the gear button (Tab; X on a controller) uses it.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `1.1` | `JETPACK_TIME` |  | Jetpack: seconds of thrust per use. | `scripts/core/config.gd:115` |
| `9.0` | `JETPACK_LIFT` | about 12 blocks of climb per burn | Jetpack: upward speed while thrusting. | `scripts/core/config.gd:116` |
| `5.0` | `JETPACK_COOLDOWN` |  | Jetpack: seconds after the thrust ends before it can fire again. | `scripts/core/config.gd:117` |
| `0.5` | `JETPACK_CARRY` |  | Jetpack: lift while carrying cheese (0.5 = half). | `scripts/core/config.gd:125` |
| `5.0` | `SHIELD_TIME` |  | Rat Knight Shield: seconds it stays raised (bonks and cannonballs bounce off). | `scripts/core/config.gd:126` |
| `8.0` | `SHIELD_COOLDOWN` |  | Rat Knight Shield: seconds after it drops before you can raise it again. | `scripts/core/config.gd:127` |
| `0.75` | `SHIELD_CARRY_SPEED` |  | Rat Knight Shield: speed while raised and carrying cheese. | `scripts/core/config.gd:128` |
| `2` | `BUBBLE_COST` | a 10-block bridge costs 20 scrap | Bubble Shoes: scrap per bubble you step onto. | `scripts/core/config.gd:129` |
| `10.0` | `BUBBLE_TIME` |  | Bubble Shoes: seconds a bubble lasts before it pops. | `scripts/core/config.gd:130` |

## Siege machines

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2` | `CANNON_SCRAP` |  | Scrap Cannon: scrap each shot costs the gunner (free in Free Build and the playground). | `scripts/core/config.gd:563` |
| `2.2` | `CANNON_COOLDOWN` | at most 27 shots a minute | Scrap Cannon: seconds between shots. | `scripts/core/config.gd:557` |
| `24.0` | `CANNON_SPEED` |  | Scrap Cannon: speed of the cannonball (higher = flatter, longer shots). | `scripts/core/config.gd:558` |
| `14.0` | `SHOT_GRAVITY` |  | Scrap Cannon: how fast cannonballs drop. | `scripts/match/siege.gd:15` |
| `3` | `CANNON_HIT` |  | Scrap Cannon: dig hits on the struck block; the six touching it take 2, the rest of the 3x3x3 take 1. | `scripts/core/config.gd:559` |
| `13.0` | `CANNON_PUSH` |  | Scrap Cannon: speed a direct hit throws a rat at. | `scripts/core/config.gd:564` |
| `7.0` | `CANNON_LIFT` |  | Scrap Cannon: the upward part of that throw. | `scripts/core/config.gd:565` |
| `2.6` | `CANNON_SPLASH` |  | Scrap Cannon: blocks from the impact the blast still shoves enemy rats. | `scripts/core/config.gd:566` |
| `2.4` | `CRANE_MIN_SPEED` |  | Wrecking Crane: the ball must swing at least this fast (blocks/s) to do damage. | `scripts/core/config.gd:19` |
| `0.85` | `BALL_KEEP_BROKE` |  | Wrecking Crane: share of its speed the ball keeps after smashing a block to pieces. | `scripts/match/siege.gd:556` |
| `0.6` | `BALL_KEEP_HELD` |  | Wrecking Crane: share it keeps after hitting a block that held (it still goes through). | `scripts/match/siege.gd:557` |
| `3.0` | `CRANE_CABLE` |  | Wrecking Crane: cable length (longer = wider, slower swing). | `scripts/match/siege.gd:13` |
| `2.5` | `CRANE_REACH` |  | Wrecking Crane: boom length (how far out the ball hangs). | `scripts/match/siege.gd:12` |
| `1.0` | `DOZER_COOLDOWN` |  | Bulldozer: seconds between rams. | `scripts/core/config.gd:567` |
| `2` | `DOZER_HIT` |  | Bulldozer: dig hits on each of the 6 blocks (3 wide, 2 high) in front of the blade. | `scripts/core/config.gd:568` |
| `0.45` | `MACHINE_MOVE_TIME` |  | Seconds a machine takes to ride one block along a conveyor. | `scripts/core/config.gd:569` |

## Bots

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `20.0` | `BOT_RAID_GUARDED` |  | Bots give up raiding a base its team has stood guard in for this many seconds. | `scripts/core/config.gd:114` |
| `10` | `BOT_MM_RESERVE` |  | Menagerie: scrap a colony bot keeps back when it buys its own tool upgrades (repairs cost 1 each). | `scripts/core/config.gd:301` |
| `100` | `BOT_MM_POOL_KEEP` |  | Menagerie: a bot upgrading a sentry never draws the colony's shared scrap pool below this. | `scripts/core/config.gd:302` |
| `10.0` | `WINDUP_CHASE` |  | Bots chase a cheese carrier (or a Wind-up that looks like one) within this many blocks. | `scripts/core/config.gd:153` |
| `5` | `SCRAP_REACH` |  | How far (blocks) a bot looks for scrap to mine on the side. | `scripts/actors/bot_brain.gd:10` |
| `40` | `SCRAP_ENOUGH` |  | A bot this rich stops making detours for scrap. | `scripts/actors/bot_brain.gd:12` |

## Map

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `22.0` | `FLAT_RADIUS` |  | Terrain is levelled this far (blocks) around each base. | `scripts/world/map_generator.gd:28` |
| `11` | `CAVE_SYSTEMS` |  | Cave networks per half of the map. | `scripts/world/map_generator.gd:31` |
| `3` | `CAVE_ENTRANCES` |  | Caves per half that climb out to the surface. | `scripts/world/map_generator.gd:32` |
| `4` | `CAVE_LAVA_Y` |  | Cave cells this deep (block height) fill with lava. | `scripts/world/map_generator.gd:33` |
| `8` | `BASE_SIZE` |  | Width of each base platform in blocks. | `scripts/world/map_generator.gd:27` |

## Map gizmos

The gizmos an arena comes with (MapGizmos): broken ones leave a chalk anchor; neutral ones rebuild themselves, team ones wait for a teammate to rebuild them; levers reverse belts or scramble teleporters.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `50.0` | `MAP_ANCHOR_RESPAWN` |  | Seconds before a broken NEUTRAL map gizmo rebuilds itself from its anchor (keep it 45-60, so an arena's hook never stays gone). | `scripts/core/config.gd:889` |
| `3.0` | `MAP_ANCHOR_RETRY` |  | Seconds between tries when a rat or a block stands in the way of that rebuild. | `scripts/core/config.gd:890` |
| `0.5` | `MAP_ANCHOR_REPAIR` |  | Share of the gizmo's Workshop price a rat pays to rebuild an anchor by hand (at least 1 scrap; free with the Tinker Wrench in hand, or with unlimited scrap). | `scripts/core/config.gd:891` |
| `3.5` | `MAP_ANCHOR_REACH` |  | How close (blocks) a rat must be to rebuild an anchor or pull a lever. | `scripts/core/config.gd:892` |
| `6.0` | `MAP_LEVER_CD` |  | Seconds a sabotage lever rests after a pull. | `scripts/core/config.gd:893` |
| `8.0` | `MAP_LEVER_SCRAMBLE` |  | Seconds a lever's teleporter pair is scrambled (no trips) after a pull. | `scripts/core/config.gd:894` |

## Rulez (match rules)

The numbers behind the Rulez that are not sliders. The slider rules are in the next chart. The rules, their defaults and the six official presets are in `scripts/match/rulez.gd` (`Rulez.DEFS`, `Rulez.OFFICIAL`).

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2` | `RULEZ_VERSION` |  | The Rulez data version written into saved presets (2: sliders; first-version presets still load). | `scripts/core/config.gd:498` |
| `15` | `FREE_GIZMO_CAP` |  | Free Gizmos: the usual number of gizmos one rat may have standing (the Free Gizmo Limit rule); placing one more pops its oldest. | `scripts/core/config.gd:499` |
| `3` | `JAM_SPREAD` |  | Grape Jam 'Contagious': the usual number of extra joined gizmos the jam creeps on to (the Contagious Jam Spread rule). | `scripts/core/config.gd:500` |
| `15.0` | `JAM_FLIP_TIME` |  | Grape Jam 'Jelly Flip': the usual seconds a belt, elbow, angle spring or pinwheel runs backwards (the Jelly Flip Time rule). | `scripts/core/config.gd:501` |
| `2` | `JAM_CHEAP_PRICE` |  | 'Cheap Grape Jam' (the Jam Factory preset): what a Grape Jam Jar pack costs. | `scripts/core/config.gd:502` |
| `3.0` | `SUPER_SPRING_HEIGHT` |  | Spring Power the old Super Springs option maps to (x height). | `scripts/core/config.gd:503` |
| `1.1` | `JUMP_MIN_HEIGHT` |  | Whatever Gravity and Jump Height say, a rat's jump clears this many blocks. | `scripts/core/config.gd:504` |
| `0.15` | `CARRY_SPEED_MIN` |  | Carry Slowdown above 100%: a loaded rat never drops below this share of its empty speed. | `scripts/core/config.gd:505` |
| `500` | `START_SCRAP_MAX` |  | The top of the Starting Scrap slider. | `scripts/core/config.gd:357` |
| `0.4` | `SETUP_SCOUT_SHARE` |  | Scouts can cross the setup wall this far into the Setup Phase (30 s of 75, 18 s of 45). | `scripts/core/config.gd:506` |

## Online: server checks (change with care)

Generous on purpose: lag must never cost an honest player more than a rare correction. If you add a new way to move, raise the matching limit.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `Config.MAX_RUN_SPEED + 6.0` | `MAX_SPEED` |  | Fastest (blocks/s) a player's reported movement may be. | `scripts/net/net_server.gd:19` |
| `3.4` | `JUMP_RISE` |  | Highest (blocks) a rat may rise since it last stood on something, from jumps. | `scripts/net/anti_cheat.gd:31` |
| `6.8` | `SPRING_RISE` |  | ...near a spring. | `scripts/net/anti_cheat.gd:32` |
| `11.8` | `JET_RISE` |  | ...extra when wearing a jetpack. | `scripts/net/anti_cheat.gd:34` |
| `1.25` | `RUN_SLACK` |  | Sideways speed allowed, as a multiple of the rat's fastest sprint right now. | `scripts/net/anti_cheat.gd:42` |
| `16.0` | `RUN_BURST` |  | Blocks of sideways movement banked for dashes and reports arriving in a bunch. | `scripts/net/anti_cheat.gd:43` |
| `4.0` | `LAUNCH_GRACE` |  | Seconds after a spring, belt, highway, ice, fan or server push when sideways speed isn't checked. | `scripts/net/anti_cheat.gd:46` |
| `0.5` | `INSIDE_GRACE` |  | Seconds a rat may report itself inside a block before it's put back. | `scripts/net/anti_cheat.gd:27` |
| `8.0` | `STRIKE_LIMIT` |  | Strikes before a dedicated server removes a player. | `scripts/net/anti_cheat.gd:25` |
| `30.0` | `STRIKE_FADE` |  | Seconds for one strike to be forgiven. | `scripts/net/anti_cheat.gd:26` |
| `3` | `SNAP_EVERY` |  | Physics frames between world updates to players (3 = 20 a second). | `scripts/net/net_server.gd:17` |

## Rulez sliders

Each slider on the Rulez screen (Game Setup, the lobby, and the owner's admin panel mid-match): its ends, its
step and its usual value. Change an end or a step in `Config.RULEZ_RANGE`; the usual value is the rule's
`def` in `Rulez.DEFS`.

| Rule | Lowest | Highest | Step | Usual | What it does | Where |
|---|---|---|---|---|---|---|
| Starting Scrap (`start_scrap`) | `0` | `500` | `1` | `6` | Scrap every rat starts the match with. Counts when a match starts. | `scripts/core/config.gd:509` |
| Scrap Multiplier (`scrap_mult`) | `0.25x` | `10.0x` | `0.25` | `1.0x` | Every scrap block dug is worth this many times as much. | `scripts/core/config.gd:510` |
| Workshop Prices (`price_pct`) | `10%` | `300%` | `5` | `100%` | Every Workshop price, as a share of the usual one (never under 1 scrap). | `scripts/core/config.gd:511` |
| Free Gizmo Limit (`free_gizmo_cap`) | `5` | `50` | `1` | `15` | With Free Gizmos on: how many free gizmos one rat may have standing. | `scripts/core/config.gd:512` |
| Gizmo Durability (`gizmo_hits`) | `1hits` | `100hits` | `1` | `12hits` | Hits the other team needs to break a gizmo (twice that with Reinforcing Tape). Its own team always takes it back quickly. | `scripts/core/config.gd:513` |
| Enemy-Break Scrap Refund (`refund_pct`) | `0%` | `200%` | `10` | `100%` | A gizmo broken by the other team pays its builder back this share of what it cost in this match. | `scripts/core/config.gd:514` |
| Grape Jam Time (`jam_time`) | `3s` | `60s` | `1` | `10.0s` | Seconds a jammed gizmo stays stuck. | `scripts/core/config.gd:515` |
| Contagious Jam Spread (`jam_spread`) | `1gizmos` | `12gizmos` | `1` | `3gizmos` | Contagious jam: how many more joined gizmos it creeps on to. | `scripts/core/config.gd:516` |
| Jelly Flip Time (`jam_flip_time`) | `5s` | `60s` | `1` | `15.0s` | Jelly Flip: seconds a gizmo runs backwards. | `scripts/core/config.gd:517` |
| Gravity (`gravity`) | `0.2x` | `2.5x` | `0.1` | `1.0x` | How hard rats, cheese, TNT and siege shots fall. 0.4x is the old Low Gravity. | `scripts/core/config.gd:518` |
| Spring Power (`spring_power`) | `0.5x` | `6.0x` | `0.25` | `1.0x` | How high springs throw rats and cheese. 3x is the old Super Springs. | `scripts/core/config.gd:519` |
| Jump Height (`jump_power`) | `0.75x` | `3.0x` | `0.25` | `1.0x` | How high a rat's own jump and double jump go. A jump always clears one block, however heavy the gravity. | `scripts/core/config.gd:520` |
| Run Speed (`run_speed`) | `0.5x` | `2.0x` | `0.1` | `1.0x` | How fast every rat and bot walks and sprints. | `scripts/core/config.gd:521` |
| Carry Slowdown (`carry_pct`) | `0%` | `200%` | `10` | `100%` | How much carrying cheese slows a rat down: 0% is no slowdown, 200% is twice the usual. | `scripts/core/config.gd:522` |
| Bonk & Blast Knockback (`knockback`) | `0.25x` | `4.0x` | `0.25` | `1.0x` | How far a bonk, a blast or a cannonball throws a rat. | `scripts/core/config.gd:523` |
| Dig Speed (`dig_speed`) | `0.5x` | `4.0x` | `0.25` | `1.0x` | How fast every rat swings when digging. | `scripts/core/config.gd:524` |
| Terrain Durability (`block_toughness`) | `10%` | `500%` | `10` | `100%` | Hits every block takes, as a share of the usual (at least 1). 50% is Paper-Thin Walls. | `scripts/core/config.gd:525` |
| Moon Cheese Drop Interval (`moon_interval`) | `10s` | `180s` | `5` | `60.0s` | Seconds between Moon Cheese drops. | `scripts/core/config.gd:526` |
| Setup Phase (`setup_phase`) | `0s` | `300s` | `15` | `0s` | The match opens with this much building time behind a wall down the middle. Counts when a match starts. | `scripts/core/config.gd:527` |
| Setup Phase Scrap (`setup_scrap`) | `0` | `200` | `5` | `20` | Scrap every rat is handed to build with when a Setup Phase starts. Counts when a match starts. | `scripts/core/config.gd:528` |
| Class Roulette Interval (`roulette_every`) | `30s` | `300s` | `15` | `120.0s` | Seconds between Class Roulette spins. | `scripts/core/config.gd:529` |
| Time Between Events (`event_gap`) | `0.2x` | `3.0x` | `0.1` | `1.0x` | The gaps between meteors, cat paws, blizzards, dog sniffs, mushrooms and cheese rain. Lower is more often: 0.5x is twice as many. | `scripts/core/config.gd:530` |

## Written into the code

These are written straight into the game logic rather than named. Change them there; ask me to
turn any of them into a named setting.

| Value | What | What it does | Where |
|---|---|---|---|
| `6` | Starting scrap | Scrap every rat starts a Cheese Race, Scrap Race or Capture the Cheese with by default (Game Setup's slider changes it, up to START_SCRAP_MAX; the Menagerie uses MM_START_SCRAP). | `scripts/core/config.gd:356` |
| `[7.0, 3.0, 0.0]` | Bot rest times | Seconds bots pause between decisions for Relaxed, Normal and Fierce. | `scripts/ui/main_menu.gd:950` |
| `8` | Default cheese goal | Goal offered in the Cheese Race setup the first time (players can change it, 3-250). | `scripts/core/config.gd:606` |
| `1.6` | Highway speed boost | Speed multiplier while running on a Highway (1.6 = 60% faster). | `scripts/actors/rat.gd:344` |
| `0.5` | Sticky Trap slow | Speed multiplier while stuck in an enemy Sticky Trap. | `scripts/actors/rat.gd:340` |
