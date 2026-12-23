# Themed arenas

Twenty-four handmade maps at rat scale (eight of them **gizmo-first**: see Map gizmos below), picked from **Game Setup > Map** (and the Free Build map row):
"Arena: Inside a House" and so on, listed after "New map from seed" (in the Menagerie,
after "Cavern Fields (new)" and "Island (new)", with the seed box beside it). Your own saved and
exported maps are in a second dropdown, **My Maps**, next to it; picking one there plays it instead
(the Map dropdown dims) and "None" goes back to the Map pick. They work in every
mode: Cheese Race, Scrap Race, Mechanical Menagerie, Free Build, the tutorial-free practice
modes, hosted online games and the playground lobby.

Code: `scripts/world/arenas.gd` (the list, the build pipeline, route checks, nest sites),
`scripts/world/arena_kit.gd` (the building kit, the caves, the props pass, the Moon pads),
`scripts/world/arenas/<id>.gd` (one per arena), `scripts/world/microvoxel_props.gd` (the
carved prop library).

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

- **Caves.** 15 cave networks per half (`ArenaKit.underground`), on three tiers. They only
  carve natural ground (dirt, stone, grass) below `cave_top()` (F - 9; the Volcanic Ocean keeps
  them under its seabed at F - 15), never next to water and never within 22 blocks of a base.
  - **Upper crawlspaces** (5): small rooms just under `cave_top()` with winding crawl tunnels,
    each joined to the cavern below by a 2 x 2 ladder chimney or a walking tunnel. Flanking
    routes, pipe runs and dirt-plugged secrets live up here.
  - **Mid-depth grand caverns** (6): flat-floored domes 7 to 12 blocks across and 4 to 7 tall,
    each looped to its two nearest neighbours by 3 x 3 walking tunnels. One or two of those
    loops per half are **arteries**: dead level, at least 14 long and 3 wide, ready for an
    underground Cheese Express conveyor run. The 3-wide tunnel mouths make defensive chokepoints.
  - **Deep abyssal tier** (4): low rooms near the bottom, joined to the mid caverns by stair
    tunnels, with lava layers in the bottom few cells as on the generated map.
- **Cave biomes.** Each mid and deep room gets one of five biomes, seeded per room and weighted
  by arena theme (`ArenaKit.BIOME_WEIGHTS`; the first four mid rooms always cover four
  different biomes and the first deep room is always magma, so every half has variety). The
  copy gives the other half the same rooms.
  | Biome | What's in it |
  |---|---|
  | **Crystal Geode Cavern** | Cyan glow crystals all over the vault, obsidian seams, a stepped stone-and-obsidian pedestal with a cheese on top |
  | **Glowing Mushroom Grotto** | Grass floor terraced at the edges, a 5 x 5 speed mushroom (3 x 3 in low rooms) and smaller ones, glow light shafts |
  | **Flooded Cistern** | A sealed channel of water 2 deep (never near a base or the lava), stepped stone piers, a dry brick catwalk across, a dry stash alcove |
  | **Collapsed Rat Mine** | Timber-framed 3 x 3 corridors (flat, good for conveyors), exposed scrap veins, crate piles, a dirt-plugged bonus cache |
  | **Obsidian & Magma Chasm** | A lava floor walled in by solid ground, obsidian stepping pillars, a narrow stone bridge across, obsidian and cheese seams in the walls |
- **Ladder shafts.** 4 or 5 per half, from open walking floor down to a mid cavern: a 2 x 2
  shaft with a ladder, a walking tunnel from its foot, and a stone rim with obsidian corners
  and a glow lamp round the top so you can spot it. The first three get a carved lantern arch
  over the top. Arenas with their own way down name it in `cave_links()`, and each link gets a
  dry pocket lit by four crystals and a walking tunnel to the nearest cavern: the Volcanic
  Ocean's four undersea pockets, Rat Metropolis's storm drain, The Cheese Moon's sinkholes,
  The Bedroom's joist crawlspace and The Office Desk's grommets.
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
  - Rat Metropolis: a den on one or two landings of every tenement, a den in the clocktower's
    clock room, cheese on the market stalls and the water tower.
  - The Cheese Moon: a den off the arch in each mesa, an electronics den in the moonbase
    dome and the lunar lander, a junk den in the rover.
  - The Bedroom: a den under the bed among the dust bunnies, sock-drawer dens in two of the
    dresser drawers, a paper den inside the book stack, dens in the shoebox and toy chest.
  - The Office Desk: paper dens in the stacked boxes, a kitchen den in the coffee mug, paper
    dens in two of the file organizer's slots.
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

### Carved props (microvoxel chisel art)

Every arena is dressed with genuine carved blocks from the prop library
(`scripts/world/microvoxel_props.gd`, class `MicroProps`): each block is a chiselable material
(dirt, grass, stone, brick, ice, obsidian) or a painted block with a 7 x 7 x 7 carving mask, so
players can chisel them further, paint them or copy them whole with the Pantograph. Every prop
fits inside 9 x 9 x 9 blocks whichever way it is turned.

| Prop id | Size (x y z) | What it is |
|---|---|---|
| `cheese_king_statue` | 2 x 3 x 2 | A bevelled obsidian pedestal and a carved stone rat knight holding a glowing gold cheese wedge aloft, with a tiny gold crown |
| `cheese_shrine_altar` | 3 x 3 x 2 | A bevelled stone arch niche, a stepped brick altar, candles, a cyan crystal inlay, a carved cheese offering |
| `beveled_arch_lantern` | 3 x 4 x 1 | A brick and stone chamfered archway with a sculpted hanging lantern post |
| `rat_furniture_set` | 5 x 1 x 1 | The modular pieces side by side: `armchair`, `anvil_bench`, `table_mug` (2 wide), `stool` |
| `cheese_fountain_signpost` | 4 x 3 x 3 | A stone cheese-wheel fountain with blue water and a painted NEST / CHEESE / VAULT signpost (`fountain`, `signpost`) |
| `trim_gargoyle_mosaic` | 4 x 1 x 1 | The modular pieces: `corner_trim`, `gargoyle` (a wall bracket), `window_frame`, `floor_mosaic` |

The four **cyber props** (`MicroProps.CYBER`), made for Blade-Rat City:

| Prop id | Size (x y z) | What it is |
|---|---|---|
| `vertical_neon_sign` | 1 x 3 x 1 | A tall navy sign panel on two charcoal brackets, edged in magenta neon with cyan glyphs down both faces; it juts out edge-on from a wall so it reads from both ends of a street |
| `cyber_spinner_car` | 2 x 1 x 3 | A wedge-shaped hover car: an obsidian hull tapering to the nose, a smoked-glass canopy with a red and blue light bar, cyan headlights, crimson taillights, magenta skirt neon and cyan thruster glow underneath |
| `noodle_kiosk_vending` | 2 x 2 x 2 | A street noodle bar: brick booth, a counter with two bowls of noodles and chopsticks, a stock pot, a red and white awning with a pink RAMEN strip, two paper lanterns, a vending machine with a glowing cyan screen, two stools |
| `ac_pipe_cluster` | 1 x 2 x 1 | A wall-hung AC unit (stone casing, louvres, a fan grille) over a cluster of pipes with brackets, an elbow and a drip |

Each prop's back (its canvas z = 0) goes against a wall or the kerb; turns are 0 back on to -z,
1 on to +x, 2 on to +z, 3 on to -x.

**Stamping.** `ArenaKit.stamp_microvoxel_prop(prop_id, origin, rotation_steps)` writes a prop
with its lowest corner at `origin`, turned in quarter turns. `dress()` stamps only where the box
is air on solid floor; `dress_wall()` hangs a 1-block piece on a wall; `dress_floor()` sets one
into the floor; `furnish()` fills a room. The 180-degree copy turns the carvings with the
blocks: block (x, y, z) goes to (127 - x, y, 127 - z) and microvoxel (mx, my, mz) inside it to
(6 - mx, my, 6 - mz) (`MapGenerator.rotate_mask`).

**Where they go.** 8 to 12 per half (16 to 24 per arena), the cap keeping the world sync light
(carvings travel with the world snapshot, a few KB). Settlements get a carved shrine flanked by
two lantern arches; hideouts and dens get furniture, a gargoyle and a floor mosaic; the first
three ladder shafts and the smugglers' run entrances get a lantern arch where there is room;
the mid caverns get statues and furniture until the half has at least 8. Rat Metropolis's
plaza has its own fountains, statues and arches.

**The lobby.** The Playground lobby has a **Chisel Art Gallery** alcove: all six signature
props on labelled pedestals beside a free Chisel and Pantograph, so players see what carving
can build and can copy any of them. Behind it, the **cyber wing** (a dark floor with a cyan
kerb line and a navy back wall trimmed in magenta) shows the four cyber props the same way
(`MapGenerator.LOBBY_GALLERY`, `LOBBY_CYBER_WING`).

### Moon Cheese landing pads

`ArenaKit.lay_moon_pads()` (the last step of `underground()`) gives every arena:

- **The centre pad.** The column at (63, 63) is left open to the sky. Whatever stands there
  (floor, a table top, a rug) is where the Celestial Moon Cheese lands; if it is liquid, a
  stone or obsidian pad with a causeway is laid. A rat can walk to it on every arena.
- **Side pads.** 3 or 4 per half: level 3 x 3 tops with open sky over them, near floor height
  first, at least 26 blocks from the base, 16 from the middle and 18 from each other; only
  the ones a rat can walk to are kept. The copy gives the other half the same pads, so the
  seeded pick of a side spot is always fair. The Moon Cheese picks its side spots from them.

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
map turned round. `Match.out_field` is the same walk the other way, from the door out to every
cell: bots follow it to a Moon Cheese well above or below them. In a test, a bot carrying cheese gets from the enemy's door to its own base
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
| **Rat Metropolis** | A rat-built city on cobbles. A wide boulevard runs the length of the map with cross streets off it, made for Cheese Express conveyors. Hollow brick and stone tenements, two to four storeys, have chiselled doorways, ladders up through every floor, dens on the landings and roofs you can walk; matchbox skybridges join the roofs over the boulevard, and a clocktower and a tin-can water tower stand on top. In the middle is the **Grand Cheese Plaza**: a gold mosaic ring round an open centre pad, with a carved fountain and signpost, a Cheese-King statue on its plinth and two lantern arches on each side. Street grates and ramps drop into brick storm-drain catacombs that join the caves. Each base is a tin-can citadel with two 10-wide gates. | Streets, plaza and its props, tenements, skybridges, clocktower, water tower, citadel, storm drain | Market stalls, which landings are dens, street bins (scrap), cheese on the streets, roofs and stalls, the water tower's lid |
| **The Cheese Moon** | A crust of porous cheese-rock over dirt and stone. In the middle is the **Meteor Impact Crater**: four terraces down to an open floor (the centre pad), its rim too high to climb except by the two road ramps that cut through it toward the bases. Around it: Swiss-cheese craters (two are sinkholes with a ladder down to a crystal-lit pocket), hollowed cheese-rock mesas with arches through them and dens inside, a canyon crossed by two Swiss-cheese bridges, a cardboard moonbase dome, solar panels and a radio mast by each base, and a wrecked lunar lander and moon rover (both dens). | The impact crater and ramps, canyon and bridges, mesas, dome, wrecks, crater field | Which craters are sinkholes, Swiss holes in the mesas, cheese in the craters and on the mesas, the rover's cargo |
| **The Bedroom** | Floorboards over a joist crawlspace (mouse-holes in the baseboard ramp down to it, and it joins the caves). Each team has a giant bed (blanket top 16 up) with a pleated blanket draped down the side as a ramp, a ladder up a leg, a headboard lookout and a dark under-bed hollow full of dust bunnies; a dresser with its drawers pulled out in steps (ladders from drawer to drawer); a hardcover book stack with a den inside; toy-block towers joined by a ruler bridge; a shoebox den; a toy chest by the base; and a desk lamp whose joint is an overlook (F + 25). The woven rug in the middle is left open. The furniture's insides are painted blocks, so you can tunnel and chisel through the mattress, books and boxes. | Bed, dresser, lamp, books, toy blocks, shoebox, toy chest, rug, crawlspace | Which drawers are dens, dust bunnies, dice on the rug, cheese on the bed, dresser and floor |
| **The Office Desk** | A kraft-paper desktop. Each base is an inbox tray with two 10-wide gaps. Around it: stacked kraft boxes (dens, a ladder up through them to a lookout), a stapler and tape dispenser, a pencil cup, a monitor riser (an overpass on legs, Post-it note ramps up both ends), a giant keyboard whose keycaps are stepping stones, a hollow coffee mug (a den at the bottom, a ladder up to the rim), a file organizer whose slots are dens, binder-clip arches over a cable tray, and long flat rimmed cable-tray highways for conveyors. The teal cutting mat in the middle is left open. Desk grommets drop by ladder to crystal pockets in the under-desk caves. The props' insides are painted blocks you can dig and chisel. | Every prop, the trays, the mat | Which box floors and file slots are dens, paper balls and clips, cheese and scrap on the props |
| **Blade-Rat City** | A rain-wet megacity **at night** (indigo sky, teal haze, moonlight; `Arenas.NIGHT`). Dark brutalist tenements three to five storeys tall (roofs at y 47 to 57, all standable) packed along two avenues, two cross streets and tight 3 to 4 wide alleys (a 4-wide alley runs down the middle). Every tenement has 3-wide doorways on its street sides, a ladder up through each floor, lit and smoked windows, neon strips and glow crystals up its street corners, and dens on some landings; its walls are stone behind a painted facade, so you can dig from building to building. **Skywalks** on three tiers (y F + 10, F + 15, and F + 20 or a roof) cross the avenues and one alley, 3 wide with neon rails and 3 blocks of headroom. In the middle the **Moon Cheese Drop Well**: an open-sky 14 x 14 courtyard of neon rings round a white pad, walled in by neon facades, with four street-level exits (west, east, north, south). Under the main avenue runs a dead-level 3 x 3 **cyber-sewer** (conveyor-ready), with storm-grate ramps from the street at each end, a ladder grate halfway and side passages into the caves. Nine cyber props a half: three neon signs over the avenues, two AC units on the facades, two spinner cars on corners, a noodle kiosk on the cross street and one in the well. Each base sits behind a checkpoint wall with two 8-wide gates (on to the avenue and the cross street). Lights are glow crystals (CrystalGlow's budgeted pool) and painted neon: no extra lights. | Street grid, tenements, skywalks, the well, the sewer, the props, the checkpoint | Which landings are dens, lit windows, cheese on roofs, streets and in the well, the street bin (scrap) |
| **Starter Island** | A sandy island on the base-to-base diagonal, sea in the other two corners. A **crevice** (12 wide, 8 deep, open to the sky) is cut through the middle down to an **abandoned mine**: a railed gallery with cheese and scrap seams, two wide ramps from the surface, two miners' dens, and cross tunnels to the crevice so nothing is a dead end. Three craft-stick **bridges** cross it: the wide middle one (the centre Moon Cheese pad) and a narrow one to each side (a single off-centre bridge can't be mirrored, so it has a twin). Each team has a **mini-base** on its bank: a palisade with two team gates, open to the crevice. The map is a working lesson in gizmos, all pre-built and neutral: **A Mine Launcher** (a belt on the crevice floor onto a sunk catapult, which throws cheese up through a notch in the rim into the mini-base), **B Home Express** (a belt from the mini-base under its wall to a second catapult, then a funnel and belt onto the base floor: a cheese dropped on the crevice belt banks itself), **C Bridge Hop** (a belt from the middle bridge to a sunk angle spring that hops cheese onto the Home Express), **D Fan Lift** (a loading step and belt, an up-fan, a grabber on the rim, a belt to the Bridge Hop). Out of the crevice: a ladder by each bridge and a two-spring climb (floor spring, crate stack, second spring). Tape strips on the sand lead from home to the mini-base and the mine ramp. `test_starter_island_lines` runs a real cheese down every line for both teams. | island, crevice, bridges, mine, mini-base, every gizmo line (re-stamped after the caves are dug, so a shaft can't break one) | palms, rocks, the mine's seams, cheese in the crevice walls |
| **The Showroom** | Not a themed arena but a **catalogue**: a flat lawn with a white exhibition hall on each team's side (`x` 23-58, `z` 6-108 for team 0; the same turned round for team 1). Walking in from the base you pass, in rows: one of every block on a plinth (water and lava in glass tanks), the 36 paint colours as a wall, every placed gizmo (the teleporter pair works; each team has a cannon, a crane and a bulldozer to use; the three sentries are blocks only outside the Menagerie), a launch bay on the hall's west edge (Angle Spring, Desk Fan, and a Scissor Grabber and a Sticky Hand on ledges over a Spring so you can throw cheese past them), a working Clothesline along the hall's east edge (a tall start post with steps up to a boarding platform, a low end post; pinned on by `Match` after the map is indexed, since a map's blocks cannot hold a line), every tool and thrown gizmo as a model, every gear piece, the ten carved props, and the ten Menagerie machines as statues. Every exhibit has a paper label, drawn from within 18 blocks. Two keepers' huts behind the hall are the dens; the usual caves, secrets and Moon Cheese pads are underneath and around it. One list drives it all: `Showroom.exhibits()` in `scripts/world/arenas/showroom.gd`. |
| **The Prop Gallery** | A second catalogue, for the map pack's carved props: a white hall on each team's side (`x` 23-56, `z` 22-108 for team 0) with one row per pack arena, a sign naming the arena at the head of the row and its ten props on obsidian plinths, each with a paper label (drawn from within 14 blocks). The props are real carved blocks: chisel them, paint them or copy them with the Pantograph. Two keepers' huts behind the hall are the dens; caves, secrets and Moon Cheese pads as usual. One list drives it: `PropGallery.exhibits()` in `scripts/world/arenas/prop_gallery.gd` (room for 11 rows; later batches of the pack add rows). | Everything but the caves | Caves, secrets |
| **Pinball Arcade** | A carpeted floor with three tall arcade cabinets per team. Each cabinet has a coin door into a room of coins, a stool up to the control panel, and a glowing screen. The two-ended pinball table in the middle stands 13 blocks up, with ramps from the floor, flippers, a drain hole (a quick way down), bumpers (wall springs that shove you), slingshots, a raised lane and glass rails. A claw machine holds plush toys and cheese. | Cabinets, the pinball table and everything on it, ramps, claw machine | Steel balls on the playfield (scrap), popcorn, cabinet coins, a bucket of tokens (scrap, cheese), gum, soda puddles |
| **Checkout Lanes** (gizmo-first) | A supermarket. Each team's checkout lane runs from its cash register to the deli counter in the middle, with two belts of its own: the outbound belt to the deli and the return belt home, each with a **reverse lever** at the deli end. A bagging-area Spring at the end of each belt (ride the return belt, bounce, dash onto the register counter: Conveyor, Spring, Dash). Giant two-storey cereal boxes and a candy rack are the cover. The **dirt patch under the candy rack** drops into the *Under-Belt Maintenance Trench*, which runs under your return belt, through the middle and under the enemy's: plant TNT under their belt. Vault: a hollow cash register. | Lanes, belts, springs, levers, registers, deli, cereal boxes, candy rack, trench | Which cereal box is lived in, candy and cheese on the shelves, baskets, spills |
| **The Laundromat** (gizmo-first) | Tiled floor, a row of giant front-loading washers and dryers down each side (round doors, some open with a den in the drum), rolling laundry carts, folded-towel forts, and the long folding table across the middle. A **Clothespin Zip-Line** runs from above each washer's detergent shelf down to the table (neutral: anyone rides). **Springs hidden in floor laundry baskets** launch you up onto the shelves. Behind the dryers, **dirt patches** drop down the *Lint-Trap Tunnels* into the basement caves: the slow way round for a hauler dodging the zipline sentries. Vault: a hollow detergent box. | Washers, dryers, shelves, ziplines, baskets and springs, table, towel forts, lint traps | Which drums are open dens, carts, odd socks, cheese and scrap |
| **The Mailroom** (gizmo-first) | A corrugated shipping-box labyrinth, tape dispensers, a tall wall of sorting cubbies (its top a rafter walk). Under the floor, the sorting room: each team's **Pneumatic Tube** teleporter shoots you up to the cubby tops, with a **scramble lever**. In the middle a **neutral sorting loop** of belts circles the bulldozer bay (it carries loose cheese, scrap and lit Mobile TNT; a lever on each side turns the whole loop round; it is an oval, not a crossing figure-8, since two belts cannot share a square), and inside a ring of soft cardboard walls a **neutral Bulldozer** waits on each side for whoever takes it. *Shipping Tubes* under the floor run from a **dirt patch** on each flank up into the bay. Vault: a two-floor Priority Mail crate. | Cubbies, crate, labyrinth, loop, bay and bulldozers, tube and sorting room, shipping tubes | Which boxes are lived in, parcels and tape rolls, cheese and scrap |
| **Garage Workbench** (gizmo-first) | Two massive wooden workbenches either side of a deep canyon in the garage floor, joined by two **destructible yardstick bridges**, each with a **Highway** strip. A **team Scrap Cannon** on each bench aims across the canyon. On a paint-can island in the canyon a **neutral Wrecking Crane** on each side of the lid swings at the bridges. **Jar-coil Springs** launch you to the pegboard catwalks. The *Sawdust Sub-Floor* at the canyon's bottom has ladders up every wall and the can, so the map stays whole if both bridges fall. Vault: a giant red toolbox with stepped drawers. | Benches, canyon, bridges and highways, cannons, can and cranes, catwalks and springs, toolbox, ladders | Screws and nuts, rags, sawdust heaps, cheese on the bench and in the drawers |
| **The Science Lab** (gizmo-first) | Railed lab benches whose main stairs are guarded by the team's **pre-wired Team Gate** (your team walks through; the other team must find another way up). Textbook towers, giant beakers, a chalkboard down the side wall, a sunken sink / spill basin in the middle. A **Beaker Teleporter** pair (the team's; a bubble and a pop on every trip) jumps across the basin's end, with a **scramble lever**. A **Chalkboard Spring Chain** climbs ledges to a high Paper Airplane launch perch. A **floor-drain dirt patch** by each bench drops into a crawlspace that comes up through the bench's cabinet, behind the gate. Vault: a hollow microscope case. | Benches, rails, gates, stairs, crawlspace, beakers and teleporters, spring chain, basin, book towers, case | Which tower is lived in, test tubes and spills, cheese and scrap |
| **The Toy Train Table** (gizmo-first) | A giant wooden train table with painted paper hills, wooden blocks, a tunnel through a hill and a station in the middle. A continuous oval **Train Track** ringing the table is one **neutral belt loop** (ride it for a heist, or drop cheese on it and let it carry; a lever on each side turns the whole track round). Corner **Angle Spring switches** bounce riders toward the team's castle. Under the table a storage crawlspace cuts diagonally across the oval from a **dirt patch** by each castle to the middle. Vault: a hollow cardboard castle tower. | Track, switches and levers, castles, hills, station, crawlspace | Wooden blocks, toy cars, which castle room is lived in, cheese on the hills |
| **The Bowling Alley** (gizmo-first) | Three wood-grain lanes from each team's shoe-rental counter to the pinsetter pit in the middle (the Moon Cheese lands there). Deep gutter trenches between the lanes; a **Highway** down the middle of every lane; **Gutter Springs** every 12 blocks bounce a fallen rat back up. Giant hollow bowling pins by the pit; behind one is the team's **Pinsetter Teleporter** back to the counter, with a **scramble lever**. The dark *Ball-Return Chute* runs under the centre lane from a **dirt patch** by the counter up into the pit. Vault: a hollow bowling-ball rack. | Lanes, gutters and springs, highways, pit, pins and teleporter, chute, counter, rack | Which pin holds a den, scorecards and shoes, cheese and scrap |
| **The Attic Craft Table** (gizmo-first) | Attic floorboards strewn with craft clutter: stacked shoebox forts, giant thread spools, a button jar knocked on its side (buttons spilled), pin cushions, and a mason jar in the middle with a **neutral Crane** bolted to its lid. Two wooden rafters run down each half; **Clothespin Zip-Lines** criss-cross between them (neutral). Each spool top is a **Launch Pad** with a chalk arrow pointing the Paper Airplane glide toward the jar. **Loose-floorboard dirt patches** and one inside the button jar's mouth drop straight down to the basement caves. Vault: a hollow shoebox. | Rafters, ziplines, posts and ladders, spools and arrows, mason jar and crane, button jar, shoebox vault and forts, floorboard shafts | Which fort is a den, buttons, pin cushions, cheese and scrap |

## Map gizmos (pre-built, on every gizmo-first arena)

An arena can come with gizmos already built (`MapGizmos`, `scripts/match/map_gizmos.gd`; drawn by
`MapGizmoView`). The arena script records them with the `mg_*` kit calls in team 0's half;
`MapGizmos.both_halves` turns each record round for the other half (cells, block facing, owner
and yaw), so the two teams get the same gizmos. `Match` sets them up after the world is indexed
(on the server: clients get them in the snapshot, key `"mg"`).

- **Owner.** Each map gizmo belongs to Blue, Red or nobody (`ArenaKit.NEUTRAL`). A team's own
  gizmos take its team tint and team rules (a Team Gate lets only its team through). Neutral ones
  are painted with **hazard-yellow / brass bands** and anyone may ride, operate or sabotage them.
  A neutral siege machine (Crane, Bulldozer) is **claimed** by whoever climbs in or operates it
  first (a desk-bell ding and a toast), and it is bolted down: nobody can pick it up.
- **Gizmo Anchors.** When a map gizmo is destroyed (TNT, digging, a crane), a **chalk-ghost
  blueprint** stays where it stood (chalk blue for a team's, brass for a neutral one). Bonk it
  (the dig button) within `MAP_ANCHOR_REACH` to rebuild it for `MAP_ANCHOR_REPAIR` of its Workshop
  price, or free with the **Tinker Wrench** in hand. Only the owning team can rebuild a team's
  anchor. A **neutral** anchor also rebuilds itself after `MAP_ANCHOR_RESPAWN` seconds (50;
  45-60 in `docs/balance.csv`), retrying every `MAP_ANCHOR_RETRY` s if something stands in the
  way, so an arena never loses its signature mechanic late in a match.
- **Sabotage levers.** A lever stands beside some map belts and teleporters (drawn, not built:
  nothing can dig it away). One bonk, by either team, **reverses every belt** in its group or
  **scrambles the teleporter pair** for `MAP_LEVER_SCRAMBLE` s (no trips; "SCRAMBLED!" when you
  try). A card thock and the lever snapping over show it; then it rests for `MAP_LEVER_CD` s
  (it wobbles while resting; the context card counts it down).
- **Online.** The lever states, anchors (with their rebuild countdowns and costs), the neutral
  cells and claimed machines all travel in the snapshot (protocol 40 on `a3-sauce`), over ENet and WebSocket
  alike; a client's bonk is sent as the `map_use` act and the server decides.
- **Graphics.** Levers are one MultiMesh and the hazard bands another; the anchors' breathing
  is skipped on Potato. No new shaders.

Map Select shows each arena's **Gizmo Spotlight**: two little icons and a label beside the Map
dropdown ("Conveyors • Springs", `Arenas.SPOTLIGHT`), the first icon on the dropdown item and the
label as its tooltip, so the hook reads at a glance with a mouse or a controller.

The **optional Pantry Shelf beginner arena** was not built: **Starter Island** already is the
beginner map (open, readable, short routes home, its own gizmo lines).

## The map pack (70 maps, in batches)

The mega pack adds arenas in batches of five on `feat/70-map-mega-pack`. Each pack arena
extends `PackArena` (`scripts/world/arenas/pack/pack_arena.gd`, itself an `ArenaKit`), so it
gets the same pipeline, caves, secrets, Moon pads, mirroring and checks as the handmade ones,
plus its own set of ten carved props.

**Pack props are data, not code.** `PackProps` (`scripts/world/pack_props.gd`) reads batch
files in `scripts/world/props/` (`pack_props_01.gd`, ...). Each file holds two constants:

- `DEFS`: `prop_id -> [title, Vector3i size in blocks, shapes]`.
- `SETS`: `arena_id -> [ten prop ids]` (a prop may be shared by two sets, e.g. `coffee_mug`).

A shape is an array in microvoxel units (7 per block, origin at the prop's lowest corner);
colours are `ArenaKit.PALETTE_NAMES` lowercased with `_` for spaces, or a material (`stone`,
`brick`, `obsidian`, `dirt`, `grass`, `ice`), or `air` to cut:

| Shape | Fields |
|---|---|
| `box` | `x0, y0, z0, x1, y1, z1, colour` (inclusive) |
| `cyl` | `cx, cz, r, y0, y1, colour` (upright) |
| `tube` | `cx, cz, r_out, r_in, y0, y1, colour` (upright ring) |
| `xcyl` / `zcyl` | `cy, cz, r, x0, x1, colour` / `cx, cy, r, z0, z1, colour` (lying along x / z) |
| `ball` | `cx, cy, cz, rx, ry, rz, colour` (ellipsoid) |
| `rod` | `ax, ay, az, bx, by, bz, r, colour` (a thick line) |

`PackProps.sculpt(id)` draws the shapes in order into a `MicroProps.Canvas`, so a pack prop
is stamped, mirrored, chiselled and Pantograph-copied exactly like a library prop
(`MicroProps.has / title / size_of / sculpt` fall back to `PackProps`). Every pack prop is
also in the Free Build Sandbox (`Sandbox.PREFIX + "prop_" + id`) and in the Prop Gallery.

**PackArena helpers.** `floor_and_riches(top)` (the floor, worm tunnels, buried cheese and
scrap), `surface_cheese(spots, n)`, `dress_set(8)` (stamps 8 of the arena's ten props on open
floor away from the base and the centre, never blocking a path: each needs an air ring and a
solid floor), and `burrow_dens(theme, 2)` (two side dens under the floor with a door up).
Call `burrow_dens` after `dress_set`.

**Big objects are hollow.** Every object with room inside (sofa backs, ottomans, toasters,
printers, book stacks, mattresses, counter lanes, pumpkins, the gnome) is a room to find:
`hollow(a, b, out, theme)` turns a solid box into a room with walls and roof one thick, a
floor one step up, a 2-high doorway mid-face toward `out` (or a roof hatch with a ladder),
bedding, a glow crystal, a cheese and two scrap; a third of the doorways are packed with dirt.
`hollow_segments(...)` puts several along a long object; `stock_room(a, b, cheese, scrap)`
fills a room that is already hollow. Each is noted in `hollows`, and `pack_arenas` checks that
every one has loot and a door reached on foot. Every new pack map should hollow its big objects.

**Arena rules.** `Arenas.RULES` forces modifiers on a pack arena (`inside_house_cat_attack`
always has Cat Attack); `Match` adds them when the arena is picked (not for a saved map file).
`Arenas.core_ids()` / `pack_ids()` / `is_pack(id)` split the list.

**Batch 1** (all fixed except the caves, shuffled props and dens):

| Arena | What's there | Props |
|---|---|---|
| **Kitchen Counter: Toaster Wars** (`giant_kitchen_toaster`) | Speckled granite floor and a tiled backsplash. A run of wood cabinets with a toe-kick tunnel and dirt-plugged cubbies, two raised counter lanes with stairs and a wood bridge, a sunken sink full of water with ladders, a toaster with a ladder inside and an Angle Spring on top, and a cutting board. | mini toaster, butter dish, salt shaker, spice jar, cheese grater, mug, wooden spoon, bread loaf, clothespin anchor, sponge |
| **Under the Bed** (`bedroom_underbed`) | Lavender carpet. A bed on posts: slats overhead, a mattress you climb by a long ramp, a quilt, the dark under-bed. Shoeboxes (one dirt-plugged) and dust-bunny balls. | dust bunnies, lost sneaker, rolled sock, shoebox, bedpost, alarm clock, desk lamp, plush bear, spring mousetrap, pillow-fort block |
| **Living Room: Cat Attack** (`inside_house_cat_attack`) | Planks and a rug. A sofa with a cushion tunnel (dirt-plugged doors) and stairs up, a coffee table with a ladder, a conveyor lane across the room. **Cat Attack is always on.** | TV remote, coasters, slipper, tissue box, yarn ball, mug, collar bell, magazines, throw pillow, potted fern |
| **Garden: Gnome Cannons** (`garden_gnome_cannon`) | A lawn in a wood fence. Three grass terraces round the centre, a trench and a stepped mound to the centre pad, a hollow gnome tower with a ladder, a deck and an Angle Spring cannon, terracotta pots and a hose. | gnome, terracotta pot, trowel, watering can, tomato, acorns, fence post, snail shell, seed packet, hose nozzle |
| **Office Desk: Printer Pads** (`office_desk_printer`) | A teal cutting mat with a mint grid. Book stacks with ladders at each end, yellow sticky-note bridges between them, and a printer with stairs and an Angle Spring on top. | printer, stapler, tape dispenser, sticky notes, mug, paperclip cup, binder clip, pencil sharpener, desk calendar, origami rat |

**Checks.** `pack_props`: every set has ten props, each known to `MicroProps` and the
Sandbox, filled enough to read, within the Pantograph's 9 x 9 x 9, and stamping carved blocks.
`pack_arenas`: each pack arena stamps at least 8 of its own props a half, then the eight
all-arena tests run over the pack (`BW_PACK=id,id` to run only some); about 3.5 minutes for
five maps. The core all-arena tests cover only `Arenas.core_ids()`, so they don't slow down
as the pack grows. Still to come: batches 2-14 and the shared hazard modules (updrafts, timed
sweepers, low-friction zones, gravity flips, rafts, rising liquid, conveyor floors).

## Checks

- `tests/test_runner.gd`:
  - `arenas_fair_and_connected`: for each arena, the same seed gives the same arena and another seed shuffles it. Red's half is Blue's turned round, cheese, scrap, dirt, stone, water and lava are split evenly, and there is enough cheese and scrap for the match. A rat walks base to base and back without digging, building or double jumping, and nothing touches the top of the world.
  - `arenas_menagerie_both_bases`: on every arena, with the colony in each corner, there are ten nests, each round the far base with a walking route to the vault. A Menagerie match on an arena gets its nest sites.
  - `arenas_carriers_get_home`: on every arena, a rat spawns on its base floor, and a bot (the real controller) carries cheese from the enemy's door home.
  - `arenas_riches_and_caves`: on every arena, cheese and scrap are in at least 24 of the half's 32 sectors, at least a third of the cheese shows, there are caves under at least 22 sectors, at least 1000 standing spots in the caves can be walked to from the base and back, and there is obsidian and small mushrooms.
  - `arena_cave_networks`: on every arena, 14 to 16 cave networks a half on all three tiers, at least three biomes, a level artery and 4 or 5 ladder shafts (the Volcanic Ocean joins its tunnels instead); all five biomes appear across the arenas.
  - `arena_microvoxel_props`: on every arena, 8 to 12 carved props a half, each within 9 x 9 x 9, and every carving turned round exactly onto the other half (block and microvoxels).
  - `microvoxel_prop_library`: the six signature props and the four cyber props exist and are all in the lobby gallery, every prop fits the Pantograph in all four turns, and each stamps carved blocks.
  - `arena_moon_pads`: on every arena (built as a match builds it), the centre pad is open to the sky and reachable on foot, and there are 3 or 4 side pads a half, each a level 3 x 3 with open sky, with a twin across the middle.
  - `map_gizmo_arenas` (`BW_ARENA=id` for one): every gizmo-first arena in Cheese Race, Scrap Race and Free Build: the map gizmos are set up, the same on both halves (team ones swapped, neutral ones in pairs), no anchors at the start or after a few seconds, and every zip line strung.
  - `map_gizmo_anchors_and_levers`: anchors on destruction, discounted and wrench repairs, the team check, neutral auto-rebuild, lever belt reversal and teleporter scramble with cooldown, neutral machine claims, and the snapshot round trip.
  - `gizmo_spotlight_tags`: two tags with icons for every arena, and the Map row shows them.
  - `arenas_rat_secrets`: on every arena, each dirt-plugged secret has dirt round its top and opens within 7 blocks of digging. Every team-0 den and secret can be walked to and back from the base (a settlement is reached down its chimney). Both halves have the same secrets, at least 8. There are at least 4 dens, at least 2 hideouts and one escape tunnel and one supplies room per team. Except on the Volcanic Ocean, there is a run per team, and at least 2 shortcuts and 4 caches.
- `tests/smoke_runner.gd`: the arenas are in the map dropdown, and picking one chooses it. In the Menagerie the same dropdown starts with the Cavern Fields and the Island. Every setup layout (each mode, playing and hosting) fits inside its panel, start button included.
- `crystal_glow_tracks_crystals` (test_runner): the crystal lights find every glow crystal and keep up as they are mined or placed.
  Picking the nearest crystals (every 0.2 s) costs 0.03 to 0.07 ms on most arenas and 0.16 ms
  on the Pinball Arcade (about 1050 glow blocks); the lights stay capped by the Graphics
  setting, so the denser geodes cost nothing extra on Papercraft, Smooth or Potato.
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
5. Leave the column at (63, 63) open to the sky (or let `lay_moon_pads` find what's there),
   and keep at least two 3-wide ways on foot into the base corner.
6. For a night arena, add its id to `Arenas.NIGHT` (GameSession then sets the night sky,
   haze and moonlight; colours only, so Potato pays nothing).
7. If the floor is too busy for ladder shafts, or the arena has its own drains or holes, name
   points on them in `cave_links()`; give the arena a biome mix in `ArenaKit.BIOME_WEIGHTS`.
8. For pre-built gizmos use the `mg_*` calls (`mg_block`, `mg_belt`, `mg_highway`,
   `mg_machine`, `mg_zip`, `mg_printer`, `mg_lever`, with an owner: 0 or `NEUTRAL`), never a
   bare `put` of a gizmo block, so they get anchors, levers and the right owner on both halves.
   Add the arena's two tags to `Arenas.SPOTLIGHT` (and its id to `GIZMO_ARENAS` if it is
   gizmo-first).
8. Add views to `VIEWS` in `tests/dev/arena_shot.gd`.
8. Run `arena_check`, `arena_secrets` and the arena tests, then look at it with `arena_shot`.
