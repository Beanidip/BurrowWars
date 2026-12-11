class_name PerfReadout
extends PanelContainer
## A small graph-paper card in the top-left corner (the one free corner of the
## HUD) with the numbers that tell the Graphics levels apart: frames a
## second, frame time, draw calls, objects drawn, real lights on screen,
## shadow casters, the level and its 3D resolution. Off by default; F3 or
## Settings > Video > "Performance readout" turns it on (saved). It reads
## the engine's own monitors twice a second and walks the scene for lights
## and casters once a second, so it costs next to nothing.

const EVERY := 0.5         # seconds between refreshes of the frame numbers
const COUNT_EVERY := 1.0   # seconds between scene walks for lights and casters
const LEVEL_NAMES := {"low": "Potato", "medium": "Smooth", "lite": "Paper Lite", "high": "Papercraft", "photo": "Photo"}

var _text: Label
var _t := 0.0
var _count_t := 0.0
var _lights := 0
var _casters := 0
var _worst := 0.0          # the slowest frame since the last refresh (ms)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.paper("graph", 12, 8))
	_text = UiKit.label("", 13)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)
	position = Vector2(16, 16)
	visible = bool(Config.get_value("perf_readout"))


var _last_us := 0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var gap := (now - _last_us) / 1000.0 if _last_us > 0 else delta * 1000.0
	_last_us = now
	if not visible:
		return
	_worst = maxf(_worst, gap)   # (the real gap: Godot's delta is smoothed and hides long stalls)
	_t -= delta
	_count_t -= delta
	if _count_t <= 0.0:
		_count_t = COUNT_EVERY
		_count_scene()
	if _t > 0.0:
		return
	_t = EVERY
	_text.text = line()
	_worst = 0.0


func line() -> String:
	var fps := Engine.get_frames_per_second()
	var level := String(Config.get_value("graphics"))
	return "%s  %d fps  %.1f ms (worst %.1f)\ndraws %d  objects %d\nlights %d  shadow casters %d\n3D scale %d%%  CPU %.1f ms  physics %.1f ms" % [
		LEVEL_NAMES.get(level, level), int(fps), 1000.0 / maxf(fps, 1.0), _worst,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		_lights, _casters, roundi(Graphics.render_scale() * 100.0),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]


func _count_scene() -> void:
	## Real lights switched on, and meshes that would cast a sun shadow (none
	## when the sun casts no shadows, as on Potato).
	var scene := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	_lights = 0
	var sun_shadows := false
	for n in scene.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l.is_visible_in_tree():
			_lights += 1
			if l is DirectionalLight3D and l.shadow_enabled and l.shadow_opacity > 0.0:
				sun_shadows = true
	_casters = 0
	if sun_shadows:
		for n in scene.find_children("*", "GeometryInstance3D", true, false):
			var g := n as GeometryInstance3D
			if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and g.is_visible_in_tree():
				_casters += 1
