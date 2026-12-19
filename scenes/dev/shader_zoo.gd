extends Node3D
## The Shader Zoo: a stand-alone room for comparing papercraft looks side by
## side, away from the live maps.
##
##   godot --rendering-driver opengl3 --path . res://scenes/dev/shader_zoo.tscn
##
## Five columns, one look each, on the same three models (a cardboard crate,
## a rat standee, the spring gizmo):
##   1  Matte cardboard + warm rim      assets/shaders/zoo/zoo_cardboard_rim
##   2  Corrugated cut edge             assets/shaders/zoo/zoo_corrugated_edge
##   3  Bayer 4x4 dither fade           assets/shaders/zoo/zoo_bayer_fade
##   4  Tilt-shift diorama pass         assets/shaders/tilt_shift_diorama (the game's own)
##   5  House look, for reference       PaperKit.vertex_mat (paper_card and its Lite / Smooth twins)
##
## Keys: 1-5 one look, 0 all of them, Tab the next one, T tilt-shift on / off,
## P Potato preview, R spin, arrows or right-drag to orbit, wheel or W / S to
## zoom (zoom right in on column 3 to see it dither away). The sliders on the
## right are the picked look's uniforms.
##
## The tilt-shift pass is one CanvasLayer under the zoo's own UI, as in a
## match (DioramaBlur), and it is never drawn on Potato: with the Graphics
## setting on Potato, or P pressed here, T does nothing.
##
## With OUT=<dir> it saves one picture of each view there and quits
## (run it under xvfb; see docs/DEV_GUIDE.md section 1.8).

const RIM := preload("res://assets/shaders/zoo/zoo_cardboard_rim.gdshader")
const EDGE := preload("res://assets/shaders/zoo/zoo_corrugated_edge.gdshader")
const FADE := preload("res://assets/shaders/zoo/zoo_bayer_fade.gdshader")
const TILT := preload("res://assets/shaders/tilt_shift_diorama.gdshader")
const RAT_SHEET := preload("res://assets/rats/builder.png")
const RAT_CELL := Vector4(0.0, 0.0, 1.0 / 4.0, 1.0 / 9.0)   # the sheet is 4 x 9 cells of 144 px

const SPACING := 2.6          # blocks between columns
const ROW_Z: Array[float] = [-2.1, 0.0, 2.1]   # crate, rat, gizmo
## name, what it shows, its cost tier (GAMEDEV_AGENT_TRANSLATION_LAYER.md section 3)
const LOOKS: Array[Array] = [
	["Matte cardboard + warm rim", "Rough card with procedural fibres; a warm glow where a face turns away.", "Low cost"],
	["Corrugated cut edge", "Every face's border shows the flutes between two liners.", "Low cost"],
	["Bayer 4x4 dither fade", "Fades near the camera by dropping pixels: no blending. Zoom in.", "Low cost"],
	["Tilt-shift diorama pass", "One screen pass under the HUD; top and bottom soften. Off on Potato.", "Medium cost"],
	["House look (reference)", "What the game draws today: PaperKit's card material.", "As shipped"],
]
## The sliders of each look: [uniform, lowest, highest].
const KNOBS: Array[Array] = [
	[["roughness", 0.85, 0.95], ["grain_amount", 0.0, 1.0], ["grain_scale", 4.0, 120.0], ["rim_power", 1.0, 8.0], ["rim_strength", 0.0, 2.0]],
	[["edge_width", 0.01, 0.25], ["flutes", 4.0, 60.0], ["flute_depth", 0.0, 1.0], ["liner_light", 0.0, 1.0]],
	[["opacity", 0.0, 1.0], ["fade_near", 0.0, 10.0], ["fade_far", 0.1, 20.0], ["dither_scale", 1.0, 4.0]],
	[["focus_y", 0.0, 1.0], ["focus_half", 0.02, 0.5], ["ramp", 0.02, 0.6], ["blur_px", 0.0, 12.0], ["vignette", 0.0, 1.0], ["saturation", 0.8, 1.4]],
	[],
]

var _mats: Array[ShaderMaterial] = []      # one per look (the tilt-shift's is the screen pass)
var _items: Array[Node3D] = []             # every model, to spin
var _picked := -1                          # -1: all five
var _yaw := 0.0
var _pitch := -0.5
var _dist := 11.0
var _spin := true
var _potato_preview := false
var _tilt_on := false
var _dragging := false
var _cam: Camera3D
var _sun: DirectionalLight3D
var _tilt_layer: CanvasLayer
var _title: Label
var _about: Label
var _knob_box: VBoxContainer
var _tilt_button: Button
var _potato_button: Button
var _spin_button: Button


func _ready() -> void:
	_build_room()
	_build_looks()
	_build_tilt_pass()
	_build_ui()
	_pick(-1)
	var out := OS.get_environment("OUT")
	if out != "":
		_shots.call_deferred(out)


# ---------------------------------------------------------------- the room

func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.8, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_energy = Graphics.AMBIENT
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	_sun.light_color = Color(1.0, 0.96, 0.88)
	add_child(_sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(SPACING * 7.0, 11.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.66, 0.62, 0.53)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var desk := MeshInstance3D.new()
	desk.mesh = floor_mesh
	desk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(desk)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.make_current()


func _build_looks() -> void:
	var models: Array[ArrayMesh] = [_boxes_mesh(_crate_boxes()), _boxes_mesh(_rat_boxes()), _boxes_mesh(_gizmo_boxes())]
	for look: int in LOOKS.size():
		var m: ShaderMaterial
		match look:
			0: m = _zoo_mat(RIM)
			1: m = _zoo_mat(EDGE)
			2: m = _zoo_mat(FADE)
			_: m = PaperKit.vertex_mat()     # (the tilt-shift column and the reference wear the house card)
		_mats.append(m)
		var x := (look - (LOOKS.size() - 1) * 0.5) * SPACING
		for row: int in models.size():
			var mi := MeshInstance3D.new()
			mi.mesh = models[row]
			mi.material_override = m
			mi.position = Vector3(x, 0.0, ROW_Z[row])
			add_child(mi)
			_items.append(mi)
		var sign := Label3D.new()
		sign.text = "%d  %s" % [look + 1, String(LOOKS[look][0])]
		sign.font_size = 40
		sign.pixel_size = 0.0045
		sign.modulate = Color(0.16, 0.12, 0.1)
		sign.outline_size = 0
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.position = Vector3(x, 1.85, ROW_Z[0])
		add_child(sign)


static func _zoo_mat(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("print_tex", RAT_SHEET)
	m.set_shader_parameter("print_region", RAT_CELL)
	return m


func _build_tilt_pass() -> void:
	_tilt_layer = CanvasLayer.new()
	_tilt_layer.layer = 0          # (under the zoo's UI, as DioramaBlur sits under the HUD)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = TILT
	m.set_shader_parameter("warmth", Vector3.ONE)
	for key: String in Config.DIORAMA:
		m.set_shader_parameter(key, Config.DIORAMA[key])
	m.set_shader_parameter("focus_y", 0.5)
	rect.material = m
	_tilt_layer.add_child(rect)
	add_child(_tilt_layer)
	_mats[3] = m      # (the fourth look's sliders drive the pass, not the card under it)
	_refresh_tilt()


# ---------------------------------------------------------------- the models

static func _crate_boxes() -> Array:
	## A shipping crate with a tape strip and a smaller box on top.
	var k := GizmoModels.KRAFT
	return [
		[Vector3(-0.45, 0.0, -0.45), Vector3(0.45, 0.9, 0.45), k, 0.0],
		[Vector3(-0.09, 0.9, -0.45), Vector3(0.09, 0.915, 0.45), GizmoModels.TAPE, 0.0],
		[Vector3(-0.3, 0.915, -0.2), Vector3(0.2, 1.3, 0.3), k.lightened(0.12), 0.0],
	]


static func _rat_boxes() -> Array:
	## A rat printed on a card standee, with a balsa foot.
	return [
		[Vector3(-0.5, 0.06, -0.025), Vector3(0.5, 1.06, 0.025), GizmoModels.CREAM, 1.0],
		[Vector3(-0.3, 0.0, -0.18), Vector3(0.3, 0.06, 0.18), GizmoModels.BALSA, 0.0],
	]


static func _gizmo_boxes() -> Array:
	## The spring gizmo, straight from the game's own model list.
	var out: Array = []
	for b: Array in GizmoModels.boxes(Blocks.SPRING):
		var off := Vector3(0.5, 0.0, 0.5)
		out.append([(b[0] as Vector3) - off, (b[1] as Vector3) - off, b[2] as Color, 0.0])
	return out


static func _boxes_mesh(boxes: Array) -> ArrayMesh:
	## One mesh (one draw) of all the boxes: [min, max, colour, printed 0 / 1].
	## Each face gets its own 0..1 UV; UV2.x is 1 on the front and back of a
	## printed box.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# normal, across, up (across x up = normal)
	var faces: Array[Array] = [
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
	]
	var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for b: Array in boxes:
		var lo: Vector3 = b[0]
		var hi: Vector3 = b[1]
		var mid := (lo + hi) * 0.5
		var half := (hi - lo) * 0.5
		for f: int in faces.size():
			var n: Vector3 = faces[f][0]
			var u: Vector3 = (faces[f][1] as Vector3) * half
			var v: Vector3 = (faces[f][2] as Vector3) * half
			var c := mid + n * half
			var corners: Array[Vector3] = [c - u - v, c + u - v, c + u + v, c - u + v]
			var printed := float(b[3]) if f < 2 else 0.0
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(n)
				st.set_color(b[2] as Color)
				st.set_uv(uvs[i])
				st.set_uv2(Vector2(printed, 0.0))
				st.add_vertex(corners[i])
	return st.commit()


# ---------------------------------------------------------------- the UI

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 1
	add_child(ui)
	var side := UiKit.panel()
	side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -340.0
	side.offset_top = 16.0
	side.offset_right = -16.0
	side.offset_bottom = -84.0
	ui.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_title = UiKit.label("", 22)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_title)
	_about = UiKit.label("", 15)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_about)
	_knob_box = VBoxContainer.new()
	_knob_box.add_theme_constant_override("separation", 4)
	col.add_child(_knob_box)
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 16.0
	bar.offset_right = -16.0
	bar.offset_top = -68.0
	bar.offset_bottom = -16.0
	bar.add_theme_constant_override("separation", 8)
	ui.add_child(bar)
	bar.add_child(UiKit.button("0  All", _pick.bind(-1), Vector2(90, 42)))
	for look: int in LOOKS.size():
		bar.add_child(UiKit.button(str(look + 1), _pick.bind(look), Vector2(52, 42)))
	_tilt_button = UiKit.button("", _toggle_tilt, Vector2(210, 42))
	bar.add_child(_tilt_button)
	_potato_button = UiKit.button("", _toggle_potato, Vector2(230, 42))
	bar.add_child(_potato_button)
	_spin_button = UiKit.button("", _toggle_spin, Vector2(130, 42))
	bar.add_child(_spin_button)
	_refresh_buttons()


func _pick(look: int) -> void:
	_picked = look
	for c: Node in _knob_box.get_children():
		c.queue_free()
	if look < 0:
		_title.text = "Shader Zoo"
		_about.text = "Five looks on the same three models. 1-5 picks one, Tab the next, T tilt-shift, P Potato preview, R spin. Arrows or right-drag orbit; wheel zooms."
		_dist = 13.0
		return
	_title.text = "%d  %s" % [look + 1, String(LOOKS[look][0])]
	_about.text = "%s\n%s." % [String(LOOKS[look][1]), String(LOOKS[look][2])]
	_dist = 6.0
	if look == 3 and not _tilt_on:
		_toggle_tilt()
	for knob: Array in KNOBS[look]:
		_add_knob(_mats[look], String(knob[0]), float(knob[1]), float(knob[2]))


func _add_knob(m: ShaderMaterial, uniform: String, lowest: float, highest: float) -> void:
	var now: Variant = m.get_shader_parameter(uniform)
	if now == null:
		now = RenderingServer.shader_get_parameter_default(m.shader.get_rid(), uniform)
	var value := float(now) if now != null else lowest
	var name_label := UiKit.label("%s  %.2f" % [uniform, value], 14)
	_knob_box.add_child(name_label)
	var s := HSlider.new()
	s.min_value = lowest
	s.max_value = highest
	s.step = (highest - lowest) / 200.0
	s.value = value
	s.custom_minimum_size = Vector2(280, 22)
	s.value_changed.connect(func(v: float) -> void:
		m.set_shader_parameter(uniform, v)
		name_label.text = "%s  %.2f" % [uniform, v])
	_knob_box.add_child(s)


func potato() -> bool:
	## Potato for real (the Graphics setting) or previewed here with P.
	return _potato_preview or DioramaBlur.taps() == 0


func _refresh_tilt() -> void:
	_tilt_layer.visible = _tilt_on and not potato()
	_sun.shadow_enabled = not potato()      # (Potato has no sun shadows either)


func _refresh_buttons() -> void:
	if potato():
		_tilt_button.text = "T  Tilt-shift: off (Potato)"
	else:
		_tilt_button.text = "T  Tilt-shift: %s" % ("on" if _tilt_on else "off")
	_potato_button.text = "P  Potato preview: %s" % ("on" if _potato_preview else "off")
	_spin_button.text = "R  Spin: %s" % ("on" if _spin else "off")


func _toggle_tilt() -> void:
	_tilt_on = not _tilt_on
	_refresh_tilt()
	_refresh_buttons()


func _toggle_potato() -> void:
	_potato_preview = not _potato_preview
	_refresh_tilt()
	_refresh_buttons()


func _toggle_spin() -> void:
	_spin = not _spin
	_refresh_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_5:
			_pick(key - KEY_1)
		elif key == KEY_0:
			_pick(-1)
		elif key == KEY_TAB:
			_pick(-1 if _picked == LOOKS.size() - 1 else _picked + 1)
		elif key == KEY_T:
			_toggle_tilt()
		elif key == KEY_P:
			_toggle_potato()
		elif key == KEY_R:
			_toggle_spin()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(1.2, _dist * 0.9)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(18.0, _dist * 1.1)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.006
		_pitch = clampf(_pitch - mm.relative.y * 0.006, -1.3, -0.05)


func _process(delta: float) -> void:
	_yaw += (Input.get_axis(&"ui_left", &"ui_right")) * delta * 1.4
	_pitch = clampf(_pitch + Input.get_axis(&"ui_down", &"ui_up") * delta * -0.9, -1.3, -0.05)
	if Input.is_physical_key_pressed(KEY_W):
		_dist = maxf(1.2, _dist - delta * 5.0)
	if Input.is_physical_key_pressed(KEY_S):
		_dist = minf(18.0, _dist + delta * 5.0)
	if _spin:
		for item: Node3D in _items:
			item.rotate_y(delta * 0.5)
	_place_camera()


func _place_camera() -> void:
	var x := 0.0 if _picked < 0 else (_picked - (LOOKS.size() - 1) * 0.5) * SPACING
	var focus := Vector3(x, 0.6, 0.0)
	var back := Vector3(sin(_yaw) * cos(_pitch), -sin(_pitch), cos(_yaw) * cos(_pitch))
	_cam.position = focus + back * _dist
	_cam.look_at(focus)
	_cam.h_offset = -_dist * 0.13     # (the models sit left of the slider panel)


# ---------------------------------------------------------------- pictures (OUT=dir)

func _shots(out: String) -> void:
	_spin = false
	_refresh_buttons()
	for item: Node3D in _items:
		item.rotation.y = 0.5
	for look: int in range(-1, LOOKS.size()):
		_pick(look)
		if look == 2:
			_dist = 3.4      # (close enough for the dither fade to bite)
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := "%s/zoo_%s.png" % [out, "all" if look < 0 else str(look + 1)]
		get_viewport().get_texture().get_image().save_png(file)
		print("shot ", file)
	get_tree().quit()
