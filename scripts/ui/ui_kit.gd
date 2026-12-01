class_name UiKit
## Shared look for every menu: plank-wood panels with brass corner brackets,
## chunky beveled buttons (a gold glow on the selected one), a big gold button
## for the main action, cheese-knob sliders, brass dividers and title plates.
## The pieces are pixel art in assets/ui/ (drawn by tools/make_ui.py, paint
## over them to restyle), used as 9-slices so they fit any size; anything
## missing falls back to plain drawn boxes.

const WOOD_DARK := Color(0.16, 0.11, 0.07)
const WOOD := Color(0.33, 0.22, 0.13)
const WOOD_LIGHT := Color(0.47, 0.32, 0.19)
const BRASS := Color(0.87, 0.66, 0.26)
const PAPER := Color(0.96, 0.90, 0.76)
const INK := Color(0.18, 0.13, 0.09)
const TEAM := [Color(0.35, 0.58, 0.98), Color(0.95, 0.38, 0.33)]

static var _theme: Theme
static var _pixel: Font
static var _panel_style: StyleBoxTexture


static func clear_cache() -> void:
	_theme = null
	_pixel = null
	_panel_style = null

const PANEL_TEX := 256       # generated texture size (the fallback when the file is missing)
const PANEL_EDGE := 40       # 9-slice margin of assets/ui/panel_frame.png (border + corner brackets)
const BTN_EDGE := 12         # ...of the button pieces
const GLOW := 6              # the glow drawn outside a selected button's frame
const UI_DIR := "res://assets/ui/"
## Every menu panel is this size - the main menu's pages, the in-game menu's
## tabs and the Esc menu - so moving between them never resizes the window.
const MENU_SIZE := Vector2(1040, 700)
const GOLD_TEXT := Color(1.0, 0.95, 0.82)
const OUTLINE := Color(0.12, 0.07, 0.03)
const PANEL_RADIUS := 14.0
const PANEL_BORDER := 6.0


const PANEL_FILE := "res://assets/ui/panel_frame.png"


static func team_panel() -> StyleBoxTexture:
	## The menu panel: wood grain inside a blue/red diagonal frame. Drawn from
	## assets/ui/panel_frame.png (a 9-slice: the outer PANEL_EDGE pixels on
	## each side are the frame and corners, the middle stretches), or
	## generated here if that file is missing.
	if _panel_style != null:
		return _panel_style
	if ResourceLoader.exists(PANEL_FILE):
		var file_style := StyleBoxTexture.new()
		file_style.texture = load(PANEL_FILE)
		file_style.texture_margin_left = PANEL_EDGE
		file_style.texture_margin_right = PANEL_EDGE
		file_style.texture_margin_top = PANEL_EDGE
		file_style.texture_margin_bottom = PANEL_EDGE
		file_style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE   # (planks repeat, not stretch)
		file_style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		file_style.set_content_margin_all(26)
		_panel_style = file_style
		return file_style
	var n := PANEL_TEX
	var grain := FastNoiseLite.new()
	grain.seed = 7
	grain.frequency = 0.03
	grain.fractal_octaves = 3
	var fleck := FastNoiseLite.new()
	fleck.seed = 11
	fleck.frequency = 0.35
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var base := WOOD_DARK.lerp(WOOD, 0.38)
	var blue: Color = TEAM[0]
	var red: Color = TEAM[1]
	for y in n:
		for x in n:
			# distance inside a rounded rectangle (negative = outside)
			var qx := maxf(absf(float(x) + 0.5 - n * 0.5) - (n * 0.5 - PANEL_RADIUS), 0.0)
			var qy := maxf(absf(float(y) + 0.5 - n * 0.5) - (n * 0.5 - PANEL_RADIUS), 0.0)
			var inside := PANEL_RADIUS - Vector2(qx, qy).length()
			var edge := minf(minf(float(x) + 0.5, n - float(x) - 0.5), minf(float(y) + 0.5, n - float(y) - 0.5))
			var depth := minf(inside, edge)
			if inside <= 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var alpha := clampf(inside, 0.0, 1.0)
			if depth <= PANEL_BORDER:
				# frame: blue on the top-left side of the diagonal, red on the other
				var t := clampf((float(x + y) - float(n)) * 0.5 + 0.5, 0.0, 1.0)
				var c := blue.lerp(red, t)
				c = c.lightened(0.18) if depth < 1.6 else c.darkened(0.05)
				c.a = alpha
				img.set_pixel(x, y, c)
				continue
			# long horizontal grain, a few flecks, and a soft vignette toward the frame
			var g := grain.get_noise_2d(float(x) * 0.35, float(y) * 2.2) * 0.5 + 0.5
			var f := fleck.get_noise_2d(float(x), float(y))
			var shade := 0.82 + 0.3 * g + (0.06 if f > 0.55 else 0.0)
			shade *= lerpf(0.78, 1.0, clampf((depth - PANEL_BORDER) / 14.0, 0.0, 1.0))
			if depth - PANEL_BORDER < 1.5:
				shade *= 0.6     # inner shadow line under the frame
			var w := Color(base.r * shade, base.g * shade, base.b * shade, 1.0)
			img.set_pixel(x, y, w)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = PANEL_EDGE
	s.texture_margin_right = PANEL_EDGE
	s.texture_margin_top = PANEL_EDGE
	s.texture_margin_bottom = PANEL_EDGE
	s.set_content_margin_all(18)
	_panel_style = s
	return s


static func box(bg: Color, border: Color, radius := 8, width := 2, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func skin(file: String, edge: int, fallback: StyleBox, pad_h := 12, pad_v := 8, glow := 0) -> StyleBox:
	## A 9-slice piece from assets/ui/ (`edge` px of frame each side, plus
	## `glow` px drawn outside the control's rect), or `fallback` without it.
	var path := UI_DIR + file
	if not ResourceLoader.exists(path):
		return fallback
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.set_texture_margin_all(edge + glow)
	s.set_expand_margin_all(glow)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


static func tex(file: String) -> Texture2D:
	var path := UI_DIR + file
	return load(path) if ResourceLoader.exists(path) else null


const PIXEL_FONT := "res://assets/fonts/PixelifySans.ttf"


static func pixel_font() -> Font:
	## The pixel-art face for titles, tags and buttons (Pixelify Sans, OFL),
	## bold and crisp; descriptions keep the plain, easier-to-read font.
	if _pixel != null:
		return _pixel
	if not ResourceLoader.exists(PIXEL_FONT):
		_pixel = ThemeDB.fallback_font
		return _pixel
	var base: FontFile = load(PIXEL_FONT)
	base.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	base.hinting = TextServer.HINTING_NONE
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}   # bold
	_pixel = fv
	return _pixel


## The button states, the same everywhere:
##   normal      plain wood
##   hovered     lighter wood, brighter brass edge
##   focused     cream corner brackets around it (keyboard / controller)
##   selected    a gold frame with a glow (a toggled choice: a tab, a team...)
##   pressed     the same gold frame while it's held down
##   disabled    grey
##   main action the gold button (UiKit.primary)
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 17
	# a bolder cut of the default font: chunky, like the pixel art around it
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.45
	t.default_font = bold
	var normal := skin("btn_normal.png", BTN_EDGE, box(WOOD, BRASS.darkened(0.35), 8, 2, 8))
	var hover := skin("btn_hover.png", BTN_EDGE, box(WOOD_LIGHT, BRASS, 8, 2, 8))
	var selected := skin("btn_selected.png", BTN_EDGE, box(WOOD_DARK, BRASS, 8, 3, 8), 12, 8, GLOW)
	var disabled := skin("btn_disabled.png", BTN_EDGE, box(WOOD_DARK.lightened(0.05), WOOD, 8, 2, 8))
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		t.set_font("font", type, pixel_font())
		t.set_font_size("font_size", type, 20)
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, selected)
		t.set_stylebox("hover_pressed", type, selected)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus_ring())
		t.set_color("font_color", type, PAPER)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, BRASS.lightened(0.3))
		t.set_color("font_hover_pressed_color", type, BRASS.lightened(0.45))
		t.set_color("font_disabled_color", type, PAPER.darkened(0.5))
		t.set_color("font_outline_color", type, OUTLINE)
		t.set_constant("outline_size", type, 3)   # (thin: a thick one eats into the pixel letters)
		t.set_constant("h_separation", type, 8)
	var arrow := tex("arrow_down.png")
	if arrow != null:
		t.set_icon("arrow", "OptionButton", arrow)
	t.set_stylebox("panel", "PanelContainer", team_panel())
	t.set_stylebox("background", "ProgressBar", skin("slider_track.png", 6, box(WOOD_DARK, WOOD, 6, 2, 0), 0, 0))
	t.set_stylebox("fill", "ProgressBar", skin("slider_fill.png", 6, box(BRASS, BRASS.lightened(0.2), 6, 1, 0), 0, 0))
	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("font_outline_color", "Label", OUTLINE)
	t.set_color("font_color", "CheckBox", PAPER)
	var field := skin("field.png", 6, box(WOOD_DARK, WOOD_LIGHT, 6, 2, 6), 10, 6)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", field)
	t.set_color("font_color", "LineEdit", PAPER)
	t.set_color("font_placeholder_color", "LineEdit", PAPER.darkened(0.35))
	# a ticked CheckBox would otherwise borrow the Button's "pressed" frame and look selected
	for state: String in ["normal", "pressed", "disabled", "hover_pressed"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckBox", box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 6, 0, 4))
	t.set_stylebox("hover_pressed", "CheckBox", box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 6, 0, 4))
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", PAPER)
	t.set_color("font_hover_pressed_color", "CheckBox", Color.WHITE)
	t.set_constant("outline_size", "CheckBox", 0)
	var on := tex("check_on.png")
	var off := tex("check_off.png")
	if on != null and off != null:
		for type: String in ["CheckBox", "PopupMenu"]:
			t.set_icon("checked", type, on)
			t.set_icon("unchecked", type, off)
		t.set_icon("checked_disabled", "CheckBox", on)
		t.set_icon("unchecked_disabled", "CheckBox", off)
	# sliders: a dark groove, gold up to a cheese-wedge knob
	t.set_stylebox("slider", "HSlider", skin("slider_track.png", 6, box(WOOD_DARK, WOOD, 6, 2, 0), 0, 6))
	var fill := skin("slider_fill.png", 6, box(BRASS, BRASS.lightened(0.2), 6, 1, 0), 0, 6)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := tex("slider_knob.png")
	if knob != null:
		for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
			t.set_icon(icon, "HSlider", knob)
	# drop-down lists and tooltips
	var chip := skin("chip.png", BTN_EDGE, box(WOOD_DARK, BRASS.darkened(0.3), 6, 2, 6), 10, 8)
	t.set_stylebox("panel", "PopupMenu", chip)
	t.set_stylebox("hover", "PopupMenu", skin("btn_hover.png", BTN_EDGE, box(WOOD_LIGHT, BRASS, 6, 1, 4), 6, 4))
	t.set_color("font_color", "PopupMenu", PAPER)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("panel", "TooltipPanel", chip)
	t.set_color("font_color", "TooltipLabel", PAPER)
	# scroll bars in brass
	for bar: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 4, 0, 4))
		t.set_stylebox("grabber", bar, box(BRASS.darkened(0.3), BRASS.darkened(0.5), 4, 1, 4))
		t.set_stylebox("grabber_highlight", bar, box(BRASS, BRASS.darkened(0.3), 4, 1, 4))
		t.set_stylebox("grabber_pressed", bar, box(BRASS.lightened(0.2), BRASS, 4, 1, 4))
	var line := StyleBoxLine.new()
	line.color = Color(BRASS.r, BRASS.g, BRASS.b, 0.28)
	line.thickness = 2
	t.set_stylebox("separator", "HSeparator", line)
	var vline := StyleBoxLine.new()
	vline.color = Color(BRASS.r, BRASS.g, BRASS.b, 0.45)
	vline.thickness = 2
	vline.vertical = true
	t.set_stylebox("separator", "VSeparator", vline)
	# a bright ring shows where a controller's focus is
	for type: String in ["CheckBox", "HSlider", "LineEdit", "RichTextLabel"]:
		t.set_stylebox("focus", type, focus_ring())
	_theme = t
	return t


static func primary(b: Button, font_size := 24) -> Button:
	## The page's main action: the big gold button.
	b.add_theme_stylebox_override("normal", skin("btn_gold.png", BTN_EDGE, box(BRASS, BRASS.lightened(0.3), 8, 3, 8)))
	b.add_theme_stylebox_override("hover", skin("btn_gold_hover.png", BTN_EDGE, box(BRASS.lightened(0.15), Color.WHITE, 8, 3, 8), 12, 8, GLOW))
	b.add_theme_stylebox_override("pressed", skin("btn_gold_pressed.png", BTN_EDGE, box(BRASS.darkened(0.2), BRASS, 8, 3, 8)))
	b.add_theme_stylebox_override("hover_pressed", skin("btn_gold_pressed.png", BTN_EDGE, box(BRASS.darkened(0.2), BRASS, 8, 3, 8)))
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, GOLD_TEXT)
	b.add_theme_color_override("font_outline_color", Color(0.32, 0.17, 0.04))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_font_size_override("font_size", font_size)
	return b


static func heading(text: String, size := 28, color := BRASS.lightened(0.15)) -> Label:
	## A big title in outlined gold, in the pixel font.
	var l := label(text, size, color)
	l.add_theme_font_override("font", pixel_font())
	l.add_theme_constant_override("outline_size", 4)
	return l


static func title_plate(text: String, icon := "pickaxe", banners := true) -> Control:
	## The page title on a brass-framed plate, a pickaxe each side, and a red
	## cheese pennant hanging at either end.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var pennant := tex("pennant.png")
	if banners and pennant != null:
		row.add_child(_texture(pennant, Vector2(30, 44)))
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", skin("plaque.png", 16, box(WOOD_DARK, BRASS, 6, 3, 8), 26, 3))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	if icon != "":
		h.add_child(Icons.rect(icon, 30))
	h.add_child(heading(text, 30))
	if icon != "":
		var right := Icons.rect(icon, 30)
		right.flip_h = true
		h.add_child(right)
	plate.add_child(h)
	row.add_child(plate)
	if banners and pennant != null:
		row.add_child(_texture(pennant, Vector2(30, 44)))
	return row


static func _texture(t: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = size
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return r


static func chip(text: String, icon := "", width := 168.0) -> PanelContainer:
	## The dark tag a settings row is labelled with: an icon and a word.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", skin("chip.png", BTN_EDGE, box(WOOD_DARK, BRASS.darkened(0.3), 6, 2, 6), 12, 5))
	p.custom_minimum_size = Vector2(width, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if icon != "":
		var r := Icons.rect(icon, 24) if not ClassDefs.CLASSES.has(icon) else _texture(Icons.class_tex(icon), Vector2(24, 24))
		h.add_child(r)
	var l := label(text, 20, PAPER)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_font_override("font", pixel_font())
	h.add_child(l)
	p.add_child(h)
	return p


static func divider() -> Control:
	## A brass rule with a diamond at each end, between groups of settings.
	var t := tex("divider.png")
	if t == null:
		return HSeparator.new()
	var n := NinePatchRect.new()
	n.texture = t
	n.patch_margin_left = 14
	n.patch_margin_right = 14
	n.custom_minimum_size = Vector2(0, 14)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return n


static func focus_ring() -> StyleBox:
	## Cream corner brackets just outside the control: unlike any other state.
	var path := UI_DIR + "focus.png"
	if ResourceLoader.exists(path):
		var s := StyleBoxTexture.new()
		s.texture = load(path)
		s.set_texture_margin_all(12)
		s.set_expand_margin_all(5)
		s.draw_center = false
		return s
	var f := box(Color(0, 0, 0, 0), Color(1.0, 0.97, 0.85), 8, 3, 8)
	f.set_expand_margin_all(2)
	return f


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


static func label(text: String, size := 17, color := PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrapped(text: String, size := 15, color := PAPER) -> Label:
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
	dim.color = Color(0, 0, 0, 0.45)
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
