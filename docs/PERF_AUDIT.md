# Burrow Wars - rendering and CPU performance audit

Audit date 2026-12-09, branch `a1-sauce`. Static read of the code plus a short timing run.
Line numbers are from the working tree at the time of the audit. Another session was
editing scripts in parallel, so a line can have moved by a few places: every quick win
below also quotes the code it changes, so search for that text if the number is off.

Engine facts that shape everything below: Godot 4.7.2, **Compatibility renderer** only
(`project.godot:50-51`, `gl_compatibility` for desktop and mobile). That means: no SSAO,
SSIL, SSR, SDFGI, volumetric fog or glow pipeline to tune; shaders compile on first draw
(no pipeline cache), and every object is drawn with forward lighting, so draw calls and
per-pixel shader cost are the two levers that matter. Rats are not physics bodies and
there is no `CollisionShape3D`, `StaticBody3D` or `Area3D` anywhere in `scripts/`, so
there is no collision rebuild cost at all.

## 1. Summary

1. **Draw calls, not lights, are the biggest CPU-side render cost.** Papercraft race
   (8 rats, seed 4242) draws about 820 calls a frame. 278 of them are the paper flowers
   and grass tufts in `PaperProps` (260 separate `Sprite3D` nodes), 307 are terrain
   chunks, 120 are the sun's shadow pass, 67 are the backdrop trees (140 `Sprite3D`).
   Potato hides the flowers and drops to 411 calls.
2. **Papercraft's terrain shader is the heaviest per-pixel cost.** About 14
   `texelFetch` reads of the block grid per pixel inside 70 blocks, a 10-step parallax
   loop on cut faces and a 9-cell Voronoi. In the timing run Papercraft cost about 40%
   more frame time than Smooth with the same scene.
3. **Menagerie nights scale with machines, mostly on the CPU.** 60 machines took the
   physics step from 1.6 to 7.0 ms a tick: every machine thinks every tick, Hounds count
   their pack in O(N^2), idle sentries re-scan with rays every tick. Each machine model is
   also still 12-20 nodes after `_merge_boxes` (eyes, eye halos, cylinders, cheese,
   health bar and blob stay separate): 60 machines added 220-320 draw calls.
4. **Effects churn nodes.** Every dig hit makes a new `CPUParticles3D` and `QuadMesh`;
   a break makes three systems, a hue-shifted `FxSprite` with a new `ShaderMaterial`,
   and none of the particle systems turn shadows off, so they are drawn twice (main
   pass and sun shadow pass).
5. **The HUD re-lays out text every frame** in three places (`_target`, `_mult2`, and
   two unguarded `add_theme_color_override` calls), even though most of `hud.gd` already
   guards its writes.
6. **Lights are already in good shape.** Only three code paths make omni lights
   (crystal glow pool, Menagerie eye lights, the shader warm-up lamp); none cast
   shadows, all are pooled and capped by the Graphics level. No `SpotLight3D` exists.
   Missing: distance fade, and the crystal pool re-sorts on every block change.
7. **Bots and remesh are the CPU spikes.** Bot route search is budgeted at 240 cells a
   tick, which `config.gd:57` itself estimates at about 4 ms; remesh places up to 12
   chunk meshes in one frame with no time budget and copies 2 MB of grid on the main
   thread for every batch.

### Timing run (llvmpipe software GL, xvfb, 1280x720, 4 shared cores)

Numbers are only good for comparing presets: software GL makes the GPU part huge, and the
machine was shared with another test run. Draw calls and object counts are exact.

| Scene | Frame ms | Physics ms | Draw calls | Primitives | Objects |
|---|---|---|---|---|---|
| Race, Papercraft | 174 | 3.1 | 817 | 425 k | 935 |
| Race, Papercraft, 9 TNT going off | 204 | 3.8 | 833 | 437 k | 955 |
| Race, Smooth | 124 | 3.2 | 754 | 331 k | 872 |
| Race, Smooth, 9 TNT | 133 | 3.8 | 765 | 360 k | 911 |
| Race, Potato | 113 | 4.0 | 411 | 283 k | 524 |
| Race, Potato, 9 TNT | 131 | 4.3 | 415 | 285 k | 536 |
| Menagerie day, Papercraft | 129 | 1.6 | 684 | 102 k | 811 |
| Menagerie night, 60 machines, Papercraft | 186 | 7.0 | 903 | 155 k | 1263 |
| Menagerie day, Potato | 64 | 1.6 | 316 | 77 k | 432 |
| Menagerie night, 60 machines, Potato | 93 | 7.0 | 636 | 106 k | 988 |

Draw calls per part, Papercraft race (each part hidden in turn): terrain chunks (`World`) 307,
`PaperProps` 278, sun shadow pass 120, `PaperBackdrop` 67, rats and the rest about 30.
Menagerie, Papercraft day: `PaperProps` 281, terrain 177, shadow pass 81, backdrop 61.

What the run says: (a) the flowers are a third of all draw calls wherever they are on;
(b) 60 machines add 220-320 draw calls and about **5.4 ms of physics per tick** (1.6 ->
7.0 ms, the same on every preset: it is the Menagerie's minds and bodies, not drawing);
(c) Papercraft costs about 40% more frame time than Smooth for the same view; (d) 9 TNT
going off together adds 10-20% to the frame on every preset (remesh placement, bursts).

No shader compile errors on the Compatibility renderer (`--rendering-driver opengl3`) for
any preset; the only screen-texture shader is `tilt_shift_diorama.gdshader:12`
(`hint_screen_texture`), which Compatibility supports. The bench script lives only in the
scratchpad copy (`tests/dev/audit_bench.gd`), not in the repo.

## 2. Ranked findings

Impact is for a typical mid-range PC at 1080p. "Visual loss" is what a player could notice
after the fix.

| # | Area | Where | What costs | Impact | Fix | Visual loss |
|---|---|---|---|---|---|---|
| 1 | Paper flowers / tufts | `paper_props.gd:10` (`FLOWERS := 260`), `:109-119` | 260 separate `Sprite3D`, about 278 draw calls a frame on every preset but Potato (a third of all calls) | High | One `MultiMeshInstance3D` per texture (7 textures: 4 flowers, 3 tufts) with a billboard material; `_on_block` hides an instance (scale 0) instead of freeing a node | None |
| 2 | Menagerie minds | `menagerie.gd:523-525` (`_think` every tick for every machine), `:1213-1218` (Hound pack loop, O(N^2)), `:2078-2082` (glue pools x machines), `:647-650` (`reroute_t = 0.5`, all start at 0, so a wave reroutes on the same tick) | Measured: 60 machines take physics from 1.6 to 7.0 ms a tick (all presets). Grows with machines squared for Hounds; reroutes bunch up | **High** (MM nights, host) | Think at 20 Hz staggered by `uid % 3`; pack count every 0.25 s; start `reroute_t` at `randf() * 0.5` | None |
| 3 | Papercraft terrain shader | `assets/shaders/terrain.gdshader:257-330` (AO and corner reads, POM loop `STEPS = 10` at `:318-337`), `graphics.gd:26` (`near_grid 70`) | About 14 `texelFetch` per pixel inside 70 blocks, 10-step parallax on cut faces, Voronoi sheets | High (GPU) | `near_grid` 70 -> 40, POM only inside 20 blocks and 6 steps, skip `sheets()` when `detail == 0` | Some (corner shading stops at 40 blocks; fog hides most of it) |
| 4 | Sun shadow pass | `graphics.gd:46-61`, profile `graphics.gd:26-29` | Papercraft re-draws every caster in 2 splits out to 70 blocks into a 4096 atlas; 120 calls in the test scene. All 256 chunk `MeshInstance3D`s cast (`voxel_world.gd:602`) | High (Papercraft), Med (Smooth) | Papercraft 60 blocks; try 2048 atlas with `directional_shadow_split_1 = 0.2`. Turn shadows off on the small effects (quick wins) | None to some |
| 5 | Bot route search | `config.gd:57` (`BOT_PLAN_SLICE := 240`, "about 4 ms"), `bot_brain.gd:1026-1045` | Up to about 4 ms of every 16.7 ms physics tick while any bot is replanning | Med-High (CPU, host) | Slice 240 -> 120 (search takes twice as many ticks) or plan every other tick; longer term run `BotPath` on a worker thread against `VoxelWorld._frozen_copy()` like the mesher | None |
| 6 | Menagerie machine draw calls | `menagerie_view.gd:122-162` (`_box`, `_cyl`), `:400-434` | `_merge_boxes` (`:437`) only merges `BoxMesh` parts; cylinders, 2 eyes, 2 eye-halo spheres, cheese, 2 bar boxes and the blob stay separate: 12-20 nodes a machine; measured +220-320 draw calls for 60 machines | Med-High (MM nights) | Merge cylinders too (bake `CylinderMesh` arrays the same way), put the blob and the halos in one `MultiMesh` each for all machines, hide bar/cheese nodes when not shown (bar already is) | None |
| 7 | Effect particles | `match_view.gd:1164-1191` (`_burst_one`), `:1094-1121` (`_smoke`), `menagerie_view.gd:1008-1031` (`_puff`), `:1034-1075` (`_confetti`) | A new `CPUParticles3D` + new `QuadMesh`/`BoxMesh` + a `SceneTreeTimer` per call; a dig hit = 1 system, a break = 3, a TNT = 3+; chip materials are alpha-scissor and `_puff` / `_smoke` materials are opaque, so each system is also drawn in the shadow pass | Med-High in fights | Quick win: `cast_shadow` off and cached meshes. Bigger: a small pool of reusable systems per kind, `restart()` instead of new nodes | None |
| 8 | Remesh placement spike | `voxel_world.gd:565-577` (`_finish_job`), `:49` (`REMESH_BATCH := 12`), `:580-591` (`_frozen_copy`) | All finished chunks (up to 12) are turned into `ArrayMesh`es and uploaded in one frame; each new batch copies `data` + `micro_flag` (2 x 1 MB) and the `micro` dictionary on the main thread | Med (TNT, chisel, liquids) | Place chunks under a time budget (2-3 ms, as `_prebuild_place` does with 10 ms); keep the snapshot copy-on-write or copy only the chunk slabs being meshed | None |
| 9 | HUD text churn | `hud.gd:1371-1424` (`_target`), `:1317-1342` (`_mult2`), `:1174`, `:1674` | `_target.text = ""` then the real text every frame makes the label re-shape and its containers re-sort each frame while aiming at anything; two `add_theme_color_override` calls run every frame (theme-changed notification, re-shape) | Med (CPU) | Build the string in a local, assign only if different; guard the overrides | None |
| 10 | Shader compile hitches | `game_session.gd:32-80` (`_warm_shaders`), `match_view.gd:87-104`, `menagerie_view.gd:586-610` | The warm-up covers machines, sentries, pickups, tools, fx sheets, bursts, smoke, shockwave. Not covered: `crumple.gdshader` (first dig hit of every match), moon cheese materials, halo and star trail (`match_view.gd:344-462`), moon ring (`:465-490`), Express deco (`:160-224`), ping pin material (`ping_view.gd:80`), chalk shaders (`chalk_view.gd:47-50`), capture view materials, `Label3D` variants (fixed size, no depth test), the paper plane (`rat_sprite.gd:212-216`), the crystal halo (`crystal_glow.gd:32`) | Med (one-off 20-100 ms hitches) | Add one of each to `warmup_models()` / `warmup_effects()`: a `CrumpleView` with one cell, `_make_pickup(MoonCheese.BIG)`, `_make_express_deco()`, one ping pin, one `Label3D` of each style, a chalk quad | None |
| 11 | Sentry target scans | `menagerie.gd:2475-2496`, `:2524` | A ready sentry with nothing to shoot re-scans every tick: every machine, with a `line_of_sight` ray for each one in range | Med (MM, many sentries) | When no target is found set `s.cd = 0.15` (retry delay); check distance before the ray (already) and stop at the first visible hit for glue | None |
| 12 | FxSprite hue material | `fx_sprite.gd:43-52` | A new `ShaderMaterial` for every tinted sprite (every dig hit and break): more state changes, garbage | Med | Cache by `(fx_name, tint, colorize, shade)`; the material is never changed after creation | None |
| 13 | Backdrop trees | `paper_backdrop.gd:17` (`TREES := 140`), `:108-116` | 140 `Sprite3D` (67 calls in view), on every preset including Potato | Low-Med | One `MultiMeshInstance3D` per tree texture (4) | None |
| 14 | Crumple overlay rebuild | `crumple_view.gd:88-103` | Any hit marks the whole overlay dirty; `rebuild()` resets `instance_count` and rewrites every damaged cell, scanning 343 bytes for each carved one | Low-Med (after TNT: hundreds of cells) | Keep a cell -> instance index map and write only the changed instance; swap-remove on erase | None |
| 15 | Crystal light re-sort | `crystal_glow.gd:88-93` | `_wait = 0.0` on **any** block change, so while anyone digs the nearest-crystal sort runs every frame instead of every 0.2 s | Low-Med | Reset only when `id == Blocks.GLOW or _old == Blocks.GLOW` | None |
| 16 | Crumb trail loop | `crumb_trail.gd:66-82` | One `MultiMeshInstance3D`, shadows off (good), but `_process` walks all 1024 slots every frame | Low | Slots fill in ring order with rising birth times: walk from the oldest live slot and stop at the first one not yet fading | None |
| 17 | Texture import settings | every `assets/**/*.png.import` | All 191 PNGs import as Lossless (`compress/mode=0`) with **no mipmaps**, yet flowers, tufts, clouds, banners and trees ask for `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` (`paper_props.gd:43,82,114`, `paper_backdrop.gd:113`) and `terrain.gdshader:54` samples `scrap_tex` with `filter_linear_mipmap` | Low-Med (shimmer, texture cache misses on minified sprites) | Turn on `mipmaps/generate=true` for `assets/props/*`, `assets/blocks/scrap_paper.png`; leave pixel-art FX on Nearest without mips | None (better) |
| 18 | Microvoxel meshing | `chunk_mesher.gd:603-641` (`_micro_block`) | One quad per exposed microvoxel face, no merging: a lightly carved block can be ~300 quads; slow worker-side remesh of the lobby gallery chunks | Low (Lobby, heavy chiselling) | Greedy-merge each micro layer the way `_emit_merged` does for whole blocks | None |
| 19 | Unindexed chunk meshes | `chunk_mesher.gd:524-540` (`_commit`) | 6 vertices per quad, no index buffer: 1.5x vertex work and memory | Low | Emit 4 vertices + indices per merged quad | None |
| 20 | Light uniform size | `project.godot:52` (`max_lights_per_object=24`) | Every shader carries arrays for 24 lights (default 8); the most any scene uses is 8 crystal + 12 eye = 20 | Low | Lower to 16 and cap Papercraft eye lights at 8 (finding in section 3) | None to some |

### Lights: full inventory (question 1)

| Light | Where made | Count | Shadows | Range | Distance fade |
|---|---|---|---|---|---|
| Sun (`DirectionalLight3D`) | `game_session.gd:125-138`; settings replaced by `Graphics.apply_sun` (`graphics.gd:46-61`) | 1 | Papercraft: 2 splits, 70 blocks, atlas 4096. Lite and Smooth: orthogonal, 40 blocks, 2048. Potato: "on but invisible" (`shadow_opacity 0`, 2 blocks, atlas 256: still a tiny shadow pass every frame). Bias 0.08, normal bias 2.0 (the 0.3 / 1.2 set at `game_session.gd:135-136` are overwritten) | - | - |
| Crystal glow pool (`OmniLight3D`) | `crystal_glow.gd:61-70` | `MAX_LIGHTS` 8 made; lit: 8 / 4 / 4 / 0 (`crystal_lights` in `graphics.gd:26-29`) | Off | 6.0 | None (pool only lights crystals inside `REACH` 32) |
| Menagerie eye lights (`OmniLight3D`) | `menagerie_view.gd:487-506` | 12 / 4 / 4 / 0 (`eye_lights`) | Off | 4.5 | None (pool only inside `EYE_LIGHT_REACH` 35; fades 0.3 s when moving) |
| Shader warm-up lamp | `game_session.gd:62-64` | 1, for 3 frames behind the loading screen | Off | 4.0 | - |
| Lanterns, Moon Cheese, explosions, capture "spotlights" | - | **0 lights**: all are emissive or unshaded meshes and billboards (`match_view.gd:344-356` moon material uses emission; capture "spotlights" are meshes at `capture_view.gd:244-264`) | - | - | - |

No `SpotLight3D` anywhere. Worst case is Papercraft Menagerie at night: 8 + 12 = 20 omni lights
plus the sun.

### Materials (question 2)

- Shared and cached already (good): `PaperKit.mat` (`paper_kit.gd:49-61`, keyed by colour,
  kind, rim, grain), `BlockTextures.material` (`block_textures.gd:30-38`),
  `MatchView.cheese_material` / `express_material` / `moon_material` (static caches,
  `match_view.gd:106-134`, `:341-356`), `ToolModels.mat` (`tool_models.gd:11-20`),
  `RatSprite.shadow_material` (`rat_sprite.gd:124-139`), the chip materials
  (`match_view.gd:47-55`), the puff meshes and confetti mesh in MenagerieView.
- Made per instance where a shared one would do: the 6 carried-cheese boxes of every rat
  (`rat_sprite.gd:91-103`: 6 `StandardMaterial3D` + 6 `BoxMesh` per rat, all identical),
  `FxSprite` hue materials (`fx_sprite.gd:44`), the moon star-trail material
  (`match_view.gd:411-417`, identical for every moon), the Express halo material
  (`match_view.gd:168-183`), new `BoxMesh`/`QuadMesh`/`SphereMesh` per burst, smoke,
  tracer, shockwave and eye halo (`match_view.gd:1099,1166,1071`,
  `menagerie_view.gd:1084,134`), the ping pin material (`ping_view.gd:80`, one per pin
  colour would do).
- Per instance on purpose (alpha is tweened per object): shockwave, moon ring, moon halo,
  rat rim material (texture per rat).
- `.duplicate()` of materials: only `cheese_material` / `express_material`, cached once per
  look: fine.
- Distinct shaders: 19 `.gdshader` files, of which terrain, water and card exist in three
  looks; `PaperKit` adds a "clear" variant of each card shader (`paper_kit.gd:20-30`). On
  top, each distinct `StandardMaterial3D` feature set is its own generated shader (unshaded
  alpha, additive billboard, particle billboard scissor, emission + rim, vertex colour...):
  roughly 15-20 more. Each compiles on first draw on the Compatibility renderer.
- Transparency and overdraw: additive halos (crystal 8 quads of 1.9 m, eye halo spheres
  within 25 m, Express and moon halos), alpha shockwave spheres up to `IMPULSE_RADIUS`, the
  crumple skin (alpha 0.28-0.75 boxes on every damaged block), water/glass chunk surfaces,
  the rat contact-shadow quads, the glue pools. The crumple skin after a big TNT chain and
  shockwaves in your face are the overdraw peaks; both are short-lived.

### Draw calls and node counts (question 3)

| Object | How it is drawn | Shadows | Verdict |
|---|---|---|---|
| Crumbs | One `MultiMeshInstance3D`, `CAP` 1024 (`crumb_trail.gd:2,10`) | Off (`:29`) | Good; only the per-frame loop (#16) |
| Crumple skin | One `MultiMeshInstance3D` (`crumple_view.gd:2,25`) | Off (`:34`), shader `shadows_disabled` | Good; rebuild cost (#14) |
| Mushrooms, springs, conveyors, ladders, TNT, traps, microvoxel props | Block ids inside the chunk meshes (`chunk_mesher.gd`, conveyor arrows `_conveyor_arrow` `:547`) | Chunk casts | Good: no per-gizmo nodes, no `_physics_process`, no `Area3D`. 30+ conveyors cost nothing extra; their logic is a grid lookup in `Rat.step` (`rat.gd:383`) and `CheeseExpress` static helpers |
| Paper flowers | 260 `Sprite3D` | Off | **Make MultiMesh (#1)** |
| Backdrop trees | 140 `Sprite3D` | Off | **Make MultiMesh (#13)** |
| Clouds | 16 `Sprite3D` + 16 string boxes (`paper_props.gd:30-57`) | Off | Fine |
| Menagerie machines | Merged boxes per moving part + separate cylinders, eyes, halos, cheese, bar, blob | Off for every part (`menagerie_view.gd:412-414`) | Merge more (#6) |
| Sentries | `_sentry_model` (`menagerie_view.gd:750-820`): 8-20 separate boxes and cylinders, **not merged, shadows on** | On | Run `_merge_boxes(root)` and `_merge_boxes(head)` (bigger changes) |
| Siege machines | Pre-merged `_part` meshes (`contraption_view.gd:51-62`) | On | Fine (few, and the shadow reads) |
| Pickups | One `MeshInstance3D` each (`match_view.gd:493-519`); a moon is 1 ball + 6 crater spheres + halo + trail + marker + tag | Ball and craters cast | Craters off (quick win) |
| Paw props, view model, tools | A handful of meshes near the camera | Off (`paw_props.gd`, `tool_models.gd`) | Fine |
| CPUParticles3D | New node per burst; express, moon and capture trails are long-lived | **On (default)** for all | Shadows off (quick win), pool (bigger) |
| Label3D | 1 per rat and wind-up (`rat_sprite.gd:104`), 1 per Express cheese, 1 per moon, 1 per ping, lobby gallery labels, `!!` fuse text | Alpha-blended, so no shadow cost | Fine (each is 2 calls with its outline) |
| Rat cheese stack | 6 boxes per rat (`rat_sprite.gd:91-103`) | On | Share mesh and material (quick win) |

## 3. Per-preset targets

Targets are for 1080p. "Frame budget" is the whole frame on the target hardware.

| | Papercraft (`high`) | Smooth (`medium`) | Potato (`low`) |
|---|---|---|---|
| Target hardware | Mid GPU (GTX 1060 / RX 580 class) | Recent integrated (Iris Xe, Vega 8) | Old integrated (HD 620), Steam Deck in battery mode |
| Frame budget | 16.7 ms (60 fps), CPU main thread <= 8 ms | 16.7 ms, CPU <= 8 ms | 33.3 ms (30 fps) floor, aim 16.7 ms at 0.75 render scale |
| Draw calls (race / MM night) | <= 600 / <= 900 | <= 500 / <= 700 | <= 300 / <= 450 |
| Sun shadows | 2 splits, 60 blocks (now 70), atlas 4096 (try 2048 + `split_1 0.2`), bias 0.08 / normal 2.0 | Orthogonal, 40 blocks, 2048 (unchanged) | Off for real (see Potato section); today: invisible pass, 2 blocks, 256 |
| Omni lights | Crystal 8 -> 6, eye 12 -> 8, all with distance fade, never shadowed | Crystal 4, eye 4, distance fade | 0 and 0 (unchanged) |
| Light uniform cap | `max_lights_per_object` 24 -> 16 | same | same |
| Particles | 100% amounts, <= 24 live one-shot systems, shadows off | 75% amounts, <= 16 live | 25% amounts, <= 8 live, skip bursts further than 25 blocks |
| Flowers / backdrop | MultiMesh, all | MultiMesh, all | No flowers (now), backdrop trees as MultiMesh |
| Terrain detail | `near_grid` 40 (now 70), POM inside 20 blocks | Smooth shader | Smooth shader |
| Machines drawn to | 70 -> 60 blocks | 55 | 40 |
| Remesh | Batch 12, place <= 3 ms a frame | same | Batch 4, place <= 2 ms |

## 4. Safe zero-visual-loss quick wins

Each is a one- or two-line change. "Old -> new" quotes the code.

### 4.1 Shadows off on small, short-lived or see-through things

Add `X.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF` right after the node is
made:

| File:line | Node (old line) | Add |
|---|---|---|
| `match_view.gd:1165` | `var p := CPUParticles3D.new()` in `_burst_one` (dig chips, opaque alpha-scissor: casts today) | `p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF` |
| `match_view.gd:1098` | `var p := CPUParticles3D.new()` in `_smoke` (opaque boxes: casts) | same |
| `match_view.gd:187` | `var trail := CPUParticles3D.new()` (Express confetti trail, scissor: casts) | `trail.cast_shadow = ...OFF` |
| `match_view.gd:408` | `var trail := CPUParticles3D.new()` (moon star trail; additive, so this only skips a cull test) | same |
| `menagerie_view.gd:1011` | `var p := CPUParticles3D.new()` in `_puff` (PaperKit boxes: casts) | `p.cast_shadow = ...OFF` |
| `menagerie_view.gd:1038` | `var p := CPUParticles3D.new()` in `_confetti` (opaque quads: casts) | same |
| `capture_view.gd:284` | `var trail := CPUParticles3D.new()` (opaque quads: casts) | `trail.cast_shadow = ...OFF` |
| `menagerie_view.gd:1083` | `var mi := MeshInstance3D.new()` in `_tracer` (0.07 s shot streak) | `mi.cast_shadow = ...OFF` |
| `menagerie_view.gd:937-947` | `_clip_model`: 6 tiny boxes per Clamper on a rat | after the `_box` calls: `for c in n.get_children(): (c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF` |
| `menagerie_view.gd:724-726` | the three `_box(staple, ...)` bars | same loop over `staple`'s children |
| `match_view.gd:372` | `var crater := MeshInstance3D.new()` (inside the moon's silhouette) | `crater.cast_shadow = ...OFF` |
| `ping_view.gd:78` | `var card := MeshInstance3D.new()` (floating pin, `no_depth_test`; its shadow on the ground is wrong anyway) | `card.cast_shadow = ...OFF` |

`Label3D` and the default `Sprite3D` (alpha-blended) already cast nothing; `FxSprite`,
`comic_burst`, halos, rings, shockwaves, clouds, flowers, trees, crumbs, the crumple skin,
chalk, paw props and every machine part already turn shadows off. Leave rats, chunks,
siege machines, pickups and banners casting.

### 4.2 Omni lights: shadows stay off, add distance fade

`shadow_enabled = false` is already set on every omni light (`crystal_glow.gd:66`,
`menagerie_view.gd:492`). Add a fade so a light never pops and the renderer can drop it
early:

- `crystal_glow.gd:62-70`, after `l.shadow_enabled = false`:
  `l.distance_fade_enabled = true`, `l.distance_fade_begin = REACH - 6.0`,
  `l.distance_fade_length = 6.0` (`REACH` is 32 at `:15`).
- `menagerie_view.gd:488-495`, after `l.shadow_enabled = false`:
  `l.distance_fade_enabled = true`, `l.distance_fade_begin = EYE_LIGHT_REACH - 6.0`,
  `l.distance_fade_length = 6.0` (`EYE_LIGHT_REACH` is 35 at `:39`).

### 4.3 Crystal glow nearest-camera sort

- The sort is already throttled: `crystal_glow.gd:17` `const EVERY := 0.2` (slower than the
  0.15 s asked for, so leave it). The leak is the reset on every block change.
- `crystal_glow.gd:88-93`, old:
  `func _on_block_changed(cell: Vector3i, _old: int, id: int) -> void:` ... `_wait = 0.0`
  -> new: keep the `_cells` update, and replace the last line with
  `if id == Blocks.GLOW or _old == Blocks.GLOW: _wait = 0.0`.

### 4.4 Share and cache materials and meshes

- `rat_sprite.gd:91-103`: the 6 cheese boxes. Old: a new `BoxMesh` and a new
  `StandardMaterial3D` inside `for i in 6:`. New: two `static var`s (`_cheese_box`,
  `_cheese_mat`) built once on first use, every box uses them. Saves 6 materials and
  6 meshes per rat and lets the renderer batch state.
- `fx_sprite.gd:43-52`: old `var mat := ShaderMaterial.new()` per tinted sprite -> new: a
  `static var _hue_mats := {}` keyed by
  `"%s|%s|%.2f|%s" % [fx_name, tint.to_html(), colorize, shade]`; build on a miss, reuse on
  a hit. Safe: nothing changes the material after `play()`.
- `match_view.gd:1166-1168` (`_burst_one`): old `var mesh := QuadMesh.new()` per call ->
  new: a `Dictionary` cache keyed by `"%d|%.2f" % [kind, size]` holding the `QuadMesh`
  with its chip material.
- `match_view.gd:1099-1101` (`_smoke`): old `var mesh := BoxMesh.new()` per call -> new:
  cache by the rounded size (`snappedf(..., 0.1)`).
- `match_view.gd:1071-1076` (`_shockwave`): share one `SphereMesh` (radius 1, the node is
  scaled); the material stays per call (its alpha is tweened).
- `menagerie_view.gd:1084-1086` (`_tracer`): one shared unit `BoxMesh` (size
  `Vector3(0.05, 0.05, 1.0)`), set `mi.scale.z = len` instead of a new mesh per shot.
- `menagerie_view.gd:134-138`: one `SphereMesh` per eye size (cache by radius) instead of a
  new one per eye.
- `match_view.gd:411-417`: the moon star material is identical for every moon: make it a
  `static var`.

### 4.5 HUD per-frame churn (zero visual change)

- `hud.gd:1371-1424`: old `_target.text = ""` then several `_target.text = ...` and the
  truncation at `:1423-1424`. New: `var tt := ""` at the top, assign `tt` everywhere, then
  once at the end: `if tt.length() > TARGET_MAX: tt = ...` and
  `if _target.text != tt: _target.text = tt`.
- `hud.gd:1317-1342`: same for `_mult2` (and `_mult`): build `m1` / `m2` locals, assign
  once if changed.
- `hud.gd:1174`: old
  `_pill_text.add_theme_color_override("font_color", UiKit.STICKER if bool(pill[2]) else UiKit.INK)`
  -> new: `var pc := UiKit.STICKER if bool(pill[2]) else UiKit.INK` and
  `if _pill_text.get_theme_color("font_color") != pc: _pill_text.add_theme_color_override("font_color", pc)`
  (the pattern `_sync_pockets` already uses at `hud.gd:828`).
- `hud.gd:1674`: same guard for `label.add_theme_color_override("font_color", ...)` in
  `_update_markers`.

### 4.6 Project settings

- `project.godot` `[rendering]`: add
  `lights_and_shadows/positional_shadow/atlas_size=0`. No omni or spot light ever casts a
  shadow, so the default 2048 positional atlas is wasted VRAM (do the same for the loading
  screen's `Diorama` `SubViewport`: `positional_shadow_atlas_size = 0`).

## 5. Bigger changes (need review)

1. **Flowers and backdrop trees to MultiMesh** (#1, #13). About 280-340 fewer draw calls
   on every preset with props. Needs a billboard `StandardMaterial3D`
   (`BILLBOARD_FIXED_Y`, alpha scissor, `particles`-style per-instance transform) per
   texture; `_decor` keeps `cell -> [multimesh, index]` so a dug flower is hidden by
   setting its instance scale to zero.
2. **Papercraft terrain shader budget** (#3). `near_grid` 70 -> 40 in
   `graphics.gd:26`; in `terrain.gdshader:318-337` only trace POM when
   `length(to_cam) < 20.0` and use 6 steps; skip `sheets()` when `detail <= 0.01`.
3. **Shadow pass trims** (#4). Papercraft `shadow_dist` 60; try a 2048 atlas with the
   first split at 0.2 so the near split keeps its texel density. Measure on real GPUs
   before shipping; shadows are part of the look.
4. **Merge more of each machine** (#6). Extend `_merge_boxes` (`menagerie_view.gd:437`) to
   `CylinderMesh` parts (`_cyl` uses `PaperKit.mat(c)` without rim; give the merged
   cylinder mesh its own merged surface with rim 0). Put every machine's blob and eye halo
   in one shared `MultiMeshInstance3D` each, updated from `_process`. Also merge sentries
   (`_sentry_model`, `menagerie_view.gd:750-820`: call `_merge_boxes(root)` and
   `_merge_boxes(head)` and turn their shadows off except the crate base).
5. **Particle pool and budget**. One pool of `CPUParticles3D` per kind in `MatchView` and
   `MenagerieView`, `restart()` instead of `new()`; a global cap on live one-shot systems
   and an amount multiplier per Graphics level (`Graphics.PROFILES[*]["fx"]`: 1.0 / 0.75 /
   0.75 / 0.25). Hook: `_burst` (`match_view.gd:1154`), `_smoke` (`:1094`), `_puff`
   (`menagerie_view.gd:1008`), `_confetti` (`:1034`).
6. **Remesh placement budget** (#8). In `voxel_world.gd:_finish_job` (`:565`), place
   results while `Time.get_ticks_usec() - t0 < 2500`, keep the rest for the next frame
   (and do not start the next job until all are placed). Make `REMESH_BATCH` a per-level
   value (12, Potato 4). Replace `_frozen_copy`'s full `data.duplicate()` with copies of
   only the 18x18x18 slabs around the batch's chunks.
7. **Bots off the main thread** (#5). `BotPath` already reads a raw `PackedByteArray`
   (`bot_path.gd:55-70`); it can search on a `WorkerThreadPool` task against the same
   frozen grid the mesher uses. Until then halve `BOT_PLAN_SLICE`.
8. **Menagerie thinking at 20 Hz** (#2, #11): `_think(a, dt * 3)` when
   `(a.uid + tick) % 3 == 0`; bodies (`_step_autos`) stay at 60 Hz so motion stays smooth.
   Sentries: retry delay when idle. Glue pools: grid-bucket the machines once per tick.
9. **Crumple incremental updates** (#14) and **crumb ring walk** (#16).
10. **Shader warm-up gaps** (#10). Add the missing materials listed in the table.
11. **Indexed chunk meshes and greedy microvoxels** (#18, #19).
12. **Texture imports** (#17). Mipmaps on props and `scrap_paper.png`; consider VRAM
    compression (Basis/ETC2-ASTC is already enabled in `project.godot:55`) for clouds,
    trees and the logo, never for the pixel-art FX sheets. Total PNG area today is 21.5 M
    pixels, about 86 MB as uncompressed RGBA if all loaded; the biggest are
    `fx/explosion.png` 1512x1610, `fx/firework.png` 1372x1170, `ui/logo.png` 1600x778 and
    the 12 rat sheets at 576x1296 (rat sheets are re-made at run time with mipmaps,
    `rat_sprite.gd:395`).

## 6. Other questions answered

**Chalk pathing** (`chalk_paths.gd`, `chalk_view.gd`). Debounced: a block change only
restarts a 0.4 s quiet timer (`chalk_paths.gd:18`, `:76-80`); the rebuild uses its own flow
field sliced like the others (`NavField.STEPS_PER_TICK` 260, `menagerie.gd:152`) and then
traces one nest per tick (`chalk_paths.gd:127-134`). Drawing is one `ArrayMesh` with two
surfaces on one `MeshInstance3D`, shadows off (`chalk_view.gd:12`, `:45-46`, `:87-93`), rebuilt
only when `version` changes. Verdict: good. Only note: it is a third full-map flow field
(`SX*SY*SZ` ints) next to `nav` and `nest_nav`.

**Crumb trails.** One `MultiMeshInstance3D` (`crumb_trail.gd:2`), shadows off (`:29`),
1024 slots, 25 s life (`config.gd:96`). Verdict: good; only the full-slot loop (#16).

**HUD and RatSprite churn.** Most HUD writes are guarded (`_fill_slot` `hud.gd:952-990`,
`_sync_pockets`, `_sync_ribbon`, `RadialBadge.set_state` `radial_badge.gd:38-53`). The
unguarded ones are listed in 4.5. `_fit_bottom` (`hud.gd:1208-1250`) sets `_bottom.scale`,
`.size` and `.position` every frame (cheap when unchanged, could be guarded on viewport
size). `RatSprite._process` sets `_tag.text`, `.visible`, `.position.y`, `.modulate` every
frame (`rat_sprite.gd:280-283`); Godot's setters return early when the value is the same,
so this is cheap. Label3D count: one per rat and wind-up plus a handful (table above).
Line-of-sight: the enemy name-tag check is throttled to every 0.1 s
(`game_session.gd:344-357`, 2 rays per enemy); the crosshair does 2 `raycast_micro` a
frame (`player_controller.gd:1592,1598`), which it needs. No unthrottled LoS in the HUD.

**Menagerie staggering.** Flow fields: yes, sliced (260 cells a tick) and the two fields
never build on the same tick (`menagerie.gd:509-517`). Machine minds: no, every machine
thinks every tick (`:523-525`). Reroutes: per machine 0.5 s timer but not offset
(`:647-650`). Sentry scans: gated by fire cooldown but an idle ready sentry re-scans every
tick with rays (`:2475-2496`). See #2, #11.

**Gizmos.** No per-gizmo nodes, `_physics_process` or `Area3D`; gizmos are block ids
handled by grid lookups. `ContraptionView` only draws siege machines, cannonballs, Mobile
TNT and meteors (`contraption_view.gd:129`), all few. `CheeseExpress` is static helpers
called on touch. 30+ conveyors add nothing per frame.

**MatchView churn.** Yes: `_burst` makes one or two `CPUParticles3D` per call
(`match_view.gd:1154-1162`), each with a new `QuadMesh`, freed by a 1.6 s timer; `_smoke`
a new `BoxMesh`; `_shockwave` a new sphere and material; `comic_burst` a new `Sprite3D`;
`_sprite` a new `FxSprite` (and `ShaderMaterial` when tinted). Bursts and sprites are
skipped beyond 45 blocks from the listener (`:583`, `:1157`), which is the only budget.
See #7, #12 and 4.4.

**Network sync.** Block changes travel as 4 x int32 per cell (16 bytes) and carvings as the
full 343-byte mask per changed cell, uncompressed, in a reliable event packet sent every
physics tick that has events (`net_server.gd:534-570`). A 9-TNT chain is a few KB; a
Pantograph paste of a heavily carved 9x9x9 blueprint can be ~250 KB in one packet
(consider `compress(FileAccess.COMPRESSION_ZSTD)` on `mi` when it is large). The joiner's
whole-world snapshot is already ZSTD-compressed (`voxel_world.gd:730-743`). Clients apply
events through `set_block` / `set_shape` (`net_client.gd:333-338`), so they get the same
threaded, nearest-first remesh (12 chunks a batch) as the host; there is no extra client
throttle, and the placement spike (#8) applies to clients too.

**Post-processing.** The game `Environment` (`game_session.gd:105-123`) has only a sky
shader, flat ambient, exponential fog (density 0.0055) and linear tonemap. No glow, SSAO,
SSIL, SSR, SDFGI, volumetric fog (Compatibility has none of the screen-space ones anyway),
no MSAA, no FXAA, no TAA set anywhere. The only full-screen post shader is the loading
screen's tilt-shift, which is freed when the match starts (`loading_screen.gd:303-312`).
Camera far plane: 340 on every preset (`player_controller.gd:113`), chosen so the backdrop
rings (radius up to 178) show.

**Compatibility renderer.** Set for desktop and mobile (`project.godot:50-51`). Every
shader ran without a compile error under `--rendering-driver opengl3` in the bench (all
three looks, the sky, sea, backdrop, crumple, rim shells). Features used are
Compatibility-safe: `sampler2DArray` + `texelFetch` (`terrain.gdshader:55-56,129`), one
`hint_screen_texture` (tilt-shift). No compute, no `hint_depth_texture`.

**FPS cap and V-Sync.** Both exist: Settings > Display "V-Sync" (`settings_panel.gd:70`,
default on, `config.gd:409`) and "Frame rate limit" (`settings_panel.gd:75`,
`Config.FPS_CAPS` 0/30/60/90/120/144/165/240 at `config.gd:435`), applied in
`Config.apply_display` (`config.gd:571-578`), with a 30 fps cap while the window is in the
background (`config.gd:546-550`). A "3D resolution" slider exists too (`render_scale`,
0.5-1.0, `config.gd:413`, `settings_panel.gd:77`, applied as
`root.scaling_3d_scale` at `config.gd:574`).

**Audio.** `Sfx` (`sfx.gd:7`, `POOL := 10`) keeps 10 non-positional `AudioStreamPlayer`s
and hands them out round-robin (`sfx.gd:49-58`); streams are cached by path. There is no
per-sound cooldown, no priority and no voice stealing rule beyond round-robin: a TNT chain
or a sentry volley can cut off a fanfare. CPU cost is small. Suggested: skip a sound when
the same name played under 40 ms ago, and skip anything quieter than -40 dB (MatchView
already drops < -50 dB at `match_view.gd:536`).

## 7. A hardened Potato preset

| Item | Exists today | Missing | Where to hook it |
|---|---|---|---|
| Render scale 0.75 for 3D only | The slider and `scaling_3d_scale` exist (`config.gd:413,574`); the HUD stays sharp | Not tied to the preset: Potato leaves it at the player's value (default 1.0). Check it takes effect on the Compatibility renderer (bilinear only, no FSR) | In `GameSession.apply_graphics()` (`game_session.gd:83-96`): if the profile has `"render_scale"` and the player has not moved the slider, set `get_tree().root.scaling_3d_scale = 0.75`; add `"render_scale": 0.75` to `PROFILES["low"]` (`graphics.gd:29`) |
| No sun shadows | "On but invisible" (`graphics.gd:53-61`): opacity 0, 2 blocks, 256 atlas, still one shadow pass and the shadowed shader variant | Real off | `graphics.gd:53`: `sun.shadow_enabled = on`, and compensate the dimmer look the comment mentions by raising `sun.light_energy` / ambient for Potato (needs a visual check; the comment says Compatibility lights distant terrain about a third dimmer with shadows off) |
| No omni lights | Yes: `crystal_lights` 0 and `eye_lights` 0 (`graphics.gd:29`) | Crystal halos (additive quads) still placed | Optional: `CrystalGlow._place` skip halos when `lights == 0` |
| No post | Yes: nothing but fog exists | - | - |
| Simple materials | Yes: `look "smooth"` (terrain_smooth, water_smooth, card_smooth) | - | - |
| Far plane 80-85 + fog | Far is 340 on every level (`player_controller.gd:113`); fog density 0.0055 everywhere (`game_session.gd:119`) | Per-level far and fog | Add `"far": 85.0` and `"fog": 0.02` to `PROFILES["low"]`; apply in `apply_graphics()` to `ctl.cam.far` and the `Environment`. The backdrop rings (radius 130-178) would be cut, so either hide `PaperBackdrop` on Potato or move it inside fog (the sky colour then fills the edge). Chunks need no change (they are culled by the far plane) |
| Particle budget 25% | None: only the 45-block distance skip (`match_view.gd:583,1157`, `menagerie_view.gd:1079`) | Amount multiplier and a live-system cap | `Graphics.PROFILES[*]["fx"]` (1.0 / 0.75 / 0.75 / 0.25) read in `MatchView._burst` (`match_view.gd:1154`) and `_smoke`, `MenagerieView._puff` / `_confetti`; long trails (`match_view.gd:192`, `:419`, `capture_view.gd:294`) scale `amount` too |
| Chunk rebuilds 1-2 a frame | Threaded batches of 12 placed all at once (`voxel_world.gd:49,565-577`); 6 a frame only with `threaded_remesh` off (`:521`) | Per-level batch size and a placement budget | Make `REMESH_BATCH` a var set from the profile (`"remesh": 2` for Potato) and add the time budget in `_finish_job` (section 5, item 6) |
| No props | Yes: flowers hidden (`game_session.gd:93`) | Backdrop trees (140 `Sprite3D`) and clouds still drawn | Hide `PaperBackdrop` trees on Potato or make them a MultiMesh |
| Machines drawn to | 40 blocks (`graphics.gd:29`) | - | - |
| Tilt-shift blur | 0 taps on Potato | - | - |

## 8. Applied (2026-12-10)

What this pass changed, and what it measured. Same rig as section 1's timing run (llvmpipe
software GL under xvfb, 1280x720, race, seed 4242, `tests/dev/look_shot.tscn`), so the
numbers compare levels and before/after, not real hardware.

| Level | Before: avg / worst ms, draws | After: avg / worst ms, draws |
|---|---|---|
| Papercraft (`high`) | 193.4 / 209.4, 664 | 192.1 / 228.1, 660 |
| Paper Lite (`lite`) | 147.0 / 180.7, 600 | 139.0 / 151.7, 594 |
| Smooth (`medium`) | 144.6 / 164.2, 601 | 133.8 / 151.5, 594 |
| Potato (`low`) | 128.1 / 318.3, 361 | 104-118 / 117-157, 206-228 |
| Potato, Menagerie day | - | 51.4 / 67.1, 155 (Papercraft: 134.9, 524) |

The "worst" spikes of 300-730 ms on the old build (and on this build before the warm-up fix)
were the first Moon Cheese drop at 45 s compiling the moon, ring and trail shaders mid-match.
Fixed by adding them to the warm-up (below); five Potato windows in a row through that drop
now peak at 157 ms. Screenshots of every level under `--rendering-driver opengl3`: no black
screens, no missing materials, the HUD sharp at 0.75 render scale.

**Every level (no visual change):** items 4.1 (shadows off on particles, smoke, trails,
tracers, moon craters, staples, clip model, ping cards), 4.2 (crystal and machine-eye omni
lights fade out over their last 6 blocks; none cast shadows), 4.3 (crystal lights keep their
0.2 s re-sort, and now re-sort at once only when a glow block is added or removed), 4.4
(cached smoke boxes, chip quads, one tracer mesh, one carried-cheese box, `FxSprite` tinted
materials cached), 4.5 (HUD multiplier and target texts rebuilt only when they change;
theme colour overrides only when different); section 5 items 6 (finished chunks go to
`VoxelWorld._place_queue` and `remesh_place` are placed a frame; the next job waits),
8 in part (machine re-routing staggered by uid; idle sentries retry after 0.1 s instead of
every tick), 9 (crumb trail skips crumbs already gone) and 10 in part (warm-up now draws
both moon cheeses with halo, trail and marker, the landing ring, the Express decoration and
one crumpled-paper cell). Item 12 in part: mipmaps on the prop cut-outs (banners, clouds,
flowers, trees, tufts) and the logo, whose materials already sampled with mipmaps.

**Potato** (`Graphics.PROFILES["low"]`, all live-switchable): `render_scale` 0.75 (bilinear,
3D only; the lower of this and the player's 3D resolution slider), sun `shadow_enabled =
false` (no shadow pass at all) with ambient lifted to 0.56, no omni lights (unchanged),
`BlobShadows` discs under rats and machines, depth fog and camera far plane at 85 blocks,
no `PaperBackdrop`, `fx` 0.25 (particle amounts; no secondary scrap bursts), no star or
wheel trails, MSAA and screen-space AA off, `remesh_batch` 4 and `remesh_place` 2. The
lightweight `smooth` look was already Potato's.

**Readout and caps:** F3 / Settings > Video "Performance readout" (`PerfReadout`): fps,
frame ms, worst ms, draw calls, objects, lights, shadow casters, 3D scale, CPU and physics
ms. `Sfx`: 0.05 s per-sound cooldown and at most 3 voices of one stream.

**Checked, already fine:** Compatibility renderer everywhere (`project.godot`), FPS cap
(0/30/60/90/120/144/165/240) and V-Sync in Settings > Display and saved; no post-processing
exists to disable; crumb trail already one shadowless `MultiMeshInstance3D`; chalk routes
already debounced, sliced and batched.

**Left for review (changes the look or needs real-GPU numbers):** flowers and backdrop
trees as MultiMesh (section 5 item 1, the biggest draw-call win on Papercraft), the
Papercraft terrain shader budget (item 2), shadow atlas trims (item 3), merged machine
models (item 4), a particle pool (item 5), Menagerie thinking at 20 Hz and the Hound O(N^2)
count (item 8), bots off the main thread (item 7), indexed chunk meshes (item 11), VRAM
compression for clouds, trees and the logo (item 12; never the pixel-art FX sheets), and
the remaining warm-up gaps (ping pin, chalk, capture view, paper plane). Most textures are
over the 256-512 px budget the request named (21 over 512 px: rat sheets 576x1296, FX
sheets up to 1512x1610, the logo); shrinking them is an art decision for the redraw.

## 9. Stutter hunt (2026-12-10)

A player reported stutter after section 8. `tests/dev/stutter_hunt.tscn` (headless, 144 fps
cap, your rat on a bot, `Prof` sections on) found three causes:

| Cause | Before | After |
|---|---|---|
| **Rats drawn only at physics ticks.** Ticks are 60 Hz, frames faster; rats and the camera jumped every second or third frame | 58% of running frames drew the rat standing still; 2% within 25% of its true speed | 0% standing still; on-screen speed median 1.00x (the rest of the spread is headless frame pacing) |
| **Rat sprite sheets made on the main thread mid-match** (a bot taking a seat, a joiner, a hat change): load 7 ms, `Hats.dress` up to 28 ms, team tint scan ~40 ms, mipmaps 3 ms | 50-78 ms hitch per sheet, 3 sheets (side, front, back) per rat | made on a worker thread (`RatSprite.sheet_soon`); the main thread spends at most ~5 ms (fetching the source image from the renderer) |
| **Bots looking for a stash every tick** (`Match.near_stash` scans 729 cells) whenever they carried mined scrap | 0.18 ms a frame on average, the most frequent bot spike | a look every 0.3-0.4 s, staggered by rat id; bots' total 2.2 -> 0.6 ms a frame (16 bots) |

16-bot race (`SIZE=8`), 90 s, same machine: worst frame 40-86 ms -> 25 ms, p99 18 -> 14 ms.
Menagerie (`SIZE=4`): worst 79 -> 19 ms. What is left over 18 ms on this 4-core VM is mostly
the scheduler: single bot steps of exactly 4, 8 or 12 ms in tiny functions are the main thread
being preempted (250 Hz time slices) while the chunk meshers run, and a slow frame makes the
next one run two physics ticks. Route planning (`BotPath`, `BOT_PLAN_SLICE` 240 cells a tick)
peaks at 5-10 ms here and is the next thing to look at if real machines still hitch with many
bots.

**For stutter reports from real machines:** the in-game frame recorder (F4, see DEV_GUIDE
"Frame recorder") writes the same kind of measurements to a log file, with the graphics card's
own time per frame, so a player's log shows whether a hitch is the CPU (and which section) or
the card.

## 10. Visual switches and the visual benchmark

To measure what each visual feature costs on real hardware:

- **Shift+F3** in a match opens a hidden card with one tick box per costly
  feature (`scripts/core/visual_switches.gd`, `VisualSwitches.LIST`): sun
  shadows, paper terrain detail, corner shading and fold lines, the long draw
  distance, the backdrop, flowers and tufts, clouds and banners, the painted
  sky, paper water and lava, the paper sea, break effects, the crumpled-paper
  skin, rim light, colour grading and haze. Unticking one switches it off at
  once (on top of the Graphics level); F3 shows the fps and draw calls, F4
  records a frame log. Nothing is saved.
- **The visual benchmark** (`scripts/ui/visual_bench.gd`): the same race,
  seed 4242, three fixed camera views (surface, base, tunnel), a paper burst
  every 0.2 s, V-Sync and the frame limit off. For each view it measures all
  on, then each switch off on its own, then all off; then every Graphics level
  with all on. Each run settles 0.8 s and measures 3 s: average fps, 1% low,
  median and average frame ms, GPU ms (where the driver reports it), draw
  calls, primitives, VRAM, texture memory and RAM. The log goes to
  `user://bench/bench_<date>.txt`.
  - In a match: Shift+F3 > "Run the visual benchmark" (a few minutes).
  - From the command line (quits when done):
    `BurrowWars.exe -- --bench` (every switch, your level),
    `-- --bench --bench-quick` (the levels only, about a minute),
    (in Windows PowerShell: `.\BurrowWars.exe '--' --bench --bench-quick`; the
    `.\` is needed to run a program from the current folder, and current
    builds also find `--bench` if PowerShell drops the bare `--`),
    `--bench-level=high|lite|medium|low`, `--bench-map=<arena id>`.

Branch `a2-sauce` holds the game before the "keep the look, cut the cost"
optimizations, with these switches and the benchmark, so the same benchmark
gives a Before and an After on the same machine.

## 11. Keep the look, cut the cost (2026-12-10)

Branch `a2-sauce` is the **Before** build: the game as it was, plus the visual
switches and benchmark (section 10). `a1-sauce` takes the changes below in two
commits, so the same `-- --bench` gives Before, After 1 and After 2 on one
machine.

### Commit 1: batching, terrain draw distance, shadow trim, burst pool

| Change | Where |
|---|---|
| The 260 felt flowers and grass tufts draw as one `MultiMeshInstance3D` per texture (7 draw calls instead of 260); a dug-out flower's instance is scaled to nothing | `PaperProps._scatter`, `PaperProps.card_batch` (shared `StandardMaterial3D`: Y-billboard, alpha cut, mipmaps, no shadow) |
| The 140 backdrop trees likewise (4 draw calls instead of 140); same placement, size and look | `PaperBackdrop._forest` |
| Terrain stops drawing at **165 blocks** (`Graphics.terrain_far`, per-chunk `visibility_range_end`, measured to the chunk's middle plus half a chunk). The camera's far plane stays 340 on the non-Potato levels so the backdrop rings (up to 178 from the middle) and the sea still reach the horizon, unclipped and hazed as before. On a 128-block map this only trims far corners seen from the opposite corner | `Graphics.PROFILES` `terrain_far`, `VoxelWorld.set_terrain_far` |
| Papercraft sun shadows: **2048** map (was 4096), **48 blocks** (was 70) | `Graphics.PROFILES["high"]` |
| A chunk buried under a roof of ground (every column over it, and 4 round it, has solid ground above) casts no sun shadow: the ground above already shades it | `VoxelWorld.lidded`, `_place_chunk` |
| Paper-break bursts reuse a ring of **20** emitters instead of making and freeing a node each; bursts of one kind and colour in the same 2-block cell in one frame (a TNT blast) go off as one, up to 48 scraps | `MatchView._burst_one / _flush_bursts / _emit_burst` |

Measured with the visual benchmark, software rendering (llvmpipe, no GPU),
1280 x 720. Treat the numbers as relative: the same machine, the same views,
Before vs After. Each cell: average frame ms / average fps / 1% low fps /
draw calls (Papercraft: the mean of the run's two all-on passes).

| Level | View | Before ms / fps / 1% low / draws | After 1 ms / fps / 1% low / draws | After 2 ms / fps / 1% low / draws |
|---|---|---|---|---|
| Papercraft | surface | 192 / 5.2 / 3.4 / 714 | 148 / 6.8 / 4.8 / 346 | 126 / 7.9 / 5.6 / 347 |
| Papercraft | base | 207 / 4.8 / 4.3 / 744 | 167 / 6.0 / 5.3 / 374 | 135 / 7.4 / 6.8 / 366 |
| Papercraft | tunnel | 204 / 5.0 / 4.0 / 483 | 155 / 6.4 / 5.0 / 249 | 135 / 7.4 / 6.8 / 250 |
| Papercraft Lite | surface | 134 / 7.5 / 6.5 / 632 | 115 / 8.7 / 7.8 / 317 | 126 / 7.9 / 7.1 / 316 |
| Papercraft Lite | base | 141 / 7.1 / 6.1 / 658 | 124 / 8.1 / 6.9 / 342 | 132 / 7.6 / 7.0 / 336 |
| Papercraft Lite | tunnel | 142 / 7.0 / 6.0 / 420 | 113 / 8.9 / 7.2 / 224 | 119 / 8.4 / 7.6 / 225 |
| Smooth | surface | 116 / 8.6 / 7.1 / 634 | 126 / 7.9 / 5.8 / 316 | 121 / 8.3 / 7.2 / 317 |
| Smooth | base | 135 / 7.4 / 6.3 / 661 | 125 / 8.0 / 7.3 / 341 | 124 / 8.1 / 6.1 / 337 |
| Smooth | tunnel | 143 / 7.0 / 6.2 / 442 | 122 / 8.2 / 6.8 / 237 | 114 / 8.7 / 7.9 / 246 |
| Potato | surface | 105 / 9.5 / 7.7 / 175 | 71 / 14.0 / 11.6 / 128 | 72 / 13.9 / 11.0 / 129 |
| Potato | base | 112 / 8.9 / 7.1 / 191 | 84 / 12.0 / 10.3 / 156 | 99 / 10.1 / 8.6 / 152 |
| Potato | tunnel | 93 / 10.7 / 8.0 / 150 | 87 / 11.4 / 8.7 / 146 | 94 / 10.6 / 9.7 / 147 |

| Build | VRAM | RAM |
|---|---|---|
| Before | 220-227 MB | 132-133 MB |
| After 1 | 220-227 MB | 130-131 MB |
| After 2 | 158-165 MB | 127-128 MB |

Commit 1 saves draw calls and GPU time; Commit 2 saves Papercraft's per-pixel
work and about 62 MB of graphics memory (one shared sheet per rat class
instead of a baked sheet per class x team x hat x stock, and no block-grid
textures). Commit 2 changes nothing in the Lite, Smooth and Potato shaders but
the dug flag's decoding, so their After 1 vs After 2 differences (a few ms
either way) are run-to-run noise on this shared software renderer.

Screenshots before and after on the procedural map (overview and base views)
show the same flowers, trees and backdrop; the small differences are the new
shadow settings.

### Commit 2: mesh-baked neighbours, one-step parallax, shared rat cards

| Change | Where |
|---|---|
| What a face needs to know about its neighbours is baked into the chunk mesh: `UV2.x` corner shading, `UV2.y` = dug + 2 x four "open beside" bits (cut lines on real corners only). Water's bank sides go in `UV.y`. The two 3D block-grid textures (`vox_now`, `vox_orig`), their re-upload after every dig (`VOX_UPLOAD_GAP` 0.12 s, the stutter) and all grid lookups in the shaders (8 AO + 4 edge reads per Papercraft pixel, 4 per water pixel) are gone | `ChunkMesher._face_key / _open_beside / _open_side`, `terrain.gdshader`, `terrain_lite.gdshader`, `paper_water.gdshader`, `VoxelWorld.mark_as_made` |
| Corner shading now shows at every distance on Papercraft (it was cut off at 70 blocks): it costs nothing now | `terrain.gdshader` |
| Cut-cardboard corrugation: one parallax offset from one height sample instead of a 10-step ray march | `terrain.gdshader` |
| Papercraft detail fades out between 14 and 38 blocks (was 18-55), cut lines to 38 (`near_grid`, was 70) | `terrain.gdshader`, `Graphics.PROFILES["high"]` |
| World rats: one shared sheet per class and view (`RatSprite.card_sheet`); the card shader picks the frame, swaps magenta for the team hue and draws the hat (with its Paper Stock edge) as a small layer at the head anchor. Changing hat, team or stock is a shader setting, not a 50-150 ms bake. The baked sheets remain for menus and icons | `RatSprite._show_card / card_sheet / card_hat`, `rat_rim.gdshader`, `assets/rats/*.png.import` (mipmaps) |
| **Water was already a single pass.** Its three wave layers are drawn in one shader and lava is opaque terrain, so there were no stacked transparent layers to merge. What it did still have was the grid lookups for its bank foam; those moved into the mesh as above | `paper_water.gdshader` |

Screenshots before and after (rats of both teams with hats, the base, cut
cardboard) match: same hats, team colours, edges and corner shading.


## 12. Chalk depth test, Menagerie night budget, warm-ups (2026-12-10)

Same machine and software renderer as section 11, so compare columns, not
absolute frame rates. Before = `6c8ef2e`, After = `6b731de`, both run twice,
alternating.

### Menagerie night, 60 machines (`tests/dev/perf_bench.tscn`, `MACHINES=60 KEEP=1`, Papercraft)

`KEEP=1` heals the machines every frame so both builds measure the same crowd
(53-57 alive). Without it the numbers can't be compared: the builds kill
machines at different rates, so one ends with 3 alive and the other with 24.

| Per frame | Before (2 runs) | After (2 runs) |
|---|---|---|
| Machine thinking (`minds`) | 16.1 / 17.1 ms | 5.7 / 6.7 ms |
| Machine bodies (movement) | 23.3 / 23.1 ms | 21.7 / 23.1 ms |
| Whole Menagerie step | 52.2 / 52.8 ms | 39.3 / 43.1 ms |
| Physics | 11.0 / 10.9 ms | 8.7 / 9.5 ms |
| Draw calls | 845 / 891 | 728 / 717 |
| Objects drawn | 1115 / 1157 | 1008 / 1001 |
| Frame (software renderer) | 165.4 / 165.3 ms | 147.2 / 158.7 ms |
| Day, no machines: draw calls | 296 / 303 | 300 / 300 |

Thinking costs about a third (20 Hz staggering); bodies still move every tick,
so they barely change. About 120-170 fewer draw calls at night come from the
batched eye halos and contact blobs and the merged sentry and cylinder parts.
The day scene is unchanged, as expected.

### 16-bot race (`tests/dev/stutter_hunt.tscn`, `MODE=race SIZE=8 SECS=60`, Papercraft)

| | Before (2 runs) | After (2 runs) |
|---|---|---|
| Frame p95 | 11.3 / 10.5 ms | 10.8 / 11.4 ms |
| Frame p99 | 15.0 / 13.3 ms | 12.8 / 14.0 ms |
| Worst single bot in one frame | 16.0 / 13.7 ms | 6.7 / 9.1 ms |
| All bots, worst frame | 17.2 / 15.7 ms | 11.0 / 26.9 ms |
| All bots, average | 0.60 / 0.53 ms | 0.57 / 0.65 ms |

Halving `BOT_PLAN_SLICE` (240 -> 120 cells a tick) roughly halves the worst
single-bot spike. The worst all-bots frame is mixed: one After run had a 26.9
ms frame, which this shared machine can produce on its own. Route search was
not moved to a worker thread: `BotPath` reads the live world, and a frozen
snapshot of a 128 x 64 x 128 grid per search would cost more than the slice it
saves. Revisit if real-hardware logs still show bot spikes.

### Chalk check (`tests/dev/chalk_shot.tscn`, shots 08 and 09)

From above, an underground route is hidden by the ground over it; inside the
tunnel its dashes show on the floor. No chalk draws through terrain.

### Other changes in this round (not separately measured)

- `_warm_shaders` also draws a ping pin, a chalk quad, the Capture the Cheese
  pedestal, wheel, spotlight and trail, the paper airplane, a crystal halo and
  four Label3D variants while the loading screen is up.
- Positional shadow atlas 0 (no omni or spot light casts shadows), also on the
  loading screen's diorama view; `max_lights_per_object` 16; Papercraft
  `crystal_lights` 6, `eye_lights` 8.
- The crumpled-paper overlay updates only the blocks that change: an 80-block
  TNT blast writes 80 slots instead of rebuilding every damaged block.
- Clouds, backdrop trees and the logo are VRAM-compressed (DXT5/ETC2 with
  mipmaps); the pixel-art effect sheets stay lossless.

### Benchmark from an exported build

`BurrowWars.x86_64 -- --bench --bench-quick` from a Linux release export runs
all four levels and writes `user://bench/bench_<date>.txt`. Release builds
don't count Godot's own memory, so the RAM column now shows the process's
resident memory on Linux and "-" on Windows and macOS instead of 0.

## 13. Slow loads on AMD's OpenGL driver; the shader probe (2026-12-10)

### What the user's laptop showed

Windows, Ryzen AI 9 HX 370, Radeon 890M, AMD OpenGL driver 26.11.2. The
benchmark race took 23-24 s to load, the same on a second run, and switching
to Smooth froze for 250-320 ms. The loading log (`GameSession` "loading:"
lines) split it up:

| Stage | Time |
|---|---|
| Scene set-up | 0.2 s |
| 256 chunks meshed on 12 worker threads | 0.5 s |
| Meshes added to the world | 0.08 s |
| Rat sheets | 0.2 s |
| **Frames drawn while loading** | **9 frames in 23 s** |

Through ANGLE (`--rendering-driver opengl3_angle`, GL on Direct3D 11) the load
was 35 s, almost all of it two frames: 19.4 s at 6 % and 14.8 s at 30 %. The
game's own work takes under a second; the rest is the driver compiling
shaders the first time they're drawn (the Compatibility renderer compiles on
first draw). Godot keeps compiled shaders in `user://shader_cache`, but the
second run was no faster, so on that machine the cache isn't helping.

The loading stats used Godot's smoothed `delta`, which hid the 2-s frames
(worst reported 131 ms). They and the F3 readout now use the real clock.

### Suspect: the Papercraft terrain shader

`terrain.gdshader` is 565 lines with four loops, three times the next shader.
Its anti-aliased line helper called `fwidth` inside per-pixel branches (22
calls), and the bump step called `dFdx`/`dFdy` inside the detail branch.
Derivatives inside branches that differ per pixel force the D3D compiler
(ANGLE's fxc) to flatten every branch, and can do the same to other drivers.
The shader now works out the line width once at the top of the fragment and
passes it down, and takes the bump derivatives before the branch. Screenshots
of all 12 `paper_showcase` views match the old shader apart from edge
anti-aliasing and animation. The old shader ships as
`assets/shaders/probe/terrain_before.gdshader`, used only by the probe.

### The shader probe

`BurrowWars -- --shader-probe` skips the menu, draws each of the game's shaders
on a box (plus the sky and the tilt-shift), and times the first frame of each
of three steps: colour pass, shadow pass, and lit by a lamp (each is a
separate compile in the Compatibility renderer). It counts the shader cache's
files before and after, writes `user://bench/probe_<date>.txt`, and quits.

This machine (llvmpipe, software GL), first run then second:

| | First run | Second run |
|---|---|---|
| Shader cache files | 4 -> 26 | 26 -> 26 |
| All shaders, total | 9.1 s | 3.0 s |
| Terrain (now / before) | 1.3 / 1.2 s | |
| Standard material | 0.7 s | |

The shadow step costs almost nothing here; the lamp step is a full second
compile of each shader. On the AMD laptop the probe will show whether the
terrain shader is the one taking 15-19 s, whether the compile-friendly
version helps, and whether the driver lets Godot save its cache.

### Probe results from the AMD laptop

| Shader (first draw, ms) | Native OpenGL colour + lamp | ANGLE (D3D11) colour + lamp |
|---|---|---|
| terrain, compile-friendly | 1855 + 546 | 9614 + 2454 |
| terrain, before | 3023 + 566 | 2434 + 2409 |
| paper_card | 1388 + 115 | 216 + 258 |
| standard material | 946 + 237 | 141 + 248 |
| chalk (smallest) | 491 + 57 | 54 + 37 |
| all shaders | 19.7 s | 22.0 s |

- Native OpenGL takes about half a second for even the smallest shader. The
  load is many of those added up, not one bad shader.
- The compile-friendly terrain shader is faster on native OpenGL (2.4 s vs
  3.6 s) and much slower on ANGLE (12.1 s vs 4.8 s). Native is the default,
  so it stays.
- The cache already held 435 files, yet shaders the game had drawn before
  still took 0.5 s: either loading from Godot's cache is slow on this driver,
  or the cache misses. A second native run will tell.
- The shadow pass costs nothing on either; the lamp pass is a second compile.

### Warm-up one step a frame

`GameSession._warm_shaders` used to add every model at once, then the lamp:
one frame compiled everything, then the lamp forced a second round. Now the
lamp goes first and one model (or one effect group) is added per frame, so a
slow driver shows a moving loading screen, and the loading log lists the
slowest steps by name and shader (`warm-up: 21 steps in N ms; slowest: ...`).
The cover waits until the last step has drawn.

### Second and third native runs: the cache doesn't help

Both runs started and ended with 497 cached files, so Godot read every
shader from its cache, yet each still took 0.35-4 s to first draw (all
shaders: 21.2 s, then 14.2 s; terrain 4.0 s, then 2.5 s; chalk 0.54 s, then
0.34 s). On this AMD driver the cost is at first draw, not in compiling the
program, so neither the cache nor a precompile pass can remove it under
OpenGL. The lamp step now reads 0: those variants were cached in the first
run and cost nothing to load, unlike the colour pass.

What is left: fewer distinct shaders under OpenGL, or Godot's Vulkan /
Direct3D 12 renderer on Windows, which compiles pipelines in the background
with ubershaders and keeps a pipeline cache. The latter can be tried with no
code change: `BurrowWars.exe --rendering-method mobile` (this machine has no
Vulkan, so the look under it is unchecked). The probe now prints the renderer
that is actually running, not the project setting.

### Fix: Vulkan on Windows

A 316-s Menagerie match on the laptop with `--rendering-method mobile`
(Vulkan 1.4): 59.8 fps on average (60 fps cap), median frame 16.7 ms, p99
20.2 ms, one frame over 100 ms (206 ms, the match's own Menagerie tick, not a
shader), no shader freezes. Godot's Vulkan renderer compiles pipelines in the
background and keeps a cache, so AMD's slow first draw no longer stalls a
frame. `project.godot` now sets `rendering_method.windows="mobile"`; Linux,
macOS and the web stay on the Compatibility renderer (tested there and fine).
A Windows PC without Vulkan falls back to OpenGL on its own
(`rendering_device/fallback_to_opengl3`, on by default; checked here with a
Linux override on a machine without Vulkan). `--rendering-method
gl_compatibility` starts the old renderer on Windows.
