# Pass 3: arena moods, paws, lit windows

Software Vulkan (lavapipe), 960x540, Graphics: Photo. Shot with `tests/dev/photo_shot.tscn`.

What changed since pass 2: the Moon Cheese is a pitted ball with a scorch mark instead of a
white glow, first-person paws have toes and claws, the neon city has a fill light and puddles
that carry the signs' colours, Rat Metropolis has lit windows at dusk and only warm paint
glows, softer cracks in stone, the camera rig keeps staged props out of the lens.

## Flaws still seen in these frames (open)

| Frame | Flaw |
|---|---|
| `office_desk_moon_cheese`, `office_desk_rat` | Still a game frame, not a photograph: every surface is a flat box face with a tiling 256 px texture; shadows are hard-edged at this size; the scorch mark reads as an orange ring more than soot |
| `office_desk_rat` | The rat is a smooth fur-textured body, not groomed fur; no goggles or backpack detail beyond boxes; the hat is a flat paper cut-out |
| `office_desk_first_person` | Paws are simple spheres and capsules; held tools are the craft-paper models with photo materials |
| `menagerie_cave` | Crystals are glowing cubes with no refraction; the staged printer and stash are block-built; no chalk floor lines or muzzle sparks in the frame |
| `blade_rat_city_street`, `blade_rat_city_alley` | Puddle colours are painted in by the shader, not true reflections of the signs; towers are plain dark boxes; rain is thin; no steam or lanterns on the noodle stand |
| `rat_metropolis_plaza`, `rat_metropolis_street` | Towers are plain brick boxes; no street lamps (the arena has none above ground), no lightning cables, no clocktower prop; cobbles tile visibly |

Not attempted: re-modelled sentries, Menagerie machines, Giant Cheese Wheel, noodle stand,
hover-spinner, clocktower. The film-lookalike car and characters in the reference pictures
were not copied.
