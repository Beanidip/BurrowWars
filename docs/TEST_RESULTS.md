# Test results

Only tests that were actually executed are listed. Last full run: **2026-12-09, v2.3.0**
(branch `feat/paper-office-ui-theme`). Engine: Godot 4.7.2.stable.official, Linux x86_64,
headless, software rendering.

## Played by the developer (2026-12)

The developer has played the current builds on **Windows, macOS, Linux and in a web browser**
and reports the game working well on all four. Their play sessions are where the latest
balance and HUD changes came from (fewer Menagerie machines, Quick Tips, the HUD layout).

## The automated gate

`tools/check.sh /path/to/godot` runs every step below; exit code 0 means all passed.
`tools/check.sh --fast /path/to/godot` runs only the `FAST` subset of the gameplay suite (70
cases, about 1,100 checks, 11 s) for the inner loop; it is not a substitute for the gate.

| Step | Scene / script | Last result (2026-12-09) |
|---|---|---|
| Import + editor validation | `godot --headless --path . --editor --quit` | Pass, no script or resource errors |
| Boot the main scene | `--quit-after 120` | Pass |
| App-flow smoke test | `res://tests/smoke_runner.tscn` | 219 checks pass, 3 skipped (mouse capture needs a display), 0 failed |
| Gameplay regression suite | `res://tests/test_runner.tscn` | 180 tests, 2,798 checks, 0 failed (about 5 minutes headless on a 4-core machine) |
| Controller only, at 1280x800 | `res://tests/pad_runner.tscn` | Pass: every page and dialog reachable with the pad, fits, 12 px minimum text |
| Multiplayer (real processes on localhost) | `tools/net_check.sh` | Pass: dedicated server, player-hosted game, round rollover, lobby, WebSocket and secure WebSocket (`wss://`), 16v16, Scrap Race, server list status |

One case, or a comma list: `BW_TEST=name godot --headless --path . res://tests/test_runner.tscn`.

### What the gameplay suite covers

Every rule that changes the game, mode by mode: terrain, digging and building, cheese and
scoring, classes and abilities, the workshop, inventory and pockets, every gadget, trap,
machine and gear, water and lava, bots finishing whole matches, Cheese Race, Scrap Race,
the Mechanical Menagerie (raids, nests, the roster and bosses, sentries, the Pump Gun,
wrench and their upgrades), the fourteen arenas (fair, connected, reachable secrets), modifiers
and extras, the career and unlocks, hats and Paper Stocks, settings, saves, the tutorial,
controller input, anti-cheat and network snapshots. Each test is a `test_` function in
`tests/test_runner.gd`, named for what it checks.

### What the smoke test covers

The real app flow on the real HUD: the main menu and every page, starting each mode, real
key and mouse events, digging, placing, buying, Manage Pockets, pause and resume, the HUD
layout (fixed corner clusters, the context card, the sticky note), dialogs hiding the HUD,
winning, results, rematch, quitting to the menu, Free Build and the Menagerie's day / night
ribbon.

## History: earlier versions (kept for reference)

### Visual verification (v1.x)

Screenshots were captured from the real renderer on a virtual display and looked at:
menu, setup, settings, base, first person, surface, sewer, chapel, workshop, inventory,
pause, gadgets, results, Free Build, plus ultrawide. Samples are in `docs/screenshots/`.

## v1.1 acceptance tests (goal document, section 9)

| # | Test | How it was checked | Result |
|---|---|---|---|
| 1 | New match starts without errors | boot + smoke | Pass |
| 2 | Stone takes four dig hits | `stone_and_obsidian` | Pass |
| 3 | Obsidian outlasts stone | `stone_and_obsidian` (12 hits), `dynamite_blast`, `cannon` | Pass |
| 4 | Chiseled geometry survives save and reload | `chisel_persists` | Pass |
| 5 | Microvoxel collision and 4-microvoxel steps | `chisel_collision_and_steps` | Pass |
| 6 | Pantograph copies, rotates, previews, pastes a carved structure | `pantograph` + smoke (ghost preview screenshot) | Pass |
| 7 | Pantograph rejects insufficient resources and protected placement | `pantograph` | Pass |
| 8 | Mobile TNT bounces and detonates on its fuse | `dynamite_physics` | Pass |
| 9 | Spring launches Mobile TNT, physics stays sane | `dynamite_traps` | Pass |
| 10 | Conveyors move TNT and equipment the right way | `dynamite_traps`, `machine_transport` | Pass |
| 11 | Chain reactions leave no stray geometry | `tnt_chain_and_gate`, `dynamite_blast` | Pass |
| 12 | Cannon damages the struck block and four around it | `cannon` | Pass |
| 13 | Crane and bulldozer excavate without corrupting terrain | `crane_and_dozer` + smoke | Pass |
| 14 | Explosion knockback never kills | `dynamite_blast`, smoke | Pass (there is no health or death in the game) |
| 15 | Two connected players see identical terrain and machines | - | **Not met: the project has no multiplayer** |
| 16 | Existing modes, classes, cheese rules, controls still work | the original 21 tests + smoke | Pass |

The smoke test also plays these through the real controller in a running game: 9 and 0
switch tools, the crosshair picks a single microvoxel, right mouse adds one, X rotates,
right mouse pastes, Q throws, R mans and leaves each machine, the mouse aims it, and each
machine visibly chews a stone wall. Screenshots: `docs/screenshots/chisel.jpg`,
`pantograph.jpg`, `cannon.jpg`, `crane.jpg`, `bulldozer.jpg`, `siege_yard.jpg`.

## v1.2 changes and how each was checked

| Change | Automated test | Also seen in the running game |
|---|---|---|
| Leap out of water | `water_exit` (Scout and Digger, hold and tap) | - |
| Lava flows, rests, can be plugged, pools mirrored | `lava_flows` | breach a basin and watch it run (screenshots `lava_pool`, `lava_flowing`) |
| Ladder stack up / down, blocked stack refuses | `ladder_stack_and_floor_gadgets` | Q on a ladder's top half via the real crosshair |
| Conveyor / highway laid into the floor; edge sets direction | `ladder_stack_and_floor_gadgets` | bright edge matches the crosshair, Q lays it that way (`target_outline`) |
| R / T key swap | - | R cycles the Q slot; T mans each machine |
| Super Dig, default dig equal to other classes | `dig_durability_and_rate`, `digger_power`, `class_abilities` | - |
| Team Block rules, free gates for Builder | `team_block_and_builder` | `team_blocks_gates_water` |
| Gate without rod, water see-through | - | looked at close-up screenshots |
| Ice slide-off for rats and objects | `ice_slides_off_the_end` | - |
| More scrap | `scrap_abundance` (about 870 blocks per map) | - |

The display smoke run for v1.2 was at 1280x720 only (76 steps, 0 failed).

## v1.3 changes and how each was checked

| Change | Automated test | Also seen in the running game |
|---|---|---|
| Painted blocks, palette limits, cost and refund | `painted_blocks` | C opens the picker, a pick switches to slot 6, right mouse places three colours (`colour_picker`, `painted_blocks_and_highway`) |
| Painted microvoxels: solid, saved, copied, pasted | `painted_blocks` | chisel + right mouse adds a coloured microvoxel |
| Highway as a surface layer | `highway_layer` | Q lays it on the floor block, which stays |
| Flush conveyor beside a machine moves it | `siege_floor_conveyor` | - |
| Wrecking-ball hit counts and 10-hit gates | `wrecking_ball_table` | - |
| Bonk throws the pilot off | `bonked_pilot` | - |

The display smoke run for v1.3 was at 1280x720 only (83 steps, 0 failed).

## Not yet checked

- **Online play between people on separate machines over the internet** (latency, home
  routers, firewall prompts). Localhost multiplayer is covered by the gate above.
- **A public server under real load.** A 16v16 bot soak on one machine is in
  `docs/MULTIPLAYER.md`; no public server is running yet.
- **Steam Deck**, and the Windows build under Proton on it.
- **Frame rates on real GPUs**, measured rather than felt. The developer reports smooth
  play; numbers in `docs/RELEASE_CANDIDATE.md` come from software rendering.
