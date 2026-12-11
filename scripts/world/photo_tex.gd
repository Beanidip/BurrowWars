class_name PhotoTex
## The Photo look's PBR textures (docs/PHOTOREALISM.md): two Texture2DArrays
## cut from the strips tools/make_pbr_textures.py bakes.
##   a()  rgb = albedo multiplier / 2, a = height
##   b()  rg = tangent normal, b = roughness, a = ambient occlusion
## One layer per material; one tile spans 2 blocks.

enum {PLASTER, CARDBOARD, SOIL, STONE, METAL, WOOD, CHEESE, FELT, BRICK, COBBLE, MAT, CRYSTAL, MOSS, CAP, OBSIDIAN, CONCRETE}
const LAYERS := 16

static var _a: Texture2DArray
static var _b: Texture2DArray


static func _cut(path: String) -> Texture2DArray:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var n := img.get_width()
	var layers: Array[Image] = []
	for i in LAYERS:
		var l := img.get_region(Rect2i(0, i * n, n, n))
		l.generate_mipmaps()
		layers.append(l)
	var t := Texture2DArray.new()
	t.create_from_images(layers)
	return t


static func a() -> Texture2DArray:
	if _a == null:
		_a = _cut("res://assets/photo/pbr_a.png")
	return _a


static func b() -> Texture2DArray:
	if _b == null:
		_b = _cut("res://assets/photo/pbr_b.png")
	return _b


static func dress(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tex_a", a())
	m.set_shader_parameter("tex_b", b())
