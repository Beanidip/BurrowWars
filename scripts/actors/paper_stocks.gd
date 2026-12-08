class_name PaperStocks
## Paper Stocks: what your rat is cut from. Chosen under Customize Rat (the
## PAPER STOCKS tab, between Hats and Emotes), worn in every match and by
## your Wind-up Decoys; online, everyone sees yours. Purely cosmetic.
##
## How it's drawn: when a rat's sheet is made (RatSprite.sheet_texture) the
## stock's pattern tile (pattern_image(): the "paper_pattern_tex", tiled in
## the frame's own pixels) is printed onto the fur, keeping its shading. The
## team colour (the magenta parts: bandana, vest, ears), the dark ink of the
## outline and eyes, and the rim are left alone, so Blue and Red always read
## at a glance. Each stock also has a roughness and metallic value; shiny
## ones (gold foil) get a moving glint across the print.

const LIST := ["", "corrugated", "notebook", "blueprint", "newspaper", "polka", "greaseproof", "ducttape", "goldfoil"]
const NAMES := {"": "Plain Kraft", "corrugated": "Corrugated Cardboard", "notebook": "Notebook Ruled",
	"blueprint": "Blueprint Grid", "newspaper": "Newspaper Print", "polka": "Polka-Dot Wrapping",
	"greaseproof": "Greaseproof Cheese Paper", "ducttape": "Duct Tape Patchwork", "goldfoil": "Origami Gold Foil"}
## Unlocked by lifetime totals (Career): in between the hats' steps.
const UNLOCK := {
	"corrugated": {"games": 5},
	"notebook": {"cheese": 40},
	"blueprint": {"placed": 500},
	"newspaper": {"scrap": 100},
	"polka": {"bonks": 50},
	"greaseproof": {"cheese": 180},
	"ducttape": {"machines": 50},
	"goldfoil": {"cheese": 500, "scrap": 500},
}
## [roughness, metallic] per stock (the shader spec's pattern_roughness /
## pattern_metallic): the metallic ones glint.
const SURFACE := {"": [1.0, 0.0], "corrugated": [1.0, 0.0], "notebook": [0.9, 0.0], "blueprint": [0.85, 0.0],
	"newspaper": [0.95, 0.0], "polka": [0.6, 0.0], "greaseproof": [0.45, 0.05], "ducttape": [0.4, 0.35], "goldfoil": [0.2, 0.9]}
const TILE := 32   # the pattern tile, in sheet pixels (the rats are 144 px a frame)

static var _tiles: Dictionary = {}   # id -> Image (TILE x TILE, RGBA8; alpha = how strongly it prints)


static func clean(id: Variant) -> String:
	return String(id) if id is String and LIST.has(id) else ""


static func is_unlocked(id: String) -> bool:
	for k: String in UNLOCK.get(id, {}):
		if Career.total(k) < int(UNLOCK[id][k]):
			return false
	return true


static func unlocked_list() -> Array[String]:
	var out: Array[String] = []
	for id: String in LIST:
		if is_unlocked(id):
			out.append(id)
	return out


static func requirement(id: String) -> String:
	var words := {"games": "matches", "cheese": "cheese", "scrap": "scrap", "placed": "blocks placed",
		"bonks": "bonks", "machines": "machines scrapped"}
	var parts: Array[String] = []
	for k: String in UNLOCK.get(id, {}):
		parts.append("%d %s" % [int(UNLOCK[id][k]), words.get(k, k)])
	return " + ".join(parts)


static func progress(id: String) -> float:
	var need: Dictionary = UNLOCK.get(id, {})
	if need.is_empty():
		return 1.0
	var p := 0.0
	for k: String in need:
		p += minf(1.0, float(Career.total(k)) / float(need[k]))
	return p / need.size()


static func worn() -> String:
	var id := clean(Config.get_value("paper_stock"))
	return id if is_unlocked(id) else ""


static func pattern_image(id: String) -> Image:
	## The stock's tile: colour to print, alpha how strongly (0 = the fur's own).
	if _tiles.has(id):
		return _tiles[id]
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y in TILE:
		for x in TILE:
			img.set_pixel(x, y, texel(id, x, y))
	_tiles[id] = img
	return img


static func swatch(id: String, px := 64) -> Texture2D:
	## A square of the stock (menus): the tile printed on kraft.
	var kraft := Color(0.80, 0.66, 0.47)
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var tile := pattern_image(id)
	for y in px:
		for x in px:
			var t := tile.get_pixel(x % TILE, y % TILE)
			img.set_pixel(x, y, kraft.lerp(Color(t.r, t.g, t.b), t.a))
	return ImageTexture.create_from_image(img)


static func texel(id: String, x: int, y: int) -> Color:
	## The pattern at (x, y) of its tile.
	match id:
		"corrugated":
			# brown card with soft vertical flutes
			var f := 0.5 + 0.5 * sin(x * TAU / 8.0)
			return Color(0.66 + 0.1 * f, 0.5 + 0.08 * f, 0.32 + 0.05 * f, 0.75)
		"notebook":
			# white paper, blue rules, a red margin
			if x == 5:
				return Color(0.85, 0.25, 0.25, 0.9)
			if y % 8 == 0:
				return Color(0.45, 0.6, 0.9, 0.9)
			return Color(0.97, 0.96, 0.92, 0.8)
		"blueprint":
			if x % 8 == 0 or y % 8 == 0:
				return Color(0.75, 0.88, 1.0, 0.9)
			return Color(0.13, 0.32, 0.62, 0.85)
		"newspaper":
			# grey columns of "text" with gutters
			var col := x % 16
			if col >= 14:
				return Color(0.93, 0.92, 0.88, 0.8)
			var line := (y % 4) < 2 and ((x * 7 + y * 13) % 11) > 2
			return Color(0.35, 0.35, 0.35, 0.85) if line else Color(0.9, 0.89, 0.85, 0.8)
		"polka":
			var c := Vector2(x % 16, y % 16) - Vector2(8, 8)
			var off := Vector2((x + 8) % 16, (y + 8) % 16) - Vector2(8, 8)
			if c.length() < 3.2 or off.length() < 2.0:
				return Color(1.0, 0.95, 0.85, 0.9)
			return Color(0.88, 0.35, 0.55, 0.85)
		"greaseproof":
			# waxy cheese paper: pale yellow, faint diagonal sheen
			var sheen := 0.5 + 0.5 * sin((x + y) * TAU / 16.0)
			return Color(1.0, 0.93, 0.62 + 0.08 * sheen, 0.6 + 0.1 * sheen)
		"ducttape":
			# silver strips, crossing, with a cloth weave
			var weave := 0.04 * float((x + y) % 2)
			var strip := (y / 10) % 2 == 0
			var g := (0.68 if strip else 0.58) + weave
			if y % 10 == 0:
				g -= 0.18   # (the tape's edge)
			return Color(g, g, g + 0.02, 0.9)
		"goldfoil":
			# folded foil: facets of light and dark gold
			var tri := (x + y) % 16 < 8
			var k := 0.85 if tri else 0.62
			if (x % 16 == 0) or ((x + y) % 16 == 0):
				k = 1.0
			return Color(1.0 * k, 0.78 * k, 0.28 * k, 0.9)
	return Color(0, 0, 0, 0)


static func apply(img: Image, id: String, cell: int, team_hue_min: float, team_hue_max: float) -> Image:
	## Print the stock onto a rat sheet (RGBA8), keeping the fur's shading and
	## leaving the team colour, the ink and the rim alone. `cell` is the frame
	## size the pattern is tiled within.
	if id == "" or not LIST.has(id):
		return img
	var tile := pattern_image(id).get_data()
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var shiny := float(SURFACE[id][1]) > 0.5
	for y in h:
		var ty := (y % cell) % TILE
		for x in w:
			var i := (y * w + x) * 4
			if data[i + 3] < 200:
				continue   # (the soft edge of the cut-out: the rim stays clean)
			var r := data[i]
			var g := data[i + 1]
			var b := data[i + 2]
			var mx := maxi(r, maxi(g, b))
			if mx < 70:
				continue   # dark ink: outline, eyes, nose
			if g < r and g < b:
				var c := Color8(r, g, b)
				if c.h >= team_hue_min and c.h <= team_hue_max and c.s >= 0.2:
					continue   # the team colour: always readable
			# the rim: an edge pixel (next to transparency) stays as drawn
			if x > 0 and x < w - 1 and y > 0 and y < h - 1:
				if data[i - 1] < 128 or data[i + 7] < 128 or data[i - w * 4 + 3] < 128 or data[i + w * 4 + 3] < 128:
					continue
			var t := ((ty * TILE) + ((x % cell) % TILE)) * 4
			var a := tile[t + 3]
			if a == 0:
				continue
			# keep the shade: multiply the pattern by the fur's brightness
			var shade := float(mx) / 255.0
			shade = 0.55 + 0.45 * shade
			var pr := float(tile[t]) * shade
			var pg := float(tile[t + 1]) * shade
			var pb := float(tile[t + 2]) * shade
			if shiny and ((x + y) % 23) < 2:
				pr = 255.0
				pg = 245.0
				pb = 200.0
			var k := float(a) / 255.0
			data[i] = clampi(int(lerpf(r, pr, k)), 0, 255)
			data[i + 1] = clampi(int(lerpf(g, pg, k)), 0, 255)
			data[i + 2] = clampi(int(lerpf(b, pb, k)), 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
