# Top-right sticky note: every message

The pinned sticky note in the top-right corner shows the last 4 event messages (each fades after
a few seconds) and, in some modes, one standing status line. This is every text that can appear
there, grouped by when it shows. `<name>` is a rat, `<team>` Blue / Red, `<key>` the bound key.
The how-to notes above the pockets are separate (see **Quick tips** in `CONTROLS.md`).

## Standing status line (always there while it applies)

| Mode | Text | Source |
|---|---|---|
| Scrap Race | `bank now: +N - value xM` / `mine scrap, bring it home - value xM` | `hud.gd` `ribbon_text` |
| Menagerie | `N cheese being carried off!` | same |
| Menagerie, day | `Ready N/M (<key>)` | same |
| Menagerie, themed night | the night's theme name | same |
| Free Build | `colour: X - copy AxBxC / no copy yet - <key>: fly` | same |

## Match start (one or more, at the start of every match)

| Text | When |
|---|---|
| Dig for golden cheese and carry it back to your base. First to N wins! | Cheese race |
| SCRAP RACE: mine orange scrap and carry it home to bank it. First to N scrap wins! Cheese you bank makes your team's scrap worth more. | Scrap Race |
| MECHANICAL MENAGERIE: everyone is one colony. By day gather scrap, build sentries (...) and wreck the machines' nests; by night guard the vault. Your Tools pocket (...) holds the Tinker Wrench (...) and the Pump Gun (...). | Menagerie (HUD) |
| MECHANICAL MENAGERIE: the machines raid at night. Gather and build by day, hunt their nests, guard the vault! | Menagerie (match, also sent to clients) |
| The playground! Everything is free and you wear a jetpack (...). Man a cannon (...) and fling your friends at the bullseye. | Hosted lobby |
| Free Build: <key> toggles flight, <key> saves the map, <key> loads it. Everything is free. | Free Build |
| METEOR SHOWER: when a red ring appears, get out of it! Each meteor leaves scrap in its crater. | Extra on |
| LAVA RISE: from 1 minute in, lava climbs up from the bottom of the map. Don't dig too deep for too long! | Extra on |
| FLASH FREEZE: at 45 seconds every drop of water turns to ice. | Extra on |
| CAT ATTACK: when a paw's shadow grows over you, RUN - or get squished and sent home. | Extra on |
| FUNGAL OUTBREAK: giant mushrooms will sprout across the battlefield. | Extra on |
| MODIFIERS: a, b, c | Other extras on |
| SETUP PHASE: N seconds to build on your side of the wall, and N scrap each to spend on highways, springs and traps. No cheese yet. N s in, Scouts can slip through to lay traps - bonk any that get across! | Setup Phase |
| CHEAT CODE: infinite scrap, materials and gadgets for everyone this match! | Cheat match |

## Score and carrying

| Text | When |
|---|---|
| +N cheese banked - <team> N / goal | Your team scores (race) |
| +N scrap banked - <team> N / goal | Your team scores (Scrap Race) |
| <name> banked N cheese for <team>! (scrap xM) | Anyone banks cheese (Scrap Race) |
| <name> banked N scrap for <team>! | Anyone banks scrap |
| <name> brought N cheese home to the vault (N). | Menagerie |
| Paws full (N/N) - take it home! | Your paws fill up |
| ALARM! <name> is raiding the <team> vault! | A raider reaches a vault |
| <name> stole a cheese from the <team> vault! | Each theft |
| BULLSEYE! <name> | Cannon target hit (lobby) |
| EXPRESS DELIVERY! +N SCRAP | A Cheese Express (1-2 gizmos) banks itself |
| TRICK SHOT! (Dm × M) +N SCRAP | ...3-4 gizmos (vault confetti) |
| RUBE GOLDBERG! (Dm × M) +N SCRAP | ...5+ gizmos (mini fanfare) |
| PIPELINE HIJACKED! +N SCRAP | The other team's Express cheese lands in a base |
| CELESTIAL MOON CHEESE INBOUND! | 3 s before Moon Cheese falls (Cheese Race, Scrap Race) |
| CELESTIAL MOON CHEESE! +2 PTS • +N SCRAP | The centre's Moon Cheese banks itself |
| MOON CHEESE BANKED! +1 PT • +N SCRAP | A side Moon Cheese banks itself |
| MOON CHEESE HIJACKED! +1 PT • +N SCRAP | The other side's Moon Cheese lands in your base |
| <Team> took <Team>'s wheel! | Capture the Cheese: a rat grabs the enemy wheel |
| <Team> dropped <Team>'s wheel! | The carrier is bonked, trapped, blasted or burned |
| <Team>'s wheel is home. | A defender returns it, or 20 s pass untouched |
| <Team> CAPTURED <Team>'s wheel for <Team>!  (B-R) | A capture scores |
| Get your own wheel back to score! | Carrier at home while their own wheel is away (every 4 s) |
| STALEMATE! Both wheels light up and dash is gone | Both wheels held for 45 s |
| <name> was knocked about once too often and lost <Team>'s wheel! | A wheel carrier takes a 4th enemy Impulse Grenade knock in 10 s |
| No Giant Cheese Wheels through teleporters! | A carrier steps on a teleporter |

## Hazards and knockouts

| Text | When |
|---|---|
| Ouch! <name> bounced off the lava. Touch it again and it's back to base. | Your team |
| <name> got a hot tail and dropped everything! | Your team |
| <name> is back at base, nursing a hot tail. | Your team |
| SNAP! <name> stepped on a mouse trap. | Anyone |
| A squeaker pad caught <name>! | The pad's team |
| <name> dug into a Cheese Decoy. Pee-yew! | Anyone |
| A <team> team stash was blown apart! (The team's pool is safe.) | Anyone |
| SQUISH! The cat got <name>. | Cat Attack |
| SQUISH! <name> walked under a paperweight. | Anyone |
| FIXED xN (over the splash) | A White-Out canister bursts |
| Back at base. Your cheese and materials stayed behind. | You respawn (pause menu) |

## Extras (mutators)

| Text |
|---|
| CLASS ROULETTE! Everyone is a new class. Next spin in N s. |
| Cheese is falling from the sky! |
| LAVA RISE: the lava is coming up from below - it climbs N blocks a minute! |
| The lava has stopped rising, just under the bases. |
| The lava is rising again! (N blocks under the bases) |
| FLASH FREEZE: a cold snap is coming - all the water is about to freeze! Get out of it! |
| FLASH FREEZE! Every drop of water is ice now. Mind your footing. |

## Setup Phase

| Text |
|---|
| ALERT! An enemy Scout has crossed onto our side - bonk it to send it home! |
| <name> caught the enemy Scout <name> and sent it home! |
| GO! The wall is down - the cheese is out there. Normal rules from now on! |

## Mechanical Menagerie

| Text |
|---|
| NIGHT N: the machines are coming! (theme!) (Something BIG is stirring...) |
| NIGHT N: not a single nest left - a peaceful night! |
| MIDNIGHT SIEGE: the specialists and breakers are coming for the walls! |
| FINAL FRENZY: one last rush before sunrise! |
| DAY N: the machines wind down at sunrise. A new nest has appeared. |
| <name> is ready for nightfall (N/M) - press <key> to vote |
| The whole colony is ready - night falls! |
| The vault is empty - nothing left to steal, so the machines are coming for YOU! |
| A <machine> grabbed N cheese from the vault! Stop it before it reaches a nest! |
| A <machine> snatched up loose cheese! Stop it before it reaches a nest! |
| A <machine> got N cheese back to its nest - stolen for good! It's coming back for more. |
| The stolen cheese is loose - take it back to the vault! |
| <name> bonked the cheese loose from a <machine> - grab it! |
| <MACHINE> is scrap! |
| An automaton nest is wrecked! (N left) |
| <boss> has woken up! Pump it, wrench it, blow it up! / It eats what you build - keep it off your walls! |
| <name> took one knock too many from a <machine> - back to base! |
| <name> upgraded a <kind> sentry to tier N! |
| A sentry is wrecked! Fix it with the Tinker Wrench. |
| The colony survived N nights! The machines wind down for good. |
| The machines carried off the last of the cheese. The colony has fallen. |
| (Ready for night button refused: the reason, e.g. already voted) |

## Online

| Text |
|---|
| <name> joined the <team> team |
| <name> left. A bot takes their place. |

## Unlocks

| Text |
|---|
| New hat unlocked: <hat>! (Customize Rat) |
| New Paper Stock unlocked: <stock>! (Customize Rat) |

## Your own actions (menus and tools)

| Text | When |
|---|---|
| <item> starred - also in Favorites (<key>) / <item> unstarred | Star toggle |
| <item> -> <pocket> pocket | Manage Pockets pick |
| (the reason a pick was refused) | Manage Pockets |
| Painting in <colour>: right mouse places a block; with the chisel it adds a microvoxel | Colour picked |
| (the reason a machine can't be picked up: That machine is jammed / That's the other team's machine - blow up its conveyors instead / Someone is operating it / You can't carry another one) | Digging a machine |
| Flight ON / Flight off | Pause menu flight button |
| CHEAT CODE! The next match gives everyone infinite resources. / Cheat code off: the next match is a normal one. / Nice try - only the host knows that one. | Lobby cheat code |
| Map saved to ... / Map save failed - see log | Free Build |
| Map loaded / Loading a map is only possible offline / No valid saved map found (<key> saves one) | Free Build |
| Exported <file> - pick it under Map when you set up a game / ... it's in your downloads ... / Export failed - see the log | Free Build export |
