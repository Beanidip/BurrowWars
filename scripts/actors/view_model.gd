class_name ViewModel
extends Node3D
## First-person hands, on the camera: two rat paws with claws that scratch at
## the ground while you dig, and - in the Mechanical Menagerie - the Pump Gun
## held two-handed (the pump strokes with every press) or the Tinker Wrench
## (swung in an arc). Anything else in hand rides in the right paw as a little
## papercraft prop (PawProps: a cardboard mallet for Bonk, a folded cube in the
## block's colour, a coiled spring, a sizzling TNT stick...): it dips in when
## you switch, swings or kicks back with each action and bobs as you walk.
## Presentation only. Shown in first person only.

var ctl: PlayerController
var _paws: Array[Node3D] = []
var _gun: Node3D
var _wrench: Node3D
var _t := 0.0
var _swing := 0.0          # seconds into a tool swing / pump (counts down)
var _last_action := ""
var _last_action_t := 0.0
var _prop: Node3D          # the papercraft prop in the right paw (PawProps), or null
var _prop_key := ""        # what it was made for (item + colour), to remake it on a change
var _equip := 0.0          # seconds left of the switch-in dip
var _spark: Node3D         # a TNT stick's fizzing fuse tip
var _gear: Node3D          # the worn gear (PawProps) held in the LEFT paw, or null
var _gear_id := ""
var _gear_pop := 0.0       # seconds into the 3-beat "used it" pop (counts up; 0 = idle)
var _gear_cd_last := 0.0
var _glider_last := false
var _stripes: Array[MeshInstance3D] = []   # the team tape on each wrist cuff
var _stripe_team := -1

const EQUIP_TIME := 0.22
const GEAR_SCALE := 0.5      # the gear sits smaller in the off paw than a tool in the main one
const GEAR_POP := 0.42       # the use pop: wind up (0-25%), snap (25-45%), settle (rest)
const PROP_SCALE := 0.62     # (props are built at a size that reads in third person too)

const FUR := Color(0.58, 0.5, 0.46)
const PAD := Color(0.93, 0.62, 0.66)
const CLAW := Color(0.94, 0.92, 0.86)
const TAPE := Color(0.93, 0.88, 0.72)
const BEAN := Color(0.84, 0.48, 0.54)


func _ready() -> void:
	for side in [-1.0, 1.0]:
		var paw := Node3D.new()
		# a rolled-paper arm (six folded facets, a crease along the top), a
		# masking-tape cuff at the wrist with a strip of team tape, and a felt
		# paw with toe beans and card claws (docs/STYLE_GUIDE.md)
		var arm := Node3D.new()
		arm.rotation.x = 0.15
		arm.position = Vector3(0, -0.02, 0.16)
		paw.add_child(arm)
		var tube := ToolModels.cyl(arm, 0.05, 0.34, Vector3.ZERO, FUR, Vector3(PI / 2, 0, 0))
		((tube.mesh as CylinderMesh)).radial_segments = 6
		(tube.mesh as CylinderMesh).bottom_radius = 0.056   # (a touch wider at the shoulder)
		ToolModels.box(arm, Vector3(0.012, 0.008, 0.32), Vector3(0, 0.047, 0), FUR.darkened(0.18))   # the fold
		var cuff := ToolModels.cyl(arm, 0.056, 0.05, Vector3(0, 0, -0.13), TAPE, Vector3(PI / 2, 0, 0))
		(cuff.mesh as CylinderMesh).radial_segments = 6
		var stripe := ToolModels.box(arm, Vector3(0.05, 0.012, 0.018), Vector3(0, 0.054, -0.13), Color(0.3, 0.5, 0.9))
		_stripes.append(stripe)
		ToolModels.box(paw, Vector3(0.12, 0.07, 0.1), Vector3(0, 0, -0.02), PAD)
		for k in 3:
			var claw := ToolModels.box(paw, Vector3(0.022, 0.022, 0.07), Vector3(-0.035 + k * 0.035, 0.005, -0.09), CLAW)
			claw.rotation.x = -0.35
			ToolModels.box(paw, Vector3(0.026, 0.012, 0.026), Vector3(-0.035 + k * 0.035, 0.034, -0.05), BEAN)   # a toe bean
		paw.set_meta("side", side)
		add_child(paw)
		_paws.append(paw)
	_gun = ToolModels.pump_gun(0.62)
	add_child(_gun)
	_wrench = ToolModels.wrench(0.65)
	add_child(_wrench)


func _process(delta: float) -> void:
	var rat := ctl.rat
	var show := ctl.first_person and ctl.machine() == null and not ctl.ui_open and rat.stun <= 0.0 and not ctl.spec.active()
	visible = show
	if not show:
		return
	_t += delta
	if rat.team != _stripe_team:
		_stripe_team = rat.team
		for st in _stripes:
			st.material_override = PaperKit.mat(UiKit.team_ink(rat.team), PaperKit.AUTO, true, 4.0)
	var moving := Vector2(rat.vel.x, rat.vel.z).length()
	var bob := sin(_t * 9.0) * 0.012 * minf(moving / 4.0, 1.0)
	# (the Tinker Wrench is in every rat's Tools pocket and turns gizmos in every mode,
	# so it shows in the paw everywhere; the Pump Gun only works in the Menagerie)
	var tool := rat.equipped if rat.equipped == "wrench" or (rat.equipped == "pumpgun" and ctl.m.menagerie.live()) else ""
	_update_prop(rat, tool)
	_update_gear(rat, tool, delta)
	_equip = maxf(0.0, _equip - delta)
	var dip := sin(_equip / EQUIP_TIME * PI * 0.5)   # 1 -> 0: comes up from below on a switch
	var sway := sin(_t * 4.5) * 0.008 * minf(moving / 4.0, 1.0)
	# a new action starts the swing / pump / scratch
	if rat.anim_action_t > 0.0 and (rat.anim_action != _last_action or rat.anim_action_t > _last_action_t + 0.01):
		_swing = 0.3
	_last_action = rat.anim_action
	_last_action_t = rat.anim_action_t
	_swing = maxf(0.0, _swing - delta)
	var k := 1.0 - _swing / 0.3          # 0 -> 1 through the motion
	var arc := sin(k * PI) if _swing > 0.0 else 0.0
	_gun.visible = tool == "pumpgun"
	_wrench.visible = tool == "wrench"
	var digging := rat.anim_action == "dig" and rat.anim_action_t > 0.0
	for paw in _paws:
		var side: float = paw.get_meta("side")
		var base := Vector3(side * 0.22, -0.2 + bob, -0.46)
		var rot := Vector3(0.35, -side * 0.15, side * 0.1)   # (tipped up: the claws show)
		if tool == "pumpgun":
			# both paws on the gun: right on the grip, left on the pump
			base = Vector3(0.16, -0.18 + bob, -0.44) if side > 0.0 else Vector3(0.11, -0.16 + bob, -0.6 + arc * 0.05)
			rot = Vector3(0.0, 0.0, 0.0)
		elif tool == "wrench" and side > 0.0:
			base = Vector3(0.21, -0.2 + bob, -0.4)
		elif _prop != null and side > 0.0 and not digging:
			# the prop held up in the right paw: a snappy action swing / recoil
			base = Vector3(0.22 + sway, -0.22 + bob - dip * 0.22, -0.44)
			rot = Vector3(0.1, -0.15, 0.08)
			if _swing > 0.0:
				if _prop_kind() == "mallet" or rat.anim_action == "attack":
					rot.x -= arc * 1.3                         # chopped forward and down
					base += Vector3(-arc * 0.04, arc * 0.03, -arc * 0.06)
				else:
					base += Vector3(0, arc * 0.02, -arc * 0.07)   # pushed out to place / use, then back
					rot.x += arc * 0.35
		elif _gear != null and _gear.visible and side < 0.0 and not digging:
			# the worn gear held low in the left paw; using it gives a 3-beat pop
			base = Vector3(-0.24 - sway, -0.25 + bob, -0.46)
			rot = Vector3(0.15, 0.2, -0.1)
			var pop := gear_pop(_gear_pop / GEAR_POP) if _gear_pop > 0.0 else 0.0
			base += Vector3(0, pop * 0.05, -pop * 0.04)
			rot.x -= pop * 0.5
		elif digging:
			# scratching: the paws rake down in turn
			var phase := _t * 22.0 + (0.0 if side > 0.0 else PI)
			var rake := 0.5 + 0.5 * sin(phase)
			base += Vector3(-side * 0.03, 0.08 - rake * 0.16, -0.12 + rake * 0.06)
			rot.x = -0.6 + rake * 0.9
		paw.position = paw.position.lerp(base, minf(1.0, delta * 20.0))
		paw.rotation = rot
	if _spark != null:
		_spark.scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 4.0))   # (a slow glow: nothing flickers faster than 0.8 Hz)
		_spark.rotation.y = _t * 1.5
	if tool == "pumpgun":
		_gun.position = Vector3(0.14, -0.13 + bob, -0.5 + arc * 0.03)
		_gun.rotation = Vector3(0.05 + arc * 0.06, 0.1, 0.0)    # angled in toward the crosshair
		var pump := ToolModels.pump_of(_gun)
		if pump != null:
			pump.position.z = -0.26 + arc * 0.12          # the pump strokes back
	elif tool == "wrench":
		var swing := arc * 1.0
		# held up and back; the swing chops forward and down across the view
		_wrench.position = Vector3(0.2 - arc * 0.08, -0.16 + bob + arc * 0.03, -0.42)
		_wrench.rotation = Vector3(1.1 - swing, 0.3 - arc * 0.6, -0.35 - arc * 0.25)


static func gear_pop(k: float) -> float:
	## The 3-beat use curve, k 0..1 -> offset: a small wind-up dip
	## (anticipation), a quick lift past the rest pose (snap), an eased return
	## (settle).
	if k <= 0.0 or k >= 1.0:
		return 0.0
	if k < 0.25:
		return -0.4 * sin(k / 0.25 * PI * 0.5)
	if k < 0.45:
		return lerpf(-0.4, 1.0, (k - 0.25) / 0.2)
	var t := (k - 0.45) / 0.55
	return 1.0 - t * t * (3.0 - 2.0 * t)


func _update_gear(rat: Rat, tool: String, delta: float) -> void:
	## The worn gear in the left paw: made when the gear changes, hidden while
	## both paws are busy (the Pump Gun, a teammate in the Grapple Gloves),
	## popped when it is used.
	var want := rat.gear if PawProps.kind_of(rat.gear) != "gadget" else ""
	if want != _gear_id:
		_gear_id = want
		if _gear != null:
			_gear.queue_free()
			_gear = null
		if want != "":
			_gear = PawProps.make(want, rat.team, Color.WHITE)
			if _gear != null:
				_gear.position = Vector3(0.0, 0.03, -0.05)
				_gear.rotation = Vector3(-0.2, 0.0, -0.12)
				_gear.scale = Vector3.ONE * GEAR_SCALE
				_paws[0].add_child(_gear)
	if _gear == null:
		return
	_gear.visible = tool != "pumpgun" and not rat.hands_full()
	var used := rat.gear_fired or rat.gear_cd > _gear_cd_last + 0.05 or rat.glider_open != _glider_last
	_gear_cd_last = rat.gear_cd
	_glider_last = rat.glider_open
	if used:
		_gear_pop = 0.0001
	elif _gear_pop > 0.0:
		_gear_pop += delta
		if _gear_pop >= GEAR_POP:
			_gear_pop = 0.0


func _prop_kind() -> String:
	return PawProps.kind_of(_prop_key.get_slice("|", 0))


func _update_prop(rat: Rat, tool: String) -> void:
	## Remake the right paw's prop when what's in hand (or its colour) changes.
	var it := "" if tool != "" else ctl.current()
	if rat.hands_full():
		it = ""   # (Grapple Gloves full: both paws are busy)
	var paint := Blocks.paint_color(ctl.selected_color)
	var key := "%s|%s" % [it, PawProps.colour_of(it, rat.team, paint).to_html()] if PawProps.kind_of(it) != "" else ""
	if key == _prop_key:
		return
	_prop_key = key
	if _prop != null:
		_prop.queue_free()
		_prop = null
		_spark = null
	if key == "":
		return
	_prop = PawProps.make(it, rat.team, paint)
	if _prop == null:
		return
	# gripped in the right paw, standing up out of it and leaning in a little
	_prop.position = Vector3(0.0, 0.03, -0.05)
	_prop.rotation = Vector3(-0.25, 0.0, 0.12)
	_prop.scale = Vector3.ONE * PROP_SCALE
	_paws[1].add_child(_prop)
	_spark = PawProps.spark(_prop)
	_equip = EQUIP_TIME
