# Next session handoff

Updated 2026-12-09 (v2.3.0). Work happens on `feat/paper-office-ui-theme`; `main` holds the
last version the developer asked to publish, and `legacy-build` the one before it.

## Start here

1. `tools/check.sh /path/to/godot` - must be green before touching anything (about 10
   minutes headless; it includes multiplayer tests with real server and client processes).
   While working, `tools/check.sh --fast /path/to/godot` runs the core unit subset in about
   11 s; the whole gate again before the branch is done.
2. Read `docs/KNOWN_ISSUES.md` and `docs/RELEASE_PLAN.md` (Phase 1 is the itch alpha).

## Where things stand

- The developer has played the current builds on Windows, macOS, Linux and the web.
- The developer is redrawing the art and redoing the sounds (`docs/ART_TO_MAKE.md`,
  `docs/SOUND_LIST.md`, layouts in `docs/ART_SPEC.md`). New files drop in at the same paths.
- Public servers and a bug-report channel are planned for later.

## Likely next work

1. **Playtest feedback** from the developer (balance, HUD, Menagerie pacing).
2. **Before the itch alpha:** a "Report a bug" link and the log-file location in the menu;
   one public `wss://` server listed in `servers.json`.
3. **Bots:** class abilities, machines and Mobile TNT against gates.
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
