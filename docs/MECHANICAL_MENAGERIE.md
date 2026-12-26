# Mechanical Menagerie

A co-op PvE mode on branch `mechanical-menagerie` (from `base2`). Every rat
joins one **magenta colony** against clockwork automatons.

*Build by day, defend by night, outsmart the machines.*

## How a game goes
- **The vault.** The colony vault (team 0's base) starts with
  `MM_START_CHEESE` (12) cheese, and every rat starts with 50 scrap,
  50 dirt and 20 stone. Cheese you dig up and bring home goes in, as
  usual.
- **Day** lasts `MM_DAY` (180 s). Ready early? Press **F** (when you're
  not looking at a siege machine) to vote; once every player has voted
  (bots always agree) dusk falls in 3 s. The right-hand corner box shows
  the count. Gather scrap and cheese, build defences,
  buy and upgrade sentries, and go out and wreck **automaton nests** (dark red
  kennels with a glowing slit). Each nest takes 42 dig hits (`MM_SPAWNER_HITS`;
  three times what it was, so wrecking one is a job, not a detour) and bursts
  into 14 scrap.
  - **Guards:** 2 machines at each nest by day (3 from day 3, 4 from day 5, one more with four
    rats). They go for any rat within 9 blocks and stay near the nest. Hit it, and another climbs out
    every 4 s. Bring a friend.
  - At dusk the guards join the raid, as part of it.
- **Night** lasts `MM_NIGHT` (120 s) the first time and 15 s longer each
  night after, up to 7 minutes. The screen stays dark from dusk until dawn.
  - **The raid** is `(26 + 8 × (day − 1)) × difficulty × colony size`
    machines from four nests, where colony size is `1 + 0.1 × (rats − 1)`
    (1 rat 1×, 4 rats 1.3×, 8 rats 1.7×). Every nest past four (one turns up
    each dawn) adds 4% to that, and **each nest sends an equal share** of the
    whole. **The last night sends 1.25 times as many.** With one rat and no nests wrecked that is
    26, 35, 45, 56 and 84 on nights 1 to 5 (34, 46, 59, 73 and 109 with four rats). Every night is
    busier than the one before, not only longer. Wreck a nest by day and tonight's raid is
    smaller; wreck one at night and the rest of its share never comes; **wreck them all and the
    night is quiet** (a boss still comes on its night). By morning there are at least 4 nests again.
  - **Three waves:** the *opening assault* (45% of the machines, early, mostly
    followers), the *midnight siege* (30%, heavy on specialists and
    breachers, with a siren) and the *final frenzy* (25%, a last rush before
    sunrise).
  - **The mix** (followers / specialists / breachers): night 1 73/22/5,
    night 3 67/24/9, night 5 61/26/13, night 10 52/28/20, blended in between.
    Breachers start rare (about 5%) and grow every night.
  - **Themed nights** (always night 4, 7, 10...; others from night 3 now and then; never a boss night): half
    the raid comes from the theme: *The Great Hunt* (Hounds, Pouncers),
    *Clamper Swarm*, *Fox Raid* (Cheese Foxes), *Ink Storm* (Inklings) or
    *The Stampede* (Stampede Rhinos, Staplejaw Tigers).
  - Up to 110 machines alive at once. Machines have 90% of their roster hp
    (`MM_HP_MULT`, bosses included) plus 4% a night (up to +40%): later
    nights get harder by their mix, not by hp.
  - **A boss** turns up on every third night and on the final one: Iron
    Tom and The Shredder take turns, Iron Tom first. Five nights: Iron Tom on night 3, The Shredder
    on night 5.
- **Stealing.** A machine that reaches the vault grabs **one cheese** (in
  half a second; a rat standing on the vault doesn't stop it, it swipes at
  them as it works) and hauls it back to a nest. **No machine holds more
  than one cheese at a time** (Clampers none); the Cheese Fox grabs twice
  as fast.

  **Loose cheese** on the ground is fair game too: an empty-handed machine
  goes for any within 10 blocks and grabs it; it carries it to a nest like
  vault cheese.

  Carriers are **slowed by the cheese**: 70% of their speed
  (`MM_HAUL`; the Cheese Fox 85%), following a second flow field that leads
  to the nests. Cheese delivered to a nest is lost for good;
  scrap a carrier and its cheese drops for you to take back. A machine that
  delivers turns straight round and heads back for more. **The moment the
  vault is empty the colony falls**, even with cheese still being carried
  off, so guard the last few.
- **Sunrise.** Machines still out drop their cheese, slump and wind down
  over 2.5 s, their eyes flickering out, then they're gone. A new nest
  appears, up to `MM_SPAWNERS_MAX` (12), and wrecked ones grow back until there are 4.
- **The last cheese.** While only the protected last cheese is left (the
  first night), every machine, not just the hunters, goes after the colony's
  rats within `MM_EMPTY_HUNT` (40) blocks; the colony is told once a night
  when it happens.
- **The clock.** The machines box at the bottom right of the screen shows
  the machine count and, under it, the day or night and the time left
  ("NIGHT 2 - 1:23 left").
- **Winning and losing.** Survive the chosen number of nights to win (1 to
  10, or 0 for endless). **You lose the moment the vault reaches 0 cheese**
  (cheese still on a machine's back doesn't save you). Starting protection:
  until the first night is over, the last cheese can't be taken.
- **Knockback, not health.** Rats have no hp in this mode. A machine's
  attack knocks the rat away, staggers it and **knocks one carried cheese
  loose**. **Four knocks inside a rolling 10 s** sends it back to base: it
  drops all the cheese it still carries, is out for 10 s (a countdown shows
  mid-screen), then has 3 s of protection (it can't be hit, and can't use
  the wrench or Pump Gun). The bottom bar shows "Knocks N/4"; knocks older
  than 10 s drop off.
- **No stun-locks.** After a knock lands, no other can for 0.7 s.
- **Dodging.** A dash or a double jump makes a rat untouchable for a moment
  (and shakes Clampers off).
- **Each machine disrupts in its own way** (no damage numbers):

  | Machine | What its hit does |
  |---|---|
  | Hound | moderate knockback |
  | Pouncer Cat | powerful knockback along its pounce |
  | Stampede Rhino | bowls you away (big knock and lift) |
  | Staplejaw Tiger | a chomp: holds you a moment longer |
  | Inkling | a splash of ink: a short knock and a 1.5 s slow |
  | Iron Tom | massive knockback all round his slam |
  | The Shredder | heavy knockback; its spat debris knocks you from range |
  | anyone else | ordinary knockback |

  Clampers latch on and slow you (10% each) but never count as knocks;
  neither does any other passive slow.
- **Who the machines go after.** The vault comes first. On the way:
  - a rat **carrying cheese** is a target for every machine nearby;
  - a rat that **hits a machine** (wrench or Pump Gun) gets hit back for 6 s;
  - a rat **digging at a nest** draws the machines round it for 8 s;
  - a rat **standing in a machine's way** gets knocked aside (not chased);
  - a rat building or **repairing a sentry**, or otherwise minding its own
    business, is left alone;
  - except by **Hounds, Pouncer Cats, Clampers and the bosses**, which hunt any rat.
  - **Short sight:** a machine only notices a rat within `MM_SIGHT` (5) blocks
    (Hounds 7). Once it is after one, it keeps chasing until that rat is
    `MM_SIGHT_KEEP` (9) away. Two things reach further: rats near an empty
    vault (`MM_EMPTY_HUNT`, 40) and a rat that hit the machine (14).
- **No harm between rats.** Bonks between rats work exactly as in the other
  modes.

## Tools (in the Tools pocket, 1)
- **Pump Gun.**
  - The first press fires a tethered nozzle into the machine you aim at, up
    to 11 blocks away, and slows it to 40% speed (it keeps moving).
  - Every pump inflates it; pumping does no damage of its own. Pumps are
    deliberate (one every 0.32 s, `MM_PUMP_CD`) and each one swells the
    machine visibly: full, it is 2.6× its size and wobbling. At
    `2 + roster hp / 25` pumps (Hound 4, Stampede Rhino 7) it **bursts, whatever
    its hp**: it pops into 1.5× scrap and the blast hits every machine within
    3.6 blocks for up to 50 (and throws them), so pump the one in the crowd.
  - Stop pumping and after 1.6 s it deflates and breaks free.
  - **Iron Tom** isn't slowed. 19 pumps blow him up full: he loses a
    quarter of his hp and shrinks back over 3 s before he can be pumped
    again (so 76 pumps alone, fewer with help).
- **Bonk** (left mouse with nothing else in hand, at a machine in reach):
  shoves the machine back (`MM_BONK_PUSH`; big machines budge less, Iron Tom
  barely), **stuns** it for 1.2 s (`MM_BONK_STUN`; a boss 0.4 s,
  `MM_BONK_STUN_BOSS`) with stars circling its head, **knocks any cheese it
  carries loose** onto the ground, and does a little damage (3,
  `MM_BONK_DAMAGE`; a Clamper has 8 hp, a Hound 40). It knocks a
  Clockwork Rat off its building and the machine notices who did it.
- **Tinker Wrench.**
  - 22 damage plus knockback on machines.
  - At a damaged sentry it repairs 25 hp for 1 scrap.
  - At a sentry in full repair it **upgrades** it, for 75 then 150 scrap.
- **Magnet** (gear, 12 scrap): press it and every loose scrap and dropped cheese within 6
  blocks flies straight to you, and the machines near you are tugged a step toward you and
  knocked off balance (a boss half as far). Pull a machine onto a pitfall or under a
  paperweight. Recharges in 5 s.
- **Rat Grapple Gloves** (gear): pick up any machine but a boss (its cheese falls loose, and it can't
  fight while held; it wriggles free after 3 s) and throw it. Where it lands, hits a wall or hits
  another machine, it takes 30 damage and every machine within 2 blocks takes 18 and is bowled over.
- **Tool upgrades** (Workshop > Tools, Menagerie only; each 3 tiers at 25,
  50 and 90 scrap, `MM_UP_*` in config):
  - **Pump Speed**: a pump every 0.26 / 0.21 / 0.17 s (from 0.32), each pump
    inflates 1.25 / 1.5 / 1.8 times as much, and pumping Iron Tom hurts him
    1.2 / 1.4 / 1.65 times as much.
  - **Burst Blast**: a burst you cause reaches 4.6 / 5.6 / 6.6 blocks (from
    3.6) and hits for up to 65 / 80 / 100 (from 50).
  - **Wrench Swing**: 28 / 35 / 44 damage (from 22) and a sweep that also hits
    machines within 1.6 / 2.3 / 3 blocks of the one you swing at (70% damage),
    pushing them all away from you harder (bosses budge a little).
  - Upgrades are yours (not the team's) and last the match.

A miss (wrench at nothing, Pump Gun with nothing in range) costs a
`MM_MISS_CD` (1 s) cooldown.

Both tools are drawn held: in first person (two paws on the Pump Gun, whose
pump strokes with each press; the wrench chops across the view) and in third
person beside the rat. In first person, digging shows the rat's claws raking
at the ground. Paper-and-foil models: `scripts/actors/tool_models.gd`,
`scripts/actors/view_model.gd`.

Upgrades and workshop purchases draw on **shared colony scrap**: what you
carry first, then the colony pool (deposit scrap into the pool with B at
base). Teleporter pads too. The workshop's scrap line shows what you can
spend: "Scrap: 25 (you 5 + colony 20)"; its prices are what checkout charges.

## Look and night

- Machines have **glowing eyes**: an unlit bright orange with a soft halo,
  so they stand out in the dark. The eyes of the machines nearest the camera
  also cast **real light** (red-orange, about 4.5 blocks, brighter at night)
  on the ground and walls round them: a pool of lights moved between the
  nearest machines (12 on High graphics, 6 on Medium, 3 on Low), since a
  light per machine would cost too much in a big raid.
- Machines **carrying cheese leave a crumb trail**, like rats, so you can
  follow a thief to its nest.
- A scrapped machine bursts into a small pop of **paper confetti** that
  flutters down.
- **Night is moonlit**: the sun turns a dim blue-white, the shade goes cool
  blue and a light blue wash darkens the painted sky (on every map; the
  old red night on the Cavern Fields is gone).
- **The moon is made of cheese.** At night the sky shader fades the sun
  disc out and a paper-cut cheese moon in: a warm yellow disc with a darker
  cut rim, paper grain and six shaded holes, glowing softly, in the sun's
  place. The sky turns navy and sparse four-point paper stars come out; both
  fade with the night tint at dusk and dawn (`paper_sky.gdshader`, `night`).

## Decoys

Machines with empty paws can't resist a decoy within `MM_DECOY_RANGE`
(16 blocks), ahead of the vault, loose cheese or rats:
- a **Cheese Decoy** block: it goes over, bites in (the decoy is used up)
  and is left dazed for `MM_DECOY_DAZE` (3 s);
- a **Wind-up Decoy**: it chases it down, catches it - and the wind-up goes
  off like TNT right among them.

## Sounds

The mode has its own synthesised sounds (`tools/make_sfx.py`, `mm_*.wav`):
nightfall (a clock bell tolling over grinding gears), sunrise, a machine
climbing out of a nest, a theft ("nyoink"), cheese lost for good (a glum
horn), each Pump Gun pump (higher as it swells), the burst, a machine
falling apart, sentry shots, upgrades and repairs, a rat hit or knocked
out, a raid's next phase (war drums), Iron Tom's slam, a nest wrecked, a
machine fooled by a decoy, and a bonk on tin. Every match (both modes) ends
with a fanfare for the winners or a sad trombone for the rest, over the
music, which dips for it.

## Attacks

Every machine waits at least `MM_ATTACK_CD` (1 s) between attacks, on rats
and on sentries alike.

## Credit and the results screen

Every machine scrapped counts for the colony (the results header) and for
the rat responsible, shown on each rat's results card as **Machines
scrapped**:
- the rat's own wrench, Pump Gun bursts (and the burst's blast)
- its sentries (`Sentry.owner`), mouse traps (`Match.trap_placer`)
- its TNT, Mobile TNT and Wind-up Decoy blasts (`Match.blast(..., by)`)
- its Scrap Cannon (a direct hit does 45, plus the impact blast) and
  Wrecking Crane ball (up to about 50 at full swing)
- lava or a fall finishing off a machine a rat hurt in the last 8 s

## Bots and player-built blocks

Colony bots never dig or chew through a block one of their team's players
built (`Match.placed_team`, `built_by_team()`): they go round instead. The
map's own ground, and blocks bots or machines placed, are dug as before.

## Bots at the workshop and the sentries

Colony bots fight at night with the wrench and Pump Gun, and in between:
- **They keep the colony's sentries up.** A wrecked or damaged sentry sends
  the nearest free bot over (day or night, once no machine is near the
  colony) to repair it with the wrench, 1 scrap a whack **from its own
  pocket**. A sentry in full repair it **upgrades**, paid like a player's
  upgrade (own scrap first, then the shared pool), but a bot never draws
  the pool below `BOT_MM_POOL_KEEP` (100 scrap): that is left for the
  players to spend. (They build some too: below.)
- **They buy their own tool upgrades** at the workshop, one tier at a time
  (Wrench Swing, then Pump Speed, then Burst Blast, the lowest tier first),
  out of their own scrap, keeping `BOT_MM_RESERVE` (10) back for repairs.
  The pool is never touched for these.
- **They put up sentries:** one on day 1, one more each day, up to 4 (yours count).
- **They wreck nests:** every other bot goes for the nearest one, once a day.
- Relaxed bots do neither.
- **They mine toward the next tier**: a bot usually stops detouring for scrap
  at 40, but a colony bot keeps digging until it can afford its next upgrade.

## Walls, routes and breachers

All machines move at 70% of their roster speed (`MM_AUTO_SPEED`; it was 80%).

**Chalk pathing (day).** By day, a dashed chalk line runs along the floor from
every nest to the vault: the exact route tonight's machines take, worked out
with their own route field, so it changes the moment you build or dig (0.4 s
after you stop). Cream chalk in the open: it hugs the ground, steps up single
blocks, curves round corners, and draws a small down arrow where the route
drops two to four blocks. In a tunnel or a cave the dashes run along the
tunnel floor, and a faint see-through dotted line at the surface shows
surface rats where it runs underground (it simply ends; there is no arrow
or ring at the tunnel mouth).
The chalk crosses traps, sticky paper, squeakers and pitfalls, and turns
**gold** there: the machines don't avoid them, so a gold stretch means your
killbox is on their way. Wall every way in and the chalk turns **red**: it
shows the straight dig the machines make toward the vault, with a red **X**
on the block of yours they chew first (a team block, gate or sentry). At dusk
the chalk blows away like dust; it is back at dawn with the new nest.

**Death heat map.** The machines remember where their kind died in the last
half minute (`MM_HEAT_WINDOW`, 30 s). Each death heats its 4×4-block patch of
ground by 1, cooling to 0.5 over the window and then dropping off; 0.35 of it
spills onto the patches round it, so several deaths together make a bigger
hot zone. Twice a second a machine looks 16 steps down its route (to the
vault, or a carrier's to its nest). If a patch on it is at `MM_HEAT_AVOID`
(0.45) or more, which means any death there in the last 30 s, it goes round:
- it picks a point on its route field 7, 10 or 13 blocks off to the cooler
  side of the hot spot and a little past it, and walks there;
- then it takes the route on from there, so it still gets where it was going;
- a hot spot within 8 steps of the end of the route (the vault itself, or the
  nest) it walks into anyway, because that is where it is going;
- if every way round is hot too, or it gets stuck on the detour for 1.5 s, it
  goes back to the route.

So a kill zone that works too well gets walked round: keep moving your
defences, or wall the way round.

Machines follow the flow field to the vault (or, carrying cheese, to a
nest), so walls, mazes, trenches and kill zones shape their path.
- **They come from several sides.** New nests are put as far round the
  colony as they can be from the nests already out (by the angle seen from
  the vault). There are also three **approach gates**, `MM_GATE_RANGE` (24)
  blocks out from the vault: straight in from the open side of the map and
  `MM_GATE_SPREAD` (40°) either side. Each gate has its own flow field, which
  keeps out of a ring round the colony, so those routes go round its edge
  rather than across its front. By its id each machine makes for one of the
  three gates first (or, one in four, comes straight in), then goes in from
  there. A machine that delivers cheese may pick another side next time. A
  machine that can't reach its gate (stuck for 6 s, or 4 s off that gate's
  field) gives up and goes straight in. The gate fields are built one at a
  time, only on ticks the vault and nest fields leave free.
- **Followers and specialists** keep to the routes. Stuck for 2.5 s they
  gnaw only **soft** blocks (dirt, grass, leaves, mushroom); stone, scrap,
  obsidian, ice, Team Blocks and Gates stop them, and they sidestep.
- **Breachers** (Stampede Rhino, Clockwork Rat and the bosses) chew through
  anything breakable after 0.5 s (the Clockwork Rat after 0.25 s); harder
  blocks take them longer. The **Staplejaw Tiger** doesn't chew: it winds
  up (0.8 s, jaws prised open, clicking; hit it and the bite is off) and
  tears a 2 × 2 chunk out of the wall in one bite, stone and Team Blocks
  included. **The Shredder** chews a 3 × 3 face in front of it every 0.7 s.
- Either kind digs a stair rather than a tunnel when the way on is up.

So: dirt is a cheap, disposable barrier; stone a reliable wall; scrap and
obsidian hold out longest against breachers; ice makes slippery funnels;
Team Blocks and Gates are walls you control.

## Defences (Workshop, Gizmos pocket, Menagerie only)

| Sentry | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| **Scrap Sentry** (50 scrap) | single barrel, 14 dmg, range 10, 0.6/s: 3 shots scrap a Hound | twin barrel, 2×12 dmg, range 12, 0.85/s | rotary cannon, 12 dmg, range 14, 3/s |
| **Glue Sentry** (50 scrap) | single target, slows 2.5 s, 0.35/s | wide spray (2.2 radius), 3 s, 0.4/s | spray plus glue pools that linger 6 s, 0.4/s |
| **Stapler Sentry** (45 scrap) | one staple, 4 dmg, range 9, 0.7/s, pins a light machine 1.5 s | two staples a volley, 5 dmg, range 10, 0.8/s, pins 1.5 s | three staples, 6 dmg, range 11, 1/s, pins 2 s |

A pinned machine (clampers, hounds, pouncers, cheese foxes, inklings and clockwork rats; never
the tigers, rhinos or bosses) stands stapled to the floor, a sitting duck. Heavy machines only
take the staple's damage.

Upgrades: tier 2 costs 75 scrap, tier 3 costs 150.

Sentries have 120 hp. Breakers claw them (the Staplejaw Tiger at 2.5×, The
Shredder and a charging Rhino at 2×), and an Inkling's ink blinds one for 4 s.
At 0 hp a sentry is wrecked until someone repairs it.

Everything else in the game works on machines too:
- springs, conveyors, ladders, water and ice move them like any rat
- the colony's traps catch them just as they catch rats on the other team:
  - sticky pads slow them
  - pitfalls drop them (the flow field never routes over a pitfall, so they
    walk onto it believing it is floor)
  - mouse traps snap them (stun plus 20 dmg)
  - squeaker pads squeak (and so give them away)
  - wall springs and impulse grenades shove them
- lava burns them
- TNT, Mobile TNT and Scrap Cannon blasts hurt and throw them (120 at the centre at most; a boss takes three quarters)
- Team Blocks and Team Gates are walls to them (breakers chew through)
- **Paperweights** hung under a ceiling block drop on any machine that walks under them (up to 4
  blocks): 40 damage, a 1.5 s stun, and the trapper gets the kill. A hound (40 hp) dies under
  one; a tiger shrugs it off. The weight rests a moment, then winds back up over 10 s
- a thrown **White-Out canister** mends every cracked block and gate in a 3x3x3 patch and gives a
  battered sentry 60 hp back

## The roster

The Mechanical Menagerie: papercraft-and-clockwork office animals.

**Followers** (most of every raid; they keep to the routes, so they're the
ones to funnel): Hound, Pouncer Cat, Cheese Fox.
**Specialists** (the next most common; they disrupt and force you to react):
Clamper, Inkling.
**Breachers** (about 5% on night 1, more every night; few but high impact):
Staplejaw Tiger, Stampede Rhino, Clockwork Rat.
**Bosses** (taking turns, one every third night and the last): Iron Tom, The Shredder.

| Machine | Kind | From night | hp | Looks like | What it does |
|---|---|---|---|---|---|
| Hound | follower | 1 | 40 | clockwork dog | The core chaser: runs rats down, +12% speed per Hound nearby (up to 3) |
| Pouncer Cat | follower | 1 | 34 | papercraft cat with a spring tail | Leaps over low walls at rats within 7 blocks and pounces (big knock): punishes wall spam and exposed builders |
| Cheese Fox | follower | 1 | 45 | sleek papercraft fox | The thief: rushes the vault, grabs a cheese twice as fast, and is the least slowed hauling it home (85% speed). Intercept it |
| Clamper | specialist | 1 | 8 | binder clip on little legs | Comes in threes and hunts any rat; latches on (−10% speed each, max −50%) until shaken off with a **dash or double jump** (they fall off dazed) |
| Inkling | specialist | 2 | 40 | paper scorpion with an ink sac and a pen for a sting | Seeks out sentries (18 blocks) and squirts ink at one it can see within 9: blinded (won't fire) for 4 s, every 6 s. Its own hit slows a rat 1.5 s. Position sentries behind cover and guard them |
| Staplejaw Tiger | breacher | 2 | 80 | papercraft tiger with a staple remover for jaws | Up against a wall: a visible 0.8 s wind-up, then bites a 2 × 2 chunk out (stone, Team Blocks, gates, sentries at 2.5×). Hit it in the wind-up to stop the bite |
| Stampede Rhino | breacher | 3 | 105 | papercraft rhino on rubber-stamp legs | Charges a rat (or the nearest one) in a straight line: smashes weak blocks and Team Blocks, bowls rats away, rams sentries |
| Clockwork Rat | breacher | 1 | 40 | wind-up toy rat with a key in its side | Raids the vault (carries 1). Digs fastest of all (3× power, chews after 0.25 s) and **builds with dirt**: a step to hop up a wall, a pillar under itself when boxed in, a bridge over a gap (never inside a base). Every build is telegraphed: it stops, rattles and winds its key for 0.9 s first; hit it then and the build is off |
| **Iron Tom** | boss | first, then every other boss night | 675 | giant crowned clockwork cat | The siege boss: ground slam (4.5 radius, knockback, cracks the ground); calls up two Hounds now and then; enrages below 40% (faster) |
| **The Shredder** | boss | second, then every other boss night | 600 | an office shredder come alive: a bin body, cutters for a mouth | The terrain boss: makes for whatever the colony built (sentries, placed blocks within 24), chews a 3 × 3 face in front every 0.7 s (built blocks always; the map's own ground only when it is in the way) and spits debris at up to 3 rats in sight within 12 every 4 s. Below 40% it chews and spits faster |

Bosses grow a little every night (hp). Every machine drops scrap (2 plus
its own bonus) when destroyed; the bosses drop 32.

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
  pool. The **nests hide here**, three slots per chamber. The first nests
  and each night's new one take the free slot furthest round from the
  nests already out, so they spread across the caves.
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

In the Menagerie the setup page's one Map dropdown starts with "Cavern Fields (new)" and
"Island (new)", built from the seed beside it, followed by the themed arenas. Your own maps are in
the My Maps dropdown next to it; one picked there plays like the Island, with nests in the open.

**Themed arenas.** A themed arena picked in the Map dropdown (see [ARENAS.md](ARENAS.md))
replaces both. The colony gets one of the arena's two bases at random, and the other base
becomes the nest epicentre: ten nest sites 8 to 30 blocks from it, outside both bases, each
with a walking route to the colony's vault (checked for both base assignments on all ten
arenas in `arenas_menagerie_both_bases`). The rats' secrets help hold out: an open escape
tunnel and a room of emergency scrap near each base, narrow stairs into the hideouts that
make good chokepoints, and smugglers' runs under the middle, worth guarding once they are dug open.

## Settings
- Set up on the setup page: **Mechanical Menagerie**.
- **Nights to survive:** a slider, 0 = endless.
- **Machines:** Easy 0.7×, Normal 1×, Hard 1.45×. This scales wave size
  (machine toughness is the same on every difficulty).
- **Colony rats:** you plus bot helpers. Online, players take their seats.
- Hidden settings keys for tests and servers: `mm_day_len`, `mm_night_len`, `mm_guards`.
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
- **`scripts/match/chalk_paths.gd` (`ChalkPaths`) and `chalk_view.gd`
  (`ChalkView`)**, owned by `MenagerieView`: the day's chalk routes. Its own
  `NavField` from the vault (so it works on clients too), one route a nest
  traced with the machines' own moves, redone 0.4 s after the last block
  change, a slice of the field and one nest a frame; one `ArrayMesh` of chalk
  dashes (`assets/shaders/chalk.gdshader`, depth-tested: underground chalk is
  hidden by the ground over it). Never
  writes gameplay state. See the developer guide, 2.9.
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
  - Machines walk downhill on it. A move into the next column needs clear
    headroom (no dropping through a solid floor into the column next door,
    no hopping up into a ceiling).
  - In mid-hop over a cell off the field, a machine steers on from the cell
    it jumped from, so it never swaps targets in the air.
  - If the floor is dug out from under it, it carries on from the cell above.
  - While the field rebuilds, a blocked next step is still taken (it hops
    and chews) instead of turning back.
  - In deep water it swims up towards the bank when the way on is up.
  - Hunters steer straight at rats they can see (5 blocks, Hounds 7; 9 to keep a chase).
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

Machines are capped at `MM_MAX_ALIVE` (110).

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
- Collision sizes: big machines (Iron Tom, The Shredder, Stampede Rhino) look bigger than they
  collide. Bodies are at most about 1.6 tall, and big ones break through
  rather than path around.
- The Tinker Spider (healer, nest rebuilder) has been removed; new nests
  use a wrecked one's spot only when every other cave is taken.
- The Pump Gun's tether is server-side state drawn as a sagging line. There
  is no first-person gun model.
- Models are code-built boxes: placeholders for the artists, like the rest
  of base2's art.
- Bots defend at night, repair and upgrade the colony's sentries and buy their own tool upgrades, but don't buy sentries.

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
