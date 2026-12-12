# Code review: what `printer` added over `a1-sauce` (fixed on `printer2`)

Reviewed 2026-12-12 on `printer2`, cut from `printer` at `e767287`. Three read-only reviews
covered:

- **A:** the transport gizmos (Zip-Line, Desk Fan, Scissor Grabber, Sticky Hand).
- **B:** multiplayer.
- **C:** views, bots, loading and the Showroom.

A finding was fixed only once a test showed it. The test was written first, failed, then passed
after the smallest fix that would do. Every fix is on `printer2`. `printer` itself is unchanged.

Checks run for every group: the new test, the existing tests of each system it touched
(`BW_TEST=<name>`), then `tools/check.sh --fast`. Not run: the full gate (about 19 minutes), any
render pass, or a live host plus client session. Multiplayer fixes were checked through the
headless `NetServer` / `NetClient` paths the tests already use.

## Commits

| Commit | What |
|---|---|
| `9c3fbd0` | Track the moon route playtest rig's `.uid` |
| `0bc5efd` | Stranded deliveries, guard bots, spring pad, belt ripple, Showroom leak, origami sink |
| `bf14648` | Zip-Line: respawn, rider rules, jammed twine, orphans, client double jump, line cap |
| `3951e47` | Fan, Grabber, Sticky Hand: ceilings, gates, held cheese, client fan streams, stall fade, skid |
| `4b4c6bd` | Views: calm wind-up keys, far zip-lines not drawn, stash sweep spread out |
| `e50a9e3` | New: bots ride their own team's clotheslines |

## Findings

Severity: **High** breaks a rule of play or can be abused; **Med** visibly wrong or a real cost;
**Low** cosmetic or rare.

| # | Sev | Finding | Where | Fix | Status |
|---|---|---|---|---|---|
| A1 / B2 | High | Respawn, send-home, lava send-home or a player taking over a riding bot left `rat.zip` set, so the next tick put the rat back on the line (a rider was immune to lava's send-home) | `Match.respawn`, `send_home`, `MenagerieSystem._send_home`; `ZiplineSystem._step_line` | They call `zip.dismount(rat)` first | Fixed `bf14648` |
| A2 | High | Rider rules were checked only at boarding: a rider could grab the Giant Cheese Wheel, climb into a cannon, or be mounted while being printed | `ZiplineSystem._step_line`, `_can_ride`; `SiegeSystem.try_climb_in` | Rules checked every tick; `printing` refuses; a cannon refuses a rider | Fixed `bf14648` |
| A3 | High | Line of sight was checked only at placement, so riders and cheese passed through blocks built across the twine later | `ZiplineSystem.on_block_changed`, `_place_rat` | Pins jam at a block on the twine and drop what they carry there (`_blocked`, `BLOCK_AHEAD`); a rat's own Team Gate lets it through | Fixed `bf14648` |
| A4 | High | Cheese moving up into a ceiling ended inside the block, and the stuck rule lifted it out through the top (fans, springs and tosses could post cheese through roofs) | `Match._step_pickups` | Rising cheese stops under a solid cell | Fixed `3951e47` |
| A5 | Med | Arms and fans read raw block ids, so they worked through a Team Gate holding a ladder, belt or highway | `RubeSystem._in_zone`, `reach_from` | New `RubeSystem.walled()` (solid or gated) used everywhere | Fixed `3951e47` |
| A6 | Med | Cheese held by an arm (`p.rig`) was fired by cannons and counted as an Express gizmo by blasts and grenades | `SiegeSystem.barrel_cheese`, `Match.blast`, `impulse_blast` | Held cheese is skipped | Fixed `3951e47` |
| A7 | Med | `clear_orphans()` (Free Build quick-load) dropped the lines but left rats and cheese tagged to them, frozen in mid-air | `ZiplineSystem.clear_orphans` | Every rider is let go first | Fixed `bf14648` |
| A8 | Low | A fan overwrote a stalled Express Moon Cheese's fade countdown, so it vanished with no fade | `RubeSystem._touched` | Only resets the idle timer for cheese not in Express State | Fixed `3951e47` |
| A9 | Low | An Angle Spring's skid brake survived the hand-off to a belt, zip-line, cannon or another spring, cutting the next gizmo's throw short | `Rat.spring_skid`, `Pickup.skid` | Cleared by `CheeseExpress.touch` / `touch_belt`, `_mount` and `try_climb_in` | Fixed `3951e47` |
| A10 | Low | Some transport tests claimed more than they checked (the Moon timer reset, ceilings, gates) | `tests/test_runner.gd` | `rube_rules_hold`, `skid_ends_at_the_next_gizmo`, `zipline_rules_hold` cover them | Partly: two Sticky Hands taking turns on one rat is still untested |
| B1 | Med | Clients never re-measured Desk Fan streams after the ground changed, so their own rat rode streams the server no longer had (a dedicated server could strike them for it) | `Match._tick` replica branch | `rube.step(dt)` runs on replicas | Fixed `3951e47` |
| B3 | Med | The double jump after letting go of a line existed only on the host; online players got a Ground Slam | `NetClient.on_kick` | `ZiplineSystem.told()` gives the client its double jump back | Fixed `bf14648` |
| B4 | Med | No cap on lines per rat (Free Build: about 15 a second), and every line rides in every snapshot | `ZiplineSystem.try_place` | `ZIP_MAX_LINES` 3 per rat, 12 in Free Build | Cap fixed `bf14648`; still resent every snapshot (open) |
| B5 | Low | A stalled Express Moon Cheese's fade never reached clients | `NetServer._snapshot`, `NetClient._apply_pickups` | Sixth pickup field carries `moon_idle` | Fixed `3951e47` |
| C1 | High | Guard bots stood by a stranded Express cheese for the rest of the match, and no bot of that team would pick it up | `BotBrain.delivery`, `_pick_cheese` | `EXPRESS_STALL` 8 s with no new gizmo: `CheeseExpress.stalled`; bots stop guarding it and may carry it | Fixed `0bc5efd` |
| C2 | Med | `ZiplineView` rebuilt every line on the map every frame | `ZiplineView._process` | Lines over `DRAW_FAR` 48 blocks from the camera are skipped; the pickup lookup is built only when drawn | Fixed `4b4c6bd` (near lines still rebuild each frame) |
| C3 | Med | Laying belts toward a line re-lit the whole line at about 4.5 Hz (style guide: at most 1 Hz) | `GizmoJuice.on_fx` "belt_snap" | A cell lit in the last second is left alone | Fixed `0bc5efd` |
| C4 | Low | The spring's pop-up pad climbed 1-3 blocks and showed on wall and angle springs | `GizmoJuice` spring pad | Keeps its rest height; floor springs only | Fixed `0bc5efd` |
| C5 | Low | The Showroom leaked 20 `Automaton` nodes per match | `MatchView._showroom` | Freed after building the model | Fixed `0bc5efd` |
| C6 | Low | The Wind-up Decoy's key spun up to about 7 turns a second; the style guide says urgency grows, it does not speed up | `WindKeyView`, `MenagerieView` | Spin capped at half a turn a second; the key grows 1.5x as the fuse runs down | Fixed `4b4c6bd` |
| C7 | Low | The stash sweep read 3,969 cells in one frame every 0.5 s | `GizmoJuice._stash_fill` | One layer (441 cells) per call | Fixed `4b4c6bd` |
| C8 | Med | Guard bots built dirt stairs or pillars up to a delivery in the air | `BotBrain._guard_delivery` | Guards keep to their own level (`BOT_GUARD_STEP`) | Fixed `0bc5efd` |
| C9 | Low | The origami card never took its hop or slipped into the printer's slot | `RatSprite._paper` | The sink applies to the folding copy | Fixed `0bc5efd` |

### Smaller notes from the reviews (not fixed)

| Note | Why left |
|---|---|
| The `route_alert` effect goes to both teams (only its sound is filtered on the client) | It carries only the cell the enemy just built on. Same pattern as the existing ping effect. In `docs/KNOWN_ISSUES.md` |
| A player joining mid-printer-trip sees the rat stand on the scanner, then pop out at the exit | Cosmetic, 1.5 s at most. In `docs/KNOWN_ISSUES.md` |
| The ninth warm-up name, "Clothesline", lands on the origami model | Log label only |
| The stash heap's material is not warmed up | Possible one-time shader compile on Compatibility; not seen |
| Team score can pass the goal ("9 / 8") | Already in known issues; cosmetic |

### Looked wrong, but intended

- An enemy touching a hanging Moon Cheese knocks it off the pin.
- A blast does not knock a rat off a line; only a stun or a grab does.
- Rats carrying ordinary cheese may ride a line; only the printer refuses cheese.
- Closed loops (lines head to tail, a ring of arms) keep a Moon Cheese alive. Riding never counts as stalled.
- Menagerie machines ignore fans, hands and lines.
- The loading reorder cannot hang. The mesher's new data is thread-safe.

## Added for fun

**Bots ride their own team's clotheslines** (`e50a9e3`). `BotPath` adds a `"zip"` move from the
cell under a friendly Start Anchor to where a rider lands, costing `ZIP_COST` plus a quarter per
block of span. `BotBrain` walks there, hooks on with `try_board`, lets go of control while
`rat.zip >= 0` and picks its path back up on landing. A bot never boards the other team's line,
and never while hauling the Giant Cheese Wheel (`heavy`). Test `bots_ride_ziplines`: a lava moat
under the twine, the bot plans the ride, boards and lands past the moat.

## Follow-up: bots that work with their team

After the review, bots were made team-friendly and a little smarter:

- **One rule for what a bot leaves alone:** `Match.bot_spares(cell, team)`. It covers anything a
  teammate player built, the block it stands on, the block a gizmo or clothesline pin of theirs
  is fixed to, the team's machines and the colony's sentries. Before this, only the built block
  itself was spared. A bot could dig the floor out from under a teammate's trap or highway, chew
  a teammate's wall with a wide dig, lay a spring into a teammate's floor, or break a clothesline
  pin (pins weren't recorded as player-built at all).
- **Teammates' holes stay open:** player paw digs are recorded (`Match.dug_team`). Bots don't
  pillar, stair or bridge into them unless they are stuck there, and planned routes price
  filling them at 40.
- **Straight runs:** on a planned route over open ground a bot heads for the furthest waypoint it
  can walk to in a straight line (up to 10 ahead) instead of stepping along the grid.
- Tests: `bots_spare_teammates` (also in the fast gate), `bots_walk_straight`.

