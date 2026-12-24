class_name MainMenu
extends Control
## Title screen: mode select, match setup (team, class, goal, bots), settings, help.

signal start_requested(settings: Dictionary)

const HELP := """CONTROLS  Along the bottom: your 4 Smart Pockets - 1 Tools (Bonk, the Tinker Wrench that turns placed gizmos in every mode, and the Pump Gun in the Menagerie), 2 Favorites (everything you starred), 3 Blocks (blocks plus the Chisel, Pantograph and Colour Brush), 4 Gizmos (springs, ladders, traps, TNT, decoys, stashes, siege machines, sentries). Everything you buy or pick up sorts itself into its pocket (and becomes the pocket's item when the pocket was empty). Star anything in Manage Pockets or the Workshop (the star in a card's corner, a right click, or Y) and it shows in Favorites too. 1-4 pick a pocket (LB / RB or the mouse wheel step between them); Q / E (D-pad Left / Right), or the pocket's number again, flip to the previous / next thing inside it - stacked card edges show when a pocket holds more than one. Under the pockets: what's in hand and what each mouse button does with it. On the right two round badges: your class ability (T, D-pad Up; X / D-pad Down fires the second) and your worn GEAR: Tab (X on a controller, unless the crosshair is right on a machine) uses it - a Jetpack burst, the Shield, Bubble Shoes on / off, the Paper Airplane open / closed, a mushroom - or takes the Grapple Gloves in hand, so right mouse grabs and throws. Left mouse digs and bonks (or does the tool's main job), right mouse places, deploys or does its second job. C sets the tool up (paint colours, turning a blueprint). F uses machines, G drops a cheese, B the workshop, V the camera, I Manage Pockets (optional). The prompts follow whatever you touched last, keyboard or controller.
GOAL  Dig up golden cheese and carry it home. First team to the cheese goal wins. Goals go up to 250; the map always holds at least 2.5 cheese per point of goal.

MAPS  Esc > Export map saves the current map. Pick it under My Maps, next to Map, when you set up a Cheese Race, a hosted game or Free Build. The Maps folder button opens the folder, so you can share .bwmap files.

DIG  Hold left mouse. Dirt takes 2 hits, stone 4, scrap 5. Mined dirt, stone, ice and obsidian go into your stash; place them with right mouse (they're in your Blocks pocket: press 3, then Q / E to flip between materials). Wood is scenery: it breaks but gives nothing.

CHEESE  Each golden block is one cheese. Walk over it to pick it up. Carrying cheese slows you down, more for every extra piece (52% / 40% / 30% speed), and your dash (Shift) is weaker (half with one cheese, less with more) and costs 40 stamina instead of 25 - build highways or get an escort. Walk into your base to bank it. G drops one.

SPRINT  Caps Lock (a tap of the left stick) toggles sprinting - or, set to Hold in Settings > Controls, Caps Lock sprints while held. Auto-Sprint (off by default, in Settings) instead runs whenever you push forward with empty paws and have stamina. It drains stamina and none refills while you sprint - run dry and you must catch your breath. Ctrl (hold B) climbs down ladders, swims down, dives, and with right mouse sets a gadget down gently. Shift (B) dashes. Break a mushroom (cap or stem) for 6 s of faster running and quick stamina - or, wearing the Mushroom Bag (gear), keep it in the bag and eat it later (the Gear key, Tab, once worn).

BONK  Left-click an enemy rat to bonk it: nobody gets hurt, but they drop a cheese and can't grab it back for 2 seconds. A Rat Knight Shield (gear: Tab raises it) raised for 5 s makes you bonk-proof.

GROUND SLAM  Jump, double jump, then press jump a third time in mid-air (Space, Space, Space / A, A, A): you drop fast and slam down. The block under you takes a dig hit, and machines within 2.5 blocks are hurt and knocked back.

SNEAKY STUFF  Bubble Shoes (gear: Tab) switch on, and stepping off an edge blows a bubble to stand on (2 scrap each, pops after 10 s). Cheese Decoy: looks just like cheese to the other team and dazes whoever digs it. Squeaker Pad: squeaks and marks the spot for your team when an enemy steps on it (three times). Wind-up Decoy: a clockwork you with a cheese, marching off and dropping crumbs - enemies who bonk it get a TNT blast, and it goes off by itself after 20 s. Anyone carrying cheese leaves a crumb trail. Impulse Grenade: sticks where it lands (springs bounce it, conveyors carry it) and throws everyone near it away - no damage; Ctrl + right mouse at your feet launches you. Teleporter Set: right mouse puts down an entrance, again an exit - your team stands on the entrance for a moment and pops out at the exit (one way, no cheese, one set each).

SCRAP  Mine orange scrap for currency. Every cheese either team banks makes new scrap worth more (in Scrap Race, only your own team's). Spend it in the workshop (B, at your base): ladders, springs, conveyors, traps, TNT, gates. Conveyors and highways are laid on the floor you aim at; a conveyor runs toward the bright edge of your target square (hold right mouse and sweep to lay a line). Right-click a placed gizmo with the Tinker Wrench (pocket 1) to turn it, and with a gizmo in hand, left mouse on one you built takes it back. Aim at a ladder and right-click to extend it up or down. Everything you own sorts itself into four pockets - 1 Tools, 2 Favorites (what you starred), 3 Blocks, 4 Gizmos; the mouse wheel steps between them, Q / E (or pressing the pocket's number again) flip to the next thing inside. Right mouse places the one in hand. Manage Pockets (I) is there if you want to pick by hand.

COLOUR  Press C to pick one of 36 colours, including greys and see-through glass. In your pockets: Painted block (Blocks) places painted blocks with right mouse (each costs one dirt, or stone when you have no dirt; digging one gives a dirt back); the Paintbrush dyes a dirt or painted block with left click and picks up a block's colour with right mouse; and the Chisel, used after Paint, adds painted microvoxels with right mouse (glass is full blocks only).

RAIDS  Stand inside the ENEMY base for 3 seconds to steal a cheese they already banked. Everyone hears the alarm, and any defender standing in their own base locks the vault - so guard it, gate it, trap it.

GATES  Aim at your own Team Gate and right-click a gadget to put a ladder, spring, conveyor, wall spring or highway INSIDE it: your team uses the gadget, enemies still bump into the gate. (A highway aimed at the top of a gate lies on top instead.)

CLASSES  Each class starts with its own kit (shown on the class card). Digger: carries 3, Super Dig smashes a 3x3x3; starts with highways, ladders and pitfalls. Scout: fast, sniffs out cheese; starts with grape jam, an angle spring and a squeaker. Builder: patches walls, starts with belts, elbows, Team Blocks (a gadget only your team can stand on; also in the workshop), two gates and tape, cheap team gates, shops anywhere. Saboteur: TNT and traps; starts with TNT, mouse traps, Impulse Grenades and a Cheese Decoy. You get one kit a match: switching class brings no second one. T fires your first ability (D-pad Up), X the second (D-pad Down).

CHISEL (Blocks pocket)  Every block is 7x7x7 microvoxels. Left mouse carves one (it costs a little stamina, so don't hold it down forever), right mouse adds one from the selected material. You climb ledges up to 4 microvoxels automatically, so you can carve stairs. Carving and refilling is zero-sum: 343 microvoxels is one block.

PANTOGRAPH (Blocks pocket)  Left-click two corners to copy a build (up to 9 blocks a side, carvings included), aim, then right-click to paste. C (Y on a controller) turns, mirrors, flips or inverts it (inverting: empty spots fill with the main material, blocks become empty). Pasting costs the materials. Only building materials copy - never cheese, scrap, traps or TNT.

MOBILE TNT  Right mouse throws a bouncing dynamite stick (Ctrl + right mouse sets it down). Springs launch it, conveyors carry it, ice lets it slide, wall springs bat it back, glue stops it, pitfalls swallow it.

SIEGE  Buy a Scrap Cannon, Wrecking Crane or Bulldozer, place it with right mouse, look at it and press F. Mouse aims, left mouse works it, A / D turn the bulldozer, F leaves. Each cannon shot costs 2 scrap. Machines have no engines: put conveyors under or beside them. Stone shrugs off light hits; obsidian (12 hits) laughs at most things.

ALSO  V toggles first/third person. Enemy name tags only show while you can see that rat. Ctrl+K respawns at base (you leave your cheese and materials behind). Lava bounces you; touch it again soon and you're sent home. Esc pauses."""

var _page: VBoxContainer
var _team := 0
var _class := "digger"
var _goal := 8
var _mode := "race"                 # the setup page: "race" (Cheese Race) or "scrap" (Scrap Race)
var _scrap_goal := Config.SCRAP_GOAL
var _ctc_goal := Config.CTC_GOAL       # Capture the Cheese: captures to win (1-10)
var _rulez: Dictionary = Rulez.defaults()   # the setup page's rules (the Rulez screen edits them; remembered by Rulez.remember)
var _rulez_panel: RulezPanel        # the Rulez screen, while it is open
var _team_size := 2
var _skill := 1
var _mm_days := Config.MM_DAYS      # Mechanical Menagerie: nights to survive (0 = endless)
var _mm_diff := 1                   # 0 easy, 1 normal, 2 hard
var _mm_map := "cavern"            # the Menagerie's map: "cavern" (The Cavern Fields) or "island"
var _seed_edit: LineEdit
var _seed_text := ""               # what was typed there, and the port: kept while the page is rebuilt
var _port_text := str(Net.DEFAULT_PORT)
var _blurb: Label
var _kit_row: VBoxContainer   # the picked class's starting kit under its blurb (Icons.kit_strip)
var _class_buttons: Dictionary = {}
var _team_buttons: Array[Button] = []
var _hosting := false
var _message := ""
var _name_edit: LineEdit
var _address_edit: LineEdit
var _port_edit: LineEdit
var _server_list: VBoxContainer
var _map_pick: OptionButton        # the game's own maps: a new one from the seed, or a themed arena
var _spot: HBoxContainer = null    # the Gizmo Spotlight beside the Map pick
var _my_pick: OptionButton         # the player's own maps (saved in Free Build or exported): item 0 is "none"
var _map_paths: Array[String] = []   # per _my_pick item after "none": the .bwmap file
var _map_keys: Array[String] = []   # per _map_pick item: "new", "cavern", "island" or "arena:<id>"
var _map_key := "new"               # the pick, kept while the setup page is rebuilt (mode changes): a _map_keys entry or "file:<path>"
var _free_hosting := false
var _lobby_check: CheckBox
var _steam_check: CheckBox          # host setup, Steam builds: host for Steam friends (off: by address)
var _status: Label
var _replay_note: Label             # Ant Farm Replays: why one won't open
var _back := Callable()   # where B / Esc goes from this page (nowhere on the home page)

## Public servers are listed in servers.json (ServerList.list_url(): the game's
## repository by default), so adding one is a one-line change; each row then
## asks that server for its live status (see docs/MULTIPLAYER.md).
var _server_rows: Array = []        # [entry, status label, ping label, join button]
var _preview: TextureRect           # Customize Rat: your rat, turning and moving
var _preview_as := {"class": "digger", "team": 0, "view": "front", "t": 0.0}
var _hat_buttons: Dictionary = {}   # hat id -> its button
var _stock_buttons: Dictionary = {} # Paper Stock id -> its button
var _custom_tabs: Dictionary = {}   # Customize Rat tab -> its button
var _custom_body: VBoxContainer
var _custom_on := "hats"
const CUSTOM_TABS := ["hats", "stocks", "emotes"]
const CUSTOM_TAB_NAMES := {"hats": "HATS", "stocks": "PAPER STOCKS", "emotes": "EMOTES"}


var _record: Control             # your record, pinned to the home page
var board: PanelContainer   # the kraft pinboard every page sits on


func _ready() -> void:
	if RatSprite.colony_magenta:   # (back from the Menagerie: blue and red again)
		RatSprite.colony_magenta = false
		RatSprite.clear_caches()
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_team = clampi(int(Config.get_value("last_team")), 0, 1)
	_class = String(Config.get_value("last_class"))
	if not ClassDefs.ORDER.has(_class):
		_class = "digger"
	_goal = clampi(int(Config.get_value("goal")), 3, 250)
	var last := String(Config.get_value("last_mode"))
	_mode = last if last in ["scrap", "menagerie", CaptureSystem.MODE] else "race"
	_scrap_goal = clampi(int(Config.get_value("scrap_goal")), 50, 3000)
	_ctc_goal = clampi(int(Config.get_value("ctc_goal")), 1, Config.CTC_GOAL_MAX)
	_rulez = Rulez.remembered()
	_team_size = clampi(int(Config.get_value("team_size")), 1, 8)
	_skill = clampi(int(Config.get_value("bot_skill")), 0, 2)
	# the backdrop: a teal cutting mat filling the screen
	var mat := Panel.new()
	mat.add_theme_stylebox_override("panel", UiKit.paper("mat", 0, 0))
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ants := DeskAnts.new()   # (on the desk, under the board)
	add_child(ants)
	add_child(center)
	var panel := UiKit.panel()
	board = panel
	ants.board = panel
	panel.custom_minimum_size = UiKit.MENU_SIZE   # (every page the same size)
	center.add_child(panel)
	# ...and on it a kraft pinboard, taped down at the corners
	for corner: Array in [[Vector2(0, 0), -38.0], [Vector2(1, 0), 38.0], [Vector2(0, 1), 38.0], [Vector2(1, 1), -38.0]]:
		UiKit.tape(panel, corner[0], Vector2(96, 34), corner[1])
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 10)
	_page.alignment = BoxContainer.ALIGNMENT_CENTER   # (a short page sits in the middle of the fixed-size panel)
	panel.add_child(UiKit.fixed_box(_page))   # (nothing on a page can make the panel bigger)
	_show_home()


func _clear() -> void:
	_back = Callable()
	if _record != null and is_instance_valid(_record):
		_record.queue_free()   # (the home page's card)
	_record = null
	_page.add_theme_constant_override("separation", 10)
	_page.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()


const LOGO := "res://assets/ui/logo.png"


static func logo_texture() -> Texture2D:
	## The title-screen logo with mipmaps, so it scales down smoothly at any
	## window size (a big picture shown small would shimmer without them).
	var tex: Texture2D = load(LOGO)
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _header(subtitle: String) -> void:
	if ResourceLoader.exists(LOGO):
		# the logo, centred and scaled to fit, in place of the old banner and title
		var logo := TextureRect.new()
		logo.texture = logo_texture()
		logo.custom_minimum_size = Vector2(0, 170)
		logo.size_flags_vertical = Control.SIZE_EXPAND_FILL   # (it grows into whatever height the page leaves, keeping its shape)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page.add_child(logo)
		_page.add_child(_paper_strip(subtitle))
		return
	var path := "res://assets/ui/burrow_masthead.png"
	if ResourceLoader.exists(path):
		var art := TextureRect.new()
		art.texture = load(path)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 104)
		_page.add_child(art)
	var title := UiKit.heading("BURROW WARS", 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(title)
	var sub := UiKit.label(subtitle, 19, UiKit.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(sub)


func _paper_strip(text: String) -> Control:
	## A torn strip of cream paper with a line of ink on it (the subtitle).
	var row := CenterContainer.new()
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiKit.paper("chip_cream", 18, 4))
	var l := UiKit.heading(text, 19)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(l)
	row.add_child(strip)
	return row


static func flagged(b: Button, color: String, right := false) -> Button:
	## A menu button marked with a coloured file-tab flag on its left (or right) edge.
	UiKit.deco(b, "flag_%s.png" % color, Vector2(1.0 if right else 0.0, 0.5), Vector2(30, 14), 180.0 if right else 0.0, Vector2(9 if right else -9, 0))
	return b


func _pin_record() -> void:
	## Your best delivery ever, on a card pinned beside the home page's buttons.
	var d := Career.best_run()
	if d.is_empty() or not bool(Config.get_value("title_record")):
		return
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 10, 8))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var gap := Control.new()   # (the tape's own room, off the words)
	gap.custom_minimum_size = Vector2(0, 5)
	v.add_child(gap)
	var sketch := DeliverySketch.new()
	sketch.custom_minimum_size = Vector2(196, 150)
	sketch.path = d["path"]
	sketch.team = int(d["team"])
	for l: Label in [UiKit.heading("YOUR RECORD", 16, UiKit.STAMP.darkened(0.2)), null, UiKit.label("%d m, %d gizmo%s" % [int(d["dist"]), int(d["gizmos"]), "" if int(d["gizmos"]) == 1 else "s"], 15, UiKit.INK),
			UiKit.label("+%d scrap" % int(d["scrap"]), 15, UiKit.INK)]:
		if l == null:
			v.add_child(sketch)
			continue
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	UiKit.tape(card, Vector2(0.5, 0.0), Vector2(70, 22), -5.0)
	card.set_anchors_preset(Control.PRESET_CENTER)   # (as the board is: its right-hand side)
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.offset_left = 256
	card.offset_right = 476
	card.offset_top = 130
	card.offset_bottom = 130
	card.pivot_offset = Vector2(110, 110)
	card.rotation_degrees = 3.0
	add_child(card)
	_record = card


func _show_home() -> void:
	_clear()
	_pin_record()
	_header("Bunker, Build, Bonk! Bring Home The Golden Cheese!")
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 6)
	_page.add_child(col)
	# A new player's first button is Learn to Play (big, yellow, focused); once
	# it's done, or a real match has been finished, Play vs Bots takes the top spot.
	var new_player := first_launch()
	var learn := Icons.on_button(UiKit.deeper(UiKit.button(tutorial_label(), _start_tutorial, Vector2(340, 50) if new_player else Vector2(320, 40))), "book")
	var bots := Icons.on_button(UiKit.deeper(UiKit.button(PLAY_BOTS, _show_setup, Vector2(320, 40) if new_player else Vector2(340, 50))), "cheese")
	var play := learn if new_player else bots   # (the page's main action: focused first)
	UiKit.primary(play, 20)
	if new_player:
		var hint := UiKit.heading("New here? Start with Learn to Play - about five minutes.", 15, UiKit.INK)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(hint)
		var gap := Control.new()   # (room for the tape on the Play note)
		gap.custom_minimum_size = Vector2(0, 6)
		col.add_child(gap)
	col.add_child(play)
	UiKit.tape(play, Vector2(0.5, 0.0), Vector2(70, 22), 2.0)
	UiKit.deco(play, "star_gold.png", Vector2(1.0, 0.0), Vector2(34, 33), 14.0, Vector2(-2, 2))
	col.add_child(flagged(bots, "yellow") if new_player else flagged(learn, "red"))
	col.add_child(flagged(Icons.on_button(UiKit.deeper(UiKit.button("Play Online", _show_online, Vector2(320, 40))), "online"), "blue"))
	var free_b := flagged(Icons.on_button(UiKit.deeper(UiKit.button("Free Build", _show_free.bind(false), Vector2(320, 40))), "hammer"), "green")
	col.add_child(free_b)
	# Customize Rat and Achievements share a row (the home page has a fixed height)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 6)
	pair.size_flags_horizontal = Control.SIZE_FILL
	col.add_child(pair)
	var dress := UiKit.deeper(UiKit.button("Customize Rat", _show_customize, Vector2(157, 40)))
	dress.icon = Hats.icon("party", int(Config.get_value("last_team")))
	dress.expand_icon = true
	dress.add_theme_constant_override("icon_max_width", 26)
	dress.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.add_child(flagged(dress, "pink"))
	var trophies := UiKit.deeper(UiKit.button("Achievements", _show_achievements, Vector2(157, 40)))
	trophies.icon = Hats.icon("crown", int(Config.get_value("last_team")))
	trophies.expand_icon = true
	trophies.add_theme_constant_override("icon_max_width", 26)
	trophies.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trophies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.add_child(flagged(trophies, "orange", true))
	var settings_b := flagged(Icons.on_button(UiKit.deeper(UiKit.button("Settings & Controls", _show_settings, Vector2(320, 40))), "gear"), "teal")
	col.add_child(settings_b)
	# up and down the list pass through Customize Rat (Achievements is to its right)
	free_b.focus_neighbor_bottom = free_b.get_path_to(dress)
	settings_b.focus_neighbor_top = settings_b.get_path_to(dress)
	trophies.focus_neighbor_bottom = trophies.get_path_to(settings_b)
	trophies.focus_neighbor_top = trophies.get_path_to(free_b)
	if not OS.has_feature("web"):
		col.add_child(flagged(Icons.on_button(UiKit.button("Quit", func() -> void: get_tree().quit(), Vector2(320, 40)), "door"), "red"))
	if _message != "":
		var msg := UiKit.wrapped(_message, 15, UiKit.team_ink(1))
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_page.add_child(msg)
		_message = ""
	play.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	## Controller (and keyboard) navigation: B or Esc goes back a page, and the
	## first stick or D-pad push lands on a button when nothing has the focus.
	if _rulez_panel != null and is_instance_valid(_rulez_panel):
		return   # (the Rulez screen is up: it has the keys)
	if event.is_action_pressed("ui_cancel") and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()
	elif UiKit.is_pad_nav(event) and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()
		UiKit.focus_first(_page)


func show_message(text: String) -> void:
	## Shown on the home page, e.g. why an online game ended.
	_message = text
	_show_home()


func _show_setup() -> void:
	_hosting = false
	_setup_page()


func _show_host_setup() -> void:
	if not _save_identity():
		return
	_hosting = true
	_setup_page()


func _setup_page() -> void:
	_clear()
	_page.add_theme_constant_override("separation", 5 if _hosting else 7)   # (a tall page: a little tighter)
	_page.alignment = BoxContainer.ALIGNMENT_BEGIN   # (from the top: the modes have different rows, and the title mustn't move)
	_page.add_child(UiKit.title_plate("Host a Game" if _hosting else "Game Setup"))
	# mode
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 10)
	var mode_names := {"race": "Cheese Race", "scrap": "Scrap Race", CaptureSystem.MODE: "Capture the Cheese", "menagerie": "Menagerie"}
	var mode_icons := {"race": "cheese", "scrap": "scrap", CaptureSystem.MODE: "cheese", "menagerie": "nest"}
	for mode: String in ["race", "scrap", CaptureSystem.MODE, "menagerie"]:
		var mb := Icons.on_button(UiKit.button(mode_names[mode], func() -> void:
			if _mode != mode:
				_mode = mode
				_setup_page()
				_focus_mode(), Vector2(225 if mode == CaptureSystem.MODE else (165 if mode == "menagerie" else 160), 42)), mode_icons[mode])
		mb.toggle_mode = true
		mb.button_pressed = mode == _mode
		mb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mb.set_meta("mode", mode)
		modes.add_child(mb)
	# (the four buttons fill the row: what the mode is goes on a line under them)
	var mode_box := VBoxContainer.new()
	mode_box.add_theme_constant_override("separation", 2)
	mode_box.add_child(modes)
	mode_box.add_child(UiKit.label({"race": "Bank the most golden cheese.", "scrap": "Bank scrap; cheese makes yours worth more.",
		CaptureSystem.MODE: "Steal their Giant Cheese Wheel and haul it home together, while yours stays safe.",
		"menagerie": "Mechanical Menagerie: co-op vs machines, build by day, defend by night."}[_mode], 14, UiKit.INK_MUTED))
	_section("Mode", "pad", mode_box)
	_section("Rulez", "gear", _rulez_row())
	# team (the Menagerie is everyone together: one colony)
	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 10)
	_team_buttons.clear()
	for t in 2:
		var b := UiKit.button(Match.TEAM_NAMES[t] + " team", _pick_team.bind(t), Vector2(190, 42))
		b.toggle_mode = true
		b.add_theme_color_override("font_color", UiKit.team_ink(t))
		b.add_theme_color_override("font_hover_color", UiKit.team_ink(t))
		b.add_theme_color_override("font_pressed_color", UiKit.team_ink(t))
		b.add_theme_color_override("font_hover_pressed_color", UiKit.team_ink(t))
		teams.add_child(b)
		_team_buttons.append(b)
	if _mode != "menagerie":
		_section("Team", "team", teams)
	# class
	var classes := HBoxContainer.new()
	classes.add_theme_constant_override("separation", 10)
	_class_buttons.clear()
	for id: String in ClassDefs.ORDER:
		var cb := Icons.on_button(UiKit.button(ClassDefs.CLASSES[id]["name"], _pick_class.bind(id), Vector2(150, 42)), id, true)
		cb.toggle_mode = true
		classes.add_child(cb)
		_class_buttons[id] = cb
	_section("Class", "helmet", classes, false)
	_blurb = UiKit.wrapped("", 15, UiKit.INK_MUTED)
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blurb.custom_minimum_size = Vector2(0, 22)
	_page.add_child(_blurb)
	_kit_row = VBoxContainer.new()
	_page.add_child(_kit_row)
	_page.add_child(UiKit.divider())
	# goal
	var goal_label := UiKit.label("", 17)
	var goal_slider: HSlider
	if _mode == "menagerie":
		goal_slider = UiKit.slider(0, 10, 1, _mm_days, func(v: float) -> void:
			_mm_days = int(v)
			goal_label.text = _goal_text()
		)
	elif _mode == "scrap":
		goal_slider = UiKit.slider(50, 3000, 50, _scrap_goal, func(v: float) -> void:
			_scrap_goal = int(v)
			goal_label.text = _goal_text()
		)
	elif _mode == CaptureSystem.MODE:
		goal_slider = UiKit.slider(1, Config.CTC_GOAL_MAX, 1, _ctc_goal, func(v: float) -> void:
			_ctc_goal = int(v)
			goal_label.text = _goal_text()
		)
	else:
		goal_slider = UiKit.slider(3, 250, 1, _goal, func(v: float) -> void:
			_goal = int(v)
			goal_label.text = _goal_text()
		)
	_goal_note = goal_label
	goal_label.text = _goal_text()
	_setting("scrap" if _mode == "scrap" else "cheese", goal_label, goal_slider)
	if _mode == "menagerie":
		var diff_names := ["Easy", "Normal", "Hard"]
		var diff_label := UiKit.label("Machines: " + diff_names[_mm_diff], 17)
		var diff_slider := UiKit.slider(0, 2, 1, _mm_diff, func(v: float) -> void:
			_mm_diff = int(v)
			diff_label.text = "Machines: " + diff_names[_mm_diff]
		)
		_setting("nest", diff_label, diff_slider)
	var size_label := UiKit.label("", 17)
	var size_slider := UiKit.slider(1, 8, 1, _team_size, func(v: float) -> void:
		_team_size = int(v)
		size_label.text = _size_text()
	)
	size_label.text = _size_text()
	_setting("team", size_label, size_slider)
	var skill_names := ["Relaxed", "Normal", "Fierce"]
	var skill_label := UiKit.label("Bot skill: " + skill_names[_skill], 17)
	var skill_slider := UiKit.slider(0, 2, 1, _skill, func(v: float) -> void:
		_skill = int(v)
		skill_label.text = "Bot skill: " + skill_names[_skill]
	)
	_setting("bot", skill_label, skill_slider)   # (starting scrap moved to the Rulez screen)
	_page.add_child(_map_row(_mode == "menagerie", true))   # (the map and its seed share a row, so the page fits a 720p screen)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	buttons.add_child(UiKit.button("Back", _show_online if _hosting else _show_home, Vector2(200, 52)))
	var go := UiKit.primary(UiKit.deeper(UiKit.button("Open server & play" if _hosting else "Start digging!", _start_race, Vector2(340, 56))), 26)
	go.icon = Icons.tex("pickaxe")
	go.expand_icon = true
	go.add_theme_constant_override("icon_max_width", 30)
	go.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _hosting:
		_port_edit = LineEdit.new()
		_port_edit.text = _port_text
		_port_edit.text_changed.connect(func(t: String) -> void: _port_text = t)
		_port_edit.custom_minimum_size = Vector2(120, 34)
		# port and lobby share one row, so the hosting page fits a 720p screen
		_lobby_check = CheckBox.new()
		_lobby_check.text = "Playground lobby first (%s starts the match)" % Inputs.key_name("start_match")
		_lobby_check.tooltip_text = "Friends join in the playground lobby, and the match starts when you press %s" % Inputs.key_name("start_match")
		_lobby_check.button_pressed = bool(Config.get_value("host_lobby"))
		_lobby_check.toggled.connect(func(on: bool) -> void:
			Config.set_value("host_lobby", on)
			go.text = "Open lobby" if on else "Open server & play")
		var host_row := HBoxContainer.new()
		host_row.add_theme_constant_override("separation", 14)
		host_row.add_child(_lobby_check)
		var port_name := UiKit.label("Port (UDP)")
		host_row.add_child(port_name)
		host_row.add_child(_port_edit)
		_steam_check = null
		if SteamLink.on:
			# a Steam build: friends come in by invite, and the port is only for a game hosted by address
			_steam_check = CheckBox.new()
			_steam_check.name = "SteamFriends"
			_steam_check.text = "Steam friends"
			_steam_check.tooltip_text = "Friends join by Steam invite, with no port to forward. Untick to host by address (LAN or a forwarded port) instead."
			_steam_check.button_pressed = bool(Config.get_value("host_steam"))
			var port_parts: Array[Control] = [port_name, _port_edit]
			var show_port := func(steam: bool) -> void:
				for part in port_parts:
					part.visible = not steam
			_steam_check.toggled.connect(show_port)
			_steam_check.toggled.connect(func(on: bool) -> void: Config.set_value("host_steam", on))
			show_port.call(_steam_check.button_pressed)
			host_row.add_child(_steam_check)
			host_row.move_child(_steam_check, 1)
		var port_l := UiKit.label("")
		port_l.tooltip_text = "Steam friends join by invite. By address: forward this UDP port on your router for internet play" if SteamLink.on else "Forward this UDP port on your router for internet play"
		_setting("online", port_l, host_row)
		go.text = "Open lobby" if _lobby_check.button_pressed else "Open server & play"
	_page.add_child(UiKit.divider())
	buttons.add_child(go)
	_page.add_child(buttons)
	_pick_team(_team)
	_pick_class(_class)
	_back = _show_online if _hosting else _show_home
	go.grab_focus()


func _section(title: String, icon: String, content: Control, _line := true) -> void:
	## A settings row: its tag (icon and word) on the left, the choices after it.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.add_child(UiKit.chip(title, icon))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(content)
	_page.add_child(h)


func _setting(icon: String, left: Control, right: Control) -> void:
	## A slider-style row: an icon, what it is, and the control on the right.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Icons.rect(icon, 26))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	if right is HSlider:
		right.custom_minimum_size = Vector2(380, 24)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(right)
	_page.add_child(h)


func _setting_pair(icon_a: String, left_a: Control, right_a: Control, icon_b: String, left_b: Control, right_b: Control) -> void:
	## Two slider settings side by side on one row.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	for part: Array in [[icon_a, left_a, right_a], [icon_b, left_b, right_b]]:
		h.add_child(Icons.rect(part[0], 26))
		(part[1] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(part[1])
		var sl := part[2] as Control
		sl.custom_minimum_size = Vector2(220, 24)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sl)
	_page.add_child(h)


func _rulez_row() -> Control:
	## The setup page's Rulez row: the button that opens the Rulez screen, a
	## sticky note with what is set (a preset's name, or MODIFIED) and a line
	## of what differs from standard.
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var open := Icons.on_button(UiKit.deeper(UiKit.button("Rulez", open_rulez, Vector2(190, 46))), "gear")
	open.name = "RulezButton"
	open.add_theme_font_size_override("font_size", 22)
	open.tooltip_text = "Presets, gizmos and economy, movement, the world, and match events."
	box.add_child(open)
	var note := PanelContainer.new()
	note.name = "RulezBadge"
	note.add_theme_stylebox_override("panel", UiKit.paper("chip_sticky", 12, 5))
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var word := UiKit.heading(Rulez.badge(_rulez, Rulez.load_presets()), 16)
	word.name = "Word"
	note.add_child(word)
	box.add_child(note)
	var about := UiKit.wrapped(Rulez.summary(_rulez, 3), 14, UiKit.INK_MUTED)
	about.name = "RulezSummary"
	about.custom_minimum_size = Vector2(380, 0)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(about)
	return box


func open_rulez() -> void:
	## The Rulez screen over the setup page (which is hidden meanwhile, so a
	## controller's focus can't wander behind it).
	if _rulez_panel != null and is_instance_valid(_rulez_panel):
		return
	_rulez_panel = RulezPanel.new()
	_rulez_panel.rulez = _rulez.duplicate()
	_rulez_panel.mode = _mode
	board.visible = false
	_rulez_panel.closed.connect(func(r: Dictionary) -> void:
		_rulez = r
		_rulez_panel = null
		board.visible = true
		Rulez.remember(_rulez)
		Config.save()
		_setup_page()
		var again := _page.find_child("RulezButton", true, false) as Button
		if again != null:
			again.grab_focus())
	add_child(_rulez_panel)


func _size_text() -> String:
	if _mode == "menagerie":
		return "Colony rats: %d  (you + %d bot helpers%s)" % [_team_size, _team_size - 1, "; players take their seats" if _hosting else ""]
	if _hosting:
		return "Seats per team: %d  (players take bot seats as they join)" % _team_size
	return "Rats per team: %d  (you + %d bot allies vs %d bots)" % [_team_size, _team_size - 1, _team_size]


func _pick_team(t: int) -> void:
	_team = t
	for i in _team_buttons.size():
		_team_buttons[i].button_pressed = i == t


func _pick_class(id: String) -> void:
	_class = id
	for k: String in _class_buttons:
		(_class_buttons[k] as Button).button_pressed = k == id
	_blurb.text = ClassDefs.CLASSES[id]["blurb"]
	if _kit_row != null and is_instance_valid(_kit_row):
		for c: Node in _kit_row.get_children():
			c.queue_free()
		_kit_row.add_child(Icons.kit_strip(id, 20.0, true))


var _goal_note: Label


func _goal_again() -> void:
	## The map changed: so may what the goal line can promise.
	if _goal_note != null and is_instance_valid(_goal_note):
		_goal_note.text = _goal_text()


func _goal_text() -> String:
	if _mode == "menagerie":
		return "Nights to survive: endless" if _mm_days <= 0 else "Nights to survive: %d" % _mm_days
	if _mode == "scrap":
		return "Scrap goal: %d  (%d scrap blocks at the starting value)" % [_scrap_goal, ceili(_scrap_goal / float(Config.BASE_SCRAP_PER_BLOCK))]
	if _mode == CaptureSystem.MODE:
		return "Captures to win: %d" % _ctc_goal
	if not bool(_rulez["map_cheese"]) or _map_key.begins_with("file:"):
		return "Cheese goal: %d" % _goal   # (only Moon Cheese, or your own map: nobody counted)
	return "Cheese goal: %d  (map holds %d+ cheese)" % [_goal, MapGenerator.min_cheese(_goal)]


func _focus_mode() -> void:
	## After switching mode the page is rebuilt: keep the focus on the mode buttons.
	for b in _page.find_children("*", "Button", true, false):
		if b.has_meta("mode") and String(b.get_meta("mode")) == _mode:
			(b as Button).grab_focus()


func _map_row(menagerie := false, with_seed := false, free := false) -> Control:
	## Two dropdowns side by side. Map: a new one from the seed (in the
	## Menagerie, the Cavern Fields or the Island) or one of the themed arenas
	## (Arenas.LIST). My Maps: the player's own maps, saved in Free Build or
	## exported, from the maps folder (with a button that opens it). Picking one
	## of your own maps plays it instead of the Map pick, which dims; "None"
	## goes back to it. With the seed box after them on the same row.
	_map_pick = OptionButton.new()
	_map_pick.name = "MapPick"
	_map_pick.custom_minimum_size = Vector2(240, 36)   # (the whole map row must fit the page: test setup_page_fits)
	_map_pick.fit_to_longest_item = false
	_map_pick.clip_text = true
	_map_pick.allow_reselect = true   # (picking what it already shows sets your own map aside)
	_map_keys.clear()
	var add := func(key: String, text: String, tip := "") -> void:
		_map_keys.append(key)
		_map_pick.add_item(text)
		_map_pick.set_item_tooltip(_map_pick.item_count - 1, tip)
	if menagerie:
		add.call("cavern", "Cavern Fields (new)", "A new Cavern Fields map from the seed: the nests hide in caves round the edge")
		add.call("island", "Island (new)", "A new Cheese Race island from the seed: the nests are out in the open")
	else:
		add.call("new", "New map from seed", "A new map, built from the seed on the right")
	if free:
		add.call("flat", "Flat build plot", "An empty, level field of grass over dirt and stone: nothing in the way of your build")
	for a: Array in Arenas.LIST:
		var spot := Arenas.spotlight_text(String(a[0]))
		add.call("arena:" + String(a[0]), "Arena: " + String(a[1]), spot)
		var tags := Arenas.spotlight(String(a[0]))
		if not tags.is_empty():
			_map_pick.set_item_icon(_map_pick.item_count - 1, Icons.tex(String(tags[0][0])))
	_map_pick.add_theme_constant_override("icon_max_width", 18)
	_my_pick = OptionButton.new()
	_my_pick.name = "MyMapPick"
	_my_pick.custom_minimum_size = Vector2(190, 36)
	_my_pick.fit_to_longest_item = false
	_my_pick.clip_text = true
	_map_paths = VoxelWorld.list_maps()
	_my_pick.add_item("None" if not _map_paths.is_empty() else "None saved yet")
	_my_pick.set_item_tooltip(0, "Play the map picked under Map")
	for path in _map_paths:
		_my_pick.add_item(path.get_file().get_basename())
		_my_pick.set_item_tooltip(_my_pick.item_count - 1, ProjectSettings.globalize_path(path))
	_my_pick.disabled = _map_paths.is_empty()
	# keep the pick across modes: a new map is the island outside the Menagerie
	var want := _map_key
	var mine := _map_paths.find(want.trim_prefix("file:")) if want.begins_with("file:") else -1
	if want.begins_with("file:"):
		want = _mm_map if menagerie else "new"
	elif menagerie and want == "new":
		want = _mm_map
	elif not menagerie and (want == "cavern" or want == "island"):
		want = "new"
	if free and want == "new" and bool(Config.get_value("free_flat")):
		want = "flat"   # (Free Build remembers its flat plot)
	elif not free and want == "flat":
		want = "new"
	_map_pick.selected = maxi(0, _map_keys.find(want))
	_my_pick.selected = mine + 1
	_map_pick.item_selected.connect(_on_map_picked)
	_my_pick.item_selected.connect(_on_my_map_picked)
	if mine >= 0:
		_on_my_map_picked(mine + 1)
	else:
		_on_map_picked(_map_pick.selected)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(_map_pick)
	var my_l := UiKit.label("My Maps")
	my_l.tooltip_text = "Your own maps: saved with F5 in Free Build or with Export map in the Esc menu. Put .bwmap files from friends in the maps folder to play them."
	box.add_child(my_l)
	box.add_child(_my_pick)
	if not OS.has_feature("web"):   # (a browser has no folder to open)
		var folder := UiKit.button("", func() -> void:
			DirAccess.make_dir_recursive_absolute(VoxelWorld.MAPS_DIR)
			OS.shell_open(ProjectSettings.globalize_path(VoxelWorld.MAPS_DIR)), Vector2(44, 36))
		folder.icon = Icons.tex("map")
		folder.expand_icon = true
		folder.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		folder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		folder.tooltip_text = "Open the maps folder"
		box.add_child(folder)
	_my_pick.tooltip_text = my_l.tooltip_text
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Icons.rect("map", 26))
	h.add_child(UiKit.label("Map"))
	h.add_child(_spotlight_box())
	h.add_child(box)
	if with_seed:
		_seed_edit = LineEdit.new()
		_seed_edit.placeholder_text = "random"
		_seed_edit.text = _seed_text
		_seed_edit.text_changed.connect(func(t: String) -> void: _seed_text = t)
		_seed_edit.custom_minimum_size = Vector2(130, 36)
		_seed_edit.tooltip_text = "The map seed: the same seed builds the same map (and shuffles an arena the same way)"
		var seed_l := Icons.with_icon("dice", UiKit.label("Seed"), 26)
		seed_l.tooltip_text = _seed_edit.tooltip_text
		var roll := UiKit.button("", func() -> void:
			_seed_text = str(randi_range(1, 999999))
			_seed_edit.text = _seed_text, Vector2(44, 36))   # (just the dice: the row is full)
		roll.icon = Icons.tex("dice")
		roll.expand_icon = true
		roll.add_theme_constant_override("icon_max_width", 22)
		roll.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		roll.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		roll.tooltip_text = "Reroll: a new seed: a different variation of the chosen arena (its landmarks and bases stay), or a whole new generated map"
		h.add_child(VSeparator.new())
		h.add_child(seed_l)
		h.add_child(_seed_edit)
		h.add_child(roll)
	return h


func _on_map_picked(i: int) -> void:
	## A pick under Map: it plays (your own map, if one was picked, is set back to None).
	if i < 0 or i >= _map_keys.size():
		return
	_map_key = _map_keys[i]
	_goal_again()
	if _map_key == "cavern" or _map_key == "island":
		_mm_map = _map_key
	_show_spotlight()
	if _my_pick != null and is_instance_valid(_my_pick):
		_my_pick.selected = 0
	_map_pick.modulate = Color.WHITE


func _spotlight_box() -> Control:
	## The Gizmo Spotlight beside "Map": the picked arena's two signature
	## gizmos as little icons and a short label ("Conveyors • Springs",
	## Arenas.SPOTLIGHT), so its hook reads at a glance. It takes the row's
	## spare width (and clips), so the row still fits 1280 x 720.
	_spot = HBoxContainer.new()
	_spot.name = "GizmoSpotlight"
	_spot.add_theme_constant_override("separation", 4)
	_spot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spot.clip_contents = true
	for k in 2:
		var r := TextureRect.new()
		r.custom_minimum_size = Vector2(20, 20)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_spot.add_child(r)
	var l := UiKit.label("", 15)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(10, 0)
	_spot.add_child(l)
	_show_spotlight()
	return _spot


func _show_spotlight() -> void:
	if _spot == null or not is_instance_valid(_spot) or _spot.get_child_count() < 3:
		return
	var id := _map_key.trim_prefix("arena:") if _map_key.begins_with("arena:") else ""
	var tags := Arenas.spotlight(id)
	for k in 2:
		var r := _spot.get_child(k) as TextureRect
		r.texture = Icons.tex(String(tags[k][0])) if k < tags.size() else null
		r.visible = k < tags.size()
	var l := _spot.get_child(2) as Label
	l.text = Arenas.spotlight_text(id)
	_spot.tooltip_text = ("Good gizmos here: " + l.text) if l.text != "" else ""


func _on_my_map_picked(i: int) -> void:
	## A pick under My Maps: your own map plays instead, and the Map dropdown
	## dims to show it's set aside. "None" goes back to the Map pick.
	if i <= 0 or i > _map_paths.size():
		if _map_pick != null and is_instance_valid(_map_pick):
			_on_map_picked(_map_pick.selected)
		return
	_map_key = "file:" + _map_paths[i - 1]
	_goal_again()
	_show_spotlight()   # (none: it was the arena's)
	if _map_pick != null and is_instance_valid(_map_pick):
		_map_pick.modulate = Color(1, 1, 1, 0.45)


func _my_map_on() -> bool:
	return _my_pick != null and is_instance_valid(_my_pick) and _my_pick.selected > 0 and _my_pick.selected <= _map_paths.size()


func _selected_map() -> String:
	## Your own map file, picked under My Maps ("" for none: then the Map pick plays).
	return _map_paths[_my_pick.selected - 1] if _my_map_on() else ""


func _selected_arena() -> String:
	## The themed arena picked under Map ("" for none, or when one of your own maps is picked).
	if _my_map_on() or _map_pick == null or not is_instance_valid(_map_pick) or _map_pick.selected < 0 or _map_pick.selected >= _map_keys.size():
		return ""
	var key := _map_keys[_map_pick.selected]
	return key.trim_prefix("arena:") if key.begins_with("arena:") else ""


func _seed() -> int:
	var text := _seed_edit.text.strip_edges() if _seed_edit != null else ""
	if text == "":
		return randi_range(1, 999999)
	return text.to_int() if text.is_valid_int() else absi(hash(text)) % 1000000


func _start_race() -> void:
	Config.set_value("last_team", _team)
	Config.set_value("last_class", _class)
	Config.set_value("goal", _goal)
	Config.set_value("scrap_goal", _scrap_goal)
	Config.set_value("ctc_goal", _ctc_goal)
	Config.set_value("last_mode", _mode)
	Rulez.remember(_rulez)
	Config.set_value("team_size", _team_size)
	Config.set_value("bot_skill", _skill)
	Config.save()
	var s := {"mode": _mode, "rulez": Rulez.overrides(_rulez), "seed": _seed(), "goal": _scrap_goal if _mode == "scrap" else (_ctc_goal if _mode == CaptureSystem.MODE else _goal), "team": _team, "class": _class, "team_size": _team_size,
		"bot_rest": [7.0, 3.0, 0.0][_skill], "mm_days": _mm_days, "mm_difficulty": ["easy", "normal", "hard"][_mm_diff], "mm_map": _mm_map}
	if _mode == "menagerie":
		s["team"] = 0
	if _selected_arena() != "":
		s["arena"] = _selected_arena()   # (every mode; in the Menagerie it overrides Cavern Fields / Island)
	elif _selected_map() != "":
		s["map_file"] = _selected_map()   # (in the Menagerie, an imported map plays like the Island: nests in the open)
	if _hosting:
		s["net"] = "host"
		s["lobby"] = _lobby_check != null and is_instance_valid(_lobby_check) and _lobby_check.button_pressed
		Config.set_value("host_lobby", s["lobby"])
		if _steam_check != null and is_instance_valid(_steam_check):
			Config.set_value("host_steam", _steam_check.button_pressed)
		s["steam"] = host_on_steam()
		Config.save()
		var port_text := _port_edit.text.strip_edges() if _port_edit != null else ""
		var port := port_text.to_int() if port_text.is_valid_int() else 0
		s["port"] = port if port > 0 and port < 65536 else Net.DEFAULT_PORT
	start_requested.emit(s)


func _show_free(hosting := false) -> void:
	## Free Build's setup: the world to build in (a map or arena, your own map,
	## or a flat build plot), its seed, the sky, the gravity and whether you
	## start in the air; hosting, the port (or Steam friends) as well.
	_free_hosting = hosting
	_clear()
	_page.add_theme_constant_override("separation", 8)
	_page.add_child(UiKit.title_plate("Host Free Build" if hosting else "Free Build", "pickaxe", false))
	var art := TextureRect.new()
	art.texture = load("res://assets/ui/burrow_masthead.png") if ResourceLoader.exists("res://assets/ui/burrow_masthead.png") else null
	art.custom_minimum_size = Vector2(0, 96 if hosting else 120)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.add_child(art)
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 30)
	for f: Array in [["pickaxe", "Everything is free"], ["jetpack", "%s: fly" % Inputs.key_name("fly")], ["map", "F5 save  /  F9 load"]]:
		facts.add_child(Icons.with_icon(String(f[0]), UiKit.label(String(f[1]), 17), 28))
	_page.add_child(facts)
	_page.add_child(UiKit.divider())
	_page.add_child(_map_row(false, true, true))
	# the sky and the gravity share a row; "start flying" sits under them
	var sky := _choice("FreeSky", [["day", "Day"], ["night", "Night"]], "night" if bool(Config.get_value("free_night")) else "day",
		func(v: String) -> void: Config.set_value("free_night", v == "night"))
	sky.tooltip_text = "Night: an indigo sky and moonlight, so glow crystals and lamps shine"
	var grav := _choice("FreeGravity", [["low", "Low"], ["normal", "Normal"], ["heavy", "Heavy"]], String(Config.get_value("free_gravity")),
		func(v: String) -> void: Config.set_value("free_gravity", v))
	grav.tooltip_text = "How hard rats, cheese, TNT and siege shots fall (Low is the old Low Gravity)"
	_setting_pair("beacon", UiKit.label("Sky"), sky, "spring", UiKit.label("Gravity"), grav)
	var fly := CheckBox.new()
	fly.name = "FreeFly"
	fly.text = "Start flying"
	fly.tooltip_text = "Spawn in the air, already flying (%s lands and takes off again)" % Inputs.key_name("fly")
	fly.button_pressed = bool(Config.get_value("free_fly"))
	fly.toggled.connect(func(on: bool) -> void: Config.set_value("free_fly", on))
	_setting("jetpack", UiKit.label("Flight"), fly)
	var go := UiKit.primary(UiKit.deeper(UiKit.button("Open server & build" if hosting else "Start building", _start_free, Vector2(300, 54))), 24)
	_steam_check = null
	_port_edit = null
	if hosting:
		_port_edit = LineEdit.new()
		_port_edit.name = "FreePort"
		_port_edit.text = _port_text
		_port_edit.text_changed.connect(func(t: String) -> void: _port_text = t)
		_port_edit.custom_minimum_size = Vector2(120, 34)
		var host_row := HBoxContainer.new()
		host_row.add_theme_constant_override("separation", 14)
		var port_name := UiKit.label("Port (UDP)")
		host_row.add_child(port_name)
		host_row.add_child(_port_edit)
		if SteamLink.on:
			_steam_check = CheckBox.new()
			_steam_check.name = "SteamFriends"
			_steam_check.text = "Steam friends"
			_steam_check.tooltip_text = "Friends join by Steam invite, with no port to forward. Untick to host by address (LAN or a forwarded port) instead."
			_steam_check.button_pressed = bool(Config.get_value("host_steam"))
			var show_port := func(steam: bool) -> void:
				port_name.visible = not steam
				_port_edit.visible = not steam
			_steam_check.toggled.connect(show_port)
			_steam_check.toggled.connect(func(on: bool) -> void: Config.set_value("host_steam", on))
			show_port.call(_steam_check.button_pressed)
			host_row.add_child(_steam_check)
			host_row.move_child(_steam_check, 0)
		var port_l := UiKit.label("Friends join")
		port_l.tooltip_text = "Steam friends join by invite. By address: forward this UDP port on your router for internet play" if SteamLink.on else "Forward this UDP port on your router for internet play"
		_setting("online", port_l, host_row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	buttons.add_child(UiKit.button("Back", _show_online if hosting else _show_home, Vector2(160, 46)))
	buttons.add_child(go)
	_page.add_child(buttons)
	_back = _show_online if hosting else _show_home
	go.grab_focus()


func _choice(node_name: String, options: Array, current: String, on_pick: Callable) -> HBoxContainer:
	## A row of switch buttons, one of them down: options are [value, text] pairs.
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	for o: Array in options:
		var value := String(o[0])
		var b := UiKit.button(String(o[1]), func() -> void: on_pick.call(value), Vector2(96, 36))
		b.name = value.capitalize()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = value == current
		row.add_child(b)
	if group.get_pressed_button() == null and row.get_child_count() > 0:
		(row.get_child(mini(1, row.get_child_count() - 1)) as Button).button_pressed = true
	return row


static func host_on_steam() -> bool:
	## Does a game hosted from this menu go out to Steam friends? (A Steam
	## build with "Steam friends" ticked on the host page; everywhere else a
	## hosted game is reached by address.)
	return SteamLink.on and bool(Config.get_value("host_steam"))


func _start_free() -> void:
	var s := free_settings(_seed(), _selected_arena(), _selected_map(), _map_key == "flat")
	Config.set_value("free_flat", _map_key == "flat")
	if _free_hosting:
		if _steam_check != null and is_instance_valid(_steam_check):
			Config.set_value("host_steam", _steam_check.button_pressed)
		var port_text := _port_edit.text.strip_edges() if _port_edit != null and is_instance_valid(_port_edit) else ""
		var port := port_text.to_int() if port_text.is_valid_int() else 0
		s["net"] = "host"
		s["port"] = port if port > 0 and port < 65536 else Net.DEFAULT_PORT
		s["steam"] = host_on_steam()
	Config.save()
	start_requested.emit(s)


static func free_settings(map_seed: int, arena := "", map_file := "", flat := false) -> Dictionary:
	## The match settings for Free Build, with the setup page's remembered sky,
	## gravity and "start flying" (Match.flat_plot, Match.free_rulez).
	var s := {"mode": "free", "seed": map_seed, "goal": 9999, "team": 0, "class": "maestro", "team_size": 1,
		"night": bool(Config.get_value("free_night")), "gravity": String(Config.get_value("free_gravity")),
		"fly": bool(Config.get_value("free_fly"))}
	if arena != "":
		s["arena"] = arena
	elif map_file != "":
		s["map_file"] = map_file
	elif flat:
		s["flat"] = true
	return s


## The home page's button into Game Setup (every mode, against bots).
const PLAY_BOTS := "Play vs Bots"


static func first_match_settings() -> Dictionary:
	## Learn to Play's "Play your first match": a short, standard Cheese Race on
	## Starter Island, 2 vs 2 against Relaxed bots, in the class last picked
	## (the tutorial's Digger for a new player). The player's own Rulez and
	## setup page choices are left as they were.
	var cls := String(Config.get_value("last_class"))
	return {"mode": "race", "rulez": {}, "seed": randi_range(1, 999999), "goal": FIRST_MATCH_GOAL, "team": 0,
		"class": cls if ClassDefs.CLASSES.has(cls) else "digger", "team_size": 2, "bot_rest": 7.0, "arena": "starter_island"}


## How many cheese the first match is played to (a standard game is 8).
const FIRST_MATCH_GOAL := 5


static func first_launch() -> bool:
	## A new player: Learn to Play not finished and no match finished yet. The
	## home page leads with Learn to Play for them.
	return not bool(Config.get_value("tutorial_done")) and Career.total("games") == 0


static func tutorial_label() -> String:
	## "Learn to Play", or where a half-done one picks up again.
	var at := TutorialGuide.resume_step()
	return "Learn to Play (step %d of %d)" % [at + 1, TutorialGuide.STEPS.size()] if at > 0 else "Learn to Play"


func _start_tutorial() -> void:
	start_requested.emit({"mode": "race", "seed": 4242, "goal": 2, "team": 0, "class": "digger", "team_size": 1,
		"tutorial": true, "bot_rest": 0.0, "moon_cheese": false})   # (no Moon Cheese of its own: the last step drops one)


func _show_credits() -> void:
	_show_settings("credits")


func _credits_view() -> Control:
	## The credits and licence notices in a calm, darker reading area.
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiKit.sheet(16))
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.text = Credits.bbcode()
	text.custom_minimum_size = Vector2(0, 420)
	text.scroll_active = true
	text.selection_enabled = true
	text.add_theme_font_size_override("normal_font_size", 14)
	text.add_theme_color_override("default_color", UiKit.INK)
	text.add_theme_font_override("bold_font", UiKit.pixel_font())
	text.focus_mode = Control.FOCUS_ALL
	well.add_child(text)
	return well


var _settings_tab := "controls"

## The Settings page's tabs: the Esc menu's pages, plus the credits.
const SETTINGS_TABS := {"controls": "Controls", "video": "Video", "sound": "Sound", "controller": "Controller",
	"help": "How to Play", "credits": "Credits"}


func _show_settings(tab := "") -> void:
	## Settings in tabs, the same pages as the Esc menu (and the credits).
	if tab != "":
		_settings_tab = tab
	_clear()
	_page.add_child(UiKit.title_plate("Settings & Controls", "", false))
	# a manila folder: staggered coloured tabs over graph-paper pages
	var folder := VBoxContainer.new()
	folder.add_theme_constant_override("separation", 0)
	folder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(folder)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	var current: Button = null
	var i := 0
	for t: String in SETTINGS_TABS:
		var b := UiKit.tab_button(UiKit.button(String(SETTINGS_TABS[t]), _show_settings.bind(t), Vector2(150, 42)), UiKit.TAB_COLORS[i % UiKit.TAB_COLORS.size()])
		i += 1
		b.toggle_mode = true
		b.button_pressed = t == _settings_tab
		tabs.add_child(b)
		if t == _settings_tab:
			current = b
	folder.add_child(tabs)
	var body := PanelContainer.new()
	body.add_theme_stylebox_override("panel", UiKit.paper("manila", 16, 14))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	folder.add_child(body)
	match _settings_tab:
		"help":
			body.add_child(HelpView.build(410.0))
		"credits":
			body.add_child(_credits_view())
		_:
			var sc := UiKit.scroll(410)
			var panel := SettingsPanel.new()
			panel.section = _settings_tab
			(sc[1] as VBoxContainer).add_child(panel)
			body.add_child(sc[0])
	var back := UiKit.button("Back", _show_home, Vector2(180, 46))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.add_child(back)
	_back = _show_home
	if current != null:
		current.grab_focus()


# ---------------------------------------------------------------- customize

func _show_customize() -> void:
	## Customize Rat: the hat your rat wears in every match, the Paper Stock
	## it is cut from, and a look at the emotes. The preview can show any
	## class and team, and turn around.
	_clear()
	_page.add_child(UiKit.title_plate("Customize Rat", "", false))
	_preview_as = {"class": _class, "team": _team, "view": "front", "t": 0.0}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var stage := PanelContainer.new()
	stage.add_theme_stylebox_override("panel", UiKit.paper("mat", 12, 10))
	left.add_child(stage)
	_preview = TextureRect.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(240, 240 * RatSprite.CELL_H / RatSprite.CELL)
	stage.add_child(_preview)
	left.add_child(UiKit.button("Turn around", func() -> void:
		var views := ["front", "side", "back"]
		_preview_as["view"] = views[(views.find(_preview_as["view"]) + 1) % views.size()], Vector2(256, 40)))
	var classes := HBoxContainer.new()
	classes.add_theme_constant_override("separation", 4)
	left.add_child(classes)
	for id: String in ClassDefs.ORDER:
		var b := Icons.on_button(UiKit.button("", func() -> void: _preview_as["class"] = id, Vector2(61, 44)), id, true, 32)
		b.tooltip_text = "See it on a %s" % String(ClassDefs.CLASSES[id]["name"])
		classes.add_child(b)
	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 4)
	left.add_child(teams)
	for t in 2:
		var tb := UiKit.button(Match.TEAM_NAMES[t], func() -> void: _preview_as["team"] = t, Vector2(126, 36))
		tb.add_theme_color_override("font_color", UiKit.team_ink(t))
		teams.add_child(tb)
	var note := UiKit.label("Preview only: pick your class\nand team when you start a game.", 13, UiKit.INK_MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(note)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(570, 0)
	row.add_child(right)
	# three tabs: HATS | PAPER STOCKS | EMOTES
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right.add_child(tabs)
	_custom_body = VBoxContainer.new()
	_custom_body.add_theme_constant_override("separation", 8)
	right.add_child(_custom_body)
	var tab_group := ButtonGroup.new()
	_custom_tabs.clear()
	for t: String in CUSTOM_TABS:
		var tb := UiKit.tab_button(UiKit.button(String(CUSTOM_TAB_NAMES[t]), _custom_tab.bind(t), Vector2(182, 40)), ["yellow", "blue", "peach"][CUSTOM_TABS.find(t)])
		tb.toggle_mode = true
		tb.button_group = tab_group
		tabs.add_child(tb)
		_custom_tabs[t] = tb

	var back := UiKit.button("Back", _show_home, Vector2(160, 44))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.add_child(back)
	_back = _show_home
	_custom_tab("hats")


func _custom_tab(tab: String) -> void:
	## Customize Rat: show one tab's contents (HATS, PAPER STOCKS, EMOTES).
	_custom_on = tab
	for t: String in _custom_tabs:
		(_custom_tabs[t] as Button).set_pressed_no_signal(t == tab)
	for c in _custom_body.get_children():
		c.queue_free()
	_preview_as.erase("hat")
	_preview_as.erase("stock")
	_preview_as.erase("emote")
	match tab:
		"hats":
			_custom_hats()
		"stocks":
			_custom_stocks()
		"emotes":
			_custom_emotes()


func _custom_hats() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_custom_body.add_child(grid)
	var group := ButtonGroup.new()
	_hat_buttons.clear()
	var current := Hats.worn()
	for id: String in Hats.LIST:
		var open := Hats.is_unlocked(id)
		var b := UiKit.button(String(Hats.NAMES[id]) if open else "Locked\n" + Hats.requirement(id), _pick_hat.bind(id), Vector2(178, 52))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == current
		if not open:
			b.tooltip_text = "%s: unlocks at %s in total (Achievements shows how close you are)" % [Hats.NAMES[id], Hats.requirement(id)]
			b.add_theme_font_size_override("font_size", 14)
			b.modulate = Color(1, 1, 1, 0.75)
			b.mouse_entered.connect(func() -> void: _preview_as["hat"] = id)   # (try it on in the preview)
			b.mouse_exited.connect(func() -> void: _preview_as.erase("hat"))
		var tex := Hats.icon(id, _team)
		if tex != null:
			b.icon = tex
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 36)
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		grid.add_child(b)
		_hat_buttons[id] = b
	var hint := UiKit.label("Bank cheese and earn scrap to unlock more. Everyone sees your hat online.", 14, UiKit.INK_MUTED)
	_custom_body.add_child(hint)
	(_hat_buttons[current] as Button).grab_focus()


func _custom_stocks() -> void:
	## Paper Stocks: the card your hat's edges are trimmed with. The hat's
	## outline and team colour stay as they are, whatever the stock.
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_custom_body.add_child(grid)
	var group := ButtonGroup.new()
	_stock_buttons.clear()
	var current := PaperStocks.worn()
	for id: String in PaperStocks.LIST:
		var open := PaperStocks.is_unlocked(id)
		var b := UiKit.button(String(PaperStocks.NAMES[id]) if open else "Locked\n" + PaperStocks.requirement(id), _pick_stock.bind(id), Vector2(178, 52))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == current
		b.add_theme_font_size_override("font_size", 13 if open else 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.icon = PaperStocks.swatch(id, 32)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.mouse_entered.connect(func() -> void: _preview_as["stock"] = id)   # (try it on in the preview)
		b.mouse_exited.connect(func() -> void: _preview_as.erase("stock"))
		b.focus_entered.connect(func() -> void: _preview_as["stock"] = id)
		if not open:
			b.tooltip_text = "%s: unlocks at %s in total" % [PaperStocks.NAMES[id], PaperStocks.requirement(id)]
			b.modulate = Color(1, 1, 1, 0.75)
		grid.add_child(b)
		_stock_buttons[id] = b
	var hint := UiKit.label("Your stock trims the edges of your hat (no hat, no trim - pick one under HATS).\nYour Wind-up Decoys wear it too. Unlock more by playing (Achievements shows the totals).", 14, UiKit.INK_MUTED)
	_custom_body.add_child(hint)
	(_stock_buttons[current] as Button).grab_focus()


func _custom_emotes() -> void:
	## Emotes: what each looks like, and how to do one in a match.
	var how := UiKit.label("In a match or the lobby: tap %s for your last emote, hold it for the emote wheel.\nController: hold Y for the ping wheel, then RB for emotes. Moving cancels an emote." % Inputs.key_name("emote_wheel"), 14, UiKit.INK_MUTED)
	_custom_body.add_child(how)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_custom_body.add_child(grid)
	var first: Button = null
	for id: String in Match.EMOTES:
		var b := UiKit.button("Try: " + String(CommsWheel.EMOTE_NAMES[id]), func() -> void:
			_preview_as["emote"] = id
			_preview_as["emote_t"] = 0.0, Vector2(178, 52))
		grid.add_child(b)
		if first == null:
			first = b
	var note := UiKit.label("With cheese in your paws only Cheer and Taunt work. Bonked mid-emote? You fly 25% further.", 13, UiKit.INK_MUTED)
	_custom_body.add_child(note)
	first.grab_focus()



func _show_achievements() -> void:
	## Achievements: lifetime totals from every finished match, milestones,
	## and how close each locked hat is.
	_clear()
	_page.add_child(UiKit.title_plate("Achievements", "", false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.add_child(row)
	# totals
	var totals := VBoxContainer.new()
	totals.add_theme_constant_override("separation", 6)
	row.add_child(totals)
	totals.add_child(UiKit.heading("All-time totals", 22))
	for k: String in Career.KEYS:
		var line := HBoxContainer.new()
		var name_l := UiKit.label(String(Career.NAMES[k]), 17)
		name_l.custom_minimum_size = Vector2(165, 0)
		line.add_child(name_l)
		var v := UiKit.heading(str(Career.total(k)), 17, UiKit.INK)
		v.custom_minimum_size = Vector2(56, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(v)
		totals.add_child(line)
	var note := UiKit.label("Every finished match counts\n(not the lobby or Learn to Play).", 13, UiKit.INK_MUTED)
	totals.add_child(note)
	# milestones
	var miles := VBoxContainer.new()
	miles.add_theme_constant_override("separation", 3)
	row.add_child(miles)
	var got := 0
	for a: Array in Career.ACHIEVEMENTS:
		if Career.total(a[2]) >= int(a[3]):
			got += 1
	miles.add_child(UiKit.heading("Milestones  %d / %d" % [got, Career.ACHIEVEMENTS.size()], 22))
	for a: Array in Career.ACHIEVEMENTS:
		var have := Career.total(a[2])
		var done := have >= int(a[3])
		# an inked check box: ticked in green when it's done
		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 6)
		var box := UiKit._texture(UiKit.tex("check_on.png" if done else "check_off.png"), Vector2(16, 16))
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mrow.add_child(box)
		var l := UiKit.label(String(a[0]) + "  -  " + String(a[1]) +
			("" if done else "  (%d/%d)" % [have, int(a[3])]), 14, UiKit.INK if done else UiKit.INK_MUTED)
		if done:
			l.add_theme_font_override("font", UiKit.display_font())
		mrow.add_child(l)
		miles.add_child(mrow)
	# hats
	var hats := VBoxContainer.new()
	hats.add_theme_constant_override("separation", 3)
	row.add_child(hats)
	hats.add_child(UiKit.heading("Hats", 22))
	for id: String in Hats.UNLOCK:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		icon.texture = Hats.icon(id, int(Config.get_value("last_team")))
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		line.add_child(icon)
		var open := Hats.is_unlocked(id)
		var nl := UiKit.label(String(Hats.NAMES[id]), 14, UiKit.INK)
		nl.custom_minimum_size = Vector2(104, 0)
		line.add_child(nl)
		if open:
			line.add_child(UiKit.heading("Unlocked", 14, UiKit.STAMP.darkened(0.25)))
		else:
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(48, 10)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.value = Hats.progress(id)
			bar.add_theme_stylebox_override("background", UiKit.box(UiKit.KRAFT.darkened(0.1), UiKit.INK_MUTED, 4, 1, 0))
			bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.GOLD, UiKit.GOLD.darkened(0.25), 4, 1, 0))
			line.add_child(bar)
			line.add_child(UiKit.label(Hats.requirement(id).replace(" + ", "+"), 13, UiKit.INK_MUTED))
		hats.add_child(line)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 12)
	_page.add_child(brow)
	var back := UiKit.button("Back", _show_home, Vector2(160, 44))
	brow.add_child(back)
	brow.add_child(flagged(UiKit.deeper(UiKit.button("Ant Farm Replays", _show_replays, Vector2(230, 44))), "green", true))
	_back = _show_home
	back.grab_focus()


func _show_replays() -> void:
	## Achievements > Ant Farm Replays: the last MatchRecorder.KEEP matches,
	## newest first. Opening one rebuilds its map from the seed (a moment).
	## A debug build adds a made-up 10-minute match to try the replay with.
	_clear()
	_page.add_child(UiKit.title_plate("Ant Farm Replays", "", false))
	var files := MatchRecorder.list()
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 380)
	sc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var first: Button = null
	for path in files:
		var log := MatchRecorder.load_file(path)
		if log == null:
			continue
		var b := UiKit.deeper(UiKit.button(replay_line(log), _open_replay.bind(path), Vector2(740, 42)))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(b)
		if first == null:
			first = b
	if files.is_empty():
		var none := UiKit.label("No replays yet. Every finished match is kept here (the last %d)." % MatchRecorder.KEEP, 16, UiKit.INK)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(none)
	_replay_note = UiKit.label("", 16, UiKit.INK)
	_replay_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(_replay_note)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 12)
	_page.add_child(brow)
	var back := UiKit.button("Back", _show_achievements, Vector2(160, 44))
	brow.add_child(back)
	if OS.is_debug_build():
		brow.add_child(UiKit.deeper(UiKit.button("Fake 10-min match (debug)", _open_replay.bind(""), Vector2(280, 44))))
	_back = _show_achievements
	(first if first != null else back).grab_focus()


static func replay_line(log: ReplayLog) -> String:
	var sc := log.final_scores()
	var d := log.duration_ms()
	return "%s    %s    seed %d    Blue %d - %d Red    %d:%02d" % [ReplayLog.when(String(log.meta.get("started", ""))),
		ServerList.MODES.get(String(log.meta.get("mode", "race")), "Match"), int(log.meta.get("seed", 0)),
		sc.x, sc.y, d / 60000, (d / 1000) % 60]


func _open_replay(path: String) -> void:
	## "" opens a made-up match (MatchRecorder.fake_log).
	var log := MatchRecorder.fake_log(10.0) if path == "" else MatchRecorder.load_file(path)
	if log == null:
		return
	if _replay_note != null and is_instance_valid(_replay_note):
		_replay_note.text = ""
	var start := MatchRecorder.start_map(log)
	if start.is_empty():
		return
	if ReplayLog.map_hash(start) != String(log.meta.get("map_hash", "")):
		if String((log.meta.get("settings", {}) as Dictionary).get("map_file", "")) != "":
			if _replay_note != null and is_instance_valid(_replay_note):
				_replay_note.text = "That match's saved map has changed, or isn't on this computer."
			return
		Log.warn("replay: the map rebuilt from seed %d differs from the recorded one (another version?)" % int(log.meta.get("seed", 0)))
	var s := ReplayScreen.open(self, log, start)
	s.closed.connect(func() -> void:
		if is_inside_tree():
			UiKit.focus_first(_page))


func _pick_hat(id: String) -> void:
	if not Hats.is_unlocked(id):
		if _hat_buttons.has(Hats.worn()):
			(_hat_buttons[Hats.worn()] as Button).button_pressed = true
		_preview_as["hat"] = id   # (a look at it, still locked)
		return
	_preview_as.erase("hat")
	Config.set_value("hat", Hats.clean(id))
	Config.save()
	if _hat_buttons.has(id):
		(_hat_buttons[id] as Button).button_pressed = true


func _pick_stock(id: String) -> void:
	if not PaperStocks.is_unlocked(id):
		if _stock_buttons.has(PaperStocks.worn()):
			(_stock_buttons[PaperStocks.worn()] as Button).button_pressed = true
		_preview_as["stock"] = id   # (a look at it, still locked)
		return
	Config.set_value("paper_stock", PaperStocks.clean(id))
	Config.save()
	if _stock_buttons.has(id):
		(_stock_buttons[id] as Button).button_pressed = true


func _animate_preview(delta: float) -> void:
	## The rat in the preview: idle, a little run, a hop, round again.
	_preview_as["t"] = float(_preview_as["t"]) + delta
	var t := float(_preview_as["t"])
	var anim: String = ["idle", "idle", "run", "jump"][int(t / 1.6) % 4]
	var frame := int(t * float(RatSprite.FPS[anim])) % int(RatSprite.FRAMES[anim])
	if _preview_as.has("emote"):
		# trying an emote: it plays once, then back to the loop
		_preview_as["emote_t"] = float(_preview_as["emote_t"]) + delta
		var et := float(_preview_as["emote_t"])
		anim = String(RatSprite.EMOTE_ANIM[_preview_as["emote"]])
		frame = int(et * float(RatSprite.FPS[anim])) % int(RatSprite.FRAMES[anim])
		if _preview_as["emote"] == "flop":
			frame = mini(int(et * float(RatSprite.FPS[anim])), int(RatSprite.FRAMES[anim]) - 1)
		if et > Match.EMOTE_TIME:
			_preview_as.erase("emote")
	var hat := String(_preview_as.get("hat", Hats.worn()))
	var stock := String(_preview_as.get("stock", PaperStocks.worn()))
	var cls := String(_preview_as["class"])
	var team := int(_preview_as["team"])
	var view := String(_preview_as["view"])
	var tex := RatSprite._frame(cls, team, anim, frame, view, hat, stock) if view != "side" else null
	if tex == null:
		tex = RatSprite._frame(cls, team, anim, frame, "side", hat, stock)
	_preview.texture = tex


# ---------------------------------------------------------------- online

func _show_online() -> void:
	_clear()
	_hosting = false
	_page.add_child(UiKit.title_plate("Play Online", "", false))
	_name_edit = LineEdit.new()
	_name_edit.max_length = Net.NAME_MAX
	_name_edit.placeholder_text = "your rat's name"
	_name_edit.text = String(Config.get_value("player_name"))
	if _name_edit.text == "":
		# a ready-made name, so a controller never has to type one (on Steam: your Steam name)
		_name_edit.text = SteamLink.persona if SteamLink.persona != "" else suggested_name()
	_name_edit.custom_minimum_size = Vector2(260, 34)
	_page.add_child(UiKit.row(UiKit.label("Name"), _name_edit))
	# team and class share one row, so the page keeps room for its Back and Host buttons at 720p
	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 6)
	_team_buttons.clear()
	for t in 2:
		var b := UiKit.button(Match.TEAM_NAMES[t], _pick_team.bind(t), Vector2(92, 36))
		b.toggle_mode = true
		b.add_theme_color_override("font_color", UiKit.TEAM[t])
		b.add_theme_color_override("font_pressed_color", UiKit.team_ink(t))
		picks.add_child(b)
		_team_buttons.append(b)
	picks.add_child(VSeparator.new())
	_class_buttons.clear()
	for id: String in ClassDefs.ORDER:
		var cb := Icons.on_button(UiKit.button(ClassDefs.CLASSES[id]["name"], _pick_class.bind(id), Vector2(104, 36)), id, true, 22)
		cb.toggle_mode = true
		picks.add_child(cb)
		_class_buttons[id] = cb
	_page.add_child(UiKit.row(UiKit.label("Team & class"), picks))
	_blurb = UiKit.wrapped("", 14, UiKit.INK_MUTED)
	_page.add_child(_blurb)
	_kit_row = VBoxContainer.new()
	_page.add_child(_kit_row)
	_pick_team(_team)
	_pick_class(_class)

	var head := HBoxContainer.new()
	var title := UiKit.heading("Public servers", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.button("Refresh", _refresh_servers, Vector2(130, 38)))
	_page.add_child(head)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiKit.well(10))
	_page.add_child(well)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 6)
	well.add_child(wv)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	for c: Array in [["Server", 0, true], ["Status", 240, false], ["Ping", 80, false], ["", 140, false]]:
		var l := UiKit.label(String(c[0]), 15, UiKit.AMBER)
		l.add_theme_font_override("font", UiKit.pixel_font())
		l.custom_minimum_size = Vector2(float(c[1]), 0)
		if bool(c[2]):
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(l)
	wv.add_child(cols)
	wv.add_child(HSeparator.new())
	var sc := UiKit.scroll(96)
	_server_list = sc[1]
	wv.add_child(sc[0])
	_server_list.add_child(UiKit.label("Looking for servers...", 15, UiKit.INK_MUTED))
	_fetch_servers()

	_address_edit = LineEdit.new()
	_address_edit.placeholder_text = "address, address:port or wss://..."
	_address_edit.text = String(Config.get_value("last_address"))
	_address_edit.custom_minimum_size = Vector2(300, 34)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	join_row.add_child(_address_edit)
	join_row.add_child(UiKit.primary(UiKit.deeper(UiKit.button("Join", func() -> void: _join(_address_edit.text), Vector2(140, 40))), 20))
	_page.add_child(UiKit.row(UiKit.label("Join by address"), join_row))
	if SteamLink.present:
		var steam_line := UiKit.wrapped(steam_line_text(), 14, UiKit.INK_MUTED)
		steam_line.name = "SteamLine"
		_page.add_child(steam_line)
	_status = UiKit.wrapped("", 15, UiKit.INK)
	_page.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	var back := UiKit.button("Back", _show_home, Vector2(160, 46))
	back.name = "OnlineBack"
	buttons.add_child(back)
	if Net.enet_available():   # a browser can't open a server, only join WebSocket ones
		var host := UiKit.primary(Icons.on_button(UiKit.deeper(UiKit.button("Host Game...", _show_host_setup, Vector2(230, 46))), "cheese"), 20)
		host.name = "HostGame"
		host.tooltip_text = "Open your own server for a Cheese Race, Scrap Race, Capture the Cheese or the Menagerie"
		buttons.add_child(host)
		var free := Icons.on_button(UiKit.deeper(UiKit.button("Host Free Build...", _host_free, Vector2(230, 46))), "hammer")
		free.name = "HostFreeBuild"
		free.tooltip_text = "Open a Free Build sandbox your friends can join: everyone builds with everything"
		buttons.add_child(free)
	_page.add_child(buttons)
	_back = _show_home
	if Inputs.pad_active:
		_team_buttons[_team].grab_focus()   # typing needs the on-screen keyboard: start on the buttons
	else:
		_name_edit.grab_focus()


static func steam_line_text() -> String:
	## The Play Online page's line about Steam (Steam builds only).
	if SteamLink.on:
		return "Steam friends: host a game, then Pause > Invite friends. To join a friend, accept their invite or press Join Game on them in Steam."
	return "Steam invites are off: %s" % (SteamLink.why if SteamLink.why != "" else "Steam isn't running.")


static func suggested_name() -> String:
	const PARTS := ["Whisker", "Nibbles", "Squeak", "Burrow", "Cheddar", "Scamper", "Gnaw", "Pip"]
	return Net.clean_name("%s%d" % [PARTS[randi() % PARTS.size()], randi_range(10, 99)])


func _host_free() -> void:
	## A creative sandbox friends can join: everyone builds with everything.
	if not _save_identity():
		return
	_show_free(true)


func _save_identity() -> bool:
	var n := Net.clean_name(_name_edit.text) if _name_edit != null and is_instance_valid(_name_edit) else Net.player_name
	if n == "":
		if _status != null and is_instance_valid(_status):
			_status.text = "Pick a name first."
		return false
	Net.player_name = n
	Config.set_value("player_name", n)
	Config.set_value("last_team", _team)
	Config.set_value("last_class", _class)
	Config.save()
	return true


static func split_address(text: String) -> Array:
	## "host", "host:port" or "[ipv6]:port" -> [host, port]
	var t := text.strip_edges()
	var port := Net.DEFAULT_PORT
	if t.begins_with("["):
		var close := t.find("]")
		if close > 0:
			var rest := t.substr(close + 1)
			if rest.begins_with(":") and rest.substr(1).is_valid_int():
				port = rest.substr(1).to_int()
			return [t.substr(1, close - 1), port]
	if t.count(":") == 1:
		var parts := t.split(":")
		if parts[1].is_valid_int():
			port = parts[1].to_int()
		return [parts[0], port]
	return [t, port]


func _join(address: String) -> void:
	if not _save_identity():
		return
	var hp := [address.strip_edges(), 0] if Net.is_ws_url(address) else split_address(address)
	if String(hp[0]) == "":
		_status.text = "Type the server's address (ask the host for it)."
		return
	Config.set_value("last_address", address.strip_edges())
	Config.save()
	var err := Net.join(String(hp[0]), int(hp[1]), {"name": Net.player_name, "team": _team, "class": _class,
		"hat": Hats.worn(), "stock": PaperStocks.worn()})
	if err != "":
		_status.text = err
		return
	_status.text = "Connecting to %s ..." % (String(hp[0]) if Net.is_ws_url(address) else "%s:%d" % [hp[0], hp[1]])
	var waiting := _status
	Net.join_failed.connect(func(reason: String) -> void:
		if is_instance_valid(waiting):
			waiting.text = reason, CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	if _preview != null and is_instance_valid(_preview):
		_animate_preview(delta)
	# joining: the map arrives in parts after the server seats us
	var got := Net.join_progress()
	if got >= 0.0 and _status != null and is_instance_valid(_status):
		_status.text = "Joined - downloading the map... %d%%" % roundi(got * 100.0)


func _refresh_servers() -> void:
	if _server_list == null or not is_instance_valid(_server_list):
		return
	for c in _server_list.get_children():
		c.queue_free()
	_server_list.add_child(UiKit.label("Looking for servers...", 15, UiKit.INK_MUTED))
	_fetch_servers()


func _fetch_servers() -> void:
	var url := ServerList.list_url()
	if not url.begins_with("http"):   # a local file (testing your own list)
		_show_servers.call_deferred(FileAccess.get_file_as_string(url))
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		_show_servers(body.get_string_from_utf8() if result == HTTPRequest.RESULT_SUCCESS and code == 200 else ""))
	if http.request(url) != OK:
		http.queue_free()
		_show_servers("")


func _show_servers(json_text: String) -> void:
	if _server_list == null or not is_instance_valid(_server_list):
		return
	for c in _server_list.get_children():
		c.queue_free()
	_server_rows.clear()
	for entry: Dictionary in ServerList.parse(json_text):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var title := String(entry["name"]) + ("   (%s)" % entry["region"] if String(entry["region"]) != "" else "")
		var name_l := UiKit.label(title, 16)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		row.add_child(name_l)
		var state := UiKit.label("checking...", 15, UiKit.INK_MUTED)
		state.custom_minimum_size = Vector2(240, 0)
		state.clip_text = true
		row.add_child(state)
		var ping := UiKit.label("", 15, UiKit.INK_MUTED)
		ping.custom_minimum_size = Vector2(80, 0)
		row.add_child(ping)
		var join := UiKit.deeper(UiKit.button("Join", _join.bind(String(entry["join"])), Vector2(140, 36)))
		var why := ServerList.why_not(entry, null)
		if why != "":
			join.text = why
			join.disabled = true
		row.add_child(join)
		_server_list.add_child(row)
		_server_rows.append([entry, state, ping, join])
		_fetch_status(entry, state, ping, join)
	if _server_rows.is_empty():
		# the empty state: say so plainly, and what to do instead
		var empty := VBoxContainer.new()
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(0, 110)
		var e1 := Icons.rect("online", 36)
		e1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		empty.add_child(e1)
		var e2 := UiKit.heading("No public servers right now", 19, UiKit.INK)
		e2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(e2)
		var e3 := UiKit.label("Join a friend by address below, or host your own game.", 15, UiKit.INK_MUTED)
		e3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(e3)
		_server_list.add_child(empty)


func _fetch_status(entry: Dictionary, state: Label, ping: Label, join: Button) -> void:
	## Each row asks its server how it's doing, and times the answer.
	var url := String(entry.get("status", ""))
	if url == "":
		state.text = "no status page"
		return
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var t0 := Time.get_ticks_msec()
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if not is_instance_valid(state):
			return
		var st: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
		if not (st is Dictionary):
			state.text = "not answering"
			state.add_theme_color_override("font_color", UiKit.team_ink(1))
			return
		state.text = ServerList.describe(st)
		state.add_theme_color_override("font_color", UiKit.STAMP)
		ping.text = "~%d ms" % ServerList.ping_ms(float(Time.get_ticks_msec() - t0), url)
		var why := ServerList.why_not(entry, st)
		if why != "":
			join.text = why
			join.disabled = true)
	if http.request(url) != OK:
		http.queue_free()
		state.text = "no status page"
