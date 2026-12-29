class_name LoadingScreen
extends CanvasLayer
## The cover while a match is being built: a tilt-shift miniature diorama.
##
##   1. While the map is generated (on a worker thread) or arrives from the
##      host: a picture of the arena kept from an earlier load
##      (user://previews/<arena>.png), or warm graph paper for a generated map
##      or an arena not seen before.
##   2. Once the chunks round the middle of the map are meshed: a crossfade to
##      the live world, seen through a narrow camera (26 degrees, looking 40
##      degrees down) gliding slowly round the centre landmark. The first time
##      an arena is shown live, a small picture of it is kept for step 1.
##   3. When the match is ready (finish()): the camera flies down into the
##      player's own camera at their base while the cards and the effect fade,
##      then the cover fades off the game's own view (with the HUD).
## The live diorama is drawn in a SubViewport of its own (same World3D), so the
## game behind the cover - its camera, the HUD - is untouched; the main view's
## 3D is switched off while the diorama shows.
##
## Over it all, the screen-space tilt-shift (assets/shaders/tilt_shift_diorama:
## a sharp band across the middle, blur to the top and bottom, a colour pop
## and a warm vignette; the blur follows the Graphics level, none on Potato).
## The middle of the screen stays clear: a taped ruled index card bottom left
## (the map, its seed and mode, the stage and a progress bar) and a tilted
## sticky note bottom right: the ways to score (ScoreWays, a Cheese Race) and a tip.
## Main puts it up (setup()); GameSession hands it the world (show_world())
## and lifts it once the world is ready (finish(); `lifted` when it's gone).

signal lifted

const TIPS := [
	"Moon Cheese is too hot to hold: move it with springs, conveyors or a blast.",
	"The centre Moon Cheese is worth 2 cheese - and twice the Express scrap.",
	"Loose cheese sent home by gizmos alone banks itself: a Cheese Express!",
	"More gizmos in a Cheese Express, more bonus scrap. Rube Goldberg would be proud.",
	"The Pantograph copies builds up to 9 x 9 x 9 blocks. Try the gallery statues.",
	"The Chisel carves a block into 7 x 7 x 7 tiny pieces. Paint them too!",
	"Squeak Ping (%s): tap to mark a spot, hold for the ping wheel.",
	"Menagerie: build by day, guard the vault by night. Lose the cheese, lose the colony.",
	"Menagerie: a wrecked nest sends nothing tonight. It has guards, so bring a friend.",
	"Bonk a rat carrying cheese and it drops one.",
	"The deep caves hold most of the cheese - and the lava.",
	"Carrying cheese leaves a crumb trail. Follow the crumbs!",
	"Highways make you 60% faster, even hauling cheese.",
]
const TIP_SECONDS := 6.0
const WAYS_WIDTH := 344          # the note's width with the ways to score on it
const FOV := 26.0                # the miniature camera: narrow...
const PITCH := 40.0              # ...looking this far down...
const DISTANCE := 54.0           # ...from this far off the landmark
const ORBIT := 0.045             # radians a second
const READY_RADIUS := 56.0       # (with no view radius given to the world: go live once the chunks this close are in)
const VIEW_RADIUS := 44.0        # the ground the diorama camera can see, at any turn of its orbit (FOV, PITCH, DISTANCE): built first
const MIN_LIVE := 2.0            # the live diorama is shown at least this long before the cover lifts
const CROSSFADE := 0.8
const WARM_FRAMES := 8           # (GameSession._warm_shaders draws one of everything in front of the player's camera)
const HOLD_MAX := 20.0           # seconds a warm-up may keep the picture up (a driver that never finishes still gets the diorama)
const FLY := 1.0                 # the hand-over to the player's camera
const PREVIEW_DIR := "user://previews/"
const PREVIEW_SIZE := Vector2i(640, 360)
const SHADER := preload("res://assets/shaders/tilt_shift_diorama.gdshader")

var progress := 0.0              # 0..1
var stage := ""                  # the card's line ("Building Arena..."), or "" for the default
var arena := ""                  # the arena's id ("" = a generated map)
var focus := Vector3(64, 32, 64) # the landmark the camera glides round
var held := false                # GameSession's shader warm-up is still drawing through the player's camera: stay on the picture

var _root: Control
var _preview: Control            # step 1: the kept picture, or graph paper
var _tilt: ColorRect             # the tilt-shift over the whole screen
var _tilt_mat: ShaderMaterial
var _card_box: Control
var _note_box: Control
var _cheese: TextureRect
var _bar: ProgressBar
var _stage_label: Label
var _tip: Label
var _tip_i := 0
var _tip_t := 0.0
var _t := 0.0
var _closing := false
var _finish_due := false         # finish() was called before the diorama had its MIN_LIVE

var _world: Node3D               # the match's world (show_world)
var _player_cam: Camera3D
var _view: SubViewport           # the live diorama's own view of the world, once live
var _live_rect: TextureRect      # ...shown full screen under the cards
var _cam: Camera3D               # the diorama camera, in that view
var _live := false
var _world_frames := 0           # frames since show_world (the player's camera draws the shader warm-up first)
var _world_t := 0.0              # seconds since show_world
var _game_view := false          # wake_game_view: the player's view draws again under the cover
var _live_t := 0.0
var _yaw0 := 0.0
var _kept := false               # this load's picture has been kept (or needn't be)
var _fly := -1.0                 # 0..1 while flying down to the player's camera
var _fly_from: Transform3D
var _fly_fov := FOV


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_preview = _make_preview()
	_root.add_child(_preview)
	_tilt = ColorRect.new()
	_tilt.name = "TiltShift"
	_tilt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tilt_mat = ShaderMaterial.new()
	_tilt_mat.shader = SHADER
	_tilt_mat.set_shader_parameter("taps", taps())
	_tilt.material = _tilt_mat
	_root.add_child(_tilt)
	_build_card()
	_build_note()
	_tip_i = randi() % TIPS.size()
	_show_tip()


static func taps() -> int:
	## The blur's taps for the Graphics level: 9 Papercraft, 5 Smooth / Lite, 0 Potato.
	return int(Graphics.profile().get("tilt_taps", 5))


func setup(settings: Dictionary) -> void:
	## The card's lines for the match being built (and step 1's picture).
	var mode := String(settings.get("mode", "race"))
	arena = String(settings.get("arena", "")) if Arenas.has(String(settings.get("arena", ""))) else ""
	var title := "Random Burrows"
	if mode == "lobby":
		title = "The Playground"
		arena = ""
	elif String(settings.get("map_file", "")) != "":
		title = String(settings.get("map_file", "")).get_file().get_basename().capitalize()
		if settings.get("editor") is Dictionary:   # (a level editor test match: the map's own name)
			var own := String(settings["editor"].get("name", ""))
			title = own if own != "" else "Your map"
		arena = ""
	elif arena != "":
		title = Arenas.name_of(arena)
	elif mode == "menagerie" and String(settings.get("mm_map", "cavern")) == "cavern":
		title = "The Cavern Fields"
	elif Match.flat_plot(settings):
		title = "Flat Build Plot"
	var sub := String(ServerList.MODES.get(mode, mode.capitalize()))
	if mode != "lobby":
		sub = "Seed %d  -  %s" % [int(settings.get("seed", 1)), sub]
	if String(settings.get("net", "")) == "client":
		sub += "  -  online"
		stage = "Syncing..."   # (the map came from the host)
	(_card_box.find_child("Title", true, false) as Label).text = title
	(_card_box.find_child("Sub", true, false) as Label).text = sub
	_show_ways(settings)
	var old := _preview
	_preview = _make_preview()
	_root.add_child(_preview)
	_root.move_child(_preview, old.get_index())
	old.queue_free()


func show_world(world: Node3D, player_cam: Camera3D, centre: Vector3) -> void:
	## The match's world is being meshed round `centre`: go live once the
	## middle is in (step 2).
	_world = world
	_player_cam = player_cam
	focus = centre
	# start on the player's side of the map, looking across to the other
	if player_cam != null and is_instance_valid(player_cam):
		var d := player_cam.global_position - centre
		_yaw0 = atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 1.0 else 0.0


func is_live() -> bool:
	return _live


func _process(delta: float) -> void:
	_t += delta
	var turn := cos(_t * 3.4)   # the little cheese on the card turns on its upright axis
	_cheese.scale = Vector2(signf(turn) * maxf(absf(turn), 0.06), 1.0)
	var line := stage if stage != "" else String(MapGenerator.STAGES[clampi(MapGenerator.build_stage, 0, 2)])
	_stage_label.text = line
	_bar.value = lerpf(_bar.value, clampf(progress, 0.0, 1.0) * 100.0, minf(1.0, delta * 10.0))
	_tip_t += delta
	if _tip_t >= TIP_SECONDS and not _closing:
		_tip_t = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_show_tip()
	_tip.scale.y = minf(1.0, 0.2 + _tip_t * 6.0)   # (a new tip flips in)
	if not _live and _world != null and is_instance_valid(_world) and _world.has_method("prebuild_ready_near"):
		_world_frames += 1
		_world_t += delta
		if _world_frames > WARM_FRAMES and (not held or _world_t > HOLD_MAX) and _world.call("prebuild_ready_near", focus, READY_RADIUS):
			_go_live()
	elif _finish_due and not _live and (_world == null or not is_instance_valid(_world)):
		finish()   # (the world went away while the warm-up held the picture: just fade)
	if _live:
		_live_t += delta
		if _finish_due and _live_t >= MIN_LIVE:
			finish()
		if _fly < 0.0:
			_place_cam(_live_t)
		if not _kept and _live_t > CROSSFADE + 0.6:
			_kept = true
			_keep_picture()
	if _fly >= 0.0:
		_fly_step(delta)
	if _view != null and is_instance_valid(_view):
		var want := Vector2i(get_viewport().get_visible_rect().size)
		if _view.size != want:
			_view.size = want


func _place_cam(t: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		return
	if bool(Config.get_value("reduced_motion")):
		t = 0.0   # (it stands still)
	var yaw := _yaw0 + t * ORBIT
	var pitch := deg_to_rad(PITCH + sin(t * 0.35) * 1.5)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * DISTANCE
	_cam.global_position = focus + off
	_cam.look_at(focus, Vector3.UP)


func _go_live() -> void:
	## The live diorama is drawn in a view of its own inside the cover (the
	## same world, its own camera), so the game behind - the player's camera,
	## the HUD - carries on exactly as it would under any cover. The main
	## view's 3D is switched off meanwhile: nobody can see it.
	_live = true
	_live_t = 0.0
	_view = SubViewport.new()
	_view.name = "Diorama"
	_view.world_3d = get_viewport().world_3d
	_view.size = Vector2i(get_viewport().get_visible_rect().size)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.positional_shadow_atlas_size = 0   # (no lamp or crystal light casts a shadow: no atlas to allocate)
	add_child(_view)
	_cam = Camera3D.new()
	_cam.name = "DioramaCamera"
	_cam.fov = FOV
	_cam.near = 0.5
	_cam.far = 400.0
	_view.add_child(_cam)
	_cam.make_current()
	_place_cam(0.0)
	_live_rect = TextureRect.new()
	_live_rect.name = "Live"
	_live_rect.texture = _view.get_texture()
	_live_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_live_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_live_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_live_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_live_rect)
	_root.move_child(_live_rect, 0)   # (under the picture, which fades away off it)
	get_viewport().disable_3d = not _game_view
	var tw := create_tween()
	tw.tween_property(_preview, "modulate:a", 0.0, CROSSFADE)
	tw.tween_callback(_preview.hide)
	_kept = arena == "" or DisplayServer.get_name() == "headless"


func wake_game_view() -> void:
	## The match is ready: the player's own view draws again, under the cover,
	## so its first frames (the first look through the player's eyes compiles
	## and uploads whatever the diorama never showed: the paws, the rats up
	## close, the near ground) are paid for while the cover is still up, not
	## in the player's hands as it lifts. Off again for the fly down (finish).
	_game_view = true
	get_viewport().disable_3d = false


func _keep_picture() -> void:
	## The first live look at this arena, kept (small) for step 1 next time.
	if _view == null or not is_instance_valid(_view) or FileAccess.file_exists(preview_path(arena)):
		return
	var img := _view.get_texture().get_image()
	if img == null or img.is_empty():
		return
	img.resize(PREVIEW_SIZE.x, PREVIEW_SIZE.y, Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(PREVIEW_DIR)
	img.save_png(preview_path(arena))


static func preview_path(id: String) -> String:
	## Kept per arena and game version (an update may have changed the arena).
	var v := String(ProjectSettings.get_setting("application/config/version", "0")).replace(".", "_")
	return PREVIEW_DIR + "%s-%s.png" % [id, v]


func finish() -> void:
	## The match is ready: fly down into the player's camera (or just fade, if
	## the world never went live), then go.
	if _closing:
		return
	var headless := DisplayServer.get_name() == "headless"
	if not headless and not _live and held and _world != null and is_instance_valid(_world) and _world_t <= HOLD_MAX:
		_finish_due = true   # (the warm-up is still drawing: the diorama goes live after it, then _process calls back)
		_bar.value = 100.0
		return
	if _live and _live_t < MIN_LIVE and not headless:
		_finish_due = true   # (a moment more of the diorama first: _process calls back)
		_bar.value = 100.0
		return
	_finish_due = false
	_closing = true
	_bar.value = 100.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _live and _cam != null and is_instance_valid(_cam) and _player_cam != null and is_instance_valid(_player_cam) \
			and not bool(Config.get_value("reduced_motion")):   # (Reduced motion: a fade, no swoop down)
		_fly = 0.0
		get_viewport().disable_3d = true   # (its first frames are drawn by now: off again, so the fly down runs at full pace)
		_fly_from = _cam.global_transform
		_fly_fov = _cam.fov
		var tw := create_tween()
		tw.tween_property(_card_box, "modulate:a", 0.0, FLY * 0.5)
		tw.parallel().tween_property(_note_box, "modulate:a", 0.0, FLY * 0.5)
		return
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_done)


func _fly_step(delta: float) -> void:
	_fly = minf(1.0, _fly + delta / FLY)
	var s := smoothstep(0.0, 1.0, _fly)
	if _cam != null and is_instance_valid(_cam) and _player_cam != null and is_instance_valid(_player_cam):
		_cam.global_transform = _fly_from.interpolate_with(_player_cam.global_transform, s)
		_cam.fov = lerpf(_fly_fov, _player_cam.fov, s)
	_tilt_mat.set_shader_parameter("strength", 1.0 - s)
	if _fly >= 1.0:
		# down in the player's eyes: the game's own view (the same picture, now
		# with the HUD) shows through as the cover fades
		_fly = -1.0
		get_viewport().disable_3d = false
		if _view != null and is_instance_valid(_view):
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED   # (its last picture is the player's view: no second world drawn through the fade)
		var tw := create_tween()
		tw.tween_property(_root, "modulate:a", 0.0, 0.25)
		tw.tween_callback(_done)


func _done() -> void:
	## Hand the screen back: the game's own view, no effect left over.
	get_viewport().disable_3d = false
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
	_view = null
	_cam = null
	_live = false
	_tilt.hide()
	lifted.emit()
	queue_free()


func _exit_tree() -> void:
	# (taken down early - back to the menu - the game's view comes back on)
	if _live and get_viewport() != null:
		get_viewport().disable_3d = false


# ---------------------------------------------------------------- the paper

func _make_preview() -> Control:
	var path := preview_path(arena) if arena != "" else ""
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			var r := TextureRect.new()
			r.name = "Preview"
			r.texture = ImageTexture.create_from_image(img)
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			r.set_anchors_preset(Control.PRESET_FULL_RECT)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return r
	var p := Panel.new()   # warm graph paper
	p.name = "GraphPaper"
	p.add_theme_stylebox_override("panel", UiKit.paper("graph", 0, 0, Color(1.0, 0.95, 0.84)))
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_card() -> void:
	## Bottom left: a taped cream ruled index card.
	_card_box = Control.new()
	_card_box.name = "Card"
	_card_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.offset_left = 28
	_card_box.offset_top = -190
	_card_box.offset_right = 28 + 380
	_card_box.offset_bottom = -28
	_root.add_child(_card_box)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 22, 14))
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box.add_child(card)
	UiKit.tape(card, Vector2(0.9, 0.0), Vector2(86, 26), 10.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var holder := Control.new()   # (the cheese turns inside a fixed box, so nothing else moves)
	holder.custom_minimum_size = Vector2(36, 36)
	top.add_child(holder)
	_cheese = TextureRect.new()
	var art := "res://assets/ui/burrow_cheese.png"
	_cheese.texture = load(art) if ResourceLoader.exists(art) else Icons.tex("cheese")
	_cheese.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cheese.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cheese.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cheese.size = Vector2(34, 34)
	_cheese.pivot_offset = Vector2(17, 17)
	holder.add_child(_cheese)
	var title := UiKit.heading("Random Burrows", 26, UiKit.INK)
	title.name = "Title"
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var sub := UiKit.label("", 15, UiKit.INK_MUTED)
	sub.name = "Sub"
	col.add_child(sub)
	_stage_label = UiKit.label("Building Arena...", 17, UiKit.INK)
	_stage_label.name = "Stage"
	col.add_child(_stage_label)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 14)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UiKit.box(UiKit.KRAFT, UiKit.INK, 7, 2, 0))
	_bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.STICKY, UiKit.INK, 7, 2, 0))
	col.add_child(_bar)


func _build_note() -> void:
	## Bottom right: a slightly tilted yellow sticky note of tips.
	_note_box = Control.new()
	_note_box.name = "Note"
	_note_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_note_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.offset_left = -28 - 270
	_note_box.offset_top = -28 - 170
	_note_box.offset_right = -28
	_note_box.offset_bottom = -28
	_note_box.pivot_offset = Vector2(135, 85)
	_note_box.rotation_degrees = 3.0
	_root.add_child(_note_box)
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", UiKit.paper("sticky_curl", 18, 14))
	note.set_anchors_preset(Control.PRESET_FULL_RECT)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.add_child(note)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	note.add_child(col)
	col.add_child(_named(UiKit.heading("Tip!", 20, UiKit.INK), "NoteTitle"))
	_tip = UiKit.label("", 16, UiKit.INK)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(230, 0)
	_tip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_tip)


func _named(c: Control, n: String) -> Control:
	c.name = n
	return c


func _show_ways(settings: Dictionary) -> void:
	## A Cheese Race: the note is a list of the ways to score, with the tip under it.
	var col := _tip.get_parent() as VBoxContainer
	var old := col.get_node_or_null("Ways")
	if old != null:
		col.remove_child(old)
		old.queue_free()
	var ways := ScoreWays.list(settings, 15)
	var n := ways.get_child_count()
	var title := col.get_node("NoteTitle") as Label
	title.text = "Tip!" if n == 0 else ("%d ways to score" % n if n > 1 else "How to score")
	if n == 0:
		ways.free()
	else:
		col.add_child(ways)
		col.move_child(ways, 1)
	_tip.add_theme_color_override("font_color", UiKit.INK if n == 0 else UiKit.INK_MUTED)
	# (it grows up and to the left: the middle of the screen stays clear)
	_note_box.offset_left = -28 - (270 if n == 0 else WAYS_WIDTH)
	_note_box.offset_top = -28 - (170 if n == 0 else 128 + n * 26)
	_note_box.pivot_offset = Vector2(_note_box.offset_right - _note_box.offset_left, _note_box.offset_bottom - _note_box.offset_top) * 0.5
	_note_box.rotation_degrees = 3.0 if n == 0 else 1.5


func _show_tip() -> void:
	var t := String(TIPS[_tip_i])
	if t.contains("%s"):
		var key := Inputs.pad_name("comms_ping") if Inputs.glyph_mode() != "kbm" else Inputs.key_name("comms_ping")
		t = t % key
	_tip.text = t
	_tip.pivot_offset = Vector2(0, 12)
	_tip.scale.y = 0.2
