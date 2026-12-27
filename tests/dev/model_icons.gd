extends Node
## Takes the icons of Beani's picoCAD models: a still picture of each textured
## model, 128x128 and see-through, saved over assets/icons/<id>.png. Run it
## again after changing a model (needs a display, or xvfb-run), then --import.

const SIZE := 128
const BIG := 512      # (taken big, then shrunk, so the edges are smooth)
const EDGE := 9       # the ink line round it, in big pixels: it has to stand out on kraft and yellow paper
const INK := Color8(34, 24, 20)
## icon id -> model, how it is turned, whose shield (-1: no team)
const ICONS := {
	"hammer": [PicoModels.MALLET, Vector3(0.25, 0.45, -0.6), -1],
	"cheese": [PicoModels.CHEESE, Vector3(0.42, 0.5, 0.0), -1],
	"decoy": [PicoModels.CHEESE, Vector3(0.42, 0.5, 0.0), -1],
	"whiteout": [PicoModels.WHITEOUT, Vector3(0.4, 0.0, 0.0), -1],
	"jam": [PicoModels.JAM, Vector3(0.4, 0.0, 0.0), -1],
	"shield": [PicoModels.SHIELD, Vector3(0.1, 0.4, 0.0), 0],
}
## The squeak that tells the decoy from a real cheese (big pixels: centre, size).
const SQUEAK := [[330, 95, 38], [400, 130, 38], [390, 50, 38], [460, 85, 38]]


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(BIG, BIG)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.72
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.38
	sun.rotation = Vector3(-0.7, 0.35, 0)
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 5)
	view.add_child(cam)
	for id: String in ICONS:
		var mi := PicoModels.node(ICONS[id][0], 1.0, true, ICONS[id][2])
		mi.basis = Basis.from_euler(ICONS[id][1])
		view.add_child(mi)
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var box := AABB(mi.basis * verts[0], Vector3.ZERO)
		for v in verts:
			box = box.expand(mi.basis * v)
		mi.position = Vector3(-box.get_center().x, -box.get_center().y, 0)
		cam.size = maxf(box.size.x, box.size.y) * BIG / (BIG - 2.0 * EDGE - 4.0)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		if id == "decoy":
			for s: Array in SQUEAK:
				img.fill_rect(Rect2i(int(s[0]) - int(s[2]) / 2, int(s[1]) - int(s[2]) / 2, int(s[2]), int(s[2])), Color8(130, 205, 90))
		img = _inked(img)
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path(Icons.DIR + id + ".png"))
		print("icon ", id)
		mi.free()
	get_tree().quit()


func _inked(img: Image) -> Image:
	## The picture over its own shape in ink, EDGE wider all round.
	var ink := Image.create(BIG, BIG, false, Image.FORMAT_RGBA8)
	ink.fill(INK)
	var out := Image.create(BIG, BIG, false, Image.FORMAT_RGBA8)
	for i in 24:
		var off := Vector2.from_angle(TAU * i / 24.0) * EDGE
		out.blit_rect_mask(ink, img, Rect2i(0, 0, BIG, BIG), Vector2i(off.round()))
	out.blend_rect(img, Rect2i(0, 0, BIG, BIG), Vector2i.ZERO)
	return out
