class_name ShaderProbe
extends Node3D
## Shader compile probe: started with `-- --shader-probe`, the game skips the
## menu, draws each of its shaders alone on a box in front of a camera, and
## times the frame where each one first appears. The Compatibility renderer
## compiles a shader the first time it is drawn, so that frame's extra time is
## the compile. Each shader is timed three times, because each is a separate
## compile: its colour pass, its shadow pass (the sun's depth map), and lit by
## a lamp. Godot also keeps compiled shaders in user://shader_cache; the probe
## counts that folder's files before and after, which shows whether the
## graphics driver lets Godot save them (a second run is then much faster).
## The report goes to the log and to user://bench/probe_<date>.txt; the game
## then quits. (Added to find the 20-second loads on AMD's OpenGL driver.)

const SHADER_DIR := "res://assets/shaders"
## The terrain shader as it was before it was made compile-friendly (no
## derivatives inside per-pixel branches): timed next to the current one.
const BEFORE := "res://assets/shaders/probe/terrain_before.gdshader"
const FRAMES := 4                # frames timed per step
const CACHE_DIR := "user://shader_cache"

var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _rows: Array[Dictionary] = []
var _base_ms := 0.0


static func wanted() -> bool:
	## True when started with -- --shader-probe (PowerShell 5.1 can drop the
	## bare "--", so the engine's own arguments are read too).
	return (OS.get_cmdline_user_args() + OS.get_cmdline_args()).has("--shader-probe")


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.6)
	_env.environment = env
	add_child(_env)
	_cam = Camera3D.new()
	_cam.position = Vector3(0, 1.0, 3.0)
	add_child(_cam)
	_cam.look_at(Vector3.ZERO)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(_sun)
	var floor_mesh := MeshInstance3D.new()   # (something for shadows to fall on)
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_mesh.mesh = pm
	floor_mesh.position.y = -0.6
	add_child(floor_mesh)
	_run.call_deferred()


func _run() -> void:
	var files_before := count_cache_files(CACHE_DIR)
	Log.info("shader probe: %d files in the shader cache" % files_before)
	for i in 30:   # (settle: the window, the floor and Godot's own shaders)
		await get_tree().process_frame
	_base_ms = await _median_frame(20)
	Log.info("shader probe: an empty frame takes %.2f ms" % _base_ms)
	await _probe_spatial("standard", null)
	for path in shader_paths():
		await _probe_spatial(path.get_file().get_basename(), load(path))
	if ResourceLoader.exists(BEFORE):
		await _probe_spatial("terrain (before)", load(BEFORE))
	await _probe_sky()
	await _probe_canvas()
	var files_after := count_cache_files(CACHE_DIR)
	var text := report(_rows, _base_ms, files_before, files_after, _system())
	for line in text.split("\n"):
		print(line)
	Log.info("shader probe saved: %s" % save(text))
	get_tree().quit()


static func save(text: String) -> String:
	DirAccess.make_dir_recursive_absolute(VisualBench.DIR)
	var name := "probe_%s.txt" % Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var p := VisualBench.DIR.path_join(name)
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(text)
	f.close()
	return ProjectSettings.globalize_path(p)


static func shader_paths() -> Array[String]:
	## Every spatial shader the game ships, by name.
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(SHADER_DIR):
		if f.ends_with(".gdshader"):
			var p := SHADER_DIR.path_join(f)
			var sh := load(p) as Shader
			if sh != null and sh.get_mode() == Shader.MODE_SPATIAL:
				out.append(p)
	out.sort()
	return out


func _probe_spatial(name: String, shader: Shader) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	if shader != null:
		var m := ShaderMaterial.new()
		m.shader = shader
		mi.material_override = m
	else:
		mi.material_override = StandardMaterial3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var colour := await _time_step()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shadow := await _time_step()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.8, 0.8, 1.0)
	lamp.omni_range = 3.0
	add_child(lamp)
	var lit := await _time_step()
	lamp.queue_free()
	mi.queue_free()
	await get_tree().process_frame
	_rows.append({"name": name, "colour": colour, "shadow": shadow, "lamp": lit})
	Log.info("shader probe: %-22s colour %8.1f ms  shadow %8.1f ms  lamp %8.1f ms" % [name, colour, shadow, lit])


func _probe_sky() -> void:
	var sh := load(SHADER_DIR.path_join("paper_sky.gdshader")) as Shader
	if sh == null:
		return
	var sky := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = sh
	sky.sky_material = m
	_env.environment.sky = sky
	_env.environment.background_mode = Environment.BG_SKY
	var t := await _time_step()
	_env.environment.background_mode = Environment.BG_COLOR
	_rows.append({"name": "paper_sky", "colour": t, "shadow": -1.0, "lamp": -1.0})
	Log.info("shader probe: %-22s %8.1f ms" % ["paper_sky", t])


func _probe_canvas() -> void:
	var sh := load(SHADER_DIR.path_join("tilt_shift_diorama.gdshader")) as Shader
	if sh == null:
		return
	var layer := CanvasLayer.new()
	var rect := ColorRect.new()
	rect.size = Vector2(320, 180)
	var m := ShaderMaterial.new()
	m.shader = sh
	rect.material = m
	layer.add_child(rect)
	add_child(layer)
	var t := await _time_step()
	layer.queue_free()
	_rows.append({"name": "tilt_shift_diorama", "colour": t, "shadow": -1.0, "lamp": -1.0})
	Log.info("shader probe: %-22s %8.1f ms" % ["tilt_shift_diorama", t])


func _time_step() -> float:
	## The slowest of the next few frames, less an ordinary frame: the time
	## the change cost (the compile, when something new is drawn).
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return maxf(0.0, worst - _base_ms)


func _median_frame(n: int) -> float:
	var gaps: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		gaps.append((now - last) / 1000.0)
		last = now
	gaps.sort()
	return gaps[n / 2]


static func count_cache_files(dir: String) -> int:
	## Files under the shader cache folder, all levels (-1: no folder).
	if not DirAccess.dir_exists_absolute(dir):
		return -1
	var n := 0
	var d := DirAccess.open(dir)
	if d == null:
		return -1
	for f in d.get_files():
		n += 1
	for sub in d.get_directories():
		n += maxi(0, count_cache_files(dir.path_join(sub)))
	return n


static func _system() -> String:
	return "%s, %s\n%s (%s)\n%s %s" % [
		OS.get_name(), OS.get_processor_name(),
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
		"%s, %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
		RenderingServer.get_video_adapter_api_version()]


static func report(rows: Array[Dictionary], base_ms: float, before: int, after: int, system := "") -> String:
	var lines: Array[String] = []
	lines.append("Burrow Wars shader compile probe")
	lines.append("================================")
	lines.append("game             Burrow Wars %s, %s" % [
		ProjectSettings.get_setting("application/config/version"), Time.get_datetime_string_from_system(false, true)])
	if system != "":
		lines.append(system)
	lines.append("empty frame      %.2f ms" % base_ms)
	lines.append("shader cache     %d files before, %d after%s" % [before, after,
		"  (the driver let Godot save compiled shaders)" if after > before else
		"  (nothing new saved: already cached, or the driver doesn't allow it)"])
	lines.append("")
	lines.append("First-draw cost of each shader, in ms (the compile; 0 = already compiled)")
	lines.append("%-24s %10s %10s %10s %10s" % ["shader", "colour", "shadow", "lamp", "total"])
	var total := 0.0
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a, b): return _sum(a) > _sum(b))
	for r: Dictionary in sorted:
		var s := _sum(r)
		total += s
		lines.append("%-24s %10s %10s %10s %10.1f" % [r.name, _ms(r.colour), _ms(r.shadow), _ms(r.lamp), s])
	lines.append("%-24s %43.1f" % ["all shaders", total])
	return "\n".join(lines) + "\n"


static func _sum(r: Dictionary) -> float:
	return maxf(0.0, r.colour) + maxf(0.0, r.shadow) + maxf(0.0, r.lamp)


static func _ms(v: float) -> String:
	return "-" if v < 0.0 else "%.1f" % v
