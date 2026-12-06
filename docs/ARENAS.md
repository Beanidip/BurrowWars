# Themed arenas

Ten handmade maps at rat scale, picked from **Game Setup > Map** (and the Free Build map row):
"Arena: Inside a House" and so on, listed after "New map from the seed" (in the Menagerie,
after "Cavern Fields (new)" and "Island (new)": one dropdown for every map, with the seed box
beside it). They work in every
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
2. The shared underground pass (`ArenaKit.underground`, below) digs the caves, sets the riches
   and plants small mushrooms.
3. Both bases are stamped in (the same 8 x 8 platforms in opposite corners every mode uses).
4. Cheese and scrap are topped up to what the match needs, at least 18 blocks from the base,
   set where they touch open air so you can see them.
5. The half is turned 180 degrees onto the other half. **Both teams get identical terrain,
   resources, hazards and routes, whatever the roll.**
6. Water and lava are sealed into their banks.
7. Mechanical Menagerie only: one of the two bases is picked at random for the colony (the
   map is turned round so it becomes team 0's corner), and ten nest sites are chosen around
   the other base.

Online, the host builds the map and every player is sent the finished world, including every
change made to it since (late joiners too), so everyone has the same layout.

### Underground, riches and stashes (every arena)

Run after the arena's own `build()`, so every map gets it:

- **Caves.** Nine cave networks per half, of the same kind as the generated map's: a room
  deep in the ground sending two or three winding tunnels off, which rise, fall and fork.
  They only carve natural ground (dirt, stone, grass) below the floors, crawlspaces and drains
  (`cave_top()`, F - 9; the Volcanic Ocean keeps them under its seabed at F - 15), never next to
  water and never within 22 blocks of a base. The bottom few layers fill with lava, as on the
  generated map.
- **Ladder shafts.** Up to three per half, from open walking floor down to the nearest cave
  room: a 2 x 2 shaft with a ladder, a walking tunnel from its foot into the room, and a stone
  rim with obsidian corners and a glow lamp round the top so you can spot it. The Volcanic
  Ocean has too little open floor, so its caves join the undersea tunnel (`cave_links()`).
- **Riches.** In every 16 x 16 sector away from the base: a scrap vein in a cave wall, a cheese
  in a cave wall with a glow crystal over it, and in half of them an obsidian seam. They are
  always set where they touch the cave, so you can see them. Glow crystals cast real cyan
  light on the cave round them: a small pool of lights and soft halos follows the crystals
  nearest the camera (`scripts/match/crystal_glow.gd`; 8 lights on Papercraft, 4 on Smooth,
  halos only on Potato), and the crystals shimmer gently.
- **Small mushrooms.** About eight on the floor and six in the caves: a stem one to three high
  under a 3 x 3 cap. Break the cap for a burst of speed. They only go where there is room all
  round, so they never block a way through.
- **Stashes.** A themed container per team, heaped with scrap, stone and obsidian, with cheese
  on top and a glow lamp on its corner (`bin` / `stash` in the kit). They are in the list below.

### Rat civilisation (every arena)

The human world is the terrain; the rats' civilisation is the level design. Big objects are
hollow and lived in, and the ground hides the rats' works.

- **The dirt rule.** A patch of dirt on a floor means something is under it. Every dirt-plugged
  secret starts at a dirt patch, and digging down through it (at most 7 blocks of dirt, cheese
  or scrap) opens a stair into it. The rats' secrets are placed by `rat_secrets()` (run by
  `underground()`, after the caves and mushrooms) on open floor a rat can walk to from its base,
  at least 13 blocks apart, shuffled by the seed. Each half gets the same set, turned round.

  | Secret | Where | What's down there |
  |---|---|---|
  | **Escape tunnel** (1) | 21-30 blocks from the base | An open stair (no plug) by a lantern, straight down to the nearest cave room: a quick way out of a raided base, and in the Menagerie a way round a breach. |
  | **Emergency supplies** (1) | 21-30 blocks from the base | A small room of scrap and a plank to rebuild with. No cheese, as it is close to the base door. |
  | **Smugglers' run** (1) | 30-52 blocks out | A stair down, then a tunnel straight under everything to the middle of the map, where it meets the other team's run. A cubby halfway has dropped scrap. A flanking route for raids, and a way in for machines. |
  | **Shortcut** (2) | over 30 blocks out | A stair down to the nearest cave room. |
  | **Hideout** (2) | over 30 blocks out | A 5 x 5 room with a nest, cheese, a little matchstick table and sometimes a curio, with a back door into the caves when one is near. |
  | **Cache** (3) | over 30 blocks out | A 3 x 3 room with scrap and scraps of food. |
  | **Settlement** (3 rolls in 4) | deep under the map | A lantern-lit square of huts, a workshop, cheese on a bench and a shrine, with roads to the nearest cave rooms and ladder shafts. It has its own ladder chimney up to the floor, plugged with dirt. |

  Each kind goes in only where it fits (dry ground, a 3 x 3 open floor), so the Volcanic
  Ocean, with little floor, gets fewer: its escape tunnel and supplies, hideouts, and a run
  when the seabed allows.

- **Dens.** Hollow things are lived in: a nest of shredded material (paper, fabric or junk,
  by theme), cheese (two in kitchens, none in electronics), scrap, sometimes a curio (a shrine,
  a hoard, a library of paper scraps, a sprung trap), gnaw marks, chewed wires and a lantern.
  They are recorded so the tests can walk to them.
- **What's inside what.** Electronics hold scrap and circuit boards, furniture holds bedding
  and stashes, kitchens hold cheese.
  - House: the couches (a ladder up from the crawlspace, a shaft at the back to the top, a
    peephole), the dining table (a ladder up a leg), the bookshelf's top shelf, the plant pot,
    nests in the wall cavities by the mouse holes.
  - Garden: larders under dirt patches in the raised beds, the hollow oak (den and a ladder
    to a knothole), a chamber in the compost heap, the hollow gnome.
  - Sewer: nests on the overflow chamber's ledges.
  - Volcanic Ocean: a sailcloth bed and hoard in the wreck's bow, a smugglers' den off the
    undersea tunnel, a hermit's den in the volcano wall.
  - Dumpster: the bin bags (lived-in bags) and the cardboard boxes.
  - Kitchen: ladders up through the cabinets' toe-kick and shelves, holes gnawed between
    cabinets, dens in the closed cabinets, pipes and a junk den under the sink.
  - Basement: inside the couches (springs, a ladder up from below, a shaft out the back),
    the TVs (an electronics den, cables, a hole in the top), the bean bag, a side-table drawer.
  - Cabin: a nest under the bottom bunk, a junk den in the crawlspace, a den in each shed.
  - Mushroom Forest: bedding on every floor of the giant mushrooms, a nest at the top, dens
    in the hollow logs, curios in the big stems.
  - Pinball Arcade: each cabinet has a circuit-board floor (traces of scrap and gold, chips)
    and a nest under the marquee, joined by ladders up from the coin room and out the roof,
    with a hole gnawed onto the control panel.
- **In each mode.** In a raid, the runs and shortcuts are flanking routes and the caches and
  hideouts are contested stashes. In the Mechanical Menagerie, the escape tunnel and supplies
  near the base are the way out and the spare material, the rooms' narrow stairs are
  chokepoints, and a run that has been dug open is a way in from the middle worth guarding.
- **Scale.** Everything is built round a one-block rat: tunnels are two high, stairs drop one
  block every two steps, nests are one high with a doorway, and bedding never fills a
  two-high passage.

### Fixed and shuffled

Each arena keeps its bases, signature landmarks and main routes in place, so it is recognisable
from match to match. The shuffled details are listed per arena below: tunnel openings,
deposits, clutter, smaller points of interest, trees, mushrooms, puddles and lava pockets.

Because the halves are mirror copies, a one-off centrepiece (the dining table, the coffee
table and bong, the cistern, the volcano, the giant mushroom, the pinball table, the kitchen
table) stands in the middle, shared by both teams. Pieces that belong to a side (couches, TVs,
posters, cabinets, sheds) come in pairs, one per team.

### Mechanical Menagerie

- The colony always takes team 0's base. The arena is the same turned round, so the other
  corner would play exactly the same (turning the whole map round, as an earlier version did,
  changed nothing and cost a full pass over the world).
- Nests go 8 to 30 blocks from the far base's centre, outside both bases, on open floor that a
  machine can walk to from the far base and back from. Since the vault and the far base are
  linked on foot both ways, every nest has a walking route to the vault.
- The machines' own flow-field navigation then takes them there (they dig when blocked).
- The nests' walking check reuses the bots' walking field from the vault door: the places a
  rat can walk to and back from are the same set from either base once the two are linked.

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
| **Inside a House** | Each team has a living room (the base in its corner) and a dining room behind it, both opening onto the long hallway. A crawlspace runs between the joists under the floorboards. The walls are hollow, with mouse holes into the cavity. You can play under the couch, and climb the pillows onto it, the chairs onto the dining table, and the bookshelf. | Rooms, hallway, doorways, couch, dining table and chairs, bookshelf | Floor hatches into the crawlspace, mouse holes, cheese under the couch, the toy chest (scrap, toy blocks, stone, obsidian, cheese), toy blocks, the potted plant, radiator scrap, deposits |
| **Garden** | A lawn over deep soil full of worm tunnels. Raised beds with sunflowers whose heads are platforms, bean poles and a tomato bush. A compost heap stuffed with scraps, a big oak with a ladder of vines, stepping stones, a picket fence, and a birdbath in the middle. | Beds and plants, the oak, compost heap, birdbath, stepping stones, fence | Worm-hole openings, puddles, toadstools, the gnome, the watering can (scrap), a big pot of soil and junk (scrap, stone, obsidian, cheese), flowers, deposits |
| **Underground Sewer** | Brick and stone under a city street. Each base sits in a brick chamber, with a pipe and a passage to the main drain: a round tunnel with a water channel and ledges either side. The drain runs to the great cistern in the middle, a ring ledge over a deep pool. There is an overflow chamber with ledges, and manhole shafts up to the street. | Base chambers, main and cross drains, cistern, overflow chamber, pipes | Side tunnels, open manholes, plank crossings, junk piles (scrap), a skip of junk in the overflow chamber, cheese on the ledges, lamps |
| **Volcanic Ocean** | Each base is on a sand island. Coral reefs rise just above the water as causeways, the way home with cheese, and some arch into coral tunnels. In the middle stands the volcano: two entrance tunnels lead to ring galleries, a ladder shaft climbs between them, lava glows in alcoves, and a lava lake fills the crater. There is a wreck islet, and a tunnel under the seabed from each island. **The volcano never moves.** | Islands, main reef causeways, the volcano and its tunnels, crater, wreck islet, undersea tunnel | Which reef stretches are tunnels, the volcano's lava pockets, the wreck's two cargo crates (scrap, obsidian, cheese), reef cheese, coral heads |
| **Giant Dumpster** | Both bases sit inside a towering green bin, on a floor of packed trash. Cardboard boxes you walk through, cans and a bottle on their sides (tunnels), heaped bin bags, a cardboard deck as a second level with ramps up, and a tyre stack with a ladder in the middle. | Walls, the trash bed's shape, boxes, cans, bottle, deck and ramps, tyre stack | Pizza boxes (cheese), banana peels, extra bags, bottle caps and foil (scrap), a carton of caps and cans (scrap, stone, obsidian, cheese), deposits |
| **Giant Kitchen** | Raid at every height. On the tiled floor, each team has a run of cabinets with a toe-kick tunnel under them and open doors into their shelves. Above is a granite counter with the sink (full of water) and the stove. The open fridge has glass shelves of cheese, open shelving hangs above the counter, and a round table with chairs stands in the middle. The ways up are cookbook stairs and the towel ladder. | Cabinets, counter, sink, stove, fridge, upper shelves, table, cookbook stairs, towel ladder | Which cabinet doors are open and what's inside, which burners are on (lava), fridge cheese, a cutlery caddy on the counter (scrap, obsidian, cheese), clutter on the floor |
| **Stoner's Basement** | A concrete floor and cinder-block walls. The long coffee table in the middle has the bong at its centre and an ashtray at each end; climb it by magazines and pizza boxes, or a ladder up a leg. Each team has a couch facing the table (room to chase about under it, cheese and coins down the cushions), a CRT TV glowing on a stand of VHS tapes (with ladders to the top), and a peace-sign poster. | Table, bong, ashtrays, couches, TVs, posters, the climbs | What's in the couch, bean bag, lava lamp, pizza boxes, beer cans (scrap), the TV's insides (fixed: a panel off by the ladder opens onto a heap of scrap, stone and obsidian with cheese in it), laundry, sump drains to the tunnels |
| **Cabin in the Woods** | A log cabin on posts in a clearing. Under it is a crawlspace, reached through gaps in the skirting or down trapdoors. Inside are the chimney and fire in the middle, bunk beds and a pantry, with porch steps to a door on each side. Around it are pine woods over rolling ground, a creek with a log bridge, and a tool shed by each base. | Cabin (floor, walls, roof, chimney, doors, porches, bunks, pantry), creek and bridge, sheds, the lie of the land | Pines and boulders, skirting gaps, trapdoors, pantry stock, the shed's tools (scrap), the bunk mattresses (fixed: stuffed with scrap, stone, obsidian and a cheese each), toadstools |
| **Mushroom Forest** | Giant mushrooms with hollow stems. Each has a doorway at the foot and rooms one above another, joined by a ladder that comes out onto the cap. The greatest one stands in the middle. Also hollow logs, glowing fungi, a fairy ring, and glow-lit caves below. | The giant mushrooms (sizes, rooms, ladders, doors), fairy ring | Windows, what's in the rooms, fallen logs, glowing fungi, toadstools, a hollow stump full of finds (scrap, stone, obsidian, a mushroom cap, cheese), the spring pool, deposits |
| **Pinball Arcade** | A carpeted floor with three tall arcade cabinets per team. Each cabinet has a coin door into a room of coins, a stool up to the control panel, and a glowing screen. The two-ended pinball table in the middle stands 13 blocks up, with ramps from the floor, flippers, a drain hole (a quick way down), bumpers (wall springs that shove you), slingshots, a raised lane and glass rails. A claw machine holds plush toys and cheese. | Cabinets, the pinball table and everything on it, ramps, claw machine | Steel balls on the playfield (scrap), popcorn, cabinet coins, a bucket of tokens (scrap, cheese), gum, soda puddles |

## Checks

- `tests/test_runner.gd`:
  - `arenas_fair_and_connected`: for each arena, the same seed gives the same arena and another seed shuffles it. Red's half is Blue's turned round, cheese, scrap, dirt, stone, water and lava are split evenly, and there is enough cheese and scrap for the match. A rat walks base to base and back without digging, building or double jumping, and nothing touches the top of the world.
  - `arenas_menagerie_both_bases`: on every arena, with the colony in each corner, there are ten nests, each round the far base with a walking route to the vault. A Menagerie match on an arena gets its nest sites.
  - `arenas_carriers_get_home`: on every arena, a rat spawns on its base floor, and a bot (the real controller) carries cheese from the enemy's door home.
  - `arenas_riches_and_caves`: on every arena, cheese and scrap are in at least 24 of the half's 32 sectors, at least a third of the cheese shows, there are caves under at least 22 sectors, at least 1000 standing spots in the caves can be walked to from the base and back, and there is obsidian and small mushrooms.
  - `arenas_rat_secrets`: on every arena, each dirt-plugged secret has dirt round its top and opens within 7 blocks of digging. Every team-0 den and secret can be walked to and back from the base (a settlement is reached down its chimney). Both halves have the same secrets, at least 8. There are at least 4 dens, at least 2 hideouts and one escape tunnel and one supplies room per team. Except on the Volcanic Ocean, there is a run per team, and at least 2 shortcuts and 4 caches.
- `tests/smoke_runner.gd`: the ten arenas are in the map dropdown, and picking one chooses it. In the Menagerie the same dropdown starts with the Cavern Fields and the Island. Every setup layout (each mode, playing and hosting) fits inside its panel, start button included.
- `crystal_glow_tracks_crystals` (test_runner): the crystal lights find every glow crystal and keep up as they are mined or placed.
- Dev rigs in `tests/dev/`:
  - `arena_check.tscn` (`ARENAS=a,b SEED=n`): build times, splits per half, routes and nests, with the Menagerie on and off.
  - `arena_shot.tscn` (`ARENA=id OUT=dir MODE=free|race|menagerie`, extra views as `SHOTS="fx,fy,fz,tx,ty,tz;..."`): screenshots, including a cave shaft from above and the cave at its foot.
  - `arena_stats.tscn` (`ARENAS=a,b SEED=n`): where the cheese, scrap and obsidian are (above or below the floor, how many sectors, how many show) and how many sectors have caves.
  - `arena_bot.tscn` (`ARENA=id SECS=n EVERY=s`): traces a cheese-carrying bot.
  - `arena_secrets.tscn` (`ARENAS=a,b SEED=n`): each arena's rat secrets by kind, how many can be walked to, and any dirt patch that takes too long to dig.

Build times on the test machine are about 1 to 1.5 s per arena, and 1.4 to 3.4 s with the
Menagerie (the route search for the nests). This happens behind the loading screen.

## Adding an arena

1. Make `scripts/world/arenas/<id>.gd` extending `ArenaKit`. Build team 0's half in `build()`
   (x < 64; `put` and `box` clip the rest). The base corner (x, z < 22) is cleared by
   `base_pocket`, and the middle (x 63/64, z 63/64) is shared with the other team.
2. Use `pick` / `pick_n` / `rng` for anything that should change per match. Never use the
   global random functions.
3. Add `[id, name, preload(...)]` to `Arenas.LIST`.
4. Hollow out the big objects with the rat kit (`den`, `nest`, `bedding`, `gnaw_hole`, `wire`,
   `curio`, `record_den`), so the den test can find them.
5. Run `arena_check`, `arena_secrets` and the arena tests, then look at it with `arena_shot`.
