extends Node
## Papercraft showcase (experimental branch): starts a real match and takes
## the same set of screenshots each time, so phases can be compared.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --path . res://tests/dev/paper_showcase.tscn      (OUT=dir for the PNGs)

var main: Node
var s: GameSession
var out := ""


func _ready() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = "user://showcase"
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func snap(n: String, frames := 10) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot %s  (%d fps)" % [n, Engine.get_frames_per_second()])
	if OS.get_environment("STOP") != "" and n.begins_with(OS.get_environment("STOP")):
		get_tree().quit()


func look(from: Vector3, at: Vector3, first := true) -> void:
	s.player.position = from
	s.player.vel = Vector3.ZERO
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = first


func find(id: int, near: Vector3, radius := 36) -> Vector3i:
	## The nearest block of a kind with open air above it.
	var w := s.m.world
	var best := Vector3i(-1, -1, -1)
	var bd := 1e9
	for x in range(maxi(0, int(near.x) - radius), mini(VoxelWorld.SX, int(near.x) + radius)):
		for z in range(maxi(0, int(near.z) - radius), mini(VoxelWorld.SZ, int(near.z) + radius)):
			for y in range(VoxelWorld.SY - 2, 0, -1):
				var b := w.get_block(x, y, z)
				if b == Blocks.AIR:
					continue
				if b == id:
					var d := Vector3(x, y, z).distance_to(near)
					if d < bd:
						bd = d
						best = Vector3i(x, y, z)
				break
	return best


func _run() -> void:
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": "race", "seed": int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242,
		"goal": 8, "team": 0, "class": OS.get_environment("CLS") if OS.get_environment("CLS") != "" else "digger", "team_size": 3})
	for i in 1800:
		s = main.session
		if s != null and s.loaded:
			break
		await get_tree().process_frame
	s = main.session
	print("loaded")
	s.m.bots.clear()   # (bots stand still, posing)
	var home := MapGenerator.spawn_point(0)
	var mid := Vector3(64, MapGenerator.GROUND, 64)
	var ground := func(x: float, z: float) -> Vector3:
		return Vector3(x, s.m.world.surface_y(int(x), int(z)), z)
	# 1 the base, third person, team-mates in shot
	for r in s.m.rats:
		if r != s.player and r.team == 0:
			r.position = home + Vector3(2.0 + 1.5 * float(r.id % 3), 0, 1.5)
	look(home + Vector3(-3, 0, -3), home + Vector3(4, 0.5, 2), false)
	await snap("01_base_third")
	# 2 out on the surface, first person, looking over the battlefield
	var p: Vector3 = ground.call(home.x + 14.0, home.z + 10.0)
	look(p + Vector3(0, 1.0, 0), mid + Vector3(0, 2, 0))
	await snap("02_surface_first")
	# 3 a pit dug into open ground: the cut shows the cardboard's corrugated inside
	var pit: Vector3 = ground.call(home.x + 13.0, home.z + 1.0)
	for dx in range(-2, 3):
		for dz in range(2, 6):
			for dy in range(-4, 0):
				s.m.world.set_block(Vector3i(int(pit.x) + dx, int(pit.y) + dy, int(pit.z) + dz), Blocks.AIR)
	look(pit + Vector3(0.5, -4.0, 2.6), pit + Vector3(0.5, -2.6, 6.0))
	await snap("03_cut_cliff", 30)
	# 4 cheese, scrap, obsidian, ice, chiselled stone set out in a row
	var row: Vector3 = ground.call(home.x + 6.0, home.z + 18.0) + Vector3(0, 6, 0)
	for sx in range(-2, 26):              # a raised stone stage to set them out on
		for sz in range(-2, 12):
			s.m.world.set_block(Vector3i(int(row.x) + sx, int(row.y) - 1, int(row.z) + sz), Blocks.STONE)
	var ids := [Blocks.CHEESE, Blocks.SCRAP, Blocks.OBSIDIAN, Blocks.ICE, Blocks.STONE, Blocks.BRICK, Blocks.TNT, Blocks.GLOW,
		Blocks.PAINT_0 + Blocks.PALETTE_SOLID, Blocks.GATE_BLUE, Blocks.LAVA, Blocks.SCRAP]
	for i in ids.size():
		s.m.world.set_block(Vector3i(int(row.x) + i * 2, int(row.y), int(row.z)), ids[i])
	var carved := Vector3i(int(row.x) + 8, int(row.y), int(row.z))
	for mx in 4:
		for my in range(3, 7):
			s.m.world.set_micro(carved, Vector3i(mx, my, 0), false)
	look(row + Vector3(15.5, 0.2, 4.5), row + Vector3(15.5, 0.3, 0))
	await snap("04_materials", 30)
	# 5 trees and mushrooms
	var leaf := find(Blocks.LEAVES, mid)
	if leaf.x >= 0:
		look(Vector3(leaf) + Vector3(6, -3, 6), Vector3(leaf) + Vector3(0, -2, 0), false)
		await snap("05_tree", 20)
	var cap := find(Blocks.SHROOM_CAP, mid)
	if cap.x >= 0:
		look(Vector3(cap) + Vector3(5, -3, 5), Vector3(cap) + Vector3(0, -2, 0), false)
		await snap("06_mushroom", 20)
	# 7 water and lava
	var water := find(Blocks.WATER, mid)
	if water.x >= 0:
		look(Vector3(water) + Vector3(4, 2, 4), Vector3(water), true)
		await snap("07_water", 20)
	var lava := find(Blocks.LAVA, mid, 50)
	if lava.x >= 0:
		look(Vector3(lava) + Vector3(3, 2, 3), Vector3(lava), true)
		await snap("08_lava", 20)
	# 9 underground: a tunnel
	var t: Vector3 = ground.call(mid.x + 8.0, mid.z + 8.0)
	for dz in range(0, 10):
		for dy in range(-5, -2):
			for dx in range(-1, 2):
				s.m.world.set_block(Vector3i(int(t.x) + dx, int(t.y) + dy, int(t.z) + dz), Blocks.AIR)
	look(t + Vector3(0.5, -5, 0.6), t + Vector3(0.5, -4.2, 9))
	await snap("09_tunnel", 30)
	# 10 rats up close, third person
	var a: Vector3 = ground.call(home.x + 10.0, home.z + 4.0)
	var k := 0
	for r in s.m.rats:
		if r != s.player:
			r.position = a + Vector3(k * 1.3, 0, 0)
			r.yaw = PI * 0.5 * (k % 2)
			k += 1
	look(a + Vector3(1.5, 0, 4.5), a + Vector3(1.5, 0.6, 0), false)
	await snap("10_rats", 20)
	# 11 mining: paper chips flying off a broken block, near the rats
	var dig := Vector3i(int(a.x) + 1, int(a.y), int(a.z) + 1)
	for i in 3:
		s.m.fx.emit("break", Vector3(dig) + Vector3(i - 1, 0, 0), Blocks.DIRT if i != 1 else Blocks.STONE)
	await snap("11_mining_chips", 1)
	# 12 the sky: the backdrop, hill flats and hanging clouds
	look(home + Vector3(0, 2, 0), home + Vector3(-30, 14, -30), true)
	await snap("12_sky", 10)
	get_tree().quit()
