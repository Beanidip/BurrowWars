# Burrow Wars: rules for coding sessions

**Before making any change, read `docs/DEV_GUIDE.md`.** It is the authoritative guide to this
codebase: layout, autoloads, systems, multiplayer, input and pockets, UI/art rules, "how to add"
recipes, invariants and current status. Code wins over docs; if they disagree, fix the guide.

## Always

- **Art & Office-Supply UI.** Every screen uses the global theme
  `res://assets/ui/paper_office_theme.tres` and the `UiKit` presets (`scripts/ui/ui_kit.gd`):
  dark ink on light paper (cream, manila, sticky yellow), tape, clips, stickers. No dark wooden
  panels, no light-on-dark text. See `docs/STYLE_GUIDE.md` (look, three-beat juice, photosensitivity, Potato budget: read it before adding a gizmo, prop or effect), `docs/papercraft/STYLE_GUIDE.md` and `docs/ART_SPEC.md`.
- **Clear-centre HUD.** The middle of the screen holds only the crosshair. Top centre:
  scoreboard. Top right: the small pinned sticky note (status + messages). Bottom left: class ID
  card, scrap chit, T / Tab coasters. Bottom centre: stamina bar, the four pockets, the item in
  hand. Bottom right: the context card (hints above it). Every piece has a fixed size and place,
  identical on keyboard and controller (only the prompts change); the HUD hides under modals.
- **One source of truth** for pockets, favourites, gizmos and gear (see the guide): the HUD,
  Pack and Workshop all read it; never duplicate item lists in UI code.
- **Server authority.** Gameplay state is changed by `Match` on the server; views and sprites
  only read it.
- **Tests.** Treat GDScript warnings as errors (`tools/check.sh` fails on any `ERROR`, `Parse Error` or `SCRIPT ERROR` line). Register new `test_*` funcs in the list in
  `tests/test_runner.gd` `_ready()`. Run the unit suite and the smoke test before pushing big
  changes (commands in the guide).
- **Git.** Work on the current feature branch (`claude/project-thread-gn28ci` as of 2026-12-30: `a3-sauce` and everything built on it since, plus the debug menu and the level editor; see the guide 6.1. Before that, `a3-sauce` as of 2026-12-20: `main` plus every finished branch, version 2.5.0, protocol 40; see the guide 6.1. Before that, as of 2026-12-17: `a2-sauce`, version 2.4.0, plus springs that follow their chalk paths. `a2-sauce` is `a1-sauce`, the last
  fully playtested branch, plus the vault defence, office Extras, printer-style pass, ghost
  previews, new transport gizmos, Upgrades tab and audit fixes. `a1-sauce` was, as of 2026-12-12: Capture the Cheese, Celestial Moon Cheese,
  Cheese Express and `feat/menagerie-chalk-pathing` merged together, all cut from
  `feat/paper-office-ui-theme`, then `printer` and `printer2` merged in).
  Never push to `main` unless the user asks; `legacy-build` is a backup of the old main.

## At the end of a major milestone

Update `docs/DEV_GUIDE.md` (systems, recipes, current status and next steps), plus
`CHANGELOG.md` and any doc in `docs/` the change touches, in the same commit.
