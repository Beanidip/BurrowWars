class_name PhotoLook
## The Photo graphics level (docs/PHOTOREALISM.md): a physically lit,
## filmic look on the Forward+ renderer. GameSession.apply_graphics() calls
## apply(); everything the level changes is set (or put back) here:
##   - the environment: ACES tonemapping, SSAO, SSIL, SDFGI bounce light,
##     screen-space reflections, volumetric fog, glow on real emitters only
##   - the sun: 4 shadow splits, soft contact-hardening penumbras
##   - a far depth-of-field on the player's camera (the aim zone stays sharp)
##   - the surroundings: an out-of-focus room or a real sky in place of the
##     paper sky, and a desk / yard / street / water in place of the paper sea
##   - a mood per arena (MOODS / ARENA_MOOD): light, weather, and which PBR
##     layer each block material uses there

const SKY_SHADER := "res://assets/shaders/photo_sky.gdshader"
const FLOOR_SHADER := "res://assets/shaders/photo_floor.gdshader"

# paper material code (ChunkMesher.PAPER_*) -> PhotoTex layer
const BASE_LAYERS: Array[int] = [
	PhotoTex.PLASTER, PhotoTex.CARDBOARD, PhotoTex.MOSS, PhotoTex.STONE, PhotoTex.METAL, PhotoTex.OBSIDIAN,
	PhotoTex.WOOD, PhotoTex.CAP, PhotoTex.OBSIDIAN, PhotoTex.CHEESE, PhotoTex.OBSIDIAN, PhotoTex.FELT,
	PhotoTex.BRICK, PhotoTex.MOSS, PhotoTex.CAP, PhotoTex.PLASTER, PhotoTex.CRYSTAL, PhotoTex.PLASTER,
	PhotoTex.PLASTER, PhotoTex.CAP, PhotoTex.CONCRETE, PhotoTex.CARDBOARD, PhotoTex.CARDBOARD, PhotoTex.CARDBOARD,
	PhotoTex.CARDBOARD, 0, 0, 0, 0, 0, 0, 0]

# sun: colour, energy, pitch and yaw (degrees). sky: photo_sky parameters.
# fog: volumetric density, colour, anisotropy. floor: what the set stands on.
# layers: paper code -> layer changes for this mood.
const MOODS := {
	# golden afternoon through the blinds onto a craft desk
	"desk": {"sun": [Color(1.0, 0.84, 0.64), 3.0, -30.0, -38.0], "room": 1.0,
		"top": Color(0.2, 0.16, 0.13), "horizon": Color(0.74, 0.6, 0.46), "ground": Color(0.16, 0.1, 0.06),
		"sky_energy": 1.0, "ambient": 1.0, "fog": [0.0035, Color(1.0, 0.92, 0.8), 0.8], "exposure": 0.9,
		"floor": [Color(0.42, 0.26, 0.14), PhotoTex.WOOD, 0.03, 0.9], "wet": 0.0, "glow": 1.0,
		"layers": {17: PhotoTex.MAT}},
	# a dim cellar: one shaft of light, cold concrete
	"cellar": {"sun": [Color(1.0, 0.86, 0.7), 2.2, -42.0, -30.0], "room": 1.0,
		"top": Color(0.06, 0.06, 0.07), "horizon": Color(0.28, 0.27, 0.27), "ground": Color(0.07, 0.07, 0.07),
		"sky_energy": 0.55, "ambient": 0.7, "fog": [0.018, Color(0.8, 0.84, 0.9), 0.7], "exposure": 1.1,
		"floor": [Color(0.3, 0.3, 0.3), PhotoTex.CONCRETE, 0.05, 1.0], "wet": 0.25, "glow": 1.3,
		"layers": {1: PhotoTex.SOIL}},
	# open air on a clear day
	"day": {"sun": [Color(1.0, 0.93, 0.8), 3.0, -48.0, -35.0], "room": 0.0,
		"top": Color(0.12, 0.3, 0.7), "horizon": Color(0.6, 0.74, 0.9), "ground": Color(0.2, 0.18, 0.14),
		"clouds": 0.4, "sky_energy": 1.0, "ambient": 0.85, "fog": [0.006, Color(0.85, 0.92, 1.0), 0.6], "exposure": 1.0,
		"floor": [Color(0.3, 0.3, 0.3), PhotoTex.CAP, 0.05, 1.0, true], "wet": 0.0, "glow": 1.0,
		"layers": {1: PhotoTex.SOIL}},
	# the cheese moon: black sky, hard sun, pale dust
	"moon": {"sun": [Color(1.0, 0.97, 0.9), 3.6, -34.0, -35.0], "room": 0.0,
		"top": Color(0.0, 0.0, 0.01), "horizon": Color(0.01, 0.012, 0.03), "ground": Color(0.05, 0.045, 0.03),
		"clouds": 0.0, "sky_energy": 1.0, "ambient": 0.25, "fog": [0.0, Color.WHITE, 0.0], "exposure": 1.0,
		"floor": [Color(0.55, 0.45, 0.2), PhotoTex.CHEESE, 0.04, 1.0], "wet": 0.0, "glow": 1.2,
		"layers": {1: PhotoTex.CHEESE, 3: PhotoTex.CHEESE}},
	# electric twilight over the rat city
	"twilight": {"sun": [Color(1.0, 0.66, 0.46), 1.1, -16.0, -62.0], "room": 0.0,
		"top": Color(0.04, 0.07, 0.3), "horizon": Color(0.42, 0.3, 0.46), "ground": Color(0.04, 0.035, 0.05),
		"clouds": 0.55, "storm": 0.5, "cloud": Color(0.2, 0.25, 0.46), "sky_glow": [Color(1.0, 0.5, 0.25), 0.45],
		"sky_energy": 1.0, "ambient": 1.3, "gi": 1.6, "paint_glow": 1.2, "paint_warm": 1.0, "paint_top": PhotoTex.COBBLE, "lamp": Color(1.0, 0.62, 0.3),
		"windows": Color(2.4, 1.5, 0.6),
		"fog": [0.016, Color(0.6, 0.5, 0.8), 0.6], "exposure": 1.25,
		"floor": [Color(0.12, 0.12, 0.13), PhotoTex.COBBLE, 0.12, 1.0], "wet": 0.7, "glow": 1.8, "lightning": true,
		"layers": {3: PhotoTex.COBBLE, 1: PhotoTex.SOIL, 20: PhotoTex.BRICK}},
	# a rain-soaked neon night
	"neon": {"sun": [Color(0.5, 0.62, 1.0), 0.55, -58.0, -30.0], "room": 0.0,
		"top": Color(0.012, 0.016, 0.05), "horizon": Color(0.1, 0.05, 0.17), "ground": Color(0.02, 0.015, 0.03),
		"fill": Color(0.34, 0.26, 0.6), "street_glow": 0.55,
		"clouds": 0.8, "storm": 1.0, "cloud": Color(0.07, 0.06, 0.12), "sky_glow": [Color(0.9, 0.2, 0.5), 0.5],
		"sky_energy": 2.2, "ambient": 1.0, "fog": [0.024, Color(0.45, 0.4, 0.85), 0.7], "exposure": 1.9,
		"floor": [Color(0.05, 0.05, 0.06), PhotoTex.COBBLE, 0.12, 1.0], "wet": 1.0, "glow": 2.2, "rain": true,
		"gi": 2.5, "paint_glow": 2.4, "paint_top": PhotoTex.COBBLE, "windows": Color(1.6, 1.2, 0.7),
		"layers": {3: PhotoTex.COBBLE, 1: PhotoTex.COBBLE, 20: PhotoTex.BRICK, 0: PhotoTex.CONCRETE}},
}

const ARENA_MOOD := {"the_office_desk": "desk", "the_bedroom": "desk", "house": "desk", "kitchen": "desk",
	"cabin": "desk", "pinball": "desk", "basement": "cellar", "sewer": "cellar", "garden": "day",
	"mushroom": "day", "ocean": "day", "dumpster": "day", "": "day", "cheese_moon": "moon",
	"rat_metropolis": "twilight", "blade_rat_city": "neon"}

static var _saved: Dictionary = {}     # what the paper look had, to put back when Photo is switched off
static var _sky: ShaderMaterial
static var _floor: ShaderMaterial
static var mood_now: Dictionary = {}


static func available() -> bool:
	## Photo needs the Forward+ renderer (Vulkan / D3D12 / Metal).
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func on() -> bool:
	return Graphics.look() == "photo"


static func mood_of(arena: String) -> Dictionary:
	return MOODS[ARENA_MOOD.get(arena, "day")]


static func layers_for(mood: Dictionary) -> PackedInt32Array:
	var l := PackedInt32Array(BASE_LAYERS)
	var over: Dictionary = mood.get("layers", {})
	for code: int in over:
		l[code] = int(over[code])
	return l


static func apply(e: Environment, sun: DirectionalLight3D, cam: Camera3D, sea: MeshInstance3D, world: VoxelWorld, arena: String, tree: SceneTree) -> void:
	if e == null or sun == null:
		return
	if not on():
		_restore(e, sun, cam, sea, tree)
		return
	if _saved.is_empty() or _saved.get("env") != e:
		_saved = {"env": e, "sky": e.sky.sky_material, "amb_src": e.ambient_light_source, "amb_col": e.ambient_light_color,
			"sun_col": sun.light_color, "sun_e": sun.light_energy, "sun_rot": sun.rotation_degrees,
			"sea_mat": sea.material_override if sea != null else null, "fog_col": e.fog_light_color}
	var mood := mood_of(arena)
	mood_now = mood

	# the surroundings
	_sky = ShaderMaterial.new()
	_sky.shader = load(SKY_SHADER)
	_sky.set_shader_parameter("room", float(mood["room"]))
	_sky.set_shader_parameter("top_color", mood["top"])
	_sky.set_shader_parameter("horizon_color", mood["horizon"])
	_sky.set_shader_parameter("ground_color", mood["ground"])
	_sky.set_shader_parameter("clouds", float(mood.get("clouds", 0.0)))
	_sky.set_shader_parameter("storm", float(mood.get("storm", 0.0)))
	_sky.set_shader_parameter("cloud_color", mood.get("cloud", Color(1.0, 0.98, 0.95)))
	var sg: Array = mood.get("sky_glow", [Color.BLACK, 0.0])
	_sky.set_shader_parameter("glow_color", sg[0])
	_sky.set_shader_parameter("glow_amount", float(sg[1]))
	_sky.set_shader_parameter("energy", float(mood["sky_energy"]))
	e.sky.sky_material = _sky
	e.sky.process_mode = Sky.PROCESS_MODE_REALTIME if mood.has("lightning") else Sky.PROCESS_MODE_QUALITY
	e.sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	if mood.has("fill"):   # a night city: the glow of a thousand signs fills the shadows, not the black sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = mood["fill"]
	e.ambient_light_energy = float(mood["ambient"])
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# the film: tonemapping and exposure
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = float(mood["exposure"])
	e.tonemap_white = 6.0

	# contact shadows and bounce light
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.4
	e.ssao_power = 1.6
	e.ssao_light_affect = 0.15
	e.ssil_enabled = true
	e.ssil_radius = 4.0
	e.ssil_intensity = 1.2
	e.sdfgi_enabled = true
	e.sdfgi_use_occlusion = true
	e.sdfgi_cascades = 4
	e.sdfgi_min_cell_size = 0.5
	e.sdfgi_energy = float(mood.get("gi", 1.0))
	e.sdfgi_bounce_feedback = 0.5
	e.sdfgi_read_sky_light = true
	e.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT

	# reflections in puddles, glass and polished surfaces
	e.ssr_enabled = true
	e.ssr_max_steps = 56
	e.ssr_fade_in = 0.15
	e.ssr_fade_out = 2.0
	e.ssr_depth_tolerance = 0.3

	# air you can see: dust in the light shafts, mist, rain haze
	var fog: Array = mood["fog"]
	e.fog_enabled = false
	e.volumetric_fog_enabled = float(fog[0]) > 0.0
	e.volumetric_fog_density = float(fog[0])
	e.volumetric_fog_albedo = fog[1]
	e.volumetric_fog_anisotropy = float(fog[2])
	e.volumetric_fog_length = 110.0
	e.volumetric_fog_detail_spread = 2.0
	e.volumetric_fog_ambient_inject = 0.4
	e.volumetric_fog_sky_affect = 0.35
	e.volumetric_fog_gi_inject = 0.6

	# glow only where something really emits light
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 0.85
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.6
	e.glow_hdr_scale = 1.6
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.05

	# the key light
	var s: Array = mood["sun"]
	sun.light_color = s[0]
	sun.light_energy = float(s[1])
	sun.rotation_degrees = Vector3(float(s[2]), float(s[3]), 0.0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 1.1      # a real sun's soft edge: shadows harden where they touch
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.light_volumetric_fog_energy = 1.6
	RenderingServer.directional_shadow_atlas_set_size(4096, true)

	# the lens
	lens(cam)
	if tree != null:
		tree.root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		tree.root.use_taa = true
		tree.root.use_debanding = true

	# what the set stands on
	if sea != null:
		var f: Array = mood["floor"]
		_floor = ShaderMaterial.new()
		_floor.shader = load(FLOOR_SHADER)
		PhotoTex.dress(_floor)
		_floor.set_shader_parameter("color", f[0])
		_floor.set_shader_parameter("layer", int(f[1]))
		_floor.set_shader_parameter("scale", float(f[2]))
		_floor.set_shader_parameter("rough_mul", float(f[3]))
		_floor.set_shader_parameter("water", 1.0 if f.size() > 4 and bool(f[4]) else 0.0)
		_floor.set_shader_parameter("wet", float(mood["wet"]))
		sea.material_override = _floor

	# the blocks
	if world != null and world.terrain_material() != null:
		var mat := world.terrain_material()
		mat.set_shader_parameter("layer_of", layers_for(mood))
		mat.set_shader_parameter("wet", float(mood["wet"]))
		mat.set_shader_parameter("glow", float(mood["glow"]))
		mat.set_shader_parameter("paint_glow", float(mood.get("paint_glow", 0.0)))
		mat.set_shader_parameter("paint_top_layer", int(mood.get("paint_top", -1)))
		mat.set_shader_parameter("lamp_tint", mood.get("lamp", Color.WHITE))
		mat.set_shader_parameter("lamp_mix", 1.0 if mood.has("lamp") else 0.0)
		mat.set_shader_parameter("paint_warm", float(mood.get("paint_warm", 0.0)))
		mat.set_shader_parameter("street_glow", float(mood.get("street_glow", 0.0)))
		world.water_material().set_shader_parameter("window_glow", mood.get("windows", Color.BLACK))


static func lens(cam: Camera3D) -> void:
	## A 35 mm macro lens: the far background melts, the aim zone stays sharp.
	if cam == null or not on():
		return
	var l := CameraAttributesPractical.new()
	l.dof_blur_far_enabled = true
	l.dof_blur_far_distance = 48.0
	l.dof_blur_far_transition = 70.0
	l.dof_blur_amount = 0.05
	cam.attributes = l


static func _restore(e: Environment, sun: DirectionalLight3D, cam: Camera3D, sea: MeshInstance3D, tree: SceneTree) -> void:
	if _saved.is_empty() or _saved.get("env") != e:
		return
	e.sky.sky_material = _saved["sky"]
	e.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	e.ambient_light_source = _saved["amb_src"]
	e.ambient_light_color = _saved["amb_col"]
	e.fog_light_color = _saved["fog_col"]
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.sdfgi_enabled = false
	e.ssr_enabled = false
	e.volumetric_fog_enabled = false
	e.fog_enabled = true
	e.glow_enabled = false
	e.adjustment_enabled = false
	sun.light_color = _saved["sun_col"]
	sun.light_energy = _saved["sun_e"]
	sun.rotation_degrees = _saved["sun_rot"]
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 2.4
	if cam != null:
		cam.attributes = null
	if tree != null:
		tree.root.use_taa = false
		tree.root.use_debanding = false
	if sea != null:
		sea.material_override = _saved["sea_mat"]
	_saved = {}
	mood_now = {}
	Graphics.apply_sun(sun)


static func night(e: Environment, n: float) -> void:
	## Mechanical Menagerie's night (n 0 day .. 1 night): the room or sky dims with the sun.
	if on() and _sky != null and e != null and e.sky != null and e.sky.sky_material == _sky and not mood_now.is_empty():
		_sky.set_shader_parameter("energy", float(mood_now["sky_energy"]) * lerpf(1.0, 0.1, n))


static func flash(v: float) -> void:
	if _sky != null:
		_sky.set_shader_parameter("flash", v)
