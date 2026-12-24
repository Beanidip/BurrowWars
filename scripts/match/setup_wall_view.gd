class_name SetupWallView
extends MultiMeshInstance3D
## The Setup Phase's wall going down at GO: it folds over like a cardboard
## partition. It leans toward you a touch and creaks, tips over from a hinge
## along its foot, lands flat with a thump and a line of dust, then slides away
## under the ground. It always falls AWAY from the camera, so whichever side you
## are on it opens like a gate and never lands on your screen; the panel nearest
## you goes first and the rest follow down the line.
##
## Looks only: the real wall is gone (SetupPhase.finish) before any of this is
## drawn, so nobody waits for it. One draw call: each panel is a stack of square
## sheets, boxes in a MultiMesh made once with the match (the dust is a second). Reduced motion and Potato: a plain cut, with the thump.

const PANELS := 16
const WIDE := 8.0                 # blocks along z, each (PANELS * WIDE = the map)
const TILES := 8                  # sheets up a panel (WIDE square, the top one cut to fit)
const THICK := 2.06               # a hair over the wall's two blocks: it covers what is left of it while the chunks re-mesh
const CREAK := 0.24               # s leaning back first...
const LEAN := deg_to_rad(1.6)     # ...this far
const HOLD_MAX := 0.5             # s more a panel may wait for the ground behind it to be re-meshed
const FALL := 0.55                # s to come down
const BOUNCE := 0.2               # s of one small bounce...
const BOUNCE_UP := deg_to_rad(4.0)
const SINK := 0.25                # s thinning away into the ground
const RIPPLE := 0.007             # s later per block along the wall from the camera...
const RIPPLE_MAX := 0.25
const COLOR := Color(0.55, 0.56, 0.61)    # (as the Setup Wall looks: Blocks' colour once the terrain shader has greyed it. Never brighter: a falling sheet this size must not flash)
const DUST := Color(0.9, 0.87, 0.8)
const PUFFS := 6                  # puffs of dust along each panel's foot as it lands
const PUFF_LIFE := 0.9

var view: MatchView
var thumps := 0                   # thumps played (tests)
var _t := -1.0                    # s since GO (-1: not falling)
var _dir := 1.0                   # which way along x it falls (away from the camera)
var _base := PackedFloat32Array() # each panel's foot: the lowest ground along it
var _start := PackedFloat32Array()# s since GO at which each begins to lean
var _held := PackedFloat32Array() # s each has waited, leaning, for its chunks
var _down := PackedByteArray()    # 1: landed (its dust is out)
var _skip := PackedByteArray()    # 1: not drawn, it stands between you and your camera
var _dust: MultiMeshInstance3D
var _puffs := PackedVector3Array()
var _puff_t := PackedFloat32Array()   # s since each went up (< 0: not in the air)


func _init() -> void:
	name = "Setup wall"
	var box := BoxMesh.new()
	box.size = Vector3(THICK, WIDE - 0.05, WIDE - 0.05)   # (full size, so the card's grain is the right scale)
	box.material = material()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = PANELS * TILES
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 256.0
	visible = false
	var bit := BoxMesh.new()
	bit.material = ScrapPool.material()
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = MultiMesh.new()
	_dust.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dust.multimesh.use_colors = true
	_dust.multimesh.mesh = bit
	_dust.multimesh.instance_count = PANELS * PUFFS
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.extra_cull_margin = 256.0
	_dust.visible = false
	_puffs.resize(PANELS * PUFFS)
	_puff_t.resize(PANELS * PUFFS)
	_puff_t.fill(-1.0)
	for k in PANELS * PUFFS:
		_dust.multimesh.set_instance_color(k, DUST.darkened(0.12 * float(k % 3) / 2.0))
		_dust.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	add_child(_dust)


func _ready() -> void:
	set_process(false)


static func material() -> ShaderMaterial:
	return PaperKit.mat(COLOR, PaperKit.CARD, true, 0.5)


static func warm() -> Node3D:
	## One small panel, for GameSession._warm_shaders.
	var v := SetupWallView.new()
	for i in PANELS * TILES:
		v.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.03 if i == 0 else 0.0)), Vector3.ZERO))
	v.visible = true
	return v


static func animated() -> bool:
	return not bool(Config.get_value("reduced_motion")) and Graphics.fx() >= 1.0


static func pose(t: float) -> Array:
	## [angle over from upright (radians), how far gone into the ground (0-1)] a
	## panel is `t` seconds after it began to lean; [-1, 0] once it is gone.
	if t < CREAK:
		return [-LEAN * sin(clampf(t / CREAK, 0.0, 1.0) * PI * 0.5), 0.0]
	t -= CREAK
	if t < FALL:
		var k := t / FALL
		return [lerpf(-LEAN, PI * 0.5, k * k * k), 0.0]   # (slow to start, fast to land: something tall going over)
	t -= FALL
	if t < BOUNCE:
		return [PI * 0.5 - BOUNCE_UP * sin(t / BOUNCE * PI), 0.0]
	t -= BOUNCE
	if t < SINK:
		var k := t / SINK
		return [PI * 0.5, k * k]
	return [-1.0, 0.0]


func falling() -> bool:
	return _t >= 0.0


func drop(eye: Vector3) -> void:
	## GO. `eye`: where the camera is.
	if not animated():
		_thump()
		return
	var w := view.m.world
	_dir = 1.0 if eye.x < MapGenerator.HALF else -1.0
	_base.resize(PANELS)
	_start.resize(PANELS)
	_held.resize(PANELS)
	_held.fill(0.0)
	_down.resize(PANELS)
	_down.fill(0)
	_skip.resize(PANELS)
	_skip.fill(0)
	var near := INF
	for i in PANELS:
		var low := VoxelWorld.SY
		for z in range(int(i * WIDE), int((i + 1) * WIDE), 2):
			low = mini(low, w.surface_y(SetupPhase.x0() + (0 if _dir > 0.0 else 1), z))
		_base[i] = float(low)
		_start[i] = absf((i + 0.5) * WIDE - eye.z) * RIPPLE
		near = minf(near, _start[i])
	for i in PANELS:
		_start[i] = minf(_start[i] - near, RIPPLE_MAX)
	_t = 0.0
	visible = true
	set_process(true)
	Sfx.play("wall_creak", -5.0, 1.0, 0.04)
	_pose_all()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_t += delta
	var w := view.m.world
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and view.listener != null:
		keep_clear(cam.global_position, view.listener.position)
	for i in PANELS:
		# still leaning, and the old wall's chunks aren't re-meshed yet: wait a little, so it never tips off its own ghost
		if _held[i] < HOLD_MAX and _t - _start[i] - _held[i] >= CREAK and _t - _start[i] - _held[i] - delta < CREAK and _ghost(w, i):
			_held[i] += delta
	var standing := _pose_all()
	if not _step_dust(delta) and not standing:
		_t = -1.0
		visible = false
		set_process(false)


func keep_clear(eye: Vector3, at: Vector3) -> void:
	## A camera the wall held in close swings out through where it stood: the
	## panels then between it and its rat (`at`) go at once, not over your screen.
	if (eye.x - MapGenerator.HALF) * (at.x - MapGenerator.HALF) >= 0.0:
		return
	for i in PANELS:
		if absf((i + 0.5) * WIDE - eye.z) < WIDE * 1.5:
			_skip[i] = 1


func _ghost(w: VoxelWorld, i: int) -> bool:
	var z := int((i + 0.5) * WIDE)
	for y in range(int(_base[i]), VoxelWorld.SY, VoxelWorld.CHUNK):
		if w.chunk_waiting(Vector3i(SetupPhase.x0(), y, z)) or w.chunk_waiting(Vector3i(SetupPhase.x0() + 1, y, z)):
			return true
	return false


func _pose_all() -> bool:
	## Put every panel where it is now; false once all are gone.
	var any := false
	for i in PANELS:
		var p := pose(maxf(0.0, _t - _start[i] - _held[i]))
		var a := float(p[0])
		if a <= -1.0 or _skip[i] == 1:
			for k in TILES:
				multimesh.set_instance_transform(i * TILES + k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		any = true
		if _down[i] == 0 and _t - _start[i] - _held[i] >= CREAK + FALL:
			_down[i] = 1
			_land(i)
		for k in TILES:
			multimesh.set_instance_transform(i * TILES + k, sheet(i, k, a, float(p[1])))
	return any


func sheet(i: int, k: int, a: float, sunk: float) -> Transform3D:
	## Where sheet k of panel i is, the panel tipped `a` over and `sunk` (0-1)
	## of it gone; no size at all above the sky. It thins as it sinks, so a panel
	## lying across a dip is gone too, not cut off in mid-air.
	var high := clampf(VoxelWorld.SY - _base[i] - k * WIDE, 0.0, WIDE)
	if high <= 0.0:
		return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	var hinge := Vector3(MapGenerator.HALF + _dir * THICK * 0.5, _base[i] - sunk * THICK * 0.5, (i + 0.5) * WIDE)   # (its far foot)
	var turn := Basis(Vector3(0, 0, 1), -a * _dir)
	var middle := Vector3(-_dir * THICK * 0.5, k * WIDE + high * 0.5, 0.0)
	return Transform3D(turn * Basis.from_scale(Vector3(1.0 - sunk, high / WIDE, 1.0)), hinge + turn * middle)


func _land(i: int) -> void:
	if _down.count(1) == 1:   # (the first one down)
		_thump()
	var w := view.m.world
	for k in PUFFS:   # where its near foot stood
		var z := (i + (k + 0.5) / PUFFS) * WIDE
		var x := MapGenerator.HALF - _dir * THICK * 0.5
		var y := w.surface_y(clampi(int(x - _dir * 0.5), 0, VoxelWorld.SX - 1), int(z))
		_puffs[i * PUFFS + k] = Vector3(x, float(y), z)
		_puff_t[i * PUFFS + k] = 0.0
	_dust.visible = true


func _step_dust(delta: float) -> bool:
	## The line of dust: puffs that roll out toward you along the ground, swell
	## and shrink away. Opaque, like every bit of paper in the air.
	var any := false
	for k in _puffs.size():
		if _puff_t[k] < 0.0:
			continue
		_puff_t[k] += delta
		var u := _puff_t[k] / PUFF_LIFE
		if u >= 1.0:
			_puff_t[k] = -1.0
			_dust.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		any = true
		var vary := fposmod(k * 0.618, 1.0)   # (no two alike, and the same every time)
		var out := (1.0 - (1.0 - u) * (1.0 - u)) * (1.6 + 1.2 * vary)
		var size := (0.45 + 0.35 * vary) * sin(PI * pow(u, 0.6))
		var turn := Basis(Vector3(vary - 0.5, 1.0, 0.3).normalized(), vary * TAU + u * 1.5).scaled(Vector3.ONE * size)
		_dust.multimesh.set_instance_transform(k, Transform3D(turn, _puffs[k] + Vector3(-_dir * out, 0.25 + 0.7 * u * vary, 0.0)))
	return any


func _thump() -> void:
	thumps += 1
	Sfx.play("wall_thump", -1.0, 1.0, 0.03)
