extends Node
## Headless: the replay log's size and the recorder's cost. Plays a bots-only
## match (SECS of it, default 180, TEAM bots a side, default 4) with the
## recorder on, then prints the log size, the size scaled to 15 minutes, the
## recording time per tick, and checks the log rebuilds the final map from
## the seed. Then times the fake 10-minute log.
##   godot --headless --path . res://tests/dev/replay_probe.tscn

func _ready() -> void:
	MatchRecorder.save_files = false
	PlayerController.loadouts_on = false
	RatSprite.build_async = false
	var secs := float(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 180.0
	var team := int(OS.get_environment("TEAM")) if OS.get_environment("TEAM") != "" else 4
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup({"mode": "race", "seed": 1337, "goal": 99, "team_size": team}, false)
	for i in team * 2:
		m.spawn_rat(i % 2, ["digger", "builder", "scout", "saboteur"][(i / 2) % 4], true)
	var log := m.rec
	var t0 := Time.get_ticks_usec()
	var steps := int(secs * 60.0)
	for i in steps:
		m.step(1.0 / 60.0)
	var match_us := Time.get_ticks_usec() - t0
	m.over = true
	m.winner = 0
	m.won.emit(0)
	var b := log.to_bytes()
	print("PROBE bots match: %d s, %d rats, %d edits, %d events, ps %d B" % [int(secs), m.rats.size(), log.edit_count(), log.ev.size() / ReplayLog.EV_W, log.ps.size()])
	print("PROBE log size: %d KB packed (%.0f KB per 15 min)" % [b.size() / 1024, b.size() / 1024.0 * 900.0 / secs])
	print("PROBE recording: %.4f ms per tick average (%d ticks), match tick %.3f ms" % [log.cost_usec / 1000.0 / maxf(1, log.ticks), log.ticks, match_us / 1000.0 / steps])
	var start := MatchRecorder.start_map(log)
	log.apply_all(start)
	print("PROBE rebuilt from seed + edits == final map: %s" % (start == m.world.data))
	t0 = Time.get_ticks_usec()
	var fake := MatchRecorder.fake_log(10.0)
	var fb := fake.to_bytes()
	print("PROBE fake 10-min log: %d KB, %d edits, built in %d ms" % [fb.size() / 1024, fake.edit_count(), (Time.get_ticks_usec() - t0) / 1000])
	get_tree().quit()
