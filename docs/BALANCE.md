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
| Team Block x4 | blocks | 4 | 4 | 1.0 | - | A block in team colours: solid floor or wall for your team, thin air for enemies (and nothing they can dig). Placed TNT blows it up; Mobile TNT can't. Dig it to take it back. | 89 |
| Team Gate | blocks | 7 | 1 | 7.0 | - | See-through door. Your team walks through. Two placed-TNT blasts (or ten wrecking-ball hits) break it - Mobile TNT can't; cracks show the damage. | 93 |
| Ice x4 | blocks | 3 | 4 | 0.8 | - | Slippery block. Flip to it in your Blocks pocket (3), place with right mouse. | 129 |
| Glow Crystal x2 | blocks | 4 | 2 | 2.0 | - | A white crystal that glows and lights the cave round it. Flip to it in your Blocks pocket (3) and place it, then dye it any colour with the Colour Brush. Digging a crystal, any colour, gives you a white one back. | 131 |
| Ladder x3 | gizmos | 4 | 3 | 1.3 | - | Climb with {jump}, descend with {descend}. Aim at a ladder's top or bottom half and press {place} to extend the stack that way. | 59 |
| Spring | gizmos | 6 | 1 | 6.0 | - | Trampoline. Launches anything that lands on it - friend or foe. | 61 |
| Angle Spring | gizmos | 7 | 1 | 7.0 | - | Launch ramp. Throws anything that lands on it up and forward, toward the bright edge of the square you aim at when you place it. | 63 |
| Desk Fan | gizmos | 9 | 1 | 9.0 | - | A wind tunnel 7 blocks long. Carries loose cheese along its stream, lifts a Paper Airplane and pushes rats back. Blows out from a wall, toward the bright edge of a floor square, or straight up when you aim at the square's middle. | 65 |
| Scissor Grabber | gizmos | 9 | 1 | 9.0 | - | An accordion claw. Snatches any cheese that comes within 2 blocks of its front, however fast, and sets it down on the block behind it. Ignores rats. | 67 |
| Sticky Hand | gizmos | 8 | 1 | 8.0 | - | A rubber hand on a spool. Slaps onto cheese passing within 2 blocks of its front and flicks it back over the spool - and yanks in any rat that jumps or falls past. | 69 |
| Binder-Clip Catapult | gizmos | 10 | 1 | 10.0 | 10 | A big binder clip. Catches the first cheese, Moon Cheese, rat, Mobile TNT or small machine that lands on it, holds it for 1.2 s, then SNAPs it high and steep toward the arrow - over walls and pits. A rat in its jaws can jump out. | 71 |
| Paper-Towel Elbow x2 | gizmos | 6 | 2 | 3.0 | - | Half a paper-towel tube laid on the floor. Cheese that rolls onto it, from any side, comes out toward the bright edge at the same speed - corners stop costing momentum. Rats riding it are steered the same way. | 73 |
| Pinwheel x2 | gizmos | 6 | 2 | 3.0 | - | A paper pinwheel on the floor that works like a conveyor belt, but sideways: whatever lands on it (cheese, rats, machines) is carried to the left of the way you placed it, the next one to the right, then left again. One feed splits into two lanes. | 75 |
| Long Sticky Hand | gizmos | 10 | 1 | 10.0 | - | A big sticky hand on a long rubber band. Reaches 5 blocks in any direction (it needs a clear line) to slap loose cheese or Moon Cheese and sets it down just in front of itself, moving the way it faces. Cheese only: it ignores rats. | 77 |
| Reinforcing Tape x4 | gizmos | 4 | 4 | 1.0 | 16 | Masking tape for your own gizmos (springs, belts, fans, grabbers, sticky hands, catapults, clotheslines, teleporters). Aim at one and use it: enemies need 3x the hits to break it, blasts and machines 2.5x. Once per gizmo. | 79 |
| Highway x4 | gizmos | 5 | 4 | 1.2 | - | Plank road, laid into the floor you aim at. Rats run 60% faster on it, even hauling cheese. | 81 |
| Conveyor x3 | gizmos | 6 | 3 | 2.0 | - | A thin belt laid on the floor you aim at: low enough to work in a tunnel one block tall. Runs toward the bright edge of your target square; hold the button and sweep along the floor to lay a line. | 83 |
| Mouse Trap | gizmos | 5 | 1 | 5.0 | - | Snaps on enemy rats: short stun and they drop a cheese. | 85 |
| TNT | gizmos | 8 | 1 | 8.0 | - | Hit it to light a 2 s fuse. Blows up Team Blocks and cracks Team Gates (two blasts break one). Saboteurs detonate remotely. Chains. | 87 |
| Team Stash | gizmos | 12 | 1 | 12.0 | 2 | Place it anywhere outside the bases. Your team deposits and takes scrap, dirt, stone, ice and obsidian here (or at base) with B. Only 5 TNT blasts break it - and the shared pool survives. | 91 |
| Mobile TNT x2 | gizmos | 7 | 2 | 3.5 | - | Bouncy dynamite stick, 3 s fuse: a TNT blast wherever it ends up (Team Blocks and Gates shrug it off: only placed TNT breaks those). {place} throws it, {descend} + {place} sets it down gently. Springs launch it, conveyors carry it, ice lets it slide. | 95 |
| Impulse Grenade x2 | gizmos | 8 | 2 | 4.0 | - | {place} throws it; it sticks to whatever it hits - ground, wall or rat (springs and wall springs bounce it on, conveyors carry it along) - and a moment later bursts, throwing everyone near it away (you too), with loose cheese, dynamite and wind-ups. It damages nothing and nobody drops cheese. {descend} + {place} drops it at your feet: launch yourself. | 97 |
| Sticky Trap x2 | gizmos | 4 | 2 | 2.0 | - | Glue pad. Enemy rats wade through at half speed; rolling dynamite stops dead. | 99 |
| Pitfall x2 | gizmos | 5 | 2 | 2.5 | - | Fake turf: lay it over a hole (dig one first). Solid for your team, a hole for everyone and everything else. | 101 |
| Wall Spring | gizmos | 6 | 1 | 6.0 | - | Sideways bumper block. Its four sides (north, south, east, west) shove away any rat or cheese beside them, and fling back dynamite that runs into it. Its corners do nothing. | 103 |
| Scrap Cannon | gizmos | 26 | 1 | 26.0 | 2 | {interact} to pilot it, mouse to aim, {dig} to fire (2 scrap a shot). Blasts a 3x3x3 hole - 3 dig hits in the middle - and throws enemies near it. | 105 |
| Wrecking Crane | gizmos | 30 | 1 | 30.0 | 2 | {interact} to pilot it, mouse to turn, {dig} to pump the swing. The ball smashes through block after block; the faster it swings, the harder it hits. | 107 |
| Bulldozer | gizmos | 28 | 1 | 28.0 | 2 | {interact} to pilot it, {left} / {right} to turn it, {dig} to ram the blade: 3 wide, 2 high. Has no engine - feed it conveyors. | 109 |
| Scrap Sentry | gizmos (Menagerie) | 50 | 1 | 50.0 | 3 | An automatic turret that shoots scrap at automatons. Whack it with the Tinker Wrench to repair it (1 scrap) or, in full repair, upgrade it: twin barrels (75 scrap), then a rotary cannon (150 scrap). | 111 |
| Glue Sentry | gizmos (Menagerie) | 50 | 1 | 50.0 | 3 | Sprays glue that slows automatons down. Upgrade with the Tinker Wrench: a wide spray (75 scrap), then glue that pools on the ground and keeps slowing everything that walks through (150 scrap). | 113 |
| Stapler Sentry | gizmos (Menagerie) | 45 | 1 | 45.0 | 3 | Fires metal staples at automatons: a hit pins a lightweight machine (a Hound, Pouncer Cat, Cheese Fox, Clamper, Inkling or Clockwork Rat) to the spot for 1.5 s; heavy ones only take the hit. Whack it with the Tinker Wrench to repair it, or in full repair to upgrade it: twin staples (75 scrap), then a staple storm that pins three at once for 2 s (150 scrap). | 115 |
| Paperweight x2 | gizmos | 7 | 2 | 3.5 | - | A glass paperweight hung from a ceiling: aim at the underside of a block. An enemy rat or an automaton walking under it brings it down, up to 4 blocks, and is squished flat for 1.5 s: enemy rats drop a cheese, machines take a hit. It winds back up to the ceiling over 10 s and waits again. Your own team walks under it safely. | 123 |
| White-Out x2 | gizmos | 6 | 2 | 3.0 | - | A bottle of correction fluid. {place} throws it; where it splashes, every cracked block and Team Gate in a 3x3x3 patch is as good as new, and a battered sentry gets 60 hp back. | 125 |
| Grape Jam Jar x2 | gizmos | 6 | 2 | 3.0 | - |  | 127 |
| Cheese Decoy | gizmos | 12 | 1 | 12.0 | - | Looks exactly like Golden Cheese - even its name, to the other team. An enemy who digs it gets a face full of stink and is dazed. Single use. Dig your own to take it back. | 137 |
| Teleporter Set | gizmos | 16 | 2 | 8.0 | 2 | A one-way pair of pads. {place} puts down the entrance, then {place} again the exit. Your team stands on the entrance for half a second and pops out at the exit; then it recharges for 6 s. Cheese can't go through. One set per rat: dig a pad of yours to pick it up and move it; if one gets broken, buying tops you up for half price. | 139 |
| Clothesline | gizmos | 10 | 1 | 10.0 | 3 | A clothespin zip-line. {place} sticks the first pushpin in a block face, then {place} again the far end, up to 28 blocks away with a clear run between. Loose cheese that touches the first pin or the twine is pinched and carried along; rats jump into the twine (or press {interact} at the first pin) to ride, and let go with Jump. Downhill is fast; flat or a little uphill a spool winds you along. One Cheese Express gizmo. Break either pin and everything on the line drops. | 141 |
| Wind-up Decoy | gizmos | 14 | 1 | 14.0 | - | A clockwork rat in your colours, wearing your name and holding a Golden Cheese high. {place} sets it marching the way you face: it hops up steps, turns at walls and drops crumbs like a real carrier. An enemy who bonks it gets a TNT blast. Left alone it goes off after 20 s. | 143 |
| Squeaker Pad | gizmos | 15 | 1 | 15.0 | - | An alarm on the floor: when an enemy steps on it, it squeaks for everyone nearby and drops a beacon your team sees for 8 s. Three squeaks, then it's spent. | 145 |
| Jetpack | gear | 14 | 1 | 14.0 | - | Wear it, then press {gear}: a burst of thrust lifts you over trenches and up cliffs, half as high while you carry cheese. 5 s to cool down after each burst. One piece of gear at a time. | 133 |
| Bubble Shoes | gear | 10 | 1 | 10.0 | - | Press {gear} to switch them on or off. While on, stepping off an edge blows a bubble under your feet instead of falling: a bridge as you walk, each bubble 2 scrap, popping after 10 s. Jump to drop off on purpose. One piece of gear at a time. | 135 |
| Magnet | gear | 12 | 1 | 12.0 | - | An office horseshoe magnet. Press {gear}: for a moment every loose scrap and dropped cheese within 6 blocks flies straight to you, and the clockwork machines near you are tugged off balance toward you (onto your Pitfalls, under your Paperweights). 5 s to recharge. One piece of gear at a time. | 147 |
| Mushroom Bag | gear | 25 | 1 | 25.0 | - | Comes with 5 mushrooms and holds up to 10. Breaking mushroom blocks fills it (instead of the boost there and then). Press {gear} to eat one: 6 s of faster running and quick stamina. One piece of gear at a time. | 149 |
| Rat Grapple Gloves | gear | 12 | 1 | 12.0 | - | Press {gear} to take them in hand, then {place} beside a teammate picks them up (enemies can't be grabbed) - or a lit Mobile TNT stick, Impulse Grenade or Wind-up Decoy (anyone's: the fuse keeps burning), or yanks loose cheese, scrap or a stash up to 5 blocks off into your arms. Hold {place} to charge a throw - an arc shows where it'll land - and let go to throw. After letting go, 5 s before you can pick anyone up again. You walk a bit slower while carrying; they keep any cheese, and can break free by pressing jump three times quickly. One piece of gear at a time. | 151 |
| Paper Airplane | gear | 12 | 1 | 12.0 | - | Folded from a map. Two states: press {gear} to OPEN it - every fall becomes a glide that you steer by looking - and {gear} again to CLOSE it for an ordinary fall (and your double jump). Leap off a peak, a counter or a bumper and sail across the arena. Carrying cheese makes the glide much steeper - good for an escape, not for crossing the map. Springs, cannons and Low Gravity send it further. One piece of gear at a time. | 153 |
| Rat Knight Shield | gear | 12 | 1 | 12.0 | - | Wear it, then press {gear} to raise it for 5 s: bonks and cannonballs bounce off, so nobody knocks the cheese out of your paws. Hauling cheese behind it you move a quarter slower. 8 s to ready it again. One piece of gear at a time. | 155 |
| Pump Speed | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Upgrades your Pump Gun, 3 tiers: each tier pumps faster and swells a machine more with every pump, so it bursts sooner - and a boss loses more hp each time you blow it up. | 117 |
| Burst Blast | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Upgrades your Pump Gun, 3 tiers: a machine you pump till it bursts blasts a wider area round it (3.6 blocks, then 4.6, 5.6, 6.6) and hits harder each tier. | 119 |
| Wrench Swing | upgrades (Menagerie) | 25 / 50 / 90 | 1 | 25.0 | - | Upgrades your Tinker Wrench, 3 tiers: every whack also hits the machines round the one you strike (a wider swing each tier), throws them all back harder and does more damage. | 121 |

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
| `2` | `BASE_SCRAP_PER_BLOCK` |  | Scrap you get for mining one scrap block, before the multiplier. | `scripts/core/config.gd:216` |
| `1.5` | `GROWTH_BONUS` |  | How fast scrap gains value as cheese is banked. Value = 1 + (cheese banked by both teams / goal) x this. At 1.5, scrap is worth 2.5x by the time a team wins. | `scripts/core/config.gd:528` |
| `10` | `STACK_MAX` |  | Most of one gadget you can carry (a workshop item can set a lower 'max'). | `scripts/core/config.gd:529` |
| `3.5` | `STASH_REACH` |  | How close (blocks) you must stand to a Team Stash to use it. | `scripts/core/config.gd:56` |
| `5` | `STASH_BLASTS` |  | TNT blasts that break a Team Stash. | `scripts/core/config.gd:55` |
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
| `10.0` | `DOUBLE_JUMP_COST` |  | Stamina a double jump costs. | `scripts/core/config.gd:168` |
| `11.25` | `DASH_SPEED` |  | Speed of a dash burst. | `scripts/actors/rat.gd:15` |
| `25.0` | `DASH_COST` | 4 dashes from a full 100 stamina (6 for the Digger's 150) | Stamina a dash costs when you carry no cheese. | `scripts/core/config.gd:46` |
| `[1.0, 0.5, 0.4, 0.3]` | `DASH_CARRY` |  | Dash strength while carrying 0, 1, 2 and 3+ cheese. | `scripts/core/config.gd:47` |
| `40.0` | `DASH_CARRY_COST` |  | Stamina a dash costs while carrying any cheese. | `scripts/core/config.gd:48` |
| `14.0` | `STAMINA_REGEN` | a 100-stamina rat refills in 7 s | Stamina regained per second (not while dashing). | `scripts/core/config.gd:169` |
| `15.5` | `SPRING_SPEED` | about 5.0 blocks up | How hard a Spring launches whoever lands on it. | `scripts/actors/rat.gd:16` |
| `13.0` | `WALL_SPRING_SPEED` |  | How hard a Wall Spring shoves anyone within a block of it. | `scripts/core/config.gd:61` |
| `12.0` | `SLAM_SPEED` |  | Ground Slam (jump, double jump, jump again in mid-air): the drop starts at least this fast. | `scripts/core/config.gd:164` |
| `1.5` | `SLAM_GRAVITY` |  | Ground Slam: falls this many times harder than a plain fall. | `scripts/core/config.gd:165` |
| `2.5` | `SLAM_RADIUS` |  | Ground Slam: machines within this many blocks of the landing take the splash. | `scripts/core/config.gd:166` |
| `20.0` | `SLAM_DAMAGE` |  | Ground Slam: splash damage at the centre (half at the rim). | `scripts/core/config.gd:167` |
| `0.6` | `POUND_COOLDOWN` |  | Seconds between ground pounds. | `scripts/core/config.gd:163` |

## Digging and building

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `3.0` | `DIG_RATE` | dirt in 0.67 s, stone in 1.33 s | Dig hits per second while holding dig. | `scripts/core/config.gd:8` |
| `4.5` | `DIG_REACH` |  | How far (blocks) you can dig, build and bonk from your eyes. | `scripts/core/config.gd:9` |
| `12` | `OBSIDIAN_HITS` |  | Dig hits to break obsidian (other blocks are in the block table below). | `scripts/world/blocks.gd:29` |
| `4.0` | `CHISEL_RATE` |  | Chisel edits (one microvoxel each) per second. | `scripts/core/config.gd:533` |
| `9` | `PANTOGRAPH_MAX` |  | Biggest blueprint the pantograph copies, in blocks per side. | `scripts/core/config.gd:563` |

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
| `1.4` | `CRUMB_EVERY` |  | Blocks a cheese carrier walks between the crumbs they drop. | `scripts/core/config.gd:158` |
| `25.0` | `CRUMB_TIME` |  | Seconds a crumb stays on the ground. | `scripts/core/config.gd:159` |

## Traps and tricks

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `5` | `TRAP_HITS_OWN` |  | Dig hits for a team to clear its own trap. | `scripts/core/config.gd:49` |
| `15` | `TRAP_HITS_ENEMY` |  | Dig hits for the other team to clear a trap (a blast counts too). | `scripts/core/config.gd:50` |
| `1.5` | `TRAP_STUN` |  | Seconds a Mouse Trap's snap stuns an enemy rat (it drops a cheese too). | `scripts/core/config.gd:51` |
| `4.0` | `TRAP_POP` |  | How fast the snap pops the rat up (blocks/s). | `scripts/core/config.gd:52` |
| `0.6` | `SLOW_SPEED` |  | Running speed multiplier while slowed: an enemy Sticky Trap underfoot, or Menagerie glue. | `scripts/core/config.gd:53` |
| `0.8` | `STICKY_LINGER` |  | Seconds the Sticky Trap's slow lasts after stepping off it. | `scripts/core/config.gd:54` |
| `3` | `PAPERWEIGHT_USES` |  | Drops before a Paperweight is spent and falls away (rat matches; never in the Menagerie). | `scripts/core/config.gd:433` |
| `5` | `WHITEOUT_GATE_REPAIR` |  | Gate damage one White-Out splash mends on each Team Gate cell (a placed-TNT blast does 5 of GATE_HP 10). | `scripts/core/config.gd:436` |
| `1.5` | `DECOY_STUN` |  | Seconds an enemy is dazed after digging a Cheese Decoy. | `scripts/core/config.gd:140` |
| `3` | `SQUEAKER_USES` |  | Squeaks before a Squeaker Pad is spent. | `scripts/core/config.gd:141` |
| `2.0` | `SQUEAKER_REST` |  | Seconds between squeaks from one pad. | `scripts/core/config.gd:142` |
| `8.0` | `SQUEAKER_MARK` |  | Seconds the beacon a squeak drops for its team lasts. | `scripts/core/config.gd:143` |
| `20.0` | `WINDUP_FUSE` |  | Seconds a Wind-up Decoy marches before going off by itself. | `scripts/core/config.gd:160` |
| `1.5` | `BLINK` |  | Seconds of '!!' warning before a Wind-up goes off by itself. | `scripts/match/windup.gd:17` |
| `8` | `WINDUP_MAX_ACTIVE` |  | Wind-ups marching at once (both teams). | `scripts/core/config.gd:161` |
| `0.5` | `TELE_WAIT` |  | Seconds standing on a charged teleporter entrance before it sends you. | `scripts/core/config.gd:144` |
| `6.0` | `TELE_CHARGE` | one trip every 6.5 s per entrance | Seconds an entrance recharges after each trip. | `scripts/core/config.gd:157` |

## Explosives

Blast power is in dig hits at the centre, falling to nothing at the radius.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2.9` | `TNT_RADIUS` |  | Placed TNT: blast radius in blocks. | `scripts/core/config.gd:536` |
| `10.0` | `TNT_POWER` |  | Placed TNT: dig hits at the centre. | `scripts/core/config.gd:537` |
| `2.4` | `DYNAMITE_RADIUS` |  | Mobile TNT: blast radius in blocks. | `scripts/core/config.gd:538` |
| `6.5` | `DYNAMITE_POWER` |  | Mobile TNT: dig hits at the centre. | `scripts/core/config.gd:539` |
| `3.0` | `DYNAMITE_FUSE` |  | Mobile TNT: seconds from throw to boom. | `scripts/core/config.gd:540` |
| `12.0` | `DYNAMITE_THROW_SPEED` |  | Mobile TNT and Impulse Grenades: how hard they're thrown. | `scripts/core/config.gd:541` |
| `16` | `DYNAMITE_MAX_ACTIVE` |  | Sticks and grenades in the air at once (everyone together). | `scripts/core/config.gd:542` |
| `0.4` | `IMPULSE_FUSE` |  | Impulse Grenade: seconds from sticking to bursting. | `scripts/core/config.gd:543` |
| `2.5` | `IMPULSE_FLIGHT` |  | Impulse Grenade: bursts in mid-air after this long if it hits nothing. | `scripts/core/config.gd:544` |
| `4.0` | `IMPULSE_RADIUS` |  | Impulse Grenade: blocks it pushes things within. | `scripts/core/config.gd:545` |
| `13.0` | `IMPULSE_PUSH` |  | Impulse Grenade: speed it throws a rat at right beside it (half at the edge). | `scripts/core/config.gd:546` |
| `8.0` | `IMPULSE_LIFT` |  | Impulse Grenade: extra upward speed, scaled the same way. | `scripts/core/config.gd:547` |
| `14.0` | `IMPULSE_MAX_UP` | about 4.1 blocks up at most | Impulse Grenade: the most upward speed it can give. | `scripts/core/config.gd:548` |
| `0.6` | `IMPULSE_CARRY` |  | Impulse Grenade: a cheese carrier is pushed this much as hard. | `scripts/core/config.gd:549` |
| `10` | `GATE_HP` |  | Hits a Team Gate takes before breaking: wrecking ball hits count 1, a TNT blast 5. | `scripts/core/config.gd:18` |

## Gear

One piece worn at a time; the gear button (Tab; X on a controller) uses it.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `1.1` | `JETPACK_TIME` |  | Jetpack: seconds of thrust per use. | `scripts/core/config.gd:124` |
| `9.0` | `JETPACK_LIFT` | about 12 blocks of climb per burn | Jetpack: upward speed while thrusting. | `scripts/core/config.gd:125` |
| `5.0` | `JETPACK_COOLDOWN` |  | Jetpack: seconds after the thrust ends before it can fire again. | `scripts/core/config.gd:126` |
| `0.5` | `JETPACK_CARRY` |  | Jetpack: lift while carrying cheese (0.5 = half). | `scripts/core/config.gd:134` |
| `5.0` | `SHIELD_TIME` |  | Rat Knight Shield: seconds it stays raised (bonks and cannonballs bounce off). | `scripts/core/config.gd:135` |
| `8.0` | `SHIELD_COOLDOWN` |  | Rat Knight Shield: seconds after it drops before you can raise it again. | `scripts/core/config.gd:136` |
| `0.75` | `SHIELD_CARRY_SPEED` |  | Rat Knight Shield: speed while raised and carrying cheese. | `scripts/core/config.gd:137` |
| `2` | `BUBBLE_COST` | a 10-block bridge costs 20 scrap | Bubble Shoes: scrap per bubble you step onto. | `scripts/core/config.gd:138` |
| `10.0` | `BUBBLE_TIME` |  | Bubble Shoes: seconds a bubble lasts before it pops. | `scripts/core/config.gd:139` |

## Siege machines

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2` | `CANNON_SCRAP` |  | Scrap Cannon: scrap each shot costs the gunner (free in Free Build and the playground). | `scripts/core/config.gd:556` |
| `2.2` | `CANNON_COOLDOWN` | at most 27 shots a minute | Scrap Cannon: seconds between shots. | `scripts/core/config.gd:550` |
| `24.0` | `CANNON_SPEED` |  | Scrap Cannon: speed of the cannonball (higher = flatter, longer shots). | `scripts/core/config.gd:551` |
| `14.0` | `SHOT_GRAVITY` |  | Scrap Cannon: how fast cannonballs drop. | `scripts/match/siege.gd:15` |
| `3` | `CANNON_HIT` |  | Scrap Cannon: dig hits on the struck block; the six touching it take 2, the rest of the 3x3x3 take 1. | `scripts/core/config.gd:552` |
| `13.0` | `CANNON_PUSH` |  | Scrap Cannon: speed a direct hit throws a rat at. | `scripts/core/config.gd:557` |
| `7.0` | `CANNON_LIFT` |  | Scrap Cannon: the upward part of that throw. | `scripts/core/config.gd:558` |
| `2.6` | `CANNON_SPLASH` |  | Scrap Cannon: blocks from the impact the blast still shoves enemy rats. | `scripts/core/config.gd:559` |
| `2.4` | `CRANE_MIN_SPEED` |  | Wrecking Crane: the ball must swing at least this fast (blocks/s) to do damage. | `scripts/core/config.gd:19` |
| `0.85` | `BALL_KEEP_BROKE` |  | Wrecking Crane: share of its speed the ball keeps after smashing a block to pieces. | `scripts/match/siege.gd:551` |
| `0.6` | `BALL_KEEP_HELD` |  | Wrecking Crane: share it keeps after hitting a block that held (it still goes through). | `scripts/match/siege.gd:552` |
| `3.0` | `CRANE_CABLE` |  | Wrecking Crane: cable length (longer = wider, slower swing). | `scripts/match/siege.gd:13` |
| `2.5` | `CRANE_REACH` |  | Wrecking Crane: boom length (how far out the ball hangs). | `scripts/match/siege.gd:12` |
| `1.0` | `DOZER_COOLDOWN` |  | Bulldozer: seconds between rams. | `scripts/core/config.gd:560` |
| `2` | `DOZER_HIT` |  | Bulldozer: dig hits on each of the 6 blocks (3 wide, 2 high) in front of the blade. | `scripts/core/config.gd:561` |
| `0.45` | `MACHINE_MOVE_TIME` |  | Seconds a machine takes to ride one block along a conveyor. | `scripts/core/config.gd:562` |

## Bots

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `20.0` | `BOT_RAID_GUARDED` |  | Bots give up raiding a base its team has stood guard in for this many seconds. | `scripts/core/config.gd:118` |
| `[2.5, 1.0, 0.0]` | `BOT_REST` |  | Seconds a bot pauses after picking up or banking cheese, for Relaxed, Normal and Fierce (never after losing one). | `scripts/core/config.gd:121` |
| `[0.5, 0.3, 0.12]` | `BOT_BONK_REACT` |  | Seconds an enemy must stay in reach before a bot swings, for Relaxed, Normal and Fierce. | `scripts/core/config.gd:122` |
| `[0.5, 0.75, 0.95]` | `BOT_TRAP_SPOT` |  | Chance a bot notices a given enemy trap, pad or pitfall, for Relaxed, Normal and Fierce (fixed per bot and trap). | `scripts/core/config.gd:123` |
| `10` | `BOT_MM_RESERVE` |  | Menagerie: scrap a colony bot keeps back when it buys its own tool upgrades (repairs cost 1 each). | `scripts/core/config.gd:288` |
| `100` | `BOT_MM_POOL_KEEP` |  | Menagerie: a bot upgrading a sentry never draws the colony's shared scrap pool below this. | `scripts/core/config.gd:289` |
| `10.0` | `WINDUP_CHASE` |  | Bots chase a cheese carrier (or a Wind-up that looks like one) within this many blocks. | `scripts/core/config.gd:162` |
| `5` | `SCRAP_REACH` |  | How far (blocks) a bot looks for scrap to mine on the side. | `scripts/actors/bot_brain.gd:10` |
| `40` | `SCRAP_ENOUGH` |  | A bot this rich stops making detours for scrap. | `scripts/actors/bot_brain.gd:11` |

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
| `50.0` | `MAP_ANCHOR_RESPAWN` |  | Seconds before a broken NEUTRAL map gizmo rebuilds itself from its anchor (keep it 45-60, so an arena's hook never stays gone). | `scripts/core/config.gd:842` |
| `3.0` | `MAP_ANCHOR_RETRY` |  | Seconds between tries when a rat or a block stands in the way of that rebuild. | `scripts/core/config.gd:843` |
| `0.5` | `MAP_ANCHOR_REPAIR` |  | Share of the gizmo's Workshop price a rat pays to rebuild an anchor by hand (at least 1 scrap; free with the Tinker Wrench in hand, or with unlimited scrap). | `scripts/core/config.gd:844` |
| `3.5` | `MAP_ANCHOR_REACH` |  | How close (blocks) a rat must be to rebuild an anchor or pull a lever. | `scripts/core/config.gd:845` |
| `6.0` | `MAP_LEVER_CD` |  | Seconds a sabotage lever rests after a pull. | `scripts/core/config.gd:846` |
| `8.0` | `MAP_LEVER_SCRAMBLE` |  | Seconds a lever's teleporter pair is scrambled (no trips) after a pull. | `scripts/core/config.gd:847` |

## Rulez (match rules)

The numbers behind the Rulez that are not sliders. The slider rules are in the next chart. The rules, their defaults and the six official presets are in `scripts/match/rulez.gd` (`Rulez.DEFS`, `Rulez.OFFICIAL`).

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `2` | `RULEZ_VERSION` |  | The Rulez data version written into saved presets (2: sliders; first-version presets still load). | `scripts/core/config.gd:487` |
| `15` | `FREE_GIZMO_CAP` |  | Free Gizmos: the usual number of gizmos one rat may have standing (the Free Gizmo Limit rule); placing one more pops its oldest. | `scripts/core/config.gd:488` |
| `3` | `JAM_SPREAD` |  | Grape Jam 'Contagious': the usual number of extra joined gizmos the jam creeps on to (the Contagious Jam Spread rule). | `scripts/core/config.gd:489` |
| `15.0` | `JAM_FLIP_TIME` |  | Grape Jam 'Jelly Flip': the usual seconds a belt, elbow, angle spring or pinwheel runs backwards (the Jelly Flip Time rule). | `scripts/core/config.gd:490` |
| `2` | `JAM_CHEAP_PRICE` |  | 'Cheap Grape Jam' (the Jam Factory preset): what a Grape Jam Jar pack costs. | `scripts/core/config.gd:491` |
| `3.0` | `SUPER_SPRING_HEIGHT` |  | Spring Power the old Super Springs option maps to (x height). | `scripts/core/config.gd:492` |
| `1.1` | `JUMP_MIN_HEIGHT` |  | Whatever Gravity and Jump Height say, a rat's jump clears this many blocks. | `scripts/core/config.gd:493` |
| `0.15` | `CARRY_SPEED_MIN` |  | Carry Slowdown above 100%: a loaded rat never drops below this share of its empty speed. | `scripts/core/config.gd:494` |
| `500` | `START_SCRAP_MAX` |  | The top of the Starting Scrap slider. | `scripts/core/config.gd:344` |
| `0.4` | `SETUP_SCOUT_SHARE` |  | Scouts can cross the setup wall this far into the Setup Phase (30 s of 75, 18 s of 45). | `scripts/core/config.gd:495` |
| `20` | `TIME_CAP_MIN` |  | The Time Limit rule's usual value in minutes: then the team ahead wins, and a tie goes to Sudden Death (the next one banked wins; a cheese drops over the middle). | `scripts/core/config.gd:496` |
| `60.0` | `TIME_CAP_WARN` |  | Seconds before the Time Limit everyone is warned. | `scripts/core/config.gd:497` |
| `8.0` | `LAUNCH_HEIGHT_MAX` |  | Spring Power over Gravity never goes above this (Rulez.fix lowers Spring Power), so nothing is thrown off the map. Kitchen Chaos is 7.5. | `scripts/core/config.gd:498` |

## Online: server checks (change with care)

Generous on purpose: lag must never cost an honest player more than a rare correction. If you add a new way to move, raise the matching limit.

| Value | Setting | In play | What it does | Where |
|---|---|---|---|---|
| `Config.MAX_RUN_SPEED + 6.0` | `MAX_SPEED` |  | Fastest (blocks/s) a player's reported movement may be. | `scripts/net/net_server.gd:19` |
| `3.4` | `JUMP_RISE` |  | Highest (blocks) a rat may rise since it last stood on something, from jumps. | `scripts/net/anti_cheat.gd:31` |
| `6.8` | `SPRING_RISE` |  | ...near a spring. | `scripts/net/anti_cheat.gd:32` |
| `11.8` | `JET_RISE` |  | ...extra when wearing a jetpack. | `scripts/net/anti_cheat.gd:33` |
| `1.25` | `RUN_SLACK` |  | Sideways speed allowed, as a multiple of the rat's fastest sprint right now. | `scripts/net/anti_cheat.gd:41` |
| `16.0` | `RUN_BURST` |  | Blocks of sideways movement banked for dashes and reports arriving in a bunch. | `scripts/net/anti_cheat.gd:42` |
| `4.0` | `LAUNCH_GRACE` |  | Seconds after a spring, belt, highway, ice, fan or server push when sideways speed isn't checked. | `scripts/net/anti_cheat.gd:43` |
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
| Starting Scrap (`start_scrap`) | `0` | `500` | `1` | `6` | Scrap every rat starts the match with. Counts when a match starts. | `scripts/core/config.gd:501` |
| Scrap Multiplier (`scrap_mult`) | `0.25x` | `10.0x` | `0.25` | `1.0x` | Every scrap block dug is worth this many times as much. | `scripts/core/config.gd:502` |
| Workshop Prices (`price_pct`) | `10%` | `300%` | `5` | `100%` | Every Workshop price, as a share of the usual one (never under 1 scrap). | `scripts/core/config.gd:503` |
| Free Gizmo Limit (`free_gizmo_cap`) | `5` | `50` | `1` | `15` | With Free Gizmos on: how many free gizmos one rat may have standing. | `scripts/core/config.gd:504` |
| Gizmo Durability (`gizmo_hits`) | `1hits` | `100hits` | `1` | `12hits` | Hits the other team needs to break a gizmo (twice that with Reinforcing Tape). Its own team always takes it back quickly. | `scripts/core/config.gd:505` |
| Enemy-Break Scrap Refund (`refund_pct`) | `0%` | `200%` | `10` | `100%` | A gizmo broken by the other team pays its builder back this share of what it cost in this match. | `scripts/core/config.gd:506` |
| Grape Jam Time (`jam_time`) | `3s` | `60s` | `1` | `10.0s` | Seconds a jammed gizmo stays stuck. | `scripts/core/config.gd:507` |
| Contagious Jam Spread (`jam_spread`) | `1gizmos` | `12gizmos` | `1` | `3gizmos` | Contagious jam: how many more joined gizmos it creeps on to. | `scripts/core/config.gd:508` |
| Jelly Flip Time (`jam_flip_time`) | `5s` | `60s` | `1` | `15.0s` | Jelly Flip: seconds a gizmo runs backwards. | `scripts/core/config.gd:509` |
| Gravity (`gravity`) | `0.2x` | `2.5x` | `0.1` | `1.0x` | How hard rats, cheese, TNT and siege shots fall. 0.4x is the old Low Gravity. | `scripts/core/config.gd:510` |
| Spring Power (`spring_power`) | `0.5x` | `6.0x` | `0.25` | `1.0x` | How high springs throw rats and cheese. 3x is the old Super Springs. | `scripts/core/config.gd:511` |
| Jump Height (`jump_power`) | `0.75x` | `3.0x` | `0.25` | `1.0x` | How high a rat's own jump and double jump go. A jump always clears one block, however heavy the gravity. | `scripts/core/config.gd:512` |
| Run Speed (`run_speed`) | `0.5x` | `2.0x` | `0.1` | `1.0x` | How fast every rat and bot walks and sprints. | `scripts/core/config.gd:513` |
| Carry Slowdown (`carry_pct`) | `0%` | `200%` | `10` | `100%` | How much carrying cheese slows a rat down: 0% is no slowdown, 200% is twice the usual. | `scripts/core/config.gd:514` |
| Bonk & Blast Knockback (`knockback`) | `0.25x` | `4.0x` | `0.25` | `1.0x` | How far a bonk, a blast or a cannonball throws a rat. | `scripts/core/config.gd:515` |
| Dig Speed (`dig_speed`) | `0.5x` | `4.0x` | `0.25` | `1.0x` | How fast every rat swings when digging. | `scripts/core/config.gd:516` |
| Terrain Durability (`block_toughness`) | `10%` | `500%` | `10` | `100%` | Hits every block takes, as a share of the usual (at least 1). 50% is Paper-Thin Walls. | `scripts/core/config.gd:517` |
| Moon Cheese Drop Interval (`moon_interval`) | `10s` | `180s` | `5` | `60.0s` | Seconds between Moon Cheese drops. | `scripts/core/config.gd:518` |
| Setup Phase (`setup_phase`) | `0s` | `300s` | `15` | `0s` | The match opens with this much building time behind a wall down the middle. Counts when a match starts. | `scripts/core/config.gd:519` |
| Setup Phase Scrap (`setup_scrap`) | `0` | `200` | `5` | `20` | Scrap every rat is handed to build with when a Setup Phase starts. Counts when a match starts. | `scripts/core/config.gd:520` |
| Time Limit (`time_cap`) | `0min` | `60min` | `5` | `20min` | When the clock reaches this, the team ahead wins. A tie goes to Sudden Death: one cheese drops in the middle and the next cheese banked wins. | `scripts/core/config.gd:523` |
| Class Roulette Interval (`roulette_every`) | `30s` | `300s` | `15` | `120.0s` | Seconds between Class Roulette spins. | `scripts/core/config.gd:521` |
| Time Between Events (`event_gap`) | `0.2x` | `3.0x` | `0.1` | `1.0x` | The gaps between meteors, cat paws, blizzards, dog sniffs, mushrooms and cheese rain. Lower is more often: 0.5x is twice as many. | `scripts/core/config.gd:522` |

## Written into the code

These are written straight into the game logic rather than named. Change them there; ask me to
turn any of them into a named setting.

| Value | What | What it does | Where |
|---|---|---|---|
| `6` | Starting scrap | Scrap every rat starts a Cheese Race, Scrap Race or Capture the Cheese with by default (Game Setup's slider changes it, up to START_SCRAP_MAX; the Menagerie uses MM_START_SCRAP). | `scripts/core/config.gd:343` |
| `8` | Default cheese goal | Goal offered in the Cheese Race setup the first time (players can change it, 3-250). | `scripts/core/config.gd:593` |
| `1.6` | Highway speed boost | Speed multiplier while running on a Highway (1.6 = 60% faster). | `scripts/actors/rat.gd:341` |
