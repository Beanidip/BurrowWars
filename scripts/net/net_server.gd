class_name NetServer
extends Node
## The authority's side of a networked match. Lives next to the real Match
## (in a host's GameSession or in a DedicatedServer) and:
##  - seats joining players in a rat (taking over a bot), and hands the rat
##    back to a bot when they leave;
##  - executes their requests through the normal validated Match methods;
##  - accepts their own rat's movement, within a speed limit and the
##    physics checks in AntiCheat (no noclip, flying or hovering), and rate
##    limits everything a player sends;
##  - streams terrain changes, effects and toasts (reliable), a 20 Hz
##    snapshot of everything that moves (unreliable), and each player's
##    private inventory (reliable, 4 Hz);
##  - tells a player whenever the authority itself moved their rat
##    (bonk, blast, trap, respawn...), so their game follows.

const SNAP_EVERY := 3          # physics frames per snapshot (60 Hz / 3 = 20 Hz)
const PRIVATE_EVERY := 15      # 4 Hz
const MAX_SPEED := Config.MAX_RUN_SPEED + 6.0   # blocks/s a rat may legitimately cover (run cap plus slack; falls and springs are lower)
const MAX_RATS := 32           # 16v16
const LOAD_WAIT := 15.0        # seconds the bots wait for the players still loading once someone is in

var m: Match
var seats: Dictionary = {}     # peer id -> Rat
var _loading: Dictionary = {}  # peer id -> true: here since the start, not loaded in yet (the bots wait: _step_hold)
var _started := false          # the bots have been let go; players who join later don't stop them
var _load_left := LOAD_WAIT
var _blocks := PackedInt32Array()
var _micro: Dictionary = {}    # Vector3i -> true
var _gates: Dictionary = {}    # Vector3i -> true (gate layers that changed)
var _fx: Array = []
var _toasts: Array = []
var _won := -1
var _frame := 0
var _last_input: Dictionary = {}   # peer id -> msec of the last accepted input
var _kicked: Dictionary = {}         # peer id -> true: put back since its last private packet
var _was_held: Dictionary = {}       # peer id -> true: carried (Grapple Gloves) at the last tick
var _dirty_private: Dictionary = {}
const SLOW_REPEAT := 20            # snapshots a changed slow list is repeated in (1 s)
var _slow_sig: Dictionary = {}     # slow snapshot key -> hash of what was last sent
var _slow_left: Dictionary = {}    # slow snapshot key -> snapshots it still goes in
var _fx_t: Dictionary = {}         # "peer:kind" -> msec of the last effect that peer reported
var ac := AntiCheat.new()          # movement checks, rate limits and strikes
var perf := [0, 0, 0]              # _physics_process timing (corrections, events, snapshots): [usec total, worst, ticks]
var inputs := {"ok": 0, "dropped": 0, "stale": 0, "moved": 0, "bad": 0}   # movement reports, for health lines
var max_players := Net.HOST_MAX_CLIENTS   # connected players (a dedicated server raises it to Net.MAX_CLIENTS)
var _roster_sig := ""              # rats' names as last sent
var _roster_left := 0              # snapshots that still carry the names after a change
var _snaps := 0
var next_in := -1.0                # a dedicated server: seconds until its next round, shown on the results screen
const TEAM_FX := ["route_alert", "jam_alert", "ping_hoarse"]   # effects for one team only (their data is that team): see fx_for_team
const CLIENT_FX := ["spring", "jetpack", "dash", "jump", "land", "splash", "splash_out", "shield", "double_jump", "glide", "mantle"]


func _ready() -> void:
	process_physics_priority = 10   # after Match.step in the same frame
	m.networked = true
	m.world.block_changed.connect(_on_block)
	m.world.block_changed.connect(func(cell: Vector3i, _old: int, new_id: int) -> void: ac.note_block(cell, new_id))
	m.world.micro_changed.connect(_on_micro)
	m.world.gate_layer_changed.connect(func(c: Vector3i) -> void: _gates[c] = true)
	m.fx.connect(func(kind: String, pos: Vector3, data: Variant) -> void: _fx.append([kind, pos, data]))
	m.toast.connect(func(text: String, team: int) -> void: _toasts.append([text, team]))
	m.notice.connect(_send_notice)
	m.won.connect(func(team: int) -> void: _won = team)
	Net.server = self
	# a new round: everyone already connected gets a seat in the new match
	for id: int in Net.hellos.keys():
		on_hello(id, Net.hellos[id])


func _exit_tree() -> void:
	if Net.server == self:
		Net.server = null


func player_count() -> int:
	return seats.size()


# ---------------------------------------------------------------- seating

static func whole(v: Variant, instead: int) -> int:
	## A whole number from a player's game, or `instead` when it sent something else.
	return int(v) if v is int or (v is float and is_finite(v)) else instead


func on_hello(id: int, hello: Dictionary) -> void:
	if seats.has(id):
		return
	var addr := Net.peer_address(id)
	if addr != "" and Net.banned.has(addr):
		Log.info("net: peer %d refused: banned (%s)" % [id, addr])
		Net.drop_peer(id, "You are banned from this server until it restarts.")
		return
	if seats.size() >= max_players:
		Net.drop_peer(id, "The server is full (%d players)." % max_players)   # (told why, then let go: a refused peer must not keep a slot)
		return
	var pname := Net.clean_name(hello.get("name", ""))
	if pname == "":
		pname = "Rat %d" % (id % 1000)
	pname = _unique(pname)
	var want := whole(hello.get("team"), -1)
	if want != 0 and want != 1:
		want = _smaller_team()
	var cls: String = hello["class"] if hello.get("class") is String else "digger"
	if m.free_mode and not m.lobby:
		cls = "maestro"
	elif not ClassDefs.ORDER.has(cls):
		cls = "digger"
	var rat := _free_bot(want)
	if rat == null and not m.free_mode:
		rat = _free_bot(1 - want)
	if rat == null:
		if m.rats.size() >= MAX_RATS:
			Net.drop_peer(id, "The server is full.")
			return
		if not m.lobby and not m.free_mode and not m.menagerie.on:   # (nobody seated yet: keep the teams the size they should be)
			var size := int(m.settings.get("team_size", 0))
			var on := func(t: int) -> int: return m.rats.filter(func(r: Rat) -> bool: return r.team == t).size()
			if size > 0 and int(on.call(want)) >= size and int(on.call(1 - want)) < int(on.call(want)):
				want = 1 - want
		rat = m.spawn_rat(want if m.lobby or not m.free_mode else 0, cls, false)
	m.make_player(rat, id, pname)
	rat.hat = Hats.clean(hello.get("hat", ""))
	rat.stock = PaperStocks.clean(hello.get("stock", ""))
	if rat.class_id != cls:
		rat.take_seat_as(cls)   # (the bot's leftover kit goes; the player's own class kit comes)
	if m.lobby:
		rat.gear = "jetpack"
	if not m.in_base(rat) and not m.free_mode:
		m.respawn(rat)   # take over the seat at home, not wherever the bot was
	# each seat counts its corrections from a fresh random number, so reports
	# a player's game sent in the previous round (or the lobby) are stale here
	rat.net_kick = randi_range(1, 1 << 30)
	rat.net_pre = Match.net_state(rat)
	seats[id] = rat
	wait_for_player(id)
	_last_input[id] = Time.get_ticks_msec()
	ac.forget(id)
	ac.reset(id, rat)
	Net.send_welcome(id, {
		"settings": m.settings,
		"rat": rat.id,
		"snap": team_only(_snapshot(true), rat.team),
		"private": _private(rat),
		"kick": rat.net_kick,
		"server": String(m.settings.get("server_name", "")),
	}, m.world.snapshot())
	m.toast.emit("%s joined the %s team" % [pname, Match.TEAM_NAMES[rat.team]], -1)
	Log.info("net: peer %d seated as %s (rat %d, team %d)" % [id, pname, rat.id, rat.team])


func wait_for_player(id: int) -> void:
	## A player took a seat: at the start of a match the bots wait for them (_step_hold).
	if not _started:
		_loading[id] = true
		m.bot_holds["net"] = true


func _step_hold(dt: float) -> void:
	## The start of a match: the bots stand still until the players who were
	## there from the start have loaded in. With nobody in yet they wait as long
	## as it takes; once someone is, a slow loader gets LOAD_WAIT seconds more.
	if _started:
		return
	if m.bot_holds.has("local"):
		return   # (the host's own loading screen is still up)
	if seats.size() <= _loading.size() and not _host_plays():
		return
	_load_left -= dt
	if _loading.is_empty() or _load_left <= 0.0:
		_started = true
		_loading.clear()
		m.bot_holds.erase("net")


func _host_plays() -> bool:
	## Someone plays on this machine too (a hosted game, not a dedicated server).
	for r in m.rats:
		if not r.is_bot and r.net_peer == 0:
			return true
	return false


func on_peer_left(id: int) -> void:
	var seat: Variant = seats.get(id)   # (untyped: the rat may be freed already)
	seats.erase(id)
	_loading.erase(id)
	if seats.is_empty() and not _host_plays():
		m.bots_paused = false   # (whoever paused them is gone)
		_started = false   # (an empty dedicated server: the bots wait for the next player too)
		_load_left = LOAD_WAIT
	_last_input.erase(id)
	ac.forget(id)
	_kicked.erase(id)
	for k: String in CLIENT_FX:
		_fx_t.erase("%d:%s" % [id, k])
	if seat == null or not is_instance_valid(seat):
		return
	var rat := seat as Rat
	var who := rat.display_name
	m.siege.release(rat)
	m.release_grip(rat)   # (whoever they carried, or who carried them, lets go)
	if m.free_mode:
		m.remove_rat(rat)
	else:
		m.make_bot(rat)
	m.toast.emit("%s left. %s" % [who, "" if m.free_mode else "A bot takes their place."], -1)


func _free_bot(team: int) -> Rat:
	for r in m.rats:
		if r.is_bot and r.team == team:
			return r
	return null


func _smaller_team() -> int:
	var humans := [0, 0]
	for r in m.rats:
		if not r.is_bot:
			humans[r.team] += 1
	return 0 if humans[0] <= humans[1] else 1


func _unique(pname: String) -> String:
	var taken := {}
	for r in m.rats:
		taken[r.display_name] = true
	var out := pname
	var n := 2
	while taken.has(out):
		out = "%s %d" % [pname.substr(0, Net.NAME_MAX - 3), n]
		n += 1
	return out


var _zip_told: Dictionary = {}   # peer id -> the Zip-Line its rat was last told it is riding


# ---------------------------------------------------------------- movement

func on_input(id: int, pkt: Dictionary) -> void:
	var rat: Rat = seats.get(id)
	if rat == null:
		return
	if not ac.allow(id, "input"):
		inputs["dropped"] += 1
		return
	if rat.held_by >= 0 or rat.in_barrel >= 0 or rat.printing > 0.0 or rat.zip >= 0 or rat.clip_t > 0.0:
		return   # going through a printer, carried (Grapple Gloves), in a cannon's barrel, on a Zip-Line or in a catapult's jaws: the server moves this rat, whatever its game says
	if whole(pkt.get("k"), -1) != rat.net_kick:
		inputs["stale"] += 1
		return   # sent before the player saw our last correction: stale
	if (whole(pkt.get("f"), 0) & 128) == 0:
		_loading.erase(id)   # (their loading screen is gone: see _step_hold)
	if rat.net_dirty or Match.net_state(rat) != rat.net_pre:
		inputs["moved"] += 1
		return   # the server moved the rat since (a respawn, a bonk...): its correction goes out next tick
	var p: Variant = pkt.get("p")
	var v: Variant = pkt.get("v")
	if not (p is Vector3) or not (v is Vector3) or not (pkt.get("y") is float) or not is_finite(pkt["y"]):
		return
	var pos: Vector3 = p
	if not pos.is_finite() or not (v as Vector3).is_finite():
		return
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - int(_last_input.get(id, now))) / 1000.0, 0.0, 1.0)
	_last_input[id] = now
	if _lifted_out(rat, pos):
		ac.moved_by_world(id, rat, pos, now)   # (the ground filled in under it: the same way out the server would take)
	else:
		var limit := max_speed(rat) * dt + 1.5
		if pos.distance_to(rat.position) > limit or pos.y < -6.0 or pos.x < -2.0 or pos.z < -2.0 \
				or pos.x > VoxelWorld.SX + 2.0 or pos.z > VoxelWorld.SZ + 2.0 or pos.y > VoxelWorld.SY + 30.0:
			_correct(id, rat, "moved %.1f blocks in %.2f s" % [pos.distance_to(rat.position), dt], pos)   # too far, too fast
			inputs["bad"] += 1
			return
		var bad := ac.check_move(id, rat, pos, now)
		if bad != "":
			_correct(id, rat, bad, pos)
			inputs["bad"] += 1
			return
	inputs["ok"] += 1
	var regen := Config.STAMINA_REGEN * dt * (Config.SHROOM_REGEN if rat.shroom_t > 0.0 else 1.0) + 0.5   # stamina refills no faster than it does (a little slack for reports that bunch up)
	rat.stamina = clampf(float(pkt.get("s", rat.stamina)), 0.0, minf(rat.max_stamina(), rat.stamina + regen)) \
		if pkt.get("s") is float and is_finite(pkt["s"]) else rat.stamina
	rat.position = pos
	rat.vel = (v as Vector3).limit_length(60.0)
	rat.yaw = float(pkt["y"])
	var f := whole(pkt.get("f"), 0)
	rat.on_floor = (f & 1) != 0
	rat.on_ladder = (f & 2) != 0
	rat.in_water = (f & 4) != 0
	rat.flying = (f & 8) != 0 and bool(rat.cls["fly"])
	rat.glider_open = (f & 32) != 0 and rat.gear == "glider"
	if (f & 64) != 0 and rat.gear == "magnet" and rat.magnet_t <= 0.0 and rat.gear_cd <= 0.0:
		# the Magnet press (the client keeps the bit up while its pull runs; one press a cooldown)
		rat.magnet_t = Config.MAGNET_TIME
		rat.gear_cd = Config.MAGNET_TIME + Config.MAGNET_COOLDOWN
		rat.magnet_fired = true
	rat.gliding = (f & 16) != 0 and rat.glider_open and not rat.on_floor
	if pkt.get("a") is String and String(pkt["a"]) != "":
		rat.play_action(String(pkt["a"]), 0.3)
	if pkt.get("fx") is Array:
		for kind: Variant in pkt["fx"]:
			var key := "%d:%s" % [id, kind]
			if kind is String and CLIENT_FX.has(kind) and now - int(_fx_t.get(key, 0)) > 150:
				_fx_t[key] = now      # at most a few per second, whatever a client claims
				if kind == "shield" and not m.raise_shield(rat):
					continue          # no shield, or not ready: nothing to show
				m.fx.emit(String(kind), rat.position, null)
				m.menagerie.on_motion(rat, String(kind))
	rat.net_pre = Match.net_state(rat)


func on_aim(id: int, yaw: float, pitch: float) -> void:
	var rat: Rat = seats.get(id)
	if rat != null and is_finite(yaw) and is_finite(pitch) and ac.allow(id, "aim"):
		m.siege.aim(rat, yaw, pitch)


func _send_kick(id: int, rat: Rat) -> void:
	rat.net_kick += 1
	_kicked[id] = true
	if _was_held.erase(id):
		_dirty_private[id] = true   # (thrown or dropped: that nobody holds them goes out with it)
	rat.net_pre = Match.net_state(rat)
	ac.reset(id, rat)   # wherever the server put the rat is legal, at the speed it gave it
	if Net.connected(id):
		Net._s_kick.rpc_id(id, {"k": rat.net_kick, "p": rat.position, "v": rat.vel, "st": rat.stun, "kn": rat.knock,
			"sl": rat.slow, "sa": rat.stamina, "fl": rat.flying, "ib": rat.in_barrel, "pr": rat.printing, "zp": rat.zip, "ct": rat.clip_t, "cp": rat.clip_at})


static func max_speed(rat: Rat) -> float:
	## The fastest a rat can legitimately move: running flat out while a
	## spring (Super Springs too) throws it up, or falling flat out.
	var up := Config.SPRING_MAX_UP * rat.spring_scale
	return maxf(MAX_SPEED, Vector2(up, Config.MAX_RUN_SPEED).length() + 4.0)


static func _lifted_out(rat: Rat, pos: Vector3) -> bool:
	## Was this report the rat's game stepping it out of ground that filled in
	## where the server last had it? (Rat.unstick from there, run here on the
	## server's own copy of the world, lands on the same spot.)
	if not rat.blocked_at(rat.position):
		return false
	var keep := rat.position
	rat.unstick()
	var way_out := rat.position
	rat.position = keep
	return way_out.distance_to(pos) < 0.75


static func _v(p: Vector3) -> String:
	return "-" if not p.is_finite() else "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


func _correct(id: int, rat: Rat, reason: String, reported := Vector3.INF) -> void:
	## A move the rat couldn't have made: back to where it last was legally.
	var to := ac.good_position(id, rat)
	var detail := "%s (reported %s, server had %s, put back to %s)" % [reason, _v(reported), _v(rat.position), _v(to)]
	rat.position = to
	if rat.blocked_at(rat.position):
		rat.unstick()   # the ground there was filled in since: never put a rat back inside it
	rat.vel = Vector3.ZERO
	_send_kick(id, rat)
	if ac.strike(id, detail):
		Log.warn("anti-cheat: removing peer %d (%s): %s" % [id, rat.display_name, ", ".join(ac.recent(id))])
		Net.drop_peer(id, "Removed by the server: your game kept making moves that aren't possible here (%s). If you're not cheating, check your connection and join again." % reason)


# ---------------------------------------------------------------- requests

static func _ok(a: Array, types: Array) -> bool:
	if a.size() != types.size():
		return false
	for i in types.size():
		if typeof(a[i]) != int(types[i]):
			return false
	return true


static func _aim(raw: Variant) -> Variant:
	## A client's aim dictionary, or null if it is malformed.
	if not (raw is Dictionary):
		return null
	var d: Dictionary = raw
	if d.is_empty():
		return {}
	if not (d.get("cell") is Vector3i) or not (d.get("normal") is Vector3i):
		return null
	var n: Vector3i = d["normal"]
	if absi(n.x) + absi(n.y) + absi(n.z) != 1:
		return null
	var out := {"cell": d["cell"], "normal": n}
	if d.get("point") is Vector3 and (d["point"] as Vector3).is_finite():
		out["point"] = d["point"]
	return out


func on_act(id: int, method: String, a: Array) -> void:
	var seat: Variant = seats.get(id)
	if seat == null or not is_instance_valid(seat) or not ac.allow(id, "act"):
		return
	var rat := seat as Rat
	var res: Variant = null
	match method:
		"try_dig":
			if _ok(a, [TYPE_VECTOR3I]):
				m.try_dig(rat, a[0])
		"ground_pound":
			if _ok(a, [TYPE_VECTOR3I]):
				m.ground_pound(rat, a[0])
		"place_bubble":
			if _ok(a, [TYPE_VECTOR3I]):
				m.place_bubble(rat, a[0])
		"emote":
			if _ok(a, [TYPE_STRING]):
				m.emote(rat, a[0])
		"ping":
			if _ok(a, [TYPE_STRING, TYPE_VECTOR3, TYPE_INT]) and (a[1] as Vector3).is_finite():
				res = m.pings.send(rat, a[0], a[1], a[2])
		"mm_ready":
			res = m.menagerie.vote_ready(rat)
		"try_bonk":
			if _ok(a, [TYPE_INT]):
				var target := m.rat_by_id(a[0])
				if target != null:
					m.try_bonk(rat, target)
		"ring_bell":
			res = m.ring_bell(rat)
		"map_use":
			if _ok(a, [TYPE_INT]):
				res = m.mapg.use(rat, a[0])
		"bonk_auto":
			if _ok(a, [TYPE_INT]):
				m.menagerie.bonk_auto(rat, m.menagerie.by_uid(a[0]))
		"bonk_windup":
			if _ok(a, [TYPE_INT]):
				var w := m.windup.by_uid(a[0])
				if w != null:
					m.windup.try_bonk(rat, w)
		"try_place_mat":
			if _ok(a, [TYPE_VECTOR3I, TYPE_STRING]):
				res = m.try_place_mat(rat, a[0], a[1])
		"try_paint_block":
			if _ok(a, [TYPE_VECTOR3I, TYPE_INT]):
				res = m.try_paint_block(rat, a[0], a[1])
		"try_place_paint":
			if _ok(a, [TYPE_VECTOR3I, TYPE_INT]):
				res = m.try_place_paint(rat, a[0], a[1])
		"try_use_equipped":
			if _ok(a, [TYPE_DICTIONARY, TYPE_VECTOR3, TYPE_BOOL, TYPE_VECTOR3]):
				var aim: Variant = _aim(a[0])
				var look: Vector3 = a[1]
				if aim != null and look.is_finite() and look.length() > 0.01 and (a[3] as Vector3).is_finite():
					res = m.try_use_equipped(rat, aim, look.normalized(), a[2], a[3])
		"try_place_pinned":
			if _ok(a, [TYPE_VECTOR3I, TYPE_VECTOR3]) and (a[1] as Vector3).is_finite():
				res = m.try_place_pinned(rat, a[0], a[1])
		"try_chisel_remove":
			if _ok(a, [TYPE_VECTOR3I, TYPE_VECTOR3I]):
				res = m.try_chisel_remove(rat, a[0], a[1])
		"try_chisel_add":
			if _ok(a, [TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_STRING, TYPE_INT]):
				res = m.try_chisel_add(rat, a[0], a[1], a[2], a[3])
		"try_paste":
			if _ok(a, [TYPE_DICTIONARY, TYPE_VECTOR3I]):
				var raw: Dictionary = a[0]
				if raw.get("size") is Vector3i and raw.get("cells") is Array and (raw["cells"] as Array).size() <= 729:
					var bp := Blueprint.new()
					bp.size = raw["size"]
					for e: Variant in raw["cells"]:
						if not (e is Dictionary):
							bp.cells.clear()
							break
						bp.cells.append(e)
					res = m.try_paste(rat, bp, a[1])
		"drop_cheese":
			if _ok(a, [TYPE_DICTIONARY, TYPE_VECTOR3]):
				var aim: Variant = _aim(a[0])
				if aim != null and (a[1] as Vector3).is_finite():
					m.drop_cheese(rat, aim, a[1])
		"respawn":
			m.respawn(rat)
		"use_ability":
			# (older clients send no look; a throwing ability then throws along the aim)
			var look_ok := _ok(a, [TYPE_INT, TYPE_DICTIONARY, TYPE_VECTOR3]) and (a[2] as Vector3).is_finite()
			if look_ok or _ok(a, [TYPE_INT, TYPE_DICTIONARY]):
				var aim: Variant = _aim(a[1])
				if aim != null:
					res = m.use_ability(rat, a[0], aim, (a[2] as Vector3).limit_length(1.0) if look_ok else Vector3.ZERO)
		"try_buy":
			if _ok(a, [TYPE_STRING]):
				res = m.try_buy(rat, a[0])
		"try_change_class":
			if _ok(a, [TYPE_STRING]):
				res = m.try_change_class(rat, a[0])
				if res == "" and ClassDefs.ORDER.has(a[0]) and Net.hellos.has(id) and Net.hellos[id] is Dictionary:
					Net.hellos[id]["class"] = a[0]   # (the next round seats them as what they play now)
		"stash_move":
			if _ok(a, [TYPE_STRING, TYPE_INT]):
				res = m.stash_move(rat, a[0], clampi(a[1], -9999, 9999))
		"set_equipped":
			if _ok(a, [TYPE_STRING]):
				m.set_equipped(rat, a[0])
		"grab":
			res = m.grapple.try_grab(rat)
		"throw":
			if _ok(a, [TYPE_VECTOR3, TYPE_FLOAT]) and (a[0] as Vector3).is_finite() and is_finite(a[1]) and rat.hands_full():
				m.grapple.throw_held(rat, a[0], a[1])
		"break_free":
			if rat.held_by >= 0:
				m.grapple.break_free(rat)
		"eat_shroom":
			res = m.eat_shroom(rat)
		"barrel_in":
			if _ok(a, [TYPE_VECTOR3I]):
				res = m.siege.try_climb_in(rat, a[0])
		"barrel_out":
			m.siege.climb_out(rat)
		"zip_cancel":
			m.zip.cancel(rat)
		"zip_board":
			res = m.zip.try_board(rat)
		"zip_off":
			if rat.zip >= 0:
				m.zip.dismount(rat)
		"clip_off":
			m.clip_off(rat)
		"operate":
			if _ok(a, [TYPE_VECTOR3I]):
				res = m.siege.try_operate(rat, a[0])
		"release":
			m.siege.release(rat)
		"turn_machine":
			if _ok(a, [TYPE_INT]):
				res = m.siege.turn(rat, clampi(a[0], -1, 1))
		"fire":
			res = m.siege.fire(rat)
		"admin":
			if _ok(a, [TYPE_STRING, TYPE_INT, TYPE_STRING]) and (a[2] as String).length() <= (AdminTools.RULEZ_MAX if a[0] == "rulez" else 200):
				res = AdminTools.run(m, rat, a[0], a[1], a[2])
				if res == "" and a[0] in ["login", "grant", "kick", "ban", "unban_all", "bots", "end"]:
					res = "Done."
				for pid: int in seats:   # (admin rights may have changed)
					_dirty_private[pid] = true
	if method == "use_ability" or method == "try_chisel_remove":
		_spent(rat)
	if res is String and res != "" and res != "wait" and Net.connected(id):
		Net._s_notice.rpc_id(id, res)
	_dirty_private[id] = true
	if method == "grab" or method == "throw" or method == "break_free":
		for pid: int in seats:   # (whoever got picked up or let go hears about it at once)
			_dirty_private[pid] = true


func _spent(rat: Rat) -> void:
	## Their own request cost stamina and changed nothing else about them: no
	## reason to put them back where we last saw them. Their game takes the
	## same off its own bar (NetClient.on_private).
	var paid := rat.net_pre.duplicate()
	if paid.size() == 7 and not _kicked.has(rat.net_peer):   # (one on its way says "paid already" to their game: then this has to be told too)
		paid[5] = rat.stamina
		if paid == Match.net_state(rat):
			rat.net_pre = paid


# ---------------------------------------------------------------- streaming

func _on_block(cell: Vector3i, _old: int, new_id: int) -> void:
	_blocks.append_array([cell.x, cell.y, cell.z, new_id])


func _on_micro(cell: Vector3i) -> void:
	_micro[cell] = true


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_step_hold(delta)
	_send_tick()
	var us := Time.get_ticks_usec() - t0
	perf[0] += us
	perf[1] = maxi(perf[1], us)
	perf[2] += 1


func _send_tick() -> void:
	_frame += 1
	# corrections first, so they are on the wire before the next snapshot
	for id: int in seats:
		var seat: Variant = seats[id]
		if not is_instance_valid(seat):
			continue
		var rat := seat as Rat
		if rat.held_by >= 0:
			if not _was_held.has(id):
				_was_held[id] = true
				_dirty_private[id] = true   # (told at once, whoever grabbed it)
			rat.net_dirty = false
			rat.net_pre = Match.net_state(rat)   # carried: its game pins it over the carrier by itself
			continue
		if rat.zip >= 0:
			# on a Zip-Line: told once (the kick carries the line), then its game rides the pin by itself
			if int(_zip_told.get(id, -1)) != rat.zip:
				_zip_told[id] = rat.zip
				_send_kick(id, rat)
			rat.net_dirty = false
			rat.net_pre = Match.net_state(rat)
			continue
		_zip_told.erase(id)
		if rat.net_dirty or Match.net_state(rat) != rat.net_pre:
			rat.net_dirty = false
			_send_kick(id, rat)
	var peers := Net.sendable()   # once per tick: connected, and (WebSocket) not closing
	if not seats.is_empty():
		_flush_events(peers)
		if _frame % SNAP_EVERY == 0:
			# encoded once per team: each team's copy carries only its own
			# markers (pings, scout traps), so an enemy's game never gets them
			var whole := _snapshot()
			var snaps := [var_to_bytes(team_only(whole, 0)), var_to_bytes(team_only(whole, 1))]
			for id: int in seats:
				if peers.has(id) and Net.is_open(id) and not Net.backed_up(id):   # (a backed-up WebSocket skips one; the next replaces it)
					Net._s_snap.rpc_id(id, snaps[_team_of(id)])
		for id: int in seats:
			if (_frame % PRIVATE_EVERY == 0 or _dirty_private.has(id)) and peers.has(id) and Net.is_open(id):
				Net._s_private.rpc_id(id, _private(seats[id]))
				_kicked.erase(id)
		_dirty_private.clear()
	else:
		_clear_events()


func _clear_events() -> void:
	_blocks = PackedInt32Array()
	_micro.clear()
	_gates.clear()
	_fx.clear()
	_toasts.clear()
	_won = -1


func _flush_events(peers: Dictionary) -> void:
	if _blocks.is_empty() and _micro.is_empty() and _gates.is_empty() and _fx.is_empty() and _toasts.is_empty() and _won < 0:
		return
	var mi: Array = []
	for c: Vector3i in _micro:
		mi.append([c, m.world.get_cell(c), m.world.micro_mask(c)])
	var gl: Array = []
	for c: Vector3i in _gates:
		gl.append([c, m.world.layered_gate(c)])
	var ev := {"b": _blocks, "mi": mi, "g": gl, "fx": _fx, "to": _toasts, "won": _won}
	if _won >= 0:
		# the final results, whole: everyone's tallies, the score and the
		# Menagerie's nights and kills (the results screen is built from these)
		ev["ss"] = m.stats_packed()
		ev["rb"] = m.ribbons_packed()
		ev["sc"] = [m.scores[0], m.scores[1]]
		ev["en"] = m.end_note
		if not m.best_delivery.is_empty():
			ev["bd"] = m.best_delivery
		if m.menagerie.live():
			ev["mm"] = m.menagerie.snapshot()
	# one packet per team: team-only toasts are left out of the other team's
	# (filtered here, on the server, not just hidden by the client)
	var pkts: Array = []
	for t in 2:
		var e := ev.duplicate()
		e["to"] = _toasts.filter(func(to: Array) -> bool: return int(to[1]) < 0 or int(to[1]) == t)
		e["fx"] = fx_for_team(_fx, t)
		pkts.append(var_to_bytes(e))
	for id: int in seats:
		if peers.has(id) and Net.is_open(id):   # (it may have closed during this tick)
			Net._s_events.rpc_id(id, pkts[_team_of(id)])
	_blocks = PackedInt32Array()
	_micro = {}
	_gates = {}
	_fx = []
	_toasts = []
	_won = -1


func _slow_put(snap: Dictionary, key: String, value: Variant, always: bool) -> void:
	## Put `value` in the snapshot under `key` only if it changed (then in the
	## next SLOW_REPEAT snapshots too, as some may be lost) or `always`.
	var h := hash(value)
	if not _slow_sig.has(key) or int(_slow_sig[key]) != h:
		_slow_sig[key] = h
		_slow_left[key] = SLOW_REPEAT
	var left := int(_slow_left.get(key, 0))
	if always or left > 0:
		snap[key] = value
	_slow_left[key] = maxi(0, left - 1)


static func fx_for_team(fx: Array, team: int) -> Array:
	## The effects one team's players are sent: an effect meant for one team
	## (a route alert names it) is left out of the other team's packet.
	return fx.filter(func(f: Array) -> bool: return int(f[2]) == team if TEAM_FX.has(String(f[0])) else (String(f[0]) != "ping" or int(f[2]["team"]) == team))


func roster() -> Dictionary:
	var names := {}
	for r in m.rats:
		names[r.id] = r.display_name
	return names


func _send_notice(rat_id: int, text: String) -> void:
	## A personal message goes to that rat's seat alone (its hand note).
	for pid: int in seats:
		var seat: Variant = seats[pid]
		if is_instance_valid(seat) and (seat as Rat).id == rat_id and Net.connected(pid):
			Net._s_notice.rpc_id(pid, text)


func _team_of(id: int) -> int:
	var seat: Variant = seats.get(id)
	return clampi((seat as Rat).team, 0, 1) if is_instance_valid(seat) else 0


static func team_only(snap: Dictionary, team: int) -> Dictionary:
	## A copy of a snapshot with only the markers `team` may see (its own, and
	## any meant for everyone).
	var out := snap.duplicate()
	if not snap.has("mk"):
		return out
	out["mk"] = (snap.get("mk", []) as Array).filter(func(mk: Dictionary) -> bool: return int(mk.get("team", -1)) < 0 or int(mk["team"]) == team)
	return out


func _snapshot(with_names := false) -> Dictionary:
	## Rats go as compact binary records (NetCodec); their names only when
	## they change (then in the next 20 snapshots, as some may be lost) and
	## once a second.
	_snaps += 1
	var sig := ""
	for r in m.rats:
		sig += "%d:%s:%s:%s|" % [r.id, r.display_name, r.hat, r.stock]
	if sig != _roster_sig:
		_roster_sig = sig
		_roster_left = 20
	var send_names := with_names or _roster_left > 0 or _snaps % 20 == 0
	_roster_left = maxi(0, _roster_left - 1)
	var picks: Array = []
	for p in m.pickups:
		if p.express:
			if p.moon_idle >= 0.0:
				picks.append([p.uid, p.kind, p.pos, p.express_n, p.express_dist, snappedf(p.moon_idle, 0.1)])   # (...stalled Moon Cheese: fading)
			else:
				picks.append([p.uid, p.kind, p.pos, p.express_n, p.express_dist])   # (Cheese Express: glow + combo tag)
		elif p.moon_idle >= 0.0:
			picks.append([p.uid, p.kind, p.pos, snappedf(p.moon_idle, 0.1)])   # (Moon Cheese: its fade timer)
		else:
			picks.append([p.uid, p.kind, p.pos])
	var machines: Array = []
	for mc: SiegeSystem.Machine in m.siege.machines.values():
		machines.append([mc.uid, mc.kind, mc.cell, mc.team, mc.owner, mc.yaw, mc.pitch, mc.operator, mc.cd, mc.theta,
			mc.omega, mc.recoil, mc.under, mc.passenger, mc.neutral])
	var shots: Array = []
	for s in m.siege.shots:
		shots.append([s.uid, s.pos, s.vel, s.team])
	var sticks: Array = []
	for s in m.dynamite.sticks:
		sticks.append([s.uid, s.pos, s.vel, s.fuse, s.resting, s.impulse, s.stuck, s.whiteout, s.jam])
	var snap := {"t": m.time, "sc": [m.scores[0], m.scores[1]], "va": [m.vault[0], m.vault[1]], "o": m.over, "w": m.winner, "r": NetCodec.encode_rats(m.rats), "p": picks}
	# Lists and timers go only when they hold something: the client reads a
	# missing key as empty (or "no countdown", or "bells ready").
	var lists := {"mk": m.markers, "mc": machines, "sh": shots, "st": sticks, "wd": m.windup.snapshot()}
	for k: String in lists:
		if not (lists[k] as Array).is_empty():
			snap[k] = lists[k]
	if m.lobby_left >= 0.0:
		snap["lt"] = m.lobby_left
	if m.bell_cd[0] > 0.0 or m.bell_cd[1] > 0.0:
		snap["bl"] = m.bell_cd
	if not m.paperweights.list.is_empty():
		snap["pw"] = m.paperweights.snapshot()
	# Things that sit still for minutes (printer pads, Reinforcing Tape,
	# clotheslines) go only when they change and once a second, not 20 times
	# a second: the client keeps what it last heard. A line with a rider on
	# it changes every tick, so it still goes every tick.
	_slow_put(snap, "tp", m.tele_pads(), send_names)
	_slow_put(snap, "rf", m.reinforced_packed(), send_names)
	_slow_put(snap, "jm", m.jam_packed(), send_names)   # (gizmos gummed up with Grape Jam: clients need them to predict movement)
	_slow_put(snap, "zp", m.zip.snapshot(), send_names)
	if m.free_mode and not m.lobby:
		_slow_put(snap, "ly", MapLayout.pack(), send_names)   # (the level editor: where the bases and spawn points are)
	if m.mapg.active():
		_slow_put(snap, "mg", m.mapg.snapshot(), send_names)   # (the map's own gizmos: levers, anchors, neutral tape)
	if send_names and (m.abandoned_on() or m.free_mode):   # (Free Build: a saved race can bring some)
		snap["ab"] = m.abandoned_packed()   # (Abandoned Gizmos still standing: once a second is plenty)
	if send_names and not m.rube.catapults.is_empty():
		snap["cq"] = m.catapult_teams_packed()   # (whose each catapult is: its tape band)
	if not m.meteors.list.is_empty():
		snap["mt"] = m.meteors.snapshot()
	if m.office.phase != OfficeEvents.IDLE:
		snap["ds"] = m.office.snapshot()
	if not m.cats.list.is_empty():
		snap["ca"] = m.cats.snapshot()
	if m.menagerie.live():
		snap["mm"] = m.menagerie.snapshot()
	if m.capture.on:
		snap["cw"] = m.capture.snapshot()   # (Capture the Cheese: the two wheels)
	if m.setup_phase.enabled():
		snap["su"] = m.setup_phase.left   # (Setup Phase: seconds left; 0 once it's over)
	if with_names:
		snap["ss"] = m.stats_packed()   # (a welcome: the seat's tallies so far, which the newcomer didn't earn)
	if send_names:
		snap["ro"] = roster()
		var hats := {}
		for r in m.rats:
			if r.hat != "":
				hats[r.id] = r.hat
		snap["ha"] = hats   # (with the names: whenever someone's changes, and once a second)
		var stocks := {}
		for r in m.rats:
			if r.stock != "":
				stocks[r.id] = r.stock
		snap["pk"] = stocks   # Paper Stocks, the same way
	if m.lobby:
		snap["ix"] = m.infinite_next   # the cheat code, so everyone's banner shows it
		_slow_put(snap, "rz", [m.next_rulez, m.next_mode], send_names)   # the Rulez of the match about to start (the owner can change them here)
	elif m.rulez_live():
		_slow_put(snap, "rl", [Rulez.overrides(m.rulez), m.next_rulez], send_names)   # this match's rules (the owner can change them from the admin panel), and the next one's
	# who is emoting (results screen, lobby and mid-match)
	var em: Array = []
	for r in m.rats:
		if r.emote_t > 0.0:
			em.append([r.id, r.emote, r.emote_t])
	if not em.is_empty():
		snap["em"] = em
	if m.over:
		# the results screen: when the next round starts, and everyone's final
		# tallies (in every one, so whichever reaches a player first carries them)
		snap["nx"] = next_in
		snap["ss"] = m.stats_packed()
		snap["rb"] = m.ribbons_packed()
	return snap


func _private(r: Rat) -> Dictionary:
	return {"ad": Net.admins.has(r.net_peer), "ow": Net.owners.has(r.net_peer), "mats": r.mats, "gadgets": r.gadgets, "scrap": r.scrap, "eq": r.equipped, "mb": r.micro_bank,
		"acd": r.ability_cd, "ccd": r.class_cd, "ncl": r.next_class, "cls": r.class_id, "op": r.operating, "ca": r.carried, "raid": r.raid_t,
		"gear": r.gear, "bank": m.team_bank[r.team], "sh": r.scrap_held, "hd": r.holding, "hb": r.held_by, "ib": r.in_barrel, "pr": r.printing, "zp": r.zip, "ct": r.clip_t, "cp": r.clip_at, "ho": [r.held_obj, r.held_uid],
		"gc": r.gear_cd if r.gear == "gloves" else -1.0, "sb": r.shroom_t, "rb": r.relay_t, "cb": r.catch_t, "tf": r.turf_t, "jp": r.jam_t, "bag": r.shrooms, "ev": r.evict_hits, "mh": r.mm_hits, "mg": r.mm_grace, "up": r.upgrades,
		"hl": [r.haul, r.haul_tired]}
