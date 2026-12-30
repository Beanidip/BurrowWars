class_name MapExtra
extends RefCounted
## What a saved map (.bwmap) keeps beside its blocks: the `extra` dictionary
## VoxelWorld.save_to writes and load_from hands back as `loaded_extra`.
##
##   machines, teleporters   the siege machines and the pads' pairs (as before)
##   lines        every whole Clothesline: both pins, what each is stuck in, team, builder
##   marks        per-cell facts a block id can't hold: whose gizmo it is, its
##                tape, its cracks, a gate's or stash's damage, a pad's squeaks...
##   jam          Grape Jam: cell, seconds left, Jelly Flip or not
##   sentries     each Free Build sentry's tier, damage and owner
##   mapg         the arena's own gizmos (MapGizmos): records, anchors, levers
##   layout       where the level editor put the bases and spawn points (MapLayout); {} for the usual corners
##
## Everything is checked against the grid on the way in: a mark on a cell that
## no longer holds a block is dropped, never trusted. Outside Free Build (a
## saved map played as a Cheese Race...) the rats that built it aren't there, so
## only what the map itself is made of comes back: machines, pads, lines, tape.
## Loose things (dropped cheese, stash bags, machines walking about) aren't saved.

const MARKS := ["trap_owner", "trap_placer", "placed_team", "dug_team", "gizmo_team", "gizmo_owner",
	"reinforced", "abandoned", "gate_damage", "stash_hits", "squeaks"]
const WORLD_MARKS := ["damage", "wheel_flip"]
const FLAGS := ["abandoned", "wheel_flip"]              # (the value is just `true`)
const TEAMS := ["trap_owner", "placed_team", "dug_team", "gizmo_team", "reinforced"]   # (0 or 1)
const OWNERS := ["trap_placer", "gizmo_owner", "paperweights"]   # (a rat's id: -1 or lower for nobody and the map's own)
const IN_A_MATCH := ["reinforced"]                      # the marks a saved map keeps outside Free Build
const MAX_LINES := 16 * Config.ZIP_MAX_LINES_FREE      # (as many as a full hosted Free Build could string: a hand-made file gets no more)
const MAX_RECS := 1024                                  # (...nor claim thousands of map gizmos: the busiest arena has a few hundred)


static func pack(m: Match) -> Dictionary:
	## Everything beside the grid, ready for VoxelWorld.save_to.
	var pairs: Array = []
	for id: int in m.tele_in:
		pairs.append({"owner": id, "in": m.tele_in[id], "out": m.tele_out.get(id, null)})
	for id: int in m.tele_out:
		if not m.tele_in.has(id):
			pairs.append({"owner": id, "in": null, "out": m.tele_out[id]})
	var marks := {}
	for k: String in MARKS:
		_pack_marks(marks, k, m.get(k))
	for k: String in WORLD_MARKS:
		_pack_marks(marks, k, m.world.get(k))
	var weights := {}
	for c: Vector3i in m.paperweights.list:
		weights[c] = (m.paperweights.list[c] as PaperweightSystem.Weight).owner
	_pack_marks(marks, "paperweights", weights)
	var jam: Array = []
	for c: Vector3i in m.world.jam:
		jam.append([c, float(m.world.jam[c]) - m.time, m.world.flip.has(c)])
	var sentries: Array = []
	for c: Vector3i in m.menagerie.sentries:
		var s: MenagerieSystem.Sentry = m.menagerie.sentries[c]
		sentries.append([c, s.tier, s.hp, s.owner])
	_pack_marks(marks, "water_level", m.water.level)
	_pack_marks(marks, "lava_level", m.lava.level)
	return {"sentries": sentries, "machines": m.siege.to_save(), "teleporters": pairs, "lines": m.zip.to_save(), "marks": marks, "jam": jam,
		"mapg": m.mapg.to_save(), "layout": MapLayout.pack()}


static func _pack_marks(out: Dictionary, key: String, from: Dictionary) -> void:
	if from.is_empty():
		return
	var a := PackedInt32Array()   # (cell index, value) pairs
	for c: Vector3i in from:
		a.append(c.x + VoxelWorld.SX * (c.z + VoxelWorld.SZ * c.y))
		a.append(int(from[c]))
	out[key] = a


static func restore_marks(m: Match) -> void:
	## (authority, Match.index_world) The per-cell state of the world as it now
	## stands: what the save kept, and nothing left over from the world before.
	var raw: Variant = m.world.loaded_extra.get("marks", {})
	var marks: Dictionary = raw if raw is Dictionary else {}
	for k: String in MARKS:
		var to: Dictionary = m.get(k)
		to.clear()
		if m.free_mode or IN_A_MATCH.has(k):
			_read_marks(m, marks.get(k), k, to)
	if not m.free_mode:   # (taped: that team's gizmo, as apply_tape makes it, or the tape is worth nothing)
		for c: Vector3i in m.reinforced:
			if not Blocks.is_teleporter(m.world.get_cell(c)):
				m.gizmo_team[c] = m.reinforced[c]
	m.squeak_rest.clear()
	m.world.wheel_flip.clear()
	if m.free_mode:   # (damage: load_from emptied it)
		_read_marks(m, marks.get("damage"), "damage", m.world.damage)
		_read_marks(m, marks.get("wheel_flip"), "wheel_flip", m.world.wheel_flip)
		var owners := {}
		_read_marks(m, marks.get("paperweights"), "paperweights", owners)
		for c: Vector3i in owners:
			m.paperweights.set_owner(c, int(owners[c]))
		var sentries: Variant = m.world.loaded_extra.get("sentries", [])
		if sentries is Array:
			for e: Variant in sentries:
				if e is Array and (e as Array).size() > 3 and e[0] is Vector3i and e[1] is int and e[2] is float and e[3] is int and m.menagerie.sentries.has(e[0]):
					var s: MenagerieSystem.Sentry = m.menagerie.sentries[e[0]]
					s.tier = clampi(e[1], 1, 3)
					s.hp = clampf(e[2], 0.0, Config.MM_SENTRY_HP) if is_finite(e[2]) else Config.MM_SENTRY_HP
					s.owner = e[3]
	m.reinforced_ver += 1
	m.world.jam.clear()
	m.world.flip.clear()
	var jam: Variant = m.world.loaded_extra.get("jam", [])
	if m.free_mode and jam is Array:
		for e: Variant in jam:
			if not (e is Array) or (e as Array).size() < 3 or not (e[0] is Vector3i) or not (e[1] is float) or not (e[2] is bool):
				continue
			var c: Vector3i = e[0]
			var left := float(e[1])
			if VoxelWorld.in_bounds(c) and left > 0.0 and m.world.get_cell(c) != Blocks.AIR:
				m.world.jam[c] = m.time + (left if is_inf(left) else minf(left, 600.0))   # (INF: the Rulez' jam that never peels)
				if bool(e[2]):
					m.world.flip[c] = true
	m.jam_ver += 1


static func restore_levels(m: Match) -> void:
	## How far each flowed puddle has left to run: without it, every cell of a
	## saved one is a spring of its own.
	var raw: Variant = m.world.loaded_extra.get("marks", {})
	var marks: Dictionary = raw if raw is Dictionary else {}
	for pair: Array in [["water_level", m.water], ["lava_level", m.lava]]:
		var flow: LiquidFlow = pair[1]
		_read_marks(m, marks.get(pair[0]), pair[0], flow.level)
		for c: Vector3i in flow.level.keys():
			if m.world.get_cell(c) != flow.liquid or int(flow.level[c]) > flow.reach:
				flow.level.erase(c)


static func _read_marks(m: Match, raw: Variant, key: String, to: Dictionary) -> void:
	if not (raw is PackedInt32Array):
		return
	var a: PackedInt32Array = raw
	for i in range(0, a.size() - 1, 2):
		var at := a[i]
		var v := a[i + 1]
		if at < 0 or at >= m.world.data.size() or (v < 0 and not OWNERS.has(key)) or (TEAMS.has(key) and v != 0 and v != 1):
			continue
		var id := int(m.world.data[at])
		if (id == Blocks.AIR) != (key == "dug_team"):   # (a dug hole is air; everything else marks a block)
			continue
		if (key == "reinforced" or key == "abandoned") and not Blocks.tapeable(id):
			continue
		var c := Vector3i(at % VoxelWorld.SX, at / (VoxelWorld.SX * VoxelWorld.SZ), (at / VoxelWorld.SX) % VoxelWorld.SZ)
		if FLAGS.has(key):
			to[c] = v != 0
		else:
			to[c] = v
