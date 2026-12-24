extends Node
## The menu's desk ants: walking, then bolting from a cursor (OUT=dir).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	Config.set_value("desk_ants", true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var ants: DeskAnts = main.menu.find_children("*", "DeskAnts", true, false)[0]
	ants.set_process(false)
	ants._rng.seed = 3
	ants.send(4)
	for i in 80:
		ants.step(0.1, Vector2(-999, -999))
	await _shot(out + "/ants_walk.png")
	for i in 5:
		ants.step(0.05, DeskAnts.where(ants.ants[1]) + Vector2(20, 0))
	await _shot(out + "/ants_bolt.png")
	get_tree().quit()


func _shot(path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
