class_name BlobShadows
extends MultiMeshInstance3D
## Potato's stand-in for sun shadows: a soft dark paper disc on the ground
## under every rat and machine, all drawn by one MultiMesh (one draw call).
## The disc shrinks and fades as its owner rises off the ground, so a jump
## still reads. Only on while the Graphics level asks for "blobs"; it costs
## nothing otherwise. Presentation only.

const CAP := 160           # rats + machines drawn at once
const SIZE := 0.95         # disc diameter for a rat, in blocks (machines scale by their width)
const DROP := 8            # how far below its feet a shadow looks for the ground
const LIFT := 0.03         # just above the floor, clear of z-fighting

var m: Match
var on := false
var _actors: Array = []
var placed := PackedVector3Array()   # where this frame's shadows went (tests; the headless renderer keeps no transforms)


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	mm.mesh = quad
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = disc_texture()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = mat
	apply()


func apply() -> void:
	## The Graphics setting, live.
	on = bool(Graphics.profile().get("blobs", false))
	visible = on
	if not on:
		multimesh.visible_instance_count = 0


static func disc_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.12, 0.1, 0.16, 0.55))
	grad.set_color(1, Color(0.12, 0.1, 0.16, 0.0))
	grad.add_point(0.6, Color(0.12, 0.1, 0.16, 0.4))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	return tex


func ground_below(p: Vector3) -> float:
	## The top of the first solid block at or under `p` (within DROP), or NAN.
	var x := floori(p.x)
	var z := floori(p.z)
	var y := floori(p.y + 0.05)
	for i in DROP:
		var id := m.world.get_block(x, y - i, z)
		if Blocks.SOLID[id] != 0:
			return float(y - i + 1)
	return NAN


func _process(_delta: float) -> void:
	if not on or m == null or m.world == null:
		return
	var n := 0
	placed.clear()
	_actors.clear()   # (one list kept between frames: nothing new to throw away 60 times a second)
	_actors.append_array(m.rats)
	if m.menagerie != null and m.menagerie.live():
		_actors.append_array(m.menagerie.autos)
	for r: Rat in _actors:
		if n >= CAP:
			break
		if not is_instance_valid(r) or not r.visible:
			continue
		var at := r.draw_pos()
		var g := ground_below(at)
		if is_nan(g):
			continue
		var height := at.y - g
		var k := clampf(1.0 - height / 4.0, 0.0, 1.0)   # (fades out by 4 blocks up)
		if k <= 0.02:
			continue
		var w := SIZE
		if r is Automaton:
			w = maxf(SIZE, (r as Automaton).body_r * 2.6)
		var s := w * (0.6 + 0.4 * k)
		multimesh.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(s, 1.0, s)), Vector3(at.x, g + LIFT, at.z)))
		multimesh.set_instance_color(n, Color(1, 1, 1, k))
		placed.append(Vector3(at.x, g + LIFT, at.z))
		n += 1
	multimesh.visible_instance_count = n
