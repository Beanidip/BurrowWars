# Burrow Wars - the screen and the controls

This guide covers what you see on screen, what each part means and how to use it, and then lists
every control. Everything below is the default layout. Every key and controller button can be
rebound in **Esc > Controls**, and the game's prompts always show your current bindings.

Prompts switch by themselves: touch a controller button (or push a stick past a quarter) and they
show controller buttons; touch a key or the mouse and they show keys. Xbox, Steam Deck and
PlayStation names are all supported. To fix one set, use **Esc > Controls > Button prompts**
(Automatic / Always keyboard / Always controller).

The screenshots come from a real Cheese Race played by `tests/dev/guide_shots.gd`. Run it again
whenever the interface changes.

## The match screen

![The match HUD with keyboard prompts](img/controls/01_hud.jpg)

Everything about *you* is along the bottom; the middle shows only the crosshair. Every HUD piece
has a fixed place and a fixed size, so nothing shifts as you switch items, aim at different
things or pick up a controller (a controller only swaps the key names for its buttons; the D-pad
is drawn as a small D-pad).

**Top centre - the scoreboard ribbon.** `BLUE n` and `RED n` are taped on either side of the goal
(`FIRST TO 5`). In Scrap Race it says `FIRST TO n SCRAP`, with the scrap value under it. In
Mechanical Menagerie it shows the vault, the day or night with the time left, and how many
machines are out. Each part keeps its width, so a new score or a ticking clock never moves it.

**Top right - the sticky note.** A small yellow sticky note, pinned in the corner, holds the
match's status line (Scrap Race: what you can bank and the scrap value; Menagerie: cheese being
carried off, the Ready vote or the night's theme; Free Build: colour, copy and flight) and the
latest short messages ("Red scored! (1/5)", "Meteor inbound!"), which fade on their own. It is only
there while it has something to say.

**The home marker.** A little house with a distance floats over your base. While you carry cheese
it pulses gold. When home is behind you, it sticks to the edge of the screen with an arrow.

**The middle.** Only a crisp white crosshair: where both hands act. Nothing else sits on it.

**Bottom right - the context card.** A cream ruled index card, always the same size: what the
crosshair is on (`Team Block  -  0 / 1 hits`, up to two lines), and under it what the trigger does
there (`RMB Deploy Team Gate`, `[F] Pilot`, `[F] Hop in barrel!`). If you can't, it says why in
red. When you take up the Chisel, Pantograph, Colour Brush or Grapple Gloves, that line shows
their two mouse verbs for a moment. **Hints** sit on a sticky note just above the card, only at
the right moment - `[G] Pass to a teammate` with cheese and a teammate ahead, `[B] Open Workshop`
at base with scrap to spend - and each retires for good after you've used it twice.

**Bottom centre - the stamina bar** sits just above the pockets: a short orange bar that shows up
only while you spend stamina (jumps after the first, dashes, sprinting) and fades once it's full
again. It turns pink during a mushroom boost.

**The bottom row.** (It hides while the Workshop, Manage Pockets or the pause menu is open.)

| Part | What it shows | How to use it |
|---|---|---|
| **Your rat** (bottom left) | A taped kraft ID card: portrait, class and team, **cheese pips** for the cheese you carry; your **scrap** on a paperclipped chit at its end | Change class at base: **Workshop > Class**. Mine orange scrap blocks to earn scrap |
| **4 Smart Pockets** (middle) | Four cards: **1 Tools**, **2 Favorites ★**, **3 Blocks**, **4 Gizmos**. A gold star marks the Favorites pocket and any starred item. Each sits under a manila index tab; Favorites is a yellow Post-it. The one in your hand is a lifted cream index card, a little bigger, with `< Q` / `E >` tabs. Stacked card edges behind a card mean the pocket holds more than one thing. The item's name is under the cards | **1-4**, the mouse wheel, or **LB / RB** pick a pocket. **Q / E** (D-pad Left / Right), or the pocket's number again, flip to the next item inside it |
| **Ability badge** (left, beside your card) | Your class ability, with a clock-wipe cooldown and the seconds left. A second ability sits on a small disc | **T** (D-pad Up); the second ability **X** (D-pad Down) |
| **Gear badge** (left, beside the ability) | The one piece of gear you wear and its state: *ready*, a cooldown, *on* / *off*, *open* / *closed* / *gliding*. It glows gold while the gear is on | **Tab** (X on a controller) |

What goes in each pocket is sorted for you:

| Pocket | Holds |
|---|---|
| 1 Tools | Bonk, Tinker Wrench (everyone carries one: it turns gizmos), Pump Gun |
| 2 Favorites ★ | A copy of everything you've starred and own (any pocket's items; never gear) |
| 3 Blocks | Dirt, stone, ice, obsidian, team blocks, team gates, painted blocks, plus the block tools: Chisel, Pantograph, Colour Brush |
| 4 Gizmos | Ladders, springs, Angle Springs, wall springs, Desk Fans, Scissor Grabbers, Sticky Hands, Long Sticky Hands, Paper-Towel Elbows, Pinwheels, highways, conveyors, Impulse Grenades, White-Out canisters, teleporters, clotheslines (Zip-Lines), traps, sticky paper, pitfalls, paperweights, Squeaker Pads, decoys, TNT, team stashes, siege machines, sentries |

Anything new you buy or pick up goes into its home pocket. It becomes that pocket's item if the
pocket was empty. When an item runs out, the pocket shows the next one, and the item comes back
when you have more. Gear (Jetpack, Shield, Paper Airplane, Bubble Shoes, Grapple Gloves, Mushroom
Bag, Magnet) never goes in a pocket; it sits on the Gear badge.

**Favorites ★ (pocket 2).** Star an item and it also shows in pocket 2, without leaving its home
pocket. That puts the things you reach for most on one key. To star an item:

- in Manage Pockets or the Workshop, click the star in a card's corner, or right-click the card;
- on a controller, press **Y** on the focused card.

Stars are saved for each class. Every class starts with a few:

| Class | Starts starred |
|---|---|
| Digger | Dynamite, Ladder, Chisel |
| Scout | Spring, Trap, Bonk |
| Builder | Team Block, Team Gate, Spring |
| Saboteur | Mobile TNT, Dynamite, Trap |
| Chisel Maestro (Free Build) | Chisel, Pantograph, Colour Brush |

If Favorites is still empty, the first gizmo you buy in a match is starred for you.

### With a controller

![The same HUD with controller prompts](img/controls/02_hud_controller.jpg)

The same screen, showing controller buttons: **RT** digs, **LT** places, **LB / RB** pick a
pocket, the **D-pad** flips items (Left / Right) and fires abilities (Up / Down), and the gear
badge shows **X**.

## Manage Pockets (I)

![Manage Pockets](img/controls/03_pack.jpg)

You never need this in play, because pockets fill and flip by themselves. **Manage Pockets** lists
everything you own, pocket by pocket. The chips along the top (**All**, **Tools**, **Blocks**,
**Gizmos**) are the same categories the Workshop uses.

- Click an entry (A on a controller) to make it its pocket's current item.
- Click its star, or right-click it (Y on a controller), to star or unstar it for Favorites.

Open it with **I**, or with the small **Manage Pockets** button in the Workshop.

## The Workshop (B)

![The Workshop](img/controls/04_workshop.jpg)

The Workshop opens at your base; a Builder can open it anywhere. On a controller tap **View**
(holding it turns the gizmo paths on or off instead), then **LB / RB** to switch tabs. It has three tabs:

- **SHOP**:
  1. A **Recommended for your class** strip sits at the top.
  2. Under it are the category chips: **All**, **Tools**, **Blocks**, **Gizmos** and **Gear**.
     They match the pockets, so an item's chip is the pocket it lands in. A chip with nothing for
     sale is hidden; Tools only shows when the mode sells a tool. **Free Build** adds a
     **Sandbox** chip: machines, special blocks, pickups, a cat's paw, a meteor and the carved
     props, all free. Taking one (**TAKE IN HAND**) puts it on the **Sandbox Stamp** in your
     Tools pocket; the place button (right mouse / LT) puts it down where you aim, and holding it
     keeps placing blocks. **Clear Machines** puts every machine away.
  3. Below the chips is a grid of cards showing each item's icon, name and cost. The star in a
     card's corner (or a right click, or Y on a controller) stars it for Favorites.
  4. Pick a card and the graph-paper footer gives a one-line description, an arrow to the pocket it goes to (`→ [4] Gizmos`) and a green rubber-stamp **BUY - n SCRAP**
     button. Picking the same card twice also buys it.
  5. Next to Buy, a badge says where the item will go: `-> [4] Gizmos`, `-> [3] Blocks` or
     `-> [Tab] Gear`.
- **TEAM STASH**: your team's shared store of scrap, dirt, stone, ice and obsidian. Use
  **Deposit Half** or **Deposit All Materials**, or pick one resource and an amount.
- **CLASS**: change class (at base).

Banked cheese raises what each scrap block is worth. The pause menu shows the current **Scrap
value**.

## Squeak Ping and emotes

### The ping wheel

![The Squeak Ping wheel, Raiding picked](img/controls/10_ping_wheel.jpg)

**Tap** the ping key (**middle mouse** or **Z**; **Y** on a controller) for a smart ping on
whatever is under the crosshair. It picks the first of these that fits:

1. an enemy rat: *Enemy Spotted!*, which rides over them for 2 s;
2. an enemy trap or TNT: *Trap! Watch out!*;
3. cheese, loose cheese or a vault: *Cheese here!*;
4. your base while it's being raided: *Defend the vault!*;
5. cheese in your paws: *Need escort!*, which rides over your head;
6. anything else: *Dig / Go here!*.

**Hold** the key for the six-slice **ping wheel**: Build Here, Raiding, Stash, Squeak!, Defend and
Escort. Pick a slice with the mouse (or the left stick) and let go to send it.

- **Escort** calls the nearest free bot teammate to follow close behind you for 15 s.
- **Defend** sends one bot home to guard the vault.
- **Squeak!** is a quick salute that everyone nearby hears, and leaves no pin.

On a controller, press **RB** while the wheel is open to flip it to the **Emote Wheel**. With the
Colour Brush or Pantograph in hand, Y opens their settings instead of pinging.

![A Raiding pin in the world](img/controls/11_ping_pin.jpg)

Each ping stands in the world as a turning paper pin with its icon and words. Your team sees it
through walls; the enemy never does. You have one pin at a time (a new one replaces it), and each
lasts 6 s. Send more than 3 pings in 5 s and your rat goes **hoarse** for 3 s.

### Emotes

**Tap H** to repeat your last emote, or **hold H** for the **Emote Wheel**: Cheer, Dance, Taunt,
Flop and Flip. On a controller, hold **Y** and press **RB**.

- Any movement, jump, dash or trigger cancels an emote at once.
- You can't emote while piloting a machine or sitting in a cannon.
- With cheese in your paws you can only Cheer or Taunt.
- **Careful**: get bonked mid-emote and you fly 25% further.

On the **results screen**, **W A S D** and **Space** emote on your card. On a controller, push the
left stick any way, and press **Y** to flip.

## Customize Rat: hats, Paper Stocks, emotes

![Customize Rat - Paper Stocks](img/controls/13_paper_stocks.jpg)

**Customize Rat** on the main menu has three tabs:

- **HATS** shows the hats you've unlocked.
- **PAPER STOCKS** trims the edges of your hat with a paper pattern (the fur stays plain, and
  with no hat there is no trim). Hover over a stock to preview it on the rat, and click to wear it.
  Your Wind-up Decoys wear your hat and stock too, and online everyone sees them.
- **EMOTES** has a *Try* button for each emote, played on the preview.

Locked stocks show what unlocks them. **Achievements** keeps the running totals.

| Paper Stock | Unlocked by |
|---|---|
| Plain Kraft | always |
| Corrugated Cardboard | 5 matches played |
| Notebook Ruled | 40 cheese banked |
| Blueprint Grid | 500 blocks and gadgets placed |
| Newspaper Print | 100 scrap earned |
| Polka-Dot Wrapping | 50 bonks |
| Greaseproof Cheese Paper | 180 cheese banked |
| Duct Tape Patchwork | 50 machines scrapped |
| Origami Gold Foil | 500 cheese and 500 scrap |

## The results screen and Silly Ribbons

![The results screen with a Silly Ribbon](img/controls/12_results_ribbon.jpg)

Each rat gets a card with its match stats. A rat with a memorable match also gets one **Silly
Ribbon**. Ribbons are handed out in the order below, one per rat, to whoever did it most:

| Ribbon | For |
|---|---|
| CHEESE ENGINEER | 10+ bonus scrap from Cheese Express deliveries into your own base |
| PANCAKE | Squished by the cat 2+ times |
| MASTER BAITER | 2+ enemies fooled by your decoys |
| CANNON FODDER | Fired from a cannon 2+ times |
| AIR MAIL | 3+ relay passes thrown or caught |
| FREQUENT FLYER | 25+ seconds in the air |
| OSHA VIOLATOR | 3+ self-inflicted mishaps (lava, your own blasts on you or a teammate) |
| ROAD CREW | 10+ highways, conveyors or springs placed |
| SHOW-OFF | 8+ seconds of emoting |
| BUTTERPAWS | Dropped the cheese 4+ times |
| TUNNEL VISION | 60+ blocks dug and nothing banked |

## The hand in action

### Grapple Gloves: grabbing and throwing

![Grapple Gloves charging a throw](img/controls/05_gloves_throw.jpg)

Press **Tab** to take the gloves in hand. The gear badge glows gold while they're out.

1. Look at a teammate, a lit Mobile TNT stick, an Impulse Grenade, a Wind-up Decoy or (in the
   Menagerie) a machine that isn't a boss, and press **right mouse** (LT) to lift it over your head. Loose cheese, scrap and stashes up to 5 blocks
   away are yanked into your arms instead.
2. **Hold** the button to charge the throw. The action pill counts the power up, and dots in the
   world show the arc.
3. **Let go** to throw.
4. Press **Tab** again to put the gloves away.

If someone is carrying you, **press jump 3 times quickly** to break free.

### Cannons: firing a teammate

![A teammate in the cannon's barrel](img/controls/06_cannon_barrel.jpg)

- **Take the controls**: look right at your team's machine (within 4.5 blocks) and press **F**
  (X). Aim with the mouse and fire with **left mouse** (RT).
- **Climb into the barrel**: while a teammate is at a cannon's controls, look at it and press
  **F**. The pill says `Hop in barrel!`. The gunner's dots now show *your* flight. The next shot
  fires you for free, carrying up to one cheese.
- **Climb out** before the shot with **F** or **Space** (X or A).

### Paper Airplane: gliding

![Gliding with the Paper Airplane](img/controls/07_glider.jpg)

**Tab** (X) switches the plane between two states, and the gear badge shows which one you're in:

- **open**: you hold the plane overhead and every fall becomes a glide. The badge reads *gliding*
  while you're in the air.
- **closed**: a fall is an ordinary fall, so double jump and Ground Slam work as usual.

Steer by looking left and right. Cheese makes the glide steeper. Launch off a Super Spring, a
cannon or a cliff for the longest flights.

## The pause menu (Esc)

![The pause menu](img/controls/08_pause.jpg)

**Esc** (Start) pauses. The pages along the top:

- **Controls**: mouse sensitivity, camera distance, invert look, **Auto-Sprint**, **Button
  prompts**, the **Controller Layout** button, and every key (click a key, then press the new
  one).
- **Video**: window mode, V-Sync, **Quick tips**, frame rate limit, graphics
  quality (Potato to Papercraft), 3D resolution and field of view. **Quick tips** (on by
  default) are the how-to notes above the pockets (what's in hand and how to work it, the
  controls of a machine you climb into) and the just-in-time hints (Open Workshop, pass the
  cheese, use new gear, open the Paper Airplane). Off, those notes say nothing or just a word
  ("At the controls"); feedback such as "not enough scrap" or "recharging" always shows.
- **Sound**: master, music and effects volume, **Next song** and **Test sound**.
- **Controller**: the controller layout, stick look speed, vibration, and every button (**Remap
  all buttons**, **Reset buttons to default**).
- **How to Play**: the rules of the current mode.

At the bottom: **Respawn at base**, **Spectate**, **Admin** (when you can use it), **Resume**,
**Export map**, **Quit to menu** and **Quit game**.

## Spectator camera, hiding the HUD, and the admin panel

![The admin panel](img/controls/14_admin_panel.jpg)

**Pause > Spectate** opens a small card: **Over the shoulder**, **First person**, **Free camera**
(greyed out where it isn't allowed) and **Back to your rat**. **F6** cycles the same views: your
rat > **follow** another rat > **first person** (its eyes) > **free camera** > back to your rat.
Your rat stands still where you left it while you watch.

- **Follow**: the camera orbits the rat you're watching (the mouse turns it). Left / right
  click (RB / LB) picks the next / previous rat. In a tunnel with no room behind, it chases
  from behind down the tunnel, or looks out of the rat's own eyes. A sticky note under the
  scoreboard says who you're watching.
- **First person**: look out of the watched rat's eyes, facing where it faces (its own sprite
  hides). The mouse (right stick) turns the head up to about 70 degrees off its facing and up or
  down; let go and the view drifts back. Left / right click (RB / LB) picks the next rat, as in
  follow. **V** (R3) swaps between over the shoulder and first person. Online without admin
  rights it is teammates only, like follow.
- **Free camera**: fly anywhere. WASD (left stick) moves along the view, Space (A) up, Ctrl (B)
  down, Shift (L3) faster, the mouse wheel sets the speed (2 to 32 blocks a second).
- Knocked out in the **Mechanical Menagerie**, the camera follows a teammate by itself until
  you're back.
- **Who may do what**: offline and as the host, everything. Online, other players may follow
  their own team only; following the other team and the free camera are for admins (they'd show
  you the whole map).

![The free camera with the HUD hidden (F1)](img/controls/15_free_camera.jpg)

**F1** hides the whole HUD, name tags included, for screenshots and trailers (F1 again, or the
admin panel, brings it back; menus still show).

**F7** (or **Pause > Admin**) opens the **admin panel**:

- **Camera**: Follow a rat, Free camera, Back to my rat, Hide HUD, and offline **Speed** (1x,
  0.5x, 0.25x slow motion).
- **Match**: **End match now** (the team ahead wins; not while the scores are level), **Pause
  the bots** / **Wake the bots** (they freeze where they stand), a **message to everyone**
  (online), **Lift all bans** (the host).
- **Players**: every rat with **Follow**, **Team** (to the other side, back at its new base,
  dropping its cheese), **Home** (back to base), and for connected players **Kick**, **Ban** (by
  address, until the server stops) and, for the host, **Make admin** / **Remove admin**.

Who's an admin: you, in your own game; the host, and anyone the host makes admin; on a
dedicated server, anyone who types the server's admin password into the panel (see
`docs/MULTIPLAYER.md`). Five wrong passwords and you're disconnected.

## Debug menu

**F2** (or **Pause > Debug**) opens the **debug menu**, for testing. It is the host's alone (offline,
that's you); guests and admins can't open it.

- **Free Build**: always there.
- **Any other mode**: during the match, press **Up Up Down Down Left Right Left Right B A** (the arrow
  keys and the B and A keys, or the D-pad and buttons). Everyone is told, and that match doesn't count for the
  host's career or records. In the playground the same code gives infinite resources instead.

- **Jump to a map**: any mode, map and seed, at once. Online, everyone comes along.
- **Your rat**: can't be hurt, fly (N), go where you look, free camera, fill your pack.
- **Spawn where I look**: cheese, scrap, Moon Cheese, a cat's paw, a meteor; in the Menagerie and Free Build
  the machines too.
- **Match**: freeze the bots, freeze the machines (and the Menagerie's clock), end the setup phase, skip to
  night or morning, change the score.
- **Speed and frame times**: the F3 card, the frame recorder, the visual switches, and offline 0.1x to 4x.

### Controller Layout

![The Controller Layout diagram](img/controls/09_controller_layout.jpg)

**Esc > Controls > Controller Layout** draws a controller with every button labelled with what it
does. The labels are read from your live bindings, so a remap shows up at once, in Xbox or
PlayStation names to match your pad. The **Controller** page always shows the layout above its
button list.

## Every control

### Moving

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Move (with Auto-Sprint switched on in Settings, pushing forward sprints while there's stamina and your paws are empty) | W A S D | Left stick |
| Look / aim | Mouse | Right stick |
| Jump, double jump (stamina), climb up, swim up. A jump still works just after you run off an edge, and one pressed just before landing goes off when you land | Space | A |
| Glide (Paper Airplane open, falling) | just fall | same |
| Dash (stamina; weaker with cheese) | Shift | tap B |
| Down: climb down, swim down, fly down, dive | hold Ctrl | hold B |
| Sprint (toggle or hold: Settings > Controls; Auto-Sprint is off by default) | Caps Lock | tap L3 |
| Ground Slam | Space, Space, Space: jump, double jump, then jump again in mid-air | A, A, A |
| Climb onto a ledge (up to about 2 blocks) | Hold Space while jumping into it | Hold A |
| First / third person | V | R3 |
| Camera distance | Alt + mouse wheel | - |
| Respawn at base | Ctrl + K | pause menu |

### Hands, pockets and abilities

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Dig / bonk / fire a machine / carve / paint | Left mouse | RT |
| Place / throw / grab / add / pick up a colour (with Ctrl: set a gadget down gently) | Right mouse | LT (hold B: gently) |
| **Hold to repeat**: hold right to keep placing blocks, adding chisel bits or repairing with the wrench; hold left to keep pumping the Pump Gun or whacking a machine (digging always repeated). With a Conveyor, hold right and sweep the view along the floor to lay a line of belts, all running the way the first one does. Throws, other gizmos, gear and abilities stay one per click | hold Left / Right mouse | hold RT / LT |
| Pick a pocket (1 Tools, 2 Favorites ★, 3 Blocks, 4 Gizmos) | 1-4 or mouse wheel | LB / RB |
| Flip to the previous / next item in the pocket | Q / E (or the pocket's number again) | D-pad Left / Right |
| Class ability 1 / 2 | T / X | D-pad Up / Down |
| **Gizmo paths** on / off: rainbow chalk showing where every spring, angle spring, wall spring, belt, cannon, fan, grabber and sticky hand near you sends a rat, a mob or a cheese (also Settings > Show gizmo paths). A gizmo in hand always shows its path, brighter, before you place it, and while one that moves things is in hand the placed gizmos round you show theirs too. Once the aim rests, a gold line follows the cheese on through every gizmo it reaches, and the card says when the line gets cheese home. If the see-through gizmo is red, the card says why | R | hold View (a tap still opens the Workshop) |
| **Pin a ghost preview** with a spring, angle spring, wall spring, conveyor, fan, grabber, sticky hand or catapult in hand: a see-through gizmo stays where you clicked (nothing spent), a ghost cheese loops through it every 1.5 s and a gold square marks where it lands. Walk round to look, then **place** builds it there (from up to 10 blocks off). Click it again to let it go. Near where a placed gizmo lands, the pin snaps onto that tile | Left mouse (Right mouse builds it, C turns it) | RT (LT builds it, Y turns it) |
| **Turn a placed gizmo** with the **Tinker Wrench** (everyone carries one, in the Tools pocket): right click on a belt, Angle Spring, Elbow, Pinwheel, catapult, fan, grabber or hand turns it a quarter, clockwise from above. Your own team's or nobody's | Right mouse with the Wrench | LT with the Wrench |
| **Take a gizmo back.** With a moving gizmo in hand, left click on a placed gizmo hits it rather than pinning: your own team's comes back to you in a hit or two | Left mouse on the gizmo | RT on the gizmo |
| Use or toggle your gear | Tab | X (when not aiming right at a machine) |
| Tool settings (paint colours; turn / mirror / flip a blueprint) | C | Y (with the Colour Brush or Pantograph in hand) |

Whatever is in your hand decides what the two hands do:

| In hand | Left mouse / RT | Right mouse / LT |
|---|---|---|
| A block | Dig / bonk | Place it |
| A gadget (trap, spring, machine, TNT...) | Dig / bonk | Place / throw it |
| Chisel | Carve a microvoxel | Add one |
| Pantograph | Mark two corners to copy | Paste |
| Colour Brush | Paint the block | Pick up its colour |
| Grapple Gloves (after Tab) | Dig / bonk | Grab; hold to charge a throw, let go to throw |
| Tinker Wrench | Dig (in the Menagerie: whack a machine) | Turn a gizmo a quarter (in the Menagerie, aimed away from gizmos: repair / upgrade a sentry) |
| Pump Gun (Menagerie) | Pump | Hook on / let go |

| Gear | Tab / X does |
|---|---|
| Jetpack | A burst of lift (half as strong with cheese) |
| Rat Knight Shield | Raise it for 5 s |
| Bubble Shoes | On / off (on: stepping off an edge blows a bubble to stand on) |
| Mushroom Bag | Eat a mushroom |
| Rat Grapple Gloves | Take them in hand / put them away |
| Paper Airplane | Open it (every fall glides) / close it (an ordinary fall) |

### Cheese and siege machines

| Action | Keyboard & mouse | Controller |
|---|---|---|
| Pick up cheese | walk over it | same |
| Drop / toss one cheese | G | hold L3 |
| **Heavy Shove** (Capture the Cheese: roll the Giant Wheel 5-6 blocks forward) | G while carrying a wheel | hold L3 |
| **Relay pass** (a curving lob; the catcher gets a 1.5 s speed boost) | G while looking at a teammate ahead (up to 16 blocks) | hold L3 the same way |
| Take the controls of your team's machine | F, looking right at it | X |
| Fire the cannon / pump the crane / push the dozer blade | Left mouse | RT |
| Turn the bulldozer a quarter | A / D | Left stick left / right |
| Leave the controls | F | X |
| Pack a machine up | Dig it | RT on it |
| Climb into a teammate's cannon barrel / back out | F / F or Space | X / X or A |

Raid the enemy vault by standing in their base for 3 seconds.

### Comms and emotes

| Action | Keyboard & mouse | Controller |
|---|---|---|
| **Quick Squeak Ping** (marks the enemy, trap, cheese, vault or escort under the crosshair) | tap Middle mouse or Z | tap Y |
| **Ping wheel** (Build Here, Raiding, Stash, Squeak!, Defend, Escort) | hold Middle mouse or Z, pick with the mouse, let go | hold Y, pick with the left stick, let go |
| **Emote wheel** (Cheer, Dance, Taunt, Flop, Flip) | hold H, pick with the mouse (tap H: your last emote) | hold Y, press RB, pick with the left stick |
| Results screen emotes | W A S D, Space | left stick, Y to flip |

### Menus

| Action | Keyboard | Controller |
|---|---|---|
| Workshop: SHOP, TEAM STASH, CLASS (at base; a Builder anywhere) | B | View (LB / RB switch tabs) |
| Manage Pockets | I | the Workshop's Manage Pockets button |
| Star / unstar an item for Favorites (in Manage Pockets or the Workshop) | click its star, or right-click it | Y |
| Pause, settings, key rebinding, the Controller Layout | Esc | Start |
| Lobby: start the match (host) | Enter | - |
| Spectator camera: follow > first person > free camera > your rat (V / R3 while watching: shoulder / first person) | F6 | Pause > Spectate (RB / LB: next / previous rat) |
| Hide the HUD (screenshots, trailers) | F1 | the admin panel |
| Performance readout (fps, frame time, draw calls, lights) | F3 | Settings > Video |
| Frame recorder: start / stop a frame-time log to send in (`user://frame_logs`) | F4 | Settings > Video > Record every match |
| Admin panel | F7 | Pause > Admin |
| Debug menu (Free Build; elsewhere the host enters the code first) | F2 | Pause > Debug |
| Menagerie by day: vote for night | F (with no machine in sight) | X with no machine or gear, or the pause menu |

### Free Build

| Action | Key |
|---|---|
| Fly on / off | N |
| Fly up / down | Space / Ctrl |
| Save the map | F5 |
| Load the map | F9 |
| Level editor (bases, spawns, your maps, test matches) | F8, or Esc > Level editor |
