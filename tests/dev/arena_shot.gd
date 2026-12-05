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
	print("arena_shot %s: %d shots" % [id, k])
	get_tree().quit()
