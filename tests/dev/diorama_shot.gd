extends Node
## Dev frame strips for the living-diorama pass (docs/STYLE_GUIDE.md 4a, 4b):
## a spring dropping in, a Builder 3x3 patch, the blizzard's strips, a TNT
## puff and a printer trip, each as a row of frames.
##   OUT=dir [GFX=high|low] xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/diorama_shot.tscn
## Writes OUT/<row>_<n>.png; tools stitch them into strips.

var s: GameSession
var out := ""


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func look(from: Vector3, at: Vector3) -> void:
	s.player.position = from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


func settle(frames := 8) -> void:
	for i in frames:
		await get_tree().process_frame


func drop_row(row: String, place: Callable) -> void:
	## Frames of a drop at fixed times (the drop view is stepped by hand: software
	## rendering is too slow for real time).
	var drops: DropInView = s._view.drops
	drops.process_mode = Node.PROCESS_MODE_DISABLED
	place.call()
	var times := [0.0, 0.04, 0.085, 0.1, 0.15, 0.3]
	var at := 0.0
	for i in times.size():
		drops._process(float(times[i]) - at)
		at = float(times[i])
		await shot("%s_%d" % [row, i])
	drops.process_mode = Node.PROCESS_MODE_INHERIT
	await settle(20)


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://diorama_shots"
	DirAccess.make_dir_recursive_absolute(out)
	var gfx := OS.get_environment("GFX")
	if gfx != "":
		Config.set_value("graphics", gfx)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await settle(5)
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false,
		"mutators": ["blizzard"]})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	s.hud.hud_hidden = true
	var m := s.m
	var w := m.world
	m.auto_step = false
	for r in m.rats:
		if r != s.player:
			r.position = Vector3(4.5, 60, 4.5)
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 12
	var z0 := int(home.z) - 6
	var gy := MapGenerator.GROUND
	for dx in range(-3, 14):
		for dz in range(-3, 14):
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
			for y in range(gy, gy + 9):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
	await settle(30)
	# -- a spring drops in
	var sp := Vector3i(x0 + 3, gy, z0 + 3)
	look(Vector3(sp) + Vector3(0.5, 1.2, 3.2), Vector3(sp) + Vector3(0.5, 0.3, 0.5))
	await settle(10)
	await drop_row("spring", func() -> void:
		w.set_block(sp, Blocks.SPRING)
		m.fx.emit("place", Vector3(sp), Blocks.SPRING))
	# -- a Builder patch (3x3 of stone, one drop)
	var pc := Vector3i(x0 + 8, gy - 1, z0 + 3)
	look(Vector3(pc) + Vector3(0.5, 2.6, 4.0), Vector3(pc) + Vector3(0.5, 1.0, 0.5))
	await settle(10)
	await drop_row("patch", func() -> void:
		w._recent.clear()
		m._ab_patch(s.player, {"cell": pc, "normal": Vector3i(0, 1, 0)}))
	# -- the blizzard's strips (stepped at 12 fps)
	look(Vector3(x0 + 5, gy + 3, z0 + 12), Vector3(x0 + 5, gy + 4, z0))
	s._view.office.on_fx("blizzard_warn", Vector3(x0, gy, z0))
	await settle(40)
	for i in 4:
		await shot("blizzard_%d" % i)
		await get_tree().process_frame
	# -- a TNT puff
	var tnt := Vector3i(x0 + 4, gy, z0 + 8)
	w.set_block(tnt, Blocks.TNT)
	look(Vector3(tnt) + Vector3(0.5, 2.0, 6.0), Vector3(tnt) + Vector3(0.5, 0.8, 0.5))
	await settle(10)
	m._explode(tnt)
	for i in 5:
		await settle(2)
		await shot("tnt_%d" % i)
	# -- a printer trip: the rat folds into the entrance (stop-motion steps)
	var pr := Vector3i(x0 + 9, gy, z0 + 9)
	w.set_block(pr, Blocks.TELE_IN_BLUE)
	var bot: Rat = null
	for r in m.rats:
		if r != s.player:
			bot = r
	bot.position = Vector3(pr) + Vector3(0.5, 0.3, 0.5)
	look(Vector3(pr) + Vector3(2.2, 1.2, 2.2), Vector3(pr) + Vector3(0.5, 0.5, 0.5))
	await settle(12)
	var sprite := bot.get_node_or_null("Sprite") as RatSprite
	sprite.set_process(false)
	s._view.teleporters.fold(pr, sprite)
	var step := Config.TELE_FOLD / 5.0
	for i in 6:
		await shot("printer_%d" % i)
		sprite._process(step)
	get_tree().quit()
