class_name FrameRecorder
extends PanelContainer
## The frame recorder: F4 starts and stops it (or Settings > Video > "Record
## every match"). While it runs, a small "REC" card sits in the top-left
## corner; every frame's time is kept, and each hitch is written down with
## what was running in it (the Prof sections: bots, HUD, effects, world
## meshing...), the match events of that frame and the physics ticks it ran.
## On stop (or at the end of the match) it writes a plain-text log to
## user://frame_logs/ - Settings > Video > "Open frame logs" shows the folder
## - with the computer's details, a summary, the hitches and a line a second.
## In the browser build the file downloads instead.

const DIR := "user://frame_logs"
const KEEP_FILES := 20          # older logs are deleted
const SPIKE_MIN_MS := 25.0      # a hitch: slower than this...
const SPIKE_X_MEDIAN := 2.5     # ...and than this many times the recent median frame
const MAX_SPIKES := 400
const MAX_SECONDS := 7200.0     # stops and saves by itself after two hours
const RECENT := 120             # frames the median is taken over
const LEVEL_NAMES := {"low": "Potato", "medium": "Smooth", "lite": "Paper Lite", "high": "Papercraft", "photo": "Photo"}

signal saved(path: String)      # the absolute path of the log just written

var m: Match
var rat: Rat                    # the player's rat (for the judder count)
var settings: Dictionary = {}   # the match settings, for the log's header
var perf: Control               # the F3 card above it (the REC card sits under it when it's shown)
var recording := false
var last_path := ""             # where the last log went (absolute)

var _label: Label
var _t0 := 0                    # usec when recording started
var _last := 0                  # usec at the previous frame
var _frames := PackedFloat32Array()
var _recent := PackedFloat32Array()
var _recent_i := 0
var _spikes: PackedStringArray = []
var _seconds: PackedStringArray = []
var _totals := {}               # Prof section -> usec over the whole recording
var _peaks := {}                # Prof section -> the worst single frame (usec)
var _events := {}               # this frame's match events (kind -> count)
var _phys_last := 0
var _nodes_last := 0
var _drawn_last := Vector3.INF
var _running := 0               # frames with the player's rat running...
var _still := 0                 # ...and drawn standing still on screen anyway
var _sec := {"frames": 0, "sum": 0.0, "worst": 0.0, "ticks": 0, "started": 0.0}
var _label_t := 0.0
var _gpu_sum := 0.0             # the renderer's own timings (ms), summed for the second line
var _cpu_draw_sum := 0.0
var _gpu_all := PackedFloat32Array()


func _ready() -> void:
	process_priority = 1_000_000   # (after every other _process: times the whole frame)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.paper("graph", 10, 6))
	_label = UiKit.label("", 13, Color(0.72, 0.12, 0.1))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	position = Vector2(16, 16)
	visible = false


func match_ready() -> void:
	## The loading screen has gone: start if every match is recorded.
	if bool(Config.get_value("frame_record_auto")) and not recording:
		start()


func toggle() -> void:
	if recording:
		stop()
	else:
		start()


func start() -> void:
	recording = true
	visible = true
	_frames.clear()
	_recent.resize(RECENT)
	_recent.fill(0.0)
	_recent_i = 0
	_spikes.clear()
	_seconds.clear()
	_totals.clear()
	_peaks.clear()
	_events.clear()
	_running = 0
	_still = 0
	_drawn_last = Vector3.INF
	_t0 = Time.get_ticks_usec()
	_last = _t0
	_phys_last = Engine.get_physics_frames()
	_nodes_last = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_sec = {"frames": 0, "sum": 0.0, "worst": 0.0, "ticks": 0, "started": 0.0}
	if m != null and not m.fx.is_connected(_on_fx):
		m.fx.connect(_on_fx)
	_gpu_all.clear()
	_gpu_sum = 0.0
	_cpu_draw_sum = 0.0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)   # (GPU time: is it the card or the CPU?)
	Prof.frame.clear()
	Prof.on = true
	_label_t = 0.0


func stop() -> String:
	## Stop and write the log. Returns its absolute path ("" if nothing was recorded).
	if not recording:
		return ""
	recording = false
	visible = false
	Prof.on = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	if m != null and m.fx.is_connected(_on_fx):
		m.fx.disconnect(_on_fx)
	if _frames.is_empty():
		return ""
	var text := report()
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var name_ := "frames_%s.txt" % stamp
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), name_, "text/plain")
		last_path = name_
	else:
		DirAccess.make_dir_recursive_absolute(DIR)
		var f := FileAccess.open(DIR.path_join(name_), FileAccess.WRITE)
		if f == null:
			Log.warn("frame recorder: could not write %s (%s)" % [name_, error_string(FileAccess.get_open_error())])
			return ""
		f.store_string(text)
		f.close()
		last_path = ProjectSettings.globalize_path(DIR.path_join(name_))
		_prune()
	Log.info("frame log saved: " + last_path)
	saved.emit(last_path)
	return last_path


static func folder() -> String:
	return ProjectSettings.globalize_path(DIR)


func _exit_tree() -> void:
	if recording:
		stop()   # (leaving the match: keep what was recorded)


func _on_fx(kind: String, _pos: Vector3, _data: Variant) -> void:
	_events[kind] = int(_events.get(kind, 0)) + 1


func _process(delta: float) -> void:
	if not recording:
		return
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	var t := (now - _t0) / 1e6
	var ticks := Engine.get_physics_frames() - _phys_last
	_phys_last = Engine.get_physics_frames()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var dn := nodes - _nodes_last
	_nodes_last = nodes
	_frames.append(ms)
	for k: String in Prof.frame:
		var us := int(Prof.frame[k])
		_totals[k] = int(_totals.get(k, 0)) + us
		_peaks[k] = maxi(int(_peaks.get(k, 0)), us)
	_judder(ticks)
	var vp := get_viewport().get_viewport_rid()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_gpu_sum += gpu
	_cpu_draw_sum += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	_gpu_all.append(gpu)
	if ms > SPIKE_MIN_MS and _frames.size() > RECENT and _spikes.size() < MAX_SPIKES:   # (once there is a baseline of recent frames)
		var med := _median_recent()
		if ms > maxf(SPIKE_MIN_MS, med * SPIKE_X_MEDIAN):
			_spikes.append(_spike_line(t, ms, ticks, dn))
	_recent[_recent_i] = ms
	_recent_i = (_recent_i + 1) % RECENT
	_second(t, ms, ticks)
	Prof.frame.clear()
	_events.clear()
	_label_t -= delta
	if _label_t <= 0.0:
		_label_t = 0.5
		_label.text = "● REC %d:%02d  %d hitches  (F4 stops)" % [int(t) / 60, int(t) % 60, _spikes.size()]
		position.y = 16.0 + (perf.size.y + 8.0 if perf != null and is_instance_valid(perf) and perf.visible else 0.0)
	if t > MAX_SECONDS or (m != null and m.over):
		stop()


func _judder(ticks: int) -> void:
	## Frames where the player's rat runs but is drawn where it was last frame.
	if rat == null or not is_instance_valid(rat):
		return
	var sprite := rat.get_node_or_null("Sprite") as Node3D
	if sprite == null:
		return
	var at := sprite.global_position
	var travel := Vector2(at.x - _drawn_last.x, at.z - _drawn_last.z).length() if _drawn_last != Vector3.INF else -1.0
	_drawn_last = at
	if travel >= 0.0 and travel < 3.0 and ticks <= 2 and Vector2(rat.vel.x, rat.vel.z).length() > 2.0:
		_running += 1
		if travel < 0.001:
			_still += 1


func _median_recent() -> float:
	var r := _recent.duplicate()
	r.sort()
	return r[RECENT / 2]


func _spike_line(t: float, ms: float, ticks: int, dn: int) -> String:
	var parts: Array = []
	for k: String in Prof.frame:
		if int(Prof.frame[k]) >= 500:
			parts.append([int(Prof.frame[k]), k])
	parts.sort()
	parts.reverse()
	var top := ""
	for p: Array in parts.slice(0, 6):
		top += " %s %.1f" % [p[1], p[0] / 1000.0]
	var ev := ""
	for k: String in _events:
		ev += " %s%s" % [k, "" if int(_events[k]) == 1 else "x%d" % int(_events[k])]
	var queue := 0
	if m != null and m.world != null:
		queue = m.world._place_queue.size() + m.world._dirty.size()
	return "%8.2f s %7.1f ms  gpu %5.1f  ticks %d  nodes %+d  remesh %d  draws %d |%s |%s" % [t, ms,
		RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), ticks, dn, queue,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		top if top != "" else " -", ev if ev != "" else " -"]


func _second(t: float, ms: float, ticks: int) -> void:
	_sec.frames = int(_sec.frames) + 1
	_sec.sum = float(_sec.sum) + ms
	_sec.worst = maxf(float(_sec.worst), ms)
	_sec.ticks = int(_sec.ticks) + ticks
	if t - float(_sec.started) < 1.0:
		return
	var n := int(_sec.frames)
	_seconds.append("%6d %5d %8.1f %8.1f %7.1f %7.1f %5d %6d %7d %7d %7.1f %6d" % [int(_sec.started), n, float(_sec.sum) / n, float(_sec.worst),
		_cpu_draw_sum / n, _gpu_sum / n, int(_sec.ticks), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		m.rats.size() if m != null else 0])
	_sec = {"frames": 0, "sum": 0.0, "worst": 0.0, "ticks": 0, "started": floorf(t)}
	_gpu_sum = 0.0
	_cpu_draw_sum = 0.0


func report() -> String:
	## The whole log as text.
	var out := PackedStringArray()
	var sorted := _frames.duplicate()
	sorted.sort()
	var n := sorted.size()
	var secs := maxf((_last - _t0) / 1e6, 0.001)
	var over := func(limit: float) -> int:
		var c := 0
		for v in _frames:
			if v > limit:
				c += 1
		return c
	out.append("BURROW WARS FRAME LOG")
	out.append("(send this file as it is; F4 records, Settings > Video > Open frame logs shows the folder)")
	out.append("")
	out.append("== Summary")
	out.append("recorded         %.1f s, %d frames, %.1f fps on average" % [secs, n, n / secs])
	if n > 0:
		out.append("frame time       median %.1f ms   p95 %.1f   p99 %.1f   worst %.1f" % [sorted[n / 2], sorted[int(n * 0.95)], sorted[int(n * 0.99)], sorted[n - 1]])
	out.append("slow frames      over 25 ms: %d   over 33 ms: %d   over 50 ms: %d   over 100 ms: %d" % [over.call(25.0), over.call(33.4), over.call(50.0), over.call(100.0)])
	out.append("hitches          %d (slower than %.0f ms and %.1fx the recent median)%s" % [_spikes.size(), SPIKE_MIN_MS, SPIKE_X_MEDIAN,
		"  (list full)" if _spikes.size() >= MAX_SPIKES else ""])
	var g := _gpu_all.duplicate()
	g.sort()
	if g.size() > 0 and g[g.size() - 1] > 0.0:
		out.append("graphics card    %.1f ms a frame (median; p95 %.1f): %s" % [g[g.size() / 2], g[int(g.size() * 0.95)],
			"the card keeps up, the time goes on the CPU" if g[g.size() / 2] < sorted[n / 2] * 0.6 else "the graphics card is the bottleneck: try a lower Graphics level or 3D resolution"])
	if _running > 0:
		out.append("your rat         running in %d frames; drawn standing still in %d (%.0f%%)" % [_running, _still, 100.0 * _still / _running])
	out.append("")
	out.append("== Computer and settings")
	for line in system_lines():
		out.append(line)
	out.append("")
	out.append("== Where the time went (average per frame, and the worst single frame)")
	var keys := _totals.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(_totals[a]) > int(_totals[b]))
	for k: String in keys:
		if int(_peaks[k]) < 300 and int(_totals[k]) / maxf(n, 1) < 50:
			continue   # (too small to matter)
		out.append("%-24s avg %7.3f ms   worst %7.1f ms" % [k, int(_totals[k]) / 1000.0 / maxf(n, 1), int(_peaks[k]) / 1000.0])
	out.append("(m.* the match's own tick, p.* physics, v.* drawing and HUD, fx.* reactions to match events, sprite.* rat sprites)")
	out.append("")
	out.append("== Hitches (time, frame, graphics card ms, physics ticks that frame, nodes added, chunks waiting, draw calls | biggest sections in ms | match events)")
	if _spikes.is_empty():
		out.append("(none)")
	for s in _spikes:
		out.append(s)
	out.append("")
	out.append("== Every second (start s, frames, avg ms, worst ms, CPU draw ms, graphics card ms, physics ticks, draw calls, objects, nodes, video MB, rats)")
	for s in _seconds:
		out.append(s)
	out.append("")
	out.append("== Recent warnings")
	var warned := 0
	for line in Log.lines:
		if "WARN" in line or "ERROR" in line:
			out.append(line)
			warned += 1
	if warned == 0:
		out.append("(none)")
	return "\n".join(out) + "\n"


func system_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var level := String(Config.get_value("graphics"))
	var screen := DisplayServer.window_get_current_screen() if DisplayServer.get_name() != "headless" else 0
	out.append("game             Burrow Wars %s, %s" % [ProjectSettings.get_setting("application/config/version", "?"),
		Time.get_datetime_string_from_system(false, true)])
	out.append("system           %s %s, %s (%d threads)" % [OS.get_name(), OS.get_version(), OS.get_processor_name(), OS.get_processor_count()])
	out.append("graphics card    %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
	out.append("renderer         %s, %s %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_api_version()])
	var hz := DisplayServer.screen_get_refresh_rate(screen)
	out.append("window           %s, screen %s, %s" % [str(get_viewport().get_visible_rect().size),
		"%.0f Hz" % hz if hz > 0.0 else "refresh rate unknown", ["windowed", "minimized", "maximized", "fullscreen", "exclusive fullscreen"][clampi(DisplayServer.window_get_mode(), 0, 4)]])
	out.append("settings         graphics %s, 3D scale %d%%, v-sync %s, frame limit %s, field of view %d" % [LEVEL_NAMES.get(level, level),
		roundi(Graphics.render_scale() * 100.0), "on" if bool(Config.get_value("vsync")) else "off",
		"none" if Engine.max_fps == 0 else "%d fps" % Engine.max_fps, int(Config.get_value("fov"))])
	if m != null:
		var online := "offline"
		if m.replica:
			online = "online, joined"
		elif multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
			online = "online, hosting"
		var bots := 0
		for r in m.rats:
			if r.is_bot:
				bots += 1
		out.append("match            %s, map %s, seed %s, %d rats (%d bots), %s" % [String(settings.get("mode", "race")),
			String(settings.get("arena", "generated")), str(settings.get("seed", "?")), m.rats.size(), bots, online])
	return out


func _prune() -> void:
	## Keep the newest KEEP_FILES logs.
	var names := Array(DirAccess.get_files_at(DIR)).filter(func(f: String) -> bool: return f.begins_with("frames_") and f.ends_with(".txt"))
	names.sort()   # (the names are dated, so oldest first)
	while names.size() > KEEP_FILES:
		DirAccess.remove_absolute(DIR.path_join(String(names.pop_front())))
