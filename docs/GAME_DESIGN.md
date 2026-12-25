# Game design (as implemented)

Authoritative source for numbers: `scripts/core/config.gd`, `scripts/world/blocks.gd`,
`scripts/match/class_defs.gd`. This file explains intent. Keys below are the defaults; every one
can be rebound in Settings, and a controller does the same through the buttons in the table
under "The hand, the bar and the quick keys".

Modes: **Cheese Race**, **Scrap Race**, **Capture the Cheese**, **Free Build** (with a Sandbox
Workshop tab), the **lobby playground**, the guided **tutorial**, and the co-op **Mechanical
Menagerie** (build by day, defend by night against
machines), which has its own design document: [MECHANICAL_MENAGERIE.md](MECHANICAL_MENAGERIE.md).

## Cheese Race

Two teams on a mirrored 128 x 64 x 128 map. Bases sit in opposite corners.
A team scores when a rat carrying cheese steps into its own base. First to the goal
(up to 250, default 8) wins. The map always holds at least 2.5 cheese per point of goal, split evenly.

The whole match on one page: [ONE_PAGE.html](ONE_PAGE.html) (drawn from the code by
`tools/one_page.py`; how the game measured up: [ONE_PAGE_GAPS.md](ONE_PAGE_GAPS.md)).

**You always know where the match stands.** A clock under the score counts down to the next Moon
Cheese. A lead that changes hands is said once. From a team's last trip (2 cheese or fewer to go)
the music speeds up and the scoreboard says `RED NEEDS 2`. Whoever picks up the winning cheese is
named to everyone and marked for the team that has to stop them. Your own team's sounds are bright,
the other team's low. The results screen draws both scores over time.

Where the cheese is: a teaser block on a plinth in the open, ruins and a scrap laboratory
underground, single blocks buried in stone, obsidian vaults (slow to crack), and a
jackpot in the mushroom chapel at the centre, reached by the sewer that both teams share.

## Hats

**Customize Rat** (main menu) picks the hat your rat wears: Party Hat, Top Hat, Crown, Cheese
Wedge, Bobble Beanie, Viking Helmet, Chef's Toque, Propeller Cap, Wizard Hat, Daisy, Cowboy Hat,
Pirate Hat, or none. It is remembered, worn in every match (including the results screen and
on your Wind-up Decoys, which pass for you), and online everyone sees it. Purely cosmetic.
The Party Hat is free; the others unlock as your **lifetime** cheese banked and scrap earned
(every finished match, any mode; not the lobby or the tutorial) reach their mark
(`Hats.UNLOCK`):

| Hat | Unlocks at | Hat | Unlocks at |
|---|---|---|---|
| Top Hat | 25 cheese | Propeller Cap | 160 scrap |
| Daisy | 25 scrap | Cowboy Hat | 250 cheese |
| Chef's Toque | 60 cheese | Pirate Hat | 300 scrap |
| Bobble Beanie | 80 scrap | Wizard Hat | 400 cheese + 400 scrap |
| Cheese Wedge | 120 cheese | Viking Helmet | 600 scrap |
| | | Crown | 1,000 cheese + 1,000 scrap |

A locked hat shows what it needs; hovering it tries it on in the preview. A newly unlocked
hat is announced at the end of the match. Bots wear a random hat (any of them, locked or not) and a
cheesy name from `Match.BOT_NAMES` - 108 of them, from Nibbles to The Necrohamster of Camembert and
Gandalf the Whey - never two alike in one match; both follow the match seed. A bot that takes over a
player's seat wears its own hat, not the player's. The preview can show any class and
team and turn around.

**Achievements** (main menu) shows the lifetime totals (games finished, wins, cheese banked,
scrap earned, machines scrapped, bonks landed), twelve milestones and each locked hat's
progress. Totals live in `user://career.cfg` (`Career`); the test runners use their own file.

**The end of a match** plays a fanfare for the winners and a sad trombone for everyone else,
over the music (which dips for it), in every mode.

## The results screen

When a team reaches the goal, everyone sees the results: the winner, the score and the match
time, and every rat standing in a line-up (winners first), each over its tallies for the match:

| Tally | Counts |
|---|---|
| Cheese banked | cheese you carried home |
| Cheese mined | cheese blocks you dug out |
| Cheese stolen | vault raids, plus cheese the other team dropped (bonked, trapped) that you picked up |
| Bonks landed / Times bonked | bonks that hit (not ones a Rat Knight Shield stopped) |
| Blocks broken | blocks your paws broke (not blasts) |
| TNT set off | your TNT and Mobile TNT that went off, whoever lit it |
| Traps placed | Mouse Traps, Sticky Traps, Pitfalls, Cheese Decoys, Squeaker Pads, Wind-up Decoys |
| Scrap earned | scrap from mining (not refunds or the stash) |

The best at each tally is picked out in gold (except Times bonked), and the winning team's
standout gets an **MVP** badge (banked x10, stolen x6, mined x4, bonks x2, plus TNT, traps and
a little for blocks). Small teams stand side by side; bigger ones one above the other, scrolled
to your own card. The lobby playground keeps no tallies.

**Emotes:** while it's up, the movement keys make your rat perform on its card: **W** cheer,
**A** dance, **D** taunt, **S** flop, **Space** flip (a controller: the left stick, **Y** to
flip). Online, everyone sees everyone's. Bots join in: winners celebrate, losers mostly sulk.

**What next:** offline, **Play again** (a new map), **Main menu** or **Quit game**. The host of
an online game picks **Next game** (a new map, straight in), **Back to the lobby** (the
playground first) or **Main menu** (which ends the game for everyone); players stay connected
through either of the first two. Other players see "Waiting for the host" (on a dedicated server,
a countdown to the next round) and can **Leave**.

## Scrap Race

The same map, teams and tools, a different race: the first team to **bank** the scrap goal
(default 300, 50-3000 on the setup page) wins.

- Scrap you mine is **carried** until you get it home: step into your base and it's banked for
  the team (it stays in your pocket to spend, too). The HUD shows how much you're carrying.
- **Bonks knock half your unbanked scrap loose** (at least 4) as a pickup anyone can grab, and
  what the other team picks up is theirs to bank. Respawning drops it all.
- **Spending** scrap you haven't banked yet means it never counts. Bank first, then shop.
- **Cheese is the multiplier, per team:** your team's scrap value is 1 + (cheese in your vault /
  8) x 1.5, so 8 banked cheese makes every scrap block worth 2.5x as much to you. Raiding
  their vault takes a cheese, and some of their scrap value, with it.
- Bots: two in three mine scrap and haul it home once they carry 30; the rest fetch cheese.
  A 2v2 of bots to 300 takes about nine minutes.

**Bots finding their way.** A bot heads straight for where it is going, digging as it goes.
When that gets it nowhere it looks for another route (`BotPath`, an A* search over the blocks).
That happens when it hasn't moved for 2.5 s (digging counts as moving), when a block it mustn't
dig is in the way (its teammates' builds, unbreakable blocks), or when one of the other team's
traps is in the next three blocks.
- The search uses a rat's own moves: walk, hop up a block, drop up to 4, climb ladders, swim,
  dig through what it may, pillar up on dirt and bridge gaps.
- It goes through its own team's gates and never through teammates' builds.
- Stepping on an enemy mouse trap, sticky pad or squeaker costs as much as 60 steps, so it
  only does that when there is no other way. Enemy pitfalls are thin air to it, as they are
  to its feet.
- Cells it got stuck at are avoided for 15-20 s, so the next try goes a different way.
- It walks the route a cell at a time and plans again if it is knocked off it, stuck for 3 s
  on one step, or its errand changes.
- Searches are spread over ticks: the match shares out `BOT_PLAN_SLICE` (120) searched cells
  a tick among the bots that are looking.

Dedicated servers run it with `--mode scrap` (`--goal` is then the scrap goal).

## Vault defence: the Alarm Bell and the Vault Save

Each base has a brass desk bell on its corner (mirrored for the other team). It can't be dug or
blasted. It stands in Cheese Race and Scrap Race; in the lobby and Free Build it only dings; the
Menagerie and Capture the Cheese have none.

- **Ring it:** bonk it from within 2.4 blocks (`Config.BELL_REACH`). With no enemy within 12
  blocks of the base centre (`BELL_ALARM_RANGE`) it is a harmless ding: no cooldown, nothing else.
- **The alarm:** with an enemy that close, every intruder is marked INTRUDER! for your team for
  6 s (`BELL_BEACON`); teammates within 14 blocks of the base (`BELL_TURF_RANGE`) get Home Turf,
  x1.2 running speed for 2 s (`BELL_TURF_SPEED`, `BELL_TURF_TIME`; like the Relay and Catch boosts
  the biggest counts, they never stack); the bell then rests 10 s (`BELL_COOLDOWN`). Rung while
  resting it only dings and your hand note says how long is left.
- **Vault Save ("Hot Potato"):** bonk an enemy who is lifting a cheese in your base (`raid_t > 0`)
  and they fly twice as far (`SAVE_KNOCK` 2.0) and higher (`SAVE_POP` 1.3), their raid starts over,
  and your team pool gets +2 scrap (`SAVE_SCRAP`). The normal bonk still drops their cheese. The
  saver gets a 35 ms freeze-frame and a camera punch; the team sees "VAULT SAVE! +2 SCRAP"; each
  save counts toward the results screen's standout score.
- **Bonk Eviction:** every defender bonk on an enemy standing inside your base (the same zone as
  the 3-second vault raid) adds one to that intruder's count, shown as four round stickers over
  its head and, for the intruder, on its own ID card exactly as the Menagerie shows machine hits
  ("Knocks n/4" and the four knock marks, bottom left). The fourth (`EVICT_BONKS`, the Menagerie's hit
  count) throws it out: it lies dazed where it fell for 2.5 s (`EVICT_DAZE`, so it is no fast trip
  home), then poofs back to its own base. A rat is never sent home with loot: if that bonk lands
  while it holds cheese (or a Giant Wheel), the cheese is knocked loose and the count waits at
  3/4, so the next empty-pawed bonk does it. In Scrap Race its unbanked scrap is dropped first.
  The count is forgotten 4 s (`EVICT_RESET`) after the intruder leaves the base. Not in Free
  Build, the lobby, the Setup Phase or the Menagerie.

## Capture the Cheese

Each base has a pedestal holding one **Giant Cheese Wheel** (a paper-cut wheel with a blue or
red wax rind and ribbon). Steal theirs, bring it home, and set it on your own pedestal while
yours is still there. First to 3 captures wins (1-10 on the setup page). No loose cheese is on
the map: scrap veins pay for your defences and breaching tools, and Cheese Rain drops scrap.

- **Grabbing:** touch the enemy wheel to hoist it overhead (a paper-horn sting, and everyone's
  sticky note reads "Blue took Red's wheel!"). Not during the Setup Phase.
- **Team Haul ("Many Paws"):** a wheel is heavy. Alone you move at **45%** speed with a weak dash,
  leave a crumb and confetti trail, pulse a marker every 2.5 s that everyone sees, and can't use
  teleporters. Each teammate within 3.5 blocks helps: **2 rats 65%, 3 rats 80%, 4 or more 92%**.
  A floating `x2 PAWS` / `x3 PAWS` badge and faint helper lines show who is hauling.
- **Heavy Shove (G / hold L3):** roll the wheel 5-6 blocks forward: onto a spring or conveyor, or
  into a teammate's paws. You can't catch your own shove for a moment.
- **Knocked loose:** bonks, traps, Paperweights, blasts, the cat paw and a second lava touch knock the wheel off (the carrier
  can't take it back for 2 s). Respawning or being grabbed by Grapple Gloves drops it too.
- **Knocks:** an enemy Impulse Grenade only shoves the carrier, but it counts on their knock
  counter ("Knocks n/4" on the ID card, like the Menagerie's): four inside 10 s shake the wheel
  loose. Your own team's grenades never count, so you can blast your carrier along.
- **Returning:** a defender who touches their own dropped wheel snaps it straight home; one left
  alone rolls home after 20 s (at once if it falls in lava or off the world).
- **Scoring:** carry the enemy wheel into your base while **your own wheel is home**. The captured
  wheel goes back on its own pedestal, ready to be stolen again.
- **Anti-stalemate:** if both wheels stay away from home for 45 s, both get a spotlight that shows
  through walls for the rest of the match, and their carriers have no dash stamina, so nobody can
  hide in a cave.
- Vault raids are off. The results screen counts **Wheels captured** and **Wheels returned**.
- **Bots** split up each second: Offense (go and take their wheel, bonking a guard on the
  pedestal first), Escort (stay within the haul radius of a carrier and bonk anyone closing in)
  and Defense (about a third: guard the pedestal, chase a thief, touch a dropped wheel home).
  Bots-only games are defensive: about one capture every 5-8 minutes on the default map.

Dedicated servers run it with `--mode capture_the_cheese` (or `ctc`); `--goal` is then the
captures to win, 1-10.

## Momentum

Speed adds up. Springs, conveyors, highways and dashes add to a rat's velocity instead of replacing it,
and speed above a rat's normal walking pace bleeds off gradually (faster on the ground, slowly in the
air, very slowly on ice) instead of stopping dead; ordinary walking still starts and stops crisply.
- Springs do **not** add momentum: a Spring, an Angle Spring and a Wall Spring always give the same
  throw, whatever speed a rat, a machine or a cheese arrives with, so each one follows its rainbow
  chalk path and a chain of springs set on the chalk rings stays in step.
- A dash adds its burst to the speed you already have in that direction.
- Conveyors add their speed to whatever stands on them, which you keep as you step off.
- Wall springs bounce back part of the speed you hit them with.
- Speeds are capped (`Config.MAX_RUN_SPEED`, `MAX_FALL_SPEED`), and movement is resolved in steps of at
  most 0.3 of a block, so a fast rat never passes through a wall. The server's checks allow for it.

## Rat Grapple Gloves (gear)

Wearing them, **Tab** (X on a controller) takes them in hand; then **right mouse** picks up the nearest teammate in reach (enemies
can't be grabbed) and carries them overhead. Hold **right mouse** to charge a throw, with an arc showing where they'll land; let go to throw (a tap is
a gentle toss, a full second's charge a long throw). After letting go (throw, drop or break-free) the gloves need 5 s before they can pick anyone up again. The carrier walks at 80 % speed. The
carried rat keeps its cheese and breaks free by pressing jump 3 times within a second (a carried bot
wriggles free after 3 s). Getting bonked, stunned or sent home makes the carrier drop them. Numbers:
`Config.GRAB_*`, `THROW_*`, `GLOVES_*`.

**Live hazards.** The gloves also grab whatever is nearest of: a lit **Mobile TNT** stick or an **Impulse
Grenade** (not one stuck to a rat) or a **Wind-up Decoy** - anyone's, within 2.6 blocks in front. It rides
overhead and its fuse keeps burning, so catch an enemy's stick and whip it back at their bridge before it
goes off in your paws; a thrown stick becomes the thrower's, and a thrown wind-up marches on the way it
flew. Getting bonked or stunned drops it. **Loose cheese, scrap or a stash** up to 5 blocks off (with a
clear line to it: a ledge, a pit, across a gap) is **yanked**: it flies into your arms and is caught like
a pass (no Relay Boost), and the gloves are ready again after 1 s. Numbers: `Config.GRAB_ITEM_REACH`,
`GRAB_YANK_REACH`, `GRAB_YANK_COOLDOWN`.

**Machines (Mechanical Menagerie).** The gloves also pick up a machine within 2.2 blocks in front (any but
the bosses). Grabbing one knocks loose any cheese it carries; held overhead it can't move or attack, and
after 3 s it wriggles free. Thrown, it flies until it lands, hits a wall or hits another machine: it takes
30 damage and every machine within 2 blocks of the impact takes 18 and is bowled over. Numbers:
`Config.GRAB_MOB_*`.

## Cheese relay

Every rat can pass. **G** (drop / toss cheese) aimed at a teammate in front of you (within 16 blocks and
a narrow cone) throws a **relay pass** instead of an ordinary toss: a lob led to where they're running,
with a light magnetic pull toward them in flight (it floats up to meet a catcher on a spring) and a
bigger catch radius. The catch pops and gives the catcher a **1.5 s Relay Boost** (35 % faster). It
combines with everything that moves rats: a teammate on a spring, a conveyor or in someone's Grapple
Gloves. A pass nobody catches in 2.5 s is ordinary loose cheese. With a block in reach the cheese is put
down there instead, unless you look straight at the teammate (`Match.pass_to`, `Config.RELAY_SURE`). Numbers: `Config.RELAY_*`.

## Cheese Express

![An express cheese in flight: golden glow, confetti trail and its combo tag](img/controls/16_cheese_express.jpg)

Loose cheese doesn't need a rat to get home. The first **mobility gizmo** that touches or moves a loose
cheese - a **Spring** (under it or beside it), a **Wall Spring**, a **Conveyor**, an **Impulse Grenade's
shove** or a **Scrap Cannon** (drop a cheese on top of the cannon; the gunner's next shot fires it, free) -
puts it in **Express State**: it glows gold, trails paper confetti, and a little paper tag over it reads
`48m × 4` (net distance so far × unique gizmos). Each new gizmo rings a chime a tone higher.

- **Unique gizmos only.** Each spring, wall spring, grenade and cannon counts once, and a whole connected
  run of conveyor belt counts once, so bouncing between the same two springs earns nothing more.
- **No time limit.** It stays Express until it lands in a base or a rat picks it up (in paws, or yanked
  by Grapple Gloves), which ends the streak; the next gizmo starts a new one.
- **Auto-bank.** An express cheese that rolls or flies into **either** base banks itself at once for that
  base's team: the point, plus **bonus scrap** in that team's pool (the Team Stash), using the **net
  straight-line** distance from where it went Express to the base (loops add nothing):
  `bonus = clamp(round(max(1, round(dist / 8)) × (1 + 0.5 × min(gizmos, 8))), 2, 60)`
  (1 gizmo 1.5×, 2 gizmos 2×, 4 gizmos 3×, 5× at most).
- **Callouts** on the sticky note: `EXPRESS DELIVERY! +N SCRAP` (1-2 gizmos), `TRICK SHOT! (48m × 2.5)
  +N SCRAP` (3-4, vault confetti), `RUBE GOLDBERG! (...) +N SCRAP` (5+, plus a mini fanfare).
- **Hijack.** The delivery belongs to the team that dropped or threw the cheese (or, if nobody did, the
  team that built its first gizmo). If it lands in the other base, that team banks it: `PIPELINE
  HIJACKED! +N SCRAP`.
- **CHEESE ENGINEER** ribbon: the most Express bonus scrap (10 or more) earned for your own team.

In Scrap Race the cheese goes into the vault (raising the scrap value) and the bonus into the pool;
in the Menagerie the colony vault is the only base. Numbers: `Config.EXPRESS_*`.

## Celestial Moon Cheese

On by default in **Cheese Race** and **Scrap Race** (untick it under Game Setup > Rulez > World & Cheese, which remembers the choice; never in Capture the
Cheese, the Menagerie or Free Build). Sizzling cheese falls from the sky like a meteor - no blast, just a
3 s golden landing ring, a whistle, a starry streak and `CELESTIAL MOON CHEESE INBOUND!`.

Every drop lands on the **centre of one block**, so a single conveyor or spring built on that block
carries or launches it; dig and build around whatever is there.

- **Main Celestial Cheese:** always on the middle block of the map, (63.5, 63.5), every map and arena (under a roof it
  comes through a glowing skylight ring). Bigger and brighter, with a marker both teams see through walls.
  Banked, it is worth **2 cheese** (2 points, or +2 vault cheese in Scrap Race) and **2×** its Cheese
  Express bonus scrap.
- **Side Moon Cheese:** one on each team's half, on a spot that changes with the match seed and is
  mirrored 180° for the other team (never in a base, never on lava). Worth **1 cheese** and **1.5×** its
  Express bonus.
- **When:** the first drop 45 s in (or 30 s after a Setup Phase), then every 60 s. A spot that still has
  its moon cheese gets no new one.
- **Use it or lose it:** a moon cheese no gizmo has touched 30 s after landing crumbles away (it flickers
  for the last 5 s). Once a gizmo has it (Express State) it stays as long as something keeps moving it:
  if it sits still for 20 s with no new gizmo (a broken route, an enemy spring), it crumbles too, so its
  drop spot frees up for the next one. A blast crater in a drop pad is filled back in when the next
  cheese falls there.
- **Gizmos only.** It's too hot for paws: walking into it gives a `HOT!` steam puff (no damage). Grapple
  Gloves can't grab it and bonks don't move it. Springs, wall springs, conveyors, Impulse Grenades, TNT
  blasts (they throw it without harming it) and cannons can. A spring under it launches it; a wall spring
  beside it bats it away, and one it flies into sends it back faster than it came; a conveyor brings it
  up to belt speed and it keeps that speed rolling off the end (a long way, onto ice).
- **Banking:** the first gizmo puts it in Cheese Express; it banks itself in **either** base, scoring for
  that base's team: `CELESTIAL MOON CHEESE! +2 PTS • +N SCRAP`, `MOON CHEESE BANKED! +1 PT • +N SCRAP`, or
  `MOON CHEESE HIJACKED! ...` when you land the other side's moon cheese in your base.
- **Bots go for it too:** about half of each team's bots (at least one) buy springs and a catapult and
  throw it toward their own base, a hop at a time. What they build stays up for the next drop. One
  waits by the middle before each drop, and digs out the other team's spring if one lies there.
- **Safety:** it bounces straight out of lava, and if it's knocked out of the map it falls again at its
  own spot. Numbers: `Config.MOON_*`.

## Rat-launching cannons

**F** on your team's Scrap Cannon while a teammate is at its controls climbs into the barrel (carrying at
most one cheese). The gunner's aiming dots then show the rat's own, longer arc, and their next shot fires
**you** instead of a ball - free, no scrap - at 36 blocks/s, cheese and all; the usual 2.2 s reload
follows. In the barrel you can look around; **F** or **jump** climbs out on top. A bonk, a stun, being
sent home, a second cheese or the cannon moving away or being packed up puts you out. In the Setup
Phase the wall's invisible ceiling still stops a launched rat. Numbers: `Config.CANNON_RAT_SPEED`,
`CANNON_RAT_KNOCK`, `BARREL_MAX_CHEESE`.

## Paper Airplane (gear)

12 scrap. **Two states, switched with Tab: open and closed.** Open, every fall glides: the fall is caught
and held to a slow sink (2.4 blocks/s) while you sail forward at 9 blocks/s or more, banking toward where
you look. Closed, a fall is an ordinary fall (and jumping and the Ground Slam work as usual). It's bought
closed, and other gear puts it away. Leap off a peak, a kitchen counter or a pinball bumper with it open
and cross the arena. **Carrying cheese steepens the
glide** (x2.3 with one, x3 with two, x3.8 with three or more) - good for an escape, not for crossing the
map. A launch (Super Springs, a cannon, a Grapple Gloves throw, a dash) keeps its speed and bleeds it off
slowly, and **Low Gravity** halves the sink. Other players see the plane held over an open glider's head
(flying when it glides); closed, it's put away.
Numbers: `Config.GLIDER_*`.

## Rulez (the rules of a match)

Game Setup has one **Rulez** button (where the Extras and Modifiers drop-downs, the two cheese ticks and
the starting-scrap slider used to be). Beside it a sticky note names the active preset, or says
**MODIFIED** when the rules are nobody's preset; a line under it lists what differs from standard.
The button opens a manila folder with five tabs (LB / RB or Q / E switch tabs, X or R resets to
standard, B or Esc is Done):

| Tab | Rules (the usual value in brackets) |
|---|---|
| **Presets** | The six official presets and your saved ones, each with a blurb and what it changes. Apply Preset, Save Current as Preset... (name and an optional note), Delete (your own only; press twice), Reset to Standard |
| **Gizmos & Economy** | Starting Scrap 0-500 (6) - Scrap Multiplier 0.25x-10x (1x) - Workshop Prices 10%-300% (100%) - Free Gizmos (off) and Free Gizmo Limit 5-50 (15) - Gizmo Durability 1-100 hits (12) - Indestructible Gizmos (off) - Enemy-Break Scrap Refund Off-200% (100%) - Grape Jam Mode (Standard / Contagious / Permanent Clog / Jelly Flip) - Grape Jam Time 3-60 s (10) - Contagious Jam Spread 1-12 gizmos (3) - Jelly Flip Time 5-60 s (15) - Cheap Grape Jam (off) - Abandoned Gizmos (off) |
| **Movement & Physics** | Gravity 0.2x-2.5x (1x) - Spring Power 0.5x-6x (1x) - Jump Height 0.75x-3x (1x) - Run Speed 0.5x-2x (1x) - Carry Slowdown None-200% (100%) - Bonk & Blast Knockback 0.25x-4x (1x) - Dig Speed 0.5x-4x (1x) |
| **World & Cheese** | Terrain Durability 10%-500% (100%) - Fragile World (off) - Cheese in Ground (on) - Celestial Moon Cheese (on) and its Drop Interval 10-180 s (60) - Setup Phase Off-300 s (Off) and Setup Phase Scrap 0-200 (20) - Class Roulette (off) and its Interval 30-300 s (120) - Cheese Rush, Underdog, TNT Madness, Cheese Rain (all off) |
| **Extras** | Meteor Shower, Lava Rise, Flash Freeze, Fungal Outbreak, Cat Attack, Paper Shredder Blizzard, Dog Sniff (all off) - Time Between Events 0.2x-3x (1x) |

Every number is a **slider** with - and + buttons to step it (a controller steps the slider with
left / right); the row says its value and marks the usual one "(standard)". The ends and steps are in
`Config.RULEZ_RANGE` and charted in `docs/BALANCE.md` "Rulez sliders".

What the rules do:

- **Workshop Prices.** Every Workshop price times the percentage (never under 1 scrap; a Builder's or
  Saboteur's own discount and TNT Madness still apply first). 50% and 25% are the old Half-Off and
  Clearance Bin.
- **Free Gizmos.** The cheese-moving gizmos (springs, angle and wall springs, conveyors, highways,
  elbows, pinwheels, fans, grabbers, sticky hands, catapults, zip-lines, printers, ladders:
  `Match.FREE_ITEMS`) cost 0, everything else keeps its price, and each rat keeps at most the **Free
  Gizmo Limit** (15) standing: placing one more pops that rat's oldest with a soft paper pop (nothing
  is handed back). Zip-lines and printers keep their own limits and don't count toward it.
- **Gizmo Durability.** Hits the other team needs (blasts and siege machines scale with it).
  Reinforcing Tape still doubles it. **Indestructible Gizmos:** the other team, blasts and siege
  machines can't break them at all. The builder's own team always takes a gizmo back at the usual
  speed.
- **Enemy-Break Scrap Refund.** The builder is paid this share of what the gizmo cost *in this match*
  (so half under 50% prices, nothing when it was free). Off: nothing. 200%: twice the price.
- **Grape Jam Mode.** *Contagious:* after the splash, the jam creeps on to more gizmos joined to the
  ones it hit (**Contagious Jam Spread**, 3). *Permanent Clog:* no timer; it stays until a teammate
  bonks the gizmo clean or splashes it with White-Out. *Jelly Flip:* belts, elbows, angle springs and
  pinwheels run backwards for the **Jelly Flip Time** (15 s; a gizmo with no direction to reverse,
  like a plain spring or a fan, gets the usual jam). **Grape Jam Time** is how long a jam lasts
  (10 s). **Cheap Grape Jam** makes a jar cost 2 scrap.
- **Gravity / Spring Power / Knockback.** Multipliers for every rat, pickup, TNT, cannonball and
  wrecking ball. Spring Power and **Jump Height** are multiples of *height*. The server's movement
  checks follow the same numbers, so honest players are not corrected, at either end of every slider.
- **Jump Height.** A rat's own jump and double jump. Whatever Gravity and Jump Height say, a jump
  always clears one block (`Config.JUMP_MIN_HEIGHT`), so heavy gravity never traps a rat in a pit.
- **Run Speed / Dig Speed.** Every rat's and bot's walking and sprinting speed, and digging swings
  per second.
- **Carry Slowdown.** A share of the usual slowdown for carrying cheese: None is no slowdown, 200% is
  twice as much (a loaded rat never drops under 15% of its empty speed).
- **Terrain Durability.** Every block takes this share of its hits (at least 1); 50% is the old
  Paper-Thin Walls. Bases and bedrock still can't be dug. **Fragile World:** everything breaks in one
  hit, gizmos too.
- **Setup Phase.** Any length up to 300 s in 15 s steps; Scouts cross the wall 40% of the way in.
  **Setup Phase Scrap** is what every rat is handed to build with (20).
- **Class Roulette Interval.** Seconds between spins (120).
- **Time Between Events.** Stretches or shrinks the random gaps between meteors, cat paws, blizzards,
  dog sniffs, mushrooms and cheese rain (0.5x is twice as many). Lava Rise and Flash Freeze keep
  their own timetable.

Bots plan their routes for the usual jump and gravity, so with very heavy gravity or very high
jumps they play worse than usual.

**Official presets** (read-only):

| Preset | What it changes |
|---|---|
| Standard Burrow | Nothing |
| Jam Factory | Free Gizmos (15 each), Indestructible Gizmos, Jelly Flip jam, Grape Jam at 2 scrap, Moon Cheese on |
| Express Engineers | No cheese in the ground, Moon Cheese every 45 s, Abandoned Gizmos, prices at 50% |
| Paper-Thin Siege | Terrain Durability 50%, TNT Madness, 75 s Setup Phase, prices at 50% |
| Kitchen Chaos | Gravity 0.4x, Spring Power 3x, Knockback 2x, Cat Attack, Dog Sniff and Paper Shredder Blizzard with 0.6x gaps |
| Clearance Bin | Prices at 25%, 3x scrap, 50 starting scrap |

**Saved presets** are small JSON files in `user://rule_presets/<name>.json` holding
`{ name, description, version, overrides }`, where `overrides` is only what differs from standard, so
an old file keeps working when rules are added. Saving a name that exists asks for a second press to
replace it; a broken file is skipped. The last rules you played are remembered. A preset saved before
the sliders (fixed levels such as "Half-Off" or "Low" gravity) still loads: `Rulez.MIGRATE` maps each
old level onto today's number.

**Where the Rulez apply.** Cheese Race, Scrap Race, Capture the Cheese and the Menagerie. Free Build,
the tutorial and the lobby playground always play standard rules. Starting Scrap at its default (6)
means "the mode's own": the Menagerie then starts with 50. Some cheese always exists: turning both
Cheese in Ground and Moon Cheese off turns the other back on.

**Online.** The host's rules travel to every player when they join, so everyone's game uses the same
numbers. In the lobby a line under the banner reads `RULEZ: <preset or Custom> - <what differs>`; the
owner can change the rules there from the pause menu (**Rulez**), and everyone's line follows. A
match opens with the same line as a note. Dedicated servers take `--rulez "<preset name or id>"`,
with `--mutators`, `--no-moon`, `--no-map-cheese` and `--start-scrap` applied on top.

**Changing the Rulez while a match runs.** The admin panel (F7, or Pause > Admin) has a **Rulez**
button that opens the same folder over the game. Only the game's **owner** gets it:

- offline, you;
- in a game hosted from the menu, the host;
- on a dedicated server, whoever logged in to the admin panel with the server's own password.

An admin the host merely promoted can kick, ban and so on, but not change the Rulez (the panel shows
them the rules and says why). Pressing **Done** applies the change for everyone at once: gravity,
speeds, prices, durability, jam, events and the rest follow from the next moment, and a note tells
every player `RULEZ changed: ...`. Six rules only count when a match starts and are tagged **NEXT
MATCH** in the folder: Starting Scrap, Abandoned Gizmos, Cheese in Ground, Celestial Moon Cheese,
Setup Phase and Setup Phase Scrap. Whatever the owner chose becomes the rules of the following
matches too (the rematch, and a dedicated server's later rounds). Turning an event off mid-match
stops new ones; lava that has already risen stays.

Code: `scripts/match/rulez.gd` (`Rulez.DEFS`, `Rulez.OFFICIAL`, `Rulez.MIGRATE`),
`scripts/ui/rulez_panel.gd`, `scripts/net/admin.gd` (`AdminTools.is_owner`, `set_rulez`),
`Match.set_rulez`; numbers in `Config` (`RULEZ_RANGE`, `FREE_GIZMO_CAP`, `JAM_SPREAD`,
`JAM_FLIP_TIME`, `JAM_CHEAP_PRICE`, `JUMP_MIN_HEIGHT`, `CARRY_SPEED_MIN`, `SETUP_SCOUT_SHARE`).

## Extras (match events)

The **Extras** tab of the Rulez folder is a checklist of twists for a Cheese Race or a Scrap
Race (bot games and hosted games; dedicated servers use `--mutators meteors`). Tick any number;
the choice is remembered. Free Build and the playground ignore them.

- **Meteor Shower:** the first meteor falls 30 s in, then one every 20-45 s at a random spot
  at least 4 blocks clear of both bases. A red ring and a "METEOR!" marker show where for 3 s
  while it falls (with a whistle), then it strikes: a crater of radius 3.5 through the normal
  blast rule at power 14 (TNT is 10; obsidian still only chips), and every rat in reach is
  bonked: knocked flying, a cheese dropped (and in a Scrap Race half its unbanked scrap). It
  leaves 2 scrap blocks at the bottom of the crater, so it's worth running to afterwards. Bots
  run out of the ring. Numbers: `Config.METEOR_*`.

- **Lava Rise:** at 1 minute, lava starts filling the open air at the bottom of the map (the
  deepest caves) and climbs 5 blocks a minute, a layer every 12 s that creeps in cell by cell.
  It stops at the layer just under the base platforms. Each layer only fills the air that's
  open when it rises; after that the lava flows as lava always does (down, and a few blocks
  sideways into anything opened next to it). So you can still tunnel through the rock under it
  for cheese and scrap - just don't break into the lava. Bots won't risk it.
- **Flash Freeze:** at 45 s (warned 5 s before) every water block on the map turns to ice;
  anyone swimming ends up on top of it.
- **Fungal Outbreak:** from 30 s, a giant mushroom sprouts every 20-35 s at a random spot on
  open ground away from the bases: a 5-9 block stem, then a broad cap (radius 2-3) to stand
  on, grown over 4 s and never into a rat. At most 30 a match. They dig like any mushroom.

- **Cat Attack:** from 40 s, every 25-50 s a giant cat swipes at a rat out in the open (sky
  above it, not at its base; players picked a bit more often than bots). The paw's shadow
  appears over the spot and grows for 3 s while a ginger arm reaches down, then it slams:
  everyone within 2.6 blocks is squished flat, drops all their cheese right there, lies flat for
  1.5 s, then pops back to base keeping everything else. It breaks no blocks. Bots run out from
  under the shadow. Hiding under any cover keeps you safe.

Numbers for all of them: `Config.METEOR_*`, `LAVA_RISE_*`, `FREEZE_*`, `FUNGUS_*`, `CAT_*`.

### Paper Shredder Blizzard and Dog Sniff (Extras)

Both run in Cheese Race and Scrap Race only (not Free Build, the lobby, the Menagerie or Capture the
Cheese). Numbers are in `config.gd` (`BLIZZARD_*`, `PAPERCLIP_CHANCE`, `SNIFF_*`, `SNEEZE_*`).

- **Paper Shredder Blizzard:** first at 40 s, then every 45-65 s. A 3 s shredder whirr and falling
  paper strips, then up to 220 blocks of **Paper Snow** settle on open ground, one block deep, in the
  air on top of whatever is there: a belt, trap or pad stays put underneath, buried. Never on a base,
  a liquid or more Paper Snow, never inside a rat; at most 900 lie about at once. Paper Snow breaks
  in one hit and gives nothing to build with; 18% of them hide a stray paperclip, +1 scrap.
- **Dog Sniff:** first at 45 s, then every 35-55 s, over an open spot near loose cheese or a rat
  (or mid-field), never near a base. A papercraft dog nose lowers for 2.5 s with a growing shadow
  ("GIANT DOG SNIFF INCOMING!"), sniffs for 2.5 s (every 0.25 s, rats, loose cheese, Moon Cheese and
  Mobile TNT in the open within 11 blocks get +3 speed toward it, up to 9: a dashing rat gets away;
  anything under cover is safe), then ACHOO: everything caught flies out at 18 and up at 8, with a
  35 ms freeze-frame for the rats. No damage; a rat within 2.5 blocks of the middle drops a cheese.
  The nose rises away over 0.8 s. Sneezed things move by their normal stepped physics, so they
  don't pass through walls and can land on gizmos (Express keeps going).

## Modifiers (match options)

These rule changes are in the Rulez folder too (most as ticks on the **World & Cheese** tab; Super
Springs, Low Gravity, Scrap Rush and Fragile World are levels of Spring Power, Gravity, Scrap
Multiplier and Terrain Durability). Their old ids still work in `--mutators` and in old settings:

| Modifier | Id | What it does |
|---|---|---|
| Super Springs | `super_springs` | Springs launch rats (and loose cheese) three times as high: speed x sqrt 3 |
| Low Gravity | `low_gravity` | Gravity x 0.4 for rats, pickups, TNT, cannonballs and the wrecking ball: jumps about 2.5x as high, slow falls, long cannon shots, a lazy crane swing |
| TNT Madness | `tnt_madness` | TNT and Mobile TNT cost a quarter of the price (at least 1 scrap) |
| Class Roulette | `class_roulette` | Every 2 minutes everyone, bots too, becomes a random different class (cheese over the new carry limit drops) |
| Scrap Rush | `scrap_rush` | Each scrap block is worth 3x |
| Fragile World | `fragile_world` | Every block breaks in one hit (bases and bedrock still don't) |
| Cheese Rain | `cheese_rain` | Every 15-30 s one or two cheese fall from the sky at random spots away from the bases, with a marker where they'll land |
| Underdog | `underdog` | A team 3 or more points behind (Scrap Race: also at least a tenth of the goal) gets +1 scrap per rat every 10 s, to build its way back. Off by default |
| Cheese Rush | `cheese_rush` | At 2:30 and 5:30, for 30 s, every cheese banked counts double (a fanfare and a toast for both teams). Off by default |
| Abandoned Gizmos | `abandoned_gizmos` | 2-4 half-finished gizmo lines per half, from the match seed and turned 180 degrees onto the other half: a belt to an Angle Spring, a belt to a Binder-Clip Catapult, belts waiting for a Desk Fan, a belt to a Scissor Grabber, a long belt to an Angle Spring (the springs and catapults sit sunk in the ground, flush, so a belt runs cheese straight onto them). Each has pieces missing (two conveyors, since loose cheese coasts about 1.3 blocks off a belt's end, or the fan); plug the gaps and the line carries a cheese all the way through as a Cheese Express run, which the tests check for every line. On plain open ground with walkable ground both sides (never closing a path), clear of bases, liquids and Moon Cheese pads. Nobody's (weathered kraft tape, no team colour): either team uses them with no hijack callout; taping one claims it; bots leave them alone. Cheese Race and Scrap Race only. Off by default |

**Setup Phase** (`setup_phase`) opens the match with 75 seconds of building (a match runs 4-8 minutes, so
setup stays short), and every rat is handed a **20-scrap setup stipend** so the team starts laying highways,
springs and traps at once instead of mining first (spending money: it never counts as banked in a Scrap Race;
a rat joining during setup gets it too, once):
- A gray wall two blocks thick runs down the middle of the map (x 63-64) from the bedrock to the sky, with an
  invisible barrier above that: nobody can dig, blast or build through, under or over it.
- No cheese exists during setup (it waits as stone where it will appear), so there's nothing to score, raid or
  bank; teams build traps, highways, conveyors, springs and so on on their own half. Extras wait for it to end.
- From 30 s in **Scouts** can walk through the wall (any number of them). During setup a Scout can't bonk anyone,
  but can lay traps on the enemy side (no limit); the defenders see them marked "Trap!". The first enemy Scout
  across sets off that team's alarm, once.
- A defender who bonks an enemy Scout on their side makes it drop its whole inventory (materials and gadgets,
  as a pickup anyone can take) and sends it home. Scouts may stay behind enemy lines when setup ends.
- Teleporters can't carry anyone across the wall during setup.
- Bots get a kit (12 highways, 6 conveyors, 3 springs) and roam their own half laying highways, conveyors
  pointing home, and springs beside the road.
- The last 10 seconds tick each second; the big centre number shows only 3, 2, 1. At 0 a buzzer, the wall goes (the ground it
  replaced comes back), the cheese appears and normal rules start. What you see is the wall folding down away from you like a
  cardboard partition (`SetupWallView`, looks only: the real one is already gone; a plain cut with Reduced motion or on Potato).
- Numbers: `Config.SETUP_*`.

The server's movement checks allow for Low Gravity and Super Springs, so honest players aren't
corrected. Numbers: `Config.SUPER_SPRING`, `LOW_GRAVITY`, `TNT_MADNESS_PRICE`, `ROULETTE_EVERY`,
`SCRAP_RUSH`, `CHEESE_RAIN_*`.

To add another rule: a row in `Rulez.DEFS` (`scripts/match/rulez.gd`), then read `m.rulez[id]` where it
acts (DEV_GUIDE 5.4).

## Core numbers

| Rule | Value |
|---|---|
| Dig rate | 3 swings / second |
| Hits to break | dirt 2, stone 4, scrap 5, cheese 3, brick 4, wood 3, obsidian 12 |
| Reach | 4.5 blocks |
| Carry speed | 52% with 1 cheese, 40% with 2, 30% with 3 or more (`Config.CARRY_SPEED`) |
| Bonk | range 2.4, cooldown 2 s, victim drops 1 cheese and is locked out of it for 2 s |
| Dash | 25 stamina; double jump 10; regen 14 / s |
| Scrap per block | 2 x multiplier |
| Multiplier | 1 + (blue + red score) / goal x 1.5, applied to newly mined scrap only |

## The hand, the pockets and the quick keys

The player should always be able to say what is in hand and what each trigger will do. The
nine-slot hotbar of earlier versions is gone: everything you own sorts into **four Smart
Pockets** - **1 Tools**, **2 Favorites** (starred items), **3 Blocks**, **4 Gizmos** - with gear
on its own button (**Tab**, X on a controller). 1-4, the mouse wheel or LB / RB pick a pocket;
Q / E (D-pad Left / Right) or the pocket's number again flip to the next item in it. The
Workshop (B), Manage Pockets (I) and the HUD all read the same lists
(`PlayerController.TOOLS / BLOCKS / GIZMOS`). Every key and button, the HUD layout and how each
tool behaves in hand: [CONTROLS.md](CONTROLS.md).

## Look: the paper world, day and night

Everything is papercraft: cardboard terrain with bump and corrugation, paper-puppet rats, paper
props and confetti, parallax paper backdrops, a painted sky. Three graphics levels (High, Medium,
Lite / potato) keep the look on slow machines.

In the Mechanical Menagerie the day turns to night. At dusk a blue wash darkens the world and
the painted sky turns navy, sparse four-point paper stars come out, and the sun fades out of the
sky while a **cheese moon** fades in, in its place: a paper-cut disc of warm yellow cheese with a
darker cut rim, paper grain, six shaded holes and a soft glow. All of it follows the night tint,
so dawn reverses it (`assets/shaders/paper_sky.gdshader`, its `night` amount set by
`MenagerieView`). The other modes stay in daylight.

## Classes

| Class | Speed | Stamina | Carry | Identity | Ability 1 (T) | Ability 2 (X) |
|---|---|---|---|---|---|---|
| Digger | 0.85 | 150 | 3 | Biggest hauler; digs 35% faster. Starts with 8 highways, 4 ladders and 4 pitfalls (tunnel kit) (about 4 swings a second against everyone's 3), each swing as hard as anyone's | Super Dig: 2 hits on the aimed block + 1 on the 3x3x3 around it (2.5 s, 12 stamina) | - |
| Scout | 1.25 | 100 | 2 | Full speed in water. Starts with 2 Grape Jam Jars, 1 Angle Spring and 1 Squeaker Pad (recon kit). **Midair Catch:** picking up a loose cheese that is still in the air (thrown, relayed, or off a spring, catapult or fan) gives x1.25 speed for 2.5 s and 30 stamina back at once (no stacking with a Relay Boost: the bigger one counts; still under the speed cap) | Sniff: marks nearest cheese within 30 | Beacon: team marker, 120 s |
| Builder | 1.0 | 100 | 2 | Remote workshop, team gates for 3 scrap, starts with 8 team blocks, 2 gates, 3 conveyors, 2 Paper-Towel Elbows and 4 Reinforcing Tape (logistics kit) | Patch: fills a 3x3 with **stone** (5 s; not in bases, bedrock or filled cells) | - (Team Block is now a gadget anyone can buy: 4 for 4 scrap) |
| Saboteur | 1.05 | 100 | 2 | Starts with 2 TNT, 2 mouse traps, 2 Impulse Grenades and a Cheese Decoy (trickster kit; its free Mobile TNT ability covers thrown dynamite). Buys TNT for 5 scrap (8), Impulse Grenades x2 for 5 (8), mouse traps for 3 (5); TNT Madness quarters the discounted price (at least 1) | Detonate nearest own TNT | Free Mobile TNT: throws one without spending any (13 s cooldown, 20 stamina; counts toward the 16 sticks in the air) |
| Chisel Maestro | 1.3 | 1000 | 6 | Free Build only: flight, everything free | Detonate | Patch |

Class changes: Esc > **Change class** (or the Workshop's CLASS tab) anywhere in a match. At base the switch is
immediate, with a 15 s cooldown; away from base the pick waits and takes over the next time the rat is home
(walking in or respawning), shown as the new class's face on the ID card's corner. Every class has its own
starter kit (no item is in two kits; each is worth 25 to 33 scrap at that class's prices,
`ClassDefs.kit_worth`), shown as icons on the class pick card and the Game Setup page
(`Icons.kit_strip`). A rat gets one kit a match: the one it spawned with, so switching class
brings no second kit and kits can't be farmed (`Rat.kit_taken`). Class Roulette spins give none.

## Gadgets (all are voxel blocks, so they obey the same dig/blast rules)

Ladder (climb with Space/Ctrl, stays attached), spring (launches anything that lands on it),
highway (+60% speed), conveyor (moves rats and loose cheese along the placer's facing),
mouse trap (enemy only: 1.5 s stun, drops one cheese, consumed), TNT (hit it for a 2 s
fuse; radius 2.9; chains; obsidian, bases and bedrock survive; cheese blocks pop out as
pickups), team gate (own team walks through; two blasts destroy it; owners can pick it up).
Digging a gadget returns it to the digger's pack.

## The map

Every match generates a new 128 x 128 map from its seed: plains, mountain ranges (the highest
peaks are icy), and valleys whose deepest floors hold lakes. Blue's base is in one corner and
Red's in the opposite corner. The map is exactly symmetric through its centre (Red's half is
Blue's half turned 180 degrees), so terrain, scrap, cheese, lava, water and landmarks are the
same for both teams. Scrap and loose cheese are scattered sector by sector so every part of
the map has some; obsidian vaults, lava basins, ruins (one is a scrap lab) and obsidian dikes
are placed by the seed. A brick sewer runs from just outside each base to the mushroom chapel
at the centre. The ground is flat for about 15 blocks around each base.

**The deep (the lower third, y 1 to 21).** Minecraft-style caves wander through it: about a
dozen tunnel networks per side that swell, narrow and fork, some opening into rooms, plus three
tunnels per side that start as a hole in the hillside and wind down into the depths. Tunnels
keep at least four blocks of roof under the ground elsewhere, so they never break into lakes.
Whatever reaches the very bottom (y 4 and below) is a lava lake, a few deep rooms have lava
across their floor, and about half the sectors hide a small lava pocket. In return the deep is
rich: most of the map's cheese and about twice the scrap of the rest of the underground,
much of it set into cave walls where you can see it from the tunnel. Nothing deep is
placed within about 20 blocks of a base.

## Themed arenas

Instead of a generated map, the Map dropdown offers twenty-four handmade arenas built around a
one-block rat: Inside a House, Garden, Underground Sewer, Volcanic Ocean, Giant Dumpster, Giant
Kitchen, Stoner's Basement, Cabin in the Woods, Mushroom Forest, Pinball Arcade, Rat Metropolis,
The Cheese Moon, The Bedroom, The Office Desk, Blade-Rat City (at night), eight **gizmo-first** arenas (Checkout Lanes, The Laundromat, The Mailroom, Garage Workbench, The Science Lab, The Toy Train Table, The Bowling Alley, The Attic Craft Table: each comes with gizmos already built, some neutral for either team to use or sabotage, with sabotage levers and chalk anchors that rebuild them; Game Setup's Gizmo Spotlight names each map's two) and Starter Island (an island split by a crevice over an old mine, with pre-built gizmo lines that carry cheese home by themselves), plus **The
Showroom**, a flat, bright exhibition hall with one of every block, paint colour, gizmo (working),
tool, gear piece, carved prop and Menagerie machine under paper labels. Each keeps
its bases, landmarks and main routes; tunnel openings, deposits, clutter, trees, mushrooms,
puddles and lava pockets are shuffled by the match seed. Like the generated maps, each arena is
one half turned 180 degrees onto the other, so resources, hazards and routes are identical for
both teams on every roll, and every arena has a walking route between the bases (doorways,
pipes, ladders and stairs; no digging needed). In the Mechanical Menagerie the colony gets one
of the two bases at random and the nests ring the other, each with a walking route to the
vault. Bots carrying cheese follow the arena's routes home. Under every arena are caves like
the generated map's, with ladder shafts down from the floor (stone rims, obsidian corners, a
glow lamp); cheese, scrap veins and obsidian seams are set into the cave walls in every part of
the map where you can see them, small mushrooms grow up top and below, and each team has a
themed stash heaped with scrap, stone, obsidian and cheese (the TV's insides, the bunk
mattresses, a toy chest, the wreck's cargo). The human world is the terrain and the rats'
civilisation is the level design: big objects are hollow, with dens, nests, circuit-board
floors and ladders inside, and a patch of dirt on a floor always marks something to dig into
(caches, hideouts, cave shortcuts, a smugglers' run under the middle, an escape tunnel and
emergency supplies near each base, sometimes a buried settlement). Every one is placed by the
seed, mirrored for both teams and reachable on foot. Details, the per-arena lists and the
checks: [ARENAS.md](ARENAS.md).

## The lobby playground

Hosted games (and dedicated servers between rounds) start in a playground instead of a map: a
round grassy island in a lake (`MapGenerator.lobby`). There are no bases, scores or bots, and
everything is free as in Free Build, but players keep their own class and team. Each rat wears a
jetpack. Teammates can bonk and shoot each other, and bonks and cannonballs fling twice as far
(`Config.LOBBY_LAUNCH`). The fixtures can't be dug, blasted, chiselled or picked up; the island
itself can be burrowed into, and the coloured tower is meant to be knocked down. Fixtures:

- the plaza in the middle (spawns, respawns), with a clockwise conveyor loop round it;
- a trampoline park: a checkerboard of springs;
- a launch lane of conveyors into a row of springs, aimed at a bullseye wall. Flying into the
  gold centre, or hitting it with a cannonball, scores a "BULLSEYE!";
- a battery of three cannons anyone can man (F), facing the bullseye across the plaza;
- a lava hot tub (the usual lava rules: bounce, then back to the plaza);
- a pier out to a diving tower with a board over deep water.

A host's lobby lasts until the host presses Enter; a dedicated server's runs a countdown.

## Stash, gear and traps

- **Team Stash** (workshop, 12 scrap, up to 2): place it outside the bases. Press B beside it
  (or at base) to put scrap, dirt, stone, ice and obsidian into your team's shared pool or take
  them out. Cheese never goes in. Only TNT hurts it: 5 blasts break it, and the pool survives.
- **Gear** (worn one at a time, in its own GEAR slot; Tab or X uses it). The
  Jetpack (14 scrap) lifts you for 1.1 s, then
  needs 5 s to cool down; carrying cheese it lifts half as strongly. Bots buy one when they can
  afford it. Bots also mine scrap they pass near (when not hauling cheese) and bank half of what
  they mined into the team pool whenever they're at base or beside a stash. They don't start (or keep up) a vault raid
  on a base that its team has stood guard in for 20 s. The **Rat Knight Shield** (12 scrap) is raised (Tab) for 5 s: bonks, cannonballs
  and wrecking balls bounce off, so nobody can knock cheese out of your paws, but hauling cheese
  behind it you move a quarter slower. 8 s to ready it again.
- **Bubble Shoes** (gear, 10 scrap): Tab switches them on or off. While on, stepping off an edge
  (not jumping) blows a bubble block under your feet instead of falling, 2 scrap each, so
  walking out over a gap builds a bridge. Bubbles pop after 10 s; anyone can stand on them or
  dig one. With less than 2 scrap the next step off an edge is a plain fall. Online the server
  makes each bubble.
- **Cheese Decoy** (trap, 12 scrap, single use): looks exactly like Golden Cheese, and the other
  team's aim label even calls it that. An enemy who digs it is dazed for 1.5 s in a stink cloud and drops a cheese
  and it's gone; your own team digs it back into the pack. Blasts just destroy it. Bots fall for
  the other team's decoys too.
- **Wind-up Decoy** (trap, 14 scrap, single use): a clockwork rat in your team's colours, with
  your class, your name over its head and a Golden Cheese held high, so to the other team it
  looks like you running off with the cheese. Right mouse sets it down facing the way you look and it
  marches off at a carrier's pace: it hops up single steps, turns at walls and drops a crumb
  trail like a real carrier. An enemy who bonks it gets a TNT blast (same radius and power as
  stationary TNT, so they're thrown and drop any cheese). Left alone it goes off after 20 s,
  with "!!" over it for the last 1.5 s. Other blasts, lava and enemy mouse traps set it off
  early; your own team's bonks pass through it (everyone's do in the lobby). Your team sees it
  labelled "Wind-up Decoy". Bots can't tell: they chase it like a carrier and bonk it. At most
  8 march at once. It is not a rat: it never scores, raids, picks anything up or takes a seat.
- **Impulse Grenade** (trap, 2 for 8 scrap): thrown with right mouse like Mobile TNT, but it sticks to the
  first thing it touches (ground, wall, lava or a rat, whom it then rides) and goes off 0.4 s
  later (`Config.IMPULSE_FUSE`; in mid-air after 2.5 s if it hits nothing). It damages nothing
  at all: no blocks, cracks, gadgets or TNT, and nobody drops cheese. It only shoves: every rat
  within 4 blocks, thrower and teammates included, is thrown away from it (13 blocks/s plus a
  lift beside it, half that at the edge, never more than about 4 blocks of height); carriers are
  heavier and go 60% as far. Loose cheese, dynamite and wind-ups are pushed too. Ctrl + right mouse sets one
  at your feet to launch yourself about 4 blocks up. Shares Mobile TNT's 16-in-the-air limit.
- **Teleporter Set** (construction, 16 scrap): a one-way pair of miniature office printers, in
  the spirit of TF2's teleporters. The rat folds up like origami into the entrance's scanner
  (`Config.TELE_FOLD`, 0.8 s) and is printed out of the exit and unfolds (`TELE_PRINT`, 0.7 s); a
  cheese carrier gets a paper-jam buzz instead. Right mouse puts down the entrance, again the exit (each needs a floor; not inside bases).
  Anyone on the owner's team who stands on a charged entrance for 0.5 s (`Config.TELE_WAIT`)
  pops out at the exit, which never sends anyone back. Then the entrance recharges for 6 s
  (`Config.TELE_CHARGE`) and goes dark; a charged one glows with rings rising off it. Cheese
  can't go through: a carrier is told so and stays put (one message per visit). The other team
  can't use them, but can see and break them (15 digs, like placed traps; 5 for the owner's
  team; TNT works too). One set per rat: dig your own pad to pick it up and move it; a third pad
  can't go down. If one of yours is broken, buying tops you up to a full set at the price per
  missing pad (8 scrap; in the Menagerie the colony pool pays like it does for everything else).
  With no exit placed, or the exit blocked, the entrance says so.
- **Clothesline** (construction, 10 scrap, up to 3): a
  zip-line of twine between two pushpins. Right mouse on a block face pins the start; a dotted
  preview then follows the crosshair (twine-coloured when the far end is allowed, red with the
  reason when it isn't: 3 to 28 blocks, not too steep, nothing in the way); right mouse again
  pins the far end and little flags in your team's colour show which way it runs. Downhill,
  things speed up; on the flat or a gentle climb a wind-up spool pulls them along at walking pace.
  **Cheese** (ordinary or Moon Cheese) that touches the first pin, or is thrown into the twine
  anywhere along it, is pinched by a clothespin, carried to the far end and dropped there with
  a little forward speed, onto a conveyor or into a vault. The line counts as one Cheese Express
  gizmo and restarts a Moon Cheese's 30 s timer. **Rats** hook on with Interact at the first pin
  or by jumping into the twine; Jump lets go and keeps your speed (then double jump, glide or
  Ground Slam as usual). Pins keep 2 blocks apart. Anyone can ride any line. An enemy who jumps
  into a hanging cheese takes it; a blast, a shot or Grapple Gloves knock it off. Dig either pin
  (one hit), or the block it is stuck in, and the whole line falls, dropping whatever was on it.
  Digging your own pin puts the line back in your pack. Switching to another item before the
  second click puts the first pin away. Not inside bases.
- **Squeaker Pad** (trap, 15 scrap): a floor pad. An enemy stepping on it squeaks for everyone
  nearby and drops a beacon only its team sees (8 s). At most one squeak per 2 s; the third
  spends it. Like other placed traps: 5 digs for its team, 15 for anyone else.
- **Ground Slam**: jump, double jump, then press jump a third time in mid-air. The rat drops
  fast (at least 12 blocks/s, 1.5x gravity) and the landing gives the block underfoot one dig
  hit (dirt cracks, a second slam or a dig breaks it; TNT lights). In the Menagerie the landing
  also splashes machines within 2.5 blocks (20 damage at the centre, half at the rim) and knocks
  them back. Ladders, water, springs and jetpacks call it off; the glider stays shut while slamming.
- **TNT vs team gadgets**: a placed TNT blast breaks Team Blocks (either team's) and takes half
  a Team Gate's strength, with cracks showing; two blasts break a gate. Mobile TNT and the
  Wind-up Decoy's blast leave Team Blocks and Gates alone.
- **Placed traps** (mouse trap, sticky, pitfall, wall spring) take 5 digs for the team that
  placed them and 15 for anyone else (blasts count as anyone else).
- **Springs** bounce rats that land on top of them (never from the side); loose cheese lying right beside one is flung too.
- **Wall springs** shove any rat or loose cheese beside one of their four sides (north, south,
  east or west, at foot or head height, either team) straight out of that side, as well as
  flinging back what runs into them. Their corners do nothing.
- **Team gates** cost 7 scrap; Builders pay 3.
- **Reinforcing Tape** (Workshop, Gizmos pocket: 4 strips for 4 scrap, up to 16). Aim at your own (or
  nobody's) spring, angle or wall spring, belt, fan, grabber, sticky hand, Binder-Clip Catapult,
  clothesline pin or teleporter pad and place: crossed cream masking tape goes round its base. Enemy rats
  and bots then need twice the dig hits (24 instead of 12), and it outlasts one Mobile TNT; your team
  digs it as usual.
  Once per gizmo; the tape goes when the gizmo does; taping a neutral gizmo makes it your team's. Enemy
  bots plan round taped gizmos instead of chewing on them.

### Gizmo durability, the refund and siege machines

- **12 hits / 24 taped.** A team's transport gizmo (spring, angle or wall spring, belt, elbow, pinwheel,
  fan, grabber, sticky hands, catapult, clothesline pin, teleporter pad) takes the other team's rats and
  bots **12 dig hits** (4 s of digging), **24** with Reinforcing Tape round it. Its own team still takes
  it back in the usual hit or two (5 for a Wall Spring or a pad). A gizmo that is nobody's (built into
  the map, an Abandoned Gizmo) keeps its plain 1-2 hits. Fragile World still breaks everything in one.
- **Blasts.** A bare gizmo goes in any blast, as before. A taped one takes 8 blast damage: one Mobile
  TNT (6 at its very centre) never breaks it, a second does, and one placed TNT (10) does.
- **Enemy-break refund.** When the other side breaks your gizmo (an enemy rat or bot, their TNT, their
  siege machine, or a Menagerie machine) you get **its whole scrap price back** in your pocket (a pack's
  price shared out per piece, at least 1), with a till's *ka-ching* and the hand note
  `+N SCRAP REFUNDED (GIZMO BROKEN)`. Never when your own team digs or blows it up (they get the gizmo
  itself back), so it can't be farmed. Nothing in Free Build or the lobby.
- **Siege machines are the answer.** Against a team's gizmo a **Scrap Cannon** ball does 12 (the struck
  gizmo and every gizmo in its 3x3x3 splash: a bare one in one shot, a taped one in two), a **Wrecking
  Crane** swing 12 to 16 by its speed (one swing, two for taped), a **Bulldozer** blade 8 each 1 s pulse
  (two pulses, three for taped). Terrain takes what it always did.

### Grape Jam Jar (thrown, Gizmos pocket: 2 for 6 scrap, up to 10)

A little mason jar of purple jelly with a gingham lid, twine and a crooked "JAM" label. Thrown like
White-Out; it shatters on the first thing it hits (a purple puff, a cork pop and a wet splat).

- **Jams enemy gizmos for 10 s.** Every gizmo of another team within 2 blocks wears a slab of jelly and
  does nothing: springs and wall springs don't throw, belts stop, fans stop blowing, grabbers, sticky
  hands and catapults hold still (and drop what they held), a clothesline takes no new riders, a printer
  pad refuses the trip. The gizmo is not hurt. Your own team's gizmos and nobody's are never jammed.
- **One bonk cleans it.** Any rat of the gizmo's team hits it once (left mouse) and the jelly is wiped
  off, with no damage to the gizmo. Left alone it peels off after 10 s.
- **Sticky paws.** Enemy rats in the splash run 30% slower for 4 s and leave purple pawprints.
- **Menagerie.** A breacher in the splash loses its wall-chewing wind-up and waits 1.5 s before starting again.
- **The alert.** The jammed team gets a purple pin over the gizmo for 6 s (a paper pin in the world, hidden
  by walls like a Squeak Ping), a soft splat only they hear and the note `YOUR <GIZMO> WAS JAMMED!`.
  One alert per 6-block area every 8 s, so a stack of jars can't spam it.

## Feel, and knowing what to do

Added on `printer2` so a new player can read the game without a manual (numbers in
`scripts/core/config.gd`):
- **Forgiving swings:** a dig or bonk pressed up to 0.12 s before the swing is ready still goes
  off (`ACTION_BUFFER`).
- **Forgiving jumps:** a jump still works 0.1 s after running off an edge (`COYOTE_TIME`), and one
  pressed up to 0.12 s before landing goes off on landing (`JUMP_BUFFER`). Holding jump into a
  ledge near the top of a jump pulls you up onto it (`MANTLE_*`), inside the server's jump
  allowance.
- **Gizmo paths:** a launcher or belt in hand draws where it will send a rat (and a cheese, where
  that differs) in rainbow chalk before you place it; R (hold View on a controller) shows the
  paths of every placed one near you.
- **Pinned ghosts:** left click with a launcher or belt in hand pins a see-through copy instead of
  digging; you can walk round it and watch a ghost cheese loop through it every 1.5 s (gold path
  with chevrons, a gold square where it lands, the rat's path in blue), turn it with C, then
  right click builds it there. A pin near where a placed gizmo lands snaps onto that tile, which
  makes chaining a contraption a matter of click, look, build.
- **"Next: ..."** on the context card when you aim at nothing: the next useful thing in this
  mode (off with Quick Tips). Your team's machines you can operate get a soft gold outline.
- **What got you:** a hand note naming what bonked, trapped, glued, stunk, squished or pawed you,
  with a tip; a hit tears the screen edge on the side it came from.
- **Banking:** chips arc into the vault, the scoreboard number rolls up with a "+N" stamp;
  3 banks within 20 s earn 3 spending scrap (`STREAK_*`). Rumble follows the same events.
- **Starter goals:** for a player's first 3 matches (bank a cheese, place a block or gizmo,
  bonk an enemy), shown at the start and on Results; all three earn a gold star sticker on the
  ID card (`Career.STARTER`).
- **Best Delivery:** Results shows the match's best Cheese Express run drawn from above in
  rainbow chalk, with who sent it, how many gizmos, the distance and the scrap.
- **Free Build Sandbox:** a Sandbox tab in the Workshop places machines, nests, special blocks,
  pickups, a cat's paw, a meteor and the carved props, so builders can test against the real
  thing.

## Hazards and safety valves

Carrying cheese weakens your dash (50% / 40% / 30% of the normal burst with 1 / 2 / 3+ cheese) and makes it cost 40 stamina instead of 25, on top of the carry slowdown (`Config.DASH_CARRY`, `Config.DASH_CARRY_COST`). Enemy name tags only show while you can see that rat; teammates' show within 20 blocks (`Config.TEAM_NAME_RANGE`).

**Cheese crumbs:** anyone carrying cheese drops a little pile of crumbs on the ground every
1.4 blocks (`Config.CRUMB_EVERY`). Everyone sees them, so a trail leads straight to the
carrier; they last 25 s (`Config.CRUMB_TIME`) and shrink away over the last 4. None fall in
water or mid-air: a jump just holds the count until you land. Bots run after an enemy hauling
cheese within 10 blocks of them, at about their height, when their own paws are empty.


Lava bounces a rat out on the first touch; a second touch within 8 s bounces it again, spills everything it carries right there, and sends it back to base 0.7 s later. Water slows everyone
but Scouts. Ctrl+K respawns: cheese and the material stash are left behind as pickups. A rat
picking up a dropped stash takes only what fits in its pack; the rest stays on the ground for
the next rat.

The workshop only sells what fits: with room for part of a bundle (one ladder of a Ladder x3,
one ice of an Ice x4) it sells that part, at its share of the price rounded up; the Buy button
shows the count and the price before you buy, and a full stack is refused without charging.
Bases cannot be dug or built in.

## Design review notes

- The carry speed (52% with one cheese, down to 30% with three or more) is brutal on purpose; highways, springs, conveyors and dashing are the answer, and it makes escorting and bonking matter.
- Bots are honest: same dig rate, same rules. Skill only changes how long they pause after a pickup or deposit.
- Open question for playtesting: is goal 8 the right default length? Bots at Fierce bank about 6 cheese in 2.5-4 minutes.

## v1.1 additions

**Vault raids.** An enemy rat inside your base for 3 s (`Config.RAID_TIME`) takes one banked
cheese: your score drops by one and they carry it. An alarm toast and a RAID marker go out
when it starts. While any defender stands in the base the timer is frozen. A bonk, stun or
stepping out resets it. A thief can only take what it can carry and still has to walk home.

**Carry speed by load.** 1 cheese 52%, 2 cheese 40%, 3 cheese 30% (`Config.CARRY_SPEED`).

**Digger power.** Aimed block takes 2 hits per swing; the 26 blocks around it take 1.

**Chisel.** Works on dirt, grass, stone, brick, wood, ice and obsidian. 4 edits per second; each microvoxel carved out costs 6 stamina (not in Free Build), so holding the button down soon tires you.
Carving returns microvoxels to a per-material spare-change bank; adding spends them; 343
make a block. Digging a carved block returns only what is left of it. A fully carved block disappears.

**Pantograph.** Copies the same materials including their carved shapes, up to 9 blocks per
side. Paste is all-or-nothing: every cell must be free, outside both bases, clear of rats
and machines, and paid for. Chisel Maestro pastes free in Free Build.

**Mobile TNT.** Fuse 3 s, radius 2.4, power 6.5 at the centre (stationary TNT: radius 2.9,
power 10). Damage = power x (1 - distance / radius), in dig hits, so dirt goes at the edge,
stone near the middle, and obsidian only after repeated blasts. Rats are knocked back and
drop one cheese; nobody is hurt. Up to 16 live sticks.

**Siege.** One machine per cell, 2 of each in the pack, only your team can man or pack up
yours. Cannon: 2.2 s reload, 3 hits on impact + 1 on the four blocks around it, knocks rats.
Crane: left mouse pumps a pendulum; hit strength grows with ball speed, capped at 4 hits.
Bulldozer: 3 wide x 2 high directly ahead, 2 hits, 1 s. Machines move one block per 0.45 s
on a conveyor under or beside them, keep sliding on ice, and stop at anything solid.

**New traps.** Sticky trap (enemies at half speed), pitfall (solid for your team only),
wall spring (flings back whatever runs into it).

## v1.2 changes

- **Water:** hold or tap Space at the surface to leap out. Water is drawn see-through.
- **Lava flows.** Four molten basins per side sit in their own caverns, and the deep caves hold lava lakes and pockets (see The map). Open one and lava pours down any gap and creeps up to 3 blocks sideways from where it lands, then rests. Plug it with any block. 
- **Gates hold gadgets.** Aim at your own team gate and right-click with a ladder, spring, conveyor, wall spring or highway: it goes inside the gate. Your team uses the gadget; enemies still bump into the gate and cannot dig the gadget out. Digging it out yourself leaves the gate; breaking the gate (10 wrecking-ball hits or 2 TNT blasts) destroys both.
- **Paint and glass.** 26 opaque colours (greys and in-between shades included) and 10 see-through glass colours. A painted block costs one dirt, or one stone when you have no dirt, takes 2 hits (it is dyed dirt) and gives a dirt back. With the Colour Brush, left mouse recolours dirt and painted blocks (right mouse samples a colour); stone is never painted, so paint cannot weaken a wall. Glass is whole blocks only.
- **Wood is scenery.** It breaks but gives nothing, and is neither carved nor copied.
- **Loose cheese** is put down where you look (G), or tossed forward. Springs launch it and wall springs bat it back.
- **Water flows** the same way, faster and further: dig into the pond or the sewer channel and it pours into your tunnels (tick 0.25 s, reach 5, cap 2500 blocks). Lava that touches water hardens into stone, so a bucket-less player can still cap a lava basin by flooding it. Liquids never flow into a base. Constants live in `LiquidFlow` (lava: tick 0.45 s, reach 3, cap 1200).
- **Ladders:** right mouse while aiming at a ladder extends that stack - upward from its top half, downward from its bottom half - even when the end of the stack is out of normal reach.
- **Highways and conveyors** are thin layers that lie ON the floor block you aim at; nothing is dug out. A conveyor belt is only 0.08 of a block high, so it works in a tunnel one block tall: rats, loose cheese and Mobile TNT ride it there. Aimed at a wall they go in the cell beside it (a belt with nothing under it is a thin plank you can ride across a gap).
- **Angle Spring:** a launch ramp. It throws whatever lands on it up and out - about 9 blocks out and 3 up - toward the bright edge of the square you aimed at when you placed it, then a rat or machine skids at most about a block and a half where it lands, and cheese of any kind stops dead (ice still glides). It counts as a Cheese Express gizmo.
- **Desk Fan:** blows a stream 7 blocks long (cut short by solid blocks). It carries loose cheese, Moon Cheese, Mobile TNT and grenades along its middle at a steady 5 blocks/s - across gaps, or straight up a shaft if you aim at the middle of a floor square so it lies on its back. It lifts an open Paper Airplane (up) or speeds it along (level), and pushes rats back. A Cheese Express gizmo.
- **Scissor Grabber:** put it on a ledge facing a drop. Cheese that comes within 1-2 blocks of its front - even fast and off-centre off a Spring - is snatched, stopped dead and set down on the block behind it. Cheese only. A Cheese Express gizmo.
- **Binder-Clip Catapult** (10 scrap, up to 10): a big black binder clip lying on its block, aimed at the bright edge. The first loose cheese, Moon Cheese, rat, Mobile TNT or small Menagerie machine to land on it is caught and held 1.2 s while the silver handles pull back, then SNAP: thrown high and steep (21 up, 9 forward, blocks/s; Super Springs scale it) to clear a wall or a pit. A held rat can jump out early. What it holds squashes into the jaws as it winds up, and the thrown player's view freezes for 35 ms on the SNAP. A band of the builder's team colour tape runs round its plinth. It rests 0.8 s before catching again. A Cheese Express gizmo; it restarts a Moon Cheese's idle timer; its arc shows in the rainbow chalk paths; it takes Reinforcing Tape.
- **Sticky Hand:** the same strike zone, but it flicks cheese lightly out the back, and it also slaps rats of either team that jump or fall past, pulling them over its ledge. The same target can't be slapped twice within 1.5 s. A Cheese Express gizmo.
- **Paper-Towel Elbow** (6 scrap for 2): half a cardboard tube flattened onto the floor, as thin as a conveyor. Cheese that rolls on from any side comes out toward the bright edge at the same speed (a belt's at least): corners stop costing momentum. A rat standing on it is carried out the same way. Needs a floor. A Cheese Express gizmo.
- **Pinwheel** (6 scrap for 2): a paper pinwheel lying on the floor, thin like a belt. It works like a conveyor that runs across the way you placed it: whatever lands on it (cheese, Moon Cheese, rats, bots, machines) is carried at belt speed to the left of that way, the next visitor to the right, then left again, so one feed splits into two lanes. Each visitor is carried one way for its whole visit. Red arrows on its base show the two sides, a kraft notch its front. A Cheese Express gizmo.
- **Long Sticky Hand** (10 scrap): a big sticky hand on a rubber band, reeled on a block facing the bright edge. It reaches up to 5 blocks in any direction, with a clear line, to slap loose cheese or Moon Cheese and carry it over itself to its front, setting it down moving the way it faces. Cheese only: it ignores rats. It never grabs back from its own front lane; one target rests 2.5 s. A Cheese Express gizmo.
- **Target square:** a see-through team-colour outline on the aimed face. The edge nearest the crosshair is solid: a conveyor runs toward it and an Angle Spring throws toward it.
- **Keys:** F pilots siege machines (it was T before the quick keys; T is now class ability 1).
- **Digger:** Burrow Sense removed. Default dig is the same as every class; Super Dig (T) is the old big dig.
- **Builder:** Highway ability removed (highways are still sold). Team gates cost Builders 3 scrap. Team Block moved from an ability to a gadget (v1.8).
- **Team block:** solid only for its own team. Enemies and loose objects pass through; enemies cannot dig it; its team removes it in one hit; explosions destroy it.
- **Team gate** is a plain see-through coloured block (centre rod removed).
- **Cheese doesn't slide on the ground.** Loose cheese of every kind (plain, Moon, Celestial)
  stops dead where it lands: thrown, dropped, off any spring, kicked by a Wall Spring, or rolling
  off the end of a belt. Only ice lets it glide. (A belt pulling it on, a fan's stream or a
  Grapple Gloves yank still moves it.) Scrap and stashes keep their short slide.
- **Ice:** almost no friction. Anything coasting on it - a rat that lets go, a machine, dropped cheese, a stash, a Moon Cheese - slows by only 0.25 blocks/s each second at any speed, so they all glide on alike and slide off the end; a rat that keeps steering has little grip (`Config.ICE_GLIDE`, `ICE_ACCEL`, `ICE_DRAG`, `ICE_TURN`).
- **Scrap:** 15 deposits per side instead of 8 - about 870 scrap blocks per map.

## v1.3 changes

- **Painted blocks.** Twelve colours. C opens the colour picker; with Painted blocks in a block slot (1-2, from the Pack), right mouse places a full painted block. A painted block is dyed dirt: it costs one dirt (or one stone when you have no dirt), takes 2 hits, and gives a dirt back.
- **Painted microvoxels.** With the chisel out and Paint selected, right mouse adds a microvoxel in the picked colour, onto any chiselable block or into thin air. It is charged to the block's own material like any other chisel add.
- **Highway** is a plank layer lying on the face of the block under it. Rats walk through it on the real floor and get the +60% speed. It needs a floor, goes when that floor is dug out, and can be picked up by digging it.
- **Conveyors and siege.** A machine is moved by a conveyor beside it at the same level (the usual way: lay the belt along the machine's path), or by one in the cell under it.
- **Wrecking ball** (must be moving at 2.4 or faster to count): dirt and other soft blocks 1 hit, stone / brick / scrap 2, obsidian 4, team gates 10 (`Config.GATE_HP`). A TNT blast is worth 5 gate hits.
- **Bonked pilots** are thrown off their machine and knocked back; teammates cannot knock you off.
