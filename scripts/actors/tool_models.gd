class_name ToolModels
## Box-built models of the colony's tools (Mechanical Menagerie), shared by
## the first-person view model and the third-person held tool: the Pump Gun
## (a kraft tube squirt cannon with a straw barrel and a bottle tank, a pump
## handle that slides) and the Tinker Wrench (a taped popsicle stick with a
## tin jaw), in the craft materials of docs/STYLE_GUIDE.md.

static var _mats: Dictionary = {}


static func pump_of(holder: Node3D) -> Node3D:
	## The Pump Gun's sliding handle inside `holder` (whose first child is the
	## model pump_gun() built); null if it holds something else.
	if holder == null or holder.get_child_count() == 0:
		return null
	return holder.get_child(0).get_node_or_null("Pump") as Node3D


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
	## A craft-drawer squirt cannon (docs/STYLE_GUIDE.md): a kraft cardboard
	## tube body bound with twine and brass rings, a bendy-straw barrel with a
	## bottle-cap muzzle, a clear soda-bottle tank, a balsa grip and pump.
	var root := Node3D.new()
	var s := Node3D.new()
	s.scale = Vector3.ONE * scale
	root.add_child(s)
	var kraft := Color(0.71, 0.53, 0.33)
	var brass := Color(0.88, 0.68, 0.27)
	var twine := Color(0.8, 0.68, 0.46)
	var balsa := Color(0.86, 0.73, 0.5)
	var straw := Color(0.92, 0.3, 0.24)
	cyl(s, 0.055, 0.4, Vector3(0, 0.02, -0.06), kraft, Vector3(PI / 2, 0, 0))            # tube body
	for z: float in [-0.2, 0.08]:
		cyl(s, 0.06, 0.03, Vector3(0, 0.02, z), brass, Vector3(PI / 2, 0, 0))            # brass rings
	cyl(s, 0.058, 0.05, Vector3(0, 0.02, -0.06), twine, Vector3(PI / 2, 0, 0))          # twine binding
	cyl(s, 0.028, 0.22, Vector3(0, 0.03, -0.37), straw, Vector3(PI / 2, 0, 0))           # straw barrel
	cyl(s, 0.03, 0.02, Vector3(0, 0.03, -0.31), Color(0.97, 0.94, 0.86), Vector3(PI / 2, 0, 0))   # its white stripe
	cyl(s, 0.05, 0.04, Vector3(0, 0.03, -0.49), Color(0.82, 0.2, 0.18), Vector3(PI / 2, 0, 0))    # bottle-cap muzzle
	var tank := cyl(s, 0.045, 0.16, Vector3(0, -0.07, -0.08), Color(0.55, 0.82, 1.0, 0.8), Vector3(PI / 2, 0, 0))
	tank.name = "Tank"
	box(s, Vector3(0.06, 0.14, 0.07), Vector3(0, -0.1, 0.1), balsa, Vector3(-0.35, 0, 0))   # grip
	box(s, Vector3(0.065, 0.02, 0.075), Vector3(0, -0.04, 0.1), twine, Vector3(-0.35, 0, 0))   # grip wrap
	var pump := box(s, Vector3(0.08, 0.06, 0.12), Vector3(0, -0.04, -0.26), balsa)     # pump handle
	pump.name = "Pump"
	return root


static func wrench(scale := 1.0) -> Node3D:
	## Handle along -Z from the grip; jaw at the far end.
	## A popsicle-stick handle wrapped in masking tape, a brass fastener at the
	## neck and a tin-can jaw.
	var root := Node3D.new()
	var s := Node3D.new()
	s.scale = Vector3.ONE * scale
	root.add_child(s)
	var tin := Color(0.76, 0.77, 0.82)
	var balsa := Color(0.86, 0.73, 0.5)
	var tape := Color(0.94, 0.88, 0.68)
	box(s, Vector3(0.05, 0.03, 0.32), Vector3(0, 0, -0.16), balsa)                     # stick handle
	for z: float in [-0.06, -0.12, -0.18]:
		box(s, Vector3(0.056, 0.036, 0.04), Vector3(0, 0, z), tape)                    # tape wraps
	cyl(s, 0.03, 0.06, Vector3(0, 0, -0.32), Color(0.88, 0.68, 0.27), Vector3(0, 0, PI / 2))   # brass fastener
	box(s, Vector3(0.045, 0.04, 0.12), Vector3(0, 0, -0.39), tin)
	box(s, Vector3(0.16, 0.05, 0.06), Vector3(0, 0, -0.47), tin)                        # jaw
	box(s, Vector3(0.04, 0.05, 0.08), Vector3(0.06, 0, -0.52), tin)
	box(s, Vector3(0.04, 0.05, 0.08), Vector3(-0.06, 0, -0.52), tin)
	return root
