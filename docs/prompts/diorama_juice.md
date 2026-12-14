# Burrow Wars: "living diorama" juice pass (drop-in placement + stepped VFX)

Work on a new branch `feat/diorama-juice`, cut from `feat/printer-style-pass` (or from `a2-sauce`
once that branch is merged in). Do NOT commit or push to `main`.
Read `CLAUDE.md`, `docs/DEV_GUIDE.md` and `docs/STYLE_GUIDE.md` (three-beat juice, photosensitivity,
Potato budget) before changing anything.

This is a **look and sound only** pass. No gameplay rule, timing, hitbox or network message
changes: the block or gizmo exists on the server the instant it is placed, exactly as today.
Only how clients *show* it changes.

## 1. Drop-in placement overshoot
When a player (or bot) places a gizmo, a building block or a stone wall/patch, the view shows it
dropping into place instead of popping in.

- **Beat 1 (anticipation, ~0.08 s):** the piece appears about 0.35 blocks above its cell (a few
  "inches" at rat scale) and falls with an ease-in.
- **Beat 2 (pop):** on contact a hollow cardboard **THOCK** (a new short sound; a low card thump,
  not a click), a squash to about 115% wide / 85% tall.
- **Beat 3 (settle, ~0.12 s):** one small stretch-back bounce to 100%, plus a tiny puff of chalk
  dust (4 to 6 pale particles from the existing burst pool in `match_view.gd`
  `_burst` / `BURST_POOL`; no new emitters).
- Total under 0.25 s so building never feels slow. Rapid placing (holding the button, Builder
  `Patch 3x3`) must stay smooth: cap simultaneous drop animations (e.g. 12), and for multi-block
  placements animate the group as one drop with one THOCK and one puff, not one per block.
- **How:** blocks and most gizmos are drawn by the chunk mesher, which has no per-block node to
  animate. Use a short-lived proxy: when the client sees the "place" event (`match_view.gd`
  near the `"place":` branch around line 1040), spawn a pooled proxy mesh of that block/gizmo
  (reuse the shared model lists: `PrinterModel`, `MachineModels`, `PawProps` / block colours)
  that does the drop, and hide the real cell for those ~0.2 s (or draw the proxy just over it).
  Free-standing gizmo nodes (cannon, crane, sentries etc.) animate their own root instead.
- The local player's own placement plays at once (client-side, no wait for the server); other
  players' placements play when the snapshot arrives.
- Potato: keep the drop and squash; skip the dust puff.
- Respect the existing "Quick Tips"/reduced-motion style settings if a reduced-motion option
  exists; if not, add a **Reduced motion** toggle in Settings > Display that turns the drop and
  squash off (sound stays).

## 2. VFX on twos and threes (stepped 12 to 15 FPS)
Gameplay, camera and rats stay fully smooth. Selected hand-made effects update their animation
on a stepped clock so they look like stop-motion.

- Add one shared helper, e.g. `scripts/core/stepped_time.gd` (`class_name SteppedTime`):
  `SteppedTime.now(fps := 12.0) -> float` returns time snapped down to 1/fps steps, and
  `SteppedTime.snap(t, fps)`. Put the default rate in `config.gd` (`VFX_STEP_FPS := 12.0`).
  Every effect below reads its animation time through this helper; no effect keeps its own timer.
- **Apply it to:**
  - **Paper Shredder Blizzard** falling strips (`office_events_view.gd`): snap the strip
    positions/rotations to the step clock.
  - **Cardboard explosion puffs and paper-break bursts** (`match_view.gd` burst pool):
    `CPUParticles3D` has `fixed_fps`; set it to `VFX_STEP_FPS` (with `fract_delta = false`) on
    the pooled emitters.
  - **Printer teleporter origami fold, scan bar and print-out** (`teleporter_view.gd`,
    `RatSprite` fold/unfold): drive the fold progress from the snapped time so the folds click
    from pose to pose. The trip still takes exactly `Config.TELE_FOLD` etc.; only the drawing
    is stepped.
  - Optional if they look good: the drop-in chalk puff from part 1, the Dog Sniff nose bob,
    Express confetti.
- **Do NOT step:** rat movement, camera, cheese or projectile positions, HUD, crosshair, chalk
  path previews, anything the player aims with.
- Photosensitivity: stepping must not create flicker. Nothing may visibly flash or toggle; at
  12 FPS a moving shape is fine, a brightness change every step is not.
- A setting is not needed, but keep one constant (`VFX_STEP_FPS`, 0 = off/smooth) so it can be
  tuned or switched off.

## Verify
- `tools/check.sh --fast` passes. Do not run the full 19-minute gate.
- Unit tests: `SteppedTime` snapping; placing a block still creates it instantly on the server
  (drop is view-only); group placement plays one THOCK; Reduced motion turns the drop off.
  Register new tests in both lists in `tests/test_runner.gd`.
- Short screen captures or frame strips (dev rigs, xvfb + opengl3) of: a gizmo dropping in, a
  3x3 patch, the blizzard, a TNT puff and a printer trip, at Papercraft and Potato.
- No more draw calls or frame time than today in the 16-bot benchmark (`docs/PERF_AUDIT.md`).
- Add the THOCK sound to the sound list in the docs (placeholder is fine if marked).
- Update `docs/STYLE_GUIDE.md` (drop-in rule, stepped-VFX rule and the list of what is and is
  not stepped), `docs/DEV_GUIDE.md` and `CHANGELOG.md` in the same commit.
- Reply with the frame strips and anything you chose not to step.
