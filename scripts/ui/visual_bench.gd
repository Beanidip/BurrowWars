class_name VisualBench
extends Node
## The visual benchmark: the same match, the same seed and the same three
## camera views every time, measured with every visual switch on and then
## with each one off in turn (VisualSwitches), plus every Graphics level, so
## the cost of each visual feature shows on the player's own hardware.
##
## Start it from the hidden switch panel (Shift+F3 in a match: "Run the
## visual benchmark") or from the command line:
##     BurrowWars.exe -- --bench                  every switch, the current level
##     BurrowWars.exe -- --bench --bench-quick    the levels only (about a minute)
##     ... --bench-level=high --bench-map=<arena id>
## Started from the command line it quits when done. V-Sync and the frame
## limit are off while it measures (then put back), so fps is the machine's
## real headroom. The bots are frozen and the HUD hidden; a paper-break burst
## goes off in front of the camera every 0.2 s so the effects cost counts.
##
## The log goes to user://bench/bench_<date>.txt (Settings > Video > "Open
## frame logs" opens the folder beside it) with the computer's details and,
## for each view and run: average fps, 1% low fps, median and average frame
## ms, the change against all-on, draw calls, primitives, VRAM, texture
## memory and RAM. Each run also prints a "VBENCH" line to the console.

const DIR := "user://bench"
const SETTLE_S := 0.8            # after a change: let shaders, meshes and fps settle
const MEASURE_S := 3.0
const FX_EVERY_S := 0.2
const SETTINGS := {"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 4, "bench": true}
const LEVELS := ["high", "lite", "medium", "low"]

signal finished(path: String)

var session: GameSession
var quick := false               # levels only, no per-switch runs
var quit_after := false
var level_only := ""             # "" = the player's level

var _cam: Camera3D
var _views: Array = []           # [name, eye, target]
var _runs: Array = []            # [view index, level, switch off ("" = none, "*" = all)]
var _results: Array = []         # Dictionaries
var _i := -1
var _phase := 0                  # 0 settle, 1 measure
var _t := 0.0
var _fx_t := 0.0
var _frames := PackedFloat32Array()
var _draws := 0.0
var _prims := 0.0
var _gpu := 0.0
var _gpu_n := 0
var _last_us := 0
var _saved := {}                 # what to put back
var _start_level := ""


static func cmdline() -> Dictionary:
	## {} unless the game was started with -- --bench. Windows PowerShell 5.1
	## can drop a bare "--" on the way to the game, which leaves --bench among
	## the engine's own arguments, so both lists are read.
	return parse_args(OS.get_cmdline_user_args() + OS.get_cmdline_args())


static func parse_args(args: PackedStringArray) -> Dictionary:
	if not args.has("--bench"):
		return {}
	var out := {"quick": args.has("--bench-quick"), "level": "", "map": ""}
	for a: String in args:
		if a.begins_with("--bench-level="):
			out["level"] = a.get_slice("=", 1)
		elif a.begins_with("--bench-map="):
			out["map"] = a.get_slice("=", 1)
	return out


static func match_settings(map := "") -> Dictionary:
	var s := SETTINGS.duplicate()
	if map != "":
		s["arena"] = map
	return s


func _ready() -> void:
	process_priority = 1_000_000
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start_level = String(Config.get_value("graphics"))
	_saved = {"vsync": DisplayServer.window_get_vsync_mode(), "max_fps": Engine.max_fps, "graphics": _start_level}
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	VisualSwitches.reset()
	var m := session.m
	m.bots_paused = true
	if session.hud != null:
		session.hud.hud_hidden = true
	_cam = Camera3D.new()
	_cam.fov = 70.0
	session.add_child(_cam)
	_cam.make_current()
	_pick_views()
	var levels: Array = [level_only] if level_only != "" else [_start_level]
	for vi in _views.size():
		for lv: String in levels:
			_runs.append([vi, lv, ""])
			if not quick:
				for e: Array in VisualSwitches.LIST:
					_runs.append([vi, lv, String(e[0])])
				_runs.append([vi, lv, "*"])
	for lv: String in LEVELS:       # every level, all switches on
		for vi in _views.size():
			_runs.append([vi, lv, ""])
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Log.info("visual benchmark: %d runs, about %d s" % [_runs.size(), roundi(_runs.size() * (SETTLE_S + MEASURE_S))])
	_next()


func _pick_views() -> void:
	## Surface: high over the blue base looking across the map; base: rat
	## height inside the base; tunnel: a cave under the middle of the half.
	var w := session.m.world
	var home := MapGenerator.base_center(0)
	var mid := Vector3(VoxelWorld.SX * 0.5, MapGenerator.GROUND, VoxelWorld.SZ * 0.5)
	_views.append(["surface", home + Vector3(-4, 22, -4), mid])
	var eye := MapGenerator.spawn_point(0) + Vector3(0, 1.6, 0)
	_views.append(["base", eye, eye + (mid - eye).normalized() * 10.0 + Vector3(0, -0.6, 0)])
	var cave := _find_cave(w)
	_views.append(["tunnel", cave, cave + Vector3(6, 0, 6)])


func _find_cave(w: VoxelWorld) -> Vector3:
	## The first open air pocket under the ground, scanning from the middle of
	## blue's half (fixed seed: always the same spot).
	for r in range(0, 40, 2):
		for x: int in [40 + r, 40 - r]:
			for z: int in [40 + r, 40 - r]:
				for y in range(MapGenerator.GROUND - 4, 6, -1):
					var c := Vector3i(x, y, z)
					if w.get_cell(c) == Blocks.AIR and w.get_cell(c + Vector3i.UP) == Blocks.AIR and w.get_cell(c + Vector3i.DOWN) != Blocks.AIR:
						return Vector3(x + 0.5, y + 1.2, z + 0.5)
	return Vector3(40.5, MapGenerator.GROUND - 8, 40.5)


func _next() -> void:
	_i += 1
	if _i >= _runs.size():
		_finish()
		return
	var run: Array = _runs[_i]
	var lv := String(run[1])
	if String(Config.get_value("graphics")) != lv:
		Config.set_value("graphics", lv)   # (GameSession applies it live)
	VisualSwitches.reset()
	var off := String(run[2])
	if off == "*":
		for e: Array in VisualSwitches.LIST:
			VisualSwitches.set_on(String(e[0]), false)
	elif off != "":
		VisualSwitches.set_on(off, false)
	session.apply_graphics()
	var v: Array = _views[int(run[0])]
	_cam.global_position = v[1]
	_cam.look_at(v[2], Vector3.UP)
	_phase = 0
	_t = 0.0


func _process(delta: float) -> void:
	if _i < 0 or _i >= _runs.size():
		return
	_cam.far = session.ctl.cam.far if session.ctl != null and session.ctl.cam != null else Graphics.far()
	_cam.make_current()
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0 if _last_us > 0 else delta * 1000.0
	_last_us = now
	_fx_t += delta
	if _fx_t >= FX_EVERY_S and session._view != null:
		_fx_t = 0.0
		var v: Array = _views[int((_runs[_i] as Array)[0])]
		var p: Vector3 = (v[1] as Vector3).lerp(v[2], 0.35)
		session._view._on_fx("break", Vector3(floorf(p.x), floorf(p.y), floorf(p.z)), Blocks.DIRT)
	_t += delta
	if _phase == 0:
		if _t >= SETTLE_S:
			_phase = 1
			_t = 0.0
			_frames.clear()
			_draws = 0.0
			_prims = 0.0
			_gpu = 0.0
			_gpu_n = 0
		return
	_frames.append(ms)
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if g > 0.0:
		_gpu += g
		_gpu_n += 1
	if _t >= MEASURE_S:
		_record()
		_next()


func _record() -> void:
	var run: Array = _runs[_i]
	var n := maxi(1, _frames.size())
	var sorted := _frames.duplicate()
	sorted.sort()
	var total := 0.0
	for f in _frames:
		total += f
	var worst := 0.0
	var k := maxi(1, ceili(n * 0.01))
	for j in k:
		worst += sorted[sorted.size() - 1 - j]
	worst /= k
	var r := {
		"view": String((_views[int(run[0])] as Array)[0]), "level": String(run[1]), "off": String(run[2]),
		"fps": 1000.0 * n / maxf(total, 0.001), "low1": 1000.0 / maxf(worst, 0.001),
		"ms": total / n, "median": sorted[n / 2] if sorted.size() > 0 else 0.0,
		"gpu": _gpu / _gpu_n if _gpu_n > 0 else -1.0,
		"draws": _draws / n, "prims": _prims / n,
		"vram": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"tex": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"ram": ram_mb(),
	}
	_results.append(r)
	print("VBENCH view=%s level=%s off=%s fps=%.1f low1=%.1f ms=%.2f median=%.2f gpu=%.2f draws=%d prims=%d vram=%.1f tex=%.1f ram=%s" % [
		r.view, r.level, r.off if r.off != "" else "-", r.fps, r.low1, r.ms, r.median, r.gpu, roundi(r.draws), roundi(r.prims), r.vram, r.tex, _mb(r.ram)])


func report() -> String:
	var out := PackedStringArray()
	out.append("Burrow Wars visual benchmark")
	out.append("============================")
	out.append_array(_system())
	out.append("runs             %d views x the switches, %.1f s settle + %.1f s measured each; a paper burst every %.1f s; V-Sync and frame limit off" % [
		_views.size(), SETTLE_S, MEASURE_S, FX_EVERY_S])
	out.append("")
	out.append("Switch costs: each switch turned off on its own (\"saves\" = frame ms saved against all-on; GPU ms where the driver reports it)")
	for v: Array in _views:
		var base := _find(String(v[0]), "", "")
		if base.is_empty():
			continue
		out.append("")
		out.append("-- view: %s, level %s --" % [v[0], base.level])
		out.append("%-48s %8s %8s %8s %8s %8s %7s %7s %8s %8s" % ["run", "avg fps", "1% low", "ms", "saves", "gpu ms", "draws", "-draws", "VRAM MB", "RAM MB"])
		for r: Dictionary in _results:
			if r.view != v[0] or r.level != base.level:
				continue
			if r.off == "" and r != base:
				continue
			var name := "all on" if r.off == "" else ("all switches off" if r.off == "*" else "off: " + VisualSwitches.label(r.off))
			out.append("%-48s %8.1f %8.1f %8.2f %8s %8s %7d %7s %8.1f %8s" % [name.left(48), r.fps, r.low1, r.ms,
				"" if r == base else "%+.2f" % (base.ms - r.ms), "%.2f" % r.gpu if r.gpu >= 0.0 else "-",
				roundi(r.draws), "" if r == base else "%+d" % roundi(base.draws - r.draws), r.vram, _mb(r.ram)])
	out.append("")
	out.append("Graphics levels, every switch on")
	out.append("%-10s %-12s %8s %8s %8s %8s %7s %9s %8s %8s" % ["view", "level", "avg fps", "1% low", "ms", "gpu ms", "draws", "prims", "VRAM MB", "RAM MB"])
	for lv: String in LEVELS:
		for v: Array in _views:
			var r := _find(String(v[0]), lv, "", true)
			if r.is_empty():
				continue
			out.append("%-10s %-12s %8.1f %8.1f %8.2f %8s %7d %9d %8.1f %8s" % [r.view, FrameRecorder.LEVEL_NAMES.get(lv, lv), r.fps, r.low1, r.ms,
				"%.2f" % r.gpu if r.gpu >= 0.0 else "-", roundi(r.draws), roundi(r.prims), r.vram, _mb(r.ram)])
	out.append("")
	out.append("RAM MB is Godot's own count in debug builds and the whole process (resident) in release builds on Linux; \"-\" where neither is available.")
	return "\n".join(out) + "\n"


func _find(view: String, level: String, off: String, last := false) -> Dictionary:
	## The (first, or last) run for a view; level "" = the first run's level.
	var hit := {}
	for r: Dictionary in _results:
		if r.view == view and r.off == off and (level == "" or r.level == level):
			if not last:
				return r
			hit = r
	return hit


func _system() -> PackedStringArray:
	var out := PackedStringArray()
	out.append("game             Burrow Wars %s, %s" % [ProjectSettings.get_setting("application/config/version", "?"), Time.get_datetime_string_from_system(false, true)])
	out.append("system           %s %s, %s (%d threads)" % [OS.get_name(), OS.get_version(), OS.get_processor_name(), OS.get_processor_count()])
	out.append("graphics card    %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
	out.append("renderer         %s, %s %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_api_version()])
	out.append("window           %s, 3D scale %d%%" % [str(get_viewport().get_visible_rect().size), roundi(Graphics.render_scale() * 100.0)])
	out.append("match            race, seed %d, map %s" % [int(SETTINGS.seed), String(session.settings.get("arena", "generated"))])
	return out


func _finish() -> void:
	_i = _runs.size()
	VisualSwitches.reset()
	Config.set_value("graphics", String(_saved.graphics))
	session.apply_graphics()
	DisplayServer.window_set_vsync_mode(int(_saved.vsync))
	Engine.max_fps = int(_saved.max_fps)
	session.m.bots_paused = false
	if session.hud != null:
		session.hud.hud_hidden = false
	if session.ctl != null and session.ctl.cam != null:
		session.ctl.cam.make_current()
	_cam.queue_free()
	var text := report()
	print(text)
	var path := ""
	DirAccess.make_dir_recursive_absolute(DIR)
	var name := "bench_%s.txt" % Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), name, "text/plain")
	else:
		var f := FileAccess.open(DIR.path_join(name), FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
			path = ProjectSettings.globalize_path(DIR.path_join(name))
	Log.info("visual benchmark saved: %s" % path)
	finished.emit(path)
	if quit_after:
		get_tree().quit()
	else:
		queue_free()


## Memory in MB: Godot's static count (debug builds track it; release
## builds report 0), else the process's resident memory on Linux, else -1.
static func ram_mb() -> float:
	var st := Performance.get_monitor(Performance.MEMORY_STATIC)
	if st > 0.0:
		return st / 1048576.0
	if OS.get_name() == "Linux":
		var f := FileAccess.open("/proc/self/status", FileAccess.READ)
		if f:
			for line in f.get_as_text().split("\n"):
				if line.begins_with("VmRSS:"):
					return float(line.substr(6).strip_edges().split(" ")[0]) / 1024.0
	return -1.0


static func _mb(v: float) -> String:
	return "%.1f" % v if v >= 0.0 else "-"
