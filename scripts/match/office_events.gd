class_name OfficeEvents
## Two Extras for Cheese Race and Scrap Race, run on the authority:
##
##  - Paper Shredder Blizzard ("blizzard"): from BLIZZARD_FIRST, every
##    BLIZZARD_GAP_* seconds a shredder whirrs for BLIZZARD_WARN seconds, then
##    a layer of Paper Snow settles on the open ground: one block deep, in the
##    air cell on top of whatever is there (a belt, a trap and a pad stay where
##    they are, buried), never on a base, in a liquid or on more Paper Snow.
##    Paper Snow breaks in one hit and gives nothing to build with; now and then
##    a stray paperclip inside it is worth +1 scrap (Match._break).
##    At most BLIZZARD_MAX blocks of it lie about at once.
##  - Dog Sniff ("dog_sniff"): from SNIFF_FIRST, every SNIFF_GAP_* seconds a
##    giant paper dog nose comes down over an open spot (warned for SNIFF_WARN
##    s), sniffs everything in the open within SNIFF_RADIUS toward it for
##    SNIFF_INHALE s (rats, loose cheese, Moon Cheese, Mobile TNT), then
##    sneezes it all back out (ACHOO) and goes away. No damage; a rat right
##    under it drops a cheese. Under cover you are safe.
##
## Block changes reach players' games as usual; the nose is in snapshots ("ds")
## and its moments are effects.

const IDLE := 0
const WARN := 1
const INHALE := 2
const SETTLE := 3

var m: Match
var _rng := RandomNumberGenerator.new()

# blizzard
var blizzards := 0
var _bliz_next := Config.BLIZZARD_FIRST
var _bliz_warn := -1.0             # seconds until the snow settles (-1: not whirring)
var snow: Dictionary = {}          # Vector3i -> true: Paper Snow laid (pruned when dug)
var _snow_left := 0                # blocks the pass under way may still lay
var _snow_tries := 0               # drifts it may still try
var _snow_laid := 0                # blocks it has laid so far

# dog sniff
var sniffs := 0
var _sniff_next := Config.SNIFF_FIRST
var phase := IDLE
var phase_t := 0.0                 # seconds into this phase
var nose := Vector3.ZERO           # the spot on the ground under the nose
var _tug := 0.0
var _caught: Dictionary = {}       # rat id -> true: rats in the sniff when it sneezes


func _init(p_match: Match) -> void:
	m = p_match
	_rng.seed = int(m.settings.get("seed", 1)) * 71 + 29


func scale_gaps(k: float) -> void:
	## Time Between Events changed mid-match.
	_bliz_next = m.rescale(_bliz_next, k, Config.BLIZZARD_GAP_MAX)
	_sniff_next = m.rescale(_sniff_next, k, Config.SNIFF_GAP_MAX)


func on(id: String) -> bool:
	return m.has_mutator(id) and not m.free_mode and not m.lobby \
		and not m.menagerie.on and not m.capture.on


func step(dt: float) -> void:
	if m.setup_phase.active or m.over:
		return
	if on("blizzard"):
		_blizzard_step(dt)
	if phase != IDLE:
		_sniff_step(dt)
	elif on("dog_sniff"):
		_sniff_next -= dt
		if _sniff_next <= 0.0:
			_sniff_next = _rng.randf_range(Config.SNIFF_GAP_MIN, Config.SNIFF_GAP_MAX) * m.event_gap()
			var at := pick_spot()
			if at != Vector3.INF:
				sniff(at)
			else:
				_sniff_next = 4.0


func glide(dt: float) -> void:
	## (players' games) the nose keeps moving between snapshots
	if phase != IDLE:
		phase_t += dt


# ---------------------------------------------------------------- blizzard

func _blizzard_step(dt: float) -> void:
	if settling():
		settle(Config.BLIZZARD_PER_TICK)
		return
	if _bliz_warn >= 0.0:
		_bliz_warn -= dt
		if _bliz_warn < 0.0:
			begin_snow()
		return
	_bliz_next -= dt
	if _bliz_next <= 0.0:
		_bliz_next = _rng.randf_range(Config.BLIZZARD_GAP_MIN, Config.BLIZZARD_GAP_MAX) * m.event_gap()
		start_blizzard()


func start_blizzard() -> void:
	_bliz_warn = Config.BLIZZARD_WARN
	blizzards += 1
	m.fx.emit("blizzard_warn", Vector3(VoxelWorld.SX * 0.5, 0, VoxelWorld.SZ * 0.5), Config.BLIZZARD_WARN)
	m.toast.emit("PAPER SHREDDER BLIZZARD! Lanes are about to be buried.", -1)


static func near_base(x: int, z: int, margin: float) -> bool:
	for t in 2:
		var b := MapGenerator.base_zone(t)
		if x >= b.position.x - margin and x < b.end.x + margin and z >= b.position.z - margin and z < b.end.z + margin:
			return true
	return false


func snow_cell(x: int, z: int) -> Vector3i:
	## Where Paper Snow would settle in this column, or (-1,-1,-1): the air
	## cell above the top of whatever is there, a flat gizmo or trap included.
	var none := Vector3i(-1, -1, -1)
	if near_base(x, z, 2.0):
		return none
	for y in range(VoxelWorld.SY - 2, 0, -1):
		var c := Vector3i(x, y, z)
		var id := m.world.get_cell(c)
		if id == Blocks.AIR:
			continue
		# the first thing from the sky down: settle on it, if it can hold snow
		if id == Blocks.WATER or id == Blocks.LAVA or id == Blocks.PAPER_SNOW or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED or id == Blocks.SETUP_WALL:
			return none
		var above := c + Vector3i(0, 1, 0)
		if y + 1 >= VoxelWorld.SY - 2 or m.world.get_cell(above) != Blocks.AIR:
			return none
		return above
	return none


func begin_snow() -> void:
	## The snow starts to settle: the pass is spread over the next ticks
	## (BLIZZARD_PER_TICK drifts each), so no single tick scans the whole map.
	_prune()
	_snow_left = mini(Config.BLIZZARD_MAX - snow.size(), Config.BLIZZARD_PER_PASS)
	_snow_tries = Config.BLIZZARD_PER_PASS * 3
	_snow_laid = 0
	m.fx.emit("blizzard", Vector3(VoxelWorld.SX * 0.5, 0, VoxelWorld.SZ * 0.5), _snow_left)


func settling() -> bool:
	return _snow_left > 0 and _snow_tries > 0


func settle(drifts: int) -> int:
	## Lay up to `drifts` drifts of the pass under way (a column and its three
	## neighbours each). Returns the blocks laid by this call.
	var laid := 0
	while drifts > 0 and settling():
		drifts -= 1
		_snow_tries -= 1
		var x := _rng.randi_range(2, VoxelWorld.SX - 3)
		var z := _rng.randi_range(2, VoxelWorld.SZ - 3)
		for k in 4:   # (drifts: a few neighbours with each column, so lanes really fill)
			if _snow_left <= 0:
				break
			var cx := clampi(x + (k % 2), 1, VoxelWorld.SX - 2)
			var cz := clampi(z + (k / 2), 1, VoxelWorld.SZ - 2)
			var c := snow_cell(cx, cz)
			if c.x < 0 or _rat_in(c):
				continue
			m.world.set_block(c, Blocks.PAPER_SNOW)
			snow[c] = true
			_snow_left -= 1
			laid += 1
	_snow_laid += laid
	return laid


func lay_snow() -> int:
	## A whole pass at once (tests, Free Build): returns how many blocks settled.
	begin_snow()
	settle(1 << 30)
	return _snow_laid


func _rat_in(c: Vector3i) -> bool:
	for r in m.rats:
		if Vector3i(floori(r.position.x), floori(r.position.y), floori(r.position.z)) == c \
				or Vector3i(floori(r.position.x), floori(r.position.y) + 1, floori(r.position.z)) == c:
			return true
	return false


func _prune() -> void:
	for c: Vector3i in snow.keys():
		if m.world.get_cell(c) != Blocks.PAPER_SNOW:
			snow.erase(c)


func paperclip(rat: Rat, cell: Vector3i) -> bool:
	## A Paper Snow block just broke under `rat`'s paws: a stray paperclip?
	snow.erase(cell)
	if rat == null or _rng.randf() >= Config.PAPERCLIP_CHANCE:
		return false
	rat.scrap += 1
	if m.scrap_race:
		rat.scrap_held += 1
	m.tally(rat, "scrap", 1)
	m.fx.emit("paperclip", Vector3(cell) + Vector3(0.5, 0.5, 0.5), 1)
	return true


# ---------------------------------------------------------------- dog sniff

func pick_spot() -> Vector3:
	## Somewhere open: over loose cheese or a rat in the open when there is one
	## (mid-field preferred), never near a base. Vector3.INF: nowhere suitable.
	var choices: Array[Vector3] = []
	for p in m.pickups:
		if p.kind == "cheese":
			choices.append(p.pos)
	for r in m.rats:
		choices.append(r.position)
	for i in 6:
		choices.append(Vector3(VoxelWorld.SX * _rng.randf_range(0.3, 0.7), VoxelWorld.SY - 2, VoxelWorld.SZ * _rng.randf_range(0.3, 0.7)))
	var ok: Array[Vector3] = []
	for c in choices:
		var x := floori(c.x)
		var z := floori(c.z)
		if x < 4 or z < 4 or x >= VoxelWorld.SX - 4 or z >= VoxelWorld.SZ - 4 or near_base(x, z, Config.SNIFF_RADIUS * 0.6):
			continue
		ok.append(Vector3(x + 0.5, m.meteors.surface(x, z), z + 0.5))
	return ok[_rng.randi() % ok.size()] if not ok.is_empty() else Vector3.INF


func sniff(at: Vector3) -> void:
	nose = at
	phase = WARN
	phase_t = 0.0
	sniffs += 1
	_caught.clear()
	m.fx.emit("sniff_warn", nose, Config.SNIFF_WARN)
	m.toast.emit("GIANT DOG SNIFF INCOMING!", -1)


func nose_height() -> float:
	## The nose tip's height above the ground spot: lowering in, hovering, away.
	match phase:
		WARN:
			return lerpf(Config.SNIFF_HIGH, Config.SNIFF_LOW, smoothstep(0.0, 1.0, phase_t / Config.SNIFF_WARN))
		INHALE:
			return Config.SNIFF_LOW
		SETTLE:
			return lerpf(Config.SNIFF_LOW, Config.SNIFF_HIGH, smoothstep(0.0, 1.0, phase_t / Config.SNIFF_SETTLE))
	return Config.SNIFF_HIGH


func open_above(pos: Vector3) -> bool:
	return m.cats.open_sky(pos)


func in_reach(pos: Vector3) -> bool:
	return pos.distance_to(nose) <= Config.SNIFF_RADIUS and absf(pos.y - nose.y) < Config.SNIFF_RADIUS * 0.7 and open_above(pos)


func _sniff_step(dt: float) -> void:
	phase_t += dt
	match phase:
		WARN:
			if phase_t >= Config.SNIFF_WARN:
				phase = INHALE
				phase_t = 0.0
				_tug = 0.0
				m.fx.emit("sniff_inhale", nose, Config.SNIFF_INHALE)
		INHALE:
			_tug -= dt
			if _tug <= 0.0:
				_tug = Config.SNIFF_TUG_EVERY
				inhale()
			if phase_t >= Config.SNIFF_INHALE:
				sneeze()
				phase = SETTLE
				phase_t = 0.0
		SETTLE:
			if phase_t >= Config.SNIFF_SETTLE:
				phase = IDLE
				phase_t = 0.0


static func _sniffable(p: Match.Pickup) -> bool:
	return p.kind == "cheese" or p.kind == "moon" or p.kind == "moon_big"


func _toward(pos: Vector3) -> Vector3:
	var d := Vector3(nose.x - pos.x, 0.0, nose.z - pos.z)
	return d.normalized() if d.length() > 0.3 else Vector3.ZERO


func inhale() -> void:
	## One tug of the sniff (every SNIFF_TUG_EVERY s): everything in the open
	## within reach gets a gentle pull toward the nose. A rat can run or dash
	## against it; under cover it can't reach you.
	for r in m.rats:
		if m.in_base(r) or r.held_by >= 0 or r.zip >= 0 or r.in_barrel >= 0 or not in_reach(r.position):
			continue
		_caught[r.id] = true
		var pull := _toward(r.position) * Config.SNIFF_PULL
		var h := Vector2(r.vel.x + pull.x, r.vel.z + pull.z)
		if h.length() > Config.SNIFF_PULL_MAX:
			h = h.normalized() * Config.SNIFF_PULL_MAX
		r.vel = Vector3(h.x, maxf(r.vel.y, Config.SNIFF_LIFT), h.y)
		r.knock = maxf(r.knock, 0.12)
		r.net_dirty = true
	for p in m.pickups:
		if not _sniffable(p) or not in_reach(p.pos):
			continue
		var pull := _toward(p.pos) * Config.SNIFF_PULL
		p.vel = Vector3(p.vel.x + pull.x, maxf(p.vel.y, Config.SNIFF_LIFT), p.vel.z + pull.z).limit_length(Config.SNIFF_PULL_MAX)
	for s in m.dynamite.sticks:
		if s.stuck or s.held_by >= 0 or s.clip or not in_reach(s.pos):
			continue
		s.resting = false
		var pull := _toward(s.pos) * Config.SNIFF_PULL
		s.vel = Vector3(s.vel.x + pull.x, maxf(s.vel.y, Config.SNIFF_LIFT), s.vel.z + pull.z).limit_length(Config.SNIFF_PULL_MAX)


func _away(pos: Vector3) -> Vector3:
	var d := Vector3(pos.x - nose.x, 0.0, pos.z - nose.z)
	if d.length() < 0.3:
		var a := _rng.randf() * TAU
		d = Vector3(cos(a), 0, sin(a))
	return d.normalized()


func sneeze() -> void:
	## ACHOO: everything the sniff caught (and anything in the open under it)
	## blasts outward and up. No damage; a rat right at the middle drops a cheese.
	m.fx.emit("sneeze", nose, Config.SNIFF_RADIUS)
	for r in m.rats:
		if m.in_base(r) or r.held_by >= 0 or r.zip >= 0 or r.in_barrel >= 0:
			continue
		if not _caught.has(r.id) and not in_reach(r.position):
			continue
		var out := _away(r.position) * Config.SNEEZE_SPEED
		r.vel = Vector3(out.x, Config.SNEEZE_POP, out.z)
		r.knock = 0.4
		r.net_dirty = true
		if r.carried > 0 and Vector2(r.position.x - nose.x, r.position.z - nose.z).length() <= Config.SNEEZE_DROP_RANGE:
			m.drop_carried(r, 1, 1.0)
		m.fx.emit("sneezed", r.position, r.id)
	for p in m.pickups:
		if not _sniffable(p) or not in_reach(p.pos):
			continue
		var out := _away(p.pos) * Config.SNEEZE_SPEED
		p.vel = Vector3(out.x, Config.SNEEZE_POP, out.z)
	for s in m.dynamite.sticks:
		if s.stuck or s.held_by >= 0 or s.clip or not in_reach(s.pos):
			continue
		s.resting = false
		var out := _away(s.pos) * Config.SNEEZE_SPEED
		s.vel = Vector3(out.x, Config.SNEEZE_POP, out.z)
	_caught.clear()


# ---------------------------------------------------------------- online

func snapshot() -> Array:
	return [phase, phase_t, nose] if phase != IDLE else []


func apply(raw: Variant) -> void:
	if raw is Array and (raw as Array).size() == 3:
		phase = int(raw[0])
		phase_t = float(raw[1])
		nose = raw[2]
	else:
		phase = IDLE
