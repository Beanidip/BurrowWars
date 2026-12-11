extends Node
## Dev shot for the style pass (docs/STYLE_GUIDE.md): every gizmo, team
## block, terrain block, siege machine, Menagerie machine, sentry, pickup and
## rat lined up on a cleared lawn, then close-ups of each row and the tools in
## the first-person paws. Waits for the loading cover to lift first.
## Shots: overview, gizmos_a, gizmos_b, conveyor_paperweight, angle_springs, belt_tunnel, team_colony, terrain, siege, machines, rat, pickups, c_gizmo_NN, c_team_NN, fp_pumpgun, fp_wrench.
##   OUT=dir [GFX=high|lite|medium|low] [ONLY=name,name] xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/style_shot.tscn

var s: GameSession
var only: PackedStringArray = []
var _from := Vector3.ZERO
var _at := Vector3.ZERO
var _pinned: Rat = null   # (the team-mate bot, held still side-on: its wind-up key shows)
var _pin_at := Vector3.ZERO


func snap(n: String, out: String, frames := 20) -> void:
	if not only.is_empty() and not only.has(n):
		return
	for i in frames:
		_aim()
		await get_tree().process_frame
	_aim()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func paws(on: bool) -> void:
	for c in s.ctl.cam.get_children():
		if c is ViewModel:
			c.visible = on
			c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func look(from: Vector3, at: Vector3) -> void:
	_from = from
	_at = at
	_aim()


func _aim() -> void:
	## (every frame of a shot: nothing pulls the camera off its mark)
	var from := _from
	var at := _at
	s.player.position = from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true
	if _pinned != null:
		_pinned.position = _pin_at
		_pinned.vel = Vector3.ZERO
		_pinned.yaw = -PI / 2


func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://style_shots"
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("ONLY") != "":
		only = OS.get_environment("ONLY").split(",")
	var gfx := OS.get_environment("GFX")
	var was: Variant = Config.get_value("graphics")
	if gfx != "":
		Config.set_value("graphics", gfx)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "menagerie", "seed": 4242, "team": 0, "class": "builder", "team_size": 2,
		"mm_map": "island", "mm_day_len": 900.0})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	s.hud.hud_hidden = true
	s.m.team_bank[s.player.team]["scrap"] = 80   # (a FULL heap on our stashes)
	var m := s.m
	var w := m.world
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 12
	var z0 := int(home.z) - 6
	var gy := MapGenerator.GROUND
	for dx in range(-3, 30):
		for dz in range(-3, 22):
			for y in range(gy, gy + 8):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
	# row 0: movers and traps
	var gizmos := [Blocks.LADDER, Blocks.SPRING, Blocks.WALL_SPRING, Blocks.HIGHWAY, Blocks.TNT, Blocks.TRAP_BLUE,
		Blocks.STICKY_BLUE, Blocks.PIT_BLUE, Blocks.SQUEAK_BLUE, Blocks.DECOY_BLUE, Blocks.BUBBLE, Blocks.TELE_IN_BLUE, Blocks.TELE_OUT_BLUE]
	for i in gizmos.size():
		w.set_block(Vector3i(x0 + i * 2, gy, z0), gizmos[i])
	# a conveyor line with a turn
	for i in 4:
		w.set_block(Vector3i(x0 + i, gy, z0 + 2), Blocks.CONV_XP)
	w.set_block(Vector3i(x0 + 4, gy, z0 + 2), Blocks.CONV_ZP)
	w.set_block(Vector3i(x0 + 4, gy, z0 + 3), Blocks.CONV_ZP)
	# the four Angle Springs (each leans the way it throws) and a belt in a tunnel one block tall
	for i in 4:
		w.set_block(Vector3i(x0 + 12 + i * 2, gy, z0 + 3), [Blocks.ASPRING_XP, Blocks.ASPRING_XN, Blocks.ASPRING_ZP, Blocks.ASPRING_ZN][i])
	for i in 5:
		w.set_block(Vector3i(x0 + 20 + i, gy, z0 + 3), Blocks.CONV_XP)
		w.set_block(Vector3i(x0 + 20 + i, gy, z0 + 2), Blocks.STONE)
		if i > 0 and i < 4:
			w.set_block(Vector3i(x0 + 20 + i, gy + 1, z0 + 3), Blocks.STONE)
			w.set_block(Vector3i(x0 + 20 + i, gy + 1, z0 + 2), Blocks.STONE)
	# a hanging paperweight under a stone lintel
	w.set_block(Vector3i(x0 + 8, gy + 3, z0 + 2), Blocks.STONE)
	w.set_block(Vector3i(x0 + 8, gy + 2, z0 + 2), Blocks.PAPERWEIGHT_BLUE)
	# row 1: team blocks and the colony
	var team := [Blocks.TEAM_BLUE, Blocks.GATE_BLUE, Blocks.STASH_BLUE, Blocks.SETUP_WALL, Blocks.SPAWNER,
		Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER, Blocks.BASE_BLUE]
	for i in team.size():
		w.set_block(Vector3i(x0 + i * 2, gy, z0 + 6), team[i])
	# row 2: terrain
	var terrain := [Blocks.DIRT, Blocks.GRASS, Blocks.STONE, Blocks.SCRAP, Blocks.OBSIDIAN, Blocks.WOOD, Blocks.ICE,
		Blocks.CHEESE, Blocks.BRICK, Blocks.GLOW, Blocks.LEAVES, Blocks.SHROOM_CAP, Blocks.BEDROCK]
	for i in terrain.size():
		w.set_block(Vector3i(x0 + i * 2, gy, z0 + 10), terrain[i])
		w.set_block(Vector3i(x0 + i * 2, gy + 1, z0 + 10), terrain[i])
	# siege machines
	for i in 3:
		var id: int = [Blocks.CANNON, Blocks.CRANE, Blocks.DOZER][i]
		var c := Vector3i(x0 + 4 + i * 4, gy, z0 + 14)
		w.set_block(c, id)
		m.siege.register(c, id, s.player)
	# machines and pickups
	var mm := m.menagerie
	var kinds := ["hound", "pouncer", "cheese_fox", "clamper", "inkling", "staplejaw", "rhino", "clock_rat"]
	for i in kinds.size():
		var a := mm.spawn(kinds[i], Vector3i(x0 + 2 + i * 2, gy - 1, z0 + 18), true)
		if a == null:
			continue
		a.position = Vector3(x0 + 1.5 + i * 2.0, gy, z0 + 18.5)
		a.yaw = PI + 0.3 * (i - 2.5)
		a.stun = 999.0
	for i in 4:
		var p := m.spawn_pickup(["cheese", "scrap", "mats", "stash"][i], Vector3(x0 + 18 + i * 1.3, gy + 0.3, z0 + 18), Vector3.ZERO)
		if i == 2:
			p.mats = {"dirt": 3}
	# the rats: the player's team-mate bot stands by the gizmos
	for r: Rat in m.rats:
		if r != s.player:
			r.position = Vector3(x0 + 20.5, gy, z0 + 14.5)
			r.vel = Vector3.ZERO
			if r.is_bot and _pinned == null:
				_pinned = r
				_pin_at = r.position
	s.player.equipped = "bonk"
	paws(false)
	look(Vector3(x0 + 12.5, gy + 13.0, z0 + 24.0), Vector3(x0 + 12.5, gy, z0 + 8.0))
	await snap("overview", out, 40)
	look(Vector3(x0 + 5.5, gy + 3.0, z0 + 5.0), Vector3(x0 + 5.5, gy, z0 + 0.5))
	await snap("gizmos_a", out)
	look(Vector3(x0 + 17.5, gy + 3.0, z0 + 5.0), Vector3(x0 + 17.5, gy, z0 + 0.5))
	await snap("gizmos_b", out)
	look(Vector3(x0 + 3.5, gy + 3.5, z0 + 6.5), Vector3(x0 + 4.5, gy, z0 + 2.5))
	await snap("conveyor_paperweight", out)
	look(Vector3(x0 + 15.5, gy + 2.6, z0 + 7.0), Vector3(x0 + 15.5, gy + 0.3, z0 + 3.5))
	await snap("angle_springs", out)
	look(Vector3(x0 + 22.5, gy + 1.3, z0 + 6.6), Vector3(x0 + 22.5, gy + 0.4, z0 + 3.5))
	await snap("belt_tunnel", out)
	look(Vector3(x0 + 8.5, gy + 3.2, z0 + 10.5), Vector3(x0 + 8.5, gy, z0 + 6.0))
	await snap("team_colony", out)
	look(Vector3(x0 + 12.5, gy + 3.5, z0 + 15.0), Vector3(x0 + 12.5, gy + 0.5, z0 + 10.0))
	await snap("terrain", out)
	look(Vector3(x0 + 8.5, gy + 3.5, z0 + 19.5), Vector3(x0 + 8.5, gy + 0.5, z0 + 14.0))
	await snap("siege", out)
	look(Vector3(x0 + 8.5, gy + 2.6, z0 + 24.5), Vector3(x0 + 8.5, gy + 0.4, z0 + 18.5))
	await snap("machines", out)
	look(Vector3(x0 + 20.5, gy + 1.6, z0 + 18.0), Vector3(x0 + 20.5, gy + 0.6, z0 + 14.5))
	await snap("rat", out)
	look(Vector3(x0 + 19.9, gy + 1.5, z0 + 20.6), Vector3(x0 + 19.9, gy + 0.3, z0 + 18.0))
	await snap("pickups", out)
	for i in gizmos.size():
		look(Vector3(x0 + i * 2 + 0.5, gy + 1.5, z0 + 2.3), Vector3(x0 + i * 2 + 0.5, gy + 0.35, z0 + 0.5))
		await snap("c_gizmo_%02d" % i, out, 8)
	for i in team.size():
		look(Vector3(x0 + i * 2 + 0.5, gy + 1.8, z0 + 8.6), Vector3(x0 + i * 2 + 0.5, gy + 0.5, z0 + 6.5))
		await snap("c_team_%02d" % i, out, 70)   # (long enough for the stash heap rescan)
	paws(true)
	for tool: String in ["pumpgun", "wrench"]:
		s.player.equipped = tool
		look(Vector3(x0 + 12.5, gy + 0.3, z0 + 13.0), Vector3(x0 + 12.5, gy + 0.6, z0 + 9.5))
		await snap("fp_" + tool, out)
	if gfx != "":
		Config.set_value("graphics", was)
	get_tree().quit()
