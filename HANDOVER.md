# Hand-off

Short notes for the next session. The full guide is `docs/DEV_GUIDE.md`; house rules are in
`CLAUDE.md`; `docs/NEXT_SESSION.md` is older and partly stale.

## 2026-12-26: design fixes on `design-fixes`

From `one-page` d3f5d64. Nothing merged. The game made to match both design pages:
`docs/MENAGERIE_GAPS.md`, `docs/ONE_PAGE_GAPS.md`. Three balance changes, each its own commit.
Measure with `tests/dev/menagerie_probe` + `tools/menagerie_table.py`. Next: Beani plays it, then picks
Normal's difficulty.

## 2026-12-25: one-page design on `one-page`

From `overnight` 7920022. Nothing merged. Start with `docs/ONE_PAGE.html`, then `docs/ONE_PAGE_GAPS.md`.

- Redraw the page after changing a number it shows: `python3 tools/one_page.py` (`--check` says if it's stale).
- Time matches: `tests/dev/pace_probe.tscn`, then `tools/pace_table.py`. Do it after touching bots or prices.
- Undo the price alone: revert "balance: Angle Spring 7 -> 6 scrap". The music: `Config.HURRY_POINTS`.
- New: `MatchBeats` (`m.beats`), `ScoreStory`, `ScoreWays`. Tests are listed after `match_beats` in the runner.

## 2026-12-24: overnight run on `overnight`

From `a3-sauce` f640312. Nothing merged. Start with `docs/OVERNIGHT_REPORT.md`: play route, what to
keep or drop, what isn't tested.

## 2026-12-22: New player pack on `a3-sauce`

From the review "BurrowWars: new player walkthrough and improvements" (a Claude Doc, 30 ranked ideas);
the developer picked the "New player pack". Built on `a3-sauce` at 24039f1. No wire change
(`Net.PROTOCOL` 41). Details and names in `CHANGELOG.md`.

1. Home page: Learn to Play is the main button for a new player (`MainMenu.first_launch`); the Game
   Setup button is "Play vs Bots".
2. Learn to Play's Results screen leads with "Play your first match" (`MainMenu.first_match_settings`:
   Starter Island, standard rules, 2 vs 2, Relaxed bots, first to 5).
3. Tutorial shop step: Spring first in the Recommended strip; scrap topped up to its price.
4. HUD: a YOU tab under your team's score chip, and a "You're on the Blue team, playing ..." opening note.
5. Starter goals pinned on the sticky note while offered, ticking live with a hand note and chime;
   their Results line is no longer labelled "Unlocked".
6. A raid a defender walks into says the vault is locked (`Match.vault_contested`).

### Playtest by hand

- Delete `user://` settings (or set `tutorial_done` false with no finished games): Learn to Play is
  the big focused button. Finish it: "Play your first match" starts Starter Island against 3 bots.
- In Learn to Play, buy Mobile TNT before the Spring: the scrap comes back up to the Spring's price.
- In any team match, check the YOU tab sits under your own chip, clear of the lettering, on both teams.
- First matches: the sticky note lists the starter goals; place a block and watch it tick with a chime.
- Raid the enemy vault with a bot defender walking home: the card switches to "the vault is locked".

## 2026-12-21: a starting kit for every class on `a3-sauce`

From the review "BurrowWars: class starting kits and next improvements" (a Claude Doc); the developer
picked "Kits and class card". Data plus UI: no wire change (`Net.PROTOCOL` 40; kits are handed out
by the server, the card only draws `ClassDefs`). Details in `CHANGELOG.md`.

1. Kits (`ClassDefs.CLASSES[*]["kit"]`, first item in hand at spawn): Digger 8 highways, 4 ladders,
   4 pitfalls; Scout 2 Grape Jam Jars, 1 Angle Spring, 1 Squeaker Pad; Builder 8 team blocks, 2 gates,
   3 conveyors, 2 Elbows, 4 tape; Saboteur 2 TNT, 2 mouse traps, 2 Impulse Grenades, 1 Cheese Decoy.
   Worth 25 / 28 / 30 / 33 scrap at each class's prices (`ClassDefs.kit_worth`).
2. Every class has a kit now, so a rat's one kit a match is the one it spawned with: switching class
   brings no second kit (before, a Digger or Scout who turned Builder got the Builder's kit).
3. The class pick card (Workshop > Class) and the Game Setup page show the kit as icons with counts
   (`Icons.kit_strip`, one source: the kit table).
4. A player joining into a bot's seat as another class swaps the bot's leftover kit for their own
   (`Rat.take_seat_as`).
5. Test `class_kits_distinct` (FAST): every class has a kit, real Workshop gadgets, no item in two
   kits, each 20 to 40 scrap and within 12 of each other, one card chip per item.

### Playtest by hand

- Open Workshop > Class: each card shows "Starts with" and its kit icons; hover one for its name.
- Game Setup: picking a class shows its kit under the blurb.
- Spawn as each class and check the pockets match the kit; the first kit item is in hand.
- As a Scout at base, turn Builder: no belts or gates arrive.
- Plant the Saboteur's decoy near an enemy Scout bot or friend: Sniff points past it.

## 2026-12-21: building made easier on `a3-sauce`

From the review "BurrowWars: making building easier" (a Claude Doc). The developer greenlit all nine,
then kept the bright-edge rule for which way a gizmo faces and asked for the wrench to turn gizmos
instead. Details and file names are in `CHANGELOG.md`; no wire change (`Net.PROTOCOL` 40).

1. Everyone carries the Tinker Wrench; right click turns a placed gizmo a quarter (`Match.turn_gizmo`).
2. Placed gizmos' paths show while a moving gizmo is in hand (`GizmoArcView.building`).
3. The card says why a red ghost can't go (`gizmo_why`).
4. Left click on a placed gizmo hits it with a moving gizmo in hand (`aims_gizmo`): yours come back.
5. Hold place with a Conveyor and sweep to lay a line, all one way (`_lay_belt`, `_lay_dir`).
6. Belts, Elbows and Pinwheels may lie in the ring beside a base (`Match.can_place_at`).
7. The gizmo in hand, or pinned, traces the whole contraption in gold (`GizmoArcs.chain`).
8. Learn to Play: a backwards belt under the Moon Cheese gets a note on turning it with the wrench or
   taking it back, and is turned for you after about 20 s (`TutorialGuide.wrong_way`, `WRONG_POLLS`).
9. Builder kit: three conveyors.

### Playtest by hand

- Lay a belt the wrong way, take the Wrench from pocket 1 and right click it: it turns a quarter.
- Lay a belt the wrong way with a belt in hand, left click it: it comes back.
- Hold right mouse with belts and sweep the view along the floor toward base: one straight line.
- Aim a gizmo into your base: the card says "Bases are protected" before you click.
- Run a belt line right up to your base edge: cheese on it banks itself, and the card says the line
  gets cheese home.
- With a belt in hand near placed springs, the springs' chalk shows without pressing R.
- Learn to Play's last step: lay the belt backwards on purpose and follow the note.
- Watch for hitches when the aim rests on a long contraption (the gold trace is worked out then).

## 2026-12-20: audit fixes 1 to 5 on `a3-sauce`

`a3-sauce` (2.5.0, `Net.PROTOCOL` 40) is the newest branch: `main` plus every finished branch, merged
for one playtest. On top of it, the five fixes the developer greenlit from the Phase 1 audit (the audit
itself is a Claude Doc, "BurrowWars Phase 1 audit: top 5 fixes"):

1. A belt can feed a Binder-Clip Catapult (`Match._onto_spring`).
2. Traps and gates tinted toward their team (`GizmoModels.TEAM_TINT`, `ChunkMesher.gate_wrap` / `gate_tape`).
3. One starter kit per match (`Rat.kit_taken`).
4. Own spring kick online (`Match.own_motion`) and a sound per ability (`MatchView.ABILITY_CUES`).
5. Cheese coasts off belts, Elbows, Pinwheels and zip-lines (`Pickup.coast`, `Config.CHEESE_COAST_GRIP`).

Because cheese now coasts across a one-block gap, the Abandoned Gizmos modifier's belt lines miss two
conveyors instead of one. No wire change. New tests: `belt_feeds_catapult`, `launch_kick_on_replica`, `ability_cues`,
`gizmo_exit_coast` (all in FAST); `class_permissions`, `gizmo_style` and three belt-end checks were
extended or updated. Details in `CHANGELOG.md`.

## Playtest by hand

- Belt into a catapult; belt, Elbow, one-block gap, belt on Starter Island.
- Name a friendly and an enemy trap and gate while running past on sand.
- Switch Builder, then Saboteur at base: the second class gives no kit.
- As a client (not the host), land on a spring: the camera kicks. Fire each ability: each sounds different.

## Still open from the audit (not greenlit)

Live Rulez change of Free Gizmo Limit pops a Builder's line; no blast-radius ring on Mobile TNT; no
multiplayer job in CI; the stuck Digger bot on Starter Island; the printer pad stays dead after a jam.
