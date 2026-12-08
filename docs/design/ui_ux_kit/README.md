# Burrow Wars — UI/UX & Controls Implementation Kit

> **Archived reference.** This is the design handoff the UI/UX and controls overhaul was built
> from (branch `feat/ui-ux-controls-overhaul`, phases 1-4 in `CHANGELOG.md`). The mockups in
> `images/` are downscaled copies. The player-facing guide that ships is `docs/CONTROLS.md`,
> which follows the game as built rather than this spec, where they differ.

This package is a complete handoff specification for redesigning **Burrow Wars'** HUD, menus, controls, comms, and progression UI so new players can pick up and play immediately without reading a manual—while preserving 100% of the game's depth for veteran players.

## Package Contents

| File | Audience | What It Covers |
|---|---|---|
| `01_CONTROLS_AND_INPUT_SPEC.md` | Programmer | Full KBM + Controller action map, Godot `InputMap` names, tap/hold thresholds, auto-sprint, live glyph auto-detection, and anti-conflict priority rules. |
| `02_HUD_AND_UI_UX_GUIDE.md` | Programmer & UI Artist | Complete HUD 3-zone hierarchy, 4 Smart Pockets architecture, Workshop overhaul, Squeak Ping system + bot hooks, In-Match Emotes, Paper Stocks shader spec, Silly Ribbons evaluator, and Godot scene-tree layout. |
| `03_PLAYER_CONTROLS_GUIDE.md` | Players / Docs | Drop-in replacement for the player-facing controls and HUD guide, updated for the 4-pocket bar, Comms, and Emotes. |
| `images/` | Artist & Programmer | 8 high-resolution 16:9 papercraft UI mockups and component spec sheets. |

## Reference Images (`images/`)

1. `images/01_hud_kbm.jpg` — Redesigned 4-Pocket In-Match HUD (Keyboard & Mouse)
2. `images/02_hud_controller.jpg` — Redesigned 4-Pocket In-Match HUD (Controller Auto-Swapped Glyphs)
3. `images/03_workshop_shop.jpg` — Streamlined 3-Tab Workshop Overlay (`SHOP`, `TEAM STASH`, `CLASS`)
4. `images/04_ui_component_spec_sheet.jpg` — Modular Component & Glyph Spec Sheet (Card States, Badges, Crosshair/Stamina, Ping Wheel, Controller Glyphs)
5. `images/05_results_screen.jpg` — End-of-Match Results Screen (MVP, Gold Tallies, Silly Paper Ribbons, Live Emotes)
6. `images/06_squeak_ping_wheel.jpg` — In-Match 6-Slice Squeak Ping Radial Wheel & 3D World Marker
7. `images/07_customize_rat.jpg` — Customize Rat Menu (3D Turntable + `HATS`, `PAPER STOCKS`, `EMOTES`)
8. `images/08_controller_layout_diagram.jpg` — In-Game Controller Layout Reference Diagram (`Esc > Controls`)

## Recommended Implementation Order

1. **Input & Auto-Detection (`01_CONTROLS_AND_INPUT_SPEC.md`):** Enable Auto-Sprint by default, implement live KBM/Controller glyph switching, and migrate to the 4-pocket + `Q`/`E` (or `D-Pad Left/Right`) pocket-flip bindings.
2. **HUD Overhaul (`images/01_hud_kbm.jpg`, `02_hud_controller.jpg`, `04_ui_component_spec_sheet.jpg`):** Merge the top scoreboard, move stamina to the fade-out crosshair arc, replace the 9-slot bar + `+ pad` with 4 Smart Pocket Cards, and dock the 2 circular cooldown badges (`Ability` & `Gear`).
3. **Workshop & Progressive Hints (`images/03_workshop_shop.jpg`):** Trim to 3 live-match tabs, add the class-filtered Recommended row, and wire up just-in-time contextual hints that retire after 2 uses.
4. **Comms, Emotes & Results Ribbons (`images/05_results_screen.jpg`, `06_squeak_ping_wheel.jpg`, `07_customize_rat.jpg`):** Add the Squeak Ping raycast + radial wheel (with bot escort/defend hooks), enable in-match emotes, add Paper Stocks to the rat shader, and wire up the server-side Silly Ribbon evaluator.
