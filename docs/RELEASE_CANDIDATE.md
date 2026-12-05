# Release candidate: the `stable` branch

`stable` is `MM-paper` (Mechanical Menagerie + the papercraft look + the
toolbelt controls) after a review of everything that changed since `main`
(59 script and shader files, about 6,500 lines), aimed at performance and
stability.

## What was measured

`tests/dev/perf_bench.tscn` (frame time, draw calls, Menagerie step costs)
and `tests/dev/menagerie_soak.tscn` (now also prints any tick over 8 ms and
where its time went).

| | Before | After |
|---|---|---|
| Game logic, 80 machines (headless) | about 7.5 ms a frame, the AI ~3 ms | the same: logic was never the main cost |
| Draw calls, 77 machines on screen | ~2,080 | ~1,650 (eyes / halos now limited too) |
| Worst tick at nightfall | 8-14 ms for about a second | under 5 ms |
| Ticks over 8 ms in heavy raids | steady bursts | occasional |
| Terrain grid upload while blocks change | the whole 1 MB grid every 0.12 s | only the changed 16 KB layers |
| HUD errors printed | ~10 a frame (a missing-meta lookup) | none |

The lag in play was mostly **rendering** (the papercraft terrain shader,
shadows, many small machine meshes) plus the error spam and the
terrain-grid uploads, not the game logic.

## What changed

**Settings > Display > Graphics: Potato / Smooth / Papercraft** (applied
live; Smooth is the default):

| | Papercraft (high) | Smooth (medium) | Potato (low) |
|---|---|---|---|
| Terrain and models | the full paper look (`terrain.gdshader`, `paper_card`, `paper_water`) | smooth flat colours, plain lighting (`terrain_smooth`, `card_smooth`, `water_smooth`) | as Smooth |
| Shadows | 2 splits, 70 blocks, 4096 map | 1 split, 40 blocks, 2048 map | none (see below) |
| Block grid sent to the GPU | yes | no | no |
| Machines' eye lights | 12 | 4 | 0 (the eyes still glow) |
| Glow crystal lights (on the crystals nearest the camera, `CrystalGlow`) | 8 | 4 | 0 (the crystals still glow, with halos) |
| Paper flowers | yes | yes | no |
| Machines drawn to | 70 blocks | 55 | 40 |

Frame time with software rendering (`tests/dev/look_shot.tscn`, the same
view, a stand-in for a slow GPU): Papercraft ~155 ms, Smooth ~100 ms,
Potato ~85 ms with about 45% fewer draw calls.

- The smooth shaders are a handful of instructions a pixel: the block's
  colour (already shaded per side by the mesher), a gentle tint per block,
  darker deeper down, plain sun-and-sky light; lava, glow crystals and
  cheese still glow. No textures, noise, relief or block-grid lookups.
- **Shadow acne fixed**: the terrain mesh had no normals, so the shadow
  lookup couldn't be pushed off each face (normal bias) and faces shadowed
  themselves in stripes. Chunk meshes now carry real normals (worked out on
  the meshing threads) and the sun uses a small bias plus normal bias.
- Potato keeps the sun's shadows technically on but invisible and only 2
  blocks deep (an almost empty shadow pass): with them really off, the
  Compatibility renderer lit distant terrain about a third dimmer and the
  look came out murky.

Together with the 3D resolution slider this is the knob for slow machines.
(`scripts/core/graphics.gd`.)

**Rendering**
- The terrain shader's block grid is a layered texture (`Texture2DArray`):
  a block change re-uploads its own layer, not the whole grid.
- Machines: each moving piece's paper boxes are merged into one mesh;
  parts are looked up once, not by name every frame; fine animation only
  within 40 blocks; eye halos only within 25.
- Effects: puff meshes, the confetti mesh, material and colour ramp are
  built once and shared.

**Game logic**
- The two Menagerie flow fields never rebuild in the same tick, rebuild in
  smaller slices, and only rebuild when the terrain actually changed.
- No list searches per machine per tick.

**Fixes found in review**
- The HUD printed a `get_meta` error ~10 times a frame (the paint swatch on
  toolbelt slots); toolbelt slots now only restyle when something changes.
- The Bulldog's charge still chased rats carrying scrap (the old rule); it
  now only goes for cheese carriers, like the threat rules say.
- Dead code from the controls and combat reworks removed (old hotbar
  fields, the three-strikes path, unused constants).

## Verified

- Full test suite: 1,642 checks, 0 failed. Controller run: pass. Smoke run:
  the same 4 long-standing failures as before (right-mouse microvoxel add,
  two paste checks, the dozer mouse aim), none new.
- Soak (two nights): clean, no errors or warnings during play.
- Screenshots: terrain with dug faces renders as before with the new grid
  texture; machines, HUD and toolbelt as before.

## Hitches after loading and on TNT (`tests/dev/load_lag.tscn`, `tests/dev/tnt_bench.tscn`)

| | Before | After |
|---|---|---|
| Worst frame in the first seconds of a match (CPU) | 100-320 ms, several times | ~11 ms |
| A TNT blast (CPU, one frame) | ~20 ms | ~2 ms |

- **Rat sprite sheets** were built the first time each rat (and each of its
  front, side and back views) was seen: ~750k pixels recoloured to the team
  colour in GDScript, 50-150 ms each. Now every rat in the match has all its
  sheets made behind the loading screen, and the recolouring remembers
  where the team-colour pixels are (the second team's copy only touches
  those).
- **Effect sheets and sounds** were loaded from disk on first use (the first
  explosion's sheet alone: ~16 ms). All of them are now loaded and drawn
  once behind the loading screen.
- **TNT** works out the blocks it will hit when it is placed (and adds any
  block built near it before it goes off); the blast's shape is computed
  once and shared by every TNT.
- **A short buffer**: the match starts running behind the loading screen,
  which lifts once frames have been steady for a moment (at least 1 s, at
  most 4 s), so the first heavy frames of a new match aren't seen.

## Bug sweep (after the Papercraft Lite build)

- **Crash when a machine burst** (reported): the machines' eye lights kept a
  reference to a model that had just been freed (burst, wrecked), and
  assigning a freed object to a typed variable is a hard error in Godot's
  debug build. Fixed, and every other place with the same shape hardened
  (net seats, results-screen cards, machine models).
- `tests/dev/play_check.tscn`: a rendered play-through that leans on the
  newest features (machines spawned at you, pumped till they burst,
  wrenched, bonked, decoys, wind-ups, TNT, a night raid, the Graphics level
  switched through all four looks mid-fight, the Esc menu, the end of the
  match). It reproduces the reported crash on the old code and runs clean
  now, in all three modes.
- **Warnings**: 166 at startup, now none. Real ones fixed (unused
  parameters and variables, an unused signal); the categories this code
  triggers on purpose (integer voxel maths, plain-int block ids, short
  local names, autoload statics) are off in `project.godot`, so the
  debugger's Errors tab shows what matters.
- **Paper Lite**: the team felt's baked "worn corners" showed at every
  block's corner (orange polka dots over a whole base). Removed.
- **Bulldozer prompt** said "mouse aims"; it turns with A / D. Fixed.
- **The 4 long-standing smoke failures** were test bugs: a results-screen
  check pressed W and never let go, so the rat walked on through every
  later step (the chisel add was then refused, rightly, with "A rat is in
  the way", and the paste aimed at the wrong place); and the dozer check
  expected mouse aiming. Smoke now passes in full (104 checks).

## Godot best-practices audit (4.7 docs)

Checked against the 4.7 manual's *Best practices* section (all 12 pages)
and its *Performance* pages.

| Topic | Where we stand |
|---|---|
| Shader compilation stutter | **Fixed.** We use the Compatibility renderer, which has no ubershaders or pipeline precompilation: a material compiles the first time it is drawn. That's why the first wave of machines or the first explosion could hitch. Behind the loading screen, `GameSession._warm_shaders()` now draws one of every machine, sentry, pickup and tool, plus the confetti, puff, burst, smoke and shockwave effects, in front of the camera for a few frames. It removes them before the loading screen lifts. This is the docs' recommended approach for Compatibility. |
| Version control | **Fixed.** `.gitignore` excluded `*.import` files, which the docs say must be committed. Without them a fresh clone re-imports with default settings, and the pixel-art filtering and compression could change. They are tracked now (136 files). A `.gitattributes` keeps text files LF, and the three CRLF files were normalised. `.godot/` stays ignored. |
| Autoloads | Fine. The five autoloads (Log, Config, Inputs, Sfx, Net) are true global systems. Match state lives in the scene tree, not in singletons. |
| Scene and script organisation | Fine. Systems are plain classes with `class_name`, and views are separate nodes that observe the match through signals. Nodes are set up before `add_child`. File names are snake_case. |
| Loading | Fine. Runtime `load()` calls are one-off setup or cached (icons, props, sky). Nothing loads per frame. |
| Many objects | Partly done. Effects share meshes and materials, and machine parts are merged. MultiMesh per machine kind is still the next step for 100+ machines (see below). |
| Transparency | Fine. See-through eye halos are limited to 25 blocks, and the paper glass is used only on small parts. |
| Threads | Fine. Chunk meshing is already threaded, and the scene tree is only touched from the main thread. |

**Godot 4.7.3** is not out yet: the `4.7` branch is at `4.7.3-rc` with no
tag published. The game is pinned to 4.7.2-stable. When 4.7.3-stable ships,
it's a maintenance release (bug fixes only), so updating should mean
swapping the editor and export templates and running the suites.

## Known issues / next steps

1. **Profile on real GPUs.** Only software rendering was available here;
   the Graphics setting is the lever if a machine struggles. A good default
   for laptops may be Medium.
2. The Menagerie flow field is GDScript; in very heavy raids (lots of
   digging and building) it still costs a few ms while rebuilding. Moving
   it to a thread or native code is the next step if needed.
3. The 4 old smoke failures are worth a look before release.
4. The machines are still several meshes each (one per moving piece);
   MultiMesh per kind would cut draw calls further for 100+ machines.
5. Online: the Menagerie snapshot sends every machine every snapshot; fine
   for co-op sizes, worth trimming (only nearby machines) for larger games.
