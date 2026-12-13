extends ArenaKit
## The Prop Gallery. Every carved prop of the map pack, labelled, in rows on a
## tiled floor beside each base: one row per pack arena, its ten props on
## obsidian plinths, a sign naming the arena at the head of the row. Walk
## round them, copy any with the Pantograph (Blocks), carve your own beside
## them. The rest of the half is lawn over the usual caves, so every mode
## plays here too (Arenas). MatchView labels it the way it labels the
## Showroom (exhibits() below, same entry format).
##   fixed: everything but the caves
##
## Room: one floor holds ROWS rows (an arena each); later batches of the pack
## add rows until the floor is full.

const ID := "prop_gallery"
const HX0 := 23                 # the hall's floor: x HX0..HX1, z HZ0..HZ1
const HX1 := 56
const HZ0 := 22
const HZ1 := 108
const X0 := 26                  # the first plinth of a row
const STEP := 3                 # along a row (props are at most 2 wide)
const Z0 := 25                  # the first row
const ROW := 8                  # between rows
const ROWS := 11
const LABEL_FAR := 14.0


static func exhibits() -> Array:
	## [{t: "prop" | "sign", id, at: Vector3i (team 0's half), name, h, dx, dz}]
	var out: Array = []
	var arenas := PackProps.arenas()
	for r in mini(arenas.size(), ROWS):
		var a := String(arenas[r])
		var z := Z0 + r * ROW
		out.append({"t": "sign", "id": a, "at": Vector3i(X0 - 2, F, z), "name": Arenas.name_of(a).to_upper(), "h": 2.6})
		var set := PackProps.set_of(a)
		for i in set.size():
			var id := String(set[i])
			var size := MicroProps.size_of(id, 0)
			out.append({"t": "prop", "id": id, "at": Vector3i(X0 + i * STEP, F, z), "name": MicroProps.title(id),
				"h": size.y + 1.4 + (0.6 if i % 2 == 1 else 0.0), "dx": size.x * 0.5, "dz": size.z * 0.5})
	return out


func build() -> void:
	ground(F - 1, Blocks.GRASS, Blocks.DIRT, Blocks.STONE, 12)
	worms(8, 8, F - 6, 1.5)
	scatter(Blocks.CHEESE, 8, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	base_pocket(Blocks.GRASS, 10, 22)
	# the hall's floor, held solid while the caves and secrets are sited
	box(HX0, F - 1, HZ0, HX1, F - 1, HZ1, paint(WHITE))
	box(HX0, F, HZ0, HX1, F + 3, HZ1, Blocks.BEDROCK)
	# two keepers' huts behind the hall (the dens every arena has)
	for hx: int in [30, 44]:
		box(hx - 1, F, 113, hx + 5, F + 3, 119, Blocks.WOOD)
		box(hx, F, 114, hx + 4, F + 2, 118, Blocks.AIR)
		box(hx + 2, F, 113, hx + 2, F + 1, 113, Blocks.AIR)
		den(hx, F, 114, hx + 4, F + 2, 118, "paper")


func underground() -> void:
	_caves()
	_cave_doors()
	_biomes()
	_riches()
	small_mushrooms(8, F - 2, F + 2)
	small_mushrooms(6, 3, cave_top())
	rat_secrets()
	box(HX0, F, HZ0, HX1, F + 3, HZ1, Blocks.AIR)
	for x in range(HX0, HX1 + 1):   # a gold line round the hall
		put(x, F - 1, HZ0, paint(GOLD))
		put(x, F - 1, HZ1, paint(GOLD))
	for z in range(HZ0, HZ1 + 1):
		put(HX0, F - 1, z, paint(GOLD))
		put(HX1, F - 1, z, paint(GOLD))
	for e: Dictionary in exhibits():
		var c: Vector3i = e["at"]
		if e["t"] == "sign":
			box(c.x, F, c.z, c.x, F + 1, c.z, Blocks.WOOD)        # a signpost
			continue
		var size := MicroProps.size_of(String(e["id"]), 0)
		box(c.x, F - 1, c.z, c.x + size.x - 1, F - 1, c.z + size.z - 1, Blocks.OBSIDIAN)
		MicroProps.stamp(w, String(e["id"]), c, 0)   # (not counted in `props`: on top of the usual dressing)
	_dress_caverns()
	lay_moon_pads()
