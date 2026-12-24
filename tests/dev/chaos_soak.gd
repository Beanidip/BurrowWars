extends Node
## Chaos soak: random mode, map and Rulez, bots, and two rats that press
## everything at random (every request a player's game can send). Prints the
## settings of each round, so one that fails can be run again.
##   godot --headless --path . res://tests/dev/chaos_soak.tscn
## Env: SEED=1 (first round), ROUNDS=6, SECS=30, MODE=<one mode only>.

const DT := 1.0 / 60.0
const MODES := ["race", "scrap", "capture_the_cheese", "menagerie", "free"]

var rng := RandomNumberGenerator.new()
var fails := 0


func _ready() -> void:
	MatchRecorder.save_files = false
	_run.call_deferred()


func _num(key: String, d: int) -> int:
	return int(OS.get_environment(key)) if OS.get_environment(key) != "" else d


func _run() -> void:
	for i in _num("ROUNDS", 6):
		_round(_num("SEED", 1) + i, float(_num("SECS", 30)))
		await get_tree().process_frame
	print("---- chaos soak: %d failed ----" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _rules() -> Dictionary:
	var out := {}
	for d: Dictionary in Rulez.DEFS:
		if rng.randf() > 0.3:
			continue
		var id := String(d["id"])
		match String(d["kind"]):
			"bool":
				out[id] = rng.randf() < 0.7
			"range":
				var sp := Rulez.span(id)
				out[id] = Rulez.valid(id, [sp[0], sp[1], rng.randf_range(float(sp[0]), float(sp[1]))][rng.randi() % 3])
			_:
				out[id] = (d["opts"] as Array)[rng.randi() % (d["opts"] as Array).size()][0]
	return out


func _round(sd: int, secs: float) -> void:
	rng.seed = sd
	seed(sd)
	var mode := OS.get_environment("MODE") if OS.get_environment("MODE") != "" else String(MODES[rng.randi() % MODES.size()])
	var s := {"mode": mode, "seed": rng.randi_range(1, 9999), "goal": 99 if mode != "capture_the_cheese" else 9, "moon_cheese": true, "rulez": _rules()}
	if rng.randf() < 0.5 and mode != "menagerie":
		s["arena"] = Arenas.ids()[rng.randi() % Arenas.ids().size()]
	print("chaos %d: %s" % [sd, JSON.stringify(s)])
	var t0 := Time.get_ticks_msec()
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup(s, false)
	var foes := 2 if mode != "menagerie" and mode != "free" else 1
	for team in foes:
		for i in 2:
			m.spawn_rat(team, ClassDefs.ORDER[rng.randi() % ClassDefs.ORDER.size()], true)
	var hands: Array[Rat] = []
	for i in 2:
		var r := m.spawn_rat(i % foes, ClassDefs.ORDER[rng.randi() % ClassDefs.ORDER.size()], false)
		hands.append(r)
		for g: String in ClassDefs.GADGETS:
			r.gadgets[g] = 40
		for k: String in r.mats:
			r.mats[k] = 60
		r.scrap = 300
		r.gear = ["", "jetpack", "glider", "gloves", "bubbles", "knight", "shroombag"][rng.randi() % 7]
	var t := 0.0
	var bad := ""
	while t < secs and not m.over:
		for r in hands:
			_press(m, r)
		m.step(DT)
		t += DT
		for r in m.rats:
			if not r.position.is_finite() or not r.vel.is_finite():
				bad = "%s at %s, speed %s" % [r.class_id, r.position, r.vel]
		for p in m.pickups:
			if not p.pos.is_finite():
				bad = "a %s at %s" % [p.kind, p.pos]
		if bad != "":
			break
	# what is saved comes back
	var path := "user://chaos_%d.bwmap" % sd
	if bad == "" and not m.world.save_to(path, m.save_extra()):
		bad = "could not be saved"
	DirAccess.remove_absolute(path)
	fails += 1 if bad != "" else 0
	print("%s  chaos %d: %.0f s of play in %.1f s, score %d-%d %s" % ["ok  " if bad == "" else "FAIL", sd, t, (Time.get_ticks_msec() - t0) / 1000.0, m.scores[0], m.scores[1], bad])
	remove_child(m)
	m.free()


func _cell_near(r: Rat) -> Vector3i:
	return Vector3i(r.position.floor()) + Vector3i(rng.randi_range(-4, 4), rng.randi_range(-3, 3), rng.randi_range(-4, 4))


func _aim(m: Match, r: Rat, look: Vector3) -> Dictionary:
	var hit := m.world.raycast(r.eye(), look, Config.DIG_REACH, false)
	return hit if not hit.is_empty() and rng.randf() < 0.95 else {}


func _press(m: Match, r: Rat) -> void:
	r.wish = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) if rng.randf() < 0.02 else r.wish
	if rng.randf() < 0.02:
		r.jump_held = not r.jump_held
	if rng.randf() < 0.02:
		r.yaw = rng.randf() * TAU
	if rng.randf() > 0.25:
		return
	var look := Vector3(-sin(r.yaw), rng.randf_range(-1.2, 0.6), -cos(r.yaw)).normalized()
	var aim := _aim(m, r, look)
	match rng.randi() % 24:
		0, 1, 2:
			if not aim.is_empty():
				m.try_dig(r, aim["cell"])
		3, 4, 5, 6, 7, 8:
			m.set_equipped(r, ClassDefs.GADGETS[rng.randi() % ClassDefs.GADGETS.size()])
			m.try_use_equipped(r, aim, look, rng.randf() < 0.3, [Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)][rng.randi() % 4])
		9:
			m.try_place_mat(r, _cell_near(r), String(r.mats.keys()[rng.randi() % r.mats.size()]))
		10:
			m.try_place_paint(r, _cell_near(r), rng.randi() % Blocks.PALETTE_SIZE)
			m.try_paint_block(r, _cell_near(r), rng.randi() % Blocks.PALETTE_SIZE)
		11:
			m.use_ability(r, rng.randi() % 2, aim, look)
		12:
			m.drop_cheese(r, aim, look)
		13:
			if rng.randf() < 0.2:
				m.respawn(r)
		14:
			m.try_change_class(r, ClassDefs.ORDER[rng.randi() % ClassDefs.ORDER.size()])
		15:
			m.try_buy(r, ClassDefs.GADGETS[rng.randi() % ClassDefs.GADGETS.size()])
		16:
			var o := m.rats[rng.randi() % m.rats.size()]
			if o != r:
				m.try_bonk(r, o)
		17:
			m.grapple.try_grab(r)
			if r.hands_full():
				m.grapple.throw_held(r, look, rng.randf())
		18:
			m.zip.try_board(r)
			if rng.randf() < 0.3 and r.zip >= 0:
				m.zip.dismount(r)
		19:
			if m.siege.machines.size() > 0:
				var mc: SiegeSystem.Machine = m.siege.machines.values()[rng.randi() % m.siege.machines.size()]
				if rng.randf() < 0.5:
					m.siege.try_operate(r, mc.cell)
				else:
					m.siege.try_climb_in(r, mc.cell)
		20:
			m.siege.fire(r)
			m.siege.turn(r, rng.randi_range(-1, 1))
			if rng.randf() < 0.3:
				m.siege.release(r)
				m.siege.climb_out(r)
		21:
			m.eat_shroom(r)
			m.ring_bell(r)
			m.clip_off(r)
		22:
			m.ground_pound(r, _cell_near(r))
			m.place_bubble(r, _cell_near(r))
		23:
			m.pings.send(r, "here", r.position + look * 5.0, -1)
			m.menagerie.vote_ready(r)
