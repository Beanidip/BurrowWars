class_name Hud
extends CanvasLayer
## In-match interface: scoreboard, stamina, hotbar, ability cards, toasts,
## world markers, plus the workshop / inventory / pause / results dialogs.
## Reads match state every frame; all purchases and class changes go through
## the Match authority.

signal exit_requested
signal rematch_requested(to_lobby: bool)   # the results screen: the next game (or the host: back to the lobby)
signal start_requested       # the host pressed Start in the lobby

const MAT_SHORT := ["Dirt", "Stone", "Ice", "Obsid."]

var m: Match
var rat: Rat
var ctl: PlayerController

var _root: Control
var _score_labels: Array[Label] = []
var _score_bars: Array[ProgressBar] = []
var _mult: Label
var _mm_clock: Label   # (Menagerie) the day or night and its time left, under the machine count
var _mult2: Label                   # (the right-hand corner box)
var _score_strip: Control           # scores either side of the stamina bar, just above the hotbar
var _corner_boxes: Array[Control] = []
var _lobby_banner: Label
var _setup_banner: Label          # the Setup Phase: time left and what's allowed
var _setup_banner_box: Control
var _countdown: Label             # ...and its last ten seconds, big
var _stamina: ProgressBar
var _class_icon: TextureRect
var _team_label: Label
var _scrap_label: Label
var _pad_tiles: Dictionary = {}    # shortcut (up / left / right / down) -> its tile on the + pad
var _belt_items: Array[PanelContainer] = []   # the nine hotbar slots
var _bumpers: Array[PanelContainer] = []      # the LB / RB caps either side of the bar
var _pack_key: Label                # "[I] Pack"
var _pack_hl := ""                  # the Pack entry under the mouse / controller focus (what a key press assigns)
var _pack_tiles: Dictionary = {}    # entry -> its button in the Pack
var _pack_info: Label               # the Pack's line about the highlighted entry
var _pack_bar: Array[PanelContainer] = []     # the Pack's own copy of the hotbar...
var _pack_pad: Dictionary = {}                 # ...and of the + pad
var _style_slot_sel: StyleBox       # the selected hotbar slot: one gold outline
const SLOT_GOLD := Color(1.0, 0.78, 0.25)
const SLOT_PX := 58                 # a hotbar slot is a square this big
const PAD_PX := 46                  # and a shortcut tile on the + pad this big
var _wheel_key := ""
var _hint_rows: Array = []        # [action, key cap, label, row] per key hint in the right panel
var _ability_ids: Array = []
var _stash_labels: Dictionary = {}   # resource -> Label in the stash section
var _status: Label
var _cheese_row: HBoxContainer
var _mm_banner: Label            # Menagerie: knocked out / protected countdowns, mid-screen
var _mm_down_t := -1.0           # seconds left knocked out (the colony's own count, sent to players' games)
var _bottom: VBoxContainer      # target line, stamina and the hotbar, centred at the bottom
var _hotbar: HBoxContainer
var _side_panels: Array[Control] = []   # the corner panels; lifted above the hotbar when it would run under them
var _hint: Label
var _target: Label
var _toasts: VBoxContainer
var _marker_labels: Array[HBoxContainer] = []   # an icon (or text) and the distance, per marker in view
## Markers drawn as a little picture (and the distance) rather than words.
const MARKER_ICONS := {"Beacon": "beacon", "Cheese": "cheese", "Home": "home", "Cheese here": "cheese", "Cheese!": "cheese", "RAID!": "raid"}
var _dialog: Control
var results: ResultsScreen      # the end-of-match screen, once it is up
var _dialog_kind := ""
var _dialog_notice: Label
var _dialog_scrap: Label
var _owned_labels: Array[Label] = []
var _price_labels: Dictionary = {}   # workshop item id -> its row price (kept live: the colony pool and your pack change)
var _buy_button: Button = null
var _buy_id := ""
var _crosshair: Control
var _style_slot: StyleBox
var _style_slot_on: StyleBox
var _cheese_tex: Texture2D
var _focus_pick: Control        # where a controller's focus starts in the open dialog
var shop_page := "all"           # the workshop category showing: "all" or one of SHOP_CATS
var shop_pick := ""              # the item picked in the workshop list
var _swatch: Panel               # the Colours tab's preview block...
var _swatch_name: Label
var _swatch_kind: Label
var _stash_pick := "scrap"       # the resource picked on the Stash tab...
var _stash_amount := 10          # ...and how much each Put / Take moves (9999: all)
var _stash_rows: Dictionary = {}
var _stash_amount_buttons: Dictionary = {}
var _shop_tabs: Dictionary = {}  # page -> its button down the left of the workshop
var _shop_rows: Dictionary = {}  # item id -> its row in the list
var _shop_card: HBoxContainer    # the picked item's card under the list
var pause_page := ""            # the pause menu page showing
var _pause_last := "sound"       # ...and the one it opens on next time
var _pause_tabs: Dictionary = {}  # page -> its button along the top of the pause menu
var _pause_body: VBoxContainer   # where the chosen page's options go
var _want_capture := false      # play is on: the mouse should be captured
var _had_capture := false       # (browser) we had it, so losing it means Esc was pressed
var _click_hint: Label          # (browser) "Click to play" while the page has the mouse
var _code := CheatCode.new()    # Up Up Down Down Left Right Left Right B A, in the playground

## Workshop, pack and paint pots are tabs of one dialog, so a controller can
## reach all three (LB / RB switch between them).
const MENU_SIZE := UiKit.MENU_SIZE   # every in-game menu tab and the Esc menu: one size, so nothing resizes
const TABS := ["workshop", "stash", "class", "inventory", "colors"]   # the in-game menu's tabs (B opens it)
const TAB_NAMES := {"workshop": "Workshop", "stash": "Stash", "class": "Class", "inventory": "Pack", "colors": "Colours"}
const TAB_ICONS := {"workshop": "pickaxe", "stash": "stash", "class": "helmet", "inventory": "pack", "colors": "paint"}
const TAB_KEYS := {"workshop": "workshop", "inventory": "inventory", "colors": "tool_config"}
## The pause menu's pages: buttons along its top, the chosen one's options below.
const PAUSE_PAGES := {"controls": "Controls", "video": "Video", "sound": "Sound",
	"controller": "Controller", "help": "How to Play"}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	if ResourceLoader.exists("res://assets/ui/burrow_cheese_small.png"):
		_cheese_tex = load("res://assets/ui/burrow_cheese_small.png")
	_style_slot = UiKit.skin("slot.png", 8, UiKit.box(Color(0.12, 0.08, 0.05, 0.85), UiKit.WOOD_LIGHT, 8, 2, 6), 6, 4)
	_style_slot_on = UiKit.skin("slot_on.png", 8, UiKit.box(Color(0.22, 0.15, 0.08, 0.95), UiKit.BRASS, 8, 3, 6), 6, 4, UiKit.GLOW)
	_style_slot_sel = UiKit.box(Color(0.20, 0.14, 0.08, 0.95), SLOT_GOLD, 8, 3, 6)
	_build_top()
	_build_bottom()
	_build_crosshair()
	if OS.has_feature("web"):
		_click_hint = UiKit.label("Click to play", 28, UiKit.PAPER)
		_click_hint.add_theme_stylebox_override("normal", UiKit.box(Color(0.1, 0.07, 0.05, 0.85), UiKit.BRASS, 10, 2, 14))
		_click_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_click_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_click_hint.grow_vertical = Control.GROW_DIRECTION_BOTH
		_click_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_click_hint.visible = false
		_root.add_child(_click_hint)
	m.toast.connect(_on_toast)
	m.won.connect(_on_won)
	if m.over:
		_on_won.call_deferred(m.winner)   # (joined during the results: the ending came before we did)
	ctl.notice.connect(func(text: String) -> void: _push_toast(text, UiKit.PAPER))
	ctl.config_requested.connect(_on_tool_config)
	_capture(true)
	if m.lobby:
		_push_toast("The playground! Everything is free and you wear a jetpack (%s). Man a cannon (%s) and fling your friends at the bullseye." % [
			Inputs.key_name(PlayerController.PAD_ACTION["left"]), Inputs.key_name("interact")], UiKit.BRASS)
	elif m.free_mode:
		_push_toast("Free Build: N toggles flight, F5 saves the map, F9 loads it. Everything is free.", UiKit.BRASS)
	elif m.menagerie.on:
		_push_toast("MECHANICAL MENAGERIE: everyone is one colony. By day gather scrap, build sentries (B) and wreck the machines' nests; by night guard the vault. R: your Equipment - the Pump Gun (left mouse pumps a machine till it bursts) and the Tinker Wrench (left whacks, right repairs / upgrades).", UiKit.BRASS)
	elif m.scrap_race:
		_push_toast("SCRAP RACE: mine orange scrap and carry it home to bank it. First to %d scrap wins! Cheese you bank makes your team's scrap worth more." % m.goal, UiKit.BRASS)
	else:
		_push_toast("Dig for golden cheese and carry it back to your base. First to %d wins!" % m.goal, UiKit.BRASS)
	if m.has_mutator("meteors") and not m.free_mode:
		_push_toast("METEOR SHOWER: when a red ring appears, get out of it! Each meteor leaves scrap in its crater.", Color(1.0, 0.55, 0.3))
	if m.has_mutator("lava_rise") and not m.free_mode:
		_push_toast("LAVA RISE: from 1 minute in, lava climbs up from the bottom of the map. Don't dig too deep for too long!", Color(1.0, 0.45, 0.2))
	if m.has_mutator("flash_freeze") and not m.free_mode:
		_push_toast("FLASH FREEZE: at 45 seconds every drop of water turns to ice.", Color(0.6, 0.85, 1.0))
	var mods: Array[String] = []
	for id: String in Mutators.MODIFIERS:
		if m.has_mutator(id) and not m.free_mode and id != "setup_phase":   # (setup has its own note)
			mods.append(String(Mutators.NAMES[id]))
	if not mods.is_empty():
		_push_toast("MODIFIERS: " + ", ".join(mods), Color(0.75, 0.9, 1.0))
	if m.setup_phase.enabled():
		_push_toast("SETUP PHASE: 2 minutes to build on your side of the wall. No cheese yet. At 1:00 Scouts can slip through to lay traps - bonk any that get across!", Color(0.85, 0.87, 0.92))
	if m.has_mutator("cat_attack") and not m.free_mode:
		_push_toast("CAT ATTACK: when a paw's shadow grows over you, RUN - or get squished and sent home.", Color(1.0, 0.7, 0.4))
	if m.has_mutator("fungal") and not m.free_mode:
		_push_toast("FUNGAL OUTBREAK: giant mushrooms will sprout across the battlefield.", Color(0.95, 0.5, 0.5))
	if m.infinite:
		_push_toast("CHEAT CODE: infinite scrap, materials and gadgets for everyone this match!", Color(1.0, 0.85, 0.3))


func _capture(on: bool) -> void:
	_want_capture = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _web_capture() -> void:
	## In a browser the page owns the mouse: Esc takes it back before the game
	## hears the key, and capturing it again needs a click. So: losing it
	## mid-play pauses, and without it a "Click to play" prompt shows.
	if _click_hint == null:
		return
	var playing := _want_capture and _dialog == null and not m.over
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if playing and captured:
		_had_capture = true
	elif playing and _had_capture:
		_had_capture = false
		open_dialog("pause")
		playing = false
	_click_hint.visible = playing and not captured


func _input(event: InputEvent) -> void:
	if _pack_input(event):
		get_viewport().set_input_as_handled()
		return
	# the playground's cheat code: once it's under way, its keys and buttons
	# do nothing else (so B doesn't open the workshop, A doesn't jump)
	if m.lobby and _dialog == null:
		var got := _code.feed(CheatCode.token(event), Time.get_ticks_msec() / 1000.0)
		if got >= 2:
			get_viewport().set_input_as_handled()
		if got == CheatCode.CODE.size():
			var said := m.cheat_infinite(rat)
			if said != "":
				_push_toast(said, UiKit.PAPER)
			return
	# (browser) the click that takes the mouse back is not a dig
	if _click_hint != null and _click_hint.visible and event is InputEventMouseButton and event.is_pressed():
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- layout

func _build_top() -> void:
	## The scores (shown in a strip above the hotbar: _build_bottom), the
	## scrap value (in a box in each bottom corner), the banners and messages.
	for t in 2:
		var l := UiKit.label("0", 28, UiKit.TEAM[t].lightened(0.1))
		l.add_theme_constant_override("outline_size", 5)
		_fixed(l, 270)   # (a fixed width: a score changing never moves the bars)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if t == 0 else HORIZONTAL_ALIGNMENT_LEFT
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(270, 20)
		bar.show_percentage = false
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UiKit.box(Color(0.06, 0.05, 0.05, 0.9), UiKit.TEAM[t].darkened(0.1), 9, 2, 0))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.TEAM[t], UiKit.TEAM[t].lightened(0.35), 9, 2, 0))
		if t == 1:
			bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
		if m.free_mode:
			l.add_theme_color_override("font_color", UiKit.BRASS.lightened(0.2) if t == 0 else UiKit.PAPER)   # (the mode's name, not a team)
		_score_labels.append(l)
		_score_bars.append(bar)
	# the match info (what scrap is worth; in the Menagerie the clock and the
	# goal): kept up to date here but shown in the Esc menu, not on screen
	for side in 2:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", _plate(14, 6))
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_vertical = Control.SIZE_SHRINK_END
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		box.add_child(v)
		var coin := Icons.rect("nest" if m.menagerie.on else ("scrap" if m.scrap_race else "cheese"), 24)
		coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(coin)
		var l := _fixed(UiKit.label("", 15, UiKit.BRASS.lightened(0.2)), 300)
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		if side == 0:
			_mult = l
		else:
			_mult2 = l
		box.visible = false   # (the corner boxes are gone from the screen: see match_info())
		_corner_boxes.append(box)
	if m.lobby:
		var banner := UiKit.panel()
		banner.add_theme_stylebox_override("panel", UiKit.box(Color(0.12, 0.08, 0.05, 0.85), UiKit.BRASS, 10, 2, 8))
		banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		banner.position.y = 8
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lobby_banner = UiKit.label("", 22, UiKit.BRASS)
		_lobby_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.add_child(_lobby_banner)
		_root.add_child(banner)
	if m.setup_phase.enabled():
		var sb := UiKit.panel()
		sb.add_theme_stylebox_override("panel", UiKit.box(Color(0.12, 0.12, 0.14, 0.85), Color(0.65, 0.66, 0.7), 10, 2, 8))
		sb.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		sb.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sb.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sb.offset_bottom = -150   # (just above the stamina bar and the target line, clear of the messages at the top)
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_setup_banner = UiKit.label("", 20, UiKit.PAPER)
		_setup_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.add_child(_setup_banner)
		_root.add_child(sb)
		_setup_banner_box = sb
		_countdown = UiKit.label("", 120, UiKit.BRASS)
		_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_countdown.grow_vertical = Control.GROW_DIRECTION_BOTH
		_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_countdown.add_theme_constant_override("outline_size", 14)
		_countdown.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_countdown.visible = false
		_root.add_child(_countdown)
	if m.menagerie.on:
		_mm_banner = UiKit.label("", 30, Color(1.0, 0.75, 0.9))
		_mm_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_mm_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_mm_banner.offset_top = 60
		_mm_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mm_banner.add_theme_constant_override("outline_size", 8)
		_mm_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_mm_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_mm_banner)
	# alerts and messages: top right, out of the way of the crosshair, see-through
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_right = -14
	_toasts.offset_left = -14 - TOAST_W
	_toasts.offset_top = 14   # (the scores moved down to the strip above the hotbar)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.add_theme_constant_override("separation", 4)
	_toasts.modulate = Color(1, 1, 1, 0.78)
	_root.add_child(_toasts)


func _plate(pad_h := 12, pad_v := 8) -> StyleBox:
	## The dark plate behind the score bar and the corner panels.
	return UiKit.skin("hud_plate.png", 12, UiKit.box(Color(0.12, 0.09, 0.07, 0.88), UiKit.BRASS.darkened(0.35), 10, 2, 8), pad_h, pad_v)


func _key(text: String) -> PanelContainer:
	## A key cap with a key's name on it (its label is child 0, to update).
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.skin("keycap.png", 8, UiKit.box(Color(0.84, 0.81, 0.75), Color(0.1, 0.07, 0.05), 4, 2, 2), 6, 1))
	p.custom_minimum_size = Vector2(26, 24)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UiKit.label(text, 13, UiKit.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	p.add_child(l)
	return p


static func _key_text(p: PanelContainer, text: String) -> void:
	text = {"Escape": "Esc", "Control": "Ctrl", "Space": "Space"}.get(text, text)
	var l := p.get_child(0) as Label
	if l.text != text:
		l.text = text


func _build_bottom() -> void:
	## One bar along the bottom (as in the mock-up): you and your team, scrap
	## and cheese carried, the Q gadget and gear, the hotbar, your abilities
	## and the other keys; the stamina bar on a tab on top of it; and what the
	## crosshair is on just above that.
	var bottom := VBoxContainer.new()
	_bottom = bottom
	# (placed and scaled every frame by _fit_bottom, so it always fits the screen)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 0)
	_root.add_child(bottom)
	# the corner boxes, with what the crosshair is on between them
	var over := HBoxContainer.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_corner_boxes[0])
	_target = UiKit.label("", 15, UiKit.PAPER)
	_target.add_theme_constant_override("outline_size", 4)
	_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target.clip_text = true   # (a long name never widens the bar)
	_target.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target.size_flags_vertical = Control.SIZE_SHRINK_END
	over.add_child(_target)
	over.add_child(_corner_boxes[1])
	bottom.add_child(over)
	# the score strip: our score and bar, the stamina bar, theirs
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiKit.box(Color(0.10, 0.08, 0.07, 0.86), UiKit.BRASS.darkened(0.45), 4, 1, 4))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_strip = strip
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 14)
	strip.add_child(sh)
	sh.add_child(_score_labels[0])
	sh.add_child(_score_bars[0])
	_stamina = ProgressBar.new()
	_stamina.custom_minimum_size = Vector2(300, 14)
	_stamina.show_percentage = false
	_stamina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamina.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(_stamina)
	sh.add_child(_score_bars[1])
	if m.menagerie.on:
		# the Menagerie's right-hand box: the machines, and under them which
		# day or night it is and how long it has left
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_score_labels[1].add_theme_font_size_override("font_size", 22)
		col.add_child(_score_labels[1])
		_mm_clock = _fixed(UiKit.label("", 16, UiKit.BRASS.lightened(0.2)), 270)
		_mm_clock.add_theme_constant_override("outline_size", 4)
		col.add_child(_mm_clock)
		sh.add_child(col)
	else:
		sh.add_child(_score_labels[1])
	for t in 2:
		if m.free_mode:
			_score_bars[t].modulate.a = 0.0   # (Free Build and the playground: no score - the strip names the mode; the
			                                  # bars keep their room so the bottom bar is the same size in every mode)
	bottom.add_child(strip)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _plate(10, 7))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	# you: portrait in a ring, class and team
	var ring := TextureRect.new()
	ring.texture = UiKit.tex("portrait_ring.png")
	ring.custom_minimum_size = Vector2(58, 58)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_class_icon = TextureRect.new()
	_class_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_class_icon.offset_left = 9
	_class_icon.offset_top = 7
	_class_icon.offset_right = -9
	_class_icon.offset_bottom = -9
	_class_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_class_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_class_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.add_child(_class_icon)
	row.add_child(ring)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.custom_minimum_size = Vector2(120, 0)
	_status = _fixed(UiKit.label("", 19), 120)
	_status.add_theme_constant_override("outline_size", 5)
	who.add_child(_status)
	_team_label = _fixed(UiKit.label(Match.TEAM_NAMES[rat.team] + " Team", 14, UiKit.TEAM[rat.team].lightened(0.2)), 120)
	_team_label.add_theme_constant_override("outline_size", 4)
	who.add_child(_team_label)
	row.add_child(who)
	row.add_child(VSeparator.new())
	# scrap, and the cheese you carry
	var purse := VBoxContainer.new()
	purse.add_theme_constant_override("separation", 0)
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	var coin := HBoxContainer.new()
	coin.add_theme_constant_override("separation", 6)
	coin.add_child(Icons.rect("scrap", 24))
	_scrap_label = _fixed(UiKit.label("", 19, UiKit.BRASS.lightened(0.25)), 84)
	_scrap_label.add_theme_constant_override("outline_size", 5)
	coin.add_child(_scrap_label)
	purse.add_child(coin)
	_cheese_row = HBoxContainer.new()
	_cheese_row.custom_minimum_size = Vector2(0, 22)
	_cheese_row.add_theme_constant_override("separation", 0)
	purse.add_child(_cheese_row)
	row.add_child(purse)
	row.add_child(VSeparator.new())
	# the shortcut pad: four tiles in a + (Q top, E left, R right, T bottom)
	_pad_tiles.clear()
	row.add_child(_make_plus(_pad_tiles))
	row.add_child(VSeparator.new())
	# one continuous bar of nine slots, LB / RB either side
	var hot := HBoxContainer.new()
	_hotbar = hot
	hot.add_theme_constant_override("separation", 6)
	hot.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(hot)
	_bumpers.clear()
	_bumpers.append(_key(""))
	_bumpers[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hot.add_child(_bumpers[0])
	_belt_items.clear()
	for i in PlayerController.SLOTS:
		var it := _slot("", "")
		it.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)   # (square, and not stretched to the bar's height)
		it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hot.add_child(it)
		_belt_items.append(it)
	_bumpers.append(_key(""))
	_bumpers[1].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hot.add_child(_bumpers[1])
	row.add_child(VSeparator.new())
	# the mouse wheel steps through the bar
	var wheel := _WheelHint.new()
	wheel.custom_minimum_size = Vector2(34, 44)
	wheel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(wheel)
	row.add_child(VSeparator.new())
	# the Pack
	var keys_col := VBoxContainer.new()
	keys_col.add_theme_constant_override("separation", 0)
	keys_col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(keys_col)
	_pack_key = _fixed(UiKit.label("", 24, UiKit.PAPER), 132)
	_pack_key.add_theme_constant_override("outline_size", 5)
	_pack_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys_col.add_child(_pack_key)
	_hint_rows.clear()
	var hr := HBoxContainer.new()   # (and the workshop, smaller, under it)
	hr.add_theme_constant_override("separation", 5)
	hr.alignment = BoxContainer.ALIGNMENT_CENTER
	var cap := _key("")
	hr.add_child(cap)
	var wl := _fixed(UiKit.label("", 13, UiKit.PAPER.darkened(0.1)), 70)
	wl.add_theme_constant_override("outline_size", 4)
	hr.add_child(wl)
	keys_col.add_child(hr)
	_hint_rows.append(["workshop", cap, wl, hr])
	_hint = UiKit.label("", 12, UiKit.PAPER.darkened(0.2))   # (one line of hints, for tests and the odd extra)
	_hint.visible = false
	keys_col.add_child(_hint)


func _make_plus(tiles: Dictionary) -> GridContainer:
	## The shortcut pad as a +: four tiles (Q top, E left, R right, T bottom)
	## round a small brass diamond, put into tiles by direction. The HUD and
	## the Pack both draw it this way.
	var plus := GridContainer.new()
	plus.columns = 3
	plus.add_theme_constant_override("h_separation", 0)
	plus.add_theme_constant_override("v_separation", -14)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for cell in 9:
		var d := {1: "up", 3: "left", 5: "right", 7: "down"}.get(cell, "") as String
		if d != "":
			var tile := _slot("", "")
			tile.custom_minimum_size = Vector2(PAD_PX, PAD_PX)
			(tile.get_meta("count") as Label).visible = false
			(tile.get_meta("icon") as TextureRect).custom_minimum_size = Vector2(24, 24)
			plus.add_child(tile)
			tiles[d] = tile
		elif cell == 4:
			var mid := CenterContainer.new()
			mid.custom_minimum_size = Vector2(30, 30)
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(12, 12)
			dot.rotation = PI / 4.0
			dot.pivot_offset = Vector2(6, 6)
			dot.add_theme_stylebox_override("panel", UiKit.box(UiKit.BRASS.darkened(0.3), UiKit.BRASS.darkened(0.6), 2, 1, 0))
			mid.add_child(dot)
			plus.add_child(mid)
		else:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(30, 30)
			plus.add_child(gap)
	return plus


class _WheelHint:
	extends Control
	## A little mouse with arrows up and down: the wheel steps through the bar.
	func _draw() -> void:
		var c := UiKit.PAPER.darkened(0.15)
		var body := Rect2(Vector2(2, 8), Vector2(18, 28))
		draw_rect(body, Color(0.12, 0.09, 0.07, 0.9))
		draw_rect(body, c, false, 2.0)
		draw_line(Vector2(11, 8), Vector2(11, 18), c, 2.0)
		draw_rect(Rect2(Vector2(9.5, 11), Vector2(3, 5)), Hud.SLOT_GOLD)
		for s: float in [-1.0, 1.0]:
			var y := 22.0 + s * 9.0
			draw_line(Vector2(28, 22.0 + s * 3.0), Vector2(28, y), c, 2.0)
			draw_line(Vector2(28, y), Vector2(25, y - s * 3.0), c, 2.0)
			draw_line(Vector2(28, y), Vector2(31, y - s * 3.0), c, 2.0)


func _item_icon(it: String) -> Texture2D:
	if it == "paintbrush":
		return Icons.tex("paint")
	if it == "bonk":
		return Icons.tex("hammer")
	if it.begins_with("ability_"):
		var list: Array = rat.cls["abilities"]
		var k := int(it.substr(8)) - 1
		return Icons.tex(String(list[k][0])) if k < list.size() else null
	return Icons.tex(it)


func _item_count(it: String) -> String:
	## The little line under an item: how many, or its state.
	if it == "":
		return ""
	if ClassDefs.MATS.has(it):
		return "inf" if m.unlimited() else "x%d" % int(rat.mats.get(it, 0))
	match it:
		"paint", "paintbrush": return Inputs.key_name("tool_config")   # (the colours)
		"chisel": return "carve"
		"pantograph": return "copy"
		"wrench", "pumpgun", "bonk": return ""
		"cheese": return "x%d" % rat.carried
		"scrap": return "%d" % rat.scrap
		"ability_1", "ability_2":
			var cd := float(rat.ability_cd[int(it.substr(8)) - 1])
			return "%.0fs" % ceilf(cd) if cd > 0.0 else "ready"
	if ClassDefs.GEAR.has(it):
		if rat.shield_t > 0.0:
			return "up %.0fs" % ceilf(rat.shield_t)
		if it == "bubbles":
			return "on" if rat.bubbles_on else "off"
		if it != rat.gear:
			return "-"
		if it == "shroombag":
			return "x%d" % rat.shrooms
		return ("%.0fs" % ceilf(rat.gear_cd)) if rat.gear_cd > 0.0 else "ready"
	if it == "teleporter" and m.tele_next(rat) == "":
		return "out"
	return "inf" if m.unlimited() else "x%d" % int(rat.gadgets.get(it, 0))


func _fill_slot(slot: PanelContainer, key: String, it: String, on: bool) -> void:
	## (only what changed is touched: a style or texture set every frame makes
	## Godot redo the theme / layout work every frame)
	var k := slot.get_meta("key") as Label
	if k.text != key:
		k.text = key
	if String(slot.get_meta("item", "~")) != it:
		slot.set_meta("item", it)
		(slot.get_meta("icon") as TextureRect).texture = _item_icon(it)
	var cnt := slot.get_meta("count") as Label
	var c := _item_count(it)
	if cnt.text != c:
		cnt.text = c
	if bool(slot.get_meta("on", not on)) != on:
		slot.set_meta("on", on)
		slot.add_theme_stylebox_override("panel", _style_slot_sel if on else _style_slot)
	# an entry there's none of right now (a trap used up, no stone left), or a recharging ability: greyed
	var dim := it != "" and (not ctl.has_entry(it) or (it.begins_with("ability_") and float(rat.ability_cd[int(it.substr(8)) - 1]) > 0.0))
	var want := Color(0.55, 0.55, 0.55, 0.85) if dim else Color.WHITE
	var ic := slot.get_meta("icon") as TextureRect
	if ic.modulate != want:
		ic.modulate = want
	var chip: ColorRect = slot.get_meta("chip") if slot.has_meta("chip") else null
	var paint := it == "paint" or it == "paintbrush"
	if paint and chip == null:
		chip = ColorRect.new()
		chip.custom_minimum_size = Vector2(10, 10)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(slot.get_meta("head") as HBoxContainer).add_child(chip)
		slot.set_meta("chip", chip)
	if chip != null:
		chip.visible = paint
		chip.color = Blocks.paint_color(ctl.selected_color)


func _sync_belt() -> void:
	## The + pad (each shortcut with its key and entry) and the nine slots
	## (the selected one outlined in gold; a shortcut's entry in hand
	## outlines that shortcut instead).
	for d: String in PlayerController.PAD_DIRS:
		_fill_slot(_pad_tiles[d], Inputs.key_name(PlayerController.PAD_ACTION[d]), String(ctl.pad_slots[d]), ctl.hand != "" and ctl.hand_from == d)
	for i in PlayerController.SLOTS:
		_fill_slot(_belt_items[i], _num_key(i), ctl.hotbar[i] if i < ctl.hotbar.size() else "", ctl.hand == "" and i == ctl.sel)
	_key_text(_bumpers[0], Inputs.pad_name("prev_item"))
	_key_text(_bumpers[1], Inputs.pad_name("next_item"))
	var pk := "[%s] Pack" % Inputs.key_name("inventory")
	if _pack_key.text != pk:
		_pack_key.text = pk


func _num_key(k: int) -> String:
	## The key that picks hotbar slot k (1-9, as bound).
	if Inputs.using_pad:
		return str(k + 1)
	return Inputs.key_name("item_%d" % (k + 1))


func _on_tool_config() -> void:
	## C: the open tool's settings - the blueprint's turns for the
	## pantograph, otherwise the paint colours.
	if ctl.tool == PlayerController.Tool.PANTOGRAPH:
		open_dialog("blueprint")
	else:
		_toggle("colors")


func _fill_blueprint(v: VBoxContainer) -> void:
	_dialog_header(v, "Blueprint", Inputs.key_name("tool_config"))
	if ctl.blueprint == null:
		v.add_child(UiKit.label("Copy something first: with the pantograph, %s two opposite corners." % Inputs.key_name("dig"), 17))
		return
	var bp := ctl.blueprint
	v.add_child(UiKit.label("%dx%dx%d, needs %s" % [bp.size.x, bp.size.y, bp.size.z, bp.cost_text()], 18, UiKit.BRASS))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for pair: Array in [["Turn", "rotate"], ["Mirror", "mirror"], ["Flip upside down", "flip"], ["Invert", "invert"]]:
		h.add_child(UiKit.button(String(pair[0]), func() -> void:
			ctl.blueprint_turn(String(pair[1]))
			close_dialog(), Vector2(170, 46)))


func _slot(key: String, icon: String) -> PanelContainer:
	## One hotbar slot, a square: its key in the top left corner (drawn over
	## the slot, so it takes no room), a big icon, a count under it.
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
	slot.add_theme_stylebox_override("panel", _style_slot)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Control.new()   # (no minimum size of its own: the slot stays square)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(box)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 7
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var ic := Icons.rect(icon, 28)
	slot.set_meta("icon", ic)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var count := UiKit.label("", 14)
	count.add_theme_constant_override("outline_size", 4)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.clip_text = true
	v.add_child(count)
	slot.set_meta("count", count)
	var head := HBoxContainer.new()   # (the key, and a paint chip on the right)
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = -3
	head.offset_left = -1
	head.offset_right = 1
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := UiKit.label(key, 13, UiKit.BRASS.lightened(0.25))
	k.add_theme_constant_override("outline_size", 3)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(k)
	box.add_child(head)
	slot.set_meta("head", head)
	slot.set_meta("key", k)
	return slot


const SLOT_WIDE := 116.0         # the Q gadget and gear names: a fixed width, so the corner panel never grows


const TOAST_W := 400.0           # the alerts column, top right
const ABILITY_W := 140.0         # the abilities column: a fixed width, so a cooldown appearing never moves the bar


static func _fixed(l: Label, width: float) -> Label:
	## A label that always takes the same width: its text can change (a
	## cooldown, a count) without shifting anything else in the bottom bar.
	l.custom_minimum_size = Vector2(width, 0)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


static func _fitted(l: Label) -> Label:
	## A label that keeps to its slot: too long a name ends in "..." instead of widening the hotbar.
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(SLOT_WIDE, 0)
	return l


func _build_crosshair() -> void:
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_crosshair)
	# a white plus with a dark edge, so it shows against sky and snow alike
	for pass_i in 2:
		for size: Vector2 in [Vector2(16, 2), Vector2(2, 16)]:
			var r := ColorRect.new()
			var grow := 2.0 if pass_i == 0 else 0.0
			r.color = Color(0.05, 0.03, 0.02, 0.6) if pass_i == 0 else Color(1, 1, 1, 0.92)
			r.size = size + Vector2(grow, grow)
			r.position = -r.size * 0.5
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_crosshair.add_child(r)


# ---------------------------------------------------------------- per frame

func _fit_bottom() -> void:
	## The bottom bar keeps its shape: on a screen too narrow for it, the
	## whole bar is shrunk evenly (never cut off at the sides, never
	## rearranged); with room to spare it is drawn at full size, full width.
	if _bottom == null:
		return
	var vp := _root.size
	var need := _bottom.get_combined_minimum_size()
	var avail := maxf(vp.x - 12.0, 100.0)
	var s := minf(1.0, avail / maxf(need.x, 1.0))
	_bottom.scale = Vector2(s, s)
	_bottom.size = Vector2(avail / s, need.y)
	_bottom.position = Vector2(6.0, vp.y - 6.0 - need.y * s)


func _fit_side_panels() -> void:
	## The hotbar grows with long gadget and gear names; on a narrow window it
	## would run under the corner panels. Any panel it would overlap sits just
	## above the bottom bar instead (and drops back down when there's room).
	if _hotbar == null or _bottom == null:
		return
	var bar := _hotbar.get_global_rect()
	for p in _side_panels:
		var r := p.get_global_rect()
		var clash := r.position.x < bar.end.x + 8.0 and r.end.x > bar.position.x - 8.0
		var want := -12.0 - (_bottom.size.y * _bottom.scale.y + 6.0 if clash else 0.0)
		if not is_equal_approx(p.offset_bottom, want):
			var h := p.size.y
			p.offset_bottom = want
			p.offset_top = want - h


func setup_text() -> String:
	## The Setup Phase banner.
	var t := ceili(m.setup_phase.left)
	var clock := "%d:%02d" % [t / 60, t % 60]
	var scouts := "Scouts can cross now!" if m.setup_phase.scouts_cross() \
		else "Scouts cross in %d s" % ceili(Config.SETUP_SCOUT_AT - m.setup_phase.elapsed())
	return "SETUP  %s  -  build on your side  -  %s" % [clock, scouts]


func lobby_text() -> String:
	var here := "%d %s here" % [m.rats.size(), "rat" if m.rats.size() == 1 else "rats"]
	if m.infinite_next:
		here += "  -  CHEAT: infinite resources"
	if m.lobby_left >= 0.0:
		return "PLAYGROUND  -  %s  -  the match starts in %d s" % [here, ceili(m.lobby_left)]
	if not m.replica:
		return "PLAYGROUND  -  %s  -  press %s to start the match" % [here, Inputs.key_name("start_match")]
	return "PLAYGROUND  -  %s  -  waiting for the host to start the match" % here


func _process(_delta: float) -> void:
	if rat == null:
		return
	_web_capture()
	if _lobby_banner != null:
		_lobby_banner.text = lobby_text()
	if _setup_banner != null:
		_setup_banner_box.visible = m.setup_phase.active
		_setup_banner.text = setup_text()
		var secs := ceili(m.setup_phase.left)
		_countdown.visible = m.setup_phase.active and secs <= Config.SETUP_COUNTDOWN and secs > 0
		_countdown.text = str(secs)
	_fit_bottom()
	_fit_side_panels()
	if _mm_banner != null:
		if m.menagerie.downed.has(rat.id):
			_mm_down_t = maxf(0.0, float(m.menagerie.downed[rat.id]))   # (the server's own count, also for a player who just joined)
			_mm_banner.text = "KNOCKED BACK TO BASE - back in %d s" % ceili(_mm_down_t)
		else:
			_mm_down_t = -1.0
			_mm_banner.text = ("Protected for %d s - no fighting" % ceili(rat.mm_grace)) if rat.mm_grace > 0.0 else ""
	if m.menagerie.on:
		# Mechanical Menagerie: the colony's vault on the left, the machines on the right
		var mm := m.menagerie
		_score_labels[0].text = "Vault  %d cheese" % m.scores[0]
		_score_bars[0].max_value = maxi(Config.MM_START_CHEESE, m.scores[0])
		_score_bars[0].value = m.scores[0]
		_score_labels[1].text = "%d  machines" % mm.autos.size()
		_score_bars[1].max_value = maxi(10, mm.autos.size())
		_score_bars[1].value = mm.autos.size()
		if _mm_clock != null:
			_mm_clock.text = clock_text()
	elif m.free_mode:
		_score_labels[0].text = "Playground" if m.lobby else "Free Build"
		_score_labels[1].text = "Everything is free"
	else:
		for t in 2:
			_score_labels[t].text = "%s  %d / %d" % [Match.TEAM_NAMES[t], m.scores[t], m.goal] if t == 0 else "%d / %d  %s" % [m.scores[t], m.goal, Match.TEAM_NAMES[t]]
			_score_bars[t].max_value = m.goal
			_score_bars[t].value = m.scores[t]
	_mult2.text = ""
	if m.menagerie.on:
		# left: the clock; right: the goal, and any cheese on its way out
		# (the vault and the machines are already on the score strip)
		var mm2 := m.menagerie
		_mult.text = "%s %d   %d:%02d" % ["NIGHT" if mm2.night else "DAY", mm2.day, int(mm2.phase_t) / 60, int(mm2.phase_t) % 60]
		var gone := mm2.in_transit()
		_mult2.text = ("%d cheese being carried off!" % gone) if gone > 0 else ("Endless" if mm2.days_goal <= 0 else "Survive %d nights" % mm2.days_goal)
		if not mm2.night:
			var need := 0
			var have := 0
			for r2 in m.rats:
				if not r2.is_bot:
					need += 1
					if mm2.ready_votes.has(r2.id):
						have += 1
			_mult2.text = "Ready %d/%d (%s)  -  %s" % [have, need, Inputs.key_name("interact"), _mult2.text]
		elif mm2.theme != "" and gone == 0:
			_mult2.text = String(MenagerieSystem.THEMES[mm2.theme][0])   # (cheese being carried off comes first)
	elif m.scrap_race:
		_mult.text = "Your scrap value x%.2f" % m.multiplier(rat.team)
		_mult2.text = "Theirs x%.2f" % m.multiplier(1 - rat.team)
	else:
		_mult.text = "Scrap value x%.2f" % m.multiplier()
	if _mult2.text == "":
		_mult2.text = _mult.text
	_stamina.max_value = rat.max_stamina()
	_stamina.value = rat.stamina
	_stamina.modulate = Color(1.0, 0.7, 0.85) if rat.shroom_t > 0.0 else Color.WHITE   # (mushroom-boosted)
	_sync_belt()
	var cls_name := String(rat.cls["name"])
	if _status.text != cls_name:
		_status.text = cls_name
		_status.add_theme_font_size_override("font_size", 19 if cls_name.length() <= 10 else 15)   # (Chisel Maestro fits too)
	_class_icon.texture = Icons.class_tex(rat.class_id)
	_team_label.text = (("Knocks %d/%d%s" % [rat.mm_hits, Config.MM_HITS_HOME, "  CLAMPED x%d!" % rat.mites if rat.mites > 0 else ""]) if m.menagerie.on else Match.TEAM_NAMES[rat.team] + " Team")
	_scrap_label.text = "inf" if m.unlimited() else "%d" % rat.scrap   # (Free Build, the playground, the cheat code)
	if m.menagerie.on and int(m.team_bank[0].get("scrap", 0)) > 0:
		_scrap_label.text += " +%d" % int(m.team_bank[0]["scrap"])   # (the colony pool)
	if m.scrap_race and rat.scrap_held > 0:
		_scrap_label.text += " (+%d)" % rat.scrap_held   # (not banked yet)
	_sync_cheese()
	var shop := "[%s] Workshop" % Inputs.key_name("workshop")
	if not m.can_shop(rat):
		shop = "[%s] Team stash" % Inputs.key_name("workshop") if m.can_use_stash(rat) else shop + " (at base)"
	var pack := "[%s] Pack" % Inputs.key_name("inventory")
	if Inputs.using_pad:
		pack = "[%s] Pack (away from base)" % Inputs.key_name("workshop")
	_hint.text = "%s\n%s   [%s] Drop cheese\n[%s] Machine   [%s] Camera   [%s] Menu" % [shop, pack,
		("Hold " + Inputs.key_name("drop_cheese")) if Inputs.using_pad else Inputs.key_name("drop_cheese"), Inputs.key_name("interact"), Inputs.key_name("camera_toggle"), Inputs.key_name("pause")]
	for hr: Array in _hint_rows:
		var action: String = hr[0]
		var words: String = {"workshop": "Workshop", "drop_cheese": "Drop cheese", "interact": "Machine",
			"camera_toggle": "Camera", "pause": "Menu"}.get(action, action)
		var key := Inputs.key_name(action)
		if action == "workshop" and not m.can_shop(rat):
			words = "Stash" if m.can_use_stash(rat) else "Pack"
		_key_text(hr[1], key)
		if hr[2] != null:
			(hr[2] as Label).text = words
	_target.text = ""
	if ctl.tool_text != "" and _dialog == null:
		_target.text = ctl.tool_text
	elif not ctl.aim.is_empty() and _dialog == null:
		var id := int(ctl.aim["id"])
		var hits := int(Blocks.HITS[id])
		var extra := ""
		if id == Blocks.TNT:
			extra = "  -  hit to light the fuse"
		elif Blocks.is_machine(id):
			extra = "  -  [%s] operate   (dig it to pack it up)" % Inputs.key_name("interact")
		elif hits == 0:
			extra = "  -  indestructible"
		elif not m.free_mode:
			extra = "  -  %d / %d hits" % [int(m.world.damage.get(ctl.aim["cell"], 0)), hits]
		var shown := Blocks.block_name(id)
		if Blocks.is_teleporter(id):
			for p: Array in m.tele_pads():
				if p[0] == ctl.aim["cell"]:
					var mine := int(p[4]) == rat.id
					shown = ("Your " if mine else "") + shown
					if not bool(p[1]) and not bool(p[3]):
						shown += " (recharging)"
					if mine:
						extra = "  -  dig it to pick it up"
		if Blocks.is_decoy(id):
			if Blocks.trap_team(id) == rat.team:
				shown = "Your Cheese Decoy"
				extra = "  -  dig it to take it back"
			else:
				shown = Blocks.block_name(Blocks.CHEESE)      # the other team sees Golden Cheese
				extra = "  -  %d / %d hits" % [0, int(Blocks.HITS[Blocks.CHEESE])] if not m.free_mode else ""
		_target.text = shown + extra
	if rat.carried > 0 and not m.free_mode:
		_target.text += ("   |   " if _target.text != "" else "") + "Carrying cheese: get to your base!"
	if rat.held_by >= 0:
		_target.text = "You're being carried!  Press %s 3 times fast to break free" % Inputs.key_name("jump")
	elif rat.holding >= 0:
		_target.text = ("Throw power %d%%  -  let go of %s to throw" % [int(rat.grab_charge * 100.0), Inputs.key_name("place")]) if rat.grab_charge >= 0.0 \
			else "Carrying a teammate  -  hold %s to charge a throw" % Inputs.key_name("place")
	if rat.raid_t > 0.0:
		_target.text = "Raiding the vault...  %d%%" % int(100.0 * rat.raid_t / Config.RAID_TIME)
	elif not m.free_mode and m.in_base(rat, 1 - rat.team) and m.cheese_in_vault(1 - rat.team) > 0 and rat.carried < rat.capacity():
		_target.text = "A defender is home - the vault is locked while they stand in it"
	_crosshair.visible = _dialog == null
	_update_markers()
	for ol in _owned_labels:
		var it: Dictionary = ol.get_meta("item")
		ol.text = "Owned: %s" % ("unlimited" if m.unlimited() else str(_owned(it)))
	var bank: Dictionary = m.team_bank[rat.team]
	for key: String in _stash_labels:
		var have := rat.scrap if key == "scrap" else int(rat.mats.get(key, 0))
		(_stash_labels[key] as Label).text = "%s        You: %d        Stash: %d" % [key.capitalize(), have, int(bank.get(key, 0))]
	for id: String in _price_labels:
		(_price_labels[id] as Label).text = _price_text(id)
	if _buy_button != null and is_instance_valid(_buy_button):
		_buy_button.text = _buy_text(_buy_id)
	if _dialog_scrap != null:
		# what you can spend: in the Menagerie the colony pool tops up your pocket
		var spend := m.menagerie.available(rat)
		_dialog_scrap.text = ("Scrap: %d (you %d + colony %d)" % [spend, rat.scrap, spend - rat.scrap] if spend != rat.scrap else "Scrap: %d" % rat.scrap) \
			+ "   |   Value x%.2f" % m.multiplier(rat.team)
		if m.scrap_race and rat.scrap_held > 0:
			_dialog_scrap.text += "   (%d unbanked)" % rat.scrap_held


func _sync_cheese() -> void:
	var want := rat.capacity()
	while _cheese_row.get_child_count() > want:
		var c := _cheese_row.get_child(0)
		_cheese_row.remove_child(c)
		c.queue_free()
	while _cheese_row.get_child_count() < want:
		var icon := TextureRect.new()
		icon.texture = _cheese_tex
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_cheese_row.add_child(icon)
	for i in want:
		(_cheese_row.get_child(i) as Control).modulate = Color.WHITE if i < rat.carried else Color(0.25, 0.22, 0.2, 0.7)


func _update_markers() -> void:
	var cam := ctl.cam
	var shown := 0
	var list: Array[Dictionary] = []
	var alerts := bool(Config.get_value("event_alerts"))
	for mk in m.markers:
		if int(mk["team"]) == rat.team and (alerts or not String(mk["text"]) in ["CAT!", "METEOR!"]):
			list.append(mk)
	if not m.free_mode:
		var zone := MapGenerator.base_zone(rat.team)
		list.append({"pos": zone.position + Vector3(zone.size.x * 0.5, 4.5, zone.size.z * 0.5), "text": "Home", "team": rat.team})
	for mk in list:
		var pos: Vector3 = mk["pos"]
		if cam.is_position_behind(pos):
			continue
		if shown >= _marker_labels.size():
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 3)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic := Icons.rect("", 26)
			box.add_child(ic)
			var l := UiKit.label("", 13, UiKit.TEAM[rat.team].lightened(0.45))
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.add_theme_constant_override("outline_size", 6)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			box.add_child(l)
			_root.add_child(box)
			_root.move_child(box, 0)
			_marker_labels.append(box)
		var box := _marker_labels[shown]
		box.visible = _dialog == null
		var text := String(mk["text"])
		var icon := String(MARKER_ICONS.get(text, ""))
		var ic := box.get_child(0) as TextureRect
		var label := box.get_child(1) as Label
		var dist := int(pos.distance_to(rat.position))
		ic.visible = icon != ""
		if icon != "":
			ic.texture = Icons.tex(icon)
			label.text = str(dist)     # just the distance, in blocks, beside the icon
		else:
			label.text = "v %s %dm" % [text, dist]
		var screen := cam.unproject_position(pos)
		var vp := _root.size
		box.position = Vector2(clampf(screen.x - 13.0, 8.0, vp.x - 130.0), clampf(screen.y - 20.0, 60.0, vp.y - 140.0))
		shown += 1
	for i in range(shown, _marker_labels.size()):
		_marker_labels[i].visible = false


# ---------------------------------------------------------------- toasts

func _on_toast(text: String, team: int) -> void:
	if team == -1 or team == rat.team:
		_push_toast(text, UiKit.PAPER if team == -1 else UiKit.TEAM[team].lightened(0.35))


func _push_toast(text: String, color: Color) -> void:
	while _toasts.get_child_count() >= 4:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var l := UiKit.label(text, 15, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(TOAST_W, 0)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_toasts.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- dialogs

func _unhandled_input(event: InputEvent) -> void:
	if m.over:
		return
	if event.is_action_pressed("pause"):
		if _dialog != null:
			close_dialog()
		else:
			open_dialog("pause")
		get_viewport().set_input_as_handled()
	elif _dialog != null and event.is_action_pressed("ui_cancel"):
		close_dialog()       # B on a gamepad backs out of any dialog
		get_viewport().set_input_as_handled()
	elif _dialog_kind == "pause" and event is InputEventJoypadButton \
			and (event.is_action_pressed("prev_item") or event.is_action_pressed("next_item")):
		get_viewport().set_input_as_handled()
		cycle_pause_page(-1 if event.is_action_pressed("prev_item") else 1)
	elif TABS.has(_dialog_kind) and event is InputEventJoypadButton \
			and (event.is_action_pressed("prev_item") or event.is_action_pressed("next_item")):
		get_viewport().set_input_as_handled()
		cycle_tab(-1 if event.is_action_pressed("prev_item") else 1)
	elif _dialog != null and UiKit.is_pad_nav(event) and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()   # a controller picked up mid-dialog: land on a button
		UiKit.focus_first(_dialog, _focus_pick)
	elif event.is_action_pressed("workshop"):
		# on a gamepad the one View button opens your pack wherever there's no workshop
		_toggle("workshop")   # (away from base it opens on your pack)
	elif event.is_action_pressed("inventory"):
		_toggle("inventory")
	elif m.lobby and not m.replica and m.lobby_left < 0.0 and _dialog == null and event.is_action_pressed("start_match"):
		get_viewport().set_input_as_handled()
		start_requested.emit()
	elif m.free_mode and not m.lobby and event.is_action_pressed("save_map"):
		quick_save()
	elif m.free_mode and not m.lobby and event.is_action_pressed("load_map"):
		quick_load()


func quick_save() -> void:
	## Free Build: F5, or the pause menu.
	var ok := m.world.save_to(VoxelWorld.MAPS_DIR + "/free_build.bwmap", m.save_extra())
	_push_toast("Map saved to %s" % ProjectSettings.globalize_path("user://maps/free_build.bwmap") if ok else "Map save failed - see log", UiKit.BRASS)


func quick_load() -> void:
	## Free Build: F9, or the pause menu.
	if m.networked:
		_push_toast("Loading a map is only possible offline", UiKit.PAPER)
	elif m.load_saved("user://maps/free_build.bwmap"):
		rat.unstick()
		_push_toast("Map loaded", UiKit.BRASS)
	else:
		_push_toast("No valid saved map found (%s saves one)" % Inputs.key_name("save_map"), UiKit.TEAM[1])


func cycle_tab(step: int) -> void:
	## LB / RB in the workshop, pack and paint pots: the next tab along.
	var tabs := _tab_kinds()
	var i := tabs.find(_dialog_kind)
	if i >= 0:
		open_dialog(tabs[(i + step + tabs.size()) % tabs.size()])


func _tab_kinds() -> Array:
	## The tabs open here: the workshop and class change at base (Builders shop
	## anywhere), the stash at base or beside one you placed; pack and colours always.
	var out: Array = []
	for kind: String in TABS:
		match kind:
			"workshop":
				if m.can_shop(rat):
					out.append(kind)
			"stash":
				if m.can_use_stash(rat):
					out.append(kind)
			"class":
				if m.can_shop(rat) and not m.free_mode and m.in_base(rat):
					out.append(kind)
			_:
				out.append(kind)
	return out


func _toggle(kind: String) -> void:
	## B opens the in-game menu (on its workshop tab, or the first tab open
	## here); pressed again, or while any of its tabs is up, it closes it.
	if _dialog_kind == kind or (kind == "workshop" and TABS.has(_dialog_kind)):
		close_dialog()
	elif kind == "workshop":
		open_dialog(_tab_kinds()[0])
	else:
		open_dialog(kind)


func close_dialog(recapture := true) -> void:
	## `recapture` false: another dialog opens straight after (switching tabs),
	## so the mouse stays where it is instead of being captured and let go,
	## which would drop the cursor in the middle of the screen.
	if _dialog != null:
		_dialog.queue_free()
	_dialog = null
	_dialog_kind = ""
	_dialog_notice = null
	_dialog_scrap = null
	_focus_pick = null
	_pause_body = null
	_pause_tabs.clear()
	_owned_labels.clear()
	_price_labels.clear()
	_buy_button = null
	_stash_labels.clear()
	ctl.ui_open = false
	get_viewport().gui_release_focus()   # so the gamepad's A jumps again instead of pressing a button
	get_tree().paused = false
	if not m.over and recapture:
		_capture(true)


func open_dialog(kind: String) -> void:
	close_dialog(false)
	_dialog_kind = kind
	ctl.ui_open = true
	ctl.cancel_holds()
	_capture(false)
	var v: VBoxContainer
	match kind:
		"workshop", "stash", "class":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			_fill_workshop(v, kind)
		"inventory":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			_fill_inventory(v)
		"colors":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			_fill_colors(v)
		"blueprint":
			v = UiKit.center_panel(_root, 760, 260)
			_fill_blueprint(v)
		"pause":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			_fill_pause(v)
			get_tree().paused = not m.networked   # an online match never stops for one player
		_:
			_show_results()
			return
	_dialog = v.get_meta("root")
	if Inputs.using_pad:
		UiKit.focus_first(_dialog, _focus_pick)   # (with a mouse, nothing is pre-selected)


func _dialog_header(v: VBoxContainer, title: String, close_key: String) -> void:
	if TABS.has(_dialog_kind):
		_menu_top(v)
		var head := UiKit.heading(title, 26)
		v.add_child(head)
		return
	var h := HBoxContainer.new()
	var t := UiKit.heading(title, 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UiKit.button("Close [%s]" % (Inputs.back_name() if Inputs.using_pad else close_key), close_dialog, Vector2(140, 36)))
	v.add_child(h)


func _menu_top(v: VBoxContainer) -> void:
	## The in-game menu's tabs, and Close, along the top.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_dialog_tabs(top)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	top.add_child(UiKit.button("Close [%s]" % (Inputs.back_name() if Inputs.using_pad else Inputs.key_name("workshop")), close_dialog, Vector2(130, 38)))
	v.add_child(top)


func _dialog_tabs(v: BoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for kind: String in _tab_kinds():
		var label := String(TAB_NAMES[kind])
		if not Inputs.using_pad and TAB_KEYS.has(kind):
			label += "  [%s]" % Inputs.key_name(TAB_KEYS[kind])
		var b := Icons.on_button(UiKit.button(label, func() -> void:
			if _dialog_kind != kind:
				open_dialog(kind), Vector2(156 if TAB_KEYS.has(kind) and not Inputs.using_pad else 124, 38)), String(TAB_ICONS[kind]))
		b.toggle_mode = true
		b.button_pressed = kind == _dialog_kind
		b.set_meta("tab", kind)
		h.add_child(b)
	if Inputs.using_pad:
		h.add_child(UiKit.label(" %s/%s" % [Inputs.button_name(JOY_BUTTON_LEFT_SHOULDER), Inputs.button_name(JOY_BUTTON_RIGHT_SHOULDER)], 14, UiKit.PAPER.darkened(0.2)))
	v.add_child(h)


const SHOP_ICONS := {"all": "pack", "Mobility": "ladder", "Construction": "teamblock", "Traps": "trap",
	"Siege": "cannon", "Gear": "jetpack"}


func _fill_workshop(v: VBoxContainer, kind: String) -> void:
	## The menu's Workshop, Stash and Class tabs. The workshop has categories
	## down the left and, under its list, the picked item with a gold Buy button.
	_menu_top(v)
	# title and your scrap
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	title_row.add_child(Icons.rect({"stash": "stash", "class": "helmet"}.get(kind, "scrap"), 34))
	var title := UiKit.heading({"stash": "Team Stash", "class": "Change Class"}.get(kind, "The Scrapyard Workshop"), 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", UiKit.skin("chip.png", UiKit.BTN_EDGE, UiKit.box(UiKit.WOOD_DARK, UiKit.BRASS, 6, 2, 6), 14, 6))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	ph.add_child(Icons.rect("scrap", 24))
	_dialog_scrap = UiKit.label("", 18)
	_dialog_scrap.add_theme_constant_override("outline_size", 4)
	ph.add_child(_dialog_scrap)
	purse.add_child(ph)
	title_row.add_child(purse)
	v.add_child(title_row)
	_dialog_notice = UiKit.label({"stash": "Your team's shared pool: pick a resource and an amount, then put it in or take it out. Cheese can't go in.",
		"class": "Swap to another class here at your base (15 s cooldown between changes)."}.get(kind,
		"Mine orange scrap blocks to earn scrap. Banked cheese makes it worth more."), 15, UiKit.PAPER.darkened(0.1))
	v.add_child(_dialog_notice)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	_stash_labels.clear()
	_shop_tabs.clear()
	if kind == "workshop":
		var nav := VBoxContainer.new()
		nav.add_theme_constant_override("separation", 6)
		nav.custom_minimum_size = Vector2(196, 0)
		var pages: Array = ["all"]
		pages.append_array(ClassDefs.SHOP_CATS)
		if not pages.has(shop_page):
			shop_page = "all"
		for page: String in pages:
			var b := Icons.on_button(UiKit.button("All" if page == "all" else page, _shop_page.bind(page), Vector2(196, 42)), String(SHOP_ICONS.get(page, "")))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.toggle_mode = true
			b.button_pressed = page == shop_page
			b.set_meta("shop_page", page)
			_shop_tabs[page] = b
			nav.add_child(b)
		body.add_child(nav)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	match kind:
		"stash":
			_fill_stash(right)
		"class":
			_fill_classes(right)
		_:
			_fill_shop_list(right)


func _inset() -> PanelContainer:
	## A darker well that a list sits in.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.55), UiKit.BRASS.darkened(0.45), 8, 2, 8))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return p


func _fill_shop_list(right: VBoxContainer) -> void:
	var well := _inset()
	right.add_child(well)
	var sc := UiKit.scroll(230)
	var list: VBoxContainer = sc[1]
	list.add_theme_constant_override("separation", 4)
	well.add_child(sc[0])
	var items: Array = ClassDefs.shop_in_order(m.menagerie.on)
	if shop_page != "all":
		items = items.filter(func(it: Dictionary) -> bool: return it["cat"] == shop_page)
	var ids: Array = items.map(func(it: Dictionary) -> String: return String(it["id"]))
	if not ids.has(shop_pick):
		shop_pick = String(ids[0]) if not ids.is_empty() else ""
	_shop_rows.clear()
	var last_cat := ""
	for item: Dictionary in items:
		if shop_page == "all" and item["cat"] != last_cat:
			last_cat = item["cat"]
			var head := UiKit.label(last_cat, 16, UiKit.BRASS.lightened(0.15))
			head.add_theme_constant_override("outline_size", 4)
			list.add_child(head)
		var id := String(item["id"])
		var row := Button.new()
		row.toggle_mode = true
		row.custom_minimum_size = Vector2(0, 50)
		row.button_pressed = id == shop_pick
		row.set_meta("shop_item", id)
		row.tooltip_text = String(item["desc"])
		row.pressed.connect(_shop_row.bind(id))
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 10
		h.offset_right = -10
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(Icons.rect(id, 32))
		var name_l := UiKit.label(String(item["name"]), 17)
		name_l.add_theme_constant_override("outline_size", 4)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(name_l)
		var own := UiKit.label("", 15, UiKit.PAPER.darkened(0.12))
		own.custom_minimum_size = Vector2(110, 0)
		own.set_meta("item", item)
		_owned_labels.append(own)
		h.add_child(own)
		var price := PanelContainer.new()
		price.add_theme_stylebox_override("panel", UiKit.skin("chip.png", UiKit.BTN_EDGE, UiKit.box(UiKit.WOOD_DARK, UiKit.BRASS, 6, 2, 4), 10, 2))
		price.custom_minimum_size = Vector2(86, 0)
		price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pr := HBoxContainer.new()
		pr.alignment = BoxContainer.ALIGNMENT_CENTER
		pr.add_theme_constant_override("separation", 6)
		pr.add_child(Icons.rect("scrap", 18))
		var cl := UiKit.label(_price_text(id), 17, UiKit.BRASS.lightened(0.3))
		cl.add_theme_constant_override("outline_size", 4)
		_price_labels[id] = cl
		pr.add_child(cl)
		price.add_child(pr)
		h.add_child(price)
		row.add_child(h)
		list.add_child(row)
		_shop_rows[id] = row
		if id == shop_pick and _focus_pick == null:
			_focus_pick = row
	# the picked item, and the Buy button
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.55), UiKit.BRASS.darkened(0.45), 8, 2, 12))
	card.custom_minimum_size = Vector2(0, 128)
	right.add_child(card)
	_shop_card = HBoxContainer.new()
	_shop_card.add_theme_constant_override("separation", 16)
	card.add_child(_shop_card)
	_show_item(shop_pick)


func _show_item(id: String) -> void:
	## Fills the card under the list: a big icon, the name, what it does, Buy.
	if _shop_card == null or not is_instance_valid(_shop_card):
		return
	for c in _shop_card.get_children():
		_shop_card.remove_child(c)
		c.queue_free()
	if id == "":
		return
	var item: Dictionary = ClassDefs.shop_item(id)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.skin("slot.png", 8, UiKit.box(UiKit.WOOD_DARK, UiKit.BRASS, 6, 2, 6), 10, 10))
	frame.add_child(Icons.rect(id, 72))
	_shop_card.add_child(frame)
	_shop_card.add_child(VSeparator.new())
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UiKit.heading(String(item["name"]), 22))
	var desc := UiKit.wrapped(String(item["desc"]), 15, UiKit.PAPER.darkened(0.05))
	desc.custom_minimum_size = Vector2(380, 0)
	text.add_child(desc)
	_shop_card.add_child(text)
	var buy := UiKit.primary(UiKit.button(_buy_text(id), _buy.bind(id), Vector2(210, 52)), 19)
	_buy_button = buy
	_buy_id = id
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.icon = Icons.tex("scrap")
	buy.expand_icon = true
	buy.add_theme_constant_override("icon_max_width", 24)
	buy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shop_card.add_child(buy)


func _shop_row(id: String) -> void:
	## A row picked: it shows in the card below (picking it again buys it, so
	## a controller can shop without leaving the list).
	if shop_pick == id:
		_buy(id)
	shop_pick = id
	for k: String in _shop_rows:
		(_shop_rows[k] as Button).set_pressed_no_signal(k == id)
	_show_item(id)


func _shop_page(page: String) -> void:
	## A workshop category picked down the left.
	if page == shop_page and _dialog_kind == "workshop":
		(_shop_tabs[page] as Button).set_pressed_no_signal(true)
		return
	shop_page = page
	open_dialog("workshop")
	if _shop_tabs.has(page):
		(_shop_tabs[page] as Button).grab_focus()


func _fill_stash(right: VBoxContainer) -> void:
	## Pick a resource, pick how much, then put it in or take it out.
	var well := _inset()
	right.add_child(well)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	well.add_child(list)
	_stash_rows.clear()
	if not Config.STASH_KEYS.has(_stash_pick):
		_stash_pick = String(Config.STASH_KEYS[0])
	for key: String in Config.STASH_KEYS:
		var row := Button.new()
		row.toggle_mode = true
		row.button_pressed = key == _stash_pick
		row.custom_minimum_size = Vector2(0, 48)
		row.set_meta("stash_key", key)
		row.pressed.connect(_pick_stash.bind(key))
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(Icons.rect(key, 30))
		var lbl := UiKit.label("", 17)
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stash_labels[key] = lbl
		h.add_child(lbl)
		row.add_child(h)
		list.add_child(row)
		_stash_rows[key] = row
		if _focus_pick == null and key == _stash_pick:
			_focus_pick = row
	# the one transfer control
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.55), UiKit.BRASS.darkened(0.45), 8, 2, 12))
	right.add_child(card)
	var ctl_row := HBoxContainer.new()
	ctl_row.add_theme_constant_override("separation", 10)
	ctl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(ctl_row)
	ctl_row.add_child(UiKit.label("Amount", 17))
	_stash_amount_buttons.clear()
	for amt: int in [1, 10, 9999]:
		var ab := UiKit.button("All" if amt == 9999 else str(amt), _pick_stash_amount.bind(amt), Vector2(70, 44))
		ab.toggle_mode = true
		ab.button_pressed = amt == _stash_amount
		ctl_row.add_child(ab)
		_stash_amount_buttons[amt] = ab
	ctl_row.add_child(VSeparator.new())
	ctl_row.add_child(UiKit.primary(UiKit.button("Put in stash", func() -> void: _stash(_stash_pick, _stash_amount), Vector2(190, 48)), 19))
	ctl_row.add_child(UiKit.button("Take out", func() -> void: _stash(_stash_pick, -_stash_amount), Vector2(160, 48)))


func _pick_stash(key: String) -> void:
	_stash_pick = key
	for k: String in _stash_rows:
		(_stash_rows[k] as Button).set_pressed_no_signal(k == key)


func _pick_stash_amount(amount: int) -> void:
	_stash_amount = amount
	for k: int in _stash_amount_buttons:
		(_stash_amount_buttons[k] as Button).set_pressed_no_signal(k == amount)


func _fill_classes(right: VBoxContainer) -> void:
	## Four class cards side by side: portrait, name, what it's built for, its
	## abilities, and a button to become it.
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(cards)
	for id: String in ClassDefs.ORDER:
		var cls: Dictionary = ClassDefs.CLASSES[id]
		var mine := id == rat.class_id
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.6), UiKit.BRASS if mine else UiKit.BRASS.darkened(0.45), 10, 3 if mine else 2, 12))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		var face := TextureRect.new()
		face.texture = Icons.class_tex(id)
		face.custom_minimum_size = Vector2(0, 110)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		col.add_child(face)
		var nm := UiKit.heading(String(cls["name"]), 24)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nm)
		if mine:
			var you := UiKit.label("your class", 14, UiKit.BRASS.lightened(0.2))
			you.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(you)
		col.add_child(HSeparator.new())
		for stat: Array in [["Speed", "x%.2f" % float(cls["speed"])], ["Stamina", "%d" % int(cls["stamina"])], ["Carries", "%d cheese" % int(cls["carry"])]]:
			var sr := HBoxContainer.new()
			var k := UiKit.label(String(stat[0]), 15, UiKit.PAPER.darkened(0.15))
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sr.add_child(k)
			sr.add_child(UiKit.label(String(stat[1]), 15, UiKit.BRASS.lightened(0.25)))
			col.add_child(sr)
		col.add_child(HSeparator.new())
		for ab: Array in cls["abilities"]:
			col.add_child(Icons.with_icon(String(ab[0]), UiKit.label(String(ab[1]), 15), 22))
		var blurb := UiKit.wrapped(String(cls["blurb"]), 14, UiKit.PAPER.darkened(0.05))
		blurb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(blurb)
		var b := UiKit.button("Current" if mine else "Become", _change_class.bind(id), Vector2(0, 44))
		if not mine:
			UiKit.primary(b, 20)
		b.disabled = mine
		col.add_child(b)
		if _focus_pick == null and not mine:
			_focus_pick = b


func _owned(item: Dictionary) -> int:
	match String(item["kind"]):
		"gadget": return int(rat.gadgets.get(item["id"], 0))
		"gear": return 1 if rat.gear == item["id"] else 0
	return int(rat.mats.get(item["id"], 0))


func _stash(key: String, amount: int) -> void:
	var err := m.stash_move(rat, key, amount)
	if err != "":
		_say(err, true)


func _price_text(id: String) -> String:
	## A workshop row's price: what checkout would charge right now.
	var cost := m.buy_quote(rat, id).cost
	return "free" if cost == 0 else str(cost)


func _buy_text(id: String) -> String:
	## "Buy - 8 scrap", or "Buy 1 - 2 scrap" when only part of a bundle fits.
	var q := m.buy_quote(rat, id)
	var qty := q.qty
	var cost := q.cost
	var head := "Buy %d" % qty if qty > 0 and qty < int(ClassDefs.shop_item(id).get("qty", 1)) else "Buy"
	return "%s  -  %s" % [head, "free" if cost == 0 else "%d scrap" % cost]


func _buy(item_id: String) -> void:
	var err := m.try_buy(rat, item_id)
	_say(err if err != "" else "Bought %s." % ClassDefs.shop_item(item_id)["name"], err != "")


func _change_class(id: String) -> void:
	var err := m.try_change_class(rat, id)
	if err == "" and _dialog_kind == "class" and m.remote == null:
		open_dialog("class")   # (show the new "(you)")
	_say(err if err != "" else "You are now a %s. %s" % [ClassDefs.CLASSES[id]["name"], ClassDefs.CLASSES[id]["blurb"]], err != "")


func _say(text: String, is_error: bool) -> void:
	if _dialog_notice != null:
		_dialog_notice.text = text
		_dialog_notice.add_theme_color_override("font_color", UiKit.TEAM[1].lightened(0.2) if is_error else Color(0.6, 0.95, 0.55))


func _fill_colors(v: VBoxContainer) -> void:
	## Solid colours and see-through glass in their own groups, and a preview
	## of the block you'd place.
	_dialog_header(v, "Paint Pots", Inputs.key_name("tool_config"))
	var how := "Pick a colour, then select Painted block on your hotbar (or put it there from the Pack, %s) and place painted blocks with %s (one dirt each, or stone when you have no dirt). The Chisel adds painted microvoxels; the Colour Brush repaints." % [
		Inputs.key_name("inventory"), Inputs.key_name("place")]
	v.add_child(UiKit.wrapped(how, 15, UiKit.PAPER.darkened(0.1)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var well := _inset()
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(well)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	well.add_child(left)
	for group: Array in [["Solid colours", range(0, Blocks.PALETTE_SOLID)], ["Glass  (see-through, whole blocks only)", range(Blocks.PALETTE_SOLID, Blocks.PALETTE_SIZE)]]:
		var gl := UiKit.heading(String(group[0]), 20)
		left.add_child(gl)
		var grid := GridContainer.new()
		grid.columns = 10
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		left.add_child(grid)
		for k: int in group[1]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(50, 50)
			b.tooltip_text = Blocks.PALETTE_NAMES[k]
			var col := Blocks.paint_color(k)
			if k >= Blocks.PALETTE_SOLID:
				col = Color(col.r, col.g, col.b, 0.55)
			var chosen := k == ctl.selected_color
			if chosen:
				_focus_pick = b
			b.add_theme_stylebox_override("normal", UiKit.box(col, UiKit.GOLD_TEXT if chosen else UiKit.WOOD_DARK, 8, 5 if chosen else 2, 4))
			b.add_theme_stylebox_override("hover", UiKit.box(col.lightened(0.15), UiKit.BRASS, 8, 4, 4))
			b.add_theme_stylebox_override("pressed", UiKit.box(col.darkened(0.15), UiKit.BRASS, 8, 5, 4))
			b.pressed.connect(pick_color.bind(k))
			b.mouse_entered.connect(_preview_color.bind(k))   # (the preview follows the pointer / focus)
			b.focus_entered.connect(_preview_color.bind(k))
			grid.add_child(b)
	# the preview
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.05, 0.04, 0.6), UiKit.BRASS.darkened(0.45), 8, 2, 16))
	card.custom_minimum_size = Vector2(250, 0)
	row.add_child(card)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(pv)
	pv.add_child(UiKit.heading("Selected", 22))
	_swatch = Panel.new()
	_swatch.custom_minimum_size = Vector2(150, 150)
	_swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(_swatch)
	_swatch_name = UiKit.label("", 20, UiKit.PAPER)
	_swatch_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_swatch_name)
	_swatch_kind = UiKit.label("", 15, UiKit.BRASS.lightened(0.2))
	_swatch_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_swatch_kind)
	_preview_color(ctl.selected_color)


func _preview_color(k: int) -> void:
	if _swatch == null or not is_instance_valid(_swatch):
		return
	var glass := k >= Blocks.PALETTE_SOLID
	var c := Blocks.paint_color(k)
	_swatch.add_theme_stylebox_override("panel", UiKit.box(Color(c.r, c.g, c.b, 0.55 if glass else 1.0), c.darkened(0.45), 6, 6, 0))
	_swatch_name.text = Blocks.PALETTE_NAMES[k]
	_swatch_kind.text = ("Glass block" if glass else "Painted block") + ("  (current)" if k == ctl.selected_color else "")


func pick_color(k: int) -> void:
	ctl.selected_color = clampi(k, 0, Blocks.PALETTE_SIZE - 1)
	if ctl.tool != PlayerController.Tool.BRUSH and ctl.tool != PlayerController.Tool.CHISEL:
		ctl.select("blocks", "paint")      # (blocks: switch to painted blocks; brush and chisel keep going)
	close_dialog()
	_push_toast("Painting in %s: right mouse places a block; with the chisel it adds a microvoxel" % Blocks.PALETTE_NAMES[k], Blocks.paint_color(k).lightened(0.2))


func _fill_inventory(v: VBoxContainer) -> void:
	## The Pack: everything this rat has, section by section (abilities,
	## weapons, gear, traps and gadgets, blocks, tools, resources), with its
	## count. Point at an entry (or focus it with a controller) and press
	## 1-9 to put it in that hotbar slot, or Q E R T / the D-pad to put it on
	## that shortcut. The bar and the + pad are shown along the bottom.
	_dialog_header(v, "Pack", Inputs.key_name("inventory"))
	_pack_tiles.clear()
	var well := _inset()
	v.add_child(well)
	var sc := UiKit.scroll(290)
	var list: VBoxContainer = sc[1]
	list.add_theme_constant_override("separation", 2)
	well.add_child(sc[0])
	var first: Control = null
	for sec: Array in ctl.pack_sections():
		var entries: Array = sec[1]
		if entries.is_empty():
			continue
		var head := UiKit.label(String(sec[0]), 15, UiKit.BRASS.lightened(0.15))
		head.add_theme_constant_override("outline_size", 3)
		list.add_child(head)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		list.add_child(flow)
		for it: String in entries:
			var b := _pack_tile(it)
			flow.add_child(b)
			_pack_tiles[it] = b
			if first == null or it == _pack_hl:
				first = b
	if _focus_pick == null:
		_focus_pick = first
	_pack_info = UiKit.wrapped("", 15, UiKit.PAPER)
	_pack_info.custom_minimum_size = Vector2(0, 44)
	v.add_child(_pack_info)
	# the bar and the pad as they are now (they change as you assign)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(strip)
	_pack_pad.clear()
	strip.add_child(_make_plus(_pack_pad))   # (the shortcut pad, as a + like the HUD's)
	strip.add_child(VSeparator.new())
	_pack_bar.clear()
	for i in PlayerController.SLOTS:
		var s := _slot("", "")
		s.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		strip.add_child(s)
		_pack_bar.append(s)
	_pack_refresh()


func _pack_tile(it: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 78)
	b.focus_mode = Control.FOCUS_ALL
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := TextureRect.new()
	ic.texture = _item_icon(it)
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ic)
	var nl := UiKit.label(ctl.item_name(it), 12, UiKit.PAPER)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size = Vector2(90, 0)
	col.add_child(nl)
	var cl := UiKit.label(_item_count(it), 12, UiKit.BRASS.lightened(0.3))
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cl)
	b.add_child(col)
	b.set_meta("where", UiKit.label("", 12, SLOT_GOLD))   # (which slot / shortcut it's on)
	var where := b.get_meta("where") as Label
	where.position = Vector2(4, 1)
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(where)
	if not ctl.has_entry(it):
		ic.modulate = Color(0.55, 0.55, 0.55, 0.85)
	b.mouse_entered.connect(_pack_point.bind(it))
	b.focus_entered.connect(_pack_point.bind(it))
	return b


func _pack_point(it: String) -> void:
	_pack_hl = it
	if _pack_tiles.has(it) and Inputs.using_pad and get_viewport().gui_get_focus_owner() != _pack_tiles[it]:
		(_pack_tiles[it] as Button).grab_focus()
	_pack_refresh()


func pack_assign_slot(n: int) -> void:
	## (the Pack) the highlighted entry into hotbar slot n (0-based)
	if _pack_hl == "":
		return
	ctl.assign_slot(n, _pack_hl)
	_push_toast("%s -> hotbar slot %d" % [ctl.item_name(_pack_hl), n + 1], UiKit.BRASS)
	_pack_refresh()
	_sync_belt()


func pack_assign_pad(d: String) -> void:
	## (the Pack) the highlighted entry onto shortcut d
	if _pack_hl == "":
		return
	ctl.assign_pad(d, _pack_hl)
	_push_toast("%s -> %s" % [ctl.item_name(_pack_hl), Inputs.key_name(PlayerController.PAD_ACTION[d])], UiKit.BRASS)
	_pack_refresh()
	_sync_belt()


func _pack_refresh() -> void:
	if _dialog_kind != "inventory" or _pack_info == null or not is_instance_valid(_pack_info):
		return
	for d: String in PlayerController.PAD_DIRS:
		if _pack_pad.has(d):
			_fill_slot(_pack_pad[d], Inputs.key_name(PlayerController.PAD_ACTION[d]), String(ctl.pad_slots[d]), String(ctl.pad_slots[d]) == _pack_hl and _pack_hl != "")
	for i in _pack_bar.size():
		_fill_slot(_pack_bar[i], _num_key(i), ctl.hotbar[i], ctl.hotbar[i] == _pack_hl and _pack_hl != "")
	for it: String in _pack_tiles:
		var where := ""
		var at := ctl.hotbar.find(it)
		if at >= 0:
			where = _num_key(at)
		for d: String in PlayerController.PAD_DIRS:
			if String(ctl.pad_slots[d]) == it:
				where += (" " if where != "" else "") + Inputs.key_name(PlayerController.PAD_ACTION[d])
		var wl := (_pack_tiles[it] as Button).get_meta("where") as Label
		wl.text = where
	var keys := "%s-%s" % [Inputs.key_name("item_1"), Inputs.key_name("item_9")] if not Inputs.using_pad else "1-9"
	var pad := ", ".join(PlayerController.PAD_DIRS.map(func(d: String) -> String: return Inputs.key_name(PlayerController.PAD_ACTION[d])))
	if _pack_hl == "":
		_pack_info.text = "Point at something, then press %s to put it in that hotbar slot, or %s for a shortcut." % [keys, pad]
	else:
		var cnt := _item_count(_pack_hl)
		var named := ctl.item_name(_pack_hl) + (" (%s)" % cnt if cnt != "" else "")
		_pack_info.text = "%s  -  press %s for a hotbar slot, or %s for a shortcut" % [named, keys, pad] \
			if Inputs.using_pad == false else "%s  -  the D-pad puts it on a shortcut" % named


func _pack_input(event: InputEvent) -> bool:
	## While the Pack is open its assignment keys are its own: 1-9 and the
	## shortcuts (Q E R T, the D-pad) assign; nothing reaches the game (a
	## trap bound here isn't placed, Bonk isn't swung) or the menu focus.
	if _dialog_kind != "inventory" or _dialog == null or not event.is_pressed() or event.is_echo():
		return false
	for n in PlayerController.SLOTS:
		if event.is_action_pressed("item_%d" % (n + 1)):
			pack_assign_slot(n)
			return true
	for d: String in PlayerController.PAD_DIRS:
		if event.is_action_pressed(PlayerController.PAD_ACTION[d]):
			pack_assign_pad(d)
			return true
	return false


func clock_text() -> String:
	## The Menagerie clock in the machines box: "NIGHT 2  -  1:23 left".
	var mm := m.menagerie
	var left := ceili(maxf(0.0, mm.phase_t))
	return "%s %d  -  %d:%02d left" % ["NIGHT" if mm.night else "DAY", mm.day, left / 60, left % 60]


func match_info() -> String:
	## The match info the HUD no longer shows on screen (the Esc menu does):
	## what scrap is worth (both teams' in a Scrap Race), or in the Menagerie
	## the day or night and its clock, the ready vote and the goal.
	if m.free_mode or m.lobby or _mult == null:
		return ""
	var parts: Array[String] = [_mult.text]
	if _mult2.text != "" and _mult2.text != _mult.text:
		parts.append(_mult2.text)
	return "   |   ".join(parts)


func _fill_pause(v: VBoxContainer) -> void:
	## The Esc menu: the match info, page buttons along the top (Controls,
	## Video, Sound, Controller, How to Play), the chosen page's options below
	## them, the odd action, then resume and leave along the bottom.
	_dialog_header(v, "Paused" if not m.networked else "Menu (the online game keeps going)", Inputs.key_name("pause"))
	var info := match_info()
	if info != "":
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override("panel", _plate(14, 4))
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		plate.add_child(row)
		row.add_child(Icons.rect("nest" if m.menagerie.on else ("scrap" if m.scrap_race else "cheese"), 22))
		var il := UiKit.label(info, 16, UiKit.BRASS.lightened(0.2))
		il.name = "MatchInfo"
		row.add_child(il)
		v.add_child(plate)
	pause_page = ""
	_pause_tabs.clear()
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	for page: String in PAUSE_PAGES:
		var b := UiKit.button(String(PAUSE_PAGES[page]), show_pause_page.bind(page), Vector2(150, 36))
		b.toggle_mode = true
		b.set_meta("pause_tab", page)
		_pause_tabs[page] = b
		tabs.add_child(b)
	v.add_child(tabs)
	if Inputs.using_pad:
		var hint := UiKit.label("%s / %s switch pages" % [Inputs.button_name(JOY_BUTTON_LEFT_SHOULDER), Inputs.button_name(JOY_BUTTON_RIGHT_SHOULDER)], 14, UiKit.PAPER.darkened(0.2))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint)
	var sc := UiKit.scroll(360)
	(sc[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_body = sc[1]
	v.add_child(sc[0])
	show_pause_page(_pause_last)   # (it opens on the page you used last, so it's never blank)
	# things a keyboard does with a key of their own, as buttons for a controller
	var acts := HBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 10)
	if m.lobby and not m.replica and m.lobby_left < 0.0:
		acts.add_child(UiKit.button("Start the match", func() -> void:
			close_dialog()
			start_requested.emit(), Vector2(170, 40)))
	if not m.lobby:
		var respawn := UiKit.button("Respawn at base", func() -> void: pass, Vector2(170, 40))
		respawn.pressed.connect(pause_respawn.bind(respawn))
		acts.add_child(respawn)
	if bool(rat.cls["fly"]):
		acts.add_child(UiKit.button("Flight on / off", func() -> void:
			rat.flying = not rat.flying
			close_dialog()
			_push_toast("Flight ON" if rat.flying else "Flight off", UiKit.BRASS), Vector2(170, 40)))
	if m.free_mode and not m.lobby:
		acts.add_child(UiKit.button("Quick save", func() -> void:
			close_dialog()
			quick_save(), Vector2(150, 40)))
		if not m.networked:
			acts.add_child(UiKit.button("Quick load", func() -> void:
				close_dialog()
				quick_load(), Vector2(150, 40)))
	if acts.get_child_count() > 0:
		v.add_child(acts)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	var resume := UiKit.primary(UiKit.button("Resume", close_dialog, Vector2(180, 44)), 20)
	_focus_pick = resume
	h.add_child(resume)
	if not m.replica:   # offline or hosting: you hold the real map
		h.add_child(UiKit.button("Export map", export_map, Vector2(180, 44)))
	h.add_child(UiKit.button("Quit to menu", _exit, Vector2(180, 44)))
	if not OS.has_feature("web"):   # (a browser tab has no desktop to quit to)
		var quit := UiKit.button("Quit game", func() -> void: pass, Vector2(180, 44))
		quit.pressed.connect(_quit_pressed.bind(quit))
		h.add_child(quit)
	v.add_child(h)


func show_pause_page(page: String) -> void:
	## Swaps what's under the page buttons; the buttons themselves stay put.
	if _pause_body == null or not is_instance_valid(_pause_body):
		return
	pause_page = page
	if page != "":
		_pause_last = page
	for p: String in _pause_tabs:
		(_pause_tabs[p] as Button).set_pressed_no_signal(p == page)
	for c in _pause_body.get_children():
		_pause_body.remove_child(c)
		c.queue_free()
	match page:
		"":
			var l := UiKit.label("Pick a page above for the settings and help.", 16, UiKit.PAPER.darkened(0.15))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_pause_body.add_child(l)
		"help":
			_pause_body.add_child(HelpView.build(430.0))
		_:
			var settings := SettingsPanel.new()
			settings.section = page
			settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			settings.changed.connect(ctl.apply_settings)
			_pause_body.add_child(settings)


func cycle_pause_page(step: int) -> void:
	## LB / RB in the pause menu: the next page along.
	var pages: Array = PAUSE_PAGES.keys()
	var i := pages.find(pause_page)
	var next: String = (pages[0] if step > 0 else pages[-1]) if i < 0 else pages[(i + step + pages.size()) % pages.size()]
	show_pause_page(next)
	(_pause_tabs[next] as Button).grab_focus()


func pause_respawn(button: Button = null) -> void:
	## Ctrl+K on a keyboard. Asks once first, as it leaves your cheese and
	## materials behind.
	if button != null and button.text != "Really respawn?":
		button.text = "Really respawn?"
		return
	close_dialog()
	m.respawn(rat)
	_push_toast("Back at base. Your cheese and materials stayed behind.", UiKit.PAPER)


func _quit_pressed(button: Button) -> void:
	## Asks once: the first press arms it, the second quits to the desktop.
	if button.text != "Really quit?":
		button.text = "Really quit?"
		return
	get_tree().paused = false
	get_tree().quit()


func export_map() -> String:
	## Saves a copy of the current map (carvings, gate layers and siege
	## machines included) that the setup screens can load again.
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := "%s/%s_%s.bwmap" % [VoxelWorld.MAPS_DIR, "freebuild" if m.free_mode else "map", stamp]
	var ok := m.world.save_to(path, m.save_extra())
	if ok and OS.has_feature("web"):
		# a browser keeps its files out of sight: hand the map over as a download too
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(path), path.get_file(), "application/octet-stream")
		_push_toast("Exported %s - it's in your downloads, and under Map when you set up a game" % path.get_file(), UiKit.BRASS)
		return path
	_push_toast(("Exported %s - pick it under Map when you set up a game" % path.get_file()) if ok else "Export failed - see the log", UiKit.BRASS)
	return path if ok else ""


func _exit() -> void:
	get_tree().paused = false
	exit_requested.emit()


func _on_won(_team: int) -> void:
	close_dialog()
	open_dialog("results")
	get_tree().paused = false


func _show_results() -> void:
	## The end-of-match screen (ResultsScreen) fills the whole view.
	var r := ResultsScreen.new()
	r.m = m
	r.me = rat
	r.next_game.connect(func() -> void: rematch_requested.emit(false))
	r.to_lobby.connect(func() -> void: rematch_requested.emit(true))
	r.leave.connect(_exit)
	for c in _root.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false   # the hotbar, score and the rest: the results screen replaces them
	_root.add_child(r)
	_dialog = r
	results = r
	r.first_button().grab_focus()
