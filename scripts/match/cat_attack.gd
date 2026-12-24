class_name CatSystem
## The Cat Attack match option (an Extra). Every so often a giant cat takes a
## swipe at a rat out in the open: the paw's shadow appears over the rat and
## grows for CAT_WARN seconds while the paw comes down (run!), then it slams.
## Everyone under it is squished flat: they drop their cheese right there,
## lie flattened for CAT_SQUISH seconds, then pop back to their base. The paw
## breaks nothing. Rats underground and rats at their base are safe.
##
## The authority decides everything; players' games get the paws in
## snapshots, and the squish as an effect plus the usual movement corrections.

class Paw:
	var uid := 0
	var target := Vector3.ZERO    # the spot it slams (on the ground)
	var t := 0.0                  # seconds since the shadow appeared
	var time := Config.CAT_WARN   # when it slams
	var slammed := false

	func height() -> float:
		## The paw pad's height above the target: high up while the shadow
		## grows, a quick drop at the end, a moment on the ground, then away.
		if t < time - 0.35:
			return lerpf(Config.CAT_HEIGHT, 7.0, clampf(t / maxf(time - 0.35, 0.01), 0.0, 1.0))
		if t < time:
			return lerpf(7.0, 0.0, (t - (time - 0.35)) / 0.35)
		if t < time + Config.CAT_LINGER:
			return 0.0
		return (t - time - Config.CAT_LINGER) * 30.0

	func done() -> bool:
		return t > time + Config.CAT_LINGER + 1.5


var m: Match
var list: Array[Paw] = []
var next_in := Config.CAT_FIRST
var swipes := 0
var _squished: Dictionary = {}   # rat id -> seconds left lying flat (authority)
var _rng := RandomNumberGenerator.new()
var _uid := 1


func _init(p_match: Match) -> void:
	m = p_match
	_rng.seed = int(m.settings.get("seed", 1)) * 97 + 3


func enabled() -> bool:
	return m.has_mutator("cat_attack") and not m.free_mode


func step(dt: float) -> void:
	## Authority only. (A paw already on its way lands whether or not the
	## mutator is on: Free Build's Sandbox calls one down with swipe().)
	if not enabled() and list.is_empty() and _squished.is_empty():
		return
	if enabled() and not m.over:
		next_in -= dt
		if next_in <= 0.0:
			next_in = _rng.randf_range(Config.CAT_GAP_MIN, Config.CAT_GAP_MAX) * m.event_gap()
			var who := pick_target()
			if who != null:
				swipe(who.position)
			else:
				next_in = 3.0   # nobody out in the open: look again shortly
	for p in list.duplicate():
		p.t += dt
		if not p.slammed and p.t >= p.time:
			p.slammed = true
			slam(p)
		if p.done():
			list.erase(p)
	for id: int in _squished.keys():
		_squished[id] = float(_squished[id]) - dt
		if float(_squished[id]) <= 0.0:
			_squished.erase(id)
			var r := m.rat_by_id(id)
			if r != null and not m.menagerie.downed.has(id):   # (knocked out meanwhile: that takes it home)
				m.send_home(r)


func pick_target() -> Rat:
	## A random rat out in the open (sky above it), not at its base, not
	## already squished.
	var choices: Array[Rat] = []
	for r in m.rats:
		if r.is_bot and _rng.randf() < 0.5:
			continue   # (players get picked a bit more often than bots)
		if _squished.has(r.id) or m.menagerie.downed.has(r.id) or m.in_base(r) or not open_sky(r.position):
			continue
		choices.append(r)
	if choices.is_empty():
		for r in m.rats:
			if not _squished.has(r.id) and not m.menagerie.downed.has(r.id) and not m.in_base(r) and open_sky(r.position):
				choices.append(r)
	return choices[_rng.randi() % choices.size()] if not choices.is_empty() else null


func open_sky(pos: Vector3) -> bool:
	## Nothing solid between here and the top of the world.
	var x := floori(pos.x)
	var z := floori(pos.z)
	for y in range(floori(pos.y) + 2, VoxelWorld.SY):
		if Blocks.SOLID[m.world.get_cell(Vector3i(x, y, z))] != 0:
			return false
	return true


func swipe(at: Vector3) -> Paw:
	## A paw on its way down at `at` (on the ground there).
	var p := Paw.new()
	p.uid = _uid
	_uid += 1
	p.target = Vector3(at.x, m.meteors.surface(floori(at.x), floori(at.z), floori(at.y) + 1), at.z)
	list.append(p)
	swipes += 1
	m.fx.emit("cat_warn", p.target, Config.CAT_WARN)   # (the growing shadow and the mrrow are the warning: no HUD marker)
	return p


func slam(p: Paw) -> void:
	m.fx.emit("cat_slam", p.target, Config.CAT_RADIUS)
	for r in m.rats:
		var d := Vector2(r.position.x - p.target.x, r.position.z - p.target.z).length()
		if d > Config.CAT_RADIUS or absf(r.position.y - p.target.y) > 2.5 or _squished.has(r.id) \
				or m.menagerie.downed.has(r.id):   # (knocked out: already on its way home)
			continue
		if m.in_base(r) or not open_sky(r.position):
			continue   # (at home, or under cover: safe)
		squish(r)


func forget(r: Rat) -> void:
	_squished.erase(r.id)


func squish(r: Rat) -> void:
	## Flattened: the cheese stays where it happened, and the rat goes home
	## after lying flat for a moment.
	m.siege.release(r)
	m.capture.drop(r)   # (Capture the Cheese: a carried wheel falls too)
	if r.carried > 0:
		m.drop_carried(r, r.carried, 1.0)
	r.vel = Vector3.ZERO
	r.stun = Config.CAT_SQUISH + 0.2
	r.knock = 0.0
	_squished[r.id] = Config.CAT_SQUISH
	m.tally(r, "bonked")
	m.count(r, "squished")
	m.fx.emit("squish", r.position, r.id)
	m.got_you(r, "Cat paw!", "run from the big shadow on the ground")


func is_squished(r: Rat) -> bool:
	return _squished.has(r.id)


# ---------------------------------------------------------------- online

func snapshot() -> Array:
	var out: Array = []
	for p in list:
		out.append([p.uid, p.target, p.t, p.time])
	return out


func apply(raw: Variant) -> void:
	var by_uid := {}
	for p in list:
		by_uid[p.uid] = p
	var out: Array[Paw] = []
	if raw is Array:
		for e: Variant in raw:
			if not (e is Array) or (e as Array).size() < 4:
				continue
			var p: Paw = by_uid.get(int(e[0]))
			if p == null:
				p = Paw.new()
				p.uid = int(e[0])
			p.target = e[1]
			p.t = float(e[2])
			p.time = float(e[3])
			p.slammed = p.t >= p.time
			out.append(p)
	list = out


func glide(dt: float) -> void:
	for p in list:
		p.t += dt
