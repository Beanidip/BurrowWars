class_name BellView
extends Node3D
## The two Vault Alarm Bells: a brass desk bell on a wooden block, a strip
## of team-coloured masking tape round its foot. Shared materials, no
## shadows, no lights; a ring is three beats (plunger down, DING with a
## fading sound ring, the dome wobbles to rest), all slow smooth tweens.

var m: Match
var _bells: Array[Node3D] = []
var _domes: Array[Node3D] = []
var _plungers: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []


static func _mat(c: Color, metal := 0.0, unshaded := false) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.metallic = metal
	mt.roughness = 0.35 if metal > 0.0 else 0.85
	if unshaded:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mt


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func setup(match_: Match) -> void:
	m = match_
	if not m.bells_on():
		return
	m.layout_changed.connect(func() -> void:   # (the level editor moved a base)
		for t in _bells.size():
			_bells[t].position = Match.bell_pos(t))
	var wood := _mat(Color(0.55, 0.36, 0.2))
	var brass := _mat(Color(0.85, 0.66, 0.28), 0.8)
	for t in 2:
		var b := Node3D.new()
		b.position = Match.bell_pos(t)
		add_child(b)
		var base := BoxMesh.new()
		base.size = Vector3(0.7, 0.14, 0.7)
		_mesh(b, base, wood, Vector3(0, 0.07, 0))
		var tape := BoxMesh.new()
		tape.size = Vector3(0.72, 0.05, 0.72)
		_mesh(b, tape, _mat(UiKit.TEAM_TAG[t]), Vector3(0, 0.1, 0))
		var dome := Node3D.new()
		dome.position = Vector3(0, 0.15, 0)
		b.add_child(dome)
		var dm := SphereMesh.new()
		dm.radius = 0.26
		dm.height = 0.26
		dm.is_hemisphere = true
		dm.radial_segments = 16
		dm.rings = 6
		_mesh(dome, dm, brass, Vector3.ZERO)
		var pl := Node3D.new()
		pl.position = Vector3(0, 0.26, 0)
		dome.add_child(pl)
		var stem := CylinderMesh.new()
		stem.top_radius = 0.025
		stem.bottom_radius = 0.025
		stem.height = 0.1
		_mesh(pl, stem, brass, Vector3(0, 0.05, 0))
		var knob := SphereMesh.new()
		knob.radius = 0.05
		knob.height = 0.08
		_mesh(pl, knob, brass, Vector3(0, 0.11, 0))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.42
		ring.outer_radius = 0.48
		var rmi := _mesh(b, ring, _mat(Color(1.0, 0.92, 0.6, 0.0), 0.0, true), Vector3(0, 0.3, 0))
		rmi.visible = false
		_bells.append(b)
		_domes.append(dome)
		_plungers.append(pl)
		_rings.append(rmi)


func ring(team: int, alarm: bool) -> void:
	## Anticipation (plunger down), the pop (DING: a sound ring spreads and
	## fades), the settle (the dome wobbles down to rest).
	if team < 0 or team >= _bells.size():
		return
	var pl := _plungers[team]
	var dome := _domes[team]
	var rmi := _rings[team]
	var tw := create_tween()
	tw.tween_property(pl, "position:y", 0.2, 0.05)
	tw.tween_property(pl, "position:y", 0.26, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var wob := create_tween()
	wob.tween_interval(0.05)
	var amp := 0.22 if alarm else 0.12
	for i in 4:
		wob.tween_property(dome, "rotation:z", amp * (1.0 if i % 2 == 0 else -1.0), 0.09)
		amp *= 0.5
	wob.tween_property(dome, "rotation:z", 0.0, 0.12)
	if not Graphics.trails():   # (Potato: the bell and its wobble, no sound ring)
		return
	rmi.visible = true
	rmi.scale = Vector3.ONE * 0.6
	var mt := rmi.material_override as StandardMaterial3D
	mt.albedo_color.a = 0.7
	var grow := create_tween().set_parallel(true)
	grow.tween_interval(0.05)
	grow.chain().tween_property(rmi, "scale", Vector3.ONE * (4.0 if alarm else 1.8), 0.9).set_ease(Tween.EASE_OUT)
	grow.tween_property(mt, "albedo_color:a", 0.0, 0.9)
	grow.chain().tween_callback(func() -> void: rmi.visible = false)
