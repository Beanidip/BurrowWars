extends Node
## Headless secrets check (godot --headless --path . res://tests/dev/arena_secrets.tscn):
## for ARENAS=a,b (default all) and SEED, the rats' secrets each arena got,
## how many dirt patches lead somewhere within a few blocks' digging, and how
## many dens / secret spots a rat can walk to and back from its base.

func _ready() -> void:
	var list: Array = OS.get_environment("ARENAS").split(",") if OS.get_environment("ARENAS") != "" else Arenas.ids()
	var map_seed := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242
	for id: String in list:
		var w := VoxelWorld.new()
		w.visual = false
		var t0 := Time.get_ticks_msec()
		var built := Arenas.generate(w, id, map_seed, MapGenerator.min_cheese(8), false)
		var gen_ms := Time.get_ticks_msec() - t0
		var both := Arenas.routes_home(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var fwd := Arenas.reach(w, [Vector3i(MapGenerator.approach_point(0).floor())] as Array[Vector3i])
		var kinds := {}
		var bad: Array = []
		var walk_ok := 0
		for s: Array in built["secrets"]:
			var c: Vector3i = s[1]
			kinds[s[0]] = int(kinds.get(s[0], 0)) + 1
			var home := Arenas._settle(w, c)
			# (there and back on foot; a settlement may be reached only down its dirt-plugged chimney)
			var chimney := false
			for o: Array in built["secrets"]:
				chimney = chimney or (o[0] == "chimney" and Vector2(o[1].x - c.x, o[1].z - c.z).length() < 12.0)
			if c.x >= MapGenerator.HALF or (home.y >= 0 and both[Arenas._idx(home)] > 0) or (s[0] == "settlement" and (chimney or fwd[Arenas._idx(home)] > 0)):
				walk_ok += 1
			else:
				bad.append(["unwalkable", s[0], c])
			if s[0] in ["cache", "supplies", "hideout", "shortcut", "run", "chimney"]:
				var cost := Arenas.dig_to_hollow(w, c)
				if cost < 0 or cost > 7:
					bad.append([s[0], c, cost])
		print("%-9s gen %4d ms  secrets %s  walkable %d/%d  bad digs %s" % [id, gen_ms, kinds, walk_ok, built["secrets"].size(), bad])
		w.free()
	get_tree().quit()
