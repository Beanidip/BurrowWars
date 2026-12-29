class_name NetClient
extends Node
## A player's side of a networked match. The session's Match is a replica:
## this node fills it from what the server sends, forwards every gameplay
## request to the server (Match calls `act` instead of applying rules), and
## reports where our own rat is. Our own rat moves locally for instant
## response; the server corrects it when the authority moves it ("kick").

signal notice(text: String)

const INPUT_EVERY := 2         # physics frames between movement reports (30 Hz)

var m: Match
var my_id := -1
var loading := false           # our loading screen is still up (the server holds the bots for us at the start)
var _kick := 0
var _targets: Dictionary = {}  # rat id -> [pos, vel, yaw]
var _frame := 0
var _fire_t := 0
var _aim_t := 0
var _sent_action_t := 0.0
var _fx_notes: Dictionary = {}   # effects our own rat caused since the last report
var _names: Dictionary = {}      # rat id -> name (the server sends them only when they change)
var _hats: Dictionary = {}     # rat id -> hat, from the roster
var _paid_kick := -1           # the last correction heard when on_private last ran
var _stocks: Dictionary = {}   # rat id -> Paper Stock, from the roster


func _init(p_match: Match, info: Dictionary) -> void:
	m = p_match
	my_id = int(info["rat"])
	_kick = int(info.get("kick", 0))
	m.remote = self
	m.networked = true
	if not m.world.apply_snapshot(info["world"]):
		Log.warn("net: the server sent a world snapshot we could not read")
	m.rube.rescan()   # (the fans, grabbers and sticky hands in the world that just arrived)
	m.paperweights.index_world()   # (...the traps hung in it)
	m.menagerie.index_world()      # (...and the nests, which the day's chalk routes start from)
	on_snap(info["snap"])
	on_private(info["private"])
	if me() != null:
		me().career_base = me().stats.duplicate()   # (what the seat had before we took it over)


func _ready() -> void:
	process_physics_priority = 10   # after the local rat has moved this frame
	Net.client = self
	Net.release_held(self)   # what the server sent while our map was on its way


func _exit_tree() -> void:
	if Net.client == self:
		Net.client = null
	if m != null and m.remote == self:
		m.remote = null


func me() -> Rat:
	return m.rat_by_id(my_id)


# ---------------------------------------------------------------- outgoing

var _equip_t := -10000   # ms: when we last told the server what's in hand


func act(method: String, args: Array) -> String:
	## Ask the server to do something. Its answer, if it is a refusal, comes
	## back as a notice; locally there is nothing to report yet.
	if method == "fire":
		var now := Time.get_ticks_msec()
		var r := me()
		var mc := m.siege.by_uid(r.operating) if r != null and r.operating != -1 else null
		if now - _fire_t < 100 or (mc != null and mc.cd > 0.05):
			return "wait"
		_fire_t = now
	if method == "set_equipped":
		_equip_t = Time.get_ticks_msec()
	if Net.role == Net.Role.CLIENT:
		Net._c_act.rpc_id(1, method, args)
	return ""


func note_fx(kind: String) -> void:
	## Our rat bounced off a spring or fired its jetpack; the server plays the
	## effect for everyone when our next movement report arrives.
	_fx_notes[kind] = true

func aim_machine(yaw: float, pitch: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _aim_t < 50 or Net.role != Net.Role.CLIENT:
		return
	_aim_t = now
	Net._c_aim.rpc_id(1, yaw, pitch)


func _physics_process(_delta: float) -> void:
	_frame += 1
	var r := me()
	if r == null or Net.role != Net.Role.CLIENT or _frame % INPUT_EVERY != 0:
		return
	var f := (1 if r.on_floor else 0) | (2 if r.on_ladder else 0) | (4 if r.in_water else 0) | (8 if r.flying else 0) \
		| (16 if r.gliding else 0) | (32 if r.glider_open else 0) | (64 if r.magnet_t > 0.0 else 0) | (128 if loading else 0)
	var pkt := {"k": _kick, "p": r.position, "v": r.vel, "y": r.yaw, "f": f, "s": r.stamina}
	# share a freshly started swing / build animation so others see it
	if r.anim_action_t > _sent_action_t + 0.01:
		pkt["a"] = r.anim_action
	_sent_action_t = r.anim_action_t
	if r.gear == "shield" and r.shield_t > Config.SHIELD_TIME - 0.5:
		_fx_notes["shield"] = true   # (said again for a moment: a lost packet or a bonk under way would leave it up on this screen only)
	if not _fx_notes.is_empty():
		pkt["fx"] = _fx_notes.keys()
		_fx_notes.clear()
	Net._c_input.rpc_id(1, pkt)


func _process(delta: float) -> void:
	# other rats glide toward where the server last saw them
	var k := 1.0 - exp(-delta * 14.0)
	for r in m.rats:
		if r.id == my_id or not _targets.has(r.id):
			continue
		var t: Array = _targets[r.id]
		var to: Vector3 = t[0]
		if r.position.distance_to(to) > 4.0:
			r.position = to
		else:
			r.position = r.position.lerp(to + (t[1] as Vector3) * 0.05, k)
		r.yaw = lerp_angle(r.yaw, float(t[2]), k)
	m.windup.glide(delta)


# ---------------------------------------------------------------- incoming

var _snapped := false    # the first snapshot is in


func on_snap(s: Dictionary) -> void:
	m.time = float(s.get("t", m.time))
	m.lobby_left = float(s.get("lt", -1.0))
	var bl: Variant = s.get("bl")
	if bl is Array and (bl as Array).size() == 2:
		m.bell_cd = [float(bl[0]), float(bl[1])]
	else:
		m.bell_cd = [0.0, 0.0]
	if m.lobby:
		m.infinite_next = bool(s.get("ix", false))
		var rz: Variant = s.get("rz")
		if rz is Array and (rz as Array).size() == 2 and rz[0] is Dictionary:
			m.set_next_rulez(rz[0], String(rz[1]))   # (cleaned there: nothing off the wire is trusted)
	else:
		var rl: Variant = s.get("rl")
		if rl is Array and (rl as Array).size() == 2 and rl[0] is Dictionary and rl[1] is Dictionary:
			m.apply_rulez(rl[0], rl[1])   # (the owner changed the rules mid-match: cleaned there too)
	var va: Variant = s.get("va")
	if va is Array and (va as Array).size() == 2:
		m.vault[0] = int(va[0])
		m.vault[1] = int(va[1])
	var sc: Array = s.get("sc", [0, 0])
	if int(sc[0]) != m.scores[0] or int(sc[1]) != m.scores[1]:
		m.scores[0] = int(sc[0])
		m.scores[1] = int(sc[1])
		if not _snapped:
			m.beats.whole = false   # (joined a match under way: its Results can't draw the start)
		m.score_changed.emit()
	_snapped = true
	m.winner = int(s.get("w", -1))
	m.next_in = float(s.get("nx", -1.0))
	var ro: Variant = s.get("ro")
	if ro is Dictionary:
		for id: Variant in ro:
			if id is int and ro[id] is String:
				_names[id] = Net.clean_name(ro[id])
	if s.get("ha") is Dictionary:
		_hats.clear()
		for id: Variant in s["ha"]:
			if id is int:
				_hats[id] = Hats.clean(s["ha"][id])
	if s.get("pk") is Dictionary:
		_stocks.clear()
		for id: Variant in s["pk"]:
			if id is int:
				_stocks[id] = PaperStocks.clean(s["pk"][id])
	var rats: Variant = s.get("r")
	_apply_rats(NetCodec.decode_rats(rats, _names) if rats is PackedByteArray else [])
	for r in m.rats:
		r.hat = String(_hats.get(r.id, ""))
		r.stock = String(_stocks.get(r.id, ""))
	if s.get("ss") is PackedInt32Array:   # (after the rats: the welcome brings both)
		m.apply_stats(s["ss"])
	if s.has("rb"):
		m.apply_ribbons(s["rb"])
	_apply_pickups(s.get("p", []))
	m.markers.clear()
	for mk: Variant in s.get("mk", []):
		if mk is Dictionary:
			m.markers.append(mk)
	_apply_machines(s.get("mc", []))
	_apply_shots(s.get("sh", []))
	_apply_sticks(s.get("st", []))
	m.windup.apply(s.get("wd", []))
	m.paperweights.apply(s.get("pw", []))
	# (pads, tape and clotheslines come only when they change and once a
	# second: a snapshot without them means "as before", not "none")
	if s.has("zp"):
		m.zip.apply(s["zp"])
	if s.has("rf"):
		m.reinforced_apply(s["rf"])
	if s.has("jm"):
		m.jam_apply(s["jm"])
	if s.has("ab"):
		m.abandoned_apply(s["ab"])
	if s.has("mg"):
		m.mapg.apply(s["mg"])   # (the map's own gizmos: levers, anchors, neutral tape)
	if s.has("ly"):
		m.layout_apply(s["ly"])
	if s.has("cq"):
		m.catapult_teams_apply(s["cq"])
	m.meteors.apply(s.get("mt", []))
	m.cats.apply(s.get("ca", []))
	m.office.apply(s.get("ds", []))
	if s.has("mm"):
		m.menagerie.apply(s["mm"])
	if s.has("cw"):
		m.capture.apply(s["cw"])
	if s.get("su") is float:
		m.setup_phase.apply_remote(s["su"])
	if s.get("tp") is Array:
		m.tele_net = s["tp"]
	_apply_emotes(s.get("em", []))
	# the ending last, once everything it shows (tallies, nights, kills) is in
	if bool(s.get("o", false)) and not m.over:
		m.over = true
		m.won.emit(m.winner)


func _apply_emotes(list: Variant) -> void:
	if not (list is Array):
		return
	var on := {}
	for e: Variant in list:
		if (e is Array) and (e as Array).size() >= 3 and (e[0] is int):
			on[int(e[0])] = true
	for r in m.rats:
		if r.id != my_id and not on.has(r.id):
			r.emote_t = 0.0   # (cancelled on the server)
	for e: Variant in list:
		if not (e is Array) or (e as Array).size() < 3 or not (e[0] is int) or not (e[1] is String):
			continue
		var r := m.rat_by_id(e[0])
		if r == null or r.id == my_id or not Match.EMOTES.has(e[1]):
			continue   # (our own emotes start here as we press the keys)
		if r.emote != String(e[1]) or float(e[2]) > r.emote_t + 0.3:
			r.emote = String(e[1])
		r.emote_t = float(e[2])


func _apply_rats(list: Array) -> void:
	var seen := {}
	for e: Array in list:
		var id := int(e[0])
		seen[id] = true
		var r := m.rat_by_id(id)
		var flags := int(e[4])
		var fresh := r == null
		if r == null:
			r = m.spawn_rat(int(e[1]), String(e[2]), (flags & 16) != 0, id)
			r.position = e[5]
			r.net_local = id == my_id
		if r.class_id != String(e[2]):
			r.set_class(String(e[2]), false)
		r.team = int(e[1])
		r.display_name = String(e[3])
		r.is_bot = (flags & 16) != 0
		r.carried = int(e[10])
		if id == my_id:
			if fresh:
				# (joining: our body starts as the server has it - stunned, if knocked out)
				r.stun = float(e[11])
				r.knock = float(e[12])
			continue   # our own body is ours to move; corrections arrive as kicks
		_targets[id] = [e[5], e[6], e[7]]
		r.vel = e[6]
		r.on_floor = (flags & 1) != 0
		r.on_ladder = (flags & 2) != 0
		r.in_water = (flags & 4) != 0
		r.flying = (flags & 8) != 0
		r.gliding = (flags & 64) != 0
		r.glider_open = (flags & 128) != 0
		if String(e[8]) != "" and float(e[9]) > r.anim_action_t:
			r.play_action(String(e[8]), float(e[9]))
		r.stun = float(e[11])
		r.knock = float(e[12])
		r.operating = int(e[13])
	for r in m.rats.duplicate():
		if not seen.has(r.id):
			m.rats.erase(r)
			_targets.erase(r.id)
			r.queue_free()


func _apply_pickups(list: Array) -> void:
	var by_uid := {}
	for p in m.pickups:
		by_uid[p.uid] = p
	var out: Array[Match.Pickup] = []
	for e: Array in list:
		var p: Match.Pickup = by_uid.get(int(e[0]))
		if p == null:
			p = Match.Pickup.new()
			p.uid = int(e[0])
			p.kind = String(e[1])
		p.pos = e[2]
		p.express = e.size() >= 5
		p.express_n = int(e[3]) if p.express else 0
		p.express_dist = int(e[4]) if p.express else 0
		p.moon_idle = float(e[3]) if e.size() == 4 else (float(e[5]) if e.size() >= 6 else -1.0)
		out.append(p)
	m.pickups = out


func _apply_machines(list: Array) -> void:
	var by_uid := {}
	for mc: SiegeSystem.Machine in m.siege.machines.values():
		by_uid[mc.uid] = mc
	var out := {}
	for e: Array in list:
		var mc: SiegeSystem.Machine = by_uid.get(int(e[0]))
		if mc == null:
			mc = SiegeSystem.Machine.new()
			mc.uid = int(e[0])
		mc.kind = int(e[1])
		mc.cell = e[2]
		mc.team = int(e[3])
		mc.owner = int(e[4])
		mc.yaw = float(e[5])
		mc.pitch = float(e[6])
		mc.operator = int(e[7])
		mc.cd = float(e[8])
		mc.theta = float(e[9])
		mc.omega = float(e[10])
		mc.recoil = float(e[11])
		mc.under = int(e[12])
		mc.passenger = int(e[13]) if e.size() > 13 else -1
		mc.neutral = bool(e[14]) if e.size() > 14 else false
		out[mc.cell] = mc
	m.siege.machines = out


func _apply_shots(list: Array) -> void:
	var out: Array[SiegeSystem.Shot] = []
	for e: Array in list:
		var s := SiegeSystem.Shot.new()
		s.uid = int(e[0])
		s.pos = e[1]
		s.vel = e[2]
		s.team = int(e[3])
		out.append(s)
	m.siege.shots = out


func _apply_sticks(list: Array) -> void:
	var out: Array[DynamiteSystem.Stick] = []
	for e: Array in list:
		var s := DynamiteSystem.Stick.new()
		s.uid = int(e[0])
		s.pos = e[1]
		s.vel = e[2]
		s.fuse = float(e[3])
		s.resting = bool(e[4])
		if e.size() > 6:
			s.impulse = bool(e[5])
			s.stuck = bool(e[6])
		if e.size() > 7:
			s.whiteout = bool(e[7])
		if e.size() > 8:
			s.jam = bool(e[8])
		out.append(s)
	m.dynamite.sticks = out


func _note_damage(kind: String, at: Vector3, data: Variant) -> void:
	## A block's hits so far, for "2 / 4 hits": told by the effects.
	var c := Vector3i(at.floor())
	if kind == "hit" and data is Dictionary and m.world.get_cell(c) == int(data.get("id", -1)):
		var hits := m.hits_for(me(), c, int(data["id"]))
		m.world.damage[c] = clampi(roundi(float(data.get("ratio", 0.0)) * hits), 0, maxi(0, hits - 1))
	elif kind == "tape_apply":
		m.world.damage.erase(c)
	elif kind == "whiteout":
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					m.world.damage.erase(c + Vector3i(dx, dy, dz))


func on_events(e: Dictionary) -> void:
	var b: PackedInt32Array = e.get("b", PackedInt32Array())
	for i in range(0, b.size() - 3, 4):
		var at := Vector3i(b[i], b[i + 1], b[i + 2])
		var was := m.world.get_cell(at)
		var hits := int(m.world.damage.get(at, 0))
		m.world.set_block(at, b[i + 3])
		if hits > 0 and b[i + 3] != Blocks.AIR and Blocks.tapeable(was) and Blocks.block_name(was) == Blocks.block_name(b[i + 3]):
			m.world.damage[at] = hits   # (only turned: still as cracked)
	for entry: Array in e.get("mi", []):
		m.world.set_shape(entry[0], int(entry[1]), entry[2])   # (material and shape together: a refilled hole closes)
	for g: Array in e.get("g", []):
		m.world.set_gate_layer(g[0], int(g[1]))
	for f: Array in e.get("fx", []):
		_note_damage(String(f[0]), f[1], f[2])
		if String(f[0]) == "pinwheel_spin" and f[2] is Array:
			m.world.wheel_flip[f[2][0]] = int(f[2][1]) < 0   # (its next visitor goes the other way, on our side too)
		elif String(f[0]) == "moon_inbound":
			m.moon.heard_inbound()   # (keeps the scoreboard's Moon Cheese clock right)
		m.fx.emit(String(f[0]), f[1], f[2])
	for t: Array in e.get("to", []):
		m.toast.emit(String(t[0]), int(t[1]))
	if e.get("ss") is PackedInt32Array:
		m.apply_stats(e["ss"])
	if e.has("rb"):
		m.apply_ribbons(e["rb"])
	if e.has("bd"):
		m.apply_best_delivery(e["bd"])
	var won := int(e.get("won", -1))
	if won >= 0:
		m.end_note = String(e.get("en", ""))   # (also when a snapshot has said it's over already)
	if won >= 0 and not m.over:
		# the final results come with the ending (whichever of it and the
		# snapshot arrives first), so the results screen opens on them
		var sc: Variant = e.get("sc")
		if sc is Array and (sc as Array).size() == 2:
			var moved := m.scores[0] != int(sc[0]) or m.scores[1] != int(sc[1])
			m.scores[0] = int(sc[0])
			m.scores[1] = int(sc[1])
			if moved:
				m.score_changed.emit()   # (the winning bank: the Results' "How it went" needs it)
		if e.has("mm"):
			m.menagerie.apply(e["mm"])
		m.over = true
		m.winner = won
		m.won.emit(won)


func on_private(p: Dictionary) -> void:
	var r := me()
	if r == null:
		return
	if String(p.get("cls", r.class_id)) != r.class_id:
		r.set_class(String(p["cls"]), false)
	r.mats = p.get("mats", r.mats)
	r.gadgets = p.get("gadgets", r.gadgets)
	r.scrap = int(p.get("scrap", r.scrap))
	r.is_admin = bool(p.get("ad", r.is_admin))
	r.is_owner = bool(p.get("ow", r.is_owner))
	if Time.get_ticks_msec() - _equip_t > 1000:   # (one sent before the server heard of our last switch would undo it)
		r.equipped = String(p.get("eq", r.equipped))
	r.micro_bank = p.get("mb", r.micro_bank)
	var acd: Array = p.get("acd", r.ability_cd)
	if _paid_kick == _kick and not m.free_mode:   # (a correction since the last one brought the stamina with it)
		for i in mini(acd.size(), (r.cls["abilities"] as Array).size()):
			var ab: Array = r.cls["abilities"][i]
			if float(r.ability_cd[i]) < 0.5 and float(acd[i]) > float(ab[2]) - 0.3:   # (just used, and it worked: pay for it here too. A class change's wait is shorter than any ability's)
				r.stamina = maxf(0.0, r.stamina - float(ab[3]))
	_paid_kick = _kick
	r.ability_cd = [float(acd[0]), float(acd[1])]
	r.class_cd = float(p.get("ccd", r.class_cd))
	r.next_class = String(p.get("ncl", r.next_class))
	r.operating = int(p.get("op", r.operating))
	r.carried = int(p.get("ca", r.carried))
	r.raid_t = float(p.get("raid", r.raid_t))
	var gear := String(p.get("gear", r.gear))
	if gear != r.gear:   # (new gear is ready at once, as the server has it)
		r.gear = gear
		r.gear_cd = 0.0
		r.shield_t = 0.0
		r.bubbles_on = false
	r.scrap_held = int(p.get("sh", r.scrap_held))
	r.holding = int(p.get("hd", r.holding))
	r.shroom_t = float(p.get("sb", r.shroom_t))   # (a mushroom boost, from the server)
	r.relay_t = float(p.get("rb", r.relay_t))     # (a Relay Boost, from the server)
	r.catch_t = float(p.get("cb", r.catch_t))
	r.jam_t = float(p.get("jp", r.jam_t))        # (sticky paws, from a Grape Jam Jar)
	r.turf_t = float(p.get("tf", r.turf_t))      # (Home Turf, from the bell)     # (a Scout's Midair Catch Boost)
	r.shrooms = int(p.get("bag", r.shrooms))
	r.mm_hits = int(p.get("mh", r.mm_hits))
	r.evict_hits = int(p.get("ev", r.evict_hits))
	r.mm_grace = float(p.get("mg", r.mm_grace))
	var hl: Variant = p.get("hl")
	if hl is Array and (hl as Array).size() == 2:
		r.haul = float(hl[0])        # (Capture the Cheese: our own game moves us at the haul speed)
		r.haul_tired = bool(hl[1])
	r.upgrades = p.get("up", r.upgrades)   # (Menagerie tool upgrades: the Workshop shows their tiers)
	if r.gear == "gloves" and float(p.get("gc", -1.0)) >= 0.0:
		r.gear_cd = float(p["gc"])   # (the gloves' cooldown is the server's: a drop or break-free starts it there)
	r.held_by = int(p.get("hb", r.held_by))
	r.in_barrel = int(p.get("ib", r.in_barrel))
	r.printing = float(p.get("pr", r.printing))
	r.zip = int(p.get("zp", r.zip))
	if p.has("ct"):   # (a Binder-Clip Catapult holding us)
		r.clip_t = float(p["ct"])
		r.clip_at = p.get("cp", r.clip_at)
	var ho: Variant = p.get("ho")
	if ho is Array and (ho as Array).size() == 2:
		r.held_obj = str(ho[0])
		r.held_uid = int(ho[1])
	if not r.hands_full():
		r.grab_charge = -1.0
	if p.get("bank") is Dictionary:
		m.team_bank[r.team] = p["bank"]


func on_kick(k: Dictionary) -> void:
	var r := me()
	if r == null:
		return
	_kick = int(k["k"])
	r.position = k["p"]
	r.vel = k["v"]
	r.stun = float(k["st"])
	r.knock = float(k["kn"])
	r.slow = float(k["sl"])
	r.stamina = float(k["sa"])
	r.flying = bool(k["fl"])
	r.in_barrel = int(k.get("ib", r.in_barrel))
	r.printing = float(k.get("pr", r.printing))
	r.clip_t = float(k.get("ct", r.clip_t))
	r.clip_at = k.get("cp", r.clip_at)
	m.zip.told(r, int(k.get("zp", r.zip)))
	if r.knock > 0.0 or r.stun > 0.0:
		r.on_floor = false


func on_notice(text: String) -> void:
	notice.emit(text)
