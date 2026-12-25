# Sound list: everything to make, and what it's for

For whoever helps you make the sounds: every sound file the game plays, when it plays, how long
it is now, and what it should feel like. Replace a file by saving yours under the **same name** in
`assets/sfx/` (or `assets/music/`); no code changes. Section 3 lists sounds the game doesn't have
yet; send me those files and I'll hook them up.

## Format

- **WAV, 16-bit, mono, 44.1 kHz** (today's files are 22.05 kHz; either works). Music: **Ogg Vorbis**
  (`.ogg`) is much smaller; stereo is fine for music.
- **Peaks around -1 dBFS**, and make all effects roughly equally loud: the game sets each one's
  volume itself (`scripts/match/match_view.gd`), so I can rebalance any that end up too loud or quiet.
- **Short and dry**, no long reverb tails: the game adds distance, so a sound gets quieter farther away.
- **Neutral pitch** for anything that repeats a lot (digging, placing): the game varies the pitch
  slightly each time so repeats don't sound robotic.
- Style: a cartoon rat war in a voxel world. Chunky, toy-like, a bit clockwork and scrapyard;
  nothing gory.

**Status** today: **Old** = from earlier versions (free-licence or AI-made: replace). **Synth** =
synthesised placeholder made by `tools/make_sfx.py` (replace when you can).

## 1. Sound effects: `assets/sfx/` (67 files)

### Digging and building

| File | Plays when | Now | Status | What it should be |
|---|---|---:|---|---|
| `mine_dirt.wav` | Each dig hit on dirt, grass, cheese, team blocks, paint; also landing from a jump | 0.18 s | Old | Short soft thud of a trowel in earth |
| `mine_stone.wav` | Each dig hit on stone, brick, ice, glow crystal | 0.17 s | Old | Pick on rock: hard "tok" |
| `mine_scrap.wav` | Each dig hit on scrap ore, springs, conveyors | 0.17 s | Old | Clank of metal junk |
| `mine_obsidian.wav` | Each dig hit on obsidian, bases, gates; also borrowed (see section 2) | 0.21 s | Old | Glassy, very hard "tink" |
| `mine_wood.wav` | Each dig hit on wood, ladders, highways, traps; also Mobile TNT ticking and an Impulse Grenade sticking | 0.14 s | Old | Knock on wood |
| `break_dirt.wav` | A dirt-like block breaking | 0.23 s | Old | Crumbling clod |
| `break_stone.wav` | A stone-like block breaking | 0.29 s | Old | Rock cracking apart |
| `break_scrap.wav` | Scrap ore or a metal gadget breaking | 0.30 s | Old | Junk clattering apart |
| `break_obsidian.wav` | Obsidian breaking | 0.35 s | Old | Glass-like shatter, deep |
| `break_wood.wav` | Wood or a wooden gadget breaking | 0.24 s | Old | Planks snapping |
| `block_place.wav` | Placing a block or gadget; also borrowed for throws, respawns, springs (section 2) | 0.26 s | Old | Satisfying "thunk" of a block set down |

### Rats and cheese

| File | Plays when | Now | Status | What it should be |
|---|---|---:|---|---|
| `bonk.wav` | Bonking a rat; a mouse trap snapping on one | 0.21 s | Old | Comic bonk on the head: cartoony, not painful |
| `cheese_munch.wav` | Picking up cheese | 0.57 s | Old | Happy grab / nibble |
| `cheese_deposit_fanfare.wav` | Banking cheese at your base | 1.55 s | Old | Short triumphant jingle (plays often: keep it pleasant) |
| `team_victory_fanfare.wav` | A team wins the match (everyone hears it today, see section 3) | 3.60 s | Old | Big celebratory fanfare |
| `discovery_chime.wav` | Finding scrap, buying something, using an ability, a tutorial step done, the volume test | 0.55 s | Old | Bright "ding" of a reward |
| `alarm.wav` | Someone is raiding a vault (heard by everyone) | 1.60 s | Synth | Soft but urgent alarm bell; heard a lot, so not harsh |
| `squeak.wav` | An enemy steps on a Squeaker Pad | 0.36 s | Synth | Rubber squeaky toy |
| `toot.wav` | A Cheese Decoy goes off in someone's face | 0.75 s | Synth | Comic stink "toot" / party horn |
| `windup.wav` | Winding up a Wind-up Decoy; faster when it's about to blow | 0.62 s | Synth | Clockwork key winding, ratchet clicks |

### Gadgets, gear and the world

| File | Plays when | Now | Status | What it should be |
|---|---|---:|---|---|
| `jetratpack_flame.wav` | Jetpack burst (and borrowed for dash) | 2.50 s | Old | Rocket whoosh with a sputter; up to 1.1 s of thrust, fades out |
| `splash.wav` | Going into or out of water | 0.55 s | Synth | Splash |
| `sizzle.wav` | Touching lava; lava and water meeting | 0.70 s | Synth | Hiss and sizzle |
| `pop.wav` | A Bubble Shoes bubble appearing or popping | 0.12 s | Synth | Soap-bubble pop |
| `printer_scan.wav` | Stepping on a teleporter entrance (the scanner) | 0.42 s | Synth | Two fax beeps and a paper-feed whir |
| `printer_out.wav` | Coming out of a teleporter exit (the printer) | 0.32 s | Synth | Paper zip and a plastic clack |
| `printer_jam.wav` | Cheese refused by a teleporter (paper jam) | 0.60 s | Synth | Low jam buzzer and a rubbery boing |
| `belt_snap.wav` | A conveyor snapping onto a line | 0.28 s | Synth | Crisp cardboard tab "THWIP" |
| `belt_roll.wav` | Near something riding a conveyor (every 0.32 s, quiet) | 0.34 s | Synth | Soft wooden-roller hum |
| `boing.wav` | A spring launching | 0.60 s | Synth | Brass coil "BOING" |
| `cannon_load.wav` | A rat climbing into a cannon | 0.35 s | Synth | Cardboard tube "thunk" |
| `cannon_fuse.wav` | A cannon firing (before the blast) | 0.22 s | Synth | Short fuse sizzle |
| `trap_clack.wav` | A mouse trap snapping | 0.30 s | Synth | Wooden "CLACK" |
| `thud_squish.wav` | A Paperweight landing on a rat | 0.55 s | Synth | Heavy thud and a squish |
| `splat.wav` | A White-Out canister bursting | 0.40 s | Synth | Wet glossy splat |
| `shell_tink.wav` | A sentry shot (paperclip shells) | 0.12 s | Synth | Tiny tin "tink" |
| `marimba.wav` | Each new gizmo in a Cheese Express run (pitched up a major scale) | 0.60 s | Synth | One wooden marimba note |
| `desk_bell.wav` | A RUBE GOLDBERG bank (5+ gizmos) | 1.20 s | Synth | Desk bell "DING" |
| `rival_bank.wav` | The other team banks a cheese (yours keeps its own chime) | 0.75 s | Synth | Two low notes on a paper horn, stepping down |
| `vault_loss.wav` | A cheese is stolen from your vault | 0.70 s | Synth | A cork pop, then a slide down |
| `lead_change.wav` | The lead changes hands | 0.80 s | Synth | Two marimba bars, a step up |
| `last_trip.wav` | A team needs one more trip | 1.60 s | Synth | Three quick brass notes over a desk bell |
| `winner_up.wav` | Someone picks up the winning cheese | 1.10 s | Synth | Two drum taps, then a rising horn |
| `pencil_tick.wav` | A gizmo that helped deliver a cheese gets its stroke (`InkTallies`) | 0.13 s | Synth | One dry pencil stroke |
| `card_thock.wav` | A placed block, gizmo or Builder patch landing (drop-in; one per group) | 0.25 s | Synth (placeholder) | Hollow cardboard "THOCK": low thump and a box ring |
| `wall_creak.wav` | The Setup Phase's wall starting to fold down at GO | 0.75 s | Synth (placeholder) | A big sheet of cardboard flexing, a creak that quickens |
| `wall_thump.wav` | ...and landing flat (on its own with Reduced motion or on Potato) | 0.90 s | Synth (placeholder) | Broad hollow cardboard "WHUMP" and a loose flap |
| `kaching.wav` | A scrap refund: the other side broke your gizmo (only you hear it) | 0.70 s | Synth (placeholder) | Till drawer clack, then a bright two-bell "KA-CHING" |
| `impulse.wav` | An Impulse Grenade bursting | 0.75 s | Synth | Air-pressure "fwump", no explosion |
| `tnt_pop.wav` | TNT and Mobile TNT exploding (layered with `siege_impact`) | 0.56 s | Old | Cartoon explosion: punchy pop |

### Siege machines

| File | Plays when | Now | Status | What it should be |
|---|---|---:|---|---|
| `siege_cannon.wav` | Scrap Cannon firing | 0.80 s | Old | Cannon boom with a metallic clank |
| `siege_impact.wav` | Cannonball, wrecking ball or blast hitting; ground pound | 0.55 s | Old | Heavy crunching impact |
| `siege_grind.wav` | Crane pumped, bulldozer ramming or turning; also placed TNT being lit | 1.20 s | Old | Gears grinding / machine effort |

## 2. Events that borrow another sound today

The game has these moments, but they reuse a sound made for something else. Each could have its
own; send any of these (same format) and I'll switch them over.

| Event | Borrows now | Suggested new file | What it should be |
|---|---|---|---|
| Setup Phase: each of the last 10 seconds | (its own placeholder) | `tick.wav` | A crisp countdown tick |
| Setup Phase: the wall comes down | (its own placeholder) | `buzzer.wav` | A big game-show buzzer / horn |
| Setup Phase: an enemy Scout crossed onto your side (your team only, once) | (its own placeholder) | `scout_alarm.wav` | An urgent but short alert, distinct from the raid alarm |
| Rat Grapple Gloves: grab / throw / break free | `squeak` + `block_place` / `squeak` / `pop` | `grab.wav`, `throw.wav` | A grunt-and-lift; a whoosh |
| A cat paw coming down (Cat Attack) | `squeak` pitched down | `cat_meow.wav` | A big, smug cat "mrrrow" |
| The paw slamming / a rat squished | `siege_impact` / `pop` + `squeak` | `paw_slam.wav`, `squish.wav` | A soft, heavy "whump"; a comic squish |
| A meteor appearing (Meteor Shower) | `siege_grind` pitched up | `meteor_whistle.wav` | A falling whistle over about 3 s, heard from far away |
| A meteor striking | `tnt_pop` + `siege_impact`, pitched down | `meteor_impact.wav` | Deep, heavy boom with rumble and debris |
| Banking scrap / grabbing loose scrap (Scrap Race) | `discovery_chime` | `scrap_bank.wav` | A rattle of metal bits poured into a bin |
| Landing on a Spring / being launched | `block_place` | `spring.wav` | "Boing" |
| Throwing dynamite or a grenade | `block_place` | `throw.wav` | Quick whoosh |
| Respawning at base | `block_place` | `respawn.wav` | Little "pop in" / poof |
| Placing a teleporter pad | `block_place` | `tele_place.wav` | Small electric hum on |
| Clothesline: first pin (`zip_pin`) | `tick` | `zip_pin.wav` | Thumbtack "thunk" into cork |
| Clothesline: line pulled taut (`zip_twang`) | `boing`, pitched up | `zip_twang.wav` | Taut string "twang" |
| Clothesline: a pin bites cheese or a rat (`zip_catch`) | `tick`, pitched down | `zip_clack.wav` | Crisp wooden "clack" |
| Clothesline: riding (`ZiplineView.hum_pitch()`) | none yet | `zip_hum.wav` (loop) | Soft "zzzzip", pitch follows speed |
| Clothesline: let go at the far end (`zip_release`) | `tick`, pitched up | `zip_ping.wav` | Clothespin "ping" |
| Clothesline: cheese knocked off / line snaps (`zip_knock`, `zip_snap`) | `bonk` / `boing`, pitched down | `zip_snap.wav` | String snapping, pins clattering |
| Picking up a dropped stash | `block_place` | `stash_pickup.wav` | Rummage / bag grab |
| Dash | `jetratpack_flame` | `dash.wav` | Short fast swish |
| Landing from a jump (jumping itself is silent) | `mine_dirt` | `land.wav` (and `jump.wav`) | Soft landing thump; a light hop |
| Raising the Rat Knight Shield | `mine_obsidian` | `shield_up.wav` | Shield clank up |
| A hit bouncing off the shield | `mine_obsidian` | `shield_block.wav` | Ringing metal deflect |
| A Team Gate taking a hit | `mine_obsidian` | `gate_hit.wav` | Heavy door thud |
| Impulse Grenade sticking | `mine_wood` | `stick.wav` | Sticky "thwap" |
| Placed TNT lit / Mobile TNT ticking | `siege_grind` / `mine_wood` | `fuse.wav`, `tick.wav` | Hissing fuse; a clockwork tick |
| Bulldozer turning | `siege_grind` | `dozer_turn.wav` | Treads squeaking round |
| Cheat code entered (lobby) | `team_victory_fanfare` / `discovery_chime` | `cheat_on.wav`, `cheat_off.wav` | Retro arcade power-up; and a sad descending blip |

### Transport gizmo hooks (table `RubeView.HOOKS` in `scripts/match/rube_view.gd`)

Each hook is an event name with a placeholder sample; to give one its own sound, add the file and change its row in `HOOKS`.

| Hook | Plays when | Borrows now | What it should be |
|---|---|---|---|
| `rube_place` | A Desk Fan, Scissor Grabber or Sticky Hand is put down | `tick` | A light plastic click / tape rip |
| `fan_idle_loop` | Near a working fan (repeats every 0.55 s, quiet) | `belt_roll` | A soft seamless fan hum, loopable |
| `fan_boost` | Cheese or a Paper Airplane enters a fan's stream | `jetratpack_flame` | A gentle rising whoosh |
| `scissor_extend` | The grabber's arm shoots out | `belt_snap` | A rapid ratchety zip, "THWIP" |
| `scissor_clack` | The clothespin shuts on the cheese | `trap_clack` | A crisp wooden clack |
| `scissor_drop` | The grabber sets the cheese down | `tick` | A soft release click |
| `sticky_whip` | The sticky hand lashes out | `belt_snap` | An elastic whip snap |
| `sticky_schlack` | It lands on cheese or a rat | `splat` | A wet rubbery slap, "SCHLACK" |
| `sticky_reel` | It reels its catch in | `windup` | A stretchy rubber-band reel |
| `sticky_flick` | It flicks the catch loose | `pop` | A quick flick / pop |
| `clip_catch` | The Binder-Clip Catapult catches something and winds up (1.2 s) | `windup` | A rising metallic creak of wire handles under tension |
| `clip_snap` | The catapult throws | `trap_clack` | A sharp binder-clip SNAP |
| `clip_free` | A held rat jumps free of the catapult | `tick` | A light clip release |
| `tape_apply` | Reinforcing Tape is pressed onto a gizmo | `belt_snap` | Masking tape torn off a roll and slapped down |

### Paw pats and the button click (tech audit round three, 2026-12-20)

| Sound | Plays when | Made by | Notes |
|---|---|---|---|
| `step_<surface>_1..3` | A rat walks or runs (`Footsteps`, one step every 0.9 blocks). Each floor has its own: `dirt`, `grass` (grass, leaves, paper snow), `stone` (stone, brick, obsidian, bedrock), `wood` (planks, ladders, highways, traps), `metal` (scrap, springs, belts, machines, clips, sentries, teleporters), `crystal` (ice, glow crystal, glass), `card` (bases, gates, team and colour blocks, paper gizmos; also any new block), `squish` (cheese, mushroom caps, glue, bubbles). `Footsteps.surface(id)` | `tools/make_sfx.py` | Dirt: a muffled crumbly pat. Grass: an airy swish. Stone: a dry claw click. Wood: a hollow knock. Metal: a tinny clink. Crystal: a glassy tink. Card: a light papery tap. Squish: a wet squelch. Your own at -16 dB, the two nearest others within 12 blocks at -13 dB fading fast, each trimmed by `SURFACE_GAIN` |
| `stamina_empty` | Dash or double jump pressed with too little stamina (`Hud._sync_center`, from `Rat.winded_tries`; at most every 0.35 s) | `tools/make_sfx.py` | A small breathy huff, -10 dB |
| `cheese_drop` | Loose cheese lands after falling 0.4 blocks or more (`CheeseLanding`, `MatchView`) | `tools/make_sfx.py` | A soft rubbery plop, -4 dB, distance-attenuated |
| `ant_patter` | Your cursor scares an ant on the menu (`DeskAnts`) | `tools/make_sfx.py` | Tiny feet over card, -16 dB |
| `amb_surface` / `amb_cave` | Always in a match, crossfaded by how far under the surface the camera's rat is (`Ambience`, full cave at 4 blocks down) | `tools/make_sfx.py` (8 s seamless loops, `LOOPS`) | A breeze with paper rustles (no birds yet: a recording would do better); a low room tone with echoing drips. -24 / -22 dB |
| `pocket_flick` | Changing pocket (number keys, wheel, LB / RB) or flipping its item (Q / E): `PlayerController._flick` | `tools/make_sfx.py` | The corner of one index card let go; each pocket its own note, a flip a touch higher, -13 dB and up to 6 dB quieter on a spun wheel |
| `ui_click` | Any button pressed, menus and HUD (`Sfx._on_node_added`; meta `no_click` opts out) | `tools/make_sfx.py` | An index card flicked with a fingernail, -12 dB |

## 3. Sounds the game doesn't have yet

| Suggested file | Would play when | Notes |
|---|---|---|
| `defeat.wav` | Your team loses. Today the victory fanfare plays for both teams | A comic "wah-wah"; short |
| `ui_hover.wav` | Menu buttons focused | Very short and soft (a press already clicks: `ui_click`) |
| `round_start.wav` | The lobby countdown ending (a real match starting already rings `desk_bell`, `GameSession.start_bell_wanted`) | Whistle or bell |
| `countdown_tick.wav` | Last seconds of a dedicated server's lobby countdown | Clock tick |

## 4. Music: `assets/music/`

| File | Plays when | Now | Status |
|---|---|---:|---|
| `sneak_rat.ogg` | Title theme: the main menu and its pages, looping | 24 s loop | Yours (new) |
| `mr_bones.ogg` | In-game playlist, track 1: lobby, matches and results | ~1 min | Yours (new) |
| `ratcano_run.ogg` | In-game playlist, track 2 (the version without sound effects) | 42 s | Yours (new) |
| `rat_grass_valley.ogg` | In-game playlist, track 3 | ~44 s | Yours (new) |
| `sprinkle_ring.ogg` | In-game playlist, track 4 | ~30 s | Yours (new) |

In a match the four play in turn, round and round, and carry on where they were from one match
to the next. The lists are `TITLE_THEME` and `GAME_PLAYLIST` in `scripts/core/sfx.gd`: add a
file to `assets/music/` and its path to the list.

What a full set could be (send them as `.ogg` and tell me which is which; I'll switch tracks by
situation):
- **Menu theme**: calm, inviting, loops cleanly.
- **Match loop(s)**: energetic but not tiring for 10-20 minutes; two or three to rotate.
- **Playground lobby**: playful, lighter.
- **Victory and defeat stings**: 3-6 s each.

The same tracks can go into the Steam soundtrack add-on later; keep the full-quality
masters (WAV) for that.

## 5. Volume

Each sound's loudness relative to the others is set in code (`gain` values in
`scripts/match/match_view.gd`), and players have Master, Music and Effects sliders in Settings. If
a new sound is too loud or quiet next to the rest, tell me which and I'll rebalance it: no need to
re-export it.
