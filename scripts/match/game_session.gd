class_name GameSession
extends Node
## Composes one playable session: Match (rules) + MatchView (juice) +
## PlayerController (input/camera) + Hud (interface) + environment.

signal exit_requested
signal rematch_requested(to_lobby: bool)
signal first_match_requested   # Learn to Play's results: a ready-made first match (MainMenu.first_match_settings)
signal play_requested(settings: Dictionary)   # the level editor: a test match, or back from one
signal start_requested          # the host ends the lobby: start the match
signal jump_requested(settings: Dictionary)   # the debug menu: another map or mode, now
signal rulez_changed(rulez: Dictionary)   # the owner changed the Rulez (the lobby, or the admin panel mid-match): what the next match starts with

var settings: Dictionary = {}
var net_info: Dictionary = {}   # online client: the server's welcome
var loading: LoadingScreen      # Main's loading screen, lifted once the world is meshed (null: mesh near the player now)
var loaded := false             # the world is meshed and the match running
var _built_at := 0             # msec the session started building (for the log)
var _meshed_ms := -1           # msec after _built_at when every chunk was placed (for the log)
var _load_frames := 0          # frames drawn behind the loading screen (for the log)
var _load_slow := 0            # of those, frames over 100 ms (shader compiles, big uploads)
var _load_worst := 0.0         # the longest of them, in seconds
var _load_hitches: Array[String] = []   # the first dozen of those slow frames: "340 ms at 12%"
var _sheets_ms := 0            # time spent cutting the rats' shared sheets while loading
var _load_t0 := 0              # msec the loading screen's world build began
var _load_last_us := 0         # the previous loading frame's clock
var m: Match
var net: Node                   # NetServer when hosting, NetClient when joined
var player: Rat
var ctl: PlayerController
var hud: Hud


var _sun: DirectionalLight3D
var _mview: MenagerieView
var _view: MatchView
var _warm: Node3D
var _recorded := false             # this match's haul is in the career totals
var _sheet_jobs: Array = []        # rat sprite sheets still to make behind the loading screen
var _warm_frame := 0
var _warming := false              # the warm-up is still adding things, one a frame
var _warm_costs: Array = []        # [label, ms] per warm-up step (the loading log lists the slowest)
var _warm_ms := 0
var _props: Node3D
var _motes: PaperMotes
var _backdrop: Node3D
var _env: Environment
var _sea: MeshInstance3D
var _blobs: BlobShadows


func _warm_shaders() -> void:
	## The Compatibility renderer can't precompile shader pipelines: each
	## material is compiled the first time it is drawn, which hitches mid-game
	## (a wave of new machines, a first explosion). So, behind the loading
	## screen, one of everything is drawn in front of the camera for a few
	## frames, then removed (Godot docs, "Reducing stutter from shader
	## compilations": the Compatibility renderer's approach).
	## The cover stays on its picture until this is done: once the diorama is
	## live, the player's view draws nothing, so a model added after that
	## would only be compiled when it first turns up in the game.
	if loading != null:
		loading.held = true
	await _warm_steps()
	if loading != null and is_instance_valid(loading):
		loading.held = false


var _warm_left: Array[Node3D] = []   # the warm-up's models, some not in the tree yet


func _warm_steps() -> void:
	await get_tree().process_frame
	await get_tree().process_frame   # (the camera has found the player by now)
	var cam := ctl.cam if ctl != null else null
	if cam == null or not is_instance_valid(cam) or _warm_frame < 0:   # (-1: loading already finished)
		return
	_warm = Node3D.new()
	_warm.name = "ShaderWarmup"
	cam.add_child(_warm)
	_warm.position = Vector3(0, 0, -4.0)
	var models: Array[Node3D] = []
	if _mview != null:
		models.append_array(_mview.warmup_models())
	if _view != null:
		models.append_array(_view.warmup_models())
	models.append(ToolModels.pump_gun())
	models[-1].name = "Pump gun"
	models.append(ToolModels.wrench())
	models[-1].name = "Wrench"
	models.append_array(TeleporterView.warmup_models())   # (the printer's LEDs, scan bar and paper)
	models.append_array(warm_extras())
	# The lamp goes in first, so each model compiles its lit-by-a-lamp
	# variant in the same frame as its plain one (the machines' eye lights).
	var lamp := OmniLight3D.new()
	lamp.omni_range = 4.0
	_warm.add_child(lamp)
	# One thing a frame: a driver that takes half a second per shader (AMD's
	# OpenGL) then shows a moving loading screen instead of one frozen frame
	# for 20 s, and the log can say what each one cost.
	_warming = true
	_warm_costs.clear()
	var t_all := Time.get_ticks_msec()
	var at := _warm.global_position
	var steps: Array = []
	for k in models.size():
		steps.append(models[k])
	_warm_left = models
	if _mview != null:
		steps.append("menagerie effects")
	if _view != null:
		steps.append("match effects")
	for k in steps.size():
		if not is_instance_valid(_warm):
			break
		var step: Variant = steps[k]
		var label := ""
		if step is Node3D:
			var n: Node3D = step
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			_warm.add_child(n)
			n.position = Vector3((k % 8) * 0.5 - 1.75, (k / 8) * 0.5 - 0.75, 0)
			label = warm_label(n)
		elif step == "menagerie effects":
			_mview.warmup_effects(at)
			label = step
		else:
			_view.warmup_effects(at)
			label = step
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		_warm_costs.append([label, (Time.get_ticks_usec() - t0) / 1000.0])
	for k in steps.size():   # (anything not added because the warm-up was cut short)
		if steps[k] is Node3D and is_instance_valid(steps[k]) and steps[k].get_parent() == null:
			steps[k].free()
	_warm_left = []
	_warm_ms = Time.get_ticks_msec() - t_all
	_warming = false
	_warm_frame = Engine.get_process_frames()
	if loading == null:
		_drop_warm()


static func warm_label(n: Node) -> String:
	## A warm-up step's name for the loading log: the node's name and the
	## shaders its meshes use ("standard" for Godot's own material).
	var shaders := {}
	var stack: Array[Node] = [n]
	while not stack.is_empty() and shaders.size() < 4:
		var c: Node = stack.pop_back()
		stack.append_array(c.get_children())
		var mats: Array = []
		var mesh: Mesh = null
		if c is GeometryInstance3D:
			mats.append((c as GeometryInstance3D).material_override)
		if c is MeshInstance3D:
			mesh = (c as MeshInstance3D).mesh
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			mesh = (c as MultiMeshInstance3D).multimesh.mesh
		elif c is CPUParticles3D:
			mesh = (c as CPUParticles3D).mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		if c is MeshInstance3D and mesh != null:
			for i in mesh.get_surface_count():
				mats.append((c as MeshInstance3D).get_surface_override_material(i))
		if c is Label3D:
			shaders["label"] = true
		elif c is SpriteBase3D:
			shaders["sprite"] = true
		for mat in mats:
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
				var f := (mat as ShaderMaterial).shader.resource_path.get_file().get_basename()
				shaders[f if f != "" else "shader in code"] = true
			elif mat is BaseMaterial3D:
				shaders["standard"] = true
	var tag := ",".join(PackedStringArray(shaders.keys()))
	return "%s (%s)" % [n.name, tag] if tag != "" else String(n.name)


static func warm_summary(costs: Array, total_ms: int, top := 12) -> String:
	## "warm-up: 41 steps in 9310 ms; slowest: wheel (paper_card) 912 ms, ..."
	var sorted := costs.duplicate()
	sorted.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var parts: Array[String] = []
	for i in mini(top, sorted.size()):
		parts.append("%s %d ms" % [sorted[i][0], roundi(float(sorted[i][1]))])
	return "warm-up: %d steps in %d ms; slowest: %s" % [costs.size(), total_ms, ", ".join(parts)]


static func warm_extras() -> Array[Node3D]:
	## The rest of what a match can first draw mid-game: a Squeak Ping pin, a
	## chalk quad, the Capture the Cheese pedestal, wheel, spotlight and trail,
	## the Paper Airplane, a glow crystal's halo, and the 3D label variants
	## (through walls or not, fixed on screen or not).
	var out: Array[Node3D] = []
	out.append(PingView.build_pin("enemy", "Warm"))
	out.append(ChalkView.warm_model())
	var cv := CaptureView.new()
	out.append(cv._make_pedestal(0))
	out.append(cv._make_wheel(1))
	var spot := cv._make_spotlight(0)
	spot.visible = true
	out.append(spot)
	out.append(cv._make_trail())
	cv.free()
	out.append(RatSprite.warm_plane())
	out.append(CrystalGlow.warm_halo())
	out.append(RatSprite.warm_origami())   # (the printer's origami fold: the card shader, folded)
	out.append_array(GizmoJuice.warm())   # (the gizmo juice: glow rings, ripples, foil shells)
	out.append(ScrapPool.warm())          # (the one-draw confetti, scrap and dust pool)
	out.append(SetupWallView.warm())      # (the Setup Phase wall's folding panels)
	out.append(PaperMotes.warm())         # (the paper motes in the air)
	out.append_array(RubeView.warm_models())   # (the transport gizmos' arms and streams)
	out.append(ZiplineView.warm_model())
	var arc := MeshInstance3D.new()   # (the rainbow chalk of the gizmo paths)
	arc.mesh = QuadMesh.new()
	arc.material_override = GizmoArcView.material()
	out.append(arc)
	var ghost := MeshInstance3D.new()   # (a pinned ghost gizmo's see-through chalk)
	ghost.mesh = QuadMesh.new()
	ghost.material_override = GizmoArcView.pin_material(0.75)
	out.append(ghost)
	var key := MeshInstance3D.new()   # (a Wind-up Decoy's brass key)
	key.mesh = BoxMesh.new()
	key.material_override = WindKeyView.material()
	out.append(key)
	var names := ["Ping pin", "Chalk", "Wheel pedestal", "Wheel", "Wheel spotlight", "Wheel trail", "Paper airplane", "Crystal halo", "Clothesline"]
	for i in names.size():
		out[i].name = names[i]
	for through in [true, false]:
		for fixed in [true, false]:
			var l := Label3D.new()
			l.text = "Warm"
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = through
			l.fixed_size = fixed
			l.outline_size = 10
			l.pixel_size = 0.004
			l.name = "Label%s%s" % [" through walls" if through else "", " fixed size" if fixed else ""]
			out.append(l)
	return out


func _drop_warm() -> void:
	## Remove the warm-up once it has drawn (a few frames), after the last step.
	while _warming:
		await get_tree().process_frame
	while Engine.get_process_frames() < _warm_frame + 3:
		await get_tree().process_frame
	if is_instance_valid(_warm):
		_warm.free()
	_warm = null


func apply_graphics() -> void:
	## The Graphics setting, live: shadows, terrain detail, paper flowers, machine range.
	if _sun != null:
		Graphics.apply_sun(_sun)
	if m != null and m.world != null:
		m.world.set_look(Graphics.look())
		if m.world.terrain_material() != null:
			Graphics.apply_terrain(m.world.terrain_material())
	PaperKit.set_look(Graphics.look())
	if _props != null:
		_props.visible = bool(Graphics.profile()["props"])
	if _backdrop != null:
		_backdrop.visible = bool(Graphics.profile().get("backdrop", true))   # (Potato: past its 85-block far plane anyway)
	if _env != null:
		Graphics.apply_fog(_env)
	if _blobs != null:
		_blobs.apply()
	if _motes != null:
		_motes.apply()
	if ctl != null and ctl.cam != null:
		ctl.cam.far = Graphics.far()
	if m != null and m.world != null:
		m.world.set_terrain_far(Graphics.terrain_far())
	if is_inside_tree():
		get_tree().root.scaling_3d_scale = Graphics.render_scale()
		get_tree().root.msaa_3d = Viewport.MSAA_DISABLED   # (no MSAA, FXAA or TAA on any level: the paper look doesn't need it)
		get_tree().root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	VoxelWorld.remesh_batch = int(Graphics.profile().get("remesh_batch", 12))
	VoxelWorld.remesh_place = int(Graphics.profile().get("remesh_place", 12))
	MenagerieView.model_range = float(Graphics.profile()["model_range"])
	MenagerieView.eye_lights = int(Graphics.profile()["eye_lights"])
	CrystalGlow.lights = int(Graphics.profile().get("crystal_lights", 4))
	_apply_switches()


func _apply_switches() -> void:
	## The hidden debug switches (VisualSwitches, Shift+F3, the visual
	## benchmark): each takes one costly feature away on top of the level.
	var vs := VisualSwitches
	if _sun != null and not vs.on("shadows"):
		_sun.shadow_enabled = false
	if m != null and m.world != null:
		var tm := m.world.terrain_material()
		if tm != null:
			if not vs.on("terrain_detail"):
				tm.set_shader_parameter("detail_scale", 0.0)
			if not vs.on("terrain_grid"):
				tm.set_shader_parameter("near_grid", 0.0)
			tm.set_shader_parameter("ink", Graphics.INK if vs.on("terrain_grid") else 0.0)   # (Lite and Smooth: the inked cut edge)
			tm.set_shader_parameter("saturation", 1.15 if vs.on("grading") else 1.0)
		if m.world.paper_water != vs.on("water"):
			m.world.paper_water = vs.on("water")
			m.world.set_look(Graphics.look())
	if ctl != null and ctl.cam != null and not vs.on("far"):
		ctl.cam.far = minf(ctl.cam.far, 85.0)
	if m != null and m.world != null and not vs.on("far"):
		m.world.set_terrain_far(minf(Graphics.terrain_far(), 85.0))
	if _backdrop != null and not vs.on("backdrop"):
		_backdrop.visible = false
	if _props is PaperProps:
		(_props as PaperProps).show_parts(vs.on("flowers"), vs.on("clouds"))
	if _motes != null:
		_motes.apply()
	if _env != null:
		_env.background_mode = Environment.BG_SKY if vs.on("sky") else Environment.BG_COLOR
		_env.background_color = Color(0.5, 0.68, 0.92)
		if not vs.on("grading"):
			_env.fog_enabled = false
		else:
			_env.fog_enabled = true
	if _sea != null:
		_sea.visible = vs.on("sea")
	MatchView.set_rim(vs.on("rim"))
	if _view != null and _view.crumple != null:
		_view.crumple.visible = vs.on("crumple")


static func _night_look(e: Environment, sun: DirectionalLight3D, sky_mat: ShaderMaterial) -> void:
	## A night arena (Arenas.night: Blade-Rat City): the paper sky turns
	## indigo with the cheese moon up, the haze goes teal, the sun becomes
	## cool moonlight and the shade leans blue. Colours only (no extra
	## lights or post-processing), so it costs nothing on Potato; the
	## neon comes from the arena's glow crystals and painted signs.
	sky_mat.set_shader_parameter("night", 0.9)
	e.ambient_light_color = Color(0.46, 0.5, 0.86)
	e.fog_light_color = Color(0.2, 0.32, 0.42)
	sun.light_color = Color(0.64, 0.74, 1.0)
	sun.light_energy = 0.46


static var current: GameSession   # the session in play (a new online round starts before the last one has gone)


func _ready() -> void:
	current = self
	_built_at = Time.get_ticks_msec()
	var magenta := String(settings.get("mode", "")) == "menagerie"
	if magenta != RatSprite.colony_magenta:   # (team colours are baked into cached sheets)
		RatSprite.colony_magenta = magenta
		RatSprite.clear_caches()
	RatSprite.drop_pictures()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	# a painted paper sky, warm ambient light, and a soft haze into the distance
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://assets/shaders/paper_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.76, 0.70, 0.84)   # (shade leans warm lavender, like a soft ink wash: never cold navy on a team floor)
	e.ambient_light_energy = Graphics.AMBIENT   # (the terrain adds its own warm-bounce / sky-fill ambient)
	e.fog_enabled = true
	e.fog_light_color = Color(0.74, 0.84, 0.95)
	e.fog_density = 0.0055
	e.fog_sky_affect = 0.0
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	add_child(env)
	_env = e
	# the sun: warm, low enough for long soft shadows across the craft table
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.88, 0.66)   # golden late-afternoon light
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.shadow_opacity = Graphics.SHADOW_OPACITY
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.3
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	_sun = sun
	if Arenas.night(String(settings.get("arena", ""))) or (String(settings.get("mode", "")) == "free" and bool(settings.get("night", false))):
		_night_look(e, sun, sky_mat)   # (a night arena, or Free Build with Sky: Night)

	# a calm sea around the island so the world edge never shows a void
	# (a frame around the island, not a sheet through it: underground you
	# must never see the sea surface cutting across your tunnels)
	var sea := MeshInstance3D.new()
	var sv := PackedVector3Array()
	var far := 450.0
	var sx := float(VoxelWorld.SX) * 0.5
	var sz := float(VoxelWorld.SZ) * 0.5
	for r: Array in [[-far, -far, far, -sz], [-far, sz, far, far], [-far, -sz, -sx, sz], [sx, -sz, far, sz]]:
		var a := Vector3(r[0], 0, r[1])
		var b := Vector3(r[2], 0, r[1])
		var c := Vector3(r[2], 0, r[3])
		var d := Vector3(r[0], 0, r[3])
		sv.append_array([a, b, c, a, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sv
	var plane := ArrayMesh.new()
	plane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	sea.mesh = plane
	var sea_mat := ShaderMaterial.new()      # strips of wave-cut blue paper
	sea_mat.shader = load("res://assets/shaders/paper_sea.gdshader")
	sea.material_override = sea_mat
	sea.position = Vector3(VoxelWorld.SX * 0.5, MapGenerator.GROUND - 3.4, VoxelWorld.SZ * 0.5)
	add_child(sea)
	_sea = sea
	var backdrop := PaperBackdrop.new()  # rings of card hills, forest and mountains round the set
	backdrop.name = "PaperBackdrop"
	add_child(backdrop)
	_backdrop = backdrop

	m = Match.new()
	m.name = "Match"
	add_child(m)
	if loading != null:
		m.bot_holds["local"] = true   # (the bots wait until the loading screen is gone and the player can move)
		loading.tree_exited.connect(_on_cover_gone, CONNECT_ONE_SHOT)
	var online_client := String(settings.get("net", "")) == "client"
	m.setup(settings, true, online_client)
	var props := PaperProps.new()       # clouds on strings, team banners, paper flowers
	props.name = "PaperProps"
	props.world = m.world
	props.m = m
	add_child(props)
	_props = props
	_motes = PaperMotes.new()          # paper flecks drifting round the camera (none on Potato)
	add_child(_motes)
	var amb := Ambience.new()          # the breeze in the open, the cave tone underground
	amb.m = m
	amb.listener = func() -> Node3D:
		if _view != null and _view.ctl != null and _view.ctl.spec.active() and _view.ctl.cam != null:
			return _view.ctl.cam   # (spectating: where you look from)
		return _view.listener if _view != null and _view.listener != null else player
	add_child(amb)
	var blobs := BlobShadows.new()     # Potato's flat shadows under rats and machines
	blobs.name = "BlobShadows"
	blobs.m = m
	add_child(blobs)
	_blobs = blobs
	apply_graphics()
	Config.setting_changed.connect(func(key: String) -> void:
		if key == "graphics":
			apply_graphics()
		elif key == "reduced_motion" and _motes != null:
			_motes.apply())
	m.rat_spawned.connect(_attach_sprite)
	m.windup_spawned.connect(_attach_windup)
	if online_client:
		var nc := NetClient.new(m, net_info)
		nc.name = "NetClient"
		net = nc
		nc.loading = loading != null
		add_child(nc)
		player = nc.me()
		player.net_local = true
	else:
		var team := int(settings.get("team", 0))
		player = m.spawn_rat(team, String(settings.get("class", "digger")), false)
		player.hat = Hats.worn()
		player.stock = PaperStocks.worn()
		var was: Variant = settings.get("editor")
		if m.free_mode and was is Dictionary and was.get("at") is Vector3:   # (back from a test match: where you left off)
			player.position = was["at"]
			player.yaw = float(was.get("yaw", player.yaw))
			player.flying = bool(was.get("flying", false))
			player.unstick()
		if not m.free_mode:
			var size := int(settings.get("team_size", 2))
			var pick := 1
			for i in size - 1:
				m.spawn_rat(team, ClassDefs.ORDER[pick % 4], true)
				pick += 1
			for i in (0 if m.menagerie.on else size):   # (the Menagerie has no enemy team: the machines are the enemy)
				m.spawn_rat(1 - team, ClassDefs.ORDER[(pick + i) % 4], true)
		if String(settings.get("net", "")) == "host":
			if Net.player_name != "":
				player.display_name = Net.player_name
			var ns := NetServer.new()
			ns.name = "NetServer"
			ns.m = m
			net = ns
			add_child(ns)

	ctl = PlayerController.new()
	ctl.m = m
	ctl.rat = player
	ctl.save_loadout = not m.lobby and not bool(settings.get("tutorial", false))   # (the tutorial teaches the default kit)
	add_child(ctl)

	if m.menagerie.live():
		var mv := MenagerieView.new()   # the automatons, sentries, nests and night
		_mview = mv
		mv.m = m
		mv.env = e
		mv.sun = sun
		add_child(mv)

	var view := MatchView.new()
	_view = view
	view.m = m
	view.listener = player
	view.ctl = ctl
	add_child(view)

	if m.free_mode and not m.lobby:
		var marks := LayoutView.new()   # the level editor's spawn points
		marks.m = m
		add_child(marks)

	var toys := ContraptionView.new()
	toys.m = m
	toys.ctl = ctl
	add_child(toys)
	var weights := PaperweightView.new()   # the Paperweight Ceiling Traps
	weights.m = m
	add_child(weights)
	var ziplines := ZiplineView.new()      # the Clothespin Zip-Lines
	ziplines.name = "Ziplines"
	ziplines.m = m
	ziplines.ctl = ctl
	add_child(ziplines)

	var blur := DioramaBlur.new()   # (the optional tilt-shift: under the HUD, off unless the player asks, never on Potato)
	blur.name = "DioramaBlur"
	add_child(blur)
	hud = Hud.new()
	hud.m = m
	hud.rat = player
	hud.ctl = ctl
	add_child(hud)
	hud.recorder.settings = settings
	if net is NetClient:
		(net as NetClient).notice.connect(func(text: String) -> void: ctl.notice.emit(text))
	hud.exit_requested.connect(func() -> void: exit_requested.emit())
	hud.rematch_requested.connect(func(to_lobby: bool) -> void: rematch_requested.emit(to_lobby))
	hud.first_match_requested.connect(func() -> void: first_match_requested.emit())
	hud.start_requested.connect(func() -> void: start_requested.emit())
	hud.jump_requested.connect(func(to: Dictionary) -> void: jump_requested.emit(to))
	hud.play_requested.connect(func(s: Dictionary) -> void: play_requested.emit(s))
	if not m.replica:
		m.rulez_changed.connect(func(over: Dictionary) -> void: rulez_changed.emit(Rulez.clean(over)))   # (AdminTools.set_rulez: the lobby, or mid-match)
	m.won.connect(_celebrate)
	if bool(settings.get("tutorial", false)) and not online_client:
		var guide := TutorialGuide.new()
		guide.name = "Tutorial"
		guide.m = m
		guide.rat = player
		guide.ctl = ctl
		guide.hud = hud
		add_child(guide)
		guide.setup()
		m.fx.connect(guide.on_fx)
	_warm_shaders()
	Sfx.preload_sounds()
	_sheet_jobs = RatSprite.card_jobs(m.rats)
	if loading != null:
		# behind the loading screen: the match waits while every core meshes the world
		m.auto_step = false
		m.world.prebuilt.connect(_on_prebuilt, CONNECT_ONE_SHOT)
		# what the loading screen's diorama looks at first: the surface round
		# the middle of the map. The caves and the far corners build behind it.
		var centre := diorama_focus(m.world)
		loading.show_world(m.world, ctl.cam, centre)
		_load_t0 = Time.get_ticks_msec() - _built_at
		m.world.start_prebuild(centre, LoadingScreen.VIEW_RADIUS)
	else:
		m.world.rebuild_near(player.position, 56.0)   # the rest of this big map streams in over the next frames
		loaded = true
		hud.recorder.match_ready.call_deferred()


static func diorama_focus(world: VoxelWorld) -> Vector3:
	## The loading screen's landmark: the top of the middle of the map (an
	## average over the 9 x 9 columns round it, so one spire doesn't take it).
	var sum := 0.0
	for x in range(60, 69):
		for z in range(60, 69):
			sum += world.surface_y(x, z)
	return Vector3(64.0, clampf(sum / 81.0, 8.0, 58.0), 64.0)


func _on_prebuilt() -> void:
	_meshed_ms = Time.get_ticks_msec() - _built_at
	_make_sheets(1000000)   # (any left)
	m.auto_step = true
	loaded = true
	if _warm != null:
		await _drop_warm()
	else:
		_warm_frame = -1
	Log.info("match ready: %s, %d rats, map built in %d ms" % [String(settings.get("mode", "race")), m.rats.size(), Time.get_ticks_msec() - _built_at])
	var ps: Dictionary = m.world.pre_stats
	Log.info("loading: the diorama's view (%d surface chunks) was in place at +%d ms" % [int(ps.get("front", 0)), int(ps.get("front_ms", -1))])
	Log.info("loading: scene set up in %d ms; %d chunks meshed by the workers at +%d ms and placed by +%d ms (placing %d ms in all, slowest chunk %d ms, %d frames waited on the workers); rat sheets %d ms" % [
		_load_t0, int(ps.get("chunks", 0)), int(ps.get("meshed", -1)), int(ps.get("placed", -1)),
		int(ps.get("place_ms", 0)), int(ps.get("worst_chunk", 0)), int(ps.get("waits", 0)), _sheets_ms])
	Log.info("loading: done at %d ms; %d frames drawn, %d over 100 ms, worst %d ms%s" % [
		_meshed_ms, _load_frames, _load_slow, roundi(_load_worst * 1000.0),
		("; slow frames: " + ", ".join(_load_hitches)) if not _load_hitches.is_empty() else ""])
	if not _warm_costs.is_empty():
		Log.info(warm_summary(_warm_costs, _warm_ms))
	# A short buffer: the match is already running behind the cover, which
	# lifts once frames have been steady for a moment (the first frames of a
	# match draw everything for the first time). The player's own view draws
	# again from here, under the cover, so its first frames are in that
	# buffer too: they were the freeze as the cover lifted.
	if loading != null and is_instance_valid(loading):
		loading.wake_game_view()
	await _settle()
	if loading != null and is_instance_valid(loading):
		loading.finish()
	loading = null
	if start_bell_wanted(settings, m):
		Sfx.play("desk_bell", START_BELL_DB, START_BELL_PITCH, 0.0)   # (the cover lifts: ding, go!)
	if player != null and Net.role == Net.Role.SERVER and Net.transport == Net.Transport.STEAM:
		m.notice.emit(player.id, SteamLink.host_line())   # (a Steam host: how friends get in)
	if hud != null and is_instance_valid(hud):
		hud.recorder.match_ready()   # (records the match if Settings > Video > Record every match is on)
	if bool(settings.get("bench", false)):
		run_bench(bench_opts)


func _on_cover_gone() -> void:
	## The loading screen has left the player's view: they are in, so the bots may start.
	if is_instance_valid(m):
		m.bot_holds.erase("local")
	if is_instance_valid(net) and net is NetClient:
		(net as NetClient).loading = false


var bench_opts: Dictionary = {}   # (-- --bench: VisualBench.cmdline())

const START_BELL_DB := -6.0       # a real match starting: one desk-bell ding as the loading cover lifts
const START_BELL_PITCH := 1.12


static func start_bell_wanted(s: Dictionary, mt: Match) -> bool:
	## A real match is starting (not the lobby playground, Free Build, the
	## tutorial or a benchmark): ring the start bell.
	if mt == null or mt.lobby or mt.free_mode:
		return false
	return not bool(s.get("tutorial", false)) and not bool(s.get("bench", false))


func run_bench(opts: Dictionary) -> VisualBench:
	## The visual benchmark (VisualBench): this match, fixed views, each
	## visual switch off in turn. From the command line it quits when done.
	var b := VisualBench.new()
	b.session = self
	b.quick = bool(opts.get("quick", false))
	b.level_only = String(opts.get("level", ""))
	b.quit_after = bool(opts.get("quit", false))
	add_child(b)
	return b


func _settle() -> void:
	const MIN_S := 1.0
	const MAX_S := 4.0
	const STEADY := 20       # frames in a row...
	const SMOOTH_MS := 34    # ...each quicker than this
	var t0 := Time.get_ticks_msec()
	var last := t0
	var calm := 0
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		calm = calm + 1 if now - last < SMOOTH_MS else 0
		last = now
		if now - t0 > MAX_S * 1000.0 or (now - t0 > MIN_S * 1000.0 and calm >= STEADY):
			return


func _make_sheets(budget_ms: int) -> void:
	## The shared rat sheets every rat in the match is cut from (RatSprite.
	## card_sheet), a few each frame while the loading screen is up.
	var t0 := Time.get_ticks_msec()
	while not _sheet_jobs.is_empty() and Time.get_ticks_msec() - t0 < budget_ms:
		RatSprite.card_sheet(String(_sheet_jobs.pop_back()))
	_sheets_ms += Time.get_ticks_msec() - t0


var _tag_t := 0.0


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.session", pt)


func _process_body(delta: float) -> void:
	if loading != null and is_instance_valid(loading) and m != null:
		_load_frames += 1
		var now := Time.get_ticks_usec()
		var gap := (now - _load_last_us) / 1000000.0 if _load_last_us > 0 else delta
		_load_last_us = now   # (the real gap: Godot's delta is smoothed and hides long stalls)
		if gap > 0.1:
			_load_slow += 1
			if _load_hitches.size() < 12:
				_load_hitches.append("%d ms at %d%%" % [roundi(gap * 1000.0), roundi(m.world.prebuild_progress * 100.0)])
		_load_worst = maxf(_load_worst, gap)
		loading.progress = 0.3 + 0.7 * m.world.prebuild_progress
		loading.stage = "Syncing..." if net is NetClient else "Folding the Paper..."
		_make_sheets(12)
	if m != null and not m.over and not is_queued_for_deletion():   # (leaving: the title song keeps its own pace)
		Sfx.hurry(m.match_point())   # (the music keeps its pace through the results)
	_tag_t -= delta
	if _tag_t > 0.0 or player == null or ctl == null or ctl.cam == null:
		return
	_tag_t = 0.1
	var eye := ctl.cam.global_position
	var clean := hud != null and hud.hud_hidden
	for r in m.rats:
		var s := r.sprite as RatSprite
		if s != null:
			s.tag_shown = tag_visible(m.world, eye, player.team, r) and not clean   # (F1: clean shots, no names)
	for w in m.windup.walkers:
		var s := w.body.sprite as RatSprite
		if s != null:
			s.tag_shown = tag_visible(m.world, eye, player.team, w.body) and not clean


static func tag_visible(world: VoxelWorld, eye: Vector3, viewer_team: int, r: Rat) -> bool:
	## Whether a rat's name tag floats over them for this viewer: an enemy's
	## while you can see them, a teammate's only within TEAM_NAME_RANGE (so far
	## names don't litter the screen; pings still find them, see name_visible).
	var limit := Config.TEAM_NAME_RANGE if r.team == viewer_team else Config.ENEMY_NAME_RANGE
	if eye.distance_to(r.center()) > limit:
		return false
	return name_visible(world, eye, viewer_team, r)


static func name_visible(world: VoxelWorld, eye: Vector3, viewer_team: int, r: Rat) -> bool:
	## Teammates' names always show; an enemy's only while you can see them
	## (their head or their middle), so names never give away hidden rats.
	if r.team == viewer_team:
		return true
	return world.line_of_sight(eye, r.position + Vector3(0, Rat.HEIGHT * 0.9, 0)) or world.line_of_sight(eye, r.center())


func _attach_sprite(rat: Rat) -> void:
	var sprite := RatSprite.new()
	sprite.name = "Sprite"
	sprite.rat = rat
	rat.add_child(sprite)
	rat.sprite = sprite
	var key := WindKeyView.new()   # (the brass key in a bot's back; hidden for players)
	key.name = "BotKey"
	key.follow = rat
	sprite.add_child(key)


func _attach_windup(body: Rat) -> void:
	## A Wind-up Decoy wears an ordinary rat sprite, so it passes for one.
	## Its own team sees it for what it is.
	var sprite := RatSprite.new()
	sprite.name = "Sprite"
	sprite.rat = body
	body.sprite = sprite
	if player != null and body.team == player.team:
		sprite.tag_text = "Wind-up Decoy"
		body.add_child(WindKeyView.new())   # (its key, which only its own team sees)
	body.add_child(sprite)


func _celebrate(team: int) -> void:
	# the end of the match: a fanfare for the winners, a sad trombone for the rest
	var won := player == null or player.team == team
	Sfx.duck_music(2.6)
	Sfx.play("win_fanfare" if won else "lose_tune", 0.0, 1.0, 0.0)
	# lifetime totals (Achievements) and any hats they unlock
	if player != null and not _recorded and not m.lobby and not m.debug_on and not bool(settings.get("tutorial", false)):   # (a match with the debug menu never counts)
		_recorded = true
		var starter := Career.starter_offered()
		for id in Career.record(player, won):   # (shown on the results screen, not as hidden toasts)
			if id == "sticker:starter":
				m.unlocked.append("Starter Rat sticker for your ID card: every starter goal done!")
			elif id.begins_with("stock:"):
				m.unlocked.append("New Paper Stock: %s (Customize Rat)" % PaperStocks.NAMES[id.substr(6)])
			else:
				m.unlocked.append("New hat: %s (Customize Rat)" % Hats.NAMES[id])
		if starter and not Career.has_sticker() and not m.capture.on:
			m.starter_note = Career.starter_line()   # (progress, not an unlock: its own line on the Results screen)
	_keep_record()
	_keep_best_night()
	for r in m.rats:
		var s := r.sprite as RatSprite
		if s != null and r.team == team:
			s.celebrate = true


func _keep_record() -> void:
	## Your own best delivery of the match, if it beats your record. (In someone
	## else's game we only hear of the match's best, so it counts when that is
	## yours; it can come a moment after the end, so we look again on leaving.)
	if m == null or player == null or not is_instance_valid(player):
		return
	var d: Dictionary = m.best_delivery if m.replica else m.best_by_rat.get(player.id, {})
	if not m.over or m.lobby or m.free_mode or m.debug_on or bool(settings.get("tutorial", false)) or d.is_empty():
		return
	if String(d["who"]) == player.display_name and int(d["team"]) == player.team and Career.keep_best_run(d):
		m.record_note = "Your best delivery ever: it's pinned to the title screen." if bool(Config.get_value("title_record")) else "Your best delivery ever!"


func _keep_best_night() -> void:
	## The Menagerie: the most nights you've survived on this difficulty (only
	## the ones you were here for). Leaving counts too: an endless game has no
	## other happy end.
	if m == null or player == null or not is_instance_valid(player) or not m.menagerie.on or m.debug_on or m.night_note != "":
		return
	var diff := String(m.settings.get("mm_difficulty", "normal"))
	var nights := m.menagerie.nights_done - maxi(0, m.menagerie.joined_at)
	var fresh := Career.keep_best_night(diff, nights)
	if m.over and Career.best_night(diff) > 0:
		m.night_note = best_night_text(diff, fresh)


static func best_night_text(diff: String, fresh := false) -> String:
	## "New best on Normal: 4 nights!" ("" before the first).
	var n := Career.best_night(diff)
	if n <= 0:
		return ""
	return "%s on %s: %d night%s%s" % ["New best" if fresh else "Your best", diff.capitalize(), n, "" if n == 1 else "s", "!" if fresh else ""]


func _exit_tree() -> void:
	_keep_record()
	_keep_best_night()
	get_tree().paused = false
	_free_warm_left()
	_let_go()


## The mouse and the clock go back to the menu.
func _let_go() -> void:
	if current != self:
		return   # (the next round is up already: its mouse and speed are its own)
	current = null
	Engine.time_scale = 1.0   # (the admin panel's slow motion ends with the match)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _free_warm_left() -> void:
	for n in _warm_left:   # (left in the middle of the loading)
		if is_instance_valid(n) and n.get_parent() == null:
			n.free()
	_warm_left = []
