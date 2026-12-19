extends Node
## Screenshots for UI-06 (OUT=dir, BW_SIZE=WxH): the bottom HUD in a
## Menagerie match before and after a respawn (shield, clamp, knocks) and in
## Free Build as the Chisel Maestro (six cheese pips). The pairs should match
## pixel for pixel along the bottom edge.
##
##   OUT=/tmp/shots BW_SIZE=1280x720 xvfb-run -a -s "-screen 0 1280x800x24" \
##     godot --rendering-driver opengl3 --path . res://tests/dev/hud_places_shot.tscn

var out := ""


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func start(main: Node, settings: Dictionary) -> GameSession:
	main.start_match(settings)
	for i in 3600:
		if main.session != null and main.session.loaded and main.find_children("*", "LoadingScreen", true, false).is_empty():
			break
		await get_tree().process_frame
	await frames(30)
	return main.session


func _ready() -> void:
	PlayerController.loadouts_on = false
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var size_env := OS.get_environment("BW_SIZE")
	var tag := size_env if size_env != "" else "default"
	if size_env != "":
		var wh := size_env.split("x")
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	var s := await start(main, {"mode": "menagerie", "seed": 77, "goal": 9999, "team": 0, "class": "digger", "team_size": 1})
	s.ctl.pitch = -0.3
	await frames(10)
	await snap("hud_%s_menagerie_before" % tag)
	s.player.mm_grace = 5.0
	s.player.mites = 2
	s.player.mm_hits = 2
	await frames(10)
	await snap("hud_%s_menagerie_respawn" % tag)
	s.hud._exit()
	await frames(10)
	s = await start(main, {"mode": "free", "seed": 5, "goal": 9999, "team": 0, "class": "maestro", "team_size": 1})
	s.player.carried = 3
	await frames(10)
	await snap("hud_%s_free_build_maestro" % tag)
	get_tree().quit()
