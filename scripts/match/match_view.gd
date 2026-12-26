class_name MatchView
extends Node3D
## Presentation layer for a Match: sounds, particles, effect sprites (FxSprite),
## cheese pickups, crack overlay, floating text. Listens to Match signals and
## reads state; it never changes gameplay. Delete this node and the match still
## plays identically.

var bells: BellView   # the two Vault Alarm Bells
var office: OfficeEventsView   # the Dog Sniff nose and the blizzard's paper strips
var m: Match
var listener: Rat
var ctl: PlayerController     # where our crosshair is (dig sparks fly from there); may be null

var _pickups: Dictionary = {}       # uid -> MeshInstance3D
var _particle_mat: StandardMaterial3D
var _chip_mats: Array[StandardMaterial3D] = []   # papercraft: torn card and paper chips for bursts
var crumple: CrumpleView          # the crumpled-paper damage overlay (one box per damaged cell)
var scraps: ScrapPool            # confetti, cardboard scraps and dust in one draw call (pooled, no allocation a burst)
var juice: GizmoJuice             # the gizmos' three-beat juice (pops, rings, ripples, craft sounds)
var drops: DropInView             # placed blocks and gizmos drop into place (THOCK, squash, chalk puff)
var setup_wall: SetupWallView      # the Setup Phase's wall folding down at GO (null without a Setup Phase)
var _t := 0.0
var crumbs: CrumbTrail
var teleporters: TeleporterView
var arcs: GizmoArcView              # the rainbow chalk gizmo paths (R)
var rube: RubeView                 # the Desk Fans' blades and streams, the grabbers' arms, the sticky hands
var tallies: InkTallies            # pencil strokes on gizmos that brought a cheese home
var tape: TapeView                 # the cream masking tape round reinforced gizmos
var mapgiz: MapGizmoView           # the map's own gizmos: levers, hazard tape, anchor ghosts
var pings: PingView                # Squeak Ping pins (your team's)
var crystals: CrystalGlow          # real light from the glow crystals nearest the camera
var capture: CaptureView           # Capture the Cheese: pedestals, wheels, PAWS badges, spotlights (null in other modes)


func _ready() -> void:
	m.fx.connect(_on_fx)
	crumbs = CrumbTrail.new()
	crumbs.name = "Crumbs"
	add_child(crumbs)
	teleporters = TeleporterView.new()
	teleporters.name = "Teleporters"
	teleporters.m = m
	add_child(teleporters)
	rube = RubeView.new()
	rube.name = "Transport gizmos"
	rube.m = m
	rube.view = self
	add_child(rube)
	tape = TapeView.new()
	tape.name = "Reinforcing tape"
	tape.m = m
	tape.view = self
	add_child(tape)
	tallies = InkTallies.new()
	tallies.name = "Tally marks"
	tallies.m = m
	tallies.view = self
	add_child(tallies)
	mapgiz = MapGizmoView.new()
	mapgiz.name = "Map gizmos"
	mapgiz.m = m
	mapgiz.view = self
	add_child(mapgiz)
	arcs = GizmoArcView.new()
	arcs.name = "Gizmo paths"
	arcs.m = m
	arcs.view = self
	add_child(arcs)
	pings = PingView.new()
	pings.name = "Pings"
	pings.m = m
	pings.view = self
	add_child(pings)
	crystals = CrystalGlow.new()
	crystals.name = "Crystals"
	crystals.m = m
	add_child(crystals)
	if m.capture.on:
		capture = CaptureView.new()
		capture.name = "Capture"
		capture.m = m
		add_child(capture)
	for i in 6:
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.vertex_color_use_as_albedo = true
		cm.albedo_texture = load("res://assets/props/chip_%d.png" % i)
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		cm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_chip_mats.append(cm)
	_particle_mat = StandardMaterial3D.new()
	_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_particle_mat.vertex_color_use_as_albedo = true
	crumple = CrumpleView.new(m)
	add_child(crumple)
	juice = GizmoJuice.new(self)
	add_child(juice)
	scraps = ScrapPool.new()
	add_child(scraps)
	drops = DropInView.new()
	drops.name = "Drop-in placement"
	drops.view = self
	add_child(drops)
	if m.setup_phase.enabled():
		setup_wall = SetupWallView.new()
		setup_wall.view = self
		add_child(setup_wall)
	bells = BellView.new()
	add_child(bells)
	bells.setup(m)
	office = OfficeEventsView.new()
	add_child(office)
	office.setup(m)
	if m.lobby:
		_gallery_labels()
	elif String(m.settings.get("arena", "")) == Showroom.ID and String(m.settings.get("map_file", "")) == "":
		_showroom()
	elif String(m.settings.get("arena", "")) == PropGallery.ID and String(m.settings.get("map_file", "")) == "":
		_prop_gallery()


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.match_view", pt)


func underfoot(p: Vector3) -> int:
	## The block paws at `p` land on: a belt, highway or trap they stand in, or
	## the floor below.
	var here := m.world.get_cell(Vector3i((p + Vector3(0, 0.05, 0)).floor()))
	if here != Blocks.AIR and here != Blocks.WATER and here != Blocks.LAVA and here != Blocks.LADDER:
		return here
	return m.world.get_cell(Vector3i((p - Vector3(0, 0.1, 0)).floor()))


var _steps := Footsteps.new()   # paw pats under your rat and the two nearest others
var _landing := CheeseLanding.new()   # loose cheese lands with a plop and a squash


func _process_body(delta: float) -> void:
	_t += delta
	if listener != null and m.world != null:
		for st: Array in _steps.step(m.rats, listener, delta, underfoot, ear()):
			_sound(String(st[0]), st[1], 1.0, float(st[2]), 1.2)
	# sync pickup visuals with authoritative pickups
	var alive := {}
	for p in m.pickups:
		alive[p.uid] = true
		var node: MeshInstance3D = _pickups.get(p.uid)
		if node == null:
			node = _make_pickup(p.kind)
			_pickups[p.uid] = node
		node.position = p.pos + Vector3(0, 0.12 + 0.08 * sin(_t * 3.0 + p.uid), 0)
		node.rotation.y = _t * 1.5 + p.uid
		if p.kind == "cheese":
			_express_look(node, p)
		elif MoonCheese.is_moon(p.kind):
			_moon_look(node, p)
		var sq := rube.clip_squeeze(p.pos) if rube != null and not rube.catapults_idle() else -1.0
		if sq >= 0.0:   # (in a Binder-Clip Catapult's jaws: still, and squashed as it winds up)
			var held := sq * 0.35
			if not (p.express or MoonCheese.is_moon(p.kind)):
				node.scale = Vector3.ONE   # (those two set their own scale every frame)
			node.scale *= Vector3(1.0 + held * 0.85, 1.0 - held, 1.0 + held * 0.85)
			node.position = p.pos + Vector3(0, 0.12 - held * 0.1, 0)
			node.set_meta("sq", true)
		elif node.has_meta("sq"):
			node.remove_meta("sq")
			if not (p.express or MoonCheese.is_moon(p.kind)):
				node.scale = Vector3.ONE
		if p.kind == "cheese" and not p.express and m.world != null:
			if _landing.note(p.uid, p.pos, m.world.solid_point(p.pos - Vector3(0, CheeseLanding.GROUND_PROBE, 0))):
				_sound("cheese_drop", p.pos, randf_range(0.92, 1.08), -4.0)
			if sq < 0.0:
				node.scale = _landing.squash(p.uid, delta)
	for uid: int in _pickups.keys():
		if not alive.has(uid):
			(_pickups[uid] as Node).queue_free()
			_pickups.erase(uid)
			_landing.forget(uid)
			_moon_prev.erase(uid)


func warmup_models() -> Array[Node3D]:
	## Pickups, for the shader warm-up (GameSession).
	var out: Array[Node3D] = []
	for kind: String in ["cheese", "scrap", "stash", MoonCheese.BIG, MoonCheese.SIDE]:
		out.append(_make_pickup(kind))   # (the moons bring their halo, star trail and marker)
		out[-1].name = "Pickup %s" % kind
	out.append(_make_express_deco())
	out[-1].name = "Express tag"
	return out


func warmup_effects(at: Vector3) -> void:
	# every effect sprite sheet, shown once: loaded from disk and sent to the
	# GPU now, not mid-game (the first explosion's sheet alone took ~16 ms)
	for fx_name: String in FxSheets.SHEETS:
		FxSprite.play(self, fx_name, at, 0.3, null, 0.2, Color(0.8, 0.6, 0.4) if fx_name.begins_with("break") else Color(0, 0, 0, 0))
	comic_burst(at, 1.0)
	_burst(at, Color(0.7, 0.5, 0.3), 4, 1.0)
	_smoke(at, 1.0)
	_shockwave(at, 1.0, Color(1, 0.8, 0.4))
	_moon_ring(at, true, 0.2)
	# the crumpled-paper skin: the first dig hit of a match otherwise compiles it mid-swing
	var cell := Vector3i(at.round())
	if not crumple.cells.has(cell):
		crumple.set_ratio(cell, 0.5)
		get_tree().create_timer(0.3).timeout.connect(crumple.erase.bind(cell))


static var _cheese_mats: Dictionary = {}   # PaperKit.look -> the cheese-card material
static var _cheese_shell: ShaderMaterial    # the warm rim-light shell round it and the loose wedge (dropped while VisualSwitches "rim" is off)
static var rim_on := true


static func set_rim(on: bool) -> void:
	## VisualSwitches "rim": the rats' rim light and the loose cheese's shell.
	rim_on = on
	for mat: ShaderMaterial in _cheese_mats.values():
		mat.next_pass = _cheese_shell if on else null
	dress_wedges()


static func cheese_material() -> Material:
	## The Giant Cheese Wheel: yellow card plus a warm rim-light shell (pop-out
	## lighting), one per paper look (the Graphics level swaps PaperKit's shader).
	if not _cheese_mats.has(PaperKit.look):
		var card := (PaperKit.mat(Color(1.0, 0.82, 0.18), PaperKit.CARD, false, 3.0) as ShaderMaterial).duplicate() as ShaderMaterial
		if _cheese_shell == null:
			_cheese_shell = ShaderMaterial.new()
			_cheese_shell.shader = load("res://assets/shaders/warm_rim_shell.gdshader")
		card.next_pass = _cheese_shell if rim_on else null
		_cheese_mats[PaperKit.look] = card
	return _cheese_mats[PaperKit.look]


static var _wedge_mats: Dictionary = {}   # express? -> the loose wedge's material
static var _express_shell: ShaderMaterial


static func wedge_material(express := false) -> Material:
	## Loose cheese: Beani's wedge (PicoModels) plus the same warm rim shell.
	## Cheese Express: a wide golden glow round it instead.
	if not _wedge_mats.has(express):
		_wedge_mats[express] = PicoModels.material(PicoModels.CHEESE).duplicate()
		dress_wedges()
	return _wedge_mats[express]


static func dress_wedges() -> void:
	## The look of the day (PicoLooks) with the rim shell over it.
	cheese_material()   # (makes the shell)
	for express: bool in _wedge_mats:
		var card: ShaderMaterial = _wedge_mats[express]
		PicoModels.dress(card)
		if not rim_on:
			continue
		if express:
			if _express_shell == null:
				_express_shell = _cheese_shell.duplicate() as ShaderMaterial
				_express_shell.set_shader_parameter("rim_color", Color(1.0, 0.84, 0.22))
				_express_shell.set_shader_parameter("grow", 0.4)
				_express_shell.set_shader_parameter("strength", 1.0)
			card.next_pass = _express_shell
		elif card.next_pass == null:   # (a look with an outline of its own keeps that)
			card.next_pass = _cheese_shell


const Showroom := preload("res://scripts/world/arenas/showroom.gd")
const PropGallery := preload("res://scripts/world/arenas/prop_gallery.gd")
const CONFETTI := [Color(0.95, 0.35, 0.55), Color(0.3, 0.75, 0.95), Color(1.0, 0.85, 0.25), Color(0.45, 0.85, 0.45), Color(0.98, 0.98, 0.94)]


func _express_look(node: MeshInstance3D, p: Match.Pickup) -> void:
	## A loose cheese in Express State: golden glow, a trail of paper
	## confetti and a little paper tag reading "48m × 4" (CheeseExpress.tag).
	var deco := node.get_node_or_null("Express") as Node3D
	if not p.express:
		if deco != null:
			node.remove_child(deco)
			deco.queue_free()
			node.material_override = wedge_material()
			node.scale = Vector3.ONE
		return
	if deco == null:
		deco = _make_express_deco()
		node.add_child(deco)
		node.material_override = wedge_material(true)
	node.scale = Vector3.ONE * (1.15 + 0.05 * sin(_t * 2.5))   # (a slow breath, never a flash)
	var tag := deco.get_node("Tag") as Label3D
	tag.text = CheeseExpress.tag(p.express_dist, p.express_n)


func _make_express_deco() -> Node3D:
	var deco := Node3D.new()
	deco.name = "Express"
	# the glow: a soft gold disc that always faces the camera
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	halo.mesh = quad
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.no_depth_test = false
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.82, 0.3, 0.75))
	grad.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	hm.albedo_texture = tex
	halo.material_override = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deco.add_child(halo)
	# the trail: paper confetti left hanging in the air behind it
	var trail := CPUParticles3D.new()
	var chip := QuadMesh.new()
	chip.size = Vector2.ONE * 0.13
	chip.material = _chip_mats[randi() % 4]
	trail.mesh = chip
	trail.amount = 28
	trail.lifetime = 0.9
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.9
	trail.gravity = Vector3(0, -3.0, 0)
	trail.angle_max = 360.0
	trail.angular_velocity_min = -360.0
	trail.angular_velocity_max = 360.0
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 1.2
	var cg := Gradient.new()
	cg.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	cg.colors = PackedColorArray(CONFETTI)
	trail.color_initial_ramp = cg
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.emitting = Graphics.trails()
	trail.visible = Graphics.trails()
	deco.add_child(trail)
	# the combo tag: a scrap of paper with the distance and the gizmo count
	var tag := Label3D.new()
	tag.name = "Tag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0014
	tag.font_size = 26
	tag.outline_size = 14
	tag.modulate = UiKit.INK
	tag.outline_modulate = Color(0.99, 0.95, 0.82)
	tag.position = Vector3(0, 0.62, 0)
	tag.no_depth_test = false   # (a wall hides it: no clutter across the map)
	deco.add_child(tag)
	return deco


func _gallery_labels() -> void:
	## The lobby's Chisel Art Gallery: a paper label over each prop, and a
	## sign by the free carving stone.
	var c := Vector3(MapGenerator.LOBBY_CENTER)
	for e: Array in MapGenerator.LOBBY_GALLERY:
		var id := String(e[0])
		var size := Vector3(MicroProps.size_of(id, int(e[2])))
		var o: Vector3 = c + Vector3(e[1] as Vector3i) + Vector3(0, MapGenerator.GROUND - c.y - 1, 0)
		_gallery_label(o + Vector3(size.x * 0.5, size.y + 0.9, size.z * 0.5), MicroProps.title(id), 36)
	var h := c + Vector3(MapGenerator.LOBBY_FREE_STONE) + Vector3(1.0, MapGenerator.GROUND - c.y + 3.2, 1.5)
	_gallery_label(h, "CHISEL ART GALLERY\nFree carving stone - dig it!\nEvery rat has the Chisel and the Pantograph (Blocks):\ncopy any prop whole, then carve your own.", 30)


func _gallery_label(at: Vector3, text: String, font_size: int, far := 0.0, parent: Node3D = null) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.16, 0.13, 0.1)            # (dark ink...)
	l.outline_modulate = Color(0.98, 0.95, 0.85)   # (...on cream paper)
	l.outline_size = 14
	l.position = at
	if far > 0.0:
		l.visibility_range_end = far               # (a hall of them: only the near ones are drawn)
	(parent if parent != null else self).add_child(l)


func _showroom() -> void:
	## The Showroom arena: a paper label over every exhibit, and the exhibits
	## that are not blocks - the tools and thrown gizmos (their paw props,
	## blown up), the gear (its icon on a card) and the Menagerie machines
	## (their models, standing still). Both halves: the other team's side is
	## the same turned round. Nothing here moves or is lit; the labels and
	## models are only drawn from near by.
	var hall := Node3D.new()
	hall.name = "Showroom"
	add_child(hall)
	var machines := MenagerieView.new()   # (never in the tree: only its model builder is used)
	var icons: Texture2D = load("res://assets/icons/icons.png")
	for e: Dictionary in Showroom.exhibits():
		for side in 2:
			var at: Vector3 = Showroom.label_at(e)
			var stand: Vector3 = Showroom.stand_at(e)
			if side == 1:
				at = Showroom.turned(at)
				stand = Showroom.turned(stand)
			_gallery_label(at, String(e["name"]), 30, Showroom.LABEL_FAR, hall)
			var model: Node3D = null
			match String(e["t"]):
				"model":
					model = _showroom_tool(String(e["id"]), side)
				"gear":
					var card := Sprite3D.new()
					card.texture = icons
					card.region_enabled = true
					var i := IconSheet.IDS.find(String(e["id"]))
					card.region_rect = Rect2((i % IconSheet.COLS) * IconSheet.CELL, (i / IconSheet.COLS) * IconSheet.CELL, IconSheet.CELL, IconSheet.CELL)
					card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					card.pixel_size = 0.9 / IconSheet.CELL
					card.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
					card.position = Vector3(0, 0.55, 0)
					card.visible = i >= 0
					model = Node3D.new()
					model.add_child(card)
				"mob":
					var a := Automaton.new()
					a.kind = String(e["id"])
					a.def = MenagerieSystem.ROSTER[a.kind]
					model = machines._build(a)
					a.free()   # (only its kind was needed: the model keeps nothing of it)
					if model.get_parent() != null:
						model.get_parent().remove_child(model)
			if model == null:
				continue
			model.position = stand
			model.rotation.y = PI * side + 0.5
			hall.add_child(model)
			for mi: Node in model.find_children("*", "GeometryInstance3D", true, false):
				(mi as GeometryInstance3D).visibility_range_end = Showroom.LABEL_FAR * 2.0
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	machines.free()


func _prop_gallery() -> void:
	## The Prop Gallery arena: a paper label over every carved prop and a sign
	## at the head of each arena's row, in both halves. The props themselves
	## are blocks (stamped by the arena), so only the labels are added here.
	var hall := Node3D.new()
	hall.name = "PropGallery"
	add_child(hall)
	for e: Dictionary in PropGallery.exhibits():
		var at: Vector3 = Showroom.label_at(e)
		for side in 2:
			_gallery_label(Showroom.turned(at) if side == 1 else at, String(e["name"]), 34 if e["t"] == "sign" else 30, PropGallery.LABEL_FAR, hall)


func _showroom_tool(id: String, team: int) -> Node3D:
	## A tool or thrown gizmo as an exhibit: the model a rat holds, at about
	## two thirds of a block.
	var root := Node3D.new()
	var prop: Node3D = null
	match id:
		"wrench":
			prop = ToolModels.wrench(2.6)
		"pumpgun":
			prop = ToolModels.pump_gun(2.6)
		_:
			prop = PawProps.make(id, team, UiKit.team_ink(team))
			if prop != null:
				prop.scale = Vector3.ONE * 4.5
	if prop == null:
		root.free()
		return null
	prop.position = Vector3(0, 0.4, 0)
	root.add_child(prop)
	return root


func _moon_look(node: MeshInstance3D, p: Match.Pickup) -> void:
	## Celestial Moon Cheese: it tumbles slowly and breathes gently; once a
	## gizmo has it, the Express tag shows the distance and the gizmo count.
	## Nothing on any cheese blinks or strobes (seizure safety): the last
	## seconds of an untouched moon are a calm, steady fade - it shrinks, its
	## halo dims and its marker greys - then it crumbles.
	node.rotation = Vector3(_t * 0.7 + p.uid, _t * 0.9, 0.0)
	var fade := moon_fade(p)
	node.scale = Vector3.ONE * (1.0 + 0.04 * sin(_t * 2.0 + p.uid)) * lerpf(0.5, 1.0, fade)
	var deco := node.get_node("Moon") as Node3D
	deco.global_rotation = Vector3.ZERO   # (the marker and tag stay upright while the cheese tumbles)
	var halo := deco.get_node_or_null("Halo") as MeshInstance3D
	if halo != null:
		(halo.material_override as StandardMaterial3D).albedo_color.a = fade
	var mark := deco.get_node_or_null("Marker") as Sprite3D
	if mark != null:
		mark.modulate.a = lerpf(0.35, 1.0, fade)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:   # (gently smaller on screen the further away it is)
			mark.scale = Vector3.ONE * moon_icon_scale(cam.global_position.distance_to(mark.global_position))
	_moon_drop_mark(deco.get_node_or_null("Drop") as Sprite3D, p, fade)
	var tag := deco.get_node("Tag") as Label3D
	tag.visible = p.express
	if p.express:
		tag.text = CheeseExpress.tag(p.express_dist, p.express_n)


var _moon_prev: Dictionary = {}   # pickup uid -> [where a moon cheese was last frame, its last move] (its drop marker)


func _moon_drop_mark(drop: Sprite3D, p: Match.Pickup, fade: float) -> void:
	## The flat moon icon on the ground where a falling moon cheese will land.
	## Clients have no pickup velocity, so it shows only while the cheese drops
	## (nearly) straight down - a sky drop or a re-drop - never under a sprung
	## arc, where "straight below" is not where it lands. It grows steadily,
	## never pulses, as the cheese comes down (seizure safety).
	if drop == null:
		return
	var last: Array = _moon_prev.get(p.uid, [p.pos, Vector3.ZERO])
	var step: Vector3 = last[1]
	if not p.pos.is_equal_approx(last[0]):   # (a client's snapshots move it in steps: keep the last real move)
		step = p.pos - last[0]
	_moon_prev[p.uid] = [p.pos, step]
	var ground := MoonCheese.ground_below(m.world, p.pos) if m.world != null else NAN
	var gap := p.pos.y - ground
	drop.visible = not is_nan(ground) and gap > MOON_DROP_MIN_GAP and step.y <= 0.0 \
			and Vector2(step.x, step.z).length() <= maxf(-step.y, 0.0) * 0.25 + 0.02
	if not drop.visible:
		return
	var s := lerpf(1.0, MOON_DROP_FAR, clampf(gap / Config.MOON_SKY, 0.0, 1.0))
	drop.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * s),
		Vector3(p.pos.x, ground + MOON_DROP_LIFT, p.pos.z))
	drop.modulate.a = 0.9 * fade


static func moon_drop_sprite(big: bool) -> Sprite3D:
	## The landing icon: the moon's own paper token lying flat on the ground.
	var drop := Sprite3D.new()
	drop.texture = moon_icon(big)
	drop.shaded = false
	drop.double_sided = true
	drop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	drop.pixel_size = (MOON_DROP_SIZE if big else MOON_DROP_SIZE * 0.75) / float(MOON_ICON_PX)
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.rotation.x = -PI * 0.5   # (lying flat, face up)
	return drop


static func moon_fade(p: Match.Pickup) -> float:
	## 1 = whole; falls steadily to 0 over the last MOON_FADE s of an untouched
	## moon, or of an Express one stranded off its route (never oscillates).
	if p.moon_idle < 0.0 or p.moon_idle >= Config.MOON_FADE:
		return 1.0
	return clampf(p.moon_idle / Config.MOON_FADE, 0.0, 1.0)


const MOON_ICON_PX := 64
const MOON_ICON_SIZE := 0.5   # (world size of the icon up close)
const MOON_DROP_SIZE := 1.4   # world size of the flat landing icon under a falling (centre) moon cheese...
const MOON_DROP_FAR := 0.75   # ...this share of it while the cheese is still MOON_SKY up (it grows as it nears)
const MOON_DROP_LIFT := 0.07  # (just above the ground, clear of z-fighting; the warning ring's icon sits a hair lower)
const MOON_DROP_MIN_GAP := 0.9   # (blocks the cheese must be above the ground for the icon to show)
static var _moon_icons: Dictionary = {}   # big (bool) -> ImageTexture


static func moon_icon_scale(dist: float) -> float:
	## The marker grows a little with distance so it stays findable, but more
	## slowly than distance shrinks it: far moons read smaller than near ones.
	return clampf(0.8 + dist * 0.06, 0.8, 4.0)


static func moon_icon(big: bool) -> ImageTexture:
	## A paper token drawn once: amber-gold with a dark ink edge and a cream
	## paper rim. Big = full moon with craters and four stars around it
	## (the centre 2x cheese); side = a plain crescent (1x).
	if _moon_icons.has(big):
		return _moon_icons[big]
	var n := MOON_ICON_PX
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var gold := Color(1.0, 0.78, 0.22)
	var crater := Color(0.86, 0.55, 0.12)
	var ink := Color(0.24, 0.15, 0.05)
	var paper := Color(0.99, 0.95, 0.82)
	var mid := Vector2(n, n) * 0.5
	var rad := 21.0 if big else 24.0
	var stars: Array[Vector2] = [Vector2(32, 4), Vector2(60, 32), Vector2(32, 60), Vector2(4, 32)]
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5)
			var sd := p.distance_to(mid) - rad   # signed distance to the shape (<0 inside)
			if not big:   # the crescent: the disc minus a disc nudged up and right
				sd = maxf(sd, -(p.distance_to(mid + Vector2(10, -7)) - rad * 0.86))
			var col := Color(0, 0, 0, 0)
			if sd < -3.0:
				col = gold
				if big:
					for cr: Vector3 in [Vector3(25, 26, 5.0), Vector3(39, 36, 6.5), Vector3(29, 41, 3.5)]:
						if p.distance_to(Vector2(cr.x, cr.y)) < cr.z:
							col = crater
			elif sd < 0.0:
				col = ink
			elif sd < 2.5:
				col = paper
			if big and col.a == 0.0:
				for st: Vector2 in stars:   # four-point stars: |dx| * |dy| small near the axes
					var d := (p - st).abs()
					if d.x + d.y < 4.5 or (d.x < 1.2 and d.y < 4.0) or (d.y < 1.2 and d.x < 4.0):
						col = ink if d.x + d.y > 3.0 else gold
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_moon_icons[big] = tex
	return tex


static var _moon_mats: Dictionary = {}   # "big" / "side" / "crater" -> material


static func moon_material(which: String) -> StandardMaterial3D:
	## Amber-gold card that glows from inside (it is piping hot); the craters darker.
	if not _moon_mats.has(which):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.76, 0.2) if which != "crater" else Color(0.86, 0.55, 0.12)
		mat.roughness = 0.9
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.62, 0.12) if which != "crater" else Color(0.55, 0.28, 0.05)
		mat.emission_energy_multiplier = 1.4 if which == "big" else (0.9 if which == "side" else 0.3)
		mat.rim_enabled = true
		mat.rim = 0.8
		_moon_mats[which] = mat
	return _moon_mats[which]


func _make_moon(node: MeshInstance3D, big: bool) -> void:
	## A round, cratered cheese moon (bigger and brighter for the centre one),
	## a halo, a trail of stars and paper confetti, and a marker everyone can
	## see through walls.
	var r := 0.6 if big else 0.42
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 14
	ball.rings = 8
	node.mesh = ball
	node.material_override = moon_material("big" if big else "side")
	for i in 6:
		var crater := MeshInstance3D.new()
		var dent := SphereMesh.new()
		dent.radius = r * (0.22 + 0.06 * (i % 3))
		dent.height = dent.radius * 0.8
		crater.mesh = dent
		crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crater.material_override = moon_material("crater")
		var dir := Vector3(cos(i * 2.4), sin(i * 1.7) * 0.8, sin(i * 2.4)).normalized()
		crater.position = dir * r * 0.86
		crater.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
		node.add_child(crater)
	var deco := Node3D.new()
	deco.name = "Moon"
	node.add_child(deco)
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (2.6 if big else 1.8)
	halo.mesh = quad
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
	grad.set_color(1, Color(1.0, 0.6, 0.15, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	hm.albedo_texture = tex
	halo.material_override = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deco.add_child(halo)
	# the starry trail: little white-gold stars and paper bits hanging in the air behind it
	var trail := CPUParticles3D.new()
	var star := QuadMesh.new()
	star.size = Vector2.ONE * 0.12
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	star.material = sm
	trail.mesh = star
	trail.amount = 40 if big else 26
	trail.lifetime = 1.4
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.initial_velocity_min = 0.1
	trail.initial_velocity_max = 0.6
	trail.gravity = Vector3(0, -0.6, 0)
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = r
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.4
	var sg := Gradient.new()
	sg.set_color(0, Color(1.0, 1.0, 0.92, 1.0))
	sg.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
	trail.color_ramp = sg
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.emitting = Graphics.trails()
	trail.visible = Graphics.trails()
	deco.add_child(trail)
	# the through-wall marker: a small paper icon both teams can always see -
	# a full cratered moon ringed with stars for the centre (2x) cheese, a
	# crescent for a side (1x) one. No words.
	var mark := Sprite3D.new()
	mark.name = "Marker"
	mark.texture = moon_icon(big)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.render_priority = 2
	mark.shaded = false
	mark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mark.pixel_size = MOON_ICON_SIZE / float(MOON_ICON_PX)
	mark.position = Vector3(0, r + 0.8, 0)
	deco.add_child(mark)
	# the landing icon on the ground below it while it drops (_moon_drop_mark)
	var drop := moon_drop_sprite(big)
	drop.name = "Drop"
	drop.position = Vector3(0, -r - 0.1, 0)   # (warm-up: in view; in play it is placed every frame)
	deco.add_child(drop)
	var tag := Label3D.new()
	tag.name = "Tag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0013
	tag.font_size = 24
	tag.outline_size = 12
	tag.modulate = UiKit.INK
	tag.outline_modulate = Color(0.99, 0.95, 0.82)
	tag.position = Vector3(0, r + 0.35, 0)
	tag.visible = false
	deco.add_child(tag)


func _moon_ring(at: Vector3, big: bool, seconds: float, icon := false) -> void:
	## The golden landing ring that warns where a moon cheese will fall; on the
	## ground (`icon`) it rings the flat moon icon that marks the very spot.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.6 if big else 1.1
	torus.outer_radius = torus.inner_radius + 0.18
	torus.rings = 32
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.82, 0.25)
	mat.no_depth_test = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = at + Vector3(0, 0.08, 0)
	add_child(ring)
	var mark: Sprite3D = null
	if icon:
		mark = moon_drop_sprite(big)
		mark.scale = Vector3.ONE * MOON_DROP_FAR
		# (at the ground under the spot - the spot stands 0.15 up - just under the falling cheese's own icon)
		mark.position = Vector3(0, -0.15 - 0.08 + MOON_DROP_LIFT - 0.02, 0)
		mark.modulate.a = 0.0
		ring.add_child(mark)
	# calm, never a pulse (seizure safety): it settles in once from a little
	# wider while it fades up, then holds steady until the cheese lands
	ring.scale = Vector3.ONE * 1.3
	mat.albedo_color.a = 0.0
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE, minf(seconds, 2.5)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.9, 0.8)
	if mark != null:
		tw.parallel().tween_property(mark, "modulate:a", 0.9, 0.8)
	get_tree().create_timer(seconds + 0.3, false).timeout.connect(ring.queue_free)   # (it waits through a pause)


func _make_pickup(kind: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat: Material
	if MoonCheese.is_moon(kind):
		_make_moon(node, kind == MoonCheese.BIG)
		add_child(node)
		return node
	if kind == "cheese":
		node.mesh = PicoModels.mesh(PicoModels.CHEESE, 0.34)
		mat = wedge_material()   # (Beani's wedge, with a warm rim)
	elif kind == "scrap":
		# knocked-loose scrap (Scrap Race): a crumpled twist of brass foil with
		# a tin gear on top, like the Team Stash heap (STYLE_GUIDE)
		var bits := BoxMesh.new()
		bits.size = Vector3(0.32, 0.18, 0.32)
		node.mesh = bits
		mat = PaperKit.mat(PICKUP_BRASS, PaperKit.FOIL, true, 3.0)
		if Graphics.fx() >= 1.0:
			_pickup_part(node, _gear_mesh(), PaperKit.mat(PICKUP_TIN, PaperKit.FOIL, false, 3.0), Vector3(0.03, 0.12, 0.02), Vector3(0, 0, 0.35))
	else:
		var sack := BoxMesh.new()
		sack.size = Vector3(0.4, 0.4, 0.4)
		node.mesh = sack
		mat = PaperKit.mat(Color(0.62, 0.45, 0.28), PaperKit.KRAFT, true, 3.0)   # (a kraft-paper parcel)
		if Graphics.fx() >= 1.0:   # (tied up with twine, both ways)
			var twine := PaperKit.mat(PICKUP_TWINE, PaperKit.AUTO, true, 2.0)
			_pickup_part(node, _band_mesh(), twine, Vector3.ZERO, Vector3.ZERO)
			_pickup_part(node, _band_mesh(), twine, Vector3.ZERO, Vector3(0, PI / 2, 0))
	node.material_override = mat
	add_child(node)
	return node


const PICKUP_BRASS := Color(0.86, 0.64, 0.3)
const PICKUP_TIN := Color(0.74, 0.76, 0.78)
const PICKUP_TWINE := Color(0.78, 0.66, 0.46)
static var _gear: CylinderMesh
static var _band: BoxMesh


static func _gear_mesh() -> CylinderMesh:
	if _gear == null:
		_gear = CylinderMesh.new()
		_gear.top_radius = 0.12
		_gear.bottom_radius = 0.12
		_gear.height = 0.05
		_gear.radial_segments = 8   # (eight flats read as gear teeth at this size)
		_gear.rings = 1
	return _gear


static func _band_mesh() -> BoxMesh:
	if _band == null:
		_band = BoxMesh.new()
		_band.size = Vector3(0.05, 0.42, 0.42)
	return _band


static func _pickup_part(node: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> void:
	## A small shared part on a pickup (no shadow: they are small and bob).
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


const OTHERS_DIG_GAIN := -9.0     # dB: someone else digging, quieter than your own paws
const OTHERS_DIG_FALLOFF := 1.3   # dB per block for it (everything else: 0.7)


func ear() -> Vector3:
	## Where you see and hear from: your rat, or the camera while you spectate.
	if ctl != null and ctl.spec.active() and ctl.cam != null and ctl.cam.is_inside_tree():
		return ctl.cam.global_position
	return listener.position if listener != null else Vector3.ZERO


func _volume(pos: Vector3, falloff := 0.7) -> float:
	## Distance attenuation in dB; returns -100 when too far to hear.
	if listener == null:
		return 0.0
	var d := ear().distance_to(pos)
	return -100.0 if d > 30.0 and d * falloff > 21.0 else -d * falloff   # (a gentler falloff is meant to be heard from further off)


func _sound(sound: String, pos: Vector3, pitch := 1.0, gain := 0.0, falloff := 0.7) -> void:
	var v := _volume(pos, falloff)
	if v > -50.0:
		Sfx.play(sound, v + gain, pitch)


func _dig_sound(sound: String, c: Vector3, pitch := 1.0, gain := 0.0) -> void:
	## Digging, breaking and chiselling: full volume within your own reach,
	## much quieter (and fading faster) when it's another rat at work.
	if listener != null and listener.eye().distance_to(c) > Config.DIG_REACH + 1.2:
		_sound(sound, c, pitch, gain + OTHERS_DIG_GAIN, OTHERS_DIG_FALLOFF)
	else:
		_sound(sound, c, pitch, gain)


static func _material_sound(id: int) -> String:
	if Blocks.is_crystal(id):
		return "stone"
	match id:
		Blocks.STONE, Blocks.BRICK, Blocks.ICE, Blocks.GLOW: return "stone"
		Blocks.SCRAP, Blocks.SPRING, Blocks.ASPRING_XP, Blocks.ASPRING_XN, Blocks.ASPRING_ZP, Blocks.ASPRING_ZN, Blocks.CONV_XP, Blocks.CONV_XN, Blocks.CONV_ZP, Blocks.CONV_ZN: return "scrap"
		Blocks.OBSIDIAN, Blocks.BEDROCK, Blocks.BASE_BLUE, Blocks.BASE_RED, Blocks.GATE_BLUE, Blocks.GATE_RED: return "obsidian"
		Blocks.WOOD, Blocks.LADDER, Blocks.HIGHWAY, Blocks.SHROOM_STEM, Blocks.TRAP_BLUE, Blocks.TRAP_RED: return "wood"
	return "dirt"


static func break_sheet(id: int) -> String:
	## Which block-break effect suits a block. It is drawn hue-shifted to the
	## block's colour, so this picks the light and shade: the material's own
	## sheet, or for soft blocks (cheese, grass, paint, team blocks...) one as
	## bright or dark as the block.
	if id == Blocks.ICE:
		return "break_ice"
	match _material_sound(id):
		"stone": return "break_stone"
		"scrap": return "break_scrap"
		"obsidian": return "break_dark"
		"wood": return "break_wood"
	var v := Blocks.COLOR[id].v
	if v >= 0.8:
		return "break_ice"
	if v >= 0.58:
		return "break_scrap"
	if v < 0.3:
		return "break_dark"
	return "break_dirt"


func _sprite(fx_name: String, at: Vector3, scale_by: float, follow: Node3D = null, seconds := -1.0, tint := Color(0, 0, 0, 0),
		flip := false, in_front := false, colorize := 0.0, shade := Vector2(0.45, 1.3)) -> FxSprite:
	var where := at if follow == null else follow.position + at
	if listener != null and ear().distance_to(where) > 45.0:
		return null
	return FxSprite.play(self, fx_name, at, scale_by, follow, seconds, tint, flip, in_front, colorize, shade)


const SHARDS_SHADE := Vector2(0.65, 1.15)   # break bursts: the block's own colour, a touch lighter and darker for shape


func ours(team: int) -> bool:
	## Is this the listener's own team? (Nobody listening, or a co-op game: yes.)
	return listener == null or m.menagerie.on or listener.team == team


func _bank_sound(team: int, sound: String, gain: float, pitch: float) -> void:
	## Your team's bank sounds like a win. Theirs is two dull notes down, so you
	## know who scored without looking up.
	if ours(team):
		Sfx.play(sound, gain, pitch, 0.0)
	else:
		Sfx.play("rival_bank", -1.0, 1.0, 0.0)


func _sound_after(wait: float, sound: String, gain: float, pitch: float) -> void:
	## Once the bank that caused it has been heard.
	if is_inside_tree():
		create_tween().tween_callback(Sfx.play.bind(sound, gain, pitch, 0.0)).set_delay(wait)


func _shards(id: int, at: Vector3, scale_by: float) -> void:
	## The burst of shards when a block breaks (or a cannonball smacks it): in that block's colour.
	_sprite(break_sheet(id), at, scale_by, null, -1.0, Blocks.COLOR[id], false, false, 1.0, SHARDS_SHADE)


func _moving_left(r: Rat) -> bool:
	## Whether a rat is heading towards the left of the screen (effects drawn
	## facing right get mirrored to match).
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if r == null or cam == null:
		return false
	return Vector3(r.vel.x, 0, r.vel.z).dot(cam.global_basis.x) < 0.0


func _facing_viewer(c: Vector3, by: float) -> Vector3:
	## A point on the side of a block that faces the camera, so an effect on
	## the block is not hidden inside it.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return c
	return c + (cam.global_position - c).normalized() * by


func surface(pos: Vector3, liquid: int) -> Vector3:
	## The top of the pool of `liquid` that `pos` is in (or just above), where a
	## splash belongs. Falls back to `pos` when there is no such pool.
	if m == null or m.world == null:
		return pos
	var c := Vector3i(floori(pos.x), floori(pos.y), floori(pos.z))
	if m.world.get_cell(c) != liquid:
		c.y -= 1
	if m.world.get_cell(c) != liquid:
		return pos
	for i in 4:
		if m.world.get_cell(c + Vector3i.UP) != liquid:
			break
		c.y += 1
	return Vector3(pos.x, c.y + 0.88, pos.z)   # liquid tops sit a little below the cell top


func _spark_spot(c: Vector3) -> Vector3:
	## Where a dig hit's sparks fly from: around our crosshair on the face we
	## hit (scattered, so each hit looks different), or for someone else's
	## digging a random spot on the side of the block facing us.
	var cell := Vector3i(c.floor())
	if ctl != null and not ctl.aim.is_empty() and ctl.aim.has("point") and Vector3i(ctl.aim["cell"]) == cell:
		var n := Vector3(Vector3i(ctl.aim["normal"]))
		var jitter := Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
		jitter -= n * jitter.dot(n)             # stay on the face
		return Vector3(ctl.aim["point"]) + jitter + n * 0.06
	var spot := _facing_viewer(c, 0.56)
	return spot + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))


func _nearest_rat(pos: Vector3) -> Rat:
	var best: Rat = null
	var best_d := 2.5
	for r in m.rats:
		var d := r.position.distance_to(pos)
		if d < best_d:
			best = r
			best_d = d
	return best


func _rumble(kind: String, pos: Vector3, data: Variant = null) -> void:
	## Things that happen to us buzz the controller (if the player wants that:
	## Inputs.rumble checks the Vibration setting and that a pad is in use).
	if listener == null:
		return
	var mine := false
	if kind == "hit_from" and data is Array and (data as Array).size() > 0:
		mine = int(data[0]) == listener.id
	elif kind == "squish" and (data is int or data is float):
		mine = int(data) == listener.id
	if kind == "break" and (data is int or data is float) and int(data) == Blocks.CHEESE:
		kind = "cheese_out"   # (the last hit on a cheese block: a tiny tick)
	var r := rumble_for(kind, listener.position.distance_to(pos), mine)
	if r.z > 0.0:
		Inputs.rumble(r.x, r.y, r.z)


static func rumble_for(kind: String, d: float, mine := false) -> Vector3:
	## (weak, strong, seconds) for an fx `d` blocks from us; zero: no buzz.
	## `mine`: the fx names us (a hit on us, our squish).
	match kind:
		"bonk":
			if d < 1.0:
				return Vector3(0.5, 0.6, 0.25)
		"hit_from":
			if mine:
				return Vector3(0.45, 0.55, 0.2)
		"boom":
			if d < 8.0:
				return Vector3(0.6, 1.0 - d / 10.0, 0.35)
		"impulse":
			if d < 5.0:
				return Vector3(0.5, 0.7, 0.25)
		"land", "pound":
			if d < 0.5:
				return Vector3(0.2, 0.35, 0.12)
		"trap":
			if d < 1.5:
				return Vector3(0.6, 0.5, 0.2)
		"squish":
			if mine:
				return Vector3(0.7, 0.9, 0.4)
		"deposit":
			if d < 1.5:
				return Vector3(0.25, 0.4, 0.18)   # a happy little thump as it banks
		"streak":
			if d < 1.5:
				return Vector3(0.35, 0.5, 0.3)
		"cheese_out":
			if d < Config.DIG_REACH + 1.0:
				return Vector3(0.15, 0.25, 0.1)
	return Vector3.ZERO


const BANK_CHIPS := 6          # cheese chips that arc into the vault when you bank (Potato: 2)
const BANK_ARC_TIME := 0.45


func _bank_chips(from: Vector3, team: int) -> void:
	## Banking: a few cheese chips hop from the rat into the vault.
	var to := MapGenerator.base_center(team) + Vector3(0, 0.6, 0)
	var n := BANK_CHIPS if Graphics.trails() else 2
	for i in n:
		var chip := PicoModels.node(PicoModels.CHEESE, 0.16)
		add_child(chip)
		var a := from + Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3))
		chip.position = a
		var tw := chip.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_method(func(t: float) -> void:
			chip.position = a.lerp(to, t) + Vector3(0, sin(t * PI) * 1.2, 0)
			chip.rotation = Vector3(t * 6.0, t * 4.0, 0), 0.0, 1.0, BANK_ARC_TIME)
		tw.tween_callback(chip.queue_free)


func _cheese_hop(c: Vector3) -> void:
	## The last hit on a cheese block: the cheese pops out and hops into the
	## paws of the rat that's digging it (when that's us).
	if listener == null or listener.eye().distance_to(c) > Config.DIG_REACH + 1.2:
		return
	if ctl != null and (listener.anim_action != "dig" or (not ctl.aim.is_empty() and Vector3i(ctl.aim["cell"]) != Vector3i(c.floor()))):
		return   # (somebody else's, or a blast's)
	var w := PicoModels.node(PicoModels.CHEESE, 0.22)
	add_child(w)
	w.position = c
	var who := listener
	var tw := w.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(who):
			return
		var to := who.position + Vector3(0, 0.6, 0)
		w.position = c.lerp(to, t) + Vector3(0, sin(t * PI) * 0.8, 0)
		w.scale = Vector3.ONE * lerpf(1.0, 0.5, t), 0.0, 1.0, 0.28)
	tw.tween_callback(w.queue_free)


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	var pt := Prof.t()   # (dev stutter hunt)
	_on_fx_body(kind, pos, data)
	Prof.lap("fx.view." + kind if Prof.on else "", pt)


func _on_fx_body(kind: String, pos: Vector3, data: Variant) -> void:
	if RubeView.HOOKS.has(kind):
		rube.on_fx(kind, pos, data)   # (the transport gizmos: their sounds and moving parts)
		return
	if kind == "jam_splat":
		tape.on_jam(pos)
	if MapGizmoView.HOOKS.has(kind):
		mapgiz.on_fx(kind, pos, data)   # (levers, rebuilt anchors, beaker pops, a neutral machine claimed)
	if TapeView.HOOKS.has(kind):
		tape.on_fx(kind, pos, data)   # (Reinforcing Tape going on: tear, slap, dust)
		if kind == "tape_apply":
			crumple.erase(Vector3i(pos.floor()))   # (it holds the cracks together)
		return
	_rumble(kind, pos, data)
	if juice != null:
		juice.on_fx(kind, pos, data)
	var c := pos + Vector3(0.5, 0.5, 0.5)
	var size := 1.0 if data == null or not (data is float or data is int) else float(data)
	match kind:
		"wheel_grab":   # (Capture the Cheese) hoisted overhead: a paper-horn sting
			Sfx.play("toot", -1.0, 0.85, 0.0)
			_burst(pos, UiKit.TEAM[int(data)], 16, 5.0)
		"wheel_drop":
			_sound("bonk", pos, 0.7, 2.0)
			_burst(pos, Color(1.0, 0.85, 0.3), 12, 4.0)
		"wheel_knock":   # (Capture the Cheese) an enemy Impulse Grenade rattles a wheel carrier
			_sound("bonk", pos, 0.5, 4.0)
		"wheel_shove":
			_sound("siege_grind", pos, 0.8, 0.0)
			_burst(pos, Color(0.85, 0.75, 0.55), 8, 3.0)
		"wheel_return":
			_sound("discovery_chime", pos, 0.8, 2.0, 0.3)
			_sprite("poof", pos, 0.6)
			_burst(pos, UiKit.TEAM[int(data)], 14, 4.0)
		"wheel_capture":
			Sfx.play("team_victory_fanfare", -2.0, 1.0, 0.0)
			_sprite("firework", pos + Vector3(0, 2.4, 0), 0.7)
			_burst(pos + Vector3(0, 1.0, 0), UiKit.TEAM[int(data)], 30, 8.0)
			_burst(pos + Vector3(0, 1.4, 0), Color(1.0, 0.85, 0.3), 20, 6.0)
			_scraps(ScrapPool.CONFETTI, pos + Vector3(0, 1.6, 0), UiKit.TEAM[int(data)], 36)
		"wheel_pulse":
			if capture != null:
				capture.pulse(pos, int(data))
		"stalemate":
			Sfx.play("alarm", -4.0, 0.8, 0.0)
		"hit":
			var id := int(data["id"])
			# each hit rings a little higher as the block gives way (cheese most of all)
			var lift := (0.45 if id == Blocks.CHEESE else 0.15) * clampf(float(data["ratio"]), 0.0, 1.0)
			_dig_sound("mine_" + _material_sound(id), c, 1.0 + lift)
			# sparks and chips fly from around the crosshair, in the block's colour
			var spot := _spark_spot(c)
			_burst(spot, paper_color(id), 5, 2.5)
			_sprite("hit", spot, 0.3, null, -1.0, Blocks.COLOR[id], false, false, 0.85)
			crumple.set_ratio(Vector3i(pos.round()), float(data["ratio"]))
		"break":
			var bid := int(data)
			_dig_sound("break_" + _material_sound(bid), c)
			_burst(c, paper_color(bid), 9, 4.0)
			_burst(c, Color(0.96, 0.93, 0.86), 4, 2.0)     # a puff of paper scraps
			# the shards take the block's own colour: the material's sheet, hue-shifted to the block
			_shards(bid, c - Vector3(0, 0.45, 0), 0.7)
			crumple.erase(Vector3i(pos.round()))
			if bid == Blocks.CHEESE:   # the last hit: a pop, and the cheese hops into your paws
				_dig_sound("pop", c, 1.25, 2.0)
				_cheese_hop(c)
		"clang":
			_sound("mine_obsidian", c, 1.4)
		"place":
			if drops.on_place(pos, int(data)) == "":
				_sound("block_place", c)   # (no block there: a cheese put down)
		"bell_ding":
			_sound("desk_bell", pos, 1.0, 0.0)
			bells.ring(int(data), false)
		"bell_alarm":
			_sound("desk_bell", pos, 0.8, 8.0, 0.2)   # (loud: heard across the map)
			_sound("alarm", pos, 1.0, 2.0, 0.2)
			bells.ring(int(data), true)
		"vault_save":
			_sound("boing", pos, 1.0, 4.0)
		"evicted":
			_sound("boing", pos, 0.7, 2.0)   # (thrown out of the base: it lies dazed, then poofs home)
			_burst(pos + Vector3(0, 0.6, 0), Color(0.97, 0.94, 0.85), Graphics.fx_amount(8), 2.5, 0.5)
		"blizzard_warn":
			_sound("printer_scan", pos, 0.6, 6.0, 0.0)   # (the shredder's whirr, heard everywhere)
			office.on_fx(kind, pos)
		"blizzard":
			_sound("printer_out", pos, 0.7, 2.0, 0.0)
		"paperclip":
			_sound("shell_tink", pos, 1.6, 0.0)
			_burst(pos, Color(0.82, 0.84, 0.88), Graphics.fx_amount(8), 3.0, 0.6)   # (a silver glint; the scrap chit ticks +1)
		"sniff_warn":
			_sound("squeak", pos, 0.4, 6.0, 0.2)   # (sniff... sniff!)
		"sniff_inhale":
			_sound("siege_grind", pos, 1.6, 4.0, 0.3)
		"sneeze":
			_sound("toot", pos, 0.5, 10.0, 0.2)   # ACHOO
			_sound("boing", pos, 0.7, 6.0, 0.3)
			_burst(pos + Vector3(0, 2.0, 0), Color(0.95, 0.93, 0.86), Graphics.fx_amount(40), 9.0)
			office.on_fx(kind, pos)
		"bonk":
			_sound("bonk", pos, 1.0, 3.0)
			var dazed := _nearest_rat(pos)
			if dazed != null:   # stars and birds circling the bonked rat's head
				_sprite("dizzy", Vector3.ZERO, 0.85, dazed, 1.4, Color(0, 0, 0, 0), false, true)
		"trap":
			_sprite("break_wood", pos, 0.6)
			var caught := _nearest_rat(pos)
			if caught != null and caught.position.distance_to(pos) < 2.0:   # spinning paper stars
				_sprite("dizzy", Vector3.ZERO, 0.85, caught, 1.4, Color(0, 0, 0, 0), false, true)
		"paperweight_drop":
			_sound("tick", pos, 0.7, 2.0)   # the catch lets go
		"paperweight_land":
			_sound("siege_impact", pos, 1.3, -2.0, 0.4)
			_burst(pos - Vector3(0, 0.4, 0), Color(0.75, 0.68, 0.55), 12, 3.5)
		"paperweight_hit":
			_burst(pos, Color(0.6, 0.62, 0.7), 8, 3.0)
			if data is String and data != "rat":
				_sound("mm_bonked", pos, 1.1, 0.0)
		"paperweight_wind":
			# a soft, crisp click, then the whir of it winding back up to the ceiling
			_sound("tick", pos, 1.4, -2.0)
			_sound("windup", pos, 0.55, -10.0, 0.5)
		"jam_splat":
			# a Grape Jam Jar: the lid's cork pop, then a wet SPLAT and purple scraps
			_sound("pop", pos, 0.7, -2.0)
			_sound("splat", pos, 0.75, 2.0)
			_burst(pos, Color(0.55, 0.2, 0.75), 14, 3.0)
			_burst(pos, Color(0.8, 0.62, 0.95), 5, 1.6)
		"jam_wipe":
			_sound("squeak", pos, 1.3, -8.0)   # (wiped clean with one bonk)
			_burst(pos, Color(0.55, 0.2, 0.75), 5, 1.6)
		"gizmo_pop":   # (Free Gizmos: a rat's 16th gizmo pops its oldest) a soft paper pop and a puff, no flash
			_sound("pop", pos, 0.9, -8.0)
			_burst(pos, Color(0.93, 0.89, 0.78), 6, 1.4)
		"jam_peel":
			_sound("pop", pos, 1.3, -14.0)     # (the jelly peels off by itself)
		"jam_alert":
			if listener == null or listener.team == int(data):
				Sfx.play("splat", -9.0, 1.25)    # (only the team whose gizmo it is hears it: a soft splat)
		"refund":
			if listener != null and listener.id == int(data):
				Sfx.play("kaching", -4.0, 1.0)   # (your gizmo was broken by the other side: its price is back in your pocket)
		"whiteout":
			_sound("splash", pos, 1.5, -6.0)
			_sound("pop", pos, 0.8, -6.0)
			_burst(pos, Color(0.98, 0.98, 0.96), 16, 3.2)
			_burst(pos, Color(0.85, 0.9, 0.96), 6, 1.6)
			crumple.clear_around(Vector3i(pos.floor()))
			if data is int and int(data) > 0:
				_sound("discovery_chime", pos, 1.5, -8.0)   # (it mended something)
		"magnet":
			_sound("mm_pump", pos, 1.6, -6.0)
			_sound("tick", pos, 0.8, -4.0)
			_burst(pos + Vector3(0, 0.6, 0), Color(0.85, 0.25, 0.2), 6, 2.2)
			_burst(pos + Vector3(0, 0.6, 0), Color(0.8, 0.82, 0.88), 6, 2.2)
		"quench":
			_sound("sizzle", c, 1.2, -2.0)
			_sprite("poof", c - Vector3(0, 0.3, 0), 0.5)
		"jetpack":
			_sound("jetratpack_flame", pos, 1.0, 0.0)
			var flier := _nearest_rat(pos)
			var jet := _sprite("jetpack", Vector3(0, 0.55, 0), 0.42, flier, Config.JETPACK_TIME) if flier != null else null
			if jet != null:
				jet.offset.x -= 0.22 / jet.pixel_size   # on the rat's back (rat sprites face right)
			elif flier == null:
				_burst(pos + Vector3(0, 0.2, 0), Color(1.0, 0.6, 0.15), 14, 3.0)
		"dash":
			_sound("jetratpack_flame", pos, 2.2, -20.0)
			_sprite("dash", pos, 0.42, null, -1.0, Color(0, 0, 0, 0), _moving_left(_nearest_rat(pos)))
		"jump":
			_sprite("dust", pos, 0.3)
		"mantle":
			_sound("mine_dirt", pos + Vector3(0, 1.0, 0), 1.4, -12.0)   # (a light scrabble of claws on the lip)
			_sprite("dust", pos + Vector3(0, 1.0, 0), 0.35)
		"land":
			_sound("mine_dirt", pos, 0.6, -6.0)
			_sprite("dust", pos, 0.7)
		"bubble":
			_sound("pop", c, 0.7, -6.0)
		"pop":
			_sound("pop", c, 1.0, 0.0)
			_sprite("poof", c - Vector3(0, 0.4, 0), 0.45, null, -1.0, Blocks.COLOR[Blocks.BUBBLE])
		"decoy":
			_sound("toot", c, 1.0, 2.0)
			_sprite("poof", c - Vector3(0, 0.5, 0), 0.8, null, -1.0, Color(0.55, 0.75, 0.2))   # a green stink cloud
		"squeak":
			_sound("squeak", pos, 1.0, 4.0)   # (a rubber-ducky squeak; GizmoJuice spreads a calm ring)
		"sticky_snag":
			_sound("splat", pos, 0.8, 1.5)   # a wet glue splat as a Sticky Trap grabs a paw
			_sprite("poof", pos + Vector3(0, 0.1, 0), 0.4, null, -1.0, Color(0.75, 0.62, 0.95))
		"route_alert":
			if listener == null or listener.team == int(data):
				Sfx.play("squeak", -6.0, 0.8)   # (only the team whose belt it is hears it)
		"ping":
			# a Squeak Ping: a bright two-note squeak, heard by the pinger's team only
			var pd: Dictionary = data if data is Dictionary else {}
			if listener == null or int(pd.get("team", -1)) == listener.team:
				Sfx.play("squeak", -4.0, 1.5)
				Sfx.play("pop", -10.0, 1.8)
		"ping_hoarse":
			if listener != null and int(data) == listener.team:
				_sound("squeak", pos, 0.6, -6.0)   # a croak: too hoarse to squeak
		"ping_salute":
			# Squeak! from the wheel: a class-pitched squeak and music notes, for everyone near
			var pitch := {"scout": 1.35, "digger": 0.85, "builder": 1.0, "saboteur": 1.15}.get(String(data), 1.0) as float
			_sound("squeak", pos, pitch, 4.0)
			_sprite("collect", pos + Vector3(0, 0.6, 0), 0.4)
			_sprite("collect", pos + Vector3(0.4, 1.2, 0), 0.3)
		"poof":
			_sprite("poof", pos - Vector3(0, 0.2, 0), 0.5)
		"shield":
			_sound("mine_obsidian", pos, 1.6, -2.0)
			var knight := _nearest_rat(pos)
			if knight != null:
				_sprite("shield_up", Vector3.ZERO, 0.85, knight, Config.SHIELD_TIME, Color(0, 0, 0, 0), false, true)
		"shield_block":
			_sound("mine_obsidian", pos, 1.25, 3.0)
			_sprite("shield_block", pos, 0.85, null, -1.0, Color(0, 0, 0, 0), false, true)
		"pound":
			_sound("siege_impact", pos, 0.9, -16.0)
			_sprite("pound", pos, 0.32)
			_scraps(ScrapPool.DUST, pos, Color(0.86, 0.8, 0.68), 12, 1.6)   # (a ring of dust out from the slam)
		"splash":
			_sound("splash", pos, 1.0 if size >= 1.0 else 1.4, 0.0 if size >= 1.0 else -6.0)
			_sprite("splash", surface(pos, Blocks.WATER), 0.85 * size)
		"splash_out":
			_sound("splash", pos, 1.35, -5.0)
			_sprite("splash", surface(pos, Blocks.WATER), 0.55 * size)
		"lava":
			_sound("sizzle", pos, 1.0, 0.0)
			_sound("tnt_pop", pos, 1.6, -6.0)
			_sprite("splash_lava", surface(pos, Blocks.LAVA), 0.85)
		"sizzle":
			_sound("sizzle", pos, 1.3, -6.0)
			_sprite("splash_lava", surface(pos, Blocks.LAVA), 0.85 * size)
		"spring":
			_sprite("dust", pos, 0.35)   # (GizmoJuice: the pad's squash and the boing)
		"pickup":
			_sound("cheese_munch", pos)
			_sprite("collect", pos, 0.55)
		"express":
			tallies.on_fx(kind, pos)
			# a new gizmo in the chain: a chime that climbs a whole tone each time
			var n := int(data) if data is int else 1
			_sound("discovery_chime", pos, pow(2.0, float(mini(n - 1, 9)) * 2.0 / 12.0), -8.0, 0.4)   # (under GizmoJuice's marimba)
			_burst(pos, Color(1.0, 0.85, 0.3), 6, 2.5, 0.8)
		"express_bank":
			tallies.on_fx(kind, pos)
			var info: Dictionary = data if data is Dictionary else {}
			var tier := int(info.get("tier", 0))
			var team := clampi(int(info.get("team", 0)), 0, 1)
			_bank_sound(team, "cheese_deposit_fanfare", -2.0, 1.1)
			_sprite("collect", pos, 0.6)
			_burst(pos + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.3), 14, 5.0)
			if tier >= CheeseExpress.Tier.TRICK:
				# vault confetti: paper bits of every colour thrown up over the base
				var spot := CheeseExpress.base_spot(team) + Vector3(0, 2.0, 0)
				for col: Color in CONFETTI:
					_burst(spot, col, 12, 8.0)
				_sprite("firework", spot + Vector3(0, 1.0, 0), 0.8)
			if tier == CheeseExpress.Tier.RUBE and ours(team):
				Sfx.play("win_fanfare", -5.0, 1.35, 0.0)   # (a mini fanfare: short and high)
			elif tier == CheeseExpress.Tier.HIJACK:
				Sfx.play("alarm", -8.0, 1.3, 0.0)
		"moon_inbound":   # (Celestial Moon Cheese) the golden rings, a whistle and a chime
			_sound("siege_grind", pos, 2.4, 4.0, 0.2)
			Sfx.play("discovery_chime", -4.0, 1.3, 0.0)
			for e: Array in (data as Array if data is Array else []):
				var fall := float(e[2]) / Config.MOON_FALL_SPEED   # (the ring and its icon stay until it lands)
				_moon_ring(e[0], bool(e[1]), Config.MOON_WARN + fall, true)
				if float(e[2]) < Config.MOON_SKY - 0.5:
					_moon_ring(e[0] + Vector3(0, float(e[2]) + 0.6, 0), bool(e[1]), Config.MOON_WARN)   # (a roofed arena: the skylight it comes through)
		"moon_fall":
			_sound("siege_grind", pos, 2.8, 0.0, 0.25)
			_burst(pos, Color(1.0, 0.95, 0.75), 18 if bool(data) else 10, 4.0, 0.6)
		"moon_fade":   # nobody's gizmo came for it: it crumbles to amber crumbs
			_sound("sizzle", pos, 1.1, -10.0)
			_burst(pos + Vector3(0, 0.3, 0), Color(1.0, 0.76, 0.2), 16 if bool(data) else 10, 2.2, 0.8)
			_burst(pos + Vector3(0, 0.5, 0), Color(0.95, 0.95, 0.95), 6, 1.6, 0.9)
		"moon_hot":   # walked into: too hot to hold
			_sound("sizzle", pos, 1.6, -8.0)
			_burst(pos + Vector3(0, 0.4, 0), Color(0.95, 0.95, 0.95), 8, 2.5, 0.7)
		"moon_bank":   # a cosmic fanfare, vault confetti and the points
			tallies.on_fx(kind, pos)
			var info: Dictionary = data if data is Dictionary else {}
			var team := clampi(int(info.get("team", 0)), 0, 1)
			var big := bool(info.get("big", false))
			_bank_sound(team, "win_fanfare", -4.0, 1.25 if big else 1.4)
			Sfx.play("discovery_chime", -2.0, 0.8, 0.0)
			var spot := CheeseExpress.base_spot(team) + Vector3(0, 2.0, 0)
			for col: Color in CONFETTI:
				_burst(spot, col, 14 if big else 9, 8.0)
			_burst(spot, Color(1.0, 0.95, 0.75), 24, 6.0, 0.6)
			_sprite("firework", spot + Vector3(0, 1.0, 0), 1.0 if big else 0.8)
			if bool(info.get("hijack", false)):
				Sfx.play("alarm", -8.0, 1.3, 0.0)
		"scout_catch":
			# a Scout's midair snatch: a whoosh and a wind streak (no flash)
			_sound("pop", pos, 1.5, 0.0)
			_sprite("dash", pos, 0.4)
			_burst(pos, Color(0.85, 0.95, 1.0), 10, 3.5, 0.5)
		"relay_toss":
			_sound("pop", pos, 0.8, -6.0)   # (a soft flick as it leaves the paw)
		"relay_catch":
			# a crisp pop, a burst of cheese crumbs and the word, in the catcher's team colour
			_sound("pop", pos, 1.7, 3.0, 0.4)
			_burst(pos, Color(1.0, 0.85, 0.3), 12, 3.0)
		"pickup_stash":
			_sound("block_place", pos, 1.3)
			_sprite("collect", pos, 0.45)
		"pickup_scrap":
			_sound("discovery_chime", pos, 1.4, -4.0)
			_sprite("collect", pos, 0.45)
		"cheese_rain":
			_sound("discovery_chime", pos, 1.6, 2.0, 0.3)
		"fungus":
			_sound("pop", pos, 0.55, 2.0, 0.4)
			_burst(pos + Vector3(0, 0.5, 0), Color(0.85, 0.3, 0.3), 16, 3.0)
			_burst(pos + Vector3(0, 0.5, 0), Color(0.95, 0.9, 0.8), 10, 2.5)
		"roulette":   # (Class Roulette) one chime for everyone, however many rats spun
			Sfx.play("discovery_chime", -3.0, 1.2, 0.0)
		"rush":       # (Cheese Rush starts) a bright fanfare for everyone
			Sfx.play("win_fanfare", -6.0, 1.25, 0.0)
		"rush_end":
			Sfx.play("discovery_chime", -8.0, 0.8, 0.0)
		"freeze_warn":
			Sfx.play("sizzle", -6.0, 1.8, 0.0)
		"freeze":
			Sfx.play("sizzle", -2.0, 2.6, 0.0)
			Sfx.play("pop", -4.0, 0.5, 0.0)
		"shroom":
			_sound("pop", pos, 1.6, -2.0)   # (no popup text or ping for anyone's boost: the HUD badge shows your own)
		"setup_tick":
			Sfx.play("tick", -2.0, 1.0, 0.0)
		"setup_end":
			Sfx.play("buzzer", 0.0, 1.0, 0.0)
			if setup_wall != null:
				var eye := get_viewport().get_camera_3d()
				setup_wall.drop(eye.global_position if eye != null else (listener.position if listener != null else Vector3.ZERO))
		"scout_alarm":
			if listener != null and int(data) == listener.team:
				Sfx.play("scout_alarm", 0.0, 1.0, 0.0)   # (only the team whose side it is)
		"yank":
			_sound("jetratpack_flame", pos, 2.6, -14.0)
			_sound("pop", pos, 1.2, -6.0)
		"grab":
			_sound("squeak", pos, 1.4, -2.0)
			_sound("block_place", pos, 0.8, -4.0)
		"throw":   # (Grapple Gloves) a squeak and a whoosh as it leaves the paws
			_sound("squeak", pos, 1.8, 0.0)
			_sprite("dash", pos, 0.35)
		"break_free":
			_sound("pop", pos, 1.3, -2.0)
		"cat_warn":
			_sound("squeak", pos, 0.55, 6.0, 0.25)   # (a big cat's mrrow, until it has its own sound)
		"cat_slam":
			_sound("siege_impact", pos, 0.5, 6.0, 0.3)
			_burst(pos + Vector3(0, 0.3, 0), Color(0.75, 0.68, 0.55), 26, 7.0)
		"squish":
			_sound("pop", pos, 0.5, 4.0)
			_sound("squeak", pos, 1.6, 0.0)
			var who := m.rat_by_id(int(data)) if data is int else null
			if who != null and who.sprite is RatSprite:
				(who.sprite as RatSprite).flatten(Config.CAT_SQUISH)
		"meteor_warn":
			_sound("siege_grind", pos, 2.2, 4.0, 0.25)   # a rising whistle, heard from far off
		"meteor":
			_sound("tnt_pop", pos, 0.7, 9.0, 0.3)
			_sound("siege_impact", pos, 0.6, 8.0, 0.3)
			_sprite("explosion", pos + Vector3(0, 1.0, 0), 1.6)
			comic_burst(pos + Vector3(0, 1.2, 0), 3.2)
			_burst(pos, Color(0.95, 0.45, 0.12), 30, 10.0)
			_burst(pos, Color(0.3, 0.24, 0.2), 24, 7.0)
		"deposit_scrap":
			_sound("discovery_chime", pos, 0.9, 0.0)
			_burst(pos + Vector3(0, 1.0, 0), Color(0.93, 0.5, 0.16), 14, 6.0)
		"scrap":
			_sound("discovery_chime", c, 1.2, -4.0)
			_burst(c, Color(0.93, 0.5, 0.16), 5, 2.0, 0.5)
		"deposit":
			_bank_sound(int(data), "cheese_deposit_fanfare", -2.0, 1.0)
			_sprite("firework", pos + Vector3(0, 2.4, 0), 0.6)
			_burst(pos + Vector3(0, 1.0, 0), UiKit.TEAM[int(data)], 20, 7.0)
			_bank_chips(pos, int(data))
		"vault_loss":   # (a raid lifted one of `data`'s cheeses) a slide down for them, a sneaky one up for the thieves
			Sfx.play("vault_loss", 0.0 if ours(int(data)) else -8.0, 1.0 if ours(int(data)) else 1.5, 0.0)
		"lead":
			_sound_after(0.7, "lead_change", -3.0, 1.15 if ours(int(data)) else 0.7)
		"last_trip":
			_sound_after(0.7, "last_trip", -2.0, 1.0 if ours(int(data)) else 0.8)
		"winner_up":
			Sfx.play("winner_up", 0.0, 1.1 if ours(int(data)) else 0.9, 0.0)
		"streak":
			Sfx.play("win_fanfare", -6.0, 1.3, 0.0)
			_sprite("firework", pos + Vector3(0, 2.8, 0), 0.8)
			_burst(pos + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.3), 24, 7.0)
		"fuse":
			_sound("siege_grind", c, 1.6)
			_float_text(c + Vector3(0, 0.8, 0), "!!", Color(1, 0.3, 0.2), maxf(float(data), 0.4))
		"boom":
			_sound("tnt_pop", pos, 1.0, 6.0)
			_sound("siege_impact", pos, 1.0, 3.0)
			_burst(pos, Color(0.3, 0.28, 0.28), 16, 6.0)
			_sprite("explosion", pos - Vector3(0, 0.5, 0), clampf(size / 3.0, 0.5, 1.4))
			comic_burst(pos + Vector3(0, 0.4, 0), clampf(size, 1.5, 4.0))
			_scraps(ScrapPool.SCRAP, pos, GizmoModels.KRAFT, 14, clampf(size / 3.0, 0.7, 1.5))
			_scraps(ScrapPool.DUST, pos - Vector3(0, 0.3, 0), Color(0.86, 0.8, 0.68), 10, 1.4)
		"chip":
			_dig_sound("mine_" + _material_sound(int(data)), pos, 1.7, -8.0)
			_burst(pos + Vector3.ONE * 0.07, paper_color(int(data)), 3, 1.5, 0.45)
		"tnt_toss":
			_sound("block_place", pos, 1.5)
		"impulse_stick":
			_sound("mine_wood", pos, 2.2, -4.0)
		"impulse":
			_sound("impulse", pos, 1.0, 3.0)
			# the flash bulges out of whatever the grenade stuck to (up off a
			# floor, out of a wall); in mid-air it's centred on the grenade
			var out := open_side(pos)
			_sprite("impulse", pos + out * IMPULSE_LIFT, IMPULSE_FLASH)
			_shockwave(pos, Config.IMPULSE_RADIUS, Color(0.5, 0.8, 1.0))
			_burst(pos + out * 0.2, Color(0.55, 0.85, 1.0), 12, 8.0)      # the push, flying outward
		"crumb":
			crumbs.add(pos)
		"tele_place":
			_sound("block_place", c, 0.8)
			_sprite("poof", c - Vector3(0, 0.3, 0), 0.35)
		"tele_go":   # into the entrance printer: the card folds up, the glass is scanned
			var info: Array = data if data is Array else [data, -1, Vector3i(pos.floor())]
			var r := m.rat_by_id(int(info[1])) if info.size() > 1 else null
			var sprite: RatSprite = r.sprite as RatSprite if r != null else null
			teleporters.fold(info[2] if info.size() > 2 else Vector3i(pos.floor()), sprite)
			_sound("printer_scan", pos, 1.0, -2.0)
		"tele_arrive":   # out of the exit printer: a folded sheet slides out, the rat unfolds with a pop
			var info: Array = data if data is Array else [data, -1, Vector3i(pos.floor())]
			var cell: Vector3i = info[2] if info.size() > 2 else Vector3i(pos.floor())
			teleporters.print_out(cell)
			var r := m.rat_by_id(int(info[1])) if info.size() > 1 else null
			var sprite: RatSprite = r.sprite as RatSprite if r != null else null
			if sprite != null:
				sprite.unfold()
			_sound("printer_out", pos, 1.0, -2.0)
			if Graphics.fx() >= 1.0:   # (a few paper scraps; not on Potato)
				_burst(Vector3(cell) + Vector3(0.5, 0.3, 0.5) + PrinterModel.front(PrinterModel.facing(cell)) * 0.3,
					PrinterModel.PAPER, 4, 2.0, 0.8)
		"tele_no":
			if data is Array and String(data[0]) == "jam":   # cheese in the printer: PAPER JAM (red LED, buzzer, a rubbery bounce)
				teleporters.jam(Vector3i(pos.floor()))
				_sound("printer_jam", pos, 1.0, -3.0)
				var r := m.rat_by_id(int(data[1]))
				var sprite: RatSprite = r.sprite as RatSprite if r != null else null
				if sprite != null:
					sprite.bounce()
			else:
				_sound("mine_obsidian", pos, 0.8, -4.0)
		"windup":
			_sound("windup", pos, 1.0, -4.0)
			_sprite("dust", pos, 0.45)
		"bullseye":   # (lobby playground) a cheerful ding and a burst of confetti
			Sfx.play("discovery_chime", -2.0, 1.5, 0.0)
			_sound("pop", pos, 1.4, 0.0)
			for col: Color in CONFETTI:
				_burst(pos, col, 6, 5.0)
		"cheat":
			# heard by everyone in the playground: on is a fanfare, off a sad little drop
			if int(data) == 1:
				Sfx.play("team_victory_fanfare", -8.0, 1.25, 0.0)
			else:
				Sfx.play("discovery_chime", -6.0, 0.6, 0.0)
		"windup_warn":
			_sound("windup", pos, 1.6, -2.0)
			_float_text(pos + Vector3(0, 1.9, 0), "!!", Color(1, 0.3, 0.2), maxf(float(data), 0.4))
		"tick":
			_sound("mine_wood", pos, 1.9, -6.0)
		"cannon":
			_sound("siege_cannon", pos, 1.0, 4.0)
			_sprite("poof", pos - Vector3(0, 0.3, 0), 0.6)
			_smoke(pos, 1.0)
		"glide":
			_sound("block_place", pos, 1.9, -10.0)   # (a crisp paper flap)
			_sound("jetratpack_flame", pos, 3.0, -22.0)
		"barrel_in":
			_sound("pop", pos, 0.6, -4.0)
			_sprite("poof", pos + Vector3(0, 0.6, 0), 0.4)
		"rat_launch":
			_sound("siege_cannon", pos, 1.25, 4.0)
			_sound("pop", pos, 0.5, 0.0)
			_sprite("poof", pos - Vector3(0, 0.3, 0), 0.7)
			_smoke(pos, 1.2)
		"impact":
			_sound("siege_impact", pos, 1.1, 3.0)
			_burst(pos, Blocks.COLOR[int(data)], 12, 6.0)
			_shards(int(data), pos - Vector3(0, 0.4, 0), 0.9)
			_sprite("hit", _facing_viewer(pos, 0.3), 0.45, null, -1.0, Blocks.COLOR[int(data)], false, false, 0.6)
		"thud":
			_sound("siege_impact", pos, 0.7, 0.0)
			_sprite("dust", pos - Vector3(0, 0.3, 0), 0.6)
		"crane", "dozer":
			_sound("siege_grind", pos, 0.9 if kind == "dozer" else 1.2, -2.0)
		"dozer_turn":
			_sound("siege_grind", pos, 0.75, -6.0)
		"ability":
			_ability_fx(String(data) if data is String else "", pos)
		"buy":
			_sound("discovery_chime", pos, 1.0, -3.0)
		"alarm":
			Sfx.play("alarm", -12.0, 1.0, 0.0)   # a soft chime, heard by everyone
		"respawn":
			_sound("block_place", pos, 0.7)
			_sprite("poof", pos, 0.7)


## Each class ability has a sound of its own, so teammates and the other team
## can hear what just happened: one shared chime made a Super Dig, a Sniff and a
## Beacon sound alike. Existing sounds only; anything unlisted (a class change,
## climbing into a machine) keeps the chime. [sound, pitch, gain dB]
const ABILITY_CUES := {
	"superdig": ["mine_stone", 0.8, 0.0],
	"sniff": ["squeak", 1.6, -4.0],
	"beacon": ["card_thock", 1.2, -2.0],
	"patch": ["block_place", 0.9, 0.0],
	"detonate": ["tick", 1.3, -2.0],
	"free_tnt": ["sizzle", 1.2, -6.0],
}
const ABILITY_CUE_DEFAULT := ["discovery_chime", 1.0, -3.0]


static func ability_cue(id: String) -> Array:
	return ABILITY_CUES.get(id, ABILITY_CUE_DEFAULT)


func _ability_fx(id: String, pos: Vector3) -> void:
	var cue := ability_cue(id)
	_sound(String(cue[0]), pos, float(cue[1]), float(cue[2]))
	if id == "superdig" or id == "patch":
		_sprite("dust", pos - Vector3(0, 0.3, 0), 0.8)


const IMPULSE_FLASH := 0.48   # size of the impulse grenade's pixel flash (1 = as drawn)
const IMPULSE_LIFT := 0.5     # blocks the flash sits out from the surface it burst on


func open_side(pos: Vector3) -> Vector3:
	## Which way is open air from a point on a surface: away from every solid
	## block touching it (a floor gives up). Zero in mid-air.
	var n := Vector3.ZERO
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if m.world.solid_point(pos + d * 0.45):
			n -= d
	return n.normalized() if n.length() > 0.01 else Vector3.ZERO


func _shockwave(pos: Vector3, radius: float, color: Color) -> void:
	## A see-through bubble that swells out to `radius` and fades: the push.
	var bubble := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	bubble.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.rim_enabled = false
	mat.albedo_color = Color(color.r, color.g, color.b, 0.4)
	bubble.material_override = mat
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.position = pos
	bubble.scale = Vector3.ONE * 0.2
	add_child(bubble)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(bubble, "scale", Vector3.ONE * radius, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(bubble.queue_free)


const SMOKE_POOL := 6      # TNT smoke emitters, reused oldest first (a chain reaction never allocates)
const COMIC_POOL := 8      # comic starbursts, likewise
var _smoke_pool: Array[CPUParticles3D] = []
var _smoke_next := 0
var _smoke_ramp: Gradient
var _comic_pool: Array[Sprite3D] = []
var _comic_tweens: Array = []
var _comic_next := 0


func _smoke(pos: Vector3, size: float) -> void:
	## A few slow grey puffs that drift up and fade, from a small ring of
	## emitters made once and reused (oldest first).
	if not VisualSwitches.on("fx"):
		return
	if listener != null and ear().distance_to(pos) > 45.0:
		return
	var side := snappedf(0.4 * clampf(size * 0.5, 0.6, 1.6), 0.05)
	if not _smoke_meshes.has(side):   # (one mesh per size, shared by every puff of smoke)
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * side
		mesh.material = _particle_mat
		_smoke_meshes[side] = mesh
	var p := _smoke_emitter()
	p.mesh = _smoke_meshes[side]
	p.amount = Graphics.fx_amount(12)
	p.position = pos
	p.visible = true
	p.restart()
	p.emitting = true


func _smoke_emitter() -> CPUParticles3D:
	## The next emitter of the ring (made on first use: SMOKE_POOL at most).
	if _smoke_pool.size() < SMOKE_POOL:
		if _smoke_ramp == null:
			_smoke_ramp = Gradient.new()
			_smoke_ramp.set_color(0, Color(0.35, 0.33, 0.32, 1.0))
			_smoke_ramp.set_color(1, Color(0.6, 0.6, 0.6, 0.0))
		var p := CPUParticles3D.new()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.9
		p.lifetime = 1.4
		p.direction = Vector3.UP
		p.spread = 70.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 2.2
		p.gravity = Vector3(0, 1.2, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		p.color_ramp = _smoke_ramp
		SteppedTime.particles(p)
		p.finished.connect(p.hide)   # (an idle emitter draws nothing)
		add_child(p)
		_smoke_pool.append(p)
		return p
	var q := _smoke_pool[_smoke_next]
	_smoke_next = (_smoke_next + 1) % _smoke_pool.size()
	return q


func comic_burst(pos: Vector3, size: float) -> void:
	## A cut-out comic-book starburst that pops up and folds away, from a
	## small ring of sprites made once and reused (oldest first).
	if listener != null and ear().distance_to(pos) > 60.0:
		return
	var i := _comic_next
	if _comic_pool.size() < COMIC_POOL:
		var nb := Sprite3D.new()
		nb.texture = preload("res://assets/props/burst.png")
		nb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nb.shaded = false
		nb.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		nb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nb)
		_comic_pool.append(nb)
		_comic_tweens.append(null)
		i = _comic_pool.size() - 1
	else:
		_comic_next = (_comic_next + 1) % _comic_pool.size()
	var b := _comic_pool[i]
	var old: Variant = _comic_tweens[i]
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	b.pixel_size = size / 256.0
	b.position = pos
	b.rotation.z = randf() * TAU
	b.scale = Vector3.ONE * 0.3
	b.visible = true
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 1.1, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(0.12)
	tw.tween_property(b, "scale", Vector3(1.0, 0.02, 1.0), 0.12).set_ease(Tween.EASE_IN)   # folds flat, like card
	tw.tween_callback(b.hide)
	_comic_tweens[i] = tw


static func paper_color(id: int) -> Color:
	## What a block's chips look like in the papercraft world: ground is kraft cardboard.
	if id == Blocks.DIRT or id == Blocks.GRASS:
		return Color(0.80, 0.60, 0.40)
	return Blocks.COLOR[id]


func _burst(pos: Vector3, color: Color, amount: int, speed: float, size := 1.0) -> void:
	## Torn scraps of card and paper: they spin, catch the air and flutter
	## down; with a bigger burst, a few curled scraps and torn fibres too.
	if listener != null and ear().distance_to(pos) > 45.0:
		return
	if amount >= 6 and Graphics.fx() >= 1.0:   # (the curled scraps and fibres: not on Potato)
		_burst_one(pos, color.lightened(0.15), maxi(2, amount / 3), speed * 0.7, size * 0.9, 4 + randi() % 2)
	_burst_one(pos, color, Graphics.fx_amount(amount), speed, size, randi() % 4)


func _scraps(kind: int, pos: Vector3, color: Color, amount: int, power := 1.0) -> void:
	## Bits from the one-draw pool (ScrapPool): near enough to see, a quarter
	## as many on Potato, none with the "fx" switch off.
	if not VisualSwitches.on("fx") or (listener != null and ear().distance_to(pos) > 45.0):
		return
	scraps.burst(kind, pos, color, Graphics.fx_amount(amount), power)


const BURST_POOL := 20       # paper-break emitters, reused round a ring (no node made per burst)
const BURST_MERGE := 2.0     # bursts of one kind landing in the same 2-block cell in one frame go off as one
const BURST_MAX := 48        # the most scraps one merged burst throws
var _burst_pool: Array[CPUParticles3D] = []
var _burst_next := 0
var _burst_pending: Dictionary = {}   # merge key -> [pos sum, count, color, amount, speed, size, kind]
var _burst_flush_queued := false


func _burst_one(pos: Vector3, color: Color, amount: int, speed: float, size: float, kind: int) -> void:
	## Queue a burst; every burst of a frame goes off at the end of it, those
	## of one kind and colour in the same small cell (a TNT blast breaking a
	## dozen blocks) merged into one emitter, from the ring of BURST_POOL.
	if not VisualSwitches.on("fx"):
		return
	var cell := Vector3i((pos / BURST_MERGE).floor())
	var key := "%d|%.2f|%s|%s" % [kind, size, color.to_html(false), cell]
	if _burst_pending.has(key):
		var e: Array = _burst_pending[key]
		e[0] = (e[0] as Vector3) + pos
		e[1] = int(e[1]) + 1
		e[3] = mini(BURST_MAX, int(e[3]) + maxi(1, amount / 2))
		e[4] = maxf(float(e[4]), speed)
	else:
		_burst_pending[key] = [pos, 1, color, amount, speed, size, kind]
	if not _burst_flush_queued:
		_burst_flush_queued = true
		_flush_bursts.call_deferred()


func _flush_bursts() -> void:
	_burst_flush_queued = false
	for e: Array in _burst_pending.values():
		_emit_burst((e[0] as Vector3) / float(e[1]), e[2], int(e[3]), float(e[4]), float(e[5]), int(e[6]))
	_burst_pending.clear()


func _emit_burst(pos: Vector3, color: Color, amount: int, speed: float, size: float, kind: int) -> void:
	var p: CPUParticles3D
	if _burst_pool.size() < BURST_POOL:
		p = CPUParticles3D.new()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.one_shot = true
		p.explosiveness = 1.0
		p.lifetime = 1.1
		p.direction = Vector3.UP
		p.spread = 180.0
		p.gravity = Vector3(0, -11, 0)
		p.damping_min = 1.5
		p.damping_max = 3.5
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -540.0
		p.angular_velocity_max = 540.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		SteppedTime.particles(p)   # (hand-made effects move on twos: docs/STYLE_GUIDE.md 4b)
		add_child(p)
		_burst_pool.append(p)
	else:
		p = _burst_pool[_burst_next]
		_burst_next = (_burst_next + 1) % BURST_POOL
	var key := "%d|%.2f" % [kind, size]
	if not _chip_meshes.has(key):   # (one mesh per scrap kind and size, shared by every burst)
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE * 0.22 * size
		mesh.material = _chip_mats[kind]
		_chip_meshes[key] = mesh
	p.mesh = _chip_meshes[key]
	if p.amount != amount:
		p.amount = amount
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.color = Color(color.r, color.g, color.b, 1.0)
	p.position = pos
	if p.is_inside_tree():   # (a view outside the scene, as in tests, only queues)
		p.restart()


var _chip_meshes: Dictionary = {}    # "kind|size" -> QuadMesh, shared by every burst
var _smoke_meshes: Dictionary = {}   # size -> BoxMesh, shared by every puff of smoke

const FLOAT_RANGE := 28.0   # floating words further than this from the camera are not drawn


func _float_text(pos: Vector3, text: String, color: Color, life := 0.9) -> void:
	## Only the danger fuses ("!!" on lit TNT and a winding-up decoy) still
	## float words. They are depth-tested (a wall hides them) and never drawn
	## more than FLOAT_RANGE blocks from the camera.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and cam.global_position.distance_to(pos) > FLOAT_RANGE:
		return
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.fixed_size = true
	l.pixel_size = 0.0016
	l.font_size = 30
	l.outline_size = 10
	l.modulate = color
	l.position = pos
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position", pos + Vector3(0, 1.0, 0), life)
	tw.parallel().tween_property(l, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)
