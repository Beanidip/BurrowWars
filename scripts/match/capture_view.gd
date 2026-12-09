class_name CaptureView
extends Node3D
## Capture the Cheese, presentation only: the two kraft-paper pedestals, the
## Giant Cheese Wheels (a paper-cut wheel with its team's wax rind and
## ribbon), the "x2 PAWS" badge and helper lines while a wheel is hauled, the
## pulsing marker, a confetti trail, and the stalemate spotlight that shows
## through walls. Reads CaptureSystem, never writes it.

var m: Match
var _wheels: Array[Node3D] = []
var _badges: Array[Label3D] = []
var _spots: Array[Node3D] = []
var _trails: Array[CPUParticles3D] = []
var _lines: MeshInstance3D
var _line_mesh: ImmediateMesh
var _pulses: Array[Dictionary] = []   # {"node": MeshInstance3D, "t": seconds}
var _t := 0.0

const WHEEL_R := 0.62
const WHEEL_H := 0.42
const PULSE_LIFE := 0.9


func _ready() -> void:
	for t in 2:
		add_child(_make_pedestal(t))
		var w := _make_wheel(t)
		add_child(w)
		_wheels.append(w)
		var badge := Label3D.new()
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.fixed_size = true
		badge.pixel_size = 0.0016
		badge.font_size = 30
		badge.outline_size = 14
		badge.modulate = UiKit.INK
		badge.outline_modulate = Color(0.99, 0.95, 0.82)
		badge.no_depth_test = true
		badge.visible = false
		add_child(badge)
		_badges.append(badge)
		var spot := _make_spotlight(t)
		spot.visible = false
		add_child(spot)
		_spots.append(spot)
		var trail := _make_trail()
		add_child(trail)
		_trails.append(trail)
	_line_mesh = ImmediateMesh.new()
	_lines = MeshInstance3D.new()
	_lines.mesh = _line_mesh
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.vertex_color_use_as_albedo = true
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lines.material_override = lm
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lines)


func _process(delta: float) -> void:
	_t += delta
	var cap := m.capture
	_line_mesh.clear_surfaces()
	var drew := false
	for t in 2:
		var w: CaptureSystem.Wheel = cap.wheels[t]
		var node := _wheels[t]
		var target := w.pos
		var carrier: Rat = m.rat_by_id(w.carrier) if w.state == CaptureSystem.CARRIED else null
		if carrier != null:
			target = carrier.position + Vector3(0, 1.7, 0)   # (rides the carrier's drawn body: no lag behind it)
			node.position = target
			node.rotation = Vector3(0, carrier.yaw, sin(_t * 6.0) * 0.08)   # a little wobble overhead
		elif w.state == CaptureSystem.LOOSE:
			node.position = node.position.lerp(target, minf(1.0, delta * 14.0)) if node.position.distance_to(target) < 4.0 else target
			node.rotation.x += delta * Vector2(w.vel.x, w.vel.z).length() * 1.6   # (rolling)
		else:
			node.position = target + Vector3(0, sin(_t * 1.6 + t) * 0.05, 0)
			node.rotation = Vector3(0, _t * 0.6, 0)   # (turns slowly on its pedestal)
		# Team Haul badge: x2 PAWS, x3 PAWS...
		var badge := _badges[t]
		var lit := cap.spotlight and w.state != CaptureSystem.HOME
		badge.visible = carrier != null and w.paws >= 2 and not lit   # (in a stalemate the spotlight's label says it)
		if badge.visible:
			badge.text = "x%d PAWS" % w.paws
			badge.position = node.position + Vector3(0, 0.75, 0)
			badge.modulate = UiKit.team_ink(1 - w.team)
		# helper lines from the wheel to each teammate taking some of the weight
		if carrier != null:
			for hid: int in w.helpers:
				var h := m.rat_by_id(hid)
				if h == null:
					continue
				if not drew:
					_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
					drew = true
				var c: Color = UiKit.TEAM[h.team]
				c.a = 0.45 + 0.25 * sin(_t * 8.0 + hid)
				_line_mesh.surface_set_color(c)
				_line_mesh.surface_add_vertex(node.position)
				_line_mesh.surface_add_vertex(h.position + Vector3(0, 0.6, 0))
		# confetti trail while it travels
		_trails[t].position = node.position
		_trails[t].emitting = w.state != CaptureSystem.HOME
		# the stalemate spotlight (through walls) for good
		_spots[t].visible = lit
		if lit:
			_spots[t].position = node.position
			var icon := _spots[t].get_node("Icon") as Label3D
			icon.modulate.a = 0.75 + 0.25 * sin(_t * 5.0)
			var who := "%s WHEEL" % String(Match.TEAM_NAMES[w.team]).to_upper()
			icon.text = who + ("  x%d PAWS" % w.paws if carrier != null and w.paws >= 2 else "")
	if drew:
		_line_mesh.surface_end()
	for i in range(_pulses.size() - 1, -1, -1):
		var p: Dictionary = _pulses[i]
		p["t"] = float(p["t"]) + delta
		var k := float(p["t"]) / PULSE_LIFE
		var n := p["node"] as MeshInstance3D
		if k >= 1.0:
			n.queue_free()
			_pulses.remove_at(i)
			continue
		n.scale = Vector3.ONE * (0.6 + 2.4 * k)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - k)


func pulse(pos: Vector3, team: int) -> void:
	## The carried wheel's marker: a ring that swells and fades, seen through
	## walls (every Config.CTC_PULSE seconds, from the server's fx).
	var ring := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	ring.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.albedo_texture = _ring_tex()
	var c: Color = UiKit.TEAM[team]
	c.a = 0.7
	mat.albedo_color = c
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = pos
	add_child(ring)
	_pulses.append({"node": ring, "t": 0.0})


static var _ring_cache: Texture2D


static func _ring_tex() -> Texture2D:
	if _ring_cache == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.62, 0.78, 0.9, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_ring_cache = tex
	return _ring_cache


# ---------------------------------------------------------------- models

static func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat


func _make_pedestal(team: int) -> Node3D:
	## A kraft-card drum with a team-coloured paper top and a white paper rim.
	var root := Node3D.new()
	root.position = MapGenerator.base_center(team)
	var drum := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.8
	cyl.bottom_radius = 0.9
	cyl.height = 0.6
	cyl.radial_segments = 10   # (faceted, like folded card)
	drum.mesh = cyl
	drum.material_override = _mat(Color(0.74, 0.58, 0.4))
	drum.position = Vector3(0, 0.3, 0)
	root.add_child(drum)
	var top := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.84
	disc.bottom_radius = 0.84
	disc.height = 0.05
	disc.radial_segments = 10
	top.mesh = disc
	top.material_override = _mat(UiKit.TEAM[team])
	top.position = Vector3(0, 0.62, 0)
	root.add_child(top)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 0.9
	ring.rings = 10
	ring.ring_segments = 4
	rim.mesh = ring
	rim.material_override = _mat(Color(0.98, 0.96, 0.9))
	rim.position = Vector3(0, 0.62, 0)
	root.add_child(rim)
	return root


func _make_wheel(team: int) -> Node3D:
	## The Giant Cheese Wheel: a fat paper-cut cylinder of cheese on its side,
	## a wax rind band and a ribbon in the team's colour, and a cut wedge.
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = WHEEL_R
	cyl.bottom_radius = WHEEL_R
	cyl.height = WHEEL_H
	cyl.radial_segments = 14
	body.mesh = cyl
	body.material_override = MatchView.cheese_material()
	body.rotation = Vector3(0, 0, PI * 0.5)   # (stood on its edge, like a wheel)
	root.add_child(body)
	var rind := MeshInstance3D.new()
	var band := CylinderMesh.new()
	band.top_radius = WHEEL_R + 0.02
	band.bottom_radius = WHEEL_R + 0.02
	band.height = WHEEL_H * 0.45
	band.radial_segments = 14
	rind.mesh = band
	var wax := _mat(UiKit.TEAM[team].darkened(0.1))
	wax.roughness = 0.35   # (a waxy sheen)
	rind.material_override = wax
	rind.rotation = body.rotation
	root.add_child(rind)
	var ribbon := MeshInstance3D.new()
	var tie := BoxMesh.new()
	tie.size = Vector3(WHEEL_H + 0.06, 0.12, (WHEEL_R + 0.04) * 2.0)
	ribbon.mesh = tie
	ribbon.material_override = _mat(UiKit.TEAM[team].lightened(0.15))
	root.add_child(ribbon)
	var bow := MeshInstance3D.new()
	var knot := SphereMesh.new()
	knot.radius = 0.11
	knot.height = 0.18
	knot.radial_segments = 6
	knot.rings = 3
	bow.mesh = knot
	bow.material_override = ribbon.material_override
	bow.position = Vector3(0, WHEEL_R + 0.06, 0)
	root.add_child(bow)
	return root


func _make_spotlight(team: int) -> Node3D:
	## Stalemate: a beam of light up from the wheel and a paper icon above it,
	## both drawn through walls.
	var root := Node3D.new()
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.35
	cyl.height = 14.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.no_depth_test = true
	var c: Color = UiKit.TEAM[team]
	c.a = 0.18
	bm.albedo_color = c
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 7.0, 0)
	root.add_child(beam)
	var icon := Label3D.new()
	icon.name = "Icon"
	icon.text = "%s WHEEL" % String(Match.TEAM_NAMES[team]).to_upper()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.fixed_size = true
	icon.pixel_size = 0.0016
	icon.font_size = 28
	icon.outline_size = 14
	icon.modulate = UiKit.team_ink(team)
	icon.outline_modulate = Color(0.99, 0.95, 0.82)
	icon.no_depth_test = true
	icon.position = Vector3(0, 1.4, 0)
	root.add_child(icon)
	return root


func _make_trail() -> CPUParticles3D:
	var trail := CPUParticles3D.new()
	var chip := QuadMesh.new()
	chip.size = Vector2.ONE * 0.14
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.vertex_color_use_as_albedo = true
	cm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	chip.material = cm
	trail.mesh = chip
	trail.amount = 24
	trail.lifetime = 1.0
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	trail.gravity = Vector3(0, -3.0, 0)
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 1.2
	var cg := Gradient.new()
	cg.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	cg.colors = PackedColorArray(MatchView.CONFETTI)
	trail.color_initial_ramp = cg
	trail.emitting = false
	return trail
