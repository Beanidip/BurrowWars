class_name SteamFriendsPanel
## Pause > Invite friends (Steam builds, while you're in a Steam game): a
## cream index card on the kraft clipboard listing your Steam friends, each
## with an Invite button, plus a button for Steam's own invite window when
## the overlay is on. The Steam calls are in SteamLink
## (scripts/net/steam_link.gd); this only lays out buttons.

static func fill(v: VBoxContainer, hud: Hud) -> void:
	hud._dialog_header(v, "Invite friends", Inputs.key_name("pause"))
	body(v, hud)


static func body(v: VBoxContainer, hud: Hud) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 16, 12))
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(card)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	card.add_child(inner)
	if not SteamLink.can_invite():
		inner.add_child(UiKit.wrapped("There's no Steam game to invite anyone to right now.", 15, UiKit.INK))
		return
	var said := UiKit.wrapped("An invited friend joins when they accept. Friends can also press Join Game on you in Steam.", 14, UiKit.INK_MUTED)
	said.name = "Said"
	inner.add_child(said)
	if SteamLink.overlay_on():
		var over := UiKit.primary(UiKit.deeper(UiKit.button("Open Steam's invite window", func() -> void:
			if not SteamLink.open_overlay_invite():
				said.text = "Steam's overlay didn't open. Use the list below.", Vector2(320, 42))), 18)
		over.name = "Overlay"
		over.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(over)
		hud._focus_pick = over
	var friends := SteamLink.friends()
	if friends.is_empty():
		inner.add_child(UiKit.wrapped("No friends to list here. Invite from your Steam friends list instead: right-click a friend and choose Invite to Game.", 15, UiKit.INK))
		return
	var sc := UiKit.scroll(360)
	(sc[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(sc[0])
	var list: VBoxContainer = sc[1]
	list.name = "Friends"
	for f: Dictionary in friends:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var who := UiKit.label(String(f["name"]), 17, UiKit.INK if bool(f["online"]) else UiKit.INK_MUTED)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		row.add_child(who)
		row.add_child(UiKit.label("online" if bool(f["online"]) else "offline", 14, UiKit.INK_MUTED))
		var b := UiKit.button("Invite", func() -> void: pass, Vector2(120, 36))
		b.pressed.connect(_invite.bind(b, int(f["id"]), String(f["name"]), said))
		row.add_child(b)
		list.add_child(row)


static func _invite(b: Button, id: int, friend_name: String, said: Label) -> void:
	if SteamLink.invite_friend(id):
		b.text = "Invited"
		b.disabled = true
		said.text = "Invite sent to %s." % friend_name
	else:
		said.text = "Steam couldn't send that invite. Try Steam's friends list instead."
