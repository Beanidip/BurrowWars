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
2. Press **F5**. Pick **Cheese Race / Scrap Race (Bots)**, choose the mode, team, class, goal,
   bot skill and any Extras or Modifiers, then **Start digging!**

From a terminal: `godot --path .`. New players: **Learn to Play** is a five-minute guided match.

**Online:** main menu > **Play Online**: the public server list, join by address, or **Host a Race**
for friends (UDP port 24565, with an optional playground lobby). Players on desktop and in the
browser play together. Run an always-on server with `--headless -- --server` (8v8 hosted,
up to 16v16 dedicated, WebSocket for browsers, anti-cheat built in).
See [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md).

**Browser:** `tools/web_build.sh` builds the itch.io version; see [docs/ITCH.md](docs/ITCH.md).

## The game in one minute

- **Cheese Race:** dig (hold left mouse) to find **golden cheese** and carry it home. You crawl
  while carrying, so dash, build highways, or bring an escort. First team to the goal wins.
- **Scrap Race:** mine orange **scrap** and carry it home to bank it; first to the scrap goal
  wins. Bonks knock unbanked scrap loose, and cheese you bank makes your team's scrap worth more.
- **Bonk** enemy rats (left-click them): nobody is hurt, but they drop a cheese.
- Spend scrap at the **workshop** (B, at your base) on ladders, springs, highways, conveyors,
  teleporters, traps, decoys, TNT, gear (jetpack, shield, bubble shoes, grapple gloves, paper airplane) and team gates.
- **Raid** the enemy base: stand in it for 3 seconds to steal a banked cheese. A defender at
  home locks the vault.
- Momentum stacks: springs, conveyors, highways and dashes add to your speed. **Rat Grapple Gloves**
  let you pick up a teammate and throw them - or catch lit TNT and whip it back, or yank loose
  cheese off a ledge. The **Paper Airplane** glides you off peaks (steeper with cheese).
- **Cheese relay**: G toward a teammate is a pass that bends to meet them; the catch gives a
  1.5 s speed boost. Climb into a team **cannon's barrel** and a teammate can fire you across the map.
- Build siege machines (cannon, crane with a wrecking ball, bulldozer), move them on conveyors,
  throw Mobile TNT and Impulse Grenades.
- **Extras** (events during a match): Meteor Shower, Lava Rise, Flash Freeze, Fungal Outbreak,
  Cat Attack.
- **Modifiers** (rule changes): Setup Phase (75 seconds of building behind a wall with 20 scrap
  each to spend, Scouts sneaking across from 30 s in to lay traps), Super Springs, Low Gravity, TNT Madness, Class Roulette,
  Scrap Rush, Fragile World, Cheese Rain, Underdog (a team well behind earns scrap to catch up),
  Cheese Rush (twice a match, banked cheese counts double for 30 s).
- After each match, a **results screen** tallies everyone's stats (cheese banked, mined and
  stolen, bonks, blocks, TNT, traps, scrap) with an MVP; emote with the movement keys while the
  host picks the next game or the lobby.
- **Customize Rat:** pick a hat; everyone sees it online. The party hat is free; the rest unlock
  as your lifetime cheese banked and scrap earned add up (25 cheese for the Top Hat ... 1,000 of each
  for the Crown).
- **Graphics** (Settings > Display): **Papercraft Lite** (the default: the paper look baked into
  textures, light and fast), **Smooth** (clean flat colours), **Potato** (for very slow machines:
  no shadows, shorter draw distance) or **Papercraft** (the full cardboard-and-paper look worked
  out live). Switches live.
- **Achievements:** your all-time totals over every finished match (games, wins, cheese, scrap,
  machines scrapped, bonks), twelve milestones, and how close each locked hat is
  (`user://career.cfg`, `scripts/core/career.gd`).
- **Themed arenas** (Game Setup > Map): ten handmade maps at rat scale, in every mode - Inside a
  House, Garden, Underground Sewer, Volcanic Ocean, Giant Dumpster, Giant Kitchen, Stoner's
  Basement, Cabin in the Woods, Mushroom Forest and Pinball Arcade. Landmarks stay put; tunnel
  openings, deposits, clutter and smaller features are shuffled every match, always identically
  for both teams. Caves with ladder shafts run under every arena, cheese, scrap and obsidian
  show in the cave walls all over the map, and each team has a themed stash (the CRT TV, the
  bunk mattresses, a toy chest...). The rats live there too: arcade cabinets, TVs, couches,
  tables and mushrooms are hollowed into dens and nests with ladders between them, and a dirt
  patch on the floor always hides something - a cache, a hideout, a shortcut to the caves, a
  smugglers' run to the middle, an escape tunnel by the base, or a whole underground
  settlement. See [docs/ARENAS.md](docs/ARENAS.md).
- **Free Build** is a creative sandbox with flight, a chisel for microvoxels, a copy/paste
  pantograph, painted blocks and map saving.

## Controls

Every key can be rebound (Esc > Settings & Controls). A controller works everywhere, menus
included; its layout is in the pause menu (Esc / Start) during a match. On the results screen, W A S D and Space emote.
**The full guide, with screenshots of the screen, the Pack, the Workshop and the pause menu, and keyboard and controller side by side: [docs/CONTROLS.md](docs/CONTROLS.md).**

**The hotbar and the quick keys.** Along the bottom: one bar of nine slots, and beside it four
quick keys in a + shape, like a D-pad. Each pair of slots has a job, named above it:

| Slots | Job | For example |
|---|---|---|
| 1-2 | Blocks | dirt, stone, ice, team blocks |
| 3-4 | Mobility | ladders, springs, highways, conveyors |
| 5-6 | Traps & defense | traps, TNT, gates, sentries |
| 7-8 | Weapons & tools | the Wrench and Pump Gun (Menagerie), Pantograph and Colour Brush |
| 9 | Flex | anything but gear: a spare block, a siege machine, the Chisel, a second ability |

The mouse wheel (LB / RB on a controller) steps through the whole bar a slot at a time, wrapping
from 9 to 1; 1-9 pick a slot directly. Selecting only takes the item in hand (gold outline). An
empty slot keeps its job; a used-up stack stays where it is and reads 0. Above the bar: what's in
hand and what each trigger does with it ("LMB Dig - RMB Deploy"); under the crosshair, what the
place trigger would do there, or why it can't ("Occupied", "Need 1 stone").

| Quick key | Key | Controller | Does |
|---|---|---|---|
| Left | Q | D-pad left | the selected slot takes the previous thing of its kind from your Pack |
| Right | E | D-pad right | the selected slot takes the next thing of its kind from your Pack |
| Down | R | D-pad down | your weapon: the last of Bonk, Wrench or Pump Gun you held (Bonk at first) |
| Up | T | D-pad up | your class ability (X: the second one) |
| Gear | Tab | X (when not at a machine) | the gear you wear: Jetpack burst, raise the Shield, Bubble Shoes on / off, eat a mushroom, open / close the Paper Airplane; the Grapple Gloves go in hand instead (right mouse grabs a teammate, lit TNT or a wind-up, or yanks loose cheese; hold to throw; Tab again puts them away) |

Q and E change what's *in* the slot, and the slot keeps it: with Dirt in slot 1, E gives Stone,
Ice, Obsidian, a painted block... in turn (skipping whatever is already on another slot), and the
one it held goes back in the Pack. In a trap slot they step through your traps, in a tools slot
through the tools. Their arms (teal) show what they'd swap in, and are dimmed when there's nothing
else of that kind. R takes the weapon up and selects its slot, or holds it off the bar (the R arm
outlined) until you pick a slot again. **Gear** has its own slot, labelled GEAR, left of the +:
you wear one piece at a time, so it never takes a bar slot. Tab uses it straight away, whatever is
in hand; on a controller X does, unless you're at or looking at a machine (with no gear worn, X
still votes Ready in the Menagerie, which is also in the pause menu).

**The Pack (I, or View on a controller - anywhere).** Everything you have: your class's
abilities, Bonk and the Menagerie weapons, the gear you wear, traps and gadgets, every block, the
Chisel, Pantograph and Colour Brush, and the cheese and scrap you carry. Point at an entry (or
focus it with a controller): its legal slots light up, and an inspector says what it is and where
it can go. Click and drag it onto the bar (the slots it fits glow gold while you drag), or press
1-9 to put it in that slot (a slot of the wrong job says why and changes nothing; two items
that both fit swap). On a controller, A opens **Choose slot**: LB / RB or the stick move, A places,
B cancels. Workshop, Pack, Stash, Class and Colours always sit in the same tab positions; a tab you
can't use here opens on why.

Buying says where the item went: "Spring in slot 3. 6 scrap left", or "added to Pack" with an
Assign button when its pair is full. New gadgets fill the first empty slot of their pair, never
Flex. Your layout (and last weapon) is saved per class and mode (`user://loadouts.cfg`); a saved one is checked as it
loads, so an item in a slot it no longer fits moves to a free slot of its pair or waits in the Pack.

**The mouse does what the item in hand does.** Left digs and bonks unless the item has its own job:

| In hand | Left mouse | Right mouse |
|---|---|---|
| A block | Dig / bonk | Place |
| A gadget (trap, machine, TNT...) | Dig / bonk | Place / throw (Ctrl: set down gently) |
| Chisel | Carve a microvoxel | Add one (in your selected block) |
| Pantograph | Mark two corners to copy | Paste |
| Paintbrush | Paint the block | Pick up its colour |
| Grapple Gloves (after Tab) | Dig / bonk | Grab; hold to charge a throw |
| Tinker Wrench | Whack a machine (else dig) | Repair / upgrade a sentry |
| Pump Gun | Pump (hooks on first) | Hook on / let go |
| Abilities | First ability | Second ability |

| Key | Action | Key | Action |
|---|---|---|---|
| WASD / mouse | Move / look | Space | Jump, double jump, climb, swim up |
| Shift | Dash | Ctrl | Sprint; climb / fly down |
| Mouse wheel | Step through the hotbar | Alt + wheel | Camera distance |
| C | Tool settings: paint colours, or turn / mirror / flip / invert a blueprint | T / X | Class ability 1 / 2 |
| F | Use / pilot a siege machine; climb into a cannon a teammate is manning (F or Space climbs out); Menagerie by day: vote for night | G | Drop one cheese; looking at a teammate: a relay pass |
| B | Workshop (at base; Builder anywhere) / team stash | I | Pack |
| V | First / third person | Ctrl+K | Respawn at base |
| Esc | Pause, settings, key rebinding | N, F5, F9 | Free Build: fly, save map, load map |

**Controller:** left stick moves, right stick looks; A jump, B dash (held: climb down), X gear
(or a machine when you're at or looking at one), Y tool settings; RT and LT are left and right
mouse; LB / RB step through the hotbar; the D-pad is the + of quick keys (Up ability, Left / Right
swap the slot's item, Down weapon); L3 taps sprint on / off and held drops a cheese; R3 switches
the camera; View opens the workshop and Start the menu.

## Verify

```
tools/check.sh /path/to/godot
```

Runs editor validation, a boot test, an end-to-end smoke test of the real menu ->
match -> results flow, the gameplay regression suite, and multiplayer tests that start
real server and client processes on localhost. Exit code 0 means all passed. The
gameplay suite simulates whole matches and takes minutes (about 6 headless on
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

- `docs/GAME_DESIGN.md` - rules as implemented: modes, Extras, Modifiers, hats, results screen
- `docs/BALANCE.md` / `docs/balance.csv` - every tunable number, what it does and where it lives
- `docs/ARCHITECTURE.md` - systems and why they are shaped this way
- `docs/MULTIPLAYER.md` - playing online, hosting, dedicated/public servers, the soak test, netcode
- `docs/RELEASE_PLAN.md`, `docs/ITCH.md` - the release plan and the browser build for itch.io
- `docs/ART_TO_MAKE.md`, `docs/SOUND_LIST.md` - every picture and sound in the game, to redo
- `docs/ASSET_LICENSES.md`, `docs/ART_SPEC.md` - where each asset came from; sizes and formats
- `docs/JAM_SCOPE.md` - the original jam scope (history)
- `docs/KNOWN_ISSUES.md`, `docs/NEXT_SESSION.md` - honest status and the next steps

## Art

All of the game's 2D art is a handful of PNGs you can paint over (Aseprite, LibreSprite, Pixelorama):

| File | What it is |
|---|---|
| `assets/rats/<class>.png` | One sprite sheet per class (digger, scout, builder, saboteur): 72x72 cells, 4 columns, one row per animation (idle, run, jump, dig, attack, hurt, build, use, down). Paint team-coloured parts in **magenta**: the game makes the Blue and Red rats from the one drawing. Layout: `docs/rat_sheet_layout.png`. This is the **side** view (turned to the right; mirrored for the left). |
| `assets/rats/<class>_front.png`, `<class>_back.png` | The same rat facing you and facing away, same layout, so players can see whether they're being looked at. Drawn by `tools/rat_views.py` for idle, run and jump; any empty cell (digging, bonking...) shows the side view instead. Paint over them or fill in more rows. |
| `assets/icons/icons.png` | Every gadget, trap, siege, gear, material, tool, ability and menu icon: 16x16 cells, 8 columns. Which icon is where: `docs/icon_sheet_layout.png`. A separate `assets/icons/<id>.png` overrides one icon. |
| `assets/ui/panel_frame.png` | The menu panel (wood and the blue/red frame), a 9-slice: the outer 22 px on each side are frame and corners, the middle stretches. |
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
Other blocks, gadgets and siege machines are still drawn in code from flat colours.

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
