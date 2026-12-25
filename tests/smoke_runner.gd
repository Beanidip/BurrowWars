extends Node
## End-to-end smoke test of the real application flow:
## main menu -> every menu page -> Cheese Race -> play -> dialogs -> win ->
## results -> rematch -> menu -> Free Build.
## Headless:   godot --headless --path . res://tests/smoke_runner.tscn
## With a display, set BW_SHOTS=/some/dir to also capture screenshots there.

var _fails := 0
var _shots := ""
var main: Node


func _ready() -> void:
	PlayerController.loadouts_on = false   # (a saved loadout from play must not change what the tests expect)
	MatchRecorder.save_files = false   # (never fills the player's own replay folder)
	_shots = OS.get_environment("BW_SHOTS")
	var size_env := OS.get_environment("BW_SIZE")
	if size_env != "":
		var parts := size_env.split("x")
		get_window().size = Vector2i(int(parts[0]), int(parts[1]))
	Career.reset_for_tests("user://test_career.cfg")   # (never the player's own totals)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func needs_display(cond: bool, what: String) -> void:
	## Mouse capture does not exist on the headless display server, so these
	## checks only run under a real or virtual display (see docs/TEST_RESULTS.md).
	if DisplayServer.get_name() == "headless":
		print("skip  %s  (needs a display)" % what)
	else:
		check(cond, what)


func look_at(s: GameSession, point: Vector3) -> void:
	var d := point - (s.player.position + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))


func count_block(w: VoxelWorld, from: Vector3i, size: Vector3i, id: int) -> int:
	var n := 0
	for dx in size.x:
		for dy in size.y:
			for dz in size.z:
				if w.get_cell(from + Vector3i(dx, dy, dz)) == id:
					n += 1
	return n


func m_emote_check(s: GameSession) -> void:
	## The results screen: the highlight reel plays first (any key skips it),
	## then W makes our rat cheer on its card.
	var rs := s.hud.results
	await frames(2)
	var reel := rs.find_children("*", "HighlightReel", false, false) if rs != null else []
	check(rs != null and rs._log != null and rs._replay_b != null and not rs._replay_b.disabled, "the match was recorded: the Ant Farm replay button is ready")
	if not reel.is_empty():
		check(rs._overlay_open(), "the highlight reel plays over the results")
		await get_tree().create_timer(HighlightReel.HANDS_OFF + 0.2).timeout   # (its first moment ignores hands still playing)
		var skip := InputEventKey.new()
		skip.keycode = KEY_X
		skip.pressed = true
		Input.parse_input_event(skip)
		await frames(2)
		var up := InputEventKey.new()
		up.keycode = KEY_X
		Input.parse_input_event(up)
		await frames(20)
		check(not rs._overlay_open(), "any key skips the reel")
	var ev := InputEventAction.new()
	ev.action = "move_forward"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	check(s.player.emote == "cheer" and s.player.emote_t > 0.0, "W makes your rat cheer on the results screen")
	var up := InputEventAction.new()   # (and let go: a W left held walked the rat on through every later step)
	up.action = "move_forward"
	Input.parse_input_event(up)
	await frames(2)


func hud_holds_still(s: GameSession, what: String, change: Callable) -> void:
	## UI-06: the bottom-left group, the context card and the pockets keep
	## their places and sizes while `change` happens, never overlap, and no
	## label in the bottom-left group is under 12 px.
	var hud := s.hud
	await frames(3)
	var before := [hud._left_box.get_global_rect(), hud._strip.get_global_rect(), hud._hotbar.get_global_rect()]
	change.call()
	await frames(6)
	var after := [hud._left_box.get_global_rect(), hud._strip.get_global_rect(), hud._hotbar.get_global_rect()]
	var still := true
	for i in 3:
		still = still and (before[i] as Rect2).position.distance_to((after[i] as Rect2).position) < 0.5 and (before[i] as Rect2).size.distance_to((after[i] as Rect2).size) < 0.5
	check(still, "%s: the bottom HUD doesn't move (%s -> %s)" % [what, str(before), str(after)])
	var bar: Rect2 = after[2]
	check(not (after[0] as Rect2).intersects(bar) and not (after[1] as Rect2).intersects(bar), "%s: the corner panels clear the pockets" % what)
	var small := hud._left_box.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return l.is_visible_in_tree() and l.get_theme_font_size("font_size") < 12)
	check(small.is_empty(), "%s: no label under 12 px by the ID card (%d)" % [what, small.size()])


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func until_loaded(old: GameSession = null) -> void:
	## A new session is up and its loading screen gone (the map is built on
	## worker threads behind it).
	for i in 1800:
		var s: GameSession = main.session
		if s != null and is_instance_valid(s) and s != old and s.loaded:
			return
		await get_tree().process_frame


func shot(shot_name: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(_shots)
	img.save_png("%s/%s.png" % [_shots, shot_name])


func _jit_flow(s: GameSession) -> void:
	## Just-in-time hints: at base with scrap to spend, a gentle Open Workshop
	## prompt above the bar - retired for good after two uses. New gear: a
	## 3 s callout over its badge.
	s.player.scrap = 10
	await frames(3)
	check(s.hud._jit_box.visible and s.hud._jit_label.text.ends_with("Open Workshop") and fits(s.hud._jit_box),
		"at base with scrap: '%s' above the bar" % s.hud._jit_label.text)
	check(not s.hud._jit_box.get_global_rect().intersects(s.hud._hotbar.get_global_rect())
		and s.hud._jit_box.get_global_rect().end.y <= s.hud._strip.get_global_rect().position.y, "on top of the context card's spot, clear of the pockets")
	await shot("03b_jit_workshop")
	for i in Config.HINT_RETIRE_USES:
		s.hud.open_dialog("workshop")
		await frames(2)
		s.hud.close_dialog()
		await frames(2)
	check(Career.hint_uses(JitHints.WORKSHOP) == Config.HINT_RETIRE_USES and not s.hud._jit_box.visible,
		"after %d uses it retires (%d)" % [Config.HINT_RETIRE_USES, Career.hint_uses(JitHints.WORKSHOP)])
	s.player.gear = "glider"
	await frames(3)
	check(s.hud._gear_callout.visible and (s.hud._gear_callout.get_child(0) as Label).text.contains("Paper Airplane"), "new gear: a callout over its badge")
	await wait(JitHints.GEAR_CALLOUT_S + 0.3)
	check(not s.hud._gear_callout.visible, "gone after %.0f s" % JitHints.GEAR_CALLOUT_S)
	s.player.gear = ""
	s.player.scrap = 0
	await frames(2)


func _customize_and_layout(menu: MainMenu, panel: Control) -> void:
	## Customize Rat: HATS | PAPER STOCKS | EMOTES; the stock previews on the
	## rat. Settings > Controls: the Controller Layout diagram.
	menu._show_customize()
	await frames(3)
	check(menu._custom_tabs.size() == 3 and (menu._custom_tabs["hats"] as Button).button_pressed, "Customize Rat opens on HATS, with PAPER STOCKS and EMOTES beside it")
	check(fits(panel), "customize page fits the viewport")
	menu._custom_tab("stocks")
	await frames(3)
	check(menu._stock_buttons.size() == PaperStocks.LIST.size() and (menu._custom_tabs["stocks"] as Button).button_pressed, "PAPER STOCKS lists all nine")
	menu._preview_as["stock"] = "blueprint"
	await frames(4)
	check(fits(panel), "the stocks tab fits")
	await shot("03c_customize_stocks")
	menu._custom_tab("emotes")
	await frames(3)
	var tries := menu._custom_body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Try: "))
	check(tries.size() == Match.EMOTES.size(), "EMOTES: a Try button each (%d)" % tries.size())
	(tries[0] as Button).pressed.emit()
	await frames(3)
	check(menu._preview_as.get("emote", "") == "cheer", "Try plays it on the preview")
	menu._show_settings("controls")
	await frames(3)
	var sps := menu.find_children("*", "SettingsPanel", true, false)
	check(sps.size() == 1, "Settings > Controls is up")
	var sp: SettingsPanel = sps[0]
	check(sp.layout_button != null and not sp.layout_view.visible, "Controls: a Controller Layout button")
	sp.toggle_layout()
	await frames(3)
	check(sp.layout_view.is_visible_in_tree() and sp.layout_view.size.x >= ControllerDiagram.SIZE.x - 1.0, "it shows the controller diagram")
	check(ControllerDiagram.entries().size() == 17 and ControllerDiagram.button_label("comms_ping") == "[Y]", "every button labelled, from the live bindings")
	var sc := sp.layout_view.get_parent()
	while sc != null and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).ensure_control_visible(sp.layout_view)
	await frames(3)
	await shot("03f_controller_layout")
	menu._show_home()
	await frames(2)


func _comms_flow(s: GameSession) -> void:
	## Squeak Ping: hold for the wheel (the mouse picks), let go to pin it;
	## tap for a quick ping; H taps an emote, moving cancels it.
	var p := s.player
	var ctl := s.ctl
	ctl.comms.press("comms_ping")
	Input.action_press("comms_ping")
	await wait(Config.INPUT_WHEEL_HOLD_S + 0.1)
	check(ctl.comms.wheel == "ping" and s.hud.comms_wheel.visible, "holding the ping key opens the wheel")
	ctl.comms.mouse(Vector2(0.87, -0.5) * CommsInput.WHEEL_PX)   # (up and right: Raiding)
	await frames(3)
	check(ctl.comms.pick() == 1 and s.hud.comms_wheel.pick == 1, "the mouse picks a slice (Raiding)")
	await shot("03d_ping_wheel")
	Input.action_release("comms_ping")
	ctl.comms.release("comms_ping")
	await frames(3)
	var mine := s.m.markers.filter(func(mk: Dictionary) -> bool: return int(mk.get("owner", -1)) == p.id)
	check(not s.hud.comms_wheel.visible and mine.size() == 1 and mine[0]["ping"] == "raid", "letting go pins it: Raiding!")
	await frames(20)
	check(s._view.pings.pin_count() == 1, "a cut-paper pin stands in the world")
	await shot("03e_ping_pin")
	await wait(Config.PING_WINDOW_S)
	ctl.comms.press("comms_ping")
	ctl.comms.release("comms_ping")
	await frames(2)
	mine = s.m.markers.filter(func(mk: Dictionary) -> bool: return int(mk.get("owner", -1)) == p.id)
	check(mine.size() == 1 and Pings.QUICK.has(String(mine[0]["ping"])), "a tap is a quick ping, replacing the pin (%s)" % mine[0].get("ping", "?"))
	s.m.pings.clear(p.id)
	ctl.comms.press("emote_wheel")
	ctl.comms.release("emote_wheel")
	await frames(2)
	check(p.emote_t > 0.0 and p.emote == "cheer", "a tap of H: an emote mid-match")
	Input.action_press("move_forward")
	await frames(3)
	Input.action_release("move_forward")
	check(p.emote_t == 0.0, "moving cancels it")
	await frames(5)


func _workshop_layout(s: GameSession) -> void:
	## The Workshop: SHOP / TEAM STASH / CLASS only, the class's Recommended
	## strip, a 4-wide card grid, one footer with a green BUY button, a
	## subtle Manage Pockets button; the stash's one-click deposits.
	var d: Control = s.hud._dialog
	var tabs: Array[String] = []
	var manage := false
	for b: Button in d.find_children("*", "Button", true, false):
		if b.has_meta("tab"):
			tabs.append(b.text)
		manage = manage or b.has_meta("manage_pockets")
	check(tabs == ["SHOP", "TEAM STASH", "CLASS"], "three Workshop tabs: SHOP, TEAM STASH, CLASS (%s)" % str(tabs))
	check(manage, "with a subtle Manage Pockets button (the Pack is out of the tabs)")
	var recs: Array = s.hud.recommended()
	check(recs == (Hud.RECOMMENDED[s.player.class_id] as Array), "a Recommended strip for the %s (%s)" % [s.player.class_id, str(recs)])
	var grids := d.find_children("*", "GridContainer", true, false)
	check(not grids.is_empty() and grids.all(func(g: GridContainer) -> bool: return g.columns == 4), "the shop is grids of cards, four across (one per category on All)")
	if not grids.is_empty():
		var shown := 0
		for g: GridContainer in grids:
			for c in g.get_children():
				shown += 1 if c.has_meta("shop_item") else 0
		check(shown == ClassDefs.shop_in_order(s.m.menagerie.on).size(), "every item for sale has a card (%d)" % shown)
	var chips: Array = []
	for b: Button in d.find_children("*", "Button", true, false):
		if b.has_meta("shop_page"):
			chips.append(String(b.get_meta("shop_page")))
	check(chips == ["all", "blocks", "gizmos", "consumables", "gear"], "the chips: All, Blocks, Gizmos, Consumables, Gear - no Tools or Upgrades, none sold here (%s)" % str(chips))
	s.hud._shop_row("spring")
	await frames(2)
	var dest := ""
	for c in s.hud._dialog.find_children("*", "Control", true, false):
		if c.has_meta("destination"):
			dest = String(c.get_meta("destination"))
	check(dest == "-> [%s] Gizmos" % Inputs.key_name("pocket_4"), "beside Buy, where it goes: %s" % dest)
	# a star in each card's corner: click it, right-click the card, or Y on a controller
	var was := s.ctl.is_starred("ladder")
	var card: Button = null
	for b: Button in d.find_children("*", "Button", true, false):
		if b.has_meta("shop_item") and String(b.get_meta("shop_item")) == "ladder":
			card = b
	var star: TextureButton = null
	if card != null:
		for c in card.get_children():
			if c is TextureButton and c.has_meta("star_for"):
				star = c as TextureButton
	check(card != null and star != null, "the Ladder card has a star in its corner")
	if star != null:
		star.pressed.emit()
		await frames(2)
		check(s.ctl.is_starred("ladder") != was and (star.modulate.a > 0.9) == s.ctl.is_starred("ladder"), "clicking the star stars the Ladder (gold when starred)")
		var rc := InputEventMouseButton.new()
		rc.button_index = MOUSE_BUTTON_RIGHT
		rc.pressed = true
		card.gui_input.emit(rc)
		await frames(2)
		check(s.ctl.is_starred("ladder") == was, "a right click on the card flips it back")
		Inputs.using_pad = true
		card.grab_focus()
		await tap_pad(JOY_BUTTON_Y)
		check(s.ctl.is_starred("ladder") != was and s.hud._dialog_kind == "workshop", "Y on the focused card stars it too")
		await tap_pad(JOY_BUTTON_Y)
		check(s.ctl.is_starred("ladder") == was, "(and Y again unstars it)")
		Inputs.using_pad = false
	s.hud._shop_row("glider")
	await frames(2)
	for c in s.hud._dialog.find_children("*", "Control", true, false):
		if c.has_meta("destination"):
			dest = String(c.get_meta("destination"))
	check(dest == "-> [%s] Gear" % Inputs.key_name("gear"), "gear goes on the Gear badge: %s" % dest)
	check(s.hud._buy_button != null and s.hud._buy_button.text.begins_with("BUY — ") and s.hud._buy_button.text.ends_with("SCRAP"),
		"picking a card fills the footer: one green %s button" % (s.hud._buy_button.text if s.hud._buy_button != null else "?"))
	check(fits(d.get_child(1) as Control), "the Workshop fits the viewport")
	await shot("10a_workshop_cards")
	s.hud.open_dialog("stash")
	await frames(2)
	var dep: Array[String] = []
	for b: Button in s.hud._dialog.find_children("*", "Button", true, false):
		if b.text.begins_with("Deposit"):
			dep.append(b.text)
	check(dep == ["Deposit Half", "Deposit All Materials"], "TEAM STASH: one-click Deposit Half / Deposit All Materials (%s)" % str(dep))
	var bank: Dictionary = s.m.team_bank[s.player.team]
	var dirt_was := int(s.player.mats.get("dirt", 0))
	s.player.mats["dirt"] = 9
	var before := int(bank.get("dirt", 0))
	s.hud.deposit_materials(0.5)
	check(int(s.player.mats.get("dirt", 0)) == 4 and int(bank.get("dirt", 0)) == before + 5, "Deposit Half puts half (rounded up) in")
	s.hud.deposit_materials(1.0)
	check(int(s.player.mats.get("dirt", 0)) == 0 and int(bank.get("dirt", 0)) == before + 9, "Deposit All the rest")
	s.player.mats["dirt"] = dirt_was
	bank["dirt"] = before
	s.hud.open_dialog("workshop")
	await frames(2)


func fits(c: Control) -> bool:
	## True when a control lies fully inside the visible viewport.
	var r := c.get_global_rect()
	var vp := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	return vp.grow(1.0).encloses(r)


func use_gadget(s: GameSession, name: String) -> void:
	## Take this gadget in hand, then right-click (place / throw / deploy).
	s.player.gadgets[name] = maxi(int(s.player.gadgets.get(name, 0)), 5)
	s.ctl.select("gadgets", name)
	await press("place")


func _hear(s: GameSession) -> void:
	## Print what the game tells the player (why an action was refused).
	s.ctl.notice.connect(func(t: String) -> void: print("      (the game says: %s)" % t))


func press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func tap_key(code: int) -> void:
	## A real key press and release (by physical key, as the bindings are).
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		k.keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await frames(2)


var _mouse_at := Vector2.ZERO


func mouse_button(at: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	b.position = at
	b.global_position = at
	_mouse_at = at
	Input.parse_input_event(b)
	await frames(2)


func mouse_move(at: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	mm.relative = at - _mouse_at   # (the drag threshold counts the relative moves)
	_mouse_at = at
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mm)
	await frames(2)


func tap_pad(button: int) -> void:
	for down: bool in [true, false]:
		var b := InputEventJoypadButton.new()
		b.device = Inputs.pad_device
		b.button_index = button
		b.pressed = down
		Input.parse_input_event(b)
		await frames(2)


func _pack_flow(s: GameSession) -> void:
	## Manage Pockets and the 4 Smart Pockets, end to end: a click (A) on an
	## entry makes it its pocket's item; the D-pad in the menu only moves the
	## focus. Then in play: 1-4 pick a pocket, Q / E (D-pad Left / Right)
	## and the pocket's number again flip inside it, the wheel and bumpers
	## step through the four, wrapping.
	## Stars: the star in a tile's corner, a right click or Y. The chips
	## (All / Tools / Blocks / Gizmos) filter the list.
	## Last, the controller loop: View opens the menu, LB reaches the
	## Workshop, buy a Spring (it goes in the Gizmos pocket), bumper to it,
	## LT deploys.
	var ctl := s.ctl
	s.player.mats["dirt"] = maxi(int(s.player.mats["dirt"]), 5)   # (the Workshop test deposited it all)
	ctl.default_layout()
	ctl.pick_pocket(0)
	await press("inventory")
	check(s.hud._dialog_kind == "inventory" and ctl.ui_open, "I opens Manage Pockets")
	await frames(4)
	for it: String in ["ability_1", "bonk", "chisel", "pantograph", "paintbrush", "dirt", "paint", "cheese", "scrap"]:
		check(s.hud._pack_tiles.has(it), "Manage Pockets shows %s" % ctl.item_name(it))
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "Manage Pockets fits the viewport")
	# click the Pantograph with the mouse: it becomes the Blocks pocket's item, Blocks in hand
	var panto: Button = s.hud._pack_tiles["pantograph"]
	var scroller := panto.get_parent()
	while scroller != null and not scroller is ScrollContainer:
		scroller = scroller.get_parent()
	if scroller != null:
		(scroller as ScrollContainer).ensure_control_visible(panto)   # (scrolled down to the block tools)
	await frames(3)
	var at := panto.get_global_rect().get_center()
	var headless := DisplayServer.get_name() == "headless"   # (no GUI mouse picking: the same signals, sent straight)
	await mouse_move(at)
	if headless:
		panto.mouse_entered.emit()
		await frames(2)
	check(s.hud._pack_hl == "pantograph" and s.hud._pack_info.text.contains("Blocks pocket"), "the mouse over the Pantograph points at it: its pocket named")
	await mouse_button(at, true)
	await mouse_button(at, false)
	if headless:
		panto.pressed.emit()
	await frames(2)
	check(ctl.picks[2] == "pantograph" and ctl.sel == 2 and ctl.tool == PlayerController.Tool.PANTOGRAPH, "a click: the Pantograph is the Blocks pocket's item, in hand")
	check(String(s.hud._pack_bar[2].get_meta("item")) == "pantograph" and String((s.hud._pockets[2].card as Control).get_meta("item")) == "pantograph",
		"the pockets in the menu and on the HUD show it straight away")
	await shot("30_pack_assign")
	# focus Bonk with the controller: the D-pad moves the focus, nothing is swung or flipped
	(s.hud._pack_tiles["bonk"] as Button).grab_focus()
	await frames(2)
	check(s.hud._pack_hl == "bonk", "focus on Bonk points at it")
	s.player.dig_cd = 0.0
	await tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(s.player.dig_cd <= 0.0 and ctl.picks[2] == "pantograph" and s.hud._dialog_kind == "inventory",
		"D-pad right in the menu only moves the focus (no swing, no flip)")
	(s.hud._pack_tiles["bonk"] as Button).grab_focus()
	await frames(2)
	await tap_pad(JOY_BUTTON_A)
	check(ctl.picks[0] == "bonk" and ctl.sel == 0 and s.hud._dialog_kind == "inventory", "A on Bonk: the Tools pocket's item, in hand, the menu still open")
	# stars: Y on the focused tile, its star, a right click; a gold star on the tile, the item in Favorites
	var brush: Button = s.hud._pack_tiles["paintbrush"]
	var was := ctl.is_starred("paintbrush")
	brush.grab_focus()
	await frames(2)
	await tap_pad(JOY_BUTTON_Y)
	check(ctl.is_starred("paintbrush") != was and ctl.pocket_items(1).has("paintbrush") != was and s.hud._dialog_kind == "inventory",
		"Y stars the focused Colour Brush: it's in Favorites too")
	check(s.hud._pack_info.text.contains("Favorites"), "the inspector says so")
	var bstar: TextureButton = null
	for c in brush.get_children():
		if c is TextureButton and c.has_meta("star_for"):
			bstar = c as TextureButton
	check(bstar != null and (bstar.modulate.a > 0.9) == ctl.is_starred("paintbrush"), "a gold star in the tile's corner")
	await shot("30b_pack_pad")
	if bstar != null:
		bstar.pressed.emit()
		await frames(2)
		check(ctl.is_starred("paintbrush") == was and (bstar.modulate.a > 0.9) == was, "clicking the star flips it back")
	var rc := InputEventMouseButton.new()
	rc.button_index = MOUSE_BUTTON_RIGHT
	rc.pressed = true
	brush.gui_input.emit(rc)
	await frames(2)
	check(ctl.is_starred("paintbrush") != was, "a right click on the tile stars it")
	ctl.set_star("paintbrush", was)
	check(not s.hud._pack_tiles.has("gloves") or (s.hud._pack_tiles["gloves"] as Button).get_children().all(func(c: Node) -> bool: return not c.has_meta("star_for")),
		"(gear has no star)")
	# the chips: the same categories as the Workshop
	var pchips: Array = []
	for b: Button in s.hud._dialog.find_children("*", "Button", true, false):
		if b.has_meta("pack_page"):
			pchips.append(String(b.get_meta("pack_page")))
	check(pchips == ["all", "tools", "blocks", "gizmos", "consumables"], "Manage Pockets' chips: All, Tools, Blocks, Gizmos, Consumables (%s)" % str(pchips))
	s.hud._pack_page("gizmos")
	await frames(3)
	check(not s.hud._pack_tiles.has("dirt") and not s.hud._pack_tiles.has("bonk") and s.hud._pack_tiles.has("conveyor"), "Gizmos: only the gizmos")
	s.hud._pack_page("all")
	await frames(3)
	check(s.hud._pack_tiles.has("dirt") and s.hud._pack_tiles.has("bonk"), "All: everything again")
	Inputs.using_pad = false
	await press("inventory")
	check(s.hud._dialog == null and not ctl.ui_open, "I closes Manage Pockets")
	# the cards: four, square, the one in hand larger with its flip tabs; a star on Favorites
	ctl.pick_pocket(2)
	await frames(2)
	var sq := s.hud._pockets.size() == 4
	for pk: Dictionary in s.hud._pockets:
		var card := pk.card as Control
		sq = sq and is_equal_approx(card.size.x, card.size.y)
	check(sq, "four square Pocket Cards")
	check((s.hud._pockets[2].stack as Control).scale.x > 1.05 and (s.hud._pockets[0].stack as Control).scale.x < 1.01,
		"the pocket in hand is drawn a little larger")
	check((s.hud._pockets[2].tabs[1] as Control).modulate.a > 0.9 and (s.hud._pockets[0].tabs[1] as Control).modulate.a < 0.1
		and ((s.hud._pockets[2].tabs[1] as Control).get_meta("label") as Label).text == "E >", "and only it shows its flip tabs (< Q, E >)")
	check(((s.hud._pockets[2].backs[0]) as Control).visible, "with card edges peeking out behind (more than one thing in it)")
	check((s.hud._pockets[1].star as Control).visible and not (s.hud._pockets[0].star as Control).visible, "a gold star on the Favorites pocket")
	check(PlayerController.POCKETS.size() == 4 and String(s.hud._pockets[1].role) == "favorites", "pocket 2 is Favorites")
	# play: 1, 3, D-pad right, Q, 3 again, the wheel, the bumpers (looking at the sky: a swing at the air)
	look_at(s, s.player.position + Vector3(0.3, 40.0, 0.0))
	await frames(4)
	await tap_key(KEY_1)
	check(ctl.sel == 0 and ctl.current() == "bonk" and s.hud._hand_label.text.ends_with("BONK IN HAND"), "1: the Tools pocket, Bonk in hand")
	await tap_key(KEY_3)
	check(ctl.sel == 2 and ctl.current() == "pantograph" and ctl.tool == PlayerController.Tool.PANTOGRAPH, "3: the Blocks pocket, the Pantograph picked there")
	await frames(2)
	check(s.hud._hand_label.text.ends_with("PANTOGRAPH IN HAND") and s.hud._verb_labels[0].text == "Mark corner", "the hand label names it, and the triggers' verbs")
	check(s.hud._verb_hint.modulate.a > 0.9 and s.hud._strip.is_visible_in_tree(), "a special tool's two verbs show in the context strip")
	await wait(Config.VERB_HINT_TIME + 0.3)
	check(s.hud._verb_hint.modulate.a < 0.05, "for %.1f s, then fade" % Config.VERB_HINT_TIME)
	await tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(ctl.current() == "paintbrush", "D-pad right (E): the Colour Brush")
	await tap_key(KEY_Q)
	check(ctl.current() == "pantograph", "Q flips back")
	await tap_key(KEY_3)
	check(ctl.current() == "paintbrush" and ctl.sel == 2, "3 again flips on too")
	var seen := {}
	for i in 4:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		wheel.position = get_viewport().get_visible_rect().size / 2.0
		Input.parse_input_event(wheel)
		await frames(2)
		seen[ctl.sel] = true
	check(seen.size() == 4 and ctl.sel == 2, "the wheel steps through all four pockets and round again (%d seen)" % seen.size())
	await tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(ctl.sel == 0, "RB past pocket 4 wraps to pocket 1")
	await tap_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(ctl.sel == 3, "LB back to pocket 4")
	await frames(3)
	await shot("31_pockets_pad")
	# the controller loop at base: View -> the menu, LB -> Workshop, buy a Spring, bumper to Gizmos, LT deploys
	ctl.default_layout()
	ctl._apply()
	s.player.gadgets.erase("spring")
	for g: String in PlayerController.GIZMOS:
		s.player.gadgets.erase(g)
	s.player.scrap = 12
	await tap_pad(JOY_BUTTON_BACK)
	check(s.hud._dialog_kind == "workshop", "View opens the Workshop on SHOP")
	s.hud.shop_pick = ""
	s.hud._shop_row("spring")
	s.hud._shop_row("spring")
	check(int(s.player.gadgets.get("spring", 0)) == 1 and ctl.pocket_item(3) == "spring", "a Spring bought: the empty Gizmos pocket's item")
	check(s.hud._dialog_notice.text.begins_with("Spring in your Gizmos pocket") and s.hud._dialog_notice.text.contains("%d scrap left." % s.player.scrap),
		"and says so: %s" % s.hud._dialog_notice.text)
	await tap_pad(JOY_BUTTON_BACK)
	check(s.hud._dialog == null, "View closes the menu")
	await frames(3)
	ctl.pick_pocket(2)
	await tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(ctl.sel == 3 and ctl.current() == "spring" and s.player.equipped == "spring", "RB to the Gizmos pocket: the Spring in hand")
	s.player.position = Vector3(20.5, s.m.world.surface_y(20, 30), 30.5)   # (out of the protected base)
	s.player.vel = Vector3.ZERO
	await frames(5)
	var floor_y := s.player.feet_cell().y - 1
	look_at(s, s.player.position + Vector3(2.5, -1.6, 0.0))
	await frames(6)
	var before := int(s.player.gadgets.get("spring", 0))
	var said: Array[String] = []
	ctl.notice.connect(func(t: String) -> void: said.append(t))
	if not ctl.aim.is_empty():
		check(s.hud._pill.visible and s.hud._pill_text.text == "Deploy Spring" and (s.hud._pill_key.get_child(0) as Label).text == Inputs.key_name("place"),
			"the trigger hint in the context strip: [%s] %s" % [Inputs.key_name("place"), s.hud._pill_text.text])
		await shot("31b_action_pill")
		var lt := InputEventJoypadMotion.new()
		lt.device = Inputs.pad_device
		lt.axis = JOY_AXIS_TRIGGER_LEFT
		lt.axis_value = 1.0
		Input.parse_input_event(lt)
		await frames(3)
		lt.axis_value = 0.0
		Input.parse_input_event(lt)
		await frames(3)
		check(int(s.player.gadgets.get("spring", 0)) == before - 1, "LT deploys it (floor y %d, ui_open %s, hint %s, said %s)" % [floor_y, ctl.ui_open, ctl.place_hint(), str(said)])
	Inputs.using_pad = false
	ctl.default_layout()
	ctl._apply()


func _run() -> void:
	await frames(5)
	var menu: MainMenu = main.menu
	check(menu != null, "main menu opens")
	var panel := menu.board as Control
	check(fits(panel), "home page fits the viewport")
	var vp_size := get_viewport().get_visible_rect().size
	check(absf(panel.get_global_rect().get_center().x - vp_size.x * 0.5) < 4.0, "menu panel is centred")
	check(menu.size.is_equal_approx(vp_size), "menu covers the whole viewport")
	await shot("01_menu")
	menu._show_setup()
	await frames(3)
	check(fits(panel), "setup page fits the viewport")
	await shot("02_setup")
	var map_items: Array[String] = []
	for i in menu._map_pick.item_count:
		map_items.append(menu._map_pick.get_item_text(i))
	var every_arena := true
	for a: Array in Arenas.LIST:
		every_arena = every_arena and map_items.has("Arena: " + String(a[1]))
	check(every_arena, "the fifteen themed arenas and the Showroom are in the map dropdown (%s)" % ", ".join(map_items))
	menu._map_pick.select(3)
	check(menu._selected_arena() == String(Arenas.LIST[2][0]) and menu._selected_map() == "", "picking an arena in the dropdown chooses it (%s)" % menu._selected_arena())
	menu._map_pick.select(0)
	check(menu._selected_arena() == "", "a new map from the seed is still the default")
	# My Maps: a second dropdown beside Map, just for your own saved / exported maps
	var mine: OptionButton = menu._my_pick
	check(mine != null and mine.get_parent() == menu._map_pick.get_parent() and mine.get_item_text(0).begins_with("None")
		and mine.item_count == menu._map_paths.size() + 1 and menu._selected_map() == "",
		"a My Maps dropdown sits next to Map, set to None (%d of your maps)" % menu._map_paths.size())
	var keep_paths: Array[String] = menu._map_paths.duplicate()
	menu._map_paths.append("user://maps/smoke_test_map.bwmap")
	mine.add_item("smoke_test_map")
	menu._map_pick.select(3)
	mine.select(mine.item_count - 1)
	menu._on_my_map_picked(mine.item_count - 1)
	check(menu._selected_map() == "user://maps/smoke_test_map.bwmap" and menu._selected_arena() == "" and menu._map_pick.modulate.a < 0.9,
		"picking one of your own maps plays it instead of the Map pick, which dims")
	menu._on_map_picked(3)
	check(mine.selected == 0 and menu._selected_map() == "" and menu._selected_arena() == String(Arenas.LIST[2][0]) and menu._map_pick.modulate.a > 0.99,
		"picking under Map again sets My Maps back to None")
	mine.remove_item(mine.item_count - 1)
	menu._map_paths = keep_paths
	menu._map_pick.select(0)
	menu._on_map_picked(0)
	# every setup layout (each mode, playing and hosting) fits inside the panel, start button included
	for hosting: bool in [false, true]:
		for mode: String in ["race", "scrap", "menagerie"]:
			menu._mode = mode
			menu._hosting = hosting
			menu._setup_page()
			await frames(3)
			var start_btn: Control = null
			var lowest := 0.0
			for c: Control in menu._page.find_children("*", "Control", true, false):
				if c.is_visible_in_tree():
					lowest = maxf(lowest, c.get_global_rect().end.y)
				if c is Button and (c as Button).text in ["Start digging!", "Open lobby", "Open server & play"]:
					start_btn = c
			var inside := panel.get_global_rect().grow(-4.0)
			check(start_btn != null and inside.encloses(start_btn.get_global_rect()) and lowest <= inside.end.y,
				"setup page (%s%s) fits its panel, start button included (bottom %d, panel %d)" % [mode, ", hosting" if hosting else "", lowest, inside.end.y])
	# One Rulez button where the Extras and Modifiers drop-downs, the cheese
	# ticks and the starting-scrap slider were, solo and hosting, in every mode
	for hosting: bool in [false, true]:
		for mode: String in ["race", "menagerie"]:
			menu._mode = mode
			menu._hosting = hosting
			menu._setup_page()
			await frames(2)
			var rulez_btn := menu._page.find_child("RulezButton", true, false) as Button
			var rulez_badge := menu._page.find_child("RulezBadge", true, false) as Control
			check(rulez_btn != null and rulez_badge != null and rulez_btn.is_visible_in_tree() and rulez_btn.focus_mode == Control.FOCUS_ALL
				and menu._page.find_children("*", "MenuButton", true, false).is_empty() and menu._page.find_child("MoonCheese", true, false) == null
				and menu._page.find_child("MapCheese", true, false) == null and menu._page.find_child("StartScrap", true, false) == null,
				"setup page (%s%s) has the Rulez button and badge, and none of the old pickers" % [mode, ", hosting" if hosting else ""])
	menu._mode = "race"
	menu._hosting = false
	menu._setup_page()
	await frames(2)
	var rulez_before := menu._rulez.duplicate()
	menu.open_rulez()
	await frames(3)
	var rz := menu._rulez_panel
	check(rz != null and rz.is_visible_in_tree() and not menu.board.visible, "the Rulez button opens the Rulez folder over the page")
	if rz != null:
		var screen := get_viewport().get_visible_rect()
		var folder := rz.find_child("Folder", true, false) as Control
		check(folder != null and screen.grow(1.0).encloses(folder.get_global_rect()), "the folder fits the screen (%s in %s)" % [folder.get_global_rect() if folder != null else Rect2(), screen])
		for tab: String in Rulez.TABS:
			rz.show_tab(tab)
			await frames(2)
			var inside := (rz._scroll as Control).get_global_rect()
			var content := rz._body.get_combined_minimum_size()
			check(rz.tab == tab and content.x <= inside.size.x + 1.0 and inside.size.y > 300.0,
				"Rulez tab %s is no wider than its page; a long one scrolls (%d x %d in %d x %d)" % [tab, content.x, content.y, inside.size.x, inside.size.y])
			check(get_viewport().gui_get_focus_owner() != null and rz.is_ancestor_of(get_viewport().gui_get_focus_owner()), "and something on it has focus for a controller (%s)" % tab)
		rz.show_tab("world")
		await frames(1)
		rz.set_rule("map_cheese", false)
		check(rz.rulez["moon_cheese"] == true, "ground cheese off leaves a Moon-Cheese-only game")
		rz.set_rule("moon_cheese", false)
		check(rz.rulez["map_cheese"] == true, "and Moon Cheese off too puts the ground cheese back (some cheese is always there)")
		rz.reset_to_standard()
		rz.rulez = rulez_before.duplicate()
		rz.close()
		await frames(2)
	check(menu._rulez_panel == null and menu.board.visible and menu._rulez == rulez_before, "Done closes it and the page is back")
	menu._mode = "menagerie"
	menu._hosting = false
	menu._setup_page()
	check(menu._map_pick.get_item_text(0).begins_with("Cavern Fields") and menu._map_pick.get_item_text(1).begins_with("Island") and menu._selected_map() == "" and menu._selected_arena() == "",
		"in the Menagerie the one map dropdown offers the Cavern Fields and the Island first")
	menu._map_pick.select(2)
	check(menu._selected_arena() == String(Arenas.LIST[0][0]), "and the arenas after them")
	menu._mode = "race"
	menu._show_setup()
	await frames(2)
	menu._show_credits()
	await frames(3)
	check(fits(panel), "credits page fits the viewport")
	menu._show_settings()
	await frames(3)
	check(fits(panel), "settings page fits the viewport")
	await shot("03_settings")
	await _customize_and_layout(menu, panel)
	menu._show_online()
	await frames(3)
	check(fits(panel), "online page fits the viewport")
	menu._show_home()
	await frames(2)

	# --- Cheese Race -----------------------------------------------------
	main.start_match({"mode": "race", "seed": 4242, "goal": 2, "team": 0, "class": "builder", "team_size": 2})
	await frames(3)
	check(main.find_children("*", "LoadingScreen", true, false).size() == 1, "a loading screen covers the start")
	await until_loaded()
	var s: GameSession = main.session
	_hear(s)
	check(s.m.bots_held(), "the bots wait behind the loading screen")
	var bots_from := {}
	for r in s.m.rats:
		bots_from[r] = r.position
	var bots_moved := 0.0
	for i in 600:   # (it stays up a moment longer while the first frames settle: at most 4 s)
		await frames(1)
		if main.find_children("*", "LoadingScreen", true, false).is_empty():
			break
		for r in s.m.rats:
			var d := r.position - (bots_from[r] as Vector3)
			bots_moved = maxf(bots_moved, Vector2(d.x, d.z).length())
	check(bots_moved < 0.1, "nobody has moved by the time it lifts (%.2f blocks)" % bots_moved)
	check(not s.m.bots_held(), "and then the bots are let go")
	check(main.find_children("*", "LoadingScreen", true, false).is_empty() or s.loading == null, "and lifts once the world is built")
	check(s != null and s.m.rats.size() == 4, "race starts with 2v2 rats")
	check(s.m.world.get_child_count() > 20, "terrain chunks were meshed (%d)" % s.m.world.get_child_count())
	check(s.player.on_floor and s.m.in_base(s.player), "player stands in the base")
	await _jit_flow(s)
	await _comms_flow(s)
	# the corner panels never sit over the pockets, even with long gadget and gear names
	s.player.gear = "bubbles"
	s.player.gadgets["wallspring"] = 1
	s.player.equipped = "wallspring"
	await frames(5)
	var clear := true
	for p: Control in s.hud._side_panels:
		clear = clear and not p.get_global_rect().intersects(s.hud._hotbar.get_global_rect())
	check(clear, "HUD corner panels don't overlap the pockets")
	# the transport gizmos: one of each goes down next to the player and is drawn
	var rube_at := Vector3i(s.player.position.floor()) + Vector3i(2, 0, 0)
	var rube_n := 0
	for g: String in RubeSystem.KINDS:
		s.player.gadgets[g] = 1
		var cell := rube_at + Vector3i(0, 0, rube_n * 2 - 2)
		s.m.world.set_block(cell, Blocks.AIR)
		s.m.world.set_block(cell + Vector3i.DOWN, Blocks.STONE)
		if s.m.try_place_gadget(s.player, cell, g, Vector3(1, 0, 0), 8.0) == "":
			rube_n += 1
	await frames(6)
	check(rube_n == RubeSystem.KINDS.size() and s.m.rube.fans.size() == 1 and s.m.rube.grabbers.size() == 1 and s.m.rube.hands.size() == 1
		and s.m.rube.catapults.size() == 1,
		"a Desk Fan, a Scissor Grabber, a Sticky Hand and a Binder-Clip Catapult go down (%d placed)" % rube_n)
	check(s._view.rube != null and s._view.rube._boxes.multimesh.visible_instance_count > 0,
		"and their moving parts are drawn (%d boxes)" % (s._view.rube._boxes.multimesh.visible_instance_count if s._view.rube != null else -1))
	for i in 3:
		s.m.world.set_block(rube_at + Vector3i(0, 0, i * 2 - 2), Blocks.AIR)
	await frames(2)
	check(s.m.rube.fans.is_empty() and s.m.rube.grabbers.is_empty() and s.m.rube.hands.is_empty(), "and are forgotten when their blocks go")
	check(s.hud.match_info().contains("Scrap value"), "the scrap value is in the Esc menu (%s)" % s.hud.match_info())
	check(s.hud._ribbon != null and s.hud._ribbon.is_visible_in_tree() and fits(s.hud._ribbon) and s.hud._ribbon.get_global_rect().position.y < 40.0,
		"one scoreboard ribbon, top centre")
	# (the middle: the goal, or on a team's last trip who needs how many; this match goes to 2, so that's from the first cheese)
	var needs: Array[String] = []
	for t in 2:
		if s.m.scores[t] > 0 and s.m.goal - s.m.scores[t] <= Config.HURRY_POINTS:
			needs.append("%s NEEDS %d" % [["BLUE", "RED"][t], s.m.goal - s.m.scores[t]])
	var middle: String = "FIRST TO %d" % s.m.goal if needs.is_empty() else (needs[0] if needs.size() == 1 else "BOTH NEED 1")
	check(s.hud._score_labels[0].text == "BLUE  %d" % s.m.scores[0] and s.hud._objective.text == middle
		and s.hud._score_labels[1].text == "RED  %d" % s.m.scores[1],
		"it reads BLUE n | FIRST TO goal (or RED NEEDS n) | RED n (%s)" % s.hud.objective_text())
	var dupes := 0
	for l: Label in s.hud.find_children("*", "Label", true, false):
		dupes += 1 if l.is_visible_in_tree() and l != s.hud._objective and l.text.contains("FIRST TO") else 0
	check(dupes == 0, "the score is on screen once (no strip above the bar)")
	# the stamina bar: hidden when full, in at once when spent, orange; pink on a mushroom
	s.player.stamina = s.player.max_stamina()
	await frames(30)
	check(s.hud._stamina.alpha < 0.05, "the stamina bar fades away when full (%.2f)" % s.hud._stamina.alpha)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300:   # (real time: headless frames fly by)
		s.player.stamina = s.player.max_stamina() * 0.5
		await frames(1)
	check(s.hud._stamina.alpha > 0.9 and not s.hud._stamina.boost and s.hud._stamina.frac < 0.8,
		"and shows half spent when used (%.2f, %.2f)" % [s.hud._stamina.alpha, s.hud._stamina.frac])
	s.player.shroom_t = 3.0
	await frames(2)
	check(s.hud._stamina.boost, "pink on a mushroom boost")
	s.player.shroom_t = 0.0
	s.player.stamina = s.player.max_stamina()
	# the centre holds only the crosshair; the bar sits bottom centre, above the pockets
	var bar_r := s.hud._stamina.get_global_rect()
	var mid := get_viewport().get_visible_rect().size * 0.5
	check(absf(bar_r.get_center().x - mid.x) < 8.0 and bar_r.end.y <= s.hud._hotbar.get_global_rect().position.y + 1.0 and bar_r.position.y > mid.y + 80.0,
		"the stamina bar is bottom centre, above the pockets (%s)" % bar_r)
	var strip_r := s.hud._strip.get_global_rect()
	var vp_r := get_viewport().get_visible_rect()
	check(strip_r.position.x > s.hud._hotbar.get_global_rect().end.x and strip_r.end.x <= vp_r.size.x and strip_r.end.y <= vp_r.size.y
		and strip_r.position.y > mid.y and is_equal_approx(strip_r.size.x, Hud.CARD_W) and is_equal_approx(strip_r.size.y, Hud.CARD_H),
		"the context card sits bottom right, beside the pockets, at its fixed size (%s)" % strip_r)
	var near := 0
	for l: Label in s.hud.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text != "" and l.get_global_rect().has_point(mid):
			near += 1
	check(near == 0, "no words on the crosshair")
	# the bottom bar never shifts: cooldowns, counts and class changes only change text
	var bar0 := s.hud._hotbar.get_global_rect()
	s.player.ability_cd[0] = 12.0
	s.player.scrap = 98765
	s.player.gadgets["teleporter"] = 3
	s.player.equipped = "teleporter"
	await frames(4)
	var bar1 := s.hud._hotbar.get_global_rect()
	var wiping := s.hud._ability_badge.frac > 0.9 and s.hud._ability_badge.secs > 11.0
	s.player.ability_cd[0] = 0.0
	s.player.scrap = 7
	await frames(4)
	var bar2 := s.hud._hotbar.get_global_rect()
	check(wiping and s.hud._ability_badge.frac == 0.0, "a recharging ability shows a clock wipe on its badge, gone when ready")
	check(bar0.is_equal_approx(bar1) and bar0.is_equal_approx(bar2), "the pockets stay put while ability cooldowns, scrap and gadgets change (%s / %s / %s)" % [bar0, bar1, bar2])
	s.player.scrap = 0
	await shot("04_base_third_person")
	await press("jump")
	check(not s.player.on_floor, "Space makes the rat jump")
	# real input path: mouse look, WASD and holding the dig button
	var yaw0 := s.ctl.yaw
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	Input.parse_input_event(mm)
	await frames(3)
	needs_display(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "mouse is captured during play")
	needs_display(absf(s.ctl.yaw - yaw0) > 0.1, "mouse motion turns the camera")
	s.ctl.yaw = -PI / 2.0
	var x0 := s.player.position.x
	Input.action_press("move_forward")
	await wait(0.5)
	Input.action_release("move_forward")
	check(s.player.position.x > x0 + 0.8, "W walks the rat forward (%.2f)" % (s.player.position.x - x0))
	check(s.ctl.first_person, "the view starts in first person")
	await frames(5)
	await shot("05_first_person")
	await press("camera_toggle")
	check(not s.ctl.first_person, "V switches to third person")
	await press("camera_toggle")
	check(s.ctl.first_person, "and V again goes back to first person")
	# Pause > Spectate: the card, then first person out of a teammate's eyes
	s.hud.open_dialog("spectate")
	await frames(2)
	var eyes_b := s.hud._dialog.find_child("View_eyes", true, false) as Button
	check(eyes_b != null and s.hud._dialog.find_child("View_follow", true, false) != null
		and s.hud._dialog.find_child("View_free", true, false) != null, "Spectate card: shoulder, first person, free camera")
	if eyes_b != null and not SpectatorCam.candidates(s.m, s.player, true).is_empty():
		eyes_b.pressed.emit()
		await frames(5)
		check(s.ctl.spec.mode == "eyes" and s.hud._dialog == null, "First person: out of a teammate's eyes")
		await shot("05b_spectate_eyes")
		await press("camera_toggle")
		check(s.ctl.spec.mode == "follow" and s.ctl.first_person, "V while watching swaps to the shoulder (your own view untouched)")
		s.ctl.spectate("")
		await frames(2)
	else:
		s.hud.close_dialog()
	check(not s.ctl.spec.active(), "back to your rat")
	# walk out and look at the world
	s.player.position = Vector3(24.5, s.m.world.surface_y(24, 26), 26.5)
	s.ctl.yaw = -PI / 2.0
	s.ctl.pitch = -0.2
	await frames(20)
	await shot("06_surface")
	# dig a few blocks through the authority using the aimed cell
	s.ctl.pitch = -0.9
	await frames(4)
	check(not s.ctl.aim.is_empty(), "crosshair finds a block to dig")
	if not s.ctl.aim.is_empty():
		var cell: Vector3i = s.ctl.aim["cell"]
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		Input.parse_input_event(click)
		await wait(1.6)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		Input.parse_input_event(release)
		needs_display(s.m.world.get_cell(cell) == Blocks.AIR, "holding left mouse digs the aimed block")
		if DisplayServer.get_name() == "headless":
			for i in 3:   # same request the mouse would make, sent straight to the authority
				s.player.dig_cd = 0.0
				s.m.try_dig(s.player, cell)
		check(s.m.world.get_cell(cell) == Blocks.AIR, "the aimed block is dug out")
		check(int(s.player.mats["dirt"]) > 0, "dug dirt lands in the stash")
		await frames(5)
		if not s.ctl.aim.is_empty():
			var before := int(s.player.mats["dirt"])
			await press("place")
			check(int(s.player.mats["dirt"]) == before - 1, "right mouse places a block from the stash")
	await shot("07_dig")
	# underground views: sewer and chapel
	s.player.position = Vector3(30.5, 20.0, 22.5)
	s.ctl.yaw = -PI / 2.0
	s.ctl.pitch = 0.0
	await frames(20)
	await shot("08_sewer")
	s.player.position = Vector3(43.5, 19.0, 24.5)
	await frames(20)
	await shot("09_chapel")
	# dialogs
	s.player.position = MapGenerator.spawn_point(0)
	await frames(10)
	await press("workshop")
	check(s.hud._dialog_kind == "workshop", "B opens the workshop at base")
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "workshop fits the viewport")
	await _workshop_layout(s)
	s.player.scrap = 50
	var springs0 := int(s.player.gadgets.get("spring", 0))
	s.hud._buy("spring")
	check(int(s.player.gadgets.get("spring", 0)) == springs0 + 1, "workshop purchase lands in the pack")
	await frames(3)
	await shot("10_workshop")
	await press("inventory")
	check(s.hud._dialog_kind == "inventory", "I switches to the inventory")
	await frames(3)
	check(not s.hud._bottom.visible and not s.hud._side_panels.any(func(p: Control) -> bool: return p.visible),
		"the bottom HUD hides while a dialog is open")
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "inventory fits the viewport")
	await shot("11_inventory")
	await press("inventory")
	check(s.hud._dialog == null and not s.ctl.ui_open, "I closes it again")
	await _pack_flow(s)
	await press("pause")
	check(s.hud._dialog_kind == "pause" and get_tree().paused, "Esc pauses")
	await frames(3)
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "pause menu fits the viewport")
	await shot("12_pause")
	for page: String in Hud.PAUSE_PAGES:
		s.hud.show_pause_page(page)
		await frames(3)
		check(s.hud._dialog_kind == "pause" and s.hud.pause_page == page and get_tree().paused, "the pause menu shows its %s page" % Hud.PAUSE_PAGES[page])
		if s.hud._dialog != null:
			check(fits((s.hud._dialog as Control).get_child(1) as Control), "and fits the viewport")
		if page == "sound":
			await shot("12b_pause_sound")
	await shot("12c_pause_help")
	await press("pause")
	check(not get_tree().paused, "Esc resumes")
	# gadgets + a fight for the screenshot
	s.player.position = Vector3(20.5, s.m.world.surface_y(20, 30), 30.5)
	s.player.carried = 2
	var foe: Rat = null
	for r in s.m.rats:
		if r.team == 1:
			foe = r
			break
	s.m.bots.clear()
	foe.position = s.player.position + Vector3(2.5, 0, 0.5)
	var gp := Vector3i(22, s.m.world.surface_y(22, 32), 32)
	for i in 3:
		s.m.world.set_block(gp + Vector3i(0, i, 0), Blocks.LADDER)
	s.m.world.set_block(gp + Vector3i(1, 0, 0), Blocks.SPRING)
	s.m.world.set_block(gp + Vector3i(2, 0, 0), Blocks.TNT)
	s.m.world.set_block(gp + Vector3i(3, 0, 0), Blocks.TRAP_RED)
	s.m.world.set_block(gp + Vector3i(4, -1, 0), Blocks.CONV_XP)
	s.m.world.set_block(gp + Vector3i(5, 0, 0), Blocks.GATE_BLUE)
	s.m.world.set_block(gp + Vector3i(6, 0, 0), Blocks.CHEESE)
	s.m.spawn_pickup("cheese", Vector3(gp) + Vector3(1.5, 0.3, -1.5), Vector3.ZERO).lock_t = 99.0
	s.m.pickups[-1].lock_id = s.player.id
	s.ctl.yaw = -PI / 2.0 - 0.5
	s.ctl.pitch = -0.25
	await frames(30)
	await shot("13_gadgets_and_rivals")
	# win (with a ribbon earned on the way)
	s.m.count(s.player, "squished", 3)
	s.player.position = MapGenerator.spawn_point(0)
	await frames(20)
	check(s.m.over and s.m.winner == 0, "banking the goal wins the match")
	check(s.hud._dialog_kind == "results", "results screen appears")
	await frames(10)
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "results fit the viewport")
	check(s.hud.results != null and s.hud.results.first_button() != null and s.hud.results.first_button().text.begins_with("Play again"),
		"with Play again, Main menu and Quit")
	await m_emote_check(s)
	await frames(20)
	var card: Dictionary = s.hud.results._cards.get(s.player.id, {})
	check(s.m.ribbons.get(s.player.id, "") == "pancake" and not card.is_empty() and (card["ribbon"] as Control).visible
		and (card["ribbon_title"] as Label).text == "PANCAKE", "a Silly Ribbon on your results card (PANCAKE)")
	await shot("14_results")
	s.hud.results.first_button().pressed.emit()
	await until_loaded(s)
	await frames(30)
	check(main.session != null and main.session != s and not main.session.m.over, "rematch starts a fresh match")
	main.session.hud._exit()
	await frames(10)
	check(main.menu != null and main.session == null, "quit returns to the main menu")

	# --- Free Build -------------------------------------------------------
	main.start_match({"mode": "free", "seed": 5, "goal": 9999, "team": 0, "class": "maestro", "team_size": 1})
	await until_loaded()
	await frames(30)
	s = main.session
	_hear(s)
	check(s.m.free_mode and s.m.rats.size() == 1 and s.player.class_id == "maestro", "Free Build starts solo as Chisel Maestro")
	await hud_holds_still(s, "Free Build (the Maestro's six cheese)", func() -> void:
		s.player.carried = 3
		s.player.gear = "bubbles")
	await press("fly")
	check(s.player.flying, "N toggles creative flight")
	s.player.position = Vector3(40, 44, 24)
	s.ctl.yaw = -PI / 2.0
	s.ctl.pitch = -0.5
	await frames(20)
	await shot("15_free_build_overview")
	for i in 600:   # (keys wait until the loading screen has gone)
		if not s.m.bot_holds.has("local"):
			break
		await get_tree().process_frame
	DirAccess.remove_absolute("user://maps/free_build.bwmap")
	await press("save_map")
	check(FileAccess.file_exists("user://maps/free_build.bwmap"), "F5 saves the map")
	# --- chisel, pantograph, Mobile TNT and siege machines, in the real game ----
	s.player.flying = false
	var w := s.m.world
	var pad := Vector3i(30, w.surface_y(30, 12) + 1, 12)
	for dx in range(-6, 13):
		for dz in range(-7, 8):
			w.set_block(pad + Vector3i(dx, -1, dz), Blocks.STONE)
			for dy in 9:
				w.set_block(pad + Vector3i(dx, dy, dz), Blocks.AIR)
	s.player.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
	s.player.vel = Vector3.ZERO
	var block := pad + Vector3i(2, 0, 0)
	w.set_block(block, Blocks.STONE)
	w.set_block(block + Vector3i(0, 1, 0), Blocks.ICE)
	s.ctl.first_person = true
	look_at(s, Vector3(block) + Vector3(0.0, 0.6, 0.5))
	await frames(8)
	s.ctl.select("blocks", "chisel")
	await frames(2)
	check(s.ctl.tool == PlayerController.Tool.CHISEL, "the chisel is in the Build menu (F)")
	check(s.ctl.aim.has("micro") and Vector3i(s.ctl.aim["cell"]) == block, "chisel targets a single microvoxel of the aimed block")
	for my in range(2, 7):
		for mz in range(2, 5):
			for mx in range(0, 7):
				s.player.chisel_cd = 0.0
				s.player.stamina = 1000.0
				s.m.try_chisel_remove(s.player, block, Vector3i(mx, my, mz))
	check(w.has_micro(block) and w.micro_count(block) == 343 - 105, "carving removes exactly the chosen microvoxels (%d left)" % w.micro_count(block))
	await frames(6)
	check(s.ctl.aim.is_empty() or Vector3i(s.ctl.aim["cell"]) != block, "the crosshair now sees straight through the carved tunnel")
	# (a step back first: the new microvoxel goes on the face toward you, and
	# the game rightly refuses to build it inside your own rat)
	s.player.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
	s.player.vel = Vector3.ZERO
	look_at(s, Vector3(block) + Vector3(0.0, 0.15, 0.5))
	await frames(6)
	await wait(0.2)   # chisel cooldown
	var before_add := w.micro_count(block)
	await press("place")
	check(w.micro_count(block) + w.micro_count(block + Vector3i(-1, 0, 0)) == before_add + 1 or w.micro_count(block) == before_add + 1, "right mouse adds one microvoxel")
	await frames(6)
	await shot("16_chisel")
	# pantograph: copy the carved block and the ice on top of it, rotate, preview, paste
	s.ctl.select("blocks", "pantograph")
	await frames(2)
	check(s.ctl.tool == PlayerController.Tool.PANTOGRAPH, "the pantograph is in the Build menu (F)")
	s.ctl.corner = block
	s.ctl.corner_set = true
	look_at(s, Vector3(block) + Vector3(0.0, 1.5, 0.5))   # second corner: the ice block on top
	await frames(6)
	s.ctl._pantograph_click()
	check(s.ctl.blueprint != null and s.ctl.blueprint.size == Vector3i(1, 2, 1), "two corners copy the region")
	var bp_before: Blueprint = s.ctl.blueprint
	s.ctl.blueprint_turn("rotate")
	check(s.ctl.blueprint != bp_before, "the C menu turns the blueprint")
	look_at(s, Vector3(pad) + Vector3(2.5, -0.01, 2.5))
	await frames(8)
	await shot("17_pantograph_preview")
	var origin: Vector3i = s.ctl.paste_origin() if not s.ctl.aim.is_empty() else Vector3i.ZERO
	await press("place")
	check(w.has_micro(origin) and w.get_cell(origin + Vector3i(0, 1, 0)) == Blocks.ICE, "paste rebuilds the carved block and the block above it")
	check(w.micro_count(origin) == w.micro_count(block), "pasted copy has the same microvoxel count")
	s.ctl.select("blocks", "dirt")
	check(s.ctl.tool == PlayerController.Tool.DIG and s.ctl.cat == "blocks", "back to placing blocks")
	# Mobile TNT thrown with Q
	s.ctl.first_person = false
	look_at(s, Vector3(pad) + Vector3(8.5, 3.0, -3.5))
	await frames(4)
	await use_gadget(s, "dynamite")
	check(s.m.dynamite.sticks.size() == 1, "right mouse throws a stick of Mobile TNT")
	await wait(0.5)
	await shot("18_dynamite_in_flight")
	await wait(Config.DYNAMITE_FUSE)
	check(s.m.dynamite.sticks.is_empty(), "it explodes when the fuse runs out")
	check(s.player.position.y > -4.0 and not s.m.over, "the blast hurts nobody")
	# the Clothesline: the first click sticks a pin in, another hand puts it away
	s.ctl.first_person = true
	s.player.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
	s.player.vel = Vector3.ZERO
	look_at(s, Vector3(pad) + Vector3(2.5, 0.0, 0.5))
	await frames(4)
	s.player.gadgets["zipline"] = 1
	s.ctl.select("gadgets", "zipline")
	await frames(2)
	check(s.ctl.place_hint().ends_with("Pin the start"), "Clothesline in hand: the card says to pin the start (%s)" % s.ctl.place_hint())
	await press("place")
	await frames(2)
	var pinned: bool = s.m.zip.pending.has(s.player.id)
	var pin_cell: Vector3i = s.m.zip.pending[s.player.id]["cell"] if pinned else Vector3i.ZERO
	check(pinned and w.get_cell(pin_cell) == Blocks.ZIP_ANCHOR, "right mouse sticks the first pin in the face aimed at (%s)" % str(s.ctl.aim))
	check(int(s.player.gadgets.get("zipline", 0)) == 1, "nothing spent yet")
	await shot("18b_clothesline_first_pin")
	s.ctl.select("blocks", "dirt")
	await frames(3)
	check(s.m.zip.pending.is_empty() and w.get_cell(pin_cell) == Blocks.AIR, "switching to another item puts the lone pin away")
	s.ctl.first_person = false
	# siege machines: place, man with R, aim, work, leave
	for dz in range(-5, 6):
		for dy in 4:
			w.set_block(pad + Vector3i(10, dy, dz), Blocks.STONE)
	s.player.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
	s.player.vel = Vector3.ZERO
	var spots := {"cannon": pad + Vector3i(2, 0, 3), "crane": pad + Vector3i(6, 0, -2), "dozer": pad + Vector3i(9, 0, 3)}
	for kind: String in spots:
		s.player.position = Vector3(spots[kind]) + Vector3(-1.5, 0, 0.5)
		check(s.m.try_place_gadget(s.player, spots[kind], kind) == "", "%s placed" % kind)
	await frames(10)
	for kind: String in ["cannon", "crane", "dozer"]:
		var cell: Vector3i = spots[kind]
		s.player.position = Vector3(cell) + Vector3(-1.6, 0, 0.5)
		s.player.vel = Vector3.ZERO
		look_at(s, Vector3(cell) + Vector3(0.5, 0.5, 0.5))
		await frames(6)
		await press("interact")
		check(s.player.operating != -1, "R mans the %s" % kind)
		var mc: SiegeSystem.Machine = s.m.siege.machines.get(cell)
		s.ctl.yaw = -PI / 2.0
		s.ctl.pitch = 0.12
		await wait(0.3)
		if kind == "dozer":
			# the bulldozer isn't aimed with the mouse: A / D turn it a quarter at a time
			var y0 := mc.yaw if mc != null else 0.0
			await press("move_right")
			var turned := mc != null and absf(wrapf(mc.yaw - (snappedf(y0, PI / 2.0) - PI / 2.0), -PI, PI)) < 0.01
			await press("move_left")
			check(turned and absf(wrapf(mc.yaw - snappedf(y0, PI / 2.0), -PI, PI)) < 0.01, "D and A turn the dozer a quarter")
		else:
			check(mc != null and absf(mc.yaw - s.ctl.yaw) < 0.01, "the mouse aims the %s" % kind)
		var broken_before := count_block(w, pad + Vector3i(10, 0, -5), Vector3i(1, 4, 11), Blocks.STONE)
		for i in (1 if kind == "cannon" else 14):
			s.m.siege.fire(s.player)
			await wait(0.5 if kind == "crane" else 0.25)
		if kind == "cannon":
			await frames(2)
			await shot("19_cannon_shot_and_arc")
			await wait(1.2)
		elif kind == "crane":
			await shot("20_crane_swing")
		else:
			await shot("21_bulldozer")
		var broken_after := count_block(w, pad + Vector3i(10, 0, -5), Vector3i(1, 4, 11), Blocks.STONE)
		var damaged := 0
		for dc: Vector3i in w.damage:
			if dc.x == pad.x + 10:
				damaged += 1
		check(broken_after < broken_before or damaged > 0, "the %s chews the stone wall (%d -> %d blocks, %d cracked)" % [kind, broken_before, broken_after, damaged])
		await press("interact")
		check(s.player.operating == -1, "R leaves the %s" % kind)
	var x1 := s.player.position.x
	s.ctl.yaw = PI / 2.0
	Input.action_press("move_forward")
	await wait(0.4)
	Input.action_release("move_forward")
	check(s.player.position.x < x1 - 0.5, "normal movement works again after leaving a machine")
	s.player.position = Vector3(pad) + Vector3(-3.5, 2.0, 6.5)
	s.ctl.yaw = -PI / 2.0 + 0.55
	s.ctl.pitch = -0.2
	s.ctl.cam_dist = 6.0
	await frames(10)
	await shot("22_siege_yard")
	# --- v1.2: target outline, the thin belt laid on a floor, key swap, team blocks, water, lava ---
	check(Inputs.KEYS["pocket_flip_prev"][0] == KEY_Q and Inputs.KEYS["pocket_flip_next"][0] == KEY_E and not Inputs.KEYS.has("weapon")
		and Inputs.KEYS["quick_ability_1"][0] == KEY_T and Inputs.KEYS["interact"][0] == KEY_F, "Q / E flip a pocket, no R, T the ability, F pilots siege machines")
	s.ctl.first_person = true
	s.player.position = Vector3(pad) + Vector3(-3.5, 0, -4.5)
	s.player.vel = Vector3.ZERO
	s.player.gadgets["ladder"] = 5
	s.player.gadgets["conveyor"] = 5
	s.ctl.set_pick("ladder", false)
	s.ctl.pick_pocket(0)
	s.ctl.pick_pocket(3)   # (from another pocket: 4 pressed again would flip)
	check(s.player.equipped == "ladder", "4: the ladder, the Gizmos pocket's item")
	s.ctl.cycle_pocket(1)
	check(s.ctl.current() != "ladder" and s.ctl.sel == 0, "the wheel steps on from a gadget to the next pocket (now %s)" % s.ctl.current())
	s.ctl.select("gadgets", "conveyor")
	var floor_cell := pad + Vector3i(-2, -1, -5)
	look_at(s, Vector3(floor_cell) + Vector3(0.85, 1.0, 0.5))      # near the +X edge of the top face
	await frames(6)
	check(not s.ctl.aim.is_empty() and Vector3i(s.ctl.aim["cell"]) == floor_cell, "crosshair is on the floor block")
	check(s.ctl._highlight.visible and s.ctl.edge_dir.is_equal_approx(Vector3(1, 0, 0)), "the bright edge of the target square is the one nearest the crosshair (%s)" % str(s.ctl.edge_dir))
	await shot("23_target_outline")
	await press("place")
	check(w.get_cell(floor_cell + Vector3i(0, 1, 0)) == Blocks.CONV_XP and w.get_cell(floor_cell) != Blocks.CONV_XP, "Q lays the thin belt on the floor, running toward the bright edge")
	look_at(s, Vector3(floor_cell) + Vector3(-0.5, 1.0, 0.15))     # the block before it (not behind the belt), near its -Z edge
	await frames(6)
	await press("place")
	check(w.get_cell(floor_cell + Vector3i(-1, 1, 0)) == Blocks.CONV_ZN, "a different edge gives a different direction (%d)" % w.get_cell(floor_cell + Vector3i(-1, 1, 0)))
	# ladder stack via the real aim point
	var lad := pad + Vector3i(-2, 0, -3)
	w.set_block(lad, Blocks.LADDER)
	look_at(s, Vector3(lad) + Vector3(0.2, 0.8, 0.5))
	await frames(6)
	await use_gadget(s, "ladder")
	check(w.get_cell(lad + Vector3i(0, 1, 0)) == Blocks.LADDER, "Q on the top half of a ladder stacks one above")
	# team blocks, clear gates, water and lava for the camera
	for i in 3:
		w.set_block(pad + Vector3i(-5 + i, 0, 2), Blocks.TEAM_BLUE)
		w.set_block(pad + Vector3i(-5 + i, 0, 4), Blocks.TEAM_RED)
		w.set_block(pad + Vector3i(-1, i, 3), Blocks.GATE_BLUE)
		w.set_block(pad + Vector3i(0, i, 3), Blocks.GATE_RED)
	for dx in range(1, 5):
		for dz in range(1, 5):
			w.set_block(pad + Vector3i(dx, -1, dz), Blocks.WATER)
			w.set_block(pad + Vector3i(dx, -2, dz), Blocks.WATER)
			w.set_block(pad + Vector3i(dx, -3, dz), Blocks.BRICK if (dx + dz) % 2 == 0 else Blocks.GLOW)
	s.ctl.first_person = false
	s.player.position = Vector3(pad) + Vector3(-2.5, 0, 0.5)
	look_at(s, Vector3(pad) + Vector3(1.5, -1.5, 3.5))
	await frames(12)
	await shot("24_team_blocks_gates_water")
	s.ctl.first_person = true
	s.player.position = Vector3(pad) + Vector3(0.5, 0.6, 2.5)
	look_at(s, Vector3(pad) + Vector3(3.0, -2.0, 3.0))
	await frames(12)
	await shot("24b_water_closeup")
	s.player.position = Vector3(pad) + Vector3(-6.5, 0.3, 3.5)
	look_at(s, Vector3(pad) + Vector3(0.0, 1.2, 3.5))
	await frames(12)
	await shot("24c_gates_closeup")
	# --- v1.3: colour picker, painted blocks, painted microvoxels, highway layer ---
	s.ctl.first_person = true
	s.ctl.select("blocks", "dirt")
	s.player.position = Vector3(pad) + Vector3(-4.5, 0, -1.5)
	s.player.vel = Vector3.ZERO
	await press("tool_config")
	check(s.hud._dialog_kind == "colors", "C opens the colour picker")
	await frames(4)
	if s.hud._dialog != null:
		check(fits((s.hud._dialog as Control).get_child(1) as Control), "colour picker fits the viewport")
	await shot("27_colour_picker")
	s.hud.pick_color(5)
	await frames(3)
	check(s.hud._dialog == null and s.ctl.selected_color == 5 and s.ctl.painting(), "picking a colour closes the picker and switches to the Paint slot")
	var paint_floor := pad + Vector3i(-3, -1, -3)
	for k in 3:
		s.ctl.selected_color = k * 2
		look_at(s, Vector3(paint_floor + Vector3i(0, 0, k)) + Vector3(0.5, 1.0, 0.5))    # top face of three floor blocks
		await frames(5)
		await press("place")
	var stacked := 0
	for k in 3:
		if w.get_cell(paint_floor + Vector3i(0, 1, k)) == Blocks.PAINT_0 + k * 2:
			stacked += 1
	check(stacked == 3, "right mouse places painted blocks in whichever colour is picked (%d of 3)" % stacked)
	s.ctl.select("blocks", "paint")
	check(s.ctl.painting(), "painted blocks are in the Blocks pocket")
	# chisel a dab of colour onto plain stone
	var plain := pad + Vector3i(-3, 0, 0)
	w.set_block(plain, Blocks.STONE)
	s.ctl.select("blocks", "chisel")
	s.ctl.selected_color = 0
	look_at(s, Vector3(plain) + Vector3(0.0, 0.5, 0.5))
	await frames(6)
	for i in 5:
		await wait(0.15)
		await press("place")
	var dabs := 0
	for cc: Vector3i in [plain, plain + Vector3i(-1, 0, 0)]:
		if w.has_micro(cc):
			for b in (w.micro[cc] as PackedByteArray):
				if b >= 2 or (b == 1 and Blocks.is_paint(w.get_cell(cc))):
					dabs += 1
	check(dabs >= 1, "with the chisel, right mouse adds painted microvoxels (%d)" % dabs)
	s.ctl.select("blocks")
	var road_floor := pad + Vector3i(-5, -1, -3)
	look_at(s, Vector3(road_floor) + Vector3(0.5, 1.0, 0.5))
	await frames(6)
	await use_gadget(s, "highway")
	check(w.get_cell(road_floor + Vector3i(0, 1, 0)) == Blocks.HIGHWAY and w.get_cell(road_floor) == Blocks.STONE, "Q lays a highway on top of the floor block, which stays")
	w.set_block(road_floor + Vector3i(1, 1, 0), Blocks.HIGHWAY)
	w.set_block(road_floor + Vector3i(2, 1, 0), Blocks.HIGHWAY)
	for k in Blocks.PALETTE_SIZE:      # the whole palette as a little wall, for the camera
		w.set_block(pad + Vector3i(-6 + k % 6, 1 + k / 6, -6), Blocks.PAINT_0 + k)
	s.player.flying = false
	s.player.position = Vector3(pad) + Vector3(-3.5, 0.0, 1.5)
	s.player.vel = Vector3.ZERO
	await frames(10)
	look_at(s, Vector3(pad) + Vector3(-3.5, 0.6, -4.0))
	await frames(12)
	await shot("28_painted_blocks_and_highway")
	var pool := Vector3i(-1, -1, -1)
	for cy in range(6, 16):
		for cz in range(4, VoxelWorld.SZ - 4):
			for cx in range(4, VoxelWorld.SX - 4):
				if pool.y < 0 and w.get_block(cx, cy, cz) == Blocks.LAVA and w.get_block(cx, cy + 2, cz) == Blocks.AIR and w.get_block(cx + 2, cy, cz) == Blocks.LAVA and w.get_block(cx - 2, cy, cz) == Blocks.LAVA:
					pool = Vector3i(cx, cy, cz)
	check(pool.y > 0, "an underground lava pool exists on this map")
	if pool.y > 0:
		s.player.flying = true
		s.ctl.first_person = true
		s.player.position = Vector3(pool) + Vector3(0.5, 1.6, 0.5)
		s.ctl.yaw = 0.6
		s.ctl.pitch = -0.45
		await frames(12)
		await shot("25_lava_pool")
		# open the basin wall and watch it run
		var before_lava := count_block(w, pool + Vector3i(-8, -6, -8), Vector3i(17, 8, 17), Blocks.LAVA)
		for dx in range(1, 9):
			for dy in range(-1, 2):
				if w.get_cell(pool + Vector3i(dx, dy, 0)) != Blocks.LAVA:
					w.set_block(pool + Vector3i(dx, dy, 0), Blocks.AIR)
		for dx in range(5, 9):
			for dy in range(-5, -1):
				w.set_block(pool + Vector3i(dx, dy, 0), Blocks.AIR)
		await wait(4.0)
		var after_lava := count_block(w, pool + Vector3i(-8, -6, -8), Vector3i(17, 8, 17), Blocks.LAVA)
		check(after_lava > before_lava, "lava runs out through a breach and down the drop (%d -> %d blocks)" % [before_lava, after_lava])
		s.ctl.yaw = -PI / 2.0
		s.ctl.pitch = -0.5
		await frames(8)
		await shot("26_lava_flowing")
	# --- Mechanical Menagerie: the day / night clock in the machines box ---
	main.session.hud._exit()
	await frames(10)
	main.start_match({"mode": "menagerie", "seed": 77, "goal": 9999, "team": 0, "class": "digger", "team_size": 1})
	await until_loaded()
	for i in 600:
		await frames(1)
		if main.find_children("*", "LoadingScreen", true, false).is_empty():
			break
	await frames(30)
	s = main.session
	var hud: Hud = s.hud
	check(s.m.menagerie.on and hud._mm_clock != null and hud._mm_clock.is_visible_in_tree(), "the Menagerie ribbon has the day / night clock")
	check(hud._mm_clock.text.begins_with("DAY 1") and hud._mm_clock.text.ends_with("left") and hud._score_labels[1].text.ends_with("machines")
		and hud._score_labels[0].text.begins_with("VAULT"), "VAULT n | DAY 1 - time left | n machines (%s)" % hud.objective_text())
	check(hud._ribbon.is_ancestor_of(hud._mm_clock) and hud._ribbon.is_ancestor_of(hud._score_labels[1]) and fits(hud._mm_clock) and fits(hud._score_labels[1]),
		"all in the one ribbon, on screen")
	s.m.menagerie.phase_t = 5.0
	await frames(3)
	s.m.menagerie.phase_t = 0.01
	await wait(0.5)
	check(hud._mm_clock.text.begins_with("NIGHT 1"), "and turns to the night when it falls (%s)" % hud._mm_clock.text)
	await shot("29_menagerie_clock")
	# a respawn's shield, a clamp and a big pouch: the ID card keeps its place
	await hud_holds_still(s, "Menagerie respawn", func() -> void:
		s.player.mm_grace = 5.0
		s.player.mites = 2
		s.player.mm_hits = 2)
	check(hud._shield_icon.is_visible_in_tree() and hud._team_label.text.begins_with("Clamped"), "the shield shows (over the portrait) and the clamp has the line")
	await shot("30_menagerie_respawn_hud")
	main.queue_free()
	await frames(3)
	print("---- smoke: %d failed ----" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
