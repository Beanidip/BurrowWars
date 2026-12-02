# Burrow Wars art folder: your replacement art goes here

Every file in this folder is an **art slot**. Each one already holds the
game's current art as an example. To replace a piece, make your own version
and **save it over the file with the same name**. Leave a file alone and the
game keeps its current look for it.

`slots.csv` lists all 81 slots, with sizes and notes for each.

> Status: the game does **not** read this folder yet. The next step is a
> one-command importer (`tools/import_art.py`). It will clean up your photos
> (background removal, cropping, tiling, colour matching) and feed them in.
> Until then this folder is the shopping list, plus a place to collect
> finished art. Godot ignores it (`.gdignore`), so you can drop anything in.

## What's in here

| Folder | Slots | What |
|---|---|---|
| `blocks/` | 34 | One square photo per block face (see below) |
| `rats/<class>/` | 12 | Side, front and back sheets for the digger, scout, builder and saboteur |
| `props/` | 23 | Clouds, banners, flowers, grass tufts, backdrop trees, burst, paper chips |
| `hats/` | 12 | Cosmetic hats |

### Blocks
Each block material has up to five faces:

| Suffix | Meaning |
|---|---|
| `_top` | Seen from straight above |
| `_side` | Seen straight on from the side |
| `_edge` | The top block of a cliff: its side, with open air above. The corrugated lip or felt overhang goes here |
| `_cut` | The **inside** of the material, exposed where a rat digs sideways. For cardboard that's the corrugated cross-section |
| `_cut_top` | The floor of a dug hole |

Photograph a piece **bigger than one block** and crop a square from the
middle. Surfaces should **tile**: the left edge should continue into the
right edge and the top into the bottom. The importer will help with that.

The game adds these on top of your photos, so don't paint them in:
- shadows and sunlight
- soft shading in inside corners
- dark lines on outside corners
- the felt overhang's shadow
- water movement

**Team colours:**
- `team_paint_side`, `team_base_side` and `team_gate_side`: photograph them
  **white or light grey**. The game paints them blue or red.
- `paint_paper_side`: photograph white paper. It's tinted to any paint
  colour.
- `glass_wrap_side` and `team_gate_side`: save as PNG with transparency,
  because they're see-through plastic wrap.

### Rats
Each sheet is a grid of **144x144 frames**, 4 columns by 9 rows, one row per
animation: idle 2, run 4, jump 3, dig 3, attack 2, hurt 2, build 3, use 3,
down 4 frames. See `rats/_layout_guide.png`.
- `side.png` faces **right** (the game mirrors it).
- `front.png` and `back.png` only need idle, run, jump, hurt and down. Leave
  the other rows empty.
- **Clothing in magenta** is swapped for the team's colour in game.
- Use a transparent background.

> Easier route, coming with the importer: photograph each **body part** once
> (head, ears, body, arms, legs, tail, hat and tool per class, in side, front
> and back) and the game will pose every frame for you. You won't need to
> make 224 frames by hand.

### Props and hats
These are single cut-outs on a transparent background, around the size of
the example (bigger is fine; keep the shape and proportions). Paper chips
(`chip_*.png`) should be **white**: the game tints them to the block being
broken. Magenta on hats is team colour.

## Photography tips
- Shoot **straight down**, in soft, even light: overcast daylight or two
  lamps from opposite sides, and **no flash**.
- Keep the camera at the **same height every time**. One block is about a
  5 cm square.
- For cut-outs, use a **plain green or white background**.
- **Matte** paper photographs better than glossy.
- Save surfaces as `.png` or high-quality `.jpg`. Cut-outs must be `.png`.
