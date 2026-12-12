class_name GizmoJuice
extends Node3D
## The three-beat juice of the craft gizmos (docs/STYLE_GUIDE.md section 3):
## anticipation, a snappy pop, a tactile settle and a craft sound. Fed by
## MatchView._on_fx (presentation only; it changes nothing in the match).
## Everything is pooled, shadow-free and depth-tested; nothing blinks; the
## extras (shell casings, extra confetti) are skipped on Potato.
##
##   belt_snap      a THWIP and a gold ripple running forward down the belt line
##   spring         the kraft pad dips, then springs up and wobbles; BOI-OI-OING
##   trap           a CLACK and dizzy stars on the rat it caught
##   squeak         a calm rubber ring spreading over the floor; a squeaky toy
##   decoy          the tricked rat blushes green for a moment
##   paperweight    THUD-squish, and the rat it lands on is pancaked
##   whiteout       a glossy wet splat on the floor and a splash
##   mm_shot        silver paperclip shell casings tinkle out of the sentry
##   cannon         a fuse sizzle under the boom; barrel_in: a cardboard thunk
##   express        a marimba note climbing the major scale per gizmo
##   express_bank   5+ gizmos: a brass desk-bell DING
## And while anything rides a conveyor, a soft wooden-roller hum near it.

const RIPPLE_STEP := 0.035      # s between cells of the gold ripple
const RIPPLE_TIME := 0.35       # s each cell glows
const RIPPLE_GAP := 1.0         # s before the same cell may glow again (docs/STYLE_GUIDE.md section 4: nothing pulses faster than 1 Hz)
const RIPPLE_MAX := 32          # cells glowing at once
const SPRING_TIME := 0.42
const RING_TIME := 1.1
const SPLAT_TIME := 1.4
const BLUSH_TIME := 0.7
const MAJOR := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]   # semitones up the scale, note by note

const STASH_MAX := 6        # stashes near you that show a heap
const STASH_SCAN := 10      # blocks around you to look for them...
const STASH_LAYERS := 9     # ...and this many layers, from 4 below you to 4 above (one layer a call)
const STASH_MID := 20       # team pool scrap for the MID heap
const STASH_FULL := 60      # ... and for FULL
const BRASS := Color(0.86, 0.66, 0.3)
const TIN := Color(0.66, 0.67, 0.72)
const PILE := [Vector3(-0.2, 0.0, -0.15), Vector3(0.18, 0.0, 0.12), Vector3(0.0, 0.0, 0.0),
	Vector3(-0.12, 0.0, 0.22), Vector3(0.22, 0.0, -0.2), Vector3(-0.05, 0.08, -0.06),
	Vector3(0.1, 0.08, 0.06), Vector3(-0.14, 0.08, 0.1), Vector3(0.02, 0.16, 0.0)]

var view: MatchView
var _t := 0.0
var _ripples: Array = []         # [cell Vector3, start time]
var _ripple_lit: Dictionary = {} # cell Vector3 -> when it last started to glow (RIPPLE_GAP)
var _ripple_mm: MultiMeshInstance3D
var _springs: Array = []         # [MeshInstance3D, rest height, start time]
var _rings: Array = []           # [MeshInstance3D, start time]
var _splats: Array = []          # [MeshInstance3D, start time]
var _shells: Array = []          # [MeshInstance3D, velocity, start time]
var _blush: Dictionary = {}      # RatSprite -> start time
var _hum_t := 0.0
var _stash_mm: MultiMeshInstance3D   # brass scrap and gears heaped on your team's stashes
var _stash_t := 0.0
var _stash_cells: Array[Vector3i] = []   # the last full sweep's stashes (what wears a heap)
var _stash_found: Array[Vector3i] = []   # the sweep in progress
var _stash_layer := 0                    # which layer the sweep looks at next
var _stash_at := Vector3i.ZERO           # where the sweep started (you, then)
var stash_looked := 0                    # (tests) cells looked at by the last call
var _ring_mat: StandardMaterial3D
var _splat_mat: StandardMaterial3D


func _init(v: MatchView) -> void:
	view = v
	name = "GizmoJuice"


func _ready() -> void:
	_ripple_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var slab := BoxMesh.new()
	slab.size = Vector3(1.02, 0.04, 1.02)
	mm.mesh = slab
	mm.instance_count = 32
	mm.visible_instance_count = 0
	_ripple_mm.multimesh = mm
	_ripple_mm.material_override = _glow_mat(Color(1, 1, 1, 1))
	_ripple_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ripple_mm)
	_stash_mm = MultiMeshInstance3D.new()
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.use_colors = true
	var piece := BoxMesh.new()
	piece.size = Vector3(0.18, 0.08, 0.18)
	smm.mesh = piece
	smm.instance_count = STASH_MAX * PILE.size()
	smm.visible_instance_count = 0
	_stash_mm.multimesh = smm
	var pile_mat := StandardMaterial3D.new()
	pile_mat.vertex_color_use_as_albedo = true
	pile_mat.roughness = 0.5
	pile_mat.metallic = 0.3
	_stash_mm.material_override = pile_mat
	_stash_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stash_mm)
	_ring_mat = _glow_mat(Color(1.0, 0.86, 0.3, 0.7))
	_splat_mat = _glow_mat(Color(1.0, 1.0, 0.98, 0.9))
	for i in 6:
		_springs.append([_spring_pad(), 0.0, -99.0])
	for i in 6:
		_rings.append([_flat(TorusMesh.new(), _ring_mat), -99.0])
	for i in 6:
		_splats.append([_flat(CylinderMesh.new(), _splat_mat), -99.0])
	var shell_mat := PaperKit.mat(Color(0.82, 0.83, 0.88), PaperKit.FOIL, false, 1.0)
	for i in 24:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.04, 0.02, 0.09)
		mi.mesh = b
		mi.material_override = shell_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_shells.append([mi, Vector3.ZERO, -99.0])


static func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _flat(mesh: PrimitiveMesh, mat: Material) -> MeshInstance3D:
	if mesh is TorusMesh:
		(mesh as TorusMesh).inner_radius = 0.42
		(mesh as TorusMesh).outer_radius = 0.5
		(mesh as TorusMesh).rings = 24
		(mesh as TorusMesh).ring_segments = 4
	elif mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = 0.5
		(mesh as CylinderMesh).bottom_radius = 0.5
		(mesh as CylinderMesh).height = 0.01
		(mesh as CylinderMesh).radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat.duplicate()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _spring_pad() -> MeshInstance3D:
	## The spring's kraft top pad with its red target, lifted off the model
	## for the squash and the boing (the chunk mesh's pad hides under it).
	var v := PackedVector3Array()
	var c := PackedColorArray()
	ChunkMesher._box(v, c, Vector3(-0.46, -0.08, -0.46), Vector3(0.46, 0.09, 0.46), GizmoModels.KRAFT)
	ChunkMesher._box(v, c, Vector3(-0.34, 0.09, -0.34), Vector3(0.34, 0.1, 0.34), GizmoModels.TARGET)
	ChunkMesher._box(v, c, Vector3(-0.27, 0.1, -0.27), Vector3(0.27, 0.105, 0.27), GizmoModels.KRAFT)
	ChunkMesher._box(v, c, Vector3(-0.07, 0.105, -0.07), Vector3(0.07, 0.11, 0.07), GizmoModels.TARGET)
	var mesh := ArrayMesh.new()
	ChunkMesher._commit(mesh, v, c, PaperKit.vertex_mat(PaperKit.AUTO, 2.0))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


static func warm() -> Array:
	## One of each material, for GameSession._warm_shaders.
	var out: Array = []
	for mat: Material in [_glow_mat(Color(1.0, 0.86, 0.3, 0.7)), PaperKit.mat(Color(0.82, 0.83, 0.88), PaperKit.FOIL, false, 1.0)]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * 0.1
		mi.mesh = b
		mi.material_override = mat
		out.append(mi)
	return out


static func scale_pitch(n: int) -> float:
	## The n-th note (1 = the root) of the Express marimba: up a major scale.
	var i := clampi(n - 1, 0, MAJOR.size() - 1)
	return pow(2.0, float(MAJOR[i]) / 12.0)


static func spring_squash(k: float) -> Vector2:
	## (pad height offset, vertical scale) at k = 0..1 of the spring's pop:
	## a dip (anticipation), a stretch upward (pop), a damped wobble (settle).
	if k < 0.15:
		var a := k / 0.15
		return Vector2(-0.1 * a, 1.0 - 0.35 * a)
	var u := (k - 0.15) / 0.85
	var wob := exp(-4.5 * u) * cos(u * TAU * 2.2)
	return Vector2(0.16 * wob, 1.0 + 0.35 * wob)


func _free(pool: Array) -> Array:
	var best: Array = pool[0]
	for e: Array in pool:
		if float(e[e.size() - 1]) < float(best[best.size() - 1]):
			best = e
	return best


func on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	var fancy := Graphics.fx() >= 1.0 and VisualSwitches.on("fx")
	match kind:
		"belt_snap":
			view._sound("belt_snap", pos + Vector3(0.5, 0.1, 0.5), 1.0, -2.0)
			if data is Array:
				# a cell that is glowing (or just did) is left alone: belts laid one after
				# another light themselves, never the whole line again and again
				var i := 0
				for cell: Variant in data:
					var at := Vector3(cell as Vector3i) if cell is Vector3i else (cell as Vector3)
					if _ripples.size() >= RIPPLE_MAX:
						break
					if _t - float(_ripple_lit.get(at, -99.0)) < RIPPLE_GAP:
						continue
					_ripple_lit[at] = _t
					_ripples.append([at, _t + i * RIPPLE_STEP])
					i += 1
		"spring":
			view._sound("boing", pos, randf_range(0.95, 1.08), -2.0)
			# the pop-up pad belongs to a floor spring (wall springs, angle springs and
			# a bouncing wheel make the same sound and have no flat pad)
			var cell := Vector3i((pos - Vector3(0, 0.1, 0)).floor())
			if view.m != null and view.m.world.get_cell(cell) == Blocks.SPRING:
				var e := _free(_springs)
				(e[0] as MeshInstance3D).position = Vector3(cell) + Vector3(0.5, 0.92, 0.5)
				e[1] = float(cell.y) + 0.92
				e[2] = _t
		"trap":
			view._sound("trap_clack", pos, 1.0, 0.0)
		"squeak":
			var e := _free(_rings)
			(e[0] as MeshInstance3D).position = Vector3(pos.x, floorf(pos.y) + 0.12, pos.z)
			e[1] = _t
		"decoy":
			var who := view._nearest_rat(pos + Vector3(0.5, 0.5, 0.5))
			if who != null and who.position.distance_to(pos + Vector3(0.5, 0.5, 0.5)) < 3.0:
				var sp := who.get_node_or_null("Sprite") as RatSprite
				if sp != null:
					_blush[sp] = _t
		"paperweight_hit":
			if data is String and data == "rat":
				view._sound("thud_squish", pos, 1.0, 2.0)
				var who := view._nearest_rat(pos)
				if who != null and who.get_node_or_null("Sprite") is RatSprite:
					(who.get_node("Sprite") as RatSprite).flatten(0.6)
		"whiteout":
			view._sound("splat", pos, 1.0, 0.0)
			var e := _free(_splats)
			var mi := e[0] as MeshInstance3D
			mi.position = Vector3(pos.x, floorf(pos.y) + 0.03, pos.z)
			mi.scale = Vector3(1.6, 1.0, 1.6)
			e[1] = _t
		"mm_shot":
			view._sound("shell_tink", pos, randf_range(0.9, 1.15), -10.0)
			if fancy:
				for n in 2:
					var e := _free(_shells)
					var mi := e[0] as MeshInstance3D
					mi.position = pos + Vector3(0, 0.15, 0)
					mi.visible = true
					e[1] = Vector3(randf_range(-1.2, 1.2), randf_range(2.0, 3.0), randf_range(-1.2, 1.2))
					e[2] = _t
		"cannon":
			view._sound("cannon_fuse", pos, 1.3, -8.0)
		"barrel_in":
			view._sound("cannon_load", pos, 1.0, -2.0)
		"express":
			var n := int(data) if data is int else 1
			view._sound("marimba", pos, scale_pitch(n), -2.0, 0.4)
		"express_bank":
			var info: Dictionary = data if data is Dictionary else {}
			if int(info.get("tier", 0)) == CheeseExpress.Tier.RUBE:
				Sfx.play("desk_bell", -2.0, 1.0, 0.0)
				if fancy:
					var spot := CheeseExpress.base_spot(clampi(int(info.get("team", 0)), 0, 1)) + Vector3(0, 2.5, 0)
					view._burst(spot, Color(1.0, 0.84, 0.3), 18, 7.0)


func _process(delta: float) -> void:
	_t += delta
	# the gold ripple: each cell lights, rises a hair and fades in turn
	var mm := _ripple_mm.multimesh
	var shown := 0
	var keep: Array = []
	for r: Array in _ripples:
		var age := _t - float(r[1])
		if age > RIPPLE_TIME:
			continue
		keep.append(r)
		if age < 0.0 or shown >= mm.instance_count:
			continue
		var k := age / RIPPLE_TIME
		var cell: Vector3 = r[0]
		mm.set_instance_transform(shown, Transform3D(Basis(), cell + Vector3(0.5, Blocks.BELT_H + 0.07 + 0.04 * sin(k * PI), 0.5)))
		mm.set_instance_color(shown, Color(1.0, 0.82, 0.3, 0.75 * sin(k * PI)))
		shown += 1
	_ripples = keep
	if keep.is_empty() and not _ripple_lit.is_empty():
		for at: Vector3 in _ripple_lit.keys():
			if _t - float(_ripple_lit[at]) >= RIPPLE_GAP:
				_ripple_lit.erase(at)
	mm.visible_instance_count = shown
	for e: Array in _springs:
		var mi := e[0] as MeshInstance3D
		var k := (_t - float(e[2])) / SPRING_TIME
		mi.visible = k >= 0.0 and k < 1.0
		if mi.visible:
			var sq := spring_squash(k)
			mi.position.y = float(e[1]) + sq.x
			mi.scale = Vector3(1.0 + (1.0 - sq.y) * 0.3, sq.y, 1.0 + (1.0 - sq.y) * 0.3)
	for e: Array in _rings:
		var mi := e[0] as MeshInstance3D
		var k := (_t - float(e[1])) / RING_TIME
		mi.visible = k >= 0.0 and k < 1.0
		if mi.visible:
			var s := 0.6 + 2.4 * (1.0 - pow(1.0 - k, 2.0))    # spreads quickly, then eases
			mi.scale = Vector3(s, 1.0, s)
			(mi.material_override as StandardMaterial3D).albedo_color.a = 0.6 * (1.0 - k)
	for e: Array in _splats:
		var mi := e[0] as MeshInstance3D
		var k := (_t - float(e[1])) / SPLAT_TIME
		mi.visible = k >= 0.0 and k < 1.0
		if mi.visible:
			(mi.material_override as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - k * k)
	for e: Array in _shells:
		var mi := e[0] as MeshInstance3D
		if not mi.visible:
			continue
		var age := _t - float(e[2])
		if age > 0.8:
			mi.visible = false
			continue
		var vel: Vector3 = e[1]
		vel.y -= 14.0 * delta
		e[1] = vel
		mi.position += vel * delta
		mi.rotation += Vector3(9.0, 6.0, 0.0) * delta
	for sp: Variant in _blush.keys():
		if not is_instance_valid(sp):
			_blush.erase(sp)
			continue
		var k := (_t - float(_blush[sp])) / BLUSH_TIME
		var rs := sp as RatSprite
		if k >= 1.0:
			rs.modulate = Color.WHITE
			_blush.erase(sp)
		else:
			rs.modulate = Color.WHITE.lerp(Color(0.62, 0.95, 0.45), sin(k * PI) * 0.8)
	_belt_hum(delta)
	_stash_fill(delta)


static func stash_level(scrap: int) -> int:
	## The Team Stash's look: 0 empty, 1 LOW, 2 MID, 3 FULL.
	if scrap <= 0:
		return 0
	if scrap < STASH_MID:
		return 1
	return 2 if scrap < STASH_FULL else 3


func _stash_fill(delta: float) -> void:
	## Your own team's stashes (never the enemy's: their pool is hidden) wear a
	## heap of brass scrap and tin gears on the lid: a couple of pieces when the
	## pool is LOW, a pile at MID, a tall heap when FULL. The blocks around you
	## are swept one layer a call (STASH_LAYERS calls a sweep, about half a
	## second), never all at once; nothing on Potato.
	stash_looked = 0
	_stash_t -= delta
	if _stash_t > 0.0:
		return
	_stash_t = 0.5 / STASH_LAYERS
	var mm := _stash_mm.multimesh
	var me := view.listener
	if me == null or view.m == null or Graphics.fx() < 1.0 or not VisualSwitches.on("fx"):
		mm.visible_instance_count = 0
		return
	var own := Blocks.STASH_BLUE if me.team == 0 else Blocks.STASH_RED
	if _stash_layer == 0:
		_stash_at = Vector3i(me.position.floor())
		_stash_found.clear()
	var y := _stash_at.y - STASH_LAYERS / 2 + _stash_layer
	for z in range(_stash_at.z - STASH_SCAN, _stash_at.z + STASH_SCAN + 1):
		for x in range(_stash_at.x - STASH_SCAN, _stash_at.x + STASH_SCAN + 1):
			stash_looked += 1
			if _stash_found.size() < STASH_MAX and view.m.world.get_block(x, y, z) == own and view.m.world.get_block(x, y + 1, z) == Blocks.AIR:
				_stash_found.append(Vector3i(x, y, z))
	_stash_layer += 1
	if _stash_layer < STASH_LAYERS:
		return
	_stash_layer = 0
	_stash_cells = _stash_found.duplicate()
	var bank: Dictionary = view.m.team_bank[me.team] if me.team < view.m.team_bank.size() else {}
	var n: int = [0, 2, 5, PILE.size()][stash_level(int(bank.get("scrap", 0)))]
	var shown := 0
	for c in _stash_cells:
		for i in n:
			var pp: Vector3 = PILE[i]
			var basis := Basis(Vector3.UP, pp.x * 7.0 + pp.z * 3.0)
			mm.set_instance_transform(shown, Transform3D(basis, Vector3(c) + Vector3(0.5 + pp.x, 1.04 + pp.y, 0.5 + pp.z)))
			mm.set_instance_color(shown, BRASS if i % 3 != 1 else TIN)
			shown += 1
	mm.visible_instance_count = shown


func _belt_hum(delta: float) -> void:
	## A soft wooden-roller hum near the closest loose thing riding a belt.
	_hum_t -= delta
	if _hum_t > 0.0 or view.m == null or view.listener == null:
		return
	_hum_t = 0.32
	var best := 99.0
	var at := Vector3.ZERO
	for p: Match.Pickup in view.m.pickups:
		var under := Vector3i((p.pos - Vector3(0, 0.2, 0)).floor())   # (the belt lies in the pickup's own cell)
		if not Blocks.is_conveyor(view.m.world.get_block(under.x, under.y, under.z)):
			continue
		var d := p.pos.distance_to(view.listener.position)
		if d < best:
			best = d
			at = p.pos
	if best < 14.0:
		view._sound("belt_roll", at, randf_range(0.95, 1.05), -10.0, 0.9)
