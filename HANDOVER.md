# Hand-off

Short notes for the next session. The full guide is `docs/DEV_GUIDE.md`; house rules are in
`CLAUDE.md`; `docs/NEXT_SESSION.md` is older and partly stale.

## 2026-12-21: building made easier on `a3-sauce`

All nine fixes from the review "BurrowWars: making building easier" (a Claude Doc), greenlit by the
developer. Details and file names are in `CHANGELOG.md`; no wire change (`Net.PROTOCOL` 40).

1. On a floor a gizmo faces the way you look (`PlayerController.look_facing`); C turns the ghost at
   your aim (`turn_hover`). Controller: turn by looking (Y stays the ping).
2. Placed gizmos' paths show while a moving gizmo is in hand (`GizmoArcView.building`).
3. The card says why a red ghost can't go (`gizmo_why`).
4. Left click on a placed gizmo hits it with a moving gizmo in hand (`aims_gizmo`): yours come back.
5. Hold place with a Conveyor and sweep to lay a line (`_lay_belt`, `Config.HOLD_BELT_EVERY`).
6. Belts, Elbows and Pinwheels may lie in the ring beside a base (`Match.can_place_at`).
7. The gizmo in hand, or pinned, traces the whole contraption in gold (`GizmoArcs.chain`).
8. Learn to Play: a backwards belt under the Moon Cheese gets a note on taking it back and turning it,
   and is turned for you after about 20 s (`TutorialGuide.wrong_way`, `WRONG_POLLS`).
9. Builder kit: three conveyors.

### Playtest by hand

- Aim at the near half of a floor square with a belt: it still runs the way you look. Press C: it turns.
- Hold right mouse with belts and sweep the view along the floor toward base: a line.
- Lay a belt the wrong way, left click it: it comes back.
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
