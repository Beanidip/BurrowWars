class_name PhotoModels
extends RefCounted
## Photo level (docs/PHOTOREALISM.md): the sculpted models. They are made in
## headless Blender by tools/blender/make_photo_models.py and kept as GLB
## files in assets/photo/models; this hands out their meshes by name, and
## builds the stacked fur shells rat_fur.gdshader wants out of a sculpted
## skin. The vertex colour's red carries per-vertex data from the sculpt (fur
## length on the rat, crater depth on the Moon Cheese, holes on the wedge).

const DIR := "res://assets/photo/models/"

static var _meshes: Dictionary = {}    # "file/part" -> ArrayMesh
static var _loaded: Dictionary = {}    # file -> true once read
static var _furred: Dictionary = {}    # "file/part|shells" -> ArrayMesh (skin + hair surfaces)


static func mesh(file: String, part: String) -> ArrayMesh:
	## The mesh of one named part of a model file (null if it is missing).
	if not _loaded.has(file):
		_loaded[file] = true
		var path := DIR + file + ".glb"
		var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
		if scene != null:
			var root := scene.instantiate()
			for n: Node in root.find_children("*", "MeshInstance3D", true, false):
				_meshes[file + "/" + String(n.name)] = (n as MeshInstance3D).mesh
			root.free()
	return _meshes.get(file + "/" + part) as ArrayMesh


static func has(file: String, part: String) -> bool:
	return mesh(file, part) != null


static func part(file: String, name: String, mat: Material, shadow := true) -> MeshInstance3D:
	## A ready MeshInstance3D of one part (an empty one if the file is missing).
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(file, name)
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func fur_shells(file: String, name: String, shells: int) -> ArrayMesh:
	## A sculpted skin stacked `shells` times for rat_fur.gdshader: surface 0
	## is the skin itself, surface 1 the hair shells above it. UV2 = (how far
	## up the hair this copy sits, how long the fur is there: the sculpt's
	## vertex colour, red).
	var key := "%s/%s|%d" % [file, name, shells]
	if _furred.has(key):
		return _furred[key]
	var src := mesh(file, name)
	if src == null or src.get_surface_count() == 0:
		return null
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var col := PackedColorArray()
	if arr[Mesh.ARRAY_COLOR] != null:
		col = arr[Mesh.ARRAY_COLOR]
	var out := ArrayMesh.new()
	for part_i in 2:
		var from := 0 if part_i == 0 else 1
		var to := 1 if part_i == 0 else shells
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var uv2 := PackedVector2Array()
		var pi := PackedInt32Array()
		for s in range(from, to):
			var h := float(s) / float(maxi(shells - 1, 1))
			var first := pv.size()
			pv.append_array(v)
			pn.append_array(n)
			for i in v.size():
				uv2.append(Vector2(h, col[i].r if i < col.size() else 1.0))
			for i in idx:
				pi.append(first + i)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pv
		a[Mesh.ARRAY_NORMAL] = pn
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = pi
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_furred[key] = out
	return out
