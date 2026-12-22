class_name PaperweightSystem
extends RefCounted
## Paperweight Ceiling Traps: a glass paperweight hung under a ceiling block
## (Blocks.PAPERWEIGHT_BLUE / _RED). When an enemy rat (a player or a bot of
## the other team) or a Menagerie machine walks under it, it drops - swiftly,
## up to Config.PAPERWEIGHT_DROP blocks, to the first floor below - and
## squishes whatever it lands on flat, the Cat Attack way: a rat is stunned
## PAPERWEIGHT_STUN s and (in PvP) drops one cheese; a machine takes
## PAPERWEIGHT_DMG and is stunned the same. It rests on the floor a moment,
## then clicks and whirs back up to the ceiling over PAPERWEIGHT_WIND s and
## waits again. The authority runs it; replicas get the weights' positions
## in snapshots (snapshot / apply) and keep the list from the block grid.

enum { ARMED, DROP, REST, WIND }


class Weight:
	var cell := Vector3i.ZERO       # the ceiling cell the weight hangs in (its block)
	var team := 0                   # whose trap (its own team walks under it safely)
	var state := ARMED
	var drop := 0.0                 # how far below the cell it hangs now (blocks)
	var fall_to := 0.0              # how far it falls this time
	var t := 0.0                    # the rest / wind timer
	var hit: Dictionary = {}        # rat ids squished this drop (once each)
	var owner := -1                 # the rat that hung it (its kills)
	var drops := 0                  # times it has come down (PAPERWEIGHT_USES: then it is spent)


var m: Match
var list: Dictionary = {}           # cell -> Weight


func _init(p_match: Match) -> void:
	m = p_match
	m.world.block_changed.connect(on_block_changed)


func on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if Blocks.is_paperweight(new_id):
		if not list.has(cell) or old_id != new_id:
			var w := Weight.new()
			w.cell = cell
			w.team = Blocks.trap_team(new_id)
			list[cell] = w
	elif list.has(cell):
		list.erase(cell)


func index_world() -> void:
	## Every paperweight already in the terrain (a loaded map, a joined game).
	list.clear()
	for id: int in [Blocks.PAPERWEIGHT_BLUE, Blocks.PAPERWEIGHT_RED]:
		for c: Vector3i in m.find_blocks(id):
			on_block_changed(c, Blocks.AIR, id)


func set_owner(cell: Vector3i, rat_id: int) -> void:
	if list.has(cell):
		(list[cell] as Weight).owner = rat_id


func step(dt: float) -> void:
	if list.is_empty() or m.over:
		return
	for w: Weight in list.values():
		match w.state:
			ARMED:
				if _someone_under(w) != null:
					_release(w)
			DROP:
				var before := w.drop
				w.drop = minf(w.fall_to, w.drop + Config.PAPERWEIGHT_SPEED * dt)
				_squish_passed(w, before)
				if w.drop >= w.fall_to:
					w.state = REST
					w.t = Config.PAPERWEIGHT_REST
					m.fx.emit("paperweight_land", Vector3(w.cell) + Vector3(0.5, 0.5 - w.drop, 0.5), null)
			REST:
				w.t -= dt
				if w.t <= 0.0:
					if w.drops >= Config.PAPERWEIGHT_USES and not m.menagerie.on:
						# spent: it falls away instead of winding back up (a block change, so every game follows)
						m.fx.emit("break", Vector3(w.cell), m.world.get_cell(w.cell))
						m.world.set_block(w.cell, Blocks.AIR)
						continue
					w.state = WIND
					w.t = Config.PAPERWEIGHT_WIND
					m.fx.emit("paperweight_wind", Vector3(w.cell) + Vector3(0.5, 0.5 - w.drop, 0.5), Config.PAPERWEIGHT_WIND)
			WIND:
				w.t -= dt
				w.drop = w.fall_to * clampf(w.t / Config.PAPERWEIGHT_WIND, 0.0, 1.0)
				if w.t <= 0.0:
					w.drop = 0.0
					w.state = ARMED
					w.hit.clear()


func weight_at(w: Weight) -> Vector3:
	## The centre of the weight now.
	return Vector3(w.cell) + Vector3(0.5, 0.5 - w.drop, 0.5)


# ---------------------------------------------------------------- the drop

func _victims(w: Weight) -> Array[Rat]:
	## Every rat or machine standing in the column under the weight, within
	## its reach, and not already squished this drop. Its own team walks
	## under it freely; machines (team 2) never do.
	var out: Array[Rat] = []
	var reach := float(Config.PAPERWEIGHT_DROP)
	for r in m.rats:
		if r.team == w.team or r.flying or r.stun > 0.0 or w.hit.has(r.id):
			continue
		if _under(w, r, reach):
			out.append(r)
	if m.menagerie.live():
		for a in m.menagerie.autos:
			if a.hp <= 0.0 or a.held_by >= 0 or w.hit.has(a.id):
				continue
			if _under(w, a, reach):
				out.append(a)
	return out


static func _head(r: Rat) -> float:
	## Top of a rat or machine: machines carry their own height, rats share one.
	return r.position.y + (r.body_h if r is Automaton else Rat.HEIGHT)


func _under(w: Weight, r: Rat, reach: float) -> bool:
	if floori(r.position.x) != w.cell.x or floori(r.position.z) != w.cell.z:
		return false
	var head := _head(r)
	return head <= w.cell.y + 1.0 and head > w.cell.y - reach


func _someone_under(w: Weight) -> Rat:
	for r in _victims(w):
		if _clear_between(w, r):
			return r
	return null


func _clear_between(w: Weight, r: Rat) -> bool:
	## Nothing solid between the weight and the head below it.
	var top := floori(_head(r))
	for y in range(top + 1, w.cell.y):
		if m.world.get_cell(Vector3i(w.cell.x, y, w.cell.z)) != Blocks.AIR:
			return false
	return true


func _release(w: Weight) -> void:
	w.state = DROP
	w.drops += 1
	w.hit.clear()
	# it falls to the first floor below, at most PAPERWEIGHT_DROP blocks
	w.fall_to = float(Config.PAPERWEIGHT_DROP)
	for k in range(1, Config.PAPERWEIGHT_DROP + 1):
		var c := w.cell + Vector3i(0, -k, 0)
		if not VoxelWorld.in_bounds(c) or Blocks.SOLID[m.world.get_cell(c)] == 1:
			w.fall_to = float(k - 1)
			break
	w.fall_to = maxf(w.fall_to, 0.5)
	m.fx.emit("paperweight_drop", weight_at(w), null)


func _squish_passed(w: Weight, before: float) -> void:
	## Whoever the weight's underside passed on the way down this step.
	var bottom := float(w.cell.y) - w.drop          # the weight's underside now (it fills its cell when hung)
	var bottom_before := float(w.cell.y) - before
	for r in _victims(w):
		var head := _head(r)
		if head >= bottom - 0.05 and head <= bottom_before + 0.5:
			_squish(w, r)


func _squish(w: Weight, r: Rat) -> void:
	w.hit[r.id] = true
	var placer := m.rat_by_id(w.owner)
	if r is Automaton:
		var a := r as Automaton
		a.stun = maxf(a.stun, Config.PAPERWEIGHT_STUN)
		a.vel = Vector3(0, minf(a.vel.y, 0.0), 0)
		m.menagerie.damage_auto(a, Config.PAPERWEIGHT_DMG, placer)
		m.fx.emit("paperweight_hit", a.center(), a.kind)
		return
	r.stun = maxf(r.stun, Config.PAPERWEIGHT_STUN)
	r.vel = Vector3(0, minf(r.vel.y, 0.0), 0)
	if not m.menagerie.on:
		m.knock_loose(r)   # (one cheese, or the Giant Wheel, squished loose)
	m.fx.emit("squish", r.position, r.id)     # (the Cat Attack's flat squish: the sprite lies flat)
	m.got_you(r, "Paperweight!", "look up: they hang under ceilings")
	m.fx.emit("paperweight_hit", r.center(), "rat")
	if placer != null:
		m.tally(placer, "traps")


# ---------------------------------------------------------------- online

func snapshot() -> Array:
	var out: Array = []
	for w: Weight in list.values():
		if w.state != ARMED:
			out.append([w.cell, w.state, snappedf(w.drop, 0.01), w.fall_to])
	return out


func apply(raw: Variant) -> void:
	## A replica: the weights that are moving. Every weight not named is
	## armed, hanging at its ceiling.
	if not (raw is Array):
		return
	var named := {}
	for e: Variant in raw:
		if not (e is Array) or (e as Array).size() < 4:
			continue
		var cell: Vector3i = e[0]
		named[cell] = true
		var w: Weight = list.get(cell)
		if w == null:
			continue
		w.state = int(e[1])
		w.drop = float(e[2])
		w.fall_to = float(e[3])
	for w: Weight in list.values():
		if not named.has(w.cell):
			w.state = ARMED
			w.drop = 0.0
