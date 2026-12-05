extends Node
## Where an arena's cheese and scrap are (ARENAS=a,b, SEED=n): above / below
## the floor, how many 16x16 sectors of a half hold some, how many show
## (touch open air), and how much of the underground is solid with no cave.

func _ready() -> void:
	var list: Array = OS.get_environment("ARENAS").split(",") if OS.get_environment("ARENAS") != "" else Arenas.ids()
	var map_seed := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242
	for id: String in list:
		var w := VoxelWorld.new()
		w.visual = false
		Arenas.generate(w, id, map_seed, MapGenerator.min_cheese(8))
		var line := "%-9s" % id
		for rid: int in [Blocks.CHEESE, Blocks.SCRAP, Blocks.OBSIDIAN]:
			var up := 0
			var down := 0
			var shows := 0
			var sectors := {}
			for y in VoxelWorld.SY:
				for z in VoxelWorld.SZ:
					for x in MapGenerator.HALF:
						if w.get_block(x, y, z) != rid:
							continue
						if y >= MapGenerator.GROUND - 1:
							up += 1
						else:
							down += 1
						sectors[Vector2i(x / 16, z / 16)] = true
						for d: Vector3i in Arenas.DIRS:
							if Blocks.SOLID[w.get_block(x + d.x, y + d.y, z + d.z)] == 0:
								shows += 1
								break
			line += "  %s up %d down %d shows %d sectors %d/32" % [Blocks.block_name(rid).substr(0, 6), up, down, shows, sectors.size()]
		# underground: open cells below the floor, by sector (deep y 3..F-8)
		var open_sectors := 0
		for sx in 4:
			for sz in 8:
				var open := 0
				for y in range(3, MapGenerator.GROUND - 8):
					for z in range(sz * 16, sz * 16 + 16):
						for x in range(sx * 16, sx * 16 + 16):
							if Blocks.SOLID[w.get_block(x, y, z)] == 0:
								open += 1
				if open > 60:
					open_sectors += 1
		print(line + "  caves in %d/32 sectors" % open_sectors)
		w.free()
	get_tree().quit()
