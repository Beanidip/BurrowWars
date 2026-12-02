# Art import plan (notes for later, not built yet)

The user and their brother will replace the art with photos of real paper
and cardboard. `art/` holds one file per slot, pre-filled with the current
art (see `art/README.md` and `art/slots.csv`, 81 slots). The game does
**not** read `art/` yet (it has a `.gdignore`). This file is the plan for
when they ask for the importer.

## Goal
One command, `python3 tools/import_art.py`, takes whatever is in `art/`,
cleans it up, writes game-ready files into `assets/`, and reports what is
still a placeholder. Any slot left untouched keeps today's look.

## How to tell a photo from a placeholder
Keep a manifest (`art/.placeholders.json`) holding the hash of every file
as exported. A file whose hash differs has been replaced by the user. Only
those get imported, and the report lists the rest.

## Blocks (34 slots: `art/blocks/<material>_<face>.png|jpg`)
- **Clean up:**
  - centre-crop to square and resize to 512
  - normalise exposure and white balance against a grey reference, so photos
    from different days match
  - make tileable: offset by half and blend the seams, or mirror-blend the
    edges
- **Write** each slot into one texture atlas, `assets/blocks/paper_atlas.png`,
  as an 8x8 grid of 512 px tiles (so a 4096 texture; use 256 px tiles, a
  2048 texture, if that's too big). Also write a small JSON file mapping
  `material_face` to its atlas cell.
- **Shader (`assets/shaders/terrain.gdshader`):**
  - add `uniform sampler2D paper_atlas` and a per-material cell lookup.
    Better: a `uniform int atlas_cell[22 * 5]`, indexed by paper code × face
    (top, side, edge, cut, cut_top), with -1 meaning no photo, so the
    procedural look is used
  - when a cell exists, take the base colour from the atlas, using `g`
    (world face coordinates) for tiling, or `p` for one-per-block images
  - keep AO, corner lines, the dug-versus-natural choice, felt overhang
    shadows, bump (derive the height from the photo's luminance), the plastic
    wrap and the lava and water animation layered on top
  - the face is chosen in the shader as now: `side`/`top` from the face
    normal, `dug` from `vox_orig`, `edge` from `lip_open`
- **Team blocks and paint paper** are photographed white or grey: multiply by
  the vertex colour (`COLOR`) so they still take team and paint colours.
- **Glass and gate:** transparent PNGs in `paper_water.gdshader` code 7.
  Multiply alpha in.
- **Water and lava:** scroll the photo in two layers at different speeds to
  keep the motion.
- **Scrap** already samples a picture (`scrap_tex` / `assets/blocks/scrap_paper.png`):
  replace that file.

## Rats (12 sheets: `art/rats/<class>/<view>.png`)
- **Route A, whole sheets:** validate 576x1296 (4 × 9 frames of 144); key out
  a green or white background into alpha; copy to `assets/rats/<class>[_front|_back].png`.
  `RatSprite` reads those directly. Empty front and back cells fall back to
  the side view.
- **Route B, body parts (recommended):**
  - the user photographs each part once per view, about 10–12 parts per view
  - add `art/rats/<class>/parts/<view>/<part>.png`, plus a parts template
    listing the part names and pivot points
  - change `tools/paper_rats.py` so each `pen.shape`/`limb` group can be
    replaced by pasting the photographed part, rotated about its pivot with
    the same pose angles (`pose()`), then finished as now (`finish()`: sticker
    edge, card thickness)
  - parts to support: tail, back leg, back arm, body, overalls, belt, head,
    ear (×2 front), snout/muzzle, bandana, hat (per class), front leg, front
    arm, tool (per class)
- **Team colour:** clothing must be magenta (hue 0.76–0.90; see
  `RatSprite.tint`). Warn if a part has no magenta where clothing is
  expected.

## Props and hats
- Props: key the background to alpha, trim, keep the aspect, resize to
  roughly the original size, and write to `assets/props/<same name>.png`.
- Chips should come out white, because they're tinted in game.
- Hats: they're designed for 72 px frames and shown at 2x (`Hats.SCALE`). A
  photo needs downscaling so its width is at most 24, or `Hats` changed to
  accept 2x-native art (add `Hats.SCALE` per file).

## Helpers to write
- `key_background(img)`: estimate the background colour from the border
  pixels, flood-fill similar colour from the edges, then feather the alpha a
  little.
- `make_tileable(img)`.
- `match_exposure(img, ref_grey)`.
- **Template sheet** for batch photos: a printable PDF with 8 squares of
  5 cm and corner markers. The importer finds the markers, de-skews, and
  splits it into slots (OpenCV `findContours` + `getPerspectiveTransform`,
  or ArUco markers).

## Preview and verification
- **Preview scene:** reuse `tests/dev/export_art_slots.tscn`. Re-render the
  slots after import, then lay a contact sheet of old against new into
  `docs/papercraft/screens/import_preview.png`.
- **Test:** after an import, the `rat_views`, `hats` and
  `results_stats_and_emotes` tests must still pass, and so must the showcase
  (`tests/dev/paper_showcase.tscn`).
