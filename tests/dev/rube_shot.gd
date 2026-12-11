extends Node
## Dev shot for the transport gizmos (RubeSystem / RubeView): the Desk Fan
## (level, up, blocked), the Scissor Grabber and the Sticky Hand at rest and
## mid-move, and each one's placement preview in the first-person view.
## Shots: fans, fan_close, fan_up, grabber_rest, grabber_catch, grabber_fold,
## hand_rest, hand_slap, hand_reel, hand_rat, preview_fan, preview_fan_up,
## preview_grabber, preview_hand, paws.
##   OUT=dir [GFX=high|lite|medium|low] [ONLY=name,name] xvfb-run -a -s "-screen 0 1280x720x24" \
##     $G --rendering-driver opengl3 --path . res://tests/dev/rube_shot.tscn

var s: GameSession
var only: PackedStringArray = []
var _from := Vector3.ZERO
var _at := Vector3.ZERO


func snap(n: String, out: String, frames := 14) -> void:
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
	s.player.position = _from
	s.player.vel = Vector3.ZERO
	s.player.flying = true
	var d := _at - (_from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


func cheese(m: Match, at: Vector3) -> Match.Pickup:
	var p := m.spawn_pickup("cheese", at, Vector3.ZERO)
	p.lock_id = s.player.id
	p.lock_t = 9999.0
	return p


func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://rube_shots"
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
	main.start_match({"mode": "race", "seed": 4242, "team": 0, "class": "builder", "team_size": 1, "moon_cheese": false})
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
	m.auto_step = false   # (game time is stepped by hand: frames are slow under software rendering)
	for r in m.rats:
		if r != s.player:
			r.position = Vector3(4.5, 60, 4.5)
	var home := MapGenerator.spawn_point(0)
	var x0 := int(home.x) + 12
	var z0 := int(home.z) - 6
	var gy := MapGenerator.GROUND
	for dx in range(-3, 30):
		for dz in range(-3, 22):
			w.set_block(Vector3i(x0 + dx, gy - 1, z0 + dz), Blocks.GRASS)
			for y in range(gy, gy + 9):
				w.set_block(Vector3i(x0 + dx, y, z0 + dz), Blocks.AIR)
	var rube: RubeView = s._view.rube
	# -- the fans: one on a post blowing over a gap, one blowing up, one boxed in by a wall
	var fa := Vector3i(x0 + 2, gy + 2, z0 + 3)
	w.set_block(fa + Vector3i(0, -1, 0), Blocks.STONE)
	w.set_block(fa + Vector3i(0, -2, 0), Blocks.STONE)
	w.set_block(fa, Blocks.FAN_XP)
	var fu := Vector3i(x0 + 4, gy, z0 + 7)
	w.set_block(fu, Blocks.FAN_UP)
	var fb := Vector3i(x0 + 2, gy, z0 + 11)
	w.set_block(fb, Blocks.FAN_XP)
	for dy in 2:
		w.set_block(fb + Vector3i(4, dy, 0), Blocks.BRICK)
	m.step(0.3)
	cheese(m, Vector3(fa) + Vector3(2.4, 0.5, 0.5))
	cheese(m, Vector3(fa) + Vector3(5.2, 0.5, 0.5))
	cheese(m, Vector3(fu) + Vector3(0.5, 3.2, 0.5))
	paws(false)
	look(Vector3(x0 + 6.5, gy + 2.6, z0 - 3.5), Vector3(x0 + 5, gy + 1.2, z0 + 7))
	await snap("fans", out, 40)
	look(Vector3(fa) + Vector3(2.6, 0.2, -2.2), Vector3(fa) + Vector3(0.6, 0.45, 0.5))
	await snap("fan_close", out)
	look(Vector3(fu) + Vector3(2.4, 1.6, -2.4), Vector3(fu) + Vector3(0.5, 1.4, 0.5))
	await snap("fan_up", out)
	look(Vector3(fa) + Vector3(1.9, -0.3, -0.5), Vector3(fa) + Vector3(0.5, 0.5, 0.5))
	await snap("fan_macro", out)
	look(Vector3(fu) + Vector3(1.4, 0.4, -0.9), Vector3(fu) + Vector3(0.5, 0.45, 0.5))
	await snap("fan_up_macro", out)
	# -- the grabber: on a ledge over a spring
	var g := Vector3i(x0 + 14, gy + 3, z0 + 3)
	for dy in 3:
		w.set_block(Vector3i(g.x, gy + dy, g.z), Blocks.STONE)
	for dx in range(-4, 0):
		w.set_block(g + Vector3i(dx, -1, 0), Blocks.STONE)
	w.set_block(g, Blocks.GRAB_XP)
	w.set_block(Vector3i(g.x + 2, gy - 1, g.z), Blocks.SPRING)
	var from := Vector3(g) + Vector3(3.6, 1.2, -3.2)
	look(from, Vector3(g) + Vector3(0.9, 0.5, 0.5))
	await snap("grabber_rest", out)
	look(Vector3(g) + Vector3(1.8, 0.1, -1.1), Vector3(g) + Vector3(0.5, 0.45, 0.5))
	await snap("grabber_macro", out)
	look(from, Vector3(g) + Vector3(0.9, 0.5, 0.5))
	var target := Vector3(g) + Vector3(2.1, 0.7, 0.7)
	var gc := cheese(m, target)
	gc.rig = true
	rube.speed = 0.0
	rube._arms[g] = ["grab", Config.CLAW_OUT * 0.999, target, -1]
	await snap("grabber_catch", out)
	var arm: RubeSystem.Arm = m.rube.grabbers[g]
	arm.from = target
	gc.pos = m.rube.grab_path(arm, 0.55)
	rube._arms[g] = ["grab", Config.CLAW_OUT + Config.CLAW_IN * 0.55, target, -1]
	await snap("grabber_fold", out)
	m.pickups.erase(gc)
	rube._arms.clear()
	# -- the sticky hand: on a ledge of its own
	var h := Vector3i(x0 + 14, gy + 3, z0 + 10)
	for dy in 3:
		w.set_block(Vector3i(h.x, gy + dy, h.z), Blocks.STONE)
	for dx in range(-4, 0):
		w.set_block(h + Vector3i(dx, -1, 0), Blocks.STONE)
	w.set_block(h, Blocks.HAND_XP)
	from = Vector3(h) + Vector3(3.6, 1.2, -3.2)
	look(from, Vector3(h) + Vector3(0.9, 0.5, 0.5))
	await snap("hand_rest", out)
	look(Vector3(h) + Vector3(1.8, 0.1, -1.1), Vector3(h) + Vector3(0.5, 0.45, 0.5))
	await snap("hand_macro", out)
	look(from, Vector3(h) + Vector3(0.9, 0.5, 0.5))
	target = Vector3(h) + Vector3(2.2, 0.5, 0.6)
	var hc := cheese(m, target)
	hc.rig = true
	rube._arms[h] = ["slap", Config.HAND_WHIP * 0.999, target, -1]
	await snap("hand_slap", out)
	hc.pos = target.lerp(Vector3(h) + Vector3(0.5, 1.35, 0.5), 0.6)
	rube._arms[h] = ["slap", Config.HAND_WHIP + Config.HAND_REEL * 0.6, target, -1]
	await snap("hand_reel", out)
	m.pickups.erase(hc)
	var foe: Rat = null
	for r in m.rats:
		if r != s.player:
			foe = r
	if foe != null:
		foe.position = Vector3(h) + Vector3(2.0, 0.5, 0.5)
		foe.vel = Vector3.ZERO
		rube._arms[h] = ["slap", Config.HAND_WHIP * 1.3, foe.center(), foe.id]
		await snap("hand_rat", out)
		foe.position = Vector3(4.5, 60, 4.5)
	rube._arms.clear()
	rube.speed = 1.0
	# -- the previews, as the player sees them (HUD on)
	s.hud.hud_hidden = false
	paws(true)
	for g_id: String in ["fan", "grabber", "stickyhand"]:
		s.player.gadgets[g_id] = 3
	var px := x0 + 8
	var pz := z0 + 16
	for dy in 2:
		w.set_block(Vector3i(px, gy + dy, pz), Blocks.STONE)   # (a post to put things on)
	s.ctl.select("gadgets", "fan")
	look(Vector3(px + 0.5, gy, pz - 3.2), Vector3(px + 0.85, gy - 0.0, pz - 0.5))
	await snap("preview_fan", out, 24)
	look(Vector3(px + 0.5, gy, pz - 3.2), Vector3(px + 2.5, gy - 0.0, pz - 1.5))
	await snap("preview_fan_up", out, 24)
	s.ctl.select("gadgets", "grabber")
	look(Vector3(px - 3.0, gy + 2.2, pz + 0.5), Vector3(px + 0.85, gy + 2.0, pz + 0.5))
	await snap("preview_grabber", out, 24)
	s.ctl.select("gadgets", "stickyhand")
	look(Vector3(px - 3.0, gy + 2.2, pz + 0.5), Vector3(px + 0.85, gy + 2.0, pz + 0.5))
	await snap("preview_hand", out, 24)
	if gfx != "":
		Config.set_value("graphics", was)
	get_tree().quit()
