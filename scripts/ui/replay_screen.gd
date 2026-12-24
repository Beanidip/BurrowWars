class_name ReplayScreen
extends Control
## The Ant Farm replay: a match from its ReplayLog, the whole burrow side-on
## (AntFarmView) on a kraft board, with play / pause, 1x / 4x / 16x, a scrub
## bar and a Timelapse button (the whole match in TIMELAPSE_S seconds).
## Opened from the results screen (the match just played) and from
## Achievements > Ant Farm Replays (saved ones: the map is rebuilt from the
## seed). Keyboard, mouse and controller alike; laid out for 1280 x 720 and
## the Steam Deck's 1280 x 800, text 12 px and up.
##
## Keys: Space play / pause, Left / Right 10 s, T timelapse, Esc back.
## Pad:  X play / pause, LB / RB 10 s, Y timelapse, B back; the D-pad moves
## between the buttons and A presses.

signal closed

const SPEEDS := [1.0, 4.0, 16.0]
const TIMELAPSE_S := 30.0
const SKIP_MS := 10000

var log: ReplayLog
var farm: AntFarmView
var playing := false
var speed := 1.0
var timelapse := false
var _under: Dictionary = {}        # what it covers -> how it took the focus before
var _focus_was: Variant = null     # the button it was opened with
var _t := 0.0                      # ms, as a float (so slow speeds still move)
var _slider: HSlider
var _clock: Label
var _score: Label
var _play_b: Button
var _speed_b: Array[Button] = []
var _lapse_b: Button
var _scores := PackedInt32Array()  # [ms, blue, red] per score change
var _sub: Label


static func open(parent: Node, p_log: ReplayLog, start_map: PackedByteArray) -> ReplayScreen:
	var s := ReplayScreen.new()
	s.log = p_log
	parent.add_child(s)
	s.farm.setup(p_log, start_map)
	s.farm.seek(0)
	s._slider.max_value = maxi(1, p_log.duration_ms())
	s._refresh()
	s._cover(parent)
	if Inputs.pad_active:
		s._play_b.grab_focus()
	return s


func _cover(parent: Node) -> void:
	## Nothing under the replay keeps or takes the focus: the arrows scrub,
	## and Enter never presses a button nobody can see.
	_focus_was = get_viewport().gui_get_focus_owner()
	get_viewport().gui_release_focus()
	for c in parent.get_children():
		if c is Control and c != self:
			_under[c] = (c as Control).focus_behavior_recursive
			(c as Control).focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED


func _uncover() -> void:
	for c: Variant in _under:
		if is_instance_valid(c):
			(c as Control).focus_behavior_recursive = _under[c]
	_under.clear()
	if _focus_was != null and is_instance_valid(_focus_was) and (_focus_was as Control).is_visible_in_tree():
		(_focus_was as Control).grab_focus()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mat := Panel.new()
	mat.add_theme_stylebox_override("panel", UiKit.paper("mat", 0, 0))
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16 if side != "left" and side != "right" else 24)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	# the label on the jar
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", UiKit.paper("card", 22, 6))
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	head.custom_minimum_size = Vector2(620, 0)
	UiKit.tape(head, Vector2(0.08, 0.1), Vector2(70, 22), -24.0)
	UiKit.tape(head, Vector2(0.92, 0.1), Vector2(70, 22), 24.0)
	v.add_child(head)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	var title := UiKit.heading("ANT FARM REPLAY", 28, UiKit.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(title)
	_sub = UiKit.label("", 14, UiKit.INK_MUTED)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(_sub)
	# the glass case: kraft board, the cutaway inside
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UiKit.paper("kraft", 14, 12))
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(board)
	farm = AntFarmView.new()
	farm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	farm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_child(farm)
	# the controls: a cream strip with the scrub bar on top
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiKit.paper("card", 16, 8))
	v.add_child(strip)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	strip.add_child(sv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	sv.add_child(top)
	_clock = UiKit.heading("0:00 / 0:00", 16, UiKit.INK)
	_clock.custom_minimum_size = Vector2(132, 0)
	top.add_child(_clock)
	_slider = HSlider.new()
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.step = 100.0
	_slider.custom_minimum_size = Vector2(0, 26)
	_slider.value_changed.connect(_on_scrub)
	top.add_child(_slider)
	_score = UiKit.heading("", 16, UiKit.INK)
	_score.custom_minimum_size = Vector2(150, 0)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_score)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	sv.add_child(row)
	row.add_child(UiKit.button("-10 s", func() -> void: _jump(-SKIP_MS), Vector2(84, 40)))
	_play_b = UiKit.primary(UiKit.button("Play", toggle_play, Vector2(130, 40)), 18)
	row.add_child(_play_b)
	row.add_child(UiKit.button("+10 s", func() -> void: _jump(SKIP_MS), Vector2(84, 40)))
	for s: float in SPEEDS:
		var b := UiKit.button("%dx" % int(s), set_speed.bind(s), Vector2(64, 40))
		b.toggle_mode = true
		_speed_b.append(b)
		row.add_child(b)
	_lapse_b = UiKit.button("Timelapse", start_timelapse, Vector2(150, 40))
	row.add_child(_lapse_b)
	row.add_child(UiKit.button("Whole burrow", func() -> void: farm.whole(), Vector2(150, 40)))
	row.add_child(ResultsScreen._kraft(UiKit.button("Back", close, Vector2(110, 40))))
	var hint := UiKit.label(_hint_text(), 13, UiKit.INK_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(hint)
	set_speed(1.0)


func _hint_text() -> String:
	if Inputs.using_pad:
		return "X play / pause    LB / RB  10 s    Y timelapse    B back"
	return "Space play / pause    Left / Right  10 s    T timelapse    Esc back"


func _refresh() -> void:
	if log == null:
		return
	_scores = PackedInt32Array()
	for r: Array in log.rows(ReplayLog.K_SCORE):
		_scores.append_array([int(r[0]), int(r[1]), int(r[2])])
	var sc := log.final_scores()
	var winner := int(log.meta.get("winner", -1))
	_sub.text = "%s on seed %d    %s    final Blue %d - %d Red%s" % [
		ServerList.MODES.get(String(log.meta.get("mode", "race")), String(log.meta.get("mode", "race"))),
		int(log.meta.get("seed", 0)), ReplayLog.when(String(log.meta.get("started", ""))),
		sc.x, sc.y,
		("    %s won" % Match.TEAM_NAMES[winner]) if winner == 0 or winner == 1 else ""]
	_show_time()


func score_at(ms: int) -> Vector2i:
	var out := Vector2i.ZERO
	for i in range(0, _scores.size(), 3):
		if _scores[i] > ms:
			break
		out = Vector2i(_scores[i + 1], _scores[i + 2])
	return log.shown_scores(out.x, out.y) if log != null else out


func _show_time() -> void:
	var d := log.duration_ms() if log != null else 0
	var t := farm.at_ms
	_clock.text = "%d:%02d / %d:%02d" % [t / 60000, (t / 1000) % 60, d / 60000, (d / 1000) % 60]
	var s := score_at(t)
	_score.text = "Blue %d - %d Red" % [s.x, s.y]


# ---------------------------------------------------------------- controls

func toggle_play() -> void:
	if log == null:
		return
	if not playing and farm.at_ms >= log.duration_ms():
		_t = 0.0
		farm.seek(0)
	playing = not playing
	if not playing:
		timelapse = false
	_play_b.text = "Pause" if playing else "Play"


func set_speed(s: float) -> void:
	speed = s
	timelapse = false
	for i in _speed_b.size():
		_speed_b[i].set_pressed_no_signal(is_equal_approx(SPEEDS[i], s))


func start_timelapse() -> void:
	## The whole match in about TIMELAPSE_S seconds, from the start, the whole burrow in view.
	if log == null:
		return
	_t = 0.0
	farm.seek(0)
	farm.whole()
	speed = maxf(1.0, float(log.duration_ms()) / (TIMELAPSE_S * 1000.0))
	timelapse = true
	for b in _speed_b:
		b.set_pressed_no_signal(false)
	playing = true
	_play_b.text = "Pause"


func _jump(ms: int) -> void:
	_t = clampf(_t + ms, 0.0, float(log.duration_ms()))
	farm.seek(int(_t))
	_slider.set_value_no_signal(_t)
	_show_time()


func _on_scrub(v: float) -> void:
	_t = v
	farm.seek(int(v))
	_show_time()


func close() -> void:
	_uncover()
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	if not playing or log == null:
		return
	_t += delta * 1000.0 * speed
	if _t >= float(log.duration_ms()):
		_t = float(log.duration_ms())
		playing = false
		timelapse = false
		_play_b.text = "Play"
	farm.seek(int(_t))
	_slider.set_value_no_signal(_t)
	_show_time()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and not event.pressed:
		get_viewport().gui_release_focus.call_deferred()   # (a click doesn't take the arrow keys away from the scrub)
	if UiKit.is_pad_nav(event) and get_viewport().gui_get_focus_owner() == null:
		_play_b.grab_focus()   # (a controller after the mouse: somewhere to start from)
		get_viewport().set_input_as_handled()
		return
	var done := true
	if event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_X: toggle_play()
			JOY_BUTTON_Y: start_timelapse()
			JOY_BUTTON_LEFT_SHOULDER: _jump(-SKIP_MS)
			JOY_BUTTON_RIGHT_SHOULDER: _jump(SKIP_MS)
			JOY_BUTTON_B: close()
			_: done = false
	elif event is InputEventKey and event.pressed and not event.echo:
		var focus := get_viewport().gui_get_focus_owner()
		match (event as InputEventKey).keycode:
			KEY_SPACE: toggle_play()
			KEY_T: start_timelapse()
			KEY_ESCAPE: close()
			KEY_LEFT, KEY_COMMA:
				if focus != null and event.keycode == KEY_LEFT:
					done = false   # (arrows move between the buttons once one is selected)
				else:
					_jump(-SKIP_MS)
			KEY_RIGHT, KEY_PERIOD:
				if focus != null and event.keycode == KEY_RIGHT:
					done = false
				else:
					_jump(SKIP_MS)
			_: done = false
	else:
		done = false
	if done:
		get_viewport().set_input_as_handled()
