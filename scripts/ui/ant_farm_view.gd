class_name AntFarmView
extends Control
## The Ant Farm cutaway: the whole burrow side-on, as a cross-section between
## two panes of glass, drawn from a ReplayLog. Looking along z, each pixel of
## a SX x SY picture is one (x, y) column of the world: soil paper, darker
## where more of that column is solid, and tunnels (cells solid at the start
## and open now) tinted by the team of whoever dug them. Rats are team-coloured
## paper markers with name tags; bonks, banks and trips home pop for a moment.
## Wherever a gizmo moved a cheese (a Cheese Express run, ReplayLog.cx) a
## rainbow chalk trail is drawn behind it as it goes, red where the first
## gizmo took it and violet where it ended, like the in-match gizmo paths
## (GizmoArcView). The chalk stays on the glass, settling paler after a while.
##
## 🟢 cost: one 128 x 64 texture, a handful of draw calls a frame, no shader
## and no meshes. Seeking applies or undoes only the voxel batches between
## the old and new time, and repaints only the columns they touched; the
## picture is never rebuilt whole while playing. The chalk dashes are cut
## once in setup; a frame draws each trail on screen in two calls.

const SX := VoxelWorld.SX
const SY := VoxelWorld.SY
const SZ := VoxelWorld.SZ
const SKY := Color("dcebf2")
const SOIL_LIGHT := Color("e3c896")
const SOIL_DARK := Color("8c673f")
const NEUTRAL := Color("5c4d3e")
const POP_MS := 900
const NAME_SIZE := 12
const CHALK_DASH := 0.9        # blocks of chalk per stroke...
const CHALK_GAP := 0.45        # ...and between strokes (GizmoArcView's dashes, a size up for the cutaway)
const CHALK_HUE_END := 0.78    # red (hue 0) where a gizmo took the cheese, violet where it ended
const CHALK_FRESH_MS := 8000   # a trail stays bright this long after its cheese stops...
const CHALK_OLD := 0.5         # ...then settles to this much (it never rubs out)
const CHALK_BREAK := 12.0      # a jump this far between two samples (a printer) is a gap, not a stroke

var log: ReplayLog
var at_ms := 0                       # the cursor: what's shown is the match at this moment
var view := Rect2(0, 0, SX, SY)      # the world (x, y) window shown, y up
var view_goal := Rect2(0, 0, SX, SY)
var focus_rat := -1                  # drawn bigger, with a gold ring
var show_names := true
var show_trails := true              # the rainbow chalk where gizmos moved cheese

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
var _trails: Array = []              # per gizmo-moved cheese run, by start time (_build_trails)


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
	_build_trails()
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
			if BANKS.has(what):
				_pops.append([t, "bank", ReplayLog.unpack_pos(log.ev[k + 3])])
			elif what in ["pickup", "vault_save", "boom"]:
				_pops.append([t, what, ReplayLog.unpack_pos(log.ev[k + 3])])
	_pop_ms = PackedInt32Array()
	for p: Array in _pops:
		_pop_ms.append(int(p[0]))


const BANKS := ["deposit", "express_bank", "moon_bank", "wheel_capture", "deposit_scrap"]   # effects that get a gold star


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
	if show_trails:
		_draw_trails(sc)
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


# ---------------------------------------------------------------- chalk trails

func _build_trails() -> void:
	## Cut each run into chalk dashes once: world (x, y) ends, the time the
	## cheese reached each end, and a colour by how far along the run it is.
	_trails.clear()
	for run: Dictionary in log.cheese_runs():
		var t: PackedInt32Array = run["t"]
		var p: PackedVector3Array = run["p"]
		var total := 0.0
		for i in range(1, p.size()):
			var d := Vector2(p[i].x - p[i - 1].x, p[i].y - p[i - 1].y).length()
			if d <= CHALK_BREAK:
				total += d
		if total < 0.5:
			continue   # (it hardly moved: nothing to draw)
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		var ta := PackedInt32Array()
		var tb := PackedInt32Array()
		var col := PackedColorArray()
		var box := Rect2(p[0].x, p[0].y, 0, 0)
		var s := 0.0
		var period := CHALK_DASH + CHALK_GAP
		for i in range(1, p.size()):
			var p0 := Vector2(p[i - 1].x, p[i - 1].y)
			var p1 := Vector2(p[i].x, p[i].y)
			var seg := p0.distance_to(p1)
			if seg > CHALK_BREAK or seg < 0.0001:
				continue
			box = box.expand(p1)
			var normal := (p1 - p0).orthogonal() / seg
			var k := floori(s / period)
			while float(k) * period < s + seg:
				var d0 := maxf(s, float(k) * period)
				var d1 := minf(s + seg, float(k) * period + CHALK_DASH)
				if d1 > d0:
					var f0 := (d0 - s) / seg
					var f1 := (d1 - s) / seg
					var wob := normal * sin(float(k) * 2.39) * 0.12   # (a hand-drawn wobble from the dash's number: no shimmer on a redraw)
					a.append(p0.lerp(p1, f0) + wob)
					b.append(p0.lerp(p1, f1) + wob)
					ta.append(roundi(lerpf(t[i - 1], t[i], f0)))
					tb.append(roundi(lerpf(t[i - 1], t[i], f1)))
					col.append(Color.from_hsv(CHALK_HUE_END * clampf((d0 + d1) * 0.5 / total, 0.0, 1.0), 0.72, 0.93))
				k += 1
			s += seg
		if not a.is_empty():
			_trails.append({"a": a, "b": b, "ta": ta, "tb": tb, "col": col, "t0": t[0], "t1": t[t.size() - 1],
				"box": box.grow(1.0), "t": t, "p": p, "team": run["team"]})


func trails_shown(ms: int) -> int:
	## How many trails have started by `ms` (for the tests).
	var n := 0
	for tr: Dictionary in _trails:
		if int(tr["t0"]) <= ms:
			n += 1
	return n


func _draw_trails(sc: float) -> void:
	if _trails.is_empty():
		return
	var w := clampf(sc * 0.3, 2.5, 6.0)
	var shown := view.grow(2.0)
	for tr: Dictionary in _trails:
		if int(tr["t0"]) > at_ms:
			break   # (by start time: none after this has begun)
		if not shown.intersects(tr["box"]):
			continue
		var a: PackedVector2Array = tr["a"]
		var b: PackedVector2Array = tr["b"]
		var ta: PackedInt32Array = tr["ta"]
		var tb: PackedInt32Array = tr["tb"]
		var cols: PackedColorArray = tr["col"]
		var n := ta.bsearch(at_ms, false)   # dashes the cheese has begun
		if n <= 0:
			continue
		var t1 := int(tr["t1"])
		var alpha := 1.0 if at_ms <= t1 else lerpf(1.0, CHALK_OLD, clampf(float(at_ms - t1) / CHALK_FRESH_MS, 0.0, 1.0))
		var pts := PackedVector2Array()
		pts.resize(n * 2)
		var c := PackedColorArray()
		c.resize(n)
		for i in n:
			var end := b[i]
			if tb[i] > at_ms:   # (the stroke it is drawing right now: only as far as the cheese)
				end = a[i].lerp(b[i], float(at_ms - ta[i]) / maxf(1.0, float(tb[i] - ta[i])))
			pts[i * 2] = to_screen(Vector3(a[i].x, a[i].y, 0))
			pts[i * 2 + 1] = to_screen(Vector3(end.x, end.y, 0))
			c[i] = Color(cols[i], alpha)
		var shadow := PackedVector2Array()
		shadow.resize(pts.size())
		for i in pts.size():
			shadow[i] = pts[i] + Vector2(1.0, 1.5)
		draw_multiline(shadow, Color(UiKit.INK, 0.22 * alpha), w + 1.5)
		draw_multiline_colors(pts, c, w)
		if at_ms <= t1:
			_draw_cheese_head(tr, sc)


func _draw_cheese_head(tr: Dictionary, sc: float) -> void:
	## The cheese itself, riding the front of its trail.
	var t: PackedInt32Array = tr["t"]
	var p: PackedVector3Array = tr["p"]
	var i := t.bsearch(at_ms, true)
	var at: Vector3
	if i <= 0:
		at = p[0]
	elif i >= t.size():
		at = p[p.size() - 1]
	elif p[i - 1].distance_to(p[i]) > CHALK_BREAK:
		at = p[i - 1] if at_ms - t[i - 1] < t[i] - at_ms else p[i]
	else:
		at = p[i - 1].lerp(p[i], float(at_ms - t[i - 1]) / maxf(1.0, float(t[i] - t[i - 1])))
	var s := to_screen(at + Vector3(0, 0.3, 0))
	var r := clampf(sc * 0.35, 3.5, 7.0)
	draw_circle(s + Vector2(1, 1.5), r, UiKit.SHADOW)
	draw_circle(s, r, UiKit.GOLD)
	draw_arc(s, r, 0, TAU, 16, UiKit.INK, 1.25)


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
