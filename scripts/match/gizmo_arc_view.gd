class_name GizmoArcView
extends Node3D
## Gizmo paths in rainbow chalk (GizmoArcs works them out; this draws them),
## as hand-drawn dashes: the same stripes as the Menagerie's routes (ChalkView),
## in rainbow so the colour shows which way things go.
##
## - While you place a gizmo that moves things, its path is drawn bright and
##   thick from the aimed spot (`preview`, set every frame by
##   PlayerController._update_tool_visuals). (A cannon you're aiming already
##   shows its flight as dots: ContraptionView.)
## - With the paths on (R, or hold Back on a controller; Settings > Show gizmo
##   paths: Config "gizmo_paths"), every placed gizmo within RANGE blocks gets
##   a softer, thinner path: at most MAX_PATHS, nearest first. Your team's
##   printers (teleporters) get a dashed link from entrance to exit.
##
## Each game draws its own from the world it has, so nothing goes over the
## network. A path is worked out once and kept until a block changes near it
## (at most PER_FRAME new ones a frame); cannons are looked at again every
## CANNON_EVERY s, as their aim moves. Two meshes in all, depth-tested: a path
## behind a wall stays hidden behind it.

const RANGE := 32.0
const MAX_PATHS := 64
const PER_FRAME := 1         # (about 1-2 ms each: the 64 nearest fill in within a second)
const PICK_EVERY := 0.5       # s between choosing which gizmos are near enough
const CANNON_EVERY := 0.5
const BUILD_EVERY := 0.15     # s between redraws while the paths near you are still being worked out
const NEAR := 8.0             # blocks from the preview's way within which a changed block has it worked out again (a hand reaches this far)
const RESCAN_EVERY := 10.0    # s between full re-reads of the world (a safety net: block_changed keeps it current)
const WIDE := 0.3             # stroke width while placing
const THIN := 0.2             # stroke width for placed gizmos
const DASH := 0.5             # chalk dashes, as on the Menagerie's routes (ChalkView)
const GAP := 0.3
const STRONG := 0.95
const SOFT := 0.65
const CHEESE_COL := Color(1.0, 0.8, 0.22)

static var preview: Dictionary = {}   # {"cell": Vector3i, "block": int}; {} for none
## A moving gizmo is in hand (PlayerController sets it every frame): the
## placed gizmos near you show their paths as if the paths were on, so you see
## where the last one drops cheese, which is where the next one goes. They
## stay for BUILD_LINGER s after it leaves your hand (no flicker as you flip).
static var building := false
const BUILD_LINGER := 3.0
## The contraption the gizmo in hand (or the pinned ghost) would start:
## GizmoArcs.chain, followed on through every gizmo it reaches. The team whose
## base a cheese would end up in (-1: none, or not worked out yet); the
## context card says so. Worked out once the aim rests CHAIN_WAIT s.
static var chain_home := -1
const CHAIN_WAIT := 0.2
const OWN_COLOUR := Vector2(2.0, 0.5)   # (UV2 for the chalk shader: "use the vertex colour", here gold)

var m: Match
var view: MatchView
var cells: Dictionary = {}     # every mover block in the world: Vector3i -> true
var paths: Dictionary = {}     # Vector3i -> GizmoArcs.path_for result + "box": AABB
var shown: Array = []          # the cells drawn now (nearest first)
var strokes := 0               # chalk dashes drawn so far (tests)

var _placed: MeshInstance3D
var _live: MeshInstance3D
var _mat: ShaderMaterial
var _dirty: Dictionary = {}    # cell -> true: work its path out again
var _mesh_dirty := false
var _pick_t := 0.0
var _cannon_t := 0.0
var _scan_t := 0.0
var _scan_left: Array = []     # block ids still to look for (see _rescan_a_bit), and what's been found
var _scan_found: Dictionary = {}
var _build_t := 0.0
var _live_key := ""
var _was_on := false
var _linger := 0.0             # s the placed paths stay after a moving gizmo leaves your hand
var _live_res: Dictionary = {} # the hover preview's own path (redrawn with its chain)
var _chain_t := -1.0           # s until the hover preview's chain is worked out (-1: done / none)
var chain_runs := 0            # chains worked out so far (tests)
var _edits := 0                # blocks changed so far in or beside the preview's way (it's worked out again)
var _near := AABB()            # round everything the preview passes
var _cannons: Array = []       # [path dict, ...] for the cannons in range
var _cannon_cache: Dictionary = {}   # machine uid -> [its aim and the world's edit count, its path]
var _teles: Array = []
# the pinned ghost (PlayerController.pin): a see-through gizmo, a ghost cheese
# looping through it every Config.GHOST_LOOP s, gold cheese path with chevrons,
# a blue rat path and a gold landing square. One of each node, reused.
const PIN_GOLD := Color(1.0, 0.78, 0.12)
const PIN_BLUE := Color(0.36, 0.62, 1.0)
const PIN_CHEVRON_EVERY := 0.9   # blocks between >>> marks on the cheese path
var _pin_lines: MeshInstance3D
var _pin_gizmo: MeshInstance3D
var _pin_cheese: MeshInstance3D
var _pin_key := ""
var _pin_run := PackedVector3Array()   # the ghost cheese's loop: in, onto the gizmo, out
var _pin_len := PackedFloat32Array()   # distance along _pin_run to each point
var _pin_hit := 0.0                    # share of the loop at which it reaches the gizmo
var _pin_t := 0.0
var _pin_pump := 0.0                   # >0: the gizmo is mid-actuation (s left)
var pin_loops := 0                     # loops played (tests)
var _pin_secs := 1.5                    # one loop: GHOST_LOOP, longer in step with a run on through a whole contraption
static var _ghost_meshes: Dictionary = {}
## The hover ghost: the gizmo in hand, see-through, where and which way a
## click would build it right now (PlayerController._hover_ghost sets it
## every frame): {"cell": Vector3i, "block": int, "ok": bool, "lift": float}.
static var hover: Dictionary = {}
const HOVER_BAD := Color(1.0, 0.5, 0.45)   # (it can't go, or would do nothing, here)
var _hover_gizmo: MeshInstance3D
var _hover_top: MeshInstance3D   # (a siege machine's turret / jib / body: it turns with your view)
var _hover_key := ""


static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/rainbow_chalk.gdshader") as Shader
	mat.set_shader_parameter("drift", 0.1 if Graphics.trails() else 0.0)   # (still on Potato)
	return mat


func _ready() -> void:
	_mat = material()
	_placed = MeshInstance3D.new()
	_placed.name = "Placed paths"
	_live = MeshInstance3D.new()
	_live.name = "Preview path"
	for mi: MeshInstance3D in [_placed, _live]:
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
	m.world.block_changed.connect(_on_block_changed)
	m.world_replaced.connect(_on_new_world)
	m.rulez_applied.connect(_on_rulez)
	_pin_lines = MeshInstance3D.new()
	_pin_lines.name = "Pinned ghost path"
	_pin_lines.material_override = pin_material(1.0)
	_pin_gizmo = MeshInstance3D.new()
	_pin_gizmo.name = "Pinned ghost gizmo"
	_pin_gizmo.material_override = pin_material(0.45)
	_pin_cheese = MeshInstance3D.new()
	_pin_cheese.name = "Ghost cheese"
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.3
	ball.radial_segments = 8
	ball.rings = 4
	_pin_cheese.mesh = ball
	_pin_cheese.material_override = pin_material(0.75, PIN_GOLD)
	_hover_gizmo = MeshInstance3D.new()
	_hover_gizmo.name = "Hover ghost gizmo"
	_hover_gizmo.material_override = pin_material(Config.GHOST_HOVER_ALPHA)
	_hover_top = MeshInstance3D.new()
	_hover_top.name = "Hover ghost machine top"
	_hover_top.material_override = _hover_gizmo.material_override
	for mi: MeshInstance3D in [_pin_lines, _pin_gizmo, _pin_cheese, _hover_gizmo, _hover_top]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.visible = false
		add_child(mi)


static func pin_material(alpha: float, tint := Color.WHITE) -> StandardMaterial3D:
	## Flat, unlit, see-through and depth-tested (hidden by terrain in front
	## of it): the pinned ghost's chalk, gizmo and cheese. Vertex colours carry
	## the gold / blue; `tint` and `alpha` multiply them.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(tint, alpha)
	return mat


func _exit_tree() -> void:
	preview = {}
	hover = {}
	building = false
	chain_home = -1


static func on() -> bool:
	return bool(Config.get_value("gizmo_paths"))


func showing() -> bool:
	## The placed gizmos' paths are drawn: turned on, or a moving gizmo in hand
	## (and for a moment after).
	return on() or building or _linger > 0.0


func _team() -> int:
	return view.ctl.rat.team if view != null and view.ctl != null and view.ctl.rat != null else 0


func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam != null else Vector3(VoxelWorld.SX * 0.5, 30, VoxelWorld.SZ * 0.5)


func _process(dt: float) -> void:
	_linger = BUILD_LINGER if building else maxf(0.0, _linger - dt)
	_draw_preview()
	if _chain_t > 0.0:
		_chain_t -= dt
		if _chain_t <= 0.0:
			_chain_live()
	_draw_hover()
	_animate_pin(dt)
	var is_on := showing()
	if is_on != _was_on:
		_was_on = is_on
		if is_on:
			rescan()
		_placed.visible = is_on
		if not is_on:
			paths.clear()
			shown.clear()
			_cannons.clear()
			_cannon_cache.clear()
			_teles.clear()
			_placed.mesh = null
	if not is_on:
		return
	_rescan_a_bit(dt)
	_pick_t -= dt
	if _pick_t <= 0.0:
		_pick_t = PICK_EVERY
		_pick()
	_cannon_t -= dt
	if _cannon_t <= 0.0:
		_cannon_t = CANNON_EVERY
		_refresh_cannons_and_printers()
	var done := 0
	for c: Vector3i in shown:
		if done >= PER_FRAME:
			break
		if not cells.has(c) or (paths.has(c) and not _dirty.has(c)):
			continue
		_work_out(c)
		done += 1
	_build_t -= dt
	if _mesh_dirty and (done == 0 or _build_t <= 0.0):   # (still filling in: drawn every BUILD_EVERY s, not for each one)
		_mesh_dirty = false
		_build_t = BUILD_EVERY
		_placed.mesh = _build_placed()


# ---------------------------------------------------------------- the index

func rescan() -> void:
	## Every mover block in the world (the paths turned on; a world that arrived whole).
	_scan_t = 0.0
	_scan_left.clear()
	cells.clear()
	for id: int in _mover_ids():
		_find_all(id, cells)
	_keep_real_paths()
	_pick()


static func _mover_ids() -> Array:
	return range(1, Blocks.COLOR.size()).filter(GizmoArcs.is_mover)


func _rescan_a_bit(dt: float) -> void:
	## The same every RESCAN_EVERY s, one kind of block a frame (all at once
	## stalls the frame). Started over if a gizmo goes up or down meanwhile.
	_scan_t += dt
	if _scan_t < RESCAN_EVERY:
		return
	if _scan_left.is_empty():
		_scan_left = _mover_ids()
		_scan_found = {}
	_find_all(int(_scan_left.pop_back()), _scan_found)
	if _scan_left.is_empty():
		_scan_t = 0.0
		cells = _scan_found
		_keep_real_paths()


func _find_all(id: int, into: Dictionary) -> void:
	var data := m.world.data
	var i := data.find(id)
	while i >= 0:
		var x := i % VoxelWorld.SX
		var rest := i / VoxelWorld.SX
		var c := Vector3i(x, rest / VoxelWorld.SZ, rest % VoxelWorld.SZ)
		if not Blocks.is_conveyor(id) or _belt_head(c):
			into[c] = true
		i = data.find(id, i + 1)


func _keep_real_paths() -> void:
	for c: Vector3i in paths.keys():
		if not cells.has(c):
			paths.erase(c)


func _belt_head(c: Vector3i) -> bool:
	## A belt line is drawn once, from its first cell (no belt feeds into it).
	for side: Vector3i in Blocks.SIDES:
		var id := m.world.get_cell(c - side)
		if Blocks.is_conveyor(id) and Vector3i(Blocks.conveyor_dir(id)) == side:
			return false
	return true


func _on_new_world() -> void:
	_edits += 1
	paths.clear()
	_cannon_cache.clear()
	if showing():
		rescan()


func _on_rulez() -> void:
	## Gravity or Spring Power may have changed: every path is worked out again.
	for c: Vector3i in cells:
		_dirty[c] = true
	_cannon_cache.clear()
	_edits += 1


func _on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	var p := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	if _near.has_point(p):
		_edits += 1
	for uid: int in _cannon_cache:
		if (_cannon_cache[uid][2] as AABB).has_point(p):
			_cannon_cache[uid][0] = ""
	if not showing():
		return
	var was := GizmoArcs.is_mover(old_id)
	var now := GizmoArcs.is_mover(new_id)
	if was or now:
		_scan_left.clear()
	if was and not now:
		cells.erase(cell)
		paths.erase(cell)
		_mesh_dirty = true
	if now:
		if not Blocks.is_conveyor(new_id) or _belt_head(cell):
			cells[cell] = true
			_dirty[cell] = true
	if Blocks.is_conveyor(old_id) or Blocks.is_conveyor(new_id):
		# a belt laid or lifted can make or end a line: its neighbours' heads change
		for side: Vector3i in Blocks.SIDES:
			var n := cell + side
			if Blocks.is_conveyor(m.world.get_cell(n)):
				if _belt_head(n):
					cells[n] = true
				else:
					cells.erase(n)
					paths.erase(n)
				_dirty[n] = true
		_mesh_dirty = true
	# any path that runs through or beside this block may run differently now
	for c: Vector3i in paths:
		if (paths[c]["box"] as AABB).grow(1.5).has_point(p):
			_dirty[c] = true


func _pick() -> void:
	## The gizmos near enough to draw: nearest first, MAX_PATHS at most.
	var eye := _eye()
	var near: Array = []
	for c: Vector3i in cells:
		var d := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_squared_to(eye)
		if d <= RANGE * RANGE:
			near.append([d, c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var pick: Array = []
	for i in mini(near.size(), MAX_PATHS):
		pick.append(near[i][1])
	if pick != shown:
		shown = pick
		_mesh_dirty = true


func _work_out(c: Vector3i) -> void:
	_dirty.erase(c)
	var res := GizmoArcs.path_for(m, c, _team())
	if res.is_empty():
		res = {"lines": [], "cheese": null}   # (kept as "goes nowhere", or it would be worked out again every frame and hold up the rest)
	res["box"] = box_of(AABB(Vector3(c), Vector3.ONE), res["lines"])
	paths[c] = res
	_mesh_dirty = true


static func box_of(box: AABB, lines: Array) -> AABB:
	for line: PackedVector3Array in lines:
		for q: Vector3 in line:
			box = box.expand(q)
	return box


func _refresh_cannons_and_printers() -> void:
	## A cannon's flight is worked out again only when its aim (or a block
	## near its flight) has changed, and one cannon per look at most (a long
	## flight costs a few ms); the rest keep last time's until the next look.
	var eye := _eye()
	var keep: Dictionary = {}
	var worked := false
	for mc: SiegeSystem.Machine in m.siege.machines.values():
		if mc.kind != Blocks.CANNON or Vector3(mc.cell).distance_to(eye) > RANGE:
			continue
		var key := "%.2f:%.2f" % [mc.yaw, mc.pitch]
		var had: Array = _cannon_cache.get(mc.uid, [])
		if not had.is_empty() and (had[0] == key or worked):
			keep[mc.uid] = had
			continue
		if had.is_empty() and worked:
			continue
		var path := GizmoArcs.cannon_path(m, mc, _team())
		keep[mc.uid] = [key, path, box_of(AABB(Vector3(mc.cell), Vector3.ONE), path.get("lines", [])).grow(NEAR)]
		worked = true
	_cannon_cache = keep
	var cannons: Array = []
	for uid: int in keep:
		cannons.append(keep[uid][1])
	var teles := GizmoArcs.tele_paths(m, _team())
	if worked or cannons.size() != _cannons.size() or teles != _teles:
		_mesh_dirty = true
	_cannons = cannons
	_teles = teles


# ---------------------------------------------------------------- the preview

func _draw_preview() -> void:
	var pinned := bool(preview.get("pinned", false))
	if not pinned and _pin_key != "":
		_pin_key = ""
		chain_home = -1
		for mi: MeshInstance3D in [_pin_lines, _pin_gizmo, _pin_cheese]:
			mi.visible = false
	if pinned:
		if _live_key != "":
			_live_key = ""
			_live.mesh = null
			_chain_t = -1.0
		_draw_pinned()
		return
	if preview.is_empty():
		if _live_key != "":
			_live_key = ""
			_live.mesh = null
			_chain_t = -1.0
			chain_home = -1
		return
	# worked out again only when the aim moves to another cell or way (or the world changes there)
	var key := "%s:%d:%d" % [preview["cell"], int(preview["block"]), _edits]
	if key == _live_key:
		return
	var res := GizmoArcs.preview(m, Vector3i(preview["cell"]), int(preview["block"]), _team())
	_live_key = key
	_live_res = res
	_near = box_of(AABB(Vector3(preview["cell"]), Vector3.ONE), res.get("lines", [])).grow(NEAR)
	chain_home = -1
	_chain_t = CHAIN_WAIT   # (the whole contraption once the aim rests: a long chain costs a few ms)
	_live.mesh = _live_mesh({})


func _live_mesh(chain: Dictionary) -> ArrayMesh:
	## The hover preview: the gizmo's own path, bright; then, once worked out,
	## the cheese's run on through the rest of the contraption in gold, with a
	## gold ring where it gets home.
	var st := _begin()
	if not _live_res.is_empty():
		_add_path(st, _live_res, WIDE, STRONG)
	_add_chain(st, chain)
	return _end(st)


func _chain_live() -> void:
	## The hover preview's whole contraption, once the aim has rested on it.
	_chain_t = -1.0
	if preview.is_empty() or bool(preview.get("pinned", false)):
		return
	var chain := GizmoArcs.chain(m, Vector3i(preview["cell"]), int(preview["block"]), _team())
	chain_runs += 1
	chain_home = int(chain["home"])
	_near = _near.merge(box_of(AABB(Vector3(preview["cell"]), Vector3.ONE), [chain["first"]] + Array(chain["lines"])).grow(NEAR))
	_live.mesh = _live_mesh(chain)


func _add_chain(st: SurfaceTool, chain: Dictionary) -> void:
	## The later gizmos' cheese runs (gold bands, >>> marks) and a solid gold
	## ring where the cheese gets into a base.
	if chain.is_empty():
		return
	for line: PackedVector3Array in chain["lines"]:
		if line.size() < 2:
			continue
		var raised := PackedVector3Array()
		for p: Vector3 in line:
			raised.append(p + Vector3(0, 0.15, 0))
		_band(st, raised, 0.1, Color(PIN_GOLD, 0.7), OWN_COLOUR)   # (OWN_COLOUR: gold in the chalk too)
		_chevrons(st, raised, OWN_COLOUR)
	if int(chain["home"]) >= 0 and chain["end"] != null:
		_ring(st, Vector3(chain["end"]) + Vector3(0, 0.08, 0), 0.45, 0.12, Color(PIN_GOLD, 0.95), false)


func _draw_hover() -> void:
	## The gizmo in hand as a see-through model in the cell it would fill,
	## turned the way it would face. Touched only when the aim changes.
	if hover.is_empty():
		if _hover_key != "":
			_hover_key = ""
			_hover_gizmo.visible = false
			_hover_top.visible = false
		return
	var cell: Vector3i = hover["cell"]
	var block := int(hover["block"])
	var ok := bool(hover.get("ok", true))
	_hover_top.rotation.y = float(hover.get("yaw", 0.0))   # (follows your view every frame)
	var key := "%s:%d:%s" % [cell, block, ok]
	if key == _hover_key:
		return
	_hover_top.visible = is_machine(block)
	if _hover_top.visible:
		_hover_top.mesh = ghost_top(block, _team())
		_hover_top.position = Vector3(cell) + machine_pivot(block)
	_hover_key = key
	_hover_gizmo.mesh = ghost_mesh(block, _team())
	_hover_gizmo.position = Vector3(cell) + Vector3(0.5, float(hover.get("lift", 0.0)), 0.5)
	(_hover_gizmo.material_override as StandardMaterial3D).albedo_color = Color(Color.WHITE if ok else HOVER_BAD, Config.GHOST_HOVER_ALPHA)
	_hover_gizmo.visible = true


func _draw_pinned() -> void:
	## Built again only when the ghost moves or turns, or the world changes.
	var cell: Vector3i = preview["cell"]
	var block := int(preview["block"])
	var key := "%s:%d:%d" % [cell, block, _edits]
	if key == _pin_key:
		return
	var restart := _pin_key == "" or not _pin_key.begins_with(str(cell))
	_pin_key = key
	var team := _team()
	var res := GizmoArcs.preview(m, cell, block, team)
	var out := GizmoArcs.ghost_cheese_preview(m, cell, block, team)
	var inc: PackedVector3Array = preview.get("incoming", PackedVector3Array())
	var chain := GizmoArcs.chain(m, cell, block, team)
	chain_runs += 1
	chain_home = int(chain["home"])
	_near = box_of(box_of(AABB(Vector3(cell), Vector3.ONE), res.get("lines", [])), [out, inc] + Array(chain["lines"])).grow(NEAR)
	_pin_lines.mesh = _build_pin(res, out, inc, chain)
	_pin_lines.visible = _pin_lines.mesh != null
	_pin_gizmo.mesh = ghost_mesh(block)
	_pin_gizmo.position = Vector3(cell) + Vector3(0.5, 0.0, 0.5)
	_pin_gizmo.visible = true
	# the ghost cheese's loop: down the incoming path (or a short drop from
	# above), onto the gizmo, then out along where a cheese would go
	var top := Vector3(cell) + Vector3(0.5, 1.15, 0.5)
	var run := PackedVector3Array()
	if inc.size() >= 2:
		run.append_array(inc)
	else:
		run.append(top + Vector3(0, 1.3, 0))
	run.append(top)
	var hit_i := run.size() - 1
	for p: Vector3 in out:
		run.append(p + Vector3(0, 0.15, 0))
	var own_end := run.size() - 1   # (the loop through this gizmo alone ends here)
	for line: PackedVector3Array in chain["lines"]:
		for p: Vector3 in line:
			run.append(p + Vector3(0, 0.15, 0))   # (on through the rest of the contraption)
	_pin_run = run
	_pin_len = PackedFloat32Array([0.0])
	for i in range(1, run.size()):
		_pin_len.append(_pin_len[i - 1] + run[i].distance_to(run[i - 1]))
	var total := maxf(_pin_len[_pin_len.size() - 1], 0.001)
	_pin_hit = _pin_len[hit_i] / total
	# (on through a contraption the loop takes longer, at the pace of the gizmo's own run, not a faster cheese)
	_pin_secs = Config.GHOST_LOOP * maxf(1.0, total / maxf(_pin_len[own_end], 0.001))
	if restart:
		_pin_t = 0.0


func _animate_pin(dt: float) -> void:
	## One run every Config.GHOST_LOOP s at an even pace along the loop; it
	## fades in and out at the ends (well under 1 Hz) and the gizmo squashes
	## and pops as the cheese reaches it.
	if _pin_key == "" or _pin_run.size() < 2:
		_pin_cheese.visible = false
		return
	var was := _pin_t
	_pin_t += dt / _pin_secs
	if _pin_t >= 1.0:
		_pin_t = fmod(_pin_t, 1.0)
		was = 0.0
		pin_loops += 1
	if was < _pin_hit and _pin_t >= _pin_hit:
		_pin_pump = 0.3
	var total := _pin_len[_pin_len.size() - 1]
	var d := _pin_t * total
	var i := 1
	while i < _pin_len.size() - 1 and _pin_len[i] < d:
		i += 1
	var seg := maxf(_pin_len[i] - _pin_len[i - 1], 0.0001)
	_pin_cheese.position = _pin_run[i - 1].lerp(_pin_run[i], clampf((d - _pin_len[i - 1]) / seg, 0.0, 1.0))
	var fade := clampf(minf(_pin_t, 1.0 - _pin_t) / 0.12, 0.0, 1.0)
	(_pin_cheese.material_override as StandardMaterial3D).albedo_color.a = 0.75 * fade
	_pin_cheese.visible = true
	# the actuation: squash on contact, pop up tall, settle (three beats in 0.3 s)
	var s := Vector3.ONE
	if _pin_pump > 0.0:
		_pin_pump = maxf(0.0, _pin_pump - dt)
		var k := 1.0 - _pin_pump / 0.3
		var y := 1.0 - 0.3 * sin(k * PI * 2.0) * (1.0 - k)
		s = Vector3(1.0 + (1.0 - y) * 0.5, y, 1.0 + (1.0 - y) * 0.5)
	_pin_gizmo.scale = s


static func _sentry_boxes(id: int) -> Array:
	## A sentry as plain boxes (MenagerieView._sentry_model, tier 1, squared
	## off): foot plate, tripod, post and the head that tells the three apart.
	## The barrel points -Z, as a new sentry's does.
	var kraft := GizmoModels.KRAFT
	var wood := GizmoModels.BALSA
	var metal := GizmoModels.STEEL
	var tape := GizmoModels.TAPE
	var out: Array = [[Vector3(0.07, 0.0, 0.07), Vector3(0.93, 0.1, 0.93), kraft]]
	for foot: Vector2 in [Vector2(0.76, 0.64), Vector2(0.28, 0.72), Vector2(0.46, 0.2)]:
		out.append([Vector3(foot.x - 0.07, 0.1, foot.y - 0.07), Vector3(foot.x + 0.07, 0.13, foot.y + 0.07), tape])
		var mid := (foot + Vector2(0.5, 0.5)) * 0.5
		out.append([Vector3(mid.x - 0.04, 0.1, mid.y - 0.04), Vector3(mid.x + 0.04, 0.52, mid.y + 0.04), wood])
	out.append([Vector3(0.4, 0.27, 0.4), Vector3(0.6, 0.57, 0.6), kraft])
	out.append([Vector3(0.39, 0.475, 0.39), Vector3(0.61, 0.525, 0.61), tape])
	var h := 0.66
	match id:
		Blocks.SENTRY_SCRAP:   # a tape dispenser: dark body, tape roll, one tin barrel
			out.append([Vector3(0.32, h - 0.13, 0.28), Vector3(0.68, h + 0.09, 0.72), Color(0.2, 0.2, 0.23)])
			out.append([Vector3(0.4, h - 0.02, 0.42), Vector3(0.6, h + 0.26, 0.7), tape])
			out.append([Vector3(0.35, h + 0.075, 0.285), Vector3(0.65, h + 0.125, 0.315), metal])
			out.append([Vector3(0.45, h - 0.05, 0.0), Vector3(0.55, h + 0.05, 0.3), metal])
		Blocks.SENTRY_STAPLER:   # a desk stapler: dark base, grey arm, red button
			out.append([Vector3(0.35, h - 0.11, 0.22), Vector3(0.65, h - 0.01, 0.78), Color(0.22, 0.22, 0.26)])
			out.append([Vector3(0.37, h + 0.02, 0.26), Vector3(0.63, h + 0.14, 0.78), metal])
			out.append([Vector3(0.43, h + 0.14, 0.53), Vector3(0.57, h + 0.2, 0.67), GizmoModels.TARGET])
			out.append([Vector3(0.42, h - 0.035, 0.2), Vector3(0.58, h - 0.005, 0.28), GizmoModels.CREAM])
		_:   # a glue bottle: white body, red label, orange nozzle
			out.append([Vector3(0.35, h - 0.12, 0.4), Vector3(0.65, h + 0.22, 0.7), GizmoModels.CREAM])
			out.append([Vector3(0.34, h - 0.01, 0.39), Vector3(0.66, h + 0.11, 0.71), GizmoModels.TARGET])
			out.append([Vector3(0.45, h - 0.05, 0.06), Vector3(0.55, h + 0.05, 0.42), Color(0.98, 0.55, 0.18)])
	return out


static func is_machine(id: int) -> bool:
	return id == Blocks.CANNON or id == Blocks.CRANE or id == Blocks.DOZER


static func machine_pivot(id: int) -> Vector3:
	## Where a siege machine's turning part sits in its cell (ContraptionView._build).
	match id:
		Blocks.CANNON: return Vector3(0.5, 0.46, 0.5)
		Blocks.CRANE: return Vector3(0.5, SiegeSystem.CRANE_MAST, 0.5)
	return Vector3(0.5, 0.0, 0.5)


static func _machine_boxes(id: int, team: int, top: bool) -> Array:
	## A siege machine as ContraptionView builds it at rest (MachineModels).
	## Not `top`: the part that stays put, in cell space (the cannon's deck,
	## the crane's base, the dozer's tracks). `top`: the part that turns to
	## face the way you look, about machine_pivot (turret and barrel, the
	## jib, the dozer's body and blade).
	var tc: Color = UiKit.TEAM[team]
	var out: Array = []
	var add := func(boxes: Array, at: Vector3) -> void:
		for b: Array in boxes:
			out.append([(b[0] as Vector3) + at, (b[1] as Vector3) + at, b[2]])
	match id:
		Blocks.CANNON:
			if top:
				add.call(MachineModels.cannon_turret(), Vector3.ZERO)
				add.call(MachineModels.cannon_barrel(), Vector3(0, 0.62, 0))
			else:
				add.call(MachineModels.cannon_deck(tc), Vector3.ZERO)
		Blocks.CRANE:
			if top:
				add.call(MachineModels.crane_jib(SiegeSystem.CRANE_REACH), Vector3.ZERO)
			else:
				add.call(MachineModels.crane_base(tc, SiegeSystem.CRANE_MAST), Vector3.ZERO)
		Blocks.DOZER:
			if top:
				add.call(MachineModels.dozer_body(tc), Vector3.ZERO)
				add.call(MachineModels.dozer_blade(), Vector3(0, 0, -0.5))
			else:
				add.call(MachineModels.dozer_tracks(), Vector3.ZERO)
	return out


static func _mesh_of(parts: Array, off: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	var col := PackedColorArray()
	for bx: Array in parts:
		ChunkMesher._box(v, col, off + (bx[0] as Vector3), off + (bx[1] as Vector3), bx[2])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new()
	if not v.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func ghost_top(id: int, team := 0) -> ArrayMesh:
	## A siege machine's turning part, centred on its pivot (cached per id and team).
	var cache_key := -(id * 2 + team) - 1
	if not _ghost_meshes.has(cache_key):
		_ghost_meshes[cache_key] = _mesh_of(_machine_boxes(id, team, true), Vector3.ZERO)
	return _ghost_meshes[cache_key]


static func ghost_mesh(id: int, team := 0) -> ArrayMesh:
	## The gizmo's own craft model (GizmoModels, the chunk mesher's boxes) as
	## one small mesh centred on x / z, cached per block id (and per team for
	## the siege machines, which wear a team colour).
	var machine := is_machine(id)
	var cache_key := id * 2 + (team if machine else 0)
	if _ghost_meshes.has(cache_key):
		return _ghost_meshes[cache_key]
	var parts: Array = GizmoModels.boxes(id)
	if machine:
		parts = _machine_boxes(id, team, false)   # (its turning part is ghost_top)
	elif id == Blocks.SENTRY_SCRAP or id == Blocks.SENTRY_GLUE or id == Blocks.SENTRY_STAPLER:
		parts = _sentry_boxes(id)
	elif id == Blocks.PIT_BLUE or id == Blocks.PIT_RED:
		# a turf lid with a small team pip (as the mesher draws it)
		parts = [[Vector3(0, 0.9, 0), Vector3(1, 1, 1), Blocks.COLOR[Blocks.GRASS]],
			[Vector3(0.44, 1.0, 0.44), Vector3(0.56, 1.02, 0.56), Blocks.COLOR[Blocks.BASE_BLUE if id == Blocks.PIT_BLUE else Blocks.BASE_RED]]]
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var off := Vector3(-0.5, 0.0, -0.5)
	if Blocks.is_conveyor(id):
		# the belt itself, with an ink arrow on top the way it runs
		var dir := Blocks.conveyor_dir(id)
		ChunkMesher._conveyor_belt(v, col, off, dir, 1.0)
		var side := Vector3(dir.z, 0, dir.x).abs()
		var y := Blocks.BELT_H + 0.02
		for bar: Array in [[-0.3, 0.02, 0.07], [0.02, 0.12, 0.26], [0.12, 0.22, 0.17], [0.22, 0.32, 0.08]]:
			var a: Vector3 = dir * float(bar[0]) - side * float(bar[2]) + Vector3(0, y, 0)
			var b: Vector3 = dir * float(bar[1]) + side * float(bar[2]) + Vector3(0, y + 0.02, 0)
			ChunkMesher._box(v, col, a.min(b), a.max(b), GizmoModels.INK)
	elif id == Blocks.LADDER:
		var wood: Color = Blocks.COLOR[id]
		for bx: Array in [[0.12, 0.44, 0.22, 0.56], [0.78, 0.44, 0.88, 0.56], [0.44, 0.12, 0.56, 0.22], [0.44, 0.78, 0.56, 0.88]]:
			ChunkMesher._box(v, col, off + Vector3(bx[0], 0, bx[1]), off + Vector3(bx[2], 1, bx[3]), wood)
		for r in 3:
			var ry := 0.18 + 0.32 * r
			ChunkMesher._box(v, col, off + Vector3(0.12, ry, 0.46), off + Vector3(0.88, ry + 0.08, 0.54), wood * 1.15)
			ChunkMesher._box(v, col, off + Vector3(0.46, ry, 0.12), off + Vector3(0.54, ry + 0.08, 0.88), wood * 1.15)
	elif parts.is_empty():
		ChunkMesher._box(v, col, off, off + Vector3.ONE, Blocks.COLOR[id])
	for bx: Array in parts:
		ChunkMesher._box(v, col, off + (bx[0] as Vector3), off + (bx[1] as Vector3), bx[2])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new()
	if not v.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_ghost_meshes[cache_key] = mesh
	return mesh


func _build_pin(res: Dictionary, out: PackedVector3Array, inc: PackedVector3Array, chain := {}) -> ArrayMesh:
	## Gold for the cheese (its incoming stretch fainter, >>> marks along it),
	## blue for the rat, a gold square on the face it lands on with a plumb line.
	var st := _begin()
	if not res.is_empty():
		for line: PackedVector3Array in res["lines"]:
			if line.size() >= 2:
				_band(st, line, 0.09, Color(PIN_BLUE, 0.5))
	if inc.size() >= 2:
		_band(st, inc, 0.1, Color(PIN_GOLD, 0.45))
	if out.size() >= 2:
		var raised := PackedVector3Array()
		for p: Vector3 in out:
			raised.append(p + Vector3(0, 0.15, 0))
		_band(st, raised, 0.13, Color(PIN_GOLD, 0.9))
		_chevrons(st, raised)
		var end := out[out.size() - 1]
		if m.world.solid_point(end - Vector3(0, 0.3, 0)):
			_stamp(st, end)
	_add_chain(st, chain)
	return _end(st)


func _band(st: SurfaceTool, line: PackedVector3Array, width: float, col: Color, uv2 := Vector2.ZERO) -> void:
	## Two crossed strips along the line, in one colour (reads from any side).
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		if a.distance_to(b) < 0.001:
			continue
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.2 else Vector3.RIGHT
		var up := side.cross(d).normalized()
		for w: Vector3 in [side * width * 0.5, up * width * 0.5]:
			_quad(st, a - w, b - w, b + w, a + w, Vector2.ZERO, Vector2.ONE, col, uv2)


func _chevrons(st: SurfaceTool, line: PackedVector3Array, uv2 := Vector2.ZERO) -> void:
	## A small > every PIN_CHEVRON_EVERY blocks, pointing the way it goes.
	var run := 0.0
	var next := PIN_CHEVRON_EVERY * 0.5
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var l := a.distance_to(b)
		while l > 0.001 and run + l >= next:
			var p := a.lerp(b, (next - run) / l)
			var d := (b - a) / l
			var side := d.cross(Vector3.UP)
			side = side.normalized() if side.length() > 0.2 else Vector3.RIGHT
			var tip := p + d * 0.12
			for s: float in [-1.0, 1.0]:
				var tail := p - d * 0.1 + side * 0.14 * s
				var w := (tip - tail).cross(d.cross(side)).normalized() * 0.03
				_quad(st, tail - w, tip - w, tip + w, tail + w, Vector2.ZERO, Vector2.ONE, Color(PIN_GOLD, 1.0), uv2)
			next += PIN_CHEVRON_EVERY
		run += l


func _stamp(st: SurfaceTool, at: Vector3) -> void:
	## The 1 x 1 gold square on the face the cheese lands on, and a thin
	## plumb line up from it (where to look for it from afar).
	var c := Vector3i((at + Vector3(0, 0.05, 0)).floor())
	var y := m.world.top_of(c + Vector3i.DOWN) + 0.02 if Blocks.SOLID[m.world.get_cell(c + Vector3i.DOWN)] == 1 else at.y + 0.02
	var lo := Vector3(c.x, y, c.z)
	var w := 0.07
	var gold := Color(PIN_GOLD, 0.95)
	var corners := [lo, lo + Vector3(1, 0, 0), lo + Vector3(1, 0, 1), lo + Vector3(0, 0, 1)]
	for k in 4:
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[(k + 1) % 4]
		var inward := ((lo + Vector3(0.5, 0, 0.5)) - (a + b) * 0.5).normalized() * w
		_quad(st, a, b, b + inward, a + inward, Vector2.ZERO, Vector2.ONE, gold, Vector2.ZERO)
	var mid := lo + Vector3(0.5, 0, 0.5)
	for s: Vector3 in [Vector3(0.015, 0, 0), Vector3(0, 0, 0.015)]:
		_quad(st, mid - s, mid + s, mid + s + Vector3(0, 1.4, 0), mid - s + Vector3(0, 1.4, 0),
			Vector2.ZERO, Vector2.ONE, Color(PIN_GOLD, 0.45), Vector2.ZERO)


# ---------------------------------------------------------------- the mesh

func _build_placed() -> ArrayMesh:
	var all: Array = []
	for c: Vector3i in shown:
		if paths.has(c):
			all.append(paths[c])
	all.append_array(_cannons)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	for res: Dictionary in all:
		if not res.has("ink"):   # (each path's strokes are drawn once, and kept with it)
			var st := _begin()
			_add_path(st, res, THIN, SOFT)
			res["ink"] = st.commit_to_arrays()
		_append(res["ink"], verts, cols, uvs, uv2s)
	if not _teles.is_empty():
		var st := _begin()
		for pair: Array in _teles:
			_dashed(st, pair[0], pair[1], THIN, SOFT)
		_append(st.commit_to_arrays(), verts, cols, uvs, uv2s)
	if verts.is_empty():
		return null   # (nothing to draw)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _append(ink: Array, verts: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array) -> void:
	if not ink[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return   # (a path with no strokes)
	verts.append_array(ink[Mesh.ARRAY_VERTEX])
	cols.append_array(ink[Mesh.ARRAY_COLOR])
	uvs.append_array(ink[Mesh.ARRAY_TEX_UV])
	uv2s.append_array(ink[Mesh.ARRAY_TEX_UV2])


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _end(st: SurfaceTool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arr := st.commit_to_arrays()
	var verts: Variant = arr[Mesh.ARRAY_VERTEX]
	if not verts is PackedVector3Array or (verts as PackedVector3Array).is_empty():
		return null   # (nothing to draw)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _add_path(st: SurfaceTool, res: Dictionary, width: float, alpha: float) -> void:
	var lines: Array = res["lines"]
	for li in lines.size():
		var line: PackedVector3Array = lines[li]
		if line.size() < 2:
			continue
		_ribbon(st, line, width, alpha, float(li) * 0.37 + 0.1)
		if bool(res.get("end", false)) and li == 0:
			_ring(st, line[line.size() - 1], 0.32, width, Color(1, 1, 1, alpha), false)
	if res.get("cheese") != null:
		_ring(st, res["cheese"] as Vector3 + Vector3(0, 0.05, 0), 0.16, 0.16, Color(CHEESE_COL, alpha), true)


func _ribbon(st: SurfaceTool, line: PackedVector3Array, width: float, alpha: float, seed: float) -> void:
	## Hand-drawn chalk dashes along the line, like the Menagerie's routes
	## (ChalkView): DASH long with GAP between, each a little askew and of
	## its own width. Each dash is two crossed strips (a flat one and an
	## upright one), so an arc through the air reads from any side. The
	## rainbow runs 0 -> 1 along the whole path. The wobble comes from the
	## dash's number, not a random source: the same path always draws the same.
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	if total < 0.05:
		return
	var run := 0.0
	var left := 0.0          # distance into the current dash or gap
	var inked := true
	var n := 0               # dashes so far
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var seg := b - a
		var l := seg.length()
		if l < 0.001:
			continue
		var d := seg / l
		var t := 0.0
		while t < l - 0.0001:
			var want := DASH if inked else GAP
			var step := minf(want - left, l - t)
			if inked:
				_stroke(st, a + d * t, a + d * (t + step), d, width, alpha, (run + t + step * 0.5) / total, seed + float(n) * 0.173)
			t += step
			left += step
			if left >= want - 0.0001:
				left = 0.0
				if inked:
					n += 1
				inked = not inked
		run += l


static func wobble(k: float) -> float:
	## A steady 0..1 number for stroke number `k` (the GLSL-style sine hash).
	return fposmod(sin(k * 127.1 + 31.7) * 43758.5453, 1.0)


func _stroke(st: SurfaceTool, a: Vector3, b: Vector3, d: Vector3, width: float, alpha: float, u: float, seed: float) -> void:
	## One chalk dash from a to b: slightly askew, its width its own.
	var side := d.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.2 else Vector3.RIGHT
	var up := side.cross(d).normalized()
	var w := width * 0.5 * lerpf(0.82, 1.18, wobble(seed))
	var skew := (wobble(seed + 5.3) - 0.5) * 0.5
	var r := Vector2(u, fposmod(seed, 1.0))
	strokes += 1
	for axis: Vector3 in [side, up]:
		var o := axis * w
		var k := axis * w * skew
		_quad(st, a - o + k, b - o - k, b + o - k, a + o + k, Vector2(0, 0), Vector2(1, 1), Color(1, 1, 1, alpha), r)


func _ring(st: SurfaceTool, at: Vector3, radius: float, width: float, col: Color, solid: bool) -> void:
	## A small flat chalk circle (a landing mark), or a filled dot (the cheese).
	var n := 12
	var inner := 0.0 if solid else maxf(0.0, radius - width)
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		# (UV.x 0.5: no rounded ends between the ring's pieces; UV2.x 2: the cheese's own colour)
		_quad(st, at + o0 * inner, at + o0 * radius, at + o1 * radius, at + o1 * inner,
			Vector2(0.5, 0.0), Vector2(0.5, 1.0), col, Vector2(2.0 if solid else 1.0, 0.5))


func _dashed(st: SurfaceTool, a: Vector3, b: Vector3, width: float, alpha: float) -> void:
	## A printer's link: a lifted arc of chalk dashes from its entrance to its exit.
	var lift := clampf(a.distance_to(b) * 0.25, 1.0, 6.0)
	_ribbon(st, GizmoArcs._curve(a, b, lift), width, alpha, 0.7)


func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv_lo: Vector2, uv_hi: Vector2,
		col: Color, uv2: Vector2) -> void:
	## p0-p1 run along one edge (UV.y = uv_lo.y), p3-p2 along the other.
	var uvs := [Vector2(uv_lo.x, uv_lo.y), Vector2(uv_hi.x, uv_lo.y), Vector2(uv_hi.x, uv_hi.y), Vector2(uv_lo.x, uv_hi.y)]
	var ps := [p0, p1, p2, p3]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_uv(uvs[k])
		st.set_uv2(uv2)
		st.add_vertex(ps[k])
