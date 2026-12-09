# 01 — Controls & Input Specification (Programmer Reference)

Reference mockup: `images/08_controller_layout_diagram.jpg` and `images/02_hud_controller.jpg`.

## 1. Core Input UX Principles

1. **Match universal muscle memory:**
   - **Auto-Sprint ON by default** (toggleable in Settings): holding forward sprints automatically whenever stamina is available and the rat is not carrying cheese.
   - **`Shift` (KBM) / `B` (Controller)** is cleanly dedicated to **Dash**.
   - **`Ctrl` (KBM) / Hold `B` (Controller)** is cleanly dedicated to **Down / Dive / Gentle Place**—never holding `Ctrl` to sprint.
2. **Zero-setup live input detection:**
   - Remove the manual *"show controller buttons in prompts"* toggle as a prerequisite.
   - Listen in `_input(event)` for the most recent active device: any `InputEventJoypadButton` or `InputEventJoypadMotion` (above `0.25` deadzone) immediately switches `UIInputMode` to Controller (detecting Xbox / Steam Deck vs. PlayStation glyphs via `Input.get_joy_name(device)`). Any `InputEventKey` or `InputEventMouseButton` switches back to KBM.
   - Emit a global signal `input_glyph_mode_changed(mode)` so all HUD nodes swap icons on the fly.
3. **4 Smart Pockets eliminate slot-management friction:**
   - Replace the 9-slot bar + `+ pad` + `R` (Last Weapon) with **4 Pocket Cards**: `1` Tools, `2` Favorites ★, `3` Blocks, `4` Gizmos.
     - **Tools:** Bonk, Tinker Wrench, Pump Gun.
     - **Favorites ★:** mirrors every owned item the player has starred, from any pocket (never worn Gear).
     - **Blocks:** Dirt, Stone, Ice, Obsidian, Team Block, Team Gate, Painted Blocks, plus the block-editing tools: Chisel (carve), Pantograph (copy), Colour Brush (paint).
     - **Gizmos:** every Mobility item, Trap, Decoy, TNT, Team Stash, Siege machine and Sentry.
   - Tapping the active pocket's number key again, or pressing `Q`/`E` (`D-Pad Left`/`Right`), flips through owned items inside that pocket.
   - Because Slot `1` is always Tools, `R` is no longer needed—freeing `D-Pad Down` on controller for **Class Ability 2**.
   - **One category list:** each item's home pocket (or Gear) is also its Workshop and Pack category (`PlayerController.shop_category`). Nothing else defines categories.
5. **Favorites ★ (Pocket 2):**
   - In the Pack and the Workshop, toggle a star on an item: click the star in the card's corner or right-click the card (KBM), or press `Y` on the focused card (Controller). Starred items get a gold ★ and appear in Pocket 2 as well as in their home pocket.
   - Starred item IDs are saved per class in `user://career.cfg` (section `favorites`).
   - Each class starts with default stars, so Pocket 2 is never empty for a new player: Digger (Dynamite, Ladder, Chisel), Scout (Spring, Trap, Bonk), Builder (Team Block, Team Gate, Spring), Saboteur (Mobile TNT, Dynamite, Trap), Chisel Maestro (Chisel, Pantograph, Colour Brush).
   - If Pocket 2 is still empty, the first Gizmo bought in a match is starred automatically (once per match).
4. **Crosshair-gated `X` priority on Controller:**
   - `X` handles both **Use Gear** and **Enter/Leave Machine or Cannon**.
   - **Rule:** A machine or cannon ONLY claims `X` when the player's crosshair raycast directly hits that machine within interact reach (`4.5` blocks). Standing beside a friendly bulldozer while looking away MUST trigger **Gear** (e.g., Rat Knight Shield / Jetpack).

---

## 2. Complete Default Action Map

| Category | Action | Godot `InputMap` Name | Keyboard & Mouse | Controller (Xbox / Steam Deck) | Notes / Behavior |
|---|---|---|---|---|---|
| **Movement** | Move / Auto-Sprint | `move_forward/back/left/right` | `W A S D` | `Left Stick` | Auto-sprints when stamina > 0 & empty paws (toggleable) |
| | Look / Aim | `look_*` | `Mouse` | `Right Stick` | |
| | Jump / Double Jump / Climb Up / Glide | `jump` | `Space` (hold: climb/glide) | `A` (hold: climb/glide) | Hold while falling with Paper Airplane to glide |
| | Dash | `dash` | `Shift` | `B` (tap) | Burst speed; weakened when carrying cheese |
| | Climb Down / Swim Down / Dive / Gentle Place | `down_mod` | `Ctrl` (hold) | `B` (hold) | Hold with `RMB`/`LT` to place gadget gently at feet |
| | Ground Slam | `jump` (3rd press) | `Space` after a double jump | `A` after a double jump | Fast drop; 1 dig hit underfoot + splash on machines within 2.5 blocks |
| | First / Third Person | `camera_toggle` | `V` | `R3` | |
| | Camera Distance | `camera_zoom` | `Alt + Mouse Wheel` | — | |
| | Respawn at Base | `respawn` | `Ctrl + K` | Pause Menu | |
| **Hands** | Primary (Dig / Bonk / Fire / Carve / Paint) | `hand_primary` | `LMB` | `RT` | Contextual to equipped pocket item |
| | Secondary (Place / Throw / Grab / Add / Sample) | `hand_secondary` | `RMB` | `LT` | Hold with Grapple Gloves to charge throw |
| | Tool Settings (Paint Colours / Blueprint Flip) | `tool_settings` | `C` | `Y` (tap, only when paint/blueprint tool in hand) | Never conflicts with Ping when non-paint tool is out |
| **4 Smart Pockets** | Select Pocket 1–4 | `pocket_1` .. `pocket_4` | `1` `2` `3` `4` | — | Tapping already-selected pocket cycles to next item inside it |
| | Next / Prev Pocket | `pocket_next` / `pocket_prev` | `Mouse Wheel` | `RB` / `LB` | Wraps 4 <-> 1 (at most 2 clicks to reach any pocket) |
| | Flip Item Inside Active Pocket | `pocket_flip_prev` / `pocket_flip_next` | `Q` / `E` | `D-Pad Left` / `D-Pad Right` | Cycles owned items in that pocket's category (Pocket 2: the starred items) |
| | Star / Unstar for Favorites ★ | *(UI)* | Click the card's star, or `RMB` on the card | `Y` (in Pack / Workshop) | Mirrors the item into Pocket 2; saved per class |
| **Abilities & Gear** | Class Ability 1 | `ability_1` | `T` | `D-Pad Up` | Fires without changing active hand |
| | Class Ability 2 | `ability_2` | `X` | `D-Pad Down` | Fires without changing active hand |
| | Use / Toggle Worn Gear | `gear_use` | `Tab` | `X` (when crosshair not on machine) | Jetpack burst, Shield raise, Bubble/Glider toggle, Grapple equip |
| **World & Cheese** | Interact / Pilot Machine / Hop in Cannon / Vote Night | `interact` | `F` | `X` (when crosshair aimed at machine) | In Menagerie day with no machine & no gear: vote night |
| | Drop / Toss / Relay Pass Cheese | `cheese_pass` | `G` | `L3` (hold `0.30 s`) | Looking at teammate within 16 blocks triggers curved **Relay Pass** (+1.5 s speed boost on catch) |
| **Comms & Emotes** | Quick Squeak Ping (Contextual) | `comms_ping` | `Middle Mouse` or `Z` (tap) | `Y` (tap, when not holding paint/blueprint) | Auto-picks Cheese / Enemy / Trap / Vault / Escort / Go Here |
| | Squeak Ping Radial Wheel | `comms_ping` | `Middle Mouse` or `Z` (hold) | `Y` (hold) + `Left Stick` | 6 slices: Escort, Build Here, Raiding, Defend, Stash, Squeak! |
| | In-Match Emote Wheel | `emote_wheel` | `H` (hold; tap repeats last) | Hold `Y` -> tap `RB` to flip wheel + `Left Stick` | Shared radial wheel on controller; move/jump/bonk cancels instantly |
| | Results Screen Emotes | *(UI state)* | `W` `A` `D` `S` `Space` | `Left Stick` + `Y` (flip) | Cheer, Dance, Taunt, Flop, Flip |
| **Menus** | Workshop (Shop / Team Stash / Class) | `workshop_open` | `B` | `View` | Opens at base (or anywhere for Builder) |
| | Advanced Pack / Pocket Manager | `pack_open` | `I` | Inside Workshop (`Manage Pockets`) | Optional for power users; never required for new players |
| | Pause / Settings / Controls | `pause` | `Esc` | `Start` | |
| | Free Build Fly / Save / Load | `fb_fly` / `fb_save` / `fb_load` | `N` / `F5` / `F9` | — | Free Build mode only |

---

## 3. Tap vs. Hold Timing & Edge-Case Rules

Store all input timing constants in `scripts/core/config.gd`:

```gdscript
const INPUT_TAP_MAX_S := 0.22        # Release before this = Tap (Quick Ping / Quick Emote)
const INPUT_WHEEL_HOLD_S := 0.24     # Hold past this = Open Radial Wheel
const INPUT_CHEESE_HOLD_S := 0.30    # L3 hold duration to Drop / Relay Pass cheese
const RADIAL_DEADZONE := 0.35        # Stick/mouse distance from center to select a wheel slice
const PING_MAX_BURST := 3            # Max pings in window before cooldown
const PING_WINDOW_S := 5.0           # Burst tracking window
const PING_COOLDOWN_S := 3.0         # Anti-spam lockout (plays hoarse cough-squeak)
```

### Critical Edge Cases to Handle
- **Radial Wheel Aiming:** While the Ping/Emote radial wheel is open on KBM, temporarily unlock/capture mouse delta for slice selection without spinning the 3D camera. On Controller, read **Left Stick** (or Right Stick if the player isn't moving—Left Stick is preferred because the right thumb is holding `Y`) and confirm selection on `Y` release.
- **Emote Cancel Safety:** Any directional input > `0.2`, `jump`, `dash`, `hand_primary`, or `hand_secondary` cancels an active in-match emote on the very next physics tick (zero animation lock). If hit by an enemy bonk while emoting, multiply knockback impulse by `1.25` and spawn an extra confetti burst.
- **Grapple Gloves Break-Free:** Preserve `3` taps of `jump` within `1.0 s` while carried; display a clean center-screen prompt (`Tap [Space / A] x3 to break free!`) with 3 pip dots that light up on each tap.
