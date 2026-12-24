class_name Rat
extends Node3D
## One rat: authoritative state + kinematic movement against the voxel grid.
## The same body is driven by the PlayerController or by a BotBrain through
## the "intent" fields, so humans and bots obey exactly the same rules.
## Movement is a small custom AABB solver rather than engine physics: it is
## deterministic, cheap, immune to mesh-collider rebuild hitches when terrain
## changes, and can be fast-forwarded by the headless tests.

const RADIUS := 0.3
const HEIGHT := 0.9
const GRAVITY := 24.0
const JUMP_SPEED := 8.3
const DOUBLE_JUMP_SPEED := 7.6
const DASH_SPEED := 11.25
const SPRING_SPEED := 15.5

# identity
var id := 0
var team := 0
var class_id := "digger"
var cls: Dictionary = {}
var is_bot := false
var display_name := "Rat"

# authoritative state
var vel := Vector3.ZERO
# drawing between physics ticks: the match moves rats 60 times a second, the
# screen may show 144 frames (or a 60 Hz frame that drifts against the tick);
# drawn straight at `position` the rat and the camera judder. Match._tick keeps
# where the last tick left each rat; views draw at draw_pos().
var prev_pos := Vector3.ZERO
var smooth_draw := false   # moved by this game's ticks (not by network packets): drawn in between
var yaw := 0.0
var on_floor := false
var on_ladder := false
var in_water := false
var flying := false
var stamina := 100.0
var carried := 0
var vault_cheese := 0            # Menagerie: how much of the cheese carried (a rat's, or a machine's) came out of the colony vault - lost only at a nest
var scrap := 0
var mats := {"dirt": 0, "stone": 0, "ice": 0, "obsidian": 0, "crystal": 0}
var gadgets: Dictionary = {}
var equipped := ""
var raid_t := 0.0
var evict_hits := 0               # Base Defense: defender bonks taken inside the enemy base (EVICT_BONKS = thrown out)
var evict_away := 0.0             # seconds since it left that base (EVICT_RESET forgets the count)
var evict_t := 0.0                # thrown out: seconds left lying dazed before it is sent home
var ice_t := 0.0
var kits_claimed: Dictionary = {}
var kit_taken := false   # a starter kit was handed over this match (only ever one: switching class never stacks kits)
var class_cd := 0.0
var next_class := ""   # a class picked away from base: it takes over the next time this rat is home (Match._check_next_class)
var micro_bank: Dictionary = {}   # material -> spare microvoxels (343 = one block)
var chisel_cd := 0.0
var throw_cd := 0.0
var operating := -1               # uid of the siege machine this rat controls
var gliding := false              # Paper Airplane: wings out this step (sinking slowly, sailing forward)
var glider_open := false          # Paper Airplane: open (every fall glides) or closed (a normal fall); {gear} switches
var zip := -1                     # id of the Clothespin Zip-Line this rat is riding (ZiplineSystem moves it)
var zip_until := 0.0              # (authority) match time before which no line catches this rat again
var in_barrel := -1               # uid of the cannon this rat is curled up in, waiting to be fired
var printing := 0.0               # going through a teleporter (office printer): seconds left of the trip, held still (folding into the scanner, then printed out at the exit: Config.TELE_FOLD + TELE_PRINT)
var print_exit := Vector3i.ZERO   # (authority) ...the exit it comes out of
var print_from := Vector3i.ZERO   # (authority) ...the entrance it went into
var jumps_left := 1
var gear := ""                    # the one piece of gear worn ("" or a ClassDefs.GEAR id)
var sprite: Node3D = null          # this rat's RatSprite (GameSession attaches it); null on a server with no view
var upgrades: Dictionary = {}     # Menagerie tool upgrades bought: id -> tier 1..3 (ClassDefs.UPGRADES)
var gear_cd := 0.0
var gear_t := 0.0                 # jetpack thrust time left
var lava_strikes := 0             # 1 after a first lava bounce; the next touch sends you home
var lava_reset := 0.0             # seconds until a first strike is forgiven
var lava_grace := 0.0             # no second strike while still bouncing out
var lava_home := -1.0             # >= 0: heading home in this many seconds

# timers (seconds remaining)
var dig_cd := 0.0
var bonk_cd := 0.0
var stun := 0.0
var slow := 0.0
var knock := 0.0
var shrooms := 0                  # mushrooms in the Mushroom Bag (gear)
var shroom_t := 0.0               # a mushroom boost: seconds left of faster running and stamina refill
var haul := 0.0                  # Capture the Cheese: carrying a Giant Cheese Wheel overhead, this share of full speed (0 = not carrying one)
var haul_tired := false           # ...and the stalemate spotlight is on: no dash stamina while you carry it
var relay_t := 0.0                # a Relay Boost (caught a teammate's pass): seconds left of faster running
var catch_t := 0.0                # a Scout's Midair Catch Boost: seconds left of faster running
var wheel_cell := Vector3i(-9999, 0, 0)   # the Pinwheel it is standing on (it is carried one way for the whole visit)...
var wheel_dir := Vector3.ZERO     # ...the way that is...
var wheel_spun := 0               # ...and, the step it got on, which way the blades turn (-1 left, 1 right): Match plays the spin
var jam_t := 0.0                  # sticky paws (splashed by the other team's Grape Jam Jar): seconds left of slower running
var turf_t := 0.0                 # Home Turf (your base's bell rang an alarm): seconds left of faster running
var clip_t := 0.0                 # held in a Binder-Clip Catapult's jaws: seconds left before it throws (Jump breaks free)
var clip_at := Vector3.ZERO       # ...where it holds us
var dash_t := 0.0
var dash_glide := false          # a dash's extra speed still bleeding off (fast: Config.DASH_DRAG)
var dash_cd := 0.0
var ability_cd := [0.0, 0.0]

# intent, written by the controller each tick
var wish := Vector3.ZERO
var jump_pressed := false
var jump_held := false
var down_held := false
var sprint_held := false          # wants to sprint (Ctrl, or the gamepad's L3 toggle)
var sprinting := false            # sprinting right now (presentation, and the stamina drain)
var winded := false               # ran dry while sprinting: no sprint until stamina is back to SPRINT_RESUME
var dash_pressed := false
var gear_pressed := false

# networking (see scripts/net): on the server, the peer that drives this rat
# (0 = local player or bot); on a client, true for the one rat it controls
var net_peer := 0
var is_admin := false          # a client's own rat: the server says it may use the admin panel (AdminTools)
var is_owner := false          # ...and that it gave the server's own password: it may change the Rulez
var net_local := false
var net_pre: Array = []           # server: movement state before this tick, to spot authority changes
var net_dirty := false            # server: the authority moved this remote player between ticks
var winds: Array = []             # the Desk Fans' streams (RubeSystem.winds, the same Array): see RubeSystem.wind_at
var net_kick := 0                 # server: bumped whenever the authority moved this rat itself

# presentation hooks (read by RatSprite)
var holding := -1                 # Grapple Gloves: id of the teammate we carry (-1: none)
var held_obj := ""                # Grapple Gloves: a live thing we carry instead: "tnt" (a Mobile TNT stick or Impulse Grenade) or "windup"
var held_uid := -1                # ...its uid
var held_by := -1                 # ...of the rat carrying us
var held_t := 0.0                 # seconds we've been carried
var free_presses := 0             # jump presses towards breaking free
var free_first := -100.0          # when the first of them was
var grab_charge := -1.0           # (our own game) a throw charging: 0..1, -1 when not
var gravity_scale := 1.0          # Low Gravity (Match.apply_modifiers)
var wall_pass := false            # Setup Phase: may cross the dividing wall (Scouts, from 1:00)
var spring_scale := 1.0           # Super Springs
var carry_scale := 1.0            # the Carry Slowdown rule (Match.apply_modifiers): 0 = cheese costs no speed, 1 = the usual, 2 = twice the slowdown
var jump_scale := 1.0             # the Jump Height rule: jump and double-jump speed x this
var speed_scale := 1.0            # the Run Speed rule
var dig_scale := 1.0              # the Dig Speed rule: digging swings per second x this
var scrap_held := 0               # Scrap Race: scrap mined (part of `scrap`) not yet banked at home
var hat := ""                     # cosmetic (Hats.LIST); players choose theirs, bots wear none
var stock := ""                   # cosmetic Paper Stock (PaperStocks.LIST): what the rat is cut from
var rib: Dictionary = {}          # this match's ribbon counters (Ribbons.LIST; floats, the authority counts)
var stats: Dictionary = {}        # this match's tallies for the results screen (keys: Match.STATS)
var career_base: Dictionary = {}  # the tallies when this player took the seat over (a bot's earlier haul isn't theirs)
var emote := ""                   # the results screen: the emote being played (Match.EMOTES), while emote_t > 0
var emote_t := 0.0
var anim_action := ""
var anim_action_t := 0.0
var landed_on_spring := false
var flung := false         # thrown by a gizmo (a spring of any kind, a catapult, a fan): until it lands it keeps its sideways speed in the air, exactly like a loose cheese, unless it steers
var fan_free := 0.0        # seconds left being let go of by a fan's stream (after jumping in it)
var spring_skid := false   # thrown by an Angle Spring: brake hard on landing (a short skid, not a long slide)
var gear_fired := false           # this step started a jetpack burst
var magnet_t := 0.0               # Magnet (gear): seconds of pull left after a press
var magnet_fired := false         # this step started a magnet pull (Match tugs the machines once)
var dashed := false               # this step started a dash
var jumped := false               # this step left the ground (jump, double jump, leap out of water)
var double_jumped := false        # this step was a double jump (Mechanical Menagerie: shakes off Clampers)
var winded_tries := 0             # dash or double jump pressed with too little stamina (counts up; looks only: the HUD's "out of puff" nudge)
# Mechanical Menagerie (MenagerieSystem): health against automatons, and Clampers clipped on
var mm_hits := 0                   # Mechanical Menagerie: machine hits in the last MM_HIT_WINDOW s (4 = back to base)
var mm_immune := 0.0                # ...seconds before another hit can land
var mm_evade := 0.0                 # ...seconds of a dash / double jump: untouchable
var mites := 0
static var carry_ease := 1.0         # Mechanical Menagerie: the carrying slowdown is milder (Config.MM_CARRY_EASE)
var mm_grace := 0.0                 # Mechanical Menagerie: seconds of respawn protection left
var landed_hard := false          # this step hit the ground after a long fall
var bubbles_on := false            # Bubble Shoes switched on (R)
var pool_scrap := 0                # the colony's shared scrap, which pays when your pocket can't (Menagerie)
var wants_bubble := false          # this step stepped off an edge: blow a bubble at bubble_cell
var bubble_cell := Vector3i.ZERO
var free_build := false            # Free Build: gear costs nothing
var _bubble_y := 0.0               # the level we stand at while a bubble is on its way
var _bubble_hold := 0.0
var _bubble_last := Vector3i(-1, -1, -1)
var _wall_cd := 0.0                 # a wall spring just shoved us: don't shove again at once
var shield_t := 0.0                # seconds the Rat Knight Shield stays raised
var shield_raised := false        # this step raised it
var glide_opened := false         # this step the Paper Airplane's wings came out
var pounded := false              # this step landed a Ground Slam: thumps the block below, splashes machines
var pound_cell := Vector3i.ZERO    # the block it landed on
var pound_cd := 0.0                # (authority) seconds before another pound counts
var slamming := false              # Ground Slam under way: jump, double jump, then jump again in mid-air
var _air_dj := false               # a double jump has been used since we last stood on something
var _coyote := 0.0                 # time left to jump after running off an edge (Config.COYOTE_TIME)
var _jump_buf := 0.0               # a jump pressed just before landing, kept for Config.JUMP_BUFFER
var _mantle_cd := 0.0
var mantled := false               # this step pulled itself up onto a ledge (Config.MANTLE_REACH)
var splashed_in := false          # this step dropped into water
var splashed_out := false         # this step jumped up out of water
var _was_wet := false
var _splash_cd := 0.0

var _world: VoxelWorld


func setup(world: VoxelWorld, rat_id: int, rat_team: int, rat_class: String, bot: bool) -> void:
	_world = world
	id = rat_id
	team = rat_team
	is_bot = bot
	set_class(rat_class, true)


func jump_speed() -> float:
	## How fast a jump leaves the ground: the Jump Height rule, and never so
	## little (heavy gravity, a low jump) that a rat can't hop up one block.
	return maxf(JUMP_SPEED * jump_scale, sqrt(2.0 * GRAVITY * gravity_scale * Config.JUMP_MIN_HEIGHT))


func dig_interval() -> float:
	## Seconds between digging swings: the class's share of Config.DIG_RATE
	## (Diggers swing faster). Bonks, paint and building keep the base rate.
	return 1.0 / (Config.DIG_RATE * float(cls.get("dig", 1.0)) * dig_scale)


func set_class(new_class: String, give_kit: bool) -> void:
	class_id = new_class
	cls = ClassDefs.CLASSES[new_class]
	if not bool(cls["fly"]):
		flying = false   # (only the Chisel Maestro flies, and nothing would land it)
	stamina = minf(stamina, max_stamina()) if not give_kit else max_stamina()
	if give_kit and not kits_claimed.has(new_class):
		kits_claimed[new_class] = true  # each class is offered its kit once per match...
		var kit: Dictionary = cls["kit"]
		if not kit.is_empty() and not kit_taken:
			# ...and only the first class with a kit hands it over: a Digger who turns
			# Builder gets the Builder's kit, but a Builder who then turns Saboteur gets
			# no TNT on top (stacked kits made every rat a Builder and a Saboteur at once)
			kit_taken = true
			for g: String in kit:
				gadgets[g] = maxi(int(gadgets.get(g, 0)), int(kit[g]))
			if equipped == "":
				equipped = kit.keys()[0]


func take_seat_as(new_class: String) -> void:
	## A joining player takes over a bot's seat as another class (NetServer): the
	## bot's unused starting kit goes and the player's own class kit comes, so a
	## Digger never walks in holding a Builder's gates. Still one kit a match.
	var old_kit: Dictionary = cls["kit"]
	for g: String in old_kit:
		gadgets.erase(g)
	if equipped != "" and not gadgets.has(equipped):
		equipped = ""
	kit_taken = false
	kits_claimed.clear()
	set_class(new_class, true)


func max_stamina() -> float:
	return float(cls["stamina"])


func can_glide() -> bool:
	## Paper Airplane: open, and falling through open air. Closed, it's an
	## ordinary fall. (Two states only - the gear key switches them.)
	return gear == "glider" and glider_open and not on_floor and not on_ladder and not in_water and not flying \
		and vel.y < 0.0 and gear_t <= 0.0 and stun <= 0.0 and held_by < 0 and in_barrel < 0


func glide_sink() -> float:
	var steep := float(Config.GLIDER_CHEESE_SINK[mini(carried, Config.GLIDER_CHEESE_SINK.size() - 1)])
	return Config.GLIDER_SINK * steep * gravity_scale


func _glide_steer(dt: float) -> void:
	## A glide keeps flying forward at GLIDER_SPEED at least (more if it was
	## launched faster, bleeding that off slowly) and banks toward where you look.
	var h := Vector2(vel.x, vel.z)
	var spd := maxf(h.length() - Config.GLIDER_DRAG * dt, Config.GLIDER_SPEED)
	var want := atan2(-cos(yaw), -sin(yaw))   # (the facing (-sin, -cos) as an angle in the x-z plane)
	var ang := atan2(h.y, h.x) if h.length() > 0.5 else want
	ang += clampf(wrapf(want - ang, -PI, PI), -Config.GLIDER_TURN * dt, Config.GLIDER_TURN * dt)
	vel.x = cos(ang) * spd
	vel.z = sin(ang) * spd


func up(id: String) -> int:
	## The tier (0..3) of a Menagerie tool upgrade this rat has bought.
	return int(upgrades.get(id, 0))


func hands_full() -> bool:
	## Grapple Gloves: carrying a teammate or a live hazard overhead.
	return holding >= 0 or held_obj != ""


func capacity() -> int:
	return int(cls["carry"])


func eye() -> Vector3:
	return position + Vector3(0, 0.7, 0)


static var interpolate := true   # (off only to measure the difference: tests/dev/stutter_hunt NO_SMOOTH=1)
const DRAW_SNAP := 3.0   # a jump further than this in one tick (respawn, teleporter) is drawn at once, not slid


func draw_pos() -> Vector3:
	## Where to draw this rat this frame: between the last two ticks by how far
	## the frame is into the next one (one tick behind, never ahead). Gameplay
	## always uses `position`.
	if not smooth_draw or not interpolate:
		return position
	var d := position - prev_pos
	if d.length_squared() > DRAW_SNAP * DRAW_SNAP:
		return position
	return prev_pos + d * clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)


func center() -> Vector3:
	return position + Vector3(0, HEIGHT * 0.5, 0)


func feet_cell() -> Vector3i:
	return Vector3i(floori(position.x), floori(position.y + 0.05), floori(position.z))


func play_action(action: String, time := 0.3) -> void:
	anim_action = action
	anim_action_t = time


func carry_share(share: float) -> float:
	## A carrier's share of its speed under the Carry Slowdown rule: the usual
	## slowdown (1 - share) scaled by carry_scale, never under CARRY_SPEED_MIN.
	return clampf(1.0 - (1.0 - minf(1.0, share)) * carry_scale, Config.CARRY_SPEED_MIN, 1.0)


func move_speed() -> float:
	var s := Config.BASE_SPEED * float(cls["speed"]) * speed_scale
	if carried > 0:
		s *= carry_share(float(Config.CARRY_SPEED[mini(carried, Config.CARRY_SPEED.size() - 1)]) * carry_ease)
		if shield_t > 0.0:
			s *= Config.SHIELD_CARRY_SPEED     # hauling cheese behind a raised shield
	if slow > 0.0:
		s *= 0.5
	if in_water:
		s *= float(cls["water"])
	if on_floor and _world.block_at(position + Vector3(0, 0.05, 0)) == Blocks.HIGHWAY:
		s *= 1.6
	if holding >= 0:
		s *= Config.GLOVES_CARRY_SPEED   # (a teammate overhead)
	if haul > 0.0:
		s *= haul                        # (a Giant Cheese Wheel overhead: Team Haul sets the share)
	if shroom_t > 0.0:
		s *= Config.SHROOM_SPEED          # (a mushroom boost)
	if relay_t > 0.0 or catch_t > 0.0 or turf_t > 0.0:
		# (a Relay Boost, a Scout's Midair Catch Boost or Home Turf: the biggest counts, they never stack)
		s *= maxf(maxf(Config.RELAY_SPEED if relay_t > 0.0 else 1.0, Config.SCOUT_CATCH_SPEED if catch_t > 0.0 else 1.0),
			Config.BELL_TURF_SPEED if turf_t > 0.0 else 1.0)
	if mites > 0:
		s *= 1.0 - 0.1 * mini(mites, 5)  # Clampers clipped on: up to half speed
	if jam_t > 0.0:
		s *= Config.JAM_PAWS_SPEED       # (Grape Jam on its paws)
	return s


# ---------------------------------------------------------------- simulation

func step(dt: float) -> void:
	step_timers(dt)
	_step_motion(dt)


func step_timers(dt: float) -> void:
	## Cooldowns and status timers. A networked server runs only this part
	## for a remote player's rat: that player's own game moves the body.
	dig_cd = maxf(0.0, dig_cd - dt)
	shroom_t = maxf(0.0, shroom_t - dt)
	relay_t = maxf(0.0, relay_t - dt)
	catch_t = maxf(0.0, catch_t - dt)
	turf_t = maxf(0.0, turf_t - dt)
	jam_t = maxf(0.0, jam_t - dt)
	bonk_cd = maxf(0.0, bonk_cd - dt)
	stun = maxf(0.0, stun - dt)
	magnet_t = maxf(0.0, magnet_t - dt)
	slow = maxf(0.0, slow - dt)
	knock = maxf(0.0, knock - dt)
	dash_t = maxf(0.0, dash_t - dt)
	dash_cd = maxf(0.0, dash_cd - dt)
	class_cd = maxf(0.0, class_cd - dt)
	chisel_cd = maxf(0.0, chisel_cd - dt)
	throw_cd = maxf(0.0, throw_cd - dt)
	anim_action_t = maxf(0.0, anim_action_t - dt)
	ability_cd[0] = maxf(0.0, ability_cd[0] - dt)
	ability_cd[1] = maxf(0.0, ability_cd[1] - dt)
	gear_cd = maxf(0.0, gear_cd - dt)
	pound_cd = maxf(0.0, pound_cd - dt)
	_wall_cd = maxf(0.0, _wall_cd - dt)
	shield_t = maxf(0.0, shield_t - dt)
	# An enemy sticky trap underfoot keeps you slowed. This lives here, not in
	# Match's hazards, because both the server and a remote player's own game
	# run it: they then agree on `slow`, and the server has nothing to correct.
	var under := _world.block_at(position + Vector3(0, 0.2, 0))
	if Blocks.is_sticky(under) and (0 if under == Blocks.STICKY_BLUE else 1) != team and not flying:
		slow = maxf(slow, 1.2)


func _clear_motion_events() -> void:
	## The one-step events a move reports. Each step starts them clear; the
	## step sets what happened, and Match._simulate_rat reads them straight
	## after (Match._motion_fx for the effects, pounded -> ground_pound,
	## wants_bubble -> place_bubble; online, the same go to the server).
	## A new event flag belongs here AND there.
	landed_on_spring = false
	gear_fired = false
	magnet_fired = false
	dashed = false
	jumped = false
	double_jumped = false
	mantled = false
	landed_hard = false
	pounded = false
	shield_raised = false
	glide_opened = false
	if gliding and not can_glide():
		gliding = false   # (landed or closed since last step)
	wants_bubble = false
	splashed_in = false
	splashed_out = false


func _step_motion(dt: float) -> void:
	_clear_motion_events()

	var w := wish
	w.y = 0.0
	if w.length() > 1.0:
		w = w.normalized()
	if stun > 0.0:
		w = Vector3.ZERO
		jump_pressed = false
		jump_held = false
		dash_pressed = false
		gear_pressed = false

	var body_id := _world.block_at(center())
	in_water = body_id == Blocks.WATER
	# feet in water but chest out: at the surface, able to hop onto the bank
	var wading := not in_water and _world.block_at(position + Vector3(0, 0.1, 0)) == Blocks.WATER
	on_ladder = not flying and (body_id == Blocks.LADDER or _world.block_at(position + Vector3(0, 0.1, 0)) == Blocks.LADDER)
	# (0.05 down: the block we stand on, or the conveyor belt lying in our own cell)
	var floor_id := _world.block_at(position - Vector3(0, 0.05, 0)) if on_floor else Blocks.AIR
	if wheel_cell.x != -9999 and (floori(position.x) != wheel_cell.x or floori(position.z) != wheel_cell.z or (on_floor and not Blocks.is_pinwheel(floor_id))):
		wheel_cell = Vector3i(-9999, 0, 0)   # (off the Pinwheel: the next landing is a new visit)
	var speed := move_speed()
	# sprinting: faster on your feet (and through the jump after), costs stamina
	if winded and (stamina >= Config.SPRINT_RESUME or not sprint_held):
		winded = false
	sprinting = sprint_held and not winded and not flying and not on_ladder and not in_water \
		and w.length() > 0.1 and stamina > 0.0
	if sprinting:
		speed *= Config.SPRINT_SPEED
		stamina = maxf(0.0, stamina - Config.SPRINT_STAMINA * dt)
		if stamina <= 0.0:
			winded = true
	var target := w * speed
	ice_t = 0.45 if floor_id == Blocks.ICE else maxf(0.0, ice_t - dt)

	if flying:
		vel = target * 2.2
		vel.y = (9.0 if jump_held else 0.0) - (9.0 if down_held else 0.0)
		position += vel * dt
		position.x = clampf(position.x, 0.5, VoxelWorld.SX - 0.5)
		position.z = clampf(position.z, 0.5, VoxelWorld.SZ - 0.5)
		position.y = clampf(position.y, 1.0, VoxelWorld.SY + 20.0)
		on_floor = false
		_clear_edges()
		return

	# horizontal control
	var accel := 60.0
	if knock > 0.0 or dash_t > 0.0:
		accel = 2.0
	elif ice_t > 0.0:
		accel = Config.ICE_ACCEL   # on ice, and for a moment after sliding off its end: little grip, so you glide
	elif not on_floor and not on_ladder and not in_water:
		accel = 22.0
	var under := Vector3i((position - Vector3(0, 0.05, 0)).floor())
	if not _world.jam.is_empty() and _world.jam.has(under):
		floor_id = Blocks.flipped(floor_id) if _world.flip.has(under) else Blocks.STONE   # (gummed up: it carries nothing; Jelly Flip: backwards)
	if floor_id == Blocks.STONE:
		pass
	elif Blocks.is_pinwheel(floor_id):
		target += _wheel_way(floor_id) * Config.CONVEYOR_SPEED   # (a belt across the way it faces: left, then right)
	elif Blocks.is_conveyor(floor_id):
		target += Blocks.conveyor_dir(floor_id) * Config.CONVEYOR_SPEED   # (the belt's speed is momentum you keep stepping off)
	elif Blocks.is_elbow(floor_id):
		target += Blocks.elbow_dir(floor_id) * Config.CONVEYOR_SPEED   # (a Paper-Towel Elbow steers a rat out its way, as a belt would)
	# a Desk Fan's stream (see _ride_stream: it carries rats as it carries cheese)
	var wind := Vector3.ZERO if winds.is_empty() or held_by >= 0 or in_barrel >= 0 else RubeSystem.wind_at(winds, center())
	if on_floor and not landed_on_spring:
		flung = false   # (landed: a gizmo's throw is over)
	var goal := target * (0.6 if on_ladder else 1.0)
	var hv := Vector3(vel.x, 0, vel.z)
	var pace := maxf(speed, goal.length()) + 0.5   # (walking speed and below: ordinary control)
	if knock > 0.0 or hv.length() <= pace or on_ladder or in_water:
		dash_glide = false   # (back to pace, or launched by something else since: that keeps its own glide)
	if wind != Vector3.ZERO and fan_free <= 0.0 and not on_ladder and not in_water and goal.length() < 0.1:
		pass   # riding a fan's stream and not steering: the stream sets its speed (below), as it does a cheese's
	elif flung and not on_floor and not on_ladder and not in_water and dash_t <= 0.0 and (goal.length() < 0.1 or knock > 0.0):
		pass   # thrown by a gizmo and not steering: it keeps its sideways speed, like a loose cheese does
	elif ice_t > 0.0 and on_floor and goal.length() < 0.1 and knock <= 0.0 and dash_t <= 0.0:
		hv = hv.move_toward(Vector3.ZERO, Config.ICE_GLIDE * dt)   # let go on ice, at any speed: you keep gliding, as a loose cheese does
	elif ice_t > 0.0 and not on_floor and goal.length() < 0.1 and knock <= 0.0 and dash_t <= 0.0 and hv.length() <= pace + 0.01:
		hv = hv.move_toward(Vector3.ZERO, Config.ICE_GLIDE * dt)   # (just off its end: still gliding)
	elif hv.length() > pace + 0.01 and not on_ladder and not in_water:   # (the margin: a slide that has bled down to `pace` hands back to ordinary grip, not stuck there by rounding)
		# faster than a rat can run (thrown, dashed, sprung, off a highway or a
		# belt): only the extra speed bleeds off, gradually, instead of being
		# cancelled; steering still bends the path a little
		var drag := Config.MOMENTUM_GROUND_DRAG if on_floor else Config.MOMENTUM_AIR_DRAG
		if dash_glide and dash_t <= 0.0:
			drag = maxf(drag, Config.DASH_DRAG)   # a dash is a burst, not a glide
		var turn := 1.5
		if ice_t > 0.0:
			drag *= Config.ICE_DRAG   # ice barely slows a slide
			turn = Config.ICE_TURN
		elif spring_skid and on_floor:
			drag = maxf(drag, Config.ANGLE_SPRING_SKID)   # landing from an Angle Spring throw: a short skid
		var keep := maxf(pace, hv.length() - drag * dt)
		var aim := goal.normalized() if goal.length() > 0.1 else hv.normalized()
		hv = hv.normalized().slerp(aim, minf(1.0, turn * dt)) * keep
	else:
		hv = hv.move_toward(goal, accel * dt)
	vel.x = hv.x
	vel.z = hv.z
	if spring_skid and on_floor and hv.length() <= pace:
		spring_skid = false   # (skid over: back to ordinary running)
	if gliding and wind.y < 0.5:   # (in an upward stream the wings only lift: ordinary steering, so you can ride it straight up)
		_glide_steer(dt)
		if wind != Vector3.ZERO:
			# a Paper Airplane in a level stream: blown along it, well past gliding speed
			var along := vel.dot(wind)
			if along < Config.FAN_GLIDE_MAX:
				var add := minf(Config.FAN_GLIDE_PUSH * dt, Config.FAN_GLIDE_MAX - along)
				vel.x += wind.x * add
				vel.z += wind.z * add

	# vertical control
	if on_ladder:
		vel.y = 0.0
		if jump_held:
			vel.y = 4.2
		elif down_held:
			vel.y = -4.2
		jumps_left = 1
	elif in_water:
		vel.y = move_toward(vel.y, 3.6 if jump_held else -2.0, 20.0 * dt)
		jumps_left = 1
		if jump_pressed and _world.block_at(position + Vector3(0, HEIGHT + 0.3, 0)) != Blocks.WATER:
			vel.y = JUMP_SPEED      # kick off just under the surface
	else:
		vel.y -= GRAVITY * gravity_scale * dt
		# coyote time: a moment after running off an edge still counts as standing
		var grounded := on_floor or (_coyote > 0.0 and vel.y <= 0.0 and not _air_dj)
		if wading and (jump_pressed or jump_held) and vel.y < 3.7:
			vel.y = jump_speed()      # leap out of the water instead of bobbing at the surface
			jumps_left = 1
			jumped = true
		elif jump_pressed or (_jump_buf > 0.0 and on_floor):
			if grounded:
				vel.y = jump_speed()
				jumps_left = 1
				on_floor = false
				jumped = true
				_coyote = 0.0
				_jump_buf = 0.0
			elif jumps_left > 0 and stamina >= Config.DOUBLE_JUMP_COST:
				vel.y = DOUBLE_JUMP_SPEED * jump_scale
				jumps_left -= 1
				double_jumped = true
				stamina -= Config.DOUBLE_JUMP_COST
				jumped = true
				_air_dj = true
			elif _air_dj and not slamming and not flying:
				# Ground Slam: the third press after a double jump drives us straight down
				slamming = true
				vel.y = minf(vel.y, -Config.SLAM_SPEED)
				play_action("jump", 0.3)
			else:
				if jumps_left > 0 and stamina < Config.DOUBLE_JUMP_COST:
					winded_tries += 1   # (no double jump: out of puff; looks only)
				_jump_buf = Config.JUMP_BUFFER   # (nothing to do in the air: jump the moment we land)
		_mantle(w, dt)
		if slamming:
			vel.y -= GRAVITY * gravity_scale * (Config.SLAM_GRAVITY - 1.0) * dt   # (a slam falls faster than a fall)
		vel.y = maxf(vel.y, -Config.MAX_FALL_SPEED)
	var was_gliding := gliding
	gliding = can_glide() and not slamming   # (a slam keeps the wings shut)
	glide_opened = gliding and not was_gliding
	if gliding:
		# wings out: the fall is caught and held to a slow sink (steeper with cheese)
		var sink := glide_sink()
		if vel.y < -sink:
			vel.y = minf(-sink, vel.y + (GRAVITY * gravity_scale + Config.GLIDER_CATCH) * dt)   # (lift beats gravity, then eases the fall in)
	# a Desk Fan's stream. An open Paper Airplane rides it its own way (lifted
	# up a shaft; blown fast along a level one, see above). Anything else in
	# it - a rat, a bot, a machine - is carried exactly as a loose cheese is
	# (RubeSystem.carry_at: along it at FAN_CARRY, drawn to its middle line,
	# no gravity), so a contraption treats them all alike. Jumping lets go of
	# it for FAN_JUMP_OUT, which is how a player climbs out.
	if jumped:
		fan_free = Config.FAN_JUMP_OUT
	fan_free = maxf(0.0, fan_free - dt)
	var wings := gear == "glider" and glider_open and gear_t <= 0.0 and stun <= 0.0
	if wind.y > 0.5 and wings and not on_floor and not on_ladder and not in_water and not slamming:
		vel.y = move_toward(vel.y, Config.FAN_GLIDE_LIFT, (GRAVITY * gravity_scale + 30.0) * dt)
		gliding = true
	elif wind != Vector3.ZERO and not gliding and fan_free <= 0.0 and not on_ladder and not in_water and not slamming:
		var carry: Variant = RubeSystem.carry_at(winds, center())
		if carry != null:
			if goal.length() < 0.1:
				vel = vel.move_toward(carry, Config.FAN_GRIP * dt)   # (after gravity: the stream takes it all back)
			else:
				# steering: only pushed along the stream, not held to its middle, so a
				# player can always walk or climb out of one sideways
				var along := vel.dot(wind)
				vel += wind * (move_toward(along, Config.FAN_CARRY, Config.FAN_GRIP * dt) - along)
			flung = true   # (and out of the end it flies on like the cheese does)

	# dash: a burst along the wish direction (or facing when standing still)
	# gear: the jetpack lifts you for a moment, then needs to cool down
	if gear_pressed and gear == "jetpack" and gear_cd <= 0.0:
		gear_t = Config.JETPACK_TIME
		gear_cd = Config.JETPACK_TIME + Config.JETPACK_COOLDOWN
		gear_fired = true
		play_action("jump", Config.JETPACK_TIME)
	if gear_pressed and gear == "magnet" and gear_cd <= 0.0:
		# the Magnet: a pull that Match carries out (pickups fly in, machines are tugged)
		magnet_t = Config.MAGNET_TIME
		gear_cd = Config.MAGNET_TIME + Config.MAGNET_COOLDOWN
		magnet_fired = true
		play_action("use", 0.3)
	if gear_pressed and gear == "bubbles":
		bubbles_on = not bubbles_on
	if gear_pressed and gear == "glider":
		glider_open = not glider_open
		gliding = gliding and glider_open   # (closed mid-air: a fall from now on)
	elif gear != "glider":
		glider_open = false   # (bought fresh, it starts closed)
	if gear_pressed and gear == "shield" and gear_cd <= 0.0:
		shield_t = Config.SHIELD_TIME
		gear_cd = Config.SHIELD_TIME + Config.SHIELD_COOLDOWN
		shield_raised = true
		play_action("use", 0.3)
	if gear_t > 0.0:
		gear_t = maxf(0.0, gear_t - dt)
		vel.y = maxf(vel.y, Config.JETPACK_LIFT * (Config.JETPACK_CARRY if carried > 0 else 1.0))
		slamming = false        # a jetpack flight is no slam
		_air_dj = false
		on_ladder = false
		jumps_left = 1

	var dash_cost := Config.DASH_CARRY_COST if carried > 0 or haul > 0.0 else Config.DASH_COST
	if haul > 0.0 and haul_tired:
		stamina = 0.0   # (Capture the Cheese stalemate: a wheel carrier can't dash)
	if dash_pressed and dash_cd <= 0.0 and stamina < dash_cost:
		winded_tries += 1   # (no dash: out of puff; looks only, changes nothing below)
	if dash_pressed and dash_cd <= 0.0 and stamina >= dash_cost:
		var dir := w.normalized() if w.length() > 0.1 else Vector3(-sin(yaw), 0, -cos(yaw))
		# hauling cheese: a weaker burst the more you carry, and it costs more
		var burst := DASH_SPEED * carry_share(float(Config.DASH_CARRY[mini(carried, Config.DASH_CARRY.size() - 1)]))
		if haul > 0.0:
			burst *= Config.CTC_DASH   # (a Giant Cheese Wheel: a weak shuffle of a dash)
		# additive: the burst goes on top of the speed you already have (whatever
		# part of it runs the other way is lost, so a dash can still turn you)
		var along := maxf(0.0, Vector3(vel.x, 0, vel.z).dot(dir)) * Config.DASH_KEEP
		vel.x = dir.x * (along + burst)
		vel.z = dir.z * (along + burst)
		vel.y = maxf(vel.y, 2.5)
		stamina -= dash_cost
		dash_t = 0.16
		dash_cd = 0.6
		spring_skid = false
		dash_glide = true
		dashed = true
	elif dash_t <= 0.0 and not sprinting:
		stamina = minf(max_stamina(), stamina + Config.STAMINA_REGEN * dt * (Config.SHROOM_REGEN if shroom_t > 0.0 else 1.0))

	var flat := Vector3(vel.x, 0, vel.z)
	if flat.length() > Config.MAX_RUN_SPEED:
		flat = flat.normalized() * Config.MAX_RUN_SPEED   # (and _move steps at most 0.3 of a block at a time: no tunnelling)
		vel.x = flat.x
		vel.z = flat.z
	_coyote = Config.COYOTE_TIME if on_floor else maxf(0.0, _coyote - dt)
	_jump_buf = maxf(0.0, _jump_buf - dt)
	var motion := vel * dt
	var was_airborne := not on_floor
	var fall_speed := vel.y
	var y_before := position.y
	_move(motion)
	var edge := half_width() + 0.01   # (the edge of the map goes all the way up; a hair inside it, or rounding stands us on the outside)
	position.x = clampf(position.x, edge, VoxelWorld.SX - edge)
	position.z = clampf(position.z, edge, VoxelWorld.SZ - edge)
	_bubble_check(not was_airborne, y_before, dt)
	if was_airborne and on_floor and fall_speed < -11.0:
		landed_hard = true
	_pound_check(was_airborne)
	_splash_check(fall_speed, dt)
	_spring_sides()
	_clear_edges()


func half_width() -> float:
	return RADIUS


func _mantle(w: Vector3, dt: float) -> void:
	## Mantle: jumping at a wall with jump held, a ledge just out of reach
	## (up to Config.MANTLE_REACH above the feet) pulls us up and over it.
	## Never after a double jump, so the rise stays inside anti-cheat's
	## JUMP_RISE (a jump of 1.4 plus a reach of 1.2 and a lip of 0.25).
	_mantle_cd = maxf(0.0, _mantle_cd - dt)
	if on_floor or not jump_held or _air_dj or slamming or knock > 0.0 or _mantle_cd > 0.0 \
			or haul > 0.0 or gear_t > 0.0 or vel.y > Config.MANTLE_MAX_RISE or w.length() < 0.5:
		return
	var dir := w.normalized()
	var top := ledge_ahead(dir)
	if top < 0.0:
		return
	vel.y = maxf(vel.y, sqrt(2.0 * GRAVITY * gravity_scale * (top - position.y + Config.MANTLE_LIP)))
	var along := Vector3(vel.x, 0, vel.z).dot(dir)
	if along < Config.MANTLE_PUSH:
		vel.x += dir.x * (Config.MANTLE_PUSH - along)
		vel.z += dir.z * (Config.MANTLE_PUSH - along)
	_mantle_cd = Config.MANTLE_CD
	mantled = true
	play_action("jump", 0.25)


func ledge_ahead(dir: Vector3) -> float:
	## The height of a ledge right in front of us we could pull ourselves onto:
	## a solid block whose top is 0.3..MANTLE_REACH above our feet, with room
	## to stand on it and headroom above us on the way up. -1 when there is none.
	var front := position + dir * (RADIUS + 0.35)
	for k in range(floori(position.y + 0.3), floori(position.y + Config.MANTLE_REACH) + 1):
		var rise := float(k) - position.y
		if rise <= 0.3 or rise > Config.MANTLE_REACH:
			continue
		if not Blocks.solid_for(_world.get_block(floori(front.x), k - 1, floori(front.z)), team):
			continue
		if blocked_at(Vector3(position.x, float(k) + 0.02, position.z)):
			return -1.0   # (a ceiling over our heads: no room to climb)
		if blocked_at(Vector3(front.x, float(k) + 0.02, front.z)):
			continue      # (no room to stand on that ledge)
		return float(k)
	return -1.0


func _bubble_check(was_on_floor: bool, y_before: float, dt: float) -> void:
	## Bubble Shoes: stepping off an edge (not jumping, not already falling)
	## asks for a bubble under our feet and holds us level until it is there.
	## Online the server makes the bubble, so we hold for a moment while it
	## arrives; if it never does (no scrap), we fall after all.
	_bubble_hold = maxf(0.0, _bubble_hold - dt)
	if on_floor:
		_bubble_last = Vector3i(-1, -1, -1)    # real ground: any cell may be asked for again
		return
	if not bubbles_on or gear != "bubbles" or in_water or on_ladder or flying or jumped or vel.y > 0.0:
		return
	var holding := _bubble_hold > 0.0 and absf(position.y - _bubble_y) < 0.6
	if not was_on_floor and not holding:
		return            # a jump or a drop already under way: the shoes only catch a step off an edge
	var level := _bubble_y if holding else y_before
	var cell := Vector3i(floori(position.x), floori(level + 0.01) - 1, floori(position.z))
	if _world.get_cell(cell) != Blocks.AIR:
		return
	if cell == _bubble_last and not holding:
		return            # we asked for this one and it never came (refused): fall after all
	if cell != _bubble_last:
		if not free_build and scrap + pool_scrap < Config.BUBBLE_COST:
			return        # out of scrap: an ordinary step off the edge, and down we go
		wants_bubble = true
		bubble_cell = cell
		_bubble_last = cell
		_bubble_hold = 0.3
		if net_local and not free_build:
			scrap = maxi(0, scrap - Config.BUBBLE_COST)   # online: count it now; the server's tally follows
	_bubble_y = level
	position.y = level
	vel.y = 0.0
	on_floor = true


func _pound_check(was_airborne: bool) -> void:
	## Ground Slam: a slam (the third jump press, after a double jump) that
	## lands on a block thumps it like a dig; Match adds the splash on
	## machines. Ladders, water, springs and flights call it off. Standing on
	## anything ends the slam and spends the double jump's slam chance.
	if flying or on_ladder or in_water or landed_on_spring:
		slamming = false
		_air_dj = false
		return
	if not on_floor:
		return
	if slamming and was_airborne:
		pounded = true
		pound_cell = Vector3i(floori(position.x), floori(position.y - 0.1), floori(position.z))
	slamming = false
	_air_dj = false


func _splash_check(fall_speed: float, dt: float) -> void:
	## Feet going into water from a drop, or leaping up out of it: a splash.
	## Bobbing at the surface or wading in from the bank makes none.
	var wet := _world.block_at(position + Vector3(0, 0.1, 0)) == Blocks.WATER
	_splash_cd = maxf(0.0, _splash_cd - dt)
	if wet != _was_wet and _splash_cd <= 0.0 and not flying:
		if wet and fall_speed < -4.0:
			splashed_in = true
		elif not wet and vel.y > 3.0:
			splashed_out = true
		if splashed_in or splashed_out:
			_splash_cd = 0.4
	_was_wet = wet


func _spring_sides() -> void:
	## A wall spring shoves anyone beside one of its four side faces (north,
	## south, east or west: never across a corner), standing or not, hard and
	## straight out from that face. (A plain spring only bounces rats that
	## land on top of it: see _move.)
	if flying:
		return
	var f := feet_cell()
	if _wall_cd <= 0.0:
		for dy in 2:
			for side: Vector3i in Blocks.SIDES:
				var w := f + Vector3i(side.x, dy, side.z)
				if _world.live(w) != Blocks.WALL_SPRING:
					continue
				vel = wall_kick(Vector3(-side.x, 0, -side.z))   # straight out of the face we are beside
				flung = true
				knock = 0.35
				on_floor = false
				landed_on_spring = true
				_wall_cd = 0.5
				spring_skid = false   # (a wall spring's shove is its own: no skid braking on it)
				return


func _clear_edges() -> void:
	jump_pressed = false
	dash_pressed = false
	gear_pressed = false


func _move(motion: Vector3) -> void:
	if blocked():
		unstick()
	var steps := maxi(1, ceili(motion.length() / 0.3))
	var part := motion / float(steps)
	var grounded := on_floor
	on_floor = false
	for i in steps:
		# Y
		var old := position.y
		position.y += part.y
		if blocked():
			position.y = _settle(1, old, position.y)
			if part.y <= 0.0:
				on_floor = true
				grounded = true
				var pad := _world.live_at(position - Vector3(0, 0.1, 0))   # (a jammed spring is just a block)
				if Blocks.is_angle_spring(pad):
					# up and out, toward the edge it was aimed at when it was placed
					vel = angle_launch(Blocks.angle_spring_dir(pad), spring_scale)
					# thrown from the middle of the spring, where its chalk path starts
					position.x = floorf(position.x) + 0.5
					position.z = floorf(position.z) + 0.5
					flung = true
					part.x = 0.0
					part.z = 0.0
					knock = maxf(knock, 0.3)   # (a moment without steering, so the throw carries)
					landed_on_spring = true
					spring_skid = true
					on_floor = false
					jumps_left = 1
				elif pad == Blocks.SPRING:
					vel.y = spring_launch(spring_scale)
					flung = true
					landed_on_spring = true
					on_floor = false
					jumps_left = 1
				else:
					vel.y = 0.0
					jumps_left = 1
			else:
				vel.y = 0.0
			part.y = 0.0
		# X then Z, each with a small-step climb of up to four microvoxels
		for axis: int in [0, 2]:
			if part[axis] == 0.0:
				continue
			old = position[axis]
			position[axis] += part[axis]
			if not blocked():
				continue
			if grounded and vel.y <= 0.5 and _step_up():
				continue
			var dir := signf(part[axis])
			if flung and vel.y <= 0.5 and _onto_spring(axis, dir):
				continue
			position[axis] = _settle(axis, old, position[axis])
			var probe := position
			probe[axis] += dir * (RADIUS + 0.12)
			if _world.live_at(probe + Vector3(0, 0.25, 0)) == Blocks.WALL_SPRING or _world.live_at(probe + Vector3(0, 0.75, 0)) == Blocks.WALL_SPRING:
				var push := Vector3.ZERO
				push[axis] = -dir
				vel = wall_kick(push)   # (run into its face: batted straight back out, the same kick as beside it)
				flung = true
				knock = 0.35
				landed_on_spring = true
			else:
				vel[axis] = 0.0
			part[axis] = 0.0


static func angle_launch(out: Vector3, scale := 1.0) -> Vector3:
	## An Angle Spring's throw for anything that lands on it (rat, bot,
	## machine, loose cheese): up, and out toward the edge it was aimed at.
	## Always the same throw, whatever speed the thing arrived with, so it
	## flies the chalk path (GizmoArcs) and a chain of springs stays in step.
	return out * Config.ANGLE_SPRING_OUT + Vector3(0, Config.ANGLE_SPRING_UP * scale, 0)


static func wall_kick(push: Vector3) -> Vector3:
	## A Wall Spring's kick for anything beside or running into one of its
	## faces (rat, bot, machine, loose cheese): straight out of the face
	## (`push`) with a small hop. Always the same kick, whatever speed the
	## thing arrived with.
	return Vector3(push.x * Config.WALL_SPRING_SPEED, Config.WALL_SPRING_HOP, push.z * Config.WALL_SPRING_SPEED)


static func spring_launch(scale := 1.0) -> float:
	## A Spring's bounce: always the same height (x Super Springs), however
	## fast the thing fell or ran onto it.
	return SPRING_SPEED * scale


func _settle(axis: int, good: float, bad: float) -> float:
	## Bisect between the last free position and the blocked one, so the body
	## comes to rest flush against full blocks and carved microvoxels alike.
	for i in 8:
		var mid := (good + bad) * 0.5
		position[axis] = mid
		if blocked():
			bad = mid
		else:
			good = mid
	return good


func _step_up() -> bool:
	## Automatic climb over ledges up to four microvoxels (4/7 of a block).
	# (first, just onto a conveyor belt: in a tunnel one block tall there is no room for more)
	if not blocked_at(position + Vector3(0, Blocks.BELT_H + 0.005, 0)):
		position.y += Blocks.BELT_H + 0.005
		return true
	for k in range(1, 5):
		var lift := float(k) / float(Blocks.MICRO) + 0.01
		if not blocked_at(position + Vector3(0, lift, 0)):
			position.y += lift
			return true
	return false


func _wheel_way(bid: int) -> Vector3:
	## Standing on a Pinwheel: the way it carries this rat. Chosen the step
	## the rat gets on (to the left of the way the Pinwheel faces, the next
	## visitor to the right: VoxelWorld.wheel_flip) and kept until it is off.
	var cell := Vector3i((position - Vector3(0, 0.05, 0)).floor())
	if wheel_cell != cell:
		wheel_cell = cell
		var right := bool(_world.wheel_flip.get(cell, false))
		wheel_dir = Blocks.pinwheel_way(bid, right)
		if id != GizmoArcs.GHOST_ID:   # (a chalk-path ghost only looks: it never uses up a turn)
			_world.wheel_flip[cell] = not right
			wheel_spun = 1 if right else -1
	return wheel_dir


func _onto_spring(axis: int, dir: float) -> bool:
	## Thrown by a gizmo into the side of a Spring or an Angle Spring: up onto
	## the middle of it, the way loose cheese goes (Match._onto_spring), so a
	## spring set where a chalk path lands catches a rat as it catches cheese.
	## Called with the rat already moved into the block along `axis`.
	var front := position + Vector3(0, 0.05, 0)
	front[axis] += dir * RADIUS
	var c := Vector3i(front.floor())
	var id := _world.live(c)
	if id != Blocks.SPRING and not Blocks.is_angle_spring(id):
		return false
	var on_top := Vector3(c.x + 0.5, c.y + 1.001, c.z + 0.5)
	if blocked_at(on_top):
		return false   # (something on top of it: it's just a wall)
	position = on_top
	return true


func blocked() -> bool:
	return blocked_at(position)


func blocked_at(p: Vector3) -> bool:
	var mn := Vector3(p.x - RADIUS, p.y + 0.001, p.z - RADIUS)
	var mx := Vector3(p.x + RADIUS, p.y + HEIGHT - 0.001, p.z + RADIUS)
	if _world.barrier_x >= 0 and not wall_pass and mx.x > _world.barrier_x and mn.x < _world.barrier_x + 2:
		return true   # the Setup Phase wall, at any height (even above the top of the world)
	var layered := not _world.gates.is_empty()
	var x0 := floori(mn.x)
	var x1 := floori(mx.x)
	var y0 := floori(mn.y)
	var z0 := floori(mn.z)
	var z1 := floori(mx.z)
	if not layered and team >= 0 and team <= 1 and x0 >= 0 and y0 >= 0 and z0 >= 0 and x1 < VoxelWorld.SX and z1 < VoxelWorld.SZ:
		# the usual case, straight from the grid: the same answer as the walk below, without its four calls a cell
		var data := _world.data
		var hits := Blocks.body_hits(team)
		for y in range(y0, mini(floori(mx.y), VoxelWorld.SY - 1) + 1):
			for z in range(z0, z1 + 1):
				var row := VoxelWorld.SX * (z + VoxelWorld.SZ * y)
				for x in range(x0, x1 + 1):
					var hit := hits[data[row + x]]
					if hit == 0:
						continue
					if hit == 2:
						if mn.y < float(y) + Blocks.BELT_H:
							return true
						continue
					if hit == 3 and wall_pass:
						continue
					if _world.micro_flag[row + x] != 1 or _world.micro_box_hit(Vector3i(x, y, z), mn, mx):
						return true
		return false
	for y in range(floori(mn.y), floori(mx.y) + 1):
		for z in range(floori(mn.z), floori(mx.z) + 1):
			for x in range(floori(mn.x), floori(mx.x) + 1):
				if layered and int(_world.gates.get(Vector3i(x, y, z), team)) != team:
					return true   # the other team's gate, with a gadget inside it
				var bid := _world.get_block(x, y, z)
				if Blocks.is_strip(bid) and not (layered and _world.gates.has(Vector3i(x, y, z))):
					if mn.y < float(y) + Blocks.BELT_H:
						return true   # (the belt: a thin strip on the floor of its cell)
					continue
				if not Blocks.solid_for(bid, team) or (bid == Blocks.SETUP_WALL and wall_pass):
					continue
				var c := Vector3i(x, y, z)
				if not _world.has_micro(c) or _world.micro_box_hit(c, mn, mx):
					return true
	return false


func overlaps_cell(c: Vector3i) -> bool:
	return c.x + 1 > position.x - RADIUS and c.x < position.x + RADIUS \
		and c.z + 1 > position.z - RADIUS and c.z < position.z + RADIUS \
		and c.y + 1 > position.y + 0.001 and c.y < position.y + HEIGHT


func unstick() -> void:
	## Safety net: terrain appeared where we stand (someone built there, or our
	## game heard about a block a moment late). Step to the nearest free spot:
	## up onto the new block, or a little to one side. Only when none of those
	## is free, rise to the first free spot above (in a tunnel under a hill
	## that could be the hilltop, so it's the last resort).
	if not blocked():
		return
	# a conveyor belt laid in our own cell: just stand on it
	var belt_top := floorf(position.y + 0.02) + Blocks.BELT_H + 0.005
	if belt_top > position.y and belt_top - position.y < 0.2 and not blocked_at(Vector3(position.x, belt_top, position.z)):
		position.y = belt_top
		return
	var base := position
	var onto := floorf(base.y) + 1.0 - base.y   # stand on top of the block at our feet
	var best := Vector3.INF
	for off: Vector3 in UNSTICK_STEPS:
		var o := Vector3(off.x, onto if off.y > 0.5 else (onto + 1.0 if off.y > 1.5 else 0.0), off.z)
		if o.length() < best.length() and not blocked_at(base + o):
			best = o
	if best.is_finite():
		position = base + best
		return
	var tries := 0
	while blocked() and tries < 60:
		position.y = floorf(position.y) + 1.0
		tries += 1


## unstick() candidates: x / z sideways, y = 0 (same height), 1 (onto the
## block at our feet) or 2 (one higher still). The nearest free one wins.
const UNSTICK_STEPS := [
	Vector3(0, 1, 0), Vector3(0, 2, 0),
	Vector3(0.4, 0, 0), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4), Vector3(0, 0, -0.4),
	Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8),
	Vector3(0.6, 0, 0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, -0.6),
	Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2),
	Vector3(0.8, 1, 0), Vector3(-0.8, 1, 0), Vector3(0, 1, 0.8), Vector3(0, 1, -0.8),
]
