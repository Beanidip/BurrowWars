extends Node3D
## Dev shot: the crumpled-paper damage skin on floating blocks at five damage
## levels, seen from above and from below, so all six faces show. Writes
## PNGs to BW_SHOT_DIR (default user://crumple_shots).
##   xvfb-run -a $G --rendering-driver opengl3 --path . res://tests/dev/crumple_shot.tscn

func _ready() -> void:
	var dir := OS.get_environment("BW_SHOT_DIR")
	if dir == "":
		dir = "user://crumple_shots"
	DirAccess.make_dir_recursive_absolute(dir)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.85)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var view := CrumpleView.new(null)
	add_child(view)
	var ratios := [0.1, 0.3, 0.5, 0.75, 0.95]
	var colors := [Color(0.55, 0.42, 0.3), Color(0.6, 0.6, 0.62), Color(0.75, 0.35, 0.3), Color(0.4, 0.65, 0.35), Color(0.62, 0.48, 0.33)]
	for i in ratios.size():
		var c := Vector3i(i * 2, 0, 0)
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		bm.material = mat
		b.mesh = bm
		b.position = Vector3(c) + Vector3(0.5, 0.5, 0.5)
		add_child(b)
		view.set_ratio(c, ratios[i])
	view.rebuild()
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	for shot: Array in [["above", Vector3(4.5, 4.0, 6.5), Vector3(4.5, 0.5, 0.5)], ["below", Vector3(4.5, -3.5, -5.5), Vector3(4.5, 0.5, 0.5)],
			["close", Vector3(9.6, 1.6, 2.1), Vector3(8.5, 0.5, 0.5)], ["close_light", Vector3(3.4, 1.4, 1.9), Vector3(2.5, 0.5, 0.5)]]:
		cam.position = shot[1]
		cam.look_at(shot[2])
		for f in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/crumple_%s.png" % [dir, shot[0]])
	get_tree().quit()
