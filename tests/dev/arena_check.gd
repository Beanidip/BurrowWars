extends Node
## Headless arena check (godot --headless --path . res://tests/dev/arena_check.tscn):
## build time, resource fairness, and walking routes between the bases and
## to the Menagerie nests, for ARENAS=a,b (default all) and SEED.

func _ready() -> void:
	var list: Array = OS.get_environment("ARENAS").split(",") if OS.get_environment("ARENAS") != "" else Arenas.ids()
	var map_seed := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242
	for id: String in list:
		for mm in [false, true]:
			var w := VoxelWorld.new()
			w.visual = false
			var t0 := Time.get_ticks_msec()
			var built := Arenas.generate(w, id, map_seed, MapGenerator.min_cheese(8), mm)
			var gen_ms := Time.get_ticks_msec() - t0
			var counts := {}
			for rid: int in [Blocks.CHEESE, Blocks.SCRAP, Blocks.DIRT, Blocks.STONE, Blocks.LAVA, Blocks.WATER]:
				counts[Blocks.block_name(rid)] = [Arenas._count_half(w, rid), _count_other(w, rid)]
			t0 = Time.get_ticks_msec()
			var door0 := Vector3i(MapGenerator.approach_point(0).floor())
			var both := Arenas.routes_home(w, door0)
			var s1 := Arenas._settle(w, Vector3i(MapGenerator.approach_point(1).floor()))
			var reach1 := s1.y >= 0 and both[Arenas._idx(s1)] > 0      # there and back
			var back1 := reach1
			var bfs_ms := Time.get_ticks_msec() - t0
			var nests: Array = built["nests"]
			var nest_ok := 0
			for c: Vector3i in nests:
				if Arenas.walks_to(w, c, MapGenerator.approach_point(0), 3.0):
					nest_ok += 1
			print("%-9s mm=%s gen %4d ms  routes %4d ms  base0->base1 %s  base1->base0 %s  nests %d/%d  flipped %s  %s" % [
				id, mm, gen_ms, bfs_ms, reach1, back1, nest_ok, nests.size(), built["flipped"], counts if not mm else ""])
			w.free()
	get_tree().quit()


func _count_other(w: VoxelWorld, id: int) -> int:
	var n := 0
	var i := w.data.find(id)
	while i >= 0:
		if i % VoxelWorld.SX >= MapGenerator.HALF:
			n += 1
		i = w.data.find(id, i + 1)
	return n
