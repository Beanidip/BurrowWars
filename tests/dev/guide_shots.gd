extends Node
## Screenshots for docs/CONTROLS.md (OUT=dir): one Cheese Race, photographed
## in each state the guide explains - the HUD (keyboard and controller
## prompts), the Pack, the Workshop, the Grapple Gloves charging a throw, a
## cannon with a teammate in the barrel, a Paper Airplane glide, the pause menu,
## the Squeak Ping wheel and its pin, the Controller Layout, a Silly Ribbon on
## the results screen and the Paper Stocks page of Customize Rat.

var s: GameSession
var out := ""


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func open_ground(near: Vector3) -> Vector3:
	## A spot on the surface near `near` with open sky over it and room around.
	var w := s.m.world
	for r in range(0, 40, 2):
		for k in 8:
			var a := float(k) * TAU / 8.0
			var x := clampi(int(near.x + cos(a) * r), 4, VoxelWorld.SX - 5)
			var z := clampi(int(near.z + sin(a) * r), 4, VoxelWorld.SZ - 5)
			var y := w.surface_y(x, z)
			var ok := y > 2
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if absi(w.surface_y(x + dx, z + dz) - y) > 0:
						ok = false
			if ok and not MapGenerator.in_any_base(Vector3i(x, y + 1, z), 1.0):
				return Vector3(x + 0.5, float(y), z + 0.5)
	return near


func teammate() -> Rat:
	for r in s.m.rats:
		if r != s.player and r.team == s.player.team:
			return r
	return null


func park(r: Rat, at: Vector3) -> void:
	r.position = at
	r.vel = Vector3.ZERO
	r.wish = Vector3.ZERO


func _ready() -> void:
	PlayerController.loadouts_on = false
	out = OS.get_environment("OUT")
	Inputs.set_controller_prompts(false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.start_match({"mode": "race", "seed": 4242, "goal": 5, "team": 0, "class": "builder", "team_size": 2, "bot_rest": 999.0})
	for i in 1800:
		if main.session != null and main.session.loaded:
			break
		await get_tree().process_frame
	s = main.session
	var p := s.player
	var ctl := s.ctl
	ctl.first_person = false
	p.scrap = 46
	p.gear = "jetpack"
	ctl.pick_pocket(0)
	ctl.pitch = -0.45
	await frames(90)
	# two messages on the sticky note, top right
	s.hud._push_toast("Red scored! (1/5)", UiKit.team_ink(1))
	s.hud._push_toast("Meteor inbound!", UiKit.INK)
	await frames(3)
	await snap("01_hud")
	# the same HUD with controller prompts
	Inputs.set_controller_prompts(true)
	await frames(20)
	await snap("02_hud_controller")
	Inputs.set_controller_prompts(false)
	await frames(10)
	# the Pack and the Workshop (at base)
	s.hud.open_dialog("inventory")
	await frames(20)
	await snap("03_pack")
	s.hud.open_dialog("workshop")
	await frames(20)
	await snap("04_workshop")
	s.hud.close_dialog()
	await frames(10)
	# out in the open for the rest
	var spot := open_ground(p.position)
	park(p, spot)
	ctl.yaw = 0.0
	ctl.pitch = -0.25
	var mate := teammate()
	mate.is_bot = false   # (stand still for the camera)
	# Grapple Gloves: in hand, a teammate overhead, a throw charging (the arc)
	p.gear = "gloves"
	p.gear_cd = 0.0
	ctl.use_gear()
	park(mate, spot + Vector3(0, 0, -1.0))
	await frames(10)
	s.m.grapple.try_grab(p)
	Input.action_press("place")
	p.grab_charge = 0.5
	await frames(12)
	await snap("05_gloves_throw")
	Input.action_release("place")
	p.grab_charge = -1.0
	s.m.release_grip(p)
	ctl.use_gear()   # (put them away)
	await frames(20)
	# the Squeak Ping wheel (held), then the pin it leaves
	park(p, spot)
	park(mate, spot + Vector3(-3.0, 0, 2.0))   # (out of the way)
	ctl.yaw = 0.0
	ctl.pitch = -0.32
	ctl.cam_dist = 4.0
	await frames(20)
	ctl.comms.press("comms_ping")
	Input.action_press("comms_ping")
	for i in int((Config.INPUT_WHEEL_HOLD_S + 0.15) * 60.0):
		await get_tree().process_frame
	ctl.comms.mouse(Vector2(0.87, -0.5) * CommsInput.WHEEL_PX)   # (Raiding)
	await frames(6)
	await snap("10_ping_wheel")
	Input.action_release("comms_ping")
	ctl.comms.release("comms_ping")
	await frames(30)
	await snap("11_ping_pin")
	s.m.pings.clear(p.id)
	# a cannon, the player at its controls, the teammate in the barrel
	var cell := Vector3i(spot.floor()) + Vector3i(0, 0, -2)
	s.m.world.set_block(cell, Blocks.CANNON)
	var mc := s.m.siege.register(cell, Blocks.CANNON, p)
	mc.yaw = 0.0
	park(p, Vector3(cell) + Vector3(0.5, 0.0, 1.6))
	park(mate, Vector3(cell) + Vector3(1.6, 0.0, 0.5))
	await frames(10)
	s.m.siege.try_operate(p, cell)
	ctl.yaw = 0.0
	ctl.pitch = 0.45
	s.m.siege.try_climb_in(mate, cell)
	await frames(30)
	await snap("06_cannon_barrel")
	s.m.siege.release(p)
	s.m.siege.climb_out(mate)
	await frames(10)
	# a Paper Airplane glide off a height
	p.gear = "glider"
	p.glider_open = true
	park(p, spot + Vector3(0, 14, 6))
	p.on_floor = false
	ctl.yaw = 0.0
	ctl.pitch = -0.2
	ctl.cam_dist = 4.0
	await frames(40)
	await snap("07_glider")
	p.glider_open = false
	await frames(60)
	# the pause menu
	s.hud.open_dialog("pause")
	await frames(20)
	await snap("08_pause")
	# Esc > Controls > Controller Layout
	s.hud.show_pause_page("controls")
	await frames(5)
	var sps := s.hud.find_children("*", "SettingsPanel", true, false)
	if not sps.is_empty():
		var sp: SettingsPanel = sps[0]
		sp.toggle_layout()
		await frames(5)
		var sc := sp.layout_view.get_parent()
		while sc != null and not sc is ScrollContainer:
			sc = sc.get_parent()
		if sc != null:
			(sc as ScrollContainer).ensure_control_visible(sp.layout_view)
		await frames(10)
		await snap("09_controller_layout")
	s.hud.close_dialog()
	get_tree().paused = false
	await frames(10)
	# a win, with a Silly Ribbon on the results card
	s.m.count(p, "squished", 3)
	var trail := PackedVector2Array()   # (a made-up Express run home, for the Best Delivery card)
	for k in 14:
		trail.append(Vector2(92.0 - k * 5.5, 70.0 - k * 3.6 + sin(k * 0.9) * 6.0))
	s.m.best_delivery = {"team": p.team, "scrap": 18, "gizmos": 4, "dist": 48, "who": p.display_name, "kind": "cheese", "path": trail}
	s.m.scores[p.team] = s.m.goal
	s.m._check_win(p.team)
	await frames(60)
	await snap("12_results_ribbon")
	# Customize Rat > PAPER STOCKS, back at the main menu
	s.hud.close_dialog()
	get_tree().paused = false
	main.call("show_menu")
	await frames(20)
	var menu: MainMenu = main.get("menu")
	menu._show_customize()
	await frames(5)
	menu._custom_tab("stocks")
	menu._preview_as["stock"] = "blueprint"
	await frames(20)
	await snap("13_paper_stocks")
	get_tree().quit()
