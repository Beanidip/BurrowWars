class_name Automaton
extends Rat
## A Mechanical Menagerie automaton: a clockwork animal toy. It is a Rat
## body underneath, so it moves by exactly the same voxel physics: gravity,
## step-ups, springs, conveyors, ladders, water, sticky pads, pitfalls. What
## differs is its size, its speed and who drives it (MenagerieSystem's AI,
## never a controller). Automatons are not in Match.rats; MenagerieSystem
## owns them, and players' games get them in snapshots.
##
## Team 2: the colony's gates and Team Blocks stop them; pitfalls drop them.

const TEAM := 2

var uid := 0
var kind := "hound"
var def: Dictionary = {}
var hp := 40.0                       # (machines have hp; colony rats don't)
var max_hp := 40.0
var body_r := 0.3
var body_h := 0.9
var nest := Vector3i(-1, -1, -1)    # the nest it came from (a Cheese Fox runs back there)
var guard := false                  # by day: it guards its nest (at dusk it joins the raid)
var attack_cd := 0.0
var skill_cd := 0.0                 # its special ability (leap, web, slam, jam pulse...)
var state := ""                     # what it is doing, for the view: "", "charge", "leap", "slam", "carry", "ink", "windup", "bite", "shred", "dig"
var state_t := 0.0
var target_rat := -1
var pumps := 0.0                    # Pump Gun: how inflated it is (bursts at pumps_needed())
var pump_idle := 0.0                # seconds since the last pump
var glued := 0.0                    # seconds of glue left (slower)
var pinned := 0.0                   # seconds left stapled to the spot by a Stapler Sentry (it is stunned as long; the view draws the staple)
var detour_goal := Vector3.ZERO     # a way round a death hot spot (see MenagerieSystem._reroute)
var detour_goal_t := 0.0
var reroute_t := 0.0
var flank := -1                     # which approach gate it is making for before going in (-1: straight for the vault)
var flank_off := 0.0                # seconds it has been off that gate's field (gives up the flank after a while)
var winding := 0.0                  # sunrise: seconds left winding down (then it is gone)
var build_t := 0.0                  # Clockwork Rat: seconds of winding up left before it builds
var build_kind := ""                # "step", "bridge" or "pillar"
var build_cell := Vector3i(-1, -1, -1)
var deflate_t := 0.0                # blown up by the Pump Gun and survived: seconds left shrinking back
var build_cd := 0.0                 # Clockwork Rat: seconds before it can build another dirt block
var pillar := Vector3i(-1, -1, -1)  # Clockwork Rat: the cell it jumped out of, to fill with dirt under itself
var detour := Vector3.ZERO          # a sidestep it is trying after being stuck a while
var detour_t := 0.0
var stuck_t := 0.0                  # seconds it has wanted to move and not got anywhere
var _last_pos := Vector3.ZERO
var carrying := false               # hauling stolen cheese back to a nest (cheese > 0)
var cheese := 0                     # how many cheese it has grabbed from the vault
var grab_t := 0.0                   # seconds spent prising cheese out of the vault
var rage := false                   # Iron Tom below half health
var pack := 0                       # Hounds: pack-mates nearby (speed bonus)
var provoked_by := -1               # the rat that just hit it with a tool (it retaliates)
var provoked_t := -99.0             # (match time)
var last_by := -1                   # the last rat (or rat's sentry, trap, TNT...) to hurt it: who gets the kill
var last_hit := 0.0                 # seconds since it was last hurt (for the view's flash)
var mites_on := -1                  # Clampers: the rat (id) it is clipped onto, -1 none
var bite_t := 0.0                   # Staplejaw Tiger: seconds of jaw wind-up left before it bites
var bite_dir := Vector3.ZERO        # (which way it is biting)
var shred_t := 0.0                  # The Shredder: seconds to its next mouthful
var prey_goal: Variant = null       # The Shredder: the colony's nearest build it is making for
var prey_at := -99.0                # (match time that was looked up)
var thrown_by := -1                 # Grapple Gloves: the rat that threw it (-1: not flying)
var thrown_t := 0.0                 # ...seconds it has been flying


func setup_auto(world: VoxelWorld, p_uid: int, p_kind: String) -> void:
	setup(world, 100000 + p_uid, TEAM, "scout", true)
	uid = p_uid
	kind = p_kind
	def = MenagerieSystem.ROSTER[p_kind]
	max_hp = float(def["hp"])
	hp = max_hp
	body_r = float(def.get("r", 0.3))
	body_h = float(def.get("h", 0.9))
	display_name = String(def["name"])
	_last_pos = position


func is_boss() -> bool:
	return bool(def.get("boss", false))


func is_light() -> bool:
	## Lightweight: a staple pins it (Hounds, Pouncer Cats, Cheese Foxes,
	## Clampers, Inklings, Clockwork Rats); the breachers and bosses are too heavy.
	return body_r <= 0.31 and not is_boss()


func carry_cap() -> int:
	## How much cheese it can hold: one at a time (Clampers none).
	return int(def.get("carry", 1))


func pumps_needed() -> float:
	## Heavier machines take more pumps to blow up (by their roster hp, not
	## tonight's toughness); Iron Tom takes 19 for each quarter of his hp.
	return 19.0 if is_boss() else 2.0 + ceilf(float(def["hp"]) / 25.0)


func pumped() -> bool:
	## On a Pump Gun nozzle, or blown up and shrinking back: slowed right
	## down (bosses shrug it off).
	return pumps > 0.0 and not is_boss()


func center() -> Vector3:
	return position + Vector3(0, body_h * 0.5, 0)


func eye() -> Vector3:
	return position + Vector3(0, body_h * 0.8, 0)


func move_speed() -> float:
	var s := Config.BASE_SPEED * float(def["speed"]) * Config.MM_AUTO_SPEED
	if glued > 0.0:
		s *= 0.45
	if pumped():
		s *= Config.MM_PUMP_SLOW
	if slow > 0.0:
		s *= 0.5
	if in_water:
		s *= 0.6
	if pack > 0:
		s *= 1.0 + 0.12 * minf(pack, 3)
	if rage:
		s *= 1.4
	if state == "charge":
		s *= 2.3
	elif state == "flee":
		s *= 1.6
	if cheese > 0:
		s *= float(def.get("haul", Config.MM_HAUL))   # (weighed down by the loot; a Cheese Fox the least)
	return s


func blocked_at(p: Vector3) -> bool:
	## The Rat test with this body's own size. Team Blocks and the colony's
	## gates are walls to an automaton; pitfalls are thin air.
	var mn := Vector3(p.x - body_r, p.y + 0.001, p.z - body_r)
	var mx := Vector3(p.x + body_r, p.y + body_h - 0.001, p.z + body_r)
	var x0 := floori(mn.x)
	var x1 := floori(mx.x)
	var y0 := floori(mn.y)
	var z0 := floori(mn.z)
	var z1 := floori(mx.z)
	var layered := not _world.gates.is_empty()
	if x0 >= 0 and y0 >= 0 and z0 >= 0 and x1 < VoxelWorld.SX and z1 < VoxelWorld.SZ:
		# straight from the grid (as Rat.blocked_at): the same answer as the walk below, without its calls for each cell
		var data := _world.data
		var hits := MenagerieSystem.body_hits()
		for y in range(y0, mini(floori(mx.y), VoxelWorld.SY - 1) + 1):
			for z in range(z0, z1 + 1):
				var row := VoxelWorld.SX * (z + VoxelWorld.SZ * y)
				for x in range(x0, x1 + 1):
					if layered and _world.gates.has(Vector3i(x, y, z)):
						return true   # (a gate with a gadget in it is still a gate)
					if hits[data[row + x]] == 0:
						continue
					if _world.micro_flag[row + x] != 1 or _world.micro_box_hit(Vector3i(x, y, z), mn, mx):
						return true
		return false
	for y in range(floori(mn.y), floori(mx.y) + 1):
		for z in range(floori(mn.z), floori(mx.z) + 1):
			for x in range(floori(mn.x), floori(mx.x) + 1):
				if layered and _world.gates.has(Vector3i(x, y, z)):
					return true
				var bid := _world.get_block(x, y, z)
				if not MenagerieSystem.solid_to_autos(bid):
					continue
				var c := Vector3i(x, y, z)
				if not _world.has_micro(c) or _world.micro_box_hit(c, mn, mx):
					return true
	return false


func overlaps_cell(c: Vector3i) -> bool:
	return c.x + 1 > position.x - body_r and c.x < position.x + body_r \
		and c.z + 1 > position.z - body_r and c.z < position.z + body_r \
		and c.y + 1 > position.y + 0.001 and c.y < position.y + body_h


func tick_status(dt: float) -> void:
	attack_cd = maxf(0.0, attack_cd - dt)
	skill_cd = maxf(0.0, skill_cd - dt)
	glued = maxf(0.0, glued - dt)
	pinned = maxf(0.0, pinned - dt)
	last_hit += dt
	if state_t > 0.0:
		state_t -= dt
		if state_t <= 0.0 and state != "carry":
			state = ""
	var moved := Vector2(position.x - _last_pos.x, position.z - _last_pos.z).length()
	if Vector2(wish.x, wish.z).length() > 0.2 and moved < 0.6 * dt * move_speed() * 0.25:
		stuck_t += dt
	else:
		stuck_t = maxf(0.0, stuck_t - dt * 2.0)
	_last_pos = position


func half_width() -> float:
	return body_r
