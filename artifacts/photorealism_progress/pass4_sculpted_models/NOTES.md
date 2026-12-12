# Pass 4: sculpted models (headless Blender)

Software Vulkan (lavapipe), 960x540, Graphics: Photo, arena The Office Desk. Shot with
`tests/dev/photo_shot.tscn`. The `sculpt_*` frames are Cycles previews of the models from
`tools/blender/make_photo_models.py` (not game frames).

Target: the desk reference picture (brown rats with gear, a holed cheese wedge, a glowing
cratered Moon Cheese on a scorch with crumbs, a brass coil spring on plywood, a furry paw
holding a wood-and-brass pick).

What changed since pass 3: the rat's body, legs, toed feet, ears, nose, eyes and tail are
sculpted meshes (the tail is new: 44 scale rings, it sways); every toe and finger has a
separate keratin nail; first-person hands are sculpted (palm pads, three-joint fingers,
thumb, nails) on a solid furred forearm (the old sleeve was hair with no skin under it, which
is why arms looked see-through); the Bonk tool on Photo is a sculpted pick; loose cheese is a
sculpted Swiss wedge; the Moon Cheese is a sculpted cratered ball with crumbs on its scorch;
the Spring is a brass coil on a plywood plate that squashes when it fires.

## Flaws still seen in these frames (open)

| Frame | Flaw |
|---|---|
| all | Still short of the reference. The models now have real shapes, but the frame is lit and textured like a game: 256 px tiling textures on flat block faces, no depth of field at this size, hard shadows from the software renderer. Not checked on a real GPU. |
| `rat_*` | Fur is shells over a smooth sculpt, not groomed strands: it reads as a dark fuzzy coat, with none of the reference's lighter belly, guard hairs or sheen. The rat has no skeleton, so legs swing from the hip and the spine does not bend. |
| `rat_*` | Clothes and gear (pack, harness, goggles) are still boxes and cylinders refitted to the slimmer body, and the hat is the flat pixel-art sprite. The reference has sewn canvas packs and a folded paper hard hat. |
| `rat_*` | The yellow boards behind the rat are its Paper Airplane: the rig holds the rat just off the floor, so the bot thinks it is gliding. A rig artefact, not a model fault. |
| `office_desk_hero`, `cheese_wedges_pick` | Hands: nails and palm pads are too small to see at 960x540; the fingers do not close round the pick's haft (it sits against the palm). The left hand is an open, spread paw at all times. |
| `office_desk_hero` | Forearm fur is much darker than the reference's warm brown and looks spiky at the wrist where the shells end. |
| `moon_cheese` | Craters read, but the glow is a flat orange halo; the reference has heat shimmer, smoke and a burnt, cracked crater in the mat. Crumbs are small and few. |
| `brass_spring` | Coil and plywood read well. The brass is clean; the reference's is scratched and has a screwed mounting plate. |
| not in frame | Not re-modelled yet, still box-built: conveyor (dowel rollers), printer, cardboard castles, clothespin zip-line (that gizmo is not on this branch at all), sentries, machines, every other gizmo and tool. |

## Checks

- `BW_TEST=photo_level`: 119 checks pass (new ones cover every sculpted part, sizes, fur
  length, and the Spring coils appearing and going away with the level).
- `tools/check.sh --fast` passes. The full gate was not run.
