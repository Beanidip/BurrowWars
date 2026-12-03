extends Node
## Renders the placeholder for every block art slot in art/blocks/ (the
## blocks have no picture files: the terrain shader draws them, so this shows
## what each face looks like now, as the example to replace).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --path . res://tests/dev/export_art_slots.tscn
## Each slot is one block face, square, seen straight on, under flat light.

const SIZE := 512
const OUT := "res://art/blocks"
# name, block id, face: side | top | cut (a dug side) | cut_top (a dug floor) | edge (a side with open air above)
var SLOTS := [
	["dirt_top", Blocks.DIRT, "top"], ["dirt_side", Blocks.DIRT, "side"], ["dirt_edge", Blocks.DIRT, "edge"],
	["dirt_cut", Blocks.DIRT, "cut"], ["dirt_cut_top", Blocks.DIRT, "cut_top"],
	["grass_top", Blocks.GRASS, "top"], ["grass_side", Blocks.GRASS, "side"], ["grass_edge", Blocks.GRASS, "edge"],
	["stone_top", Blocks.STONE, "top"], ["stone_side", Blocks.STONE, "side"], ["stone_cut", Blocks.STONE, "cut"],
	["bedrock_side", Blocks.BEDROCK, "side"], ["obsidian_side", Blocks.OBSIDIAN, "side"], ["ice_side", Blocks.ICE, "side"],
	["scrap_side", Blocks.SCRAP, "side"], ["cheese_side", Blocks.CHEESE, "side"],
	["wood_side", Blocks.WOOD, "side"], ["wood_top", Blocks.WOOD, "top"], ["leaves_side", Blocks.LEAVES, "side"],
	["mushroom_cap_side", Blocks.SHROOM_CAP, "side"], ["mushroom_stem_side", Blocks.SHROOM_STEM, "side"],
	["brick_side", Blocks.BRICK, "side"], ["glow_crystal_side", Blocks.GLOW, "side"],
	["tnt_side", Blocks.TNT, "side"], ["tnt_top", Blocks.TNT, "top"],
	["team_paint_side", Blocks.TEAM_BLUE, "side"], ["team_base_side", Blocks.BASE_BLUE, "side"],
	["setup_wall_side", Blocks.SETUP_WALL, "side"], ["paint_paper_side", Blocks.PAINT_0, "side"],
	["lava_top", Blocks.LAVA, "top"], ["lava_side", Blocks.LAVA, "side"], ["water_top", Blocks.WATER, "top"],
	["glass_wrap_side", Blocks.PAINT_0 + Blocks.PALETTE_SOLID, "side"], ["team_gate_side", Blocks.GATE_BLUE, "side"],
]

var vp: SubViewport
var cam: Camera3D
var w: VoxelWorld
var mi: MeshInstance3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	vp.add_child(env)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.near = 0.05
	cam.far = 20.0
	vp.add_child(cam)
	w = VoxelWorld.new()
	vp.add_child(w)
	mi = MeshInstance3D.new()
	vp.add_child(mi)
	_run.call_deferred()


func _run() -> void:
	for slot: Array in SLOTS:
		await _shot(String(slot[0]), int(slot[1]), String(slot[2]))
	print("exported %d block slots" % SLOTS.size())
	get_tree().quit()


func _shot(slot_name: String, id: int, face: String) -> void:
	w.data.fill(0)
	for x in range(7, 10):
		for y in range(7, 10):
			for z in range(7, 10):
				w.set_raw(x, y, z, id)
	var extra: Array[Vector3i] = []
	if face == "cut":
		for x in range(7, 10):
			for y in range(7, 10):
				extra.append(Vector3i(x, y, 10))
	elif face == "cut_top":
		for x in range(7, 10):
			for z in range(7, 10):
				extra.append(Vector3i(x, 10, z))
	for c in extra:
		w.set_raw(c.x, c.y, c.z, id)
	w.build_vox_textures()               # "as made" includes the extra layer...
	for c in extra:                        # ...which is then dug away
		w.set_raw(c.x, c.y, c.z, Blocks.AIR)
	for y in VoxelWorld.SY:
		w._vox_layers[y] = w._vox_layer(y)
	for y in w._vox_layers.size():
		w._vox_now.update_layer(w._vox_layers[y], y)
	mi.mesh = ChunkMesher.build(w, Vector3i.ZERO, w._mat_opaque, w._mat_trans)
	var light := DirectionalLight3D.new()
	light.light_energy = 0.55
	if face == "top" or face == "cut_top":
		cam.position = Vector3(8.5, 14, 8.5)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		light.rotation_degrees = Vector3(-70, 20, 0)
	else:
		var y := 9.5 if face == "edge" else 8.5
		cam.position = Vector3(8.5, y, 14)
		cam.rotation_degrees = Vector3.ZERO
		light.rotation_degrees = Vector3(-25, 15, 0)
	vp.add_child(light)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [OUT, slot_name])
	light.queue_free()
