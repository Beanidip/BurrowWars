class_name PaperProps
extends Node3D
## Papercraft set dressing (experimental branch), presentation only: paper
## cut-out clouds hung on strings over the diorama, swaying a little, like a
## stop-motion set's rigging; team banners with the cheese emblem on the base
## pillars; felt flowers and paper grass tufts on the grass (gone as soon as
## the block under them is dug). Nothing here has collision or touches gameplay.

var world: VoxelWorld
const FLOWERS := 260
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
		_banners()
		world.prebuilt.connect(_scatter)
		world.block_changed.connect(_on_block)


func _banners() -> void:
	## A banner on the outer face of each corner pillar of both bases.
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
				b.position = Vector3(cx + 0.5 + out * 0.54, MapGenerator.GROUND + 2.95, cz + 0.5)
				b.rotation.y = out * PI * 0.5
				add_child(b)


func _scatter() -> void:
	## Felt flowers and paper grass tufts on open grass, away from the bases.
	if _scattered:
		return
	_scattered = true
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
		var mmi := card_batch(textures[t], true, true, list.size())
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


static func card_batch(tex: Texture2D, shaded: bool, foot: bool, count: int) -> MultiMeshInstance3D:
	## A batch of paper cards in one draw call: a MultiMesh of unit quads,
	## each turned to the camera about the vertical (like a Y-billboard
	## Sprite3D), sized by its instance scale, alpha cut, mipmapped, no shadow.
	## `foot`: the card stands on its instance origin (else centred on it).
	var key := [tex.resource_path, shaded]
	var mat: StandardMaterial3D = _card_mats.get(key)
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_card_mats[key] = mat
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
	var t := Time.get_ticks_msec() * 0.001
	for i in _clouds.size():
		_clouds[i].rotation = Vector3(sin(t * 0.35 + _phase[i]) * 0.012, 0, cos(t * 0.27 + _phase[i]) * 0.012)
