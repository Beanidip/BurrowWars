# Burrow Wars: "Printer-grade" model pass for every gizmo, tool, weapon and mob

Work on a new branch `feat/printer-style-pass`, cut from `a2-sauce`. Do NOT commit or push to `main`.
Read `docs/DEV_GUIDE.md`, `docs/STYLE_GUIDE.md`, `docs/ART_SPEC.md` and `CLAUDE.md` first.

## The reference: the printer teleporter
The printer is the quality bar. Study these before touching anything else:
- `scripts/world/printer_model.gd` (`PrinterModel`): the model is **pure data**, a list of
  `[min, max, role]` boxes inside a unit cell with a fixed palette (beige kraft body with a
  dark and a light shade, dark glass, paper, ink keys). The chunk mesher (pads in the world),
  `PawProps` (the held prop) and the shader warm-up all draw from that one list. It has a
  per-cell `facing()`, so a row of them doesn't all look the same way.
- `scripts/match/teleporter_view.gd` (`TeleporterView`): only what **moves or glows**: an
  emissive status LED (no real lights), a scan bar, a sheet sliding out of the tray, the
  origami fold and unfold. Shared static materials, a calm <1 Hz jam pulse, nothing strobes.
- Why it reads well: it's a **real office object at rat scale** with a clear silhouette,
  3 to 5 materials that make sense (card body, glass, paper, rubber keys), small
  readable details (trays, lid, LED), a front that faces you, and an animation that tells the
  story of what the gizmo does.

## Goal
Give every other gizmo, tool, weapon and Menagerie mob the same treatment: a recognisable
real-world object built from the materials that object would really be made of, with the
same data-driven structure, the same level of small detail, and juice that explains what it
does. Keep every gameplay rule, size, hitbox and collision exactly as it is. This is a
look-only pass.

## Material language (pick what the real object would be made of)
| Material | Look | Use it for |
|---|---|---|
| Corrugated kraft card | beige/brown, darker fluted edges | bodies, housings, crates, bases |
| Folded paper / cardstock | off-white, crisp creases | sheets, flags, fins, labels |
| Masking tape | cream, slightly translucent edge | joints, repairs, team accent strips |
| Popsicle / balsa wood | pale yellow-tan, grain stripe | arms, levers, frames, handles |
| Brass / tin (bent paperclips, fasteners, springs) | warm metal, a soft highlight | coils, pins, hinges, wire |
| Rubber band / eraser | muted pink, red or tan, matte | grips, bumpers, the sticky hand |
| Twine / string | rough, tan | lines, pulleys, lashings |
| Binder clips, staples | black and steel | clamps, jaws, teeth |
| Dark glass / plastic | near-black, a soft sheen | screens, lenses, gauges |
| Felt / fabric | soft, matte | pads, cushions |
Team colour is **an accent only** (a tape strip, an LED, a flag), never the whole body.
No AI-generated textures; colours, vertex shading and the existing paper shaders only.

## Per-item direction (starting points: improve where you see a better real object)
**Gizmos**
- Spring / Angled Spring / Wall Spring: a bent brass paperclip coil on a card base plate,
  tape on the corners; the angled one on a folded card wedge pointing its way.
- Conveyor / thin conveyor: a rubber-band belt over two pencil rollers in a card frame,
  chevrons printed in ink on the band.
- Highway: a ruler-striped card strip with painted lane dashes.
- Ladder: popsicle-stick rails with matchstick rungs, tape at the joints.
- Cannon: a cardboard tube barrel on a matchbox carriage with bottle-cap wheels.
- TNT / Mobile TNT: rolled red paper sticks bound with twine, a paper wick.
- Traps / Sticky Trap / Pit: a mousetrap of popsicle wood and a paperclip bar; glue as a
  glossy puddle in a bottle-cap rim.
- Squeaker Pad: a rubber squeaky toy pressed into a felt pad.
- Paperweight: a glass dome with a cheese inside, hung on twine.
- Desk Fan: card blades in a bent paperclip cage, a cardboard base with a rotary switch.
- Scissor Grabber: popsicle-stick accordion with brass fastener pivots, binder-clip claw.
- Sticky Hand: a translucent pink rubber hand on a twine spool.
- Binder-Clip Catapult: keep as is if it already matches; tidy any rough parts.
- Zip-Line: twine line, clothespin trolleys, thumbtack anchors.
- Sentries (Menagerie): a stapler or tape-dispenser turret on a card post.
- Wind-up Decoy, White-Out Canister, Vault Alarm Bell, decoys and anything else in the
  Gizmos pocket: list every one (read `ClassDefs` / the Workshop list, the single source of
  truth) and give each a short material note before you start.

**Tools and weapons (held props, `PawProps` and the view model)**
- Wrench, Pump Gun, pick/dig tool, Grapple Gloves, Paper Airplane, Magnet, Shield,
  Jetpack, Bubble Shoes, Pantograph, Chisel, Paint: each a real desk object at rat scale
  (e.g. the Pump Gun as a squeeze glue bottle with a straw barrel, the Magnet as a horseshoe
  magnet with red tape, the Jetpack as two marker caps on a card harness).
- Every prop gets a 3-beat swing/use animation (anticipation, snap, settle) if it lacks one.

**Mobs (`menagerie_view.gd`, the roster)**
- Keep each mob's identity (binder clip, ink scorpion, staple-remover tiger, stamp rhino,
  shredder beast, Iron Tom, hounds, etc.) and rebuild it from the materials its object is
  really made of: steel and black plastic for staplers and clips, rubber for stamps, card
  for housings, brass for wind-up keys. Eyes stay as the existing emissive glow, no lights.
- Silhouettes must read at 20 blocks on the Potato preset.

## Structure rules (copy the printer's)
1. **One model, one data list.** Each object is a `*_model.gd` (like `PrinterModel`) of
   boxes/shapes with roles, used by every place that draws it (world, held prop, Workshop
   icon render, warm-up). Never duplicate shapes in two files.
2. **Static parts merged**: blocks go through `ChunkMesher`; free objects use one merged
   `ArrayMesh` per model, not a node per box. Shared static materials, built once.
3. **Only moving or glowing parts are nodes**, in the item's view script.
4. **No dynamic lights, no `Area3D`**, emissive only. Nothing pulses faster than 1 Hz.
5. **Potato preset**: fewer small details beyond ~20 blocks (drop the tiny parts or use a
   simpler box set); no new per-frame allocations.
6. Server authority untouched: views only read `Match` state.
7. Update the Workshop/HUD icons (`tools/make_icons*`) so icons match the new models.

## Work order
1. Inventory: list every gizmo, tool, weapon and mob with its current file, current look
   and the planned real object and materials. Save it as `docs/PRINTER_STYLE_PASS.md` and
   show it to me **before** building anything.
2. Build in batches (gizmos, then held tools and weapons, then mobs), one commit per batch.
3. After each batch: render before/after shots with the dev rigs (`tests/dev/style_shot.gd`,
   `rube_shot.gd`, the Showroom map) at Papercraft and Potato, and compare them against the
   printer for consistency.
4. Add the new materials to the shader warm-up (`_warm_shaders`) so nothing hitches mid-match.

## Verify
- `tools/check.sh --fast` passes after every batch (do not run the 19-minute full gate).
- Targeted tests for anything whose view code changed (`BW_TEST=<name>`).
- Draw calls and frame time in the Menagerie night and 16-bot benchmark stay at or below
  today's numbers (`docs/PERF_AUDIT.md` has the baseline).
- Update `docs/STYLE_GUIDE.md` (material table and per-object notes), `docs/ART_SPEC.md`,
  `docs/DEV_GUIDE.md` and `CHANGELOG.md` in the same commits.
- Reply with the before/after contact sheets and anything you decided to leave as it was.
