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

## Which prop each entry shows: every Tools, Blocks and Gizmos entry has one
## of its own (anything new and unlisted: a folded gadget box).
const KIND := {
	"bonk": "mallet",
	"dirt": "cube", "stone": "cube", "ice": "cube", "obsidian": "cube", "teamblock": "cube", "gate": "gate", "paint": "cube",
	"chisel": "chisel", "paintbrush": "brush", "pantograph": "pantograph",
	"ladder": "ladder", "spring": "spring", "wallspring": "wallspring",
	"highway": "highway", "conveyor": "conveyor", "teleporter": "teleporter",
	"impulse": "grenade", "dynamite": "tnt", "tnt": "tnt_crate",
	"trap": "trap", "sticky": "sticky", "pitfall": "pitfall", "squeaker": "squeaker",
	"decoy": "cheese", "windup": "windup", "stash": "stash",
	"cannon": "cannon", "crane": "crane", "dozer": "dozer",
	"scrap_sentry": "sentry", "glue_sentry": "glue_sentry", "stapler_sentry": "stapler",
	"paperweight": "paperweight", "whiteout": "whiteout", "zipline": "zipline",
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
		"whiteout": return Color(0.97, 0.97, 0.95)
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
		"cube": _cube(root, c, false)
		"gate": _cube(root, c, true)
		"spring": _spring(root, false)
		"wallspring": _wallspring(root)
		"tnt": _tnt(root, c)
		"tnt_crate": _tnt_crate(root)
		"grenade": _grenade(root, c)
		"ladder": _ladder(root)
		"trap": _trap(root, c)
		"sticky": _sticky(root, team)
		"pitfall": _pitfall(root, team)
		"squeaker": _squeaker(root)
		"cheese": _cheese(root)
		"windup": _windup(root)
		"chisel": _chisel(root)
		"brush": _brush(root, c)
		"pantograph": _pantograph(root)
		"highway": _highway(root)
		"conveyor": _conveyor(root)
		"teleporter": _teleporter(root, team)
		"stash": _stash(root, team)
		"cannon": _cannon(root)
		"crane": _crane(root)
		"dozer": _dozer(root)
		"sentry": _sentry(root, false)
		"glue_sentry": _sentry(root, true)
		"stapler": _stapler(root)
		"paperweight": _paperweight(root)
		"whiteout": _whiteout(root)
		"zipline": _zipline(root)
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


static func _zipline(r: Node3D) -> void:
	# a spool of twine with a red pushpin stuck in it and a clothespin clipped on
	ToolModels.cyl(r, 0.04, 0.07, Vector3(0, 0.05, 0), Color(0.86, 0.78, 0.60))
	ToolModels.cyl(r, 0.05, 0.008, Vector3(0, 0.087, 0), KRAFT)
	ToolModels.cyl(r, 0.05, 0.008, Vector3(0, 0.013, 0), KRAFT)
	ToolModels.cyl(r, 0.006, 0.05, Vector3(0.02, 0.11, 0), INK)
	ToolModels.box(r, Vector3(0.03, 0.02, 0.03), Vector3(0.02, 0.14, 0), Color(0.84, 0.26, 0.22))
	ToolModels.box(r, Vector3(0.016, 0.07, 0.022), Vector3(-0.045, 0.06, 0), Color(0.80, 0.62, 0.38))


static func _gadget(r: Node3D, c: Color) -> void:
	# a folded kraft box with a coloured stripe and a little gear stamp
	ToolModels.box(r, Vector3(0.1, 0.08, 0.08), Vector3(0, 0.05, 0), KRAFT)
	ToolModels.box(r, Vector3(0.102, 0.02, 0.082), Vector3(0, 0.05, 0), c)
	ToolModels.cyl(r, 0.018, 0.004, Vector3(0, 0.07, -0.041), INK, Vector3(PI / 2, 0, 0))


static func _sphere(r: Node3D, radius: float, pos: Vector3, c: Color, squash := 1.0, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * squash
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = ToolModels.mat(c) if glow else PaperKit.mat(c, PaperKit.AUTO, false, 4.0)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


static func _ring(r: Node3D, inner: float, outer: float, pos: Vector3, c: Color, rot := Vector3.ZERO, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 14
	t.ring_segments = 6
	mi.mesh = t
	mi.material_override = ToolModels.mat(c) if glow else PaperKit.mat(c, PaperKit.AUTO, false, 4.0)
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


static func _wallspring(r: Node3D) -> void:
	# a coil lying on its side, fixed to an upright board: it shoves sideways
	ToolModels.box(r, Vector3(0.015, 0.12, 0.1), Vector3(-0.07, 0.06, 0), KRAFT_DARK)
	for i in 4:
		_ring(r, 0.024, 0.033, Vector3(-0.05 + i * 0.024, 0.06, 0), Color(0.95, 0.75, 0.3), Vector3(0, 0, PI / 2 + (0.18 if i % 2 == 0 else -0.18)))
	ToolModels.box(r, Vector3(0.012, 0.075, 0.075), Vector3(0.05, 0.06, 0), Color(0.85, 0.25, 0.2))


static func _tnt_crate(r: Node3D) -> void:
	# the TNT block: a red paper crate with a cream band and a fuse
	ToolModels.box(r, Vector3(0.1, 0.1, 0.1), Vector3(0, 0.06, 0), Color(0.78, 0.18, 0.14))
	ToolModels.box(r, Vector3(0.102, 0.03, 0.102), Vector3(0, 0.06, 0), CREAM)
	ToolModels.box(r, Vector3(0.05, 0.008, 0.004), Vector3(0, 0.06, -0.052), INK)   # ("TNT")
	ToolModels.cyl(r, 0.005, 0.04, Vector3(0, 0.13, 0), INK)


static func _grenade(r: Node3D, c: Color) -> void:
	# the Impulse Grenade: a blue paper ball with a ring pull and a spark
	_sphere(r, 0.05, Vector3(0, 0.06, 0), c)
	_ring(r, 0.048, 0.054, Vector3(0, 0.06, 0), CREAM, Vector3(PI / 2, 0, 0))
	ToolModels.cyl(r, 0.012, 0.02, Vector3(0, 0.115, 0), STEEL)
	_ring(r, 0.01, 0.016, Vector3(0.018, 0.13, 0), STEEL, Vector3(0, 0, PI / 2))
	var spark := ToolModels.box(r, Vector3(0.018, 0.018, 0.018), Vector3(0, 0.14, 0), Color(0.6, 0.9, 1.0), Vector3(0.7, 0.7, 0))
	spark.material_override = ToolModels.mat(Color(0.6, 0.9, 1.0))
	spark.name = "Spark"


static func _sticky(r: Node3D, team: int) -> void:
	# a board with a shiny blob of glue on it
	ToolModels.box(r, Vector3(0.11, 0.012, 0.09), Vector3(0, 0.006, 0), UiKit.team_ink(team))
	_sphere(r, 0.045, Vector3(0, 0.022, 0), Color(0.98, 0.86, 0.3), 0.35)
	_sphere(r, 0.015, Vector3(0.02, 0.035, -0.01), Color(1.0, 0.97, 0.8), 0.6)


static func _pitfall(r: Node3D, team: int) -> void:
	# a trapdoor: a kraft lid with a hinge over a dark hole
	ToolModels.box(r, Vector3(0.11, 0.01, 0.11), Vector3(0, 0.005, 0), INK)
	ToolModels.box(r, Vector3(0.09, 0.008, 0.09), Vector3(0.006, 0.03, 0), KRAFT, Vector3(0, 0, 0.45))
	ToolModels.box(r, Vector3(0.012, 0.012, 0.09), Vector3(-0.046, 0.012, 0), UiKit.team_ink(team))


static func _squeaker(r: Node3D) -> void:
	# a rubber squeaky pad with a bump to step on
	ToolModels.box(r, Vector3(0.1, 0.015, 0.1), Vector3(0, 0.008, 0), Color(0.95, 0.6, 0.7))
	_sphere(r, 0.035, Vector3(0, 0.02, 0), Color(0.98, 0.72, 0.8), 0.6)


static func _windup(r: Node3D) -> void:
	# a toy rat on wheels with a wind-up key in its side
	ToolModels.box(r, Vector3(0.06, 0.05, 0.1), Vector3(0, 0.04, 0), Color(0.62, 0.6, 0.62))
	_sphere(r, 0.025, Vector3(0, 0.05, -0.06), Color(0.62, 0.6, 0.62))
	_sphere(r, 0.008, Vector3(0, 0.05, -0.085), Color(0.95, 0.55, 0.65))   # (nose)
	for x in [-0.032, 0.032]:
		ToolModels.cyl(r, 0.012, 0.008, Vector3(x, 0.012, 0.03), INK, Vector3(0, 0, PI / 2))
		ToolModels.cyl(r, 0.012, 0.008, Vector3(x, 0.012, -0.03), INK, Vector3(0, 0, PI / 2))
	ToolModels.cyl(r, 0.004, 0.03, Vector3(0.042, 0.045, 0.01), STEEL, Vector3(0, 0, PI / 2))
	_ring(r, 0.008, 0.014, Vector3(0.062, 0.045, 0.0), Color(0.95, 0.8, 0.3), Vector3(0, PI / 2, 0))
	_ring(r, 0.008, 0.014, Vector3(0.062, 0.045, 0.02), Color(0.95, 0.8, 0.3), Vector3(0, PI / 2, 0))


static func _pantograph(r: Node3D) -> void:
	# a criss-cross of kraft strips pinned with brass brads
	for k in 2:
		var y := 0.04 + k * 0.08
		ToolModels.box(r, Vector3(0.012, 0.11, 0.006), Vector3(0, y, 0), KRAFT, Vector3(0, 0, 0.55))
		ToolModels.box(r, Vector3(0.012, 0.11, 0.006), Vector3(0, y, 0.008), KRAFT_DARK, Vector3(0, 0, -0.55))
		ToolModels.cyl(r, 0.009, 0.02, Vector3(0, y, 0.004), Color(0.85, 0.68, 0.3), Vector3(PI / 2, 0, 0))
	ToolModels.box(r, Vector3(0.006, 0.03, 0.006), Vector3(0.03, 0.18, 0), INK)   # (the tracing pen)


static func _highway(r: Node3D) -> void:
	# a strip of grey road with a dashed yellow centre line
	ToolModels.box(r, Vector3(0.08, 0.012, 0.15), Vector3(0, 0.006, 0), Color(0.35, 0.36, 0.4))
	for k in 3:
		ToolModels.box(r, Vector3(0.008, 0.004, 0.025), Vector3(0, 0.014, -0.05 + k * 0.05), Color(1.0, 0.85, 0.25))


static func _conveyor(r: Node3D) -> void:
	# a dark belt round two rollers, with chevrons showing which way it runs
	ToolModels.box(r, Vector3(0.08, 0.02, 0.14), Vector3(0, 0.02, 0), Color(0.22, 0.22, 0.25))
	for z in [-0.07, 0.07]:
		ToolModels.cyl(r, 0.014, 0.09, Vector3(0, 0.02, z), STEEL, Vector3(0, 0, PI / 2))
	for k in 2:
		ToolModels.box(r, Vector3(0.035, 0.004, 0.008), Vector3(-0.012, 0.032, -0.02 + k * 0.04), Color(1.0, 0.85, 0.25), Vector3(0, 0.6, 0))
		ToolModels.box(r, Vector3(0.035, 0.004, 0.008), Vector3(0.012, 0.032, -0.02 + k * 0.04), Color(1.0, 0.85, 0.25), Vector3(0, -0.6, 0))


static func _teleporter(r: Node3D, team: int) -> void:
	# a round pad with a glowing ring in the team's colour
	ToolModels.cyl(r, 0.055, 0.015, Vector3(0, 0.008, 0), Color(0.3, 0.3, 0.36))
	_ring(r, 0.034, 0.046, Vector3(0, 0.018, 0), UiKit.team_ink(team).lightened(0.35), Vector3.ZERO, true)
	_sphere(r, 0.012, Vector3(0, 0.03, 0), Color(0.75, 0.95, 1.0), 1.0, true)


static func _stash(r: Node3D, team: int) -> void:
	# a little chest: a kraft box, a lid, and a team-coloured strap and latch
	ToolModels.box(r, Vector3(0.1, 0.06, 0.07), Vector3(0, 0.035, 0), KRAFT)
	ToolModels.box(r, Vector3(0.104, 0.025, 0.074), Vector3(0, 0.077, 0), KRAFT_DARK)
	ToolModels.box(r, Vector3(0.015, 0.09, 0.076), Vector3(0, 0.05, 0), UiKit.team_ink(team))
	ToolModels.box(r, Vector3(0.02, 0.02, 0.006), Vector3(0, 0.06, -0.04), Color(0.9, 0.75, 0.3))


static func _cannon(r: Node3D) -> void:
	# a stubby barrel on two cardboard wheels
	ToolModels.cyl(r, 0.026, 0.13, Vector3(0, 0.05, -0.02), Color(0.3, 0.3, 0.34), Vector3(PI / 2 - 0.5, 0, 0))
	ToolModels.cyl(r, 0.03, 0.01, Vector3(0, 0.083, -0.075), INK, Vector3(PI / 2 - 0.5, 0, 0))
	for x in [-0.04, 0.04]:
		ToolModels.cyl(r, 0.03, 0.012, Vector3(x, 0.03, 0.01), KRAFT_DARK, Vector3(0, 0, PI / 2))


static func _crane(r: Node3D) -> void:
	# a yellow mast and jib with a wrecking ball on a thread
	var yellow := Color(0.98, 0.78, 0.2)
	ToolModels.box(r, Vector3(0.06, 0.02, 0.06), Vector3(0, 0.01, 0), Color(0.3, 0.3, 0.34))
	ToolModels.box(r, Vector3(0.016, 0.16, 0.016), Vector3(0, 0.09, 0), yellow)
	ToolModels.box(r, Vector3(0.016, 0.016, 0.12), Vector3(0, 0.165, -0.05), yellow)
	ToolModels.cyl(r, 0.002, 0.06, Vector3(0, 0.135, -0.1), INK)
	_sphere(r, 0.02, Vector3(0, 0.095, -0.1), Color(0.25, 0.25, 0.28))


static func _dozer(r: Node3D) -> void:
	# a little yellow bulldozer: cab, tracks and a blade in front
	var yellow := Color(0.98, 0.78, 0.2)
	ToolModels.box(r, Vector3(0.07, 0.04, 0.09), Vector3(0, 0.035, 0.01), yellow)
	ToolModels.box(r, Vector3(0.05, 0.04, 0.04), Vector3(0, 0.075, 0.025), yellow.darkened(0.15))
	ToolModels.box(r, Vector3(0.05, 0.03, 0.03), Vector3(0, 0.075, 0.025), Color(0.7, 0.88, 1.0, 0.8))
	for x in [-0.042, 0.042]:
		ToolModels.box(r, Vector3(0.018, 0.025, 0.1), Vector3(x, 0.013, 0.01), INK)
	ToolModels.box(r, Vector3(0.1, 0.04, 0.008), Vector3(0, 0.025, -0.05), STEEL)


static func _stapler(r: Node3D) -> void:
	# a desk stapler: a dark base, a grey hinged arm up at the back, a red button on top
	ToolModels.box(r, Vector3(0.05, 0.02, 0.12), Vector3(0, 0.01, 0), Color(0.22, 0.22, 0.26))
	ToolModels.box(r, Vector3(0.045, 0.025, 0.11), Vector3(0, 0.045, -0.01), STEEL, Vector3(-0.35, 0, 0))
	ToolModels.box(r, Vector3(0.03, 0.015, 0.03), Vector3(0, 0.075, 0.03), Color(0.85, 0.25, 0.2))
	ToolModels.box(r, Vector3(0.03, 0.008, 0.02), Vector3(0, 0.017, -0.05), Color(0.9, 0.9, 0.95))   # a staple showing


static func _paperweight(r: Node3D) -> void:
	# a glass dome on a stone disc, a string looped round the finger
	ToolModels.cyl(r, 0.055, 0.02, Vector3(0, 0.01, 0), Color(0.56, 0.6, 0.68))
	ToolModels.cyl(r, 0.045, 0.045, Vector3(0, 0.042, 0), Color(0.8, 0.92, 1.0, 0.45))
	ToolModels.cyl(r, 0.03, 0.015, Vector3(0, 0.072, 0), Color(0.8, 0.92, 1.0, 0.45))
	ToolModels.box(r, Vector3(0.012, 0.03, 0.012), Vector3(0, 0.09, 0), Color(0.85, 0.68, 0.3))
	ToolModels.box(r, Vector3(0.006, 0.08, 0.006), Vector3(0, 0.14, 0), TAPE)


static func _whiteout(r: Node3D) -> void:
	# a squat white bottle of correction fluid with a black cap and a pale label
	ToolModels.cyl(r, 0.03, 0.09, Vector3(0, 0.045, 0), Color(0.97, 0.97, 0.95))
	ToolModels.cyl(r, 0.018, 0.03, Vector3(0, 0.105, 0), INK)
	ToolModels.box(r, Vector3(0.04, 0.035, 0.062), Vector3(0, 0.045, 0), Color(0.75, 0.86, 0.95))
	ToolModels.box(r, Vector3(0.03, 0.006, 0.065), Vector3(0, 0.045, 0), Color(0.85, 0.25, 0.2))


static func _sentry(r: Node3D, glue: bool) -> void:
	# a squat turret: a base, a swivel head and a barrel (or a glue nozzle and tank)
	var body := Color(0.95, 0.85, 0.3) if glue else Color(0.9, 0.5, 0.2)
	ToolModels.box(r, Vector3(0.08, 0.03, 0.08), Vector3(0, 0.015, 0), Color(0.3, 0.3, 0.34))
	ToolModels.cyl(r, 0.035, 0.05, Vector3(0, 0.055, 0), body)
	if glue:
		ToolModels.cyl(r, 0.012, 0.06, Vector3(0, 0.06, -0.05), STEEL, Vector3(PI / 2, 0, 0))
		_sphere(r, 0.022, Vector3(0, 0.1, 0.01), Color(1.0, 0.9, 0.4, 0.85))
	else:
		ToolModels.cyl(r, 0.01, 0.08, Vector3(-0.012, 0.06, -0.055), INK, Vector3(PI / 2, 0, 0))
		ToolModels.cyl(r, 0.01, 0.08, Vector3(0.012, 0.06, -0.055), INK, Vector3(PI / 2, 0, 0))
