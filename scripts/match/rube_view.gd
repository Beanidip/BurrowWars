class_name RubeView
extends Node3D
## The transport gizmos, live (RubeSystem: Desk Fan, Scissor Grabber, Sticky
## Hand). Their bases are blocks in the chunk mesh (GizmoModels); this draws
## what moves:
## - a fan's blades behind its cage (slow when the stream is blocked, and
##   spinning down for a moment after the fan is broken) and soft chevrons
##   drifting along its stream;
## - a grabber's popsicle-stick accordion arm and clothespin claw;
## - a sticky hand's rubber hand and tether;
## - a Binder-Clip Catapult's silver wire handles: lying back at rest,
##   pulling back and down while it holds something (1.2 s), flipping over
##   on the SNAP and swinging back to rest;
## - the placement preview: the stream a fan would blow, a grabber's sensor
##   zone and the tile it drops onto, a sticky hand's strike zone.
## Two draw calls: one MultiMesh of paper boxes, one unshaded mesh of faint
## quads. Depth-tested, no shadows, no lights, nothing blinks (the blades
## pass under 3 times a second). Animated from the gizmos' effects (m.fx),
## which are also their audio hooks. Presentation only.

## Audio hooks -> the placeholder sample each plays for now: [sample, pitch,
## gain dB]. Swap the samples here when the real ones are made
## (docs/SOUND_LIST.md). "fan_idle_loop" is the fan's hum: a soft sample
## repeated near the closest working fan.
const HOOKS := {
	"rube_place": ["tick", 0.8, -4.0],
	"fan_idle_loop": ["belt_roll", 0.55, -16.0],
	"fan_boost": ["jetratpack_flame", 1.6, -10.0],
	"scissor_extend": ["belt_snap", 1.4, -3.0],
	"scissor_clack": ["trap_clack", 1.35, -4.0],
	"scissor_drop": ["tick", 0.9, -2.0],
	"sticky_whip": ["belt_snap", 1.9, -5.0],
	"sticky_schlack": ["splat", 1.25, -3.0],
	"sticky_reel": ["windup", 1.5, -8.0],
	"sticky_flick": ["pop", 1.3, -4.0],
	"clip_catch": ["windup", 0.7, -6.0],
	"clip_snap": ["trap_clack", 0.9, 0.0],
	"clip_free": ["tick", 1.1, -6.0],
	"elbow_turn": ["belt_roll", 1.3, -12.0],
	"pinwheel_spin": ["tick", 1.6, -8.0],
	"long_whip": ["belt_snap", 1.6, -4.0],
	"long_reel": ["windup", 1.8, -8.0],
	"long_put": ["pop", 1.1, -5.0],
}

## The Pinwheel's four paper blades (one colour each) and how fast they turn.
const PINWHEEL_COLS := [Color(0.92, 0.36, 0.32), Color(0.98, 0.84, 0.3), Color(0.36, 0.62, 0.9), Color(0.45, 0.8, 0.5)]
const PINWHEEL_IDLE := 0.8     # rad/s at rest
const PINWHEEL_KICK := 0.25    # s a spin (a quarter turn) takes

const RANGE := 30.0            # blocks from the camera within which moving parts are drawn
const MAX_BOXES := 320
const FAN_SPIN := 5.6          # rad/s (three blades: under 3 passes a second)
const FAN_SLOW := 1.2          # ...when the block in front of it is solid
const SPIN_DOWN := 0.9         # s a broken fan's blades keep turning
const CHEVRON_GAP := 1.4       # blocks between the chevrons along a stream
const CHEVRON_SPEED := 2.2     # blocks/s they drift
const HUM_EVERY := 0.55

const BALSA := Color(0.9, 0.78, 0.56)
const WOOD := Color(0.8, 0.64, 0.42)
const BRASS := Color(0.88, 0.68, 0.27)
const BLADE := Color(0.13, 0.5, 0.56)   # (deep teal: reads through the wire against sky and grass)
const NEON := Color(0.35, 0.95, 0.45)
const AIR := Color(1.0, 1.0, 1.0, 0.3)
const OK_COL := Color(1.0, 0.86, 0.3, 0.26)
const DROP_COL := Color(0.86, 0.22, 0.2, 0.5)
const DEAD_COL := Color(0.45, 0.45, 0.48, 0.3)   # a zone that would catch no cheese (walled in: nowhere to put it)
const WIRE := Color(0.8, 0.82, 0.86)
const TEAM_TAPE := [Color(0.36, 0.56, 0.95), Color(0.95, 0.40, 0.36)]   # (the catapult's band: blue, red)
const CLIP_REST := 0.35        # rad: the handles lie back this far above level
const CLIP_PULL := 0.3         # ...and pull back this much lower while it holds something
const CLIP_FLIP := 2.45        # ...and flip over to this on the SNAP
const CLIP_FLIP_TIME := 0.07

## What the local player's held gizmo would do where they aim:
## {"kind", "cell", "dir": Vector3i} or empty (PlayerController sets it).
static var aim_preview: Dictionary = {}

var m: Match
var view: MatchView
var speed := 1.0               # (dev shots: 0 holds every moving part where it is)
var _boxes: MultiMeshInstance3D
var _air: MeshInstance3D
var _im: ImmediateMesh
var _n := 0
var _quads := 0
var _clock := 0.0
var _spin := 0.0
var _slow_spin := 0.0
var _arms: Dictionary = {}     # cell -> [kind of move, seconds in, target point, rat id]
var _dying: Array = []         # broken fans: [cell, dir, seconds left]
var _hum_t := 0.0
var _hooked: VoxelWorld
var _wheels: Dictionary = {}       # Pinwheel cell -> radians of spin still to turn
var _wheel_angle: Dictionary = {}  # Pinwheel cell -> its turn so far
var _idle_wheel := 0.0


static func paper() -> ShaderMaterial:
	return PaperKit.mat(Color.WHITE, PaperKit.AUTO, true, 2.0)


static func air_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func warm_models() -> Array[Node3D]:
	## One of each material, for the loading screen's shader warm-up.
	var out: Array[Node3D] = []
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = paper()
	box.name = "Gizmo arm"
	out.append(box)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.material_override = air_mat()
	quad.name = "Gizmo stream"
	out.append(quad)
	return out



func _ready() -> void:
	_boxes = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = MAX_BOXES
	mm.visible_instance_count = 0
	_boxes.multimesh = mm
	_boxes.material_override = paper()
	_boxes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boxes.custom_aabb = AABB(Vector3.ZERO, Vector3(VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ))
	add_child(_boxes)
	_im = ImmediateMesh.new()
	_air = MeshInstance3D.new()
	_air.mesh = _im
	_air.material_override = air_mat()
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)


func _exit_tree() -> void:
	aim_preview = {}


# ---------------------------------------------------------------- effects

func on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	## Called by MatchView for every effect named in HOOKS.
	var hook: Array = HOOKS[kind]
	if view != null:
		view._sound(String(hook[0]), pos, float(hook[1]), float(hook[2]))
	match kind:
		"scissor_extend":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["grab", 0.0, Vector3(info[1]), -1]
		"sticky_whip":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["slap", 0.0, Vector3(info[1]), int(info[2])]
		"fan_boost":
			if view != null and Graphics.fx() > 0.3:
				view._sprite("dust", pos, 0.3)
		"clip_catch":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["clip_hold", 0.0, pos, int(info[1])]
		"clip_snap":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["clip_snap", 0.0, pos, int(info[1])]
			if view != null:
				if Graphics.fx() > 0.3:   # (a pop of paper confetti; none on Potato)
					for c: Color in [Color(0.95, 0.85, 0.3), Color(0.9, 0.4, 0.35), Color(0.4, 0.7, 0.9)]:
						view._burst(pos + Vector3(0, 0.2, 0), c, 4, 3.0, 0.7)
				if view.listener != null and int(info[1]) == view.listener.id:
					Inputs.rumble(0.5, 0.7, 0.2)   # (thrown: a buzz with the snap)
		"clip_free":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["clip_snap", 0.4, pos, -1]   # (handles fold back from where they lay)
		"long_whip":
			var info: Array = data
			_arms[Vector3i(info[0])] = ["long", 0.0, Vector3(info[1]), int(info[2]), float(info[3])]
		"pinwheel_spin":
			var info: Array = data
			var c := Vector3i(info[0])
			_wheels[c] = float(_wheels.get(c, 0.0)) + PI * 0.5 * float(info[1])   # (a quarter turn, eased in _pinwheel)


func _on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if Blocks.is_fan(old_id) and not Blocks.is_fan(new_id):
		_dying.append([cell, Blocks.rube_dir(old_id), SPIN_DOWN])   # (its blades turn a little longer)
	if Blocks.is_rube(old_id):
		_arms.erase(cell)
	if old_id == Blocks.PINWHEEL:
		_wheels.erase(cell)
		_wheel_angle.erase(cell)


# ---------------------------------------------------------------- drawing

func _process(delta: float) -> void:
	if m == null:
		return
	if _hooked != m.world:
		_hooked = m.world
		m.world.block_changed.connect(_on_block_changed)
	delta *= speed
	_clock += delta
	_spin = fmod(_spin + FAN_SPIN * delta, TAU)
	_slow_spin = fmod(_slow_spin + FAN_SLOW * delta, TAU)
	for cell: Vector3i in _arms.keys():
		var a: Array = _arms[cell]
		a[1] = float(a[1]) + delta
		var total := Config.CLAW_OUT + Config.CLAW_IN if a[0] == "grab" else Config.HAND_WHIP + Config.HAND_REEL
		if a[0] == "long":
			total = Config.LONG_HAND_WHIP + (float(a[4]) if int(a[3]) < 0 else Config.LONG_HAND_RAT_AIR) + 0.15
		elif a[0] == "clip_hold":
			total = Config.CLIP_HOLD + 0.5   # (the SNAP replaces it; a held thing that left early gets "clip_free")
		elif a[0] == "clip_snap":
			total = Config.CLIP_RESET + 0.1
		if float(a[1]) > total + 0.12:
			_arms.erase(cell)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := cam.global_position if cam != null else Vector3(VoxelWorld.SX, 0, VoxelWorld.SZ) * 0.5
	_n = 0
	_quads = 0
	_im.clear_surfaces()
	var rube := m.rube
	var drawing := not rube.fans.is_empty() or not rube.grabbers.is_empty() or not rube.hands.is_empty() \
		or not rube.catapults.is_empty() or not rube.longhands.is_empty() or not rube.pinwheels.is_empty() \
		or not _dying.is_empty() or not aim_preview.is_empty()
	if not drawing:
		_boxes.multimesh.visible_instance_count = 0
		_air.visible = false
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var potato := Graphics.fx() < 0.5
	var streams := 0
	var nearest_fan := INF
	for w: Array in rube.winds:
		var origin: Vector3 = w[0]
		var d := eye.distance_to(origin)
		if d > RANGE:
			continue
		var reach: float = w[2]
		_blades(origin, w[1], _spin if reach > 0.0 else _slow_spin, 0.0)
		if reach > 0.0:
			nearest_fan = minf(nearest_fan, d)
			if streams < (3 if potato else 10):
				streams += 1
				_stream(origin, w[1], reach, 1.0)
	for i in range(_dying.size() - 1, -1, -1):
		var dy: Array = _dying[i]
		dy[2] = float(dy[2]) - delta
		if float(dy[2]) <= 0.0:
			_dying.remove_at(i)
			continue
		var k := float(dy[2]) / SPIN_DOWN   # 1 -> 0: slower and slower, sinking as it goes
		_blades(Vector3(dy[0]) + RubeSystem.MID, Vector3(dy[1]), _spin * k * k * 3.0, (1.0 - k) * 0.35)
	for a: RubeSystem.Arm in rube.grabbers.values():
		if eye.distance_to(Vector3(a.cell)) <= RANGE:
			_grabber(a)
	for a: RubeSystem.Arm in rube.hands.values():
		if eye.distance_to(Vector3(a.cell)) <= RANGE:
			_hand(a)
	for a: RubeSystem.Arm in rube.catapults.values():
		if eye.distance_to(Vector3(a.cell)) <= RANGE:
			_catapult(a)
	for a: RubeSystem.Arm in rube.longhands.values():
		if eye.distance_to(Vector3(a.cell)) <= RANGE:
			_long_hand(a)
	_idle_wheel = fmod(_idle_wheel + PINWHEEL_IDLE * delta, TAU)
	for c: Vector3i in _wheels.keys():   # (each spin eases toward its quarter turn)
		var left := float(_wheels[c])
		var step := signf(left) * minf(absf(left), PI * 0.5 / PINWHEEL_KICK * delta)
		_wheels[c] = left - step
		_wheel_angle[c] = fmod(float(_wheel_angle.get(c, 0.0)) + step, TAU)
		if absf(left - step) < 0.001:
			_wheels.erase(c)
	for c: Vector3i in rube.pinwheels:
		if eye.distance_to(Vector3(c)) <= RANGE:
			_pinwheel(c)
	if not aim_preview.is_empty():
		_preview()
	if _quads > 0:
		_im.surface_end()
	else:
		_im.clear_surfaces()
	_air.visible = _quads > 0
	_boxes.multimesh.visible_instance_count = _n
	# the hum (hook "fan_idle_loop"): a soft sample near the closest working fan
	_hum_t -= delta
	if _hum_t <= 0.0 and nearest_fan < 12.0:
		_hum_t = HUM_EVERY
		var hook: Array = HOOKS["fan_idle_loop"]
		Sfx.play(String(hook[0]), float(hook[2]) - nearest_fan * 1.2, float(hook[1]), 0.02)


func _box(center: Vector3, basis: Basis, size: Vector3, col: Color) -> void:
	if _n >= MAX_BOXES:
		return
	_boxes.multimesh.set_instance_transform(_n, Transform3D(basis.scaled_local(size), center))
	_boxes.multimesh.set_instance_color(_n, col)
	_n += 1


func _stick(p: Vector3, q: Vector3, wide: float, thick: float, col: Color, side := Vector3.ZERO) -> void:
	## A flat stick from p to q. `side`: the way its wide face spreads (any
	## direction not along the stick; default: level).
	var along := q - p
	var length := along.length()
	if length < 0.001:
		return
	var x := along / length
	var ref := side if side != Vector3.ZERO else Vector3.UP.cross(x)
	if ref.length() < 0.05:
		ref = Vector3.RIGHT
	var z := (ref - x * ref.dot(x)).normalized()
	var y := z.cross(x)
	_box((p + q) * 0.5, Basis(x, y, z), Vector3(length, thick, wide), col)


static func _frame(dir: Vector3) -> Basis:
	## x: the way the gizmo faces; y: up (or, for one facing up, any level way); z: across.
	if absf(dir.y) > 0.5:
		return Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
	return Basis(dir, Vector3.UP, dir.cross(Vector3.UP))


func _blades(origin: Vector3, dir: Vector3, angle: float, sink: float) -> void:
	## Three paddle blades and a brass hub, turning about `dir` just behind the cage.
	var f := _frame(dir)
	var hub := origin + f.x * 0.24 - (Vector3.UP if absf(dir.y) < 0.5 else f.x) * sink
	_box(hub, f, Vector3(0.1, 0.1, 0.1), BRASS)
	for i in 3:
		var a := angle + TAU * float(i) / 3.0
		var out := f.y * cos(a) + f.z * sin(a)
		var across := f.x.cross(out)
		_box(hub + out * 0.2, Basis(f.x * 0.94 + across * 0.34, out, across * 0.94 - f.x * 0.34).orthonormalized(), Vector3(0.025, 0.32, 0.2), BLADE)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_im.surface_set_color(col)
	for v: Vector3 in [a, b, c, a, c, d]:
		_im.surface_add_vertex(v)
	_quads += 1


func _stream(origin: Vector3, dir: Vector3, reach: float, strength: float) -> void:
	## Soft chevrons drifting down the stream: fading in past the cage and out at its end.
	var f := _frame(dir)
	var phase := fmod(_clock * CHEVRON_SPEED, CHEVRON_GAP)
	var at := 0.7 + phase
	while at < reach - 0.15:
		var fade := clampf((at - 0.7) / 0.8, 0.0, 1.0) * clampf((reach - at) / 1.2, 0.0, 1.0)
		var col := Color(AIR.r, AIR.g, AIR.b, AIR.a * fade * strength)
		var tip := origin + f.x * (at + 0.22)
		for arm: Vector3 in [f.z, -f.z, f.y, -f.y]:
			var wing := origin + f.x * at + arm * 0.42
			_quad(tip, wing, wing - f.x * 0.09, tip - f.x * 0.09, col)
		at += CHEVRON_GAP


func _grabber(a: RubeSystem.Arm) -> void:
	## The accordion arm from the post to the claw, and the clothespin claw.
	var d := Vector3(a.dir)
	var mount := Vector3(a.cell) + Vector3(0.5, 0.62, 0.5) - d * 0.12
	var rest := mount + d * 0.42 + Vector3(0, 0.02, 0)
	var claw := rest
	var grip := 0.0   # 0 open .. 1 shut
	if _arms.has(a.cell):
		var move: Array = _arms[a.cell]
		var t := float(move[1])
		var target: Vector3 = move[2]
		if t < Config.CLAW_OUT:
			claw = rest.lerp(target + Vector3(0, 0.2, 0), ease(t / Config.CLAW_OUT, 0.4))
		else:
			var k := minf((t - Config.CLAW_OUT) / Config.CLAW_IN, 1.0)
			grip = 1.0 if k < 1.0 else 0.0
			var over := Vector3(a.cell) + Vector3(0.5, 1.2, 0.5)
			var drop := RubeSystem.drop_point(m.world, a.cell, a.dir)
			var held := target.lerp(over, k / 0.7) if k < 0.7 else over.lerp(drop, (k - 0.7) / 0.3)
			claw = held + Vector3(0, 0.2, 0)
			if k >= 1.0:   # (let go: back to rest over the last moments)
				claw = claw.lerp(rest, clampf((t - Config.CLAW_OUT - Config.CLAW_IN) / 0.12, 0.0, 1.0))
	var span := claw - mount
	var length := span.length()
	var u := span / length if length > 0.01 else d
	var across := u.cross(Vector3.UP)
	across = across.normalized() if across.length() > 0.05 else d.cross(Vector3.UP)
	var links := maxi(3, ceili(length / 0.3))
	var step := length / float(links)
	var half := sqrt(maxf(0.36 * 0.36 - step * step, 0.0009)) * 0.5   # (the lattice narrows as it stretches)
	for i in links:
		var p := mount + u * step * float(i)
		var q := mount + u * step * float(i + 1)
		_stick(p + across * half, q - across * half, 0.05, 0.02, BALSA, Vector3.UP)
		_stick(p - across * half, q + across * half, 0.05, 0.02, WOOD, Vector3.UP)
	# the claw: two clothespin jaws hanging from the end of the arm
	var open := 0.13 * (1.0 - grip) + 0.04
	for s: float in [-1.0, 1.0]:
		_stick(claw + across * s * 0.05, claw + across * s * open - Vector3(0, 0.3, 0), 0.07, 0.035, BALSA if s < 0.0 else WOOD, u)
	_box(claw, Basis.IDENTITY, Vector3(0.09, 0.07, 0.09), BRASS)


static func clip_angle(move: String, t: float) -> float:
	## The catapult handles' lift (rad above level, leaning back) `t` s into a
	## move: "" at rest, "clip_hold" pulling back, "clip_snap" flipped over and
	## swinging home (a damped swing under 2 a second, then still).
	match move:
		"clip_hold":
			return CLIP_REST - CLIP_PULL * ease(clampf(t / Config.CLIP_HOLD, 0.0, 1.0), 0.6)
		"clip_snap":
			if t < CLIP_FLIP_TIME:
				return lerpf(CLIP_REST - CLIP_PULL, CLIP_FLIP, t / CLIP_FLIP_TIME)
			var s := t - CLIP_FLIP_TIME - Config.CLIP_HITSTOP   # (held flipped for a beat: the hitstop)
			if s < 0.0:
				return CLIP_FLIP
			return CLIP_REST + (CLIP_FLIP - CLIP_REST) * exp(-s * 5.0) * cos(s * 11.0)
	return CLIP_REST


func catapults_idle() -> bool:
	## Nothing is winding up (skip clip_squeeze for every pickup).
	return _arms.is_empty()


func clip_squeeze(p: Vector3) -> float:
	## 0..1: how hard a catapult winding up squeezes a thing held at `p`
	## (-1: nothing holds it). MatchView squashes loose cheese by it.
	for cell: Vector3i in _arms:
		var move: Array = _arms[cell]
		if move[0] != "clip_hold":
			continue
		if p.distance_to(RubeSystem.clip_seat(cell)) < 0.6:
			return clampf(float(move[1]) / Config.CLIP_HOLD, 0.0, 1.0)
	return -1.0


func _catapult(a: RubeSystem.Arm) -> void:
	## The two silver wire handles of the binder clip, hinged at the back of its
	## jaws, and the builder's team colour as a band of tape round its plinth.
	var team := int(m.gizmo_team.get(a.cell, -1))
	if team >= 0:
		var band := TEAM_TAPE[team] as Color
		var mid := Vector3(a.cell) + Vector3(0.5, 0.5, 0.5)
		for f: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			_box(mid + f * 0.386, Basis(f, Vector3.UP, f.cross(Vector3.UP)), Vector3(0.012, 0.1, 0.78), band)
	var d := Vector3(a.dir)
	var across := d.cross(Vector3.UP)
	var hinge := Vector3(a.cell) + Vector3(0.5, 0.98, 0.5) - d * 0.12
	var lift := CLIP_REST
	if _arms.has(a.cell):
		var move: Array = _arms[a.cell]
		lift = clip_angle(String(move[0]), float(move[1]))
	var way := -d * cos(lift) + Vector3.UP * sin(lift)
	for s: float in [-1.0, 1.0]:
		var root := hinge + across * s * 0.2
		var tip := root + way * 0.42 + across * s * 0.04
		_stick(root - across * 0.07, tip - across * 0.06, 0.025, 0.025, WIRE)
		_stick(root + across * 0.07, tip + across * 0.06, 0.025, 0.025, WIRE)
		_stick(tip - across * 0.07, tip + across * 0.07, 0.025, 0.025, WIRE)
	_stick(hinge - across * 0.32, hinge + across * 0.32, 0.04, 0.04, WIRE * 0.9)   # (the rolled hinge)


func _hand(a: RubeSystem.Arm) -> void:
	## The rubber hand on its tether: draped over the spool, or out on a slap.
	var d := Vector3(a.dir)
	var spool := Vector3(a.cell) + Vector3(0.5, 0.62, 0.5)
	var rest := spool + d * 0.34 + Vector3(0, 0.05, 0)
	var palm := rest
	if _arms.has(a.cell):
		var move: Array = _arms[a.cell]
		var t := float(move[1])
		var target: Vector3 = move[2]
		var r := m.rat_by_id(int(move[3])) if int(move[3]) >= 0 else null
		if t < Config.HAND_WHIP:
			palm = rest.lerp(target, t / Config.HAND_WHIP)
		elif r != null:
			# stuck to a rat: it stays on for a moment, then snaps home
			var k := clampf((t - Config.HAND_WHIP) / Config.HAND_REEL, 0.0, 1.0)
			palm = r.center().lerp(rest, smoothstep(0.35, 1.0, k))
		else:
			var k := clampf((t - Config.HAND_WHIP) / Config.HAND_REEL, 0.0, 1.0)
			palm = target.lerp(Vector3(a.cell) + Vector3(0.5, 1.35, 0.5), k)
			if k >= 1.0:
				palm = palm.lerp(rest, clampf((t - Config.HAND_WHIP - Config.HAND_REEL) / 0.12, 0.0, 1.0))
	var reach := palm - spool
	var u := reach.normalized() if reach.length() > 0.01 else d
	_stick(spool, palm, 0.05, 0.03, NEON * 0.85)
	var across := u.cross(Vector3.UP)
	across = across.normalized() if across.length() > 0.05 else d.cross(Vector3.UP)
	var up := across.cross(u)
	_box(palm + u * 0.06, Basis(u, up, across), Vector3(0.16, 0.05, 0.18), NEON)
	for i in 4:
		var off := (float(i) - 1.5) * 0.05
		_box(palm + u * 0.2 + across * off, Basis(u, up, across), Vector3(0.13, 0.04, 0.035), NEON)
	_box(palm + u * 0.05 - across * 0.12, Basis(u, up, across), Vector3(0.07, 0.04, 0.06), NEON)   # the thumb


func _long_hand(a: RubeSystem.Arm) -> void:
	## The Long Sticky Hand: its band out to what it slapped, then the reel
	## back in, carrying the cheese to its front (RubeSystem.long_put_point).
	var d := Vector3(a.dir)
	var spool := Vector3(a.cell) + Vector3(0.5, 0.3, 0.5) + d * 0.36   # (the brass fairlead)
	var rest := spool + d * 0.12 + Vector3(0, 0.04, 0)
	var palm := rest
	if _arms.has(a.cell) and _arms[a.cell][0] == "long":
		var move: Array = _arms[a.cell]
		var t := float(move[1])
		var target: Vector3 = move[2]
		var r := m.rat_by_id(int(move[3])) if int(move[3]) >= 0 else null
		if t < Config.LONG_HAND_WHIP:
			palm = rest.lerp(target, t / Config.LONG_HAND_WHIP)
		elif r != null:
			var k := clampf((t - Config.LONG_HAND_WHIP) / Config.LONG_HAND_RAT_AIR, 0.0, 1.0)
			palm = r.center().lerp(rest, smoothstep(0.3, 1.0, k))
		else:
			var k := clampf((t - Config.LONG_HAND_WHIP) / maxf(float(move[4]), 0.05), 0.0, 1.0)
			var put := RubeSystem.long_put_point(a.cell, a.dir)
			palm = target.lerp(put, k) + Vector3(0, sin(k * PI) * RubeSystem.LONG_LIFT, 0)
			if k >= 1.0:
				palm = put.lerp(rest, clampf((t - Config.LONG_HAND_WHIP - float(move[4])) / 0.15, 0.0, 1.0))
	var reach := palm - spool
	var u := reach.normalized() if reach.length() > 0.01 else d
	_stick(spool, palm, 0.04, 0.025, NEON * 0.85)
	var across := u.cross(Vector3.UP)
	across = across.normalized() if across.length() > 0.05 else d.cross(Vector3.UP)
	var up := across.cross(u)
	_box(palm + u * 0.07, Basis(u, up, across), Vector3(0.2, 0.06, 0.22), NEON)
	for i in 4:
		var off := (float(i) - 1.5) * 0.06
		_box(palm + u * 0.24 + across * off, Basis(u, up, across), Vector3(0.16, 0.05, 0.04), NEON)
	_box(palm + u * 0.06 - across * 0.15, Basis(u, up, across), Vector3(0.08, 0.05, 0.07), NEON)   # the thumb


func _pinwheel(c: Vector3i) -> void:
	## A Pinwheel's four paper blades, flat over its base, turning slowly; a
	## spin ("pinwheel_spin") adds a quick quarter turn the way it sent the cheese.
	var centre := Vector3(c) + Vector3(0.5, Blocks.BELT_H * 0.8, 0.5)
	var ang := _idle_wheel + float(_wheel_angle.get(c, 0.0))
	for i in 4:
		var a := ang + float(i) * PI * 0.5
		var b := Basis(Vector3.UP, a)
		_box(centre + b * Vector3(0.19, 0.0, 0.09), b, Vector3(0.32, 0.012, 0.18), PINWHEEL_COLS[i])


func _zone(box: AABB, col: Color) -> void:
	## A faint box: its floor and its four walls.
	var p := box.position
	var e := box.end
	_quad(Vector3(p.x, p.y, p.z), Vector3(e.x, p.y, p.z), Vector3(e.x, p.y, e.z), Vector3(p.x, p.y, e.z), col)
	var wall := Color(col.r, col.g, col.b, col.a * 0.55)
	_quad(Vector3(p.x, p.y, p.z), Vector3(e.x, p.y, p.z), Vector3(e.x, e.y, p.z), Vector3(p.x, e.y, p.z), wall)
	_quad(Vector3(p.x, p.y, e.z), Vector3(e.x, p.y, e.z), Vector3(e.x, e.y, e.z), Vector3(p.x, e.y, e.z), wall)
	_quad(Vector3(p.x, p.y, p.z), Vector3(p.x, p.y, e.z), Vector3(p.x, e.y, e.z), Vector3(p.x, e.y, p.z), wall)
	_quad(Vector3(e.x, p.y, p.z), Vector3(e.x, p.y, e.z), Vector3(e.x, e.y, e.z), Vector3(e.x, e.y, p.z), wall)


func _preview() -> void:
	## What the gizmo in the player's paw would do where they aim.
	var kind := String(aim_preview.get("kind", ""))
	var cell := Vector3i(aim_preview.get("cell", Vector3i.ZERO))
	var dir := Vector3i(aim_preview.get("dir", Vector3i(1, 0, 0)))
	if kind == "fan":
		# the stream it would blow: a faint tube as long as the air is clear, with the chevrons
		var reach := RubeSystem.reach_from(m.world, cell, dir)
		var origin := Vector3(cell) + RubeSystem.MID
		if reach > 0.0:
			var f := _frame(Vector3(dir))
			var r := Config.FAN_RADIUS
			var a := origin + f.x * 0.5
			var b := origin + f.x * reach
			var col := Color(OK_COL.r, OK_COL.g, OK_COL.b, 0.13)
			for side: Array in [[f.y, f.z], [-f.y, f.z], [f.z, f.y], [-f.z, f.y]]:
				var off: Vector3 = side[0] * r
				var wide: Vector3 = side[1] * r
				_quad(a + off - wide, a + off + wide, b + off + wide, b + off - wide, col)
			_stream(origin, Vector3(dir), reach, 1.6)
		return
	var drop := RubeSystem.drop_cell(m.world, cell, dir) if kind == "grabber" else cell
	var dead := drop == RubeSystem.NONE or (kind == "stickyhand" and RubeSystem.walled(m.world, cell + Vector3i.UP))
	_zone(RubeSystem.zone_box(cell, dir), DEAD_COL if dead else OK_COL)   # (grey: it would catch no cheese here)
	if kind == "grabber" and not dead:
		# the tile it sets cheese down on
		var y := float(drop.y) + 0.03
		_quad(Vector3(drop.x + 0.1, y, drop.z + 0.1), Vector3(drop.x + 0.9, y, drop.z + 0.1),
			Vector3(drop.x + 0.9, y, drop.z + 0.9), Vector3(drop.x + 0.1, y, drop.z + 0.9), DROP_COL)
