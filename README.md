# Burrow Wars

Rival rat civilizations dig, build and bonk their way to golden cheese.

A team-based multiplayer voxel digging game: two teams of rats tunnel through a destructible
block world, haul cheese home, raid each other's vaults and build siege machines. Slapstick,
not violent: rats get bonked, drop what they carry and scramble.

**Engine:** Godot 4.7.2 (GDScript, Compatibility renderer). No plugins, no dependencies.
**Platforms:** Windows, Linux, macOS and the web browser (itch.io), keyboard and mouse or a full
controller (Steam Deck at 1280x800).

## Play

1. Open `project.godot` in Godot 4.7.2 (first open imports the art and audio).
2. Press **F5**. Pick **Play vs Bots**, choose the mode, team, class, goal,
   bot skill and the **Rulez** (a preset, or your own rules), then **Start digging!**

From a terminal: `godot --path .`. New players: **Learn to Play** is a five-minute guided match.

**Online:** main menu > **Play Online**: the public server list, join by address, **Host Game** or **Host Free Build**
for friends (UDP port 24565, with an optional playground lobby; a Steam build hosts for Steam
friends by invite instead, see the multiplayer doc). Players on desktop and in the
browser play together. Run an always-on server with `--headless -- --server` (8v8 hosted,
up to 16v16 dedicated, WebSocket for browsers, anti-cheat built in).
See [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md).

**Browser:** `tools/web_build.sh` builds the itch.io version; see [docs/ITCH.md](docs/ITCH.md).

## The game in one minute

Four ways to play (Game Setup), against bots offline or with friends online, on any arena:

- **Cheese Race:** dig (hold left mouse) to find **golden cheese** and carry it home. You crawl
  while carrying, so dash, build highways, or bring an escort. First team to the goal wins.
- **Scrap Race:** mine orange **scrap** and carry it home to bank it; first to the scrap goal
  wins. Bonks knock unbanked scrap loose, and cheese you bank makes your team's scrap worth more.
- **Capture the Cheese:** each base holds a **Giant Cheese Wheel**. Steal theirs and roll it
  onto your pedestal while yours is home. Carrying it is slow on your own and faster the more
  teammates walk beside you ("Many Paws"); G gives it a heavy shove.
- **Mechanical Menagerie:** co-op against clockwork machines. Build and dig by day, defend the
  cheese vault by night with the Tinker Wrench, the Pump Gun and sentries. Survive the nights.

Everywhere:

- **Bonk** enemy rats (left-click them): nobody is hurt, but they drop a cheese.
- **Celestial Moon Cheese** (on by default in Cheese Race and Scrap Race) falls from the sky in
  the middle of the map and on each side. Paws can't hold it; only gizmos can move it.
- **Cheese Express:** cheese that gizmos carry into a base banks itself, with bonus scrap for the
  distance and every different gizmo on the way. The best run of the match is drawn on the
  results screen.
- Spend scrap at the **Workshop** (B, at your base) on ladders, springs, angle springs, wall
  springs, highways, conveyors, office-printer teleporters, desk fans, scissor grabbers, sticky
  hands, clothesline zip-lines, traps, decoys, paperweights, TNT, team blocks and gates, siege
  machines and gear (jetpack, shield, bubble shoes, grapple gloves, paper airplane, mushroom
  bag, magnet). **R** shows in rainbow chalk where every spring, belt, cannon and fan near you
  sends things.
- **Raid** the enemy base: stand in it for 3 seconds to steal a banked cheese. A defender at
  home locks the vault.
- Momentum stacks: conveyors, highways and dashes add to your speed (springs always give the same
  throw, so things follow their chalk paths). **Rat Grapple Gloves**
  let you pick up a teammate and throw them - or catch lit TNT and whip it back, or yank loose
  cheese off a ledge. The **Paper Airplane** glides you off peaks (steeper with cheese).
- **Cheese relay**: G toward a teammate is a pass that bends to meet them; the catch gives a
  1.5 s speed boost. Climb into a team **cannon's barrel** and a teammate can fire you across the map.
- Build siege machines (cannon, crane with a wrecking ball, bulldozer), move them on conveyors,
  throw Mobile TNT and Impulse Grenades.
- **Game Setup** also sets the goal and bot skill, and its **Rulez** button opens a folder of
  match rules on five tabs:
  - **Presets:** six official ones (Standard Burrow, Jam Factory, Express Engineers, Paper-Thin
    Siege, Kitchen Chaos, Clearance Bin) and any you save yourself.
  - **Gizmos & Economy:** starting scrap, scrap multiplier, Workshop prices and free gizmos (a set
    number standing per rat), gizmo durability, the enemy-break refund, Grape Jam modes, Abandoned Gizmos.
  - **Movement & Physics:** gravity, spring power, jump height, run speed, carry slowdown, bonk
    and blast knockback, dig speed.
  - **World & Cheese:** terrain durability, cheese in the ground, Celestial Moon Cheese and how
    often it drops, Setup Phase (up to 300 seconds of building behind a wall) and its scrap, Class
    Roulette, Cheese Rush, Underdog, TNT Madness, Cheese Rain.
  - **Extras** (events during a match): Meteor Shower, Lava Rise, Flash Freeze, Fungal Outbreak,
    Cat Attack, Paper Shredder Blizzard, Dog Sniff, and how often they come.
  Every number is a slider with wide ends (gravity 0.2x to 2.5x, prices 10% to 300%, and so on).
  Online, everyone plays by the host's Rulez and the lobby shows them. The game's owner can also
  change them while a match runs, from the admin panel (F7 > Rulez).
- After each match, a **results screen** tallies everyone's stats (cheese banked, mined and
  stolen, bonks, blocks, TNT, traps, scrap) with an MVP, Silly Ribbons and the Best Delivery;
  emote with the movement keys while the host picks the next game or the lobby.
- **Customize Rat:** pick a hat, a Paper Stock and emotes; everyone sees them online. The party
  hat is free; the rest unlock as your lifetime cheese banked and scrap earned add up (25 cheese
  for the Top Hat ... 1,000 of each for the Crown). New players get three starter goals.
- **Graphics** (Settings > Display): **Papercraft Lite** (the default: the paper look baked into
  textures, light and fast), **Smooth** (clean flat colours), **Potato** (for very slow machines:
  no shadows, shorter draw distance) or **Papercraft** (the full cardboard-and-paper look worked
  out live). Switches live. F3 shows a performance readout.
- **Achievements:** your all-time totals over every finished match (games, wins, cheese, scrap,
  machines scrapped, bonks), twelve milestones, and how close each locked hat is
  (`user://career.cfg`, `scripts/core/career.gd`).
- **Themed arenas** (Game Setup > Map): fifteen handmade maps at rat scale, in every mode -
  Inside a House, Garden, Underground Sewer, Volcanic Ocean, Giant Dumpster, Giant Kitchen,
  Stoner's Basement, Cabin in the Woods, Mushroom Forest, Pinball Arcade, Rat Metropolis, The
  Cheese Moon, The Bedroom, The Office Desk, Blade-Rat City (at night) and Starter Island (a beginner map with working gizmo lines) - plus **The
  Showroom**, with one of every block, gizmo and machine to try. Landmarks stay put; tunnel
  openings, deposits, clutter and smaller features are shuffled every match, always identically
  for both teams. Caves with ladder shafts run under every arena, and each team has a themed
  stash. The rats live there too: dens, nests, carved microvoxel statues and furniture, and a
  dirt patch on the floor always hides something. See [docs/ARENAS.md](docs/ARENAS.md).
- **Free Build** is a creative sandbox with flight, a chisel for microvoxels, a copy/paste
  pantograph, painted blocks, map saving, a Sandbox tab for spawning machines and events, and a
  level editor (F8): place bases and spawns, then play the map against bots.

## Controls

Every key can be rebound (Esc > Settings & Controls). A controller works everywhere, menus
included, and the prompts switch between keys and buttons by themselves.
**The full guide, with screenshots and keyboard and controller side by side:
[docs/CONTROLS.md](docs/CONTROLS.md).**

**Four Smart Pockets** along the bottom: **1 Tools**, **2 Favorites ★** (whatever you starred),
**3 Blocks**, **4 Gizmos**. 1-4, the mouse wheel or LB / RB pick a pocket; Q / E (D-pad Left /
Right), or the pocket's number again, flip to the next item in it. **I** opens Manage Pockets.
Gear has its own badge and key, **Tab**.

**The mouse does what the item in hand does.** Left digs and bonks unless the item has its own
job; right places, throws or grabs. Hold either to repeat.

| Key | Action | Key | Action |
|---|---|---|---|
| WASD / mouse | Move / look | Space | Jump, double jump, climb, swim up; three presses: Ground Slam |
| Shift | Dash | Ctrl | Climb / swim / fly down |
| Caps Lock | Sprint on / off | V | First / third person |
| 1-4, wheel | Pick a pocket | Q / E | Previous / next item in the pocket |
| T / X | Class ability 1 / 2 | Tab | Use your gear |
| F | Pilot a machine, hop in a cannon | G | Drop a cheese; at a teammate: relay pass |
| B | Workshop (at base) | I | Manage Pockets |
| R | Gizmo paths on / off | C | Tool settings (paint colours, blueprint) |
| Z or middle mouse | Squeak Ping (hold: ping wheel) | H | Emotes (hold: emote wheel) |
| Ctrl+K | Respawn at base | Esc | Pause, settings, key rebinding |
| F1 / F3 / F4 | Hide HUD / performance / frame log | F6 / F7 | Spectator camera / admin panel |
| N, F2, F5, F8, F9 | Free Build: fly, debug menu, save map, level editor, load map | Enter | Lobby: start the match (host) |

**Controller:** left stick moves, right stick looks; A jump, B dash (held: down), X gear (or a
machine you are looking at), Y ping (hold: wheel); RT and LT are left and right mouse; LB / RB
pick a pocket; the D-pad flips items (Left / Right) and uses abilities (Up / Down); L3 taps sprint
and held drops a cheese; R3 switches the camera; View opens the Workshop (hold: gizmo paths) and
Start the menu.

## Verify

```
tools/check.sh /path/to/godot
```

`tools/check.sh --fast /path/to/godot` runs the quick subset (about a minute: import, boot and the
fast unit cases); the whole gate below takes about 20 minutes.

Runs editor validation, a boot test, an end-to-end smoke test of the real menu ->
match -> results flow, the gameplay regression suite, and multiplayer tests that start
real server and client processes on localhost. Exit code 0 means all passed. The
gameplay suite simulates whole matches and takes minutes (about 19 headless on
a machine without a GPU); each step has its own time limit (`BW_SUITE_TIMEOUT`,
`BW_STEP_TIMEOUT`), and a step that runs out of time names the case it was in.
See `docs/TEST_RESULTS.md` for what was actually executed and what was not.

On a fresh clone, import the project once before running a test scene on its own
(`godot --headless --path . --editor --quit`, or open it in the editor): until then
Godot has no class cache and reports thousands of bogus "Identifier not declared"
errors. `tools/check.sh` does this first. One case, or a comma list, runs with
`BW_TEST=name godot --headless --path . res://tests/test_runner.tscn`; every
`test_` function must be in the runner's list (it refuses to start otherwise).

## Where things are

- `docs/ONE_PAGE.html` - the match on one page (open it in a browser or print it)
- `docs/GAME_DESIGN.md` - rules as implemented: modes, Extras, Modifiers, hats, results screen
- `docs/BALANCE.md` / `docs/balance.csv` - every tunable number, what it does and where it lives
- `docs/ARCHITECTURE.md` - systems and why they are shaped this way
- `docs/MULTIPLAYER.md` - playing online, hosting, dedicated/public servers, the soak test, netcode
- `docs/RELEASE_PLAN.md`, `docs/ITCH.md` - the release plan and the browser build for itch.io
- `docs/ART_TO_MAKE.md`, `docs/SOUND_LIST.md` - every picture and sound in the game, to redo
- `docs/ASSET_LICENSES.md`, `docs/ART_SPEC.md` - where each asset came from; sizes and formats
- `docs/JAM_SCOPE.md` - the original jam scope (history)
- `docs/CONTROLS.md` - the screen and every control, keyboard and controller
- `docs/DEV_GUIDE.md` - the developer guide: layout, systems, recipes, invariants, status
- `docs/STYLE_GUIDE.md` - the look, juice and photosensitivity rules
- `docs/KNOWN_ISSUES.md`, `docs/NEXT_SESSION.md` - honest status and the next steps

## Art

All of the game's 2D art is a handful of PNGs you can paint over (Aseprite, LibreSprite, Pixelorama):

| File | What it is |
|---|---|
| `assets/rats/<class>.png` | One sprite sheet per class (digger, scout, builder, saboteur): 144x144 cells, 4 columns, one row per animation (idle, run, jump, dig, attack, hurt, build, use, down). Paint team-coloured parts in **magenta**: the game makes the Blue and Red rats from the one drawing. Layout: `docs/rat_sheet_layout.png`. This is the **side** view (turned to the right; mirrored for the left). |
| `assets/rats/<class>_front.png`, `<class>_back.png` | The same rat facing you and facing away, same layout, so players can see whether they're being looked at. Drawn by `tools/rat_views.py` for idle, run and jump; any empty cell (digging, bonking...) shows the side view instead. Paint over them or fill in more rows. |
| `assets/icons/icons.png` | Every gadget, trap, siege, gear, material, tool, ability and menu icon: 16x16 cells, 8 columns. Which icon is where: `docs/icon_sheet_layout.png`. A separate `assets/icons/<id>.png` overrides one icon. |
| `assets/ui/paper_office_theme.tres`, `assets/ui/office_supply/` | The Office-Supply UI: one global theme (cream, manila and sticky-note paper, ink text, tape and clips) and its 9-slice textures. Look and rules: `docs/STYLE_GUIDE.md`, `docs/papercraft/STYLE_GUIDE.md`. |
| `assets/ui/burrow_*.png` | The masthead and the original UI icons. |
| `assets/blocks/<name>.png` | Block textures (32x32, tiling). Scrap has one; drop in `dirt.png`, `stone.png`... and list them in `scripts/world/block_textures.gd` to texture other blocks. Each face picks a random quarter-turn or mirror so runs of a block don't look stamped. `tools/make_block_textures.py` redraws scrap. |
| `assets/hats/<id>.png` | The hats (Customize Rat), drawn facing you, up to 24x22; magenta takes the team colour. `tools/make_hats.py` draws the placeholders (`preview` shows every hat on every class). |
| `assets/fx/<name>.png` | Effect animations (explosion, block breaks per material, hit sparks, dust for dash/jump/landing, water and lava splashes, jetpack flame, pickup, respawn poof, deposit firework): a grid of frames each. Frame size, count, speed and the anchor point are in `scripts/match/fx_sheets.gd`; keep those in step if you redraw one at a different size. |

Tools: `tools/rat_sheets.py` (`preview` shows your rats in both team colours, `pack`/`unpack`
convert between sheets and single frames, `guide` redraws the layout picture) and
`tools/make_icons.py` (regenerates the icon sheet; it overwrites hand edits, so only rerun it to add icons).
`tools/rat_views.py` redraws the front and back sheets (it overwrites them; `preview DIR` lays the three views side by side).
`tools/import_fx.py /path/to/pixelfx` re-renders the effect sheets from the [pixelfx](https://github.com/patch-gg/pixelfx)
library (needs Node 18+; edit its list to swap, recolour or add effects; it overwrites `assets/fx/`), and
`tools/make_sfx.py` remakes the placeholder `splash`, `sizzle`, `squeak`, `pop` and `toot` sounds.
Gizmos, machines and props are modelled in code from paper and cardboard parts (`scripts/world/gizmo_models.gd`, `scripts/actors/paw_props.gd`); blocks use the paper shaders.

## Credits

The full list of every asset, its source and licence is in [docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md); the sizes and layouts new art and sound must follow are in [docs/ART_SPEC.md](docs/ART_SPEC.md). The game's own Credits & Licences page (main menu) shows the notices it ships with.

Music (Sneak Rat, Mr Bones, Ratcano Run, Rat Grass Valley, Sprinkle Ring) is made for Burrow Wars by the team.
Rat sprites, UI icons and most sound effects are placeholders carried over from Burrow Wars
v0.15.1 and are being redone (see docs/ART_TO_MAKE.md and docs/SOUND_LIST.md). All code in
this repository is new.

Effect animations in `assets/fx/` are rendered from [pixelfx](https://github.com/patch-gg/pixelfx)
by Patch and Hugo Duprez, MIT License (see `assets/fx/LICENSE-pixelfx.txt`); some recoloured. The `splash`, `sizzle`, `squeak`, `pop` and `toot` sounds are
synthesised placeholders made by `tools/make_sfx.py`.

## License

Copyright (c) 2026 Beanidip. **All rights reserved.** Burrow Wars, its code, art, sound and
music are proprietary: no part of it may be copied, modified, redistributed or reused without
written permission. Released builds may be downloaded and played for personal use. See
[LICENSE](LICENSE). Third-party components (Godot Engine, pixelfx) keep their own licences,
listed in the game's Credits & Licences screen and in docs/ASSET_LICENSES.md.
