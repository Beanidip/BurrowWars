class_name AdminPanel
## The admin panel (F7, or Pause > Admin): a cream index card on the kraft
## clipboard, in the paper-office style like every other menu. The rules and
## the checks are in AdminTools (scripts/net/admin.gd); this only lays out
## buttons and sends requests.
##
##  - Camera: follow a rat, free camera, back to your rat, hide the HUD, slow
##    motion (offline only).
##  - Match: end it now (the team ahead wins), pause / wake the bots, a
##    message to everyone, lift every ban; and for the game's OWNER the
##    Rulez screen, which changes the rules as the match runs.
##  - Players: each rat with Follow, Team, Home, and for connected players
##    Kick, Ban and (the host) Make admin.
## Not an admin yet on someone else's server: a password box.

const SPEEDS := [1.0, 0.5, 0.25]   # slow motion (offline)


static func fill(v: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var rat := hud.rat
	hud._dialog_header(v, "Admin", Inputs.key_name("admin_panel"))
	var sc := UiKit.scroll(420)
	var body: VBoxContainer = sc[1]
	v.add_child(sc[0])
	if not AdminTools.is_admin(m, rat):
		_login(body, hud)
		return
	_camera(body, hud)
	_match(body, hud)
	_players(body, hud)


static func _card(body: VBoxContainer, title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 16, 12))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.add_child(UiKit.heading(title, 22))
	card.add_child(inner)
	body.add_child(card)
	return inner


static func _row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	parent.add_child(h)
	return h


static func _said(hud: Hud, text: String, reopen := true) -> void:
	## Show an answer, and draw the panel again with what changed.
	if text != "":
		hud._push_toast(text, UiKit.INK)
	if reopen and hud._dialog_kind == "admin":
		hud.open_dialog("admin")


static func _login(body: VBoxContainer, hud: Hud) -> void:
	var card := _card(body, "Admin login")
	if not AdminTools.can_login(hud.m):
		card.add_child(UiKit.wrapped("Admin tools are for the host and for admins of a server. In your own game you're always the admin."))
		return
	card.add_child(UiKit.wrapped("This server's admin password gives you the admin panel: kick and ban players, move them between teams, pause the bots, end the match and use the free camera."))
	var h := _row(card)
	var pw := LineEdit.new()
	pw.secret = true
	pw.placeholder_text = "Admin password"
	pw.custom_minimum_size = Vector2(320, 40)
	h.add_child(pw)
	var go := func() -> void:
		var answer := AdminTools.request(hud.m, hud.rat, "login", -1, pw.text)
		hud.close_dialog()
		_said(hud, answer if answer != "" else "Checking the password...", false)
	pw.text_submitted.connect(func(_t: String) -> void: go.call())
	h.add_child(UiKit.stamp(UiKit.button("Log in", go, Vector2(140, 40)), 18))


static func _camera(body: VBoxContainer, hud: Hud) -> void:
	var ctl := hud.ctl
	var card := _card(body, "Camera")
	card.add_child(UiKit.wrapped("%s cycles: your rat > follow > first person > free camera. Free camera: move, %s up, %s down, Shift fast, mouse wheel speed. %s hides the HUD." % [
		Inputs.key_name("spectate"), Inputs.key_name("jump"), Inputs.key_name("descend"), Inputs.key_name("hide_hud")], 14, UiKit.INK_MUTED))
	var h := _row(card)
	h.add_child(UiKit.button("Follow a rat", func() -> void:
		hud.close_dialog()
		_said(hud, ctl.spectate("follow"), false), Vector2(160, 40)))
	h.add_child(UiKit.button("First person", func() -> void:
		hud.close_dialog()
		_said(hud, ctl.spectate("eyes"), false), Vector2(160, 40)))
	h.add_child(UiKit.button("Free camera", func() -> void:
		hud.close_dialog()
		_said(hud, ctl.spectate("free"), false), Vector2(160, 40)))
	h.add_child(UiKit.button("Back to my rat", func() -> void:
		hud.close_dialog()
		_said(hud, ctl.spectate(""), false), Vector2(160, 40)))
	h.add_child(UiKit.button("Show HUD" if hud.hud_hidden else "Hide HUD", func() -> void:
		hud.hud_hidden = not hud.hud_hidden
		hud.close_dialog(), Vector2(130, 40)))
	if not hud.m.networked:
		var i := maxi(0, SPEEDS.find(Engine.time_scale))
		h.add_child(UiKit.button("Speed %sx" % str(SPEEDS[i]), func() -> void:
			Engine.time_scale = float(SPEEDS[(i + 1) % SPEEDS.size()])
			_said(hud, "Game speed %sx" % str(Engine.time_scale)), Vector2(130, 40)))


static func _match(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var card := _card(body, "Match")
	var h := _row(card)
	if not m.menagerie.on and not m.lobby and not m.free_mode:
		h.add_child(UiKit.sticker(UiKit.button("End match now", func() -> void:
			_said(hud, AdminTools.request(m, hud.rat, "end")), Vector2(170, 40))))
	h.add_child(UiKit.button("Pause / wake the bots" if m.replica else "Wake the bots" if m.bots_paused else "Pause the bots", func() -> void:
		_said(hud, AdminTools.request(m, hud.rat, "bots")), Vector2(170, 40)))
	if m.networked and (m.replica or not Net.banned.is_empty()):   # (a joined admin's game doesn't know how many)
		h.add_child(UiKit.button("Lift all bans" if m.replica else "Lift all bans (%d)" % Net.banned.size(), func() -> void:
			_said(hud, AdminTools.request(m, hud.rat, "unban_all")), Vector2(170, 40)))
	if m.lobby or m.rulez_live():
		var rules := m.next_rulez if m.lobby else Rulez.overrides(m.rulez)
		var z := _row(card)
		if AdminTools.can_set_rulez(m, hud.rat):
			var rz := UiKit.stamp(UiKit.deeper(UiKit.button("Rulez", hud.open_rulez, Vector2(120, 40))), 18)
			rz.name = "AdminRulez"
			z.add_child(rz)
		var preset := Rulez.preset_name(Rulez.clean(rules))
		var now := UiKit.wrapped("%s%s%s" % ["Next match: " if m.lobby else "", preset if preset != "" else "Custom rules",
			"" if rules.is_empty() else "  -  " + Rulez.summary(Rulez.clean(rules), 3)], 14, UiKit.INK_MUTED)
		now.name = "RulezNow"
		now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z.add_child(now)
		if not AdminTools.is_owner(m, hud.rat):
			card.add_child(UiKit.wrapped("Only the server's owner can change the Rulez.", 13, UiKit.INK_MUTED))
	if m.networked:
		var s := _row(card)
		var msg := LineEdit.new()
		msg.placeholder_text = "Message to everyone"
		msg.max_length = AdminTools.SAY_MAX
		msg.custom_minimum_size = Vector2(420, 40)
		s.add_child(msg)
		var send := func() -> void:
			var answer := AdminTools.request(m, hud.rat, "say", -1, msg.text)
			msg.text = ""
			_said(hud, answer, false)
		msg.text_submitted.connect(func(_t: String) -> void: send.call())
		s.add_child(UiKit.button("Send", send, Vector2(110, 40)))


static func _players(body: VBoxContainer, hud: Hud) -> void:
	var m := hud.m
	var me := hud.rat
	var card := _card(body, "Players")
	var host := not m.replica and m.networked
	for r in m.rats:
		var h := _row(card)
		var tag := " (bot)" if r.is_bot else (" (you)" if r == me and r.display_name != "You" else "")
		if (host and r.net_peer != 0 and Net.admins.has(r.net_peer)) or (m.replica and r == me and me.is_admin):
			tag += " (admin)"
		var who := UiKit.label(r.display_name + tag, 17, UiKit.team_ink(r.team))
		who.custom_minimum_size = Vector2(260, 0)
		who.clip_text = true
		h.add_child(who)
		var id := r.id
		if r != me:
			h.add_child(UiKit.button("Follow", func() -> void:
				hud.close_dialog()
				_said(hud, hud.ctl.follow(id), false), Vector2(90, 36)))
		if not m.menagerie.on:
			h.add_child(UiKit.button("Team", func() -> void:
				_said(hud, AdminTools.request(m, me, "team", id)), Vector2(80, 36)))
		h.add_child(UiKit.button("Home", func() -> void:
			_said(hud, AdminTools.request(m, me, "home", id)), Vector2(80, 36)))
		var remote := not r.is_bot and r != me and (r.net_peer != 0 or m.replica)
		if remote and m.networked:
			h.add_child(UiKit.sticker(UiKit.button("Kick", func() -> void:
				_said(hud, AdminTools.request(m, me, "kick", id)), Vector2(80, 36)), 16))
			h.add_child(UiKit.sticker(UiKit.button("Ban", func() -> void:
				_said(hud, AdminTools.request(m, me, "ban", id)), Vector2(80, 36)), 16))
			if host and me.net_peer == 0:
				h.add_child(UiKit.button("Remove admin" if Net.admins.has(r.net_peer) else "Make admin", func() -> void:
					_said(hud, AdminTools.request(m, me, "grant", id)), Vector2(150, 36)))
