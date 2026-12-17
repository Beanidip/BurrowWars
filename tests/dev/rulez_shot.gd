extends Node
## Dev rig: the Rulez folder, one screenshot per tab, and the Game Setup page
## with its Rulez button. Saved to $OUT/rulez_<tab>.png and $OUT/rulez_setup.png
## (xvfb + --rendering-driver opengl3, like the other rigs). PAD=1 shows the
## controller hints; GFX=potato picks a graphics level.

func _ready() -> void:
	var out := OS.get_environment("OUT")
	Inputs.using_pad = OS.get_environment("PAD") == "1"
	var keep_gfx: Variant = Config.get_value("graphics")
	if OS.get_environment("GFX") != "":
		Config.set_value("graphics", OS.get_environment("GFX"))   # (e.g. GFX=potato)
	var menu := MainMenu.new()
	add_child(menu)
	menu._mode = "race"
	menu._rulez = Rulez.clean(Rulez.official("kitchen_chaos")["overrides"])
	menu._show_setup()
	await _frames(6)
	get_viewport().get_texture().get_image().save_png(out.path_join("rulez_setup.png"))
	menu.open_rulez()
	var panel := menu._rulez_panel
	panel.presets_dir = "user://rulez_shot_none"
	for tab: String in Rulez.TABS:
		panel.show_tab(tab)
		await _frames(6)
		get_viewport().get_texture().get_image().save_png(out.path_join("rulez_%s.png" % tab))
	Config.set_value("graphics", keep_gfx)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
