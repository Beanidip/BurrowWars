extends Node
## Screenshots of an arena (ARENA=id, OUT=dir, MODE=free|race|menagerie):
## an overview of the whole map, the base corner, and the arena's own views
## (VIEWS below), taken in a real match with the player's camera.

const VIEWS := {
	"house": [[Vector3(12, 40, 70), Vector3(30, 36, 48)], [Vector3(40, 50, 70), Vector3(26, 46, 95)], [Vector3(57, 36, 40), Vector3(57, 33, 80)]],
	"garden": [[Vector3(40, 50, 20), Vector3(30, 40, 64)], [Vector3(50, 45, 90), Vector3(64, 40, 63)]],
	"sewer": [[Vector3(38.5, 37, 16), Vector3(38.5, 34, 60)], [Vector3(48, 38, 63.5), Vector3(66, 24, 63.5)]],
	"ocean": [[Vector3(16, 52, 30), Vector3(64, 40, 64)], [Vector3(20, 36, 56), Vector3(40, 30, 80)]],
	"dumpster": [[Vector3(20, 46, 60), Vector3(50, 34, 64)], [Vector3(38, 42, 48), Vector3(58, 36, 63)]],
	"kitchen": [[Vector3(40, 54, 62), Vector3(8, 46, 78)], [Vector3(40, 52, 40), Vector3(63, 47, 63)], [Vector3(36, 46, 108), Vector3(10, 44, 119)]],
	"basement": [[Vector3(40, 52, 40), Vector3(63, 46, 63)], [Vector3(34, 46, 64), Vector3(8, 42, 63)], [Vector3(44, 40, 52), Vector3(50, 36, 30)]],
	"cabin": [[Vector3(18, 56, 40), Vector3(60, 44, 63)], [Vector3(50, 42, 72), Vector3(62, 40, 56)]],
	"mushroom": [[Vector3(8, 52, 20), Vector3(40, 46, 64)], [Vector3(26, 40, 86), Vector3(40, 50, 104)]],
	"pinball": [[Vector3(22, 56, 63), Vector3(55, 45, 63)], [Vector3(32, 46, 30), Vector3(10, 44, 46)]],
	"rat_metropolis": [[Vector3(28, 62, 40), Vector3(60, 34, 64)], [Vector3(29, 36, 30), Vector3(29, 34, 70)], [Vector3(46, 48, 48), Vector3(30, 52, 80)]],
	"starter_island": [[Vector3(14, 66, 44), Vector3(58, 30, 62)], [Vector3(60.5, 42, 26), Vector3(61, 25, 62)], [Vector3(38, 41, 58), Vector3(52, 33, 46)], [Vector3(45.5, 26.5, 47), Vector3(45.5, 25, 70)], [Vector3(22, 37, 24), Vector3(10, 32, 40)]],
	"cheese_moon": [[Vector3(30, 58, 40), Vector3(63, 28, 64)], [Vector3(20, 40, 60), Vector3(10, 34, 90)], [Vector3(46, 40, 20), Vector3(28, 32, 50)]],
	"the_bedroom": [[Vector3(44, 56, 90), Vector3(14, 46, 56)], [Vector3(40, 52, 40), Vector3(37, 40, 10)], [Vector3(36, 48, 72), Vector3(58, 44, 60)]],
	"the_office_desk": [[Vector3(56, 54, 24), Vector3(32, 38, 50)], [Vector3(40, 46, 86), Vector3(28, 36, 100)], [Vector3(22, 48, 70), Vector3(40, 34, 72)]],
	"blade_rat_city": [[Vector3(52, 60, 48), Vector3(63, 32, 63)], [Vector3(25.5, 35, 28), Vector3(25.5, 38, 80)], [Vector3(61, 34, 68), Vector3(57, 46, 56)],
		[Vector3(33, 35, 24), Vector3(42, 33, 28)], [Vector3(25.5, 25, 52), Vector3(25.5, 25, 90)]],
}

var main: Node
var s: GameSession


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func look(from: Vector3, at: Vector3) -> void:
	s.player.flying = true
	s.player.position = from
	s.player.vel = Vector3.ZERO
	var d := at - (from + Vector3(0, 0.72, 0))
	s.ctl.yaw = atan2(-d.x, -d.z)
	s.ctl.pitch = asin(clampf(d.normalized().y, -1.0, 1.0))
	s.ctl.first_person = true


func snap(path: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _run() -> void:
	var id := OS.get_environment("ARENA")
	var out := OS.get_environment("OUT")
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "free"
	for i in 5:
		await get_tree().process_frame
	main.start_match({"mode": mode, "seed": int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242,
		"goal": 8, "team": 0, "class": "builder", "team_size": 1, "arena": id})
	while main.session == null or not main.session.loaded:
		await get_tree().process_frame
	for i in 600:
		await get_tree().process_frame
		if main.get_children().all(func(c: Node) -> bool: return not (c is LoadingScreen)):
			break
	s = main.session
	s.hud.visible = false
	look(Vector3(-6, 80, -6), Vector3(64, 30, 64))
	await snap("%s/arena_%s_0_overview.png" % [out, id])
	look(Vector3(30, 40, 30), Vector3(10, 32, 10))
	await snap("%s/arena_%s_1_base.png" % [out, id])
	var k := 2
	for v: Array in VIEWS.get(id, []):
		look(v[0], v[1])
		await snap("%s/arena_%s_%d.png" % [out, id, k])
		k += 1
	# extra views (SHOTS="fx,fy,fz,tx,ty,tz;..."), then a cave shaft from above and from its foot
	for v: String in OS.get_environment("SHOTS").split(";", false):
		var n := v.split_floats(",")
		look(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		await snap("%s/arena_%s_%d.png" % [out, id, k])
		k += 1
	var f := MapGenerator.GROUND
	for x in MapGenerator.HALF:
		for z in VoxelWorld.SZ:
			var top := f - 12
			if s.m.world.get_block(x, top, z) != Blocks.LADDER:
				continue
			while s.m.world.get_block(x, top + 1, z) == Blocks.LADDER:
				top += 1
			if s.m.world.get_block(x + 2, top + 1, z - 1) == Blocks.OBSIDIAN:
				look(Vector3(x - 3.5, top + 3.5, z + 1), Vector3(x + 1, top - 2, z + 1))
				await snap("%s/arena_%s_%d_shaft.png" % [out, id, k])
				k += 1
				f = top + 1
				var y := f - 1
				while s.m.world.get_block(x, y - 1, z) == Blocks.LADDER:
					y -= 1
				var best := Vector3i(1, 0, 0)
				var most := -1
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					var open := 0
					for t in range(1, 10):
						if s.m.world.get_block(x + d.x * t, y + 1, z + d.z * t) == Blocks.AIR:
							open += 1
					if open > most:
						most = open
						best = d
				look(Vector3(x + 0.5, y + 0.6, z + 0.5), Vector3(x + 0.5 + best.x * 10, y, z + 0.5 + best.z * 10))
				await snap("%s/arena_%s_%d_cave.png" % [out, id, k])
				k += 1
				print("arena_shot %s: %d shots" % [id, k])
				get_tree().quit()
				return
	print("arena_shot %s: %d shots" % [id, k])
	get_tree().quit()
