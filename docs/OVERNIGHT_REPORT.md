# Overnight report

Branch `overnight`, from `a3-sauce` f640312. Night of 2026-12-24. Nothing merged.

## 1. The night in five lines

- Everything on your list is built: saved clotheslines, the folding wall, pocket sound, one corner style, the score cap.
- 344 bugs fixed, 148 tests added, no wire or layout change.
- Drawing and bots got faster. Two memory leaks are gone.
- Three surprises, each with its own switch and one command to drop it.
- Final full gate: @@FINAL@@

## 2. Ten-minute play route

1. **Title screen (1 min):** leave the mouse still and watch the ants. Move it at them.
2. **Settings > Video > Little touches:** the three switches.
3. **Free Build (3 min):** string a clothesline, tape a spring, F5, leave, load it. It's all there.
4. **Play vs Bots, Rulez > Setup Phase 30 s, Moon Cheese on (4 min):** watch the wall fold at GO. Send a Moon Cheese home with gizmos, then look at their pencil tallies.
5. **Results, then the title screen (1 min):** your record is pinned up.
6. **Third person (V), back to a ladder (1 min):** you now aim ahead, not behind.

## 3. Keep or drop

| Surprise | Switch (Settings > Video) | Picture | Drop it |
|---|---|---|---|
| **Desk ants** steal crumbs beside the menus | Desk ants | `docs/img/overnight/surprise_1_ants.jpg` | `git revert 611bc20 a9d3904 9f1fb6f` |
| **Tally marks**: a pencil stroke on every gizmo that helped a cheese home | Tally marks | `docs/img/overnight/surprise_2_tally_marks.jpg` | `git revert b5d0120 c7efc81` |
| **Your record** pinned to the title screen | Record on the title screen | `docs/img/overnight/surprise_3_record.jpg` | `git revert b2bc561 04acae5 4815486` |

Each revert was tried alone and all three together: clean, and the tests still run.

## 4. Everything else

| Commit | What you'll notice | Checked by |
|---|---|---|
| 8481dc4 | Saved maps keep clotheslines, owners, tape, jam and damage | tests, failing before |
| 3a8b4c4, ef533f1 | The Setup wall folds down at GO (`docs/img/overnight/setup_wall_before_top_after_below.jpg`) | tests, screenshots |
| 97df78d | A paper flick when you switch pockets | test; not heard by a person |
| b666e5b | One corner on every menu window; Controls page fits (`docs/img/overnight/menus_before_left_after_right.jpg`) | tests, screenshots |
| 6a3edbc | The score never reads past the goal | test |
| 6131e2a | CI runs on `a3-sauce` and `overnight` | not seen running |
| b9cd760 | The tutorial's last belt is somewhere you can build | test |
| 4d2dd50 | Turning a gizmo doesn't heal it | test |
| a068f1f | Your queued class change leaves with you | test, two-player run |
| 4086298, 5c8a86b | No memory left behind between matches | five matches back to back |
| 8cdffe8, ecb2edf | Smoother big matches | timed before and after |
| d03f8ab to b0cadb8 | Bug fixes, first half (list below) | tests, reviews |
| 5c8a86b to a928507 | Bug fixes, second half | tests, reviews |
| 9e70c2c | Tutorial, Menagerie and Rulez fixes | tests, failing before |
| 606c71c | Aim, map gizmos, playground, controller | tests, failing before |
| 1594279 | Passes, Setup wall, comfort settings, 13 untrue texts | tests |
| d9fa4c6 | Bonks take riders off clotheslines | tests |
| c6b5128 | Map export and map list | tests |

### Bugs fixed

- base bell was dead in Free Build and the playground (d03f8ab)
- starting a match twice in a blink errored (4cd6024)
- junk from a broken client errored on the server (4f8b630)
- odd values in a map file errored (1f7ba82)
- old maps in an arena grew its gizmos; a cut map file loaded; the pivotal moment read past the goal (c5f235e)
- online: joined player's Magnet did nothing; a rat thrown by the host dropped; new rounds had extra bots; others' paper planes invisible; abilities tugged you back; late joiners got the bot's score
- play: cheese through the printer; Cheese Rush skipped Express and Moon Cheese; Wrench broke map belts; refund for an unpaid pin; Free Gizmo Limit dodge; home from a catapult
- controller: buttons on triggers dead after a remap; wheels dead with key prompts; results stuck after a remap; replay let the keys press hidden buttons; wrong button names; wrong label after a cancelled rebind
- modes: tutorial stuck after a dropped cheese banked; Shredder camped on a wrecked sentry; Clampers stuck to joined players in Free Build; bots ate pasted walls; Cheese Rush wasted by a Setup Phase; a lever pulled in setup jammed its belts
- seen and heard: spectators heard their parked rat; flowers floated after F9; clothesline twang silent; captures missing from replays; Bulldozer always broke "dirt"
- bots and shop: wheel carriers left their run for a ping, or gave up waiting at home; standing room outside the map; Workshop said "bought" when the server said no; holding place ran on into your stone; hints promised what the click refused; Super Dig ate your own clothesline; last gizmo's text stayed up
- servers: a given-up join ended your next match; one ban behind a proxy locked everyone out; full games said "firewall"; honest jetpacks and dash chains got strikes; switched class forgotten each round
- world: loop levers broke the loop's corners; cannon dots wrong for cheese; fans ignored TNT, grenades, decoys; Spring Power ignored TNT; jammed belts moved cannons and wheels; Setup wall filled in carvings
- after the match: replays named the bot you replaced and showed UTC; captures gave no MVP points; "You's delivery"; a goal that can't be done in Capture; look-alike preset names overwrote each other
- your rat: bonks went through walls (not for joined players); buttons pressed while carried fired later; a raised shield could be lost online; new gear had the old one's wait; grabbing a mate on top of the wheel; wrong numbers for tape and cheese speed
- Free Build, Menagerie, settings: a guest's F5 overwrote their own map; sentry upgrades not saved; water ran out for good; flickering eyes and strobing sentry shots; any setting reset the zoom and un-maximised the window
- joined players: no chalk routes in the Menagerie; Paperweights hung earlier were invisible; "0 / 4 hits" for ever; paws didn't move; no reason when an admin ended the match
- bots: stared at cheese they may not dig; built towers beside a player standing still; dug home instead of taking the stairs; hammered unbreakable gizmos; gave up half-dug blocks
- menus: Esc while loading froze the loading for good; "Close [C]" didn't; the CLASS tab went stale online; the playground's tabs talked about Free Build; "Back at base" while knocked out; one refusal stuck to every item
- your rat on screen: a shadow left in mid-air; the Wrench stayed in hand under the gloves; no ghost under water; the camera jolted at shake 0%; belts sounded like the floor below
- menus and rounds: a joined player's mouse was dead at every new round; setup forgot the seed, port and lobby tick; magenta rats in the menu; sped-up title song; replays on the wrong map
- rules: Fragile World skipped traps; low Starting Scrap ignored in the Menagerie; a long Setup Phase ate its first day; Cheese Rush in Capture; a loose wheel went to whoever joined first
- a 12-minute join and leave soak: no leak in the server; players' memory grew with every hatted rat on the results screen; confetti edge-on errored; leaving while loading leaked the warm-up
- speed: clotheslines, gizmo paths, bots' scrap search
- building: the flat plot protected bases it doesn't have; a new player inherited a leaver's printers; paths missing for Elbows, Pinwheels, Long Hands
- settings and results: a held jump pressed Leave; key names wrong on AZERTY; old remaps went dead after updates; no way out of Remap all without a mouse; LB / RB prompts ignored remaps; wrong port in the join error
- world: printers on the middle line died at GO; a dug stripe; the server could stall as the wall fell; anti-cheat struck a hang in mid-air; late Flash Freeze without warning; saved puddles crept
- seen and heard: far alarms were silent; cracks on the wrong blocks after F9; one Jammed! pin at a time; the wheel slid without rolling online
- rules: machines walked through a gate holding a ladder; dazed rats could build; gloves reached through walls; a teammate's dig lost your clothesline; colony scrap didn't pay for cannon shots
- bots again: stuck on ladders, on the wrong sentry, on hard ground; left the Moon Cheese pad at the warning; "Pause the bots" didn't stop them in the Menagerie
- menus: the wheel changed sliders; B threw away Rulez edits; a held ping fired after a menu; the Workshop ran off its edge; "Pilot" on enemy machines; wrong keys in How to Play
- online: 8 against 4 on dedicated servers; an admin's team switch undone each round; the wrong gizmo in hand after a quick flip; paused bots for ever; pings sent to the enemy's game
- world: cheese under a Moon Cheese pad grew back; a chalk ghost over a gizmo already put back; the last map's holes after F9; a highway plank left in mid-air
- my own slip, caught in review the same hour: machines' route finding overwrote gadgets inside gates (6e91635, fixed next commit but one)
- items: traps over a road never sprang; leftover jetpack bursts; joined players got no word from glue; Bubble Shoes dead with endless scrap
- re-read the whole night's diff as a critic, twice: nothing severe, 9 small fixes
- a second 10-minute join and leave soak: server and players level, no leak
- tutorial: could end before its last lesson; the last step broke if you dug the first belt
- Menagerie: the Shredder parked on a patched floor; a cheese on a pillar held up the raid; the Rhino's charge smashed nothing; sentries in the way were never clawed
- Rulez, hints, highlights: shorter times set mid-match waited out the old ones; two hints never retired; a glide won Longest Fall; your own key press skipped the reel
- aim: in third person, a ladder or team wall behind you was what you aimed at
- map gizmos: a blueprint you couldn't rebuild stopped all digging near it; holding dig paid for a rebuild; a gate with a ladder in it counted as broken; a lever tore off tape
- playground: teammates couldn't be bonked; its hot tub could be filled in for good; the first ability went dead on a controller
- hands: a rat went on flying after leaving the Chisel Maestro; emotes ended at once on the left stick; the Wrench went dead after a drop; a half-marked copy pasted the old one
- comfort: a held TNT fuse and Papercraft's lava glitter flickered too fast; the camera froze and swooped with Reduced motion on
- settings: F11 dead in the pause menu and its row stale; F11 could be given to another key; a broken settings file could play at 80x volume
- promises: G put the cheese down instead of passing it; cannonballs and blasts crossed the Setup wall; bonks didn't empty a cannon barrel; "No TNT of yours" when it was only too far away
- texts that weren't true: 13, such as "indestructible" on your own gate and points for cheese in Scrap Race
- two things at once: a bonk or blast didn't knock a rider off a clothesline; the cat's paw cancelled a knockout; an eviction struck twice; a newcomer inherited a leaver's knockout and lines
- the full gate on a928507 failed two whole-game runs. Both were the tests' timing, not the game: the controller run pressed Menu before the loading screen had gone, and the round test gave a lone bot two minutes on a random map. Fixed; both pass

### Rules these fixes settle. Tell me if you want any the other way

- Cheese Rush doubles Cheese Express and Moon Cheese too.
- Fragile World covers traps and printers. Traps can't go over belts or highways.
- Bonks and glove grabs need a clear line.
- Any teammate can take up your clothesline.
- Dazed rats can't build.
- Looking straight at a teammate, G passes even with a block in reach.
- A raised shield keeps your cheese from machines.
- In the Menagerie, shots, bubbles and rebuilds can use colony scrap. The first day waits for the Setup wall.
- Machines leave a wrecked sentry standing for 20 seconds, then may break it up.

## 5. Numbers

Headless, on a shared machine: compare columns only.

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

Soaks: every arena with bots, 110 random-rule matches, random key and controller presses, 3 Menagerie days, two join-and-leave runs (12 and 10 minutes). Server memory level, no crash.

## 6. What I couldn't check

- Real graphics card, frame rate, or how it feels: not tested.
- Real controller, AZERTY keyboard, or a real desktop window: not tested.
- Real internet, Steam, or two real computers: not tested. Online play ran on one machine.
- Sounds: made and checked by numbers, not by ear.
- Browser, Windows and Mac builds: not tested.
- CI on GitHub: not seen running.

## 7. Tried and reverted

- Pinned record: taken out once (c4ac4f7) and put back as a change you can drop by itself.
- Route finding (6e91635) overwrote gadgets inside gates. Caught in review, fixed in 79e4cc6.

## 8. Found, left alone

Ranked. The first four need a wire or layout change.

1. **Everyone should update together:** an older game on a new server doesn't show what abilities cost.
2. **Smugglers' tunnels** stop one block short of meeting in the middle (layout).
3. **Garden: Gnome Cannons:** the gnome's Angle Spring fires into his hat (layout).
4. **Joined players** don't see eviction stickers, others' purple pawprints, or starter goals ticking.
5. **Free gizmos:** digging and rebuilding a map's own gizmo gives you one each time (balance).
6. **Flat build plot:** builds in the two corner squares are replaced by bases when you race on it.
7. **Living Room: Cat Attack:** a secret stair can remove one belt square on some seeds (layout, not seen).
8. **Scrap Multiplier** rounds: 0.75x plays like 1x at first.
9. **Terrain Durability** also makes gizmos tougher.
10. **Siege machines** delete TNT without lighting it.
11. **Scout's Sniff** finds nothing in Capture or Moon-Cheese-only games.
12. **Rejoining** gives a second starter kit.
13. **Holding jump** bounces you across water.
14. **Menagerie** nights, difficulty and map aren't remembered.
15. **A modified client** could hover about 2 seconds a jump.

Your call, not touched: `balance/phase1-tweaks`.

## 9. Next three things

1. Play the route above and decide the three surprises.
2. One evening with two real computers and a real controller.
3. Decide `balance/phase1-tweaks`: it conflicts in `bot_brain.gd` and `test_runner.gd`.

## Assumptions

- Outside Free Build, a saved map keeps machines, pads and lines, not who built what.
- Loose cheese, stash bags and walking machines aren't saved.
- Potato gets a plain wall cut, no ants and no tallies.
- Online, the record counts only when yours was the match's best.
- One full gate covered parts B and C together.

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
