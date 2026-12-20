# Burrow Wars papercraft style guide (experimental branch)

The world of Burrow Wars is a **tabletop diorama built from craft supplies**,
shot like a stop-motion set: corrugated cardboard, construction paper, poster
paint, foil, cellophane, craft sticks, string. The voxel grid is not hidden.
It is the **material**: the ground is stacked sheets of corrugated card, and
digging cuts into them.

## 1. The one idea: skin and inside

Every terrain block has two looks. The game picks between them per face, from
the map itself.

| | As the map was made (the **skin**) | Where a rat has dug (the **inside**) |
|---|---|---|
| Ground (dirt) | Smooth tan **kraft liner**, soft creases, the odd masking-tape X patch | **Corrugated cross-section**: liner sheets with the wavy fluted medium between them; torn, lighter liner round the cut |
| Grass | Big **overlapping sheets of green construction paper**, each its own green, every cut edge throwing a thin shadow; on the sides, green paper **draped in rounded drips** over the liner | A thin green skin over the corrugated cut |
| Stone | **Grey poster-painted card**, dry-brush strokes, pencilled cracks | Grey board with the same fluted inside |
| Floor of a dig | (n/a) | Flutes seen from above, scraps of liner still stuck on |

How it works: `VoxelWorld` uploads the block grid twice as 3D textures, once
as the map is now (`vox_now`) and once as the map was made (`vox_orig`). A face
is a *cut* when the open cell in front of it was solid when the map was made.
Natural caves keep their skin, player tunnels show the inside, and a
microvoxel carving is part of the same cut.

## 2. Edges, corners and the grid

- **No grid lines.** Neighbouring coplanar blocks read as one sheet.
- **Real convex corners only** get a crisp, thin, dark cut line with a slightly
  lighter worn band inside it, the way a cut card edge catches light.
- **Inside corners** get soft ambient occlusion (per-corner, blended across the
  face), like light pooling in the folds of a model.
- Colour varies slowly over the ground (world-space noise), **never per
  block**, so there is no checkerboard.
- Built materials keep their own construction lines: brick mortar, craft-stick
  seams, the TNT label.

## 3. Material palette

| Material | Craft supply | Look |
|---|---|---|
| Dirt | Corrugated cardboard | Tan kraft (about `#C8955F` lit), flutes about 6 per block |
| Grass | Construction paper | Mid green sheets, 5–6 blocks across, cut-edge shadows |
| Stone | Grey painted cardboard | Dry-brush strokes, pencil cracks |
| Ice | Cellophane | Clear blue, bright streaks |
| Obsidian | Folded purple cardstock | One crease per face, two tones |
| Scrap | Foil + bottle caps | Crumpled facets, the odd cap |
| Cheese | Illustrated yellow paper | Drawn holes with shadows, slight glow |
| Water | Layered wave-cut blue paper | Three blues stacked, drifting; white paper foam at banks |
| Lava | Orange/red paper bands | Animated layered bands, emissive |
| Leaves | Layered scalloped cardstock | Rows of scallop strips, each dropping a shadow on the row below |
| Mushrooms | Painted paper cap, rolled-paper stem | White dots, soft stripes |
| Wood | Craft sticks | Side-by-side sticks, grain |
| Team blocks / bases | Poster-painted cardboard | Matte team paint in brush strokes, flutes faintly showing, worn to kraft at corners |

Saturation is lifted slightly overall (`saturation = 1.18`), but team paint is
pulled back to read as matte poster paint, never neon. There are no glowing
fabrics.

## 4. Light

- A warm key **sun** (`#FFF2D6`, energy 0.62), low and to one side, with soft
  PCF shadows. Cut-outs and props cast real shadows.
- A warm lavender **ambient** fill (`Color(0.76, 0.70, 0.84)`, energy
  `Graphics.AMBIENT`), and sun shadows at `Graphics.SHADOW_OPACITY` 0.8: shade
  stays a soft ink wash against the warm sun, never cold navy on a team floor
  (`docs/TECH_AUDIT.md`).
- **Ambient occlusion** comes from the block grid, not screen space, so it is
  stable and costs no post-processing.
- A warm haze into the distance.
- **No** bloom, motion blur or depth of field: the game must stay readable.

## 5. Sky and set dressing

- The sky is a **theatre backdrop**: a painted canvas gradient in broad
  horizontal brush strokes, with three rows of **cut-out cardboard hill flats**
  in front of it. Each row has its own shade and drops a soft shadow on the
  row behind. The sun is a paper disc.
- **Paper clouds** (layered cut-outs, bluer at the back) **hang on strings**
  from above the set and sway slightly. The strings stay visible on purpose:
  this is a set.
- Props never get collision unless they are real terrain blocks.

## 6. Characters

Reference: the chibi felt rat sheet (big head, round pink ears, cream muzzle,
overalls, bandana, boots, class headgear). In game they are **layered paper
cut-outs**:

- **Proportions:** the head is close to half the height; short legs; round body.
- **Construction:** every piece (ear, head, muzzle, overalls, belt, bandana,
  limbs, tool) is its own paper layer. It drops a soft shadow on what is under
  it and has a cut rim in a darker shade of its own colour, not a black outline.
- **Silhouette edge:** a single thin dark cut line, plus a one-pixel sliver of
  card thickness below. There is no white sticker margin.
- **Team colour:** the overalls (full team colour) and the bandana (a lighter
  shade). In the art these are painted magenta and swapped in game.
- **Classes:**
  - Digger: orange miner's helmet with headlamp, pickaxe.
  - Builder: yellow hard hat with goggles, tool belt with pouches and a brass
    buckle, tape measure, wrench.
  - Scout: leather flying cap with goggles, backpack.
  - Saboteur: dark bobble beanie, dark goggles, heavy gloves, dynamite.
- **Presentation:**
  - The cut-out stands upright (fixed-Y billboard).
  - It **flips over like a card** when the rat turns round.
  - It squashes on landing and stretches on take-off.
  - It has a soft **contact shadow** blot on the ground.
- **Resolution:** frames are 144 px (2x the old 72), filtered with mipmaps, so
  they stay crisp up close and calm far away.

## 7. Effects

- Mining and breaking throw **tumbling scraps of card and paper**: torn
  polygons, some with a band of flutes. They spin, catch the air (damping) and
  flutter down slower than gravity. Dirt and grass give kraft scraps, and a
  puff of cream paper bits goes with every break.

## 7b. Gadgets, machines and tools

- **Gadget blocks** use the terrain shader like any block: ladders, stashes
  and sentry bases are **craft sticks**; gates, traps, pads, springs,
  conveyors, highways, teleporters and the automaton nest are
  **poster-painted card** (brush strokes, worn kraft corners); the bubble is
  **cellophane** (`ChunkMesher.paper_code`).
- **Models built in code** (the Menagerie's clockwork animals and sentry
  heads, the Pump Gun and Tinker Wrench, the first-person paws, siege
  machines, pickups) use `PaperKit` (`scripts/world/paper_kit.gd`) and
  `assets/shaders/paper_card.gdshader`: lit by the set's sun, flat faces
  (round parts fold into facets like scored card), paper fibres, cut-card
  rims on boxes. Light greys automatically become **crumpled foil**
  (steel, tin), so a machine's metal reads as foil over card. Glass parts
  are the see-through variant.
- Only things that should glow stay flat and unlit: eyes, shot streaks,
  tether lines.

## 8. Rules of thumb

1. If it would not exist on a real craft table, don't add it.
2. Imperfection belongs in the material (creases, torn edges, brush strokes),
   never in readability.
3. Show the cardboard where the game changed the world. That is the
   identity.
4. Gameplay readability beats screenshots: team colours, cheese and rats
   must always pop.

## 9. Where things live

| What | File |
|---|---|
| Terrain shader (skin/inside, AO, corners, materials) | `assets/shaders/terrain.gdshader` |
| Water and cellophane | `assets/shaders/paper_water.gdshader` |
| Theatre sky | `assets/shaders/paper_sky.gdshader` |
| Paper sea | `assets/shaders/paper_sea.gdshader` |
| Block grid textures for the shaders | `scripts/world/voxel_world.gd` (`build_vox_textures`, `_vox_upload`) |
| Paper material per block | `scripts/world/chunk_mesher.gd` (`paper_code`) |
| Rat art generator | `tools/paper_rats.py` → `assets/rats/` |
| Clouds and chip art generator | `tools/paper_props.py` → `assets/props/` |
| Hanging clouds | `scripts/match/paper_props.gd` |
| Rat presentation (flip, squash, shadow) | `scripts/actors/rat_sprite.gd` |
| Paper chip bursts | `scripts/match/match_view.gd` (`_burst`, `paper_color`) |
| Lighting, environment | `scripts/match/game_session.gd` (`_ready`) |
| Screenshot rig | `tests/dev/paper_showcase.tscn`, `tests/dev/gadget_shot.tscn` (every gadget and machine) |
| Paper for code-built models | `scripts/world/paper_kit.gd`, `assets/shaders/paper_card.gdshader` |
