extends PackArena
## Garden: Gnome Cannons (map pack 4). A lawn rising in soil terraces toward
## a stepped compost pyramid in the middle (the Celestial Moon Cheese lands
## on its top), with a trench cut round the upper terrace. Each team has a
## hollow ceramic gnome on its flank: climb the ladder inside to the perch
## under his hat, where an angle spring fires you at the pyramid.
## Terracotta pots, a coiled hose and fence posts dress the beds.
##   fixed: the terraces, trench, pyramid, gnome tower
##   shuffled: which pots are planted, the cheese left out, props


func build() -> void:
	floor_and_riches(Blocks.GRASS)
	box(0, F, 0, 1, F + 3, SZ - 1, Blocks.WOOD)                 # the garden fence
	box(0, F, 0, HALF - 1, F + 3, 1, Blocks.WOOD)
	box(0, F, SZ - 2, HALF - 1, F + 3, SZ - 1, Blocks.WOOD)
	base_pocket(Blocks.GRASS, 12, 22)
	_terraces()
	_gnome(28.5, 96.5)
	for p: Vector2i in pick_n([Vector2i(24, 40), Vector2i(36, 24), Vector2i(20, 72), Vector2i(48, 112), Vector2i(30, 116)], 3):
		tube(p.x + 0.5, p.y + 0.5, 2.6, 1.6, F, F + 2, paint(ORANGE), Blocks.DIRT)
		put(p.x, F + 3, p.y, paint(pick([RED, YELLOW, PINK])))
	hcyl("z", 30, 60, F + 0.5, 12.5, 0.8, paint(LIME))          # the hose along the fence
	surface_cheese([Vector2i(22, 50), Vector2i(40, 34), Vector2i(34, 110), Vector2i(54, 30), Vector2i(18, 96)], 3)
	stock_room(Vector3i(26, F, 94), Vector3i(31, F, 99), 1, 1)
	hollows.append([Vector3i(25, F, 93), Vector3i(31, F + 11, 99), Vector3i(31, F, 96), Vector3i(32, F, 96), false])
	for p: Vector2i in pick_n([Vector2i(40, 100), Vector2i(22, 60), Vector2i(48, 24)], 2):   # pumpkins, hollow
		ball(p.x + 0.5, F + 2.5, p.y + 0.5, 3.6, paint(ORANGE))
		ball(p.x + 0.5, F + 2.5, p.y + 0.5, 2.6, Blocks.AIR)
		box(p.x - 3, F - 1, p.y - 3, p.x + 3, F - 1, p.y + 3, Blocks.GRASS)
		box(p.x + 2, F, p.y, p.x + 4, F + 1, p.y, Blocks.AIR)
		box(p.x, F + 6, p.y, p.x, F + 7, p.y, paint(GREEN))
		stock_room(Vector3i(p.x - 1, F, p.y - 1), Vector3i(p.x + 1, F, p.y + 1), 1, 2)
		hollows.append([Vector3i(p.x - 1, F, p.y - 1), Vector3i(p.x + 1, F + 2, p.y + 1), Vector3i(p.x + 3, F, p.y), Vector3i(p.x + 5, F, p.y), false])
	dress_set()
	burrow_dens("garden")


func _terraces() -> void:
	## Rings of soil one step up each, toward the middle; a trench round the
	## top terrace; the compost pyramid in steps on top.
	for t: Array in [[40.0, 1], [30.0, 2], [21.0, 3]]:
		cyl(63.5, 63.5, t[0], F, F + int(t[1]) - 1, Blocks.DIRT)
		cyl(63.5, 63.5, t[0], F + int(t[1]) - 1, F + int(t[1]) - 1, Blocks.GRASS)
	tube(63.5, 63.5, 26.0, 24.0, F + 1, F + 1, Blocks.AIR, -1)   # the trench (a step down and up)
	for i in 8:
		cyl(63.5, 63.5, 12.0 - i * 1.4, F + 3 + i, F + 3 + i, paint(BROWN) if i % 2 == 0 else Blocks.DIRT)
	poi(63, F + 11, 63)


func _gnome(cx: float, cz: float) -> void:
	## A hollow ceramic gnome: blue coat, a door at the bottom, a ladder up
	## inside to a deck under the hat, an angle spring there (his cannon).
	tube(cx, cz, 3.6, 2.6, F, F + 11, paint(BLUE))
	box(floori(cx) + 3, F, floori(cz) - 1, floori(cx) + 3, F + 1, floori(cz), Blocks.AIR)
	cyl(cx, cz, 3.6, F + 12, F + 12, Blocks.WOOD)
	ladder(floori(cx) - 2, floori(cz), F, F + 12)
	for d: Vector2i in [Vector2i(-3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
		box(floori(cx) + d.x, F + 13, floori(cz) + d.y, floori(cx) + d.x, F + 15, floori(cz) + d.y, paint(WHITE))   # his beard and posts
	for i in 5:
		cyl(cx, cz, 4.0 - i * 0.8, F + 16 + i, F + 16 + i, paint(RED))   # the hat
	put(floori(cx) + 2, F + 13, floori(cz), Blocks.ASPRING_XP)
	poi(cx, F + 13, cz)
