class_name PaperKit
## Craft-table materials for models built in code (boxes, cylinders, spheres,
## vertex-coloured meshes): the Menagerie's machines and sentries, the tools,
## siege machines, gadgets and pickups. One shader (paper_card.gdshader),
## cached per colour and material. See docs/papercraft/STYLE_GUIDE.md.

const AUTO := -1    # foil for light greys (steel, tin), card for everything else
const CARD := 0
const KRAFT := 1
const FOIL := 2
const PAINT := 3

static var _solid: Shader
static var _clear: Shader
static var _cache: Dictionary = {}


static func _shader(clear: bool) -> Shader:
	if _solid == null:
		var code: String = (load("res://assets/shaders/paper_card.gdshader") as Shader).code
		_solid = Shader.new()
		_solid.code = code
		_clear = Shader.new()
		# (cellophane and glass: the same paper, see-through)
		_clear.code = code.replace("render_mode cull_back,", "#define CLEAR\nrender_mode blend_mix, depth_draw_opaque, cull_disabled,")
	return _clear if clear else _solid


static func mat(c: Color, kind := AUTO, rim := true, grain := 1.0) -> ShaderMaterial:
	## c: the paper's colour (alpha < 1: see-through). rim: BoxMesh cut edges
	## (leave off for cylinders, spheres and built meshes).
	var key := "%s|%d|%d|%.2f" % [c.to_html(), kind, int(rim), grain]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader(c.a < 0.999)
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("rim", 1.0 if rim else 0.0)
		m.set_shader_parameter("grain", grain)
		_cache[key] = m
	return _cache[key]


static func vertex_mat(kind := AUTO, grain := 1.0) -> ShaderMaterial:
	## For meshes whose colours are in their vertices (ChunkMesher._box parts).
	return mat(Color.WHITE, kind, false, grain)
