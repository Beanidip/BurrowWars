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

static var _shaders: Dictionary = {}   # look -> [solid, clear]
static var _cache: Dictionary = {}
static var look := "paper"             # "paper" (paper_card), "lite" (card_lite, the baked atlas) or "smooth" (card_smooth)
const SHADER_PATHS := {"paper": "res://assets/shaders/paper_card.gdshader",
	"lite": "res://assets/shaders/card_lite.gdshader", "smooth": "res://assets/shaders/card_smooth.gdshader",
	"photo": "res://assets/shaders/card_photo.gdshader"}


static func _shader(clear: bool) -> Shader:
	if not _shaders.has(look):
		var path: String = SHADER_PATHS.get(look, SHADER_PATHS["smooth"])
		var code: String = (load(path) as Shader).code
		var solid := Shader.new()
		solid.code = code
		var clear_s := Shader.new()
		# (cellophane and glass: the same material, see-through)
		clear_s.code = code.replace("render_mode cull_back,", "#define CLEAR\nrender_mode blend_mix, depth_draw_opaque, cull_disabled,")
		_shaders[look] = [solid, clear_s]
	return _shaders[look][1] if clear else _shaders[look][0]


static func set_look(which: String) -> void:
	## Swap every material made so far to another look, live (the three
	## shaders take the same parameters; Lite also needs the atlas).
	if which == look and not _cache.is_empty():
		return
	look = which
	for key: String in _cache:
		_dress(_cache[key])


static func _dress(m: ShaderMaterial) -> void:
	m.shader = _shader((m.get_shader_parameter("tint") as Color).a < 0.999)
	if look == "lite":
		m.set_shader_parameter("atlas", PaperLite.atlas())
	elif look == "photo":
		PhotoTex.dress(m)


static func mat(c: Color, kind := AUTO, rim := true, grain := 1.0) -> ShaderMaterial:
	## c: the paper's colour (alpha < 1: see-through). rim: BoxMesh cut edges
	## (leave off for cylinders, spheres and built meshes).
	var key := "%s|%d|%d|%.2f" % [c.to_html(), kind, int(rim), grain]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("rim", 1.0 if rim else 0.0)
		m.set_shader_parameter("grain", grain)
		_dress(m)
		_cache[key] = m
	return _cache[key]


static func vertex_mat(kind := AUTO, grain := 1.0) -> ShaderMaterial:
	## For meshes whose colours are in their vertices (ChunkMesher._box parts).
	return mat(Color.WHITE, kind, false, grain)
