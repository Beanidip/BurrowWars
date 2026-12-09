extends Node
## The loading screen's diorama: loads a match and shoots each step - the
## first picture (graph paper or the kept preview), the live diorama, the
## hand-over - on every Graphics level; prints the frame times while the
## diorama is live and checks nothing is left over once the game starts.
##   ARENA=<id or empty> GFX=high,medium,low OUT=<dir>
##   JOIN=<port>: join a dedicated server on this machine instead (a late joiner)
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tests/dev/loading_shot.tscn

var out := ""


func _ready() -> void:
	PlayerController.loadouts_on = false
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://loading_shots"
	DirAccess.make_dir_recursive_absolute(out)
	var arena := OS.get_environment("ARENA")
	var levels := OS.get_environment("GFX").split(",", false)
	if levels.is_empty():
		levels = PackedStringArray(["high", "medium", "low"])
	var keep := String(Config.get_value("graphics"))
	for g in levels:
		Config.set_value("graphics", g)
		await _load_once(arena, g)
	Config.set_value("graphics", keep)
	get_tree().quit()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _load_once(arena: String, g: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	var tag := "%s_%s" % [arena if arena != "" else "random", g]
	var join := OS.get_environment("JOIN")
	if join.is_valid_int():
		tag = "online_" + g
		Net.join("127.0.0.1", join.to_int(), {"name": "Late Joiner", "team": 1, "class": "digger"})
	else:
		main.start_match({"mode": "race", "seed": 4242, "goal": 5, "team": 0, "class": "builder", "team_size": 2, "arena": arena, "bot_rest": 999.0})
	for i in 400:   # (a joiner waits for the map first)
		await get_tree().process_frame
		if not join.is_valid_int() and i >= 3 or main.get("session") != null:
			break
	await _shot(tag + "_1_preview")
	var cover: LoadingScreen = null
	var times: Array[float] = []
	var shot_live := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		var s = main.get("session")
		if s != null and s.loading != null and is_instance_valid(s.loading):
			cover = s.loading
		if cover != null and is_instance_valid(cover) and cover.is_live():
			times.append(get_process_delta_time() * 1000.0)
			if not shot_live and times.size() == 12:
				shot_live = true
				await _shot(tag + "_2_diorama")
		if s != null and s.loaded and (cover == null or not is_instance_valid(cover)):
			break
	await _shot(tag + "_3_game")
	var game: Array[float] = []   # (the same frames without the loading screen, to compare)
	for i in 40:
		await get_tree().process_frame
		game.append(get_process_delta_time() * 1000.0)
	game.sort()
	times.sort()
	var med := times[times.size() / 2] if not times.is_empty() else -1.0
	var worst := times[int(times.size() * 0.95)] if not times.is_empty() else -1.0
	var s2 = main.get("session")
	var leftovers := get_tree().root.find_children("TiltShift", "", true, false).size() + get_tree().root.find_children("DioramaCamera", "", true, false).size()
	var cam_ok: bool = s2 != null and get_viewport().get_camera_3d() == s2.ctl.cam
	var hud_ok: bool = s2 != null and s2.hud.visible
	print("LOADING %s: game median %.1f ms; live frames %d, median %.1f ms, 95%% %.1f ms, leftovers %d, player camera %s, hud %s, preview kept %s" % [
		tag, game[game.size() / 2], times.size(), med, worst, leftovers, cam_ok, hud_ok, FileAccess.file_exists(LoadingScreen.preview_path(arena)) if arena != "" else "-"])
	if join.is_valid_int():
		Net.close()
	main.queue_free()
	for i in 10:
		await get_tree().process_frame
