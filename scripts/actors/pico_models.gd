class_name PicoModels
## Beani's picoCAD 2 models (assets/models/*.gltf, exported as they are: to
## change one, export it again over the old .gltf, .bin and .png). Each is
## turned to face the player, centred and scaled evenly to the height asked
## for, so the item it replaces keeps its size. Looks only: nothing here
## touches collision, pickup or throwing sizes.

const CHEESE := "Cheese Wedge"
const SHIELD := "Templar Shield"
## Which can is which: to swap the two, swap these two names.
const WHITEOUT := "Cola Can"
const JAM := "Green Cola Can"

const DIR := "res://assets/models/%s.gltf"
## model -> how it turns to stand up (+Y) with its front to the camera (+Z).
static var _turns := {
	CHEESE: Basis(Vector3.UP, PI),                                # the bitten end to the left, like the old wedge
	WHITEOUT: Basis(Vector3.UP, -PI * 0.5),                       # the start of the label in front
	JAM: Basis(Vector3.UP, -PI * 0.5 - 0.45),
	SHIELD: Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT),      # (made lying flat, its point along +X)
}
static var _meshes: Dictionary = {}   # "model|height" -> ArrayMesh
static var _mats: Dictionary = {}     # "model|lit|team ink" -> StandardMaterial3D


static func mesh(model: String, height: float) -> ArrayMesh:
	## The whole model as one mesh, `height` tall, its middle at the origin.
	## Shared: every node showing it at this height uses the same one.
	var key := "%s|%.4f" % [model, height]
	if _meshes.has(key):
		return _meshes[key]
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var scene: Node = (load(DIR % model) as PackedScene).instantiate()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			for i: int in a[Mesh.ARRAY_INDEX]:
				verts.append((_turns[model] as Basis) * (mi.transform * v[i]))
				uvs.append(uv[i])
	scene.free()
	var box := AABB(verts[0], Vector3.ZERO)
	for p in verts:
		box = box.expand(p)
	var k := height / box.size.y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, verts.size(), 3):
		var n := (verts[t + 2] - verts[t]).cross(verts[t + 1] - verts[t])   # (Godot winds its triangles clockwise)
		if n.length() < 0.0001:
			continue   # (picoCAD leaves some triangles with no area)
		st.set_normal(n.normalized())
		for i in 3:
			st.set_uv(uvs[t + i])
			st.add_vertex((verts[t + i] - box.get_center()) * k)
	_meshes[key] = st.commit()
	return _meshes[key]


static func material(model: String, lit := true, team := -1) -> StandardMaterial3D:
	## Its own picture, every pixel crisp. lit = false: the same brightness in
	## the dark (the cheese on a rat's head). team: the shield's coloured edge.
	var key := "%s|%s|%s" % [model, lit, UiKit.team_ink(team).to_html() if team >= 0 else ""]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = picture(model) if team < 0 else team_shield(UiKit.team_ink(team))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.texture_repeat = false
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if not lit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


static func picture(model: String) -> Texture2D:
	return load((DIR % model).replace(".gltf", ".png"))


## The shield's front on its picture (pixels), a border this wide, and the patch its sides are cut from.
const SHIELD_FACE: Array[Vector2] = [Vector2(80, 24), Vector2(84, 16), Vector2(92, 16), Vector2(96, 24), Vector2(92, 44), Vector2(84, 44)]
const SHIELD_BORDER := 2.6
const SHIELD_SIDES := Rect2i(64, 0, 16, 16)


static func team_shield(ink: Color) -> ImageTexture:
	## The shield's picture with its border and sides in the team's colour. The
	## cross and the studs stay as drawn: only the plain face colour is painted.
	var img := picture(SHIELD).get_image()
	img.convert(Image.FORMAT_RGBA8)
	var plain := img.get_pixel(88, 41)
	for y in range(16, 44):
		for x in range(80, 96):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := INF
			for i in SHIELD_FACE.size():
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, SHIELD_FACE[i], SHIELD_FACE[(i + 1) % SHIELD_FACE.size()])))
			if (d < SHIELD_BORDER or not Geometry2D.is_point_in_polygon(p, SHIELD_FACE)) and img.get_pixel(x, y).is_equal_approx(plain):
				img.set_pixel(x, y, ink)
	img.fill_rect(SHIELD_SIDES, ink.darkened(0.25))
	return ImageTexture.create_from_image(img)


static func node(model: String, height: float, lit := true, team := -1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(model, height)
	mi.material_override = material(model, lit, team)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func held(root: Node3D, model: String, height: float, foot := 0.0, team := -1) -> MeshInstance3D:
	## A paw prop: standing on the grip (PawProps), `foot` above it.
	var mi := node(model, height, true, team)
	mi.position.y = foot + height * 0.5
	root.add_child(mi)
	return mi
