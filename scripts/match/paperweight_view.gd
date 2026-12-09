class_name PaperweightView
extends Node3D
## Draws the Paperweight Ceiling Traps (PaperweightSystem): a glass dome on
## a grey stone disc, a brass hook, and a string up to the ceiling that pays
## out as it drops and reels in as it winds back up. Reads
## m.paperweights.list every frame; presentation only.

var m: Match
var _models: Dictionary = {}     # cell -> Node3D
var _drop: Dictionary = {}       # cell -> the drop drawn (eased toward the real one on replicas)


func _process(dt: float) -> void:
	if m == null or m.paperweights == null:
		return
	var alive := {}
	for w: PaperweightSystem.Weight in m.paperweights.list.values():
		alive[w.cell] = true
		var node: Node3D = _models.get(w.cell)
		if node == null:
			node = _model(w)
			add_child(node)
			_models[w.cell] = node
			_drop[w.cell] = w.drop
		var shown := float(_drop[w.cell])
		if m.replica:
			shown = lerpf(shown, w.drop, minf(1.0, dt * 18.0))   # (snapshots: smooth the hops)
		else:
			shown = w.drop
		_drop[w.cell] = shown
		node.position = Vector3(w.cell) + Vector3(0.5, 0.5 - shown, 0.5)
		var string := node.get_node("String") as Node3D
		string.scale.y = maxf(0.02, shown + 0.2)
		string.position.y = 0.3 + (shown + 0.2) * 0.5
		# a wobble on the way up (the winding), a thud squash on landing
		var body := node.get_node("Body") as Node3D
		if w.state == PaperweightSystem.WIND:
			body.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.06
		elif w.state == PaperweightSystem.REST:
			body.rotation.z = 0.0
			body.scale = Vector3(1.08, 0.9, 1.08)
		else:
			body.rotation.z = 0.0
			body.scale = Vector3.ONE
	for c: Vector3i in _models.keys():
		if not alive.has(c):
			(_models[c] as Node).queue_free()
			_models.erase(c)
			_drop.erase(c)


func _model(w: PaperweightSystem.Weight) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var stone := Color(0.56, 0.6, 0.68)
	var glass := Color(0.8, 0.92, 1.0, 0.45)
	var brass := Color(0.85, 0.68, 0.3)
	# a squat stone disc with a glass dome on it, a bit narrower than the cell
	ToolModels.cyl(body, 0.36, 0.14, Vector3(0, -0.33, 0), stone)
	ToolModels.cyl(body, 0.3, 0.3, Vector3(0, -0.11, 0), glass)
	ToolModels.cyl(body, 0.2, 0.1, Vector3(0, 0.08, 0), glass)
	# the team's paper label on the glass
	ToolModels.box(body, Vector3(0.22, 0.1, 0.02), Vector3(0, -0.1, 0.3), UiKit.team_ink(w.team))
	# the brass hook and the string to the ceiling
	ToolModels.box(body, Vector3(0.06, 0.12, 0.06), Vector3(0, 0.18, 0), brass)
	var string := ToolModels.box(root, Vector3(0.03, 1.0, 0.03), Vector3(0, 0.3, 0), Color(0.9, 0.86, 0.72))
	string.name = "String"
	return root
