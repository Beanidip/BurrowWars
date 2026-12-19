extends ArenaKit
## Starter Island. A sandy island on the base-to-base diagonal with the sea in
## the other two corners. A crevice is cut through its middle, open to the sky,
## down to an abandoned mine; three craft-stick bridges cross it (a wide one in
## the middle and a narrower one to each side). Each team has a gated
## mini-base on its bank, and the island comes with working gizmo lines so a
## new player sees how cheese travels:
##   A  Mine Launcher: a belt on the crevice floor runs cheese onto a catapult
##      that throws it up into the mini-base;
##   B  Home Express: a belt from the mini-base to a second catapult, which
##      throws it to a belt that slides it onto the base;
##   C  Bridge Hop: a belt from the middle bridge to an angle spring that hops
##      it onto the Home Express;
##   D  Fan Lift: a fan in the crevice floats cheese up to a grabber on the rim.
## A ladder, a two-spring climb and the ramps take rats in and out of the mine.
##   fixed: the island, crevice, bridges, mine, mini-base and gizmo lines
##   shuffled: palms, rocks, the mine's cheese and scrap seams, cheese in the
##   crevice walls


const SEA := F - 2          # top water layer
const M := F - 8            # standing level of the crevice floor and the mine
const CX := 58              # the crevice: x CX..63 in this half, z CZ0..CZ1
const CZ0 := 32
const CZ1 := 95
const FX0 := 45             # the mini-base (a palisade)
const FX1 := 55
const FZ0 := 41
const FZ1 := 51
const STRATA := [BROWN, BROWN, GOLD, PEACH, BROWN, ORANGE, PEACH]
const SOFT := [Blocks.LEAVES, Blocks.SHROOM_CAP, Blocks.SHROOM_STEM]


func cave_top() -> int:
	return F - 13               # (the shared caves stay under the mine)


func underground() -> void:
	super.underground()
	for z: int in [58, 66]:     # (a cave shaft dug in the gallery may not take a den's doorstep)
		box_if(47, M - 1, z, 49, M - 1, z, Blocks.STONE, [Blocks.AIR])
	_lines()                    # (shafts, mushrooms and secrets may not break a line)


func build() -> void:
	ground(F - 7, paint(PEACH), Blocks.DIRT, Blocks.STONE, 10)
	box(0, F - 6, 0, HALF - 1, SEA, SZ - 1, Blocks.WATER)
	for z in SZ:
		for x in HALF:
			var e := _shore(x, z)
			if e >= 0.0:
				box(x, F - 6, z, x, F - 2, z, Blocks.DIRT)
				var green := e > 7.0 and sin(x * 0.35) + cos(z * 0.31) + sin((x + z) * 0.2) > 1.1
				put(x, F - 1, z, Blocks.GRASS if green else paint(PEACH))
			elif e > -3.0:
				box(x, F - 6, z, x, F - 4 if e > -1.5 else F - 5, z, paint(PEACH))   # the shallows
	scatter(Blocks.CHEESE, 6, 4, F - 14, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 10, [Blocks.STONE], 2)
	base_pocket(paint(PEACH), 10, 22)
	_crevice()
	_mine()
	_bridges()
	_fort()
	_climbs()
	_dress()
	_lines()


func _shore(x: int, z: int) -> float:
	## How far inside the island's edge this column is (negative: out at sea).
	## The same after a half turn about the middle, so the two halves meet.
	var p := Vector2(x + 0.5, z + 0.5)
	var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(14, 14), Vector2(114, 114)))
	var r := 35.0 + 2.0 * sin((x - 63.5) * 0.21) * sin((z - 63.5) * 0.17) + cos((x - z) * 0.3)
	return r - d


func _crevice() -> void:
	box(CX, M, CZ0, HALF - 1, F + 8, CZ1, Blocks.AIR)
	box(CX, M - 1, CZ0, HALF - 1, M - 1, CZ1, Blocks.STONE)
	# layered cardboard walls
	for y in range(M, F - 1):
		for z in range(CZ0, CZ1 + 1):
			put(CX - 1, y, z, paint(STRATA[(y + int(sin(z * 0.4) * 1.3) + 20) % STRATA.size()]))
		for x in range(CX - 1, HALF):
			put(x, y, CZ0 - 1, paint(STRATA[(y + 20) % STRATA.size()]))
			put(x, y, CZ1 + 1, paint(STRATA[(y + 20) % STRATA.size()]))
	# cheese showing in the wall, scrap heaps at its foot (they move every match)
	for z: int in pick_n([35, 38, 47, 55, 58, 66, 71, 79, 82, 90, 93], 6):
		put(CX - 1, M + rng.randi_range(1, 4), z, Blocks.CHEESE)
	for z: int in pick_n([34, 37, 46, 64, 71, 79, 89, 92], 4):
		put(CX, M, z, Blocks.SCRAP)
	poi(60.5, M, 56.5)


func _mine() -> void:
	# the gallery, with a cart track down the middle
	box(44, M, 46, 47, M + 3, 79, Blocks.AIR)
	box(44, M - 1, 46, 47, M - 1, 79, Blocks.STONE)
	for z in range(46, 80):
		for x in [45, 46]:
			put(x, M - 1, z, Blocks.WOOD if z % 2 == 0 else paint(DGREY))
	# two wide ramps down from the surface, each straight on through the
	# gallery to the crevice
	for z0: float in [34.5, 59.5]:
		walk_tunnel(Vector3(36.5, F, z0), Vector3(36.5, M, z0 + 16.0), 4, 2)
		walk_tunnel(Vector3(36.5, M, z0 + 16.0), Vector3(CX - 0.5, M, z0 + 16.0), 3, 1)
		lantern(34, M, int(z0) + 18)
		lantern(38, F, int(z0) - 1)
		lantern(34, F, int(z0) - 1)
	# pit props, lamps and a cart of salvage
	for z: int in [54, 62, 70]:
		for x in [44, 47]:
			box(x, M, z, x, M + 2, z, Blocks.WOOD)
		box(44, M + 3, z, 47, M + 3, z, Blocks.WOOD)
	lantern(47, M, 57)
	lantern(44, M, 67)
	lantern(47, M, 78)
	lantern(44, M, 47)
	box(45, M, 64, 46, M, 65, paint(DGREY))
	box(45, M + 1, 64, 46, M + 1, 64, Blocks.SCRAP)
	# seams in the gallery walls (which stretch has which is shuffled)
	var spots := pick_n([47, 52, 56, 59, 63, 67, 71, 77], 8)
	for i in spots.size():
		if i < 5:
			deposit(48, M, spots[i], 2, Blocks.CHEESE, [Blocks.DIRT])
		else:
			deposit(42, M, spots[i], 2, Blocks.SCRAP, [Blocks.DIRT])
	for z: int in pick_n([48, 53, 57, 61, 65, 69, 73, 78], 4):
		deposit(42, M, z, 2, Blocks.CHEESE if rng.randf() < 0.5 else Blocks.SCRAP, [Blocks.DIRT])
	# the old miners' dens, between the gallery and the crevice
	for z: int in [56, 64]:
		if side_den(Vector3i(50, M, z), Vector3i(54, M + 2, z + 4), Vector3(47.5, M, z + 2.5), "junk"):
			box(48, M, z + 2, 51, M + 2, z + 2, Blocks.AIR)     # (a doorway a rat walks through upright)
	poi(45.5, M, 62.5)


func _bridges() -> void:
	## Craft-stick bridges: the wide one in the middle, a narrow one to each side.
	box(CX, F - 1, 62, HALF - 1, F - 1, 65, Blocks.WOOD)
	for z: int in [40, 85]:
		box(CX, F - 1, z, HALF - 1, F - 1, z + 2, Blocks.WOOD)
	for z: int in [39, 43, 61, 66, 84, 88]:
		lantern(CX - 1, F, z)


func _fort() -> void:
	## The mini-base: a palisade with two team gates, open to the crevice where
	## the Mine Launcher throws cheese in.
	box(FX0, F - 1, FZ0, FX1, F - 1, FZ1, Blocks.WOOD)
	for y in [F, F + 1]:
		box(FX0, y, FZ0, FX1, y, FZ0, Blocks.WOOD)
		box(FX0, y, FZ1, FX1, y, FZ1, Blocks.WOOD)
		box(FX0, y, FZ0, FX0, y, FZ1, Blocks.WOOD)
	box(FX1, F, FZ0, FX1, F, FZ1, Blocks.WOOD)                   # a low wall on the crevice side
	for c: Vector2i in [Vector2i(FX0, FZ0), Vector2i(FX1, FZ0), Vector2i(FX0, FZ1), Vector2i(FX1, FZ1)]:
		box(c.x, F, c.y, c.x, F + 2, c.y, Blocks.TEAM_BLUE)
	box(FX0, F, 43, FX0, F + 1, 44, Blocks.GATE_BLUE)            # the gate toward home
	box(49, F, FZ1, 51, F + 1, FZ1, Blocks.GATE_BLUE)            # the gate toward the middle bridge
	box(FX1, F, 45, FX1, F, 47, Blocks.AIR)                      # the loading bay
	put(FX0, F, 46, Blocks.AIR)                                  # the belt's slot under the wall
	# a notch in the rim, so the catapult's throw clears it
	box(56, F - 1, 45, CX - 1, F - 1, 47, Blocks.AIR)
	box(56, F - 2, 45, CX - 1, F - 2, 47, paint(PEACH))
	# the team's colours on a pole
	box(47, F, 50, 47, F + 4, 50, Blocks.WOOD)
	box(48, F + 3, 50, 49, F + 4, 50, Blocks.TEAM_BLUE)
	lantern(53, F, 42)
	poi(50.5, F, 46.5)


func _climbs() -> void:
	## Ways up out of the crevice: a ladder by each bridge and a two-spring climb.
	for z: int in [44, 60, 83]:
		ladder(CX, z, M, F - 1)
	# (the half-way step is a solid crate stack: a rat running at it can't end up underneath)
	box(CX, M, 52, CX + 2, M + 3, 56, Blocks.WOOD)
	put(CX + 3, M - 1, 54, Blocks.SPRING)                        # spring 1, in the floor
	put(CX, M + 3, 54, Blocks.SPRING)                            # spring 2, in the step
	box(CX + 4, M - 1, 53, CX + 4, M - 1, 55, paint(YELLOW))     # a tape strip pointing at it


func _dress() -> void:
	## Palms, rocks and tape strips showing the way from home.
	var spots := [Vector2i(24, 30), Vector2i(30, 22), Vector2i(28, 58), Vector2i(20, 38), Vector2i(30, 68),
		Vector2i(52, 22), Vector2i(50, 32), Vector2i(53, 80), Vector2i(50, 88), Vector2i(48, 70), Vector2i(52, 57), Vector2i(24, 52)]
	for p: Vector2i in pick_n(spots, 7):
		tree(p.x, F, p.y, rng.randi_range(5, 7), 2.6)
	for p: Vector2i in pick_n([Vector2i(26, 40), Vector2i(18, 26), Vector2i(40, 26), Vector2i(31, 54), Vector2i(54, 72), Vector2i(50, 96), Vector2i(26, 16)], 4):
		ball(p.x + 0.5, F, p.y + 0.5, 1.7, Blocks.STONE, 0.8, [Blocks.AIR])
	for z in range(16, 44):                                      # from home ...
		if z % 3 != 0:
			put(20, F - 1, z, paint(YELLOW))
	for x in range(20, 43):                                      # ... to the mini-base's gate
		if x % 3 != 0 and at(x, F - 1, 44) != Blocks.AIR:
			put(x, F - 1, 44, paint(YELLOW))
	for z in range(36, 44):                                      # ... and off to the mine's ramp
		if z % 3 != 0:
			put(32, F - 1, z, paint(YELLOW))


func _gz(x: int, y: int, z: int, id: int) -> void:
	## A gizmo in this cell, on solid ground, with nothing soft over it.
	if Blocks.SOLID[at(x, y - 1, z)] != 1:
		put(x, y - 1, z, Blocks.STONE)
	put(x, y, z, id)
	box_if(x, y + 1, z, x, y + 3, z, Blocks.AIR, SOFT)


func _lines() -> void:
	## The pre-built gizmo lines (stamped again after the caves are dug).
	# nothing soft may grow in a flight path
	box_if(CX, M, 44, HALF - 1, F + 5, 60, Blocks.AIR, SOFT)
	box_if(46, F, 44, CX - 1, F + 5, 48, Blocks.AIR, SOFT)
	box_if(8, F, 13, 12, F + 12, 47, Blocks.AIR, SOFT)
	box_if(41, F, 47, CX - 1, F + 6, 69, Blocks.AIR, SOFT)
	# A  Mine Launcher: crevice floor -> catapult -> the mini-base
	for z in range(47, 59):
		_gz(HALF - 1, M, z, Blocks.CONV_ZN)
	put(HALF - 1, M - 1, 46, Blocks.CLIP_XN)
	put(HALF - 1, M, 45, Blocks.WOOD)
	for x in range(49, 55):
		_gz(x, F, 45, Blocks.CONV_ZP)
		_gz(x, F, 47, Blocks.CONV_ZN)
	# B  Home Express: mini-base -> belt -> catapult -> belt -> the base
	for x in range(11, 55):
		_gz(x, F, 46, Blocks.CONV_XN)
	put(10, F - 1, 46, Blocks.CLIP_ZN)
	put(9, F, 46, Blocks.WOOD)
	for z in range(14, 33):
		_gz(10, F, z, Blocks.CONV_ZN)
		if z >= 26:
			_gz(9, F, z, Blocks.CONV_XP)
			_gz(11, F, z, Blocks.CONV_XN)
	# C  Bridge Hop: the middle bridge -> belt -> angle spring -> the Home Express
	for x in range(44, CX):
		_gz(x, F, 63, Blocks.CONV_XN)
	put(43, F - 1, 63, Blocks.ASPRING_ZN)
	put(42, F, 63, Blocks.WOOD)
	for z in range(47, 54):
		_gz(43, F, z, Blocks.CONV_ZN)
		if z >= 49:
			_gz(42, F, z, Blocks.CONV_XP)
			_gz(44, F, z, Blocks.CONV_XN)
	# D  Fan Lift: a loading step -> fan -> a grabber on the rim -> the Bridge Hop
	box(CX + 2, M, 68, CX + 4, M, 68, Blocks.STONE)
	for x in range(CX + 2, CX + 5):
		_gz(x, M + 1, 68, Blocks.CONV_XN)
	_gz(CX + 1, M, 68, Blocks.FAN_UP)
	_gz(CX - 1, F, 68, Blocks.GRAB_XP)
	for z in range(64, 69):
		_gz(56, F, z, Blocks.CONV_ZN)
