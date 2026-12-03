# Mechanical Menagerie

A co-op PvE mode on branch `mechanical-menagerie` (from `base2`). Every rat
joins one **magenta colony** against clockwork automatons.

*Build by day, defend by night, outsmart the machines.*

## How a game goes
- **The vault.** The colony vault (team 0's base) starts with
  `MM_START_CHEESE` (8) cheese. Cheese you dig up and bring home goes in, as
  usual.
- **Day** lasts `MM_DAY` (120 s). Gather scrap and cheese, build defences,
  buy and upgrade sentries, and go out and wreck **automaton nests** (dark red
  kennels with a glowing slit). Each nest takes 14 dig hits and bursts into
  14 scrap.
- **Night** lasts `MM_NIGHT` (180 s) the first time, longer than the day, and
  every night after that is `MM_NIGHT_GROWTH` (30 s) longer, up to 7 minutes. Every nest sends
  machines, trickled out over the first two thirds of the night:
  `(36 + 24 × (day − 1)) × difficulty` a night (up to 110 alive at once). Machines
  have double the roster hp, plus 5% more each night, up to +75%. The screen
  stays dark from dusk until dawn. **Iron Tom**
  turns up on every third night and on the final one.
- **Stealing.** A machine that reaches the vault grabs a couple of cheese (in
  half a second; a rat standing on the vault doesn't stop it, it swipes at
  them as it works) and
  hauls it back to a nest:
  - Cheese Fox: 3, and grabs twice as fast
  - Iron Tom: 4
  - Tunnel Snake: 1
  - Red Mites: none

  Carriers run home a little *faster* than usual, following a second flow
  field that leads to the nests. **Only cheese delivered to a nest is lost**;
  scrap a carrier and its cheese drops for you to take back. A machine that
  delivers turns straight round and heads back for more.
- **Sunrise.** Machines still out wind down and seize up (carriers drop
  their cheese), and a new nest appears, up to `MM_SPAWNERS_MAX` (10).
- **Winning and losing.** Survive the chosen number of nights to win (3 to
  10, or endless). You lose when the vault is empty and no stolen cheese is
  still in transit. Starting protection: until the first night is over, the
  last cheese can't be taken.
- **Health and respawning.** Rats have `MM_RAT_HP` (100) hp and regenerate
  after 4 s without being hit. At 0 a rat is knocked out: it drops any
  cheese and is back at the colony 10 s later (a countdown shows mid-screen).
  After respawning a rat is **protected for 3 s**: the machines can't hurt it,
  and it can't use the wrench or Pump Gun on them.
- **Three strikes.** A rat hit by machines 3 times inside 30 s is sent
  straight back to the colony (dropping any cheese), with the same 3 s of
  protection.
- **No harm between rats.** Bonks between rats work exactly as in the other
  modes.

## Tools (Q; J switches)
- **Pump Gun.**
  - The first press fires a tethered nozzle into the machine you aim at, up
    to 11 blocks away, and slows it to 40% speed (it keeps moving).
  - Every pump does `MM_PUMP_DMG` (4) damage and inflates it. At
    `3 + hp/25` pumps it is blown up full: that last pump does **3×** damage
    and lets go of the nozzle. If that finishes it, it pops into 1.5× scrap;
    if not, it slowly shrinks back to its own size over 3 s (still slowed)
    and can be pumped again after.
  - Stop pumping and after 1.6 s it deflates and breaks free.
  - **Iron Tom** can be pumped, but needs 40 pumps and isn't slowed.
- **Tinker Wrench.**
  - 22 damage plus knockback on machines. The Drill Serpent's armoured head
    takes half damage from the front.
  - At a damaged sentry it repairs 25 hp for 1 scrap.
  - At a sentry in full repair it **upgrades** it, for 75 then 150 scrap.

A miss (wrench at nothing, Pump Gun with nothing in range) costs a
`MM_MISS_CD` (1 s) cooldown.

Both tools are drawn held: in first person (two paws on the Pump Gun, whose
pump strokes with each press; the wrench chops across the view) and in third
person beside the rat. In first person, digging shows the rat's claws raking
at the ground. Paper-and-foil models: `scripts/actors/tool_models.gd`,
`scripts/actors/view_model.gd`.

Upgrades and workshop purchases draw on **shared colony scrap**: what you
carry first, then the colony pool (deposit scrap into the pool with B at
base).

## Look and night

- Machines have **glowing eyes**: an unlit bright orange with a soft halo,
  so they stand out in the dark.
- A scrapped machine bursts into a small pop of **paper confetti** that
  flutters down.
- **Night is moonlit**: the sun turns a dim blue-white, the shade goes cool
  blue and a light blue wash darkens the painted sky (on every map; the
  old red night on the Cavern Fields is gone).

## Attacks

Every machine waits at least `MM_ATTACK_CD` (1 s) between attacks, on rats
and on sentries alike.

## Getting unstuck

Machines follow the flow field to the vault (or, carrying cheese, to a nest).
When they stop making progress they hop, then chew through what is in the way
(after 0.9 s; breakers, excavators and Iron Tom after 0.5 s). When the way on
is upward they dig a stair rather than a tunnel: headroom above, then the
space on top of the block ahead. Off the field entirely (walled in, down a
hole) they head straight for the vault, digging. Stuck for 3.5 s against
something they can't break, they try a sidestep.

## Defences (workshop, Defense tab, Menagerie only)

| Sentry | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| **Scrap Sentry** (50 scrap) | single barrel, 9 dmg, range 10, 0.55/s | twin barrel, 2×9 dmg, range 12, 0.85/s | rotary cannon, 6 dmg, range 14, 3/s |
| **Glue Sentry** (50 scrap) | single target, slows 2.5 s, 0.35/s | wide spray (2.2 radius), 3 s, 0.4/s | spray plus glue pools that linger 6 s, 0.4/s |

Upgrades: tier 2 costs 75 scrap, tier 3 costs 150.

Sentries have 120 hp. Breakers claw them, a Tricktail Fox jams them for 5 s,
and Red Mites cling to them and slow their fire. At 0 hp a sentry is wrecked
until someone repairs it.

Everything else in the game works on machines too:
- springs, conveyors, ladders, water and ice move them like any rat
- sticky pads slow them
- pitfalls drop them
- mouse traps snap them (stun plus 20 dmg)
- lava burns them
- TNT, Mobile TNT and Scrap Cannon blasts hurt and throw them
- Team Blocks and Team Gates are walls to them (breakers chew through)

## The roster

| Machine | From night | Role | What it does |
|---|---|---|---|
| Hound | 1 | hunter | Runs rats down; +12% speed per pack-mate nearby (up to 3) |
| Pouncer Cat | 1 | hunter | Leaps over obstacles at rats within 7 blocks |
| Red Mites | 1 | swarm | Come in fours; cling to rats (−10% speed each, max −50%) and to sentries; **dash or double jump** shakes them off |
| Scrapclaw Cat | 2 | breaker | Hunts sentries (2.5× damage to them) and claws through walls |
| Tunnel Snake | 2 | hunter | Small and fast; slips through narrow passages; bite stuns briefly |
| Webspinner | 2 | hunter | Shoots webs that slow rats; climbs walls |
| Cheese Fox | 2 | thief | Goes for the vault, grabs 3, runs |
| Bulldog Rammer | 3 | breaker | Charges in a line: smashes weak blocks, bowls rats over, rams sentries |
| Coil Viper | 3 | hunter | Constricts: the rat can't move for a moment, then is slowed |
| Sneakfox | 3 | hunter | Camouflage: sentries can't see it for 4 s at a time; ambush bonus damage |
| Wallcrawler | 3 | hunter | Climbs walls; drops on rats from above |
| Tinker Spider | 4 | support | Repairs damaged machines nearby (14 hp/s); left alone 8 s at a wrecked nest, rebuilds it |
| Tricktail Fox | 4 | breaker | Jam pulse switches sentries within 7 off for 5 s |
| Drill Serpent | 4 | excavator | Bores straight through diggable terrain; armoured head |
| Clockwork Rat | 2 | thief | Raids the vault like the rest (carries 2). Digs fastest of all (3× power, chews after 0.25 s) and **builds with dirt**: a step to hop up a wall, a pillar under itself when boxed in, a bridge over a gap (never inside a base) |
| **Iron Tom** | 3, 6, 9... | boss | 1800+ hp (900 × 2, growing nightly). Ground slam (4.5 radius, knockback, cracks ground); summons Pouncers; enrages below 40% (faster) |

Every machine drops scrap (2 plus its own bonus) when destroyed; Iron Tom
drops 32.

## Maps
**The Cavern Fields** (`mm_map: "cavern"`) is the mode's default map
(`scripts/world/cavern_fields.gd`). It uses the same 128 × 128 world as
every other map: making the world bigger would mean reworking the voxel
arrays, meshing, saves, online transfer and shader textures, and would make
online joins slower. The layout fits fine at this size:
- **The battlefield.** A wide, gently rolling field round the colony in the
  near corner, levelled near the base.
- **The ridge.** Cliffs about 13 blocks high arc round the far sides, with
  **six great cave mouths** in them.
- **The caves.** An arched passage leads back to a chamber lit by a lava
  pool. The **nests hide here**, three slots per chamber, and the first
  nests and each night's new one fill them.
- **Tunnels.** A tunnel dives from each chamber under the field and breaks
  out in a sinkhole partway to the colony.
- **Paths.** Dirt paths lead from the colony to every cave.
- **Ruins.** Broken brick ruins hold scrap and cheese.
- **Landmarks.** Wooden watchtowers have ladders and a lamp on top, and
  there are a few trees.
- **Underground.** Scrap seams, buried cheese and obsidian.
- **Night.** Moonlit blue-white, like every map.

**The Island** (`mm_map: "island"`) is the Cheese Race island, with nests
out in the open.

The setup page offers both maps under the Menagerie settings.

## Settings
- Set up on the setup page: **Mechanical Menagerie**.
- **Nights to survive:** a slider, 0 = endless.
- **Machines:** Easy 0.7×, Normal 1×, Hard 1.45×. This scales wave size
  (machine toughness is the same on every difficulty).
- **Colony rats:** you plus bot helpers. Online, players take their seats.
- Hidden settings keys for tests and servers: `mm_day_len`, `mm_night_len`.
- All other balance knobs are `MM_*` constants in `scripts/core/config.gd`.

## Architecture
- **`scripts/match/menagerie.gd` (`MenagerieSystem`)** is the whole mode.
  `Match` holds one instance (`m.menagerie`), and it is inert unless
  `mode == "menagerie"`. It covers:
  - the clock
  - nests and waves
  - the AI and abilities
  - the tools and sentries
  - snapshot, apply and glide for online play
- **`scripts/actors/automaton.gd` (`Automaton extends Rat`)**:
  - It is a Rat body with its own size and speed rules.
  - It reuses the rat's deterministic voxel movement, so every gadget and
    terrain rule applies.
  - Automatons are **not** in `Match.rats`. That keeps every rat system
    (scores, HUD, networking codec, bots) untouched.
- **Navigation is one flow field (`NavField`).** It is a breadth-first
  search from the vault over every cell a machine can stand in. Moves are to
  a neighbouring column one block up, level, or up to three down.
  - It is rebuilt incrementally, 900 cells a tick, and swapped in when done,
    so it follows the terrain as rats dig and build.
  - It only rebuilds while machines are about or night is coming.
  - Machines walk downhill on it.
  - Hunters steer straight at rats within 16 blocks.
  - Anything stuck hops, climbs (climbers) or chews through the block in
    front (breakers in 0.6 s, others in 2 s).
- **Authority.** The server, or a hosted game, runs everything. Players'
  games get `snap["mm"]` (machines, sentries, tethers, glue pools, mites,
  knocked-out rats, the clock) and their own `hp` in their private data,
  and slide machines along between snapshots.
  - Player actions are the existing `try_use_equipped` request, checked by
    the server.
  - Dash and double-jump effects reported by players' games shake off mites
    on the server (`CLIENT_FX` gained `double_jump`).
- **Blocks.** Three new blocks are appended before `COUNT`: Automaton Nest,
  Scrap Sentry and Glue Sentry. Sentries are non-opaque like the siege
  machines and are drawn by the view.
- **`scripts/match/menagerie_view.gd`** is presentation:
  - **machines:** clockwork-animal toy models built from boxes per body type
    (cat, dog, fox, spider, snake, drill, mite). They have rusty cardboard
    armour plates, metal legs and gears, spring tails and glowing red eyes;
    Iron Tom has a crown.
  - **animation:** leg swing, snake wiggle, spinning drill, inflation and
    wobble while pumped, hit flash, health bars, and a cheese stack on
    carriers.
  - **sentries:** the three tiers, each looking different.
  - **other:** tethers, glue pools, mites orbiting rats, the night tint and
    sky, and effects and sounds built from the existing sound set.

## Performance
Measured with `tests/dev/menagerie_soak.tscn` (headless, 4 colony bots, three
full days and nights):
- **0.67 ms per tick** for the whole Menagerie step, of which **0.38 ms** is
  the flow field.
- About **1.4 ms per tick** for the whole match, against about 1.0 ms for a
  Cheese Race with the same bots.
- Worst tick **12 ms**.
- Up to 26 machines alive at once.

Machines are capped at `MM_MAX_ALIVE` (48).

## Tests
- **Unit tests** (`tests/test_runner.tscn`):
  - `menagerie_mode`
  - `menagerie_nav_and_hound`
  - `menagerie_wrench_and_pump`
  - `menagerie_vault_raids`
  - `menagerie_sentries`
  - `menagerie_mites_and_endings`

  The full suite passes.
- **Network test** (`tests/dev/mm_net_host.tscn` + `mm_net_client.tscn`):
  - a client joins a hosted Menagerie, is seated in the colony, gets the kit
  - it sees night fall and the machines move
  - it latches its Pump Gun on through the server

  All checks pass.
- **Rendered rig:** `tests/dev/menagerie_showcase.tscn`.
- **Soak:** `tests/dev/menagerie_soak.tscn`, with environment variables
  `DAYS`, `DIFF`, `SIZE`, `MODE` and `STEPS`.

## Not done yet, or simplified
- Collision sizes: big machines (Iron Tom, Bulldog) look bigger than they
  collide. Bodies are at most about 1.6 tall, and big ones break through
  rather than path around.
- (Tinker Spiders heal machines and, left alone at a wrecked nest for 8 s, rebuild it.)
- The Pump Gun's tether is server-side state drawn as a sagging line. There
  is no first-person gun model.
- Models are code-built boxes: placeholders for the artists, like the rest
  of base2's art.
- Bots defend at night, but don't buy or upgrade sentries.

## Test results (latest run)
- Unit tests: **1490 checks, 0 failed**. This includes the 7 Menagerie tests.
- Controller test run: **PASS**. The workshop-category check was updated,
  because Defense only has items in this mode.
- Smoke play-through: the same 4 known failures as on `main` (Xvfb mouse
  timing). Nothing new.
- Network pair (`mm_net_host` / `mm_net_client`): all checks pass.
- Soak (4 bots, 3 full days): the colony survives (34 machines scrapped),
  at 1.4 ms per tick.
- Screenshots: `docs/menagerie_screens/`.
