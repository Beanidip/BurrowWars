class_name PaperMotes
extends MultiMeshInstance3D
## Paper motes: tiny flecks of cream paper, kraft and cardboard fibre that
## drift and tumble in the air round the camera, catching the sun, like the
## dust over a craft table. Presentation only, the player's own screen.
##
## One draw call and no work a frame: the instances' origins are only seeds,
## and paper_motes.gdshader drifts, wraps, tumbles and fades them round the
## camera. How many comes from the Graphics level (Graphics.motes(): Potato
## none); Reduced motion and the "motes" visual switch hide them.

const COLOURS := [Color(0.97, 0.94, 0.86), Color(0.86, 0.72, 0.52), Color(0.80, 0.60, 0.40), Color(1.0, 0.95, 0.62)]
const SEED := 6151

static var _material: ShaderMaterial
static var _quad: QuadMesh


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/shaders/paper_motes.gdshader")
		_material.set_shader_parameter("step_fps", Config.VFX_STEP_FPS)
	return _material


static func build(count: int) -> MultiMesh:
	## `count` motes with seeded spots and colours (the same every match).
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _quad
	mm.instance_count = maxi(count, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf(), rng.randf(), rng.randf())))
		mm.set_instance_color(i, COLOURS[rng.randi_range(0, COLOURS.size() - 1)])
	return mm


static func wanted() -> int:
	## How many motes to draw now (0: hidden).
	if bool(Config.get_value("reduced_motion")) or not VisualSwitches.on("motes"):
		return 0
	return Graphics.motes()


func _init() -> void:
	name = "PaperMotes"
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1.0e5, -1.0e5, -1.0e5), Vector3(2.0e5, 2.0e5, 2.0e5))   # (they follow the camera: never culled)
	apply()


func apply() -> void:
	## Rebuild for the current Graphics level and settings.
	var n := wanted()
	visible = n > 0
	if multimesh == null or multimesh.instance_count != n:
		multimesh = build(n) if n > 0 else null


static func warm() -> Node3D:
	## One mote, for GameSession._warm_shaders.
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = build(1)
	mmi.material_override = material()
	return mmi
