class_name RatSprite
extends Sprite3D
## Presentation only: a paper cut-out that reads its Rat's state and picks an
## animation. Never writes gameplay state.
##
## Papercraft: the cut-out stands upright (it turns round its own vertical
## axis to face you, never tips back), flips over like a card when the rat
## turns round, squashes on landing and stretches on take-off, and has a soft
## contact shadow on the ground under its feet.

## Rat art: one sprite sheet per class, e.g. res://assets/rats/digger.png:
## 144x144 cells, one row per animation in ANIMS order, frames left to right
## (see tools/rat_sheets.py and docs/rat_sheet_layout.png). Change a frame
## count here and in that tool.
##
## Facing: <class>.png is the SIDE view (the rat turned to the right; it is
## mirrored when the rat faces left on screen). <class>_front.png and
## <class>_back.png, in the same layout, are drawn facing the camera and facing
## away (tools/rat_views.py), so you can tell at a glance whether a rat is
## looking at you. An empty cell in those sheets falls back to the side view
## (rats show their side while digging, bonking and so on).
##
## Team colour: anything painted MAGENTA (hue roughly 275-325 degrees, any
## shade) is team colour. Keep other parts of the rat out of that hue range.
## In the world every rat of a class shares the one sheet: the card's shader
## (assets/shaders/rat_rim.gdshader) cuts out the frame, lays the hat on the
## head (at Hats' anchor for that frame) and swaps the magenta for the team's
## hue (UiKit.TEAM), so nothing is baked per team, hat or Paper Stock. The
## menus' pictures (customize, results, icons) still bake a sheet with the
## hat drawn in and the colour swapped (sheet_texture / _frame).
const CELL := 144
const CELL_H := CELL + Hats.ROOM   # frames as the game uses them: room for a hat above (see Hats)
const ANIMS := ["idle", "run", "jump", "dig", "attack", "hurt", "build", "use", "down"]
const KEY_HUE_MIN := 0.76
const KEY_HUE_MAX := 0.90
const FRAMES := {"idle": 2, "run": 4, "jump": 3, "dig": 3, "attack": 2, "hurt": 2, "build": 3, "use": 3, "down": 4}
const FPS := {"idle": 2.5, "run": 10.0, "jump": 6.0, "dig": 12.0, "attack": 10.0, "hurt": 6.0, "build": 10.0, "use": 8.0, "down": 5.0}

const VIEWS := ["side", "front", "back"]
const FRONT_COS := 0.6           # facing within ~53 degrees of the camera: the front view
const HYSTERESIS := 0.1          # (a little slack either side, so it doesn't flicker on the edge)

static var _cache: Dictionary = {}
static var _sheets: Dictionary = {}   # "path:team" -> team-coloured sheet
static var _filled: Dictionary = {}   # path -> {Vector2i(column, row): true} for cells with something drawn
static var _keyed: Dictionary = {}    # "path:hat" -> byte offsets of the team-colour pixels (found once per sheet)
## A sheet first needed mid-match (a rat joins, changes hat, a bot takes a
## seat) is made on a worker thread: made on the spot it stalls the frame for
## 50-150 ms. Until it's ready the rat keeps the frame it had. (Off in the
## unit tests, which read frames straight after making a rat.)
static var build_async := true
static var _cards: Dictionary = {}     # sheet path -> {"tex", "filled", "anchors"}: the shared sheets the world's cards cut from (card_sheet)
static var _hat_texs: Dictionary = {}  # "hat|stock" -> the hat as a texture (ImageTexture, mipmapped), for the cards
static var _baking: Dictionary = {}   # sheet key -> job (see _start_bake), while a worker makes it


static func clear_caches() -> void:
	for key: String in _baking:   # (a job still on a worker: let it finish first)
		WorkerThreadPool.wait_for_task_completion(int((_baking[key] as Dictionary).task))
	_baking.clear()
	_cards.clear()
	_hat_texs.clear()
	_cache.clear()
	_sheets.clear()
	_filled.clear()
	_keyed.clear()
	Hats.clear_cache()


static func drop_pictures() -> void:
	## The last results screen's pictures: 4 MB for every hat, stock, class and
	## team shown. The plain sheets stay (the menus' icons use them).
	for key: String in _sheets.keys():
		if key.split(":")[-2] != "":   # ("path:team:hat:stock", and the path has a colon)
			_sheets.erase(key)
	for key: String in _cache.keys():
		if key.split(":")[5] != "":
			_cache.erase(key)


var rat: Rat
var celebrate := false
var tag_shown := true            # the session hides enemy names you cannot see
var tag_text := ""               # shown instead of the rat's name (a Wind-up Decoy, to its own team)
var view := "side"               # which way we see it: side, front or back
var _flat_t := 0.0               # Cat Attack: seconds left squished flat
var _t := 0.0
var _anim := "idle"
var _cheese: Array[MeshInstance3D] = []
static var _cheese_box: BoxMesh
var _tag: Label3D
var _pips: Sprite3D              # Base Defense: the eviction count over an intruder (depth-tested: no reading it through walls)
var _pips_shown := -1
static var _pip_tex: Array[ImageTexture] = []


static func pip_texture(filled: int) -> ImageTexture:
	## A row of EVICT_BONKS round stickers, `filled` of them red (the rest
	## cream), ink-edged; built once and shared by every rat.
	if _pip_tex.is_empty():
		var n := Config.EVICT_BONKS
		for k in n + 1:
			var img := Image.create(n * 12 + 2, 14, false, Image.FORMAT_RGBA8)
			for i in n:
				var c := Vector2(7.0 + i * 12.0, 7.0)
				for y in 14:
					for x in range(i * 12, i * 12 + 14):
						var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
						if d <= 5.5:
							img.set_pixel(x, y, Color(0.16, 0.13, 0.11) if d > 4.0 else (Color(0.86, 0.22, 0.2) if i < k else Color(0.97, 0.94, 0.85)))
			_pip_tex.append(ImageTexture.create_from_image(img))
	return _pip_tex[clampi(filled, 0, Config.EVICT_BONKS)]
var _shadow: MeshInstance3D
var _flip_t := 0.0               # seconds into a card flip (FLIP_TIME long); the art swaps sides halfway
var _shown_flip := false         # which way the art is drawn right now
var _squash := 0.0               # >0 squashed (landing), <0 stretched (take-off); springs back to 0
var _squash_v := 0.0             # ...as a damped spring (Juice.spring): how fast it is moving
var _lean := 0.0                 # the card's lean into a run (rat_rim "lean"), on a spring
var _lean_v := 0.0
var _was_floor := true
var _ground_y := 0.0             # where the contact shadow sits (the last floor under the rat)
const FLIP_TIME := 0.16
static var _shadow_mat: StandardMaterial3D
static var _rim_shader: Shader
var _rim: ShaderMaterial          # the cut-out's own material: flat, plus a warm rim light
var _rim_seen := true             # (VisualSwitches "rim", via MatchView.rim_on)
const RIM_STRENGTH := 0.55
const LEAN_MAX := 0.16           # a full-speed run across the screen shears the card's top this much per unit of height (rat_rim "lean")
const LEAN_HZ := 3.2             # the lean's spring: how quickly it follows...
const LEAN_DAMPING := 0.45       # ...and how much it wobbles back past upright when the rat stops
const BREATHE := 0.018            # paper-puppet breathing: the card swells this much of its height and back (rat_rim "breathe"; none with Reduced motion)


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	shaded = false
	pixel_size = 1.25 / float(CELL)
	centered = true
	offset = Vector2(0, 30.0 * CELL / 72.0 + Hats.ROOM / 2)   # (the card has room for a hat on top)
	region_enabled = true
	region_rect = Rect2(0, 0, CELL, CELL_H)   # (the card's size: the shader cuts the frame out of the sheet)
	# pop-out lighting: the same flat card with a slight warm rim along its edge
	if _rim_shader == null:
		_rim_shader = load("res://assets/shaders/rat_rim.gdshader")
	_rim = ShaderMaterial.new()
	_rim.shader = _rim_shader
	_rim.set_shader_parameter("strength", RIM_STRENGTH)
	_rim.set_shader_parameter("cell", float(CELL))
	_rim.set_shader_parameter("room", float(Hats.ROOM))
	_rim.set_shader_parameter("foot_y", offset.y * pixel_size - float(CELL_H) * pixel_size * 0.5)
	_apply_breathe()
	Config.setting_changed.connect(_on_setting)
	material_override = _rim
	if _cheese_box == null:   # (one box and one material for every carried cheese of every rat)
		_cheese_box = BoxMesh.new()
		_cheese_box.size = Vector3(0.26, 0.2, 0.26)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.82, 0.18)
		_cheese_box.material = mat
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = _cheese_box
		m.position = Vector3(0, 1.15 + 0.22 * i, 0)
		m.visible = false
		add_child(m)
		_cheese.append(m)
	_tag = Label3D.new()
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.fixed_size = true
	_tag.pixel_size = 0.0011
	_tag.font_size = 22
	_tag.outline_size = 8
	_tag.position = Vector3(0, 1.05, 0)
	add_child(_tag)
	_pips = Sprite3D.new()
	_pips.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pips.shaded = false
	_pips.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_pips.pixel_size = 0.011
	_pips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pips.visible = false
	add_child(_pips)
	_shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.62)
	q.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = q
	_shadow.material_override = shadow_material()
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)


static func shadow_material() -> StandardMaterial3D:
	## A soft round grey blot: the cut-out's contact shadow.
	if _shadow_mat != null:
		return _shadow_mat
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var k := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.16, 0.10, 0.08, (k * k * (3.0 - 2.0 * k)) * 0.7))   # a soft, warm-dark blot, densest under the feet
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.albedo_texture = ImageTexture.create_from_image(img)
	_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _shadow_mat


var _held: Node3D               # Mechanical Menagerie: the Pump Gun or Tinker Wrench in hand (third person)
var _held_kind := ""


func _update_held(_delta: float) -> void:
	## The tool held beside the cut-out, on the camera's side of the rat,
	## pointing the way the rat faces; it pumps or swings with the action.
	var kind := ""
	var mm_on := RatSprite.colony_magenta
	if rat.equipped == "wrench" or (mm_on and rat.equipped == "pumpgun"):   # (the Wrench turns gizmos in every mode)
		kind = rat.equipped
	if kind != _held_kind:
		if _held != null:
			_held.queue_free()
			_held = null
		_held_kind = kind
		if kind != "":
			_held = ToolModels.pump_gun(1.7) if kind == "pumpgun" else ToolModels.wrench(1.6)
			_held.top_level = true
			add_child(_held)
	if _held == null:
		return
	_held.visible = visible
	var cam := get_viewport().get_camera_3d()
	var right := cam.global_transform.basis.x if cam != null else Vector3.RIGHT
	right.y = 0.0
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var face := Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	var acting := rat.anim_action_t > 0.0 and (rat.anim_action == "attack" or rat.anim_action == "use")
	var k := clampf(1.0 - rat.anim_action_t / 0.3, 0.0, 1.0) if acting else 0.0
	var arc := sin(k * PI)
	_held.global_position = rat.draw_pos() + Vector3(0, 0.5, 0) + right * 0.34 + face * 0.2
	_held.global_rotation = Vector3(0, rat.yaw, 0)
	if kind == "wrench":
		_held.global_rotation.x = 0.4 - arc * 1.8
	else:
		var pump := ToolModels.pump_of(_held)
		if pump != null:
			pump.position.z = -0.26 + arc * 0.08


var _plane: MeshInstance3D       # Paper Airplane: the folded plane held overhead while gliding


static var _plane_mat: StandardMaterial3D


static func plane_material() -> StandardMaterial3D:
	## The Paper Airplane's paper: one material for every rat.
	if _plane_mat == null:
		_plane_mat = StandardMaterial3D.new()
		_plane_mat.albedo_color = Color(0.97, 0.94, 0.86)
		_plane_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_plane_mat.roughness = 1.0
	return _plane_mat


static func warm_plane() -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = paper_plane_mesh()
	mi.material_override = plane_material()
	return mi


static func paper_plane_mesh() -> ArrayMesh:
	## A folded paper airplane, nose toward -Z: two wings and a keel crease.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0, 0, -0.55)
	var tail_l := Vector3(-0.42, 0.04, 0.38)
	var tail_r := Vector3(0.42, 0.04, 0.38)
	var spine := Vector3(0, 0, 0.38)
	var keel := Vector3(0, -0.12, 0.3)
	for tri: Array in [[nose, tail_l, spine], [nose, spine, tail_r], [nose, keel, spine], [nose, spine, keel]]:
		var n := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
		for v: Vector3 in tri:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


func _update_plane() -> void:
	## Open: the plane is up over the rat's head, flying when it glides.
	## Closed: put away.
	if not rat.glider_open:   # (their gear isn't looked at: a joined player's game only knows its own)
		if _plane != null:
			_plane.visible = false
		return
	if _plane == null:
		_plane = MeshInstance3D.new()
		_plane.mesh = paper_plane_mesh()
		_plane.material_override = plane_material()
		_plane.top_level = true
		add_child(_plane)
	_plane.visible = visible
	if not rat.gliding:
		# held up, ready: level, the way the rat faces
		_plane.global_position = rat.draw_pos() + Vector3(0, 1.2, 0)
		_plane.global_rotation = Vector3(0.0, rat.yaw, 0.0)
		return
	var h := Vector2(rat.vel.x, rat.vel.z)
	var heading := atan2(-h.x, -h.y) if h.length() > 0.5 else rat.yaw
	_plane.global_position = rat.draw_pos() + Vector3(0, 1.25, 0)
	_plane.global_rotation = Vector3(-0.12, heading, sin(Time.get_ticks_msec() / 400.0) * 0.08)   # (nose a touch down, a gentle wobble)


var _fold_t := -1.0               # seconds into folding up into a printer (-1: not folding)
var _unfold_t := -1.0             # seconds into being printed out of one (-1: not)
var _sink := 0.0                  # (the card's drop into the slot / rise out of the tray)
var _inside_t := 0.0              # folded away inside a printer, waiting to be printed out
var _origami: MeshInstance3D      # the card's foldable copy, shown while it folds or unfolds
var _origami_mat: ShaderMaterial
static var _origami_mesh: ArrayMesh
const ORIGAMI_GRID := 8           # squares a side: every crease is on a grid line
const ORIGAMI_PARAMS := ["tex", "frame_px", "team_hue", "hat_tex", "hat_rect", "cell", "room"]


func fold() -> void:
	## Stepped onto a printer entrance: the card hops, turns into a printed
	## sheet and folds like origami (top half down, left half over, bottom
	## up into a little packet), then slips into the slot (Config.TELE_FOLD).
	_fold_t = 0.0
	_unfold_t = -1.0


func unfold() -> void:
	## Printed out of an exit: hidden while the sheet slides out of the tray,
	## then the packet hops up and opens crease by crease, the paper round
	## the rat falls away and the rat springs past full size and wobbles
	## still (Config.TELE_PRINT).
	_unfold_t = 0.0
	_fold_t = -1.0
	_inside_t = 0.0


static func _ease(x: float) -> float:
	## A crisp crease: quick, with a small overshoot past the fold.
	x = clampf(x, 0.0, 1.0)
	return x + sin(x * PI) * 0.18 * (1.0 - x)


static func _crease(k: float, from: float, span: float) -> float:
	## How far one crease has folded (radians, 0 flat, PI folded flat) at k:
	## eased in and out, so the flap swings over rather than snapping.
	return smoothstep(0.0, 1.0, clampf((k - from) / span, 0.0, 1.0)) * PI


static func fold_angles(t: float) -> Vector3:
	## The three creases t seconds into folding up: top down, left over, bottom up.
	var k := t / Config.TELE_FOLD
	return Vector3(_crease(k, 0.14, 0.2), _crease(k, 0.36, 0.17), _crease(k, 0.55, 0.13))


static func fold_scale(t: float) -> Vector3:
	## (x scale, y scale, sink) of the card t seconds into folding up: a hop
	## (a stretch up) first, then, once it is a packet, down into the slot.
	var k := t / Config.TELE_FOLD
	var hop := sin(clampf(k / 0.14, 0.0, 1.0) * PI)
	var slip := smoothstep(0.7, 1.0, k)
	var sx := (1.0 - 0.08 * hop) * (1.0 - 0.95 * slip)
	var sy := (1.0 + 0.16 * hop) * (1.0 - slip)
	return Vector3(maxf(sx, 0.001), maxf(sy, 0.001), -0.35 * slip + 0.06 * hop)


static func fold_sheet(t: float) -> float:
	## How much of the card is a printed sheet (0: just the rat): it turns to
	## paper during the hop, before the first crease.
	return smoothstep(0.02, 0.12, t / Config.TELE_FOLD)


const UNFOLD_SHOW := 0.3          # (share of TELE_PRINT the sheet spends sliding out of the tray)
const UNFOLD_OPEN := 0.74         # (by here the creases are open and the paper has fallen away)


static func unfold_angles(t: float) -> Vector3:
	## The creases t seconds into being printed out, opening in reverse.
	var k := t / Config.TELE_PRINT
	return Vector3(PI - _crease(k, 0.58, 0.14), PI - _crease(k, 0.45, 0.13), PI - _crease(k, 0.34, 0.11))


static func unfold_sheet(t: float) -> float:
	return 1.0 - smoothstep(0.7, UNFOLD_OPEN, t / Config.TELE_PRINT)


static func unfold_scale(t: float) -> Vector3:
	## (x scale, y scale, sink) of the card t seconds into being printed out.
	var k := t / Config.TELE_PRINT
	if k < UNFOLD_SHOW:
		return Vector3(0.001, 0.001, 0.0)                          # still inside: the sheet slides out of the tray
	var rise := sin(clampf((k - UNFOLD_SHOW) / 0.2, 0.0, 1.0) * PI) * 0.22   # the packet hops up off the tray
	var grow := smoothstep(UNFOLD_SHOW, 0.4, k)                    # (out of the slot)
	var settle := clampf((k - UNFOLD_OPEN) / (1.0 - UNFOLD_OPEN), 0.0, 1.0)
	var pop := sin(settle * PI * 2.5) * 0.2 * (1.0 - settle)        # springs past full size, wobbles still
	return Vector3(maxf(grow, 0.001) + pop * 0.6, maxf(grow, 0.001) + pop, rise)


static func origami_mesh(sprite_offset: Vector2, px: float) -> ArrayMesh:
	## The card as an ORIGAMI_GRID x ORIGAMI_GRID sheet of squares, the same
	## size and place as the Sprite3D's quad, UV 0-1 from the top left.
	if _origami_mesh != null:
		return _origami_mesh
	var w := float(CELL) * px
	var h := float(CELL_H) * px
	var x0 := -w * 0.5
	var y0 := sprite_offset.y * px - h * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ORIGAMI_GRID
	for j in n:
		for i in n:
			var quad: Array = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + c.x) / n
				var v := float(j + c.y) / n
				quad.append([Vector3(x0 + u * w, y0 + (1.0 - v) * h, 0.0), Vector2(u, v)])
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(quad[k][1])
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(quad[k][0])
	_origami_mesh = st.commit()
	return _origami_mesh


static func lean_for(vel: Vector3, cam_right: Vector3) -> float:
	## How far a rat running at `vel` leans as seen by a camera whose right is
	## `cam_right`: only motion across the screen leans it (toward or away from
	## the camera doesn't), full lean at BASE_SPEED, never more; 0 with
	## Reduced motion.
	if bool(Config.get_value("reduced_motion")):
		return 0.0
	var across := Vector3(vel.x, 0.0, vel.z).dot(Vector3(cam_right.x, 0.0, cam_right.z).normalized())
	return clampf(across / Config.BASE_SPEED, -1.0, 1.0) * LEAN_MAX


static func breathe_amount() -> float:
	## How much a rat card breathes (0 with Reduced motion).
	return 0.0 if bool(Config.get_value("reduced_motion")) else BREATHE


func _apply_breathe() -> void:
	_rim.set_shader_parameter("breathe", breathe_amount())


func _on_setting(key: String) -> void:
	if key == "reduced_motion" and _rim != null:
		_apply_breathe()


func origami_lines() -> Vector4:
	## Where the creases are in the card's own space: the middle across, the
	## middle up and down, a quarter up from the bottom (+ half the width).
	var h := float(CELL_H) * pixel_size
	var y0 := offset.y * pixel_size - h * 0.5
	return Vector4(y0 + h * 0.5, 0.0, y0 + h * 0.25, float(CELL) * pixel_size * 0.5)


func _show_origami(on: bool, angles := Vector3.ZERO, sheet := 0.0, s := Vector3.ONE) -> void:
	## Show the folding copy (and hide the flat card) or put it away.
	if not on:
		if _origami != null:
			_origami.visible = false
		return
	if _origami == null:
		_origami = MeshInstance3D.new()
		_origami.mesh = origami_mesh(offset, pixel_size)
		_origami.top_level = true
		_origami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_origami_mat = ShaderMaterial.new()
		_origami_mat.shader = _rim.shader
		_origami_mat.set_shader_parameter("card_uv", true)
		_origami_mat.set_shader_parameter("strength", 0.0)
		_origami_mat.set_shader_parameter("fold_lines", origami_lines())
		_origami.material_override = _origami_mat
		add_child(_origami)
	for p: String in ORIGAMI_PARAMS:
		_origami_mat.set_shader_parameter(p, _rim.get_shader_parameter(p))
	_origami_mat.set_shader_parameter("flip", flip_h)
	_origami_mat.set_shader_parameter("fold_a", angles)
	_origami_mat.set_shader_parameter("as_sheet", sheet)
	_origami.visible = true
	_origami.global_position = global_position + Vector3(0, _sink, 0)   # (the card itself sinks after this, in _paper)
	_origami.scale = s


static func warm_origami() -> Node3D:
	## One folding card for the shader warm-up (the same shader as the card).
	var mi := MeshInstance3D.new()
	mi.mesh = origami_mesh(Vector2(0, 30.0 * CELL / 72.0 + Hats.ROOM / 2), 1.25 / float(CELL))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/rat_rim.gdshader")
	mat.set_shader_parameter("card_uv", true)
	mat.set_shader_parameter("fold_a", Vector3(1.0, 1.0, 1.0))
	mi.material_override = mat
	return mi


func folding() -> bool:
	## The card is mid-fold or mid-print (tests).
	return _fold_t >= 0.0 or _unfold_t >= 0.0


func bounce() -> void:
	## A rubbery boing (the printer jammed on its cheese): squash, then spring back.
	_squash = 0.3
	_squash_v = 0.0


func flatten(seconds: float) -> void:
	## Squished flat (Cat Attack) for a moment.
	_flat_t = seconds


func _process(delta: float) -> void:
	if rat == null:
		return
	if Juice.frozen():
		return   # (hitstop: the card holds its pose and place for the beat; the rat itself carries on)
	position = rat.draw_pos() - rat.position   # (the rat node moves per tick; its picture glides between ticks)
	if _flat_t > 0.0:
		_flat_t -= delta
	var a := "idle"
	if celebrate:
		a = "jump"
	elif rat.stun > 0.0:
		a = "down"
	elif rat.knock > 0.0:
		a = "hurt"
	elif rat.anim_action_t > 0.0 and FRAMES.has(rat.anim_action):
		a = rat.anim_action
	elif rat.emote_t > 0.0 and EMOTE_ANIM.has(rat.emote):
		a = EMOTE_ANIM[rat.emote]   # an emote, mid-match or in the lobby (the results screen draws its own)
	elif not rat.on_floor and not rat.on_ladder and not rat.in_water:
		a = "jump"
	elif Vector2(rat.vel.x, rat.vel.z).length() > 0.6:
		a = "run"
	if a != _anim:
		_anim = a
		_t = 0.0
	_t += delta
	var frame := int(_t * float(FPS[a])) % int(FRAMES[a])
	if rat.emote_t > 0.0 and rat.emote == "flop" and a == "down":
		frame = mini(int(_t * float(FPS[a])), int(FRAMES[a]) - 1)   # flop over and stay down
	_face_camera()
	if rat.emote_t > 0.0 and rat.emote == "dance" and a == "run":
		_flip = int(_t * 2.5) % 2 == 0   # (dancing: side to side)
	_update_held(delta)
	_update_plane()
	var side := _show_card(a, frame)
	if _rim_seen != MatchView.rim_on:
		_rim_seen = MatchView.rim_on
		_rim.set_shader_parameter("strength", RIM_STRENGTH if _rim_seen else 0.0)
	_paper(delta, side)
	for i in _cheese.size():
		_cheese[i].visible = i < rat.carried
	_tag.text = tag_text if tag_text != "" else rat.display_name
	_tag.visible = tag_shown
	_tag.position.y = 1.3 if rat.hat != "" else 1.05   # (above the hat)
	_tag.modulate = Color(0.55, 0.75, 1.0) if rat.team == 0 else Color(1.0, 0.6, 0.55)
	if rat.evict_hits != _pips_shown:
		_pips_shown = rat.evict_hits
		_pips.visible = _pips_shown > 0
		if _pips_shown > 0:
			_pips.texture = pip_texture(_pips_shown)
	if _pips.visible:
		_pips.position.y = _tag.position.y + 0.3 + 0.22 * mini(rat.carried, 6)   # (over the name, and any cheese stacked on its head)


var _flip := false
var shown_path := ""             # the sheet the card is cut from now (side, front or back view)
var _shown_key := ""             # what the card's shader was last set to show


func _show_card(anim: String, frame: int) -> bool:
	## Point the card's shader at this frame of the class's shared sheet (the
	## front or back view if that cell is drawn, else the side), with the hat
	## and team hue. Returns true when it shows the side view.
	var cell := Vector2i(frame, ANIMS.find(anim))
	var info: Dictionary = {}
	var side := true
	if view != "side":
		info = card_sheet(sheet_path(rat.class_id, view))
		side = info.is_empty() or not (info.filled as Dictionary).has(cell)
	if side:
		info = card_sheet(sheet_path(rat.class_id, "side"))
	if info.is_empty():
		return side
	var hat := rat.hat
	var stock := rat.stock if hat != "" else ""
	var hue := team_hue(rat.team)
	var key := "%s|%s|%s|%s|%.3f" % [info.path, cell, hat, stock, hue]
	if key == _shown_key:
		return side
	_shown_key = key
	shown_path = info.path
	if texture != info.tex:
		texture = info.tex
		_rim.set_shader_parameter("tex", info.tex)
	_rim.set_shader_parameter("frame_px", Vector2(cell.x * CELL, cell.y * CELL))
	_rim.set_shader_parameter("team_hue", hue)
	var hat_tex := card_hat(hat, stock)
	var anchors: Dictionary = info.anchors
	if hat_tex == null or not anchors.has(cell):
		_rim.set_shader_parameter("hat_rect", Vector4.ZERO)
	else:
		var a: Vector2i = anchors[cell]
		var hw := hat_tex.get_width()
		var hh := hat_tex.get_height()
		var x := clampi(a.x - hw / 2, 0, CELL - hw)   # (as Hats.dress_with: never into the next frame)
		_rim.set_shader_parameter("hat_tex", hat_tex)
		_rim.set_shader_parameter("hat_rect", Vector4(x, Hats.ROOM + a.y - hh + Hats.SINK, hw, hh))
	return side


static func card_sheet(path: String) -> Dictionary:
	## The shared sheet the world's rat cards are cut from, with which of its
	## cells are drawn and where each frame's head is (for the hat). Made
	## once per sheet (a dozen in the game); {} if the art is missing.
	if _cards.has(path):
		return _cards[path]
	var out: Dictionary = {}
	if ResourceLoader.exists(path):
		var pt := Prof.t()
		var tex: Texture2D = load(path)
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		if img.has_mipmaps():
			img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		if not _filled.has(path):
			var cells := {}
			for row in img.get_height() / CELL:
				for col in img.get_width() / CELL:
					if not img.get_region(Rect2i(col * CELL, row * CELL, CELL, CELL)).is_invisible():
						cells[Vector2i(col, row)] = true
			_filled[path] = cells
		out = {"path": path, "tex": tex, "filled": _filled[path], "anchors": Hats.anchors_of(img, CELL, path)}
		Prof.lap("sprite.card_sheet", pt)
	_cards[path] = out
	return out


static func card_hat(hat: String, stock: String) -> Texture2D:
	## A hat (edged in its Paper Stock) as a small texture for the cards.
	if hat == "":
		return null
	var key := "%s|%s" % [hat, stock]
	if not _hat_texs.has(key):
		var img := Hats.trimmed(hat, stock)
		var tex: ImageTexture = null
		if img != null:
			var copy := img.duplicate() as Image
			copy.generate_mipmaps()
			tex = ImageTexture.create_from_image(copy)
		_hat_texs[key] = tex
	return _hat_texs[key]


static func card_jobs(rats: Array) -> Array:
	## The shared sheets these rats' cards need (each class, each view), to
	## read while loading.
	var out := []
	for r: Rat in rats:
		for v: String in VIEWS:
			var path := sheet_path(r.class_id, v)
			if not out.has(path) and not _cards.has(path):
				out.append(path)
	return out


## How each emote plays on the rat in the world.
const EMOTE_ANIM := {"cheer": "jump", "dance": "run", "taunt": "attack", "flop": "down", "flip": "jump"}


func _paper(delta: float, side: bool) -> void:
	## Card flip, squash and stretch, the contact shadow.
	var want := _flip and side
	if want != _shown_flip and _flip_t <= 0.0:
		_flip_t = FLIP_TIME
	var turn := 1.0
	if _flip_t > 0.0:
		_flip_t -= delta
		var k := clampf(1.0 - _flip_t / FLIP_TIME, 0.0, 1.0)   # 0 -> 1 over the flip
		if k >= 0.5:
			_shown_flip = want
		turn = maxf(absf(cos(k * PI)), 0.08)                   # edge-on halfway through
	else:
		_shown_flip = want
	flip_h = _shown_flip
	# squash on landing, stretch on take-off
	var floor_now := rat.on_floor or rat.on_ladder or rat.in_water
	if floor_now and not _was_floor:
		_squash = clampf(0.12 + absf(rat.vel.y) * 0.012, 0.12, 0.28)
		_squash_v = 0.0
	elif not floor_now and _was_floor and rat.vel.y > 1.0:
		_squash = -0.16
		_squash_v = 0.0
	_was_floor = floor_now
	if rat.clip_t > 0.0:   # (held in a Binder-Clip Catapult's jaws: squeezed tighter as it winds up)
		_squash = maxf(_squash, 0.1 + 0.18 * clampf(1.0 - rat.clip_t / Config.CLIP_HOLD, 0.0, 1.0))
		_squash_v = 0.0
	# a damped spring back to rest: one small overshoot (a landing squash bounces a
	# hair tall before it settles); Reduced motion settles with no overshoot
	var settled := Juice.spring(_squash, _squash_v, 0.0, Config.SQUASH_HZ,
		1.0 if bool(Config.get_value("reduced_motion")) else Config.SQUASH_DAMPING, delta)
	_squash = clampf(settled.x, -0.3, 0.3)
	_squash_v = settled.y
	# leaning into a run, wobbling upright when it stops (looks only)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var want_lean := lean_for(rat.vel, cam.global_transform.basis.x) if cam != null and floor_now and _flat_t <= 0.0 else 0.0
	var leaned := Juice.spring(_lean, _lean_v, want_lean, LEAN_HZ, 1.0 if bool(Config.get_value("reduced_motion")) else LEAN_DAMPING, delta)
	_lean = clampf(leaned.x, -LEAN_MAX * 1.4, LEAN_MAX * 1.4)
	_lean_v = leaned.y
	_rim.set_shader_parameter("lean", _lean)
	var sx := (1.0 + _squash * 0.8) * turn
	var sy := 1.0 - _squash
	if _flat_t > 0.0:
		sx = 1.5
		sy = 0.18   # (squished flat by the cat; scaled about the feet, it lies on the ground)
	_sink = 0.0
	var fold_on := false
	if _fold_t >= 0.0:
		_fold_t += delta
		var ft := SteppedTime.snap(_fold_t)   # (the folds click from pose to pose: docs/STYLE_GUIDE.md 4b)
		var f := fold_scale(ft)
		_sink = f.z
		fold_on = true
		_show_origami(true, fold_angles(ft), fold_sheet(ft), Vector3(f.x * sx, f.y * sy, 1.0))
		if _fold_t >= Config.TELE_FOLD:
			_fold_t = -1.0
			_inside_t = 0.6   # (inside the printer until it's printed out; a lost print-out gives up after a moment)
			fold_on = false
	elif _unfold_t >= 0.0:
		_unfold_t += delta
		var ut := SteppedTime.snap(_unfold_t)
		var u := unfold_scale(ut)
		_sink = u.z
		if _unfold_t < Config.TELE_PRINT * UNFOLD_OPEN:
			fold_on = true   # (the packet opening; after this the flat card springs and settles)
			_show_origami(true, unfold_angles(ut), unfold_sheet(ut), Vector3(u.x * sx, u.y * sy, 1.0))
		else:
			sx *= u.x
			sy *= u.y
		if _unfold_t >= Config.TELE_PRINT:
			_unfold_t = -1.0
	elif _inside_t > 0.0:
		_inside_t -= delta
		sx = 0.001
		sy = 0.001
	if fold_on:
		sx = 0.001   # (the flat card hides while its copy folds)
		sy = 0.001
	else:
		_show_origami(false)
	position.y += _sink
	scale = Vector3(sx, sy, sx)
	# contact shadow: stays on the floor, fades and shrinks with height
	if rat.on_floor:
		_ground_y = rat.draw_pos().y
	var h := maxf(global_position.y - _ground_y, 0.0)
	_shadow.visible = visible and h < 6.0 and global_position.y > _ground_y - 0.6   # (below where it left: no floor to lie on)
	var g := clampf(1.0 - h / 6.0, 0.25, 1.0)
	_shadow.global_position = Vector3(global_position.x, _ground_y + 0.03, global_position.z)
	_shadow.scale = Vector3(g, 1.0, g)


func _face_camera() -> void:
	## Pick the view from where the rat faces, seen from the current camera.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var to_cam := cam.global_position - global_position
	to_cam.y = 0.0
	if to_cam.length() < 0.05:
		return
	var face := Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	view = pick_view(face, to_cam.normalized(), view)
	# the side art faces right: mirror it when the rat faces left on screen
	var across := face.dot(cam.global_transform.basis.x)
	if absf(across) > 0.05:
		_flip = across < 0.0


static func pick_view(face: Vector3, to_cam: Vector3, current: String) -> String:
	## front / side / back from the angle between the rat's facing and the
	## way to the camera, holding the current view near the boundaries.
	var c := face.dot(to_cam)
	var front_at := FRONT_COS - (HYSTERESIS if current == "front" else 0.0)
	var back_at := -FRONT_COS + (HYSTERESIS if current == "back" else 0.0)
	if current == "side":
		front_at += HYSTERESIS * 0.5
		back_at -= HYSTERESIS * 0.5
	if c >= front_at:
		return "front"
	if c <= back_at:
		return "back"
	return "side"


static func sheet_path(class_id: String, v := "side") -> String:
	var art := class_id if class_id != "maestro" else "builder"
	if v != "side":
		art += "_" + v
	return "res://assets/rats/%s.png" % art


static func sheet_key(class_id: String, team: int, v := "side", hat := "", stock := "") -> String:
	return "%s:%d:%s:%s" % [sheet_path(class_id, v), team, hat, stock if hat != "" else ""]


static func sheet_texture(class_id: String, team: int, v := "side", hat := "", stock := "") -> Texture2D:
	## A class's sheet in a team's colours, wearing a hat and cut from a
	## Paper Stock (made once, then cached). Its frames are CELL x CELL_H:
	## room for the hat above each.
	var key := sheet_key(class_id, team, v, hat, stock)
	if _sheets.has(key):
		return _sheets[key]
	if _baking.has(key):   # (already on a worker: wait for it rather than make it twice)
		_finish_bake(key)
		return _sheets[key]
	var pt := Prof.t()
	var job := _bake_job(class_id, team, v, hat, stock)
	if job.is_empty():
		_sheets[key] = null
	else:
		_bake(job)
		_take_bake(key, job)
	Prof.lap("sprite.sheet_build", pt)
	return _sheets[key]


static func sheet_soon(class_id: String, team: int, v := "side", hat := "", stock := "") -> Texture2D:
	## The sheet if it's made; if not, null now and it's made on a worker
	## thread (ready a few frames later). Never stalls the frame.
	var key := sheet_key(class_id, team, v, hat, stock)
	if _sheets.has(key):
		return _sheets[key]
	if not build_async:
		return sheet_texture(class_id, team, v, hat, stock)
	if _baking.has(key):
		if WorkerThreadPool.is_task_completed(int((_baking[key] as Dictionary).task)):
			_finish_bake(key)
			return _sheets[key]
		return null
	var pt := Prof.t()
	var job := _bake_job(class_id, team, v, hat, stock)
	if job.is_empty():
		_sheets[key] = null
		return null
	job.task = WorkerThreadPool.add_task(_bake.bind(job), false, "rat sheet")
	_baking[key] = job
	Prof.lap("sprite.sheet_start", pt)
	return null


static func _bake_job(class_id: String, team: int, v: String, hat: String, stock: String) -> Dictionary:
	## Everything a sheet needs that lives in shared caches or the renderer,
	## gathered on the main thread, so _bake can run anywhere.
	var path := sheet_path(class_id, v)
	if not ResourceLoader.exists(path):
		if v == "side":
			Log.warn("missing rat sprite sheet: " + path)
		return {}
	if hat == "":
		stock = ""   # (the stock only trims a hat: no hat, the plain sheet)
	var keyed := "%s:%s" % [path, hat]
	return {
		"path": path,
		"src": (load(path) as Texture2D).get_image(),   # (from the renderer: main thread only)
		"hue": team_hue(team),
		"hat_img": Hats.trimmed(hat, stock) if hat != "" else null,
		"filled": _filled.get(path),
		"anchors": Hats.cached_anchors(path),
		"keyed_name": keyed,
		"keyed": _keyed.get(keyed),
	}


static func _bake(job: Dictionary) -> void:
	## Make one sheet from a job (_bake_job). Reads and writes only the job,
	## so it's safe on a worker thread.
	var img: Image = job.src
	if img.is_compressed():
		img.decompress()
	if img.has_mipmaps():
		img.clear_mipmaps()   # (the sheets are imported mipmapped for the world's cards)
	img.convert(Image.FORMAT_RGBA8)
	if job.filled == null:
		var cells := {}
		for row in img.get_height() / CELL:
			for col in img.get_width() / CELL:
				if not img.get_region(Rect2i(col * CELL, row * CELL, CELL, CELL)).is_invisible():
					cells[Vector2i(col, row)] = true
		job.filled = cells
	if job.anchors == null:
		job.anchors = Hats.anchors_of(img, CELL)
	img = Hats.dress_with(img, job.hat_img, CELL, job.anchors)   # (before tinting, so a hat's magenta takes the team colour too)
	var dyed := _dye(img, job.hue, job.keyed)
	job.keyed = dyed[1]
	var out: Image = dyed[0]
	out.generate_mipmaps()   # (the cut-outs are drawn smooth and filtered, so they stay clean far away)
	job.image = out


static func _take_bake(key: String, job: Dictionary) -> void:
	## Main thread: keep what a bake found and make its texture.
	_filled[job.path] = job.filled
	Hats.keep_anchors(job.path, job.anchors)
	_keyed[job.keyed_name] = job.keyed
	_sheets[key] = ImageTexture.create_from_image(job.image)


static func _finish_bake(key: String) -> void:
	var job: Dictionary = _baking[key]
	_baking.erase(key)
	WorkerThreadPool.wait_for_task_completion(int(job.task))
	_take_bake(key, job)


static var colony_magenta := false   # Mechanical Menagerie: the one colony team wears magenta


static func team_hue(team: int) -> float:
	if colony_magenta:
		return 0.86
	return (UiKit.TEAM[clampi(team, 0, 1)] as Color).h


static func tint(img: Image, hue: float, key := "") -> Image:
	## Swap the magenta team-colour hue for `hue`, keeping saturation and shade.
	## With a `key`, where the team-colour pixels are is remembered, so the
	## next team's copy of the same sheet only visits those (a sheet is ~750k
	## pixels, a few percent of them team colour).
	var dyed := _dye(img, hue, _keyed.get(key) if key != "" else null)
	if key != "":
		_keyed[key] = dyed[1]
	return dyed[0]


static func _dye(img: Image, hue: float, known: Variant) -> Array:
	## tint's work, touching no cache: [the dyed image, the team-colour
	## offsets]. `known`: those offsets from before (PackedInt32Array) or null.
	var data := img.get_data()
	if known != null:
		for i: int in known:
			var c := Color8(data[i], data[i + 1], data[i + 2])
			var t := Color.from_hsv(hue, c.s, c.v)
			data[i] = t.r8
			data[i + 1] = t.g8
			data[i + 2] = t.b8
		return [Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data), known]
	var found := PackedInt32Array()
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var r := data[i]
		var g := data[i + 1]
		var b := data[i + 2]
		if g >= r or g >= b:
			continue   # magenta has more red and more blue than green
		var c := Color8(r, g, b)
		if c.h < KEY_HUE_MIN or c.h > KEY_HUE_MAX or c.s < 0.2 or c.v < 0.08:
			continue
		found.append(i)
		var t := Color.from_hsv(hue, c.s, c.v)
		data[i] = t.r8
		data[i + 1] = t.g8
		data[i + 2] = t.b8
	return [Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data), found]


static func _frame(class_id: String, team: int, anim: String, frame: int, v := "side", hat := "", stock := "", soon := false) -> Texture2D:
	## One frame of a class's team-coloured sheet (with a hat, in a Paper
	## Stock), cut out once and cached. null for a front or back cell that
	## was left empty.
	var key := "%s:%d:%s:%d:%s:%s:%s" % [class_id, team, anim, frame, v, hat, stock]
	if _cache.has(key):
		return _cache[key]
	var sheet := sheet_soon(class_id, team, v, hat, stock) if soon else sheet_texture(class_id, team, v, hat, stock)
	if sheet == null and soon and not _sheets.has(sheet_key(class_id, team, v, hat, stock)):
		return null   # (still being made: not cached as empty)
	var tex: AtlasTexture = null
	var cell := Vector2i(frame, ANIMS.find(anim))
	if sheet != null and (v == "side" or (_filled.get(sheet_path(class_id, v), {}) as Dictionary).has(cell)):
		tex = AtlasTexture.new()
		tex.atlas = sheet
		tex.region = Rect2(cell.x * CELL, cell.y * CELL_H, CELL, CELL_H)
	_cache[key] = tex
	return tex
