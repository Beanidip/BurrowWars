# Burrow Wars: game design context (for brainstorming with another AI)

> **What this file is for.** It is a single, self-contained briefing on Burrow Wars, written so
> that an assistant who cannot see the code can understand the whole game and give useful
> design feedback. Paste it in whole. It was generated from the `a1-sauce` branch on
> **2026-12-12**. Where the older docs and the code disagreed, the number here is the one in the
> code. The detailed rule book is `docs/GAME_DESIGN.md`; the full tunables list is
> `docs/BALANCE.md`; the co-op mode is `docs/MECHANICAL_MENAGERIE.md`.
>
> Conventions: distances are in **blocks** (a rat is 1 block tall and 1 block wide), speeds in
> blocks per second, times in seconds. "About" marks an approximate figure.

---

## 1. Pitch and pillars

**Pitch.** Burrow Wars is a team-based multiplayer voxel digging game. Two rival rat
civilisations tunnel through a destructible block world to find golden cheese and carry it
home, raid each other's vaults, and build contraptions (springs, conveyors, fans, zip-lines,
cannons, cranes) to move cheese and rats faster than paws can. It is slapstick, not violent:
rats get **bonked**, drop what they carry and scramble. Everything looks like papercraft made
by clever rats who raided an art studio and a desk drawer. It runs in Godot 4 on Windows,
macOS, Linux and in the browser, with keyboard and mouse or a full controller (Steam Deck
included), against bots offline or with up to 16v16 online.

**Design pillars** (inferred from the style guide, the rule book and the README):

1. **Slapstick, not violence.** Nobody has health in the PvP modes. A bonk knocks a rat back and
   makes it drop one cheese; traps stun, glue or squish; explosions throw. In the co-op mode,
   machine hits are knockback "knocks", not damage. The worst that happens is being sent home.
2. **Team digging and building in a fully destructible world.** Every block can be dug, built
   on, carved (chisel), copied (pantograph) or blasted, except bases and bedrock. Routes are made,
   not found. The hard carry slowdown makes teamwork (escorts, highways, relays) matter.
3. **Rube Goldberg gizmo chains.** Springs, angle springs, wall springs, conveyors, desk fans,
   scissor grabbers, sticky hands, clothesline zip-lines, cannons and Impulse Grenades can be
   chained so that loose cheese delivers itself ("Cheese Express"), paid by distance and the
   number of different gizmos used. The Celestial Moon Cheese can *only* be moved by gizmos.
   A rat, bot, machine, cheese and Moon Cheese all meet a gizmo (and ice) with the same physics,
   so a chain built for one works the same for the others.
4. **Papercraft / office-supply art.** Corrugated kraft cardboard, cream masking tape, balsa and
   popsicle sticks, twine, paperclips and brass fasteners, rubber bands, bottle caps. Team colour
   is an accent (a tape strip, an LED), never a coat of paint. One silhouette per gizmo,
   readable at 20 blocks on the lowest graphics setting. UI is dark ink on light paper (cream,
   manila, sticky-note yellow), with tape, clips and stickers. No dark wooden panels, no
   light-on-dark text.
5. **Readable, clear-centre HUD.** The middle of the screen holds only the crosshair. Every HUD
   piece has a fixed place and size, identical on keyboard and controller (only the prompts
   change), and the HUD hides under menus.
6. **Photosensitivity-safe juice.** Every gizmo action has three beats: anticipation (0.05-0.2 s),
   a snappy pop (heavy impacts get 30-50 ms of hitstop or camera punch), and a tactile settle
   with a craft-material sound. Nothing blinks or strobes: pulses are 1 Hz or slower, smooth
   fades. Urgent warnings get louder or bigger, not faster. World markers are depth-tested; the
   only floating text in the world is the "!!" over a lit fuse.
7. **(Implied) Runs on a potato.** A "Potato" graphics level is the performance floor every
   effect must respect (integrated graphics, browser).

---

## 2. Core loop and the world

**The loop (Cheese Race):** spawn at your base, dig toward cheese (hold dig), pick it up by
walking over it, crawl home with it (carrying is slow), step into your base to bank it. Mine
orange **scrap** on the way; spend it at the **Workshop** (at base) on blocks, gizmos, traps,
explosives, siege machines and gear. Meanwhile bonk enemy carriers, trap their routes, and raid
their vault.

**The world.**
- Maps are **128 x 64 x 128** voxels (x by height by z); the base platforms sit at height 32.
  Each base is an 8 x 8 platform in opposite corners. Bases can't be dug or built in.
- Every map is **two identical halves turned 180 degrees** onto each other: terrain, cheese,
  scrap, lava, water, landmarks and routes are exactly the same for both teams, every roll.
- Generated maps: plains, mountain ranges with icy peaks, valleys with lakes, ruins (one a scrap
  lab), obsidian vaults, lava basins, a brick sewer from each base to a mushroom chapel at the
  centre (holding a jackpot of cheese), and the ground levelled around each base. The lower
  third ("the deep") has wandering cave networks, lava lakes at the very bottom and most of the
  map's cheese and scrap. Or pick one of 15 handmade **themed arenas** (section 9).
- Cheese: a Cheese Race map always holds at least **2.5 cheese per point of goal**. A Game Setup
  option can remove cheese from the ground entirely (then only Moon Cheese scores).
- Liquids flow: open a lava basin and lava pours down and creeps up to 3 blocks sideways; water
  floods tunnels; lava meeting water hardens to stone. Water slows everyone but Scouts. Ice is
  almost frictionless: anything coasting on it glides on alike.

**Key verbs.**

| Verb | How it works |
|---|---|
| **Dig** | 3 swings a second (Digger about 4). Reach 4.5 blocks. Hits to break: dirt / grass / ice 2, wood and cheese 3, stone and brick 4, scrap 5, obsidian 12. Dug materials (dirt, stone, ice, obsidian) go into your pack for building. Digging a gadget returns it. |
| **Carry** | Walk over cheese to pick it up. Carry limit by class (2, the Digger 3). Speed while carrying: **52% with 1 cheese, 40% with 2, 30% with 3+**. Dash is weaker (50 / 40 / 30% of its burst) and costs 40 stamina instead of 25. Carriers drop a crumb every 1.4 blocks; crumbs last 25 s and lead straight to them. |
| **Bank** | Step into your own base with cheese: 1 point per cheese. |
| **Bonk** | Left click at an enemy within 2.4 blocks, 2 s cooldown. They are knocked back and drop one cheese, which they can't pick up again for 2 s. In a Scrap Race a bonk also knocks loose half their unbanked scrap (at least 4). |
| **Raid** | Stand inside the enemy base for **3 s** to lift one of their banked cheese (their score drops by one). Any defender standing in their own base freezes the timer; a bonk, stun or stepping out resets it. The thief still has to carry it home. |
| **Scrap** | A scrap block gives 2 scrap times a multiplier. Cheese Race: the multiplier is 1 + (both teams' banked cheese / goal) x 1.5, the same for everyone (scrap is worth 2.5x by the end). Scrap Race: each team's own value (see 3.2). Rats start with **6 scrap** (Game Setup slider up to 300). |
| **Build** | Place dug materials and bought items with right click. The Builder can open the Workshop anywhere; everyone else only at base. |

---

## 3. Modes

Game Setup picks the mode, map, team, class, goal, team size (1-8 per side offline), bot skill
(Relaxed / Normal / Fierce: it only changes how long bots pause after pickups and deposits), the
starting scrap, whether cheese is buried in the ground, Celestial Moon Cheese on/off, and any
Extras and Modifiers (section 8). The match-point music speeds up 10% when a team is close to
winning.

### 3.1 Cheese Race (team vs team)

- First team to the cheese goal wins. Goal slider **3-250, default 8**.
- Everything in section 2 applies: dig, carry, bank, bonk, raid.
- Bots at Fierce bank about 6 cheese in 2.5-4 minutes; a match is meant to run about 4-8 minutes.
- Celestial Moon Cheese is on by default (section 7).

### 3.2 Scrap Race (team vs team)

- First team to **bank** the scrap goal wins (default **300**, slider 50-3000).
- Mined scrap is **carried** until you step into your base, then it is banked for the team (and
  stays in your pocket to spend). Spending scrap you haven't banked means it never counts.
- Bonks knock half your unbanked scrap loose (at least 4) as a pickup; the other team can pick it
  up and bank it. Respawning drops all of it.
- **Cheese is a per-team multiplier:** your team's scrap value is 1 + (cheese in your vault / 8)
  x 1.5, so 8 banked cheese makes every scrap block worth 2.5x to you. Raiding their vault takes
  a cheese and some of their scrap value with it.
- Bots: about two in three mine and haul scrap home once they carry 30; the rest fetch cheese. A
  2v2 of bots to 300 takes about nine minutes.

### 3.3 Capture the Cheese (team vs team)

- Each base has a pedestal holding a **Giant Cheese Wheel** (paper-cut wheel with a team wax
  rind and ribbon). Steal theirs, bring it home and set it on your pedestal **while your own is
  home**. First to **3 captures** (1-10) wins. No loose cheese on the map: scrap veins pay for
  defences; Cheese Rain drops 8 scrap instead.
- **Team Haul ("Many Paws"):** a lone carrier moves at **45%** speed with a half-strength dash,
  leaves a crumb and confetti trail, pulses a marker everyone sees every 2.5 s, and can't use
  teleporters. Each teammate within 3.5 blocks helps: **2 rats 65%, 3 rats 80%, 4+ rats 92%**.
  A floating "x2 PAWS" badge and helper lines show who is hauling.
- **Heavy Shove** (the drop key): rolls the wheel about 5-6 blocks forward, onto a spring or
  conveyor or into a teammate's paws.
- **Knocked loose** by bonks, traps, paperweights, blasts, the cat paw, a second lava touch,
  respawning or being grabbed by Grapple Gloves (the carrier can't re-grab for 2 s). Enemy Impulse
  Grenades only shove, but **four enemy knocks inside 10 s** shake it loose.
- **Returning:** a defender touching their own dropped wheel snaps it home; an untouched one rolls
  home after 20 s (at once from lava or off the map).
- **Anti-stalemate:** if both wheels are away from home for 45 s, both get a see-through-walls
  spotlight for the rest of the match and their carriers can't dash.
- Vault raids are off. Results add Wheels captured / Wheels returned.
- Bots take roles each second: Offense, Escort (stay in haul radius, bonk anyone within 9 of the
  carrier) and Defense (about a third). Bot-only games are defensive: about one capture every 5-8
  minutes.

### 3.4 Mechanical Menagerie (co-op PvE)

*Build by day, defend by night, outsmart the machines.* Every rat joins one magenta colony
against clockwork office-animal automatons.

- **Start:** colony vault holds **12 cheese**; every rat has **50 scrap, 50 dirt, 20 stone**, a
  **Tinker Wrench** and a **Pump Gun**. Workshop purchases draw on your scrap first, then the
  shared colony pool.
- **Win / lose:** survive the chosen number of nights (default **5**; slider 0-10, 0 = endless).
  You lose **the moment the vault hits 0** (cheese on a machine's back doesn't count). Starting
  protection: before the first night has passed, the last cheese can't be taken.
- **Day: 180 s.** Gather, build defences, buy and upgrade sentries, and go out to wreck **nests**
  (42 dig hits each, about 10 s for a Digger, bursting into 14 scrap). The colony can vote Ready
  to bring dusk in 3 s. **Chalk pathing:** by day a dashed chalk line shows the exact route
  tonight's machines will take from each nest to the vault, updating 0.4 s after you build or dig;
  it turns **gold** over your traps (they don't avoid them) and **red with an X** where they
  will chew through your wall if you sealed every way in.
- **Night: 120 s** the first time, +30 s each night, up to 420 s. A new nest appears every dawn
  (4 at the start, up to 12), placed as far round the colony as possible.
- **Raid size:** (26 + 2 x (night - 1)) x difficulty x colony size, where colony size is
  1 + 0.1 x (rats - 1) and difficulty is Easy 0.7 / Normal 1.0 / Hard 1.45. Nests past four add
  4% each; every nest sends an equal share, so **wrecking nests shrinks the raid** (wreck them all
  and the night is peaceful). Example: night 3, four rats, normal, six nests = **about 42
  machines**. Three waves: opening assault (45%), midnight siege (30%, specialists and breachers,
  with a siren), final frenzy (25%). At most 110 machines alive at once.
- **Mix by night** (followers / specialists / breachers): night 1 73/22/5%, night 3 67/24/9,
  night 5 61/26/13, night 10 52/28/20. Themed nights from night 3 now and then (never on a boss
  night): The Great Hunt, Clamper Swarm, Fox Raid, Ink Storm, The Stampede. A **boss** every third
  night: Iron Tom (nights 3, 9, 15...) and The Shredder (6, 12, 18...).
- **Stealing:** a machine at the vault takes one cheese in 0.5 s and hauls it to a nest at 70%
  speed (Cheese Fox 85%); cheese delivered to a nest is lost for good; scrap a carrier and its
  cheese drops. Empty-handed machines also go for loose cheese within 10 blocks.
- **Knocks, not health:** rats have no hp. A machine hit knocks you away, staggers you and knocks
  one carried cheese loose. **Four knocks inside 10 s** sends you home: out for 10 s, then 3 s of
  protection. After a knock lands, no other can for 0.7 s. A dash or double jump makes you
  untouchable for 0.45 s. Carrying is milder here (slowdown eased by 1.4x).
- **Who machines target:** the vault first; on the way, any rat carrying cheese, a rat that just
  hit them (for 6 s), a rat digging at a nest (8 s); Hounds, Pouncers, Clampers and bosses hunt
  any rat. Short sight: they notice a rat within 5 blocks (Hounds 7) and chase to 9.
- **Death heat map:** machines remember where their kind died in the last 30 s and detour 7-13
  blocks around hot spots, so a kill zone that works too well gets walked round.
- **Walls:** followers and specialists only chew soft blocks (dirt, grass, leaves, mushroom);
  stone, scrap, obsidian, ice, team blocks and gates stop them. Breachers chew anything breakable.
- **Everything else works on machines:** springs, conveyors, ladders, water, ice, traps (sticky
  slows, pitfalls drop, mouse traps stun + 20 dmg), wall springs, grenades, lava, TNT, cannons,
  paperweights (40 dmg), decoys (they can't resist a Cheese Decoy or Wind-up Decoy within 16).

**The roster** (all at 90% of table hp, +4% a night up to +40%; move at 70% of table speed):

| Machine | Kind | From night | hp | What it does |
|---|---|---|---|---|
| Hound | follower | 1 | 40 | Clockwork dog. Core chaser; +12% speed per Hound nearby (up to 3). |
| Pouncer Cat | follower | 1 | 34 | Leaps low walls at rats within 7 and pounces (big knock). |
| Cheese Fox | follower | 1 | 45 | The thief: rushes the vault, grabs twice as fast, least slowed hauling. |
| Clamper | specialist | 1 | 8 | Binder clip on legs, comes in threes, latches on (-10% speed each, up to -50%) until shaken off by a dash or double jump. Never counts as a knock. |
| Inkling | specialist | 2 | 40 | Paper scorpion; inks a sentry within 9 (blind 4 s, every 6 s); its hit slows a rat 1.5 s. |
| Staplejaw Tiger | breacher | 2 | 80 | 0.8 s telegraphed wind-up, then bites a 2 x 2 chunk out of any wall. Hit it in the wind-up to cancel. |
| Stampede Rhino | breacher | 3 | 105 | Charges in a straight line, smashes weak blocks, bowls rats away. |
| Clockwork Rat | breacher | 1 | 40 | Raids the vault, digs fastest, and **builds with dirt** (steps, pillars, bridges) after a 0.9 s telegraphed wind-up. |
| Iron Tom | boss | 3 | 675 | Crowned clockwork cat. Ground slam (4.5 radius), calls Hounds, enrages below 40%. |
| The Shredder | boss | 6 | 600 | Office shredder. Goes for whatever the colony built, chews a 3 x 3 face every 0.7 s, spits debris at up to 3 rats within 12. |

Machines drop 2 scrap plus a bonus (bosses 32).

**Colony tools.**

| Tool | What it does |
|---|---|
| **Pump Gun** | First press fires a tethered nozzle into a machine up to 11 blocks away (slowed to 40%). Each pump (one per 0.32 s) inflates it; at 2 + hp/25 pumps it **bursts whatever its hp**, into 1.5x scrap, blasting machines within 3.6 blocks for up to 50. Stop for 1.6 s and it breaks free. Iron Tom isn't slowed; blown up full (19 pumps) he loses a quarter of his hp. |
| **Tinker Wrench** | 22 damage plus knockback. On a damaged sentry: repairs 25 hp for 1 scrap. On a sentry in full repair: upgrades it (75, then 150 scrap). |
| **Bonk** | Shoves a machine back, stuns it 1.2 s (boss 0.4 s), knocks loose any cheese it carries, 3 damage. |
| **Ground Slam** | Landing splashes machines within 2.5 blocks (20 dmg at the centre). |
| **Grapple Gloves** | Pick up any non-boss machine (it drops its cheese, can't fight, wriggles free in 3 s) and throw it: 30 damage to it, 18 to every machine within 2 blocks of the landing. |
| **Magnet** | Tugs nearby machines toward you, off balance (onto your pitfalls, under paperweights). |

**Sentries** (Menagerie only, 120 hp, max 3 of each; tier 2 costs 75 and tier 3 costs 150 scrap,
paid with the wrench):

| Sentry | Cost | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|---|
| Scrap Sentry | 50 | 9 dmg, range 10, 0.55 shots/s | twin barrel, 2 x 9, range 12, 0.85/s | rotary, 6 dmg, range 14, 3/s |
| Glue Sentry | 50 | single target, slows 2.5 s, 0.35/s | wide spray (2.2 radius), 3 s | spray plus glue pools that linger 6 s |
| Stapler Sentry | 45 | 4 dmg, range 9, pins a light machine 1.5 s | 2 staples a volley, 5 dmg | 3 targets, 6 dmg, pins 2 s |

**Tool upgrades** (per rat, three tiers at 25 / 50 / 90 scrap): **Pump Speed** (faster pumps,
bigger swell, more boss damage), **Burst Blast** (burst radius 4.6 / 5.6 / 6.6, damage 65 / 80 /
100), **Wrench Swing** (28 / 35 / 44 damage and a sweep hitting machines within 1.6 / 2.3 / 3
blocks).

**Maps:** The Cavern Fields (default: a battlefield round the colony, a ridge with six cave
mouths hiding the nests, tunnels that break out in sinkholes), The Island, or any themed arena
(the colony takes one base, nests ring the other). The night is moonlit blue with a paper-cut
**cheese moon**.

### 3.5 Free Build and the Sandbox

- A creative mode with no score. You play the **Chisel Maestro** (Free Build only): flight (N),
  everything free, unlimited materials.
- Tools: **Chisel** (carve and add microvoxels, 7 x 7 x 7 per block), **Pantograph** (copy and
  paste up to 9 blocks a side), **Colour Brush** and painted blocks (36 colours: 26 opaque, 10
  glass), save / load maps (F5 / F9), export a map to play in other modes.
- **Sandbox tab** in the Workshop: spawn Menagerie machines and nests, special blocks (grass,
  brick, wood, leaves, lava, water...), loose cheese and scrap, a cat's paw, a meteor and the
  carved props, placed with a "Sandbox Stamp" tool. Up to 40 machines at once.
- Outside Free Build, the chisel still exists but costs 6 stamina per microvoxel carved, so big
  carvings tire you.

### 3.6 The lobby playground

Hosted games (and dedicated servers between rounds) start on a round grassy island. No bases,
scores or bots; everything free; everyone wears a jetpack; teammates can bonk and shoot each
other, and bonks and cannonballs fling **twice as far**. Fixtures: a central plaza with a
clockwise conveyor loop, a trampoline park (checkerboard of springs), a launch lane of conveyors
into springs aimed at a **bullseye wall** ("BULLSEYE!"), three cannons anyone can man, a lava hot
tub, a pier and diving tower, a knock-down tower of coloured blocks, and a Chisel Art Gallery
of carved props. The host starts the match with Enter. A host-only cheat code typed here (Up Up
Down Down Left Right Left Right B A) makes the next match free and unlimited for everyone.

### 3.7 The tutorial (Learn to Play)

A quiet goal-2 Cheese Race, no bots playing, about five minutes. A taped sticky-note panel walks
through ten steps, each ticking off when done: move (and jump, double jump, Ground Slam), buy a
Spring at the Workshop, take it from the Gizmos pocket, deploy it outside the base (marked), dig, flip the Blocks pocket to
the Chisel, bonk a "Practice Rat" standing outside the base, find a cheese buried just past it,
bring it home. Last, a Moon Cheese lands just past the end of a ready-made conveyor belt that runs
into the base. Paws can't hold it, so the player lays a free Conveyor under it; it rides home as
Cheese Express and banks itself (worth 1, which wins and ends the tutorial). Key names follow the
player's bindings.

---

## 4. Classes

Base walking speed is 5.5 blocks/s at class speed 1.0. Class changes happen at base, with a 15 s
cooldown; starter kits are granted once per class per match.

| Class | Speed | Walks | Stamina | Carry | Swim | Ability 1 (T) | Ability 2 (X) | Starts with | Identity |
|---|---|---|---|---|---|---|---|---|---|
| **Digger** | 0.85 | 4.7 | 150 | 3 | half | **Super Dig** (2.5 s, 12 stamina): 2 hits on the aimed block + 1 on the 26 around it | - | - | Biggest hauler; digs 35% faster (about 4 swings/s) |
| **Scout** | 1.25 | 6.9 | 100 | 2 | full speed | **Sniff** (6 s, 15): marks the nearest cheese within 30 blocks | **Beacon** (10 s, 10): team marker for 120 s | - | Fast; full speed in water; walks through the Setup Phase wall to lay traps; **Midair Catch**: snatching a loose cheese out of the air gives x1.25 speed for 2.5 s and 30 stamina |
| **Builder** | 1.0 | 5.5 | 100 | 2 | half | **Patch 3x3** (5 s, 25): fills a 3 x 3 of free cells on the aimed face with stone | - | 6 ladders, 1 spring, 4 gates, 6 team blocks | Opens the Workshop anywhere; team gates 3 scrap instead of 7 |
| **Saboteur** | 1.05 | 5.8 | 100 | 2 | half | **Detonate** (1 s): sets off your nearest TNT | **Free Mobile TNT** (13 s, 20): throws one without spending any | 3 TNT, 2 mouse traps, 2 Mobile TNT | Chains blasts remotely; buys TNT for 5, Impulse Grenades x2 for 5, mouse traps for 3 |
| **Chisel Maestro** | 1.3 | 7.2 | 1000 | 6 | full | Detonate | Patch | - | **Free Build only**, never selectable elsewhere: flight, everything free |

Carry speeds per class (1 / 2 / 3 cheese): Digger 2.4 / 1.9 / 1.4, Scout 3.6 / 2.8 / 2.1, Builder
2.9 / 2.2 / 1.6, Saboteur 3.0 / 2.3 / 1.7 blocks/s. An open question from the developer: **is the
Digger simply the best class?**

---

## 5. The Workshop (everything you can buy)

Prices are scrap per purchase of the listed quantity; you can hold up to 10 of an item unless a
lower max is shown. TNT Madness makes TNT and Mobile TNT cost a quarter. Items sort into four
"Smart Pockets" (Tools, Favourites, Blocks, Gizmos) and a separate Gear badge.

### 5.1 Blocks and materials

| Item | Price | What it does |
|---|---|---|
| Dirt, stone, obsidian | free (dug) | Building materials from digging. |
| Ice x4 | 3 | Nearly frictionless block: rats glide, loose cheese slides off the end. |
| Team Block x4 | 4 | Solid for your team, thin air for enemies (who can't dig it). Placed TNT destroys it; Mobile TNT can't. |
| Team Gate | 7 (Builder 3) | See-through door only your team walks through. Two placed-TNT blasts or ten wrecking-ball hits break it. Can hold a ladder, spring, highway, conveyor or wall spring inside it for your team only. |
| Painted blocks | 1 dirt (or stone) each | Dyed dirt in 36 colours (26 opaque, 10 glass); gives the dirt back when dug. |
| Chisel / Pantograph / Colour Brush | owned | Carve microvoxels / copy-paste up to 9 x 9 x 9 (all-or-nothing, paid) / recolour. |

### 5.2 Mobility gizmos (also the Cheese Express parts)

| Item | Price | What it does |
|---|---|---|
| Ladder x3 | 4 | Climb up and down; right click on a ladder extends the stack. |
| Spring | 6 | Launches anything that lands on top (about 5 blocks up; more if you fall or run onto it, up to a cap). Flings loose cheese lying beside it. You can't stand on one. |
| Angle Spring | 7 | Launch ramp: throws what lands on it about 9 blocks out and 3 up toward the edge you aimed at, with a short skid on landing. |
| Wall Spring | 6 | Sideways bumper: each of its four sides shoves away any rat or cheese beside it (13 blocks/s) and bounces back what runs into it. |
| Highway x4 | 5 | Plank layer on the floor: rats run **60% faster**, even with cheese. Doesn't move cheese. |
| Conveyor x3 | 6 | Thin belt (works in a 1-block tunnel); adds 3 blocks/s to whatever stands on it, which you keep stepping off. Moves rats, loose cheese, TNT and siege machines. Snaps into lines. |
| Desk Fan | 9 | A 7-block wind tunnel: carries loose cheese, Moon Cheese, TNT and grenades at 5 blocks/s; straight up if aimed at the middle of a floor square; lifts an open Paper Airplane; pushes rats back. |
| Scissor Grabber | 9 | On a ledge: snatches any cheese within 2 blocks of its front, however fast, and sets it on the block behind. Cheese only. |
| Sticky Hand | 8 | Slaps cheese passing its front and flicks it back over the spool; also yanks in any rat of either team that jumps or falls past. |
| Clothesline (zip-line) | 10, max 3 | Twine between two pushpins, 3-28 blocks apart, clear line, not too steep. Cheese touching the first pin or twine is pinched and carried; rats hop on and let go with Jump. Downhill speeds up to 16 blocks/s; flat or gently uphill a spool pulls at 6. Dig either pin and the whole line drops. |
| Binder-Clip Catapult | 10, max 10 | Catches the first cheese, Moon Cheese, rat, Mobile TNT or small machine on it, holds it 1.2 s, then snaps it high and steep (21 up, 9 forward) over a wall or pit; a held rat can jump out; rests 0.8 s. |
| Reinforcing Tape x4 | 4, max 16 | Tape round your own (or a neutral) gizmo: enemies need 3x the dig hits, blasts and machines 2.5x. Once per gizmo. |
| Teleporter Set | 16 (2 pads), max 1 set | Office-printer pads: stand on the entrance 0.5 s, get folded origami-style and printed out at the exit (about 1.5 s); recharges 6 s. Own team only; cheese and the Giant Wheel can't go through ("PAPER JAM!"). Rebuying a broken pad costs 8. |
| Impulse Grenade x2 | 8 | Thrown, sticks to the first thing it touches (including a rat), bursts 0.4 s later: no damage, nobody drops cheese, but every rat within 4 blocks (you too) is thrown away, and loose cheese / dynamite / wind-ups are pushed. Drop one at your feet to rocket-jump about 4 blocks. |

### 5.3 Traps and tricks

Placed traps take 5 digs for their own team to clear and 15 for anyone else.

| Item | Price | What it does |
|---|---|---|
| Mouse Trap | 5 | Enemy only: 1.5 s stun, drops one cheese, consumed. |
| Sticky Trap x2 | 4 | Glue pad: enemies wade at half speed; rolling dynamite stops dead. |
| Pitfall x2 | 5 | Fake turf over a hole you dug: solid for your team, a hole for everyone else. |
| Paperweight x2 | 7 | Hung under a ceiling block. An enemy rat or machine walking under it (up to 4 blocks below) brings it down: squished 1.5 s, drops a cheese (machines take 40). Winds back up over 10 s. |
| Squeaker Pad | 15 | Floor alarm: an enemy stepping on it squeaks and drops an 8 s beacon for your team. Three squeaks, then spent. |
| Cheese Decoy | 12 | Looks exactly like Golden Cheese (even its name, to enemies). An enemy who digs it is dazed 1.5 s in a stink cloud and drops a cheese. Bots fall for it. |
| Wind-up Decoy | 14 | A clockwork copy of *you*, in your hat, holding a cheese, marching away like a carrier and dropping crumbs. An enemy who bonks it gets a TNT blast. Goes off by itself after 20 s. At most 8 at once. Bots chase it. |
| White-Out x2 | 6 | Thrown correction fluid: mends every cracked block and team gate in a 3 x 3 x 3 patch; gives a sentry 60 hp. |
| Team Stash | 12, max 2 | A shared team store (scrap, dirt, stone, ice, obsidian) placed outside the bases; use it with B. Only 5 TNT blasts break it, and the pool survives. |

### 5.4 Explosives

| Item | Price | What it does |
|---|---|---|
| TNT (placed) | 8 | Hit it for a 2 s fuse. Radius 2.9, power 10 dig hits at the centre (falling to 0 at the edge). Chains. Breaks team blocks, takes half a gate. Obsidian only chips; bases and bedrock survive. Cheese blocks pop out as pickups. |
| Mobile TNT x2 | 7 | A bouncy thrown stick, 3 s fuse, radius 2.4, power 6.5. Springs launch it, belts carry it, ice slides it. Doesn't hurt team blocks or gates. Up to 16 sticks and grenades in the air at once. |

Blasts never hurt rats: they knock them back and make them drop a cheese.

### 5.5 Siege machines (one per cell, max 2 each, only your team can pilot or pack them up)

| Item | Price | What it does |
|---|---|---|
| Scrap Cannon | 26 | F to pilot, mouse to aim, fire for 2 scrap a shot (2.2 s reload). Blasts a 3 x 3 x 3 hole (3 hits in the middle) and throws enemies. A teammate can **climb into the barrel** and be fired across the map for free at 36 blocks/s, carrying up to one cheese. Cheese dropped on top is fired as a free Express shot. |
| Wrecking Crane | 30 | Pump a pendulum ball; hit strength grows with swing speed (soft blocks 1 blow, stone/brick/scrap 2, obsidian 4, gates 10). |
| Bulldozer | 28 | Rams a blade 3 wide x 2 high for 2 hits each, once a second. No engine: move it with conveyors. |

All three ride conveyors (0.45 s per block) and keep sliding on ice. Machines are one block big,
which reads as "toys" rather than "heavy" (a known rough edge).

### 5.6 Gear (one piece worn at a time, on its own badge; Tab uses it)

| Item | Price | What it does |
|---|---|---|
| Jetpack | 14 | 1.1 s of thrust (about 12 blocks of climb), 5 s cooldown; half lift while carrying cheese. |
| Rat Knight Shield | 12 | Raised for 5 s: bonks, cannonballs and wrecking balls bounce off. Carrying cheese behind it, 25% slower. 8 s cooldown. |
| Bubble Shoes | 10 | On: stepping off an edge blows a bubble block under you (2 scrap each, pops after 10 s), so walking over a gap builds a bridge. |
| Rat Grapple Gloves | 12 | Take them in hand, pick up a teammate (or a lit enemy stick, grenade or wind-up, or a machine) and throw it with a charged arc (11-37.5 blocks/s). Yank loose cheese, scrap or a stash up to 5 blocks away. 5 s cooldown after letting go. The carried rat breaks free with 3 jump presses in 1 s. |
| Paper Airplane | 12 | Open: every fall becomes a glide (sinks 2.4 blocks/s, at least 9 forward), steered by looking. Cheese steepens it (x2.3 / x3 / x3.8). Closed: normal falls. |
| Mushroom Bag | 25 | Stores up to 10 mushrooms (starts with 5); eat one for 6 s of 1.3x speed and fast stamina. |
| Magnet | 12 | 0.9 s pull: loose scrap and dropped cheese within 6 blocks fly to you; machines are tugged toward you. 5 s cooldown. |

### 5.7 Menagerie-only stock

Scrap Sentry 50, Glue Sentry 50, Stapler Sentry 45 (max 3 each); Pump Speed, Burst Blast and
Wrench Swing upgrades at 25 / 50 / 90 per tier. The Pump Gun and Tinker Wrench are given, not
sold. Details in 3.4.

---

## 6. Movement and feel

| Move | Numbers and behaviour |
|---|---|
| Walk / run | 5.5 blocks/s x class speed. A rat steps up one block. |
| Jump / double jump | About 1.4 blocks; double jump adds about 1.2 (about 2.6 total) for 10 stamina. |
| **Coyote time** | A jump up to 0.1 s after running off an edge is still a ground jump. |
| **Jump buffer** | A jump pressed up to 0.12 s before landing fires on landing. |
| **Mantle** | Hold jump while jumping into a ledge (up to about 2 blocks): you are pulled up onto it. Not after a double jump, while slamming or hauling the wheel. |
| **Dash** | 25 stamina (40 carrying), burst 11.25 blocks/s added to your current speed (keeps half). Stamina 100 (Digger 150), regen 14/s (about 7 s to refill). |
| **Sprint** | Toggle (Caps Lock / tap L3): 1.45x speed for 18 stamina/s. **Auto-Sprint** (off by default): pushing forward sprints while you have stamina and empty paws. |
| **Ground Slam** | Jump, double jump, then jump a third time in mid-air: a fast drop (at least 12 blocks/s, 1.5x gravity) that gives the block underfoot one dig hit (lights TNT) and, in the Menagerie, splashes machines. |
| **Momentum stacking** | Springs, conveyors, highways and dashes *add* to velocity. Speed above walking pace bleeds off gradually (fast on the ground, slowly in the air, very slowly on ice). Caps: 40 blocks/s across, 30 falling. Movement is resolved in steps of at most 0.3 of a block, so nothing tunnels through walls. |
| Springs | 15.5 blocks/s up (about 5 blocks); adds 60% of your fall speed and 35% of your run speed, up to 30. Super Springs: x sqrt 3 (three times as high). |
| Angle springs | Up 12, out 10 toward the aimed edge (about 9 out, 3 up), plus half your speed that way; skids about 1.5 blocks on landing. |
| Wall springs | Shove anything beside a side at 13 blocks/s; bounce back half the speed you hit them with. |
| Conveyors | +3 blocks/s, kept when you step off. |
| Desk Fans | Push a rat walking into them back at 4 blocks/s; an upward fan takes 55% of gravity off a falling rat and lifts an open glider at 7 blocks/s. |
| Zip-lines | Hook on at the first pin or by jumping into the twine; Jump lets go and keeps your speed (then double jump, glide or slam). |
| Cannons | A teammate fires you at 36 blocks/s with up to one cheese. |
| Paper Airplane | See 5.6; launches (springs, cannons, throws, dashes) keep their speed and bleed it slowly. |
| Grapple Gloves throws | Charge 0-1 s: 11 to 37.5 blocks/s plus a 6.3 lift, with an arc preview. Carrier walks at 80%. |
| **Relay pass** | The drop key aimed at a teammate ahead (within 16 blocks, about a 35-degree cone) lobs the cheese, led to where they're running with a light magnetic pull. The catch gives a **1.5 s Relay Boost (35% faster)**. A pass nobody catches in 2.5 s becomes loose cheese. |
| Water / lava | Water: half speed except Scouts; jump out at the surface. Lava: the first touch bounces you out; a second within 8 s spills everything and sends you home. |
| Mushrooms | Breaking a mushroom block: 6 s of 1.3x speed and 2.5x stamina regen. |

The game feel goal: carrying is brutally slow **on purpose** (30-52%), and the answer is
contraptions, escorts and passing.

---

## 7. Cheese systems

### 7.1 Golden cheese and loose cheese

- Cheese blocks (3 hits) are buried in the ground: in the open on plinths, in ruins, set into
  cave walls, in obsidian vaults, and a jackpot at the map centre.
- Freeing one pops it into the digger's paws. Dropped cheese (G, bonks, traps, blasts) becomes a
  loose pickup anyone can grab. Springs launch it, wall springs bat it, conveyors and fans carry
  it, ice slides it.
- Plain loose cheese lying in a base does **not** score; only carried or Express cheese banks.

### 7.2 Cheese Express

The first mobility gizmo that touches a loose cheese (spring, wall spring, angle spring, conveyor,
fan, grabber, sticky hand, zip-line, Impulse Grenade shove, cannon shot) puts it in **Express
State**: it glows gold, trails paper confetti and wears a tag like "48m x 4" (net distance x
unique gizmos). Each new gizmo rings a chime a tone higher.

- **Unique gizmos only:** each gizmo counts once; a whole connected belt run counts once; a
  zip-line counts once. Bouncing between two springs earns nothing more.
- **No time limit** for ordinary cheese; it stays Express until it lands in a base or a rat picks
  it up (paws or a Grapple Gloves yank end the streak).
- **Auto-bank** in **either** base for that base's team: 1 point plus bonus scrap into the team
  pool. Bonus = clamp(round(max(1, round(net straight-line distance / 8)) x (1 + 0.5 x min(unique
  gizmos, 8))), 2, 60). So 1 gizmo is 1.5x, 2 gizmos 2x, 4 gizmos 3x, 8+ gizmos 5x; loops add
  nothing because the distance is net.
- **Callouts:** "EXPRESS DELIVERY! +N SCRAP" (1-2 gizmos), "TRICK SHOT!" (3-4, vault confetti),
  "RUBE GOLDBERG!" (5+, mini fanfare).
- **Hijack:** the delivery belongs to whoever dropped or threw the cheese (or whose gizmo touched
  it first). Land it in the other base and that team banks it: "PIPELINE HIJACKED!".
- An enemy gizmo placed beside your conveyor alerts your team ("X put a Wall Spring by your
  belt!" plus a squeak, at most every 10 s), because one wall spring beside a belt can divert
  every cheese.
- In Scrap Race the cheese goes into the vault (raising scrap value) and the bonus into the pool.
  Off in Capture the Cheese. Bots don't build Express contraptions on purpose; they guard their
  own team's Express cheese and leave it alone (paws would end the run).

### 7.3 Celestial Moon Cheese (gizmo-only)

On by default in Cheese Race and Scrap Race (never in Capture the Cheese, the Menagerie or Free
Build). Sizzling cheese falls from the sky like a meteor (no blast): a 3 s golden landing ring, a
whistle, a starry streak, "CELESTIAL MOON CHEESE INBOUND!". Every drop lands on the centre of one
block, so a single spring or belt on that block takes it.

- **Main Celestial Cheese:** always at the exact map centre; bigger, marked through walls for both
  teams. Banked it is worth **2 cheese** and **2x** its Express bonus.
- **Side Moon Cheese:** one per half, on a seed-varied spot mirrored for the other team. Worth **1
  cheese** and **1.5x** bonus.
- The 60-scrap cap applies **before** the moon multiplier: a Celestial can pay up to 120 scrap, a
  side cheese up to 90.
- **When:** first drop 45 s in (30 s after a Setup Phase), then every 60 s; a spot still holding its
  moon gets no new one.
- **Use it or lose it:** untouched by any gizmo for 30 s after landing, it crumbles (calmly fading
  for the last 5 s, never blinking). In Express it lives while something keeps moving it; stalled
  20 s with no new gizmo, it crumbles and frees its spot.
- **Too hot for paws:** walking into it gives a "HOT!" steam puff. Gloves can't grab it, bonks
  don't move it. Springs, wall springs, angle springs, conveyors, fans, grabbers, hands, zip-lines,
  Impulse Grenades, TNT blasts (which throw it flat, weaker further out) and cannons can. It
  bounces out of lava and re-drops if knocked off the map. Blast craters in its drop pad are filled
  back in when the next one falls.
- Callouts: "CELESTIAL MOON CHEESE! +2 PTS • +N SCRAP", "MOON CHEESE BANKED!", "MOON CHEESE
  HIJACKED!".
- A scripted playtest on The Office Desk banked the Celestial over a 13-14 gizmo, two-level route
  (angle spring, belts, wall spring, spring + grabber, fan + sticky hand up a box, a zip-line,
  a final angle spring into the vault) in about 24 s every drop, for +2 points and +90 scrap.

### 7.4 Best Delivery, streaks and other cheese rules

- **Best Delivery card:** the results screen shows the match's best Express run (most bonus scrap)
  as a still top-down rainbow-chalk sketch on graph paper, with who sent it, gizmos, distance and
  scrap.
- **Delivery streak:** 3 banks within 20 s earn 3 spending scrap (never score), a fanfare and a
  note.
- **Cheese Rush** and **Underdog** (Modifiers, section 8) change banking and catch-up.
- **Banking juice:** cheese chips arc into the vault, the score chip pops with a "+N" stamp and
  the number rolls up over about 0.45 s, a tiny camera punch and controller thump.

---

## 8. Extras and Modifiers (Game Setup)

Two drop-down checklists for Cheese Race and Scrap Race (bot and hosted games). Any number can be
ticked; the choice is remembered. Free Build and the playground ignore them.

**Extras** (events during a match):

| Extra | Blurb (as shown in game) | Numbers |
|---|---|---|
| Meteor Shower | Meteors fall at random through the match: a red ring warns where, then the blast digs a crater, bonks anyone caught in it, and leaves a chunk of scrap. | First at 30 s, then every 20-45 s; 3 s warning; crater radius 3.5, power 14; leaves 2 scrap blocks. |
| Lava Rise | Lava creeps up from the bottom of the map, 5 blocks a minute from 1 minute in, until it's just under the bases. | A layer every 12 s; stops just under the base platforms. |
| Flash Freeze | At 45 seconds a cold snap turns every drop of water on the map to ice. | 5 s warning. |
| Fungal Outbreak | Giant mushrooms sprout across the battlefield through the match: new platforms, and new obstacles. | From 30 s, every 20-35 s, 5-9 block stems, at most 30. |
| Cat Attack | A giant cat paw swipes down at rats out in the open: get out from under its shadow, or get squished flat, drop your cheese and go back to base. | From 40 s, every 25-50 s; 3 s growing shadow; radius 2.6; any cover keeps you safe. |

**Modifiers** (rule changes for the whole match):

| Modifier | Blurb (as shown in game) | Notes |
|---|---|---|
| Setup Phase | The match opens with 75 seconds of building behind a wall down the middle, and everyone gets 20 scrap to build with. No cheese until it drops. 30 s in, Scouts can slip through to lay traps on the other side. | A Scout bonked on the enemy side drops its whole inventory and goes home. Last 10 s count down. |
| Super Springs | Springs launch rats three times higher. | Speed x sqrt 3. |
| Low Gravity | Higher jumps, slower falls, and ridiculous siege physics. | Gravity x 0.4. |
| TNT Madness | TNT and Mobile TNT cost a quarter of the usual price. | At least 1 scrap. |
| Class Roulette | Every 2 minutes everyone becomes a random different class. | Cheese over the new carry limit drops. |
| Scrap Rush | Every scrap block is worth three times as much. | |
| Fragile World | Every block breaks in one hit. | Bases and bedrock still don't. |
| Cheese Rain | Cheese falls from the sky at random every so often. | Every 15-30 s, up to 2, marked; 8 scrap instead in Capture the Cheese. |
| Underdog | A team 3 or more points behind gets +1 scrap each every 10 seconds, to build its way back. | Scrap Race: behind by a tenth of the goal. Off by default. |
| Cheese Rush | Twice a match, for 30 seconds, every cheese banked counts double. | At 2:30 and 5:30. Off by default. |
| Abandoned Gizmos | Pre-built, half-finished gizmo lines spawn across the map—discover them and plug in the missing pieces to complete a Cheese Express chain. | 2-4 seeded lines per half, mirrored; nobody's until taped. Cheese Race and Scrap Race. Off by default. |

Also on the Modifiers side of Game Setup: **Celestial Moon Cheese** (on by default) and **Cheese in
the ground** (untick for a Moon-Cheese-only game; one of the two is always on).

---

## 9. Arenas

Besides the generated map, 15 handmade arenas at rat scale plus a catalogue map, in every mode.
Each keeps its landmarks and main routes; tunnel openings, deposits, clutter and smaller
features are reshuffled by the seed, always mirrored. Furniture is huge (a couch seat 7 blocks up,
a kitchen counter 19, the fridge 30). Every arena has a walking route between bases, caves with
ladder shafts underneath (15 cave networks per half on three tiers, five cave biomes), a themed
team stash, rat dens and nests, carved microvoxel statues, and "a patch of dirt on a floor always
hides something" (caches, hideouts, smugglers' runs, escape tunnels).

| Arena | One line |
|---|---|
| Inside a House | Living and dining rooms per team off a long hallway; a crawlspace between the joists, hollow walls with mouse holes, climbable couch, table and bookshelf. |
| Garden | A lawn over worm-tunnelled soil; raised beds with sunflower-head platforms, an oak with a vine ladder, compost heap, birdbath in the middle. |
| Underground Sewer | Brick base chambers, a main drain with a water channel, a great cistern ring in the middle, manhole shafts to the street. |
| Volcanic Ocean | Sand-island bases linked by coral-reef causeways; a central volcano with tunnels, galleries and a lava crater; a wreck islet; undersea tunnels. |
| Giant Dumpster | Inside a towering bin: walk-through boxes, cans and a bottle as tunnels, bin bags, a cardboard deck as a second level. |
| Giant Kitchen | Raid at every height: cabinets with toe-kick tunnels, a counter with sink and stove (burners are lava), an open fridge of cheese, cookbook stairs. |
| Stoner's Basement | A long coffee table with a bong at the centre, couches with cheese in the cushions, CRT TVs on VHS stands. |
| Cabin in the Woods | A log cabin on posts with a crawlspace, chimney and bunks; pine woods, a creek with a log bridge, a shed per base. |
| Mushroom Forest | Giant hollow mushrooms with stacked rooms and ladders to the caps, the greatest in the middle; glowing fungi and caves. |
| Pinball Arcade | Arcade cabinets per team; a two-ended pinball table 13 blocks up with ramps, flippers, a drain hole, wall-spring bumpers; a claw machine. |
| Rat Metropolis | A rat-built city: a boulevard made for conveyors, tenements with roofs and skybridges, the Grand Cheese Plaza, storm-drain catacombs, tin-can citadel bases. |
| The Cheese Moon | Porous cheese-rock crust; a central impact crater reachable only by two road ramps; Swiss craters and sinkholes, mesas, a canyon, a moonbase and wrecks. |
| The Bedroom | Giant beds with blanket ramps, a stepped dresser, book stacks, toy-block towers, a desk-lamp overlook, a joist crawlspace; furniture you can tunnel through. |
| The Office Desk | Inbox-tray bases on kraft paper; boxes, a stapler, pencil cup, monitor riser overpass, keycap stepping stones, a mug den, cable-tray highways, a teal cutting mat. |
| Blade-Rat City | A rain-wet neon megacity **at night**: tenements, alleys, three tiers of skywalks, the open-sky Moon Cheese Drop Well, a dead-level cyber-sewer for conveyors. |
| The Showroom | Not an arena but a catalogue: an exhibition hall per side with one of every block, paint colour, working gizmo, tool, gear piece, carved prop and Menagerie machine, each labelled. |

Plus the generated map (from the seed), and in the Menagerie the Cavern Fields and the Island.
Open questions from the developer: route lengths on the four newest arenas, how often side Moon
pads get contested, and whether the Cheese Moon's ramp-only crater is too much of a trap.

---

## 10. Bots

- **Honest:** same dig rate, same rules, same physics; skill only changes how long they pause after
  pickups and deposits. 108 cheesy names (from "Nibbles" to "Gandalf the Whey"), random hats, a
  slow wind-up key in their back.
- **Getting around:** head straight for the goal, digging as they go; when stuck (2.5 s without
  moving, a block they mustn't dig, or an enemy trap ahead) they plan a route with an A* search
  over the blocks using a rat's real moves (walk, hop, drop up to 4, ladders, swim, dig, pillar,
  bridge). On themed arenas cheese carriers follow a precomputed walking map home. On open ground
  they walk straight lines instead of grid zig-zags.
- **Gizmos and gear they use:** bounce off springs (and lay their own at cliffs), glide on the
  Paper Airplane, fire jetpacks, step through their team's teleporters, ride their team's
  clotheslines, buy gear and springs, mine and bank scrap, fall for decoys and chase Wind-up
  Decoys, answer Escort and Defend pings, use the Setup Phase kit.
- **They never use:** class abilities, siege machines, Mobile TNT, White-Out, paperweights, the
  Magnet, the chisel or the pantograph; they don't buy sentries (Menagerie colony bots do fight
  with the wrench and Pump Gun, repair and upgrade sentries, and buy their own tool upgrades).
- **The courtesy rule (important): bots spare their own team's builds.** They never dig, chew with
  a wide dig, or build over anything a teammate player built, the block it stands on, the block a
  teammate's gizmo or clothesline pin is fixed to, the team's machines or the colony's sentries.
  They also leave a teammate's dug hole (shaft, moat, tunnel) open unless they are stuck in it.
  So they go the long way round their team's walls and traps. The **other** team's bots show no
  such courtesy.
- A badly stuck bot respawns after about 24 s (leaving its cheese). Bots treat carved blocks as
  solid.

---

## 11. Onboarding and feedback

- **Learn to Play** (3.7), and the main menu's mode descriptions.
- **Starter goals:** a new player's first 3 matches offer three goals (bank a cheese, place a block
  or gizmo, bonk an enemy); doing all three puts a gold star sticker on the HUD's ID card.
- **"Next: ..." goal hints:** when the crosshair is on nothing, the context card suggests the next
  useful thing in this mode (faded, off with Quick Tips).
- **Just-in-time hints** on a sticky note above the context card ("[G] Pass to a teammate",
  "[B] Open Workshop" at base with scrap); each retires after two uses. **Quick Tips** setting
  hides the how-to notes; feedback ("not enough scrap") always shows.
- **Rainbow chalk gizmo paths (R, or hold View):** a gizmo in hand always shows where it will send
  a rat (and a separate dot where a cheese lands, if different) before you place it; toggled on,
  every placed spring, angle spring, wall spring, belt line, cannon, fan, grabber, sticky hand and
  your team's printers near you draw their paths, red at the gizmo to violet where it lands. Worked
  out by a hidden ghost rat run through the real movement code, depth-tested. (Highways, ladders
  and zip-lines draw nothing; it assumes a thrown rat keeps running the way it was thrown.)
- **"What got you" notes:** caught by a bonk, snap trap, sticky trap, decoy, paperweight or the cat
  paw, you get a hand note naming it with a tip (at most one per 3 s).
- **Hit direction:** a bonk or machine hit tears the screen edge on the side it came from, fading
  over 0.6 s, no flash.
- **Use box:** a soft gold box round your team's machines you can operate.
- **Results screen:** winner, score, time, every rat in a line-up over its tallies (cheese banked /
  mined / stolen, bonks landed / taken, blocks broken, TNT set off, traps placed, scrap earned;
  Capture the Cheese adds wheels captured / returned; the Menagerie machines scrapped). Best at each
  in gold, an **MVP** badge on the winners (banked x10, stolen x6, mined x4, bonks x2, plus TNT,
  traps, blocks), the Best Delivery card, a fanfare or sad trombone. Players emote on their cards.
- **Silly Ribbons** (one per rat, in priority order): CHEESE ENGINEER (10+ Express bonus scrap),
  PANCAKE (squished by the cat 2+), MASTER BAITER (2+ fooled by your decoys), CANNON FODDER (fired
  from a cannon 2+), AIR MAIL (3+ relay passes), FREQUENT FLYER (25+ s airborne), OSHA VIOLATOR (3+
  self-inflicted mishaps), ROAD CREW (10+ highways, conveyors, springs), SHOW-OFF (8+ s emoting),
  BUTTERPAWS (dropped the cheese 4+), TUNNEL VISION (60+ blocks dug, nothing banked).
- **Career:** lifetime totals across finished matches (games, wins, cheese, scrap, machines
  scrapped, bonks, things placed) and **12 achievements** (First Nibble, Cheese Hoarder, The Big
  Cheese, Tinkerer, Junk Baron, First Victory, Champion, Regular, Veteran, Spanner in the Works,
  Scrap-Heap Hero, Bonk Master).
- **Hats** (cosmetic, seen online, worn by your Wind-up Decoys): Party Hat free; Top Hat 25 cheese,
  Daisy 25 scrap, Chef's Toque 60 cheese, Bobble Beanie 80 scrap, Cheese Wedge 120 cheese,
  Propeller Cap 160 scrap, Cowboy Hat 250 cheese, Pirate Hat 300 scrap, Wizard Hat 400 + 400, Viking
  Helmet 600 scrap, Crown 1,000 + 1,000.
- **Paper Stocks** (a paper pattern printed on your hat's edge): Plain Kraft, Corrugated Cardboard
  (5 matches), Notebook Ruled (40 cheese), Blueprint Grid (500 placed), Newspaper Print (100 scrap),
  Polka-Dot Wrapping (50 bonks), Greaseproof Cheese Paper (180 cheese), Duct Tape Patchwork (50
  machines), Origami Gold Foil (500 cheese + 500 scrap).
- **Squeak pings:** tap for a smart ping on what's under the crosshair (Enemy Spotted, Trap! Watch
  out!, Cheese here!, Defend the vault!, Need escort!, Dig / Go here!); hold for a six-slice wheel
  (Build Here, Raiding, Stash, Squeak!, Defend, Escort). Escort calls the nearest free bot to follow
  you for 15 s; Defend sends a bot home. One pin at a time, 6 s; more than 3 pings in 5 s makes your
  rat hoarse for 3 s. Your team sees pins through walls; the enemy never does.
- **Emotes:** Cheer, Dance, Taunt, Flop, Flip (tap H repeats the last, hold for the wheel); with
  cheese only Cheer or Taunt; bonked mid-emote you fly 25% further.

---

## 12. Controls summary

Everything is rebindable; prompts switch automatically between keyboard and controller (Xbox,
PlayStation, Steam Deck names).

| Action | Keyboard and mouse | Controller |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Jump, double jump, climb / swim up; 3 presses: Ground Slam; hold into a ledge: mantle | Space | A |
| Dash; held: climb / swim / fly down | Shift; hold Ctrl | tap B; hold B |
| Sprint toggle | Caps Lock | tap L3 |
| Dig / bonk / fire / the item's main job | Left mouse | RT |
| Place / throw / grab / the item's second job | Right mouse | LT |
| Pick a pocket (1 Tools, 2 Favourites, 3 Blocks, 4 Gizmos) | 1-4, mouse wheel | LB / RB |
| Previous / next item in the pocket | Q / E | D-pad Left / Right |
| Class ability 1 / 2 | T / X | D-pad Up / Down |
| Use gear | Tab | X (unless aiming at a machine) |
| Pilot a machine, hop in a cannon barrel, Menagerie Ready vote | F | X |
| Drop / toss cheese; at a teammate: relay pass; with the wheel: Heavy Shove | G | hold L3 |
| Workshop (at base; Builder anywhere) | B | View (tap) |
| Gizmo paths on / off | R | hold View |
| Manage Pockets | I | Workshop button |
| Tool settings (paint colours, blueprint turn / mirror) | C | Y (with that tool) |
| Squeak ping (hold: wheel) | Z or middle mouse | Y |
| Emote (hold: wheel) | H | hold Y, then RB |
| First / third person | V | R3 |
| Respawn at base | Ctrl + K | pause menu |
| Pause / settings | Esc | Start |
| Hide HUD / perf readout / spectator / admin | F1 / F3 / F6 / F7 | menus |
| Free Build: fly, save, load | N, F5, F9 | - |
| Lobby: start the match (host) | Enter | - |

**The four Smart Pockets** fill themselves: anything new goes to its home pocket; Q / E flip within
a pocket; starring an item also puts it in Favourites (each class starts with three starred, e.g.
Saboteur: Mobile TNT, TNT, Mouse Trap). Gear sits on its own badge.

**The clear-centre HUD:** top centre the taped scoreboard (scores and goal; Menagerie vault, clock,
machines out); top right a small pinned sticky note (status line and short messages); bottom left
the class ID card (portrait, cheese pips), a paperclipped scrap chit and the ability and gear
coasters; bottom centre the stamina bar (only while spending), the four pocket cards and "<ITEM>
IN HAND"; bottom right the cream context card (what the crosshair is on, what the trigger will do
or why not) with hints on a sticky note above it. A home marker with distance floats over your base
and pulses gold while you carry cheese.

---

## 13. Multiplayer at a glance

- **Server-authoritative.** One authority (the host or a dedicated server) runs the real match;
  clients run a replica that moves only their own rat and send requests for everything else, which
  the server checks and applies. Snapshots 20 times a second.
- **Sizes:** a game hosted from the menu holds up to **8v8**; a dedicated server up to **16v16**.
  Bots fill empty seats and hand them over as humans join (and take them back when they leave).
- **Crossplay:** ENet (UDP, port 24565) for hosted, LAN and direct-IP games; WebSocket (`ws://` /
  `wss://`) for dedicated servers, the only kind a browser can join. Desktop players can join both,
  so desktop and browser play together on WebSocket servers.
- **Anti-cheat:** movement validation (no standing inside blocks beyond 0.5 s, no passing through
  more than 0.45 of a block, rise limits for jumps / springs / jetpacks, a max reported speed of 46
  blocks/s, stamina checks), rate limits on requests, and strikes that fade over 30 s; 8 strikes
  removes a player on a dedicated server (hosted games only correct them). The checks are generous
  on purpose so lag never costs an honest player.
- **Lobby, results flow and admin:** optional playground lobby, host picks Next game / Back to the
  lobby / Main menu; spectator camera; admin panel (kick, ban, switch team, send home, end match,
  pause bots, message, server password).
- **Status:** the public server list is empty today, so browser players can't play online yet;
  hosting from home needs a forwarded UDP port (no relay or NAT punch-through).

---

## 14. Key balance numbers

Values from `scripts/core/config.gd`, `scripts/match/class_defs.gd`, `scripts/world/blocks.gd`,
`scripts/actors/rat.gd` and `scripts/match/menagerie.gd`.

| Area | Tunable | Value |
|---|---|---|
| Movement | Base walking speed | 5.5 blocks/s x class speed (0.85-1.25) |
| Movement | Carry speed by cheese held | 52% / 40% / 30% (1 / 2 / 3+) |
| Movement | Highway speed | x1.6 |
| Movement | Jump / double jump height | about 1.4 / +1.2 blocks |
| Movement | Spring launch | 15.5 blocks/s (about 5 blocks up), cap 30 |
| Movement | Max run / fall speed | 40 / 30 blocks/s |
| Stamina | Pool / regen | 100 (Digger 150) / 14 per s |
| Stamina | Dash / dash carrying / double jump | 25 / 40 / 10 |
| Stamina | Sprint | x1.45 speed, 18 stamina/s |
| Feel | Coyote time / jump buffer | 0.1 s / 0.12 s |
| Digging | Swings per second / reach | 3 (Digger x1.35) / 4.5 blocks |
| Digging | Hits: dirt, stone, scrap, cheese, obsidian | 2, 4, 5, 3, 12 |
| Cheese | Bonk range / cooldown / pickup lock | 2.4 blocks / 2 s / 2 s |
| Cheese | Vault raid time | 3 s (frozen while a defender is home) |
| Cheese | Default goal / map cheese per goal point | 8 (3-250) / at least 2.5 |
| Cheese | Crumb spacing / lifetime | 1.4 blocks / 25 s |
| Cheese | Relay pass range / boost | 16 blocks / +35% for 1.5 s |
| Cheese | Delivery streak | 3 banks in 20 s = 3 scrap |
| Economy | Starting scrap (PvP / Menagerie) | 6 / 50 |
| Economy | Scrap per block | 2 x multiplier |
| Economy | Cheese Race multiplier | 1 + (both teams' banked / goal) x 1.5 |
| Economy | Scrap Race multiplier (per team) | 1 + (own vault / 8) x 1.5 |
| Economy | Scrap Race goal / bonk scrap loss | 300 (50-3000) / half unbanked, at least 4 |
| Express | Bonus formula | round(max(1, round(dist/8)) x (1 + 0.5 x min(gizmos, 8))), clamped 2-60 |
| Moon | First drop / interval / idle crumble / stall crumble | 45 s / 60 s / 30 s / 20 s |
| Moon | Celestial / side value | 2 cheese, 2x bonus / 1 cheese, 1.5x bonus |
| Explosives | TNT radius / power / fuse | 2.9 / 10 hits / 2 s |
| Explosives | Mobile TNT radius / power / fuse | 2.4 / 6.5 / 3 s |
| Explosives | Impulse Grenade radius / push / fuse | 4 blocks / 13 blocks/s / 0.4 s |
| Traps | Mouse trap stun / decoy daze / paperweight squish | 1.5 s / 1.5 s / 1.5 s |
| Traps | Own / enemy digs to clear a placed trap | 5 / 15 |
| Siege | Cannon reload / shot cost / rat launch | 2.2 s / 2 scrap / 36 blocks/s |
| Gear | Jetpack thrust / cooldown | 1.1 s / 5 s |
| Gear | Shield up / cooldown | 5 s / 8 s |
| Gear | Grapple cooldown / throw speed | 5 s / 11-37.5 blocks/s |
| Teleporter | Wait / recharge | 0.5 s / 6 s |
| Capture | Haul speeds (1 / 2 / 3 / 4+ rats) | 45 / 65 / 80 / 92% |
| Capture | Auto-return / stalemate | 20 s / 45 s |
| Setup Phase | Length / stipend / Scouts cross at | 75 s / 20 scrap / 30 s |
| Menagerie | Day / first night / growth / max night | 180 / 120 / +30 / 420 s |
| Menagerie | Vault start / nights to win | 12 cheese / 5 |
| Menagerie | Raid base / per night / per extra rat | 26 / +2 / +10% |
| Menagerie | Knocks to send home / window / out | 4 / 10 s / 10 s |
| Menagerie | Nest hits / scrap | 42 / 14 |
| Menagerie | Machine hp / speed scale | 90% (+4%/night, up to +40%) / 70% |
| Menagerie | Sentry hp / upgrade costs | 120 / 75, 150 |
| Menagerie | Tool upgrade tiers | 25 / 50 / 90 |

---

## 15. Known issues, rough edges and open design questions

**Rough edges (none block a match):**
- Legacy rat side views, menu art strips and most sound effects are placeholders being redrawn.
- No public servers yet (browser players can't play online); hosting from home needs port
  forwarding; no in-game bug report link or crash reporting.
- Team score can pass the goal ("9 / 8").
- **You can't stand on a spring:** any contact launches (good as a trap, awkward as furniture).
- **Gizmo paths assume the rat keeps running** the way it was thrown: let go of the stick and you
  land a little short of the chalk, run on and you land past it. Chains past the next launcher,
  highways and zip-lines aren't drawn.
- Bots use only a subset of the toys (no abilities, machines, Mobile TNT, White-Out, paperweights,
  Magnet, chisel, pantograph; no sentry buying), treat carved blocks as solid, and go the long way
  round their own team's builds by design.
- **Machines are one block big**, so cranes and cannons read as toys rather than heavy machinery;
  big Menagerie bosses look bigger than they collide.
- The pantograph copies building materials only (no gadgets); the chisel edits one microvoxel at a
  time (no brush sizes).
- The third-person camera pulls in to near first person inside 1-block tunnels.
- Two Sticky Hands can take turns on one rat; untested whether a ring of hands can juggle a rat.
- Clotheslines are re-sent in every online snapshot (capped at 3 per rat).
- The "enemy gizmo by your belt" route-alert effect technically reaches both teams (only the sound
  is filtered).
- Steam features (lobbies, invites, achievements, Deck keyboard) not started; macOS and Windows
  builds unsigned.

**From the Moon Cheese route playtest (all bugs fixed; design notes that remain):**
- The **TNT block is a weapon, not a launcher**: it wrecks belts near it and pushes cheese only a few
  blocks; Impulse Grenades and Mobile TNT are the precise launchers.
- A **highway in a belt gap stops cheese dead** (highways carry rats, not cheese) though it looks
  like a belt from above.
- **Hijacking a belt is cheap:** one enemy wall spring beside it diverted every passing cheese; a
  full trap lane (squeaker, trap, sticky, pitfall, paperweight) only delayed a raider from about
  2.8 s to 6.3 s. There is now an alert, but no "settling" delay.
- A broken route now costs one Moon drop (the stalled cheese crumbles after 20 s) instead of the
  rest of the match, with no on-screen explanation of why it crumbled.

**Deliberately removed:** a "dig your last placement within 3 s to undo it for a refund" feature
was built and then taken out on request. Do not suggest it back without a new argument.

**Open balance questions the developer has listed:**
- Is goal 8 the right default Cheese Race length?
- Is a 3 s vault raid too fast when you're alone on defence?
- Is the Digger simply the best class?
- Menagerie: are nights 3-6 right after the raid-size cut (about 42 machines with four rats on night
  3)? Are tool upgrade prices (25 / 50 / 90) right? Do the bosses (Iron Tom 675, The Shredder 600)
  still threaten once upgrades are bought?
- The four newest arenas: route lengths, how often side Moon pads are contested, the Cheese Moon's
  ramp-only crater.

**Planned next work:** a "Report a bug" link and a public `wss://` server before an itch.io alpha;
bots that use abilities, machines and Mobile TNT; Steam (Phase 2); final art and sound.

**Next-wave gizmo ideas already in the style guide (design only):** Pneumatic Bendy-Straw Tube
(sucks cheese in one end, shoots it out the other, "FWOOP!"), Rubber-Band Pinball Bumper (bounces
anything back faster, "TWANG!"), Paper-Cup Catcher Funnel (3 x 3 hopper that catches flying cheese
and drops it neatly below). Every gizmo must stay grid-driven or batched, with no per-gizmo
physics areas and no dynamic lights, and pass the silhouette / three-beat juice / 1 Hz / Potato
checklist.

---

## 16. Brainstorm prompts

Questions worth asking the other assistant:

1. **Mode balance:** Cheese Race, Scrap Race and Capture the Cheese share a map and toolbox. Which
   gizmos, traps and classes are dominant or useless in each, and what single rule change per mode
   would most sharpen its identity?
2. **Contraption vs carrying:** Cheese Express pays up to 60 scrap (120 for the Celestial) for a long,
   many-gizmo route. Is that enough to make building a delivery line worth more than just walking
   the cheese home with an escort? How would you tune distance vs gizmo count?
3. **Counterplay to pipelines:** one enemy wall spring can hijack a whole belt line. What
   office-supply-themed counters or "route security" tools would keep hijacking fun but not
   oppressive?
4. **New gizmos:** propose five new gizmos that fit the desk-drawer papercraft theme (straws, rubber
   bands, paper cups, binder clips, push pins, staplers...), each with a clear silhouette, a
   three-beat juice description, a price, and how it interacts with Cheese Express and Moon Cheese.
5. **Onboarding gaps:** given the tutorial (ten steps), starter goals, "Next:" hints, gizmo-path
   chalk and "what got you" notes, what will a brand-new player still not understand in their first
   three matches? What is missing between "I banked a cheese" and "I built a Rube Goldberg line"?
6. **The Digger question:** with 3 carry, 150 stamina and 35% faster digging, is the Digger strictly
   best? Suggest class tweaks or new abilities that give the Scout, Builder and Saboteur equally
   strong reasons to be picked.
7. **Defence vs offence:** a vault raid takes 3 s and is frozen by any defender at home. Is defending
   fun? What would make a defender's job active rather than standing still?
8. **Menagerie pacing:** day 180 s, nights 120-420 s, raids of about 26-51 machines, bosses every third
   night. Where will the mode drag or spike, and what would you add to the day phase so it isn't just
   "build walls and wait"?
9. **Bots:** bots never use abilities, siege machines or Mobile TNT. Which of those would most improve
   offline play if bots learned it first, and what simple behaviour would be convincing?
10. **Extras and Modifiers:** which combinations are degenerate (e.g. Fragile World + TNT Madness, Low
    Gravity + Super Springs), and suggest three new Extras that fit the office/household theme.
11. **Scrap economy:** prices run from 3 (ice) to 50 (sentries) with 6 starting scrap and 2 scrap per
    block times a growing multiplier. Is the early game too poor to build anything fun? Should there
    be a comeback mechanic beyond Underdog?
12. **Machines as toys:** siege machines are one block big. How could cannon, crane and bulldozer feel
    heavier and more dramatic without multi-cell physics?
13. **Spectacle and readability:** with 16v16, gizmo chains, moon drops and Extras, how do you keep the
    clear-centre HUD and no-strobe rules while still telling players what just happened?
14. **Session hooks:** hats, Paper Stocks, achievements and ribbons are the current progression. What
    light, non-pay-to-win goals would bring players back for "one more match"?
15. **Capture the Cheese:** Team Haul rewards grouping around the wheel. Does that make it a slow
    blob-vs-blob mode? How would you encourage flanking, decoys and gizmo-assisted wheel moves?
