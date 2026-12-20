# Burrow Wars tech audit: what fits the papercraft look

A game tech audit (rendering, audio, animation, game feel, world-building and performance) of
Burrow Wars at `claude/project-thread-vr6hjs` (main `c651db1` plus the test gate and the gizmo
juice pass, 2026-12-20), checked against the 17-category technique catalog. It asks one question:
which techniques would make the desk-drawer papercraft diorama look and feel better, within the
Potato budget? Code wins over this page. "Polish backlog" below means `docs/POLISH_BACKLOG.md` on
branch `docs/polish-audit` (not merged yet).

Built so far on branch `claude/project-thread-7l7gnx` (PR 1): the three items in the first table,
then quick wins 1 and 2 and upgrades 5, 6 (footsteps and clicks) and 7 (breathing and leaning;
marked **Built**). The rest are ranked suggestions.

## Project profile

| | |
|---|---|
| Engine | Godot 4.7.2, GDScript. **Compatibility** renderer (OpenGL 3) on Linux, web and mobile; **Mobile** renderer on Windows (`project.godot`). Every shader must compile on both |
| Platforms | PC first (Windows exe, Linux), a web build, a Steam friends branch. Potato (integrated graphics) is the floor, so no effect may skip `Graphics` levels |
| Art direction | Stylised desk-drawer papercraft: kraft cardboard, cream paper, felt, tape, twine. Rats are flat paper cards with a warm rim. Stop-motion "on twos" VFX (`SteppedTime`, 12 fps). Warm sunlit saturation, kept at or below 1.22 |
| Genre and scenes | Third- and first-person multiplayer voxel arena (cheese races, Capture the Cheese, Menagerie defence with nights). Outdoor islands with a painted sky and sea, plus dug tunnels and caves |
| Already present | Painted sky, backdrop rings, depth or exponential haze, cascaded sun shadows (2 / 1 / 0 splits), baked corner shading, blob shadows on Potato, rim light on rats and cheese, glow crystal halos, tilt-shift "diorama blur", hitstop by weight, damped squash and stretch, CamFeel trauma shake and FOV punch, drop-in placement, crumpled-paper damage, a one-draw scrap pool, pooled paper bursts, shader warm-up, a shader linter and a bot soak in the gate |

## Built on this branch

| # | Technique (category) | Why it fits Burrow Wars | How it is built |
|---|---|---|---|
| 1 | **Wind sway and brush-aside** (Foliage, Animation) | The 260 felt flowers and paper grass tufts were stiff cards. Paper cut-outs on wire stems that nod in a breeze and bend as a rat runs through make the island feel alive and show where rats have been | `paper_flower.gdshader` (vertex-only): the card's top sways on the stepped 12 fps clock with its own phase from where it stands; the 8 rats nearest the camera (within 30 blocks) bend it aside smoothly. Same 7 draw calls as before. `PaperProps.sway_material`, `pushers_for` |
| 2 | **Paper motes in the air** (Atmosphere, VFX) | A craft table in sunlight has dust and paper fibre hanging in the air. Tiny tumbling flecks of cream paper, kraft and card catch the sun as they turn and give the empty air depth, without touching the clear centre of the screen | `PaperMotes`, one `MultiMeshInstance3D` and `paper_motes.gdshader`: no CPU work a frame. Each instance origin is only a seed; the shader drifts, wraps them in a 15-block box round the camera, shrinks them to nothing at the box edges and near the lens, and tumbles them on twos. Lit like the world, so they go dark in tunnels. 96 / 72 / 72 / **0 on Potato**; hidden by Reduced motion and by the `motes` visual switch |
| 3 | **Pooled comic bursts and TNT smoke** (VFX, Performance) | Polish backlog quick wins 4 and 5: each blast made a new `Sprite3D` and tween, and a new `CPUParticles3D` and gradient. A Cluster TNT chain allocated one of each per blast | `MatchView`: a ring of 8 burst sprites (`COMIC_POOL`) and 6 smoke emitters (`SMOKE_POOL`) with one shared ramp, made on first use, reused oldest first, hidden when done |

Test `papercraft_air_and_flowers` (FAST list) covers all three.

## Quick wins (high impact, low effort)

1. **Built (craft models): one colour grade** (Post-processing). The warm saturation lift lived
   only in the terrain shaders (`saturation` 1.15 to 1.22 per look), so machines, tools, gadgets
   and pickups looked a little flat beside it. The three `PaperKit` shaders (`paper_card`,
   `card_lite`, `card_smooth`) now lift theirs by `saturation` 1.12, in the shader, so it is the
   same on both renderers and costs no post pass. Rat cards and the sky stay as drawn (hand-painted).
2. **Built: warmer shade** (Lighting). Ambient is now a warm lavender (0.76, 0.70, 0.84) and the
   sun shadow `Graphics.SHADOW_OPACITY` 0.8 (was 0.86). What it fixed: In the baseline shots the gate's shadow on a team-blue floor
   reads as cold navy, close to black. A papercraft set's shade is a soft lavender-brown.
3. **`source_color` on the 17 colour uniforms** (Materials). Polish backlog quick win 7, listed in
   `tools/shader_lint_baseline.txt`. **Held back on purpose:** the hint changes how both the
   defaults and the colours GDScript sets are read, and the two renderers (Compatibility and
   Mobile) treat it differently, so it can't be converted by formula with confidence. Do it one
   shader at a time with screenshots on both renderers (a Windows build for Mobile).
4. **Soft edges on alpha-cut cards** (Anti-aliasing). Flowers, tufts, trees and rat cards are
   alpha-scissor with no MSAA or FXAA, so their edges shimmer as the camera moves. Alpha to
   coverage (`alpha_antialiasing_mode`) costs nothing extra where MSAA is on; offering FXAA as an
   option on Papercraft is one setting.

## High-impact upgrades (medium to high effort)

5. **Built: an inked cut edge on Lite, Smooth and Potato terrain** (Materials, Value hierarchy).
   Papercraft draws a fold line on block edges, but on Lite (the default), Smooth and Potato, far
   hills read as generic voxels. `ink_edge` in `terrain_lite` and `terrain_smooth` darkens a thin
   band only where a face meets open air beside it (the open-beside bits already baked into
   `UV2.y`), never between flush blocks, at least about a pixel wide so far hills keep their
   outline, a little fainter past 30 blocks. A few instructions, no texture. Strength
   `Graphics.INK` 0.55; the `terrain_grid` visual switch turns it off.
6. **Built (footsteps and clicks), still open (ambience beds)** (Audio). Rats now patter: a soft
   papery pat on grass, felt and dirt, a dry tap on stone, wood and the bases, for your rat and
   the two nearest others (`Footsteps`, `step_soft_1..3`, `step_hard_1..3`). Every button pressed
   clicks like a flicked index card (`ui_click`; the menus were silent). Both synthesised in
   `tools/make_sfx.py`, so recordings can replace them at the same paths. **Also built: the
   ambience beds** (`Ambience`, `amb_surface` / `amb_cave`), crossfaded by depth, very quiet.
   Birdsong is left out: a synthetic bird sounds cheap, so it waits for a recording. Originally: `docs/SOUND_LIST.md` already wants `amb_surface` (breeze, paper
   rustle, distant birds) and `amb_cave` (drips, a low room tone), crossfaded by how deep the
   camera is. It needs recorded or commissioned loops; synthetic ones would sound cheap.
7. **Built (breathing): secondary motion on rat cards** (Animation). Each rat card now swells
   1.8% taller and narrower and back about its bottom edge, slowly, on its own phase
   (`rat_rim.gdshader` `breathe`, `RatSprite.BREATHE`), smooth like the rest of the rat; none with
   Reduced motion or on the printer's origami fold. They also **lean into a run** across the
   screen (the top shears up to `LEAN_MAX` 0.16 of the card's height that way) and wobble back past
   upright once when they stop, on a spring (`RatSprite.lean_for`, `LEAN_HZ`, `LEAN_DAMPING`;
   rat_rim `lean`). Still to do: ears that lag a turn or a landing (needs the ears on their own
   part of the sheet).
8. **Dropped: dither fade for camera blockers.** Checked in the code: the third-person camera
   already pulls in in front of any terrain between it and your rat (`PlayerController` raycasts
   back from the pivot and shortens the boom), and first person is the default, so nothing
   blocks the view for long enough to need a fade. Original note: (Rendering, Readability). Polish backlog medium 3. In third
   person, walls between the camera and your rat hide it. The 4x4 Bayer fade in the
   `exp/papercraft-shader-zoo` branch is ready to bring over (alpha scissor, no blending).
9. **Terrain detail fade by distance** (Performance). Polish backlog medium 2: the Papercraft
   terrain shader's detail loops are the costliest pixels in the game. Fade them past about 40
   blocks.
10. **Dropped: pooled projectile trails.** Checked in the code: the only trail emitters belong to
    Cheese Express and Moon Cheese pickups (`MatchView` `_make_express_deco`, the moon pickup),
    a handful that live for the pickup's life, not one per throw. Pooling them would save
    nothing worth the code.

## Found while building (game feel)

- **Built: out-of-puff feedback** (Game feel). A dash or double jump pressed with too little
  stamina did nothing, which reads as a dropped input. Now the stamina bar pops up and shakes
  briefly and the rat huffs (`StaminaBar.nudge`, `stamina_empty`); `Rat.winded_tries` only
  counts, so movement is unchanged (checked by the test).
- **Built: cheese lands with a plop** (Game feel, Audio). Loose cheese used to just stop. Now a
  fall of 0.4 blocks or more ends in a soft PLOP and a squash that bounces back round
  (`CheeseLanding`, `cheese_drop`), judged from positions so clients get it too.
- **Built: a start bell** (Game feel). A real match began in silence as the loading cover lifted;
  now one desk-bell ding marks it (`GameSession.start_bell_wanted`: not the lobby, Free Build,
  the tutorial or a benchmark).

## Stretch and platform-dependent

11. **A late-afternoon light ramp in long races** (Lighting, World-building). The Menagerie
    already lerps day to night. A slow warm-to-golden sun over a long race would add a sense of
    time. Colours only, so it costs nothing on Potato.
12. **Paper foam at the shoreline** (Water). A cut-paper frill where the sea meets the island,
    as a MultiMesh strip. Only worth it once the sea is seen up close more often.

## Pipeline conflicts to keep in mind

- **Two renderers.** Windows uses Mobile, everything else Compatibility. A post effect that
  only one of them has (glow, adjustments, SSAO) can make the Windows build look different from
  the others. Check every look change on both.
- **MSAA versus alpha scissor.** MSAA is off everywhere (`apply_graphics`). Alpha to coverage only
  helps where MSAA is on, so turn on both or neither.
- **Stepped motion, smooth brightness.** Anything new that is stepped must keep its brightness
  smooth (`docs/STYLE_GUIDE.md` 4b), or the stepping reads as flicker.

## Categories skipped, and why

Ray tracing, SSR, SDFGI, VoxelGI and SSAO are not in the Compatibility or Mobile renderers, and
matte paper does not need reflections. Virtual geometry and LOD do not apply, because terrain is
voxel chunks with a draw distance. Water is already a paper look, and world-building is covered by
`docs/ARENAS.md`. Performance measurements are in `docs/PERF_AUDIT.md`, and game feel (hitstop,
squash, shake, coyote time) is already at the standard (polish backlog, "What already meets the
standard").
