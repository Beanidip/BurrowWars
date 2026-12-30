class_name ResultsScreen
extends Control
## The end-of-match screen: who won, the score, and every rat standing in a
## line-up with its tallies underneath (cheese banked, mined and stolen,
## bonks, blocks, TNT, traps, scrap). The best at each one is picked out in
## gold, and the match's MVP gets a badge.
##
## Everyone can emote with the movement keys (or the left stick) while it is
## up; the emotes go over the network, so each player sees the others'. Bots
## join in.
##
## What happens next depends on who you are:
##  - offline: play again on a new map, the main menu, or quit;
##  - the host of an online game: the next game, back to the lobby, the main
##    menu (which ends it for everyone) or quit;
##  - a player on someone else's game: it waits for the host (or counts down
##    to a dedicated server's next round), and you can leave.

signal next_game           # a new map, straight in (offline or the host)
signal to_lobby            # the host: everyone back to the playground
signal to_editor           # a level editor test match: back to the map
signal leave               # back to the main menu
signal first_match         # Learn to Play done: straight into a ready-made first match against easy bots

const CARD_W := 142
const PIC := 120
const SIDE_BY_SIDE := 4      # teams this small stand side by side; bigger ones one above the other
const EMOTE_KEYS := {"move_forward": "cheer", "move_left": "dance", "move_right": "taunt", "move_back": "flop", "jump": "flip"}
const EMOTE_NAMES := {"cheer": "cheer", "dance": "dance", "taunt": "taunt", "flop": "flop", "flip": "flip"}

var m: Match
var me: Rat
var _cards: Dictionary = {}      # rat id -> {"rat", "pic", "values": {stat: Label}, "t"}
var _status: Label
var _hint: Label
var _first: Button
const HANDS_OFF := 800         # ms after it opens before Enter / A presses a button
var _open_t := Time.get_ticks_msec()
var _quit: Button
var _refresh_t := 0.0
var _scroll: ScrollContainer
var _my_card: Control
var _shown_sig := ""
var _extra: Label                 # the ending's sentence and anything unlocked this match
var _extra_sig := ""             # the tallies last drawn (they can arrive after the screen opens)
var _log: ReplayLog               # this match's replay (the authority's own; a player's arrives a moment after the end)
var _start_map := PackedByteArray()   # the map as the match began: the final one with every logged edit undone
var _replay_b: Button
var _reel: HighlightReel
var _opened_ms := 0
const REEL_LATE_MS := 20000       # a replay arriving later than this after the screen opened doesn't start the reel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var mat := Panel.new()   # (the teal cutting mat everything is laid out on)
	mat.add_theme_stylebox_override("panel", UiKit.paper("mat", 0, 0))
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	# the header: a cream index card taped to the mat
	var head_row := HBoxContainer.new()
	head_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head_row)
	var head_card := PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UiKit.paper("card", 34, 10))
	var story := m.beats.on and m.beats.whole and m.beats.story.size() > 1
	head_card.custom_minimum_size = Vector2(700 if story else 820, 0)
	UiKit.tape(head_card, Vector2(0.06, 0.08), Vector2(84, 26), -32.0)
	UiKit.tape(head_card, Vector2(0.94, 0.08), Vector2(84, 26), 32.0)
	if story:
		head_row.add_theme_constant_override("separation", 14)
		head_row.add_child(story_card(m))
	head_row.add_child(head_card)
	var top_v := VBoxContainer.new()
	top_v.add_theme_constant_override("separation", 2)
	head_card.add_child(top_v)
	if not m.best_delivery.is_empty():
		head_row.add_theme_constant_override("separation", 14)
		head_row.add_child(best_card(m.best_delivery))

	var team := maxi(m.winner, 0)
	var mm := m.menagerie.on
	var heading := "%s TEAM WINS!" % Match.TEAM_NAMES[team].to_upper()
	if mm:
		heading = "RATS WIN!" if m.winner == 0 else "THE BURROW HAS FALLEN - RATS LOSE"
	var title := UiKit.heading(heading, 40, (Color("a8327f") if m.winner == 0 else UiKit.STICKER.darkened(0.15)) if mm else UiKit.team_ink(team))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_v.add_child(title)
	var mine := me != null and me.team == m.winner
	var cheer := "The scrap heap is yours. Squeak with pride!" if m.scrap_race else "The golden cheese is yours. Squeak with pride!"
	if m.capture.on:
		cheer = "Both wheels, one pedestal. Squeak with pride!"
	if mm:
		mine = m.winner == 0
		cheer = "The colony held out against the machines. Squeak with pride!"
	var sub := UiKit.label(cheer if mine else ("Bonk thieves before they reach a nest!" if mm else "Out-burrowed this time. Dig faster, bonk harder!"), 17)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_v.add_child(sub)
	var line := "Blue %d  -  %d Red        Match time %d:%02d        Final scrap value x%.2f" % [
		m.shown_points(0), m.shown_points(1), int(m.time) / 60, int(m.time) % 60, m.multiplier()]
	if mm:
		line = "Nights survived %d        Machines scrapped %d        Cheese left %d        Match time %d:%02d" % [
			m.menagerie.nights_done, m.menagerie.killed, m.scores[0], int(m.time) / 60, int(m.time) % 60]
	elif m.capture.on:
		line = "CAPTURE THE CHEESE   Blue %d  -  %d Red wheels captured        Match time %d:%02d" % [
			m.shown_points(0), m.shown_points(1), int(m.time) / 60, int(m.time) % 60]
	elif m.scrap_race:
		line = "SCRAP RACE   Blue %d  -  %d Red scrap        Cheese banked %d - %d (scrap value x%.2f / x%.2f)        Match time %d:%02d" % [
			m.shown_points(0), m.shown_points(1), m.vault[0], m.vault[1], m.multiplier(0), m.multiplier(1), int(m.time) / 60, int(m.time) % 60]
	var score := UiKit.heading(line, 15, UiKit.AMBER)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a Scrap Race's takes two lines beside the cards)
	top_v.add_child(score)
	var how := UiKit.label(objective_line(), 16, UiKit.INK)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_v.add_child(how)
	_extra = UiKit.label("", 15, UiKit.STAMP.darkened(0.2))
	_extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (the tutorial's closing line is two lines long)
	_extra.visible = false
	top_v.add_child(_extra)
	_sync_extra()
	var part := my_part()
	if part != "":
		var pl := UiKit.label(part, 15, UiKit.STAMP.darkened(0.2))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_v.add_child(pl)

	# the line-up: cards pinned to a kraft board
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UiKit.paper("kraft", 22, 16))
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(board)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	board.add_child(bv)
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bv.add_child(sc)
	var biggest := 0
	for t in 2:
		biggest = maxi(biggest, sorted_team(m.rats, t).size())
	var teams: BoxContainer = HBoxContainer.new() if biggest <= SIDE_BY_SIDE else VBoxContainer.new()
	teams.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	teams.add_theme_constant_override("separation", 24 if teams is HBoxContainer else 10)
	sc.add_child(teams)
	for t: int in ([0] if mm else [team, 1 - team]):
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		teams.add_child(col)
		_team_row(col, t, m.winner == 0 if mm else t == team)

	_hint = UiKit.label("", 15, UiKit.INK)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_hint)
	_status = UiKit.heading("", 16, UiKit.INK)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_status)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_buttons(h)
	_refresh(true)
	_show_mine.call_deferred()
	_opened_ms = Time.get_ticks_msec()
	if MatchRecorder.recorded(m) or MatchRecorder.received_for(m):
		_have_replay.call_deferred(MatchRecorder.last)
	else:
		MatchRecorder.replay_ready.connect(_on_replay_ready)


func _on_replay_ready(log: ReplayLog) -> void:
	if m != null and m.replica and _log == null:
		_have_replay(log)


func _have_replay(log: ReplayLog) -> void:
	## This match's replay is here: the Ant Farm button wakes up and the
	## highlight reel plays (once, and only if the screen just opened).
	if _log != null or log == null or not is_inside_tree():
		return
	_log = log
	_start_map = m.world.data.duplicate()
	log.undo_all(_start_map)
	if _replay_b != null:
		_replay_b.disabled = false
	if Time.get_ticks_msec() - _opened_ms <= REEL_LATE_MS:
		_reel = HighlightReel.play(self, log, _start_map.duplicate())
		if _reel != null:
			_reel.finished.connect(_after_overlay)


func open_replay() -> void:
	if _log == null:
		return
	var s := ReplayScreen.open(self, _log, _start_map.duplicate())
	s.closed.connect(_after_overlay)


func _overlay_open() -> bool:
	## The highlight reel or the Ant Farm is up: the keys are theirs.
	for c in get_children():
		if c is HighlightReel and (c as HighlightReel).is_done():
			continue   # (fading out)
		if (c is HighlightReel or c is ReplayScreen) and not c.is_queued_for_deletion():
			return true
	return false


func _after_overlay() -> void:
	_open_t = Time.get_ticks_msec()   # (the press that skipped the reel isn't one on the button under it)
	if Inputs.pad_active and _first != null and is_inside_tree():
		_first.grab_focus()


static func story_card(p_m: Match) -> Control:
	## HOW IT WENT: a taped index card with both scores over the match (ScoreStory).
	var sketch := ScoreStory.new()
	sketch.story = p_m.beats.story
	sketch.length = p_m.time
	sketch.goal = p_m.goal
	var card := _side_card("HOW IT WENT", sketch, ScoreStory.line(p_m.beats.story, p_m.time, p_m.winner))
	card.name = "Story"
	return card


static func best_line(d: Dictionary) -> String:
	## "Squeakers' delivery: 4 gizmos, 48 m, +18 scrap"
	var who := String(d.get("who", ""))
	var head := "Your delivery" if who == "You" else ("%s's delivery" % who) if who != "" else "%s Team's delivery" % Match.TEAM_NAMES[clampi(int(d.get("team", 0)), 0, 1)]
	return "%s: %d gizmo%s, %d\u00a0m, +%d\u00a0scrap" % [head, int(d["gizmos"]), "" if int(d["gizmos"]) == 1 else "s", int(d["dist"]), int(d["scrap"])]


static func best_card(d: Dictionary) -> Control:
	## BEST DELIVERY: a taped index card with the match's best Cheese Express
	## run sketched top-down in rainbow chalk (DeliverySketch) and one line.
	var sketch := DeliverySketch.new()
	sketch.path = d["path"]
	sketch.team = int(d.get("team", 0))
	return _side_card("BEST DELIVERY", sketch, best_line(d))


static func _side_card(heading: String, sketch: Control, text: String) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper("card", 10, 8))
	card.custom_minimum_size = Vector2(240, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.tape(card, Vector2(0.5, 0.02), Vector2(70, 22), 4.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var title := UiKit.heading(heading, 16, UiKit.STAMP.darkened(0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	sketch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(sketch)
	var line := UiKit.label(text, 13, UiKit.INK)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(220, 0)
	v.add_child(line)
	return card


func extra_line() -> String:
	## Why it ended (an admin, the Menagerie's last word) and what was
	## unlocked - things a toast would have said under this screen.
	var bits: Array[String] = []
	if tutorial():
		bits.append(TutorialGuide.DONE_LINE)   # (the tutorial's last word: the first match button is first below)
	if m.end_note != "":
		bits.append(m.end_note)
	if m.night_note != "":
		bits.append(m.night_note)
	if not m.unlocked.is_empty():
		bits.append("Unlocked: " + ", ".join(m.unlocked))
	if m.starter_note != "":
		bits.append(m.starter_note)
	if m.record_note != "":
		bits.append(m.record_note)
	return "   ".join(bits)


func _sync_extra() -> void:
	var text := extra_line()   # (the unlocks are recorded as the screen opens, so it's checked again)
	if text != _extra_sig:
		_extra_sig = text
		_extra.text = text
		_extra.visible = text != ""


func _new_map() -> String:
	return "" if String(m.settings.get("map_file", "")) != "" or Arenas.has(String(m.settings.get("arena", ""))) else " (new map)"


func objective_line() -> String:
	## How the match was won, in the mode's own terms.
	var team := maxi(m.winner, 0)
	if m.menagerie.on:
		return "Survived %d night%s with the vault" % [m.menagerie.nights_done, "" if m.menagerie.nights_done == 1 else "s"] if m.winner == 0 \
			else "The machines emptied the vault on night %d" % maxi(1, m.menagerie.day)
	if m.shown_points(team) < m.goal:   # (an admin called it)
		return "%s was ahead, %d to %d" % [Match.TEAM_NAMES[team], m.shown_points(team), m.shown_points(1 - team)]
	if m.scrap_race:
		return "%s banked %d scrap first (goal %d)" % [Match.TEAM_NAMES[team], m.shown_points(team), m.goal]
	if m.capture.on:
		return "%s captured the enemy wheel %d time%s first (goal %d)" % [Match.TEAM_NAMES[team], m.shown_points(team), "" if m.shown_points(team) == 1 else "s", m.goal]
	return "%s banked %d cheese first (goal %d)" % [Match.TEAM_NAMES[team], m.shown_points(team), m.goal]


func my_part() -> String:
	## Your own contribution, in one line.
	if me == null:
		return ""
	var bits: Array[String] = []
	var keys: Array = ["machines", "scrap", "bonks"] if m.menagerie.on else (["scrapbank", "banked", "bonks", "blocks"] if m.scrap_race else ["banked", "mined", "bonks", "blocks"])
	if m.capture.on:
		keys = ["captures", "returns", "bonks", "blocks"]
	for k: String in keys:
		var n := int(me.stats.get(k, 0))
		if n > 0:
			bits.append("%s %d" % [String(Match.STAT_NAMES[k]), n])
	return "Your part:  " + ("   ".join(bits) if not bits.is_empty() else "warming up for the next one")


func _show_mine() -> void:
	## A big game's line-up scrolls: start with your own card in view.
	await get_tree().process_frame
	if is_instance_valid(_my_card) and is_instance_valid(_scroll) and _scroll.get_child_count() > 0:
		# (its top in view, with its team's heading: a tall card shows its rat, not just its numbers)
		var content := _scroll.get_child(0) as Control
		var top := _my_card.global_position.y - content.global_position.y
		_scroll.scroll_vertical = maxi(0, int(top) - 34)


func host_role() -> String:
	## "offline", "host" or "client": who decides what comes next.
	if m.replica:
		return "client"
	return "host" if m.networked else "offline"


## Learn to Play's first button: a ready-made first match (MainMenu.first_match_settings).
const FIRST_MATCH := "Play your first match"


func tutorial() -> bool:
	## Learn to Play: its last line is said here, and the way on is the menu.
	return bool(m.settings.get("tutorial", false)) and host_role() == "offline"


func _buttons(h: HBoxContainer) -> void:
	if tutorial():
		_first = UiKit.stamp(UiKit.deeper(UiKit.button(FIRST_MATCH, func() -> void: first_match.emit(), Vector2(300, 56))), 21)
		_first.tooltip_text = "Cheese Race on Starter Island, 2 vs 2 with Relaxed bots, first to 5"
		h.add_child(_first)
		h.add_child(_kraft(UiKit.button("Main menu", func() -> void: leave.emit(), Vector2(180, 48))))
		h.add_child(_kraft(UiKit.button("Learn to Play again", func() -> void: next_game.emit(), Vector2(240, 48))))
		if not OS.has_feature("web"):
			_quit = UiKit.sticker(UiKit.button("Quit game", _quit_pressed, Vector2(150, 48)))
			h.add_child(_quit)
		return
	match host_role():
		"offline":
			_first = UiKit.stamp(UiKit.deeper(UiKit.button("Play again" + _new_map(), func() -> void: next_game.emit(), Vector2(290, 56))), 21)
			h.add_child(_first)
			if m.settings.has("editor"):
				h.add_child(_kraft(UiKit.deeper(UiKit.button("Back to the editor", func() -> void: to_editor.emit(), Vector2(220, 48)))))
			h.add_child(_kraft(UiKit.button("Main menu", func() -> void: leave.emit(), Vector2(180, 48))))
		"host":
			_first = UiKit.stamp(UiKit.deeper(UiKit.button("Next game" + _new_map(), func() -> void: next_game.emit(), Vector2(290, 56))), 21)
			h.add_child(_first)
			h.add_child(_kraft(UiKit.button("Back to the lobby", func() -> void: to_lobby.emit(), Vector2(220, 48))))
			h.add_child(_kraft(UiKit.button("Main menu (ends the game)", func() -> void: leave.emit(), Vector2(260, 48))))
		_:
			_first = _kraft(UiKit.button("Leave to the menu", func() -> void: leave.emit(), Vector2(220, 48)))
			h.add_child(_first)
	_replay_b = _kraft(UiKit.deeper(UiKit.button("Ant Farm replay", open_replay, Vector2(200, 48))))
	_replay_b.disabled = _log == null
	_replay_b.tooltip_text = "The whole match side-on, like an ant farm"
	h.add_child(_replay_b)
	if not OS.has_feature("web"):
		_quit = UiKit.sticker(UiKit.button("Quit game", _quit_pressed, Vector2(150, 48)))
		h.add_child(_quit)


static func _kraft(b: Button) -> Button:
	## A secondary action on the mat: a plain kraft card.
	var tint := Color(1.06, 1.05, 1.02)
	UiKit._set_styles(b, UiKit.paper("btn_kraft", 16, 8), UiKit.paper("btn_kraft", 16, 8, tint), UiKit.paper("btn_kraft", 16, 8, Color(0.9, 0.88, 0.84)))
	UiKit._text_color(b, UiKit.INK)
	b.add_theme_font_override("font", UiKit.display_font())
	b.add_theme_font_size_override("font_size", 19)
	return b


func _quit_pressed() -> void:
	## Asks once: the first press arms it, the second quits to the desktop.
	if _quit.text != "Really quit?":
		_quit.text = "Really quit?"
		return
	get_tree().paused = false
	get_tree().quit()


func first_button() -> Button:
	return _first


# ---------------------------------------------------------------- line-up

static func sorted_team(rats: Array[Rat], team: int) -> Array[Rat]:
	## A team's rats, best haul first.
	var out: Array[Rat] = []
	for r in rats:
		if r.team == team:
			out.append(r)
	out.sort_custom(func(a: Rat, b: Rat) -> bool: return mvp_score(a) > mvp_score(b))
	return out


static func mvp_score(r: Rat) -> int:
	var s := r.stats
	return int(s.get("scrapbank", 0)) / 5 + int(s.get("banked", 0)) * 10 + int(s.get("stolen", 0)) * 6 + int(s.get("mined", 0)) * 4 \
		+ int(s.get("machines", 0)) * 3 + int(s.get("bonks", 0)) * 2 + int(s.get("saves", 0)) * 5 + int(s.get("tnt", 0)) + int(s.get("traps", 0)) + int(s.get("blocks", 0)) / 20 \
		+ int(s.get("captures", 0)) * 20 + int(s.get("returns", 0)) * 5   # (Capture the Cheese)


static func mvp(rats: Array[Rat], team: int) -> Rat:
	## The winning team's standout (null if nobody did anything).
	var best: Rat = null
	for r in rats:
		if r.team == team and mvp_score(r) > 0 and (best == null or mvp_score(r) > mvp_score(best)):
			best = r
	return best


static func leaders(rats: Array[Rat]) -> Dictionary:
	## stat -> the top value anyone reached (0 when nobody did it).
	var out := {}
	for k: String in Match.STATS:
		var top := 0
		for r in rats:
			top = maxi(top, int(r.stats.get(k, 0)))
		out[k] = top
	return out


func _team_row(parent: VBoxContainer, team: int, winners: bool) -> void:
	var head := UiKit.heading("%s  -  %s" % ["THE COLONY" if m.menagerie.on else Match.TEAM_NAMES[team].to_upper(), "WINNERS" if winners else "Better luck next time"],
		20 if winners else 17, UiKit.team_ink(team))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(head)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(flow)
	for r in sorted_team(m.rats, team):
		flow.add_child(_card(r, winners))


func _card(r: Rat, winners: bool) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_W, 0)
	# a manila card (yours a cream one) with the team's coloured flag on top
	card.add_theme_stylebox_override("panel", UiKit.paper("card" if r == me else "manila", 8, 10))
	UiKit.deco(card, "flag_%s.png" % ("blue" if r.team == 0 else "red"), Vector2(0.0, 0.0), Vector2(36, 16), 0.0, Vector2(26, 4))
	if r == me:
		_my_card = card
		UiKit.tape(card, Vector2(0.5, 0.0), Vector2(70, 22), 3.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	card.add_child(v)
	var badge := UiKit.heading("", 14, UiKit.AMBER)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(badge)
	# the rat itself, big, facing you
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(CARD_W - 12, PIC - 14 + (12 if r.hat != "" else 0))   # (the art has space above the ears; a hat needs some)
	stage.clip_contents = false
	v.add_child(stage)
	var pic := TextureRect.new()
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size = Vector2(PIC, PIC * RatSprite.CELL_H / RatSprite.CELL)   # (frames have room for a hat on top)
	pic.pivot_offset = pic.size * 0.5
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pic)
	var name_l := UiKit.heading(r.display_name, 16, UiKit.team_ink(r.team))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)
	var sub := "%s%s" % [r.cls.get("name", r.class_id), "  (you)" if r == me else ("  (bot)" if r.is_bot else "")]
	var cls_l := UiKit.label(sub, 12, UiKit.INK_MUTED)
	cls_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cls_l)
	# the ribbon, if any (a little rosette of folded paper)
	var rib := PanelContainer.new()
	rib.add_theme_stylebox_override("panel", UiKit.paper("sticker", 8, 4))
	rib.visible = false
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 0)
	rib.add_child(rv)
	var rib_t := UiKit.heading("", 14, UiKit.ON_STICKER)
	rib_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rib_t)
	var rib_b := UiKit.label("", 12, UiKit.ON_STICKER)
	rib_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rib_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(rib_b)
	v.add_child(rib)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	var values := {}
	for k: String in Match.STATS:
		if Match.HIDDEN_STATS.has(k):
			continue
		if Match.SCRAP_RACE_ONLY.has(k) and not m.scrap_race:
			continue
		if Match.MENAGERIE_ONLY.has(k) and not m.menagerie.on:
			continue
		if (Match.CAPTURE_ONLY.has(k) and not m.capture.on) or (Match.NOT_IN_CAPTURE.has(k) and m.capture.on):
			continue
		var n := UiKit.label(String(Match.STAT_NAMES[k]), 12, UiKit.INK_MUTED)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(n)
		var val := UiKit.label("0", 13, UiKit.INK)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(val)
		values[k] = val
	_cards[r.id] = {"rat": r, "pic": pic, "stage": stage, "values": values, "badge": badge, "ribbon": rib, "ribbon_title": rib_t, "ribbon_blurb": rib_b, "winners": winners, "t": randf() * 3.0}
	return card


func _refresh(force := false) -> void:
	## Redraw the tallies (an online player may get them a moment after the
	## win) and the leaders in gold.
	var sig := ""
	for r in m.rats:
		sig += "%d:%s:%s|" % [r.id, str(r.stats), String(m.ribbons.get(r.id, ""))]
	if sig == _shown_sig and not force:
		return
	_shown_sig = sig
	var top := leaders(m.rats)
	var best := mvp(m.rats, m.winner)
	for id: int in _cards:
		var c: Dictionary = _cards[id]
		if not is_instance_valid(c["rat"]):
			continue   # (a player who left: their rat is gone)
		var r: Rat = c["rat"]
		for k: String in Match.STATS:
			if not (c["values"] as Dictionary).has(k):
				continue
			var n := int(r.stats.get(k, 0))
			var l: Label = c["values"][k]
			l.text = str(n)
			var lead := n > 0 and n == int(top[k]) and k != "bonked"
			l.add_theme_color_override("font_color", UiKit.AMBER if lead else (UiKit.INK if n > 0 else UiKit.INK_MUTED))
		(c["badge"] as Label).text = "MVP" if r == best else ("" if r != me else "YOU")
		var rid := String(m.ribbons.get(r.id, ""))
		(c["ribbon"] as Control).visible = rid != ""
		(c["ribbon_title"] as Label).text = Ribbons.title(rid)
		(c["ribbon_blurb"] as Label).text = Ribbons.blurb(rid, r)


# ---------------------------------------------------------------- emotes

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _overlay_open():
		return
	if Time.get_ticks_msec() - _open_t < HANDS_OFF and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()   # (still jumping as the match ended: not a press on "Leave")
		return
	if me == null:
		return
	var kind := emote_for(event)
	if kind == "":
		return
	get_viewport().set_input_as_handled()   # (so the stick or Space doesn't also move the button focus or press one)
	m.emote(me, kind)


static func emote_for(event: InputEvent) -> String:
	## Which emote an input asks for: the movement keys and the left stick,
	## jump (Space) on a keyboard, and Y on a gamepad. "" for anything else.
	if event is InputEventKey and (event.echo or not event.pressed):
		return ""
	if event is InputEventMouse or Inputs.is_trigger_motion(event):
		return ""
	if event is InputEventJoypadButton:   # (Y itself, as the hint says, wherever Remap all put things: A must go on pressing the buttons)
		return "flip" if event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y else ""
	for action: String in EMOTE_KEYS:
		if event.is_action_pressed(action):
			return EMOTE_KEYS[action]
	return ""


func _process(delta: float) -> void:
	if GameSession.current != null and GameSession.current.m != m:
		return   # (the next round is up: this one is on its way out)
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.25
		_refresh()
		_sync_extra()
		_status.text = status_text()
		_hint.text = emote_hint()
	for id: int in _cards:
		_animate(_cards[id], delta)
	# a controller scrolls the line-up with the right stick (the left one emotes)
	var look := Input.get_axis("look_up", "look_down")
	if absf(look) > 0.2 and _scroll != null:
		_scroll.scroll_vertical += int(look * 900.0 * delta)


func status_text() -> String:
	match host_role():
		"host":
			return "You're the host: start the next game, or take everyone back to the lobby."
		"client":
			if m.next_in >= 0.0:
				return "Next round in %d s" % ceili(m.next_in)
			return "Waiting for the host to start the next game..."
	return ""


func emote_hint() -> String:
	if Inputs.using_pad:
		return "Emote: push the left stick any way, %s to flip" % Inputs.button_name(JOY_BUTTON_Y)
	return "Emote:  %s cheer   %s dance   %s taunt   %s flop   %s flip" % [
		Inputs.key_name("move_forward"), Inputs.key_name("move_left"), Inputs.key_name("move_right"),
		Inputs.key_name("move_back"), Inputs.key_name("jump")]


func _animate(c: Dictionary, delta: float) -> void:
	## The rat on its card: idle (winners bounce), or the emote it is playing.
	if not is_instance_valid(c["rat"]):
		return
	var r: Rat = c["rat"]
	c["t"] = float(c["t"]) + delta
	var t := float(c["t"])
	var pic: TextureRect = c["pic"]
	var stage: Control = c["stage"]
	var anim := "idle"
	var off := Vector2.ZERO
	var spin := 0.0
	var flip := false
	var squash := Vector2.ONE
	if r.emote_t > 0.0:
		var e := Match.EMOTE_TIME - r.emote_t   # seconds into it
		match r.emote:
			"cheer":
				anim = "jump"
				off.y = -absf(sin(e * 8.0)) * 20.0
			"dance":
				anim = "run"
				flip = int(e / 0.2) % 2 == 1
				off.x = sin(e * 10.0) * 9.0
			"taunt":
				anim = "attack"
				squash = Vector2.ONE * (1.0 + 0.1 * absf(sin(e * 9.0)))
			"flop":
				anim = "down"
			"flip":
				anim = "jump"
				var k := clampf(e / 0.7, 0.0, 1.0)
				spin = k * TAU
				off.y = -sin(k * PI) * 30.0
	elif bool(c["winners"]):
		anim = "idle"
		off.y = -absf(sin(t * 3.0)) * 5.0
	var frames := int(RatSprite.FRAMES[anim])
	var frame := int(t * float(RatSprite.FPS[anim])) % frames
	if anim == "down" and r.emote_t > 0.0:
		frame = mini(int((Match.EMOTE_TIME - r.emote_t) * float(RatSprite.FPS[anim])), frames - 1)   # flop over and stay down
	var tex := RatSprite._frame(r.class_id, r.team, anim, frame, "front", r.hat, r.stock)
	var side := tex == null
	if side:
		tex = RatSprite._frame(r.class_id, r.team, anim, frame, "side", r.hat, r.stock)
	pic.texture = tex
	pic.flip_h = flip
	pic.rotation = spin
	pic.scale = squash
	var room := float(Hats.ROOM) * PIC / RatSprite.CELL
	pic.position = Vector2((stage.size.x - PIC) * 0.5, stage.size.y - (PIC - 14) - 16.0 - room) + off
