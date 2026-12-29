# Messages the player sees

Checked against the code on 2026-12-16 (`a2-sauce`): every `toast.emit`, `tell`, `_say_note`
and `_push_toast` in `scripts/` was compared with this list. The notification cleanup of
2026-12-09 set the rules below (see `docs/NOTIFICATION_AND_PING_AUDIT.md` for what was cut and
why). Every word the game can show, including menus, the Workshop and refusals when placing or
buying, is in `docs/PLAYER_TEXT.md` (made by `tools/extract_player_text.py`).

There are three places text can show up, and each has its own rule:

| Place | What goes there | Code |
|---|---|---|
| **Top-right sticky note** | Events the whole team (or everyone) can act on. Last 4 lines, each fades after a few seconds (none is pushed off before 1.5 s: a fifth waits its turn; a repeat counts up "(x2)"; the match's opening lines stay longest; lines don't age under a menu), plus one standing status line in some modes. | `Match.toast(text, team)` → `hud.gd` `_push_toast`; online the server sends each team only its own lines (`net_server.gd`) |
| **Hand note** (under the crosshair) | Things only you need to know: a refusal, a warning about your own rat, a pause-menu result. | `Match.tell(rat, text)` → `Match.notice` → `hud.gd` `_say_note`; online `Net._s_notice` to that player only |
| **Results screen** | Anything that happens as the match ends: how a Menagerie match ended, an admin ending it, new unlocks. | `Match.end_note`, `Match.unlocked` → `results_screen.gd` `extra_line()` |

**No floating words in the world.** Bonks, springs, traps, banks, teleporters, combos and the
like play a sound and a small paper effect instead. The only floating text left is the red `!!`
over a lit TNT fuse or a Wind-up Decoy about to pop. It hides behind walls and past 28 blocks
(`MatchView.FLOAT_RANGE`). The Cheese Express combo tag (`48m × 4`) also hides behind walls.

`<name>` is a rat, `<team>` Blue / Red, `<key>` the bound key. The how-to notes above the
pockets are separate (see **Quick tips** in `CONTROLS.md`).

## Standing status line (always there while it applies)

| Mode | Text | Source |
|---|---|---|
| Scrap Race | `bank now: +N - value xM` / `mine scrap, bring it home - value xM` | `hud.gd` `ribbon_text` |
| Menagerie | `N cheese being carried off!` | same |
| Menagerie, day | `Ready N/M (<key>)` | same |
| Menagerie, night | `N more to come` / `No more to come`, after the theme's name on a themed night | same |
| Menagerie, day | the machines box, top right of the scoreboard: `Tonight: N machines` / `Tonight: no machines` (by night: how many are out) | `hud.gd` `tonight_text` |
| Menagerie, 3 cheese or fewer | the scoreboard's `VAULT N` turns red | `hud.gd` `_sync_vault_low` |
| Cheese Race, Scrap Race | a tab under the score: a Moon Cheese and `0:38` until the next one | `hud.gd` `moon_clock` |
| Any race, near the end | the scoreboard's middle, in yellow: `RED NEEDS 2` / `BOTH NEED 1` | `MatchBeats.needs_text` |
| Free Build | `colour: X - copy AxBxC / no copy yet - <key>: fly` | same |

## Match start (one line for the mode, then at most two more)

| Text | When |
|---|---|
| CHEESE RACE: dig up cheese and carry it home. First to N! | Cheese Race |
| CHEESE RACE: only Moon Cheese this time. Send it home with gizmos. First to N! | Cheese Race with Cheese in Ground off |
| SCRAP RACE: mine scrap and bank it at home. First to N! | Scrap Race |
| CAPTURE THE CHEESE: bring their wheel home while yours is safe. First to N! | Capture the Cheese |
| MECHANICAL MENAGERIE: build by day, guard the vault by night. | Menagerie |
| The playground: everything is free. Fly with <key>, man a cannon with <key>. | Hosted lobby |
| Free Build: <key> flies, <key> saves, <key> loads. | Free Build |
| RULEZ: Kitchen Chaos - Gravity: 0.4x, ... | The match's rules differ from standard: the preset's name (or "Custom") and what differs, on one line |
| RULEZ changed: Gravity: 0.5x, Workshop Prices: 200%, Run Speed: 1.5x, +2 more | Everyone: the owner changed the rules while the match runs (up to three, then how many more) |
| RULEZ: the next match starts with new rules. | Everyone: the owner changed only rules that count when a match starts |
| The Rulez for the next match changed: Jam Factory. | Everyone in the lobby: the owner set the next match's rules (the preset, or what differs) |
| Changed. Some of those rules only count when a match starts: they wait for the next one. | The owner only, after a mid-match change |
| Those rules only count when a match starts: they are set for the next one. | The owner only |
| Only the server's owner can change the Rulez. | An admin who is not the owner asked to change them |
| The Rulez are already like that. / Those Rulez couldn't be read. / There are no Rulez to change here. | The owner only: nothing changed |
| SETUP PHASE: N s to build behind the wall. No cheese yet. | Setup Phase ("No cheese yet." only where cheese is dug) |
| CHEAT CODE: infinite scrap, materials and gadgets for everyone this match! | Cheat match |

## Score and carrying

| Text | Who sees it |
|---|---|
| <name> banked N cheese for <team>!  (scrap xM) | Everyone (Scrap Race cheese) |
| <name> banked N scrap for <team>! | Everyone |
| <name> brought N cheese home to the vault (N). | Everyone (Menagerie) |
| ALARM! <name> is raiding the <team> vault! | Everyone |
| <name> stole a cheese from the <team> vault! | Everyone |
| <Team> takes the lead!  B-R | Everyone: the lead changes hands (at most every 8 s; `MatchBeats`) |
| LAST TRIP! <Team> needs just N more cheese. | Everyone, once a team: 2 cheese or fewer to go (Scrap Race: the last tenth; Capture the Cheese: one wheel) |
| <name> picked up the winning cheese! Get it home! / Stop them! | Their team / the other team, which also gets a gold marker that follows it |
| BULLSEYE! <name> | The shooter's team (lobby cannon target) |
| TRICK SHOT! (Dm × M) +N SCRAP | Everyone: a Cheese Express with 3-4 gizmos banks (vault confetti) |
| RUBE GOLDBERG! (Dm × M) +N SCRAP | Everyone: 5+ gizmos (mini fanfare) |
| PIPELINE HIJACKED! +N SCRAP | Everyone: the other team's Express cheese lands in a base |
| +N CHEESE in place of +N PTS or PT below | Scrap Race |
| CELESTIAL MOON CHEESE INBOUND! | Everyone, 3 s before Moon Cheese falls |
| CELESTIAL MOON CHEESE! +2 PTS • +N SCRAP | Everyone: the centre's Moon Cheese banks itself |
| MOON CHEESE BANKED! +1 PT • +N SCRAP | Everyone: a side Moon Cheese banks itself |
| MOON CHEESE HIJACKED! +1 PT • +N SCRAP | Everyone: the other side's Moon Cheese lands in your base |
| <name> put a <gizmo> by your belt! | Your team: an enemy places a gizmo touching one of your conveyors (with a squeak; at most every 10 s) |

A 1-2 gizmo Express bank (EXPRESS DELIVERY) only plays its chime; your own bank shows on the
scoreboard, so there is no "+N banked" or "Paws full" line any more.

## Defending the vault

| Text | Who sees it |
|---|---|
| <name> rang the bell: intruder in the base! | The bell's team (an enemy was near the base; each intruder also gets an `INTRUDER!` marker for 6 s) |
| VAULT SAVE! +2 SCRAP | The defender's team (a bonk on an enemy who was raiding the vault) |
| YOUR <GIZMO> WAS JAMMED! (e.g. YOUR SPRING WAS JAMMED!) | The jammed gizmo's team (an enemy's Grape Jam Jar; once per area every 8 s, with a purple `Jammed!` pin for 6 s) |

## Capture the Cheese

| Text | Who sees it |
|---|---|
| <Team> took <Team>'s wheel! | Everyone: a wheel leaves its pedestal |
| <name> picked up <Team>'s wheel! | Everyone: a dropped wheel is picked up |
| <name> dropped <Team>'s wheel! | Everyone: the carrier is bonked, trapped, blasted or burned |
| <name> snapped <Team>'s wheel back home! / <Team>'s wheel rolled back home. | Everyone |
| <name> CAPTURED <Team>'s wheel for <Team>!  (B-R) | Everyone |
| Your own wheel has to be home before you can score! | The carrier's team, once each time the carrier reaches home |
| You've got the wheel! It's heavy: teammates close by help you haul it. <key>: Heavy Shove. | You, the first time you carry a wheel in a match |
| STALEMATE! Both wheels are spotlighted through walls, and carriers can't dash. | Everyone, after both wheels are held for 45 s |
| <name> was knocked about once too often and lost <Team>'s wheel! | Everyone: a carrier takes a 4th enemy Impulse Grenade knock in 10 s |

## Hazards

| Text | Who sees it |
|---|---|
| <name> got a hot tail and dropped everything! | That rat's team (second lava touch) |
| <name> dug into your Cheese Decoy. Pee-yew! | The decoy's team only |
| Your team stash was blown apart! (The team's pool is safe.) | The stash's team only |

The cat paw, meteors, mouse traps, squeaker pads, paperweights and White-Out canisters show
only their own ground ring, shadow or splash and play a sound. They put nothing on the sticky
note and no arrow at the screen edge.

## Extras (mutators)

| Text |
|---|
| CLASS ROULETTE! Everyone is a new class. Next spin in N s. (one chime) |
| Cheese is falling from the sky! / Scrap is falling from the sky! (Capture the Cheese) |
| CHEESE RUSH! For 30 s every cheese banked counts double. / The Cheese Rush is over. (Cheese Rush) |
| Underdog bonus: +1 scrap each every 10 s while you're behind. (Underdog; the team behind only, its first payment and every sixth) |
| PAPER SHREDDER BLIZZARD! Lanes are about to be buried. (Paper Shredder Blizzard, everyone) |
| GIANT DOG SNIFF INCOMING! (Dog Sniff, everyone) |
| LAVA RISE: the lava is coming up from below - it climbs N blocks a minute! |
| The lava is rising again! (N blocks under the bases) |
| FLASH FREEZE: a cold snap is coming - all the water is about to freeze! Get out of it! |

## Setup Phase

| Text | Who sees it |
|---|---|
| ALERT! An enemy Scout has crossed onto our side - bonk it to send it home! | The side being scouted |
| GO! The wall is down - the cheese is out there. Normal rules from now on! ("- the cheese is out there" only where cheese is dug) | Everyone (any `Trap!` markers clear at the same time) |
| Export after GO: the Setup wall would be saved with it | You, on Esc > Export map |

The big centre countdown shows only the last 3 seconds (`3, 2, 1`).

## Mechanical Menagerie

| Text |
|---|
| NIGHT N: (THEME!) about N machines are coming! / about N machines and IRON TOM! |
| NIGHT N: no nests, no machines. Sleep well! |
| MIDNIGHT SIEGE! About N more. Guard your walls! / FINAL RUSH! About N more. Hold on until sunrise! (not when nobody is left to come) |
| DAY N: you made it! N nests are out there. |
| VAULT LOW! Only N cheese left. (3 or fewer, once per fall, with a sound) |
| Nothing left to steal: the machines want YOU! (the first night's protected last cheese) |
| A <machine> stole a cheese! Stop it! / took loose cheese! Stop it! / got away with N cheese! It's gone. |
| Cheese knocked loose! Take it home. (bonked, scrapped or thrown: one line, `MenagerieSystem.LOOSE_LINE`) |
| <BOSS> is here! Pump it, wrench it, blow it up! / It eats walls: keep it away! |
| <BOSS> is scrap! |
| Nest wrecked! Tonight: N machines, not N. / N fewer machines tonight. / Last nest wrecked! No machines tonight. |
| <name> was knocked out by a <machine>! |
| Your <sentry> is wrecked! Fix it with the wrench. (with a red wrench marker, `GLUE SENTRY WRECKED 9`, until it's mended or for 10 s; at the screen's edge when it's behind you) |

The numbers are `MenagerieNews`' (a trio of Clampers counts as three).

When you're knocked out, the spectator tag at the top reads `KNOCKED OUT - BACK IN N s -
WATCHING <name>` (`EYES OF <name>` in first person; no centre banner), and while you're protected after coming back a small
shield shows next to your ID card. Ready votes show only in the status line (`Ready N/M`).

## Online and admin

| Text |
|---|
| <name> joined the <team> team |
| <name> left. A bot takes their place. |
| <name> was kicked by an admin. / <name> was banned by an admin. |
| <name> moved to the <team> team. |
| An admin paused the bots. / An admin woke up the bots. |
| The host turned on the debug menu. |
| Admin: <message> |

## Hand notes (only you see these)

| Text | When |
|---|---|
| Ouch! Touch the lava again and it's back to base. | Your first lava touch |
| That machine is jammed / That's the other team's machine - blow up its conveyors instead / Someone is operating it / You can't carry another one | Digging a machine you can't pick up |
| (why a teleporter refused you, e.g. PAPER JAM! No cheese in the printer!, PAPER JAM! No Giant Cheese Wheels in the printer!) / The exit is blocked | Stepping on a teleporter |
| Back at base. Your cheese and materials stayed behind. | Pause menu: Respawn |
| Flight ON - Space up, Ctrl down / Flight off | Pause menu: Flight |
| (the spectate target) | Pause menu: Spectate |
| (why Ready was refused, e.g. already voted) | Pause menu: Ready for night |
| DELIVERY STREAK! 3 banks in a row: +3 scrap | You banked 3 times within 20 s |
| Midair catch! Speed and stamina boost | Scout: you caught a cheese in the air |
| Can't reach the bell / Bell recharging (N s) | Bonking your base's desk bell |
| +N SCRAP REFUNDED (GIZMO BROKEN) | The other side (a rat, a blast, a siege or Menagerie machine) broke a gizmo you built |
| PAPER JAM! Grape jam in the printer: bonk it clean! | Stepping on a teleporter pad that is jammed (or whose exit is) |
| Gizmo paths: on / Gizmo paths: off | R (hold View on a controller) |
| Friends can join through Steam: open the pause menu and press Invite friends. | A Steam build: your game hosted for Steam friends is up |
| Steam couldn't open a lobby (code N), so friends can't be invited right now. Host again in a moment. | The same, when Steam refused the lobby |
| (why a block, gizmo or Workshop buy was refused, e.g. Wear the Bubble Shoes first) | Placing or buying; the full list is in `PLAYER_TEXT.md` |
| Starter goals (N of 3): [x] Bank a cheese at your base   [ ] Place a block or gizmo   [ ] Bonk an enemy rat | Match start, in your first 3 matches until all three are done (also on the Results screen) |
| Thrown out by <name>!  -  four bonks inside their base send you home: leave before the fourth | You took the fourth defender bonk inside the enemy base (Bonk Eviction) |
| Bonked by <name>! / Snap Trap! / Sticky Trap! / Cheese Decoy! / Paperweight! / Cat paw!  -  (a one-line tip) | You were caught (`Match.got_you`; one per 3 s, never to bots) |

## Results screen

| Text | When |
|---|---|
| New best on Normal: N nights! / Your best on Normal: N nights | Menagerie: the most nights you've survived on that difficulty (`Career.best_night`) |
| An admin ended the match. | Admin ended it |
| Unlocked: New hat: <hat>, New Paper Stock: <stock> (Customize Rat) | Career unlocks earned this match |

## Your own actions (menus and tools)

| Text | When |
|---|---|
| CHEAT CODE! The next match gives everyone infinite resources. / Cheat code off: the next match is a normal one. / Nice try - only the host knows that one. | Lobby cheat code |
| Map saved to ... / Map save failed - see log | Free Build |
| Map loaded / Loading a map is only possible offline / No valid saved map found (<key> saves one) | Free Build |
| Exported <file> - pick it under Map when you set up a game / ... it's in your downloads ... / Export failed - see the log | Free Build export |

| Recording frame times: play as usual, F4 again to stop and save / Frame log saved: <file>  (Settings > Video > Open frame logs) | F4, the frame log |
| Visual benchmark running (a few minutes): hands off, it moves the camera itself / Benchmark saved: <file> | The visual benchmark (the hidden switches panel) |

Starring an item, Manage Pockets picks and picking a paint colour no longer post a line: the
star, the pocket card and the colour swatch already show the change.

## Context card hint

| Text | When |
|---|---|
| Next: (the next useful thing in this mode, e.g. take your cheese home, steal their wheel, defend the vault) | Aiming at nothing, Quick Tips on (`GoalHint.line`) |

## Markers and pings

- **Gizmo paths** are rainbow chalk stripes: dashes like the Menagerie's chalk routes, red at
  the gizmo and violet where things land. The gizmo in hand always shows its path; R shows the
  paths of placed gizmos near you. A pinned ghost shows a gold cheese path and a blue rat path.
  They hide behind walls and carry no text.

- **Squeak pings** show once, as the 3D paper teardrop pin (`ping_view.gd`); there's no second
  arrow at the screen edge. An `Enemy Spotted!` pin stops following the enemy as soon as no
  one on the pinning team can see it (`Pings.seen_by_team`, 40 blocks).
- **Jammed gizmos**: the jammed team sees a purple `Jammed!` paper pin over the gizmo for 6 s (the
  same 3D pin as a Squeak Ping, so walls hide it). The other team never gets it.
- **Moon Cheese** shows a small icon that stays visible through walls: a full gold disc with
  stars for the 2-point centre cheese, a crescent for a 1-point side cheese
  (`MatchView.moon_icon`). It grows a little with distance so it stays readable.
- **Markers the server sends** (`mk` in the snapshot) are filtered per team before sending
  (`NetServer.team_only`), so a team-only marker never reaches the other team's game.
