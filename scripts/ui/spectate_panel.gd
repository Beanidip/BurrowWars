class_name SpectatePanel
## The Spectate card (Pause > Spectate): pick how to watch. Over the shoulder
## (follow), first person (out of the rat's eyes), the free camera (offline,
## the host, admins), or back to your own rat. The spectator camera itself is
## SpectatorCam, driven by PlayerController.spectate().

const VIEWS := [
	["follow", "Over the shoulder", "Orbit a teammate from behind. The mouse turns the view."],
	["eyes", "First person", "Look out of their eyes: see what they see, as they see it."],
	["free", "Free camera", "Fly anywhere. Move keys, %s up, %s down, Shift fast, mouse wheel speed."],
]


static func fill(v: VBoxContainer, hud: Hud) -> void:
	var ctl := hud.ctl
	hud._dialog_header(v, "Spectate", Inputs.key_name("pause"))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 16, 12))
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(card)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	card.add_child(inner)
	var next := "%s / %s" % [Inputs.button_name(JOY_BUTTON_RIGHT_SHOULDER), Inputs.button_name(JOY_BUTTON_LEFT_SHOULDER)] if Inputs.using_pad else "Left / right click"
	var swap := Inputs.button_name(JOY_BUTTON_RIGHT_STICK) if Inputs.using_pad else Inputs.key_name("camera_toggle")
	inner.add_child(UiKit.wrapped("Your rat stays where it stands. While watching: %s picks the next rat, [%s] swaps shoulder and first person, [%s] steps through every view." % [
		next, swap, Inputs.key_name("spectate")], 14, UiKit.INK_MUTED))
	for e: Array in VIEWS:
		var id := String(e[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var b := UiKit.deeper(UiKit.button(String(e[1]), func() -> void:
			hud.close_dialog()
			hud._say_note(ctl.spectate(id)), Vector2(220, 44)))   # (blue: on into that view)
		b.name = "View_" + id
		var blurb := String(e[2])
		if id == "free":
			blurb = blurb % [Inputs.key_name("jump"), Inputs.key_name("descend")]
			if not ctl.can_free_cam():
				b.disabled = true
				blurb = "Offline games, the host and admins only (online it would show you the whole map)."
		if ctl.spec.mode == id:
			UiKit.primary(b, 20)   # (the view you're in now)
		if hud._focus_pick == null and not b.disabled:
			hud._focus_pick = b
		row.add_child(b)
		var l := UiKit.wrapped(blurb, 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		inner.add_child(row)
	if ctl.spec.active():
		var back := UiKit.back(UiKit.sticker(UiKit.button("Back to your rat", func() -> void:
			hud.close_dialog()
			hud._say_note(ctl.spectate("")), Vector2(220, 42))))
		back.name = "View_back"
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		inner.add_child(back)
