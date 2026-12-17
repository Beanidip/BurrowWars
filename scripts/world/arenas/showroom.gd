extends ArenaKit
## The Showroom. One of everything, labelled, on a tiled floor beside each
## base: every block, the 36 paints, every gizmo (placed and working), the
## siege machines and sentries, the tools and thrown gizmos, the gear, the
## ten signature carved props and the Menagerie machines. The rest of the
## half is an open lawn over the usual caves, so every mode plays on it.
##   fixed: everything (a catalogue: nothing here is shuffled but the caves)
##
## The list of exhibits is exhibits(): the arena stamps the blocks from it,
## Match registers what needs more than a block (fixtures(): the machines
## and the teleporter pair) and MatchView stands a label over each and
## builds the models that aren't blocks (tools, gear cards, machines).
## Everything is for team 0's half; the 180-degree copy gives the other team
## the same in its own colours (turned(): a spot on the other side).

const ID := "showroom"
const HX0 := 23                 # the hall's tiled floor: x HX0..HX1, z HZ0..HZ1
const HX1 := 58
const HZ0 := 6
const HZ1 := 108
const X0 := 27                  # the first exhibit of a row
const LABEL_FAR := 18.0         # labels are drawn within this many blocks

const BLOCKS := [
	[Blocks.DIRT, "Dirt"], [Blocks.GRASS, "Grass"], [Blocks.STONE, "Stone"], [Blocks.BRICK, "Brick"],
	[Blocks.OBSIDIAN, "Obsidian"], [Blocks.ICE, "Ice"], [Blocks.WOOD, "Wood"], [Blocks.LEAVES, "Leaves"],
	[Blocks.BEDROCK, "Bedrock"], [Blocks.SCRAP, "Scrap"], [Blocks.CHEESE, "Cheese"], [Blocks.GLOW, "Glow Crystal"],
	[Blocks.SHROOM_CAP, "Mushroom"], [Blocks.WATER, "Water"], [Blocks.LAVA, "Lava"], [Blocks.TEAM_BLUE, "Team Block"],
	[Blocks.GATE_BLUE, "Team Gate"], [Blocks.SETUP_WALL, "Setup Wall"],
]
const GIZMO_ROWS := [           # z, step along x, [gizmo id, ...]
	[30, 4, ["ladder", "spring", "wallspring", "highway", "conveyor", "teleporter", "teleporter_out", "stash"]],
	[36, 4, ["trap", "sticky", "pitfall", "squeaker", "decoy", "paperweight", "tnt", "fan_up"]],
	[42, 5, ["scrap_sentry", "glue_sentry", "stapler_sentry", "cannon", "crane", "dozer"]],
	[46, 4, ["elbow", "pinwheel", "longhand"]],
]
const BAY := [                  # the launch bay on the hall's west edge: these face out over the lawn
	[48, "aspring"], [52, "fan"], [56, "grabber"], [61, "stickyhand"], [65, "catapult"],
]
const TOOLS := ["bonk", "wrench", "pumpgun", "chisel", "pantograph", "paintbrush", "dynamite", "impulse", "whiteout", "jam", "windup", "tape"]
const TOOL_NAME := {"bonk": "Bonk Mallet", "chisel": "Chisel", "pantograph": "Pantograph", "paintbrush": "Colour Brush"}
const GIZMO_NAME := {"teleporter": "Teleporter: Entrance", "teleporter_out": "Teleporter: Exit", "fan_up": "Desk Fan (blowing up)",
	"fan": "Desk Fan", "aspring": "Angle Spring"}
const BLOCK_OF := {             # gizmo id -> the block a team-0 rat would put down
	"spring": Blocks.SPRING, "wallspring": Blocks.WALL_SPRING, "highway": Blocks.HIGHWAY, "conveyor": Blocks.CONV_XP,
	"teleporter": Blocks.TELE_IN_BLUE, "teleporter_out": Blocks.TELE_OUT_BLUE, "stash": Blocks.STASH_BLUE,
	"trap": Blocks.TRAP_BLUE, "sticky": Blocks.STICKY_BLUE, "pitfall": Blocks.PIT_BLUE, "squeaker": Blocks.SQUEAK_BLUE,
	"decoy": Blocks.DECOY_BLUE, "paperweight": Blocks.PAPERWEIGHT_BLUE, "tnt": Blocks.TNT, "fan_up": Blocks.FAN_UP,
	"scrap_sentry": Blocks.SENTRY_SCRAP, "glue_sentry": Blocks.SENTRY_GLUE, "stapler_sentry": Blocks.SENTRY_STAPLER,
	"cannon": Blocks.CANNON, "crane": Blocks.CRANE, "dozer": Blocks.DOZER,
	"aspring": Blocks.ASPRING_XN, "fan": Blocks.FAN_XN, "grabber": Blocks.GRAB_XN, "stickyhand": Blocks.HAND_XN,
	"catapult": Blocks.CLIP_XN, "zipline": Blocks.ZIP_ANCHOR,
	"elbow": Blocks.ELBOW_XN, "pinwheel": Blocks.PINWHEEL, "longhand": Blocks.LHAND_XN,
}
const MACHINES := ["cannon", "crane", "dozer"]
const ZIP_AT := Vector3i(57, 0, 64)   # the Clothesline's start post (x, z): it runs along the hall's east edge to z ZIP_END
const ZIP_END := 87
const ZIP_OWNER := -9100        # the fixed lines' "owner" (team t: ZIP_OWNER - t)
const TELE_OWNER := -9000       # the fixed pair's "owner" (team t: TELE_OWNER - t); no rat has this id


static func exhibits() -> Array:
	## Every exhibit in team 0's half: {"t": kind, "id", "at": the cell it
	## stands in at floor level, "name", "h": how high its label floats}.
	## Kinds: block, paint, gizmo (a placed block), model (a tool or thrown
	## gizmo), gear, prop (carved), mob (a Menagerie machine).
	var out: Array = []
	for i in BLOCKS.size():
		var b: Array = BLOCKS[i]
		out.append({"t": "block", "id": b[0], "at": Vector3i(X0 + (i % 10) * 3, F, 10 + (i / 10) * 5), "name": b[1], "h": 2.7})
	out.append({"t": "paint", "id": 0, "at": Vector3i(X0, F, 22), "name": "Paint: 36 colours (Colour Brush)", "h": 3.8, "dx": 6.0})
	for row: Array in GIZMO_ROWS:
		var ids: Array = row[2]
		for i in ids.size():
			var id := String(ids[i])
			var tall := 5.4 if id == "paperweight" else (4.8 if id == "ladder" else (3.2 if id == "wallspring" or id == "crane" else 2.2))
			out.append({"t": "gizmo", "id": id, "at": Vector3i(X0 + i * int(row[1]), F, int(row[0])), "name": _gizmo_name(id), "h": tall})
	for e: Array in BAY:
		var id := String(e[1])
		out.append({"t": "gizmo", "id": id, "at": Vector3i(X0 - 1, F, int(e[0])), "name": _gizmo_name(id),
			"h": 2.2 if id == "aspring" or id == "catapult" else (4.2 if id == "fan" else 5.2)})
	out.append({"t": "gizmo", "id": "zipline", "at": Vector3i(ZIP_AT.x, F, ZIP_AT.z), "name": "Clothespin Zip-Line (Clothesline)", "h": 6.4})
	for i in TOOLS.size():
		var id := String(TOOLS[i])
		out.append({"t": "model", "id": id, "at": Vector3i(X0 + i * 3, F, 68), "name": String(TOOL_NAME.get(id, ClassDefs.GADGET_NAME.get(id, id))), "h": 2.9})
	var gear: Array = ClassDefs.GEAR.keys()
	for i in gear.size():
		out.append({"t": "gear", "id": String(gear[i]), "at": Vector3i(X0 + i * 3, F, 73), "name": String(ClassDefs.GEAR[gear[i]]), "h": 2.9})
	var props: Array = MicroProps.SIGNATURE + MicroProps.CYBER
	for i in props.size():
		var size := MicroProps.size_of(String(props[i]), 0)
		out.append({"t": "prop", "id": String(props[i]), "at": Vector3i(X0 + (i % 5) * 6, F, 80 + (i / 5) * 8), "name": MicroProps.title(String(props[i])),
			"h": size.y + 1.9, "dx": size.x * 0.5, "dz": size.z * 0.5})
	var mobs: Array = MenagerieSystem.ROSTER.keys()
	for i in mobs.size():
		var def: Dictionary = MenagerieSystem.ROSTER[mobs[i]]
		out.append({"t": "mob", "id": String(mobs[i]), "at": Vector3i(X0 + (i % 5) * 6, F, 98 + (i / 5) * 6), "name": String(def["name"]), "h": float(def["h"]) + 2.3})
	return out


static func _gizmo_name(id: String) -> String:
	return String(GIZMO_NAME.get(id, ClassDefs.GADGET_NAME.get(id, id)))


static func label_at(e: Dictionary) -> Vector3:
	## Where an exhibit's label floats (team 0's half).
	var c: Vector3i = e["at"]
	return Vector3(c.x + float(e.get("dx", 0.5)), c.y + float(e["h"]), c.z + float(e.get("dz", 0.5)))


static func stand_at(e: Dictionary) -> Vector3:
	## Where a model exhibit stands: the middle of its plinth's top.
	var c: Vector3i = e["at"]
	return Vector3(c.x + 0.5, c.y + 1.0, c.z + 0.5)


static func turned(p: Vector3) -> Vector3:
	## The same spot in the other team's half.
	return Vector3(VoxelWorld.SX - p.x, p.y, VoxelWorld.SZ - p.z)


static func turned_cell(c: Vector3i) -> Vector3i:
	return Vector3i(VoxelWorld.SX - 1 - c.x, c.y, VoxelWorld.SZ - 1 - c.z)


static func fixtures() -> Dictionary:
	## What Match registers beside the blocks, for both halves:
	## {"machines": [[cell, block id, yaw, team]], "teleporters": [{owner, in, out}],
	##  "lines": [[start pin, the block it is pinned to, end pin, its block, team, owner]]}.
	var machines: Array = []
	var tele_in := Vector3i.ZERO
	var tele_out := Vector3i.ZERO
	for e: Dictionary in exhibits():
		if e["t"] != "gizmo":
			continue
		var c: Vector3i = e["at"]
		if MACHINES.has(e["id"]):
			machines.append([c, int(BLOCK_OF[e["id"]]), 0.0, 0])
			machines.append([turned_cell(c), int(BLOCK_OF[e["id"]]), PI, 1])
		elif e["id"] == "teleporter":
			tele_in = c
		elif e["id"] == "teleporter_out":
			tele_out = c
	# the Clothesline: pinned high on the start post, running down to the end post
	var za := Vector3i(ZIP_AT.x, F + 4, ZIP_AT.z + 1)
	var zb := Vector3i(ZIP_AT.x, F + 2, ZIP_END - 1)
	var zas := za + Vector3i(0, 0, -1)
	var zbs := zb + Vector3i(0, 0, 1)
	return {"machines": machines, "teleporters": [
		{"owner": TELE_OWNER, "in": tele_in, "out": tele_out},
		{"owner": TELE_OWNER - 1, "in": turned_cell(tele_in), "out": turned_cell(tele_out)}],
		"lines": [[za, zas, zb, zbs, 0, ZIP_OWNER],
			[turned_cell(za), turned_cell(zas), turned_cell(zb), turned_cell(zbs), 1, ZIP_OWNER - 1]]}


# ---------------------------------------------------------------- the arena

func build() -> void:
	ground(F - 1, Blocks.GRASS, Blocks.DIRT, Blocks.STONE, 12)
	worms(8, 8, F - 6, 1.5)
	scatter(Blocks.CHEESE, 8, 4, F - 6, [Blocks.DIRT], 2)
	scatter(Blocks.SCRAP, 5, 3, 14, [Blocks.STONE], 2)
	base_pocket(Blocks.GRASS, 10, 22)
	# the hall: its tiled floor, and the room over it held solid while the caves,
	# shafts, mushrooms and secrets are sited (underground()), so none land in it
	box(HX0, F - 1, HZ0, HX1, F - 1, HZ1, paint(LGREY))
	box(HX0, F, HZ0, HX1, F + 3, HZ1, Blocks.BEDROCK)
	# two keepers' huts behind the hall: the dens every arena has
	for hx: int in [30, 44]:
		box(hx - 1, F, 113, hx + 5, F + 3, 119, Blocks.WOOD)
		box(hx, F, 114, hx + 4, F + 2, 118, Blocks.AIR)
		box(hx + 2, F, 113, hx + 2, F + 1, 113, Blocks.AIR)    # the door, facing the hall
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
	_exhibits()
	_dress_caverns()
	lay_moon_pads()


func _exhibits() -> void:
	# a teal line round the hall
	for x in range(HX0, HX1 + 1):
		put(x, F - 1, HZ0, paint(TEAL))
		put(x, F - 1, HZ1, paint(TEAL))
	for z in range(HZ0, HZ1 + 1):
		put(HX0, F - 1, z, paint(TEAL))
		put(HX1, F - 1, z, paint(TEAL))
	for e: Dictionary in exhibits():
		var c: Vector3i = e["at"]
		match String(e["t"]):
			"block":
				_show_block(c, int(e["id"]))
			"paint":
				for i in 36:
					put(c.x + i % 12, F + 2 - i / 12, c.z, paint(i))
			"gizmo":
				_show_gizmo(c, String(e["id"]))
			"model", "gear", "mob":
				put(c.x, F, c.z, paint(WHITE))             # a plinth (MatchView stands the model on it)
				put(c.x, F - 1, c.z, paint(GOLD))
			"prop":
				var size := MicroProps.size_of(String(e["id"]), 0)
				box(c.x, F - 1, c.z, c.x + size.x - 1, F - 1, c.z + size.z - 1, Blocks.OBSIDIAN)
				MicroProps.stamp(w, String(e["id"]), c, 0)   # (not counted in `props`: the gallery is on top of the usual dressing)


func _show_block(c: Vector3i, id: int) -> void:
	match id:
		Blocks.WATER, Blocks.LAVA:
			box(c.x - 1, F, c.z - 1, c.x + 1, F, c.z + 1, paint(GLASS))   # a glass tank, open on top
			put(c.x, F, c.z, id)
		Blocks.SHROOM_CAP:
			put(c.x, F, c.z, Blocks.SHROOM_STEM)
			box(c.x - 1, F + 1, c.z - 1, c.x + 1, F + 1, c.z + 1, Blocks.SHROOM_CAP)
		_:
			put(c.x, F, c.z, paint(WHITE))
			put(c.x, F + 1, c.z, id)


func _show_gizmo(c: Vector3i, id: String) -> void:
	var block := int(BLOCK_OF.get(id, Blocks.AIR))
	match id:
		"ladder":
			box(c.x, F, c.z, c.x, F + 3, c.z, Blocks.STONE)
			ladder(c.x, c.z - 1, F, F + 3)
		"wallspring":
			box(c.x, F, c.z, c.x, F + 1, c.z, Blocks.STONE)
			put(c.x, F, c.z - 1, block)
		"highway":
			box(c.x - 1, F, c.z, c.x + 1, F, c.z, block)
		"conveyor":
			box(c.x - 1, F, c.z, c.x + 1, F, c.z, block)
		"paperweight":
			for dx: int in [-1, 1]:
				box(c.x + dx, F, c.z, c.x + dx, F + 3, c.z, Blocks.WOOD)
			box(c.x - 1, F + 4, c.z, c.x + 1, F + 4, c.z, Blocks.WOOD)
			put(c.x, F + 3, c.z, block)
		"fan":
			box(c.x, F, c.z, c.x, F + 1, c.z, Blocks.STONE)
			put(c.x, F + 2, c.z, block)
		"grabber", "stickyhand":
			# a ledge to stand it on, a belt behind it to carry the catch off,
			# and a Spring below its strike zone to throw cheese up past it
			box(c.x, F, c.z, c.x + 4, F + 2, c.z, Blocks.STONE)
			put(c.x, F + 3, c.z, block)
			if id == "grabber":
				box(c.x + 1, F + 3, c.z, c.x + 4, F + 3, c.z, Blocks.CONV_XP)
			put(c.x - 2, F, c.z, Blocks.SPRING)
			stairs(c.x + 2, F, c.z + 1, 1, 0, 3, 1, Blocks.STONE, F)    # (steps up beside it)
		"zipline":
			# a tall start post with steps up to a boarding platform beside it,
			# and a low end post (Match pins the line on: a map can't hold one)
			box(c.x, F, c.z, c.x, F + 4, c.z, Blocks.WOOD)
			box(c.x - 1, F, c.z - 1, c.x - 1, F + 2, c.z + 1, Blocks.STONE)
			stairs(c.x - 1, F, c.z - 3, 0, 1, 2, 1, Blocks.STONE, F)
			box(c.x, F, ZIP_END, c.x, F + 2, ZIP_END, Blocks.WOOD)
		_:
			put(c.x, F, c.z, block)
