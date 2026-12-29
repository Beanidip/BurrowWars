class_name DebugPanel
## The debug menu (F2, Pause > Debug, or the code in a match): two columns of
## cards on the clipboard, like the admin panel. What the buttons do, and who
## may use them, is in DebugTools (scripts/match/debug_tools.gd).
##
## Anything you need to see happen (a spawn, a teleport, flying) closes the
## menu; switches stay on it and show their new state.

const SIZES := [1, 2, 3, 4, 5, 8]   # rats a team


static func fill(v: VBoxContainer, hud: Hud) -> void:
	hud._dialog_header(v, "Debug", Inputs.key_name("debug_menu"))
	if not DebugTools.can(hud.m, hud.rat):
		v.add_child(UiKit.wrapped(DebugTools.why_not(hud.m, hud.rat)))
		return
	var at := aim_now(hud)
	var fact := UiKit.wrapped(DebugTools.facts(hud.m, hud.rat, at), 14, UiKit.INK_MUTED)
	fact.name = "DebugFacts"
	fact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(fact)
	top.add_child(UiKit.button("Copy", func() -> void:
		DisplayServer.clipboard_set(fact.text)
		hud._push_toast("Copied.", UiKit.INK), Vector2(90, 34)))
	v.add_child(top)
	var sc := UiKit.scroll(420)
	v.add_child(sc[0])
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	(sc[1] as VBoxContainer).add_child(cols)
	var left := _column(cols)
	var right := _column(cols)
	_jump(left, hud)
	_rat(left, hud)
	_spawn(right, hud)
	_match(right, hud)
	_speed(left, hud)


static func aim_now(hud: Hud) -> Dictionary:
	## The block in the middle of the screen, however you are looking.
	var from := view(hud)
	return DebugTools.aim(hud.m, from[0], from[1])


static func view(hud: Hud) -> Array[Vector3]:
	## [from, look]: your rat's eyes, or the spectator camera while it is out.
	var ctl := hud.ctl
	if ctl.spec.active() and ctl.cam != null:
		return [ctl.cam.global_position, -ctl.cam.global_basis.z]
	return [ctl.eye_point(), ctl.forward()]


static func _column(parent: Control) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = 1.0
	c.add_theme_constant_override("separation", 8)
	parent.add_child(c)
	return c


static func _flow(parent: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	parent.add_child(f)
	return f


static func _button(parent: Control, node_name: String, text: String, on_press: Callable, width := 0.0) -> Button:
	var b := UiKit.button(text, on_press, Vector2(width, 36))
	b.name = node_name
	b.add_theme_font_size_override("font_size", 16)
	parent.add_child(b)
	return b


static func _switch(parent: Control, hud: Hud, node_name: String, text: String, on: bool, flip: Callable) -> void:
	var cb := CheckBox.new()
	cb.name = node_name
	cb.text = text
	cb.button_pressed = on
	cb.toggled.connect(func(_on: bool) -> void:
		flip.call()
		hud.open_dialog.call_deferred("debug"))
	parent.add_child(cb)


static func _done(hud: Hud, said: String) -> void:
	## Close the menu so you see what happened, or say why it didn't.
	hud.close_dialog()
	if said != "":
		hud._say_note(said)


static func _jump(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var card := AdminPanel._card(body, "Jump to a map")
	var mode_pick := OptionButton.new()
	mode_pick.name = "JumpMode"
	var map_pick := OptionButton.new()
	map_pick.name = "JumpMap"
	map_pick.fit_to_longest_item = false
	map_pick.clip_text = true
	map_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_pick.custom_minimum_size.y = 36
	mode_pick.custom_minimum_size = Vector2(180, 36)
	var now := m.mode_name()
	for i in DebugTools.MODES.size():
		mode_pick.add_item(String(DebugTools.MODES[i][1]))
		if String(DebugTools.MODES[i][0]) == now:
			mode_pick.selected = i
	var list_maps := func(want: String) -> void:
		map_pick.clear()
		var maps := DebugTools.maps(String(DebugTools.MODES[mode_pick.selected][0]))
		for e: Array in maps:
			map_pick.add_item(String(e[1]))
			map_pick.set_item_metadata(map_pick.item_count - 1, String(e[0]))
			if String(e[0]) == want:
				map_pick.selected = map_pick.item_count - 1
	list_maps.call(DebugTools.map_now(m))
	mode_pick.item_selected.connect(func(_i: int) -> void:
		list_maps.call(String(map_pick.get_selected_metadata())))
	var h := AdminPanel._row(card)
	h.add_child(mode_pick)
	h.add_child(map_pick)
	var h2 := AdminPanel._row(card)
	h2.add_child(UiKit.label("Seed", 16))
	var seed_box := LineEdit.new()
	seed_box.name = "JumpSeed"
	seed_box.text = str(int(m.settings.get("seed", 1)))
	seed_box.placeholder_text = "random"
	seed_box.custom_minimum_size = Vector2(90, 36)
	h2.add_child(seed_box)
	h2.add_child(UiKit.label("Rats a team", 16))
	var size := OptionButton.new()
	size.name = "JumpSize"
	size.custom_minimum_size = Vector2(70, 36)
	for n: int in SIZES:
		size.add_item(str(n))
		if n <= int(m.settings.get("team_size", 2)):
			size.selected = size.item_count - 1
	h2.add_child(size)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(gap)
	var go := func() -> void:
		var typed := seed_box.text.strip_edges()
		var to := DebugTools.jump(m, hud.rat, String(DebugTools.MODES[mode_pick.selected][0]), String(map_pick.get_selected_metadata()),
			absi(typed.to_int()) if typed.is_valid_int() else randi_range(1, 999999), int(SIZES[size.selected]))
		hud.close_dialog()
		if not to.is_empty():
			hud.jump_requested.emit(to)
	var b := UiKit.primary(UiKit.button("Go", go, Vector2(80, 38)), 18)
	b.name = "JumpGo"
	h2.add_child(b)
	if m.networked:
		card.add_child(UiKit.wrapped("Ends this match. Everyone comes with you.", 13, UiKit.INK_MUTED))


static func _rat(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var rat := hud.rat
	var card := AdminPanel._card(body, "Your rat")
	var s := _flow(card)
	_switch(s, hud, "Safe", "Can't be hurt", m.debug_safe == rat.id, func() -> void: DebugTools.toggle_safe(m, rat))
	var f := _flow(card)
	_button(f, "Fly", "Fly  [%s]" % Inputs.key_name("fly") if not Inputs.using_pad else "Fly", func() -> void:
		DebugTools.toggle_fly(m, rat)
		_done(hud, hud.ctl.flight_note()))
	_button(f, "GoThere", "Go where I look", func() -> void:
		var from := view(hud)
		var why := DebugTools.teleport(m, rat, DebugTools.aim(m, from[0], from[1]))
		if why == "" and hud.ctl.spec.active():
			hud.ctl.spectate("")
		_done(hud, why))
	_button(f, "FreeCam", "Free camera", func() -> void:
		_done(hud, hud.ctl.spectate("free")))
	if not m.unlimited():   # (Free Build never runs out)
		_button(f, "FillPack", "Fill my pack", func() -> void:
			var why := DebugTools.fill_pack(m, rat)
			_done(hud, why if why != "" else "%d scrap, and %d of everything" % [rat.scrap, DebugTools.PACK_EACH]))


static func _spawn(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var card := AdminPanel._card(body, "Spawn where I look")
	var f := _flow(card)
	for it: Dictionary in DebugTools.spawn_items(m):
		var id := String(it["id"])
		var b := _button(f, id, String(it["name"]), func() -> void:
			var from := view(hud)
			_done(hud, DebugTools.spawn(m, hud.rat, id, DebugTools.aim(m, from[0], from[1]), from[1])))
		b.icon = Sandbox.icon(id)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 20)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_font_size_override("font_size", 15)
	if not m.menagerie.live():
		card.add_child(UiKit.wrapped("Machines only run in the Menagerie and in Free Build.", 13, UiKit.INK_MUTED))


static func _match(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var rat := hud.rat
	var card := AdminPanel._card(body, "Match")
	var s := _flow(card)
	_switch(s, hud, "FreezeBots", "Freeze bots", m.bots_paused, func() -> void: DebugTools.toggle_bots(m, rat))
	if m.menagerie.live():
		_switch(s, hud, "FreezeMachines", "Freeze machines and the clock" if m.menagerie.on else "Freeze machines", m.machines_paused,
			func() -> void: DebugTools.toggle_machines(m, rat))
	var f := _flow(card)
	if m.setup_phase.active:
		_button(f, "EndSetup", "End the setup phase", func() -> void:
			DebugTools.end_setup(m, rat)
			_done(hud, ""))
	if m.menagerie.on:
		_button(f, "SkipPhase", "Skip to morning" if m.menagerie.night else "Skip to night", func() -> void:
			_done(hud, DebugTools.skip_phase(m, rat)))
	if DebugTools.has_score(m):
		var n := DebugTools.score_step(m)
		for t in (1 if m.menagerie.on else 2):
			var who := "Vault" if m.menagerie.on else String(Match.TEAM_NAMES[t])
			for by: int in [n, -n]:
				_button(f, "Score%d%s" % [t, "Up" if by > 0 else "Down"], "%s %+d" % [who, by], func() -> void:
					var why := DebugTools.add_score(m, rat, t, by)
					if m.over:
						return   # (that won it: the results are up)
					if why != "":
						_done(hud, why)
					else:
						hud.open_dialog("debug"))


static func _speed(body: VBoxContainer, hud: Hud) -> void:
	var card := AdminPanel._card(body, "Speed and frame times")
	var s := _flow(card)
	_switch(s, hud, "FrameTimes", "Show frame times  [%s]" % Inputs.key_name("perf_readout"), bool(Config.get_value("perf_readout")), func() -> void:
		Config.set_value("perf_readout", not bool(Config.get_value("perf_readout")))
		Config.save())
	var f := _flow(card)
	_button(f, "Record", "Stop recording" if hud.recorder.recording else "Record frame times", func() -> void:
		hud.recorder.toggle()
		_done(hud, ""))
	_button(f, "Visuals", "Visual switches", hud.open_dialog.bind("visuals"))
	if hud.m.networked:
		return   # (online, everyone shares one clock)
	var g := _flow(card)
	for k: float in DebugTools.SPEEDS:
		var b := _button(g, "Speed" + str(k).replace(".", "_"), "%sx" % str(k).trim_suffix(".0"), func() -> void:
			if DebugTools.can(hud.m, hud.rat):
				Engine.time_scale = k
			hud.open_dialog("debug"), 60.0)
		b.disabled = is_equal_approx(Engine.time_scale, k)
