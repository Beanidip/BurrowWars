class_name LookPicker
extends CanvasLayer
## For trying looks only (PicoLooks.enabled): F8 shows the next papercraft
## look, Shift+F8 the one before, and a paper tab at the top says which. Its
## screen effects are drawn over the game and under the HUD.

const TILT := "res://assets/shaders/tilt_shift_diorama.gdshader"

var _rect: ColorRect
var _tab: PanelContainer
var _label: Label


func _ready() -> void:
	layer = 0   # (the HUD is layer 1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_tab = PanelContainer.new()
	_tab.theme = load("res://assets/ui/paper_office_theme.tres")
	_tab.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tab.offset_top = 74.0
	_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiKit.label("", 18)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tab.add_child(_label)
	top.add_child(_tab)
	show_look()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F8:
		return
	PicoLooks.pick(PicoLooks.current + (-1 if key.shift_pressed else 1))
	show_look()
	get_viewport().set_input_as_handled()


func show_look() -> void:
	var l := PicoLooks.look()
	_label.text = "Look %d of %d: %s   [F8] next" % [PicoLooks.current + 1, PicoLooks.LIST.size(), l["name"]]
	_rect.material = screen_material(String(l.get("screen", "")))
	_rect.visible = _rect.material != null


static func screen_material(which: String) -> ShaderMaterial:
	if which == "":
		return null
	var m := ShaderMaterial.new()
	if which == "tilt_shift":
		# (the loading screen's miniature look, gentle enough to play in)
		m.shader = load(TILT)
		m.set_shader_parameter("taps", int(Graphics.profile()["tilt_taps"]))
		m.set_shader_parameter("focus_half", 0.26)
		m.set_shader_parameter("ramp", 0.24)
		m.set_shader_parameter("blur_px", 4.5)
		m.set_shader_parameter("vignette", 0.22)
	else:
		m.shader = load(PicoLooks.DIR % which)
	return m
