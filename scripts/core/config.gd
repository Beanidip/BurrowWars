extends Node
## Player settings (user://settings.cfg) and gameplay tuning constants.
## Tuning lives here so balance changes never require hunting through systems.

const PATH := "user://settings.cfg"

# --- gameplay tuning (authoritative rules read these) ---
const DIG_RATE := 3.0            # digging actions per second
const DIG_REACH := 4.5           # blocks
# Pinned ghost previews (left click pins a see-through gizmo, right click builds it there)
const GHOST_PIN_REACH := 10.0    # blocks from your eye a pinned ghost can still be built from (the server checks)
const GHOST_KEEP := 32.0         # walk further than this from a pinned ghost and it unpins
const GHOST_SNAP := 1.8          # blocks: a pin this near where a placed gizmo lands snaps onto that landing tile
const GHOST_HOVER_ALPHA := 0.5   # how solid the see-through gizmo at your aim is, before you click (0..1)
const GHOST_LOOP := 1.5          # seconds: one loop of the ghost cheese's run through the pinned gizmo
const BASE_SPEED := 5.5          # blocks / second at class speed 1.0
const CARRY_SPEED := [1.0, 0.52, 0.4, 0.3]   # speed multiplier by cheese carried (3+ uses the last)
const GATE_HP := 10              # wrecking-ball hits to break a team gate; a TNT blast counts as 5
const CRANE_MIN_SPEED := 2.4     # the ball must be moving at least this fast to count as a hit
const RAID_TIME := 3.0           # seconds inside the enemy base to lift one banked cheese
const BONK_COOLDOWN := 2.0
const STREAK_COUNT := 3          # delivery streak: this many banks...
const STREAK_WINDOW := 20.0      # ...within this many seconds...
const STREAK_SCRAP := 3          # ...earns this much spending scrap (never score)
const GOT_YOU_GAP := 3.0        # "what got you" hand notes: at most one per rat this often (seconds)
# movement feel: forgiving jumps and climbing onto ledges
const ACTION_BUFFER := 0.12       # a bonk or dig pressed this long before the swing is ready still goes off (like JUMP_BUFFER for jumps)
const COYOTE_TIME := 0.1          # a jump still works this long after running off an edge
const JUMP_BUFFER := 0.12         # a jump pressed this long before landing goes off on landing
const MANTLE_REACH := 1.2         # jump at a wall holding jump: a ledge up to this far above the feet pulls you up
const MANTLE_LIP := 0.25          # how far above the ledge the pull lifts you
const MANTLE_PUSH := 2.5          # forward speed onto the ledge
const MANTLE_MAX_RISE := 3.0      # only once the jump has slowed to this (near the top of it)
const MANTLE_CD := 0.25
# Underdog and Cheese Rush (Game Setup Modifiers, off by default)
const UNDERDOG_EVERY := 10.0      # seconds between Underdog payments
const UNDERDOG_GAP := 3           # points behind (Cheese Race) before a team counts as the underdog
const UNDERDOG_SCRAP := 1         # scrap per rat per payment
const RUSH_AT: Array[float] = [150.0, 330.0]   # match seconds a Cheese Rush starts
const RUSH_TIME := 30.0           # how long a Cheese Rush lasts
const BONK_RANGE := 2.4
const BONK_PUSH := 7.0              # bonk knockback: speed away from the bonker (x Launch Power)
const BONK_POP := 5.0               # bonk knockback: upward pop (x Launch Power)
const LOBBY_LAUNCH := 2.0          # bonks and cannonballs fling rats this much harder in the lobby playground
const BONK_PICKUP_LOCK := 2.0
const DASH_COST := 25.0
const DASH_CARRY := [1.0, 0.5, 0.4, 0.3]   # dash burst by cheese carried (3+ uses the last)
const DASH_CARRY_COST := 40.0    # stamina per dash while carrying any cheese
const TRAP_HITS_OWN := 5          # digs for a team to clear its own placed trap
const TRAP_HITS_ENEMY := 15       # ... and for the other team (or a blast)
const STASH_BLASTS := 5           # TNT blasts that break a team stash
const STASH_REACH := 3.5          # how close to a stash you must stand to use it
const STASH_KEYS := ["scrap", "dirt", "stone", "ice", "obsidian", "crystal"]
const ANGLE_SPRING_UP := 12.0     # an Angle Spring throws what lands on it up this fast (x Super Springs)...
const ANGLE_SPRING_OUT := 10.0    # ...and this fast toward the edge it was aimed at (about 9 blocks out, 3 up)
const ANGLE_SPRING_SKID := 34.0   # after an Angle Spring throw: how hard rats, machines and loose cheese brake on landing (blocks/s each second; about a block and a half of skid)
const WALL_SPRING_SPEED := 13.0   # a wall spring shoves anyone within a block of it this hard
const ROUTE_ALERT_EVERY := 10.0   # seconds between "<rat> put a <gizmo> by your belt!" alerts for one team
const WALL_SPRING_HOP := 5.5       # ...and is popped up this fast on top of any rise it had
## Setup Phase (a modifier)
const SETUP_TIME := 75.0           # seconds of setup before the wall comes down (a match runs 4-8 minutes)
const SETUP_SCOUT_AT := 30.0       # seconds into setup when Scouts can pass through the wall
const SETUP_STIPEND := 20          # scrap every rat gets as setup starts, to build with straight away
const SETUP_COUNTDOWN := 10        # the last seconds get a big countdown and a tick each
const SETUP_BOT_KIT := {"highway": 12, "conveyor": 6, "spring": 3}   # what bots get to build with
const SETUP_BOT_BUILD_EVERY := 1.4 # seconds between a bot's builds
## Rat Grapple Gloves (gear)
const GLOVES_COST := 12            # scrap at the workshop
const GRAB_COOLDOWN := 5.0          # seconds after letting go (throw, drop, break free) before the gloves can pick up again
const GRAB_REACH := 1.8            # blocks: how close a teammate must be to grab
const GRAB_ITEM_REACH := 2.6       # ...a lit Mobile TNT stick, Impulse Grenade or Wind-up Decoy (anyone's)
const GRAB_YANK_REACH := 5.0       # ...loose cheese, scrap or a stash, which the gloves yank into your arms
const GRAB_YANK_COOLDOWN := 1.0    # seconds before the gloves grab again after a yank
const GRAB_MOB_REACH := 2.2         # Menagerie: how close a machine must be to grab it (bosses never)
const GRAB_MOB_FREE := 3.0          # ...seconds a carried machine takes to wriggle free (it can't attack meanwhile)
const GRAB_MOB_DMG := 30.0          # ...a thrown machine takes this when it lands (or hits a wall)
const GRAB_MOB_SPLASH := 18.0       # ...and every machine it lands among takes this and is bowled over
const GRAB_MOB_RADIUS := 2.0        # ...within this many blocks of where it lands
const THROW_MIN_SPEED := 11.0      # a tap of R: a toss
const THROW_MAX_SPEED := 37.5    # fully charged
const THROW_CHARGE_TIME := 1.0     # seconds of holding R for a full-power throw
const THROW_LIFT := 6.3            # upward speed every throw gets on top of the aim
const GLOVES_CARRY_SPEED := 0.8    # the carrier walks at this share of its speed
const GRAB_BREAK_PRESSES := 3      # jump presses that break free...
const GRAB_BREAK_WINDOW := 1.0     # ...within this many seconds
const BOT_BREAK_FREE := 3.0        # seconds before a carried bot wriggles free
const BOT_SPRINGS := 2              # springs a bot keeps in its pack (bought once its gear is paid for; not in a Scrap Race)
const BOT_SPRING_RESERVE := 10      # ...as long as it keeps this much scrap back
const BOT_SPRING_RISE := 5          # the highest ledge a bot trusts one spring bounce to reach
const BOT_GLIDE_MIN := 6.0          # a bot only glides off an edge toward somewhere at least this far away
const BOT_STAIR_DIRT := 12          # dirt a bot always carries, for building stairs out of pits
const BOT_PLAN_SLICE := 120       # bots looking for a way round: cells searched per tick, shared by all of them (about 2 ms; was 240)
## Additive momentum: springs, conveyors, highways and dashes add to a rat's
## speed instead of replacing it, and speed above walking pace bleeds off
## gradually instead of stopping dead.
const MOMENTUM_GROUND_DRAG := 9.0  # blocks/s each second a rat over its walking speed slows, on the ground
const MOMENTUM_AIR_DRAG := 2.5     # ...and in the air
const DASH_DRAG := 20.0            # a dash's extra speed bleeds off this fast (blocks/s each second), on the ground or in the hop
const DASH_KEEP := 0.5             # share of the speed you already had that a dash keeps on top of its burst
const SPRING_MAX_UP := 30.0        # the most upward speed the server accepts off a spring (x Super Springs); a Spring always throws Rat.SPRING_SPEED
const CONVEYOR_SPEED := 3.0        # blocks/s a conveyor adds to whatever stands on it
const CONVEYOR_GRIP := 60.0        # blocks/s each second a loose pickup on a belt is brought to the belt's speed (a rat's own ground grip, so both ride alike)
const PICKUP_GRIP := 12.0          # blocks/s each second a loose pickup on ordinary ground slows
const CHEESE_COAST_GRIP := 3.5     # cheese rolling off a belt, an Elbow, a Pinwheel or a zip-line's end slows this fast instead of stopping dead: at a belt's speed it rolls about 1.3 blocks, across a one-block gap onto the next gizmo (thrown or sprung cheese still stops where it lands)
const CHEESE_BELT_REACH := 1.0     # loose cheese (plain or Moon) resting this close (blocks, to the belt's edge) to a conveyor drifts onto it...
const CHEESE_BELT_PULL := 2.5      # ...at up to this speed (blocks/s)...
const CHEESE_BELT_ACCEL := 14.0      # ...picking that speed up this fast (blocks/s each second; above PICKUP_GRIP, so it gets there)
const ICE_ACCEL := 6.0             # a rat's grip on ice when running or steering (blocks/s each second; 60 on ground)
const ICE_GLIDE := 0.25            # blocks/s each second anything coasting on ice slows (a rat letting go, a machine, a loose cheese): it glides on and off the end
const ICE_DRAG := 0.1              # share of the ordinary momentum drag a rat going faster than it runs keeps on ice
const ICE_TURN := 0.5              # how fast a fast rat's slide bends toward where it steers on ice (1.5 elsewhere)
const MAX_RUN_SPEED := 40.0        # cap on a rat's horizontal speed (blocks/s)
const MAX_FALL_SPEED := 30.0       # cap on falling speed
const BOT_WALK_ROUND := 12.0      # a raid or a Moon Cheese spot further off than this: bots plan the walk round the hills
const BOT_RAID_GUARDED := 20.0    # bots give up raiding a base its team has stood guard in this long
const JETPACK_TIME := 1.1         # seconds of thrust per use
const JETPACK_LIFT := 9.0         # upward speed while thrusting
const JETPACK_COOLDOWN := 5.0     # seconds after the thrust ends
const GLIDER_COST := 12           # Paper Airplane (gear)
const GLIDER_SINK := 2.4          # blocks/s a glide sinks with empty paws (x gravity: Low Gravity floats longer)
const GLIDER_CHEESE_SINK := [1.0, 2.3, 3.0, 3.8]   # ...times this by cheese carried: a cheese run glides steeper
const GLIDER_SPEED := 9.0         # the slowest a glide goes forward (blocks/s)
const GLIDER_DRAG := 1.6          # speed above that (a spring, a cannon, a dash) bleeds off this slowly
const GLIDER_TURN := 2.2          # radians/s a glide banks toward where you look
const GLIDER_CATCH := 14.0        # how quickly a fall is caught when the wings open (blocks/s per s)
const JETPACK_CARRY := 0.5        # lift while carrying cheese (half as strong)
const SHIELD_TIME := 5.0          # seconds the Rat Knight Shield stays raised
const SHIELD_COOLDOWN := 8.0      # seconds after it drops before it can be raised again
const SHIELD_CARRY_SPEED := 0.75  # speed while it is raised and you carry cheese (a quarter slower)
const BUBBLE_COST := 2            # scrap per Bubble Shoes bubble
const BUBBLE_TIME := 10.0         # seconds a bubble lasts before it pops
const DECOY_STUN := 1.5           # seconds an enemy is dazed after digging a Cheese Decoy
const SQUEAKER_USES := 3          # squeaks before a Squeaker Pad is spent
const SQUEAKER_REST := 2.0        # seconds between squeaks from one pad
const SQUEAKER_MARK := 8.0        # seconds the beacon it drops for its team lasts
const TELE_WAIT := 0.5            # seconds standing on a charged teleporter entrance before it sends you
const TELE_FOLD := 0.8            # a teleporter trip: seconds folding up into the entrance (scanner)
const TELE_PRINT := 0.7           # ...then seconds being printed out of the exit and unfolding (held still for both)

# ---------------------------------------------------------------- living diorama (view only)
const VFX_STEP_FPS := 12.0         # hand-made effects (bursts, puffs, blizzard strips, the printer's fold) move in steps this many a second (0: smooth). SteppedTime
const DROP_LIFT := 0.35            # drop-in placement: a placed block or gizmo appears this far above its cell...
const DROP_FALL := 0.08            # ...falls in for this long (ease-in)...
const DROP_POP := 0.04             # ...THOCKs and holds its squash this long...
const DROP_SETTLE := 0.12          # ...and springs back to shape over this long (one small overshoot). DropInView
const DROP_SQUASH := Vector2(1.15, 0.85)   # the squash on landing: wide, tall
const DROP_MAX := 12               # stand-ins dropping at once (more: they just appear)
const DROP_GROUP_MAX := 96         # cells set together (a Builder patch, a paste) that drop as one piece
const TELE_CHARGE := 6.0          # seconds an entrance recharges after each trip
const CRUMB_EVERY := 1.4          # blocks a cheese carrier covers between the crumbs it drops
const CRUMB_TIME := 25.0          # seconds a crumb lies on the ground
const WINDUP_FUSE := 20.0         # seconds a Wind-up Decoy marches before it goes off by itself
const WINDUP_MAX_ACTIVE := 8      # wind-ups marching at once, both teams together
const WINDUP_CHASE := 10.0        # bots run after a cheese carrier (or what looks like one) this close
const POUND_COOLDOWN := 0.6       # seconds between Ground Slams that count
const SLAM_SPEED := 12.0          # Ground Slam (jump, double jump, jump again in mid-air): the drop starts at least this fast
const SLAM_GRAVITY := 1.5         # and falls this many times harder than a plain fall
const SLAM_RADIUS := 2.5          # blocks: machines this close to the landing take the splash
const SLAM_DAMAGE := 20.0         # splash damage at the centre (less towards the edge, half at the rim)
const DOUBLE_JUMP_COST := 10.0
const STAMINA_REGEN := 14.0
const SHROOM_BOOST_TIME := 6.0     # breaking a mushroom block: this many seconds of...
const SHROOM_SPEED := 1.3          # ...running speed x this...
const SHROOM_REGEN := 2.5
# Cheese relay: G tossed toward a teammate in front of you lobs it to them
const RELAY_RANGE := 16.0          # how far a teammate may be...
const RELAY_SURE := 0.96           # looking this straight at them, a block in reach doesn't get the cheese instead
const RELAY_CONE := 0.82           # ...and how close to where you look (cos of the angle: about 35 degrees)
const RELAY_ASSIST := 5.0          # how hard the cheese steers toward them in the air (a light pull, not a lock)
const RELAY_CATCH := 1.7           # the catcher's reach for a pass meant for them (0.95 for anything else)
const RELAY_AIR := 2.5             # seconds a pass stays a pass (then it's ordinary loose cheese)
const RELAY_BOOST_TIME := 1.5      # catching a pass: this many seconds of...
const RELAY_SPEED := 1.35          # ...running speed x this (on top of the carry slowdown)
const SCOUT_CATCH_TIME := 2.5      # a Scout snatching a loose cheese out of the air: this many seconds of...
const SCOUT_CATCH_SPEED := 1.25    # ...running speed x this (it doesn't stack with a Relay Boost: the bigger one counts)
const SCOUT_CATCH_STAMINA := 30.0  # ...and this much stamina back at once (up to the full bar)
const SABOTEUR_TNT_CD := 13.0      # the Saboteur's free Mobile TNT (X): seconds between throws...
const SABOTEUR_TNT_STAMINA := 20.0 # ...and the stamina each one costs
const SHROOM_BAG_COST := 25        # Mushroom Bag (gear): scrap at the workshop...
const SHROOM_BAG_MAX := 10         # ...holds this many mushrooms...
const SHROOM_BAG_START := 5        # ...comes with this many...
const SHROOM_EAT_CD := 0.6         # ...and one can be eaten every this many seconds (R) for the boost          # ...and stamina refilling x this (breaking more refreshes it, no stacking)
const SPRINT_SPEED := 1.45        # sprinting (Caps Lock, or tap L3): running speed x this
const SPRINT_STAMINA := 18.0      # stamina per second while sprinting (none refills meanwhile)
const SPRINT_RESUME := 25.0       # run dry and you can't sprint again until stamina is back to this

# ---- controls & input (docs/UI_UX_SPEC: tap vs hold, wheels, anti-spam)
const INPUT_TAP_MAX_S := 0.22        # let go before this: a tap (quick ping, repeat the last emote)
const INPUT_WHEEL_HOLD_S := 0.24     # held past this: the radial wheel opens
const INPUT_CHEESE_HOLD_S := 0.30    # L3 held this long drops / relay-passes a cheese
const RADIAL_DEADZONE := 0.35        # stick (or mouse, as a fraction of the wheel's radius) off-centre to pick a slice
const TEAM_NAME_RANGE := 20.0     # teammates' name tags show only this close (blocks); enemies need sight
const ENEMY_NAME_RANGE := 10.0    # an enemy's name tag shows only this close (and in sight): flanks stay quiet, the screen stays clear
const PING_MAX_BURST := 3            # pings allowed inside PING_WINDOW_S...
const PING_WINDOW_S := 5.0
const PING_COOLDOWN_S := 3.0         # ...then this long hoarse (a cough-squeak, no ping)
const PING_RANGE := 64.0             # how far the quick ping looks from the crosshair
const PING_PIN_TIME := 6.0           # a world pin stays this long (one per player)
const PING_ENEMY_TIME := 2.0         # "Enemy spotted!" follows its rat this long
const PING_ESCORT_TIME := 5.0        # "Need escort!" rides over the carrier this long
const BOT_ESCORT_TIME := 15.0        # a bot answering an Escort ping follows you this long
const PAD_DEVICE_DEADZONE := 0.25    # stick motion past this switches the prompts to the controller
const X_MACHINE_REACH := 4.5         # X uses a machine only when the crosshair is on one this close
const EMOTE_BONK_KNOCK := 1.25       # bonked mid-emote: knocked this much further (and confetti)
const EMOTE_CANCEL_STICK := 0.2      # stick tilt that cancels an emote
const HINT_RETIRE_USES := 2          # a just-in-time hint retires after this many successful uses
const VERB_HINT_TIME := 1.5          # a special tool's mouse verbs show this long after it's taken up
const STAMINA_FADE_S := 0.4          # the crosshair stamina arc fades out this fast once full
const BASE_SCRAP_PER_BLOCK := 2
## Scrap Race: teams race to bank a scrap goal; banked cheese raises their own scrap value.
const HURRY_POINTS := 2           # Cheese Race: the last trip (faster music, "LAST TRIP!") once a team is this close to the goal
const HURRY_SCRAP_SHARE := 0.1    # Scrap Race: ...or within this share of the scrap goal (30 of 300)
const HURRY_PITCH := 1.1          # how much faster it plays
const BEAT_GAP := 8.0             # seconds before MatchBeats says the same kind of thing again (a new leader; a winning cheese, per team)
const WINNER_MARK := true          # show the other team where the winning cheese is (false: they are only told someone has it)
const BEAT_MARK_EVERY := 1.0      # how often the other team's marker on the winning cheese moves up to it

## Cheese Express (CheeseExpress): loose cheese a contraption delivers into a base
## banks itself with bonus scrap for that team's pool:
## clamp(round(max(1, round(net_dist / EXPRESS_DIST_STEP)) x (1 + min(gizmos, CAP) x STEP)), MIN, MAX)
const EXPRESS_DIST_STEP := 8.0     # blocks of net straight-line distance per point of the distance base
const EXPRESS_GIZMO_STEP := 0.5    # multiplier each unique gizmo adds (1 = 1.5x, 2 = 2.0x, 4 = 3.0x)
const EXPRESS_GIZMO_CAP := 8       # unique gizmos that count (5.0x at most)
const EXPRESS_MIN := 2             # bonus scrap at least...
const EXPRESS_MAX := 60            # ...and at most
const EXPRESS_TRICK := 3           # unique gizmos for a TRICK SHOT callout (vault confetti)
const EXPRESS_RUBE := 5            # ...and for a RUBE GOLDBERG (plus a mini fanfare)
const EXPRESS_CANNON_SPEED := 20.0 # a loose cheese fired out of a cannon barrel
# Celestial Moon Cheese (MoonCheese): gizmo-only sky drops on top of Cheese Express
const MOON_FIRST := 45.0           # seconds into a match of the first drop...
const MOON_AFTER_SETUP := 30.0     # ...or this long after a Setup Phase ends
const MOON_EVERY := 60.0           # then a drop this often (one moon cheese a spot at most)
const MOON_WARN := 3.0             # the golden landing ring shows this long before it falls
const MOON_SOON := 20.0            # the scoreboard's Moon Cheese clock turns yellow this long before: time to set off
const MOON_SKY := 24.0             # blocks above its spot it falls from (less under a roof)
const MOON_FALL_SPEED := 14.0      # it comes down this fast (no blast)
const MOON_BIG_POINTS := 2         # the centre's Main Celestial Cheese: cheese it is worth...
const MOON_BIG_MULT := 2.0         # ...and the multiplier on its Cheese Express bonus scrap
const MOON_SIDE_POINTS := 1        # a Side Moon Cheese: cheese...
const MOON_SIDE_MULT := 1.5        # ...and Express multiplier
const MOON_BASE_CLEAR := 22.0      # a side spot is at least this far from the team's base...
const MOON_MID_CLEAR := 14.0       # ...and from the centre
const MOON_SIDE_HEIGHT := 6.0      # ...and preferably within this many blocks of the base level
const MOON_LAVA_UP := 11.0         # lava throws it back up this fast...
const MOON_LAVA_SIDE := 2.5        # ...and this much sideways
const MOON_IDLE := 30.0           # a moon cheese no gizmo has touched crumbles away this long after landing...
const MOON_FADE := 5.0            # ...fading calmly (shrinks, dims; never blinks) for the last this-many seconds (a gizmo cancels it)
const MOON_STALL := 20.0           # a moon cheese in Express State that has sat still this long (no new gizmo, not
                                   # moved MOON_STALL_MOVE) crumbles too, freeing its drop spot for the next drop
const MOON_STALL_MOVE := 0.5       # (blocks it must move to count as still travelling)
const MOON_HOT_EVERY := 1.2        # seconds between "HOT!" puffs for one rat
const MOON_BLAST_PUSH := 8.0       # a TNT blast throws a moon cheese away this fast...
const MOON_BLAST_LIFT := 7.0       # ...and up, right next to the blast...
const MOON_BLAST_FAR := 0.45       # ...down to this share of both at the blast's edge (a gentle nudge from afar)
# Capture the Cheese (CaptureSystem): steal the enemy's Giant Cheese Wheel, bring it to your pedestal
const CTC_GOAL := 3                # default captures to win (the setup page and --goal offer 1-10)
const CTC_GOAL_MAX := 10
const CTC_HAUL := [0.45, 0.65, 0.80, 0.92]   # carrier speed share with 1, 2, 3, 4+ rats hauling (the carrier counts)
const CTC_HAUL_RADIUS := 3.5       # teammates this close to the carrier help haul
const CTC_DASH := 0.5              # a wheel carrier's dash burst is this share of a normal one
const CTC_GRAB_RADIUS := 1.6       # touching a wheel: this far from its centre
const CTC_DROP_LOCK := 2.0         # a rat that drops the wheel can't pick it back up for this long
const CTC_RETURN_TIME := 20.0      # an untouched dropped wheel rolls home after this long
const CTC_STALEMATE := 45.0        # both wheels away from home this long: spotlights for good, carriers can't dash
const CTC_SHOVE_SPEED := 5.5       # Heavy Shove: forward speed of the roll...
const CTC_SHOVE_LIFT := 3.0        # ...its little hop...
const CTC_ROLL_FRICTION := 6.0     # ...and how fast it slows on the ground (about 5-6 blocks in all)
const CTC_SHOVE_LOCK := 0.8        # the shover can't catch their own shove for this long
const CTC_KNOCKS_DROP := 4         # enemy Impulse Grenade knocks on a wheel carrier that shake the wheel loose...
const CTC_KNOCK_WINDOW := 10.0     # ...inside this many seconds (the Menagerie's knock counter: MM_HITS_HOME / MM_HIT_WINDOW)
const CTC_RAIN_SCRAP := 8         # Cheese Rain in Capture the Cheese drops this much scrap instead
const CTC_PULSE := 2.5             # seconds between the carried wheel's pulsing marker
const SCRAP_GOAL := 300            # default goal (the setup page offers 50-3000)
const SCRAP_CHEESE_REF := 8        # banked cheese that adds GROWTH_BONUS to a team's scrap value (8 cheese: x2.5)
const SCRAP_BONK_SHARE := 0.5      # a bonk knocks loose this share of the scrap you haven't banked yet
const SCRAP_DROP_MIN := 4          # ...but at least this much (or all of it, if less)
const BOT_SCRAP_HAUL := 30
const BOT_CTC_INTERCEPT := 9.0      # Capture the Cheese: escorts bonk enemies this close to their carrier; raiders bonk guards near the pedestal
const BOT_GUARD_RANGE := 26.0       # bots guard a cheese of their team's that is riding gizmos home (Cheese Express) from this far
const BOT_GUARD_FOE := 9.0          # ...and go for an enemy this close to it
const BOT_GUARD_STANDOFF := 2.6     # ...else stand this far off it (a paw on the cheese would end its run)
const BOT_GUARD_STEP := 1.2         # a guard keeps to its own level: a cheese further above or below than this is watched from where it stands
const EXPRESS_STALL := 8.0          # an Express cheese that has sat still this long (no new gizmo, not moved MOON_STALL_MOVE)
                                    # is stranded: bots stop guarding it and may carry it home (the run itself never times out)
## Bots and the Moon Cheese (BotMoon, MoonPath): about half a team's bots send it home with gizmos.
const BOT_MOON_KIT := 2             # Angle Springs those bots keep in their pack (the first before gear, and belts and a catapult with it)
const BOT_MOON_POOL_KEEP := 30       # they may pay for them out of the team pool, but never draw it below this
const BOT_MOON_SHOP := 45.0          # a bot short of belts or a catapult only goes home for them from this close
const BOT_MOON_ROUTE := 8.0         # a Moon Cheese that landed further off than this: plan the walk to it
const BOT_MOON_REACT := 0.7         # seconds a bot looks at a Moon Cheese at rest before it builds (plus half the bot skill's rest)
const BOT_MOON_REACH := 4.6         # it builds from this close (eye to block; a player's own reach is DIG_REACH + 1.5)
const BOT_MOON_LEAD := 25.0         # seconds before a drop bots set off for the middle and their side spot
const BOT_REST_ALONE := 5.0          # a bot doesn't pause over a pickup (its bot_rest) with an enemy this close
const BOT_DROP_FOE := 8.0            # waiting for a drop, a bot goes and bonks an enemy this close to the spot...
const BOT_WORK_FOE := 5.0            # ...and once it has landed, one this close
const BOT_FIGHT_LOST := 3           # bonked this often in one fight, a bot has lost it...
const BOT_FIGHT_GAP := 15.0         # ...(bonks closer together than this are one fight)
const BOT_FIGHT_OFF := 12.0         # ...and goes for no carrier or loose cheese for this long
const BOT_DROP_LEAVE := 40.0        # ...nor for the middle Moon Cheese for this long, if it lost there: it takes the side one
const BOT_RELAXED_REST := 7.0        # ...but not a Relaxed one (its bot_rest), which doesn't run down the winning cheese either
const BOT_THIEF_CHASE := 45.0        # Normal and Sharp bots run down an enemy with cheese in our half from this far
const BOT_DOOR_WAIT := 15.0          # ...and hold it this long
const BOT_DOOR_OFF := 30.0           # ...then get on with the match for this long
const BOT_STOP_NEAR := 16.0          # the winning cheese this close: chase it; further off, bots head for that team's door
const BOT_MOON_CARRY := 30.0         # a bot with cheese in its paws only stops for a Moon Cheese this close
const BOT_MOON_NEARER := 15.0        # a bot this much nearer takes a Moon Cheese over from a teammate
const BOT_MOON_OURS := 20.0         # one this much nearer the other team's base than ours is let go
const BOT_MOON_SEARCH := 300        # resting places a route search looks at, at most (each up to 12 throws)...
const BOT_MOON_SLICE := 6           # ...this many throws a tick, shared by all bots (1 to 3 ms while one is looking)
const BOT_MOON_GIVE_UP := 20.0      # ...and with no way found, seconds before the bot looks at that cheese again
const BOT_MM_RESERVE := 10          # Menagerie: scrap a colony bot keeps back when it buys its own tool upgrades (repairs cost 1 each)
const BOT_MM_NEST_TIME := 70.0      # Menagerie: a colony bot sets off for a nest with at least this much of the day left
const BOT_MM_SENTRIES := 4          # Menagerie: colony bots buy sentries until the colony has this many (one on day 1, one more a day)
const BOT_MM_POOL_KEEP := 100       # Menagerie: a bot upgrading a sentry never draws the colony's shared pool below this
## Meteor Shower (a match option): timing, warning and the blast.
const METEOR_FIRST := 30.0         # seconds into the match before the first one
const METEOR_GAP_MIN := 20.0       # seconds between meteors, at random in this range
const METEOR_GAP_MAX := 45.0
const METEOR_WARN := 3.0           # seconds the red ring shows before it strikes
const METEOR_HEIGHT := 45.0        # how high above the target it appears
const METEOR_RADIUS := 3.5         # crater radius in blocks (and the bonk zone, plus a little)
const METEOR_POWER := 14.0         # dig hits at the centre of the crater (TNT is 10)
const METEOR_SCRAP := 2            # scrap blocks the meteorite leaves at the bottom
## Lava Rise (a match option)
const LAVA_RISE_START := 60.0      # seconds in: lava appears in the open air at the bottom of the map
const LAVA_RISE_STEP := 5          # blocks it climbs each minute after that (a layer at a time)
const LAVA_RISE_MAX := 30          # the highest layer: just under the base platforms (MapGenerator.GROUND - 2)
const LAVA_RISE_FLOW_CAP := 20000  # lava's flow budget with Lava Rise on (normally LiquidFlow.LAVA_CAP, 1200)
## Flash Freeze (a match option)
const FREEZE_AT := 45.0            # seconds in: every water block turns to ice
const FREEZE_WARN := 5.0           # seconds of warning before
const FREEZE_PER_TICK := 400       # blocks frozen each tick (it sweeps through in a moment)
## Fungal Outbreak (a match option)
const FUNGUS_FIRST := 30.0         # seconds in: the first giant mushroom
const FUNGUS_GAP_MIN := 20.0       # seconds between mushrooms, at random in this range
const FUNGUS_GAP_MAX := 35.0
const FUNGUS_GROW := 4.0           # seconds a mushroom takes to grow
const FUNGUS_HEIGHT_MIN := 5       # stem height
const FUNGUS_HEIGHT_MAX := 9
const FUNGUS_MAX := 30             # at most this many per match
## Cat Attack (a match option)
# Mechanical Menagerie (co-op PvE mode; MenagerieSystem). Balance knobs.
## Big Menagerie nights think in thirds: with MM_THINK_STAGGER_MIN machines or
## more, each machine decides every MM_THINK_EVERY ticks (20 Hz) while its body
## still moves every tick; Hound packs are counted every MM_PACK_EVERY s.
const MM_THINK_EVERY := 3
const MM_THINK_STAGGER_MIN := 16
const MM_PACK_EVERY := 0.25
const MM_DAY := 180.0               # seconds of daylight (gather, build, hunt spawners)
const MM_NIGHT := 120.0             # seconds of the first night (the raid); later nights grow
const MM_NIGHT_GROWTH := 15.0       # each night after that lasts this much longer
const MM_NIGHT_MAX := 420.0         # ...up to this
const MM_DAYS := 5                  # nights to survive to win (0 in settings = endless)
const MM_START_CHEESE := 12          # cheese in the colony vault at the start
const MM_GRACE_DAYS := 1            # the vault can't be emptied before this many nights have passed (starting protection)
const MM_RESPAWN := 10.0            # seconds knocked out before a downed rat is back at the colony
const EVICT_BONKS := 4             # Base Defense: defender bonks on an intruder inside your base that throw it out (the Menagerie's MM_HITS_HOME)
const EVICT_RESET := 4.0           # seconds outside that base before the count is forgotten
const EVICT_DAZE := 2.5            # seconds the evicted rat lies dazed where it fell before it is back at its own base (no fast travel home)
const MM_HITS_HOME := 4            # machine hits inside MM_HIT_WINDOW that send a rat back to base
const MM_HIT_WINDOW := 10.0         # (a rolling window, seconds)
const MM_HIT_IMMUNE := 0.7          # seconds after a hit when another can't land (no stun-locks)
const MM_EVADE := 0.45              # seconds a dash or double jump makes a rat untouchable
const MM_RETALIATE := 6.0           # seconds a machine goes after the rat that just hit it
const MM_NEST_DEFEND := 8.0         # seconds machines near a nest go after the rat that hit it
const MM_GRACE := 3.0              # seconds after respawning: machines can't hurt you, you can't hurt them
const MM_START_SCRAP := 50
const START_SCRAP := 6           # scrap each rat starts with (Cheese Race, Scrap Race, Capture the Cheese); the setup page can change it
const START_SCRAP_MAX := 500     # the Starting Scrap rule goes up to this
const MM_START_DIRT := 50          # Menagerie: dirt and stone in every rat's pack at the start
const MM_START_STONE := 20
const MM_BLAST_MAX := 120.0        # a blast (TNT, Mobile TNT, a Wind-up Decoy) hurts a machine this much at most
const MM_BLAST_BOSS := 0.75        # ...and a boss only this share of it
const MM_CANNON_DMG := 45.0        # a Scrap Cannon ball hitting a machine square on (plus its blast)
const MM_BALL_DMG := 35.0          # the Wrecking Crane ball through a machine at full swing
const MM_AUTO_SPEED := 0.7         # every machine moves at this share of its roster speed (was 0.8: the raids were a touch too quick)
const MM_LOOSE_RANGE := 10.0       # an empty-handed machine goes for loose cheese on the ground this close
const MM_INK_RANGE := 9.0          # Inkling: how far it squirts ink at a sentry
const MM_INK_SEEK := 18.0          # Inkling: how far it goes looking for a sentry to blind
const MM_INK_BLIND := 4.0          # Inkling: seconds an inked sentry can't see (jammed)
const MM_INK_CD := 6.0             # Inkling: seconds between squirts
const MM_BITE_WINDUP := 0.8        # Staplejaw Tiger: seconds of jaw wind-up before a bite (a hit stops it)
const MM_BITE_POWER := 4           # Staplejaw Tiger: dig hits a bite does to each of the 4 blocks it tears
const MM_BITE_CD := 2.5            # Staplejaw Tiger: seconds between bites
const MM_SHRED_SEEK := 24.0        # The Shredder: how far it goes after things the colony built
const MM_DEBRIS_RANGE := 12.0      # The Shredder: how far it spits debris at rats
const MM_HEAT_WINDOW := 30.0       # death heat map: a machine death warms its spot for this many seconds (fading out)
const MM_HEAT_AVOID := 0.45        # heat on a machine's way ahead that sends it round: any death there in the window (a death counts 1 fading to 0.5; 0.35 of that spills next door)
const MM_SPAWNERS := 4              # spawner nests at the start, spread round the colony; one more every dawn (up to MM_SPAWNERS_MAX)
const MM_SPAWNERS_MAX := 12
const MM_SPAWNER_HITS := 42         # dig hits to wreck a nest (x3 since v2.3: 14 was wrecked in a few seconds)
const MM_SPAWNER_SCRAP := 14        # scrap it bursts into
const MM_GUARDS := 2                # machines guarding each nest by day (one more every MM_GUARD_DAYS days, one more for 4 rats)
const MM_GUARD_DAYS := 2
const MM_GUARDS_MAX := 4
const MM_GUARD_SIGHT := 9.0         # a guard goes for a rat this close...
const MM_GUARD_LEASH := 14.0        # ...and never this far from its nest
const MM_NEST_CALL := 4.0           # hit a nest by day and it sends out another guard this often (seconds)
const MM_NEST_CALL_MAX := 5         # ...while fewer than this many are out
const MM_WAVE_BASE := 26            # automatons a night at 4 nests for one rat: base + per day, times difficulty and colony size
const MM_WAVE_PER_DAY := 8          # (each nest sends its own share: wrecking nests shrinks the raid)
const MM_LAST_NIGHT := 1.25         # the last night sends this many times as many
const MM_WAVE_PER_NEST := 0.04      # each nest past the first MM_SPAWNERS adds this share to the night's raid (not a whole share of its own)
const MM_PLAYER_SCALE := 0.1       # raid size x (1 + this x each colony rat past the first): 1 rat 1x, 4 rats 1.3x, 8 rats 1.7x
const MM_READY_DUSK := 3.0         # seconds of dusk left once the whole colony votes ready
const MM_MAX_ALIVE := 110           # hard cap on automatons at once (performance)
const MM_WRENCH_DAMAGE := 22.0
const MM_WRENCH_CD := 0.45
const MM_WRENCH_REACH := 2.4
const MM_REPAIR := 25.0             # hp a wrench whack repairs on a sentry (1 scrap)
const MM_PUMP_RANGE := 11.0
const MM_MISS_CD := 1.0             # a wrench swing or Pump Gun shot that hits nothing: this long before the next
const MM_PUMP_CD := 0.32           # (slower pumps: each one swells the machine more visibly)
const MM_PUMP_DECAY := 0.9          # seconds per pump lost when nobody is pumping
const MM_PUMP_HOLD := 1.6           # seconds since the last pump the nozzle stays attached
const MM_SENTRY_HP := 120.0
const MM_UPGRADE := [0, 75, 150]    # scrap to reach tier 2 and tier 3 (tier 1 is the workshop price, 50)
const MM_HP_MULT := 0.9            # machines' hp vs the roster table: every machine, bosses too, at 90% (nights get harder by their mix, not by hp)
const MM_HP_GROWTH := 0.04         # ...plus this much more every night
const MM_HP_GROWTH_MAX := 0.4      # ...up to this much more
const MM_WINDDOWN := 2.5           # seconds machines take to wind down at sunrise
const MM_BURST_RADIUS := 3.6       # a machine pumped till it bursts blasts the machines round it...
const MM_BURST_DMG := 50.0         # ...for this much
const MM_PUMP_BOSS := 0.25         # Iron Tom blown up full loses this share of his hp, then shrinks back
const MM_CARRY_EASE := 1.4         # Menagerie: the cheese-carrying slowdown is this much milder (rescue runs)
const MM_RAT_WINDUP := 0.9         # Clockwork Rat: seconds of visible winding up before it builds (hit it to stop it)
const MM_PUMP_DEFLATE := 3.0       # seconds a blown-up machine that survived takes to shrink back
const MM_ATTACK_CD := 1.0          # every machine waits at least this long between attacks
const MM_RAT_BUILD_CD := 0.6       # Clockwork Rat: seconds between dirt blocks it builds
## Workshop upgrades for the colony's tools (Menagerie; per rat, 3 tiers each; index 0 = not bought)
const MM_UP_COST := [25, 50, 90]                       # scrap for tier 1, 2, 3
const MM_UP_PUMP_CD := [0.32, 0.26, 0.21, 0.17]        # Pump Speed: seconds between pumps
const MM_UP_PUMP_GAIN := [1.0, 1.25, 1.5, 1.8]         # ...how much each pump swells a machine (it bursts sooner)
const MM_UP_PUMP_BOSS := [1.0, 1.2, 1.4, 1.65]         # ...and a boss blown up full loses this x MM_PUMP_BOSS of its hp
const MM_UP_BLAST_RADIUS := [3.6, 4.6, 5.6, 6.6]       # Burst Blast: a burst hits machines this far round it...
const MM_UP_BLAST_DMG := [50.0, 65.0, 80.0, 100.0]     # ...for this much (half at the edge)
const MM_UP_WRENCH_DMG := [22.0, 28.0, 35.0, 44.0]     # Wrench Swing: damage of a whack
const MM_UP_WRENCH_AOE := [0.0, 1.6, 2.3, 3.0]         # ...machines this close round the one you whack are hit too
const MM_UP_WRENCH_SPLASH := 0.7                       # ...for this share of the damage
const MM_UP_WRENCH_PUSH := [6.5, 8.0, 9.5, 11.0]       # ...and everything hit is thrown back this hard
const MM_PUMP_SLOW := 0.4          # a machine on a Pump Gun nozzle moves at this fraction of its speed
const MM_BONK_PUSH := 7.5          # a rat's bonk shoves a machine back this hard (heavier machines less; Iron Tom barely)
const MM_BONK_STUN := 1.2          # ...dazes it this long (seconds; it stands there, stars round its head)
const MM_BONK_STUN_BOSS := 0.4     # ...a boss only this long
const MM_BONK_DAMAGE := 3.0        # ...and dents it this much (a Clamper has 8 hp, a Hound 40)
const MM_DECOY_RANGE := 16.0       # a machine with empty hands goes for a Cheese Decoy or Wind-up Decoy this close
const MM_DECOY_DAZE := 3.0         # ...and a Cheese Decoy it bites into leaves it dazed this long
const MM_SIGHT := 5.0               # how close a machine notices a rat (a cheese carrier, a nest wrecker, or anyone for the hunters; Hounds x1.4)
const MM_SIGHT_KEEP := 9.0          # ...and once it is after one, how far off it keeps chasing before losing it
const MM_HAUL := 0.7                # a machine hauling cheese moves at this fraction of its speed (a Cheese Fox less slowed)
const MM_EMPTY_HUNT := 40.0         # vault empty: every machine goes for any rat this close instead
const MM_GATE_RANGE := 24.0         # approach gates: how far out from the vault the flanking routes come in
const MM_GATE_SPREAD := 40.0        # ...and the angle (degrees) between them, either side of the straight way in
const MM_LOOT_BASE := 2             # scrap a destroyed automaton drops (plus its own bonus)

const CAT_FIRST := 40.0            # seconds in: the first swipe
const CAT_GAP_MIN := 25.0          # seconds between swipes, at random in this range
const CAT_GAP_MAX := 50.0
const CAT_WARN := 3.0              # seconds the paw's shadow grows before it slams
const CAT_HEIGHT := 40.0           # how high above the target the paw starts
# Paperweight Ceiling Trap (PaperweightSystem)
const PAPERWEIGHT_DROP := 4           # blocks it can fall from its ceiling
const PAPERWEIGHT_SPEED := 14.0       # blocks a second on the way down
const PAPERWEIGHT_REST := 0.8         # seconds it lies on the floor before winding up
const PAPERWEIGHT_WIND := 10.0        # seconds it takes to wind back up to the ceiling
const PAPERWEIGHT_STUN := 1.5         # seconds a rat or machine under it lies squished flat
const PAPERWEIGHT_DMG := 40.0         # damage to a machine it lands on
# White-Out Repair Canister (thrown; DynamiteSystem + Match.whiteout_splash)
const WHITEOUT_SENTRY_REPAIR := 60.0  # hp a splash gives a battered sentry (blocks and gates are fully repaired)
# Magnet (gear)
const MAGNET_RANGE := 6.0             # blocks: loose scrap and dropped cheese fly to you, machines are tugged
const MAGNET_TIME := 0.9              # seconds the pull lasts after a press
const MAGNET_COOLDOWN := 5.0          # ...then this long to recharge
const MAGNET_PULL := 14.0             # pickups' speed toward you
const MAGNET_TUG := 7.0               # the shove a machine gets toward you (bosses half)
const MAGNET_COST := 12               # scrap at the workshop
const CAT_RADIUS := 2.6            # blocks from the middle of the paw that get squished
const CAT_LINGER := 0.8            # seconds the paw stays down before lifting away
const CAT_SQUISH := 1.5            # seconds a squished rat lies flat before going home
## Modifiers (match options that change the rules for the whole match)
const SUPER_SPRING := 1.7320508    # Super Springs: spring launch speed x this (x sqrt 3 = three times as high)
const LOW_GRAVITY := 0.4           # Low Gravity: gravity x this for rats, pickups, TNT and siege shots
const TNT_MADNESS_PRICE := 0.25    # TNT Madness: TNT and Mobile TNT cost this share of the price (at least 1)
const ROULETTE_EVERY := 120.0      # Class Roulette: seconds between everyone's class changes
const SCRAP_RUSH := 3              # Scrap Rush: scrap from each block x this
# ---- Rulez (Game Setup -> Rulez; the rules themselves and their defaults are Rulez.DEFS)
const STEAM_APP_ID := 480           # the game's Steam app id. 480 is Valve's public test app ("Spacewar"): put the real id here before a Steam release
## Camera feedback (CamFeel, scripts/actors/cam_feel.gd): looks only, each player's own screen.
const SHAKE_DECAY := 1.6            # trauma (0..1) drained a second
const SHAKE_OFFSET := 0.2           # blocks the camera moves at full trauma (the shake drawn is trauma squared)
const SHAKE_ROLL := 0.02            # radians of tilt at full trauma
const SHAKE_HZ := 11.0              # how fast the shake sways
const SHAKE_MAX_SETTING := 1.5      # the top of Settings > Camera shake (1.0 = as designed)
const FOV_PUNCH_BACK := 9.0         # how fast a field-of-view punch eases back (higher is quicker)
const FOV_PUNCH_NEAR := 0.35        # an effect this near (0..1) or nearer punches the field of view too
## What each effect does to your view: [trauma added at point-blank, field-of-view punch in degrees].
const FEEL := {
	"boom": [0.8, 6.0],             # a blast (scaled by how near and how big)
	"cat_slam": [0.7, 4.0],         # the cat's paw landing
	"impact": [0.4, 0.0],           # a meteor, a cannonball, a crane swing
	"thud": [0.4, 0.0],
	"hit": [0.3, 0.0],              # a bonk you deal or take, the block you break
	"pound": [0.45, 4.0],           # your own Ground Slam landing
	"sneezed": [0.5, 8.0],          # the Dog's sneeze throws you
	"vault_save": [0.35, 4.0],      # your Vault Save
	"clip_snap": [0.4, 8.0],        # a Binder-Clip Catapult throws you
	"launch": [0.15, 3.0],          # a spring or wall spring throws you (a fast one widens the view more)
}
const LAUNCH_FAST := 12.0           # blocks a second: a launch this fast or faster gets up to twice the field-of-view kick
## The beat of freeze on your own screen, by effect (seconds; 30-60 ms reads as weight, more as a stall).
## The camera holds (PlayerController) and so do the rat cards (Juice.frozen); no tick waits for it.
const HITSTOP := {"hit": 0.035, "break": 0.035, "pound": 0.055, "clip_snap": 0.035, "sneezed": 0.035, "vault_save": 0.035}
const HITSTOP_MAX := 0.06
## Rat cards' squash and stretch: a damped spring back to rest (RatSprite, Juice.spring).
const SQUASH_HZ := 4.5              # swings a second
const SQUASH_DAMPING := 0.5         # 1 = no overshoot; 0.5 = one small rubbery overshoot
## The optional tilt-shift over a match (Settings > Video > Diorama blur; never on Potato):
## gentler than the loading screen's, so the middle of the screen stays sharp to play in.
const DIORAMA := {"focus_half": 0.3, "ramp": 0.22, "blur_px": 3.5, "saturation": 1.05, "contrast": 1.02, "vignette": 0.14}
const RULEZ_VERSION := 2           # written into saved preset files (1: fixed levels; 2: sliders)
const FREE_GIZMO_CAP := 15         # "Free Gizmos": gizmos one rat may have standing by default (placing one more pops its oldest)
const JAM_SPREAD := 3              # Grape Jam "Contagious": it creeps on to this many more joined gizmos by default
const JAM_FLIP_TIME := 15.0        # Grape Jam "Jelly Flip": seconds a belt, elbow, angle spring or pinwheel runs backwards by default
const JAM_CHEAP_PRICE := 2         # "Cheap Grape Jam": what a Grape Jam Jar pack costs
const SUPER_SPRING_HEIGHT := 3.0   # Spring Power at "Super Springs": springs throw this many times as high
const JUMP_MIN_HEIGHT := 1.1       # whatever Gravity and Jump Height say, a rat's jump clears this many blocks (it can always hop one)
const CARRY_SPEED_MIN := 0.15      # Carry Slowdown: a carrier never drops under this share of its speed
const SETUP_SCOUT_SHARE := 0.4     # Scouts cross the setup wall this far into the Setup Phase (30 s of 75)
# Each slider rule's [lowest, highest, step] on the Rulez screen (the defaults are in Rulez.DEFS)
const RULEZ_RANGE := {
	"start_scrap": [0, START_SCRAP_MAX, 1],      # scrap
	"scrap_mult": [0.25, 10.0, 0.25],            # x scrap per block
	"price_pct": [10, 300, 5],                   # % of every Workshop price
	"free_gizmo_cap": [5, 50, 1],                # gizmos per rat
	"gizmo_hits": [1, 100, 1],                   # enemy hits to break a gizmo
	"refund_pct": [0, 200, 10],                  # % of the gizmo's price
	"jam_time": [3, 60, 1],                      # seconds
	"jam_spread": [1, 12, 1],                    # gizmos
	"jam_flip_time": [5, 60, 1],                 # seconds
	"gravity": [0.2, 2.5, 0.1],                  # x gravity
	"spring_power": [0.5, 6.0, 0.25],            # x spring height
	"jump_power": [0.75, 3.0, 0.25],             # x jump height
	"run_speed": [0.5, 2.0, 0.1],                # x walking and sprinting speed
	"carry_pct": [0, 200, 10],                   # % of the usual carrying slowdown
	"knockback": [0.25, 4.0, 0.25],              # x bonk, blast and cannonball throws
	"dig_speed": [0.5, 4.0, 0.25],               # x digging swings per second
	"block_toughness": [10, 500, 10],            # % of every block's hits
	"moon_interval": [10, 180, 5],               # seconds
	"setup_phase": [0, 300, 15],                 # seconds (0 = off)
	"setup_scrap": [0, 200, 5],                  # scrap
	"roulette_every": [30, 300, 15],             # seconds
	"event_gap": [0.2, 3.0, 0.1],                # x the gaps between Extras
}
const CHEESE_RAIN_MIN := 15.0      # Cheese Rain: seconds between drops, at random in this range
const CHEESE_RAIN_MAX := 30.0
const CHEESE_RAIN_COUNT := 2       # cheese per drop (at most)         # a bot heads home to bank once it carries this much
const GROWTH_BONUS := 1.5
const STACK_MAX := 10
const HOLD_REPEAT_DELAY := 0.3     # seconds a button is held before its action starts repeating (Pump Gun, wrench, placing blocks, chisel adds)
const HOLD_PLACE_EVERY := 0.22     # seconds between blocks placed while the button is held
const HOLD_BELT_EVERY := 0.15      # seconds between belts laid while place is held with a Conveyor (sweep the view along the floor)
const CHISEL_RATE := 4.0          # microvoxel edits per second, at most (holding the button)
const CHISEL_STAMINA := 6.0       # stamina per microvoxel carved out (outside Free Build): holding it down soon tires you
const CHISEL_TIRED_PAUSE := 1.0   # seconds before trying again when too tired to carve
const TNT_RADIUS := 2.9           # stationary TNT: blocks
const TNT_POWER := 10.0           # dig hits at the centre, falling to 0 at the radius
const DYNAMITE_RADIUS := 2.4
const DYNAMITE_POWER := 6.5
const DYNAMITE_FUSE := 3.0
const DYNAMITE_THROW_SPEED := 12.0
const DYNAMITE_MAX_ACTIVE := 16    # sticks and impulse grenades in the air at once
const IMPULSE_FUSE := 0.4         # seconds after an Impulse Grenade sticks before it goes off
const IMPULSE_FLIGHT := 2.5       # it goes off in mid-air after this long if it hits nothing
const IMPULSE_RADIUS := 4.0       # blocks it pushes things within
const IMPULSE_PUSH := 13.0       # speed it throws a rat at, right beside it (half at the edge)
const IMPULSE_LIFT := 8.0        # extra upward speed, scaled the same way
const IMPULSE_MAX_UP := 14.0     # but never faster upward than this (about 4 blocks of height)
const IMPULSE_CARRY := 0.6        # a rat hauling cheese is heavier: pushed this much as hard
const CANNON_COOLDOWN := 2.2
const CANNON_SPEED := 24.0
const CANNON_HIT := 3             # dig hits on the struck block; the six touching it take 2, the rest of the 3x3x3 take 1
const CANNON_RAT_SPEED := 36.0    # launch speed of a rat fired from a cannon's barrel (free, no scrap)
const CANNON_RAT_KNOCK := 0.6     # ...and how long it flies on momentum before steering bites again
const BARREL_MAX_CHEESE := 1      # the most cheese a rat can carry and still fit in the barrel
const CANNON_SCRAP := 2           # scrap each shot costs the gunner (free in Free Build and the playground)
const CANNON_PUSH := 13.0         # speed a direct hit throws a rat at
const CANNON_LIFT := 7.0          # and the upward part of it
const CANNON_SPLASH := 2.6        # blocks from the impact the blast still shoves rats
const DOZER_COOLDOWN := 1.0
const DOZER_HIT := 2
const MACHINE_MOVE_TIME := 0.45   # seconds per block on a conveyor
const PANTOGRAPH_MAX := 9         # blueprint edge limit, blocks

const DEFAULTS := {
	"mouse_sensitivity": 0.0025,
	"stick_sensitivity": 2.8,        # radians a second at full right-stick tilt
	"vibration": true,
	"prompt_icons": "auto",          # auto (whatever you last touched) | keyboard | controller
	"auto_sprint": false,            # on: moving forward sprints while there's stamina and your paws are empty (off: Caps Lock / L3 toggles sprint)
	"sprint_mode": "toggle",         # the Sprint key (Caps Lock): toggle (a press: on / off) | hold (sprint while held); L3 always toggles
	"invert_y": false,
	"fov": 80.0,
	"master_volume": 0.8,
	"music_volume": 0.45,
	"music_song": "",                # "" = the game chooses (title theme, match playlist, Menagerie day/night) | a path in Sfx.SONGS: that song first, everywhere
	"music_loop": false,             # on: the song that's playing repeats (off: on to the next when it ends)
	"music_shuffle": false,          # on: the next song is picked at random
	"sfx_volume": 0.9,
	"window_mode": "fullscreen",     # windowed | fullscreen (borderless) | exclusive
	"vsync": true,
	"perf_readout": false,           # the small fps / draw-call card top left (F3)
	"frame_record_auto": false,      # record every match's frame times to user://frame_logs (FrameRecorder; F4 by hand)
	"gizmo_paths": false,            # rainbow chalk paths on every placed gizmo near you (R / hold Back)
	"quick_tips": true,              # how-to notes: under the crosshair (what's in hand, how to work it) and the just-in-time hints
	"camera_shake": 1.0,             # 0..1.5: how strong screen shake and the field-of-view punch are (CamFeel)
	"diorama_blur": false,           # a soft tilt-shift at the top and bottom of the screen while playing (never on Potato)
	"reduced_motion": false,         # placed blocks and gizmos appear in place (no drop, squash or bounce; the sound stays)
	# little touches (Settings > Video): the ants...
	"desk_ants": true,               # ants on the desk beside the menus (DeskAnts)
	# ...the pencil tallies...
	"ink_tallies": true,             # strokes on gizmos that delivered (InkTallies)
	# ...your record on the title screen
	"title_record": true,            # Career.best_run, pinned beside the title buttons
	"max_fps": 0,                    # 0 = no cap
	"graphics": "lite",              # "low" (potato) | "medium" (smooth) | "lite" (papercraft lite) | "high" (papercraft): see Graphics
	"render_scale": 1.0,             # 3D resolution, 0.5..1.0 (the HUD stays sharp)
	"camera_distance": 4.0,
	"goal": 8,
	"scrap_goal": 300,               # Scrap Race (Config.SCRAP_GOAL)
	"ctc_goal": 3,                   # Capture the Cheese (Config.CTC_GOAL): captures to win
	"moon_cheese": true,             # Celestial Moon Cheese drops in Cheese Race and Scrap Race
	"map_cheese": true,              # cheese blocks in the ground (Cheese Race and Scrap Race; off = Moon Cheese only)
	"start_scrap": {},               # mode -> scrap each rat starts with (missing = start_scrap_default)
	"last_mode": "race",
	"mutators": [],                  # (before Rulez: the setup page's Extras and Modifiers; still written for older builds)
	"rulez": {},                     # the Rulez screen's last choice: only what differs from the defaults (Rulez.overrides)
	"rulez_saved": false,            # false until the Rulez are first remembered (then the old keys above are carried over once)             # the setup page's mode: race | scrap
	"team_size": 2,
	"bot_skill": 1,
	"last_class": "digger",
	"last_team": 0,
	"player_name": "",
	"hat": "",                       # Customize Rat (Hats.LIST)
	"paper_stock": "",               # Customize Rat (PaperStocks.LIST)
	"last_address": "",
	"host_lobby": true,
	"host_steam": true,
	"free_flat": false,              # Free Build setup: World (a flat build plot instead of the Map pick)
	"free_night": false,             # Free Build setup: Sky
	"free_gravity": "normal",        # Free Build setup: Gravity (Match.FREE_GRAVITY)
	"free_fly": false,               # Free Build setup: start flying              # a Steam build hosts for Steam friends (off: by address, as everywhere else)
	"tutorial_done": false,
	"tutorial_step": 0,              # Learn to Play: the step reached, picked up again next time (TutorialGuide.resume_step)
}

const WINDOW_MODES := ["windowed", "fullscreen", "exclusive"]
const GRAPHICS := ["low", "medium", "lite", "high"]
const FPS_CAPS := [0, 30, 60, 90, 120, 144, 165, 240]
const AUDIO_BUSES := ["Music", "SFX"]

var _cfg := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # (F11 works in the pause menu too)
	var err := _cfg.load(PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		Log.warn("settings.cfg unreadable (error %d); using defaults" % err)
		_cfg = ConfigFile.new()
	if int(_cfg.get_value("meta", "version", 0)) < 2 and _cfg.has_section_key("settings", "auto_sprint"):
		_cfg.erase_section_key("settings", "auto_sprint")   # (v2: Auto-Sprint is off by default; drop the old saved choice)
	_tame_saved()
	apply_audio()
	apply_display()


func _tame_saved() -> void:
	## A hand-edited or damaged file: values the settings page can't show
	## (an 80x volume, 1 fps, a preset that doesn't exist) go back in range.
	for k: String in ["master_volume", "music_volume", "sfx_volume"]:
		_tame(k, 0.0, 1.0)
	_tame("fov", 60.0, 110.0)
	_tame("render_scale", 0.5, 1.0)
	for pair: Array in [["graphics", GRAPHICS], ["window_mode", WINDOW_MODES]]:
		var key: String = pair[0]
		if _cfg.has_section_key("settings", key) and not (pair[1] as Array).has(_cfg.get_value("settings", key)):
			_cfg.erase_section_key("settings", key)   # (the default)
	_tame("max_fps", 0.0, 1000.0)
	if _cfg.has_section_key("settings", "max_fps"):
		var cap := int(_cfg.get_value("settings", "max_fps"))
		_cfg.set_value("settings", "max_fps", 0 if cap < 20 else cap)   # (your own cap may be one the page doesn't list)


func _tame(key: String, lo: float, hi: float) -> void:
	if not _cfg.has_section_key("settings", key):
		return
	var v: Variant = _cfg.get_value("settings", key)
	if not (v is float or v is int) or is_nan(float(v)):
		_cfg.erase_section_key("settings", key)
	elif float(v) < lo or float(v) > hi:
		_cfg.set_value("settings", key, clampf(float(v), lo, hi))


func _input(event: InputEvent) -> void:
	# Alt+Enter or F11: fullscreen <-> window, remembered like the setting
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not display_supported():
		return
	if k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
		get_viewport().set_input_as_handled()
		set_value("window_mode", "windowed" if String(get_value("window_mode")) != "windowed" else "fullscreen")
		save()
		apply_display()


func start_scrap_default(mode: String) -> int:
	## The usual starting scrap for a mode (the setup page's slider starts here).
	return MM_START_SCRAP if mode == "menagerie" else START_SCRAP


func get_value(key: String) -> Variant:
	return _cfg.get_value("settings", key, DEFAULTS.get(key))


signal setting_changed(key: String)


func set_value(key: String, value: Variant) -> void:
	_cfg.set_value("settings", key, value)
	setting_changed.emit(key)


func get_key(action: String, fallback: int) -> int:
	return int(_cfg.get_value("keys", action, fallback))


func set_key(action: String, keycode: int) -> void:
	_cfg.set_value("keys", action, keycode)


func get_pad(action: String) -> Array:
	## A remapped controller binding ([] = the default): ["b", button] or ["a", axis, direction].
	return _cfg.get_value("pad", action, []) as Array


func set_pad(action: String, spec: Array) -> void:
	_cfg.set_value("pad", action, spec)


func clear_pads() -> void:
	if _cfg.has_section("pad"):
		_cfg.erase_section("pad")


func clear_keys() -> void:
	if _cfg.has_section("keys"):
		_cfg.erase_section("keys")


const SETTINGS_VERSION := 2


func save() -> void:
	_cfg.set_value("meta", "version", SETTINGS_VERSION)
	var err := write_atomic(PATH, func(tmp: String) -> int: return _cfg.save(tmp))
	if err != OK:
		Log.warn("could not save settings (error %d)" % err)


static func write_atomic(path: String, writer: Callable) -> int:
	## Write to `path.tmp`, then swap it in, so a crash or power cut mid-save
	## leaves the old file intact instead of a half-written one. `writer`
	## takes the temporary path and returns an Error.
	var tmp := path + ".tmp"
	var err: int = writer.call(tmp)
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


func apply_audio() -> void:
	## Master, Music and SFX buses (Sfx routes its players to the last two).
	## They come from res://default_bus_layout.tres. Adding them here at run
	## time is only a fallback: in a browser, Godot wires buses added at run
	## time into a loop through Master, and the browser silences the loop.
	for bus: String in AUDIO_BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	_set_bus("Master", float(get_value("master_volume")))
	_set_bus("Music", float(get_value("music_volume")))
	_set_bus("SFX", float(get_value("sfx_volume")))


static func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


func _fps_cap() -> int:
	var cap := maxi(0, int(get_value("max_fps")))
	if display_supported() and not DisplayServer.window_is_focused():
		cap = BACKGROUND_FPS if cap == 0 else mini(cap, BACKGROUND_FPS)
	return cap


func _notification(what: int) -> void:
	# tabbed or clicked away: the window may be hidden, and some graphics
	# drivers then stop pacing frames, so the game would spin flat out (an
	# online host keeps running its match at this rate)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Engine.max_fps = _fps_cap()


static func display_supported() -> bool:
	## Window mode and v-sync are the platform's business on the web and
	## meaningless headless.
	return DisplayServer.get_name() != "headless" and not OS.has_feature("web")


static func window_ok(now: int, want: int) -> bool:
	## Nothing to change: it's that already, or a window you maximised.
	return now == want or (want == DisplayServer.WINDOW_MODE_WINDOWED and now == DisplayServer.WINDOW_MODE_MAXIMIZED)


const BACKGROUND_FPS := 30   # frame cap while the window is in the background


func apply_display() -> void:
	Engine.max_fps = _fps_cap()
	if is_inside_tree():
		get_tree().root.scaling_3d_scale = Graphics.render_scale()   # (the slider, capped by the Graphics level: Potato 0.75)
		get_tree().root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if not display_supported():
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(get_value("vsync")) else DisplayServer.VSYNC_DISABLED)
	var mode := String(get_value("window_mode"))
	var want := DisplayServer.WINDOW_MODE_WINDOWED
	if mode == "fullscreen":
		want = DisplayServer.WINDOW_MODE_FULLSCREEN
	elif mode == "exclusive":
		want = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if window_ok(DisplayServer.window_get_mode(), want):
		return
	DisplayServer.window_set_mode(want)
	if want == DisplayServer.WINDOW_MODE_WINDOWED:
		# back to a window: a comfortable size, centred on the screen it's on
		var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var size := Vector2i(1280, 720) if screen.size.x < 2400 else Vector2i(1920, 1080)
		size = Vector2i(mini(size.x, screen.size.x), mini(size.y, screen.size.y))
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)

# --- Transport gizmos (RubeSystem): Desk Fan, Scissor Grabber, Sticky Hand ---
const FAN_LEN := 7                 # blocks of open air a Desk Fan's stream reaches (cut short by solid ground)
const FAN_RADIUS := 0.95           # the stream is a tube this far round its middle line (1.9 blocks wide)
const FAN_CARRY := 5.0             # blocks/s anything in the stream is carried along it (cheese, rats, machines)
const FAN_CENTER := 4.0            # 1/s: how hard the stream pulls cheese to its middle line
const FAN_GRIP := 60.0             # blocks/s^2: how fast cheese takes up the stream's speed
const FAN_JUMP_OUT := 0.4          # seconds a rat that jumps in a stream is let go of (how a player gets out; rats and machines that don't jump ride it like cheese)
const FAN_GLIDE_LIFT := 7.0        # blocks/s an upward stream lifts an open Paper Airplane
const FAN_GLIDE_PUSH := 30.0       # blocks/s^2 a level stream adds to a gliding rat...
const FAN_GLIDE_MAX := 16.0        # ...up to this speed
const CLAW_NEAR := 0.5             # a Scissor Grabber's sensor zone: this far in front of its middle...
const CLAW_FAR := 2.5              # ...to this far (two blocks)
const CLAW_SIDE := 0.8             # half its width
const CLAW_LOW := -0.7             # from this far below the grabber's middle...
const CLAW_HIGH := 1.2             # ...to this far above
const CLAW_OUT := 0.12             # seconds the arm takes to shoot out
const CLAW_IN := 0.35              # seconds to fold back with the cheese
const CLAW_COOLDOWN := 0.7         # seconds before it arms again
const HAND_WHIP := 0.08            # seconds a Sticky Hand takes to slap on
const HAND_REEL := 0.3             # seconds to reel cheese in
const HAND_FLICK := 3.0            # blocks/s it tosses cheese back over the spool...
const HAND_FLICK_UP := 3.5         # ...and up
const HAND_YANK := 9.0             # blocks/s at most a rat is yanked in toward the spool (slower when it must clear the edge)...
const HAND_YANK_RISE := 0.5        # ...and up to this far above the top of the spool...
const HAND_YANK_OVER := 4.5        # ...where it is flicked on across it at this speed
const HAND_TARGET_CD := 1.5        # seconds before it can grab the same cheese or rat again
const HAND_REST := 0.3             # seconds between grabs
const LONG_HAND_REACH := 5.0       # blocks a Long Sticky Hand stretches, any way but the lane in front of it (where it puts things)
const LONG_HAND_WHIP := 0.12       # seconds it takes to slap on (any distance)
const LONG_HAND_REEL := 0.45       # seconds to reel a cheese in from the full reach (less from nearer)
const LONG_HAND_PUT := 3.5         # blocks/s it sets things down moving the way it faces...
const LONG_HAND_PUT_UP := 1.5      # ...with this little hop
const LONG_HAND_TARGET_CD := 2.5   # seconds before it can grab the same cheese again
const LONG_HAND_REST := 0.4        # seconds between grabs
const CLIP_HOLD := 1.2             # Binder-Clip Catapult: seconds it holds what it caught, tensing...
const CLIP_UP := 21.0              # ...then throws it up at this speed (blocks/s; x SUPER_SPRING under Super Springs)...
const CLIP_OUT := 9.0              # ...and forward at this
const CLIP_RESET := 0.8            # seconds before it catches again
const CLIP_HITSTOP := 0.035        # the snap: this much of a freeze on the screen of a player it throws
const HIT_HITSTOP := 0.035         # the same beat for a bonk you deal or take, your Ground Slam landing and the hit that breaks your block
# Reinforcing Tape: a strip of masking tape round a gizmo's base
const TAPE_ENEMY_MULT := 2.0      # an enemy rat or bot needs this many times the dig hits (a gizmo: GIZMO_HITS_ENEMY x this = 24)
const TAPE_BLAST_MULT := 2.5      # ...and blasts and Menagerie machines this many times the damage (a taped thing that is nobody's gizmo)
# Gizmo durability (the transport gizmos tape goes round: Blocks.tapeable).
const GIZMO_HITS_ENEMY := 12      # dig hits the other team needs on a team's gizmo (its own team: the block's usual 1-2)
const GIZMO_TAPED_BLAST := 8      # blast damage a TAPED gizmo takes before it breaks: one Mobile TNT (6 at its centre) never does it, two do, one placed TNT (10) does
# ...the three siege machines are the answer to a line of them (dig hits on a team's gizmo):
const CANNON_GIZMO_HIT := 12      # a cannonball, on the struck gizmo and every gizmo in its 3x3x3 splash
const CRANE_GIZMO_HIT := 12       # a wrecking-ball swing at CRANE_MIN_SPEED...
const CRANE_GIZMO_HIT_MAX := 16   # ...rising to this at a full swing
const DOZER_GIZMO_HIT := 8        # a Bulldozer's blade, each DOZER_COOLDOWN pulse
const GIZMO_REFUND := 1.0         # share of a gizmo's scrap price its builder gets back when the other side breaks it
# Map gizmos (MapGizmos): the gizmos an arena comes with, their anchors and levers
const MAP_ANCHOR_RESPAWN := 50.0  # s before a NEUTRAL map gizmo that was broken rebuilds itself from its anchor (45-60 keeps an arena's hook alive)
const MAP_ANCHOR_RETRY := 3.0     # s between tries when something stands in the way of that rebuild
const MAP_ANCHOR_REPAIR := 0.5    # share of the gizmo's Workshop price a rat pays to rebuild an anchor by hand (the Tinker Wrench: free)
const MAP_ANCHOR_REACH := 3.5     # blocks: how near a rat must be to rebuild an anchor or pull a lever
const MAP_LEVER_CD := 6.0         # s a sabotage lever rests after a pull
const MAP_LEVER_SCRAMBLE := 8.0   # s a lever's teleporter pair is scrambled (no trips) after a pull
# Grape Jam Jar (thrown like White-Out; ClassDefs has its price).
const JAM_RADIUS := 2.0           # blocks: gizmos and rats this near the splash are jammed
const JAM_TIME := 10.0            # s an enemy gizmo stays gummed up (one bonk from its own team wipes it off)
const JAM_PAWS_TIME := 4.0        # s a splashed enemy rat has sticky paws...
const JAM_PAWS_SPEED := 0.7       # ...running speed x this
const JAM_BREACH_PAUSE := 1.5     # s a splashed Menagerie breacher waits before it can start chewing a wall again
const JAM_PING := 6.0             # s the team-only marker stays over a jammed gizmo
const JAM_PING_GAP := 8.0         # s before the same area (JAM_PING_AREA blocks) can raise another alert
const JAM_PING_AREA := 6

# Clothespin Zip-Line (ZiplineSystem): twine between two pushpin anchors
const SANDBOX_MAX_MOBS := 40         # Free Build: machines alive at once (the Sandbox Stamp and its nests)
const SANDBOX_NEST_EVERY := 10.0     # seconds between the machines a Free Build nest sends
const EDITOR_REACH := 40.0           # the level editor: how far off a base or a spawn point can be stamped
const SANDBOX_MAX_PICKUPS := 80      # loose things on the ground before the Sandbox Stamp stops dropping more
const SANDBOX_SCRAP := 5             # scrap in a pile the Sandbox Stamp drops
const ZIP_MAX_SPAN := 28.0         # blocks of twine at most...
const ZIP_MIN_SPAN := 3.0          # ...and at least
const ZIP_MAX_LINES := 3           # clotheslines one rat may have up at once (each rides in every snapshot)...
const ZIP_MAX_LINES_FREE := 12     # ...and in Free Build, where nothing runs out
const ZIP_MAX_RISE := 0.6          # uphill: blocks up per block along the ground the spool can still pull
const ZIP_MAX_DROP := 1.6          # downhill: steeper than this is nearly a plumb line
const ZIP_SPOOL_SPEED := 6.0       # blocks/s the wind-up spool pulls a pin (flat, uphill, and the least anything goes)
const ZIP_MAX_SPEED := 16.0        # blocks/s the fastest a pin slides downhill
const ZIP_GRAVITY := 14.0          # how hard a downhill line speeds its pins up (blocks/s^2 on a plumb drop)
const ZIP_SPACING := 2.0           # blocks kept between two pins on one line
const ZIP_CATCH := 0.6             # loose cheese this near the twine is pinched...
const ZIP_ANCHOR_CATCH := 0.95     # ...or this near the Start Anchor
const ZIP_CATCH_RAT := 0.75        # a jumping rat's paws this near the twine grab a pin
const ZIP_BOARD_REACH := 2.2       # Interact hooks on from this near the Start Anchor
const ZIP_HANG := 0.55             # cheese hangs this far under the twine...
const ZIP_RAT_HANG := 1.05         # ...and a rat's feet this far
const ZIP_SWAY := 0.07             # how far dangling cheese swings to each side (blocks)
const ZIP_HANDOFF := 1.0           # blocks/s forward the End Anchor's stopper flicks cheese on with
const ZIP_HOP := 3.0               # the little hop of a rat letting go with Jump
const ZIP_RECATCH := 1.0           # seconds before the line just left can catch the same thing again
const ZIP_KNOCK := 1.5             # a shove this big (blocks/s: a blast, a shot) knocks cheese off its pin
const ZIP_PENDING := 40.0          # a lone Start Anchor is taken back after this long


# --- Vault Alarm Bell and the Vault Save (active base defence)
const BELL_REACH := 2.4            # a defender rings their own base's desk bell from this close (a bonk's reach)
const BELL_ALARM_RANGE := 12.0     # an enemy rat this near the base centre turns a ring into an alarm
const BELL_BEACON := 6.0           # ...each intruder there is marked for the team this long
const BELL_TURF_RANGE := 14.0      # ...defenders this near the base centre get Home Turf:
const BELL_TURF_SPEED := 1.2       # ...running speed x this (the biggest boost counts; they never stack)
const BELL_TURF_TIME := 2.0        # ...for this long
const BELL_COOLDOWN := 10.0        # a base's bell rests this long after an alarm (a plain ding costs nothing)
const SAVE_KNOCK := 2.0            # Vault Save: bonk a raider mid-heist and they fly this many times as far...
const SAVE_POP := 1.3              # ...and this much higher
const SAVE_SCRAP := 2              # ...and your team's pool gets this much scrap
const SAVE_HITSTOP := 0.035        # ...and the saver's view freezes this long


# --- Paper Shredder Blizzard (an Extra, OfficeEvents)
const BLIZZARD_FIRST := 40.0       # seconds into the match the first blizzard whirrs
const BLIZZARD_GAP_MIN := 45.0     # then one every this...
const BLIZZARD_GAP_MAX := 65.0     # ...to this many seconds
const BLIZZARD_WARN := 3.0         # the shredder's whirr before the snow settles
const BLIZZARD_PER_PASS := 220     # Paper Snow blocks a pass lays (at most)
const BLIZZARD_MAX := 900          # Paper Snow blocks lying about at once (at most)
const BLIZZARD_PER_TICK := 12      # drifts (a column and its 3 neighbours) settled each server tick: a pass takes about 0.5-1 s
const PAPERCLIP_CHANCE := 0.18     # a Paper Snow block broken has a stray paperclip in it this often (+1 scrap)

# --- Dog Sniff (an Extra, OfficeEvents)
const SNIFF_FIRST := 45.0          # seconds into the match of the first sniff
const SNIFF_GAP_MIN := 35.0        # then one every this...
const SNIFF_GAP_MAX := 55.0        # ...to this many seconds
const SNIFF_WARN := 2.5            # the nose lowers (and its shadow grows) this long
const SNIFF_INHALE := 2.5          # it sniffs this long
const SNIFF_SETTLE := 0.8          # after the sneeze it rises away this long
const SNIFF_RADIUS := 11.0         # it reaches things in the open this far from the spot under it
const SNIFF_TUG_EVERY := 0.25      # the sniff tugs this often...
const SNIFF_PULL := 3.0            # ...adding this much speed toward the nose each time...
const SNIFF_PULL_MAX := 9.0        # ...up to this (a dashing rat outruns it)
const SNIFF_LIFT := 1.2            # ...and a little lift off the ground
const SNIFF_HIGH := 40.0           # the nose's height above the spot while far away
const SNIFF_LOW := 4.0             # ...and while it sniffs
const SNEEZE_SPEED := 18.0         # ACHOO: everything caught flies out this fast...
const SNEEZE_POP := 8.0            # ...and up this fast (well under the 40 speed cap)
const SNEEZE_DROP_RANGE := 2.5     # a rat this near the middle drops a cheese
const SNEEZE_HITSTOP := 0.035      # rats caught in the sneeze: the view freezes this long
