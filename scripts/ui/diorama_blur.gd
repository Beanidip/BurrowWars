class_name DioramaBlur
extends CanvasLayer
## The optional tilt-shift over a match (Settings > Video > Diorama blur): the
## top and bottom of the picture soften a little, so the arena reads as a
## tabletop model. It sits UNDER the HUD's layer, so the HUD stays sharp.
##
## One full-screen pass of the loading screen's shader
## (assets/shaders/tilt_shift_diorama), tuned gentler by Config.DIORAMA so the
## middle of the screen, where you aim, is untouched. Off by default, and
## never on Potato (its "tilt_taps" is 0: the pass isn't drawn at all).

const SHADER := preload("res://assets/shaders/tilt_shift_diorama.gdshader")

var _rect: ColorRect
var _mat: ShaderMaterial
var _taps := -1


static func taps() -> int:
	## The blur's taps on this Graphics level: 9 Papercraft, 5 Smooth / Lite, 0 Potato.
	return int(Graphics.profile().get("tilt_taps", 5))


static func wanted() -> bool:
	return bool(Config.get_value("diorama_blur")) and taps() > 0


func _ready() -> void:
	layer = 0   # (the HUD is layer 1)
	_rect = ColorRect.new()
	_rect.name = "Blur"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("warmth", Vector3.ONE)
	for key: String in Config.DIORAMA:
		_mat.set_shader_parameter(key, Config.DIORAMA[key])
	_rect.material = _mat
	add_child(_rect)
	refresh()


func refresh() -> void:
	## Follow the settings (the player can change them mid-match).
	var on := wanted()
	visible = on
	_rect.visible = on
	if on and taps() != _taps:
		_taps = taps()
		_mat.set_shader_parameter("taps", _taps)


func _process(_delta: float) -> void:
	if wanted() != visible or (visible and taps() != _taps):
		refresh()
