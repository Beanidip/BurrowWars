# Next session handoff

Updated 2026-12-12 (v2.3.0, `Net.PROTOCOL` 24). Work happens on `a1-sauce` (everything:
Capture the Cheese, Moon Cheese, Cheese Express, the Menagerie chalk paths, `printer` and
`printer2`); `main` holds the last version the developer asked to publish, and `legacy-build`
the one before it. The developer wants `a1-sauce` on `main` soon: see "Before the production
push" below.

## Start here

1. Read `docs/DEV_GUIDE.md` (the house rules are in `CLAUDE.md`).
2. `tools/check.sh --fast /path/to/godot` - the core unit subset (103 cases); must be green
   before touching anything. The whole gate, `tools/check.sh /path/to/godot`, takes about 19
   minutes headless and includes multiplayer tests with real server and client processes: run
   it before a big push, not on every change.
3. Read `docs/KNOWN_ISSUES.md` and `docs/RELEASE_PLAN.md` (Phase 1 is the itch alpha).

## Before the production push

1. The whole gate on `a1-sauce` (not run since `printer2` was merged in; the fast subset and
   the smoke test passed).
2. Bump `config/version` in `project.godot` and `application/file_version` /
   `product_version` in `export_presets.cfg` (the wire format changed, so older builds can't
   join), and rename the CHANGELOG's "Unreleased" heading to that version.
3. Playtest by hand what no test can judge: the goal hint, hit tear, "+N" stamp, star sticker,
   mantle, Underdog and Cheese Rush; the Free Build Sandbox online.
4. Back up `main` (as `legacy-build` was), then update `main` only when the developer says so,
   and export the builds.

## Where things stand

- The developer has played the current builds on Windows, macOS, Linux and the web.
- The developer is redrawing the art and redoing the sounds (`docs/ART_TO_MAKE.md`,
  `docs/SOUND_LIST.md`, layouts in `docs/ART_SPEC.md`). New files drop in at the same paths.
- Public servers and a bug-report channel are planned for later.

## Likely next work

1. **Playtest feedback** from the developer (balance, HUD, Menagerie pacing).
2. **Before the itch alpha:** a "Report a bug" link and the log-file location in the menu;
   one public `wss://` server listed in `servers.json`.
3. **Bots:** class abilities, machines and Mobile TNT against gates (they already use springs,
   Paper Airplanes, jetpacks, their team's printers and clotheslines, and never wreck their
   team's builds).
4. **Steam** (Phase 2): GodotSteam, lobbies and invites, achievements, the Deck keyboard.
5. **Code health:** split `hud.gd`, `match.gd` and `menagerie.gd` one at a time, each on its
   own branch with the full gate (`docs/CODE_REVIEW.md` has the plan).

## Balance questions to answer by playing

- Menagerie: are nights 3 to 6 right after the raid cut (about 42 machines with four rats on
  night 3)? Are the tool upgrade prices (25 / 50 / 90 scrap) right?
- Are the bosses (Iron Tom 675 hp, The Shredder 600) still a threat with upgrades bought?
- Is a 3 s vault raid too fast when you are alone on defence? (`Config.RAID_TIME`)
- Is the Digger simply the best class?

## Things that will bite you

- Anything that changes score, scrap, inventory or terrain must go through `Match`. If you
  are editing `rat.mats` from UI code, stop.
- `Rat` is not a physics body. Use `rat.blocked_at()` / `VoxelWorld.raycast()`, not Godot physics queries.
- New block types: add a row to `Blocks.DEFS` *and* the enum in the same position, then
  decide its look in `ChunkMesher` and its sound in `MatchView._material_sound`.
- New keys: add to `Inputs.KEYS` only. The rebinding UI and conflict check pick it up.
- Mouse-capture checks in the smoke test only run with a display (`xvfb-run` works).
- `tests/dev/bot_debug.tscn` (env `SEED=n`) prints what every bot is doing every 20 s.
- New rule-changing Match methods need the `if remote != null:` forward at the top AND a
  case in `NetServer.on_act` with argument type checks, or they silently do nothing online.
- Anything new that moves on screen must be added to `NetServer._snapshot` and
  `NetClient.on_snap`, or clients will not see it.
- Bump `Net.PROTOCOL` whenever the wire format changes.
