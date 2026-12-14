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

const SCAN_FROM := 0.38        # the entrance: the scan bar starts this far into the fold (share of Config.TELE_FOLD)...
const SCAN_TIME := 0.36        # ...and sweeps the glass and back in this long
const SLIDE_SHARE := 0.3       # the exit: the folded sheet slides out over this share of Config.TELE_PRINT (then the rat unfolds: RatSprite.unfold)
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
	## The entrance: the rat's own card folds up like origami and slips into
	## the slot (RatSprite.fold); a green scan bar sweeps the glass and back
	## once it's folded.
	if sprite != null and is_instance_valid(sprite):
		sprite.fold()
	var f := PrinterModel.facing(cell)
	var base := Vector3(cell)
	var bar := MeshInstance3D.new()
	bar.mesh = _bar_mesh
	bar.material_override = _mat("scan")
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y := PrinterModel.GLASS_MAX.y + 0.02
	var from := base + PrinterModel.turn(Vector3(0.5, y, PrinterModel.GLASS_MIN.z), f)
	var to := base + PrinterModel.turn(Vector3(0.5, y, PrinterModel.GLASS_MAX.z), f)
	bar.rotation.y = -f * PI / 2.0
	bar.scale = Vector3.ONE * 0.001
	add_child(bar)
	bar.position = from
	_anims.append(["scan", bar, -SCAN_FROM * Config.TELE_FOLD, from, to, null])   # (waits its turn)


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
		var t: float = SteppedTime.snap(a[2])   # (drawn in stop-motion steps; the trip itself keeps its time)
		var done := not is_instance_valid(node) or float(a[2]) >= _anim_end(String(a[0]))
		if not done:
			match String(a[0]):
				"scan":
					if t < 0.0:
						node.scale = Vector3.ONE * 0.001
					else:
						var k := clampf(t / SCAN_TIME, 0.0, 1.0)
						node.position = (a[3] as Vector3).lerp(a[4], sin(k * PI))   # (across the glass and back)
						node.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(SCAN_TIME, SCAN_TIME + 0.06, t)), 0.001)
				"slide":
					var slide := SLIDE_SHARE * Config.TELE_PRINT
					var k := smoothstep(0.0, slide, t)
					node.position = (a[3] as Vector3).lerp(a[4], k)
					node.position.y += sin(clampf(t / slide, 0.0, 1.0) * PI * 6.0) * 0.006 * (1.0 - k)   # (the printer chugs it out)
					node.scale = Vector3.ONE * maxf(1.0 - smoothstep(slide, slide + 0.06, t), 0.001)
		if done:
			if is_instance_valid(node):
				node.queue_free()
			_anims.remove_at(i)
		else:
			i += 1


func _anim_end(kind: String) -> float:
	## Seconds an animation runs (on the real clock: stepping only changes the drawing).
	return SCAN_TIME + 0.06 if kind == "scan" else SLIDE_SHARE * Config.TELE_PRINT + 0.06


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
