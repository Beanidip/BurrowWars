class_name MapGizmos
extends RefCounted
## Map gizmos: the gizmos an arena comes with (Match.mapg). The arena records
## them in team 0's half (ArenaKit.mg_*), Arenas.generate turns every record
## round for the other half, and setup() makes them live at match start.
##
##   ownership  0 / 1: a team's (its tint, a team gizmo's durability; only that
##              team may rebuild it). NEUTRAL (-1): anyone's - hazard-yellow
##              tape, either team may use, ride or sabotage it, and a neutral
##              siege machine is claimed by whoever takes its controls.
##   anchors    a map gizmo that is broken (dug, blown up, smashed) leaves a
##              Gizmo Anchor: a chalk ghost of itself where it stood. A rat of
##              its team (anyone, for a neutral one) rebuilds it with a bonk for
##              MAP_ANCHOR_REPAIR of its Workshop price (free with the Tinker
##              Wrench in hand); a neutral one rebuilds itself after
##              MAP_ANCHOR_RESPAWN, so an arena never loses its hook.
##   levers     a sabotage lever stands by some belts and teleporters: one bonk
##              reverses every belt in its group, or scrambles its teleporter
##              pair for MAP_LEVER_SCRAMBLE; then it rests MAP_LEVER_CD.
##
## The authority (server, or a local game) owns the records; online players
## get what the view and the HUD need in the snapshot (key "mg", once a second
## and on change) and ask with the act "map_use". Levers and anchors are drawn
## (MapGizmoView), not built, so nothing can dig a lever away.

const NEUTRAL := -1
const KINDS := ["block", "machine", "zip", "tele", "lever"]
const OWNER_BASE := -9600       # the map's teleporter pairs and lines belong to "rats" -9600 - id: no rat has one
const BRASS := Color(0.86, 0.68, 0.22)    # a neutral gizmo's tint (hazard yellow / brass)
const MACHINE_ITEM := {Blocks.CANNON: "cannon", Blocks.CRANE: "crane", Blocks.DOZER: "dozer"}
const POLL := 0.25              # s between checks for broken map gizmos

var m: Match
var recs: Array = []            # (authority) Dictionary records for both halves; a record's id is its index
var anchors: Dictionary = {}    # (authority) record id -> seconds before a neutral one rebuilds itself (-1: waits for a rat)
var scrambled: Dictionary = {}  # teleporter owner id -> seconds it stays scrambled
var _poll := 0.0
var ver := 0                    # bumps whenever what the view draws changes
# what the view and the HUD read (the authority fills them from recs, a client from the snapshot):
var levers: Array = []          # [id, cell, what, flipped, cd]
var anchor_list: Array = []     # [id, own, left, cost, [[cell, block, yaw], ...]]
var neutral_cells: Dictionary = {}   # cell -> true: a neutral gizmo block standing (hazard tape)
var styles: Dictionary = {}     # teleporter owner id -> style ("beaker")


func _init(p_match: Match) -> void:
	m = p_match


func active() -> bool:
	return not recs.is_empty() or not levers.is_empty() or not anchor_list.is_empty()


# ---------------------------------------------------------------- records

static func mirror(r: Dictionary) -> Dictionary:
	## A record turned 180 degrees onto the other half: cells to (127 - x, y,
	## 127 - z), blocks through Blocks.rotate180, team 0's gizmos to team 1,
	## neutral ones stay neutral; each half's lever works its own half's group
## (a group named "*..." is shared by both halves).
	var o := r.duplicate(true)
	for k: String in ["cell", "a", "as", "b", "bs", "in", "out"]:
		if o.has(k):
			o[k] = MapGenerator.rot_cell(o[k])
	if o.has("block"):
		o["block"] = Blocks.rotate180(int(o["block"]))
	if int(o.get("own", NEUTRAL)) >= 0:
		o["own"] = 1 - int(o["own"])
	if o.has("yaw"):
		o["yaw"] = fposmod(float(o["yaw"]) + PI, TAU)
	if String(o.get("group", "")) != "" and not String(o["group"]).begins_with("*"):
		o["group"] = String(o["group"]) + "~"   # (a "*group" spans both halves: e.g. a neutral loop, one lever each side works it all)
	return o


static func both_halves(half: Array) -> Array:
	var out: Array = []
	for r: Dictionary in half:
		out.append(r.duplicate(true))
	for r: Dictionary in half:
		out.append(mirror(r))
	return out


static func tele_block(own: int, entrance: bool) -> int:
	if entrance:
		return Blocks.TELE_IN_RED if own == 1 else Blocks.TELE_IN_BLUE
	return Blocks.TELE_OUT_RED if own == 1 else Blocks.TELE_OUT_BLUE


static func item_of(r: Dictionary) -> String:
	## The Workshop item a record is, for its rebuild price.
	match String(r["kind"]):
		"machine":
			return String(MACHINE_ITEM.get(int(r["block"]), ""))
		"zip":
			return "zipline"
		"tele":
			return "teleporter"
		"block":
			var drop := Blocks.drop(int(r["block"]))
			return drop.substr(5) if drop.begins_with("item:") else ""
	return ""


static func repair_cost(r: Dictionary) -> int:
	var item := ClassDefs.shop_item(item_of(r))
	if item.is_empty():
		return 1
	var each := float(item["cost"]) / float(maxi(1, int(item.get("qty", 1))))
	return maxi(1, ceili(each * Config.MAP_ANCHOR_REPAIR))


func setup(list: Array) -> void:
	## (authority, match start, after index_world()) Make the map's gizmos live.
	recs.clear()
	anchors.clear()
	scrambled.clear()
	styles.clear()
	for e: Variant in list:
		if e is Dictionary and KINDS.has(String((e as Dictionary).get("kind", ""))):
			recs.append((e as Dictionary).duplicate(true))
	for i in recs.size():
		var r: Dictionary = recs[i]
		r["id"] = i
		var own := int(r.get("own", NEUTRAL))
		match String(r["kind"]):
			"block":
				var c: Vector3i = r["cell"]
				if own >= 0 and Blocks.tapeable(int(r["block"])) and m.world.get_cell(c) == int(r["block"]):
					m.gizmo_team[c] = own
			"machine":
				_place_machine(r)
			"zip":
				r["line"] = -1
				_place_zip(r)
			"tele":
				r["owner"] = OWNER_BASE - i
				if String(r.get("style", "")) != "":
					styles[int(r["owner"])] = String(r["style"])
				_register_tele(r)
			"lever":
				r["flipped"] = false
				r["cd"] = 0.0
	_poll = 0.0
	_check_broken()
	_refresh()


# ---------------------------------------------------------------- saved maps

const CELLS := {"block": ["cell"], "machine": ["cell"], "lever": ["cell"], "zip": ["a", "as", "b", "bs"], "tele": ["in", "out"]}


func to_save() -> Dictionary:
	## The records, and which of them are Gizmo Anchors just now ({} on a map with none).
	if recs.is_empty():
		return {}
	var out: Array = recs.duplicate(true)
	for r: Dictionary in out:
		if r["kind"] == "machine":   # (it may have been carried off on a belt since: "cell" stays where it is rebuilt)
			var mc := m.siege.by_uid(int(r.get("uid", -1)))
			r["at"] = mc.cell if mc != null else r["cell"]
	return {"recs": out, "anchors": anchors.duplicate()}


func from_save(raw: Variant) -> void:
	## (authority, Match.index_world, after the machines, pads and lines are
	## back) The arena's gizmos as the saved map left them.
	if not (raw is Dictionary):
		_keep_or_drop()
		return
	recs.clear()
	anchors.clear()
	scrambled.clear()
	styles.clear()
	var list: Variant = (raw as Dictionary).get("recs", [])
	var was: Variant = (raw as Dictionary).get("anchors", {})
	if list is Array and (list as Array).size() <= MapExtra.MAX_RECS and (list as Array).all(_rec_ok):   # (a record's id is its place in the list: all or none)
		for e: Dictionary in list:
			recs.append(e.duplicate(true))
	for i in recs.size():
		var r: Dictionary = recs[i]
		r["id"] = i
		match String(r["kind"]):
			"block":
				var c: Vector3i = r["cell"]
				if int(r.get("own", NEUTRAL)) >= 0 and Blocks.tapeable(int(r["block"])) and _intact(r):
					m.gizmo_team[c] = int(r["own"])
			"machine":
				var mc: Variant = m.siege.machines.get(r["at"] if r.get("at") is Vector3i else r["cell"])
				r["uid"] = (mc as SiegeSystem.Machine).uid if mc != null and (mc as SiegeSystem.Machine).kind == int(r["block"]) else -1
			"zip":
				r["line"] = int(m.zip._by_anchor.get(r["a"], -1))
			"tele":
				r["owner"] = OWNER_BASE - i
				if String(r.get("style", "")) != "":
					styles[int(r["owner"])] = String(r["style"])
			"lever":
				r["flipped"] = is_same(r.get("flipped"), true)
				r["cd"] = 0.0
		if was is Dictionary and (was as Dictionary).get(i) is float and not _intact(r):
			anchors[i] = float((was as Dictionary)[i])
	_poll = 0.0
	_check_broken()
	_refresh()


func _keep_or_drop() -> void:
	## A map saved before the arena's gizmos were kept: this arena, most of
	## them still standing? Then they go on as they are. If not, it's some
	## other map, and none of them belong on it.
	var here := 0
	var all := 0
	for r: Dictionary in recs:
		if r["kind"] == "machine":   # (its record was made anew with the load)
			var mc: Variant = m.siege.machines.get(r["cell"])
			r["uid"] = (mc as SiegeSystem.Machine).uid if mc != null and (mc as SiegeSystem.Machine).kind == int(r["block"]) else -1
		if r["kind"] == "machine" or r["kind"] == "block":
			all += 1
			here += int(_intact(r))
	if here * 2 >= all and all > 0:
		anchors.clear()   # (broken since that save: whole again now)
		for r: Dictionary in recs:
			if r["kind"] == "block" and int(r.get("own", NEUTRAL)) >= 0 and Blocks.tapeable(int(r["block"])) and _intact(r):
				m.gizmo_team[r["cell"]] = int(r["own"])
		_check_broken()
		_refresh()
		return
	recs.clear()
	anchors.clear()
	scrambled.clear()
	styles.clear()
	_refresh()


static func _rec_ok(e: Variant) -> bool:
	## A record from a file, before anything reads it: the right cells for its kind, in the world.
	if not (e is Dictionary) or not (e.get("kind") is String) or not CELLS.has(e["kind"]):
		return false
	for k: String in CELLS[e["kind"]]:
		if not (e.get(k) is Vector3i) or not VoxelWorld.in_bounds(e[k]):
			return false
	if e["kind"] == "block" or e["kind"] == "machine":
		if not (e.get("block") is int) or int(e["block"]) <= Blocks.AIR or int(e["block"]) >= Blocks.COUNT:
			return false
		if Blocks.is_machine(int(e["block"])) != (e["kind"] == "machine") \
				or (e["kind"] == "block" and not Blocks.drop(int(e["block"])).begins_with("item:")):   # (gizmos only: no cheese that grows back)
			return false
	if e["kind"] == "lever" and (not (e.get("group") is String) or not (e.get("what") is String)):
		return false
	return e.get("own", NEUTRAL) is int and int(e.get("own", NEUTRAL)) >= NEUTRAL and int(e.get("own", NEUTRAL)) <= 1 \
		and e.get("yaw", 0.0) is float and e.get("group", "") is String and e.get("style", "") is String


func _place_machine(r: Dictionary) -> bool:
	var c: Vector3i = r["cell"]
	var id := int(r["block"])
	if m.world.get_cell(c) != id:
		if m.world.get_cell(c) != Blocks.AIR:
			return false
		m.world.set_block(c, id)
	var mc := m.siege.add_fixed(c, id, float(r.get("yaw", 0.0)))
	var own := int(r.get("own", NEUTRAL))
	mc.team = own
	mc.neutral = own < 0
	mc.bolted = true
	r["uid"] = mc.uid
	return true


func _place_zip(r: Dictionary) -> String:
	for k: String in ["a", "b"]:
		var p: Vector3i = r[k]
		var id := m.world.get_cell(p)
		if id == Blocks.ZIP_ANCHOR and not m.zip._by_anchor.has(p):
			m.world.set_block(p, Blocks.AIR)   # (a pin left over from the broken line)
		elif id != Blocks.AIR:
			return "Something is in the way of its pin"
		if Blocks.SOLID[m.world.get_cell(r[k + "s"])] == 0:
			return "The post it was pinned to is gone"
	var line := m.zip.add_fixed(r["a"], r["as"], r["b"], r["bs"], int(r.get("own", NEUTRAL)), OWNER_BASE - int(r["id"]))
	if line == null:
		return "The twine is blocked"
	r["line"] = line.id
	return ""


func _register_tele(r: Dictionary) -> void:
	var owner := int(r["owner"])
	var a: Vector3i = r["in"]
	var b: Vector3i = r["out"]
	if Blocks.is_tele_in(m.world.get_cell(a)):
		m.tele_in[owner] = a
		m.tele_owner[a] = owner
		m.tele_charge[a] = 0.0
	if Blocks.is_teleporter(m.world.get_cell(b)) and not Blocks.is_tele_in(m.world.get_cell(b)):
		m.tele_out[owner] = b
		m.tele_owner[b] = owner


func wall_down(x: int) -> void:
	## The Setup wall stood in the columns x and x + 1: the map's gizmos there
	## are back with the ground, not broken (and run the way their lever says).
	for r: Dictionary in recs:
		if r["kind"] == "block" and (r["cell"] as Vector3i).x >= x and (r["cell"] as Vector3i).x <= x + 1 and _rebuild(r) == "":
			anchors.erase(int(r["id"]))
	_refresh()


func is_whole(cell: Vector3i) -> bool:
	## (authority) A gizmo of the map's own, standing as the map has it.
	return recs.any(func(r: Dictionary) -> bool: return r["kind"] == "block" and r["cell"] == cell and _intact(r))


func _intact(r: Dictionary) -> bool:
	match String(r["kind"]):
		"block":
			var was := int(r["block"])
			return m.world.get_cell(r["cell"]) == was \
				or (Blocks.is_gate(was) and m.world.layered_gate(r["cell"]) == Blocks.gate_team(was))   # (a gate holding a gadget still stands)
		"machine":
			return m.siege.by_uid(int(r.get("uid", -1))) != null
		"zip":
			return m.zip.lines.has(int(r.get("line", -1)))
		"tele":
			var owner := int(r["owner"])
			return m.tele_in.get(owner) == r["in"] and m.tele_out.get(owner) == r["out"]
	return true


# ---------------------------------------------------------------- the clock

func step(dt: float) -> void:
	## (authority) Levers rest, scrambles wear off, neutral anchors count down
	## and rebuild; every POLL s, broken gizmos become anchors.
	if recs.is_empty():
		return
	var changed := false
	for r: Dictionary in recs:
		if r["kind"] == "lever" and float(r["cd"]) > 0.0:
			r["cd"] = maxf(0.0, float(r["cd"]) - dt)
			if float(r["cd"]) <= 0.0:
				changed = true
	for o: int in scrambled.keys():
		scrambled[o] = float(scrambled[o]) - dt
		if float(scrambled[o]) <= 0.0:
			scrambled.erase(o)
			changed = true
	for id: int in anchors.keys():
		var left := float(anchors[id])
		if left < 0.0:
			continue
		left -= dt
		if left > 0.0:
			anchors[id] = left
			continue
		var r: Dictionary = recs[id]
		if _rebuild(r) == "":
			anchors.erase(id)
			m.fx.emit("map_respawn", _pos(r), [String(r["kind"]), -1])
		else:
			anchors[id] = Config.MAP_ANCHOR_RETRY   # (something in the way: try again soon)
		changed = true
	_poll -= dt
	if _poll <= 0.0:
		_poll = POLL
		changed = _check_broken() or changed
	if changed:
		_refresh()
	else:
		_tick_lists()


func _check_broken() -> bool:
	var any := false
	for r: Dictionary in recs:
		var id := int(r["id"])
		if anchors.has(id) and _intact(r):
			anchors.erase(id)   # (somebody put one back by hand: nothing left to rebuild)
			any = true
			continue
		if r["kind"] == "lever" or anchors.has(id) or _intact(r):
			continue
		anchors[id] = Config.MAP_ANCHOR_RESPAWN if int(r.get("own", NEUTRAL)) < 0 else -1.0
		any = true
	return any


func _rebuild(r: Dictionary) -> String:
	## Put a broken map gizmo back, or say what stops it.
	var own := int(r.get("own", NEUTRAL))
	match String(r["kind"]):
		"block":
			var c: Vector3i = r["cell"]
			var id := int(r["block"])
			var now := m.world.get_cell(c)
			if Blocks.is_conveyor(id) and now == Blocks.rotate180(id) and not m.gizmo_owner.has(c) and not m.placed_team.has(c):
				m.world.set_block(c, id)   # (its lever was pulled while the Setup wall stood in its place)
				now = id
			if now != Blocks.AIR and now != id:
				return "Something is in the way"
			if (Blocks.is_strip(id) or id == Blocks.HIGHWAY) and Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] == 0:
				return "It needs a floor under it"
			if Blocks.SOLID[id] == 1 and now != id:
				for rat in m.rats:
					if Vector3i(rat.position.floor()) == c:
						return "Someone is standing in the way"
			if now != id:
				m.world.set_block(c, id)
			if own >= 0 and Blocks.tapeable(id):
				m.gizmo_team[c] = own
			return ""
		"machine":
			var c: Vector3i = r["cell"]
			if m.world.get_cell(c) != Blocks.AIR:
				return "Something is in the way"
			return "" if _place_machine(r) else "Something is in the way"
		"zip":
			return _place_zip(r)
		"tele":
			for k: String in ["in", "out"]:
				var c: Vector3i = r[k]
				var want := tele_block(own, k == "in")
				var now := m.world.get_cell(c)
				if now != Blocks.AIR and now != want:
					return "Something is in the way"
				if Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] == 0:
					return "It needs a floor under it"
			for k: String in ["in", "out"]:
				var want := tele_block(own, k == "in")
				if m.world.get_cell(r[k]) != want:
					m.world.set_block(r[k], want)
			_register_tele(r)
			return ""
	return ""


# ---------------------------------------------------------------- a rat's bonk

func use(rat: Rat, id: int) -> String:
	## A bonk on a lever or an anchor (PlayerController._swing). "" or why not.
	if m.remote != null:
		rat.bonk_cd = Config.BONK_COOLDOWN
		rat.play_action("attack", 0.3)
		return m.remote.act("map_use", [id])
	if m.over or rat.stun > 0.0:
		return "Can't do that right now"
	if id < 0 or id >= recs.size():
		return "Nothing there"
	var r: Dictionary = recs[id]
	if rat.center().distance_to(_pos(r)) > Config.MAP_ANCHOR_REACH + 1.0 + (0.7 if rat.net_peer != 0 else 0.0):
		return "Too far"
	if rat.bonk_cd > m.cd_slack(rat):
		return ""
	if r["kind"] == "lever":
		rat.bonk_cd = Config.BONK_COOLDOWN
		rat.play_action("attack", 0.3)
		return _pull(r, rat)
	if not anchors.has(id):
		return "Nothing to rebuild"
	var own := int(r.get("own", NEUTRAL))
	if own >= 0 and own != rat.team:
		return "That's the other team's blueprint"
	var free := m.unlimited() or rat.equipped == "wrench"
	var cost := 0 if free else repair_cost(r)
	if m.menagerie.available(rat) < cost:
		return "Rebuilding it takes %d scrap" % cost
	var why := _rebuild(r)
	if why != "":
		return why
	rat.bonk_cd = Config.BONK_COOLDOWN
	rat.play_action("build", 0.3)
	m._pay(rat, cost)
	anchors.erase(id)
	m.fx.emit("map_rebuild", _pos(r), [String(r["kind"]), rat.team])
	_refresh()
	return ""


static func turned_round(c: Vector3i, ways: Dictionary) -> int:
	## The belt at `c` once its whole line runs backwards: toward the belt that
	## fed it. On the straight that is its own reverse; at a corner it isn't.
	var d: Vector3i = ways[c]
	var to := -d
	if ways.get(c - d, Vector3i.ZERO) != d:
		for side: Vector3i in [Vector3i(d.z, 0, d.x), Vector3i(-d.z, 0, -d.x)]:
			if ways.get(c + side, Vector3i.ZERO) == -side:
				to = side
				break
	return (Blocks.CONV_XP if to.x > 0 else Blocks.CONV_XN) if to.x != 0 else (Blocks.CONV_ZP if to.z > 0 else Blocks.CONV_ZN)


func _pull(r: Dictionary, rat: Rat) -> String:
	if float(r["cd"]) > 0.0:
		return "The lever is resting (%d s)" % ceili(float(r["cd"]))
	r["cd"] = Config.MAP_LEVER_CD
	r["flipped"] = not bool(r["flipped"])
	var group := String(r["group"])
	var what := String(r["what"])
	var ways := {}   # cell -> the way its belt ran
	for o: Dictionary in recs:
		if what == "belt" and String(o.get("group", "")) == group and o["kind"] == "block" and Blocks.is_conveyor(int(o["block"])):
			ways[o["cell"]] = Vector3i(Blocks.conveyor_dir(int(o["block"])))
	for o: Dictionary in recs:
		if String(o.get("group", "")) != group:
			continue
		if what == "belt" and o["kind"] == "block" and Blocks.is_conveyor(int(o["block"])):
			var was := int(o["block"])
			var now := turned_round(o["cell"], ways)
			o["block"] = now
			var c: Vector3i = o["cell"]
			if m.world.get_cell(c) == was:
				m.swap_gizmo(c, now)
				if int(o.get("own", NEUTRAL)) >= 0:
					m.gizmo_team[c] = int(o["own"])
		elif what == "tele" and o["kind"] == "tele":
			scrambled[int(o["owner"])] = Config.MAP_LEVER_SCRAMBLE
	m.fx.emit("lever_flip", _pos(r), [what, bool(r["flipped"]), rat.team])
	m.toast.emit("%s %s!" % [rat.display_name, "reversed the belt" if what == "belt" else "scrambled the teleporters"], -1)
	_refresh()
	return ""


func scrambled_left(owner: int) -> float:
	return float(scrambled.get(owner, 0.0))


func style_of(owner: int) -> String:
	return String(styles.get(owner, ""))


static func _pos(r: Dictionary) -> Vector3:
	var c: Vector3i = r.get("cell", r.get("a", r.get("in", Vector3i.ZERO)))
	return Vector3(c) + Vector3(0.5, 0.5, 0.5)


# ---------------------------------------------------------------- what is ahead of a rat

func target(rat: Rat, fwd: Vector3, nearer_than := INF) -> Dictionary:
	## The lever or anchor in front of the rat and in reach (nearer than the
	## block it aims at): {id, kind, pos, text, ok}; {} for none. The HUD's
	## action pill shows `text`; a bonk does it.
	var best := {}
	var best_d := minf(Config.MAP_ANCHOR_REACH + 0.6, nearer_than)
	var eye := rat.eye()
	for l: Array in levers:
		var p: Vector3 = Vector3(l[1] as Vector3i) + Vector3(0.5, 0.45, 0.5)
		var to := p - eye
		var d := to.length()
		if d < best_d and to.normalized().dot(fwd) > 0.55:
			best_d = d
			var cd := float(l[4])
			var verb := "Reverse the belt" if String(l[2]) == "belt" else "Scramble the teleporter"
			best = {"id": int(l[0]), "kind": "lever", "pos": p, "ok": cd <= 0.0,
				"text": verb if cd <= 0.0 else "Lever resting (%d s)" % ceili(cd)}
	for a: Array in anchor_list:
		var own := int(a[1])
		if own >= 0 and own != rat.team:
			continue   # (the other team's blueprint: nothing for you to do with it)
		for part: Array in a[4]:
			var p: Vector3 = Vector3(part[0] as Vector3i) + Vector3(0.5, 0.4, 0.5)
			var to := p - eye
			var d := to.length()
			if d < best_d and (d < 1.2 or to.normalized().dot(fwd) > 0.55):
				best_d = d
				var free := m.unlimited() or rat.equipped == "wrench"
				var cost := int(a[3])
				var text := "Rebuild (free)" if free else "Rebuild (%d scrap)" % cost
				if float(a[2]) > 0.0:
					text += "  - itself in %d s" % ceili(float(a[2]))
				best = {"id": int(a[0]), "kind": "anchor", "pos": p, "cell": Vector3i(part[0]), "block": int(part[1]), "text": text, "ok": free or m.menagerie.available(rat) >= cost}
	return best


# ---------------------------------------------------------------- the view's lists and the wire

func _refresh() -> void:
	## (authority) Rebuild what the view and the HUD read from the records.
	levers.clear()
	anchor_list.clear()
	neutral_cells.clear()
	for r: Dictionary in recs:
		var id := int(r["id"])
		var own := int(r.get("own", NEUTRAL))
		match String(r["kind"]):
			"lever":
				levers.append([id, r["cell"], String(r["what"]), bool(r["flipped"]), float(r["cd"])])
				continue
			"block":
				if own < 0 and not anchors.has(id):
					neutral_cells[r["cell"]] = true
			"zip":
				if own < 0 and not anchors.has(id):
					neutral_cells[r["a"]] = true
					neutral_cells[r["b"]] = true
		if anchors.has(id):
			anchor_list.append([id, own, float(anchors[id]), repair_cost(r), _parts(r)])
	ver += 1


func _tick_lists() -> void:
	## The ticking numbers only (lever rests, anchor countdowns), in place.
	var at := {}
	for r: Dictionary in recs:
		if r["kind"] == "lever":
			at[int(r["id"])] = float(r["cd"])
	for l: Array in levers:
		l[4] = float(at.get(int(l[0]), 0.0))
	for a: Array in anchor_list:
		a[2] = float(anchors.get(int(a[0]), -1.0))


func _parts(r: Dictionary) -> Array:
	## The ghost pieces an anchor draws: [cell, block, yaw].
	var own := int(r.get("own", NEUTRAL))
	match String(r["kind"]):
		"zip":
			return [[r["a"], Blocks.ZIP_ANCHOR, 0.0], [r["b"], Blocks.ZIP_ANCHOR, 0.0]]
		"tele":
			return [[r["in"], tele_block(own, true), 0.0], [r["out"], tele_block(own, false), 0.0]]
		"machine":
			return [[r["cell"], int(r["block"]), float(r.get("yaw", 0.0))]]
	return [[r["cell"], int(r["block"]), 0.0]]


func snapshot() -> Array:
	## What online players need: [neutral cells (x, y, z, ...), levers,
	## anchors, teleporter styles]. Timers to the half second (the slow list
	## goes again only when something visible changes).
	var nc := PackedInt32Array()
	for c: Vector3i in neutral_cells:
		nc.append_array([c.x, c.y, c.z])
	var lv: Array = []
	for l: Array in levers:
		lv.append([l[0], l[1], l[2], l[3], snappedf(float(l[4]), 0.5)])
	var an: Array = []
	for a: Array in anchor_list:
		an.append([a[0], a[1], snappedf(float(a[2]), 0.5), a[3], a[4]])
	return [nc, lv, an, styles, scrambled.keys()]


func apply(s: Variant) -> void:
	## (client) The map gizmos' state, as the server has it.
	if not (s is Array) or (s as Array).size() < 4:
		return
	var a: Array = s
	var nc: Dictionary = {}
	var cells: Array = Array(a[0]) if (a[0] is PackedInt32Array or a[0] is Array) else []
	for i in range(0, cells.size() - 2, 3):
		nc[Vector3i(int(cells[i]), int(cells[i + 1]), int(cells[i + 2]))] = true
	var lv: Array = a[1] if a[1] is Array else []
	var an: Array = a[2] if a[2] is Array else []
	ver += 1   # (the key only comes when something changed, and once a second)
	neutral_cells = nc
	levers = lv
	anchor_list = an
	if a[3] is Dictionary:
		styles = a[3]
	scrambled.clear()
	if a.size() > 4 and a[4] is Array:
		for o: Variant in a[4]:
			scrambled[int(o)] = 1.0

