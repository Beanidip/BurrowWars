extends Node3D
## Dev shot: held props (PawProps) in a row on a cream card, lit like the
## game. Every gear item by default; ITEMS=a,b,c picks others, NAME names the
## png. OUT=dir xvfb-run -a -s "-screen 0 1280x720x24" \
##   $G --rendering-driver opengl3 --path . res://tests/dev/gear_shot.tscn

func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.93, 0.9, 0.82)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	add_child(sun)
	var ids: Array = ClassDefs.GEAR.keys()
	if OS.get_environment("ITEMS") != "":
		ids = Array(OS.get_environment("ITEMS").split(","))
	var name := OS.get_environment("NAME") if OS.get_environment("NAME") != "" else "gear"
	for i in ids.size():
		var p := PawProps.make(String(ids[i]), i % 2, Color.WHITE)
		p.scale = Vector3.ONE * 4.0
		p.position = Vector3((i - (ids.size() - 1) * 0.5) * 0.62, -0.35, 0)
		p.rotation.y = 0.5
		add_child(p)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.45, 2.6)
	cam.rotation.x = -0.12
	cam.fov = 50
	add_child(cam)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("shot ", name)
	get_tree().quit()
