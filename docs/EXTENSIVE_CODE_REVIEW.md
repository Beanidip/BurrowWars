# Burrow Wars: extensive code review of `a1-sauce`

| | |
|---|---|
| Branch / HEAD | `a1-sauce` at `f165ac9809f15d9ccb93979e43df9137d22f0dd4` ("Version 2.4.1"). Every `file:line` below is at this SHA. |
| `config/version` | `2.4.1` (`project.godot:10`) |
| Date, engine | 2026-12-19, Godot 4.7.2.stable.official (headless, no GPU) |
| Nature | Read-only audit. Nothing tracked was changed; this file is the only change. |

**Read this first: limits of this audit**

- **The request arrived cut off** in the middle of pillar 6 ("...audit them for instability. Then review"). The rest of pillar 6, all of pillar 7 and any format rules were never received. Pillar 6 is covered by its title; pillar 7 below ("Testing, CI and release readiness") is my inference and is labelled so.
- **The first pass was wrapped up early** at the owner's request (usage limit). Pillar 5 (art pipeline, import settings, generator scripts) has since been completed from the art reviewer's notes; its findings (ART-01 to ART-14) are **as reported** unless marked verified. Part of pillar 1 (dead code sweep, state-machine review of `bot_brain.gd`) is still incomplete. Each section lists what was not covered.
- **Some findings are now fixed on branch `a4-saucereview`.** See "Fixed on this branch" before the roadmap. Line numbers still refer to `f165ac9`.
- The work was split across parallel reviewers. I re-read the cited lines for every High finding and most Medium ones (marked **verified**); the rest carry the reviewer's quote but were not independently re-read (**as reported**).
- Nothing was run on a GPU. All timing and layout figures are arithmetic or reading, not measurements, unless stated.
- **Rubric provenance:** `GAMEDEV_AGENT_TRANSLATION_LAYER.md` is not on `a1-sauce`. It exists only on branch `docs/polish-audit` (commit `67679c3`), together with `docs/POLISH_BACKLOG.md`, an earlier audit of this same HEAD. The copy the owner uploaded is byte-identical to that branch's copy. I treat POLISH_BACKLOG as one more earlier audit.

## Top findings

| # | Severity | Finding | Section |
|---|---|---|---|
| 1 | Blocker (public release) | Exports left out the Fredoka and Nunito font licences (ART-01, fixed on this branch); about 17 legacy UI images and 21 old sounds marked "must not ship" are still loaded (REL-01, a smaller set than first reported) | 5, 7 |
| 2 | High | The full gate is red at HEAD and CI cannot see it: the controller run fails since `f1475eb` removed the last Upgrades item | Baseline |
| 3 | High | Anti-cheat: wearing a glider or jetpack switches the sideways speed budget off for good (NET-01) | 3 |
| 4 | High | Peers that never say hello, send a wrong version or are refused as "server full" are never disconnected (NET-03) | 3 |
| 5 | High | Fuse sparks pulse at up to 11.5 Hz against the repo's own 1 Hz photosensitivity rule (GJ-04) | 4 |
| 6 | High | Online, none of your own movement effects play locally; they wait for a server round trip (GJ-06) | 3, 4 |
| 7 | High | Learn to Play: the Post-it covers the Workshop and the Results screen, and its last instruction cannot be followed (UI-12) | 4 |
| 8 | High (needs a screenshot) | Bottom-left HUD cluster has 13 px of clearance and jumps about 130 px on a Menagerie respawn or in Free Build (UI-06) | 4 |
| 9 | Medium | Enemy-break refund pays the builder and gives the breaker the gizmo: scrap can be minted (CB-01) | 6 |
| 10 | Medium | The loading screen can switch the main viewport's 3D off before the shader warm-up has drawn every step (RP-01) | 2 |

## Rubric

The criteria, restated from `GAMEDEV_AGENT_TRANSLATION_LAYER.md` (TL) in its own terms. Findings cite these as "TL §n".

**TL §1, translation matrix (rows used here)**
- Movement: coyote time 80-120 ms, input buffering 100-120 ms, variable jump height, frame-rate independent movement, controller as an explicit finite state machine.
- Punchy hits: hitstop 30-70 ms as a local animation freeze, 1-2 frame white flash, trauma-squared shake driving Perlin offset/roll, spring-damper squash and stretch, FOV punch, directional particles, layered SFX with ±8% pitch.
- Lots of props: MultiMesh instancing with per-instance data, LODs, Poisson placement; never thousands of draw calls.
- Bullets and particles: object pooling; spatial hashing instead of nested O(n²) proximity loops.
- Smart enemies: behaviour trees, utility AI, GOAP or flow fields + boids; NavMesh for 3D pathfinding.
- Camera: spring arm with sphere cast (not a single ray), look-ahead, spring-damper smoothing.
- Multiplayer: listen server + Steam relay, authoritative validation, client-side prediction, snapshot interpolation, delta compression, lag compensation.
- Stable contraptions: fixed timestep 60-120 Hz with visual interpolation, CCD on fast projectiles, mass ratios within 1:10.
- UI: diegetic where immersive, input abstraction with full rebinding and glyph swapping, colourblind-safe shape signifiers, hold-to-toggle options, readable 12 px+ at Steam Deck 1280×800.
- Audio: adaptive stems, ±8% pitch and ±2 dB volume jitter, reverb zones, occlusion, ducking during explosions.

**TL §2 Profile D** Papercraft: tilt-shift macro DoF, matte roughness 0.82-0.95, 12 FPS stepped motion with per-frame micro-jitter, cycling fingerprint normal maps, wrap-lighting paper SSS, WPO paper-crinkle reactions. Voxels: chunk greedy meshing on background threads, baked per-vertex AO, sparse voxel octrees for microvoxels.

**TL §3 cost tiers**
- 🟢 Low (default everywhere): per-pixel math moved to the vertex shader, ORM packing and atlases, Bayer dither in place of alpha fades, Fresnel/WPO/depth/stencil tricks, lighting and noise baked to textures.
- 🟡 Medium (selective, toggleable): triplanar, half-res SSAO, 2D SDF, wrap-lighting SSS, screen-space post (tilt-shift, Sobel, CRT). "Always expose quality toggles or auto-disable screen-space passes on low-spec / Potato-mode presets."
- 🔴 High (hard budgets): POM capped at 8-16 steps and faded by distance; raymarching ≤ 32 steps with jitter; SSR with cubemap fallback; distance-based tessellation.

**TL §4 Godot 4:** `shader_type`, explicit `hint_screen_texture` / `hint_depth_texture`, colour uniforms `: source_color`; never `SCREEN_TEXTURE` / `DEPTH_TEXTURE`; in Compatibility avoid compute shaders, 2D `DEPTH_TEXTURE` and `discard` in opaque spatial shaders.

**TL §5:** deterministic unit tests first; delighted albedo for generated textures; diagnose CPU vs GPU before optimising; pre-warm shaders; data-driven registries (JSON/YAML).

**Repo rules on top** (CLAUDE.md, DEV_GUIDE, STYLE_GUIDE): clear-centre HUD with fixed places; one source of truth for item lists; only `Match` mutates state; team colour is an accent; three-beat juice (anticipation 0.05-0.20 s, pop with 30-50 ms hitstop, settle with 3-6 pooled scraps and a craft sound); nothing pulses faster than 1 Hz; Potato budget (STYLE_GUIDE §5: render scale 0.75, no sun shadows, 0 OmniLights, far 85, particles 25%, remesh 4/2); `cast_shadow = OFF` on small parts; shaders warmed in `GameSession._warm_shaders`.

### Where the rubric and the repo disagree (reported, no side taken)

| TL says | Repo says / does |
|---|---|
| NavMesh for 3D pathfinding (§1) | `docs/NAVIGATION_RECAST.md` measured and rejected it; grid A* (`bot_path.gd`) and flow fields (`MenagerieSystem.NavField`). Flow fields are one of TL's own options for hordes. |
| Controller as an explicit FSM (§1) | `rat.gd` / `player_controller.gd`: about 25 flags and timers ordered by early returns (FS-11). Match phases: about 7 booleans, no phase enum (MC-04). |
| Spatial hashing, no nested loops (§1) | Used for glue pools only; other pair loops are bounded by caps (MC-07, CB-06). |
| Data-driven registries in JSON/YAML (§5) | Items and classes are GDScript constants (`class_defs.gd`); only rule presets are JSON. RELEASE_REVIEW deferred mods to after launch. |
| Client prediction, delta compression, lag compensation, Steam relay (§1) | Own rat is client-authoritative and server-validated; full snapshots; no lag compensation; no relay (NET-09). |
| Hitstop 30-70 ms animation freeze (§1) | STYLE_GUIDE 30-50 ms; code 35 ms, a camera pin only (FS-10). |
| 1-2 frame white flash (§1) | No hit flash exists; STYLE_GUIDE §4 forbids strobing (FS-12). |
| Trauma² driving Perlin noise (§1) | Trauma² driving summed sines. |
| 12 FPS stepped motion + micro-jitter (§2 D) | STYLE_GUIDE 4b keeps rats, cheese, projectiles and machines smooth on purpose; no micro-jitter anywhere (GJ-09). |
| Roughness 0.82-0.95 (§2 D) | Met on paper; foil cards deliberately use roughness 0.4, metallic 0.6 (`card_lite.gdshader`). |
| SVO for microvoxels (§2 D) | Dictionary of 343-byte masks per carved block. |
| Avoid `discard` in opaque spatial shaders on Compatibility (§4) | No `discard` keyword, but alpha-cut cards (`ALPHA_CUT_DISCARD` sprites, alpha scissor) are the house style. |
| Diegetic UI (§1) | Fixed-corner paper HUD by rule; 3D pins only for pings. |
| Pulse limit | STYLE_GUIDE §4 "1 Hz or slower"; DEV_GUIDE 4.2 "about 0.8 Hz". |
| Clear centre, "no centre banners" (CLAUDE.md, STYLE_GUIDE §2) | HUD_MESSAGES.md allows the 3-2-1 countdown; the comms wheel and world markers also draw there (UI-04). |

## Baseline

| Check | Result |
|---|---|
| `tools/check.sh --fast` | **PASS**. FAST subset 146 cases, 2,912 checks, 0 failed; smoke 0 failed, 3 skipped (need a display). 132 s. |
| `tools/check.sh` (full) | **FAIL**, 27 min. Import PASS, boot PASS, smoke PASS, gameplay suite PASS (310 of 310 cases, 6,354 checks), **controller run FAIL**, all 9 net checks PASS. |

**BL-01 (High, verified, new): the full gate is red at HEAD.** `tests/pad_runner.gd:297` expects five Workshop category chips. `Hud.shop_pages` (`hud.gd:2462-2469`) lists only categories that have items, and `f1475eb` "Remove the Gate Shoes upgrade" emptied `upgrades` (`class_defs.gd:160`). Reproduced twice by running `res://tests/pad_runner.tscn` alone. CI runs only `--fast` (`.github/workflows/fast-check.yml`), so it stays green. Fix: update the test or hide the category by rule; S.

**BL-02 (Low):** when a step fails, `check.sh` prints only filtered leak lines, not the failing assertion. **BL-03 (Low):** `docs/TEST_RESULTS.md` is stale (2026-12-09, v2.3.0, "180 tests, 2,798 checks").

All runs were done in a scratch copy made with `git archive`; the audit tree was never touched by Godot.

## Project facts, verified

| Stated | Found |
|---|---|
| ~61,000 lines in ~210 files under `scripts/` | 61,638 lines in **154** files under `scripts/`. 211 is the repo-wide `.gd` count (scripts + tests + tools, 88,720 lines). |
| 20 shaders in `assets/shaders/` | 19 there plus `probe/terrain_before.gdshader` (dev probe, ships in the build). |
| Only non-test scene is `scenes/main.tscn` | True, plus the tool scene `tools/make_paper_theme.tscn`. |
| Autoloads Log, Config, Inputs, Sfx, Net | True (`project.godot:16-22`). |
| Largest files | match.gd 4,555; hud.gd 3,520; menagerie.gd 2,840; player_controller.gd 2,209; arena_kit.gd 2,076. All five were read in full. `tests/test_runner.gd` is 19,795. |
| Renderer, lights 16, atlas 0 | True. |
| Graphics levels | True; the table is `Graphics.PROFILES` (STYLE_GUIDE §5 calls it `LEVELS`). |
| Four RPCs named | There are 12 `@rpc` functions, all in `net.gd`. |
| No physics or navigation nodes | True. Only `tests/dev/nav_probe.gd` uses `NavigationServer3D`. |
| Fixed tick | 60 Hz by engine default; `project.godot` has no `[physics]` section. `gizmo_arcs.gd:22` hard-codes `1/60`. |
| `a3-sauce` is the working branch | **Drift.** `a1-sauce` == `main` (`f165ac9`). `a3-sauce` (`f1475eb`) is an ancestor 7 commits behind; `a2-sauce` is 10 behind. CI does not trigger on `a3-sauce`. |

**Doc drift (one finding, DOC-01, Low, S):** CLAUDE.md:25 and DEV_GUIDE 6.1 name `a3-sauce`; DEV_GUIDE 6.1 says PROTOCOL 37, 6.4 says 25 (code: 38), and says `exp/papercraft-juice-pass` is unmerged (it is in a1-sauce); DEV_GUIDE 6.5 file sizes and "266 tests" are stale (310); ARCHITECTURE.md lists 9 request methods (40 in `on_act`) and "6 chunks per frame" (12); DEV_GUIDE 2.1 lists 7 signals (10) and 12 subsystems (18); DEV_GUIDE 4.4 omits three shaders; MULTIPLAYER.md says bans do not exist (they do) and that the admin password is protected in transit (it is not, NET-05); KNOWN_ISSUES says bots ping (no bot code calls `pings.send`) and is dated v2.4.0; PERF_AUDIT's "Compatibility renderer only" premise is false on Windows since its own §13; macOS preset still says version 2.2.0 (`export_presets.cfg:152-153`); HUD docs say the hand note is "under the crosshair" (it is above the stamina bar); `graphics.gd:19` header says 12 eye lights (profile: 8).

## Earlier findings, re-checked

| Document | Result at HEAD |
|---|---|
| **PERF_AUDIT.md** (20 ranked items) | 13 fixed, 5 partly (#4 shadows, #5 bot planning, #7 particle pooling, #8 remesh spike, #17 mipmaps), 2 open (#18 microvoxel merging, #19 unindexed chunk meshes). All 22 items it marks done were found in code. Still open from it: `_shockwave` mesh per call; moon/Express halo materials per instance; carve events uncompressed (`net_server.gd:571, 594`); particle caps per level; `scrap_paper.png` has no mipmaps but is sampled with them; real-GPU profiling. |
| **RELEASE_REVIEW.md** (29 rows) | Fixed: credits screen, project name/icon, display settings, controller support, movement validation, rate limits, threaded remesh, tutorial, atomic saves, 16v16, web fixes, snapshot bandwidth. Open: legacy assets (ledger exists, assets remain), Steam/relay (RR-4), server list URL on raw `main` (RR-12), UI scale, on-screen keyboard, macOS signing, join snapshot masks uncompressed (RR-23), generic host-left message (RR-24), no dedicated-server preset, no `tr()`, no colourblind option, mods. |
| **CODE_REVIEW.md** (36 defects, 13 structural) | 31 defects confirmed fixed, 5 not traced (CR-11, 16, 33, 35, O4/O5). Structural: file splits still open and all four files have grown. |
| **CODE_REVIEW_PRINTER.md** | All A/B/C rows fixed except C2 (near zip lines rebuild every frame, open). `route_alert` to both teams is now fixed (`net_server.gd:45`), though the doc still says not. Late joiner on the scanner: open (in KNOWN_ISSUES). Warm-up label "Clothesline" lands on the origami model: still true (`game_session.gd:213`), log label only. |
| **NOTIFICATION_AND_PING_AUDIT.md** (210 rows) | Most recommendations were carried out (float text, intro lines, duplicate toasts, markers, server-side team filtering); the doc was never updated to say so. Still open: N148 knockout toast still goes to everyone (`menagerie.gd:1979`), N101, N185 (strings present, display not traced). About ten rows not traced. Its "flashing" section missed the fuse sparks (GJ-04). |
| **KNOWN_ISSUES.md** | Rows confirmed still true: legacy assets, no servers, port forwarding, no bug-report link, score passes goal (`match.gd:1339`), leak lines, late joiner/printer, bots and carved blocks, bots sparing builds, stuck bot 24 s (4 × 6 s, `bot_brain.gd:1104`), Sticky Hands, Steam, signing. Wrong: "bots ping". Spring, pantograph, chisel, machine-size rows not re-checked. The camera row is explained by FS-03. |
| **TEST_RESULTS.md** | Stale (BL-03). |
| **POLISH_BACKLOG.md** (not on this branch) | All its numbers check out except: "backdrop is MultiMesh" (rings are ArrayMesh; trees are MultiMesh), "TNT smoke puffs" (TNT makes no smoke; `_smoke` is called by the cannon only), "each thrown thing has a trail" (the trails are Express cheese and moon). "Jump buffer meets the standard" overstates it (FS-02). It omits the most frequent allocation, `FxSprite` (GJ-01). All 17 items remain open. |

## 1. Architecture, GDScript hygiene and tech debt

**Static typing, measured by the engine** (all 211 scripts loaded with every warning enabled; 22,923 warnings). In `scripts/`:

| Warning | Count | Worst files |
|---|---|---|
| UNTYPED_DECLARATION | **83** (77 `for` variables, 4 parameters, 2 functions) | menagerie_view 16, paw_props 14, menagerie 9, game_session 6 |
| INFERRED_DECLARATION (`:=`) | 10,470 | house style, typed by inference |
| UNSAFE_CALL_ARGUMENT | 2,727 | match 272, menagerie 160, net_client 140, hud 129, player_controller 127 |
| UNSAFE_CAST | 304 | hud 37, menagerie 20, grapple 20, net_server 18 |
| UNSAFE_METHOD_ACCESS | 89 | match 28, siege 14, menagerie 10 |
| RETURN_VALUE_DISCARDED | 1,195 | |

Typing discipline is good: 83 truly untyped declarations in 61,000 lines. The unsafe-call counts come from Dictionary/Variant structs (wire packets, markers, TNT records, `aim`), which is where a typo becomes a silent bug (MC-15).

**Disabled warnings** (9 in `project.godot`): I read every suppressed site class and found no outright bug. Notable: `-1` passed as a block id in eight arenas (INT_AS_ENUM); `owner` locals shadowing `Node.owner` in `match.gd` (430, 463, 1830, 3383, 3785, 3841); `step`, `seed`, `len`, `load` used as names. Recommendation: re-enable `shadowed_variable_base_class` and `shadowed_global_identifier` and rename; leave `integer_division`.

**Late findings from the hygiene pass (as reported, not re-read by me):**
- **HY-11 (Medium):** a corrupt `career.cfg` or `loadouts.cfg` is treated as "no file" (`career.gd:38-40`, `player_controller.gd:871-874`), so the next save overwrites it and lifetime totals, hat unlocks and favourites are lost silently.
- **HY-10 (Medium):** there is no debug gate in `scripts/`. A listen-server host who opens the hidden Shift+F3 panel and runs the benchmark sets `m.bots_paused = true` on the authoritative Match (`visual_bench.gd:91`), freezing bots for everyone.
- **HY-12 / HY-13 (Low):** of 100 `static var`s only `VisualSwitches._off` survives between matches, contrary to its own doc; 9 unreferenced functions and 16 unused constants, including 4 `Config` tuning knobs that do nothing. Lists are in the reviewer's notes, not reproduced here.
- Clean: 0 string-named signals, 0 TODO/FIXME, no `class_name` collisions, no `$`/`%` node paths, no cyclic preloads.

**HY-W1 (Low, new): "warnings as errors" is not enforced.** Headless Godot prints no GDScript warnings and the gate greps only ERROR lines, so default-level warnings fire today: unused `chalk_view.gd:160 seg_start`, `office_events_view.gd:113 pos`, `goal_hint.gd:37 m`, dead `hud.gd:95 _wheel_key` and `:96 _ability_ids`, six unused variables and four narrowing conversions in tests.

**Authority rule.** No view was found mutating gameplay state, with these exceptions:
- **HY-01 (Low):** `rat.flying` toggled from UI in two places (`hud.gd:3389`, `player_controller.gd:383`).
- **HY-02 / MC-04 (Medium):** match end is written by hand in three places (`match.gd:1366-1368`, `menagerie.gd` `_finish`, `net/admin.gd:213-216`); admin also writes `r.team`. There is no `Match.finish()`, no phase enum, no draw or time limit, and most systems keep stepping after `over`.
- **HY-03 (Low):** tutorial and `bot_brain.gd:106` write inventories directly (bots get free stair dirt every think).
- **MC-14 (Low):** "only Match" is really "Match and its 18 systems": systems call `m._check_win`, `m._rng`, `m._mark_placed`, `m._give_gadget` and write public state directly. Three systems share `Match._rng`, so draw order is part of determinism.
- **MC-03 (Medium, as reported):** request gates are inconsistent: `can_place_at`, `drop_cheese`, `try_buy`, `try_change_class` never check stun or the five held states. **MC-01 (Medium, verified):** `_ab_superdig` (`match.gd:4321-4330`) checks reach only, skipping the line-of-sight and `TARGETABLE` checks `try_dig` applies (`:1438-1441`). **MC-02:** `respawn` has no cooldown and clears stun (`match.gd:3190-3204`): a free instant recall (design call).

**Coupling. HY-05 (Medium):** 110 cross-script uses of underscore-private members in 28 files. `MatchView._sound/_burst/_sprite` is the de-facto public FX API for four other views; `anti_cheat.gd` reads `rat._world` six times. No `get_node` path that assumes tree shape was flagged in the files read, beyond `node.get_node("Spark")` on self-built nodes.

**Autoloads.** `Config` is 579 constants plus one ConfigFile. No constant is mutated at run time and no simulation file reads a player setting, so the two halves are already independent; a split is navigational, not urgent. **HY-06 (Low):** settings are not type-checked or clamped on load (`config.gd:620-621`; `fov=0` or `team_size=99` in a hand-edited file goes straight through). `Net` as the single RPC surface is appropriate and well contained (HY-07).

**One source of truth.**
- **HY-08 (Medium, verified):** `net_codec.gd:16` hard-codes the class list; an unknown class encodes as 0 and every client silently draws a Digger. `ClassDefs.ORDER[... % 4]` in `game_session.gd:432` and `dedicated_server.gd:253`.
- **HY-09 / UI-13 (Low):** a new gizmo must be added in up to ten parallel lists (`ClassDefs` ×4, `PlayerController.GIZMOS`, `PawProps.KIND`, `GizmoModels.has`, `IconSheet.IDS`, `Match.FREE_ITEMS`/`STRIPS`, `GizmoArcs`); `Hud.RECOMMENDED` and emote lists are copies. No registry-consistency test.
- **GJ-07 (Low):** the fx dispatch is a 470-line string `match` with no default; presentation for one effect is spread over about eight places. 182 kinds emitted; `double_jump` is emitted and handled nowhere.

**Dead code found:** `Match._nearest_poi` (4267-4275); `hud.gd` `MAT_SHORT`, `_wheel_key`, `_ability_ids`, `ABILITY_W`, `SLOT_WIDE`/`_fitted`, `_style_slot_on`; `sheets()` in `terrain.gdshader:129` (never called); unreachable `rat.gd:442-448`; `ZiplineView.hum_pitch` (computed, never played); `graphics.gd:39` Potato `shadow_map` (unused).

**Seams for the oversized files** (least risk first):
- `match.gd` (96 vars, 230 funcs): net pack/apply pairs → `MatchSync`; teleporters (2426-2566); jam and tape; chisel and pantograph (2568-2766); economy (4355-4555); loose pickups incl. the 222-line `_step_pickups` (3535-3757); blasts (after `hit_team` becomes a parameter, MC-12); scoring and match end. About 1,500 lines stay.
- `hud.gd`: Workshop + Stash + Class + Paint + Pack (2231-3295, about 1,060 lines) → `HudMenus`; pause menu (3317-3492); markers and toasts (1878-1973) → `HudFeed`; pocket cards → `PocketBar`.
- `menagerie.gd`: `NavField` (126-317) to its own file; data tables; sentries; heat map. Leave `_think`/`_steer`/abilities for last.
- `player_controller.gd`: pockets (580-1008) first; then camera/feel; then ghosts and previews.
- `arena_kit.gd`: secrets pass (1677-2076), rat civilisation (1406-1675), underground + biomes (443-1309). RNG call order must be preserved or every seeded map changes.
- `match_view.gd`: showroom (306-422); pickup visuals (about 480 lines); effect primitives → `FxKit`; rumble table; dispatch as data last.

Not covered: `bot_brain.gd` state machine beyond the architecture note in section 6; a full dead-code sweep; `tests/` hygiene.

## 2. Compatibility renderer and Potato performance

### Shader table

No shader uses `SCREEN_TEXTURE`, `DEPTH_TEXTURE`, `hint_depth_texture` or `discard`. "tex" is `texture()` reads per fragment.

| Shader | Used by | Render mode | tex | Loops | Tier | Verdict |
|---|---|---|---|---|---|---|
| terrain (588 lines) | VoxelWorld, Papercraft only | cull_back, lambert, no specular | 1 | cheese holes 3, shroom dots 2; `sheets()` 3×3 is dead code | 🟡 | OK. Detail fades by distance (38 blocks); "POM" is a single parallax offset, not a march, so the 🔴 cap does not apply. Remove `sheets()`. 2 unhinted colours. |
| terrain_lite | VoxelWorld, Paper Lite (default) | same | 1 (array) | 0 | 🟢 | OK. 2 unhinted colours. |
| terrain_smooth | VoxelWorld, Smooth and Potato | same | 0 | 0 | 🟢 | OK. 2 unhinted colours. |
| paper_sky | GameSession, all levels | sky | 0 | 6 (moon holes, night only) | 🟢/🟡 | 3 noise calls per pixel on Potato too; consider a baked texture. 7 unhinted colours. |
| tilt_shift_diorama | DioramaBlur, loading screen | canvas_item, `hint_screen_texture` | 10 / 6 / 2 (taps 9/5/0) | 0 | 🟡 | See below. Centre texel read twice (lines 30, 51). |
| paper_card | PaperKit, Papercraft | cull_back, lambert, GGX | 0 | 0 | 🟢 | OK. Clear variant made by string-patching the source (RP-10, fragile). |
| card_lite | PaperKit, Lite | no specular | 1 | 0 | 🟢 | OK (foil roughness is deliberate). |
| card_smooth | PaperKit, Smooth/Potato | no specular | 0 | 0 | 🟢 | OK. |
| paper_water | VoxelWorld | blend_mix, unshaded, cull_disabled | 0 | 0 | 🟢 | OK. |
| water_lite | VoxelWorld | same | 2 | 0 | 🟢 | OK. |
| water_smooth | VoxelWorld | same | 0 | 0 | 🟢 | OK. |
| rat_rim | RatSprite | unshaded, cull_disabled, alpha scissor 0.5 | 2 | 0 | 🟢 | OK. |
| warm_rim_shell | MatchView | unshaded, cull_front, depth_draw_never | 0 | 0 | 🟢 | OK. |
| crumple | CrumpleView | unshaded, blend_mix | 1 | 0 | 🟢 | OK; has an explicit sRGB branch for renderer parity. |
| chalk | ChalkView, GizmoArcView | unshaded, blend_mix | 0 | 0 | 🟢 | OK. |
| rainbow_chalk | GizmoArcView | same | 0 | 0 | 🟢 | OK. |
| fx_hue | FxSprite | unshaded, cull_disabled | 1 | 0 | 🟢 | 1 unhinted colour. |
| paper_flat | PaperBackdrop | unshaded, fog off | 0 | 0 | 🟢 | 3 unhinted colours. |
| paper_sea | GameSession | unshaded | 0 | 0 | 🟢 | OK; drawn on Potato too. |
| probe/terrain_before | shader_probe only | - | - | - | - | Dev tool; exclude from exports. |

**SH-01 (Low, known in POLISH_BACKLOG):** 16 colour `vec3` uniforms lack `: source_color` (TL §4). Adding the hint changes how values are read, so each colour needs re-picking and a Mobile vs Compatibility comparison.

**Does the tilt-shift pass run on Potato?** In a match, no: `DioramaBlur.wanted()` needs the setting (default off, `config.gd:556`) and `taps() > 0`; Potato has 0 taps and both the layer and rect are hidden (`diorama_blur.gd:24-25, 46-48`). **On the loading screen, yes (SH-02, Low):** `loading_screen.gd:105-113` always creates the rect with this shader and only sets `taps` to 0, so Potato pays a screen copy plus 2 reads per pixel until `_tilt.hide()` (:322). STYLE_GUIDE's "Potato never draws it" is not true there.

### Code-built scenes

- **RP-01 (Medium, verified mechanism, unmeasured effect, new).** `_warm_shaders` draws about 26 steps, one per frame, on a rig parented to the player camera (`game_session.gd:61-63, 94-114`), with the effects step last. The loading screen goes live after only `WARM_FRAMES = 8` frames once nearby chunks are ready, then sets `get_viewport().disable_3d = true` (`loading_screen.gd:184-187, 246`). On a fast machine or small map, later warm steps may never be drawn. Fix: make `_go_live` wait for warming to finish. S.
- **RP-03 (Medium, verified; partly PERF_AUDIT #8).** `remesh_place` 12 equals `remesh_batch` 12 on every level but Potato, and `_drain_places` caps by count, not time (`voxel_world.gd:684-690`), so a whole batch uploads in one frame on the default level. `_frozen_copy` duplicates the 1 MB grid per batch (:699-701) while the comment at :630 says it costs nothing. Fix: drain by a 2-3 ms budget, as `_prebuild_place` already does.
- **RP-S1 (suspected, possibly High for one preset).** "Web (no threads)" has no fallback: `threaded_remesh` is never set false, so batches would mesh on the main thread. Needs a run in that export.
- **RP-02 (Low):** warm-up covers only the current look and mode. Not warmed: office-events strips, tape, bell, drop-in, contraption materials, BlobShadows and DioramaBlur when switched on mid-match, `CaptureView.pulse`.
- **GJ-01 (Medium):** every effect sprite is a new `FxSprite` node (`fx_sprite.gd:42`; 47 call sites) on the commonest events (dig hit, break, jump, land), with no Potato gate. **GJ-02 / RP-04 (Medium):** `comic_burst`, `_smoke`, `_shockwave`, `_moon_ring`, `_float_text`, `_bank_chips`, Menagerie `_puff`/`_confetti`/`_tracer` and `CaptureView.pulse` build nodes, meshes, materials and tweens per call. Only paper bursts use the 20-emitter pool.
- **RP-08 (Low):** separate nodes that should merge: tool models (8-11 draws per held tool; the Menagerie merge helper would make it 1-2), carried cheese (6 per rat), cloud strings (16 unique meshes). Worst case 12-21 draws per rat.
- **RP-05 (Low):** on Potato each rat draws both its own contact quad and a BlobShadows disc. **RP-09 (Low):** carried cheese boxes still cast shadows (`rat_sprite.gd:142-148`).
- **RP-07 / UI-14 (Low):** per-frame work regardless of level: a format string per rat per frame (`rat_sprite.gd:556`), a full-screen multiply rect that multiplies by white all day in Menagerie (`menagerie_view.gd:85-95`), `PaperProps._process` while hidden, HUD rebuilding unseen text, Workshop re-quoting every price each frame, ZiplineView rebuilding every near line each frame.
- **RP-06 (Low; PERF_AUDIT #18/#19):** gizmo cells are meshed as full unindexed boxes (a ladder cell is 504 vertices).
- **CB-05 (Low):** each NavField is about 8 MB; five on the host, one per client. Matters for web.

**Sound:** OmniLights: 4 creation sites, worst case 6 + 8 + sun = 15 under the limit of 16, all without shadows, **0 visible on Potato**. One `SubViewport` (loading diorama, freed). 8 `CPUParticles3D` sites, all through `Graphics.fx_amount` (25% on Potato), trails off on Potato. No GPUParticles, Decal or CSG. Sun shadows really off on Potato. Greedy, threaded, AO-baked chunk mesher. `PaperKit.mat` caches materials by quantised colour. Flowers, trees, blob shadows, halos, crumbs, tape, crumples are MultiMesh.

Not covered: the bodies of about 15 small view files were grep-only; nothing was profiled; Windows (Mobile renderer) appearance was not compared.

## 3. Multiplayer, netcode and authority

**RPC surface (12, all in `net.gd`):** client → server `_c_hello` (reliable), `_c_input` (unreliable_ordered, 30 Hz), `_c_act` (reliable), `_c_aim` (unreliable_ordered); server → client `_s_welcome`, `_s_world`, `_s_snap` (unreliable_ordered, 20 Hz), `_s_events`, `_s_private`, `_s_kick`, `_s_notice`, `_s_refuse`. All `call_remote`; `server_relay = false`; the acting rat always comes from the sender id; `bytes_to_var` never decodes objects; all on channel 0. `on_act` (40 method names) gates on seat lookup and a token bucket (30/s, burst 60) before type-checking arguments.

| ID | Sev | Finding | Evidence |
|---|---|---|---|
| NET-01 | High (verified) | Wearing a glider (12 scrap) or jetpack resets `st["launch"]` on every move, so the sideways budget never applies. Remaining cap is about 46 blocks/s against an honest sprint of about 8. Also true near belts and springs. | `anti_cheat.gd:265-272`, `net_server.gd:219` |
| NET-03 | High (verified) | Peers that never hello, send a wrong version, or hit "server full" are refused but never dropped. 31 ENet slots (15 hosted); WebSocket uncapped. | `net.gd:392-394`, `net_server.gd:85-88` |
| NET-02 | Medium (verified) | Stamina clamp adds `+ 2.0` per accepted input: about 60-90/s against a regen of 14/s. | `net_server.gd:231-232` |
| NET-04 | Medium | Bans are by peer address, which bans everyone behind the documented Caddy proxy. | `admin.gd:127-131` |
| NET-05 | Medium | Admin login failure counter is per peer id and resets on reconnect; password goes in clear over ENet/ws. | `net.gd:286-289, 359` |
| NET-09 | Medium (rubric gap) | Own rat is client-authoritative: the server adopts client p/v after checks. Correction is a hard snap (`net_client.gd:455-456`). Remote rats use an exponential chase with a teleport beyond 4 blocks (`:109-118`), not a buffered interpolation, so packet loss shows as rubber-banding. Full snapshots; no lag compensation (0.7 block slack, `match.gd:2988`); block edits are not predicted. | |
| GJ-06 | High (verified) | A replica only notes its own motion fx and waits for the server echo (`match.gd:885-893`). Own spring, jump, dash, jetpack, landing and placement effects arrive about 170-200 ms late at 150 ms ping (arithmetic). | `net_client.gd:76-79` |
| NET-10 | Medium | Late joiners miss: crack damage, gate damage, stash hits, lit TNT fuses, bubble timers, squeaker uses, printer trip (known), other rats' held/barrel/clip states. | |
| NET-06/07/11 | Low | `_c_hello` unbounded; `_c_input` yaw not checked finite, `fx` array and action string unbounded; blueprint mask bytes not range-checked (`blueprint.gd:173-175`). | |
| NET-08 | Low | Placing while stunned or held; `respawn` at any time (same root as MC-02/03). | |
| NET-14 | Low | Jetpack rise allowance ignores cooldown (`anti_cheat.gd:197-204`). | |
| B3, RR-23 | Low (known) | Carve events and join-snapshot masks are sent uncompressed. | `net_server.gd:571, 594` |
| CB-04 | Low | Rat ids are reused (max + 1) and per-id state is never cleared on `remove_rat`: a joiner can inherit a leaver's downed timer, zip-line cap and refunds. | `match.gd:502-507, 590-600` |
| HY-08 | Medium | Class list duplicated in the codec (section 1). Changing it needs a PROTOCOL bump. | |

**Honest-player false positives:** none found by reading; the checks have generous grace windows (which is what NET-01 exploits). No test covers packet loss, late join, reconnect, hostile inputs or speed with a glider.

**Presentation is local only: confirmed.** `Engine.time_scale` is written only at `admin_panel.gd:99-102` (inside `if not hud.m.networked`) and reset at `game_session.gd:722`. The only pause is `get_tree().paused = not m.networked` (`hud.gd:2222`). Hitstop is a camera pin in `PlayerController`; `CamFeel`, FOV punch, `DropInView` and `SteppedTime` are read only by views; none touches `Match.step`, the physics tick or a packet. The gameplay suite runs `Match.setup(settings, false)` headless, 310 cases green. Exceptions to note: FS-06 (the 40 ms camera punch and hitstop pin ignore Reduced motion and Camera shake 0%).

Not covered: the subsystem methods behind `on_act` (siege, grapple, zip, dynamite, windup, menagerie, capture) were not each traced for abuse; snapshot size against MTU is an estimate.

## 4. Game feel, juice and core-loop readability

**Movement values**

| Item | Value | TL target | Verdict |
|---|---|---|---|
| Coyote | 0.10 s (`config.gd:28`) | 80-120 ms | Pass |
| Jump buffer | 0.12 s (`config.gd:29`) | 100-120 ms | Value passes; logic does not (FS-02) |
| Action (press) buffer | 0.12 s (`config.gd:27`) | 100-120 ms | Pass |
| Mantle | reach 1.2, lip 0.25, max rise 3.0, cooldown 0.25 | - | OK |
| Variable jump height | none | required | **Fail (FS-01)** |
| Frame-rate independence | fixed 60 Hz tick, timers in seconds, no `v *= k` damping, `draw_pos()` interpolation; mouse look not scaled by dt, stick look is | required | Pass |
| Hitstop | 35 ms, camera pin, frame-quantised (42 ms at 144 fps, 67 ms at 30) | 30-70 ms freeze | Partial (FS-10) |
| SFX pitch | ±0.08 **added**, not multiplied (`sfx.gd:88`) | ±8% | Partial (GJ-08) |

- **FS-01 (Medium):** no variable jump height (`rat.gd:539-546`).
- **FS-02 (Medium, verified):** the buffer is stored only in the last `else` (`rat.gd:539-560`), so an early press in the air spends the double jump or triggers a Ground Slam instead of buffering.
- **FS-03 (Medium):** third-person camera is one whole-cell DDA ray with no sphere sweep, smoothing or look-ahead (`player_controller.gd:1805-1810`); this is the cause of the KNOWN_ISSUES tunnel pull-in.
- **FS-04 (Medium, verified):** `_pad_triggers()` runs at `player_controller.gd:1516`, before the barrel/printer early-out at :1540, so a controller can place from inside a cannon or printer and the keyboard cannot.
- Low: FS-05 latched dash/gear presses fire later; FS-08 sprint drains stamina while gliding; FS-09 landing squash ignores fall speed and is an ease, not a spring; FS-07 `physics_jitter_fix` left at default with hand-rolled interpolation.

**Three-beat grammar.** A full per-gizmo table (48 rows) was produced; the summary of missing beats:
- **No anticipation:** wall spring, Angle Spring, conveyor ride, Elbow, Pinwheel, Desk Fan, Sticky Hand, Long Sticky Hand, cannon (the fuse sizzle plays with the shot, `gizmo_juice.gd:272-273`), crane, bulldozer, White-Out, Jam Jar, Mouse Trap, Sticky Trap, Squeaker, Cheese Decoy, Bubble, Magnet, jetpack, Paper Airplane, printer jam, zip-line.
- **No pop on the gizmo itself:** wall and Angle Springs (dust only), conveyor while carrying, Elbow, crane, Paper Airplane, Grapple yank/grab/break-free.
- **No settle:** Elbow, crane, bulldozer, Sticky Trap, Bubble, Magnet, Grapple Gloves, jetpack, Paper Airplane, zip release and snap.
- **No sound:** `double_jump` (unhandled), a rat riding a conveyor, zip transit hum, jump. Placeholder sounds on every Rube and zip-line hook.
- **Complete three beats:** floor spring, catapult, printer entrance and exit, Scissor Grabber, bell, paperweight, tape, TNT (minus smoke).
- Super Springs are indistinguishable from springs (no `Config.FEEL` row).
- **GJ-03:** TNT has no smoke though STYLE_GUIDE 4b lists it; its opaque starburst is up to 4 blocks wide for 0.41 s at the spot the player needs to read.

**Photosensitivity.**
- **GJ-04 (High, verified):** fuse sparks are a size pulse at `absf(sin(_t * rate))` with rate 6 → 36 rad/s (1.9 → 11.5 Hz) on Mobile TNT and 30 rad/s (9.5 Hz) on a stuck Impulse Grenade (`contraption_view.gd:370-371, 378-381`). It is exactly the "faster as it runs out" pattern the guide forbids. Mitigation: the spark is small. Also over 1 Hz as motion: zip twang 6 Hz, paperweight wobble 1.9 Hz.
- **GJ-05 (Medium):** `reduced_motion` is read in only two places (`cam_feel.gd:24`, `drop_in_view.gd:34`); no effect, HUD pop or pulse reads it.
- No full-screen flash exists anywhere. HUD pulses are at or under 1 Hz.

**HUD and UI.**
- **UI-06 (High, verified arithmetic, needs a screenshot):** the bottom-left group ends at x = 386 and the pockets start at x = 401 at 1280 wide. The Menagerie respawn shield (+28 px, `hud.gd:693-697, 1538`) or the Maestro's 6-cheese row (+34 px, :1867-1873) trips `_fit_side_panels` (:1417-1418) and the cluster jumps about 130 px up. Breaks "fixed size and place".
- **UI-01 (Medium, verified):** `_say_note` never kills its previous tween (`hud.gd:1287-1293`); a second note fades within a fraction of a second.
- **UI-02 (Medium):** toasts have no priority, de-duplication or minimum time; `_ready` can post four lines so the mode line is evicted at once. **UI-03:** toasts posted while the pause menu is open (Export map) are never seen.
- **UI-07 (Medium):** clipped labels: "Knocks 2/4  CLAMPED x2!" is about 170 px in an 86 px box (`hud.gd:1585`); the Favorites hint loses its key name; "+25 held" overflows 40 px.
- **UI-05 / UI-08 (Low):** setup banner, countdown, lobby banner, glide hint and hit tear are not hidden under dialogs; hand notes draw on top of the setup banner.
- **UI-09 (Medium):** no colourblind option, HUD/text scale, captions, hold-versus-toggle or stick dead-zone setting (constant 0.2, `inputs.gd:89`).
- **UI-10 (Medium), parity:** mouse buttons cannot be rebound; controller buttons only through a 16-step "Remap all" walk with no skip on a pad; menu hints print fixed LB/RB after a remap (`hud.gd:2309`); starring is raw `JOY_BUTTON_Y` (:1998). **UI-11 (Medium):** the Workshop's full item description is a hover tooltip only (`hud.gd:2571-2575`), unreachable on a controller or Deck.
- **UI-15 (Low):** three labels at 11 px (`hud.gd:719`, `results_screen.gd:408`, `rulez_panel.gd:248`).
- **GJ-08 (Medium):** 10 non-positional voices, no pan, no volume jitter, no ducking, voice stealing by round-robin, three different distance rules. **GJ-10:** dig sparks spawn on the crosshair; impulse shockwave is always blue; most movers carry no team accent.

**First ten minutes** (UI-12, High, verified in part):
1. Menu: the nudge is one 15 px line; the primary button is still the bots match (`main_menu.gd:213-224`).
2. Tutorial: no skip, no saved step (`tutorial.gd:26, 286`).
3. Step 2 "buy a Spring": the Post-it (layer 5, 360 px at x 16, `tutorial.gd:110-116`) overlaps the left of the Workshop. Nothing marks the base.
4. Step 3: text says pocket 4; the purchase usually lands in Favorites.
5. Steps never time out or re-hint.
6. Step 9: dropping the cheese re-runs step 8 with a marker on the now-empty hole (`tutorial.gd:262`).
7. Step 10: banking wins the match; the note then says to pause and quit, but pause is disabled after `over` (`hud.gd:1978`) and the note sits over Results.
8. Prompts do not refresh on a device change mid-step.
9. First real match: the mode line can be pushed off at once (UI-02); the "Next:" goal hint shows only when aiming at nothing (`hud.gd:1612, 1662`).

Sound: device swap mid-game, key-conflict detection, binding persistence, controller reach in menus, hints that retire after two uses, colour never the only signifier in the HUD.

Not covered: `docs/CONTROLS.md`; `results_screen.gd`, `comms_wheel.gd`, `main_menu.gd` bodies; Menagerie-view effects (35 `mm_*` kinds).

## 5. Papercraft visuals and asset pipeline

Completed after the first pass. The generator scripts, import settings and art documents were read; nothing was rendered, so judgements about the look come from shader and material code.

- **ART-01 (Blocker; verified; fixed on this branch):** every export preset's `include_filter` (`export_presets.cfg:9, 43, 69, 101, 133`) named only `LICENSE-pixelfx.txt` and `LICENSE-PixelifySans.txt`. `LICENSE-Fredoka.txt` and `LICENSE-Nunito.txt`, the two fonts the UI actually uses, were not exported, so the build shipped OFL fonts without their licence and Credits printed "(licence file missing: ...)" (`credits.gd:28-29, 100-103`).
- **REL-01 / ART-02 (Blocker for a public release; corrected):** the first pass overstated this. `docs/ASSET_LICENSES.md` is itself stale: the four rat sheets in `assets/rats/` are output of `tools/paper_rats.py` (576x1296), and `tools/make_sfx.py` synthesises 48 of the 69 WAVs. The real "must not ship" set is the 21 sounds marked "Old" in `docs/SOUND_LIST.md` and about 17 `assets/ui/burrow_*` images, still loaded at `main_menu.gd:173, 749`, `loading_screen.gd:384`, `hud.gd:207-208` and `icons.gd:363-364`. The ledger also leaves "Developer to confirm how the kit art was made" open. Fix the ledger first, then replace that smaller set.
- **ART-03 (Medium):** the rat tools documented in the art docs would overwrite the shipping sheets with a different cell size. Running the documented command breaks the rats.
- **ART-04 (Medium):** `docs/ART_SPEC.md`, `docs/ART_TO_MAKE.md` and `docs/SOUND_LIST.md` disagree with the files the game loads, so "what is still to make" cannot be read from them.
- **ART-05 (Medium, design call):** the per-block brightness tint `block_tint` (`terrain_lite.gdshader:36, 155` = 0.05; `terrain_smooth.gdshader:22, 68` = 0.07) draws the faint checkerboard that `docs/papercraft/STYLE_GUIDE.md:29, 34-35` forbids. Paper Lite is the default look, so most players see it.
- **ART-06 (Low):** the logo is imported VRAM-compressed and then decompressed at run time.
- **ART-07 (Low; verified; fixed on this branch):** `assets/blocks/scrap_paper.png` had no mipmaps while `terrain.gdshader:57` samples it with `filter_linear_mipmap`.
- **ART-08 (Medium):** team colour is defined in at least eight places; a palette change means eight edits.
- **ART-09 (Medium, accessibility):** teams differ by hue only (no shape or pattern). Blue against red is safe for red-green colour blindness, but there is no second cue.
- **ART-10 (Medium):** Potato `model_range` 40 hard-cuts Menagerie machines before fog starts at 50 (`graphics.gd:39`, `menagerie_view.gd:508-511`), so they pop in and out in clear air.
- **ART-11 / ART-12 (Low):** dead and dev-only files in `assets/` (`PixelifySans.ttf` is unused); `art/` duplicates 47 files.
- **ART-13 (Low):** the generators need Pillow and numpy and no document says so.
- **ART-14 (Low):** the rat sticker rim differs from the style guide's.
- **Suspected, not confirmed:** world and menu rats are dyed differently (linear against sRGB); 190 textures carry `detect_3d/compress_to=1`, so one 3D use can silently re-import them compressed; web presets have no mobile VRAM variants.
- **Sound:** generators are deterministic and seeded; the Lite atlas, audio imports and team accents on gizmos are in order.
- **Blocked by the art documents:** replacing the legacy UI images and the 21 old sounds, and bringing the three art/sound lists back in line with the build.
- **Import settings (from PERF_AUDIT re-check):** 192 PNG imports; 30 generate mipmaps; 8 are VRAM-compressed. `assets/blocks/scrap_paper.png` has no mipmaps while `terrain.gdshader:57` samples it with `filter_linear_mipmap`. `import_etc2_astc=true`; `default_texture_filter=0`.
- **Look consistency:** each of terrain, card and water has a variant per look, and the levels degrade sensibly (section 2). Papercraft detail exists only on `high`; the default `lite` relies on one atlas array.
- **Mixed cadences (GJ-09, Low):** a TNT blast shows a 12 fps scrap burst, a 15 fps pixel-art explosion sheet and a 60 fps starburst tween together. 20 of 23 effect sheets run at 15 fps on their own timer, against STYLE_GUIDE 4b ("none keeps its own timer"). The pixel-art sheets themselves sit outside the cardboard look.
- **Team colour as accent (GJ-10):** met on zip pennants, paperweight labels, bell tape, catapult band, wheel effects. Missing on most enemy-built movers. Impulse shockwave and the pinned rat path are blue for both teams.
- **Through-wall cues** still present: moon marker and landing ring, wheel pulse, spotlight, ping pins. `_moon_ring` (`match_view.gd:652`) should be checked against the allowed list.
- `docs/` holds 20 stale tracked `.import` files; `art/` (7.4 MB) is correctly ignored.

## 6. Movement solver, contraptions and bot AI stability

**Physics bodies: none.** A grep of `scripts/`, `tests/` and every `.tscn` for bodies, joints, areas, collision shapes and navigation finds only `tests/dev/nav_probe.gd`.

**Solver: sound.** Rats and machines sub-step at 0.3 block (`rat.gd:819`), cannonballs at 0.25 (`siege.gd:611`); the fastest launches (glove throw 37.5, cannon 36, catapult about 36 blocks/s) stay under one sub-step per 0.3 block, so no tunnelling. No energy gain (fixed throw velocities, clamped zip speed, damped crane). One fixed system order per tick (`match.gd:958-1015`). No unbounded recursion found. Machine frees are deferred to the end of the step. References are by id and re-resolved every tick. All RNG in scope is seeded from the match seed; no global `randf`.

| ID | Sev | Finding | Evidence |
|---|---|---|---|
| CB-01 | Medium (verified) | An enemy break pays the builder the full shop price and `_break` also hands the breaker the gizmo. Two players on opposite teams can mint scrap by breaking one spring back and forth; free-kit gizmos refund at shop price. `GIZMO_REFUND` is 1.0. | `match.gd:1571-1577, 1650-1664, 1915-1916` |
| CB-02 | Low | Menagerie machines take cheese that an arm, catapult or zip pin is holding; every other taker checks `p.rig`. | `menagerie.gd:764-769, 1349-1351` |
| CB-03 | Low | A machine killed earlier in `_step_autos` is still stepped that tick and can spend a mouse trap. | `menagerie.gd:2161-2176` |
| CB-04 | Low | Rat id reuse with uncleared per-id state (section 3). | |
| CB-06 | Low | Sentries are capped in the pack, not in the world (suspected); targeting is up to M ray casts per volley. | `match.gd:4511-4512`, `menagerie.gd:2626-2662` |
| CB-07 | Low | Bot planning budget is handed out first-come in `rats` order, and `_prep()` reruns outside the budget on every slice. With 30 bots the last pair can wait about 5.8 s (arithmetic). | `bot_brain.gd:1154-1161`, `bot_path.gd:276-277` |
| CB-08 | Low | The stuck ladder has an unreachable pillar-up rung in path modes and never asks whether the bot meant to move; a bot standing still on purpose (an escort) may be respawned after 24 s (suspected). | `bot_brain.gd:1102-1126` |
| CB-10 | Low | Liquid flow caps are cumulative per match (lava 1,200, water 2,500) and never decrease; late in a long match new openings stay dry. | `liquid_flow.gd:16-21, 108-112` |
| CB-11 | Low | The Shredder considers only the first 4,000 placed blocks in insertion order. | `menagerie.gd:1804-1808` |
| CB-12 | Note | Bots know every cheese deposit, enemy carrier and disguised pitfall through walls, and get free stair dirt. Traps are nearly worthless against bots. | `bot_brain.gd:106, 495-497, 578`; `bot_path.gd:112-114` |
| CB-09, MC-06 | Low | Small per-tick allocations (`autos.duplicate()` ×3, pickup dictionary rebuilt per tick, `.keys()` copies). | |

**Suspected, each needs a test:** a catapult holding a machine that dies; zip riders dragged through blocks built under the twine; two gizmos acting on one rat (Sticky Hand plus catapult); loose pickups crossing thin strip blocks at 0.6 block per tick (pickups are not sub-stepped); a colony bot spending below the pool floor through `use_wrench`.

**Bot architecture as built:** a scripted priority ladder re-run every 0.8-1.2 s, a reactive local stepper, and a sliced A* (1,500 expansions) asked for only when progress stalls. Roles come from id arithmetic. Machines use breadth-first flow fields built 260 cells per tick, so they steer on a field 3-6 s old in a fight; the code tolerates this. No boids or separation between machines.

**Test gaps:** stuck ladder and respawn; plan-slice sharing; `remove_rat` with Menagerie state; id reuse; liquid cap; what the breaker receives in CB-01; a held machine dying.

Not covered: `abandoned.gd`, `meteors.gd`, `cat_attack.gd`, `dynamite.gd`, `Match._step_pickups`, `Match._tele_check` (so TNT chain caps and teleporter loops are unassessed); lobby bot behaviour.

## 7. Testing, CI and release readiness (inferred pillar)

- **BL-01:** full gate red, CI blind to it (Baseline). CI should run the controller step, or the full gate nightly.
- CI triggers on `main`, `a1-sauce`, `a2-sauce`, `a1-mobile`, not `a3-sauce`, the branch the docs name.
- The suite is strong on rules (310 cases) and empty on: packet loss, late join, reconnect, hostile inputs, registry consistency, shader lint, warm-up coverage, bot soak.
- **Exports:** five presets, all `all_resources` with `tests/*, tools/*, docs/*` excluded. The probe shader ships. No dedicated-server preset. Windows and macOS unsigned; macOS version fields say 2.2.0. Both web presets were only boot-tested per RELEASE_REVIEW.
- **Release blockers already known:** legacy assets (REL-01); no public servers (`servers.json` empty) and the list URL points at raw `main`; hosting needs UDP 24565 forwarded with no relay; Steam not started; no bug-report link or crash reporting; no real-GPU, Steam Deck or web profiling on record.

## Fixed on this branch

`a4-saucereview` carries these fixes on top of `f165ac9`. The fast gate and the controller run pass with them; see the commit messages for detail.

| Finding | Fix |
|---|---|
| BL-01 | The controller test counts the categories that sell something, so the full gate's controller step is green again. |
| NET-01 | A glider or jetpack opens the sideways-speed grace only while the rat is in the air. New test cases. |
| NET-02 | Stamina slack tightened from 2.0 to 0.5. |
| NET-03 | Peers that never say hello are dropped after 10 s; refused peers are disconnected. |
| CB-01 | An enemy breaking a gizmo refunds the builder and no longer also hands over the gizmo. New test check. |
| CB-02, CB-03 | Menagerie machines ignore cheese held by an arm; a machine melted by lava is skipped for the rest of its step. |
| MC-01 | An online player's Super Dig needs line of sight, as a normal dig does. |
| GJ-04 | Fuse sparks swell instead of blinking faster than 1 Hz. |
| UI-01 | The hand note's fade no longer fights the next note. |
| UI-12 (part) | The tutorial Post-it steps aside for dialogs and the Results screen. |
| UI-12 | (`claude/project-thread-s6d5k8`) The closing line is on Results with Main menu as its first button; the step is saved and resumed; the base is marked; Favorites named; a dropped cheese marked where it fell; tips after 40 s; keys refresh on a device change. Not done: a skip button, step time-outs. |
| UI-02, UI-03 | (same branch) Toasts: minimum 1.5 s on screen, pinned opening lines, repeats count up, no ageing under a menu. |
| UI-05, UI-08 | (same branch) Banners, countdown, glide hint, hit tear and hand note hide under dialogs; the hand note stacks above the Setup banner. |
| UI-06, UI-07, UI-15 | (same branch) Bottom-left group has a fixed width (shield over the portrait, cheese pips fit `ID_W`, short clamp line); `_fit_side_panels` deleted, corner panels placed from the window size only; the 11 px labels are 12 px; dead HUD members removed; the Favorites key is early in the Workshop line. Smoke checks at 1280x720 and 1280x800. Not done: a long "+n held" can still end in "..." in the 40 px chit. |
| HY-08 (part) | A test now fails if a class is missing from the wire format; the dedicated server's bot classes follow `ClassDefs.ORDER`. |
| ART-01, ART-07 | All font licences are exported; `scrap_paper.png` has mipmaps. macOS preset version set to 2.4.1. |

Everything else in this report is still open.

## Remediation roadmap

One branch per package. Order is by risk removed per unit of work. "Gate" means `tools/check.sh` full, not `--fast`.

| # | Branch | Scope | Main files | Accept when | Size / risk |
|---|---|---|---|---|---|
| 1 | `fix/gate-green` | BL-01, BL-02; add the controller step (or nightly full gate) to CI; refresh TEST_RESULTS | `tests/pad_runner.gd`, `tools/check.sh`, workflow | Full gate green; CI fails if the pad run fails | S / low |
| 2 | `fix/net-hardening` | NET-01, 02, 03, 05, 06, 07, 11, 14 | `anti_cheat.gd`, `net_server.gd`, `net.gd`, `blueprint.gd` | New tests: glider speed is capped; silent/refused peers dropped within N s; malformed inputs rejected. No honest-move regressions in net checks | M / medium. No wire change expected |
| 3 | `fix/photosensitivity` | GJ-04, GJ-05, FS-06; zip twang and paperweight wobble | `contraption_view.gd`, effect views, `cam_feel.gd` | Nothing in scope pulses over 1 Hz; Reduced motion stills effects and HUD pops; a test asserts the spark rate | S / low |
| 4 | `fix/tutorial-and-hud-notes` | UI-12, UI-01, UI-02, UI-03, UI-05, UI-08 | `tutorial.gd`, `hud.gd` | Post-it hidden under dialogs and Results; closing line is followable; step persists; second note stays readable | M / low |
| 5 | `fix/hud-fixed-places` | UI-06, UI-07, UI-15; delete `_fit_side_panels`; dead HUD members | `hud.gd` | Screenshots at 1280×720 and 1280×800 in Menagerie respawn and Free Build show no movement; no label under 12 px | S / low |
| 6 | `fix/economy-and-gates` | CB-01, MC-01, MC-02, MC-03, CB-02, CB-03 (owner decides refund and respawn rules first) | `match.gd`, `menagerie.gd` | Tests: one payout per break; no placing/buying while stunned or held; Super Dig needs line of sight | M / medium (balance) |
| 7 | `fix/warmup-and-remesh` | RP-01, RP-02, RP-03, SH-02, RP-S1 (test the no-threads web build) | `loading_screen.gd`, `game_session.gd`, `voxel_world.gd` | Every warm step drawn with 3D on (assert in a test); remesh uploads within a ms budget; Potato loading screen has no screen pass | M / low |
| 8 | `feat/local-fx-echo` | GJ-06: play own motion and place effects locally, drop the echo | `match.gd`, `net_client.gd`, `net_server.gd` | Own spring/jump/dash effects on the same frame at simulated 150 ms; no double play | M / medium. Bump PROTOCOL if the echo filter changes the event format |
| 9 | `feel/jump-and-camera` | FS-01, FS-02, FS-04, FS-03, FS-05, FS-09 | `rat.gd`, `player_controller.gd` | Tests for buffered jump and jump cut; pad cannot place from a barrel; camera uses a swept test | M / medium (AntiCheat `JUMP_RISE` must still pass) |
| 10 | `perf/fx-pooling` | GJ-01, GJ-02, RP-04, RP-05, RP-08, RP-09, RP-07 | `fx_sprite.gd`, `match_view.gd`, `menagerie_view.gd`, `rat_sprite.gd`, `tool_models.gd` | No node created per effect in a TNT chain (count in a test); Potato rat has one shadow | M / low |
| 11 | `fix/registry-truth` | HY-08, HY-09, UI-13, `% 4`; registry-consistency test; `double_jump` handler; fx default warning | `net_codec.gd`, `class_defs.gd`, lists | Test: every class round-trips the codec; every gizmo id has pocket, paw prop, icon, model | M / medium. **Bump PROTOCOL** |
| 12 | `fix/match-lifecycle` | HY-02, MC-04, HY-01, HY-03, CB-04 (monotonic ids, `forget(rat_id)`), NET-10 late-join state | `match.gd`, `admin.gd`, `menagerie.gd`, `net_server.gd` | One `Match.finish`; ids never reused; late joiner sees fuses and damage | M / medium. PROTOCOL bump if snapshot grows |
| 13 | `fix/bots-and-liquids` | CB-07, CB-08, CB-10, CB-11, CB-06 + the five suspected-item tests | `bot_brain.gd`, `bot_path.gd`, `liquid_flow.gd`, `menagerie.gd` | New tests pass; escort bot not respawned while waiting | M / low |
| 14 | `feat/accessibility` | UI-09, UI-10, UI-11, GJ-08 (pan, jitter, reserved voices), GJ-10 | `settings_panel.gd`, `inputs.gd`, `hud.gd`, `sfx.gd` | HUD scale, dead zone, per-row pad rebinding, descriptions readable on a pad | L / low |
| 15 | `chore/shader-hygiene` | SH-01 (re-pick colours on both renderers), dead `sheets()`, tilt-shift double read, RP-10, exclude probe shader, a shader lint step | `assets/shaders/*`, `paper_kit.gd`, `check.sh` | Before/after screenshots match on Compatibility and Mobile | S / medium (colour shifts) |
| 16 | `docs/truth-pass` | DOC-01 and every drift item listed above; decide and record each rubric conflict; land the TL file on the branch if it is to be the rubric | docs only | Docs match code at the new HEAD | S / none |
| 17 | `refactor/split-*` (one branch per file) | Seams in section 1, in the order given; rename public-in-practice privates (HY-05, MC-14) | the six large files | Pure moves; full gate green; seeded maps byte-identical for `arena_kit` | L / medium |
| 18 | Release track (not code-only) | REL-01 assets (the smaller set in section 5), art document clean-up (ART-02 to ART-04), servers, relay/Steam, signing, real-GPU and Deck profiling | - | Owner decisions | L |

Packages 1-5 are small, independent and safe to hand out at once. 8, 11 and 12 touch the wire: do them one at a time and bump `Net.PROTOCOL` where noted. Do 17 last so the fixes above do not conflict with file moves.
