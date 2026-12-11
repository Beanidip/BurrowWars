extends Node
## Dev rig: how soon is the loading screen's diorama ready to show, and how
## long does the whole map take? Prints one line per map.
##   godot --headless --path . res://tests/dev/load_order.tscn

const MAPS := ["", "office_desk", "rat_metropolis", "blade_rat_city"]


func _ready() -> void:
	for id: String in MAPS:
		var m := Match.new()
		m.auto_step = false
		add_child(m)
		m.setup({"mode": "race", "seed": 4242, "goal": 3, "arena": id, "moon_cheese": false}, true)
		var centre := GameSession.diorama_focus(m.world)
		var t0 := Time.get_ticks_msec()
		m.world.start_prebuild(centre, LoadingScreen.VIEW_RADIUS)
		var front := -1
		var frames := 0
		while m.world.prebuild_progress < 1.0:
			await get_tree().process_frame
			frames += 1
			if front < 0 and m.world.prebuild_ready_near(centre, LoadingScreen.READY_RADIUS):
				front = Time.get_ticks_msec() - t0
		var ps: Dictionary = m.world.pre_stats
		print("LOADORDER map=%s chunks=%d front_chunks=%d view_ready_ms=%d all_ms=%d frames=%d" % [
			id if id != "" else "generated", int(ps.get("chunks", 0)), int(ps.get("front", -1)), front, Time.get_ticks_msec() - t0, frames])
		m.queue_free()
		await get_tree().process_frame
	get_tree().quit()
