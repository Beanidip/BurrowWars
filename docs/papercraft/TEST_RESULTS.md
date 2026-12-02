# Papercraft overhaul: test results

Measured on 2026-12-02 in the cloud session.

**The fps numbers are relative only.** This machine has no GPU, so Godot 4.7.2
(GL Compatibility) ran on llvmpipe, a CPU software rasterizer, under Xvfb at
1280x720. Software rendering punishes per-pixel shader work and shadow maps
far more than a real GPU does. Read the numbers as "what got more expensive",
not as the frame rate players will see.

## Gameplay and regression tests

| Suite | Result |
|---|---|
| Unit tests (`tests/test_runner.tscn`, headless) | **1445 checks, all pass** (4 checks of the old presentation were updated: scrap picture texture, per-block shading tags, hat pixel position at 2x, rat card flip) |
| Controller tests (`tests/pad_runner.tscn`) | **PASS, 0 failed** |
| Play-through smoke test (`tests/smoke_runner.tscn`, Xvfb) | 4 failed; **the same 4 fail on the pre-overhaul commit 69c17cf** (mouse microvoxel add, pantograph paste x2, dozer mouse aim: input timing under Xvfb). No new failures. |
| Rat views, hats, results screen (targeted) | pass |

Gameplay code is unchanged:
- collision, digging, microvoxels and chiselling
- classes, abilities, gear and modes
- the network protocol

The only hook added to `VoxelWorld.set_block` marks a texture layer dirty when
the world is visual. It never runs on a headless server.

## Performance (showcase rig, llvmpipe)

`tests/dev/paper_showcase.tscn`, the same seed and cameras for every run.

| Shot | Before (69c17cf) | After | After, sun shadows off* |
|---|---|---|---|
| 01_base_third | 6 | 6 | 6 |
| 02_surface_first | 13 | 4 | 6 |
| 03_cut_cliff | 15 | 5 | 10 |
| 04_materials | 23 | 11 | 12 |
| 05_tree | 24 | 7 | 11 |
| 06_mushroom | 16 | 6 | 10 |
| 07_water | 15 | 6 | 9 |
| 09_tunnel | 15 | 7 | 12 |
| 10_rats | 23 | 12 | 8 |
| 11_mining_chips | 23 | 12 | 8 |
| 12_sky | 23 | 6 | 1 |

\* The shadows-off column was measured before the far-lookup skip went in, so
compare it with the near shots (02 to 09). Wide shots (10 to 12) gained from the skip
instead. Single-frame readings on llvmpipe are noisy (about ±2 fps), and shot 12
follows a big camera jump.

What costs what:
- **Sun shadows** are roughly 40% of frame time on llvmpipe. They are cheap on
  any GPU, but should still get a Video setting (see REMAINING.md).
- **Terrain fragment work**: 12 neighbour lookups for AO and corners,
  corrugation, and paper sheets. Lookups are skipped beyond 70 m, which gained
  up to 70% on wide shots (shot 10: 7 to 12 fps).
- **Clouds**: large alpha-tested cards. Overdraw is noticeable only in
  software rendering.
- **Rats**: 144 px frames, 4x the texels of the old 72 px frames. They are
  mipmapped, and the memory is about 3 MB per class and team.
- **Block-grid textures**: 2 x 1 MB (R8, 128x128x64). Changed layers are
  re-uploaded at most every 0.12 s.

## Screenshots

Under `docs/papercraft/screens/`:
- every showcase shot after the overhaul
- `compare_*.jpg` side by side with the same camera before it

Regenerate them with:

    OUT=some/dir xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tests/dev/paper_showcase.tscn
