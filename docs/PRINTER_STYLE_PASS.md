# Printer-grade model pass: inventory and plan

Branch `feat/printer-style-pass` (from `a2-sauce`). Step 1 of the work order in
`docs/prompts/printer_style_pass.md`: what exists, where it is drawn, and the plan. **Nothing
is built yet.** Look-only: no rule, size, hitbox or collision changes.

## What I found

1. **Most gizmos are already craft objects.** The earlier style pass (`STYLE_GUIDE.md`) gave
   them real materials, and `GizmoModels` (`scripts/world/gizmo_models.gd`) already works the
   printer's way: one `[min, max, colour, code]` box list per block, shared by the chunk mesher,
   the held prop (`PawProps._model`) and the warm-up. Springs, angle and wall springs, TNT,
   highway, traps, squeaker, flypaper, stash, nest, fan, grabber, sticky hand and catapult all
   use it.
2. **The structural gap.** Several items are drawn twice, once in the world and once in the
   paw, by separate hand-written code that can drift apart. These are the ladder, conveyor,
   gate, team block, pitfall, Mobile TNT, impulse grenade, cannon, crane, bulldozer and the three
   sentries. Their world shape lives in `chunk_mesher.gd` or `contraption_view.gd` /
   `menagerie_view.gd`, and the paw shape in `paw_props.gd`.
3. **The visual gap.** Seven pieces of gear have **no model at all**: Jetpack, Bubble Shoes,
   Magnet, Mushroom Bag, Grapple Gloves, Shield and Paper Airplane (until it opens). They show
   as a generic "kraft box with a stripe" (`PawProps._gadget`) and nothing on the rat.
4. **Mobs** are built node by node in `MenagerieView._build` and then merged into one mesh per
   mob (`_merge_boxes`), so the draw-call cost is already low. Their shapes are inline code,
   not data.
5. **The printer itself** is the reference and stays as it is.

Status key. ✅ matches the bar (only tidying). 🔶 the look is right but the shapes are
duplicated (move them to a model data list). 🔴 needs a real model.

## Gizmos

| Item (`ClassDefs` id) | Drawn in now | Current look | Status | Plan: real object and materials |
|---|---|---|---|---|
| Spring `spring` | GizmoModels | brass coil, balsa base, tape corners, kraft pad, red ring | ✅ | Keep. Add a 3-beat squash on launch if the view lacks one. |
| Angle Spring `aspring` | GizmoModels | two coils, stepped kraft ramp, red arrow | ✅ | Keep. |
| Wall Spring `wallspring` | GizmoModels | balsa block, coil and rubber bumper per side | ✅ | Keep. |
| Desk Fan `fan` | GizmoModels + RubeView blades | card foot, brass neck, mint drum, wire cage | ✅ | Keep; check that the blade spin eases in and out. |
| Scissor Grabber `grabber` | GizmoModels + RubeView arm | taped box, balsa post, popsicle arm | ✅ | Add brass-fastener pivots on the arm. |
| Sticky Hand `stickyhand` | GizmoModels + RubeView hand | tape-dispenser spool | ✅ | Make the hand translucent pink rubber if it is opaque. |
| Binder-Clip Catapult `catapult` | GizmoModels + RubeView handles | plinth with a black binder clip | ✅ | Keep (the prompt says keep). |
| Reinforcing Tape `tape` | PawProps + TapeView | tape roll / strips | ✅ | Keep. |
| Highway `highway` | GizmoModels | popsicle planks, tape strips | 🔶 | Becomes a **ruler**: wood strip with inked tick marks and lane dashes. |
| Conveyor `conveyor` | ChunkMesher inline + PawProps | kraft belt, balsa rollers, ink chevrons | 🔶 | Move to GizmoModels. **Rubber-band belt** (muted red) over **pencil rollers** (yellow with pink eraser ends), card side rails. The thin conveyor uses the same list, squashed. |
| Ladder `ladder` | ChunkMesher inline + PawProps | craft-stick rails, twine lashings | 🔶 | Move to GizmoModels. Popsicle rails, **matchstick rungs** (red tips), tape at the joints. |
| Mouse Trap `trap` | GizmoModels | balsa trap, paperclip bar, cheese crumb | ✅ | Keep. |
| Sticky Trap `sticky` | GizmoModels | flypaper, glue blob | ✅ | Put the glue in a **bottle-cap rim**. |
| Pitfall `pitfall` | ChunkMesher (turf look) + PawProps lid | hidden turf, team pip | 🔶 | The world look stays hidden; it is a trap. The paw prop becomes a **matchbox drawer** trapdoor, a shape shared with the reveal. |
| Squeaker Pad `squeaker` | GizmoModels | yellow rubber dome, card base | ✅ | Add a **felt** pad under the dome. |
| TNT `tnt` | GizmoModels | red sticks, twine, card alarm clock, fuse | ✅ | Keep. |
| Mobile TNT `dynamite` | ContraptionView sticks + PawProps | paper stick, label, fuse | 🔶 | One `StickModel` data list (rolled red paper, twine band, paper wick) for the thrown stick and the paw. |
| Impulse Grenade `impulse` | ContraptionView + PawProps | blue paper ball, ring pull | 🔴 | A **blue rubber bouncy ball** with a split **paperclip** pull ring and a tape band. One shared list. |
| White-Out `whiteout` | PaperweightView/thrown + PawProps | white tube | 🔶 | A **correction-fluid bottle**: white body, black screw cap, brush stem. Shared list. |
| Paperweight `paperweight` | PaperweightView | glass dome, cheese, twine | ✅ | Keep. |
| Team Block `teamblock` | ChunkMesher | taped card cube | ✅ | Keep. |
| Team Gate `gate` | ChunkMesher | taped band in team colour | ✅ | Keep; the paw prop gets the same tape band. |
| Team Stash `stash` | GizmoModels | crate, team tape, brass corners | ✅ | Keep. |
| Cheese Decoy `decoy` | PawProps | cheese wedge | ✅ | Keep (it is meant to look like cheese). |
| Wind-up Decoy `windup` | match view + PawProps | grey toy rat on wheels with a key | 🔶 | **Tin toy mouse**: pressed-tin body, brass key, bottle-cap wheels. One list. |
| Teleporter `teleporter` | PrinterModel + TeleporterView | the reference | ✅ | Untouched. |
| Clothesline `zipline` | ZiplineView + PawProps | twine, clothespins, pushpins | ✅ | Keep. |
| Scrap Cannon `cannon` | ContraptionView + PawProps | dark barrel on card wheels | 🔴 | **Cardboard tube** barrel with tape rings on a **matchbox carriage** with **bottle-cap wheels**. One `CannonModel` list. |
| Wrecking Crane `crane` | ContraptionView + PawProps | yellow mast and jib, ball on thread | 🔴 | **Popsicle-stick lattice** mast and jib, twine cable, a **steel ball bearing** or marble, a card counterweight. |
| Bulldozer `dozer` | ContraptionView + PawProps | yellow box cab, tracks, blade | 🔴 | **Matchbox** body, **rubber-band tracks** over bottle caps, a **folded tin** blade. |
| Scrap Sentry `scrap_sentry` | MenagerieView `_sentry_model` + PawProps | turret on a post | 🔴 | **Tape-dispenser turret** (weighted base, roll and steel teeth) on a card post. |
| Glue Sentry `glue_sentry` | same | turret | 🔴 | **Glue-bottle turret**: orange nozzle, white body. |
| Stapler Sentry `stapler_sentry` | same | stapler | 🔶 | Keep the stapler; move it to one shared list. |
| Vault Alarm Bell | BellView | brass hotel bell | ✅ | Keep. |
| Ice `ice` | block texture | ice block | ✅ | It is terrain, so it is left out of this pass. |

## Tools and weapons (held: `PawProps`, `ToolModels`, `ViewModel`)

| Item | Now | Status | Plan |
|---|---|---|---|
| Pump Gun | ToolModels: kraft tube, straw barrel, bottle-cap muzzle, soda tank | ✅ | Keep. Check the 3-beat recoil. |
| Wrench | ToolModels: popsicle handle, tape, tin jaw | ✅ | Keep. |
| Bonk mallet | PawProps: rolled card handle, kraft box head | ✅ | Add a **pink eraser** face, the part that bonks. |
| Chisel | PawProps: red handle, steel blade | ✅ | Wrap the handle in tape. |
| Paintbrush | PawProps | ✅ | Keep. |
| Pantograph | PawProps: kraft strips, brass brads | ✅ | Keep. |
| Block cube | PawProps: folded paper cube | ✅ | Keep. |
| **Jetpack** (gear) | generic box, nothing on the rat | 🔴 | **Two marker caps** on a **card harness** strapped with tape. Worn on the back, and the same list held in the paw. |
| **Bubble Shoes** | generic box | 🔴 | **Bottle-cap soles** with a tiny soap-bubble wand. Worn on the feet. |
| **Magnet** | generic box | 🔴 | **Red horseshoe magnet** with steel tips and a tape grip. |
| **Mushroom Bag** | generic box | 🔴 | A **paper lunch bag** folded at the top, a mushroom peeking out. |
| **Grapple Gloves** | generic box | 🔴 | **Rubber dish gloves** (yellow), cuffs taped. |
| **Shield** | generic box (raised shield drawn?) | 🔴 | **Bottle-cap or jar-lid** shield with tape handles. |
| **Paper Airplane** | drawn only when open (RatSprite) | 🔶 | The same folded-paper airplane folded small in the paw. One list. |

Every gear item gets the 3-beat use animation (anticipation, snap, settle) in the paw.

## Mobs (`MenagerieView._build`)

| Mob | Now | Status | Plan |
|---|---|---|---|
| Hound | box-built machine, glowing eyes, wind key | 🔶 | **Tin toy dog**: pressed tin, rivets, brass key. |
| Pouncer | box-built | 🔶 | **Spring-loaded clothespin** body on paperclip legs. |
| Cheese Fox | box-built | 🔶 | **Card fox** with a felt tail and a tin snout. |
| Clamper | binder clip | ✅ | Keep (already a binder clip); tidy the steel handles. |
| Inkling | ink scorpion | ✅ | Glossy **ink-bottle** body; the stinger is a **fountain-pen nib**. |
| Staplejaw | staple-remover tiger | ✅ | Keep; steel jaws, black plastic. |
| Rhino | stamp rhino | ✅ | **Rubber stamp**: wooden handle, red rubber pad. |
| Clockwork Rat | box-built, wind key | 🔶 | **Tin clockwork mouse** (matches the Wind-up Decoy family). |
| Iron Tom (boss) | box-built | 🔶 | A **tin cat**: riveted pressed-steel plates and a big brass key. |
| Shredder | shredder beast | ✅ | Keep; black plastic hopper, steel teeth. |

Mob shapes move from inline `_build` code to one data list per mob (`MobModels`), still merged
into one mesh per mob as they are now. Eyes keep the current emissive glow, with no lights.

## Structure plan

- **New data files, printer-style (pure data, safe on threads):**
  - `GizmoModels`, extended with the conveyor, ladder, cannon, crane, dozer and sentries.
  - `ItemModels` for the free objects: Mobile TNT stick, grenade, White-Out bottle, wind-up and
    every piece of gear.
  - `MobModels`.
- **One merged ArrayMesh per model, built once and cached.** The paw, the world, the Workshop
  icon render and the warm-up all read the same list. `PawProps` becomes a thin "shrink this
  model into the paw" helper.
- **Gear worn on the rat:** one small merged mesh per gear, attached to the rat (third person)
  and to the view model (first person). There are about 30 rats at most, so at worst 30 extra
  draws. On Potato it is hidden beyond 20 blocks.
- **Only animated parts are nodes:** fan blades, cannon barrel recoil, crane ball, magnet
  pulse (under 1 Hz), jetpack puff.
- **Icons:** re-render the changed items' Workshop icons from the new models.
- **Warm-up:** the new materials are added to `_warm_shaders`.

## Batches (one commit each, the fast check after each, before/after sheets)

1. **Gizmos:**
   - Move the 🔶 items into GizmoModels/ItemModels and build the 🔴 ones: grenade, cannon,
     crane, dozer, sentries.
   - Restyle the highway, conveyor and ladder.
2. **Tools and gear:** the seven gear models, worn and held, plus the small tool touch-ups.
3. **Mobs:** MobModels and the 🔶 mob rebuilds.

## Left as is (on purpose)

- The printer, Moon Cheese, loose cheese and terrain blocks (ice, dirt and so on).
- The pitfall's world look: it must stay hidden.
- The photorealism branch: this pass is for the papercraft look only.

## Progress (2026-12-13)

- Gear in the left paw: done, in the improvised DIY look the user asked for ("office supplies
  and art supplies improvised diy stuff").
- Gizmos: cannon, crane, dozer (`MachineModels`, shared world + paw), grenade, Mobile TNT
  stick, Scrap and Glue sentries: done in the same look.
- Held grabber, sticky hand and pitfall props: done. Icons for every rebuilt gizmo and gear
  item: done.
- Not done yet: moving the conveyor, ladder, white-out and wind-up shapes into shared lists
  (they already look right; this is only to stop the two copies drifting); the world-side
  touch-ups (glue trap rim, squeaker felt pad). Mobs: on hold.

## Decisions (2026-12-13)

1. Gear shows **only in the paw**, not worn on the rat.
2. The highway stays **popsicle planks**.
3. **Mobs are on hold**: batch 3 is not done in this pass.
