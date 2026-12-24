class_name ChunkMesher
## Builds one mesh per 16^3 chunk: hidden faces culled, vertex-coloured,
## unshaded. Gadget blocks (ladders, traps, springs...) are drawn as small
## boxes so they read at a glance without any textures.

const SHADE := [0.93, 0.93, 1.0, 0.78, 0.88, 0.88]  # +X -X +Y -Y +Z -Z (gentle: the sun does the rest)
const NX := [1, -1, 0, 0, 0, 0]
const NY := [0, 0, 1, -1, 0, 0]
const NZ := [0, 0, 0, 0, 1, -1]


static func build(world: VoxelWorld, k: Vector3i, mat_opaque: Material, mat_trans: Material) -> ArrayMesh:
	return make_mesh(build_arrays(world, k), mat_opaque, mat_trans)


static func make_mesh(surfaces: Array, mat_opaque: Material, mat_trans: Material) -> ArrayMesh:
	## Main thread: the arrays from build_arrays into a mesh. Surface key -1 is
	## opaque, -2 see-through, anything else a textured block id.
	if surfaces.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for surf: Array in surfaces:
		var key: int = surf[3]
		var mat: Material = mat_opaque if key == -1 else (mat_trans if key == -2 else BlockTextures.material(key))
		_commit(mesh, surf[0], surf[1], mat, surf[2], surf[4] if surf.size() > 4 else PackedVector3Array(),
			surf[5] if surf.size() > 5 else PackedVector2Array())
	return mesh


static func face_normals(v: PackedVector3Array) -> PackedVector3Array:
	## One normal per vertex, each triangle's own (every face here is flat).
	## The lighting doesn't strictly need them (the shaders work faces out
	## for themselves), but shadows do: without them the shadow lookup can't
	## be nudged off the surface, and faces shadow themselves in stripes.
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, v.size() - 2, 3):
		var f := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		n[i] = f
		n[i + 1] = f
		n[i + 2] = f
	return n


static func build_arrays(world: VoxelWorld, k: Vector3i) -> Array:
	## The geometry of one chunk as plain arrays: [vertices, colours, uvs, key]
	## per surface. Only reads the world, so it can run on a worker thread
	## (VoxelWorld.start_prebuild meshes a whole map on every core this way).
	var ov := PackedVector3Array()
	var oc := PackedColorArray()
	var tv := PackedVector3Array()
	var tc := PackedColorArray()
	var d := world.data
	var sx := VoxelWorld.SX
	var sy := VoxelWorld.SY
	var sz := VoxelWorld.SZ
	var x0 := k.x * VoxelWorld.CHUNK
	var y0 := k.y * VoxelWorld.CHUNK
	var z0 := k.z * VoxelWorld.CHUNK
	var opaque := Blocks.OPAQUE
	var mf := world.micro_flag
	var textured := BlockTextures.flags()
	var colors := Blocks.COLOR      # local copies: worker threads meshing side by side don't fight over the shared tables
	var tex: Dictionary = {}     # block id -> [vertices, colours, uvs] for textured faces
	# Plain block faces are not emitted one by one: they go into a mask per face
	# direction and slice, and identical neighbours are merged into one quad at
	# the end (terrain.gdshader adds back each block's own shading).
	var gm := PackedInt32Array()
	gm.resize(6 * 4096)
	# (the merge key also holds each face's corner shading and whether it was
	# dug open, so a merged quad only spans faces that look the same - see
	# _face_key; Papercraft Lite and Smooth draw them from UV2)
	var orig := world.orig_data
	var layered := not world.gates.is_empty()
	var o_tags: Array[Vector3i] = []   # [first vertex, end, paper code] for unmerged opaque faces
	var t_tags: Array[Vector3i] = []   # ...and for see-through ones (water, cellophane)
	for y in range(y0, y0 + VoxelWorld.CHUNK):
		var depth := clampf(0.58 + 0.42 * float(y) / 28.0, 0.58, 1.0)
		for z in range(z0, z0 + VoxelWorld.CHUNK):
			for x in range(x0, x0 + VoxelWorld.CHUNK):
				var id := d[x + sx * (z + sz * y)]
				if id == Blocks.AIR or id == Blocks.ZIP_ANCHOR:
					continue   # (a Zip-Line's pin is drawn by ZiplineView)
				var mn := Vector3(x, y, z)
				var col: Color = colors[id]
				var tint: float = 0.93 + 0.14 * float((x * 73856093 ^ y * 19349663 ^ z * 83492791) & 255) / 255.0
				if layered and world.gates.has(Vector3i(x, y, z)):
					# a gate holding a gadget: the see-through gate box wraps the gadget
					var gcol := gate_wrap(Blocks.COLOR[Blocks.GATE_BLUE if int(world.gates[Vector3i(x, y, z)]) == 0 else Blocks.GATE_RED])
					var w0 := tv.size()
					_box(tv, tc, mn - Vector3(0.012, 0.012, 0.012), mn + Vector3(1.012, 1.012, 1.012), gcol)
					t_tags.append(Vector3i(w0, tv.size(), PAPER_CELLOPHANE))   # (plastic wrap)
				if Blocks.is_glass(id) or id == Blocks.BUBBLE:
					# glass (and bubbles): one see-through face wherever it meets something it can be seen through
					var g0 := tv.size()
					for f in 6:
						var gx: int = x + NX[f]
						var gy: int = y + NY[f]
						var gz: int = z + NZ[f]
						if gy < 0 or gx < 0 or gz < 0 or gx >= sx or gz >= sz:
							continue
						if gy < sy:
							var gn := d[gx + sx * (gz + sz * gy)]
							if gn == id or (opaque[gn] == 1 and mf[gx + sx * (gz + sz * gy)] == 0):
								continue
						_face(tv, tc, mn, mn + Vector3.ONE, f, _shade(col, 0.85 + 0.15 * SHADE[f]))
					t_tags.append(Vector3i(g0, tv.size(), PAPER_CELLOPHANE))   # (cellophane)
					continue
				if opaque[id] == 1 and mf[x + sx * (z + sz * y)] == 1:
					var m0 := ov.size()
					_micro_block(world, ov, oc, Vector3i(x, y, z), id, tint * depth)
					o_tags.append(Vector3i(m0, ov.size(), paper_code(id)))   # (carved blocks keep their paper)
					continue
				if opaque[id] == 1:
					for f in 6:
						var ax: int = x + NX[f]
						var ay: int = y + NY[f]
						var az: int = z + NZ[f]
						var nid := Blocks.AIR
						if ay < 0:
							continue
						if ax >= 0 and az >= 0 and ax < sx and az < sz and ay < sy:
							nid = d[ax + sx * (az + sz * ay)]
						elif ay < sy:
							continue  # world edge walls are never visible
						if opaque[nid] == 1 and mf[ax + sx * (az + sz * ay)] == 0:
							continue
						if textured[id] == 1:
							if not tex.has(id):
								tex[id] = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
							var shade: float = tint * depth * float(SHADE[f])
							_face(tex[id][0], tex[id][1], mn, mn + Vector3.ONE, f, Color(shade, shade, shade))
							_face_uv(tex[id][2], f, ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (f * 2654435761)) >> 4 & 7)
						else:
							# grass sides are dirt, so they merge with dirt
							var key_id: int = id   # (grass sides stay grass: they get the cut-paper fringe)
							gm[_gidx(f, x - x0, y - y0, z - z0)] = _face_key(d, opaque, orig, key_id, f, ax, ay, az)
					if Blocks.is_team_block(id):
						_team_corners(d, opaque, ov, oc, mn, x, y, z, GATE_TAPE * depth)
					if GizmoModels.has(id):
						_gizmo(ov, oc, o_tags, mn, id, depth)
					continue
				if Blocks.is_conveyor(id):
					# (a thin belt on the floor of its own, open cell)
					# (inside a team gate the cell is a full block and the belt is its top)
					var lift := 1.0 - Blocks.BELT_H - 0.05 if layered and world.gates.has(Vector3i(x, y, z)) else 0.0
					var belt := _conveyor_belt(ov, oc, mn + Vector3(0, lift, 0), Blocks.conveyor_dir(id), depth)
					o_tags.append(Vector3i(belt.x, belt.y, PAPER_BELT + belt_code(id)))   # (the chevrons scroll in the shader)
					o_tags.append(Vector3i(belt.y, ov.size(), PAPER_CARDBOARD))
					continue
				if GizmoModels.has(id):
					_gizmo(ov, oc, o_tags, mn, id, depth)
					continue
				match id:
					Blocks.WATER, Blocks.LAVA:
						var is_lava := id == Blocks.LAVA
						var l0 := (ov if is_lava else tv).size()
						_liquid_cell(d, x, y, z, id, ov if is_lava else tv, oc if is_lava else tc,
							col * tint if is_lava else col, is_lava)
						if is_lava:
							o_tags.append(Vector3i(l0, ov.size(), PAPER_LAVA))
						else:
							# (+ which sides are bank, for paper_water's foam)
							var bank := 0
							if not _open_side(d, opaque, x + 1, y, z): bank |= 1
							if not _open_side(d, opaque, x - 1, y, z): bank |= 2
							if not _open_side(d, opaque, x, y, z + 1): bank |= 4
							if not _open_side(d, opaque, x, y, z - 1): bank |= 8
							t_tags.append(Vector3i(l0, tv.size(), PAPER_WATER | bank << 8))
					Blocks.GATE_BLUE, Blocks.GATE_RED:
						var w1 := tv.size()
						_box(tv, tc, mn + Vector3(0.01, 0.01, 0.01), mn + Vector3(0.99, 0.99, 0.99), gate_wrap(col))
						t_tags.append(Vector3i(w1, tv.size(), PAPER_CELLOPHANE))   # (plastic wrap, tinted hard toward its team)
						# taped up along its top edge in team-colour tape, so whose gate it is reads at a glance
						var above := d[x + VoxelWorld.SX * (z + VoxelWorld.SZ * (y + 1))] if y + 1 < VoxelWorld.SY else 0
						if above != Blocks.GATE_BLUE and above != Blocks.GATE_RED:
							var tape := gate_tape(col) * depth   # (a band round the edge: the wrap still shows through the top)
							_box(ov, oc, mn + Vector3(-0.015, 0.86, -0.015), mn + Vector3(1.015, 1.0, 0.02), tape)
							_box(ov, oc, mn + Vector3(-0.015, 0.86, 0.98), mn + Vector3(1.015, 1.0, 1.015), tape)
							_box(ov, oc, mn + Vector3(-0.015, 0.86, 0.02), mn + Vector3(0.02, 1.0, 0.98), tape)
							_box(ov, oc, mn + Vector3(0.98, 0.86, 0.02), mn + Vector3(1.015, 1.0, 0.98), tape)
					Blocks.LADDER:
						var wood := col * depth
						o_tags.append(Vector3i(ov.size(), ov.size() + 36 * 4 + 36 * 6, PAPER_STICKS))   # (craft sticks)
						_box(ov, oc, mn + Vector3(0.12, 0, 0.44), mn + Vector3(0.22, 1, 0.56), wood)
						_box(ov, oc, mn + Vector3(0.78, 0, 0.44), mn + Vector3(0.88, 1, 0.56), wood)
						_box(ov, oc, mn + Vector3(0.44, 0, 0.12), mn + Vector3(0.56, 1, 0.22), wood)
						_box(ov, oc, mn + Vector3(0.44, 0, 0.78), mn + Vector3(0.56, 1, 0.88), wood)
						for r in 3:
							var ry := 0.18 + 0.32 * r
							_box(ov, oc, mn + Vector3(0.12, ry, 0.46), mn + Vector3(0.88, ry + 0.08, 0.54), wood * 1.15)
							_box(ov, oc, mn + Vector3(0.46, ry, 0.12), mn + Vector3(0.54, ry + 0.08, 0.88), wood * 1.15)
						# twine lashings where the middle rungs cross the rails
						var tw := LADDER_TWINE * depth
						_box(ov, oc, mn + Vector3(0.105, 0.48, 0.425), mn + Vector3(0.235, 0.6, 0.575), tw)
						_box(ov, oc, mn + Vector3(0.765, 0.48, 0.425), mn + Vector3(0.895, 0.6, 0.575), tw)
						_box(ov, oc, mn + Vector3(0.425, 0.48, 0.105), mn + Vector3(0.575, 0.6, 0.235), tw)
						_box(ov, oc, mn + Vector3(0.425, 0.48, 0.765), mn + Vector3(0.575, 0.6, 0.895), tw)
					Blocks.PIT_BLUE, Blocks.PIT_RED:
						# looks like turf from above; a small team pip warns its owners
						_box(ov, oc, mn + Vector3(0, 0.9, 0), mn + Vector3(1, 1, 1), Blocks.COLOR[Blocks.GRASS] * tint * 0.97)
						var pip: Color = Blocks.COLOR[Blocks.BASE_BLUE if id == Blocks.PIT_BLUE else Blocks.BASE_RED]
						_box(ov, oc, mn + Vector3(0.44, 1.0, 0.44), mn + Vector3(0.56, 1.02, 0.56), pip)
					Blocks.TELE_IN_BLUE, Blocks.TELE_IN_RED, Blocks.TELE_OUT_BLUE, Blocks.TELE_OUT_RED:
						# a little cardboard office printer (PrinterModel): a scanner
						# for the entrance, a printer for the exit; its LED, scan bar
						# and paper are drawn by TeleporterView
						var team := Blocks.tele_team(id)
						for bx: Array in PrinterModel.boxes(not Blocks.is_tele_in(id), PrinterModel.facing(Vector3i(x, y, z))):
							_box(ov, oc, mn + (bx[0] as Vector3), mn + (bx[1] as Vector3), PrinterModel.color(bx[2], team) * depth)
	var ou := PackedVector2Array()
	ou.resize(ov.size())          # everything so far is shaded as given (plain paper)
	for t in o_tags:
		for i in range(t.x, mini(t.y, ov.size())):
			ou[i] = Vector2(t.z, 0)
	var o2 := PackedVector2Array()
	o2.resize(ov.size())
	o2.fill(Vector2(1.0, 0.0))     # (no corner shading, not dug: boxes, carvings, liquids)
	_emit_merged(gm, ov, oc, ou, x0, y0, z0, colors, o2)
	var tu := PackedVector2Array()
	tu.resize(tv.size())
	for t in t_tags:
		for i in range(t.x, mini(t.y, tv.size())):
			tu[i] = Vector2(t.z & 255, t.z >> 8)   # (UV.y: water's bank sides)
	var out: Array = []
	if not ov.is_empty():
		out.append([ov, oc, ou, -1, face_normals(ov), o2])
	for tid: int in tex:
		out.append([tex[tid][0], tex[tid][1], tex[tid][2], tid, face_normals(tex[tid][0])])
	if not tv.is_empty():
		out.append([tv, tc, tu, -2, face_normals(tv)])
	return out


# --- liquids -------------------------------------------------------------------
# A liquid's surface is drawn from heights at the corners of the grid, so
# neighbouring cells always meet. Where liquid has spread onto open ground its
# edge slopes down to that ground (a wedge, not a cube); against banks and walls
# it stays level; under more liquid it is full height. Collision is unchanged.

const LIQUID_TOP := 0.88      # the surface of still liquid in its cell
const LIQUID_EDGE := 0.04     # where an edge meets open ground


static func _covered(d: PackedByteArray, x: int, y: int, z: int, id: int) -> bool:
	return y + 1 < VoxelWorld.SY and d[x + VoxelWorld.SX * (z + VoxelWorld.SZ * (y + 1))] == id


static func liquid_corner(d: PackedByteArray, px: int, y: int, pz: int, id: int) -> float:
	## Surface height at grid point (px, pz) of row y, from the four cells round it.
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var edge := false
	for k in 4:
		var cx := px - 1 + (k & 1)
		var cz := pz - 1 + (k >> 1)
		if cx < 0 or cz < 0 or cx >= sx or cz >= sz:
			continue
		var n := d[cx + sx * (cz + sz * y)]
		if n == id:
			if _covered(d, cx, y, cz, id):
				return 1.0          # rises to meet the liquid stacked above
		elif Blocks.SOLID[n] == 0 and y > 0:
			var under := d[cx + sx * (cz + sz * (y - 1))]
			if under == id or Blocks.SOLID[under] == 1:
				edge = true         # open ground beside it: the liquid runs out onto it
	return LIQUID_EDGE if edge else LIQUID_TOP


static func _liquid_cell(d: PackedByteArray, x: int, y: int, z: int, id: int, v: PackedVector3Array, c: PackedColorArray,
		col: Color, lava: bool) -> void:
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var mn := Vector3(x, y, z)
	var full := _covered(d, x, y, z, id)
	# this cell's corner heights, indexed by grid point (dx, dz) in {0,1}
	var h := [1.0, 1.0, 1.0, 1.0] if full else [liquid_corner(d, x, y, z, id), liquid_corner(d, x + 1, y, z, id),
		liquid_corner(d, x, y, z + 1, id), liquid_corner(d, x + 1, y, z + 1, id)]
	var shade := func(f: int) -> Color:
		return _shade(col, 0.8 + 0.2 * SHADE[f]) if lava else _shade(col, SHADE[f])
	# top
	if not full:
		var a := mn + Vector3(0, h[0], 0)
		var b := mn + Vector3(0, h[2], 1)
		var cc := mn + Vector3(1, h[3], 1)
		var dd := mn + Vector3(1, h[1], 0)
		v.append(a); v.append(cc); v.append(b)
		v.append(a); v.append(dd); v.append(cc)
		for i in 6:
			c.append(shade.call(2))
	# bottom
	if y > 0:
		var below := d[x + sx * (z + sz * (y - 1))]
		if below != id and Blocks.OPAQUE[below] == 0:
			_face(v, c, mn, mn + Vector3(1, 1, 1), 3, shade.call(3))
	# sides: [face, first corner (dx, dz), second corner] in the winding _face uses
	for side: Array in [[0, 1, 0, 1, 1], [1, 0, 1, 0, 0], [4, 1, 1, 0, 1], [5, 0, 0, 1, 0]]:
		var f: int = side[0]
		var nx: int = x + NX[f]
		var nz: int = z + NZ[f]
		if nx < 0 or nz < 0 or nx >= sx or nz >= sz:
			continue
		var n := d[nx + sx * (nz + sz * y)]
		if Blocks.OPAQUE[n] == 1 and n != id:
			continue
		var i0: int = side[1] + 2 * side[2]
		var i1: int = side[3] + 2 * side[4]
		var lo0 := 0.0
		var lo1 := 0.0
		if n == id:
			if full and not _covered(d, nx, y, nz, id):
				lo0 = liquid_corner(d, x + side[1], y, z + side[2], id)
				lo1 = liquid_corner(d, x + side[3], y, z + side[4], id)
			else:
				continue        # the neighbour's surface meets ours
		if h[i0] - lo0 < 0.01 and h[i1] - lo1 < 0.01:
			continue
		var p0 := mn + Vector3(side[1], 0, side[2])
		var p1 := mn + Vector3(side[3], 0, side[4])
		var a := p0 + Vector3(0, lo0, 0)
		var b := p0 + Vector3(0, h[i0], 0)
		var cc := p1 + Vector3(0, h[i1], 0)
		var dd := p1 + Vector3(0, lo1, 0)
		v.append(a); v.append(cc); v.append(b)
		v.append(a); v.append(dd); v.append(cc)
		for i in 6:
			c.append(shade.call(f))


static func _gidx(f: int, lx: int, ly: int, lz: int) -> int:
	## Mask index for a face: direction, slice along it, then the two in-plane axes.
	if f < 2:
		return f * 4096 + lx * 256 + ly * 16 + lz
	if f < 4:
		return f * 4096 + ly * 256 + lz * 16 + lx
	return f * 4096 + lz * 256 + ly * 16 + lx


## Paper materials (terrain.gdshader draws each one).
const PAPER_PLAIN := 0
const PAPER_CARDBOARD := 1
const PAPER_GRASS := 2
const PAPER_STONE := 3
const PAPER_FOIL := 4
const PAPER_CARDSTOCK := 5
const PAPER_STICKS := 6
const PAPER_CELLOPHANE := 7
const PAPER_LAVA := 8
const PAPER_CHEESE := 9
const PAPER_BEDROCK := 10
const PAPER_FELT := 11
const PAPER_BRICK := 12
const PAPER_LEAVES := 13
const PAPER_CAP := 14
const PAPER_STEM := 15
const PAPER_CRYSTAL := 16
const PAPER_PAPER := 17
const PAPER_TNT := 18
const PAPER_WATER := 19
const PAPER_WALL := 20
const PAPER_BELT := 21            # 21-24: a conveyor's belt, by the way it runs (belt_code): ink chevrons scroll along it


static func paper_code(id: int) -> int:
	## Which craft material a block is made of.
	match id:
		Blocks.DIRT: return PAPER_CARDBOARD
		Blocks.GRASS: return PAPER_GRASS
		Blocks.STONE: return PAPER_STONE
		Blocks.SCRAP: return PAPER_FOIL
		Blocks.OBSIDIAN: return PAPER_CARDSTOCK
		Blocks.WOOD: return PAPER_STICKS
		Blocks.ICE: return PAPER_CELLOPHANE
		Blocks.LAVA: return PAPER_LAVA
		Blocks.CHEESE: return PAPER_CHEESE
		Blocks.BEDROCK: return PAPER_BEDROCK
		Blocks.BASE_BLUE, Blocks.BASE_RED: return PAPER_FELT
		Blocks.BRICK: return PAPER_BRICK
		Blocks.LEAVES: return PAPER_LEAVES
		Blocks.SHROOM_CAP: return PAPER_CAP
		Blocks.SHROOM_STEM, Blocks.PAPER_SNOW: return PAPER_STEM
		Blocks.GLOW: return PAPER_CRYSTAL
		Blocks.TNT: return PAPER_TNT
		Blocks.SETUP_WALL: return PAPER_WALL
	if Blocks.is_crystal(id):
		return PAPER_CRYSTAL
	if Blocks.is_decoy(id):
		return PAPER_CHEESE
	# gadgets and traps: craft sticks for anything wooden, poster-painted card
	# for the rest, cellophane for the bubble (see docs/papercraft/STYLE_GUIDE.md)
	match id:
		Blocks.LADDER, Blocks.STASH_BLUE, Blocks.STASH_RED, Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER, \
				Blocks.WALL_SPRING:
			return PAPER_STICKS
		Blocks.CONV_XP, Blocks.CONV_XN, Blocks.CONV_ZP, Blocks.CONV_ZN, Blocks.SPAWNER:
			return PAPER_CARDBOARD
		Blocks.BUBBLE, Blocks.PAPERWEIGHT_BLUE, Blocks.PAPERWEIGHT_RED:
			return PAPER_CELLOPHANE
		Blocks.HIGHWAY, Blocks.SPRING, Blocks.ASPRING_XP, Blocks.ASPRING_XN, Blocks.ASPRING_ZP, Blocks.ASPRING_ZN, \
				Blocks.WALL_SPRING, Blocks.TRAP_BLUE, Blocks.TRAP_RED, \
				Blocks.CONV_XP, Blocks.CONV_XN, Blocks.CONV_ZP, Blocks.CONV_ZN, Blocks.GATE_BLUE, Blocks.GATE_RED, \
				Blocks.STICKY_BLUE, Blocks.STICKY_RED, Blocks.PIT_BLUE, Blocks.PIT_RED, Blocks.SQUEAK_BLUE, Blocks.SQUEAK_RED, \
				Blocks.TELE_IN_BLUE, Blocks.TELE_IN_RED, Blocks.TELE_OUT_BLUE, Blocks.TELE_OUT_RED, Blocks.SPAWNER, \
				Blocks.CANNON, Blocks.CRANE, Blocks.DOZER:
			return PAPER_FELT
	if Blocks.is_team_block(id):
		return PAPER_FELT
	if Blocks.is_paint(id):
		return PAPER_PAPER
	return PAPER_PAPER


static func shade_mode(id: int) -> int:
	## How terrain.gdshader finishes a merged face of this block (see there).
	if id == Blocks.STONE or id == Blocks.BRICK:
		return 3
	if id == Blocks.OBSIDIAN:
		return 4
	if id == Blocks.CHEESE or Blocks.is_decoy(id) or Blocks.is_crystal(id) or id == Blocks.BASE_BLUE or id == Blocks.BASE_RED \
			or Blocks.is_team_block(id) or Blocks.is_paint(id):
		return 2
	return 1


const AO_CURVE := [1.0, 0.8, 0.66, 0.54]   # corner shading by how many of the three cells round a corner are solid


static func _solid(d: PackedByteArray, opaque: PackedByteArray, x: int, y: int, z: int) -> bool:
	if y < 0 or y >= VoxelWorld.SY or x < 0 or z < 0 or x >= VoxelWorld.SX or z >= VoxelWorld.SZ:
		return false
	return opaque[d[x + VoxelWorld.SX * (z + VoxelWorld.SZ * y)]] == 1


static func _face_key(d: PackedByteArray, opaque: PackedByteArray, orig: PackedByteArray, id: int, f: int,
		ax: int, ay: int, az: int) -> int:
	## A merged face's key: the block id (bits 0-7), dug open (bit 8: the open
	## cell in front of it was solid when the map was made), the corner
	## shading at its four corners (bits 9-16, two bits each: how many of the
	## three cells round that corner, in front of the face, are solid), and
	## which of the four blocks beside it in its own plane are open (bits
	## 17-20: -a, +a, -b, +b; Papercraft draws a cut edge there and, on a side
	## face open above, the felt / box lip).
	## Corners run (-a,-b), (+a,-b), (-a,+b), (+a,+b) in _emit_merged's a/b axes.
	var t1 := Vector3i(0, 0, 1) if f < 2 else Vector3i(1, 0, 0)
	var t2 := Vector3i(0, 0, 1) if f == 2 or f == 3 else Vector3i(0, 1, 0)
	var key := id + 1
	if not orig.is_empty() and ay < VoxelWorld.SY and ax >= 0 and az >= 0 and ax < VoxelWorld.SX and az < VoxelWorld.SZ:
		var was := orig[ax + VoxelWorld.SX * (az + VoxelWorld.SZ * ay)]
		if opaque[was] == 1 and was != Blocks.SETUP_WALL:   # (nobody dug out the Setup Phase's wall)
			key |= 256
	var i := 0
	for sb in [-1, 1]:
		for sa in [-1, 1]:
			var s1 := _solid(d, opaque, ax + t1.x * sa, ay + t1.y * sa, az + t1.z * sa)
			var s2 := _solid(d, opaque, ax + t2.x * sb, ay + t2.y * sb, az + t2.z * sb)
			var lvl := 3
			if not (s1 and s2):
				lvl = int(s1) + int(s2) + int(_solid(d, opaque, ax + t1.x * sa + t2.x * sb, ay + t1.y * sa + t2.y * sb, az + t1.z * sa + t2.z * sb))
			key |= lvl << (9 + 2 * i)
			i += 1
	var bx := ax - int(NX[f])
	var by := ay - int(NY[f])
	var bz := az - int(NZ[f])
	if _open_beside(d, opaque, bx - t1.x, by - t1.y, bz - t1.z):
		key |= 1 << 17
	if _open_beside(d, opaque, bx + t1.x, by + t1.y, bz + t1.z):
		key |= 1 << 18
	if _open_beside(d, opaque, bx - t2.x, by - t2.y, bz - t2.z):
		key |= 1 << 19
	if _open_beside(d, opaque, bx + t2.x, by + t2.y, bz + t2.z):
		key |= 1 << 20
	return key


static func _open_beside(d: PackedByteArray, opaque: PackedByteArray, x: int, y: int, z: int) -> bool:
	## A block beside a face is open: air above the world, never off its sides or bottom.
	if y >= VoxelWorld.SY:
		return true
	if y < 0 or x < 0 or z < 0 or x >= VoxelWorld.SX or z >= VoxelWorld.SZ:
		return false
	return opaque[d[x + VoxelWorld.SX * (z + VoxelWorld.SZ * y)]] == 0


const GATE_TAPE := Color(0.93, 0.87, 0.7)
## Team gates read by team at a glance (docs/STYLE_GUIDE.md, readability): the
## plastic wrap is tinted harder than the gate's base colour and its tape band
## is the team colour with only a little masking-tape cream left in it.
const GATE_WRAP_ALPHA := 0.62   # (the base colour's 0.42 read as an open doorway on sand and wood)
const GATE_TAPE_CREAM := 0.2    # (share of cream kept in the tape: 0 = pure team colour)


static func gate_wrap(team_col: Color) -> Color:
	## A team gate's plastic wrap: its team colour, more opaque than the base.
	return Color(team_col.r, team_col.g, team_col.b, maxf(team_col.a, GATE_WRAP_ALPHA))


static func gate_tape(team_col: Color) -> Color:
	## A team gate's tape band: the team colour, a touch of cream, opaque.
	return Color(team_col.r, team_col.g, team_col.b, 1.0).lerp(GATE_TAPE, GATE_TAPE_CREAM)
const LADDER_TWINE := Color(0.76, 0.64, 0.44)


static func _team_corners(d: PackedByteArray, opaque: PackedByteArray, v: PackedVector3Array, c: PackedColorArray,
		mn: Vector3, x: int, y: int, z: int, tape: Color) -> void:
	## Masking tape folded round each outer corner of a team block, like a
	## taped-up box (STYLE_GUIDE: team colour stays the body, tape on the seams).
	## Only corners open on both sides get it, so a wall is taped at its ends.
	for cx in 2:
		for cz in 2:
			if not _open_side(d, opaque, x + cx * 2 - 1, y, z) or not _open_side(d, opaque, x, y, z + cz * 2 - 1):
				continue
			var xa := -0.015 if cx == 0 else 0.9
			var xb := 0.1 if cx == 0 else 1.015
			var za := -0.015 if cz == 0 else 0.98
			var zb := 0.02 if cz == 0 else 1.015
			_box(v, c, mn + Vector3(xa, 0, za), mn + Vector3(xb, 1, zb), tape)   # (on the face across z)
			xa = -0.015 if cx == 0 else 0.98
			xb = 0.02 if cx == 0 else 1.015
			za = -0.015 if cz == 0 else 0.9
			zb = 0.1 if cz == 0 else 1.015
			_box(v, c, mn + Vector3(xa, 0, za), mn + Vector3(xb, 1, zb), tape)   # (on the face across x)


static func _open_side(d: PackedByteArray, opaque: PackedByteArray, x: int, y: int, z: int) -> bool:
	## The block beside a water cell is open (off the map counts as a bank).
	if x < 0 or z < 0 or x >= VoxelWorld.SX or z >= VoxelWorld.SZ:
		return false
	return opaque[d[x + VoxelWorld.SX * (z + VoxelWorld.SZ * y)]] == 0


static func _emit_merged(gm: PackedInt32Array, v: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array,
		x0: int, y0: int, z0: int, colors: Array[Color], uv2: PackedVector2Array) -> void:
	## Greedy meshing: each run of identical faces in a slice becomes one quad.
	for f in 6:
		for slice in 16:
			var off := f * 4096 + slice * 256
			for b in 16:
				var a := 0
				while a < 16:
					var key := gm[off + b * 16 + a]
					if key == 0:
						a += 1
						continue
					var w := 1
					while a + w < 16 and gm[off + b * 16 + a + w] == key:
						w += 1
					var h := 1
					var grow := true
					while grow and b + h < 16:
						for i in w:
							if gm[off + (b + h) * 16 + a + i] != key:
								grow = false
								break
						if grow:
							h += 1
					for hh in h:
						for i in w:
							gm[off + (b + hh) * 16 + a + i] = 0
					var mn: Vector3
					var mx: Vector3
					if f < 2:      # slice x; a = z, b = y
						mn = Vector3(x0 + slice, y0 + b, z0 + a)
						mx = Vector3(x0 + slice + 1, y0 + b + h, z0 + a + w)
					elif f < 4:    # slice y; a = x, b = z
						mn = Vector3(x0 + a, y0 + slice, z0 + b)
						mx = Vector3(x0 + a + w, y0 + slice + 1, z0 + b + h)
					else:          # slice z; a = x, b = y
						mn = Vector3(x0 + a, y0 + b, z0 + slice)
						mx = Vector3(x0 + a + w, y0 + b + h, z0 + slice + 1)
					var id := (key & 255) - 1
					var first := v.size()
					_face(v, c, mn, mx, f, _shade(colors[id], SHADE[f]))
					# corner shading and the dug flag per vertex (UV2), from the key;
					# UV2.y = dug + 2 x the four open-beside bits (terrain.gdshader)
					var dug := float((key >> 8) & 1) + 2.0 * float((key >> 17) & 15)
					var ia := 2 if f < 2 else 0      # the a axis: z for x faces, else x
					var ib := 2 if f == 2 or f == 3 else 1
					for vi in range(first, v.size()):
						var p := v[vi]
						var corner := (1 if p[ia] > mn[ia] + 0.5 else 0) + (2 if p[ib] > mn[ib] + 0.5 else 0)
						uv2.append(Vector2(AO_CURVE[(key >> (9 + 2 * corner)) & 3], dug))
					var mode := shade_mode(id)
					var tag := Vector2(paper_code(id), 2 if mode == 2 else 1)
					for i in 6:
						uv.append(tag)
					a += w


static func _shade(c: Color, s: float) -> Color:
	return Color(c.r * s, c.g * s, c.b * s, c.a)


static func _commit(mesh: ArrayMesh, v: PackedVector3Array, c: PackedColorArray, mat: Material,
		uv := PackedVector2Array(), normals := PackedVector3Array(), uv2 := PackedVector2Array()) -> void:
	if v.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	if normals.size() == v.size():
		arrays[Mesh.ARRAY_NORMAL] = normals
	if uv2.size() == v.size():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = c
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _gizmo(v: PackedVector3Array, c: PackedColorArray, tags: Array, mn: Vector3, id: int, depth: float) -> void:
	## A craft gizmo's boxes (GizmoModels), each tagged with its own paper.
	for bx: Array in GizmoModels.boxes(id):
		var s0 := v.size()
		_box(v, c, mn + (bx[0] as Vector3), mn + (bx[1] as Vector3), (bx[2] as Color) * depth)
		tags.append(Vector3i(s0, v.size(), int(bx[3])))


static func _box(v: PackedVector3Array, c: PackedColorArray, mn: Vector3, mx: Vector3, col: Color) -> void:
	for f in 6:
		_face(v, c, mn, mx, f, _shade(col, SHADE[f]))


static func belt_code(id: int) -> int:
	## 0-3: which way a conveyor runs (+X, -X, +Z, -Z), added to PAPER_BELT.
	match id:
		Blocks.CONV_XN: return 1
		Blocks.CONV_ZP: return 2
		Blocks.CONV_ZN: return 3
	return 0


static func _conveyor_belt(v: PackedVector3Array, c: PackedColorArray, mn: Vector3, dir: Vector3, depth: float) -> Vector2i:
	## A craft-drawer conveyor, a thin strip on the floor of its cell
	## (Blocks.BELT_H high, so it fits a tunnel one block tall): a cream paper
	## belt (the terrain shaders scroll ink chevrons along it), corrugated
	## cardboard side rails, a wooden dowel roller at each end and a cardboard
	## drive gear on one side. Returns the belt's vertex range; the rest follows it.
	var side := Vector3(dir.z, 0, dir.x).abs()
	var along := dir.abs()
	var ctr := mn + Vector3(0.5, 0.0, 0.5)
	var h := Blocks.BELT_H
	var b0 := v.size()
	var bh := along * 0.5 + side * 0.36
	_box(v, c, ctr - bh + Vector3(0, 0.004, 0), ctr + bh + Vector3(0, h, 0), Color(0.96, 0.92, 0.82) * depth)   # the belt
	var b1 := v.size()
	var kraft := Color(0.74, 0.55, 0.34) * depth
	for sgn: float in [-1.0, 1.0]:
		var rc := ctr + side * 0.43 * sgn
		var rh := along * 0.5 + side * 0.07
		_box(v, c, rc - rh, rc + rh + Vector3(0, h + 0.045, 0), kraft)                    # side rail
	var wood := Color(0.86, 0.7, 0.48) * depth
	for sgn: float in [-1.0, 1.0]:
		var oc := ctr + along * 0.44 * sgn
		var oh := along * 0.05 + side * 0.4
		_box(v, c, oc - oh + Vector3(0, 0.01, 0), oc + oh + Vector3(0, h + 0.012, 0), wood)   # dowel roller
	var gc := ctr + side * 0.51 + along * 0.2
	var gh := along * 0.11 + side * 0.02
	_box(v, c, gc - gh, gc + gh + Vector3(0, h + 0.1, 0), kraft * 0.85)                # drive gear
	return Vector2i(b0, b1)


static func _face(v: PackedVector3Array, c: PackedColorArray, mn: Vector3, mx: Vector3, f: int, col: Color) -> void:
	var a: Vector3
	var b: Vector3
	var cc: Vector3
	var dd: Vector3
	match f:
		0:
			a = Vector3(mx.x, mn.y, mn.z); b = Vector3(mx.x, mx.y, mn.z); cc = Vector3(mx.x, mx.y, mx.z); dd = Vector3(mx.x, mn.y, mx.z)
		1:
			a = Vector3(mn.x, mn.y, mx.z); b = Vector3(mn.x, mx.y, mx.z); cc = Vector3(mn.x, mx.y, mn.z); dd = Vector3(mn.x, mn.y, mn.z)
		2:
			a = Vector3(mn.x, mx.y, mn.z); b = Vector3(mn.x, mx.y, mx.z); cc = Vector3(mx.x, mx.y, mx.z); dd = Vector3(mx.x, mx.y, mn.z)
		3:
			a = Vector3(mn.x, mn.y, mx.z); b = Vector3(mn.x, mn.y, mn.z); cc = Vector3(mx.x, mn.y, mn.z); dd = Vector3(mx.x, mn.y, mx.z)
		4:
			a = Vector3(mx.x, mn.y, mx.z); b = Vector3(mx.x, mx.y, mx.z); cc = Vector3(mn.x, mx.y, mx.z); dd = Vector3(mn.x, mn.y, mx.z)
		_:
			a = Vector3(mn.x, mn.y, mn.z); b = Vector3(mn.x, mx.y, mn.z); cc = Vector3(mx.x, mx.y, mn.z); dd = Vector3(mx.x, mn.y, mn.z)
	# Godot front faces wind clockwise.
	v.append(a); v.append(cc); v.append(b)
	v.append(a); v.append(dd); v.append(cc)
	for i in 6:
		c.append(col)


static func _face_uv(uv: PackedVector2Array, f: int, variant := 0) -> void:
	## Texture coordinates for one _face, in its vertex order (a, cc, b, a, dd,
	## cc). `variant` 0-7 turns (by quarters) and mirrors the picture, so a
	## run of the same block doesn't look stamped out.
	var q := PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]) if f == 2 or f == 3 \
		else PackedVector2Array([Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	for i in 4:
		var p := q[i] - Vector2(0.5, 0.5)
		if variant & 4:
			p.x = -p.x
		for k in variant & 3:
			p = Vector2(-p.y, p.x)
		q[i] = p + Vector2(0.5, 0.5)
	uv.append(q[0]); uv.append(q[2]); uv.append(q[1])
	uv.append(q[0]); uv.append(q[3]); uv.append(q[2])


static func _micro_block(world: VoxelWorld, v: PackedVector3Array, c: PackedColorArray, cell: Vector3i, id: int, shade: float) -> void:
	## A carved block: one small quad per exposed microvoxel face. Interior
	## faces are culled; faces against an uncarved opaque neighbour are too.
	var mask: PackedByteArray = world.micro.get(cell, PackedByteArray())
	if mask.size() != Blocks.MICRO_COUNT:
		mask = PackedByteArray()   # (no carving found: draw it as the whole block)
		mask.resize(Blocks.MICRO_COUNT)
		mask.fill(1)
	var m := Blocks.MICRO
	var s := 1.0 / float(m)
	var base := Vector3(cell)
	var col: Color = Blocks.COLOR[id] * shade
	var side: Color = (Blocks.COLOR[Blocks.DIRT] * shade) if id == Blocks.GRASS else col
	var open_side := PackedByteArray()
	for f in 6:
		var n := cell + Vector3i(NX[f], NY[f], NZ[f])
		var nid := world.get_cell(n)
		open_side.append(0 if (Blocks.OPAQUE[nid] == 1 and not world.has_micro(n) and VoxelWorld.in_bounds(n)) else 1)
	for my in m:
		for mz in m:
			for mx in m:
				var mv := mask[mx + m * (mz + m * my)]
				if mv == 0:
					continue
				var mn := base + Vector3(mx, my, mz) * s
				var k := 0.94 + 0.12 * float((mx * 7 + my * 3 + mz * 5) % 4) / 3.0
				for f in 6:
					var ax: int = mx + NX[f]
					var ay: int = my + NY[f]
					var az: int = mz + NZ[f]
					if ax < 0 or ay < 0 or az < 0 or ax >= m or ay >= m or az >= m:
						if open_side[f] == 0:
							continue
					elif mask[ax + m * (az + m * ay)] != 0:
						continue
					var fc := col if (f == 2 or id != Blocks.GRASS) else side
					if mv > 1:
						fc = Blocks.paint_color(mv - 2)
					_face(v, c, mn, mn + Vector3(s, s, s), f, _shade(fc, SHADE[f] * k))
