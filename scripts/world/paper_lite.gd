class_name PaperLite
## Papercraft Lite: the paper atlas (assets/paper/lite_atlas.png, baked by
## tools/make_paper_lite.py) as a texture array, one 128 x 128 layer per paper
## material, with mipmaps. Made once and shared by the lite shaders
## (terrain_lite, water_lite, card_lite).

const PATH := "res://assets/paper/lite_atlas.png"

static var _atlas: Texture2DArray


static func atlas() -> Texture2DArray:
	if _atlas == null:
		var img := (load(PATH) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var layers: Array[Image] = []
		for i in img.get_height() / w:
			var l := img.get_region(Rect2i(0, i * w, w, w))
			l.generate_mipmaps()
			layers.append(l)
		_atlas = Texture2DArray.new()
		_atlas.create_from_images(layers)
	return _atlas
