class_name PhotoWeather
extends Node3D
## Photo level (docs/PHOTOREALISM.md): the air of each mood, around the camera.
##   rain       fine streaks that stop at roofs and floors (a height-field
##              collider that follows the camera), on moods with "rain"
##   dust       slow bright motes drifting through the light, in rooms
##   lightning  a soft pulse inside the cloud deck every 9-16 s on moods with
##              "lightning": one slow swell and fade (no strobe, see
##              docs/STYLE_GUIDE.md on photosensitivity), never a white frame
## Nothing here exists on the other graphics levels.

var _rain: GPUParticles3D
var _roof: GPUParticlesCollisionHeightField3D
var _dust: GPUParticles3D
var _mood: Dictionary = {}
var _bolt_in := 6.0
var _bolt_t := -1.0
const BOLT_TIME := 1.6


func _quad(size: Vector2, color: Color, add: bool) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if not add else BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:   # (rain: a drop right in front of the lens would be a fat white bar)
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.5
		m.distance_fade_max_distance = 5.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	return q


func _build(mood: Dictionary) -> void:
	for n: Node in [_rain, _roof, _dust]:
		if n != null:
			n.queue_free()
	_rain = null
	_roof = null
	_dust = null
	_mood = mood
	if mood.is_empty():
		PhotoLook.flash(0.0)
		return
	if bool(mood.get("rain", false)):
		_rain = GPUParticles3D.new()
		_rain.amount = 1400
		_rain.lifetime = 0.9
		_rain.preprocess = 1.0
		_rain.visibility_aabb = AABB(Vector3(-20, -30, -20), Vector3(40, 50, 40))
		_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(16, 0.5, 16)
		pm.direction = Vector3(0.06, -1, 0.02)
		pm.spread = 2.0
		pm.initial_velocity_min = 20.0
		pm.initial_velocity_max = 25.0
		pm.gravity = Vector3(0, -6, 0)
		pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
		_rain.process_material = pm
		_rain.draw_pass_1 = _quad(Vector2(0.014, 0.55), Color(0.75, 0.82, 1.0, 0.3), false)
		add_child(_rain)
		_roof = GPUParticlesCollisionHeightField3D.new()
		_roof.size = Vector3(40, 60, 40)
		_roof.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
		_roof.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
		add_child(_roof)
	if float(mood.get("room", 0.0)) > 0.5:
		_dust = GPUParticles3D.new()
		_dust.amount = 160
		_dust.lifetime = 9.0
		_dust.preprocess = 9.0
		_dust.visibility_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 16, 24))
		_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dm := ParticleProcessMaterial.new()
		dm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		dm.emission_box_extents = Vector3(9, 4, 9)
		dm.direction = Vector3(0.3, -0.2, 0.1)
		dm.spread = 180.0
		dm.initial_velocity_min = 0.02
		dm.initial_velocity_max = 0.12
		dm.gravity = Vector3(0, -0.01, 0)
		dm.turbulence_enabled = true
		dm.turbulence_noise_strength = 0.15
		dm.turbulence_noise_scale = 3.0
		dm.scale_min = 0.5
		dm.scale_max = 1.4
		_dust.process_material = dm
		_dust.draw_pass_1 = _quad(Vector2(0.022, 0.022), Color(1.0, 0.9, 0.7, 0.35), true)
		add_child(_dust)


func _process(delta: float) -> void:
	var want: Dictionary = PhotoLook.mood_now if PhotoLook.on() else {}
	if want != _mood:
		_build(want)
	var cam := get_viewport().get_camera_3d()
	if cam == null or _mood.is_empty():
		return
	var at := cam.global_position
	if _rain != null:
		_rain.global_position = at + Vector3(0, 11, 0)
		_roof.global_position = Vector3(roundf(at.x), at.y + 8.0, roundf(at.z))
	if _dust != null:
		_dust.global_position = at + Vector3(0, 1.5, 0)
	if bool(_mood.get("lightning", false)):
		if _bolt_t < 0.0:
			_bolt_in -= delta
			if _bolt_in <= 0.0:
				_bolt_t = 0.0
				_bolt_in = randf_range(9.0, 16.0)
		else:
			_bolt_t += delta
			var k := _bolt_t / BOLT_TIME
			# one slow swell and fade
			PhotoLook.flash(smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.22, 1.0, k)) * 0.55)
			if k >= 1.0:
				_bolt_t = -1.0
				PhotoLook.flash(0.0)
