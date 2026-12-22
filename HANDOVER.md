# Hand-off

Short notes for the next session. The full guide is `docs/DEV_GUIDE.md`; house rules are in
`CLAUDE.md`; `docs/NEXT_SESSION.md` is older and partly stale.

## 2026-12-22: balance pass on `balance/phase1-tweaks`

Branch `balance/phase1-tweaks`, cut from `a3-sauce` at `24039f1`. The tweaks come from the Phase 1
class, bot and Rulez audit; the developer left the pick to Claude, which made #4, #6, #7, #11, #12,
#14 and #16. `tools/check.sh` (the whole gate, Godot 4.7.2) passed on the branch in 1977 s. Not
playtested yet.

### Before and after

| # | Value | Before | After | Where |
|---|---|---|---|---|
| 4 | White-Out on a Team Gate | mends all its damage (10) | mends 5, one placed-TNT blast | `Config.WHITEOUT_GATE_REPAIR` |
| 6 | Sticky Trap speed | x0.5 (hard-coded) | x0.6 | `Config.SLOW_SPEED` (also Menagerie glue) |
| 6 | Sticky Trap linger | 1.2 s (hard-coded) | 0.8 s | `Config.STICKY_LINGER` |
| 6 | Mouse Trap stun / pop | 1.5 s / 4.0 (hard-coded) | 1.5 s / 4.0 | `Config.TRAP_STUN`, `TRAP_POP` |
| 7 | Paperweight uses | unlimited | 3 drops, then it falls away (Menagerie: unlimited) | `Config.PAPERWEIGHT_USES` |
| 11 | Bot rest, Relaxed / Normal / Fierce | 7 / 3 / 0 s, after any change in cheese carried | 2.5 / 1 / 0 s, only after a pickup or a deposit | `Config.BOT_REST` |
| 11 | Bot bonk reaction | first frame in reach, even while resting | 0.5 / 0.3 / 0.12 s in reach; none while resting | `Config.BOT_BONK_REACT` |
| 12 | Bot trap sense | every enemy trap and pad (pitfalls seen, then walked into) | 50 / 75 / 95% noticed; a noticed pitfall costs like a trap | `Config.BOT_TRAP_SPOT` |
| 14 | Time Limit | none: a match ended only at the goal | 20 min (Off-60), then the leader wins or Sudden Death | `Config.TIME_CAP_MIN`, `Rulez.DEFS` `time_cap` |
| 16 | Spring Power / Gravity | up to 30x (6 / 0.2) | at most 8x (Kitchen Chaos 7.5 unchanged) | `Config.LAUNCH_HEIGHT_MAX`, `Rulez.clamp_launch` |
| 16 | Plain cheese off the map | lifted out of reach for good | drops again over the middle | `Match._step_pickups` |

### Tried and not kept

- Paperweight fall 14 -> 9 blocks/s: in `paperweight_trap` a Scout walking under it with cheese then
  got out from under it untouched, so the trap stopped working. Kept at 14; the 3-use cap ends the
  permanent chokepoint instead.
- Bot cheese sense limited to 30 blocks for non-Scouts: not made. With no cheese in range a bot
  would have nothing to go for (Starter Island's bases are about 150 blocks apart); it needs an
  explore step first.

### Still open from the audit

#1 Scout carry, #2 setup-crossing traps, #3 Patch cooldown, #5 Saboteur free TNT, #8 Clothesline,
#9 contested raids, #10 jam splat, #13 bots use their class kits (overlaps "bots use kits"), #15 bots
and Moon Cheese.

### Verify in a playtest

1. Relaxed bots: do they now walk into your traps sometimes, and give you a beat before a bonk?
2. Let a match run past 19 minutes: the warning, then the win or Sudden Death.
3. Kitchen Chaos: knock a cheese off the edge; it should drop again in the middle.
4. Two TNT blasts on a gate, then one White-Out: the gate should still show cracks.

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
