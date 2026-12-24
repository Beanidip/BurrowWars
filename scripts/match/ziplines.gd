class_name ZiplineSystem
extends RefCounted
## Clothespin Zip-Lines (Clotheslines): a length of twine between two
## pushpin anchors (Blocks.ZIP_ANCHOR), placed with two clicks. Loose cheese
## that meets the Start Anchor or the twine is pinched by a wooden
## clothespin and carried to the End Anchor; rats that jump into the twine
## (or press Interact at the start) ride it and let go with Jump.
##
## Downhill the pins pick up speed; flat or a little uphill a wind-up spool
## on the anchor pulls them at a steady pace. A line counts as one Cheese
## Express gizmo. Break either anchor, or the block it is pinned to, and the
## line is gone and everything on it falls with the speed it had.
##
## Rules only; ZiplineView draws it. Tunables: Config.ZIP_*.

class Rider:
	var rat := -1                  # the rat riding (its id), or
	var pick := -1                 # the loose cheese hanging here (its uid)
	var s := 0.0                   # blocks along the line from the Start Anchor
	var v := 0.0                   # blocks/s along it
	var set_vel := Vector3.ZERO    # (authority) the velocity we last gave the cheese: anything else moved it since -> knocked off


class Line:
	var id := 0
	var a_cell := Vector3i.ZERO    # the Start Anchor's cell (a ZIP_ANCHOR block)...
	var b_cell := Vector3i.ZERO    # ...and the End Anchor's
	var a_n := Vector3i.UP         # which way each pin sticks out of the block it is pinned to
	var b_n := Vector3i.UP
	var team := -1
	var owner := -1
	var riders: Array[Rider] = []

	func a() -> Vector3:
		return ZiplineSystem.tie(a_cell)

	func b() -> Vector3:
		return ZiplineSystem.tie(b_cell)

	func length() -> float:
		return a().distance_to(b())

	func dir() -> Vector3:
		return (b() - a()).normalized()

	func point(s: float) -> Vector3:
		return a() + dir() * clampf(s, 0.0, length())

	func side() -> Vector3:
		var d := dir().cross(Vector3.UP)
		return d.normalized() if d.length() > 0.05 else Vector3.RIGHT

	func pull() -> float:
		## Gravity's pull along the line (blocks/s^2; negative uphill).
		return Config.ZIP_GRAVITY * (a().y - b().y) / maxf(length(), 0.01)


const STOP := 0.35                 # riders are let go this far short of the End Anchor
const BLOCK_AHEAD := 0.5           # a pin jams this far short of a block built across the twine

var m: Match
var lines: Dictionary = {}         # line id -> Line
var pending: Dictionary = {}       # rat id -> {"cell": Vector3i, "n": Vector3i, "t": float}: a Start Anchor waiting for its end
var _by_anchor: Dictionary = {}    # anchor cell -> line id
var _support: Dictionary = {}      # anchor cell -> the block it is pinned to
var _next := 1


func _init(p_match: Match) -> void:
	m = p_match


static func tie(cell: Vector3i) -> Vector3:
	## Where the twine is tied on: the middle of the anchor's cell.
	return Vector3(cell) + Vector3(0.5, 0.5, 0.5)


# ---------------------------------------------------------------- placing

static func check(world: VoxelWorld, from: Vector3i, to: Vector3i) -> String:
	## Whether twine can run from one anchor cell to another: "" or why not.
	## The placement preview and the server both ask this.
	if from == to:
		return "Pick a second spot for the far end"
	var a := tie(from)
	var b := tie(to)
	var span := a.distance_to(b)
	if span > Config.ZIP_MAX_SPAN:
		return "Too far: %d blocks at most" % int(Config.ZIP_MAX_SPAN)
	if span < Config.ZIP_MIN_SPAN:
		return "Too short for a clothesline"
	var run := Vector2(b.x - a.x, b.z - a.z).length()
	var rise := b.y - a.y
	if rise > run * Config.ZIP_MAX_RISE + 0.01:
		return "Too steep to pull uphill"
	if -rise > run * Config.ZIP_MAX_DROP + 0.01:
		return "Too steep going down"
	var d := (b - a) / span
	var s := 0.6
	while s < span - 0.6:
		if world.solid_point(a + d * s):
			return "Twine is blocked"
		s += 0.2
	return ""


func try_place(rat: Rat, aimed: Vector3i, normal: Vector3i) -> String:
	## A click with the Clothesline in hand: the first plants the Start
	## Anchor on the face aimed at, the second the End Anchor.
	if not m.unlimited() and int(rat.gadgets.get("zipline", 0)) <= 0:
		return "Out of Clotheslines"
	var start: Variant = pending.get(rat.id)
	if start != null and aimed == Vector3i(start["cell"]):
		cancel(rat)
		return "Clothesline put away"
	if m.world.get_cell(aimed) == Blocks.SETUP_WALL:
		return "The Setup wall comes down: pin it to something else"
	if Blocks.SOLID[m.world.get_cell(aimed)] == 0:
		return "A clothesline pin needs a solid block to stick in"
	var most := Config.ZIP_MAX_LINES_FREE if m.unlimited() else Config.ZIP_MAX_LINES
	if lines_of(rat.id) >= most:
		return "You have %d clotheslines up: take one back first" % most
	var cell := aimed + normal
	var why := m.can_place_at(rat, cell, Blocks.ZIP_ANCHOR)
	if why != "":
		return why
	if start == null:
		m.world.set_block(cell, Blocks.ZIP_ANCHOR)
		m._mark_placed(rat, cell)   # (a player's pin: their team's bots leave it, and what it is stuck in, alone)
		_support[cell] = aimed
		pending[rat.id] = {"cell": cell, "n": normal, "t": Config.ZIP_PENDING}
		rat.play_action("build", 0.3)
		m.fx.emit("zip_pin", tie(cell), null)
		return ""
	var from := Vector3i(start["cell"])
	why = check(m.world, from, cell)
	if why != "":
		return why
	if not m.unlimited():
		rat.gadgets["zipline"] = int(rat.gadgets["zipline"]) - 1
	m.world.set_block(cell, Blocks.ZIP_ANCHOR)
	m._mark_placed(rat, cell)
	_support[cell] = aimed
	pending.erase(rat.id)
	var line := Line.new()
	line.id = _next
	_next += 1
	line.a_cell = from
	line.b_cell = cell
	line.a_n = Vector3i(start["n"])
	line.b_n = normal
	line.team = rat.team
	line.owner = rat.id
	lines[line.id] = line
	_by_anchor[from] = line.id
	_by_anchor[cell] = line.id
	m.gizmo_team[from] = rat.team   # (Cheese Express: whose contraption it is)
	rat.play_action("build", 0.3)
	m.tally(rat, "placed")
	m.count(rat, "road")
	m.fx.emit("zip_twang", (line.a() + line.b()) * 0.5, line.id)
	return ""


func add_fixed(a_cell: Vector3i, a_support: Vector3i, b_cell: Vector3i, b_support: Vector3i, team: int, owner: int) -> Line:
	## A line that is part of the map (the Showroom's), pinned on after
	## index_world() (which clears every loose pin a map brings); null if twine
	## can't run between the two.
	if check(m.world, a_cell, b_cell) != "":
		return null
	m.world.set_block(a_cell, Blocks.ZIP_ANCHOR)
	m.world.set_block(b_cell, Blocks.ZIP_ANCHOR)
	return _string(a_cell, a_support, b_cell, b_support, team, owner)


func _string(a_cell: Vector3i, a_support: Vector3i, b_cell: Vector3i, b_support: Vector3i, team: int, owner: int) -> Line:
	## Twine between two pins that are already in the world.
	_support[a_cell] = a_support
	_support[b_cell] = b_support
	var line := Line.new()
	line.id = _next
	_next += 1
	line.a_cell = a_cell
	line.b_cell = b_cell
	line.a_n = a_cell - a_support
	line.b_n = b_cell - b_support
	line.team = team
	line.owner = owner
	lines[line.id] = line
	_by_anchor[a_cell] = line.id
	_by_anchor[b_cell] = line.id
	m.gizmo_team[a_cell] = team
	return line


func lines_of(rat_id: int) -> int:
	## How many lines this rat has up (Config.ZIP_MAX_LINES).
	var n := 0
	for line: Line in lines.values():
		if line.owner == rat_id:
			n += 1
	return n


func disown(rat: Rat) -> void:
	## This rat changes team: its lines stay with the old one.
	_cancel_id(rat.id)
	for line: Line in lines.values():
		if line.owner == rat.id:
			line.owner = -1


func cancel(rat: Rat) -> void:
	## Take a lone Start Anchor back (nothing was spent on it yet).
	if m.remote != null:
		m.remote.act("zip_cancel", [])
		return
	_cancel_id(rat.id)


func _cancel_id(rat_id: int) -> void:
	var start: Variant = pending.get(rat_id)
	if start == null:
		return
	pending.erase(rat_id)
	var cell := Vector3i(start["cell"])
	_support.erase(cell)
	if m.world.get_cell(cell) == Blocks.ZIP_ANCHOR:
		m.world.set_block(cell, Blocks.AIR)


func owner_of(cell: Vector3i) -> int:
	## Whose anchor this is (a line's, or one still waiting for its end): -1 for nobody's.
	var line: Line = lines.get(int(_by_anchor.get(cell, -1)))
	if line != null:
		return line.owner
	for id: int in pending:
		if Vector3i(pending[id]["cell"]) == cell:
			return id
	return -1


func team_of(cell: Vector3i) -> int:
	## The team whose line (or lone Start Anchor) this pin is: -1 for nobody's.
	var line: Line = lines.get(int(_by_anchor.get(cell, -1)))
	if line != null:
		return line.team
	var o := m.rat_by_id(owner_of(cell))
	return o.team if o != null else -1


func has_pin(cell: Vector3i) -> bool:
	return _by_anchor.has(cell)


func take_back(rat: Rat, cell: Vector3i) -> void:
	## The owner digs up one of their own anchors: the line goes back in the pack.
	var whole := _by_anchor.has(cell)
	m.world.set_block(cell, Blocks.AIR)   # (on_block_changed lets everything go)
	if whole:
		m._give_gadget(rat, "zipline", 1)


func on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if m.replica:
		return
	if old_id == Blocks.ZIP_ANCHOR and new_id != Blocks.ZIP_ANCHOR:
		_support.erase(cell)
		for id: int in pending.keys():
			if Vector3i(pending[id]["cell"]) == cell:
				pending.erase(id)
		var line: Line = lines.get(int(_by_anchor.get(cell, -1)))
		if line != null:
			_snap(line)
	if Blocks.SOLID[new_id] == 0 and Blocks.SOLID[old_id] == 1:
		# the block a pin was stuck in is gone: so is the pin
		for anchor: Vector3i in _support.keys():
			if _support.get(anchor) == cell and m.world.get_cell(anchor) == Blocks.ZIP_ANCHOR:
				m.world.set_block(anchor, Blocks.AIR)


func _snap(line: Line) -> void:
	## An anchor broke: the twine falls and everything on it drops, keeping its speed.
	lines.erase(line.id)
	_by_anchor.erase(line.a_cell)
	_by_anchor.erase(line.b_cell)
	m.gizmo_team.erase(line.a_cell)
	var picks := _picks()
	for rd in line.riders:
		if rd.rat >= 0:
			var r := m.rat_by_id(rd.rat)
			if r != null and r.zip == line.id:
				_let_go_rat(line, rd, r, 0.0)
		else:
			var p: Match.Pickup = picks.get(rd.pick)
			if p != null and p.zip == line.id:
				_let_go_pick(line, rd, p, line.dir() * rd.v)
	line.riders.clear()
	m.fx.emit("zip_snap", (line.a() + line.b()) * 0.5, line.id)
	for cell: Vector3i in [line.a_cell, line.b_cell]:
		_support.erase(cell)
		if m.world.get_cell(cell) == Blocks.ZIP_ANCHOR:
			m.world.set_block(cell, Blocks.AIR)


# ---------------------------------------------------------------- saved maps

func to_save() -> Array:
	## Every whole line, for a saved map (a lone Start Anchor isn't one yet).
	var out: Array = []
	for line: Line in lines.values():
		out.append({"a": line.a_cell, "an": line.a_n, "b": line.b_cell, "bn": line.b_n, "team": line.team, "owner": line.owner})
	return out


func from_save(list: Variant) -> void:
	## (authority, Match.index_world, after clear_orphans) The lines as saved,
	## each checked against the grid: both pins there, each stuck in a solid
	## block, the span a length a line can be. A block built across the twine
	## since doesn't matter: a line in play lives with that too (_blocked).
	if not (list is Array):
		return
	for e: Variant in list:
		if lines.size() >= MapExtra.MAX_LINES:
			break
		if not (e is Dictionary):
			continue
		var ok := true
		for k: String in ["a", "an", "b", "bn"]:
			ok = ok and e.get(k) is Vector3i
		if not ok or not (e.get("team") is int) or not (e.get("owner") is int):
			continue
		var a: Vector3i = e["a"]
		var b: Vector3i = e["b"]
		var an: Vector3i = e["an"]
		var bn: Vector3i = e["bn"]
		var span := tie(a).distance_to(tie(b))
		if not _pin_ok(a, an) or not _pin_ok(b, bn) or span < Config.ZIP_MIN_SPAN or span > Config.ZIP_MAX_SPAN:
			continue
		var owner := int(e["owner"])
		if owner >= 0 and not m.free_mode:
			owner = -1   # (whoever strung it isn't in this match: the line is the map's, and counts against nobody's Config.ZIP_MAX_LINES)
		_string(a, a - an, b, b - bn, clampi(int(e["team"]), -1, 1), owner)


func _pin_ok(cell: Vector3i, n: Vector3i) -> bool:
	return VoxelWorld.in_bounds(cell) and VoxelWorld.in_bounds(cell - n) and absi(n.x) + absi(n.y) + absi(n.z) == 1 \
		and m.world.get_cell(cell) == Blocks.ZIP_ANCHOR and Blocks.SOLID[m.world.get_cell(cell - n)] == 1 and not _by_anchor.has(cell)


func clear_orphans() -> void:
	## (match start, a map loaded mid-game) Nothing is left of the old world's
	## lines, and nothing hangs from them.
	for r in m.rats:
		if r.zip >= 0:
			r.zip = -1
			r.net_dirty = true
	for p in m.pickups:
		p.zip = -1
	lines.clear()
	pending.clear()
	_by_anchor.clear()
	_support.clear()


# ---------------------------------------------------------------- riding

func _picks() -> Dictionary:
	var out := {}
	for p in m.pickups:
		out[p.uid] = p
	return out


func step(dt: float) -> void:
	## (authority) Lone Start Anchors time out; riders move; cheese and rats are caught.
	for id: int in pending.keys():
		var e: Dictionary = pending[id]
		e["t"] = float(e["t"]) - dt
		var r := m.rat_by_id(id)
		if float(e["t"]) <= 0.0 or r == null or m.over \
				or r.center().distance_to(tie(e["cell"])) > Config.ZIP_MAX_SPAN + 10.0:
			_cancel_id(id)
	if lines.is_empty():
		return
	var picks := _picks()
	for line: Line in lines.values():
		_step_line(line, picks, dt)
	_catch_cheese()
	_catch_rats()


func _step_line(line: Line, picks: Dictionary, dt: float) -> void:
	if line.riders.is_empty():
		return
	line.riders.sort_custom(func(x: Rider, y: Rider) -> bool: return x.s > y.s)   # (front first)
	var d := line.dir()
	var total := line.length()
	var pull := line.pull()
	var ahead: Rider = null
	var i := 0
	while i < line.riders.size():
		var rd := line.riders[i]
		var r: Rat = m.rat_by_id(rd.rat) if rd.rat >= 0 else null
		var p: Match.Pickup = picks.get(rd.pick) if rd.pick >= 0 else null
		# gone, bonked, grabbed or blown off since last step?
		var off := false
		if rd.rat >= 0:
			if r == null or r.zip != line.id:
				off = true
			elif r.held_by >= 0 or m.over or r.in_barrel >= 0 or r.printing > 0.0 or m.capture.carrying(r):
				_let_go_rat(line, rd, r, 0.0)   # (grabbed, or holding what no pin can carry)
				off = true
			elif rd.set_vel != Vector3.ZERO and r.vel.distance_to(rd.set_vel) > Config.ZIP_KNOCK:
				var thrown := r.vel   # (a bonk, a blast, a shot: off it goes, the way that sent it)
				_let_go_rat(line, rd, r, 0.0)
				r.vel = thrown
				m.fx.emit("zip_knock", r.position, line.id)
				off = true
			elif r.stun > 0.0:
				_let_go_rat(line, rd, r, 0.0)   # (dazed)
				off = true
		elif p == null or p.zip != line.id:
			off = true
		elif p.yank or p.relay_to >= 0 or p.vel.distance_to(rd.set_vel) > Config.ZIP_KNOCK:
			_let_go_pick(line, rd, p, p.vel)   # (Grapple Gloves, a blast, a shot: it goes where that sent it)
			m.fx.emit("zip_knock", p.pos, line.id)
			off = true
		if off:
			line.riders.remove_at(i)
			continue
		rd.v = clampf(rd.v + pull * dt, Config.ZIP_SPOOL_SPEED, Config.ZIP_MAX_SPEED)
		var to := rd.s + rd.v * dt
		if ahead != null and to > ahead.s - Config.ZIP_SPACING:
			to = maxf(rd.s, ahead.s - Config.ZIP_SPACING)   # (keeps its place behind the pin in front)
			rd.v = minf(rd.v, ahead.v)
		if _blocked(line, to, r):
			# something was built across the twine after it was strung: the pin
			# jams there and lets go (dig the block out and the line runs again)
			if r != null:
				_let_go_rat(line, rd, r, 0.0)
			else:
				_let_go_pick(line, rd, p, Vector3.ZERO)
			m.fx.emit("zip_release", line.point(rd.s), line.id)
			line.riders.remove_at(i)
			continue
		rd.s = to
		if rd.s >= total - STOP:
			# the End Anchor's stopper: the pin pops open
			rd.s = total - STOP
			if r != null:
				_place_rat(line, rd, r)
				_let_go_rat(line, rd, r, 0.0)
			else:
				_place_pick(line, rd, p)
				var out := Vector3(d.x, 0.0, d.z)
				out = out.normalized() if out.length() > 0.05 else Vector3.ZERO
				_clear_anchor(line, p, out)
				_let_go_pick(line, rd, p, out * Config.ZIP_HANDOFF)
				p.coast = true   # (flicked on by the stopper: it rolls a little, rather than stopping under the pin)
				_touched(line, p)
			m.fx.emit("zip_release", line.point(rd.s), line.id)
			line.riders.remove_at(i)
			continue
		if r != null:
			_place_rat(line, rd, r)
		else:
			_place_pick(line, rd, p)
		ahead = rd
		i += 1


func _blocked(line: Line, s: float, r: Rat) -> bool:
	## Whether the twine just ahead of `s` runs into a block (check() only
	## looks when the line is strung). A rat's own Team Gate lets it through.
	var at := line.point(minf(s + BLOCK_AHEAD, line.length() - STOP))
	if not m.world.solid_point(at):
		return false
	return r == null or m.world.gate_at(Vector3i(at.floor())) != r.team


func _place_rat(line: Line, rd: Rider, r: Rat) -> void:
	r.position = line.point(rd.s) - Vector3(0, Config.ZIP_RAT_HANG, 0)
	r.vel = line.dir() * rd.v
	rd.set_vel = r.vel
	r.on_floor = false
	r.slamming = false
	r.gliding = false


func _place_pick(line: Line, rd: Rider, p: Match.Pickup) -> void:
	# it dangles under the pin and swings a little, more the faster it goes
	var sway := sin(m.time * 3.1 + float(p.uid) * 1.7) * Config.ZIP_SWAY * clampf(rd.v / Config.ZIP_SPOOL_SPEED, 0.5, 1.6)
	p.pos = line.point(rd.s) - Vector3(0, Config.ZIP_HANG, 0) + line.side() * sway
	p.vel = line.dir() * rd.v
	rd.set_vel = p.vel


func _let_go_rat(line: Line, rd: Rider, r: Rat, hop: float) -> void:
	r.zip = -1
	r.zip_until = m.time + Config.ZIP_RECATCH
	r.vel = line.dir() * rd.v + Vector3(0, hop, 0)
	r.on_floor = false
	r.jumps_left = 1      # (a double jump is still to come; after it, Jump again is a Ground Slam)
	r.net_dirty = true


func _clear_anchor(line: Line, p: Match.Pickup, out: Vector3) -> void:
	## An End Anchor pinned to the floor: cheese let go under the pin would
	## come to rest inside the anchor's own cell (it isn't solid) and sit
	## there. Set it down just past the anchor, the way the line was going.
	var c := Vector3i((p.pos + Vector3(0, 0.2, 0)).floor())
	for i in 4:
		if Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] != 0:
			break
		c += Vector3i.DOWN
	if c != line.b_cell or out == Vector3.ZERO:
		return
	var past := Vector3(line.b_cell) + Vector3(0.5, 0.15, 0.5) + out * 0.9
	if not m.world.solid_point(past) and not m.world.solid_point(past + Vector3(0, 0.5, 0)):
		p.pos = past


func _let_go_pick(line: Line, _rd: Rider, p: Match.Pickup, vel: Vector3) -> void:
	p.zip = -1
	p.zip_last = line.id
	p.zip_until = m.time + Config.ZIP_RECATCH
	p.vel = vel


func _touched(line: Line, p: Match.Pickup) -> void:
	## Caught or handed on: one more Cheese Express gizmo, and a moon cheese's
	## 30 s untouched timer starts over (Express State then cancels it).
	if p.moon_idle >= 0.0:
		p.moon_idle = Config.MOON_IDLE
	CheeseExpress.touch(m, p, line.a_cell, line.team, line.owner)


func _room(line: Line, s: float) -> bool:
	for rd in line.riders:
		if absf(rd.s - s) < Config.ZIP_SPACING:
			return false
	return true


func _near(line: Line, at: Vector3, reach: float) -> float:
	## How far along the line `at` touches the twine (within `reach`), or -1.
	var a := line.a()
	var total := line.length()
	var s := clampf((at - a).dot(line.dir()), 0.0, total)
	if line.point(s).distance_to(at) > reach:
		return -1.0
	return s


func jammed(line: Line) -> bool:
	## Grape Jam on either pin: nothing new hooks on (riders already on it carry on).
	var jam := m.world.jam
	return not jam.is_empty() and (jam.has(line.a_cell) or jam.has(line.b_cell))


func _catch_cheese() -> void:
	for p in m.pickups:
		if p.zip >= 0 or p.rig or p.yank or p.relay_to >= 0 or not CheeseExpress.expressable(p):
			continue   # (on a pin already, in a Scissor Grabber's or Sticky Hand's grip, or on its way to a rat)
		for line: Line in lines.values():
			if (p.zip_last == line.id and m.time < p.zip_until) or jammed(line):
				continue
			var s := _near(line, p.pos, Config.ZIP_CATCH)
			if s < 0.0 and p.pos.distance_to(line.a()) <= Config.ZIP_ANCHOR_CATCH:
				s = 0.0    # (it met the Start Anchor itself)
			if s < 0.0 or s > line.length() - STOP - 0.6 or not _room(line, s) or _blocked(line, s + 0.3, null):
				continue   # (...or it would be let go again at once: a block right ahead)
			var rd := Rider.new()
			rd.pick = p.uid
			rd.s = s
			rd.v = clampf(p.vel.dot(line.dir()), Config.ZIP_SPOOL_SPEED, Config.ZIP_MAX_SPEED)
			line.riders.append(rd)
			p.zip = line.id
			_place_pick(line, rd, p)
			_touched(line, p)
			m.fx.emit("zip_catch", line.point(s), line.id)
			break


func _can_ride(r: Rat) -> bool:
	return r.zip < 0 and m.time >= r.zip_until and r.stun <= 0.0 and r.held_by < 0 and r.in_barrel < 0 \
		and r.operating < 0 and not r.flying and not m.over and not m.capture.carrying(r) and r.printing <= 0.0 and r.clip_t <= 0.0


func _catch_rats() -> void:
	## A rat that jumps into the twine grabs a pin.
	for r in m.rats:
		if r.on_floor or not _can_ride(r):
			continue
		var paws := r.position + Vector3(0, Rat.HEIGHT, 0)
		for line: Line in lines.values():
			var s := _near(line, paws, Config.ZIP_CATCH_RAT)
			if s < 0.0 or s > line.length() - STOP - 1.0 or not _room(line, s) or _blocked(line, s + 0.3, r) or jammed(line):
				continue
			_mount(line, r, s)
			break


func start_near(rat: Rat) -> Line:
	## The line whose Start Anchor this rat is standing at (Interact hooks on), or null.
	var best: Line = null
	var best_d := Config.ZIP_BOARD_REACH
	for line: Line in lines.values():
		var d := rat.center().distance_to(line.a())
		if d < best_d and not jammed(line):
			best_d = d
			best = line
	return best


func try_board(rat: Rat) -> String:
	## Interact at a Start Anchor: hook on at the very start.
	if m.remote != null:
		return m.remote.act("zip_board", [])
	var line := start_near(rat)
	if line == null:
		return "Stand at a clothesline's first pin to hook on"
	if m.capture.carrying(rat):
		return "The Giant Cheese Wheel is too heavy for a clothespin"
	if not _can_ride(rat):
		return ""
	if not _room(line, 0.0):
		return "Wait for the pin ahead to move on"
	if _blocked(line, 0.3, rat):
		return "The twine is blocked right ahead"
	_mount(line, rat, 0.0)
	return ""


func _mount(line: Line, r: Rat, s: float) -> void:
	var rd := Rider.new()
	rd.rat = r.id
	rd.s = s
	rd.v = clampf(r.vel.dot(line.dir()), Config.ZIP_SPOOL_SPEED, Config.ZIP_MAX_SPEED)
	line.riders.append(rd)
	r.zip = line.id
	r.spring_skid = false   # (an Angle Spring's throw ends here: no skid braking when it lets go)
	r.net_dirty = true
	_place_rat(line, rd, r)
	m.fx.emit("zip_catch", line.point(s), line.id)


func dismount(rat: Rat) -> void:
	## Jump: let go where you are, keeping your speed along the line.
	if m.remote != null:
		m.remote.act("zip_off", [])
		return
	var line: Line = lines.get(rat.zip)
	if line == null:
		rat.zip = -1
		return
	for i in line.riders.size():
		var rd := line.riders[i]
		if rd.rat == rat.id:
			_let_go_rat(line, rd, rat, Config.ZIP_HOP)
			line.riders.remove_at(i)
			m.fx.emit("zip_release", line.point(rd.s), line.id)
			return
	rat.zip = -1


func drop(rat: Rat) -> void:
	## (authority) Off the line with no hop: the rat is being put somewhere
	## else (a respawn, sent home). Without this the next step would set it
	## straight back under its pin.
	if rat.zip < 0:
		return
	var line: Line = lines.get(rat.zip)
	if line != null:
		for i in line.riders.size():
			if line.riders[i].rat == rat.id:
				line.riders.remove_at(i)
				break
	rat.zip = -1
	rat.zip_until = m.time + Config.ZIP_RECATCH
	rat.net_dirty = true


func told(r: Rat, line_id: int) -> void:
	## (replica) The server says which line our own rat is on (-1: none). Let
	## go of one, it has what the host's rat gets in _let_go_rat: a double
	## jump still to come, and no Ground Slam carried over.
	if r.zip >= 0 and line_id < 0:
		r.jumps_left = 1
		r.slamming = false
	r.zip = line_id


func rider_of(rat: Rat) -> Rider:
	var line: Line = lines.get(rat.zip)
	if line != null:
		for rd in line.riders:
			if rd.rat == rat.id:
				return rd
	return null


func enemy_of(p: Match.Pickup, r: Rat) -> bool:
	## Whether `r` may snatch (or knock down) the cheese hanging on a pin:
	## the line's own team leaves its delivery alone.
	var line: Line = lines.get(p.zip)
	return line == null or line.team != r.team


func snatch(p: Match.Pickup) -> void:
	## (authority) A rat got hold of dangling cheese: it is off the pin.
	var line: Line = lines.get(p.zip)
	p.zip = -1
	if line == null:
		return
	p.zip_last = line.id
	p.zip_until = m.time + Config.ZIP_RECATCH
	for i in line.riders.size():
		if line.riders[i].pick == p.uid:
			line.riders.remove_at(i)
			break
	m.fx.emit("zip_knock", p.pos, line.id)


# ---------------------------------------------------------------- online

func snapshot() -> Dictionary:
	var ls: Array = []
	for line: Line in lines.values():
		var rs: Array = []
		for rd in line.riders:
			rs.append([rd.rat, rd.pick, snappedf(rd.s, 0.01), snappedf(rd.v, 0.01)])
		ls.append([line.id, line.a_cell, line.a_n, line.b_cell, line.b_n, line.team, line.owner, rs])
	var ps: Array = []
	for id: int in pending:
		ps.append([id, pending[id]["cell"], pending[id]["n"]])
	return {"l": ls, "p": ps}


func apply(raw: Variant) -> void:
	## A replica: the server's lines, who is on them, and the lone Start Anchors.
	var fresh := {}
	var wait := {}
	var riding := {}
	if raw is Dictionary:
		for e: Variant in (raw as Dictionary).get("l", []):
			if not (e is Array) or (e as Array).size() < 8 or not (e[1] is Vector3i) or not (e[3] is Vector3i):
				continue
			var line := Line.new()
			line.id = int(e[0])
			line.a_cell = e[1]
			line.a_n = e[2] if e[2] is Vector3i else Vector3i.UP
			line.b_cell = e[3]
			line.b_n = e[4] if e[4] is Vector3i else Vector3i.UP
			line.team = int(e[5])
			line.owner = int(e[6])
			if e[7] is Array:
				for q: Variant in e[7]:
					if q is Array and (q as Array).size() >= 4:
						var rd := Rider.new()
						rd.rat = int(q[0])
						rd.pick = int(q[1])
						rd.s = float(q[2])
						rd.v = float(q[3])
						line.riders.append(rd)
						if rd.rat >= 0:
							riding[rd.rat] = line.id
			fresh[line.id] = line
		for e: Variant in (raw as Dictionary).get("p", []):
			if e is Array and (e as Array).size() >= 3 and e[1] is Vector3i:
				wait[int(e[0])] = {"cell": e[1], "n": e[2] if e[2] is Vector3i else Vector3i.UP, "t": 1.0}
	lines = fresh
	pending = wait
	for r in m.rats:
		if not r.net_local:
			r.zip = int(riding.get(r.id, -1))   # (our own rat's comes with the server's corrections)


func glide(dt: float) -> void:
	## A replica, between snapshots: pins keep sliding at the speed they had.
	for line: Line in lines.values():
		var stop := line.length() - STOP
		for rd in line.riders:
			rd.s = minf(rd.s + rd.v * dt, stop)


func pin(r: Rat) -> void:
	## Our own rat, on a replica or the authority alike: under its pin.
	var line: Line = lines.get(r.zip)
	var rd := rider_of(r)
	if line != null and rd != null:
		_place_rat(line, rd, r)
