extends Node
## The creative prototype pass in one rig: a Cluster TNT blast in front of the
## player (tumbling debris, the camera's shake and FOV punch), then a Home Run
## bonk. Saves a few frames to OUT (default /tmp/shots) and prints what the
## camera and the debris ring were doing. Needs a display (xvfb-run works).
##   OUT=/tmp/shots xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tests/dev/juice_shot.tscn

func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _ready() -> void:
	var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": 4242, "goal": 250, "team": 0, "class": "builder", "team_size": 1,
		"mutators": ["cluster_tnt", "home_run"], "moon_cheese": false})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 150:
		await get_tree().process_frame
	var s = main.session
	var m: Match = s.m
	var p: Rat = s.player
	var ctl: PlayerController = s.ctl
	ctl.pitch = -0.28
	var fwd := Vector3(-sin(ctl.yaw), 0, -cos(ctl.yaw))
	var at := p.position + fwd * 6.0
	var c := Vector3i(int(at.x), int(p.position.y) - 1, int(at.z))
	m.world.set_block(c, Blocks.TNT)
	m.tnt[c] = m._tnt_entry(c, p.id)
	for i in 20:
		await get_tree().process_frame
	await _shot(out, "juice_0_before")
	m._explode(c)
	var view: MatchView = s._view
	for f in [3, 9, 20, 45, 100]:
		for i in (f if f == 3 else 8):
			await get_tree().process_frame
		print("frame +%d: trauma %.2f  fov +%.1f  rot %s  debris %d  sticks %d" % [f, ctl.feel.trauma, ctl.feel.fov_add, ctl.feel.rot,
			view.debris.live if view != null else -1, m.dynamite.sticks.size()])
		await _shot(out, "juice_%d_blast" % f)
	for i in 120:
		await get_tree().process_frame
	print("after the cluster: debris %d  sticks %d" % [view.debris.live if view != null else -1, m.dynamite.sticks.size()])
	await _shot(out, "juice_9_crater")
	get_tree().quit()
