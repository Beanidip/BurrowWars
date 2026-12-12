extends Node3D
## Dev rig (Photo level): the first-person hands on their own, in seconds -
## no match, no map. Builds both PhotoHands paws on a camera the way ViewModel
## does and shoots each state: open paws, the pick, the brass wrench, the
## lighter flipped open and lit. Forward+ only:
##   OUT=/tmp/x xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-method forward_plus \
##     --rendering-driver vulkan --resolution 960x540 --path . res://tests/dev/hand_shot.tscn
## Optional: SHOTS=open,half,pick,wrench,closing,shut,lid,cock,lighter  FOV=80  LOOK=pitch,yaw (degrees)
##   EYE=x,y,z AT=x,y,z (stand the camera anywhere)  DARK=1 (only the flame lights it)

var _paws: Array[Node3D] = []
var _pick: Node3D
var _wrench: Node3D
var _lighter: Node3D
var _glow: OmniLight3D


func _ready() -> void:
	var dark := OS.get_environment("DARK") == "1"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.background_energy_multiplier = 0.05 if dark else 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	sun.light_energy = 0.0 if dark else 1.4
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(8, 0.2, 8)
	floor_mi.mesh = bm
	floor_mi.position = Vector3(0, -1.0, -2.5)
	floor_mi.material_override = RatBody.std("rig_floor", Color(0.42, 0.3, 0.2), 0.8)
	add_child(floor_mi)
	var wall := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(8, 4, 0.2)
	wall.mesh = wm
	wall.position = Vector3(0, 0.5, -3.2)
	wall.material_override = RatBody.std("rig_wall", Color(0.5, 0.47, 0.42), 0.9)
	add_child(wall)
	var cam := Camera3D.new()
	cam.fov = float(OS.get_environment("FOV")) if OS.get_environment("FOV") != "" else 80.0
	if OS.get_environment("LOOK") != "":   # (aim the camera down at the hands for a close look, degrees: "pitch,yaw")
		var lk := OS.get_environment("LOOK").split_floats(",")
		cam.rotation_degrees = Vector3(lk[0], lk[1], 0)
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	if OS.get_environment("EYE") != "":    # (or stand the camera anywhere and look at a point: EYE=x,y,z AT=x,y,z)
		var e := OS.get_environment("EYE").split_floats(",")
		var a := OS.get_environment("AT").split_floats(",")
		cam.look_at_from_position(Vector3(e[0], e[1], e[2]), Vector3(a[0], a[1], a[2]))
	var rig := Node3D.new()   # (the hands hang where the game's camera would hold them, whatever LOOK does)
	add_child(rig)
	for side: float in [-1.0, 1.0]:
		var paw := Node3D.new()
		PhotoHands.build(paw, side, 0)
		rig.add_child(paw)
		_paws.append(paw)
	var fist := PhotoHands.socket(_paws[1], "Fist")
	_pick = PhotoHands.pick()
	fist.add_child(_pick)
	_wrench = PhotoHands.wrench()
	fist.add_child(_wrench)
	_lighter = PhotoHands.lighter()
	PhotoHands.socket(_paws[0], "Palm").add_child(_lighter)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.7, 0.4)
	_glow.omni_range = 3.2
	_glow.omni_attenuation = 0.6   # (gentle falloff: the hand is centimetres from the flame and must not burn out)
	rig.add_child(_glow)
	_run.call_deferred()


func _state(what: String) -> void:
	## open | pick | half (the fist half shut on the pick) | wrench | lighter | lid | shut | cock (thumb lifted to strike) | strike (thumb down, the sparks flying) | closing (the lighter's hand half shut)
	var held := what == "pick" or what == "wrench" or what == "half"
	_pick.visible = what == "pick" or what == "half"
	_wrench.visible = what == "wrench"
	PhotoHands.set_pose(_paws[1], ("gripw" if what == "wrench" else "grip") if held else "open", held, true)
	if what == "half":
		PhotoHands.pose_at(_paws[1], "grip", 0.5)
	_paws[1].position = ViewModel.HOLD_BASE if held else Vector3(0.22, -0.2, -0.46)
	_paws[1].rotation = ViewModel.HOLD_ROT if held else Vector3(0.35, -0.15, 0.1)
	var lit := what == "lighter" or what == "lid" or what == "shut" or what == "cock" or what == "closing" or what == "strike"
	_lighter.visible = lit
	PhotoHands.set_pose(_paws[0], "hold" if lit else "open", lit, true, 0.016, 1.0 if what == "cock" else 0.0)
	if what == "closing":
		PhotoHands.pose_at(_paws[0], "hold", 0.5)
	_paws[0].position = ViewModel.LIGHTER_BASE if lit else Vector3(-0.22, -0.2, -0.46)
	_paws[0].rotation = ViewModel.LIGHTER_ROT if lit else Vector3(0.35, 0.15, -0.1)
	PhotoHands.set_lighter(_lighter, 0.0 if what == "shut" or what == "closing" else (0.5 if what == "lid" else 1.0), 1.0 if what == "lighter" else 0.0)
	_glow.visible = what == "lighter"
	_glow.light_energy = 0.3


func _run() -> void:
	var out := OS.get_environment("OUT")
	var shots := OS.get_environment("SHOTS")
	for what: String in (shots.split(",") if shots != "" else PackedStringArray(["open", "pick", "wrench", "lighter", "lid"])):
		_state(what)
		for i in 6:
			await get_tree().process_frame
		_glow.global_position = (_lighter.get_node("Flame") as Node3D).global_position + Vector3(0, 0.05, 0)
		if what == "strike":
			# the sparks live 0.2 s, less than one frame on a software renderer: slow them for the still
			var spark := _lighter.get_node("Spark") as CPUParticles3D
			spark.speed_scale = 0.2 / maxf(0.001, 2.2 * get_process_delta_time()) * 0.5
			PhotoHands.strike(_lighter)
		for i in (2 if what == "strike" else 4):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/hand_%s.png" % [out, what])
		print("shot ", what)
	get_tree().quit()
