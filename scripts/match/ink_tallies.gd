class_name InkTallies
extends Node3D
## Pencil tallies: each gizmo that helped bring a cheese home by Cheese Express
## gets one stroke on a little paper tag beside it, in fives. Old contraptions
## end up looking loved. Looks only, worked out from the match's own effects,
## so it is the same online. One MultiMesh for the map, rebuilt only when a tally changes.
## Off on Potato and with Settings > Video > Tally marks.

const NEAR := 2.6                  # blocks from the cheese to the gizmo that just moved it
const HOME := 5.0                  # ...and from its last known place to where it banked
const TOP := 10                    # strokes a tag holds
const MAX := 96                    # tagged gizmos (the first go when there are more)
const PER := 2 * (2 + TOP)         # boxes each: a tag, its tape and its strokes, on two sides
const DRAW := 0.3                  # s to draw a stroke
const NEXT := 0.14                 # s between gizmos, down the line from first to last
const PAPER := Color(0.96, 0.93, 0.84)
const TAPE := Color(0.86, 0.78, 0.6)
const INK := Color(0.16, 0.17, 0.28)
const SIDES := [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]

var m: Match
var view: MatchView
var tallies: Dictionary = {}       # Vector3i -> strokes
var _runs: Dictionary = {}         # cheese uid -> {"cells": the gizmos so far, "at": where it was last seen, "gone": s since}
var _due: Array = []               # [cell, s until its stroke is drawn]
var _fresh: Dictionary = {}        # cell -> s since its last stroke began
var _mm: MultiMeshInstance3D
var _on := true
var _dirty := false                # something was built or dug beside a tag


func _ready() -> void:
	_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = MAX * PER
	mm.visible_instance_count = 0
	_mm.multimesh = mm
	_mm.material_override = RubeView.paper()   # (TapeView's: already warmed)
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.custom_aabb = AABB(Vector3.ZERO, Vector3(VoxelWorld.SX, VoxelWorld.SY, VoxelWorld.SZ))
	add_child(_mm)
	m.world.block_changed.connect(_on_block)


static func wanted() -> bool:
	return bool(Config.get_value("ink_tallies")) and Graphics.fx() >= 1.0


func on_fx(kind: String, pos: Vector3) -> void:
	if not wanted():
		return
	if kind == "express":
		var uid := _cheese_at(pos)
		var cell := _gizmo_at(pos)
		if uid < 0 or cell.x < 0:
			return   # (a grenade or a cannon helped: nothing to write on)
		if not _runs.has(uid):
			_runs[uid] = {"cells": [], "at": pos, "gone": 0.0}
		if not (_runs[uid]["cells"] as Array).has(cell):
			(_runs[uid]["cells"] as Array).append(cell)
	elif kind == "express_bank" or kind == "moon_bank":
		var best := -1
		var bd := HOME
		for uid: int in _runs:
			var d := (_runs[uid]["at"] as Vector3).distance_to(pos)
			if d < bd:
				bd = d
				best = uid
		if best >= 0:
			var wait := 0.5
			for c: Vector3i in _runs[best]["cells"]:
				_due.append([c, wait])
				wait += NEXT
			_runs.erase(best)


func _cheese_at(pos: Vector3) -> int:
	var best := -1
	var bd := NEAR
	for p in m.pickups:
		var d := p.pos.distance_to(pos)
		if d < bd and CheeseExpress.expressable(p):
			bd = d
			best = p.uid
	return best


func _gizmo_at(pos: Vector3) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var bd := NEAR
	var here := Vector3i(pos.floor())
	for x in range(-2, 3):
		for y in range(-2, 2):
			for z in range(-2, 3):
				var c := here + Vector3i(x, y, z)
				if not _tags(m.world.get_cell(c)):
					continue
				var d := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(pos)
				if d < bd:
					bd = d
					best = c
	return best


static func _tags(id: int) -> bool:
	return Match.gizmo_way(id) != Vector3.ZERO or id == Blocks.SPRING or id == Blocks.WALL_SPRING


static func same_gizmo(a: int, b: int) -> bool:
	## The same gizmo, perhaps turned with the wrench.
	for i in 5:
		if a == b:
			return _tags(b)
		a = Match.turned_block(a)
	return false


func _on_block(cell: Vector3i, old: int, id: int) -> void:
	if tallies.has(cell) and not same_gizmo(old, id):
		tallies.erase(cell)
		_fresh.erase(cell)
		_dirty = true
	elif not tallies.is_empty():
		for s: Vector3i in SIDES:
			_dirty = _dirty or tallies.has(cell + s)


func _process(delta: float) -> void:
	if not tallies.is_empty() and _on != wanted():
		_on = not _on   # (the setting or the graphics level just changed)
		_build()
	if not _runs.is_empty():
		for uid: int in _runs.keys():
			_runs[uid]["gone"] = float(_runs[uid]["gone"]) + delta
		for p in m.pickups:
			if _runs.has(p.uid):
				_runs[p.uid]["at"] = p.pos
				_runs[p.uid]["gone"] = 0.0
		for uid: int in _runs.keys():
			if float(_runs[uid]["gone"]) > 2.0:
				_runs.erase(uid)   # (dropped down a hole, eaten, picked up)
	if _due.is_empty() and _fresh.is_empty() and not _dirty:
		return
	var draw := _dirty or not _fresh.is_empty()
	_dirty = false
	for i in range(_due.size() - 1, -1, -1):
		_due[i][1] = float(_due[i][1]) - delta
		if float(_due[i][1]) <= 0.0:
			_stroke(_due[i][0])
			draw = true
			_due.remove_at(i)
	for c: Vector3i in _fresh.keys():
		_fresh[c] = float(_fresh[c]) + delta
		if float(_fresh[c]) > DRAW:
			_fresh.erase(c)
	if draw:
		_build()


func _stroke(c: Vector3i) -> void:
	if not _tags(m.world.get_cell(c)):
		return
	if not tallies.has(c) and tallies.size() >= MAX:
		tallies.erase(tallies.keys()[0])
	tallies[c] = mini(int(tallies.get(c, 0)) + 1, TOP)
	_fresh[c] = 0.0
	if view != null:
		view._sound("pencil_tick", Vector3(c) + Vector3(0.5, 0.3, 0.5), 1.0 + 0.04 * float(int(tallies[c]) % 5), -10.0)


func _build() -> void:
	var n := 0
	if wanted():
		for c: Vector3i in tallies:
			n = _tag(c, int(tallies[c]), n)
	_mm.multimesh.visible_instance_count = n


func sides(c: Vector3i) -> Array[Vector3i]:
	## The two sides its tags stand on: free ones, the gizmo's flanks first.
	var way := Match.gizmo_way(m.world.get_cell(c))
	var out: Array[Vector3i] = []
	for flank: bool in [true, false]:
		for s: Vector3i in SIDES:
			if (absf(way.dot(Vector3(s))) < 0.5) == flank and out.size() < 2 and not out.has(s) \
					and Blocks.SOLID[m.world.get_cell(c + s)] == 0 and not _tags(m.world.get_cell(c + s)):
				out.append(s)
	return out


func _tag(c: Vector3i, count: int, n: int) -> int:
	var fresh := float(_fresh.get(c, DRAW))
	var u := clampf(fresh / DRAW, 0.0, 1.0)
	var pop := 1.0 + 0.25 * sin(u * PI) if count > 1 else 0.6 + 0.4 * ease(u, 0.3) + 0.2 * sin(u * PI)
	for s: Vector3i in sides(c):
		var out := Vector3(s)
		var right := Vector3(0, 1, 0).cross(out)
		var mid := Vector3(c) + Vector3(0.5, 0.17, 0.5) + out * 0.55
		var lean := Basis(right, -0.12) * Basis(right, Vector3(0, 1, 0), out)
		n = _box(n, Transform3D(lean.scaled_local(Vector3(0.52, 0.28, 0.02) * pop), mid), PAPER)
		n = _box(n, Transform3D(lean.scaled_local(Vector3(0.16, 0.07, 0.03) * pop), mid + lean.y * 0.14 * pop), TAPE)
		for k in count:
			var five := k % 5 == 4
			var x := (-0.17 + 0.2 * float(k / 5) + (0.032 * float(k % 5) if not five else 0.05)) * pop + (0.03 if count <= 5 else 0.0)
			var grow := u if k == count - 1 else 1.0
			var tilt := Basis(Vector3(0, 0, 1), 1.05 if five else 0.06 * float((k * 7) % 3 - 1))
			var tall := (0.17 if five else 0.13) * grow
			var at := mid + lean * Vector3(x, -0.02 + (0.13 - tall) * 0.5 * (0.0 if five else 1.0), 0.012)
			n = _box(n, Transform3D(lean * tilt.scaled_local(Vector3(0.016, maxf(tall, 0.001), 0.01) * pop), at), INK)
	return n


func _box(n: int, t: Transform3D, col: Color) -> int:
	_mm.multimesh.set_instance_transform(n, t)
	_mm.multimesh.set_instance_color(n, col)
	return n + 1
