class_name UiKit
## The shared look of every menu, dialog and HUD piece: art and office-supply
## papercraft. Dark ink (#241C15) on light paper - kraft cardboard frames,
## cream ruled index cards, yellow sticky notes, white graph paper, manila
## folders on a teal cutting mat - held on with masking tape, binder clips,
## paperclips and brass brads. Buttons are index cards, the main action a
## sticky note, BUY / START a green rubber stamp, Close a red sticker.
##
## The paper pieces are 9-slices in assets/ui/office_supply/ (cut from the
## Office Supply UI Kit). The theme is built here and saved as
## res://assets/ui/paper_office_theme.tres (tools/make_paper_theme.gd), which
## the project uses as its global theme, so any control anywhere is paper.
## Text is Fredoka (buttons, tabs, headings, numbers) and Nunito (body), with
## no outlines on ink-on-paper text.

# ---- the kit's palette -------------------------------------------------------
const INK := Color("241c15")           # text on every paper surface
const INK_MUTED := Color("5c4d3e")     # captions, counts, subtitles
const CREAM := Color("faf4e6")         # index cards, buttons, the active pocket
const MANILA := Color("e9d4b0")        # folder bodies, secondary panels
const KRAFT := Color("c8a679")         # clipboards, pinboards, inactive pockets, coasters
const STICKY := Color("f6df6f")        # Favorites, Recommended, the main button
const MAT := Color("2d6a5e")           # the cutting-mat backdrop behind full-screen menus
const STAMP := Color("2e8b57")         # BUY / START / READY stamps; "good" notices
const STICKER := Color("d9483b")       # Close / Quit / Cancel; danger
const GOLD := Color("e6a817")          # selection, the favourite star, cheese / MVP accents
const AMBER := Color("8a5a0a")         # gold that reads as text on paper (scrap, prices)
const STAMINA := Color("e88b28")       # the stamina bar
const BOOST := Color("f06eaa")         # ...during a mushroom boost
const TEAM_TAG := [Color("2f74c0"), Color("c93b3b")]   # team tags, ribbons, accents
## The rats' own team hues in the world (the rat sprites recolour by these).
const TEAM := [Color(0.35, 0.58, 0.98), Color(0.95, 0.38, 0.33)]
## Text sitting on a coloured sticker: white with a soft dark drop shadow.
const ON_STICKER := Color(1, 1, 1)
const SHADOW := Color(0.14, 0.09, 0.05, 0.55)
# (the old names, kept so nothing outside reads a missing constant)
const PAPER := INK
const BRASS := AMBER
const GOLD_TEXT := INK
const OUTLINE := Color(0, 0, 0, 0)
const WOOD_DARK := KRAFT
const WOOD := MANILA
const WOOD_LIGHT := CREAM

static var _theme: Theme
static var _display: Font
static var _body: Font
static var _styles: Dictionary = {}


static func clear_cache() -> void:
	_theme = null
	_display = null
	_body = null
	_styles.clear()

const GLOW := 0              # (wood buttons drew a glow outside the frame; paper doesn't)
const BTN_EDGE := 12
const UI_DIR := "res://assets/ui/"
const PAPER_DIR := "res://assets/ui/office_supply/"
const THEME_FILE := "res://assets/ui/paper_office_theme.tres"
## Every menu panel is this size - the main menu's pages, the in-game menu's
## tabs and the Esc menu - so moving between them never resizes the window.
const MENU_SIZE := Vector2(1040, 700)

## The paper pieces: file, texture margins [left, top, right, bottom] (the
## baked shadow included), how far the art's shadow pad reaches outside the
## control (so the paper's edge is the control's edge), and whether the middle
## tiles (paper grain, ruled lines and grids stay crisp at any size).
const PIECES := {
	"kraft": ["panel_kraft_cardboard.png", [38, 38, 38, 38], 8, true],
	"card": ["panel_ruled_index_card.png", [38, 58, 38, 38], 8, true],
	"sticky": ["panel_yellow_sticky_note.png", [38, 38, 38, 44], 8, true],
	"sticky_curl": ["sticky_curl.png", [20, 20, 50, 50], 2, false],   # (the HUD's note: its bottom right corner curls up)
	"graph": ["panel_graph_paper.png", [38, 38, 38, 38], 8, true],
	"mat": ["panel_teal_cutting_mat.png", [44, 44, 44, 44], 8, true],
	"manila": ["panel_manila_cardstock.png", [38, 38, 38, 38], 8, true],
	"btn_card": ["btn_card.png", [14, 14, 14, 14], 4, false],
	"btn_card_hover": ["btn_card_hover.png", [14, 14, 14, 14], 4, false],
	"btn_sticky": ["btn_sticky.png", [14, 14, 14, 14], 4, false],
	"btn_kraft": ["btn_kraft.png", [14, 14, 14, 14], 4, false],
	"btn_manila": ["btn_manila.png", [14, 14, 14, 14], 4, false],
	"btn_graph": ["btn_graph.png", [14, 14, 14, 14], 4, false],
	"chip_cream": ["chip_cream.png", [12, 12, 12, 12], 4, false],
	"chip_sticky": ["chip_sticky.png", [12, 12, 12, 12], 4, false],
	"chip_kraft": ["chip_kraft.png", [12, 12, 12, 12], 4, false],
	"stamp": ["btn_stamp.png", [22, 22, 22, 22], 0, false],
	"stamp_hover": ["btn_stamp_hover.png", [22, 22, 22, 22], 0, false],
	"sticker": ["sticker_red.png", [34, 16, 16, 16], 0, false],
	"keycap": ["keycap.png", [9, 8, 9, 10], 0, false],
	"coaster": ["coaster.png", [60, 60, 60, 60], 0, false],
}
## The coloured folder tabs (ftab_<name>.png) and the little flag tabs
## (flag_<name>.png) that mark menu buttons.
const TAB_COLORS := ["manila", "yellow", "blue", "peach", "green", "lilac"]
const FLAG_COLORS := ["red", "blue", "green", "pink", "orange", "teal", "purple", "yellow"]


static func paper(kind: String, pad_h := -1, pad_v := -1, tint := Color(1, 1, 1)) -> StyleBox:
	## A paper piece as a 9-slice (see PIECES), its content padded `pad_h` /
	## `pad_v` (or a sensible default), optionally tinted. Falls back to a flat
	## box of the same colour if the art is missing.
	var key := "%s/%d/%d/%s" % [kind, pad_h, pad_v, tint.to_html()]
	if _styles.has(key):
		return _styles[key]
	var piece: Array = PIECES.get(kind, [])
	var file := String(piece[0]) if not piece.is_empty() else "ftab_%s.png" % kind.trim_prefix("tab_")
	var margins: Array = piece[1] if not piece.is_empty() else [16, 14, 16, 6]
	var shadow := int(piece[2]) if not piece.is_empty() else 4
	var tile := bool(piece[3]) if not piece.is_empty() else false
	var big := int(margins[0]) >= 30
	var ph := pad_h if pad_h >= 0 else (26 if big else 12)
	var pv := pad_v if pad_v >= 0 else (22 if big else 7)
	var path := PAPER_DIR + file
	var s: StyleBox
	if ResourceLoader.exists(path):
		var t := StyleBoxTexture.new()
		t.texture = load(path)
		t.texture_margin_left = float(margins[0])
		t.texture_margin_top = float(margins[1])
		t.texture_margin_right = float(margins[2])
		t.texture_margin_bottom = float(margins[3])
		t.set_expand_margin_all(shadow)
		if tile:
			t.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			t.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		t.modulate_color = tint
		s = t
	else:
		s = box(_flat_color(kind) * tint, INK_MUTED, 6, 1, 0)
	s.content_margin_left = ph
	s.content_margin_right = ph
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	_styles[key] = s
	return s


static func _flat_color(kind: String) -> Color:
	if kind.contains("kraft") or kind == "coaster":
		return KRAFT
	if kind.contains("sticky"):
		return STICKY
	if kind.contains("mat"):
		return MAT
	if kind.contains("manila") or kind.begins_with("tab"):
		return MANILA
	if kind.contains("stamp"):
		return CREAM
	if kind.contains("sticker"):
		return STICKER
	return CREAM


static func team_panel() -> StyleBox:
	## The menu window: a kraft cardboard board (the old wood panel's job).
	return paper("kraft", 26, 22)


static func well(pad := 12) -> StyleBox:
	## An inner card on a board: a cream ruled index card.
	return paper("card", pad + 6, pad + 4)


static func sheet(pad := 14) -> StyleBox:
	## A page of text or settings: white graph paper.
	return paper("graph", pad + 8, pad + 6)


static func box(bg: Color, border: Color, radius := 8, width := 2, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func skin(file: String, edge: int, fallback: StyleBox, pad_h := 12, pad_v := 8, _glow := 0) -> StyleBox:
	## (The wood-era 9-slice loader.) The old wood art is retired: the names
	## map onto paper pieces, anything else gets `fallback`.
	var map := {"btn_normal.png": "btn_card", "btn_hover.png": "btn_card_hover", "btn_selected.png": "btn_sticky",
		"btn_disabled.png": "btn_manila", "chip.png": "chip_cream", "plaque.png": "chip_cream", "field.png": "chip_cream",
		"slot.png": "btn_kraft", "slot_on.png": "btn_card", "hud_plate.png": "chip_cream", "keycap.png": "keycap",
		"btn_gold.png": "btn_sticky", "btn_gold_hover.png": "btn_sticky", "btn_gold_pressed.png": "btn_sticky"}
	if map.has(file):
		return paper(String(map[file]), pad_h, pad_v)
	var path := UI_DIR + file
	if not ResourceLoader.exists(path):
		return fallback
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.set_texture_margin_all(edge)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


const GLYPHS := {"D-pad Up": "dpad_up.png", "D-pad Down": "dpad_down.png", "D-pad Left": "dpad_left.png", "D-pad Right": "dpad_right.png"}


static var _glyphs: Dictionary = {}   # (kept loaded: a texture only drawn in _draw would be freed right after)


static func glyph(key: String) -> Texture2D:
	## A controller button drawn instead of spelled out (the D-pad's arms),
	## so a key cap is the same size on a controller as on a keyboard; null
	## for a key that reads fine as text.
	if not GLYPHS.has(key):
		return null
	if not _glyphs.has(key):
		_glyphs[key] = tex(String(GLYPHS[key]))
	return _glyphs[key]


static func tex(file: String) -> Texture2D:
	## A piece of art: the office-supply folder first, then assets/ui/.
	var map := {"arrow_down.png": "arrow_ink.png"}
	var f := String(map.get(file, file))
	for dir: String in [PAPER_DIR, UI_DIR]:
		if ResourceLoader.exists(dir + f):
			return load(dir + f)
	return null


const DISPLAY_FONT := "res://assets/fonts/Fredoka.ttf"
const BODY_FONT := "res://assets/fonts/Nunito.ttf"


static func _variable(path: String, weight: int) -> Font:
	if not ResourceLoader.exists(path):
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = load(path)
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return fv


static func display_font() -> Font:
	## Chunky, crisp and easy to read: buttons, tabs, headings, numbers, HUD
	## labels (Fredoka SemiBold, OFL).
	if _display == null:
		_display = _variable(DISPLAY_FONT, 600)
	return _display


static func body_font() -> Font:
	## Running text, descriptions, tooltips (Nunito Bold, OFL).
	if _body == null:
		_body = _variable(BODY_FONT, 700)
	return _body


static func pixel_font() -> Font:
	## (The old pixel face's name, kept for callers: now the display font. The
	## pixel-art Burrow Wars logo is a picture and keeps its own lettering.)
	return display_font()


static func team_ink(team: int) -> Color:
	## A team's colour dark enough to read as text on paper.
	return (TEAM_TAG[clampi(team, 0, 1)] as Color).darkened(0.12)


## The button states, the same everywhere:
##   normal      a cream index card
##   hovered     the card a touch brighter, lifted
##   focused     a coloured outline (keyboard / controller), also on hover,
##               coloured by what the button does (see HL_* below)
##   selected    a yellow sticky note (a toggled choice: a tab, a team...)
##   pressed     the same sticky note while it's held down
##   disabled    faded manila, muted ink
##   main action the big sticky note (UiKit.primary); BUY / START a green
##               rubber stamp (UiKit.stamp); Close / Quit a red sticker (UiKit.sticker)
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = build_theme()
	return _theme


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 17
	var normal := paper("btn_card", 14, 6)
	var hover := paper("btn_card_hover", 14, 6)
	var selected := paper("btn_sticky", 14, 6)
	var disabled := paper("btn_manila", 14, 6, Color(1, 1, 1, 0.7))
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		t.set_font("font", type, display_font())
		t.set_font_size("font_size", type, 19)
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, selected)
		t.set_stylebox("hover_pressed", type, selected)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())   # UiHighlight draws the ring
		t.set_color("font_color", type, INK)
		t.set_color("font_hover_color", type, INK)
		t.set_color("font_focus_color", type, INK)
		t.set_color("font_pressed_color", type, INK)
		t.set_color("font_hover_pressed_color", type, INK)
		t.set_color("font_disabled_color", type, Color(INK_MUTED, 0.75))
		t.set_color("icon_normal_color", type, Color.WHITE)
		t.set_color("icon_disabled_color", type, Color(1, 1, 1, 0.5))
		t.set_constant("outline_size", type, 0)
		t.set_constant("h_separation", type, 8)
	var arrow := tex("arrow_ink.png")
	if arrow != null:
		t.set_icon("arrow", "OptionButton", arrow)
	t.set_stylebox("panel", "PanelContainer", team_panel())
	t.set_stylebox("panel", "Panel", team_panel())
	# progress: a kraft groove filling with gold
	t.set_stylebox("background", "ProgressBar", box(KRAFT.darkened(0.12), INK_MUTED, 5, 1, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, GOLD.darkened(0.25), 5, 1, 0))
	t.set_color("font_color", "ProgressBar", INK)
	t.set_font("font", "Label", body_font())
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("font_outline_color", "Label", SHADOW)
	t.set_constant("outline_size", "Label", 0)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("normal_font", "RichTextLabel", body_font())
	t.set_font("bold_font", "RichTextLabel", display_font())
	t.set_color("font_shadow_color", "RichTextLabel", Color(0, 0, 0, 0))
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	var field := paper("chip_cream", 12, 7)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", paper("chip_cream", 12, 7, Color(0.92, 0.9, 0.86)))
	t.set_stylebox("focus", "LineEdit", focus_ring())
	t.set_font("font", "LineEdit", body_font())
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK_MUTED, 0.75))
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", Color(GOLD, 0.45))
	# check boxes: crisp ink boxes with a green tick; no button frame
	t.set_font("font", "CheckBox", body_font())
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", INK)
	t.set_color("font_focus_color", "CheckBox", INK)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", INK)
	t.set_color("font_disabled_color", "CheckBox", Color(INK_MUTED, 0.7))
	for state: String in ["normal", "pressed", "disabled"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckBox", box(Color(GOLD, 0.16), Color(0, 0, 0, 0), 6, 0, 4))
	t.set_stylebox("hover_pressed", "CheckBox", box(Color(GOLD, 0.16), Color(0, 0, 0, 0), 6, 0, 4))
	t.set_constant("outline_size", "CheckBox", 0)
	var on := tex("check_on.png")
	var off := tex("check_off.png")
	if on != null and off != null:
		for type: String in ["CheckBox", "PopupMenu"]:
			t.set_icon("checked", type, on)
			t.set_icon("unchecked", type, off)
		t.set_icon("checked_disabled", "CheckBox", on)
		t.set_icon("unchecked_disabled", "CheckBox", off)
	# sliders: a kraft groove, gold up to the cheese-wedge knob (kept)
	t.set_stylebox("slider", "HSlider", _groove(KRAFT.darkened(0.08)))
	var fill := _groove(GOLD)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := tex("slider_knob.png")
	if knob != null:
		for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
			t.set_icon(icon, "HSlider", knob)
	# drop-down lists and tooltips: cream cards, dark ink
	t.set_stylebox("panel", "PopupMenu", paper("chip_cream", 10, 8))
	t.set_stylebox("hover", "PopupMenu", box(Color(STICKY, 0.9), Color(GOLD, 0.9), 4, 1, 4))
	t.set_font("font", "PopupMenu", body_font())
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_color("font_disabled_color", "PopupMenu", INK_MUTED)
	t.set_color("font_separator_color", "PopupMenu", INK_MUTED)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("panel", "TooltipPanel", paper("chip_cream", 12, 8))
	t.set_font("font", "TooltipLabel", body_font())
	t.set_font_size("font_size", "TooltipLabel", 15)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	# scroll bars: a kraft strip, an ink-brown thumb
	for bar: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, box(Color(KRAFT, 0.45), Color(0, 0, 0, 0), 4, 0, 4))
		t.set_stylebox("grabber", bar, box(INK_MUTED, INK_MUTED, 4, 0, 4))
		t.set_stylebox("grabber_highlight", bar, box(INK_MUTED.darkened(0.2), INK, 4, 0, 4))
		t.set_stylebox("grabber_pressed", bar, box(INK, INK, 4, 0, 4))
	var line := StyleBoxLine.new()
	line.color = Color(INK_MUTED, 0.45)
	line.thickness = 2
	t.set_stylebox("separator", "HSeparator", line)
	var vline := StyleBoxLine.new()
	vline.color = Color(INK_MUTED, 0.45)
	vline.thickness = 2
	vline.vertical = true
	t.set_stylebox("separator", "VSeparator", vline)
	# a ring shows where a controller's focus is: a check box is a Button
	# (UiHighlight draws its yellow ring); a slider switches a value (yellow)
	t.set_stylebox("focus", "CheckBox", StyleBoxEmpty.new())
	for type: String in ["HSlider", "RichTextLabel"]:
		t.set_stylebox("focus", type, focus_ring(HL_SWITCH))
	return t


static func _groove(c: Color) -> StyleBox:
	var s := box(c, INK_MUTED.darkened(0.1), 6, 2, 0)
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


static func _set_styles(b: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())   # UiHighlight draws the ring


static func _text_color(b: Button, c: Color) -> void:
	for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)


static func primary(b: Button, font_size := 24) -> Button:
	## The page's main action: a big yellow sticky note.
	_set_styles(b, paper("btn_sticky", 16, 8), paper("btn_sticky", 16, 8, Color(1.04, 1.02, 0.94)), paper("btn_sticky", 16, 8, Color(0.93, 0.9, 0.82)))
	_text_color(b, INK)
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", display_font())
	return b


static func stamp(b: Button, font_size := 24) -> Button:
	## BUY / START / READY / NEXT GAME: a green rubber stamp on cream.
	_set_styles(b, paper("stamp", 22, 8), paper("stamp_hover", 22, 8), paper("stamp", 22, 8, Color(0.9, 0.95, 0.9)))
	_text_color(b, STAMP.darkened(0.12))
	b.add_theme_color_override("font_disabled_color", Color(INK_MUTED, 0.6))
	b.add_theme_stylebox_override("disabled", paper("stamp", 22, 8, Color(1, 1, 1, 0.55)))
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", _variable(DISPLAY_FONT, 700))
	return b


static func sticker(b: Button, font_size := 18) -> Button:
	## Close / Quit / Cancel / Leave: a red sticker tag, white text.
	_set_styles(b, paper("sticker", 14, 6), paper("sticker", 14, 6, Color(1.08, 1.04, 1.04)), paper("sticker", 14, 6, Color(0.88, 0.85, 0.85)))
	_text_color(b, ON_STICKER)
	b.add_theme_color_override("font_outline_color", SHADOW)
	b.add_theme_constant_override("outline_size", 3)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", display_font())
	if b.custom_minimum_size.x > 0.0:
		b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 120.0)
	return b


static func tab_button(b: Button, color: String, open := false) -> Button:
	## A folder tab: coloured cardstock with rounded top corners. A closed tab
	## is dimmer; the open one (`open`, or a toggle tab while pressed) is
	## bright. Works with toggle_mode buttons in a ButtonGroup.
	var dim := Color(0.86, 0.84, 0.8)
	var bright := paper("tab_" + color, 18, 6)
	_set_styles(b, bright if open else paper("tab_" + color, 18, 6, dim), paper("tab_" + color, 18, 6, Color(0.96, 0.95, 0.92)), bright)
	_text_color(b, INK)
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_font_override("font", display_font())
	return b


static func heading(text: String, size := 28, color := INK) -> Label:
	## A title in chunky dark ink (no outline).
	var l := label(text, size, color)
	l.add_theme_font_override("font", display_font())
	l.add_theme_constant_override("outline_size", 0)
	return l


static func caption(text: String, size := 14) -> Label:
	## Small muted ink: counts, subtitles, hints.
	return label(text, size, INK_MUTED)


static func title_plate(text: String, icon := "", banners := true) -> Control:
	## The page title: a cream label strip taped on with masking tape (a gold
	## star sticker at the end when `banners`).
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", paper("chip_cream", 30, 6))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	if icon != "":
		h.add_child(Icons.rect(icon, 28))
	h.add_child(heading(text, 30))
	plate.add_child(h)
	deco(plate, "tape.png", Vector2(0.5, 0.0), Vector2(78, 26), -3.0, Vector2(0, -7))   # (most of it on the board above: it must not cover the title's letters)
	if banners:
		deco(plate, "star_gold.png", Vector2(1.0, 0.0), Vector2(30, 29), 12.0, Vector2(2, -2))
	row.add_child(plate)
	return row


static func deco(holder: Control, file: String, anchor: Vector2, size: Vector2, degrees := 0.0, nudge := Vector2.ZERO) -> TextureRect:
	## Sticks a prop (tape, a clip, a brad, a star...) onto `holder` with its
	## centre at `anchor` (0..1 of the holder's rect) plus `nudge` pixels.
	## It ignores the mouse and never changes the holder's layout.
	var t := tex(file)
	var pin := Control.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.set_anchors_preset(Control.PRESET_FULL_RECT)
	pin.name = "Deco"
	var r := TextureRect.new()
	r.texture = t
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.anchor_left = anchor.x
	r.anchor_right = anchor.x
	r.anchor_top = anchor.y
	r.anchor_bottom = anchor.y
	r.offset_left = -size.x * 0.5 + nudge.x
	r.offset_right = size.x * 0.5 + nudge.x
	r.offset_top = -size.y * 0.5 + nudge.y
	r.offset_bottom = size.y * 0.5 + nudge.y
	r.pivot_offset = size * 0.5
	r.rotation_degrees = degrees
	pin.add_child(r)
	# (a PanelContainer stretches the pin over its whole rect, on top of the
	# content; a Box container would give it a row of its own instead)
	assert(holder is PanelContainer or not (holder is Container), "UiKit.deco: hang props on a PanelContainer or a plain Control")
	holder.add_child(pin)
	return r


static func tape(holder: Control, anchor := Vector2(0.5, 0.0), size := Vector2(90, 30), degrees := 0.0) -> TextureRect:
	## A strip of masking tape across `holder`'s edge.
	return deco(holder, "tape.png", anchor, size, degrees)


static func _texture(t: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = size
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return r


static func flag(color: String, size := Vector2(30, 14)) -> TextureRect:
	## A little coloured file-tab flag (marks a menu button or a section).
	var r := _texture(tex("flag_%s.png" % color), size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func chip(text: String, icon := "", width := 168.0, color := "") -> PanelContainer:
	## The tag a settings row is labelled with: a coloured sticky tab, an icon
	## and a word in ink.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", paper("tab_" + color if color != "" else "chip_sticky", 12, 5))
	p.custom_minimum_size = Vector2(width, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if icon != "":
		var r := Icons.rect(icon, 24) if not ClassDefs.CLASSES.has(icon) else _texture(Icons.class_tex(icon), Vector2(24, 24))
		h.add_child(r)
	var l := heading(text, 19)
	h.add_child(l)
	p.add_child(h)
	return p


static func divider() -> Control:
	## A dashed pencil line between groups of settings.
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 12)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.draw.connect(func() -> void:
		var y := c.size.y * 0.5
		c.draw_dashed_line(Vector2(4, y), Vector2(c.size.x - 4, y), Color(INK_MUTED, 0.55), 2.0, 10.0))
	return c


static func focus_ring(color := HL_SWITCH) -> StyleBox:
	## An outline just outside the control: unlike any other state.
	var f := box(Color(0, 0, 0, 0), color, 7, 3, 8)
	f.draw_center = false
	f.set_expand_margin_all(3)
	return f


## Highlight colours: the ring a button shows when it's hovered or has the
## keyboard / controller focus says what pressing it does.
##   yellow  "switch": changes something on this screen (a tab, a toggle, a
##           pick, a slider, an action that stays here). The default.
##   blue    "deeper": takes you on into another screen (Cheese Race, Play
##           Online, Start digging!, Rulez...). Tag it: UiKit.deeper(b).
##   red     "back": takes you back out (Back, Close, Cancel, Done, Resume,
##           Main menu, Quit...). Found from the label; UiKit.back(b) to tag.
## scripts/ui/ui_highlight.gd (an autoload) draws the ring on every Button.
const HL_SWITCH := Color("f2c12e")
const HL_DEEPER := Color("2f86e0")
const HL_BACK := Color("d9483b")
const HL_COLORS := {"switch": HL_SWITCH, "deeper": HL_DEEPER, "back": HL_BACK}
const BACK_WORDS := ["back", "< ", "close", "cancel", "done", "resume", "quit", "leave", "main menu"]


static func highlight(b: Button, role: String) -> Button:
	## Tags what pressing `b` does: "switch", "deeper" or "back".
	assert(HL_COLORS.has(role), "highlight role %s" % role)
	b.set_meta("highlight", role)
	b.queue_redraw()
	return b


static func deeper(b: Button) -> Button:
	## Pressing it goes on into another screen: a blue highlight.
	return highlight(b, "deeper")


static func back(b: Button) -> Button:
	## Pressing it goes back out: a red highlight.
	return highlight(b, "back")


static func highlight_role(b: Control) -> String:
	## What pressing `b` does: its tag, else "back" for a Back / Close /
	## Cancel... label, else "switch".
	if b.has_meta("highlight"):
		return String(b.get_meta("highlight"))
	if b is Button:
		var t := (b as Button).text.strip_edges().to_lower()
		for w: String in BACK_WORDS:
			# a whole word: "Back to the lobby" is, "Backpack" isn't
			if t.begins_with(w) and (t.length() == w.length() or not _is_letter(w.unicode_at(w.length() - 1)) or not _is_letter(t.unicode_at(w.length()))):
				return "back"
	return "switch"


static func _is_letter(c: int) -> bool:
	return (c >= 97 and c <= 122) or (c >= 65 and c <= 90)


static func highlight_color(b: Control) -> Color:
	return HL_COLORS[highlight_role(b)]


static func focusable(c: Node) -> bool:
	## Can a controller land on this? (Shown, enabled and takes focus.)
	if not (c is Control):
		return false
	var ctl := c as Control
	if ctl.focus_mode == Control.FOCUS_NONE or not ctl.is_visible_in_tree():
		return false
	return not (ctl is BaseButton and (ctl as BaseButton).disabled)


static func first_focusable(root: Node) -> Control:
	## The first control a controller can land on, in reading order.
	if root == null:
		return null
	for c in root.get_children():
		if focusable(c):
			return c
		var inner := first_focusable(c)
		if inner != null:
			return inner
	return null


static func focus_first(root: Node, prefer: Control = null) -> Control:
	## Puts the keyboard / controller focus on `prefer`, or else on the first
	## thing in `root` that can take it. Returns what got the focus.
	var target := prefer if prefer != null and is_instance_valid(prefer) and focusable(prefer) else first_focusable(root)
	if target != null:
		target.grab_focus()
	return target


static func is_pad_nav(event: InputEvent) -> bool:
	## A controller press that means "move around the menu" or "press it".
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion) or not event.is_pressed():
		return false
	for a: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next", "ui_focus_prev"]:
		if event.is_action_pressed(a):
			return true
	return false


static func label(text: String, size := 17, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrapped(text: String, size := 15, color := INK) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func button(text: String, on_press: Callable, min_size := Vector2(200, 42)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(on_press)
	return b


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme()
	return p


static func center_panel(parent: Control, width: float, height: float) -> VBoxContainer:
	## A centred dialog that always fits a 1280x720 logical viewport.
	## Returns the VBox to fill; the dialog root is vbox.get_meta("root").
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.04, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(dim)
	var p := panel()
	p.custom_minimum_size = Vector2(minf(width, 1200.0), minf(height, MENU_SIZE.y))
	holder.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(fixed_box(v))
	parent.add_child(holder)
	v.set_meta("root", holder)
	return v


static func fixed_box(content: Control) -> Control:
	## Holds a panel's content so the panel keeps exactly its set size: the
	## content fills the box, and anything too big is clipped (or scrolls)
	## inside it instead of stretching the panel.
	var box := Control.new()
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(content)
	return box


static func scroll(min_height: float) -> Array:
	## Returns [ScrollContainer, VBoxContainer inside it].
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, min_height)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true   # a controller moving down a long list scrolls it along
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return [sc, v]


static func slider(lo: float, hi: float, step: float, value: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.scrollable = false   # (the wheel scrolls the page past it, not the setting)
	s.custom_minimum_size = Vector2(220, 24)
	s.value_changed.connect(on_change)
	return s


static func row(left: Control, right: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	h.add_child(right)
	return h
