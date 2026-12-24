class_name PingView
extends Node3D
## Squeak Ping pins in the world: a cut-paper teardrop in the ping's colour
## with its icon on the front and its words over it, turning slowly so you
## can tell it's card. One per player (a new ping replaces the old pin).
## They pop in on a little spring (0.18 s) and fold away flat when they
## expire, and show through walls. Only your own team's pins. Reads
## Match.markers (in every snapshot online). Presentation only.

const POP_S := 0.18
const FOLD_S := 0.15
const HEIGHT := 0.9

var m: Match
var view: MatchView    # (its listener's team sees the pins)
var _pins: Dictionary = {}      # owner id -> {"node", "kind", "t", "fold", "ttl"}
var _folding: Array[Dictionary] = []   # pins folding away
static var _mesh: ArrayMesh


func _process(delta: float) -> void:
	if m == null:
		return
	var team := view.listener.team if view != null and view.listener != null else 0
	var want := {}
	for mk in m.markers:
		if mk.has("ping") and int(mk["team"]) == team:
			var owner := int(mk.get("owner", -1))
			want[owner if owner >= 0 else -1 - absi(hash(mk["pos"]))] = mk   # (nobody's, like "Jammed!": one for each place)
	for owner: int in _pins.keys():
		var p: Dictionary = _pins[owner]
		# gone, or replaced by a new ping (another kind, or its time back up)
		var gone := not want.has(owner)
		if not gone:
			var mk: Dictionary = want[owner]
			gone = String(mk["ping"]) != String(p["kind"]) or float(mk["ttl"]) > float(p["ttl"]) + 0.5
		if gone and not bool(p["fold"]):
			p["fold"] = true
			p["t"] = 0.0
			_pins.erase(owner)
			_folding.append(p)
	for owner: int in want:
		var mk: Dictionary = want[owner]
		if not _pins.has(owner):
			_pins[owner] = _make(String(mk["ping"]), String(mk["text"]))
		var p: Dictionary = _pins[owner]
		p["ttl"] = float(mk["ttl"])
		var n: Node3D = p["node"]
		n.position = n.position.lerp(Vector3(mk["pos"]), minf(1.0, delta * 14.0)) if float(p["t"]) > 0.0 else Vector3(mk["pos"])
		p["t"] = float(p["t"]) + delta
		n.scale = Vector3.ONE * pop_scale(float(p["t"]))
		n.get_child(0).rotation.y += delta * 1.4   # (the card turns)
	for i in range(_folding.size() - 1, -1, -1):
		var f: Dictionary = _folding[i]
		f["t"] = float(f["t"]) + delta
		var n: Node3D = f["node"]
		var k := clampf(float(f["t"]) / FOLD_S, 0.0, 1.0)
		n.scale = Vector3(1.0 - k, 1.0 + 0.2 * k, 1.0)
		if k >= 1.0:
			n.queue_free()
			_folding.remove_at(i)


static func pop_scale(t: float) -> float:
	## 0 -> a little past 1 -> 1, over POP_S (an underdamped spring).
	if t >= POP_S * 2.0:
		return 1.0
	var x := t / POP_S
	return maxf(0.0, 1.0 - exp(-2.0 * x) * cos(x * 2.6))   # (about 1.12 at POP_S)


func pin_count() -> int:
	return _pins.size()


func _make(kind: String, text: String) -> Dictionary:
	var root := build_pin(kind, text)
	add_child(root)
	return {"node": root, "kind": kind, "t": 0.0, "fold": false, "ttl": 0.0}


static func build_pin(kind: String, text: String) -> Node3D:
	## The paper teardrop pin, its icon and its label (also drawn once behind
	## the loading screen, so its materials don't compile mid-match).
	var root := Node3D.new()
	var card := MeshInstance3D.new()
	card.mesh = teardrop()
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Pings.COLOR.get(kind, Color.WHITE)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = 2
	mat.vertex_color_use_as_albedo = true
	card.material_override = mat
	card.position = Vector3(0, HEIGHT * 0.5, 0)
	root.add_child(card)
	var icon := Sprite3D.new()
	icon.texture = Icons.tex(String(Pings.ICON.get(kind, "")))
	icon.pixel_size = 0.028
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	icon.no_depth_test = true
	icon.render_priority = 3
	icon.position = Vector3(0, HEIGHT * 0.66, 0)
	root.add_child(icon)
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = (Pings.COLOR.get(kind, Color.WHITE) as Color).lightened(0.35)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 3
	label.position = Vector3(0, HEIGHT + 0.35, 0)
	root.add_child(label)
	return root


static func teardrop() -> ArrayMesh:
	## A cut-card teardrop: a round head and a point at the bottom, a little
	## thickness, a darker edge.
	if _mesh != null:
		return _mesh
	var outline := PackedVector2Array()
	var r := 0.3
	var head := Vector2(0, 0.15)
	for i in 21:
		var a := lerpf(-0.25 * PI, 1.25 * PI, i / 20.0)
		outline.append(head + Vector2(cos(a), sin(a)) * r)
	outline.append(Vector2(0, -0.45))   # the point
	var depth := 0.035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2(0, 0.08)
	for side: float in [1.0, -1.0]:
		st.set_color(Color.WHITE)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			st.set_normal(Vector3(0, 0, side))
			st.add_vertex(Vector3(c.x, c.y, depth * side))
			st.add_vertex(Vector3(a.x, a.y, depth * side))
			st.add_vertex(Vector3(b.x, b.y, depth * side))
	st.set_color(Color(0.55, 0.5, 0.45))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		st.set_normal(n)
		st.add_vertex(Vector3(a.x, a.y, depth))
		st.add_vertex(Vector3(b.x, b.y, depth))
		st.add_vertex(Vector3(b.x, b.y, -depth))
		st.add_vertex(Vector3(a.x, a.y, depth))
		st.add_vertex(Vector3(b.x, b.y, -depth))
		st.add_vertex(Vector3(a.x, a.y, -depth))
	_mesh = st.commit()
	return _mesh
