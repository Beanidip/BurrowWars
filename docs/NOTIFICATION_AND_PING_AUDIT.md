# Notification and Ping Audit

Audit date: 2026-12-09, branch `a1-sauce`. Read-only scan of every place the game tells the player
something: `scripts/ui/hud.gd` (sticky note, banners, hand notes, JIT hints, screen-space markers),
`scripts/match/match_view.gd` and `menagerie_view.gd` (fx -> floating text, rings, sounds),
`capture_view.gd`, `chalk_view.gd`, `ping_view.gd`, `contraption_view.gd`, `crumb_trail.gd`, the
server systems that emit `Match.toast` / `Match.fx` / `Match.markers` (`match.gd`, `menagerie.gd`,
`moon_cheese.gd`, `cheese_express.gd`, `capture.gd`, `cat_attack.gd`, `meteors.gd`, `extras.gd`,
`setup_phase.gd`, `paperweights.gd`, `grapple.gd`, `pings.gd`, `tutorial.gd`, `game_session.gd`),
`player_controller.gd` / `comms_input.gd` (hand notes), and `net_server.gd` / `net_client.gd` /
`admin.gd` (online notices). Code is the source of truth; `docs/HUD_MESSAGES.md` is out of date in
several strings (noted below). Line numbers are as of commit `b6d67f3` ("No blinking cheese, ..."), which landed during the scan
and already removed the mushroom boost popup, the chalk tunnel-mouth marker and several blinks; those
rows say "done" or "before b6d67f3".

How the channels behave (the "Duration" column uses these):

- **Log (sticky note)**: `Hud._push_toast` (hud.gd:1734). A line on the pinned note, top right.
  Holds 3.5 s, fades 0.8 s (**4.3 s**). Only the newest 4 lines are kept: a fifth pushes the oldest
  out at once. Hidden while any dialog is open (hud.gd:1566). No sound of its own. Server toasts
  carry a team (-1 = everyone) and are filtered on the client (hud.gd:1729).
- **Log (hand note)**: `PlayerController.notice` -> `Hud._say_note` (hud.gd:1153). One cream scrap
  centred just above the stamina bar (bottom centre). Holds 1.8 s, fades 0.6 s (**2.4 s**); a new one
  replaces it. Online server refusals arrive here too (net_client.gd:426 -> game_session.gd:249).
- **3D Ping (float text)**: `MatchView._float_text` (match_view.gd:1153). A Label3D that rises 1 block
  and fades over its life (default **0.9 s**). `no_depth_test`, `fixed_size`, no distance cap: seen
  through walls, by every player, anywhere on the map.
- **Edge Icon (HUD marker)**: `Hud._update_markers` (hud.gd:1657) draws every `Match.markers` entry
  of your team as an icon + distance (icons: Beacon, Cheese, Home, Cheese here, Cheese!, RAID!, and
  ping kinds) or as text `v <text> <N>m`. Markers behind the camera are skipped, except Home while
  you carry cheese, which pins to the screen edge as `< N` / `N >`. Lifetime = the marker's `ttl`.
- **Banner Text**: fixed HUD text pieces (setup banner and countdown, Menagerie knockout banner,
  lobby banner, spectator tag, context card lines).

| Event / Trigger | Visual Type (Banner Text / 3D Ping / Edge Icon / Log) | Exact Text Shown | Duration | Has SFX? | Code Location | Recommendation (Keep / Sticky-Note Only / SFX Only / Cut) |
|---|---|---|---|---|---|---|
| **MATCH START BRIEFINGS** | | | | | | |
| Cheese Race starts | Log (sticky note) | Dig for golden cheese and carry it back to your base. First to %d wins! | 4.3 s | No | hud.gd:216 | Keep (shorten; 4.3 s is too short for long intros) |
| Scrap Race starts | Log (sticky note) | SCRAP RACE: mine orange scrap and carry it home to bank it. First to %d scrap wins! Cheese you bank makes your team's scrap worth more. | 4.3 s | No | hud.gd:214 | Keep (shorten to one line) |
| Capture the Cheese starts | Log (sticky note) | CAPTURE THE CHEESE: touch the enemy's Giant Cheese Wheel to hoist it, and bring it to your own pedestal while yours is home. It's heavy: teammates close by help you haul it. %s shoves it forward. First to %d captures wins! | 4.3 s | No | hud.gd:211 | Keep (shorten; 45 words in 4.3 s cannot be read) |
| Menagerie starts (HUD copy) | Log (sticky note) | MECHANICAL MENAGERIE: everyone is one colony. By day gather scrap, build sentries (%s) and wreck the machines' nests; by night guard the vault. Your Tools pocket (%s) holds the Tinker Wrench (%s whacks, %s repairs / upgrades) and the Pump Gun (%s pumps a machine till it bursts). | 4.3 s | No | hud.gd:208 | Keep one (this one; move the tool how-to to How to Play) |
| Menagerie starts (server copy) | Log (sticky note) | MECHANICAL MENAGERIE: the machines raid at night. Gather and build by day, hunt their nests, guard the vault! | 4.3 s | No | menagerie.gd:421 | Cut (duplicate of the HUD intro) |
| Playground (lobby) entered | Log (sticky note) | The playground! Everything is free and you wear a jetpack (%s). Man a cannon (%s) and fling your friends at the bullseye. | 4.3 s | No | hud.gd:202 | Keep |
| Free Build entered | Log (sticky note) | Free Build: %s toggles flight, %s saves the map, %s loads it. Everything is free. | 4.3 s | No | hud.gd:205 | Keep |
| Meteor Shower on | Log (sticky note) | METEOR SHOWER: when a red ring appears, get out of it! Each meteor leaves scrap in its crater. | 4.3 s | No | hud.gd:218 | Keep (but merge mutators into one line) |
| Lava Rise on | Log (sticky note) | LAVA RISE: from 1 minute in, lava climbs up from the bottom of the map. Don't dig too deep for too long! | 4.3 s | No | hud.gd:220 | Cut (the 55 s warning at extras.gd:139 covers it) |
| Flash Freeze on | Log (sticky note) | FLASH FREEZE: at 45 seconds every drop of water turns to ice. | 4.3 s | No | hud.gd:222 | Cut (the 40 s warning at extras.gd:198 covers it) |
| Other modifiers on | Log (sticky note) | MODIFIERS: a, b, c | 4.3 s | No | hud.gd:228 | Keep (fold the named mutators into this one line) |
| Setup Phase on | Log (sticky note) | SETUP PHASE: %d seconds to build on your side of the wall, and %d scrap each to spend on highways, springs and traps. No cheese yet. %d s in, Scouts can slip through to lay traps - bonk any that get across! | 4.3 s | No | hud.gd:230 | Keep (shorten; setup banner already shows the rules) |
| Cat Attack on | Log (sticky note) | CAT ATTACK: when a paw's shadow grows over you, RUN - or get squished and sent home. | 4.3 s | No | hud.gd:233 | Keep (fold into MODIFIERS line) |
| Fungal Outbreak on | Log (sticky note) | FUNGAL OUTBREAK: giant mushrooms will sprout across the battlefield. | 4.3 s | No | hud.gd:235 | Cut (no player action needed) |
| Cheat-code match | Log (sticky note) | CHEAT CODE: infinite scrap, materials and gadgets for everyone this match! | 4.3 s | No | hud.gd:237 | Keep |
| **SCORE, CARRYING AND BANKING** | | | | | | |
| Your team's score goes up (race modes, incl. Moon / Express banks) | Log (sticky note, own team only) | +%d %s banked  -  %s %d / %d | 4.3 s | No (the deposit fx has the sound) | hud.gd:1610 (`_match_cues`) | Cut (duplicate of the server deposit line and of every bank callout; scoreboard shows it) |
| Anyone banks cheese (race) | Log (sticky note, everyone) | %s banked %d cheese for %s!  (scrap x%.2f) | 4.3 s | Yes: cheese_deposit_fanfare + firework + team burst (`deposit`) | match.gd:984; fx match_view.gd:921 | Keep (score change) |
| Anyone brings cheese home (Menagerie) | Log (sticky note) | %s brought %d cheese home to the vault (%d). | 4.3 s | Yes: cheese_deposit_fanfare (`deposit`) | match.gd:982 | Sticky-Note Only (already; fine) |
| Scrap banked, 10+ (Scrap Race) | Log (sticky note) | %s banked %d scrap for %s! | 4.3 s | Yes: discovery_chime + burst (`deposit_scrap`) | match.gd:1001; match_view.gd:915 | Keep |
| Your paws fill up | Log (sticky note) | Paws full (%d/%d) - take it home! | 4.3 s | No | hud.gd:1614 | Cut (ID card cheese row and context line already say it) |
| Carrying cheese (persistent) | Banner Text (context card, bottom right) | Carrying cheese: get to your base! | until you bank / drop it | No | hud.gd:1425 | Cut (Home marker pulses gold for this) |
| Home marker (always; pulses gold and pins to the screen edge while carrying) | Edge Icon | - (home icon + distance; off-screen `< %d` / `%d >`) | permanent | No | hud.gd:1667, edge arrow hud.gd:1716 | Keep (the one marker a carrier must act on) |
| Cheese crumbs behind every carrier | 3D Ping (ground decal) | - | 25 s each (`CRUMB_TIME`), last 4 s shrinking | No | match.gd:818 -> crumb_trail.gd | Keep (subtle, tracking gameplay) |
| Cheese relay caught | 3D Ping (float text) | RELAY! | 0.9 s | Yes: pop (`relay_catch`) | match_view.gd:852 | SFX Only |
| Scrap mined from an ore block | 3D Ping (float text) | +%d scrap | 0.9 s | Yes: discovery_chime (`scrap`) | match.gd:1228; match_view.gd:920 | SFX Only (very frequent; the chit counts it) |
| Match point (a team near the goal) | - (music only) | - | until the match ends | Yes: music speeds up (`Sfx.hurry`) | game_session.gd:343, match.gd:1005 | Keep (SFX only is right) |
| Match won / lost | Banner Text (results screen) | (results screen) | until dismissed | Yes: win_fanfare / lose_tune | game_session.gd:390, hud.gd:3220 | Keep |
| **VAULT RAIDS** | | | | | | |
| A raider starts lifting your cheese | Log (sticky note, both teams) | ALARM! %s is raiding the %s vault! | 4.3 s | Yes: alarm (everyone) | match.gd:952; match_view.gd:1006 | Keep (defenders must act) |
| Raid marker on the robbed base | Edge Icon (defenders only) | - (raid icon + distance) | 8 s | No | match.gd:954 | Keep |
| A cheese is stolen from a vault | Log (sticky note) | %s stole a cheese from the %s vault! | 4.3 s | Yes: cheese_munch (`pickup`) | match.gd:967 | Sticky-Note Only (already) |
| You are raiding (progress) | Banner Text (context card) | Raiding the vault...  %d%% | while raiding (3 s) | No | hud.gd:1438 | Keep |
| You stand in a defended vault | Banner Text (context card) | A defender is home - the vault is locked while they stand in it | while it applies | No | hud.gd:1440 | Keep |
| **HAZARDS, TRAPS, KNOCKS** | | | | | | |
| Teammate bounces off lava (1st touch) | Log (sticky note, own team) | Ouch! %s bounced off the lava. Touch it again and it's back to base. | 4.3 s | Yes: sizzle + tnt_pop (`lava`) | match.gd:893 | Cut (the bounce and HOT! say it) |
| Lava touch puff | 3D Ping (float text) | HOT! | 0.9 s | Yes: sizzle + tnt_pop | match_view.gd:779 | SFX Only |
| Teammate drops everything in lava (2nd touch) | Log (sticky note, own team) | %s got a hot tail and dropped everything! | 4.3 s | Yes (same `lava` fx) | match.gd:898 | Sticky-Note Only (teammates may want the cheese) |
| Teammate sent home after lava | Log (sticky note, own team) | %s is back at base, nursing a hot tail. | 4.3 s | No | match.gd:909 | Cut |
| Anyone steps on a mouse trap | Log (sticky note, everyone) | SNAP! %s stepped on a mouse trap. | 4.3 s | Yes: bonk + wood break (`trap`) | match.gd:931 | Cut (map-wide spam) |
| Mouse trap snaps | 3D Ping (float text) | SNAP! | 0.9 s | Yes: bonk | match_view.gd:678 | SFX Only |
| Squeaker pad catches an enemy | Log (sticky note, pad's team) | A squeaker pad caught %s! | 4.3 s | Yes: squeak (`squeak`) | match.gd:2229 | Cut (marker below says it) |
| Squeaker pad beacon | Edge Icon (pad's team) | v SQUEAK! %s %dm | 8 s (`SQUEAKER_MARK`) | Yes: squeak | match.gd:2227 | Keep (tells you where to go) |
| Squeaker pad puff | 3D Ping (float text, everyone) | SQUEAK! | 0.9 s | Yes: squeak | match_view.gd:737 | SFX Only |
| Anyone digs into a Cheese Decoy | Log (sticky note, everyone) | %s dug into a Cheese Decoy. Pee-yew! | 4.3 s | Yes: toot (`decoy`) | match.gd:2214 | Sticky-Note Only (placer's team only) |
| Cheese Decoy stink | 3D Ping (float text) | DECOY! | 0.9 s | Yes: toot | match_view.gd:733 | SFX Only |
| A team stash is blown up | Log (sticky note, everyone) | A %s team stash was blown apart! (The team's pool is safe.) | 4.3 s | Yes: break sound (`break`) | match.gd:3021 | Sticky-Note Only (owner team only) |
| Bonk lands | 3D Ping (float text) | BONK! | 0.9 s | Yes: bonk + dizzy stars | match_view.gd:674 | SFX Only (the stars show it) |
| Shield blocks a hit | 3D Ping (float text) | BLOCKED! | 0.9 s | Yes: mine_obsidian | match_view.gd:765 | SFX Only |
| Spring / bounce gizmo used | 3D Ping (float text) | BOING! | 0.9 s | Yes: block_place (pitched) | match_view.gd:785 (emitted from match.gd, dynamite.gd, capture.gd) | Cut (very frequent) |
| Rat or TNT thrown (Grapple Gloves, TNT) | 3D Ping (float text) | WHEE! | 0.9 s | Yes: squeak | match_view.gd:887 | Cut (also fires on TNT throws: dynamite.gd:75) |
| Rat fired from a cannon | 3D Ping (float text) | WHEEE! | 0.9 s | Yes: siege_cannon + pop | match_view.gd:991 | SFX Only |
| TNT fuse lit | 3D Ping (float text) | !! | fuse time (min 0.4 s) | Yes: siege_grind (`fuse`) | match.gd:2556; match_view.gd:927 | Keep (danger: act now) |
| Wind-up Decoy about to burst | 3D Ping (float text) | !! | warn time (min 0.4 s) | Yes: windup | windup.gd:152; match_view.gd:972 | Keep |
| White-Out canister fixes blocks | 3D Ping (float text) | FIXED x%d | 0.9 s | Yes: splash + pop | match_view.gd:700 | SFX Only |
| Paperweight squishes a rat | Log (sticky note, everyone) | SQUISH! %s walked under a paperweight. | 4.3 s | Yes: pop + squeak (`squish`) | paperweights.gd:189 | Cut |
| Paperweight / cat squish puff (rats) | 3D Ping (float text) | SQUISH! | 0.9 s | Yes: pop + squeak | paperweights.gd:185, cat_attack.gd:146; match_view.gd:900 | SFX Only |
| Paperweight hits a machine | 3D Ping (float text) | SQUISH! | 0.9 s | Yes: mm_bonked | paperweights.gd:179/186; match_view.gd:688 | SFX Only |
| Teleporter placed | 3D Ping (float text, everyone, through walls) | Entrance / Exit | 0.9 s | Yes: block_place | match.gd:1529; match_view.gd:953 | Cut (leaks your pad to the enemy; context card covers it) |
| Teleporter refuses you | 3D Ping (float text) | PAPER JAM! No cheese in the printer! / PAPER JAM! No Giant Cheese Wheels in the printer! / Not across the wall during setup! / The exit is blocked | 1.3 s | Yes: printer_jam for cheese, mine_obsidian otherwise (`tele_no`) | match.gd:1576-1594; match_view.gd:960 | Keep (as a hand note for that rat only) |
| You respawn (Ctrl+R key) | Log (hand note) | Back at base. Your cheese and materials stayed behind. | 2.4 s | Yes: block_place + poof (`respawn`) | player_controller.gd:306 | Keep |
| You respawn (pause menu button) | Log (sticky note) | Back at base. Your cheese and materials stayed behind. | 4.3 s | Yes (same) | hud.gd:3188 | Cut (use the hand note, as the key does) |
| Respawn refused while knocked out (Menagerie) | Log (hand note) | Knocked out: you're already on your way back to the colony. | 2.4 s | No | player_controller.gd:303 | Keep |
| **CAT ATTACK** | | | | | | |
| Paw incoming: shadow grows on the ground | 3D Ping (ground shadow + paw) | - | 3 s (`CAT_WARN`) until the slam | Yes: low squeak "mrrow" (`cat_warn`) | cat_attack.gd:116; contraption_view.gd:229 | Keep (this is the warning) |
| Paw incoming: floating word | 3D Ping (float text; Settings > Event alerts) | CAT! | 1.2 s | Yes (same) | match_view.gd:893 | Cut (duplicate of shadow + marker) |
| Paw incoming: HUD marker (both teams) | Edge Icon (Event alerts) | v CAT! %dm | 3 s | No | cat_attack.gd:118; hud.gd:1661 | Cut (shadow is enough; behind-camera markers are hidden anyway) |
| Paw slams | - (screen shake) | - | instant | Yes: siege_impact + shake | cat_attack.gd:123; player_controller.gd:170 | Keep (SFX only) |
| Cat squishes a rat | Log (sticky note, everyone) | SQUISH! The cat got %s. | 4.3 s | Yes: pop + squeak (`squish`) | cat_attack.gd:147 | Cut |
| **METEOR SHOWER** | | | | | | |
| Meteor incoming: red ring | 3D Ping (ground ring, pulsing) | - | 3 s (`METEOR_WARN`) | Yes: siege_grind whistle (`meteor_warn`) | meteors.gd:80; contraption_view.gd:179 | Keep (slow the 2.9 Hz pulse) |
| Meteor incoming: floating word | 3D Ping (float text; Event alerts) | METEOR! | 1.2 s | Yes (same) | match_view.gd:907 | Cut |
| Meteor incoming: HUD marker (both teams) | Edge Icon (Event alerts) | v METEOR! %dm | 3 s | No | meteors.gd:82 | Cut |
| Meteor strikes | 3D Ping (explosion + comic burst) | - | ~0.4 s | Yes: tnt_pop + siege_impact | match.gd:544; match_view.gd:908 | Keep |
| **EXTRAS / MUTATORS** | | | | | | |
| Class Roulette spins | Log (sticky note) | CLASS ROULETTE! Everyone is a new class. Next spin in %d s. | 4.3 s | Yes: discovery_chime once per rat, all at once (`ability`) | extras.gd:94 | Keep (your class changed; play one chime, not N) |
| Cheese (or scrap) rain | Log (sticky note) | Cheese is falling from the sky! / Scrap is falling from the sky! | 4.3 s | Yes: discovery_chime (`cheese_rain`) | extras.gd:122 | Sticky-Note Only (already) |
| Cheese rain landing spots (both teams) | Edge Icon | - (cheese icon + distance) / v Scrap! %dm | 8 s | No | extras.gd:116 | Keep |
| Lava Rise about to start (55 s) | Log (sticky note) | LAVA RISE: the lava is coming up from below - it climbs %d blocks a minute! | 4.3 s | No | extras.gd:139 | Keep |
| Lava Rise climbs another step | Log (sticky note) | The lava is rising again! (%d blocks under the bases) | 4.3 s | No | extras.gd:156 | Sticky-Note Only (already) |
| Lava Rise tops out | Log (sticky note) | The lava has stopped rising, just under the bases. | 4.3 s | No | extras.gd:154 | Cut |
| Flash Freeze warning (40 s) | Log (sticky note) | FLASH FREEZE: a cold snap is coming - all the water is about to freeze! Get out of it! | 4.3 s | Yes: sizzle (`freeze_warn`) | extras.gd:198 | Keep |
| Flash Freeze happens (45 s) | Log (sticky note) | FLASH FREEZE! Every drop of water is ice now. Mind your footing. | 4.3 s | Yes: sizzle + pop (`freeze`) | extras.gd:204 | SFX Only |
| Giant mushroom sprouts (Fungal) | 3D Ping (burst) | - | ~1 s | Yes: pop (`fungus`) | extras.gd:279; match_view.gd:861 | Keep (SFX only already) |
| Mushroom speed boost (break a shroom / eat from bag) | 3D Ping (float text) | SHROOM BOOST! | 1.2 s | Yes: pop (`shroom`; the sound stays) | match.gd:835/1218; match_view.gd:870 | Cut (done: text removed in b6d67f3) |
| Mushroom stored in the bag | 3D Ping (sparkle) | - | ~0.5 s | Yes: cheese_munch (`pickup` "shroom") | match.gd:1214 | SFX Only (still in code) |
| Mushroom boost active (your own) | Banner Text (stamina bar tint + mushroom dots) | - | 6 s (`SHROOM_BOOST_TIME`) | No | hud.gd:1182; stamina_bar.gd:54 | Keep (kept on purpose in b6d67f3: the only boost cue left) |
| Mushroom Bag refusals | Log (hand note) | You need the Mushroom Bag / Your Mushroom Bag is empty - break mushroom blocks to fill it | 2.4 s | No | match.gd:826/828 via player_controller.gd:1163 | Keep (personal feedback, still in code) |
| **SETUP PHASE** | | | | | | |
| Setup clock (whole phase) | Banner Text (bottom centre, above stamina) | SETUP  %s  -  build on your side  -  Scouts cross in %d s / Scouts can cross now! | until the wall falls (75 s) | No | hud.gd:1284 | Keep |
| Last 10 s of setup | Banner Text (120 px number, screen centre) | 10 ... 1 | 10 s | Yes: tick each second (`setup_tick`) | setup_phase.gd:119; hud.gd:1318 | Keep for the last 3 s only (breaks the clear centre for 10 s) |
| Wall comes down | Log (sticky note) | GO! The wall is down - the cheese is out there. Normal rules from now on! | 4.3 s | Yes: buzzer (`setup_end`) | setup_phase.gd:152 | Keep (match-changing; banner candidate) |
| Enemy Scout crosses onto your side | Log (sticky note, that side's team) | ALERT! An enemy Scout has crossed onto our side - bonk it to send it home! | 4.3 s | Yes: scout_alarm (that team only) | setup_phase.gd:125 | Keep |
| Enemy Scout caught | Log (sticky note, everyone) | %s caught the enemy Scout %s and sent it home! | 4.3 s | Yes: bonk | setup_phase.gd:187 | Cut |
| Scout trap on your half (defenders) | Edge Icon | v Trap! %dm | until the trap block changes (ttl 9999 s: outlives setup) | No | setup_phase.gd:193 | Keep during setup only (clear them at GO) |
| **CELESTIAL MOON CHEESE** | | | | | | |
| Moon Cheese due in 3 s | Log (sticky note) | CELESTIAL MOON CHEESE INBOUND! | 4.3 s | Yes: siege_grind whistle + discovery_chime (`moon_inbound`) | moon_cheese.gd:223; match_view.gd:813 | Keep (recurring every 60 s: not a mid-screen banner) |
| Landing rings (through walls) | 3D Ping (ground ring, pulsing 2 Hz) | - | 3 s + 0.3 s (`MOON_WARN`) | Yes (same) | match_view.gd:817/819 -> `_moon_ring` match_view.gd:409 | Keep |
| Moon Cheese lands | 3D Ping (burst) | - | ~1 s | Yes: siege_grind (`moon_fall`) | moon_cheese.gd:237/283; match_view.gd:820 | Keep (SFX) |
| Moon Cheese on the ground (both teams, through walls) | 3D Ping (Label3D marker + halo + star trail) | CELESTIAL MOON CHEESE / MOON CHEESE | until banked, or 30 s untouched (`MOON_IDLE`) | No | match_view.gd:384 (`_make_moon`) | Keep (consider an icon instead of words) |
| Untouched Moon Cheese running out | 3D Ping (fade) | - (cheese shrinks, halo and marker dim) | last 5 s (`MOON_FADE`) | Yes on crumble: sizzle (`moon_fade`) | moon_cheese.gd:258; match_view.gd `moon_fade` | Keep (blinked before b6d67f3; now a calm fade) |
| Rat walks into a Moon Cheese | 3D Ping (float text) | HOT! | 0.8 s, every 1.2 s per rat | Yes: sizzle (`moon_hot`) | moon_cheese.gd:291; match_view.gd:830 | SFX Only |
| Centre Moon Cheese banks | Log (sticky note) | CELESTIAL MOON CHEESE! +%d PTS • +%d SCRAP | 4.3 s | Yes: win_fanfare + discovery_chime, confetti + firework (`moon_bank`) | cheese_express.gd:172 -> moon_cheese.gd:294 | Keep (score change) |
| Side Moon Cheese banks | Log (sticky note) | MOON CHEESE BANKED! +%d PT • +%d SCRAP | 4.3 s | Yes (same) | cheese_express.gd:172 | Keep |
| Moon Cheese hijacked into the other base | Log (sticky note) | MOON CHEESE HIJACKED! +%d PT • +%d SCRAP | 4.3 s | Yes (same) + alarm | cheese_express.gd:172 | Keep |
| Moon bank floating points | 3D Ping (float text x2) | +%d PTS / +%d PT, and +%d SCRAP | 1.6 s / 1.4 s | Yes (same) | match_view.gd:842/843 | Cut (duplicate of the note line) |
| **CHEESE EXPRESS** | | | | | | |
| Loose cheese touches a new gizmo | 3D Ping (float text) | ×%d | 0.7 s | Yes: discovery_chime rising a tone per gizmo (`express`) | cheese_express.gd:100; match_view.gd:794 | SFX Only (the rising chime is the combo) |
| Cheese in Express State (both teams, through walls) | 3D Ping (Label3D combo tag + gold glow + confetti trail) | %dm × %d | until banked or it stops | No | match_view.gd:213 (`_make_express_deco`), `CheeseExpress.tag` cheese_express.gd:66 | Keep (but depth-test it: through walls it clutters) |
| Express banks, 1-2 gizmos | Log (sticky note) | EXPRESS DELIVERY! +%d SCRAP | 4.3 s | Yes: cheese_deposit_fanfare (`express_bank`) | cheese_express.gd:175 -> :49 | SFX Only |
| Express banks, 3-4 gizmos | Log (sticky note) | TRICK SHOT! (%dm × %.1f) +%d SCRAP | 4.3 s | Yes: fanfare + vault confetti + firework | cheese_express.gd:175 | Keep |
| Express banks, 5+ gizmos | Log (sticky note) | RUBE GOLDBERG! (%dm × %.1f) +%d SCRAP | 4.3 s | Yes: fanfare + win_fanfare (mini) + confetti | cheese_express.gd:175 | Keep |
| Express cheese lands in the other base | Log (sticky note) | PIPELINE HIJACKED! +%d SCRAP | 4.3 s | Yes: fanfare + alarm | cheese_express.gd:175 | Keep |
| Express bank floating scrap | 3D Ping (float text) | +%d SCRAP | 1.4 s | Yes (same) | match_view.gd:802 | Cut (duplicate of the note line) |
| **CAPTURE THE CHEESE** | | | | | | |
| You hoist the enemy wheel | Log (sticky note, you only) | You've got the wheel! It's heavy: teammates close by help you haul it. %s: Heavy Shove. | 4.3 s | Yes: toot (`wheel_grab`) | hud.gd:1618 | Keep (first time per match only) |
| A wheel is taken from its pedestal | Log (sticky note) | %s took %s's wheel! | 4.3 s | Yes: toot, heard by everyone at full volume | capture.gd:279 | Keep (defenders must act) |
| Wheel grab puff | 3D Ping (float text) | WHEEL! | 1.2 s | Yes (same) | match_view.gd:625 | Cut |
| Wheel taken: marker at your empty pedestal (robbed team) | Edge Icon | v WHEEL TAKEN! %dm | 6 s | No | capture.gd:281 | Cut (points at your own base; status line says "taken!") |
| A loose wheel is picked up again | Log (sticky note) | %s picked up %s's wheel! | 4.3 s | Yes: toot | capture.gd:283 | Sticky-Note Only (already) |
| Enemy Impulse Grenade knocks the carrier | 3D Ping (float text) | KNOCK %d/%d | 0.9 s | Yes: bonk (`wheel_knock`) | capture.gd:299; match_view.gd:631 | SFX Only (ID card shows Knocks n/4) |
| Carrier knocked 4 times: wheel shaken loose | Log (sticky note) | %s was knocked about once too often and lost %s's wheel! | 4.3 s | Yes: bonk (`wheel_drop`) | capture.gd:301 | Keep |
| Carrier drops the wheel | Log (sticky note) | %s dropped %s's wheel! | 4.3 s | Yes: bonk + burst | capture.gd:336 | Keep |
| Heavy Shove | - | - | instant | Yes: siege_grind (`wheel_shove`) | capture.gd:360; match_view.gd:632 | Keep (SFX only) |
| Wheel returned by a defender | Log (sticky note) | %s snapped %s's wheel back home! | 4.3 s | Yes: discovery_chime + poof (`wheel_return`) | capture.gd:396 | Keep |
| Dropped wheel rolls home (20 s) | Log (sticky note) | %s's wheel rolled back home. | 4.3 s | Yes (same) | capture.gd:398 | Sticky-Note Only (already) |
| Capture scored | Log (sticky note) | %s CAPTURED %s's wheel for %s!  (%d-%d) | 4.3 s | Yes: team_victory_fanfare + firework | capture.gd:406 | Keep (match-changing; banner candidate) |
| Carrier home while own wheel is away | Log (sticky note, carrier's team) | Your own wheel has to be home before you can score! | 4.3 s, repeats every 4 s while it applies | No | capture.gd:157 | Keep once per visit (cut the repeats) |
| Both wheels away 45 s: stalemate | Log (sticky note) | STALEMATE! Both wheels are spotlighted through walls, and carriers can't dash. | 4.3 s | Yes: alarm (`stalemate`) | capture.gd:116 | Keep (match-changing; banner candidate) |
| Stalemate spotlights (both teams, through walls) | 3D Ping (light beam + Label3D) | %s WHEEL / %s WHEEL  x%d PAWS | until a wheel is home | No | capture_view.gd:107/113, built at :260 | Keep |
| Carried wheel pulse ring (both teams, through walls) | 3D Ping (swelling ring) | - | 0.9 s, every 2.5 s (`CTC_PULSE`) | No | capture.gd:148; capture_view.gd:129 | Keep (slow and soft) |
| Team Haul badge over the wheel (through walls) | 3D Ping (Label3D) | x%d PAWS | while 2+ rats haul | No | capture_view.gd:86 | Cut (helper lines show it; through walls it leaks the carrier) |
| Team Haul helper lines | 3D Ping (lines) | - | while hauling | No | capture_view.gd:91 | Keep |
| Travelling wheel confetti trail | 3D Ping (particles) | - | while not home | No | capture_view.gd:105 | Keep |
| Wheel status line | Log (sticky note status line) | Our wheel: home / taken! / dropped (%ds) / you have it / ours, x%d PAWS  -  Their wheel: ...  -  STALEMATE | while the mode runs | No | hud.gd:1509 | Keep |
| Carrier's knock counter | Banner Text (ID card) | Knocks %d/%d | while carrying | No | hud.gd:1369 | Keep |
| **MECHANICAL MENAGERIE** | | | | | | |
| Night falls | Log (sticky note) | NIGHT %d: the machines are coming!  <theme>!  Something BIG is stirring... | 4.3 s | Yes: mm_dusk + night music | menagerie.gd:580; menagerie_view.gd:1088 | Keep (match-changing; banner candidate) |
| Night with no nests | Log (sticky note) | NIGHT %d: not a single nest left - a peaceful night! | 4.3 s | Yes: mm_dusk | menagerie.gd:556 | Keep |
| Midnight wave | Log (sticky note) | MIDNIGHT SIEGE: the specialists and breakers are coming for the walls! | 4.3 s | Yes: mm_wave (low) (`mm_phase`) | menagerie.gd:1094 | Keep |
| Last wave | Log (sticky note) | FINAL FRENZY: one last rush before sunrise! | 4.3 s | Yes: mm_wave | menagerie.gd:1095 | SFX Only |
| Sunrise | Log (sticky note) | DAY %d: the machines wind down at sunrise. A new nest has appeared. | 4.3 s | Yes: mm_dawn + day music | menagerie.gd:878 | Keep |
| A player votes Ready | Log (sticky note) | %s is ready for nightfall (%d/%d) - press %s to vote | 4.3 s | No | menagerie.gd:830 | Cut (status line shows Ready N/M; the key is the server's binding) |
| Everyone ready | Log (sticky note) | The whole colony is ready - night falls! | 4.3 s | No | menagerie.gd:853 | Cut (NIGHT line follows at once) |
| Ready vote refused (pause menu) | Log (sticky note) | You can only call the night in early during the day | 4.3 s | No | hud.gd:3106 | Keep |
| Ready status / theme / cheese leaving | Log (sticky note status line) | Ready %d/%d (%s) / <theme name> / %d cheese being carried off! | while it applies | No | hud.gd:1472 (`ribbon_text`) | Keep |
| Vault empty at night | Log (sticky note) | The vault is empty - nothing left to steal, so the machines are coming for YOU! | 4.3 s | No | menagerie.gd:505 | Keep |
| A machine steals from the vault | Log (sticky note) | A %s grabbed %d cheese from the vault! Stop it before it reaches a nest! | 4.3 s | Yes: mm_steal | menagerie.gd:1321 | Keep |
| Thief marker | Edge Icon (colony) | v THIEF! %dm | 6 s | No | menagerie.gd:1322 | Keep |
| A machine snatches loose cheese | Log (sticky note) | A %s snatched up loose cheese! Stop it before it reaches a nest! | 4.3 s | Yes: mm_steal | menagerie.gd:1267 | Keep |
| A machine gets cheese to its nest | Log (sticky note) | A %s got %d cheese back to its nest - stolen for good! It's coming back for more. | 4.3 s | Yes: mm_stolen (global) | menagerie.gd:1289 | Sticky-Note Only (already) |
| A player bonks cheese loose | Log (sticky note) | %s bonked the cheese loose from a %s - grab it! | 4.3 s | Yes: mm_bonked | menagerie.gd:750 | Keep (merge with the two below into one line) |
| A player grabs a cheese-carrying machine | Log (sticky note) | %s grabbed a %s - its cheese is loose! | 4.3 s | Yes: grab squeak | grapple.gd:268 | Keep (merge) |
| A cheese-carrying machine is scrapped | Log (sticky note) | The stolen cheese is loose - take it back to the vault! | 4.3 s | Yes: mm_scrapped + confetti | menagerie.gd:2158 | Keep (merge) |
| Boss wakes | Log (sticky note) | %s has woken up! Pump it, wrench it, blow it up! / %s has woken up! It eats what you build - keep it off your walls! | 4.3 s | Yes: mm_spawn (budgeted) | menagerie.gd:1184 | Keep |
| Boss marker | Edge Icon (colony) | v <BOSS NAME> %dm | 10 s | No | menagerie.gd:1185 | Keep |
| Boss scrapped | Log (sticky note) | %s is scrap! | 4.3 s | Yes: mm_scrapped + confetti | menagerie.gd:2161 | Keep |
| Nest wrecked | Log (sticky note) | An automaton nest is wrecked! (%d left) | 4.3 s | Yes: mm_nest_down | menagerie.gd:1066 | Keep |
| Player knocked out (4 machine hits) | Log (sticky note, everyone) | %s took one knock too many from a %s - back to base! | 4.3 s | Yes: mm_down (`mm_down`) | menagerie.gd:1887 | Sticky-Note Only (others); the victim has the banner |
| You are knocked out | Banner Text (30 pt, screen centre +60 px) | KNOCKED BACK TO BASE - back in %d s | 10 s (`MM_RESPAWN`) | Yes: mm_down | hud.gd:1327 | Cut (move the countdown into the spectator tag) |
| You are knocked out: auto-spectate | Banner Text (spectator tag, under scoreboard) | KNOCKED OUT - WATCHING %s  -  %s: next rat | 10 s | No | hud.gd:1826 | Keep (add the seconds here) |
| After every Menagerie respawn | Banner Text (30 pt, screen centre +60 px) | Protected for %d s - no fighting | 3 s (`MM_GRACE`) | No | hud.gd:1330 | Cut (small icon by the ID card if needed) |
| Your knock count / clamped | Banner Text (ID card) | Knocks %d/%d  CLAMPED x%d! | while it applies | No | hud.gd:1367 | Keep |
| Sentry upgraded | Log (sticky note, everyone) | %s upgraded a %s sentry to tier %d! | 4.3 s | Yes: mm_upgrade | menagerie.gd:2338 | SFX Only |
| Sentry wrecked | Log (sticky note) | A sentry is wrecked! Fix it with the Tinker Wrench. | 4.3 s | Yes: mm_claw/scrap | menagerie.gd:2562 | Sticky-Note Only (already; can repeat a lot at night) |
| Sentry inked (jammed) | 3D Ping (sentry head droops and sways) | - | while jammed | Yes: splash (`mm_ink`) | menagerie_view.gd:895 | Keep (was a 5 Hz blink before b6d67f3; now steady) |
| Colony wins | Log (sticky note) | The colony survived %d nights! The machines wind down for good. | 4.3 s (never seen) | Yes: win_fanfare | menagerie.gd:862 | Cut (the results screen covers the note; put it on the results screen) |
| Colony loses | Log (sticky note) | The machines emptied the vault. The colony has fallen. | 4.3 s (never seen) | Yes: lose_tune | menagerie.gd:885 | Cut (same reason) |
| Day-phase chalk routes (nest -> vault) | 3D Ping (chalk lines on the floor) | - | all day; blows away over 1.2 s at nightfall | No | chalk_paths.gd:91; chalk_view.gd:100 | Keep |
| Chalk route through ground (tunnel ghost line) | 3D Ping (see-through dotted line) | - | all day | No | chalk_view.gd:150/155 | Keep |
| Chalk route drop arrow | 3D Ping (chalk arrow on a ledge) | - | all day | No | chalk_view.gd:223 | Keep |
| Chalk route end / tunnel-mouth marker (dotted circle with an arrow) | 3D Ping (see-through ring + arrow) | - | all day | No | was chalk_view.gd `_mouth_arrow`; removed in b6d67f3 | Cut (done) |
| Sealed route: red X on the block machines chew first | 3D Ping (chalk X + see-through copy) | - | all day | No | chalk_view.gd:242 | Keep |
| **SQUEAK PINGS AND COMMS** | | | | | | |
| Quick ping / wheel ping pin (own team, through walls) | 3D Ping (paper teardrop + icon + Label3D) | Enemy Spotted! / Trap! Watch out! / Cheese here! / Defend the vault! / Need escort! / Dig / Go here! / Build here / Raiding! / Stash here | 6 s (`PING_PIN_TIME`); Enemy 2 s; Escort 5 s | Yes: squeak + pop, pinger's team only (`ping`) | pings.gd:162; ping_view.gd:75; match_view.gd:738 | Keep |
| Same ping on the HUD | Edge Icon (ping icon + distance) | - | same as the pin | No | hud.gd:1657 (reads the same marker) | Cut (duplicate of the 3D pin) |
| Squeak! salute (wheel slice) | 3D Ping (float text, everyone) | SQUEAK! | 1.1 s | Yes: class-pitched squeak | pings.gd:157; match_view.gd:754 | SFX Only |
| Too many pings (hoarse) | 3D Ping (float text, own team) | (hoarse...) | 0.9 s | Yes: low squeak | pings.gd:143/151; match_view.gd:747 | Cut (the hand note says it) |
| Too many pings (hoarse) | Log (hand note) | Too hoarse to squeak - %d s | 2.4 s | (above) | pings.gd:144/152 via comms_input.gd:120/125 | Keep |
| Emote refused | Log (hand note) | Paws full: only Cheer and Taunt with cheese / Can't emote right now | 2.4 s | No | comms_input.gd:132 | Keep |
| **ABILITY MARKERS AND LABELS** | | | | | | |
| Sniff ability finds cheese | Edge Icon (own team) | - (cheese icon + distance) | 14 s | Yes: discovery_chime (`ability`) | match.gd:2835 -> :2861 | Keep |
| Beacon ability | Edge Icon (own team) | - (beacon icon + distance) | 120 s | Yes: discovery_chime | match.gd:2837 | Keep |
| Rat name tags (enemies only while in sight, teammates within 20 blocks) | 3D Ping (Label3D over each rat) | <player name> / Wind-up Decoy (to its own team) | permanent | No | rat_sprite.gd:104/280; game_session.gd:353/382 | Keep |
| **LOBBY, FREE BUILD, TUTORIAL** | | | | | | |
| Playground status | Banner Text (top centre) | PLAYGROUND  -  %s  -  the match starts in %d s / press %s to start the match / waiting for the host to start the match  (+  -  CHEAT: infinite resources) | while in the lobby | No | hud.gd:1293 | Keep |
| Chisel Art Gallery signs | 3D Ping (static Label3D) | <prop title> / CHISEL ART GALLERY ... | permanent (lobby) | No | match_view.gd:237 | Keep |
| Cannon bullseye | Log (sticky note, shooter's team) | BULLSEYE! %s | 4.3 s | No (`bullseye` fx has no handler) | match.gd:2322 | Keep (add a sound) |
| Cheat code toggled | Log (sticky note) | CHEAT CODE! The next match gives everyone infinite resources. / Cheat code off: the next match is a normal one. | 4.3 s | Yes: team_victory_fanfare / low chime (`cheat`) | match.gd:2169 | Keep |
| Cheat code by a non-host | Log (sticky note) | Nice try - only the host knows that one. | 4.3 s | No | match.gd:2166 via hud.gd:272 | Keep |
| Free Build status line | Log (sticky note status line) | colour: %s  -  copy %dx%dx%d / no copy yet  -  flying (%s) / %s: fly | while in Free Build | No | hud.gd:1475 | Keep |
| Free Build save | Log (sticky note) | Map saved to %s / Map save failed - see log | 4.3 s | No | hud.gd:1835 | Keep |
| Free Build load | Log (sticky note) | Map loaded / Loading a map is only possible offline / No valid saved map found (%s saves one) | 4.3 s | No | hud.gd:1841-1846 | Keep |
| Free Build export | Log (sticky note) | Exported %s - pick it under Map when you set up a game / Exported %s - it's in your downloads, and under Map when you set up a game / Export failed - see the log | 4.3 s | No | hud.gd:3209/3211 | Keep |
| Tutorial step card | Banner Text (taped sticky note panel) | Learn to Play  -  step %d of %d + step text / Learn to Play - done! | until the step is done | Yes: discovery_chime per step | tutorial.gd:146-150/199 | Keep |
| Tutorial markers | Edge Icon | v Practice Rat %dm / Cheese here (icon) / Home (icon) | until the step ends | No | tutorial.gd:120-125 | Keep |
| **SELF ACTIONS, MENUS AND UNLOCKS** | | | | | | |
| Any refused or confirmed action (dig, place, gadget, ability, workshop, grapple, siege, chisel, pantograph...) | Log (hand note) | ~145 distinct strings, e.g. %s is recharging / Not enough stamina / No cheese scent within 30 blocks / Aim at a surface / You aren't carrying any cheese / Grapple Gloves recharging (%.0f s) / Copied %dx%dx%d: needs %s / First corner set. Click the opposite corner. | 2.4 s | No (some actions have their own fx sound) | `return "..."` in scripts/match/*.gd via player_controller.gd:1356 (`_say`); online: net_server.gd:464 -> net_client.gd:426 | Keep (the right channel for personal feedback) |
| Machine pickup refused | Log (sticky note, your whole team) | That machine is jammed / That's the other team's machine - blow up its conveyors instead / Someone is operating it / You can't carry another one | 4.3 s | Yes: clang | siege.gd:103-110 via match.gd:1094 | Keep (as a hand note to the digger only) |
| Pocket switched / flipped (Quick tips) | Log (hand note) | <item name> / %s pocket - empty / Favorites pocket - empty: star things in the Pack (%s) or the Workshop | 2.4 s | No | player_controller.gd:823/832/835/869 | Cut (the "X IN HAND" label shows it) |
| Flight toggled (key) | Log (hand note) | Flight ON - Space up, Ctrl down / Flight off | 2.4 s | No | player_controller.gd:310 | Keep |
| Flight toggled (pause menu) | Log (sticky note) | Flight ON / Flight off | 4.3 s | No | hud.gd:3111 | Cut (use the hand note) |
| Spectate (key / pause menu) | Log (hand note) / Log (sticky note) | Following %s / Camera speed %d / Back to your rat / Free camera is for offline games, the host and admins (online it would show you the whole map). | 2.4 s / 4.3 s | No | player_controller.gd:217/379/394; hud.gd:3114 | Keep hand note; Cut the pause-menu toast |
| Spectating | Banner Text (sticky tag under the scoreboard) | WATCHING %s  -  %s: next rat  -  [%s] free camera/back / FREE CAMERA  -  speed %d  -  [%s] back to your rat | while spectating | No | hud.gd:1819/1823 | Keep |
| Paint colour picked (colours dialog) | Log (sticky note) | Painting in %s: right mouse places a block; with the chisel it adds a microvoxel | 4.3 s | No | hud.gd:2704 | Cut (hand note "Colour: %s" exists, player_controller.gd:1156) |
| Item starred in Pack / Workshop | Log (sticky note) | %s starred - also in Favorites (%s) / %s unstarred | 4.3 s (posted under the open dialog: usually never seen) | No | hud.gd:2924 | Cut (the star button shows it) |
| Pack pick (Manage Pockets) | Log (sticky note) | %s -> %s pocket / <why refused> | 4.3 s (under the dialog: usually never seen) | No | hud.gd:2964/2967 | Cut (the Pack's own info line shows it) |
| Workshop / Stash / Class dialog result | Banner Text (dialog footer line) | Bought %s.%s / Now wearing the %s - ... / %s tier %d of %d - your %s is stronger. / Put in the stash: ... / You are now a %s. %s / <error> | until the next action | No | hud.gd:2446-2621 (`_say`) | Keep |
| New hat unlocked (match end) | Log (sticky note) | New hat unlocked: %s! (Customize Rat) | 4.3 s (never seen: results screen is up) | No | game_session.gd:398 | Cut here; show on the results screen |
| New paper stock unlocked (match end) | Log (sticky note) | New Paper Stock unlocked: %s! (Customize Rat) | 4.3 s (never seen) | No | game_session.gd:396 | Cut here; show on the results screen |
| **JUST-IN-TIME HINTS AND QUICK TIPS** (each retires after 2 uses; Settings > Quick tips hides them) | | | | | | |
| Cheese in paw, teammate ahead | Log (JIT sticky note over the context card) | [%s] Pass to a teammate | while it applies | No | hud.gd:1575 | Keep |
| At base with 6+ scrap | Log (JIT sticky note over the context card) | [%s] Open Workshop | while it applies | No | hud.gd:1582 | Keep |
| New gear put on | Log (JIT callout over the gear coaster) | [%s] Use %s | 3 s | No | hud.gd:1593; jit_hints.gd:45 | Keep |
| Falling with the Paper Airplane folded | Log (JIT sticky note above the stamina bar) | [%s]  Open the Paper Airplane to glide | while falling | No | hud.gd:1216 | Keep |
| Teammate manning a cannon | Banner Text (context card pill) | Hop in barrel! (Barrel once retired) | while aimed at it | No | hud.gd:1168 | Keep |
| Special tool taken up (chisel, pantograph, paintbrush, gloves) | Banner Text (context card verbs) | [LMB] <verb>  [RMB] <verb> | 1.5 s (`VERB_HINT_TIME`) + 0.3 s fade | No | hud.gd:1194 | Keep |
| Carried / in a barrel / holding something | Banner Text (context card) | You're being carried!  Press %s 3 times fast to break free / In the cannon's barrel - waiting to be fired  (%s / %s climbs out) / Carrying %s  -  hold %s to charge a throw / Throw power %d%%  -  let go of %s to throw | while it applies | No | hud.gd:1427-1436 | Keep |
| Loading screen tip | Banner Text (sticky note, loading screen) | (one of `LoadingScreen.TIPS`) | while loading | No | loading_screen.gd:31/113 | Keep |
| **ONLINE AND ADMIN** | | | | | | |
| Player joins | Log (sticky note) | %s joined the %s team | 4.3 s | No | net_server.gd:130 | Sticky-Note Only (already) |
| Player leaves | Log (sticky note) | %s left. A bot takes their place. | 4.3 s | No | net_server.gd:151 | Sticky-Note Only (already) |
| Admin bans / kicks | Log (sticky note) | %s was banned by an admin. / %s was kicked by an admin. | 4.3 s | No | admin.gd:71/74 | Keep |
| Admin pauses / wakes bots | Log (sticky note) | An admin paused the bots. / An admin woke up the bots. | 4.3 s | No | admin.gd:94 | Keep |
| Admin broadcast | Log (sticky note) | Admin: %s | 4.3 s | No | admin.gd:100 | Keep |
| Admin moves a player | Log (sticky note) | %s moved to the %s team. | 4.3 s | No | admin.gd:135 | Keep |
| Admin ends the match | Log (sticky note) | An admin ended the match. | 4.3 s (likely hidden by the results screen) | No | admin.gd:152 | Keep (show on the results screen) |

Row count: 209 event rows (plus 18 bold group rows).

## Notes

### Duplicates (one event shown two or more ways)

- **Your own team's deposit**: the HUD's `+N cheese banked - Blue N / goal` (hud.gd:1610) and the
  server's `<name> banked N cheese for Blue! (scrap xM)` (match.gd:984) arrive together, so two of
  the note's four lines go on every deposit. The HUD line also fires on Moon Cheese and Express
  banks (they raise the score too), next to their own callout and the floating `+PTS` / `+SCRAP`
  over the cheese: up to four signals for one bank.
- **Menagerie intro**: two toasts at the start (hud.gd:208 and menagerie.gd:421).
- **Squeak Pings**: each pin is drawn twice, as the 3D teardrop (ping_view.gd) and as a HUD icon
  with distance (hud.gd:1657), because both read `Match.markers`.
- **Cat Attack / Meteor warnings**: ground shadow or red ring, plus `CAT!` / `METEOR!` floating
  text, plus a `v CAT! Nm` / `v METEOR! Nm` HUD marker, plus the sound. A squish adds the
  `SQUISH!` float and a map-wide `SQUISH! The cat got <name>.` toast.
- **Squeaker pad**: marker `SQUEAK! <name>`, toast `A squeaker pad caught <name>!` and the
  `SQUEAK!` float, all at once.
- **Menagerie knockout**: map-wide toast, the mid-screen `KNOCKED BACK TO BASE - back in N s`
  banner and the spectator tag `KNOCKED OUT - WATCHING ...` all show together for the victim.
- **Menagerie ready vote**: the toast repeats what the status line `Ready N/M` shows; `The whole
  colony is ready` is followed at once by `NIGHT N: ...`.
- **Capture wheel taken**: toast, `WHEEL!` float, `WHEEL TAKEN!` marker at your own pedestal and
  the status line's `taken!`.
- **Cheese knocked loose from a machine**: `bonked the cheese loose` / `grabbed a ... its cheese
  is loose`, then, if the machine dies, `The stolen cheese is loose` as well.
- **Same message, two channels**: Flight on/off, Respawn and Spectate use the hand note from a key
  but the sticky note from the pause menu. The paint colour uses both (`Colour: X` hand note and
  the `Painting in X` toast).
- **Carrying cheese**: `Paws full` toast, the context card's `Carrying cheese: get to your base!`,
  the ID card's cheese row and the pulsing Home marker.
- **Pocket switch**: the Quick-tips hand note repeats the `X IN HAND` label.

### Flashing, blinking, fast pulsing

- **Fixed in b6d67f3** (listed for the record): the jammed sentry's head used to toggle every
  0.1 s, a 5 Hz strobe (now droops and sways, menagerie_view.gd:895); the untouched Moon Cheese
  used to blink faster and faster for its last 5 s (now a calm fade, `MOON_FADE`); the Capture
  helper lines and spotlight label pulsed (`sin(_t * 8)`, `sin(_t * 5)`), now steady; the Express
  cheese pulsed at 9 rad/s, now a 2.5 rad/s "breath".
- **Meteor warning ring**: its scale still jitters with `sin(_t * 18)`, about 2.9 Hz
  (contraption_view.gd:216). The fastest pulse left.
- **Moon Cheese landing rings**: scale pulse 0.75 to 1.0 every 0.5 s, 2 Hz, through walls
  (match_view.gd `_moon_ring`).
- **Machine hit flash**: 0.12 s flash on every hit (menagerie_view.gd:732); with many machines and
  sentries firing, this flickers constantly at night.
- **HUD Home marker**: pulses gold and grows 12 % at about 1.3 Hz while you carry cheese
  (hud.gd:1668). Mild, but always on during a carry.
- **Setup countdown**: a 120 px number in the exact screen centre for 10 s, with a tick each
  second; it also breaks the clear-centre rule. The Menagerie's `KNOCKED BACK TO BASE` and
  `Protected for N s` banners sit 60 px under the crosshair, which breaks it too.

### Shown to the wrong team, or to nobody

- **All floating text is seen through walls by everyone, map-wide** (`_float_text`: `no_depth_test`,
  `fixed_size`, no distance cap, no team filter). Enemies see `BOING!`, `WHEE!`, `RELAY!`,
  `BONK!`, `KNOCK n/4`, `!!` and teleporter `Entrance` / `Exit` through any wall, which gives away
  positions and adds clutter. Particle bursts are capped at 45 blocks; the text is not.
- **`x2 PAWS` badge** and the **Express combo tag** are also `no_depth_test`: both teams see them
  through walls, so the wheel carrier shows even before a stalemate.
- **Enemy Spotted! pin tracks the enemy through walls** for its 2 s: `Pings.step()` (pings.gd:175)
  follows the rat with no line-of-sight check, although its comment says it should stop when the
  rat is out of sight.
- **Team-only toasts and markers are sent to every client** and filtered on the client
  (net_server.gd:53 and :599, hud.gd:1729-1730, hud.gd:1662). Nothing shows on screen, but a
  modified client could read the enemy's pings, RAID / squeaker / trap markers and team toasts.
- **Machine pickup refusals** (`That machine is jammed`...) go to the whole team's sticky note
  (match.gd:1094), not only to the rat who tried.
- **Ready-vote toast** puts the **server's** key binding (`Inputs.key_name` on the host) into
  every client's text (menagerie.gd:830): wrong for controller players and rebinds.
- **Never seen**: unlock toasts (game_session.gd:396/398), the Menagerie win and lose lines
  (menagerie.gd:862/885) and `An admin ended the match.` are posted as the results screen opens,
  and the note hides under any dialog. Star / Manage-Pockets toasts (hud.gd:2924/2964/2967) are
  posted while the Pack or Workshop is open, so they usually expire unseen.
- **Setup `Trap!` markers never expire** (ttl 9999 s, setup_phase.gd:193): they stay on the
  defenders' HUD for the whole match until the trap is sprung or broken.
- **Sticky-note overflow at match start**: up to nine intro lines (mode, meteor, lava, freeze,
  modifiers, setup, cat, fungal, cheat) are pushed at once; the note keeps four, so the first ones
  are removed before they are drawn. The long ones (40+ words) cannot be read in 4.3 s anyway.
- **Missing sounds**: the `bullseye` fx (match.gd:2321) has no handler in match_view, so a
  bullseye is silent. `match_view.gd` has two `"throw"` branches (lines 885 and 937); the second
  can never run, so a TNT throw (dynamite.gd:75) shows `WHEE!`.
- **`docs/HUD_MESSAGES.md` is stale**: e.g. it lists `Get your own wheel back to score!` (code:
  `Your own wheel has to be home before you can score!`), `STALEMATE! Both wheels light up and dash
  is gone` (code: `STALEMATE! Both wheels are spotlighted through walls, and carriers can't dash.`),
  `<Team>'s wheel is home.` (code has two lines, `snapped ... back home!` and `rolled back home.`),
  and lists `No Giant Cheese Wheels through teleporters!` as a toast (it is floating text). It
  also misses the HUD's own `+N banked` cue, the `(scrap xM)` suffix on every cheese-race deposit
  and the `picked up` / `Scrap is falling` lines.
