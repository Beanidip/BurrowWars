# 02 — HUD, UI & UX Implementation Guide

Reference mockups: `images/01_hud_kbm.jpg`, `images/02_hud_controller.jpg`, `images/03_workshop_shop.jpg`, `images/04_ui_component_spec_sheet.jpg`, `images/05_results_screen.jpg`, `images/06_squeak_ping_wheel.jpg`, `images/07_customize_rat.jpg`.

---

> **Superseded in part (Paper & Office-Supply theme, branch `feat/paper-office-ui-theme`).** The
> stamina arc and the action pill no longer sit at the crosshair: the centre holds only a white
> crosshair, and a cream **context & trigger strip** plus a horizontal **stamina bar** (orange,
> pink on a mushroom boost) sit bottom centre above the pocket cards. The bottom is three floating
> clusters (a taped kraft ID card with a paperclipped scrap chit; the pocket cards; two cardboard
> coaster badges), not a full-width bar. Colours, fonts and panels come from
> `res://assets/ui/paper_office_theme.tres` and `UiKit` (`scripts/ui/ui_kit.gd`).

## 1. Visual Hierarchy: 3 Clean HUD Zones

Eliminate duplicate information (the score was previously shown twice, stamina sat far from the crosshair, and static key reminders cluttered the bottom right). Anchor all match UI into three disciplined zones:

### Zone A — Top Center (Match State Only)
- **Single Scoreboard Ribbon:** `BLUE [score]` | `FIRST TO [goal]` (or Day/Night + countdown in Menagerie) | `RED [score]`.
- **Event Toasts (just below ribbon):** Auto-fading cut-paper banners for critical events only (*"VAULT RAIDED!"*, *"METEOR IN 3s!"*, *"CHEESE STOLEN!"*). Keep routine messages ("Grapple Gloves put away") out of the toast feed—the Gear badge state already communicates that.
- **3D Base Marker:** Floating blue/red house icon with distance (`42m`). When carrying cheese, pulse the marker gold and clamp a directional arrow to the viewport edge if the base is behind the camera.

### Zone B — Center Screen (Eyes-On-Action, Dynamic & Fade-Out)
- **Crosshair Stamina Arc:** Thin curved `TextureProgressBar` hugging the right side of the crosshair (`images/04_ui_component_spec_sheet.jpg`).
  - **Idle (100%):** Fade `modulate.a` to `0.0` over `0.4 s`.
  - **Active (< 100%):** Fade in to `1.0` in vibrant **orange**.
  - **Mushroom Boost:** Shift to **pink** with tiny mushroom accents.
- **Contextual Action Pill:** Positioned cleanly below the crosshair. Shows exact right-hand or world action (`[RMB / LT] Place Spring`, `[F / X] Hop in Barrel!`, `[Space / A] Hold to Glide`).
- **Brief Hand-Verb Swap Hint:** When switching to a special tool (Chisel, Pantograph, Colour Brush, Grapple Gloves), show `[LMB] / [RMB]` verbs below the crosshair for `1.5 s`, then fade out.

### Zone C — Bottom Center (Your Rat Only)
Three balanced clusters with generous margins (safe for both 16:9 and Steam Deck 16:10):
1. **Left — Rat Status:** Circular paper-cutout rat portrait (shows team bandana + equipped hat), large glowing **Carried Cheese Pips** (1–3 golden wedges), and **Scrap Counter**.
2. **Center — 4 Smart Pocket Cards:**
   - `1` **Tools** | `2` **Favorites ★** | `3` **Blocks** | `4` **Gizmos**
     - *Tools:* Bonk, Tinker Wrench, Pump Gun. *Blocks:* every placeable block plus Chisel, Pantograph and Colour Brush. *Gizmos:* Mobility, Traps, Decoys, TNT, Team Stash, Siege machines, Sentries.
     - *Favorites ★:* mirrors the owned items the player starred, from any pocket (never Gear). The pocket has a gold star badge in its corner, and so does any starred item's card on the HUD, in the Pack and in the Workshop. When empty it reads "No favorites yet - star things in the Pack (I)".
   - **Visual States (`images/04_ui_component_spec_sheet.jpg`):**
     - *Default:* Kraft-paper card, crisp icon, bottom-right stack count.
     - *Selected + Stacked:* Bright gold border (`scale = 1.08`), layered cardboard card edges peeking behind it, and `< Q` / `E >` (or D-pad Left/Right) flip tabs attached directly to the card's left and right sides. Hide the flip tabs if the pocket only has 1 item.
     - *Empty:* Soft dashed outline with subtle category icon.
   - **Auto-Equip Rule:** Buying or picking up an item immediately adds it to its matching pocket. If that pocket was empty, it becomes the active item in that pocket automatically. A starred item also shows in Favorites; if Favorites is empty, the first Gizmo bought in a match is starred for you.
3. **Right — 2 Circular Cooldown Badges:**
   - **Class Ability 1 (`T` / `D-Pad Up`)** and **Worn Gear (`Tab` / `X`)**.
   - Use radial clock-wipe `TextureProgressBar` + bold seconds (`3.2s`) on cooldown, and a soft gold glow when active (Shield raised, Glider open, Bubble Shoes on). Never use tiny text states like *"ready"*.

---

## 2. Streamlined 3-Tab Workshop (`images/03_workshop_shop.jpg`)

Mid-match shopping must take under 3 seconds.
- **3 Tabs Only in Matches:** `SHOP`, `TEAM STASH`, `CLASS`.
  - Remove `COLOURS` from the Workshop (it already opens via `C` / `Y` when holding paint tools).
  - Tuck `PACK` into a subtle *"Manage Pockets"* button for advanced players who want to reorder pocket flip order or star items.
- **One set of categories (Pack and Workshop):** `All`, `Tools`, `Blocks`, `Gizmos`, plus `Gear` in the Workshop. Each item's category is its HUD pocket (or Gear), from the same mapping the HUD uses. A Workshop chip with nothing for sale is hidden, so `Tools` disappears in modes that sell no tools.
- **Star toggle:** every Workshop card and Pack tile (except Gear) has a star in its top-right corner. Click it or right-click the card (`Y` on a controller) to star or unstar the item for Favorites.
- **Destination badge:** beside the Buy button, a gold-bordered badge says where the item will go: `-> [4] Gizmos`, `-> [3] Blocks`, `-> [Tab] Gear`.
- **Class-Tailored "Recommended" Strip:** Pin 3 starter items at the top of `SHOP` based on the player's current class:
  - *Scout:* Spring, Jetpack, Mouse Trap
  - *Digger:* Ladder, Mobile TNT, Bubble Shoes
  - *Builder:* Highway, Conveyor, Teleporter
  - *Saboteur:* Mobile TNT, Wind-up Decoy, Impulse Grenade
- **Visual Card Grid (4x2):** Each card shows **Icon + Name + Scrap Cost** only. Selecting a card populates a compact single-line footer with a 1-sentence plain-English description and one chunky green `BUY — [X] SCRAP` button.
- **Team Stash 1-Click Actions:** Add **"Deposit Half"** and **"Deposit All Materials"** buttons alongside per-resource sliders so sharing with teammates is instant.

---

## 3. Squeak Ping System & Bot Hooks (`images/06_squeak_ping_wheel.jpg`)

### Contextual Single-Tap Priority (Raycast from Camera Center, range 64 blocks)
1. Enemy Rat in line of sight -> **Enemy Spotted!** (red tag tracks target for `2.0 s` while visible)
2. Enemy Trap / TNT / Decoy -> **Trap! Watch out!** (warning triangle)
3. Golden Cheese / Obsidian Vault -> **Cheese here!** (gold cheese pin)
4. Friendly Base while raided -> **Defend the vault!** (pulsing shield pin)
5. Empty ground while carrying cheese -> **Need escort!** (attached above carrier for `5.0 s`)
6. Empty ground with empty paws -> **Dig / Go here!** (team-colored flag pin)

### 6-Slice Radial Wheel
Slices (clockwise from top): **Build Here** (gold highlight), **Raiding**, **Stash**, **Squeak!** (morale salute with random class-pitched squeak & music notes), **Defend**, **Escort**.
- Display a clean toggle pill beneath the wheel on controller: `[RB] Switch to Emotes | Left Stick to Pick`.
- **3D World Marker:** Cut-paper teardrop pin that pops up with a spring tween (`0.18 s`), stays `6.0 s`, and folds away. Limit to **1 active world pin per player** (placing a new one replaces your previous pin) so 4v4 screens never clutter.
- **Bot Hooks:**
  - *Escort* ping: nearest free friendly bot sets errand to `ESCORT_PLAYER` for `15.0 s`.
  - *Defend* ping: 1 friendly bot (if none defending) sets errand to `RETURN_TO_BASE`.

---

## 4. In-Match Emotes & Customize Rat (`images/07_customize_rat.jpg`)

### In-Match Emotes
- Reuse the 5 results-screen animations (`Cheer`, `Dance`, `Taunt`, `Flop / Play Dead`, `Flip`) in live matches and the Lobby Playground via the Emote Wheel (`H` on KBM; `Hold Y -> RB` on controller).
- **Play Dead (`Flop`):** Flattens rat with paper `X` eyes. Keep enemy nameplates obeying normal line-of-sight rules so it stays hilarious and fair.
- **Cheeky Taunt:** Use a floating pixelated censor bar over the raised paw + bleeped squeak for maximum comedy while staying safe for Steam/console ratings.
- **Carry Emotes:** Allow rats carried by Grapple Gloves to play `Cheer` or `Taunt` mid-air.

### Customize Rat & Paper Stocks
Add a **PAPER STOCKS** tab between `HATS` and `EMOTES` (`images/07_customize_rat.jpg`).
- **Shader Implementation:** Pass a `paper_pattern_tex` (tiled UV), `pattern_roughness`, and `pattern_metallic` uniform into your rat papercraft shader. Keep high-saturation Blue/Red team color locked to the bandana, vest, ears, and rim outline so team readability is never compromised.
- **Wind-up Decoys:** Inherit both the owner's `hat_id` and `paper_stock_id`.
- **Unlock Spread (bridging the Hat gaps):**
  - *Corrugated Cardboard* (5 matches) | *Notebook Ruled* (40 cheese) | *Blueprint Grid* (500 blocks/gadgets placed) | *Newspaper Print* (100 scrap) | *Polka-Dot Wrapping* (50 bonks) | *Greaseproof Cheese Paper* (180 cheese) | *Duct Tape Patchwork* (50 Menagerie machines) | *Origami Gold Foil* (500 cheese + 500 scrap).

---

## 5. Results Screen & Silly Paper Ribbons (`images/05_results_screen.jpg`)

Keep your existing MVP formula and gold-highlighted top tallies, and add **1 unique Silly Paper Ribbon** pinned to the bottom corner of each rat's card.

### Server-Side Priority Evaluator
Track lightweight per-match counters per player, then iterate this table in order at match end, assigning each award to the highest qualifying player who does not yet have a ribbon:

| Priority | Ribbon Title | Color | Counter Tracked | Min Threshold |
|---|---|---|---|---|
| 1 | **PANCAKE** | Orange | Times squished by Cat Attack | `2` |
| 2 | **MASTER BAITER** | Yellow | Enemies tricked by your Cheese or Wind-up Decoys | `2` |
| 3 | **CANNON FODDER** | Red | Times fired from a teammate's cannon | `2` |
| 4 | **AIR MAIL** | Sky Blue | Successful Relay Passes thrown or caught | `3` |
| 5 | **FREQUENT FLYER** | Gold | Total seconds airborne (springs, cannons, glider, jetpack) | `25.0 s` |
| 6 | **OSHA VIOLATOR** | Purple | Self-bonks + lava dips + teammates shoved by Impulse Grenades | `3` |
| 7 | **ROAD CREW** | Teal | Highways, conveyors, and springs placed | `10` |
| 8 | **SHOW-OFF** | Pink | Seconds emoting (or bonked mid-emote) | `8.0 s` |
| 9 | **BUTTERPAWS** | Amber | Total cheese dropped | `4` |
| 10 | **TUNNEL VISION** | Kraft | Blocks dug with `0` cheese banked | `60` |

---

## 6. Zero-Instruction Onboarding (Just-in-Time Hints)

Store a tiny `hints_seen: Dictionary` in `user://career.cfg`. Show a contextual micro-prompt only when the exact situation happens, and **retire it permanently after 2 successful uses**:
- **First time picking up cheese:** Pulse Base Marker gold + show `[G / Hold L3] Pass to a teammate` when looking near an ally.
- **First time in base with >= 6 scrap:** Show gentle `[B / View] Open Workshop` prompt above the bottom bar.
- **First time equipping Gear:** Flash a `3.0 s` callout over the Gear badge (`[Tab / X] Use Gear`).
- **First time falling with Paper Airplane:** Show `Hold [Space / A] to glide` beside the crosshair.
- **First time aiming at a manned friendly cannon:** Crosshair pill reads `[F / X] Hop in barrel!`.

---

## 7. Godot Scene Tree & Asset Scaling Notes

- **Base Canvas Resolution:** Design UI at `1920x1080` with `stretch/mode = canvas_items` and `stretch/aspect = expand` so 16:10 (Steam Deck `1280x800`) and ultrawide keep crisp margins.
- **9-Slice Papercraft Panels:** Export 3 reusable `StyleBoxTexture` assets (Kraft Card, Cream Paper Panel, Gold Selected Frame) with 24px 9-slice margins so every button, tab, and card shares identical cut-paper edges and subtle drop shadows.
- **Recommended HUD Scene Tree:**
  - `HudRoot (CanvasLayer)`
    - `TopScoreboard (MarginContainer -> HBoxContainer)`
    - `ToastBanner (Control, top-center below scoreboard)`
    - `CenterReticle (Control, center-anchored)`
      - `Crosshair (TextureRect)`
      - `StaminaArc (TextureProgressBar, radial/curved)`
      - `ActionPill (PanelContainer)`
    - `RadialWheel (Control, center-anchored, hidden by default)`
    - `BottomBar (MarginContainer, bottom-wide)`
      - `RatStatusCluster (Portrait + CheesePips + Scrap)`
      - `PocketBar (HBoxContainer -> 4x PocketCard)`
      - `BadgeCluster (AbilityBadge + GearBadge)`
