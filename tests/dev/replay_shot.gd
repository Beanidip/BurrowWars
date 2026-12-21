extends Node
## Dev rig: the Ant Farm replay and the highlight reel on the fake 10-minute
## match (MatchRecorder.fake_log), saved to $OUT: replay_start / _mid / _end,
## replay_chalk (a Cheese Express run's
## rainbow chalk trail, close up), reel_card (a title card landing, confetti), reel_clip (a clip mid-way),
## reel_lapse. Run under xvfb with --rendering-driver opengl3; BW_SIZE=WxH
## (default 1280x720; 1280x800 for the Steam Deck).
##   OUT=/tmp/shots xvfb-run -a -s "-screen 0 1280x800x24" godot --rendering-driver opengl3 --path . res://tests/dev/replay_shot.tscn

var out := ""


func _ready() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp"
	var sz := OS.get_environment("BW_SIZE")
	var tag := ""
	if sz != "":
		var p := sz.split("x")
		get_window().size = Vector2i(int(p[0]), int(p[1]))
		get_window().content_scale_size = Vector2i(int(p[0]), int(p[1]))
		tag = "_" + sz
	MatchRecorder.save_files = false
	var log := MatchRecorder.fake_log(10.0, 4242)
	var start := MatchRecorder.start_map(log)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(root)
	var s := ReplayScreen.open(root, log, start)
	await _frames(4)
	await _shot("replay_start" + tag)
	s._on_scrub(300000)
	await _frames(2)
	await _shot("replay_mid" + tag)
	s.farm.focus_on(log.pos_at(1, 300000), 44.0)
	s.farm.snap_view()
	await _frames(2)
	await _shot("replay_zoom" + tag)
	s.farm.whole()
	s.farm.snap_view()
	s._on_scrub(log.duration_ms())
	await _frames(2)
	await _shot("replay_end" + tag)
	# a Cheese Express run half-way, close up: its rainbow chalk trail, the cheese riding the front
	var runs := log.cheese_runs()
	if not runs.is_empty():
		var run: Dictionary = runs[runs.size() / 2]
		var ts: PackedInt32Array = run["t"]
		var mid := (ts[0] + ts[ts.size() - 1]) / 2
		s._on_scrub(mid)
		var pts: PackedVector3Array = run["p"]
		s.farm.focus_on(pts[0].lerp(pts[pts.size() - 1], 0.5), 56.0)
		s.farm.snap_view()
		await _frames(2)
		await _shot("replay_chalk" + tag)
	s.close()
	await _frames(1)
	var r := HighlightReel.play(root, log, start)
	await _wait(0.6)
	await _shot("reel_card" + tag)
	await _wait(HighlightReel.CARD_S + 1.5)
	await _shot("reel_clip" + tag)
	r._i = r.reel.size() - 2
	r._next()
	await _wait(HighlightReel.CARD_S + 2.5)
	await _shot("reel_lapse" + tag)
	print("reel: %d highlights, %.1f s: %s" % [r.reel.size(), HighlightReel.total_seconds(r.reel), ", ".join(r.reel.map(func(e: Dictionary) -> String: return "%s=%s(%s)" % [e["id"], e["name"], e["line"]]))])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
