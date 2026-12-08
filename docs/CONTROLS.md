# Burrow Wars - the screen and the controls

This guide walks through what you see on screen, what each part means and how to use it, then
lists every control. Everything is the default layout. Every key and controller button can be
rebound in **Esc > Controls**; the game's prompts always show your current bindings. Controller
names are Xbox ones (the Steam Deck uses the same labels; a PlayStation pad shows its own symbols).

The screenshots are taken from a real Cheese Race by `tests/dev/guide_shots.gd`, so they can be
re-shot whenever the interface changes.

## The match screen

![The match HUD with keyboard prompts](img/controls/01_hud.jpg)

**Top of the screen**

- **Mode banner** (top middle): the match mode, how to win and the live score (here, "bank 5
  cheese first - Blue 0 Red 0"). In Menagerie it shows the day or night and the time left.
- **Base marker**: the little house with a number floats over your base and shows how many
  blocks away it is. Follow it home when you're carrying cheese.
- **Messages** (top right): short tips and events ("Grapple Gloves put away", "cheese stolen!").
  They fade on their own.

**Middle of the screen**

- **Crosshair**: where both hands act.
- **Crosshair text** (just above the score bars): what the right hand would do where you're
  looking, or why it can't. "Need 1 dirt" means you have nothing left to place. "Throw power
  100%" means a throw is fully charged.

**Score strip**: your team's progress on the left, the enemy's on the right, and your
**stamina** in the orange bar between them. Jumps after the first, dashes and sprinting use
stamina; it refills when you stop. It glows pink while a mushroom boost is on.

**The bottom bar**, from left to right:

| Part | What it shows | How to use it |
|---|---|---|
| Portrait | Your class and team | Change class at your base: **Workshop > Class** |
| Scrap | Your scrap (46 here) | Spend it in the Workshop. Mine orange scrap blocks to earn it |
| **Gear** | The one piece of gear you wear, with its state: *ready*, a cooldown in seconds, *on* / *off*, *open* / *closed* / *gliding*... | Press **Tab** (X on a controller) to use it |
| **+ pad** | Four quick keys around a dot: **T** (top) your first class ability, **Q** (left) and **E** (right) the previous / next thing of the selected slot's kind, **R** (bottom) your last weapon | Press the key shown on the corner of each button |
| **Hotbar** | Nine slots in five labelled groups. The gold outline is the one in your hand. The number in each slot is how many you have left | **1-9**, the mouse wheel, or **LB / RB** |
| **Hand label** | What's in your hand ("DIRT IN HAND") and the two hand verbs ("LMB Dig", "RMB Place") | These change with the item; read them when you pick something new |
| **[I] Pack** (right) | Reminders for the Pack (I), the Workshop (B) and slot selection | |

The hotbar groups decide what can go in each slot:

| Slots | Group | Holds |
|---|---|---|
| 1-2 | Blocks | Dirt, stone, ice, team blocks... |
| 3-4 | Mobility | Ladders, springs, highways, conveyors |
| 5-6 | Traps & defense | Traps, TNT, gates, sentries |
| 7-8 | Weapons & tools | Bonk, Wrench, Pump Gun, Pantograph, Colour Brush, Chisel |
| 9 | Flex | Anything except gear |

A greyed slot with only its group name ("Defense" in slot 6) is empty. Fill it from the Pack.

### With a controller

![The same HUD with controller prompts](img/controls/02_hud_controller.jpg)

Turn on **Esc > Controller > show controller buttons in prompts** and every prompt shows
controller buttons instead of keys. Both work either way; the setting only changes what's shown. The + pad becomes the **D-pad** (Up, Left, Right, Down), the
gear slot shows **X**, the hands become **RT** (dig) and **LT** (place), the Workshop opens with
**View**, and **LB / RB** step through the whole bar.

## The Pack (I)

![The Pack](img/controls/03_pack.jpg)

The Pack lists everything you own, grouped as Class abilities, Weapons, Gear, Traps and gadgets,
and Blocks. Each entry shows its count, or *ready* for something with a cooldown. The small
number in an entry's corner is the hotbar slot it's on right now.

- **Point at an entry** and the right-hand panel says which slots it can go in.
- **Put it on the bar**: drag it onto a gold-outlined slot in the bar at the bottom, or press
  **1-9** while pointing at it. You can also click it and then click a slot.
- **On a controller**: highlight it and press **A** to open **Choose slot**. Move with **LB / RB**
  or the stick, **A** places it, **B** cancels.
- Back on the field, **Q / E** swap the selected slot's item for the previous / next one of its
  kind, so you rarely need to come back here.

The tabs along the top switch between the **Workshop**, **Pack**, **Stash**, **Class** and
**Colours** pages. **Esc** (or B on a controller) goes back; **Close** shuts the window.

## The Workshop (B)

![The Workshop](img/controls/04_workshop.jpg)

The Workshop opens at your base (a Builder can open it anywhere). Your scrap is top right.

1. Pick a category on the left (**All**, Defense, Mobility, Construction, Traps, Siege, Gear).
2. Pick an item in the list. *Owned* shows how many you already have.
3. The panel at the bottom explains the item, then lists its price, the bundle size, how many you
   own, your scrap before and after, and which slots it goes in.
4. Press **Buy**. A gadget goes into your Pack and onto the bar if a matching slot is free; gear
   is worn straight away, in the Gear slot.

Banked cheese raises scrap's value (the **Scrap value** multiplier shown in the pause menu).
The **Stash** tab is your team's shared store at base for scrap, dirt, stone, ice and obsidian.
Pick a resource and an amount, then **Put in stash** or **Take out**, so teammates can share.

## The hand in action

### Grapple Gloves: grabbing and throwing

![Grapple Gloves charging a throw](img/controls/05_gloves_throw.jpg)

Gear that you hold, like the Grapple Gloves, goes into your hand when you press **Tab**. The hand
label changes to "RAT GRAPPLE GLOVES IN HAND" with **RMB Grab / throw**, and the gear slot is
outlined gold while they're out.

1. Look at a teammate, a lit Mobile TNT stick, an Impulse Grenade or a Wind-up Decoy and press
   **right mouse** (LT) to lift it over your head. Loose cheese, scrap and stashes up to 5 blocks
   away are yanked into your arms instead.
2. **Hold** the button to charge. The crosshair text counts the power up ("Throw power 100%")
   and the dots stretch further.
3. **Let go** to throw. Dots in the world show the arc before you let go.
4. **Tab** again puts the gloves away.

If someone is carrying you, **press jump 3 times quickly** to break free.

### Cannons: firing a teammate

![A teammate in the cannon's barrel](img/controls/06_cannon_barrel.jpg)

Siege machines are run by one rat at the controls.

- **Take the controls**: look at your team's machine and press **F** (X). Aim with the mouse; fire
  with **left mouse** (RT).
- **Climb into the barrel**: while a teammate is at a cannon's controls, look at it and press
  **F**. The gunner sees "*name* is in the barrel - aim and fire to launch them!" and the aiming
  dots now show *your* flight. The next shot fires you, for free, carrying up to one cheese.
- **Climb out** before the shot with **F** or **Space** (X or A).

### Paper Airplane: gliding

![Gliding with the Paper Airplane](img/controls/07_glider.jpg)

The Paper Airplane has two states, and **Tab** (X) switches between them. The gear slot says which
one you're in:

- **open**: you hold the plane up over your head, and every fall becomes a glide. The slot reads
  *gliding* while you're in the air: you sink slowly and fly forward.
- **closed**: the plane is put away and a fall is an ordinary fall, so your double jump and ground
  pound work as usual.

It's bought closed. In the air, **steer by looking** left and right. Carrying cheese makes the glide steeper. Launch off a Super Spring, a cannon or a cliff for the
  longest flights.

## The pause menu (Esc)

![The pause menu](img/controls/08_pause.jpg)

**Esc** (Start) pauses. The tabs along the top:

- **Controls**: mouse sensitivity, camera distance, invert look, and every key (click a key,
  then press the new one).
- **Video**: window mode, V-Sync, frame rate limit, graphics quality (Potato to Papercraft),
  3D resolution and field of view.
- **Sound**: master, music and effects volume; **Next song** skips the track and **Test sound**
  plays a sample.
- **Controller**: controller prompts on / off, stick look speed, vibration, and every button
  (**Remap all buttons**, **Reset buttons to default**).
- **How to Play**: the rules of the current mode.

The **Scrap value** badge shows how much each scrap block is worth right now. At the bottom:
**Respawn at base**, **Resume**, **Export map**, **Quit to menu** and **Quit game**.

## Every control

### Moving

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Move | W A S D | Left stick |
| Look | Mouse | Right stick |
| Jump, double jump (costs stamina) | Space | A |
| Climb up a ladder, swim up | hold Space | hold A |
| Dash (stamina; weaker while carrying cheese) | Shift | B |
| Sprint | hold Ctrl | tap L3 (on until you stop or run out of stamina) |
| Climb down, swim down, fly down | hold Ctrl | hold B |
| Ground pound | land a full double jump flat on a block | same |
| First / third person | V | R3 |
| Camera distance | Alt + mouse wheel | - |
| Respawn at base | Ctrl + K | pause menu |

### The hands

Whatever is in your hand decides what the two hands do.

| In hand | Left mouse / RT | Right mouse / LT |
|---|---|---|
| A block | Dig / bonk | Place it |
| A gadget (trap, spring, machine, TNT...) | Dig / bonk | Place / throw it (hold Ctrl: set it down gently) |
| Chisel | Carve a microvoxel | Add one |
| Pantograph | Mark two corners to copy | Paste |
| Colour Brush | Paint the block | Pick up its colour |
| Grapple Gloves (after Tab) | Dig / bonk | Grab; hold to charge a throw, let go to throw |
| Tinker Wrench (Menagerie) | Whack a machine (else dig) | Repair / upgrade a sentry |
| Pump Gun (Menagerie) | Pump | Hook on / let go |
| An ability | First ability | Second ability |

**C** (Y on a controller) opens the tool's settings: paint colours, or turn / mirror / flip /
invert a blueprint.

### The bar, the + pad and gear

| Action | Keyboard | Controller |
|---|---|---|
| Pick a slot | 1-9 | - |
| Step through the bar (wraps 9 to 1) | Mouse wheel | LB / RB |
| Selected slot: previous thing of its kind from the Pack | Q | D-pad left |
| Selected slot: next thing of its kind | E | D-pad right |
| Weapon: your last Bonk / Wrench / Pump Gun | R | D-pad down |
| Class ability 1 | T | D-pad up |
| Class ability 2 | X | - (put it on the bar) |
| **Gear** | **Tab** | **X** (when you're not at or looking at a machine) |

| Gear | Tab / X does |
|---|---|
| Jetpack | A burst of lift (half as strong with cheese) |
| Rat Knight Shield | Raise it for 5 s |
| Bubble Shoes | On / off (on: stepping off an edge blows a bubble to stand on) |
| Mushroom Bag | Eat a mushroom |
| Rat Grapple Gloves | Take them in hand / put them away (see above) |
| Paper Airplane | Open it (every fall glides) / close it (an ordinary fall) |

### Cheese

| Action | Keyboard | Controller |
|---|---|---|
| Pick up cheese | walk over it | same |
| Drop / toss one cheese | G | hold L3 |
| Relay pass | G while looking at a teammate in front of you (up to 16 blocks) | hold L3 the same way |

A relay pass is a lob that bends toward your teammate; catching it pops and gives them a 1.5 s
speed boost. Raid the enemy vault by standing in their base for 3 seconds.

### Siege machines

| Action | Keyboard | Controller |
|---|---|---|
| Take the controls of your team's machine | F, looking at it | X |
| Aim | Mouse | Right stick |
| Fire the cannon / pump the crane / push the dozer blade | Left mouse | RT |
| Turn the bulldozer a quarter | A / D | Left stick left / right |
| Leave the controls | F | X |
| Pack a machine up | Dig it | RT on it |
| Climb into a cannon's barrel | F, looking at your team's cannon while a teammate is at its controls | X |
| Climb back out | F or Space | X or A |

### Menus

| Action | Keyboard | Controller |
|---|---|---|
| Workshop (at your base; a Builder anywhere) / team stash | B | View |
| Pack | I | through the menu's tabs |
| Pause, settings, key rebinding, the controller layout | Esc | Start |
| Lobby: start the match (host) | Enter | - |
| Menagerie by day: vote for night | F (with no machine in sight) | pause menu, or X with no gear worn |

On the **results screen**, W A S D and Space emote.

### Free Build

| Action | Key |
|---|---|
| Fly on / off | N |
| Fly up / down | Space / Ctrl |
| Save the map | F5 |
| Load the map | F9 |
