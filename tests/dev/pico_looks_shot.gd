extends Node3D
## Every papercraft look (PicoLooks) on Beani's models, same camera and light: OUT/look_1.png and on.

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.80, 0.86, 0.72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.76, 0.70, 0.84)
	e.ambient_light_energy = Graphics.AMBIENT
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 1.1
	sun.rotation = Vector3(-0.8, 0.55, 0)
	add_child(sun)
	PaperKit.set_look(Graphics.look())
	var x := -2.2
	for it: Array in [["decoy", 8.0, 0.35, 1.25], ["whiteout", 8.4, 0.35, 0.95], ["jam", 9.4, 0.35, 0.95], ["shield", 6.0, 0.4, 1.0], ["bonk", 4.0, 0.5, 0.0]]:
		var p := PawProps.make(String(it[0]), 0, Color.WHITE)
		p.scale = Vector3.ONE * float(it[1])
		p.position = Vector3(x, -0.5, 0)
		p.rotation = Vector3(0.18, float(it[2]), 0)
		add_child(p)
		x += float(it[3]) + 0.05
	var cam := Camera3D.new()
	cam.position = Vector3(-0.12, -0.06, 4.6)
	cam.fov = 24.0
	add_child(cam)
	var picker := LookPicker.new()
	add_child(picker)
	picker._tab.visible = false
	for i in range(int(OS.get_environment("FROM")), PicoLooks.LIST.size()):   # (FROM: skip that many)
		PicoLooks.pick(i)
		picker.show_look()
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/look_%d.png" % [OS.get_environment("OUT"), i + 1])
		print("shot ", i + 1)
	get_tree().quit()
