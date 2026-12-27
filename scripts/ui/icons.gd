class_name Icons
## Little pixel-art icons for gadgets, traps, siege machines, gear, materials,
## tools, abilities and menu buttons, by item or ability id ("ladder",
## "jetpack", "superdig"...). They all live in one sprite sheet,
## res://assets/icons/icons.png (16x16 cells; IconSheet says which id is in
## which cell; docs/icon_sheet_layout.png shows it). A separate
## res://assets/icons/<id>.png, if present, overrides that one icon. A
## missing icon just shows nothing.

const DIR := "res://assets/icons/"
const SHEET := "res://assets/icons/icons.png"
static var _cache: Dictionary = {}
## Ids that borrow another's icon (the tool upgrades show their tool).
const ALIAS := {"pump_speed": "pumpgun", "pump_blast": "pumpgun", "wrench_swing": "wrench", "free_tnt": "dynamite"}


static func clear_cache() -> void:
	_cache.clear()


static func tex(id: String) -> Texture2D:
	if id == "":
		return null
	if id == Sandbox.HAND or Sandbox.is_entry(id):
		return Sandbox.icon(id)   # (Free Build's Sandbox draws its own)
	if id == "moon":
		return MatchView.moon_icon(true)   # (a Moon Cheese: drawn in code)
	id = String(ALIAS.get(id, id))
	if _cache.has(id):
		return _cache[id]
	var t: Texture2D = null
	var cell := IconSheet.IDS.find(id)
	if ResourceLoader.exists(DIR + id + ".png"):
		t = load(DIR + id + ".png")                     # a single-icon override
	elif cell >= 0 and ResourceLoader.exists(SHEET):
		var a := AtlasTexture.new()
		a.atlas = load(SHEET)
		a.region = Rect2((cell % IconSheet.COLS) * IconSheet.CELL, (cell / IconSheet.COLS) * IconSheet.CELL, IconSheet.CELL, IconSheet.CELL)
		t = a
	elif ResourceLoader.exists("res://assets/ui/burrow_%s_small.png" % id):
		t = load("res://assets/ui/burrow_%s_small.png" % id)   # the older UI icons (hammer, gear...)
	_cache[id] = t
	return t


static func filter(t: Texture2D) -> CanvasItem.TextureFilter:
	## Pixel art stays crisp; the pictures of the picoCAD models (bigger than a
	## cell, tests/dev/model_icons) are shrunk smoothly.
	if t is CompressedTexture2D and t.get_width() > 32 and t.resource_path.begins_with(DIR):
		return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return CanvasItem.TEXTURE_FILTER_NEAREST


static func put(r: TextureRect, t: Texture2D) -> void:
	## Changes the icon a row, slot or marker shows.
	if r.texture != t:
		r.texture = t
		r.texture_filter = filter(t)


static func sprite(s: Sprite3D, t: Texture2D, size: float) -> void:
	## An icon in the world, `size` wide.
	s.texture = t
	s.pixel_size = size / float(t.get_width()) if t != null else 0.01
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if filter(t) == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS else BaseMaterial3D.TEXTURE_FILTER_NEAREST


static func class_tex(class_id: String) -> Texture2D:
	## A class's portrait: the first idle frame of its (blue) rat.
	var key := "class:" + RatSprite.sheet_path(class_id)
	if not _cache.has(key):
		var portrait: AtlasTexture = null
		var sheet := RatSprite.sheet_texture(class_id, 0)
		if sheet != null:
			# the first idle frame (top-left cell, in Blue), cropped to the rat itself
			portrait = AtlasTexture.new()
			portrait.atlas = sheet
			portrait.region = Rect2(24, 12 + Hats.ROOM, 96, 96)
		_cache[key] = portrait
	return _cache[key]


static func rect(id: String, size := 24.0) -> TextureRect:
	## An icon of a fixed size, ready to put in a row.
	var r := TextureRect.new()
	r.texture = tex(id)
	r.custom_minimum_size = Vector2(size, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = filter(r.texture)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


static func with_icon(id: String, content: Control, size := 24.0) -> HBoxContainer:
	## [icon] content, side by side.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(rect(id, size))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(content)
	return h


static func on_button(b: Button, id: String, class_portrait := false, size := 26) -> Button:
	b.icon = class_tex(id) if class_portrait else tex(id)
	b.expand_icon = true                       # scale small pixel icons up...
	b.add_theme_constant_override("icon_max_width", size)   # ...to this width
	b.texture_filter = filter(b.icon)
	return b


static func kit_strip(class_id: String, size := 20.0, centred := false) -> HFlowContainer:
	## A class's starting kit as a row of icons with counts ("[belt] x3 [elbow] x2..."),
	## read from ClassDefs (the one source): the class pick card and Game Setup show it.
	## Hover an item for its name. Empty for a class with no kit.
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centred:
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
	var kit: Dictionary = ClassDefs.CLASSES[class_id]["kit"] if ClassDefs.CLASSES.has(class_id) else {}
	for g: String in kit:
		var count := UiKit.label("x%d" % int(kit[g]), int(size * 0.75), UiKit.INK)
		var chip := with_icon(g, count, size)
		chip.add_theme_constant_override("separation", 2)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s x%d" % [String(ClassDefs.GADGET_NAME.get(g, g)), int(kit[g])]
		flow.add_child(chip)
	return flow
