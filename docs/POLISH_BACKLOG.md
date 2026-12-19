# Polish backlog

A read-only audit of `a1-sauce` (version 2.4.1, HEAD `f165ac9`, 2026-12-19) against
`GAMEDEV_AGENT_TRANSLATION_LAYER.md`: its cost tiers (🟢 low, 🟡 medium, 🔴 high), the Godot 4
Compatibility-renderer rules and the game-feel standards. Nothing in the game was changed to
write it. `docs/PERF_AUDIT.md` holds the measured frame times; this list does not repeat them.

## What already meets the standard

Checked in the code, so nobody rebuilds it:

| Standard | Where it lives |
|---|---|
| Coyote time 100 ms, jump buffer 120 ms, action buffer 120 ms | `Config.COYOTE_TIME`, `JUMP_BUFFER`, `ACTION_BUFFER`; `Rat`, `PlayerController` |
| Trauma-squared shake, FOV punch, a 0–150% knob, Reduced motion | `CamFeel`, `Config.FEEL`, `SHAKE_*`, `FOV_PUNCH_*` |
| Hitstop, 35 ms, own screen only | `PlayerController._hitstop` (bonk dealt or taken, Ground Slam, the block you break, clip, sneeze, Vault Save) |
| Pooled paper bursts, merged per frame | `MatchView._burst_one` (20 `CPUParticles3D` in a ring) |
| MultiMesh for repeated props | blob shadows, paper props, backdrop, crumb trail, tape, crumples, stash heaps, belt ripple |
| Tilt-shift under the HUD, off on Potato | `DioramaBlur`, `tilt_shift_diorama.gdshader` (`hint_screen_texture`, 9 / 5 / 0 taps) |
| Shader rules | No `SCREEN_TEXTURE`, `DEPTH_TEXTURE` or `discard` in any of the 20 shaders |

## Quick wins (🟢)

1. **Hitstop freezes the camera only.** `PlayerController` pins `cam.position` for 35 ms; the
   rats in the hit keep animating, so the freeze reads as a camera hitch more than an impact.
   Hold the two sprites' animation and squash for the same beat (looks only, no tick stalls).
2. **Squash has no overshoot.** `RatSprite._paper` eases `_squash` back with `move_toward`
   (`SQUASH_BACK` 9.0), so a landing settles flat. A damped spring (one small overshoot) is the
   same cost and reads rubbery. The spring pad already wobbles (`GizmoJuice.spring_squash`).
3. **No camera feel on launches.** `Config.FEEL` has no row for `spring`; a spring, wall spring
   or Super Spring throwing you gives no trauma and no FOV kick. The clip and the sneeze do.
4. **`comic_burst` allocates per call.** A new `Sprite3D` and `Tween`, freed 0.4 s later
   (`match_view.gd:1549`). A TNT chain makes one per blast. Pool 8 and reuse.
5. **TNT smoke puffs allocate per call.** A new `CPUParticles3D` and `Gradient` each, freed by
   a 2 s timer (`match_view.gd:1522`). Same chain reaction, same fix: a ring pool, one shared ramp.
6. **Tilt-shift reads the centre texel twice.** `c` and `plain` are the same
   `texture(screen_tex, uv)`. Reuse the first: 10 → 9 and 6 → 5 reads a pixel.
7. **Colour uniforms without `: source_color`.** 17 `vec3` colour uniforms in six shaders (and 2 more in the probe copy, `assets/shaders/probe/terrain_before`):
   `paper_flat` (3), `paper_sky` (7), `terrain`, `terrain_lite`, `terrain_smooth` (2 each:
   `bounce_color`, `sky_fill`), `fx_hue` (`block_rgb`). Adding the hint changes how the value is
   read, so each needs its numbers re-picked by eye. Do it shader by shader with a screenshot.

## Medium passes (🟡)

1. **Confetti and scraps as one MultiMesh.** The burst pool is 20 emitters, each its own draw
   and its own CPU particle sim. One `MultiMeshInstance3D` of quads with per-instance colour,
   stepped in one loop, is one draw call for every scrap on screen and no emitter restarts.
   Biggest win in a Menagerie raid or a Cluster TNT chain.
2. **Papercraft terrain shader on integrated GPUs.** `terrain.gdshader` is 588 lines with four
   loops (a 3×3 neighbour scan and two detail loops). Potato, Smooth and Lite never compile it,
   so Potato parity holds; on "high" it is the costliest pixel in the game (`PERF_AUDIT.md` §13).
   Fade the detail loops out by distance as the translation layer asks of any 🔴 effect.
3. **Dither fade for things between the camera and your rat.** Third-person camera blockers
   have no fade. A 4×4 Bayer dither fade costs no blending and no sorting.
4. **Projectile trails.** Each thrown thing makes its own `CPUParticles3D` trail
   (`match_view.gd:264`, `:581`). Off on Potato already; a small pool covers the other presets.
5. **Hitstop length by weight.** Every beat is 35 ms. The style guide allows 30–50 ms; a slam
   or a home-run bonk could hold longer than a tap.

## Refactor later

1. **`match_view.gd` (1,695 lines) and `player_controller.gd` (2,209).** The effect table in
   `_on_fx` is one long `match`. A data table (kind → burst, sound, feel) would let the feel
   numbers live with `Config.FEEL` and be tuned without code. See `docs/CODE_REVIEW.md`.
2. **Four hitstop constants with one value.** `CLIP_HITSTOP`, `HIT_HITSTOP`, `SAVE_HITSTOP`
   and `SNEEZE_HITSTOP` are all 0.035. One table keyed by effect, beside `FEEL`.
3. **Feel code inside `PlayerController`.** `_hitstop`, `_punch` and `hit_beat_for` belong
   with `CamFeel` so a spectator camera or a replay can use them.
4. **A shader linter in the gate.** Nothing stops a Godot 3 `SCREEN_TEXTURE` or an opaque
   `discard` from landing. (Phase 4 of this session adds one.)
5. **A bot navigation soak in the gate.** The smoke test plays one match; nothing asserts bots
   keep moving on every arena. (Phase 4 adds a short one.)
