class_name PaperProps
extends Node3D
## Papercraft set dressing (experimental branch), presentation only: paper
## cut-out clouds hung on strings over the diorama, swaying a little, like a
## stop-motion set's rigging; team banners with the cheese emblem on the base
## pillars; felt flowers and paper grass tufts on the grass (gone as soon as
## the block under them is dug). Nothing here has collision or touches gameplay.

var world: VoxelWorld
const FLOWERS := 260
var _decor: Dictionary = {}       # Vector3i (supporting block or the cell it stands in) -> [Sprite3D, ...]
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
		var card := Sprite3D.new()
		card.texture = load(("res://assets/props/flower_%d.png" % rng.randi_range(0, 3)) if kind < 0.45 else ("res://assets/props/tuft_%d.png" % rng.randi_range(0, 2)))
		card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		card.shaded = true
		card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.pixel_size = rng.randf_range(0.0036, 0.005)
		card.offset = Vector2(0, 64)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.position = Vector3(x + rng.randf_range(0.2, 0.8), y, zz + rng.randf_range(0.2, 0.8))
		card.set_meta("flower", true)
		card.visible = _flowers_on
		add_child(card)
		for c: Vector3i in [under, under + Vector3i.UP]:
			if not _decor.has(c):
				_decor[c] = []
			(_decor[c] as Array).append(card)
		placed += 1


func _on_block(cell: Vector3i, _old: int, _new: int) -> void:
	## Dug out from under, or built over: the paper flower goes.
	if not _decor.has(cell):
		return
	for card: Variant in _decor[cell]:      # (untyped: a card may already be freed by its other cell)
		if is_instance_valid(card):
			(card as Node).queue_free()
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
