class_name OfficeEventsView
extends Node3D
## What the Office Extras look like (OfficeEvents has the rules):
##  - the Dog Sniff's folded-cardboard dog nose (two dark nostrils, a muzzle
##    going up into the sky) with a soft shadow on the ground that grows while
##    it lowers. It wiggles while it sniffs and recoils after the sneeze.
##  - the Paper Shredder Blizzard's falling strips: one particle node over
##    the whole map for the few seconds of the whirr (fewer on Potato).
## Shared materials, no shadows, no lights; every pulse is slow and smooth.

var m: Match
var _nose: Node3D
var _shadow: MeshInstance3D
var _shadow_mat: StandardMaterial3D
var _strips: CPUParticles3D
var _strip_t := 0.0
var _recoil := 0.0


static func _mat(c: Color, clear := false) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = 0.9
	if clear:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mt


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func setup(match_: Match) -> void:
	m = match_
	_build_for_rules()
	m.rulez_applied.connect(_build_for_rules)   # (the owner can switch either on mid-match)


func _build_for_rules() -> void:
	if m.has_mutator("dog_sniff") and _nose == null:
		_build_nose()
	if m.has_mutator("blizzard") and _strips == null:
		_build_strips()


func _build_nose() -> void:
	## Folded brown card: a wide muzzle, a darker leather nose pad with two
	## nostrils on its underside, and the snout going up out of sight.
	_nose = Node3D.new()
	_nose.visible = false
	add_child(_nose)
	var card := _mat(Color(0.66, 0.47, 0.30))
	var card_dark := _mat(Color(0.52, 0.36, 0.22))
	var leather := _mat(Color(0.16, 0.12, 0.12))
	var hole := _mat(Color(0.04, 0.03, 0.03))
	_box(_nose, Vector3(6.0, 2.4, 5.0), Vector3(0, 1.2, 0), leather)          # the nose pad
	_box(_nose, Vector3(6.4, 0.5, 5.4), Vector3(0, 2.6, 0), leather)          # its rim
	_box(_nose, Vector3(1.3, 0.1, 1.6), Vector3(-1.5, -0.02, 0.4), hole)      # nostrils (underneath)
	_box(_nose, Vector3(1.3, 0.1, 1.6), Vector3(1.5, -0.02, 0.4), hole)
	_box(_nose, Vector3(7.5, 5.0, 7.0), Vector3(0, 5.3, -0.8), card)          # the muzzle
	_box(_nose, Vector3(7.6, 0.3, 7.1), Vector3(0, 4.0, -0.8), card_dark)     # a fold crease
	_box(_nose, Vector3(8.0, 60.0, 8.0), Vector3(0, 37.8, -1.5), card)        # the snout, up into the sky
	_box(_nose, Vector3(8.1, 0.3, 8.1), Vector3(0, 12.0, -1.5), card_dark)
	_shadow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = Config.SNIFF_RADIUS
	disc.bottom_radius = Config.SNIFF_RADIUS
	disc.height = 0.04
	disc.radial_segments = 24
	_shadow.mesh = disc
	_shadow_mat = _mat(Color(0.05, 0.03, 0.08, 0.0), true)
	_shadow.material_override = _shadow_mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.visible = false
	add_child(_shadow)


func _build_strips() -> void:
	_strips = CPUParticles3D.new()
	_strips.emitting = false
	_strips.amount = Graphics.fx_amount(260)
	_strips.lifetime = 3.0
	_strips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_strips.emission_box_extents = Vector3(VoxelWorld.SX * 0.5, 1.0, VoxelWorld.SZ * 0.5)
	_strips.position = Vector3(VoxelWorld.SX * 0.5, VoxelWorld.SY - 4, VoxelWorld.SZ * 0.5)
	_strips.direction = Vector3(0, -1, 0)
	_strips.spread = 12.0
	_strips.gravity = Vector3(0, -3.0, 0)
	_strips.initial_velocity_min = 6.0
	_strips.initial_velocity_max = 10.0
	_strips.angular_velocity_min = -180.0
	_strips.angular_velocity_max = 180.0
	_strips.visibility_aabb = AABB(Vector3(-VoxelWorld.SX, -VoxelWorld.SY, -VoxelWorld.SZ), Vector3(VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ) * 2.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.7)   # a shredded strip
	var mt := _mat(Color(0.97, 0.96, 0.92))
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mt
	_strips.mesh = q
	_strips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SteppedTime.particles(_strips)   # (stop-motion paper: docs/STYLE_GUIDE.md 4b)
	add_child(_strips)


func on_fx(kind: String, pos: Vector3) -> void:
	match kind:
		"blizzard_warn":
			if _strips != null:
				_strips.emitting = true
				_strip_t = Config.BLIZZARD_WARN + 1.5
		"sneeze":
			_recoil = 1.0


func _process(delta: float) -> void:
	if _strips != null and _strip_t > 0.0:
		_strip_t -= delta
		if _strip_t <= 0.0:
			_strips.emitting = false
	if _nose == null:
		return
	var ev := m.office
	var live := ev.phase != OfficeEvents.IDLE
	_nose.visible = live
	_shadow.visible = live
	if not live:
		return
	_recoil = maxf(0.0, _recoil - delta * 2.0)
	var h := ev.nose_height() + _recoil * 3.0
	var wiggle := 0.0
	if ev.phase == OfficeEvents.INHALE:
		wiggle = sin(ev.phase_t * TAU * 0.9) * 0.18   # (a sniffing twitch, under 1 Hz)
	_nose.position = ev.nose + Vector3(0, h + wiggle, 0)
	_nose.scale = Vector3.ONE * (1.0 + wiggle * 0.2)
	_shadow.position = ev.nose + Vector3(0, 0.05, 0)
	var near := clampf(1.0 - (h - Config.SNIFF_LOW) / (Config.SNIFF_HIGH - Config.SNIFF_LOW), 0.0, 1.0)
	_shadow.scale = Vector3(0.3 + near * 0.7, 1.0, 0.3 + near * 0.7)
	_shadow_mat.albedo_color.a = 0.1 + near * 0.35
