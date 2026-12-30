class_name PaperProps
extends Node3D
## Papercraft set dressing (experimental branch), presentation only: paper
## cut-out clouds hung on strings over the diorama, swaying a little, like a
## stop-motion set's rigging; team banners with the cheese emblem on the base
## pillars; felt flowers and paper grass tufts on the grass (gone as soon as
## the block under them is dug). Nothing here has collision or touches gameplay.

var world: VoxelWorld
var m: Match                      # (the rats that brush the flowers aside; may be null)
const FLOWERS := 260
const FLOWER_SWAY := 0.07         # how far a flower's top sways in the breeze (card heights)
const PUSHERS := 8                # rats passed to the flower shader (the nearest to the camera)
const PUSH_RANGE := 30.0          # rats farther than this from the camera don't bend flowers (too small to see)
var _decor: Dictionary = {}       # Vector3i (supporting block or the cell it stands in) -> [[MultiMesh, index], ...]
var _flower_mms: Array[MultiMeshInstance3D] = []   # one batch per flower / tuft texture (7 draw calls, not 260)
var _scattered := false

const CLOUDS := 16
const STRING_LEN := 60.0

var _clouds: Array[Node3D] = []
var _phase: Array[float] = []
static var _string_mat: StandardMaterial3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7071
	if _string_mat == null:
		_string_mat = StandardMaterial3D.new()
		_string_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_string_mat.albedo_color = Color(0.32, 0.28, 0.26)
	var mid := Vector3(VoxelWorld.SX * 0.5, 0, VoxelWorld.SZ * 0.5)
	for i in CLOUDS:
		# a ring of clouds round and over the island, higher toward the outside
		var a := TAU * float(i) / CLOUDS + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(30.0, 95.0)
		var pos := mid + Vector3(cos(a) * r, MapGenerator.GROUND + rng.randf_range(24.0, 34.0) + r * 0.08, sin(a) * r)
		var rig := Node3D.new()            # hangs from the top of its string; sways about it
		rig.position = pos + Vector3(0, STRING_LEN, 0)
		add_child(rig)
		var card := Sprite3D.new()
		card.texture = load("res://assets/props/cloud_%d.png" % (i % 3))
		card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		card.shaded = false
		card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.pixel_size = rng.randf_range(0.024, 0.04)
		card.position = Vector3(0, -STRING_LEN - 2.5, 0)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(card)
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.05, STRING_LEN, 0.05)
		box.material = _string_mat
		line.mesh = box
		line.position = Vector3(0, -STRING_LEN * 0.5, 0)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(line)
		_clouds.append(rig)
		_phase.append(rng.randf() * TAU)


	if world != null:
		world.prebuilt.connect(_scatter)
		world.block_changed.connect(_on_block)
	if m != null:
		m.world_replaced.connect(rescatter)
		m.layout_changed.connect(_banners)


var _banner_cards: Array[Sprite3D] = []


func _banners() -> void:
	## A banner on the outer face of each corner pillar of both bases.
	for b in _banner_cards:
		b.queue_free()
	_banner_cards.clear()
	if m != null and m.free_mode and not m.has_bases():
		return   # (the flat build plot)
	for team in 2:
		var z := MapGenerator.base_zone(team)
		var x0 := int(z.position.x)
		var x1 := int(z.end.x) - 1
		var z0 := int(z.position.z)
		var z1 := int(z.end.z) - 1
		for cx: int in [x0, x1]:
			for cz: int in [z0, z1]:
				var b := Sprite3D.new()
				b.texture = load("res://assets/props/banner_%d.png" % team)
				b.pixel_size = 0.0045
				b.shaded = false
				b.modulate = Color(0.92, 0.9, 0.86)
				b.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				var out := -1.0 if cx == x0 else 1.0
				b.position = Vector3(cx + 0.5 + out * 0.54, z.position.y + 2.95, cz + 0.5)
				b.rotation.y = out * PI * 0.5
				b.visible = _rigging_on
				add_child(b)
				_banner_cards.append(b)


func rescatter() -> void:
	## A quick-load swapped the whole grid: flowers for the map that's there now.
	for mmi in _flower_mms:
		mmi.queue_free()
	_flower_mms.clear()
	_decor.clear()
	_scattered = false
	_scatter()


func _scatter() -> void:
	## Felt flowers and paper grass tufts on open grass, away from the bases.
	if _scattered:
		return
	_scattered = true
	_banners()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	var textures: Array[Texture2D] = []
	for i in 4:
		textures.append(load("res://assets/props/flower_%d.png" % i))
	for i in 3:
		textures.append(load("res://assets/props/tuft_%d.png" % i))
	var spots: Array = []        # per texture: [[Transform3D, under], ...]
	for i in textures.size():
		spots.append([])
	var placed := 0
	var tries := 0
	while placed < FLOWERS and tries < FLOWERS * 8:
		tries += 1
		var x := rng.randi_range(2, VoxelWorld.SX - 3)
		var zz := rng.randi_range(2, VoxelWorld.SZ - 3)
		var y := world.surface_y(x, zz)
		var under := Vector3i(x, y - 1, zz)
		if world.get_cell(under) != Blocks.GRASS or world.get_cell(under + Vector3i.UP) != Blocks.AIR:
			continue
		if MapGenerator.in_any_base(under + Vector3i.UP, 2.0):
			continue
		var kind := rng.randf()
		var tex := rng.randi_range(0, 3) if kind < 0.45 else 4 + rng.randi_range(0, 2)
		var size := 128.0 * rng.randf_range(0.0036, 0.005)          # (the old Sprite3D: 128 px x pixel_size)
		var pos := Vector3(x + rng.randf_range(0.2, 0.8), y, zz + rng.randf_range(0.2, 0.8))
		(spots[tex] as Array).append([Transform3D(Basis.from_scale(Vector3.ONE * size), pos), under])
		placed += 1
	for t in textures.size():
		var list: Array = spots[t]
		if list.is_empty():
			continue
		var mmi := card_batch(textures[t], true, true, list.size(), true)
		mmi.set_meta("flower", true)
		mmi.visible = _flowers_on
		add_child(mmi)
		_flower_mms.append(mmi)
		for i in list.size():
			mmi.multimesh.set_instance_transform(i, list[i][0])
			var under: Vector3i = list[i][1]
			for c: Vector3i in [under, under + Vector3i.UP]:
				if not _decor.has(c):
					_decor[c] = []
				(_decor[c] as Array).append([mmi.multimesh, i])


static var _card_mats: Dictionary = {}    # [texture path, shaded] -> StandardMaterial3D (shared by every batch)
static var _card_quads: Dictionary = {}   # foot at the bottom or centred -> QuadMesh


static var _sway_mats: Dictionary = {}    # texture path -> ShaderMaterial (paper_flower: the swaying flowers and tufts)


static func sway_material(tex: Texture2D) -> ShaderMaterial:
	## The flowers' and tufts' card (paper_flower.gdshader): the breeze sways
	## the top on the stepped clock and a rat walking through bends it aside.
	var mat: ShaderMaterial = _sway_mats.get(tex.resource_path)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/paper_flower.gdshader")
		mat.set_shader_parameter("tex", tex)
		mat.set_shader_parameter("step_fps", Config.VFX_STEP_FPS)
		mat.set_shader_parameter("sway", FLOWER_SWAY)
		_sway_mats[tex.resource_path] = mat
	return mat


static func card_batch(tex: Texture2D, shaded: bool, foot: bool, count: int, sways := false) -> MultiMeshInstance3D:
	## A batch of paper cards in one draw call: a MultiMesh of unit quads,
	## each turned to the camera about the vertical (like a Y-billboard
	## Sprite3D), sized by its instance scale, alpha cut, mipmapped, no shadow.
	## `foot`: the card stands on its instance origin (else centred on it).
	## `sways`: a flower or tuft (sway_material: breeze and brush-aside).
	var key := [tex.resource_path, shaded]
	var mat: Material = sway_material(tex) if sways else _card_mats.get(key)
	if mat == null:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = tex
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		sm.alpha_scissor_threshold = 0.5
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		sm.billboard_keep_scale = true
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_card_mats[key] = sm
		mat = sm
	var quad: QuadMesh = _card_quads.get(foot)
	if quad == null:
		quad = QuadMesh.new()
		quad.size = Vector2.ONE
		quad.center_offset = Vector3(0, 0.5, 0) if foot else Vector3.ZERO
		_card_quads[foot] = quad
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


func _on_block(cell: Vector3i, _old: int, _new: int) -> void:
	## Dug out from under, or built over: the paper flower goes.
	if not _decor.has(cell):
		return
	for e: Array in _decor[cell]:            # (its other cell may already have hidden it: harmless)
		(e[0] as MultiMesh).set_instance_transform(int(e[1]), Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_decor.erase(cell)


var _flowers_on := true
var _rigging_on := true


func show_parts(flowers: bool, rigging: bool) -> void:
	## VisualSwitches: the flowers and tufts; the clouds, strings and banners.
	_flowers_on = flowers
	_rigging_on = rigging
	for c in get_children():
		if c is Node3D:
			(c as Node3D).visible = flowers if c.has_meta("flower") else rigging


func _process(_delta: float) -> void:
	_feed_pushers()
	var t := Time.get_ticks_msec() * 0.001
	for i in _clouds.size():
		_clouds[i].rotation = Vector3(sin(t * 0.35 + _phase[i]) * 0.012, 0, cos(t * 0.27 + _phase[i]) * 0.012)


var _pushers := PackedVector4Array()


static func pushers_for(rats: Array, eye: Vector3, count := PUSHERS, reach := PUSH_RANGE) -> PackedVector4Array:
	## The rats that bend flowers this frame: the `count` nearest to `eye`
	## within `reach`, as feet positions with w = 1; the rest of the slots
	## are zero (w = 0: unused). Looks only.
	var near: Array = []
	for r: Variant in rats:
		if r == null or not is_instance_valid(r) or not (r is Node3D) or not (r as Node3D).visible:
			continue
		var p: Vector3 = (r as Node3D).position   # (rats live in the match, which sits at the origin)
		var d := p.distance_squared_to(eye)
		if d <= reach * reach:
			near.append([d, p])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out := PackedVector4Array()
	out.resize(count)
	for i in mini(count, near.size()):
		var p: Vector3 = near[i][1]
		out[i] = Vector4(p.x, p.y, p.z, 1.0)
	return out


func _feed_pushers() -> void:
	if not _flowers_on or _flower_mms.is_empty() or not visible:
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	_pushers = pushers_for(m.rats if m != null else [], cam.global_position)
	for mmi in _flower_mms:
		(mmi.material_override as ShaderMaterial).set_shader_parameter("pushers", _pushers)
