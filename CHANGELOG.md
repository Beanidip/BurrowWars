# Changelog

## Unreleased - Debug menu (2026-12-29)

- **Debug menu** for testing: **F2**, or Pause > Debug. Always there in Free Build. In any other mode the host enters
  the code in the match first: Up Up Down Down Left Right Left Right B A (arrow keys, or the D-pad).
- Jump to any mode and map, spawn things where you look, fly, teleport, can't be hurt, fill your pack, freeze bots
  and machines, skip to night, change the score, change the game's speed (offline), frame times.
- The host only: no guest or admin can open it. Everyone is told when it is switched on.
- A match it was switched on in doesn't count for the host's career or records.
- No wire change.

## Unreleased - Free Build level editor (2026-12-29)

- **F8 in Free Build** (or Esc > Level editor): name, save, open and delete your maps; New flat map.
- **Place the bases and spawn points** where you like, up to 40 blocks away. Every mode plays with them there, bots included.
- **Build gizmos for Blue or Red**, so a map can come with both teams' traps, gates and printers.
- **Copy Blue's half to Red** makes the map fair in one press. **Undo** takes back the last base, copy, opened or new map.
- **Check map** says what a match would find: blocked spawns, no way between the bases, uneven halves.
- **Play vs bots** tries the map in any mode; Esc or the results bring you back to where you were building.
- F5 and F9 save and load the map you named (before you name one: `free_build`, as before).
- Online, guests can place bases and spawns too; opening, copying and undoing whole maps is offline only. `Net.PROTOCOL` 42.

## Unreleased - Beani's picoCAD models (`pico-models`, 2026-12-26)

- Beani's own models for the bonk mallet, the cheese, White-Out (Cola Can), Grape Jam (Green Cola Can) and the Rat
  Knight Shield (its border and sides in your team's colour). Same heights as before; only the look changes. How to change one:
  `docs/DEV_GUIDE.md`, "Beani's picoCAD models".
- They are drawn plain, as in picoCAD. The other papercraft looks and their F8 switch are gone (still on `pico-models`).
- Their icons are now pictures of the models themselves: mallet, cheese, Cheese Decoy, White-Out, Grape Jam and the shield (rig `model_icons`).

## Unreleased - Design fixes (`design-fixes`, 2026-12-26)

The game made to match its two design pages: [docs/ONE_PAGE.html](docs/ONE_PAGE.html) and
[docs/MENAGERIE_ONE_PAGE.html](docs/MENAGERIE_ONE_PAGE.html). What was wrong and what was done:
[docs/MENAGERIE_GAPS.md](docs/MENAGERIE_GAPS.md), [docs/ONE_PAGE_GAPS.md](docs/ONE_PAGE_GAPS.md).
No wire change (`Net.PROTOCOL` 41).

**Mechanical Menagerie**
- Nests have guards by day. Hit one and more climb out. Wrecked nests grow back by morning.
- Every night is busier than the last. The last one is the biggest.
- Five nights: Iron Tom on night 3, a themed night on night 4, the Shredder on night 5.
- You're told: tonight's raid by day, how many are still to come, the final rush.
- The vault at 3 cheese or fewer: red, a sound, a line. A wrecked sentry is named and marked.
- A theft from the vault is heard wherever you are.
- Your best night on each difficulty is kept: setup page and results.
- "Next:" says what to do by day: a sentry, a nest, then home.
- Bots put up sentries and wreck nests (not Relaxed ones).

**Cheese Race bots**
- They walk to raids round the hills. They used to dig straight through and rarely arrived.
- They chase a thief leaving your half, and give up a lost fight after 3 bonks.

**Fixed**
- Moon Cheese always lands under open sky. It fell into a cave under a lake on 1 map in 11, and
  inside a hill on 1 in 6. Maps with a lake over the middle now have a small island there.

**Balance (each its own commit, easy to undo)**
- Raids: +8 machines a night (was +2). Nights grow 15 s (was 30). Last night x1.25.
- TNT: 120 to a machine (was 300), 90 to a boss.
- Scrap Sentry damage a second: 8 / 20 / 36 (was 5 / 15 / 18).

## Unreleased - One page (`one-page`, 2026-12-25)

The match on one page: [docs/ONE_PAGE.html](docs/ONE_PAGE.html). What it showed was missing, and
what was done: [docs/ONE_PAGE_GAPS.md](docs/ONE_PAGE_GAPS.md). No wire change (`Net.PROTOCOL` 41).

**You always know what just happened**
- A clock under the score counts down to the next Moon Cheese. A marker shows the middle 20 s before.
- "Red takes the lead!" "LAST TRIP! Red needs just 2 more cheese." The score says `RED NEEDS 2`.
- The winning cheese is named to everyone and marked for the team that has to stop it.
- The other team's banks have their own low sound. A stolen cheese stamps a red -1.
- The "Next:" line knows about all of it. Well behind, a marker shows their vault.
- Results draw how the match went: both scores over time.

**Shorter, plainer words**
- The loading screen lists the five ways to score.
- How to Play: short lines, the goal first (that page had gone missing), Cheese Express and Moon Cheese added.
- All 49 Workshop texts and the class cards are half as long. What it does comes first.
- Learn to Play and the Rulez too.
- The setup page says how long a match takes, for every map and team size.

**Bots**
- They run down the winning cheese, fight for the Moon Cheese drop, and raid when you need one more trip.
  (Relaxed bots don't.)
- Two bots no longer stand on one cheese bonking it to and fro for minutes.
- Better with Moon Cheese: they walk round hills to it, build on top of small blocks without falling
  off, and use one that floats in a puddle. They used to stand by and watch it crumble.

**Balance (each easy to undo)**
- Angle Spring: 7 -> 6 scrap. You start with 6.
- The final-stretch music starts 2 cheese from the goal (was 3).

**Fixed**
- The first player on a fresh server could take a seat whose bot had already spent the starting scrap.

## Unreleased - Overnight (`overnight`, 2026-12-24)

No wire change (`Net.PROTOCOL` 41), no balance change. Full story: `docs/OVERNIGHT_REPORT.md`.

**New**
- The Setup wall folds down at GO.
- Switching pockets makes a paper flick.
- Three little touches, each with a switch in Settings > Video > Little touches:
  - **Desk ants** on the menus.
  - **Tally marks** on gizmos that helped bring cheese home.
  - **Record on the title screen**: your best run, pinned up.

**Fixed**
- Saved Free Build maps keep their clotheslines, owners, tape, jam, damage and arena gizmos.
- A map file that is damaged, cut short or from a newer version says so instead of loading wrong.
- The score never reads past the goal.
- Menu windows share one corner. Settings > Controls fits.
- The tutorial's last belt no longer asks for a spot on the protected base.
- Turning a gizmo with the Wrench no longer repairs it.
- **Online:** a queued class change leaves with the player who picked it.
- The base bell dings in Free Build and the playground again.
- Old maps loaded inside an arena no longer grow that arena's gizmos.
- No cheese through the printer, even caught while folding up.
- Cheese Rush doubles Cheese Express and Moon Cheese too.
- The Wrench no longer turns a map's own gizmos (it broke them).
- No refund for a clothesline's unpaid first pin. Turning a free gizmo no longer dodges the limit.
- **Online:** a joined player's Magnet pulls. A player thrown by the host flies. Others' paper planes
  show. Abilities no longer tug you back. A late joiner isn't credited with the bot's score.
- **Dedicated server:** a new round keeps its team size.
- **Server:** junk from a broken game is ignored.
- **Controller:** buttons remapped onto a trigger work. Wheels work with key prompts pinned on. A
  always works on the results screen.
- **Replay:** the arrow keys scrub, and hidden buttons can't be pressed.
- **Learn to Play** isn't stuck when a dropped cheese gets home by itself.
- **Menagerie:** a Shredder leaves a wrecked sentry alone.
- Your bots leave pasted, patched and chiselled walls alone.
- Cheese Rush goes by time played, not the Setup Phase.
- **Spectating:** you hear and see what's by the camera.
- **Capture the Cheese:** a bot with the wheel ignores pings, and waits at home as long as it takes.
- Nobody walks off the top of the map.
- **Online:** the Workshop says why when you can't buy or change class.
- Holding place stops at the last block of its kind. Hints match what the click does.
- Super Dig gives your own clothesline back. A full pack says so.
- A join you gave up on no longer ends your next match.
- **Online:** a full game says it's full. Your class carries into the next round, as the host too.
- **Anti-cheat:** jetpacks in heavy gravity and chained air dashes are no longer taken for flying.
- **Admin:** Ban won't lock out everyone behind a shared address: it kicks instead. A dedicated
  server's admin has **Lift all bans** too.
- **Mailroom, Toy Train Table:** the loop lever keeps the corners joined.
- The cannon's dots show where cheese in the barrel will land.
- Desk Fans carry TNT, grenades and Wind-up Decoys. Spring Power works on TNT and grenades.
- Jammed belts and springs no longer move siege machines or the Giant Cheese Wheel.
- Carved blocks on the middle line survive the Setup Phase.
- Replays name who really played, and show your local time.
- **Capture the Cheese:** captures count for MVP. No "bank a cheese" goal.
- No bonking through walls, for anyone: rats, decoys or machines. A swing at one isn't wasted.
- **Joining a game:** Paperweights and the Menagerie's chalk routes show. Blocks count your hits. Your
  paws move when you build, throw or use an ability. You're told why a match ended.
- **Bots:** they skip cheese and scrap they aren't allowed to dig, don't build towers beside you when
  escorting, take the stairs home, leave unbreakable gizmos alone, and finish a block they've started.
- Dash or gear pressed while you're carried doesn't go off later.
- **Online:** a raised shield counts at once. New gear is ready at once. F5 in a friend's Free Build
  no longer overwrites your own map.
- **Free Build:** saves keep sentry upgrades and damage. Water and lava don't run out for good.
- **Menagerie:** machines' eyes go out at sunrise without flickering. Quick sentries don't strobe.
- **Online:** your mouse works from the start of every new round.
- Game Setup keeps the seed, port and lobby tick when you change mode or open Rulez.
- Back from the Menagerie, the menu's rats are blue and red again, and the title song isn't sped up.
- **Rulez:** Fragile World covers traps, Wall Springs and printers. Starting Scrap under 50 works in
  the Menagerie, and its first day waits for the Setup wall. No Cheese Rush in Capture the Cheese.
- **Capture the Cheese:** a loose wheel goes to the nearest rat, not the first to join.
- A replay of a map you no longer have says so.
- Esc while a match loads no longer freezes it.
- **Free Build:** nothing is protected on the flat build plot, and no banners hang in the air.
- The next player to join doesn't inherit a leaver's printers.
- Gizmo paths stay on for Elbows, Pinwheels and Long Sticky Hands.
- A Cheese Decoy shows the same hits as real cheese under every rule.
- Memory from the last results screen is freed when the next match starts.
- **Results:** a jump still held as the match ends no longer presses Leave. An admin's ending says who
  was ahead. "New map" only shows when it's true.
- **Controls:** key prompts match AZERTY and other keyboards. An update never takes a key you gave to
  something else. Esc leaves Remap all keys. Pad prompts follow your remaps everywhere.
- **Setup Phase:** a saved map's printers and gizmos on the middle line work after GO, and no stripe of
  "dug" ground shows there. The wall refuses clotheslines (they fell with it).
- **Anti-cheat:** a hang in mid-air is no longer taken for flying. The wall coming down can't stall the server.
- Flash Freeze switched on late still warns first. Wind-ups don't get stuck on ladders.
- Saved puddles don't creep further after every load.
- **Capture the Cheese:** one announcement per capture, not two.
- A failed join names the port you typed.
- **Heard again:** the vault bell across the map, the Paper Shredder Blizzard, meteors, the cat.
- Cracks stay on a gizmo you turn, go when you tape it, and swap with the map on F9.
- Someone else's cheese no longer jumps in your face.
- **Menagerie:** a gate with a ladder in it stops machines again. The Scrap Cannon, Bubble Shoes and
  rebuilding use the colony's scrap.
- Dazed rats can't build. The Grapple Gloves don't reach through walls.
- A teammate who digs up your clothesline gets it, instead of losing it.
- New gear is ready at once, even bought with your paws full. One trip home per squish.
- **Bots** no longer hang on a ladder after a glide, wrench a finished sentry for ever, give up on hard
  ground, build towers beside a resting wheel carrier, or leave the pad just as Moon Cheese falls.
- **Menus:** the mouse wheel scrolls past sliders instead of changing them. A stray key no longer
  throws away your Rulez changes. A key held as a menu opens does nothing later. The Workshop fits in
  the Menagerie. The enemy's cannon no longer says Pilot. How to Play names the real Pantograph keys.
- **Dedicated server:** teams start even whoever joins first. Bots an admin paused wake up when
  everyone leaves.
- **Online:** a player moved to the other team stays there next round. Quick flips keep the right
  gizmo in hand. The Chisel costs no stamina when it can't carve. Pings are sent to your team only.
- Cheese and scrap under a Moon Cheese pad no longer grow back with every drop.
- A map gizmo you put back by hand no longer asks to be rebuilt.
- **Free Build:** after F9 the ground no longer shows the last map's holes.
- Mouse Traps, Sticky Traps and Squeakers can't be wasted over a belt or highway any more.
- A jetpack burst cut short is over: no lift-off later. Grabbing a teammate out of a catapult frees them.
- **Online:** glue tells a joined player what got them. Pinwheels take turns for them too.
- Flipping to another block while you hold place goes on placing.
- Learn to Play can't end before its last lesson. Digging up its belt no longer breaks it.
- **Menagerie:** machines don't wait under things they can't reach. The Rhino's charge smashes walls.
  Sentries in the way get clawed; a wrecked one can be broken up after 20 seconds. Sunrise takes
  Clampers off you.
- Rulez times made shorter mid-match count from now. The hints know Moon-Cheese-only games.
- The highlight reel ignores keys for its first moment. A glide isn't a Longest Fall.
- Third person aims at what's in front of you, never at a ladder or team wall behind you.
- **Map gizmos:** a blueprint you can't rebuild no longer stops you digging. Holding dig never pays
  for a rebuild: tap it. A map gate with a gadget in it isn't broken.
- **Playground:** teammates can be bonked. Its fixtures can't be filled in.
- Leaving the Chisel Maestro ends your flight. An empty Scrap Cannon says so.
- **Controller:** an emote picked with the left stick isn't cut short.
- G passes the cheese when you look straight at a teammate, even with a block in reach.
- **Setup Phase:** cannonballs and blasts stop at the wall, at any height.
- A bonk knocks a rat out of a cannon barrel. Detonate says when your TNT is too far away. A Ground Slam sets
  off a Cheese Decoy. A raised shield keeps your cheese from machines.
- **Reduced motion** also stops the loading camera and the hit freeze. A held fuse and Papercraft's
  lava glitter no longer flicker.
- F11 works in the pause menu, its row follows, and no other action can take it.
- A bonk, blast or shot knocks a rider off a clothesline.
- The cat's paw leaves knocked-out rats alone. An eviction doesn't strike twice.
- No map export while the Setup wall is up: the wall was saved for good.
- A stray file in the maps folder no longer eats memory.
- Texts that weren't true are put right (gates, decoys, Moon Cheese in Scrap Race, and more).
- **Online:** a player an admin moves leaves their clotheslines with the old team.
- **Faster:** clotheslines draw 8x quicker, gizmo paths 3x. No more hitch every 10 seconds with
  paths on. Bots look for scrap 13x quicker.
- A falling rat's shadow doesn't hang in the air. Gloves on puts the Wrench away. Gizmos show their
  ghost under water. Paws on a belt, highway or trap sound like it.
- Camera shake at 0% and Reduced motion stop every jolt.
- C closes the Paint Pots and Blueprint. The CLASS tab follows an online switch.
- **Settings:** changing one leaves your zoom and a maximised window alone.
- Tape and cheese speeds are described with the real numbers.
- Two Rulez presets with nearly the same name no longer overwrite each other.
- Clotheslines twang. The Bulldozer sounds like what it breaks. Captures star in the Ant Farm replay.
- Flight, chisel and machine notes name your own buttons.

**Faster**
- On-screen display about half the cost. Machines and rats move cheaper.
- Two memory leaks per match gone.

**Tests:** 20 or so new cases, two two-player checks and a leak check in the full gate. New dev rigs: DEV_GUIDE 1.8.

## Unreleased - Bots wait until you have loaded in (`a3-sauce`, 2026-12-24)

- Bots stand still until your loading screen is gone and you can move. They used to set off a few
  seconds earlier, behind the cover.
- **Online:** they wait for everyone who was there when the match started. Once someone is in, a slow
  loader holds them for at most 15 seconds more. Joining a match already under way stops nobody.
- No `Net.PROTOCOL` change (41): a joining player's movement reports carry one spare flag bit.
- Tests: `bots_wait_for_players` (new, FAST and full); the smoke test checks nobody moves behind the cover.
  The online round test now accepts a round won by a Moon Cheese sent home on gizmos.

## Unreleased - Tutorial Spring step, How to Play's Back button (`a3-sauce`, 2026-12-23)

- **Learn to Play, step 4 (Spring).** The step sent you to put the Spring down right where you bought
  it, and the base refused it ("Bases are protected"). The note now says to walk off the base, and a
  "Spring here" marker shows where. The dig step's tip says a base can't be dug.
- **How to Play.** A long topic pushed the Back button off the bottom of Settings. The text now scrolls
  inside its own pane, in the Esc menu too, and the right stick scrolls it.
- Tests: `help_page_fits` (new, FAST and full); `tutorial` places the Spring for real. Dev:
  `PAUSE=<page>` in `hud_shot`; `menu_shot` takes How to Play.

## Unreleased - Bots lose fewer Moon Cheeses (`a3-sauce`, 2026-12-23)

Fixes for what cost bots cheeses on the hardest maps. Four matches each on Ocean, The Sewer and Garage
Workbench: 51 banked, 46 before. The other 32 maps come out about level (two matches each: 435, 448
before). No wire change (`Net.PROTOCOL` 41).

- **Ladders.** A bot climbs right to the top before it steps off; it used to fall and try again until
  the cheese crumbled.
- **No more standing there thinking.** A team's bots share the ways home from its drop spots and
  work them out from the start of the match.
- **The floor stays put.** Bots no longer dig out the block a Moon Cheese lies on.
- **Scrap by the path.** Short of scrap for a gizmo, a bot picks some it can walk to and takes the
  arena's own way there, not a tunnel.
- Dev: `BW_WHERE=1` in `bot_moon_probe` prints what each bot on the job is doing.
- Test: `bots_reach_moon` covers these.

## Unreleased - Bots get to Moon Cheese in time (`a3-sauce`, 2026-12-23)

Four 4-minute bots-only matches on each of the three weakest maps: Ocean 8 Moon Cheeses banked (0
before), The Sewer 14 (3), Garage Workbench 24 (16). One match on each of 35 maps: 235 (209). No
wire change (`Net.PROTOCOL` 41).

- **Shorter ways there.** A bot that has left the way to a cheese finds a short walk back on to it, or
  another ladder up, instead of going home first. It no longer digs away the stairs it is climbing.
- **Scrap for the kit.** With none close by, a bot short of a gizmo goes for the nearest scrap on the
  map. Belts come before the catapult: a spring and belts get home from more drops.
- **Planned before it lands.** Bots standing by for a drop work out the way home while they wait.
- Dev: `BW_SEED=n` in `bot_moon_probe` plays an arena's match another way.
- Test: `bots_reach_moon` covers all of it.

## Unreleased - Bots bank more Moon Cheese (`a3-sauce`, 2026-12-23)

One 4-minute bots-only match on each of 35 maps: 209 Moon Cheeses banked, 154 before. No wire change
(`Net.PROTOCOL` 41).

- **House works for bots.** They got stuck under the cellar ceiling at the top of the ladder and never
  scored, Moon Cheese or not. They now keep to the middle of a ladder.
- **Bots dive.** In deep water they turned back after two seconds; on Ocean they now fetch the cheese
  on the sea bed (score 4 before, 21 now).
- **They are there for the side drops.** One bot waits at the middle, another at the side drop nearer
  home.
- **Kit first.** A spring, a catapult and belts come before other gear, and a bot missing one buys it
  before taking on a new cheese, instead of throwing it into a pit.
- **Better routes on arenas.** Routes count the real walk home, so The Sewer's street has a way down to
  the base. Bots take an arena's own ladders and stairs to a Moon Cheese well above or below them.
- Test: `bots_reach_moon` (new, FAST and full).

## Unreleased - Bots go for the Moon Cheese (`a3-sauce`, 2026-12-23)

Bots used to ignore Moon Cheese. Now about half of each team's bots go after it. No wire change
(`Net.PROTOCOL` 41).

- **They send it home with gizmos.** A bot walks to the cheese, puts an Angle Spring, a Binder-Clip
  Catapult or a belt where it lies, aimed so the throw heads for its own base, follows it to where it
  lands and does it again until it banks (`BotMoon`, `MoonPath`). Hops are planned with the same
  paths the rainbow chalk draws.
- **Same rules as players.** Gizmos are bought in the Workshop with scrap (the team pool helps, never
  below 30) and placed within a player's reach. What they build stays up, so the next drop can ride
  the same line; a bot on its last spring digs it up and brings it along.
- **They fight over the middle.** Shortly before a drop a bot waits there, and digs out a spring of
  the other team's lying under the landing spot. The rest of the team mines and fetches as before.
- Lower bot skill makes them slower to build. Bots no longer dig through their own team's gizmos.
- The chalk's cheese landing dot (`GizmoArcs`) was a sixth of a block short, which could put it in
  the wrong cell; it now lands where the cheese does.
- Tests: `moon_path`, `bots_send_moon_home`, `bots_moon_jobs` (new, FAST and full); the bot soak now
  plays with Moon Cheese on. Rig: `tests/dev/bot_moon_probe.tscn`.

## Unreleased - New player pack (`a3-sauce`, 2026-12-22)

From the review "BurrowWars: new player walkthrough and improvements" (a Claude Doc); the developer
picked the "New player pack". Menus, HUD and the tutorial only: no wire change (`Net.PROTOCOL` 41).

- **Learn to Play leads the home page for a new player.** Until the tutorial is finished or a real
  match has been played (`MainMenu.first_launch`), Learn to Play is the big yellow, focused button
  with the "New here?" line over it; afterwards the order is as before. The Game Setup button is now
  "Play vs Bots" (`MainMenu.PLAY_BOTS`), since it opens every mode, not only the two races.
- **"Play your first match" after Learn to Play.** The tutorial's Results screen leads with it
  (`ResultsScreen.FIRST_MATCH`, signal `first_match` through `Hud` and `GameSession` to `Main`):
  a standard-rules Cheese Race on Starter Island, 2 vs 2 against Relaxed bots, first to 5, in the
  last class picked (`MainMenu.first_match_settings`). The player's saved setup and Rulez are left
  alone. Main menu and Learn to Play again stay as the other buttons; the closing line names it.
- **The tutorial's shop step can't strand you.** In Learn to Play the Workshop's Recommended strip
  starts with the Spring the step asks for (`Hud.recommended`), and if the scrap went on something
  else the guide tops it back up to the Spring's price (`TutorialGuide.poll`, "shop").
- **Which team is yours.** A small yellow YOU tab hangs under your team's score chip (`Hud._you_tag`),
  and the opening notes add "You're on the Blue team, playing Digger. Bank cheese at your Home
  marker." (`Hud.you_line`; team games only).
- **Starter goals stay on screen.** In a new player's first matches the three starter goals sit on
  the sticky note as a checklist (`Career.starter_note`, `Career.starter_live`) and tick the moment
  one is done, with a hand note and a chime (`Hud._sync_starter`). They no longer flash once at the
  start. On the Results screen the progress has its own line (`Match.starter_note`) instead of
  reading "Unlocked: Starter goals ...".
- **The raid card no longer sticks.** When a defender steps into their base mid-raid, the raider's
  card says the vault is locked (with how far the raid got) instead of a frozen
  "Raiding the vault... 40%" (`Match.vault_contested`, used by the raid itself and the card).
- Tests: `new_player_pack` (new, FAST and full); `tutorial` (the Results screen's first button) and
  the controller walk (`tests/pad_runner.gd`: the home page's first button) updated.

## Unreleased - Learn to Play: one Home icon, note under the menu (`a3-sauce`, 2026-12-21)

- The tutorial's Workshop and bank-it steps no longer add their own Home marker next to the one the
  HUD always draws, so the base has a single icon.
- The Learn to Play sticky note lies under the Esc menu instead of on top of it.

## Unreleased - Every floor its own pitter-patter (`a3-sauce`, 2026-12-21)

From the playtest notes: paw pats now come in eight kinds instead of two (soft / hard): a crumbly
pat on dirt, a swish on grass and leaves, a claw click on stone and brick, a hollow knock on wood
and ladders, a tinny clink on scrap, springs and machines, a glassy tink on ice, glow crystal and
glass, a papery tap on card (bases, colour blocks, paper gizmos, and any new block) and a squelch
on cheese, mushroom caps and glue. `Footsteps.surface(id)`, `step_<surface>_1..3` from
`tools/make_sfx.py`, a loudness trim per surface. Sound only, no wire change.

## Unreleased - No freeze as the loading screen lifts (`a3-sauce`, 2026-12-21)

Playtest note: "a brief freeze occurs when initially loading into the map" (Standard Burrow, Cheese
Race, Garage Workbench). No wire change.

- **The player's first look is drawn under the cover.** The main view drew no 3D while the
  diorama showed, so its first frames (the paws, the rats up close, the near ground) came right as
  the cover lifted. Now `LoadingScreen.wake_game_view()` turns it back on for the settle once the
  match is ready; it is off again for the fly down, and the diorama stops drawing once the player's
  view is back. Measured (`tests/dev/handover_lag`, software GL): the hand-over frame was twice its
  neighbours, now level with them.
- **The shader warm-up is actually drawn.** It adds one model a frame in front of the player's
  camera, but the diorama went live (and the player's view stopped drawing) after 8 frames, so
  most of its 38 steps were never drawn and compiled mid-match instead. The cover now stays on its
  picture until the warm-up is done (`LoadingScreen.held`, at most 20 s).
- Dev: `tests/dev/handover_lag.tscn`, every frame from the start of a load to after the lift, by phase.

## 2.5.0 playtest build (`a3-sauce`, 2026-12-20)

`main` plus the six branches below, merged into one for a playtest: the tech-audit look pass,
the Digger shaft fix, Ant Farm replays and the highlight reel, map gizmos and eight arenas,
tutorial and HUD notes, and Steam friends. `Net.PROTOCOL` 40 (the replay log and the map-gizmo
snapshot each bumped 38 to 39 on their own branch). Version 2.5.0, so 2.4.x builds show "Needs
version" instead of joining.
- Test fix: the hosted-lobby net test skips the highlight reel before pressing W to cheer (the
  reel, from the replay branch, takes the keys until one skips it; the test predated it).

## Unreleased - Workshop Consumables tab and pocket / Workshop UI pass (`a3-sauce`, 2026-12-21)

From the playtest notes:
- **Consumables tab.** TNT, Mobile TNT, Impulse Grenades, the Grape Jam Jar, White-Out and the
  Wind-up Decoy moved out of the Workshop's Gizmos tab into a new Consumables tab (TNT icon).
  They still ride in pocket 4 (the badge still says "-> [4] Gizmos") and now sit together at
  the end of its Q / E flip order. One list: `PlayerController.CONSUMABLES`.
- **Workshop.** The All page is split into labelled sections (Blocks, Gizmos, Consumables, Gear...)
  in chip order. Cards you can't buy right now grey their icon, with the price in red when
  you're short of scrap. Chips shrink a size when Free Build shows eight.
- **Pockets.** The hand label leads with your place in the pocket ("2/5  SPRING IN HAND"), so
  you can see how far Q / E goes. Manage Pockets gets a Consumables chip and row, and each
  section names its pocket key ("4  Gizmos", "4  Consumables").
- Tests: `workshop_categories` covers the new tab; the smoke test's hand-label checks allow the counter.

## Unreleased - Collectible, paintable glow crystals (`a3-sauce`, 2026-12-21)

From the playtest notes. **`Net.PROTOCOL` 41** (new block ids).
- Every glow crystal is now **white**: on the map, when you dig one, and from the Workshop.
- Digging a crystal (any colour) puts a white **Glow Crystal** in your Blocks pocket (3), a new
  building material (`"crystal"`), and it goes in the team stash like the others.
- The Workshop's Blocks chip sells **Glow Crystal x2** for 4 scrap.
- The **Colour Brush** dyes a placed crystal: 11 colours (cyan, red, orange, yellow, lime, green,
  sky, blue, purple, pink, magenta), the nearest hue to the brush colour; greys, black and white
  paint make it white again. It stays a crystal (same toughness, still glows).
- Crystal lights and halos shine in each crystal's own colour.
- New pixel icon `assets/icons/crystal.png` (also in `tools/make_icons.py`). Test `crystal_glow_blocks`.

## Unreleased - A simpler Video settings tab (`a3-sauce`, 2026-12-21)

From the playtest notes ("the Video tab is too convoluted and cluttered"): the same settings,
regrouped into four small cards: **Display** (window, V-Sync, frame rate limit), **Graphics**
(quality preset, 3D resolution, diorama blur), **Camera & comfort** (field of view, camera shake,
reduced motion) and **On-screen help** (quick tips, gizmo paths). Each has a short name with a
one-line hint under it instead of a sentence-long label. The performance readout, frame recording
and frame-log folder fold away under a **Troubleshooting** button (with the live fps line). Same
page in the Esc menu. No setting or default changed. Unit check added to
`display_and_audio_settings`.
## Unreleased - Rainbow chalk gizmo trails in the Ant Farm replay (`a3-sauce`, 2026-12-21)

From the playtest notes: wherever a gizmo moved a cheese (any Cheese Express run: springs, belts,
fans, zip-lines, cannons, grenades), the Ant Farm replay now draws a rainbow chalk trail behind it
as it travels, red where the first gizmo took it and violet where it ended, with the cheese on the
front. The chalk stays for the rest of the replay, settling paler after 8 s, and shows in the
highlight reel's clips too. The log gains an optional `cx` stream (older replays still open, with
no trails); no protocol change. Test `replay_cheese_trails`; rig shot `replay_chalk`.

## Unreleased - Song picker, Loop and Shuffle (`a3-sauce`, 2026-12-21)

From the playtest notes. Settings only, no wire change (`Net.PROTOCOL` stays 40).

- **Sound settings: pick a song.** "Let the game choose" (as before: the title theme in menus,
  the match playlist, Menagerie day and night music) or any of the five songs, which starts at
  once and plays first everywhere, followed by the others.
- **Loop**: the song that's playing repeats when it ends (Next song still skips).
- **Shuffle**: the next song is picked at random, never the same one twice in a row.
- All three are saved with the other settings (`music_song`, `music_loop`, `music_shuffle`).
  Test: `music_pick_loop_shuffle`.

## Unreleased - The Tinker Wrench shows in every mode (`a3-sauce`, 2026-12-21)

From the playtest notes: every rat already carried the Tinker Wrench in its Tools pocket, but
the wrench model only appeared in the paw (first person) and beside the rat (third person) in the
Menagerie, so elsewhere it looked like an empty hand. Now it shows whenever it is in hand, in
every mode, since it turns placed gizmos everywhere. The Pump Gun still shows only in the
Menagerie. The How to Play text says the Wrench is in every mode.

## Unreleased - Menu highlights colour-coded by action (`a3-sauce`, 2026-12-21)

From the playtest notes: the ring round a hovered or focused button now says what it does.
Yellow: switches something on this screen (tabs, toggles, picks, sliders). Blue: goes on into
another screen (Cheese Race, Play Online, Free Build, Start digging!, Rulez, Host..., Join,
Spectate, Manage Pockets...). Red: goes back out (Back, Close, Cancel, Done, Resume, Main menu,
Quit). Mouse hover shows the same ring as controller focus. New `UiHighlight` autoload draws it;
`UiKit.deeper` / `UiKit.back` tag a button. Unit test `highlight_colours`.
## Unreleased - Change class mid-match (`a3-sauce`, 2026-12-21)

From the playtest notes ("once you're in game there's no option to switch class"). Switching
existed, but only as the Workshop's third tab, base-only, and the cards' Become buttons sat below
long blurbs, off the bottom of the card.

- **Esc > Change class** opens the CLASS tab from anywhere in a match (not Free Build or the lobby).
- **Away from base the pick is queued** and takes over the next time you're home (walk in, or
  Esc > Respawn at base). The new class's face sits on the ID card's portrait corner until then;
  picking your own class again cancels it. At base it's immediate as before (15 s cooldown).
- **The class cards' buttons moved under the class name**, so they're always on screen. Buttons read
  Become / Switch at base / Picked / Keep this class.
- The Esc menu's action row wraps onto a second line when a match has many buttons.
- Wire: one additive private rat key (`ncl`); `Net.PROTOCOL` stays 40. Test `class_switch_queued`;
  the pad test's away-from-base tab count updated (CLASS no longer dims).

## Unreleased - Play Online buttons and a fuller Free Build setup (`a3-sauce`, 2026-12-21)

From the playtest notes ("no back button / no host option on Play Online", "host free builds",
"more options in the initial free build setup"). No wire change: `Net.PROTOCOL` stays 40 (the new
keys ride in the settings the welcome already sends whole; a 2.5.0 client joining a low-gravity
Free Build would predict normal gravity).

- **Play Online's Back, Host Game and Host Free Build buttons are on screen again.** They were in
  the page but pushed below the board's bottom edge once the class kit line was added. Team and
  class now share one row and the server list is a little shorter, so the buttons show at 720p.
  "Host a Race..." is now "Host Game..." (it sets up every mode).
- **Free Build setup has more options**, on the solo page and the hosted one: a **Flat build plot**
  under Map (level grass over dirt and stone, nothing else), a **Seed** box, **Sky** Day / Night,
  **Gravity** Low / Normal / Heavy and **Start flying**. The choices are remembered. Hosting adds
  the **Port** box (and the Steam friends tick on a Steam build); it was fixed at 24565 before.
- Test `online_and_free_build_setup`; `tests/dev/menu_shot.tscn` also shoots the hosted Free Build page.

## Unreleased - First-person spectate (`a3-sauce`, 2026-12-21)

From the playtest notes ("In the spectate menu add a first person mode"). Presentation only, no
wire change: `Net.PROTOCOL` stays 40.
- **Pause > Spectate** now opens a Spectate card: Over the shoulder, First person, Free camera
  (greyed out online without admin rights, with the reason) and Back to your rat. It used to
  jump straight into follow.
- **First person**: the camera looks out of the watched rat's eyes, facing where it faces, its
  sprite hidden. The mouse / right stick turns the head a little way and it drifts back when you
  let go. Clicks (RB / LB) pick the next rat; **V** (R3) swaps shoulder and first person, also
  while knocked out in the Menagerie. F6 now cycles follow > first person > free camera.
- The spectator tag reads `EYES OF <name>` in first person; the admin panel's Camera card has a
  First person button. Tests: `spectate_first_person` (fast list), more `spectator_cam` checks,
  a smoke step for the card; `tests/dev/admin_shot.tscn` also shoots the card and the eyes view.

## Unreleased - Sprint key: toggle or hold (`a3-sauce`, 2026-12-21)

From the playtest notes: Settings > Controls has a new "Sprint key (Caps Lock)" choice, saved
with the other settings. Toggle (the default, as before): a press turns sprint on / off. Hold:
sprint only while the key is held down. L3 on a controller still toggles (holding it drops
cheese). The key stays rebindable in Settings > Keys. Unit test added to the sprint checks.

## Unreleased - Moon Cheese landing icon (`a3-sauce`, 2026-12-21)

From playtest notes: "Moon Cheese: display a small icon on the ground indicating where it will drop."
View only; no wire change (`Net.PROTOCOL` stays 40).

- **A flat moon icon lies on the ground where a Moon Cheese will land**: the same paper token as its
  through-wall marker (full moon for the centre, crescent for a side), inside the golden ring during
  the warning, and under the cheese all the way down (it grows steadily as the cheese nears; never
  pulses). The ring now holds until the cheese lands instead of vanishing mid-fall. It also shows for
  a re-drop after the cheese is knocked off the map, and hides once it lands or flies in a sprung arc.
- `MoonCheese.ground_below`; test `moon_drop_marker`; `tests/dev/moon_shot` adds a mid-fall shot.


## Unreleased - A starting kit for every class (`a3-sauce`, 2026-12-21)

From the review "BurrowWars: class starting kits and next improvements" (a Claude Doc); the developer
picked the four kits plus the class card. No wire change: `Net.PROTOCOL` stays 40 (the server hands
kits out; a 2.5.0 client only draws its own copy of the table on the class card).

- **Every class starts with its own kit**, no item in two kits (`ClassDefs.CLASSES[*]["kit"]`):
  - **Digger (tunnel kit):** 8 Highways, 4 Ladders, 4 Pitfalls. Was nothing.
  - **Scout (recon kit):** 2 Grape Jam Jars, 1 Angle Spring, 1 Squeaker Pad. Was nothing.
  - **Builder (logistics kit):** 8 Team Blocks, 2 Team Gates, 3 Conveyors, 2 Paper-Towel Elbows,
    4 Reinforcing Tape. Was 6 ladders, 1 spring, 4 gates, 6 team blocks, 3 conveyors.
  - **Saboteur (trickster kit):** 2 TNT, 2 Mouse Traps, 2 Impulse Grenades, 1 Cheese Decoy. Was
    3 TNT, 2 traps, 2 Mobile TNT (its free Mobile TNT ability already throws sticks).
  - Each is worth 25 to 33 scrap at its class's prices (`ClassDefs.kit_worth`). The blurbs and the
    Learn to Play help text say what each class starts with.
- **One kit a match is now the spawn kit.** `Rat.kit_taken` is unchanged, but with every class holding
  a kit, switching class mid-match brings no second kit (a Digger or Scout who turned Builder used to
  get the Builder's). Class Roulette still gives none.
- **Taking a bot's seat brings your own kit.** A player who joins into a bot's seat as another class
  now gets their class's kit in place of the bot's unused one (`Rat.take_seat_as`, from
  `NetServer`); before, a Digger joining a Builder bot's seat kept its gates and team blocks.
- **The class card shows the kit.** Workshop > Class cards add "Starts with" and the kit as icons
  with counts (hover for the name); Game Setup shows the picked class's kit under its blurb
  (`Icons.kit_strip`, drawn from the kit table).
- Tests: new `class_kits_distinct` (FAST); `class_permissions` (with the bot-seat swap),
  `class_abilities`, `workshop_rules`, `team_block_and_builder`, `dynamite_physics`,
  `ladder_stack_and_floor_gadgets`, `ladder_spring_conveyor_gate`, `building_ease`, the smoke test
  and the net client test (kit arrives; a gadget from it goes inside a bought gate) updated. `docs/BALANCE.md` and `docs/GAME_DESIGN.md` regenerated
  and updated.

## Unreleased - Building made easier (`a3-sauce`, 2026-12-21)

From the review "BurrowWars: making building easier" (a Claude Doc), all greenlit; the developer then
kept the bright-edge rule for which way a gizmo faces and asked for the wrench to turn gizmos instead.
No wire change: `Net.PROTOCOL` stays 40 (the turn rides `try_use_equipped`). A 2.5.0 player can still
join; their ghost may show red in the ring beside a base where the host now lets a belt go.

- **The Tinker Wrench turns placed gizmos.** Every rat now carries the wrench (it was the Menagerie's
  alone; `Match.spawn_rat`, kept when a caught Scout drops its kit), in the Tools pocket after Bonk.
  Right click on a belt, Angle Spring, Elbow, Pinwheel, catapult, fan, grabber or hand turns it a
  quarter, clockwise from above; a fan blowing up tips over (`Match.turn_gizmo`, `turned_block`,
  `gizmo_way`). Your team's or nobody's, within dig reach, at dig pace; it keeps whose it is, its tape,
  its Abandoned mark and its jam. A belt turned into a line gets the THWIP. In the Menagerie, right
  click away from a gizmo still repairs and upgrades sentries, and a held right click never spins a
  gizmo. The card says "Turn it a quarter".
- **The paths of the gizmos round you show while you build.** With a moving gizmo in hand the placed
  gizmos' chalk shows as if Show gizmo paths were on, and stays `BUILD_LINGER` (3 s) after you put it
  away, so flipping items doesn't flicker (`GizmoArcView.building`, `showing()`).
- **The card says why a red ghost can't go, before the click**: "Bases are protected", "Too far", "A
  rat is in the way", "needs a floor", "No room behind it to drop cheese"... (`PlayerController.gizmo_why`,
  the one answer for the red tint and the card). Out of a gizmo away from base it says "buy more at your
  base", not to press B.
- **Left click on a placed gizmo hits it, with a moving gizmo in hand** (it used to pin a ghost there).
  Your own team's comes back to you in a hit or two, so a wrong belt is one click to undo; open floor
  still pins (`aims_gizmo`). The card says "Take it back".
- **Hold place with a Conveyor to lay a line.** Every `HOLD_BELT_EVERY` (0.15 s) a belt goes wherever
  the crosshair is on open floor; the whole line runs the way the first belt of the hold does (the
  floor's bright edge stays on it while held: `_lay_dir`), so sweeping the view along the ground lays a
  straight line; cells it has done and belts already there are skipped without a word (`_lay_belt`).
  Each belt is still one ordinary server placement.
- **A belt, Elbow or Pinwheel may lie in the ring beside a base.** The cell touching a base was
  protected for everything, so a line had to end two cells out and its cheese had about a quarter of a
  block to spare getting in. Flat strips wall nothing, so they may now go right up to the edge
  (`Match.can_place_at`: `in_any_base` margin 0 for strips); blocks and every other gizmo still may not.
- **The whole contraption is traced.** `GizmoArcs.chain` follows a cheese out of the gizmo in hand (or
  the pinned ghost) on through every gizmo it lands or rolls onto, up to `CHAIN_HOPS` (6), rolling off
  belts the way cheese does, and says whose base it reaches. The hover preview draws it in gold once the
  aim rests `CHAIN_WAIT` (0.2 s); the pinned ghost draws it at once, and its ghost cheese now runs the
  whole way (the loop gets longer in step with the run, not faster: `_pin_secs`). The card adds "this line gets
  cheese home!". Removes the known issue that paths past the next launcher weren't shown, for the gizmo
  you're placing.
- **Learn to Play teaches fixing a belt.** A belt laid the wrong way under the Moon Cheese is no longer
  turned at once: the note says to turn it with the Tinker Wrench (or hit it to take it back and lay it
  again), and after about 20 s (`WRONG_POLLS`) it is turned for you; the Moon Cheese lands back on the
  spot once the belt is put right. The step's first note says to aim at the side of the square nearest
  home. Folded into the existing belt step, so saved progress ("step n of 10") is unchanged. Test
  `tutorial` updated.
- **The Builder starts with three belts** (kit `conveyor: 3`), so the building class can start a
  contraption from the first minute. Its blurb says so.
- Test `building_ease` (FAST) covers the take-back click, the red-ghost reason, hold-to-lay, the
  paths while building, the base ring, the chain trace (a one-block gap, into the base) and a belt
  line banking its cheese, the wrench turn, and the Builder's kit. `setup_phase`, `smart_pockets` and
  `sandbox_free_build` now expect everyone's wrench.

## Unreleased - Audit fixes 1 to 5 (`a3-sauce`, 2026-12-20)

From the Phase 1 audit (feel, class identity, readability). No wire change: `Net.PROTOCOL` stays 40.

- **A belt can feed a Binder-Clip Catapult.** Cheese rolling into a catapult's side steps up onto it, as
  onto a spring, and the jaws catch it (`Match._onto_spring`); it used to stick against the side while
  the belt kept pushing. Test `belt_feeds_catapult`.
- **Whose trap or gate it is reads at a glance.** Mouse Traps, Squeakers, Sticky Traps and Stash trim
  are tinted hard toward their team colour as a whole, not only a tape strip
  (`GizmoModels.TEAM_TINT` 0.45). Team gates' wrap is more opaque (`ChunkMesher.GATE_WRAP_ALPHA`
  0.62, was 0.42) and their tape band is the team colour (`gate_tape`). Looks only.
- **One starter kit per match.** Only the first class with a kit hands it over (`Rat.kit_taken`), so
  switching Builder, then Saboteur no longer stacks every kit (about 89 scrap of gadgets at list price).
- **Springs feel right online.** A player's own spring kick fires the step their rat lands
  (`Match.own_motion`, `PlayerController._on_own_motion`); it used to hang on the server's echo, which
  arrives when the rat is already blocks past the spring, so only the host felt it. Test
  `launch_kick_on_replica`.
- **Every class ability has its own sound** (`MatchView.ABILITY_CUES`): Super Dig crunches, Sniff
  squeaks, Beacon thocks, Patch thumps, Detonate ticks, Free Mobile TNT sizzles. A class change still
  chimes. Test `ability_cues`.
- **Cheese coasts off floor gizmos.** Off a belt's end, an Elbow, a Pinwheel or a zip-line's stopper it
  rolls on about 1.3 blocks at belt speed (`Config.CHEESE_COAST_GRIP` 3.5, `Pickup.coast`), so it crosses
  a one-block gap onto the next gizmo, and the Elbow keeps its promise that corners cost no momentum.
  Thrown and sprung cheese still stops where it lands. The Elbow and Pinwheel chalk stubs show the
  coast (`GizmoArcs.exit_reach`). Test `gizmo_exit_coast`; three tests that expected a dead stop at a
  belt's end now expect the coast.
- **Abandoned Gizmos lines miss two conveyors, not one.** With the coast, a one-block gap filled
  itself, so the three belt recipes that had one now have a two-block gap (`AbandonedGizmos.RECIPES`).
  Seeded layouts with that modifier differ slightly.

## Unreleased - Papercraft air and flowers, from the tech audit (branch `claude/project-thread-7l7gnx`, 2026-12-20)

Looks only, your own screen: nothing here changes a rat, the match or what is sent online.
The audit itself, with the ranked suggestions still to do, is `docs/TECH_AUDIT.md`.

- **Flowers and grass tufts sway and get brushed aside.** The felt flowers and paper tufts nod in
  a breeze that moves on the stepped 12 fps clock, and bend away as a rat runs through them
  (`paper_flower.gdshader`, `PaperProps.sway_material` / `pushers_for`). Same draw calls as
  before; Potato has no flowers.
- **Paper motes.** Tiny flecks of cream paper, kraft and card drift and tumble in the air round
  the camera and catch the sun (`PaperMotes`, `paper_motes.gdshader`): one draw call, no work a
  frame. 96 on Papercraft, 72 on Lite and Smooth, none on Potato. Reduced motion hides them, and
  so does the new `motes` visual switch (Shift+F3).
- **Comic bursts and TNT smoke come from small pools** (`MatchView.COMIC_POOL` 8,
  `SMOKE_POOL` 6), so a TNT chain no longer makes and frees a sprite and an emitter per blast.
- **Inked cut edges on Lite, Smooth and Potato terrain.** A thin warm-dark line where a block's
  face meets open air beside it, never between flush blocks, so hills and steps read as cut card
  at any distance (`terrain_lite` / `terrain_smooth` `ink_edge`, `Graphics.INK`). The
  `terrain_grid` visual switch turns it off.
- **Warmer shade.** Shade leans warm lavender instead of cool (ambient 0.76, 0.70, 0.84) and the
  sun shadow is a little softer (`Graphics.SHADOW_OPACITY` 0.8, was 0.86), so a shadow on a
  team-blue floor no longer reads as near-black navy.
- **Rat cards breathe.** A slow 1.8% swell about the card's bottom edge, each rat on its own
  phase, like a paper puppet (`rat_rim.gdshader` `breathe`, `RatSprite.BREATHE`). None with
  Reduced motion.
- **Paw pats.** Rats walking and running make tiny footsteps: a soft papery pat on grass, felt
  and dirt, a dry tap on stone, wood and the bases (`Footsteps`, `step_soft_1..3`,
  `step_hard_1..3`). Your own rat and the two nearest others within 12 blocks; quiet.
- **Buttons click.** Every button pressed, in the menus and the HUD, clicks like a flicked index
  card (`ui_click`, hooked in `Sfx`); the menus were silent.
- **Rats lean into a run.** Running across your screen, a rat's card leans the way it is going,
  and wobbles back upright when it stops, like a paper puppet on a stick (`RatSprite.lean_for`,
  rat_rim `lean`). None with Reduced motion.
- **Machines, tools and pickups get the warm colour lift** the terrain already had
  (`saturation` 1.12 in `paper_card`, `card_lite`, `card_smooth`).
- **Out of puff.** Pressing dash or double jump with too little stamina used to do nothing at
  all. Now the stamina bar pops up with a short side-to-side shake (no shake with Reduced motion)
  and your rat gives a small huff (`stamina_empty`), at most once every 0.35 s. Looks and sound
  only: `Rat.winded_tries` counts the presses and changes nothing else.
- **Cheese lands with a plop.** Loose cheese that falls at least 0.4 blocks (knocked out of
  someone's paws, thrown, dropped) lands with a soft rubbery PLOP and a squash that bounces back
  round (`CheeseLanding`, `cheese_drop`). Judged from positions, so clients get it too; no squash
  with Reduced motion.
- **A bell starts the match.** As the loading cover lifts on a real match (not the lobby
  playground, Free Build or the tutorial), one desk-bell ding says go
  (`GameSession.start_bell_wanted`).
- **An ambience bed.** A soft breeze with the odd paper-leaf rustle in the open, and a low
  hollow tone with slow echoing drips underground, crossfaded over a block or four of depth
  (`Ambience`, `amb_surface` / `amb_cave`, 8 s seamless loops). Very quiet: -24 / -22 dB on the
  SFX bus.
- Test: `papercraft_air_and_flowers` (in the FAST list).
## Unreleased - Bots drop down one-block shafts (branch `claude/project-thread-1j2uh8`, 2026-12-20)

- A bot heading straight down (to cheese at the bottom of a shaft) that stopped a little
  off-centre counted as "over it" (within 0.45 of a block) but its body (radius 0.3) still rested
  on the edge of the next block, so it never dropped in and waited for the stuck respawn,
  leaving its cheese behind. It now drifts over the middle of the shaft and falls
  (`BotBrain._centre_on`). This was the Starter Island Digger stall the bot soak printed as
  `slow` (26.6 s at (82, 27, 117)); the soak now prints no `slow` line on any map. Test
  `bot_drops_into_shaft`.
## Unreleased - Ant Farm replays and the highlight reel (branch `claude/project-thread-b0vt3a`, 2026-12-20)

- **Every match is recorded** (events, not video) by the new `MatchRecorder` autoload: block
  edits with who made them, rat positions at 5 Hz, bonks, deaths, stat tallies, scores, the
  setup wall dropping, gear and ability use. Solo and the host record; a dedicated server
  records and sends the finished log to every player once at the end. Nothing extra is sent
  during play. The last 20 are kept in `user://replays/`.
- **Ant Farm replay:** the whole burrow side-on like an ant farm, tunnels tinted by the team
  that dug them, rats as name-tagged paper markers. Play / pause, 1x / 4x / 16x, scrub bar,
  Timelapse (the match in 30 s). From the results screen ("Ant Farm replay") and
  Achievements > Ant Farm Replays. Keyboard, mouse and controller (X, Y, LB / RB, B).
- **Highlight reel** on the results screen, skippable with any button, about 40 s: Cheese
  Express Champion, Exterminator, Bonk King, Master Digger, two or three funny awards (Longest
  Fall, Most Bonked, Butterpaws, Frequent Returner), the Pivotal Moment, then a timelapse of the
  wrecked burrow. Cardboard title cards stamp down with paper confetti; `reel_stamp.wav` /
  `reel_confetti.wav` play if added to `assets/sfx/`.
- New tallies: Cheese Express bonus scrap (`express`) and damage dealt to machines (`mob_dmg`).
- Measured (headless, 15-minute bot matches): 123 KB for 4v4, 475 KB for 16v16; recording costs
  0.0025 ms a tick (4v4) to 0.0073 ms (16v16). Details: `docs/REPLAY.md`.
- `Net.PROTOCOL` 39 (the replay log message). Debug builds: "Fake 10-min match (debug)" on the
  Replays page. Six new unit tests; the multiplayer steps check the log arrives.
## Unreleased - Map gizmos and eight gizmo-first arenas (branch `claude/project-thread-lxg3xm`, 2026-12-20)

- **Map gizmos** (`MapGizmos`): arenas can come with gizmos already built, owned by Blue, Red or
  nobody. Neutral ones wear hazard-yellow / brass tape and anyone can use or sabotage them; a
  neutral Crane or Bulldozer is claimed by whoever takes the controls, and can't be carried off.
- **Gizmo Anchors**: a destroyed map gizmo leaves a chalk-ghost blueprint. Bonk it to rebuild it
  for half its Workshop price (free with the Tinker Wrench); neutral ones rebuild themselves after
  50 s, so an arena keeps its hook all match.
- **Sabotage levers** beside some map belts and teleporters: one bonk reverses the belts or
  scrambles the teleporters for 8 s, then the lever rests 6 s.
- **Eight new arenas**: Checkout Lanes, The Laundromat, The Mailroom, Garage Workbench, The
  Science Lab, The Toy Train Table, The Bowling Alley and The Attic Craft Table, each built round
  its gizmos (details in `docs/ARENAS.md`).
- **Gizmo Spotlight** in Game Setup > Map: each arena's two signature gizmos as icons and a label.
- New tunables in `docs/balance.csv` ("Map gizmos"). `Net.PROTOCOL` 39. Tests
  `map_gizmo_anchors_and_levers`, `map_gizmo_arenas`, `gizmo_spotlight_tags`.
## Unreleased - Tutorial and HUD notes, fixed HUD places (branch `claude/project-thread-s6d5k8`, 2026-12-19)

Audit packages 4 and 5 from `docs/EXTENSIVE_CODE_REVIEW.md` (UI-02, 03, 05, 06, 07, 08, 12, 15).

- **Learn to Play:** its last line is on the Results screen, and the button it names (Main menu)
  is the first one there; Learn to Play again replays the same map. The step reached is saved
  and picked up next time (the menu button says which step). The Workshop step marks the base;
  the pocket step mentions Favorites when the Spring was starred there; a cheese dropped on the
  way home is marked where it fell, not at the empty hole; after 40 s on a step a tip is added;
  the keys are re-written when the device changes.
- **Sticky note:** no line is pushed off before 1.5 s (a fifth waits), repeats count up, the
  opening mode line stays longest, and lines posted under the pause menu are still there after.
- **Hidden under menus:** setup banner, countdown, lobby banner, glide hint, hit tear, hand note.
  The hand note no longer sits on the Setup banner.
- **Bottom HUD keeps its places:** the Menagerie respawn shield sits over the portrait, the
  Maestro's six cheese shrink to fit, "Clamped x2!" replaces the over-long knocks line, and the
  corner panels no longer jump up mid-match (`_fit_side_panels` removed; their place depends on
  the window size only). No label under 12 px (HUD chit, Results ribbon, Rulez chip). Dead HUD
  members removed. Tests `sticky_note_lines`, `hud_fixed_places`, more in `tutorial`; smoke
  checks at a Menagerie respawn and in Free Build. No protocol change.
## Unreleased - Steam friends: host and invite (branch `feat/steam-friends`, 2026-12-17)

- **A Steam build hosts for Steam friends.** The host page has a **Steam friends** tick (on by
  default there): the game goes out over Steam's relay with no port to forward, behind a
  friends-only lobby. **Pause > Invite friends** lists your Steam friends with Invite buttons and
  opens Steam's own invite window when the overlay is on. Accepting an invite, pressing Join Game
  on a friend, or launching from an invite joins that game; a game on another version is refused
  before connecting.
- New autoload `SteamLink` (`scripts/net/steam_link.gd`), `Net.Transport.STEAM`,
  `Net.join_steam()`, `SteamFriendsPanel`, `Config.STEAM_APP_ID` (480, Valve's test app, until
  the game has its own) and the `host_steam` setting. Test `steam_friends` drives it through a
  stand-in (`tests/fake_steam.gd`).
- **GodotSteam 4.24 is now in the repository** (`addons/godotsteam/`, Windows, Linux and macOS
  64-bit; 2026-12-19), so desktop builds carry Steam. Web builds leave it out. Its MIT licence is
  shown in Credits on desktop builds. `steam_friends` now also checks the bundled add-on has every
  call, signal and argument list SteamLink uses.
- **Not yet run with a live Steam client.** Without Steam running the game behaves exactly as
  before. Setup and the manual two-account test list are in `docs/MULTIPLAYER.md` ("Steam builds").
- Without the add-on nothing changes on the wire: `Net.PROTOCOL` is unchanged (38 since main 2.4.1).

## Unreleased - Cheese stops where it lands (branch `feat/cheese-no-slide`, 2026-12-19)

- Loose cheese of every kind (plain and Moon) no longer slides on ordinary ground: thrown, off
  a spring or an Angle Spring, kicked by a Wall Spring or rolling off a belt's end, it stops
  where it lands. On ice it still glides. Scrap keeps its short slide. Test `cheese_no_slide`.

## Unreleased - Shader lint and bot soak in the gate (branch `exp/ci-stress-test`, 2026-12-19)

- **Shader and scene linter**, `tools/lint_shaders.py`, the first step of `tools/check.sh` (both
  tiers): Godot 3 `SCREEN_TEXTURE` / `DEPTH_TEXTURE`, a depth texture in a canvas shader,
  `discard` in an opaque spatial shader, colour uniforms with no `: source_color`, compute
  shaders. The 17 colour uniforms already in the project are listed in
  `tools/shader_lint_baseline.txt` and do not fail; a new one does.
- **Bot soak**, `tests/bot_soak.tscn`, in both tiers: bots play three maps with no pictures; a bot
  stuck for good, off the map, or a team that goes nowhere fails the gate.
- Found by the soak: on Starter Island a Digger bot waits 26.6 s at block (82, 27, 117) before
  it gets clear (the "badly stuck bot respawns" case in `docs/KNOWN_ISSUES.md`). Printed as
  `slow`; not fixed here.

## Unreleased - Gizmo and combat juice pass (branch `exp/gizmo-juice-pass`, 2026-12-19)

Looks only, your own screen: nothing here changes a rat, the match or what is sent online.

- **Hitstop holds the rats, not only the camera.** For the beat of a heavy hit every rat card
  keeps its pose and place (`Juice.frozen`), then catches up. The beat goes by weight
  (`Config.HITSTOP`): a Ground Slam 55 ms, a bonk or a broken block 35 ms, never over 60.
- **Squash with a bounce.** A rat's landing squash and take-off stretch settle on a damped spring
  (`Juice.spring`, `Config.SQUASH_HZ` / `SQUASH_DAMPING`): one small overshoot, then rest.
  Reduced motion settles with none.
- **Launches kick the camera.** A spring or wall spring that throws you adds a little trauma and
  widens the view, more for a fast launch (`Config.FEEL` `launch`, `LAUNCH_FAST`).
- **One-draw scrap pool.** `ScrapPool`: confetti, cardboard scraps and dust motes in a single
  `MultiMeshInstance3D`, made once and reused, so a TNT chain allocates nothing. Used by blasts
  (scraps and dust), Ground Slams (a dust ring) and a wheel capture (confetti). Potato gets a
  quarter of it.
- Test: `juice_pass` (in the FAST list).

## 2.4.1 (`main` and `a1-sauce`, 2026-12-19)

The sections below down to 2.4.0 are in this build: Base Defense Bonk Eviction, Starter Island
and the camera feel pass with the hover ghosts. Network protocol 38: a 2.4.0 game can't join a
2.4.1 host (it is told to update).

## Unreleased - Audit fixes (branch `a4-saucereview`, 2026-12-19)

From `docs/EXTENSIVE_CODE_REVIEW.md` (its "Fixed on this branch" table has the finding ids).

- **Anti-cheat:** wearing a Paper Airplane or jetpack no longer switches off the run-speed
  check on the ground; stamina slack 0.5. Silent connections are dropped after 10 s and
  refused players are disconnected.
- **Economy:** an enemy breaking your gizmo refunds you and no longer also gets the gizmo.
- **Super Dig** needs line of sight online. Menagerie machines leave cheese an arm is holding.
- **Fuses** swell instead of blinking faster (1 Hz rule). The tutorial Post-it hides under
  dialogs and Results.
- **Exports** include every font licence; macOS preset version 2.4.1.
- No protocol change (still 38).

## Unreleased - Base Defense Bonk Eviction (branch `feat/base-eviction`, 2026-12-19)

- **Four bonks and you're out.** Each defender bonk on an enemy inside your base adds to that
  intruder's count (four stickers over its head; on its own ID card, the Menagerie's "Knocks n/4"
  and four knock marks). The fourth
  throws an empty-pawed intruder out: 2.5 s dazed on the spot, then back at its own base.
- A rat holding cheese is never evicted with it: that bonk knocks the cheese loose and the
  count waits at 3/4. Scrap Race drops its unbanked scrap first. The count is forgotten 4 s
  after it leaves the base.
- Tunables `Config.EVICT_BONKS`, `EVICT_RESET`, `EVICT_DAZE`. Protocol 38 (the count is in the
  rat snapshot). Test `base_eviction`.

## Unreleased - Starter Island (branch `feat/starter-island`, 2026-12-19)

- **New arena: Starter Island** (Game Setup > Map, every mode). A sandy voxel island with a
  crevice through the middle, open to the sky, down to an abandoned mine (ramps, a railed
  gallery, cheese and scrap seams, two dens). Three craft-stick bridges cross it and each team
  has a gated mini-base on its bank.
- **Pre-built gizmo lines** show how cheese travels: the Mine Launcher (crevice belt to a
  catapult, up into the mini-base), the Home Express (belt, catapult, belt onto the base), the
  Bridge Hop (belt and angle spring) and the Fan Lift (fan and grabber). A cheese dropped on
  one rides home and banks by itself. A ladder by each bridge and a two-spring climb lead out
  of the crevice.
- Tests: `starter_island_lines`; the core arena count is 18; `BW_ARENA=<id>` runs the
  all-arena tests on one arena.

## Unreleased - Camera feel pass (branch `exp/papercraft-juice-pass`, 2026-12-18)

- **Hover ghost for placing gizmos.** With a gizmo in hand, the aim now shows a see-through copy
  of that gizmo in the cell it will fill, turned the way it will face (swing the crosshair round
  the edges of a block and it turns). It goes red where it can't be built. Conveyors show as a
  thin belt with an arrow, ladders as rails and rungs, the three sentries and the three siege
  machines as their own models (a machine's turret, jib or blade turns to face the way you look,
  as it will when built). The big see-through catch-zone box and
  the fan's tube are gone. Tunable: `Config.GHOST_HOVER_ALPHA`.
- **Screen shake is trauma-based and smooth** (`CamFeel`): effects add trauma from `Config.FEEL`,
  the shake drawn is trauma squared, and it sways instead of jumping at random each frame. Your
  own Ground Slam, a bonk you deal or take and the block you break now shake a little too.
- **Field-of-view punch:** a blast, the cat's paw, a Ground Slam, a Vault Save, the Dog's sneeze
  and a Binder-Clip Catapult widen the view 4 to 8 degrees for a moment, easing back.
- **Settings > Video > Camera shake** (0% to 150%) scales both; **Reduced motion** switches them off.
- **Press buffer:** a dig or bonk tapped up to 0.12 s early still lands (`Config.ACTION_BUFFER`).
- **Settings > Video > Diorama blur** (off by default, never on Potato): a soft tilt-shift at the
  top and bottom of the screen during a match, under the HUD.
- All of it is looks on the player's own screen: no rule, hitbox or network change (`Net.PROTOCOL` 37).

## Unreleased - Gate Shoes removed (2026-12-17)

- The **Gate Shoes** upgrade for the Bubble Shoes is gone: Bubble Shoes always blow bubbles again.
  The Workshop's Upgrades tab stays for the Menagerie's Pump Gun and Tinker Wrench upgrades; modes
  that sell no upgrade no longer show the tab. `Config.GATE_SHOES_COST` and the `gate_shoes` test
  are removed. `Net.PROTOCOL` 37.

## Unreleased - Rulez sliders, and the owner changes them mid-match (2026-12-17)

- **Every numbered rule is a slider now**, with lower and higher ends than the old fixed levels and
  - / + buttons to step it: Starting Scrap 0-500, Scrap Multiplier 0.25x-10x, Workshop Prices
  10%-300%, Gizmo Durability 1-100 hits, Enemy-Break Scrap Refund Off-200%, Gravity 0.2x-2.5x, Spring
  Power 0.5x-6x, Carry Slowdown None-200%, Bonk & Blast Knockback 0.25x-4x, Terrain Durability
  10%-500%, Moon Cheese Drop Interval 10-180 s, Setup Phase Off-300 s, Time Between Events 0.2x-3x.
- **New rules:** Jump Height (0.75x-3x), Run Speed (0.5x-2x), Dig Speed (0.5x-4x), Free Gizmo Limit
  (5-50), Grape Jam Time (3-60 s), Contagious Jam Spread (1-12), Jelly Flip Time (5-60 s), Setup Phase
  Scrap (0-200), Class Roulette Interval (30-300 s). Free Gizmos, Indestructible Gizmos and Fragile
  World are their own ticks.
- A jump always clears one block, however heavy the gravity (`Config.JUMP_MIN_HEIGHT`).
- **Rulez in the admin panel.** The game's owner (offline: you; a hosted game: the host; a dedicated
  server: whoever logged in with the server's password) can open the Rulez folder from the admin
  panel while a match runs. Most rules change at once for everyone, with a note saying what changed;
  Starting Scrap, Abandoned Gizmos, Cheese in Ground, Moon Cheese, Setup Phase and Setup Phase Scrap
  are tagged NEXT MATCH and wait. The owner's rules stay for the following matches and rounds. An
  admin the host promoted can't change the Rulez.
- Presets saved before this (fixed levels) still load. The six official presets play as before.
- The server's movement checks pass at both ends of every physics slider.
- `Net.PROTOCOL` 36 (old clients can't join). Ranges are in `Config.RULEZ_RANGE` and charted in
  `docs/BALANCE.md` "Rulez sliders". Removed `Config` tables: `SALE_PRICE`, `GIZMO_DURABILITY`,
  `GRAVITY_RULE`, `SPRING_RULE`, `CARRY_RULE`, `KNOCKBACK_RULE`, `PAPER_THIN`, `EVENT_FREQ`.
- Tests: `rulez_wide_rules`, `rulez_live_change`; the seven older Rulez tests updated.

## Unreleased - Rulez: one folder of match rules, presets you can save (2026-12-17)

- **Rulez** replaces the Extras and Modifiers drop-downs, the two cheese ticks and the starting-scrap
  slider on Game Setup. One button (with a sticky note naming the preset, or **MODIFIED**) opens a
  manila folder with five tabs: Presets, Gizmos & Economy, Movement & Physics, World & Cheese, Extras.
  Keyboard, mouse and controller (LB / RB or Q / E switch tabs, X or R resets, B or Esc is Done).
- **New rules:** Scrap Multiplier (1x / 2x / 3x), Workshop Sale (100% / 50% / 25% / Free Gizmos with
  15 standing per rat: a 16th pops the oldest), Gizmo Durability (1 hit / 12 / 24 / Indestructible),
  Enemy-Break Scrap Refund on or off (it now pays the price of this match), Grape Jam Mode
  (Standard / Contagious / Permanent Clog / Jelly Flip) and Cheap Grape Jam, Gravity (Low / Normal /
  Heavy), Spring Power (1.0x / 1.5x / 3.0x), Carry Slowdown (Brutal / Standard / Light / None), Bonk
  & Blast Knockback (1.0x / 1.5x / 2.0x), Terrain Durability (Standard / Paper-Thin Walls / Fragile
  World), Moon Cheese Drop Interval (30 / 45 / 60 / 90 s), Setup Phase (Off / 45 s / 75 s), Event
  Frequency (Chill / Normal / Chaos). Every old Extra and Modifier is a rule now.
- **Six official presets:** Standard Burrow, Jam Factory, Express Engineers, Paper-Thin Siege,
  Kitchen Chaos, Clearance Bin. **Your own presets** save as JSON in `user://rule_presets/` (only
  what differs from standard, so they survive new rules). The last rules played are remembered.
- **Online:** the host's rules reach every player on joining; the lobby shows a `RULEZ: ...` line and
  the host can change the rules there from the pause menu. Dedicated servers: `--rulez "<preset>"`.
  `Net.PROTOCOL` 35 (old clients can't join).
- Free Build, the tutorial and the lobby playground always play standard rules.
- Not included: "Pushpin Pachinko" is not an event in the game, so it is not on the Extras tab or
  in Kitchen Chaos.
- Fixed: `Blocks.rotate180` now turns the four Pinwheel facings (mirrored maps and pasted builds).
- Code: `scripts/match/rulez.gd`, `scripts/ui/rulez_panel.gd`; tunables in `Config` (see
  `docs/BALANCE.md` "Rulez"). Tests `rulez_model`, `rulez_presets`, `rulez_free_gizmo_cap`,
  `rulez_jam_modes`, `rulez_physics_anticheat`, `rulez_sync`, `rulez_panel`.

## Unreleased - the Pinwheel is a sideways conveyor (2026-12-17)

- The **Pinwheel** now has a facing and works like a conveyor across it: whatever lands on it (cheese,
  Moon Cheese, rats, bots, Menagerie machines) is carried at belt speed to the left of the way you
  placed it, the next visitor to the right, then left again. It used to turn only rolling cheese, by
  the way the cheese came in, and ignored rats.
- Three new block ids (`PINWHEEL_XN`, `PINWHEEL_ZP`, `PINWHEEL_ZN`, appended; old maps keep working,
  an old Pinwheel faces +X). `Net.PROTOCOL` 34. Its chalk path shows both lanes; its base has an
  arrow out of each side. Test `pinwheel_splits` rewritten.

## Unreleased - gizmo durability, refunds, siege counterplay and the Grape Jam Jar (2026-12-17)

- **Gizmos are tougher for the other team.** A team's transport gizmo takes enemy rats and bots 12 dig
  hits (it was 1-2; 15 for a Wall Spring or teleporter pad), 24 with Reinforcing Tape (tape now doubles;
  it tripled). Your own team still takes one back in the usual hit or two. A taped gizmo outlasts one
  Mobile TNT; a bare one still goes in any blast.
- **Enemy-break refund.** When the other side breaks a gizmo you built (rat, bot, blast, siege machine,
  Menagerie machine) you get its whole scrap price back, with a *ka-ching* and
  `+N SCRAP REFUNDED (GIZMO BROKEN)`. Never for your own team's digs or blasts.
- **Siege machines wreck contraptions.** Against a team's gizmo: Scrap Cannon 12 (direct and splash),
  Wrecking Crane 12-16, Bulldozer 8 a pulse.
- **Grape Jam Jar** (new, Gizmos pocket, 2 for 6 scrap). Thrown; jams enemy gizmos within 2 blocks for
  10 s (they stop working but are not hurt), one bonk from their own team wipes one clean. Enemy rats
  in the splash are 30% slower for 4 s; a Menagerie breacher loses its wall-chewing wind-up. The jammed
  team gets a team-only pin, a soft splat and `YOUR <GIZMO> WAS JAMMED!`, rate-limited.
- New sound `kaching.wav` (placeholder synth), new icon `jam`, the jar is in The Showroom.
  `Net.PROTOCOL` 33. Tests `gizmo_durability_and_refund`, `siege_vs_gizmos`, `grape_jam_jar`.

## Unreleased - springs follow their chalk paths (`a3-sauce`, 2026-12-17)

A chain of springs built on the chalk never worked past the second spring: every spring added the
speed a thing arrived with on top of its own throw, so each bounce flew further than its chalk path.

- **Fixed throws.** A Spring, an Angle Spring and a Wall Spring now always give the same throw to
  rats, bots, machines, cheese and Moon Cheese, whatever speed they arrive with. Falling or running
  onto a Spring no longer bounces you higher.
- **Thrown from the middle.** An Angle Spring centres what lands on it before throwing it, so it
  starts where the chalk starts.
- **Caught from the side.** A rat thrown by a gizmo that hits the side of a spring goes up onto it,
  as cheese already did, so a spring placed on a chalk landing ring catches rats too.
- `Net.PROTOCOL` 31 -> 32: an older build would predict the old bounces, so it can't join.
- Removed `ANGLE_SPRING_KEEP`, `SPRING_KEEP_FALL`, `SPRING_FROM_RUN`, `WALL_SPRING_KEEP` and
  `WALL_SPRING_SIDE_KEEP`. New test `gizmo_chain_follows_chalk`.

## 2.4.0 - release candidate (`a2-sauce`, 2026-12-16)

Everything since the 2.3.0 build of 2026-12-08. The "Unreleased" sections below, down to
"Paper & Office-Supply UI theme", are the detail; this is the short version.

- **New modes:** Capture the Cheese (giant wheels, team haul) alongside Cheese Race, Scrap Race,
  Mechanical Menagerie and Free Build.
- **Cheese Express and Moon Cheese:** cheese delivered by gizmos alone pays bonus scrap; Moon
  Cheese and the Celestial Moon Cheese drop from the sky and can only be moved by gizmos.
- **New gizmos:** office-printer teleporters, thin conveyors, Angle Spring, Clothespin Zip-Line,
  Desk Fan, Scissor Grabber, Sticky Hand, Long Sticky Hand, Binder-Clip Catapult, Paper-Towel
  Elbow, Pinwheel, Reinforcing Tape, Paperweight trap, White-Out, Stapler Sentry.
- **Building help:** rainbow chalk gizmo paths (R), pinned ghost previews (pin, walk round, then
  place), drop-in placement.
- **Workshop:** an Upgrades tab (Pump Gun, Tinker Wrench, Gate Shoes); Free Build Sandbox.
- **Maps:** 15 handmade arenas with deeper caves and microvoxel props, the Showroom, the Prop
  Gallery, the first five maps of the mega pack, My Maps in Game Setup.
- **Extras and modifiers:** Paper Shredder Blizzard, Dog Sniff, Abandoned Gizmos, Underdog,
  Cheese Rush, Starting scrap, Cheese in the ground on/off.
- **Vault defence:** the Vault Alarm Bell and the Hot Potato counter-bonk.
- **Look:** paper and office-supply UI, clear-centre HUD, craft-drawer models for gizmos, tools
  and gear, tilt-shift loading screen, hand-drawn crumple damage.
- **Bots:** use springs, the Paper Airplane, teleporters and zip-lines; spare teammates' builds.
- **Performance:** hardened Potato level, batching, shader warm-ups, FPS cap and VSync settings,
  frame log and benchmark tools.
- **Multiplayer:** protocol 31 (older builds cannot join), server line-of-sight checks for digging
  and bonking, smaller snapshots, spectator and admin panel.
- **Fixed for this release:** the Results screen stopped with an error on every match since the
  Vault Save tally was added (2026-12-13); it is now shown as "Vault saves".

## Unreleased - audit fixes and chalk-stripe gizmo paths (`a2-sauce`, 2026-12-16)
- Gizmo paths (the gizmo in hand, and R for placed ones) are now rainbow chalk stripes: dashes
  with gaps, drawn like the Menagerie's chalk routes, and a little bolder. Printer links too.
- Online, the server now checks line of sight: a player can only dig a block they can see a
  face of, and only bonk a rat they have a clear line to. Bots and solo play are unchanged.
- A short camera hold (35 ms) on your own bonk hits, bonks you take, Ground Slams and the block
  you were digging breaking.
- Online traffic: printer pads, Reinforcing Tape and clotheslines are sent when they change and
  once a second instead of 20 times a second. `Net.PROTOCOL` is 31: older builds can't join.
- The "put a gizmo by your belt" alert effect is no longer sent to the other team.
- Test `gizmos_work_unwatched`: a belt banks its cheese in the same time with no rat in the
  match, with every rat far away, and with a rat beside it.
- Fixed: the Results screen stopped with an error on every match since the Vault Save tally was
  added (2026-12-13): the tally had no name to show. It is now listed as "Vault saves". The smoke
  test caught it, so the fast check now runs the smoke test too, and `results_stats_named` guards it.
- Fast check: three slow all-arena tests moved to the full gate only (it had been 383 s; its
  limit is back to 300 s). A GitHub Action runs it on every push.
- Code: `Rat.sprite` replaces 19 `get_node("Sprite")` lookups; `ToolModels.pump_of`; the blob
  shadows and the HUD ribbon stop building a list and a text twice a frame.

## Unreleased - Upgrades tab and Gate Shoes (`a2-sauce`, 2026-12-15)
- The Workshop has an Upgrades tab. All upgrades live there, including the Menagerie's Pump Gun
  and Tinker Wrench tiers (they used to sit under Tools).
- New upgrade, Gate Shoes (25 scrap, every mode, wear the Bubble Shoes to buy it): the shoes lay
  your team's Team Blocks instead of bubbles, 2 scrap each. They are normal blocks that never
  pop: solid for your team, thin air for enemies. (Team Blocks rather than Team Gates, because
  your own team walks through a gate and would fall through the bridge.)
- Upgrades can now have any number of tiers (`ClassDefs.tiers_of`).

## Unreleased - pinned ghost previews (`a2-sauce`, 2026-12-15)
- Left click with a spring, angle spring, wall spring, conveyor, desk fan, scissor grabber,
  sticky hand or binder-clip catapult in hand now pins a see-through ghost of it where it would
  go (nothing spent, nothing built; an enemy in your face still gets bonked). Walk round it: a
  ghost cheese drops onto it every 1.5 s, the gizmo squashes and pops, and the cheese flies out
  along a gold path with >>> chevrons to a gold square (with a plumb line) where it lands; the
  rat's path shows in blue. C / Y turns it. Right click / LT builds it there, from up to 10
  blocks away (the server checks). Click the ghost again, look at the sky or switch items to let
  it go. A pin near where a placed gizmo lands snaps onto that tile and faces the way things
  arrive, for chaining contraptions.
- Network protocol 29 (new `try_place_pinned` action).
- Belt pull: loose cheese (plain, Moon and Celestial) lying within a block of a conveyor drifts
  onto it from the side and rides it, so a belt laid beside the cheese still takes it. Not across
  a gap off a belt's end, not while it flies, not through a wall; scrap is not pulled. Test
  `cheese_belt_magnet`.
- Three new Gizmos: the **Paper-Towel Elbow** (a thin floor piece; cheese rolling on from any side
  leaves toward its bright edge at the same speed, and rats on it are carried that way), the
  **Pinwheel** (a thin floor piece that turns each cheese a quarter turn, left then right, so
  one feed splits into two lanes), and the **Long Sticky Hand** (reaches 5 blocks in any
  direction with a clear line, carries cheese over itself and sets it down in front moving the
  way it faces; cheese only, it ignores rats). All
  three count for Cheese Express, show their rainbow chalk path, are in the Showroom and have
  icons and held models. Tests `paper_towel_elbow`, `pinwheel_splits`, `long_sticky_hand`.
- Network protocol 30 (9 new block ids).
- `tools/check.sh --fast`: the fast subset may run 420 s (was 300 s; it takes about 280 s now, so it
  was failing on time alone).
- Fix: pinning a second ghost while one was pinned crashed the game.
- Fix: the Game Setup page was wider than its board, so the right ends of the sliders and the
  seed box were cut off. The map row is narrower now (Reroll is a dice button, shorter
  dropdowns, "New map from seed") and the Host page a little tighter; test `setup_page_fits`.

## Unreleased - printer-style pass, gear (`feat/printer-style-pass`, 2026-12-13)
- Drop-in placement: placed blocks, gizmos, Builder patches and machines fall a third of a block
  into place, land with a cardboard THOCK, squash and settle with a puff of chalk dust (under
  0.25 s; no puff on Potato). A 3x3 patch or a paste drops as one piece with one THOCK. New
  **Reduced motion** setting turns the drop off and keeps the sound. Look only: the server places
  the block at once.
- Stepped VFX: paper bursts, TNT puffs, the Paper Shredder Blizzard strips and the printer's
  fold, scan and print-out now animate at 12 fps like stop-motion, while rats, the camera,
  cheese and the HUD stay smooth (`Config.VFX_STEP_FPS`, 0 = smooth).
- Fix: a TNT block that exploded before its blast area was worked out crashed the blast.
- Every piece of gear now has its own model in the left paw instead of a plain box, each one
  improvised from office and art supplies: glue-stick jetpack with tissue-paper flames, eraser
  bubble shoes with a pipe-cleaner wand, a magnet taped to a pencil, a stapled lunch bag, a dish
  glove with paperclip hooks, a notebook-paper plane, a paper-plate shield. It pops when used (dip, snap, settle) and hides
  while the Pump Gun is out. Gear is not drawn on the rat.
- Gizmos rebuilt in the same improvised DIY style, the same model in the world and in the paw:
  cannon (matchbox carriage on bottle caps, paper-towel-tube barrel with rubber bands and a
  straw fuse), crane (cereal-box base, popsicle-stick mast with matchstick rungs, binder-clip
  jib, eraser counterweight), bulldozer (matchbox on rubber-band tracks, eraser cab with a
  blister-pack window, bent tin-lid blade), Impulse Grenade (blue rubber ball, tape band,
  paperclip pull ring), Mobile TNT (twine bands, paper wick), Scrap Sentry (tape dispenser),
  Glue Sentry (school glue bottle). Shapes and hitboxes are unchanged.
- Held props: the Scissor Grabber shows its popsicle-stick accordion with brass pivots and a
  binder-clip claw, the Sticky-Hand a twine spool and a pink rubber hand, the pitfall a
  matchbox with its tray slid out.
- Workshop and HUD icons redrawn to match: cannon, crane, bulldozer, Impulse Grenade, Scrap and
  Glue Sentries, jetpack, shield, Bubble Shoes, Grapple Gloves, magnet
  (`tools/make_icons.py`, `tools/make_mm_icons.py`).
- Inventory and plan for the rest of the pass: `docs/PRINTER_STYLE_PASS.md`.

## Unreleased - speed-hack check (`fix/speed-budget`, 2026-12-13)

| Change | Files |
|---|---|
| The anti-cheat now checks sideways speed: a 16-block budget refills at the rat's fastest sprint (x1.25); springs, belts, highways, ice, fans, gliders, jetpacks and server pushes give 4 s of free movement. Catches a 2x speed hack within about 2 s | `scripts/net/anti_cheat.gd`, `tests/test_runner.gd` |
| MULTIPLAYER.md had the inside-a-block grace at 0.2 s; it is 0.5 s | `docs/MULTIPLAYER.md` |

## Unreleased - quick wins (`fix/quick-wins`, 2026-12-13)

| Change | Files |
|---|---|
| The context card shows **Ring the bell** (or **Bell resting (N s)**) when you look at your Vault Alarm Bell; the same check decides whether a swing rings it | `scripts/actors/player_controller.gd`, `scripts/ui/hud.gd` |
| A Paper Shredder Blizzard pass now settles over several ticks (`Config.BLIZZARD_PER_TICK` drifts a tick) instead of all in one, so it no longer causes a hitch | `scripts/match/office_events.gd`, `scripts/core/config.gd` |
| Snapshots leave out empty lists and idle timers (`mk`, `mc`, `sh`, `st`, `wd`, `tp`, `em`, `lt`, `bl`); the client reads a missing key as empty. `Net.PROTOCOL` 28 | `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/net/net.gd` |
| Bonk knockback numbers moved to `Config.BONK_PUSH` / `BONK_POP`; the anti-cheat speed floor is now derived from `Config.MAX_RUN_SPEED` (same 46 blocks/s) | `scripts/core/config.gd`, `scripts/match/match.gd`, `scripts/net/net_server.gd` |

## Unreleased - office Extras (`a2-sauce`, 2026-12-13)

| Change | Files |
|---|---|
| New Extra **Paper Shredder Blizzard**: one-deep Paper Snow (new 1-hit block) over open lanes and traps, a paperclip (+1 scrap) in some | `scripts/match/office_events.gd`, `scripts/world/blocks.gd`, `scripts/world/chunk_mesher.gd`, `scripts/match/match.gd` |
| New Extra **Dog Sniff**: a paper dog nose sniffs rats, cheese, Moon Cheese and Mobile TNT in the open toward it, then sneezes them out | `scripts/match/office_events.gd`, `scripts/match/office_events_view.gd`, `scripts/actors/player_controller.gd` |
| Both in the Extras list (`Mutators`); the nose in the snapshot (`ds`); `Net.PROTOCOL` 27 (new block id) | `scripts/match/mutators.gd`, `scripts/net/*.gd` |
| Tests: `paper_blizzard`, `dog_sniff` (including anti-cheat) | `tests/test_runner.gd` |

## Unreleased - active vault defence (`a2-sauce`, 2026-12-13)

| Change | Files |
|---|---|
| **Vault Alarm Bell** on each base corner: bonk it for a ding, or with an enemy near the base an alarm (intruders marked 6 s for your team, Home Turf x1.2 speed 2 s for defenders, 10 s rest) | `scripts/match/match.gd`, `scripts/match/bell_view.gd`, `scripts/actors/rat.gd`, `scripts/actors/player_controller.gd`, `scripts/match/match_view.gd` |
| **Vault Save**: bonk a raider mid-heist in your base for 2x knockback, a reset raid and +2 team scrap, with a freeze-frame and a "VAULT SAVE!" note | `scripts/match/match.gd`, `scripts/actors/player_controller.gd` |
| Network: `ring_bell` act, bell cooldowns and Home Turf in the snapshot; `Net.PROTOCOL` 26 | `scripts/net/*.gd` |
| Tests: `vault_bell`, `vault_save` (including anti-cheat) | `tests/test_runner.gd` |

## Unreleased - 70-map mega pack, batch 1 (`feat/70-map-mega-pack`, 2026-12-13)

| Change | Files |
|---|---|
| Five new arenas: **Kitchen Counter: Toaster Wars**, **Under the Bed**, **Living Room: Cat Attack** (Cat Attack always on), **Garden: Gnome Cannons**, **Office Desk: Printer Pads**, each with ten carved props of its own (49 props, the mug shared) | `scripts/world/arenas/pack/*.gd`, `scripts/world/props/pack_props_01.gd`, `scripts/world/arenas.gd` |
| Data-driven carved props: a prop is a list of shapes (box, cylinder, tube, ball, rod) in microvoxels, so the pack's 700 props need no code each; they stamp, mirror, chisel and copy like the library props and are in the Free Build Sandbox | `scripts/world/pack_props.gd`, `scripts/world/microvoxel_props.gd`, `scripts/world/arena_kit.gd`, `scripts/match/sandbox.gd` |
| Big objects in the pack maps are hollow rooms to explore (sofa back, ottoman, toaster, printer, book stacks, mattress, counter lanes, the gnome and new pumpkins), each with a cheese and scrap inside; some doorways are packed with dirt | `scripts/world/arenas/pack/*.gd` |
| New arena **The Prop Gallery**: every map-pack prop on a labelled plinth, one row per arena | `scripts/world/arenas/prop_gallery.gd`, `scripts/match/match_view.gd` |
| Arenas can force modifiers (`Arenas.RULES`) | `scripts/world/arenas.gd`, `scripts/match/match.gd` |
| Tests: `pack_props`, `pack_arenas` (every all-arena check over the pack); the core arena tests now cover the 17 core arenas | `tests/test_runner.gd` |

## Unreleased - feature and balance pass (`a1-sauce`, 2026-12-13)

| Change | Files |
|---|---|
| **One physics for everything a gizmo moves**, so Rube Goldberg builds are predictable: rats, bots, machines, cheese and Moon Cheese now share the same gravity (24, fall cap 30), spring bounce, Angle Spring throw, wall-spring kick (keeps 20% of its speed along the face, small hop), belt pull, ice glide and fan carry. Ice: anything coasting slows by only 0.25 blocks/s each second at any speed (was 0.6 for rats). Fans carry a rat or machine that isn't steering exactly as they carry cheese (a steering player is only pushed along the stream and can walk out sideways; jumping lets go). Loose cheese resting beside a spring is no longer flung (as rats never were); one rolling into its side hops on and bounces. The rat cannon marks its shot as a gizmo throw, so its chalk arc matches. A catapulted machine keeps its full throw. Fixed a slide that bled down to running speed staying stuck there and gliding forever. Removed `SPRING_SIDE_SPEED`, `ICE_GRIP`, `FAN_RAT_SPEED`, `FAN_RAT_LIFT`; added `WALL_SPRING_HOP`, `FAN_JUMP_OUT`; `WALL_SPRING_PICK_SIDE` is now `WALL_SPRING_SIDE_KEEP`; `CONVEYOR_GRIP` 20 to 60. New test `same_gizmo_physics` | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/match/rube.gd`, `scripts/match/capture.gd`, `scripts/match/menagerie.gd`, `scripts/match/siege.gd`, `scripts/match/gizmo_arcs.gd`, `scripts/net/anti_cheat.gd`, `scripts/core/config.gd`, `tests/test_runner.gd`, `docs/DEV_GUIDE.md`, `docs/GAME_DESIGN.md`, `docs/BALANCE.md` |
| Game Setup: a second **My Maps** dropdown beside Map, just for your own saved and exported maps (with the maps-folder button); a pick there plays instead of the Map pick, which dims. The Map dropdown keeps the seed maps and the arenas | `scripts/ui/main_menu.gd`, `tests/smoke_runner.gd` |
| Smoke test: the transport-gizmo check counts the Binder-Clip Catapult too | `tests/smoke_runner.gd` |
| Scout: catching a cheese in mid-air (springs, catapults, fans, a Relay pass) gives +25% speed for 2.5 s and +30 stamina; ground pickups don't | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/core/config.gd` |
| Builder: Patch 3x3 fills with stone instead of dirt | `scripts/match/match.gd`, `scripts/match/class_defs.gd` |
| Saboteur: Workshop discounts (TNT 5, Impulse Grenade x2 5, Mouse Trap 3; TNT Madness quarters the discounted price, at least 1) and ability 2 is now **Free Mobile TNT** (throws one with no scrap; 13 s cooldown, 20 stamina, under the airborne cap) | `scripts/match/class_defs.gd`, `scripts/match/match.gd` |
| New gizmo **Binder-Clip Catapult** (10 scrap): catches a loose cheese, Moon Cheese, rat, Mobile TNT or small machine, holds it 1.2 s, then throws it high over walls; a held rat can jump free; counts for Cheese Express; in the Showroom and the chalk paths | `scripts/match/rube.gd`, `scripts/match/rube_view.gd`, `scripts/world/blocks.gd`, `scripts/match/class_defs.gd` |
| New gadget **Reinforcing Tape** (4 for 4 scrap): tape your own gizmo so enemy rats need 3x the hits and blasts or machines 2.5x; friendly bots go round taped gizmos; cream tape strips drawn in one batched mesh | `scripts/match/tape_view.gd` (new), `scripts/match/match.gd`, `scripts/actors/bot_path.gd`, `scripts/actors/bot_brain.gd` |
| New Modifier **Abandoned Gizmos** (Cheese Race and Scrap Race): 2-4 half-built, nobody's gizmo lines per half, picked by the seed and mirrored; finish them for an Express run | `scripts/match/abandoned.gd` (new), `scripts/match/mutators.gd`, `scripts/match/match.gd` |
| Learn to Play has a tenth step: a Moon Cheese lands past a starter conveyor; paws can't hold it, so you lay a free Conveyor under it and it rides home as a Cheese Express (goal 2; the tutorial has no Moon Cheese drops of its own) | `scripts/match/tutorial.gd`, `scripts/ui/main_menu.gd` |
| `Net.PROTOCOL` 25 (snapshot keys `rf`, `ab`, `cb`, `cq`; the catapult and ability changes) | `scripts/net/*.gd` |
| Catapult juice: the thrown player's camera holds still 35 ms on the SNAP; what it holds squashes in the jaws as it winds up; a band of the builder's team colour tape round its plinth | `scripts/actors/player_controller.gd`, `scripts/actors/rat_sprite.gd`, `scripts/match/rube_view.gd`, `scripts/match/match_view.gd` |
| Abandoned Gizmos lines are checked to work: finished, each carries a cheese all the way on an Express run; as left, it stops at the gap. Launchers at the end sit sunk, flush with the ground (a belt into the side of a full block stopped dead); the fan line now waits for its fan, the grabber line has a real gap | `scripts/match/abandoned.gd` |
| Tape on a thin conveyor hugs it (a low band and corner tabs) | `scripts/match/tape_view.gd` |
| Tests: `binder_clip_catapult`, `catapult_juice`, `reinforcing_tape`, `abandoned_gizmos`, `abandoned_lines_work`, `scout_midair_catch`, `saboteur_prices_and_free_tnt`; `tutorial` and `modifiers` updated | `tests/test_runner.gd` |

## Unreleased - review fixes and smarter bots (`printer2`, merged into `a1-sauce` 2026-12-12)

Full list with reasons: `docs/CODE_REVIEW_PRINTER.md`.

| Change | Files |
|---|---|
| Workshop text for the Scrap, Glue and Stapler Sentries gives the real upgrade prices (75, then 150 scrap; it said 16 and 28) | `scripts/match/class_defs.gd` |
| Docs checked against the code for release: README, GAME_DESIGN, MECHANICAL_MENAGERIE, MULTIPLAYER, balance sheet; `docs/GAME_DESIGN_CONTEXT.md`, a one-file briefing for brainstorming with another AI | `docs/`, `tools/balance_sheet.py` |
| Scoreboard numbers roll up to a new score (about 0.45 s, however big the jump) | `scripts/ui/hud.gd` |
| Best Delivery card on Results: the match's best Cheese Express run drawn top-down in rainbow chalk, with who sent it, gizmos, distance and scrap (`Net.PROTOCOL` 24) | `scripts/match/cheese_express.gd`, `scripts/match/match.gd`, `scripts/ui/delivery_sketch.gd`, `scripts/ui/results_screen.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/net/net.gd` |
| Starter goals for a new player's first 3 matches (bank, place, bonk), shown at match start and on Results; doing all three puts a gold star sticker on the ID card | `scripts/core/career.gd`, `scripts/match/game_session.gd`, `scripts/ui/hud.gd` |
| New Modifiers, off by default: Underdog (a team 3+ behind earns +1 scrap each every 10 s) and Cheese Rush (twice a match, banked cheese counts double for 30 s) | `scripts/match/mutators.gd`, `scripts/match/extras.gd`, `scripts/match/match.gd` |
| Coyote time: a jump pressed up to 0.1 s after running off an edge is still a ground jump | `scripts/actors/rat.gd`, `scripts/core/config.gd` |
| Jump buffer: a jump pressed up to 0.12 s before landing goes off on landing | `scripts/actors/rat.gd`, `scripts/core/config.gd` |
| Mantle: jumping into a ledge up to about 2 blocks high with jump held pulls you up onto it; stays inside the anti-cheat jump allowance | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/match/match_view.gd`, `scripts/net/net_server.gd` |
| Banking juice: cheese chips arc into the vault, the scoreboard chip pops with a "+N" stamp, a tiny camera punch and pad thump | `scripts/match/match_view.gd`, `scripts/ui/hud.gd`, `scripts/actors/player_controller.gd` |
| Digging: hits ring higher as a block gives way; freeing a cheese pops it into your paws | `scripts/match/match_view.gd` |
| Delivery streak: 3 banks within 20 s earn 3 spending scrap, a fanfare and a note | `scripts/match/match.gd`, `scripts/core/config.gd` |
| Rumble for traps, squishes, hits on you, banks, streaks and freeing a cheese (one table, Vibration setting respected) | `scripts/match/match_view.gd` |
| Tests: `bank_juice_fx`, `delivery_streak`, `rumble_events` | `tests/test_runner.gd` |
| "Next: ..." on the context card when you aim at nothing: the next useful thing to do in this mode (off with Quick Tips) | `scripts/ui/goal_hint.gd`, `scripts/ui/hud.gd` |
| A soft gold box round your team's machines you can operate | `scripts/actors/player_controller.gd` |
| "What got you" hand note when you're bonked, trapped, glued, stunk, squished or pawed, with a tip (one per 3 s, players only) | `scripts/match/match.gd`, `cat_attack.gd`, `paperweights.gd`, `config.gd` |
| Hit direction: a bonk or machine hit tears the edge of the screen on the side it came from, fading over 0.6 s | `scripts/ui/hud.gd`, `scripts/match/match.gd`, `menagerie.gd` |
| Tests: `goal_hint_lines`, `got_you_card`, `hit_direction_side` | `tests/test_runner.gd` |
| Gizmo paths in rainbow chalk: a gizmo in hand shows where it will send a rat (and where a cheese lands, when that differs) before you place it; R (hold View on a controller, or Settings > Show gizmo paths) shows the paths of every placed spring, angle spring, wall spring, belt line, cannon, fan, grabber, sticky hand and your team's printers near you. Worked out by a hidden rat run through the real movement code; depth-tested; drawn by each game from its own world (nothing new on the network) | `scripts/match/gizmo_arcs.gd`, `scripts/match/gizmo_arc_view.gd`, `assets/shaders/rainbow_chalk.gdshader`, `scripts/actors/player_controller.gd`, `scripts/ui/hud.gd`, `scripts/core/inputs.gd`, `scripts/core/config.gd`, `scripts/ui/settings_panel.gd`, `scripts/match/match_view.gd`, `scripts/match/game_session.gd` |
| Tests: `gizmo_arcs_match_physics`, `gizmo_paths_toggle`; dev rig `tests/dev/arc_shot.tscn` | `tests/test_runner.gd`, `tests/dev/arc_shot.gd` |
| Bots never take their team's builds apart: not what a teammate built, the block it stands on, the block a teammate's gizmo or clothesline pin is fixed to, the team's machines or the colony's sentries; their wide dig skips teammates' walls and they never lay a spring into a teammate's floor (one rule, `Match.bot_spares`) | `scripts/match/match.gd`, `scripts/match/ziplines.gd`, `scripts/actors/bot_path.gd`, `scripts/actors/bot_brain.gd` |
| Bots don't fill in a hole a teammate dug (their shaft, moat or tunnel) unless they are stuck in it; routes avoid it | `scripts/match/match.gd`, `scripts/actors/bot_path.gd`, `scripts/actors/bot_brain.gd` |
| Bots walk straight across open ground on a planned route instead of zig-zagging along the grid (never over lava, traps, gizmo pads or water) | `scripts/actors/bot_brain.gd`, `scripts/actors/bot_path.gd` |
| Tests: `bots_spare_teammates`, `bots_walk_straight` | `tests/test_runner.gd` |
| Bots ride their own team's clotheslines when that is the quicker (or only) way; never the other team's, never with the Giant Cheese Wheel | `scripts/actors/bot_path.gd`, `scripts/actors/bot_brain.gd` |
| Respawn, send-home and lava send-home take a rat off its line; rider rules are checked every tick (no wheel, no cannon, no printer while riding) | `scripts/match/match.gd`, `scripts/match/ziplines.gd`, `scripts/match/siege.gd` |
| A block built across a twine jams the pins: riders and cheese drop there instead of passing through (a rat's own Team Gate lets it by) | `scripts/match/ziplines.gd` |
| At most 3 clotheslines per rat (12 in Free Build); online players keep their double jump after letting go; quick-load lets riders go | `scripts/core/config.gd`, `scripts/match/ziplines.gd`, `scripts/net/net_client.gd` |
| Cheese rising into a ceiling stops under it (fans, springs and tosses no longer post cheese through roofs) | `scripts/match/match.gd` |
| Arms and fans stop at Team Gates; a walled-in Grabber or Sticky Hand leaves cheese alone and its preview greys out | `scripts/match/rube.gd`, `scripts/match/rube_view.gd` |
| Cheese held by an arm is not fired by cannons or counted by blasts; clients re-measure fan streams when the ground changes; a stalled Express Moon Cheese fades for everyone | `scripts/match/siege.gd`, `scripts/match/match.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd` |
| An Angle Spring's skid ends when the next gizmo takes over | `scripts/match/cheese_express.gd`, `scripts/match/ziplines.gd`, `scripts/match/siege.gd` |
| Bots stop guarding an Express cheese that has sat still 8 s (`EXPRESS_STALL`) and may carry it home; guards keep to their own level | `scripts/actors/bot_brain.gd`, `scripts/match/cheese_express.gd` |
| Calmer effects: belt ripple at most once a second, spring pad stays put, wind-up keys grow instead of spinning faster | `scripts/match/gizmo_juice.gd`, `scripts/match/wind_key_view.gd`, `scripts/match/menagerie_view.gd` |
| Cheaper views: far clotheslines not drawn, stash sweep one layer at a time; Showroom no longer leaks 20 nodes; origami card slips into the printer | `scripts/match/zipline_view.gd`, `scripts/match/gizmo_juice.gd`, `scripts/match/match_view.gd`, `scripts/actors/rat_sprite.gd` |
| Tests: `zipline_rules_hold`, `rube_rules_hold`, `skid_ends_at_the_next_gizmo`, `bots_leave_stranded_deliveries`, `gizmo_juice_calm`, `bots_ride_ziplines` | `tests/test_runner.gd` |

## Unreleased - Moon Cheese route fixes from the playtest (`printer`)

| Change | Files |
|---|---|
| A Moon Cheese in Express State that sits still 20 s with no new gizmo crumbles and frees its drop spot, so a broken route (or an enemy wall spring) no longer stops Moon Cheese for the rest of the match | `scripts/match/moon_cheese.gd`, `scripts/core/config.gd` (`MOON_STALL`, `MOON_STALL_MOVE`), `scripts/match/match_view.gd` |
| A blast crater in a Moon drop pad is filled back in when the next cheese falls there | `scripts/match/moon_cheese.gd` (`_mend_pad`) |
| Blasts push Moon Cheese flat away (never into the ground), weaker further out (`MOON_BLAST_FAR`) | `scripts/match/match.gd` |
| The zip-line lets cheese go at 1 block/s (`ZIP_HANDOFF`, was 3), and never inside a floor end anchor's own cell | `scripts/core/config.gd`, `scripts/match/ziplines.gd` |
| A Wall Spring keeps only 20 % of a pickup's sideways speed (`WALL_SPRING_PICK_SIDE`), so a kicked cheese lands in one lane | `scripts/match/match.gd` |
| An enemy gizmo placed beside your conveyor tells your team ("X put a Wall Spring by your belt!" plus a squeak, `ROUTE_ALERT_EVERY` 10 s) | `scripts/match/match.gd`, `scripts/match/match_view.gd` |
| A sticky trap catching a rat makes a splat and a poof | `scripts/match/match.gd`, `scripts/match/match_view.gd` |
| Pitfall Workshop text: lay it over a hole | `scripts/match/class_defs.gd` |
| Tests: `moon_idle_fade` covers the stall timer; `zipline_cheese` the slower hand-off. Playtest rerun: `docs/PLAYTEST_MOON_ROUTES.md` "After the fixes" | `tests/test_runner.gd`, `tests/dev/moon_route_playtest.gd` |

## Unreleased - Angle Spring: short skid on landing (`printer`)

| Change | Files |
|---|---|
| After an Angle Spring throw, whatever it threw brakes hard when it lands: a skid of about a block and a half at most, instead of a long slide. It works the same for rats, Menagerie machines (they share the rat's movement code), loose cheese and Moon Cheese (they share the loose-pickup code). A rat holding forward just goes back to running speed; ice still lets things glide; a dash or a wall spring's shove ends the skid. New tunable `ANGLE_SPRING_SKID` (34 blocks/s each second) | `scripts/core/config.gd`, `scripts/actors/rat.gd`, `scripts/match/match.gd` |
| Test `angle_spring`: a rat with no input, a rat holding forward, a machine, loose cheese and Moon Cheese all stop (or are back to running speed) within a block and a half of where they land | `tests/test_runner.gd` |
| The Wall Spring's four-sides change below applies the same way to rats, machines, loose cheese and Moon Cheese | |

## Unreleased - Wall Spring: four sides only (`printer`)

| Change | Files |
|---|---|
| A Wall Spring now pushes only from its four sides (north, south, east, west), straight out of the side you are beside. Standing at one of its corners does nothing (it used to shove diagonally too). Same for rats and loose cheese; dynamite, grenades and wheels already bounced off the sides only. New `Blocks.SIDES` | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/world/blocks.gd`, `scripts/match/class_defs.gd` (shop text), `docs/GAME_DESIGN.md` |
| Test `pools_springs_raids_sparks`: a rat east and a rat north are pushed straight out; a rat at a corner is not | `tests/test_runner.gd` |

## Unreleased - Free Build Sandbox (`printer`)

| Change | Files |
|---|---|
| **Sandbox tab in the Workshop** (Free Build only, everything free): the ten Menagerie machines (Clampers come three at a time), Clear Machines, the Tinker Wrench and Pump Gun; blocks a rat can't normally place (grass, brick, wood, leaves, bedrock, scrap vein, cheese block, glow crystal, mushroom cap and stem, water, lava, red team block and gate, machine nest); loose cheese, a scrap pile, Moon Cheese and Celestial Moon Cheese (they never fade here); a cat's paw and a meteor on call; and every carved prop. One list (`Sandbox.items()`) drives the tab, the hand item and the server | `scripts/match/sandbox.gd`, `scripts/match/class_defs.gd`, `scripts/ui/hud.gd` |
| **Sandbox Stamp**: taking a Sandbox item puts it on the Stamp in the Tools pocket; the place button spawns, places, drops, calls or stamps it where you aim (props face you, centred on the aim). Holding the button keeps placing blocks. No new network actions: the existing `set_equipped` and `try_use_equipped` carry it | `scripts/actors/player_controller.gd`, `scripts/match/match.gd`, `scripts/ui/icons.gd` |
| **Machines live in Free Build**: `MenagerieSystem.live()` (`on` or `sandbox`) runs machines, sentries, nests and glue pools; the night, music, chalk, vault, day clock and match end stay Menagerie-only. With no vault to raid, machines hunt rats. Nests send a machine every `SANDBOX_NEST_EVERY` (10 s); at most `SANDBOX_MAX_MOBS` (40) at once; `SANDBOX_MAX_PICKUPS` (80) loose things. The Menagerie items (sentries, wrench and Pump Gun upgrades) are in the Free Build Workshop too | `scripts/match/menagerie.gd`, `scripts/match/menagerie_view.gd`, `scripts/core/config.gd` and the systems that check for machines |
| A paw or meteor already on its way lands even when its mutator is off; a Moon Cheese with no drop spot falls back over the map's middle when knocked off | `scripts/match/cat_attack.gd`, `scripts/match/meteors.gd`, `scripts/match/moon_cheese.gd` |
| Test `sandbox_free_build` (tab only in Free Build, icons and text, spawn, hunt, group spawn, tools, clear, blocks, nest, pickups, Moon Cheese stays and falls back, cat and meteor, a prop block for block, the Stamp in the Tools pocket, refused in a race) | `tests/test_runner.gd` |

## Unreleased - Clothespin Zip-Line (`printer`; first built on `feat/clothespin-zipline`)

| Change | Files |
|---|---|
| **Clothesline gizmo** (Gizmos pocket, 10 scrap, up to 3): two clicks pin a twine zip-line between two block faces, with a dotted preview that turns red and says why when the far end is too far, too steep or blocked. Carries cheese (caught at the first pin or anywhere on the twine, dropped at the far end) and rats (Interact at the first pin or jump into the twine; Jump lets go with your speed). Speeds up downhill, a spool pulls on the flat. One Cheese Express gizmo per line; restarts a Moon Cheese's 30 s timer. Enemies snatch or knock cheese off; breaking either pin drops the line | `scripts/match/ziplines.gd`, `zipline_view.gd` (new), `match.gd`, `class_defs.gd`, `blocks.gd`, `config.gd`, `rat.gd`, `chunk_mesher.gd`, `player_controller.gd`, `paw_props.gd`, `game_session.gd`, `net_server.gd`, `net_client.gd`, `tools/make_icons.py` |
| Brought into `printer`: `Net.PROTOCOL` is 23 there (the transport gizmos' 22, plus the anchor block and the `zp` snapshot key). Works with the transport gizmos: a Scissor Grabber or Sticky Hand takes cheese off a clothespin, a clothespin leaves cheese an arm is holding alone, and the Sticky Hand ignores a rat on a line | `scripts/net/net.gd`, `scripts/match/rube.gd`, `scripts/match/ziplines.gd` |
| The Showroom shows it working: a Clothesline for each team along the hall's east edge (`ZiplineSystem.add_fixed`, pinned on after `index_world()`); the `showroom` test rides it end to end | `scripts/world/arenas/showroom.gd`, `scripts/match/match.gd`, `tests/test_runner.gd` |
| Tests `zipline_placing`, `zipline_cheese`, `zipline_rats`, `zipline_sync`; a smoke check; `tests/dev/zip_shot` | `tests/` |
## Unreleased - The Showroom: a map with one of everything (`printer`)

| Change | Files |
|---|---|
| **The Showroom** in the map list ("The Showroom (one of everything)"). A flat lawn with a bright exhibition hall on each team's side. In rows, each under a paper label: every block (water and lava in glass tanks), the 36 paint colours, every placed gizmo, a launch bay for the Angle Spring, Desk Fan, Scissor Grabber and Sticky Hand, every tool and thrown gizmo, every gear piece, the ten carved props and the ten Menagerie machines (as statues). The teleporter pair works and each team has a cannon, a crane and a bulldozer to drive. Caves, secrets, dens (two keepers' huts) and Moon Cheese pads as on any arena. | `scripts/world/arenas/showroom.gd`, `scripts/world/arenas.gd`, `Match._showroom_fixtures`, `MatchView._showroom` |
| Test `showroom` (every pocket item, gear piece, prop and machine is on show; each exhibit stands where the list says in both halves; machines and teleporters registered; a trip through the teleporter; labels and models built). The arena tests now cover 16 maps. Rig `tests/dev/showroom_shot.tscn`. | `tests/test_runner.gd`, `tests/dev/showroom_shot.gd` |

## Unreleased - Transport gizmos: Desk Fan, Scissor Grabber, Sticky Hand (`printer`)

Three Rube Goldberg movers for the Gizmos pocket (prototype pass: procedural craft models, placeholder sounds). All three count as a Cheese Express gizmo (once each per run) and put a Moon Cheese's 30 s idle timer back to full whenever they handle it.

| Change | Files |
|---|---|
| **Desk Fan** (9 scrap). Blows a stream 7 blocks long and about 2 wide the way it faces; solid blocks cut it short (re-measured 4 times a second). Aim at the middle of a floor square and it lies on its back and blows straight up; aim near an edge (or at a wall) and it blows toward the bright edge. Loose cheese, Moon Cheese, Mobile TNT and grenades are centred in the stream and carried at 5 blocks/s across gaps and up shafts, and handed on to a belt, a funnel or the next fan (where two streams cross, the nearer fan wins). An open Paper Airplane rides an upward stream at 7 blocks/s and is pushed along a level one up to 16 blocks/s; rats on foot or in the air are pushed at 4 blocks/s, and fall more softly over an upward fan | `rube.gd` (`RubeSystem.reach_from`, `stream_at`, `wind_at`, `blow`), `rat.gd`, `match.gd`, `anti_cheat.gd`, `config.gd` (`FAN_*`) |
| **Scissor Grabber** (9 scrap). Watches a forgiving zone 1-2 blocks in front of it (1.6 wide, about 2 high). The moment cheese enters - however fast, even off-centre off a Spring - the popsicle-stick arm shoots out (0.12 s), the clothespin shuts, the cheese loses all its speed, and the arm folds back (0.35 s) and sets it down on the block behind the grabber (a belt there carries it off; with a wall behind, it goes on top of the wall). Re-arms after 0.7 s. Cheese only: rats are ignored | `rube.gd` (`_step_grabber`, `zone_box`, `drop_point`), `config.gd` (`CLAW_*`) |
| **Sticky Hand** (8 scrap). Same strike zone. Slaps cheese passing through, reels it onto the ledge and flicks it lightly out the back. Also slaps RATS of either team that jump or fall past (never one standing on the ground): they are popped up over the spool and flicked across it, so a team-mate climbing a shaft is helped onto the ledge and an enemy mid-jump is pulled off course. One target at a time, and the same rat or cheese can't be slapped again for 1.5 s | `rube.gd` (`_step_hand`), `config.gd` (`HAND_*`) |
| Placement preview for all three (depth-tested, no blinking): the fan's stream as a faint tube with drifting chevrons, the strike zone as a yellow box, and the grabber's drop tile in red; the context card says which way it will face | `rube_view.gd` (`RubeView._preview`), `player_controller.gd` |
| Look: craft models in the chunk mesh (`GizmoModels._fan`, `_fan_up`, `_grabber`, `_hand`); the moving parts - blades, air chevrons, accordion arm and clothespin, tether and neon hand - are one MultiMesh of paper boxes and one immediate mesh for every gizmo on the map (2 draw calls; Potato draws the chevrons of the 3 nearest fans only). Blades turn slowly when the fan is boxed in and spin down when it is broken. Icons, paw props, shop entries | `rube_view.gd`, `gizmo_models.gd`, `paw_props.gd`, `class_defs.gd`, `tools/make_icons.py` |
| Audio hooks (placeholder samples, table `RubeView.HOOKS`): `rube_place`, `fan_idle_loop`, `fan_boost`, `scissor_extend`, `scissor_clack`, `scissor_drop`, `sticky_whip`, `sticky_schlack`, `sticky_reel`, `sticky_flick` | `rube_view.gd`, `docs/SOUND_LIST.md` |
| Multiplayer: 13 new block ids, so `Net.PROTOCOL` is 22. Gizmos travel as blocks; a client rebuilds its fan streams from the snapshot (`rube.rescan()`), cheese in an arm travels as an ordinary pickup, a yanked rat gets a server kick, and every hook is an event | `blocks.gd`, `net.gd`, `net_client.gd` |
| Tests `desk_fan`, `scissor_grabber`, `sticky_hand`, `rube_sync`; smoke check; dev rig `tests/dev/rube_shot.tscn` | `tests/` |

## Unreleased - Thin belts, Angle Springs, quieter name tags, guard bots, surface-first loading (`printer`)

| Change | Files |
|---|---|
| **Conveyors are thin belts.** A conveyor is now a strip 0.08 of a block high lying ON the floor of its own cell (it used to be a full block laid INTO the floor), so it works in a tunnel one block tall: rats step onto it and ride it there, and loose cheese, Moon Cheese, the Giant Wheel, Mobile TNT and grenades ride it too. Aim at a floor and it lies on top (nothing is dug out); aiming at a belt never stacks one above it; you can point at and dig the belt you stand on. A belt laid under a rat lifts it onto the belt. Inside a team gate the cell stays a full block with the belt as its top. Old saved maps with belts in the floor keep them, as thin belts in a trench | `blocks.gd` (`BELT_H`, conveyors no longer solid), `voxel_world.gd` (`is_belt`, `top_of`, `belt_under`, `solid_point`, both raycasts), `rat.gd` (`blocked_at`, `_step_up`, `unstick`), `match.gd` (pickups, placement), `dynamite.gd`, `capture.gd`, `siege.gd`, `gizmo_juice.gd`, `chunk_mesher.gd` (`_conveyor_belt`), `map_generator.gd` (lobby and lab belts), `bot_brain.gd` |
| **Angle Spring** (new gizmo, 7 scrap, Gizmos pocket): a launch ramp that throws whatever lands on it up AND out (about 9 blocks out, 3 up) toward the bright edge of the square you aim at when you place it, the way a conveyor is aimed. Works on rats, loose cheese, Moon Cheese (a Cheese Express gizmo), the Giant Wheel, Mobile TNT and grenades; Super Springs raises it. Craft model that leans the way it throws, with a red arrow; icon; paw prop | `blocks.gd` (`ASPRING_*`, `is_angle_spring`, `angle_spring_dir`, `rotate180`), `config.gd` (`ANGLE_SPRING_UP/OUT/KEEP`), `rat.gd`, `match.gd`, `dynamite.gd`, `capture.gd`, `anti_cheat.gd`, `class_defs.gd`, `player_controller.gd`, `gizmo_models.gd` (`_angle_spring`, `_turn`), `paw_props.gd`, `tools/make_icons.py` |
| **Enemy name tags only within 10 blocks** (`Config.ENEMY_NAME_RANGE`; team-mates stay at 20). Line of sight is still needed; Enemy Spotted pings work at any range as before | `config.gd`, `game_session.gd` (`tag_visible`) |
| **Bots and deliveries.** Bots never go for Moon Cheese (with no cheese to fetch they used to gather at the map's middle, where the Celestial Moon Cheese lands: now they mine scrap instead), never end their own team's Cheese Express run by picking the parcel up, and guard it: two bots in three (and any within 8 blocks) walk beside a friendly Express parcel and chase off the nearest enemy within 9 blocks of it | `bot_brain.gd` (`delivery`, `_guard_delivery`, `_retarget`, `_pick_cheese`), `match.gd`, `config.gd` (`BOT_GUARD_*`) |
| **Loading shows the map sooner.** Behind the loading screen the surface round the middle of the map - what the diorama camera can see - is meshed and placed first; caves, the ground under the hills and the far corners follow. The diorama goes live when that front group is in (about a third sooner: 0.6-0.8 s instead of 1.0-1.25 s on the 4-core test machine), and stays up at least `LoadingScreen.MIN_LIVE` (2 s) before the cover lifts | `voxel_world.gd` (`start_prebuild(centre, view_radius)`, `surface_spans`, `prebuild_ready_near`), `loading_screen.gd` (`VIEW_RADIUS`, `MIN_LIVE`), `game_session.gd` |
| Tests `thin_belt_in_low_tunnel`, `angle_spring`, `bots_guard_deliveries`, `loading_surface_first`; `enemy_names_need_sight` extended; conveyor tests moved onto the floor; dev rigs `tests/dev/load_order.tscn` (time to the diorama's view), `style_shot` shots `angle_springs`, `belt_tunnel` | `tests/` |

## Unreleased - Style pass: the craft drawer look everywhere (`printer`)

Following `docs/STYLE_GUIDE.md`: everything looks like rats built it from a craft drawer, and
every gizmo action has an anticipation, a pop and a settle with a craft sound.

| Change | Files |
|---|---|
| **Craft models for block gizmos**: springs (brass coil on balsa, red target on the pad), wall springs (brass frame, rubber pads), TNT (twine bands, cardboard clock, twisted fuse), highways (balsa planks, tape), mouse traps (balsa, paperclip bar, brass spring, bait), Squeaker Pads (kraft base, rubber dome), flypaper, stashes (team tape, brass corners) and nests. Tagged boxes merged into the chunk mesh: no extra draw calls | `scripts/world/gizmo_models.gd` (new), `scripts/world/chunk_mesher.gd` (`_gizmo`) |
| **Conveyors**: kraft belts with ink chevrons; a new belt snaps to the line it touches (turns, feeds, head-on), with a cardboard THWIP and a gold ripple along the line; a quiet roller hum near things riding one | terrain shaders (`belt_ink`), `Match.snap_conveyor`, `belt_line`, `gizmo_juice.gd` |
| **Gizmo juice** (`GizmoJuice`, pooled): springs squash and pop with a BOING; traps CLACK and leave dizzy stars; Squeaker Pads send out a calm ring; decoyed rats blush green; Paperweights THUD-squish their victim flat; White-Out splats; sentries spit paperclip shells; each new gizmo in a Cheese Express run plays the next marimba note up a scale, and a RUBE GOLDBERG bank rings a desk bell with golden confetti; TNT gives a 40 ms camera punch | `scripts/match/gizmo_juice.gd` (new), `match_view.gd`, `player_controller.gd` |
| **Siege machines and sentries in craft**: cannon (kraft barrel, twine, brass rings, dowel wheels), crane (balsa mast, hazard tape), dozer (kraft tracks, brass ram); sentries on taped balsa tripods | `contraption_view.gd`, `menagerie_view.gd` (`_sentry_model`) |
| **Wind-up keys**: every Menagerie machine has a turning brass key and a masking-tape seam (it spins fast while winding up or charging); a Wind-up Decoy carries a key only its own team sees, spinning faster as the fuse runs down | `menagerie_view.gd` (`_wind_key`), `scripts/match/wind_key_view.gd` (new) |
| **Team Stash heap**: your team's stashes wear brass scrap and tin gears that grow LOW, MID, FULL with the team pool (never shown on enemy stashes) | `gizmo_juice.gd` (`_stash_fill`) |
| **Tools**: Pump Gun (kraft tube, brass rings, straw barrel, bottle-cap muzzle, balsa pump) and Tinker Wrench (balsa stick, tape wraps, tin jaw); held gizmos built from the same parts as the placed block, flat pads tipped toward you | `scripts/actors/tool_models.gd`, `paw_props.gd` (`_model`) |
| **First-person arms**: paper tubes folded into facets, with a cream masking-tape cuff, your team's colour as a tape stripe on it, and pink toe beans | `scripts/actors/view_model.gd` |
| **Bot rats are clockwork**: every bot wears a brass wind-up key in its back, turning slowly; players don't. One merged mesh a key, on every graphics level | `wind_key_view.gd` (`follow`), `game_session.gd` (`_attach_sprite`) |
| **Team gates taped up**: a cream masking-tape band round the top edge of each gate (the plastic wrap still shows through); **ladders** get twine lashings where the middle rungs cross the rails; **team blocks** get masking tape folded round each outer corner, like a taped-up box (only corners open on both sides, so a wall is taped at its ends and the team colour stays the body). All in the chunk mesh | `chunk_mesher.gd` (`_team_corners`) |
| **Pickups in craft**: loose scrap is a crumpled twist of brass foil with a tin gear on top (like the Team Stash heap); material and stash parcels are kraft tied with twine both ways. Potato keeps the plain shapes | `match_view.gd` (`_make_pickup`, `_pickup_part`) |
| 11 craft sounds | `tools/make_sfx.py`, `assets/sfx/` (`belt_snap`, `belt_roll`, `boing`, `cannon_load`, `cannon_fuse`, `trap_clack`, `thud_squish`, `splat`, `shell_tink`, `marimba`, `desk_bell`) |
| New materials compiled during loading; Potato skips the extras (shells, confetti, keys, heap); test `gizmo_style`; dev shot `tests/dev/style_shot.tscn` | `game_session.gd`, `tests/test_runner.gd`, `tests/dev/style_shot.gd` |

## Unreleased - Office-printer teleporters (`printer`)

| Change | Files |
|---|---|
| **Teleporters are now little office printers**: the entrance is a scanner (lid propped open, dark glass, feed tray), the exit a printer (output chute and tray with a printed sheet). Cardboard body, team tape, control panel; each pad faces one of four ways (from its cell). Drawn in the chunk mesh, so no extra draw calls | `scripts/world/printer_model.gd` (new), `scripts/world/chunk_mesher.gd` |
| **Status LED** per printer: cyan on a charged entrance, dim while it recharges, magenta-amber on an exit, a calm red pulse (0.7 Hz) after a paper jam. Emissive only, no lights | `scripts/match/teleporter_view.gd` |
| **Fold, scan, print**: stepping on an entrance folds the rat's card in two, then in from the sides, and slips it into the slot (0.35 s) while a green scan bar sweeps the glass (0.15 s), with a fax beep and feed whir. At the exit a folded sheet slides out of the tray (0.12 s) with a zip-clack and 4 paper scraps (none on Potato), and the rat unfolds from it with a pop (0.3 s). Visual only: the trip is still instant on the server | `teleporter_view.gd` (`fold`, `print_out`), `scripts/actors/rat_sprite.gd` (`unfold`), `scripts/match/match_view.gd` (`tele_go`, `tele_arrive`, `tele_no`) |
| **A real origami fold**: the rat's card no longer just shrinks. On the entrance it hops and turns into a printed sheet (the rat on paper with a pencilled edge), then folds like origami: the top half swings down over the bottom (showing the plain paper back), the left half folds over the right, the bottom tucks up into a small packet over the glass, and the packet slips into the slot. At the exit the packet hops off the tray and opens in reverse, bottom first and top last, the paper round the rat falls away and the rat springs past full size and settles. Drawn by a subdivided copy of the card whose creases are folded in the card's own shader (no new shader, warmed up at load) | `scripts/actors/rat_sprite.gd` (`fold_angles`, `unfold_angles`, `origami_mesh`, `_show_origami`), `assets/shaders/rat_rim.gdshader` (`card_uv`, `origami()`), `game_session.gd` (`_warm_shaders`), `tests/test_runner.gd`, `tests/dev/printer_shot.gd` |
| **A slower trip with more to watch**: a teleporter trip now takes 1.5 s and the rat is held still for it. On the entrance the card hops, creases three times like origami (top down, sides in, tucked into an envelope) and slips into the slot, then a scan bar sweeps the glass and back (0.8 s, `Config.TELE_FOLD`). At the exit the printer chugs a folded sheet out of the tray, the envelope pops up, opens crease by crease, springs past full size and wobbles still (0.7 s, `TELE_PRINT`). Server-authoritative (`Rat.printing`, synced in the player's own state and kicks); a respawn ends a trip; nobody can grab a rat mid-trip; if the exit is dug up meanwhile, the rat comes back out of the entrance. Longer sounds: three paper creases, fax beeps and the feed whir going in; chug, zip, clack, two creases and a pop coming out | `scripts/match/match.gd` (`_tele_trip`), `scripts/actors/rat.gd`, `rat_sprite.gd` (`fold`, `unfold`, `fold_scale`, `unfold_scale`), `teleporter_view.gd`, `net_server.gd`, `net_client.gd`, `player_controller.gd`, `grapple.gd`, `tools/make_sfx.py` |
| **Paper jam**: carrying cheese or a Giant Cheese Wheel onto an entrance shows "PAPER JAM! No cheese in the printer!" (or "...No Giant Cheese Wheels in the printer!") in your hand note, turns the LED red, plays a jam buzzer and bounces your card | `scripts/match/match.gd` (`_tele_check`), `match_view.gd` |
| Printer icon and held model; sounds `printer_scan`, `printer_out`, `printer_jam`; the printer materials are compiled during loading | `tools/make_icons.py`, `assets/icons/icons.png`, `scripts/actors/paw_props.gd`, `tools/make_sfx.py`, `assets/sfx/printer_*.wav`, `game_session.gd` `_warm_shaders` |
| Test `printer_teleporter`; dev shot `tests/dev/printer_shot.tscn` | `tests/test_runner.gd`, `tests/dev/printer_shot.gd` |

## Unreleased - Hand-drawn crumple sheets; hold to repeat (`a1-sauce`)

| Change | Files |
|---|---|
| **Damage skin from four hand-drawn crumpled-paper sheets**: each damage step shows the next, more crumpled sheet (blended between steps), drawn straight on the block's faces so the creases look part of the block. Only the folds are drawn (alpha-blended, the sheets' faint all-over grain dropped), so the block keeps its own colour between them on every renderer; the old multiply blend darkened the whole block on the Vulkan renderer Windows uses. The sheets are packed at 256 px, one per colour channel, from the source images by `tools/make_crumple_sheets.py`; each face picks a turn, mirror and shift from the block's seed so neighbours don't match; fades out past 45 blocks. No box grown round the block any more, so no dark fringe against the sky | `assets/fx/crumple_sheets.png`, `assets/shaders/crumple.gdshader`, `scripts/match/crumple_view.gd`, `tools/make_crumple_sheets.py` |
| **Hold to repeat**: hold right mouse (LT) to keep placing blocks (one every 0.22 s), adding chisel bits, or repairing / upgrading with the wrench; hold left (RT) to keep pumping the Pump Gun or whacking a machine with the wrench, each at its own cooldown. Repeats start after 0.3 s and stop after any refusal ("no dirt left") until the button is let go. Digging already repeated; throws, gizmos, gear, abilities and the pantograph stay one per click | `scripts/actors/player_controller.gd` (`_hold_repeat`, `hold_repeat_kind`, `hold_repeat_every`), `Config.HOLD_REPEAT_DELAY`, `HOLD_PLACE_EVERY` |
| Tests `hold_to_repeat` (new), `crumple_overlay` (sheet texture) | `tests/test_runner.gd` |

## Unreleased - Game Setup: Starting scrap slider, Cheese in the ground (`a1-sauce`)

| Change | Files |
|---|---|
| **Starting scrap** slider on the setup page (beside Bot skill): 0-300 scrap for every rat, bots and late joiners too, remembered per mode (default 6; Menagerie 50) | `main_menu.gd` (`StartScrap`, `start_scrap`, `_setting_pair`), `Match.start_scrap()`, `Config.START_SCRAP`, `START_SCRAP_MAX`, `start_scrap_default`, `menagerie.gd` `kit` |
| **Cheese in the ground** tick box beside Moon Cheese (Cheese Race, Scrap Race): untick it for a game where Moon Cheese is the only cheese. One of the two always stays ticked | `main_menu.gd` (`MapCheese`), `Match.map_cheese()`, `Match.setup` |
| Dedicated server flags `--start-scrap N`, `--no-map-cheese` | `scripts/net/dedicated_server.gd`, `docs/MULTIPLAYER.md` |
| Tests: `setup_cheese_and_scrap`; setup-page checks in the smoke test | `tests/test_runner.gd`, `tests/smoke_runner.gd` |

## Unreleased - Shorter machine sight; Mobile TNT spares team walls (`a1-sauce`)

| Change | Files |
|---|---|
| Menagerie machines notice a rat only within 5 blocks (Hounds 7), and keep chasing to 9; the empty-vault hunt (40) and payback on a rat that hit them (14) are unchanged | `Config.MM_SIGHT`, `MM_SIGHT_KEEP` (replace `MM_PREY_RANGE`, `HUNT_RANGE`), `menagerie.gd` `_sight`, `_pick_target` |
| Mobile TNT and the Wind-up Decoy's blast no longer break Team Blocks or damage Team Gates; only placed TNT does | `match.gd` `blast(..., spare_team)`, `dynamite.gd`, `windup.gd`, shop text in `class_defs.gd` |
| Balance chart script works again (Ground Slam settings) | `tools/balance_sheet.py`, `docs/BALANCE.md`, `docs/balance.csv` |
| Tests: sight checks in the Menagerie knockback test, Mobile TNT checks in `moves_and_blasts` | `tests/test_runner.gd` |

## Unreleased - Bots use springs, the Paper Airplane and teleporters (`a1-sauce`)

| Change | Files |
|---|---|
| Route finder: bounce off springs in the world, lay a spring at the foot of a 2-5 high cliff, glide off edges on the Paper Airplane, step through the team's teleporters (not with cheese) | `scripts/actors/bot_path.gd` (`_special_moves`, `kinds`) |
| Bots follow those moves; without a plan they lay a spring at a tall wall instead of pillaring, and glide off lava, chasms and long drops when there is somewhere to land | `scripts/actors/bot_brain.gd` (`_follow_special`, `_spring_up`, `_glide_off`, `_wings`) |
| Bots save for a jetpack or a Paper Airplane (half each) and keep 2 springs (not in a Scrap Race or the Menagerie) | `bot_brain.gd` `_shop`, `Config.BOT_SPRINGS`, `BOT_SPRING_RESERVE`, `BOT_SPRING_RISE`, `BOT_GLIDE_MIN` |
| Tests `bots_plan_with_gizmos`, `bots_use_springs_and_airplane` | `tests/test_runner.gd` |

## Unreleased - Moon Cheese bounces off every spring and belt; slippery ice (`a1-sauce`)

| Change | Files |
|---|---|
| Loose pickups (cheese, scrap, stashes, Moon Cheese) beside a wall spring are batted away like rats, with a hop, and it counts as an Express gizmo; one flying into a wall spring bounces back faster than it came (13 + half its speed, was a flat 9) | `scripts/match/match.gd` (`_pickup_wall_springs`, `Pickup.wall_cd`) |
| Conveyors give loose pickups real velocity (up to belt speed, `CONVEYOR_GRIP`) instead of nudging their position, so they keep it off the end | `scripts/match/match.gd`, `Config.CONVEYOR_GRIP`, `PICKUP_GRIP` |
| Ice: loose pickups keep nearly all their speed (`ICE_GRIP` 0.25 blocks/s each second); rats that let go glide (`ICE_GLIDE` 0.6), fast slides keep 90% more of their speed (`ICE_DRAG` 0.1) and bend more slowly (`ICE_TURN`) | `scripts/actors/rat.gd`, `scripts/core/config.gd` |
| Test `moon_springs_belts_ice` | `tests/test_runner.gd` |

## Unreleased - Shader compile probe, compile-friendly terrain shader (`a1-sauce`)

Why: 23-35 s loads on an AMD Radeon 890M (Windows, OpenGL and ANGLE); see `docs/PERF_AUDIT.md` section 13.

| Change | Files |
|---|---|
| `-- --shader-probe`: times each shader's first draw (colour, shadow and lamp passes), counts the shader cache, writes `user://bench/probe_<date>.txt` and quits | `scripts/ui/shader_probe.gd` (new), `scripts/core/main.gd` |
| Terrain shader: no derivatives inside per-pixel branches (line width worked out once, bump derivatives taken before the detail branch); looks the same | `assets/shaders/terrain.gdshader`; the old one kept for the probe as `assets/shaders/probe/terrain_before.gdshader` |
| Loading stats and the F3 readout use the real clock (Godot's smoothed delta hid multi-second frames); the log lists each loading stage | `scripts/match/game_session.gd`, `scripts/world/voxel_world.gd`, `scripts/ui/perf_readout.gd` |
| Loading warm-up adds the lamp first, then one model or effect group per frame, and logs the slowest steps by name and shader; the loading screen keeps moving on slow drivers | `scripts/match/game_session.gd` (`warm_label`, `warm_summary`), names on the warm-up models in `match_view.gd`, `menagerie_view.gd` |
| Test `shader_probe` | `tests/test_runner.gd` |
| **Windows uses the Vulkan (Mobile) renderer**: no more 20-s loads and shader freezes on AMD's OpenGL driver; falls back to OpenGL where Vulkan is missing; Linux, macOS and web unchanged | `project.godot` (`renderer/rendering_method.windows`) |

## Unreleased - Chalk depth test, Menagerie night budget, warm-ups (`a1-sauce`)

Before / After numbers: `docs/PERF_AUDIT.md` section 12.

| Change | Files |
|---|---|
| Chalk routes are depth-tested only: the see-through tunnel ghost line and its red X copy are gone (`chalk_ghost.gdshader` deleted), so underground chalk never shows on top of a mountain | `scripts/match/chalk_view.gd`, `assets/shaders/chalk_ghost.gdshader` (removed) |
| Big Menagerie nights (16+ machines) think in thirds: each machine runs `_think` every 3rd tick (20 Hz) with its timers caught up, bodies still move every tick; Hound packs counted together every 0.25 s; glue pools look up machines in a 4-block grid | `scripts/match/menagerie.gd`, `scripts/core/config.gd` (`MM_THINK_EVERY`, `MM_THINK_STAGGER_MIN`, `MM_PACK_EVERY`) |
| Machine parts: cylinders merge too (their own plain surface); sentry models merged (only the crate base casts a shadow); every eye halo and every contact blob drawn by one shared MultiMesh each | `scripts/match/menagerie_view.gd` |
| Bots' route search: 120 cells a tick shared by all bots (was 240) | `scripts/core/config.gd` |
| Visual benchmark starts even when Windows PowerShell drops the bare `--` before `--bench` | `scripts/ui/visual_bench.gd` |
| Visual benchmark: the RAM column shows real memory in release builds on Linux, and "-" (not 0) where it can't be read | `scripts/ui/visual_bench.gd` |
| Shader warm-up also draws a Squeak Ping pin, a chalk quad, the Capture the Cheese pedestal / wheel / spotlight / trail, the Paper Airplane, a crystal halo and four 3D label variants | `scripts/match/game_session.gd` (`warm_extras`), `ping_view.gd` (`build_pin`), `chalk_view.gd`, `rat_sprite.gd`, `crystal_glow.gd` |
| No positional shadow atlas (no lamp casts a shadow), `max_lights_per_object` 16, Papercraft 6 crystal lights and 8 eye lights | `project.godot`, `scripts/ui/loading_screen.gd`, `scripts/core/graphics.gd` |
| Crumpled-paper overlay updated in place (cell -> slot, swap-remove): a hit writes one instance, not the whole overlay | `scripts/match/crumple_view.gd` |
| Clouds, backdrop trees and the logo are VRAM-compressed; pixel-art FX sheets stay lossless | `assets/props/cloud_*.png.import`, `tree_*.png.import`, `assets/ui/logo.png.import` |
| Tests `menagerie_night_budget` (new), `crumple_overlay`, `menagerie_chalk_paths` extended; chalk rig shoots a tunnel route from above and inside | `tests/test_runner.gd`, `tests/dev/chalk_shot.gd` |

## Unreleased - Keep the look, cut the cost: commit 2 (`a1-sauce`)

| Change | Files |
|---|---|
| Terrain neighbours baked into the mesh: corner shading, dug flag and four "open beside" bits (cut lines) in `UV2`, water's bank sides in `UV.y`. The 3D block-grid textures, their per-dig re-upload (the 0.12 s stutter) and every grid lookup in the shaders are gone | `scripts/world/chunk_mesher.gd`, `scripts/world/voxel_world.gd`, `assets/shaders/terrain.gdshader`, `terrain_lite.gdshader`, `paper_water.gdshader` |
| Papercraft cut-cardboard corrugation: one parallax step from one height sample instead of a 10-step ray march; detail and cut lines fade by 38 blocks (was 55 / 70) | `assets/shaders/terrain.gdshader`, `scripts/core/graphics.gd` |
| World rats cut from one shared sheet per class and view; team colour, Paper Stock and hat applied by the card shader (hat as a small layer on the head). No baked sheet per class x team x hat x stock | `scripts/actors/rat_sprite.gd`, `assets/shaders/rat_rim.gdshader`, `scripts/match/game_session.gd`, `assets/rats/*.png.import` (mipmaps) |
| Water was already one pass (three wave layers in one shader, lava opaque): its remaining grid reads moved into the mesh instead | `assets/shaders/paper_water.gdshader` |
| Tests `terrain_baked_neighbours`, `rat_cards_shared`; `rat_views` updated; `render_budget` no longer starts emitters outside the scene | `tests/test_runner.gd`, `scripts/match/match_view.gd` |

## Unreleased - Keep the look, cut the cost: commit 1 (`a1-sauce`)

Before / After numbers: `docs/PERF_AUDIT.md` section 11. `a2-sauce` is the Before build.

| Change | Files |
|---|---|
| **Visual switches** (Shift+F3) and the **visual benchmark** (`-- --bench`, or the button on the switches card): avg fps, 1% low, frame ms, GPU ms, draw calls, VRAM per view, per switch and per Graphics level, logged to `user://bench/` | `scripts/core/visual_switches.gd`, `scripts/ui/visual_bench.gd`, `scripts/ui/visual_switch_panel.gd` (new), `game_session.gd`, `main.gd`, `hud.gd` |
| Flowers and tufts (260) and backdrop trees (140) drawn as batched MultiMeshes: about 340 fewer draw calls, same look | `scripts/match/paper_props.gd`, `scripts/match/paper_backdrop.gd` |
| Terrain draws to 165 blocks (the camera still reaches the backdrop and sea) | `scripts/core/graphics.gd`, `scripts/world/voxel_world.gd`, `scripts/match/game_session.gd` |
| Papercraft sun shadows 2048 / 48 blocks; buried chunks cast no shadow | `scripts/core/graphics.gd`, `scripts/world/voxel_world.gd` |
| Paper-break bursts pooled (20 emitters) and merged per frame and cell | `scripts/match/match_view.gd` |
| Tests `visual_switches`, `render_budget`; `paper_props_dig` updated | `tests/test_runner.gd` |

## Unreleased - Blade-Rat City (`a1-sauce`)

- Teammates' name tags now show only within 20 blocks (`Config.TEAM_NAME_RANGE`), so distant names no longer clutter the view. Pings still find far-off teammates.

| Change | Files |
|---|---|
| **Blade-Rat City**, the 15th themed arena (Game Setup > Map, Free Build, Menagerie, online): dark brutalist tenements (roofs up to y 57) on two avenues, two cross streets and tight neon alleys; skywalks on three tiers; the open-sky **Moon Cheese Drop Well** in the middle with four street exits; a level 3 x 3 cyber-sewer under the main avenue with storm-grate ramps and a ladder grate; a checkpoint wall with two wide gates round each base; the full cave pass (15 networks, five biomes, 5 shafts) | `scripts/world/arenas/blade_rat_city.gd` (new), `scripts/world/arenas.gd`, `scripts/world/arena_kit.gd` (biome weights, glass palette names) |
| **Four cyber props** (7 x 7 x 7 microvoxel carvings, Pantograph-sized, mirrored exactly): `vertical_neon_sign`, `cyber_spinner_car`, `noodle_kiosk_vending`, `ac_pipe_cluster`; nine of them dress each half of Blade-Rat City | `scripts/world/microvoxel_props.gd` |
| **Lobby gallery cyber wing**: the four cyber props on pedestals behind the Chisel Art Gallery | `scripts/world/map_generator.gd` |
| **Night arenas** (`Arenas.NIGHT`): indigo sky with the cheese moon, teal haze, moonlight; colours only, no extra lights, so Potato pays nothing. The Menagerie keeps a night arena's sky by day | `scripts/match/game_session.gd`, `scripts/match/menagerie_view.gd` |
| Tests: fifteen arenas; the prop library checks the cyber props and that the lobby shows every signature and cyber prop. Dev: `arena_shot` views for the city, `hud_shot` `LOOK=x,y,z,tx,ty,tz` | `tests/test_runner.gd`, `tests/smoke_runner.gd`, `tests/dev/arena_shot.gd`, `tests/dev/hud_shot.gd` |

## Unreleased - Stutter fixes (`a1-sauce`)

Measured with `tests/dev/stutter_hunt.tscn`; numbers in `docs/PERF_AUDIT.md` section 9.

| Change | Files |
|---|---|
| **Rats and the camera are drawn between physics ticks** (`Rat.draw_pos()`), so they glide on screens faster than 60 Hz instead of stepping. Gameplay still uses `position` | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/actors/rat_sprite.gd`, `scripts/actors/player_controller.gd`, `scripts/match/blob_shadows.gd`, `capture_view.gd`, `menagerie_view.gd` |
| **Rat sprite sheets needed mid-match are made on a worker thread** (a 50-150 ms hitch each before) | `scripts/actors/rat_sprite.gd`, `scripts/actors/hats.gd` |
| Bots look for a nearby stash a few times a second instead of every tick | `scripts/actors/bot_brain.gd` |
| Dev: `Prof` section timer and the `stutter_hunt` rig | `scripts/core/prof.gd` (new), `tests/dev/stutter_hunt.*` (new), `_process` / `_on_fx` wrappers in the views, HUD, world and controller |
| **Frame recorder** (F4, or Settings > Video > Record every match): records every frame's time, the graphics card's time and each hitch with what ran in it, then writes a text log to the frame logs folder (Settings > Video > Open frame logs; a download in the browser) to send in with a stutter report | `scripts/ui/frame_recorder.gd` (new), `scripts/ui/hud.gd`, `scripts/core/inputs.gd`, `scripts/core/config.gd`, `scripts/ui/settings_panel.gd`, `scripts/match/game_session.gd` |
| Tests `rats_drawn_between_ticks`, `rat_sheets_off_thread`, `frame_recorder` | `tests/test_runner.gd` |

## Unreleased - Performance pass and a hardened Potato level (`a1-sauce`)

Findings, per-level targets and what is still open: `docs/PERF_AUDIT.md`.

| Change | Files |
|---|---|
| **Potato for simple hardware**: 3D drawn at 75% and scaled up (the HUD stays sharp), no sun shadows at all, soft blob shadows under rats and machines instead, depth fog and a far plane at 85 blocks, no paper backdrop, particle bursts at 25% with no secondary scraps or star trails, MSAA off, smaller remesh batches placed 2 chunks a frame. All live-switchable | `scripts/core/graphics.gd`, `scripts/match/blob_shadows.gd` (new), `scripts/match/game_session.gd`, `scripts/core/config.gd`, `scripts/actors/player_controller.gd`, `scripts/world/voxel_world.gd` |
| **Every level, no visual change**: shadows off on particles, smoke, trails, tracers, moon craters, staples and ping cards; crystal and machine-eye lights fade out with distance (still no shadows); shared meshes and materials for smoke, chips, tracers, carried cheese and tinted effects; finished chunks placed a few per frame instead of all at once; the crumb trail skips crumbs already gone; crystal lights re-sort only when a glow block changes; machines re-route at staggered times and idle sentries scan 10 times a second instead of every tick | `scripts/match/match_view.gd`, `menagerie_view.gd`, `menagerie.gd`, `capture_view.gd`, `ping_view.gd`, `crystal_glow.gd`, `crumb_trail.gd`, `fx_sprite.gd`, `scripts/actors/rat_sprite.gd`, `scripts/world/voxel_world.gd` |
| **Performance readout** (F3, or Settings > Video): fps, frame time, worst frame, draw calls, objects, lights, shadow casters and 3D scale in the top-left corner | `scripts/ui/perf_readout.gd` (new), `scripts/ui/hud.gd`, `scripts/core/inputs.gd`, `scripts/ui/settings_panel.gd` |
| **Sound caps**: the same sound can't restart within 0.05 s or play more than 3 copies at once, so sentry volleys and TNT chains don't crackle | `scripts/core/sfx.gd` |
| HUD texts rebuilt only when they change; mipmaps on the paper prop cut-outs and the logo (their materials already asked for them) | `scripts/ui/hud.gd`, `assets/props/*.png.import`, `assets/ui/logo.png.import` |
| Test `perf_levels` | `tests/test_runner.gd` |

## Unreleased - Notification and ping cleanup (`a1-sauce`)

From the marked-up `docs/NOTIFICATION_AND_PING_AUDIT.md`. Full list of what is left in `docs/HUD_MESSAGES.md`.

| Change | Files |
|---|---|
| **No floating words in the world**: RELAY!, +N scrap, HOT!, SNAP!, SQUEAK!, DECOY!, BONK!, BLOCKED!, BOING!, WHEE!, FIXED, SQUISH!, teleporter Entrance/Exit, CAT!, METEOR!, the moon and Express bank numbers, the Express ×N, WHEEL!, KNOCK n/4 and (hoarse...) are now a sound plus a small paper effect. Only the `!!` over a lit TNT fuse or Wind-up Decoy is left, and it hides behind walls and past 28 blocks. The Express combo tag hides behind walls too | `scripts/match/match_view.gd` |
| TNT tosses no longer play the gloves' WHEE (the duplicate `throw` branch is now `tnt_toss`); a cannon BULLSEYE plays a cheerful chime with confetti; Class Roulette plays one chime instead of one per rat | `scripts/match/match_view.gd`, `scripts/match/dynamite.gd`, `scripts/match/extras.gd` |
| Capture the Cheese: the through-wall `x2 PAWS` badge and the `WHEEL TAKEN!` marker are gone (the helper lines show Team Haul); "Your own wheel has to be home" shows once each time the carrier gets home, "You've got the wheel!" once per match | `scripts/match/capture_view.gd`, `scripts/match/capture.gd`, `scripts/ui/hud.gd` |
| Cat Attack and Meteor Shower warn only with their shadow or red ring and a sound: no `CAT!` / `METEOR!` edge arrows, no map-wide SQUISH lines (cat or paperweight) | `scripts/match/cat_attack.gd`, `scripts/match/meteors.gd`, `scripts/match/paperweights.gd` |
| **Moon Cheese icons**: a small gold disc with stars for the 2-point centre cheese and a crescent for a side cheese replace the floating text labels; they grow a little with distance | `scripts/match/match_view.gd` |
| **Squeak pings** show once (the 3D paper pin; the extra HUD edge arrow is gone), and `Enemy Spotted!` stops following the enemy once no one on the pinning team can see it | `scripts/ui/hud.gd`, `scripts/match/pings.gd` |
| **Calmer motion** (seizure safety): the meteor ring eases in instead of jittering at ~3 Hz, the Moon Cheese landing ring settles once instead of pulsing at 2 Hz, and a machine that is hit squashes briefly instead of flashing white | `scripts/match/contraption_view.gd`, `scripts/match/match_view.gd`, `scripts/match/menagerie_view.gd` |
| **Clear centre**: the Setup countdown shows only 3, 2, 1; Menagerie's KNOCKED BACK TO BASE banner moved into the spectator tag (`KNOCKED OUT - BACK IN N s`), and "Protected for N s" is a small shield by the ID card | `scripts/ui/hud.gd` |
| **Shorter match start**: one line per mode, all extras on one `MODIFIERS:` line, a one-line Setup Phase note; the server's second Menagerie intro is gone | `scripts/ui/hud.gd`, `scripts/match/menagerie.gd` |
| **Fewer sticky-note lines**: cut "+N banked", "Paws full", the "Carrying cheese" context text, pocket-switch tips, star / pocket / paint lines, EXPRESS DELIVERY (1-2 gizmos: chime only), the lava/trap/squeaker/scout-caught/ready-vote/colony-ready/FINAL FRENZY/sentry-upgrade/lava-stopped/FLASH FREEZE! lines; the three Menagerie loose-cheese lines are one; decoy and stash lines go to the owning team only. The Settings > Video "Event alerts" box is gone (nothing left for it to hide) | `scripts/match/*.gd`, `scripts/ui/hud.gd`, `scripts/ui/settings_panel.gd`, `scripts/core/config.gd`, `scripts/actors/player_controller.gd` |
| **Personal messages go to your hand note**: `Match.tell(rat, text)` / `Match.notice` (online `_s_notice` to that player only) for the first lava touch, teleporter and machine refusals, and the pause menu's Respawn / Flight / Spectate / Ready results | `scripts/match/match.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/ui/hud.gd` |
| **End-of-match text on the Results screen**: how a Menagerie match ended, "An admin ended the match." and new hats and Paper Stocks (`Match.end_note`, `Match.unlocked`) instead of toasts hidden behind it | `scripts/ui/results_screen.gd`, `scripts/match/game_session.gd`, `scripts/match/menagerie.gd`, `scripts/net/admin.gd` |
| **Team-only stays team-only online**: the server sends each team only its own toasts and markers (`NetServer.team_only`); Setup `Trap!` markers clear when the wall drops | `scripts/net/net_server.gd`, `scripts/match/setup_phase.gd` |
| Tests: `notification_cleanup` (new: hand notes, team filtering, ping sight, no hazard markers, Trap! cleared at GO, the once-per-visit wheel hint, the squash, moon icons, float range); `meteor_shower`, `cat_attack`, `teleporters` updated | `tests/test_runner.gd` |

## Unreleased - Safety fixes, Ground Slam and the notification audit (`a1-sauce`)

| Change | Files |
|---|---|
| **No blinking cheese** (seizure safety): the Moon Cheese's last 5 s no longer toggle it on and off; it fades calmly instead (shrinks to half, its halo and marker dim; `Config.MOON_FADE`, was `MOON_FLICKER`). The Cheese Express pulse and Capture the Cheese helper lines and stalemate icon are steady or slow; nothing on any cheese strobes. Also outside cheese: a jammed sentry's head no longer blinks at 5 Hz, it droops and sways slowly | `scripts/match/match_view.gd`, `scripts/match/capture_view.gd`, `scripts/core/config.gd`, `scripts/match/moon_cheese.gd`, `scripts/match/menagerie_view.gd` |
| **Ground Slam**: jump, double jump, then press jump a third time in mid-air (Space Space Space / A A A). The rat drops fast (at least 12 blocks/s, 1.5x gravity, glider kept shut) and the landing gives the block below a dig hit; in the Menagerie it also hurts machines within 2.5 blocks (20 at the centre, half at the rim) and knocks them back (bosses barely). The old automatic pound on any full double jump is gone. Help, tutorial and control docs updated | `scripts/actors/rat.gd`, `scripts/match/match.gd`, `scripts/match/menagerie.gd`, `scripts/core/config.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/help_view.gd`, `scripts/match/tutorial.gd` |
| **Mushroom boosts** no longer float "SHROOM BOOST!" over anyone (friend or foe); just the soft pop. Your own boost still shows on the stamina bar | `scripts/match/match_view.gd` |
| **Celestial Moon Cheese** moved from Extras to the **Modifiers** row of Game Setup (still on by default, still remembered, solo and hosted) | `scripts/ui/main_menu.gd` |
| The chalk path's **tunnel-mouth arrow and dotted ring** are gone (visual clutter); the see-through dotted line simply ends | `scripts/match/chalk_view.gd` |
| **Crumpled-paper damage skin** rewritten to look like soft white crumpled paper (from the reference photo): long diagonal flat facets with crisp creases, white with pale grey shading and no dark outlines, see-through at first and more crumpled and opaque until the block breaks. Fixed the pattern sliding with the camera (it read the view-space normal), streaks on most blocks (an operator-precedence bug made the seed huge), and a skin floating round carved blocks (it now hugs what is left). 0.008 clear of the faces, no z-fighting, nothing animates | `assets/shaders/crumple.gdshader`, `scripts/match/crumple_view.gd`, `tests/dev/crumple_shot.tscn` |
| `docs/NOTIFICATION_AND_PING_AUDIT.md`: every banner, floating text, 3D ping, edge marker and sticky-note line, with a recommendation each, for review before anything else is cut | `docs/` |
| Tests: `moves_and_blasts` (two presses no slam, three presses slam), `ground_slam_splash` (new), `moon_idle_fade` (steady fade), `crumple_overlay` (seeds, carved fit, model-space normals), smoke (Moon Cheese under Modifiers, on by default, solo and hosting) | `tests/` |

## Unreleased - Tilt-shift diorama loading screen (`a1-sauce`)

| Change | Files |
|---|---|
| The loading screen is a **tilt-shift miniature diorama**. While the map is built or arrives from the host it shows a picture of the arena kept from an earlier load (or warm graph paper for a generated map); once the middle of the map is meshed (it is now meshed first) it crossfades into the live world through a narrow 26-degree camera looking 40 degrees down, gliding slowly round the centre landmark; when the match is ready the camera flies down into your rat's view and the cover fades off the game (and its HUD). The diorama has a view of its own, so the game behind the cover is untouched | `scripts/ui/loading_screen.gd`, `scripts/match/game_session.gd`, `scripts/core/main.gd`, `scripts/world/voxel_world.gd` |
| Screen-space tilt-shift: a sharp band across the middle 35%, blur rising to the top and bottom, a little more saturation and warm contrast, a soft warm vignette. 9-tap blur on Papercraft, 5 on Papercraft Lite and Smooth, none on Potato (framing and vignette only) | `assets/shaders/tilt_shift_diorama.gdshader`, `scripts/core/graphics.gd` |
| The corners only: a taped cream ruled index card bottom left (the map's name, seed and mode, the stage - Building Arena, Carving Caves, Mirroring World, Folding the Paper, Syncing - and a progress bar) and a tilted sticky note of tips bottom right (Moon Cheese, Cheese Express, Pantograph, Chisel, Squeak Ping, Menagerie...) | `scripts/ui/loading_screen.gd`, `scripts/world/map_generator.gd`, `scripts/world/arenas.gd` |
| Test `loading_diorama`; `tests/dev/loading_shot.tscn` shoots each step on every Graphics level (and as an online joiner) and prints the frame times | `tests/` |

## Unreleased - Maps, caves and the microvoxel kit (`a1-sauce`)

From the six reference blueprints. Four new 180-degree mirrored arenas (14 in all), a cave
overhaul for every arena, a carved prop library and Moon Cheese landing pads.

| Change | Files |
|---|---|
| **Rat Metropolis**: a cobbled city - a boulevard and cross streets made for conveyor runs, hollow brick and stone tenements (2-4 storeys, ladders through every floor, dens on the landings, walkable roofs), matchbox skybridges, a clocktower and a tin-can water tower, the Grand Cheese Plaza (gold mosaic ring, carved fountain and signpost, Cheese-King statue, lantern arches, market stalls, open centre pad), street-grate storm-drain catacombs into the caves, tin-can citadel bases with two wide gates | `scripts/world/arenas/rat_metropolis.gd` |
| **The Cheese Moon**: a porous cheese-rock crust; a terraced Meteor Impact Crater in the middle (open floor for the Moon Cheese, two road ramps out), Swiss-cheese craters (two sinkholes with ladders down to crystal pockets), hollowed mesas with arches and dens, a canyon with Swiss-cheese bridges, a moonbase dome, solar panels and a radio mast, a wrecked lunar lander and moon rover (dens) | `scripts/world/arenas/cheese_moon.gd` |
| **The Bedroom**: a giant bed (blanket top 16 up, pleated blanket ramp, a ladder up a leg, headboard lookout, dust-bunny hollow under it), a dresser with drawers pulled out in steps (sock-drawer dens), a desk-lamp overlook, a hardcover book stack (den inside), toy-block towers and a ruler bridge, a shoebox den, a toy chest, the woven rug in the middle, baseboard mouse-holes into a joist crawlspace that joins the caves. Furniture insides are painted blocks you can tunnel and chisel through | `scripts/world/arenas/the_bedroom.gd` |
| **The Office Desk**: inbox-tray bases, stacked kraft boxes (dens, a lookout), a stapler, a tape dispenser, a pencil cup, a monitor riser overpass with Post-it ramps, keycap stepping stones, a hollow coffee mug den, a file organizer with den slots, binder-clip arches, flat rimmed cable-tray highways, the teal cutting mat in the middle, desk grommets down to the caves | `scripts/world/arenas/the_office_desk.gd` |
| The four are in `Arenas.LIST`, so they appear in Game Setup > Map, Free Build, the Menagerie and hosted games; screenshot views | `scripts/world/arenas.gd`, `tests/dev/arena_shot.gd` |
| **Cave overhaul** on every arena: 15 networks per half on three tiers (upper crawlspaces, mid grand caverns 7-12 wide looped by 3 x 3 tunnels with 1-2 level conveyor arteries, a deep abyssal tier), 4-5 marked ladder shafts (lantern arches over three), four dry crystal-lit undersea pockets on the Volcanic Ocean, and five biomes seeded per room and weighted by theme: Crystal Geode, Glowing Mushroom Grotto, Flooded Cistern, Collapsed Rat Mine, Obsidian & Magma Chasm | `scripts/world/arena_kit.gd`, `scripts/world/arenas/ocean.gd` |
| **Microvoxel prop library**: six signature carved props (Cheese-King statue, shrine and altar, bevelled arch and lantern, furniture set, fountain and signpost, trim / gargoyle / mosaic) and their modular pieces, all within the Pantograph's 9 x 9 x 9; `ArenaKit.stamp_microvoxel_prop(id, origin, rotation_steps)`; carvings turn round with the half copy (microvoxels to 6 - mx, my, 6 - mz) | `scripts/world/microvoxel_props.gd` (new), `scripts/world/arena_kit.gd`, `scripts/world/map_generator.gd` |
| Props placed on every arena (8-12 a half): shrines flanked by arches in settlements, furniture, gargoyles and mosaics in dens and hideouts, arches over runs and shafts, statues in the caverns; the lobby's **Chisel Art Gallery** shows all six on labelled pedestals beside a free Chisel and Pantograph | `scripts/world/arena_kit.gd`, lobby |
| **Moon pads**: every arena keeps the centre column open to the sky (a pad over liquid) and lays 3-4 mirrored open-sky 3 x 3 side pads a half that a rat can reach; side Moon Cheese drops use them. The cabin's chimney became an open flue and the basement's bongs moved off the middle so the centre is reachable | `scripts/world/arena_kit.gd`, `scripts/world/arenas.gd`, `scripts/match/moon_cheese.gd`, `scripts/match/match.gd`, `cabin.gd`, `basement.gd` |
| A carrying bot no longer detours for cheese on another level (it dug after buried cheese on some seeds) | `scripts/actors/bot_brain.gd` |
| Tests `arena_cave_networks`, `arena_microvoxel_props`, `microvoxel_prop_library`, `arena_moon_pads`; the arena tests run on all 14; `moon_spots` checks the centre pad height | `tests/test_runner.gd`, `tests/smoke_runner.gd` |
| Docs: `docs/ARENAS.md` (caves, biomes, props, pads, the four arenas, checks), `docs/DEV_GUIDE.md` | `docs/` |

## Unreleased - Celestial Moon Cheese (branch `feat/celestial-moon-cheese`)

Cut from `a1-sauce` and merged back into it, with `chore/fast-check-gate`. `Net.PROTOCOL` 20.

| Change | Files |
|---|---|
| **Celestial Moon Cheese**: sizzling cheese falls from the sky in Cheese Race and Scrap Race - the Main Celestial Cheese always at dead centre (2 cheese, 2x Cheese Express bonus) and a Side Moon Cheese on each team's half (1 cheese, 1.5x), on spots that vary with the seed and mirror 180 degrees. First drop at 45 s (30 s after a Setup Phase), then every 60 s, one per spot; a 3 s golden landing ring, whistle and `CELESTIAL MOON CHEESE INBOUND!` first | `scripts/match/moon_cheese.gd` (new), `scripts/match/match.gd`, `scripts/core/config.gd` |
| **Gizmos only**: paws get a `HOT!` steam puff, Grapple Gloves and bonks can't move it; springs, wall springs, conveyors, Impulse Grenades, TNT blasts (no damage to it) and cannon barrels can. It bounces out of lava and re-drops at its spot if knocked out of the map | `scripts/match/match.gd`, `scripts/match/cheese_express.gd`, `scripts/match/grapple.gd`, `scripts/match/siege.gd` |
| **Banks through Cheese Express** into either base: `CELESTIAL MOON CHEESE! +2 PTS • +N SCRAP`, `MOON CHEESE BANKED! +1 PT • +N SCRAP`, or `MOON CHEESE HIJACKED!` when the enemy side's moon lands in your base; cosmic fanfare and vault confetti | `scripts/match/cheese_express.gd`, `scripts/match/match_view.gd` |
| **Single-block snapping and idle fade**: every drop lands on the centre of one voxel column (the centre one at (63.5, 63.5); side spots mirror block for block, `127 - x, 127 - z`), so one conveyor or spring there takes it. A moon cheese no gizmo touches within 30 s of landing crumbles away, flickering for its last 5 s; its first gizmo (Express State) cancels that for good. The timer is synced to every player | `scripts/match/moon_cheese.gd`, `scripts/match/match.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/match/match_view.gd`, `scripts/core/config.gd` |
| Look: cratered glowing amber moons with star trails and a through-wall marker, golden landing rings (a skylight ring under a roof) | `scripts/match/match_view.gd`, rig `tests/dev/moon_shot.tscn` |
| Setup page Extras checkbox "Celestial Moon Cheese" (on by default, remembered), dedicated server `--no-moon` or `--mutators no_moon` | `scripts/ui/main_menu.gd`, `scripts/net/dedicated_server.gd` |
| Tests `moon_spots`, `moon_drops_on_time`, `moon_paws_and_gizmos`, `moon_lava_and_bounds`, `moon_banking`, `moon_idle_fade`, `moon_extras_toggle`; `new_match()` keeps moons off for older tests | `tests/test_runner.gd` |

## Unreleased - `a1-sauce` (everything together)

`feat/capture-the-cheese` (with Cheese Express) and `feat/menagerie-chalk-pathing` merged into one branch.

| Change | Files |
|---|---|
| Merge: White-Out canisters and Impulse Grenades share the dynamite fuse code (an Impulse Grenade still counts for Cheese Express); `Net.PROTOCOL` 19 | `scripts/match/dynamite.gd`, `scripts/match/match.gd`, `scripts/net/net.gd` |
| A **Paperweight** squish knocks a Giant Cheese Wheel loose in Capture the Cheese; test `ctc_paperweight_drops_wheel` | `scripts/match/paperweights.gd`, `tests/test_runner.gd` |
| **Every hit knocks cheese loose**: `Match.knock_loose(r)` is the one rule (one cheese, plus a Giant Wheel in Capture the Cheese) for enemy bonks, mouse traps, Paperweights, blasts, cannonballs, the wrecking ball and machine hits, and now also a Cheese Decoy's stink and a Scrap Cannon splash; test `hits_knock_cheese_loose` | `scripts/match/match.gd`, `scripts/match/siege.gd`, `scripts/match/paperweights.gd`, `scripts/match/menagerie.gd` |
| Capture the Cheese **knock counter**: an enemy Impulse Grenade adds a knock to a wheel carrier ("Knocks n/4" on the ID card, "KNOCK 2/4" over their head); 4 inside 10 s shake the wheel loose. Own-team grenades don't count. **Lava** keeps the wheel on the first bounce and spills it on the second touch, like cheese; test `ctc_impulse_knocks_and_lava` | `scripts/match/capture.gd`, `scripts/match/match.gd`, `scripts/ui/hud.gd`, `scripts/match/match_view.gd`, `scripts/core/config.gd` |

## Unreleased - Capture the Cheese (branch `feat/capture-the-cheese`)

| Change | Files |
|---|---|
| **Capture the Cheese**, a fifth mode: each base pedestal holds a Giant Cheese Wheel with a team-colour wax rind. Touch the enemy wheel to hoist it, carry it onto your own pedestal while your wheel is home to score. First to 3 (1-10). No loose cheese spawns; scrap still funds defences and breach tools | `scripts/match/capture.gd` (new), `scripts/match/capture_view.gd` (new), `scripts/match/match.gd`, `scripts/core/config.gd` (`CTC_*`) |
| **Team Haul**: a carrier moves at 45% alone, 65% / 80% / 92% with 2 / 3 / 4+ rats within 3.5 blocks; half-strength dash, crumb and confetti trail, a pulsing marker every 2.5 s, an `x2 PAWS` badge with helper lines; no teleporters | `scripts/match/capture.gd`, `scripts/actors/rat.gd` |
| **Heavy Shove** (G / hold L3 while carrying): rolls the wheel 5-6 blocks forward onto springs, conveyors or a teammate | `scripts/match/capture.gd` |
| **Drops and returns**: bonks, traps, blasts, the cat paw, siege hits and lava knock the wheel loose (2 s lockout for the old carrier). A defender touching their dropped wheel snaps it home; untouched it returns after 20 s | `scripts/match/capture.gd`, `scripts/match/match.gd`, `scripts/match/cat_attack.gd`, `scripts/match/siege.gd` |
| **Anti-stalemate**: when both wheels have been held for 45 s, both get a through-wall spotlight and carriers lose dash stamina | `scripts/match/capture.gd`, `scripts/match/capture_view.gd` |
| **Bots** split into offense, escort (hug the carrier, intercept chasers) and defense (guard the pedestal, return the wheel) | `scripts/bots/bot_brain.gd` |
| Setup page mode button, `--mode capture_the_cheese` on dedicated servers, server list, scoreboard and ribbon line, results tallies (Wheels captured / returned), Cheese Rain drops scrap in this mode; `Net.PROTOCOL` 18 | `scripts/ui/main_menu.gd`, `scripts/net/dedicated_server.gd`, `scripts/ui/server_list.gd`, `scripts/ui/hud.gd`, `scripts/ui/results_screen.gd`, `scripts/match/extras.gd`, `scripts/net/` |
| Tests `ctc_setup`, `ctc_grab_and_team_haul`, `ctc_setup_phase_blocks_grab`, `ctc_heavy_shove`, `ctc_drop_and_return`, `ctc_scoring`, `ctc_stalemate`, `ctc_net_sync`, `ctc_bots_play`; screenshot rig `tests/dev/capture_shot.tscn` | `tests/`, `docs/` |

## Unreleased - Cheese Express (branch `feat/cheese-express`)

| Change | Files |
|---|---|
| **Cheese Express**: the first Spring, Wall Spring, Conveyor, Impulse Grenade shove or Scrap Cannon that moves a loose cheese puts it in Express State (no time limit). It glows gold, trails paper confetti, wears a `48m × 4` combo tag and chimes a tone higher for each new gizmo. Each gizmo counts once (a connected conveyor run is one). Landing in **either** base banks it at once for that team, with bonus scrap for its pool: `clamp(round(max(1, round(net distance / 8)) × (1 + 0.5 × min(gizmos, 8))), 2, 60)`, distance measured straight from where it went Express (loops earn nothing). A rat picking it up (or yanking it with Grapple Gloves) ends the streak | `scripts/match/cheese_express.gd` (new), `scripts/match/match.gd`, `scripts/match/siege.gd`, `scripts/match/dynamite.gd`, `scripts/match/grapple.gd`, `scripts/core/config.gd` (`EXPRESS_*`) |
| **Cannons fire loose cheese**: a cheese dropped on top of a Scrap Cannon goes out with the gunner's next shot, free, instead of a ball | `scripts/match/siege.gd` (`barrel_cheese`) |
| **Callouts** on the sticky note: EXPRESS DELIVERY! (1-2 gizmos), TRICK SHOT! (3-4, vault confetti), RUBE GOLDBERG! (5+, mini fanfare), PIPELINE HIJACKED! (the other team's delivery) | `scripts/match/cheese_express.gd`, `scripts/match/match_view.gd`, `docs/HUD_MESSAGES.md` |
| **CHEESE ENGINEER** ribbon (top priority): the most Express bonus scrap for your own team, 10 or more | `scripts/match/ribbons.gd`, `docs/CONTROLS.md` |
| Online: express pickups carry their gizmo count and distance in the snapshot; `Net.PROTOCOL` 17 | `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/net/net.gd` |
| Tests `express_math`, `express_gizmos`, `express_bank_and_hijack`, `express_reset_and_sync`; screenshot rig `tests/dev/express_shot.tscn`; a loading-screen tip | `tests/`, `scripts/ui/loading_screen.gd`, `docs/GAME_DESIGN.md`, `docs/BALANCE.md`, `docs/DEV_GUIDE.md` |

## Unreleased - fast check gate (branch `chore/fast-check-gate`)

| Change | Files |
|---|---|
| `tools/check.sh --fast`: the inner-loop tier. Runs only `FAST`, a list of 70 quick, deterministic unit cases over the core systems (about 1,100 checks in 11 s, headless, no xvfb, no smoke, no multiplayer). The default `tools/check.sh` is unchanged. Both end with `==== FAST\|FULL gate: PASS\|FAIL (N s) ====`; an unknown flag prints the usage and exits 2; the Godot path is the first non-flag argument, `$BW_GODOT` or `godot`. The runner now refuses a `FAST` name that is not a registered test and exits 1 when `BW_TEST` names a test that does not exist, so a renamed case fails the fast gate loudly | `tools/check.sh`, `tests/test_runner.gd` (`FAST`, `BW_TEST=@fast`), `docs/DEV_GUIDE.md` |

## Unreleased - Menagerie chalk pathing (branch `feat/menagerie-chalk-pathing`)

Branched from `feat/paper-office-ui-theme`.

| Change | Files |
|---|---|
| **Paperweight Ceiling Trap** (Gizmos, 7 scrap for two): hung under any block (aim at its underside). An enemy rat, bot or machine walking underneath - within 4 blocks, nothing in between - brings it down fast; whoever it passes is squished flat the Cat Attack way: 1.5 s stun, and in PvP one cheese dropped; a machine takes 40 (a hound dies) and the trapper gets the kill. It rests 0.8 s on the floor, then clicks and whirs back up to the ceiling over 10 s. Your own team walks under it freely. Dig it up like any placed trap. Moving weights are in the snapshot, so clients see the drop | `scripts/match/paperweights.gd`, `scripts/match/paperweight_view.gd`, `scripts/world/blocks.gd`, `scripts/match/match.gd`, `scripts/core/config.gd`, `scripts/match/game_session.gd`, `scripts/net/*`, `scripts/actors/paw_props.gd`, `tests/test_runner.gd` (`paperweight_trap`) |
| **White-Out Repair Canister** (Gizmos, thrown, 6 scrap for two): flies like an Impulse Grenade, passes rats and bursts on the first thing it hits. Every cracked block, cracked Team Gate and blasted stash in the 3x3x3 patch is as new, and a battered Menagerie sentry gets 60 hp back ("FIXED x4"). Repairs only: it builds nothing and never damages | `scripts/match/dynamite.gd`, `scripts/match/match.gd` (`whiteout_splash`), `scripts/match/contraption_view.gd`, `scripts/match/match_view.gd`, `tests/test_runner.gd` (`whiteout_canister`) |
| **Crumpled Paper damage overlay**: a damaged block, gate or stash wears a crumpled-paper skin whose creases deepen with every hit, so block health reads at a glance. One `MultiMesh`, cleared when the block changes or a White-Out mends it. Replaces the single flat crack box | `scripts/match/crumple_view.gd`, `assets/shaders/crumple.gdshader`, `scripts/match/match_view.gd`, `tests/test_runner.gd` (`crumple_overlay`) |
| **Stapler Sentry** (Gizmos, Menagerie only, 45 scrap, three a colony): fires staples that pin lightweight machines (clampers, hounds, pouncers, foxes, inklings, clockwork rats) to the floor for 1.5 s; tiers 2 and 3 (75 / 150 scrap with the wrench) staple two then three machines a volley, further and faster, and pin 2 s at tier 3. Heavy machines only take the damage (4 / 5 / 6) | `scripts/match/menagerie.gd` (`STAPLE_TIERS`, `_fire_staples`), `scripts/actors/automaton.gd` (`pinned`, `is_light`), `scripts/match/menagerie_view.gd`, `scripts/world/blocks.gd`, `tests/test_runner.gd` (`stapler_sentry`) |
| **Magnet** (Gear, 12 scrap): press Tab and every loose scrap and dropped cheese within 6 blocks flies straight to you (picked up on arrival; no Relay Boost), and metal machines near you are tugged a step toward you and knocked off balance (bosses half) - pull them onto a pitfall or under a paperweight. 0.9 s pull, 5 s recharge. Works online (input flag bit 64) | `scripts/actors/rat.gd`, `scripts/match/match.gd` (`_magnet`), `scripts/match/class_defs.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `tests/test_runner.gd` (`magnet_gear`) |
| Four new icons (paperweight, White-Out, stapler sentry, magnet) in the generated sheet; papercraft paw props for the three gizmos; `Net.PROTOCOL` 17 (new block ids, stick flag, `pw` snapshot key); the Menagerie workshop now lists three sentries | `tools/make_icons.py`, `assets/icons/icons.png`, `scripts/ui/icon_sheet.gd`, `scripts/actors/paw_props.gd`, `scripts/net/net.gd`, `tests/dev/newgizmos_shot.*` |
| **Nests are three times as tough**: an automaton nest takes 42 dig hits to wreck (`Config.MM_SPAWNER_HITS`; was 14), about 10 s for a Digger, still bursting into 14 scrap. Cracks and the hits counter scale with the new total | `scripts/core/config.gd`, `tests/test_runner.gd` (`menagerie_mode`), `docs/MECHANICAL_MENAGERIE.md` |
| **Chalk pathing** (day phase): from every nest a dashed hand-drawn chalk line on the floor shows the exact route tonight's machines will take to the vault, worked out with the machines' own route field. One route a nest, redone 0.4 s after the last block or gadget change, the field rebuilt a slice a frame and one nest traced a frame (no frame spikes; nothing computed when nothing changes, nothing at night). Cream chalk in the open (hugs the floor, steps up single blocks, curves round corners, a down arrow on 2-4 block drops); in tunnels and caves the dashes run on the tunnel floor with a faint see-through dotted line and a tunnel-mouth arrow at the surface; **gold** across traps, sticky paper, squeakers and pitfalls (the machines walk into them: the killbox is live); **red** with a red **breach X** on the team block, gate or sentry the machines chew first when the colony is walled in. One `ArrayMesh`, two shaders; at dusk the chalk blows away like dust | `scripts/match/chalk_paths.gd`, `scripts/match/chalk_view.gd`, `assets/shaders/chalk.gdshader`, `assets/shaders/chalk_ghost.gdshader`, `scripts/match/menagerie_view.gd`, `tests/test_runner.gd` (`menagerie_chalk_paths`), `tests/dev/chalk_shot.*`, `docs/DEV_GUIDE.md`, `docs/MECHANICAL_MENAGERIE.md` |

## Unreleased - Paper & Office-Supply UI theme (branch `feat/paper-office-ui-theme`)

Every menu, overlay, dialog and HUD element is reskinned from dark-brown wood to the Art &
Office-Supply Papercraft kit: dark ink `#241C15` on light paper (cream `#FAF4E6`, manila
`#E9D4B0`, sticky yellow `#F6DF6F`), chunky sans-serif type, tape, clips and stickers. The
pixel-art Burrow Wars logo is unchanged.

| Change | Files |
|---|---|
| **One global theme**, `res://assets/ui/paper_office_theme.tres` (set as `gui/theme/custom`), generated from `UiKit.build_theme()` by `tools/make_paper_theme.tscn`. StyleBoxTexture presets: Kraft Cardboard, Cream Ruled Index Card, Yellow Sticky Note, White Graph Paper, Teal Cutting Mat, Manila Folder (and coloured folder tabs), Green Rubber-Stamp button, Red Sticker close button. Fonts: Fredoka (headings, buttons) and Nunito (body), both SIL OFL 1.1, credited in Credits | `assets/ui/`, `assets/fonts/`, `scripts/ui/ui_kit.gd`, `tools/make_paper_theme.*`, `project.godot`, `scripts/ui/credits.gd` |
| Kit art sliced into `assets/ui/office_supply/`: six panels, card / sticky / kraft / manila / graph buttons, chips, six folder tabs, eight file flags, tape, binder clip, paperclip, brass brad, gold and outline stars, coaster, stamp frame, red sticker, keycap, check boxes, ink arrows | `assets/ui/office_supply/`, `docs/ASSET_LICENSES.md` |
| **HUD** (all modes): the centre holds only a crisp white crosshair. Bottom centre, above the pockets: a cream **context & trigger strip** (`Grass (1/2) • RMB Place dirt`) and a horizontal **stamina bar** (orange, pink on a mushroom boost). No full-width slab: a taped **kraft class ID card** with a paperclipped **scrap chit**; the four **pocket cards** under manila index tabs (`2 ★ Favs` is a yellow Post-it, the pocket in hand a lifted ruled card); two round **cardboard coaster badges** for the ability and gear keys. The scoreboard is masking-taped cardstock tags with brass brads. The bottom HUD hides while the Workshop, Manage Pockets or Pause is open | `scripts/ui/hud.gd`, `scripts/ui/stamina_bar.gd` (was `stamina_arc.gd`), `scripts/ui/radial_badge.gd` |
| **Workshop**: a kraft clipboard with a binder clip; SHOP / TEAM STASH / CLASS as staggered yellow, blue and peach folder tabs; your scrap on a gold tag; a red-sticker Close; **Recommended** as three taped yellow Post-its; category chips as manila index tabs; cream ruled item cards with gold ★ star stickers (an ink outline when unstarred); a taped graph-paper footer with the destination arrow (`→ [4] Gizmos`) and a green rubber-stamp **BUY**. The footer no longer overflows the right edge. Team Stash deposits are stamps; its transfer row is graph paper | `scripts/ui/hud.gd` |
| **Manage Pockets**: the same clipboard, manila index-tab chips, ink labels on ruled cards, a paperclipped manila inspector, and the four pockets on a graph-paper strip | `scripts/ui/hud.gd` |
| **Pause**: coloured folder tabs over a manila folder page, sticker Quit buttons; Settings & Controls keep the cheese-wedge sliders on graph-paper sections | `scripts/ui/hud.gd`, `scripts/ui/settings_panel.gd`, `scripts/ui/main_menu.gd` |
| **Main menu**: a teal cutting-mat backdrop, a taped kraft pinboard, the original pixel logo, a torn-paper subtitle, a yellow Post-it Play button with tape and a gold star, cream index-card buttons with coloured file-tab flags. Game Setup, Host, Online / server browser, Free Build, Customize Rat, Achievements (inked check boxes), Settings (a manila folder with tabs) and Credits are on the same board | `scripts/ui/main_menu.gd` |
| **Results**: a cutting mat, a taped index-card header, manila line-up cards with team flags (yours cream and taped) pinned to a kraft board, red-sticker ribbons, a green-stamp Play again / Next game, kraft secondary buttons, a sticker Quit | `scripts/ui/results_screen.gd` |
| Tutorial panel: a taped Post-it. Loading screen: the cutting mat with a sticky-yellow progress bar. Ping / emote wheel: cream card slices, a Post-it for the picked one, ink text. Tooltips, popups, line edits and check boxes come from the theme | `scripts/match/tutorial.gd`, `scripts/ui/loading_screen.gd`, `scripts/ui/comms_wheel.gd` |
| **HUD layout, fixed** (after play-testing): every piece has a fixed place and size, so switching items, aiming or picking up a controller moves nothing. **Bottom left**: the ID card with the scrap chit clipped to its end, then the T and Tab coasters. **Bottom centre**: stamina bar, pockets, the hand's name (LB / RB at its ends on a controller). **Bottom right**: a fixed-size cream **context card** (what you aim at, up to two lines; then the trigger's action or a tool's verbs), with JIT hints on a sticky note above it. **Top right**: a small pinned **sticky note** with a curled corner holds the status line and the latest messages (they used to cover the top centre). The scoreboard's parts keep their widths; its tape and brads sit clear of the lettering | `scripts/ui/hud.gd`, `assets/ui/office_supply/sticky_curl.png`, `pushpin.png`, `tools/make_hud_props.py` |
| **Controller prompts the same size**: the D-pad is drawn as a small D-pad glyph (`dpad_*.png`) on key caps, the coasters and the pocket flip tabs instead of "D-pad Left"; the Workshop's tab row, the pause menu's page hint and Manage Pockets keep their size on either device | `scripts/ui/ui_kit.gd`, `scripts/ui/hud.gd`, `scripts/ui/radial_badge.gd` |
| **Auto-Sprint is off by default** (Settings > Controls turns it on); Caps Lock / L3 toggles sprinting. Settings v2 clears a saved Auto-Sprint choice once | `scripts/core/config.gd`, `scripts/ui/main_menu.gd`, `scripts/core/inputs.gd`, `docs/CONTROLS.md` |
| **Quick tips** setting (Settings > Video, on by default): off, the how-to notes above the pockets go quiet (or shrink to a word) and the just-in-time hints (Open Workshop, pass the cheese, new gear, glide) stay hidden; feedback still shows. The Grapple Gloves note is one line now | `scripts/core/config.gd`, `scripts/ui/settings_panel.gd`, `scripts/actors/player_controller.gd`, `scripts/ui/hud.gd`, `docs/CONTROLS.md` |
| **Colony bots tinker** (Menagerie): a wrecked or damaged sentry sends the nearest free bot over to repair it (1 scrap a whack, its own); a sentry in full repair it upgrades, paying own scrap first and the shared pool only down to 100 scrap, so the players' savings stay. At the workshop bots buy their own tool upgrades (Wrench Swing, Pump Speed, Burst Blast; lowest tier first) from their own pocket, keeping 10 back, and they keep mining until they can afford the next tier. They still never buy sentries | `scripts/actors/bot_brain.gd`, `scripts/core/config.gd` (`BOT_MM_RESERVE`, `BOT_MM_POOL_KEEP`), `docs/MECHANICAL_MENAGERIE.md` |
| **Machines are a little weaker and slower**: every machine, bosses included, has 90% of its roster hp (`Config.MM_HP_MULT` 0.9; was 1.0) and moves at 70% of its roster speed (`Config.MM_AUTO_SPEED` 0.7; was 0.8). The per-night +4% hp growth is unchanged | `scripts/core/config.gd` |
| **Workshop tool upgrades** (Menagerie, under Tools; 3 tiers each at 25 / 50 / 90 scrap, yours for the match): **Pump Speed** (faster pumps that inflate more and hurt Iron Tom more), **Burst Blast** (bursts reach 4.6 / 5.6 / 6.6 blocks and hit for 65 / 80 / 100), **Wrench Swing** (28 / 35 / 44 damage and a sweep that hits and shoves back the machines round your target). The shop shows the tier you have and "max" when done | `scripts/core/config.gd` (`MM_UP_*`), `scripts/match/class_defs.gd`, `scripts/match/match.gd`, `scripts/match/menagerie.gd`, `scripts/match/menagerie_view.gd`, `scripts/ui/hud.gd`, `scripts/ui/icons.gd`, `scripts/actors/rat.gd`, `scripts/net/` |
| **Menagerie: an empty vault is game over.** The colony falls the moment the vault reaches 0 cheese, even while the last cheese is still being carried off (it used to hold out until the stolen cheese reached a nest). The first night's protected last cheese is unchanged | `scripts/match/menagerie.gd`, `docs/MECHANICAL_MENAGERIE.md` |
| **Grapple Gloves throw machines** (Menagerie): pick up any machine but a boss (it drops its cheese and can't fight while held, and wriggles free after 3 s), then throw it: where it lands, hits a wall or hits another machine it takes 30 damage and bowls over every machine within 2 blocks (18 damage each) | `scripts/match/grapple.gd`, `scripts/match/menagerie.gd`, `scripts/actors/automaton.gd`, `scripts/core/config.gd` (`GRAB_MOB_*`), `scripts/ui/hud.gd` |
| **Menagerie balance**: raids grow far less with colony size (`1 + 0.1 × extra rats`, was `0.7 + 0.3 × rats`) and per night (`26 + 2 × (night − 1)`, was `30 + 8 ×`; each extra nest +4%, was +12%). Night 3 with four rats is about 42 machines (was 108). Staplejaw Tiger 80 hp (was 110), Stampede Rhino 105 (150), Iron Tom 675 (900), The Shredder 600 (800) | `scripts/core/config.gd`, `scripts/match/menagerie.gd`, `docs/MECHANICAL_MENAGERIE.md` |
| **Paper Stocks trim your hat** instead of the fur: the pattern is printed along the hat's edges (its ink outline and team colour untouched); no hat, no trim | `scripts/actors/paper_stocks.gd`, `scripts/actors/hats.gd`, `scripts/actors/rat_sprite.gd`, `scripts/ui/main_menu.gd`, `docs/CONTROLS.md` |
| **Spectator camera** (F6, or Pause > Spectate): follow another rat (left / right click or LB / RB for the next / previous one; a chase view or its own eyes in tunnels) or fly a **free camera** (WASD, Space / Ctrl up / down, Shift fast, wheel for speed). Your rat stands still meanwhile. Knocked out in the Menagerie, it follows a teammate until you're back. Online, players follow their own team; following the other team and the free camera are for the host and admins. **F1 hides the HUD** and name tags for screenshots and trailers | `scripts/actors/spectator_cam.gd`, `scripts/actors/player_controller.gd`, `scripts/actors/view_model.gd`, `scripts/ui/hud.gd`, `scripts/match/game_session.gd`, `scripts/core/inputs.gd` |
| **Admin panel** (F7, or Pause > Admin; paper-office style): Camera (follow, free camera, hide HUD, offline slow motion), Match (end now - the team ahead wins; pause / wake the bots; a message to everyone; lift bans), Players (Follow, Team, Home, Kick, Ban, Make admin). Admins: you offline, the host and players the host promotes; on a dedicated server, players who log in with `--admin-password` / `BW_ADMIN_PASSWORD` (5 wrong tries disconnect). The server checks every request; bans are by address until the server stops | `scripts/net/admin.gd`, `scripts/ui/admin_panel.gd`, `scripts/net/net.gd`, `scripts/net/net_server.gd`, `scripts/net/net_client.gd`, `scripts/net/dedicated_server.gd`, `scripts/match/match.gd`, `docs/MULTIPLAYER.md`, `docs/CONTROLS.md` |
| **What's in your paw** (first person): every pocket item has its own little papercraft prop in the right paw (cardboard mallet for Bonk, folded block cubes in the block's colour, coiled spring, fizzing dynamite stick, TNT crate, ladder, cheese wedge decoy, wind-up rat, mini cannon, crane, dozer, sentries and the rest; 28 in all). It dips in when you switch, swings (mallet) or kicks back (placing, throwing), and bobs gently as you walk. The Pump Gun and Wrench keep their own models | `scripts/actors/paw_props.gd`, `scripts/actors/view_model.gd`, `tests/dev/paw_props_shot.*` |
| **Pop-out lighting**: a slight warm rim light along the edge of every rat cut-out (strongest along the top) and a thin warm outline on loose cheese, so both stand out from the cardboard behind them | `assets/shaders/rat_rim.gdshader`, `assets/shaders/warm_rim_shell.gdshader`, `scripts/actors/rat_sprite.gd`, `scripts/match/match_view.gd`, `tests/dev/rim_shot.*` |
| **Match-point music**: in Cheese Race and Scrap Race the music plays 10% faster once a team is within 3 cheese of the goal (Scrap Race: the last 10% of the scrap goal, 270 of 300). It keeps the pace through the results and resets for the next match | `scripts/match/match.gd` (`match_point`), `scripts/core/sfx.gd` (`hurry`), `scripts/match/game_session.gd`, `scripts/core/config.gd` (`HURRY_*`) |
| Cat Attack paw: no more blotchy shading on its arm (it no longer casts a real shadow; the disc on the ground is its shadow) | `scripts/match/contraption_view.gd` |
| Tests: the stamina test uses `StaminaBar`; the smoke runner checks the strip and bar above the pockets and the HUD hiding under dialogs; a unit test checks that the saved theme matches `UiKit.build_theme()`; `tests/dev/menu_shot.gd` also shoots Online, Host, Free Build, Settings, Credits and a message | `tests/` |

## Unreleased - UI/UX and controls overhaul (branch `feat/ui-ux-controls-overhaul`)

### Phase 1 - input and controls

| Change | Files |
|---|---|
| **4 Smart Pockets** replace the nine-slot bar, the + pad and R: everything owned sorts itself into **1 Blocks, 2 Mobility, 3 Traps & Defense, 4 Tools & Weapons** (siege machines are Defense; Bonk, the Wrench, Pump Gun, Pantograph, Brush and Chisel are Tools). 1-4 / the wheel / LB RB pick a pocket, wrapping; **Q / E** (D-pad Left / Right), or the pocket's number again, flip inside it. Something new goes in its pocket and becomes its item when the pocket was empty; a used-up item shows the next one and comes back when there's more. Saved loadouts keep each pocket's item and the pocket in hand (an older nine-slot loadout is read once) | `actors/player_controller.gd` |
| **HUD**: four Pocket Cards (number and name; gold, 1.08x and `< Q` / `E >` flip tabs on the one in hand; stacked card edges when a pocket holds more than one; a faint picture of its kind when empty), and two round **badges** with a clock-wipe cooldown and bold seconds: the class ability (the second on a small disc) and the worn gear (a gold glow while it's on) | `ui/hud.gd`, `ui/radial_badge.gd` |
| **Manage Pockets** (I; on a controller View) replaces the Pack: entries pocket by pocket, a click (A) makes one its pocket's item; never needed in play | `ui/hud.gd` |
| **Auto-Sprint** (on by default, Settings > Controls): pushing forward with empty paws sprints while there's stamina. Off: Caps Lock (L3 tap) toggles it. **Ctrl never sprints** now: it's Down / dive / gentle place; Shift (B) dashes | `actors/player_controller.gd`, `core/config.gd`, `core/inputs.gd`, `ui/settings_panel.gd` |
| **Live prompts**: the last thing touched picks the button glyphs - a controller button or a stick past 0.25 shows Xbox / Steam Deck or PlayStation names, a key or mouse button shows keys - with `Inputs.input_glyph_mode_changed(mode)`. Settings > Button prompts: Automatic / Always keyboard / Always controller (replaces the old controller checkbox) | `core/inputs.gd`, `ui/settings_panel.gd` |
| **Controller**: D-pad Down fires Class Ability 2 (D-pad Up the first); Y is the tool settings only with paint or the pantograph out (it's the ping otherwise); L3 held 0.30 s drops / passes a cheese. **X** is a machine or cannon only when the crosshair is right on it within 4.5 blocks - otherwise it's the gear | `core/inputs.gd`, `actors/player_controller.gd` |
| New actions `pocket_1..4`, `pocket_next / prev`, `pocket_flip_prev / next`, `comms_ping` (Z / middle mouse / Y), `emote_wheel` (H), `sprint` (Caps Lock); old saved keys and buttons for the hotbar carry over. Timing and anti-spam constants (`INPUT_TAP_MAX_S`, `INPUT_WHEEL_HOLD_S`, `INPUT_CHEESE_HOLD_S`, `RADIAL_DEADZONE`, `PING_*`, `X_MACHINE_REACH`...) in `config.gd`. Every key still rebinds in Esc > Controls | `core/inputs.gd`, `core/config.gd`, `ui/settings_panel.gd` |
| How to Play, the tutorial (the Spring from the Mobility pocket, the Chisel by flipping Tools) and the toasts speak of pockets | `ui/main_menu.gd`, `match/tutorial.gd`, `ui/hud.gd`, `match/class_defs.gd` |
| Tests: `smart_pockets` (replaces `hotbar_and_pack`), `saved_loadouts`, `gamepad_input` (glyph swapping, D-pad, X gating), `sprint` (Auto-Sprint), `tutorial`; the smoke runner's Pack flow rewritten for pockets | `tests/` |

### Phase 2 - a 3-zone HUD and a 3-tab Workshop

| Change | Files |
|---|---|
| **Zone A, top centre: one scoreboard ribbon** - `BLUE n` and `RED n` chips taped either side of `FIRST TO goal` (Scrap Race: `FIRST TO n SCRAP` with bank / value under it; Menagerie: `VAULT n` - `DAY 1 - 3:20 left` - `n machines`, with the ready vote or the night's theme under it; Free Build: `FREE BUILD` and its colour / copy). The score strip above the bar and the long objective line are gone; the event toasts sit just under the ribbon, and the hand's own notices ("Grapple Gloves put away", "Too far") moved out of the toasts to a short note under the crosshair | `ui/hud.gd` |
| **Home marker**: pulses gold while you carry cheese, and stays pinned to the screen edge with an arrow when home is behind you | `ui/hud.gd` |
| **Zone B, the middle**: a thin curved **stamina arc** hugging the crosshair's right side - orange, pink with mushroom dots on a boost - that fades out over 0.4 s once full and is back at once when spent (the old bar is gone). An **action pill** under the crosshair: `[RMB / LT] Deploy Spring`, `[F / X] Hop in barrel!`, `[F / X] Pilot`, or why not in red. Taking up the Chisel, Pantograph, Colour Brush or Grapple Gloves shows its two mouse verbs there for 1.5 s | `ui/hud.gd`, `ui/stamina_arc.gd` |
| **Zone C, the bottom - your rat only**: portrait, cheese and scrap; the four Pocket Cards with the hand's name under them; the ability and gear badges. The keys box at the right (`[I] Pack`, the workshop key, the pocket keys) and the trigger verbs row are gone | `ui/hud.gd` |
| **Workshop: SHOP / TEAM STASH / CLASS** only. Colours open on their own (C / Y with a paint tool); the Pack is a subtle **Manage Pockets** button (and I). SHOP: a **Recommended for <class>** strip (Scout: Spring, Jetpack, Mouse Trap; Digger: Ladder, Mobile TNT, Bubble Shoes; Builder: Highway, Conveyor, Teleporter; Saboteur: Mobile TNT, Wind-up Decoy, Impulse Grenade), category chips, a **4-wide card grid** (icon, name, cost - two rows in view) and a one-line footer: the item's first sentence and one green **BUY — n SCRAP**. Picking a card twice buys it. TEAM STASH: **Deposit Half** and **Deposit All Materials** one-clicks beside the per-resource control. On a controller View opens the Workshop (LB / RB the three tabs) | `ui/hud.gd` |
| **Just-in-time hints**, each only at its moment and retired for good after 2 uses (`hints_seen` in `user://career.cfg`): `[G / Hold L3] Pass to a teammate` with cheese and a teammate ahead; `[B / View] Open Workshop` at base with 6+ scrap; a 3 s `[Tab / X] Use <gear>` callout over the gear badge when new gear goes on; `[Tab / X] Open the Paper Airplane to glide` falling with it folded; the cannon pill's `Hop in barrel!` | `ui/jit_hints.gd`, `core/career.gd`, `ui/hud.gd` |
| Tests: `jit_hints_and_stamina_arc`; the smoke runner checks the ribbon (once, top centre), the arc, the pill, the verb hint, the JIT prompt retiring and the gear callout, the Workshop's tabs / Recommended strip / grid / footer and the stash deposits; the controller runner walks the three tabs and Manage Pockets | `tests/` |

### Phase 3 - Squeak Ping, in-match emotes, Paper Stocks, Silly Ribbons

| Change | Files |
|---|---|
| **Squeak Ping** (MMB / Z, controller Y): a **tap** pings what's under the crosshair, by priority - an enemy rat in sight (*Enemy Spotted!*, riding over them 2 s), an enemy trap / TNT (*Trap! Watch out!*), cheese, loose cheese or a vault (*Cheese here!*), your base while it's raided (*Defend the vault!*), empty ground with cheese in paw (*Need escort!*, over your head 5 s), else *Dig / Go here!*. **Hold** (0.24 s) for a **6-slice wheel** - Build Here, Raiding, Stash, Squeak!, Defend, Escort - picked with the mouse or left stick (dead zone 0.35), sent on release; **RB** flips it to the Emote Wheel. One pin a player (a new one replaces it), 6 s each; more than 3 pings in 5 s and you're hoarse for 3 s. With paint or the pantograph in hand, Y stays their settings | `match/pings.gd`, `actors/comms_input.gd`, `actors/player_controller.gd`, `ui/comms_wheel.gd`, `ui/hud.gd` |
| **Cut-paper pins**: each ping stands in the world as a turning card teardrop in its colour with its icon and words, seen through walls by your team only; it pops in on a spring (0.18 s) and folds flat when it expires. The marker icon at the screen edge takes the ping's colour. Sounds: a bright squeak for your team, a croak when hoarse; *Squeak!* is a class-pitched salute everyone near hears | `match/ping_view.gd`, `match/match_view.gd`, `ui/hud.gd` |
| **Bot hooks**: *Escort* calls the nearest free teammate bot to follow close behind you for 15 s; *Defend* sends one bot home to guard the vault (unless one already is) | `actors/bot_brain.gd`, `match/pings.gd` |
| **Emotes in matches and the lobby** (H: tap = your last emote, hold = the emote wheel; controller: hold Y, then RB). Any movement past a 0.2 stick tilt, a jump, a dash or a trigger cancels one at once; not while piloting or in a cannon; with cheese in paw only Cheer and Taunt. Bonked mid-emote: knocked x1.25 further. The rat plays it in the world (dance sways side to side, flop stays down); the server sends who's emoting in every snapshot now, and a cancel reaches everyone | `match/match.gd`, `actors/rat_sprite.gd`, `net/` |
| **Paper Stocks**: a **PAPER STOCKS** tab in Customize Rat, between HATS and the new EMOTES tab. Eight stocks - Corrugated Cardboard (5 matches), Notebook Ruled (40 cheese), Blueprint Grid (500 blocks / gadgets placed), Newspaper Print (100 scrap), Polka-Dot Wrapping (50 bonks), Greaseproof Cheese Paper (180 cheese), Duct Tape Patchwork (50 machines), Origami Gold Foil (500 cheese + 500 scrap). The stock's tiled pattern is printed onto the fur when the sheet is made, keeping its shading; the team colour (bandana, vest, ears), the ink and the rim are never touched. Roughness / metallic per stock (the foil glints). Wind-up Decoys wear their owner's hat **and** stock; online, everyone sees yours. A new **Blocks placed** career total; unlocks toast at the end of a match | `actors/paper_stocks.gd`, `actors/rat_sprite.gd`, `ui/main_menu.gd`, `core/career.gd`, `match/windup.gd`, `net/` |
| **Silly Ribbons** on the results cards: the authority counts per-match moments, then hands out one ribbon each, by priority, to the top qualifier who has none yet - PANCAKE (squished by the cat 2+), MASTER BAITER (2+ enemies fooled by your decoys), CANNON FODDER (fired 2+), AIR MAIL (3+ relay passes thrown or caught), FREQUENT FLYER (25+ s airborne), OSHA VIOLATOR (3+ self-inflicted mishaps: lava, your own blasts on you or a teammate), ROAD CREW (10+ highways / conveyors / springs), SHOW-OFF (8+ s emoting), BUTTERPAWS (dropped the cheese 4+ times), TUNNEL VISION (60+ blocks dug, nothing banked). Sent with the final results | `match/ribbons.gd`, `match/match.gd`, `match/cat_attack.gd`, `match/siege.gd`, `match/windup.gd`, `ui/results_screen.gd`, `net/` |
| Tests: `squeak_pings_and_emotes`, `ribbons`, `paper_stocks`; `results_stats_and_emotes` updated (emotes mid-match) | `tests/` |

### Phase 4 - controls guide, Controller Layout, screenshots

| Change | Files |
|---|---|
| **Controller Layout**: Esc > Controls has a **Controller Layout** button that opens a cut-paper controller on a cutting mat with every button tagged by what it does and a leader line to it; the Controller page shows it above the button list. Labels come from the live bindings (`Inputs.pad_name`), so a remap shows at once, in Xbox or PlayStation names | `ui/controller_diagram.gd`, `ui/settings_panel.gd` |
| **`docs/CONTROLS.md` rewritten** for the new interface: the three HUD zones, the 4 Smart Pockets, badges, stamina arc and action pill, Manage Pockets, the 3-tab Workshop, Squeak Ping and the wheels, emotes, Customize Rat and the Paper Stocks unlock table, Silly Ribbons, the Controller Layout, and every control (keyboard and controller) | `docs/CONTROLS.md` |
| **Guide screenshots** re-shot by `tests/dev/guide_shots.gd`, which now also photographs the Controller Layout, the ping wheel, a ping pin, a results card with a ribbon and the Paper Stocks page | `tests/dev/guide_shots.gd`, `docs/img/controls/` |
| The comms wheel hides the action pill while it's open (they overlapped) | `ui/hud.gd` |
| **`tools/check.sh` green again**: the headless smoke run had 6 failures since Phase 2 (the stamina-arc check counted frames, which fly by headless; Manage Pockets expected dirt the Workshop test had just deposited; GUI mouse picking doesn't happen headless, so the Pantograph hover / click now sends the tile's own signals there). And the gate tripped on an engine error from decompressing an empty block overlay (`on == 0`) in a world snapshot, now skipped | `tests/smoke_runner.gd`, `world/voxel_world.gd` |
| The UI/UX implementation kit's reference mockups are kept in `docs/design/ui_ux_kit/`; the temporary kit folder is gone | `docs/design/ui_ux_kit/` |

### Pockets: Tools / Favorites ★ / Blocks / Gizmos

| Change | Files |
|---|---|
| **New pockets**: **1 Tools** (Bonk, Tinker Wrench, Pump Gun), **2 Favorites ★**, **3 Blocks** (every placeable block plus the Chisel, Pantograph and Colour Brush), **4 Gizmos** (mobility, traps, decoys, TNT, team stashes, siege machines, sentries). Gear stays on its badge (Tab / X). A loadout saved with the old four pockets moves each item to its new home pocket | `actors/player_controller.gd` |
| **Favorites ★**: star anything that lives in a pocket and it also shows in pocket 2, without leaving its own pocket. Star it with the star in a card's corner or a right click in Manage Pockets and the Workshop, or Y on a controller. A gold star marks the Favorites pocket and any starred item's card. Stars are saved per class (`favorites` in `user://career.cfg`). Each class starts with three (Digger: Dynamite, Ladder, Chisel; Scout: Spring, Trap, Bonk; Builder: Team Block, Team Gate, Spring; Saboteur: Mobile TNT, Dynamite, Trap; Chisel Maestro: Chisel, Pantograph, Colour Brush). With Favorites still empty, the first gizmo bought in a match is starred for you | `actors/player_controller.gd`, `core/career.gd`, `ui/hud.gd` |
| **One set of categories**: the Workshop and Manage Pockets share chips: **All, Tools, Blocks, Gizmos**, plus **Gear** in the Workshop. An item's category is its home pocket (`PlayerController.shop_category`), so the shop table no longer carries its own. A Workshop chip with nothing for sale hides, so Tools only shows where a tool is sold | `match/class_defs.gd`, `ui/hud.gd` |
| **Destination badge** beside Buy: `-> [4] Gizmos`, `-> [3] Blocks`, `-> [Tab] Gear` | `ui/hud.gd` |
| The tutorial, How to Play, the input descriptions and the controls guide name the new pockets | `match/tutorial.gd`, `ui/main_menu.gd`, `core/inputs.gd`, `docs/` |
| Tests: `smart_pockets` rewritten for the new pockets, plus `favorite_stars` (defaults, saving per class, mirroring, auto-star, unstarring) and `shop_categories` (one mapping, the Tools chip hiding, destination badges); the smoke and controller runners star items in the Pack and Workshop | `tests/` |

## Unreleased - Cheese relay, rat-launching cannons, gloves grab hazards, Paper Airplane

| Change | Files |
|---|---|
| **Cheese relay**: G aimed at a teammate in front (16 blocks, a narrow cone) throws a lob led to where they're running that bends toward them in flight and floats up to a catcher on a spring; a bigger catch radius, a crisp pop, "RELAY!" and a **1.5 s Relay Boost** (x1.35 speed). Missed for 2.5 s: ordinary loose cheese | `match/match.gd`, `actors/rat.gd`, `match/match_view.gd`, `net/` |
| **Rat-launching cannons**: F on your team's cannon while a teammate mans it climbs into the barrel (one cheese at most). The gunner's dots show the rat's arc, and the next shot fires the rat (free, 36 blocks/s, usual reload). F or jump climbs out; a bonk, stun, respawn, second cheese, or the cannon moving off or being packed up puts you out. Server pins the passenger and corrects the player's game when fired | `match/siege.gd`, `actors/player_controller.gd`, `match/match.gd`, `ui/hud.gd`, `net/` |
| **Grapple Gloves grab live hazards**: a lit Mobile TNT stick or Impulse Grenade, or a Wind-up Decoy (anyone's, 2.6 blocks) rides overhead with its fuse still burning and is thrown with the charge arc (a stick becomes the thrower's; a wind-up marches on the way it flew). Loose cheese, scrap or stashes up to 5 blocks off with a clear line are **yanked** into your arms (1 s recharge, no Relay Boost) | `match/grapple.gd`, `match/dynamite.gd`, `match/windup.gd`, `match/match.gd`, `actors/`, `net/`, `ui/hud.gd` |
| **Paper Airplane** (gear, 12 scrap): hold jump while falling to glide (2.4 blocks/s sink, 9+ blocks/s forward, banks toward the view); Tab keeps it open, descend folds it for a dive. Cheese steepens the glide (x2.3 / x3 / x3.8); launches keep their speed; Low Gravity halves the sink. Others see a folded plane overhead (snapshot flag); the anti-cheat allows a glide's slow fall. Icon from `tools/make_glider_icon.py` | `actors/rat.gd`, `actors/rat_sprite.gd`, `match/class_defs.gd`, `net/`, `ui/hud.gd`, `assets/icons/glider.png` |
| **Bonking a mob** (Menagerie) now also **stuns** it for 1.2 s (a boss 0.4 s) - it stands still with stars circling its head - **knocks any cheese it carries loose** (still the vault's, with a toast) and does **3 damage**. The daze travels in the Menagerie snapshot so every player sees the stars. `Config.MM_BONK_STUN`, `MM_BONK_STUN_BOSS`, `MM_BONK_DAMAGE` | `match/menagerie.gd`, `match/menagerie_view.gd`, `core/config.gd` |
| **Paper Airplane: two states, open and closed.** Tab switches them; the gear slot reads *open* / *closed* (*gliding* in the air). Open: every fall glides, and the plane is held over your head even on the ground. Closed: an ordinary fall. Holding jump to glide and descend-to-fold are gone. It's bought closed, and other gear closes it. The state is sent in client input (bit 32) and snapshots (flag 128) so others see the plane | `actors/rat.gd`, `actors/rat_sprite.gd`, `actors/player_controller.gd`, `ui/hud.gd`, `match/class_defs.gd`, `net/` |
| **Controls guide**: `docs/CONTROLS.md`, keyboard and controller side by side; README's key table brought up to date (it still listed the old D-pad categories) | `docs/CONTROLS.md`, `README.md` |
| **Illustrated controls guide**: `docs/CONTROLS.md` now walks through the screen (HUD, + pad, gear slot, hotbar groups, hand label, crosshair text), the Pack, the Workshop, the Grapple Gloves, the cannon barrel, the Paper Airplane and the pause menu, with screenshots re-shot by `tests/dev/guide_shots.gd` | `docs/CONTROLS.md`, `docs/img/controls/`, `tests/dev/guide_shots.*` |
| Tests: `cheese_relay`, `rat_cannon`, `gloves_grab_hazards`, `paper_airplane` | `tests/test_runner.gd` |

## Unreleased - Shorter Setup Phase; bot names and hats

| Change | Files |
|---|---|
| **Setup Phase** is 75 s (was 2 minutes); Scouts cross 30 s in (was 60); every rat gets a **20-scrap stipend** as setup starts (once; spending money, never banked in a Scrap Race). Blurb, toast and docs updated | `core/config.gd`, `match/setup_phase.gd`, `match/mutators.gd`, `ui/hud.gd` |
| **Bots** wear a random hat and take a name from 108 (the user's 100 cheese names added: The Necrohamster of Camembert, Shreddie Mercury, Gandalf the Whey, Nacho Business...), never two alike in a match, both from the match seed; a bot taking a seat over wears its own hat | `match/match.gd` |

## Unreleased - Gear slot

| Change | Files |
|---|---|
| **GEAR slot** left of the + pad: worn gear (one piece at a time) leaves the hotbar for its own slot, showing its icon, key and state (ready, cooldown, on / off, mushrooms, none). The bar and the Pack refuse gear with the reason; gear left on an older saved bar is taken off it; Flex gets the Chisel back | `actors/player_controller.gd`, `ui/hud.gd` |
| **Tab** uses the gear straight away, whatever is in hand: Jetpack burst, Shield up, Bubble Shoes on / off, eat a mushroom. The Grapple Gloves go in hand instead (right mouse grabs, hold to throw; Tab again puts them away, not while carrying someone) | `core/inputs.gd`, `actors/player_controller.gd` |
| On a controller **X** uses gear unless you're at the controls of a machine or looking at one; with no gear it still votes Ready in the Menagerie (also in the pause menu) | `actors/player_controller.gd`, `core/inputs.gd` |
| Shop texts, purchase message, playground toast, help, the Controls settings group and docs name the gear key | `match/class_defs.gd`, `ui/hud.gd`, `ui/main_menu.gd`, `ui/settings_panel.gd` |

## Unreleased - Cheese moon; drag from the Pack

| Change | Files |
|---|---|
| **Cheese moon**: in Menagerie nights the sun fades out of the sky and a paper-cut cheese moon fades in - a warm yellow disc with a darker rim, paper grain and six shaded holes, softly glowing. The sky turns navy and sparse four-point paper stars come out; all of it follows the night tint at dusk and dawn | `assets/shaders/paper_sky.gdshader`, `match/menagerie_view.gd` |
| **Drag from the Pack**: click and drag an entry onto the bar. Its icon follows the mouse, the slots it fits glow gold and the rest dim; the slot under it outlines green, or red with the reason in the inspector. Dropping on a gold slot places or swaps it like 1-9; dropping elsewhere changes nothing | `ui/hud.gd` |
| Smoke test drags the Chisel onto slot 7 (through a refused slot) and lets a drag go away from the bar; `tests/dev/moon_shot` photographs the sky by day and night | `tests/` |

## Unreleased - Quick keys: Q / E swap the slot's item, R weapon, T ability

| Change | Files |
|---|---|
| **Q / E** (D-pad Left / Right) swap what's in the selected slot for the previous / next thing of its kind from the Pack (Dirt -> Stone -> Ice...), skipping entries already on the bar; the slot keeps it and the loadout is saved. Their arms show what they'd swap in | `actors/player_controller.gd`, `ui/hud.gd` |
| **R** (D-pad Down) takes up the last weapon held - Bonk, Wrench or Pump Gun - selecting its slot or holding it off the bar; saved with the loadout | `actors/player_controller.gd`, `core/inputs.gd` |
| **T** (D-pad Up) fires class ability 1 (was Z; X stays ability 2) | `core/inputs.gd` |
| The contextual Left / Down pad, its per-category bindings and the Pack's category row are gone; worn gear now goes in slot 9 and the right mouse uses it (shop texts updated); opening a menu lets go of held gear on any key | `actors/player_controller.gd`, `ui/hud.gd`, `match/class_defs.gd` |
| Tutorial: the Chisel step uses slot 9, the Bonk step names R; help, settings groups and tests updated | `match/tutorial.gd`, `ui/main_menu.gd`, `ui/settings_panel.gd`, `tests/` |

## Unreleased - UI handoff: slot jobs, contextual shortcuts, Pack, per-mode HUD

| Change | Files |
|---|---|
| **Slot jobs**: 1-2 blocks, 3-4 mobility, 5-6 traps and defense, 7-8 weapons and tools, 9 Flex; a wrong slot is refused with the reason, two items that both fit swap, an empty slot keeps its job, a used-up stack stays and reads 0. Fresh kits: dirt and stone, the first two mobility gadgets, the first two traps, the Wrench and Pump Gun (Menagerie) or Pantograph and Brush, and the Scout Beacon / Saboteur Plant TNT or the Chisel in 9 | `actors/player_controller.gd` |
| **Contextual shortcuts**: Up (class ability) and Right (Bonk) are global; Left and Down follow the hand (the handoff's table: other block / Chisel, worn gear / other item, Wrench / other trap, rotate / mirror, sample / palette, back to building). Bindable per category or for all categories from the Pack; held gear still ends on release | `actors/player_controller.gd` |
| **Saved loadouts** per class and mode, validated and migrated on load; revalidated after a class change | `actors/player_controller.gd`, `match/game_session.gd` |
| **HUD bar**: job names over the slot pairs, role outlines for empty slots, the hand label ("GLUE SENTRY IN HAND", gold for an off-bar tool) with both trigger verbs, teal contextual arms with icon and verb that flash when they change, dimmed arms, cooldown timers, the handoff palette, binding-aware "1-9 select / Wheel" hint | `ui/hud.gd` |
| **Pack**: inspector, eligible-slot highlights, refused-slot reasons, a category row for Left / Down, the scope under the pad copy, controller Choose slot (A, LB / RB, A / B), shortcut actions as entries. **Tabs** in fixed places (Workshop, Pack, Stash, Class, Colours) with access explained in place; View opens the Pack anywhere; the press that closes a menu never reaches the game | `ui/hud.gd` |
| **Shop**: price, bundle, owned and balance after purchase; "Spring in slot 3. 6 scrap left" or "added to Pack" with Assign; descriptions name the current bindings | `ui/hud.gd`, `match/class_defs.gd` |
| **Per mode**: objective strip top centre (race scores and goal, scrap race "bank now" and value, Menagerie day / night, vault, machines and Ready votes, Free Build colour / copy / flight); deposit confirmations, "paws full" cue, Menagerie knock marks, sentry inspect (tier, health, repair / upgrade cost), Ready in the pause menu, crosshair action or blocked reason | `ui/hud.gd`, `actors/player_controller.gd` |
| **Tutorial**: buy a Spring, keep it in slot 3 from the Pack, deploy it, dig, Down for the Chisel, Bonk with R, find and bank cheese | `match/tutorial.gd` |
| Setup: the seed button reads "Reroll" and explains it varies the chosen arena. Results: how the match was won and your own part | `ui/main_menu.gd`, `ui/results_screen.gd` |

## Unreleased - Menu tidy-up; chisel crash fixed

| Change | Files |
|---|---|
| The main menu loses How to Play (the same help is in the pause menu during a match) and Credits & Licences, which moves to the bottom of the Settings & Controls page | `ui/main_menu.gd`, `README.md` |
| Fixed: chiselling could fail with "Invalid access to ... on a base object of type Dictionary". The background terrain redraw worked from a copy of the world that shared the live "carved" flags (Godot passes packed arrays by reference), so a block carved during a redraw looked carved without its shape. The copy is now real, carving makes a new shape rather than editing the old one, and a missing shape draws as a whole block | `world/voxel_world.gd`, `world/chunk_mesher.gd` |

## Unreleased - Code review fixes (Setup Phase, gloves, Cat Attack, momentum)

| Change | Files |
|---|---|
| Online, a Scout crossing the Setup Phase wall after 1:00 was snapped back as "tunnelling" by the anti-cheat; it now knows Scouts may pass | `net/anti_cheat.gd` |
| A Scout could carry a non-Scout teammate through the wall with the Grapple Gloves; now the teammate is let go on its own side | `match/grapple.gd` |
| A carried rat stayed stuck in mid-air if its carrier left the match | `match/match.gd`, `match/grapple.gd`, `net/net_server.gd` |
| Carrying a teammate who holds cheese got cheese through a teleporter; now refused like any cheese | `match/match.gd` |
| Cheese the map put in the wall's columns left diggable holes in the wall; hidden cheese now looks like the ground around it (a lone stone gave the spot away), and every cheese comes back when setup ends, even if its spot was dug or built on | `match/setup_phase.gd` |
| The cat's paw could squish rats in their own base or under cover near the target; now only rats in the open, away from home | `match/cat_attack.gd` |
| The server's speed limit was below a Super Springs launch while running, so those players got rubber-banded | `net/net_server.gd` |
| A wall spring passed beside lost your upward speed; a caught Scout's bonk effect showed at its base instead of where it was caught | `actors/rat.gd`, `match/setup_phase.gd` |

## Unreleased - Setup Phase, Rat Grapple Gloves, additive momentum

| Change | Files |
|---|---|
| **Setup Phase**, a modifier for any mode: 2 minutes of building behind an indestructible wall down the middle (through, under and over it all blocked); no cheese until it ends; Scouts pass at 1:00, can't attack, lay traps on the enemy side that the defenders see marked; the defenders' alarm on the first crossing; a defender's bonk sends an enemy Scout home and its inventory falls where it was caught; bots build highways, conveyors and springs; a 10 s countdown with ticks, then a buzzer, the wall goes and the cheese appears. Placeholder `tick`, `buzzer` and `scout_alarm` sounds | `match/setup_phase.gd`, `match/match.gd`, `actors/rat.gd`, `actors/bot_brain.gd`, `world/blocks.gd`, `world/voxel_world.gd`, `ui/hud.gd`, `match/match_view.gd`, `match/extras.gd`, `net/`, `tools/make_sfx.py`, `assets/sfx/` |
| **Rat Grapple Gloves** (gear): J grabs a teammate, hold J to charge a throw with an arc preview, let go to throw; no cooldown; the carrier is slower; the carried rat keeps its cheese and breaks free with 3 quick jumps | `match/grapple.gd`, `match/match.gd`, `actors/player_controller.gd`, `match/contraption_view.gd`, `match/class_defs.gd`, `ui/hud.gd`, `net/`, `assets/icons/gloves.png` |
| **Additive momentum**: springs, conveyors, highways and dashes add to your speed; extra speed bleeds off gradually; thrown or dashing rats bounce higher off springs; speeds capped and movement stepped so nothing clips through walls; the anti-cheat allows for it. Network protocol 16 | `actors/rat.gd`, `net/anti_cheat.gd`, `net/net_server.gd` |
| All the new numbers are in `scripts/core/config.gd` (`SETUP_*`, `GRAB_*`, `THROW_*`, `GLOVES_*`, `MOMENTUM_*`, `SPRING_*`, `MAX_*`) | `core/config.gd` |

## Unreleased - Cat Attack

| Change | Files |
|---|---|
| **Cat Attack**, a new Extra: a giant cat paw swipes down at rats out in the open (first at 40 s, then every 25-50 s). Its shadow grows for 3 s while the arm reaches down; anyone under it when it slams is squished flat, drops their cheese on the spot, and pops back to base a moment later. Breaks nothing; cover and bases are safe; bots run from the shadow | `match/cat_attack.gd`, `match/match.gd`, `match/contraption_view.gd`, `match/match_view.gd`, `actors/rat_sprite.gd`, `actors/bot_brain.gd`, `net/`, `match/mutators.gd`, `core/config.gd` |

## 2.2.0 - Release builds for Windows, Linux and macOS

| Change | Files |
|---|---|
| Version 2.2.0. A macOS export preset (a universal app for Intel and Apple Silicon, ad-hoc signed; not notarised yet), so all three desktop builds come from this repository; ETC2/ASTC texture import switched on, which Apple Silicon needs | `project.godot`, `export_presets.cfg` |

## Unreleased - Music

| Change | Files |
|---|---|
| New music: **Sneak Rat** is the title theme (looping in the menus); in the lobby and matches **Mr Bones**, **Ratcano Run** and **Rat Grass Valley** play in turn, round and round, carrying on between matches. The WAVs are converted to Ogg Vorbis (Ratcano Run 8.2 MB -> 1.1 MB). The old placeholder track is gone | `assets/music/`, `core/sfx.gd`, `core/main.gd` |

## Unreleased - Lava Rise flows again

| Change | Files |
|---|---|
| Fixed: with Lava Rise on, lava stopped flowing into anything opened next to it after the first couple of minutes. Each block the rising layer placed also spilled sideways and used up lava's per-match flow budget (1200 blocks) within the first few layers. The rising layer no longer spills, and Lava Rise raises the budget to 20000 | `match/extras.gd`, `core/config.gd` |

## Unreleased - Modifiers

| Change | Files |
|---|---|
| A second drop-down checklist on the setup page, **Modifiers** (rule changes for the whole match), next to Extras; `--mutators` takes them too | `match/mutators.gd`, `ui/main_menu.gd` |
| **Super Springs** (3x as high), **Low Gravity** (rats, pickups, TNT and siege shots), **TNT Madness** (TNT at a quarter price), **Class Roulette** (everyone a random new class every 2 minutes), **Scrap Rush** (3x scrap), **Fragile World** (everything breaks in one hit), **Cheese Rain** (cheese falls from the sky every 15-30 s) | `match/match.gd`, `match/extras.gd`, `actors/rat.gd`, `match/siege.gd`, `match/dynamite.gd`, `match/windup.gd`, `ui/hud.gd`, `actors/bot_brain.gd`, `core/config.gd` |
| The anti-cheat's height limits scale with Low Gravity and Super Springs. Network protocol 15 | `net/anti_cheat.gd`, `net/net.gd` |

## Unreleased - Extras: Lava Rise, Flash Freeze, Fungal Outbreak

| Change | Files |
|---|---|
| **Lava Rise**: from 1 minute in, lava fills the open air at the bottom of the map and climbs 5 blocks a minute (a layer every 12 s, creeping in), stopping just under the bases. It fills only the air open as each layer rises, then flows as lava always does, so rats can tunnel through the rock beneath it for cheese and scrap (carefully); bots won't | `match/extras.gd`, `match/match.gd`, `actors/bot_brain.gd` |
| **Flash Freeze**: at 45 s (warned 5 s before) every water block turns to ice | `match/extras.gd` |
| **Fungal Outbreak**: giant mushrooms sprout across the battlefield (first at 30 s, then every 20-35 s, up to 30), growing over 4 s: new platforms and obstacles | `match/extras.gd` |
| All three are in the Extras checklist and `--mutators`; tuning in `Config` | `match/mutators.gd`, `core/config.gd`, `ui/hud.gd`, `match/match_view.gd` |

## Unreleased - Extras: Meteor Shower

| Change | Files |
|---|---|
| **Extras**: a drop-down checklist of match options on the setup page (bot and hosted games), remembered between games; `--mutators` on dedicated servers; shown in the server list | `match/mutators.gd`, `ui/main_menu.gd`, `core/config.gd`, `net/dedicated_server.gd`, `net/server_list.gd` |
| **Meteor Shower**, the first option: meteors fall at random (first at 30 s, then every 20-45 s, never on a base). A red ring and a marker warn for 3 s, then a crater (stronger than TNT), everyone caught is bonked (a cheese dropped; in a Scrap Race, half their unbanked scrap), and 2 scrap blocks are left in the crater. Bots run out of the ring. Network protocol 14 | `match/meteors.gd`, `match/match.gd`, `match/contraption_view.gd`, `match/match_view.gd`, `actors/bot_brain.gd`, `ui/hud.gd`, `net/` |

## Unreleased - Scrap Race

| Change | Files |
|---|---|
| **Scrap Race**, a new mode: the first team to bank the scrap goal wins (default 300; 50-3000). Mined scrap is carried until you step into your base, then it counts for the team and stays yours to spend. Bonks knock half your unbanked scrap loose for anyone to grab; respawning drops it; spending it before you bank it means it never counts | `match/match.gd`, `actors/rat.gd`, `match/match_view.gd`, `core/config.gd` |
| Cheese is the multiplier, per team: your scrap value is 1 + (your banked cheese / 8) x 1.5. Raids steal a cheese from the vault (and some of their scrap value). In a Cheese Race nothing changes: the banked cheese is the score | `match/match.gd`, `actors/bot_brain.gd`, `ui/hud.gd` |
| Bots: two in three mine scrap anywhere on the map and haul it home at 30; the rest fetch cheese. A 2v2 bot match to 300 finishes in about 9 minutes | `actors/bot_brain.gd`, `match/match.gd` |
| Setup page: pick Cheese Race or Scrap Race (with its own goal slider), for bot games and hosted games. Dedicated servers: `--mode scrap`. The server list, status page, HUD and results screen (Scrap banked tally, both teams' scrap values) know about it. Network protocol 13 | `ui/main_menu.gd`, `net/dedicated_server.gd`, `net/server_list.gd`, `net/net_server.gd`, `net/net_client.gd`, `ui/results_screen.gd` |

## Unreleased - Hats

| Change | Files |
|---|---|
| **Customize Rat** in the main menu: pick one of 12 hats (or none). A live preview shows it on any class and team, front, side and back. Remembered between games | `ui/main_menu.gd`, `core/config.gd` |
| Hats are drawn onto the rat sprites at the top of the head in every frame, so they follow every animation and view; magenta parts take the team colour. Frames now have 16 px of room above for tall hats | `actors/hats.gd`, `actors/rat_sprite.gd`, `ui/icons.gd`, `ui/results_screen.gd` |
| Online: your hat goes to the server with your name and everyone sees it; unknown hats are ignored, and a bot taking over a seat takes the hat off. Wind-up Decoys wear their owner's hat. Network protocol 12 | `net/net_server.gd`, `net/net_client.gd`, `match/windup.gd`, `match/match.gd` |
| Placeholder hat art from `tools/make_hats.py`; what to draw is in `docs/ART_TO_MAKE.md` | `assets/hats/`, `tools/make_hats.py` |

## Unreleased - Results screen with stats and emotes

| Change | Files |
|---|---|
| **Results screen**: when a match ends, the winners are announced and every rat stands in a line-up (winners first) over its tallies: cheese banked, mined and stolen, bonks landed, times bonked, blocks broken, TNT set off, traps placed, scrap earned. The best at each is picked out in gold, the winners' standout gets an MVP badge. Small teams side by side; a 16v16 scrolls, starting at your own card | `ui/results_screen.gd`, `ui/hud.gd`, `match/match.gd`, `match/dynamite.gd`, `actors/rat.gd` |
| **Emotes** on the results screen: W cheer, A dance, D taunt, S flop, Space flip (a controller: the left stick, Y flips). Everyone sees everyone's online; bots join in | `ui/results_screen.gd`, `match/match.gd`, `net/net_server.gd`, `net/net_client.gd` |
| **What next**: offline, Play again / Main menu / Quit game. The host of an online game chooses Next game (new map, straight in), Back to the lobby, or Main menu (ends it for everyone); friends stay connected through the first two and see "Waiting for the host". A dedicated server's players see a countdown to the next round and can leave | `ui/results_screen.gd`, `core/main.gd`, `match/game_session.gd`, `net/dedicated_server.gd` |
| The server sends everyone's tallies with the win (and now and then after, for anyone who joins during the results); network protocol 11 | `net/net.gd`, `net/net_server.gd`, `net/net_client.gd` |

## Unreleased - Server soak test and the bugs it found

| Change | Files |
|---|---|
| **Soak test** for public servers: `tools/soak_test.py` runs a 16v16 WebSocket server with short rounds and scripted players who join, play (walk, jump, dig, build, bonk), leave and rejoin, and reports memory and CPU over time, rounds, errors and anti-cheat actions. Dedicated servers now log a **health** line every minute (players, rounds, memory, objects, nodes, orphans, match and network time per tick, ticks per second, movement reports) | `tools/soak_test.py`, `tests/soak_client.gd`, `net/dedicated_server.gd`, `match/match.gd`, `net/net_server.gd`, `docs/MULTIPLAYER.md` |
| Fixed: block changes made while a joining player's map downloaded were lost (or applied to the previous round's map), so players saw blocks that weren't there; a lost correction also left the server ignoring their movement. They're now held and replayed in order once the map is in | `net/net.gd`, `net/net_client.gd` |
| Fixed: a rat with a block appearing inside it was lifted straight up to open sky (through a whole hill, from a tunnel); it now steps to the nearest free spot | `actors/rat.gd` |
| Fixed: a server correction could put a player back into ground filled in since, starting a loop that got an honest player removed | `net/net_server.gd` |
| Anti-cheat forgives blocks built in the last 2 s, and accepts a player's game stepping them out of ground that filled in where they stood when it lands on the same spot the server's own way out would (anything else, such as popping up through a hill, is still refused). Building as you walk no longer earns strikes. A lagging game may report being inside a block for half a second (was 0.2 s) before that alone counts; walking out of the far side is still caught | `net/anti_cheat.gd`, `net/net_server.gd` |
| A new round froze the server for 1.3-1.9 s while it generated the map; the next map is now made in the background during the round break and lobby, so rounds start in about 15 ms. `--seed` fixes only the first map, as documented | `net/dedicated_server.gd` |
| No more error spam when a WebSocket player leaves: the server no longer sends to closing connections, and no longer relays arrivals and departures between players (clients only talk to the server) | `net/net.gd`, `net/net_server.gd` |
| Soak result: 45 minutes, 21 rounds, 370 joins, 152 leaves; no crash, no lost connections, memory levelled off (155 to 170 MB, growth slowing every 10 minutes), about 42% of one CPU core at a steady 60 ticks a second | `docs/MULTIPLAYER.md` |

## Unreleased - Bulldozer turning, effects volume, balance chart, asset lists

| Change | Files |
|---|---|
| **Bulldozer:** A / D (or the left stick) turn it a quarter at a time while you pilot it, and the view swings round behind the blade; it swings smoothly to the new heading. Looking around no longer turns it (before, the blade followed the camera, snapping at the diagonals, which was easy to miss). Works online | `match/siege.gd`, `actors/player_controller.gd`, `net/net_server.gd`, `match/contraption_view.gd`, `match/match_view.gd`, `match/class_defs.gd`, `ui/main_menu.gd` |
| **Effects volume** at the top of the pause menu, next to Music, kept in step with Settings > Audio (renamed "Effects volume" there too). Moving either plays a short chime so you hear the level | `ui/hud.gd`, `ui/settings_panel.gd` |
| Impulse Grenade: the pixel flash is half the size, with fewer particles | `match/match_view.gd` |
| **Balance chart** generated from the code: every price, quantity, class stat, block toughness, timer, speed, radius and limit, what it does, what it means in play, and the file and line to change. `python3 tools/balance_sheet.py` rebuilds it (and a spreadsheet version) after any change | `tools/balance_sheet.py`, `docs/BALANCE.md`, `docs/balance.csv` |
| **Asset lists** for the art and sound redo: every picture and sound, what it is, where and when it shows or plays, sizes and lengths, which are placeholders, events that borrow another event's sound, and sounds the game doesn't have yet | `docs/ART_TO_MAKE.md`, `docs/SOUND_LIST.md`, `docs/ASSET_LICENSES.md`, `docs/ART_SPEC.md` |

## Unreleased - Siege and workshop tuning

| Change | Files |
|---|---|
| **Wrecking Crane:** the ball no longer bounces off what it hits (it used to get stuck rebounding against a wall, or when hanging in terrain). It smashes through block after block: each block in its path is hit once per pass with its usual ball damage, and each costs the ball some speed (less if the block breaks). A slow ball passes through harmlessly | `match/siege.gd`, `match/class_defs.gd` |
| **Scrap Cannon:** each shot costs the gunner 2 scrap (free in Free Build, the playground and cheat-code matches). The blast is now a 3x3x3: 3 dig hits on the struck block, 2 on the six touching it, 1 on the rest (was the struck block plus four). A direct hit throws a rat much harder, and the blast also shoves enemy rats within 2.6 blocks away | `match/siege.gd`, `core/config.gd`, `match/class_defs.gd`, `ui/main_menu.gd` |
| **Workshop:** each category is listed once (Mobility, Construction, Traps, Siege, Gear) instead of starting a new heading whenever the list switched category. Wall Spring, Impulse Grenade and the Teleporter Set are under Mobility | `match/class_defs.gd`, `ui/hud.gd` |
| The Impulse Grenade's flash bulges out of the surface the grenade stuck to (up off a floor, out of a wall) instead of being half buried in the ground | `match/match_view.gd` |

## Unreleased - Cheat code, release plan

| Change | Files |
|---|---|
| **Fixed: no sound at all in the browser version.** The Music and SFX buses were added by code at start-up. In a browser, Godot wired buses added that way into a loop through Master, and browsers silence audio loops, so the whole game was mute (desktop builds were fine). The buses now come from a bus layout file (`default_bus_layout.tres`). The browser test now listens to the output and checks the menu music can be heard | `default_bus_layout.tres`, `core/config.gd`, `tools/web_smoke.js`, `tests/test_runner.gd` |
| **Cheat code** in a hosted playground lobby: the host types Up Up Down Down Left Right Left Right B A (arrow keys and B, A, or D-pad and B, A), and the match they start gives everyone, bots included, infinite scrap, materials and gadgets (the workshop is free, nothing runs out). It's still a normal Cheese Race: digging, cheese and winning are unchanged. A fanfare and a toast for everyone, a banner in the playground and a reminder when the match starts; typing it again turns it off; it stays on through "Back to the lobby". Guests get a "nice try". While the code is being typed its keys do nothing else. Tested with a real host and guest | `match/cheat_code.gd`, `match/match.gd`, `ui/hud.gd`, `core/main.gd`, `match/match_view.gd`, `net/net_server.gd`, `net/net_client.gd`, `match/dynamite.gd`, `match/windup.gd`, `actors/player_controller.gd`, `actors/bot_brain.gd` |
| Fixed: at the start of each new round (or when the host starts a match from the lobby), the first movement report from the previous round could count as a cheat and snap the player back. Each seat's correction count now starts from a random number | `net/net_server.gd` |
| Release plan: a free itch.io alpha with donations, then a free Steam Playtest, then the price decided by traction, with checklists. The itch alpha uses the no-threads browser build (runs everywhere, Safari included); the local test server sends the same header as itch.io | `docs/RELEASE_PLAN.md`, `docs/ITCH.md`, `docs/RELEASE_REVIEW.md`, `tools/serve_web.py`, `tools/itch_push.sh` |

## Unreleased - Phase D: the browser version (itch.io)

| Change | Files |
|---|---|
| **Web builds**: a threaded build (recommended; needs itch's SharedArrayBuffer option) and a no-threads fallback, both about 14 MB zipped. `tools/web_build.sh` exports both, zips them for itch and boots each in headless Chromium (game starts, a Cheese Race loads, no console errors). `tools/serve_web.py` serves a build locally with the same headers as itch; `tools/itch_push.sh` uploads with butler. The web export templates are fetched straight from the official 4.7.2 template archive | `export_presets.cfg`, `tools/web_build.sh`, `tools/web_smoke.js`, `tools/serve_web.py`, `tools/itch_push.sh`, `docs/ITCH.md` |
| In a browser: losing the mouse (Esc gives it back to the page) pauses the game, **P** pauses too, and "Click to play" shows until the game has the mouse (that click doesn't dig). No Host buttons (a browser can only join `wss://` servers), no Maps folder button, and Export map also downloads the file | `ui/hud.gd`, `core/inputs.gd`, `ui/main_menu.gd` |
| The log says when a match is ready and how long the map took to build | `match/game_session.gd` |

## Unreleased - Phase B: public servers

| Change | Files |
|---|---|
| **WebSocket servers**: `--server --transport ws` listens on TCP WebSocket instead of ENet, so browsers can join (desktop players too, with a `ws://` / `wss://` address). `--tls-cert` / `--tls-key` serve `wss://` directly; docs show the simpler Caddy setup with a free certificate. Player-hosted games stay on ENet. The menu's Join box takes `wss://` addresses; a browser build reaches a bare address over `wss://` | `net/net.gd`, `net/dedicated_server.gd`, `ui/main_menu.gd`, `docs/MULTIPLAYER.md` |
| Joining sends the map in 48 KB parts after the welcome (it was one message), paced so a WebSocket's send buffer never overflows; the menu shows the download. A WebSocket player whose connection backs up skips snapshots, and one that stops reading for 15 s is dropped. Network protocol 10 | `net/net.gd`, `net/net_server.gd`, `ui/main_menu.gd` |
| Tests: the full client test runs again over WebSocket, plus a `wss://` join with a throwaway certificate; the map reassembly is unit-tested (old-round parts ignored, damaged maps refused) | `tools/net_check.sh`, `tests/net_client_test.gd`, `tests/test_runner.gd` |
| **Anti-cheat** for public servers: every movement report is checked against the game's own physics. No standing inside or passing through solid ground (noclip), no rising higher than jumps, springs, a jetpack or a server throw allow, no hanging in the air (fly and hover hacks), stamina refills no faster than it does. A failed check puts the rat back where it last was legally and costs a strike; strikes fade, and a dedicated server removes a player at 8 with a message. Requests and movement reports are rate limited (a flood is dropped). Honest play is tested against the real physics (jumps, double jumps, ledges, corners, springs, jetpack, swimming, ladders, grenade throws) and cheats with forged packets | `net/anti_cheat.gd`, `net/net_server.gd`, `net/net.gd`, `net/dedicated_server.gd`, `tests/test_runner.gd` |
| **16v16** on dedicated servers (`--team-size` up to 16, 31 players); games hosted from the menu go up to 8v8 (15 players join), and bot games up to 8 a side. Sixteen spawn spots per base. Snapshots shrink about 4.4x: each rat is a 27-byte binary record and names travel only when they change, so a full 16v16 snapshot is about 1.1 KB (24 KB/s per player). A full server refuses more players with a message. Tested with a real 16v16 WebSocket server: all 32 rats arrive, named and moving | `net/net_codec.gd`, `net/net_server.gd`, `net/net_client.gd`, `net/net.gd`, `net/dedicated_server.gd`, `world/map_generator.gd`, `match/match.gd`, `ui/main_menu.gd`, `tools/net_check.sh` |
| **Server list with live status**: each dedicated server serves a small status page (`GET /status`, JSON, readable from browsers; `--status-port`, default game port + 1). The Play Online list shows every server's players, mode and score and a ping, says "Full", "Needs version ..." or "Desktop only" instead of Join where it can't be joined, and has a Refresh button. Entries can be `wss://` URLs or ENet addresses; status addresses are worked out (or given). The list's address is a project setting, and `BW_SERVER_LIST` tries your own. Docs: Caddy routes for the status page | `net/status_server.gd`, `net/server_list.gd`, `net/dedicated_server.gd`, `ui/main_menu.gd`, `docs/MULTIPLAYER.md` |
| Fixed: when the server moved an online player between ticks (their own respawn request, another player's bonk), the player's game was never told. Respawn only worked by accident, through the speed check | `match/match.gd`, `actors/rat.gd`, `net/net_server.gd` |

## Unreleased - Phase A2: controller and Steam Deck

| Change | Files |
|---|---|
| **Every action has a controller button** (Xbox layout; the Steam Deck's buttons are labelled the same): sticks move and look (analog: half a tilt walks slower), RT digs and bonks, LT places, A jumps, B dashes or climbs down, D-pad Left / Right picks the material or tool, D-pad Up / Down are the class abilities, RB uses the gadget, LB changes it, Y gear, X pilots, L3 drops cheese, R3 switches camera, Menu pauses, View opens the workshop (your pack away from base). The pantograph's rotate / mirror / flip / invert are on the D-pad, LB and Y while you hold a blueprint. Prompts switch to the controller's button names as soon as you touch it (PlayStation names on a PlayStation pad) and back when you touch the keyboard. Stick look speed, invert and vibration settings; a light rumble for bonks, blasts and hard landings | `core/inputs.gd`, `actors/player_controller.gd`, `ui/hud.gd`, `ui/settings_panel.gd`, `match/match_view.gd`, `match/tutorial.gd`, `core/config.gd` |
| **Every menu and dialog works with a controller alone**: the focus starts on a sensible button (and nothing is pre-selected for a mouse), a clear white ring shows it, B goes back a page or closes a dialog, holding the stick or D-pad keeps moving, long lists scroll with the focus and the right stick scrolls long text. The workshop, pack and paint pots are tabs of one dialog (LB / RB switch), so the colour picker no longer needs C. The pause menu has buttons for what the keyboard does with keys of its own: Respawn at base (asks first), Start the match (lobby host), Flight on / off, Quick save / load (Free Build). Play Online suggests a name, so nobody has to type one. How to Play lists the controller layout. Ticked checkboxes no longer look like pressed buttons | `ui/ui_kit.gd`, `ui/main_menu.gd`, `ui/hud.gd`, `core/inputs.gd` |
| A controller-only test plays through every menu page and dialog at the Steam Deck's 1280x800, checking the focus, that everything fits and that no text is under 12 px | `tests/pad_runner.gd`, `tools/check.sh` |

## Unreleased - Phase A: release foundations

| Change | Files |
|---|---|
| The game is now **Burrow Wars** (no "Jam Edition"), with a placeholder cheese app icon embedded in the Windows exe along with its name and version. Settings move to the new user-data folder | `project.godot`, `export_presets.cfg`, `assets/ui/app_icon.*`, `tools/make_app_icon.py` |
| **Credits & Licences** page: team, asset sources, Godot's licence and every third-party notice compiled into the engine (read from the engine itself), and pixelfx's MIT licence | `ui/credits.gd`, `ui/main_menu.gd` |
| Asset licence ledger and an art and audio spec for the art redo | `docs/ASSET_LICENSES.md`, `docs/ART_SPEC.md` |
| **Display settings**: windowed / fullscreen / exclusive fullscreen (fullscreen by default; Alt+Enter or F11 toggles), V-Sync, frame rate limit, 3D resolution 50-100%. **Sound effects volume**, with Music and SFX on their own buses | `core/config.gd`, `core/sfx.gd`, `ui/settings_panel.gd` |
| Dug and blasted chunks are re-meshed on worker threads, so digging and explosions no longer stall the frame (7-17 ms per chunk before, well under 1 ms now) | `world/voxel_world.gd` |
| Terrain faces are merged into big quads, with each block's shading worked out in a new terrain shader: about **5x fewer triangles** (1.03 M to 204 k for a full map) for the same picture | `world/chunk_mesher.gd`, `assets/shaders/terrain.gdshader` |
| Settings and map saves are written to a temporary file and swapped in, so a crash mid-save can't corrupt them; clean shutdown (shared caches released, a stray HUD label removed); a **Quit game** button in the pause menu | `core/config.gd`, `world/voxel_world.gd`, `core/main.gd`, `core/sfx.gd`, `ui/hud.gd` |
| **Learn to Play**: a guided first match in seven steps, suggested to new players | `match/tutorial.gd`, `match/game_session.gd`, `ui/main_menu.gd` |

## Unreleased - Cheese crumbs, Wind-up Decoy, rats seen from the front and back, teleporters, impulse grenades

| Change | Files |
|---|---|
| Cheese crumbs: everyone carrying cheese drops a little pile of crumbs on the ground every 1.4 blocks, so a trail leads to them. Everyone sees it; crumbs last 25 s, then shrink away. None in water or mid-air. One MultiMesh draws them all | `match/match.gd`, `match/crumb_trail.gd`, `match/match_view.gd`, `core/config.gd` |
| Wind-up Decoy (trap, 14 scrap, single use): Q sets down a clockwork rat in your colours, with your class, your name and a Golden Cheese held high. It marches the way you face at a carrier's pace, hops up steps, turns at walls and leaves crumbs. An enemy's bonk sets it off like TNT; left alone it goes off after 20 s (with a "!!" warning); other blasts, lava and enemy mouse traps set it off early. Your team sees it labelled "Wind-up Decoy". Its body is an ordinary rat body outside the rat list, so it moves by the same rules but never scores, raids or takes a seat. Sent to online players in each snapshot; their bonks are checked by the server | `match/windup.gd`, `match/match.gd`, `match/class_defs.gd`, `actors/player_controller.gd`, `actors/rat_sprite.gd`, `match/game_session.gd`, `net/net_server.gd`, `net/net_client.gd` |
| Bots run after an enemy hauling cheese within 10 blocks (at about their height) when their own paws are empty, so they fall for Wind-up Decoys too and bonk them | `actors/bot_brain.gd` |
| Impulse Grenade (trap, 2 for 8 scrap), like Fortnite's: Q throws it, it sticks to the first thing it hits (ground, wall or a rat) and bursts 0.4 s later, throwing every rat within 4 blocks away from it - thrower and teammates too - along with loose cheese, dynamite and wind-ups. It damages nothing (no blocks, cracks, gadgets or TNT) and nobody drops cheese; carriers are heavier and fly 60% as far. Ctrl+Q sets one at your feet to launch yourself about 4 blocks up. A blue puck in flight; the burst is a swelling blue bubble with a plasma flash (pixelfx explosions/plasma-explosion), a new sound and icon. Online it travels in the dynamite snapshot | `match/dynamite.gd`, `match/match.gd`, `match/contraption_view.gd`, `match/match_view.gd`, `match/class_defs.gd`, `core/config.gd`, `net/net_server.gd`, `net/net_client.gd`, `tools/import_fx.py`, `tools/make_sfx.py`, `tools/make_icons.py` |
| Teleporter Set (construction, 16 scrap): a one-way pair of floor pads, like TF2's. Q puts down the entrance, then the exit; your team stands on a charged entrance for half a second and pops out at the exit, then it recharges for 6 s. Cheese can't go through (carriers are told so), the other team can't use them but can break them, and each rat has one set (dig your own pad to move it; a broken pad is replaced at half price). Charged entrances glow with rising rings and every trip flashes a beam at both ends, in team colour (pixelfx scifi/teleporter-pad and scifi/warp-in); a new teleport sound and icon. Online the server sends you and lists the pads in each snapshot | `match/match.gd`, `match/teleporter_view.gd`, `world/blocks.gd`, `world/chunk_mesher.gd`, `match/class_defs.gd`, `ui/hud.gd`, `net/net_server.gd`, `net/net_client.gd`, `tools/import_fx.py`, `tools/make_sfx.py`, `tools/make_icons.py` |
| Rats have a front and a back view as well as the side view, so you can see whether someone is looking at you: a rat facing your camera shows its face (both eyes, nose, whiskers), one facing away shows the back of its head and its tail, and side on it shows its side, now mirrored to whichever way it faces (it always faced right before). Your own rat is seen from behind. Idle, run and jump are drawn for every class (`assets/rats/<class>_front.png`, `_back.png`, made by `tools/rat_views.py`); other animations show the side view | `actors/rat_sprite.gd`, `tools/rat_views.py`, `assets/rats/` |
| Wind-up icon and a ratchet sound (`assets/sfx/windup.wav`); new loading-screen tips. Network protocol 9 | `tools/make_icons.py`, `tools/make_sfx.py`, `ui/loading_screen.gd`, `net/net.gd` |

## 2.1.0 - Knight shield, bubble shoes, decoys, loading screen, scrap texture (2026-11-18)

| Change | Files |
|---|---|
| Version 2.1.0, network protocol 8 (new block ids: 2.0 and 2.1 refuse each other with a clear message) | `project.godot`, `export_presets.cfg`, `net/net.gd` |
| Title screen tagline: "Bunker, Build, Bonk! Bring Home The Golden Cheese!" | `ui/main_menu.gd` |
| Bubble Shoes (gear, 10 scrap): J switches them on/off; stepping off an edge blows a bubble block under your feet (2 scrap each, pops after 10 s), so you can walk a bridge over a gap. Server-checked online | `actors/rat.gd`, `match/match.gd`, `net/net_server.gd`, `world/blocks.gd` |
| Cheese Decoy (trap, 12 scrap, single use): looks exactly like Golden Cheese to the other team, name included; digging it dazes them in a stink cloud. Your own team digs it back up | `match/match.gd`, `world/blocks.gd`, `ui/hud.gd` |
| Squeaker Pad (trap, 15 scrap): an enemy stepping on it squeaks for everyone nearby and drops an 8 s beacon for its team; three squeaks, then it's spent | `match/match.gd`, `world/blocks.gd`, `world/chunk_mesher.gd` |
| Placeholder sounds for the new items (squeak, pop, toot); the sound script is now `tools/make_sfx.py`. New icons. Network protocol 8 (new block ids) | `tools/make_sfx.py`, `tools/make_icons.py`, `net/net.gd` |
| Block-break bursts take the broken block's colour (hue-shifted like hit sparks, on a sheet as bright or dark as the block) | `match/match_view.gd` |
| The sparks knocked off a block while digging are fully that block's colour, highlights included (the hue shader can now colourise, not just shift hue) | `assets/shaders/fx_hue.gdshader`, `match/fx_sprite.gd`, `match/match_view.gd` |
| The shard burst when a block breaks or a cannonball hits it is the block's own colour (dirt brown, grass green, stone grey...), with just a little light and shade; cannon impacts were not tinted at all before | `assets/shaders/fx_hue.gdshader`, `match/match_view.gd` |
| Loading screen with a spinning cheese, a progress bar and a tip when a match starts or you join one. Behind it the map is generated on a worker thread and the whole world is meshed on every CPU core (nearest first), so the game no longer freezes and then stutters for a couple of seconds while chunks stream in; the match waits until it's ready | `ui/loading_screen.gd`, `core/main.gd`, `match/game_session.gd`, `world/voxel_world.gd`, `world/chunk_mesher.gd`, `world/map_generator.gd` |
| Generated water and lava always sit in a bank: open air beside or under them (a pond on a slope, the sewer channel over a cave, lava pools against tunnels) becomes dirt by water, stone by lava. No more see-through water walls or floating lava | `world/map_generator.gd` |
| Wall springs shove anyone who comes within a block of them (sides or diagonals, foot or head height, either team), not only rats that run into them | `actors/rat.gd`, `core/config.gd`, `match/class_defs.gd` |
| Bots stop raiding a base its team has stood guard in for 20 s (the match times each team's guard). Bots dash under exactly the player rules (now covered by a test) | `actors/bot_brain.gd`, `match/match.gd` |
| Bonks show stars and birds circling the dazed rat's head (pixelfx status/stunned) instead of the POW burst | `match/match_view.gd`, `assets/fx/dizzy.png`, `tools/import_fx.py` |
| Dig sparks fly from around the crosshair on the face you hit, scattered a little differently each hit (others' digging: a random spot on the face toward you), with more chips | `match/match_view.gd`, `match/game_session.gd` |
| The raid alarm is a soft two-tone chime, 10 dB quieter than the old grinding siren | `match/match_view.gd`, `assets/sfx/alarm.wav`, `tools/make_sfx.py` |
| HUD: the gadget and gear slots have a fixed width (long names end in "..."), and the abilities panel is smaller and sits to the right of the hotbar instead of over it | `ui/hud.gd` |
| Bots mine scrap within about 5 blocks when they aren't hauling cheese, and bank half of what they mined into the team stash pool whenever they're at base or beside a stash | `actors/bot_brain.gd` |
| Bots fall for the other team's Cheese Decoys (and ignore their own) | `actors/bot_brain.gd`, `match/match.gd` |
| Bubble Shoes out of scrap: the next step off an edge is a plain fall, no hovering; online the cost is counted on your own game straight away | `actors/rat.gd` |
| Other rats' digging is about 9 dB quieter and fades faster with distance (your own digging is unchanged); dash and ground pound sounds are softer | `match/match_view.gd` |
| Scrap blocks have a pixel-art texture (a jumble of nuts, washers, springs, screws, a red clamp and a yellow plug in oily grime), turned and mirrored per face. Blocks can now have textures: `assets/blocks/<name>.png` | `world/block_textures.gd`, `world/chunk_mesher.gd`, `assets/blocks/scrap.png`, `tools/make_block_textures.py` |
| Hit sparks take the colour of the block being hit (a hue-shift shader); painted blocks burst in their own colour | `match/fx_sprite.gd`, `match/match_view.gd`, `assets/shaders/fx_hue.gdshader` |
| Spilled water and lava slope down to the ground at their edges instead of ending in see-through cubes; pools held by banks stay level, and the surface rises to meet liquid stacked above | `world/chunk_mesher.gd`, `world/voxel_world.gd` |
| TNT visibly cracks Team Gates (two blasts break one) and blows up Team Blocks of either team; the workshop says so | `match/match.gd`, `match/class_defs.gd` |
| Dash plays a whoosh along the ground (mirrored to the dash direction) | `match/match_view.gd`, `assets/fx/dash.png` |
| Ground pound: a full double jump landed flat gives the block underfoot a dig hit (TNT lights); server-checked online | `actors/rat.gd`, `match/match.gd`, `net/net_server.gd`, `assets/fx/pound.png` |
| The jetpack lifts half as strongly while you carry cheese | `actors/rat.gd`, `core/config.gd` |
| Paint moved to 8 (chisel 9, pantograph 0 as before) | `core/inputs.gd`, `ui/hud.gd` |
| Rat Knight Shield (gear, 12 scrap): J raises it for 5 s; bonks, cannonballs and wrecking balls bounce off and you keep your cheese, but carrying cheese behind it you move a quarter slower; 8 s cooldown. Server-checked online | `actors/rat.gd`, `match/match.gd`, `match/siege.gd`, `match/class_defs.gd`, `net/net_server.gd`, `ui/hud.gd`, `assets/fx/shield_*.png`, `tools/make_icons.py` |

## 2.0.0 - Lobby playground, deep caves, pixel effects, art pipeline (2026-11-18)

| Change | Files |
|---|---|
| Version 2.0.0, network protocol 7 (the wire format and block list changed: 1.9 and 2.0 refuse each other with a clear message) | `project.godot`, `export_presets.cfg`, `net/net.gd` |
| Team gates cost scrap again: 7 for everyone, 3 for Builders | `match/class_defs.gd` (`price`), `match/match.gd`, `ui/hud.gd` |
| Springs fling any rat or loose cheese within a block of their sides (any team), not only what lands on top | `actors/rat.gd`, `match/match.gd` |
| Team Stash (12 scrap, max 2): a placeable door into your team's shared pool of scrap, dirt, stone, ice and obsidian (no cheese), also reachable at base with B. Only 5 TNT blasts break it; the pool survives | `world/blocks.gd`, `match/match.gd`, `ui/hud.gd`, `net/*` |
| Placed traps (mouse trap, sticky, pitfall, wall spring) take 5 digs for their own team and 15 for the other team or a blast | `match/match.gd` |
| Gear slot (J): one piece worn at a time. Jetpack (14 scrap): 1.1 s of lift, then 5 s to cool down | `actors/rat.gd`, `match/class_defs.gd`, `ui/hud.gd`, `actors/player_controller.gd` |
| Fix: the ground right beside a base could be dug but never built on, so a moat dug around a base could not be filled. Base protection now covers the base itself and grows sideways only | `world/map_generator.gd` |
| Pixel-art icons (16x16) for every gadget, trap, siege machine, gear, material, tool and ability, shown on the hotbar, abilities panel, workshop, team stash, inventory and main menu buttons; class buttons show each class's rat. Icons are PNGs in `assets/icons/` (drawn by `tools/make_icons.py`) and can be replaced with your own art | `ui/icons.gd`, `ui/hud.gd`, `ui/main_menu.gd`, `assets/icons/`, `tools/make_icons.py` |
| Rat art is one sprite sheet per class (72x72 cells, a row per animation) instead of 208 single-frame PNGs. Team colour is painted in magenta and swapped for Blue or Red when the sheet loads, so each class is drawn once. `tools/rat_sheets.py` previews the team colours, packs/unpacks sheets, and draws `docs/rat_sheet_layout.png` | `actors/rat_sprite.gd`, `ui/icons.gd`, `assets/rats/`, `tools/rat_sheets.py` |
| Icons are one sheet, `assets/icons/icons.png` (layout in `docs/icon_sheet_layout.png`); single-icon PNGs still override. The menu panel frame is an editable image, `assets/ui/panel_frame.png` | `ui/icons.gd`, `ui/icon_sheet.gd`, `ui/ui_kit.gd`, `tools/make_icons.py` |
| Bots heading home bridge any gap, climb out of moats near the door instead of walking away, buy and fire jetpacks, and dash on long open runs | `actors/bot_brain.gd` |
| Pixel-art effect animations (from the MIT pixelfx library): TNT explosions, block breaks coloured per material (dirt, stone, ice, scrap, obsidian, wood), hit sparks, BONK pow, pickup sparkle, respawn and cannon puffs, a deposit firework, and a jetpack flame worn on the rat's back. Sheets live in `assets/fx/` and can be redrawn | `match/fx_sprite.gd`, `match/fx_sheets.gd`, `match/match_view.gd`, `assets/fx/`, `tools/import_fx.py` |
| Dust puffs for dashing, jumping and hard landings (a fall of about 3 blocks or more, with a thud) | `actors/rat.gd`, `match/match.gd`, `match/match_view.gd` |
| Water and lava splashes: a rat dropping into water or leaping out of it splashes (bobbing at the surface or wading in from the bank does not), and so does loose cheese. Lava splashes in orange with a sizzle when a rat touches it or an item lands on it | `actors/rat.gd`, `match/match.gd`, `match/match_view.gd`, `assets/sfx/splash.wav`, `assets/sfx/sizzle.wav` |
| Online, a player's game reports its own dash, jump, landing and splash effects; the server plays them for everyone (whitelisted, rate-limited) | `match/match.gd`, `net/net_server.gd` |
| Minecraft-style caves in the lower third of the map: winding tunnel networks that swell, narrow and fork, with rooms, and three tunnels per side that climb out to the surface. The old round noise caves are rarer | `world/map_generator.gd` |
| More lava down deep: tunnels that reach the bottom are lava lakes, some deep rooms have lava floors, and about half the sectors hide a small lava pocket (roughly 3-4x the lava above the bottom layer). None within 20 blocks of a base | `world/map_generator.gd` |
| The lower third is richer: about twice the scrap and 1.7x the cheese, much of it set into cave walls where it shows. Both halves still get exactly the same | `world/map_generator.gd` |
| Lobby playground: a hosted game opens in a playground island (trampoline park, conveyor loop, a cannon battery anyone can man, a bullseye wall to fling each other at, a lava hot tub, a block tower to knock down, a diving tower over the lake). Everyone wears a jetpack, everything is free, and teammates can bonk and shoot each other twice as hard. The match starts only when the host presses Enter; after it, Back to the lobby returns everyone there. A "Lobby" option in the host setup turns it off | `world/map_generator.gd`, `match/match.gd`, `match/siege.gd`, `core/main.gd`, `ui/hud.gd`, `ui/main_menu.gd`, `net/net_server.gd` |
| Dedicated servers hold a 30 s playground lobby before each round (`--lobby S`, 0 turns it off); the countdown runs only while someone is connected | `net/dedicated_server.gd`, `net/net_client.gd` |

## 1.9.0 - Review fixes, line-of-sight names, loaded dash (2026-11-17)

| Change | Files |
|---|---|
| Fix: an online player on an enemy sticky trap was corrected by the server every tick and frozen in place. The sticky slowdown is now part of the shared rat simulation | `actors/rat.gd`, `match/match.gd` |
| Fix: springs made no sound or BOING for online players; their game reports the bounce and the server plays it for everyone (rate-limited) | `match/match.gd`, `net/net_client.gd`, `net/net_server.gd` |
| Painted blocks are dyed dirt: 2 hits. Left-click paint works on dirt and painted blocks only, so it can never weaken a stone wall | `world/blocks.gd`, `match/match.gd` |
| Fix: a forged blueprint without a mask key errored on the server; it is now refused as malformed | `match/blueprint.gd` |
| Online players no longer generate a map that the server's snapshot replaces (about 0.7 s saved per join and per round) | `match/match.gd` |
| Fix: carving, dabbing paint and breaking a block turned dirt into stone; dabs now refund (and cost in the pantograph) as dirt | `match/match.gd`, `match/blueprint.gd` |
| Server encodes each snapshot and event batch once for all players and reads the peer list once per tick (net protocol 6) | `net/net_server.gd`, `net/net.gd` |
| Fix: loose cheese on a spring bounced forever (and played BOING forever); each launch now nudges it sideways so it hops off | `match/match.gd` |
| Loose cheese floats up to the surface of water instead of sinking | `match/match.gd` |
| Fix: bots mined cheese through walls; they now need a clear line of sight, otherwise they dig toward it | `actors/bot_brain.gd` |
| Enemy name tags only show while you have line of sight to that rat (glass, water, team gates and chiselled holes count as see-through); teammates always show | `world/voxel_world.gd` (`line_of_sight`), `match/game_session.gd`, `actors/rat_sprite.gd` |
| Dash while carrying cheese: burst 50% / 40% / 30% of normal for 1 / 2 / 3+ cheese, and it costs 40 stamina instead of 25 | `actors/rat.gd`, `core/config.gd` |
| Cleanup: removed the unused Team Block ability code, `Blocks.mirror`, `LiquidFlow.wake_all`; one `MapGenerator.in_any_base` rule and one `Match.wire_aim` helper replace copied code | several |

## 1.8.0 - Team Block gadget, cheese dash, team-coloured menus (2026-11-16)

| Change | Files |
|---|---|
| Team Block is a Q-slot gadget: Builders start with 6, anyone can buy 4 for 4 scrap, digging your own gives it back. The Builder's F ability is gone | `match/class_defs.gd`, `world/blocks.gd` |
| Carrying cheese halves your dash | `actors/rat.gd` |
| Menus: grained wood panels framed blue (top/left) and red (bottom/right), generated in code as a 9-slice | `ui/ui_kit.gd` |

## 1.7.0 - Big goals, map export/import, paint brush, pantograph transforms (2026-11-16)

| Change | Files |
|---|---|
| Cheese goal up to 250; every race map holds at least 2.5 cheese per point of goal, spread by sector and split evenly | `world/map_generator.gd`, `match/match.gd`, `ui/main_menu.gd`, `net/dedicated_server.gd` |
| Esc > Export map (offline or hosting) saves the map with carvings, gate layers and machines | `ui/hud.gd`, `world/voxel_world.gd` |
| Map picker on Cheese Race, Host and Free Build setup: import a saved map as a bot race, a hosted game or Free Build. Races get both bases stamped back and cheese topped up in matching pairs. Maps folder button | `ui/main_menu.gd`, `world/map_generator.gd`, `match/match.gd` |
| Dedicated servers take `--map file.bwmap` | `net/dedicated_server.gd` |
| Paint slot + left click dyes dirt, stone or painted blocks (other blocks are dug as usual) | `match/match.gd`, `actors/player_controller.gd`, `net/net_server.gd` |
| Pantograph: Z mirrors, Y flips upside down, U inverts (filled <-> empty), alongside X rotate; carvings transform too | `match/blueprint.gd`, `actors/player_controller.gd`, `core/inputs.gd` |

## 1.6.0 - Procedural maps (2026-11-16)

| Change | Files |
|---|---|
| Bigger world: 128 x 128 (was 96 x 48), 64 tall | `world/voxel_world.gd` |
| Procedural terrain: plains, ridged snow-capped mountain ranges and valleys with lakes, different every seed | `world/map_generator.gd` |
| Bases in opposite corners; the map has exact 180-degree symmetry so both sides get identical terrain and resources | `world/map_generator.gd`, `world/blocks.gd` (`rotate180`) |
| Scrap and cheese scattered by sector across the whole map (scrap in nearly every 16 x 16 area) | `world/map_generator.gd` |
| Sewer runs from just outside each base to the centre chapel; lava basins, ruins, vaults and dikes placed by seed | `world/map_generator.gd` |
| Faster loading: generated maps are cached, cheese indexing uses a search, and chunks near you are built first while the rest stream in | `world/map_generator.gd`, `world/voxel_world.gd`, `match/game_session.gd` |
| Bots find the doorway of a corner base | `actors/bot_brain.gd` |
| Map tests: exact symmetry, equal resources per side, scrap spread, plains + mountains + valleys present | `tests/test_runner.gd` |

Free Build maps saved by earlier versions do not load (different world size). Net protocol 4.

## 1.5.0 - Playtest round 2 (2026-11-16)

| Change | Files |
|---|---|
| Wood is scenery (breaks, gives nothing); removed from stash, hotbar, shop, chisel, pantograph. Paint is slot 5 | `world/blocks.gd`, `match/class_defs.gd`, `core/inputs.gd`, `ui/hud.gd` |
| 36 paint colours: greys, in-between shades, 10 see-through glass colours. Paint costs dirt (stone when out of dirt), gives dirt back, 3 hits | `world/blocks.gd`, `world/chunk_mesher.gd`, `match/match.gd`, `ui/hud.gd` |
| Ladders, springs, conveyors, wall springs and highways can go inside your own team gate | `world/voxel_world.gd`, `match/match.gd`, `actors/rat.gd`, `net/*` |
| G puts cheese where you look; springs and wall springs move loose cheese | `match/match.gd`, `actors/player_controller.gd` |
| Lava: first touch bounces you; a second touch spills your load and sends you home | `match/match.gd`, `actors/rat.gd`, `match/match_view.gd` |
| Mouse wheel scrolls the Q gadget (Alt + wheel zooms the camera); hotbar shows the real "next" key | `actors/player_controller.gd`, `ui/hud.gd` |
| Super Dig 4 s and Patch 5 s cooldowns | `match/class_defs.gd` |
| Play Online can host a Free Build map; menu says "Cheese Race (Bot Game)" | `ui/main_menu.gd` |
| Music volume at the top of the Esc menu | `ui/hud.gd` |
| Fix: the sea no longer shows as a blue sheet through underground tunnels | `match/game_session.gd` |

## 1.4.0 - Online multiplayer, flowing water (2026-11-16)

| Change | Files |
|---|---|
| Online multiplayer: Play Online menu (join by address or from the public server list), host a game from a normal Cheese Race; players take bot seats and bots take them back | `net/net.gd`, `net/net_server.gd`, `net/net_client.gd`, `ui/main_menu.gd`, `core/main.gd`, `match/game_session.gd` |
| Dedicated server mode (`--headless -- --server`): always-on, bots fill teams, new map after each win, idles when empty | `net/dedicated_server.gd` |
| Match runs as authority or replica; every request goes through `Match.remote` on a client and is re-validated by the server | `match/match.gd`, `match/siege.gd`, `actors/rat.gd`, `world/voxel_world.gd` |
| Online games never pause; Free Build map loading is offline-only | `ui/hud.gd` |
| Public server list read from `servers.json` in this repository | `servers.json`, `ui/main_menu.gd` |
| Multiplayer end-to-end tests with real processes (dedicated, player-hosted, round rollover) | `tests/net_client_test.gd`, `tests/net_host_test.gd`, `tools/net_check.sh` |
| Water flows like lava, faster and further (reach 5); lava touching water turns to stone with a hiss of steam | `match/liquid_flow.gd` (was `lava_flow.gd`), `match/match.gd`, `match/match_view.gd` |
| Windows export preset (single-file exe) | `export_presets.cfg` |

## 1.3.0 - Colours, highway layer, wrecking-ball table (2026-11-16)

| Change | Files |
|---|---|
| Painted blocks in 12 colours: slot 6 places full blocks, C opens the colour picker | `world/blocks.gd`, `match/match.gd`, `ui/hud.gd`, `actors/player_controller.gd`, `core/inputs.gd` |
| Chisel adds painted microvoxels in the picked colour (each microvoxel remembers its own colour; saved, copied and pasted with it) | `world/voxel_world.gd`, `world/chunk_mesher.gd`, `match/blueprint.gd` |
| Highway is a thin layer on top of a block's face; the block stays | `world/blocks.gd`, `world/chunk_mesher.gd`, `actors/rat.gd`, `match/match.gd` |
| A conveyor laid into the floor beside a siege machine moves it the way the conveyor faces | `match/siege.gd` |
| Wrecking ball: dirt 1 hit, stone 2, obsidian 4, team gate 10 (TNT still needs 2 blasts for a gate) | `match/siege.gd`, `match/match.gd`, `core/config.gd` |
| Hotbar slots narrowed so seven slots fit at 1280x720 | `ui/hud.gd` |

Already true and now covered by a test: an enemy bonk throws a pilot off their machine and
knocks them back. Tests: 526 assertions in 48 tests; smoke test 83 steps.

## 1.2.0 - Playtest changes (2026-11-16)

| Change | Files |
|---|---|
| Rats can leap out of water (hold or tap Space at the surface) | `actors/rat.gd` |
| Flowing lava + three underground lava basins per side | `match/lava_flow.gd` (new), `world/map_generator.gd`, `match/match.gd` |
| Q on a ladder extends the stack up or down by which half you aim at | `match/match.gd` |
| R changes the Q slot; T pilots siege machines | `core/inputs.gd` |
| Digger: Burrow Sense removed, normal dig by default, Super Dig ability | `match/class_defs.gd`, `match/match.gd` |
| Builder: free team gates, Team Block ability replaces Highway | `match/class_defs.gd`, `match/match.gd`, `ui/hud.gd` |
| Team blocks (solid for one team only) | `world/blocks.gd`, `world/chunk_mesher.gd` |
| Team gate is a plain transparent block; water is more see-through | `world/chunk_mesher.gd`, `world/blocks.gd` |
| Highways and conveyors are laid into the aimed floor block | `match/match.gd` |
| Outline target square; bright edge sets conveyor direction | `actors/player_controller.gd` |
| Ice: rats and loose objects slide off the end | `actors/rat.gd`, `match/match.gd` |
| Roughly twice the scrap | `world/map_generator.gd` |

Tests: 467 assertions in 43 tests; smoke test 76 steps. One thing to know if you
rebound keys earlier: saved custom bindings win over the new R / T defaults.

## 1.1.0 - Siege Engineering & Advanced Voxel Tools (2026-11-16)

Built on top of the 1.0 jam project; nothing was rebuilt.

### New systems

| System | Where | What it does |
|---|---|---|
| Microvoxel storage, meshing, collision, raycast | `world/voxel_world.gd`, `world/chunk_mesher.gd`, `actors/rat.gd` | Any carved block keeps a 7x7x7 mask. Rats collide with the carved shape and auto-climb ledges up to 4 microvoxels. Saved in map format v2 (v1 maps still load). |
| Chisel (key 9) | `match/match.gd`, `actors/player_controller.gd` | Left mouse carves one microvoxel, right mouse adds one. Zero-sum economy: 343 microvoxels = 1 block, tracked per rat. |
| Pantograph (key 0) | `match/blueprint.gd`, `match/match.gd` | Two corners copy up to 9x9x9, X rotates, ghost preview turns red when illegal, right mouse pastes. Costs materials; never copies cheese, scrap, gadgets, TNT or machines. |
| Mobile TNT | `match/dynamite.gd` | Thrown (Q) or set down (Ctrl+Q) stick with a 3 s fuse. Bounces, slides on ice, rides conveyors, is launched by springs and wall springs, glued by sticky traps, jolted by mouse traps, drops through pitfalls. |
| One blast model | `Match.blast()` | TNT and Mobile TNT share it: damage falls off with distance and respects block durability; chains; knockback only. |
| Siege machines | `match/siege.gd`, `match/contraption_view.gd` | Scrap Cannon, Wrecking Crane, Bulldozer. R mans / leaves, mouse aims, left mouse works. Moved only by conveyors (under or beside), slide on ice, stop when blocked, fall when unsupported, operator rides along. |
| New traps | `world/blocks.gd` | Sticky trap, pitfall, wall spring. |
| Terrain | `world/blocks.gd`, `world/map_generator.gd` | Obsidian is 12 hits and drops obsidian (slot 5); obsidian dikes and surface stone boulders, mirrored; stone/obsidian/brick get a mottled face texture. |

### Design and balance changes (made for fun and fairness)

- **Vault raids.** Stand in the enemy base for 3 s to steal one banked cheese. Everyone hears an alarm; a defender standing in their own base locks the vault. Gives gates, traps and siege a target, and gives the losing team a comeback.
- **Carry speed scales with load:** 45% / 34% / 25% for 1 / 2 / 3 cheese (was a flat 25%). One cheese is a brisk jog; a full haul is a real gamble.
- **Digger hits twice as hard** on the aimed block (stone in 2 swings, obsidian in 6). It is now the fastest tunneller as well as the widest, and stays the slowest walker.
- **Bots raid and defend.** A team 2+ behind sends half its bots at your vault; bots near home chase raiders.
- **Blasts respect durability.** TNT no longer deletes everything in range: stone at the edge is cracked, obsidian needs three charges.
- Siege prices 26-30 scrap, at most 2 of each in the pack; Mobile TNT 7 scrap for 2.

### Controls added

5 obsidian, 9 chisel, 0 pantograph, X rotate blueprint, R use/leave machine, Ctrl+Q gentle placement. All rebindable; no existing key changed.

### Tests

411 gameplay assertions in 37 tests (was 179 in 21) and a 67-step smoke test that drives every new system in the running game. See `docs/TEST_RESULTS.md`.
