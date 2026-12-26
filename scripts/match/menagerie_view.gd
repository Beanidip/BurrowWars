class_name MenagerieView
extends Node3D
## Mechanical Menagerie, presentation only (every game: host and players).
## Draws the automatons as clockwork animal toys - cardboard armour plates,
## salvaged metal, springs and gears, glowing red eyes - each kind with its
## own silhouette; the colony's sentries in their three tiers; Pump Gun
## nozzle lines; glue pools; Clampers clinging to rats; and the night.
## Reads MenagerieSystem's state, never writes it.

var m: Match
var env: Environment
var sun: DirectionalLight3D
var _day_sun := Color.WHITE
var _day_sun_e := 1.0
var _day_amb := Color.WHITE
var _day_amb_e := 1.0
var _day_fog := Color.WHITE
var _day_sky_night := 0.0   # (a night arena, Blade-Rat City, keeps its night sky by day)
var _glow_mat: StandardMaterial3D
var _music_night := -1             # which playlist is on (-1: not yet chosen)
var _cam_pos := Vector3.ZERO      # this frame's camera (looked up once, not per machine)
var _cam_yaw := 0.0
var _builds_left := 0              # machine models still allowed to be built this frame (spread a big spawn out)
var _fx_budget := 0.0              # spawn puffs / sounds allowed right now (refills over time)
var _blob_mat: StandardMaterial3D
var _halos: MultiMeshInstance3D       # every eye halo (one draw call)
var _blobs: MultiMeshInstance3D       # every contact blob (one draw call)
var glows_drawn := Vector2i.ZERO      # halos, blobs placed last frame (tests)
const HALO_CAP := 256
const HALO_REACH := 25.0              # halos only this close to the camera
const BLOB_CAP := 160
const BLOB_REACH := 40.0
var _puff_meshes: Dictionary = {}
var _confetti_mesh: QuadMesh
var _confetti_ramp: Gradient
const BUILDS_PER_FRAME := 4
static var model_range := 70.0     # machines further than this aren't drawn (the Graphics setting)
static var eye_lights := 12        # real lights for the glowing eyes of the machines nearest the camera (the Graphics setting)
var _lights: Array[OmniLight3D] = []
var _light_for: Array = []         # the model each eye light follows (null: off)
var _light_next: Array = []        # where it goes once it has faded out (null: nowhere to go)
var _light_drop: Array = []        # true: fading out, to move on to _light_next
var _light_fade: Array = []        # 0..1: how far up it has faded
const EYE_LIGHT_FADE := 0.3        # seconds for an eye light to fade in or out
var _light_pick_t := 0.0
const EYE_LIGHT_RANGE := 4.5
const EYE_LIGHT_REACH := 35.0      # machines further from the camera than this don't get one
var _models: Dictionary = {}       # automaton uid -> Node3D
var _seen_hp: Dictionary = {}      # uid -> hp last frame (to flash on a hit)
var _flash: Dictionary = {}        # uid -> _t when its last hit squash started
const HIT_SQUASH := 0.3            # seconds a hit squash takes to ease out
const HIT_SQUASH_GAP := 1.25       # a new squash at most this often (<= 0.8 Hz: a volley never flickers)
var _sentries: Dictionary = {}     # cell -> Node3D
var _sentry_sig: Dictionary = {}   # cell -> "kind:tier:broken" (rebuild when it changes)
var _sentry_drop: Dictionary = {}  # cell -> seconds since it was put down (drop-in placement: DropInView.pose)
var _pools: Array[MeshInstance3D] = []
var _mites: Array[Node3D] = []   # (Clampers latched on to rats)
var chalk: ChalkPaths                   # the day's routes (one a nest) to the vault
var chalk_view: ChalkView
var _lines: MeshInstance3D
var _night: ColorRect
var _mats: Dictionary = {}
var _day_bg := Color(0.56, 0.78, 0.93)
var _t := 0.0

const NIGHT_TINT := Color(0.34, 0.38, 0.62)
const NIGHT_SKY := Color(0.07, 0.08, 0.18)
const EYE := Color(1.0, 0.32, 0.16)
const MOON := Color(0.72, 0.82, 1.0)          # night: blue-white moonlight
const NIGHT_AMBIENT := Color(0.5, 0.58, 0.9)
const CONFETTI := [Color(0.95, 0.3, 0.45), Color(1.0, 0.82, 0.2), Color(0.3, 0.75, 0.95), Color(0.45, 0.85, 0.4),
	Color(0.75, 0.45, 0.95), Color(1.0, 0.55, 0.2), Color(1.0, 1.0, 1.0)]


func _ready() -> void:
	m.fx.connect(_on_fx)
	# the day's chalk pathing: where tonight's machines will walk
	chalk = ChalkPaths.new(m)
	chalk_view = ChalkView.new(chalk)
	add_child(chalk_view)
	_lines = MeshInstance3D.new()
	_lines.mesh = ImmediateMesh.new()
	_lines.material_override = _mat(Color(0.9, 0.9, 0.95), true)
	add_child(_lines)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_night = ColorRect.new()
	_night.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_night.material = cm
	_night.color = Color.WHITE
	layer.add_child(_night)
	if env != null:
		_day_bg = env.background_color
		_day_amb = env.ambient_light_color
		_day_amb_e = env.ambient_light_energy
		_day_fog = env.fog_light_color
		if env.sky != null and env.sky.sky_material is ShaderMaterial:
			var sky_night: Variant = (env.sky.sky_material as ShaderMaterial).get_shader_parameter("night")
			_day_sky_night = float(sky_night) if sky_night is float or sky_night is int else 0.0   # (unset reads as null)
	if sun != null:
		_day_sun = sun.light_color
		_day_sun_e = sun.light_energy
	# the soft halo round a machine's glowing eyes (added light)
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.albedo_color = Color(1.0, 0.4, 0.2, 0.3)
	_glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_mat.no_depth_test = false
	# every machine's eye halos, and every machine's soft contact blob: one
	# MultiMesh each (one draw call each, not one per machine)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 4
	_halos = _multi(sm, _glow_mat, HALO_CAP)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 10
	disc.rings = 1
	_blobs = _multi(disc, _blob(), BLOB_CAP)


func _multi(mesh: Mesh, mat: Material, cap: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _batch_glows() -> void:
	## Places this frame's eye halos (only close to the camera: see-through
	## spheres cost the most) and contact blobs (not on Potato: BlobShadows
	## already puts one under every machine there).
	var cam := get_viewport().get_camera_3d()
	var eye_at := cam.global_position if cam != null else Vector3.ZERO
	var nh := 0
	var nb := 0
	var want_blobs := not bool(Graphics.profile().get("blobs", false))
	for root: Node3D in _models.values():
		if not is_instance_valid(root) or not root.visible:
			continue
		var d2 := root.global_position.distance_squared_to(eye_at)
		if want_blobs and nb < BLOB_CAP and d2 < BLOB_REACH * BLOB_REACH:
			var r := float(root.get_meta("blob_r", 0.3))
			_blobs.multimesh.set_instance_transform(nb, Transform3D(Basis.from_scale(Vector3(r, 1.0, r)),
					root.global_position + Vector3(0, 0.03, 0)))
			nb += 1
		if d2 > (HALO_REACH + 2.0) * (HALO_REACH + 2.0):
			continue
		for ev: Variant in root.get_meta("eyes", []):
			var e := ev as Node3D
			if nh >= HALO_CAP or not is_instance_valid(e) or not e.is_visible_in_tree():
				continue
			var xf := e.global_transform
			if xf.origin.distance_squared_to(eye_at) > HALO_REACH * HALO_REACH:
				continue
			var r := float(e.get_meta("halo_r", 0.06))
			_halos.multimesh.set_instance_transform(nh, Transform3D(xf.basis * Basis.from_scale(Vector3.ONE * r), xf.origin))
			nh += 1
	_halos.multimesh.visible_instance_count = nh
	_blobs.multimesh.visible_instance_count = nb
	glows_drawn = Vector2i(nh, nb)


func _mat(c: Color, glow := false) -> Material:
	## Paper and card (PaperKit) for the machines; glow: a flat, unlit colour
	## (eyes, shot streaks, tether lines).
	if not glow:
		return PaperKit.mat(c, PaperKit.AUTO, false, 2.5)
	var key := c.to_html() + ("g" if glow else "")
	if _mats.has(key):
		return _mats[key]
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = c
	if c.a < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = mt
	return mt


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size * (1.5 if c == EYE else 1.0)   # (eyes: a little bigger, so the glow reads)
	mi.mesh = b
	mi.material_override = PaperKit.mat(c, PaperKit.AUTO, true, 2.5)   # (cut card edges)
	if c == EYE:
		# glowing eyes: a flat bright colour the light doesn't touch, and a halo
		mi.material_override = _mat(EYE, true)
		mi.add_to_group("mm_eye")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("halo_r", maxf(size.x, size.y) * 1.25)   # (its halo: one shared MultiMesh, _batch_glows)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = h
	cy.radial_segments = 10
	mi.mesh = cy
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- models

const LOOK := {
	# body colour, plate colour, metal, scale, kind of body
	"hound": [Color(0.50, 0.42, 0.36), Color(0.36, 0.30, 0.27), Color(0.62, 0.62, 0.66), 1.0, "dog"],
	"pouncer": [Color(0.86, 0.48, 0.20), Color(0.60, 0.30, 0.14), Color(0.70, 0.70, 0.74), 0.95, "cat"],
	"cheese_fox": [Color(0.90, 0.50, 0.20), Color(0.96, 0.90, 0.80), Color(0.60, 0.60, 0.62), 1.0, "fox"],
	"clamper": [Color(0.12, 0.12, 0.14), Color(0.22, 0.22, 0.26), Color(0.82, 0.82, 0.86), 1.0, "clip"],
	"inkling": [Color(0.86, 0.82, 0.70), Color(0.30, 0.36, 0.52), Color(0.76, 0.70, 0.40), 1.0, "scorpion"],
	"staplejaw": [Color(0.92, 0.56, 0.18), Color(0.16, 0.14, 0.14), Color(0.80, 0.80, 0.84), 1.25, "tiger"],
	"rhino": [Color(0.56, 0.60, 0.66), Color(0.40, 0.42, 0.48), Color(0.60, 0.40, 0.24), 1.3, "rhino"],
	"clock_rat": [Color(0.56, 0.52, 0.54), Color(0.86, 0.56, 0.6), Color(0.74, 0.62, 0.32), 0.95, "rat"],
	"iron_tom": [Color(0.62, 0.34, 0.18), Color(0.40, 0.38, 0.40), Color(0.80, 0.70, 0.30), 2.1, "cat"],
	"shredder": [Color(0.78, 0.76, 0.70), Color(0.34, 0.34, 0.38), Color(0.76, 0.76, 0.80), 1.6, "shredder"],
}

const PAPER := Color(0.97, 0.96, 0.92)
const BRASS := Color(0.86, 0.66, 0.3)
const TAPE := Color(0.93, 0.88, 0.72)
const INK := Color(0.12, 0.16, 0.42)


func _leg(rig: Node3D, pos: Vector3, size: Vector3, col: Color, foot: Vector3, foot_col: Color, legs: Array[Node3D], rot := Vector3.ZERO) -> Node3D:
	## A swinging leg (the walk animation rocks it), with an optional foot.
	var leg := Node3D.new()
	leg.position = pos
	leg.rotation = rot
	rig.add_child(leg)
	_box(leg, size, Vector3(0, -size.y * 0.5, 0), col)
	if foot != Vector3.ZERO:
		_box(leg, foot, Vector3(0, -size.y, -0.02), foot_col)
	legs.append(leg)
	return leg


func _wind_key(rig: Node3D, pos: Vector3) -> void:
	## A brass wind-up key standing out of a machine's back (STYLE_GUIDE: every
	## machine is a wind-up toy). Boxes only, so it merges into one mesh; it
	## turns slowly, and fast while the machine winds up or charges. Skipped
	## on Potato.
	if Graphics.fx() < 1.0:
		return
	var key := Node3D.new()
	key.name = "WindKey"
	key.position = pos
	rig.add_child(key)
	_box(key, Vector3(0.035, 0.12, 0.035), Vector3(0, 0.06, 0), BRASS.darkened(0.15))   # the shaft
	for sx in [-1.0, 1.0]:
		_box(key, Vector3(0.1, 0.1, 0.025), Vector3(sx * 0.06, 0.16, 0), BRASS)            # the bow
	_box(key, Vector3(0.05, 0.05, 0.03), Vector3(0, 0.14, 0), BRASS.darkened(0.25))


func _build(a: Automaton) -> Node3D:
	var look: Array = LOOK.get(a.kind, LOOK["hound"])
	var body: Color = look[0]
	var plate: Color = look[1]
	var metal: Color = look[2]
	var sc: float = look[3]
	var shape := String(look[4])
	var root := Node3D.new()
	root.set_meta("kind", a.kind)
	var rig := Node3D.new()
	rig.name = "Rig"
	rig.scale = Vector3.ONE * sc
	root.add_child(rig)
	var legs: Array[Node3D] = []
	match shape:
		"cat", "dog", "fox", "rat", "tiger", "rhino":
			var long := float({"dog": 0.62, "rat": 0.5, "tiger": 0.66, "rhino": 0.72}.get(shape, 0.56))
			var wide := 0.46 if shape == "rhino" else (0.38 if shape == "tiger" else 0.34)
			var tall := 0.34 if shape == "rhino" else 0.26
			_box(rig, Vector3(wide, tall, long), Vector3(0, 0.38 + (tall - 0.26) * 0.5, 0), body)
			if shape == "tiger":
				for i in 4:   # paper stripes
					_box(rig, Vector3(wide + 0.02, 0.06, 0.05), Vector3(0, 0.5, -long * 0.36 + i * long * 0.24), plate, Vector3(0, 0, 0.15 * (i % 2 * 2 - 1)))
			elif shape == "rhino":
				_box(rig, Vector3(wide + 0.04, 0.1, long * 0.8), Vector3(0, 0.6, 0), plate)          # a folded armour hide
				_box(rig, Vector3(wide * 0.9, 0.05, 0.05), Vector3(0, 0.66, -long * 0.2), plate.darkened(0.2))
				_box(rig, Vector3(wide * 0.9, 0.05, 0.05), Vector3(0, 0.66, long * 0.2), plate.darkened(0.2))
			else:
				_box(rig, Vector3(wide + 0.02, 0.08, long * 0.7), Vector3(0, 0.53, 0), plate)       # armour plate
			_cyl(rig, 0.07, 0.04, Vector3(wide * 0.5 + 0.02, 0.4, 0.05), metal if shape != "rhino" else body.darkened(0.3), Vector3(0, 0, PI / 2))  # a gear on the flank
			if shape != "tiger" and shape != "rhino":
				_box(rig, Vector3(wide + 0.035, tall + 0.03, 0.07), Vector3(0, 0.38, long * 0.22), TAPE)   # a masking-tape seam round the body
			if a.kind != "clock_rat":
				_wind_key(rig, Vector3(0, (0.65 if shape == "rhino" else 0.57), long * 0.18))
			var head := Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 0.56 if shape != "rhino" else 0.5, -long * 0.55)
			rig.add_child(head)
			var hw := 0.34 if shape == "tiger" or shape == "rhino" else 0.3
			_box(head, Vector3(hw, 0.24, 0.26), Vector3.ZERO, body)
			match shape:
				"tiger":
					# the jaws of a staple remover: two hinged plates, each with a pair of fangs
					var jaw := Node3D.new()
					jaw.name = "Jaw"
					jaw.position = Vector3(0, 0.0, -0.1)
					head.add_child(jaw)
					_box(jaw, Vector3(0.26, 0.05, 0.22), Vector3(0, 0.02, -0.1), metal)
					_box(head, Vector3(0.26, 0.05, 0.22), Vector3(0, -0.1, -0.2), metal)
					for sx in [-0.08, 0.08]:
						_box(jaw, Vector3(0.04, 0.09, 0.03), Vector3(sx, -0.03, -0.2), PAPER, Vector3(-0.3, 0, 0))
						_box(head, Vector3(0.04, 0.09, 0.03), Vector3(sx, -0.05, -0.3), PAPER, Vector3(0.3, 0, 0))
					_box(head, Vector3(0.3, 0.04, 0.04), Vector3(0, -0.12, -0.08), Color(0.8, 0.15, 0.12))   # the red grip
				"rhino":
					var horn := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = 0.0
					cm.bottom_radius = 0.08
					cm.height = 0.3
					cm.radial_segments = 6
					horn.mesh = cm
					horn.material_override = _mat(PAPER)
					horn.rotation = Vector3(-0.5, 0, 0)
					horn.position = Vector3(0, 0.1, -0.22)
					head.add_child(horn)
					_box(head, Vector3(0.22, 0.14, 0.12), Vector3(0, -0.04, -0.18), plate)
				_:
					var snout := 0.16 if shape == "fox" or shape == "rat" else (0.12 if shape == "dog" else 0.08)
					_box(head, Vector3(0.16, 0.12, snout), Vector3(0, -0.04, -0.13 - snout * 0.5), plate if shape == "fox" else body.darkened(0.15))
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.05, 0.05, 0.02), Vector3(sx * (0.09 if hw > 0.3 else 0.07), 0.05, -0.135), EYE)   # glowing eyes
				if shape == "rat":
					_box(head, Vector3(0.13, 0.13, 0.03), Vector3(sx * 0.13, 0.15, 0.04), plate, Vector3(0, 0, -sx * 0.3))   # big round tin ears
				elif shape == "dog":
					_box(head, Vector3(0.06, 0.14, 0.08), Vector3(sx * 0.15, 0.02, 0.0), plate, Vector3(0, 0, sx * 0.4))   # floppy ears
				elif shape == "rhino":
					_box(head, Vector3(0.06, 0.1, 0.03), Vector3(sx * 0.14, 0.15, 0.06), plate, Vector3(0, 0, -sx * 0.4))   # little ears
				else:
					_box(head, Vector3(0.08, 0.14, 0.04), Vector3(sx * 0.1, 0.17, 0.02), plate if shape != "tiger" else body, Vector3(0, 0, -sx * 0.2))   # pointed ears
			if a.kind == "iron_tom":
				for i in 3:
					_box(head, Vector3(0.05, 0.1, 0.05), Vector3(-0.08 + i * 0.08, 0.2, 0), Color(0.96, 0.78, 0.2))   # a crown
				for sx in [-1.0, 1.0]:
					_box(rig, Vector3(0.04, 0.04, 0.12), Vector3(sx * 0.12, 0.08, -long * 0.5 - 0.06), metal)   # claws
			if a.kind == "clock_rat":
				_box(head, Vector3(0.06, 0.06, 0.04), Vector3(0, -0.04, -0.29), plate)   # pink nose
				_box(rig, Vector3(0.26, 0.2, 0.2), Vector3(0, 0.6, 0.06), Color(0.55, 0.38, 0.22))   # a hod of dirt on its back
				_box(rig, Vector3(0.22, 0.06, 0.16), Vector3(0, 0.73, 0.06), Color(0.42, 0.29, 0.17))
				var key := Node3D.new()   # the wind-up key in its side
				key.name = "Key"
				key.position = Vector3(0, 0.48, 0.2)
				rig.add_child(key)
				_cyl(key, 0.02, 0.2, Vector3(0.24, 0, 0), metal, Vector3(0, 0, PI / 2))
				_box(key, Vector3(0.03, 0.16, 0.08), Vector3(0.34, 0.06, 0), metal)
				_box(key, Vector3(0.03, 0.16, 0.08), Vector3(0.34, -0.06, 0), metal)
				for sx in [-1.0, 1.0]:
					_box(rig, Vector3(0.03, 0.03, 0.1), Vector3(sx * 0.1, 0.06, -long * 0.5 - 0.05), metal)   # digging claws
			# the tail
			var tail := Node3D.new()
			tail.name = "Tail"
			tail.position = Vector3(0, 0.46, long * 0.5)
			rig.add_child(tail)
			var tlen := float({"rat": 0.5, "dog": 0.18, "rhino": 0.14, "tiger": 0.4}.get(shape, 0.34))
			if a.kind == "pouncer":
				for i in 6:   # a coiled spring
					_cyl(tail, 0.055, 0.025, Vector3(0, 0.03 + i * 0.045, 0.04 + i * 0.05), metal, Vector3(0.9, 0, 0))
				_box(tail, Vector3(0.07, 0.07, 0.07), Vector3(0, 0.32, 0.34), body)
			else:
				_cyl(tail, 0.06 if shape == "fox" else 0.03, tlen, Vector3(0, 0.08, tlen * 0.45), metal if shape == "cat" else body, Vector3(0.9, 0, 0))
			var lx := wide * 0.38
			var lsize := Vector3(0.12, 0.3, 0.12) if shape == "rhino" else Vector3(0.08, 0.3, 0.08)
			for x in [-lx, lx]:
				for lz in [-long * 0.32, long * 0.32]:
					if shape == "rhino":
						# rubber-stamp legs: a wooden handle, a black base, red rubber underneath
						var leg := _leg(rig, Vector3(x, 0.3, lz), lsize, metal, Vector3(0.2, 0.06, 0.2), Color(0.1, 0.1, 0.12), legs)
						_box(leg, Vector3(0.18, 0.02, 0.18), Vector3(0, -0.34, -0.02), Color(0.86, 0.14, 0.12))
					else:
						_leg(rig, Vector3(x, 0.3, lz), lsize, body.darkened(0.12), Vector3(0.1, 0.05, 0.12), metal, legs)
		"clip":
			# a binder clip: two black steel jaws in an A, with silver wire handles
			_box(rig, Vector3(0.26, 0.04, 0.24), Vector3(0, 0.08, 0), body)
			for sx in [-1.0, 1.0]:
				_box(rig, Vector3(0.03, 0.22, 0.24), Vector3(sx * 0.09, 0.18, 0), plate, Vector3(0, 0, sx * 0.35))
			var head := Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 0.28, 0)
			rig.add_child(head)
			_box(head, Vector3(0.08, 0.04, 0.24), Vector3.ZERO, body)
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.015, 0.2, 0.015), Vector3(sx * 0.1, 0.08, -0.08), metal, Vector3(0, 0, sx * 0.6))
				_box(head, Vector3(0.015, 0.2, 0.015), Vector3(sx * 0.1, 0.08, 0.08), metal, Vector3(0, 0, sx * 0.6))
				_box(head, Vector3(0.015, 0.015, 0.18), Vector3(sx * 0.16, 0.17, 0), metal)
				_box(rig, Vector3(0.04, 0.04, 0.02), Vector3(sx * 0.05, 0.16, -0.125), EYE)
				for k in 2:
					_leg(rig, Vector3(sx * 0.12, 0.08, -0.06 + k * 0.12), Vector3(0.025, 0.1, 0.025), metal, Vector3.ZERO, metal, legs, Vector3(0, 0, sx * 0.8))
		"scorpion":
			# a paper scorpion: flat folded body, pincers, an ink sac and a pen for a sting
			_box(rig, Vector3(0.36, 0.14, 0.46), Vector3(0, 0.22, 0), body)
			_box(rig, Vector3(0.3, 0.04, 0.36), Vector3(0, 0.31, 0), body.darkened(0.12))
			var head := Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 0.24, -0.28)
			rig.add_child(head)
			_box(head, Vector3(0.24, 0.12, 0.14), Vector3.ZERO, body)
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.04, 0.04, 0.02), Vector3(sx * 0.06, 0.04, -0.075), EYE)
				_box(head, Vector3(0.05, 0.05, 0.2), Vector3(sx * 0.16, -0.02, -0.12), body.darkened(0.1), Vector3(0, sx * 0.3, 0))   # arms
				_box(head, Vector3(0.1, 0.06, 0.1), Vector3(sx * 0.22, -0.02, -0.24), body)                                       # pincers
				_box(head, Vector3(0.03, 0.05, 0.08), Vector3(sx * 0.18, -0.02, -0.32), body.darkened(0.2))
				for k in 3:
					_leg(rig, Vector3(sx * 0.17, 0.22, -0.12 + k * 0.12), Vector3(0.03, 0.24, 0.03), body.darkened(0.25), Vector3.ZERO, metal, legs, Vector3(0, 0, sx * 0.9))
			var tail := Node3D.new()
			tail.name = "Tail"
			tail.position = Vector3(0, 0.26, 0.22)
			rig.add_child(tail)
			_box(tail, Vector3(0.18, 0.16, 0.16), Vector3(0, 0.02, 0.04), plate)   # the ink sac
			_box(rig, Vector3(0.375, 0.155, 0.06), Vector3(0, 0.22, 0.12), TAPE)   # a tape seam
			_wind_key(rig, Vector3(0, 0.33, -0.06))
			var angs := [0.6, 1.2, 1.9, 2.6]
			var p := Vector3(0, 0.08, 0.08)
			for i in angs.size():
				var ang: float = angs[i]
				var seg_len := 0.12
				var step := Vector3(0, sin(ang) * seg_len, cos(ang) * seg_len)
				_box(tail, Vector3(0.09 - i * 0.01, 0.09 - i * 0.01, seg_len + 0.02), p + step * 0.5, body if i % 2 == 0 else body.darkened(0.15), Vector3(-ang, 0, 0))
				p += step
			# the pen: a barrel and a nib, pointing forward over its back
			_cyl(tail, 0.035, 0.14, p + Vector3(0, 0.02, -0.06), INK, Vector3(PI / 2 + 0.3, 0, 0))
			_box(tail, Vector3(0.03, 0.03, 0.06), p + Vector3(0, -0.01, -0.15), metal, Vector3(0.3, 0, 0))
		"shredder":
			# an office shredder come alive: a bin for a body, the cutting head
			# for a mouth (spinning teeth, strips of paper hanging off it)
			_box(rig, Vector3(0.66, 0.5, 0.5), Vector3(0, 0.42, 0.04), plate)                      # the bin
			_box(rig, Vector3(0.6, 0.06, 0.06), Vector3(0, 0.3, -0.22), plate.darkened(0.2))
			_box(rig, Vector3(0.68, 0.08, 0.52), Vector3(0, 0.56, 0.04), TAPE)   # a masking-tape band round the bin
			_wind_key(rig, Vector3(0, 0.88, 0.2))
			var head := Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 0.78, -0.02)
			rig.add_child(head)
			_box(head, Vector3(0.72, 0.2, 0.56), Vector3.ZERO, body)                                # the cutting head
			_box(head, Vector3(0.5, 0.05, 0.06), Vector3(0, 0.1, -0.06), Color(0.08, 0.08, 0.08))   # the paper slot
			_box(head, Vector3(0.14, 0.03, 0.04), Vector3(0.24, 0.11, 0.12), Color(0.3, 0.9, 0.3))  # the power light
			var spin := Node3D.new()
			spin.name = "Spin"
			spin.position = Vector3(0, -0.12, -0.27)
			head.add_child(spin)
			_cyl(spin, 0.06, 0.6, Vector3.ZERO, metal.darkened(0.2), Vector3(0, 0, PI / 2))
			for i in 7:
				_box(spin, Vector3(0.03, 0.17, 0.04), Vector3(-0.27 + i * 0.09, 0, 0), metal, Vector3(i * 0.7, 0, 0))   # cutter teeth
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.08, 0.06, 0.02), Vector3(sx * 0.18, 0.02, -0.285), EYE)
			for i in 6:   # shredded strips hanging out of its mouth
				_box(rig, Vector3(0.04, 0.16 + (i % 3) * 0.06, 0.01), Vector3(-0.2 + i * 0.08, 0.52 - (i % 3) * 0.03, -0.24), PAPER)
			for x in [-0.26, 0.26]:
				for lz in [-0.16, 0.2]:
					_leg(rig, Vector3(x, 0.2, lz), Vector3(0.12, 0.2, 0.14), Color(0.18, 0.18, 0.2), Vector3(0.16, 0.05, 0.18), metal, legs)
	root.set_meta("legs", legs)
	# carried cheese, and a health bar
	var cheese := PicoModels.node(PicoModels.CHEESE, 0.16)
	cheese.position = Vector3(0, 0.9 * sc, 0)
	root.add_child(cheese)
	cheese.name = "Cheese"
	cheese.visible = false
	var bar := Node3D.new()
	bar.name = "Bar"
	bar.position = Vector3(0, 1.0 * sc + 0.2, 0)
	root.add_child(bar)
	_box(bar, Vector3(0.6, 0.06, 0.02), Vector3.ZERO, Color(0.1, 0.1, 0.1))
	var fill := _box(bar, Vector3(0.58, 0.05, 0.03), Vector3.ZERO, Color(0.9, 0.2, 0.15))
	fill.name = "Fill"
	# lighter on the GPU: the box parts of each moving piece merged into one
	# mesh (about 30 draw calls a machine down to about 10), no real shadows
	# (a soft blob under each instead), and not drawn beyond model_range
	var rig_node := root.get_node_or_null("Rig") as Node3D
	if rig_node != null:
		var pieces: Array[Node3D] = [rig_node]
		for piece in rig_node.find_children("*", "Node3D", true, false):
			if not (piece is GeometryInstance3D):
				pieces.append(piece as Node3D)
		for piece in pieces:
			if is_instance_valid(piece):
				_merge_boxes(piece)
	for mi in root.find_children("*", "GeometryInstance3D", true, false):
		var g := mi as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.visibility_range_end <= 0.0 or g.visibility_range_end > model_range:
			g.visibility_range_end = model_range
		g.visibility_range_end_margin = 6.0
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.set_meta("blob_r", maxf(0.2, a.body_r * 1.5))   # (its contact blob: one shared MultiMesh, _batch_glows)
	add_child(root)
	return root


func _merge_boxes(parent: Node3D) -> void:
	## The plain paper boxes and cylinders directly under parent become one
	## mesh (vertex colours, the same paper material; the boxes in a surface
	## with cut card edges, the cylinders in their own without): far fewer
	## draw calls. Eyes (they glow), see-through parts and named parts the
	## animation moves stay apart.
	var boxes: Array[MeshInstance3D] = []
	var cyls: Array[MeshInstance3D] = []
	for c in parent.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.get_child_count() > 0 or mi.is_in_group("mm_eye") \
				or not (mi.material_override is ShaderMaterial) or not String(mi.name).begins_with("@"):
			continue
		var tint: Color = (mi.material_override as ShaderMaterial).get_shader_parameter("tint")
		if tint.a < 0.999:
			continue
		if mi.mesh is BoxMesh:
			boxes.append(mi)
		elif mi.mesh is CylinderMesh:
			cyls.append(mi)
	if boxes.size() + cyls.size() < 2:
		return
	var mesh := ArrayMesh.new()
	for gi in 2:
		var group: Array[MeshInstance3D] = boxes if gi == 0 else cyls
		if group.is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in group:
			_bake_part(st, mi)
			parent.remove_child(mi)
			mi.free()
		st.commit(mesh)
		# (boxes: cut card edges; cylinders: plain, the rim is for box UVs)
		mesh.surface_set_material(mesh.get_surface_count() - 1,
				PaperKit.mat(Color.WHITE, PaperKit.AUTO, gi == 0, 2.5))
	var merged := MeshInstance3D.new()
	merged.name = "Merged"
	merged.mesh = mesh
	merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(merged)


static func _bake_part(st: SurfaceTool, mi: MeshInstance3D) -> void:
	## One part's triangles into st, moved into its parent's space and coloured
	## by its paper tint.
	var tint: Color = (mi.material_override as ShaderMaterial).get_shader_parameter("tint")
	var arr := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var xf := mi.transform
	var nxf := xf.basis.inverse().transposed()   # (normals turn with the part, and stay square to a stretched face)
	for k in idx:
		st.set_color(tint)
		st.set_uv(uvs[k])
		if k < normals.size():
			st.set_normal((nxf * normals[k]).normalized())   # (the Lite and Smooth looks light by them)
		st.add_vertex(xf * verts[k])


func _eye_lights(dt: float, night: float) -> void:
	## The glowing eyes cast real light: a small pool of red-orange lights
	## follows the machines nearest the camera (a light for every machine
	## would cost too much). Stronger at night. A light stays with its machine
	## while that machine is still among the nearest, and when it has to move
	## on it fades out, then fades in on the next one: in a crowd at night a
	## light snapping between machines made them blink in and out of sight.
	while _lights.size() < eye_lights:
		var l := OmniLight3D.new()
		l.light_color = EYE
		l.omni_range = EYE_LIGHT_RANGE
		l.omni_attenuation = 1.6
		l.shadow_enabled = false
		l.distance_fade_enabled = true   # (fades out before it is dropped, and the renderer can skip it early)
		l.distance_fade_begin = EYE_LIGHT_REACH - 6.0
		l.distance_fade_length = 6.0
		l.light_specular = 0.2
		l.visible = false
		add_child(l)
		_lights.append(l)
		_light_for.append(null)
		_light_next.append(null)
		_light_drop.append(false)
		_light_fade.append(0.0)
	while _lights.size() > eye_lights:
		_lights.pop_back().queue_free()
		_light_for.pop_back()
		_light_next.pop_back()
		_light_drop.pop_back()
		_light_fade.pop_back()
	_light_pick_t -= dt
	if _light_pick_t <= 0.0:
		_light_pick_t = 0.25
		_pick_eye_lights()
	var energy := lerpf(0.5, 2.2, night)
	var step := dt / EYE_LIGHT_FADE
	for i in _lights.size():
		# (untyped first: the machine this light follows may have been freed
		# since it was picked - burst, wrecked - and a freed object can't
		# even be assigned to a typed variable)
		var held: Variant = _light_for[i]
		var l := _lights[i]
		var at := Vector3.ZERO
		var lit := false
		if held != null and is_instance_valid(held) and not (held as Node3D).has_meta("eyes_off"):
			var root := held as Node3D
			var count := 0
			for ev: Variant in root.get_meta("eyes", []):
				if is_instance_valid(ev) and (ev as Node3D).is_visible_in_tree():
					at += (ev as Node3D).global_position
					count += 1
			if count > 0:
				lit = true
				# a little in front of the face, so it lights what the machine is looking at
				at = at / count - root.global_transform.basis.z * 0.15
		var leaving := not lit or bool(_light_drop[i])
		_light_fade[i] = clampf(float(_light_fade[i]) + (-step if leaving else step), 0.0, 1.0)
		if leaving and float(_light_fade[i]) <= 0.0:
			# out: on to its next machine (if any), from dark
			var nxt: Variant = _light_next[i]
			_light_for[i] = nxt if nxt != null and is_instance_valid(nxt) else null
			_light_next[i] = null
			_light_drop[i] = false
		if lit:
			l.global_position = at
		l.light_energy = energy * float(_light_fade[i])
		l.visible = lit and float(_light_fade[i]) > 0.0


func _pick_eye_lights() -> void:
	## Which machines the eye lights should be on: the nearest ones with their
	## eyes lit. Lights already on one of them stay; the others are sent on to
	## the rest (they fade there in _eye_lights).
	var near: Array = []
	for r: Variant in _models.values():   # (untyped: a model can be freed this frame - a burst, a wreck)
		if not is_instance_valid(r):
			continue
		var root := r as Node3D
		if root.has_meta("eyes_off") or (root.get_meta("eyes", []) as Array).is_empty():
			continue
		var d := root.global_position.distance_squared_to(_cam_pos)
		if d < EYE_LIGHT_REACH * EYE_LIGHT_REACH:
			near.append([d, root])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var want := {}
	for k in mini(near.size(), _lights.size()):
		want[near[k][1]] = true
	var free: Array[int] = []
	for i in _lights.size():
		var held: Variant = _light_for[i]
		if held != null and is_instance_valid(held) and want.has(held):
			want.erase(held)          # (still wanted where it is)
			_light_next[i] = null
			_light_drop[i] = false
		else:
			free.append(i)
	var rest := want.keys()
	for i in free:
		var held: Variant = _light_for[i]
		var to: Variant = rest.pop_front() if not rest.is_empty() else null
		if held == null or not is_instance_valid(held) or float(_light_fade[i]) <= 0.0:
			_light_for[i] = to         # (dark already: straight there)
			_light_next[i] = null
			_light_drop[i] = false
		else:
			_light_next[i] = to        # (fade out first; null: then stay dark)
			_light_drop[i] = true


func warmup_models() -> Array[Node3D]:
	## One of every machine and sentry, for the shader warm-up (GameSession).
	var out: Array[Node3D] = []
	for kind: String in MenagerieSystem.ROSTER:
		var a := Automaton.new()
		a.kind = kind
		a.body_r = float(MenagerieSystem.ROSTER[kind].get("r", 0.3))
		out.append(_build(a))
		out[-1].name = "Machine %s" % kind
		a.free()
	for kind: String in ["scrap", "glue", "stapler"]:
		for tier in [1, 2, 3]:
			var st := MenagerieSystem.Sentry.new()
			st.kind = kind
			st.tier = tier
			out.append(_sentry_model(st))
			out[-1].name = "Sentry %s %d" % [kind, tier]
	var glass := MeshInstance3D.new()
	glass.mesh = BoxMesh.new()
	glass.material_override = PaperKit.mat(Color(0.6, 0.8, 1.0, 0.5))   # (the see-through paper variant)
	glass.name = "See-through paper"
	out.append(glass)
	return out


func warmup_effects(at: Vector3) -> void:
	_confetti(at)
	_puff(at, Color(0.6, 0.42, 0.26), 4, 1.0, 0.1)


func _blob() -> StandardMaterial3D:
	if _blob_mat == null:
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.28)
	return _blob_mat


func _parts(root: Node3D) -> Dictionary:
	## The model's moving parts, looked up once (not by name every frame).
	if root.has_meta("parts"):
		return root.get_meta("parts")
	var rig := root.get_node("Rig") as Node3D
	var bar := root.get_node("Bar") as Node3D
	var parts := {"rig": rig, "tail": rig.get_node_or_null("Tail"), "jaw": rig.get_node_or_null("Head/Jaw"),
		"spin": rig.get_node_or_null("Head/Spin"), "key": rig.get_node_or_null("Key"), "wkey": rig.get_node_or_null("WindKey"),
		"cheese": root.get_node("Cheese"), "bar": bar, "fill": bar.get_node("Fill"), "legs": root.get_meta("legs", []),
		"scale": float(LOOK.get(String(root.get_meta("kind", "hound")), LOOK["hound"])[3])}
	root.set_meta("parts", parts)
	return parts


func _animate(a: Automaton, root: Node3D, dt: float) -> void:
	root.position = root.position.lerp(a.position, minf(1.0, dt * 14.0)) if root.position.distance_to(a.position) < 3.0 else a.position
	root.rotation.y = lerp_angle(root.rotation.y, a.yaw, minf(1.0, dt * 10.0))
	var parts := _parts(root)
	var rig: Node3D = parts["rig"]
	var near := _cam_pos.distance_squared_to(a.position) < 40.0 * 40.0   # (far off: no fine animation)
	var speed := Vector2(a.vel.x, a.vel.z).length()
	var phase := _t * (6.0 + speed * 2.0) + float(a.uid)
	if near:
		var legs: Array = parts["legs"]
		for i in legs.size():
			var leg := legs[i] as Node3D
			leg.rotation.x = sin(phase + (PI if i % 2 == 0 else 0.0)) * minf(speed * 0.18, 0.7)
		var tail: Node3D = parts["tail"]
		if tail != null:
			tail.rotation.y = sin(_t * 5.0 + a.uid) * 0.4
		var jaw: Node3D = parts["jaw"]
		if jaw != null:
			# (Staplejaw: the jaws prise open as it winds up, and snap shut on the bite)
			var open := 0.7 if a.state == "windup" else (0.0 if a.state == "bite" else 0.12)
			jaw.rotation.x = lerpf(jaw.rotation.x, open, minf(1.0, dt * (30.0 if open == 0.0 else 6.0)))
		var spin: Node3D = parts["spin"]
		if spin != null:
			spin.rotation.x += dt * (26.0 if a.state == "shred" else 8.0)   # (The Shredder's cutters)
		var key: Node3D = parts["key"]
		if key != null:
			key.rotation.x += dt * (WindKeyView.SPIN_MAX if a.state == "windup" else 1.2)   # (the Clockwork Rat's key; never a blur)
		var wkey: Node3D = parts["wkey"]
		if wkey != null:
			wkey.rotation.y += dt * (WindKeyView.SPIN_MAX if a.state == "windup" or a.state == "charge" else 1.2)   # (the brass key on its back)
	# inflated by the Pump Gun: puffs up and wobbles
	var puff := a.pumps / maxf(a.pumps_needed(), 1.0)
	var s := 1.0 + puff * 1.6   # (fully pumped: well over twice its size)
	var wob := sin(_t * 25.0) * 0.07 * puff
	rig.scale = Vector3.ONE * float(parts["scale"]) * Vector3(s + wob, s - wob, s + wob)
	rig.rotation.x = -0.25 if a.state == "charge" else (0.3 if a.state == "leap" else (0.35 if a.state == "winddown" else 0.0))
	rig.rotation.z = sin(_t * 42.0) * 0.14 if a.state == "windup" else 0.0   # (winding up: a rattle)
	if a.state == "winddown" or a.state == "windup" or root.has_meta("eyes_off"):
		# sunrise: the eyes go out (once: nothing here may flicker)
		var lit := a.state != "winddown"
		for e: Node in root.get_meta("eyes", []):
			(e as Node3D).visible = lit
		if a.state == "winddown":
			root.set_meta("eyes_off", true)
		elif root.has_meta("eyes_off"):
			root.remove_meta("eyes_off")
	rig.position.y = -0.15 if a.state == "slam" else 0.0
	var ch: Node3D = parts["cheese"]
	ch.visible = a.cheese > 0
	if a.cheese > 0:
		ch.scale = Vector3(1, 0.6 + 0.4 * a.cheese, 1)   # (a taller stack, the more it grabbed)
	var bar: Node3D = parts["bar"]
	var frac := clampf(a.hp / maxf(a.max_hp, 1.0), 0.0, 1.0)
	bar.visible = frac < 0.999 and near
	if bar.visible:
		var fill: Node3D = parts["fill"]
		fill.scale.x = maxf(frac, 0.01)
		fill.position.x = -0.29 * (1.0 - frac)
		bar.global_rotation = Vector3(0, _cam_yaw, 0)
	# dazed (a bonk, a decoy): a woozy sway and stars circling its head
	var daze := root.get_node_or_null("Daze") as Node3D
	if a.stun > 0.0 and a.state != "winddown":
		if daze == null:
			daze = Node3D.new()
			daze.name = "Daze"
			daze.position = bar.position + Vector3(0, 0.14, 0)
			for i in 3:
				var star := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.09, 0.09, 0.09)
				star.mesh = bm
				star.material_override = _mat(Color(1.0, 0.88, 0.25), true)
				star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				star.position = Vector3(cos(i * TAU / 3.0), 0.0, sin(i * TAU / 3.0)) * 0.28
				star.rotation = Vector3(0.6, 0.0, 0.6)
				daze.add_child(star)
			root.add_child(daze)
		daze.visible = near
		daze.rotation.y += dt * 5.0
		rig.rotation.z = sin(_t * 9.0) * 0.15
	elif daze != null:
		daze.visible = false
	# stapled to the spot: a big steel staple over its back, legs in the ground
	var staple := root.get_node_or_null("Staple") as Node3D
	if a.pinned > 0.0:
		if staple == null:
			staple = Node3D.new()
			staple.name = "Staple"
			var w := a.body_r * 2.2
			var h := a.body_h * 0.7
			var steel := Color(0.86, 0.87, 0.92)
			_box(staple, Vector3(w + 0.1, 0.05, 0.05), Vector3(0, h, 0), steel)
			_box(staple, Vector3(0.05, h, 0.05), Vector3(-w * 0.5, h * 0.5, 0), steel)
			_box(staple, Vector3(0.05, h, 0.05), Vector3(w * 0.5, h * 0.5, 0), steel)
			_no_shadows(staple)
			root.add_child(staple)
		staple.visible = near
	elif staple != null:
		staple.queue_free()
	# hit: a small squash that eases out (no flash; a volley of sentry shots
	# starts at most one squash every HIT_SQUASH_GAP s, so nothing strobes)
	var last: float = _seen_hp.get(a.uid, a.hp)
	if a.hp < last - 0.5 and _t - float(_flash.get(a.uid, -99.0)) >= HIT_SQUASH_GAP:
		_flash[a.uid] = _t
	_seen_hp[a.uid] = a.hp
	var k := hit_squash(_t - float(_flash.get(a.uid, -99.0)))
	if k > 0.0:
		rig.scale *= Vector3(1.0 + 0.06 * k, 1.0 - 0.08 * k, 1.0 + 0.06 * k)


static func hit_squash(since: float) -> float:
	## 1 at the hit, easing smoothly to 0 over HIT_SQUASH s (never oscillates).
	if since < 0.0 or since >= HIT_SQUASH:
		return 0.0
	var k := 1.0 - since / HIT_SQUASH
	return k * k


func _sentry_model(s: MenagerieSystem.Sentry) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(s.cell) + Vector3(0.5, 0, 0.5)
	var broken := s.hp <= 0.0
	# craft-drawer sentries (docs/STYLE_GUIDE.md): a balsa tripod taped to a
	# kraft foot plate, a kraft cardboard post, tin-can barrels
	var wood := Color(0.86, 0.73, 0.5) if not broken else Color(0.36, 0.33, 0.3)
	var kraft := Color(0.71, 0.53, 0.33) if not broken else Color(0.34, 0.3, 0.27)
	var metal := Color(0.74, 0.75, 0.8) if not broken else Color(0.36, 0.36, 0.38)
	var tape := Color(0.94, 0.88, 0.68) if not broken else Color(0.42, 0.4, 0.36)
	_box(root, Vector3(0.86, 0.1, 0.86), Vector3(0, 0.05, 0), kraft).name = "Base"     # foot plate (keeps its shadow)
	for i in 3:
		var ang := TAU * i / 3.0 + 0.5
		var foot := Vector3(cos(ang), 0, sin(ang)) * 0.3
		_box(root, Vector3(0.07, 0.46, 0.07), foot * 0.55 + Vector3(0, 0.32, 0), wood, Vector3(sin(ang) * 0.38, 0, -cos(ang) * 0.38))   # tripod leg
		_box(root, Vector3(0.14, 0.03, 0.14), foot + Vector3(0, 0.11, 0), tape)                          # tape on its foot
	_cyl(root, 0.11, 0.3, Vector3(0, 0.42, 0), kraft)                                 # the post
	_cyl(root, 0.115, 0.05, Vector3(0, 0.5, 0), tape)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.66, 0)
	root.add_child(head)
	if s.kind == "scrap":
		# a desk tape dispenser turned turret: a heavy dark body, a roll of
		# masking tape on its spindle, steel cutter teeth at the front
		var body := Color(0.2, 0.2, 0.23) if not broken else Color(0.18, 0.18, 0.18)
		_box(head, Vector3(0.36, 0.22, 0.44), Vector3(0, -0.02, 0), body)
		_cyl(head, 0.15, 0.2, Vector3(0, 0.12, 0.06), tape, Vector3(0, 0, PI / 2))         # the tape roll
		_cyl(head, 0.07, 0.21, Vector3(0, 0.12, 0.06), Color(0.71, 0.53, 0.33) if not broken else Color(0.34, 0.3, 0.27), Vector3(0, 0, PI / 2))   # its card core
		_box(head, Vector3(0.3, 0.05, 0.03), Vector3(0, 0.1, -0.2), metal)               # cutter teeth
		match s.tier:
			1:
				_cyl(head, 0.06, 0.5, Vector3(0, 0, -0.42), metal, Vector3(PI / 2, 0, 0))
			2:
				for sx in [-0.09, 0.09]:
					_cyl(head, 0.055, 0.54, Vector3(sx, 0, -0.44), metal, Vector3(PI / 2, 0, 0))
				_box(head, Vector3(0.4, 0.06, 0.3), Vector3(0, 0.16, 0), metal)       # armour
			3:
				var drum := Node3D.new()
				drum.name = "Drum"
				drum.position = Vector3(0, 0, -0.3)
				head.add_child(drum)
				for i in 6:
					var ang := TAU * i / 6.0
					_cyl(drum, 0.035, 0.6, Vector3(cos(ang) * 0.09, sin(ang) * 0.09, -0.2), metal, Vector3(PI / 2, 0, 0))
				_box(head, Vector3(0.48, 0.1, 0.46), Vector3(0, 0.18, 0), Color(0.94, 0.76, 0.2))   # industrial yellow
	elif s.kind == "stapler":
		# a desk stapler on the swivel: a dark base, the grey arm hinged up at the
		# back, a red button; more arms and a staple drum as it is upgraded
		var dark := Color(0.22, 0.22, 0.26) if not broken else Color(0.2, 0.2, 0.2)
		var arm := metal if not broken else metal.darkened(0.2)
		_box(head, Vector3(0.3, 0.1, 0.56), Vector3(0, -0.06, 0), dark)
		_box(head, Vector3(0.26, 0.12, 0.5), Vector3(0, 0.08, 0.03), arm, Vector3(-0.3, 0, 0))
		_box(head, Vector3(0.14, 0.06, 0.14), Vector3(0, 0.2, 0.1), Color(0.85, 0.25, 0.2))
		_box(head, Vector3(0.16, 0.03, 0.08), Vector3(0, -0.02, -0.26), Color(0.92, 0.92, 0.96))   # the staple strip showing
		if s.tier >= 2:
			for sx in [-0.17, 0.17]:
				_box(head, Vector3(0.1, 0.07, 0.4), Vector3(sx, 0.02, 0.02), arm, Vector3(-0.3, 0, 0))
		if s.tier >= 3:
			_cyl(head, 0.14, 0.3, Vector3(0, 0.3, -0.05), Color(0.94, 0.76, 0.2), Vector3(0, 0, PI / 2))   # a drum of staples
	else:
		# a school glue bottle on its side: white body, a printed label band,
		# an orange twist nozzle pointing out the front
		var tank := Color(0.96, 0.95, 0.9) if not broken else Color(0.4, 0.38, 0.34)
		var nozzle := Color(0.98, 0.55, 0.18) if not broken else Color(0.4, 0.3, 0.22)
		_cyl(head, 0.16, 0.34, Vector3(0, 0.05, 0.05), tank)
		_cyl(head, 0.165, 0.12, Vector3(0, 0.05, 0.05), Color(0.86, 0.22, 0.2) if not broken else Color(0.3, 0.2, 0.18))   # the label
		_cyl(head, 0.05, 0.36, Vector3(0, 0, -0.26), nozzle, Vector3(PI / 2, 0, 0))
		if s.tier >= 2:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.16
			cm.height = 0.16
			cone.mesh = cm
			cone.material_override = _mat(metal)
			cone.rotation = Vector3(-PI / 2, 0, 0)
			cone.position = Vector3(0, 0, -0.5)
			head.add_child(cone)
		if s.tier >= 3:
			_cyl(head, 0.13, 0.3, Vector3(0.24, 0.02, 0.1), tank.darkened(0.1))
			_cyl(head, 0.13, 0.3, Vector3(-0.24, 0.02, 0.1), tank.darkened(0.1))
	for i in s.tier:
		_box(root, Vector3(0.08, 0.08, 0.02), Vector3(-0.2 + i * 0.12, 0.2, -0.44), Color(1.0, 0.86, 0.3))   # tier pips
	# a handful of draw calls, not 10-20: the plain parts of the post, the
	# head and the drum each become one mesh (no shadow; the crate base keeps one)
	_merge_boxes(root)
	_merge_boxes(head)
	var drum_node := head.get_node_or_null("Drum") as Node3D
	if drum_node != null:
		_merge_boxes(drum_node)
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if g.name != "Base":
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if broken:
		root.rotation.z = 0.25
	add_child(root)
	return root


# ---------------------------------------------------------------- per frame

func _process(dt: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(dt)
	Prof.lap("v.menagerie_view", pt)


func _process_body(dt: float) -> void:
	if m == null or not m.menagerie.live():
		return
	_t += dt
	var mm := m.menagerie
	if mm.on:
		chalk.step(dt)
	# night
	var n := mm.night_amount()
	# moonlight: the sun turns blue-white and dim, the shade goes cool blue, and
	# a light blue wash darkens the painted sky; unlit things (the machines'
	# glowing eyes) stay bright against it
	if mm.on:   # (Free Build's Sandbox has machines but no night: the sky, the light and the music stay as they are)
		_night.color = Color.WHITE.lerp(NIGHT_TINT, n * 0.55)
		# music: Rat Grass Valley and Sprinkle Ring by day, Ratcano Run and Mr Bones for the raids
		var want := 1 if mm.night else 0
		if want != _music_night and not m.over:
			_music_night = want
			if mm.night:
				Sfx.night_music()
			else:
				Sfx.day_music()
		if sun != null:
			sun.light_color = _day_sun.lerp(MOON, n)
			sun.light_energy = lerpf(_day_sun_e, _day_sun_e * 0.45, n)
		if env != null and env.sky != null and env.sky.sky_material is ShaderMaterial:
			(env.sky.sky_material as ShaderMaterial).set_shader_parameter("night", maxf(n, _day_sky_night))   # (the sun gives way to the cheese moon)
		if env != null:
			env.background_color = _day_bg.lerp(NIGHT_SKY, n)
			env.ambient_light_color = _day_amb.lerp(NIGHT_AMBIENT, n)
			_day_amb_e = Graphics.POTATO_AMBIENT if Graphics.far() < 200.0 else Graphics.AMBIENT   # (the quality preset can change mid-match)
			env.ambient_light_energy = lerpf(_day_amb_e, _day_amb_e * 0.7, n)
			env.fog_light_color = _day_fog.lerp(Color(0.32, 0.4, 0.62), n)
	_builds_left = BUILDS_PER_FRAME
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_cam_pos = cam.global_position
		_cam_yaw = cam.global_rotation.y
	_fx_budget = minf(6.0, _fx_budget + dt * 8.0)
	# automatons
	var alive := {}
	for a in mm.autos:
		alive[a.uid] = true
		var held: Variant = _models.get(a.uid)
		var root: Node3D = held as Node3D if is_instance_valid(held) else null
		if root == null:
			if _builds_left <= 0:
				continue   # (a big spawn: the rest are built over the next frames)
			_builds_left -= 1
			root = _build(a)
			var eyes: Array = []
			for e in root.find_children("*", "MeshInstance3D", true, false):
				if e.is_in_group("mm_eye"):
					eyes.append(e)
			root.set_meta("eyes", eyes)
			root.position = a.position
			_models[a.uid] = root
		_animate(a, root, dt)
	_eye_lights(dt, n)
	_batch_glows()
	for uid: int in _models.keys():
		if not alive.has(uid):
			(_models[uid] as Node3D).queue_free()
			_models.erase(uid)
			_seen_hp.erase(uid)
			_flash.erase(uid)
	# sentries
	var cells := {}
	for s: MenagerieSystem.Sentry in mm.sentries.values():
		cells[s.cell] = true
		var sig := "%s:%d:%d" % [s.kind, s.tier, int(s.hp <= 0.0)]
		if _sentry_sig.get(s.cell, "") != sig:
			if _sentries.has(s.cell):
				(_sentries[s.cell] as Node3D).queue_free()
			elif _t > 1.0 and DropInView.enabled():   # (a new one put down mid-match: it drops in)
				_sentry_drop[s.cell] = 0.0
			_sentries[s.cell] = _sentry_model(s)
			_sentry_sig[s.cell] = sig
		var root := _sentries[s.cell] as Node3D
		if _sentry_drop.has(s.cell):
			var st: float = float(_sentry_drop[s.cell]) + dt
			var pz := DropInView.pose(st)
			root.position = Vector3(s.cell) + Vector3(0.5, float(pz[0]), 0.5)
			root.scale = pz[1]
			if st >= DropInView.duration():
				root.scale = Vector3.ONE
				_sentry_drop.erase(s.cell)
			else:
				_sentry_drop[s.cell] = st
		var head := root.get_node("Head") as Node3D
		head.rotation.y = lerp_angle(head.rotation.y, s.yaw, minf(1.0, dt * 12.0))
		head.position.z = 0.06 if s.fired < 0.08 else 0.0       # recoil
		var drum := head.get_node_or_null("Drum") as Node3D
		if drum != null and s.fired < 0.5:
			drum.rotation.z += dt * 30.0
		# jammed: the head droops and sways slowly (never blinks: seizure safety)
		head.rotation.x = lerpf(head.rotation.x, 0.45 + 0.1 * sin(_t * 2.0) if s.jammed > 0.0 else 0.0, minf(1.0, dt * 6.0))
	for c: Vector3i in _sentries.keys():
		if not cells.has(c):
			(_sentries[c] as Node3D).queue_free()
			_sentries.erase(c)
			_sentry_sig.erase(c)
			_sentry_drop.erase(c)
	_draw_pools(mm)
	_draw_mites(mm)
	_draw_tethers(mm)


func _draw_pools(mm: MenagerieSystem) -> void:
	while _pools.size() < mm.glue_pools.size():
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.04
		cm.radial_segments = 16
		mi.mesh = cm
		mi.material_override = _mat(Color(0.98, 0.84, 0.24, 0.7))
		add_child(mi)
		_pools.append(mi)
	for i in _pools.size():
		var on := i < mm.glue_pools.size()
		_pools[i].visible = on
		if on:
			var g: Array = mm.glue_pools[i]
			_pools[i].position = (g[0] as Vector3) + Vector3(0, 0.03, 0)
			_pools[i].scale = Vector3(float(g[1]), 1, float(g[1]))


func _clip_model() -> Node3D:
	## A Clamper latched on to a rat: a small binder clip biting its fur.
	var n := Node3D.new()
	add_child(n)
	_box(n, Vector3(0.12, 0.02, 0.1), Vector3(0, -0.04, 0), Color(0.12, 0.12, 0.14))
	_box(n, Vector3(0.12, 0.09, 0.02), Vector3(0, 0, -0.035), Color(0.16, 0.16, 0.18), Vector3(0.35, 0, 0))
	_box(n, Vector3(0.12, 0.09, 0.02), Vector3(0, 0, 0.035), Color(0.16, 0.16, 0.18), Vector3(-0.35, 0, 0))
	_box(n, Vector3(0.01, 0.1, 0.01), Vector3(-0.04, 0.08, 0), Color(0.82, 0.82, 0.86))
	_box(n, Vector3(0.01, 0.1, 0.01), Vector3(0.04, 0.08, 0), Color(0.82, 0.82, 0.86))
	_box(n, Vector3(0.09, 0.01, 0.01), Vector3(0, 0.13, 0), Color(0.82, 0.82, 0.86))
	_no_shadows(n)
	return n


static func _no_shadows(n: Node) -> void:
	## Tiny parts (a clip, a staple) cast no shadow: nobody can see it, and it
	## saves a draw in the shadow pass.
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _draw_mites(_mm: MenagerieSystem) -> void:
	var want := 0
	for r in m.rats:
		want += r.mites
	while _mites.size() < want:
		_mites.append(_clip_model())
	var k := 0
	for r in m.rats:
		for i in r.mites:
			var ang := _t * 3.0 + TAU * i / maxf(r.mites, 1)
			_mites[k].visible = true
			_mites[k].position = r.draw_pos() + Vector3(cos(ang) * 0.28, 0.3 + 0.12 * sin(_t * 9.0 + i), sin(ang) * 0.28)
			_mites[k].rotation.y = -ang
			k += 1
	for i in range(k, _mites.size()):
		_mites[i].visible = false


func _draw_tethers(mm: MenagerieSystem) -> void:
	var im := _lines.mesh as ImmediateMesh
	im.clear_surfaces()
	if mm.tethers.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for rid: int in mm.tethers:
		var r := m.rat_by_id(rid)
		var a := mm.by_uid(int(mm.tethers[rid]))
		if r == null or a == null:
			continue
		var from := r.draw_pos() + Vector3(0, 0.55, 0)
		var to := a.center()
		var steps := 8
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var sag := Vector3(0, -0.35, 0)
			im.surface_add_vertex(from.lerp(to, t0) + sag * sin(t0 * PI))
			im.surface_add_vertex(from.lerp(to, t1) + sag * sin(t1 * PI))
	im.surface_end()


# ---------------------------------------------------------------- effects and sounds

func _hear(sound: String, pos: Vector3, pitch := 1.0, gain := 0.0) -> void:
	var me := m.rat_by_id(_me_id())
	var from := me.position if me != null else pos
	if _cam_pos != Vector3.ZERO and _cam_pos.distance_to(from) > 12.0:
		from = _cam_pos   # (too far off to be your own view: spectating)
	var d := from.distance_to(pos)
	if d > 32.0:
		return
	Sfx.play(sound, gain - d * 0.6, pitch)


func _me_id() -> int:
	for r in m.rats:
		if r.net_local or (not r.is_bot and r.net_peer == 0):
			return r.id
	return -1


func _puff(pos: Vector3, c: Color, amount := 10, speed := 3.0, size := 0.12) -> void:
	if listener_far(pos):
		return
	var p := CPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := "%s|%.2f" % [c.to_html(), size]
	if not _puff_meshes.has(key):   # (one mesh per colour and size, shared by every puff)
		var b := BoxMesh.new()
		b.size = Vector3.ONE * size
		b.material = _mat(c)
		_puff_meshes[key] = b
	p.mesh = _puff_meshes[key]
	p.amount = Graphics.fx_amount(amount)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.7
	p.spread = 180.0
	p.direction = Vector3.UP
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _confetti(pos: Vector3) -> void:
	## A machine scrapped: a small pop of paper confetti that flutters down.
	if listener_far(pos):
		return
	var p := CPUParticles3D.new()
	if _confetti_mesh == null:   # (built once, shared by every burst)
		_confetti_mesh = QuadMesh.new()
		_confetti_mesh.size = Vector2(0.09, 0.06)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.vertex_color_use_as_albedo = true
		qm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_confetti_mesh.material = qm
		_confetti_ramp = Gradient.new()
		_confetti_ramp.offsets = PackedFloat32Array()
		_confetti_ramp.colors = PackedColorArray()
		for i in CONFETTI.size():
			_confetti_ramp.add_point(float(i) / float(CONFETTI.size() - 1), CONFETTI[i])
		_confetti_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.mesh = _confetti_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = Graphics.fx_amount(46)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 1.8
	p.spread = 180.0
	p.direction = Vector3.UP
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -4.0, 0)          # (paper: falls slowly)
	p.damping_min = 2.0
	p.damping_max = 3.5
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = false
	p.particle_flag_align_y = false
	p.color_initial_ramp = _confetti_ramp
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.2).timeout.connect(p.queue_free)


var _tracer_mesh: BoxMesh


func listener_far(pos: Vector3) -> bool:
	return _cam_pos != Vector3.ZERO and _cam_pos.distance_to(pos) > 60.0


var _tracer_t := {}   # muzzle cell -> when it last drew a streak


func _tracer(a: Vector3, b: Vector3, c: Color) -> void:
	# (a quick gun draws one streak at most every HIT_SQUASH_GAP s, so it never strobes)
	var from := Vector3i(a.floor())
	var last := float(_tracer_t.get(from, -99.0))
	if _t != last and _t - last < HIT_SQUASH_GAP:   # (one volley at several targets: all of it)
		return
	if _tracer_t.size() > 64:
		_tracer_t.clear()
	_tracer_t[from] = _t
	var mi := MeshInstance3D.new()
	if _tracer_mesh == null:   # (one unit-long box, stretched along z per shot)
		_tracer_mesh = BoxMesh.new()
		_tracer_mesh.size = Vector3(0.05, 0.05, 1.0)
	mi.mesh = _tracer_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mat(c, true)
	add_child(mi)
	mi.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
	mi.scale = Vector3(1.0, 1.0, maxf(a.distance_to(b), 0.01))
	get_tree().create_timer(0.07).timeout.connect(mi.queue_free)


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	var pt := Prof.t()   # (dev stutter hunt)
	_on_fx_body(kind, pos, data)
	Prof.lap("fx.mm." + kind if Prof.on else "", pt)


func _on_fx_body(kind: String, pos: Vector3, data: Variant) -> void:
	if not kind.begins_with("mm_"):
		return
	match kind:
		"mm_dusk":
			Sfx.play("mm_dusk", -2.0, 1.0, 0.0)
		"mm_dawn":
			Sfx.play("mm_dawn", -2.0, 1.0, 0.0)
		"mm_spawn":
			# (a big wave: only a few puffs and sounds at once)
			if _fx_budget >= 1.0:
				_fx_budget -= 1.0
				_hear("mm_spawn", pos, 1.0, -4.0)
				_puff(pos + Vector3(0, 0.5, 0), Color(0.5, 0.2, 0.15), 8, 2.5)
		"mm_shot":
			var arr: Array = data
			_tracer(pos, arr[0], Color(1.0, 0.85, 0.4))
			_hear("mm_shot", pos, 0.8 if int(arr[1]) == 3 else 1.0, -8.0)
		"mm_staple":
			var arr: Array = data
			_tracer(pos, arr[0], Color(0.9, 0.91, 0.95))
			_puff(arr[0], Color(0.85, 0.86, 0.9), 4, 1.6, 0.05)
			_hear("mm_shot", pos, 1.5, -10.0)
		"mm_glue":
			var arr: Array = data
			_tracer(pos, arr[0], Color(0.98, 0.84, 0.24))
			_puff(arr[0], Color(0.98, 0.84, 0.24), 8, 2.0)
			_hear("splash", pos, 1.6, -8.0)
		"mm_sweep":
			# an upgraded wrench swing: a ring of grey sparks as wide as its reach
			_puff(pos, Color(0.85, 0.85, 0.9), 10 + int(float(data) * 4.0), 2.0 + float(data) * 2.2, 0.07)
		"mm_blast":
			# an upgraded burst: a wider ring of scrap and smoke
			_puff(pos, Color(0.95, 0.6, 0.25), 14 + int(float(data) * 3.0), float(data) * 2.0, 0.12)
			_puff(pos, Color(0.6, 0.6, 0.64), 10, float(data) * 1.5, 0.1)
		"mm_whack":
			_puff(pos, Color(0.8, 0.8, 0.85), 8, 3.0, 0.08)
			_hear("mm_bonked", pos, 1.15, -2.0)
		"mm_windup":
			_hear("windup", pos, 1.2, -4.0)
			_puff(pos + Vector3(0, 0.3, 0), Color(0.74, 0.62, 0.32), 5, 1.5, 0.06)
		"mm_phase":
			Sfx.play("mm_wave", -4.0, 0.85 if String(data) == "siege" else 1.0, 0.0)
		"mm_low":   # (the vault is nearly empty: heard everywhere)
			Sfx.play("vault_loss", 0.0, 0.8, 0.0)
		"mm_build":
			_puff(pos, Color(0.6, 0.42, 0.26), 8, 2.0, 0.1)
			_hear("block_place", pos, 0.8, -6.0)
		"mm_swing":
			_hear("block_place", pos, 0.6, -10.0)
		"mm_tether":
			_hear("impulse", pos, 1.8, -8.0)
		"mm_pump":
			_hear("mm_pump", pos, 0.8 + float(data) * 0.6, -4.0)   # (higher as it swells)
		"mm_pop":
			_puff(pos, Color(0.7, 0.45, 0.25), 24, 6.0, 0.14)
			_puff(pos, Color(0.66, 0.66, 0.7), 14, 5.0, 0.1)
			_hear("mm_pop", pos, 1.0, 0.0)
		"mm_scrapped":
			_confetti(pos)
			_puff(pos, Color(0.6, 0.4, 0.25), 16, 4.5, 0.12)
			_puff(pos, Color(0.7, 0.7, 0.74), 10, 4.0, 0.08)
			_hear("mm_scrapped", pos, 1.0, -2.0)
		"mm_hurt":
			_puff(pos, Color(1.0, 0.95, 0.9), 6, 2.5, 0.06)
			_hear("mm_hurt", pos, 1.0, -4.0)
		"mm_down":
			_hear("mm_down", pos, 1.0, -2.0)
		"mm_slam":
			_puff(pos, Color(0.6, 0.5, 0.4), 30, 7.0, 0.16)
			_hear("mm_slam", pos, 1.0, 2.0)
		"mm_summon":
			_hear("windup", pos, 1.2, -2.0)
		"mm_steal":
			if MapGenerator.base_zone(0).grow(3.0).has_point(pos):
				Sfx.play("mm_steal", -4.0, 1.0, 0.0)   # (out of the vault: heard everywhere)
			else:
				_hear("mm_steal", pos, 1.0, -2.0)
		"mm_stolen":
			Sfx.play("mm_stolen", -4.0, 1.0, 0.0)   # (heard everywhere: cheese lost for good)
		"mm_ink":
			# an Inkling's squirt of ink: blinds the sentry it lands on
			_tracer(data, pos, INK)
			_puff(pos, INK, 16, 3.0, 0.08)
			_hear("splash", pos, 0.8, -6.0)
		"mm_bite":
			# the Staplejaw's bite: a chunk torn out of a wall
			_puff(pos, Color(0.6, 0.45, 0.3), 14 + 4 * int(data), 4.5, 0.12)
			_puff(pos, PAPER, 6, 3.0, 0.06)
			_hear("mine_scrap", pos, 0.7, 0.0)
		"mm_shred":
			if _fx_budget >= 0.5:
				_fx_budget -= 0.5
				_puff(pos, PAPER, 6 + 3 * mini(int(data), 6), 3.5, 0.06)
				_puff(pos, Color(0.55, 0.42, 0.3), 3 * mini(int(data), 6), 3.0, 0.1)
				_hear("mine_scrap", pos, 1.3, -4.0)
		"mm_debris":
			# The Shredder spits a wad of chewed-up debris at a rat
			_tracer(data, pos, Color(0.6, 0.5, 0.4))
			_puff(pos, PAPER, 10, 3.0, 0.07)
			_hear("block_place", pos, 0.6, -2.0)
		"mm_mite":
			_hear("squeak", pos, 2.0, -6.0)
		"mm_shake":
			_puff(pos, Color(0.82, 0.82, 0.86), 8, 4.0, 0.06)
			_hear("pop", pos, 1.6, -4.0)
		"mm_repair":
			_puff(pos, Color(0.9, 0.9, 0.5), 6, 2.0, 0.06)
			_hear("mm_repair", pos, 1.0, -4.0)
		"mm_upgrade":
			_puff(pos, Color(1.0, 0.85, 0.3), 18, 4.0, 0.08)
			_hear("mm_upgrade", pos, 1.0, -2.0)
		"mm_claw":
			_puff(pos, Color(0.7, 0.7, 0.74), 6, 3.0, 0.06)
			_hear("mine_scrap", pos, 0.8, -4.0)
			if float(data) <= 0.0:   # (wrecked: heard everywhere)
				Sfx.play("mm_scrapped", -2.0, 0.6, 0.0)
		"mm_nest_down":
			_puff(pos + Vector3(0.5, 0.5, 0.5), Color(0.46, 0.2, 0.16), 26, 6.0, 0.16)
			_hear("mm_nest_down", pos, 1.0, 0.0)
		"mm_pump_miss":
			_hear("impulse", pos, 2.4, -14.0)
		"mm_bonked":
			_puff(pos, Color(1.0, 0.95, 0.6), 10, 3.5, 0.07)
			_hear("mm_bonked", pos, 0.9, 0.0)
		"mm_decoyed":
			_puff(pos + Vector3(0, 0.4, 0), Color(1.0, 0.9, 0.4), 10, 2.0, 0.06)
			_hear("mm_decoyed", pos, 1.0, -2.0)


func _exit_tree() -> void:
	if chalk != null:
		chalk.close()
