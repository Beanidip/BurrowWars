class_name VisualSwitchPanel
## The hidden visual switches card (Shift+F3 in a match): one tick box per
## costly visual feature (VisualSwitches), applied live, "All on", and a
## button that runs the visual benchmark (VisualBench) and says where its
## log went. For measuring on real hardware with F3 (fps, draw calls) and F4
## (frame log); nothing here is saved.


static func fill(v: VBoxContainer, hud: Hud) -> void:
	hud._dialog_header(v, "Visual switches", "Shift+F3")
	v.add_child(UiKit.label("Untick a feature to switch it off now (F3 shows the fps and draw calls). Not saved: every match starts with all on.", 15))
	var sc := UiKit.scroll(300)
	var body: VBoxContainer = sc[1]
	v.add_child(sc[0])
	var session := hud.get_parent() as GameSession
	for e: Array in VisualSwitches.LIST:
		var id := String(e[0])
		var cb := CheckBox.new()
		cb.text = String(e[1])
		cb.button_pressed = VisualSwitches.on(id)
		cb.toggled.connect(func(on: bool) -> void:
			VisualSwitches.set_on(id, on)
			if session != null:
				session.apply_graphics())
		body.add_child(cb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(UiKit.button("All on", func() -> void:
		VisualSwitches.reset()
		if session != null:
			session.apply_graphics()
		hud.open_dialog("visuals"), Vector2(140, 38)))
	h.add_child(UiKit.button("Run the visual benchmark", func() -> void:
		hud.close_dialog()
		if session == null:
			return
		hud._push_toast("Visual benchmark running (a few minutes): hands off, it moves the camera itself", UiKit.INK)
		var b := session.run_bench({})
		b.finished.connect(func(path: String) -> void:
			if is_instance_valid(hud):
				hud._push_toast("Benchmark saved: %s" % (path if path != "" else "downloaded"), UiKit.INK)), Vector2(300, 38)))
	v.add_child(h)
	v.add_child(UiKit.label("Command line: -- --bench (every switch) or -- --bench --bench-quick (levels only). Logs: %s" % ProjectSettings.globalize_path(VisualBench.DIR), 13))
