# Playtest: Moon Cheese delivery routes (The Office Desk)

Date: 2026-12-12, branch `printer`. The first run was report only. The fixes it
suggested were then applied and the rig run again: see **After the fixes** below.

## How it was run

- Rig: `tests/dev/moon_route_playtest.gd` / `.tscn` (run commands are at the top of the
  file). A real `Match`: Cheese Race, Moon Cheese on, arena **The Office Desk**, seed
  4242, one Blue builder rat (bots removed).
- Every block and gizmo went down through the calls a player's click uses
  (`try_use_equipped`, `try_place_mat`, `try_dig`); throws used `try_use_equipped` too.
  Moon Cheese fell from the Moon Cheese system on its own clock (drops at 45 s, 105 s,
  165 s). Nothing moved a cheese by hand.
- Shortcuts a player wouldn't have: the builder is put within reach of each thing it
  places (a player would walk there), and it was handed the gadgets and blocks instead
  of buying them.
- Runs are deterministic: three headless runs and the screenshot run gave identical
  results. "Run A" below is one earlier run where the builder did **not** clear the
  raider's wall spring (`NO_CLEAR=1` now reproduces it).
- Screenshots (xvfb + opengl3): see the end of this file.

The map, Blue quarter: the centre pad is at (63.5, 32, 63.5), the Blue side pad at
(36.5, 32, 40.5), the Red side pad at (91.5, 32, 87.5), the Blue vault zone at
x/z 6..14 (floor y 31). A 16 x 12 cardboard box (top at y 41) stands between the centre
and the base.

## The routes

**Route 1: centre Celestial cheese to the Blue base, 14 gizmos, about 76 m.** The cheese lands on
an angle spring, which throws it north onto a belt. The belt runs it to a wall spring
that kicks it west onto three side-by-side belts. Those carry it to a spring in a dug
pocket beside the box. A scissor grabber catches the spring launch and sets it on a raised
belt. A desk fan blows it up the side of the box, and a sticky hand reels it onto the box
top. A belt takes it to a zip-line for a downhill ride to a post over the home belt. The
home belt runs it to a last angle spring, which throws it over the base frame into the vault.

**Route 2: Blue side cheese.** It gets blasted west onto a belt along z = 40, which turns
south and joins Route 1's home belt. Drop 1 used an Impulse Grenade, drop 2 Mobile TNT,
and drop 3 a TNT block.

**Route 3: Red side cheese hijacked to Blue (long, 15 gizmos, 112 m).** A belt lies on the
Red pad itself, then a 20-block belt runs west into a zip-line start anchor on the floor.
A flat, spool-driven zip-line (span 26.7) crosses to a post over Route 1's north belt, and
from there it follows Route 1.

**Route 4: raid.** At drop 2 a scripted Red rat walks along z = 50 toward Route 1's north
belt, through a squeaker, a mouse trap, a sticky trap, a pitfall and a hung paperweight.
It then tries to hijack the belt by placing a wall spring beside it. A Red bot spawns
near a Cheese Decoy, and the builder sends a Wind-up Decoy marching toward Red.

**Route 5: broken on purpose (drop 3).** The builder digs out Route 1's zip-line start
anchor while the Celestial cheese is riding it. Before that, one home-belt cell is dug out
and a highway laid in the gap.

### Results

| Drop | Route | Result | Time | Gizmos (Express) | Points / scrap | Callout |
|---|---|---|---|---|---|---|
| 1 | 1 centre | **Banked** | 23.8 s | 14 | +2 / +90 | `CELESTIAL MOON CHEESE! +2 PTS • +90 SCRAP` |
| 1 | 2 side + Impulse Grenade | **Banked** | 17.4 s | 3 | +1 / +20 | `MOON CHEESE BANKED! +1 PT • +20 SCRAP` |
| 1 | 3 red side, hijack | **Banked** | 38.6 s | 15 | +1 / +90 | `MOON CHEESE HIJACKED! +1 PT • +90 SCRAP` |
| 2 | 4 centre under raid | **Banked** | 23.8 s | 14 | +2 / +90 | `CELESTIAL MOON CHEESE! ...` |
| 2 | 2 side + Mobile TNT | **Banked** | 19.3 s | 3 | +1 / +20 | `MOON CHEESE BANKED! ...` |
| 2 | 3 red side, hijack | **Banked** | 38.7 s | 14 | +1 / +90 | `MOON CHEESE HIJACKED! ...` |
| 3 | 2 side + TNT block | **Stranded** at (30.2, 32.2, 42.9) | – | 2 | – | – |
| 3 | 5 centre, zip anchor dug out mid-ride | **Stranded** in the belt gap at (12.7, 32.2, 24.4) | – | 13 | – | – |
| 3 | 3 red side (meets the dug-out anchor) | **Stranded** on the box top at (24.4, 41.2, 45.1) | – | 12 | – | – |
| 4 | none | **No drop at all**: every spot still had its stranded cheese (bug 1) | | | | |
| Run A, 2-3 | 4 raid, spring left in place | the raider's wall spring kicked 2 cheeses off the north belt (to (77.9, 32.2, 47.7) and (80.7, 32.2, 37.8)); both stranded | | 4 / 2 | – | – |

Notes on the runs:

- **Route 1 ran the same way every time** (23.8 s, ±0.0). Gizmo-only Moon Cheese
  delivery over real terrain works: a 14-gizmo, two-level route with a box climb and a
  zip-line banked on every drop it got.
- **Idle crumble timer:** each cheese's 30 s timer was cancelled 1.2–4.3 s after the drop
  (the 1.2 s fall, then the first gizmo on landing). No cheese crumbled early. None
  crumbled late either, and that is bug 1.
- **Hijack:** the Red side cheese scored for Blue with the `HIJACKED` callout and the
  1.5x multiplier.
- **Raid:** the raider set off the squeaker (0.9 s) and the mouse trap (1.1 s, 1.5 s
  stun). The sticky trap slowed it (a silent slow, so there was no effect to log). The
  paperweight squished it (3.8 s, 1.5 s stun). It still reached the belt **6.3 s** after
  setting off, against about 2.8 s with no traps, and placed its wall spring. The builder
  dug the spring out 3 s later. The next cheese had not reached z = 50 by then, so it
  banked. In Run A the spring stayed, and it sent every later cheese off the route.
- **Red bot:** it went straight for the Cheese Decoy, getting within 1 block and
  digging into it in 0.8 s. It then went back to mining regular cheese, and later banked
  2-cheese loads for Red.
- **Broken route:** digging the zip-line's start anchor out mid-ride let the cheese fall
  cleanly from about 5 blocks up, with no crash and no clipping. It happened to land on
  the home belt and rode it to the gap, where it stopped dead on the highway (highways
  carry rats, not cheese). The next cheese down Route 1 stopped on the box top at the
  missing anchor. Clean failures, but every stranded cheese stays forever (bug 1).
- **Paws:** the builder walked into a stranded cheese for 1.5 s. It was not picked up,
  did not move, and gave 2 "HOT!" steam puffs.
- **Off the map:** no route threw a cheese off the map, so the re-drop
  (`moon_cheese.gd` `out_of_bounds` / `redrop`, line 272) was not exercised.

## Every gizmo

| Gizmo | What it did to Moon Cheese | Its job in the build | Problem seen |
|---|---|---|---|
| Angle spring | Moves it: about a 10-block throw toward the aimed edge; any cheese landing on it is thrown | Route 1 start (catches the falling Celestial and throws it onto the belt), and the last throw over the base frame | none (lands within about 1 block, and the skid fix holds) |
| Conveyor | Moves it at 3 blocks/s; corners turn it | Most of every route | A one-wide belt can't catch a wall-spring kick or a zip-line hand-off (bugs 3, 4) |
| Wall spring | Moves it: a 13 blocks/s kick plus a hop, and the belt's sideways speed is kept | Route 1 turn; also the raider's hijack tool | Kicked cheese drifts about 1.5 blocks sideways, so it took three lanes to catch; one enemy wall spring beside a belt diverts every cheese (design 2, 3) |
| Spring | Moves it straight up | Route 1 launch beside the box (in a dug pocket) | none |
| Scissor grabber | Moves it: caught the spring launch every time and set it on the belt behind | Route 1 | none |
| Desk fan | Moves it: carried it about 7 blocks up the side of the box | Route 1 lift | none |
| Sticky hand | Moves it: reeled it out of the fan stream onto the box top and flicked it onto the belt | Route 1 | none |
| Zip-line | Moves it: downhill (Route 1) and flat with the spool (Route 3, 26.7 span, about 4 s); the line snaps cleanly when an anchor is dug out | Routes 1, 3, 5 | Hand-off overshoots the end cell (bug 4); an end anchor on the floor drops the cheese inside its own cell, where it stops (bug 5) |
| Impulse Grenade | Moves it: set at the builder's feet 1 block east, it pushed the cheese 1 block west onto the belt | Route 2, drop 1 | none: the most precise launcher |
| Mobile TNT | Moves it: lobbed beside it, it pushed the cheese onto the belt | Route 2, drop 2 | Cratered the drop pad (6 cracked blocks, 9 cells gone) (bug 3) |
| TNT block | Moves it: launched about 7 blocks WNW, over the catch belt, where it stranded | Route 2, drop 3 | Too strong to aim at a one-wide belt; cratered the pad (13 cells); see bug 2 for the Run A case where it barely moved the cheese |
| White-Out | Doesn't move it (correct) | Mended the blocks the Mobile TNT cracked beside the belt: 6 cracked, then 1 | Doesn't refill craters (by design); the builder had to fill 9 and 13 cells by hand |
| Teleporter | Doesn't touch loose cheese (correct; only rats use it) | Took the builder from the build site to the base in 1.3 s | none |
| Highway | Doesn't move it (correct; rats only) | Laid in the belt gap (Route 5) | Cheese stops dead on it: expected, but it looks like a belt from above |
| Ladder | Doesn't move it (correct) | Builder's climb onto the box | none |
| Mouse trap | n/a (rats) | Raid defence: 1.5 s stun | Didn't stop the raider |
| Sticky trap | n/a | Raid defence: slow | Silent: no effect or sound when it catches someone (only the slow) |
| Pitfall | n/a | Raid defence | **Did nothing**: the rig set it on top of solid floor. A pitfall has to *be* the floor over a hole, but the game accepts the useless placement with no hint (design 7) |
| Paperweight | n/a | Hung over the raid lane: squished the raider 1.5 s | none |
| Squeaker Pad | n/a | Raid warning: squeaked on the raider | none |
| Cheese Decoy | n/a | Pulled the Red bot away from the route (1 block, dug in at 0.8 s) | none |
| Wind-up Decoy | n/a | Bait marching east toward Red | Its pull wasn't tested: the bot chose the Cheese Decoy |
| Team Stash | n/a | Builder's stash by the build site | Not exercised beyond placing |

Optional gizmos (cannon, crane, dozer, the three sentries) were not used: none fit these
routes.

## Bugs found (all fixed since: see After the fixes)

1. **A stranded Express Moon Cheese never goes away and blocks its drop spot, so Moon
   Cheese stops dropping for the rest of the match.** *(Biggest.)*
   - Repro: run the rig. By 205 s, three cheeses are stranded (TNT overshoot, belt gap,
     missing anchor). No `CELESTIAL MOON CHEESE INBOUND!` comes at 222 s or 282 s, and no
     cheese drops again. In Run A the raider's wall spring alone stranded the centre and
     Red cheeses.
   - Where: `scripts/match/moon_cheese.gd:246-251`. `idle_out` cancels the 30 s timer
     for good once `p.express` is set. `active_on` (line 194) counts the cheese as the
     spot's, so `step` / `_fall` never drop on that spot again.
   - Fix: give Express cheese a "stalled" timer. If it hasn't moved more than about
     0.5 block or touched a new gizmo for about 20 s, crumble it (`moon_fade`) and free the
     spot. Or let `active_on` ignore Express cheese that has stalled.
2. **A blast pushes a Moon Cheese along the full 3D line from the blast centre, so a
   cheese below the centre is driven into the ground.**
   - Repro (Run A): a TNT block set on the floor next to a cheese sitting 1 block lower,
     in the crater the earlier Mobile TNT left. The cheese moved 0.44 blocks and stuck.
   - Where: `scripts/match/match.gd:2941`
     (`pd.normalized() * MOON_BLAST_PUSH + (0, MOON_BLAST_LIFT, 0)`).
   - Fix: push along the flat (x, z) direction and add the lift on top.
3. **Blasts crater the Moon drop pad.** The next cheese lands in the pit, and with bug 2
   it can't be blasted out. Mobile TNT took out 9 pad cells and the TNT block 13.
   - Where: `MoonCheese` pads (`_find_spots`, `pad_y`) aren't protected.
   - Fix: make the pad's top layer blast-proof, or re-fill the pad when a cheese drops
     onto it.
4. **The zip-line hands cheese off along the line's direction**, at `ZIP_HANDOFF`
   (3 blocks/s) from `STOP` (0.35) short of the end. It slides 0.5–1 block past the end
   cell.
   - Repro: Route 3 with only one catch belt under the end post stranded the cheese at
     (64.05, 32.15, 59.67), one cell past the belt. A second catch cell fixed it.
   - Where: `scripts/match/ziplines.gd:340-344`.
   - Fix: let go with no sideways speed over the end cell's centre, or shorten the
     hand-off to land in the cell under the end anchor.
5. **A zip-line end anchor on the floor traps the cheese in the anchor's own cell.**
   - Repro (found while building Route 1): with the end anchor on the floor beside the
     home belt, the cheese stopped at (12.46, 32.15, 31.42) inside the anchor cell. Hanging
     the end anchor on a 2-high post over the belt fixed it.
   - Where: same hand-off, `ziplines.gd:340-344` (the release point is inside the
     anchor's cell).
   - Fix: release beyond the anchor, or nudge the cheese out of a non-solid anchor
     cell.

## Design suggestions (things that work but feel bad), most important first

1. **Fix bug 1 first.** One bad route, or one enemy wall spring, quietly ends Moon Cheese
   for the whole match, and nothing on screen says why.
2. **The wall spring keeps the belt's sideways speed**, so a kicked cheese drifts about
   1.5 blocks (`match.gd:1281`, `out = hv + ...`). Catching it took three parallel lanes.
   For pickups, drop the sideways part (or most of it) so a single lane catches the kick.
3. **Hijacking a belt is very cheap.** One wall spring placed beside an enemy belt
   diverted every cheese that passed (Run A: 2 of 2). A full trap lane (squeaker, trap,
   sticky, pitfall, paperweight) only delayed the raider from about 2.8 s to 6.3 s.
   Counterplay works (digging the spring out took 3 s), but nobody is told it happened.
   Suggestions: a Squeaker-style alert when an enemy places a gizmo touching your route,
   or a short "settling" delay before a new enemy wall spring goes live.
4. **The TNT block is unusable as a cheese launcher** next to Impulse Grenades and Mobile
   TNT. It throws about 7 blocks, wrecks belts within 2.9 blocks, and craters the pad.
   Fine as a weapon. If it's meant to launch cheese too, give Moon Cheese a gentler TNT
   push.
5. **The Express scrap cap flattens the Celestial bonus.** The 15-gizmo hijacked side
   cheese paid +90 scrap, the same as the 14-gizmo Celestial (60 cap x 1.5 vs 45 x 2).
   Apply the 60 cap before the moon multiplier, or give moons their own cap.
6. **Zip-line hand-off precision** (bugs 4 and 5): players will build end anchors on the
   floor, and over one belt cell, first.
7. **Pitfall placement:** accept a pitfall only as a floor replacement (or say "A pitfall
   is a fake floor: lay it over a hole"). On top of solid floor it silently does nothing.
8. **Sticky trap feedback:** catching someone makes no sound and no effect.

## After the fixes (second run, same rig and seed)

What was changed:

| Report item | Change | Where |
|---|---|---|
| Bug 1, suggestion 1 | An Express Moon Cheese that has not moved more than `MOON_STALL_MOVE` (0.5 block) or met a new gizmo for `MOON_STALL` (20 s) crumbles and frees its drop spot. It fades calmly in its last 5 s, like the idle crumble. Riding a zip-line or a rig never counts as stalled | `moon_cheese.gd` `idle_out`, `config.gd` |
| Bug 2 | A blast pushes a Moon Cheese along the flat (x, z) direction away from it, with the lift on top, so it is never driven into the ground | `match.gd` `blast` |
| Bug 3 | When a cheese drops, any hole blasted in the 3x3 floor under its pad is filled back with what was there (never on a rat; blocks players put there stay) | `moon_cheese.gd` `_mend_pad` |
| Bug 4 | The zip-line lets go at `ZIP_HANDOFF` 1 block/s (was 3), so cheese lands in the cell under the end post | `config.gd` |
| Bug 5 | A cheese let go inside the end anchor's own cell is set just past it, if that spot is clear | `ziplines.gd` `_clear_anchor` |
| Suggestion 2 | A Wall Spring keeps only `WALL_SPRING_PICK_SIDE` (20 %) of a pickup's sideways speed, so its kick lands in one lane (rats are unchanged) | `match.gd` `_pickup_wall_springs` |
| Suggestion 3 | An enemy gizmo placed beside your conveyor tells your team: `"<name> put a <gizmo> by your belt!"` plus a squeak (at most every `ROUTE_ALERT_EVERY` 10 s per team) | `match.gd` `_route_alert` |
| Suggestion 4 | A blast's push on Moon Cheese falls off with distance to `MOON_BLAST_FAR` (45 %) at the edge | `match.gd` `blast` |
| Suggestion 7 | The Pitfall's Workshop text says to lay it over a hole | `class_defs.gd` |
| Suggestion 8 | A sticky trap catching a rat makes a splat and a lilac poof | `match.gd`, `match_view.gd` |

Suggestion 6 is covered by bugs 4 and 5. Suggestion 5 needed no change: re-reading
`CheeseExpress.bank`, the 60 cap already applies **before** the moon multiplier (so a
Celestial can pay up to 120, a side cheese 90). The two paid the same because the hijacked
side cheese's route was about 1.5 times as long as the Celestial's.

Results (headless, deterministic, 292 s of match time):

| Drop | Route | Before | After |
|---|---|---|---|
| 1 | 1 centre | Banked 23.8 s, 14 gizmos, +2 / +90 | Banked 24.1 s, 13 gizmos, +2 / +90 |
| 1 | 2 side + Impulse Grenade | Banked 17.4 s, +1 / +20 | Same |
| 1 | 3 red side, hijack | Banked 38.6 s, 15 gizmos, +1 / +90 | Banked 39.2 s, 14 gizmos, +1 / +90 |
| 2 | 4 centre under raid | Banked 23.8 s | Banked 24.0 s. The raider's wall spring set off the new alert at once ("Raider put a Wall Spring by your belt!") |
| 2 | 2 side + Mobile TNT | Banked 19.3 s | Banked 19.7 s |
| 2 | 3 red side, hijack | Banked 38.7 s | Banked 39.2 s |
| 3 | 2 side + TNT block | Thrown about 7 blocks, stranded **forever** | Pushed 3.3 blocks (gentler), short of the belt; **crumbled** 24 s after the drop |
| 3 | 5 zip anchor dug out | Stranded forever in the belt gap | Stuck in the gap, **crumbled** after 41 s |
| 3 | 3 red side, missing anchor | Stranded forever on the box top | Stuck, **crumbled** after 52 s |
| 4 | – | **No drop** (every spot taken) | **Drops at 225 s and 285 s** on all three spots. The still-broken route (anchor gone, belt gap) strands them again and they crumble again |

So the match no longer runs out of Moon Cheese. The routes that worked before still
bank, a second or so slower in a few places because the wall spring kick and the zip-line
hand-off are gentler. The payouts are unchanged: the Celestial's short route earns a base 45 (x2 = 90) and
the long hijacked side route hits the 60 cap (x1.5 = 90). A Celestial route as long as the
Red one would pay 120.

Still open:

- **The TNT block is still a poor launcher.** In line with the cheese 3.5 blocks away (a
  test run) it didn't reach the cheese at all. Placed diagonally 3.2 blocks away it pushed
  the cheese 3.3 blocks, sideways off the belt. Closer than that it wrecks the belt. This
  is fine if the TNT block is meant as a weapon; Impulse Grenades and Mobile TNT are the
  launchers.
- **The highway in the belt gap still carries rats, not cheese** (by design). A broken
  route now costs one drop instead of the rest of the match.

## Screenshots

Taken in the screenshot run (`SHOTS=1`, xvfb, opengl3, Papercraft) into the session
scratchpad (`mrshots/`). The contact sheet is `mrshots/contact_sheet.png`.

1. Route 1 overview · 2. the angle spring throws the Celestial onto the north belt ·
3. a Red side cheese on the flat zip-line · 4. spring + scissor grabber · 5. fan lift +
sticky hand up the box · 6. the downhill zip-line · 7. the home belt · 8. the bank into
the base · 9. the raider in the trap lane · 10. the TNT block blast · 11. the fall after
the zip anchor was dug out · 12. stuck at the belt gap · 13. stranded on the box top ·
14. stranded after the TNT launch.
