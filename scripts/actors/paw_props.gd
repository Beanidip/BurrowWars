class_name PawProps
## Little papercraft props for the first-person right paw, so what's in hand
## reads at a glance without the HUD: a cardboard mallet for Bonk, a folded
## paper cube in the block's colour, a coiled spring, a sizzling TNT stick, a
## mini ladder, a mouse trap, a cheese wedge, a chisel, a brush, and a folded
## gadget box for everything else. The Pump Gun and Tinker Wrench have their
## own two-handed models (ToolModels).
##
## Every prop is built with its grip at the origin and stands up along +Y,
## about 0.12-0.26 units tall (the view model's paws are 0.12 wide).
## Presentation only.

const KRAFT := Color(0.71, 0.55, 0.36)
const KRAFT_DARK := Color(0.52, 0.38, 0.23)
const CREAM := Color(0.96, 0.92, 0.82)
const INK := Color(0.16, 0.12, 0.1)
const STEEL := Color(0.72, 0.73, 0.78)
const TAPE := Color(0.93, 0.86, 0.6)

## Which prop each entry shows (anything not listed: a folded gadget box).
const KIND := {
	"bonk": "mallet",
	"dirt": "cube", "stone": "cube", "ice": "cube", "obsidian": "cube", "teamblock": "cube", "gate": "cube", "paint": "cube",
	"spring": "spring", "wallspring": "spring",
	"tnt": "tnt", "dynamite": "tnt", "impulse": "tnt",
	"ladder": "ladder",
	"trap": "trap", "sticky": "trap", "pitfall": "trap", "squeaker": "trap",
	"decoy": "cheese",
	"chisel": "chisel",
	"paintbrush": "brush",
}


static func kind_of(it: String) -> String:
	## "" for nothing in hand (and for the two-handed Menagerie tools).
	if it == "" or it == "pumpgun" or it == "wrench":
		return ""
	return String(KIND.get(it, "gadget"))


static func colour_of(it: String, team: int, paint: Color) -> Color:
	## The colour a cube or brush tip takes: the block's own, or the team's.
	match it:
		"dirt": return Blocks.DEFS[Blocks.DIRT][2]
		"stone": return Blocks.DEFS[Blocks.STONE][2]
		"ice": return Blocks.DEFS[Blocks.ICE][2]
		"obsidian": return Blocks.DEFS[Blocks.OBSIDIAN][2]
		"paint", "paintbrush": return paint
		"teamblock", "gate": return UiKit.team_ink(team)
		"impulse": return Color(0.3, 0.55, 0.95)
		"dynamite": return Color(0.85, 0.25, 0.18)
		"tnt": return Color(0.78, 0.18, 0.14)
		"sticky": return Color(0.95, 0.85, 0.3)
		"pitfall": return KRAFT_DARK
		"squeaker": return Color(0.95, 0.6, 0.7)
	return UiKit.team_ink(team)


static func make(it: String, team: int, paint: Color) -> Node3D:
	## A new prop for entry `it`, or null when nothing is shown for it.
	var kind := kind_of(it)
	if kind == "":
		return null
	var root := Node3D.new()
	root.name = "Prop_" + it
	var c := colour_of(it, team, paint)
	match kind:
		"mallet": _mallet(root)
		"cube": _cube(root, c, it == "gate")
		"spring": _spring(root, it == "wallspring")
		"tnt": _tnt(root, c)
		"ladder": _ladder(root)
		"trap": _trap(root, c)
		"cheese": _cheese(root)
		"chisel": _chisel(root)
		"brush": _brush(root, c)
		_: _gadget(root, c)
	return root


static func spark(prop: Node3D) -> Node3D:
	## The TNT stick's sizzling fuse tip (null for other props).
	return prop.find_child("Spark", true, false) as Node3D if prop != null else null


static func _mallet(r: Node3D) -> void:
	# a rolled cardboard handle, a kraft box head with a paper-tape band
	ToolModels.cyl(r, 0.018, 0.2, Vector3(0, 0.1, 0), KRAFT)
	ToolModels.box(r, Vector3(0.13, 0.075, 0.075), Vector3(0, 0.22, 0), KRAFT_DARK)
	ToolModels.box(r, Vector3(0.03, 0.08, 0.08), Vector3(0, 0.22, 0), TAPE)
	ToolModels.box(r, Vector3(0.005, 0.077, 0.077), Vector3(0.066, 0.22, 0), INK)   # (a crisp cut end)


static func _cube(r: Node3D, c: Color, gate: bool) -> void:
	# a folded paper cube, its creases inked and a glue tab sticking out
	var s := 0.11
	ToolModels.box(r, Vector3(s, s, s), Vector3(0, s * 0.5 + 0.01, 0), c)
	for e in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		ToolModels.box(r, Vector3(0.006, s + 0.002, 0.006), Vector3(e.x * s * 0.5, s * 0.5 + 0.01, e.z * s * 0.5), c.darkened(0.35))
	ToolModels.box(r, Vector3(0.05, 0.004, 0.025), Vector3(0, s + 0.012, -s * 0.5 - 0.01), c.lightened(0.25), Vector3(-0.5, 0, 0))
	if gate:
		for k in 3:   # (bars: it's a gate)
			ToolModels.box(r, Vector3(0.012, s * 0.8, 0.004), Vector3(-0.035 + k * 0.035, s * 0.5 + 0.01, -s * 0.5 - 0.003), INK)


static func _spring(r: Node3D, wall: bool) -> void:
	# a coil of paper-wrapped wire on a little cardboard foot
	ToolModels.box(r, Vector3(0.09, 0.015, 0.09), Vector3(0, 0.008, 0), KRAFT_DARK)
	var steel := STEEL if not wall else Color(0.95, 0.75, 0.3)
	for i in 5:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.026
		t.outer_radius = 0.036
		t.rings = 12
		t.ring_segments = 6
		ring.mesh = t
		ring.material_override = PaperKit.mat(steel, PaperKit.AUTO, false, 4.0)
		ring.position = Vector3(0, 0.03 + i * 0.026, 0)
		ring.rotation = Vector3(0.18 if i % 2 == 0 else -0.18, 0, 0)   # (tilted: it reads as a coil)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.name = "Coil%d" % i
		r.add_child(ring)
	ToolModels.box(r, Vector3(0.08, 0.012, 0.08), Vector3(0, 0.16, 0), Color(0.85, 0.25, 0.2))   # the pad on top


static func _tnt(r: Node3D, c: Color) -> void:
	# a paper-wrapped stick with a cream label, a fuse and a fizzing spark
	ToolModels.cyl(r, 0.03, 0.18, Vector3(0, 0.09, 0), c)
	ToolModels.cyl(r, 0.031, 0.05, Vector3(0, 0.1, 0), CREAM)
	ToolModels.cyl(r, 0.005, 0.05, Vector3(0, 0.2, 0), INK)
	var spark := ToolModels.box(r, Vector3(0.022, 0.022, 0.022), Vector3(0, 0.23, 0), Color(1.0, 0.85, 0.3), Vector3(0.7, 0.7, 0))
	spark.material_override = ToolModels.mat(Color(1.0, 0.85, 0.3))   # (unshaded: it glows)
	spark.name = "Spark"


static func _ladder(r: Node3D) -> void:
	for x in [-0.035, 0.035]:
		ToolModels.box(r, Vector3(0.012, 0.22, 0.012), Vector3(x, 0.11, 0), KRAFT)
	for k in 4:
		ToolModels.box(r, Vector3(0.07, 0.01, 0.01), Vector3(0, 0.035 + k * 0.05, 0), KRAFT_DARK)


static func _trap(r: Node3D, c: Color) -> void:
	# a cardboard board with a wire snap bar and a coloured trigger
	ToolModels.box(r, Vector3(0.11, 0.015, 0.07), Vector3(0, 0.01, 0), KRAFT)
	ToolModels.box(r, Vector3(0.1, 0.008, 0.008), Vector3(0, 0.03, 0.025), STEEL, Vector3(0.6, 0, 0))
	ToolModels.box(r, Vector3(0.03, 0.008, 0.03), Vector3(0, 0.022, -0.01), c)


static func _cheese(r: Node3D) -> void:
	var w := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(0.12, 0.09, 0.09)
	p.left_to_right = 0.0
	w.mesh = p
	w.material_override = PaperKit.mat(Color(1.0, 0.82, 0.25), PaperKit.AUTO, false, 4.0)
	w.position = Vector3(0, 0.05, 0)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(w)
	for h in [Vector3(-0.02, 0.04, 0.046), Vector3(0.015, 0.02, 0.046)]:
		ToolModels.cyl(r, 0.01, 0.004, h, Color(0.85, 0.62, 0.15), Vector3(PI / 2, 0, 0))   # holes


static func _chisel(r: Node3D) -> void:
	ToolModels.cyl(r, 0.016, 0.1, Vector3(0, 0.05, 0), Color(0.78, 0.22, 0.16))
	ToolModels.box(r, Vector3(0.022, 0.1, 0.01), Vector3(0, 0.15, 0), STEEL)
	ToolModels.box(r, Vector3(0.03, 0.012, 0.004), Vector3(0, 0.205, 0), Color(0.9, 0.9, 0.95))


static func _brush(r: Node3D, c: Color) -> void:
	ToolModels.cyl(r, 0.012, 0.16, Vector3(0, 0.08, 0), Color(0.85, 0.7, 0.4))
	ToolModels.cyl(r, 0.015, 0.03, Vector3(0, 0.17, 0), STEEL)
	ToolModels.box(r, Vector3(0.026, 0.05, 0.016), Vector3(0, 0.21, 0), c)


static func _gadget(r: Node3D, c: Color) -> void:
	# a folded kraft box with a coloured stripe and a little gear stamp
	ToolModels.box(r, Vector3(0.1, 0.08, 0.08), Vector3(0, 0.05, 0), KRAFT)
	ToolModels.box(r, Vector3(0.102, 0.02, 0.082), Vector3(0, 0.05, 0), c)
	ToolModels.cyl(r, 0.018, 0.004, Vector3(0, 0.07, -0.041), INK, Vector3(PI / 2, 0, 0))
