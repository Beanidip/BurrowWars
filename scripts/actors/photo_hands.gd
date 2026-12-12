class_name PhotoHands
extends RefCounted
## Photo level (docs/PHOTOREALISM.md): the player's own hands and what they
## hold. The hand is sculpted from a reference photo of a rat's hand and wears
## that photo as its texture (tools/blender/hand_ref.py holds the landmarks,
## tools/make_photo_hand_tex.py cuts the texture, make_photo_models.py sculpts
## it flat like the photo). It is one mesh (skin + nails) that rests open; its
## blend shapes close the fingers, in steps, round what it holds:
##   grip   - a fist round the pick's haft        (g1, g2, g3, grip)
##   gripw  - the same fist round the wrench's bar (g1, g2, g3, gripw)
##   hold   - the lighter: along the index finger, the middle finger round its
##            far edge, the thumb on the flint wheel (h1, h2, h3, hold);
##            `cock` lifts the thumb off the wheel, ready to strike
## A paw built here is  Hand (mirrored for the left) > Roll (turns the hand
## thumb-up for a hammer grip) > Skin (the mesh), the forearm's fur, and two
## sockets: Fist (a handle runs through it) and Palm (the lighter sits in it).
## Presentation only.

const TEX := "res://assets/photo/hand/"
const CHAINS := {"grip": ["g1", "g2", "g3", "grip"], "gripw": ["g1", "g2", "g3", "gripw"], "hold": ["h1", "h2", "h3", "hold"]}
const CLOSE_TIME := 0.16                        # seconds for the fingers to close or open
const FIST := Vector3(0.0, -0.029, -0.032)     # the hollow of the fist, hand space: a held handle runs through it along the hand's x
# The lighter's seat, hand space (the poses in make_photo_models.py were solved against exactly this: change both together).
const PALM := Vector3(-0.040, -0.0214, -0.0707)
const LIGHTER_SIZE := 0.88
const ROLL := -PI / 2.0                         # thumb-up
const SCALE := 1.45                             # first-person hands are held close: bigger than life, like the reference
const BRASS_TILES := 14.0                       # the worn-brass map repeats this often per unit of the tool
const ARM_SHELLS := 28                          # the forearm's coat: fine strands need many thin layers
const ARM_CAP := 0.034                          # the sculpt's rounded wrist end is this deep: the coat starts thinning there
const ARM_FUR: Array[Color] = [Color(0.461, 0.383, 0.316), Color(0.826, 0.737, 0.674)]   # hair root and tip, measured off the reference photo
const LIGHTER_HINGE := Vector3(-0.0265, 0.021, 0.0)   # (as sculpted: tools/blender/make_photo_models.py)
const LIGHTER_WICK := Vector3(-0.003, 0.05, 0.0)
const LIGHTER_WHEEL := Vector3(0.0165, 0.035, 0.0)
const LID_OPEN := 2.2                           # radians the lid swings back

static var _mats: Dictionary = {}
static var _flame: ArrayMesh
static var _shapes: PackedStringArray     # the hand mesh's blend shapes, by index
static var _arm: Array[Vector3] = []     # the forearm's middle line (arm_line)


static func ready() -> bool:
	var m := PhotoModels.mesh("rat", "hand")
	return m != null and m.get_surface_count() == 2 and m.get_blend_shape_count() >= 10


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


static func arm_line() -> Array[Vector3]:
	## The forearm's middle line in the hand's space: [at the wrist, at the
	## elbow], fitted to the sculpt (the fur's strand map wraps round it).
	if _arm.is_empty():
		_arm = [Vector3(0.0, 0.0, 0.1), Vector3(0.0, -0.07, 0.5)]
		var src := PhotoModels.mesh("rat", "forearm")
		if src != null and src.get_surface_count() > 0:
			var v: PackedVector3Array = src.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var z0 := INF
			var z1 := -INF
			for p in v:
				z0 = minf(z0, p.z)
				z1 = maxf(z1, p.z)
			var near := Vector3.ZERO
			var far := Vector3.ZERO
			var n0 := 0
			var n1 := 0
			for p in v:
				var k := (p.z - z0) / maxf(z1 - z0, 0.001)
				if k > 0.1 and k < 0.3:
					near += p
					n0 += 1
				elif k > 0.7 and k < 0.9:
					far += p
					n1 += 1
			if n0 > 2 and n1 > 2:
				near /= float(n0)
				far /= float(n1)
				var ax := (far - near).normalized()
				# from where the wrist's rounded end gives way to the arm's side, to the elbow
				_arm = [near + ax * ((z0 + ARM_CAP - near.z) / ax.z), near + ax * ((z1 - near.z) / ax.z)]
	return _arm


static func arm_fur(coat: int) -> ShaderMaterial:
	## The forearm's fur (rat_fur_fine.gdshader): fine strands combed down the
	## arm, the photo's grey-beige with a breath of the class's coat in it, so
	## the fur and the wrist in the texture are one arm.
	var key := "arm%d" % coat
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/rat_fur_fine.gdshader")
		var c: Array = RatBody.FURS[coat % RatBody.FURS.size()]
		var line := arm_line()
		m.set_shader_parameter("strands", load(TEX + "fur_strands.png"))
		m.set_shader_parameter("fur_color", ARM_FUR[0].lerp(ARM_FUR[1], 0.42).lerp(c[0] as Color, 0.12))   # (the shader darkens the roots itself)
		m.set_shader_parameter("tip_color", ARM_FUR[1].lerp(c[1] as Color, 0.12))
		m.set_shader_parameter("fur_len", 0.013)             # short, close fur
		m.set_shader_parameter("lift", 0.5)
		m.set_shader_parameter("lay", (line[0] - line[1]).normalized() + Vector3(0.0, -0.08, 0.0))   # lying down the arm, toward the hand (it laps over the wrist)
		m.set_shader_parameter("arm_a", line[0])
		m.set_shader_parameter("arm_b", line[1])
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


static func brass_worn(key: String, tint: Color, rough := 1.0) -> StandardMaterial3D:
	## Old brass that has seen work (tools/make_photo_metal_tex.py): tarnished
	## in dull blotches, pitted, scratched back to bright metal. The sculpt's
	## vertex colour (patina in the hollows) and `tint` are the brass itself;
	## the map lies on the model's own axes, so it does not swim. rough
	## scales the map's roughness (above 1: duller - a tool held this close in
	## the sun must not flash like a lamp).
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = tint
		m.albedo_texture = load(TEX + "brass_worn_albedo.png")
		m.metallic = 1.0
		m.metallic_specular = 0.5
		m.roughness = rough
		m.roughness_texture = load(TEX + "brass_worn_rough.png")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.normal_enabled = true
		m.normal_texture = load(TEX + "brass_worn_normal.png")
		m.normal_scale = 0.7
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * BRASS_TILES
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
	var skin_mi := MeshInstance3D.new()
	skin_mi.name = "Skin"
	skin_mi.mesh = PhotoModels.mesh("rat", "hand")
	skin_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in skin_mi.mesh.get_surface_count():   # (the sculpt's materials are named "skin" and "claw")
		var src := skin_mi.mesh.surface_get_material(i)
		skin_mi.set_surface_override_material(i, nail() if (src != null and src.resource_name == "claw") or (src == null and i == 1) else skin())
	roll.add_child(skin_mi)
	var coat := PhotoModels.fur_shells("rat", "forearm", ARM_SHELLS)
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
	paw.set_meta("chain", "grip")
	paw.set_meta("curl", 0.0)


static func socket(paw: Node3D, which: String) -> Node3D:
	return paw.get_node_or_null("Hand/Roll/" + which) as Node3D


static func set_pose(paw: Node3D, pose: String, rolled: bool, snap := false, delta := 0.016, cock := 0.0) -> void:
	## Move the fingers toward a pose ("open", "grip", "gripw", "hold") and
	## turn the hand thumb-up (or flat again): quickly, but never in one frame
	## unless `snap`. cock (hold only): 0 thumb on the wheel .. 1 lifted off it.
	var roll := paw.get_node_or_null("Hand/Roll") as Node3D
	if roll == null:
		return
	var chain: String = paw.get_meta("chain", "grip")
	var curl: float = paw.get_meta("curl", 0.0)
	var step := 1.0 if snap else delta / CLOSE_TIME
	if pose != "open" and (curl <= 0.0 or snap or (CHAINS[pose] as Array)[0] == (CHAINS[chain] as Array)[0]):
		chain = pose                                   # (the two fists share their way shut: no need to open between them)
	if pose == chain:
		curl = move_toward(curl, 1.0, step)
	else:
		curl = move_toward(curl, 0.0, step)            # open (first, if the hand is shut round something else)
	paw.set_meta("chain", chain)
	paw.set_meta("curl", curl)
	pose_at(paw, chain, curl, cock)
	var to := ROLL if rolled else 0.0
	roll.rotation.z = to if snap else lerp_angle(roll.rotation.z, to, minf(1.0, delta * 16.0))


static func pose_at(paw: Node3D, chain: String, curl: float, cock := 0.0) -> void:
	## Set the fingers outright: `curl` 0 open .. 1 shut along a chain of blend shapes.
	var mi := paw.get_node_or_null("Hand/Roll/Skin") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	if _shapes.is_empty():
		for b in mi.mesh.get_blend_shape_count():
			_shapes.append(String(mi.mesh.get_blend_shape_name(b)))
	var keys: Array = CHAINS[chain]
	var x := smoothstep(0.0, 1.0, curl) * float(keys.size())
	var i := mini(int(x), keys.size() - 1)
	var f := x - float(i)
	var w := {keys[i]: f}                              # between two steps: the one behind fades as the one ahead grows
	if i >= 1:
		w[keys[i - 1]] = 1.0 - f
	if chain == "hold" and cock > 0.0:
		var held: float = w.get("hold", 0.0)
		w["hold"] = held * (1.0 - cock)
		w["cock"] = held * cock
	for b in _shapes.size():
		mi.set_blend_shape_value(b, w.get(_shapes[b], 0.0))


static func curl_of(paw: Node3D) -> float:
	return paw.get_meta("curl", 0.0)


static func pick() -> Node3D:
	## What a rat digs with: a wooden haft, a brass head, a twine lashing.
	var n := Node3D.new()
	n.name = "Pick"
	n.add_child(PhotoModels.part("props", "pick_haft", PhotoProps.wood(), false))
	# (worn, duller brass than the Spring's coil: held this close, a mirror-bright head blooms into a lamp)
	n.add_child(PhotoModels.part("props", "pick_head", brass_worn("brass_pick", Color(0.8, 0.66, 0.32), 1.25), false))
	n.add_child(PhotoModels.part("props", "pick_lash", RatBody.std("photo_twine", Color(0.76, 0.66, 0.46), 0.92), false))
	_seat(n, 0.9, -0.3, 0.62)   # (the head turned so it reads from behind the hand; the "grip" fist was solved round it as seated here)
	return n


static func wrench() -> Node3D:
	## The Tinker Wrench: an old brass adjustable wrench, worn bright on its edges.
	var n := Node3D.new()
	n.name = "Wrench"
	n.add_child(PhotoModels.part("props", "wrench", brass_worn("brass_old", Color(1.0, 0.97, 0.9)), false))
	_seat(n, 1.15, -0.3, 0.7)   # (its flat face toward the eye; the "gripw" fist was solved round it as seated here)
	return n


static func _seat(tool: Node3D, turn: float, lean: float, size: float) -> void:
	## Seat a tool in the Fist socket: turned about its own handle, then leaned forward out of the fist.
	tool.basis = (Basis(Vector3(0, 0, 1), lean) * Basis(Vector3(0, 1, 0), turn)).scaled(Vector3.ONE * size)


static func lighter() -> Node3D:
	## A brushed-steel flip lighter: Lid swings on its hinge, Flame stands on the wick.
	var n := Node3D.new()
	n.name = "Lighter"
	n.scale = Vector3.ONE * LIGHTER_SIZE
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
	# the flint's sparks: one small burst when the wheel is struck
	var spark := CPUParticles3D.new()
	spark.name = "Spark"
	# from the wheel's top edge, clear of the chimney's top (the chimney is solid: sparks sent
	# straight at the wick from the wheel's middle fly inside it and are never seen)
	spark.position = LIGHTER_WHEEL + Vector3(-0.006, 0.0125, 0.0)
	spark.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spark.emission_box_extents = Vector3(0.0015, 0.0008, 0.0045)
	spark.emitting = false
	spark.one_shot = true
	spark.amount = 12
	spark.lifetime = 0.2
	spark.explosiveness = 0.92
	spark.local_coords = true
	spark.direction = Vector3(-0.72, 0.69, 0.0)    # off the wheel, up and over toward the wick
	spark.spread = 24.0
	spark.initial_velocity_min = 0.08
	spark.initial_velocity_max = 0.26
	spark.gravity = Vector3(0, -0.5, 0)
	spark.scale_amount_min = 0.5
	spark.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.92, 0.7, 1.0))
	fade.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
	spark.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.004
	quad.material = spark_material()
	spark.mesh = quad
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(spark)
	return n


static func spark_material() -> StandardMaterial3D:
	if not _mats.has("spark"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.cull_mode = BaseMaterial3D.CULL_DISABLED     # the lighter is in the mirrored left hand: a mirrored quad faces away
		m.albedo_color = Color(1.6, 1.3, 0.8)
		_mats["spark"] = m
	return _mats["spark"]


static func strike(n: Node3D) -> void:
	## The flint wheel is struck: one burst of sparks.
	var spark := n.get_node("Spark") as CPUParticles3D
	spark.restart()
	spark.emitting = true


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
