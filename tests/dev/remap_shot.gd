extends Node
## Screenshot of the "Remap all" walkthrough (OUT=dir, PAD=1 for the controller one).

func _ready() -> void:
	var out := OS.get_environment("OUT")
	var pad := OS.get_environment("PAD") != ""
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.12, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 40
	sc.offset_right = -40
	sc.offset_top = 20
	add_child(sc)
	var sp := SettingsPanel.new()
	sp.section = "controller" if pad else "controls"
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(sp)
	for i in 5:
		await get_tree().process_frame
	sp.start_remap_all(pad)
	if not pad:
		var k := InputEventKey.new()
		k.physical_keycode = KEY_UP
		k.pressed = true
		sp._seq_input(k)
		sp._seq_skip()
		sp._seq_skip()
		sp._seq_skip()
		sp._seq_skip()
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/remap_%s.png" % [out, "pad" if pad else "keys"])
	sp._seq_exit()
	Inputs.reset_keys()
	Inputs.reset_pad()
	get_tree().quit()
