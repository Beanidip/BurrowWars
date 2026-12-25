class_name ScoreStory
extends Control
## The Results screen's "How it went": both teams' scores over the match, in
## their own ink on graph paper, up to the goal. The gap between them is tinted
## for whoever was ahead, so a comeback shows at a glance. One still drawing.

const PAD_L := 10.0
const PAD_R := 10.0
const PAD_T := 10.0
const PAD_B := 20.0        # (the times go under it)

var story: Array = []       # [seconds, blue, red] at every change (MatchBeats.story)
var length := 1.0           # seconds the match lasted
var goal := 8


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(210, 150)


static func steps(p_story: Array, p_length: float) -> Array:
	## The story as spans of unchanged score: [from, to, blue, red].
	var out: Array = []
	var a := 0
	var b := 0
	var t := 0.0
	for s: Array in p_story:
		var at := clampf(float(s[0]), t, maxf(t, p_length))
		if at > t:
			out.append([t, at, a, b])
		t = at
		a = int(s[1])
		b = int(s[2])
	out.append([t, maxf(t, p_length), a, b])   # (the winning bank: a last span, mostly of no length)
	return out


static func lead_times(p_story: Array, p_length: float) -> Array:
	## [seconds blue was ahead, seconds red was, times the lead changed hands]
	var out: Array = [0.0, 0.0, 0]
	var ahead := -1
	for s: Array in steps(p_story, p_length):
		var now := -1 if int(s[2]) == int(s[3]) else (0 if int(s[2]) > int(s[3]) else 1)
		if now < 0:
			continue
		out[now] = float(out[now]) + float(s[1]) - float(s[0])
		if ahead >= 0 and now != ahead:
			out[2] = int(out[2]) + 1
		ahead = now
	return out


static func line(p_story: Array, p_length: float, winner: int) -> String:
	## One line under the drawing: "Blue led for 3:20. The lead changed 2 times."
	var l := lead_times(p_story, p_length)
	var team: String = Match.TEAM_NAMES[clampi(winner, 0, 1)]
	var n := int(l[2])
	if n == 0:
		return "%s led from the first point." % team if float(l[1 - clampi(winner, 0, 1)]) <= 0.0 else "%s came from behind at the very end." % team
	var secs := int(l[clampi(winner, 0, 1)])
	if secs < 1:
		return "%s came from behind at the very end." % team
	return "%s led for %d:%02d. The lead changed %s." % [team, secs / 60, secs % 60, "once" if n == 1 else ("twice" if n == 2 else "%d times" % n)]


func _at(t: float, score: float, top: float) -> Vector2:
	var inner := size - Vector2(PAD_L + PAD_R, PAD_T + PAD_B)
	return Vector2(PAD_L + inner.x * clampf(t / maxf(length, 0.1), 0.0, 1.0), PAD_T + inner.y * (1.0 - clampf(score / top, 0.0, 1.0)))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.CREAM)
	var top := float(maxi(goal, 1))
	var spans := steps(story, length)
	var grid := Color(UiKit.INK, 0.08)
	var minutes := int(length / 60.0)
	var every := maxi(1, ceili(minutes / 8.0))
	for k in range(0, minutes + 1, every):   # (a line a minute; fewer in a long match)
		draw_line(_at(k * 60.0, 0, top), _at(k * 60.0, top, top), grid, 1.0)
	for k in 5:
		draw_line(_at(0, top * k / 4.0, top), _at(length, top * k / 4.0, top), grid, 1.0)
	for s: Array in spans:
		if int(s[2]) != int(s[3]) and float(s[1]) > float(s[0]):
			var hi := _at(float(s[0]), maxf(s[2], s[3]), top)
			var lo := _at(float(s[1]), minf(s[2], s[3]), top)
			draw_rect(Rect2(hi, lo - hi), Color(UiKit.TEAM[0 if int(s[2]) > int(s[3]) else 1], 0.28))
	draw_line(_at(0, top, top), _at(length, top, top), UiKit.STICKY.darkened(0.12), 3.0)   # the goal
	var last: Array = spans[-1]
	var win := 0 if int(last[2]) >= int(last[3]) else 1
	for t: int in [1 - win, win]:   # (the winner's line on top)
		var pts := PackedVector2Array()
		for s: Array in spans:
			pts.append(_at(float(s[0]), float(s[2 + t]), top))
			pts.append(_at(float(s[1]), float(s[2 + t]), top))
		draw_polyline(pts, UiKit.team_ink(t), 3.0, true)
	draw_circle(_at(length, float(last[2 + win]), top), 5.0, UiKit.INK)
	draw_circle(_at(length, float(last[2 + win]), top), 3.5, UiKit.STICKY)
	var font := UiKit.display_font()
	draw_string(font, Vector2(PAD_L, size.y - 5.0), "0:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.INK_MUTED)
	draw_string(font, Vector2(0, size.y - 5.0), "%d:%02d" % [int(length) / 60, int(length) % 60], HORIZONTAL_ALIGNMENT_RIGHT, size.x - PAD_R, 12, UiKit.INK_MUTED)
