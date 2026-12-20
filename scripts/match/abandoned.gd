class_name AbandonedGizmos
## The Abandoned Gizmos modifier (Cheese Race and Scrap Race): half-finished
## gizmo lines left out on the map at the start. Each is a short run (a belt
## to a launcher, a fan across a gap, a belt to a grabber) with one or two
## pieces missing, pointed home along open ground. Players find them and plug
## the gaps to finish a Cheese Express chain. They are nobody's: either team
## can use, tape or finish them, and they belong to whoever tapes them first.
##
## Seeded by the match seed, planned on team 0's half only and turned 180
## degrees onto the other half (MapGenerator.rot_cell + Blocks.rotate180), so
## both teams always get the same lines. Every cell of a line, its gaps
## included, sits on plain open ground with walkable ground on both sides, so
## a line never closes a path. Never on a base, bedrock, liquid or a Moon
## Cheese drop pad. Match.setup calls place(); the cells go in Match.abandoned.

const ID := "abandoned_gizmos"
const PER_HALF_MIN := 2
const PER_HALF_MAX := 4
const TRIES := 900
const BASE_CLEAR := 15.0   # blocks (level) kept clear round each base's middle
const PAD_CLEAR := 4.0     # ... and round each Moon Cheese drop spot
const X_MAX := MapGenerator.HALF - 5   # (team 0's half, clear of the middle line and the Setup Phase wall)

## The lines: [kind, offset along the line(, sunk)] for each piece left
## standing; "fill" is what finishes it (the missing pieces). A sunk piece
## takes the ground block under its spot, its top flush with the floor, so a
## belt runs a cheese straight onto it (a belt into the side of a full block
## just stops). The offsets in neither are open ground the line throws or
## blows over. "grabber-back" faces back down the line. "start" is where a
## cheese goes in. test_abandoned_lines_work runs a cheese down every recipe,
## finished (it goes all the way) and as left (it stops at a gap).
# A belt's gap is two blocks wide: cheese coasts about 1.3 blocks off a belt's end
# (Config.CHEESE_COAST_GRIP), so a one-block gap would fill itself.
const RECIPES := [
	{"name": "belt to an angle spring", "len": 5, "start": 0,
		"parts": [["conveyor", 0], ["conveyor", 1], ["aspring", 4, true]], "fill": [["conveyor", 2], ["conveyor", 3]]},
	{"name": "belt to a catapult", "len": 5, "start": 0,
		"parts": [["conveyor", 0], ["conveyor", 1], ["catapult", 4, true]], "fill": [["conveyor", 2], ["conveyor", 3]]},
	{"name": "belts waiting for a fan", "len": 6, "start": 1,
		"parts": [["conveyor", 3], ["conveyor", 4], ["conveyor", 5]], "fill": [["fan", 0]]},
	{"name": "belt to a grabber", "len": 7, "start": 0,
		"parts": [["conveyor", 0], ["conveyor", 1], ["conveyor", 4], ["grabber-back", 6]], "fill": [["conveyor", 2], ["conveyor", 3]]},
	{"name": "long belt to an angle spring", "len": 7, "start": 0,
		"parts": [["conveyor", 0], ["conveyor", 1], ["conveyor", 2], ["conveyor", 3], ["aspring", 6, true]], "fill": [["conveyor", 4], ["conveyor", 5]]},
]
const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


static func ground_ok(id: int) -> bool:
	## Plain ground a line may sit on (no bedrock, base, ice, liquid, gizmo...).
	return id == Blocks.DIRT or id == Blocks.GRASS or id == Blocks.STONE or id == Blocks.BRICK \
		or id == Blocks.WOOD or (id >= Blocks.PAINT_0 and id <= Blocks.PAINT_35)


static func block_for(kind: String, dir: Vector3i) -> int:
	## The block for one piece of a line running along `dir`.
	var i := DIRS.find(dir)
	match kind:
		"conveyor": return Blocks.CONV_XP + i
		"aspring": return Blocks.ASPRING_XP + i
		"grabber-back": return Blocks.rube_block("grabber", Vector3(-dir))   # (faces the cheese coming up the line; drops it behind)
	return Blocks.rube_block(kind, Vector3(dir))


static func pieces(r: Dictionary, line: Array, dir: Vector3i, finished: bool) -> Array:
	## [[cell, block id]...] for recipe `r` laid on `line` (its cells in order):
	## the pieces left standing, plus the missing ones when `finished`.
	var out: Array = []
	for part: Array in (r["parts"] as Array) + ((r["fill"] as Array) if finished else []):
		var sunk := part.size() > 2 and bool(part[2])
		out.append([Vector3i(line[int(part[1])]) - (Vector3i.UP if sunk else Vector3i.ZERO), block_for(String(part[0]), dir)])
	return out


static func plan(world: VoxelWorld, seed_: int, pads: Array) -> Array:
	## Team 0's lines: an Array of {"name", "cells": [[cell, id]...], "gaps": [cell...]}.
	## Turn each onto the other half with mirror().
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 104729 + 31
	var want := rng.randi_range(PER_HALF_MIN, PER_HALF_MAX)
	var used: Dictionary = {}
	var out: Array = []
	var home := MapGenerator.base_center(0)
	for t in TRIES:
		if out.size() >= want:
			break
		var x := rng.randi_range(3, X_MAX)
		var z := rng.randi_range(3, VoxelWorld.SZ - 4)
		var y := world.surface_y(x, z)
		var start := Vector3i(x, y, z)
		var dir: Vector3i
		if rng.randf() < 0.7:   # (mostly pointed home, along the longer way there)
			var to := home - Vector3(start)
			dir = Vector3i(int(signf(to.x)), 0, 0) if absf(to.x) >= absf(to.z) else Vector3i(0, 0, int(signf(to.z)))
			if dir == Vector3i.ZERO:
				dir = Vector3i(1, 0, 0)
		else:
			dir = DIRS[rng.randi() % 4]
		var r: Dictionary = RECIPES[rng.randi() % RECIPES.size()]
		var line := _fit(world, start, dir, int(r["len"]), used, pads)
		if line.is_empty():
			continue
		var cells := pieces(r, line, dir, false)
		var filled: Dictionary = {}
		for part: Array in r["parts"]:
			filled[int(part[1])] = true
		var gaps: Array = []
		for i in line.size():
			if not filled.has(i):
				gaps.append(line[i])
		for c: Vector3i in line:
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					used[c + Vector3i(dx, 0, dz)] = true   # (a block's room round every line)
		out.append({"name": String(r["name"]), "cells": cells, "gaps": gaps})
	return out


static func mirror(line: Dictionary) -> Dictionary:
	## The same line turned onto the other team's half.
	var cells: Array = []
	for e: Array in line["cells"]:
		cells.append([MapGenerator.rot_cell(e[0]), Blocks.rotate180(int(e[1]))])
	var gaps: Array = []
	for g: Vector3i in line["gaps"]:
		gaps.append(MapGenerator.rot_cell(g))
	return {"name": line["name"], "cells": cells, "gaps": gaps}


static func _fit(world: VoxelWorld, start: Vector3i, dir: Vector3i, n: int, used: Dictionary, pads: Array) -> Array:
	## The n cells from `start` along `dir`, or [] if any of them (or its
	## mirror) is no place for a line.
	var side := Vector3i(dir.z, 0, dir.x)
	var out: Array = []
	for i in n:
		var c := start + dir * i
		if used.has(c) or not _spot(world, c, pads) or not _spot(world, MapGenerator.rot_cell(c), pads):
			return []
		for s in [side, -side]:   # (open, walkable ground both sides: the line never shuts a path)
			if not _walkable(world, c + s) or not _walkable(world, MapGenerator.rot_cell(c + s)):
				return []
		out.append(c)
	return out


static func _spot(world: VoxelWorld, c: Vector3i, pads: Array) -> bool:
	if not VoxelWorld.in_bounds(c) or c.y < 2 or c.y > VoxelWorld.SY - 4:
		return false
	if not _walkable(world, c) or world.get_cell(c + Vector3i(0, 2, 0)) != Blocks.AIR:
		return false
	var flat := Vector2(c.x + 0.5, c.z + 0.5)
	for team in 2:
		var b := MapGenerator.base_center(team)
		if flat.distance_to(Vector2(b.x, b.z)) < BASE_CLEAR:
			return false
	for p: Vector3 in pads:
		if flat.distance_to(Vector2(p.x, p.z)) < PAD_CLEAR:
			return false
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var id := world.get_cell(c + Vector3i(dx, dy, dz))
				if id == Blocks.WATER or id == Blocks.LAVA:
					return false
	return true


static func _walkable(world: VoxelWorld, c: Vector3i) -> bool:
	## Open for a rat (two cells of air) on plain ground.
	return VoxelWorld.in_bounds(c) and world.get_cell(c) == Blocks.AIR and world.get_cell(c + Vector3i(0, 1, 0)) == Blocks.AIR \
		and ground_ok(world.get_cell(c - Vector3i(0, 1, 0)))
