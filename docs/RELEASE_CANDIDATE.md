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

**Settings > Display > Graphics: Low / Medium / High** (applied live):

| | High | Medium | Low |
|---|---|---|---|
| Shadows | 2 splits, 70 blocks | 1 split, 45 blocks | off |
| Paper relief (fluting, fibres, bump) | full | 60% | off |
| Corner shading and cut lines | to 70 blocks | to 40 | to 22 |
| Paper flowers | yes | yes | no |
| Machines drawn to | 70 blocks | 55 | 40 |

Together with the existing 3D resolution slider this is the main knob for
slower machines. (`scripts/core/graphics.gd`, new `detail_scale` and
`near_grid` uniforms in `terrain.gdshader`.)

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
