class_name DebrisView
extends Node3D
## Tumbling paper debris: when a block breaks, a few chunky card cubes in the
## block's colour fly out, bounce off the terrain, roll to a stop and shrink
## away. A blast throws the chunks of everything it breaks outward from its
## centre. Presentation only (made and fed by MatchView from the "break" and
## "boom" effects, and from the grid's own block_changed just after a boom,
## since a blast breaks its blocks quietly): nothing here is gameplay, and
## nothing goes on the wire.
##
## Cheap by construction: one MultiMesh of unit cubes for every chunk in the
## match (one draw call), a fixed ring of `cap` chunks (the oldest is reused),
## and each moving chunk costs one or two VoxelWorld.solid_point lookups a
## frame; chunks at rest cost nothing but their count-down. Breaks are queued
## and thrown at the end of the frame, so a blast's "boom" (which arrives
## just before its "break"s) can aim them.

const GRAVITY := 24.0
const BOUNCE := 0.42            # share of speed kept off a floor or wall
const SCRUB := 0.72             # share of sideways speed kept through a floor bounce
const REST_SPEED := 1.1         # slower than this on a floor: it stays put
const LIFE := Vector2(2.2, 3.6) # seconds a chunk lasts (it shrinks away through the last FADE)
const FADE := 0.45
const SIZE := Vector2(0.13, 0.27)   # a chunk's edge, blocks
const PER_BREAK := 4            # chunks from one block broken by hand
const PER_BLAST_BREAK := 2      # ...from each block a blast breaks (there are many at once)
const FRAME_BUDGET := 36        # the most chunks thrown in one frame
const RANGE := 42.0             # breaks further than this from the listener throw nothing
const BLAST_WINDOW := 0.12      # seconds after a "boom" that breaks near it count as its doing
const BLAST_THROW := 9.5        # how hard a blast throws chunks outward
const CAPS := {"high": 220, "lite": 160, "medium": 120, "low": 0}   # chunks alive at once, by graphics level

class Chunk:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var axis := Vector3.UP
	var angle := 0.0
	var spin := 0.0
	var size := 0.2
	var life := 0.0
	var color := Color.WHITE
	var resting := false

var world: VoxelWorld
var listener: Rat
var cap := 160
var chunks: Array[Chunk] = []
var live := 0                    # chunks still counting down (tests; the perf card)
var _next := 0
var _mm: MultiMesh
var _pending: Array = []         # [centre, colour] of each block broken this frame
var _flush_queued := false
var _boom_at := Vector3.ZERO
var _boom_r := 0.0
var _boom_t := -10.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func _init(p_world: VoxelWorld = null, p_cap := -1) -> void:
	world = p_world
	cap = p_cap if p_cap >= 0 else int(CAPS.get(String(Config.get_value("graphics")), 160))
	_rng.seed = 4242


func _ready() -> void:
	_build()


func _build() -> void:
	## (Re)make the ring and its MultiMesh for `cap` chunks.
	chunks.clear()
	_next = 0
	live = 0
	for c in get_children():
		c.queue_free()
	_mm = null
	if cap <= 0:
		return
	for i in cap:
		chunks.append(Chunk.new())
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	box.material = mat
	_mm.mesh = box
	_mm.instance_count = cap
	_mm.visible_instance_count = cap
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i in cap:
		_mm.set_instance_transform(i, hidden)
		_mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-8, -8, -8), Vector3(VoxelWorld.SX + 16, VoxelWorld.SY + 32, VoxelWorld.SZ + 16))   # (chunks are placed in world space; never culled as one lump)
	add_child(mi)


func set_cap(n: int) -> void:
	## The graphics level changed.
	if n == cap:
		return
	cap = n
	_build()


func block_break(centre: Vector3, color: Color) -> void:
	## A block broke here (its centre). Thrown at the end of the frame.
	if cap <= 0 or not VisualSwitches.on("fx"):
		return
	if listener != null and listener.position.distance_to(centre) > RANGE:
		return
	_pending.append([centre, color])
	if not _flush_queued and is_inside_tree():
		_flush_queued = true
		flush.call_deferred()


func boom(origin: Vector3, radius: float) -> void:
	## A blast went off: blocks it breaks in the next moment are thrown outward from it.
	_boom_at = origin
	_boom_r = radius
	_boom_t = _clock


func blasting(cell: Vector3i) -> bool:
	## Whether a block that just vanished here is the latest blast's doing.
	return cap > 0 and _clock - _boom_t <= BLAST_WINDOW and (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(_boom_at) <= _boom_r + 1.5


func flush() -> void:
	## Throw the chunks of everything broken this frame (MatchView's breaks
	## call this by themselves at the end of the frame; tests call it).
	_flush_queued = false
	var blasted := _clock - _boom_t <= BLAST_WINDOW
	var budget := FRAME_BUDGET
	# with more broken than the budget covers, thin evenly rather than only serving the first few
	var per := PER_BLAST_BREAK if _pending.size() > 3 else PER_BREAK
	var every := maxi(1, ceili(float(_pending.size() * per) / float(FRAME_BUDGET)))
	for i in _pending.size():
		if budget <= 0:
			break
		if i % every != 0:
			continue
		var centre: Vector3 = _pending[i][0]
		var color: Color = _pending[i][1]
		var out := Vector3.ZERO
		if blasted and centre.distance_to(_boom_at) <= _boom_r + 1.5:
			out = centre - _boom_at
			out = (out.normalized() if out.length() > 0.05 else Vector3.UP) * BLAST_THROW
		for k in per:
			if budget <= 0:
				break
			budget -= 1
			_throw(centre, color, out)
	_pending.clear()


func _throw(centre: Vector3, color: Color, out: Vector3) -> void:
	var c := chunks[_next]
	_next = (_next + 1) % cap
	if c.life <= 0.0:
		live += 1
	c.size = _rng.randf_range(SIZE.x, SIZE.y)
	c.pos = centre + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
	var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.0), _rng.randf_range(-1, 1)).normalized()
	c.vel = dir * _rng.randf_range(2.2, 5.0) + out * _rng.randf_range(0.5, 1.0) + Vector3(0, 2.0 if out != Vector3.ZERO else 0.0, 0)
	c.axis = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
	if c.axis.length() < 0.5:
		c.axis = Vector3.UP
	c.angle = _rng.randf() * TAU
	c.spin = _rng.randf_range(6.0, 16.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	c.life = _rng.randf_range(LIFE.x, LIFE.y)
	c.resting = false
	var shade := _rng.randf_range(0.82, 1.12)   # torn card: each chunk a touch lighter or darker
	c.color = Color(clampf(color.r * shade, 0.0, 1.0), clampf(color.g * shade, 0.0, 1.0), clampf(color.b * shade, 0.0, 1.0))


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	if live <= 0 or cap <= 0:
		return
	delta = minf(delta, 0.05)
	for i in cap:
		var c := chunks[i]
		if c.life <= 0.0:
			continue
		c.life -= delta
		if c.life <= 0.0:
			live -= 1
			if _mm != null:
				_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), c.pos))
			continue
		if not c.resting:
			_move(c, delta)
		elif world != null and not world.solid_point(c.pos - Vector3(0, c.size * 0.5 + 0.06, 0)):
			c.resting = false   # (the floor under it was dug away)
		if _mm != null:
			var s := c.size * clampf(c.life / FADE, 0.0, 1.0)
			_mm.set_instance_transform(i, Transform3D(Basis(c.axis, c.angle).scaled(Vector3.ONE * s), c.pos))
			_mm.set_instance_color(i, c.color)


func _move(c: Chunk, delta: float) -> void:
	## Gravity, then each axis on its own against the grid (a point test at
	## the leading face): a hit bounces that axis and scrubs the others.
	c.vel.y -= GRAVITY * delta
	c.angle += c.spin * delta
	var half := c.size * 0.5
	if world == null:
		c.pos += c.vel * delta
		return
	var step_v := c.vel * delta
	# sideways
	for a in [0, 2]:
		if absf(step_v[a]) < 0.00001:
			continue
		var probe := c.pos
		probe[a] += step_v[a] + signf(step_v[a]) * half
		if world.solid_point(probe):
			c.vel[a] = -c.vel[a] * BOUNCE
			c.spin *= 0.7
		else:
			c.pos[a] += step_v[a]
	# up and down
	var probe_y := c.pos + Vector3(0, step_v.y + signf(step_v.y) * half, 0)
	if world.solid_point(probe_y):
		if c.vel.y < 0.0:
			# on a floor: sit on top of it, bounce or settle
			c.pos.y = floorf(probe_y.y) + 1.0 + half if not world.has_micro(Vector3i(probe_y.floor())) else c.pos.y
			if absf(c.vel.y) < REST_SPEED * 2.0 and Vector2(c.vel.x, c.vel.z).length() < REST_SPEED:
				c.vel = Vector3.ZERO
				c.resting = true
				return
			c.vel.y = -c.vel.y * BOUNCE
			c.vel.x *= SCRUB
			c.vel.z *= SCRUB
			c.spin *= 0.6
		else:
			c.vel.y = -c.vel.y * BOUNCE
	else:
		c.pos.y += step_v.y
	if c.pos.y < -8.0:
		c.life = minf(c.life, 0.01)   # (fell out of the world)
