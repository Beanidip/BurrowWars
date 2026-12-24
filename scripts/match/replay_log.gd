class_name ReplayLog
extends RefCounted
## One match, recorded as events rather than video (the Ant Farm replay and
## the highlight reel are drawn from it). Only the authority records (solo,
## the host, a dedicated server); players' games are sent the finished log
## once, when the match ends (Net.send_replay). Nothing travels during play.
##
## Streams (all plain packed arrays, so the whole log goes through
## var_to_bytes and never decodes objects):
##  ev  PackedInt32Array  fixed rows of EV_W ints: [ms, kind, a, b, c]
##                        K_STAT  a rat, b key id, c amount  (every Match.tally / Match.count)
##                        K_BONK  a attacker, b target, c packed position
##                        K_SCORE a blue, b red
##                        K_PHASE a phase (PH_*), b extra (the winner on PH_END)
##                        K_DEATH a rat, b packed position (every Match.respawn)
##                        K_GEAR  a rat, b key id ("ability:<name>" or the equipped item)
##                        K_FX    a key id (the fx kind), b packed position, c team / data or -1
##  vx  PackedInt32Array  voxel edits batched per tick: ms, n, then n pairs
##                        [cell index, old | new << 8 | (who + 1) << 16]
##  ps  PackedByteArray   rat positions at SAMPLE_MS (5 Hz), delta-encoded:
##                        u32 ms, u8 count, then per rat u16 id, u8 flag,
##                        flag 0: 3 x s8 deltas, flag 1: 3 x s16 absolute,
##                        in 1/Q blocks; a keyframe (all absolute) every KEY_MS.
##  cx  PackedInt32Array  cheese a gizmo moved (a Cheese Express run), rows of
##                        CX_W: [ms, run, packed position, team + 1 | gizmos << 4],
##                        where it started, then every SAMPLE_MS, then where it
##                        was last (banked, picked up or stopped). The Ant Farm
##                        draws each run as a rainbow chalk trail. Optional: a
##                        log saved before it existed reads as no runs.
## `keys` is the string table the ids above point into. `meta` holds the
## settings (seed, mode, arena...), players, teams, version and the result.
## On disk: MAGIC, u32 raw size, then the var_to_bytes dictionary, zstd.

const VERSION := 1
const MAGIC := "BWRP"
const EV_W := 5
const CX_W := 4
const SAMPLE_MS := 200
const KEY_MS := 5000
const Q := 8.0
const MAX_BYTES := 16 * 1024 * 1024   # (a log bigger than this, unpacked, is refused)

enum { K_STAT = 1, K_BONK, K_SCORE, K_PHASE, K_DEATH, K_GEAR, K_FX }
enum { PH_START = 0, PH_SETUP_DROP, PH_END }

## fx kinds worth keeping: cheese changing hands and the big moments
const FX_KEEP := ["pickup", "deposit", "deposit_scrap", "express_bank", "moon_bank", "vault_save", "evicted", "alarm",
	"wheel_grab", "wheel_capture", "wheel_return", "streak", "mm_scrapped", "boom"]
## Match.count keys that tick every frame: not logged (they are seconds, not moments)
const COUNT_SKIP := ["air_s", "emote_s"]

var meta: Dictionary = {}
var keys := PackedStringArray()
var ev := PackedInt32Array()
var vx := PackedInt32Array()
var ps := PackedByteArray()
var cx := PackedInt32Array()

# recording state
var _key_ids: Dictionary = {}
var _pend := PackedInt32Array()      # this tick's voxel edits, flushed by tick()
var _pend_ms := 0
var _sp := StreamPeerBuffer.new()
var _last_q: Dictionary = {}         # rat id -> Vector3i last written (quantized)
var _next_sample := 0
var _next_key := 0
var _last_score := Vector2i(-99999, -99999)
var _cx_live: Dictionary = {}        # pickup uid -> its run number, while it is in Express State
var _cx_last: Dictionary = {}        # pickup uid -> [pos, team, gizmos] as of the last tick
var _cx_next := 0
var players: Dictionary = {}         # rat id -> [name, team, class, bot] (everyone seen)
var cost_usec := 0                   # time spent recording (for the budget check)
var ticks := 0
var finished := false
var _m: Match

# decoded (read side)
var _tracks: Dictionary = {}         # rat id -> {"t": PackedInt32Array, "p": PackedVector3Array}
var _runs: Array = []                # cheese_runs(), decoded once
var _runs_n := -1                    # (cx.size() they were decoded from)
var _decoded := false


# ---------------------------------------------------------------- recording

func begin(m: Match) -> void:
	_m = m
	_sp.big_endian = false
	meta = {
		"v": VERSION,
		"game": Net.game_version(),
		"protocol": Net.PROTOCOL,
		"settings": plain(m.settings),
		"mode": m.mode_name(),
		"seed": int(m.settings.get("seed", 1)),
		"goal": m.goal,
		"started": Time.get_datetime_string_from_system(true),
		"map_hash": map_hash(m.world.data),
	}
	_last_score = Vector2i(m.scores[0], m.scores[1])
	phase(PH_START, 0)


func key(s: String) -> int:
	var i: Variant = _key_ids.get(s)
	if i != null:
		return int(i)
	keys.append(s)
	_key_ids[s] = keys.size() - 1
	return keys.size() - 1


func ms() -> int:
	return int(round(_m.time * 1000.0)) if _m != null else 0


func row(kind: int, a: int, b := 0, c := 0) -> void:
	if finished:
		return
	ev.append(ms())
	ev.append(kind)
	ev.append(a)
	ev.append(b)
	ev.append(c)


func put(at_ms: int, kind: int, a: int, b := 0, c := 0) -> void:
	## A row at a given time (the tests and the fake match build logs by hand).
	ev.append_array([at_ms, kind, a, b, c])


func stat(rat: Rat, k: String, n: int) -> void:
	if rat != null and n != 0:
		row(K_STAT, rat.id, key(k), n)


func counted(rat: Rat, k: String, n: float) -> void:
	if rat != null and not COUNT_SKIP.has(k):
		row(K_STAT, rat.id, key(k), maxi(1, roundi(n)))


func bonk(by: Rat, target: Rat) -> void:
	row(K_BONK, by.id, target.id, pack_pos(target.position))


func death(rat: Rat) -> void:
	row(K_DEATH, rat.id, pack_pos(rat.position))


func gear(rat: Rat, what: String) -> void:
	if rat != null and what != "":
		row(K_GEAR, rat.id, key(what))


func phase(p: int, extra := 0) -> void:
	row(K_PHASE, p, extra)


func on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	if not FX_KEEP.has(kind):
		return
	row(K_FX, key(kind), pack_pos(pos), int(data) if (data is int) else -1)


func on_score() -> void:
	if _m == null:
		return
	var s := Vector2i(_m.scores[0], _m.scores[1])
	if s != _last_score:
		_last_score = s
		row(K_SCORE, s.x, s.y)


func on_block(cell: Vector3i, old_id: int, new_id: int) -> void:
	if finished:
		return
	var who := _m.edit_by if _m != null else -1
	_pend.append(cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y))
	_pend.append((old_id & 255) | ((new_id & 255) << 8) | (clampi(who + 1, 0, 65535) << 16))
	_pend_ms = ms()


func claim(cell: Vector3i, who: int) -> void:
	## A player built here (Match._mark_placed, straight after set_block): the
	## edit just made in this cell is theirs.
	var idx := cell.x + VoxelWorld.SX * (cell.z + VoxelWorld.SZ * cell.y)
	var i := _pend.size() - 2
	while i >= 0:
		if _pend[i] == idx:
			_pend[i + 1] = (_pend[i + 1] & 0xFFFF) | (clampi(who + 1, 0, 65535) << 16)
			return
		i -= 2


func tick(m: Match) -> void:
	## End of a Match tick: flush the voxel batch, sample positions at 5 Hz.
	var t0 := Time.get_ticks_usec()
	ticks += 1
	_flush()
	var now := ms()
	var sample := now >= _next_sample
	_track_cheese(m, now, sample)
	if sample:
		_next_sample = now + SAMPLE_MS
		var key_frame := now >= _next_key
		if key_frame:
			_next_key = now + KEY_MS
		_sample(m, now, key_frame)
	cost_usec += Time.get_ticks_usec() - t0


func _flush() -> void:
	if _pend.is_empty():
		return
	vx.append(_pend_ms)
	vx.append(_pend.size() / 2)
	vx.append_array(_pend)
	_pend.clear()


func _track_cheese(m: Match, now: int, sample: bool) -> void:
	## Cheese a gizmo is moving (Express State): its start the tick it begins,
	## a point each sample, and its last spot the tick it ends (banked, picked
	## up, or the streak cleared), so the trail reaches the base.
	var alive: Dictionary = {}
	for p in m.pickups:
		if not p.express:
			continue
		alive[p.uid] = true
		var run := int(_cx_live.get(p.uid, -1))
		if run < 0:
			run = _cx_next
			_cx_next += 1
			_cx_live[p.uid] = run
			cheese_row(now, run, p.express_start, p.express_team, p.express_n)
		_cx_last[p.uid] = [p.pos, p.express_team, p.express_n]
		if sample:
			cheese_row(now, run, p.pos, p.express_team, p.express_n)
	if _cx_live.size() == alive.size():
		return
	for uid: int in _cx_live.keys():
		if not alive.has(uid):
			var last: Array = _cx_last.get(uid, [])
			if last.size() == 3:
				cheese_row(now, int(_cx_live[uid]), last[0], int(last[1]), int(last[2]))
			_cx_live.erase(uid)
			_cx_last.erase(uid)


func cheese_row(at_ms: int, run: int, pos: Vector3, team: int, gizmos: int) -> void:
	## One point of a gizmo-moved cheese's run (also how the fake match draws its own).
	if finished:
		return
	cx.append_array([at_ms, run, pack_pos(pos), clampi(team + 1, 0, 15) | (clampi(gizmos, 0, 255) << 4)])


func _note_player(r: Rat) -> void:
	## Whose rat this is: the player's, over any bot that had it before or after.
	if not players.has(r.id):
		players[r.id] = [r.display_name.left(24), r.team, r.class_id, r.is_bot]
	elif not r.is_bot and (bool(players[r.id][3]) or String(players[r.id][0]) != r.display_name.left(24)):
		players[r.id] = [r.display_name.left(24), players[r.id][1], r.class_id, false]   # (the team its first tunnels were dug for)


func _sample(m: Match, now: int, key_frame: bool) -> void:
	var list: Array[Rat] = []
	for r in m.rats:
		if not (r is Automaton):
			list.append(r)
	_sp.put_u32(now)
	_sp.put_u8(mini(list.size(), 255))
	for i in mini(list.size(), 255):
		var r := list[i]
		_note_player(r)
		var q := Vector3i(roundi(r.position.x * Q), roundi(r.position.y * Q), roundi(r.position.z * Q))
		_sp.put_u16(r.id & 0xFFFF)
		var last: Variant = _last_q.get(r.id)
		var d := q - (last as Vector3i) if last != null else Vector3i.ZERO
		if key_frame or last == null or absi(d.x) > 127 or absi(d.y) > 127 or absi(d.z) > 127:
			_sp.put_u8(1)
			_sp.put_16(clampi(q.x, -32768, 32767))
			_sp.put_16(clampi(q.y, -32768, 32767))
			_sp.put_16(clampi(q.z, -32768, 32767))
		else:
			_sp.put_u8(0)
			_sp.put_8(d.x)
			_sp.put_8(d.y)
			_sp.put_8(d.z)
		_last_q[r.id] = q


func shown_scores(blue: int, red: int) -> Vector2i:
	## Two scores of this match the way its own scoreboard showed them.
	var mode := String(meta.get("mode", ""))
	return Vector2i(Match.points_to_show(blue, int(meta.get("goal", 0)), mode), Match.points_to_show(red, int(meta.get("goal", 0)), mode))


static func when(started: String, bias_min := 9999) -> String:
	## A log's start ("2026-12-24T06:05:09", UTC) on this computer's clock.
	if started.length() < 19:
		return started.replace("T", " ").left(16)
	if bias_min == 9999:
		bias_min = int(Time.get_time_zone_from_system()["bias"])
	return Time.get_datetime_string_from_unix_time(Time.get_unix_time_from_datetime_string(started) + bias_min * 60, true).left(16)


func final_scores() -> Vector2i:
	var sc: Array = meta.get("scores", [0, 0])
	return shown_scores(int(sc[0]), int(sc[1])) if sc.size() > 1 else Vector2i.ZERO


func finish(m: Match) -> void:
	if finished:
		return
	_flush()
	if m != null:
		on_score()
		phase(PH_END, m.winner)
		for r in m.rats:
			if not (r is Automaton):
				_note_player(r)
		meta["duration_ms"] = ms()
		meta["winner"] = m.winner
		meta["scores"] = [m.scores[0], m.scores[1]]
	finished = true
	ps = _sp.data_array
	var pl: Array = []
	for id: int in players:
		var p: Array = players[id]
		pl.append({"id": id, "name": String(p[0]), "team": int(p[1]), "class": String(p[2]), "bot": bool(p[3])})
	meta["players"] = pl
	meta["teams"] = Match.TEAM_NAMES.duplicate()
	meta["record_usec"] = cost_usec
	meta["record_ticks"] = ticks
	_m = null


# ---------------------------------------------------------------- packing

static func pack_pos(p: Vector3) -> int:
	## x and z to 1/8 block in 10 bits, y in 10 bits (y + 8 so a fall below 0 still packs)
	var x := clampi(roundi(p.x * Q), 0, 1023)
	var y := clampi(roundi((p.y + 8.0) * Q / 1.0), 0, 1023)
	var z := clampi(roundi(p.z * Q), 0, 1023)
	return x | (y << 10) | (z << 20)


static func unpack_pos(v: int) -> Vector3:
	return Vector3(float(v & 1023) / Q, float((v >> 10) & 1023) / Q - 8.0, float((v >> 20) & 1023) / Q)


static func plain(v: Variant) -> Variant:
	## Settings without anything var_to_bytes can't keep (objects, callables).
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			var pv: Variant = plain(v[k])
			if pv != null or v[k] == null:
				out[k] = pv
		return out
	if v is Array:
		var a: Array = []
		for e: Variant in v:
			a.append(plain(e))
		return a
	if v is Object or v is Callable or v is Signal:
		return null
	return v


static func map_hash(data: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(data)
	return h.finish().hex_encode()


func to_dict() -> Dictionary:
	return {"v": VERSION, "meta": meta, "keys": keys, "ev": ev, "vx": vx, "ps": ps, "cx": cx}


func to_bytes() -> PackedByteArray:
	var raw := var_to_bytes(to_dict())
	var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var out := MAGIC.to_ascii_buffer()
	var n := PackedByteArray()
	n.resize(4)
	n.encode_u32(0, raw.size())
	out.append_array(n)
	out.append_array(z)
	return out


static func from_bytes(b: PackedByteArray) -> ReplayLog:
	if b.size() < 8 or b.slice(0, 4).get_string_from_ascii() != MAGIC:
		return null
	var raw_size := b.decode_u32(4)
	if raw_size <= 0 or raw_size > MAX_BYTES:
		return null
	var raw := b.slice(8).decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != raw_size:
		return null
	return from_dict(bytes_to_var(raw))   # (never decodes objects)


static func from_dict(d: Variant) -> ReplayLog:
	if not (d is Dictionary):
		return null
	if not (d.get("meta") is Dictionary and d.get("keys") is PackedStringArray and d.get("ev") is PackedInt32Array \
			and d.get("vx") is PackedInt32Array and d.get("ps") is PackedByteArray):
		return null
	if int(d.get("v", 0)) != VERSION or (d["ev"] as PackedInt32Array).size() % EV_W != 0:
		return null
	var c: Variant = d.get("cx", PackedInt32Array())   # (absent in a log saved before the chalk trails)
	if not (c is PackedInt32Array) or (c as PackedInt32Array).size() % CX_W != 0:
		return null
	var out := ReplayLog.new()
	out.meta = d["meta"]
	out.keys = d["keys"]
	out.ev = d["ev"]
	out.vx = d["vx"]
	out.ps = d["ps"]
	out.cx = c
	out.finished = true
	for i in out.keys.size():
		out._key_ids[out.keys[i]] = i
	if not out._valid_vx():
		return null
	return out


func _valid_vx() -> bool:
	var i := 0
	var n := VoxelWorld.SX * VoxelWorld.SY * VoxelWorld.SZ
	while i < vx.size():
		if i + 2 > vx.size():
			return false
		var c := vx[i + 1]
		if c < 0 or i + 2 + c * 2 > vx.size():
			return false
		for j in c:
			var idx := vx[i + 2 + j * 2]
			if idx < 0 or idx >= n:
				return false
		i += 2 + c * 2
	return true


# ---------------------------------------------------------------- reading

func duration_ms() -> int:
	return int(meta.get("duration_ms", 0))


func player(id: int) -> Dictionary:
	for p: Variant in meta.get("players", []):
		if p is Dictionary and int(p.get("id", -1)) == id:
			return p
	return {}


func name_of(id: int) -> String:
	return String(player(id).get("name", "Rat %d" % id))


func player_named(n: String) -> bool:
	for p: Variant in meta.get("players", []):
		if p is Dictionary and String(p.get("name", "")) == n:
			return true
	return false


func team_of(id: int) -> int:
	return int(player(id).get("team", -1))


func key_name(i: int) -> String:
	return keys[i] if i >= 0 and i < keys.size() else ""


func rows(kind: int) -> Array:
	## Every event of one kind as [ms, a, b, c].
	var out: Array = []
	for i in range(0, ev.size(), EV_W):
		if ev[i + 1] == kind:
			out.append([ev[i], ev[i + 2], ev[i + 3], ev[i + 4]])
	return out


func stat_rows(k: String) -> Array:
	## [ms, rat, amount] for one tally key.
	var out: Array = []
	var id: Variant = _key_ids.get(k)
	if id == null:
		return out
	for i in range(0, ev.size(), EV_W):
		if ev[i + 1] == K_STAT and ev[i + 3] == int(id):
			out.append([ev[i], ev[i + 2], ev[i + 4]])
	return out


func edit_count() -> int:
	var n := 0
	var i := 0
	while i < vx.size():
		n += vx[i + 1]
		i += 2 + vx[i + 1] * 2
	return n


func apply_all(data: PackedByteArray) -> void:
	## Play every voxel edit onto `data` (the map at the start of the recording).
	var i := 0
	while i < vx.size():
		var c := vx[i + 1]
		for j in c:
			data[vx[i + 2 + j * 2]] = (vx[i + 3 + j * 2] >> 8) & 255
		i += 2 + c * 2


func undo_all(data: PackedByteArray) -> void:
	## The other way: the map at the end back to the map at the start.
	var starts := PackedInt32Array()
	var i := 0
	while i < vx.size():
		starts.append(i)
		i += 2 + vx[i + 1] * 2
	for s in range(starts.size() - 1, -1, -1):
		var b := starts[s]
		var c := vx[b + 1]
		for j in range(c - 1, -1, -1):
			data[vx[b + 2 + j * 2]] = vx[b + 3 + j * 2] & 255


func decode_positions() -> void:
	if _decoded:
		return
	_decoded = finished   # (while still recording, read what's there so far, every time)
	_tracks = {}
	var src := ps if finished else _sp.data_array
	var sp := StreamPeerBuffer.new()
	sp.data_array = src
	var last: Dictionary = {}
	var ts: Dictionary = {}   # rat id -> Array of times (Arrays are references; packed arrays are values, so they're made at the end)
	var pp: Dictionary = {}   # rat id -> Array of positions
	while sp.get_position() + 5 <= src.size():
		var t := sp.get_u32()
		var n := sp.get_u8()
		var broken := false
		for k in n:
			if sp.get_position() + 3 > src.size():
				broken = true
				break
			var id := sp.get_u16()
			var flag := sp.get_u8()
			var q: Vector3i
			if flag == 1:
				q = Vector3i(sp.get_16(), sp.get_16(), sp.get_16())
			else:
				var base: Variant = last.get(id)
				if base == null:
					broken = true
					break
				q = (base as Vector3i) + Vector3i(sp.get_8(), sp.get_8(), sp.get_8())
			last[id] = q
			if not ts.has(id):
				ts[id] = []
				pp[id] = []
			(ts[id] as Array).append(t)
			(pp[id] as Array).append(Vector3(q) / Q)
		if broken:
			break   # (a damaged stream: keep what came before)
	for id: int in ts:
		_tracks[id] = {"t": PackedInt32Array(ts[id]), "p": PackedVector3Array(pp[id])}


func track_ids() -> Array:
	decode_positions()
	return _tracks.keys()


func track(id: int) -> Dictionary:
	decode_positions()
	return _tracks.get(id, {})


func pos_at(id: int, at_ms: int) -> Variant:
	## Where a rat was (between samples, blended; a jump of over 3 blocks
	## snaps). null before its first sample or long after its last.
	decode_positions()
	var tr: Dictionary = _tracks.get(id, {})
	if tr.is_empty() or (tr["t"] as PackedInt32Array).is_empty():
		return null
	var t: PackedInt32Array = tr["t"]
	var p: PackedVector3Array = tr["p"]
	var i := t.bsearch(at_ms, true)   # first sample at or after at_ms
	if i <= 0:
		return p[0] if at_ms >= t[0] - SAMPLE_MS else null
	if i >= t.size():
		return p[p.size() - 1] if at_ms - t[t.size() - 1] <= SAMPLE_MS * 3 else null
	var a := p[i - 1]
	var b := p[i]
	if a.distance_to(b) > 3.0:
		return a if at_ms - t[i - 1] < t[i] - at_ms else b
	var f := float(at_ms - t[i - 1]) / maxf(1.0, float(t[i] - t[i - 1]))
	return a.lerp(b, f)


func cheese_runs() -> Array:
	## Every gizmo-moved cheese run, by start time: {"t": PackedInt32Array,
	## "p": PackedVector3Array, "team": int, "gizmos": int (the most it met)}.
	if _runs_n == cx.size():
		return _runs
	_runs_n = cx.size()
	var by: Dictionary = {}
	for i in range(0, cx.size(), CX_W):
		var run := cx[i + 1]
		if not by.has(run):
			by[run] = {"t": [], "p": [], "team": -1, "gizmos": 0}
		var r: Dictionary = by[run]
		var t: Array = r["t"]
		if not t.is_empty() and cx[i] < int(t.back()):
			continue   # (out of order: a damaged log)
		t.append(cx[i])
		(r["p"] as Array).append(unpack_pos(cx[i + 2]))
		r["team"] = (cx[i + 3] & 15) - 1
		r["gizmos"] = maxi(int(r["gizmos"]), cx[i + 3] >> 4)
	_runs = []
	for run: int in by:
		var r: Dictionary = by[run]
		if (r["t"] as Array).size() >= 2:
			_runs.append({"t": PackedInt32Array(r["t"]), "p": PackedVector3Array(r["p"]), "team": r["team"], "gizmos": r["gizmos"]})
	_runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["t"] as PackedInt32Array)[0] < (b["t"] as PackedInt32Array)[0])
	return _runs
