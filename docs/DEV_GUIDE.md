# Burrow Wars - developer guide

The permanent handoff for anyone (human or AI) picking up this codebase with no memory of earlier
sessions. Checked against the code on **2026-12-17** (version `2.4.1` since 2026-12-19, branch
`feat/paper-office-ui-theme`, HEAD `31f8b8e` and later). **Code wins over docs**: if this guide and the code
disagree, trust the code and fix the guide.

Other docs, linked rather than copied here:

| Doc | What it holds |
|---|---|
| `README.md` | Player-facing overview (modes, controls by Smart Pocket), art file table, credits. `docs/CONTROLS.md` has every key and the HUD in detail. |
| `docs/PLAYER_TEXT.md` | Every piece of text a player can see (2,116 entries, by screen), each with its `file:line`, for the developer to edit and hand back. Regenerate with `python3 tools/extract_player_text.py` (`--dropped` lists what it skipped) before applying edits, since line numbers move. |
| `docs/GAME_DESIGN_CONTEXT.md` | One-file briefing on the whole game (pitch, modes, Workshop, numbers, open questions, brainstorm prompts) to paste into another AI. Written from the code on 2026-12-12; refresh it after big design changes. |
| `docs/ARCHITECTURE.md` | The one rule (Match is the authority), state vs presentation, terrain, movement, bots |
| `docs/MULTIPLAYER.md` | Playing online, hosting, public servers (Caddy, systemd), soak test, netcode summary |
| `docs/CONTROLS.md` | Every control, the HUD explained, with screenshots from `tests/dev/guide_shots.gd` |
| `docs/GAME_DESIGN.md` | Rules as implemented: modes, Extras, Modifiers, hats, results screen, gear |
| `docs/MECHANICAL_MENAGERIE.md` | The co-op mode in full: roster, raids, tools, sentries, architecture |
| `docs/ARENAS.md` | The twenty-four themed arenas (eight gizmo-first), map gizmos, the Showroom, the Prop Gallery and the map pack: how they are built and checked |
| `docs/BALANCE.md` / `docs/balance.csv` | Every tunable number and where it lives |
| `docs/HUD_MESSAGES.md` | Every text that can appear on the top-right sticky note |
| `docs/KNOWN_ISSUES.md` | Honest list of rough edges |
| `docs/NEXT_SESSION.md`, `docs/PROGRESS.md` | Short status and handoff |
| `docs/TEST_RESULTS.md` | What was actually run, and when |
| `docs/RELEASE_PLAN.md`, `docs/ITCH.md` | Release phases (itch alpha, Steam Playtest), browser build |
| `docs/STYLE_GUIDE.md` | The house style for every gizmo, prop and effect: craft materials, colours, the three-beat juice grammar, photosensitivity rules, the Potato budget, the next-wave gizmo ideas, a new-gizmo checklist |
| `docs/papercraft/STYLE_GUIDE.md`, `docs/ART_SPEC.md`, `docs/ART_TO_MAKE.md`, `docs/SOUND_LIST.md` | Art direction, asset sizes and layouts, what still needs redrawing |
| `docs/CODE_REVIEW.md` | Plan for splitting the big files |
| `CHANGELOG.md` | Every change, newest first |
| `CLAUDE.md` | Short standing rules for coding sessions (points here) |

---

## 1. Project overview and commands

### 1.1 Engine and project

- **Godot 4.7.2**, GDScript only, **Compatibility renderer** (`renderer/rendering_method="gl_compatibility"`) on Linux, macOS and web; **Mobile renderer (Vulkan) on Windows** (`rendering_method.windows="mobile"`, falls back to OpenGL by itself; see `docs/PERF_AUDIT.md` §13). Tests and screenshots here run on the Compatibility renderer.
  No plugins, no addons, no C#.
- Main scene: `res://scenes/main.tscn` (one `Node` named `Main` with `scripts/core/main.gd`).
  Almost every other node is built in code; there are no gameplay `.tscn` files besides the test
  and dev scenes.
- Viewport 1280x720, `stretch/mode="canvas_items"`, `aspect="expand"`, default window mode 3
  (fullscreen). Global UI theme: `gui/theme/custom="res://assets/ui/paper_office_theme.tres"`.
- `project.godot` turns off these GDScript warnings on purpose: `integer_division`,
  `static_called_on_instance`, `shadowed_variable`, `shadowed_variable_base_class`,
  `shadowed_global_identifier`, `confusable_local_declaration`, `int_as_enum_without_cast`,
  `int_as_enum_without_match`, `incompatible_ternary`. Everything else is on.

### 1.2 Autoloads (from `project.godot`, in load order)

| Name | Script | Role |
|---|---|---|
| `Log` | `scripts/core/log.gd` | `Log.info` / `Log.warn` to stdout (`warn` also `push_warning`) |
| `Config` | `scripts/core/config.gd` | Player settings (`user://settings.cfg`) **and** every gameplay tuning constant |
| `Inputs` | `scripts/core/inputs.gd` | The input-action registry (`KEYS`, `MOUSE`, `PAD`), rebinding, live device / glyph detection |
| `Sfx` | `scripts/core/sfx.gd` | Sound pool, title theme, game / day / night playlists, `Sfx.hurry()` |
| `Net` | `scripts/net/net.gd` | Connection, transports and every RPC endpoint |
| `MatchRecorder` | `scripts/core/match_recorder.gd` | Records each real match as a `ReplayLog` (authority only), saves the last 20 to `user://replays/`, sends the log to players at the end (`docs/REPLAY.md`) |
| `SteamLink` | `scripts/net/steam_link.gd` | Steam builds only: friends-only lobby, invites, the Steam connection (off without the GodotSteam add-on) |
| `UiHighlight` | `scripts/ui/ui_highlight.gd` | Draws the hover / focus ring on every Button, coloured by `UiKit.highlight_role` (yellow switch, blue deeper, red back) |

`Config`, `Inputs`, `Sfx`, `Net`, `MatchRecorder` and `Log` have no `class_name`; reach them through the autoload name.

### 1.3 Folder layout

```
scenes/main.tscn            the only game scene (Main + main.gd)
scripts/core/               autoloads + main.gd (scene transitions), career.gd (Career), graphics.gd (Graphics)
scripts/world/              blocks.gd (Blocks), voxel_world.gd (VoxelWorld), chunk_mesher.gd (ChunkMesher),
                            map_generator.gd (MapGenerator), cavern_fields.gd (CavernFields),
                            arenas.gd (Arenas), arena_kit.gd (ArenaKit), arenas/<id>.gd (one per arena),
                            paper_kit.gd (PaperKit), paper_lite.gd (PaperLite), block_textures.gd
scripts/actors/             rat.gd (Rat), rat_sprite.gd (RatSprite), player_controller.gd (PlayerController),
                            bot_brain.gd (BotBrain), bot_path.gd (BotPath), automaton.gd (Automaton),
                            comms_input.gd, hats.gd (Hats), paper_stocks.gd (PaperStocks),
                            paw_props.gd (PawProps), view_model.gd (ViewModel), tool_models.gd (ToolModels)
scripts/match/              match.gd (Match = THE AUTHORITY), game_session.gd (GameSession), class_defs.gd (ClassDefs),
                            menagerie.gd (MenagerieSystem), grapple.gd, siege.gd, dynamite.gd, windup.gd,
                            meteors.gd, cat_attack.gd, extras.gd, setup_phase.gd, mutators.gd, pings.gd,
                            ribbons.gd, liquid_flow.gd, blueprint.gd, tutorial.gd, cheat_code.gd,
                            views: match_view.gd, menagerie_view.gd, contraption_view.gd, ping_view.gd,
                            teleporter_view.gd, paper_props.gd, paper_backdrop.gd, crystal_glow.gd, crumb_trail.gd, fx_*.gd
scripts/net/                net.gd (autoload), net_server.gd, net_client.gd, net_codec.gd, anti_cheat.gd,
                            dedicated_server.gd, server_list.gd, status_server.gd,
                            steam_link.gd (Steam friends and invites)
scripts/ui/                 ui_kit.gd (UiKit), hud.gd (Hud), main_menu.gd, settings_panel.gd, results_screen.gd,
                            comms_wheel.gd, radial_badge.gd, stamina_bar.gd, jit_hints.gd, icons.gd,
                            icon_sheet.gd, controller_diagram.gd, loading_screen.gd, credits.gd, help_view.gd
assets/                     blocks, fonts, fx, hats, icons, music, paper, props, rats, sfx, shaders, ui
tests/                      test_runner, smoke_runner, pad_runner, net_client_test, net_host_test, soak_client
tests/dev/                  screenshot rigs, benches and debug harnesses (section 1.7)
tools/                      check.sh, net_check.sh, web_build.sh, itch_push.sh, make_paper_theme.gd,
                            Python art / sound generators (make_icons.py, rat_sheets.py, ...)
docs/                       see the table above
build/                      export output (has a .gdignore; not imported)
servers.json                the public server list (currently empty: {"servers": []})
export_presets.cfg          Windows Desktop, Linux, Web, Web (no threads), macOS
```

### 1.4 Scene tree at run time

Everything below `Main` is created in code.

```
Main (Node, main.gd)
├─ MainMenu                         (menu; freed when a match starts)
├─ LoadingScreen                    (covers map generation and meshing: the tilt-shift diorama)
├─ DedicatedServer                  (only with -- --server; owns its own Match + NetServer)
└─ GameSession                      (one playable session: scripts/match/game_session.gd)
   ├─ WorldEnvironment              (paper_sky.gdshader sky)
   ├─ Sun (DirectionalLight3D)      (Graphics.apply_sun sets its shadows)
   ├─ sea MeshInstance3D            (paper_sea.gdshader)
   ├─ PaperBackdrop                 (paper_flat.gdshader rings of hills)
   ├─ Match                         (rules; Match.setup builds:)
   │  ├─ World (VoxelWorld)         (chunk MeshInstance3Ds when visual)
   │  └─ Rat ... (one per rat)      each with a child "Sprite" (RatSprite)
   ├─ PaperProps                    (clouds, banners, paper flowers)
   ├─ NetServer | NetClient         (when hosting / joined)
   ├─ PlayerController              (input; children: Camera3D -> ViewModel, target highlight, ghosts)
   ├─ MenagerieView                 (Menagerie only)
   ├─ MatchView                     (effects, sound, pickups)
   ├─ ContraptionView               (siege machines, Mobile TNT, cannon arcs)
   ├─ Hud (CanvasLayer)
   └─ Tutorial (TutorialGuide)      (Learn to Play only)
```

`main.gd` flow: `_ready` -> `DedicatedServer.parse_args()`; if `server` -> add a `DedicatedServer`,
else `show_menu()`. `start_match(settings)` -> `_launch` (loading screen, `_warm_map` on a
`WorkerThreadPool` task, then a new `GameSession`). `Net.joined` -> `_on_joined` builds a client
session. Results screen -> `_rematch(to_lobby)`.

**Loading screen** (`scripts/ui/loading_screen.gd`, `assets/shaders/tilt_shift_diorama.gdshader`):
a tilt-shift miniature diorama. `Main._show_cover(settings)` puts it up and calls `setup()` (the
card's map name, seed and mode; "Syncing..." for an online client). Step 1, while the map is
generated or arrives: the arena's kept picture (`LoadingScreen.preview_path(id)`,
`user://previews/<id>-<version>.png`) or warm graph paper. The card's stage line reads
`MapGenerator.build_stage` (`STAGES`: "Building Arena...", "Carving Caves...", "Mirroring
World...", set by the worker thread in `MapGenerator.generate` and `Arenas._build`), then
`stage` ("Folding the Paper..." while meshing, "Syncing..." for a client). Step 2:
`GameSession` meshes what the diorama camera sees first - the chunks that hold the map's surface
within `LoadingScreen.VIEW_RADIUS` (44) of the middle, from the middle out; the caves, the ground
under the hills and the far corners follow (`start_prebuild(diorama_focus(world), VIEW_RADIUS)`,
`VoxelWorld.surface_spans`) - and
calls `show_world(world, ctl.cam, centre)`; once that front group is placed (`VoxelWorld.prebuild_ready_near`)
(and `WARM_FRAMES` after, and not while `held`: `GameSession._warm_shaders` holds the picture
until its last step has drawn through the player's camera, at most `HOLD_MAX` 20 s; a `finish()`
meanwhile waits for the diorama) the preview crossfades into the
live diorama: a `SubViewport` ("Diorama") of the same `World3D` with its own `DioramaCamera`
(FOV 26, 40 degrees down, 54 off, gliding round the landmark, starting on the player's side),
shown full screen under the cards. The game behind the cover is untouched (its camera, the HUD,
`loaded`); only the main view's `disable_3d` is on while the diorama shows, until the match
is ready: then `wake_game_view()` turns the player's view back on under the cover for the
settle (`GameSession._settle`), so its first frames are drawn before the lift, not as it lifts
(the playtest's "brief freeze loading into the map"); it goes off again for the fly down, and
the diorama's view stops drawing once the player's view is back. The first live look
at an arena is kept as its picture. Step 3, `finish()`: the diorama camera flies down into
`ctl.cam` over 1 s while the cards and the effect fade, then the main view's 3D comes back and the
cover fades off it (with the HUD); the view is freed and `lifted` fires.
The `TiltShift` rect: a sharp band over the middle 35%, a blur ramp to the edges, +13%
saturation, warm contrast, a warm vignette; its taps come from `Graphics.PROFILES[*]
["tilt_taps"]` (9 Papercraft, 5 Lite and Smooth, 0 Potato: no blur, the framing and vignette
only). The middle of the screen stays clear: the taped ruled card bottom left, the tilted sticky
note of tips (`TIPS`, every 6 s) bottom right. Test `loading_diorama`; screenshots and frame times
with `tests/dev/loading_shot.tscn` (`ARENA=`, `GFX=`, `JOIN=<port>` for an online joiner);
every frame of the hand-over, by phase, with `tests/dev/handover_lag.tscn` (`MAP=`, `SIZE=`,
`GFX=`, `SLOW_MS=`).

Match settings dictionary keys (from `MainMenu` and `Match.setup`): `mode` (`race`, `scrap`,
`menagerie`, `free`, `lobby`), `seed`, `goal`, `team`, `class`, `team_size`, `bot_rest`,
`rulez` (the match rules: overrides only, see 2.11c4; the older `mutators`, `moon_cheese`, `map_cheese` and
`start_scrap` keys are still read underneath it), `arena`, `map_file`, `net` (`host` / `client`), `port`, `lobby`, `infinite`,
`tutorial`, `flat` / `night` / `gravity` (`low` / `normal` / `heavy`) / `fly` (Free Build only: its setup page,
`MainMenu.free_settings`, `Match.flat_plot`, `Match.free_rulez`), `mm_days`, `mm_difficulty` (`easy` / `normal` / `hard`), `mm_map` (`cavern` / `island`),
`mm_day_len`, `server_name`.

### 1.5 Running the game

```bash
godot --path .                      # the game (or open project.godot in the editor and press F5)
godot --headless --path . --editor --quit   # import once on a fresh clone (builds the class cache)
```

On a fresh clone, or after adding a new `class_name`, import first. Until then Godot has no class
cache and reports thousands of bogus "Identifier not declared" errors. `tools/check.sh` does this
as its first step (`--editor --quit`); `godot --headless --path . --import` does the same job.

User files (all under `user://`): `settings.cfg` (Config; sections `settings`, `keys`, `pad`,
`meta`), `career.cfg` (Career totals, per-class stars, hint uses), `loadouts.cfg` (pocket layout per
class and mode), `maps/` (`.bwmap` saves from Free Build F5 / Esc > Export map; Game Setup lists them in the **My Maps** dropdown, `MainMenu._my_pick`, beside the **Map** dropdown, `_map_pick`, which holds only the seed maps and arenas; a My Maps pick wins, see `_selected_map()` / `_selected_arena()`). Saves go through
`Config.write_atomic` (write `.tmp`, then rename).

### 1.6 Dedicated server

Parsed by `DedicatedServer.parse_args()` (`scripts/net/dedicated_server.gd`); arguments after `--`
(also accepted before it). An export with the `dedicated_server` feature always runs as a server.

```bash
godot --headless --path . -- --server [--port 24565] [--name "My Server"] \
      [--mode race|scrap|capture_the_cheese] [--goal N] [--team-size N] [--skill 0|1|2] [--seed N] \
      [--rulez "Kitchen Chaos"] [--mutators meteors,low_gravity] [--free] [--round-break 15] [--lobby 30] \
      [--map path/to/saved.bwmap] [--transport ws] [--tls-cert cert.pem --tls-key key.pem] \
      [--status-port N] [--no-status] [--log-every 60]
BurrowWars.exe --headless -- --server        # from an exported build
```

| Flag | Meaning (from the code) |
|---|---|
| `--server` | Run headless as a dedicated server (flag) |
| `--port` | Default `Net.DEFAULT_PORT` = 24565 |
| `--name` | Server name (cleaned by `Net.clean_name`); default "Burrow Wars server" |
| `--mode` | `race`, `scrap` or `capture_the_cheese` (aliases `ctc`, `capture`). Anything else (including `menagerie`) logs a warning and runs Cheese Races. Dedicated servers do not run the Menagerie or themed arenas. |
| `--free` | Free Build (flag); overrides `--mode`, no lobby |
| `--no-moon` | No Celestial Moon Cheese drops (they're on by default in Cheese Race and Scrap Race); `--mutators no_moon` does the same |
| `--no-map-cheese` | No cheese blocks in the ground: a Moon-Cheese-only Cheese Race / Scrap Race (ignored when Moon Cheese is off) |
| `--start-scrap N` | Scrap each rat starts with, 0-300 (default 6) |
| `--goal` | Cheese goal clamped 1..250 (default 10); Scrap Race 10..100000 (default `Config.SCRAP_GOAL` = 300); Capture the Cheese captures 1..10 (`CTC_GOAL_MAX`, default `Config.CTC_GOAL` = 3) |
| `--team-size` | 1..16 (default 4); bots fill empty seats, joining players take a bot's seat |
| `--skill` | 0..2 -> `bot_rest` 7.0 / 3.0 / 0.0 (default 1) |
| `--seed` | Fixes the first map only |
| `--rulez` | An official Rulez preset by name or id (`Rulez.find_official`: `jam_factory`, `"Kitchen Chaos"`, ...); an unknown name logs a warning and plays Standard Burrow. `--mutators`, `--no-moon`, `--no-map-cheese` and `--start-scrap` go on top (`DedicatedServer.rulez_from_options`) |
| `--mutators` | Comma list, filtered by `Mutators.clean` (ids in `Mutators.LIST`); each id maps to a rule (`Rulez.LEGACY`) |
| `--round-break` | Seconds between a win and the next map (`ROUND_BREAK` = 15) |
| `--lobby` | Seconds in the playground before each round (`LOBBY_TIME` = 30; 0 = none; clamped 0..600) |
| `--map` | Every round starts on that saved map |
| `--transport ws` | WebSocket over TCP (what browsers need) instead of ENet over UDP |
| `--tls-cert`, `--tls-key` | Serve `wss://` directly (or put Caddy in front) |
| `--status-port` | HTTP `/status` for the server list (default port + 1) |
| `--no-status` | No status page (flag) |
| `--log-every` | Seconds between health lines (default 60) |
| `--admin-password` | Lets players log in to the admin panel (`Net.admin_password`); the `BW_ADMIN_PASSWORD` environment variable does the same without showing in a process list. No password: no admin login |

Capacity: `Net.MAX_CLIENTS` = 31 (16v16 dedicated), `Net.HOST_MAX_CLIENTS` = 15 (8v8 hosted from
the menu), `NetServer.MAX_RATS` = 32. Hosting a VPS, Caddy and systemd: `docs/MULTIPLAYER.md`.

### 1.7 Automated tests

All test scenes run headless. **Do not run Godot while another Godot process is loading the
project's scripts or running a test** (see gotchas).

```bash
tools/check.sh --fast /path/to/godot   # the inner loop: the FAST unit subset + the smoke test, about 2.5 minutes; exit 0 = passed
tools/check.sh /path/to/godot          # the whole gate before a branch is done; exit 0 = all passed

# individual steps (what check.sh runs)
python3 tools/lint_shaders.py                                   # shader and scene lint (no Godot)
godot --headless --path . --editor --quit                       # import + editor validation
godot --headless --path . --quit-after 120                      # boot the main scene
godot --headless --path . res://tests/smoke_runner.tscn         # real app flow
godot --headless --path . res://tests/bot_soak.tscn             # bots on three maps: none stuck for good
godot --headless --path . res://tests/test_runner.tscn          # gameplay unit suite
godot --headless --path . res://tests/pad_runner.tscn           # controller only at 1280x800
tools/net_check.sh /path/to/godot                               # multiplayer, real processes

# a subset of the unit suite: one name or a comma list (names without the test_ prefix)
BW_TEST=menagerie_tool_upgrades,paw_props godot --headless --path . res://tests/test_runner.tscn
```

| Step | File | Notes |
|---|---|---|
| Unit suite | `tests/test_runner.gd` / `.tscn` | 174 `test_*` funcs, about 2,700 checks. About 6 minutes headless per `docs/TEST_RESULTS.md`; the comment in `tools/check.sh` says up to 25 on a slow machine. Prints `RUN <name>` before each case, `PASS`/`FAIL` after, then `---- N checks, M failed ----`. |
| Smoke | `tests/smoke_runner.gd` | Menu -> every page -> Cheese Race -> play -> dialogs -> win -> results -> rematch -> Free Build. `BW_SHOTS=dir` (with a display) saves screenshots; `BW_SIZE=WxH` sets the window. Mouse-capture checks are skipped headless (run under `xvfb-run` to include them). |
| Pad | `tests/pad_runner.gd` | Every page reachable with a pad at 1280x800, min text 12 px. `BW_SHOTS=dir`. |
| Net | `tools/net_check.sh` + `tests/net_client_test.tscn`, `tests/net_host_test.tscn` | Env: `BW_PORT`, `BW_URL`, `BW_NET_TEST` (`round`, `lobby`, `join`, `browser`; `traps` + `watch`: two players at once, one doing awkward things), `BW_EXPECT_BOTS`, `BW_EXPECT_RATS`, `BW_EXPECT_MODE`, `BW_TLS_UNSAFE`, `BW_SERVER_LIST`. The wss case needs `openssl`. |
| Shader lint | `tools/lint_shaders.py`, `tools/shader_lint_baseline.txt` | Every `.gdshader`, `.gdshaderinc` and shader code inside a `.tscn` / `.tres`: `SCREEN_TEXTURE` / `DEPTH_TEXTURE` (Godot 3), `hint_depth_texture` in a canvas shader, `discard` in a spatial shader that never writes `ALPHA`, a colour-named `vec3` / `vec4` uniform with no `: source_color`, a compute shader. The 17 old colour uniforms are in the baseline (printed as known, not failing); anything new fails. Fix one, then `--update`. It tests its own rules on each run. First step of both gates. |
| Bot soak | `tests/bot_soak.gd` / `.tscn` | A picture-less `Match` with 3 bots a team on `seed:4242`, `seed:1337` and `arena:starter_island`, 60 s of play each (about 20 s of real time). Fails if a bot stays within 1.5 blocks of one spot for over 45 s while free to move, leaves the map, or a team's bots travel under 12 blocks; a wait over 15 s prints `slow` with the place and the brain's state. Env `BW_SOAK_SECS`, `BW_SOAK_MAPS` (`seed:<n>`, `arena:<id>`), `BW_SOAK_BOTS`, `BW_SOAK_SETTINGS` (JSON on top of the match settings). In both gates (the fast one runs two maps). |
| Leaks | `tests/leak_runner.gd` / `.tscn` | Plays the same match five times through the real app and fails if objects, nodes or orphans still grow after the second. `BW_LEAK=race,menagerie,free`. Full gate only. |
| Soak | `tests/soak_client.tscn`, `tools/soak_test.py` | `BW_URL`, `BW_SOAK_ID`, `BW_SOAK_SECONDS`.  |

**Two tiers.** Iterate with `tools/check.sh --fast`: it runs only `FAST`, the list near the top
of `tests/test_runner.gd` (70 quick, deterministic cases over the core systems: world, movement,
digging, pathing, gizmos and traps, saves and the wire, balance tables, pockets, props, input,
audio, theme; about 1,600 checks in about a minute headless, no display, no xvfb, no smoke, no
multiplayer). Before calling a branch done, always run the whole gate, `tools/check.sh`, which
is unchanged (import, boot, smoke, the full suite, the controller run, the nine multiplayer
steps; several minutes). Both print `==== FAST|FULL gate: PASS|FAIL (N s) ====` last and exit
non-zero on any failure; an unknown flag prints the usage and exits 2. The Godot binary is the
first non-flag argument, else `$BW_GODOT`, else `godot` on the path. A new core unit test goes
in `FAST` as well as the registry; `_registry_ok()` refuses a `FAST` name that is not a test,
and the runner exits 1 when `BW_TEST` names a test that does not exist (nothing runs), so a
renamed or removed case fails the fast gate instead of thinning it. `BW_TEST=@fast` is what
`--fast` sets. Keep `FAST` to cases under a few seconds: nothing that plays a whole match or
generates every arena (`pack_arenas`, `abandoned_gizmos` and `sandbox_free_build` were taken out
on 2026-12-16 for that reason: `pack_arenas` alone was 288 of the gate's 383 s; they still run in
the full gate). The fast gate's own limit is 300 s. `.github/workflows/fast-check.yml` runs it on
every push to `main`, `a1-sauce`, `a2-sauce`, `a3-sauce`, `overnight` and `a1-mobile` and on pull requests.

**The test registry.** The list of names in `tests/test_runner.gd` `_ready()` *is* the registry.
`_registry_ok()` refuses to start (prints `REGISTRY: ...` and quits with 1) if a `test_` func is
missing from the list, a name is listed twice, or a listed name has no func. So: write
`func test_my_thing() -> void:` **and** add `"my_thing"` to the list. Helpers: `check(cond, what)`,
`new_match(extra)` (headless `Match`, `auto_step = false`), `run(m, seconds)`.

The test runners set `PlayerController.loadouts_on = false` and
`Career.reset_for_tests("user://test_career.cfg")`, so your own saves are never touched.

`check.sh` time limits: `BW_SUITE_TIMEOUT` (default 3600 s; 420 s for `--fast`; the subset now takes about 280 s) and
`BW_STEP_TIMEOUT` (default 300 s).
A step fails on any `SCRIPT ERROR`, `Parse Error`, `Failed to load` or `ERROR:` line (leak notices
at exit are ignored), or on a non-zero exit code.

### 1.8 Dev rigs and screenshots (`tests/dev/`)

Screenshots need a real renderer, so run them under a virtual display:

```bash
mkdir -p /tmp/shots
OUT=/tmp/shots xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --rendering-driver opengl3 --path . res://tests/dev/guide_shots.tscn
```

`guide_shots` writes PNGs named `01_hud` ... `13_paper_stocks`; `docs/img/controls/` holds JPGs
with the same names (the conversion step is not scripted in the repo). Rerun it whenever the HUD
or menus change, and refresh `docs/CONTROLS.md`.

| Scene | What it does | Env |
|---|---|---|
| `zip_shot` | A clothesline with its pennants, a rat and cheese riding it, and the placing preview, good and refused | `OUT`, `LEVEL` (`low` for Potato) |
| `guide_shots` | The 13 shots in `docs/CONTROLS.md` | `OUT` |
| `hud_shot` | The HUD in one mode | `MODE` (race, scrap, menagerie, lobby, free, tutorial), `OUT`, `CLASS`, `GEAR`, `PACK`, `DIALOG` (any `open_dialog` kind), `PAUSE` (a page name such as `help` opens the Esc menu on it), `AWAY` (out in the field with that class queued), `REC` (F3 card + frame recorder card), `SIZES`, `STRESS`, `TAG`, `WIDTH` |
| `menu_shot`, `setup_page_shot`, `remap_shot` | Menu pages, Game Setup per mode, the Remap-all walk | `OUT` (`PAD=1` for remap) |
| `setup_fit_probe` | Prints each Game Setup / Host page's room and the width and height its rows want (run with xvfb so text lays out); the unit test `setup_page_fits` checks widths only | none |
| `pico_shot` | The picoCAD models: in the paw, thrown, loose, on a rat's head | `OUT` |
| `model_icons` | Retakes the icons of the picoCAD models (writes `assets/icons/<id>.png`) | none |
| `pico_belt_shot` | Beani's Conveyor on trial (the game doesn't use it) | `OUT` |
| `paw_props_shot` | One shot per first-person paw prop, a mallet swing, a cube placed | `OUT` |
| `showroom_shot` | The Showroom arena: 17 shots along the hall (blocks, paint wall, gizmos, machines, launch bay, the Clothesline, tools, gear, props, Menagerie machines, the other team's side) (`GFX`) |
| `arc_shot` | The gizmo paths: an angle spring, a spring, a wall spring and a belt off a ledge with the paths on, and the Angle Spring in hand | `OUT`, `GFX` |
| `rube_shot` | The transport gizmos: fans with their streams, the grabber and the sticky hand at rest and mid-move, close-ups, and the three placement previews with the HUD (`GFX`, `ONLY`) |
| `style_shot` | The style pass: every gizmo, team block, terrain block, siege machine and Menagerie machine on a lawn, close-ups, Pump Gun and Wrench in hand | `OUT`, `ONLY`, `GFX` |
| `rim_shot` | Rats and loose cheese with and without the warm rim | `OUT` |
| `hands_shot` | Menagerie tools in first and third person | `OUT` |
| `gadget_shot` | Every trap, gadget, Menagerie block and machine in a row | `OUT`, `NIGHT` |
| `paper_showcase` | Fixed set of papercraft shots | `OUT`, `SEED`, `CLS`, `STOP` |
| `look_shot` | Graphics levels side by side with frame times | `OUT`, `MODE`, `LEVELS` |
| `mm_info_shot`, `menagerie_showcase`, `moon_shot`, `eye_lights_shot` | What the Menagerie tells you, Menagerie rig, day/night sky, machine eye lights | `OUT` (`GRAPHICS`, `LIGHTS`) |
| `chalk_shot` | Menagerie chalk pathing: overview, a route, a tunnel, a trap (gold), the colony walled in (red, breach X), dusk fade; prints the frame cost of walling in | `OUT` |
| `newgizmos_shot` | Paperweights hung under a slab (one armed, one down), the three sentries, a cracked wall wearing the crumple overlay, pinned machines, a White-Out bottle in flight and its splash, the Magnet's pull, and the new paw props | `OUT` |
| `arena_shot` | An arena overview and its views | `ARENA`, `OUT`, `MODE`, `SEED`, `SHOTS` |
| `replay_shot` | The Ant Farm replay (start, middle, zoomed, end) and the highlight reel (a card landing, a clip, the timelapse) on the fake 10-minute match | `OUT`, `BW_SIZE` (1280x800 for the Deck) |
| `replay_probe` (headless) | A recorded bot match: log size, size per 15 min, recording ms per tick, the seed rebuild check; then the fake match | `SECS`, `TEAM` |
| `stutter_hunt` | Headless: plays a match with your rat on a bot, times every frame and prints frame-time percentiles, a judder score (how far rats move on screen per frame against their true speed) and each spike over `SPIKE_MS` with the `Prof` sections that cost the most. `NO_SMOOTH=1` turns off drawing between ticks to compare | `MODE`, `SECS`, `SIZE`, `LEVEL`, `MAP`, `SEED`, `MAX_FPS`, `SPIKE_MS`, `NO_SMOOTH`, `DEBUG`, `RECORD` (the in-game frame recorder writes the log instead) |
| `export_art_slots` | Renders every block art slot into `art/blocks/` | - |
| `arena_check`, `arena_secrets`, `arena_stats` (headless) | Arena fairness, routes, secrets, resources | `ARENAS`, `SEED` |
| `arena_bot` | Traces a cheese-carrying bot on an arena | `ARENA`, `SECS`, `EVERY` |
| `bot_debug` | Bots-only race, prints every bot every 20 s | `SEED` |
| `menagerie_soak` | Whole Menagerie of bots, headless | `DAYS`, `DIFF`, `MODE`, `SIZE`, `STEPS` |
| `mm_net_host` + `mm_net_client` | Menagerie over the network | - |
| `chaos_soak` (headless) | Random mode, map and Rulez; bots plus two rats that make every request a player can | `SEED`, `ROUNDS`, `SECS`, `MODE` |
| `monkey` (headless) | The real app with random keys held and random buttons pressed, menus included | `SEED`, `ROUNDS`, `SECS`, `MODE`, `BIG`, `URL` + `PORT` (joins that server) |
| `setup_wall_shot`, `ants_shot`, `tally_shot`, `record_shot` | The wall folding at GO, desk ants, tally marks, the pinned record | `OUT` |
| `play_check` | Rendered play-through hunting script errors | `MODE`, `SECS` |
| `perf_bench`, `tnt_bench`, `load_lag` | Frame-cost benches | `MACHINES`, `QUALITY`, `BREAKDOWN` / `N` / `MODE`, `SECS` |

### 1.9 Export and release

- `export_presets.cfg`: **Windows Desktop** -> `build/BurrowWars.exe`, **Linux** ->
  `build/BurrowWars.x86_64`, **Web** -> `build/web/index.html`, **Web (no threads)** ->
  `build/web-nothreads/index.html`, **macOS** -> `build/BurrowWars_macOS.zip`. All exclude
  `tests/*, tools/*, docs/*` and include the pixelfx and Pixelify licences.
- `tools/web_build.sh /path/to/godot [--no-test]` exports both web presets, zips them
  (`build/BurrowWars_web.zip`, `build/BurrowWars_web_nothreads.zip`) and boots each in headless
  Chromium (`tools/serve_web.py` + `tools/web_smoke.js`; needs Node). Needs the 4.7.2 web templates.
  Upload the **no-threads** build for now (`docs/ITCH.md`).
- `tools/itch_push.sh <itch-user>/<game-page> [version]` pushes with butler: `build/web-nothreads/`
  (or `build/web` with `BW_WEB=threaded`) to channel `html5`, the exe to `windows`, the Linux
  binary to `linux`. Version defaults to `config/version` in `project.godot`.
- Desktop builds are exported from the editor. Bump **Project Settings > Application > Config >
  Version** for every upload: `Net.game_version()` reads it and the server list shows "Needs
  version ..." on mismatch. Bump `Net.PROTOCOL` (now 40: map gizmos `mg` in the snapshot plus the replay log, `_s_replay`, on `a3-sauce`) whenever the wire format, block ids or shared movement rules change.
  Snapshots leave out empty lists and idle timers (`mk`, `mc`, `sh`, `st`, `wd`, `em`, `lt`, `bl`);
  `NetClient.on_snap` must treat a missing key as empty / no countdown / bells ready.
  **Slow lists** (`tp` printer pads, `rf` Reinforcing Tape, `jm` Grape Jam, `zp` clotheslines) are different:
  `NetServer._slow_put` sends one only when its hash changes (then in the next `SLOW_REPEAT` 20
  snapshots, as some may be lost), once a second, and in a welcome; for these a missing key means
  "as before", and an emptied list is sent as an empty value. A line with a rider changes every
  tick, so it still goes every tick. Add a list that sits still for minutes with `_slow_put`, and
  read it on the client with `if s.has(key)`. Test `snapshot_slow_lists`.
  Effects meant for one team (`route_alert`) are dropped from the other team's event packet by
  `NetServer.fx_for_team`, next to the team-only toasts.
- **Server line of sight (`Match.sees_cell`, 2026-12-16).** For a networked player (`net_peer != 0`)
  `try_dig` needs a visible face of the block from the rat's eye (5 spots on each face turned to
  the eye, a face under an opaque neighbour never counts) and `try_bonk` needs a clear line from
  the eye to the target's middle or eye. The client already aims from the eye, so honest play
  never fails it. Bots and offline players skip it. Test `server_line_of_sight`.
- **A rat's sprite** is `Rat.sprite` (set by `GameSession._attach_sprite` / `_attach_windup`, null
  on a server with no view). Use it, not `get_node("Sprite")`. A held Pump Gun's sliding handle
  is `ToolModels.pump_of(holder)`.
- `tools/make_paper_theme.tscn` regenerates `assets/ui/paper_office_theme.tres` from
  `UiKit.build_theme()`; the `paper_office_theme` test fails if the saved file and the code differ.

---

## 2. Core systems and architecture

### 2.1 The one rule: Match is the authority

`Match` (`scripts/match/match.gd`) owns every rule. Gameplay state (terrain, scores, wallets,
inventories, cheese) changes only through its validated methods: `try_dig`, `try_place_mat`,
`try_place_paint`, `try_paint_block`, `try_place_gadget`, `try_use_equipped`, `try_bonk`,
`try_buy`, `try_change_class`, `try_chisel_remove`, `try_chisel_add`, `try_paste`, `use_ability`,
`drop_cheese`, `respawn`, `stash_move`, `emote`, plus the subsystems' own (`grapple.try_grab`,
`menagerie.use_wrench`, `menagerie.use_pump`, `menagerie.vote_ready`...). Humans
(`PlayerController`) and bots (`BotBrain`) call exactly the same methods.

Signals on `Match`: `world_replaced`, `score_changed`, `toast(text, team)` (team -1 = everyone),
`fx(kind, pos, data)`, `won(team)`, `rat_spawned(rat)`, `windup_spawned(body)`.

`Match.setup(settings, with_visuals, as_replica)` creates the `VoxelWorld` and the subsystems,
each a plain object holding a back-reference to the match: `dynamite` (`DynamiteSystem`), `windup`
(`WindupSystem`), `siege` (`SiegeSystem`), `meteors` (`MeteorSystem`), `cats` (`CatSystem`),
`grapple` (`GrappleSystem`), `pings` (`Pings`), `setup_phase` (`SetupPhase`), `extras`
(`ExtrasSystem`), `menagerie` (`MenagerieSystem`), `lava` and `water` (`LiquidFlow`). Then it builds
the map: replica (nothing; it arrives from the server) / lobby (`MapGenerator.lobby`) / imported
`.bwmap` / themed arena (`Arenas.generate`) / Menagerie Cavern Fields (`CavernFields.generate`) /
the generated island (`MapGenerator.generate`).

`Match.step(dt)` advances everything; in play `_physics_process` calls it, tests call it in a loop.
`VoxelWorld.visual = false` plus `Match.setup(s, false)` runs a full game with no meshes, sprites,
sound or UI (tests, bots debugger, dedicated server).

**Presentation never writes gameplay state.** `RatSprite`, `MatchView`, `MenagerieView`,
`ContraptionView`, `PingView`, `TeleporterView`, `ViewModel`, `PawProps` and `Hud` only read state
and listen to signals.

### 2.2 Voxel world and chunks

- `VoxelWorld` (`scripts/world/voxel_world.gd`): one `PackedByteArray` of block ids,
  `SX`=128 x `SY`=64 x `SZ`=128, `CHUNK`=16. Sparse dictionaries beside it: `damage`,
  `cheese_cells`, `micro` (chiselled blocks: 343-byte masks, `Blocks.MICRO`=7 per edge), `gates`
  (gate layers holding a gadget). Signals: `block_changed(cell, old_id, new_id)`,
  `micro_changed(cell)`, `gate_layer_changed(cell)`, `prebuilt`.
- API: `get_cell`, `get_block`, `set_block` (the only normal way to change terrain; it emits
  `block_changed`), `raycast`, `raycast_micro`, `solid_point`, `line_of_sight`, `surface_y`,
  `save_to` / `load_from` (`SAVE_MAGIC` "BWJAM1"), `snapshot` / `apply_snapshot`.
- **Rats are not physics bodies.** `Rat.step` is a small AABB-vs-grid solver; use
  `VoxelWorld.raycast()` / `solid_point()`, never Godot physics queries.
- `ChunkMesher` (`scripts/world/chunk_mesher.gd`) builds a chunk's arrays (`build_arrays`): hidden
  faces culled, merged faces, corner shading (`AO_CURVE`), a paper material code per block
  (`paper_code`, `PAPER_*` constants) that the terrain shaders read.
- **Threaded remesh.** `VoxelWorld.threaded_remesh` (default true): dirty chunks are meshed in
  batches of `VoxelWorld.remesh_batch` (12; 4 on Potato, from the Graphics profile) on a `WorkerThreadPool` group task against a frozen copy of the
  grid (`_frozen_copy`), then placed on the main thread. With it off, 6 chunks a frame on the main
  thread. `start_prebuild(centre, view_radius)` meshes the whole map behind the loading screen
  (seen-from-above chunks in view first) and emits `prebuilt`. Tests: `threaded_remesh`,
  `chisel_during_remesh`, `merged_terrain_faces`, `loading_surface_first`.
- **No block grid on the GPU.** What a face needs to know about its neighbours is baked into the
  chunk mesh by `ChunkMesher._face_key`: `UV2.x` the corner shading (`AO_CURVE`), `UV2.y` = dug
  + 2 x four "open beside" bits (the blocks left / right / below / above the face in its own
  plane, for the Papercraft cut lines). Water gets its bank sides in `UV.y` (bits +x, -x, +z, -z,
  `_open_side`). So a dug block only re-meshes its chunk; nothing is uploaded (the old 3D grid
  textures and their 0.12 s re-upload stutter are gone). `VoxelWorld.mark_as_made()` keeps
  `orig_data`, the map as made, which tells dug faces from natural ones.

### 2.3 Blocks

`Blocks` (`scripts/world/blocks.gd`): an anonymous `enum` of ids (`AIR`, `DIRT`, ... `SPAWNER`,
`SENTRY_SCRAP`, `SENTRY_GLUE`, `PAPERWEIGHT_BLUE`, `PAPERWEIGHT_RED`, `SENTRY_STAPLER`, `COUNT`) and `DEFS`, one row per id **in the same order**:
`[name, hits to break (0 = indestructible), colour, solid, opaque cube, drop]`, drop being `""`,
`"mat:<name>"`, `"scrap"`, `"cheese"` or `"item:<gadget id>"`. `_static_init` fills the lookup
tables `SOLID`, `OPAQUE`, `TARGETABLE`, `HITS`, `COLOR`, `CHISELABLE`, `COPYABLE`. 36 painted
colours (`PAINT_0..PAINT_35`, `PALETTE_SOLID` = 26 opaque, the rest glass). Helpers: `is_gate`,
`is_trap`, `is_conveyor`, `is_machine`, `is_stash`, `is_team_block`, `is_paperweight`, `is_sentry`,
`solid_for(id, team)`, `rotate180(id)`. **Glow crystals:** `GLOW` is the white one (every map
crystal, every dug or bought one); `CRYSTAL_1..CRYSTAL_11` are the dyed ones (cyan, red, orange,
yellow, lime, green, sky, blue, purple, pink, magenta). All drop `"mat:crystal"` (a white crystal,
`ClassDefs.MATS` / `MAT_BLOCK`), `is_crystal`, `crystal_ids()`, and `crystal_for(palette)` maps a
brush colour to the nearest-hue crystal (low-saturation colours give white). `CrystalGlow` lights
each crystal in its own colour. Paperweights are non-solid blocks (nobody collides with the
hanging cell) that count as placed traps (`is_placed_trap`, `trap_team`).

Gadgets are block ids, so placing, digging, blasting, saving and network sync of a gadget is the
same code path as dirt.

### 2.4 Digging, blasting and TNT

- `Match.try_dig(rat, cell)` checks reach (`Config.DIG_REACH` = 4.5), rate (`DIG_RATE` = 3.0/s x
  the class's `dig`), protection, then `damage_block` -> `hits_for` -> `_break` (drops, scrap,
  cheese, gadget refunds). Class `power` / `brush` from `ClassDefs.CLASSES`.
- `Match.blast(origin, radius, power, by, cells)` is the one explosion rule (stationary TNT,
  Mobile TNT, meteors). Damage is `power` dig hits at the centre fading to 0 at `radius`, through
  the normal durability table; it chains TNT (`light_tnt(c, 0.25)`), hits stashes, cracks gates
  (`(GATE_HP + 1) / 2` per blast), shoves rats (never hurts them) and makes them drop a cheese.
- **Precomputed blast cells.** `blast_shape(radius, frac)` caches the offsets and falloff per kind
  of blast (every TNT shares one shape). When TNT is placed, `_tnt_entry` stores
  `blast_cells(...)`, and `_tnt_sees(cell)` adds blocks that appear in reach later, so the bang
  itself has little to do. `TNT_RADIUS` = 2.9, `TNT_POWER` = 10.0; Mobile TNT
  `DYNAMITE_RADIUS` = 2.4, `DYNAMITE_POWER` = 6.5, `DYNAMITE_FUSE` = 3.0.
- `impulse_blast` (Impulse Grenade) damages nothing; it only shoves.

### 2.5 Chisel, Pantograph and Colour Brush

| Tool (pocket id) | Code | Notes |
|---|---|---|
| Chisel (`chisel`) | `Match.try_chisel_remove`, `try_chisel_add`; `VoxelWorld.set_micro`, `micro` masks | `CHISEL_RATE` = 4/s, `CHISEL_STAMINA` = 6 per microvoxel outside Free Build. Microvoxels collide, save and copy. |
| Pantograph (`pantograph`) | `Match.copy_region`, `paste_check`, `try_paste`; `Blueprint` (`scripts/match/blueprint.gd`) | Edge limit `PANTOGRAPH_MAX` = 9. The clipboard is local to the controller; pasting is validated. Copies building materials only (no gadgets). |
| Colour Brush (`paintbrush`) | `Match.try_paint_block`; `PlayerController._brush_paint`, `_brush_sample` | Paints dirt and painted blocks, and dyes glow crystals (`Blocks.crystal_for`: a crystal stays a crystal); C / Y picks the colour. |
| Painted block (`paint`) | `Match.try_place_paint` | A placeable block in the selected palette colour. |

### 2.6 Liquids

`LiquidFlow` (`scripts/match/liquid_flow.gd`), one instance per liquid (`Match.lava`,
`Match.water`). Event-driven: only liquid next to a recent change is looked at. Lava:
`LAVA_TICK` 0.45, `LAVA_REACH` 3, `LAVA_CAP` 1200; water: 0.25, 5, 2500. Lava touching water
hardens into stone. Lava Rise raises the cap to `Config.LAVA_RISE_FLOW_CAP` = 20000.

### 2.7 Maps, 180-degree symmetry and themed arenas

- `MapGenerator` builds only team 0's half (`x < HALF` = 64) from the seed, then turns it 180
  degrees onto the other half (`Blocks.rotate180` swaps team colours and conveyor directions).
  Both teams always get identical terrain and resources. `GROUND` = 32 (base platform level).
- Themed arenas: `Arenas.LIST` (`scripts/world/arenas.gd`) maps an id to a name and a script in
  `scripts/world/arenas/`: `house`, `garden`, `sewer`, `ocean`, `dumpster`, `kitchen`, `basement`,
  `cabin`, `mushroom`, `pinball`, `rat_metropolis`, `cheese_moon`, `the_bedroom`,
  `the_office_desk`, `blade_rat_city`, the eight gizmo-first arenas (`checkout_lanes`, `laundromat`,
  `mailroom`, `garage_workbench`, `science_lab`, `toy_train_table`, `bowling_alley`,
  `attic_craft_table`; `Arenas.GIZMO_ARENAS`), `starter_island`, `showroom`, `prop_gallery` (26 core:
  twenty-four themed arenas, the Showroom and the Prop Gallery), then the **map pack** (`scripts/world/arenas/pack/`,
  `PackArena`; batch 1: `giant_kitchen_toaster`, `bedroom_underbed`, `inside_house_cat_attack`,
  `garden_gnome_cannon`, `office_desk_printer`). Pack props are data (`PackProps`,
  `scripts/world/props/pack_props_NN.gd`); `Arenas.RULES` forces modifiers per arena. Each script `extends ArenaKit` and overrides `build()` (team 0's
  half only; writes at `x >= HALF` are ignored) and optionally `extra_resources()`,
  `cave_top()`, `cave_links()`. `Arenas.generate` then stamps the bases, tops up cheese and scrap,
  mirrors the half, seals liquids and (Menagerie) picks the colony corner and up to
  `NEST_SLOTS` = 10 nest sites. Randomness only via the kit's `rng` (seeded from the match seed)
  and `pick` / `pick_n`. Arenas in `Arenas.NIGHT` (Blade-Rat City) are played at night:
  `GameSession._night_look` sets the sky's `night`, an indigo ambient, teal fog and moonlight
  (colours only; `MenagerieView` keeps that sky by day). Details: `docs/ARENAS.md`.
- Shared underground pass (`ArenaKit.underground`, after `build()`): `_caves` (15 networks per
  half on three tiers - 5 upper crawlspaces, 6 mid caverns looped by 3 x 3 tunnels with 1-2
  level **arteries**, 4 deep rooms; `tiers()`), `_cave_doors` (4-5 marked ladder shafts, or the
  arena's `cave_links()` pockets), `_biomes` (geode, grotto, cistern, mine, magma per room,
  weighted by `BIOME_WEIGHTS[arena_id]`), `_riches`, mushrooms, `rat_secrets`, `_dress_caverns`
  (carved props up to 8 a half), `lay_moon_pads`. `Arenas.generate` returns `caves`,
  `arteries`, `shafts`, `props`, `centre_pad` and `moon_pads` (only the reachable pads when the
  bots' walking field is built) alongside `nests`, `secrets` and `routes`.
- **Carved props** (`MicroProps`, `scripts/world/microvoxel_props.gd`): six signature 7x7x7
  chisel-art props (`MicroProps.SIGNATURE`) plus their modular pieces, and four cyber props
  (`MicroProps.CYBER`: neon sign, spinner car, noodle kiosk, AC unit), each within 9 x 9 x 9.
  Stamp with `ArenaKit.stamp_microvoxel_prop(id, origin, rotation_steps)`, or `dress` /
  `dress_wall` / `dress_floor` / `furnish`; capped at `PROPS_PER_HALF` = 12. The half copy turns
  carvings with `MapGenerator.rotate_mask` ((mx, my, mz) -> (6 - mx, my, 6 - mz)). The lobby's
  Chisel Art Gallery shows all six, its cyber wing the four cyber props
  (`MapGenerator.LOBBY_GALLERY`).
- **Moon pads:** `centre_pad` (open sky at (63, 63), a pad laid over liquid) and up to
  `MOON_PADS` = 4 level open-sky 3 x 3 side pads per half; `Match` hands them to
  `MoonCheese.pads`, which picks the seeded side spot from them (`MoonCheese.pad_y` for the
  centre).
- The Menagerie defaults to **The Cavern Fields** (`CavernFields.generate`), or the Island
  (`mm_map: "island"`), or any themed arena.
- Maps are generated on a worker thread before the session is built (`MapGenerator.warm`,
  `Arenas.warm`, cached by arguments).

### 2.8 Game modes

| Mode | `settings.mode` | Win / lose | Main code |
|---|---|---|---|
| Cheese Race | `race` | First team to `goal` banked cheese (`Match._check_win`) | `Match` |
| Scrap Race | `scrap` | First to the scrap goal (default `SCRAP_GOAL` 300); banked cheese raises the team's scrap value (`SCRAP_CHEESE_REF` 8, `GROWTH_BONUS` 1.5) | `Match._bank_scrap`, `Match.vault` |
| Capture the Cheese | `capture_the_cheese` (`CaptureSystem.MODE`) | First to `goal` captures (default `CTC_GOAL` 3, 1-10): the enemy's Giant Cheese Wheel onto your pedestal while yours is home | `CaptureSystem` (`scripts/match/capture.gd`) |
| Mechanical Menagerie | `menagerie` | Survive `mm_days` nights (default `MM_DAYS` 5; 0 = endless); lose when the vault hits 0 | `MenagerieSystem` |
| Free Build | `free` | None; class `maestro` (flight, unlimited); its setup page (`MainMenu._show_free`, also **Play Online > Host Free Build...**) picks the map or a flat build plot (`MapGenerator.flat`), seed, sky (Night uses `GameSession._night_look`), gravity (`Match.FREE_GRAVITY`, the only rule Free Build changes) and "Start flying", remembered as `Config` `free_*`; test `online_and_free_build_setup`; the Workshop's Sandbox tab adds machines, special blocks, pickups, events and props (`Sandbox`, `scripts/match/sandbox.gd`) | `Match.free_mode`, `MenagerieSystem.sandbox` |
| Lobby playground | `lobby` | None; before a hosted / dedicated round (`Match.lobby_settings`) | `Match.lobby` |
| Learn to Play | `race` + `tutorial: true` | Goal 2, Moon Cheese drops off (ten steps; the last lands a Moon Cheese, which paws can't hold, on the bare cell `TutorialGuide.moon_cell()` just past a starter belt, `TutorialGuide._lay_belt`; the player lays a free Conveyor under it, turned toward the base if laid the wrong way, and the belt carries it home as Cheese Express; worth 1, it wins and finishes). The step reached is saved (`Config` `tutorial_step`; `TutorialGuide.resume_step()`, `RESUME_AT` moves a step that needs an earlier one's setup back to it; bases are protected, so the Spring step marks `TutorialGuide.spring_cell()` outside; the menu button says "Learn to Play (step n of 10)"). A step taken longer than `REHINT_AFTER` 40 s adds its `HELP` tip; a cheese dropped on the way home is marked where it fell. The closing line (`DONE_LINE`) is on the Results screen, whose buttons for the tutorial are Main menu (first), Learn to Play again (same map) and Quit | `TutorialGuide` (`scripts/match/tutorial.gd`), `ResultsScreen.tutorial()` |

`Match.mode_name()` returns `lobby`, `free`, `menagerie`, `capture_the_cheese`, `scrap` or `race`
(`ServerList.MODES` has display names). Raid rule (race and scrap; off in Capture the Cheese,
where `cheese_in_vault` is always 0): stand in the enemy base
`RAID_TIME` = 3.0 s to lift a banked cheese; a defender at home locks the vault.

**Beats (`MatchBeats`, `m.beats`).** What everyone should know the moment it happens: the lead
changing hands (`lead`), a team's last trip (`last_trip`), and the winning cheese on the move
(`winner_up`, `runner[team]`, a marker for the other team). The server decides and sends the usual
`fx` and `toast`; `last_trip()` and `needs_text()` read the score, so a client works them out itself.
`story` keeps the score over time for the Results card (`ScoreStory`). Tests: `match_beats`,
`winning_cheese`, `score_story`.

**Match-point music (`a03b5b8`).** `Match.match_point()` is `beats.last_trip()` for either team:
true when a team is within `Config.HURRY_POINTS` = 2 cheese of the goal (Cheese Race) or within
`HURRY_SCRAP_SHARE` = 0.1 of the scrap goal (Scrap Race) or one capture from the goal (Capture
the Cheese); never in the Menagerie, lobby or Free Build. `GameSession._process` calls `Sfx.hurry(m.match_point())`, which tweens the music's
`pitch_scale` to `HURRY_PITCH` = 1.1. Test: `music_hurry`.

### 2.9 Mechanical Menagerie (`scripts/match/menagerie.gd`)

Full design: `docs/MECHANICAL_MENAGERIE.md`. Code essentials:

- `MenagerieNews` (`m.menagerie.news`) says what's happening: `tonight()` and `coming()` (machines, read
  from `raid_total()`, the mix and `WAVES`, also in a joined player's game), the dusk and wave lines, a
  vault at `LOW` or less, wrecked sentries. Best nights: `Career.best_night(difficulty)`. Test:
  `menagerie_news_*`, `menagerie_best_night`; pictures: `tests/dev/mm_info_shot`.
- `MenagerieSystem` is held as `Match.menagerie` and is inert unless `mode == "menagerie"`
  (`menagerie.on`) or Free Build (`menagerie.sandbox`, not the tutorial). **Check `live()`
  (`on or sandbox`) for anything about machines, sentries or nests; check `on` only for the
  Menagerie match itself** (night, music, chalk, vault, day clock, ready vote, match end). In
  Free Build `step()` does nothing until something exists, builds the nav fields lazily, and nests
  send one machine every `SANDBOX_NEST_EVERY` up to `SANDBOX_MAX_MOBS`. The Sandbox:
  `scripts/match/sandbox.gd` (`Sandbox.items()` is the one list: Workshop tab, the Sandbox Stamp
  hand item `"sandbox"` holding `PlayerController.sandbox_pick`, and `Sandbox.use()` on the
  server via `Match.try_use_equipped`). Machines are `Automaton` (`scripts/actors/automaton.gd`, extends `Rat`) and are
  **not** in `Match.rats`. Navigation is one flow field (`NavField`) from the vault, rebuilt a slice
  at a time. View: `MenagerieView` (`scripts/match/menagerie_view.gd`).
- **Night budget:** with `Config.MM_THINK_STAGGER_MIN` (16) machines or more, each machine runs
  `_think` every `MM_THINK_EVERY` (3) ticks, on `(uid + _tick) % 3 == 0`, with `dt * 3` so its
  timers catch up; `_step_autos` still moves every body every tick. Hound packs are counted for all
  Hounds together every `MM_PACK_EVERY` 0.25 s (`_count_packs`); glue pools bucket the machines
  into a 4-block grid once a tick and only look in the cells their circle touches. In the view,
  `_merge_boxes` merges plain box parts (cut-edge surface) and cylinder parts (plain surface) into
  one two-surface mesh per moving piece; sentry models merge too (`root`, `Head`, `Drum`; only the
  crate `Base` casts a shadow); every eye halo and every contact blob is one shared
  `MultiMeshInstance3D` each (`_batch_glows`: halos within 25 blocks, blobs within 40 and not on
  Potato, where `BlobShadows` already draws them). Test `menagerie_night_budget`.
- Clock: `MM_DAY` 180 s; first night `MM_NIGHT` 120 s, +`MM_NIGHT_GROWTH` 15 a night up to
  `MM_NIGHT_MAX` 420. The colony votes Ready by day (`vote_ready`, F / X) to bring dusk to
  `MM_READY_DUSK` 3 s. `_dawn()` adds a nest every dawn (up to `MM_SPAWNERS_MAX` 12) and tops them
  up to `MM_SPAWNERS` 4, so wrecking one counts for that night only.
- **Nest guards (day).** `_post_guards()` puts `guard_count()` machines (2 to 4) at each nest every
  morning; `Automaton.guard` runs `_guard()` instead of `_think`: near its nest, after any rat within
  `MM_GUARD_SIGHT`, never past `MM_GUARD_LEASH`, no stealing, no chewing, no lava. Digging a nest calls
  another every `MM_NEST_CALL` s. At dusk they become ordinary raiders and count as part of their
  nest's share. Settings key `mm_guards: false` turns them off (tests). Test `menagerie_nest_guards`.
- **Bosses and themes.** `boss_night(n)`: every third night and the last. `boss_kind()`: they take
  turns, so 5 nights hold Iron Tom (3) and the Shredder (5). A boss comes even with every nest wrecked.
  Nights 4, 7, 10... are themed, other nights from 3 on 30%. Test `menagerie_bosses_and_themes`.
- **Measure it:** `tests/dev/menagerie_probe` plays whole games; `tools/menagerie_table.py` adds them up.
- **Raid size.** `raid_size()` = `(MM_WAVE_BASE 26 + MM_WAVE_PER_DAY 8 x (day - 1)) x difficulty x
  (1 + MM_PLAYER_SCALE 0.1 x (rats - 1))`, x `MM_LAST_NIGHT` 1.25 on the last night. `raid_total(count)` scales it by nests: up to
  `MM_SPAWNERS` nests each send an equal share, each nest beyond adds only `MM_WAVE_PER_NEST`
  (0.04) of the whole, rounded once, at least one per nest. `nest_share(count, i)` splits the
  total evenly, the first nests taking the remainder. Example: night 3, 4 rats, normal, 6 nests ->
  42 x 1.3 = 54.6 x 1.08 = **59 machines**. `DIFFICULTY` = easy 0.7 / normal 1.0 / hard 1.45.
  Waves: `WAVES` (opening / siege / frenzy). Mix by night: `MIX`. Themed nights: `THEMES`.
- **Vault and losing.** The vault is `m.scores[0]`, starting at `MM_START_CHEESE` 12.
  `_check_end()` ends the game (`_finish(1, ...)`) **the moment the vault reaches 0**, once
  `nights_done >= MM_GRACE_DAYS` (1), even with stolen cheese still on its way to a nest. Before
  the first night has passed, `take_cheese` and `vault_empty` keep the last cheese protected.
  Surviving `days_goal` nights wins (`_finish(0, ...)` in `_dawn`).
- **Roster** (`ROSTER`): hound 40 hp, pouncer 34, cheese_fox 45, clamper 8, inkling 40,
  **staplejaw 80**, **rhino 105**, clock_rat 40; bosses (one every third night, taking turns)
  **iron_tom 675**, **shredder 600**: all x `Config.MM_HP_MULT` = **0.9** (every machine carries
  90% of its table hp), then hp grows `MM_HP_GROWTH` 0.04 a night up to +0.4 (`hp_mult()`).
- **Workshop Upgrades tab** (`ClassDefs.SHOP_CATS` "upgrades"; every `ClassDefs.UPGRADES` id
  sorts there via `PlayerController.shop_category`). Each upgrade's tier count is its own
  `tiers` list (`ClassDefs.tiers_of(id)`); stored per rat in `Rat.upgrades`, read with `rat.up(id)`.
- **Menagerie tool upgrades** (Menagerie only; `ClassDefs.SHOP` kind `"upgrade"`, `tiers`
  `Config.MM_UP_COST` = [25, 50, 90] scrap):

  | id | Name | Tiered values (index 0 = not bought) |
  |---|---|---|
  | `pump_speed` | Pump Speed | `MM_UP_PUMP_CD` [0.32, 0.26, 0.21, 0.17] s between pumps; `MM_UP_PUMP_GAIN` [1.0, 1.25, 1.5, 1.8]; boss loss x `MM_UP_PUMP_BOSS` [1.0, 1.2, 1.4, 1.65] |
  | `pump_blast` | Burst Blast | `MM_UP_BLAST_RADIUS` [3.6, 4.6, 5.6, 6.6]; `MM_UP_BLAST_DMG` [50, 65, 80, 100] |
  | `wrench_swing` | Wrench Swing | `MM_UP_WRENCH_DMG` [22, 28, 35, 44]; `MM_UP_WRENCH_AOE` [0, 1.6, 2.3, 3.0] at `MM_UP_WRENCH_SPLASH` 0.7; `MM_UP_WRENCH_PUSH` [6.5, 8, 9.5, 11] |

  `ClassDefs.UPGRADES` maps each to its tool; `Icons.ALIAS` gives them the tool's icon;
  `PlayerController.shop_category` files them under Tools; they never enter a pocket.
- Sentries: `scrap_sentry`, `glue_sentry` (50 scrap, `max` 3) and `stapler_sentry` (45 scrap,
  `max` 3), tiers in `SCRAP_TIERS` / `GLUE_TIERS` / `STAPLE_TIERS`, wrench upgrades at
  `MM_UPGRADE` [0, 75, 150]. `sentry_kind(id)` / `sentry_tiers(kind)` map a block id to its
  kind and table. The **Stapler Sentry** fires staples (4 / 5 / 6 dmg, range 9 / 10 / 11, 0.7 /
  0.8 / 1.0 a second, 1 / 2 / 3 targets a volley) that **pin a lightweight machine**
  (`Automaton.is_light()`: `body_r` <= 0.31 and not a boss - clampers, hounds, pouncers, foxes,
  inklings, clockwork rats) in place for 1.5 / 1.5 / 2 s (`Automaton.pinned`, also `stun`);
  heavy machines just take the damage. `pinned` rides in the autos snapshot (index 10) so the
  view can draw the staple.
- **Nests** are `Blocks.SPAWNER` blocks, `Blocks.HITS[SPAWNER]` = `Config.MM_SPAWNER_HITS` =
  **42** dig hits (three times the old 14; about 10 s for a Digger), bursting into 14 scrap.
  `MenagerieSystem.nests` is kept from the block grid on host and clients alike
  (`on_block_changed`).
- **Chalk pathing** (day only; `scripts/match/chalk_paths.gd` `ChalkPaths`, drawn by
  `scripts/match/chalk_view.gd` `ChalkView`, both owned by `MenagerieView`): for every nest,
  the route tonight's machines take to the vault, as dashed chalk on the floor. Presentation
  only, and cheap:
  - `ChalkPaths` has its **own `MenagerieSystem.NavField`** (goals: the vault platform cells at
    `GROUND` over `base_zone(0)`, `rest_after` 0), so it runs on clients too (the authority's
    `nav` is never read or built there) and never touches gameplay. The spec named `BotPath`
    (the rats' A*); the machines steer on the flow field, so the chalk follows the field.
  - **One route a nest**, traced on the finished field with the same `downhill` /
    `planned_step` moves `_steer` uses (1 up, up to 3 down, pitfalls as floor, traps not
    avoided), capped at `MAX_STEPS` 1200 cells.
  - **When**: `world.block_changed` (any id change: blocks, gadgets, gates, sentries) marks it;
    after `DEBOUNCE` 0.4 s of quiet the field is rebuilt a slice a tick
    (`NavField.STEPS_PER_TICK` 260 cells) and then **one nest is traced a tick**; the new
    routes swap in together (`version` bumps). A nest appearing or wrecked, or a new day,
    retraces at once. Idle: `step()` does no work at all (`work` = 0). Night, or the match
    over: `routes` is emptied. Test `menagerie_chalk_paths` keeps the worst single step under
    12 ms while spamming blocks (about 3.5 ms here, the field slice plus one trace; while blocks
    keep changing nothing runs at all).
  - **Route flags** (`Route.flags`, a byte a cell): `F_TRAP` (a trap, sticky, squeaker in the
    cell or a pitfall under it: **gold**), `F_ROOF` (solid rock 2-10 blocks above: a tunnel or
    cave, so the view adds a faint see-through dotted line at `surface_y` and `F_MOUTH` marks
    the first roofed cell for the tunnel-entry arrow), `F_DROP` (reached by a 2-4 block drop:
    a down arrow on the ledge), `F_SEALED` (**red**).
  - **Sealed**: when the field never reaches the nest (the colony walled itself in), the
    machines' real fallback is to walk straight at `base_center(0)` and chew (see `_steer`),
    so `_seal` draws that straight dig, red, from the nest toward the vault, and puts the
    **breach X** on the first solid block of the colony's on that line (`placed_team`, a team
    block, a gate or a sentry) - or, with none of theirs on it, the first solid block at all.
    Past the breach the route rejoins the field if it is within `RESUME_LOOK` 8 cells.
  - `ChalkView` builds **one `ArrayMesh`** from `routes` when `version` changes: surface 0 the
    dashes, drop arrows and breach X (`chalk.gdshader`, depth-tested, `HOVER` 0.05 off the
    surface they lie on). Nothing is drawn through the ground: chalk in a tunnel shows only
    when you can see that tunnel floor (the see-through ghost line was removed as clutter).
    Corners curve through midpoints; dashes `DASH` 0.5 / `GAP` 0.35, width 0.13 jittered;
    vertex colour is the chalk, `UV2` a random pair a stroke that the shaders scatter with the
    `fade` uniform, so at dusk (`FADE_T` 1.2 s) the chalk lifts and blows away like dust and
    the mesh is dropped. Shot rig: `tests/dev/chalk_shot.tscn`.
- Online: `snapshot()` / `apply()` / `glide()`; player actions go through `try_use_equipped`
  (wrench, pump) and the `mm_ready` act.
- Tests: the `menagerie_*` cases (`menagerie_chalk_paths` for the chalk), `gloves_throw_machines`,
  `arenas_menagerie_both_bases`.

### 2.10 Grapple Gloves (`scripts/match/grapple.gd`, `GrappleSystem`)

Gear. Tab takes them in hand (`PlayerController.use_gear` sets `hand = "gloves"`); right mouse /
LT grabs (`try_grab`), hold to charge (`THROW_CHARGE_TIME` 1.0 s, `THROW_MIN_SPEED` 11 to
`THROW_MAX_SPEED` 37.5, `THROW_LIFT` 6.3), release throws (`throw_held`). Grabs a teammate
(`GRAB_REACH` 1.8), a lit Mobile TNT / Impulse Grenade / Wind-up Decoy (`GRAB_ITEM_REACH` 2.6), or
yanks loose cheese / scrap / a stash (`GRAB_YANK_REACH` 5.0). In the Menagerie they also pick up
**any machine that is not a boss** (`GrappleSystem.grabbable`: alive, `not is_boss()`, not clipped
on, not already held) within `GRAB_MOB_REACH` 2.2: it drops its cheese, can't attack while held,
wriggles free after `GRAB_MOB_FREE` 3.0 s; thrown, it takes `GRAB_MOB_DMG` 30 and every machine
within `GRAB_MOB_RADIUS` 2.0 of where it lands takes `GRAB_MOB_SPLASH` 18 and is bowled over.
`GRAB_COOLDOWN` 5.0 s after letting go; a carried rat breaks free with `GRAB_BREAK_PRESSES` 3
jumps in `GRAB_BREAK_WINDOW` 1.0 s.

### 2.11 Other gameplay systems

| System | File | Notes |
|---|---|---|
| Siege machines (cannon, crane, dozer) | `siege.gd` (`SiegeSystem`) | Machines are blocks `CANNON` / `CRANE` / `DOZER`; registered on place; F pilots; rats can ride in a cannon barrel |
| Mobile TNT, Impulse Grenades and White-Out canisters | `dynamite.gd` (`DynamiteSystem`) | Thrown objects with physics, max `DYNAMITE_MAX_ACTIVE` 16. A `Stick` with `whiteout` set flies like a grenade, passes rats and bursts on the first solid thing it touches: `Match.whiteout_splash(pos, owner)` erases `world.damage`, `gate_damage` and `stash_hits` in the 3x3x3 patch and gives a battered sentry `WHITEOUT_SENTRY_REPAIR` 60 hp; repairs tally as `repairs`. Never placed (`try_place_gadget` refuses it; `try_use_equipped` throws it). Wire: entry index 7 of a stick |
| Paperweight Ceiling Traps | `paperweights.gd` (`PaperweightSystem`), `paperweight_view.gd` | `Blocks.PAPERWEIGHT_*`, hung under a solid block (`try_place_gadget` demands a ceiling). `Match.paperweights.list` cell -> `Weight` {state ARMED / DROP / REST / WIND, drop, fall_to, owner}. An enemy rat or machine in the column within `PAPERWEIGHT_DROP` 4 blocks (own team walks under freely; nothing solid between) releases it: it falls at `PAPERWEIGHT_SPEED` 14 to the first floor below, squishing whoever its underside passes (Cat Attack `squish` fx; rats stunned `PAPERWEIGHT_STUN` 1.5 s and, in PvP, drop one cheese; machines take `PAPERWEIGHT_DMG` 40 and are stunned, credited to the trapper), rests `PAPERWEIGHT_REST` 0.8 s, then winds up over `PAPERWEIGHT_WIND` 10 s (click-whir). Only moving weights go in snapshots (`snapshot` / `apply`, snap key `pw`); the list itself follows the block grid |
| Magnet (gear) | `Rat` (`magnet_t`, `magnet_fired`), `Match._magnet` | A press starts a `MAGNET_TIME` 0.9 s pull: loose cheese and scrap within `MAGNET_RANGE` 6 fly to the rat at `MAGNET_PULL` 14 (the normal pickup rule collects them; cheese is `yank`ed so no Relay Boost), and on the press every machine within range is tugged `MAGNET_TUG` 7 toward the rat (a boss half), knocked off balance and provoked. Cooldown `MAGNET_COOLDOWN` 5 s on the gear coaster. Online: the client keeps input flag bit 64 up while its pull runs; `NetServer.on_input` fires the server's copy once a cooldown, and `_simulate_rat`'s remote branch runs `_magnet` for it |
| Wind-up Decoy | `windup.gd` (`WindupSystem`) | A `Rat` body outside `Match.rats`; copies its owner's `hat` and `stock` so it passes for them |
| Meteors / Cat Attack | `meteors.gd`, `cat_attack.gd` | Extras |
| Lava Rise, Flash Freeze, Fungal Outbreak, Class Roulette, Cheese Rain | `extras.gd` (`ExtrasSystem`) | Pure block changes, effects and toasts: nothing new on the wire |
| Setup Phase | `setup_phase.gd` | `SETUP_TIME` 75 s, `SETUP_SCOUT_AT` 30, `SETUP_STIPEND` 20 scrap |
| Teleporters | `Match._place_teleporter`, `tele_*` dictionaries | One set per rat. Drawn as office printers: `PrinterModel` (chunk mesh, 4 facings from the cell), `TeleporterView` (LEDs, scan bar, sheet slide; `tele_go` / `tele_arrive` / `tele_no` fx carry `[team, rat id, cell]`), `RatSprite.fold()` / `unfold()` (a real origami fold: `RatSprite._origami`, an 8x8 copy of the card whose three creases `rat_rim.gdshader` folds when `card_uv` is on; `fold_angles` / `unfold_angles` time them). A trip holds the rat still for `Config.TELE_FOLD + TELE_PRINT` (`Rat.printing`, `Match._tele_trip`; the server ignores its input and sends `pr` in kicks) |
| Clothespin Zip-Line | `ziplines.gd` (`ZiplineSystem`, `m.zip`), `zipline_view.gd` (`ZiplineView`) | Two clicks with the Clothesline gizmo: each puts a `Blocks.ZIP_ANCHOR` block (not solid, targetable, 1 hit, never meshed) in the cell in front of the face aimed at. `ZiplineSystem.check(world, from, to)` is the one rule for the far end (span `ZIP_MIN_SPAN` 3 to `ZIP_MAX_SPAN` 28, rise at most 0.6 per block, drop at most 1.6, clear line of sight) and is what the dotted preview and the context card ask too. A lone first pin lives in `pending` and is taken back (nothing spent) when the hand changes, it is clicked again, 40 s pass or its owner walks off. Riders are `{rat or pickup, s, v}` on a `Line`: `ZIP_SPOOL_SPEED` 6 on the flat or uphill, gravity adds speed downhill up to `ZIP_MAX_SPEED` 16, `ZIP_SPACING` 2 blocks between pins. Cheese is caught at the Start Anchor or anywhere on the twine (`_catch_cheese`), hangs `ZIP_HANG` under it, and is dropped at the End Anchor with `ZIP_HANDOFF` (1 block/s) forward speed, set just past a floor-level end anchor (`_clear_anchor`); every catch and handoff calls `_touched` (Moon Cheese idle timer reset, then `CheeseExpress.touch` keyed on the Start Anchor's cell: one unique gizmo per line). Rats board with Interact at the Start Anchor or by jumping into the twine; Jump lets go keeping the speed (`dismount`); a stunned or held rider falls off. Enemy rats touching a hanging cheese snatch it (`snatch`); any other change of its velocity over `ZIP_KNOCK` (a blast, a shot, Grapple Gloves) knocks it off. Either anchor, or the block it is pinned to, gone: `_snap` lets everything go with its speed. On the wire: `snap["zp"]` (`snapshot()` / `apply()`), `"zp"` in kicks and private state for the rider's own line, acts `zip_cancel` / `zip_board` / `zip_off`; replicas `glide()` pins between snapshots and `pin()` their own rat. Effects (`m.fx`): `zip_pin`, `zip_twang`, `zip_catch`, `zip_release`, `zip_knock`, `zip_snap`; `ZiplineView._on_fx` plays placeholder sounds for them and `hum_pitch()` is the transit-hum hook. Lines are not saved with a map |
| Crumb trail | `crumb_trail.gd` | Cheese carriers drop crumbs |
| Cheat code | `cheat_code.gd` | Typed in the playground: infinite materials for the next match. Typed in a match by the host: the debug menu (4.9b) |
| Cheese Express | `cheese_express.gd` (`CheeseExpress`, static) | Loose cheese sent home by gizmos; see below (off in Capture the Cheese) |
| Capture the Cheese | `capture.gd` (`CaptureSystem`, `Match.capture`), `capture_view.gd` (`CaptureView`) | The Giant Cheese Wheels; see below |

**Cheese Express** (`scripts/match/cheese_express.gd`; branch `feat/cheese-express`). Player rules in
`docs/GAME_DESIGN.md` "Cheese Express".

- **State on `Match.Pickup`:** `express`, `express_start`, `express_gizmos` (key -> true: a `Vector3i`
  cell for a spring / wall spring / conveyor run, `"i<stick uid>"` for an Impulse Grenade,
  `"c<machine uid>"` for a cannon), `express_belts` (conveyor cells ridden; a cell touching one already
  ridden joins that run, `CheeseExpress.NEAR`), `express_team`, `express_rat`, and the two the
  clients see, `express_n` and `express_dist`. `Pickup.from_rat` (new) is set by `drop_carried` and
  `drop_cheese` next to `from_team`.
- **Who owns it:** `express_team` = `from_team` if a rat dropped or threw it, else the first gizmo's
  builder: `Match.gizmo_team` (cell -> team, written in `try_place_gadget` for `spring`, `conveyor`,
  `wallspring` by players **and** bots, erased in `_on_block_changed`), the cannon's `mc.team`, the
  grenade thrower's team. Map-built gizmos have no team (-1, never a hijack).
- **Hooks (authority only; `CheeseExpress.live` is false on replicas, in the lobby, Free Build and a
  finished match):** `Match._step_pickups` calls `CheeseExpress.touch` at the spring-below, spring-beside
  and both wall-spring bounces, and `touch_belt` on a conveyor; `Match.impulse_blast(origin, by, key)`
  (`DynamiteSystem` passes the owner and `"i%d" % uid`); `SiegeSystem.fire` fires loose cheese found by
  `barrel_cheese(mc)` (on top of the cannon, up to `BARREL_MAX_CHEESE`) at `EXPRESS_CANNON_SPEED`
  instead of a ball, free. `GrappleSystem._grab_thing` calls `CheeseExpress.clear` (a yank ends the
  streak, and `touch` ignores `p.yank`); a rat collecting it removes the pickup anyway.
- **Banking:** after the physics, `_step_pickups` updates `express_dist` and, when
  `CheeseExpress.bank_team` finds it in a `MapGenerator.base_zone` (only team 0 in the Menagerie),
  removes the pickup and calls `CheeseExpress.bank`: `scores[t]` (or `vault[t]` in Scrap Race) +1,
  bonus to `team_bank[t]["scrap"]` and `Match.express_scrap[t]`, `tally(r, "banked")` and
  `count(r, "engineer", bonus)` for `express_rat` only when it is on team `t`, `fx("express_bank",
  pos, {tier, team, scrap})`, `toast(callout, -1)`, then `_check_win(t)`. Formula in
  `CheeseExpress.bonus` / `mult`, tunables `Config.EXPRESS_*`. Hijack = `express_team >= 0` and
  `!= t`. Plain (non-express) loose cheese in a base still just lies there.
- **Wire:** `NetServer._snapshot` sends express pickups as `[uid, kind, pos, express_n, express_dist]`
  (5 entries; plain ones keep 3); `NetClient._apply_pickups` reads it. Effects (`express` with the
  gizmo count for the chime, `express_bank`) and the callout toast go through the normal event
  stream. `Net.PROTOCOL` 17.
- **Look:** `MatchView._express_look` / `_make_express_deco` (gold `express_material()` shell, an
  additive halo quad, a `CPUParticles3D` confetti trail in world space, a `Label3D` combo tag from
  `CheeseExpress.tag`); `_on_fx` "express" (chime a whole tone up per gizmo) and "express_bank"
  (burst, `+N SCRAP`, vault confetti for TRICK and up, `win_fanfare` at 1.35 pitch for RUBE, a soft
  alarm for a hijack). Shots: `tests/dev/express_shot.tscn`.
- **Ribbon:** `engineer` / `CHEESE ENGINEER` is first in `Ribbons.LIST` (threshold 10).
- **Tests:** `express_math`, `express_gizmos`, `express_bank_and_hijack`, `express_reset_and_sync`.
- **Bots** build for Moon Cheese only (section 2.12, `BotMoon`); ordinary cheese they still carry by paw.

**Celestial Moon Cheese** (`scripts/match/moon_cheese.gd`, `MoonCheese`, `Match.moon`; branch
`feat/celestial-moon-cheese`, cut from `a1-sauce`). Player rules in `docs/GAME_DESIGN.md`
"Celestial Moon Cheese".

- **When it is on:** `MoonCheese.enabled(settings)` - Cheese Race or Scrap Race, setting
  `moon_cheese` (default true; since the Rulez system it is the rule `moon_cheese` on the Rulez folder's World & Cheese tab, read through `Rulez.from_settings`; the dedicated server's `--no-moon` or `--mutators no_moon`).
  Beside it, **Cheese in the ground** (`MapCheese`, setting `map_cheese`, default true): unticked,
  `Match.setup` runs `_clear_cheese()` for a Moon-Cheese-only game. `Match.map_cheese()` keeps the
  ground cheese whenever Moon Cheese is off, and the two boxes re-tick each other so one is always on.
  **Starting scrap** (`StartScrap` slider on the bot-skill row, setting `start_scrap`, remembered per
  mode in `Config "start_scrap"`; `Match.start_scrap()` in `spawn_rat`, default `Config.START_SCRAP` 6,
  the Menagerie `MM_START_SCRAP` 50; server `--start-scrap`; test `setup_cheese_and_scrap`),
  never in the tutorial, lobby, Free Build, Capture the Cheese or the Menagerie.
- **Spots:** `MoonCheese.spots` = `[centre, team 0's side, team 1's side]`, worked out in
  `prepare()`, which `Match.setup` calls **after** `index_world()` (the world must exist). Every
  spot is the **centre of one voxel column** (`x + 0.5, z + 0.5`, `MoonCheese.snap`), so one
  conveyor or spring on that block takes it. The centre is always `center_xz()` = (63.5, 63.5), the
  middle column; its height is `floor_y` (the standable cell nearest
  `GROUND`). The side spot is picked in team 0's half by an RNG seeded from the match seed
  (`seed * 7919 + 4111`): standable, outside `in_any_base`, at least `MOON_BASE_CLEAR` from the base
  and `MOON_MID_CLEAR` from the centre, preferably within `MOON_SIDE_HEIGHT` of `GROUND`. Team 1's
  spot is `MapGenerator.rot_point` of it (180 degrees: block `127 - x, 127 - z`). `drop_from[i]` is how far above the spot it
  falls from: `MOON_SKY`, or just under the roof in roofed arenas (the skylight ring).
- **Cadence:** `step(dt)` (authority only, after `capture.step`): the first drop at `MOON_FIRST`
  (or `SETUP_TIME + MOON_AFTER_SETUP` with a Setup Phase), then every `MOON_EVERY`; `MOON_WARN`
  seconds earlier `fx("moon_inbound", ..., {rings})` and the `CELESTIAL MOON CHEESE INBOUND!` toast.
  A spot that still has its moon (`active_on`, via `Pickup.moon_spot`) is skipped.
- **Pickups:** kinds `"moon_big"` (centre) and `"moon"` (side) on `Match.Pickup`, with `moon_spot`
  and `hot_until` (rat id -> time). In `Match._step_pickups` a moon on lava calls `lava_bounce`,
  out of bounds calls `redrop` (Express cleared, falls again at its own spot), and a rat touching
  one calls `too_hot` ("moon_hot" fx, throttled by `MOON_HOT_EVERY`) instead of collecting it.
  **Idle fade:** `drop` / `redrop` set `Pickup.moon_idle` = `MOON_IDLE` + the fall time; each step
  `MoonCheese.idle_out` counts it down while the cheese is not in Express and removes it at 0
  (`fx("moon_fade")`). In Express State a **stall timer** runs instead (`moon_stall`, reset by
  moving more than `MOON_STALL_MOVE`, a new gizmo, riding a rig or a zip-line): after `MOON_STALL`
  (20 s) it crumbles the same way and frees its spot; `moon_idle` shows the last `MOON_FADE` s of it.
  `prepare` records each pad's 3x3 floor (`pad_floor`) and `drop` refills blasted holes (`_mend_pad`).
  `GrappleSystem._nearest_thing` skips moons; the Magnet only wants `"cheese"`/`"scrap"`. Bots send
  moons home with gizmos (`BotMoon`, section 2.12).
  `Match.blast` throws a moon along the flat direction away from it (`MOON_BLAST_PUSH`, falling
  off to `MOON_BLAST_FAR` at the edge, plus `MOON_BLAST_LIFT`) and counts the blast as a gizmo for
  Express (`"t<cell>"`). Springs, wall springs, conveyors, Impulse Grenades and cannon barrels work
  through `CheeseExpress.expressable(p)` (cheese or moon).
- **Banking:** `CheeseExpress.bank` handles a moon: worth `MoonCheese.points(kind)` (2 / 1) to
  `scores` (Cheese Race) or `vault` (Scrap Race), Express bonus x `MoonCheese.mult(kind)` (2.0 /
  1.5) into the team pool, hijack = the spot's side (`side_team`) is not the banking team (the
  centre never hijacks). `fx("moon_bank", pos, {big, team, scrap, hijack})`, toast
  `MoonCheese.callout`.
- **Wire:** pickups go in the normal snapshot (`[uid, kind, pos]`; `[..., express_n, express_dist]` in Express; `[..., moon_idle]` for a moon cheese on its fade timer, told apart by length in `NetClient._apply_pickups`); effects and toasts
  in the event stream. `Net.PROTOCOL` 20.
- **Look:** `MatchView._make_moon` (cratered amber sphere from `moon_material`, additive halo,
  star-trail particles, a no-depth-test `Label3D` marker seen through walls by both teams, the
  Express tag), `_moon_look` (tumble and a slow breath; a calm, steady fade - shrink, dim halo, grey marker - through the last `MOON_FADE` s, `moon_fade(p)`; nothing on any cheese blinks), `_moon_ring` (the golden landing ring, held until it lands, round a flat moon icon on the ground); `_moon_drop_mark` (that flat icon under any moon cheese dropping straight down, `MoonCheese.ground_below`; clients have no pickup velocity, so it reads the last snapshot move and hides under a sprung arc);
  fx "moon_inbound", "moon_fall", "moon_hot" (steam + `HOT!`), "moon_bank" (fanfare, chime, vault
  confetti, firework, `+N PTS`, `+N SCRAP`). Shots: `tests/dev/moon_shot.tscn`.
- **Tests:** `moon_spots` (dead centre on every arena, seed-varied and 180-degree symmetric side
  spots), `moon_drops_on_time`, `moon_paws_and_gizmos`, `moon_lava_and_bounds`, `moon_banking`
  (points, multipliers, hijack, replica sync), `moon_idle_fade` (30 s untouched, cancelled by a gizmo, synced), `moon_extras_toggle` (ticked by default, nothing drops when off, `--no-moon` / `--mutators no_moon`). `new_match()` in the test runner turns
  `moon_cheese` **off** so older tests aren't hit by falling moons; `moon_match()` turns it on.

**Capture the Cheese** (`scripts/match/capture.gd`, `CaptureSystem`; branch `feat/capture-the-cheese`).
Player rules in `docs/GAME_DESIGN.md` "Capture the Cheese".

- **Switching it on:** `settings.mode == "capture_the_cheese"` (not in the lobby) sets
  `Match.capture.on`; `Match.capture` exists in every mode (`on` false, `wheels` empty), so callers
  just test `m.capture.on` / `m.capture.carrying(r)`. `Match.cheese_needed` returns 0 and
  `Match._clear_cheese()` turns every `world.cheese_cells` block to dirt after the map is built
  (arenas and imported maps too). `cheese_in_vault` is 0 (no raids), `_deposit` is skipped,
  `CheeseExpress.live` is false, and Cheese Rain drops `CTC_RAIN_SCRAP` 8 scrap instead
  (`ExtrasSystem.rain_cheese`).
- **State:** `wheels[team]` (`CaptureSystem.Wheel`: `state` HOME / CARRIED / LOOSE, `carrier`,
  `pos`, `vel`, `loose_t`, `lock_id` / `lock_t`, `paws`, `helpers`, `pulse_t`, `shoved`),
  `stalemate_t`, `spotlight`. On a rat: `Rat.haul` (speed share while carrying a wheel; 0 = not
  carrying, multiplied in `Rat.move_speed`) and `Rat.haul_tired` (stalemate: stamina is zeroed
  every step, so no dash). A wheel carrier's dash costs `DASH_CARRY_COST` and bursts at
  `CTC_DASH` 0.5.
- **Rules (authority, `CaptureSystem.step`, called from `Match._tick` after the Menagerie):**
  `_touches` - an enemy within `CTC_GRAB_RADIUS` 1.6 of a HOME or LOOSE wheel takes it (`grab`: not
  during the Setup Phase, not while stunned / knocked / held / in a barrel / holding a rat; fx
  `wheel_grab`, toast "Blue took Red's wheel!"); its own team touching a LOOSE wheel snaps it home
  (`_return_home`, tally `returns`). `_step_carried` - the wheel rides 1.7 above the carrier;
  teammates within `CTC_HAUL_RADIUS` 3.5 (not stunned, held or in a barrel) are `helpers`;
  `paws` = 1 + helpers; `Rat.haul = haul_speed(paws)` from `CTC_HAUL` [0.45, 0.65, 0.80, 0.92];
  fx `wheel_pulse` every `CTC_PULSE` 2.5 s; scoring (`_score`): carrier `in_base(r, r.team)` with
  its own wheel HOME -> `scores` +1, tally `captures`, fx `wheel_capture`, the wheel back on its own
  pedestal, `_check_win`. Own wheel away: a team toast once each time the carrier reaches home (`_hinted`). Grabbed by gloves or climbing into
  a cannon drops it. `_step_loose` - point physics like loose cheese (gravity, springs with a
  sideways nudge, side springs, wall springs, conveyors, ice, water floats, one-block steps); lava,
  y < -4 or `CTC_RETURN_TIME` 20 s untouched -> home. Stalemate: both wheels away from home for
  `CTC_STALEMATE` 45 s -> `spotlight` true for the rest of the match, carriers `haul_tired`.
- **Knocked loose:** every hit that damages or bonks a rat calls `Match.knock_loose(r)`: one
  cheese out (`drop_carried`) plus `CaptureSystem.drop(r)` (2 s `CTC_DROP_LOCK` for that rat). That
  covers a bonk (`try_bonk`), mouse trap, Cheese Decoy stink, Paperweight, cannonball and its splash,
  wrecking ball, machine hits and TNT blast. The spill-everything cases call `capture.drop`
  directly: lava (the first bounce keeps cheese and wheel; the second touch's `drop_everything`
  spills both), `drop_everything` (respawn, falls), rat removal, the cat paw (`cat_attack.gd`) and
  an admin team switch. The Impulse Grenade is a shove, not a hit: carriers keep their cheese, but
  an enemy grenade adds a knock to a wheel carrier's counter (`CaptureSystem.impulse_knock`; the
  Menagerie's `Rat.mm_hits`, shown on the ID card as "Knocks n/4"): `CTC_KNOCKS_DROP` 4 inside
  `CTC_KNOCK_WINDOW` 10 s shake the wheel loose. New hazards that hurt rats should call
  `knock_loose`.
- **Heavy Shove:** `Match.drop_cheese` (G / hold L3) calls `capture.shove(r, look)` first when the
  rat carries a wheel: speed `CTC_SHOVE_SPEED` 5.5 + lift `CTC_SHOVE_LIFT` 3.0, ground friction
  `CTC_ROLL_FRICTION` 6 -> about 5.5 blocks; the shover is locked out `CTC_SHOVE_LOCK` 0.8 s, so a
  teammate it rolls into catches it. On a replica the same call goes over the wire as the existing
  `drop_cheese` action.
- **Refusals:** teleporters ("PAPER JAM! No Giant Cheese Wheels in the printer!", `_tele_check`), and the
  crumb trail drops crumbs behind a wheel carrier.
- **Wire (`Net.PROTOCOL` 18; 19 on `a1-sauce`):** snapshot key `cw` = `CaptureSystem.snapshot()` (per wheel `[team,
  state, carrier, x, y, z, paws, helpers, loose_t]`, then `[stalemate_t, spotlight]`), read by
  `NetClient.on_snap` -> `CaptureSystem.apply` (which also sets `haul` on other rats for the look).
  Private packet `hl` = `[haul, haul_tired]` so the carrier's own game moves at the haul speed.
  Effects and toasts use the normal event stream. Stats `captures` / `returns` are in
  `Match.STATS` (so `stats_packed` grew by two).
- **Look:** `CaptureView` (made by `MatchView._ready` when `m.capture.on`): kraft drum pedestals
  with a team-colour top, the wheel (cheese cylinder on its edge, wax rind band and ribbon in team
  colour, a bow), a `x2 PAWS` `Label3D` badge, helper lines (`ImmediateMesh`), a confetti trail
  while it is away, the pulse ring (no-depth billboard, from fx `wheel_pulse`) and the stalemate
  spotlight (additive beam + no-depth "RED WHEEL" label, which also shows the PAWS count).
  `MatchView._on_fx`: `wheel_grab` (the `toot` paper horn), `wheel_drop`, `wheel_shove`,
  `wheel_return`, `wheel_capture` (`team_victory_fanfare`, firework), `stalemate` (soft alarm).
  Shots: `tests/dev/capture_shot.tscn`.
- **UI:** Game Setup has a fourth mode button (`MainMenu._ctc_goal`, saved as `ctc_goal`; the mode
  description sits under the buttons); the HUD's intro toast, `Hud.capture_line()` (the line under
  the scoreboard: "Our wheel: home - Their wheel: x2 PAWS", `STALEMATE`), a "You've got the wheel!"
  cue; the results screen shows Wheels captured / Wheels returned (`Match.CAPTURE_ONLY`) and hides
  cheese banked / mined / stolen (`NOT_IN_CAPTURE`).
- **Bots** (`BotBrain._capture_retarget`, roles from `_capture_role`: about a third of each team's
  bots on Defense when there are three or more): carrier -> `_head_home()`; our wheel taken ->
  Defense (and anyone near, or everyone once our own carrier is home waiting) chases the thief
  (`mode = "chase"`, `_chase_rat`); our wheel loose -> touch it home; a teammate carrying ->
  Escort: bonk any enemy within `BOT_CTC_INTERCEPT` 9 of the carrier, else stay just behind it
  (inside the Team Haul radius); otherwise Offense goes for the enemy wheel (bonking a guard near
  their pedestal first) and Defense stands by our pedestal. Bots-only games are defensive: about
  one capture every 5-8 simulated minutes on the default map.
- **Tests:** `ctc_setup`, `ctc_grab_and_team_haul`, `ctc_setup_phase_blocks_grab`,
  `ctc_heavy_shove`, `ctc_drop_and_return`, `ctc_scoring`, `ctc_stalemate`, `ctc_net_sync`,
  `ctc_bots_play`.

### 2.11b Transport gizmos (`scripts/match/rube.gd`, `RubeSystem`; `rube_view.gd`, `RubeView`)

Desk Fan, Scissor Grabber, Sticky Hand (`printer`; `RubeSystem.KINDS`). All three are block-id
gadgets (`Blocks.FAN_XP..FAN_UP`, `GRAB_XP..GRAB_ZN`, `HAND_XP..HAND_ZN`; `Blocks.rube_kind`,
`rube_dir`, `rube_block`), solid, not opaque, dropped as `item:<id>`.

- **Facing:** `RubeSystem.facing(kind, aim, edge, look)` - a wall face gives its normal; a fan aimed
  within `UP_ZONE` (0.22) of the middle of a floor square gives `Vector3.UP`; otherwise the bright
  edge of the aimed square (as for conveyors), else the look direction snapped to an axis.
  `Match.try_use_equipped` passes it to `try_place_gadget`.
- **Registry:** `m.rube` keeps `fans`, `grabbers`, `hands` (cell -> `Arm`) from `world.block_changed`
  and `rescan()` (called by `index_world()` and by `NetClient` after a snapshot).
- **Fan streams:** `winds` is one Array of `[origin, dir, reach, cell]`, refilled IN PLACE every
  0.25 s (`_measure`, `reach_from`: open cells up to `FAN_LEN`) and shared with every `Rat`
  (`rat.winds`, set in `spawn_rat`), so rat motion reads it with no lookup. `stream_at(ws, p)` -
  the nearest fan whose tube (`FAN_RADIUS`) holds `p` - is the one answer for rats and pickups.
- **Pickups:** `Match._step_pickups` calls `rube.blow(p, dt)` in place of gravity while a pickup is
  in a stream (velocity eased to `dir * FAN_CARRY` minus the sideways offset x `FAN_CENTER`);
  a pickup held by an arm has `p.rig = true` and is skipped entirely.
- **Rats and machines:** `Rat._step_motion` (machines are Rats) uses the same `RubeSystem.carry_at`
  a pickup does: anything not steering is eased to the stream's velocity (along it at `FAN_CARRY`,
  drawn to its middle line, no gravity) with no ground friction, and leaves its end `flung`. A rat
  that is steering is only pushed along the stream (no centring), so a player can always walk out
  sideways; jumping lets go for `FAN_JUMP_OUT`. A glider is pushed up to `FAN_GLIDE_MAX`, and an
  open Paper Airplane in an upward stream rises to `FAN_GLIDE_LIFT`. `AntiCheat.check_move` treats a
  rat in any stream as supported.
- **Arms:** `_step_grabber` / `_step_hand` run on the authority only: phases, `_hold` moves the
  pickup, `drop_point` (rear cell; else rear + up; else on top of the gizmo). The hand's rat yank
  is two server kicks (`net_dirty`): a pop up sized to clear the spool, then `-dir * HAND_YANK_OVER`.
- **Scoring:** `_touched(p, cell)` = Moon Cheese idle timer back to `MOON_IDLE` + `CheeseExpress.touch`
  (unique per gizmo cell), at every catch, drop, flick and on entering a fan's stream.
- **View:** `RubeView` (child of `MatchView`, `view.rube`) - one MultiMesh of paper boxes
  (`MAX_BOXES`) and one `ImmediateMesh`; `on_fx` plays `HOOKS[kind]` and starts arm animations;
  `static aim_preview` is set by `PlayerController._update_tool_visuals`. `speed` (dev shots) scales
  its clock. Static models: `GizmoModels._fan`, `_fan_up`, `_grabber`, `_hand` (`_turned` turns a
  +X model to any facing).
- **Office Extras** (`a2-sauce`, 2026-12-13): `OfficeEvents` (`m.office`, stepped with the cats,
  glided on clients) runs the `blizzard` and `dog_sniff` Extras. `Blocks.PAPER_SNOW` (the last id,
  1 hit, no drop) is laid by `lay_snow()` via `snow_cell(x, z)`; `Match._break` calls
  `office.paperclip(rat, cell)`. The sniff is a phase machine (`WARN`/`INHALE`/`SETTLE`), tugs every
  `SNIFF_TUG_EVERY` with `net_dirty` (so players get kicks, which the anti-cheat accepts), snapshot
  `ds`. `OfficeEventsView` draws the nose, its shadow and the blizzard strips (one particle node).
  Tests `paper_blizzard`, `dog_sniff`.
- **Vault Alarm Bell and Vault Save** (`a2-sauce`, 2026-12-13): `Match.bell_pos(team)` (base corner,
  mirrored), `bells_on()`, `bell_in_reach()`, `intruders()`, `ring_bell(rat)` (forwarded as act
  `ring_bell`), `bell_cd[2]` (snapshot `bl`), `Rat.turf_t` (snapshot `tf`, in the speed `maxf` with
  relay/catch). The bell is a view only (`BellView`): no block, so nothing can dig it. The Vault Save
  is a branch in `try_bonk` (`raid_t > 0` and `in_base(target, rat.team)`), fx `vault_save` gives the
  saver `SAVE_HITSTOP`. PlayerController rings the bell when no rat target is chosen and it is in
  front. Tests `vault_bell`, `vault_save`.
- **Base Defense Bonk Eviction** (`a1-sauce`, 2026-12-19): `Rat.evict_hits` (snapshot `ev`,
  protocol 38), `evict_away`, `evict_t`. `Match.try_bonk` asks `evictable(target, rat.team)` before
  the knockback and calls `_eviction_bonk(rat, target, had_loot)`; `_check_eviction(r, dt)` (each
  server tick, beside `_check_raid`) runs the daze (it keeps `stun` up, which is what plays the
  `down` card), then `respawn(r)` with a `respawn` poof at both ends, and forgets a count
  `EVICT_RESET` s after the rat leaves the base. Tunables `Config.EVICT_BONKS / EVICT_RESET /
  EVICT_DAZE`. View: `RatSprite._pips` (one depth-tested `Sprite3D`, textures from
  `RatSprite.pip_texture(n)`, built once and shared), fx `evicted`. The intruder's HUD uses the Menagerie's knock marks: `Hud._knock_row` is now built
  in every match mode (hidden by alpha, so the card keeps its size) and `Hud.knock_marks()` picks
  the count (machine hits, a wheel carrier's knocks, else `evict_hits`).
  Test `base_eviction`.
- **Binder-Clip Catapult** (`a1-sauce`, 2026-12-13): `Blocks.CLIP_XP..CLIP_ZN`, kind `catapult`,
  kept in `m.rube.catapults`. `_step_catapult` phases "" -> `hold` (`CLIP_HOLD` 1.2 s; the held
  thing sits at `clip_seat(cell)`: a pickup with `rig`, a rat with `clip_t` / `clip_at`, a Mobile
  TNT `Stick.clip`, a machine with `Arm.auto`) -> `_clip_fire` (velocity `clip_launch(dir)` = up
  `CLIP_UP` 21, out `CLIP_OUT` 9, x `SUPER_SPRING` under Super Springs) -> `settle` (`CLIP_RESET`
  0.8 s). A held rat presses Jump: `Match.clip_off` (an act on clients; the server ignores its
  movement input while `clip_t > 0`). Fx `clip_catch`, `clip_snap`, `clip_free` drive
  `RubeView._catapult` (wire handles from `clip_angle`: pull back, flip, a 35 ms hold, a damped
  swing) plus confetti and rumble. The thrown player's camera holds still for `CLIP_HITSTOP`
  (`PlayerController._hitstop`, on their own `clip_snap`). What it holds squashes as it winds up:
  `RubeView.clip_squeeze(pos)` for loose cheese in `MatchView`, `rat.clip_t` in `RatSprite._paper`.
  `RubeView` draws the builder's team colour as a band of tape round the plinth (`TEAM_TAPE`; a
  nobody's catapult has none); clients learn each catapult's team from snapshot key `cq`
  (`Match.catapult_teams_packed` / `_apply`, once a second). Model `GizmoModels._catapult`. Tested
  by `binder_clip_catapult`, `catapult_juice`.
- **Paper-Towel Elbow, Pinwheel, Long Sticky Hand** (`a2-sauce`, 2026-12-15; `Net.PROTOCOL` 30 for
  the 9 new block ids). The Elbow (`Blocks.ELBOW_XP..ELBOW_ZN`, `elbow_dir`) and the Pinwheel
  (`Blocks.PINWHEEL`) are thin floor strips like a conveyor: `Blocks.is_strip` (conveyor, elbow,
  pinwheel) is what `VoxelWorld.is_belt` / `solid_point` / both raycasts and `Rat.blocked_at` use,
  so they fit a 1-tall tunnel; `Match.STRIPS` can't be laid on another strip and the two new ones
  need a floor. Loose cheese on them goes through `Match._strip_turn` instead of grip: at the
  square's middle an Elbow sets its velocity to `elbow_dir * max(speed, CONVEYOR_SPEED)` (centred
  in the mouth, fx `elbow_turn`); a Pinwheel (since 2026-12-17: four ids, `PINWHEEL` facing +X and
  `PINWHEEL_XN..PINWHEEL_ZN`; `Blocks.is_pinwheel`, `pinwheel_dir`, `pinwheel_way(id, right)`,
  `pinwheel_block`; `Net.PROTOCOL` 34) is a belt across its facing: `Match._pinwheel_carry` picks a
  side once per visit (`Pickup.wheel` / `wheel_dir`), alternating with `VoxelWorld.wheel_flip[cell]`
  (fx `pinwheel_spin`), and brings the cheese to `CONVEYOR_SPEED` that way. Both are
  Express touches. Rats: `Rat` adds `elbow_dir * CONVEYOR_SPEED` to a rat standing on an Elbow
  (anti-cheat allows it like a belt), and `Rat._wheel_way` does the same for a Pinwheel, one side per
  visit (`wheel_cell` / `wheel_dir`; machines share it; a chalk-path ghost never uses up a turn; a
  client's own rat uses its local copy of `wheel_flip`). The Long Sticky Hand
  (`Blocks.LHAND_XP..LHAND_ZN`, kind `longhand`, `m.rube.longhands`) is an Arm:
  `RubeSystem._step_long` (cheese only) takes the nearest cheese within `LONG_HAND_REACH` (5) that
  `long_target_ok` allows (a `clear_line` of 0.25 steps, not its own front lane), whips
  (`LONG_HAND_WHIP`), then reels cheese along an arc `LONG_LIFT` high to `long_put_point` and
  lets it go at `dir * LONG_HAND_PUT + up * LONG_HAND_PUT_UP`. One cheese rests `LONG_HAND_TARGET_CD`. Fx `long_whip` /
  `long_reel` / `long_put`; `RubeView._long_hand` draws the band, `RubeView._pinwheel` the four
  turning blades (`rube.pinwheels`). Models `GizmoModels._elbow`, `_pinwheel`, `_long_hand`; paths
  in `GizmoArcs.path_for`. Tests `paper_towel_elbow`, `pinwheel_splits`, `long_sticky_hand`.
- **Wire:** blocks + events only; `Net.PROTOCOL` 22 (13 new block ids; 23 on `printer` now the Zip-Line's anchor block and `zp` snapshot key are in too; 24 on `printer2` for the Best Delivery `bd` key).
- Tests `desk_fan`, `scissor_grabber`, `sticky_hand`, `rube_sync`; rig `tests/dev/rube_shot.tscn`.

### 2.11c Gizmo paths: rainbow chalk (`scripts/match/gizmo_arcs.gd`, `GizmoArcs`; `gizmo_arc_view.gd`, `GizmoArcView`)

Where a gizmo that moves things sends a rat, a mob or a cheese, drawn as rainbow chalk (red at the
gizmo, violet where it lands).
- **Prediction (`GizmoArcs`, static, read-only):** a rat's path is a hidden ghost `Rat`
  (`GHOST_ID`, never in the tree, freed after) run through the real `Rat.step` at the match tick,
  holding the way it was thrown, until it lands, meets a second launcher, stops, drowns, hits
  lava or leaves the map (`MAX_TIME` 4 s). So the chalk can't drift from the real physics: test
  `gizmo_arcs_match_physics` lands a real rat and a real cheese within 0.75 block of it. Per
  block: Spring (column to the top of the bounce), Angle Spring (arc + a cheese dot when loose
  cheese lands over `CHEESE_GAP` from the rat), Wall Spring (one shove per open side), belt line
  (along `Match.belt_line`, then off the end), Desk Fan (its stream to `RubeSystem.reach_from`),
  Grabber / Sticky Hand (a curve from the zone to the drop), cannon (`cannon_path`, the real
  `SiegeSystem` muzzle and launch), printers (`tele_paths`, own team only). `preview()` writes
  the would-be block into `world.data` for one call (no signal, no remesh) and puts the byte back.
- **View (`GizmoArcView`, child of `MatchView`, `view.arcs`):** two meshes, depth-tested,
  `rainbow_chalk.gdshader` (unshaded, the hue from UV2.x drifting at 0.1 Hz, still on Potato:
  `Graphics.trails()`). The paths are **chalk stripes like the Menagerie's routes** (`ChalkView`,
  same grain and rounded stroke ends): `_ribbon` lays `DASH` 0.5 dashes with `GAP` 0.3 between,
  each two crossed strips, a little askew and of its own width. The wobble comes from the dash's
  number (`wobble`), never a random source, so a rebuilt path draws the same strokes (no
  shimmer). UV is per stroke, UV2.x where the stroke sits on the path (2 = the cheese dot's own
  colour), UV2.y a number per stroke. Printer links use the same dashes. The pinned ghost keeps
  its gold and blue bands. `static preview` is set every frame by
  `PlayerController._preview_path` (the gizmo in hand, placed exactly as `try_use_equipped`
  would; bright, `WIDE`). With Config `gizmo_paths` on: an index of every mover block
  (`rescan` by `PackedByteArray.find`, kept current by `world.block_changed`; one entry per belt
  LINE), the `MAX_PATHS` nearest within `RANGE`, one new path worked out a frame (`PER_FRAME`;
  about 1-2 ms each in a debug build), a path redone when a block changes in its grown box,
  cannons redone only when their aim or the world changed (one per `CANNON_EVERY`). Nothing goes
  over the network: each game draws from its own world.
- **Toggle:** action `gizmo_paths` (R); on a controller hold View for `Hud.BACK_HOLD` (0.4 s; a
  tap still opens the Workshop on release); Settings > Show gizmo paths. `Hud.toggle_gizmo_paths`
  flips and saves Config and shows the hand note "Gizmo paths: on / off".
- **Hover ghost (2026-12-18, `a1-sauce`):** with any gizmo that is built as a block in hand, the
  aim shows that gizmo's own model, see-through, in the cell a right click would fill and turned
  the way it would face, so swinging the crosshair round the edges of a block turns it.
  `PlayerController._hover_ghost` (every frame, client-side only) takes
  `_place_candidate(true, false)` (the same rules as `Match.try_use_equipped`: inside your own
  gate, on top of a ladder stack, a fan blowing up from the middle of a floor square) and sets
  `GizmoArcView.hover = {cell, block, ok, lift}`; `ok` is `Match.can_place_at` plus "a grabber
  or sticky hand would catch nothing here", and a ghost that is not ok is tinted red
  (`HOVER_BAD`). `GizmoArcView._draw_hover` shows one reused mesh (`ghost_mesh`, the same cache
  as the pinned ghost, `pin_material` at `Config.GHOST_HOVER_ALPHA`; depth-tested; rebuilt only
  when the cell, block or ok changes). `ghost_mesh` now draws a conveyor as its thin belt with an
  ink arrow the way it runs and a ladder as rails and rungs. The three sentries are squared-off
  box copies of `MenagerieView._sentry_model` (`_sentry_boxes`: tripod, post and the tape
  dispenser, glue bottle or stapler head); a pitfall is its turf lid and team pip. A siege
  machine is two meshes from `MachineModels`, in your team's colour: the part that stays put
  (`ghost_mesh`: cannon deck, crane base, dozer tracks) and the part that turns
  (`ghost_top` about `machine_pivot`: turret and barrel, jib, dozer body and blade), which
  `_hover_top` turns to `hover.yaw` every frame: your view, or the nearest grid side for a
  bulldozer, exactly as `SiegeSystem` faces a new machine. Full blocks (gates, team blocks,
  decoys, paperweights) still show as a block. This replaced the big see-through
  catch-zone box and the fan's tube that `RubeView._preview` drew (its stream chevrons and the
  grabber's red drop tile stay). Thrown, set-down and strung items (TNT sticks, jam, Wind-up
  Decoy, Clothesline, tape, printers) have no hover ghost. Test `hover_ghost`.
- **Pinned ghost previews:** with a mover gizmo in hand (`GizmoArcs.has_preview`: spring, angle
  spring, wall spring, conveyor, fan, grabber, sticky hand, catapult) left click / RT pins a
  see-through ghost instead of digging (`PlayerController.pin`, client-side only:
  `{gadget, cell, facing, block, incoming}`). It is placed as `_place_candidate()` (the same rule
  as `try_use_equipped`), or snaps onto the nearest landing tile of a placed gizmo within
  `Config.GHOST_SNAP` (`GizmoArcs.snap_to_landing` / `landings`), facing the way things arrive.
  It stays put while you walk round it; C / Y turns it a quarter (`turn_pin`; not for springs and
  wall springs); left click on it, on the sky, another pocket, its cell filling or walking past
  `GHOST_KEEP` lets it go (`_check_pin`). An enemy rat or machine in bonk range still gets bonked
  (`_foe_ahead`). Right click / LT builds it through `Match.try_place_pinned(rat, cell, facing)`
  (net act `try_place_pinned`, `Net.PROTOCOL` 29): the normal `try_place_gadget` rules with reach
  `GHOST_PIN_REACH` (10 blocks) instead of 6. The view draws it with `pin_material` (unshaded,
  vertex colour, depth-tested, warmed in `_warm_shaders`): the gizmo's own `GizmoModels` boxes
  (`ghost_mesh`, cached per id) at 45% alpha, the rat path blue, the cheese path gold with `>`
  chevrons (`GizmoArcs.ghost_cheese_preview` / `cheese_line`), a gold 1 x 1 square and plumb line
  where the cheese lands, and one pooled ghost-cheese ball that runs the loop (in along the
  snapped path or a short drop, onto the gizmo, out) every `GHOST_LOOP` (1.5 s), fading at the
  ends, while the ghost gizmo squashes and pops as it arrives. Test `ghost_pin`.
- **Building aids (2026-12-21, `a3-sauce`):** `gizmo_why(candidate)` is the one answer for the red
  hover ghost and the context card (`place_hint`): `Match.can_place_at` plus the floor / ceiling /
  drop-tile rules of `try_place_gadget`. `GizmoArcView.building` (set each frame while `pin_hand()`)
  makes `showing()` true, so the placed paths draw as if `gizmo_paths` were on, for `BUILD_LINGER` s
  after. `GizmoArcs.chain(m, cell, block, team)` follows the cheese from the gizmo in hand through up
  to `CHAIN_HOPS` more (`_chain_run`: a belt line rolls on by `coast_len`, off an edge it falls;
  `_gizmo_under`: a mover in or under its resting cell, or an arm whose `zone_box` holds it) and
  reports `home` via `home_of` (base zones). The hover preview works it out `CHAIN_WAIT` s after the
  aim rests (`_chain_live`, `chain_runs`); the pinned ghost at once, and its ghost cheese loop runs the
  chain (`_pin_secs`: longer in step with the run). `GizmoArcView.chain_home` feeds the card. With a moving gizmo in
  hand, `aims_gizmo()` (a `Blocks.tapeable` block at the aim) makes left click dig instead of pin.
  Hold place with a Conveyor: `hold_repeat_kind` "belt" -> `_lay_belt` every
  `Config.HOLD_BELT_EVERY`, skipping cells in `_laid`; `_lay_dir` keeps the first belt's way for the
  whole hold (the floor's bright edge is forced to it while held). `Match.can_place_at` protects a
  base's ring for everything but strips (`in_any_base` margin 0 for `Blocks.is_strip`). Every rat
  carries the Tinker Wrench (`Match.spawn_rat`; kept by `drop_everything`; Bonk stays the Tools
  pocket's first item outside the Menagerie): `try_use_equipped` with `gentle` (right click) on a
  block that `Match.gizmo_way` gives a direction turns it (`turn_gizmo`: `turned_block`, a quarter
  clockwise from above, a fan blowing up tips to +X; own team's or nobody's; keeps `placed_team`,
  `gizmo_team`, `gizmo_owner`, tape, Abandoned mark and jam across the `set_block`). Client:
  `wrench_turns()`, `place_hint`, `trigger_verbs`. No new act: it rides `try_use_equipped`. Test
  `building_ease`.
- A cannon you are aiming keeps its own dots (`ContraptionView`, `SiegeSystem.predict`); the
  chalk only marks placed cannons. Highways, ladders and zip-lines draw nothing (a highway only
  speeds a running rat; a clothesline is its own line).
- Tests `gizmo_arcs_match_physics`, `gizmo_paths_toggle` (FAST); rig `tests/dev/arc_shot.tscn`.

### 2.11c2 Reinforcing Tape, Abandoned Gizmos and the class balance pass (2026-12-13)

- **Reinforcing Tape** (gadget `tape`, 4 for 4 scrap, Gizmos pocket). `Match.apply_tape(rat, cell)`
  (from `try_use_equipped`) checks reach, `Blocks.tapeable(id)` via `tape_team(cell)` (-2 not a
  gizmo, -1 nobody's, else the team: `gizmo_team`, `tele_team`, the zip-line owner), refuses an
  enemy's or an already-taped gizmo, sets `Match.reinforced[cell] = team`, clears its cracks, claims a
  neutral gizmo, and emits `tape_apply`. `Match.hits_for` multiplies the hits by `TAPE_ENEMY_MULT`
  (2: a team's gizmo is 12 for an enemy, so 24) and, for `rat == null` (blasts, machines), makes them
  `max(GIZMO_TAPED_BLAST, hits x TAPE_BLAST_MULT)`; the owner's team is unchanged (see 2.11c3). `_on_block_changed` drops the entry. `BotPath.diggable` and `BotBrain._dig`
  go round taped cells. Snapshot key `rf` (`reinforced_packed` / `reinforced_apply`, which bumps
  `reinforced_ver` only on a real change). View: `TapeView` (`scripts/match/tape_view.gd`, child of
  `MatchView` as `view.tape`): one MultiMesh of `TapeView.PER` (8) paper boxes per gizmo, rebuilt
  only when `reinforced_ver` changes or a strip is still slapping down (a thin conveyor gets a low
  band round its rails and four corner tabs instead, `_belt_strips`); `tape_apply` plays a tear
  (`belt_snap` 0.55), a dust puff and a 0.18 s squash. Test `reinforcing_tape`.
- **Abandoned Gizmos** (Modifier `abandoned_gizmos`; `AbandonedGizmos`, `scripts/match/abandoned.gd`).
  `Match.setup` calls `_place_abandoned(seed)` after `moon.prepare()` when `abandoned_on()` (race or
  scrap; not free, lobby, Capture the Cheese or Menagerie). `AbandonedGizmos.plan(world, seed, pads)`
  picks 2-4 `RECIPES` on team 0's half (x <= `X_MAX`), mostly pointed home. Each recipe lists the
  `parts` left standing and the `fill` that finishes it (`pieces(r, line, dir, finished)`); an
  Angle Spring or catapult at the end is sunk into the ground, top flush, so the belt runs the cheese
  onto it (a belt into the side of a full block just stops). `abandoned_lines_work` runs a cheese
  down every recipe both ways: finished it goes all the way on an Express run, as left it stops at
  the gap. `_fit` keeps every cell
  and its mirror on plain ground (`ground_ok`) with walkable ground both sides, away from bases
  (`BASE_CLEAR`), liquids and drop pads (`PAD_CLEAR`); `mirror()` turns each line onto the other
  half. The blocks are placed with no `gizmo_team` (nobody's: an Express run through them has
  `express_team` -1, so no hijack). `Match.abandoned` (cell -> true), `abandoned_gaps`,
  `abandoned_lines`; snapshot key `ab` once a second (with the names). `TapeView` draws them in
  weathered kraft; taping one claims it and drops it from `abandoned`; bots go round them. Test
  `abandoned_gizmos`.
- **Classes:** Scout Midair Catch (`Rat.catch_t`; `SCOUT_CATCH_TIME` / `_SPEED` / `_STAMINA`; set
  where a pickup is collected while airborne; private-snapshot key `cb`), Builder Patch fills with
  stone, Saboteur `discount` (`tnt` 5, `impulse` 5, `trap` 3; `TNT Madness` quarters the discounted
  price) and ability 2 `free_tnt` (`SABOTEUR_TNT_CD` 13 s, `SABOTEUR_TNT_STAMINA` 20; throws through
  `m.dynamite.spawn` along the look, under the airborne cap). `Match.use_ability` takes the look
  vector. Tests `scout_midair_catch`, `saboteur_prices_and_free_tnt`.

### 2.11c3 Gizmo durability, enemy-break refund, siege bonus and the Grape Jam Jar (2026-12-17)

- **Durability** lives in `Match.hits_for(rat, cell, id)`. For a team's gizmo (`tape_team(cell) >= 0`,
  i.e. `Blocks.tapeable` and owned): an enemy rat needs `GIZMO_HITS_ENEMY` (12), `x TAPE_ENEMY_MULT`
  (24) taped; its own team the block's `HITS` (or `TRAP_HITS_OWN` for a Wall Spring / pad); a blast or
  machine (`rat == null`) the block's `HITS` bare, `GIZMO_TAPED_BLAST` (8) taped. Fragile World skips
  the rule. A Wall Spring and a teleporter pad are 12 for enemies now (they were `TRAP_HITS_ENEMY`, 15).
- **Refund**: `Match.damage_block` asks `_refund_due(rat, cell, id)` before `_break` (breaking forgets
  the owner). It pays `gizmo_price(id)` (`ClassDefs` cost / qty, at least 1) `x GIZMO_REFUND` to
  `gizmo_builder(cell)` (`gizmo_owner[cell]`, set where `gizmo_team` is; the zip line's or pad's owner)
  when the breaker's team is not the gizmo's. A blast's team is `Match.hit_team`, set inside `blast()`
  from `by` (-1: nobody, a machine). Emits fx `refund` (data: the builder's id; `MatchView` plays
  `kaching` for that player only) and `tell`s the builder. Off when `unlimited()` or in the lobby.
- **Siege bonus**: `Match.gizmo_hit(cell, power, vs_gizmo)` returns `vs_gizmo` for a team's gizmo.
  `SiegeSystem` uses it for the ball (`CANNON_GIZMO_HIT`, struck cell and splash), the crane
  (`CRANE_GIZMO_HIT`..`_MAX` by swing speed) and the blade (`DOZER_GIZMO_HIT`).
- **Grape Jam Jar** (gadget `jam`): a `DynamiteSystem.Stick` with `jam` (and `whiteout`, so it flies and
  bursts as a bottle); it bursts into `Match.jam_splash(pos, owner_id)`. Jam state is
  `VoxelWorld.jam` (cell -> match time it peels off; on a client just the set). **Everything that asks
  "is there a gizmo here to move me" reads `world.live(cell)` / `live_at(pos)`**, which answers plain
  stone for a jammed cell: `Rat._move`, `_wall_springs`, `_onto_spring`, the belt push, the pickup loop
  in `Match`, `_pickup_wall_springs`, `_belt_magnet`, `DynamiteSystem`. `RubeSystem.step` skips jammed
  arms, `_measure` skips jammed fans, `RubeSystem.jammed(cell)` drops what an arm held;
  `ZiplineSystem.jammed(line)` stops new riders; `_tele_check` refuses. New gizmo code must do the same.
  `Match._step_jam` expires it, `wipe_jam` (from `try_dig`, own team) clears it, `_on_block_changed`
  drops it. `Rat.jam_t` is sticky paws (`move_speed`); `MenagerieSystem.jam_splash` resets a breacher's
  `stuck_t`. The alert (`_jam_alert`): a `Pings` pin of kind `jam` (owner -1), a team toast and the
  team-only fx `jam_alert` (`NetServer.TEAM_FX`), once per `JAM_PING_AREA` every `JAM_PING_GAP`.
  Wire (`Net.PROTOCOL` 33): slow list `jm` (`jam_packed` / `jam_apply`), rat key `jp` (`jam_t`), a
  ninth stick field. View: `TapeView` draws the jelly (`PER_JAM` boxes per gizmo, same MultiMesh, no
  new material) and the pawprints; `MatchView` handles `jam_splat`, `jam_wipe`, `jam_peel`.
- Tunables: `GIZMO_HITS_ENEMY`, `GIZMO_TAPED_BLAST`, `TAPE_ENEMY_MULT` (now 2), `GIZMO_REFUND`,
  `CANNON_GIZMO_HIT`, `CRANE_GIZMO_HIT`, `CRANE_GIZMO_HIT_MAX`, `DOZER_GIZMO_HIT`, `JAM_RADIUS`,
  `JAM_TIME`, `JAM_PAWS_TIME`, `JAM_PAWS_SPEED`, `JAM_BREACH_PAUSE`, `JAM_PING`, `JAM_PING_GAP`,
  `JAM_PING_AREA`. Tests `gizmo_durability_and_refund`, `siege_vs_gizmos`, `grape_jam_jar`.

### 2.11c4 Rulez: one rule set for a match (`scripts/match/rulez.gd`, `Rulez`; `scripts/ui/rulez_panel.gd`, `RulezPanel`)

`a3-sauce`, 2026-12-17. Replaces the Extras and Modifiers drop-downs, the two cheese ticks and the
starting-scrap slider. Player rules in `docs/GAME_DESIGN.md` "Rulez".

- **Data.** `Rulez.DEFS` is the list of rules: `id`, `tab` (`gizmos`, `movement`, `world`, `extras`),
  `name`, `kind` (`bool`, `choice` with `opts`, `range`: a slider whose `[lowest, highest, step]` is
  `Config.RULEZ_RANGE[id]`, read with `Rulez.span(id)`; optional `unit` and `zero` word it,
  `Rulez.number_text`), `def`, `blurb`, and `"when": "start"` on rules that only count when a match
  starts (`Rulez.start_only()`). `Config.RULEZ_VERSION` is 2: first-version presets (fixed levels by
  name) load through `Rulez.MIGRATE`. Numbers are compared with `Rulez.eq` (3 is 3.0).
  `Rulez.defaults()` is the full dictionary; `clean(v)` turns anything (a file, the wire, null) into a
  full, valid one (unknown ids dropped, bad values back to the default, JSON floats to ints, and some
  cheese always on); `overrides(r)` is the delta; `is_modified(r)`; `summary(r)` / `changes(r)` are
  the readable lists; `badge(r, customs)` is the preset's name or `MODIFIED`.
- **In a match.** `settings["rulez"]` holds overrides only. `Match.setup` builds `m.rulez` with
  `Rulez.from_settings(settings)` (old keys first, `rulez` on top) and derives `m.mutators` from it
  (`Rulez.mutators`), so every existing `m.has_mutator(id)` site keeps working. Free Build, the
  tutorial and the lobby use `Rulez.defaults()`. Helpers on `Match`: `gravity()`, `spring_scale()`,
  `knockback()`, `launch_power()`, `event_gap()`, `setup_time()`, `setup_scout_at()`, `moon_every()`,
  `free_gizmos()`, `match_cost(item, cost)` (called last by `price()`), `refund_price(id)`,
  `hits_for(...)` (terrain and gizmo durability), `start_scrap()`, `map_cheese()`, `free_gizmo_cap()`,
  `jam_time()`, `setup_scrap()`, `roulette_every()`. `apply_modifiers` gives each rat
  `gravity_scale`, `spring_scale`, `carry_scale` (0 = no slowdown, 1 = usual; `Rat.carry_share`),
  `jump_scale` (`Rat.jump_speed()`, never under a one-block hop: `Config.JUMP_MIN_HEIGHT`),
  `speed_scale` and `dig_scale`.
- **Changing them mid-match.** `Match.set_rulez(over)` (authority) applies everything but the
  start-only rules at once (`_use_rulez`: `m.rulez`, `m.mutators`, `apply_modifiers` on every rat,
  signal `rulez_applied` for views that build parts per rule, e.g. `OfficeEventsView`), stores the
  whole choice in `m.next_rulez` / `settings["next_rulez"]` and rewrites `settings["rulez"]` so a
  late joiner is built right. It is reached only through the admin action `"rulez"`
  (`AdminTools.set_rulez`, owner only, text = JSON overrides, at most `AdminTools.RULEZ_MAX`
  characters), which then emits `Match.rulez_changed(next overrides)`: `GameSession` passes it to
  `Main._set_pending_rulez` (the rematch uses it) and `DedicatedServer` keeps it in `_owner_rulez`
  for later rounds. Clients follow through the slow snapshot key `rl` = `[overrides now, next]`
  (`Match.apply_rulez`). `Match.rulez_live()` is false in Free Build, the tutorial and the lobby.
  So a rule must be read live (`m.rulez[id]` or a helper) where it acts, never copied at setup,
  unless it is marked `"when": "start"`.
- **Free Gizmos cap.** `Match.FREE_ITEMS` cost 0; `Match._free_cap(rat, cell)` keeps a per-rat list
  (`free_fifo`) of gizmos placed through the gadget-placement path and breaks the oldest past
  `Config.FREE_GIZMO_CAP` (fx `gizmo_pop`). Zip-lines and printers keep their own limits.
- **Jam modes.** `Match._jam(cell, mode)`, `_jam_spread(hit)`. Jelly Flip changes no block id:
  `world.flip` marks jammed cells that run reversed and `world.live(cell)` returns
  `Blocks.flipped(id)` for them (STONE for a plain jam). `jam_packed()` sends 4 ints per cell
  (x, y, z, flipped).
- **Online.** The welcome sends `m.settings` whole, so a client builds the same rules. In the lobby
  `settings["next_rulez"]` / `["next_mode"]` say what comes next (`Match.lobby_settings`); the owner
  changes them with the same admin action (pause menu > Rulez, `Hud.open_rulez`, which in the lobby
  ends in `Match.set_next_rulez`), and the slow snapshot key `rz` carries `[next_rulez, next_mode]`
  to everyone. `Net.PROTOCOL` 38 (36 came with the sliders and mid-match Rulez; 37 removed the Gate Shoes; 38 added the eviction count to the rat snapshot).
- **Presets.** `Rulez.OFFICIAL` (six, read-only). Custom ones: `save_preset` / `load_presets` /
  `delete_preset` on `user://rule_presets/<sanitize(name)>.json` (`to_json` / `from_json`:
  `{name, description, version, overrides}`). Last used: `Rulez.remember` / `remembered`
  (`Config` keys `rulez`, `rulez_saved`; the first time, the old `mutators` / `moon_cheese` /
  `map_cheese` keys are carried over).
- **Screen.** `RulezPanel` (a `UiKit.center_panel`, manila body, `UiKit.tab_button` tabs named
  `Tab_<id>`, rows named `Rule_<id>` with a child `Pick`; a slider row also has `Value`, `Less`
  and `More`; `live = true` tags start-only rows with a `NextMatch` chip). `Hud.open_rulez()` opens
  it for the owner in the lobby and mid-match (the admin panel's `AdminRulez` button,
  `AdminTools.can_set_rulez`). `MainMenu._rulez_row()` puts the
  `RulezButton`, `RulezBadge` and `RulezSummary` on the setup page; `MainMenu.open_rulez()`.
- **Tests:** `rulez_model`, `rulez_presets`, `rulez_free_gizmo_cap`, `rulez_jam_modes`,
  `rulez_physics_anticheat`, `rulez_sync`, `rulez_panel`, `rulez_wide_rules` (the slider-only rules
  and the movement checks at both ends of the physics sliders), `rulez_live_change` (owner only,
  what applies now and what waits, clients and late joiners); the smoke test opens the folder from the
  setup page.

### 2.11c4 Map gizmos: pre-built, neutral, anchors and levers (`scripts/match/map_gizmos.gd`, `MapGizmos`; `map_gizmo_view.gd`, `MapGizmoView`; 2026-12-20)

- **Records.** An arena records its pre-built gizmos in team 0's half with the `ArenaKit.mg_*`
  calls (`mg_block`, `mg_belt`, `mg_highway`, `mg_machine`, `mg_zip`, `mg_printer`, `mg_lever`), each
  with an owner (0, or `ArenaKit.NEUTRAL` = -1) and an optional group. `ArenaKit.restamp_gizmos()`
  puts them back after the caves are dug. `Arenas._build` stores `MapGizmos.both_halves(records)`
  under `"map_gizmos"`: `mirror()` turns cell, block facing (`Blocks.rotate180`) and yaw, swaps the
  owner (0 <-> 1, neutral stays), and suffixes the group with `~` unless it starts with `*` (a group
  shared by both halves, like a loop round the middle). Record ids are their index in that list.
- **Setup** (`Match`, server only, after `index_world` and the showroom zips): team blocks join
  `gizmo_team`; machines go through `SiegeSystem.add_fixed` with `neutral` and `bolted`; zips through
  `ZiplineSystem.add_fixed` (owner `MapGizmos.OWNER_BASE - id`); teleporter pairs register under a
  synthetic owner id (`OWNER_BASE - id`), with a style ("beaker" plays `beaker_pop`).
- **Step** (`Match._tick`, authority): every 0.25 s it checks each record against the world; a
  broken one gets an anchor (`anchors[id]` = `MAP_ANCHOR_RESPAWN` for neutral, -1 for a team's). A
  neutral anchor counts down and `_rebuild`s (fx `map_respawn`), retrying every `MAP_ANCHOR_RETRY` s
  when blocked. Levers cool down; scrambles count down.
- **Use** (`MapGizmos.use(rat, id)`; a client sends act `map_use`): the dig-button bonk
  (`PlayerController._swing`, after the vault bell) on a lever or an anchor within
  `MAP_ANCHOR_REACH`. An anchor: owning team only, `repair_cost` (= ceil(price x
  `MAP_ANCHOR_REPAIR`), at least 1), free with the wrench in hand or unlimited scrap. A lever: belt
  groups turn round (`Blocks.rotate180`, team ownership kept), teleporter groups are scrambled for
  `MAP_LEVER_SCRAMBLE` s (`Match._tele_check` refuses with "SCRAMBLED!"), then `MAP_LEVER_CD` rest.
  `MapGizmos.target()` feeds the context card ("Reverse the belt", "Rebuild (N scrap)").
- **Neutral machines** (`SiegeSystem`): `try_operate` / `try_climb_in` claim a neutral machine for
  the rat's team (fx `siege_claim`, a toast); `try_pickup` refuses a bolted one. `ContraptionView`
  paints team -1 in `MapGizmos.BRASS` and rebuilds a part's look when its team changes.
- **Wire** (`Net.PROTOCOL` 40 on `a3-sauce`; 39 on its own branch): slow key `mg` = `MapGizmos.snapshot()` (packed neutral cells, levers
  `[id, cell, what, flipped, cd]`, anchors `[id, own, left, cost, parts]`, styles, scrambled owners),
  `apply()` on the client; machine tuples carry `neutral` at index 14.
- **View** (`MapGizmoView`, child of `MatchView`): levers in one MultiMesh (plate, stick, knob; the
  stick tilts with `flipped`, wobbles while resting), hazard bands on neutral cells in another,
  pooled chalk-ghost anchors (`GizmoArcView.ghost_mesh`; no breathing on Potato). `HOOKS` routes
  its fx kinds to sounds. No shaders of its own.
- **Spotlight**: `Arenas.SPOTLIGHT` (two `[icon, label]` tags per arena), shown by
  `MainMenu._spotlight_box` beside the Map dropdown and on each dropdown item.
- Tests: `map_gizmo_anchors_and_levers` (FAST), `map_gizmo_arenas` (`BW_ARENA=id` for one),
  `gizmo_spotlight_tags` (FAST). Tunables: `Config.MAP_*`, in `docs/balance.csv` "Map gizmos".

### 2.11d Knowing what to do next (`scripts/ui/goal_hint.gd`, `GoalHint`)

- **"Next: ..." on the context card:** when the crosshair is on nothing, `Hud` asks
  `GoalHint.line(m, rat)` for the next useful thing in this mode (Cheese Race, Scrap Race, Capture
  the Cheese, Menagerie day / night, the Setup Phase) and what you carry. Drawn a little faded so
  it reads as a hint. Off with Quick Tips; none in Free Build, the lobby or the tutorial.
- **Where next:** the HUD marks the middle `MOON_SOON` 20 s before a Moon Cheese (`GoalHint.moon_spot`) and
  their vault when it's time to raid (`raid_now`: 2 behind, or they need one more trip). HUD only.
- **Ways to score:** `ScoreWays` lists them for the loading screen's note and How to Play > Goal,
  under the match's rules. `MainMenu.HELP` is one topic a paragraph, one short fact a line; `HelpView`
  draws the lines. Tests: `ways_to_score`, `help_is_short`, `shop_texts_are_short`, `where_next_markers`.
- **How long a match takes:** `Arenas.match_minutes` from `CHEESE_SECONDS` (each map timed with
  `tests/dev/pace_probe.tscn`; time it again after changing a map or the bots).
- **Use box:** a soft gold box (`PlayerController._use_box`) round anything the interact key
  works on (`PlayerController.usable`: your team's siege machines); the card's pill already names
  the key.
- **"What got you":** `Match.got_you(rat, what, tip)` sends the caught player a hand note naming
  it and how to avoid it (bonk, Snap Trap, Sticky Trap, Cheese Decoy, Paperweight, cat paw). At
  most one per `Config.GOT_YOU_GAP` seconds per rat; never to bots. Uses the existing personal
  note path (`Match.tell`), so nothing new goes over the network.
- **Hit direction:** a bonk or a machine's hit emits fx `hit_from` `[victim id, source]`; the
  victim's `Hud` tears the screen edge on that side (`Hud.hit_side`, 0 ahead, 1 right, 2 behind,
  3 left), fading smoothly over `HIT_TEAR_TIME` (0.6 s), no flash.
- Tests `goal_hint_lines`, `got_you_card`, `hit_direction_side` (FAST).

### 2.11e Juice: banking, digging, rumble, streaks

- **Drop-in placement** (`scripts/match/drop_in_view.gd`, `DropInView`, a child of `MatchView`):
  on fx `place`, `on_place(pos, id)` takes a pooled proxy mesh of the block or gizmo
  (`GizmoModels.boxes`, `PrinterModel` for teleporters, a cube in `Blocks.COLOR`), drops it
  through `DropInView.pose(t)` (lift, squash, settle; `Config.DROP_*`), THOCKs (`card_thock`) and
  puffs on landing. Cells set in the same frame within 9 blocks join one group (one merged mesh,
  one THOCK). Meanwhile `VoxelWorld.hold_remesh(cell, secs)` keeps those chunks from remeshing
  (capped at 400 ms after the first hold) so the real block appears as the proxy lands; the proxy
  waits on `chunk_waiting` before going back to the pool. Machines (`ContraptionView._drops`) and
  sentries (`MenagerieView._sentry_drop`) apply the same pose to their own root. Off with the
  **Reduced motion** setting (`Config` key `reduced_motion`, Settings): pieces appear in place,
  the THOCK still plays. Results: `"drop"`, `"still"`, `"machine"`, `""` (nothing placed, e.g. a
  cheese drop). Test `drop_in_placement`. Rig `tests/dev/diorama_shot.gd`.
- **Stepped VFX** (`scripts/core/stepped_time.gd`, `SteppedTime`): `snap(t)`, `now()` and
  `particles(p)` (sets `fixed_fps`) at `Config.VFX_STEP_FPS` 12 (0 = smooth). Used by the burst
  pool and smoke puffs (`MatchView`), the blizzard strips (`OfficeEventsView`), the printer scan
  and print-out (`TeleporterView._step_anims`, finish checks use real time) and the rat's fold
  and unfold (`RatSprite`). See `docs/STYLE_GUIDE.md` 4b for what must not be stepped.

- **Banking:** fx `deposit` throws `MatchView.BANK_CHIPS` cheese chips (2 on Potato) in an arc into
  the vault (`_bank_chips`, tweened, freed when they land), punches the banker's camera
  (`PlayerController`, 40 ms like a blast) and buzzes their pad. `Hud._on_score_changed` pops the
  scoring team's chip and floats a "+N" stamp off it (one pop, then a fade; no flashing).
  The chip's number rolls up to the new score (`Hud.roll_scores`, `shown_score`): a steady pace
  set at each change so any jump takes `Hud.ROLL_TIME` 0.45 s; it rolls down too (a raided vault).
  Test `score_roll`.
- **Digging:** each `hit` rings a little higher as the block gives way (cheese +45 % at the last
  hit, others +15 %); the `break` of a cheese block pops and the cheese hops into the digger's
  paws (`_cheese_hop`, only within reach of us).
- **Rumble:** `MatchView.rumble_for(kind, distance, mine)` is the one table of what buzzes the
  pad (bonk, hit on you, blast, impulse, landing, trap, squish, your bank, streak, freeing a
  cheese). `Inputs.rumble` checks the Vibration setting and that a pad is in use.
- **Delivery streak** (authority, `Match._count_streak`): `Config.STREAK_COUNT` banks inside
  `STREAK_WINDOW` seconds give `STREAK_SCRAP` spending scrap (never score), fx `streak`, a hand
  note, and ribbon counter `streaks`; then it counts afresh.
- Tests `bank_juice_fx`, `delivery_streak`, `rumble_events` (FAST).

### 2.11f Movement feel: coyote time, jump buffer, mantle

All three live in `Rat._step_motion` (`scripts/actors/rat.gd`), so players, bots and online
prediction share them; tunables are in `config.gd` next to `GOT_YOU_GAP`.

- **Camera feedback** (`scripts/actors/cam_feel.gd`, `CamFeel`; one per `PlayerController` as
  `ctl.feel`): `_on_fx` calls `feel.feel(kind, near)` with `near` from `CamFeel.falloff`. Rows are
  `Config.FEEL[kind] = [trauma, fov punch degrees]`; tuning is `SHAKE_DECAY` 1.6, `SHAKE_OFFSET`
  0.2 blocks, `SHAKE_ROLL`, `SHAKE_HZ` 11, `FOV_PUNCH_BACK` 9, `FOV_PUNCH_NEAR` 0.35. The camera
  adds `feel.offset()` / `roll()` after its own placing (not during hitstop) and sets
  `cam.fov = _fov + feel.fov_add()`. `Config` keys `camera_shake` (0..`SHAKE_MAX_SETTING` 1.5) and
  `reduced_motion` scale it; nothing reaches the rat, `Match` or the network. To give a new
  effect camera feedback: add a row to `Config.FEEL` and a line in `_on_fx_body`. Test: `cam_feel`.
- **Juice helpers** (`scripts/core/juice.gd`, `Juice`, looks only): `Juice.spring(x, v, target,
  hz, damping, dt)` is one step of a damped spring (cut into 1/60 s steps, so a long frame is
  safe); `RatSprite._paper` settles `_squash` with it (`Config.SQUASH_HZ` 4.5, `SQUASH_DAMPING`
  0.5; damping 1 with Reduced motion). `Juice.hitstop(seconds)` starts a hold and
  `Juice.frozen()` reads it: `PlayerController` calls it wherever it sets `_hitstop`, and
  `RatSprite._process` returns early while it holds, so the cards keep pose and place for the
  beat while the `Rat` nodes and every tick carry on. Lengths are `Config.HITSTOP[kind]` through
  `Juice.hitstop_for` (never over `HITSTOP_MAX` 0.06). A `spring` effect on your own rising rat
  is the `launch` row of `Config.FEEL`. Test: `juice_pass`.
- **Scrap pool** (`scripts/match/scrap_pool.gd`, `ScrapPool`, a child of `MatchView` as
  `scraps`): one `MultiMeshInstance3D` of 384 coloured quads (96 on Potato), three kinds
  (`CONFETTI`, `SCRAP`, `DUST`, rows in `ScrapPool.KINDS`), a ring of slots, one
  `multimesh.buffer` write a step, stepped by `SteppedTime`. `MatchView._scraps(kind, pos,
  colour, amount, power)` applies the 45-block range, `Graphics.fx_amount` and the `fx` switch.
  Warmed by `ScrapPool.warm()` in `GameSession.warm_extras`. To add debris to an effect: one
  `_scraps` line in `MatchView._on_fx`; make no node.
- **Press buffer:** a dig / bonk press sets `_dig_buf = Config.ACTION_BUFFER` (0.12 s), which
  counts as the button held, so a tap just before the swing is ready still lands.
- **Diorama blur** (`scripts/ui/diorama_blur.gd`, `DioramaBlur`, a `CanvasLayer` on layer 0 under
  the HUD's 1; `GameSession` adds it): the loading screen's shader with `Config.DIORAMA`'s gentler
  numbers. Drawn only when `Config` key `diorama_blur` is on and the Graphics level's
  `tilt_taps` is above 0 (Potato: 0).
- **Coyote time:** `_coyote` is reset to `Config.COYOTE_TIME` (0.1 s) every step on the floor and
  counts down in the air. A press while it lasts (falling, no double jump used) is a ground jump.
- **Jump buffer:** a press in the air that does nothing (no double jump left, no slam to start)
  sets `_jump_buf = Config.JUMP_BUFFER` (0.12 s); landing while it lasts jumps at once.
- **Mantle:** `_mantle()` runs in the air with jump held and a wish into a wall.
  `ledge_ahead(dir)` finds a block top 0.3..`MANTLE_REACH` (1.2) above the feet with room to stand
  on it and no ceiling over the rat; the rat then gets just enough upward speed to clear it by
  `MANTLE_LIP` and a forward push of `MANTLE_PUSH`. It never runs after a double jump, while
  slamming, hauling a wheel or under knockback, so the most a jump + mantle rises (about 2.9) stays
  inside `AntiCheat.JUMP_RISE` (3.4). The step event `mantled` becomes the fx `mantle` (a claw
  scrabble and dust; on `NetServer.CLIENT_FX`).
- Tests: `jump_grace`, `mantle_ledges`; `anti_cheat_honest_play` covers the validation.

### 2.11g Starter goals, Underdog and Cheese Rush

- **Starter goals:** `Career.STARTER` (bank a cheese, place something, bonk an enemy) are offered
  while `Career.starter_offered()` (fewer than `STARTER_GAMES` 3 finished matches and not all done).
  `Career.record` marks each one done from the rat's stats and returns `"sticker:starter"` once when
  the last is done. `GameSession` shows `Career.starter_line()` as a hand note when the loading cover
  lifts and on the Results screen; `Hud` puts a gold star sticker on the ID card when
  `Career.has_sticker()`.
- **Underdog** (`underdog`) and **Cheese Rush** (`cheese_rush`) are Modifiers in `Mutators` (off by
  default, chosen in Game Setup). `ExtrasSystem.pay_underdog()` every `UNDERDOG_EVERY` 10 s pays
  `UNDERDOG_SCRAP` to each rat of `underdog_team()` (behind by `UNDERDOG_GAP` 3, or a tenth of the
  goal in a Scrap Race); not in the Menagerie or Capture the Cheese. A Cheese Rush starts at each
  `RUSH_AT` match time for `RUSH_TIME` 30 s (`rush_t`; fx `rush` / `rush_end`, toasts);
  `Match._deposit` doubles the cheese banked while `extras.rush_on()`. Both run on the server only;
  clients learn of them from toasts and scores.
- Tests: `starter_goals`, `underdog_bonus`, `cheese_rush`.

### 2.11h Best Delivery card on Results

- While a loose cheese (or Moon Cheese) is in Cheese Express state, `CheeseExpress.trail()` records
  its top-down path in `Pickup.express_path` (a point every `PATH_EVERY` 0.25 s once it moved 0.3,
  thinned to `PATH_MAX` 48 points). `CheeseExpress.clear()` empties it.
- On each Express bank `CheeseExpress._note_best()` keeps the match's best delivery (most bonus
  scrap; more gizmos breaks a tie) in `Match.best_delivery`: `{team, scrap, gizmos, dist, who, kind,
  path}`. Server only.
- Wire: the match-ending event carries it as `bd` (`net_server.gd`); `net_client.gd` passes it to
  `Match.apply_best_delivery()`, which checks types and sizes and drops anything malformed.
  `Net.PROTOCOL` 24.
- `ResultsScreen.best_card()` puts a taped "BEST DELIVERY" card beside the top block: a
  `DeliverySketch` (`scripts/ui/delivery_sketch.gd`, a 210x150 `_draw()` on graph paper: both base
  zones, the path in rainbow chalk over an ink shadow, start dot, end star) and
  `ResultsScreen.best_line()`. A still picture, no replay: costs nothing during the match.
- Test `best_delivery_recorded`; rig `tests/dev/best_card_shot.tscn` (the card alone; `OUT=dir`),
  and the `12_results_ribbon` guide shot now shows it.

### 2.11i Replays: the Ant Farm and the highlight reel (2026-12-20)

Full description, the log format and the measured costs: `docs/REPLAY.md`.

- `MatchRecorder` (autoload) starts a `ReplayLog` at the end of `Match.setup` on the authority
  (not a replica, the lobby, Free Build or Learn to Play) and sets `Match.rec`. Hooks write into
  it: `tally` and `count` (a `K_STAT` row each), `try_bonk`, `respawn` (deaths), `_break` and
  `blast` (set `Match.edit_by`, so each block edit has its digger), `_mark_placed` (claims a
  built cell), `try_use_equipped` / `use_ability` (now wrappers round `_use_equipped` /
  `_use_ability`), `SetupPhase.finish`. The recorder itself listens to `block_changed`,
  `score_changed`, `fx` and `won`. `Match.step` calls `rec.tick()` after each tick: the voxel
  batch is flushed and rat positions are sampled at 5 Hz, delta-encoded.
- New tallies: `express` (Cheese Express bonus scrap, `CheeseExpress.bank`) and `mob_dmg`
  (`MenagerieSystem.damage_auto`). They are not in `Match.STATS` (not on the results cards).
- At the win: the log closes, is kept as `MatchRecorder.last`, saved (not on a dedicated server
  or in tests: `save_files`), and the server sends it once with `Net.send_replay` / `_s_replay`
  (48 KB parts). `Net.PROTOCOL` 40 on `a3-sauce` (39 on its own branch). The results screen (`_have_replay`) starts the
  `HighlightReel` and wakes the "Ant Farm replay" button; on a player's game the log may arrive
  just before the ending (`MatchRecorder.received_for`).
- **Chalk trails (2026-12-21):** `ReplayLog._track_cheese` (in `tick`) logs every pickup in
  Cheese Express state into `cx` (start, 5 Hz, last spot); `AntFarmView._build_trails` cuts each run
  into dashes once and `_draw_trails` draws them in two calls a trail (ink shadow, then rainbow
  `draw_multiline_colors`), so the highlight reel's clips show them too. Test `replay_cheese_trails`
  (FAST); the `replay_shot` rig adds `replay_chalk`. Cheese moved by a gizmo that doesn't call
  `CheeseExpress.touch` (or with Express off, as in Capture the Cheese) leaves no trail.
- **Add a stat to the reel:** tally it with `Match.tally` (it is logged automatically), then add
  a row to `Highlights.AWARDS` or `FUNNY`. A new moment worth a pop in the Ant Farm: add its fx
  kind to `ReplayLog.FX_KEEP` and a case in `AntFarmView._draw_pops`. Changing the format: bump
  `ReplayLog.VERSION` (old files are then refused, not misread).
- Tests: `highlight_awards`, `highlight_pivotal`, `replay_save_load`, `replay_recorder_hooks`
  (all four in `FAST`), `replay_determinism`, `replay_screens`; the host and round multiplayer
  steps check the log arrives. Rigs: `replay_shot`, `replay_probe`.

### 2.11j Saved maps (`scripts/match/map_extra.gd`, `MapExtra`; `VoxelWorld.save_to` / `load_from`)

- `.bwmap` = header, blocks (zstd), a Variant tail (`v`, `micro`, `gates`, `extra`), `BWSUM` + MD5.
- `extra` (`MapExtra.pack`): machines, teleporters, lines, marks (owner, tape, cracks...), jam, arena gizmos.
- **A new per-cell dictionary on `Match`? Add it to `MapExtra.MARKS`**, or saves lose it.
- `Match.index_world` reads it back. Every value is checked; a bad one is skipped.
- Outside Free Build only machines, pads, lines, tape and arena gizmos come back.
- Not saved: loose cheese, stash bags, walking machines.
- Old files load. Damaged, cut or newer ones are refused; `world.load_error` is the text shown.
- Tests: `saved_clotheslines`, `free_build_saves_lossless`, `saved_map_versions`, `saved_arena_gizmos`,
  `odd_map_files_load`, `old_map_in_an_arena`.

### 2.11j2 The level editor (`scripts/match/level_editor.gd`, `LevelEditor`; 2026-12-29)

Free Build only. The card is `LevelEditorPanel` (`Hud.open_dialog("editor")`, F8); its rules are
`LevelEditor`'s statics, on the authority.

- **Where the bases are: `MapLayout`** (`scripts/world/map_layout.gd`, static: base corners, quarter
  turns, spawn points). `MapGenerator.base_zone / base_center / approach_point / spawn_point /
  spawn_yaw` read it, so ask those, never `BASE_MIN` or `GROUND`, for a base. `Match.spawn_point`
  uses the map's own spawn points first, but for blocked ones. The generators build for the standard
  corners: `Main._launch` and `Match.setup` reset it before a map is made.
- Blue's base stays on x < 64 and Red's on the other half (`MapLayout.base_ok`): the Setup Phase wall
  and the bots count on it.
- It travels as `pack()`: in a save's extra (`"layout"`), in `Match.settings["layout"]` (joiners, the
  replay) and in Free Build snapshots (`"ly"`). `Match.layout_changed` tells the views.
- The pieces are Sandbox items (`"do": "base"` / `"spawn"`), with a longer reach (`Config.EDITOR_REACH`).
- `mirror()` copies the west half over the east one, with machines, printers, lines, marks and gates
  (`mirror_extra`). Anything new that a save keeps beside the grid needs a line there.
- Undo is a saved map (`user://editor/undo.bwmap`); a second press goes forward again. Whole-map
  changes go through `Match.world_swapped()` and are offline only: guests are never sent a new grid.
- A test match is an ordinary match on `user://editor/test.bwmap` with `settings["editor"]` (name and
  place), the way back.
- Tests `level_editor_*`; the real flow and pictures: `tests/dev/editor_shot.tscn` (`OUT=`, `--fixed-fps 60`).

### 2.11k Little touches (Settings > Video)

| Setting | Code | Off on Potato |
|---|---|---|
| `desk_ants` | `scripts/ui/desk_ants.gd` | yes |
| `ink_tallies` | `scripts/match/ink_tallies.gd` | yes |
| `title_record` | `MainMenu._pin_record`, `Career.best_run` | no |

The Setup wall's fold is `scripts/match/setup_wall_view.gd` (view only; the wall itself is `Match.barrier_x`).

### 2.12 Bots

- `BotBrain` (`scripts/actors/bot_brain.gd`): looks at the cells around its feet and picks a move
  toward its goal (step level, stair up, stair down, go vertical), digging, bridging and
  pillaring with the `BOT_STAIR_DIRT` 12 dirt it always carries. A stuck timer detours, then
  respawns as a last resort.
- **The race is on** (not Relaxed: `bold()`): `_stop_the_winner` runs down whoever has the winning
  cheese, or waits at their door if it can be there first; on the other team's last trip bots raid from
  1 behind (else 2); at a Moon Cheese drop they go for an enemy within `BOT_DROP_FOE` 8 blocks.
- **No pause in a fight:** a bot rests over a pickup (`bot_rest`) only with no enemy within
  `BOT_REST_ALONE` 5 blocks. Tests: `bots_stop_the_winner`, `bots_fight_for_the_drop`, `bots_never_rest_in_a_fight`.
  Relaxed bots excepted, a raid or a drop spot over `BOT_WALK_ROUND` (12) blocks off is walked by a
  planned route (`_walk_round`; they dug through hills before), and the bot off Moon Cheese duty runs down
  an enemy with cheese in our half from `BOT_THIEF_CHASE` (45) blocks. Any bot bonked `BOT_FIGHT_LOST` (3)
  times in one fight leaves it (`_count_bonks`): no carrier or loose cheese for `BOT_FIGHT_OFF` (12) s, and,
  if that was at the middle, the side Moon Cheese for `BOT_DROP_LEAVE` (40) s. Tests: `bots_lose_a_fight`,
  `bots_chase_thieves`, `bots_walk_to_a_raid`. `tests/dev/meet_probe.tscn` shows fights, raids and drops.
- **Waiting for the players:** bots don't think while `Match.bots_held()`: `bots_paused` (admin), or
  any key in `Match.bot_holds`. `"local"` is set by `GameSession` until its `LoadingScreen` has left
  the tree. `"net"` is set by `NetServer` for the players seated before the bots were let go
  (`wait_for_player`, `_step_hold`): a client's movement reports carry flag bit 128 while its
  loading screen is up, and once someone is in (the host counts) the rest get `LOAD_WAIT` 15 s.
  Later joiners hold nobody; a dedicated server that empties starts over. Only the bots wait, not the
  match clock. A `Match` stepped without a session has no holds. Test `bots_wait_for_players`.
- `BotPath` (`scripts/actors/bot_path.gd`): a bounded A* over the grid with a rat's moves, avoiding
  enemy traps (`TRAP_COST` 60), wall springs, own-team-built blocks and recently stuck cells.
  **Sliced:** `begin(from, goal, budget)` then `advance(slice)` each tick; the match shares
  `Config.BOT_PLAN_SLICE` = 120 cells a tick among all bots (was 240; `BotBrain` caps one bot at half), then
  `route()`. (The search stays on the main thread: it reads live traps, gates and team blocks, so
  a frozen-grid worker copy was judged a sync risk; the smaller slice keeps host ticks flat instead.)
- **Reacting to Squeak Pings:** an **Escort** ping makes the nearest free bot teammate
  `start_errand("escort", BOT_ESCORT_TIME 15 s, rat.id)`; **Defend** sends one bot
  `start_errand("home", ...)` (`Pings`, lines around 200-218). Bots also chase Wind-up Decoys
  (`WINDUP_CHASE`), fall for Cheese Decoys and use the Setup Phase kit (`SETUP_BOT_KIT`).
- **Gizmos and gear on the way** (`BotPath._special_moves`, `BotBrain._follow_special`): the
  route finder also bounces off a spring already in the world (`"spring"`), lays one of its own into
  a stone/dirt/grass/brick/ice floor at the foot of a cliff 2-`BOT_SPRING_RISE` (5) high
  (`"lay_spring"`, cheaper than pillaring), glides off an edge on the Paper Airplane
  (`"glide"`, a straight line at `glide_ratio` blocks forward per block down, up to `GLIDE_MAX`
  28), steps through its team's teleporters (`"tele"`, never while carrying cheese) and rides its
  team's clotheslines (`"zip"`, `_zips` built in `_prep` from the cell under each friendly Start
  Anchor to where a rider lands; never while `heavy`, i.e. hauling the Giant Cheese Wheel).
  `BotPath.kinds` runs parallel to the route. Without a plan, `_climb` lays a spring
  (`_spring_up`) before pillaring, and `_step_level` / `_step_down` glide off a lava pool, a
  chasm or a long drop when `_glide_landing` finds somewhere to land and home is at least
  `BOT_GLIDE_MIN` (6) away. The wings open only for a glide it means (`_wings`). Shopping: each bot
  saves for a jetpack or a Paper Airplane (`pref_gear`, half each), then keeps `BOT_SPRINGS` (2)
  springs while it has `BOT_SPRING_RESERVE` (10) scrap left over (not in a Scrap Race or the
  Menagerie). Tests `bots_plan_with_gizmos`, `bots_use_springs_and_airplane`, `bots_ride_ziplines`.
- **Bots spare their teammates' work** (`printer2`): one rule, `Match.bot_spares(cell, team)`,
  kept by `Match.try_dig` (bots only), the wide-dig `_brush`, `try_place_gadget(replace)` (no
  spring laid into a teammate's floor), `BotPath.diggable` / `_layable` and
  `BotBrain._diggable` / `_dig`. Spared: anything a teammate player built (`placed_team`, which
  now includes clothesline pins); the block under it; the block a teammate's gizmo is fixed to
  (any neighbour that is not a plain material or paint block, e.g. a wall spring, a pin, a
  paperweight's ceiling); the team's machines; the colony's sentries. A plain wall does not guard
  the ground beside it. Player paw digs are recorded in `Match.dug_team` (cleared when the cell is
  filled); bots don't pillar, stair or bridge into a teammate's hole (`BotBrain._may_fill`)
  unless they have been stuck there (`stuck_count >= 1`), and routes price it at
  `BotPath.FILL_COST` (40). Test `bots_spare_teammates`.
- **Moon Cheese** (`a3-sauce`, 2026-12-23): `BotMoon` (`scripts/actors/bot_moon.gd`, `brain.moon`,
  mode `"moon"`) sends it home with gizmos; `MoonPath` (`scripts/actors/moon_path.gd`) plans how.
  - *Who:* the first half of a team's bots by id (`on_job`, at least one), one bot a cheese (a mate
    `BOT_MOON_NEARER` 15 blocks nearer takes it over). One more than `BOT_MOON_OURS` (20) blocks
    nearer the other base than ours is let go; a bot carrying cheese only stops for one within
    `BOT_MOON_CARRY` (30). Picked in `_retarget` after defending and chasing, before guarding.
  - *The route:* a bounded A* over the cells a cheese comes to rest in. A hop is one gizmo built
    where the cheese lies (Angle Spring 1.0, Binder-Clip Catapult 1.5, belt 0.5) or already there
    (0.1, whoever built it); its throw is `GizmoArcs.ghost_cheese_preview`, the players' own chalk.
    `BOT_MOON_SLICE` (6) throws a tick are shared by all bots (`Match` meta `bot_moon_share`).
    On an arena the distance still to go is the walk (`Match.home_field`, weight `MoonPath.WALK`),
    so right over a roofed base or in a trench beside it counts as far off. Nothing gets home: it
    goes as near as it can and plans again, but a bot short of a part of its kit leaves that cheese
    and gets the part first. `MoonPath.tried` stops a cheese
    being thrown the same way from the same cell twice, so it can't go back and forth for ever.
  - *The work:* `BotMoon.work(dt)` (true = busy, no walking): stand clear, look for `BOT_MOON_REACT`
    s plus half of `bot_rest` (the skill setting), `try_place_gadget`, follow. What it builds stays,
    so the next drop rides the same line. Its last spring or catapult, when the way on needs
    another, is dug up again and the hole filled (`salvage`).
  - *Money:* `wants()` / `buy()`: a spring, belts and a catapult before gear, then a second spring,
    from its own scrap plus the team pool down to `BOT_MOON_POOL_KEEP` (30). `needs_scrap` /
    `needs_shop` send it mining or home before it takes on a new cheese. With no scrap within
    `MOON_SCRAP_REACH` (16) it goes for the nearest it can walk to (`_nearest_scrap(true)`, along `_route_up`; from
    `Match.scrap_cells`, kept in Scrap Races and wherever Moon Cheese is on).
  - *Shared routes:* a search can take longer than a cheese lasts, so a team's bots share theirs from
    the drop spots (`_team_plan`, by cell and kit) and `foresee` works them out with a full kit from
    the start of the match, whenever nobody is waiting for one. A hop that can't be built clears them,
    and that cheese gets a search of its own (`_avoid`, `_tried`).
  - *Standing by:* `BOT_MOON_LEAD` (25) s before a drop one bot goes to the middle and the next to the
    side spot nearer home, and they dig out a gizmo of the other team's lying there. No way home with half a kit: off for the missing part, not a wait there.
  - *Getting there:* a cheese more than `BotBrain.ROUTE_UP` (4) blocks above or below, or `ROUTE_FAR`
    (30) off, on an arena: along the walk out from the door (`Match.out_field`, `_route_up`),
    unless that is over `ROUTE_ANY` (40) steps and `ROUTE_LONG` (1.8) times the straight way. Off that
    walk, `_join_way` looks for a short one on to it or to its end (A*, `JOIN_REACH` 250 cells, once a
    second, one bot a tick); failing that it heads for home until they meet. It never digs away the steps it is on. Bots never dig through their own
    team's gizmos (`gizmo_team`) or the block a Moon Cheese lies on (`_under_moon`).
  - Rig: `tests/dev/bot_moon_probe.tscn` (routes on every map; `BW_PLAY=240` plays bots-only matches
    and counts drops, banks and crumbles; `BW_LOG=1`). On 35 maps 138 of 140 routes get home with a
    full kit. One 4-minute 3v3 match on each of them banks about 230 (154 at first). Matches vary a lot: judge a
    change by two or more on every map (`BW_SEED=1`, `2`...). Over four each, Ocean banks 12, The
    Sewer 11, Garage Workbench 28 (0, 3 and 16 at first). `BW_WHERE=1` shows what each bot is up to.
    Tried, and no better: ladders over a dig up at any distance, and going home for belts from afar.
    Tests `moon_path`, `bots_send_moon_home`, `bots_moon_jobs`, `bots_reach_moon`.
- **Straight runs** (`printer2`): `BotBrain._straighten` cuts the grid zig-zag out of a planned
  route. Every 0.2 s on the ground it heads for the furthest waypoint (up to `STRAIGHT_AHEAD`, 10)
  that is on its level, reached by plain walking, and in a straight line its body can sweep
  (`_clear_run` → `BotPath.walk_cell`: open with headroom, a plain floor - no lava, gizmo, pad,
  trap, water or ladder - and not on the avoid list). `_straight_i` exempts that waypoint from the
  knocked-off check. Test `bots_walk_straight`.
- **Straight down:** `_vertical` treats a bot within 0.45 of a block as over the cell, but the
  body (radius 0.3) can then rest on the next block's edge; over an open shaft
  `_centre_on` drifts it to the middle so it drops. Test `bot_drops_into_shaft`. The same goes for
  climbing: off-centre its head catches on the hole a ladder goes up through. In water a bot only
  surfaces (`surface_t`) when it has not moved for 2 s, so it can dive. Test `bots_reach_moon`.
- **Recast / navmesh:** looked into on `printer2` and not adopted. A navmesh can't express digging,
  building, team-only passages or one-way drops, and the planners are sliced and cheap. Findings,
  measurements and the options worth trying first: `docs/NAVIGATION_RECAST.md` (rig
  `tests/dev/nav_probe.tscn`).
- Bots do **not** use class abilities, siege machines, Mobile TNT, the chisel or the pantograph
  (`docs/KNOWN_ISSUES.md`). Menagerie bots fight with the wrench and Pump Gun
  (`MenagerieSystem._bot_fight`, run from the Menagerie's step whenever a machine is within 9
  blocks, whatever the brain is doing).
- **Colony bots tinker** (`BotBrain`, mode `tinker`): `_retarget` picks `_sentry_to_tinker()`
  (wrecked first, then damaged, then one it can afford to upgrade) once no machine is near the
  colony; `_tinker()` walks to `_tinker_spot(cell)` and works `menagerie.use_wrench(rat, look,
  true)` in reach. `_needs_tinker(s)`: repairs need 1 of the bot's own scrap; an upgrade may use
  the shared pool only down to `Config.BOT_MM_POOL_KEEP` (100). `_shop()` also buys the bot's own
  tool upgrades (`MM_UPGRADE_ORDER`, lowest tier first) from its own scrap, keeping
  `BOT_MM_RESERVE` (10); `_scrap_enough()` makes it mine toward the next tier's price. Test `menagerie_bots_tinker`.
- **Colony bots help by day** (not Relaxed ones): `_sentry_to_buy()` keeps the colony at one sentry a
  day, up to `BOT_MM_SENTRIES` 4 (yours count), put up 6 to 10 blocks out toward the approach gates;
  every other bot goes for the nearest nest once a day (`_pick_nest()`). Test `menagerie_bots_help_out`.

### 2.13 Multiplayer

Full description: `docs/MULTIPLAYER.md` ("How it works"). Code facts:

- **Model.** One authority (a host's `GameSession` with a `NetServer`, or a `DedicatedServer`).
  Clients run a replica `Match` (`Match.replica = true`, `Match.remote` = the `NetClient`) that
  draws the world and moves only its own rat.
- **Request forwarding.** Every rule-changing `Match` method starts with
  `if remote != null: return remote.act("<method>", [args])` (the Menagerie uses `m.replica`).
  `NetServer.on_act(id, method, args)` type-checks the arguments and runs the same method for that
  player's rat. Current act names: `try_dig`, `ground_pound`, `place_bubble`, `emote`, `ping`,
  `mm_ready`, `try_bonk`, `bonk_auto`, `bonk_windup`, `try_place_mat`, `try_paint_block`,
  `try_place_paint`, `try_use_equipped`, `try_chisel_remove`, `try_chisel_add`, `try_paste`,
  `drop_cheese`, `respawn`, `use_ability`, `try_buy`, `try_change_class`, `stash_move`,
  `set_equipped`, `grab`, `throw`, `break_free`, `eat_shroom`, `barrel_in`, `barrel_out`,
  `operate`, `release`, `turn_machine`, `fire`, `admin` (`[op, rat id, text]`, see 4.9).
- **RPCs** (all on the `Net` autoload, so their path `/root/Net` is the same on every peer):

  | RPC | Direction | Mode |
  |---|---|---|
  | `_c_hello(hello)` | client -> server | reliable |
  | `_c_input(pkt)` | client -> server (movement, 30 Hz: `NetClient.INPUT_EVERY` 2) | unreliable_ordered |
  | `_c_act(method, args)` | client -> server | reliable |
  | `_c_aim(yaw, pitch)` | client -> server (machine aim) | unreliable_ordered |
  | `_s_welcome(info)` | server -> client | reliable |
  | `_s_world(serial, index, data)` | server -> client (map in `WORLD_PART` 48 KB parts) | reliable |
  | `_s_snap(data)` | server -> client (20 Hz: `NetServer.SNAP_EVERY` 3) | unreliable_ordered |
  | `_s_events(data)` | block changes, fx, toasts, win | reliable |
  | `_s_private(pkt)` | own inventory, 4 Hz (`PRIVATE_EVERY` 15) | reliable |
  | `_s_kick(pkt)` | the authority moved your rat | reliable |
  | `_s_notice(text)`, `_s_refuse(reason)` | messages / refusal | reliable |

- **Snapshots.** `NetServer._snapshot()` / `NetClient.on_snap()`. Rats are packed by `NetCodec`
  (27 bytes each). Ribbons travel as `"rb"`, hats as `"ha"`, stocks as `"pk"`. Anything new that
  moves on screen must be added to both, or clients won't see it.
- **Movement validation / anti-cheat** (`scripts/net/anti_cheat.gd`, `AntiCheat`): no standing
  in solid ground beyond `INSIDE_GRACE` 0.5 s, no passing through more than `TUNNEL_RUN` 0.45
  blocks, rise limits `JUMP_RISE` 3.4 / `SPRING_RISE` 6.8 / `JET_RISE` 11.8 (+`RISE_SLACK` 0.8),
  `LAG_GRACE` 0.75 s, stamina regen check, token-bucket `RATES` (act 30/s burst 60, input and aim
  45/s burst 90), `FRESH` 2.0 s grace for new blocks. `NetServer.MAX_SPEED` = `Config.MAX_RUN_SPEED` + 6 (46)
  blocks/s. Sideways speed budget (`_run_check`): `RUN_BURST` 16 blocks refilling at
  `run_cap(rat)` (move_speed x sprint x `RUN_SLACK` 1.25 + 1); a spring, belt, highway, ice,
  cannon, fan, glider, jetpack or `reset()` opens `LAUNCH_GRACE` 4 s unchecked. A new way to
  move a rat sideways fast must either go through `reset()` (server push) or be added to
  `_momentum_near` / `_run_check`, or honest players get corrected. Each failure is a strike;
  `STRIKE_FADE` 30 s; `STRIKE_LIMIT` 8 removes the player on a dedicated server (hosted games
  only correct).
- **Transports.** `Net.Transport.ENET` (UDP, hosted and direct-IP) and `Net.Transport.WEBSOCKET`
  (TCP; `ws://` / `wss://`; the only kind a browser can join). WebSocket buffers `WS_OUT` 1 MB,
  `WS_IN` 256 KB, `WS_STALL` 15 s.
- **Steam friends** (`scripts/net/steam_link.gd`, autoload `SteamLink`; `Net.Transport.STEAM`;
  branch `feat/steam-friends`, **not yet run with a live Steam client**; the GodotSteam 4.24
  GDExtension is in `addons/godotsteam/` (desktop 64-bit only, left out of web exports). Every Steam call is in that one
  file and goes by method name (`api.call`), so the project parses without the add-on and
  `tests/fake_steam.gd` can stand in for it. `SteamLink.on` false = no change anywhere.
  Host: `Net.host(port, {"transport": "steam"})` -> `SteamLink.host_peer()` +
  `open_lobby(seats)` (friends-only; lobby data `v` = `Net.PROTOCOL`, `gv`, `name`).
  Join: `join_requested` / launch arg `+connect_lobby <id>` -> `Main._on_steam_invite` ->
  `SteamLink.join_lobby` -> `lobby_ready(host id)` -> `Net.join_steam`. `Net.close()` leaves the
  lobby (`close(true)` keeps it: a joiner about to connect). UI: the host page's "Steam friends"
  tick (`Config` key `host_steam`, `MainMenu.host_on_steam()`), Pause > "Invite friends" (HUD
  dialog `"invite"`, `SteamFriendsPanel`). `Config.STEAM_APP_ID` is 480 (Valve's test app) until
  the game has its own. Bans key on `"steam:<id>"` (`Net.peer_address`). Setup steps and the
  manual test list: `docs/MULTIPLAYER.md` "Steam builds". Test: `steam_friends`.
- **Server browser.** `ServerList` (`scripts/net/server_list.gd`) reads `servers.json` from
  `DEFAULT_URL` (the repo's `main` branch on GitHub), the `burrow_wars/server_list_url` project
  setting, or `BW_SERVER_LIST`. Each server's `StatusServer` answers `GET /status` with JSON
  (`DedicatedServer.status()`). The list is empty today.
- `Net.PROTOCOL` = 25 on `a1-sauce` (the catapult's block ids, the `cb` / `ct` / `cp` / `rf` / `ab` keys and the `use_ability` look argument; 24 came from `printer2`; 20 on `feat/celestial-moon-cheese`, 19 on the earlier `a1-sauce`; 17 after Cheese Express or the chalk-pathing toys, 18 with Capture the Cheese, 19 once both met on `a1-sauce`): bump it whenever the wire format or block ids change.

---

## 3. Controls, input and inventory

Player-facing reference: `docs/CONTROLS.md`.

### 3.1 Input actions (`scripts/core/inputs.gd`)

- `jump` also drives the **Ground Slam**: a third press in mid-air after a double jump
  (`Rat.slamming`, `_air_dj` in `Rat._step_motion`; landing sets `pounded` -> `Match.ground_pound`,
  which gives a dig hit underfoot and calls `MenagerieSystem.on_slam` for the machine splash;
  `Config.SLAM_*`). There is no separate action to bind.
- `Inputs.KEYS`: action -> `[default keycode, label]`. Every key binding is declared here exactly
  once; the rebinding UI and conflict check (`rebind`, `rebind_swap`) read it. Actions:
  `move_forward` W, `move_back` S, `move_left` A, `move_right` D, `jump` Space, `descend` Ctrl,
  `dash` Shift, `camera_toggle` V, `pocket_1`..`pocket_4` 1-4, `pocket_flip_prev` Q,
  `pocket_flip_next` E, `quick_ability_1` T, `quick_ability_2` X, `gear` Tab, `tool_config` C,
  `interact` F, `drop_cheese` G, `comms_ping` Z, `emote_wheel` H, `sprint` Caps Lock, `workshop`
  B, `gizmo_paths` R, `inventory` I, `respawn` K (with Ctrl), `fly` N, `save_map` F5, `load_map` F9, `level_editor` F8, `start_match`
  Enter, `pause` Esc.
- `Inputs.MOUSE`: `dig` left, `place` right, `comms_ping` middle.
- `Inputs.PAD`: Xbox-named controller layout (`["b", button]` or `["a", axis, dir]`), plus
  pad-only actions `look_*`, `pocket_next` (RB), `pocket_prev` (LB). D-pad Up/Down =
  `quick_ability_1/2`, Left/Right = flip; X = `interact`; Y = `comms_ping` and `tool_config`;
  View = `workshop` (a tap; held 0.4 s it toggles the gizmo paths, handled in `Hud._unhandled_input`); L3 = `drop_cheese` (hold) / sprint toggle (tap); R3 = camera.
  `PAD_LINKED` keeps `dash`+`descend` and `comms_ping`+`tool_config` on one button.
  `PAD_REMAP` is the order of the "Remap all" walk. `MIGRATE` carries saved bindings over from old
  action names (`item_1` -> `pocket_1`, ...).
- `Inputs.key_name(action)` gives the current binding's name for any prompt; never hard-code a
  key in text (`ClassDefs.describe` fills `{place}`-style tokens).

### 3.2 Live KBM / controller glyphs

`Inputs._input` watches every event: a pad button, or a stick past `Config.PAD_DEVICE_DEADZONE`
(0.25), switches prompts to the controller; a key or mouse button switches back. Signals:
`device_changed(pad)` and `input_glyph_mode_changed(mode)` with `"kbm"`, `"xbox"` (Steam Deck too)
or `"playstation"` (`glyph_mode()`). The `prompt_icons` setting (`auto` | `keyboard` |
`controller`) pins it; tests use `set_controller_prompts(on)` / `release_prompts()`.

### 3.3 Auto-Sprint

`Config.DEFAULTS["auto_sprint"] = false`. **One-time migration:** in `Config._ready`, if the saved
`meta/version` is below 2 and the file has a saved `auto_sprint`, that key is erased (so old
players get the new default); `save()` writes `SETTINGS_VERSION` = 2. With it off, Caps Lock / a
tap of L3 toggles sprint (`SPRINT_SPEED` 1.45, `SPRINT_STAMINA` 18/s).
`PlayerController.auto_sprint()` reads it. **Sprint key mode:** `Config.DEFAULTS["sprint_mode"]`
= `"toggle"` (Settings > Controls, "Sprint key (Caps Lock)"); `"hold"` makes the `sprint` action
sprint only while held (and while moving). L3 on a controller always toggles, since holding it
drops cheese. `PlayerController.sprint_hold()` reads it.

### 3.4 X on a controller (crosshair-gated)

X is both "use a machine" and the gear button. `PlayerController.pad_x_uses_gear()`: inside a
machine or a cannon barrel X is the machine's; with no gear it is never the gear (it still votes
Ready in the Menagerie); otherwise a machine only claims X when `aimed_machine()` is true (the
crosshair is right on a machine within `Config.X_MACHINE_REACH` 4.5 + 0.5 blocks).

### 3.5 The 4 Smart Pockets - the single source of truth

All in `scripts/actors/player_controller.gd`. **The HUD, Manage Pockets (the Pack) and the
Workshop all read these; never copy item lists into UI code.**

| Constant / func | What it is |
|---|---|
| `POCKETS` | `["tools", "favorites", "blocks", "gizmos"]` (keys 1-4) |
| `FAV` | 1 (the Favorites pocket index) |
| `TOOLS` | `["bonk", "wrench", "pumpgun", "sandbox"]` (`sandbox`: Free Build's Sandbox Stamp, holding `sandbox_pick`) |
| `BLOCKS` | `["dirt", "stone", "ice", "obsidian", "crystal", "teamblock", "gate", "paint", "chisel", "pantograph", "paintbrush"]` |
| `GIZMOS` | `["ladder", "spring", "aspring", "highway", "conveyor", "wallspring", "fan", "grabber", "stickyhand", "catapult", "longhand", "elbow", "pinwheel", "tape", "teleporter", "zipline", "trap", "sticky", "pitfall", "paperweight", "squeaker", "decoy", "stash", "cannon", "crane", "dozer", "scrap_sentry", "glue_sentry", "stapler_sentry", "tnt", "dynamite", "impulse", "jam", "whiteout", "windup"]` (the consumables last, together) |
| `CONSUMABLES` | `["tnt", "dynamite", "impulse", "jam", "whiteout", "windup"]`: still pocket 4, but the Workshop and the Pack file them under their own **Consumables** tab / row |
| `POCKET_ORDER` | `{tools: TOOLS, blocks: BLOCKS, gizmos: GIZMOS}`: home pocket and flip order |
| `DEFAULT_STARS` | per class: digger dynamite/ladder/chisel; scout spring/trap/bonk; builder teamblock/gate/spring; saboteur tnt/dynamite/trap; maestro chisel/pantograph/paintbrush |
| `role_of(it)`, `pocket_of(it)` | Home pocket name / index (never Favorites; "" / -1 for gear, abilities, cheese, scrap, upgrades) |
| `can_star(it)` | Anything with a home pocket |
| `shop_category(id)` | The one category mapping: home pocket, `"consumables"` for `CONSUMABLES`, `"gear"` for `ClassDefs.GEAR`, `"upgrades"` for `ClassDefs.UPGRADES`. `ClassDefs.category()` calls it. |
| `destination(id)` | The Workshop's "-> [4] Gizmos" badge |
| `pocket_items(p)`, `pocket_item(p)`, `current()` | What a pocket holds, its item, the item in hand (`hand` = gloves when taken up) |
| `stars`, `set_star`, `toggle_star`, `load_stars` | Favorites; saved per class via `Career.stars` / `Career.set_stars` in `user://career.cfg` |
| `pack_sections()` | The Pack's sections (pockets, then gear / abilities / cheese / scrap) |

Item names: `item_name(it)` (Chisel, Pantograph, "Colour Brush (Red)", "Painted block (Red)",
Bonk...) and `short_name(it)` for cards. There are no items called "Carve", "Copy" or "Paint":
those words only appear as mouse verbs (`trigger_verbs()`: chisel "Carve / Add", brush
"Paint / Sample").

`ClassDefs.SHOP_CATS` = `["tools", "blocks", "gizmos", "consumables", "gear", "upgrades", "sandbox"]`,
`ClassDefs.CAT_NAMES`, and `Hud.PACK_CATS` = `["tools", "blocks", "gizmos", "consumables"]` are the chip
lists. `Hud.shop_pages(items)` hides a chip when nothing in it is for sale. The Workshop's All page
draws one labelled grid per category (`Hud._shop_section`); a card it can't sell right now greys
its icon (red price when short of scrap). The Pack's section heads carry the pocket key ("4
Consumables", `Hud._pack_section_name`). The hand label leads with the place in the pocket's flip
("2/5  SPRING IN HAND") when the pocket holds more than one thing. Layouts persist in `user://loadouts.cfg`
(`LOADOUT_VERSION` 2) per class and mode (`mode_key()`); tests turn this off via
`PlayerController.loadouts_on`.

**Gear** (`ClassDefs.GEAR`: `jetpack`, `shield`, `bubbles`, `gloves`, `shroombag`, `glider`) is
one piece worn at a time (`rat.gear`), never in a pocket, shown on the Gear coaster; Tab / X uses it
(`use_gear` -> `_gear_press`, which sets `rat.gear_pressed`; `Rat` acts on it in its step). Class
abilities are T / X (`quick_ability_1/2`, D-pad Up / Down) -> `Match.use_ability(rat, slot, aim)`.

Tests: `smart_pockets`, `favorite_stars`, `saved_loadouts`, `workshop_categories`.

---

## 4. UI/UX, art and shaders

### 4.1 Global theme and UiKit

- `res://assets/ui/paper_office_theme.tres` is the project's global theme. It is generated from
  `UiKit.build_theme()` by `tools/make_paper_theme.tscn`; edit the code, then regenerate (the
  `paper_office_theme` test compares them).
- `UiKit` (`scripts/ui/ui_kit.gd`): **dark ink on light paper**. Palette: `INK` #241c15,
  `INK_MUTED`, `CREAM`, `MANILA`, `KRAFT`, `STICKY`, `MAT` (teal cutting mat), `STAMP` (green),
  `STICKER` (red), `GOLD`, `AMBER`, `STAMINA`, `BOOST`, `TEAM_TAG`, `TEAM` (world team hues).
  Fonts: `DISPLAY_FONT` Fredoka (buttons, headings, numbers) and `BODY_FONT` Nunito; no outlines
  on ink-on-paper text. Legacy names (`PAPER`, `WOOD`, ...) are aliases kept for old code.
- 9-slice paper pieces: `UiKit.PIECES` (file in `assets/ui/office_supply/`, texture margins,
  shadow expand, tile flag) -> `UiKit.paper(kind, pad_h, pad_v, tint)` returns a cached
  `StyleBoxTexture` (falls back to a flat box if the PNG is missing). Kinds: `kraft`, `card`,
  `sticky`, `sticky_curl`, `graph`, `mat`, `manila`, `btn_*`, `chip_*`, `stamp`, `sticker`,
  `keycap`, `coaster`.
- Presets: `UiKit.primary` (sticky note), `stamp` (green BUY / START), `sticker` (red Close /
  Quit), `tab_button`, `heading`, `caption`, `label`, `wrapped`, `button`, `chip`, `title_plate`,
  `tape`, `deco`, `flag`, `panel`, `center_panel`, `scroll`, `slider`, `focus_ring`,
  `focus_first`. Every menu panel is `UiKit.MENU_SIZE` (1040 x 700).
- A page taller than its panel is clipped (`UiKit.fixed_box`) and loses its bottom buttons, so long
  text goes in a `UiKit.scroll` (`HelpView`). Put that scroll in `Inputs.READER_GROUP` and the
  controller's right stick scrolls it wherever the focus is.
- Highlight colours (2026-12-21): a hovered or focused Button gets a ring coloured by what it
  does. Yellow `HL_SWITCH` changes something on this screen (tabs, toggles, picks, sliders,
  actions that stay put; the default). Blue `HL_DEEPER` goes on into another screen: tag it
  with `UiKit.deeper(b)`. Red `HL_BACK` goes back out: found from the label (Back, `< `, Close,
  Cancel, Done, Resume, Quit, Leave, Main menu) or tagged with `UiKit.back(b)`.
  `UiKit.highlight_role(b)` decides; the `UiHighlight` autoload (`scripts/ui/ui_highlight.gd`)
  hooks every Button as it enters the tree and draws the ring, so the theme's Button `focus`
  box is empty. Hover rings show only on buttons that take focus (or are tagged), so HUD
  pockets stay clean. A new button that opens a screen: wrap it in `UiKit.deeper(...)`.
- Rules (also in `CLAUDE.md`): no dark wooden panels, no light-on-dark text.

### 4.2 The clear-centre HUD (`scripts/ui/hud.gd`, `Hud`)

The middle holds only the crosshair. Every piece has a fixed place and size; a controller only
swaps key names for buttons.

| Place | Piece | Code |
|---|---|---|
| Top centre | Taped scoreboard ribbon (BLUE n / FIRST TO n / RED n; Scrap Race goal; Menagerie vault, clock, machines out) | `_ribbon`, `_score_labels`, `_mm_clock` |
| Top right | Small pinned sticky note: status line + latest messages (`NOTE_W` 250) | `_notes`, `_ribbon_sub`; every text in `docs/HUD_MESSAGES.md` |
| Bottom left | Taped kraft class ID card (`ID_W` 86), paperclipped scrap chit (`CHIT_W` 40), T and Tab coasters (ability and gear `RadialBadge`s, `ABILITY_W` 140) | `_id_card`, `_chit`, `_coasters`, `_ability_badge`, `_gear_badge` |
| Bottom centre | Stamina bar, the 4 pocket cards (`SLOT_PX` 62), "<ITEM> IN HAND" under them, LB / RB caps on a controller | `_stamina` (`StaminaBar`), `_pockets`, `_hand_label`, `_bumpers` |
| Bottom right | Cream ruled context card, `CARD_W` 250 x `CARD_H` 94: target, then trigger verb; just-in-time hints (Open Workshop...) on a sticky note above it | `_strip`, `_pill`, `_jit_box` (`JitHints`) |

- The HUD **hides under modals**: `_bottom.visible = calm` with `calm := _dialog == null`;
  the ribbon, crosshair, context card and JIT notes also check `_dialog == null`. Dialogs:
  `open_dialog(kind)` with `workshop`, `stash`, `class`, `inventory`, `colors`, `blueprint`,
  `pause`; `close_dialog()`.
- **Changing class mid-match:** the Esc menu's **Change class** button (not in Free Build or the
  lobby) opens the Workshop's CLASS tab, which opens anywhere. `Match.try_change_class` switches
  at once at base (15 s `Rat.class_cd`); away from base it queues the pick in `Rat.next_class`
  (wire: private key `ncl`, additive, so `Net.PROTOCOL` stays 40) and `Match._check_next_class`
  makes the switch once the rat is home with the cooldown over. Picking your own class cancels
  it. The HUD shows the queued class's face on the ID card portrait's corner (`_next_icon`).
  Test `class_switch_queued`.
- **Quick Tips** (`Config` key `quick_tips`, default true; Settings > Video): off hides the how-to
  notes and JIT hints; feedback ("not enough scrap", "recharging") always shows.
- The layout is checked by the smoke test (fixed corner clusters, context card size, sticky note;
  `hud_holds_still` at a Menagerie respawn and in Free Build as the Maestro).
- **Fixed places:** the corner panels' places come from the window size alone
  (`_place_side_panels`, worked out again only on a resize): beside the centre column, which is
  shrunk to fit between them (`side_clearance()`), or, on a window too narrow for the pockets
  even at `MIN_BOTTOM_SCALE` 0.85, just above it. Nothing the HUD shows may change a panel's
  width: the respawn shield is pinned over the portrait (out of the layout), the cheese pips
  shrink to fit `ID_W` (`cheese_pip(n)`), labels are `_fixed` or `_clipped`, none under 12 px.
  Screenshots: `tests/dev/hud_places_shot.tscn` (`OUT=dir BW_SIZE=WxH`, under xvfb).
- **The sticky note's lines** (`_push_toast(text, color, pin := false)`): at most `TOAST_MAX` 4;
  a full note pushes off its oldest unpinned line, but never one up less than `TOAST_MIN` 1.5 s
  (the new line waits in `_toast_queue`, at most `TOAST_QUEUE_MAX` 8). The match's opening lines
  are pinned (`TOAST_PIN_LIFE` 7 s, given up last). The same line again counts up ("(x2)") on
  the row already there. Lines age in `_age_toasts` only while no dialog is open, so one posted
  under the pause menu is read after it. The banners, countdown, hand note, glide hint and hit
  tear also hide under dialogs; the hand note sits above the Setup banner, never on it.
- **Where text goes** (full list in `docs/HUD_MESSAGES.md`):
  - Team or everyone: `Match.toast(text, team)` -> the sticky note. Online the server packs each
    team only its own lines and markers (`NetServer.team_only` filters the `mk` snapshot list).
  - One player: `Match.tell(rat, text)` -> `Match.notice(rat_id, text)` -> `_say_note` (the hand
    note under the crosshair); online `Net._s_notice.rpc_id(peer, text)`. Use it for refusals and
    warnings about your own rat.
  - Match end: set `Match.end_note` / append to `Match.unlocked`; `results_screen.gd`
    `extra_line()` shows them (`end_note` is in the win event as `en`).
  - No floating words in the world: `MatchView._float_text` is only for the `!!` danger fuses
    (TNT, Wind-up Decoy), depth-tested and hidden past `FLOAT_RANGE` (28 blocks). Every other
    event gets a sound and a small paper effect.
  - Nothing may blink or strobe: pulses stay at or below about 0.8 Hz (seizure safety). Hits on
    machines squash briefly (`MenagerieView.hit_squash`) instead of flashing.
- Centre of the screen: the Setup countdown shows only its last 3 s (`CENTRE_COUNTDOWN`); a
  knocked-out Menagerie rat sees `KNOCKED OUT - BACK IN N s` in the spectator tag and a shield
  icon over the ID card's portrait while protected (`_shield_icon`).

### 4.3 Graphics levels

`Graphics.PROFILES` (`scripts/core/graphics.gd`); setting `graphics` (default `"lite"`), labels in
`SettingsPanel`: `low` "Potato", `medium` "Smooth", `lite` "Paper Lite" (Papercraft Lite), `high`
"Papercraft". Each sets `look` (`paper`, `lite`, `smooth`), shadows, shadow map, props, model
range, eye lights, plus the budget keys:

| Key | Papercraft / Lite / Smooth | Potato | Read by |
|---|---|---|---|
| `fx` | 1.0 | 0.25 | `Graphics.fx_amount(n)`: particle counts in `MatchView._burst/_smoke`, `MenagerieView._puff/_confetti`; below 1.0 the secondary scrap bursts are skipped |
| `trails` | true | false | `Graphics.trails()`: Express / moon star trails, Capture wheel trail |
| `render_scale` | 1.0 | 0.75 | `Graphics.render_scale()` (the lower of this and the `render_scale` setting), bilinear `scaling_3d`; the HUD stays at native resolution |
| `far` | 340 | 85 | `Graphics.far()`: camera far plane; `Graphics.apply_fog(env)` uses depth fog ending there (begin `far - 35`) and lifts ambient to `POTATO_AMBIENT` 0.56 when `far < 200` |
| `terrain_far` | 165 | 85 | `Graphics.terrain_far()` -> `VoxelWorld.set_terrain_far`: each chunk's `visibility_range_end` (to its middle, plus half a chunk). The camera's `far` stays 340 so the backdrop and sea reach the horizon |
| `backdrop` | true | false | the `PaperBackdrop` rings |
| `blobs` | false | true | `BlobShadows` (`scripts/match/blob_shadows.gd`): one `MultiMeshInstance3D` of soft discs under rats and machines, up to `CAP` 160, fading by height (gone 4 blocks up) |
| `motes` | 96 / 72 / 72 | 0 | `Graphics.motes()` -> `PaperMotes` (`scripts/match/paper_motes.gd`, made by `GameSession`): paper flecks drifting round the camera in one `MultiMeshInstance3D`; the shader places them (instance origins are only seeds), `apply()` on a level, Reduced motion or visual-switch change |
| `remesh_batch` / `remesh_place` | 12 / 12 | 4 / 2 | `VoxelWorld.remesh_batch` (chunks per threaded job) and `remesh_place` (finished chunks placed per frame from `_place_queue`; a new job waits until the queue is empty) |

Potato also turns the sun's shadows off for real (`apply_sun` sets `shadow_enabled`), has no
omni lights, and `apply_graphics` forces MSAA and screen-space AA off. `GameSession.apply_graphics()`
applies all of it live (`Config` `setting_changed("graphics")`): `VoxelWorld.set_look(...)`,
`PaperKit.set_look(...)`, fog, far plane, backdrop, blobs, render scale and remesh budget.

**Perf readout** (`PerfReadout`, `scripts/ui/perf_readout.gd`): a graph-paper card in the
top-left corner (the one free HUD corner), toggled by F3 (`perf_readout` action) or Settings >
Video; setting `perf_readout` (default off). Every 0.5 s: level, fps, ms (and worst), draw calls,
objects, visible lights, shadow casters, 3D scale, CPU and physics ms. Use it to compare levels.

**Frame recorder** (`FrameRecorder`, `scripts/ui/frame_recorder.gd`, made by the HUD as
`hud.recorder`): F4 (`record_frames` action) starts and stops it; setting `frame_record_auto`
(Settings > Video > Troubleshooting > "Record every match") starts it when the loading screen lifts
(`GameSession` calls `recorder.match_ready()`). It runs last in every frame
(`process_priority` 1,000,000), turns `Prof` on, keeps every frame time, the renderer's CPU and
GPU times (`viewport_set_measure_render_time`), a line a second, and each hitch (over 25 ms and
2.5x the median of the last 120 frames) with its biggest `Prof` sections, the match events of
that frame (`m.fx`), physics ticks, nodes added, chunks waiting and draw calls. A red "REC"
card sits under the F3 card. On F4, at the end of the match, after two hours or on leaving, it
writes `user://frame_logs/frames_<date>.txt` (the newest 20 kept; Settings > Video > Troubleshooting > "Open frame
logs" opens the folder, whose path is shown there) and says so on the sticky note. The log starts
with a summary (percentiles, slow-frame counts, whether the graphics card or the CPU is the
bottleneck, how often the player's rat was drawn standing still), then the computer, renderer
and settings, the time per section, the hitches, the seconds and recent warnings. In the browser
build the file downloads instead. Players send this file in when they report stutter; read it
with section 6.2's `Prof` names (`m.*` match tick, `p.*` physics, `v.*` views and HUD, `fx.*`
event handlers, `sprite.*` rat sheets). Test `frame_recorder`; `stutter_hunt` with `RECORD=1`
makes one from a bot match.

**Sound caps**: `Sfx.allowed(sound, stream, now_ms)` drops a repeat of the same sound within
`COOLDOWN` (0.05 s) and a fourth copy while `VOICES` (3) are still playing (`Sfx.dropped` counts
them), so sentry volleys, TNT chains and Class Roulette cannot stack dozens of voices.

Measurements, findings and what is still open: `docs/PERF_AUDIT.md`.

### 4.4 Shaders (`assets/shaders/`)

| Shader | Used for |
|---|---|
| `terrain.gdshader` / `terrain_lite` / `terrain_smooth` | Terrain per look. All read neighbours from the mesh (`UV2`), never a texture of the grid. Papercraft: corrugation on cut faces is one parallax step (no ray march), cut lines and detail fade by 38 blocks (`near_grid`). Lite and Smooth (and so Potato): `ink_edge` draws an inked cut edge from the open-beside bits in `UV2.y` (`ink` = `Graphics.INK`, 0 with the `terrain_grid` switch off; `ink_width`) |
| `paper_water.gdshader` / `water_lite` / `water_smooth` | Water and cellophane per look |
| `paper_card.gdshader` / `card_lite` / `card_smooth` | `PaperKit` materials for code-built models (machines, tools, gadgets, pickups); each lifts its colour by `saturation` 1.12 (the terrain's warm grade, done in the shader) |
| `paper_sky.gdshader` | The painted sky (`GameSession`) |
| `paper_sea.gdshader` | The sea round the set |
| `paper_flat.gdshader` | `PaperBackdrop` hills |
| `fx_hue.gdshader` | `FxSprite` recolouring |
| `rat_rim.gdshader` (new) | `RatSprite.material_override`: unshaded billboard (fixed-Y) cut-out with a warm rim light, strongest on the top edge; breathes (`breathe` = `RatSprite.breathe_amount()`, 0 with Reduced motion, about `foot_y`, the card's bottom edge; never on the origami fold) and leans into a run (`lean`, set every frame by `RatSprite._paper` from `lean_for(rat.vel, camera right)` on a spring, `LEAN_HZ` / `LEAN_DAMPING`; 0 off the floor and with Reduced motion). `RatSprite` sets uniform `tex` whenever the frame texture changes (`_rim.set_shader_parameter("tex", tex)`); `RIM_STRENGTH` 0.55. |
| `warm_rim_shell.gdshader` (new) | `next_pass` on loose cheese: an inside-out, 12% bigger warm shell. Built by `MatchView.cheese_material()`, cached per `PaperKit.look`. |
| `crumple.gdshader` (new) | `CrumpleView` (`scripts/match/crumple_view.gd`, a `MultiMeshInstance3D` owned by `MatchView`): one box skin per damaged block, cracked gate or blasted stash, `GROW` 1.0 (the box is the block; must match the shader's `GROW`; the shader pulls each vertex 0.2% toward the camera, `PULL`, so the skin never z-fights the face it lies on); a carved block's box hugs its remaining microvoxels (`cell_box`, refitted on `micro_changed`). The shader (`blend_mix`, unshaded, no depth write; never `blend_mul`, which darkens the whole block on the Vulkan renderers) draws only the folds, as a dark colour whose alpha is the crease darkness (below `FLOOR` 0.12 it is fully transparent; alpha is corrected when `OUTPUT_IS_SRGB` is false so the folds are equally deep on every renderer), from one of four hand-drawn crumpled-paper sheets packed into `assets/fx/crumple_sheets.png` (256 px, R..A = lightest..most crumpled, darkness stored, made by `tools/make_crumple_sheets.py SRC_DIR` from the source images `1.*`..`4.*`): `INSTANCE_CUSTOM.x` (the damage ratio the `"hit"` fx carries) x 3 picks and blends the sheets, strength rises 0.6 -> 0.95 with damage, and it fades out between 27 and 45 blocks; `.y` is a 0..1 per-cell seed that turns, mirrors and shifts each face's sheet. `dmg` and `seed` are `flat` varyings and face coordinates come from the MODEL-space normal, so the pattern is pinned to the block on all six faces; nothing animates. Dev shot `tests/dev/crumple_shot.tscn`. Fed by `MatchView` on `"hit"`, cleared on `"break"`, on any block change (`VoxelWorld.block_changed`) and by a White-Out splash (`clear_around`). Updated in place: each damaged cell owns one instance slot (`_slot` cell -> index, `_order` index -> cell); a new hit writes one slot, a cleared cell is swap-removed (the last slot moves into its place), and the buffer doubles from 64 when full; so a TNT blast never rebuilds the whole overlay. Replaces the old flat crack box. |
| `paper_flower.gdshader` | `PaperProps` flowers and tufts (`sway_material`, one per texture): fixed-Y billboard card, alpha scissor; the top sways on the stepped clock and bends away from up to 8 rats (`pushers`, fed each frame by `PaperProps.pushers_for`: nearest the camera, within `PUSH_RANGE` 30) |
| `paper_motes.gdshader` | `PaperMotes`: each instance origin is a 0-1 seed; drifts, wraps in a `box` (15) round the camera lifted by `lift`, shrinks at the box edge and near the lens, tumbles on twos; lit, no texture, no blending |
| `chalk.gdshader` | `ChalkView`: the Menagerie's day-phase chalk routes. Unshaded, vertex-coloured dashes, depth-tested (never seen through the ground); `fade` 0-1 scatters the strokes by `UV2` and thins them (blown chalk dust). |

`PaperKit.mat(color, kind, rim, grain)` returns a **cached, shared** `ShaderMaterial` keyed by its
arguments: **never change one in place** (`.duplicate()` first, as `cheese_material()` does).
`PaperKit.set_look` re-dresses every cached material when the Graphics level changes.

### 4.5 Rats, team colour, hats and Paper Stocks

- **World rats are cards cut from one shared sheet per class and view** (`RatSprite.card_sheet`,
  cached in `_cards`): the card's shader (`rat_rim.gdshader`) picks the frame (`frame_px`), swaps
  magenta for the team hue (`team_hue`, -1 = none) and draws the hat as a small separate layer
  (`hat_tex`, `hat_rect` from the sheet's head anchors, `card_hat` adds the Paper Stock edge).
  So there is no baked sheet per class x team x hat x stock in a match; changing hat or team
  only changes shader settings. The baked path (`sheet_texture`, `_frame`, `_bake`) remains for
  menus, the results screen and icons. Test: `rat_cards_shared`.
- `RatSprite` (`scripts/actors/rat_sprite.gd`, extends `Sprite3D`): presentation only. Sheets
  `assets/rats/<class>.png` (side), `<class>_front.png`, `<class>_back.png`; `CELL` 144 px, rows
  `ANIMS` (idle, run, jump, dig, attack, hurt, build, use, down). (README's "72x72" is out of date.)
  `maestro` uses the builder art.
- **Team colour keying:** any pixel with hue between `KEY_HUE_MIN` 0.76 and `KEY_HUE_MAX` 0.90
  (about 275-325 degrees, magenta) is recoloured to the team's hue (`UiKit.TEAM`) with its shading
  kept. **Keep every other part of rat and hat art out of that hue range.** In the Menagerie the
  colony wears magenta (`RatSprite.colony_magenta`; changing it clears the sheet caches).
- Hats: `Hats` (`scripts/actors/hats.gd`), `LIST`, `NAMES`, `UNLOCK` (career totals), art
  `assets/hats/<id>.png`. `Hats.dress(sheet, hat, cell, sheet_path, stock)` adds `ROOM` pixels
  above every frame and draws the hat on each frame's head.
- **Paper Stocks print on hat edges only.** `Hats.trimmed(id, stock)` calls
  `PaperStocks.edge(image, stock, KEY_HUE_MIN, KEY_HUE_MAX)`: the stock's pattern
  (`PaperStocks.texel`) is printed in a band `EDGE_BAND` 6 px in from the hat's outline, leaving
  the ink outline and team colour alone. **No hat = no trim**; the fur is never printed.
  `PaperStocks.LIST`, `NAMES`, `UNLOCK`, `SURFACE` (roughness / metallic).
- Wind-up Decoys copy `owner.hat` and `owner.stock` (`windup.gd`), so they pass for their owner.
- Online, hats and stocks arrive in the hello (`NetServer.on_hello` -> `Hats.clean`,
  `PaperStocks.clean`) and travel in snapshots (`"ha"`, `"pk"`).

### 4.6 First-person paw props

- `ViewModel` (`scripts/actors/view_model.gd`), a child of the controller's `Camera3D`: two paws,
  the Pump Gun and Tinker Wrench as two-handed models (`ToolModels`; the Wrench shows whenever it
  is equipped, in every mode, the Pump Gun only while the Menagerie is live; `RatSprite._update_held`
  shows the same in third person), and, for everything else,
  a prop in the right paw from `PawProps.make(it, team, paint_colour)`. Equip dip `EQUIP_TIME`
  0.22 s, swing / recoil on each action, walk bob, `PROP_SCALE` 0.62. First person only.
- `PawProps.KIND` (`scripts/actors/paw_props.gd`) maps every Tools / Blocks / Gizmos entry to a
  prop kind (`mallet`, `cube`, `gate`, `chisel`, `brush`, `pantograph`, `ladder`, `spring`,
  `wallspring`, `highway`, `conveyor`, `teleporter`, `zipline`, `grenade`, `tnt`, `tnt_crate`, `trap`,
  `sticky`, `pitfall`, `squeaker`, `cheese`, `windup`, `stash`, `cannon`, `crane`, `dozer`,
  `sentry`, `glue_sentry`, `stapler`, `paperweight`, `whiteout`, `fan`, `grabber`, `stickyhand`); `kind_of` returns "" for `pumpgun` / `wrench`, `"gadget"` (a folded box)
  for anything unlisted. `colour_of` gives cubes their block's colour. Test `paw_props` requires
  **every gizmo to have its own unique kind**. Block gizmos with a craft model (spring, wall
  spring, TNT crate, highway, trap, flypaper, squeaker, stash) are built by `PawProps._model`
  from the same `GizmoModels.boxes` parts as the placed block; flat pads are tipped up toward
  the camera. The cannon, crane and dozer work the same way: `MachineModels`
  (`scripts/world/machine_models.gd`) holds their [min, max, colour] box lists, `ContraptionView._build`
  merges each into one mesh in the world, and `PawProps._boxes` shrinks the same lists into the paw.
- **Beani's picoCAD models** (`PicoModels`, `scripts/actors/pico_models.gd`): the bonk mallet, the cheese (Cheese Decoy
  in the paw, loose cheese, the stack on a rat's or a machine's back, bank chips), White-Out (`Cola
  Can`), Grape Jam (`Green Cola Can`), both also in flight, and the Rat Knight Shield (`Templar
  Shield`). To change one, export it from picoCAD 2 as GLTF over the files in `assets/models/`
  (.gltf, .bin and .png, same names). To swap the two cans, swap `WHITEOUT` and `JAM`. `mesh(model,
  height)` turns, centres and scales evenly; heights are those of the items they replaced. Not
  changed: the mallet other rats hold, cheese and decoy blocks, the Cheese Wheel, Moon Cheese, the raised-shield
  glow. They are drawn plain, as in the picture (`pico_plain.gdshader`; Beani's pick of 44 looks,
  2026-12-27: the rest are on the branch `pico-models`). Test `pico_models`, rig `pico_shot`.
  Their icons (mallet, cheese, decoy, White-Out, Grape Jam, shield) are still pictures of the textured models, 128x128
  files in `assets/icons/` taken by the rig `model_icons` (run it again after changing a model, then `--import`); delete
  one (and its `.import`) and the old icon from the sheet is back. They are shrunk smoothly and the pixel icons stay
  crisp: set an icon with `Icons.put` / `Icons.sprite`, or take the filter from `Icons.filter`.
  `tools/pico_build.sh` makes a Windows build.
- **Worn gear in the left paw** (`ViewModel._update_gear`): the gear you carry (Tab / X) shows as
  its own `PawProps` model in the left paw, each improvised from office and art supplies
  (`jetpack` glue sticks rubber-banded to a cereal-box scrap with tissue-paper flames, `bubbles`
  eraser soles and a pipe-cleaner wand, `magnet` horseshoe taped to a pencil with paperclips stuck
  on, `shroombag` stapled lunch bag with a crayon doodle, `gloves` dish glove with paperclip hooks
  and a twine coil, `glider` lined notebook-paper plane; `shield` is a picoCAD model, see above).
  `_face_you` turns the decorated side toward the camera, `GEAR_SCALE` 0.5. It is hidden while the
  Pump Gun is out or the paws are full, and pops on use (`gear_pop`: dip, snap, settle over
  `GEAR_POP` 0.42 s). Gear is never drawn on the rat body. Rig `tests/dev/gear_shot.tscn`.

### 4.7 Squeak Ping, emotes, career, results ribbons

- **Pings** (`scripts/match/pings.gd`, `Pings`): `QUICK` priority (enemy, trap, cheese, defend,
  escort, go), `WHEEL` (build, raid, stash, squeak, defend, escort), `TEXT`, `ICON`, `COLOR`. Pins
  are `Match.markers` entries with a `ping` kind, so they travel in snapshots. Limits
  `PING_MAX_BURST` 3 per `PING_WINDOW_S` 5, then hoarse `PING_COOLDOWN_S` 3; pin
  `PING_PIN_TIME` 6 s. Input: `CommsInput` (tap vs hold, `INPUT_TAP_MAX_S`, `INPUT_WHEEL_HOLD_S`);
  wheel `CommsWheel`; world pins `PingView`.
- **Emotes:** `Match.EMOTES` = cheer, dance, taunt, flop, flip (`EMOTE_TIME` 1.6 s);
  `Match.emote_ok` (carrying cheese: only cheer or taunt). Animation map `RatSprite.EMOTE_ANIM`;
  names `CommsWheel.EMOTE_NAMES`; results screen keys `ResultsScreen.EMOTE_KEYS` (W A S D Space).
  Bonked mid-emote: `EMOTE_BONK_KNOCK` 1.25.
- **Career** (`scripts/core/career.gd`): `user://career.cfg`, `KEYS` games, wins, cheese, scrap,
  machines, bonks, placed; `ACHIEVEMENTS` (12); also per-class stars and hint uses. Lobby and
  tutorial games don't count.
- **Silly Ribbons** - the evaluator is `Ribbons.award(rats)` in `scripts/match/ribbons.gd`.
  `Ribbons.LIST` rows are `[id, counter, threshold, TITLE, blurb]` in priority order; each ribbon
  goes to the qualifying rat with the highest count that has no ribbon yet (one per rat;
  `tunnel` also requires nothing banked). Counters are kept by the authority with
  `Match.count(rat, key, n)` into `Rat.rib`. `Match._award_ribbons` runs on `won` (not on a
  replica, lobby or Free Build); `ribbons_packed()` / `apply_ribbons()` send them to clients;
  `ResultsScreen` shows `Ribbons.title` / `Ribbons.blurb`.

### 4.9 Spectator camera and admin panel

**Spectator camera** (`scripts/actors/spectator_cam.gd`, `SpectatorCam`, held by
`PlayerController.spec`). Presentation only: it moves `ctl.cam`, never the rat (while
`spec.active()`, `_physics_process` zeroes the rat's wish and `_unhandled_input` routes to
`_spectate_event`). Modes `""`, `"follow"` (orbit `SpectatorCam.FOLLOW_DIST` 4.5; if blocked, a
chase view along the rat's back, then its eyes via `_spec_show`, which hides that sprite),
`"eyes"` (first person: the camera at `draw_pos() + EYES_HEIGHT`, hides that sprite via
`_spec_show`; `SpectatorCam.eyes_angles` smooths the rat's `yaw` and turns the head by the change
in the controller's own `yaw` / `pitch`, up to `EYES_TURN`, drifting back after `EYES_SETTLE`;
the rat's aim pitch isn't sent, so it rests at `EYES_PITCH`), `"free"` (`SpectatorCam.fly`,
`SPEEDS` 2..32, `FAST` x3, kept within `MARGIN` 24 of the map). `spec.watching()` = follow or
eyes; V (`camera_toggle`) while watching calls `ctl.swap_watch_view()` (keeps `spec.auto`).
API: `ctl.spectate(mode)`, `ctl.cycle_spectate()` (F6, action `spectate`: "" > follow > eyes >
free > ""), `ctl.follow(rat_id)`,
`ctl.can_free_cam()` (= `not m.replica or rat.is_admin`; others follow teammates only),
`_auto_spectate()` (Menagerie `downed`: follows a teammate, `spec.auto`). `ViewModel` hides
while spectating. Pause > Spectate opens `SpectatePanel` (`open_dialog("spectate")`: buttons
`View_follow`, `View_eyes`, `View_free`, `View_back`). The HUD's `_sync_spectate()` draws a sticky note under the scoreboard
(`_spec_tag`). `Hud.hud_hidden` (F1, action `hide_hud`) hides the CanvasLayer unless a dialog is
open; `GameSession` hides name tags with it. Tests `spectator_cam`, `spectate_first_person`, smoke
(the Spectate card); screenshots
`tests/dev/admin_shot.tscn`.

**Admin powers** (`scripts/net/admin.gd`, `AdminTools`, all static, run on the authority).
`AdminTools.OPS`: `login`, `kick`, `ban`, `unban_all`, `team`, `home`, `end`, `bots`, `say`,
`grant`, `rulez` (owner only: change the Rulez in the lobby or mid-match, 2.11c4).
`is_owner(m, rat)`: offline / the host's rat always; remote players only if `Net.owners.has(net_peer)`
(set by a password login, never by `grant`); a client reads `rat.is_owner` (private packet key
`"ow"`). `is_admin(m, rat)`: offline / the host's rat (`net_peer == 0`) always; remote players
if `Net.admins.has(net_peer)`; a client reads `rat.is_admin` (private packet key `"ad"`).
`request()` sends `m.remote.act("admin", [op, target, text])` from a client, else calls `run()`.
`NetServer.on_act("admin")` type-checks and calls `run()` for that player's own rat, so `run()`
is the only gate. State on the `Net` autoload (survives rounds, cleared by `Net.close()`):
`admins` (peer -> true), `banned` (address -> name; `NetServer.on_hello` refuses them),
`admin_password`, `_admin_fails` (5 -> `drop_peer`). `Net.peer_address(id)` for ENet and
WebSocket. `Match.bots_paused` stops `BotBrain.think` and zeroes bot input. `switch_team()`
releases machines / grips, drops cheese, flips `team` and respawns. `end_match()` refuses a
tie and the Menagerie / lobby / Free Build. Slow motion is `Engine.time_scale` (offline only;
`GameSession._exit_tree` resets it). UI: `scripts/ui/admin_panel.gd` (`AdminPanel.fill`, dialog
kind `"admin"`, F7 action `admin_panel`, Pause > Admin). Test `admin_tools`.

### 4.9b Debug menu (`scripts/match/debug_tools.gd`, `DebugTools`; `scripts/ui/debug_panel.gd`, `DebugPanel`)

- F2 (action `debug_menu`), Pause > Debug (`DebugMenu`), hud dialog kind `"debug"`.
- **`DebugTools.can(m, rat)` is the only gate**, and every action checks it: the host's own rat (offline: you), in Free Build
  or once `Match.debug_on`. Never a replica, an admin, the lobby or the tutorial. There is no network act for any of it.
- The code (`CheatCode`) in a match: `Hud._input` > `enter_debug_code()` > `DebugTools.unlock()`. It swallows keys only from the
  5th press on, since the first ones are class abilities on a D-pad.
- Match state: `debug_on`, `debug_safe` (rat id; `DebugTools.protect()` each tick, and `try_bonk`), `machines_paused`
  (`menagerie.step` is skipped), and the admin panel's `bots_paused`.
- Spawning is `Sandbox.use()` with a longer reach; a new `"pickup"`, `"event"` or `"mob"` Sandbox item shows up by itself.
- Jumping: `DebugTools.jump()` > `Hud.jump_requested` > `GameSession.jump_requested` > `Main.start_match`. The settings
  carry `"debug": true`, so the menu stays open; a rematch drops it.
- `GameSession` skips career, best delivery and best night while `debug_on`.
- A new tool: a static func in `DebugTools` that checks `can()`, and a button on a `DebugPanel` card.
- Tests `debug_tools`, `debug_menu`; the real flow with pictures `tests/dev/debug_shot.tscn` (`OUT`, run with `--fixed-fps 60`).

### 4.8 Sound and music

**Paw pats and button clicks** (tech audit round three): `Footsteps` (`scripts/match/footsteps.gd`,
owned by `MatchView` as `_steps`) plays a step every `STRIDE` 0.9 blocks a rat walks on the floor,
judged from its position since the last frame (so remote rats on a client step too), for your rat
and the `OTHERS` 2 nearest within `REACH` 12; `surface(id)` maps the block under the paws to one of
`SURFACES` (dirt, grass, stone, wood, metal, crystal, card, squish; unlisted and new blocks are
card) and plays `step_<surface>_N`, trimmed by `SURFACE_GAIN`. New block: add it to the `match`
in `surface()` if card is wrong for it. `Sfx` hooks `SceneTree.node_added`: every `BaseButton` plays `ui_click` when pressed,
unless it has the meta `no_click`. **Out of puff**: `Rat.winded_tries` counts dash and
double-jump presses refused for stamina (it changes nothing else); `Hud._sync_center` sees it go
up and calls `StaminaBar.nudge()` (shows the bar, a 0.32 s shake drawn with `draw_set_transform`,
none with Reduced motion) and plays `stamina_empty`, at most once every 0.35 s. **Cheese
landing**: `CheeseLanding` (`scripts/match/cheese_landing.gd`, `MatchView._landing`) watches each
plain loose cheese's height; a fall of `MIN_FALL` 0.4+ that ends on solid ground plays
`cheese_drop` and squashes the pickup (`squash(uid, dt)`, `SQUASH_TIME` 0.32 s, none with Reduced
motion); `forget(uid)` when the pickup goes. **Ambience**: `Ambience`
(`scripts/match/ambience.gd`, made by `GameSession` beside `PaperMotes`) loops `amb_surface` and
`amb_cave` (`looping()` sets a copy of each `AudioStreamWAV` to `LOOP_FORWARD`) on the SFX bus and,
every 0.25 s, crossfades them (equal power, `gains(u)`) by how far the camera's rat is under
`VoxelWorld.surface_y` (`depth_mix`, all cave at `DEPTH_FULL` 4). All synthesised
by `tools/make_sfx.py`.

`Sfx` playlists: `TITLE_THEME`, `GAME_PLAYLIST`, `DAY_PLAYLIST`, `NIGHT_PLAYLIST` (Menagerie).
**Song picker, Loop, Shuffle** (Sound settings): `Config` keys `music_song` ("" = the game
chooses, or a path in `Sfx.SONGS`), `music_loop` (the playing song repeats when it ends; Next song
still skips) and `music_shuffle` (next song at random, never the same twice in a row). The game
asks with `play_playlist(paths)` (kept as `_wanted`); `Sfx._order(wanted)` builds what actually
plays (`_playlist`): the picked song then every other song, or `_wanted`, shuffled if asked. A
picked song plays in menus and matches alike, and the Menagerie's day/night switch doesn't
restart it. `SettingsPanel._store` calls `Sfx.apply_music_settings()`; the Now playing card
follows `Sfx.track_changed`. Test: `music_pick_loop_shuffle`.
Buses `Music` and `SFX` come from `res://default_bus_layout.tres`. Block break / dig sounds:
`MatchView._material_sound(id)`. Placeholder sound list: `docs/SOUND_LIST.md`.

---

## 5. "How to add ..." recipes

Every recipe ends the same way: register any new `test_*` func in `tests/test_runner.gd`
`_ready()`, run the affected tests with `BW_TEST=...`, then the smoke test, then update the
relevant doc and `CHANGELOG.md`.

### 5.1 A placeable Block or Gizmo (a block-id gadget)

1. **Block id** - `scripts/world/blocks.gd`: add the name to the `enum` and a row to `DEFS` at
   the **same position**. Append before `COUNT` (after `SENTRY_GLUE`); inserting in the middle
   shifts every later id and breaks saved maps. Set `drop` to `"item:<id>"` so digging it gives it
   back. Team-coloured pair? Add both ids, an `is_*`/team helper like `is_squeaker`, and a case in
   `Blocks.rotate180` (map mirroring) and `solid_for` if team-dependent.
2. **Shop and names** - `scripts/match/class_defs.gd`: a `SHOP` row (`kind: "gadget"`, `qty`,
   `cost`, optional `max`, `menagerie`, `desc` with `{place}`-style tokens), add the id to
   `GADGETS` and `GADGET_NAME`, and a case in `gadget_block(id, team, facing)`. Optional:
   `GATE_GADGETS` (and `Blocks.GATE_GADGETS`), a class `kit`, a `discount`.
3. **Pocket** - `PlayerController.GIZMOS` (or `BLOCKS`); the list order is the flip order. This
   alone puts it in the HUD pocket, the Pack and the Workshop's Gizmos chip (via
   `shop_category`). Optional: `DEFAULT_STARS`, `Hud.RECOMMENDED`.
4. **Rules** - `Match.try_place_gadget` handles a plain block; add special cases there (or in
   `try_use_equipped` for thrown / marching things) and any per-cell state (see `trap_owner`,
   `squeaks`, `tele_*`) plus `index_world()` / `_on_block_changed` upkeep. If it is a trap, add it
   to `Match.TRAP_GADGETS` and make `BotPath.enemy_trap` avoid it.
5. **Look** - follow `docs/STYLE_GUIDE.md` (craft materials, three-beat juice, Potato budget).
   `ChunkMesher.paper_code(id)` (test `paper_gadgets` wants a craft material); a craft model as
   tagged boxes in `GizmoModels.boxes` (plus the id in `GizmoModels.has`; test `gizmo_style`
   checks it stays in its block) or a model in `ContraptionView`; juice in `GizmoJuice.on_fx`; sound in `MatchView._material_sound`; first-person
   prop: `PawProps.KIND[id]` **plus** a builder func and a `match` case in `PawProps.make` (a
   unique kind, or `test_paw_props` fails).
6. **Icon** - add the id to `tools/make_icons.py` and regenerate `assets/icons/icons.png` +
   `scripts/ui/icon_sheet.gd` (`IconSheet.IDS`), or drop a single `assets/icons/<id>.png`
   override (`Icons.tex` prefers it).
7. **Net** - block changes sync automatically (`NetServer._on_block`). New per-cell state or
   anything that moves needs `NetServer._snapshot` + `NetClient.on_snap`. A new request needs the
   `if remote != null:` forward and a typed case in `NetServer.on_act`. **Bump `Net.PROTOCOL`**
   (block ids changed).
8. **Tests** - add the id to the role lists in `test_smart_pockets` and the Gizmos list in
   `test_workshop_categories`; `test_paw_props` and `test_paper_gadgets` cover the look; add a
   rules test. Check it in `tests/dev/gadget_shot.tscn`. Update `docs/BALANCE.md`,
   `docs/GAME_DESIGN.md`, `docs/CONTROLS.md` pocket table if needed.

A new **building material** (like ice) also needs `ClassDefs.MATS` / `MAT_BLOCK`,
`Config.STASH_KEYS`, `Blocks.mat_of` and `PlayerController.BLOCKS`.

### 5.2 Gear

1. `ClassDefs.SHOP` row with `kind: "gear"` and `ClassDefs.GEAR[id] = "Name"` (gear never enters
   a pocket; `test_smart_pockets` checks that).
2. Behaviour: `Rat` reacts to `gear_pressed` in its step (`scripts/actors/rat.gd`, around the
   jetpack / bubbles / glider / shield block); `PlayerController._gear_press` for special presses
   (gloves, shroombag, glider). Hold-to-use gear: see `_gear_key`.
3. State that must reach the server from a client's own rat: a flag bit in the input packet
   (`NetServer.on_input`, e.g. `glider_open` is bit 32). If it changes how high or far a rat can
   move, teach `AntiCheat` (`scripts/net/anti_cheat.gd`, see the `jet` / `glide` limits) or honest
   players will be corrected.
4. HUD: the gear coaster state in `hud.gd` (the `cooling` / `lit` logic) and an icon. Third-person
   look in `RatSprite` (`_update_plane` for the glider), sound and effects via `Match.fx`.
5. Tests: a `test_<gear>` case; `workshop_categories` will list it under Gear.

### 5.3 Class or ability

1. `ClassDefs.CLASSES[id]` (`name`, `speed`, `stamina`, `carry`, `brush`, `water`, `dig`,
   `power`, `remote_shop`, `fly`, `blurb`, `abilities` `[[id, label, cooldown, stamina]]`, `kit`,
   optional `discount`) and `ClassDefs.ORDER`. **Watch out:** `ClassDefs.ORDER[... % 4]` is
   hard-coded in `game_session.gd` (bot spawns) and `dedicated_server.gd`.
2. A new ability id: a `match` case in `Match.use_ability` (helpers like `_ab_superdig`,
   `_ab_patch`, `_ab_detonate`, `_ab_marker`), an icon in `IconSheet.IDS` (abilities use their id).
3. Art: `assets/rats/<id>.png`, `<id>_front.png`, `<id>_back.png` (`RatSprite.sheet_path`; 144 px
   cells, rows `ANIMS`, team colour in magenta).
4. `PlayerController.DEFAULT_STARS[id]`, `Hud.RECOMMENDED[id]`. Menus and the server's hello check
   iterate `ClassDefs.ORDER` already.
5. Tests: `class_abilities`, `class_permissions`, `ability_cooldowns`; docs `GAME_DESIGN.md`
   "Classes", `BALANCE.md` "Classes".

### 5.4 A match rule (Rulez; what used to be an Extra or Modifier)

1. `scripts/match/rulez.gd`: add a row to `Rulez.DEFS` (`id`, `tab`, `name`, `kind`, `def`, `opts`
   for a choice, `unit` / `zero` for a slider, `blurb`, and `"when": "start"` if it can only count
   when a match starts). The Rulez screen, saved presets, the remembered choice, the lobby line
   and the network all pick it up; old preset files keep working because they store only overrides.
   The default must be the game as it is today.
2. A slider's `[lowest, highest, step]` goes in `Config.RULEZ_RANGE` (the balance chart's "Rulez
   sliders" table reads it; `rulez_model` fails if a slider has no range). Other numbers go in
   `Config` and in the "Rulez" section of `tools/balance_sheet.py`.
3. Act where it applies by reading `m.rulez[id]` (or a small helper on `Match` like `knockback()`)
   every time, not once at setup: the owner can change the rules while the match runs
   (`Match.set_rulez`). A per-rat number is set in `Match.apply_modifiers`.
   Timed events live in `ExtrasSystem.step` or their own system and should multiply their random
   gaps by `m.event_gap()`. If the rule changes how rats move, make sure `AntiCheat` reads the same
   number (it uses the rat's own scales) and add a case to `rulez_wide_rules` at both ends of the
   slider.
4. An old-style id (`m.has_mutator(id)`) is only needed for code that already checks one: then add
   the id to `Mutators` and to `Rulez.LEGACY`.
5. Prefer plain block changes, `fx` and `toast`: then clients follow with nothing new on the wire.
   The match-start note is the single `RULEZ: ...` line in `hud.gd`; don't add a separate intro toast.
6. Tests: `rulez_model` checks every row has a valid default and a blurb; add what the rule does to
   `rulez_presets` or its own test. Docs: `GAME_DESIGN.md` "Rulez", regenerate `BALANCE.md`.

### 5.5 Themed arena

Follow `docs/ARENAS.md` "Adding an arena": a `scripts/world/arenas/<id>.gd` extending `ArenaKit`
with `build()` (team 0's half, `x < 64`; `base_pocket`, `den`, `nest`, `bedding`, `gnaw_hole`,
`wire`, `curio`, `record_den`; randomness only from `rng` / `pick` / `pick_n`), then an entry
`[id, name, preload(...)]` in `Arenas.LIST`. The map dropdown, `Arenas.ids()` and every arena test
(`arenas_fair_and_connected`, `arenas_menagerie_both_bases`, `arenas_carriers_get_home`,
`arenas_riches_and_caves`, `arenas_rat_secrets`, `arena_cave_networks`,
`arena_microvoxel_props`, `arena_moon_pads`, `map_gizmo_arenas`) pick it up (pre-built gizmos: the
`mg_*` calls, see 2.11c4, and two tags in `Arenas.SPOTLIGHT`); `arenas_fair_and_connected` also
checks the core count (`Arenas.core_ids().size()`), and the smoke test the dropdown. Leave the column at
(63, 63) open to the sky; name the arena's own drains or holes in `cave_links()`; give it a
biome mix in `ArenaKit.BIOME_WEIGHTS`. Check with `arena_check`, `arena_secrets`, `arena_stats`
and `arena_shot` (`ARENA=<id>`); add camera views to `arena_shot.gd` `VIEWS`.
**Map-pack arena:** extend `PackArena` in `scripts/world/arenas/pack/<id>.gd`, add its ten
props to a `scripts/world/props/pack_props_NN.gd` (`DEFS` shapes + `SETS[id]`; a new file goes
in `PackProps.BATCHES`), register it in `Arenas.LIST` after the core arenas, call
`dress_set()` then `burrow_dens()`, and run `pack_props` and `BW_PACK=<id>` `pack_arenas`
(`docs/ARENAS.md` "The map pack"). Forced modifiers go in `Arenas.RULES`.
**Carved prop:** sculpt it in `MicroProps.sculpt` (a `Canvas` of 7x7x7 cells per block), add
`[title, size]` to `MicroProps.LIST` (keep it within 9 x 9 x 9), and place it with `dress`;
`microvoxel_prop_library` and `arena_microvoxel_props` cover it.

### 5.6 Cosmetics

- **Hat:** art `assets/hats/<id>.png` (up to 24 x 22, facing you, magenta = team colour;
  `tools/make_hats.py` draws placeholders); append the id to `Hats.LIST`, add `Hats.NAMES[id]`,
  and `Hats.UNLOCK[id]` (career totals) unless free. Bots pick from `Hats.LIST` too. Test `hats`,
  `career_and_hat_unlocks`.
- **Paper Stock:** append to `PaperStocks.LIST`, add `NAMES`, `UNLOCK` (career keys: games,
  cheese, scrap, placed, bonks, machines), `SURFACE`, and a `match` case in
  `PaperStocks.texel(id, x, y)` drawing its `TILE` (32 px) pattern. Test `paper_stocks`.
- **Emote:** append to `Match.EMOTES`, add `RatSprite.EMOTE_ANIM[id]`, `CommsWheel.EMOTE_NAMES[id]`,
  `ResultsScreen.EMOTE_NAMES` and its drawing in `ResultsScreen` (the `match` on the emote
  around line 475), and a key in `ResultsScreen.EMOTE_KEYS` if it should have one. The wheel
  (`CommsInput`), the Customize Rat EMOTES tab and `NetClient._apply_emotes` iterate
  `Match.EMOTES`. Mind `emote_ok` for which emotes are allowed with cheese. Test
  `squeak_pings_and_emotes`, `results_stats_and_emotes`.

### 5.7 Results ribbon

1. A row in `Ribbons.LIST` at the right priority: `[id, counter, threshold, "TITLE", "blurb %d"]`.
2. Count it during play with `m.count(rat, "<counter>", n)` at the right rule (authority only;
   `count` ignores replicas, the lobby and finished matches).
3. Special qualification (like `tunnel`) goes in `Ribbons.qualifies`.
4. Nothing else: awarding, the network (`ribbons_packed` / `apply_ribbons`) and the results card
   are generic. Test `ribbons`; table in `docs/CONTROLS.md` "Silly Ribbons".

### 5.8 A tuning constant, a setting, a key

- Tuning: a `const` in `scripts/core/config.gd` with a comment; list it in `docs/BALANCE.md`.
- Setting: a key in `Config.DEFAULTS`, UI in `SettingsPanel`, read with `Config.get_value`;
  on the Video page, set `_into` to the card it belongs in (Display, Graphics, Camera & comfort,
  On-screen help, or the folded `troubleshooting` box) and give `_check` / `_slider_row` /
  `_choice_row` a short name plus a one-line `hint` (shown muted under it) rather than a long label;
  listen to `Config.setting_changed` for live changes. If a default changes for existing
  players, migrate like `auto_sprint` (bump `SETTINGS_VERSION`).
- Key: add it to `Inputs.KEYS` only (plus `PAD` / `PAD_REMAP` / `PAD_LABELS` for a controller
  button). The rebinding UI and conflict check pick it up.

---

## 6. Critical invariants, gotchas and current status

### 6.1 Branches and git

- **Newest branch: `claude/project-thread-gn28ci`** (2026-12-30, `Net.PROTOCOL` 42): everything so
  far in one place. `a3-sauce` > `overnight` > `one-page` > `design-fixes` > `pico-models` (its
  plain look: `claude/project-thread-k82ixu-icons`), plus the debug menu (PR 2, 4.9b) and the level
  editor (PR 3, 2.11j2). Not in it: `itch-assets` (an art swap), `balance/phase1-tweaks` (turned
  down) and `a1-mobile` (touch controls and Android, cut from much older code). `main` is unchanged.
- **Before that: `a3-sauce`** (rebuilt 2026-12-20, version 2.5.0, `Net.PROTOCOL` 40): `main`
  (`a2ec554`) plus every finished branch, merged for one playtest: the tech-audit look pass (PR 1,
  `claude/project-thread-7l7gnx`), the Digger shaft fix (`claude/project-thread-1j2uh8`), Ant Farm
  replays and the highlight reel (`claude/project-thread-b0vt3a`), map gizmos and eight arenas
  (`claude/project-thread-lxg3xm`), tutorial and HUD notes (`claude/project-thread-s6d5k8`) and
  Steam friends (`feat/steam-friends`). The replay and map-gizmo branches each took protocol 39 on
  their own; together they are 40. Before the rebuild `a3-sauce` was `f1475eb` (an ancestor of
  `main`, so this was a fast-forward plus merges). `main` is not changed until the playtest is in.
- **`feat/steam-friends`** (cut from `a3-sauce` at `f1475eb`, 2026-12-17): Steam hosting for friends
  and invites (2.13 "Steam friends"), brought up to date with `main` (2.4.1) on 2026-12-19, with GodotSteam 4.24 committed in `addons/godotsteam/`. Kept off `main` until it has been tried with a live Steam client.
- **`exp/papercraft-juice-pass`** (cut at `f1475eb`, 2026-12-18): the camera-feel pass (CamFeel,
  the press buffer, Diorama blur). Not merged anywhere yet.
- **`main` and `a1-sauce` were fast-forwarded to `a3-sauce` (`f1475eb`, version 2.4.0) on
  2026-12-17 / 18** at the user's request; `a1-sauce` was `814111c` before. The notes below about
  `a1-sauce` and `main` describe them before that.
- **`a1-sauce`** was the last fully playtested branch and was kept as it was (`Net.PROTOCOL` 25 since the 2026-12-13 feature pass). On 2026-12-12 `printer2` was merged in
  (a fast-forward, so `a1-sauce` and `printer2` held the same commit at that point). It now has
  everything: `feat/capture-the-cheese` and `feat/cheese-express` (cut from
  `feat/paper-office-ui-theme` at `2f35e57`), `feat/menagerie-chalk-pathing` (chalk pathing,
  Paperweight, White-Out, crumple overlay, Stapler Sentry, Magnet), `feat/celestial-moon-cheese`,
  `chore/fast-check-gate`, then `printer` (printer teleporters, the style pass, transport gizmos,
  the Clothespin Zip-Line, the Showroom, the Free Build Sandbox) and `printer2` (the fixes in
  `docs/CODE_REVIEW_PRINTER.md`, bots that spare and ride their team's builds, the "knowing what
  to do" Phases A-F).
- **`printer`** (`Net.PROTOCOL` 23) and **`printer2`** stay on origin as they were; new work goes on
  `a1-sauce`. `feat/clothespin-zipline` (where the Zip-Line was first built, `Net.PROTOCOL` 21) is
  in `a1-sauce` through `printer`.
- `origin/main` is at `119f2d9` "Windows build: stamp version 2.3.0" - the v2.3.0 exe build - and
  is behind the working branch. The local `main` ref in this clone is older still (`d92fd47`);
  fetch before comparing.
- `legacy-build` (backup of the old main) exists **on origin only** (`69c17cf`), not as a local
  branch in this clone.
- **Do not push to `main` unless the user asks.**
- Commit style (see `git log`): a short plain-English subject, often with an area prefix
  ("Menagerie: ...", "Smoke: ...", "Docs: ..."), a blank line, a short body, then the attribution
  lines `Co-Authored-By: ...` and `Claude-Session: ...` as given by the current session.
- At each milestone update this guide, `CHANGELOG.md` and any doc the change touches, in the same
  commit (`CLAUDE.md`).

### 6.2 Gotchas

- **One physics for everything a gizmo moves** (so contraptions are predictable): rats, bots and
  machines (`Automaton extends Rat`) and loose pickups (cheese, Moon Cheese, scrap) share the same
  numbers and helpers. Change them in one place only:
  - gravity `Rat.GRAVITY * m.gravity()` (`Match.loose_gravity()`), fall cap `Config.MAX_FALL_SPEED`;
  - springs `Rat.spring_launch`, Angle Springs `Rat.angle_launch`, wall springs `Rat.wall_kick`
    (`WALL_SPRING_SPEED`, `WALL_SPRING_HOP`), Super Springs `Match.spring_scale()`. **These throws
    are fixed**: they never add the speed a thing arrived with, an Angle Spring throws from the
    middle of its square (rats and cheese are centred on it), and a thrown rat or cheese that hits
    the side of a spring goes up onto it (`Rat._onto_spring`, `Match._onto_spring`). That is what
    keeps everything on the chalk path (`GizmoArcs`) and lets a chain of springs set on the chalk
    rings work; `gizmo_chain_follows_chalk` guards it. Don't add incoming speed back;
  - belts `CONVEYOR_SPEED` / `CONVEYOR_GRIP`, ice `ICE_GLIDE` at any speed when not steering;
  - belt pull (`Match._belt_magnet`): loose cheese, plain or Moon, lying within
    `CHEESE_BELT_REACH` (1 block) of a belt in its own layer drifts onto it (`CHEESE_BELT_PULL`,
    `CHEESE_BELT_ACCEL`), from the belt's sides only (off either end is a gap in a line, which
    stays a gap: `abandoned_lines_work`); never while thrown or falling, never through a wall;
    scrap is not pulled;
  - fans `RubeSystem.carry_at`; a catapult throw `rube.clip_launch`.
  - A gizmo's throw sets `rat.flung` (it coasts in the air with no drag unless steering), as
    every launcher does, the rat cannon included. Nothing is flung by standing next to a spring:
    a pickup that rolls into its side hops on top (`Match._onto_spring`) and bounces, as a rat
    steps up.
  - Deliberate exceptions: the Giant Cheese Wheel is heavy (weaker springs), the Scissor Grabber
    takes only cheese, the Sticky Hand treats rats and cheese differently, highways speed only
    running rats, and Mobile TNT / impulse grenades are grid-stepped siege things.
  - Test `same_gizmo_physics` checks a rat, a dazed machine, a cheese and a Moon Cheese side by
    side on each gizmo and on ice; the chalk arcs (`GizmoArcs`) draw one path for all of them.
- **Rules added on `printer2`** (see `docs/CODE_REVIEW_PRINTER.md`):
  - Bots never break, dig out or build over their teammates' work: ask `m.bot_spares(cell, team)`,
    never `built_by_team` alone (it misses supports, pins, machines and sentries). A new way for
    a player to put something in the world calls `_mark_placed(rat, cell)` after `set_block`.
  - Anything that moves a rat to base calls `zip.dismount(rat)` first. Zip rider rules are
    checked every tick (`_step_line`), not only at boarding.
  - Pins jam at a block across the twine (`ZiplineSystem._blocked`).
  - A line cap of `ZIP_MAX_LINES` / `ZIP_MAX_LINES_FREE` per rat.
  - Arms and fans treat a Team Gate as a wall: use `RubeSystem.walled(world, c)`, never raw
    `Blocks.SOLID`.
  - Rising loose cheese stops under a solid cell (`_step_pickups`).
  - Held cheese (`p.rig`) is skipped by cannons and blasts.
  - Every gizmo touch clears a skid (`CheeseExpress.touch` / `touch_belt`).
  - Cheese never slides on ground (2026-12-19): in `_step_pickups`, `Match.is_cheese(kind)` on a
    non-ice floor sets the grip to infinity (stops dead); a belt magnet or a fan stream
    (`blown`) still sets the speed. Test `cheese_no_slide`.
  - An Express pickup with a fade running has a sixth snapshot field (`moon_idle`).
  - An Express cheese still for `EXPRESS_STALL` is `CheeseExpress.stalled`: bots stop guarding
    it and may carry it home.
  - Things that warn may grow, never speed up (`WindKeyView.SPIN_MAX`).
  - `BotPath` has a `"zip"` move (friendly lines only, not when `heavy`), and `BotBrain` hands
    control to the line while `rat.zip >= 0`.
- **Draw rats at `Rat.draw_pos()`, move them with `position`.** Physics ticks at 60 Hz with no
  engine interpolation; the screen often runs faster. `Match._tick` keeps each rat's last
  position (`prev_pos`) and whether this game's ticks move it (`smooth_draw`: the authority's own
  and bots' rats, a client's own predicted rat; not rats moved by network packets).
  `draw_pos()` blends the two by `Engine.get_physics_interpolation_fraction()` and snaps on a jump
  of more than 3 blocks. Anything that draws at or follows a rat (sprite, camera, spectator
  camera, blob shadow, carried wheel) uses `draw_pos()`; gameplay, sight and sync keep using
  `position`. Drawing at `position` makes rats stutter (on a 144 Hz screen 58% of frames showed a
  running rat standing still).
- **Rat sprite sheets are made off the main thread mid-match** (menus and icons; world rats read
  the shared class sheets, `RatSprite.card_jobs`, read during loading). Baking one (load,
  `Hats.dress`, team tint, mipmaps) costs 50-150 ms; one first needed later (a joiner, a hat change, a bot taking a seat)
  goes through `RatSprite.sheet_soon`, which hands it to `WorkerThreadPool` and returns null until
  it's done (the rat keeps its last frame meanwhile). `_bake` must touch only its job: everything
  from shared caches or the renderer is gathered first in `_bake_job`, and the results are stored
  on the main thread in `_take_bake`. The unit tests set `RatSprite.build_async = false`.
- **`Prof` (dev timing).** `var t := Prof.t()` ... `Prof.lap("section", t)` or `Prof.peak(...)`:
  one bool check when off. The big `_process` and `_on_fx` handlers are wrapped in laps; the
  stutter hunt turns it on.
- **Warnings.** Treat GDScript warnings as errors (house rule in `CLAUDE.md`). `project.godot`
  does not set "treat warnings as errors"; only the warnings listed in 1.1 are switched off. Some
  warnings are errors by default in Godot 4 (e.g. inferring a type with `:=` from a `Variant`),
  and `tools/check.sh` fails on any `SCRIPT ERROR`, `Parse Error` or `ERROR:` line. Use typed
  code and explicit casts; `@warning_ignore("unused_signal")` is used where a signal is emitted
  from another class.
- **New `class_name`:** re-import (`godot --headless --path . --import`, or `--editor --quit`)
  before running a test scene on its own, or you get "Identifier not declared".
- **A fresh clone's very first import logs about 40 `ERROR:` lines** (the theme `.tres` loads
  before its fonts and `office_supply` textures are imported). Run the import a second time: it
  is clean, and `tools/check.sh` passes from then on.
- **Don't edit scripts while a Godot test run is loading them**, and don't start Godot while
  another session's test run is using the project (shared `.godot/` import cache, user files).
- **Server authority.** Score, scrap, inventory and terrain change only through `Match`. If UI
  code writes `rat.mats` or `rat.gadgets`, stop. New rule-changing methods need the
  `if remote != null:` forward **and** a typed case in `NetServer.on_act`, or they silently do
  nothing online.
- **Presentation never writes gameplay state** (`RatSprite`, all views, `ViewModel`, `Hud`).
- **Determinism and symmetry.** Map generation and arenas are seeded; use the provided `rng`,
  never global random functions, in map code. Only team 0's half is built; `Blocks.rotate180`
  must know every team-coloured or directional id.
- **Magenta is reserved** (hue 0.76-0.90) for team colour in rat and hat art.
- **`PaperKit.mat` is cached and shared**: `.duplicate()` before changing a material.
- **Snapshots.** Anything new that moves must be in `NetServer._snapshot` and `NetClient.on_snap`.
  Bump `Net.PROTOCOL` on any wire-format or block-id change.
- **Block ids**: `Blocks` enum and `DEFS` rows in the same position; append before `COUNT`.
- **`ClassDefs.ORDER[... % 4]`** is hard-coded in places (5.3).
- **Rats are not physics bodies**: no Godot physics queries.

### 6.3 Done this session (2026-12-09 to 12-12, most recent first)

| Change | Where | Commit |
|---|---|---|
| **Feature and balance pass** (2026-12-13): Scout Midair Catch, Builder stone Patch, Saboteur discounts + free Mobile TNT; the Binder-Clip Catapult; Reinforcing Tape; the Abandoned Gizmos modifier; a tenth tutorial step (Cheese Express on a starter belt, goal 2); `Net.PROTOCOL` 25 | see 2.11b, 2.11c2; `scripts/match/tutorial.gd` | `a1-sauce` |
| **`printer2` merged into `a1-sauce`** (fast-forward) and the docs checked against the code for release: README (modes, controls, art), balance sheet regenerated (`tools/balance_sheet.py` reads `START_SCRAP` from `config.gd`), stale names fixed here | `README.md`, `docs/BALANCE.md`, `docs/balance.csv`, this guide | `86fdfbe`, this commit |
| **"Knowing what to do" Phases B-F** (`printer2`): "Next: ..." goal hint, gold outline on your team's machines, "what got you" note, hit-direction tear; banking juice, final-dig ring, rumble table, delivery streak; coyote time, jump buffer, mantle; starter goals, Underdog and Cheese Rush Modifiers; the Best Delivery card on Results (`Net.PROTOCOL` 24); scoreboard numbers roll to a new score. Undo was built and then removed at the developer's request | `goal_hint.gd`, `hud.gd`, `match.gd`, `match_view.gd`, `rat.gd`, `career.gd`, `mutators.gd`, `extras.gd`, `delivery_sketch.gd`, `results_screen.gd`; sections 2.11g, 2.11h | `printer2` `..5a859aa` |
| **Gizmo paths in rainbow chalk** (`printer2`, Phase A of the "knowing what to do" plan): the path of the gizmo in hand before you place it, and with R (hold View) the paths of every placed spring, angle spring, wall spring, belt line, cannon, fan, grabber, sticky hand and your team's printers near you; predicted by a ghost rat through the real movement code | `gizmo_arcs.gd`, `gizmo_arc_view.gd`, `rainbow_chalk.gdshader`, `player_controller.gd`, `hud.gd`, `inputs.gd`, `settings_panel.gd`, tests `gizmo_arcs_match_physics`, `gizmo_paths_toggle` | this commit |
| **Bots that don't wreck their team's builds, and walk straight** (`printer2`): `Match.bot_spares` (builds, their supports and fixings, pins, machines, sentries) used by digging, the wide dig, spring laying and both planners; teammates' dug holes left open unless stuck; straight runs across open ground on planned routes | `match.gd`, `ziplines.gd`, `bot_path.gd`, `bot_brain.gd`, tests `bots_spare_teammates`, `bots_walk_straight` | this commit |
| **Review fixes and bots on clotheslines** (`printer2`): 22 findings from three reviews of what `printer` added (zip-line riders and twine, fan/arm walls and ceilings, client fan streams, line cap, guard bots, calmer effects, cheaper views), each with a failing-first test; bots ride their team's clotheslines | `docs/CODE_REVIEW_PRINTER.md` | `0bc5efd`..`e50a9e3` |
| **Free Build Sandbox** (`printer`): a Sandbox Workshop tab and the Sandbox Stamp - machines, nests, special blocks, pickups, a cat's paw, a meteor and the carved props; machines run in Free Build (`MenagerieSystem.live()`). Test `sandbox_free_build`. Not checked by hand in multiplayer | `sandbox.gd`, `menagerie.gd`, `class_defs.gd`, `hud.gd`, `player_controller.gd` | this commit |
| **Transport gizmos** (`printer`): Desk Fan (wind tunnel for cheese, gliders and rats), Scissor Grabber (catches cheese in front, sets it down behind), Sticky Hand (slaps cheese and airborne rats onto its ledge); all Cheese Express gizmos that reset the Moon Cheese idle timer. `RubeSystem` / `RubeView`, section 2.11b. `Net.PROTOCOL` 22 | `rube.gd`, `rube_view.gd`, `blocks.gd`, `rat.gd`, `match.gd`, `gizmo_models.gd`, `config.gd` (`FAN_*`, `CLAW_*`, `HAND_*`) | this commit |
| **Thin belts, Angle Springs, guard bots, surface-first loading** (`printer`): a conveyor is a thin belt (`Blocks.BELT_H` = 0.08) lying on the floor of its own, open cell - not a solid block - so it works in a tunnel one block tall. Only the code that asks sees the strip: `Rat.blocked_at`, `VoxelWorld.solid_point / top_of / belt_under / is_belt`, both raycasts (a ray has to dip into the strip; the belt you stand on can be aimed at). Inside a team gate the cell is still a full block with the belt as its top. The **Angle Spring** (`ASPRING_XP..ZN`, `Blocks.angle_spring_dir`, item `aspring`) throws rats, pickups, the wheel and TNT up and out toward the edge it was aimed at (`Config.ANGLE_SPRING_*`). Enemy name tags need `Config.ENEMY_NAME_RANGE` (10). Bots leave Moon Cheese (until `BotMoon`, 2026-12-23) and their own team's Express parcels alone, mine scrap when there is no cheese, and guard friendly parcels (`BotBrain.delivery`, `_guard_delivery`). `VoxelWorld.start_prebuild(centre, view_radius)` meshes the seen-from-above chunks in the diorama's view first (`surface_spans`); `LoadingScreen.MIN_LIVE` keeps the live diorama up 2 s. The live diorama is kept up at least `MIN_LIVE` before `finish()` flies down | `blocks.gd`, `voxel_world.gd`, `rat.gd`, `match.gd`, `dynamite.gd`, `capture.gd`, `siege.gd`, `chunk_mesher.gd`, `gizmo_models.gd`, `class_defs.gd`, `bot_brain.gd`, `game_session.gd`, `loading_screen.gd`; tests `thin_belt_in_low_tunnel`, `angle_spring`, `bots_guard_deliveries`, `loading_surface_first` | this commit |
| **Style pass, whole game** (`printer` branch, per `docs/STYLE_GUIDE.md`): craft models for block gizmos (`GizmoModels`), kraft conveyors that snap into lines, `GizmoJuice` (pops, rings, ripples, craft sounds, Express marimba, Team Stash heap), cannon/crane/dozer and sentries in kraft and balsa, brass wind-up keys on machines and Wind-up Decoys, craft Pump Gun and Wrench, held gizmos built from the placed models, TNT camera punch, paper-tube first-person arms, a wind-up key in every bot's back, taped gates, tape-cornered team blocks and twine-lashed ladders | `gizmo_models.gd`, `gizmo_juice.gd`, `wind_key_view.gd`, `chunk_mesher.gd`, `contraption_view.gd`, `menagerie_view.gd`, `tool_models.gd`, `paw_props.gd`, `view_model.gd`; test `gizmo_style` | `20bdcf2`, `731123a`, `99a6217`, `1ea9508`, this commit |
| **Clothespin Zip-Line** (prototype; built on `feat/clothespin-zipline`, brought into `printer`): two-click twine between two pins; carries cheese and rats; a Cheese Express gizmo; snaps when an anchor breaks | §2.11; `ziplines.gd`, `zipline_view.gd`; tests `zipline_placing`, `zipline_cheese`, `zipline_rats`, `zipline_sync` | this branch |
| **Windows renders with Vulkan** (`docs/PERF_AUDIT.md` §13): `rendering_method.windows="mobile"`, OpenGL fallback automatic; AMD's OpenGL driver took 0.35-4 s per shader on first draw (cache or not), Vulkan compiles in the background | `project.godot` | (this commit) |
| **Shader compile probe** (`docs/PERF_AUDIT.md` §13): `-- --shader-probe` times each shader's first-draw compile (colour, shadow, lamp) and checks the shader cache; the terrain shader no longer takes derivatives inside per-pixel branches; loading stats on the real clock | `ShaderProbe`, `terrain.gdshader` (old copy in `assets/shaders/probe/`), `GameSession` "loading:" log lines, `VoxelWorld.pre_stats`; test `shader_probe` | (this commit) |
| **Keep the look, cut the cost, commit 1** (`docs/PERF_AUDIT.md` §11): visual switches (Shift+F3) and the visual benchmark (`-- --bench`); flowers/tufts and backdrop trees batched into MultiMeshes (`PaperProps.card_batch`); terrain to 165 blocks; Papercraft shadows 2048 / 48; buried chunks cast no shadow; pooled, merged paper bursts. `a2-sauce` = the Before build | `VisualSwitches`, `VisualBench`, `VisualSwitchPanel`, `PaperProps`, `PaperBackdrop`, `VoxelWorld.lidded / set_terrain_far`, `MatchView._burst_one`; tests `visual_switches`, `render_budget` | `ff67e06` |
| **Keep the look, cut the cost, commit 2** (`docs/PERF_AUDIT.md` §11): neighbours (corner shading, dug flag, cut-line bits, water banks) baked into the mesh, the 3D block-grid textures and their re-upload removed; one parallax step instead of a 10-step ray march; Papercraft detail and cut lines to 38 blocks; world rats cut from one shared sheet per class with team hue, Paper Stock and hat applied by the card shader | `ChunkMesher._face_key / _open_side`, `terrain.gdshader`, `terrain_lite.gdshader`, `paper_water.gdshader`, `VoxelWorld.mark_as_made`, `RatSprite.card_sheet / card_hat / _show_card`, `rat_rim.gdshader`; tests `terrain_baked_neighbours`, `rat_cards_shared` | (this commit) |
| **Starter Island** (16th themed arena, `scripts/world/arenas/starter_island.gd`): a voxel island with an open crevice down to an abandoned mine, three bridges, a gated mini-base per team and four pre-built neutral gizmo lines (Mine Launcher, Home Express, Bridge Hop, Fan Lift) plus a two-spring climb. The lines are stamped in `build()` and again after `underground()`. `test_starter_island_lines` drops a cheese on each line for both teams and expects it to bank; `BW_ARENA=<id>` narrows the all-arena tests to one arena | (this commit) |
| **The Showroom** (16th map): a flat, bright exhibition hall on each team's side with one of every block, the 36 paint colours, every gizmo (working: the teleporter pair, a cannon, crane and bulldozer per team, a launch bay for the Angle Spring, Desk Fan, Scissor Grabber and Sticky Hand; a Clothesline pinned between two posts along the hall's east edge, with steps up to a boarding platform), every tool, gear piece, carved prop and Menagerie machine, each under a paper label. `Showroom.exhibits()` is the one list the world builder, `MatchView._showroom()` (labels, tool / gear / machine models) and the test read; `Showroom.fixtures()` gives `Match._showroom_fixtures()` the siege machines and teleporter pairs a map can't hold in blocks | `scripts/world/arenas/showroom.gd`, `Arenas.LIST`, `Match._showroom_fixtures`, `MatchView._showroom`, test `showroom`, rig `tests/dev/showroom_shot.tscn` | (this commit) |
| **Blade-Rat City** (15th arena): a night megacity of dark tenements, neon alleys, three tiers of skywalks, the open-sky Moon Cheese Drop Well with four exits, a level 3 x 3 cyber-sewer; four new cyber props (`vertical_neon_sign`, `cyber_spinner_car`, `noodle_kiosk_vending`, `ac_pipe_cluster`) and a cyber wing in the lobby gallery; night arenas (`Arenas.NIGHT`) | `scripts/world/arenas/blade_rat_city.gd`, `MicroProps.CYBER`, `MapGenerator.LOBBY_GALLERY`, `GameSession._night_look` | `a1-sauce` |
| **Performance pass + hardened Potato** (`docs/PERF_AUDIT.md`): shadows off on particles, trails, smoke, tracers, crater bits and ping cards; omni lights fade out with distance; shared meshes and materials for smoke, chips, tracers, carried cheese and tinted FX; crumb trail walks only live crumbs; crystal lights re-sort only when a glow block changes; finished chunks are placed a few a frame; staggered machine re-routing and idle sentry scans. **Potato**: 0.75 render scale (HUD native), no sun shadows, depth fog and far plane at 85 blocks, no backdrop, blob shadows, particles at 25%, no star trails, MSAA off, remesh 4 / place 2. **F3 perf readout**; **sound caps** (0.05 s, 3 voices); mipmaps on prop cut-outs and the logo | `Graphics.PROFILES` (`fx`, `trails`, `render_scale`, `far`, `backdrop`, `blobs`, `remesh_*`), `BlobShadows`, `PerfReadout`, `Sfx.allowed`, `VoxelWorld._place_queue`, `GameSession.apply_graphics`; test `perf_levels` | (this commit) |
| **Notification and ping cleanup** per the marked-up audit (see `CHANGELOG.md`) | `MatchView`, `HUD`, `Match.tell`, `NetServer.team_only`, `ResultsScreen` | `d0fafd8` |
| **Safety and clean-up pass**: no cheese blinks any more (Moon Cheese fades calmly by shrinking and dimming, `MatchView.moon_fade`; Express and Capture pulses slowed to steady); **Ground Slam** is the third jump press after a double jump (fast drop, dig hit, Menagerie splash 20 dmg in 2.5 blocks with knockback); the mushroom boost's floating "SHROOM BOOST!" text is gone for everyone; Celestial Moon Cheese moved from Extras to **Modifiers** on Game Setup (still on by default); the chalk path's tunnel-mouth arrow and dotted ring removed; the **crumpled-paper damage skin** rewritten (model-space faces, Voronoi facets, see-through, fits carved blocks, seed precedence bug fixed); `docs/NOTIFICATION_AND_PING_AUDIT.md` lists every popup, ping and sticky-note line for review | `MatchView`, `CaptureView`, `Rat`, `Match.ground_pound`, `MenagerieSystem.on_slam`, `MainMenu`, `ChalkView`, `CrumpleView`, `crumple.gdshader`, `Config.SLAM_*` / `MOON_FADE` | (this commit) |
| **Tilt-shift diorama loading screen**: the arena's kept picture or graph paper, then a live miniature camera gliding round the middle of the map (meshed first), a tilt-shift shader by Graphics level (9 / 5 / 0 taps), a taped index card (map, seed, mode, stage, progress) and a tilted tip note; flies down into the player's camera | `loading_screen.gd`, `tilt_shift_diorama.gdshader`, `Graphics.PROFILES` `tilt_taps`, `MapGenerator.build_stage`, `VoxelWorld.prebuild_ready_near`, `GameSession.diorama_focus`; test `loading_diorama`; `tests/dev/loading_shot` | (this commit) |
| **Four new arenas**: Rat Metropolis (boulevards, tenements, skybridges, Grand Cheese Plaza, storm drains, tin-can citadels), The Cheese Moon (terraced impact crater with two ramps, Swiss craters and sinkholes, mesas, canyon, moonbase, wrecks), The Bedroom (giant bed with blanket ramp, stepped dresser drawers, lamp overlook, books, toy blocks, rug, joist crawlspace), The Office Desk (boxes, monitor riser, keyboard keycaps, mug, file organizer, cable-tray highways, cutting mat, grommets); 14 arenas in all | `scripts/world/arenas/{rat_metropolis,cheese_moon,the_bedroom,the_office_desk}.gd`, `Arenas.LIST`, `arena_shot.gd` `VIEWS`; tests `arena_cave_networks`, `arena_microvoxel_props`, `arena_moon_pads`, `microvoxel_prop_library` | `61db385` |
| **Moon pads**: an open centre pad and 3-4 mirrored open-sky 3 x 3 side pads per half on every arena; the cabin's chimney is an open flue, the basement's bongs moved off the middle | `ArenaKit.lay_moon_pads`, `MoonCheese.pads` / `pad_y`, `Match` | `c596af3` |
| **Carved props** in settlements (shrine + arches), dens, hideouts (furniture, gargoyle, mosaic), smugglers' runs and ladder shafts (lantern arches), caverns (statues) | `ArenaKit.dress*`, `furnish`, `_dress_caverns` | `2f9f888` |
| **Cave overhaul**: 15 networks per half on three tiers, 3 x 3 loops and level arteries, 4-5 marked shafts, five biomes (geode, grotto, cistern, mine, magma); four dry undersea pockets on the Volcanic Ocean | `ArenaKit._caves`, `_cave_doors`, `_biomes`, `ocean.gd` | `e084961` |
| **Microvoxel prop library** (six signature 7x7x7 chisel-art props, 9 x 9 x 9 max) and the lobby's Chisel Art Gallery; carvings mirror 180 degrees | `MicroProps`, `ArenaKit.stamp_microvoxel_prop`, `MapGenerator.rotate_mask`, lobby | `5410ea6` |
| **Springs, belts and ice for loose things**: Moon Cheese and other pickups are batted by wall springs beside them and bounce back harder off one they hit; conveyors give them real velocity they keep off the end; ice barely slows pickups or coasting rats | `Match._pickup_wall_springs`, `_step_pickups` grounded branch, `Rat` ice branch; `Config.CONVEYOR_GRIP`, `PICKUP_GRIP`, `ICE_ACCEL`, `ICE_GLIDE`, `ICE_DRAG`, `ICE_TURN`; test `moon_springs_belts_ice` | (this commit) |
| **Celestial Moon Cheese** (branch `feat/celestial-moon-cheese`): gizmo-only sky drops in Cheese Race and Scrap Race - one at dead centre (2 cheese, 2x Express bonus), one per side on seed-varied 180-degree mirrored spots (1 cheese, 1.5x); every drop on the centre of one block; first at 45 s (30 s after Setup), then every 60 s; crumbles after 30 s untouched unless a gizmo gets it first; too hot for paws and gloves, moved by springs, conveyors, grenades, TNT and cannons; bounces out of lava, re-drops when out of bounds; Setup checkbox, `--no-moon` | `MoonCheese`, `Match.moon`, `CheeseExpress.expressable` / `bank`, `MatchView._make_moon`, `Config.MOON_*`; `Net.PROTOCOL` 20; tests `moon_*` | (this commit) |
| **Capture the Cheese** (branch `feat/capture-the-cheese`): a fourth mode - steal the enemy's Giant Cheese Wheel and bring it to your pedestal while yours is home; Team Haul speeds (45/65/80/92%), Heavy Shove, drops on bonks / traps / lava, instant return and 20 s auto-return, 45 s stalemate spotlight; setup page, `--mode capture_the_cheese`, HUD line, results tallies, bots with Offense / Escort / Defense roles | `CaptureSystem`, `CaptureView`, `Rat.haul`, `Config.CTC_*`, `BotBrain._capture_retarget`; `Net.PROTOCOL` 18; tests `ctc_*` | (this commit) |
| **Cheese Express** (branch `feat/cheese-express`): loose cheese moved by springs, wall springs, conveyors, Impulse Grenades or a cannon glows and banks itself in any base, with bonus scrap (net distance x unique gizmos) to that team's pool; callouts, hijacks, CHEESE ENGINEER ribbon | `CheeseExpress`, `Match._step_pickups`, `Match.gizmo_team`, `SiegeSystem.barrel_cheese`, `MatchView._express_look`; `Net.PROTOCOL` 17; tests `express_*` | (this commit) |
| Spectator camera (F6 follow / free, auto-follow when knocked out), F1 hide HUD, admin panel (F7: kick, ban, team, home, end match, pause bots, message, make admin, server password) | `SpectatorCam`, `PlayerController.spectate`, `AdminTools`, `AdminPanel`, `Net.admins/banned/admin_password`; tests `spectator_cam`, `admin_tools` | (this commit) |
| Five new toys: **Paperweight Ceiling Trap** (gizmo, hung under a block, drops 4 and squishes enemies and machines, winds back up in 10 s), **White-Out Repair Canister** (thrown; mends cracked blocks, gates and sentries in a 3x3x3 patch), **Crumpled Paper damage overlay** (`CrumpleView` + `crumple.gdshader`), **Stapler Sentry** (Menagerie; staples pin light machines 1.5 s), **Magnet** gear (pulls loose cheese and scrap within 6 blocks, tugs machines). Four new icons. `Net.PROTOCOL` 17 | `PaperweightSystem`, `PaperweightView`, `DynamiteSystem` (`whiteout`), `Match.whiteout_splash` / `_magnet`, `CrumpleView`, `MenagerieSystem.STAPLE_TIERS`, `Blocks`, `ClassDefs`, `PawProps`, `Rat`, `NetServer` / `NetClient`; tests `paperweight_trap`, `whiteout_canister`, `crumple_overlay`, `stapler_sentry`, `magnet_gear`; rig `newgizmos_shot` | (this commit) |
| Branch `feat/menagerie-chalk-pathing`: nests take 42 hits (x3); day-phase **chalk pathing** (one route a nest, debounced, sliced; gold over traps, red + breach X when sealed, tunnel ghost line, dusk fade) | `ChalkPaths`, `ChalkView`, `chalk*.gdshader`, `MenagerieView`, `Config.MM_SPAWNER_HITS`; tests `menagerie_mode`, `menagerie_chalk_paths`; rig `chalk_shot` | (this commit) |
| Colony bots repair and upgrade sentries and buy their own tool upgrades; machine hp x 0.9, speed x 0.7 (`MM_AUTO_SPEED`) | `BotBrain` (`tinker`, `_shop`), `Config.BOT_MM_*`, `MM_HP_MULT`; test `menagerie_bots_tinker` | (this commit) |
| `CLAUDE.md` (rules; points here) | `CLAUDE.md` | `72b600f` |
| Match-point music (Cheese Race within 2, Scrap Race last 10%) | `Match.match_point`, `Sfx.hurry`, `Config.HURRY_*`; test `music_hurry` | `a03b5b8` |
| Pop-out warm rim light on rats and loose cheese | `rat_rim.gdshader`, `warm_rim_shell.gdshader`, `RatSprite`, `MatchView.cheese_material` | `a02e6b0` |
| Every pocket item has its own paw prop; Menagerie lost when the vault hits 0 | `PawProps`, `ViewModel`; `MenagerieSystem._check_end` | `4d849c6`, `d3f8e3f` |
| First-person paw props with equip dip, swing / recoil, walk bob | `view_model.gd`, `paw_props.gd` | `d3f8e3f` |
| Grapple Gloves grab and throw non-boss machines | `grapple.gd`, `Config.GRAB_MOB_*` | `bb67e94` |
| Doc refresh for v2.3.0 | `docs/` | `47dbf01` |
| Workshop tool upgrades (Pump Speed / Burst Blast / Wrench Swing, 25/50/90); raid rounded once so it grows every night | `ClassDefs.SHOP`, `Config.MM_UP_*`, `menagerie.gd` | `2b09fe6`, `3eb526b` |
| Menagerie balance: fewer machines (about 42 on night 3 with 4 rats); Staplejaw 80, Rhino 105, Iron Tom 675, Shredder 600 hp | `MenagerieSystem.ROSTER`, `raid_total` | `2b09fe6` |
| Paper Stocks print on hat edges only | `Hats.trimmed`, `PaperStocks.edge` | `2b09fe6` |
| Quick Tips setting; cat paw shading; `docs/HUD_MESSAGES.md` | `Config` `quick_tips`, `hud.gd` | `0421a7e` |
| Fixed HUD layout per the mockup, sticky note, same size on a controller; Auto-Sprint off by default | `hud.gd`, `Config` | `8c8d818` |
| Windows exe v2.3.0; `main` updated; `legacy-build` backup | `build/`, origin branches | `119f2d9` |

### 6.4 In progress / verify

- **Replays (2026-12-20, `claude/project-thread-b0vt3a`):** not yet played by hand. Check the
  highlight reel's pacing and the Ant Farm's readability on real matches (the fake match is
  busier than most), the controller on a Steam Deck, and drop in `reel_stamp.wav` /
  `reel_confetti.wav`. See `docs/REPLAY.md` "Not done / open".
- **Map gizmos + eight gizmo-first arenas** on `claude/project-thread-lxg3xm` (2026-12-20, from
  `main` a2ec554, not merged): see 2.11c4 and `docs/ARENAS.md`. Every arena test passes on all
  eight; needs a real playtest (lever and anchor feel, the neutral crane/bulldozer claims, route
  lengths on the Bowling Alley and the Attic). The optional Pantry Shelf beginner map was not
  built: Starter Island already fills that role.

- **70-map mega pack** on `feat/70-map-mega-pack` (cut from `a1-sauce` at `69509b4`, not merged
  back): batch 1 (five arenas, 49 props, the Prop Gallery) is done and checked with `pack_props`
  and `pack_arenas`. Next: batches 2-14 (five maps each, a commit per batch), the shared hazard
  modules, then a summary table of all 70. Spec: the user's pasted mega-pack prompt; see
  `docs/ARENAS.md` "The map pack".

- **Before the next production push** (the developer wants `a1-sauce` on `main` soon): the full
  gate has not run on the merged `a1-sauce`. Only `tools/check.sh --fast` (1,626 checks, 0 failed)
  and the smoke test ran after the merge. Run the whole gate once (about 19 minutes, includes the
  multiplayer steps), then bump `config/version` in `project.godot` and both version fields in
  `export_presets.cfg` (the wire format changed: `Net.PROTOCOL` 25, so older builds can't join),
  and rename the CHANGELOG's "Unreleased" heading to that version.
- Not yet played by hand: the Phase B-F features on `printer2` (goal hint, hit tear, stamp, star
  sticker, mantle, Underdog / Cheese Rush) and the Free Build Sandbox in multiplayer.
- **Match-point music:** verify in play that the tempo change sounds right and resets between
  matches (`Sfx.hurry(false)` / `game_music()`). The Scrap Race threshold is the last 10% of the
  goal, not 3 points.

### 6.5 Known rough edges

From `docs/KNOWN_ISSUES.md` (none block a match): legacy art and most sounds still in the build
(being redrawn by the developer - `docs/ART_TO_MAKE.md`, `docs/SOUND_LIST.md`); no public
servers (`servers.json` empty, so browser players can't play online); hosting from home needs UDP
24565 forwarded; no in-game bug report link; team score can pass the goal ("9 / 8"); you can't
stand on a spring; bots use a subset of the toys and treat carved blocks as solid; a badly stuck
bot respawns after about 24 s; machines are one block big; the pantograph copies building
materials only; the chisel edits one microvoxel at a time; the third-person camera pulls in inside
one-block tunnels; Steam not started; macOS and Windows builds unsigned.

Also:
- **Last full gate (2026-12-09, `tools/check.sh` at `31f8b8e`, every step):** import, boot, smoke
  (219 checks, 3 skipped headless, 0 failed), unit suite (174 tests, 2,719 checks, 0 failed,
  278 s on 4 cores), controller run, and all nine multiplayer steps including `wss://`. Exit 0.
  After the five new toys and the fast tier (same day, `tools/check.sh` at `358d687`, every
  step): import, boot, smoke (0 failed), unit suite (180 tests, 2,798 checks, 0 failed, 281 s),
  controller run, all nine multiplayer steps including `wss://`. Exit 0 in 473 s.
  `tools/check.sh --fast` at the same commit: 70 cases, 1,105 checks, 0 failed, 11 s.
- Large files (2026-12-12): `scripts/match/match.gd` 3578 lines, `scripts/ui/hud.gd` 3443,
  `scripts/match/menagerie.gd` 2827 (`tests/test_runner.gd` 16117, 266 tests). Split plan in
  `docs/CODE_REVIEW.md`; one file per branch, full gate each time.
- Bots never use class abilities, siege machines, Mobile TNT, White-Out, paperweights, the
  Magnet, the chisel or the pantograph (they do use springs, Paper Airplanes, jetpacks, their
  team's printers and clotheslines). In the Menagerie they buy, repair and upgrade sentries,
  wreck nests by day, and buy their own tool upgrades. `BotPath` does not know paperweights hang
  overhead, and the chalk routes only tint floor traps gold, so a paperweight shows no gold.
- Sentries, including the Stapler Sentry, pick targets by distance; a stapler prefers unpinned
  light machines but will staple heavies for the damage alone.
- No crash reporting and no feedback link.
- Steam integration and macOS signing / notarisation not started.
- The developer is making the final art and sound; new files drop in at the same paths
  (`docs/ART_SPEC.md`).

### 6.6 Next steps (in order)

1. Run the whole gate on the merged `a1-sauce` (not run since the merge, see 6.4), then the
   release steps in 6.4. Iterate with the fast tier; before any push of a big change, run the
   whole gate again:
   ```bash
   tools/check.sh --fast /path/to/godot   # the FAST unit subset, about a minute
   tools/check.sh /path/to/godot          # everything, including multiplayer
   ```
2. Perf items that change the look or need measuring on real GPUs (`docs/PERF_AUDIT.md` §5):
   bots off the main thread (only the slice was halved so far), flowers and backdrop batching
   already done; check Potato on a real integrated GPU with F3.
3. Playtest the four new arenas (Rat Metropolis, The Cheese Moon, The Bedroom, The Office
   Desk) in a race, a Scrap Race and the Menagerie: route lengths, how often the Moon Cheese
   side pads get contested, whether the Cheese Moon's crater (ramps only) is too much of a
   trap, and the new cave biomes' lighting on the Potato graphics level.
4. Playtest the Menagerie nights 3-6 (about 42 machines with four rats on night 3) and the
   upgrade prices (25 / 50 / 90); check the bosses still threaten with upgrades bought; is a
   3 s raid (`Config.RAID_TIME`) too fast alone on defence?
5. When the user asks: rebuild the Windows exe (bump `config/version`), then update `main`.
5a. Look upgrades that still fit the papercraft style, ranked, are in `docs/TECH_AUDIT.md`.
   Built on `claude/project-thread-7l7gnx` (PR 1): swaying flowers, paper motes, pooled bursts
   and smoke, inked cut edges on Lite / Smooth terrain, warmer shade, breathing rat cards, paw-pat
   footsteps and button clicks, rats leaning into a run, the warm grade on craft models. Still
   open there: a grade for the sky and rat cards (if wanted),
   `source_color` hints, ambience beds, ear lag, a dither fade for camera blockers, terrain detail
   fade.
6. Then the brainstorm items (pending; not yet written down in the repo). Standing candidates from
   `docs/NEXT_SESSION.md`: a "Report a bug" link and the log location in the menu, one public
   `wss://` server in `servers.json`, bots using abilities / machines / Mobile TNT, Steam
   (GodotSteam), and splitting the big files.
