# Burrow Wars style guide: look, juice, accessibility, budget

These rules apply to every branch. Read this before adding a gizmo, a prop, an
effect or a screen. Terrain and paper materials are covered in more depth in
`docs/papercraft/STYLE_GUIDE.md`, and asset sizes in `docs/ART_SPEC.md`. If the
code and this guide disagree, the code wins: fix the guide.

## 1. North star: desk-drawer papercraft, rat-scale invention

Every tool, gizmo, prop and panel should look like clever rats raided an art
studio, a craft drawer and a jar of hardware, then built it themselves:

| Material | Where it shows up |
|---|---|
| Corrugated kraft cardboard, fluted edges showing | Crates, printer bodies, cannon barrels, sentry heads, conveyor frames |
| Torn cream masking tape | Corners, seams, repairs, the snap tabs between conveyor segments |
| Balsa and popsicle-stick wood | Trap bases, spring pads, dowel wheels and rollers, tripods |
| Twine | Bindings on TNT and cannon barrels |
| Paperclips, brass fasteners, brass rings | Trap bars, sentry shell casings, cannon bands, the wind-up key |
| Rubber (bands, squeaker domes) | Squeaker Pads, future bumpers |
| Bottle caps, tin cans | Lids, buckets, small machine parts |

Rules of thumb:

- **One silhouette per gizmo.** You should be able to tell a printer from a
  trap from a spring by outline alone, at 20 blocks, on Potato.
- **Team colour is an accent, not a coat of paint**: a tape strip, an LED, a
  ring on the target. The body stays craft material.
- **Chunky, not fiddly.** Parts are boxes and simple cylinders, merged into
  the chunk mesh or a shared `MultiMesh`. No per-gizmo nodes for decoration.

## 2. Colour and UI

| Role | Colour |
|---|---|
| Ink (all text and outlines) | `#241C15`, dark warm brown-black |
| Paper (index cards, panels) | `#FAF5E8` |
| Sticky note | `#FFF394` |
| Cutting-mat teal (accents, the Office Desk) | `#2A7E78` |

- Dark ink on light paper, everywhere. No dark wooden panels, no light text
  on dark backgrounds. Every screen uses `res://assets/ui/paper_office_theme.tres`
  and the `UiKit` presets.
- Warm, sunlit saturation: the colour grade boosts saturation (1.15 today in
  `game_session.gd`; keep it at or below about 1.22).
- **Clear centre screen.** The middle of the screen holds only the white
  crosshair: no centre banners, no stamina rings, no floating words through
  walls. The fixed HUD corners are described in `CLAUDE.md` and
  `docs/HUD_MESSAGES.md`.

## 3. Juice grammar: three beats

Every gizmo action should have these three beats, in this order:

1. **Anticipation** (1–3 frames, 0.05–0.20 s). A coil squashes, a crease
   tucks, a fuse sizzles, a scanner bar sweeps, a rubber band stretches. It
   tells the player something is about to happen.
2. **Snappy action pop.** Squash and stretch, an origami unfold, a barrel
   recoil. Heavy impacts get 30–50 ms of hitstop or a camera punch of about
   the same length. The three core hits have it too (`Config.HIT_HITSTOP`
   35 ms, your own camera only): your bonk landing or one landing on you,
   your Ground Slam, and the block you were digging breaking
   (`PlayerController.hit_beat_for`).
   The beat's length goes by weight (`Config.HITSTOP`, 30–60 ms: a Ground
   Slam 55 ms, the rest 35 ms). For that beat the camera holds and so does
   every rat card (`Juice.frozen`); the rats and every tick carry on
   underneath. A spring that throws you adds a small shake and a wider view
   (`Config.FEEL` `launch`), no freeze: it fires too often for one.
3. **Tactile settle and Foley.** 3–6 pooled paper scraps or a dust ring, and a
   sound you could only get from craft material: paper and tape, wood and
   cardboard, springs and rubber, brass and tin.

Keep each beat short. If the gizmo fires often (conveyors, sentries), the pop
and the settle get smaller and the sound gets quieter.

## 4a. Drop-in placement

A placed block, gizmo, stone patch or paste lands instead of popping in, in under 0.25 s:
it appears `Config.DROP_LIFT` (0.35 blocks) above its cell and falls (ease-in,
`DROP_FALL` 0.08 s), lands with a cardboard **THOCK** (`card_thock`) and squashes to
`DROP_SQUASH` (115% wide, 85% tall, `DROP_POP`), then settles back with one small overshoot
(`DROP_SETTLE` 0.12 s) and a 4–6 chalk-dust puff from the burst pool (no puff on Potato).

- Look only: the server sets the block at once; only the client's drawing waits.
- A group placed in one frame (Builder `Patch 3x3`, a paste) drops as **one** piece with one
  THOCK and one puff. At most `DROP_MAX` (12) drops at a time; past that, pieces appear in
  place with the THOCK.
- **Reduced motion** (Settings) turns the drop and squash off; the sound stays. It also turns
  off screen shake, the field-of-view punch, the hit freeze and the loading camera.
- **Camera feedback goes through `CamFeel`** (`scripts/actors/cam_feel.gd`), never a random
  camera jump: an effect adds trauma from its row in `Config.FEEL`, the shake drawn is trauma
  squared and smooth, and a big hit nearby also widens the view a few degrees and eases back.
  The player scales all of it with Settings > Video > **Camera shake** (0% to 150%). It is looks
  only: the player's own screen, nothing sent over the network.
- **Diorama blur** (Settings > Video, off by default) softens the top and bottom of the screen in
  a match. It is one screen pass under the HUD (`DioramaBlur`), and Potato never draws it.

## 4b. Stepped VFX ("on twos")

Hand-made effects draw on a stepped clock, `Config.VFX_STEP_FPS` (12 fps; 0 = smooth), so
they read like stop-motion against smooth gameplay. Every stepped effect reads its time
through `SteppedTime` (`scripts/core/stepped_time.gd`); none keeps its own timer.

| Stepped | Not stepped (stay smooth) |
|---|---|
| Burst pool (paper-break and cardboard puffs), TNT smoke puffs | Rats, camera, view model |
| Paper Shredder Blizzard strips | Cheese, Moon Cheese, projectiles, machines' movement |
| Printer teleporter: origami fold, scan bar, print-out slide, unfold | HUD, crosshair, chalk and gizmo-path previews |
| The breeze in the paper flowers and tufts (`paper_flower.gdshader`) | A flower bending aside as a rat passes (it follows the rat) |
| Paper motes drifting and tumbling (`paper_motes.gdshader`) | |
| | The drop-in itself (it is too short to step) |

Only motion is stepped, never brightness: nothing may visibly change colour or light each
step, so stepping cannot read as flicker.

## 4. Photosensitivity and readability

- **No rapid blinking or strobing.** Anything that pulses does so at 1 Hz or
  slower, as a smooth fade or "breath". A warning that must be urgent gets
  louder or bigger, not faster.
- **World markers and chalk lines are depth-tested.** Nothing draws through
  walls except the few markers that are meant to (listed in
  `docs/NOTIFICATION_AND_PING_AUDIT.md`).
- **Floating text (`MatchView._float_text`) is only for imminent danger**: the
  `!!` over a lit TNT or Wind-up Decoy fuse. It is depth-tested and capped at
  28 blocks. Everything else is a sound plus a local effect.

## 5. Performance budget (Potato is the floor)

Potato must stay smooth on integrated graphics. Its values live in
`scripts/core/graphics.gd` (`LEVELS["low"]`):

| Setting | Potato |
|---|---|
| 3D render scale | 0.75 (the 2D HUD stays at full resolution) |
| Sun shadows | none: baked corner shading and flat blob shadows instead |
| Dynamic `OmniLight3D`s | 0 (glows are unshaded halos) |
| Far plane / fog | 85 blocks, plain depth fog from 50 |
| Particles | 25% (`Graphics.fx()` is 0.25); trails off |
| Chunk remeshing | `remesh_batch` 4, `remesh_place` 2 per frame |

For every preset:

- **Shaders** must compile under the Compatibility renderer
  (`--rendering-driver opengl3`) and be warmed up in
  `GameSession._warm_shaders`, so nothing compiles mid-match. Prefer uniforms
  over new shader files: a branch on a uniform costs no extra compile.
- **`cast_shadow = OFF`** on every particle, smoke puff, shell casing, ring,
  label and small decal.
- **Sounds** go through `Sfx`, which drops repeats within 0.05 s
  (`Sfx.COOLDOWN`) and caps each sound at 3 voices (`Sfx.VOICES`). Looping or
  frequent sounds are distance-attenuated.
- **Textures**: craft textures 256–512 px, VRAM-compressed, mipmapped. Pixel
  art effect sheets stay lossless with nearest filtering.
- **Pooling**: paper bursts use the 20-emitter pool in `MatchView`. Confetti,
  cardboard scraps and dust for the big moments (a blast, a Ground Slam, a
  wheel capture) come from `ScrapPool`: one `MultiMeshInstance3D`, one draw
  call, 384 opaque bits made once and reused (96 on Potato), nothing
  allocated a burst. New chain-reaction debris goes there, not into new nodes. Extra
  confetti, scraps and shell casings are skipped on Potato
  (`Graphics.fx() < 1.0`).

## 6. Next-wave gizmos (design only, not built yet)

These are ideas for the next batch of Rube Goldberg gizmos. Each must stay
grid-driven or `MultiMesh`-batched, with no per-gizmo `Area3D` and no
`OmniLight3D`.

| Gizmo | Look | Does | Sound |
|---|---|---|---|
| Pneumatic Bendy-Straw Tube | Clear bendy straw with taped hex flanges | Sucks cheese and items in at one end and shoots them out of the other | *FWOOP!* |
| Clothespin Zip-Line | A wooden clothespin riding a sewing-spool thread | Carries a rat or cheese along a line between two posts | Spool whirr |
| Rubber-Band Pinball Bumper | A thumbtack ringed with rubber bands | Bounces anything that hits it back out faster | *TWANG!* |
| Paper-Cup Catcher Funnel | A 3x3 wide-mouth paper-cup hopper | Catches flying cheese and drops it neatly into the cell below | Papery *thup* |

## 6a. Where the look lives in code

| What | Where |
|---|---|
| Craft models of block gizmos (springs, wall springs, TNT, highways, traps, squeakers, flypaper, stashes, nests): tagged boxes merged into the chunk mesh | `scripts/world/gizmo_models.gd` (`GizmoModels.boxes`), drawn by `ChunkMesher._gizmo` |
| The held (first-person) versions: the same parts, shrunk | `PawProps._model` |
| Conveyor kraft belt and ink chevrons; snapping onto a line | terrain shaders (`belt_ink`), `Match.snap_conveyor` / `belt_line` |
| Juice: spring pad squash, squeak rings, white-out splats, paperclip shells, decoy blush, belt ripple and hum, Express marimba and desk bell, the Team Stash heap | `scripts/match/gizmo_juice.gd` (`GizmoJuice`, pooled, warmed in `_warm_shaders`) |
| Cannon (matchbox carriage on bottle caps, paper-towel-tube barrel with rubber bands and a straw fuse), crane (cereal-box base, popsicle mast with matchstick rungs, binder-clip jib, eraser counterweight), dozer (matchbox on rubber-band tracks, eraser cab, tin-lid blade): one data list each, shared by the world and the paw | `scripts/world/machine_models.gd` (`MachineModels`), drawn by `ContraptionView._build` and `PawProps._cannon/_crane/_dozer` |
| Thrown Impulse Grenade (blue rubber ball, tape band, paperclip pull ring) and Mobile TNT stick (twine bands, paper wick) | `ContraptionView._sync_sticks`, `PawProps._grenade` |
| Sentries on taped balsa tripods (Scrap Sentry: a tape-dispenser turret; Glue Sentry: a school glue bottle with an orange nozzle; Stapler Sentry); every machine's brass wind-up key and tape seam | `scripts/match/menagerie_view.gd` (`_sentry_model`, `_wind_key`), `PawProps._sentry` |
| The Wind-up Decoy's key (own team only), and the slow key in every bot rat's back (`follow`) | `scripts/match/wind_key_view.gd` |
| First-person paper-tube arms, tape cuff, team stripe, toe beans | `scripts/actors/view_model.gd` |
| Loose scrap (brass foil and a tin gear) and twine-tied parcels | `MatchView._make_pickup` |
| Tape band on team gates, tape on team blocks' outer corners, twine lashings on ladders | `ChunkMesher` (`GATE_TAPE`, `_team_corners`, `LADDER_TWINE`) |
| Pump Gun and Tinker Wrench | `scripts/actors/tool_models.gd` |
| Gear in the left paw, improvised DIY from office and art supplies: crooked parts held with tape, rubber bands, twine and staples, plus a team-colour marker doodle (glue-stick jetpack, eraser bubble shoes, pencil-handled magnet, stapled lunch bag, paperclip-hook glove, notebook-paper plane, paper-plate shield); shown only in first person, never worn on the rat | `PawProps` (`_jetpack` ... `_shield`), `ViewModel._update_gear` |
| TNT camera punch (40 ms) | `PlayerController` (`PUNCH_TIME`) |
| Screen shake and field-of-view punch | `CamFeel`, `Config.FEEL` and `SHAKE_*` / `FOV_PUNCH_*` |
| Hitstop lengths, the rat cards' freeze, the squash spring | `Juice` (`scripts/core/juice.gd`), `Config.HITSTOP`, `SQUASH_HZ` / `SQUASH_DAMPING` |
| Confetti, cardboard scraps and dust in one draw call | `scripts/match/scrap_pool.gd` (`ScrapPool`), `MatchView._scraps` |
| In-match tilt-shift (optional) | `DioramaBlur`, `Config.DIORAMA` |
| The printer teleporter | `scripts/world/printer_model.gd`, `teleporter_view.gd` |
| Drop-in placement: pooled proxy meshes, the THOCK and puff, holding the chunk remesh until the proxy lands | `scripts/match/drop_in_view.gd` (`DropInView`), `VoxelWorld.hold_remesh` |
| Stepped VFX clock | `scripts/core/stepped_time.gd` (`SteppedTime`) |
| Flowers and tufts that sway and are brushed aside; paper motes in the air (none on Potato) | `PaperProps.sway_material`, `paper_flower.gdshader`; `scripts/match/paper_motes.gd` (`PaperMotes`), `paper_motes.gdshader` |
| What still fits the look, ranked | `docs/TECH_AUDIT.md` |

The printer keeps a 1.5 s trip (slower than the 0.35 s first asked for) so the
origami fold and the print-out can be seen.

## 7. Checklist for a new gizmo

- [ ] Reads by silhouette; built from the craft materials above; team colour as an accent only
- [ ] Anticipation, pop, settle, each with a craft sound (`tools/make_sfx.py`)
- [ ] Nothing blinks faster than 1 Hz; markers depth-tested
- [ ] Drawn in the chunk mesh (a `GizmoModels` model) or a shared pool; shadows off on small parts
- [ ] New materials warmed up in `_warm_shaders`; Potato skips the extras
- [ ] Listed in `docs/SOUND_LIST.md`, `CHANGELOG.md` and `docs/DEV_GUIDE.md`
