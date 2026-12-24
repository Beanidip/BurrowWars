class_name SetupPhase
## The Setup Phase modifier: the match opens with SETUP_TIME seconds of
## building, and every rat is handed SETUP_STIPEND scrap so it can start
## laying highways, springs and traps at once instead of mining first. A gray wall, two blocks thick down the middle of the map from
## the bedrock to the sky (and an invisible barrier above that), keeps the
## teams on their own halves; it can't be dug, blasted or built through. No
## cheese exists until it ends, so there's nothing to score or raid: teams
## lay highways, conveyors, springs and traps.
##
## From SETUP_SCOUT_AT seconds in, Scouts can walk through the wall (any
## number of them). During setup a Scout can't bonk anyone, but can place
## traps on the enemy side; those get a "Trap!" marker the defenders can see.
## The first enemy Scout across sets off an alarm for that team. Defenders
## who bonk an enemy Scout on their side make it drop its whole inventory and
## sends it home. Scouts may stay behind enemy lines when setup ends.
##
## The last SETUP_COUNTDOWN seconds count down on screen with a tick each;
## at zero a buzzer, the wall goes (the ground it replaced comes back), the
## cheese appears, and the normal rules start.
##
## The authority runs it; players' games get the time left in snapshots and
## the wall and cheese as ordinary block changes.

var m: Match
var active := false
var left := 0.0                   # seconds of setup left
var alarmed := [false, false]     # (authority) each team's alarm has gone off
var _wall := PackedByteArray()   # (authority) what the wall replaced, to put back
var _carved := {}                 # (authority) cell -> the carving of a chiselled block the wall replaced
var _cheese: Array[Vector3i] = [] # (authority) where the cheese goes when setup ends
var _ticked := -1
var _paid := {}                   # (authority) rat id -> true: had its setup scrap


func _init(p_match: Match) -> void:
	m = p_match


func enabled() -> bool:
	return m.has_mutator("setup_phase") and not m.free_mode


static func x0() -> int:
	## The wall is two blocks thick: x0 and x0 + 1, either side of the middle.
	return MapGenerator.HALF - 1


static func side(pos: Vector3) -> int:
	## Which team's half a point is on.
	return 0 if pos.x < MapGenerator.HALF else 1


func elapsed() -> float:
	return m.setup_time() - left


func scouts_cross() -> bool:
	return active and elapsed() >= m.setup_scout_at()


func begin() -> void:
	## (authority, while the match is being set up, before anything is drawn)
	active = true
	left = m.setup_time()
	m.world.barrier_x = x0()
	var w := m.world
	# no cheese until the wall comes down: each one waits disguised as the
	# ground around it (so nothing gives its spot away). This comes first, so
	# cheese in the wall's columns ends up inside the wall, not as a hole in it
	_cheese.assign(w.cheese_cells.keys())
	for c: Vector3i in _cheese:
		var fill := disguise(c)
		w.set_raw(c.x, c.y, c.z, fill)
	w.cheese_cells.clear()
	_wall = PackedByteArray()
	_carved.clear()
	for c: Vector3i in w.micro.keys():
		if c.x == x0() or c.x == x0() + 1:
			_carved[c] = (w.micro[c] as PackedByteArray).duplicate()
			w.clear_micro(c)
	for y in range(1, VoxelWorld.SY):
		for z in VoxelWorld.SZ:
			for x in range(x0(), x0() + 2):
				_wall.append(w.get_block(x, y, z))
				w.set_raw(x, y, z, Blocks.SETUP_WALL)
	for r in m.rats:
		kit(r)


func disguise(c: Vector3i) -> int:
	## The ground a cheese hides as: the most common natural block around it.
	var counts := {}
	for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
		var id := m.world.get_cell(c + n)
		if id in [Blocks.DIRT, Blocks.GRASS, Blocks.STONE, Blocks.OBSIDIAN, Blocks.BRICK, Blocks.ICE]:
			counts[id] = int(counts.get(id, 0)) + 1
	var best := Blocks.STONE
	var most := 0
	for id: int in counts:
		if int(counts[id]) > most:
			most = int(counts[id])
			best = id
	return best


func kit(r: Rat) -> void:
	## Every rat gets the setup scrap once (a rat joining during setup too);
	## bots also get a few highways, conveyors and springs to build with.
	if active and not m.replica and not _paid.has(r.id):
		_paid[r.id] = true
		r.scrap += m.setup_scrap()   # (spending money: never counts as banked in a Scrap Race)
	if active and r.is_bot:
		for g: String in Config.SETUP_BOT_KIT:
			r.gadgets[g] = maxi(int(r.gadgets.get(g, 0)), int(Config.SETUP_BOT_KIT[g]))


func step(dt: float) -> void:
	## (authority)
	if not active:
		return
	left = maxf(0.0, left - dt)
	var secs := ceili(left)
	if secs <= Config.SETUP_COUNTDOWN and secs != _ticked and left > 0.0:
		_ticked = secs
		m.fx.emit("setup_tick", Vector3.ZERO, secs)
	for r in m.rats:
		var here := side(r.position)
		if r.class_id == "scout" and here != r.team and not alarmed[here]:
			alarmed[here] = true
			m.fx.emit("scout_alarm", r.position, here)
			m.toast.emit("ALERT! An enemy Scout has crossed onto our side - bonk it to send it home!", here)
	if left <= 0.0:
		finish()


func finish() -> void:
	if active and m.rec != null:
		m.rec.phase(ReplayLog.PH_SETUP_DROP, x0())   # (the replay: the setup wall drops)
	active = false
	left = 0.0
	m.world.barrier_x = -1
	var w := m.world
	var kept := _marks()
	var i := 0
	for y in range(1, VoxelWorld.SY):
		for z in VoxelWorld.SZ:
			for x in range(x0(), x0() + 2):
				if i < _wall.size() and w.get_block(x, y, z) == Blocks.SETUP_WALL:
					var c := Vector3i(x, y, z)
					w.set_block(c, _wall[i])
					if _carved.has(c):
						w.set_shape(c, _wall[i], _carved[c])
				i += 1
	_wall = PackedByteArray()
	_carved.clear()
	_marks_back(kept)
	# every cheese comes back, whatever was dug, built or poured there meanwhile
	for c: Vector3i in _cheese:
		if not MapGenerator.in_any_base(c, 0.5):
			w.set_block(c, Blocks.CHEESE)
	_cheese.clear()
	m.mapg.wall_down(x0())
	for r in m.rats:
		if r.blocked():
			r.unstick()   # (standing where a stretch of ground came back)
	# the Scouts' "Trap!" markers were for the setup only: they go with the wall
	for k in range(m.markers.size() - 1, -1, -1):
		if String(m.markers[k].get("text", "")) == "Trap!":
			m.markers.remove_at(k)
	m.fx.emit("setup_end", Vector3.ZERO, null)
	m.toast.emit("GO! The wall is down%s. Normal rules from now on!" % (" - the cheese is out there" if m.map_cheese() and not m.capture.on and not m.menagerie.on else ""), -1)


func _marks() -> Dictionary:
	## Whose the blocks inside the wall are (a saved map's printers, gizmos,
	## tape): putting a block back wipes that, as if it were newly built.
	var out := {}
	for k: String in KEPT:
		var of := {}
		var d: Dictionary = m.get(k)
		for c: Vector3i in d:
			if c.x == x0() or c.x == x0() + 1:
				of[c] = d[c]
		out[k] = of
	out["tele_in"] = m.tele_in.duplicate()
	out["tele_out"] = m.tele_out.duplicate()
	return out


func _marks_back(kept: Dictionary) -> void:
	for k: String in KEPT:
		(m.get(k) as Dictionary).merge(kept[k], true)
	for k: String in ["tele_in", "tele_out"]:
		(m.get(k) as Dictionary).merge(kept[k])
	m.reinforced_ver += 1


const KEPT := ["tele_owner", "tele_charge", "gizmo_team", "gizmo_owner", "trap_owner", "trap_placer", "placed_team", "reinforced", "abandoned"]


func apply_remote(seconds: float) -> void:
	## A player's game: the time left, from the server.
	left = seconds
	active = seconds > 0.0
	m.world.barrier_x = x0() if active else -1


# ---------------------------------------------------------------- rules during setup

func bonk_rule(rat: Rat, target: Rat) -> String:
	## "" for a normal bonk, "setup" for a defender catching an enemy Scout,
	## "no" for a bonk setup doesn't allow.
	if not active:
		return ""
	if rat.class_id == "scout":
		return "no"   # Scouts can't attack during setup
	if target.class_id == "scout" and target.team != rat.team and side(target.position) == rat.team:
		return "setup"
	return "no"


func catch_scout(rat: Rat, scout: Rat) -> void:
	## (authority) A defender bonked an enemy Scout on their side: everything
	## it carries falls where it stood (gadgets too), and it goes home.
	m.siege.release(scout)
	m.release_grip(scout)
	var caught_at := scout.position
	m.drop_everything(scout, true)
	m.send_home(scout)
	m.fx.emit("bonk", caught_at, null)
	m.tally(rat, "bonks")
	m.tally(scout, "bonked")


func on_trap_placed(rat: Rat, cell: Vector3i) -> void:
	## A Scout's trap on the enemy half: the defenders see it marked.
	if active and side(Vector3(cell) + Vector3(0.5, 0, 0.5)) != rat.team:
		m.markers.append({"pos": Vector3(cell) + Vector3(0.5, 1.3, 0.5), "text": "Trap!", "team": 1 - rat.team,
			"ttl": 9999.0, "cell": cell})


func on_block_changed(cell: Vector3i) -> void:
	## A marked trap that's gone takes its marker with it.
	for i in range(m.markers.size() - 1, -1, -1):
		if m.markers[i].get("cell") == cell:
			m.markers.remove_at(i)


func teleport_ok(from: Vector3i, to: Vector3i) -> bool:
	## During setup a teleporter can't carry anyone across the wall.
	return not active or side(Vector3(from)) == side(Vector3(to))
