class_name ToolModels
## Box-built models of the colony's tools (Mechanical Menagerie), shared by
## the first-person view model and the third-person held tool: the Pump Gun
## (red barrel, glass tank, wooden grip, a pump handle that slides) and the
## Tinker Wrench (red-taped handle, steel jaw). Placeholder art, like the
## icons they match (tools/make_mm_icons.py).

static var _mats: Dictionary = {}


static func mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


static func box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = PaperKit.mat(c, PaperKit.AUTO, true, 4.0)
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = PaperKit.mat(c, PaperKit.AUTO, false, 4.0)
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func pump_gun(scale := 1.0) -> Node3D:
	## Points down -Z. Children: "Pump" (the sliding handle), "Tank".
	var root := Node3D.new()
	var s := Node3D.new()
	s.scale = Vector3.ONE * scale
	root.add_child(s)
	var red := Color(0.78, 0.22, 0.16)
	var steel := Color(0.72, 0.73, 0.78)
	var wood := Color(0.55, 0.36, 0.2)
	box(s, Vector3(0.1, 0.1, 0.42), Vector3(0, 0.02, -0.06), red)                      # body
	cyl(s, 0.035, 0.22, Vector3(0, 0.03, -0.37), steel, Vector3(PI / 2, 0, 0))       # barrel
	cyl(s, 0.05, 0.05, Vector3(0, 0.03, -0.49), Color(0.3, 0.3, 0.34), Vector3(PI / 2, 0, 0))   # nozzle
	var tank := cyl(s, 0.045, 0.16, Vector3(0, -0.06, -0.08), Color(0.4, 0.75, 1.0, 0.85), Vector3(PI / 2, 0, 0))
	tank.name = "Tank"
	box(s, Vector3(0.06, 0.14, 0.07), Vector3(0, -0.1, 0.1), wood, Vector3(-0.35, 0, 0))   # grip
	var pump := box(s, Vector3(0.08, 0.06, 0.12), Vector3(0, -0.04, -0.26), wood)      # pump handle
	pump.name = "Pump"
	return root


static func wrench(scale := 1.0) -> Node3D:
	## Handle along -Z from the grip; jaw at the far end.
	var root := Node3D.new()
	var s := Node3D.new()
	s.scale = Vector3.ONE * scale
	root.add_child(s)
	var steel := Color(0.74, 0.75, 0.8)
	box(s, Vector3(0.05, 0.05, 0.32), Vector3(0, 0, -0.16), Color(0.78, 0.22, 0.16))   # taped handle
	box(s, Vector3(0.045, 0.045, 0.14), Vector3(0, 0, -0.38), steel)
	box(s, Vector3(0.16, 0.05, 0.06), Vector3(0, 0, -0.47), steel)                      # jaw
	box(s, Vector3(0.04, 0.05, 0.08), Vector3(0.06, 0, -0.52), steel)
	box(s, Vector3(0.04, 0.05, 0.08), Vector3(-0.06, 0, -0.52), steel)
	return root
