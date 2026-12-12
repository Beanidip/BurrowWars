class_name ViewModel
extends Node3D
## First-person hands, on the camera: two rat paws with claws that scratch at
## the ground while you dig, and - in the Mechanical Menagerie - the Pump Gun
## held two-handed (the pump strokes with every press) or the Tinker Wrench
## (swung in an arc). Anything else in hand rides in the right paw as a little
## papercraft prop (PawProps: a cardboard mallet for Bonk, a folded cube in the
## block's colour, a coiled spring, a sizzling TNT stick...): it dips in when
## you switch, swings or kicks back with each action and bobs as you walk.
## Photo level: the hands are PhotoHands (sculpted from a photo, three poses);
## the right one closes round a sculpted pick or the brass Tinker Wrench, and
## L brings a flip lighter out in the left (ctl.lighter_on: it drops out of
## view, comes back up holding it, the lid flips, the flame catches).
## Presentation only. Shown in first person only.

var ctl: PlayerController
var _paws: Array[Node3D] = []
var _gun: Node3D
var _wrench: Node3D
var _pick: Node3D               # Photo level: the digging pick in the right fist (sculpted, PhotoHands)
var _pwrench: Node3D            # Photo level: the brass Tinker Wrench, same fist
var _lighter: Node3D            # Photo level: the flip lighter under the left palm
var _glow: OmniLight3D          # its flame's light
var _lit := 0.0                 # 0 put away .. 1 out, open and burning
var _t := 0.0
var _swing := 0.0          # seconds into a tool swing / pump (counts down)
var _last_action := ""
var _last_action_t := 0.0
var _prop: Node3D          # the papercraft prop in the right paw (PawProps), or null
var _prop_key := ""        # what it was made for (item + colour), to remake it on a change
var _equip := 0.0          # seconds left of the switch-in dip
var _spark: Node3D         # a TNT stick's fizzing fuse tip
var _stripes: Array[MeshInstance3D] = []   # the team tape on each wrist cuff
var _stripe_team := -1

const EQUIP_TIME := 0.22
const LIGHTER_OUT := 1.15    # seconds to bring the lighter out and light it
const LIGHTER_AWAY := 0.45   # and to snap it shut and put it away
const HOLD_BASE := Vector3(0.27, -0.24, -0.5)     # Photo: the right fist holding a tool up
const HOLD_ROT := Vector3(0.3, 0.12, 0.0)
const LIGHTER_BASE := Vector3(-0.24, -0.2, -0.5)   # the left hand holding the lit lighter up
const LIGHTER_ROT := Vector3(0.3, -0.75, 0.0)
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
		var fold := ToolModels.box(arm, Vector3(0.012, 0.008, 0.32), Vector3(0, 0.047, 0), FUR.darkened(0.18))   # the fold
		var cuff := ToolModels.cyl(arm, 0.056, 0.05, Vector3(0, 0, -0.13), TAPE, Vector3(PI / 2, 0, 0))
		(cuff.mesh as CylinderMesh).radial_segments = 6
		var stripe := ToolModels.box(arm, Vector3(0.05, 0.012, 0.018), Vector3(0, 0.054, -0.13), Color(0.3, 0.5, 0.9))
		_stripes.append(stripe)
		if PhotoLook.on():
			_photo_paw(paw, side, RatBody.coat_of(ctl.rat.class_id if ctl != null and ctl.rat != null else "digger"))
		else:
			ToolModels.box(paw, Vector3(0.12, 0.07, 0.1), Vector3(0, 0, -0.02), PAD)
			for k in 3:
				var claw := ToolModels.box(paw, Vector3(0.022, 0.022, 0.07), Vector3(-0.035 + k * 0.035, 0.005, -0.09), CLAW)
				claw.rotation.x = -0.35
				ToolModels.box(paw, Vector3(0.026, 0.012, 0.026), Vector3(-0.035 + k * 0.035, 0.034, -0.05), BEAN)   # a toe bean
		if PhotoLook.on():   # Photo level: a real furry forearm over the paper tube
			fold.visible = false
			var sleeve := MeshInstance3D.new()
			sleeve.mesh = RatBody._split(RatBody.arm_mesh(), 1)
			sleeve.material_override = RatBody.fur_material(RatBody.coat_of(ctl.rat.class_id if ctl != null and ctl.rat != null else "digger"))
			sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.add_child(sleeve)
			sleeve.visible = not PhotoModels.has("rat", "hand")   # (the sculpted hand brings its own forearm)
			cuff.visible = sleeve.visible
			stripe.visible = sleeve.visible
			tube.visible = false
		paw.set_meta("side", side)
		add_child(paw)
		_paws.append(paw)
	_gun = ToolModels.pump_gun(0.62)
	add_child(_gun)
	_wrench = ToolModels.wrench(0.65)
	add_child(_wrench)
	if PhotoLook.on() and PhotoHands.ready():
		# what a rat digs with, the Tinker Wrench and a lighter: all sculpted, all held in a closed hand
		var fist := PhotoHands.socket(_paws[1], "Fist")
		if PhotoModels.has("props", "pick_head"):
			_pick = PhotoHands.pick()
			_pick.visible = false
			fist.add_child(_pick)
		if PhotoModels.has("props", "wrench"):
			_pwrench = PhotoHands.wrench()
			_pwrench.visible = false
			fist.add_child(_pwrench)
		if PhotoModels.has("props", "lighter_body"):
			_lighter = PhotoHands.lighter()
			_lighter.visible = false
			PhotoHands.socket(_paws[0], "Palm").add_child(_lighter)
			_glow = OmniLight3D.new()
			_glow.light_color = Color(1.0, 0.7, 0.4)
			_glow.omni_range = 3.2
			_glow.omni_attenuation = 0.6   # (gentle falloff: the hand is centimetres from the flame and must not burn out)
			_glow.shadow_enabled = false
			_glow.visible = false
			add_child(_glow)


static func _photo_paw(paw: Node3D, side := 1.0, coat_id := 0) -> void:
	## Photo level: the player's own hand in place of the felt block: PhotoHands
	## (sculpted from a photo, wearing it as its texture; the left hand is the
	## right one mirrored). Without the model file: a rounded palm, four slim
	## toes that curl a little, and small claws, built in code.
	if PhotoHands.ready():
		PhotoHands.build(paw, side, coat_id)
		return
	var skin := RatBody.skin_material("paw")
	var palm := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.058
	pm.height = 0.116
	pm.radial_segments = 20
	pm.rings = 10
	palm.mesh = pm
	palm.scale = Vector3(1.0, 0.6, 0.95)
	palm.position = Vector3(0, 0, -0.015)
	palm.material_override = skin
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paw.add_child(palm)
	for k in 4:
		var x := -0.039 + k * 0.026
		var toe := MeshInstance3D.new()
		var tm := CapsuleMesh.new()
		tm.radius = 0.0125
		tm.height = 0.07 if k == 1 or k == 2 else 0.06
		tm.radial_segments = 10
		tm.rings = 4
		toe.mesh = tm
		toe.material_override = skin
		toe.position = Vector3(x, -0.004, -0.078)
		toe.rotation = Vector3(PI / 2 - 0.3, 0, (1.5 - k) * 0.1)
		toe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paw.add_child(toe)
		var claw := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.007
		cm.height = 0.03
		cm.radial_segments = 8
		claw.mesh = cm
		claw.material_override = RatBody.std("claw", Color(0.9, 0.86, 0.78), 0.35)
		claw.position = Vector3(x + (k - 1.5) * 0.004, -0.02, -0.116)
		claw.rotation = Vector3(-PI / 2 - 0.5, 0, 0)
		claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paw.add_child(claw)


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
	bob += sin(_t * 1.7) * 0.0035   # (a slow idle breath, so held paws are never dead still)
	var tool := rat.equipped if ctl.m.menagerie.on and (rat.equipped == "pumpgun" or rat.equipped == "wrench") else ""
	_update_prop(rat, tool)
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
	var digging := rat.anim_action == "dig" and rat.anim_action_t > 0.0
	# Photo: what the right fist holds - the brass wrench, or the pick (which
	# stands in for the paper Bonk mallet too: the rat's one digging, bonking tool)
	var held := _held(rat, tool)
	var pick := held != ""
	if _pick != null:
		_pick.visible = held == "pick"
	if _pwrench != null:
		_pwrench.visible = held == "wrench"
	_wrench.visible = tool == "wrench" and held != "wrench"
	if PhotoLook.on():
		PhotoHands.set_pose(_paws[1], ("gripw" if held == "wrench" else "grip") if pick else "open", pick, false, delta)
	var flame := _lighter_step(rat, tool, delta)
	for paw in _paws:
		var side: float = paw.get_meta("side")
		var base := Vector3(side * 0.22, -0.2 + bob, -0.46)
		var rot := Vector3(0.35, -side * 0.15, side * 0.1)   # (tipped up: the claws show)
		if tool == "pumpgun":
			# both paws on the gun: right on the grip, left on the pump
			base = Vector3(0.16, -0.18 + bob, -0.44) if side > 0.0 else Vector3(0.11, -0.16 + bob, -0.6 + arc * 0.05)
			rot = Vector3(0.0, 0.0, 0.0)
		elif side < 0.0 and _lit > 0.0:
			# the lighter: the hand drops out of sight, comes back up holding it
			var up := smoothstep(0.3, 0.6, _lit)
			var down := smoothstep(0.0, 0.26, _lit) * (1.0 - up)
			base = base.lerp(LIGHTER_BASE + Vector3(0, bob, 0), up) + Vector3(0, -0.42 * down, 0)
			if _lit > 0.26:
				rot = LIGHTER_ROT
		elif tool == "wrench" and side > 0.0 and not pick:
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
		elif pick and side > 0.0:
			# Photo: the pick held up in the right paw; digging chops it forward and down
			base = HOLD_BASE + Vector3(sway, bob, 0)
			rot = HOLD_ROT
			if digging:
				var chop := 0.5 + 0.5 * sin(_t * 11.0)
				rot.x -= chop * 0.9
				base += Vector3(-chop * 0.04, chop * 0.05, -chop * 0.07)
			elif _swing > 0.0:   # (a bonk, a wrench swing: one hard chop forward and down)
				rot.x -= arc * 1.2
				base += Vector3(-arc * 0.04, arc * 0.05, -arc * 0.06)
		elif digging and not pick:
			# scratching: the paws rake down in turn
			var phase := _t * 22.0 + (0.0 if side > 0.0 else PI)
			var rake := 0.5 + 0.5 * sin(phase)
			base += Vector3(-side * 0.03, 0.08 - rake * 0.16, -0.12 + rake * 0.06)
			rot.x = -0.6 + rake * 0.9
		paw.position = paw.position.lerp(base, minf(1.0, delta * 20.0))
		paw.rotation = rot
	if _glow != null:
		_glow.visible = flame > 0.01
		if _glow.visible:
			_glow.global_position = (_lighter.get_node("Flame") as Node3D).global_position + Vector3(0, 0.05, 0)
			_glow.light_energy = 0.3 * flame * (1.0 + 0.04 * sin(_t * 3.1))   # (steady: it breathes, it does not flicker)
	if _spark != null:
		_spark.scale = Vector3.ONE * (0.7 + 0.6 * absf(sin(_t * 37.0)) * (0.6 + 0.4 * sin(_t * 11.0)))
		_spark.rotation.y = _t * 9.0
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


func _held(rat: Rat, tool: String) -> String:
	## Photo level: the sculpted tool in the right fist ("" for none / a paper prop / bare paws).
	if _pick == null or not PhotoLook.on() or rat.hands_full() or tool == "pumpgun":
		return ""
	if _pwrench != null and (tool == "wrench" or (tool == "" and ctl.current() == "wrench")):
		return "wrench"
	return "pick" if _prop == null and tool == "" else ""


func _lighter_step(rat: Rat, tool: String, delta: float) -> float:
	## The lighter's little performance, out and away again; returns how much flame (0..1).
	if _lighter == null:
		return 0.0
	var want := ctl.lighter_on and PhotoLook.on() and tool != "pumpgun" and not rat.hands_full()
	var was := _lit
	_lit = move_toward(_lit, 1.0 if want else 0.0, delta / (LIGHTER_OUT if want else LIGHTER_AWAY))
	var out := _lit > 0.26          # (it appears, and the fingers close on it, while the hand is below the view)
	_lighter.visible = out
	var lid := smoothstep(0.6, 0.74, _lit)
	# the thumb lifts off the wheel as the lid goes back, then snaps down on it
	var cock := smoothstep(0.66, 0.8, _lit) * (1.0 - smoothstep(0.84, 0.88, _lit)) if want else 0.0
	PhotoHands.set_pose(_paws[0], "hold" if out else "open", out, false, delta, cock)
	var flame := smoothstep(0.87, 1.0, _lit)
	PhotoHands.set_lighter(_lighter, lid, flame)
	if was < 0.6 and _lit >= 0.6:
		Sfx.play("tick", -7.0, 1.5)      # the lid flips open
	elif was < 0.87 and _lit >= 0.87:
		Sfx.play("tick", -9.0, 0.75)     # the wheel strikes
		PhotoHands.strike(_lighter)
	elif was > 0.6 and _lit <= 0.6:
		Sfx.play("tick", -6.0, 1.15)     # snapped shut
	return flame


func _prop_kind() -> String:
	return PawProps.kind_of(_prop_key.get_slice("|", 0))


func _update_prop(rat: Rat, tool: String) -> void:
	## Remake the right paw's prop when what's in hand (or its colour) changes.
	var it := "" if tool != "" else ctl.current()
	if _pick != null and it == "bonk" and PhotoLook.on():
		it = ""   # (Photo: the sculpted pick is the Bonk tool; no paper mallet)
	if _pwrench != null and it == "wrench" and PhotoLook.on():
		it = ""   # (and the brass wrench is the Tinker Wrench)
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
