class_name Hud
extends CanvasLayer
## In-match interface: scoreboard, stamina, hotbar, ability cards, toasts,
## world markers, plus the workshop / inventory / pause / results dialogs.
## Reads match state every frame; all purchases and class changes go through
## the Match authority.

signal exit_requested
signal rematch_requested(to_lobby: bool)   # the results screen: the next game (or the host: back to the lobby)
signal first_match_requested               # Learn to Play's results: its "Play your first match"
signal jump_requested(settings: Dictionary)   # the debug menu: another map or mode, now
signal play_requested(settings: Dictionary)   # the level editor: a test match, or back from one
signal start_requested       # the host pressed Start in the lobby

const MAT_SHORT := ["Dirt", "Stone", "Ice", "Obsid."]

var m: Match
var rat: Rat
var ctl: PlayerController
const BACK_HOLD := 0.4   # s: controller Back held this long turns the gizmo paths on / off (a tap: the Workshop)
var _back_down := false
var _back_t := 0.0
var _back_used := false
var perf: PerfReadout              # the F3 performance card (top left)
var recorder: FrameRecorder       # F4: records frame times to a log file (its REC card sits under the F3 card)
var hud_hidden := false            # F1 (or the admin panel): the whole HUD hidden, for screenshots and trailers
var _spec_tag: PanelContainer      # "Spectating ..." under the scoreboard while the spectator camera is on
var _spec_text: Label

var _root: Control
var _score_labels: Array[Label] = []   # the ribbon's two chips: BLUE n, RED n (Menagerie: the vault, the machines)
var _mid_plate: PanelContainer         # the scoreboard's middle: FIRST TO 8, yellow on a last trip
var _was_last := false
var _moon_tab: PanelContainer          # under it: when the next Moon Cheese falls
var _moon_label: Label
var _moon_soon := false
var _you_tags: Array[Control] = []     # a small YOU tab under your own team's chip (team races only)
var _starter_on := false                # a new player's first matches: the starter goals pinned on the sticky note
var _starter_seen: Array = []           # which starter goals were done last time the note was drawn (a newly done one chimes)
var _ribbon: HBoxContainer          # Zone A: the one scoreboard ribbon, top centre
var _ribbon_sub: Label              # the match's status line, at the top of the sticky note (Menagerie ready vote, Scrap Race value)
var _notes: PanelContainer         # top right: a small sticky note, pinned - the status line and the latest messages
var _mult: Label                    # the match info the Esc menu shows (not on screen)
var _mm_clock: Label   # (Menagerie) the day or night and its time left: the ribbon's middle
var _mult2: Label
var _lobby_banner: Label
var _lobby_box: Control           # (the lobby banner's paper: it steps aside for menus)
var _lobby_rulez: Label            # the lobby: the next match's Rulez, for everyone waiting
var _setup_banner: Label          # the Setup Phase: time left and what's allowed
var _setup_banner_box: Control
var _countdown: Label             # ...and its last ten seconds, big
var _stamina: StaminaBar          # the stamina bar, bottom centre above the pockets
var _winded_seen := -1            # the rat's winded_tries last frame (-1: not seen yet)
var _winded_at := -100000         # when the last huff played (ms)
var _pill: HBoxContainer          # the context strip's trigger part ([RMB] Place Spring)
var _pill_key: PanelContainer
var _pill_text: Label
var _verb_hint: HBoxContainer     # the context strip: a special tool's two mouse verbs, for VERB_HINT_TIME after it's taken up
var _verb_t := 0.0
var _verb_for := ""
var _note: Label                 # the hand's short notes, on a scrap of paper above the strip
var _glide_hint: Label            # JIT: a sticky note above the strip, a fall with the Paper Airplane folded
var _jit_box: PanelContainer      # JIT: above the bottom bar (pass to a teammate, open the workshop)
var _jit_label: Label
var _gear_callout: PanelContainer # JIT: over the gear badge, 3 s after new gear goes on
var jit := JitHints.new()
var _carried_was := 0
var _strip: PanelContainer        # bottom right: the cream context card - what you aim at, then [RMB] what it does
var _id_card: PanelContainer      # bottom left: the taped kraft class ID card...
var _chit: PanelContainer         # ...the scrap chit paperclipped to it...
var _coasters: HBoxContainer      # ...and beside it the T and Tab coasters
var _scrap_extra: Label           # (the chit's small second line: the colony pool, scrap not banked yet)
var _class_icon: TextureRect
var _team_label: Label
var _scrap_label: Label
var _pockets: Array[Dictionary] = []   # the four Pocket Cards: {cap, card, stack, backs, tabs, role}
var _ability_badge: RadialBadge   # the class ability (and the second, on a small disc)
var _gear_badge: RadialBadge      # the worn gear (Tab / X uses it)
var _cd_max: Dictionary = {}      # cooldown -> its longest value seen (for the badges' clock wipe)
var _bumpers: Array[PanelContainer] = []      # the LB / RB caps either side of the pockets
var _pack_hl := ""                  # the Pack entry under the mouse / controller focus (what a key press assigns)
var _pack_tiles: Dictionary = {}    # entry -> its button in the Pack
var _pack_info: Label               # the Pack's line about the highlighted entry
var _pack_bar: Array[PanelContainer] = []     # Manage Pockets: the four pockets as they are now
var _pack_name: Label               # the inspector: the highlighted entry's name...
var _pack_how: Label                # ...and the keys that assign it
var _pack_error := ""               # why the last slot picked was refused
var _style_slot_sel: StyleBox       # the selected hotbar slot: one gold outline
## The handoff palette: paper, kraft, ink and cheese gold; teal marks the
## two quick keys that swap the selected slot's item (Q / E).
const C_PAPER := UiKit.CREAM
const C_KRAFT := UiKit.KRAFT
const C_INK := UiKit.INK
const C_GOLD := UiKit.GOLD
const C_TEAL := UiKit.CREAM          # the flip tabs: cream on cutting-mat teal
const C_TEAL_BG := UiKit.MAT
const SLOT_GOLD := C_GOLD
const SLOT_PX := 62                 # a pocket card is a square this big
const ROLE_SHORT := {"tools": "Tools", "favorites": "Favorites", "blocks": "Blocks", "gizmos": "Gizmos"}
const ROLE_CAP := {"favorites": "Favs"}   # (the pocket card's index tab: 2 * Favs, with a star sticker)
var _style_slot_empty: StyleBox     # an empty pocket: faded kraft
var _style_slot_fav: StyleBox       # the Favorites pocket: a sticky note
var _style_hand: StyleBox           # the hand label: plain...
var _style_hand_gold: StyleBox      # ...or outlined gold when the hand holds an off-bar tool
var _hand_box: PanelContainer
var _hand_label: Label              # "GLUE SENTRY IN HAND"
var _verb_caps: Array[PanelContainer] = []   # LMB / RMB (RT / LT)...
var _verb_labels: Array[Label] = []           # ...and what each does with the hand
var _stash_labels: Dictionary = {}   # resource -> Label in the stash section
var _status: Label
var _cheese_row: HBoxContainer
var _next_icon: TextureRect      # a class picked away from base: its face on the portrait's corner until the switch
var _shield_icon: TextureRect    # Menagerie: a small shield by the ID card while you're protected after a respawn
const CENTRE_COUNTDOWN := 3      # the Setup Phase's big number shows for the last 3 seconds only
var _mm_down_t := -1.0           # seconds left knocked out (the colony's own count, sent to players' games)
var _bottom: VBoxContainer      # target line, stamina and the hotbar, centred at the bottom
var _hotbar: HBoxContainer
var _side_panels: Array[Control] = []   # the corner panels (the ID card group and the context card)
var _left_box: Control                  # the bottom-left group: ID card, scrap chit, coasters
var _sides_for := Vector2.ZERO          # the window size the corner panels were placed for (_place_side_panels)
var _sides_lifted := false              # a window too narrow for the pockets between them: they sit above the bar
var _target: Label
var _toasts: VBoxContainer
var _toast_queue: Array = []      # [text, color, pin] lines waiting for room on the note (_push_toast)
var _marker_labels: Array[HBoxContainer] = []   # an icon (or text) and the distance, per marker in view
## Markers drawn as a little picture (and the distance) rather than words.
const RAID_MARK := "Raid"
const MOON_MARK := "Moon Cheese soon"
const MARKER_ICONS := {"Beacon": "beacon", "Cheese": "cheese", "Home": "home", "Cheese here": "cheese", "Cheese!": "cheese", "RAID!": "raid", MatchBeats.MARK: "cheese", RAID_MARK: "raid", MOON_MARK: "moon"}
var _dialog: Control
var comms_wheel: CommsWheel
var results: ResultsScreen      # the end-of-match screen, once it is up
var _dialog_kind := ""
var _dialog_notice: Label
var _dialog_scrap: Label
var _owned_labels: Array[Label] = []
var _price_labels: Dictionary = {}   # workshop item id -> its row price (kept live: the colony pool and your pack change)
var _buy_button: Button = null
var _buy_id := ""
var _shop_detail: Label
var _crosshair: Control
var _tear: TextureRect             # hit from off to the side: a torn-paper edge on that side, fading (HIT_TEAR_TIME)
var _tear_t := 0.0
var _seen_scores: Array[int] = [0, 0]   # the scores last drawn: a rise pops that team's chip and stamps "+N"
var _rolled: Array[float] = [0.0, 0.0]   # the numbers the scoreboard shows, counting up (or down) to the real scores
var _roll_to: Array[float] = [0.0, 0.0]  # the score each roll is heading for
var _roll_rate: Array[float] = [1.0, 1.0] # points per second for the current roll
const ROLL_TIME := 0.45                  # a score change rolls over about this long, however big it is
var _style_slot: StyleBox
var _cheese_tex: Texture2D
var _focus_pick: Control        # where a controller's focus starts in the open dialog
var _was_low := false            # (Menagerie) the vault's count is red
var _ribbon_now: Array = []      # this frame's ribbon_text()
var shop_page := "all"           # the workshop category showing: "all" or one of ClassDefs.SHOP_CATS
var pack_page := "all"           # the Pack's category showing: "all", "tools", "blocks" or "gizmos"
var _star_buttons: Dictionary = {}   # item id -> its star buttons in the open Workshop / Pack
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
var _shop_card_box: HBoxContainer  # the footer: the picked item and the Buy button
var pause_page := ""            # the pause menu page showing
var _pause_last := "sound"       # ...and the one it opens on next time
var _pause_tabs: Dictionary = {}  # page -> its button along the top of the pause menu
var _pause_body: VBoxContainer   # where the chosen page's options go
var _want_capture := false      # play is on: the mouse should be captured
var _had_capture := false       # (browser) we had it, so losing it means Esc was pressed
var _click_hint: Label          # (browser) "Click to play" while the page has the mouse
var _objective: Label           # top centre: what this mode asks of you right now
var _knock_row: HBoxContainer   # four knock marks by the portrait (Menagerie hits, Base Defense bonks, a wheel carrier's knocks)


func knock_marks() -> int:
	## How many of the ID card's knock marks are filled: machine hits in the
	## Menagerie, a wheel carrier's knocks in Capture the Cheese, otherwise the
	## defender bonks taken inside the enemy base.
	if m.menagerie.on or (m.capture.on and rat.haul > 0.0):
		return rat.mm_hits
	return rat.evict_hits
var _told_wheel := false        # (Capture the Cheese: "You've got the wheel!" once per match)
var _was_hauling := false       # (Capture the Cheese: carrying a wheel, last frame)
var _closing_hold := false      # a menu just closed: the game waits for its button to come up
var _code := CheatCode.new()    # Up Up Down Down Left Right Left Right B A: infinite resources in the playground, the debug menu in a match

## Workshop, pack and paint pots are tabs of one dialog, so a controller can
## reach all three (LB / RB switch between them).
const MENU_SIZE := UiKit.MENU_SIZE   # every in-game menu tab and the Esc menu: one size, so nothing resizes
const TABS := ["workshop", "stash", "class"]   # the Workshop's three tabs, always in this order
const TAB_NAMES := {"workshop": "SHOP", "stash": "TEAM STASH", "class": "CLASS"}
const TAB_ICONS := {"workshop": "scrap", "stash": "stash", "class": "helmet"}
## The Workshop's Recommended strip: three starters per class.
const RECOMMENDED := {"scout": ["spring", "jetpack", "trap"], "digger": ["ladder", "dynamite", "bubbles"],
	"builder": ["highway", "conveyor", "teleporter"], "saboteur": ["dynamite", "windup", "impulse"]}
const GRID_COLS := 4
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
	perf = PerfReadout.new()   # (top left, the HUD's one free corner; F3 or Settings > Video)
	_root.add_child(perf)
	recorder = FrameRecorder.new()
	recorder.m = m
	recorder.rat = rat
	recorder.perf = perf
	recorder.saved.connect(func(path: String) -> void:
		_push_toast("Frame log saved: %s  (Settings > Video > Open frame logs)" % path.get_file(), UiKit.INK))
	_root.add_child(recorder)
	Config.setting_changed.connect(func(key: String) -> void:
		if key == "perf_readout" and is_instance_valid(perf):
			perf.visible = bool(Config.get_value("perf_readout")))
	_cheese_tex = Icons.tex("cheese")
	# the pocket cards: kraft while put away, the Favorites pocket a yellow
	# sticky note, the one in hand a lifted cream ruled card
	_style_slot = UiKit.paper("btn_kraft", 6, 4)
	_style_slot_fav = UiKit.paper("btn_sticky", 6, 4)
	_style_slot_sel = UiKit.paper("btn_card", 6, 4)
	_style_slot_empty = UiKit.paper("btn_kraft", 6, 4, Color(1, 1, 1, 0.7))
	_style_hand = UiKit.paper("chip_cream", 10, 2)
	_style_hand_gold = UiKit.paper("chip_sticky", 10, 2)
	_build_top()
	_build_bottom()
	_build_crosshair()
	if OS.has_feature("web"):
		_click_hint = UiKit.label("Click to play", 28, UiKit.INK)
		_click_hint.add_theme_stylebox_override("normal", UiKit.paper("chip_sticky", 22, 12))
		_click_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_click_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_click_hint.grow_vertical = Control.GROW_DIRECTION_BOTH
		_click_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_click_hint.visible = false
		_root.add_child(_click_hint)
	m.toast.connect(_on_toast)
	m.fx.connect(_on_hit_fx)
	_seen_scores = [m.scores[0], m.scores[1]]
	_rolled = [float(m.shown_points(0)), float(m.shown_points(1))]
	_roll_to = _rolled.duplicate()
	m.score_changed.connect(_on_score_changed)
	_build_tear()
	m.notice.connect(func(rat_id: int, text: String) -> void:   # (a personal message for this rat: its hand note)
		if rat != null and rat_id == rat.id:
			_say_note(text))
	if m.free_mode and m.settings.get("editor") is Dictionary:
		map_name = String(m.settings["editor"].get("name", ""))   # (back from a test match)
	m.won.connect(_on_won)
	if m.over:
		_on_won.call_deferred(m.winner)   # (joined during the results: the ending came before we did)
	ctl.notice.connect(_say_note)   # (the hand's own messages: under the crosshair, not in the event toasts)
	ctl.config_requested.connect(_on_tool_config)
	_capture(true)
	# one crisp line per mode, then one MODIFIERS line for everything that's on
	if m.lobby:
		_push_toast("The playground: everything is free. Fly with %s, man a cannon with %s." % [Inputs.key_name("gear"), Inputs.key_name("interact")], UiKit.AMBER, true)
	elif m.free_mode:
		_push_toast("Free Build: %s flies, %s opens the level editor, %s saves." % [Inputs.key_name("fly"), Inputs.key_name("level_editor"), Inputs.key_name("save_map")], UiKit.AMBER, true)
	elif m.menagerie.on:
		_push_toast("MECHANICAL MENAGERIE: build by day, guard the vault by night.", UiKit.AMBER, true)
	elif m.capture.on:
		_push_toast("CAPTURE THE CHEESE: bring their wheel home while yours is safe. First to %d!" % m.goal, UiKit.AMBER, true)
	elif m.scrap_race:
		_push_toast("SCRAP RACE: mine scrap and bank it at home. First to %d!" % m.goal, UiKit.AMBER, true)
	elif not m.map_cheese():
		_push_toast("CHEESE RACE: only Moon Cheese this time. Send it home with gizmos. First to %d!" % m.goal, UiKit.AMBER, true)
	else:
		_push_toast("CHEESE RACE: dig up cheese and carry it home. First to %d!" % m.goal, UiKit.AMBER, true)
	if m.map_note != "":
		_push_toast(m.map_note, UiKit.TEAM[1], true)
	if you_line() != "":
		_push_toast(you_line(), UiKit.team_ink(rat.team), true)
	_starter_on = starter_wanted()
	if _starter_on:
		_starter_seen = Career.starter_live(rat).map(func(g: Array) -> bool: return bool(g[1]))
	if not m.free_mode and Rulez.is_modified(m.rulez):
		var preset := Rulez.preset_name(m.rulez)
		_push_toast("RULEZ: %s%s" % [preset + " - " if preset != "" else "", Rulez.summary(m.rulez, 5)], Color(0.75, 0.9, 1.0), true)
	if m.setup_phase.enabled():
		_push_toast("SETUP PHASE: %d s to build behind the wall.%s" % [int(m.setup_time()), " No cheese yet." if m.map_cheese() and not m.capture.on and not m.menagerie.on else ""], Color(0.85, 0.87, 0.92), true)
	if m.infinite:
		_push_toast("CHEAT CODE: infinite scrap, materials and gadgets for everyone this match!", Color(1.0, 0.85, 0.3), true)


## The raider's card when a defender stands in their own base.
const LOCKED_LINE := "A defender is home - the vault is locked while they stand in it"


func you_line() -> String:
	## The opening line that says who you are: "You're on the Blue team, playing
	## Digger. Bank at your Home marker." (team games only: not the playground,
	## Free Build or the Menagerie, where everyone shares one side).
	if rat == null or m.lobby or m.free_mode or m.menagerie.on:
		return ""
	var where := "Bring their wheel to your Home marker." if m.capture.on else ("Bank scrap at your Home marker." if m.scrap_race else "Bank cheese at your Home marker.")
	return "You're on the %s team, playing %s. %s" % [Match.TEAM_NAMES[rat.team], String(rat.cls["name"]), where]


func _capture(on: bool) -> void:
	_want_capture = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _web_capture() -> void:
	## In a browser the page owns the mouse: Esc takes it back before the game
	## hears the key, and capturing it again needs a click. So: losing it
	## mid-play pauses, and without it a "Click to play" prompt shows.
	if _click_hint == null or m.bot_holds.has("local"):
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
	# the playground's cheat code: once it's under way, its keys and buttons
	# do nothing else (so B doesn't open the workshop, A doesn't jump)
	if m.lobby and _dialog == null:
		var got := _code.feed(CheatCode.token(event), Time.get_ticks_msec() / 1000.0)
		if got >= 3:   # (Up twice alone is a class ability used twice)
			get_viewport().set_input_as_handled()
		if got == CheatCode.CODE.size():
			var said := m.cheat_infinite(rat)
			if said != "":
				_push_toast(said, UiKit.INK)
			return
	# the same code in a match opens the host's debug menu (DebugTools). Its
	# first presses are class abilities on a D-pad, so nothing is held back
	# until it can't be anything else.
	elif _dialog == null and not m.over and not m.bot_holds.has("local") and DebugTools.allowed_here(m):
		var got := _code.feed(CheatCode.token(event), Time.get_ticks_msec() / 1000.0)
		if got >= 5:
			get_viewport().set_input_as_handled()
		if got == CheatCode.CODE.size():
			enter_debug_code()
			return
	# (browser) the click that takes the mouse back is not a dig
	if _click_hint != null and _click_hint.visible and event is InputEventMouseButton and event.is_pressed():
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func enter_debug_code() -> void:
	## The code, entered in a match: the host's debug menu opens.
	var said := DebugTools.unlock(m, rat)
	if said != "":
		_say_note(said)
		return
	open_dialog("debug")


# ---------------------------------------------------------------- layout

func _build_top() -> void:
	## Zone A, top centre: one scoreboard ribbon (BLUE n | FIRST TO goal | RED n;
	## in the Menagerie the vault, the day or night and its clock, the
	## machines), the event toasts under it, the banners.
	for t in 2:
		var l := UiKit.heading("", 24, UiKit.ON_STICKER)
		l.add_theme_color_override("font_shadow_color", UiKit.SHADOW)   # (white on a coloured tag: a soft drop shadow)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_score_labels.append(l)
	# the match info the Esc menu shows (what scrap is worth; the Menagerie's
	# ready vote and goal): kept up to date in _process, never on screen
	_mult = UiKit.label("", 15)
	_mult2 = UiKit.label("", 15)
	for l: Label in [_mult, _mult2] + (_score_labels if m.lobby else ([] as Array[Label])):
		l.visible = false
		_root.add_child(l)   # (hidden, but freed with the HUD: loose, they leaked every match)
	if not m.lobby:
		_ribbon = HBoxContainer.new()
		_ribbon.add_theme_constant_override("separation", -2)
		_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_ribbon.position.y = 8
		_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_ribbon)
		var chip_col: Array = [UiKit.TEAM_TAG[0], UiKit.TEAM_TAG[1]]
		for side in 3:
			var plate := PanelContainer.new()
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if side == 1:
				var mid := UiKit.paper("chip_cream", 18, 6).duplicate() as StyleBox
				mid.content_margin_top = 12   # (a clear band along the top edge, where the tape goes)
				plate.add_theme_stylebox_override("panel", mid)
				plate.z_index = 1   # (the middle sits over the tags' ends, taped down)
				# one line, always the same width: a new score or a ticking clock never moves the ribbon
				_objective = _fixed(UiKit.heading("", 21, C_INK), 236)
				_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				plate.add_child(_objective)
				_mid_plate = plate
				if m.moon.on:
					_moon_tab = _make_moon_tab(plate)
				UiKit.deco(plate, "tape.png", Vector2(0.5, 0.0), Vector2(54, 12), -2.0, Vector2(0, -2))   # (on the clear band, off the lettering)
				if m.menagerie.on:
					_mm_clock = _objective   # (DAY 1 - 3:20 left)
			else:
				var l := _score_labels[0 if side == 0 else 1]
				var tag: StyleBox
				if m.menagerie.on:
					# the vault on a yellow tag, the machines on lilac: dark ink
					tag = UiKit.paper("chip_sticky" if side == 0 else "tab_lilac", 18, 6).duplicate() as StyleBox
					l.add_theme_color_override("font_color", UiKit.INK)
					l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
				else:
					# a team's colour of cardstock (the cream art, dyed)
					var c: Color = chip_col[0 if side == 0 else 1]
					tag = UiKit.paper("chip_cream", 18, 6, c.lightened(0.08)).duplicate() as StyleBox
				if side == 0:
					tag.content_margin_left = 30   # (room for the brad: it never sits on a letter)
				else:
					tag.content_margin_right = 30
				plate.add_theme_stylebox_override("panel", tag)
				plate.rotation_degrees = -1.2 if side == 0 else 1.2   # (a little askew: pinned paper)
				var brad_in := -14 if m.menagerie.on else 10   # (the Menagerie's words need the whole tag: the brad sits out in its margin)
				_fixed(l, 196 if m.menagerie.on else 160)
				if m.menagerie.on:
					l.custom_minimum_size.y = 34   # (both tags the same height)
					l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					if side == 2:
						l.add_theme_font_size_override("font_size", 19)   # ("Tonight: 136 machines")
				plate.add_child(l)
				if not m.menagerie.on:
					_you_tags.append(_you_tag(plate))
				UiKit.deco(plate, "brad.png", Vector2(0.0 if side == 0 else 1.0, 0.0), Vector2(14, 14), 0.0, Vector2(brad_in if side == 0 else -brad_in, 8))
				plate.visible = not m.free_mode
			_ribbon.add_child(plate)
	if m.lobby:
		var banner := UiKit.panel()
		banner.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 20, 7))
		banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		banner.position.y = 8
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lobby_banner = UiKit.heading("", 21)
		_lobby_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lobby_rulez = UiKit.label("", 15, UiKit.INK_MUTED)
		_lobby_rulez.name = "LobbyRulez"
		_lobby_rulez.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 0)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(_lobby_banner)
		lines.add_child(_lobby_rulez)
		banner.add_child(lines)
		_root.add_child(banner)
		_lobby_box = banner
		UiKit.tape(banner, Vector2(0.5, 0.0), Vector2(70, 22), 2.0)
	if m.setup_phase.enabled():
		var sb := UiKit.panel()
		sb.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 18, 6))
		sb.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		sb.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sb.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sb.offset_bottom = -150   # (just above the stamina bar and the target line, clear of the messages at the top)
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_setup_banner = UiKit.heading("", 19)
		_setup_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.add_child(_setup_banner)
		_root.add_child(sb)
		_setup_banner_box = sb
		_countdown = UiKit.heading("", 120, UiKit.STICKY)
		_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_countdown.grow_vertical = Control.GROW_DIRECTION_BOTH
		_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_countdown.add_theme_constant_override("outline_size", 14)
		_countdown.add_theme_color_override("font_outline_color", UiKit.INK)
		_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_countdown.visible = false
		_root.add_child(_countdown)
	# the notes: a small yellow sticky note pinned in the top right corner, its
	# bottom corner curling up - the match's status line over the latest
	# messages. It grows down as messages come, never over the middle of the
	# screen, and is only up while it has something to say.
	_notes = PanelContainer.new()
	var ns := UiKit.paper("sticky_curl", 16, 10).duplicate() as StyleBox
	ns.content_margin_top = 20      # (under the pin)
	ns.content_margin_right = 20
	ns.content_margin_bottom = 26   # (clear of the curled corner)
	_notes.add_theme_stylebox_override("panel", ns)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notes.offset_right = -16
	_notes.offset_left = -16 - NOTE_W
	_notes.offset_top = 12
	_notes.offset_bottom = 12
	_notes.visible = false
	_root.add_child(_notes)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 4)
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes.add_child(nv)
	_ribbon_sub = UiKit.heading("", 15, UiKit.INK)
	_ribbon_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ribbon_sub.visible = false
	nv.add_child(_ribbon_sub)
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 4)
	nv.add_child(_toasts)
	UiKit.deco(_notes, "pushpin.png", Vector2(0.5, 0.0), Vector2(26, 26), 0.0, Vector2(2, -13))   # (props hang off the padded content: up over the top margin)


func _plate(pad_h := 12, pad_v := 8) -> StyleBox:
	## A scrap of cream paper behind a floating HUD note.
	return UiKit.paper("chip_cream", pad_h, pad_v)


func _key(text: String) -> PanelContainer:
	## A key cap with a key's name on it (its label is child 0, to update).
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.paper("keycap", 6, 2))
	p.custom_minimum_size = Vector2(26, 24)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UiKit.heading(text, 13, UiKit.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	p.add_child(l)
	var g := TextureRect.new()   # (a D-pad arm, drawn: child 1)
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g.custom_minimum_size = Vector2(18, 18)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.visible = false
	p.add_child(g)
	return p


static func _key_text(p: PanelContainer, text: String) -> void:
	text = {"Escape": "Esc", "Control": "Ctrl", "Space": "Space"}.get(text, text)
	var gt := UiKit.glyph(text)
	var l := p.get_child(0) as Label
	var shown := "" if gt != null else text
	if l.text != shown:
		l.text = shown
	var g := p.get_child(1) as TextureRect
	if g.texture != gt:
		g.texture = gt
		g.visible = gt != null


func _build_bottom() -> void:
	## The bottom of the screen: no slab across it - paper pieces at fixed
	## places, each always the same size, so nothing shifts as the hand, the
	## aim or the input device changes:
	##   left    a taped kraft class ID card (portrait, class, team or knocks,
	##           the cheese you carry) with the scrap chit clipped on, then two
	##           round cardboard coasters: the class ability (T) and the worn gear (Tab)
	##   centre  the stamina bar, the four Pocket Cards and the hand's name
	##           under them (LB / RB at its ends on a controller)
	##   right   the context card: what you aim at, then what the trigger does there
	## The hand's short notes float just above the stamina bar. All of it hides
	## while the Workshop, Manage Pockets or the pause menu is open.
	var bottom := VBoxContainer.new()
	_bottom = bottom
	# (placed and scaled every frame by _fit_bottom, so it always fits the screen)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 5)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	_root.add_child(bottom)
	# the hand's short notes ("Grapple Gloves put away", "Too far"): a scrap of
	# paper that fades, floating over the stamina bar (it moves nothing)
	_note = UiKit.label("", 15, UiKit.INK)
	_note.add_theme_stylebox_override("normal", _plate(12, 3))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(460, 0)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.modulate.a = 0.0
	_root.add_child(_note)
	# JIT: the Paper Airplane folded in a fall - a sticky note, in the same place
	_glide_hint = UiKit.heading("", 16, UiKit.INK)
	_glide_hint.add_theme_stylebox_override("normal", UiKit.paper("chip_sticky", 12, 4))
	_glide_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glide_hint.visible = false
	_root.add_child(_glide_hint)
	# the stamina bar
	_stamina = StaminaBar.new()
	bottom.add_child(_stamina)
	# JIT: a gentle prompt on a sticky note just above the context card (placed by _fit_bottom)
	_jit_box = PanelContainer.new()
	_jit_box.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 14, 5))
	_jit_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jit_label = UiKit.heading("", 16, UiKit.INK)
	_jit_box.add_child(_jit_label)
	_jit_box.visible = false
	_root.add_child(_jit_box)
	# the 4 Smart Pockets
	var hot := HBoxContainer.new()
	_hotbar = hot
	hot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # (its own width: the corner cards measure against it)
	hot.add_theme_constant_override("separation", 2)
	hot.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(hot)
	_pockets.clear()
	for p in PlayerController.POCKETS.size():
		hot.add_child(_make_pocket(p))
	# under them the hand's name, with LB / RB at the row's ends on a controller
	# (always there, only shown on a controller: the row never changes size)
	var hand_row := HBoxContainer.new()
	hand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_row.add_theme_constant_override("separation", 0)
	bottom.add_child(hand_row)
	_bumpers.clear()
	for k in 2:
		_bumpers.append(_key(""))
	hand_row.add_child(_bumpers[0])
	var gap_l := Control.new()
	gap_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_row.add_child(gap_l)
	_hand_box = PanelContainer.new()
	_hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_box.add_theme_stylebox_override("panel", _style_hand)
	_hand_label = UiKit.heading("", 13, UiKit.INK)
	_hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand_label.clip_text = true
	_hand_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hand_label.custom_minimum_size = Vector2(240, 0)
	_hand_box.add_child(_hand_label)
	hand_row.add_child(_hand_box)
	var gap_r := Control.new()
	gap_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_row.add_child(gap_r)
	hand_row.add_child(_bumpers[1])

	# right: the context card - a cream ruled index card, always the same
	# size: what you aim at (up to two lines), then what the trigger does there
	# ([RMB] Place dirt), or for a moment a special tool's two verbs
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UiKit.paper("btn_card", 14, 8))
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_strip.offset_right = -14
	_strip.offset_left = -14 - CARD_W
	_strip.offset_bottom = -12
	_strip.offset_top = -12 - CARD_H
	_strip.visible = false
	_root.add_child(_strip)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_child(sv)
	_target = UiKit.heading("", 15, UiKit.INK)
	_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target.max_lines_visible = 2
	_target.clip_text = true
	_target.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_target.custom_minimum_size = Vector2(0, 46)   # (two lines)
	sv.add_child(_target)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.custom_minimum_size = Vector2(0, 28)
	sv.add_child(sh)
	# what the place trigger does there ([RMB] Place dirt), or why it can't
	_pill = HBoxContainer.new()
	_pill.add_theme_constant_override("separation", 6)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pill_key = _key("")
	_pill_key.custom_minimum_size = Vector2(40, 24)
	_pill.add_child(_pill_key)
	_pill_text = _clipped(UiKit.heading("", 15, UiKit.INK))
	_pill.add_child(_pill_text)
	_pill.visible = false
	sh.add_child(_pill)
	# a special tool's two verbs (LMB / RMB), for a moment after it's taken up
	_verb_hint = HBoxContainer.new()
	_verb_hint.add_theme_constant_override("separation", 5)
	_verb_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_verb_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verb_caps.clear()
	_verb_labels.clear()
	for k in 2:
		var vc := _key("")
		vc.custom_minimum_size = Vector2(40, 24)
		_verb_hint.add_child(vc)
		_verb_caps.append(vc)
		var vl := _clipped(UiKit.heading("", 14, UiKit.INK))
		_verb_hint.add_child(vl)
		_verb_labels.append(vl)
	_verb_hint.modulate.a = 0.0
	_verb_hint.visible = false
	sh.add_child(_verb_hint)
	_side_panels.append(_strip)

	# left: the class ID card, taped on, with the scrap chit clipped to it,
	# then the two coasters
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	left.offset_left = 10
	left.offset_bottom = -12
	_root.add_child(left)
	_id_card = PanelContainer.new()
	_id_card.add_theme_stylebox_override("panel", UiKit.paper("btn_kraft", 8, 8))
	_id_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_id_card.size_flags_vertical = Control.SIZE_SHRINK_END
	left.add_child(_id_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_id_card.add_child(row)
	# the portrait: the class picture on a cream photo square
	var photo := PanelContainer.new()
	photo.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 4, 4))
	photo.custom_minimum_size = Vector2(46, 46)
	photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_class_icon = TextureRect.new()
	_class_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_class_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_class_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	photo.add_child(_class_icon)
	# (out of the layout like the shield: the card never changes size)
	_next_icon = TextureRect.new()
	_next_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_next_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_next_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_next_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_next_icon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_next_icon.offset_left = -14.0
	_next_icon.offset_right = 10.0
	_next_icon.offset_top = -14.0
	_next_icon.offset_bottom = 10.0
	_next_icon.visible = false
	_class_icon.add_child(_next_icon)
	row.add_child(photo)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 0)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.custom_minimum_size = Vector2(ID_W, 0)
	_status = _fixed(UiKit.heading("", 20), ID_W)
	who.add_child(_status)
	_team_label = _fixed(UiKit.label(Match.TEAM_NAMES[rat.team] + " Team", 14, UiKit.team_ink(rat.team)), ID_W)
	who.add_child(_team_label)
	if not (m.lobby or m.free_mode):
		# the knock marks: always there in the Menagerie; in the other modes they
		# show while a count is running (Base Defense bonks, a wheel carrier's
		# knocks). The row keeps its place either way, so the card never shifts.
		_knock_row = HBoxContainer.new()
		_knock_row.add_theme_constant_override("separation", 4)
		for i in maxi(Config.MM_HITS_HOME, Config.EVICT_BONKS):
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(12, 12)
			pip.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM, UiKit.INK, 2, 2, 0))
			_knock_row.add_child(pip)
		_knock_row.modulate.a = 1.0 if m.menagerie.on else 0.0
		who.add_child(_knock_row)
	_cheese_row = HBoxContainer.new()
	_cheese_row.custom_minimum_size = Vector2(ID_W, 20)   # (a big pouch shrinks its pips to fit: _sync_cheese)
	_cheese_row.add_theme_constant_override("separation", 0)
	who.add_child(_cheese_row)
	row.add_child(who)
	if m.menagerie.on:
		# (pinned over the portrait's top right corner, out of the layout: the
		# card keeps its width when it shows, so nothing beside it moves)
		_shield_icon = Icons.rect("shield", 22)
		_shield_icon.tooltip_text = "Protected: no fighting for a moment after you respawn"
		_shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shield_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_shield_icon.offset_left = -14.0
		_shield_icon.offset_right = 8.0
		_shield_icon.offset_top = -10.0
		_shield_icon.offset_bottom = 12.0
		_shield_icon.visible = false
		_class_icon.add_child(_shield_icon)
	UiKit.tape(_id_card, Vector2(0.0, 0.0), Vector2(58, 20), -32.0)
	if Career.has_sticker():
		UiKit.deco(_id_card, "star_gold.png", Vector2(0.0, 1.0), Vector2(22, 22), 14.0, Vector2(12, -9))   # (the Starter Rat sticker)
	# the scrap chit: a cream tag paperclipped onto the card's right end, the
	# scrap icon over the count (and a small second line: the colony pool,
	# scrap not banked yet)
	_chit = PanelContainer.new()
	var cs := _plate(5, 4).duplicate() as StyleBox
	cs.content_margin_top = 12   # (under the clip)
	_chit.add_theme_stylebox_override("panel", cs)
	_chit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var coin := VBoxContainer.new()
	coin.add_theme_constant_override("separation", -2)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ci := Icons.rect("scrap", 20)
	ci.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coin.add_child(ci)
	_scrap_label = _fixed(UiKit.heading("", 18, UiKit.INK), CHIT_W)
	_scrap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin.add_child(_scrap_label)
	_scrap_extra = _fixed(UiKit.label("", 12, UiKit.INK_MUTED), CHIT_W)
	_scrap_extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scrap_extra.custom_minimum_size.y = 14
	coin.add_child(_scrap_extra)
	_chit.add_child(coin)
	row.add_child(_chit)
	UiKit.deco(_chit, "paperclip.png", Vector2(0.3, 0.0), Vector2(11, 32), -6.0, Vector2(0, 3))
	# the two coasters - the class ability (a small second coaster for the
	# second ability) and the worn gear
	_coasters = HBoxContainer.new()
	_coasters.add_theme_constant_override("separation", -24)   # (the badges leave room for a second disc: the discs sit side by side)
	_coasters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coasters.size_flags_vertical = Control.SIZE_SHRINK_END
	left.add_child(_coasters)
	_ability_badge = RadialBadge.new()
	_coasters.add_child(_ability_badge)
	_gear_badge = RadialBadge.new()
	_coasters.add_child(_gear_badge)
	_side_panels.append(left)
	_left_box = left
	# JIT: the gear badge's callout, 3 s after new gear goes on
	_gear_callout = PanelContainer.new()
	_gear_callout.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 12, 4))
	_gear_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gl := UiKit.heading("", 14, UiKit.INK)
	_gear_callout.add_child(gl)
	_gear_callout.visible = false
	_gear_callout.top_level = true   # (drawn over the coasters, placed by _fit_bottom)
	_gear_badge.add_child(_gear_callout)


const ID_W := 86.0     # the ID card's name column: a fixed width
const MIN_BOTTOM_SCALE := 0.85   # the centre column shrinks this far to fit between the corner panels, no further
const CHIT_W := 40.0   # the scrap chit's count: a fixed width


static func _clipped(l: Label) -> Label:
	## A label that takes what room its row has left and ends in "..." past it:
	## it never pushes the row wider.
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## The empty pocket's faint picture of what goes in it.
## Special tools: taking one up shows its two mouse verbs for a moment.
const VERB_TOOLS := ["chisel", "pantograph", "paintbrush", "gloves"]
const POCKET_ICON := {"tools": "hammer", "favorites": "star", "blocks": "dirt", "gizmos": "spring"}


func _make_pocket(p: int) -> VBoxContainer:
	## One Pocket Card: its number and name over a square card, with the
	## edges of more cards peeking out behind it when the pocket holds more
	## than one thing, and (while it's in hand) "< Q" / "E >" flip tabs
	## on its sides.
	var role := String(PlayerController.POCKETS[p])
	var grp := VBoxContainer.new()
	grp.add_theme_constant_override("separation", 2)
	grp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := UiKit.heading("", 13, UiKit.INK)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cap_tab := PanelContainer.new()   # (the card's index tab: its number and name)
	cap_tab.add_theme_stylebox_override("panel", UiKit.paper("tab_manila", 8, 1))
	cap_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_tab.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cap_tab.custom_minimum_size = Vector2(SLOT_PX + 14, 0)
	var cap_row := HBoxContainer.new()
	cap_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_row.add_theme_constant_override("separation", 2)
	cap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if role == "favorites":
		cap_row.add_child(UiKit._texture(UiKit.tex("star_gold.png"), Vector2(14, 14)))
	_clipped(cap)   # (the tab keeps its width with or without the key's number)
	cap_row.add_child(cap)
	cap_tab.add_child(cap_row)
	grp.add_child(cap_tab)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 0)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grp.add_child(line)
	var tabs: Array[PanelContainer] = []
	for side in 2:
		var tab := PanelContainer.new()
		tab.add_theme_stylebox_override("panel", UiKit.box(C_TEAL_BG, C_TEAL_BG.darkened(0.3), 5, 1, 2))
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tab.custom_minimum_size = Vector2(24, 30)
		var tl := UiKit.heading("", 12, C_TEAL)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.clip_text = true   # (the tab never widens: a D-pad shows as a glyph, not words)
		tab.add_child(tl)
		tab.set_meta("label", tl)
		var tg := TextureRect.new()
		tg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tg.custom_minimum_size = Vector2(18, 18)
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tg.visible = false
		tab.add_child(tg)
		tab.set_meta("glyph", tg)
		tabs.append(tab)
	line.add_child(tabs[0])
	var stack := Control.new()   # (the card and the edges behind it)
	stack.custom_minimum_size = Vector2(SLOT_PX + 8, SLOT_PX + 8)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.pivot_offset = stack.custom_minimum_size * 0.5
	line.add_child(stack)
	var backs: Array[Panel] = []
	for b in 2:
		var back := Panel.new()
		back.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM.darkened(0.06 + 0.06 * b), UiKit.INK_MUTED, 4, 1, 0))
		back.size = Vector2(SLOT_PX, SLOT_PX)
		back.position = Vector2(4 + 3 * (b + 1), 4 - 3 * (b + 1))
		back.rotation = deg_to_rad(3.0 + 3.0 * b)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(back)
		backs.append(back)
	backs.reverse()   # (the farther card drawn first)
	for b in backs:
		stack.move_child(b, 0)
	var card := _slot("", "")
	card.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
	card.position = Vector2(4, 4)
	card.size = Vector2(SLOT_PX, SLOT_PX)
	card.set_meta("role", role)
	stack.add_child(card)
	# the gold star: always on Favorites, on another pocket while its item is starred
	var star := UiKit._texture(UiKit.tex("star_gold.png"), Vector2(20, 20))
	star.size = Vector2(20, 20)
	star.position = Vector2(SLOT_PX - 8, -4)
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.visible = role == "favorites"
	stack.add_child(star)
	line.add_child(tabs[1])
	_pockets.append({"cap": cap, "card": card, "stack": stack, "backs": backs, "tabs": tabs, "role": role, "star": star})
	return grp


func _sync_pockets() -> void:
	## The four Pocket Cards: each one's item (or its faint picture when
	## empty), the one in hand gold, a little larger, with its flip tabs.
	for p in _pockets.size():
		var pk: Dictionary = _pockets[p]
		var card := pk.card as PanelContainer
		var it := ctl.pocket_item(p)
		var on := ctl.hand == "" and p == ctl.sel
		var many := ctl.pocket_items(p).size() > 1
		_fill_slot(card, "", it, on)
		var ic := card.get_meta("icon") as TextureRect
		if it == "":
			var want := Icons.tex(String(POCKET_ICON[pk.role]))
			Icons.put(ic, want)
		var faint := Color(1, 1, 1, 0.3) if it == "" else Color.WHITE
		if ic.self_modulate != faint:
			ic.self_modulate = faint
		var num := "" if Inputs.using_pad else Inputs.key_name("pocket_%d" % (p + 1)) + "  "
		var cap_text := num + String(ROLE_CAP.get(pk.role, ROLE_SHORT[pk.role]))
		var cap := pk.cap as Label
		if cap.text != cap_text:
			cap.text = cap_text
		var capc := UiKit.INK if on else UiKit.INK_MUTED
		if cap.get_theme_color("font_color") != capc:
			cap.add_theme_color_override("font_color", capc)
		for b: Panel in pk.backs:
			b.visible = many
		var star_on: bool = pk.role == "favorites" or it != "" and ctl.is_starred(it)
		if (pk.star as Control).visible != star_on:
			(pk.star as Control).visible = star_on
		var stack := pk.stack as Control
		var sc := Vector2(1.08, 1.08) if on else Vector2.ONE
		if stack.scale != sc:
			stack.scale = sc
		var tabs: Array = pk.tabs
		for side in 2:
			var tab := tabs[side] as PanelContainer
			var show := on and many
			var a := 1.0 if show else 0.0
			if tab.modulate.a != a:
				tab.modulate.a = a   # (hidden tabs keep their room: the bar never shifts)
			var k := Inputs.key_name("pocket_flip_prev" if side == 0 else "pocket_flip_next")
			var gt := UiKit.glyph(k)
			var t := "" if gt != null else (("< " + k) if side == 0 else (k + " >"))
			var tl := tab.get_meta("label") as Label
			if tl.text != t:
				tl.text = t
			var tg := tab.get_meta("glyph") as TextureRect
			if tg.texture != gt:
				tg.texture = gt
				tg.visible = gt != null
		if on and many and Time.get_ticks_msec() / 1000.0 - ctl.flipped_t < 0.3:
			card.modulate = Color(1.25, 1.2, 1.05)   # (just flipped: a flash)
		elif card.modulate != Color.WHITE:
			card.modulate = Color.WHITE


func _cd_frac(key: String, cd: float) -> float:
	## How much of a cooldown is left (0..1): its longest value seen since it started.
	if cd <= 0.0:
		_cd_max.erase(key)
		return 0.0
	var top := maxf(float(_cd_max.get(key, 0.0)), cd)
	_cd_max[key] = top
	return cd / top


func _sync_badges() -> void:
	## The class ability badge (its second ability on the small disc) and the gear badge.
	var list: Array = rat.cls["abilities"]
	if list.is_empty():
		_ability_badge.set_state(null, "", 0.0, 0.0, false, true, "None")
	else:
		var cd := float(rat.ability_cd[0])
		_ability_badge.set_state(_item_icon("ability_1"), Inputs.key_name("quick_ability_1"), _cd_frac("a1", cd), cd, false, false)
	if list.size() > 1:
		var cd2 := float(rat.ability_cd[1])
		_ability_badge.set_satellite(_item_icon("ability_2"), Inputs.key_name("quick_ability_2"), _cd_frac("a2", cd2), cd2)
	else:
		_ability_badge.set_satellite(null, "", 0.0, 0.0)
	var g := rat.gear
	if g == "":
		_gear_badge.set_state(null, Inputs.key_name("gear"), 0.0, 0.0, false, true, "No gear")
		return
	var cooling := rat.gear_cd > 0.0 and rat.shield_t <= 0.0 and g != "bubbles" and g != "glider"
	var lit := rat.shield_t > 0.0 or (g == "bubbles" and rat.bubbles_on) or (g == "glider" and rat.glider_open) \
		or (g == "gloves" and ctl.hand == "gloves")
	_gear_badge.set_state(_item_icon(g), Inputs.key_name("gear"), _cd_frac("gear", rat.gear_cd if cooling else 0.0),
		rat.gear_cd, lit, false, "", ("x%d" % rat.shrooms) if g == "shroombag" else "")


const HIT_TEAR_TIME := 0.6


static func hit_side(yaw: float, rel: Vector3) -> int:
	## Which screen edge a hit from `rel` (attacker minus you) comes from:
	## 0 ahead (top), 1 right, 2 behind (bottom), 3 left.
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var f := rel.dot(fwd)
	var s := rel.dot(right)
	if absf(s) > absf(f):
		return 1 if s > 0.0 else 3
	return 0 if f >= 0.0 else 2


func _build_tear() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.16, 0.12, 0.55))
	g.set_color(1, Color(0.62, 0.16, 0.12, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 8
	_tear = TextureRect.new()
	_tear.texture = tex
	_tear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tear.stretch_mode = TextureRect.STRETCH_SCALE
	_tear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear.visible = false
	_root.add_child(_tear)


func _on_hit_fx(kind: String, _pos: Vector3, data: Variant) -> void:
	## A hit with a source ("hit_from": [victim id, where it came from]) on
	## this rat: tear the edge of the screen on that side.
	if kind != "hit_from" or rat == null or not (data is Array) or (data as Array).size() < 2:
		return
	if int(data[0]) != rat.id or not (data[1] is Vector3):
		return
	var side := hit_side(ctl.yaw, Vector3(data[1]) - rat.position)
	var vp := _root.size
	var w := 90.0
	# the gradient runs left to right (dark at the edge): rotate it to face inward
	_tear.pivot_offset = Vector2.ZERO
	match side:
		3:
			_tear.rotation = 0.0
			_tear.position = Vector2(0, 0)
			_tear.size = Vector2(w, vp.y)
		1:
			_tear.rotation = PI
			_tear.position = Vector2(vp.x, vp.y)
			_tear.size = Vector2(w, vp.y)
		0:
			_tear.rotation = PI / 2.0
			_tear.position = Vector2(vp.x, 0)
			_tear.size = Vector2(w, vp.x)
		_:
			_tear.rotation = -PI / 2.0
			_tear.position = Vector2(0, vp.y)
			_tear.size = Vector2(w, vp.x)
	_tear.set_meta("side", side)
	_tear_t = HIT_TEAR_TIME
	_tear.visible = true
	_tear.modulate.a = 1.0


func _on_score_changed() -> void:
	## A team scored: its chip on the scoreboard pops and a "+N" stamp floats
	## off it and fades (calm: one pop, no flashing). A cheese raided out of its
	## vault: the chip ducks, and the stamp says "-1".
	for t in 2:
		var gain := m.scores[t] - _seen_scores[t]
		_seen_scores[t] = m.scores[t]
		if gain == 0 or t >= _score_labels.size() or not _score_labels[t].is_inside_tree():
			continue
		var l := _score_labels[t]
		l.pivot_offset = l.size * 0.5
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector2.ONE * (1.25 if gain > 0 else 0.8), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)
		var col: Color = UiKit.INK
		if not m.menagerie.on:
			col = UiKit.TEAM[t]
		var stamp := UiKit.heading("%+d" % gain, 22 if gain > 0 else 28, col if gain > 0 else UiKit.STICKER)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(stamp)
		var at := l.get_global_rect()
		stamp.position = Vector2(at.get_center().x - 14.0, at.end.y + 4.0)
		stamp.rotation = -0.12
		var st := stamp.create_tween()
		st.set_parallel(true)
		st.tween_property(stamp, "position:y", stamp.position.y + 26.0, 0.8).set_ease(Tween.EASE_OUT)
		st.tween_property(stamp, "modulate:a", 0.0, 0.8).set_delay(0.25)
		st.chain().tween_callback(stamp.queue_free)


func _ready_key() -> String:
	## How to vote Ready (the Menagerie): the use key, except on a controller
	## with gear worn, where X is the gear and the vote is in the pause menu.
	return "the menu" if Inputs.using_pad and rat.gear != "" else Inputs.key_name("interact")


func _tab_icon(b: Button, page: String) -> void:
	b.icon = Icons.tex(String(CAT_ICONS[page]))
	b.expand_icon = false
	if Icons.filter(b.icon) != CanvasItem.TEXTURE_FILTER_NEAREST:   # (a picture of a model: kept as small as the pixel icons beside it)
		b.add_theme_constant_override("icon_max_width", 22)
		b.texture_filter = Icons.filter(b.icon)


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
		return _qty(int(rat.mats.get(it, 0)))
	match it:
		"paint", "paintbrush": return "paint"   # (the chip beside it shows the colour)
		"chisel": return "carve"
		"pantograph": return "copy"
		"wrench", "pumpgun", "bonk": return ""
		"cheese": return "%d/%d" % [rat.carried, rat.capacity()]
		"scrap": return "%d" % rat.scrap
		"ability_1", "ability_2":
			var cd := float(rat.ability_cd[int(it.substr(8)) - 1])
			return "%.0fs" % ceilf(cd) if cd > 0.0 else "ready"
	if ClassDefs.GEAR.has(it):
		if rat.shield_t > 0.0:
			return "up %.0fs" % ceilf(rat.shield_t)
		if it == "bubbles":
			return "on" if rat.bubbles_on else "off"
		if it == "glider" and it == rat.gear:
			return "gliding" if rat.gliding else ("open" if rat.glider_open else "closed")
		if it != rat.gear:
			return "-"
		if it == "shroombag":
			return "x%d" % rat.shrooms
		return ("%.0fs" % ceilf(rat.gear_cd)) if rat.gear_cd > 0.0 else "ready"
	if it == "teleporter" and m.tele_next(rat) == "":
		return "out"
	return _qty(int(rat.gadgets.get(it, 0)))


func _qty(n: int) -> String:
	## A stack's count: a used-up stack keeps its place and reads 0.
	return "inf" if m.unlimited() else ("x%d" % n if n > 0 else "0")


func _fill_slot(slot: PanelContainer, key: String, it: String, on: bool) -> void:
	## (only what changed is touched: a style or texture set every frame makes
	## Godot redo the theme / layout work every frame)
	var k := slot.get_meta("key") as Label
	if k.text != key:
		k.text = key
	if String(slot.get_meta("item", "~")) != it:
		slot.set_meta("item", it)
		Icons.put(slot.get_meta("icon") as TextureRect, _item_icon(it))
	var cnt := slot.get_meta("count") as Label
	var role := String(slot.get_meta("role", ""))
	var c := _item_count(it) if it != "" or role == "" else String(ROLE_SHORT[role])   # (an empty slot keeps its job)
	if cnt.text != c:
		cnt.text = c
		cnt.modulate = Color(1, 1, 1, 0.6) if it == "" else Color.WHITE
		if role != "":
			cnt.add_theme_font_size_override("font_size", 12 if it == "" else 14)   # (an empty slot's job name fits)
	var style := "sel" if on else ("fav" if role == "favorites" else ("empty" if it == "" and role != "" else "plain"))
	if String(slot.get_meta("style", "")) != style:
		slot.set_meta("style", style)
		slot.add_theme_stylebox_override("panel", {"sel": _style_slot_sel, "fav": _style_slot_fav, "empty": _style_slot_empty, "plain": _style_slot}[style])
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


const BELT_EVERY := 0.1          # s between looks at the pockets when nothing they show has changed

var _belt_sig := 0
var _belt_t := 0.0


func _belt_now() -> int:
	## Everything that changes the pockets often, in one number. (What it leaves
	## out, a remapped key say, shows within BELT_EVERY.)
	return hash([rat.gadgets, rat.mats, ctl.picks, ctl.stars, ctl.sel, ctl.hand, ctl.selected_color, ctl.sandbox_pick, rat.gear, rat.class_id,
		rat.scrap, rat.shrooms, rat.carried, m.unlimited(), Inputs.using_pad, ctl.flipped_t, Time.get_ticks_msec() / 1000.0 - ctl.flipped_t < 0.3])


func _tick_belt(dt: float) -> void:
	## Each frame: the pockets only when something changed (going through all
	## you own was over half of the HUD's time), the badges always (cooldowns).
	_belt_t -= dt
	var sig := _belt_now()
	if sig != _belt_sig or _belt_t <= 0.0:
		_sync_belt()
		_belt_sig = sig
		_belt_t = BELT_EVERY
	else:
		_sync_badges()


func _sync_belt() -> void:
	## The pockets, the badges, the LB / RB caps (on a controller), the hand
	## label above the triggers' verbs.
	_sync_pockets()
	_sync_badges()
	for k in 2:
		_key_text(_bumpers[k], Inputs.pad_name("pocket_prev" if k == 0 else "pocket_next"))
		var vis := 1.0 if Inputs.using_pad else 0.0
		if _bumpers[k].modulate.a != vis:
			_bumpers[k].modulate.a = vis
	var hl := hand_text()
	if _hand_label.text != hl:
		_hand_label.text = hl
	var off := ctl.hand != ""   # (the gloves in hand: the gold goes on the hand label)
	if bool(_hand_box.get_meta("gold", not off)) != off:
		_hand_box.set_meta("gold", off)
		_hand_box.add_theme_stylebox_override("panel", _style_hand_gold if off else _style_hand)


func hand_text() -> String:
	## The hand label: what's in hand (or the empty pocket's name).
	var it := ctl.current()
	if it == "" and ctl.sel == PlayerController.FAV:
		return "NO FAVORITES - STAR SOME (%s)" % Inputs.key_name("inventory")
	if it == "":
		return "EMPTY %s POCKET - DIG" % String(ROLE_SHORT[PlayerController.POCKETS[ctl.sel]]).to_upper()
	var list := ctl.pocket_items(ctl.sel)
	var at := list.find(it)
	if ctl.hand == "" and list.size() > 1 and at >= 0:
		return "%d/%d  %s IN HAND" % [at + 1, list.size(), ctl.item_name(it).to_upper()]   # (how far Q / E goes; first, so a long name trims, not this)
	return "%s IN HAND" % ctl.item_name(it).to_upper()


func _on_tool_config() -> void:
	## C: the open tool's settings - the blueprint's turns for the
	## pantograph, otherwise the paint colours.
	if m.bot_holds.has("local"):
		return   # (still loading)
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
	v.add_child(UiKit.label("%dx%dx%d, needs %s" % [bp.size.x, bp.size.y, bp.size.z, bp.cost_text()], 18, UiKit.AMBER))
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
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (the slot itself takes clicks and drops)
	slot.set_meta("icon", ic)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var count := UiKit.heading("", 14, UiKit.INK)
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
	var k := UiKit.heading(key, 13, UiKit.AMBER)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(k)
	box.add_child(head)
	slot.set_meta("head", head)
	slot.set_meta("key", k)
	return slot




const TARGET_MAX := 84            # the context strip's first part, in characters (a longer line ends in "...")
const NOTE_W := 250.0            # the sticky note, top right: a fixed width (it only grows down)
const CARD_W := 250.0            # the context card, bottom right: always this size...
const CARD_H := 94.0             # ...whatever it says
const ABILITY_W := 140.0         # the abilities column: a fixed width, so a cooldown appearing never moves the bar


static func _fixed(l: Label, width: float) -> Label:
	## A label that always takes the same width: its text can change (a
	## cooldown, a count) without shifting anything else in the bottom bar.
	l.custom_minimum_size = Vector2(width, 0)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _build_crosshair() -> void:
	## The middle of the screen: only a crisp white crosshair (with a dark
	## edge, so it shows against sky and snow alike). No stamina, no words -
	## those sit in the context strip above the pockets. The Squeak Ping /
	## emote wheel opens here while its key is held.
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_crosshair)
	for pass_i in 2:
		for size: Vector2 in [Vector2(16, 2), Vector2(2, 16)]:
			var r := ColorRect.new()
			var grow := 2.0 if pass_i == 0 else 0.0
			r.color = Color(0.05, 0.03, 0.02, 0.55) if pass_i == 0 else Color(1, 1, 1, 0.95)
			r.size = size + Vector2(grow, grow)
			r.position = -r.size * 0.5
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_crosshair.add_child(r)
	comms_wheel = CommsWheel.new()   # the Squeak Ping / emote wheel, while its key is held
	_crosshair.add_child(comms_wheel)


var _note_tween: Tween


func _say_note(text: String) -> void:
	## A short note under the crosshair that fades (the hand's own messages).
	if m.remote != null and _dialog != null and _dialog_notice != null:
		_say(text, false)   # (online the server's "no" comes a moment after the click: say it where the click was)
		_dialog_notice.add_theme_color_override("font_color", UiKit.INK)   # (it may be good news as well)
	_note.text = text
	_note.modulate.a = 1.0
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()   # (or the last note's fade would take this one with it)
	_note_tween = _note.create_tween()
	_note_tween.tween_interval(1.8)
	_note_tween.tween_property(_note, "modulate:a", 0.0, 0.6)


func _may_use(cell: Vector3i, packing := false) -> bool:
	## Whether the siege machine in `cell` is ours to pilot (or to pack up).
	var mc: SiegeSystem.Machine = m.siege.machines.get(cell)
	if mc == null:
		return not packing
	return mc.team == rat.team and not mc.bolted and not mc.neutral and not (m.replica and m.mapg.active()) if packing else (mc.team == rat.team or mc.neutral or m.lobby)


func action_pill() -> Array:
	## Zone B's pill: [key, words, refused] for what the context button does
	## at the crosshair right now, or [] for nothing to say.
	if rat.in_barrel >= 0 or rat.operating != -1 or _dialog != null:
		return []
	if not ctl.aim.is_empty() and ctl.barrel_target(ctl.aim) != null:
		return [Inputs.key_name("interact"), "Hop in barrel!" if not JitHints.retired(JitHints.BARREL) else "Barrel", false]
	if not ctl.aim.is_empty() and Blocks.is_machine(int(ctl.aim["id"])) and ctl.aimed_machine():
		return [Inputs.key_name("interact"), "Pilot", false] if _may_use(ctl.aim["cell"]) else []
	if ctl.bell_ahead():
		var rest := m.bell_cd[rat.team] if rat.team >= 0 and rat.team < 2 else 0.0
		if rest > 0.0 and not m.intruders(rat.team).is_empty():
			return [Inputs.key_name("dig"), "Bell resting (%d s)" % ceili(rest), false]
		return [Inputs.key_name("dig"), "Ring the bell", false]
	var mt := ctl.map_ahead()
	if not mt.is_empty():
		return [Inputs.key_name("dig"), String(mt["text"]), not bool(mt["ok"])]
	var hint := ctl.place_hint()
	if hint == "":
		return []
	var key := Inputs.key_name("place")
	if hint.begins_with(key + "  "):
		return [key, hint.substr(key.length() + 2), false]
	return ["", hint, true]


func _sync_center(dt: float) -> void:
	## The stamina arc, the action pill, the verb hint, the glide hint.
	_stamina.update(rat.stamina, rat.max_stamina(), rat.shroom_t > 0.0, dt)
	if rat.winded_tries != _winded_seen:   # out of puff: the bar shakes and the rat huffs
		var now := Time.get_ticks_msec()
		if _winded_seen >= 0 and rat.winded_tries > _winded_seen and now - _winded_at > 350:   # (mashing: one huff, not a rattle)
			_winded_at = now
			_stamina.nudge()
			Sfx.play("stamina_empty", -10.0)
		_winded_seen = rat.winded_tries
	var pill := action_pill()
	if not pill.is_empty():
		_key_text(_pill_key, String(pill[0]))
		_pill_key.visible = String(pill[0]) != ""
		if _pill_text.text != String(pill[1]):
			_pill_text.text = String(pill[1])
		var pc := UiKit.STICKER if bool(pill[2]) else UiKit.INK
		if _pill_text.get_theme_color("font_color") != pc:
			_pill_text.add_theme_color_override("font_color", pc)
	# a special tool just taken up: its two verbs for VERB_HINT_TIME, then a fade
	var it := ctl.current() if ctl.hand == "" else ctl.hand
	if it != _verb_for:
		_verb_for = it
		_verb_t = Config.VERB_HINT_TIME if it in VERB_TOOLS else 0.0
	_verb_t = maxf(0.0, _verb_t - dt)
	var verbs := ctl.trigger_verbs()
	for k in 2:
		_key_text(_verb_caps[k], Inputs.key_name("dig" if k == 0 else "place"))
		if _verb_labels[k].text != String(verbs[k]):
			_verb_labels[k].text = String(verbs[k])
	_verb_hint.modulate.a = clampf(_verb_t / 0.3, 0.0, 1.0)
	_verb_hint.visible = _verb_hint.modulate.a > 0.01
	# (one line for the trigger: a special tool's verbs, while they show, else the pill)
	_pill.visible = not pill.is_empty() and not _verb_hint.visible and (ctl.comms == null or ctl.comms.wheel == "")   # (not over the comms wheel)
	# the context card: what you aim at, then what the trigger does there
	var said := _pill.visible or _verb_hint.visible
	var card_on := _dialog == null and (_target.text != "" or said)
	if _strip.visible != card_on:
		_strip.visible = card_on
	# JIT: falling with the Paper Airplane folded
	if rat.gliding and bool(Config.get_value("quick_tips")):
		jit.used(JitHints.GLIDE)   # (before want(), which drops the hint the moment the wings open)
	var glide := jit.want(JitHints.GLIDE, rat.gear == "glider" and not rat.glider_open and not rat.on_floor \
		and rat.vel.y < -4.0 and rat.held_by < 0 and rat.in_barrel < 0 and not rat.flying, dt)
	glide = glide and bool(Config.get_value("quick_tips")) and _dialog == null   # (Settings > Quick tips off: no hint notes; none over a menu)
	_glide_hint.visible = glide
	if glide:
		_glide_hint.text = "[%s]  Open the Paper Airplane to glide" % Inputs.key_name("gear")


# ---------------------------------------------------------------- per frame

func _fit_bottom() -> void:
	## The centre column (stamina, pockets, the hand's name) keeps its shape:
	## on a screen too narrow for it, it is shrunk evenly (never cut off at
	## the sides, never rearranged); with room to spare it is drawn at full
	## size, centred. Nothing in it changes size, so it never moves. The notes
	## and hints float over fixed spots and push nothing. The whole bottom HUD
	## hides while a menu is open, so it never peeks out from behind the
	## Workshop, Manage Pockets or the pause menu.
	if _bottom == null:
		return
	var calm := _dialog == null
	_bottom.visible = calm
	for p in _side_panels:
		if p != _strip:   # (the context card shows when it has something to say: _sync_center)
			p.visible = calm
	var vp := _root.size
	var need := _bottom.get_combined_minimum_size()
	_place_side_panels(vp, need)
	# the centre column fits between the corner panels (or, on a window too
	# narrow for that, the whole width, with the corner panels above it)
	var avail := maxf(vp.x - (12.0 if _sides_lifted else 2.0 * side_clearance()), 100.0)
	var s := minf(1.0, avail / maxf(need.x, 1.0))
	_bottom.scale = Vector2(s, s)
	_bottom.size = need
	_bottom.position = Vector2((vp.x - need.x * s) * 0.5, vp.y - 8.0 - need.y * s)
	# the hand's notes and the glide hint: centred just over the stamina bar
	# (and over the Setup Phase banner while it is up, never on top of it)
	var over := _bottom.position.y - 6.0
	if _setup_banner_box != null and _setup_banner_box.visible:
		over = minf(over, _setup_banner_box.get_global_rect().position.y - 6.0)
	_note.visible = calm
	if _note.modulate.a > 0.01:
		_note.reset_size()
		_note.position = Vector2((vp.x - _note.size.x) * 0.5, over - _note.size.y)
		over = _note.position.y - 6.0
	if _glide_hint.visible:
		_glide_hint.reset_size()
		_glide_hint.position = Vector2((vp.x - _glide_hint.size.x) * 0.5, over - _glide_hint.size.y)
	# a JIT prompt: a sticky note on top of the context card's spot
	if _jit_box != null and _jit_box.visible:
		_jit_box.reset_size()
		var card := _strip.get_global_rect()
		_jit_box.position = Vector2(card.end.x - _jit_box.size.x, card.position.y - _jit_box.size.y - 8.0)
	if _gear_callout != null and _gear_callout.visible:
		_gear_callout.reset_size()
		var g := _gear_badge.get_global_rect()
		var right := minf(vp.x, _hotbar.get_global_rect().position.x - 6.0)   # (clear of the pockets' tabs)
		_gear_callout.global_position = Vector2(clampf(g.get_center().x - _gear_callout.size.x * 0.5, 6.0, maxf(6.0, right - _gear_callout.size.x)),
			g.position.y - _gear_callout.size.y - 4.0)


func side_clearance() -> float:
	## How far in from each side edge the centre column must stay to clear the
	## corner panels: the wider of the bottom-left group and the context card.
	## Both have fixed widths, so this never changes during a match.
	var left := (_left_box.offset_left + _left_box.get_combined_minimum_size().x) if _left_box != null else 0.0
	return maxf(left, 14.0 + CARD_W) + 8.0


func _place_side_panels(vp: Vector2, need: Vector2) -> void:
	## The corner panels' places depend on the window alone, never on what
	## they show: beside the centre column, or (a window too narrow for the
	## pockets between them even shrunk a little) just above it. Worked out
	## again only when the window changes size, so nothing jumps mid-match.
	if vp == _sides_for or need.x <= 0.0:
		return
	_sides_for = vp
	_sides_lifted = vp.x - 2.0 * side_clearance() < need.x * MIN_BOTTOM_SCALE
	var s := minf(1.0, maxf(vp.x - 12.0, 100.0) / need.x)
	var want := -12.0 - (need.y * s + 8.0 if _sides_lifted else 0.0)
	for p in _side_panels:
		var h := p.get_combined_minimum_size().y if p != _strip else CARD_H
		p.offset_bottom = want
		p.offset_top = want - h


func setup_text() -> String:
	## The Setup Phase banner.
	var t := ceili(m.setup_phase.left)
	var clock := "%d:%02d" % [t / 60, t % 60]
	var scouts := "Scouts can cross now!" if m.setup_phase.scouts_cross() \
		else "Scouts cross in %d s" % ceili(m.setup_scout_at() - m.setup_phase.elapsed())
	return "SETUP  %s  -  build on your side  -  %s" % [clock, scouts]


func lobby_rulez_text() -> String:
	## The lobby banner's second line: what everyone waiting is about to play.
	var names := {"race": "Cheese Race", "scrap": "Scrap Race", CaptureSystem.MODE: "Capture the Cheese", "menagerie": "Menagerie"}
	var text := m.next_rulez_text()
	return "%s  -  %s" % [names[m.next_mode], text] if names.has(m.next_mode) else text


func open_rulez() -> void:
	## (the game's owner) The Rulez screen over the game. In the lobby what it
	## hands back becomes the next match's rules; in a match the rules change
	## as it runs, for everyone at once, and the ones that only count at a
	## match's start wait for the next one (AdminTools.set_rulez decides).
	if not AdminTools.can_set_rulez(m, rat) or (m.lobby and not m.replica and m.lobby_left >= 0.0):
		return
	close_dialog(false)
	var panel := RulezPanel.new()
	panel.rulez = Rulez.clean(m.next_rulez)
	panel.live = not m.lobby
	panel.mode = (m.next_mode if m.next_mode != "" else "race") if m.lobby else ("menagerie" if m.menagerie.on else String(m.settings.get("mode", "race")))
	panel.closed.connect(func(r: Dictionary) -> void:
		_dialog = null   # (it frees itself)
		close_dialog()
		var over := Rulez.overrides(r)
		if over == m.next_rulez:
			return   # (nothing changed)
		var answer := AdminTools.request(m, rat, "rulez", -1, JSON.stringify(over))
		if answer != "":
			_push_toast(answer, UiKit.INK))
	_root.add_child(panel)
	_dialog = panel
	_dialog_kind = "rulez"
	ctl.ui_open = true
	ctl.cancel_holds()
	_capture(false)


func lobby_text() -> String:
	var here := "%d %s here" % [m.rats.size(), "rat" if m.rats.size() == 1 else "rats"]
	if m.infinite_next:
		here += "  -  CHEAT: infinite resources"
	if m.lobby_left >= 0.0:
		return "PLAYGROUND  -  %s  -  the match starts in %d s" % [here, ceili(m.lobby_left)]
	if not m.replica:
		return "PLAYGROUND  -  %s  -  press %s to start the match" % [here, Inputs.key_name("start_match")]
	return "PLAYGROUND  -  %s  -  waiting for the host to start the match" % here


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	if _back_down and not _back_used:
		_back_t += delta
		if _back_t >= BACK_HOLD:
			_back_used = true
			toggle_gizmo_paths()
	roll_scores(delta)
	_process_body(delta)
	Prof.lap("v.hud", pt)


func roll_scores(delta: float) -> void:
	## The scoreboard's numbers count up to a new score like an odometer, at a
	## steady pace set when the score changes: a big Scrap Race bank takes the
	## same ROLL_TIME as a single cheese.
	for t in 2:
		var goal := float(m.shown_points(t))
		if goal != _roll_to[t]:
			_roll_to[t] = goal
			_roll_rate[t] = maxf(absf(goal - _rolled[t]) / ROLL_TIME, 1.0)
		_rolled[t] = move_toward(_rolled[t], goal, _roll_rate[t] * delta)


func shown_score(t: int) -> int:
	## The number the scoreboard shows for team t right now (rolling toward m.shown_points(t)).
	return roundi(_rolled[t])


func _process_body(_delta: float) -> void:
	if rat == null:
		return
	_web_capture()
	if _dialog_kind == "class" and _dialog != null and _class_shown != "" and rat.class_id != _class_shown:
		# (online the switch comes a moment after the click)
		var said := _dialog_notice.text if _dialog_notice != null else ""
		open_dialog("class")
		_say(said, false)
	if _closing_hold and _dialog == null and not _closing_held():
		_closing_hold = false
		ctl.ui_open = false
	# (the banners, the countdown and the hit tear step aside for a menu, as the rest of the HUD does)
	var calm := _dialog == null
	if _lobby_banner != null:
		_lobby_box.visible = calm
		_lobby_banner.text = lobby_text()
		var rz := lobby_rulez_text()
		if _lobby_rulez.text != rz:
			_lobby_rulez.text = rz
	if _setup_banner != null:
		_setup_banner_box.visible = m.setup_phase.active and calm
		_setup_banner.text = setup_text()
		var secs := ceili(m.setup_phase.left)
		_countdown.visible = m.setup_phase.active and calm and secs <= CENTRE_COUNTDOWN and secs > 0   # (the centre stays clear until 3, 2, 1)
		_countdown.text = str(secs)
	visible = not hud_hidden or _dialog != null   # (a menu still shows over a hidden HUD)
	_sync_spectate()
	_fit_bottom()
	comms_wheel.sync(ctl.comms if _dialog == null else null)
	if m.menagerie.on:
		# knocked out: the seconds ride in the spectator tag; protected: a small
		# shield by the ID card (nothing in the middle of the screen)
		_mm_down_t = maxf(0.0, float(m.menagerie.downed[rat.id])) if m.menagerie.downed.has(rat.id) else -1.0   # (the server's own count, also for a player who just joined)
		if _shield_icon != null:
			_shield_icon.visible = rat.mm_grace > 0.0 and _mm_down_t < 0.0
	_sync_ribbon()
	_sync_notes()
	var mt := ""
	var mt2 := ""
	if m.menagerie.on:
		# left: the clock; right: the goal, and any cheese on its way out
		# (the vault and the machines are already on the score strip)
		var mm2 := m.menagerie
		mt = "%s %d   %d:%02d" % ["NIGHT" if mm2.night else "DAY", mm2.day, int(mm2.phase_t) / 60, int(mm2.phase_t) % 60]
		var gone := mm2.in_transit()
		mt2 = ("%d cheese being carried off!" % gone) if gone > 0 else ("Endless" if mm2.days_goal <= 0 else "Survive %d nights" % mm2.days_goal)
		if not mm2.night and not m.setup_phase.active:
			var need := 0
			var have := 0
			for r2 in m.rats:
				if not r2.is_bot:
					need += 1
					if mm2.ready_votes.has(r2.id):
						have += 1
			mt2 = "Ready %d/%d (%s)  -  %s" % [have, need, _ready_key(), mt2]
		elif mm2.theme != "" and gone == 0:
			mt2 = String(MenagerieSystem.THEMES[mm2.theme][0])   # (cheese being carried off comes first)
	elif m.scrap_race:
		mt = "Your scrap value x%.2f" % m.multiplier(rat.team)
		mt2 = "Theirs x%.2f" % m.multiplier(1 - rat.team)
	else:
		mt = "Scrap value x%.2f" % m.multiplier()
	if mt2 == "":
		mt2 = mt
	# (assigned only when the words change: a Label re-lays itself out on every set)
	if _mult.text != mt:
		_mult.text = mt
	if _mult2.text != mt2:
		_mult2.text = mt2
	_sync_center(get_process_delta_time())
	if _tear != null and _tear_t > 0.0:
		_tear_t = maxf(0.0, _tear_t - get_process_delta_time())
		_tear.modulate.a = _tear_t / HIT_TEAR_TIME   # (a smooth fade, no flash)
		_tear.visible = _tear_t > 0.0 and _dialog == null
	_tick_belt(get_process_delta_time())
	var cls_name := String(rat.cls["name"])
	if _status.text != cls_name and _status.text != "" and _dialog == null:
		_say_note("You are now a %s." % cls_name)   # (a pick made away from base just took over)
	_next_icon.visible = rat.next_class != ""
	if _next_icon.visible:
		_next_icon.texture = Icons.class_tex(rat.next_class)
	if _status.text != cls_name:
		_status.text = cls_name
		_status.add_theme_font_size_override("font_size", 19 if cls_name.length() <= 7 else (16 if cls_name.length() <= 10 else 13))   # (Chisel Maestro fits too)
	_class_icon.texture = Icons.class_tex(rat.class_id)
	if m.menagerie.on:
		# (the pips under it already count the knocks: a clamp takes the line, short enough for the card)
		_team_label.text = ("Clamped x%d!" % rat.mites) if rat.mites > 0 else "Knocks %d/%d" % [rat.mm_hits, Config.MM_HITS_HOME]
	elif m.capture.on and rat.haul > 0.0:
		_team_label.text = "Knocks %d/%d" % [rat.mm_hits, Config.CTC_KNOCKS_DROP]   # (carrying a wheel: enemy Impulse Grenades)
	elif rat.evict_hits > 0:
		_team_label.text = "Knocks %d/%d" % [rat.evict_hits, Config.EVICT_BONKS]   # (bonked inside their base: the last one sends you home)
	else:
		_team_label.text = Match.TEAM_NAMES[rat.team] + " Team"
	if _knock_row != null:
		var knocks := knock_marks()
		_knock_row.modulate.a = 1.0 if m.menagerie.on or knocks > 0 else 0.0
		for i in _knock_row.get_child_count():
			var pip := _knock_row.get_child(i) as Control
			pip.modulate = UiKit.STICKER.lightened(0.1) if i < knocks else Color(1, 1, 1, 0.9)
	_match_cues()
	_scrap_label.text = "inf" if m.unlimited() else "%d" % rat.scrap   # (Free Build, the playground, the cheat code)
	var more := ""
	if m.menagerie.on and int(m.team_bank[0].get("scrap", 0)) > 0:
		more = "+%d" % int(m.team_bank[0]["scrap"])   # (the colony pool)
	if m.scrap_race and rat.scrap_held > 0:
		more = "+%d" % rat.scrap_held   # (not banked yet)
	if _scrap_extra.text != more:
		_scrap_extra.text = more
	_sync_cheese()
	_sync_jit(get_process_delta_time())
	var tt := ""
	if ctl.tool_text != "" and _dialog == null:
		tt = ctl.tool_text
	elif not ctl.aim.is_empty() and _dialog == null:
		var id := int(ctl.aim["id"])
		var hits := m.hits_for(rat, ctl.aim["cell"], id)
		var extra := ""
		if id == Blocks.TNT:
			extra = "  -  hit to light the fuse"
		elif ctl.barrel_target(ctl.aim) != null:
			extra = "  -  a teammate is aiming it"   # (the pill says Hop in barrel!)
		elif Blocks.is_machine(id):
			extra = "  -  dig it to pack it up" if _may_use(ctl.aim["cell"], true) else ""   # (the pill says Pilot)
		elif Blocks.is_sentry(id) and m.menagerie.on:
			extra = sentry_text(ctl.aim["cell"])
		elif m.replica and Blocks.tapeable(id) and not Blocks.is_teleporter(id) and not m.gizmo_team.has(ctl.aim["cell"]):
			extra = ""   # (a joined player's game isn't told whose it is, so not how many hits it takes)
		elif Blocks.is_gate(id) and Blocks.gate_team(id) == rat.team:
			extra = "  -  dig it to take it back"
		elif Blocks.is_gate(id) or Blocks.is_stash(id) or (Blocks.is_team_block(id) and Blocks.solid_for(id, 1 - rat.team)):
			extra = "  -  paws can't break it"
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
				extra = "  -  %d / %d hits" % [0, m.hits_for(rat, ctl.aim["cell"], Blocks.CHEESE)] if not m.free_mode else ""
		tt = shown + extra
	if rat.in_barrel >= 0:
		tt = "In the cannon's barrel - waiting to be fired  (%s / %s climbs out)" % [Inputs.key_name("interact"), Inputs.key_name("jump")]
	elif rat.operating != -1 and ctl.machine() != null and ctl.machine().passenger != -1:
		var rider := m.rat_by_id(ctl.machine().passenger)
		tt = "%s is in the barrel - aim and fire to launch them!" % (rider.display_name if rider != null else "A teammate")
	if rat.held_by >= 0:
		tt = "You're being carried!  Press %s 3 times fast to break free" % Inputs.key_name("jump")
	elif rat.hands_full():
		var what := "a teammate" if rat.holding >= 0 else {"tnt": "a lit stick of TNT!", "mob": "a machine - throw it at the others!"}.get(rat.held_obj, "a ticking Wind-up!") as String
		tt = ("Throw power %d%%  -  let go of %s to throw" % [int(rat.grab_charge * 100.0), Inputs.key_name("place")]) if rat.grab_charge >= 0.0 \
			else "Carrying %s  -  hold %s to charge a throw" % [what, Inputs.key_name("place")]
	if rat.raid_t > 0.0 and not m.vault_contested(1 - rat.team):
		tt = "Raiding the vault...  %d%%" % int(100.0 * rat.raid_t / Config.RAID_TIME)
	elif not m.free_mode and m.in_base(rat, 1 - rat.team) and m.cheese_in_vault(1 - rat.team) > 0 and rat.carried < rat.capacity():
		tt = LOCKED_LINE if rat.raid_t <= 0.0 else LOCKED_LINE + "  (%d%% done)" % int(100.0 * rat.raid_t / Config.RAID_TIME)
	# nothing aimed at: "Next: ..." - the next useful thing in this mode (Quick Tips)
	var goal := tt == "" and bool(Config.get_value("quick_tips"))
	if goal:
		tt = GoalHint.line(m, rat)
	_target.modulate.a = 0.72 if goal else 1.0
	if tt.length() > TARGET_MAX:
		tt = tt.substr(0, TARGET_MAX - 3).strip_edges() + "..."
	if _target.text != tt:
		_target.text = tt
	_crosshair.visible = _dialog == null
	_update_markers()
	for ol in _owned_labels:
		var it: Dictionary = ol.get_meta("item")
		var have := 0 if m.unlimited() else _owned(it)
		match String(it["kind"]):
			"gear": ol.text = "worn" if have > 0 else ""
			"upgrade": ol.text = ("bought" if ClassDefs.tiers_of(String(it["id"])) == 1 else "tier %d/%d" % [have, ClassDefs.tiers_of(String(it["id"]))]) if have > 0 else ""
			_: ol.text = "have %d" % have if have > 0 else ""
	var bank: Dictionary = m.team_bank[rat.team]
	for key: String in _stash_labels:
		var have := rat.scrap if key == "scrap" else int(rat.mats.get(key, 0))
		(_stash_labels[key] as Label).text = "%s        You: %d        Stash: %d" % [key.capitalize(), have, int(bank.get(key, 0))]
	for id: String in _price_labels:
		var q := m.buy_quote(rat, id)
		var short := q.why != "" and not _maxed(id) and not Sandbox.is_entry(id)
		var pc := UiKit.STICKER if short and q.why.begins_with("Need") else UiKit.AMBER
		var tint := Color(0.6, 0.6, 0.6, 0.7) if short else Color.WHITE
		for pl: Label in _price_labels[id]:
			pl.text = _price_text(id)
			if pl.get_theme_color("font_color") != pc:
				pl.add_theme_color_override("font_color", pc)
			var pic := pl.get_meta("icon", null) as Control
			if pic != null and pic.modulate != tint:
				pic.modulate = tint
	if _buy_button != null and is_instance_valid(_buy_button):
		_buy_button.text = _buy_text(_buy_id)
		if _shop_detail != null and is_instance_valid(_shop_detail):
			_shop_detail.text = shop_detail(_buy_id)
	if _dialog_scrap != null:
		# what you can spend: in the Menagerie the colony pool tops up your pocket
		var spend := m.menagerie.available(rat)
		_dialog_scrap.text = ("%d SCRAP (%d colony)" % [spend, spend - rat.scrap] if spend != rat.scrap else "%d SCRAP" % rat.scrap) \
			+ "  x%.2f" % m.multiplier(rat.team)
		if m.scrap_race and rat.scrap_held > 0:
			_dialog_scrap.text += "   (%d unbanked)" % rat.scrap_held


func ribbon_text() -> Array:
	## Zone A: [left chip, middle, right chip, small line under the middle].
	if m.free_mode:
		var bits: Array[String] = ["colour: %s" % Blocks.PALETTE_NAMES[ctl.selected_color]]
		bits.append("copy %dx%dx%d" % [ctl.blueprint.size.x, ctl.blueprint.size.y, ctl.blueprint.size.z] if ctl.blueprint != null else "no copy yet")
		if bool(rat.cls.get("fly", false)):
			bits.append("flying (%s)" % Inputs.key_name("fly") if rat.flying else "%s: fly" % Inputs.key_name("fly"))
		return ["", "FREE BUILD", "", "  -  ".join(bits)]
	if m.menagerie.on:
		var mm := m.menagerie
		var sub := ""
		var gone := mm.in_transit()
		if gone > 0:
			sub = "%d cheese being carried off!" % gone
		elif not mm.night and not m.setup_phase.active:
			var need := 0
			var have := 0
			for r2 in m.rats:
				if not r2.is_bot:
					need += 1
					if mm.ready_votes.has(r2.id):
						have += 1
			sub = "Ready %d/%d (%s)" % [have, need, _ready_key()]
		elif mm.night:
			var more := mm.news.coming()
			sub = "%d more to come" % more if more > 0 else "No more to come"
			if mm.theme != "":
				sub = "%s: %s" % [MenagerieSystem.THEMES[mm.theme][0], sub]
		return ["VAULT %d" % shown_score(0), clock_text(), "%d machine%s" % [mm.autos.size(), "" if mm.autos.size() == 1 else "s"] if mm.night else tonight_text(), sub]
	var names: Array = [String(Match.TEAM_NAMES[0]).to_upper(), String(Match.TEAM_NAMES[1]).to_upper()]
	var close := m.beats.needs_text()   # (a last trip: BLUE NEEDS 2)
	if m.scrap_race:
		var bank := mini(rat.scrap_held, rat.scrap) if not m.unlimited() else rat.scrap_held
		var sub2 := ("bank now: +%d" % bank) if bank > 0 else "mine scrap, bring it home"
		return ["%s  %d" % [names[0], shown_score(0)], close if close != "" else "FIRST TO %d SCRAP" % m.goal, "%s  %d" % [names[1], shown_score(1)],
			"%s  -  value x%.2f" % [sub2, m.multiplier(rat.team)]]
	if m.capture.on:
		return ["%s  %d" % [names[0], shown_score(0)], close if close != "" else "FIRST TO %d" % m.goal, "%s  %d" % [names[1], shown_score(1)], capture_line()]
	return ["%s  %d" % [names[0], shown_score(0)], close if close != "" else "FIRST TO %d" % m.goal, "%s  %d" % [names[1], shown_score(1)], ""]


func tonight_text() -> String:
	## By day, the machines box: how big a raid the nests still standing send.
	var n := m.menagerie.news.tonight()
	return "Tonight: %d machines" % n if n > 0 else "Tonight: no machines"


func capture_line() -> String:
	## Capture the Cheese, under the scoreboard: where both wheels are, from
	## your team's side ("Our wheel: home  -  Their wheel: x2 PAWS").
	var cap := m.capture
	var bits: Array[String] = []
	for t in [rat.team, 1 - rat.team]:
		var w: CaptureSystem.Wheel = cap.wheels[t]
		var who := "Our wheel" if t == rat.team else "Their wheel"
		var where := "home"
		if w.state == CaptureSystem.CARRIED:
			where = "taken!" if t == rat.team else ("you have it" if w.carrier == rat.id else "ours, x%d PAWS" % w.paws)
		elif w.state == CaptureSystem.LOOSE:
			where = "dropped (%ds)" % ceili(Config.CTC_RETURN_TIME - w.loose_t)
		bits.append("%s: %s" % [who, where])
	var line := "  -  ".join(bits)
	if cap.spotlight:
		line += "  -  STALEMATE"
	return line


func objective_text() -> String:
	## The ribbon in one line (for tests and the odd text-only place).
	var r := ribbon_text()
	var parts: Array[String] = []
	for i in [0, 1, 2, 3]:
		if String(r[i]) != "":
			parts.append(String(r[i]))
	return "  |  ".join(parts)


func _you_tag(plate: PanelContainer) -> Control:
	## A small yellow YOU tab hanging under a team's score chip: which side is
	## yours. (The plate lays its children over its whole face, so the tab hangs
	## off a holder that fills it, not off the label, whose text is clipped.)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(holder)
	var tab := PanelContainer.new()
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 8, 1))
	var you := UiKit.heading("YOU", 13, UiKit.INK)
	you.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.add_child(you)
	holder.add_child(tab)
	tab.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tab.grow_vertical = Control.GROW_DIRECTION_END
	tab.offset_top = 4.0   # (just under the chip, clear of its lettering)
	tab.offset_bottom = 4.0
	tab.visible = false
	return tab


func _sync_ribbon() -> void:
	if _ribbon == null:
		return
	for t in _you_tags.size():
		var mine := rat != null and rat.team == t
		if _you_tags[t].visible != mine:
			_you_tags[t].visible = mine
	_ribbon.visible = _dialog == null   # (a menu covers the middle of the screen; the ribbon would sit on its tabs)
	var r := ribbon_text()
	_ribbon_now = r   # (_sync_notes, right after, reads the same words: built once a frame)
	if _score_labels[0].text != String(r[0]):
		_score_labels[0].text = String(r[0])
	if _objective.text != String(r[1]):
		_objective.text = String(r[1])
	if _score_labels[1].text != String(r[2]):
		_score_labels[1].text = String(r[2])
	_sync_last_trip()
	_sync_vault_low()
	_sync_moon_tab()


func _sync_last_trip() -> void:
	## The middle of the scoreboard turns sticky-note yellow, with one pop, when
	## a team is one trip from winning (and back if they are raided out of it).
	var close := m.match_point()
	if close == _was_last or _mid_plate == null or m.menagerie.on:
		return
	_was_last = close
	var sb := UiKit.paper("chip_sticky" if close else "chip_cream", 18, 6).duplicate() as StyleBox
	sb.content_margin_top = 12
	_mid_plate.add_theme_stylebox_override("panel", sb)
	if close and _objective.is_inside_tree():
		_objective.pivot_offset = _objective.size * 0.5
		var tw := _objective.create_tween()
		tw.tween_property(_objective, "scale", Vector2.ONE * 1.2, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_objective, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)


func _sync_vault_low() -> void:
	## (Menagerie) Nearly empty: the vault's count turns red, with one pop.
	var low := m.menagerie.news.vault_low()
	if low == _was_low:
		return
	_was_low = low
	var l := _score_labels[0]
	l.add_theme_color_override("font_color", UiKit.STICKER.darkened(0.25) if low else UiKit.INK)
	if low and l.is_inside_tree():
		l.pivot_offset = l.size * 0.5
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector2.ONE * 1.2, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)


func _make_moon_tab(plate: PanelContainer) -> PanelContainer:
	## A paper tab hanging under the scoreboard's middle: a Moon Cheese and the
	## time until the next one falls, so you can be there with a spring.
	var holder := Control.new()   # (as _you_tag: it hangs off a holder that fills the plate)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(holder)
	var tab := PanelContainer.new()
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 8, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(row)
	var pic := TextureRect.new()
	pic.texture = MatchView.moon_icon(true)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(18, 18)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	_moon_label = _fixed(UiKit.heading("", 14, UiKit.INK), 50)
	_moon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_moon_label)
	holder.add_child(tab)
	tab.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tab.grow_vertical = Control.GROW_DIRECTION_END
	tab.offset_top = 4.0
	tab.offset_bottom = 4.0
	tab.visible = false
	return tab


static func moon_clock(left: float) -> String:
	## "0:25", then "FALLS!" for the last MOON_WARN seconds, while its rings show.
	return "FALLS!" if left <= Config.MOON_WARN else "%d:%02d" % [ceili(left) / 60, ceili(left) % 60]


func _sync_moon_tab() -> void:
	if _moon_tab == null:
		return
	var left := m.moon.falls_in() if not m.setup_phase.active else -1.0
	var show := left >= 0.0
	if _moon_tab.visible != show:
		_moon_tab.visible = show
	if not show:
		return
	var text := moon_clock(left)
	if _moon_label.text != text:
		_moon_label.text = text
	var soon := m.moon.soon()
	if soon != _moon_soon:   # (time to set off: the tab turns yellow)
		_moon_soon = soon
		_moon_tab.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky" if soon else "chip_cream", 8, 1))


func starter_wanted() -> bool:
	## The starter goals go on the sticky note in a new player's first team
	## matches (not the tutorial, the playground, Free Build, the Menagerie or
	## Capture the Cheese: no cheese to bank there).
	return rat != null and not m.lobby and not m.free_mode and not m.menagerie.on and not m.capture.on \
			and not bool(m.settings.get("tutorial", false)) and Career.starter_offered()


func _sync_starter() -> String:
	## The starter goals' checklist for the sticky note ("" when off or all
	## done). A goal done this match gets its own hand note and a chime.
	if not _starter_on:
		return ""
	var live := Career.starter_live(rat)
	for i in live.size():
		var done := bool(live[i][1])
		if done and i < _starter_seen.size() and not bool(_starter_seen[i]):
			var n := live.filter(func(g: Array) -> bool: return bool(g[1])).size()
			_say_note(("Starter goal done: %s (%d of %d)" % [String(live[i][0]), n, live.size()]) if n < live.size()
				else "Every starter goal done! The Starter Rat sticker is yours when the match ends.")
			Sfx.play("discovery_chime", -6.0, 1.2, 0.0)
		if i < _starter_seen.size():
			_starter_seen[i] = done
	return Career.starter_note(rat)


func _sync_notes() -> void:
	## The sticky note, top right: the status line (the Menagerie's cheese on
	## its way out or its Ready vote, the Scrap Race's bank, Free Build's
	## tools, a new player's starter goals) over the latest messages. Up only
	## while it has something to say.
	var sub := String(_ribbon_now[3]) if _ribbon != null and _ribbon_now.size() > 3 else ""
	var starter := _sync_starter()
	if starter != "":
		sub = sub + "\n" + starter if sub != "" else starter
	if _ribbon_sub.text != sub:
		_ribbon_sub.text = sub
		_ribbon_sub.visible = sub != ""
	_age_toasts(get_process_delta_time())
	var live := _toasts.get_child_count()
	var want := _dialog == null and (sub != "" or live > 0)
	if _notes.visible != want:
		_notes.visible = want


func _jit_used(id: String) -> void:
	## The hint did its work - if hints are shown at all (Settings > Quick tips).
	if bool(Config.get_value("quick_tips")):
		jit.used(id)


func _sync_jit(dt: float) -> void:
	## Just-in-time hints: each only at its moment, each retired for good
	## after HINT_RETIRE_USES uses (JitHints).
	var text := ""
	# cheese in paw, a teammate ahead: pass it
	if rat.carried < _carried_was and not m.in_base(rat) and rat.stun <= 0.0:   # (not banked, nor knocked out of its paws)
		_jit_used(JitHints.PASS)   # (before want(), which drops the hint once the paws are empty)
	_carried_was = rat.carried
	var mate: Rat = m.pass_to(rat, ctl.aim, ctl.forward()) if rat.carried > 0 and not m.free_mode else null
	if jit.want(JitHints.PASS, mate != null, dt):
		text = "[%s] Pass to a teammate" % (("Hold " + Inputs.key_name("drop_cheese")) if Inputs.using_pad else Inputs.key_name("drop_cheese"))
	# at base with scrap to spend: the workshop
	if text == "" and jit.want(JitHints.WORKSHOP, _dialog == null and m.can_shop(rat) and m.in_base(rat) and not m.unlimited()
			and m.menagerie.available(rat) >= 6, dt):
		text = "[%s] Open Workshop" % Inputs.key_name("workshop")
	elif text != "":
		jit.want(JitHints.WORKSHOP, false, dt)
	var tips := bool(Config.get_value("quick_tips"))   # (Settings > Quick tips off: no hint notes)
	_jit_box.visible = text != "" and _dialog == null and tips
	if _jit_label.text != text:
		_jit_label.text = text
	# new gear on: a 3 s callout over its badge
	var g := jit.gear_changed(rat.gear, dt) and _dialog == null and tips
	_gear_callout.visible = g
	if g:
		(_gear_callout.get_child(0) as Label).text = "[%s] Use %s" % [Inputs.key_name("gear"), ctl.item_name(rat.gear)]
	if Input.is_action_just_pressed("gear") and rat.gear != "":
		_jit_used(JitHints.GEAR)
	# a teammate manning a cannon: the pill says Hop in barrel!
	if rat.in_barrel >= 0:
		_jit_used(JitHints.BARREL)
	jit.want(JitHints.BARREL, not ctl.aim.is_empty() and ctl.barrel_target(ctl.aim) != null, dt)


func _match_cues() -> void:
	## Capture the Cheese: the first time you hoist a wheel, how to haul it.
	## (Banks and full paws have no toast: the scoreboard, the server's deposit
	## line, the ID card's cheese row and the pulsing Home marker say them.)
	if m.free_mode or m.lobby:
		return
	var hauling := m.capture.carrying(rat)
	if hauling and not _was_hauling and not _told_wheel:
		_told_wheel = true
		_push_toast("You've got the wheel! It's heavy: teammates close by help you haul it. %s: Heavy Shove." % Inputs.key_name("drop_cheese"), C_GOLD)
	_was_hauling = hauling


func sentry_text(cell: Vector3i) -> String:
	## A sentry inspected: its tier, health and what the Wrench would do.
	var s: Variant = m.menagerie.sentries.get(cell, null)
	if s == null:
		return ""
	var sn := s as MenagerieSystem.Sentry
	var hp := "%d/%d" % [ceili(sn.hp), int(Config.MM_SENTRY_HP)]
	var wrench := Inputs.key_name("place")
	var job := ""
	if sn.hp < Config.MM_SENTRY_HP:
		job = "Wrench %s: repair (1 scrap)" % wrench
	elif sn.tier < 3:
		job = "Wrench %s: upgrade (%d scrap)" % [wrench, int(Config.MM_UPGRADE[sn.tier])]
	else:
		job = "fully upgraded"
	return "  -  tier %d  -  %s  -  %s%s" % [sn.tier, hp, job, "  (inked!)" if sn.jammed > 0.0 else ""]


static func cheese_pip(n: int) -> float:
	## The width of one cheese pip on the ID card when the pouch holds n.
	return minf(20.0, floorf(ID_W / float(maxi(n, 1))))


func _sync_cheese() -> void:
	var want := rat.capacity()
	while _cheese_row.get_child_count() > want:
		var c := _cheese_row.get_child(0)
		_cheese_row.remove_child(c)
		c.queue_free()
	while _cheese_row.get_child_count() < want:
		var icon := TextureRect.new()
		icon.texture = _cheese_tex
		icon.texture_filter = Icons.filter(_cheese_tex)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_cheese_row.add_child(icon)
	# the row never grows past the card's name column (the Maestro's six fit in
	# it smaller), so the ID card keeps one width
	var pip := cheese_pip(want)
	for c in _cheese_row.get_children():
		if (c as Control).custom_minimum_size.x != pip:
			(c as Control).custom_minimum_size = Vector2(pip, 20)
	for i in want:
		(_cheese_row.get_child(i) as Control).modulate = Color.WHITE if i < rat.carried else Color(0.45, 0.38, 0.3, 0.45)


func _update_markers() -> void:
	var cam := ctl.cam
	var shown := 0
	var list: Array[Dictionary] = []
	for mk in m.markers:
		# (Squeak Pings are not drawn here: their 3D paper pin is the one visual)
		if int(mk["team"]) == rat.team and String(mk.get("ping", "")) == "":
			list.append(mk)
	if not m.free_mode:
		var zone := MapGenerator.base_zone(rat.team)
		list.append({"pos": zone.position + Vector3(zone.size.x * 0.5, 4.5, zone.size.z * 0.5), "text": "Home", "team": rat.team})
		if not bool(m.settings.get("tutorial", false)) and not m.setup_phase.active and not m.over:
			# where the "Next:" line sends you: the middle before a drop, their vault when you're behind
			if GoalHint.moon_spot(m):
				list.append({"pos": m.moon.middle() + Vector3(0, 2.5, 0), "text": MOON_MARK, "team": rat.team})
			if GoalHint.raid_now(m, rat):
				var theirs := MapGenerator.base_zone(1 - rat.team)
				list.append({"pos": theirs.position + Vector3(theirs.size.x * 0.5, 4.5, theirs.size.z * 0.5), "text": RAID_MARK, "team": rat.team})
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)   # (~0.6 Hz: slow, never a flash)
	for mk in list:
		var pos: Vector3 = mk["pos"]
		var home := String(mk["text"]) == "Home"
		var carrying := home and rat.carried > 0   # (the way home pulses gold, and stays on screen)
		var behind := cam.is_position_behind(pos)
		var wreck := MenagerieNews.is_wreck(String(mk["text"]))   # (a sentry down: also pinned to the edge)
		if behind and not carrying and not wreck:
			continue
		if shown >= _marker_labels.size():
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 3)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic := Icons.rect("", 26)
			box.add_child(ic)
			var l := UiKit.heading("", 15, UiKit.team_ink(rat.team))
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.add_theme_constant_override("outline_size", 10)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			box.add_child(l)
			_root.add_child(box)
			_root.move_child(box, 0)
			_marker_labels.append(box)
		var box := _marker_labels[shown]
		box.visible = _dialog == null
		var text := String(mk["text"])
		var ping := String(mk.get("ping", ""))
		var icon := String(Pings.ICON.get(ping, "")) if ping != "" else ("wrench" if wreck else String(MARKER_ICONS.get(text, "")))
		var ic := box.get_child(0) as TextureRect
		var label := box.get_child(1) as Label
		# a Squeak Ping wears its kind's colour; the rest the team's
		var winning := text == MatchBeats.MARK   # (the other team's last cheese: gold, and it breathes)
		# (a sticker: dark ink with a paper rim, a gold one for what everybody is after)
		var gold := winning or text == MOON_MARK
		var lc: Color = Pings.COLOR[ping] if ping != "" else (UiKit.INK if gold else (UiKit.STICKER.darkened(0.25) if wreck else UiKit.team_ink(1 - rat.team if text == RAID_MARK else rat.team)))
		var rim := UiKit.STICKY if gold else UiKit.CREAM
		if label.get_theme_color("font_color") != lc or label.get_theme_color("font_outline_color") != rim:
			label.add_theme_color_override("font_color", lc)
			label.add_theme_color_override("font_outline_color", rim)
		ic.modulate = (Pings.COLOR[ping] as Color).lightened(0.3) if ping != "" else Color.WHITE
		var dist := int(pos.distance_to(rat.position))
		ic.visible = icon != ""
		if icon != "":
			Icons.put(ic, Icons.tex(icon))
			# just the distance, in blocks, beside the icon (the ones that come and go say what they are)
			var said := "%s  %d" % [text.to_upper(), dist] if winning or wreck or text == RAID_MARK or text == MOON_MARK else str(dist)
			if label.text != said:
				label.text = said
		else:
			label.text = "%s  %d" % [text, dist]
		var vp := _root.size
		var screen := Vector2.ZERO
		if behind:
			# home is behind the camera: pinned to the screen's edge on its side, with an arrow
			var local := cam.global_transform.affine_inverse() * pos
			var dir := Vector2(local.x, -local.y)
			dir = Vector2(signf(dir.x) if absf(dir.x) > 0.01 else 1.0, 0.6) if dir.length() < 0.01 else dir.normalized()
			if wreck:
				dir = Vector2(signf(dir.x) if dir.x != 0.0 else 1.0, 0.1)   # (the side of the screen, clear of the pockets)
			screen = vp * 0.5 + dir * vp.length() * (0.6 if wreck else 1.0)
			var edge := "%s  %d" % [text.to_upper(), dist] if wreck else str(dist)
			label.text = ("< %s" if dir.x < 0.0 else "%s >") % edge
		else:
			screen = cam.unproject_position(pos)
		box.position = Vector2(clampf(screen.x - 13.0, 8.0, vp.x - maxf(130.0, box.get_combined_minimum_size().x * 1.12 + 8.0)), clampf(screen.y - 20.0, 60.0 if _moon_tab == null else 86.0, vp.y - 140.0))   # (clear of the scoreboard and its Moon Cheese tab)
		box.modulate = Color.WHITE.lerp(Color(1.0, 0.82, 0.25), pulse) if carrying else Color.WHITE
		box.scale = Vector2.ONE * (1.0 + 0.12 * pulse) if carrying or winning else Vector2.ONE
		shown += 1
	for i in range(shown, _marker_labels.size()):
		_marker_labels[i].visible = false


# ---------------------------------------------------------------- toasts

func _on_toast(text: String, team: int) -> void:
	if team == -1 or team == rat.team:
		_push_toast(text, UiKit.INK if team == -1 else UiKit.team_ink(team))


const TOAST_MAX := 4          # lines on the sticky note at once
const TOAST_LIFE := 3.5      # seconds a line stays before it fades...
const TOAST_PIN_LIFE := 7.0  # ...a pinned one (the match's own opening lines)
const TOAST_FADE := 0.8
const TOAST_MIN := 1.5       # a line is never pushed off before it has been up this long: the next one waits
const TOAST_QUEUE_MAX := 8   # lines that can wait their turn


func _push_toast(text: String, color: Color, pin := false) -> void:
	## A line on the sticky note (top right), in ink - a team's own events in
	## its colour of ink. The note keeps the latest TOAST_MAX. The same line
	## again counts up on the one already there instead of taking a second
	## row. A full note pushes off its oldest line, unpinned first, but only
	## once that line has been up TOAST_MIN; till then the new one waits its
	## turn. Lines only age while no menu is over the note, so a message
	## posted under the pause menu is still there when it closes.
	for c in _toasts.get_children():
		if String(c.get_meta("said", "")) == text:
			var n := int(c.get_meta("count", 1)) + 1
			c.set_meta("count", n)
			c.set_meta("age", 0.0)
			(c as Label).text = "%s  (x%d)" % [text, n]
			c.modulate.a = 1.0
			_toasts.move_child(c, -1)
			return
	for q: Array in _toast_queue:
		if String(q[0]) == text:
			return
	_toast_queue.append([text, color, pin])
	if _toast_queue.size() > TOAST_QUEUE_MAX:
		_toast_queue.pop_front()   # (a flood under a long menu: the oldest waiting line goes unsaid)
	_flush_toasts()


func _flush_toasts() -> void:
	## Puts waiting lines on the note while there is room (see _push_toast).
	while not _toast_queue.is_empty():
		if _toasts.get_child_count() >= TOAST_MAX:
			var victim := _toast_victim()
			if victim == null:
				return   # (every line on it is still fresh: the next one waits)
			_toasts.remove_child(victim)
			victim.queue_free()
		var q: Array = _toast_queue.pop_front()
		var color: Color = q[1]
		var ink := color if color == UiKit.team_ink(0) or color == UiKit.team_ink(1) else UiKit.INK
		var l := UiKit.label(String(q[0]), 14, ink)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.set_meta("said", String(q[0]))
		l.set_meta("age", 0.0)
		l.set_meta("life", TOAST_PIN_LIFE if bool(q[2]) else TOAST_LIFE)
		l.set_meta("pin", bool(q[2]))
		_toasts.add_child(l)
		_notes.visible = _dialog == null


func _toast_victim() -> Control:
	## The line a full note gives up: the oldest unpinned one that has been up
	## TOAST_MIN, else the oldest pinned one that has; null when none has.
	for want_pin: bool in [false, true]:
		for c in _toasts.get_children():
			if bool(c.get_meta("pin", false)) == want_pin and float(c.get_meta("age", 0.0)) >= TOAST_MIN:
				return c as Control
	return null


func _age_toasts(dt: float) -> void:
	## The note's lines age and fade, only while no menu covers it.
	if _dialog != null:
		return
	for c in _toasts.get_children():
		var age := float(c.get_meta("age", 0.0)) + dt
		c.set_meta("age", age)
		var life := float(c.get_meta("life", TOAST_LIFE))
		(c as CanvasItem).modulate.a = clampf((life + TOAST_FADE - age) / TOAST_FADE, 0.0, 1.0)
		if age >= life + TOAST_FADE:
			_toasts.remove_child(c)
			c.queue_free()
	_flush_toasts()


# ---------------------------------------------------------------- dialogs

func _unhandled_input(event: InputEvent) -> void:
	if m.over or Inputs.is_trigger_motion(event):
		return   # (a trigger's pull comes as one press: Inputs._pull)
	if m.bot_holds.has("local"):
		return   # (the loading screen is still up: a menu under it would pause the loading)
	if _dialog_kind == "rulez" and not event.is_action_pressed("pause"):
		return   # (another page would replace this one, and what you changed with it)
	if (_dialog_kind == "colors" or _dialog_kind == "blueprint") and event is InputEventKey and event.is_action_pressed("tool_config"):
		close_dialog()   # (the key that opened it: "Close [C]")
		get_viewport().set_input_as_handled()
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
			and (event.is_action_pressed("pocket_prev") or event.is_action_pressed("pocket_next")):
		get_viewport().set_input_as_handled()
		cycle_pause_page(-1 if event.is_action_pressed("pocket_prev") else 1)
	elif TABS.has(_dialog_kind) and event is InputEventJoypadButton \
			and (event.is_action_pressed("pocket_prev") or event.is_action_pressed("pocket_next")):
		get_viewport().set_input_as_handled()
		cycle_tab(-1 if event.is_action_pressed("pocket_prev") else 1)
	elif (_dialog_kind == "inventory" or _dialog_kind == "workshop") and event is InputEventJoypadButton \
			and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		get_viewport().set_input_as_handled()   # Y: star the focused item (Favorites, pocket 2)
		star_focused()
	elif _dialog != null and UiKit.is_pad_nav(event) and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()   # a controller picked up mid-dialog: land on a button
		UiKit.focus_first(_dialog, _focus_pick)
	elif event.is_action_pressed("hide_hud"):
		hud_hidden = not hud_hidden
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("record_frames"):
		recorder.toggle()
		if recorder.recording:
			_push_toast("Recording frame times: play as usual, F4 again to stop and save", UiKit.INK)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_F3 and (event as InputEventKey).shift_pressed:
		_toggle("visuals")   # (hidden: the visual switches, VisualSwitchPanel)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("perf_readout"):
		Config.set_value("perf_readout", not bool(Config.get_value("perf_readout")))
		Config.save()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("admin_panel"):
		_toggle("admin")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_menu"):
		get_viewport().set_input_as_handled()
		var no := DebugTools.why_not(m, rat)
		if no == "":
			_toggle("debug")
		elif _dialog == null:
			_say_note(no)
	elif event.is_action_pressed("gizmo_paths"):
		toggle_gizmo_paths()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.is_action("workshop") and _dialog == null:
		# controller Back: a tap opens the Workshop (on letting go); held
		# BACK_HOLD s it turns the gizmo paths on or off instead
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_back_t = 0.0
			_back_down = true
			_back_used = false
		elif not event.is_pressed() and _back_down:
			_back_down = false
			if not _back_used:
				_toggle("workshop")
	elif event.is_action_pressed("workshop"):
		_toggle("workshop")
	elif event.is_action_pressed("inventory"):
		_toggle("inventory")
	elif m.lobby and not m.replica and m.lobby_left < 0.0 and _dialog == null and event.is_action_pressed("start_match"):
		get_viewport().set_input_as_handled()
		start_requested.emit()
	elif m.free_mode and not m.lobby and event.is_action_pressed("save_map"):
		quick_save()
	elif m.free_mode and not m.lobby and event.is_action_pressed("load_map"):
		quick_load()
	elif m.free_mode and not m.lobby and event.is_action_pressed("level_editor"):
		_toggle("editor")
		get_viewport().set_input_as_handled()


func _sync_spectate() -> void:
	## A small sticky note under the scoreboard while the spectator camera is
	## on: who you're watching and how to change it (the centre stays clear).
	var on := ctl.spec.active() and _dialog == null
	if _spec_tag == null:
		if not on:
			return
		_spec_tag = PanelContainer.new()
		_spec_tag.add_theme_stylebox_override("panel", UiKit.paper("sticky", 14, 6))
		_spec_text = UiKit.label("", 15)
		_spec_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_spec_tag.add_child(_spec_text)
		_spec_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_spec_tag)
	_spec_tag.visible = on
	if not on:
		return
	var key := Inputs.key_name("spectate")
	if ctl.spec.mode == "free":
		_spec_text.text = "FREE CAMERA  -  speed %d  -  [%s] back to your rat" % [int(ctl.spec.speed()), key]
	else:
		var r := ctl.spec.followed(m)
		var who := r.display_name.to_upper() if r != null else "..."
		var eyes := ctl.spec.mode == "eyes"
		var next := "%s / %s" % [Inputs.pad_name("pocket_next"), Inputs.pad_name("pocket_prev")] if Inputs.using_pad else "Left / right click"
		var swap := "[%s] %s" % [Inputs.key_name("camera_toggle"),
			"shoulder" if eyes else "first person"]
		_spec_text.text = "%s %s  -  %s: next rat  -  %s" % ["EYES OF" if eyes else "WATCHING", who, next, swap]
		if eyes:   # (F6 from here: the free camera, or back to your rat)
			_spec_text.text += "  -  [%s] %s" % [key, "free camera" if ctl.can_free_cam() else "back"]
		if ctl.spec.auto:
			var back := ("BACK IN %d s  -  " % ceili(_mm_down_t)) if _mm_down_t >= 0.0 else ""
			_spec_text.text = "KNOCKED OUT - %s%s %s  -  %s: next rat  -  %s" % [back, "EYES OF" if eyes else "WATCHING", who, next, swap]
	var sz := _spec_tag.get_combined_minimum_size()
	_spec_tag.size = sz
	_spec_tag.position = Vector2((_root.size.x - sz.x) * 0.5, 78.0)


var map_name := ""     # the level editor's map: F5 and F9 save and load it ("" = the quick-save file)


func quick_path() -> String:
	return LevelEditor.path_of(map_name if map_name != "" else "free_build")


func back_to_editor() -> void:
	play_requested.emit(LevelEditor.back_settings(m.settings))


func quick_save() -> void:
	## Free Build: F5, or the pause menu.
	if m.replica:   # (your game doesn't have all of it, and it would replace your own map)
		_push_toast("Only the host can save this map", UiKit.INK)
		return
	var ok := m.world.save_to(quick_path(), m.save_extra())
	_push_toast("Map saved to %s" % ProjectSettings.globalize_path(quick_path()) if ok else "Map save failed - see log", UiKit.AMBER)


func quick_load() -> void:
	## Free Build: F9, or the pause menu.
	if m.networked:
		_push_toast("Loading a map is only possible offline", UiKit.INK)
	elif m.load_saved(quick_path()):
		rat.unstick()
		_push_toast("Map loaded", UiKit.AMBER)
	elif FileAccess.file_exists(quick_path()):
		_push_toast("%s. Nothing was changed." % m.world.load_error, UiKit.TEAM[1])
	else:
		_push_toast("No valid saved map found (%s saves one)" % Inputs.key_name("save_map"), UiKit.TEAM[1])


func cycle_tab(step: int) -> void:
	## LB / RB in the workshop, pack and paint pots: the next tab along.
	var tabs := _tab_kinds()
	var i := tabs.find(_dialog_kind)
	if i >= 0:
		open_dialog(tabs[(i + step + tabs.size()) % tabs.size()])


func _tab_kinds() -> Array:
	## The menu's tabs: always all five, in the same places. One that can't
	## be used here opens on why (tab_access).
	return TABS


func tab_access(kind: String) -> String:
	## Why a tab can't be used here ("" = it can): the workshop at base
	## (Builders anywhere), the stash at base or beside a team stash, class
	## changes at base; Free Build has everything free and no classes.
	if m.lobby and kind == "stash":
		return "The playground has no stash - everything is free."
	if m.lobby and kind == "class":
		return "You're a %s for the next match. Change class at your base once it starts." % ClassDefs.CLASSES[rat.class_id]["name"]
	match kind:
		"workshop":
			if not m.can_shop(rat):
				return "The Workshop is at your base. Head home to buy - Builders can shop anywhere."
		"stash":
			if m.free_mode:
				return "Free Build has no stash - every block is free."
			if not m.can_use_stash(rat):
				return "The team stash opens at your base, or beside a stash your team placed."
		"class":
			if m.free_mode:
				return "Free Build has no classes to swap - everyone builds as the Chisel Maestro."
	return ""


func toggle_gizmo_paths() -> void:
	## R (or Back held on a controller): the rainbow chalk paths on every placed
	## gizmo near you, on or off (Settings > Show gizmo paths; GizmoArcView).
	var now := not bool(Config.get_value("gizmo_paths"))
	Config.set_value("gizmo_paths", now)
	Config.save()
	_say_note("Gizmo paths: %s" % ("on" if now else "off"))


func _toggle(kind: String) -> void:
	## The workshop key (B / View) opens the Workshop on SHOP (or, when it
	## can't be used here, on why, with Manage Pockets a button away).
	## Pressed again, or while any tab or Manage Pockets is up, it closes.
	if _dialog_kind == kind or (kind == "workshop" and (TABS.has(_dialog_kind) or _dialog_kind == "inventory")):
		close_dialog()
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
	_pack_error = ""
	# the press that closed the menu (and its release) stays the menu's: the
	# game takes input again once every button is up
	ctl.ui_open = recapture and _closing_held()
	_closing_hold = ctl.ui_open
	get_viewport().gui_release_focus()   # so the gamepad's A jumps again instead of pressing a button
	get_tree().paused = false
	if not m.over and recapture:
		_capture(true)


func _closing_held() -> bool:
	for a: String in ["pause", "ui_cancel", "ui_accept", "workshop", "inventory", "dig", "place", "jump", "dash",
			"quick_ability_1", "quick_ability_2", "pocket_flip_prev", "pocket_flip_next", "tool_config"]:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			return true
	return false


func open_dialog(kind: String) -> void:
	close_dialog(false)
	_dialog_kind = kind
	ctl.ui_open = true
	if kind == "workshop":
		_jit_used(JitHints.WORKSHOP)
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
		"admin":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			AdminPanel.fill(v, self)
		"debug":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			DebugPanel.fill(v, self)
		"visuals":
			v = UiKit.center_panel(_root, 640, 600)
			VisualSwitchPanel.fill(v, self)
		"invite":
			v = UiKit.center_panel(_root, 640, 600)
			SteamFriendsPanel.fill(v, self)
		"editor":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			LevelEditorPanel.fill(v, self)
		"spectate":
			v = UiKit.center_panel(_root, 720, 420)
			SpectatePanel.fill(v, self)
		"pause":
			v = UiKit.center_panel(_root, MENU_SIZE.x, MENU_SIZE.y)
			_fill_pause(v)
			get_tree().paused = not m.networked   # an online match never stops for one player
		_:
			_show_results()
			return
	_dialog = v.get_meta("root")
	if Inputs.pad_active:
		UiKit.focus_first(_dialog, _focus_pick)   # (with a mouse, nothing is pre-selected)


func _dialog_header(v: VBoxContainer, title: String, close_key: String) -> void:
	if TABS.has(_dialog_kind):
		_menu_top(v)
		var head := UiKit.heading(title, 26)
		v.add_child(head)
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var t := UiKit.heading(title, 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if _dialog_kind == "inventory" and m.can_shop(rat):
		h.add_child(UiKit.button("< Workshop", open_dialog.bind("workshop"), Vector2(150, 38)))   # (where it's reached from on a controller)
	h.add_child(UiKit.sticker(UiKit.button("Close [%s]" % (Inputs.back_name() if Inputs.using_pad else close_key), close_dialog, Vector2(140, 38))))
	v.add_child(h)
	_clip_board(v)


func _menu_top(v: VBoxContainer) -> void:
	## The Workshop's three tabs along the top, your scrap and Close.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_dialog_tabs(top)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var purse := PanelContainer.new()   # (your scrap: a gold price tag)
	purse.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 16, 5, PURSE_TINT))
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	ph.add_child(Icons.rect("scrap", 22))
	_dialog_scrap = UiKit.heading("", 18)
	ph.add_child(_dialog_scrap)
	purse.add_child(ph)
	top.add_child(purse)
	var close := UiKit.sticker(UiKit.button("Close [%s]" % (Inputs.back_name() if Inputs.using_pad else Inputs.key_name("workshop")), close_dialog, Vector2(130, 40)))
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(close)
	v.add_child(top)
	_clip_board(v)


const PURSE_TINT := Color(1.0, 0.84, 0.5)   # (a sticky note tinted into a gold tag)


func _clip_board(v: VBoxContainer) -> void:
	## The dialog is a kraft clipboard: a steel binder clip on its top edge.
	var root := v.get_meta("root", null) as Control
	if root == null or root.get_child_count() < 2:
		return
	var board := root.get_child(1) as PanelContainer
	if board != null and board.get_node_or_null("Deco") == null:
		UiKit.deco(board, "binder_clip.png", Vector2(0.5, 0.0), Vector2(58, 72), 0.0, Vector2(30, -4))


func _dialog_tabs(v: BoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_theme_constant_override("separation", -4)   # (folder tabs overlap a little)
	var colors := ["yellow", "blue", "peach", "green"]
	var i := 0
	for kind: String in _tab_kinds():
		var b := Icons.on_button(UiKit.button(String(TAB_NAMES[kind]), func() -> void:
			if _dialog_kind != kind:
				open_dialog(kind), Vector2(160, 42)), String(TAB_ICONS[kind]))
		b.toggle_mode = true
		b.button_pressed = kind == _dialog_kind
		b.set_meta("tab", kind)
		UiKit.tab_button(b, String(colors[i % colors.size()]), kind == _dialog_kind)
		b.add_theme_font_size_override("font_size", 18)
		i += 1
		var why := tab_access(kind)
		if why != "":
			b.modulate = Color(1, 1, 1, 0.55)   # (still opens: on why)
			b.tooltip_text = why
		h.add_child(b)
	# (on a controller the bumpers that switch tabs; the same room either way, so the row never changes)
	var bumps := _fixed(UiKit.label(" %s/%s" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else "", 14, UiKit.INK_MUTED), 56 if maxi(Inputs.pad_name("pocket_prev").length(), Inputs.pad_name("pocket_next").length()) < 4 else 170)
	h.add_child(bumps)
	v.add_child(h)


## The category chips' icons (the same as the pockets').
const CAT_ICONS := {"all": "pack", "tools": "hammer", "blocks": "dirt", "gizmos": "spring", "consumables": "tnt", "gear": "jetpack", "upgrades": "wrench", "sandbox": "sandbox"}
const PACK_CATS := ["tools", "blocks", "gizmos", "consumables"]   # the Pack's chips after All (gear has its own badge)
const CAT_NOTE := {"consumables": "used up when thrown, lit or wound - they ride in pocket %s"}   # (the All page's section line)


func _fill_workshop(v: VBoxContainer, kind: String) -> void:
	## The Workshop: SHOP, TEAM STASH and CLASS tabs. The shop has the class's
	## Recommended strip on top, then the category chips and a 4-wide grid of
	## cards (icon, name, cost), and a one-line footer with the picked
	## item's sentence and one green Buy button. Built to shop in seconds.
	_menu_top(v)
	_dialog_notice = UiKit.label({"stash": "Your team's shared pool: one click puts your materials in; pick a resource to take some out. Cheese can't go in.",
		"class": "At base you switch at once (15 s cooldown). Away from base, your pick takes over when you're next home."}.get(kind,
		"Mine orange scrap blocks to earn scrap. Banked cheese makes it worth more."), 15, UiKit.INK_MUTED)
	_dialog_notice.clip_text = true
	_dialog_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	_dialog_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(_dialog_notice)
	# the Pack, tucked away: a subtle button for whoever wants to choose pockets by hand
	var mp := UiKit.deeper(UiKit.button("Manage Pockets" + ("" if Inputs.using_pad else "  [%s]" % Inputs.key_name("inventory")), open_dialog.bind("inventory"), Vector2(190, 32)))
	mp.add_theme_font_size_override("font_size", 14)
	mp.modulate = Color(1, 1, 1, 0.8)
	mp.set_meta("manage_pockets", true)
	nrow.add_child(mp)
	v.add_child(nrow)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	_stash_labels.clear()
	_shop_tabs.clear()
	var why := tab_access(kind)
	if why != "":
		# can't be used here: say why, where the player looked for it
		_dialog_notice.text = ""
		var card := _inset()
		body.add_child(card)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 14)
		card.add_child(cv)
		var l := UiKit.wrapped(why, 22, UiKit.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(l)
		var pb := UiKit.deeper(UiKit.button("Manage Pockets", open_dialog.bind("inventory"), Vector2(240, 48)))
		pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(pb)
		_focus_pick = pb
		return
	match kind:
		"stash":
			_fill_stash(body)
		"class":
			_fill_classes(body)
		_:
			_fill_shop_list(body)


func _inset() -> PanelContainer:
	## A darker well that a list sits in.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.well(8))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return p


func recommended() -> Array:
	## The class's three starters that this shop sells. In Learn to Play the
	## Spring it asks for comes first (it's the one the shop step buys).
	var sold: Array = ClassDefs.shop_in_order(m.menagerie.on, m.menagerie.sandbox).map(func(it: Dictionary) -> String: return String(it["id"]))
	var recs: Array = (RECOMMENDED.get(rat.class_id, []) as Array).filter(func(id: String) -> bool: return sold.has(id))
	if bool(m.settings.get("tutorial", false)) and sold.has("spring"):
		recs.erase("spring")
		recs.push_front("spring")
		recs.resize(mini(recs.size(), 3))
	return recs


func _shop_card(id: String, wide: bool) -> Button:
	## A shop card: icon, name and scrap cost only (wide: one row, for the
	## Recommended strip). Picking it fills the footer; picking it again buys.
	var item := ClassDefs.shop_item(id)
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 56 if wide else 92)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.button_pressed = id == shop_pick
	b.set_meta("shop_item", id)
	b.tooltip_text = _describe(id)
	b.pressed.connect(_shop_row.bind(id))
	b.gui_input.connect(_star_click.bind(id))
	var box: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_right = -8
	box.offset_top = 4
	box.offset_bottom = -4
	box.add_theme_constant_override("separation", 8 if wide else 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := UiKit.heading(_card_name(String(item["name"])), 16)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ic := Icons.rect(id, 30 if wide else 36)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var price := HBoxContainer.new()
	price.add_theme_constant_override("separation", 4)
	price.alignment = BoxContainer.ALIGNMENT_END if wide else BoxContainer.ALIGNMENT_CENTER
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.add_child(Icons.rect("scrap", 16))
	var cl := UiKit.heading(_price_text(id), 15, UiKit.AMBER)
	cl.set_meta("icon", ic)   # (greyed with its price when it can't be bought now)
	price.add_child(cl)
	if not _price_labels.has(id):
		_price_labels[id] = []
	(_price_labels[id] as Array).append(cl)
	var own := UiKit.label("", 14, UiKit.INK_MUTED)
	own.set_meta("item", item)
	_owned_labels.append(own)
	if wide:
		box.add_child(ic)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(name_l)
		box.add_child(own)
		box.add_child(price)
		# a yellow Post-it taped on
		UiKit._set_styles(b, UiKit.paper("btn_sticky", 12, 6), UiKit.paper("btn_sticky", 12, 6, Color(1.04, 1.02, 0.94)), UiKit.paper("btn_sticky", 12, 6, Color(0.92, 0.88, 0.78)))
		UiKit.tape(b, Vector2(0.5, 0.0), Vector2(58, 20), -4.0)
	else:
		box.add_child(name_l)
		box.add_child(ic)
		var low := HBoxContainer.new()
		low.alignment = BoxContainer.ALIGNMENT_CENTER
		low.add_theme_constant_override("separation", 10)
		low.mouse_filter = Control.MOUSE_FILTER_IGNORE
		low.add_child(own)
		low.add_child(price)
		box.add_child(low)
	b.add_child(box)
	_add_star(b, id)
	if not _shop_rows.has(id):
		_shop_rows[id] = []
	(_shop_rows[id] as Array).append(b)
	return b


static func _card_name(n: String) -> String:
	## "Ladder x3" -> "Ladder x3"; the long ones trimmed to fit a card.
	return n.replace("Rat Grapple Gloves", "Grapple Gloves").replace("Rat Knight Shield", "Knight Shield")


static func shop_pages(items: Array) -> Array:
	## The Workshop's chips: All, then each category this shop sells something
	## in (so Tools hides itself in a mode that sells no tools).
	var pages: Array = ["all"]
	for cat: String in ClassDefs.SHOP_CATS:
		if items.any(func(it: Dictionary) -> bool: return ClassDefs.category(String(it["id"])) == cat):
			pages.append(cat)
	return pages


func _fill_shop_list(right: VBoxContainer) -> void:
	_shop_rows.clear()
	_star_buttons.clear()
	var items: Array = ClassDefs.shop_in_order(m.menagerie.on, m.menagerie.sandbox)
	var all_ids: Array = items.map(func(it: Dictionary) -> String: return String(it["id"]))
	# the class's Recommended strip
	var recs := recommended()
	if not recs.is_empty():
		var rec := VBoxContainer.new()
		rec.add_theme_constant_override("separation", 6)
		var rv := rec
		var rh := UiKit.heading("RECOMMENDED FOR %s" % String(rat.cls["name"]).to_upper(), 15, UiKit.INK_MUTED)
		rv.add_child(Icons.with_icon(rat.class_id, rh, 18) if Icons.tex(rat.class_id) != null else rh)
		var rr := HBoxContainer.new()
		rr.add_theme_constant_override("separation", 14)
		rv.add_child(rr)
		for id: String in recs:
			rr.add_child(_shop_card(id, true))
		right.add_child(rec)
	# the category chips
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 2)
	var pages := shop_pages(items)
	if not pages.has(shop_page):
		shop_page = "all"
	for page: String in pages:
		var b := UiKit.button(String(ClassDefs.CAT_NAMES[page]), _shop_page.bind(page), Vector2(0, 36))
		_tab_icon(b, page)
		UiKit.tab_button(b, "manila", page == shop_page)
		b.add_theme_font_size_override("font_size", 17 if pages.size() <= 6 else 15)   # (Free Build's eight chips still fit)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = page == shop_page
		b.set_meta("shop_page", page)
		_shop_tabs[page] = b
		chips.add_child(b)
	right.add_child(chips)
	if shop_page != "all":
		items = items.filter(func(it: Dictionary) -> bool: return ClassDefs.category(String(it["id"])) == shop_page)
	var ids: Array = items.map(func(it: Dictionary) -> String: return String(it["id"]))
	if not all_ids.has(shop_pick):
		shop_pick = String(ids[0]) if not ids.is_empty() else ""
	# the grid: four across, two rows in view; on All, one labelled grid per
	# category (the same order as the chips), so it reads like the chips do
	var well := _inset()
	right.add_child(well)
	var sc := UiKit.scroll(196)
	var holder: VBoxContainer = sc[1]
	holder.add_theme_constant_override("separation", 4)
	well.add_child(sc[0])
	var groups: Array = []   # [category, [ids]]
	for id: String in ids:
		var cat := ClassDefs.category(id)
		if groups.is_empty() or groups[-1][0] != cat:
			groups.append([cat, []])
		(groups[-1][1] as Array).append(id)
	var first: Control = null
	for g: Array in groups:
		if shop_page == "all":
			holder.add_child(_shop_section(String(g[0])))
		var grid := GridContainer.new()
		grid.columns = GRID_COLS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.add_child(grid)
		for id: String in g[1]:
			var card := _shop_card(id, false)
			grid.add_child(card)
			if first == null:
				first = card
			if id == shop_pick and _focus_pick == null:
				_focus_pick = card
	if _focus_pick == null:
		_focus_pick = first
	# the footer: the picked item's sentence and the one green Buy button
	var card2 := PanelContainer.new()
	card2.add_theme_stylebox_override("panel", UiKit.paper("graph", 14, 8))
	UiKit.tape(card2, Vector2(0.5, 0.0), Vector2(84, 24), 2.0)
	right.add_child(card2)
	_shop_card_box = HBoxContainer.new()
	_shop_card_box.add_theme_constant_override("separation", 12)
	card2.add_child(_shop_card_box)
	_show_item(shop_pick)


func _shop_section(cat: String) -> Control:
	## The All page's heading over one category's cards: its chip icon and
	## name, and for Consumables a short line on where they go.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.set_meta("shop_section", cat)
	var name := String(ClassDefs.CAT_NAMES.get(cat, cat.capitalize())).to_upper()
	row.add_child(Icons.with_icon(String(CAT_ICONS.get(cat, "pack")), UiKit.heading(name, 15, UiKit.INK_MUTED), 18))
	if CAT_NOTE.has(cat):
		var note := UiKit.label(String(CAT_NOTE[cat]) % Inputs.key_name("pocket_4"), 13, UiKit.INK_MUTED)
		note.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(note)
	var rule := HSeparator.new()   # (a pencil rule out to the edge)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.modulate = Color(1, 1, 1, 0.5)
	row.add_child(rule)
	return row


func _describe(id: String) -> String:
	## An item's text, with this match's own rules where they change it.
	var text := ClassDefs.describe(id)
	if id == "jam":
		var now: PackedStringArray = []
		for d: Dictionary in Rulez.DEFS:
			var rule := String(d["id"])
			if rule.begins_with("jam_") and rule != "jam_cheap" and not Rulez.eq(m.rulez[rule], d["def"]):
				now.append("%s: %s" % [d["name"], Rulez.label(rule, m.rulez[rule])])
		if not now.is_empty():
			text += " This match: %s." % ", ".join(now)
	return text


static func first_sentence(text: String) -> String:
	## The footer's one plain sentence.
	var i := text.find(". ")
	if i >= 0 and i < 32:
		i = text.find(". ", i + 2)   # (a short flavour line first: take the next sentence with it)
	return text if i < 0 else text.substr(0, i + 1)


func _show_item(id: String) -> void:
	## Fills the footer: icon, name, one sentence, the details, BUY.
	if _shop_card_box == null or not is_instance_valid(_shop_card_box):
		return
	for c in _shop_card_box.get_children():
		_shop_card_box.remove_child(c)
		c.queue_free()
	if id == "":
		return
	var item: Dictionary = ClassDefs.shop_item(id)
	var ic := Icons.rect(id, 44)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shop_card_box.add_child(ic)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(120, 0)
	text.add_child(UiKit.heading(_card_name(String(item["name"])), 20))
	var desc := UiKit.label(first_sentence(_describe(id)), 15, UiKit.INK)
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.custom_minimum_size = Vector2(40, 0)
	desc.tooltip_text = _describe(id)
	text.add_child(desc)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 6)
	var dest := PlayerController.destination(id)
	if dest != "":
		# where it goes when you buy it: an ink arrow, then "[4] Gizmos"
		var badge := HBoxContainer.new()
		badge.add_theme_constant_override("separation", 6)
		badge.set_meta("destination", dest)
		badge.tooltip_text = "Where it goes when you buy it"
		var arrow := UiKit._texture(UiKit.tex("arrow_right.png"), Vector2(21, 14))
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(arrow)
		var role := PlayerController.role_of(id)   # (a consumable lands in the Gizmos pocket: its icon)
		badge.add_child(Icons.rect(String(POCKET_ICON[role]) if role != "" else String(CAT_ICONS.get(PlayerController.shop_category(id), "pack")), 18))
		badge.add_child(UiKit.heading(dest.trim_prefix("-> "), 16))
		low.add_child(badge)
		low.add_child(UiKit.label(" • ", 14, UiKit.INK_MUTED))
	_shop_detail = UiKit.label("", 14, UiKit.INK_MUTED)   # price, bundle, owned, balance after (kept live)
	_shop_detail.clip_text = true
	_shop_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_shop_detail.custom_minimum_size = Vector2(40, 0)
	_shop_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(_shop_detail)
	text.add_child(low)
	_shop_card_box.add_child(text)
	var buy := _green(UiKit.button(_buy_text(id), _buy.bind(id), Vector2(240, 58)))
	_buy_button = buy
	_buy_id = id
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shop_card_box.add_child(buy)


static func _green(b: Button) -> Button:
	## The one green rubber-stamp action (BUY).
	return UiKit.stamp(b, 21)


func _shop_row(id: String) -> void:
	## A card picked: it shows in the footer (picking it again buys it, so
	## a controller can shop without leaving the grid).
	if shop_pick == id:
		_buy(id)
	shop_pick = id
	for k: String in _shop_rows:
		for b: Button in _shop_rows[k]:
			b.set_pressed_no_signal(k == id)
	_show_item(id)


func _shop_page(page: String) -> void:
	## A category chip picked.
	if page == shop_page and _dialog_kind == "workshop":
		(_shop_tabs[page] as Button).set_pressed_no_signal(true)
		return
	shop_page = page
	open_dialog("workshop")
	if _shop_tabs.has(page):
		(_shop_tabs[page] as Button).grab_focus()


func _fill_stash(right: VBoxContainer) -> void:
	## One click: Deposit Half / Deposit All Materials. Or pick a resource
	## and an amount, then put it in or take it out.
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 10)
	quick.alignment = BoxContainer.ALIGNMENT_CENTER
	var half := UiKit.stamp(UiKit.button("Deposit Half", deposit_materials.bind(0.5), Vector2(250, 54)), 19)
	quick.add_child(half)
	quick.add_child(UiKit.stamp(UiKit.button("Deposit All Materials", deposit_materials.bind(1.0), Vector2(300, 54)), 19))
	right.add_child(quick)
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
		row.custom_minimum_size = Vector2(0, 44)
		row.set_meta("stash_key", key)
		row.pressed.connect(_pick_stash.bind(key))
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(Icons.rect(key, 28))
		var lbl := UiKit.label("", 17)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stash_labels[key] = lbl
		h.add_child(lbl)
		row.add_child(h)
		list.add_child(row)
		_stash_rows[key] = row
	_focus_pick = half
	# the one transfer control
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("graph", 14, 8))
	right.add_child(card)
	var ctl_row := HBoxContainer.new()
	ctl_row.add_theme_constant_override("separation", 10)
	ctl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(ctl_row)
	ctl_row.add_child(UiKit.label("Amount", 17))
	_stash_amount_buttons.clear()
	for amt: int in [1, 10, 9999]:
		var ab := UiKit.button("All" if amt == 9999 else str(amt), _pick_stash_amount.bind(amt), Vector2(70, 42))
		ab.toggle_mode = true
		ab.button_pressed = amt == _stash_amount
		ctl_row.add_child(ab)
		_stash_amount_buttons[amt] = ab
	ctl_row.add_child(VSeparator.new())
	ctl_row.add_child(UiKit.button("Put in stash", func() -> void: _stash(_stash_pick, _stash_amount), Vector2(180, 44)))
	ctl_row.add_child(UiKit.button("Take out", func() -> void: _stash(_stash_pick, -_stash_amount), Vector2(150, 44)))


func deposit_materials(share: float) -> void:
	## Team Stash one-clicks: half (rounded up) or all of every material you
	## carry goes in (scrap stays yours - the Put control moves scrap).
	var moved: Array[String] = []
	for key: String in Config.STASH_KEYS:
		if key == "scrap":
			continue
		var have := int(rat.mats.get(key, 0))
		var n := have if share >= 1.0 else ceili(have * share)
		if n <= 0:
			continue
		if m.stash_move(rat, key, n) == "":
			moved.append("%d %s" % [n, key])
	_say(("Put in the stash: " + ", ".join(moved) + ".") if not moved.is_empty() else "No materials to put in.", moved.is_empty())


func _pick_stash(key: String) -> void:
	_stash_pick = key
	for k: String in _stash_rows:
		(_stash_rows[k] as Button).set_pressed_no_signal(k == key)


func _pick_stash_amount(amount: int) -> void:
	_stash_amount = amount
	for k: int in _stash_amount_buttons:
		(_stash_amount_buttons[k] as Button).set_pressed_no_signal(k == amount)


var _class_shown := ""   # the class the CLASS tab was drawn for


func _fill_classes(right: VBoxContainer) -> void:
	## Four class cards side by side: portrait, name, what it's built for, its
	## abilities, its starting kit (Icons.kit_strip), and a button to become it.
	_class_shown = rat.class_id
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(cards)
	for id: String in ClassDefs.ORDER:
		var cls: Dictionary = ClassDefs.CLASSES[id]
		var mine := id == rat.class_id
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.well(12))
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
		# (the line is on every card, blank on most, so the four buttons line up)
		var tag := UiKit.label("your class" if mine else ("next, at base" if id == rat.next_class else ""), 14, UiKit.AMBER)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.custom_minimum_size.y = 20
		col.add_child(tag)
		# (the button sits under the name: a long blurb below can never push it off the card)
		var queued := id == rat.next_class
		var b := UiKit.button(("Current" if rat.next_class == "" else "Keep this class") if mine else ("Picked" if queued else ("Become" if _at_base() else "Switch at base")), _change_class.bind(id), Vector2(0, 44))
		if not mine and not queued:
			UiKit.primary(b, 20)
		b.disabled = (mine and rat.next_class == "") or queued
		col.add_child(b)
		if _focus_pick == null and not mine:
			_focus_pick = b
		col.add_child(HSeparator.new())
		for stat: Array in [["Speed", "x%.2f" % float(cls["speed"])], ["Stamina", "%d" % int(cls["stamina"])], ["Carries", "%d cheese" % int(cls["carry"])]]:
			var sr := HBoxContainer.new()
			var k := UiKit.label(String(stat[0]), 15, UiKit.INK_MUTED)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sr.add_child(k)
			sr.add_child(UiKit.label(String(stat[1]), 15, UiKit.AMBER))
			col.add_child(sr)
		col.add_child(HSeparator.new())
		for ab: Array in cls["abilities"]:
			col.add_child(Icons.with_icon(String(ab[0]), UiKit.label(String(ab[1]), 15), 22))
		if not (cls["kit"] as Dictionary).is_empty():
			col.add_child(UiKit.label("Starts with", 14, UiKit.INK_MUTED))
			col.add_child(Icons.kit_strip(id, 20.0))
		var blurb := UiKit.wrapped(String(cls["blurb"]), 14, UiKit.INK_MUTED)
		blurb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(blurb)


func _owned(item: Dictionary) -> int:
	match String(item["kind"]):
		"gadget": return int(rat.gadgets.get(item["id"], 0))
		"gear": return 1 if rat.gear == item["id"] else 0
		"upgrade": return rat.up(String(item["id"]))   # (the tier bought)
	return int(rat.mats.get(item["id"], 0))


func _stash(key: String, amount: int) -> void:
	var err := m.stash_move(rat, key, amount)
	if err != "":
		_say(err, true)


func _price_text(id: String) -> String:
	## A workshop row's price: what checkout would charge right now.
	if _maxed(id):
		return "max"
	var cost := m.buy_quote(rat, id).cost
	return "free" if cost == 0 else str(cost)


func _maxed(id: String) -> bool:
	## A tool upgrade with every tier bought.
	return ClassDefs.UPGRADES.has(id) and rat.up(id) >= ClassDefs.tiers_of(id)


func _buy_text(id: String) -> String:
	## "BUY — 8 SCRAP", or "BUY 1 — 2 SCRAP" when only part of a bundle fits.
	if Sandbox.is_entry(id):
		return "TAKE - FREE" if String(ClassDefs.shop_item(id)["do"]) == "give" else "TAKE IN HAND"
	var q := m.buy_quote(rat, id)
	if _maxed(id):
		return "FULLY UPGRADED"
	var qty := q.qty
	var cost := q.cost
	var head := "BUY %d" % qty if qty > 0 and qty < int(ClassDefs.shop_item(id).get("qty", 1)) else "BUY"
	return "%s — %s" % [head, "FREE" if cost == 0 else "%d SCRAP" % cost]


func shop_detail(id: String) -> String:
	## Under the picked item: what it costs, how many come, how many you own,
	## and what you'd have left.
	var item := ClassDefs.shop_item(id)
	if item.is_empty():
		return ""
	if Sandbox.is_entry(id):
		return "Free Build only  -  free, as many as you like  -  held as the Sandbox Stamp in Tools (%s)" % Inputs.key_name("pocket_1")
	var q := m.buy_quote(rat, id)
	var bundle := maxi(1, int(item.get("qty", 1)))
	var have := m.menagerie.available(rat)
	var parts: Array[String] = []
	parts.append("free" if q.cost == 0 else "%d scrap" % q.cost)
	if bundle > 1:
		parts.append("bundle of %d" % bundle)
	if String(item["kind"]) == "upgrade":
		var tier := rat.up(id)
		var tiers := ClassDefs.tiers_of(id)
		parts.append("bought" if tier >= tiers and tiers == 1 else "tier %d of %d" % [tier, tiers] if tier < tiers else "fully upgraded")
	else:
		parts.append("you own %s" % ("unlimited" if m.unlimited() else str(_owned(item))))
	if not m.unlimited():
		parts.append("%d -> %d scrap after" % [have, have - q.cost] if have >= q.cost else "you have %d scrap" % have)
	if ctl != null and ctl.is_starred(id):
		parts.insert(1, "starred: in Favorites (%s)" % Inputs.key_name("pocket_2"))   # (early: the line is clipped at its end)
	return "  -  ".join(parts)


func _buy(item_id: String) -> void:
	## Buying says where it went: "Spring in slot 3. 6 scrap left", or, with
	## its pair full, "Spring added to Pack" and an Assign button. Gear goes
	## on at once; shortcuts the player set stay as they are.
	var item := ClassDefs.shop_item(item_id)
	if Sandbox.is_entry(item_id) and String(item["do"]) != "give":
		# (nothing to buy: the Sandbox Stamp now holds it, and the Stamp is in hand)
		ctl.sandbox_pick = item_id
		ctl.hold(Sandbox.HAND)
		_sync_belt()
		_say("%s on your Sandbox Stamp, in your Tools pocket (%s): %s %ss it where you aim." % [item["name"],
			Inputs.key_name("pocket_1"), Inputs.key_name("place"), String(item["verb"]).to_lower()], false)
		return
	var q := m.buy_quote(rat, item_id)
	var before := m.menagerie.available(rat)
	var tier_was := rat.up(item_id)   # (online, the new tier arrives with the next snapshot)
	var err := q.why if m.remote != null else ""   # (online try_buy only asks: the answer would come too late to say "bought")
	if err == "":
		err = m.try_buy(rat, item_id)
	if err != "":
		_say(err, true)
		return
	var left := "" if m.unlimited() else " %d scrap left." % maxi(0, before - q.cost)
	var nm := String(ClassDefs.GADGET_NAME.get(item_id, item["name"]))
	var qty := "%s x%d" % [nm, q.qty] if q.qty > 1 else nm
	if String(item["kind"]) == "gadget" and PlayerController.pocket_of(item_id) >= 0:
		var was := ctl.is_starred(item_id)
		var at := ctl.place_new(item_id, true)
		_sync_belt()
		_sync_stars()
		var star := " Starred: it's in Favorites (%s) too." % Inputs.key_name("pocket_2") if ctl.is_starred(item_id) and not was else ""
		_say("%s in your %s pocket (%s).%s%s" % [qty, PlayerController.POCKET_NAME[PlayerController.POCKETS[at]],
			Inputs.key_name("pocket_%d" % (at + 1)), left, star], false)
	elif String(item["kind"]) == "upgrade":
		if ClassDefs.tiers_of(item_id) == 1:
			_say("Bought the %s - your %s are upgraded.%s" % [item["name"], ClassDefs.UPGRADES[item_id], left], false)
		else:
			_say("%s tier %d of %d - your %s is stronger.%s" % [item["name"], tier_was + 1, ClassDefs.tiers_of(item_id),
				ClassDefs.UPGRADES[item_id], left], false)
	elif String(item["kind"]) == "gear":
		var how := "takes them in hand to grab and throw" if item_id == "gloves" else "uses it"
		_say("Now wearing the %s - it's on your Gear badge, %s %s.%s" % [nm, Inputs.key_name("gear"), how, left], false)
	else:
		_say("Bought %s.%s" % [qty, left], false)


func _at_base() -> bool:
	return m.free_mode or m.in_base(rat)


func _change_class(id: String) -> void:
	## At base: now. Away from base: queued until you're home (Match.try_change_class).
	var later := id != rat.class_id and not _at_base()
	var keep := id == rat.class_id and rat.next_class != ""
	var err := ""
	if m.remote != null and id != rat.class_id and not later and rat.class_cd > 0.0 and not m.free_mode:
		err = "You can switch class again in %d s" % ceili(rat.class_cd)   # (online the server's "no" would come after "You are now...")
	if err == "":
		err = m.try_change_class(rat, id)
	if err == "" and m.remote != null:
		rat.next_class = id if later else ("" if keep else rat.next_class)   # (show it now; the server's snapshot agrees)
	if err == "" and _dialog_kind == "class" and (m.remote == null or later or keep):
		open_dialog("class")   # (show the new "your class" / the queued pick)
	var cname := String(ClassDefs.CLASSES[id]["name"])
	var said := "You are now a %s. %s" % [cname, ClassDefs.CLASSES[id]["blurb"]]
	if later:
		said = "You'll become a %s when you're next at base. In a hurry? Esc > Respawn at base." % cname
	elif keep:
		said = "Staying a %s." % cname
	_say(err if err != "" else said, err != "")


func _say(text: String, is_error: bool) -> void:
	if _dialog_notice != null:
		_dialog_notice.text = text
		_dialog_notice.add_theme_color_override("font_color", UiKit.STICKER.darkened(0.25) if is_error else UiKit.STAMP.darkened(0.2))


func _fill_colors(v: VBoxContainer) -> void:
	## Solid colours and see-through glass in their own groups, and a preview
	## of the block you'd place.
	_dialog_header(v, "Paint Pots", Inputs.key_name("tool_config"))
	var how := "Pick a colour, then flip your Blocks pocket to Painted block (or pick it in Manage Pockets, %s) and place painted blocks with %s (one dirt each, or stone when you have no dirt). The Chisel adds painted microvoxels; the Colour Brush repaints." % [
		Inputs.key_name("inventory"), Inputs.key_name("place")]
	v.add_child(UiKit.wrapped(how, 15, UiKit.INK_MUTED))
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
			b.add_theme_stylebox_override("hover", UiKit.box(col.lightened(0.15), UiKit.AMBER, 8, 4, 4))
			b.add_theme_stylebox_override("pressed", UiKit.box(col.darkened(0.15), UiKit.AMBER, 8, 5, 4))
			b.pressed.connect(pick_color.bind(k))
			b.mouse_entered.connect(_preview_color.bind(k))   # (the preview follows the pointer / focus)
			b.focus_entered.connect(_preview_color.bind(k))
			grid.add_child(b)
	# the preview
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.well(16))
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
	_swatch_name = UiKit.label("", 20, UiKit.INK)
	_swatch_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_swatch_name)
	_swatch_kind = UiKit.label("", 15, UiKit.AMBER)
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
	if ctl.tool == PlayerController.Tool.CHISEL:
		ctl.selected_mat = ClassDefs.MATS.size()   # (the Chisel adds paint, not dirt)
	if ctl.tool != PlayerController.Tool.BRUSH and ctl.tool != PlayerController.Tool.CHISEL:
		ctl.select("blocks", "paint")      # (blocks: switch to painted blocks; brush and chisel keep going)
	close_dialog()   # (the hand note "Colour: X" says it: no toast)


func _fill_inventory(v: VBoxContainer) -> void:
	## Manage Pockets (I; on a controller, from the Workshop): everything this
	## rat has, pocket by pocket, then the gear, abilities and resources; an
	## inspector for the entry under the mouse / focus; and the four pockets
	## as they are now. A click (A) on an entry makes it its pocket's item
	## and takes that pocket in hand. Never needed: new things sort
	## themselves, and Q / E flip in play.
	_dialog_header(v, "Manage Pockets", Inputs.key_name("inventory"))
	_pack_tiles.clear()
	_star_buttons.clear()
	_shop_tabs.clear()
	# the category chips: the Workshop's, less Gear (it has its own badge)
	if not (["all"] + PACK_CATS).has(pack_page):
		pack_page = "all"
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 2)
	for page: String in ["all"] + PACK_CATS:
		var cb := UiKit.button(String(ClassDefs.CAT_NAMES[page]), _pack_page.bind(page), Vector2(0, 36))
		_tab_icon(cb, page)
		UiKit.tab_button(cb, "manila", page == pack_page)
		cb.add_theme_font_size_override("font_size", 17)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggle_mode = true
		cb.button_pressed = page == pack_page
		cb.set_meta("pack_page", page)
		_shop_tabs[page] = cb
		chips.add_child(cb)
	v.add_child(chips)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var well := _inset()
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(well)
	var sc := UiKit.scroll(214)
	var list: VBoxContainer = sc[1]
	list.add_theme_constant_override("separation", 2)
	well.add_child(sc[0])
	var first: Control = null
	for sec: Array in ctl.pack_sections():
		var entries: Array = sec[1]
		if pack_page != "all" and String(sec[0]) != String(ClassDefs.CAT_NAMES[pack_page]):
			continue
		var head := UiKit.heading(_pack_section_name(String(sec[0])) + ("  (empty)" if entries.is_empty() else ""), 16, UiKit.INK_MUTED)
		list.add_child(head)
		if entries.is_empty():
			continue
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
	# the inspector: the entry under the mouse / focus
	var insp := PanelContainer.new()   # (a manila card, paperclipped on)
	insp.add_theme_stylebox_override("panel", UiKit.paper("manila", 18, 16))
	insp.custom_minimum_size = Vector2(300, 0)
	UiKit.deco(insp, "paperclip.png", Vector2(1.0, 0.0), Vector2(18, 56), 8.0, Vector2(-24, 6))
	body.add_child(insp)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	insp.add_child(iv)
	_pack_name = UiKit.heading("", 22)
	iv.add_child(_pack_name)
	_pack_info = UiKit.wrapped("", 15, UiKit.INK)
	_pack_info.custom_minimum_size = Vector2(280, 0)
	_pack_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iv.add_child(_pack_info)
	_pack_how = UiKit.wrapped("", 14, UiKit.INK_MUTED)
	_pack_how.custom_minimum_size = Vector2(280, 0)
	iv.add_child(_pack_how)
	# the pockets as they are now (they change as you pick)
	var tray := PanelContainer.new()   # (on a strip of graph paper)
	tray.add_theme_stylebox_override("panel", UiKit.paper("graph", 22, 6))
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tray)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 22)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	tray.add_child(strip)
	_pack_bar.clear()
	for p in PlayerController.POCKETS.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		var cap := UiKit.heading("%d  %s" % [p + 1, PlayerController.POCKET_NAME[PlayerController.POCKETS[p]]], 14, UiKit.INK_MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(cap)
		var s := _slot("", "")
		s.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		s.set_meta("role", PlayerController.POCKETS[p])
		col.add_child(s)
		strip.add_child(col)
		_pack_bar.append(s)
	_pack_refresh()


func _pack_section_name(title: String) -> String:
	## "4  Gizmos", "4  Consumables": a Pack section with the key of the pocket it fills.
	var pocket := "gizmos" if title == "Consumables" else ""
	for p: String in PlayerController.POCKET_NAME:
		if PlayerController.POCKET_NAME[p] == title:
			pocket = p
	if pocket == "" or Inputs.using_pad:
		return title
	return "%s  %s" % [Inputs.key_name("pocket_%d" % (PlayerController.POCKETS.find(pocket) + 1)), title]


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
	ic.texture_filter = Icons.filter(ic.texture)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ic)
	var nl := UiKit.heading(ctl.short_name(it), 13)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size = Vector2(90, 0)
	col.add_child(nl)
	var cl := UiKit.label(_item_count(it), 12, UiKit.INK_MUTED)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cl)
	b.add_child(col)
	b.set_meta("where", UiKit.heading("", 13, UiKit.AMBER))   # (a mark on each pocket's own item)
	var where := b.get_meta("where") as Label
	where.position = Vector2(4, 1)
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(where)
	if not ctl.has_entry(it):
		ic.modulate = Color(0.55, 0.55, 0.55, 0.85)
	b.mouse_entered.connect(_pack_point.bind(it))
	b.focus_entered.connect(_pack_point.bind(it))
	b.pressed.connect(pack_choose.bind(it))
	b.set_meta("pack_item", it)
	if PlayerController.can_star(it):
		b.gui_input.connect(_star_click.bind(it))
		_add_star(b, it)
	return b


func _pack_page(page: String) -> void:
	## A Pack category chip picked.
	if page == pack_page and _dialog_kind == "inventory":
		(_shop_tabs[page] as Button).set_pressed_no_signal(true)
		return
	pack_page = page
	open_dialog("inventory")
	if _shop_tabs.has(page):
		(_shop_tabs[page] as Button).grab_focus()


# -------- stars: Favorites (pocket 2), from the Workshop and the Pack

func _add_star(card: Control, id: String) -> void:
	## The star in a card's corner: gold when starred, a faint outline when
	## not. Clicking it (or right-clicking the card, or Y) flips it.
	if not PlayerController.can_star(id):
		return
	var sb := TextureButton.new()
	sb.ignore_texture_size = true
	sb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	sb.custom_minimum_size = Vector2(22, 22)
	sb.size = Vector2(22, 22)
	sb.focus_mode = Control.FOCUS_NONE
	sb.set_meta("star_for", id)
	sb.pressed.connect(toggle_star.bind(id))
	card.add_child(sb)
	sb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sb.offset_left = -25
	sb.offset_right = -3
	sb.offset_top = 3
	sb.offset_bottom = 25
	if not _star_buttons.has(id):
		_star_buttons[id] = []
	(_star_buttons[id] as Array).append(sb)
	_style_star(sb, id)


func _style_star(sb: TextureButton, id: String) -> void:
	## A gold star sticker when starred, an empty ink outline when not.
	var on := ctl != null and ctl.is_starred(id)
	sb.texture_normal = UiKit.tex("star_gold.png" if on else "star_outline.png")
	sb.modulate = Color(1, 1, 1, 1) if on else Color(1, 1, 1, 0.7)
	sb.tooltip_text = ("Starred: also in Favorites (%s). Click to unstar." if on
		else "Star it: it also shows in Favorites (%s).") % Inputs.key_name("pocket_2")


func _sync_stars() -> void:
	for id: String in _star_buttons:
		for sb: TextureButton in _star_buttons[id]:
			if is_instance_valid(sb):
				_style_star(sb, id)


func _star_click(event: InputEvent, id: String) -> void:
	## A right click on a card or tile stars it.
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		toggle_star(id)
		get_viewport().set_input_as_handled()


func toggle_star(id: String) -> void:
	## Star / unstar an item: it shows in Favorites (pocket 2) as well as its
	## own pocket. Saved per class.
	if ctl == null or not PlayerController.can_star(id):
		return
	ctl.toggle_star(id)
	# (no toast: the star button shows it, and a toast would sit under the dialog)
	_sync_stars()
	_sync_belt()
	if _dialog_kind == "workshop" and _shop_detail != null and is_instance_valid(_shop_detail):
		_shop_detail.text = shop_detail(_buy_id)
	_pack_refresh()


func star_focused() -> bool:
	## Y on a controller in the Workshop or the Pack: star what's focused
	## (or the Workshop's picked item). false = nothing to star.
	var f := get_viewport().gui_get_focus_owner()
	var id := ""
	if f != null and f.has_meta("pack_item"):
		id = String(f.get_meta("pack_item"))
	elif f != null and f.has_meta("shop_item"):
		id = String(f.get_meta("shop_item"))
	elif _dialog_kind == "inventory":
		id = _pack_hl
	elif _dialog_kind == "workshop":
		id = shop_pick
	if not PlayerController.can_star(id):
		return false
	toggle_star(id)
	return true


func _pack_point(it: String) -> void:
	if it != _pack_hl:
		_pack_error = ""   # (that was about the last one)
	_pack_hl = it
	if _pack_tiles.has(it) and Inputs.pad_active and get_viewport().gui_get_focus_owner() != _pack_tiles[it]:
		(_pack_tiles[it] as Button).grab_focus()
	_pack_refresh()


func pack_choose(it: String) -> void:
	## A click (A) on an entry: it becomes its pocket's item, that pocket in hand.
	_pack_hl = it
	var why := ctl.set_pick(it)
	if why != "":
		_pack_error = why   # (the Pack's own info line shows it: a toast would sit unseen under the dialog)
	else:
		_pack_error = ""
	_pack_refresh()
	_sync_belt()


func _pack_refresh() -> void:
	if _dialog_kind != "inventory" or _pack_info == null or not is_instance_valid(_pack_info):
		return
	for p in _pack_bar.size():
		_fill_slot(_pack_bar[p], "", ctl.pocket_item(p), p == ctl.sel and ctl.hand == "")
	for it: String in _pack_tiles:
		var p := PlayerController.pocket_of(it)
		var wl := (_pack_tiles[it] as Button).get_meta("where") as Label
		wl.text = str(p + 1) if p >= 0 and ctl.pocket_item(p) == it else ""
	if Inputs.using_pad:
		_pack_how.text = "%s: make it the pocket's item   %s: star\n%s / %s: tabs   %s: back" % [Inputs.button_name(JOY_BUTTON_A),
			Inputs.button_name(JOY_BUTTON_Y), Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next"), Inputs.back_name()]
	else:
		_pack_how.text = "Click: make it the pocket's item   Right-click / star: Favorites\nIn play, %s / %s flip a pocket   Esc: back" % [
			Inputs.key_name("pocket_flip_prev"), Inputs.key_name("pocket_flip_next")]
	if _pack_hl == "":
		_pack_name.text = "Pockets"
		_pack_info.text = "Everything you own sorts itself into four pockets. Point at something to see where it goes."
		return
	_pack_name.text = ctl.item_name(_pack_hl)
	var lines: Array[String] = []
	var p := PlayerController.pocket_of(_pack_hl)
	if _pack_hl == "scrap":
		lines.append("Your scrap: %s. Spend it at the Workshop (%s)." % ["unlimited" if m.unlimited() else str(rat.scrap), Inputs.key_name("workshop")])
	elif _pack_hl == "cheese":
		lines.append("Carried: %s. %s drops one (aim at a teammate to pass it)." % [_item_count("cheese"), Inputs.key_name("drop_cheese")])
	elif _pack_hl.begins_with("ability_"):
		var k := int(_pack_hl.substr(8))
		lines.append("Class ability: %s fires it." % Inputs.key_name("quick_ability_%d" % k))
	elif ClassDefs.GEAR.has(_pack_hl):
		lines.append("Worn - it has its own badge, beside the ability.")
		if _pack_hl == "gloves":
			lines.append("%s takes them in hand: %s grabs a teammate, lit TNT or a wind-up (or yanks loose cheese), hold it to throw." % [Inputs.key_name("gear"), Inputs.key_name("place")])
		elif _pack_hl == "glider":
			lines.append("%s switches it OPEN (every fall glides) or CLOSED (an ordinary fall)." % Inputs.key_name("gear"))
		else:
			lines.append("%s uses it." % Inputs.key_name("gear"))
	elif p >= 0:
		var cnt := _item_count(_pack_hl)
		if cnt != "":
			lines.append("Have: %s" % cnt)
		lines.append("%s pocket (%s)" % [PlayerController.POCKET_NAME[PlayerController.POCKETS[p]], Inputs.key_name("pocket_%d" % (p + 1))])
		lines.append("It's the pocket's item" if ctl.pocket_item(p) == _pack_hl else "Click to make it the pocket's item")
		lines.append("Starred: also in Favorites (%s)" % Inputs.key_name("pocket_2") if ctl.is_starred(_pack_hl)
			else "Star it to keep it in Favorites (%s) too" % Inputs.key_name("pocket_2"))
	if _pack_error != "":
		lines.append(_pack_error)
	_pack_info.text = "\n".join(lines)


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
		var il := UiKit.heading(info, 16)
		il.name = "MatchInfo"
		row.add_child(il)
		v.add_child(plate)
	pause_page = ""
	_pause_tabs.clear()
	var tabs := HBoxContainer.new()   # (the folder's coloured index tabs)
	tabs.alignment = BoxContainer.ALIGNMENT_BEGIN
	tabs.add_theme_constant_override("separation", -2)
	var ti := 0
	for page: String in PAUSE_PAGES:
		var b := UiKit.button(String(PAUSE_PAGES[page]), show_pause_page.bind(page), Vector2(150, 40))
		UiKit.tab_button(b, String(UiKit.TAB_COLORS[(ti + 1) % UiKit.TAB_COLORS.size()]))
		b.add_theme_font_size_override("font_size", 17)
		ti += 1
		b.toggle_mode = true
		b.set_meta("pause_tab", page)
		_pause_tabs[page] = b
		tabs.add_child(b)
	v.add_child(tabs)
	# (on a controller the bumpers that switch pages; the line is there either way, so the folder never moves)
	var hint := UiKit.label("%s / %s switch pages" % [Inputs.pad_name("pocket_prev"), Inputs.pad_name("pocket_next")] if Inputs.using_pad else "", 14, UiKit.INK_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.y = 20
	v.add_child(hint)
	var folder := PanelContainer.new()   # (the pages: a manila folder under the tabs)
	folder.add_theme_stylebox_override("panel", UiKit.paper("manila", 16, 12))
	folder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(folder)
	var sc := UiKit.scroll(330)
	(sc[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_body = sc[1]
	_pause_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	folder.add_child(sc[0])
	show_pause_page(_pause_last)   # (it opens on the page you used last, so it's never blank)
	# things a keyboard does with a key of their own, as buttons for a controller
	var acts := HFlowContainer.new()   # (wraps to a second line when a match has many of them)
	acts.alignment = FlowContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("h_separation", 10)
	acts.add_theme_constant_override("v_separation", 8)
	if m.lobby and not m.replica and m.lobby_left < 0.0:
		acts.add_child(UiKit.deeper(UiKit.button("Start the match", func() -> void:
			close_dialog()
			start_requested.emit(), Vector2(170, 40))))
	if m.lobby and AdminTools.can_set_rulez(m, rat) and (m.replica or m.lobby_left < 0.0):
		var rz := UiKit.deeper(UiKit.button("Rulez", open_rulez, Vector2(120, 40)))
		rz.name = "LobbyRulezButton"
		acts.add_child(rz)
	if not m.lobby and not m.free_mode:
		var cb := Icons.on_button(UiKit.deeper(UiKit.button("Change class", open_dialog.bind("class"), Vector2(170, 40))), "helmet")
		cb.name = "ChangeClass"
		acts.add_child(cb)
	if not m.lobby:
		var respawn := UiKit.button("Respawn at base", func() -> void: pass, Vector2(170, 40))
		respawn.pressed.connect(pause_respawn.bind(respawn))
		acts.add_child(respawn)
	if m.menagerie.on and not m.menagerie.night and not m.setup_phase.active:
		acts.add_child(UiKit.button("Ready for night", func() -> void:
			var why := m.menagerie.vote_ready(rat)
			close_dialog()
			if why != "":
				_say_note(why), Vector2(170, 40)))
	if bool(rat.cls["fly"]):
		acts.add_child(UiKit.button("Flight on / off", func() -> void:
			rat.flying = not rat.flying
			close_dialog()
			_say_note(ctl.flight_note()), Vector2(170, 40)))
	acts.add_child(UiKit.deeper(UiKit.button("Spectate", open_dialog.bind("spectate"), Vector2(150, 40))))
	if SteamLink.can_invite():
		var inv := Icons.on_button(UiKit.deeper(UiKit.button("Invite friends", open_dialog.bind("invite"), Vector2(190, 40))), "squeaker")
		inv.name = "InviteFriends"
		acts.add_child(inv)
	if AdminTools.is_admin(m, rat) or AdminTools.can_login(m):
		acts.add_child(UiKit.deeper(UiKit.button("Admin", open_dialog.bind("admin"), Vector2(120, 40))))
	if DebugTools.can(m, rat):
		var db := UiKit.deeper(UiKit.button("Debug", open_dialog.bind("debug"), Vector2(120, 40)))
		db.name = "DebugMenu"
		acts.add_child(db)
	if m.settings.has("editor") and not m.free_mode:
		var back := Icons.on_button(UiKit.deeper(UiKit.button("Back to the editor", back_to_editor, Vector2(210, 40))), "hammer")
		back.name = "BackToEditor"
		acts.add_child(back)
	if m.free_mode and not m.lobby:
		var ed := Icons.on_button(UiKit.deeper(UiKit.button("Level editor", open_dialog.bind("editor"), Vector2(170, 40))), "hammer")
		ed.name = "LevelEditorButton"
		acts.add_child(ed)
		if not m.replica:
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
	h.add_child(UiKit.sticker(UiKit.button("Quit to menu", _exit, Vector2(180, 44))))
	if not OS.has_feature("web"):   # (a browser tab has no desktop to quit to)
		var quit := UiKit.sticker(UiKit.button("Quit game", func() -> void: pass, Vector2(180, 44)))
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
			var l := UiKit.label("Pick a page above for the settings and help.", 16, UiKit.INK_MUTED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_pause_body.add_child(l)
		"help":
			_pause_body.add_child(HelpView.build(330.0))   # (it fills the folder; its topics and text scroll by themselves)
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
	if m.menagerie.downed.has(rat.id):
		_say_note("Knocked out: you're already on your way back to the colony.")
		return
	m.respawn(rat)
	_say_note("Back at base. Your cheese and materials stayed behind.")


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
	if m.setup_phase.active:
		_push_toast("Export after GO: the Setup wall would be saved with it", UiKit.AMBER)
		return ""
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := "%s/%s_%s.bwmap" % [VoxelWorld.MAPS_DIR, "freebuild" if m.free_mode else "map", stamp]
	var ok := m.world.save_to(path, m.save_extra())
	if ok and OS.has_feature("web"):
		# a browser keeps its files out of sight: hand the map over as a download too
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(path), path.get_file(), "application/octet-stream")
		_push_toast("Exported %s - it's in your downloads, and under My Maps when you set up a game" % path.get_file(), UiKit.AMBER)
		return path
	_push_toast(("Exported %s - pick it under My Maps when you set up a game" % path.get_file()) if ok else "Export failed - see the log", UiKit.AMBER)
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
	r.to_editor.connect(back_to_editor)
	r.first_match.connect(func() -> void: first_match_requested.emit())
	for c in _root.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false   # the hotbar, score and the rest: the results screen replaces them
	_root.add_child(r)
	_dialog = r
	results = r
	r.first_button().grab_focus()
