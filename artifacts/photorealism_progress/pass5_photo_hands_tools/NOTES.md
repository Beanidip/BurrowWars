# Pass 5: photo-textured hands, brass wrench, flip lighter

Software Vulkan (lavapipe), 960x540, Graphics: Photo. `rig_*` frames are from the hands-only
rig `tests/dev/hand_shot.tscn` (plain backdrop, no match); `game_*` frames are from
`tests/dev/photo_shot.tscn` on The Office Desk.

Targets: the user's two reference photos. One (kept at `tools/blender/ref/rat_hands.webp`)
shows two rat hands on wood and is the source of the skin texture. The other shows a left
hand holding an open brushed-steel flip lighter with a flame and a right hand gripping an old
brass adjustable wrench; it was not available as a file, so the wrench and lighter were
modelled by eye from it, with procedural brass and steel.

What changed since pass 4:
- First-person hands are rebuilt from landmarks traced on the reference photo
  (`tools/blender/hand_ref.py`). The back of each hand is UV-mapped onto the photo itself
  (`assets/photo/hand/rat_hand_albedo.png`, see `hand_atlas.jpg`); the palm half of the atlas
  is synthesized from the photo's finger skin. Three poses: open, fist (tools), cupped (lighter).
- Forearm fur takes its colours from the photo (grey-beige, 15% of the rat's coat colour).
- The Menagerie's Tinker Wrench is a sculpted old-brass adjustable wrench held in the fist.
- L takes out a brushed-steel flip lighter in the left hand: the hand drops, comes back
  holding it, the lid flips open, the flame lights and casts a small warm light. L again
  closes it and puts it away. The flame sways slowly; it does not flicker fast.

## Flaws still seen in these frames (open)

| Frame | Flaw |
|---|---|
| all | Only seen on a software renderer at 960x540. Shadows, bloom and skin shading may differ on a real graphics card. |
| `rig_hands_sheet` | The three hand poses swap at the low point of the hand's dip; fingers do not animate between them. |
| `rig_hands_sheet` (lighter) | The lighter rests on the cupped palm; the fingers do not wrap it as in the reference, and the thumb does not strike the wheel. There is no spark. |
| `rig_closeup_sheet` | Up close the forearm fur reads as coarse spikes, not fine hair, and its edge at the wrist is abrupt. |
| `rig_closeup_sheet` | The palm side is synthesized skin: no real pad or crease detail from a photo. Only the back of the hand is the photo. |
| `rig_closeup_sheet` (wrench) | A nail tip still shows as a speck through the wrench handle; the flat bar sits in a fist posed for a round haft. |
| `game_pick_and_lighter` | The pick's brass head blooms too brightly in the match lighting and reads as glowing. |
| `game_menagerie_wrench` | The wrench is clean polished brass; the reference's is darker, pitted and scratched. |
| `rig_lighter_dark_room` | The flame's light is weak on the room and strong on the hand; the steel case goes nearly black with nothing to reflect. |
| all | The lighter is first-person and local only: other players do not see it, it has no gameplay effect, and it has no controller button. |
