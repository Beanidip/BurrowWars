class_name TeleporterView
extends Node3D
## The office-printer teleporters, live. The printers themselves are blocks
## (ChunkMesher draws PrinterModel); this adds what moves and glows:
## - a status LED per printer: cyan on a charged entrance, dim while it
##   recharges, a warm magenta-amber on an exit, a calm red pulse when it
##   jams (someone tried to bring cheese). Emissive only: no lights.
## - the trip: the rat's card folds up like origami and slips into the
##   entrance while a green scan bar sweeps the glass (`fold`); at the exit a
##   folded sheet slides out of the tray and the rat unfolds from it
##   (`print_out`, RatSprite.unfold).
## Reads Match.tele_pads(), which online players get in each snapshot, and
## the tele_* fx (MatchView). Presentation only. Nothing strobes: the jam
## pulse is under 1 Hz.

const FOLD_TIME := 0.35        # the entrance: fold, fold, slip in
const SCAN_TIME := 0.15        # the scan bar's sweep across the glass
const SLIDE_TIME := 0.12       # the exit: the folded sheet slides out (then the rat unfolds, RatSprite.UNFOLD_TIME)
const JAM_TIME := 1.8          # the red LED after a paper jam
const JAM_HZ := 0.7            # (a slow, calm pulse)

var m: Match
var _leds: Dictionary = {}     # pad cell -> [MeshInstance3D, is_exit]
var _jam: Dictionary = {}      # pad cell -> seconds of red left
var _anims: Array = []         # [kind, node, t, from, to, extra]
var _t := 0.0
var _clock := 0.0

static var _led_mesh: BoxMesh
static var _mats: Dictionary = {}   # "ready" / "idle" / "exit" / "jam" / "scan" / "sheet" -> material
static var _bar_mesh: BoxMesh
static var _sheet_mesh: BoxMesh


static func _mat(key: String) -> Material:
	if _mats.is_empty():
		for k: String in ["ready", "idle", "exit", "jam", "scan", "sheet"]:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if k != "sheet" else BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.albedo_color = {"ready": Color(0.45, 1.0, 1.0), "idle": Color(0.22, 0.38, 0.42),
				"exit": Color(1.0, 0.52, 0.62), "jam": Color(1.0, 0.22, 0.18),
				"scan": Color(0.5, 1.0, 0.55, 0.85), "sheet": PrinterModel.PAPER}[k]
			if k == "scan":
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_mats[k] = mat
		_led_mesh = BoxMesh.new()
		_led_mesh.size = Vector3(0.06, 0.03, 0.035)
		_bar_mesh = BoxMesh.new()
		_bar_mesh.size = Vector3(0.62, 0.025, 0.05)
		_sheet_mesh = BoxMesh.new()
		_sheet_mesh.size = Vector3(0.34, 0.05, 0.24)
	return _mats[key]


func _ready() -> void:
	_mat("ready")   # (makes the shared meshes and materials)


func _process(delta: float) -> void:
	if m == null:
		return
	_clock += delta
	_step_anims(delta)
	# the jam's red pulse (shared material: every jammed printer breathes together)
	if not _jam.is_empty():
		var k := 0.7 + 0.3 * sin(_clock * TAU * JAM_HZ)
		(_mat("jam") as StandardMaterial3D).albedo_color = Color(1.0, 0.22, 0.18) * k
		for cell: Vector3i in _jam.keys():
			_jam[cell] = float(_jam[cell]) - delta
			if float(_jam[cell]) <= 0.0:
				_jam.erase(cell)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.15
	var want := {}
	for p: Array in m.tele_pads():
		want[p[0]] = p
	for cell: Vector3i in _leds.keys():
		if not want.has(cell):
			(_leds[cell][0] as Node).queue_free()
			_leds.erase(cell)
			_jam.erase(cell)
	for cell: Vector3i in want:
		var p: Array = want[cell]
		var is_exit := bool(p[1])
		if not _leds.has(cell):
			var led := MeshInstance3D.new()
			led.mesh = _led_mesh
			led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			led.position = Vector3(cell) + PrinterModel.turn(PrinterModel.LED, PrinterModel.facing(cell))
			add_child(led)
			_leds[cell] = [led, is_exit]
		var key := "jam" if _jam.has(cell) else ("exit" if is_exit else ("ready" if bool(p[3]) else "idle"))
		var mi: MeshInstance3D = _leds[cell][0]
		if mi.material_override != _mat(key):
			mi.material_override = _mat(key)


func glowing(cell: Vector3i) -> bool:
	## The printer's LED is lit (a charged entrance, any exit).
	if not _leds.has(cell):
		return false
	var mi: MeshInstance3D = _leds[cell][0]
	return mi.material_override == _mat("ready") or mi.material_override == _mat("exit")


func led_state(cell: Vector3i) -> String:
	## "ready", "idle", "exit", "jam" or "" (for tests).
	if not _leds.has(cell):
		return ""
	var mi: MeshInstance3D = _leds[cell][0]
	for k: String in ["ready", "idle", "exit", "jam"]:
		if mi.material_override == _mat(k):
			return k
	return ""


func jam(cell: Vector3i) -> void:
	## Cheese in the printer: the LED glows red for a while (a slow pulse).
	_jam[cell] = JAM_TIME
	if _leds.has(cell):
		(_leds[cell][0] as MeshInstance3D).material_override = _mat("jam")


func fold(cell: Vector3i, sprite: RatSprite) -> void:
	## The entrance: the rat's card folds in two, then in from the sides, and
	## slips into the printer; a scan bar sweeps the glass meanwhile.
	var f := PrinterModel.facing(cell)
	var base := Vector3(cell)
	# the scan bar, front of the glass to the back
	var bar := MeshInstance3D.new()
	bar.mesh = _bar_mesh
	bar.material_override = _mat("scan")
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y := PrinterModel.GLASS_MAX.y + 0.02
	var from := base + PrinterModel.turn(Vector3(0.5, y, PrinterModel.GLASS_MIN.z), f)
	var to := base + PrinterModel.turn(Vector3(0.5, y, PrinterModel.GLASS_MAX.z), f)
	bar.rotation.y = -f * PI / 2.0
	add_child(bar)
	bar.position = from
	_anims.append(["scan", bar, 0.0, from, to, null])
	# the folding card: a copy of the rat's card as it looked a moment ago
	if sprite == null or not is_instance_valid(sprite) or sprite.texture == null:
		return
	var card := Sprite3D.new()
	card.billboard = sprite.billboard
	card.texture_filter = sprite.texture_filter
	card.alpha_cut = sprite.alpha_cut
	card.shaded = false
	card.pixel_size = sprite.pixel_size
	card.centered = true
	card.offset = sprite.offset
	card.region_enabled = true
	card.region_rect = sprite.region_rect
	card.texture = sprite.texture
	card.flip_h = sprite.flip_h
	if sprite.material_override != null:
		card.material_override = sprite.material_override.duplicate()   # (same shader: no compile; frozen on this frame)
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card)
	card.position = base + Vector3(0.5, PrinterModel.TOP, 0.5)
	_anims.append(["fold", card, 0.0, card.position, null, null])


func print_out(cell: Vector3i) -> void:
	## The exit: a folded sheet slides out of the output tray (the rat then
	## unfolds from it: RatSprite.unfold).
	var f := PrinterModel.facing(cell)
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet_mesh
	sheet.material_override = _mat("sheet")
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.rotation.y = -f * PI / 2.0
	var from := Vector3(cell) + PrinterModel.turn(PrinterModel.SLOT + Vector3(0, 0, 0.2), f)
	var to := Vector3(cell) + PrinterModel.turn(Vector3(0.5, 0.06, 0.08), f) + PrinterModel.front(f) * 0.25
	add_child(sheet)
	sheet.position = from
	_anims.append(["slide", sheet, 0.0, from, to, null])


func _step_anims(delta: float) -> void:
	var i := 0
	while i < _anims.size():
		var a: Array = _anims[i]
		var node: Node3D = a[1]
		a[2] = float(a[2]) + delta
		var t: float = a[2]
		var done := not is_instance_valid(node)
		if not done:
			match String(a[0]):
				"scan":
					var k := clampf(t / SCAN_TIME, 0.0, 1.0)
					node.position = (a[3] as Vector3).lerp(a[4], k)
					node.scale = Vector3.ONE * (1.0 - smoothstep(SCAN_TIME, SCAN_TIME + 0.08, t) * 0.99)
					done = t >= SCAN_TIME + 0.08
				"fold":
					# 1: folds in two (top down to the feet), 2: the sides fold in,
					# 3: the folded packet slips down into the slot
					var c1 := smoothstep(0.0, 0.1, t)
					var c2 := smoothstep(0.1, 0.2, t)
					var c3 := smoothstep(0.2, FOLD_TIME, t)
					node.scale = Vector3(1.0 - 0.65 * c2 - 0.3 * c3, 1.0 - 0.55 * c1 - 0.4 * c3, 1.0)
					node.position = (a[3] as Vector3) - Vector3(0, 0.22 * c3, 0)
					done = t >= FOLD_TIME
				"slide":
					var k := smoothstep(0.0, SLIDE_TIME, t)
					node.position = (a[3] as Vector3).lerp(a[4], k)
					node.scale = Vector3.ONE * (1.0 - smoothstep(SLIDE_TIME, SLIDE_TIME + 0.06, t) * 0.99)
					done = t >= SLIDE_TIME + 0.06
		if done:
			if is_instance_valid(node):
				node.queue_free()
			_anims.remove_at(i)
		else:
			i += 1


func busy() -> int:
	## Animations playing (tests).
	return _anims.size()


static func warmup_models() -> Array[Node3D]:
	## One of each of the printer's own materials (GameSession's shader warm-up).
	var out: Array[Node3D] = []
	for k: String in ["ready", "idle", "exit", "jam", "scan", "sheet"]:
		var mi := MeshInstance3D.new()
		var mat := _mat(k)
		mi.mesh = _sheet_mesh if k == "sheet" else (_bar_mesh if k == "scan" else _led_mesh)
		mi.material_override = mat
		mi.name = "Printer %s" % k
		out.append(mi)
	return out
