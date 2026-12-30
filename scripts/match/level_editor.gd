class_name LevelEditor
## Free Build's level editor: what turns a build into a map to play on.
##
## The pieces are Sandbox Stamp items (Sandbox: base_blue, spawn_red...), so
## they are held, aimed and used like everything else, online too; the panel
## (LevelEditorPanel, F8) picks them and holds the rest: named maps, Red or
## Blue gizmos, mirroring, undo, the map check and a test match.
## Where the bases and spawn points are is MapLayout's.
##
## Everything here is the authority's. Swapping the whole grid (mirror, undo,
## a new or loaded map) is offline only: players online never get a new grid.

const TEST_MAP := "user://editor/test.bwmap"     # what a test match plays (outside My Maps)
const UNDO_MAP := "user://editor/undo.bwmap"     # the map before the last big change
const NAME_MAX := 40
const OFFLINE_ONLY := "Only offline: friends in your game can't be sent a whole new map"

static var undo_what := ""     # what the Undo button takes back ("" = nothing)


# ---------------------------------------------------------------- bases and spawn points

static func base_at(cell: Vector3i) -> Vector3i:
	## The platform's lowest corner when it is stamped at `cell` (in front of the aimed face).
	return cell - Vector3i(MapGenerator.BASE_SIZE / 2, 0, MapGenerator.BASE_SIZE / 2)


static func base_why(team: int, at: Vector3i) -> String:
	## Why a base can't stand there ("" = it can).
	if MapLayout.base_ok(team, at):
		return ""
	if at.y < MapLayout.LOW or at.y > MapLayout.HIGH:
		return "Too %s for a base" % ("low" if at.y < MapLayout.LOW else "high")
	if MapLayout.base_ok(1 - team, at):
		return "That's %s's half of the map" % Match.TEAM_NAMES[1 - team]
	return "Too close to the %s" % ("middle of the map" if absi(at.x + MapGenerator.BASE_SIZE / 2 - MapGenerator.HALF) < 16 else "edge of the map")


static func place_base(m: Match, team: int, at: Vector3i, look: Vector3) -> String:
	## Moves that team's base here, its way out the way you look. On a map
	## without bases the other team's appears too, turned round on its half.
	var why := base_why(team, at)
	if why != "":
		return why
	keep_undo(m, "%s base" % Match.TEAM_NAMES[team])
	var had := m.has_bases()
	if had:
		_lift(m, team)
	MapLayout.base[team] = at
	MapLayout.turn[team] = Sandbox.prop_rot(look)
	_stamp(m, team)
	if not had:
		MapLayout.base[1 - team] = MapLayout.twin(at)
		MapLayout.turn[1 - team] = posmod(MapLayout.turn[team] + 2, 4)
		_stamp(m, 1 - team)
	for r in m.rats:
		r.unstick()
	m.note_layout()
	return ""


static func _lift(m: Match, team: int) -> void:
	## The old platform goes: grass where it lay, air where it stood.
	var cells := MapLayout.base_cells(m.world, team)
	for c: Vector3i in cells:
		var id := m.world.get_cell(c)
		if id == Blocks.BASE_BLUE or id == Blocks.BASE_RED:
			m.world.set_block(c, Blocks.GRASS if c.y < MapLayout.base[team].y else Blocks.AIR)


static func _stamp(m: Match, team: int) -> void:
	var cells := MapLayout.base_cells(m.world, team)
	for c: Vector3i in cells:
		m.world.set_block(c, cells[c])


static func place_spawn(m: Match, team: int, cell: Vector3i, look: Vector3) -> String:
	## A spawn point, facing the way you look; stamped on one of that team's, it goes again.
	var list: Array = MapLayout.spawns[team]
	for i in list.size():
		if list[i][0] == cell:
			list.remove_at(i)
			m.note_layout()
			return ""
	if not m.spawn_open(cell):
		return "A rat needs a floor and two blocks of room there"
	if list.size() >= MapLayout.MAX_SPAWNS:
		return "That's all %d of %s's spawn points" % [MapLayout.MAX_SPAWNS, Match.TEAM_NAMES[team]]
	(MapLayout.spawns[1 - team] as Array).assign((MapLayout.spawns[1 - team] as Array).filter(func(e: Array) -> bool: return e[0] != cell))
	list.append([cell, atan2(-look.x, -look.z)])
	m.note_layout()
	return ""


static func clear_spawns(m: Match) -> int:
	## Every spawn point goes: rats start in their bases again. How many there were.
	var n := (MapLayout.spawns[0] as Array).size() + (MapLayout.spawns[1] as Array).size()
	MapLayout.spawns = [[], []]
	m.note_layout()
	return n


static func build_as(m: Match, r: Rat, team: int) -> void:
	## Whose gizmos, gates and traps you build from now on (you stay where you
	## are). Your printers and lines stay with the map, so each team can have a pair.
	if r.team == team:
		return
	m.siege.release(r)
	m.disown_pads(r)
	m.zip.disown(r)
	r.team = team
	r.net_dirty = true


# ---------------------------------------------------------------- the whole map (offline)

static func keep_undo(m: Match, what: String) -> void:
	if m.networked:
		return
	if m.world.save_to(UNDO_MAP, m.save_extra()):
		undo_what = what


static func undo(m: Match) -> String:
	## Back to the map as it was before the last big change - and pressed
	## again, forward: the two swap places.
	if m.networked:
		return OFFLINE_ONLY
	if undo_what == "":
		return "Nothing to undo"
	const NOW := "user://editor/redo.bwmap"
	if not m.world.save_to(NOW, m.save_extra()):
		return "Couldn't save the map as it is now, so nothing was undone"
	if not m.load_saved(UNDO_MAP):
		return m.world.load_error
	DirAccess.rename_absolute(NOW, UNDO_MAP)
	_free_rats(m)
	return ""


static func new_flat(m: Match) -> String:
	if m.networked:
		return OFFLINE_ONLY
	keep_undo(m, "new map")
	MapGenerator.flat(m.world)
	MapLayout.reset()
	_swapped(m, {})
	return ""


static func open(m: Match, path: String) -> String:
	if m.networked:
		return OFFLINE_ONLY
	keep_undo(m, "open map")
	if not m.load_saved(path):
		return "%s. Nothing was changed." % m.world.load_error
	_free_rats(m)
	return ""


static func mirror(m: Match) -> String:
	## Blue's half (west) replaces Red's, turned round, with the colours
	## swapped: blocks, carvings, machines, printers, lines, bases, spawns.
	if m.networked:
		return OFFLINE_ONLY
	keep_undo(m, "mirror")
	var extra := mirror_extra(m.save_extra(), m.world)
	var gates := {}
	for c: Vector3i in m.world.gates:
		if c.x < MapGenerator.HALF:
			gates[c] = m.world.gates[c]
			gates[MapGenerator.rot_cell(c)] = 1 - int(m.world.gates[c])
	var places := m.world.points_of_interest.duplicate()
	MapGenerator._rotate_copy(m.world)
	m.world.points_of_interest = places
	m.world.gates = gates
	MapLayout.mirror()
	_swapped(m, extra)
	return ""


static func _swapped(m: Match, extra: Dictionary) -> void:
	m.world.edited.clear()
	m.world.loaded_extra = extra
	m.world.reindex()
	m.world_swapped()
	_free_rats(m)


static func _free_rats(m: Match) -> void:
	for r in m.rats:
		r.unstick()


static func mirror_extra(extra: Dictionary, world: VoxelWorld) -> Dictionary:
	## MapExtra.pack()'s things, Blue's half of them turned onto Red's. (An
	## arena's own gizmos come in matching pairs already: "mapg" stays.)
	var out := extra.duplicate(true)
	var west := func(c: Vector3i) -> bool: return c.x < MapGenerator.HALF
	var machines := {}
	for e: Dictionary in extra["machines"]:
		if west.call(e["cell"]):
			machines[e["cell"]] = e
			var t := e.duplicate()
			t["cell"] = MapGenerator.rot_cell(e["cell"])
			t["yaw"] = wrapf(float(e["yaw"]) + PI, -PI, PI)
			t["team"] = _other(int(e["team"]))
			machines[t["cell"]] = t
	out["machines"] = machines.values()
	# printers: a pair that is all on Blue's half gets a twin, owned by the map
	var pads: Array = []
	var ghost := -1
	for e: Dictionary in extra["teleporters"]:
		ghost = mini(ghost, int(e["owner"]))
	for e: Dictionary in extra["teleporters"]:
		var ends: Array = [e["in"], e["out"]].filter(func(c: Variant) -> bool: return c != null)
		if not ends.all(west):
			if int(e["owner"]) <= MapGizmos.OWNER_BASE and int(e["owner"]) > MapGizmos.OWNER_BASE - MapExtra.MAX_RECS:
				pads.append(e)   # (the arena's: its twin is there already)
			continue
		pads.append(e)
		if int(e["owner"]) <= MapGizmos.OWNER_BASE and int(e["owner"]) > MapGizmos.OWNER_BASE - MapExtra.MAX_RECS:
			continue
		ghost -= 1
		pads.append({"owner": ghost, "in": _rot(e["in"]), "out": _rot(e["out"])})
	out["teleporters"] = pads
	# lines: one across the middle keeps its place and gets a twin as well
	# (MapExtra checks every pin against the grid, and takes each only once)
	var lines: Array = []
	for e: Dictionary in extra["lines"]:
		if west.call(e["a"]) or west.call(e["b"]):
			lines.append(e)
			lines.append({"a": _rot(e["a"]), "an": _turn(e["an"]), "b": _rot(e["b"]), "bn": _turn(e["bn"]), "team": _other(int(e["team"])), "owner": -1})
	out["lines"] = lines
	var marks := {}
	for k: String in extra["marks"]:
		var from: PackedInt32Array = extra["marks"][k]
		var to := PackedInt32Array()
		for i in range(0, from.size() - 1, 2):
			var at := from[i]
			if at % VoxelWorld.SX >= MapGenerator.HALF:
				continue
			var layer := VoxelWorld.SX * VoxelWorld.SZ
			var v := from[i + 1]
			to.append_array([at, v, (at / layer) * layer + layer - 1 - at % layer, _other(v) if MapExtra.TEAMS.has(k) else v])
		marks[k] = to
	out["marks"] = marks
	for k: String in ["jam", "sentries"]:
		var list: Array = []
		for e: Array in extra[k]:
			if west.call(e[0]):
				var t := e.duplicate()
				t[0] = MapGenerator.rot_cell(e[0])
				list.append_array([e, t])
		out[k] = list
	return out


static func _other(team: int) -> int:
	return 1 - team if team == 0 or team == 1 else team   # (-1: the map's, anyone's)


static func _rot(c: Variant) -> Variant:
	return MapGenerator.rot_cell(c) if c is Vector3i else null


static func _turn(d: Vector3i) -> Vector3i:
	return Vector3i(-d.x, d.y, -d.z)


# ---------------------------------------------------------------- named maps

static func clean_name(text: String) -> String:
	## A map's name as a file name ("" when nothing usable is left).
	return text.strip_edges().validate_filename().replace(".", "_").strip_edges().left(NAME_MAX).strip_edges()


static func path_of(map_name: String) -> String:
	return "%s/%s.bwmap" % [VoxelWorld.MAPS_DIR, map_name]


# ---------------------------------------------------------------- the check and the test match

static func check(m: Match) -> Array:
	## What a match on this map would find: [[good, text], ...].
	var out: Array = []
	var stands := m.has_bases()
	if not stands:
		out.append([true, "No bases placed: they'll stand in the two corners."])
	for team in 2:
		var all: Array = MapLayout.spawns[team]
		var open := m.open_spawns(team).size()
		var who: String = Match.TEAM_NAMES[team]
		if all.is_empty():
			out.append([true, "%s starts in its base." % who])
		elif open < all.size():
			out.append([false, "%d of %s's %d spawn points are blocked: %s" % [all.size() - open, who, all.size(),
				"rats use the rest." if open > 0 else "rats start in the base."]])
		else:
			out.append([true, "%s has %d spawn point%s." % [who, open, "" if open == 1 else "s"]])
	if stands:
		var walks := true
		for team in 2:
			var from := Arenas._settle(m.world, Vector3i(MapGenerator.approach_point(team).floor()))
			walks = walks and from.y >= 0 and Arenas.walks_to(m.world, from, MapGenerator.base_center(1 - team), MapGenerator.BASE_SIZE * 0.5)
		out.append([walks, "Rats can walk from base to base." if walks else "No way on foot from base to base: rats will have to dig or build."])
	var cheese := m.world.cheese_cells.size()
	out.append([true, "%d cheese block%s. A Cheese Race adds more if it needs them." % [cheese, "" if cheese == 1 else "s"]])
	var twins := (MapLayout.spawns[0] as Array).all(func(e: Array) -> bool:
		return (MapLayout.spawns[1] as Array).any(func(o: Array) -> bool: return o[0] == MapGenerator.rot_cell(e[0])))
	var same := twins and (MapLayout.spawns[0] as Array).size() == (MapLayout.spawns[1] as Array).size() \
		and (not stands or MapLayout.base[1] == MapLayout.twin(MapLayout.base[0])) and halves_match(m.world)
	out.append([same, "Both halves match, so it's fair." if same else "The two halves differ. Copy Blue's half to Red to even them out."])
	return out


static func halves_match(world: VoxelWorld) -> bool:
	## Is Red's half Blue's, turned round?
	var layer := VoxelWorld.SX * VoxelWorld.SZ
	var twin_id := PackedInt32Array()
	for id in Blocks.COUNT:
		twin_id.append(Blocks.rotate180(id))
	var d := world.data
	for y in VoxelWorld.SY:
		var flat := d.slice(y * layer, (y + 1) * layer)
		if flat.count(flat[0]) == layer:
			continue   # (all one thing: air, mostly)
		for i in layer / 2:
			if twin_id[flat[i]] != flat[layer - 1 - i]:
				return false
	return true


static func test_settings(m: Match, r: Rat, map_name: String, mode: String) -> Dictionary:
	## Saves the map aside and gives the settings of a match on it against
	## bots; {} when it can't be saved. "editor" is the way back.
	if not m.world.save_to(TEST_MAP, m.save_extra()):
		return {}
	var goals := {"scrap": Config.SCRAP_GOAL, CaptureSystem.MODE: Config.CTC_GOAL}
	var cls := String(Config.get_value("last_class"))
	return {"mode": mode, "rulez": {}, "seed": randi_range(1, 999999), "goal": int(goals.get(mode, 5)), "team": 0,
		"class": cls if ClassDefs.CLASSES.has(cls) and cls != "maestro" else "digger", "team_size": 2, "bot_rest": 3.0, "map_file": TEST_MAP,
		"editor": {"name": map_name, "at": r.position, "yaw": r.yaw, "flying": r.flying}}


static func back_settings(test: Dictionary) -> Dictionary:
	## From a test match back into the editor, on the map as it was left.
	var s := MainMenu.free_settings(1, "", TEST_MAP)
	s["editor"] = test.get("editor", {})
	return s
