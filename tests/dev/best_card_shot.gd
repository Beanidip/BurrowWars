extends Node
## Dev rig: the Results screen's Best Delivery card on its own, saved to
## $OUT/best_card.png (xvfb + --rendering-driver opengl3, like the other rigs).

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("2f6f6a")
	bg.size = Vector2(420, 320)
	add_child(bg)
	var trail := PackedVector2Array()
	for k in 14:
		trail.append(Vector2(92.0 - k * 5.5, 70.0 - k * 3.6 + sin(k * 0.9) * 6.0))
	var card := ResultsScreen.best_card({"team": 0, "scrap": 18, "gizmos": 4, "dist": 48, "who": "Gouda Gus", "kind": "cheese", "path": trail})
	card.position = Vector2(80, 40)
	add_child(card)
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.crop(420, 320)
	img.save_png(OS.get_environment("OUT").path_join("best_card.png"))
	get_tree().quit()
