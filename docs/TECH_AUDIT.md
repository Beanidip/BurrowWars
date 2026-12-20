# Burrow Wars tech audit: what fits the papercraft look

A game tech audit (rendering, audio, animation, game feel, world-building and performance) of
Burrow Wars at `claude/project-thread-vr6hjs` (main `c651db1` plus the test gate and the gizmo
juice pass, 2026-12-20), checked against the 17-category technique catalog. It asks one question:
which techniques would make the desk-drawer papercraft diorama look and feel better, within the
Potato budget? Code wins over this page. "Polish backlog" below means `docs/POLISH_BACKLOG.md` on
branch `docs/polish-audit` (not merged yet).

The first three items are built on branch `claude/project-thread-7l7gnx`. The rest are ranked
suggestions, nothing changed.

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

1. **One colour grade for everything** (Post-processing). The warm saturation lift lives only in
   the terrain shaders (`saturation` 1.15 to 1.22 per look), so rats, machines, props, pickups and
   the sky are not graded. Move it to one place, such as `Environment.adjustment_saturation`, or
   one value that every paper shader reads. Check both renderers, and keep it at or below 1.22.
2. **Warmer shade** (Lighting). In the baseline shots the gate's shadow on a team-blue floor
   reads as cold navy, close to black. A papercraft set's shade is a soft lavender-brown. Try a
   lower `shadow_opacity` (0.86 now) or a warmer `ambient_light_color` (lavender 0.68, 0.68, 0.86
   now), judged by screenshots of all four levels.
3. **`source_color` on the 17 colour uniforms** (Materials). Polish backlog quick win 7, listed in
   `tools/shader_lint_baseline.txt`. Re-pick each value by eye, one shader at a time.
4. **Soft edges on alpha-cut cards** (Anti-aliasing). Flowers, tufts, trees and rat cards are
   alpha-scissor with no MSAA or FXAA, so their edges shimmer as the camera moves. Alpha to
   coverage (`alpha_antialiasing_mode`) costs nothing extra where MSAA is on; offering FXAA as an
   option on Papercraft is one setting.

## High-impact upgrades (medium to high effort)

5. **An inked cut edge on Lite and Smooth terrain** (Materials, Value hierarchy). Papercraft
   draws a fold line on block edges, but on Lite (the default) and Smooth, far hills read as
   generic voxels. A darkened edge from `fract(world_pos)` in `terrain_lite` and `terrain_smooth`,
   fading by distance, costs a few instructions and no texture.
6. **Ambience beds** (Audio). `docs/SOUND_LIST.md` already wants `amb_surface` (breeze, paper
   rustle, distant birds) and `amb_cave` (drips, a low room tone), crossfaded by how deep the
   camera is. It needs recorded or commissioned loops; synthetic ones would sound cheap.
7. **Secondary motion on rat cards** (Animation). `rat_rim.gdshader` already has a vertex stage.
   A slight idle breathing flex, and ears that lag a turn or a landing, would make the flat cards
   feel like paper puppets. Stepped on twos to match the rest.
8. **Dither fade for camera blockers** (Rendering, Readability). Polish backlog medium 3. In third
   person, walls between the camera and your rat hide it. The 4x4 Bayer fade in the
   `exp/papercraft-shader-zoo` branch is ready to bring over (alpha scissor, no blending).
9. **Terrain detail fade by distance** (Performance). Polish backlog medium 2: the Papercraft
   terrain shader's detail loops are the costliest pixels in the game. Fade them past about 40
   blocks.
10. **Pooled projectile trails** (VFX, Performance). Polish backlog medium 4: each thrown thing
    makes its own `CPUParticles3D` trail. A small ring pool like the one above.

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
