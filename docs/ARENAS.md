# Themed arenas

Ten handmade maps at rat scale, picked from **Game Setup > Map** (and the Free Build map row):
"Arena: Inside a House" and so on, listed after "New map from the seed". They work in every
mode: Cheese Race, Scrap Race, Mechanical Menagerie, Free Build, the tutorial-free practice
modes, hosted online games and the playground lobby.

Code: `scripts/world/arenas.gd` (the list, the build pipeline, route checks, nest sites),
`scripts/world/arena_kit.gd` (the building kit), `scripts/world/arenas/<id>.gd` (one per arena).

## Scale

A rat is one block tall and one block wide. It steps up one block, jumps about 1.4 blocks
(2.6 with a double jump), climbs ladders and swims. The arenas are built around that:

- Every doorway, tunnel, pipe and crawlspace is at least two blocks high, so a rat carrying
  cheese fits.
- Every climb you are meant to use without building has a ladder, or stairs of one-block
  steps. A ladder's top rung is level with the platform it leads onto, with open air over
  both, so you can step off. Stairs end right against the platform they reach, at its height.
- Furniture is huge: a couch seat is 7 blocks up, a dining table 15, a kitchen counter 19,
  the fridge 30.
- Nothing reaches the top of the world (y 63), so every top is something you can stand on.

## How an arena is built (Arenas.generate)

1. The arena script builds team 0's half (x < 64). Its random number generator is seeded from
   the arena and the match seed, so the same seed always gives the same layout. The script
   picks among hand-placed spots for the details that change each match.
2. Both bases are stamped in (the same 8 x 8 platforms in opposite corners every mode uses).
3. Cheese and scrap are topped up to what the match needs: buried blocks, at least 18 blocks
   from the base.
4. The half is turned 180 degrees onto the other half. **Both teams get identical terrain,
   resources, hazards and routes, whatever the roll.**
5. Water and lava are sealed into their banks.
6. Mechanical Menagerie only: one of the two bases is picked at random for the colony (the
   map is turned round so it becomes team 0's corner), and ten nest sites are chosen around
   the other base.

Online, the host builds the map and every player is sent the finished world, including every
change made to it since (late joiners too), so everyone has the same layout.

### Fixed and shuffled

Each arena keeps its bases, signature landmarks and main routes in place, so it is recognisable
from match to match. The shuffled details are listed per arena below: tunnel openings,
deposits, clutter, smaller points of interest, trees, mushrooms, puddles and lava pockets.

Because the halves are mirror copies, a one-off centrepiece (the dining table, the coffee
table and bong, the cistern, the volcano, the giant mushroom, the pinball table, the kitchen
table) stands in the middle, shared by both teams. Pieces that belong to a side (couches, TVs,
posters, cabinets, sheds) come in pairs, one per team.

### Mechanical Menagerie

- The colony's base is chosen at random (`flipped` in the result). Since the arena is the same
  both ways round, either choice plays the same, but the colony's corner, and which way the
  sun and backdrop face, change.
- Nests go 8 to 30 blocks from the far base's centre, outside both bases, on open floor that a
  machine can walk to from the far base and back from. Since the vault and the far base are
  linked on foot both ways, every nest has a walking route to the vault.
- The machines' own flow-field navigation then takes them there (they dig when blocked).

## Bots on arenas

At match start (`Match.home_field`) the arena gets a walking-distance map to the base door,
built from the same walk model as the route checks below. A bot carrying cheese home follows it
downhill: through doorways, along pipes, up ladders and stairs, across reefs. When it is off
the map (in a tunnel it dug itself) it falls back to digging straight home. Team 1 reads the
map turned round. In a test, a bot carrying cheese gets from the enemy's door to its own base
on every arena in 60 to 105 seconds, picking up more cheese on the way.

## The arenas

| Arena | What's there | Fixed | Shuffled each match |
|---|---|---|---|
| **Inside a House** | Each team has a living room (the base in its corner) and a dining room behind it, both opening onto the long hallway. A crawlspace runs between the joists under the floorboards. The walls are hollow, with mouse holes into the cavity. You can play under the couch, and climb the pillows onto it, the chairs onto the dining table, and the bookshelf. | Rooms, hallway, doorways, couch, dining table and chairs, bookshelf | Floor hatches into the crawlspace, mouse holes, cheese under the couch, toy blocks, the potted plant, radiator scrap, deposits |
| **Garden** | A lawn over deep soil full of worm tunnels. Raised beds with sunflowers whose heads are platforms, bean poles and a tomato bush. A compost heap stuffed with scraps, a big oak with a ladder of vines, stepping stones, a picket fence, and a birdbath in the middle. | Beds and plants, the oak, compost heap, birdbath, stepping stones, fence | Worm-hole openings, puddles, toadstools, the gnome, the watering can (scrap), flowers, deposits |
| **Underground Sewer** | Brick and stone under a city street. Each base sits in a brick chamber, with a pipe and a passage to the main drain: a round tunnel with a water channel and ledges either side. The drain runs to the great cistern in the middle, a ring ledge over a deep pool. There is an overflow chamber with ledges, and manhole shafts up to the street. | Base chambers, main and cross drains, cistern, overflow chamber, pipes | Side tunnels, open manholes, plank crossings, junk piles (scrap), cheese on the ledges, lamps |
| **Volcanic Ocean** | Each base is on a sand island. Coral reefs rise just above the water as causeways, the way home with cheese, and some arch into coral tunnels. In the middle stands the volcano: two entrance tunnels lead to ring galleries, a ladder shaft climbs between them, lava glows in alcoves, and a lava lake fills the crater. There is a wreck islet, and a tunnel under the seabed from each island. **The volcano never moves.** | Islands, main reef causeways, the volcano and its tunnels, crater, wreck islet, undersea tunnel | Which reef stretches are tunnels, the volcano's lava pockets, the wreck's cargo (scrap), reef cheese, coral heads |
| **Giant Dumpster** | Both bases sit inside a towering green bin, on a floor of packed trash. Cardboard boxes you walk through, cans and a bottle on their sides (tunnels), heaped bin bags, a cardboard deck as a second level with ramps up, and a tyre stack with a ladder in the middle. | Walls, the trash bed's shape, boxes, cans, bottle, deck and ramps, tyre stack | Pizza boxes (cheese), banana peels, extra bags, bottle caps and foil (scrap), deposits |
| **Giant Kitchen** | Raid at every height. On the tiled floor, each team has a run of cabinets with a toe-kick tunnel under them and open doors into their shelves. Above is a granite counter with the sink (full of water) and the stove. The open fridge has glass shelves of cheese, open shelving hangs above the counter, and a round table with chairs stands in the middle. The ways up are cookbook stairs and the towel ladder. | Cabinets, counter, sink, stove, fridge, upper shelves, table, cookbook stairs, towel ladder | Which cabinet doors are open and what's inside, which burners are on (lava), fridge cheese, clutter on the floor |
| **Stoner's Basement** | A concrete floor and cinder-block walls. The long coffee table in the middle has the bong at its centre and an ashtray at each end; climb it by magazines and pizza boxes, or a ladder up a leg. Each team has a couch facing the table (room to chase about under it, cheese and coins down the cushions), a CRT TV glowing on a stand of VHS tapes (with ladders to the top), and a peace-sign poster. | Table, bong, ashtrays, couches, TVs, posters, the climbs | What's in the couch, bean bag, lava lamp, pizza boxes, beer cans (scrap), laundry, sump drains to the tunnels |
| **Cabin in the Woods** | A log cabin on posts in a clearing. Under it is a crawlspace, reached through gaps in the skirting or down trapdoors. Inside are the chimney and fire in the middle, bunk beds and a pantry, with porch steps to a door on each side. Around it are pine woods over rolling ground, a creek with a log bridge, and a tool shed by each base. | Cabin (floor, walls, roof, chimney, doors, porches, bunks, pantry), creek and bridge, sheds, the lie of the land | Pines and boulders, skirting gaps, trapdoors, pantry stock, the shed's tools (scrap), toadstools |
| **Mushroom Forest** | Giant mushrooms with hollow stems. Each has a doorway at the foot and rooms one above another, joined by a ladder that comes out onto the cap. The greatest one stands in the middle. Also hollow logs, glowing fungi, a fairy ring, and glow-lit caves below. | The giant mushrooms (sizes, rooms, ladders, doors), fairy ring | Windows, what's in the rooms, fallen logs, glowing fungi, toadstools, the spring pool, deposits |
| **Pinball Arcade** | A carpeted floor with three tall arcade cabinets per team. Each cabinet has a coin door into a room of coins, a stool up to the control panel, and a glowing screen. The two-ended pinball table in the middle stands 13 blocks up, with ramps from the floor, flippers, a drain hole (a quick way down), bumpers (wall springs that shove you), slingshots, a raised lane and glass rails. A claw machine holds plush toys and cheese. | Cabinets, the pinball table and everything on it, ramps, claw machine | Steel balls on the playfield (scrap), popcorn, cabinet coins, gum, soda puddles |

## Checks

- `tests/test_runner.gd`:
  - `arenas_fair_and_connected`: for each arena, the same seed gives the same arena and another seed shuffles it. Red's half is Blue's turned round, cheese, scrap, dirt, stone, water and lava are split evenly, and there is enough cheese and scrap for the match. A rat walks base to base and back without digging, building or double jumping, and nothing touches the top of the world.
  - `arenas_menagerie_both_bases`: on every arena, with the colony in each corner, there are ten nests, each round the far base with a walking route to the vault. A Menagerie match on an arena gets its nest sites.
  - `arenas_carriers_get_home`: on every arena, a rat spawns on its base floor, and a bot (the real controller) carries cheese from the enemy's door home.
- `tests/smoke_runner.gd`: the ten arenas are in the map dropdown, and picking one chooses it.
- Dev rigs in `tests/dev/`:
  - `arena_check.tscn` (`ARENAS=a,b SEED=n`): build times, splits per half, routes and nests, with the Menagerie on and off.
  - `arena_shot.tscn` (`ARENA=id OUT=dir MODE=free|race|menagerie`): screenshots.
  - `arena_bot.tscn` (`ARENA=id SECS=n EVERY=s`): traces a cheese-carrying bot.

Build times on the test machine are about 1 to 1.5 s per arena, and 1.4 to 3.4 s with the
Menagerie (the route search for the nests). This happens behind the loading screen.

## Adding an arena

1. Make `scripts/world/arenas/<id>.gd` extending `ArenaKit`. Build team 0's half in `build()`
   (x < 64; `put` and `box` clip the rest). The base corner (x, z < 22) is cleared by
   `base_pocket`, and the middle (x 63/64, z 63/64) is shared with the other team.
2. Use `pick` / `pick_n` / `rng` for anything that should change per match. Never use the
   global random functions.
3. Add `[id, name, preload(...)]` to `Arenas.LIST`.
4. Run `arena_check` and the three arena tests, then look at it with `arena_shot`.
