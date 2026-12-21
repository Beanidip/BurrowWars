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
	"dirt": "cube", "stone": "cube", "ice": "cube", "obsidian": "cube", "crystal": "cube", "teamblock": "cube", "gate": "gate", "paint": "cube",
	"chisel": "chisel", "paintbrush": "brush", "pantograph": "pantograph",
	"ladder": "ladder", "spring": "spring", "aspring": "aspring", "wallspring": "wallspring",
	"highway": "highway", "conveyor": "conveyor", "teleporter": "teleporter",
	"impulse": "grenade", "dynamite": "tnt", "tnt": "tnt_crate",
	"trap": "trap", "sticky": "sticky", "pitfall": "pitfall", "squeaker": "squeaker",
	"decoy": "cheese", "windup": "windup", "stash": "stash",
	"cannon": "cannon", "crane": "crane", "dozer": "dozer",
	"scrap_sentry": "sentry", "glue_sentry": "glue_sentry", "stapler_sentry": "stapler",
	"paperweight": "paperweight", "whiteout": "whiteout", "jam": "jam",
	"fan": "fan", "grabber": "grabber", "stickyhand": "stickyhand", "catapult": "catapult",
	"zipline": "zipline", "tape": "tape", "elbow": "elbow", "pinwheel": "pinwheel", "longhand": "longhand",
	# gear (Tab / X): shown in the LEFT paw while worn (ViewModel), and in the Showroom
	"jetpack": "jetpack", "bubbles": "bubbles", "magnet": "magnet", "shroombag": "shroombag",
	"gloves": "gloves", "glider": "glider", "shield": "shield",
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
		"crystal": return Blocks.DEFS[Blocks.GLOW][2]
		"paint", "paintbrush": return paint
		"teamblock", "gate": return UiKit.team_ink(team)
		"impulse": return Color(0.3, 0.55, 0.95)
		"whiteout": return Color(0.97, 0.97, 0.95)
		"jam": return Color(0.55, 0.2, 0.75)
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
		"spring": _model(root, Blocks.SPRING)
		"aspring": _model(root, Blocks.ASPRING_ZN)
		"fan": _model(root, Blocks.FAN_ZN)
		"grabber": _grabber(root)
		"stickyhand": _stickyhand(root)
		"catapult": _model(root, Blocks.CLIP_ZN)
		"elbow": _model(root, Blocks.ELBOW_ZN)
		"pinwheel": _model(root, Blocks.PINWHEEL)
		"longhand": _model(root, Blocks.LHAND_ZN)
		"tape": _tape(root)
		"wallspring": _model(root, Blocks.WALL_SPRING)
		"tnt": _tnt(root, c)
		"tnt_crate": _model(root, Blocks.TNT)
		"grenade": _grenade(root, c)
		"ladder": _ladder(root)
		"trap": _model(root, Blocks.TRAP_BLUE if team == 0 else Blocks.TRAP_RED)
		"sticky": _model(root, Blocks.STICKY_BLUE if team == 0 else Blocks.STICKY_RED)
		"pitfall": _pitfall(root, team)
		"squeaker": _model(root, Blocks.SQUEAK_BLUE if team == 0 else Blocks.SQUEAK_RED)
		"cheese": _cheese(root)
		"windup": _windup(root)
		"chisel": _chisel(root)
		"brush": _brush(root, c)
		"pantograph": _pantograph(root)
		"highway": _model(root, Blocks.HIGHWAY)
		"conveyor": _conveyor(root)
		"teleporter": _teleporter(root, team)
		"stash": _model(root, Blocks.STASH_BLUE if team == 0 else Blocks.STASH_RED)
		"cannon": _cannon(root, team)
		"crane": _crane(root, team)
		"dozer": _dozer(root, team)
		"sentry": _sentry(root, false)
		"glue_sentry": _sentry(root, true)
		"stapler": _stapler(root)
		"paperweight": _paperweight(root)
		"whiteout": _whiteout(root)
		"jam": _jam(root)
		"zipline": _zipline(root)
		"jetpack": _jetpack(root, team)
		"bubbles": _bubbles(root)
		"magnet": _magnet(root)
		"shroombag": _shroombag(root)
		"gloves": _gloves(root, team)
		"glider": _glider(root, team)
		"shield": _shield(root, team)
		_: _gadget(root, c)
	return root


# ---------------------------------------------------------------- gear
# Each one improvised by a rat from office and art supplies: the parts are
# held together with tape, rubber bands, twine and staples, sit a little
# crooked, and carry a marker doodle in the team colour. Grip at the origin,
# standing up +Y.

const MARKER_RED := Color(0.86, 0.22, 0.18)
const RUBBER_YELLOW := Color(0.98, 0.8, 0.22)
const POPSICLE := Color(0.9, 0.78, 0.52)
const TWINE := Color(0.72, 0.6, 0.42)
const ERASER_PINK := Color(0.95, 0.6, 0.62)
const BAND_TAN := Color(0.82, 0.6, 0.42)
const TISSUE_ORANGE := Color(1.0, 0.6, 0.2)
const TISSUE_YELLOW := Color(1.0, 0.86, 0.3)
const GLUE_PURPLE := Color(0.56, 0.42, 0.78)
const PLATE_WHITE := Color(0.97, 0.96, 0.92)
const LINE_BLUE := Color(0.5, 0.66, 0.9)
const PIPE_CLEANER := Color(0.4, 0.78, 0.95)


static func _face_you(r: Node3D) -> Node3D:
	## The decorated side of these props is built facing -Z; turn it round
	## so the camera sees the doodles and tape, not the back.
	var t := Node3D.new()
	t.rotation.y = PI
	r.add_child(t)
	return t


static func _strip(r: Node3D, size: Vector3, pos: Vector3, tilt := 0.0) -> void:
	## A strip of masking tape stuck on slightly crooked.
	ToolModels.box(r, size, pos, TAPE, Vector3(0, 0, tilt))


static func _jetpack(r: Node3D, team: int) -> void:
	# two glue sticks strapped to a torn cereal-box scrap with crossed rubber
	# bands and popsicle-stick braces; paper cones at the bottom spit
	# tissue-paper flames
	r = _face_you(r)
	ToolModels.box(r, Vector3(0.11, 0.14, 0.012), Vector3(0, 0.08, 0.022), KRAFT, Vector3(0, 0, 0.04))
	ToolModels.box(r, Vector3(0.03, 0.02, 0.013), Vector3(0.035, 0.152, 0.022), KRAFT_DARK, Vector3(0, 0, 0.5))   # a torn corner
	for x in [-0.027, 0.027]:
		ToolModels.cyl(r, 0.019, 0.11, Vector3(x, 0.085, 0), GLUE_PURPLE)            # the glue stick
		ToolModels.cyl(r, 0.02, 0.028, Vector3(x, 0.152, 0), PLATE_WHITE)              # its cap
		ToolModels.cyl(r, 0.019, 0.026, Vector3(x, 0.018, 0), CREAM)                   # a paper cone nozzle
		_sphere(r, 0.014, Vector3(x, -0.004, 0), TISSUE_ORANGE, 1.4)                   # tissue flame
		_sphere(r, 0.008, Vector3(x, -0.016, 0), TISSUE_YELLOW, 1.4)
	for t in [0.55, -0.55]:
		ToolModels.box(r, Vector3(0.12, 0.007, 0.046), Vector3(0, 0.085, 0), BAND_TAN, Vector3(0, 0, t))   # crossed rubber bands
	ToolModels.box(r, Vector3(0.012, 0.15, 0.006), Vector3(-0.05, 0.08, 0.03), POPSICLE)
	ToolModels.box(r, Vector3(0.012, 0.15, 0.006), Vector3(0.05, 0.08, 0.03), POPSICLE)
	_strip(r, Vector3(0.12, 0.014, 0.05), Vector3(0, 0.125, 0.004), 0.06)
	ToolModels.box(r, Vector3(0.026, 0.026, 0.003), Vector3(0, 0.05, -0.024), UiKit.team_ink(team), Vector3(0, 0, 0.78))   # a marker doodle


static func _bubbles(r: Node3D) -> void:
	# two pink eraser soles held on with rubber bands, and a bent
	# pipe-cleaner bubble wand with a bubble floating off it
	for x in [-0.032, 0.032]:
		ToolModels.box(r, Vector3(0.04, 0.02, 0.07), Vector3(x, 0.01, 0), ERASER_PINK, Vector3(0, x * 4.0, 0))
		ToolModels.box(r, Vector3(0.044, 0.024, 0.008), Vector3(x, 0.012, 0.012), BAND_TAN, Vector3(0, x * 4.0, 0))
		ToolModels.box(r, Vector3(0.044, 0.024, 0.008), Vector3(x, 0.012, -0.016), BAND_TAN, Vector3(0, x * 4.0, 0))
	for i in 6:   # the pipe cleaner: fuzzy beads up the stick
		_sphere(r, 0.006, Vector3(0.004, 0.03 + i * 0.016, 0.03), PIPE_CLEANER)
	_ring(r, 0.014, 0.022, Vector3(0.004, 0.142, 0.03), PIPE_CLEANER, Vector3(PI / 2, 0, 0.3))
	_sphere(r, 0.02, Vector3(0.03, 0.172, 0.03), Color(0.8, 0.92, 1.0))


static func _magnet(r: Node3D) -> void:
	# a red horseshoe magnet taped to a pencil for a handle, two paperclips
	# still clinging to its tips
	ToolModels.cyl(r, 0.009, 0.08, Vector3(0, 0.03, 0), Color(0.98, 0.78, 0.2))      # the pencil
	ToolModels.cyl(r, 0.0095, 0.012, Vector3(0, -0.012, 0), ERASER_PINK)             # its eraser
	for x in [-0.03, 0.03]:
		ToolModels.box(r, Vector3(0.024, 0.09, 0.024), Vector3(x, 0.11, 0), MARKER_RED)
		ToolModels.box(r, Vector3(0.026, 0.022, 0.026), Vector3(x, 0.166, 0), STEEL)
	ToolModels.box(r, Vector3(0.084, 0.026, 0.024), Vector3(0, 0.068, 0), MARKER_RED)
	_strip(r, Vector3(0.03, 0.04, 0.034), Vector3(0, 0.06, 0), 0.2)
	_ring(r, 0.006, 0.01, Vector3(-0.03, 0.188, 0.0), STEEL, Vector3(0, 0, 0.3))      # a clinging paperclip
	_ring(r, 0.006, 0.01, Vector3(0.034, 0.19, 0.004), STEEL, Vector3(PI / 2, 0, -0.4))


static func _shroombag(r: Node3D) -> void:
	# a brown lunch bag, its top folded and stapled shut round a twine loop,
	# a crayon mushroom drawn on the front and a real one poking out the side
	r = _face_you(r)
	ToolModels.box(r, Vector3(0.08, 0.1, 0.06), Vector3(0, 0.05, 0), Color(0.78, 0.63, 0.43), Vector3(0, 0, -0.05))
	ToolModels.box(r, Vector3(0.082, 0.02, 0.064), Vector3(0, 0.104, 0), KRAFT_DARK, Vector3(0, 0, -0.05))
	for x in [-0.02, 0.02]:
		ToolModels.box(r, Vector3(0.014, 0.003, 0.002), Vector3(x, 0.104, -0.033), STEEL)   # staples
	_ring(r, 0.012, 0.016, Vector3(0.004, 0.126, 0), TWINE, Vector3(PI / 2, 0, 0))
	ToolModels.box(r, Vector3(0.036, 0.016, 0.002), Vector3(0, 0.06, -0.031), MARKER_RED)   # crayon doodle: cap
	ToolModels.box(r, Vector3(0.01, 0.018, 0.002), Vector3(0, 0.045, -0.031), CREAM)        # and stem
	ToolModels.cyl(r, 0.01, 0.03, Vector3(0.044, 0.09, 0), CREAM, Vector3(0, 0, -0.7))
	_sphere(r, 0.024, Vector3(0.058, 0.104, 0), MARKER_RED, 0.6)
	_sphere(r, 0.005, Vector3(0.058, 0.116, -0.012), CREAM)


static func _gloves(r: Node3D, team: int) -> void:
	# a yellow rubber dish glove with bent-paperclip hooks taped to the
	# fingertips and a coil of twine wound round the cuff
	ToolModels.cyl(r, 0.034, 0.05, Vector3(0, 0.025, 0), RUBBER_YELLOW)
	ToolModels.box(r, Vector3(0.064, 0.06, 0.024), Vector3(0, 0.08, 0), RUBBER_YELLOW)
	for i in 4:
		var x := -0.024 + i * 0.016
		ToolModels.cyl(r, 0.008, 0.045, Vector3(x, 0.13, 0), RUBBER_YELLOW, Vector3(0, 0, (i - 1.5) * 0.08))
		ToolModels.box(r, Vector3(0.004, 0.02, 0.004), Vector3(x, 0.162, -0.004), STEEL)   # paperclip hook
		ToolModels.box(r, Vector3(0.012, 0.004, 0.004), Vector3(x + 0.004, 0.172, -0.004), STEEL)
		ToolModels.box(r, Vector3(0.018, 0.008, 0.028), Vector3(x, 0.148, 0), TAPE)
	ToolModels.cyl(r, 0.009, 0.04, Vector3(0.04, 0.085, 0), RUBBER_YELLOW, Vector3(0, 0, -0.8))
	for y in [0.012, 0.022, 0.032]:
		ToolModels.cyl(r, 0.037, 0.006, Vector3(0, y, 0), TWINE)                      # twine coil
	ToolModels.cyl(r, 0.036, 0.01, Vector3(0, 0.05, 0), UiKit.team_ink(team))


static func _glider(r: Node3D, team: int) -> void:
	# a paper plane folded from a sheet of lined notebook paper: a paperclip
	# on the nose for weight, a patch of tape on one wing, a doodled stripe
	ToolModels.box(r, Vector3(0.008, 0.16, 0.03), Vector3(0, 0.08, 0), PLATE_WHITE)
	for side in [-1.0, 1.0]:
		var wing := Vector3(side * 0.032, 0.075, 0.012)
		var turn := Vector3(0, side * 0.25, 0)
		ToolModels.box(r, Vector3(0.06, 0.14, 0.004), wing, PLATE_WHITE, turn)
		for k in 3:   # the ruled lines
			ToolModels.box(r, Vector3(0.058, 0.002, 0.005), wing + Vector3(0, -0.04 + k * 0.035, 0), LINE_BLUE, turn)
	ToolModels.box(r, Vector3(0.002, 0.14, 0.005), Vector3(-0.05, 0.075, 0.02), MARKER_RED, Vector3(0, -0.25, 0))   # the margin line
	_ring(r, 0.008, 0.012, Vector3(0, 0.15, 0.0), STEEL, Vector3(0, PI / 2, 0))         # nose paperclip
	_strip(r, Vector3(0.03, 0.02, 0.006), Vector3(0.04, 0.05, 0.02), 0.35)
	ToolModels.box(r, Vector3(0.012, 0.03, 0.032), Vector3(0, 0.04, 0), UiKit.team_ink(team))


static func _shield(r: Node3D, team: int) -> void:
	# a paper plate shield: a popsicle-stick cross braced on with tape, a brass
	# fastener in the middle, and a team-colour marker stripe across the face
	r = _face_you(r)
	ToolModels.cyl(r, 0.072, 0.008, Vector3(0, 0.08, 0), PLATE_WHITE, Vector3(PI / 2, 0, 0))
	_ring(r, 0.058, 0.074, Vector3(0, 0.08, -0.003), Color(0.9, 0.88, 0.82), Vector3(PI / 2, 0, 0))   # the fluted rim
	for a in [0.0, PI / 2]:
		ToolModels.box(r, Vector3(0.014, 0.13, 0.005), Vector3(0, 0.08, 0.007), POPSICLE, Vector3(0, 0, a + 0.1))
	for p: Vector3 in [Vector3(0.05, 0.12, 0.009), Vector3(-0.05, 0.04, 0.009)]:
		_strip(r, Vector3(0.024, 0.012, 0.004), p, 0.7)
	ToolModels.box(r, Vector3(0.12, 0.018, 0.003), Vector3(0, 0.1, -0.006), UiKit.team_ink(team), Vector3(0, 0, -0.12))
	ToolModels.cyl(r, 0.011, 0.008, Vector3(0, 0.08, -0.008), Color(0.85, 0.68, 0.3), Vector3(PI / 2, 0, 0))   # brass fastener


static func _model(r: Node3D, id: int, size := 0.12) -> void:
	## The same craft model the placed block wears (GizmoModels), shrunk into
	## the paw: what you hold is exactly what you'll put down. A solid block
	## (TNT, a stash, a wall spring) gets its cube under the parts.
	var half := Vector3(0.5, 0.0, 0.5)
	var top := 0.0
	for bx: Array in GizmoModels.boxes(id):
		top = maxf(top, (bx[1] as Vector3).y)
	if not bool(Blocks.DEFS[id][4]) and top < 0.4:
		# a flat pad (trap, flypaper, squeaker, highway): a bit bigger, and
		# tipped up toward you so you see its face rather than its edge
		var tip := Node3D.new()
		tip.rotation.x = 1.0
		tip.position.y = 0.03
		r.add_child(tip)
		r = tip
		size = 0.16
	if bool(Blocks.DEFS[id][4]):
		ToolModels.box(r, Vector3.ONE * size, Vector3(0, size * 0.5, 0), Blocks.DEFS[id][2])
	for bx: Array in GizmoModels.boxes(id):
		var a: Vector3 = bx[0]
		var b: Vector3 = bx[1]
		ToolModels.box(r, (b - a) * size, ((a + b) * 0.5 - half) * size, bx[2])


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






static func _grenade(r: Node3D, c: Color) -> void:
	# the Impulse Grenade: a blue rubber bouncy ball with a band of masking
	# tape round it and a bent-paperclip pull ring on top
	_sphere(r, 0.05, Vector3(0, 0.06, 0), c)
	_ring(r, 0.049, 0.056, Vector3(0, 0.06, 0), TAPE, Vector3(0.25, 0, 0.2))
	ToolModels.box(r, Vector3(0.004, 0.02, 0.004), Vector3(0, 0.118, 0), STEEL)
	_ring(r, 0.009, 0.014, Vector3(0, 0.138, 0), STEEL, Vector3(0, 0, PI / 2))
	var spark := ToolModels.box(r, Vector3(0.016, 0.016, 0.016), Vector3(0.02, 0.15, 0), Color(0.6, 0.9, 1.0), Vector3(0.7, 0.7, 0))
	spark.material_override = ToolModels.mat(Color(0.6, 0.9, 1.0))
	spark.name = "Spark"


static func _grabber(r: Node3D) -> void:
	# the Scissor Grabber folded for carrying: a kraft base, a popsicle-stick
	# accordion arm with brass-fastener pivots, a binder-clip claw on the end
	ToolModels.box(r, Vector3(0.08, 0.025, 0.08), Vector3(0, 0.0125, 0), KRAFT)
	for k in 4:
		var y := 0.04 + k * 0.03
		ToolModels.box(r, Vector3(0.008, 0.042, 0.01), Vector3(0, y, 0), MachineModels.POPSICLE, Vector3(0, 0, 0.75))
		ToolModels.box(r, Vector3(0.008, 0.042, 0.01), Vector3(0, y, 0.006), MachineModels.POPSICLE, Vector3(0, 0, -0.75))
		ToolModels.cyl(r, 0.006, 0.02, Vector3(0, y, 0.002), MachineModels.BRASS, Vector3(PI / 2, 0, 0))
	ToolModels.box(r, Vector3(0.05, 0.03, 0.03), Vector3(0, 0.17, 0), MachineModels.CLIP_BLACK)
	for x in [-0.02, 0.02]:
		ToolModels.box(r, Vector3(0.004, 0.03, 0.004), Vector3(x, 0.2, 0), STEEL, Vector3(0, 0, x * 12.0))


static func _stickyhand(r: Node3D) -> void:
	# the Sticky-Hand Snatcher: a twine spool on a kraft base and a stretchy
	# pink rubber hand flung out on its band
	ToolModels.box(r, Vector3(0.08, 0.025, 0.08), Vector3(0, 0.0125, 0), KRAFT)
	ToolModels.cyl(r, 0.03, 0.04, Vector3(0, 0.05, 0), MachineModels.TWINE, Vector3(0, 0, PI / 2))
	ToolModels.cyl(r, 0.034, 0.006, Vector3(-0.022, 0.05, 0), KRAFT_DARK, Vector3(0, 0, PI / 2))
	ToolModels.cyl(r, 0.034, 0.006, Vector3(0.022, 0.05, 0), KRAFT_DARK, Vector3(0, 0, PI / 2))
	var pink := Color(1.0, 0.45, 0.62, 0.8)
	ToolModels.box(r, Vector3(0.006, 0.08, 0.006), Vector3(0.0, 0.11, -0.01), pink, Vector3(-0.4, 0, 0))
	ToolModels.box(r, Vector3(0.05, 0.04, 0.012), Vector3(0, 0.16, -0.03), pink)          # palm
	for i in 4:
		ToolModels.box(r, Vector3(0.009, 0.03, 0.01), Vector3(-0.018 + i * 0.012, 0.192, -0.03), pink, Vector3(0, 0, (i - 1.5) * 0.18))
	ToolModels.box(r, Vector3(0.01, 0.025, 0.01), Vector3(0.032, 0.16, -0.03), pink, Vector3(0, 0, -0.9))


static func _pitfall(r: Node3D, team: int) -> void:
	# a matchbox trapdoor: the red sleeve with its label and brown striker, the
	# tray slid half out to show the dark drop inside, a team tape tab to pull
	r = _face_you(r)
	ToolModels.box(r, Vector3(0.1, 0.03, 0.07), Vector3(0, 0.015, 0.02), MachineModels.MATCH_RED)
	ToolModels.box(r, Vector3(0.07, 0.031, 0.04), Vector3(0, 0.015, 0.02), MachineModels.LABEL)
	ToolModels.box(r, Vector3(0.101, 0.02, 0.012), Vector3(0, 0.015, 0.05), MachineModels.STRIKER)
	ToolModels.box(r, Vector3(0.094, 0.026, 0.06), Vector3(0, 0.014, -0.04), KRAFT)   # the tray
	ToolModels.box(r, Vector3(0.08, 0.004, 0.05), Vector3(0, 0.026, -0.04), INK)      # the dark hole
	ToolModels.box(r, Vector3(0.03, 0.006, 0.02), Vector3(0, 0.02, -0.075), UiKit.team_ink(team))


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


static func _tape(r: Node3D) -> void:
	# a fat roll of cream masking tape on its cardboard core, a torn tail hanging off
	_ring(r, 0.026, 0.05, Vector3(0, 0.05, 0), TAPE, Vector3(PI / 2, 0, 0))
	_ring(r, 0.02, 0.026, Vector3(0, 0.05, 0), KRAFT_DARK, Vector3(PI / 2, 0, 0))
	ToolModels.box(r, Vector3(0.04, 0.035, 0.003), Vector3(0.018, 0.0, 0.0), TAPE, Vector3(0, 0, 0.25))


static func _pantograph(r: Node3D) -> void:
	# a criss-cross of kraft strips pinned with brass brads
	for k in 2:
		var y := 0.04 + k * 0.08
		ToolModels.box(r, Vector3(0.012, 0.11, 0.006), Vector3(0, y, 0), KRAFT, Vector3(0, 0, 0.55))
		ToolModels.box(r, Vector3(0.012, 0.11, 0.006), Vector3(0, y, 0.008), KRAFT_DARK, Vector3(0, 0, -0.55))
		ToolModels.cyl(r, 0.009, 0.02, Vector3(0, y, 0.004), Color(0.85, 0.68, 0.3), Vector3(PI / 2, 0, 0))
	ToolModels.box(r, Vector3(0.006, 0.03, 0.006), Vector3(0.03, 0.18, 0), INK)   # (the tracing pen)




static func _conveyor(r: Node3D) -> void:
	# a kraft cardboard belt round two balsa rollers, ink chevrons showing which
	# way it runs, and a strip of masking tape at each end (like the placed one)
	ToolModels.box(r, Vector3(0.08, 0.02, 0.14), Vector3(0, 0.02, 0), Blocks.DEFS[Blocks.CONV_ZN][2])
	for z in [-0.07, 0.07]:
		ToolModels.cyl(r, 0.014, 0.09, Vector3(0, 0.02, z), Color(0.86, 0.73, 0.5), Vector3(0, 0, PI / 2))
		ToolModels.box(r, Vector3(0.082, 0.004, 0.016), Vector3(0, 0.031, z * 0.8), TAPE)
	for k in 2:
		ToolModels.box(r, Vector3(0.035, 0.004, 0.008), Vector3(-0.012, 0.032, -0.02 + k * 0.04), INK, Vector3(0, 0.6, 0))
		ToolModels.box(r, Vector3(0.035, 0.004, 0.008), Vector3(0.012, 0.032, -0.02 + k * 0.04), INK, Vector3(0, -0.6, 0))


static func _teleporter(r: Node3D, team: int) -> void:
	# a little cardboard office printer (the entrance scanner, PrinterModel), its LED lit
	const S := 0.13
	for bx: Array in PrinterModel.parts(false):
		var a: Vector3 = bx[0]
		var b: Vector3 = bx[1]
		ToolModels.box(r, (b - a) * S, ((a + b) * 0.5 - Vector3(0.5, 0, 0.5)) * S, PrinterModel.color(bx[2], team))
	_sphere(r, 0.006, (PrinterModel.LED - Vector3(0.5, 0, 0.5)) * S, Color(0.45, 1.0, 1.0), 1.0, true)




static func _boxes(r: Node3D, boxes: Array, k: float, at: Vector3) -> void:
	## Shrinks a MachineModels [min, max, colour] list into the paw.
	for bx: Array in boxes:
		var lo: Vector3 = bx[0]
		var hi: Vector3 = bx[1]
		ToolModels.box(r, (hi - lo) * k, at + (lo + hi) * 0.5 * k, bx[2])


static func _cannon(r: Node3D, team: int) -> void:
	# the placed cannon, shrunk: matchbox carriage on bottle caps, a
	# paper-towel-tube barrel tipped up (MachineModels)
	var k := 0.1
	_boxes(r, MachineModels.cannon_deck(UiKit.team_ink(team)), k, Vector3(-0.05, 0, -0.05))
	_boxes(r, MachineModels.cannon_turret(), k, Vector3(0, 0.046, 0))
	var tilt := Node3D.new()
	tilt.position = Vector3(0, 0.108, 0)
	tilt.rotation.x = 0.45
	r.add_child(tilt)
	_boxes(tilt, MachineModels.cannon_barrel(), k, Vector3.ZERO)


static func _crane(r: Node3D, team: int) -> void:
	# the placed crane, shrunk: cereal-box base, popsicle mast, binder-clip jib
	var k := 0.045
	_boxes(r, MachineModels.crane_base(UiKit.team_ink(team), SiegeSystem.CRANE_MAST), k, Vector3(-0.0225, 0, -0.0225))
	_boxes(r, MachineModels.crane_jib(SiegeSystem.CRANE_REACH), k, Vector3(0, SiegeSystem.CRANE_MAST * k, 0))
	var tip := Vector3(0, SiegeSystem.CRANE_MAST * k, -SiegeSystem.CRANE_REACH * k)
	ToolModels.box(r, Vector3(0.003, 0.06, 0.003), tip + Vector3(0, -0.035, 0), MachineModels.TWINE)
	_sphere(r, SiegeSystem.BALL_RADIUS * k, tip + Vector3(0, -0.07, 0), Color(0.62, 0.63, 0.68))


static func _dozer(r: Node3D, team: int) -> void:
	# the placed dozer, shrunk: matchbox on rubber-band tracks, eraser cab,
	# tin-lid blade
	var k := 0.075
	_boxes(r, MachineModels.dozer_tracks(), k, Vector3(-0.0375, 0, -0.0375))
	_boxes(r, MachineModels.dozer_body(UiKit.team_ink(team)), k, Vector3.ZERO)
	_boxes(r, MachineModels.dozer_blade(), k * 0.5, Vector3(0, 0, -0.0375))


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


static func _jam(r: Node3D) -> void:
	# a little mason jar of grape jam: purple jelly behind glass, a gingham
	# paper lid tied on with twine, a crooked "JAM" label
	ToolModels.cyl(r, 0.034, 0.075, Vector3(0, 0.0375, 0), Color(0.55, 0.2, 0.75))
	ToolModels.cyl(r, 0.036, 0.012, Vector3(0, 0.07, 0), Color(0.78, 0.6, 0.92))      # (the glass shoulder)
	ToolModels.cyl(r, 0.04, 0.016, Vector3(0, 0.086, 0), Color(0.9, 0.3, 0.32))       # the gingham lid...
	ToolModels.box(r, Vector3(0.082, 0.004, 0.02), Vector3(0, 0.095, 0), Color(0.97, 0.95, 0.9))
	ToolModels.box(r, Vector3(0.02, 0.004, 0.082), Vector3(0, 0.0955, 0), Color(0.97, 0.95, 0.9))
	ToolModels.cyl(r, 0.037, 0.006, Vector3(0, 0.076, 0), Color(0.72, 0.58, 0.36))    # ...tied on with twine
	ToolModels.box(r, Vector3(0.045, 0.03, 0.004), Vector3(0, 0.04, 0.034), Color(0.97, 0.95, 0.88), Vector3(0, 0, 0.16))   # (stuck on crooked)
	ToolModels.box(r, Vector3(0.03, 0.006, 0.005), Vector3(0, 0.04, 0.035), INK, Vector3(0, 0, 0.16))


static func _whiteout(r: Node3D) -> void:
	# a squat white bottle of correction fluid with a black cap and a pale label
	ToolModels.cyl(r, 0.03, 0.09, Vector3(0, 0.045, 0), Color(0.97, 0.97, 0.95))
	ToolModels.cyl(r, 0.018, 0.03, Vector3(0, 0.105, 0), INK)
	ToolModels.box(r, Vector3(0.04, 0.035, 0.062), Vector3(0, 0.045, 0), Color(0.75, 0.86, 0.95))
	ToolModels.box(r, Vector3(0.03, 0.006, 0.065), Vector3(0, 0.045, 0), Color(0.85, 0.25, 0.2))


static func _sentry(r: Node3D, glue: bool) -> void:
	# matches the placed sentries: a tape-dispenser turret, or a school glue
	# bottle with an orange nozzle, on a kraft post
	ToolModels.box(r, Vector3(0.08, 0.02, 0.08), Vector3(0, 0.01, 0), KRAFT)
	ToolModels.cyl(r, 0.014, 0.04, Vector3(0, 0.04, 0), KRAFT_DARK)
	if glue:
		ToolModels.cyl(r, 0.032, 0.07, Vector3(0, 0.085, 0.005), Color(0.96, 0.95, 0.9), Vector3(PI / 2, 0, 0))
		ToolModels.cyl(r, 0.033, 0.025, Vector3(0, 0.085, 0.005), MARKER_RED, Vector3(PI / 2, 0, 0))
		ToolModels.cyl(r, 0.01, 0.05, Vector3(0, 0.085, -0.05), Color(0.98, 0.55, 0.18), Vector3(PI / 2, 0, 0))
	else:
		ToolModels.box(r, Vector3(0.07, 0.04, 0.09), Vector3(0, 0.075, 0), Color(0.2, 0.2, 0.23))
		ToolModels.cyl(r, 0.03, 0.04, Vector3(0, 0.1, 0.012), TAPE, Vector3(0, 0, PI / 2))
		ToolModels.box(r, Vector3(0.06, 0.01, 0.006), Vector3(0, 0.095, -0.045), STEEL)
		ToolModels.cyl(r, 0.009, 0.06, Vector3(0, 0.075, -0.07), STEEL, Vector3(PI / 2, 0, 0))
