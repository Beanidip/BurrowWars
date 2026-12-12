class_name PhotoHands
extends RefCounted
## Photo level (docs/PHOTOREALISM.md): the player's own hands and what they
## hold. The hand is sculpted from a reference photo of a rat's hand and wears
## that photo as its texture (tools/blender/hand_ref.py holds the landmarks,
## tools/make_photo_hand_tex.py cuts the texture, make_photo_models.py sculpts
## it flat like the photo and bends it into three poses):
##   open  - flat, fingers spread            (rat.glb: hand)
##   grip  - a fist round a handle           (hand_grip)
##   hold  - cupped over something small     (hand_hold)
## A paw built here is  Hand (mirrored for the left) > Roll (turns the hand
## thumb-up for a hammer grip) > one node per pose, the forearm's fur, and two
## sockets: Fist (a handle runs through it) and Palm (the lighter sits in it).
## Presentation only.

const TEX := "res://assets/photo/hand/"
const POSES := {"open": "hand", "grip": "hand_grip", "hold": "hand_hold"}
const FIST := Vector3(0.0, -0.029, -0.032)     # the hollow of the fist, hand space: a held handle runs through it along the hand's x
const PALM := Vector3(-0.012, -0.024, -0.024)  # under the cupped palm
const ROLL := -PI / 2.0                         # thumb-up
const SCALE := 1.45                             # first-person hands are held close: bigger than life, like the reference
const ARM_FUR: Array[Color] = [Color(0.461, 0.383, 0.316), Color(0.826, 0.737, 0.674)]   # hair root and tip, measured off the reference photo
const LIGHTER_HINGE := Vector3(-0.0265, 0.021, 0.0)   # (as sculpted: tools/blender/make_photo_models.py)
const LIGHTER_WICK := Vector3(-0.003, 0.05, 0.0)
const LID_OPEN := 2.2                           # radians the lid swings back

static var _mats: Dictionary = {}
static var _flame: ArrayMesh


static func ready() -> bool:
	return PhotoModels.has("rat", "hand") and PhotoModels.has("rat", "hand_grip") and PhotoModels.has("rat", "hand_hold")


static func skin() -> StandardMaterial3D:
	## Bare skin: the photo itself, the sculpt's pink pads over it, a little light through the fingers.
	if not _mats.has("skin"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEX + "rat_hand_albedo.png")
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.normal_enabled = true
		m.normal_texture = load(TEX + "rat_hand_normal.png")
		m.normal_scale = 0.9
		m.roughness = 0.5
		m.metallic_specular = 0.4
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.3
		m.subsurf_scatter_skin_mode = true
		m.rim_enabled = true
		m.rim = 0.12
		m.rim_tint = 0.6
		_mats["skin"] = m
	return _mats["skin"]


static func nail() -> StandardMaterial3D:
	if not _mats.has("nail"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEX + "rat_hand_albedo.png")
		m.albedo_color = Color(0.97, 0.94, 0.86)
		m.roughness = 0.26
		m.metallic_specular = 0.6
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.2
		_mats["nail"] = m
	return _mats["nail"]


static func arm_fur(coat: int) -> ShaderMaterial:
	## The forearm's fur: the photo's grey-beige with a breath of the class's
	## coat in it, so the fur and the wrist in the texture are one arm.
	var key := "arm%d" % coat
	if not _mats.has(key):
		var m := RatBody.fur_material(coat, true).duplicate() as ShaderMaterial
		var c: Array = RatBody.FURS[coat % RatBody.FURS.size()]
		var mid := ARM_FUR[0].lerp(ARM_FUR[1], 0.45)
		m.set_shader_parameter("fur_color", mid.lerp(c[0] as Color, 0.15))   # (the shader darkens the roots itself)
		m.set_shader_parameter("tip_color", ARM_FUR[1].lerp(c[1] as Color, 0.15))
		m.set_shader_parameter("belly_color", mid.lerp(ARM_FUR[1], 0.5))
		m.set_shader_parameter("fur_len", 0.016)             # short, close fur
		m.set_shader_parameter("density", 360.0)
		m.set_shader_parameter("lay", Vector3(0.0, -0.1, -0.95))   # lying down the arm, toward the hand (it laps over the wrist)
		_mats[key] = m
	return _mats[key]


static func metal(key: String, rough: float, brushed := false) -> StandardMaterial3D:
	## Old brass / brushed steel: the sculpt's vertex colour (patina, soot) is the colour.
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = not brushed   # (steel: kept bright - a mirror of a dark room is black)
		m.metallic = 0.7 if brushed else 1.0
		m.roughness = rough
		m.metallic_specular = 0.6
		if brushed:
			m.albedo_texture = load(TEX + "steel_brushed.png")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 22.0
		_mats[key] = m
	return _mats[key]


static func flame_material() -> ShaderMaterial:
	if not _mats.has("flame"):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/photo_flame.gdshader")
		_mats["flame"] = m
	return _mats["flame"]


static func build(paw: Node3D, side: float, coat_id: int) -> void:
	## One hand on `paw` (side: +1 right, -1 left - the right one mirrored).
	var hand := Node3D.new()
	hand.name = "Hand"
	hand.scale = Vector3(side, 1.0, 1.0) * SCALE   # (a mirrored instance: the renderer flips its winding)
	var roll := Node3D.new()
	roll.name = "Roll"
	hand.add_child(roll)
	for pose: String in POSES:
		var p := Node3D.new()
		p.name = pose.capitalize()
		p.add_child(PhotoModels.part("rat", POSES[pose], skin(), false))
		p.add_child(PhotoModels.part("rat", String(POSES[pose]) + "_claws", nail(), false))
		p.visible = pose == "open"
		roll.add_child(p)
	var coat := PhotoModels.fur_shells("rat", "forearm", 14)
	var fur := arm_fur(coat_id)
	for surface in 2:
		var mi := MeshInstance3D.new()
		mi.name = "Fur%d" % surface
		mi.mesh = RatBody._split(coat, surface)
		mi.material_override = fur
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roll.add_child(mi)
	# a handle stands up out of the rolled fist: tool +y = the thumb side, tool +x = out past the knuckles
	var fist := Node3D.new()
	fist.name = "Fist"
	fist.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), FIST)
	roll.add_child(fist)
	# the lighter lies under the palm: its top toward the thumb, its face against the skin
	var palm := Node3D.new()
	palm.name = "Palm"
	palm.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), PALM)
	roll.add_child(palm)
	paw.add_child(hand)
	paw.set_meta("pose", "open")


static func socket(paw: Node3D, which: String) -> Node3D:
	return paw.get_node_or_null("Hand/Roll/" + which) as Node3D


static func set_pose(paw: Node3D, pose: String, rolled: bool, snap := false, delta := 0.016) -> void:
	## Show one pose; turn the hand thumb-up (or flat again), quickly but not in one frame.
	var roll := paw.get_node_or_null("Hand/Roll") as Node3D
	if roll == null:
		return
	if paw.get_meta("pose", "") != pose:
		paw.set_meta("pose", pose)
		for p: String in POSES:
			(roll.get_node(p.capitalize()) as Node3D).visible = p == pose
	var to := ROLL if rolled else 0.0
	roll.rotation.z = to if snap else lerp_angle(roll.rotation.z, to, minf(1.0, delta * 16.0))


static func pick() -> Node3D:
	## What a rat digs with: a wooden haft, a brass head, a twine lashing.
	var n := Node3D.new()
	n.name = "Pick"
	n.add_child(PhotoModels.part("props", "pick_haft", PhotoProps.wood(), false))
	# (a duller brass than the Spring's coil: held this close, a mirror-bright head blooms into a lamp)
	n.add_child(PhotoModels.part("props", "pick_head", RatBody.std("photo_brass_pick", Color(0.8, 0.58, 0.22), 0.42, 1.0), false))
	n.add_child(PhotoModels.part("props", "pick_lash", RatBody.std("photo_twine", Color(0.76, 0.66, 0.46), 0.92), false))
	_seat(n, 0.9, -0.3, 0.62)   # (the head turned so it reads from behind the hand)
	return n


static func wrench() -> Node3D:
	## The Tinker Wrench: an old brass adjustable wrench, worn bright on its edges.
	var n := Node3D.new()
	n.name = "Wrench"
	n.add_child(PhotoModels.part("props", "wrench", metal("brass_old", 0.4), false))
	_seat(n, 1.15, -0.3, 0.7)   # (its flat face toward the eye)
	n.position = n.basis.z.normalized() * -0.010   # (a flat bar in a round fist: nudged so the thumb tip stays behind it)
	return n


static func _seat(tool: Node3D, turn: float, lean: float, size: float) -> void:
	## Seat a tool in the Fist socket: turned about its own handle, then leaned forward out of the fist.
	tool.basis = (Basis(Vector3(0, 0, 1), lean) * Basis(Vector3(0, 1, 0), turn)).scaled(Vector3.ONE * size)


static func lighter() -> Node3D:
	## A brushed-steel flip lighter: Lid swings on its hinge, Flame stands on the wick.
	var n := Node3D.new()
	n.name = "Lighter"
	var steel := metal("steel_brushed", 0.36, true)
	n.add_child(PhotoModels.part("props", "lighter_body", steel, false))
	var insert := PhotoModels.part("props", "lighter_insert", metal("steel_insert", 0.45), false)
	insert.name = "Insert"
	n.add_child(insert)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = LIGHTER_HINGE
	lid.add_child(PhotoModels.part("props", "lighter_lid", steel, false))
	n.add_child(lid)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = flame_mesh()
	flame.material_override = flame_material()
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = LIGHTER_WICK
	flame.visible = false
	n.add_child(flame)
	return n


static func set_lighter(n: Node3D, lid: float, flame: float) -> void:
	## lid: 0 shut .. 1 flipped open. flame: 0 out .. 1 burning.
	(n.get_node("Lid") as Node3D).rotation.z = LID_OPEN * lid
	(n.get_node("Insert") as Node3D).visible = lid > 0.02
	var f := n.get_node("Flame") as MeshInstance3D
	f.visible = flame > 0.01
	f.scale = Vector3(0.6 + 0.4 * flame, flame, 0.6 + 0.4 * flame)


static func flame_mesh() -> ArrayMesh:
	## A teardrop, 0.046 tall: UV.y runs from the wick (0) to the tip (1).
	if _flame != null:
		return _flame
	var rings := 16
	var segs := 14
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in rings + 1:
		var t := float(r) / float(rings)
		var rad := 0.0078 * sin(PI * sqrt(t)) * (1.0 - 0.2 * t)
		var t2 := minf(t + 0.02, 1.0)
		var slope := (0.0078 * sin(PI * sqrt(t2)) * (1.0 - 0.2 * t2) - rad) / (0.046 * maxf(t2 - t, 0.001))
		for s in segs + 1:
			var a := TAU * float(s) / float(segs)
			v.append(Vector3(cos(a) * rad, t * 0.046, sin(a) * rad))
			nr.append(Vector3(cos(a), -slope, sin(a)).normalized())
			uv.append(Vector2(float(s) / float(segs), t))
	for r in rings:
		for s in segs:
			var a0 := r * (segs + 1) + s
			var b0 := a0 + segs + 1
			idx.append_array(PackedInt32Array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_flame = ArrayMesh.new()
	_flame.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _flame


static func warm_models() -> Array[Node3D]:
	## One of each material here, for the shader warm-up behind the loading screen.
	var out: Array[Node3D] = []
	if not ready():
		return out
	var paw := Node3D.new()
	build(paw, 1.0, 0)
	out.append(paw)
	for n: Node3D in [wrench(), lighter()]:
		out.append(n)
	set_lighter(out[2], 1.0, 1.0)
	return out
