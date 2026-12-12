# Pass 6: fingers that move, fine fur, worn brass, a struck lighter

Software Vulkan (lavapipe), 960x540, Graphics: Photo. `rig_*` frames are from the hands-only
rig `tests/dev/hand_shot.tscn` (plain backdrop, no match); `game_*` frames are from
`tests/dev/photo_shot.tscn` on The Office Desk.

This pass works through the flaw list of pass 5.

| Pass 5 flaw | Now | Frame |
|---|---|---|
| The three hand poses swapped; fingers did not animate. | The hand is one mesh with ten blend shapes. Fingers close and open through sculpted in-between poses in 0.16 s (`PhotoHands.set_pose`). | `rig_hands_sheet` (row 2 left: the fist half shut; row 3 left: the lighter hand half shut) |
| The lighter rested on the palm; the thumb did not strike; no spark. | A solved hold: the fingers wrap the case. The lid flips, the thumb lifts (`cock`), comes down on the wheel, one burst of sparks flies, the flame catches. | `rig_lighter_sequence`, `rig_lighter_top`, `game_pick_and_lighter` |
| Forearm fur was coarse spikes with an abrupt wrist edge. | 28 thin shells with a mip-mapped strand map, combed along the arm; the coat thins to loose hairs over the wrist. | `rig_fur`, `game_*` |
| The pick's brass head bloomed and read as glowing. | Worn brass, rougher and darker: no white bloom in sunlight. | `game_pick_in_sun` |
| The wrench was clean polished brass. | Worn brass: scratches, dull tarnish, pits. | `rig_brass`, `game_menagerie_wrench` |
| A nail speck showed through the wrench handle. | A second fist (`gripw`) set for the wrench's flat bar. | `rig_brass` |

Also fixed on the way:
- A dark jagged seam where the back-of-hand photo met the palm half of the texture (see
  `hand_atlas`: the photo now fades to the palm's colours along the hand's outline).
- The hand's wrist stub poked through the forearm skin; the forearm now follows the wrist.
- **The sparks had never been drawn**: the lighter sits in the mirrored left hand, and the mirrored
  spark quads were culled as back faces. They were also aimed into the solid chimney. Found by
  rendering the strike in the rig (`SHOTS=strike`); `test_photo_hands` now checks both.

## Flaws still seen in these frames (open)

| Frame | Flaw |
|---|---|
| all | Only seen on a software renderer at 960x540. Shadows, bloom, fur and skin shading may differ on a real graphics card; speed is unmeasured. |
| `rig_lighter_sequence` | The sparks are 12 small square dots, slowed down in the rig so a still can catch them (they live 0.2 s, less than one software-rendered frame). At game speed they have not been seen in motion. |
| `rig_lighter_sequence`, `rig_fur` | Very close up the wrist's fur edge is ragged: single shells end in a hard alpha edge. Fine at play distance (`game_*`). |
| `rig_hands_sheet` | Finger motion is a blend between sculpted poses, not a skeleton: only the poses the script makes exist. The palm side is still synthesized skin. |
| `game_pick_in_sun` | The pick's head reads coppery orange in warm sun, with brown tarnish blotches that look a little like rust. |
| `game_pick_and_lighter` | In bright sun the lighter's steel reads dark grey-brown, and the flame is small against a lit scene. |
| `rig_lighter_dark_room` | The flame lights the hands well but the room weakly; the steel case is nearly black with nothing to reflect. |
| `game_*` | The left (open) hand shows the photo's dark fingertips strongly; the right hand's palm side is pale and a little flat in direct sun. |
| all | The lighter is first-person and local only: other players do not see it, it has no gameplay effect, and it has no controller button by default. |
| all | The reference photo's licence is unrecorded (`docs/ASSET_LICENSES.md`): confirm it before release. |
