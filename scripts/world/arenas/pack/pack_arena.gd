class_name PackArena
extends ArenaKit
## What the map pack's arenas share on top of ArenaKit: the usual floor and
## buried riches in one call, and dressing the half with the arena's own
## carved props (PackProps.set_of: ten per arena, eight of them stamped each
## match, picked and placed by the match seed). Everything else - caves,
## secrets, Moon Cheese pads, bases, the 180-degree copy - is the same
## pipeline as every other arena (Arenas.generate).

const SET_STAMPED := 8          # of the arena's ten props, this many go in each half
const PROP_CLEAR_CENTRE := 9.0  # props keep this far from the middle (the Celestial Moon Cheese lands there)
const PROP_CLEAR_BASE := 20.0   # ...and from the base


func floor_and_riches(top_id: int, fill_id := Blocks.DIRT, deep_id := Blocks.STONE) -> void:
	## The half's ground (top layer top_id at F - 1), wandering tunnels and
	## buried cheese and scrap, as the other arenas lay them.
	ground(F - 1, top_id, fill_id, deep_id, 14)
	worms(6, 6, F - 6, 1.4)
	scatter(Blocks.CHEESE, 6, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 4, 3, 12, [Blocks.STONE], 2)


func surface_cheese(spots: Array, count: int) -> void:
	## A few cheeses left out where everyone can see them (shuffled spots).
	for p: Vector2i in pick_n(spots, count):
		var y := top_at(p.x, p.y) + 1
		if y > 1 and y < SY - 2 and at(p.x, y, p.y) == Blocks.AIR:
			put(p.x, y, p.y, Blocks.CHEESE)
			poi(p.x, y, p.y)


func dress_set(want := SET_STAMPED) -> int:
	## Stamp `want` of the arena's own props on open floor round the half:
	## never in the base corner, the middle or on a ledge too narrow to walk
	## round them. Returns how many went down.
	var ids: Array = pick_n(PackProps.set_of(arena_id), 10)
	var placed := 0
	for id: String in ids:
		if placed >= want:
			break
		for k in 90:
			var x := rng.randi_range(3, HALF - 3)
			var z := rng.randi_range(3, SZ - 4)
			if not _far_from_base(x, z, PROP_CLEAR_BASE) or Vector2(x + 0.5 - 63.5, z + 0.5 - 63.5).length() < PROP_CLEAR_CENTRE:
				continue
			var y := top_at(x, z) + 1
			if y < F - 2 or y > SY - 14:
				continue
			var rot := rng.randi_range(0, 3)
			var o := Vector3i(x, y, z)
			if _room_round(id, o, rot) and dress(id, o, rot, PROPS_PER_HALF - want):
				placed += 1
				break
	return placed


func burrow_dens(theme: String, count := 2) -> int:
	## Rat dens dug into the ground under open floor, each with a sloping
	## passage up to a doorway in the floor (call after dress_set: a den
	## stamps a carved piece only while the half has few). Returns how many.
	var made := 0
	for k in 120:
		if made >= count:
			break
		var x := rng.randi_range(24, HALF - 14)
		var z := rng.randi_range(10, SZ - 20)
		if not _far_from_base(x, z, 26.0) or Vector2(x + 3.0 - 63.5, z + 2.5 - 63.5).length() < 14.0:
			continue
		var door := Vector3(x + 3, F, z - 7)
		var open := true
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				open = open and at(int(door.x) + dx, F, int(door.z) + dz) == Blocks.AIR and top_at(int(door.x) + dx, int(door.z) + dz) == F - 1
		if not open:
			continue
		var clear := true
		for zz in range(z - 2, z + 7):
			for xx in range(x - 2, x + 8):
				clear = clear and at(xx, F - 1, zz) != Blocks.AIR and at(xx, F, zz) == Blocks.AIR
		if clear and side_den(Vector3i(x, F - 6, z), Vector3i(x + 5, F - 4, z + 4), door, theme):
			made += 1
	return made


func _room_round(id: String, o: Vector3i, rot: int) -> bool:
	## A walkable ring of open floor all round the prop (so it never plugs a
	## corridor, a ladder or a stair) at the height it stands.
	var s := MicroProps.size_of(id, rot)
	for z in range(o.z - 1, o.z + s.z + 1):
		for x in range(o.x - 1, o.x + s.x + 1):
			if x < 1 or x >= HALF - 1 or z < 1 or z >= SZ - 1:
				return false
			for y in range(o.y, o.y + s.y + 1):
				if at(x, y, z) != Blocks.AIR:
					return false
			if Blocks.SOLID[at(x, o.y - 1, z)] == 0 or at(x, o.y - 1, z) == Blocks.LADDER:
				return false
	return true
