# Overnight report

Branch `overnight`, from `a3-sauce` f640312. Night of 2026-12-24.

## Queue

- [x] A1 Clotheslines come back on saved maps (8481dc4)
- [x] A2 Free Build saves lose nothing (8481dc4)
- [x] A3 Setup wall folds down at GO (3a8b4c4)
- [x] A4 Pocket switch has a sound (97df78d)
- [x] A5 One corner style on every menu window (b666e5b)
- [x] A6 Score stops at the goal on screen
- [x] A7 CI runs on `a3-sauce` and `overnight`
- [x] Full gate after A: pass (ef533f1)
- [x] B1 Speed: on-screen display 47% cheaper, machines' movement 24%, rats' 18%
- [x] B2 Leaks: found and fixed two (2 HUD labels and every bot's brain, each match); the full gate now checks
- [x] B3 Tutorial: its last belt sat on the protected base; now it stops at the edge
- [x] B4 Edge cases: 3 new tests; found and fixed one bug (a wrench turn healed the gizmo)
- [x] B5 Online: 2 new two-player checks; found and fixed one bug (your queued class change landed on the next player in your seat)
- [x] B6 Dev tools: none missed, none added
- [x] Full gate after B and C, run once for both: pass (04acae5)
- [x] C Three surprises: desk ants (9f1fb6f), pencil tallies (c7efc81), pinned record (4815486)
- [ ] D Bug hunt, so far:
  - [x] base bell was dead in Free Build and the playground (d03f8ab)
  - [x] starting a match twice in a blink errored (4cd6024)
  - [x] junk from a broken client errored on the server (4f8b630)
  - [x] odd values in a map file errored (1f7ba82)
  - [x] old maps in an arena grew its gizmos; a cut map file loaded; the pivotal moment read past the goal (c5f235e)
  - [x] online: joined player's Magnet did nothing; a rat thrown by the host dropped; new rounds had extra bots; others' paper planes invisible; abilities tugged you back; late joiners got the bot's score
  - [x] play: cheese through the printer; Cheese Rush skipped Express and Moon Cheese; Wrench broke map belts; refund for an unpaid pin; Free Gizmo Limit dodge; home from a catapult
  - [x] controller: buttons on triggers dead after a remap; wheels dead with key prompts; results stuck after a remap; replay let the keys press hidden buttons; wrong button names; wrong label after a cancelled rebind
  - [x] modes: tutorial stuck after a dropped cheese banked; Shredder camped on a wrecked sentry; Clampers stuck to joined players in Free Build; bots ate pasted walls; Cheese Rush wasted by a Setup Phase; a lever pulled in setup jammed its belts
  - [x] seen and heard: spectators heard their parked rat; flowers floated after F9; clothesline twang silent; captures missing from replays; Bulldozer always broke "dirt"
  - [x] bots and shop: wheel carriers left their run for a ping, or gave up waiting at home; standing room outside the map; Workshop said "bought" when the server said no; holding place ran on into your stone; hints promised what the click refused; Super Dig ate your own clothesline; last gizmo's text stayed up
  - [x] servers: a given-up join ended your next match; one ban behind a proxy locked everyone out; full games said "firewall"; honest jetpacks and dash chains got strikes; switched class forgotten each round
  - [x] world: loop levers broke the loop's corners; cannon dots wrong for cheese; fans ignored TNT, grenades, decoys; Spring Power ignored TNT; jammed belts moved cannons and wheels; Setup wall filled in carvings
  - [x] after the match: replays named the bot you replaced and showed UTC; captures gave no MVP points; "You's delivery"; a goal that can't be done in Capture; look-alike preset names overwrote each other
  - [x] your rat: bonks went through walls (not for joined players); buttons pressed while carried fired later; a raised shield could be lost online; new gear had the old one's wait; grabbing a mate on top of the wheel; wrong numbers for tape and cheese speed
  - [x] Free Build, Menagerie, settings: a guest's F5 overwrote their own map; sentry upgrades not saved; water ran out for good; flickering eyes and strobing sentry shots; any setting reset the zoom and un-maximised the window
  - [x] joined players: no chalk routes in the Menagerie; Paperweights hung earlier were invisible; "0 / 4 hits" for ever; paws didn't move; no reason when an admin ended the match
  - [x] bots: stared at cheese they may not dig; built towers beside a player standing still; dug home instead of taking the stairs; hammered unbreakable gizmos; gave up half-dug blocks
  - [x] menus: Esc while loading froze the loading for good; "Close [C]" didn't; the CLASS tab went stale online; the playground's tabs talked about Free Build; "Back at base" while knocked out; one refusal stuck to every item
  - [x] your rat on screen: a shadow left in mid-air; the Wrench stayed in hand under the gloves; no ghost under water; the camera jolted at shake 0%; belts sounded like the floor below
  - [x] menus and rounds: a joined player's mouse was dead at every new round; setup forgot the seed, port and lobby tick; magenta rats in the menu; sped-up title song; replays on the wrong map
  - [x] rules: Fragile World skipped traps; low Starting Scrap ignored in the Menagerie; a long Setup Phase ate its first day; Cheese Rush in Capture; a loose wheel went to whoever joined first
  - [x] a 12-minute join and leave soak: no leak in the server; players' memory grew with every hatted rat on the results screen; confetti edge-on errored; leaving while loading leaked the warm-up
  - [x] speed: clotheslines, gizmo paths, bots' scrap search
  - [x] building: the flat plot protected bases it doesn't have; a new player inherited a leaver's printers; paths missing for Elbows, Pinwheels, Long Hands
  - [x] settings and results: a held jump pressed Leave; key names wrong on AZERTY; old remaps went dead after updates; no way out of Remap all without a mouse; LB / RB prompts ignored remaps; wrong port in the join error
  - [x] world: printers on the middle line died at GO; a dug stripe; the server could stall as the wall fell; anti-cheat struck a hang in mid-air; late Flash Freeze without warning; saved puddles crept
  - [x] seen and heard: far alarms were silent; cracks on the wrong blocks after F9; one Jammed! pin at a time; the wheel slid without rolling online
  - [x] rules: machines walked through a gate holding a ladder; dazed rats could build; gloves reached through walls; a teammate's dig lost your clothesline; colony scrap didn't pay for cannon shots
  - [x] bots again: stuck on ladders, on the wrong sentry, on hard ground; left the Moon Cheese pad at the warning; "Pause the bots" didn't stop them in the Menagerie
  - [x] menus: the wheel changed sliders; B threw away Rulez edits; a held ping fired after a menu; the Workshop ran off its edge; "Pilot" on enemy machines; wrong keys in How to Play
  - [x] online: 8 against 4 on dedicated servers; an admin's team switch undone each round; the wrong gizmo in hand after a quick flip; paused bots for ever; pings sent to the enemy's game
  - [x] world: cheese under a Moon Cheese pad grew back; a chalk ghost over a gizmo already put back; the last map's holes after F9; a highway plank left in mid-air
  - [x] my own slip, caught in review the same hour: machines' route finding overwrote gadgets inside gates (6e91635, fixed next commit but one)
  - [x] items: traps over a road never sprang; leftover jetpack bursts; joined players got no word from glue; Bubble Shoes dead with endless scrap
  - [x] re-read the whole night's diff as a critic, twice: nothing severe, 9 small fixes
  - [x] a second 10-minute join and leave soak: server and players level, no leak
  - [x] tutorial: could end before its last lesson; the last step broke if you dug the first belt
  - [x] Menagerie: the Shredder parked on a patched floor; a cheese on a pillar held up the raid; the Rhino's charge smashed nothing; sentries in the way were never clawed
  - [x] Rulez, hints, highlights: shorter times set mid-match waited out the old ones; two hints never retired; a glide won Longest Fall; your own key press skipped the reel
  - [x] aim: in third person, a ladder or team wall behind you was what you aimed at
  - [x] map gizmos: a blueprint you couldn't rebuild stopped all digging near it; holding dig paid for a rebuild; a gate with a ladder in it counted as broken; a lever tore off tape
  - [x] playground: teammates couldn't be bonked; its hot tub could be filled in for good; the first ability went dead on a controller
  - [x] hands: a rat went on flying after leaving the Chisel Maestro; emotes ended at once on the left stick; the Wrench went dead after a drop; a half-marked copy pasted the old one
  - [x] comfort: a held TNT fuse and Papercraft's lava glitter flickered too fast; the camera froze and swooped with Reduced motion on
  - [x] settings: F11 dead in the pause menu and its row stale; F11 could be given to another key; a broken settings file could play at 80x volume
  - [x] promises: G put the cheese down instead of passing it; cannonballs and blasts crossed the Setup wall; bonks didn't empty a cannon barrel; TNT over 80 blocks away wouldn't detonate
  - [x] texts that weren't true: 13, such as "indestructible" on your own gate and points for cheese in Scrap Race
  - [x] two things at once: a bonk or blast didn't knock a rider off a clothesline; the cat's paw cancelled a knockout; an eviction struck twice; a newcomer inherited a leaver's knockout and lines
  - [x] the full gate on a928507 failed two whole-game runs. Both were the tests' timing, not the game: the controller run pressed Menu before the loading screen had gone, and the round test gave a lone bot two minutes on a random map. Fixed; both pass
- [ ] Final full gate

## Gates

| Commit | Gate | Result |
|---|---|---|
| f640312 (start) | fast | pass, 200 s |
| 8481dc4 | fast | pass, 215 s |
| 3a8b4c4 | fast | pass, 220 s |
| b666e5b | fast | pass, 225 s |
| ef533f1 | fast | pass, 228 s |
| ef533f1 | **full** | pass, 2431 s, 355 of 355 tests |
| ecb2edf | fast | pass, 234 s |
| 4815486 | fast | pass, 259 s |
| c5f235e | fast | pass, 266 s |
| 93b2cc1 | fast | pass, 289 s |
| c37121b | fast | pass, 218 s |
| fe7c807 | fast | pass, 218 s |
| 07eee94 | fast | pass |
| b0cadb8 | fast | pass, 327 s |
| 5c8a86b | fast | pass, 294 s |
| f9ab6fe | fast | pass, 293 s |
| 6e91635 | fast | fail: one check (a cheese effect), fixed in the next commit |
| 289548d | fast | pass, 320 s |
| 79e4cc6 | fast | pass, 304 s |
| 04acae5 (after B and C) | **full** | pass, 2661 s, 8533 checks |

## Numbers

Headless, software machine shared with a test run: compare columns only. Average of 3 runs each.

| What (time per frame) | Before | After |
|---|---|---|
| On-screen display, 16-bot race | 0.60 ms | 0.32 ms |
| All rats moving, 16-bot race | 0.50 ms | 0.41 ms |
| 60 machines moving, Menagerie night | 1.18 ms | 0.90 ms |
| 12 clotheslines in sight | 2.3 ms | 0.3 ms |
| 60 gizmo paths filling in | 8.4 ms | 2.5 ms |
| 60 gizmo paths, standing still | 0.7 ms | 0.01 ms |
| A bot looking round for scrap | 0.6 ms | 0.05 ms |
| 20 TNT at once | not changed | 29 ms in total |

## Surprise ideas

1 to 5 each: a player tells a friend, fits a desk drawer, annoys nobody.

| Idea | Friend | Drawer | Calm | Total |
|---|---|---|---|---|
| **Desk ants** steal crumbs on the menus and hide from your cursor | 5 | 5 | 4 | **14** |
| **Pencil tallies** on gizmos that helped bring a cheese home | 4 | 5 | 5 | **14** |
| **Your record pinned to the title screen**, drawn as the route it took | 4 | 5 | 5 | **14** |
| Rats that stand still too long nod off under a paper Z | 4 | 4 | 5 | 13 |
| Wet paint that dries | 3 | 5 | 5 | 13 |
| A living Cheese Express by the Free Build spawn (changes the map) | 4 | 5 | 3 | 12 |
| Afternoon sun in long matches | 3 | 4 | 5 | 12 |
| Coffee rings on the menu desk, one more each day | 3 | 5 | 4 | 12 |
| Bots perk their ears before a launch | 3 | 3 | 5 | 11 |
| Flip-book rat in the corner of the loading screen | 3 | 5 | 3 | 11 |
