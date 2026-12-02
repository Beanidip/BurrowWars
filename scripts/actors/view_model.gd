class_name ViewModel
extends Node3D
## First-person hands, on the camera: two rat paws with claws that scratch at
## the ground while you dig, and - in the Mechanical Menagerie - the Pump Gun
## held two-handed (the pump strokes with every press) or the Tinker Wrench
## (swung in an arc). Presentation only. Shown in first person only.

var ctl: PlayerController
var _paws: Array[Node3D] = []
var _gun: Node3D
var _wrench: Node3D
var _t := 0.0
var _swing := 0.0          # seconds into a tool swing / pump (counts down)
var _last_action := ""
var _last_action_t := 0.0

const FUR := Color(0.58, 0.5, 0.46)
const PAD := Color(0.93, 0.62, 0.66)
const CLAW := Color(0.94, 0.92, 0.86)


func _ready() -> void:
	for side in [-1.0, 1.0]:
		var paw := Node3D.new()
		var arm := ToolModels.box(paw, Vector3(0.09, 0.09, 0.34), Vector3(0, -0.02, 0.16), FUR)
		arm.rotation.x = 0.15
		ToolModels.box(paw, Vector3(0.12, 0.07, 0.1), Vector3(0, 0, -0.02), PAD)
		for k in 3:
			var claw := ToolModels.box(paw, Vector3(0.022, 0.022, 0.07), Vector3(-0.035 + k * 0.035, 0.005, -0.09), CLAW)
			claw.rotation.x = -0.35
		paw.set_meta("side", side)
		add_child(paw)
		_paws.append(paw)
	_gun = ToolModels.pump_gun(0.62)
	add_child(_gun)
	_wrench = ToolModels.wrench(0.65)
	add_child(_wrench)


func _process(delta: float) -> void:
	var rat := ctl.rat
	var show := ctl.first_person and ctl.machine() == null and not ctl.ui_open and rat.stun <= 0.0
	visible = show
	if not show:
		return
	_t += delta
	var moving := Vector2(rat.vel.x, rat.vel.z).length()
	var bob := sin(_t * 9.0) * 0.012 * minf(moving / 4.0, 1.0)
	var tool := rat.equipped if ctl.m.menagerie.on and (rat.equipped == "pumpgun" or rat.equipped == "wrench") else ""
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
		elif digging:
			# scratching: the paws rake down in turn
			var phase := _t * 22.0 + (0.0 if side > 0.0 else PI)
			var rake := 0.5 + 0.5 * sin(phase)
			base += Vector3(-side * 0.03, 0.08 - rake * 0.16, -0.12 + rake * 0.06)
			rot.x = -0.6 + rake * 0.9
		paw.position = paw.position.lerp(base, minf(1.0, delta * 20.0))
		paw.rotation = rot
	if tool == "pumpgun":
		_gun.position = Vector3(0.14, -0.13 + bob, -0.5 + arc * 0.03)
		_gun.rotation = Vector3(0.05 + arc * 0.06, 0.1, 0.0)    # angled in toward the crosshair
		var pump := _gun.get_child(0).get_node("Pump") as Node3D
		pump.position.z = -0.26 + arc * 0.12          # the pump strokes back
	elif tool == "wrench":
		var swing := arc * 1.0
		# held up and back; the swing chops forward and down across the view
		_wrench.position = Vector3(0.2 - arc * 0.08, -0.16 + bob + arc * 0.03, -0.42)
		_wrench.rotation = Vector3(1.1 - swing, 0.3 - arc * 0.6, -0.35 - arc * 0.25)
