class_name PaperBackdrop
extends Node3D
## The papercraft set's backdrop (experimental branch), presentation only:
## rings of painted card flats standing in the sea round the island - low
## rolling hills close in, a forest of folded-card trees on hills behind, and
## snow-capped paper mountains far back. Each ring is real geometry at its own
## distance, so the layers slide past each other as the camera moves, from
## any direction. No collision; out of reach of play.

const RINGS := [
	# radius, lowest skyline, height range, bumpiness, colour, shade, snow, stripes
	[104.0, 3.0, 9.0, 7.0, Color(0.56, 0.76, 0.36), Color(0.44, 0.64, 0.30), false, true],
	[136.0, 8.0, 16.0, 5.0, Color(0.38, 0.62, 0.36), Color(0.30, 0.50, 0.32), false, false],
	[178.0, 14.0, 42.0, 9.0, Color(0.36, 0.60, 0.66), Color(0.28, 0.48, 0.56), true, false],
]
const SEGMENTS := 360
const TREES := 140

var centre := Vector3(VoxelWorld.SX * 0.5, MapGenerator.GROUND - 3.4, VoxelWorld.SZ * 0.5)


func _ready() -> void:
	var shader: Shader = load("res://assets/shaders/paper_flat.gdshader")
	for i in RINGS.size():
		var r: Array = RINGS[i]
		var mi := MeshInstance3D.new()
		mi.mesh = _ring(float(r[0]), float(r[1]), float(r[2]), float(r[3]), i, i == 2)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("paper_color", r[4])
		mat.set_shader_parameter("shade_color", r[5])
		mat.set_shader_parameter("snow", 1.0 if r[6] else 0.0)
		mat.set_shader_parameter("stripes", 1.0 if r[7] else 0.0)
		mat.set_shader_parameter("haze", [0.08, 0.2, 0.36][i])
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = centre
		add_child(mi)
	_forest(136.0 - 2.0, 1)


func skyline(t: float, lo: float, span: float, bumps: float, seed: int, peaky: bool) -> float:
	## The top edge of a ring at angle t: rolling sines, or triangular peaks for mountains.
	var s := float(seed) * 1.7
	if peaky:
		var h := 0.0
		for k in 7:
			var c := TAU * (float(k) + 0.5 * sin(s + k)) / 7.0
			var d := absf(wrapf(t - c, -PI, PI))
			var w := 0.32 + 0.12 * sin(s * 3.0 + k)
			var ph := (0.55 + 0.45 * absf(sin(s + k * 2.3))) * (1.0 - d / w)
			h = maxf(h, ph)
			var c2 := c + 0.45
			var d2 := absf(wrapf(t - c2, -PI, PI))
			h = maxf(h, 0.6 * (0.6 + 0.4 * absf(cos(s + k))) * (1.0 - d2 / (w * 0.8)))
		return lo + span * clampf(h, 0.0, 1.0)
	var v := 0.5 + 0.3 * sin(t * bumps + s) + 0.15 * sin(t * bumps * 2.0 + s * 2.1) + 0.05 * sin(t * bumps * 5.0 + s)
	return lo + span * v


func _ring(radius: float, lo: float, span: float, bumps: float, seed: int, peaky: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var tops := PackedFloat32Array()
	for i in SEGMENTS + 1:
		tops.append(skyline(TAU * float(i) / SEGMENTS, lo, span, bumps, seed, peaky))
	for i in SEGMENTS:
		var t0 := TAU * float(i) / SEGMENTS
		var t1 := TAU * float(i + 1) / SEGMENTS
		var p0 := Vector3(cos(t0), 0, sin(t0)) * radius
		var p1 := Vector3(cos(t1), 0, sin(t1)) * radius
		var h0 := tops[i]
		var h1 := tops[i + 1]
		var peak := maxf(h0, h1)
		for k in range(maxi(0, i - 6), mini(SEGMENTS, i + 6)):
			peak = maxf(peak, tops[k])
		var a := p0 + Vector3(0, -2, 0)
		var b := p1 + Vector3(0, -2, 0)
		var c := p1 + Vector3(0, h1, 0)
		var d := p0 + Vector3(0, h0, 0)
		var x0 := t0 * radius
		var x1 := t1 * radius
		verts.append_array([a, b, c, a, c, d])
		uv.append_array([Vector2(x0, -2), Vector2(x1, -2), Vector2(x1, h1), Vector2(x0, -2), Vector2(x1, h1), Vector2(x0, h0)])
		uv2.append_array([Vector2(h0, peak), Vector2(h1, peak), Vector2(h1, peak), Vector2(h0, peak), Vector2(h1, peak), Vector2(h0, peak)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _forest(radius: float, ring: int) -> void:
	## Folded-card trees standing along the forest hills, their feet hidden behind the hill.
	var r: Array = RINGS[ring]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var textures: Array[Texture2D] = []
	for i in 4:
		textures.append(load("res://assets/props/tree_%d.png" % i))
	var spots: Array = [[], [], [], []]
	for i in TREES:
		var t := rng.randf() * TAU
		var hill := skyline(t, float(r[1]), float(r[2]), float(r[3]), ring, false)
		var tex := rng.randi_range(0, 3)
		var ps := rng.randf_range(0.032, 0.05)
		var pos := centre + Vector3(cos(t), 0, sin(t)) * (radius - rng.randf_range(0.0, 3.0)) + Vector3(0, hill + 128.0 * ps * 0.55, 0)
		(spots[tex] as Array).append(Transform3D(Basis.from_scale(Vector3.ONE * 256.0 * ps), pos))   # (256 px cards)
	for k in 4:
		var list: Array = spots[k]
		if list.is_empty():
			continue
		var mmi := PaperProps.card_batch(textures[k], false, false, list.size())   # one draw call per tree card
		for i in list.size():
			mmi.multimesh.set_instance_transform(i, list[i])
		add_child(mmi)
