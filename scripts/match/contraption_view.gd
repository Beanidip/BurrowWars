class_name ContraptionView
extends Node3D
## Presentation for the moving toys: siege machines, cannonballs, Mobile TNT,
## the cannon's aiming arc and the bulldozer's blade footprint. Reads
## SiegeSystem / DynamiteSystem state every frame; changes nothing.

# the machines' shapes and colours live in MachineModels (shared with the paw)
const IRON := Color(0.62, 0.63, 0.68)      # tin, for the foil wrecking ball

var m: Match
var ctl: PlayerController

var _drops: Dictionary = {}       # uid -> seconds since it was put down (drop-in placement: DropInView.pose)
var _mat: Material
var _machines: Dictionary = {}   # uid -> {root, turret, barrel, cable, ball, blade}
var _sticks: Dictionary = {}     # uid -> Node3D
var _shots: Dictionary = {}      # uid -> MeshInstance3D
var _meteors: Dictionary = {}    # uid -> [rock Node3D, warning ring MeshInstance3D]
var _paws: Dictionary = {}       # uid -> [paw Node3D, shadow MeshInstance3D]
var _dots: Array[MeshInstance3D] = []
var _blade_cells: Array[MeshInstance3D] = []
var _t := 0.0


func _ready() -> void:
	_mat = PaperKit.vertex_mat(PaperKit.AUTO, 2.0)   # (card and foil, like the rest of the set)
	var dot_mat := PlayerController._clear_mat(Color(1, 1, 1, 0.75))
	for i in 16:
		var d := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.09
		sphere.height = 0.18
		d.mesh = sphere
		d.material_override = dot_mat
		d.visible = false
		add_child(d)
		_dots.append(d)
	var blade_mat := PlayerController._clear_mat(Color(1.0, 0.7, 0.1, 0.3))
	for i in 6:
		var b := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 1.02
		b.mesh = box
		b.material_override = blade_mat
		b.visible = false
		add_child(b)
		_blade_cells.append(b)


func _part(boxes: Array) -> MeshInstance3D:
	## Builds one mesh from [min, max, colour] box triples.
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for b: Array in boxes:
		ChunkMesher._box(v, c, b[0], b[1], b[2])
	var mesh := ArrayMesh.new()
	ChunkMesher._commit(mesh, v, c, _mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi


func _drop_view(uid: int) -> void:
	for node: Variant in (_machines[uid] as Dictionary).values():
		if is_instance_valid(node) and node is Node and not (node as Node).is_queued_for_deletion() and (node as Node).get_parent() == self:
			(node as Node).queue_free()
	_machines.erase(uid)
	_drops.erase(uid)


func _build(mc: SiegeSystem.Machine) -> Dictionary:
	var team: Color = UiKit.TEAM[mc.team] if mc.team >= 0 and mc.team < UiKit.TEAM.size() else MapGizmos.BRASS   # (a map's neutral machine nobody has claimed yet)
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(mc.cell)
	var parts := {"root": root, "team": mc.team}
	match mc.kind:
		Blocks.CANNON:
			# matchbox carriage on bottle caps, paper-towel-tube barrel (MachineModels)
			root.add_child(_part(MachineModels.cannon_deck(team)))
			var turret := Node3D.new()
			turret.position = Vector3(0.5, 0.46, 0.5)
			root.add_child(turret)
			turret.add_child(_part(MachineModels.cannon_turret()))
			var barrel := _part(MachineModels.cannon_barrel())
			barrel.position = Vector3(0, 0.62, 0)
			turret.add_child(barrel)
			parts["turret"] = turret
			parts["barrel"] = barrel
		Blocks.CRANE:
			root.add_child(_part(MachineModels.crane_base(team, SiegeSystem.CRANE_MAST)))
			var top := Node3D.new()
			top.position = Vector3(0.5, SiegeSystem.CRANE_MAST, 0.5)
			root.add_child(top)
			top.add_child(_part(MachineModels.crane_jib(SiegeSystem.CRANE_REACH)))
			parts["turret"] = top
			var cable := _part(MachineModels.crane_cable())
			add_child(cable)
			parts["cable"] = cable
			var ball := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = SiegeSystem.BALL_RADIUS
			sphere.height = SiegeSystem.BALL_RADIUS * 2.0
			ball.mesh = sphere
			ball.material_override = PaperKit.mat(IRON.lerp(team, 0.25), PaperKit.FOIL, false, 1.5)   # (a foil ball)
			add_child(ball)
			parts["ball"] = ball
		_:
			root.add_child(_part(MachineModels.dozer_tracks()))
			var body := Node3D.new()
			body.position = Vector3(0.5, 0, 0.5)
			root.add_child(body)
			body.add_child(_part(MachineModels.dozer_body(team)))
			var blade := _part(MachineModels.dozer_blade())
			blade.position = Vector3(0, 0, -0.5)
			body.add_child(blade)
			parts["turret"] = body
			parts["blade"] = blade
	return parts


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.contraptions", pt)


func _process_body(delta: float) -> void:
	_t += delta
	var alive := {}
	for mc: SiegeSystem.Machine in m.siege.machines.values():
		alive[mc.uid] = true
		if _machines.has(mc.uid) and int((_machines[mc.uid] as Dictionary).get("team", mc.team)) != mc.team:
			_drop_view(mc.uid)   # (a neutral machine changed hands: built again in its new colours)
		if not _machines.has(mc.uid):
			_machines[mc.uid] = _build(mc)
			if _t > 1.0 and DropInView.enabled():   # (put down mid-match, not there from the start)
				_drops[mc.uid] = 0.0
		var p: Dictionary = _machines[mc.uid]
		var root: Node3D = p["root"]
		var target := Vector3(mc.cell)
		# glide between cells instead of snapping (conveyors move a block at a time)
		if root.position.distance_to(target) > 2.5:
			root.position = target
		else:
			root.position = root.position.move_toward(target, delta * (9.0 if absf(target.y - root.position.y) > 0.01 else 1.0 / Config.MACHINE_MOVE_TIME))
		if _drops.has(mc.uid):
			var dt_: float = float(_drops[mc.uid]) + delta
			var pz := DropInView.pose(dt_)
			root.position.y = target.y + float(pz[0])
			root.scale = pz[1]
			if dt_ >= DropInView.duration():
				root.scale = Vector3.ONE
				_drops.erase(mc.uid)
			else:
				_drops[mc.uid] = dt_
		var lag := root.position - target
		match mc.kind:
			Blocks.CANNON:
				(p["turret"] as Node3D).rotation.y = mc.yaw
				(p["barrel"] as Node3D).rotation.x = mc.pitch
				(p["barrel"] as Node3D).position.z = mc.recoil * 0.25
			Blocks.CRANE:
				(p["turret"] as Node3D).rotation.y = mc.yaw
				var fwd := Vector3(-sin(mc.yaw), 0, -cos(mc.yaw))
				var tip := Vector3(mc.cell) + Vector3(0.5, SiegeSystem.CRANE_MAST, 0.5) + fwd * SiegeSystem.CRANE_REACH + lag
				var ball := SiegeSystem.ball_pos(mc) + lag
				(p["ball"] as Node3D).position = ball
				var cable: Node3D = p["cable"]
				cable.position = (tip + ball) * 0.5
				cable.scale = Vector3(1, tip.distance_to(ball), 1)
				cable.rotation = Vector3(-mc.theta, mc.yaw, 0)
			Blocks.DOZER:
				var f := SiegeSystem.facing(mc)
				var body: Node3D = p["turret"]
				# swing round to the new heading rather than snapping
				body.rotation.y = lerp_angle(body.rotation.y, atan2(-float(f.x), -float(f.z)), minf(1.0, delta * 12.0))
				(p["blade"] as Node3D).position.z = -0.5 - mc.recoil * 0.45
	for uid: int in _machines.keys():
		if not alive.has(uid):
			_drop_view(uid)
	_sync_shots()
	_sync_sticks(delta)
	_sync_meteors(delta)
	_sync_paws()
	_previews()


func _sync_meteors(delta: float) -> void:
	## Each falling meteor: a glowing rock with a fiery tail, and a red ring
	## pulsing on the ground where it will land, tightening as it nears.
	var alive := {}
	for mt in m.meteors.list:
		alive[mt.uid] = true
		var pair: Array = _meteors.get(mt.uid, [])
		if pair.is_empty():
			var rock := _part([
				[Vector3(-0.7, -0.7, -0.7), Vector3(0.7, 0.7, 0.7), Color(0.35, 0.22, 0.16)],
				[Vector3(-0.55, -0.85, -0.55), Vector3(0.55, 0.85, 0.55), Color(0.95, 0.45, 0.12)],
				[Vector3(-0.85, -0.5, -0.5), Vector3(0.85, 0.5, 0.5), Color(1.0, 0.75, 0.25)]])
			var tail := _part([[Vector3(-0.35, 0.8, -0.35), Vector3(0.35, 4.5, 0.35), Color(1.0, 0.55, 0.15)],
				[Vector3(-0.2, 4.5, -0.2), Vector3(0.2, 7.0, 0.2), Color(1.0, 0.8, 0.35)]])
			add_child(rock)
			add_child(tail)
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = Config.METEOR_RADIUS - 0.35
			torus.outer_radius = Config.METEOR_RADIUS
			torus.rings = 32
			ring.mesh = torus
			ring.material_override = PlayerController._clear_mat(Color(1.0, 0.15, 0.1, 0.75))
			add_child(ring)
			pair = [rock, ring, tail]
			_meteors[mt.uid] = pair
		var rock: Node3D = pair[0]
		var ring: MeshInstance3D = pair[1]
		var p := mt.pos()
		var fall := (mt.target - mt.start).normalized()
		rock.position = p
		rock.rotation += Vector3(3.0, 2.0, 1.0) * delta
		var tail: Node3D = pair[2]
		tail.position = p
		tail.quaternion = Quaternion(Vector3.UP, -fall)   # (streaming out behind it)
		ring.position = mt.target + Vector3(0, 0.08, 0)
		var k := 1.0 - mt.left() / maxf(mt.time, 0.01)
		# a smooth, slow close-in to the impact spot (no jitter: seizure safety)
		ring.scale = Vector3.ONE * lerpf(1.35, 1.0, smoothstep(0.0, 1.0, k))
	for uid: int in _meteors.keys():
		if not alive.has(uid):
			for node: Node in _meteors[uid]:
				node.queue_free()
			_meteors.erase(uid)


const FUR := Color(0.93, 0.6, 0.3)        # ginger tabby
const FUR_DARK := Color(0.78, 0.45, 0.2)
const BEAN := Color(1.0, 0.62, 0.7)


func _sync_paws() -> void:
	## Cat Attack: a giant ginger paw (pink toe beans underneath) on a long
	## arm reaching down from the sky, and its shadow on the ground, growing
	## and darkening until it slams.
	var alive := {}
	for p in m.cats.list:
		alive[p.uid] = true
		var pair: Array = _paws.get(p.uid, [])
		if pair.is_empty():
			var r := Config.CAT_RADIUS
			var paw := _part([
				[Vector3(-r * 0.75, 0.25, -r * 0.75), Vector3(r * 0.75, 1.4, r * 0.75), FUR],            # the pad
				[Vector3(-r * 0.9, 0.35, -r * 0.6), Vector3(r * 0.9, 1.25, r * 0.6), FUR],
				[Vector3(-r * 0.6, 0.35, -r * 0.9), Vector3(r * 0.6, 1.25, r * 0.9), FUR],
				[Vector3(-r * 0.45, 1.4, -r * 0.45), Vector3(r * 0.45, 60.0, r * 0.45), FUR],          # the arm, up into the sky
				[Vector3(-r * 0.47, 6.0, -r * 0.1), Vector3(r * 0.47, 7.0, r * 0.1), FUR_DARK],        # tabby stripes
				[Vector3(-r * 0.47, 10.0, -r * 0.1), Vector3(r * 0.47, 11.0, r * 0.1), FUR_DARK],
				[Vector3(-r * 0.4, 0.2, -r * 0.35), Vector3(r * 0.4, 0.3, r * 0.4), BEAN],             # the big bean
				[Vector3(-r * 0.85, 0.2, -r * 0.85), Vector3(-r * 0.45, 0.3, -r * 0.45), BEAN],        # toe beans
				[Vector3(-r * 0.25, 0.2, -r * 0.95), Vector3(r * 0.15, 0.3, -r * 0.55), BEAN],
				[Vector3(r * 0.3, 0.2, -r * 0.9), Vector3(r * 0.7, 0.3, -r * 0.5), BEAN],
				[Vector3(r * 0.55, 0.2, -r * 0.35), Vector3(r * 0.9, 0.3, r * 0.05), BEAN]])
			# (no real shadow: the disc below is its shadow, and a 60-block arm
			# shadowing itself in the sun's far cascade came out as blotchy acne)
			paw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(paw)
			var shadow := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = r
			disc.bottom_radius = r
			disc.height = 0.04
			shadow.mesh = disc
			shadow.material_override = PlayerController._clear_mat(Color(0.05, 0.03, 0.08, 0.5))
			add_child(shadow)
			pair = [paw, shadow]
			_paws[p.uid] = pair
		var node: Node3D = pair[0]
		var sh: MeshInstance3D = pair[1]
		node.position = p.target + Vector3(0, p.height(), 0)
		var k := clampf(p.t / maxf(p.time, 0.01), 0.0, 1.0)
		sh.position = p.target + Vector3(0, 0.06, 0)
		sh.scale = Vector3(0.35 + 0.65 * k, 1.0, 0.35 + 0.65 * k)
		sh.visible = not p.slammed
	for uid: int in _paws.keys():
		if not alive.has(uid):
			for node: Node in _paws[uid]:
				node.queue_free()
			_paws.erase(uid)


func _sync_shots() -> void:
	var alive := {}
	for s in m.siege.shots:
		alive[s.uid] = true
		var node: MeshInstance3D = _shots.get(s.uid)
		if node == null:
			node = MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.22
			sphere.height = 0.44
			node.mesh = sphere
			node.material_override = PaperKit.mat(Color(0.3, 0.27, 0.27), PaperKit.CARD, false, 3.0)   # (a balled-up card shot)
			add_child(node)
			_shots[s.uid] = node
		node.position = s.pos
	for uid: int in _shots.keys():
		if not alive.has(uid):
			(_shots[uid] as Node).queue_free()
			_shots.erase(uid)


func _sync_sticks(delta: float) -> void:
	var alive := {}
	for s in m.dynamite.sticks:
		alive[s.uid] = true
		var node: Node3D = _sticks.get(s.uid)
		if node == null and s.jam:
			# a Grape Jam Jar: purple jelly in glass, a red gingham lid, twine, a crooked label
			node = _part([
				[Vector3(-0.09, -0.12, -0.09), Vector3(0.09, 0.07, 0.09), Color(0.55, 0.2, 0.75)],
				[Vector3(-0.08, 0.07, -0.08), Vector3(0.08, 0.1, 0.08), Color(0.78, 0.6, 0.92)],
				[Vector3(-0.1, 0.1, -0.1), Vector3(0.1, 0.15, 0.1), Color(0.9, 0.3, 0.32)],
				[Vector3(-0.105, 0.085, -0.105), Vector3(0.105, 0.1, 0.105), Color(0.72, 0.58, 0.36)],
				[Vector3(-0.06, -0.07, 0.09), Vector3(0.06, 0.02, 0.1), Color(0.97, 0.95, 0.88)]])
			add_child(node)
			_sticks[s.uid] = node
		if node == null and s.whiteout:
			# a White-Out bottle: squat and white, a black cap, a pale label with a red stripe
			node = _part([
				[Vector3(-0.09, -0.13, -0.09), Vector3(0.09, 0.11, 0.09), Color(0.97, 0.97, 0.95)],
				[Vector3(-0.055, 0.11, -0.055), Vector3(0.055, 0.2, 0.055), Color(0.14, 0.12, 0.12)],
				[Vector3(-0.095, -0.07, -0.095), Vector3(0.095, 0.04, 0.095), Color(0.75, 0.86, 0.95)],
				[Vector3(-0.1, -0.02, -0.1), Vector3(0.1, 0.0, 0.1), Color(0.85, 0.25, 0.2)]])
			add_child(node)
			_sticks[s.uid] = node
		if node != null and s.whiteout:
			node.position = s.pos
			node.rotation += Vector3(s.vel.z, 0, -s.vel.x) * delta * 2.2
			continue
		if node == null and s.impulse:
			# an Impulse Grenade: a blue rubber bouncy ball (three crossed slabs
			# round it off), a band of masking tape, a bent-paperclip pull ring
			var blue := Color(0.2, 0.42, 0.95)
			node = _part([
				[Vector3(-0.1, -0.1, -0.1), Vector3(0.1, 0.1, 0.1), blue],
				[Vector3(-0.13, -0.07, -0.07), Vector3(0.13, 0.07, 0.07), blue],
				[Vector3(-0.07, -0.13, -0.07), Vector3(0.07, 0.13, 0.07), blue],
				[Vector3(-0.07, -0.07, -0.13), Vector3(0.07, 0.07, 0.13), blue],
				[Vector3(-0.135, -0.025, -0.075), Vector3(0.135, 0.025, 0.075), Color(0.94, 0.88, 0.68)],
				[Vector3(-0.075, -0.025, -0.135), Vector3(0.075, 0.025, 0.135), Color(0.94, 0.88, 0.68)],
				[Vector3(-0.01, 0.13, -0.01), Vector3(0.01, 0.17, 0.01), Color(0.74, 0.75, 0.8)],
				[Vector3(-0.05, 0.17, -0.008), Vector3(0.05, 0.185, 0.008), Color(0.74, 0.75, 0.8)],
				[Vector3(-0.05, 0.185, -0.008), Vector3(-0.035, 0.23, 0.008), Color(0.74, 0.75, 0.8)],
				[Vector3(0.035, 0.185, -0.008), Vector3(0.05, 0.23, 0.008), Color(0.74, 0.75, 0.8)]])
			var light := _part([[Vector3(-0.045, 0.09, -0.045), Vector3(0.045, 0.15, 0.045), Color(0.85, 1.0, 1.0)]])
			light.name = "Spark"
			node.add_child(light)
			add_child(node)
			_sticks[s.uid] = node
		elif node == null:
			node = _part([
				[Vector3(-0.07, -0.17, -0.07), Vector3(0.07, 0.17, 0.07), Color(0.9, 0.14, 0.12)],
				[Vector3(-0.075, -0.05, -0.075), Vector3(0.075, 0.05, 0.075), Color(0.98, 0.9, 0.75)],
				[Vector3(-0.078, 0.1, -0.078), Vector3(0.078, 0.125, 0.078), Color(0.8, 0.68, 0.46)],    # twine band
				[Vector3(-0.078, -0.125, -0.078), Vector3(0.078, -0.1, 0.078), Color(0.8, 0.68, 0.46)],
				[Vector3(-0.015, 0.17, -0.015), Vector3(0.015, 0.27, 0.015), Color(0.96, 0.93, 0.84)]])   # twisted paper wick
			var spark := _part([[Vector3(-0.05, 0.25, -0.05), Vector3(0.05, 0.35, 0.05), Color(1.0, 0.9, 0.3)]])
			spark.name = "Spark"
			node.add_child(spark)
			add_child(node)
			_sticks[s.uid] = node
		node.position = s.pos + Vector3(0, 0.05, 0)
		if s.impulse:
			node.position = s.pos
			if not s.stuck:
				node.rotation += Vector3(s.vel.z, 0, -s.vel.x) * delta * 2.2
			# (no fast blink: docs/STYLE_GUIDE.md section 4 caps flashing at 1 Hz.
			# A slow pulse while it flies, big and steady once it has stuck.)
			var glow := 1.6 if s.stuck else 0.7 + 0.3 * absf(sin(_t * PI))
			(node.get_node("Spark") as Node3D).scale = Vector3.ONE * glow
			continue
		# tumble with speed; a resting stick lies on its side
		var spin := Vector3(s.vel.z, 0, -s.vel.x) * delta * 2.2
		node.rotation += spin
		if s.resting and s.vel.length() < 0.3:
			node.rotation.z = lerp_angle(node.rotation.z, PI / 2.0, 0.2)
		# animated fuse: the spark swells as it runs out, with a slow 1 Hz pulse
		# (urgency is size, never a faster blink: docs/STYLE_GUIDE.md section 4)
		var burnt := 1.0 - clampf(s.fuse / Config.DYNAMITE_FUSE, 0.0, 1.0)
		var spark_node := node.get_node("Spark") as Node3D
		spark_node.scale = Vector3.ONE * (0.6 + 1.0 * burnt * burnt + 0.15 * absf(sin(_t * PI)))
	for uid: int in _sticks.keys():
		if not alive.has(uid):
			(_sticks[uid] as Node).queue_free()
			_sticks.erase(uid)


func _previews() -> void:
	var mc: SiegeSystem.Machine = ctl.machine() if ctl != null else null
	var arc: Array[Vector3] = []
	var cells: Array[Vector3i] = []
	if mc != null and mc.kind == Blocks.CANNON:
		arc = m.siege.predict(mc, _dots.size())
	elif ctl != null and ctl.rat != null and ctl.rat.hands_full() and ctl.rat.grab_charge >= 0.0:
		arc = GrappleSystem.predict(m.world, ctl.rat, ctl.forward(), ctl.rat.grab_charge, _dots.size())   # (a throw charging)
	elif mc != null and mc.kind == Blocks.DOZER:
		cells = SiegeSystem.dozer_cells(mc)
	for i in _dots.size():
		_dots[i].visible = i < arc.size()
		if i < arc.size():
			_dots[i].position = arc[i]
			_dots[i].scale = Vector3.ONE * (2.2 if i == arc.size() - 1 else 1.0)
	for i in _blade_cells.size():
		_blade_cells[i].visible = i < cells.size()
		if i < cells.size():
			_blade_cells[i].position = Vector3(cells[i]) + Vector3(0.5, 0.5, 0.5)
