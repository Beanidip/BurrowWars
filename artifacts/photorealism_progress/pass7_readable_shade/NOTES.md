# Pass 7: readable shade (lighting overhaul)

Software Vulkan (lavapipe), 960x540, Graphics: Photo, from `tests/dev/photo_shot.tscn`.
The request: "way too much shadow causing everything to appear too dark to see".

## What was wrong

The Photo level was lit like a film still: one sun with full-strength shadows, and only sky light
and SDFGI in the shade (both blocked by anything overhead). On top of that the terrain shader
darkened corners three times over, SSAO veiled whole walls, and Menagerie's night multiplied the
whole picture by a blue wash. Sun-away faces and cast shadows were near black, a cave showed only
its crystal-lit patches, and a dug tunnel was pure black.

## What changed (`scripts/core/photo_look.gd` unless noted)

| Change | Detail |
|---|---|
| Fill light | `PhotoFill`: shadowless directional per mood, comes down at 35 degrees from the side away from the sun. Lights tops and the block sides the sun never reaches. |
| Bounce light | `PhotoBounce`: shadowless directional per mood, comes up at 35 degrees along the sun's heading. Lights ceilings, undersides and sun-side walls in cast shadow. |
| Eye light | `PhotoEye`: shadowless omni on the player's camera, 10 blocks, nearly flat falloff. Lights a tunnel's walls whichever way they face; a little specular so metal in the hand shows. |
| SSAO | radius 1.4 -> 1.0, intensity 2.4 -> 1.3, power 1.6 -> 1.2, light affect 0.15 -> 0: a contact shadow, not a veil. |
| Terrain and card shaders | corner darkening in the colour 0.55 -> 0.3, `AO_LIGHT_AFFECT` 0.35 -> 0.12 (cards 0.3 -> 0.1), dug-depth darkening at most 10 % (was 20 %). |
| Grade | contrast 1.06 -> 1.0; SDFGI energy 1.0 -> 1.25 by default. |
| Moods | every mood has `fill` and `bounce`; ambient, exposure and some sun angles rebalanced; neon's old flat-ambient key `fill` is now `ambient_color`. |
| Menagerie night | room/sky keeps 0.45 of its light (was 0.1), the fill turns to moonlight, the blue screen wash is 0.25 strength in Photo (paper looks keep 0.55; `menagerie_view.gd`). |
| Rig | `tunnel` mark (digs and looks along a player's tunnel), `NIGHT=1` (holds Menagerie at night). |

## Measured before and after

Luminance 0..1 of rows 60 to 400 of each frame (scoreboard and HUD row left out).
"Shade" is the 10th percentile; "near black" is the share of pixels under 0.08.

| Mood | View | Mean before | Mean after | Shade before | Shade after | Near black before | Near black after |
|---|---|---|---|---|---|---|---|
| desk (The Office Desk) | wide | 0.605 | 0.702 | 0.126 | 0.404 | 6.7 % | 0.0 % |
| desk | back (into the shade) | 0.560 | 0.694 | 0.126 | 0.380 | 5.2 % | 0.0 % |
| desk | cave | 0.092 | 0.313 | 0.000 | 0.095 | 76.4 % | 5.7 % |
| desk | dug tunnel | 0.000 | 0.191 | 0.000 | 0.115 | 99.9 % | 0.7 % |
| Menagerie night (desk) | wide | 0.207 | 0.424 | 0.005 | 0.181 | 30.5 % | 1.6 % |
| Menagerie night | back | 0.171 | 0.413 | 0.000 | 0.164 | 39.9 % | 1.2 % |
| Menagerie night | cave | 0.056 | 0.199 | 0.000 | 0.039 | 86.2 % | 22.3 % |
| Menagerie night | dug tunnel | 0.046 | 0.149 | 0.000 | 0.059 | 94.4 % | 21.3 % |
| neon (Blade-Rat City) | wide | 0.108 | 0.214 | 0.000 | 0.060 | 69.6 % | 16.1 % |
| neon | back | 0.102 | 0.194 | 0.006 | 0.056 | 63.1 % | 16.7 % |
| neon | dug tunnel | 0.094 | 0.172 | 0.000 | 0.052 | 80.0 % | 38.1 % |

Frames: `desk_before_after.jpg`, `night_before_after.jpg`, `neon_before_after.jpg`
(top row before, bottom row after).

Before-only numbers for the `day` mood (Garden), for whoever renders its "after":
wide 0.453 mean / 0.158 shade; back 0.305 / 0.023 (29.6 % near black); tunnel 0.001 (99.7 % near black).

## Not rendered (open)

| What | State |
|---|---|
| `day`, `cellar`, `twilight`, `moon` moods | **No "after" frame.** They got the same recipe with fill and bounce scaled from the desk's, but nobody has looked at them. The fill and bounce numbers in `MOODS` are the place to adjust. |
| `cellar`, `twilight`, `moon` | No "before" frame either (one render at a time fits in this machine's memory, about 7 minutes each; the user called the full set off). |
| Night and neon "after" frames | Rendered from a tuning copy of the project with the same numbers as shipped (neon: fill 0.9, bounce 0.54, eye 0.675), not from the committed tree itself. The desk frames are from the committed code. |
| Real hardware | Everything here is a software renderer at 960x540. Three extra shadowless lights are cheap, but the cost is unmeasured. |

## Flaws seen in these frames (open)

| Frame | Flaw |
|---|---|
| desk wide, back | The open desk is now a little pale: shadows on the cutting mat are soft and the brightest mat squares are close to white. Lowering the desk's `exposure` (0.88) or its `fill` (1.2) brings contrast back at the cost of the shade. |
| desk tunnel | Lit evenly, like deep shade: readable, but there is no sense of light falling off down the tunnel. |
| all tunnels and caves | The helper lights pass through rock, so a sealed cave is as bright as an open pit. Physically wrong; chosen so that nothing is unreadable. |
| night | Reads as a blue dusk more than a dark night. `NIGHT_SKY`, `NIGHT_WASH` and the night factors in `PhotoLook.night` are the knobs. |
| neon | Walls now read as purple masses, but a quarter of the tunnel view is still near black, and the hands pick up a strong pink cast from the bounce. |
| night cave | About a fifth of the frame is still near black away from the crystals. |
