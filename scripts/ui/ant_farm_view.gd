class_name AntFarmView
extends Control
## The Ant Farm cutaway: the whole burrow side-on, as a cross-section between
## two panes of glass, drawn from a ReplayLog. Looking along z, each pixel of
## a SX x SY picture is one (x, y) column of the world: soil paper, darker
## where more of that column is solid, and tunnels (cells solid at the start
## and open now) tinted by the team of whoever dug them. Rats are team-coloured
## paper markers with name tags; bonks, banks and trips home pop for a moment.
##
## 🟢 cost: one 128 x 64 texture, a handful of draw calls a frame, no shader
## and no meshes. Seeking applies or undoes only the voxel batches between
## the old and new time, and repaints only the columns they touched; the
## picture is never rebuilt whole while playing.

const SX := VoxelWorld.SX
const SY := VoxelWorld.SY
const SZ := VoxelWorld.SZ
const SKY := Color("dcebf2")
const SOIL_LIGHT := Color("e3c896")
const SOIL_DARK := Color("8c673f")
const NEUTRAL := Color("5c4d3e")
const POP_MS := 900
const NAME_SIZE := 12

var log: ReplayLog
var at_ms := 0                       # the cursor: what's shown is the match at this moment
var view := Rect2(0, 0, SX, SY)      # the world (x, y) window shown, y up
var view_goal := Rect2(0, 0, SX, SY)
var focus_rat := -1                  # drawn bigger, with a gold ring
var show_names := true

var _start := PackedByteArray()
var _data := PackedByteArray()
var _solid := PackedInt32Array()     # per (x, y): cells solid along z
var _solid0 := PackedInt32Array()    # ...at the start (a tunnel shows by how much of its column is dug out)
var _dug := PackedInt32Array()       # per (x, y) x 3: tunnel cells by blue, red, nobody known
var _dug_by: Dictionary = {}         # cell index -> 0 / 1 / 2 for cells open now that were solid at the start
var _undo := PackedInt32Array()      # per edit: the dug slot its cell had before it (for going back)
var _b_ms := PackedInt32Array()      # per voxel batch: its time,
var _b_at := PackedInt32Array()      #   where it starts in log.vx,
var _b_e0 := PackedInt32Array()      #   and the number of its first edit
var _applied := 0                    # batches applied so far
var _team_of: Dictionary = {}
var _img: Image
var _tex: ImageTexture
var _dirty: Dictionary = {}          # columns to repaint
var _pops: Array = []                # [ms, kind, pos] in time order
var _pop_ms := PackedInt32Array()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func setup(p_log: ReplayLog, start_map: PackedByteArray) -> void:
	## `start_map`: the world as the recording began (MatchRecorder.start_map,
	## or the final map with ReplayLog.undo_all).
	log = p_log
	_start = start_map
	_data = start_map.duplicate()
	_team_of.clear()
	for p: Variant in log.meta.get("players", []):
		if p is Dictionary:
			_team_of[int(p.get("id", -1))] = int(p.get("team", -1))
	_count_start()
	_index()
	_img = Image.create(SX, SY, false, Image.FORMAT_RGBA8)
	for y in SY:
		for x in SX:
			_img.set_pixel(x, SY - 1 - y, _col_color(x, y))
	_tex = ImageTexture.create_from_image(_img)
	_applied = 0
	at_ms = 0
	queue_redraw()


func _count_start() -> void:
	_solid = PackedInt32Array()
	_solid.resize(SX * SY)
	_dug = PackedInt32Array()
	_dug.resize(SX * SY * 3)
	_dug_by.clear()
	var solid := Blocks.SOLID
	for y in SY:
		for z in SZ:
			var base := SX * (z + SZ * y)
			var row := _data.slice(base, base + SX)
			if row.count(Blocks.AIR) == SX:
				continue   # (an empty row of sky: most of the top half)
			var col := y * SX
			for x in SX:
				if solid[row[x]] != 0:
					_solid[col + x] += 1
	_solid0 = _solid.duplicate()


func _index() -> void:
	_b_ms = PackedInt32Array()
	_b_at = PackedInt32Array()
	_b_e0 = PackedInt32Array()
	var i := 0
	var e := 0
	var vx := log.vx
	while i < vx.size():
		_b_ms.append(vx[i])
		_b_at.append(i)
		_b_e0.append(e)
		e += vx[i + 1]
		i += 2 + vx[i + 1] * 2
	_undo = PackedInt32Array()
	_undo.resize(e)
	_pops.clear()
	for k in range(0, log.ev.size(), ReplayLog.EV_W):
		var kind := log.ev[k + 1]
		var t := log.ev[k]
		if kind == ReplayLog.K_BONK:
			_pops.append([t, "bonk", ReplayLog.unpack_pos(log.ev[k + 4])])
		elif kind == ReplayLog.K_DEATH:
			_pops.append([t, "home", ReplayLog.unpack_pos(log.ev[k + 3])])
		elif kind == ReplayLog.K_FX:
			var what := log.key_name(log.ev[k + 2])
			if what in ["deposit", "express_bank", "moon_bank", "ctc_capture", "deposit_scrap"]:
				_pops.append([t, "bank", ReplayLog.unpack_pos(log.ev[k + 3])])
			elif what in ["pickup", "vault_save", "boom"]:
				_pops.append([t, what, ReplayLog.unpack_pos(log.ev[k + 3])])
	_pop_ms = PackedInt32Array()
	for p: Array in _pops:
		_pop_ms.append(int(p[0]))


func edits_applied() -> int:
	return _b_e0[_applied - 1] + log.vx[_b_at[_applied - 1] + 1] if _applied > 0 else 0


func map_now() -> PackedByteArray:
	return _data


# ---------------------------------------------------------------- time

func seek(ms: int) -> void:
	## Move the cursor; only the batches in between are played or undone.
	if log == null:
		return
	ms = clampi(ms, 0, maxi(log.duration_ms(), ms))
	while _applied < _b_ms.size() and _b_ms[_applied] <= ms:
		_apply_batch(_applied, true)
		_applied += 1
	while _applied > 0 and _b_ms[_applied - 1] > ms:
		_applied -= 1
		_apply_batch(_applied, false)
	at_ms = ms
	queue_redraw()


func _apply_batch(b: int, forward: bool) -> void:
	var vx := log.vx
	var at := _b_at[b]
	var n := vx[at + 1]
	var e0 := _b_e0[b]
	var solid := Blocks.SOLID
	var order := range(n) if forward else range(n - 1, -1, -1)
	for j: int in order:
		var idx := vx[at + 2 + j * 2]
		var pk := vx[at + 3 + j * 2]
		var old := pk & 255
		var new_id := (pk >> 8) & 255
		var x := idx % SX
		var y := idx / (SX * SZ)
		var col := y * SX + x
		var from := old if forward else new_id
		var to := new_id if forward else old
		_solid[col] += int(solid[to]) - int(solid[from])
		var cur := int(_dug_by.get(idx, -1))
		var slot := -1
		if forward:
			_undo[e0 + j] = cur
			if solid[_start[idx]] != 0 and solid[to] == 0:
				var who := (pk >> 16) - 1
				var team := int(_team_of.get(who, -1))
				slot = team if team == 0 or team == 1 else 2
				if cur >= 0 and cur != slot:
					slot = cur if who < 0 else slot   # (an unknown edit keeps whose hole it was)
		else:
			slot = _undo[e0 + j]
		if cur != slot:
			if cur >= 0:
				_dug[col * 3 + cur] -= 1
			if slot >= 0:
				_dug[col * 3 + slot] += 1
				_dug_by[idx] = slot
			else:
				_dug_by.erase(idx)
		_data[idx] = to
		_dirty[col] = true


func _col_color(x: int, y: int) -> Color:
	var col := y * SX + x
	var s := _solid[col]
	var d0 := _dug[col * 3]
	var d1 := _dug[col * 3 + 1]
	var d2 := _dug[col * 3 + 2]
	var d := d0 + d1 + d2
	if s == 0 and d == 0:
		return Color(0, 0, 0, 0)
	var c := SOIL_LIGHT.lerp(SOIL_DARK, sqrt(float(s) / float(SZ)))
	if (y / 3) % 2 == 0:
		c = c.darkened(0.04)   # (paper strata)
	if s == 0:
		c = SOIL_LIGHT.lightened(0.2)
	if d > 0:
		# a tunnel: the dug-out share of the column, in the diggers' team ink
		# (a lone tunnel still shows; a column dug hollow is solid colour)
		var tint := (UiKit.TEAM_TAG[0] as Color) * float(d0) + (UiKit.TEAM_TAG[1] as Color) * float(d1) + NEUTRAL * float(d2)
		tint = (tint / float(d)).darkened(0.15)
		tint.a = 1.0
		var share := float(d) / float(maxi(1, _solid0[col]))
		c = c.lerp(tint, clampf(0.32 + 2.2 * share, 0.32, 0.9))
	return c


func _flush_pixels() -> void:
	if _dirty.is_empty() or _img == null:
		return
	for col: int in _dirty:
		_img.set_pixel(col % SX, SY - 1 - col / SX, _col_color(col % SX, col / SX))
	_dirty.clear()
	_tex.update(_img)


# ---------------------------------------------------------------- camera

func whole() -> void:
	view_goal = Rect2(0, 0, SX, SY)


func focus_on(p: Vector3, width := 44.0) -> void:
	## Frame a spot (keeping the picture's 2:1 shape), inside the map.
	var h := width * float(SY) / float(SX)
	var r := Rect2(p.x - width * 0.5, p.y - h * 0.45, width, h)
	r.position.x = clampf(r.position.x, 0.0, SX - width)
	r.position.y = clampf(r.position.y, 0.0, SY - h)
	view_goal = r


func snap_view() -> void:
	view = view_goal


func _process(delta: float) -> void:
	if not view.is_equal_approx(view_goal):
		var k := 1.0 - exp(-delta * 5.0)
		view = Rect2(view.position.lerp(view_goal.position, k), view.size.lerp(view_goal.size, k))
		if view.position.distance_to(view_goal.position) < 0.02 and view.size.distance_to(view_goal.size) < 0.02:
			view = view_goal
		queue_redraw()


func _fit() -> Array:
	## [scale, top-left on screen] for the current view inside this control.
	var sc := minf(size.x / view.size.x, size.y / view.size.y)
	var used := view.size * sc
	return [sc, (size - used) * 0.5]


func to_screen(p: Vector3) -> Vector2:
	var f := _fit()
	var sc: float = f[0]
	var o: Vector2 = f[1]
	return o + Vector2((p.x - view.position.x) * sc, (view.position.y + view.size.y - p.y) * sc)


func _draw() -> void:
	if log == null:
		return
	_flush_pixels()
	var f := _fit()
	var sc: float = f[0]
	var o: Vector2 = f[1]
	var dest := Rect2(o, view.size * sc)
	# the sky, a paper wash: pale blue above the ground line, warmer low down
	draw_rect(dest, SKY)
	var src := Rect2(view.position.x, SY - view.position.y - view.size.y, view.size.x, view.size.y)
	draw_texture_rect_region(_tex, dest, src)
	_draw_bases(sc)
	_draw_pops(sc)
	_draw_rats(sc)


func _draw_bases(sc: float) -> void:
	var font := UiKit.body_font()
	for t in 2:
		var z := MapGenerator.base_zone(t)
		var a := to_screen(Vector3(z.position.x, z.position.y + 0.1, 0))
		var b := to_screen(Vector3(z.end.x, z.position.y + 0.1, 0))
		var c := UiKit.TEAM_TAG[t] as Color
		draw_line(a, b, c, maxf(2.0, sc * 0.35))
		var pole := (a + b) * 0.5
		draw_line(pole, pole - Vector2(0, maxf(14.0, sc * 2.5)), UiKit.INK, 1.5)
		draw_colored_polygon(PackedVector2Array([pole - Vector2(0, maxf(14.0, sc * 2.5)), pole - Vector2(-10, maxf(11.0, sc * 2.0)),
			pole - Vector2(0, maxf(8.0, sc * 1.5))]), c)
		if show_names and sc < 14.0:
			var label := String(Match.TEAM_NAMES[t]).to_upper() + " BASE"
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 8.0
			var at := pole - Vector2(w * 0.5, maxf(14.0, sc * 2.5) + 19.0)
			at.x = clampf(at.x, 2.0, size.x - w - 2.0)
			draw_rect(Rect2(at, Vector2(w, 15)), Color(UiKit.CREAM, 0.92))
			draw_rect(Rect2(at, Vector2(w, 15)), UiKit.team_ink(t), false, 1.0)
			draw_string(font, at + Vector2(4, 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, UiKit.team_ink(t))


func _draw_pops(sc: float) -> void:
	if _pop_ms.is_empty():
		return
	var font := UiKit.display_font()
	var i := _pop_ms.bsearch(at_ms - POP_MS, true)
	while i < _pops.size() and int(_pops[i][0]) <= at_ms:
		var p: Array = _pops[i]
		var age := float(at_ms - int(p[0])) / float(POP_MS)
		var s := to_screen(p[2])
		var k := 1.0 - age
		match String(p[1]):
			"bonk":
				var r := (6.0 + 10.0 * age) * maxf(1.0, sc / 8.0)
				_star(s, r, Color(UiKit.STICKY, k))
				draw_string(font, s + Vector2(-22, -r - 2), "BONK!", HORIZONTAL_ALIGNMENT_CENTER, 44, 13, Color(UiKit.INK, k))
			"bank":
				_star(s - Vector2(0, 12.0 * age), 9.0, Color(UiKit.GOLD, k))
			"home":
				draw_string(font, s + Vector2(-8, -4), "x", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Color(UiKit.STICKER, k))
			"pickup":
				draw_circle(s, 4.0 + 4.0 * age, Color(UiKit.GOLD, k * 0.8))
			"vault_save":
				draw_string(font, s + Vector2(-30, -8), "SAVE!", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color(UiKit.STAMP, k))
			"boom":
				draw_circle(s, (4.0 + 18.0 * age) * maxf(1.0, sc / 8.0), Color(UiKit.STICKER, k * 0.5))
		i += 1


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := TAU * float(k) / 10.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(UiKit.INK, col.a), 1.0)


func _draw_rats(sc: float) -> void:
	var font := UiKit.body_font()
	var rad := clampf(sc * 0.55, 4.0, 11.0)
	for id: int in log.track_ids():
		var p: Variant = log.pos_at(id, at_ms)
		if p == null:
			continue
		var s := to_screen((p as Vector3) + Vector3(0, 0.5, 0))
		if not Rect2(Vector2.ZERO, size).grow(20).has_point(s):
			continue
		var team := int(_team_of.get(id, 0))
		var mine := id == focus_rat
		var r := rad * (1.5 if mine else 1.0)
		if mine:
			draw_circle(s, r + 4.0, UiKit.GOLD)
		draw_circle(s + Vector2(1.5, 2), r, UiKit.SHADOW)
		draw_circle(s, r, UiKit.TEAM_TAG[clampi(team, 0, 1)])
		draw_arc(s, r, 0, TAU, 20, UiKit.INK, 1.5)
		draw_circle(s + Vector2(r * 0.35, -r * 0.25), maxf(1.0, r * 0.18), UiKit.INK)   # (an eye: it's a rat)
		if show_names and (mine or sc >= 5.0 or focus_rat < 0):
			var nm := log.name_of(id)
			var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 8.0
			var tag := Rect2(s + Vector2(-w * 0.5, -r - 18), Vector2(w, 15))
			draw_rect(tag, Color(UiKit.CREAM, 0.92))
			draw_rect(tag, UiKit.INK, false, 1.0)
			draw_string(font, tag.position + Vector2(4, 12), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, UiKit.INK)
