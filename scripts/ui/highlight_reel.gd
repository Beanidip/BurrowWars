class_name HighlightReel
extends Control
## The end-of-match highlight reel, over the results screen: for each award
## (Highlights.pick) a cardboard title card is stamped down with a pop of
## paper confetti, then a CLIP_S replay clip in the Ant Farm, framed on the
## player and centred on their best moment; it ends on the Pivotal Moment and
## a timelapse of the wrecked burrow. About 30 to 45 seconds. Any key, click
## or button skips it (the results screen is underneath, untouched).
##
## Sound hook: `stamped(id)` fires as each card lands, and STAMP_SOUND plays
## if res://assets/sfx/<STAMP_SOUND>.wav exists (no file is shipped yet: drop
## one in). CONFETTI_SOUND likewise for the confetti.

signal stamped(id: String)
signal finished

const CARD_S := 1.4
const HANDS_OFF := 0.8         # s before a press skips it
const CLIP_S := 3.6
const PIVOT_CLIP_S := 4.6
const LAPSE_S := 5.0
const STAMP_SOUND := "reel_stamp"
const CONFETTI_SOUND := "reel_confetti"
const CONFETTI_N := 36

var log: ReplayLog
var reel: Array = []
var farm: AntFarmView
var _i := -1
var _phase := ""                 # "card", "clip"
var _left := 0.0
var _clip_from := 0
var _clip_to := 0
var _clip_len := 1.0
var _card: PanelContainer
var _stamp: Label
var _who: Label
var _line: Label
var _caption: Label
var _count: Label
var _confetti: Array = []        # [pos, vel, rot, spin, colour, life]
var _done := false
var _age := 0.0                    # s on screen: a press left over from the match doesn't skip it
var _fx: Control                 # the confetti layer, over the card


static func play(parent: Control, p_log: ReplayLog, start_map: PackedByteArray) -> HighlightReel:
	## Build and start the reel; null when there's nothing to show.
	var items := Highlights.pick(p_log)
	if items.size() <= 1:
		return null   # (only the timelapse: not worth a reel)
	var h := HighlightReel.new()
	h.log = p_log
	h.reel = items
	parent.add_child(h)
	h.farm.setup(p_log, start_map)
	h._next()
	return h


static func total_seconds(items: Array) -> float:
	var t := 0.0
	for e: Dictionary in items:
		t += CARD_S + (LAPSE_S if e["id"] == "timelapse" else (PIVOT_CLIP_S if e["id"] == "pivotal" else CLIP_S))
	return t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mat := Panel.new()
	mat.add_theme_stylebox_override("panel", UiKit.paper("mat", 0, 0))
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	# the stage: the Ant Farm on a kraft board, a caption strip under it
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UiKit.paper("kraft", 12, 10))
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_left = 60
	board.offset_right = -60
	board.offset_top = 40
	board.offset_bottom = -96
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	farm = AntFarmView.new()
	board.add_child(farm)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UiKit.paper("card", 18, 6))
	cap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cap.custom_minimum_size = Vector2(760, 0)
	cap.offset_left = -380
	cap.offset_right = 380
	cap.offset_top = -86
	cap.offset_bottom = -40
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cap)
	_caption = UiKit.heading("", 18, UiKit.INK)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(_caption)
	# the skip note, bottom right; the count, top left
	_count = UiKit.label("Skip: any button", 14, UiKit.INK)
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", UiKit.paper("sticky", 10, 4))
	note.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	note.offset_left = -300
	note.offset_top = -36
	note.offset_right = -16
	note.offset_bottom = -8
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(_count)
	add_child(note)
	# the title card: cardboard, taped, a stamped title
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiKit.paper("kraft", 34, 18))
	_card.custom_minimum_size = Vector2(560, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.tape(_card, Vector2(0.5, 0.0), Vector2(110, 28), -3.0)
	add_child(_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	_card.add_child(cv)
	_stamp = UiKit.heading("", 40, UiKit.STICKER.darkened(0.1))
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_stamp)
	_who = UiKit.heading("", 30, UiKit.INK)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_who)
	_line = UiKit.label("", 18, UiKit.INK)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_line)
	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_confetti)
	add_child(_fx)


func _next() -> void:
	_i += 1
	if _i >= reel.size():
		_finish()
		return
	var e: Dictionary = reel[_i]
	_count.text = "Highlight %d of %d    Skip: any button" % [_i + 1, reel.size()]
	_stamp.text = String(e["title"])
	_who.text = String(e["name"])
	_who.add_theme_color_override("font_color", UiKit.team_ink(int(e["team"])) if int(e["team"]) >= 0 else UiKit.INK)
	_line.text = String(e["line"])
	_who.visible = _who.text != ""
	_caption.text = ("%s   %s   %s" % [e["title"], e["name"], e["line"]]) if String(e["name"]) != "" else "%s   %s" % [e["title"], e["line"]]
	# set the clip up behind the card, paused on its first frame
	if e["id"] == "timelapse":
		farm.focus_rat = -1
		farm.whole()
		_clip_from = 0
		_clip_to = log.duration_ms()
		_clip_len = LAPSE_S
	else:
		farm.focus_rat = int(e["rat"])
		_clip_from = int(e["t0"])
		_clip_to = maxi(int(e["t1"]), _clip_from + 1000)
		_clip_len = PIVOT_CLIP_S if e["id"] == "pivotal" else CLIP_S
		var p: Variant = log.pos_at(int(e["rat"]), int(e["at"])) if int(e["rat"]) >= 0 else null
		if p != null:
			farm.focus_on(p, 60.0)
		else:
			farm.whole()
	farm.seek(_clip_from)
	_phase = "card"
	_left = CARD_S
	_show_card()


func _show_card() -> void:
	## The card drops in: big and turned, then stamped flat with a little
	## overshoot (three beats: wind-up, hit, settle), and the confetti pops.
	_card.visible = true
	_card.reset_size()
	_card.pivot_offset = _card.size * 0.5
	_card.position = (size - _card.size) * 0.5 - Vector2(0, 30)
	_card.scale = Vector2(1.35, 1.35)
	_card.rotation = deg_to_rad(-9.0)
	_card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.1)
	tw.tween_property(_card, "scale", Vector2(0.96, 0.96), 0.16).set_ease(Tween.EASE_IN)
	tw.tween_property(_card, "rotation", deg_to_rad(-2.0), 0.16)
	tw.chain().tween_property(_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_land)


func _land() -> void:
	var id := String(reel[_i]["id"]) if _i >= 0 and _i < reel.size() else ""
	stamped.emit(id)
	_sound(STAMP_SOUND)
	_sound(CONFETTI_SOUND)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + _i
	var from := _card.position + _card.size * Vector2(0.5, 0.3)
	var cols := [UiKit.STICKY, UiKit.TEAM_TAG[0], UiKit.TEAM_TAG[1], UiKit.CREAM, UiKit.STAMP, UiKit.GOLD]
	_confetti.clear()
	for k in CONFETTI_N:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		_confetti.append([from + Vector2(rng.randf_range(-200, 200), 0), Vector2(cos(a), sin(a)) * rng.randf_range(160, 420),
			rng.randf() * TAU, rng.randf_range(-9, 9), cols[k % cols.size()], 1.0])


static func _sound(id: String) -> void:
	if ResourceLoader.exists(Sfx.DIR + id + ".wav"):
		Sfx.play(id)


func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	_left -= delta
	if _phase == "card" and _left <= 0.0:
		_phase = "clip"
		_left = _clip_len
		var tw := create_tween()
		tw.tween_property(_card, "position:y", size.y + 40.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(func() -> void: _card.visible = false)
	elif _phase == "clip":
		var f := clampf(1.0 - _left / _clip_len, 0.0, 1.0)
		farm.seek(int(lerpf(float(_clip_from), float(_clip_to), f)))
		if _left <= 0.0:
			_next()
	if not _confetti.is_empty():
		for c: Array in _confetti:
			c[1] = (c[1] as Vector2) + Vector2(0, 520.0) * delta
			c[1] = (c[1] as Vector2) * (1.0 - 1.6 * delta)
			c[0] = (c[0] as Vector2) + (c[1] as Vector2) * delta
			c[2] = float(c[2]) + float(c[3]) * delta
			c[5] = float(c[5]) - delta * 0.8
		_confetti = _confetti.filter(func(c: Array) -> bool: return float(c[5]) > 0.0)
		_fx.queue_redraw()


func _draw_confetti() -> void:
	## Little paper rectangles, turning as they fall (on top of everything).
	for c: Array in _confetti:
		var col: Color = c[4]
		col.a = clampf(float(c[5]) * 1.6, 0.0, 1.0)
		var r := float(c[2])
		var p: Vector2 = c[0]
		var w := Vector2(cos(r), sin(r)) * 7.0
		var h := Vector2(-sin(r), cos(r)) * 3.5 * maxf(absf(cos(r * 1.7)), 0.05)   # (edge on, still a sliver: no width at all is an error)
		var pts := PackedVector2Array([p - w - h, p + w - h, p + w + h, p - w + h])
		_fx.draw_colored_polygon(pts, col)


func _input(event: InputEvent) -> void:
	if _done or not is_visible_in_tree():
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		skip = true
	elif event is InputEventJoypadButton and event.pressed:
		skip = true
	elif event is InputEventMouseButton and event.pressed:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		if _age >= HANDS_OFF:
			_finish()


func is_done() -> bool:
	return _done


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)
