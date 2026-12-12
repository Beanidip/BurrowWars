class_name RatBody
extends Node3D
## Photo level (docs/PHOTOREALISM.md): a furry 3D rat on all fours in place of
## the flat card. The body, legs, toed feet, ears, nose and tail are sculpted
## (tools/blender/make_photo_models.py -> assets/photo/models/rat.glb, read
## through PhotoModels); the body and legs wear a shell-fur coat
## (rat_fur.gdshader), the bare skin is rat_skin.gdshader. If the model file
## is missing it falls back to a lofted skin built in code. On top: glossy
## eyes, whiskers; brass goggles, a canvas pack
## and a harness strap in the team's colour, so teams still read at a glance.
## It only reads the rat (and the card's squash and fold state): the card
## keeps the name tag, the carried cheese, held tools and the origami fold.
## The model faces -Z; one rat is about a block long, nose to rump.

const SHELLS := 14
const RINGS := 34
const SEGS := 18
# the spine, nose to rump: [z, centre height, half width, half height, fur length 0..1]
const SPINE := [
	[-0.50, 0.200, 0.012, 0.012, 0.0], [-0.47, 0.204, 0.034, 0.030, 0.12], [-0.41, 0.218, 0.056, 0.052, 0.3],
	[-0.34, 0.246, 0.084, 0.080, 0.5], [-0.27, 0.268, 0.102, 0.098, 0.65], [-0.20, 0.274, 0.100, 0.100, 0.8],
	[-0.13, 0.262, 0.104, 0.104, 0.9], [-0.04, 0.252, 0.136, 0.132, 1.0], [0.07, 0.252, 0.162, 0.152, 1.0],
	[0.19, 0.256, 0.180, 0.166, 1.0], [0.30, 0.250, 0.176, 0.162, 1.0], [0.38, 0.226, 0.124, 0.122, 0.9],
	[0.43, 0.196, 0.046, 0.046, 0.4]]
const FURS := [   # [undercoat, tips, belly] by coat
	[Color(0.36, 0.25, 0.15), Color(0.68, 0.54, 0.37), Color(0.84, 0.77, 0.66)],   # agouti brown
	[Color(0.30, 0.29, 0.29), Color(0.60, 0.58, 0.56), Color(0.82, 0.80, 0.78)],   # grey
	[Color(0.42, 0.30, 0.17), Color(0.78, 0.62, 0.40), Color(0.90, 0.84, 0.72)],   # sandy
	[Color(0.27, 0.22, 0.19), Color(0.55, 0.48, 0.41), Color(0.72, 0.67, 0.62)],   # dark (a true black coat is a hole in the frame)
	[Color(0.36, 0.22, 0.13), Color(0.70, 0.42, 0.24), Color(0.88, 0.78, 0.66)],   # russet
]
const SKIN := Color(0.76, 0.56, 0.53)

# where the sculpted parts hang (the same numbers as the Blender script)
const FRONT_HIP := Vector3(0.075, 0.2, -0.1)
const BACK_HIP := Vector3(0.105, 0.2, 0.25)
const EAR_AT := Vector3(0.056, 0.312, -0.262)
const EAR_TILT := Vector3(-0.2, -0.55, -0.5)

const HAT_PX := 0.0105              # blocks a hat pixel (the 3D head is about 20 of them wide)

static var _coat: ArrayMesh
static var _leg_coat: ArrayMesh
static var _tail: ArrayMesh
static var _whiskers: ArrayMesh
static var _mats: Dictionary = {}

var rat: Rat
var sprite: RatSprite
var _legs: Array[Node3D] = []
var _body: Node3D
var _gait := 0.0
var _roll := 0.0
var _pitch := 0.0
var _yaw := 0.0
var _yaw_set := false
var _hat: MeshInstance3D
var _hat_key := "?"


static func _spine(t: float) -> Array:
	## The spine at t (0 nose .. 1 rump), Catmull-Rom through SPINE.
	var n := SPINE.size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var u := f - i
	var out := []
	for k in 5:
		var p0: float = SPINE[maxi(i - 1, 0)][k]
		var p1: float = SPINE[i][k]
		var p2: float = SPINE[i + 1][k]
		var p3: float = SPINE[mini(i + 2, n)][k]
		out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u))
	return out


static func _skin_point(t: float, a: float) -> Vector3:
	var s := _spine(t)
	# (a touch flatter underneath, like a real animal's belly)
	var ry: float = float(s[3]) * (1.0 if sin(a) > 0.0 else 0.86)
	return Vector3(cos(a) * float(s[2]), float(s[1]) + sin(a) * ry, float(s[0]))


static func _shells(point: Callable, fur: Callable, rings: int, segs: int, shells: int) -> ArrayMesh:
	## A lofted skin (point(t, angle)) stacked `shells` times for rat_fur:
	## surface 0 is the skin itself (it alone casts the shadow), surface 1 the
	## hair shells above it.
	var mesh := ArrayMesh.new()
	_shell_range(mesh, point, fur, rings, segs, shells, 0, 1)
	_shell_range(mesh, point, fur, rings, segs, shells, 1, shells)
	return mesh


static func _shell_range(mesh: ArrayMesh, point: Callable, fur: Callable, rings: int, segs: int, shells: int, from: int, to: int) -> void:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for s in range(from, to):
		var h := float(s) / float(maxi(shells - 1, 1))
		var first := v.size()
		for r in rings + 1:
			var t := float(r) / float(rings)
			for g in segs + 1:
				var a := TAU * float(g) / float(segs)
				var p: Vector3 = point.call(t, a)
				var dt: Vector3 = point.call(minf(t + 0.01, 1.0), a) - point.call(maxf(t - 0.01, 0.0), a)
				var da: Vector3 = point.call(t, a + 0.05) - point.call(t, a - 0.05)
				var n := da.cross(dt).normalized()
				if n.length() < 0.5:
					n = Vector3(cos(a), sin(a), 0.0)
				v.append(p)
				nrm.append(n)
				uv.append(Vector2(float(g) / float(segs), t))
				uv2.append(Vector2(h, float(fur.call(t))))
		for r in rings:
			for g in segs:
				var i0 := first + r * (segs + 1) + g
				var i1 := i0 + 1
				var i2 := i0 + segs + 1
				var i3 := i2 + 1
				idx.append_array([i0, i1, i2, i1, i3, i2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


static func sculpted() -> bool:
	return PhotoModels.has("rat", "body")


static func coat_mesh() -> ArrayMesh:
	if sculpted():
		return PhotoModels.fur_shells("rat", "body", SHELLS)
	if _coat == null:
		_coat = _shells(_skin_point, func(t: float) -> float: return float(_spine(t)[4]), RINGS, SEGS, SHELLS)
	return _coat


static func _leg_point(t: float, a: float) -> Vector3:
	## A leg hanging from its hip (origin), t 0 hip .. 1 ankle.
	var r := lerpf(0.058, 0.022, t) * (1.0 - 0.9 * maxf(0.0, (t - 0.94) / 0.06))
	return Vector3(cos(a) * r, -t * 0.2, sin(a) * r * 1.2 - 0.02 * sin(t * PI))


static func leg_mesh(front := true) -> ArrayMesh:
	if sculpted():
		return PhotoModels.fur_shells("rat", "leg_f" if front else "leg_b", 8)
	if _leg_coat == null:
		_leg_coat = _shells(_leg_point, func(t: float) -> float: return lerpf(0.75, 0.2, t), 8, 10, 8)
	return _leg_coat


static var _arm_coat: ArrayMesh


static func arm_mesh() -> ArrayMesh:
	## The first-person forearm (ViewModel): a tube along z from the wrist
	## (-0.15) to the elbow (0.19), a little thicker toward the elbow.
	if _arm_coat == null:
		_arm_coat = _shells(func(t: float, a: float) -> Vector3:
			var r := lerpf(0.046, 0.058, t)
			return Vector3(cos(a) * r, sin(a) * r, lerpf(-0.15, 0.19, t)),
			func(t: float) -> float: return lerpf(0.45, 0.8, t), 8, 14, 12)
	return _arm_coat


static func tail_mesh() -> ArrayMesh:
	## A long tapering tail that curls along the ground behind (UV.y 0 root .. 1 tip).
	if sculpted() and PhotoModels.has("rat", "tail"):
		return PhotoModels.mesh("rat", "tail")
	if _tail == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 26
		var segs := 8
		for r in rings + 1:
			var t := float(r) / float(rings)
			var c := Vector3(sin(t * 2.4) * 0.16, 0.19 - 0.16 * sin(minf(t * 2.2, 1.0) * PI * 0.5) + 0.03 * t * t, 0.43 + t * 0.56)
			var rad := lerpf(0.042, 0.009, sqrt(t))
			for g in segs + 1:
				var a := TAU * float(g) / float(segs)
				var n := Vector3(cos(a), sin(a), 0.0)
				st.set_normal(n)
				st.set_uv(Vector2(float(g) / float(segs), t))
				st.add_vertex(c + n * rad)
		for r in rings:
			for g in segs:
				var i0 := r * (segs + 1) + g
				st.add_index(i0); st.add_index(i0 + segs + 1); st.add_index(i0 + 1)
				st.add_index(i0 + 1); st.add_index(i0 + segs + 1); st.add_index(i0 + segs + 2)
		_tail = st.commit()
	return _tail


static func whisker_mesh() -> ArrayMesh:
	if _whiskers == null:
		var v := PackedVector3Array()
		for side: float in [-1.0, 1.0]:
			for i in 6:
				var root := Vector3(side * 0.045, 0.2 + 0.012 * (i % 3), -0.43 + 0.012 * (i / 3))
				var tip := root + Vector3(side * (0.13 + 0.02 * (i % 3)), 0.03 * ((i % 3) - 1) - 0.01, -0.03 + 0.05 * (i / 3))
				var mid := (root + tip) * 0.5 + Vector3(0, -0.012, -0.01)
				v.append_array([root, mid, mid, tip])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		_whiskers = ArrayMesh.new()
		_whiskers.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	return _whiskers


static func fur_material(coat: int, fine := false) -> ShaderMaterial:
	## A coat's fur. `fine`: the first-person forearm, seen from a hand's
	## breadth away - finer, shorter, denser hair than the body needs.
	var key := "fur%d%s" % [coat, "f" if fine else ""]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/rat_fur.gdshader")
		var c: Array = FURS[coat % FURS.size()]
		m.set_shader_parameter("fur_color", c[0])
		m.set_shader_parameter("tip_color", c[1])
		m.set_shader_parameter("belly_color", c[2])
		if fine:
			m.set_shader_parameter("density", 520.0)
			m.set_shader_parameter("fur_len", 0.022)
		_mats[key] = m
	return _mats[key]


static func skin_material(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/rat_skin.gdshader")
		m.set_shader_parameter("skin_color", SKIN if kind != "tail" else Color(0.6, 0.46, 0.43))
		m.set_shader_parameter("rings", 60.0 if kind == "tail" else 0.0)
		m.set_shader_parameter("sway", 0.09 if kind == "tail" else 0.0)
		m.set_shader_parameter("through", 0.3 if kind == "ear" else 0.12)
		_mats[kind] = m
	return _mats[kind]


static func std(key: String, color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		m.metallic_specular = 0.6
		_mats[key] = m
	return _mats[key]


static func warm_models() -> Array[Node3D]:
	## One of each Photo rat material, for the shader warm-up behind the loading screen.
	var out: Array[Node3D] = []
	for pair: Array in [[_split(coat_mesh(), 1), fur_material(0), "Rat fur"], [tail_mesh(), skin_material("tail"), "Rat tail"],
			[_split(coat_mesh(), 0), skin_material("ear"), "Rat skin"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = pair[0]
		mi.material_override = pair[1]
		mi.name = pair[2]
		mi.scale = Vector3.ONE * 0.5
		out.append(mi)
	return out


static func coat_of(class_id: String) -> int:
	return absi(class_id.hash()) % FURS.size()


func _part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else _body).add_child(mi)
	return mi


func _furred(mesh: ArrayMesh, fur: Material, parent: Node3D = null) -> void:
	## A shell-fur mesh as two instances: the skin (casts the shadow) and the
	## hair above it (too fine to shadow anything).
	for surface in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _split(mesh, surface)
		mi.material_override = fur
		if surface == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(parent if parent != null else _body).add_child(mi)


static var _splits: Dictionary = {}


static func _split(mesh: ArrayMesh, surface: int) -> ArrayMesh:
	var key := "%d|%d" % [mesh.get_instance_id(), surface]
	if not _splits.has(key):
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface))
		_splits[key] = one
	return _splits[key]


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var coat := coat_of(rat.class_id if rat != null else "digger")
	var fur := fur_material(coat)
	_furred(coat_mesh(), fur)
	_part(tail_mesh(), skin_material("tail"), Vector3.ZERO)
	var model := sculpted()
	# legs: front pair then back pair, each hanging from its hip
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var hip := (FRONT_HIP if front else BACK_HIP) if model else (Vector3(0.1, 0.2, -0.02) if front else Vector3(0.13, 0.2, 0.27))
		var leg := Node3D.new()
		leg.position = Vector3(side * hip.x, hip.y, hip.z)
		_body.add_child(leg)
		_furred(leg_mesh(front), fur, leg)
		if model:   # (a bare pink foot: pads, long toes, claws)
			_part(PhotoModels.mesh("rat", "foot_f" if front else "foot_b"), skin_material("paw"), Vector3.ZERO, leg)
			_part(PhotoModels.mesh("rat", "foot_f_nails" if front else "foot_b_nails"), std("claw", Color(0.9, 0.86, 0.78), 0.35), Vector3.ZERO, leg, false)   # a nail on every toe
		else:
			var paw := _part(_ball(0.03), skin_material("paw"), Vector3(0, -0.2, -0.035), leg)
			paw.scale = Vector3(1.0, 0.5, 1.7)
		_legs.append(leg)
	# the face
	var eye_mat := std("eye", Color(0.01, 0.008, 0.008), 0.04)
	for side: float in [-1.0, 1.0]:
		if model:
			var cup := _part(PhotoModels.mesh("rat", "ear"), skin_material("ear"), Vector3(side * EAR_AT.x, EAR_AT.y, EAR_AT.z))
			cup.rotation = Vector3(EAR_TILT.x, side * EAR_TILT.y, side * EAR_TILT.z)
		else:
			var ear := _part(_ball(0.062), skin_material("ear"), Vector3(side * 0.082, 0.37, -0.2))
			ear.scale = Vector3(1.0, 1.0, 0.16)
			ear.rotation = Vector3(-0.25, side * -0.5, side * -0.35)
			_part(_ball(0.021), eye_mat, Vector3(side * 0.078, 0.3, -0.305))
	if model:
		_part(PhotoModels.mesh("rat", "eyes"), eye_mat, Vector3.ZERO)
		_part(PhotoModels.mesh("rat", "nose"), skin_material("nose"), Vector3.ZERO)
	else:
		_part(_ball(0.017), skin_material("nose"), Vector3(0, 0.205, -0.5))
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(0.92, 0.9, 0.84)
	_part(whisker_mesh(), wm, Vector3.ZERO, null, false)
	# gear: brass goggles pushed up on the brow, a canvas pack, the team's harness
	var team_col := Color(0.12, 0.3, 0.85) if rat == null or rat.team == 0 else Color(0.85, 0.14, 0.1)
	if RatSprite.colony_magenta and rat != null and rat.team == 0:
		team_col = Color(0.8, 0.15, 0.6)
	var brass := std("brass", Color(0.78, 0.57, 0.2), 0.32, 1.0)
	var leather := std("leather", Color(0.2, 0.12, 0.07), 0.65)
	var glass := std("lens", Color(0.03, 0.05, 0.06), 0.05)
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.024
		ring.outer_radius = 0.036
		ring.rings = 14
		ring.ring_segments = 6
		var g := _part(ring, brass, Vector3(side * 0.04, 0.352, -0.3) if model else Vector3(side * 0.05, 0.385, -0.25))
		g.rotation = Vector3(PI * 0.5 - 0.5, side * -0.35, 0.0)
		var lens := _part(_ball(0.026), glass, g.position)
		lens.scale = Vector3(1.0, 1.0, 0.3)
		lens.rotation = Vector3(-0.5, side * -0.35, 0.0)
	var band := TorusMesh.new()
	band.inner_radius = 0.098
	band.outer_radius = 0.112
	band.rings = 20
	band.ring_segments = 5
	var strap := _part(band, leather, Vector3(0, 0.285, -0.225))
	strap.rotation = Vector3(0.25, 0, 0)
	strap.scale = Vector3(1.0, 1.9, 1.0)
	if model:
		strap.position = Vector3(0, 0.3, -0.29)
		strap.scale = Vector3(0.82, 1.5, 0.9)
	var team_mat := std("team%s" % team_col.to_html(), team_col, 0.82)
	var harness := TorusMesh.new()
	harness.inner_radius = 0.168
	harness.outer_radius = 0.2
	harness.rings = 22
	harness.ring_segments = 6
	var hn := _part(harness, team_mat, Vector3(0, 0.25, 0.06))
	hn.rotation = Vector3(PI * 0.5, 0, 0)
	hn.scale = Vector3(1.0, 1.3, 0.95)
	if model:
		hn.position = Vector3(0, 0.245, -0.03)
		hn.scale = Vector3(0.74, 1.3, 0.76)
	var lift := Vector3(0, -0.055, -0.02) if model else Vector3.ZERO   # (the pack rides a lower back)
	var pack := BoxMesh.new()
	pack.size = Vector3(0.17, 0.1, 0.22) if model else Vector3(0.2, 0.11, 0.24)
	var canvas := std("canvas", Color(0.5, 0.44, 0.3), 0.95)
	_part(pack, canvas, Vector3(0, 0.455, 0.16) + lift)
	var flap := BoxMesh.new()
	flap.size = Vector3(0.18, 0.03, 0.15) if model else Vector3(0.21, 0.03, 0.16)
	_part(flap, team_mat, Vector3(0, 0.515 if model else 0.52, 0.13) + lift)
	var roll := CylinderMesh.new()
	roll.top_radius = 0.035
	roll.bottom_radius = 0.035
	roll.height = 0.2 if model else 0.24
	roll.radial_segments = 10
	var bed := _part(roll, std("bedroll", Color(0.33, 0.36, 0.26), 0.95), Vector3(0, 0.47, 0.29 if model else 0.305) + lift)
	bed.rotation = Vector3(0, 0, PI * 0.5)
	_part(_ball(0.014), brass, Vector3(0, 0.5, 0.045) + lift)


func _wear_hat() -> void:
	## The rat's hat as a little paper cut-out standing on its head (the same
	## art, edged in its Paper Stock, as the card wears on the other levels);
	## it turns to face whoever is looking, as a card hat would.
	if _hat != null:
		_hat.queue_free()
		_hat = null
	var tex := RatSprite.card_hat(rat.hat, rat.stock if rat.hat != "" else "")
	if tex == null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * HAT_PX
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_hat = _part(q, m, Vector3(0, (0.345 if sculpted() else 0.385) + q.size.y * 0.5, -0.29 if sculpted() else -0.23))


func _process(delta: float) -> void:
	if rat == null:
		return
	var hat_key := rat.hat + "|" + rat.stock
	if hat_key != _hat_key:
		_hat_key = hat_key
		_wear_hat()
	var squash := Vector3.ONE
	if sprite != null:
		position = sprite.position
		squash = sprite.scale
		visible = sprite.visible and squash.x > 0.01   # (folded into a printer: only the paper shows)
	if not _yaw_set:
		_yaw = rat.yaw
		_yaw_set = true
	_yaw = lerp_angle(_yaw, rat.yaw, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = _yaw
	var flat := Vector2(rat.vel.x, rat.vel.z).length()
	var air := not rat.on_floor and not rat.on_ladder and not rat.in_water
	var down := rat.stun > 0.0 or (rat.emote_t > 0.0 and rat.emote == "flop")
	var acting := rat.anim_action_t > 0.0
	_gait += delta * (4.0 + flat * 3.2) * (1.0 if flat > 0.6 or acting else 0.0)
	var stride := clampf(flat / 3.0, 0.0, 1.0) * 0.75
	var want_pitch := 0.0
	if air:
		want_pitch = clampf(rat.vel.y * 0.05, -0.5, 0.5)
	elif acting or rat.carried > 0 and flat < 0.6:
		want_pitch = 0.42   # reared up on the haunches: digging, building, bonking
	if rat.on_ladder:
		want_pitch = 1.2
	_pitch = lerpf(_pitch, want_pitch, clampf(delta * 10.0, 0.0, 1.0))
	_roll = lerpf(_roll, PI * 0.5 if down else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_body.rotation = Vector3(_pitch, 0, _roll)
	_body.position = Vector3(0, absf(sin(_gait)) * 0.016 * stride + sin(_roll) * 0.16 + sin(_pitch) * 0.1, 0)
	for i in _legs.size():
		var front := i < 2
		var ph := _gait + (0.0 if i == 0 or i == 3 else PI)
		var sw := sin(ph) * stride
		if air:
			sw = -0.9 if front else 0.9
		elif acting and front:
			sw = -0.9 + sin(_gait * 2.4 + i * PI) * 0.6
		_legs[i].rotation.x = sw - (_pitch if not front else 0.0)
	# breathing, and the card's squash and stretch
	var breath := 1.0 + sin(Time.get_ticks_msec() * 0.004 + float(get_instance_id() % 7)) * 0.012
	scale = Vector3(squash.x * breath, squash.y, squash.z * breath) if squash.x > 0.01 else Vector3.ONE
