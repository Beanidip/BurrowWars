class_name CrystalGlow
extends Node3D
## Glow crystals cast real light, in their own colour (white until a Colour
## Brush dyes them). A small pool of lights (and a
## soft halo round each) sits on the crystals nearest the camera: a light for
## every crystal on the map would cost too much, much as the machines' eye
## lights (MenagerieView). The crystals are found once when the match starts
## and kept up to date as blocks change. Presentation only.

static var lights := 8            # the Graphics setting ("crystal_lights"); 0 = halos only

const COLOR := Color(0.93, 0.95, 1.0)   # a white crystal's light; a dyed one shines its own colour
const MAX_LIGHTS := 8
const RANGE := 6.0
const ENERGY := 1.1
const REACH := 32.0               # crystals further from the camera than this get no light
const HALO_SIZE := 1.9
const EVERY := 0.2                # seconds between picking the nearest crystals

var m: Match
var _cells: Dictionary = {}       # Vector3i -> block id: every glow crystal on the map
var _lights: Array[OmniLight3D] = []
var _halos: Array[MeshInstance3D] = []
var _wait := 0.0
var _t := 0.0


static var _halo_mat: StandardMaterial3D


static func halo_material() -> StandardMaterial3D:
	## The soft added-light card round a glow crystal (shared; also drawn by
	## the shader warm-up behind the loading screen).
	if _halo_mat == null:
		_halo_mat = StandardMaterial3D.new()
		_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo_mat.no_depth_test = false
		_halo_mat.albedo_color = Color(COLOR, 0.55)
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		grad.add_point(0.35, Color(1, 1, 1, 0.35))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		_halo_mat.albedo_texture = tex
	return _halo_mat


static func warm_halo() -> Node3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	mi.mesh = quad
	mi.material_override = halo_material()
	return mi


func _ready() -> void:
	var w := m.world
	_index()
	w.block_changed.connect(_on_block_changed)
	m.world_replaced.connect(_index)   # (a quick-load swaps the whole grid)
	var halo_mat := halo_material()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * HALO_SIZE
	for i in maxi(MAX_LIGHTS, 6):
		var h := MeshInstance3D.new()
		h.mesh = quad
		h.material_override = halo_mat.duplicate()   # (one each: it takes its crystal's colour)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.visible = false
		add_child(h)
		_halos.append(h)
		if i < MAX_LIGHTS:   # (the most any setting uses; a lower one leaves the rest dark)
			var l := OmniLight3D.new()
			l.light_color = COLOR
			l.omni_range = RANGE
			l.omni_attenuation = 1.4
			l.shadow_enabled = false
			l.distance_fade_enabled = true   # (fades out before the pool moves it on)
			l.distance_fade_begin = REACH - 6.0
			l.distance_fade_length = 6.0
			l.light_specular = 0.1
			l.visible = false
			add_child(l)
			_lights.append(l)


func _index() -> void:
	## Every glow crystal on the map, found afresh.
	_cells.clear()
	var w := m.world
	for id in Blocks.crystal_ids():
		var at := w.data.find(id)
		while at >= 0:
			_cells[Vector3i(at % VoxelWorld.SX, at / (VoxelWorld.SX * VoxelWorld.SZ), (at / VoxelWorld.SX) % VoxelWorld.SZ)] = id
			at = w.data.find(id, at + 1)
	_wait = 0.0


static func light_color(id: int) -> Color:
	## The light a crystal casts: white for a white one, else its dye.
	return COLOR if id == Blocks.GLOW else Blocks.COLOR[id]


func crystal_count() -> int:
	return _cells.size()


func _on_block_changed(cell: Vector3i, old: int, id: int) -> void:
	## Only a crystal coming or going re-picks the lights at once: ordinary
	## digging used to re-sort every crystal every frame.
	if Blocks.is_crystal(id):
		_cells[cell] = id   # (a crystal dyed in place re-picks too, for its new colour)
		_wait = 0.0
	elif Blocks.is_crystal(old):
		_cells.erase(cell)
		_wait = 0.0


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.crystal", pt)


func _process_body(delta: float) -> void:
	_t += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_place()
	var pulse := 1.0 + 0.12 * sin(_t * 2.2)
	for l in _lights:
		l.light_energy = ENERGY * pulse
	for h in _halos:
		h.scale = Vector3.ONE * (0.95 + 0.08 * sin(_t * 2.2 + h.position.x))


func _place() -> void:
	## Lights and halos onto the crystals nearest the camera, at the middle of
	## each crystal (the lights cast no shadows, so the block doesn't hide
	## them; the halo shows as a glow round the crystal's edges).
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var near: Array = []
	for c: Vector3i in _cells:
		var d := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_squared_to(eye)
		if d < REACH * REACH:
			near.append([d, c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _halos.size():
		var on := i < near.size()
		var pos := Vector3.ZERO
		var tint := COLOR
		if on:
			var c: Vector3i = near[i][1]
			pos = Vector3(c) + Vector3(0.5, 0.5, 0.5)
			tint = light_color(int(_cells[c]))
		_halos[i].visible = on
		_halos[i].position = pos
		if on:
			(_halos[i].material_override as StandardMaterial3D).albedo_color = Color(tint, 0.55)
		if i < _lights.size():
			_lights[i].visible = on and i < lights   # (the Graphics setting, read live: it can change mid-match)
			_lights[i].position = pos
			_lights[i].light_color = tint
