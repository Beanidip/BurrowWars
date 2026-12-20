extends Node
## Headless regression suite. Run with:
##   godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all assertions passed, 1 = at least one failed.
## Matches run without visuals and are fast-forwarded with Match.step().
##
## A subset: BW_TEST=name1,name2 (names without the test_ prefix), or
## BW_TEST=@fast for the FAST list below (tools/check.sh --fast). A name
## that is not a test is a failure (exit 1), never a silent skip.

const DT := 1.0 / 60.0

## The inner-loop subset: quick, deterministic cases over the core systems
## (a few seconds of test time all told; nothing that plays a whole match or
## generates every arena). Add a new core test here as well as to the
## registry in _ready(); _registry_ok() refuses a name that is not a test.
const FAST: Array[String] = [
	# world, movement, digging and building
	"raycast", "movement_and_walls", "spawn_and_settle", "carry_slowdown", "placement_rules", "bonk_rules",
	"respawn_conserves_cheese", "dig_durability_and_rate", "painted_blocks", "water_flows", "lava_flows",
	"chisel_rules", "pantograph", "stone_and_obsidian",
	# pathing
	"bot_crosses_trench", "bots_find_a_way_home", "bots_spare_teammates", "gizmo_paths_toggle", "ghost_pin", "setup_page_fits", "rulez_model", "rulez_presets", "rulez_free_gizmo_cap", "rulez_jam_modes", "rulez_physics_anticheat", "rulez_sync", "rulez_panel", "rulez_wide_rules", "rulez_live_change", "hover_ghost", "starter_island_lines", "base_eviction", "cheese_no_slide", "cam_feel", "juice_pass", "papercraft_air_and_flowers", "gizmo_durability_and_refund", "siege_vs_gizmos", "grape_jam_jar", "gizmo_chain_follows_chalk", "results_stats_named", "snapshot_slow_lists", "gizmos_work_unwatched", "core_hitstop", "server_line_of_sight", "paper_towel_elbow", "pinwheel_splits", "long_sticky_hand", "cheese_belt_magnet", "goal_hint_lines", "got_you_card", "hit_direction_side", "bank_juice_fx", "delivery_streak", "rumble_events", "jump_grace", "mantle_ledges", "starter_goals", "underdog_bonus", "cheese_rush", "best_delivery_recorded", "binder_clip_catapult", "vault_bell", "vault_save", "paper_blizzard", "dog_sniff", "pack_props", "same_gizmo_physics", "catapult_juice", "abandoned_lines_work", "reinforcing_tape", "scout_midair_catch", "saboteur_prices_and_free_tnt", "score_roll", "unstick_nearest", "menagerie_nav_and_hound", "menagerie_chalk_paths",
	# gizmos, traps and thrown things
	"ladder_spring_conveyor_gate", "ladder_stack_and_floor_gadgets", "thin_belt_in_low_tunnel", "angle_spring", "mouse_trap", "trap_durability", "tnt_chain_and_gate",
	"dynamite_blast", "dynamite_traps", "new_traps_vs_rats", "teleporters", "zipline_placing", "zipline_cheese", "zipline_rats", "zipline_rules_hold", "zipline_sync", "printer_teleporter", "gizmo_style", "gizmo_juice_calm", "impulse_grenade", "impulse_springs_belts", "showroom", "desk_fan", "scissor_grabber", "sticky_hand", "rube_rules_hold", "skid_ends_at_the_next_gizmo", "rube_sync",
	"paper_gadgets", "gate_holds_gadgets", "team_stash", "decoy_and_squeaker",
	"paperweight_trap", "whiteout_canister", "crumple_overlay", "stapler_sentry", "magnet_gear",
	"menagerie_sentries", "menagerie_traps_hit_machines",
	# saves, snapshots and the wire
	"save_load", "windup_replica", "anti_cheat_honest_play", "anti_cheat_catches_cheats", "anti_cheat_speed_budget", "drop_in_placement", "sixteen_a_side", "server_list",
	"map_in_parts", "saved_loadouts", "safe_saves_and_exit",
	# balance tables and rules
	"workshop_categories", "workshop_rules", "class_permissions", "class_abilities", "ability_cooldowns", "wrecking_ball_table",
	"menagerie_raid_curve", "menagerie_new_roster", "menagerie_tool_upgrades",
	# shared utilities: pockets, props, input, audio, theme
	"smart_pockets", "favorite_stars", "paw_props", "review_fixes", "jetpack_gear", "grapple_gloves", "gamepad_input",
	"remap_all", "sound_levels", "audio_buses", "paper_office_theme",
]

var _fails := 0
var _checks := 0
var _current := ""


func _ready() -> void:
	PlayerController.loadouts_on = false   # (a saved loadout from play must not change what the tests expect)
	Career.reset_for_tests("user://test_career.cfg")   # (never the player's own totals)
	RatSprite.build_async = false   # (the tests read frames straight after making a rat; rat_sheets_off_thread turns it on)
	var only := OS.get_environment("BW_TEST")
	var tests: Array[String] = [
		"map_is_mirrored_and_deterministic", "raycast", "spawn_and_settle", "movement_and_walls",
		"carry_slowdown", "rats_drawn_between_ticks", "rat_sheets_off_thread", "frame_recorder", "dig_durability_and_rate", "placement_rules", "cheese_loop_and_capacity",
		"bonk_rules", "respawn_conserves_cheese", "economy_multiplier", "workshop_rules",
		"mouse_trap", "tnt_chain_and_gate", "ladder_spring_conveyor_gate", "class_abilities",
		"class_permissions", "win_condition", "vault_raid", "digger_power", "water_exit", "lava_flows", "water_flows", "ladder_stack_and_floor_gadgets", "thin_belt_in_low_tunnel", "angle_spring",
		"team_block_and_builder", "ice_slides_off_the_end", "scrap_abundance",
		"painted_blocks", "review_fixes", "bot_sees_cheese", "enemy_names_need_sight", "visual_switches", "shader_probe", "render_budget", "terrain_baked_neighbours", "rat_cards_shared", "spring_sides_and_cheese", "trap_durability", "team_stash", "jetpack_gear", "effect_sheets", "motion_and_splash_fx", "deep_caves_and_riches", "lobby_playground", "moves_and_blasts", "knight_shield", "bubble_shoes", "decoy_and_squeaker", "bots_scrap_and_decoys", "sound_levels", "pools_springs_raids_sparks", "crumb_trail", "windup_decoy", "bots_chase_windups", "windup_replica", "rat_views", "menagerie_mode", "menagerie_nav_and_hound", "menagerie_tool_upgrades", "ground_slam_splash", "gloves_throw_machines", "paw_props", "music_hurry", "admin_tools", "spectator_cam", "express_math", "express_gizmos", "express_bank_and_hijack", "express_reset_and_sync", "ctc_setup", "ctc_grab_and_team_haul", "ctc_setup_phase_blocks_grab", "ctc_heavy_shove", "ctc_drop_and_return", "ctc_scoring", "ctc_stalemate", "ctc_net_sync", "ctc_bots_play", "ctc_paperweight_drops_wheel", "hits_knock_cheese_loose", "ctc_impulse_knocks_and_lava", "moon_spots", "moon_drops_on_time", "moon_paws_and_gizmos", "moon_springs_belts_ice", "cheese_belt_magnet", "setup_cheese_and_scrap", "hold_to_repeat", "moon_lava_and_bounds", "moon_banking", "moon_idle_fade", "moon_extras_toggle", "menagerie_wrench_and_pump", "menagerie_vault_raids", "menagerie_sentries", "menagerie_mites_and_endings", "menagerie_wrecked_nests_stay", "menagerie_cavern_fields", "menagerie_carriers_go_home", "menagerie_rules_v2", "paper_gadgets", "menagerie_pump_and_clock_rat", "menagerie_raids_v3", "menagerie_loose_cheese_and_heat", "menagerie_kill_credit_and_bots", "menagerie_bots_tinker", "menagerie_knockback_combat", "menagerie_decoys_bonks_pump_crumbs", "career_and_hat_unlocks", "smooth_graphics", "smart_pockets", "favorite_stars", "jit_hints_and_stamina_arc", "paper_office_theme", "squeak_pings_and_emotes", "ribbons", "paper_stocks", "saved_loadouts", "remap_all", "teleporters", "zipline_placing", "zipline_cheese", "zipline_rats", "zipline_rules_hold", "zipline_sync", "printer_teleporter", "gizmo_style", "gizmo_juice_calm", "impulse_grenade", "impulse_springs_belts", "sandbox_free_build", "showroom", "desk_fan", "scissor_grabber", "sticky_hand", "rube_rules_hold", "skid_ends_at_the_next_gizmo", "rube_sync", "credits_and_licences", "display_and_audio_settings", "threaded_remesh", "merged_terrain_faces", "safe_saves_and_exit", "tutorial", "gamepad_input", "map_in_parts", "anti_cheat_honest_play", "anti_cheat_catches_cheats", "anti_cheat_speed_budget", "drop_in_placement", "sixteen_a_side", "server_list", "cheat_code", "audio_buses", "wrecking_ball_smashes_through", "workshop_categories", "bulldozer_turns", "results_stats_and_emotes", "hats", "scrap_race", "bots_finish_a_scrap_race", "meteor_shower", "lava_freeze_fungus", "modifiers", "cat_attack", "grapple_gloves", "setup_phase", "bot_names_and_hats", "cheese_relay", "rat_cannon", "gloves_grab_hazards", "paper_airplane", "additive_momentum", "review_fixes_setup_gloves", "chisel_during_remesh", "sprint", "mushroom_boost", "mushroom_bag", "held_until_ready", "unstick_nearest", "bot_crosses_trench", "bots_find_a_way_home", "bot_gear_and_dash", "bots_plan_with_gizmos", "bots_guard_deliveries", "bots_leave_stranded_deliveries", "bots_use_springs_and_airplane", "bots_ride_ziplines", "bots_spare_teammates", "bots_walk_straight", "gizmo_arcs_match_physics", "gizmo_paths_toggle", "ghost_pin", "setup_page_fits", "rulez_model", "rulez_presets", "rulez_free_gizmo_cap", "rulez_jam_modes", "rulez_physics_anticheat", "rulez_sync", "rulez_panel", "rulez_wide_rules", "rulez_live_change", "hover_ghost", "starter_island_lines", "base_eviction", "cheese_no_slide", "cam_feel", "juice_pass", "gizmo_durability_and_refund", "siege_vs_gizmos", "grape_jam_jar", "gizmo_chain_follows_chalk", "results_stats_named", "snapshot_slow_lists", "gizmos_work_unwatched", "core_hitstop", "server_line_of_sight", "paper_towel_elbow", "pinwheel_splits", "long_sticky_hand", "goal_hint_lines", "got_you_card", "hit_direction_side", "bank_juice_fx", "delivery_streak", "rumble_events", "jump_grace", "mantle_ledges", "starter_goals", "underdog_bonus", "cheese_rush", "best_delivery_recorded", "binder_clip_catapult", "vault_bell", "vault_save", "paper_blizzard", "dog_sniff", "pack_props", "pack_arenas", "same_gizmo_physics", "catapult_juice", "abandoned_gizmos", "abandoned_lines_work", "reinforcing_tape", "scout_midair_catch", "saboteur_prices_and_free_tnt", "score_roll", "dash_with_cheese", "paint_on_click", "pantograph_transforms", "big_goal_and_map_import", "cheese_drop_and_springs", "ability_cooldowns", "gate_holds_gadgets", "wood_is_scenery", "highway_layer", "siege_floor_conveyor", "wrecking_ball_table", "bonked_pilot", "save_load", "free_build", "paper_props_dig", "menagerie_chalk_paths", "paperweight_trap", "whiteout_canister", "crumple_overlay", "stapler_sentry", "magnet_gear", "loading_diorama", "loading_surface_first", "notification_cleanup", "perf_levels",
		"stone_and_obsidian", "chisel_rules", "chisel_economy_is_zero_sum", "chisel_collision_and_steps",
		"chisel_persists", "pantograph", "dynamite_physics", "dynamite_traps", "dynamite_blast",
		"new_traps_vs_rats", "cannon", "crane_and_dozer", "machine_transport", "machine_rules",
		"bots_complete_a_match", "arenas_fair_and_connected", "arenas_menagerie_both_bases", "arenas_carriers_get_home", "arenas_riches_and_caves", "arenas_rat_secrets", "microvoxel_prop_library", "arena_microvoxel_props", "arena_cave_networks", "arena_moon_pads", "crystal_glow_tracks_crystals",
		"review_fixes_menagerie", "review_fixes_world", "review_fixes_workshop", "menagerie_traps_hit_machines", "menagerie_night_budget", "menagerie_raid_curve", "menagerie_new_roster", "menagerie_vault_empty_hunt", "menagerie_spread_and_flanks",
		"papercraft_air_and_flowers",
	]
	if not _registry_ok(tests):
		get_tree().quit(1)
		return
	var wanted: Array[String] = []   # (empty: everything)
	if only == "@fast":
		wanted = FAST.duplicate()
	elif only != "":
		for n in only.split(",", false):
			wanted.append(n.strip_edges())
	var unknown := wanted.filter(func(n: String) -> bool: return not tests.has(n))
	if not unknown.is_empty():
		print("    REGISTRY: BW_TEST names no such test: %s" % ", ".join(unknown))
		print("---- nothing ran ----")
		get_tree().quit(1)
		return
	print("SUITE  %s (%d of %d cases)" % ["FAST" if only == "@fast" else ("SUBSET" if only != "" else "FULL"), tests.size() if wanted.is_empty() else wanted.size(), tests.size()])
	for t in tests:
		if not wanted.is_empty() and not wanted.has(t):
			continue
		_current = t
		var before := _fails
		var t0 := Time.get_ticks_msec()
		print("RUN   %s" % t)   # (so a run cut short by a time limit shows which case it was in)
		call("test_" + t)
		print("%s  %s  (%d ms)" % ["PASS" if _fails == before else "FAIL", t, Time.get_ticks_msec() - t0])
	print("---- %d checks, %d failed ----" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _registry_ok(tests: Array[String]) -> bool:
	## The list above is the registry: every test_ function must be in it
	## exactly once, and every name in it must be a test - a missed entry
	## would otherwise never run, and a stale one would only fail mid-run.
	var bad: Array[String] = []
	var listed := {}
	for t in tests:
		if listed.has(t):
			bad.append("listed twice: %s" % t)
		listed[t] = true
		if not has_method("test_" + t):
			bad.append("listed but there is no func test_%s" % t)
	for meth: Dictionary in get_method_list():
		var n := String(meth["name"])
		if n.begins_with("test_") and not listed.has(n.substr(5)):
			bad.append("func %s is not in the list (it would never run)" % n)
	var fast_seen := {}
	for f in FAST:
		if fast_seen.has(f):
			bad.append("FAST lists %s twice" % f)
		fast_seen[f] = true
		if not listed.has(f):
			bad.append("FAST names %s, which is not a registered test" % f)
	for b in bad:
		print("    REGISTRY: " + b)
	if not bad.is_empty():
		print("---- the test list in _ready() is out of date ----")
	return bad.is_empty()


func check(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("    ASSERT FAILED [%s]: %s" % [_current, what])


func new_match(extra: Dictionary = {}) -> Match:
	var s := {"mode": "race", "seed": 4242, "goal": 3, "moon_cheese": false}   # (Moon Cheese tests turn it on)
	s.merge(extra, true)
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup(s, false)
	return m


func run(m: Match, seconds: float) -> void:
	for i in int(seconds / DT):
		m.step(DT)


func end_noop() -> void:
	pass


func end(m: Match) -> void:
	remove_child(m)
	m.free()


func flat_arena(m: Match, at: Vector3i, r := 6) -> void:
	## Carve a flat stone-floored box of air to test in.
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			m.world.set_block(at + Vector3i(dx, -1, dz), Blocks.STONE)
			for dy in 6:
				m.world.set_block(at + Vector3i(dx, dy, dz), Blocks.AIR)


func total_cheese(m: Match) -> int:
	var n := m.world.cheese_cells.size() + m.scores[0] + m.scores[1]
	for r in m.rats:
		n += r.carried
	for p in m.pickups:
		if p.kind == "cheese":
			n += 1
	return n


const ARENA := Vector3i(30, 40, 10)


func arena_rat(m: Match, team: int, cls: String, offset := Vector3.ZERO) -> Rat:
	var r := m.spawn_rat(team, cls, false)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5) + offset
	return r


# ------------------------------------------------------------------ tests

func test_map_is_mirrored_and_deterministic() -> void:
	var a := new_match()
	var b := new_match()
	check(a.world.data == b.world.data, "same seed gives identical maps")
	var c := new_match({"seed": 99})
	check(a.world.data != c.world.data, "different seed gives a different map")
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var mismatches := 0
	for y in VoxelWorld.SY:
		for z in sz:
			for x in sx / 2:
				if Blocks.rotate180(a.world.get_block(x, y, z)) != a.world.get_block(sx - 1 - x, y, sz - 1 - z):
					mismatches += 1
	check(mismatches == 0, "red's half is blue's half turned 180 degrees (%d mismatches)" % mismatches)
	var b0 := MapGenerator.base_center(0)
	var b1 := MapGenerator.base_center(1)
	check(b0.x < 16 and b0.z < 16 and b1.x > sx - 16 and b1.z > sz - 16, "the bases sit in opposite corners")
	check(MapGenerator.spawn_point(1).is_equal_approx(MapGenerator.rot_point(MapGenerator.spawn_point(0))), "spawns match through the centre")
	# every resource is shared out equally
	var per := [{}, {}]
	for i in a.world.data.size():
		var side := 0 if i % sx < sx / 2 else 1
		var id := a.world.data[i]
		per[side][id] = int(per[side].get(id, 0)) + 1
	for id: int in [Blocks.SCRAP, Blocks.CHEESE, Blocks.OBSIDIAN, Blocks.LAVA, Blocks.WATER, Blocks.STONE, Blocks.DIRT, Blocks.GRASS, Blocks.ICE]:
		check(int(per[0].get(id, 0)) == int(per[1].get(id, 0)), "%s is split evenly (%d / %d)" % [Blocks.block_name(id), int(per[0].get(id, 0)), int(per[1].get(id, 0))])
	check(a.world.cheese_cells.size() >= 60, "plenty of cheese on the bigger map (%d)" % a.world.cheese_cells.size())
	# scrap is spread out: nearly every 16x16 sector has some
	var sectors := {}
	for i in a.world.data.size():
		if a.world.data[i] == Blocks.SCRAP:
			sectors[Vector2i((i % sx) / 16, ((i / sx) % sz) / 16)] = true
	check(sectors.size() >= (sx / 16) * (sz / 16) * 85 / 100, "scrap is dispersed over the map (%d of %d sectors)" % [sectors.size(), (sx / 16) * (sz / 16)])
	# the landscape has plains, mountains and valleys, on every seed tried
	for m: Match in [a, c]:
		var plains := 0
		var high := 0
		var low := 0
		for x in range(0, sx, 2):
			for z in range(0, sz, 2):
				var top := m.world.surface_y(x, z)
				if absi(top - MapGenerator.GROUND) <= 2:
					plains += 1
				elif top >= MapGenerator.GROUND + 10:
					high += 1
				elif top <= MapGenerator.GROUND - 4:
					low += 1
		check(plains > 600 and high > 60 and low > 60, "seed %d has plains (%d), mountains (%d) and valleys (%d)" % [int(m.settings["seed"]), plains, high, low])
	var counts := {}
	for id in a.world.data:
		counts[id] = int(counts.get(id, 0)) + 1
	for need: int in [Blocks.SCRAP, Blocks.OBSIDIAN, Blocks.WATER, Blocks.LAVA, Blocks.WOOD, Blocks.BRICK,
			Blocks.BASE_BLUE, Blocks.BASE_RED, Blocks.SHROOM_CAP, Blocks.LADDER, Blocks.GLOW]:
		check(int(counts.get(need, 0)) > 0, "map contains " + Blocks.block_name(need))
	print("    cheese=%d scrap=%d air_ratio=%.2f" % [a.world.cheese_cells.size(), counts.get(Blocks.SCRAP, 0),
		float(counts.get(Blocks.AIR, 0)) / a.world.data.size()])
	end(a); end(b); end(c)

func test_raycast() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	m.world.set_block(ARENA + Vector3i(3, 0, 0), Blocks.STONE)
	var hit := m.world.raycast(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), 10.0)
	check(not hit.is_empty() and hit["cell"] == ARENA + Vector3i(3, 0, 0), "ray hits the stone block")
	check(not hit.is_empty() and hit["normal"] == Vector3i(-1, 0, 0), "ray reports the visible face")
	check(m.world.raycast(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), Vector3(1, 0, 0), 2.0).is_empty(), "ray respects max distance")
	end(m)


func test_spawn_and_settle() -> void:
	var m := new_match()
	for team in 2:
		for i in 3:
			var r := m.spawn_rat(team, ClassDefs.ORDER[i], i > 0)
			check(not r.blocked(), "spawn point is free for team %d slot %d" % [team, i])
	m.bots.clear()
	run(m, 1.0)
	for r in m.rats:
		check(r.on_floor, "rat %d rests on the base floor" % r.id)
		check(m.in_base(r), "rat %d starts inside its own base" % r.id)
	end(m)


func test_movement_and_walls() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	run(m, 0.3)
	var x0 := r.position.x
	r.wish = Vector3(1, 0, 0)
	run(m, 0.5)
	check(r.position.x > x0 + 2.0, "rat walks forward (moved %.2f)" % (r.position.x - x0))
	# wall two blocks high: cannot be walked through or auto-climbed
	for dy in 2:
		for dz in range(-6, 7):
			m.world.set_block(ARENA + Vector3i(5, dy, dz), Blocks.STONE)
	run(m, 2.0)
	check(r.position.x < ARENA.x + 5.0 - Rat.RADIUS + 0.01, "wall stops the rat (x=%.3f)" % r.position.x)
	check(r.position.y < ARENA.y + 0.05, "no unintended auto-climb of a full block")
	# jump + double jump clears a single block
	r.wish = Vector3.ZERO
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.2)
	r.jump_pressed = true
	run(m, 0.25)
	var apex := r.position.y - ARENA.y
	check(apex > 1.0, "jump rises over one block (%.2f)" % apex)
	var st := r.stamina
	r.jump_pressed = true
	m.step(DT)
	check(r.vel.y > 5.0 and r.stamina < st, "double jump works and costs stamina")
	run(m, 2.0)
	# dash
	st = r.stamina
	x0 = r.position.x
	r.wish = Vector3(-1, 0, 0)
	r.dash_pressed = true
	run(m, 0.2)
	check(r.stamina <= st - Config.DASH_COST + 4.0, "dash consumes stamina")
	check(x0 - r.position.x > 1.6, "dash covers ground quickly (%.2f)" % (x0 - r.position.x))
	end(m)


func test_carry_slowdown() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "digger", Vector3(-8, 0, 0))
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	var speeds: Array[float] = []
	for load in 4:
		r.position.x = ARENA.x - 8.0
		r.vel = Vector3.ZERO
		r.carried = load
		run(m, 0.3)
		var x0 := r.position.x
		run(m, 1.0)
		speeds.append(r.position.x - x0)
	for load in range(1, 4):
		var ratio := speeds[load] / speeds[0]
		check(absf(ratio - float(Config.CARRY_SPEED[load])) < 0.04, "carrying %d cheese = %d%% speed (%.2f)" % [load, int(float(Config.CARRY_SPEED[load]) * 100.0), ratio])
	check(speeds[1] > speeds[2] and speeds[2] > speeds[3], "every extra cheese slows the carrier further")
	check(is_equal_approx(float(Config.CARRY_SPEED[3]), 0.3), "a full Digger load is a 30% crawl")
	end(m)


func test_dig_durability_and_rate() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var dirt := ARENA + Vector3i(1, 0, 0)
	var stone := ARENA + Vector3i(0, 0, 1)
	m.world.set_block(dirt, Blocks.DIRT)
	m.world.set_block(stone, Blocks.STONE)
	check(m.try_dig(r, dirt), "first dirt hit lands")
	check(not m.try_dig(r, dirt), "dig cooldown blocks an immediate second hit")
	check(m.world.get_cell(dirt) == Blocks.DIRT, "dirt survives one hit")
	run(m, 0.4)
	check(m.try_dig(r, dirt) and m.world.get_cell(dirt) == Blocks.AIR, "dirt breaks on the second hit")
	check(int(r.mats["dirt"]) == 1, "dirt goes to the material stash")
	var hits := 0
	for i in 240:
		m.step(DT)
		if m.world.get_cell(stone) == Blocks.STONE and m.try_dig(r, stone):
			hits += 1
	check(hits == 4, "stone takes 4 hits (%d)" % hits)
	# rate: digs per second against an endless target
	var count := 0
	for i in 180:
		m.step(DT)
		m.world.set_block(dirt, Blocks.OBSIDIAN)
		if m.try_dig(r, dirt):
			count += 1
	check(count >= 8 and count <= 10, "about 3 dig actions per second (%d in 3 s)" % count)
	check(not m.try_dig(r, ARENA + Vector3i(0, -30, 0)), "cannot dig beyond reach")
	var base_cell := Vector3i(8, MapGenerator.GROUND - 1, 10)
	r.position = Vector3(8.5, MapGenerator.GROUND, 9.5)
	run(m, 0.4)
	m.try_dig(r, base_cell)
	check(m.world.get_cell(base_cell) == Blocks.BASE_BLUE, "base blocks are indestructible")
	# Digger: ordinary dig is the same as everyone's; Super Dig (ability) is the big one
	var d := arena_rat(m, 0, "digger")
	for dx in range(1, 4):
		for dy in 3:
			for dz in range(-1, 2):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.DIRT)
	var mid := ARENA + Vector3i(2, 1, 0)
	m.world.set_block(mid, Blocks.STONE)
	run(m, 0.4)
	m.try_dig(d, mid)
	check(m.world.damage.size() == 1 and int(m.world.damage[mid]) == 1, "digger's normal dig hits one block for one hit")
	run(m, 0.4)
	var aim := {"cell": mid, "normal": Vector3i(-1, 0, 0)}
	check(m.use_ability(d, 0, aim) == "", "Super Dig fires")
	check(int(m.world.damage[mid]) == 3, "Super Dig hits the aimed block twice as hard")
	var chipped := 0
	for dx in range(1, 4):
		for dy in 3:
			for dz in range(-1, 2):
				if int(m.world.damage.get(ARENA + Vector3i(dx, dy, dz), 0)) == 1:
					chipped += 1
	check(chipped == 26, "and chips the 26 blocks around it (%d)" % chipped)
	check(m.use_ability(d, 0, aim) != "", "Super Dig has a cooldown")
	run(m, 4.1)
	check(m.use_ability(d, 0, aim) == "", "second Super Dig")
	var gone := 0
	for dx in range(1, 4):
		for dy in 3:
			for dz in range(-1, 2):
				if m.world.get_cell(ARENA + Vector3i(dx, dy, dz)) == Blocks.AIR:
					gone += 1
	check(gone == 27, "two Super Digs clear a 3x3x3 with stone at its heart (%d)" % gone)
	check(d.stamina < d.max_stamina(), "Super Dig costs stamina")
	for dx in range(-1, 3):
		for dz in range(-1, 2):
			m.world.set_block(ARENA + Vector3i(dx, -1, dz), Blocks.DIRT)
	m.world.set_block(ARENA + Vector3i(1, 0, 0), Blocks.DIRT)
	for i in 2:
		run(m, 1.1)
		m.use_ability(d, 0, {"cell": ARENA + Vector3i(1, 0, 0), "normal": Vector3i(-1, 0, 0)})
	check(m.world.get_cell(ARENA + Vector3i(0, -1, 0)) == Blocks.DIRT, "Super Dig does not undermine the digger's own footing when digging level")
	check(m.use_ability(d, 0, {"cell": Vector3i(8, MapGenerator.GROUND - 1, 10), "normal": Vector3i(0, 1, 0)}) != "", "Super Dig is refused out of reach / on base blocks")
	end(m)


func test_placement_rules() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var cell := ARENA + Vector3i(2, 0, 0)
	check(m.try_place_mat(r, cell, "dirt") != "", "cannot place without materials")
	r.mats["dirt"] = 2
	check(m.try_place_mat(r, cell, "dirt") == "" and m.world.get_cell(cell) == Blocks.DIRT, "places a dirt block")
	check(int(r.mats["dirt"]) == 1, "placing consumes one material")
	check(m.try_place_mat(r, cell, "dirt") != "", "cannot place into an occupied cell")
	check(m.try_place_mat(r, r.feet_cell(), "dirt") != "", "cannot entomb a rat")
	check(m.try_place_mat(r, ARENA + Vector3i(0, 0, 30), "dirt") != "", "cannot place out of reach")
	r.position = Vector3(14.0, MapGenerator.GROUND, 10.5)
	check(m.try_place_mat(r, Vector3i(11, MapGenerator.GROUND, 10), "dirt") != "", "bases are protected from building")
	check(int(r.mats["dirt"]) == 1, "failed placements cost nothing")
	end(m)


func test_cheese_loop_and_capacity() -> void:
	var m := new_match({"goal": 10})
	flat_arena(m, ARENA)
	var before := total_cheese(m)
	var r := arena_rat(m, 0, "scout")
	for i in 3:
		m.world.set_block(ARENA + Vector3i(1, 0, i - 1), Blocks.CHEESE)
	check(total_cheese(m) == before + 3, "test cheese registered")
	for i in 3:
		var cell := ARENA + Vector3i(1, 0, i - 1)
		var guard := 0
		while m.world.get_cell(cell) == Blocks.CHEESE and guard < 600:
			m.try_dig(r, cell)
			m.step(DT)
			guard += 1
	check(m.pickups.size() + r.carried == 3, "each cheese block becomes exactly one collectible")
	run(m, 1.0)
	for i in 3:
		r.position = Vector3(ARENA) + Vector3(1.5, 0, i - 0.5)
		run(m, 0.2)
	check(r.carried == 2, "scout carries at most 2 cheese (%d)" % r.carried)
	check(m.pickups.size() == 1, "the third cheese stays in the world")
	check(total_cheese(m) == before + 3, "no cheese created or lost")
	r.position = MapGenerator.spawn_point(0)
	run(m, 0.2)
	check(m.scores[0] == 2 and r.carried == 0, "depositing at own base scores (%d)" % m.scores[0])
	# enemy base does not accept deposits
	var e := m.spawn_rat(1, "scout", false)
	e.carried = 1
	e.position = MapGenerator.spawn_point(0)
	run(m, 0.2)
	check(m.scores[1] == 0 and e.carried == 1, "cannot deposit at the enemy base")
	end(m)


func test_bonk_rules() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var a := arena_rat(m, 0, "scout")
	var b := arena_rat(m, 1, "digger", Vector3(1.2, 0, 0))
	var mate := arena_rat(m, 0, "scout", Vector3(-1.2, 0, 0))
	run(m, 0.3)
	b.carried = 3
	mate.carried = 1
	var before := total_cheese(m)
	check(not m.try_bonk(a, mate), "teammates cannot be bonked")
	check(m.try_bonk(a, b), "enemy in range is bonked")
	check(b.carried == 2 and m.pickups.size() == 1, "bonk drops exactly one cheese")
	check(b.vel.length() > 3.0, "bonk knocks the target back")
	check(not m.try_bonk(a, b), "bonk has a cooldown")
	# victim stands on the dropped cheese: locked out for ~2 s
	var p: Match.Pickup = m.pickups[0]
	a.position += Vector3(0, 0, 5)
	mate.position += Vector3(0, 0, -5)
	for i in int(1.7 / DT):
		p.pos = b.center()
		p.vel = Vector3.ZERO
		m.step(DT)
	check(b.carried == 2, "bonked rat cannot grab its cheese back for ~2 s")
	for i in int(0.6 / DT):
		if m.pickups.size() > 0:
			m.pickups[0].pos = b.center()
		m.step(DT)
	check(b.carried == 3, "after the lock the cheese can be recovered")
	check(total_cheese(m) == before, "bonking never duplicates cheese")
	run(m, 1.0)
	a.position = b.position + Vector3(-1.0, 0, 0)
	check(m.try_bonk(a, b), "bonk works again after 2 s")
	b.position = a.position + Vector3(6, 0, 0)
	run(m, 2.1)
	check(not m.try_bonk(a, b), "out-of-range bonk is rejected")
	end(m)


func test_respawn_conserves_cheese() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "digger")
	run(m, 0.2)
	r.carried = 3
	r.mats["stone"] = 7
	var before := total_cheese(m)
	m.respawn(r)
	check(r.carried == 0 and m.in_base(r), "respawn returns the rat to base without cheese")
	check(int(r.mats["stone"]) == 0, "material stash is left behind")
	check(total_cheese(m) == before, "respawn does not duplicate or destroy cheese")
	var stash := 0
	for p in m.pickups:
		if p.kind == "stash":
			stash += int(p.mats["stone"])
	check(stash == 7, "stash pickup holds the dropped materials")
	m.respawn(r)
	run(m, 1.0)
	check(total_cheese(m) == before and m.scores[0] == 0, "repeated respawn creates nothing")
	end(m)


func test_economy_multiplier() -> void:
	var m := new_match({"goal": 8})
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	r.scrap = 0
	check(is_equal_approx(m.multiplier(), 1.0), "multiplier starts at 1.0")
	var cell := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cell, Blocks.SCRAP)
	var hits := 0
	while m.world.get_cell(cell) == Blocks.SCRAP and hits < 50:
		if m.try_dig(r, cell):
			hits += 1
		m.step(DT)
	check(hits == 5, "scrap takes 5 hits (%d)" % hits)
	check(r.scrap == Config.BASE_SCRAP_PER_BLOCK, "base scrap yield")
	m.scores[0] = 2
	m.scores[1] = 2
	check(is_equal_approx(m.multiplier(), 1.0 + 4.0 / 8.0 * 1.5), "multiplier = 1 + combined/goal x 1.5")
	check(r.scrap == Config.BASE_SCRAP_PER_BLOCK, "existing scrap is not retroactively multiplied")
	m.world.set_block(cell, Blocks.SCRAP)
	while m.world.get_cell(cell) == Blocks.SCRAP:
		m.try_dig(r, cell)
		m.step(DT)
	check(r.scrap == Config.BASE_SCRAP_PER_BLOCK + roundi(Config.BASE_SCRAP_PER_BLOCK * 1.75), "new scrap uses the multiplier (%d)" % r.scrap)
	end(m)


func test_workshop_rules() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	r.scrap = 100
	check(m.try_buy(r, "spring") != "", "non-builders cannot shop away from base")
	check(r.scrap == 100, "refused purchase costs nothing")
	r.position = MapGenerator.spawn_point(0)
	check(m.try_buy(r, "spring") == "" and int(r.gadgets["spring"]) == 1 and r.scrap == 94, "buys a spring at base")
	check(r.equipped == "spring", "first gadget auto-equips to Q")
	r.scrap = 3
	check(m.try_buy(r, "tnt") != "" and r.scrap == 3, "insufficient scrap is rejected")
	r.scrap = 500
	for i in 12:
		m.try_buy(r, "trap")
	check(int(r.gadgets["trap"]) == Config.STACK_MAX, "stack is capped at %d" % Config.STACK_MAX)
	check(m.try_buy(r, "trap") != "", "full stack refuses further purchases")
	check(m.try_buy(r, "nonsense") != "", "unknown items are rejected")
	var b := arena_rat(m, 0, "builder")
	b.scrap = 10
	check(m.try_buy(b, "ladder") == "", "builder shops remotely")
	check(m.try_buy(r, "ice") == "" and int(r.mats["ice"]) == 4, "materials go to the stash")
	end(m)


func test_mouse_trap() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var owner := arena_rat(m, 0, "saboteur")
	var cell := ARENA + Vector3i(2, 0, 0)
	check(m.try_place_gadget(owner, cell, "trap") == "", "saboteur places a trap from the kit")
	check(m.world.get_cell(cell) == Blocks.TRAP_BLUE, "trap block is team-coloured")
	var mate := arena_rat(m, 0, "scout", Vector3(2, 0, 0))
	run(m, 0.3)
	check(mate.stun <= 0.0 and m.world.get_cell(cell) == Blocks.TRAP_BLUE, "friendly rats do not trigger the trap")
	mate.position += Vector3(0, 0, 4)
	var enemy := arena_rat(m, 1, "scout", Vector3(2, 0, 0))
	enemy.carried = 2
	run(m, 0.1)
	check(enemy.stun > 0.5, "enemy is stunned")
	check(enemy.carried == 1 and m.pickups.size() == 1, "trap makes the enemy drop one cheese")
	check(m.world.get_cell(cell) == Blocks.AIR, "trap is consumed")
	run(m, 2.0)
	check(enemy.stun <= 0.0, "stun is brief")
	end(m)


func test_tnt_chain_and_gate() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var s := arena_rat(m, 0, "saboteur")
	s.gadgets["tnt"] = 5
	s.gadgets["gate"] = 1
	var t1 := ARENA + Vector3i(3, 0, 0)
	var t2 := ARENA + Vector3i(5, 0, 0)
	var wall := ARENA + Vector3i(4, 0, 1)
	var obs := ARENA + Vector3i(4, 0, -1)
	var gate := ARENA + Vector3i(5, 0, 1)
	m.world.set_block(wall, Blocks.STONE)
	m.world.damage[wall] = 2
	m.world.set_block(obs, Blocks.OBSIDIAN)
	m.world.set_block(ARENA + Vector3i(4, 1, 0), Blocks.CHEESE)
	check(m.try_place_gadget(s, t1, "tnt") == "" and m.try_place_gadget(s, t2, "tnt") == "", "TNT placed")
	check(m.try_place_gadget(s, gate, "gate") == "", "gate placed")
	var before := total_cheese(m)
	check(m.use_ability(s, 0) == "", "saboteur detonates remotely")
	run(m, 0.35)
	check(m.world.get_cell(t1) == Blocks.AIR, "first charge exploded")
	check(m.world.get_cell(wall) == Blocks.AIR and not m.world.damage.has(wall), "blast removes terrain and its damage state")
	check(m.world.get_cell(obs) == Blocks.OBSIDIAN, "obsidian shrugs off TNT")
	check(m.world.get_cell(gate) == Blocks.GATE_BLUE, "gate survives one blast")
	run(m, 0.4)
	check(m.world.get_cell(t2) == Blocks.AIR, "chain reaction set off the second charge")
	check(m.world.get_cell(gate) == Blocks.AIR, "two blasts destroy a gate")
	check(total_cheese(m) == before, "exploded cheese block becomes a pickup, not dust")
	check(not m.tnt.has(t1) and not m.tnt.has(t2), "no stale TNT records")
	check(m.use_ability(s, 0) != "", "nothing left to detonate")
	# hitting TNT lights a fuse instead of mining it
	var t3 := ARENA + Vector3i(-3, 0, 0)
	run(m, 1.5)
	s.position = Vector3(ARENA) + Vector3(-1.5, 0, 0.5)
	s.vel = Vector3.ZERO
	check(m.try_place_gadget(s, t3, "tnt") == "", "third charge placed")
	run(m, 0.5)
	check(m.try_dig(s, t3) and m.world.get_cell(t3) == Blocks.TNT, "hitting TNT lights it")
	run(m, 2.2)
	check(m.world.get_cell(t3) == Blocks.AIR, "fuse burns down and it explodes")
	check(s.knock > 0.0, "blast knocks nearby rats around (non-lethal)")
	end(m)


func test_ladder_spring_conveyor_gate() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	# ladder
	for dy in 4:
		m.world.set_block(ARENA + Vector3i(0, dy, 0), Blocks.LADDER)
	run(m, 0.2)
	check(r.on_ladder, "rat attaches to the ladder")
	r.jump_held = true
	run(m, 0.5)
	r.jump_held = false
	var y := r.position.y
	check(y > ARENA.y + 1.5, "Space climbs (%.2f)" % (y - ARENA.y))
	run(m, 0.5)
	check(absf(r.position.y - y) < 0.01, "rat stays attached when input is released")
	r.down_held = true
	run(m, 0.3)
	r.down_held = false
	check(r.position.y < y - 0.8, "Ctrl descends")
	# spring
	r.position = Vector3(ARENA) + Vector3(3.5, 1.5, 0.5)
	m.world.set_block(ARENA + Vector3i(3, 0, 0), Blocks.SPRING)
	var top := 0.0
	for i in 120:
		m.step(DT)
		top = maxf(top, r.position.y - ARENA.y)
	check(top > 4.0, "spring launches the rat (%.2f blocks)" % top)
	m.world.set_block(ARENA + Vector3i(3, 0, 0), Blocks.AIR)
	# conveyor
	for i in 4:
		m.world.set_block(ARENA + Vector3i(-2 - i, 0, 3), Blocks.CONV_XN)
	r.position = Vector3(ARENA) + Vector3(-1.5, 0, 3.5)
	r.vel = Vector3.ZERO
	run(m, 1.0)
	check(r.position.x < ARENA.x - 3.5, "conveyor carries a standing rat (%.2f)" % (r.position.x - ARENA.x))
	var pk := m.spawn_pickup("stash", Vector3(ARENA) + Vector3(-1.5, 0.3, 3.5), Vector3.ZERO)
	pk.lock_id = r.id
	pk.lock_t = 99.0
	run(m, 1.0)
	check(pk.pos.x < ARENA.x - 3.0, "conveyor carries dropped objects")
	# gates
	r.position = Vector3(ARENA) + Vector3(0.5, 0, -4.5)
	r.vel = Vector3.ZERO
	for dz in range(-8, 9):
		for dy in 3:
			m.world.set_block(ARENA + Vector3i(dz, dy, -6), Blocks.GATE_BLUE)
	var e := arena_rat(m, 1, "scout", Vector3(2, 0, -5))
	r.wish = Vector3(0, 0, -1)
	e.wish = Vector3(0, 0, -1)
	run(m, 0.8)
	check(r.position.z < ARENA.z - 6.0, "own team passes through its gate")
	check(e.position.z > ARENA.z - 5.0 + Rat.RADIUS - 0.01, "enemy is blocked by the gate")
	e.dig_cd = 0.0
	m.try_dig(e, ARENA + Vector3i(2, 0, -6))
	check(m.world.get_cell(ARENA + Vector3i(2, 0, -6)) == Blocks.GATE_BLUE, "enemy cannot dig a gate")
	r.wish = Vector3.ZERO
	r.position = Vector3(ARENA) + Vector3(0.5, 0, -4.5)
	r.dig_cd = 0.0
	m.try_dig(r, ARENA + Vector3i(0, 0, -6))
	check(m.world.get_cell(ARENA + Vector3i(0, 0, -6)) == Blocks.AIR and int(r.gadgets.get("gate", 0)) == 5, "owner team removes and recovers its gate")
	# ice keeps momentum
	end(m)


func test_class_abilities() -> void:
	var m := new_match()
	var digger := m.spawn_rat(0, "digger", false)
	var scout := m.spawn_rat(0, "scout", false)
	var builder := m.spawn_rat(0, "builder", false)
	check(digger.capacity() == 3 and scout.capacity() == 2, "class carry capacities")
	check(is_equal_approx(digger.max_stamina(), 150.0) and is_equal_approx(scout.max_stamina(), 100.0), "class stamina pools")
	check(scout.move_speed() > digger.move_speed(), "scout is faster than digger")
	digger.position = Vector3(30, MapGenerator.GROUND + 4, 24)
	scout.position = digger.position
	check((digger.cls["abilities"] as Array).size() == 1 and digger.cls["abilities"][0][0] == "superdig", "Digger's ability is Super Dig (Burrow Sense is gone)")
	check(m.use_ability(scout, 0) == "" and m.markers.size() == 1, "Sniff marks cheese")
	check(m.use_ability(scout, 0) != "", "ability cooldown enforced")
	check(m.use_ability(scout, 1) == "" and m.markers.size() == 2, "Beacon drops a team marker")
	check(is_equal_approx(float(m.markers[1]["ttl"]), 120.0), "beacon lasts two minutes")
	flat_arena(m, ARENA)
	builder.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.3)
	var aim := {"cell": ARENA + Vector3i(3, -1, 0), "normal": Vector3i(0, 1, 0)}
	check(m.use_ability(builder, 0, aim) == "", "Patch fires")
	var filled := 0
	for dx in range(2, 5):
		for dz in range(-1, 2):
			if m.world.get_cell(ARENA + Vector3i(dx, 0, dz)) == Blocks.STONE:
				filled += 1
	check(filled == 9, "Patch fills a 3x3 with stone (%d)" % filled)
	m.world.set_block(ARENA, Blocks.HIGHWAY)    # a highway is a layer on top of the floor
	run(m, 0.1)
	var base_speed := Config.BASE_SPEED * float(builder.cls["speed"])
	check(builder.move_speed() > base_speed * 1.5, "highway boosts speed")
	check(int(builder.gadgets.get("ladder", 0)) == 6 and int(builder.gadgets.get("gate", 0)) == 4, "builder starts with ladders and team gates")
	builder.stamina = 100.0
	builder.stamina = 0.0
	builder.ability_cd = [0.0, 0.0]
	check(m.use_ability(builder, 0, aim) != "", "abilities need stamina")
	end(m)


func test_class_permissions() -> void:
	var m := new_match()
	var r := m.spawn_rat(0, "scout", false)
	check(m.try_change_class(r, "maestro") != "" and r.class_id == "scout", "clients cannot grant themselves Chisel Maestro in a race")
	check(m.try_change_class(r, "builder") == "" and r.class_id == "builder", "class change works at base")
	check(int(r.gadgets.get("ladder", 0)) == 6, "new class grants its kit once")
	r.gadgets["ladder"] = 0
	check(m.try_change_class(r, "scout") != "", "class change has a cooldown")
	r.class_cd = 0.0
	m.try_change_class(r, "scout")
	r.class_cd = 0.0
	m.try_change_class(r, "builder")
	check(int(r.gadgets.get("ladder", 0)) == 0, "kit cannot be farmed by re-picking a class")
	r.class_cd = 0.0
	r.position = Vector3(40, 40, 10)
	check(m.try_change_class(r, "digger") != "", "class change only at base")
	end(m)


func test_win_condition() -> void:
	var m := new_match({"goal": 2})
	var wins: Array[int] = []
	m.won.connect(func(team: int) -> void: wins.append(team))
	var r := m.spawn_rat(1, "digger", false)
	r.carried = 1
	run(m, 0.2)
	check(m.scores[1] == 1 and not m.over, "first deposit does not end the match")
	r.carried = 1
	run(m, 0.2)
	check(m.over and m.winner == 1 and wins == [1], "reaching the goal wins exactly once")
	r.carried = 1
	run(m, 0.2)
	check(m.scores[1] == 2 and wins.size() == 1, "no scoring after the match ends")
	check(not m.try_dig(r, r.feet_cell() + Vector3i(1, 0, 0)), "no digging after the match ends")
	end(m)


func test_save_load() -> void:
	var m := new_match()
	var path := "user://test_maps/roundtrip.bwmap"
	m.world.set_block(Vector3i(40, 40, 10), Blocks.CHEESE)
	check(m.world.save_to(path), "map saves")
	var snapshot := m.world.data.duplicate()
	m.world.set_block(Vector3i(40, 40, 10), Blocks.AIR)
	m.world.set_block(Vector3i(41, 40, 10), Blocks.STONE)
	check(m.world.load_from(path) and m.world.data == snapshot, "map loads back identically")
	check(m.world.cheese_cells.has(Vector3i(40, 40, 10)), "cheese index rebuilt after load")
	var f := FileAccess.open("user://test_maps/garbage.bwmap", FileAccess.WRITE)
	f.store_string("this is not a map")
	f.close()
	check(not m.world.load_from("user://test_maps/garbage.bwmap") and m.world.data == snapshot, "malformed save is rejected without touching the world")
	check(not m.world.load_from("user://test_maps/nope.bwmap"), "missing file is handled")
	end(m)


func test_free_build() -> void:
	var m := new_match({"mode": "free"})
	var r := m.spawn_rat(0, "maestro", false)
	check(r.class_id == "maestro", "Free Build hands out the creative class")
	r.position = Vector3(40, 40, 10)
	check(m.try_place_mat(r, Vector3i(41, 40, 10), "obsidian") == "", "unlimited materials")
	check(m.try_place_gadget(r, Vector3i(42, 40, 10), "tnt") == "", "unlimited gadgets")
	check(m.try_buy(r, "gate") == "", "workshop is free and remote")
	r.flying = true
	r.jump_held = true
	run(m, 0.5)
	check(r.position.y > 43.0, "creative flight")
	r.carried = 1
	r.position = MapGenerator.spawn_point(0)
	run(m, 0.2)
	check(m.scores[0] == 0 and not m.over, "Free Build has no scoring")
	end(m)


func test_vault_raid() -> void:
	var m := new_match({"goal": 10})
	var thief := m.spawn_rat(1, "scout", false)
	var guard := m.spawn_rat(0, "scout", false)
	guard.position = Vector3(30, 40, 10)
	flat_arena(m, ARENA)
	guard.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var toasts: Array[String] = []
	m.toast.connect(func(text: String, _team: int) -> void: toasts.append(text))
	thief.position = MapGenerator.spawn_point(0)
	run(m, 4.0)
	check(thief.carried == 0 and m.scores[0] == 0, "an empty vault cannot be raided")
	m.scores[0] = 3
	var before := total_cheese(m)
	run(m, 1.0)
	check(thief.raid_t > 0.5 and thief.carried == 0, "raid is a channel, not instant")
	check(toasts.size() == 1 and toasts[0].contains("ALARM"), "everyone is warned once when a raid starts")
	var marked := false
	for mk in m.markers:
		marked = marked or (int(mk["team"]) == 0 and String(mk["text"]) == "RAID!")
	check(marked, "defenders get a marker on their vault")
	run(m, Config.RAID_TIME - 0.9)
	check(thief.carried == 1 and m.scores[0] == 2, "after %.0f s one banked cheese is lifted" % Config.RAID_TIME)
	check(total_cheese(m) == before, "the stolen cheese is moved, not created")
	# a defender at home freezes the raid
	guard.position = MapGenerator.spawn_point(0, 2)
	var t := thief.raid_t
	run(m, 4.0)
	check(thief.carried == 1 and thief.raid_t <= t + 0.05, "a defender standing in the base locks the vault")
	# a bonk interrupts and the thief drops loot inside the base; capacity limits the haul
	guard.position = thief.position + Vector3(0.8, 0, 0)
	check(m.try_bonk(guard, thief), "defender bonks the thief")
	m.step(DT)
	check(thief.carried == 0 and thief.raid_t == 0.0, "bonk interrupts the raid and shakes the cheese loose")
	check(total_cheese(m) == before, "still conserved after the scuffle")
	guard.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	m.pickups.clear()
	m.scores[0] = 3
	before = total_cheese(m)
	thief.position = MapGenerator.spawn_point(0)
	thief.knock = 0.0
	thief.vel = Vector3.ZERO
	run(m, Config.RAID_TIME * 4.0)
	check(thief.carried == thief.capacity() and m.scores[0] == 3 - thief.capacity(), "a thief can only take what it can carry (%d)" % thief.carried)
	check(total_cheese(m) == before, "conserved")
	# the thief still has to get home with it
	thief.position = MapGenerator.spawn_point(1)
	run(m, 0.2)
	check(m.scores[1] == thief.capacity() and thief.carried == 0, "stolen cheese scores when banked at home")
	# own base is never "raided"
	m.scores[1] = 5
	run(m, 4.0)
	check(m.scores[1] == 5 and thief.carried == 0, "standing in your own base does nothing")
	end(m)


func test_digger_power() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var d := arena_rat(m, 0, "digger")
	var cell := ARENA + Vector3i(1, 0, 0)
	for pair: Array in [[Blocks.STONE, 4], [Blocks.SCRAP, 5], [Blocks.OBSIDIAN, 12], [Blocks.CHEESE, 3]]:
		m.world.set_block(cell, int(pair[0]))
		var n := 0
		while m.world.get_cell(cell) == int(pair[0]) and n < 40:
			d.dig_cd = 0.0
			m.try_dig(d, cell)
			n += 1
		check(n == int(pair[1]), "digger's swing hits as hard as everyone's: %s in %d swings (%d)" % [Blocks.block_name(int(pair[0])), int(pair[1]), n])
	# ...it just swings faster
	var s := arena_rat(m, 0, "scout", Vector3(0, 0, 2))
	var counts := {}
	for r: Rat in [d, s]:
		r.dig_cd = 0.0
		var n := 0
		for i in 180:
			m.step(DT)
			m.world.set_block(cell, Blocks.OBSIDIAN)
			if m.try_dig(r, cell):
				n += 1
		counts[r.class_id] = n
	check(int(counts["digger"]) >= 11 and int(counts["digger"]) <= 13 and int(counts["scout"]) <= 10,
		"a Digger swings about 4 times a second, others 3 (%d vs %d in 3 s)" % [counts["digger"], counts["scout"]])
	end(m)


func test_water_exit() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	# a pond flush with the ground, like the generated ones: 3 deep, 5 wide
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var inside := absi(dx) <= 2 and absi(dz) <= 2
			for dy in range(-3, 0):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.WATER if inside else Blocks.STONE)
			m.world.set_block(ARENA + Vector3i(dx, -4, dz), Blocks.STONE)
	for cls: String in ["scout", "digger"]:
		var r := arena_rat(m, 0, cls, Vector3(0, -2.5, 0))
		run(m, 0.5)
		check(r.in_water, "%s is swimming" % cls)
		r.jump_held = true
		r.wish = Vector3(1, 0, 0)
		var guard := 0
		while r.position.x < ARENA.x + 4.0 and guard < 400:
			m.step(DT)
			guard += 1
		r.jump_held = false
		r.wish = Vector3.ZERO
		run(m, 0.6)
		check(r.position.x > ARENA.x + 3.0 and r.position.y > ARENA.y - 0.05 and r.on_floor, "%s holds Space and climbs out onto the bank (x=%.1f y=%.2f)" % [cls, r.position.x - ARENA.x, r.position.y - ARENA.y])
		# a single tap at the surface also works
		r.position = Vector3(ARENA) + Vector3(0.5, -1.0, 0.5)
		r.vel = Vector3.ZERO
		run(m, 0.3)
		r.jump_held = true
		var top := -9.0
		for i in 90:
			m.step(DT)
			top = maxf(top, r.position.y - ARENA.y)
		r.jump_held = false
		check(top > 0.4, "%s leaps clear of the surface (feet %.2f above the bank)" % [cls, top])
		r.position = Vector3(ARENA) + Vector3(6.5, 0, 6.5 if cls == "scout" else 5.0)
	end(m)


func test_lava_flows() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	for i in 60:
		m.step(0.5)     # let generated pools settle before counting
	# a walled tank of lava two blocks above the floor
	var tank := ARENA + Vector3i(0, 2, 0)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			m.world.set_block(tank + Vector3i(dx, -1, dz), Blocks.STONE)
			if dx != 0 or dz != 0:
				m.world.set_block(tank + Vector3i(dx, 0, dz), Blocks.STONE)
	m.world.set_block(tank, Blocks.LAVA)
	run(m, 3.0)
	var count := func() -> int:
		var n := 0
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				for dy in range(0, 4):
					if m.world.get_cell(ARENA + Vector3i(dx, dy, dz)) == Blocks.LAVA:
						n += 1
		return n
	check(count.call() == 1, "contained lava stays put")
	m.world.set_block(tank + Vector3i(1, 0, 0), Blocks.AIR)    # break the tank wall
	run(m, 1.2)
	check(m.world.get_cell(tank + Vector3i(1, 0, 0)) == Blocks.LAVA, "lava flows into the gap")
	run(m, 6.0)
	check(m.world.get_cell(ARENA + Vector3i(2, 0, 0)) == Blocks.LAVA, "then pours down over the edge")
	check(m.world.get_cell(ARENA + Vector3i(4, 0, 0)) == Blocks.LAVA, "and spreads across the floor")
	var n1: int = count.call()
	run(m, 10.0)
	check(count.call() == n1 and n1 < 60, "the flow comes to rest instead of flooding forever (%d blocks)" % n1)
	check(m.world.get_cell(ARENA + Vector3i(8, 0, 0)) != Blocks.LAVA, "spread is limited to a few blocks from where it lands")
	# plugging and hazards
	var r := arena_rat(m, 0, "scout", Vector3(-6, 0, 0))
	r.mats["dirt"] = 5
	r.position = Vector3(ARENA) + Vector3(5.5, 0, 3.5)
	run(m, 0.2)
	var lava_cell := Vector3i.ZERO
	for dz in range(0, 4):
		if m.world.get_cell(ARENA + Vector3i(4, 0, dz)) == Blocks.LAVA:
			lava_cell = ARENA + Vector3i(4, 0, dz)
	check(m.try_place_mat(r, lava_cell, "dirt") == "", "lava can be plugged with a block")
	r.carried = 1
	r.position = Vector3(ARENA) + Vector3(3.5, 0.2, 0.5)
	m.step(DT)
	check(r.vel.y > 5.0 and r.carried == 1 and not m.in_base(r) and r.lava_strikes == 1, "the first touch of lava bounces you out, cheese and all")
	var safe := Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	run(m, 0.3)
	r.position = Vector3(ARENA) + Vector3(3.5, 0.2, 0.5)
	m.step(DT)
	check(r.carried == 1 and not m.in_base(r), "no second strike while you are still bouncing out")
	r.position = safe
	r.vel = Vector3.ZERO
	run(m, 1.0)
	var cheese_before := m.pickups.size()
	r.position = Vector3(ARENA) + Vector3(3.5, 0.2, 0.5)
	m.step(DT)
	check(r.vel.y > 5.0 and r.carried == 0 and m.pickups.size() >= cheese_before + 1, "a second touch bounces you and spills your cheese right there")
	check(not m.in_base(r), "... and only then")
	run(m, 1.0)
	check(m.in_base(r) and r.lava_strikes == 0, "you are sent home (nobody dies)")
	# generated pools exist on both halves
	var per_half := [0, 0]
	var fresh := new_match()
	for i in fresh.world.data.size():
		if fresh.world.data[i] == Blocks.LAVA and i / (VoxelWorld.SX * VoxelWorld.SZ) >= 5:
			per_half[0 if i % VoxelWorld.SX < VoxelWorld.SX / 2 else 1] += 1
	check(per_half[0] > 20 and per_half[0] == per_half[1], "underground lava pools are generated and mirrored (%d per side)" % per_half[0])
	end(fresh)
	end(m)


func test_water_flows() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 9)
	for i in 60:
		m.step(0.5)
	var tank := ARENA + Vector3i(0, 2, 0)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			m.world.set_block(tank + Vector3i(dx, -1, dz), Blocks.STONE)
			if dx != 0 or dz != 0:
				m.world.set_block(tank + Vector3i(dx, 0, dz), Blocks.STONE)
	m.world.set_block(tank, Blocks.WATER)
	run(m, 2.0)
	var count := func() -> int:
		var n := 0
		for dx in range(-9, 10):
			for dz in range(-9, 10):
				for dy in range(0, 4):
					if m.world.get_cell(ARENA + Vector3i(dx, dy, dz)) == Blocks.WATER:
						n += 1
		return n
	check(count.call() == 1, "contained water stays put")
	m.world.set_block(tank + Vector3i(1, 0, 0), Blocks.AIR)
	run(m, 0.6)
	check(m.world.get_cell(tank + Vector3i(1, 0, 0)) == Blocks.WATER, "water flows into the gap")
	run(m, 5.0)
	check(m.world.get_cell(ARENA + Vector3i(2, 0, 0)) == Blocks.WATER, "then pours down over the edge")
	check(m.world.get_cell(ARENA + Vector3i(6, 0, 0)) == Blocks.WATER, "water runs further than lava (reach %d vs %d)" % [LiquidFlow.WATER_REACH, LiquidFlow.LAVA_REACH])
	var n1: int = count.call()
	run(m, 8.0)
	check(count.call() == n1 and n1 < 140, "the flood comes to rest (%d blocks)" % n1)
	check(m.world.get_cell(ARENA + Vector3i(9, 0, 0)) != Blocks.WATER, "spread is limited")
	# a rat can wade through it and plug it like any liquid
	var r := arena_rat(m, 0, "scout", Vector3(4, 0, 0))
	r.mats["dirt"] = 5
	run(m, 0.3)
	check(r.in_water or m.world.block_at(r.position + Vector3(0, 0.1, 0)) == Blocks.WATER, "flowed water is real water to a rat")
	check(m.try_place_mat(r, ARENA + Vector3i(5, 0, 1), "dirt") == "" or m.world.get_cell(ARENA + Vector3i(5, 0, 1)) != Blocks.WATER, "water can be plugged with a block")
	end(m)
	# lava meets water -> stone, from either side
	var q := new_match()
	flat_arena(q, ARENA, 6)
	for i in 60:
		q.step(0.5)
	var lava_cell := ARENA + Vector3i(-4, 0, -4)
	q.world.set_block(lava_cell, Blocks.LAVA)
	run(q, 3.0)
	var lava_n := 0
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			if q.world.get_cell(ARENA + Vector3i(dx, 0, dz)) == Blocks.LAVA:
				lava_n += 1
	q.world.set_block(ARENA + Vector3i(-1, 2, -1), Blocks.WATER)    # a waterfall beside the lava
	run(q, 6.0)
	var lava_left := 0
	var stone := 0
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			var id := q.world.get_cell(ARENA + Vector3i(dx, 0, dz))
			if id == Blocks.LAVA:
				lava_left += 1
			elif id == Blocks.STONE:
				stone += 1
	check(lava_n > 1, "the lava spread first (%d cells)" % lava_n)
	check(stone > 0 and lava_left < lava_n, "where water meets lava it hardens to stone (%d stone, lava %d -> %d)" % [stone, lava_n, lava_left])
	end(q)


func test_ladder_stack_and_floor_gadgets() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	run(m, 0.2)
	r.equipped = "ladder"
	var base := ARENA + Vector3i(2, 0, 0)
	var look := Vector3(1, 0, 0)
	check(m.try_use_equipped(r, {"cell": base + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, look, false) == "", "first ladder placed on the floor")
	# aim at the top half -> goes on top of the stack, wherever its top is
	for i in 3:
		check(m.try_use_equipped(r, {"cell": base, "normal": Vector3i(-1, 0, 0), "point": Vector3(base) + Vector3(0, 0.8, 0.5)}, look, false) == "", "extend upward")
	var h := 0
	while m.world.get_cell(base + Vector3i(0, h, 0)) == Blocks.LADDER:
		h += 1
	check(h == 4, "aiming at the top half stacks ladders upward (%d tall)" % h)
	check(int(r.gadgets["ladder"]) == 2, "each one is paid for")
	# a shaft below: aim at the bottom half -> goes under the stack
	for dy in range(-3, 0):
		m.world.set_block(base + Vector3i(0, dy, 0), Blocks.AIR)
	check(m.try_use_equipped(r, {"cell": base, "normal": Vector3i(-1, 0, 0), "point": Vector3(base) + Vector3(0, 0.2, 0.5)}, look, false) == "", "extend downward")
	check(m.world.get_cell(base + Vector3i(0, -1, 0)) == Blocks.LADDER and m.world.get_cell(base + Vector3i(0, 4, 0)) == Blocks.AIR, "aiming at the bottom half adds below the stack")
	m.world.set_block(base + Vector3i(0, 4, 0), Blocks.STONE)
	check(m.try_use_equipped(r, {"cell": base, "normal": Vector3i(-1, 0, 0), "point": Vector3(base) + Vector3(0, 0.9, 0.5)}, look, false) != "" and int(r.gadgets["ladder"]) == 1, "a blocked stack refuses and costs nothing")
	# conveyors and highways are thin layers that lie ON the aimed floor block
	r.gadgets["conveyor"] = 3
	r.gadgets["highway"] = 2
	r.equipped = "conveyor"
	var floor_cell := ARENA + Vector3i(0, -1, 2)
	var belt_cell := floor_cell + Vector3i(0, 1, 0)
	var stone_before := int(r.mats["stone"])
	var aim := {"cell": floor_cell, "normal": Vector3i(0, 1, 0)}
	check(m.try_use_equipped(r, aim, look, false, Vector3(0, 0, -1)) == "", "conveyor placed")
	check(m.world.get_cell(belt_cell) == Blocks.CONV_ZN and m.world.get_cell(floor_cell) == Blocks.STONE, "a thin belt lies on the floor block; the block itself stays")
	check(int(r.mats["stone"]) == stone_before, "nothing is dug out for it")
	check(m.try_use_equipped(r, {"cell": belt_cell, "normal": Vector3i(0, 1, 0)}, look, false, Vector3(0, 0, -1)) != "" and m.world.get_cell(belt_cell + Vector3i(0, 1, 0)) == Blocks.AIR, "pointing at a belt never stacks another above it")
	for pair: Array in [[Vector3(1, 0, 0), Blocks.CONV_XP], [Vector3(-1, 0, 0), Blocks.CONV_XN], [Vector3(0, 0, 1), Blocks.CONV_ZP]]:
		r.gadgets["conveyor"] = 3
		var c2 := floor_cell + Vector3i(2, 0, 0)
		m.world.set_block(c2 + Vector3i(0, 1, 0), Blocks.AIR)
		m.try_use_equipped(r, {"cell": c2, "normal": Vector3i(0, 1, 0)}, look, false, pair[0])
		check(m.world.get_cell(c2 + Vector3i(0, 1, 0)) == int(pair[1]), "conveyor runs toward the chosen edge %s" % str(pair[0]))
	r.yaw = PI   # facing +Z
	m.world.set_block(belt_cell + Vector3i(2, 0, 0), Blocks.AIR)
	m.try_use_equipped(r, {"cell": floor_cell + Vector3i(2, 0, 0), "normal": Vector3i(0, 1, 0)}, look, false)
	check(m.world.get_cell(belt_cell + Vector3i(2, 0, 0)) == Blocks.CONV_ZP, "with no edge given it falls back to the rat's facing")
	r.equipped = "highway"
	check(m.try_use_equipped(r, {"cell": ARENA + Vector3i(-1, -1, 0), "normal": Vector3i(0, 1, 0)}, look, false) == "", "highway placed")
	check(m.world.get_cell(ARENA + Vector3i(-1, 0, 0)) == Blocks.HIGHWAY and m.world.get_cell(ARENA + Vector3i(-1, -1, 0)) == Blocks.STONE, "a highway lies on top of the block's face; the block itself stays")
	# aimed at a wall face it still goes in the free cell next to it
	m.world.set_block(ARENA + Vector3i(3, 0, 3), Blocks.STONE)
	check(m.try_use_equipped(r, {"cell": ARENA + Vector3i(3, 0, 3), "normal": Vector3i(-1, 0, 0)}, look, false) == "" and m.world.get_cell(ARENA + Vector3i(2, 0, 3)) == Blocks.HIGHWAY, "on a side face the gadget goes beside the block")
	r.gadgets["highway"] = 1
	check(m.try_use_equipped(r, {"cell": Vector3i(8, MapGenerator.GROUND - 1, 10), "normal": Vector3i(0, 1, 0)}, look, false) != "" and int(r.gadgets["highway"]) == 1, "base floor cannot be converted")
	end(m)


func test_angle_spring() -> void:
	## The Angle Spring throws whatever lands on it up and out, toward the edge
	## of the square it was aimed at when it was placed (the conveyor's aim):
	## rats, loose cheese, Moon Cheese (an Express gizmo) and Mobile TNT.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout")
	var look := Vector3(0, -0.5, -1).normalized()
	check(ClassDefs.GADGETS.has("aspring") and PlayerController.GIZMOS.has("aspring") and not ClassDefs.shop_item("aspring").is_empty(), "the Angle Spring is in the Workshop and the Gizmos pocket")
	check(Blocks.COUNT <= 256, "block ids still fit a byte (%d)" % Blocks.COUNT)
	# placed like a conveyor: it faces the edge you aim at
	r.gadgets["aspring"] = 4
	r.equipped = "aspring"
	var floor_cell := ARENA + Vector3i(0, -1, 2)
	var pad := floor_cell + Vector3i(0, 1, 0)
	for pair: Array in [[Vector3(-1, 0, 0), Blocks.ASPRING_XN], [Vector3(0, 0, 1), Blocks.ASPRING_ZP], [Vector3(0, 0, -1), Blocks.ASPRING_ZN], [Vector3(1, 0, 0), Blocks.ASPRING_XP]]:
		m.world.set_block(pad, Blocks.AIR)
		check(m.try_use_equipped(r, {"cell": floor_cell, "normal": Vector3i(0, 1, 0)}, look, false, pair[0]) == "" and m.world.get_cell(pad) == int(pair[1]), "an Angle Spring faces the chosen edge %s" % str(pair[0]))
		check(Blocks.angle_spring_dir(int(pair[1])) == pair[0] and Blocks.angle_spring_dir(Blocks.rotate180(int(pair[1]))) == -(pair[0] as Vector3), "and its block knows that direction (and turns with the map)")
	check(int(m.gizmo_team.get(pad, -1)) == 0, "it is its team's contraption (Cheese Express)")
	# a rat that lands on it is thrown up and out (+X here), with no steering needed
	r.position = Vector3(pad) + Vector3(0.5, 1.6, 0.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3.ZERO
	var top := 0.0
	var landed_x := 0.0
	for i in 240:
		m.step(DT)
		top = maxf(top, r.position.y - (pad.y + 1))
		if i > 30 and r.on_floor:
			landed_x = r.position.x - (pad.x + 0.5)
			break
	check(top > 2.0 and top < 4.5, "it throws a rat up (%.1f blocks)" % top)
	check(landed_x > 5.0 and landed_x < 13.0 and absf(r.position.z - (pad.z + 0.5)) < 0.6, "and out along its direction (%.1f blocks, %.2f off line)" % [landed_x, r.position.z - (pad.z + 0.5)])
	# landing: a short skid (about a block and a half at most), not a long slide;
	# the same for a rat holding forward (only the speed over running bleeds off),
	# a machine, loose cheese and Moon Cheese
	run(m, 1.0)
	var skid := r.position.x - (pad.x + 0.5) - landed_x
	check(skid < 1.5 and Vector3(r.vel.x, 0, r.vel.z).length() < 0.1, "a rat skids to a stop (%.2f blocks)" % skid)
	r.position = Vector3(pad) + Vector3(0.5, 1.6, 0.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3(1, 0, 0)
	var run_land := -1.0
	var run_skid := -1.0
	for i in 240:
		m.step(DT)
		if i > 30 and r.on_floor and run_land < 0.0:
			run_land = r.position.x
		if run_land >= 0.0 and Vector3(r.vel.x, 0, r.vel.z).length() <= r.move_speed() + 0.6:
			run_skid = r.position.x - run_land
			break
	check(run_skid >= 0.0 and run_skid < 1.5, "holding forward, it is back to running speed within a block and a half (%.2f)" % run_skid)
	r.wish = Vector3.ZERO
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	r.vel = Vector3.ZERO
	var mob := Automaton.new()
	mob.setup_auto(m.world, 7, MenagerieSystem.ROSTER.keys()[0])
	mob.position = Vector3(pad) + Vector3(0.5, 1.6, 0.5)
	var mob_land := -1.0
	var mob_skid := -1.0
	for i in 300:
		mob.step(DT)
		if i > 30 and mob.on_floor and mob_land < 0.0:
			mob_land = mob.position.x
		if mob_land >= 0.0 and Vector3(mob.vel.x, 0, mob.vel.z).length() <= mob.move_speed() + 0.6:
			mob_skid = mob.position.x - mob_land
			break
	check(mob_land > pad.x + 5.0 and mob_skid >= 0.0 and mob_skid < 1.5, "a machine is thrown too, and skids just as short (%.2f)" % mob_skid)
	for kind: String in ["cheese", "moon"]:
		var sk := m.spawn_pickup(kind, Vector3(pad) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
		sk.lock_id = r.id
		sk.lock_t = 99.0
		var sl := -1.0
		for i in 300:
			m.step(DT)
			if i > 20 and sl < 0.0 and absf(sk.vel.y) < 0.2 and sk.pos.y < pad.y + 0.6:
				sl = sk.pos.x
			if sl >= 0.0 and Vector3(sk.vel.x, 0, sk.vel.z).length() < 0.1:
				break
		check(sl > pad.x + 5.0 and sk.pos.x - sl < 0.1, "%s stops where it lands: no skid (%.2f)" % [kind, sk.pos.x - sl])
		m.pickups.erase(sk)
	# loose cheese: thrown the same way, and it starts a Cheese Express run
	var c := m.spawn_pickup("cheese", Vector3(pad) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	c.lock_id = r.id
	c.lock_t = 99.0
	var ctop := 0.0
	for i in 90:
		m.step(DT)
		ctop = maxf(ctop, c.pos.y - (pad.y + 1))
	check(ctop > 2.0 and c.pos.x > pad.x + 5.0 and absf(c.pos.z - (pad.z + 0.5)) < 0.6, "loose cheese is thrown up and out (%.1f up, x +%.1f)" % [ctop, c.pos.x - pad.x - 0.5])
	check(c.express and c.express_n == 1, "and that is an Express gizmo touch")
	# Moon Cheese too (it only moves for gizmos)
	var moon := m.spawn_pickup("moon_big", Vector3(pad) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	run(m, 1.2)
	check(moon.pos.x > pad.x + 5.0 and moon.express, "the Celestial Moon Cheese is thrown too (x +%.1f)" % (moon.pos.x - pad.x - 0.5))
	# and Mobile TNT
	var s := drop_stick(m, Vector3(pad) + Vector3(0.5, 1.5, 0.5))
	run(m, 0.8)
	check(s.pos.x > pad.x + 3.0, "Mobile TNT is thrown along it as well (x +%.1f)" % (s.pos.x - pad.x - 0.5))
	m.dynamite.sticks.clear()
	# the model: built facing +X and turned, inside its block (the pad reaches the top)
	var bx := GizmoModels.boxes(Blocks.ASPRING_XP)
	var bz := GizmoModels.boxes(Blocks.ASPRING_ZN)
	var high_x := 0.0
	var high_z := 0.0
	var inside := bx.size() == bz.size() and bx.size() > 8
	for b: Array in bx:
		if (b[1] as Vector3).y > 0.99:
			high_x = ((b[0] as Vector3).x + (b[1] as Vector3).x) * 0.5
	for b: Array in bz:
		inside = inside and (b[0] as Vector3).x >= -0.02 and (b[1] as Vector3).x <= 1.02 and (b[0] as Vector3).z >= -0.02 and (b[1] as Vector3).z <= 1.02
		if (b[1] as Vector3).y > 0.99:
			high_z = ((b[0] as Vector3).z + (b[1] as Vector3).z) * 0.5
	check(inside and high_x < 0.4 and high_z > 0.6, "its pad leans the way it throws: the high side is at the back (%.2f, %.2f)" % [high_x, high_z])
	check(PawProps.KIND.has("aspring") and IconSheet.IDS.has("aspring"), "it has a paw prop and an icon")
	end(m)


func test_thin_belt_in_low_tunnel() -> void:
	## A conveyor is a thin belt on the floor of its own cell, so it works in
	## a tunnel one block tall: a rat walks onto it and rides it, loose cheese
	## rides it, you can point at it (even the one you stand on) and dig it up.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	check(Blocks.SOLID[Blocks.CONV_XP] == 0 and Blocks.BELT_H <= 0.1, "a belt is a thin strip (%.2f of a block), not a block" % Blocks.BELT_H)
	# a tunnel one block tall along +X, six long, with a belt on its floor
	for i in 6:
		for dz in [-1, 0, 1]:
			m.world.set_block(ARENA + Vector3i(i, 1, 5 + dz), Blocks.STONE)
		m.world.set_block(ARENA + Vector3i(i, 0, 4), Blocks.STONE)
		m.world.set_block(ARENA + Vector3i(i, 0, 6), Blocks.STONE)
		m.world.set_block(ARENA + Vector3i(i, 0, 5), Blocks.CONV_XP)
	# the rat walks in from the open floor: it steps up onto the belt under the roof
	r.position = Vector3(ARENA) + Vector3(-0.6, 0, 5.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3(1, 0, 0)
	run(m, 0.35)
	r.wish = Vector3.ZERO
	check(r.position.x > ARENA.x + 0.2 and absf(r.position.y - (ARENA.y + Blocks.BELT_H)) < 0.03, "a rat steps onto the belt inside a one-tall tunnel (x %.2f, y +%.3f)" % [r.position.x - ARENA.x, r.position.y - ARENA.y])
	var x0 := r.position.x
	run(m, 1.0)
	check(r.position.x > x0 + Config.CONVEYOR_SPEED * 0.7 and r.position.y < ARENA.y + 0.2 and not r.blocked(), "and the belt carries it along the tunnel (+%.2f)" % (r.position.x - x0))
	# loose cheese rides it too, resting on the belt
	var p := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.4, 5.5), Vector3.ZERO)
	p.lock_id = r.id
	p.lock_t = 99.0
	run(m, 0.25)
	check(absf(p.pos.y - (ARENA.y + Blocks.BELT_H + 0.15)) < 0.02, "loose cheese rests on the belt's top (+%.3f)" % (p.pos.y - ARENA.y))
	run(m, 1.0)
	check(p.pos.x > ARENA.x + 2.0 and p.pos.y < ARENA.y + 0.5, "and rides it through the tunnel (x %.2f)" % (p.pos.x - ARENA.x))
	run(m, 1.5)
	check(p.pos.x > ARENA.x + 6.0 and absf(p.pos.y - (ARENA.y + 0.15)) < 0.02, "it rolls off the end onto the floor (x %.2f, y +%.3f)" % [p.pos.x - ARENA.x, p.pos.y - ARENA.y])
	# pointing: over the belt the ray passes; down at it, it hits with an up normal
	var open_belt := ARENA + Vector3i(-3, 0, -3)
	m.world.set_block(open_belt, Blocks.CONV_ZP)
	var over := m.world.raycast(Vector3(open_belt) + Vector3(-1.5, 0.6, 0.5), Vector3(1, 0, 0), 6.0)
	check(over.is_empty() or over["cell"] != open_belt, "a level look over a belt goes past it")
	var down := m.world.raycast(Vector3(open_belt) + Vector3(-1.5, 0.8, 0.5), Vector3(1.8, -0.75, 0).normalized(), 6.0)
	check(not down.is_empty() and down["cell"] == open_belt and down["normal"] == Vector3i(0, 1, 0), "looking down at a belt points at it, from above")
	var own := m.world.raycast(Vector3(open_belt) + Vector3(0.5, 0.75, 0.5), Vector3(0.2, -1, 0).normalized(), 6.0)
	check(not own.is_empty() and own["cell"] == open_belt, "and so does looking down at the belt you stand on")
	# a rat standing where a belt is laid just ends up on top of it
	r.position = Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	r.vel = Vector3.ZERO
	run(m, 0.1)
	m.world.set_block(ARENA + Vector3i(-6, 0, -6), Blocks.CONV_ZN)
	run(m, 0.1)
	check(absf(r.position.x - (ARENA.x - 5.5)) < 0.3 and r.position.y < ARENA.y + 0.2 and not r.blocked(), "a belt laid under a rat lifts it onto the belt, in place")
	# dug up, the belt comes back as an item and its floor block stays
	r.gadgets["conveyor"] = 0
	r.position = Vector3(ARENA) + Vector3(-2.5, 0, -1.5)
	var n := 0
	while m.world.get_cell(open_belt) != Blocks.AIR and n < 12:
		r.dig_cd = 0.0
		m.try_dig(r, open_belt)
		n += 1
	run(m, 0.5)
	check(m.world.get_cell(open_belt) == Blocks.AIR and m.world.get_cell(open_belt + Vector3i(0, -1, 0)) == Blocks.STONE, "digging a belt takes the belt, not the floor under it")
	end(m)


func test_team_block_and_builder() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var b := arena_rat(m, 0, "builder")
	var foe := arena_rat(m, 1, "scout", Vector3(4, 0, 0))
	run(m, 0.2)
	# a bridge of team blocks over a gap
	for dx in range(1, 4):
		for dy in range(-3, 0):
			m.world.set_block(ARENA + Vector3i(dx, dy, 0), Blocks.AIR)
		m.world.set_block(ARENA + Vector3i(dx, -4, 0), Blocks.STONE)
	var placed := 0
	check(int(b.gadgets.get("teamblock", 0)) == 6, "Builders start with 6 team blocks")
	b.equipped = "teamblock"
	for dx in range(1, 4):
		if m.try_use_equipped(b, {"cell": ARENA + Vector3i(dx - 1, -1, 0), "normal": Vector3i(1, 0, 0)}, Vector3(1, 0, 0), false) == "":
			placed += 1
	check(placed == 3 and m.world.get_cell(ARENA + Vector3i(2, -1, 0)) == Blocks.TEAM_BLUE, "Team Blocks are placed from the Q slot")
	check(int(b.gadgets["teamblock"]) == 3, "each one uses a team block")
	b.wish = Vector3(1, 0, 0)
	run(m, 0.45)
	b.wish = Vector3.ZERO
	run(m, 0.3)
	check(b.position.y > ARENA.y - 0.05 and b.position.x > ARENA.x + 1.2, "the owning team walks across")
	foe.position = Vector3(ARENA) + Vector3(2.5, 0.3, 0.5)
	foe.vel = Vector3.ZERO
	run(m, 0.8)
	check(foe.position.y < ARENA.y - 1.5, "the other team falls straight through")
	foe.dig_cd = 0.0
	check(not m.try_dig(foe, ARENA + Vector3i(2, -1, 0)) and m.world.get_cell(ARENA + Vector3i(2, -1, 0)) == Blocks.TEAM_BLUE, "enemies cannot dig it")
	foe.mats["dirt"] = 3
	b.dig_cd = 0.0
	check(m.try_dig(b, ARENA + Vector3i(3, -1, 0)) and m.world.get_cell(ARENA + Vector3i(3, -1, 0)) == Blocks.AIR, "its own team removes it in one hit")
	check(int(b.gadgets["teamblock"]) == 4, "and gets the team block back")
	var pk := m.spawn_pickup("stash", Vector3(ARENA) + Vector3(2.5, 0.6, 0.5), Vector3.ZERO)
	pk.lock_id = b.id
	pk.lock_t = 99.0
	pk.mats = {"dirt": 1}
	run(m, 1.0)
	check(pk.pos.y < ARENA.y - 1.0, "loose objects drop through it as well")
	b.equipped = "teamblock"
	check(m.try_use_equipped(b, {"cell": b.feet_cell() + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false) != "", "cannot be placed inside a teammate")
	var s := arena_rat(m, 0, "scout", Vector3(-3, 0, -3))
	s.position = MapGenerator.spawn_point(0)
	s.scrap = 10
	check(m.try_buy(s, "teamblock") == "" and int(s.gadgets["teamblock"]) == 4 and s.scrap == 6, "any class can buy team blocks in the workshop (4 for 4 scrap)")
	# gates cost scrap; Builders pay less than anyone else
	b.scrap = 10
	check(int(b.gadgets["gate"]) == 4, "Builder starts with team gates")
	var gate_cost := int(ClassDefs.shop_item("gate")["cost"])
	var builder_cost := ClassDefs.price(b.cls, "gate", false)
	check(builder_cost > 0 and builder_cost < gate_cost, "Builders pay for gates, but less (%d vs %d scrap)" % [builder_cost, gate_cost])
	check(m.try_buy(b, "gate") == "" and b.scrap == 10 - builder_cost and int(b.gadgets["gate"]) == 5, "a Builder's gate costs %d scrap" % builder_cost)
	foe.position = MapGenerator.spawn_point(1)
	foe.scrap = gate_cost - 1
	check(m.try_buy(foe, "gate") != "" and foe.scrap == gate_cost - 1, "other classes pay the full %d" % gate_cost)
	foe.scrap = gate_cost
	check(m.try_buy(foe, "gate") == "" and foe.scrap == 0, "and can buy one with it")
	check((b.cls["abilities"] as Array).size() == 1 and b.cls["abilities"][0][0] == "patch", "Builder keeps Patch; Team Block moved to the Q slot (no F ability)")
	end(m)


func test_cheese_no_slide() -> void:
	## Cheese of every kind stops dead where it lands on ordinary ground:
	## thrown at an angle, off an Angle Spring, off a plain spring's hop, off
	## a Wall Spring's kick. On ice it still glides. Scrap keeps its old slide.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	var top := Vector3(ARENA) + Vector3(0.5, 0.15, 0.5)
	for kind: String in ["cheese", MoonCheese.SIDE, MoonCheese.BIG]:
		# thrown hard at an angle
		var p := m.spawn_pickup(kind, top + Vector3(-6, 2.0, 0), Vector3(7, 3, 0))
		p.lock_t = 99.0
		var land := -999.0
		for i in 240:
			m.step(DT)
			if land < -900.0 and p.vel.y == 0.0 and p.pos.y < top.y + 0.05:
				land = p.pos.x
		check(land > -900.0 and absf(p.pos.x - land) < 0.05 and Vector2(p.vel.x, p.vel.z).length() == 0.0, "%s thrown at an angle stops where it lands (%.2f after landing)" % [kind, p.pos.x - land])
		m.pickups.erase(p)
		# off an Angle Spring
		var sp := ARENA + Vector3i(-8, -1, 3)
		m.world.set_block(sp, Blocks.ASPRING_XP)
		m.index_world()
		var q := m.spawn_pickup(kind, Vector3(sp) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
		q.lock_t = 99.0
		var ql := -999.0
		for i in 400:
			m.step(DT)
			if i > 10 and ql < -900.0 and q.vel.y == 0.0 and q.pos.y < top.y + 0.05:
				ql = q.pos.x
		check(ql > sp.x + 5.0 and absf(q.pos.x - ql) < 0.05, "%s off an Angle Spring: no skid (%.2f)" % [kind, q.pos.x - ql])
		m.pickups.erase(q)
		m.world.set_block(sp, Blocks.STONE)
		m.index_world()
	# on ice it still glides
	for dx in range(-6, 6):
		m.world.set_block(ARENA + Vector3i(dx, -1, -4), Blocks.ICE)
	var ic := m.spawn_pickup("cheese", top + Vector3(-6, 0.0, -4), Vector3(4, 0, 0))
	ic.lock_t = 99.0
	run(m, 1.0)
	check(ic.pos.x - (top.x - 6.0) > 3.0 and ic.vel.x > 3.0, "on ice cheese still glides on (%.1f blocks, %.1f fast)" % [ic.pos.x - (top.x - 6.0), ic.vel.x])
	m.pickups.erase(ic)
	# scrap is not cheese: it still slides a little
	var sc := m.spawn_pickup("scrap", top + Vector3(-6, 0.0, 4), Vector3(4, 0, 0))
	sc.lock_t = 99.0
	run(m, 1.0)
	check(sc.pos.x - (top.x - 6.0) > 0.3, "scrap still slides a little (%.2f)" % (sc.pos.x - (top.x - 6.0)))
	end(m)


func test_ice_slides_off_the_end() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 10)
	for dx in range(-6, 1):
		m.world.set_block(ARENA + Vector3i(dx, -1, 0), Blocks.ICE)
	var r := arena_rat(m, 0, "scout", Vector3(-6, 0, 0))
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	while r.position.x < ARENA.x - 0.2:
		m.step(DT)
	r.wish = Vector3.ZERO      # let go just before the last ice block
	var v0 := Vector2(r.vel.x, r.vel.z).length()
	run(m, 0.5)
	check(r.position.x > ARENA.x + 1.6, "a rat slides off the end of the ice instead of stopping at it (%.2f past)" % (r.position.x - ARENA.x - 1.0))
	run(m, 1.5)
	check(Vector2(r.vel.x, r.vel.z).length() < 0.2 and v0 > 3.0, "and comes to rest on normal ground")
	# the same run on stone stops almost at once
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, 4.5)
	r.vel = Vector3.ZERO
	run(m, 0.6)
	r.wish = Vector3(1, 0, 0)
	run(m, 0.8)
	r.wish = Vector3.ZERO
	var x := r.position.x
	run(m, 0.5)
	check(r.position.x - x < 0.5, "ordinary ground still stops you promptly")
	# loose objects
	var pk := m.spawn_pickup("stash", Vector3(ARENA) + Vector3(-5.5, 0.2, 0.5), Vector3(5.0, 0, 0))
	pk.lock_id = r.id
	pk.lock_t = 99.0
	pk.mats = {"dirt": 1}
	run(m, 2.5)
	check(pk.pos.x > ARENA.x + 1.0, "a sliding object leaves the end of the ice (x=%.1f)" % (pk.pos.x - ARENA.x))
	end(m)


func test_painted_blocks() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var cell := ARENA + Vector3i(2, 0, 0)
	r.mats["dirt"] = 0
	check(m.try_place_paint(r, cell, 3) != "", "painted blocks need dirt or stone")
	r.mats["stone"] = 3
	check(m.try_place_paint(r, cell, 3) == "" and m.world.get_cell(cell) == Blocks.PAINT_0 + 3, "places a full block in the chosen colour")
	check(int(r.mats["stone"]) == 2, "with no dirt it costs one stone")
	r.mats["dirt"] = 2
	var pane := cell + Vector3i(0, 0, 2)
	check(m.try_place_paint(r, pane, Blocks.PALETTE_SOLID) == "" and int(r.mats["dirt"]) == 1 and int(r.mats["stone"]) == 2, "dirt is used first")
	check(Blocks.is_glass(m.world.get_cell(pane)) and Blocks.OPAQUE[m.world.get_cell(pane)] == 0 and r.blocked_at(Vector3(pane) + Vector3(0.5, 0, 0.5)), "glass is see-through but solid")
	check(m.try_place_paint(r, cell + Vector3i(0, 1, 0), Blocks.PALETTE_SIZE) != "" and m.try_place_paint(r, cell + Vector3i(0, 1, 0), -1) != "", "colours outside the palette are refused")
	var distinct := {}
	for k in Blocks.PALETTE_SIZE:
		distinct[Blocks.paint_color(k).to_html()] = true
	check(distinct.size() == Blocks.PALETTE_SIZE and Blocks.PALETTE_SIZE >= 36, "%d distinct palette colours" % distinct.size())
	check(Blocks.PALETTE_NAMES.has("Grey") and Blocks.PALETTE_NAMES.has("Light Grey") and Blocks.PALETTE_NAMES.has("Clear Glass"), "greys and clear glass are on the palette")
	check(r.blocked_at(Vector3(cell) + Vector3(0.5, 0, 0.5)), "painted blocks are solid")
	var n := 0
	while m.world.get_cell(cell) != Blocks.AIR and n < 20:
		r.dig_cd = 0.0
		m.try_dig(r, cell)
		n += 1
	check(n == 2 and int(r.mats["dirt"]) == 2 and int(r.mats["stone"]) == 2, "digging one takes 2 hits, like dirt, and gives a dirt back")
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	check(m.try_chisel_add(r, cell, Vector3i(0, 0, 0), "stone", Blocks.PALETTE_SOLID + 2) != "" and m.world.get_cell(cell) == Blocks.AIR, "glass is whole blocks only (no glass microvoxels)")
	# chisel: a painted microvoxel on a block of another material
	var stone := ARENA + Vector3i(2, 0, 2)
	m.world.set_block(stone, Blocks.STONE)
	r.position = Vector3(ARENA) + Vector3(1.5, 0, 1.5)
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	check(m.try_chisel_remove(r, stone, Vector3i(0, 6, 0)) == "", "carve a corner")
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	check(m.try_chisel_add(r, stone, Vector3i(0, 6, 0), "stone", 7) == "", "refill it in blue")
	var mask: PackedByteArray = m.world.micro[stone]
	check(mask[0 + 7 * (0 + 7 * 6)] == 2 + 7 and m.world.micro_count(stone) == 343, "the microvoxel remembers its colour; the block stays carved-with-colour")
	check(m.world.get_cell(stone) == Blocks.STONE, "the parent block is still stone")
	check(r.blocked_at(Vector3(stone) + Vector3(0.5, 0, 0.5)), "coloured microvoxels collide like any other")
	# chisel into empty air creates a painted block
	var air := ARENA + Vector3i(2, 0, -2)
	r.position = Vector3(ARENA) + Vector3(1.5, 0, -1.5)
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	check(m.try_chisel_add(r, air, Vector3i(0, 0, 0), "stone", 1) == "" and m.world.get_cell(air) == Blocks.PAINT_0 + 1 and m.world.micro_count(air) == 1, "chiselling colour into thin air starts a painted block")
	# colours survive save/load and the pantograph
	check(m.world.save_to("user://test_maps/paint.bwmap"), "save")
	m.world.set_block(stone, Blocks.AIR)
	check(m.world.load_from("user://test_maps/paint.bwmap") and (m.world.micro[stone] as PackedByteArray)[0 + 7 * (0 + 7 * 6)] == 9, "painted microvoxels persist through save and load")
	r.position = Vector3(ARENA) + Vector3(1.5, 0, 1.5)
	var res := m.copy_region(r, stone, stone)
	check(res.has("blueprint"), "pantograph copies the painted block")
	if res.has("blueprint"):
		r.mats["stone"] = 5
		var dest := ARENA + Vector3i(0, 0, 3)
		check(m.try_paste(r, res["blueprint"], dest) == "" and (m.world.micro[dest] as PackedByteArray)[0 + 7 * (0 + 7 * 6)] == 9, "and pastes it with its colours")
	end(m)


func test_review_fixes() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 6)
	# a remote player standing on an enemy sticky trap: slowed, but the server
	# has nothing to correct, so no kick storm
	var r := arena_rat(m, 0, "scout")
	run(m, 0.3)
	m.world.set_block(r.feet_cell(), Blocks.STICKY_RED)
	r.net_peer = 7
	r.net_pre = Match.net_state(r)
	var diffs := 0
	for i in 30:
		m.step(DT)
		if Match.net_state(r) != r.net_pre:
			diffs += 1
	check(r.slow > 0.0, "an enemy sticky trap still slows a remote player")
	check(diffs == 0, "and the server sees nothing to correct (%d corrections in 30 ticks)" % diffs)
	r.net_peer = 0
	# a spring landing reported by a remote player is played for everyone
	var ns := NetServer.new()
	ns.m = m
	ns.seats[7] = r
	r.net_peer = 7
	var springs := [0]
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "spring":
			springs[0] += 1)
	var pkt := {"k": r.net_kick, "p": r.position, "v": Vector3.ZERO, "y": 0.0, "f": 1, "s": r.stamina, "fx": ["spring", "bogus"]}
	ns.on_input(7, pkt)
	ns.on_input(7, pkt)   # a spammed claim right after is ignored
	check(springs[0] == 1, "a remote player's spring bounce plays once for everyone (%d)" % springs[0])
	ns.free()
	r.net_peer = 0
	# a forged blueprint without a mask key is refused, not crashed on
	var forged := Blueprint.new()
	forged.size = Vector3i.ONE
	forged.cells.append({"o": Vector3i.ZERO, "id": Blocks.STONE})
	check(forged.validate() != "" and m.try_paste(r, forged, ARENA + Vector3i(3, 0, 3)) != "", "a blueprint entry without a mask is malformed")
	# paint dabs come back as dirt, so carve + dab + break cannot mint stone
	var b := ARENA + Vector3i(2, 0, 2)
	m.world.set_block(b, Blocks.STONE)
	r.position = Vector3(ARENA) + Vector3(1.5, 0, 1.5)
	r.mats["dirt"] = 2
	r.mats["stone"] = 0
	r.micro_bank.clear()
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	m.try_chisel_remove(r, b, Vector3i(0, 6, 0))
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	check(m.try_chisel_add(r, b, Vector3i(0, 6, 0), "stone", 3) == "", "dab of paint into the carved spot")
	var before := int(r.mats["stone"]) * 343 + int(r.micro_bank.get("stone", 0)) + int(r.mats["dirt"]) * 343 + int(r.micro_bank.get("dirt", 0))   # 1 + 685
	for i in 6:
		r.dig_cd = 0.0
		m.try_dig(r, b)
	var stone_after := int(r.mats["stone"]) * 343 + int(r.micro_bank.get("stone", 0))
	var dirt_after := int(r.mats["dirt"]) * 343 + int(r.micro_bank.get("dirt", 0))
	check(m.world.get_cell(b) == Blocks.AIR and stone_after == 343, "breaking it refunds the stone part as stone (%d)" % stone_after)
	# start: 2 dirt blocks (686 micro). Carve (+1 stone), dab (-1 dirt), break: 342 stone + 1 dirt back.
	check(dirt_after == 686 and stone_after + dirt_after == before + 343, "and the dab as dirt: nothing minted (%d dirt, %d stone)" % [dirt_after, stone_after])
	end(m)
	# an online player's replica does not build a map of its own
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	check(rep.world.data.count(Blocks.AIR) == rep.world.data.size(), "a replica waits for the server's world instead of generating one")
	end(rep)


func test_bot_sees_cheese() -> void:
	## A bot next to a cheese block behind a wall digs the wall first; it no
	## longer mines cheese straight through solid stone.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var cheese := ARENA + Vector3i(2, 0, 0)
	var wall := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cheese, Blocks.CHEESE)
	m.world.set_block(wall, Blocks.STONE)
	m.world.set_block(wall + Vector3i(0, 1, 0), Blocks.STONE)
	var bot := m.spawn_rat(0, "digger", true)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var wall_when_mined := -1
	for i in int(12.0 / DT):
		m.step(DT)
		if m.world.get_cell(cheese) != Blocks.CHEESE:
			wall_when_mined = m.world.get_cell(wall)
			break
	check(wall_when_mined != -1, "the bot gets the cheese")
	check(wall_when_mined != Blocks.STONE, "but only after digging through the wall in front of it")
	end(m)


func test_spring_sides_and_cheese() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 1, "scout", Vector3(-6, 0, -6))
	run(m, 0.3)
	var spring := ARENA + Vector3i(0, 0, 0)
	m.world.set_block(spring, Blocks.SPRING)
	# a rat standing right beside the spring is left alone: only landing on top bounces
	r.position = Vector3(spring) + Vector3(1.5, 0, 0.5)
	r.vel = Vector3.ZERO
	r.on_floor = true
	m.step(DT)
	check(r.vel.y < 1.0 and absf(r.vel.x) < 1.0, "a rat beside a spring isn't flung (vel %s)" % str(r.vel))
	var diag := arena_rat(m, 0, "digger", Vector3(-6, 0, 6))
	run(m, 0.3)
	diag.position = Vector3(spring) + Vector3(-0.5, 0, -0.5)    # the diagonal neighbour cell
	diag.vel = Vector3.ZERO
	m.step(DT)
	check(diag.vel.y < 1.0, "nor one at its corner")
	r.position = Vector3(spring) + Vector3(0.5, 2.0, 0.5)       # dropped onto the top
	r.vel = Vector3.ZERO
	r.on_floor = false
	var peak := 0.0
	for i in 20:
		m.step(DT)
		peak = maxf(peak, r.vel.y)
	check(peak > 8.0, "landing on top still bounces (up %.1f)" % peak)
	# loose cheese next to a spring is flung too
	var pk := m.spawn_pickup("cheese", Vector3(spring) + Vector3(0.5, 0.15, 1.5), Vector3.ZERO)
	var top := 0.0
	for i in 40:
		m.step(DT)
		top = maxf(top, pk.pos.y)
	check(top < float(spring.y) + 1.6, "loose cheese resting beside a spring isn't flung either, as a rat isn't (peak %.1f)" % (top - spring.y))
	m.pickups.erase(pk)
	# ...but one rolling into its side hops up onto it, as a rat steps up, and bounces
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)   # (out of the way: no paws to catch it)
	r.vel = Vector3.ZERO
	var roll := m.spawn_pickup("cheese", Vector3(spring) + Vector3(0.5, 0.3, 2.2), Vector3(0, 1.5, -7.0))   # (tossed low: cheese doesn't roll along bare ground)
	top = 0.0
	for i in 60:
		m.step(DT)
		top = maxf(top, roll.pos.y)
	check(top > float(spring.y) + 2.0, "a cheese tossed into a spring's side hops on and is bounced up (peak %.1f)" % (top - spring.y))
	m.pickups.erase(roll)
	# conveyors carry loose cheese
	var belt := ARENA + Vector3i(-4, -1, 4)
	m.world.set_block(belt, Blocks.CONV_XP)
	m.world.set_block(belt + Vector3i(1, 0, 0), Blocks.CONV_XP)
	var ride := m.spawn_pickup("cheese", Vector3(belt) + Vector3(0.3, 1.2, 0.5), Vector3.ZERO)
	run(m, 0.8)
	check(ride.pos.x > float(belt.x) + 1.0, "a conveyor carries loose cheese along (moved %.2f)" % (ride.pos.x - belt.x - 0.3))
	end(m)


func test_trap_durability() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var blue := arena_rat(m, 0, "saboteur")
	var red := arena_rat(m, 1, "digger", Vector3(0, 0, 2))
	run(m, 0.3)
	var digs := func(r: Rat, cell: Vector3i) -> int:
		var n := 0
		while m.world.get_cell(cell) != Blocks.AIR and n < 40:
			r.dig_cd = 0.0
			m.try_dig(r, cell)
			n += 1
		return n
	for kind: String in ["trap", "sticky", "pitfall", "wallspring"]:
		blue.gadgets[kind] = 3
		var own := ARENA + Vector3i(2, 0, -1)
		var theirs := ARENA + Vector3i(2, 0, 1)
		check(m.try_place_gadget(blue, own, kind) == "" and m.try_place_gadget(blue, theirs, kind) == "", "placed two %s" % kind)
		var n_own: int = digs.call(blue, own)
		var n_enemy: int = digs.call(red, theirs)
		var want_enemy := Config.GIZMO_HITS_ENEMY if kind == "wallspring" else Config.TRAP_HITS_ENEMY   # (a Wall Spring is a transport gizmo: 12, like the rest)
		check(n_own == Config.TRAP_HITS_OWN and n_enemy == want_enemy, "%s: %d digs for its own team, %d for the enemy" % [kind, n_own, n_enemy])
	blue.gadgets["trap"] = 1
	var t := ARENA + Vector3i(-2, 0, 0)
	m.try_place_gadget(blue, t, "trap")
	m.blast(Vector3(t) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(m.world.get_cell(t) == Blocks.TRAP_BLUE, "a single blast does not clear a placed trap")
	end(m)


func test_team_stash() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var a := arena_rat(m, 0, "builder")
	var b := arena_rat(m, 0, "scout", Vector3(0, 0, 3))
	var foe := arena_rat(m, 1, "scout", Vector3(4, 0, 0))
	run(m, 0.3)
	check(not m.can_use_stash(a) and m.stash_move(a, "dirt", 5) != "", "away from base, with no stash, there is no pool to use")
	a.gadgets["stash"] = 1
	var st := ARENA + Vector3i(1, 0, 1)
	check(m.try_place_gadget(a, st, "stash") == "" and m.world.get_cell(st) == Blocks.STASH_BLUE, "a team stash is placed")
	a.scrap = 20
	a.mats["stone"] = 7
	check(m.can_use_stash(a) and m.stash_move(a, "scrap", 15) == "" and m.stash_move(a, "stone", 9999) == "", "deposit scrap and all the stone")
	check(a.scrap == 5 and int(a.mats["stone"]) == 0 and int(m.team_bank[0]["scrap"]) == 15 and int(m.team_bank[0]["stone"]) == 7, "the pool holds it")
	check(m.stash_move(a, "cheese", 1) != "", "cheese never goes in a stash")
	check(m.stash_move(b, "scrap", -10) == "" and b.scrap == 16 and int(m.team_bank[0]["scrap"]) == 5, "a teammate takes scrap out (6 + 10)")
	check(m.stash_move(foe, "scrap", -5) != "" and int(m.team_bank[0]["scrap"]) == 5, "the other team cannot use your stash")
	check(m.can_use_stash(foe) == false, "(they are not beside a stash of their own)")
	# at base works too, with no stash nearby
	var c := arena_rat(m, 0, "digger")
	c.position = MapGenerator.spawn_point(0)
	check(m.can_use_stash(c) and m.stash_move(c, "stone", -3) == "" and int(c.mats["stone"]) == 3, "the base reaches the pool as well")
	# only TNT breaks it, 5 blasts, and the pool survives
	for i in 6:
		a.dig_cd = 0.0
		m.try_dig(a, st)
		foe.dig_cd = 0.0
		m.try_dig(foe, st)
	check(m.world.get_cell(st) == Blocks.STASH_BLUE, "digging does not hurt a stash")
	for i in Config.STASH_BLASTS - 1:
		m.blast(Vector3(st) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(m.world.get_cell(st) == Blocks.STASH_BLUE, "it survives %d blasts" % (Config.STASH_BLASTS - 1))
	m.blast(Vector3(st) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(m.world.get_cell(st) == Blocks.AIR, "the %dth blast breaks it" % Config.STASH_BLASTS)
	check(int(m.team_bank[0]["scrap"]) == 5 and int(m.team_bank[0]["stone"]) == 4, "the team pool is untouched")
	end(m)


func test_jetpack_gear() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "scout")
	r.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	var cost := int(ClassDefs.shop_item("jetpack")["cost"])
	r.scrap = cost * 2
	check(r.gear == "" and m.try_buy(r, "jetpack") == "" and r.gear == "jetpack" and r.scrap == cost, "buying a jetpack puts it in the gear slot")
	check(m.try_buy(r, "jetpack") != "" and r.scrap == cost, "you only wear one; buying it again is refused")
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.3)
	var y0 := r.position.y
	r.gear_pressed = true
	run(m, Config.JETPACK_TIME)
	check(r.position.y > y0 + 5.0, "J lifts you (%.1f blocks)" % (r.position.y - y0))
	check(r.gear_cd > Config.JETPACK_COOLDOWN - 0.2 and r.gear_cd <= Config.JETPACK_COOLDOWN + 0.05, "then it cools down for %.0f s" % Config.JETPACK_COOLDOWN)
	run(m, 2.0)
	var y1 := r.position.y
	r.gear_pressed = true
	run(m, 0.5)
	check(r.position.y <= y1 + 0.05, "no second burst while cooling down")
	run(m, Config.JETPACK_COOLDOWN)
	r.gear_pressed = true
	m.step(DT)
	check(r.vel.y >= Config.JETPACK_LIFT - 0.01, "ready again after the cooldown")
	var plain := arena_rat(m, 1, "scout", Vector3(3, 0, 3))
	run(m, 0.3)
	plain.gear_pressed = true
	m.step(DT)
	check(plain.vel.y < 1.0, "no jetpack, no lift")
	end(m)


func trench_around_base(m: Match, team: int, depth: int) -> void:
	## What an enemy did in a playtest: a moat 2 wide all the way around the base.
	var z := MapGenerator.base_zone(team)
	var x0 := int(z.position.x) - 2
	var x1 := int(z.end.x) + 1
	var z0 := int(z.position.z) - 2
	var z1 := int(z.end.z) + 1
	for x in range(x0, x1 + 1):
		for zz in range(z0, z1 + 1):
			var ring := x < int(z.position.x) or x >= int(z.end.x) or zz < int(z.position.z) or zz >= int(z.end.z)
			if not ring or not VoxelWorld.in_bounds(Vector3i(x, 0, zz)):
				continue
			for d in range(1, depth + 1):
				m.world.set_block(Vector3i(x, MapGenerator.GROUND - d, zz), Blocks.AIR)
			for y in range(MapGenerator.GROUND, MapGenerator.GROUND + 4):
				m.world.set_block(Vector3i(x, y, zz), Blocks.AIR)


func test_bot_crosses_trench() -> void:
	for depth in [2, 3, 5]:
		var m := new_match({"seed": 4242})
		trench_around_base(m, 0, depth)
		var bot := m.spawn_rat(0, "scout", true)
		bot.position = MapGenerator.approach_point(0) + Vector3(6, 0, 0)
		bot.carried = 1
		var start := m.scores[0]
		var respawns := [0]
		m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
			if kind == "respawn":
				respawns[0] += 1)
		var t := 0.0
		while t < 45.0 and m.scores[0] == start:
			m.step(DT)
			t += DT
		check(m.scores[0] > start and respawns[0] == 0, "a bot carrying cheese gets home across a %d-deep moat (%.0f s, %d respawns, at %s)" % [depth, t, respawns[0], str(bot.position.floor())])
		end(m)


func test_bots_find_a_way_home() -> void:
	## A bot carrying cheese with a wall its teammates built in the way (it
	## never digs through those) and the other team's traps on the straight
	## line home finds a way round: through the gap, past the traps, home.
	for variant in ["gap", "traps", "both"]:
		var m := new_match({"seed": 4242})
		var ap := Vector3i(MapGenerator.approach_point(0).floor())
		var g := MapGenerator.GROUND
		# flat open ground in front of the base
		for x in range(ap.x - 2, ap.x + 18):
			for z in range(ap.z - 14, ap.z + 15):
				m.world.set_block(Vector3i(x, g - 1, z), Blocks.STONE)
				for y in range(g, g + 7):
					m.world.set_block(Vector3i(x, y, z), Blocks.AIR)
		if variant != "traps":
			# a teammate's wall, 6 high, right across the way, with a gap at one end
			for z in range(ap.z - 14, ap.z + 9):
				for y in range(g, g + 6):
					var c := Vector3i(ap.x + 7, y, z)
					m.world.set_block(c, Blocks.STONE)
					m.placed_team[c] = 0
		if variant != "gap":
			# the other team's mouse traps and sticky pads across the straight line home
			for z in range(ap.z - 3, ap.z + 4):
				m.world.set_block(Vector3i(ap.x + 3, g, z), Blocks.TRAP_RED)
				m.world.set_block(Vector3i(ap.x + 4, g, z), Blocks.STICKY_RED)
		var bot := m.spawn_rat(0, "scout", true)
		bot.position = Vector3(ap.x + 13.5, g, ap.z + 0.5)
		bot.carried = 1
		var start := m.scores[0]
		var snaps := [0]
		m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
			if kind == "trap":
				snaps[0] += 1)
		var t := 0.0
		while t < 60.0 and m.scores[0] == start:
			m.step(DT)
			t += DT
		check(m.scores[0] > start and snaps[0] == 0, "%s: the bot gets the cheese home (%.0f s, %d traps sprung, at %s)" % [variant, t, snaps[0], str(bot.position.floor())])
		end(m)


func brain_of(m: Match, r: Rat) -> BotBrain:
	for b: BotBrain in m.bots:
		if b.rat == r:
			return b
	return null


func gizmo_yard(m: Match) -> void:
	## A walled yard high above the map to plan routes in: stone floor at y 39,
	## air above it, bedrock round the edge.
	for x in range(18, 62):
		for z in range(4, 17):
			m.world.set_block(Vector3i(x, 39, z), Blocks.STONE)
			for y in range(40, 58):
				var edge := x == 18 or x == 61 or z == 4 or z == 16
				m.world.set_block(Vector3i(x, y, z), Blocks.BEDROCK if edge else Blocks.AIR)


func test_bots_guard_deliveries() -> void:
	## Bots never go for a Moon Cheese (only gizmos move it) and never end
	## their own team's Express run with a paw; with nothing to fetch they
	## mine scrap; and they stand guard over a delivery and go for an enemy
	## who comes near it.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	for c: Vector3i in m.world.cheese_cells.keys():
		m.world.set_block(c, Blocks.AIR)
	var bot := m.spawn_rat(0, "scout", true)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var b := brain_of(m, bot)
	var moon := m.spawn_pickup("moon_big", Vector3(ARENA) + Vector3(6.5, 0.6, 0.5), Vector3.ZERO)
	var ore := ARENA + Vector3i(-8, 0, 3)
	m.world.set_block(ore, Blocks.SCRAP)
	m.scrap_cells[ore] = true
	b._retarget()
	check(b.mode == "scrap" and b.target.distance_to(Vector3(ore) + Vector3(0.5, 0, 0.5)) < 0.1,
		"with only a Moon Cheese about, a bot mines scrap (mode %s)" % b.mode)
	check(b._pick_cheese() == null, "a Moon Cheese is never a bot's cheese to fetch")
	m.world.set_block(ore, Blocks.AIR)
	m.scrap_cells.erase(ore)
	b._retarget()
	var mid := Vector3(VoxelWorld.SX * 0.5, b.target.y, VoxelWorld.SZ * 0.5)
	check(b.mode == "seek" and b.target.distance_to(mid) > 20.0, "with nothing at all to do it mills about its own side, not on the centre pad")
	# our delivery: hands off, stand guard beside it
	var parcel := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(4.5, 0.4, 0.5), Vector3.ZERO)
	parcel.from_team = 0
	CheeseExpress.touch(m, parcel, Vector3i(1, 2, 3), 0)
	check(parcel.express and parcel.express_team == 0, "(a cheese of ours in Express State)")
	check(b._pick_cheese() == null, "a bot does not fetch its own team's Express cheese")
	b._retarget()
	var off := b.target.distance_to(parcel.pos)
	check(b.mode == "defend" and b._guarding and absf(off - Config.BOT_GUARD_STANDOFF) < 0.3,
		"it stands guard a couple of blocks off it (mode %s, %.1f off)" % [b.mode, off])
	bot.position = parcel.pos - Vector3(0, 0.4, 0)
	run(m, 0.3)
	check(bot.carried == 0 and parcel.express and m.pickups.has(parcel), "brushing past it, a bot of ours never picks it up (its run goes on)")
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	# an enemy comes for it
	var foe := arena_rat(m, 1, "scout", Vector3(6, 0, 2))
	b._retarget()
	check(b.mode == "chase" and b._chase_rat == foe.id, "an enemy near the delivery: the guard goes for them (mode %s)" % b.mode)
	foe.position = Vector3(ARENA) + Vector3(4.5, 0, 0.5)
	run(m, 0.3)
	check(not m.pickups.has(parcel) or not parcel.express, "the enemy's paw does take it (a hijack by hand ends the run)")
	# the enemy's delivery is fair game
	var theirs := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-3.5, 0.4, 0.5), Vector3.ZERO)
	theirs.from_team = 1
	CheeseExpress.touch(m, theirs, Vector3i(9, 2, 3), 1)
	foe.position = Vector3(ARENA) + Vector3(11, 0, 11)
	check(b._pick_cheese() != null and b.delivery() == null, "the other team's Express cheese is fair game to fetch")
	check(moon.kind == "moon_big" and m.pickups.has(moon), "(the Moon Cheese sat untouched throughout)")
	end(m)


func test_bots_leave_stranded_deliveries() -> void:
	## A delivery that has stopped moving is no longer a delivery: after
	## Config.EXPRESS_STALL seconds of sitting still the bots stop guarding
	## it and may carry it home by paw. And a guard keeps to its own level:
	## it never pillars up to (or digs down to) a cheese riding overhead.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	for c: Vector3i in m.world.cheese_cells.keys():
		m.world.set_block(c, Blocks.AIR)
	var bot := m.spawn_rat(0, "scout", true)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var b := brain_of(m, bot)
	var parcel := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(5.5, 0.4, 0.5), Vector3.ZERO)
	parcel.from_team = 0
	CheeseExpress.touch(m, parcel, Vector3i(1, 2, 3), 0)
	run(m, 1.0)
	check(parcel.express and not CheeseExpress.stalled(parcel) and b.delivery() == parcel, "a second after its gizmo it is still a delivery to guard")
	# a guard stays on its own level under a cheese in the air
	var up := parcel.pos
	parcel.pos = up + Vector3(0, 5, 0)
	check(b._guard_delivery() and absf(b.target.y - bot.position.y) < 0.1,
		"guarding a cheese 5 blocks overhead, the bot stands under it (target %.1f above its feet)" % (b.target.y - bot.position.y))
	parcel.pos = up
	# it keeps moving: never stalled
	for i in 12:
		parcel.pos.x += 0.7 if i % 2 == 0 else -0.7
		parcel.vel = Vector3.ZERO
		run(m, 1.0)
	check(not CheeseExpress.stalled(parcel), "a cheese that keeps moving is never stalled")
	# a new gizmo restarts the count as well
	bot.position = Vector3(ARENA) + Vector3(-9.5, 0, -9.5)
	run(m, Config.EXPRESS_STALL - 1.0)
	CheeseExpress.touch(m, parcel, Vector3i(4, 5, 6), 0)
	run(m, 2.0)
	check(parcel.express and not CheeseExpress.stalled(parcel), "a new gizmo restarts the count")
	var waited := 0.0
	while not CheeseExpress.stalled(parcel) and waited < Config.EXPRESS_STALL + 1.0:
		m.step(DT)
		waited += DT
	check(parcel.express and CheeseExpress.stalled(parcel) and m.pickups.has(parcel) and absf(waited - (Config.EXPRESS_STALL - 2.0)) < 0.2,
		"sat still for EXPRESS_STALL seconds: stalled, still in Express State for a gizmo to pick the run back up (%.1f s more)" % waited)
	check(b.delivery() == null, "bots stop guarding a stalled delivery")
	check(b._pick_cheese() != null, "...and it is theirs to fetch by paw")
	run(m, 6.0)
	check(bot.carried == 1 and not m.pickups.has(parcel), "the bot that was guarding it carries it home (carrying %d)" % bot.carried)
	end(m)


func test_bots_plan_with_gizmos() -> void:
	## The route finder bounces off springs (one there, or one it lays),
	## glides on the Paper Airplane and steps through its team's teleporters.
	var m := new_match({"seed": 4242})
	var p := BotPath.new(m, 0)
	p.builds = false
	var goal := AABB(Vector3(40, 44, 9), Vector3(3, 2, 3))
	# a bedrock plateau 4 high: no way up without a spring
	var plateau := func() -> void:
		gizmo_yard(m)
		for x in range(36, 50):
			for z in range(5, 16):
				for y in range(40, 44):
					m.world.set_block(Vector3i(x, y, z), Blocks.BEDROCK)
	plateau.call()
	var r := p.find(Vector3i(30, 40, 10), goal, 6000)
	check(not goal.has_point(Vector3(r[-1]) + Vector3(0.5, 0.3, 0.5)) if not r.is_empty() else true, "no spring, no dirt: it can't get up the plateau")
	m.world.set_block(Vector3i(35, 39, 10), Blocks.SPRING)
	r = p.find(Vector3i(30, 40, 10), goal, 6000)
	check(not r.is_empty() and goal.has_point(Vector3(r[-1]) + Vector3(0.5, 0.3, 0.5)) and p.kinds.has("spring"), "a spring at the foot: it plans to bounce up (%s)" % str(p.kinds))
	m.world.set_block(Vector3i(35, 39, 10), Blocks.STONE)
	p.builds = true
	p.springs = 1
	r = p.find(Vector3i(30, 40, 10), goal, 6000)
	check(p.kinds.has("lay_spring"), "carrying a spring: it plans to lay one rather than pillar up (%s)" % str(p.kinds))
	p.springs = 0
	r = p.find(Vector3i(30, 40, 10), goal, 6000)
	check(not p.kinds.has("lay_spring") and not r.is_empty(), "without one it pillars up as before")
	# a ledge 6 up, a long drop and the goal far off: the airplane
	gizmo_yard(m)
	for x in range(19, 31):
		for y in range(40, 46):
			m.world.set_block(Vector3i(x, y, 10), Blocks.BEDROCK)
	p.builds = false
	var far := AABB(Vector3(44, 40, 9), Vector3(6, 2, 3))
	r = p.find(Vector3i(29, 46, 10), far, 6000)
	check(not p.kinds.has("glide"), "no airplane: no glide")
	p.glide_ratio = 3.0
	r = p.find(Vector3i(29, 46, 10), far, 6000)
	check(p.kinds.has("glide") and far.has_point(Vector3(r[-1]) + Vector3(0.5, 0.3, 0.5)) or p.kinds.has("glide") and r[-1].x > 40, "with one it glides off the ledge (%s, to %s)" % [str(p.kinds), str(r[-1]) if not r.is_empty() else "-"])
	p.glide_ratio = 0.0
	# teleporters: a bedrock wall all the way across, a team set either side
	gizmo_yard(m)
	for z in range(5, 16):
		for y in range(40, 57):
			m.world.set_block(Vector3i(40, y, z), Blocks.BEDROCK)
	var tr := m.spawn_rat(0, "builder", false)
	tr.gadgets["teleporter"] = 2
	tr.position = Vector3(33.5, 40, 10.5)
	check(m.try_place_gadget(tr, Vector3i(34, 40, 10), "teleporter") == "", "entrance placed")
	tr.position = Vector3(45.5, 40, 10.5)
	check(m.try_place_gadget(tr, Vector3i(46, 40, 10), "teleporter") == "", "exit placed")
	var over := AABB(Vector3(48, 40, 9), Vector3(3, 2, 3))
	r = p.find(Vector3i(30, 40, 10), over, 6000)
	check(p.kinds.has("tele") and over.has_point(Vector3(r[-1]) + Vector3(0.5, 0.3, 0.5)), "through the team's teleporter (%s)" % str(p.kinds))
	p.carrying = true
	r = p.find(Vector3i(30, 40, 10), over, 6000)
	check(not p.kinds.has("tele"), "but never with cheese in its paws")
	var foe := BotPath.new(m, 1)
	foe.builds = false
	r = foe.find(Vector3i(30, 40, 10), over, 6000)
	check(not foe.kinds.has("tele"), "and never through the other team's")
	# a bot walks that route: onto the pad, waits, comes out the far side
	var bot := m.spawn_rat(0, "scout", true)
	bot.gear = "shield"
	bot.position = Vector3(31.5, 40, 10.5)
	var b := brain_of(m, bot)
	p.carrying = false
	b.path = p.find(Vector3i(31, 40, 10), over, 6000)
	b.path_kinds = p.kinds.duplicate()
	b.path_i = 0
	b.path_mode = b.mode
	b.retarget_t = 99.0
	var crossed := false
	for i in int(5.0 / DT):
		m.step(DT)
		crossed = crossed or bot.position.x > 41.0
	check(crossed, "a bot following it steps through the teleporter (at %s)" % str(bot.position.floor()))
	end(m)


func test_bots_use_springs_and_airplane() -> void:
	## A bot really does it: bounces out of a pit off a spring it lays, and
	## glides home over a deep moat on its Paper Airplane.
	var m := new_match({"seed": 4242})
	var ap := Vector3i(MapGenerator.approach_point(0).floor())
	var g := MapGenerator.GROUND
	# a pit 4 deep with bedrock sides, a stone floor, just outside the base
	var pit := ap + Vector3i(8, 0, 0)
	for x in range(pit.x - 1, pit.x + 2):
		for z in range(pit.z - 1, pit.z + 2):
			for y in range(g - 5, g + 3):
				var side := x != pit.x or z != pit.z
				var id := Blocks.AIR
				if y == g - 5:
					id = Blocks.STONE
				elif side and y < g:
					id = Blocks.BEDROCK
				m.world.set_block(Vector3i(x, y, z), id)
	var bot := m.spawn_rat(0, "scout", true)
	bot.gear = "shield"   # (no jetpack to fly out with)
	bot.gadgets["spring"] = 1
	bot.position = Vector3(pit.x + 0.5, g - 4, pit.z + 0.5)
	bot.carried = 1
	var start := m.scores[0]
	var sprung := false
	var t := 0.0
	while t < 30.0 and m.scores[0] == start:
		m.step(DT)
		t += DT
		sprung = sprung or m.world.get_cell(Vector3i(pit.x, g - 5, pit.z)) == Blocks.SPRING
	check(sprung and int(bot.gadgets.get("spring", 0)) == 0, "it lays its spring in the pit floor")
	check(m.scores[0] > start, "bounces out and banks the cheese (%.0f s, at %s)" % [t, str(bot.position.floor())])
	end(m)
	# on top of a tall tower out in the open, with a Paper Airplane: it glides down toward home
	m = new_match({"seed": 4242})
	var tw := ap + Vector3i(18, 0, 0)
	for x in range(tw.x - 1, tw.x + 2):
		for z in range(tw.z - 1, tw.z + 2):
			for y in range(g, g + 12):
				m.world.set_block(Vector3i(x, y, z), Blocks.BEDROCK)
			for y in range(g + 12, g + 15):
				m.world.set_block(Vector3i(x, y, z), Blocks.AIR)
	bot = m.spawn_rat(0, "scout", true)
	bot.gear = "glider"
	bot.position = Vector3(tw.x + 0.5, g + 12, tw.z + 0.5)
	bot.carried = 1
	start = m.scores[0]
	var glided := false
	var dirt_before := int(bot.mats["dirt"])
	t = 0.0
	while t < 40.0 and m.scores[0] == start:
		m.step(DT)
		t += DT
		glided = glided or bot.gliding
	check(glided, "it glides over the moat")
	check(m.scores[0] > start, "and banks the cheese (%.0f s)" % t)
	check(not bot.glider_open or not bot.on_floor, "the wings fold once it has landed")
	end(m)


func test_bot_gear_and_dash() -> void:
	var m := new_match({"seed": 4242})
	var bot := m.spawn_rat(0, "digger", true)
	bot.scrap = 20
	brain_of(m, bot).pref_gear = "jetpack"
	run(m, 0.5)
	check(bot.gear == "jetpack" and bot.scrap == 20 - ClassDefs.price(bot.cls, "jetpack", false), "a bot at base with enough scrap buys a jetpack")
	# dropped into a deep shaft next to home while carrying cheese, it jets out
	var shaft := Vector3i(int(MapGenerator.approach_point(0).x), MapGenerator.GROUND - 1, int(MapGenerator.approach_point(0).z))
	for d in range(0, 7):
		m.world.set_block(shaft - Vector3i(0, d, 0), Blocks.AIR)
	bot.position = Vector3(shaft - Vector3i(0, 6, 0)) + Vector3(0.5, 0, 0.5)
	bot.carried = 1
	var fired := [0]
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "jetpack":
			fired[0] += 1)
	var t := 0.0
	var start := m.scores[0]
	while t < 30.0 and m.scores[0] == start:
		m.step(DT)
		t += DT
	check(fired[0] > 0, "the bot fires its jetpack to climb out (%d bursts)" % fired[0])
	check(m.scores[0] > start, "and banks the cheese (%.0f s)" % t)
	# a long run across open ground: bots dash
	var runner := m.spawn_rat(1, "scout", true)
	var dashed := false
	for i in int(20.0 / DT):
		m.step(DT)
		if runner.dash_t > 0.0:
			dashed = true
			break
	check(dashed, "bots dash on long open runs")
	# ...under exactly the player's rules: never twice within the dash cooldown
	var starts: Array[float] = []
	var clock := 0.0
	runner.stamina = runner.max_stamina()
	for i in int(25.0 / DT):
		var was := runner.dash_t
		m.step(DT)
		clock += DT
		if runner.dash_t > was:
			starts.append(clock)
	var closest := INF
	for k in range(1, starts.size()):
		closest = minf(closest, starts[k] - starts[k - 1])
	check(starts.size() >= 2 and closest >= 0.6 - DT * 0.5, "bot dashes respect the player dash cooldown (%d dashes, closest %.2f s apart)" % [starts.size(), closest])
	end(m)


func test_mushroom_boost() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "scout")
	run(m, 0.3)
	var base_speed := r.move_speed()
	var cell := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cell, Blocks.SHROOM_CAP)
	m._break(r, cell, Blocks.SHROOM_CAP)
	check(absf(r.shroom_t - Config.SHROOM_BOOST_TIME) < 0.01, "breaking a mushroom starts a boost")
	check(absf(r.move_speed() - base_speed * Config.SHROOM_SPEED) < 0.01, "you run faster (%.2f vs %.2f)" % [r.move_speed(), base_speed])
	r.stamina = 10.0
	r.step(1.0)
	check(r.stamina > 10.0 + Config.STAMINA_REGEN * Config.SHROOM_REGEN * 0.9, "and stamina refills faster (%.1f in 1 s)" % (r.stamina - 10.0))
	m.world.set_block(cell, Blocks.SHROOM_STEM)
	m._break(r, cell, Blocks.SHROOM_STEM)
	check(absf(r.shroom_t - Config.SHROOM_BOOST_TIME) < 0.01, "another mushroom refreshes it (no stacking)")
	var ns := NetServer.new()
	ns.m = m
	check(absf(float(ns._private(r)["sb"]) - r.shroom_t) < 0.01, "players' games are told about the boost")
	ns.free()
	run(m, Config.SHROOM_BOOST_TIME + 0.2)
	check(r.shroom_t == 0.0 and absf(r.move_speed() - base_speed) < 0.01, "it wears off")
	end(m)


func test_mushroom_bag() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "builder")   # (Builders shop anywhere)
	run(m, 0.3)
	r.scrap = Config.SHROOM_BAG_COST
	check(m.try_buy(r, "shroombag") == "" and r.gear == "shroombag" and r.shrooms == Config.SHROOM_BAG_START and r.scrap == 0,
		"the Mushroom Bag costs %d scrap and comes with %d mushrooms" % [Config.SHROOM_BAG_COST, Config.SHROOM_BAG_START])
	var cell := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cell, Blocks.SHROOM_CAP)
	m._break(r, cell, Blocks.SHROOM_CAP)
	check(r.shrooms == Config.SHROOM_BAG_START + 1 and r.shroom_t == 0.0, "breaking a mushroom fills the bag instead of boosting there and then")
	for i in 20:
		m.world.set_block(cell, Blocks.SHROOM_STEM)
		m._break(r, cell, Blocks.SHROOM_STEM)
	check(r.shrooms == Config.SHROOM_BAG_MAX, "it holds at most %d" % Config.SHROOM_BAG_MAX)
	var base := r.move_speed()
	check(m.eat_shroom(r) == "" and r.shrooms == Config.SHROOM_BAG_MAX - 1 and r.shroom_t > 0.0, "R eats one for the boost")
	check(m.eat_shroom(r) == "wait", "not two at once")
	r.gear_cd = 0.0
	r.shrooms = 0
	check(m.eat_shroom(r).contains("empty"), "an empty bag says so")
	var ns := NetServer.new()
	ns.m = m
	r.shrooms = 7
	check(int(ns._private(r)["bag"]) == 7, "players' games are told how many are in the bag")
	ns.free()
	check(base > 0.0, "(speed %.2f)" % base)
	end(m)


func test_sprint() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var walker := arena_rat(m, 0, "scout", Vector3(-8, 0, -3))
	var runner := arena_rat(m, 0, "scout", Vector3(-8, 0, 3))
	run(m, 0.3)
	for r in [walker, runner]:
		r.yaw = -PI / 2.0
		r.stamina = r.max_stamina()
	runner.sprint_held = true
	var w0 := walker.position.x
	var r0 := runner.position.x
	for i in 60:
		walker.wish = Vector3(1, 0, 0)
		runner.wish = Vector3(1, 0, 0)
		m.step(DT)
	var walked := walker.position.x - w0
	var ran := runner.position.x - r0
	check(ran > walked * 1.3, "sprinting covers more ground (%.2f vs %.2f blocks in 1 s)" % [ran, walked])
	check(runner.sprinting and absf((runner.max_stamina() - runner.stamina) - Config.SPRINT_STAMINA) < 1.0,
		"and drains %.0f stamina a second (spent %.1f)" % [Config.SPRINT_STAMINA, runner.max_stamina() - runner.stamina])
	# standing still with it held: no sprint, no drain, stamina refills
	var before := runner.stamina
	for i in 30:
		runner.wish = Vector3.ZERO
		m.step(DT)
	check(not runner.sprinting and runner.stamina > before, "standing still it doesn't sprint, and stamina refills")
	# run dry: winded until stamina is back to SPRINT_RESUME
	runner.position = Vector3(ARENA) + Vector3(-8.5, 0, 3.5)
	runner.stamina = 1.0
	for i in 10:
		runner.wish = Vector3(1, 0, 0)
		m.step(DT)
	check(runner.winded and not runner.sprinting, "running dry leaves you winded")
	runner.stamina = Config.SPRINT_RESUME - 5.0
	runner.wish = Vector3(1, 0, 0)
	m.step(DT)
	check(not runner.sprinting, "still winded below %.0f stamina" % Config.SPRINT_RESUME)
	runner.stamina = Config.SPRINT_RESUME + 1.0
	m.step(DT)
	check(runner.sprinting, "and sprinting again once it's back")
	# no sprint while flying or in water
	runner.flying = true
	m.step(DT)
	check(not runner.sprinting, "no sprinting while flying")
	runner.flying = false
	runner.sprint_held = false
	# Auto-Sprint (off by default since settings v2) on: pushing forward with empty paws sprints; Ctrl never does
	check(not bool(Config.DEFAULTS["auto_sprint"]), "Auto-Sprint is off by default")
	var keep: Variant = Config.get_value("auto_sprint")
	Config.set_value("auto_sprint", true)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = walker
	add_child(ctl)
	Input.action_press("move_forward")
	ctl._physics_process(DT)
	check(walker.sprint_held, "Auto-Sprint: holding forward sprints")
	walker.carried = 1
	ctl._physics_process(DT)
	check(not walker.sprint_held, "but not while carrying cheese")
	walker.carried = 0
	Input.action_release("move_forward")
	Input.action_press("move_left")
	ctl._physics_process(DT)
	check(not walker.sprint_held, "nor sideways")
	Input.action_release("move_left")
	Config.set_value("auto_sprint", false)
	Input.action_press("move_forward")
	Input.action_press("descend")
	ctl._physics_process(DT)
	check(not walker.sprint_held and walker.down_held, "Auto-Sprint off: Ctrl is only Down now, never sprint")
	Input.action_release("descend")
	ctl._unhandled_input(_key(KEY_CAPSLOCK))
	ctl._physics_process(DT)
	check(walker.sprint_held, "Caps Lock toggles sprinting on")
	ctl._unhandled_input(_key(KEY_CAPSLOCK))
	ctl._physics_process(DT)
	check(not walker.sprint_held, "and off")
	Input.action_release("move_forward")
	Config.set_value("auto_sprint", keep)
	# Quick tips (on by default): off, the how-to notes shrink to their short form or say nothing
	check(bool(Config.DEFAULTS["quick_tips"]), "Quick tips are on by default")
	var said: Array[String] = []
	ctl.notice.connect(func(t: String) -> void: said.append(t))
	var tips_was: Variant = Config.get_value("quick_tips")
	ctl._tip("At the controls: mouse aims", "At the controls")
	ctl._tip("Bonk")
	check(said == ["At the controls: mouse aims", "Bonk"], "Quick tips on: the full how-to notes")
	said.clear()
	Config.set_value("quick_tips", false)
	ctl._tip("At the controls: mouse aims", "At the controls")
	ctl._tip("Bonk")
	ctl._say("Not enough scrap")
	check(said == ["At the controls", "Not enough scrap"], "Quick tips off: the short form or nothing, feedback still shows")
	Config.set_value("quick_tips", tips_was)
	remove_child(ctl)
	ctl.free()
	end(m)


func test_dash_with_cheese() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "scout", Vector3(-7, 0, -3))
	var b := arena_rat(m, 0, "scout", Vector3(-7, 0, 3))
	var c := arena_rat(m, 0, "digger", Vector3(-7, 0, 0))
	run(m, 0.3)
	b.carried = 1
	c.carried = 3
	var stamina_before := [a.stamina, b.stamina, c.stamina]
	for r in [a, b, c]:
		r.yaw = -PI / 2.0      # face +x
		r.dash_pressed = true
	m.step(DT)
	check(a.vel.x > Rat.DASH_SPEED * 0.9 and absf(b.vel.x - Rat.DASH_SPEED * 0.5) < 0.6, "one cheese halves the dash burst (%.1f vs %.1f)" % [a.vel.x, b.vel.x])
	check(absf(c.vel.x - Rat.DASH_SPEED * 0.3) < 0.6, "a full load of 3 weakens it further (%.1f)" % c.vel.x)
	check(is_equal_approx(stamina_before[0] - a.stamina, Config.DASH_COST) and is_equal_approx(stamina_before[1] - b.stamina, Config.DASH_CARRY_COST) \
		and Config.DASH_CARRY_COST > Config.DASH_COST, "and costs more stamina (%.0f vs %.0f)" % [stamina_before[1] - b.stamina, stamina_before[0] - a.stamina])
	var a0 := a.position.x
	var b0 := b.position.x
	run(m, 0.4)
	var da := a.position.x - a0
	var db := b.position.x - b0
	check(db < da * 0.65, "and the dash covers much less ground (%.2f vs %.2f blocks)" % [db, da])
	# not enough stamina for a loaded dash: nothing happens
	run(m, 1.0)
	b.stamina = Config.DASH_CARRY_COST - 5.0
	b.vel = Vector3.ZERO
	b.dash_cd = 0.0
	b.dash_pressed = true
	m.step(DT)
	check(absf(b.vel.x) < 1.0 and b.stamina >= Config.DASH_CARRY_COST - 5.0, "a loaded dash needs the full %.0f stamina" % Config.DASH_CARRY_COST)
	end(m)


func test_shader_probe() -> void:
	## -- --shader-probe times each shader's first draw (its compile) and
	## counts the shader cache. Here: it finds the game's spatial shaders and
	## the old terrain shader, and its report sorts and totals the rows.
	var paths := ShaderProbe.shader_paths()
	check(paths.has("res://assets/shaders/terrain.gdshader"), "the probe finds the terrain shader")
	check(not paths.has("res://assets/shaders/paper_sky.gdshader"), "and leaves the sky shader to its own step")
	check(ResourceLoader.exists(ShaderProbe.BEFORE), "the old terrain shader is shipped for the A/B")
	var tmp := "user://probe_test_cache"
	DirAccess.make_dir_recursive_absolute(tmp.path_join("a/b"))
	for f in ["x.cache", "a/y.cache", "a/b/z.cache"]:
		FileAccess.open(tmp.path_join(f), FileAccess.WRITE).close()
	check(ShaderProbe.count_cache_files(tmp) == 3, "cache files are counted at every level")
	check(ShaderProbe.count_cache_files("user://no_such_folder_here") == -1, "no folder reads as -1")
	for f in ["a/b/z.cache", "a/y.cache", "x.cache", "a/b", "a"]:
		DirAccess.remove_absolute(tmp.path_join(f))
	DirAccess.remove_absolute(tmp)
	var rows: Array[Dictionary] = [
		{"name": "small", "colour": 10.0, "shadow": 0.0, "lamp": 5.0},
		{"name": "big", "colour": 900.0, "shadow": 1.0, "lamp": 800.0},
		{"name": "sky", "colour": 20.0, "shadow": -1.0, "lamp": -1.0}]
	var text := ShaderProbe.report(rows, 16.0, 4, 26)
	check(text.find("big") < text.find("sky") and text.find("sky") < text.find("small"), "rows sort by cost")
	check(text.contains("1736.0"), "the total adds every step: %s" % text)
	check(text.contains("let Godot save"), "a growing cache is reported")
	check(ShaderProbe.report(rows, 16.0, 26, 26).contains("nothing new saved"), "and a cache that didn't grow")
	# The loading warm-up adds one thing a frame and logs the slowest steps.
	var box := MeshInstance3D.new()
	box.name = "Box"
	box.mesh = BoxMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/chalk.gdshader")
	box.material_override = sm
	var holder := Node3D.new()
	holder.name = "Holder"
	holder.add_child(box)
	var plain := MeshInstance3D.new()
	plain.mesh = BoxMesh.new()
	plain.material_override = StandardMaterial3D.new()
	holder.add_child(plain)
	var lbl := GameSession.warm_label(holder)
	check(lbl.begins_with("Holder (") and lbl.contains("chalk") and lbl.contains("standard"), "a warm-up step names its shaders: %s" % lbl)
	holder.free()
	var sum := GameSession.warm_summary([["a", 5.0], ["b", 900.4], ["c", 40.0]], 1000, 2)
	check(sum == "warm-up: 3 steps in 1000 ms; slowest: b 900 ms, c 40 ms", "the summary lists the slowest first: %s" % sum)


func test_visual_switches() -> void:
	## The hidden visual switches (Shift+F3, VisualBench): all on by default,
	## each one off on its own, reset puts them back, and a few of them reach
	## the things they switch.
	VisualSwitches.reset()
	for e: Array in VisualSwitches.LIST:
		check(VisualSwitches.on(String(e[0])), "%s starts on" % e[0])
	VisualSwitches.set_on("flowers", false)
	check(not VisualSwitches.on("flowers") and VisualSwitches.on("shadows"), "one switch goes off on its own")
	check(VisualSwitches.off_list() == PackedStringArray(["flowers"]), "and is listed as off")
	VisualSwitches.reset()
	check(VisualSwitches.off_list().is_empty(), "reset turns every switch back on")
	check(VisualBench.cmdline().is_empty(), "no --bench on the command line: no benchmark")
	check(VisualBench.parse_args(PackedStringArray(["--bench", "--bench-quick"])).get("quick", false), "--bench works even when PowerShell drops the -- before it")
	check(VisualBench.parse_args(PackedStringArray(["--bench", "--bench-map=bedroom", "--bench-level=low"])) == {"quick": false, "level": "low", "map": "bedroom"}, "map and level options are read")
	check(bool(VisualBench.match_settings("bedroom")["bench"]) and VisualBench.match_settings("bedroom")["arena"] == "bedroom", "the benchmark match is fixed, with the map asked for")
	check(VisualBench.ram_mb() > 0.0, "the benchmark reads a real memory figure (debug count, or the process on Linux)")
	check(VisualBench._mb(-1.0) == "-" and VisualBench._mb(12.34) == "12.3", "memory it can't read shows as -, not 0")
	var w := VoxelWorld.new()
	add_child(w)
	w.set_look("paper")
	w.paper_water = false
	w.set_look("paper")
	check(w._mat_trans.shader == VoxelWorld.SMOOTH_WATER, "the water switch draws Papercraft water with the smooth shader")
	w.paper_water = true
	w.set_look("paper")
	check(w._mat_trans.shader == VoxelWorld.WATER_SHADER, "and back")
	w.queue_free()
	MatchView.set_rim(false)
	check(not MatchView.rim_on, "the rim switch reaches the rats and cheese")
	MatchView.set_rim(true)


func test_enemy_names_need_sight() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var me := arena_rat(m, 0, "scout")
	var friend := arena_rat(m, 0, "scout", Vector3(5, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(5, 0, 2))
	run(m, 0.3)
	var eye := me.eye()
	check(GameSession.name_visible(m.world, eye, 0, foe), "an enemy in plain view shows their name")
	check(GameSession.tag_visible(m.world, eye, 0, foe), "and wears their name tag when close")
	foe.position.x += Config.ENEMY_NAME_RANGE
	check(not GameSession.tag_visible(m.world, eye, 0, foe), "an enemy in plain view further than ENEMY_NAME_RANGE wears no name tag")
	check(GameSession.name_visible(m.world, eye, 0, foe), "(an Enemy Spotted ping still finds them)")
	foe.position.x -= Config.ENEMY_NAME_RANGE
	for dy in range(0, 3):
		for dz in range(-2, 5):
			m.world.set_block(ARENA + Vector3i(3, dy, dz), Blocks.STONE)
	check(not GameSession.name_visible(m.world, eye, 0, foe), "an enemy behind a wall does not")
	check(GameSession.name_visible(m.world, eye, 0, friend), "teammates always show, even behind a wall")
	check(GameSession.tag_visible(m.world, eye, 0, friend), "a teammate close by wears their name tag")
	friend.position.x += Config.TEAM_NAME_RANGE + 2.0
	check(not GameSession.tag_visible(m.world, eye, 0, friend), "a teammate further than TEAM_NAME_RANGE does not")
	check(GameSession.name_visible(m.world, eye, 0, friend), "but pings still find them")
	friend.position.x -= Config.TEAM_NAME_RANGE + 2.0
	# glass, team gates and a chiselled window let you see through
	for dy in range(0, 3):
		for dz in range(-2, 5):
			m.world.set_block(ARENA + Vector3i(3, dy, dz), Blocks.PAINT_0 + Blocks.PALETTE_SOLID)
	check(GameSession.name_visible(m.world, eye, 0, foe), "through glass you see them")
	for dy in range(0, 3):
		for dz in range(-2, 5):
			m.world.set_block(ARENA + Vector3i(3, dy, dz), Blocks.STONE)
	var hole := PackedByteArray()
	hole.resize(Blocks.MICRO_COUNT)
	hole.fill(1)
	for my in Blocks.MICRO:
		for mz in Blocks.MICRO:
			for mx in Blocks.MICRO:
				if mz >= 1 and mz <= 5 and my >= 1:
					hole[mx + Blocks.MICRO * (mz + Blocks.MICRO * my)] = 0   # a window cut right through
	var win := ARENA + Vector3i(3, 0, 1)
	m.world.set_mask(win, Blocks.STONE, hole)
	var target := Vector3(win) + Vector3(2.5, 0.5, 0.5)
	check(m.world.line_of_sight(Vector3(win) + Vector3(-1.5, 0.5, 0.5), target), "and through a window chiselled into the wall")
	check(not m.world.line_of_sight(Vector3(win) + Vector3(-1.5, 0.5, -1.5), Vector3(win) + Vector3(2.5, 0.5, -1.5)), "but not through the solid stone beside it")
	end(m)


func test_paint_on_click() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	run(m, 0.2)
	var c := ARENA + Vector3i(2, 0, 0)
	m.world.set_block(c, Blocks.DIRT)
	var mats := r.mats.duplicate()
	r.dig_cd = 0.0
	check(m.paintable(c) and m.try_paint_block(r, c, 5) == "" and m.world.get_cell(c) == Blocks.PAINT_0 + 5, "left click with paint dyes a dirt block")
	check(Blocks.HITS[Blocks.PAINT_0 + 5] == Blocks.HITS[Blocks.DIRT], "painting never changes how tough a block is")
	var st := ARENA + Vector3i(2, 0, -1)
	m.world.set_block(st, Blocks.STONE)
	r.dig_cd = 0.0
	check(not m.paintable(st) and m.try_paint_block(r, st, 5) != "" and m.world.get_cell(st) == Blocks.STONE, "stone cannot be painted weaker (enemy walls stay stone)")
	check(r.mats == mats, "dyeing costs nothing")
	r.dig_cd = 0.0
	check(m.try_paint_block(r, c, Blocks.PALETTE_SOLID + 1) == "" and Blocks.is_glass(m.world.get_cell(c)), "a painted block can be recoloured, even to glass")
	var ob := ARENA + Vector3i(2, 0, 1)
	m.world.set_block(ob, Blocks.OBSIDIAN)
	r.dig_cd = 0.0
	check(not m.paintable(ob) and m.try_paint_block(r, ob, 2) != "" and m.world.get_cell(ob) == Blocks.OBSIDIAN, "obsidian (and other tough blocks) cannot be painted weaker")
	r.position = Vector3(14.0, MapGenerator.GROUND, 10.5)
	r.dig_cd = 0.0
	check(m.try_paint_block(r, Vector3i(12, MapGenerator.GROUND - 1, 10), 2) != "", "base blocks cannot be painted")
	end(m)


func test_pantograph_transforms() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	var a := ARENA + Vector3i(2, 0, 0)
	# an L of stone with one carved block: 3 wide, 2 tall, 1 deep
	m.world.set_block(a, Blocks.STONE)
	m.world.set_block(a + Vector3i(1, 0, 0), Blocks.STONE)
	m.world.set_block(a + Vector3i(2, 0, 0), Blocks.ICE)
	var carved := mask_layers(3)
	carved[0] = 0
	m.world.set_mask(a + Vector3i(0, 1, 0), Blocks.STONE, carved)
	var bp: Blueprint = m.copy_region(r, a, a + Vector3i(2, 1, 0))["blueprint"]
	check(bp.cells.size() == 4 and bp.size == Vector3i(3, 2, 1), "copied the L")
	var mir := bp.mirrored()
	var by_o := {}
	for e in mir.cells:
		by_o[e["o"]] = e
	check(int(by_o[Vector3i(0, 0, 0)]["id"]) == Blocks.ICE and by_o.has(Vector3i(2, 1, 0)), "mirror swaps left and right")
	var mk: PackedByteArray = by_o[Vector3i(2, 1, 0)]["mask"]
	check(mk[6] == 0 and mk[0] == 1, "and mirrors the carving inside the block")
	check(_same(bp, bp.mirrored().mirrored()), "mirroring twice restores the original")
	var flp := bp.flipped()
	by_o.clear()
	for e in flp.cells:
		by_o[e["o"]] = e
	check(by_o.has(Vector3i(0, 0, 0)) and by_o[Vector3i(0, 0, 0)]["mask"] != null and by_o.has(Vector3i(1, 1, 0)), "flip turns it upside down")
	var fm: PackedByteArray = by_o[Vector3i(0, 0, 0)]["mask"]
	check(fm[0 + 49 * 6] == 0 and fm.count(1) == 146 and fm[0] == 0 and fm[1 + 49 * 6] == 1, "the carving is flipped too (layers now at the top)")
	check(_same(bp, bp.flipped().flipped()), "flipping twice restores the original")
	var inv := bp.inverted()
	by_o.clear()
	for e in inv.cells:
		by_o[e["o"]] = e
	check(by_o.has(Vector3i(1, 1, 0)) and by_o.has(Vector3i(2, 1, 0)) and int(by_o[Vector3i(1, 1, 0)]["id"]) == Blocks.STONE, "invert fills the empty spots with the main material")
	check(not by_o.has(Vector3i(0, 0, 0)) and not by_o.has(Vector3i(2, 0, 0)), "and empties the full blocks")
	check(by_o.has(Vector3i(0, 1, 0)) and (by_o[Vector3i(0, 1, 0)]["mask"] as PackedByteArray).count(1) == 343 - 146, "a carved block keeps exactly the carved-away part")
	check(inv.validate() == "" and mir.validate() == "" and flp.validate() == "", "transformed blueprints pass the authority's checks")
	r.mats["stone"] = 9
	check(m.try_paste(r, inv, ARENA + Vector3i(-5, 0, -2)) == "", "an inverted blueprint pastes")
	end(m)


func _same(a: Blueprint, b: Blueprint) -> bool:
	if a.size != b.size or a.cells.size() != b.cells.size():
		return false
	for e in a.cells:
		var hit := false
		for f in b.cells:
			if f["o"] == e["o"] and f["id"] == e["id"] and f["mask"] == e["mask"]:
				hit = true
		if not hit:
			return false
	return true


func test_big_goal_and_map_import() -> void:
	var m := new_match({"goal": 250, "seed": 31})
	check(m.world.cheese_cells.size() >= 625, "a 250 goal puts at least 625 cheese on the map (%d)" % m.world.cheese_cells.size())
	var halves := [0, 0]
	for c: Vector3i in m.world.cheese_cells:
		halves[0 if c.x < VoxelWorld.SX / 2 else 1] += 1
	check(halves[0] == halves[1], "split evenly (%d / %d)" % [halves[0], halves[1]])
	var low := new_match({"goal": 8, "seed": 31})
	check(low.world.cheese_cells.size() >= 20, "small goals still get a full map (%d)" % low.world.cheese_cells.size())
	# export a Free Build map with a carving and a machine, import it as a race and as Free Build
	var fb := new_match({"mode": "free", "seed": 5})
	var r := fb.spawn_rat(0, "maestro", false)
	r.position = Vector3(40.5, 58, 40.5)
	fb.world.set_block(Vector3i(40, 57, 42), Blocks.STONE)
	fb.world.set_mask(Vector3i(41, 57, 42), Blocks.STONE, mask_layers(2))
	# wreck a base to prove an import restores it
	for x in range(MapGenerator.BASE_MIN, MapGenerator.BASE_MIN + MapGenerator.BASE_SIZE):
		fb.world.set_block(Vector3i(x, MapGenerator.GROUND - 1, 9), Blocks.AIR)
	var path := VoxelWorld.MAPS_DIR + "/test_export.bwmap"
	check(fb.world.save_to(path, {"machines": fb.siege.to_save()}) and VoxelWorld.file_ok(path) and VoxelWorld.list_maps().has(path), "exported and listed")
	end(fb)
	var race := new_match({"goal": 40, "map_file": path, "seed": 6})
	check(race.world.get_cell(Vector3i(40, 57, 42)) == Blocks.STONE and race.world.has_micro(Vector3i(41, 57, 42)), "an imported map keeps its builds and carvings")
	check(race.world.get_cell(Vector3i(9, MapGenerator.GROUND - 1, 9)) == Blocks.BASE_BLUE and race.world.get_cell(MapGenerator.rot_cell(Vector3i(9, MapGenerator.GROUND - 1, 9))) == Blocks.BASE_RED, "both bases are stamped back for a race")
	check(race.world.cheese_cells.size() >= MapGenerator.min_cheese(40), "cheese is topped up to 2.5x the goal (%d)" % race.world.cheese_cells.size())
	var spawn := MapGenerator.spawn_point(1)
	check(race.world.block_at(spawn + Vector3(0, 0.5, 0)) == Blocks.AIR, "the spawn is clear")
	end(race)
	var free2 := new_match({"mode": "free", "map_file": path, "seed": 6})
	check(free2.world.has_micro(Vector3i(41, 57, 42)), "and loads as Free Build")
	end(free2)
	var bad := new_match({"map_file": "user://maps/does_not_exist.bwmap"})
	check(bad.world.cheese_cells.size() > 0, "a missing map falls back to a generated one")
	end(bad)
	DirAccess.remove_absolute(path)
	end(m)
	end(low)


func test_cheese_relay() -> void:
	## G toward a teammate in front of you: a lobbed pass that steers a little
	## toward them, a bigger catch, a pop and a 1.5 s Relay Boost.
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "digger", Vector3(-6, 0, 0))
	var b := arena_rat(m, 0, "scout", Vector3(4, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, 6))
	run(m, 0.2)
	a.carried = 1
	check(m.relay_target(a, Vector3(1, 0, 0)) == b, "a teammate ahead is the target")
	check(m.relay_target(a, Vector3(0, 0, 1)) == null, "one off to the side isn't (and an enemy never is)")
	var fx_seen := []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: fx_seen.append(kind))
	check(m.drop_cheese(a, {}, Vector3(1, 0, 0)), "G tosses it")
	var pk: Match.Pickup = m.pickups[-1]
	check(pk.relay_to == b.id and pk.vel.y > 0.0, "a lobbed pass to the teammate")
	b.wish = Vector3(0, 0, 1)   # (the catcher steps aside: the pass bends after them)
	for i in 90:
		m.step(DT)
		if i == 12:
			b.wish = Vector3.ZERO   # (a step or two, then waits)
		if b.carried > 0:
			break
	b.wish = Vector3.ZERO
	check(b.carried == 1 and a.carried == 0, "the teammate catches it on the move")
	check(is_equal_approx(b.relay_t, Config.RELAY_BOOST_TIME) or b.relay_t > Config.RELAY_BOOST_TIME - 0.2, "and gets a Relay Boost (%.2f s)" % b.relay_t)
	check(fx_seen.has("relay_toss") and fx_seen.has("relay_catch"), "a flick and a pop")
	var boosted := b.move_speed()
	run(m, Config.RELAY_BOOST_TIME + 0.1)
	check(b.relay_t == 0.0, "the boost wears off after %.1f s" % Config.RELAY_BOOST_TIME)
	b.catch_t = 0.0   # (a Scout catcher may still have its own Midair Catch Boost running)
	check(boosted > b.move_speed() * 1.2, "it was a real speed boost (%.2f vs %.2f)" % [boosted, b.move_speed()])
	# a toss with nobody in front is the old forward toss
	foe.position = Vector3(ARENA) + Vector3(0.5, 0, 8.5)
	b.carried = 1
	check(m.drop_cheese(b, {}, Vector3(0, 0, -1)), "a toss away from everyone")
	check((m.pickups[-1] as Match.Pickup).relay_to == -1, "is an ordinary toss")
	end(m)


func test_rat_cannon() -> void:
	## F on a team cannon a teammate is manning: curl up in the barrel (one
	## cheese at most); the gunner's shot fires you instead of a ball, free.
	var setup := siege_setup("cannon")
	var m: Match = setup[0]
	var gunner: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	m.siege.aim(gunner, -PI / 2.0, 0.35)   # (+X, up a bit)
	for dx in range(9, 50):   # (a long gallery to fly down)
		for dz in range(-3, 4):
			m.world.set_block(ARENA + Vector3i(dx, -1, dz), Blocks.STONE)
			for dy in 8:
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var mate := arena_rat(m, 0, "scout", Vector3(0, 0, 1.5))
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, -1.5))
	run(m, 0.2)
	mate.carried = 2
	check(m.siege.try_climb_in(mate, ARENA) != "" and mate.in_barrel == -1, "two cheese don't fit in the barrel")
	mate.carried = 1
	check(m.siege.try_climb_in(foe, ARENA) != "" and foe.in_barrel == -1, "enemies can't climb into our cannon")
	check(m.siege.try_climb_in(gunner, ARENA) != "", "the gunner can't fire themselves")
	var fx_seen := []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: fx_seen.append(kind))
	check(m.siege.try_climb_in(mate, ARENA) == "" and mate.in_barrel == mc.uid and mc.passenger == mate.id, "a teammate climbs in carrying one cheese")
	check(m.siege.try_climb_in(foe, ARENA) != "", "one rat to a barrel")
	mate.wish = Vector3(0, 0, 1)
	run(m, 0.5)
	check(mate.position.distance_to(SiegeSystem.barrel_seat(mc)) < 0.01, "the passenger stays put in the barrel")
	check(mc.operator == gunner.id, "and the gunner keeps the controls")
	var empty_arc := m.siege.shots.size()
	var arc := m.siege.predict(mc)
	check(arc.size() > 4, "the aiming dots show the rat's flight")
	gunner.scrap = 0
	check(m.siege.fire(gunner) == "", "firing a loaded cannon")
	check(m.siege.shots.size() == empty_arc and gunner.scrap == 0, "launches the rat, not a ball, for free")
	check(mate.in_barrel == -1 and mc.passenger == -1 and mate.carried == 1, "out it flies, cheese and all")
	check(mate.vel.length() > Config.CANNON_RAT_SPEED * 0.9 and mate.vel.x > 20.0, "at cannon speed along the aim (%s)" % mate.vel)
	check(fx_seen.has("barrel_in") and fx_seen.has("rat_launch"), "a pop going in, a boom going out")
	var start := mate.position
	mate.wish = Vector3.ZERO
	run(m, 0.6)
	check(mate.position.x - start.x > 12.0, "it covers ground fast (%.1f blocks in 0.6 s)" % (mate.position.x - start.x))
	check(m.siege.fire(gunner) == "wait", "the usual cooldown follows")
	# climbing out: F (climb_out) or jump
	mate.position = Vector3(ARENA) + Vector3(0.5, 0, 1.5)
	mate.vel = Vector3.ZERO
	mate.knock = 0.0
	run(m, 0.3)
	check(m.siege.try_climb_in(mate, ARENA) == "", "back in")
	check(m.siege.climb_out(mate) == "" and mate.in_barrel == -1 and mc.passenger == -1, "F climbs out")
	check(mate.position.y >= float(ARENA.y) + 1.0 and not mate.blocked(), "on top of the cannon")
	run(m, 0.5)
	check(m.siege.try_climb_in(mate, ARENA) == "", "in again")
	mate.jump_pressed = true
	m.step(DT)
	check(mate.in_barrel == -1 and mc.passenger == -1, "jump climbs out too")
	run(m, 0.5)
	# a bonk, being sent home or the cannon going away all put the passenger out
	check(m.siege.try_climb_in(mate, ARENA) == "", "in once more")
	m.send_home(mate)
	check(mate.in_barrel == -1 and mc.passenger == -1, "sent home: out of the barrel")
	mate.position = Vector3(ARENA) + Vector3(0.5, 0, 1.5)
	mate.vel = Vector3.ZERO
	run(m, 0.3)
	check(m.siege.try_climb_in(mate, ARENA) == "", "in for the last time")
	m.siege.release(gunner)
	m.world.set_block(ARENA, Blocks.AIR)
	check(mate.in_barrel == -1 and not m.siege.machines.has(ARENA), "the cannon gone: the passenger hops out")
	end(m)


func test_cheese_drop_and_springs() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	run(m, 0.2)
	r.carried = 3
	var floor_cell := ARENA + Vector3i(3, -1, 0)
	check(m.drop_cheese(r, {"cell": floor_cell, "normal": Vector3i(0, 1, 0)}, Vector3(1, -0.3, 0).normalized()), "drop one cheese")
	var pk: Match.Pickup = m.pickups[-1]
	check(r.carried == 2 and Vector3i(pk.pos.floor()) == floor_cell + Vector3i(0, 1, 0), "it lands where you were looking")
	check(m.drop_cheese(r, {}, Vector3(0, 0, 1)), "drop with nothing aimed at")
	var tossed: Match.Pickup = m.pickups[-1]
	check(tossed.vel.z > 3.0, "it is tossed forward instead")
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, 6.5)    # out of the way
	# a spring launches loose cheese
	var spring := ARENA + Vector3i(-3, 0, -3)
	m.world.set_block(spring, Blocks.SPRING)
	var drop := m.spawn_pickup("cheese", Vector3(spring) + Vector3(0.5, 2.5, 0.5), Vector3.ZERO)
	var top := 0.0
	for i in 120:
		m.step(DT)
		top = maxf(top, drop.pos.y)
	check(top > float(spring.y) + 4.0, "a spring launches loose cheese (peak %.1f above it)" % (top - spring.y))
	run(m, 3.0)
	check(Vector3i(drop.pos.floor()) - spring != Vector3i(0, 1, 0) and drop.vel.length() < 0.1, "and it hops off and comes to rest instead of bouncing forever")
	# cheese floats in water
	var pool := ARENA + Vector3i(4, 0, 4)
	for dy in range(-3, 1):
		m.world.set_block(pool + Vector3i(0, dy, 0), Blocks.WATER)
	m.world.set_block(pool + Vector3i(0, -4, 0), Blocks.STONE)
	var wet := m.spawn_pickup("cheese", Vector3(pool) + Vector3(0.5, -3.5, 0.5), Vector3.ZERO)
	run(m, 2.5)
	check(wet.pos.y > float(pool.y) - 0.1 and m.world.block_at(wet.pos) == Blocks.WATER, "loose cheese floats up to the surface of water (y %.2f)" % (wet.pos.y - pool.y))
	# a wall spring bats it back
	var wall := ARENA + Vector3i(0, 0, -6)
	m.world.set_block(wall, Blocks.WALL_SPRING)
	var slide := m.spawn_pickup("cheese", Vector3(wall) + Vector3(0.5, 0.3, 2.2), Vector3(0, 0, -9))
	var turned := false
	for i in 60:
		m.step(DT)
		if slide.vel.z > 3.0:
			turned = true
	check(turned and slide.pos.z > float(wall.z) + 1.0, "a wall spring bats cheese back")
	end(m)


func test_ability_cooldowns() -> void:
	check(float(ClassDefs.CLASSES["digger"]["abilities"][0][2]) == 2.5, "Super Dig recharges in 2.5 s")
	check(float(ClassDefs.CLASSES["builder"]["abilities"][0][2]) == 5.0, "Patch recharges in 5 s")
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "builder")
	run(m, 0.2)
	var aim := {"cell": ARENA + Vector3i(2, -1, 0), "normal": Vector3i(0, 1, 0)}
	check(m.use_ability(r, 0, aim) == "", "patch")
	run(m, 4.0)
	check(m.use_ability(r, 0, {"cell": ARENA + Vector3i(-2, -1, 0), "normal": Vector3i(0, 1, 0)}).ends_with("recharging"), "still recharging after 4 s")
	run(m, 1.2)
	check(m.use_ability(r, 0, {"cell": ARENA + Vector3i(-2, -1, 0), "normal": Vector3i(0, 1, 0)}) == "", "ready again after 5 s")
	end(m)


func test_gate_holds_gadgets() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	var e := arena_rat(m, 1, "digger", Vector3(5, 0, 3))
	run(m, 0.2)
	r.gadgets["gate"] = 5
	r.gadgets["spring"] = 2
	r.gadgets["ladder"] = 2
	r.gadgets["highway"] = 2
	r.gadgets["conveyor"] = 2
	var look := Vector3(1, 0, 0)
	var g := ARENA + Vector3i(3, 0, 0)
	var g2 := ARENA + Vector3i(3, 0, 2)
	var g3 := ARENA + Vector3i(3, 0, -2)
	for c in [g, g2, g3]:
		check(m.try_place_gadget(r, c, "gate") == "" and m.world.get_cell(c) == Blocks.GATE_BLUE, "a blue gate")
	r.equipped = "spring"
	check(m.try_use_equipped(r, {"cell": g, "normal": Vector3i(-1, 0, 0)}, look, false) == "", "Q at your own gate puts the spring inside it")
	check(m.world.get_cell(g) == Blocks.SPRING and m.world.layered_gate(g) == 0 and m.world.gate_at(g) == 0, "the cell holds the spring and the gate")
	check(int(r.gadgets["spring"]) == 1 and m.world.get_cell(g + Vector3i(-1, 0, 0)) == Blocks.AIR, "it costs one spring and nothing lands beside the gate")
	r.equipped = "ladder"
	check(m.try_use_equipped(r, {"cell": g2, "normal": Vector3i(-1, 0, 0)}, look, false) == "" and m.world.get_cell(g2) == Blocks.LADDER, "a ladder inside a gate")
	var inside := Vector3(g2) + Vector3(0.5, 0, 0.5)
	check(not r.blocked_at(inside) and e.blocked_at(inside), "your team climbs through it; the enemy still bumps into the gate")
	check(m.world.solid_for_at(g2, 1) and not m.world.solid_for_at(g2, 0), "bots see the same rule")
	check(m.world.solid_point(inside + Vector3(0, 0.5, 0)), "loose cheese and TNT still stop at the gate")
	# the other team can neither fill nor empty it
	e.gadgets["spring"] = 1
	e.equipped = "spring"
	e.position = Vector3(ARENA) + Vector3(4.5, 0, -1.5)
	m.try_use_equipped(e, {"cell": g3, "normal": Vector3i(1, 0, 0)}, -look, false)
	check(m.world.get_cell(g3) == Blocks.GATE_BLUE and m.world.layered_gate(g3) == -1, "an enemy cannot put a gadget in your gate")
	e.position = Vector3(ARENA) + Vector3(4.5, 0, 0.5)
	for i in 6:
		e.dig_cd = 0.0
		m.try_dig(e, g)
	check(m.world.get_cell(g) == Blocks.SPRING and m.world.layered_gate(g) == 0, "an enemy cannot dig the gadget out of your gate")
	# your team digs the gadget out: the gate stays
	var n := 0
	while m.world.get_cell(g) == Blocks.SPRING and n < 10:
		r.dig_cd = 0.0
		m.try_dig(r, g)
		n += 1
	check(m.world.get_cell(g) == Blocks.GATE_BLUE and m.world.layered_gate(g) == -1 and int(r.gadgets["spring"]) == 2, "digging the spring out returns it and leaves the gate")
	# highway on top of a gate lies on top; a conveyor goes in, facing the bright edge
	r.equipped = "highway"
	check(m.try_use_equipped(r, {"cell": g3, "normal": Vector3i(0, 1, 0)}, look, false) == "" and m.world.get_cell(g3 + Vector3i(0, 1, 0)) == Blocks.HIGHWAY and m.world.get_cell(g3) == Blocks.GATE_BLUE, "a highway aimed at the top of a gate lies on top of it")
	r.equipped = "conveyor"
	check(m.try_use_equipped(r, {"cell": g, "normal": Vector3i(-1, 0, 0)}, look, false, Vector3(0, 0, 1)) == "" and m.world.get_cell(g) == Blocks.CONV_ZP and m.world.layered_gate(g) == 0, "a conveyor inside a gate keeps its direction")
	# save and load keep it
	check(m.world.save_to("user://test_maps/gates.bwmap"), "save")
	m.world.set_gate_layer(g2, -1)
	m.world.set_block(g2, Blocks.AIR)
	check(m.world.load_from("user://test_maps/gates.bwmap") and m.world.get_cell(g2) == Blocks.LADDER and m.world.layered_gate(g2) == 0, "gates holding gadgets survive save and load")
	var snap := m.world.snapshot()
	var copy := VoxelWorld.new()
	copy.visual = false
	check(copy.apply_snapshot(snap) and copy.layered_gate(g2) == 0 and copy.layered_gate(g) == 0, "and a joining player's world snapshot")
	copy.free()
	# two TNT blasts break the gate and whatever it held
	m.blast(Vector3(g) + Vector3(0.5, 0.5, 0.5), 0.8, 1.0)
	check(m.world.get_cell(g) == Blocks.CONV_ZP, "one blast only cracks the gate")
	m.blast(Vector3(g) + Vector3(0.5, 0.5, 0.5), 0.8, 1.0)
	check(m.world.get_cell(g) == Blocks.AIR and m.world.layered_gate(g) == -1, "the second blast breaks the gate and its conveyor")
	end(m)


func test_wood_is_scenery() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	check(not ClassDefs.MATS.has("wood") and not r.mats.has("wood") and ClassDefs.shop_item("wood").is_empty(), "wood is not a material, stash slot or shop item")
	var c := ARENA + Vector3i(2, 0, 0)
	m.world.set_block(c, Blocks.WOOD)
	var before := r.mats.duplicate()
	var n := 0
	while m.world.get_cell(c) == Blocks.WOOD and n < 10:
		r.dig_cd = 0.0
		m.try_dig(r, c)
		n += 1
	check(m.world.get_cell(c) == Blocks.AIR and r.mats == before, "wood still breaks, and gives nothing")
	check(not Blocks.CHISELABLE.has(Blocks.WOOD) and not Blocks.COPYABLE.has(Blocks.WOOD), "it is neither carved nor copied")
	end(m)


func test_highway_layer() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "builder")
	r.gadgets["highway"] = 4
	r.equipped = "highway"
	run(m, 0.2)
	var top := ARENA + Vector3i(2, 0, 0)
	check(m.try_use_equipped(r, {"cell": top + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false) == "", "placed on a floor")
	check(m.world.get_cell(top) == Blocks.HIGHWAY and m.world.get_cell(top + Vector3i(0, -1, 0)) == Blocks.STONE, "highway sits on the face; the block under it is untouched")
	check(Blocks.SOLID[Blocks.HIGHWAY] == 0 and not r.blocked_at(Vector3(top) + Vector3(0.5, 0, 0.5)), "it is a thin layer you walk on, not a block you bump into")
	r.position = Vector3(top) + Vector3(0.5, 0, 0.5)
	run(m, 0.2)
	check(r.on_floor and absf(r.position.y - ARENA.y) < 0.02, "a rat stands on the floor through it")
	check(r.move_speed() > Config.BASE_SPEED * 1.5, "and gets the highway speed boost")
	check(m.try_place_gadget(r, ARENA + Vector3i(0, 3, 0), "highway") != "" and int(r.gadgets["highway"]) == 3, "a highway needs a floor under it")
	m.world.set_block(top + Vector3i(0, -1, 0), Blocks.AIR)
	check(m.world.get_cell(top) == Blocks.AIR, "dig the floor away and the highway on it goes too")
	end(m)


func test_siege_floor_conveyor() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder", Vector3(-1.5, 0, 0))
	r.gadgets["cannon"] = 1
	r.gadgets["conveyor"] = 3
	run(m, 0.2)
	check(m.try_place_gadget(r, ARENA, "cannon") == "", "cannon placed")
	run(m, 1.0)
	check(m.world.get_cell(ARENA) == Blocks.CANNON, "it stays put with no conveyor near")
	# lay a conveyor on the floor NEXT to it (not under it), the way Q places them, facing +X
	r.equipped = "conveyor"
	var beside := ARENA + Vector3i(0, -1, 1)
	check(m.try_use_equipped(r, {"cell": beside, "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false, Vector3(1, 0, 0)) == "" and m.world.get_cell(beside + Vector3i(0, 1, 0)) == Blocks.CONV_XP, "conveyor laid on the floor beside the machine")
	run(m, 0.7)
	check(m.world.get_cell(ARENA + Vector3i(1, 0, 0)) == Blocks.CANNON, "the machine moves the way that conveyor faces")
	run(m, 1.5)
	check(m.world.get_cell(ARENA + Vector3i(1, 0, 0)) == Blocks.CANNON, "and stops once it has left the conveyor behind")
	# a different facing sends it a different way
	var c2 := ARENA + Vector3i(2, -1, 0)
	m.try_use_equipped(r, {"cell": c2, "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false, Vector3(0, 0, -1))
	check(m.world.get_cell(c2 + Vector3i(0, 1, 0)) == Blocks.CONV_ZN, "second conveyor faces -Z")
	run(m, 0.7)
	check(m.world.get_cell(ARENA + Vector3i(1, 0, -1)) == Blocks.CANNON, "direction always follows the conveyor's facing")
	# rolling over a highway layer puts the highway back behind it
	var road := ARENA + Vector3i(1, 0, -2)
	m.world.set_block(road, Blocks.HIGHWAY)
	m.world.set_block(ARENA + Vector3i(1, -1, -1), Blocks.CONV_ZN)   # under the machine: push it across the road tile
	var seen_on_road := false
	for i in 120:
		m.step(DT)
		seen_on_road = seen_on_road or m.world.get_cell(road) == Blocks.CANNON
	check(seen_on_road, "a conveyor can push a machine across a highway tile")
	check(m.world.get_cell(road) == Blocks.HIGHWAY and m.world.get_cell(road + Vector3i(0, 0, -1)) == Blocks.CANNON, "and the highway is still there after it rolls on")
	check(m.siege.machines.size() == 1, "still exactly one machine")
	end(m)


func test_wrecking_ball_table() -> void:
	check(SiegeSystem.ball_power(Blocks.DIRT) >= Blocks.HITS[Blocks.DIRT] and SiegeSystem.ball_power(Blocks.GRASS) >= Blocks.HITS[Blocks.GRASS], "dirt breaks in one ball hit")
	for pair: Array in [[Blocks.STONE, 2], [Blocks.BRICK, 2], [Blocks.OBSIDIAN, 4]]:
		var need := ceili(float(Blocks.HITS[pair[0]]) / float(SiegeSystem.ball_power(pair[0])))
		check(need == int(pair[1]), "%s takes %d ball hits (%d)" % [Blocks.block_name(pair[0]), pair[1], need])
	check(SiegeSystem.ball_power(Blocks.BEDROCK) == 0 and SiegeSystem.ball_power(Blocks.BASE_BLUE) == 0, "bedrock and bases are immune")
	# count real impacts in the simulation, per material
	for row: Array in [[Blocks.DIRT, 1], [Blocks.STONE, 2], [Blocks.OBSIDIAN, 4], [Blocks.GATE_RED, 10]]:
		var m := new_match()
		flat_arena(m, ARENA, 8)
		var r := arena_rat(m, 0, "builder", Vector3(-1.5, 0, 0))
		r.gadgets["crane"] = 1
		r.yaw = -PI / 2.0
		run(m, 0.2)
		m.try_place_gadget(r, ARENA, "crane")
		var mc: SiegeSystem.Machine = m.siege.machines[ARENA]
		mc.yaw = -PI / 2.0
		m.siege.try_operate(r, ARENA)
		var target := Vector3i(-99, 0, 0)
		var thuds := [0]
		m.fx.connect(func(kind: String, _pos: Vector3, data: Variant) -> void:
			if kind == "thud" and float(data) >= Config.CRANE_MIN_SPEED:
				thuds[0] += 1
		)
		# put the target where the ball first strikes
		var probe_cell := Vector3i(floori(SiegeSystem.ball_pos(mc).x + 1.6), ARENA.y, ARENA.z)
		target = probe_cell
		m.world.set_block(target, int(row[0]))
		var t := 0.0
		while m.world.get_cell(target) == int(row[0]) and t < 90.0:
			m.siege.fire(r)
			m.step(DT)
			t += DT
		check(m.world.get_cell(target) == Blocks.AIR, "%s gives way to the wrecking ball" % Blocks.block_name(int(row[0])))
		check(thuds[0] == int(row[1]), "%s: %d solid hits (counted %d)" % [Blocks.block_name(int(row[0])), int(row[1]), thuds[0]])
		end(m)
	# gates: two TNT blasts still do it
	var g := new_match()
	flat_arena(g, ARENA)
	g.world.set_block(ARENA + Vector3i(2, 0, 0), Blocks.GATE_RED)
	g.blast(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(g.world.get_cell(ARENA + Vector3i(2, 0, 0)) == Blocks.GATE_RED, "one blast: gate holds")
	g.blast(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(g.world.get_cell(ARENA + Vector3i(2, 0, 0)) == Blocks.AIR, "two blasts: gate falls")
	end(g)


func test_bonked_pilot() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var pilot := arena_rat(m, 0, "builder", Vector3(-1.2, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(-2.3, 0, 0))
	var mate := arena_rat(m, 0, "scout", Vector3(-1.2, 0, 1.2))
	pilot.gadgets["cannon"] = 1
	run(m, 0.2)
	m.try_place_gadget(pilot, ARENA, "cannon")
	for kind: String in ["bonk"]:
		check(m.siege.try_operate(pilot, ARENA) == "" and pilot.operating != -1, "pilot at the controls")
		check(not m.try_bonk(mate, pilot) and pilot.operating != -1, "a teammate cannot knock you off")
		var x0 := pilot.position.x
		check(m.try_bonk(foe, pilot), "enemy bonks the pilot")
		run(m, 0.3)
		check(pilot.operating == -1 and m.siege.machines[ARENA].operator == -1, "the pilot is thrown off the machine")
		check(pilot.position.x > x0 + 0.5 or absf(pilot.position.z - 0.5 - ARENA.z) > 0.5 or pilot.position.y > ARENA.y + 0.2, "and pushed back (moved %.2f)" % (pilot.position.x - x0))
		check(m.siege.fire(pilot) != "", "the machine no longer answers to them")
		run(m, 1.0)
		pilot.wish = Vector3(0, 0, 1)
		var z0 := pilot.position.z
		run(m, 0.4)
		pilot.wish = Vector3.ZERO
		check(pilot.position.z > z0 + 0.8, "they can walk normally afterwards")
		check(m.world.get_cell(ARENA) == Blocks.CANNON, "the machine itself is unharmed and can be re-manned")
	end(m)


func test_scrap_abundance() -> void:
	var total := 0
	var solid := 0
	for seed_n: int in [7, 21, 4242]:
		var m := new_match({"seed": seed_n})
		for id in m.world.data:
			if id == Blocks.SCRAP:
				total += 1
			if id == Blocks.STONE or id == Blocks.DIRT or id == Blocks.SCRAP:
				solid += 1
		end(m)
	var pct := 100.0 * total / solid
	print("    scrap: %d blocks per map on average, %.2f%% of diggable ground" % [total / 3, pct])
	check(total / 3 > 500, "plenty of scrap on a map (%d)" % (total / 3))
	end_noop()


func test_bots_complete_a_match() -> void:
	var m := new_match({"goal": 6, "seed": 7})
	var before := total_cheese(m)
	for team in 2:
		m.spawn_rat(team, "digger", true)
		m.spawn_rat(team, "scout", true)
	var limit := 8.0 * 60.0
	var dt := 1.0 / 30.0
	var first_score := -1.0
	while not m.over and m.time < limit:
		m.step(dt)
		if first_score < 0.0 and m.scores[0] + m.scores[1] > 0:
			first_score = m.time
	print("    bots: over=%s winner=%d score=%d-%d sim_time=%.0fs first_score=%.0fs" % [m.over, m.winner, m.scores[0], m.scores[1], m.time, first_score])
	check(m.scores[0] + m.scores[1] > 0, "bots find, carry and deposit cheese")
	check(m.over, "a bots-only match reaches the goal within 8 simulated minutes")
	check(total_cheese(m) == before, "cheese is conserved over a full match (%d vs %d)" % [total_cheese(m), before])
	for r in m.rats:
		check(not r.blocked(), "bot %d is not embedded in terrain" % r.id)
	end(m)


# ================================================================== siege & advanced voxel tools

func mask_layers(n: int) -> PackedByteArray:
	## A block mask with only the bottom n microvoxel layers present.
	var mask := PackedByteArray()
	mask.resize(Blocks.MICRO_COUNT)
	for y in n:
		for z in 7:
			for x in 7:
				mask[x + 7 * (z + 7 * y)] = 1
	return mask


func chisel(m: Match, r: Rat, cell: Vector3i, mv: Vector3i, add := false, mat := "stone") -> String:
	r.chisel_cd = 0.0
	r.stamina = 1000.0
	return m.try_chisel_add(r, cell, mv, mat) if add else m.try_chisel_remove(r, cell, mv)


func test_stone_and_obsidian() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var stone := ARENA + Vector3i(1, 0, 0)
	var obs := ARENA + Vector3i(0, 0, 1)
	m.world.set_block(stone, Blocks.STONE)
	m.world.set_block(obs, Blocks.OBSIDIAN)
	var n := 0
	while m.world.get_cell(stone) == Blocks.STONE and n < 40:
		r.dig_cd = 0.0
		m.try_dig(r, stone)
		n += 1
	check(n == 4 and int(r.mats["stone"]) == 1, "stone: 4 dig hits, yields stone (%d)" % n)
	n = 0
	while m.world.get_cell(obs) == Blocks.OBSIDIAN and n < 40:
		r.dig_cd = 0.0
		m.try_dig(r, obs)
		n += 1
	check(n == Blocks.OBSIDIAN_HITS and n == 12, "obsidian: 12 dig hits (%d)" % n)
	check(int(r.mats["obsidian"]) == 1, "obsidian yields its own material")
	check(m.try_place_mat(r, obs, "obsidian") == "" and m.world.get_cell(obs) == Blocks.OBSIDIAN, "obsidian can be built with")
	m.world.set_block(obs, Blocks.AIR)   # count only generated obsidian
	var per_half := [0, 0]
	for i in m.world.data.size():
		if m.world.data[i] == Blocks.OBSIDIAN:
			per_half[0 if (i % VoxelWorld.SX) < VoxelWorld.SX / 2 else 1] += 1
	check(per_half[0] == per_half[1] and per_half[0] > 30, "obsidian formations are mirrored (%d per side)" % per_half[0])
	for team in 2:
		var sp := MapGenerator.spawn_point(team)
		check(m.world.block_at(sp + Vector3(0, 0.5, 0)) == Blocks.AIR, "spawn %d is not buried" % team)
	end(m)


func test_chisel_rules() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var cell := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cell, Blocks.STONE)
	var hit := m.world.raycast_micro(r.eye(), Vector3(1, -0.3, 0), 5.0)
	check(not hit.is_empty() and hit["cell"] == cell and hit["normal"] == Vector3i(-1, 0, 0), "micro ray finds the block face")
	check(not hit.is_empty() and Vector3i(hit["micro"]).x == 0, "micro ray reports the microvoxel on that face")
	check(m.try_chisel_remove(r, cell, Vector3i(0, 3, 3)) == "", "chisel carves one microvoxel")
	check(m.world.has_micro(cell) and m.world.micro_count(cell) == 342, "exactly one of 343 removed")
	check(m.world.get_cell(cell) == Blocks.STONE, "the parent block is still stone")
	check(m.try_chisel_remove(r, cell, Vector3i(0, 3, 4)) == "wait", "chisel has its own rate limit")
	# carving costs stamina: holding the button down soon tires you out
	r.chisel_cd = 0.0
	r.stamina = 50.0
	m.try_chisel_remove(r, cell, Vector3i(0, 3, 4))
	check(absf(r.stamina - (50.0 - Config.CHISEL_STAMINA)) < 0.01, "each carve costs %.0f stamina" % Config.CHISEL_STAMINA)
	r.chisel_cd = 0.0
	r.stamina = Config.CHISEL_STAMINA - 1.0
	var tired := m.try_chisel_remove(r, cell, Vector3i(0, 3, 5))
	check(tired.begins_with("Too tired") and m.world.micro_at(cell, Vector3i(0, 3, 5)) and r.chisel_cd >= Config.CHISEL_TIRED_PAUSE - 0.01,
		"too tired: nothing carved, and a pause before the next try (%s)" % tired)
	var carved := 0
	r.stamina = r.max_stamina()
	r.chisel_cd = 0.0
	for i in 30 * 10:   # ten seconds holding the button
		if r.chisel_cd <= 0.0 and m.try_chisel_remove(r, cell, Vector3i(i % 7, 0, (i / 7) % 7)) == "":
			carved += 1
		m.step(DT)
	check(carved > 8 and carved < 30, "ten seconds of holding it carves only a handful (%d)" % carved)
	r.stamina = 1000.0
	check(chisel(m, r, cell, Vector3i(0, 3, 3)) != "", "cannot carve what is already gone")
	hit = m.world.raycast_micro(Vector3(cell) + Vector3(-0.5, 3.5 / 7.0, 3.5 / 7.0), Vector3(1, 0, 0), 5.0)
	check(not hit.is_empty() and Vector3i(hit["micro"]) == Vector3i(1, 3, 3), "ray passes through the carved hole to the next microvoxel")
	# ordinary digging still removes the whole block
	var n := 0
	while m.world.get_cell(cell) != Blocks.AIR and n < 20:
		r.dig_cd = 0.0
		m.try_dig(r, cell)
		n += 1
	check(n == 4 and not m.world.has_micro(cell) and not m.world.micro.has(cell), "Dig removes the whole carved block and its mask")
	# carve a block away completely
	m.world.set_block(cell, Blocks.DIRT)
	for y in 7:
		for z in 7:
			for x in 7:
				chisel(m, r, cell, Vector3i(x, y, z))
	check(m.world.get_cell(cell) == Blocks.AIR and not m.world.micro.has(cell), "removing all 343 microvoxels removes the block")
	for bad: int in [Blocks.CHEESE, Blocks.SCRAP, Blocks.TNT, Blocks.LADDER]:
		m.world.set_block(cell, bad)
		check(chisel(m, r, cell, Vector3i(0, 3, 3)) != "" and not m.world.has_micro(cell), "%s cannot be chiseled" % Blocks.block_name(bad))
	r.position = Vector3(14.0, MapGenerator.GROUND, 10.5)
	r.mats["stone"] = 5
	check(chisel(m, r, Vector3i(12, MapGenerator.GROUND - 1, 10), Vector3i(6, 6, 3)) != "", "base blocks cannot be carved")
	check(chisel(m, r, Vector3i(12, MapGenerator.GROUND, 10), Vector3i(6, 0, 3), true) != "", "cannot chisel material into a base")
	end(m)


func test_chisel_economy_is_zero_sum() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var air := ARENA + Vector3i(1, 0, 0)
	check(chisel(m, r, air, Vector3i(0, 0, 3), true) != "", "adding needs material")
	r.mats["stone"] = 1
	check(chisel(m, r, air, Vector3i(0, 0, 3), true) == "", "adds a microvoxel into empty space")
	check(m.world.get_cell(air) == Blocks.STONE and m.world.micro_count(air) == 1, "a one-microvoxel stone block exists")
	check(int(r.mats["stone"]) == 0 and int(r.micro_bank["stone"]) == 342, "one block was broken into 343 microvoxels, one spent")
	# the exploit this must stop: 1 microvoxel placed, whole block dug back out
	for i in 6:
		r.dig_cd = 0.0
		m.try_dig(r, air)
	check(m.world.get_cell(air) == Blocks.AIR, "dig removes the sliver")
	check(int(r.mats["stone"]) == 1 and int(r.micro_bank["stone"]) == 0, "digging a sliver returns a sliver, not a block")
	# carve and refill repeatedly: totals never change
	var solid := ARENA + Vector3i(0, 0, 1)
	m.world.set_block(solid, Blocks.STONE)
	for i in 20:
		chisel(m, r, solid, Vector3i(3, 3, 0))
		chisel(m, r, solid, Vector3i(3, 3, 0), true)
	check(int(r.mats["stone"]) * 343 + int(r.micro_bank["stone"]) == 343, "20 carve/refill cycles create nothing")
	check(not m.world.has_micro(solid), "a refilled block is a plain block again")
	check(chisel(m, r, solid, Vector3i(3, 3, 3), true) != "", "cannot add into a filled spot")
	end(m)


func test_chisel_collision_and_steps() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout", Vector3(-3, 0, 0))
	run(m, 0.3)
	# a 4-microvoxel ledge is climbed automatically
	m.world.set_mask(ARENA + Vector3i(0, 0, 0), Blocks.STONE, mask_layers(4))
	for dz in [-1, 1]:
		m.world.set_mask(ARENA + Vector3i(0, 0, dz), Blocks.STONE, mask_layers(4))
	r.wish = Vector3(1, 0, 0)
	run(m, 0.55)
	check(absf(r.position.y - (ARENA.y + 4.0 / 7.0)) < 0.03 and r.position.x > ARENA.x, "auto-climbs a 4-microvoxel step (y=%.3f)" % (r.position.y - ARENA.y))
	check(r.on_floor, "stands on carved geometry")
	run(m, 0.6)
	check(absf(r.position.y - ARENA.y) < 0.03 and r.position.x > ARENA.x + 1.3, "steps back down off it")
	# a 5-microvoxel ledge is not
	r.position = Vector3(ARENA) + Vector3(2.5, 0, 0.5)
	r.vel = Vector3.ZERO
	for dz in range(-8, 9):
		m.world.set_mask(ARENA + Vector3i(4, 0, dz), Blocks.STONE, mask_layers(5))
	run(m, 1.5)
	check(r.position.x < ARENA.x + 4.0 - Rat.RADIUS + 0.02 and r.position.y < ARENA.y + 0.05, "a 5-microvoxel ledge needs a jump (x=%.3f y=%.3f)" % [r.position.x - ARENA.x, r.position.y - ARENA.y])
	r.jump_pressed = true
	run(m, 0.8)
	check(r.position.x > ARENA.x + 4.0, "and a jump clears it")
	# a carved doorway: remove the lower part of a wall block and walk through
	r.wish = Vector3.ZERO
	var wall := ARENA + Vector3i(-5, 0, 4)
	var mask := PackedByteArray()
	mask.resize(343)
	for z in 7:
		for x in 7:
			mask[x + 7 * (z + 7 * 6)] = 1   # only the top layer remains: 6/7 of headroom < rat height
	m.world.set_mask(wall, Blocks.STONE, mask)
	r.position = Vector3(wall) + Vector3(0.5, 0, 1.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3(0, 0, -1)
	run(m, 0.6)
	check(r.position.z > wall.z + 1.0, "a gap lower than the rat is still a wall")
	m.world.set_block(wall, Blocks.AIR)
	# stairs carved out of solid blocks: 3 rising treads
	end(m)


func test_chisel_persists() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "scout")
	var cell := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(cell, Blocks.OBSIDIAN)
	for mv: Vector3i in [Vector3i(0, 0, 0), Vector3i(0, 6, 6), Vector3i(0, 3, 3), Vector3i(1, 3, 3)]:
		check(chisel(m, r, cell, mv) == "", "obsidian can be chiseled")
	var before: PackedByteArray = (m.world.micro[cell] as PackedByteArray).duplicate()
	var path := "user://test_maps/carved.bwmap"
	check(m.world.save_to(path), "carved map saves")
	m.world.set_block(cell, Blocks.AIR)
	check(not m.world.micro.has(cell), "carving cleared with the block")
	check(m.world.load_from(path), "carved map loads")
	check(m.world.get_cell(cell) == Blocks.OBSIDIAN and m.world.has_micro(cell), "carved block is back")
	check(m.world.micro.has(cell) and (m.world.micro[cell] as PackedByteArray) == before, "every microvoxel edit survived save and reload")
	check(m.world.micro.size() == 1, "untouched blocks carry no microvoxel data")
	end(m)


func test_pantograph() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	var a := ARENA + Vector3i(2, 0, 0)
	m.world.set_block(a, Blocks.STONE)
	m.world.set_block(a + Vector3i(1, 0, 0), Blocks.ICE)
	m.world.set_block(a + Vector3i(0, 1, 0), Blocks.CHEESE)
	m.world.set_block(a + Vector3i(1, 1, 0), Blocks.TNT)
	m.world.set_block(a + Vector3i(0, 0, 1), Blocks.SCRAP)
	var carved := mask_layers(3)
	carved[0] = 0   # an asymmetric notch so rotation is observable
	m.world.set_mask(a + Vector3i(1, 0, 1), Blocks.ICE, carved)
	var res := m.copy_region(r, a, a + Vector3i(1, 1, 1))
	check(res.has("blueprint"), "copies a region")
	var bp: Blueprint = res["blueprint"]
	check(bp.size == Vector3i(2, 2, 2) and bp.cells.size() == 3, "captures the 3 material blocks (%d)" % bp.cells.size())
	check(bp.skipped == 3, "cheese, TNT and scrap are never captured (%d skipped)" % bp.skipped)
	var need := bp.cost()
	check(int(need["stone"]) == 343 and int(need["ice"]) == 343 + 146, "material estimate counts carvings exactly")
	check(m.copy_region(r, a, a + Vector3i(12, 0, 0)).has("error"), "oversized selections are refused")
	# rotation
	var rot := bp.rotated()
	check(rot.size == Vector3i(2, 2, 2) and rot.cells.size() == 3, "rotates by a quarter turn")
	var four := bp.rotated().rotated().rotated().rotated()
	var same := true
	for i in bp.cells.size():
		var found := false
		for e in four.cells:
			if e["o"] == bp.cells[i]["o"] and e["id"] == bp.cells[i]["id"] and e["mask"] == bp.cells[i]["mask"]:
				found = true
		same = same and found
	check(same, "four quarter turns restore the original, carvings included")
	var notch_moved := false
	for e in rot.cells:
		if e["mask"] != null:
			var mk: PackedByteArray = e["mask"]
			notch_moved = mk[0] == 1 and mk[6] == 0 and mk.count(1) == 146
			check(e["o"] == Vector3i(0, 0, 1), "rotated block lands in the rotated position")
	check(notch_moved, "the carving itself is rotated with its block")
	# placement rules
	var dest := ARENA + Vector3i(-5, 0, -2)
	check(m.try_paste(r, bp, dest) != "", "refused without materials")
	check(m.world.get_cell(dest) == Blocks.AIR, "a refused paste builds nothing")
	r.mats["stone"] = 1
	r.mats["ice"] = 1
	check(m.try_paste(r, bp, dest).begins_with("Not enough ice"), "refused when one material is short")
	check(int(r.mats["stone"]) == 1 and int(r.mats["ice"]) == 1, "a refused paste costs nothing")
	r.mats["ice"] = 2
	check(m.paste_check(r, bp, dest) == "" and m.try_paste(r, bp, dest) == "", "pastes when affordable")
	check(m.world.get_cell(dest) == Blocks.STONE and m.world.get_cell(dest + Vector3i(1, 0, 0)) == Blocks.ICE, "blocks reproduced")
	check(m.world.get_cell(dest + Vector3i(0, 1, 0)) == Blocks.AIR and m.world.get_cell(dest + Vector3i(1, 1, 0)) == Blocks.AIR, "no cheese or TNT was duplicated")
	var pasted := dest + Vector3i(1, 0, 1)
	check(m.world.has_micro(pasted) and (m.world.micro[pasted] as PackedByteArray) == carved, "carved block reproduced microvoxel for microvoxel")
	check(int(r.mats["stone"]) == 0 and int(r.mats["ice"]) * 343 + int(r.micro_bank.get("ice", 0)) == 686 - 489, "exact materials deducted")
	check(m.try_paste(r, bp, dest) != "", "cannot paste into occupied space")
	r.mats["stone"] = 9
	r.mats["ice"] = 9
	check(m.try_paste(r, bp, r.feet_cell() - Vector3i(0, 0, 0)) != "", "cannot paste on top of a rat")
	r.position = Vector3(15.0, MapGenerator.GROUND, 10.5)
	check(m.try_paste(r, bp, Vector3i(11, MapGenerator.GROUND, 10)) == "Bases are protected", "cannot paste into a base")
	# a forged blueprint is rejected by the authority
	var forged := Blueprint.new()
	forged.size = Vector3i.ONE
	forged.cells.append({"o": Vector3i.ZERO, "id": Blocks.CHEESE, "mask": null})
	check(m.try_paste(r, forged, Vector3i(20, MapGenerator.GROUND + 6, 24)) != "", "a blueprint containing cheese is rejected")
	end(m)
	var f := new_match({"mode": "free"})
	var maestro := f.spawn_rat(0, "maestro", false)
	maestro.position = Vector3(40, 41, 10)
	check(f.try_paste(maestro, bp, Vector3i(40, 41, 12)) == "", "Chisel Maestro pastes without materials in Free Build")
	end(f)


func drop_stick(m: Match, at: Vector3, vel := Vector3.ZERO, fuse := 30.0) -> DynamiteSystem.Stick:
	return m.dynamite.spawn(at, vel, -1, fuse)


func test_dynamite_physics() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 10)
	for i in range(-11, 12):   # a walled yard, so a thrown stick rebounds instead of leaving the test
		for dy in 4:
			for edge: Vector3i in [Vector3i(i, dy, -11), Vector3i(i, dy, 11), Vector3i(-11, dy, i), Vector3i(11, dy, i)]:
				m.world.set_block(ARENA + edge, Blocks.OBSIDIAN)
	var r := arena_rat(m, 0, "saboteur", Vector3(-6, 0, 0))
	run(m, 0.3)
	var have := int(r.gadgets["dynamite"])
	r.equipped = "dynamite"
	check(m.try_use_equipped(r, {}, Vector3(1, 0.3, 0), false) == "", "throws Mobile TNT")
	check(int(r.gadgets["dynamite"]) == have - 1 and m.dynamite.sticks.size() == 1, "one stick consumed, one in flight")
	check(m.try_use_equipped(r, {}, Vector3(1, 0.3, 0), false) == "wait", "throws are rate limited")
	var s: DynamiteSystem.Stick = m.dynamite.sticks[0]
	var bounces := 0
	var was_falling := false
	var max_after_bounce := 0.0
	var t := 0.0
	var finite := true
	while m.dynamite.sticks.size() > 0 and t < 6.0:
		m.step(DT)
		t += DT
		finite = finite and is_finite(s.pos.x) and is_finite(s.pos.y) and absf(s.pos.x - ARENA.x) < 30.0 and s.pos.y > ARENA.y - 0.5
		if was_falling and s.vel.y > 0.5:
			bounces += 1
		was_falling = s.vel.y < -0.5
		if bounces > 0:
			max_after_bounce = maxf(max_after_bounce, s.pos.y - ARENA.y)
	check(bounces >= 2, "stick bounces (%d bounces)" % bounces)
	check(max_after_bounce > 0.35, "bounce has real height (%.2f)" % max_after_bounce)
	check(finite, "stick stays finite, above the floor and nearby")
	check(absf(t - Config.DYNAMITE_FUSE) < 0.1, "detonates when the %.1f s fuse runs out (%.2f)" % [Config.DYNAMITE_FUSE, t])
	check(s.pos.x > ARENA.x - 4.0, "thrown stick travelled (%.1f blocks)" % (s.pos.x - (ARENA.x - 6.0)))
	# gentle placement stays close
	r.throw_cd = 0.0
	m.try_use_equipped(r, {}, Vector3(1, 0, 0), true)
	var g: DynamiteSystem.Stick = m.dynamite.sticks[0]
	run(m, 1.5)
	check(absf(g.pos.x - r.position.x) < 2.0 and g.resting, "Ctrl+Q sets it down nearby (%.2f)" % absf(g.pos.x - r.position.x))
	# ice vs stone: same shove, ice slides further
	m.dynamite.sticks.clear()
	for i in 14:
		m.world.set_block(ARENA + Vector3i(-7 + i, -1, 5), Blocks.ICE)
	var on_ice := drop_stick(m, Vector3(ARENA) + Vector3(-6.5, 0.2, 5.5), Vector3(5, 0, 0))
	var on_stone := drop_stick(m, Vector3(ARENA) + Vector3(-6.5, 0.2, 8.5), Vector3(5, 0, 0))
	run(m, 3.0)
	check(on_ice.pos.x - on_stone.pos.x > 2.0, "ice: slides much further (%.1f vs %.1f)" % [on_ice.pos.x - ARENA.x + 6.5, on_stone.pos.x - ARENA.x + 6.5])
	# rolls down carved stairs
	m.dynamite.sticks.clear()
	for i in 4:
		m.world.set_mask(ARENA + Vector3i(i, 0, -5), Blocks.STONE, mask_layers(7 - i * 2 if i < 3 else 1))
	var roller := drop_stick(m, Vector3(ARENA) + Vector3(0.5, 1.3, -4.5), Vector3(2.5, 0, 0))
	run(m, 2.5)
	check(roller.pos.x > ARENA.x + 2.0 and roller.pos.y < ARENA.y + 0.6, "tumbles down carved steps (x=%.1f y=%.2f)" % [roller.pos.x - ARENA.x, roller.pos.y - ARENA.y])
	end(m)


func test_dynamite_traps() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 10)
	# spring launches it
	m.world.set_block(ARENA + Vector3i(0, 0, 0), Blocks.SPRING)
	var s := drop_stick(m, Vector3(ARENA) + Vector3(0.5, 2.0, 0.5))
	var top := 0.0
	for i in 150:
		m.step(DT)
		top = maxf(top, s.pos.y - ARENA.y)
	check(top > 4.0, "spring launches dynamite (%.1f blocks up)" % top)
	check(is_finite(s.pos.y) and s.pos.y < ARENA.y + 12.0 and m.dynamite.sticks.has(s), "spring bouncing stays stable")
	m.dynamite.sticks.clear()
	m.world.set_block(ARENA, Blocks.AIR)
	# conveyor carries it in its direction
	for i in 6:
		m.world.set_block(ARENA + Vector3i(i - 2, 0, 3), Blocks.CONV_XP)
	s = drop_stick(m, Vector3(ARENA) + Vector3(-1.5, 0.3, 3.5))
	run(m, 1.5)
	check(s.pos.x > ARENA.x + 1.0, "conveyor carries dynamite along (+%.1f)" % (s.pos.x - ARENA.x + 1.5))
	m.dynamite.sticks.clear()
	# sticky trap stops it
	m.world.set_block(ARENA + Vector3i(2, 0, -3), Blocks.STICKY_RED)
	s = drop_stick(m, Vector3(ARENA) + Vector3(-2.5, 0.2, -2.5), Vector3(7, 0, 0))
	var free_roll := drop_stick(m, Vector3(ARENA) + Vector3(-2.5, 0.2, -5.5), Vector3(7, 0, 0))
	run(m, 2.0)
	check(floori(s.pos.x) == ARENA.x + 2 and s.vel.length() < 0.1, "sticky trap stops dynamite on the pad (x=%.2f)" % (s.pos.x - ARENA.x))
	check(free_roll.pos.x > s.pos.x + 0.5, "without glue it would have rolled on")
	m.dynamite.sticks.clear()
	# mouse trap snaps and jolts it
	var trap := ARENA + Vector3i(-4, 0, 6)
	m.world.set_block(trap, Blocks.TRAP_BLUE)
	s = drop_stick(m, Vector3(trap) + Vector3(0.5, 1.0, 0.5))
	var jolt := 0.0
	for i in 60:
		m.step(DT)
		jolt = maxf(jolt, s.vel.y)
	check(m.world.get_cell(trap) == Blocks.AIR and jolt > 5.0, "mouse trap snaps shut and jolts the stick")
	m.dynamite.sticks.clear()
	# pitfall: falls straight through
	var pit := ARENA + Vector3i(5, -1, 6)
	m.world.set_block(pit, Blocks.PIT_BLUE)
	s = drop_stick(m, Vector3(pit) + Vector3(0.5, 2.0, 0.5))
	run(m, 1.0)
	check(s.pos.y < ARENA.y - 1.5, "dynamite drops through a pitfall")
	m.dynamite.sticks.clear()
	# wall spring bats it back
	for dy in 2:
		m.world.set_block(ARENA + Vector3i(4, dy, -7), Blocks.WALL_SPRING)
	s = drop_stick(m, Vector3(ARENA) + Vector3(1.5, 0.3, -6.5), Vector3(6, 0, 0))
	var back := 0.0
	for i in 60:
		m.step(DT)
		back = minf(back, s.vel.x)
	check(back < -8.0, "wall spring deflects dynamite hard (%.1f)" % back)
	end(m)


func test_dynamite_blast() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var booms: Array[Vector3] = []
	m.fx.connect(func(kind: String, pos: Vector3, _d: Variant) -> void:
		if kind == "boom":
			booms.append(pos))
	var near := arena_rat(m, 1, "scout", Vector3(1.5, 0, 0))
	near.carried = 2
	var before := total_cheese(m)
	var dirt := ARENA + Vector3i(0, 0, 1)
	var far_dirt := ARENA + Vector3i(0, 0, 2)
	var stone := ARENA + Vector3i(-1, 0, 0)
	var far_stone := ARENA + Vector3i(-2, 0, 0)
	var obs := ARENA + Vector3i(0, 0, -1)
	var carved := ARENA + Vector3i(1, 0, 1)
	var tnt := ARENA + Vector3i(-1, 0, -2)
	var chained := ARENA + Vector3i(-3, 0, -3)
	m.world.set_block(dirt, Blocks.DIRT)
	m.world.set_block(far_dirt, Blocks.DIRT)
	m.world.set_block(stone, Blocks.STONE)
	m.world.set_block(far_stone, Blocks.STONE)
	m.world.set_block(obs, Blocks.OBSIDIAN)
	m.world.set_mask(carved, Blocks.DIRT, mask_layers(5))
	m.world.set_block(tnt, Blocks.TNT)
	m.world.set_block(chained, Blocks.STONE)
	var s := drop_stick(m, Vector3(ARENA) + Vector3(0.5, 0.2, 0.5), Vector3.ZERO, 0.5)
	var other := drop_stick(m, Vector3(ARENA) + Vector3(1.5, 0.2, -0.5), Vector3.ZERO, 30.0)
	run(m, 0.55)
	check(booms.size() == 1, "stick explodes")
	check(m.world.get_cell(dirt) == Blocks.AIR, "adjacent dirt is destroyed")
	check(m.world.get_cell(stone) == Blocks.STONE and int(m.world.damage.get(stone, 0)) > 0, "adjacent stone is cracked, not removed (damage %d of 4)" % int(m.world.damage.get(stone, 0)))
	check(int(m.world.damage.get(far_stone, 0)) < int(m.world.damage.get(stone, 0)), "damage falls off with distance")
	check(m.world.get_cell(far_dirt) == Blocks.DIRT, "dirt two blocks out survives a small charge")
	check(m.world.get_cell(obs) == Blocks.OBSIDIAN and int(m.world.damage.get(obs, 0)) <= 4, "obsidian resists")
	check(m.world.get_cell(carved) == Blocks.AIR and not m.world.micro.has(carved) and not m.world.has_micro(carved), "carved block removed cleanly: no leftover microvoxels")
	check(near.knock > 0.0 and near.vel.length() > 5.0, "nearby rat is knocked back")
	check(near.carried == 1, "and drops one cheese")
	check(m.rats.has(near) and near.position.distance_to(MapGenerator.spawn_point(1)) > 20.0, "nobody is killed or sent home by a blast")
	run(m, 0.6)
	check(booms.size() >= 3, "chain reaction: the other stick and the TNT block go off (%d blasts)" % booms.size())
	check(not m.dynamite.sticks.has(other) and m.world.get_cell(tnt) == Blocks.AIR, "chained charges are spent")
	check(m.world.get_cell(chained) == Blocks.AIR or int(m.world.damage.get(chained, 0)) > 0, "the chained TNT damaged terrain the stick could not reach")
	check(total_cheese(m) == before, "blasts never create or destroy cheese")
	check(m.world.micro.is_empty(), "no stray carving data after the chain")
	# same rule for both explosives
	check(Config.TNT_POWER > Config.DYNAMITE_POWER and Config.TNT_RADIUS > Config.DYNAMITE_RADIUS, "stationary TNT stays the bigger charge")
	end(m)


func test_new_traps_vs_rats() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var owner := arena_rat(m, 0, "scout")
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, 3))
	# pitfall: floor for owners, hole for enemies
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			m.world.set_block(ARENA + Vector3i(dx, -1, dz), Blocks.PIT_BLUE)
			m.world.set_block(ARENA + Vector3i(dx, -1, 3 + dz), Blocks.PIT_BLUE)
	run(m, 0.6)
	check(owner.on_floor and absf(owner.position.y - ARENA.y) < 0.02, "owner stands on its pitfall")
	check(foe.position.y < ARENA.y - 1.0, "enemy falls through it")
	# sticky trap slows enemies only
	foe.position = Vector3(ARENA) + Vector3(5.5, 0, 5.5)
	owner.position = Vector3(ARENA) + Vector3(5.5, 0, -5.5)
	foe.vel = Vector3.ZERO
	m.world.set_block(ARENA + Vector3i(5, 0, 5), Blocks.STICKY_BLUE)
	m.world.set_block(ARENA + Vector3i(5, 0, -5), Blocks.STICKY_BLUE)
	run(m, 0.2)
	check(foe.slow > 0.0 and owner.slow <= 0.0, "sticky trap slows enemies, not its owners")
	# wall spring flings a rat that runs into it
	for dy in 2:
		m.world.set_block(ARENA + Vector3i(-4, dy, 6), Blocks.WALL_SPRING)
	owner.position = Vector3(ARENA) + Vector3(-1.5, 0, 6.5)
	owner.vel = Vector3.ZERO
	owner.wish = Vector3(-1, 0, 0)
	var flung := 0.0
	for i in 60:
		m.step(DT)
		flung = maxf(flung, owner.vel.x)
	check(flung > 8.0, "wall spring launches a rat back the way it came (%.1f)" % flung)
	end(m)


func siege_setup(kind: String, extra: Dictionary = {}) -> Array:
	## [match, operator rat, machine] with the machine at ARENA facing +X.
	var m := new_match(extra)
	flat_arena(m, ARENA, 9)
	var r := arena_rat(m, 0, "builder", Vector3(-1, 0, 0))
	r.yaw = -PI / 2.0
	r.gadgets[kind] = 1
	check(m.try_place_gadget(r, ARENA, kind) == "", "%s placed from the pack" % kind)
	var mc: SiegeSystem.Machine = m.siege.machines.get(ARENA)
	check(mc != null and mc.team == 0 and mc.owner == r.id, "%s is registered to its owner" % kind)
	check(m.siege.try_operate(r, ARENA) == "" and r.operating == mc.uid, "owner takes the controls")
	return [m, r, mc]


func test_cannon() -> void:
	var setup := siege_setup("cannon")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	for dz in range(-3, 4):
		for dy in 5:
			m.world.set_block(ARENA + Vector3i(7, dy, dz), Blocks.STONE)
	var kinds := {}
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds[kind] = true)
	m.siege.aim(r, -PI / 2.0, 0.06)
	check(absf(mc.yaw + PI / 2.0) < 0.001 and absf(mc.pitch - 0.06) < 0.001, "rotation and elevation follow the operator")
	m.siege.aim(r, 0.3, 3.0)
	check(mc.pitch <= 1.2, "elevation is limited")
	m.siege.aim(r, -PI / 2.0, 0.06)
	var arc := m.siege.predict(mc)
	check(arc.size() >= 2 and floori(arc[-1].x) == ARENA.x + 7, "aiming preview ends on the wall")
	r.scrap = 7
	check(m.siege.fire(r) == "" and m.siege.shots.size() == 1, "fires a physical projectile")
	check(r.scrap == 5, "a shot costs the gunner %d scrap (%d left)" % [Config.CANNON_SCRAP, r.scrap])
	check(m.siege.fire(r) == "wait", "cannon has a cooldown")
	var travelled := 0
	while m.siege.shots.size() > 0 and travelled < 200:
		m.step(DT)
		travelled += 1
	check(travelled > 5 and travelled < 60, "projectile takes visible time to arrive (%d ticks)" % travelled)
	var three := 0
	var twos := 0
	var ones := 0
	var struck := Vector3i.ZERO
	for c: Vector3i in m.world.damage:
		if int(m.world.damage[c]) == 3:
			three += 1
			struck = c
		elif int(m.world.damage[c]) == 2:
			twos += 1
		elif int(m.world.damage[c]) == 1:
			ones += 1
	check(three == 1 and struck.x == ARENA.x + 7, "struck block takes 3x dig damage")
	# the wall is one block thick, so the 3x3x3 blast finds 9 of its blocks
	var faces_ok := true
	for n: Vector3i in [Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		faces_ok = faces_ok and int(m.world.damage.get(struck + n, 0)) == 2
	var corners_ok := true
	for n: Vector3i in [Vector3i(0, 1, 1), Vector3i(0, 1, -1), Vector3i(0, -1, 1), Vector3i(0, -1, -1)]:
		corners_ok = corners_ok and int(m.world.damage.get(struck + n, 0)) == 1
	check(twos == 4 and faces_ok, "the blocks touching it take 2 hits (%d)" % twos)
	check(ones == 4 and corners_ok, "the blast reaches the corners of a 3x3x3 too, for 1 hit (%d)" % ones)
	check(arc[-1].distance_to(Vector3(struck) + Vector3(0.5, 0.5, 0.5)) < 1.2, "shot lands where the preview said")
	check(kinds.has("cannon") and kinds.has("impact"), "firing and impact feedback are emitted")
	# second shot at the same spot: stone (4) breaks, neighbours are at 2
	run(m, Config.CANNON_COOLDOWN + 0.1)
	m.siege.fire(r)
	run(m, 1.0)
	check(m.world.get_cell(struck) == Blocks.AIR, "a second hit breaks the stone")
	var holes := 0
	for n: Vector3i in [Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		holes += 1 if m.world.get_cell(struck + n) == Blocks.AIR else 0
	check(holes == 4, "and the four stones touching it (2 + 2 hits)")
	check(int(r.mats["stone"]) == 5, "cannon-mined stone goes to the gunner (%d)" % int(r.mats["stone"]))
	# obsidian resists by its durability
	m.world.set_block(struck, Blocks.OBSIDIAN)
	run(m, Config.CANNON_COOLDOWN)
	m.siege.fire(r)
	run(m, 1.0)
	check(m.world.get_cell(struck) == Blocks.OBSIDIAN and int(m.world.damage.get(struck, 0)) == 3, "obsidian takes the hit and stands (3 of 12)")
	# out of scrap: no shot
	run(m, Config.CANNON_COOLDOWN)
	check(r.scrap == 1 and m.siege.fire(r).begins_with("Each shot costs") and m.siege.shots.is_empty(), "with under 2 scrap it won't fire")
	# knockback: a direct hit throws a rat hard, and the blast shoves the rats around it
	var foe := arena_rat(m, 1, "scout", Vector3(4.5, 0, 0))
	var near := arena_rat(m, 1, "digger", Vector3(6.0, 0, 1.6))
	var mate := arena_rat(m, 0, "digger", Vector3(6.0, 0, -1.6))
	run(m, 0.3)
	r.scrap = 10
	var shot := SiegeSystem.Shot.new()
	shot.pos = foe.center() - Vector3(1.0, 0, 0)
	shot.vel = Vector3(Config.CANNON_SPEED, 0, 0)
	shot.owner = r.id
	shot.team = 0
	m.siege._fly(shot, 0.1)
	check(foe.vel.x > 10.0 and foe.vel.y > 5.0 and foe.knock > 0.0, "a direct hit throws a rat hard (%s)" % str(foe.vel))
	shot = SiegeSystem.Shot.new()
	shot.pos = Vector3(ARENA) + Vector3(6.5, 0.5, 0.5)
	shot.vel = Vector3(Config.CANNON_SPEED, 0, 0)
	shot.owner = r.id
	shot.team = 0
	m.siege._impact(shot)
	check(near.vel.length() > 5.0 and near.vel.z > 0.0 and near.knock > 0.0, "the blast shoves an enemy beside it away (%s)" % str(near.vel))
	check(mate.knock <= 0.0 and mate.vel.length() < 1.0, "but not the gunner's teammate")
	# leaving restores normal movement
	check(r.operating != -1, "still at the controls")
	m.siege.release(r)
	check(r.operating == -1 and mc.operator == -1, "leaving frees the machine")
	var x0 := r.position.x
	r.wish = Vector3(-1, 0, 0)
	run(m, 0.5)
	check(r.position.x < x0 - 1.0, "normal movement works again")
	end(m)


func test_crane_and_dozer() -> void:
	var setup := siege_setup("crane")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	m.siege.aim(r, -PI / 2.0, 0.0)
	var column: Array[Vector3i] = [ARENA + Vector3i(4, 0, 0), ARENA + Vector3i(4, 1, 0)]
	for c in column:
		m.world.set_block(c, Blocks.STONE)
	var rest := SiegeSystem.ball_pos(mc)
	check(absf(rest.x - (ARENA.x + 3.0)) < 0.01 and absf(rest.y - (ARENA.y + 0.6)) < 0.01, "ball hangs from the boom tip")
	var max_speed := 0.0
	var max_jump := 0.0
	var last := rest
	var damaged := false
	var t := 0.0
	while t < 10.0:
		m.siege.fire(r)
		m.step(DT)
		t += DT
		var ball := SiegeSystem.ball_pos(mc)
		max_jump = maxf(max_jump, ball.distance_to(last))
		last = ball
		max_speed = maxf(max_speed, absf(mc.omega) * SiegeSystem.CRANE_CABLE)
		for c in column:
			if m.world.get_cell(c) == Blocks.AIR or int(m.world.damage.get(c, 0)) > 0:
				damaged = true
	check(max_speed > 4.0, "pumping builds up a real swing (%.1f blocks/s)" % max_speed)
	check(max_speed < 12.0 and max_jump < 0.3, "swing is smooth and bounded (max %.2f per tick)" % max_jump)
	check(damaged, "the ball damages what it hits")
	check(m.world.get_cell(column[0]) == Blocks.AIR, "repeated blows break stone")
	check(m.world.get_cell(ARENA) == Blocks.CRANE and m.siege.machines.has(ARENA), "the crane never damages itself")
	check(m.world.get_cell(ARENA + Vector3i(3, -1, 0)) == Blocks.STONE, "the floor under the swing is untouched")
	# slow contact does nothing
	m.world.set_block(column[0], Blocks.OBSIDIAN)
	mc.theta = 0.0
	mc.omega = 0.3
	m.siege.release(r)
	run(m, 3.0)
	check(int(m.world.damage.get(column[0], 0)) == 0, "a gentle nudge does no damage: impact depends on speed")
	end(m)

	setup = siege_setup("dozer")
	m = setup[0]
	r = setup[1]
	mc = setup[2]
	m.siege.aim(r, -PI / 2.0, 0.0)
	var cells := SiegeSystem.dozer_cells(mc)
	check(cells.size() == 6, "blade covers 3 wide x 2 high")
	for c in cells:
		check(c.x == ARENA.x + 1, "blade area is directly ahead")
		m.world.set_block(c, Blocks.DIRT)
	m.world.set_block(ARENA + Vector3i(2, 0, 0), Blocks.DIRT)
	m.world.set_block(ARENA + Vector3i(1, 2, 0), Blocks.DIRT)
	check(m.siege.fire(r) == "", "blade rams")
	var cleared := 0
	for c in cells:
		if m.world.get_cell(c) == Blocks.AIR:
			cleared += 1
	check(cleared == 6, "dirt in the blade area is cleared in one ram (%d of 6)" % cleared)
	check(m.world.get_cell(ARENA + Vector3i(2, 0, 0)) == Blocks.DIRT and m.world.get_cell(ARENA + Vector3i(1, 2, 0)) == Blocks.DIRT, "nothing outside the blade area is touched")
	check(int(r.mats["dirt"]) == 6, "bulldozed dirt goes to the driver")
	check(m.siege.fire(r) == "wait", "blade has a cooldown")
	m.world.set_block(cells[0], Blocks.STONE)
	run(m, Config.DOZER_COOLDOWN + 0.05)
	m.siege.fire(r)
	check(m.world.get_cell(cells[0]) == Blocks.STONE and int(m.world.damage[cells[0]]) == Config.DOZER_HIT, "stone needs two rams")
	m.siege.turn(r, -1)
	check(SiegeSystem.facing(mc) == Vector3i(0, 0, -1), "the driver turns the blade (a left turn: +X to -Z)")
	end(m)


func test_machine_transport() -> void:
	# conveyor underneath, stops when obstructed, operator rides along
	var setup := siege_setup("cannon")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	m.siege.aim(r, 0.7, 0.4)
	var uid := mc.uid
	for i in 5:
		m.world.set_block(ARENA + Vector3i(i, -1, 0), Blocks.CONV_XP)
	m.world.set_block(ARENA + Vector3i(5, 0, 0), Blocks.STONE)
	var rx := r.position.x
	run(m, 1.0)
	check(mc.cell.x > ARENA.x and mc.cell.x < ARENA.x + 4, "moves a block at a time, not instantly (at +%d after 1 s)" % (mc.cell.x - ARENA.x))
	run(m, 4.0)
	check(mc.cell == ARENA + Vector3i(4, 0, 0), "conveyor carries the machine in its direction until obstructed (+%d)" % (mc.cell.x - ARENA.x))
	check(m.world.get_cell(mc.cell) == Blocks.CANNON and m.world.get_cell(ARENA) == Blocks.AIR, "the grid follows the machine exactly")
	check(m.siege.machines.size() == 1 and m.siege.machines.has(mc.cell), "no duplicate or ghost machines")
	check(mc.uid == uid and mc.team == 0 and mc.owner == r.id, "ownership preserved")
	check(absf(mc.yaw - 0.7) < 0.001 and absf(mc.pitch - 0.4) < 0.001, "orientation preserved")
	check(mc.operator == r.id and r.operating == uid and r.position.x > rx + 3.5, "the operator rides along and keeps control")
	run(m, 2.0)
	check(mc.cell == ARENA + Vector3i(4, 0, 0), "stays put while obstructed")
	m.world.set_block(ARENA + Vector3i(5, 0, 0), Blocks.AIR)
	run(m, 1.0)
	check(mc.cell.x == ARENA.x + 6, "moves on once the way is clear, and the last belt tile shoves it one block past the end (+%d)" % (mc.cell.x - ARENA.x))
	run(m, 2.0)
	check(mc.cell.x == ARENA.x + 6, "then rests: no conveyor is next to it any more")
	end(m)
	# ice: keeps sliding after the conveyor ends
	setup = siege_setup("dozer")
	m = setup[0]
	mc = setup[2]
	m.siege.release(setup[1])
	(setup[1] as Rat).position += Vector3(0, 0, -6)
	m.world.set_block(ARENA + Vector3i(0, -1, 0), Blocks.CONV_XP)
	for i in range(1, 5):
		m.world.set_block(ARENA + Vector3i(i, -1, 0), Blocks.ICE)
	run(m, 6.0)
	check(mc.cell == ARENA + Vector3i(5, 0, 0), "slides across ice and stops on rough ground (+%d)" % (mc.cell.x - ARENA.x))
	end(m)
	# conveyor beside the machine, another machine in the way, and gravity
	setup = siege_setup("crane")
	m = setup[0]
	mc = setup[2]
	var r2: Rat = setup[1]
	m.siege.release(r2)
	r2.position = Vector3(ARENA) + Vector3(0.5, 0, -6.5)
	for i in 3:
		m.world.set_block(ARENA + Vector3i(i, 0, 1), Blocks.CONV_XP)
	r2.gadgets["cannon"] = 1
	r2.position = Vector3(ARENA) + Vector3(2.5, 0, -2.5)
	check(m.try_place_gadget(r2, ARENA + Vector3i(2, 0, 0), "cannon") == "", "second machine placed in the path")
	run(m, 3.0)
	# both machines sit beside the belt: the cannon rides to its end (+3), the crane queues behind it (+2)
	check(m.world.get_cell(ARENA + Vector3i(3, 0, 0)) == Blocks.CANNON, "the cannon ahead rides to the end of the belt")
	check(mc.cell == ARENA + Vector3i(2, 0, 0), "adjacent conveyors move it; it stops behind other equipment (+%d)" % (mc.cell.x - ARENA.x))
	check(m.siege.machines.size() == 2, "two machines, two records")
	for i in 3:
		m.world.set_block(ARENA + Vector3i(i, 0, 1), Blocks.AIR)
	m.world.set_block(ARENA + Vector3i(2, -2, 0), Blocks.STONE)
	m.world.set_block(ARENA + Vector3i(2, -1, 0), Blocks.AIR)
	run(m, 1.0)
	check(mc.cell == ARENA + Vector3i(2, -1, 0), "a machine with no floor under it drops")
	end(m)


func test_machine_rules() -> void:
	var setup := siege_setup("cannon")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	var mate := arena_rat(m, 0, "scout", Vector3(0, 0, 1.2))
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, -1.2))
	check(m.siege.try_operate(mate, ARENA) != "" and mc.operator == r.id, "only one rat can hold the controls")
	check(m.siege.try_operate(foe, ARENA) != "", "enemies cannot operate it")
	check(m.siege.fire(mate) != "" and m.siege.shots.is_empty(), "a rat that is not the operator cannot fire it")
	foe.dig_cd = 0.0
	m.try_dig(foe, ARENA)
	check(m.world.get_cell(ARENA) == Blocks.CANNON, "enemies cannot dig a machine up")
	mate.dig_cd = 0.0
	m.try_dig(mate, ARENA)
	check(m.world.get_cell(ARENA) == Blocks.CANNON, "it cannot be packed up while in use")
	# a bonk knocks the operator off
	foe.position = r.position + Vector3(0, 0, -1.0)
	check(m.try_bonk(foe, r), "operator can be bonked")
	run(m, 0.1)
	check(r.operating == -1 and mc.operator == -1, "a bonk knocks the operator off the controls")
	run(m, 1.0)
	check(m.siege.try_operate(mate, ARENA) == "", "a teammate can take over")
	m.siege.release(mate)
	# blasts do not destroy machines; pasting and placing cannot overlap them
	m.blast(Vector3(ARENA) + Vector3(0.5, 2.6, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)   # overhead: floor stays
	check(m.world.get_cell(ARENA) == Blocks.CANNON and m.siege.machines.has(ARENA), "machines survive explosions")
	run(m, 1.5)
	mate.position = Vector3(ARENA) + Vector3(0.5, 0, 1.5)
	mate.vel = Vector3.ZERO
	mate.mats["dirt"] = 3
	check(m.try_place_mat(mate, ARENA, "dirt") != "", "cannot build inside a machine")
	# save / load keeps machines, aim and ownership
	mc.yaw = 1.1
	var path := "user://test_maps/siege.bwmap"
	check(m.world.save_to(path, {"machines": m.siege.to_save()}), "saves with machines")
	mate.dig_cd = 0.0
	check(m.try_dig(mate, ARENA) and int(mate.gadgets.get("cannon", 0)) == 1, "own team packs it up and gets the item back")
	check(m.siege.machines.is_empty() and m.world.get_cell(ARENA) == Blocks.AIR, "packed machine leaves nothing behind")
	check(m.world.load_from(path), "loads")
	m.siege.from_save(m.world.loaded_extra.get("machines", []))
	var back: SiegeSystem.Machine = m.siege.machines.get(ARENA)
	check(back != null and back.kind == Blocks.CANNON and absf(back.yaw - 1.1) < 0.001 and back.team == 0, "machine, aim and team restored from the save")
	m.siege.from_save([{"kind": Blocks.CANNON, "cell": Vector3i(1, 1, 1)}, "junk", {"cell": 5}])
	check(m.siege.machines.is_empty() and m.world.get_cell(ARENA) == Blocks.AIR, "a save with bad machine records leaves no ghost machines")
	# workshop
	r.position = MapGenerator.spawn_point(0)
	r.scrap = 500
	for id: String in ["cannon", "crane", "dozer", "dynamite", "sticky", "pitfall", "wallspring"]:
		check(m.try_buy(r, id) == "", "workshop sells %s" % id)
	m.try_buy(r, "cannon")
	check(m.try_buy(r, "cannon") != "" and int(r.gadgets["cannon"]) == 2, "at most two of a siege machine in the pack")
	end(m)


func test_effect_sheets() -> void:
	for fx_name: String in FxSheets.SHEETS:
		var s: Dictionary = FxSheets.SHEETS[fx_name]
		var tex: Texture2D = load("res://assets/fx/%s.png" % fx_name)
		var rows := ceili(float(s["frames"]) / float(s["cols"]))
		check(tex != null and tex.get_width() == int(s["w"]) * int(s["cols"]) and tex.get_height() == int(s["h"]) * rows, "%s.png matches its FxSheets entry" % fx_name)
	var holder := Node3D.new()
	add_child(holder)
	check(FxSprite.play(holder, "no_such_effect", Vector3.ZERO) == null, "an unknown effect plays nothing")
	var once := FxSprite.play(holder, "dust", Vector3(1, 2, 3), 0.5)
	check(once != null and once.global_position.is_equal_approx(Vector3(1, 2, 3)), "an effect plays where it was asked")
	var dust: Dictionary = FxSheets.SHEETS["dust"]
	var life := float(dust["frames"]) / float(dust["fps"])
	once._process(life * 0.5)
	check(not once.is_queued_for_deletion() and once._frame > 0, "it animates")
	once._process(life * 0.6)
	check(once.is_queued_for_deletion(), "and frees itself after its last frame")
	var anchor := Node3D.new()
	holder.add_child(anchor)
	var loop := FxSprite.play(holder, "jetpack", Vector3(0, 0.5, 0), 0.4, anchor, 0.5)
	anchor.position = Vector3(5, 0, 0)
	loop._process(0.2)
	check(not loop.is_queued_for_deletion() and loop.global_position.distance_to(Vector3(5, 0, 0)) < 0.3, "a looping effect rides along with its rat")
	var lifted := (loop.offset.y - (float(FxSheets.SHEETS["jetpack"]["pivot"].y) - float(FxSheets.SHEETS["jetpack"]["h"]) * 0.5)) * loop.pixel_size
	check(absf(lifted - 0.5) < 0.01, "level with its feet, the picture lifted %.2f blocks up it (so it sorts behind the rat)" % lifted)
	loop._process(0.4)
	check(loop.is_queued_for_deletion(), "until its time is up")
	holder.queue_free()
	check(MatchView.break_sheet(Blocks.DIRT) == "break_dirt" and MatchView.break_sheet(Blocks.ICE) == "break_ice"
		and MatchView.break_sheet(Blocks.OBSIDIAN) == "break_dark" and MatchView.break_sheet(Blocks.SCRAP) == "break_scrap"
		and MatchView.break_sheet(Blocks.STONE) == "break_stone", "a broken block bursts in its own colours")
	for kind: String in ["spring", "jetpack", "dash", "jump", "land", "splash", "splash_out"]:
		check(NetServer.CLIENT_FX.has(kind), "online, a player's game may report '%s'" % kind)
	# papercraft: scrap is drawn by the terrain shader as foil, no picture texture
	check(BlockTextures.flags()[Blocks.SCRAP] == 0 and ChunkMesher.paper_code(Blocks.SCRAP) == ChunkMesher.PAPER_FOIL,
		"scrap is crumpled foil, drawn by the terrain shader")
	var w := VoxelWorld.new()
	w.set_raw(3, 3, 3, Blocks.SCRAP)
	w.set_raw(5, 3, 3, Blocks.DIRT)
	var plain := StandardMaterial3D.new()
	var mesh := ChunkMesher.build(w, Vector3i.ZERO, plain, plain)
	check(mesh.get_surface_count() == 1, "scrap and dirt share the one terrain surface (their paper material is in each vertex)")
	w.free()


func test_motion_and_splash_fx() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	# a pond flush with the ground, 3 deep, 5 wide (as in water_exit)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var inside := absi(dx) <= 2 and absi(dz) <= 2
			for dy in range(-3, 0):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.WATER if inside else Blocks.STONE)
			m.world.set_block(ARENA + Vector3i(dx, -4, dz), Blocks.STONE)
	# a one-block lava pit in the floor
	var pit := ARENA + Vector3i(-5, -1, 5)
	m.world.set_block(pit, Blocks.LAVA)
	m.world.set_block(pit + Vector3i(0, -1, 0), Blocks.STONE)
	var kinds: Array[String] = []
	var sizes: Array[float] = []
	m.fx.connect(func(kind: String, _p: Vector3, d: Variant) -> void:
		kinds.append(kind)
		sizes.append(1.0 if d == null else float(d)))
	var r := arena_rat(m, 0, "scout", Vector3(-5, 0, -5))
	run(m, 0.5)
	kinds.clear()
	r.jump_pressed = true
	m.step(DT)
	r.jump_pressed = false
	check(kinds.has("jump"), "jumping kicks up dust")
	run(m, 1.2)
	check(not kinds.has("land"), "an ordinary jump lands softly")
	kinds.clear()
	r.wish = Vector3(0, 0, 1)
	r.dash_pressed = true
	m.step(DT)
	r.dash_pressed = false
	r.wish = Vector3.ZERO
	check(kinds.has("dash"), "dashing kicks up dust")
	r.position = Vector3(ARENA) + Vector3(-4.5, 5, -4.5)
	r.vel = Vector3.ZERO
	r.on_floor = false
	run(m, 0.3)
	kinds.clear()
	run(m, 1.0)
	check(kinds.has("land"), "a long fall lands with a thump")
	# into the pond from a height, then leap back out
	r.position = Vector3(ARENA) + Vector3(0.5, 4, 0.5)
	r.vel = Vector3.ZERO
	kinds.clear()
	run(m, 1.5)
	check(kinds.count("splash") == 1 and not kinds.has("splash_out"), "dropping into water splashes once, and floating makes no more (%s)" % str(kinds))
	r.jump_held = true
	for i in 60:
		m.step(DT)
	r.jump_held = false
	check(kinds.has("splash_out"), "leaping up out of the water splashes")
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	r.vel = Vector3.ZERO
	run(m, 1.0)
	# a walk in from the bank is quiet
	kinds.clear()
	r.position = Vector3(ARENA) + Vector3(3.5, 0, 0.5)
	r.wish = Vector3(-1, 0, 0)
	run(m, 0.6)
	r.wish = Vector3.ZERO
	check(not kinds.has("splash"), "wading in from the bank makes no splash (%s)" % str(kinds))
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	r.vel = Vector3.ZERO
	run(m, 1.0)
	# loose cheese splashes (smaller) too, and sizzles on lava
	kinds.clear()
	sizes.clear()
	m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(1.5, 4, 1.5), Vector3.ZERO)
	run(m, 1.5)
	var i := kinds.find("splash")
	check(i >= 0 and sizes[i] < 1.0, "cheese dropped in the pond splashes, a small splash (%s)" % str(kinds))
	kinds.clear()
	var hot := m.spawn_pickup("cheese", Vector3(pit) + Vector3(0.5, 5, 0.5), Vector3.ZERO)
	run(m, 1.5)
	check(kinds.count("sizzle") == 1 and hot.pos.y > pit.y + 1.0, "cheese dropped on lava sizzles once and sits on top (%s, y=%.2f)" % [str(kinds), hot.pos.y - pit.y])
	# a splash sits on the pond's surface, whether you are in it or just above
	var view := MatchView.new()
	view.m = m
	var top := float(ARENA.y) - 1.0 + 0.88
	check(absf(view.surface(Vector3(ARENA) + Vector3(0.5, -2.5, 0.5), Blocks.WATER).y - top) < 0.01
		and absf(view.surface(Vector3(ARENA) + Vector3(0.5, 0.1, 0.5), Blocks.WATER).y - top) < 0.01, "splashes sit on the water's surface")
	check(absf(view.surface(Vector3(ARENA) + Vector3(-5.5, 3, 0.5), Blocks.WATER).y - (ARENA.y + 3)) < 0.01, "and stay put away from any water")
	view.free()
	end(m)


func cave_networks(w: VoxelWorld) -> Array[Dictionary]:
	## Connected pockets of underground air in team 0's half that reach into
	## the lower third: size, footprint, and whether they open to the sky.
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	var half := sx / 2
	var tops := PackedInt32Array()
	tops.resize(half * sz)
	for x in half:
		for z in sz:
			tops[x * sz + z] = w.surface_y(x, z)
	var seen := PackedByteArray()
	seen.resize(w.data.size())
	var out: Array[Dictionary] = []
	for y in range(MapGenerator.CAVE_LAVA_Y + 1, MapGenerator.DEEP_TOP + 1):
		for z in sz:
			for x in half:
				var i := x + sx * (z + sz * y)
				if seen[i] == 1 or w.data[i] != Blocks.AIR or y >= tops[x * sz + z]:
					continue
				var net := {"size": 0, "x0": x, "x1": x, "z0": z, "z1": z, "sky": false}
				var queue := PackedInt32Array([i])
				seen[i] = 1
				var head := 0
				while head < queue.size():
					var c := queue[head]
					head += 1
					var cx := c % sx
					var cz := (c / sx) % sz
					var cy := c / (sx * sz)
					net["size"] += 1
					net["x0"] = mini(net["x0"], cx)
					net["x1"] = maxi(net["x1"], cx)
					net["z0"] = mini(net["z0"], cz)
					net["z1"] = maxi(net["z1"], cz)
					for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
						var nx := cx + d.x
						var ny := cy + d.y
						var nz := cz + d.z
						if nx < 0 or nx >= half or nz < 0 or nz >= sz or ny < 1 or ny >= VoxelWorld.SY:
							continue
						var n := nx + sx * (nz + sz * ny)
						if seen[n] == 1 or w.data[n] != Blocks.AIR:
							continue
						if ny >= tops[nx * sz + nz]:
							net["sky"] = true     # open air above the ground: this cave has a way out
							continue
						seen[n] = 1
						queue.append(n)
				out.append(net)
	return out


func test_deep_caves_and_riches() -> void:
	var deep := MapGenerator.DEEP_TOP
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	for seed_n: int in [4242, 7]:
		var m := new_match({"seed": seed_n})
		var w := m.world
		var cheese := [0, 0]
		var scrap := [0, 0]
		var pools := 0
		for i in w.data.size():
			var id := w.data[i]
			var y := i / (sx * sz)
			var low := 1 if y <= deep else 0
			if id == Blocks.CHEESE:
				cheese[low] += 1
			elif id == Blocks.SCRAP:
				scrap[low] += 1
			elif id == Blocks.LAVA and y > MapGenerator.CAVE_LAVA_Y and y <= deep:
				pools += 1
		var nets := cave_networks(w)
		var big := 0
		var widest := 0
		var open := 0
		for n: Dictionary in nets:
			if int(n["size"]) >= 300:
				big += 1
			widest = maxi(widest, maxi(int(n["x1"]) - int(n["x0"]), int(n["z1"]) - int(n["z0"])))
			if bool(n["sky"]) and int(n["size"]) >= 100:
				open += 1
		print("    seed %d: deep cheese %d (+%d higher), deep scrap %d (+%d), raised lava %d, networks %d (%d big, widest %d, %d open to the sky)" % [
			seed_n, cheese[1], cheese[0], scrap[1], scrap[0], pools, nets.size(), big, widest, open])
		# (before the deep caves, seed 4242 had 80 deep cheese, 1482 deep scrap, 208 raised lava, no way in from the surface)
		check(cheese[1] >= 110 and cheese[1] * 4 >= (cheese[0] + cheese[1]) * 3, "seed %d: most cheese is in the lower third (%d of %d)" % [seed_n, cheese[1], cheese[0] + cheese[1]])
		check(scrap[1] >= 2400, "seed %d: the lower third is rich in scrap (%d)" % [seed_n, scrap[1]])
		check(pools >= 500, "seed %d: lava pools and lakes through the lower third, not only the bottom sheet (%d cells)" % [seed_n, pools])
		check(big >= 3 and widest >= 60, "seed %d: big branching cave networks wander across the map (%d big, widest %d blocks)" % [seed_n, big, widest])
		check(open >= 2, "seed %d: caves climb out to the surface in a few places (%d)" % [seed_n, open])
		var shown := 0
		for i in w.data.size():
			var y := i / (sx * sz)
			if y <= MapGenerator.CAVE_LAVA_Y or y > deep or (w.data[i] != Blocks.CHEESE and w.data[i] != Blocks.SCRAP):
				continue
			var c := Vector3i(i % sx, y, (i / sx) % sz)
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				if w.get_cell(c + d) == Blocks.AIR:
					shown += 1
					break
		check(shown >= 120, "seed %d: scrap and cheese show in cave walls (%d blocks)" % [seed_n, shown])
		var hot := 0
		for t in 2:
			var b := MapGenerator.base_center(t)
			for x in range(int(b.x) - 20, int(b.x) + 21):
				for z in range(int(b.z) - 20, int(b.z) + 21):
					if Vector2(x + 0.5 - b.x, z + 0.5 - b.z).length() > 20.0:
						continue
					for y in range(1, MapGenerator.GROUND):
						if w.get_cell(Vector3i(x, y, z)) == Blocks.LAVA:
							hot += 1
		check(hot == 0, "seed %d: no lava within 20 blocks of either base (%d)" % [seed_n, hot])
		end(m)


func test_lobby_playground() -> void:
	var m := new_match({"mode": "lobby"})
	check(m.lobby and m.free_mode and m.bots.is_empty(), "the lobby is a free playground with no bots")
	var c := Vector3(MapGenerator.LOBBY_CENTER)
	var a := m.spawn_rat(0, "scout", false)
	var b := m.spawn_rat(0, "digger", false)
	var red := m.spawn_rat(1, "builder", false)
	run(m, 0.6)
	for r: Rat in [a, b, red]:
		check(r.position.distance_to(c) < 4.5 and r.on_floor and absf(r.position.y - c.y) < 0.05, "%s spawns standing on the plaza (%s)" % [r.class_id, str(r.position - c)])
		check(r.gear == "jetpack", "%s wears a jetpack" % r.class_id)
	check(a.class_id == "scout" and red.team == 1, "players keep their class and team")
	check(m.siege.machines.size() == MapGenerator.LOBBY_CANNONS.size(), "the cannon battery is ready (%d)" % m.siege.machines.size())
	# fixtures stay, the island can be dug
	var bull := MapGenerator.LOBBY_BULL
	var before := m.world.get_cell(bull)
	a.position = Vector3(bull) + Vector3(-2.5, -0.5, 0.5)
	a.dig_cd = 0.0
	m.try_dig(a, bull)
	check(m.world.get_cell(bull) == before and Blocks.is_paint(before), "the bullseye can't be dug")
	m.blast(Vector3(bull) + Vector3(-0.5, 0.5, 0.5), 3.0, 50.0)
	check(m.world.get_cell(bull) == before and m.world.get_cell(MapGenerator.LOBBY_CANNONS[0]) == Blocks.CANNON, "or blasted")
	var cannon: Vector3i = MapGenerator.LOBBY_CANNONS[1]
	b.position = Vector3(cannon) + Vector3(-1.5, 0, 0.5)
	b.dig_cd = 0.0
	m.try_dig(b, cannon)
	check(m.world.get_cell(cannon) == Blocks.CANNON and int(b.gadgets.get("cannon", 0)) == 0, "a lobby cannon can't be picked up")
	var ground := Vector3i(int(c.x) + 3, int(c.y) - 1, int(c.z) - 12)
	check(m.world.get_cell(ground) == Blocks.GRASS, "there is open grass to dig")
	b.position = Vector3(ground) + Vector3(0.5, 1, 1.5)
	b.dig_cd = 0.0
	m.try_dig(b, ground)
	check(m.world.get_cell(ground) == Blocks.AIR, "the island itself can be burrowed into")
	# teammates may bonk and shoot each other, and fly further than in a match
	a.position = c + Vector3(0.5, 0, 3.5)
	b.position = c + Vector3(1.5, 0, 3.5)
	a.bonk_cd = 0.0
	run(m, 0.1)
	check(m.try_bonk(a, b) and b.vel.length() > 15.0, "a teammate's bonk launches you (%.1f)" % b.vel.length())
	run(m, 2.0)
	check(m.siege.try_operate(red, cannon) != "", "you must stand at a cannon to man it")
	red.position = Vector3(cannon) + Vector3(-0.5, 0, 0.5)
	run(m, 0.1)
	check(m.siege.try_operate(red, cannon) == "", "a Red rat can man the lobby's cannon")
	var mc: SiegeSystem.Machine = m.siege.machines[cannon]
	mc.pitch = 0.0
	var target := m.siege.muzzle(mc) + m.siege.aim_dir(mc) * 4.0
	a.position = target - Vector3(0, 0.45, 0)
	a.vel = Vector3.ZERO
	a.knock = 0.0
	check(m.siege.fire(red) == "", "and fire it")
	var flung := 0.0
	for i in 40:
		m.step(DT)
		flung = maxf(flung, a.vel.length())
	check(flung > 15.0, "a cannonball flings a friend across the playground (%.1f)" % flung)
	m.siege.release(red)
	# the bullseye
	var cheers: Array[String] = []
	m.toast.connect(func(text: String, _t: int) -> void: cheers.append(text))
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	b.position = Vector3(bull) + Vector3(-Rat.RADIUS - 0.05, 0.1, 0.5)   # flat against the gold
	b.vel = Vector3.ZERO
	m.step(DT)
	check(kinds.has("bullseye") and cheers.size() > 0 and cheers[-1].contains("BULLSEYE"), "flying into the gold scores a BULLSEYE (%s %s at %s)" % [str(kinds), str(cheers), str(b.center() - Vector3(bull))])
	kinds.clear()
	run(m, 0.5)
	check(not kinds.has("bullseye"), "once, not every frame")
	# the diving board is over deep water, and respawning returns to the plaza
	var board_end := Vector3i(int(c.x), int(c.y) + 9, int(c.z) + 32)
	check(m.world.get_cell(board_end) == Blocks.WOOD, "a diving board")
	var deep := 0
	for y in range(board_end.y - 1, 0, -1):
		var id := m.world.get_cell(Vector3i(board_end.x, y, board_end.z))
		if id == Blocks.WATER:
			deep += 1
		elif id != Blocks.AIR:
			break
	check(deep >= 3, "with deep water under it (%d)" % deep)
	m.respawn(b)
	check(b.position.distance_to(c) < 4.5, "respawning brings you back to the plaza")
	check(not m.over and m.scores == [0, 0], "nobody wins a lobby")
	end(m)


func test_moves_and_blasts() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	# Ground Slam: jump, double jump, then a third press in mid-air thumps the block below
	var floor_cell := ARENA + Vector3i(0, -1, 0)
	m.world.set_block(floor_cell, Blocks.DIRT)
	var r := arena_rat(m, 0, "scout")
	run(m, 0.4)
	var double_jump := func(rat: Rat) -> void:
		rat.jump_pressed = true
		m.step(DT)
		rat.jump_pressed = false
		var guard := 0
		while rat.vel.y > 0.5 and guard < 120:
			m.step(DT)
			guard += 1
		rat.jump_pressed = true
		m.step(DT)
		rat.jump_pressed = false
	var slam := func(rat: Rat) -> void:
		double_jump.call(rat)
		for i in 6:
			m.step(DT)
		rat.jump_pressed = true
		m.step(DT)
		rat.jump_pressed = false
	kinds.clear()
	double_jump.call(r)
	run(m, 1.2)
	check(not kinds.has("pound") and int(m.world.damage.get(floor_cell, 0)) == 0, "a double jump alone (two presses) is no slam (%s)" % str(kinds))
	r.stamina = r.max_stamina()
	kinds.clear()
	slam.call(r)
	check(r.slamming and r.vel.y <= -Config.SLAM_SPEED + 0.01, "the third press starts a slam, heading down fast (%.1f)" % r.vel.y)
	run(m, 1.2)
	check(kinds.has("pound") and kinds.has("hit") and int(m.world.damage.get(floor_cell, 0)) == 1, "jump, double jump, jump: the slam gives the dirt below a dig hit (%s)" % str(kinds))
	check(not r.slamming, "and the slam ends on landing")
	m.world.set_block(floor_cell, Blocks.STONE)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.vel = Vector3.ZERO
	r.stamina = r.max_stamina()
	run(m, 1.0)
	kinds.clear()
	slam.call(r)
	run(m, 1.2)
	check(kinds.has("pound") and int(m.world.damage.get(floor_cell, 0)) == 1 and m.world.get_cell(floor_cell) == Blocks.STONE, "on stone it lands one dig hit")
	kinds.clear()
	r.jump_pressed = true
	m.step(DT)
	r.jump_pressed = false
	for i in 8:
		m.step(DT)
	r.jump_pressed = true    # (a second press: the double jump)
	m.step(DT)
	r.jump_pressed = false
	run(m, 1.2)
	check(not kinds.has("pound"), "a single jump and a double jump do nothing to the floor")
	# the jetpack lifts half as high with cheese aboard
	var light := arena_rat(m, 0, "scout", Vector3(-4, 0, -4))
	var heavy := arena_rat(m, 1, "scout", Vector3(4, 0, 4))
	light.gear = "jetpack"
	heavy.gear = "jetpack"
	heavy.carried = 1
	run(m, 0.4)
	var y0 := [light.position.y, heavy.position.y]
	light.gear_pressed = true
	heavy.gear_pressed = true
	m.step(DT)
	light.gear_pressed = false
	heavy.gear_pressed = false
	run(m, Config.JETPACK_TIME)
	var lift := [light.position.y - float(y0[0]), heavy.position.y - float(y0[1])]
	check(lift[1] > 1.0 and lift[1] < lift[0] * 0.65, "carrying cheese, the jetpack lifts about half as far (%.1f vs %.1f)" % [lift[1], lift[0]])
	# keys: 1-4 the pockets, Q / E flip, T / X the abilities, F uses machines, C sets the tool up
	check(Inputs.KEYS["pocket_flip_prev"][0] == KEY_Q and Inputs.KEYS["pocket_flip_next"][0] == KEY_E and not Inputs.KEYS.has("weapon")
		and Inputs.KEYS["pocket_1"][0] == KEY_1 and Inputs.KEYS["pocket_4"][0] == KEY_4 and not Inputs.KEYS.has("item_5")
		and Inputs.KEYS["quick_ability_1"][0] == KEY_T and Inputs.KEYS["quick_ability_2"][0] == KEY_X
		and Inputs.KEYS["interact"][0] == KEY_F and Inputs.KEYS["tool_config"][0] == KEY_C
		and Inputs.KEYS["dash"][0] == KEY_SHIFT and Inputs.KEYS["descend"][0] == KEY_CTRL
		and Inputs.KEYS["inventory"][0] == KEY_I and Inputs.KEYS["gear"][0] == KEY_TAB and not Inputs.KEYS.has("shortcut_up") and not Inputs.KEYS.has("cat_blocks"),
		"1-4 the pockets, Q / E flip, no R; T and X the abilities; Shift dashes, Ctrl goes down; F machines; I Manage Pockets; C tool settings")
	# TNT and team gadgets
	var o := ARENA + Vector3i(0, 0, 5)
	m.world.set_block(o + Vector3i(1, 0, 0), Blocks.TEAM_RED)
	m.world.set_block(o + Vector3i(-1, 0, 0), Blocks.TEAM_BLUE)
	m.world.set_block(o + Vector3i(0, 0, 1), Blocks.GATE_RED)
	kinds.clear()
	m.blast(Vector3(o) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(m.world.get_cell(o + Vector3i(1, 0, 0)) == Blocks.AIR and m.world.get_cell(o + Vector3i(-1, 0, 0)) == Blocks.AIR and kinds.count("break") >= 2, "TNT blows up team blocks, either team's")
	check(m.world.get_cell(o + Vector3i(0, 0, 1)) == Blocks.GATE_RED and kinds.has("hit"), "and cracks a team gate, visibly")
	m.blast(Vector3(o) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER)
	check(m.world.get_cell(o + Vector3i(0, 0, 1)) == Blocks.AIR, "a second blast breaks the gate")
	check(String(ClassDefs.shop_item("tnt")["desc"]).contains("Team Blocks") and String(ClassDefs.shop_item("teamblock")["desc"]).contains("TNT"), "the workshop says so")
	# Mobile TNT (and a Wind-up Decoy's blast) leaves team blocks and gates alone
	m.world.set_block(o + Vector3i(1, 0, 0), Blocks.TEAM_RED)
	m.world.set_block(o + Vector3i(0, 0, 1), Blocks.GATE_RED)
	m.world.set_block(o + Vector3i(0, 0, -1), Blocks.DIRT)
	m.blast(Vector3(o) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, -1, {}, true)
	check(m.world.get_cell(o + Vector3i(1, 0, 0)) == Blocks.TEAM_RED and m.world.get_cell(o + Vector3i(0, 0, 1)) == Blocks.GATE_RED
		and m.world.get_cell(o + Vector3i(0, 0, -1)) == Blocks.AIR, "a Mobile TNT blast breaks the dirt but not a Team Block or gate")
	m.blast(Vector3(o) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, -1, {}, true)
	check(m.world.get_cell(o + Vector3i(0, 0, 1)) == Blocks.GATE_RED, "not even two of them")
	check(String(ClassDefs.shop_item("dynamite")["desc"]).contains("only placed TNT"), "the Mobile TNT card says so")
	end(m)
	# hit sparks take the block's colour
	var holder := Node3D.new()
	add_child(holder)
	var spark := FxSprite.play(holder, "hit", Vector3.ZERO, 0.3, null, -1.0, Blocks.COLOR[Blocks.ICE])
	var mat := spark.material_override as ShaderMaterial
	check(mat != null and absf(float(mat.get_shader_parameter("hue")) - Blocks.COLOR[Blocks.ICE].h) < 0.001, "hit sparks are recoloured to the block")
	check(FxSprite.play(holder, "hit", Vector3.ZERO).material_override == null, "untinted effects draw as they are")
	holder.queue_free()
	# spilled liquid slopes down to the ground at its edges
	var w := VoxelWorld.new()
	var g := 10
	for x in range(20, 30):
		for z in range(20, 30):
			w.set_raw(x, g - 1, z, Blocks.STONE)
	for x in range(22, 25):
		for z in range(22, 25):
			w.set_raw(x, g, z, Blocks.WATER)          # a 3x3 puddle on open ground
	for x in range(26, 29):
		for z in range(22, 25):
			for y in [g, g + 1]:
				w.set_raw(x, y, z, Blocks.STONE)
	w.set_raw(27, g + 1, 23, Blocks.WATER)          # a 1x1 pool held by stone walls
	check(is_equal_approx(ChunkMesher.liquid_corner(w.data, 23, g, 23, Blocks.WATER), ChunkMesher.LIQUID_TOP), "the middle of a puddle is level")
	check(is_equal_approx(ChunkMesher.liquid_corner(w.data, 22, g, 22, Blocks.WATER), ChunkMesher.LIQUID_EDGE), "its outer edge runs down to the ground")
	check(is_equal_approx(ChunkMesher.liquid_corner(w.data, 27, g + 1, 23, Blocks.WATER), ChunkMesher.LIQUID_TOP), "water held by walls stays level to the brim")
	w.set_raw(23, g + 1, 23, Blocks.WATER)
	check(is_equal_approx(ChunkMesher.liquid_corner(w.data, 23, g, 23, Blocks.WATER), 1.0), "and rises to meet water stacked on it")
	w.free()


func test_knight_shield() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var knight := arena_rat(m, 0, "digger")
	knight.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	knight.scrap = 20
	check(m.try_buy(knight, "shield") == "" and knight.gear == "shield" and knight.scrap == 20 - int(ClassDefs.shop_item("shield")["cost"]), "the Rat Knight Shield is sold as gear")
	knight.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	knight.carried = 2
	run(m, 0.3)
	var walk := knight.move_speed()
	kinds.clear()
	knight.gear_pressed = true
	m.step(DT)
	knight.gear_pressed = false
	check(kinds.has("shield") and absf(knight.shield_t - Config.SHIELD_TIME) < 0.05 and knight.gear_cd > Config.SHIELD_TIME + Config.SHIELD_COOLDOWN - 0.1, "J raises it for %.0f s" % Config.SHIELD_TIME)
	check(absf(knight.move_speed() - walk * Config.SHIELD_CARRY_SPEED) < 0.01, "hauling cheese behind it is a quarter slower")
	var bully := arena_rat(m, 1, "scout", Vector3(1.0, 0, 0))
	run(m, 0.2)
	bully.bonk_cd = 0.0
	kinds.clear()
	var before := knight.vel
	m.try_bonk(bully, knight)
	check(kinds.has("shield_block") and knight.carried == 2 and knight.knock <= 0.0 and knight.vel.distance_to(before) < 1.0, "a bonk bounces off: no knock, no dropped cheese")
	# a cannonball glances off too
	var gun := ARENA + Vector3i(-5, 0, 0)
	var mc := m.siege.add_fixed(gun, Blocks.CANNON, -PI * 0.5)
	m.world.set_block(gun, Blocks.CANNON)
	mc.team = 1
	mc.pitch = 0.0
	bully.position = Vector3(gun) + Vector3(-0.5, 0, 0.5)
	run(m, 0.1)
	check(m.siege.try_operate(bully, gun) == "", "an enemy mans a cannon")
	knight.position = m.siege.muzzle(mc) + m.siege.aim_dir(mc) * 3.0 - Vector3(0, 0.45, 0)
	knight.vel = Vector3.ZERO
	kinds.clear()
	m.siege.fire(bully)
	run(m, 0.6)
	check(kinds.has("shield_block") and knight.carried == 2, "and a cannonball glances off the shield")
	m.siege.release(bully)
	# when it drops, bonks land again
	run(m, Config.SHIELD_TIME)
	check(knight.shield_t <= 0.0 and absf(knight.move_speed() - walk) < 0.01, "after %.0f s it drops" % Config.SHIELD_TIME)
	bully.position = knight.position + Vector3(1.0, 0, 0)
	bully.bonk_cd = 0.0
	run(m, 0.05)
	m.try_bonk(bully, knight)
	check(knight.vel.length() > 5.0 and knight.carried == 1, "and bonks land again")
	knight.gear_pressed = true
	m.step(DT)
	knight.gear_pressed = false
	check(knight.shield_t <= 0.0, "it needs %.0f s before it can be raised again" % Config.SHIELD_COOLDOWN)
	# online the authority checks the player's claim
	var plain := arena_rat(m, 1, "builder", Vector3(3, 0, 3))
	check(not m.raise_shield(plain), "no shield, no raising it")
	plain.gear = "shield"
	check(m.raise_shield(plain) and plain.shield_t > 0.0 and not m.raise_shield(plain), "a ready shield is raised once, then cools down")
	check(NetServer.CLIENT_FX.has("shield"), "a player's game reports raising it")
	end(m)


func test_core_hitstop() -> void:
	## The oldest verbs get the same beat the newest gizmos have: a bonk dealt
	## or taken, your own Ground Slam, the hit that breaks your block.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "scout", Vector3(0, 0, 0))
	var here := r.position
	var cell := ARENA + Vector3i(2, 0, 0)
	var none := Vector3i(-1, -1, -1)
	check(Config.HIT_HITSTOP > 0.0 and Config.HIT_HITSTOP <= 0.05, "a short beat (%.3f s): felt, not seen as a stall" % Config.HIT_HITSTOP)
	check(PlayerController.hit_beat_for("bonk", here, r, none, 9999), "a bonk that lands on us")
	r.bonk_cd = 0.0
	check(not PlayerController.hit_beat_for("bonk", here + Vector3(1.6, 0, 0), r, none, 9999), "someone else's bonk beside us: nothing")
	r.bonk_cd = Config.BONK_COOLDOWN
	check(PlayerController.hit_beat_for("bonk", here + Vector3(1.6, 0, 0), r, none, 9999), "the bonk we just dealt")
	check(not PlayerController.hit_beat_for("bonk", here + Vector3(9, 0, 0), r, none, 9999), "a far-off bonk: nothing")
	check(PlayerController.hit_beat_for("pound", here, r, none, 9999) and not PlayerController.hit_beat_for("pound", here + Vector3(3, 0, 0), r, none, 9999),
		"our own Ground Slam, not a neighbour's")
	check(PlayerController.hit_beat_for("break", Vector3(cell), r, cell, 50), "the hit that breaks the block we are digging")
	check(not PlayerController.hit_beat_for("break", Vector3(cell), r, cell, 2000) and not PlayerController.hit_beat_for("break", Vector3(cell + Vector3i(1, 0, 0)), r, cell, 50),
		"a block that breaks later, or another block: nothing")
	check(not PlayerController.hit_beat_for("hit", Vector3(cell), r, cell, 50), "an ordinary dig hit: nothing (only the break)")
	end(m)


func test_server_line_of_sight() -> void:
	## An online player's dig or bonk has to be in view: the server refuses one
	## aimed through a wall (a changed game could send any cell in reach).
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout", Vector3(0, 0, 0))
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.3)
	# a wall two blocks thick, three high, right in front (+x)
	for dx in [2, 3]:
		for dy in range(0, 3):
			for dz in range(-2, 3):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)
	var front := ARENA + Vector3i(2, 0, 0)
	var behind := ARENA + Vector3i(3, 0, 0)
	check(m.sees_cell(r.eye(), front), "the wall's near block is in view")
	check(not m.sees_cell(r.eye(), behind), "the block behind it is not")
	check(m.sees_cell(r.eye(), ARENA + Vector3i(0, -1, 0)), "the floor underfoot is in view")
	check(m.sees_cell(r.eye(), Vector3i(floori(r.eye().x), floori(r.eye().y), floori(r.eye().z))), "so is the cell the eye is in")
	# a see-through block (a ladder) does not hide the one behind it
	m.world.set_block(front, Blocks.LADDER)
	check(Blocks.OPAQUE[Blocks.LADDER] == 0 and m.sees_cell(r.eye(), behind), "through a ladder it is in view")
	m.world.set_block(front, Blocks.STONE)
	# offline (and bots): no check, as before
	r.dig_cd = 0.0
	var dmg := int(m.world.damage.get(behind, 0))
	m.try_dig(r, behind)
	check(int(m.world.damage.get(behind, 0)) > dmg or m.world.get_cell(behind) != Blocks.STONE, "offline, the old reach rule alone decides")
	# an online player: refused through the wall, fine in view
	r.net_peer = 7
	r.dig_cd = 0.0
	m.world.damage.erase(behind)
	check(not m.try_dig(r, behind) and int(m.world.damage.get(behind, 0)) == 0, "online, a dig through the wall is refused")
	r.dig_cd = 0.0
	check(m.try_dig(r, front), "and one at the block in view lands")
	# bonks: not through a wall
	var foe := arena_rat(m, 1, "scout", Vector3(1, 0, 3))
	foe.position = Vector3(ARENA) + Vector3(1.5, 0, 0.5)
	r.bonk_cd = 0.0
	check(m.try_bonk(r, foe), "online, a bonk on an enemy in view lands")
	foe.position = Vector3(ARENA) + Vector3(0.5, 0, 2.5)
	foe.vel = Vector3.ZERO
	for dy in range(0, 3):
		for dx in range(-2, 3):
			m.world.set_block(ARENA + Vector3i(dx, dy, 1), Blocks.STONE)
	r.bonk_cd = 0.0
	r.stun = 0.0
	check(not m.try_bonk(r, foe), "but not one through a wall")
	r.net_peer = 0
	end(m)


func test_snapshot_slow_lists() -> void:
	## Printer pads, Reinforcing Tape and clotheslines sit still for minutes:
	## they go in a snapshot when they change (and for a second after, and
	## once a second), not 20 times a second. A player's game keeps what it
	## last heard. An effect meant for one team never reaches the other.
	var m := new_match({"team_size": 1})
	flat_arena(m, ARENA)
	var r := arena_rat(m, 0, "builder")
	var ns := NetServer.new()
	ns.m = m
	for i in 3:
		ns._snapshot()
	var a := ARENA + Vector3i(2, 0, 0)
	m.reinforced[a] = 0
	m.tele_net = []
	var first := ns._snapshot()
	check(first.has("rf") and (first["rf"] as PackedInt32Array).size() == 4, "new tape goes out at once")
	var sent := 1
	var quiet: Dictionary = {}
	for i in 60:
		quiet = ns._snapshot()
		if quiet.has("rf"):
			sent += 1
	check(sent >= NetServer.SLOW_REPEAT and sent <= NetServer.SLOW_REPEAT + 4, "then for a second, then once a second (%d of 61 snapshots)" % sent)
	var with_it := var_to_bytes(first).size()
	var idle := ns._snapshot()
	if idle.has("rf"):
		idle = ns._snapshot()
	check(not idle.has("rf") and not idle.has("tp") and not idle.has("zp"), "an unchanged list stays off the wire")
	check(var_to_bytes(idle).size() < with_it, "so a quiet snapshot is smaller (%d < %d bytes)" % [var_to_bytes(idle).size(), with_it])
	# a player's game keeps the last list it heard
	var rep := new_match({"team_size": 1})
	rep.replica = true
	var welcome := ns._snapshot(true)
	check(welcome.has("rf") and welcome.has("tp") and welcome.has("zp"), "a joining player gets all of them")
	var nc := NetClient.new(rep, {"rat": -99, "snap": welcome, "world": m.world.snapshot(), "private": {}})
	add_child(nc)
	nc.on_snap(welcome)
	check(rep.reinforced.has(a), "their game shows the tape")
	nc.on_snap(idle)
	check(rep.reinforced.has(a), "and keeps it through a snapshot that doesn't mention it")
	m.reinforced.erase(a)
	var gone := ns._snapshot()
	check(gone.has("rf") and (gone["rf"] as PackedInt32Array).is_empty(), "tape torn off: an empty list goes out")
	nc.on_snap(gone)
	check(not rep.reinforced.has(a), "and their game takes it off")
	remove_child(nc)
	nc.free()
	ns.free()
	end(rep)
	# route alerts: only the team whose belt it is gets the effect
	var fx := [["route_alert", Vector3.ZERO, 1], ["place", Vector3.ZERO, null], ["route_alert", Vector3.ONE, 0]]
	var blue := NetServer.fx_for_team(fx, 0)
	var red := NetServer.fx_for_team(fx, 1)
	check(blue.size() == 2 and int(blue[1][2]) == 0 and String(blue[0][0]) == "place", "Blue gets its own alert and the shared effect")
	check(red.size() == 2 and int(red[0][2]) == 1, "Red gets only Red's alert")
	check(r != null, "")
	end(m)


func test_gizmos_work_unwatched() -> void:
	## Gizmos move cheese whether or not anyone is near: a belt into a base
	## banks its cheese with no rat in the match at all, with every rat at the
	## far side of the map, and with a rat standing beside it, in the same time.
	var times: Array[float] = []
	for mode in 3:
		var m := new_match({"goal": 8, "team_size": 1})
		var zone := MapGenerator.base_zone(0)
		var y := int(zone.position.y)
		var z := int(zone.position.z + zone.size.z * 0.5)
		var x0 := int(zone.position.x + zone.size.x)   # (the first cell outside the base)
		for dx in range(-3, 12):
			for dz in range(-1, 2):
				m.world.set_block(Vector3i(x0 + dx, y - 1, z + dz), Blocks.STONE)
				for dy in 4:
					m.world.set_block(Vector3i(x0 + dx, y + dy, z + dz), Blocks.AIR)
		for dx in range(-1, 10):
			m.world.set_block(Vector3i(x0 + dx, y, z), Blocks.CONV_XN)
		# a spring past the belt's far end throws the cheese onto it
		for r: Rat in m.rats.duplicate():
			m.rats.erase(r)
			r.queue_free()
		if mode == 1:
			var far := m.spawn_rat(1, "builder", false)
			far.position = Vector3(VoxelWorld.SX - 6.5, 60.0, VoxelWorld.SZ - 6.5)
		elif mode == 2:
			var near := m.spawn_rat(0, "builder", false)
			near.position = Vector3(x0 + 5.5, y, z + 1.5)
		var p := m.spawn_pickup("cheese", Vector3(x0 + 9.5, y + 0.4, z + 0.5), Vector3.ZERO)
		p.from_team = 0
		var t := 0.0
		while t < 12.0 and m.scores[0] == 0:
			m.step(DT)
			if mode == 1:
				m.rats[0].position = Vector3(VoxelWorld.SX - 6.5, 60.0, VoxelWorld.SZ - 6.5)   # (kept far away)
				m.rats[0].vel = Vector3.ZERO
			elif mode == 2:
				m.rats[0].position = Vector3(x0 + 5.5, y, z + 1.5)
				m.rats[0].vel = Vector3.ZERO
			t += DT
		check(m.scores[0] == 1, "%s: the belt banks its cheese (%.1f s)" % [["no rats at all", "every rat far away", "a rat beside it"][mode], t])
		times.append(t)
		end(m)
	check(absf(times[0] - times[2]) < 0.2 and absf(times[1] - times[2]) < 0.2, "and takes the same time watched or not (%s)" % str(times))


func test_results_stats_named() -> void:
	## Every tally the results screen lists has a name to show, and the
	## screen builds a card for a rat with each of them. (A tally without a
	## name stopped the results screen: "saves", 2026-12-13 to 12-16.)
	for k: String in Match.STATS:
		check(Match.STAT_NAMES.has(k) and String(Match.STAT_NAMES[k]) != "", "'%s' has a name on the results screen" % k)
	for list: Array in [Match.HIDDEN_STATS, Match.SCRAP_RACE_ONLY, Match.MENAGERIE_ONLY, Match.CAPTURE_ONLY, Match.NOT_IN_CAPTURE]:
		for k: String in list:
			check(Match.STATS.has(k), "'%s' in a results filter is a real tally" % k)


func test_bubble_shoes() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	# a pit three blocks wide across the arena
	for dx in range(2, 5):
		for dz in range(-8, 9):
			for dy in range(-5, 0):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	r.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	r.scrap = 30
	check(m.try_buy(r, "bubbles") == "" and r.gear == "bubbles" and r.scrap == 30 - int(ClassDefs.shop_item("bubbles")["cost"]), "Bubble Shoes are sold as gear")
	r.scrap = 20
	r.position = Vector3(ARENA) + Vector3(-0.5, 0, 0.5)
	run(m, 0.3)
	r.gear_pressed = true
	m.step(DT)
	r.gear_pressed = false
	check(r.bubbles_on, "J switches them on")
	var low := r.position.y
	r.wish = Vector3(1, 0, 0)
	var guard := 0
	while r.position.x < ARENA.x + 6.5 and guard < 600:
		m.step(DT)
		low = minf(low, r.position.y)
		guard += 1
	r.wish = Vector3.ZERO
	var made := 0
	for dx in range(2, 5):
		if m.world.get_cell(ARENA + Vector3i(dx, -1, 0)) == Blocks.BUBBLE:
			made += 1
	check(made == 3 and low > ARENA.y - 0.05, "walking off the edge, a bubble bridge forms under your feet (%d bubbles, lowest %.2f)" % [made, low - ARENA.y])
	check(r.scrap == 20 - made * Config.BUBBLE_COST, "each bubble costs %d scrap (%d left)" % [Config.BUBBLE_COST, r.scrap])
	kinds.clear()
	run(m, Config.BUBBLE_TIME + 0.2)
	check(m.world.get_cell(ARENA + Vector3i(3, -1, 0)) == Blocks.AIR and kinds.count("pop") == 3, "after %.0f s the bubbles pop" % Config.BUBBLE_TIME)
	# switched off, you fall
	r.gear_pressed = true
	m.step(DT)
	r.gear_pressed = false
	check(not r.bubbles_on, "J again switches them off")
	r.wish = Vector3(-1, 0, 0)
	run(m, 0.8)
	r.wish = Vector3.ZERO
	check(r.position.y < ARENA.y - 1.0, "and then a step off the edge is a fall")
	# no scrap, no bubbles
	r.position = Vector3(ARENA) + Vector3(-0.5, 0, 2.5)
	r.vel = Vector3.ZERO
	r.bubbles_on = true
	r.scrap = 1
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	run(m, 1.0)
	r.wish = Vector3.ZERO
	check(r.position.y < ARENA.y - 1.0 and r.scrap == 1, "with less than %d scrap you fall" % Config.BUBBLE_COST)
	# running out halfway across: one bubble, then an ordinary fall (no hovering)
	r.position = Vector3(ARENA) + Vector3(-0.5, 0, -5.5)
	r.vel = Vector3.ZERO
	r.scrap = Config.BUBBLE_COST + 1
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	var past := -1
	var frames := 0
	while frames < 240:
		m.step(DT)
		frames += 1
		if past < 0 and r.position.x > ARENA.x + 3.3:
			past = frames
		if past >= 0 and r.position.y < ARENA.y - 0.3:
			break
	r.wish = Vector3.ZERO
	var one := m.world.get_cell(ARENA + Vector3i(2, -1, -6)) == Blocks.BUBBLE and m.world.get_cell(ARENA + Vector3i(3, -1, -6)) == Blocks.AIR
	check(one and past >= 0 and frames - past <= 14, "out of scrap mid-bridge, the next step is a plain fall (%d frames)" % (frames - past))
	# a jump off the edge is a jump: the shoes don't catch it
	r.position = Vector3(ARENA) + Vector3(1.2, 0, -2.5)
	r.vel = Vector3.ZERO
	r.scrap = 20
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	r.jump_pressed = true
	m.step(DT)
	r.jump_pressed = false
	run(m, 0.25)
	r.wish = Vector3.ZERO
	run(m, 1.0)
	check(r.position.y < ARENA.y - 1.0 and r.scrap == 20, "jumping off on purpose drops you down")
	# the authority checks a player's request
	var far := ARENA + Vector3i(3, -1, 6)
	check(not m.place_bubble(r, far), "no bubble far from your feet")
	var other := arena_rat(m, 1, "digger", Vector3(-4, 0, -4))
	check(not m.place_bubble(other, ARENA + Vector3i(-4, -1, -4)), "or without the shoes")
	end(m)


func test_decoy_and_squeaker() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var blue := arena_rat(m, 0, "builder")
	var red := arena_rat(m, 1, "scout", Vector3(4, 0, 0))
	blue.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	blue.scrap = 40
	check(m.try_buy(blue, "decoy") == "" and int(blue.gadgets.get("decoy", 0)) == 1 and blue.scrap == 28, "a Cheese Decoy costs 12 scrap")
	check(m.try_buy(blue, "squeaker") == "" and int(blue.gadgets.get("squeaker", 0)) == 1 and blue.scrap == 13, "a Squeaker Pad costs 15")
	blue.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.3)
	# the decoy
	var spot := ARENA + Vector3i(0, 0, -2)
	check(m.try_place_gadget(blue, spot, "decoy") == "" and int(blue.gadgets.get("decoy", 0)) == 0, "placed: single use")
	check(Blocks.is_decoy(m.world.get_cell(spot)) and not m.world.cheese_cells.has(spot), "it's not real cheese")
	check(Blocks.COLOR[Blocks.DECOY_RED] == Blocks.COLOR[Blocks.CHEESE], "but it looks exactly like it")
	red.position = Vector3(spot) + Vector3(0.5, 0, 2.0)
	red.dig_cd = 0.0
	run(m, 0.1)
	kinds.clear()
	m.try_dig(red, spot)
	check(kinds.has("decoy") and red.stun >= Config.DECOY_STUN - 0.1 and m.world.get_cell(spot) == Blocks.AIR, "an enemy who digs it is dazed, and it's gone")
	m._give_gadget(blue, "decoy", 1)
	m.try_place_gadget(blue, spot, "decoy")
	blue.position = Vector3(spot) + Vector3(0.5, 0, 2.0)
	blue.dig_cd = 0.0
	run(m, 0.1)
	m.try_dig(blue, spot)
	check(int(blue.gadgets.get("decoy", 0)) == 1 and blue.stun <= 0.0 and m.world.get_cell(spot) == Blocks.AIR, "your own decoy comes back into your pack")
	# the squeaker
	var pad := ARENA + Vector3i(3, 0, 3)
	blue.position = Vector3(pad) + Vector3(-1.5, 0, 0.5)
	run(m, 0.1)
	check(m.try_place_gadget(blue, pad, "squeaker") == "" and Blocks.is_squeaker(m.world.get_cell(pad)), "a squeaker pad on the floor")
	kinds.clear()
	blue.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
	run(m, 0.5)
	check(not kinds.has("squeak"), "its own team walks over it quietly")
	blue.position = Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	var squeaks := 0
	for k in 3:
		red.position = Vector3(pad) + Vector3(0.5, 0, 0.5)
		red.vel = Vector3.ZERO
		red.stun = 0.0
		kinds.clear()
		var marks := m.markers.size()
		run(m, 0.5)
		if kinds.has("squeak"):
			squeaks += 1
		if k == 0:
			check(m.markers.size() == marks + 1 and int(m.markers[-1]["team"]) == 0, "an enemy sets it off: a beacon for its team")
			check(kinds.count("squeak") == 1, "once, not every frame")
		red.position = Vector3(pad) + Vector3(3.5, 0, 0.5)
		run(m, Config.SQUEAKER_REST + 0.2)
	check(squeaks == 3 and m.world.get_cell(pad) == Blocks.AIR, "three squeaks, then it's spent (%d)" % squeaks)
	end(m)


func test_bots_scrap_and_decoys() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	for dx in range(-8, 9):
		for dz in range(-8, 9):
			for dy in [-3, -2]:
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)   # no surprise scrap under the floor
	var bot := m.spawn_rat(0, "digger", true)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	bot.gear = "jetpack"         # nothing to shop for: the scrap is easy to count
	var brain: BotBrain = null
	for b in m.bots:
		if b.rat == bot:
			brain = b
	for dy in 2:
		m.world.set_block(ARENA + Vector3i(4, dy, 0), Blocks.SCRAP)
	var before := bot.scrap
	var t := 0.0
	while t < 25.0 and (m.world.get_cell(ARENA + Vector3i(4, 0, 0)) == Blocks.SCRAP or m.world.get_cell(ARENA + Vector3i(4, 1, 0)) == Blocks.SCRAP):
		m.step(DT)
		t += DT
	m.step(DT)                   # (the bot counts its last block on its next think)
	var gained := bot.scrap - before
	check(gained > 0 and m.world.get_cell(ARENA + Vector3i(4, 0, 0)) != Blocks.SCRAP, "a bot mines scrap it passes near (+%d in %.0f s)" % [gained, t])
	# at base it banks half of what it mined
	var bank0 := int(m.team_bank[0]["scrap"])
	var mined := brain.mined
	bot.position = MapGenerator.spawn_point(0)
	bot.vel = Vector3.ZERO
	var held := bot.scrap
	run(m, 0.5)
	var banked := int(m.team_bank[0]["scrap"]) - bank0
	check(mined >= 2 and banked == mined / 2 and bot.scrap == held - banked, "and at base banks half of it for the team (%d of %d)" % [banked, mined])
	# the other team's Cheese Decoy fools it; its own team's doesn't
	var own := ARENA + Vector3i(-2, 0, 0)
	var fake := ARENA + Vector3i(2, 0, -2)
	m.world.set_block(own, Blocks.DECOY_BLUE)
	m.world.set_block(fake, Blocks.DECOY_RED)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	bot.vel = Vector3.ZERO
	bot.scrap = Config.BUBBLE_COST * 30   # rich enough not to go looking for scrap
	var picked: Variant = brain._pick_cheese()
	check(picked != null and Vector3i((picked as Vector3).floor()) == fake, "a bot takes the other team's decoy for cheese")
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	t = 0.0
	while t < 15.0 and not kinds.has("decoy"):
		m.step(DT)
		t += DT
	check(kinds.has("decoy") and bot.stun > 0.0 and m.world.get_cell(own) == Blocks.DECOY_BLUE, "and digs it, and gets a face full of stink (%.1f s)" % t)
	end(m)


func test_sound_levels() -> void:
	## Someone else's digging is much quieter than your own; dash and pound are soft.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var me := arena_rat(m, 0, "digger")
	run(m, 0.2)
	var view := MatchView.new()
	view.m = m
	view.listener = me
	var near := Vector3(ARENA) + Vector3(2.5, 0.5, 0.5)
	var far := Vector3(ARENA) + Vector3(9.5, 0.5, 0.5)
	var own := view._volume(near)
	var other := view._volume(far, MatchView.OTHERS_DIG_FALLOFF) + MatchView.OTHERS_DIG_GAIN
	var before := view._volume(far)      # how loud it used to be
	check(other < before - 12.0, "another rat digging 9 blocks off is much quieter than before (%.0f dB vs %.0f dB)" % [other, before])
	check(own > other + 15.0, "and well below your own digging (%.0f dB)" % own)
	view.free()
	end(m)


func test_pools_springs_raids_sparks() -> void:
	# generated water and lava always sit in a bank: nothing faces open air
	for seed_n: int in [4242, 7]:
		var g := VoxelWorld.new()
		g.visual = false
		MapGenerator.generate(g, seed_n, MapGenerator.min_cheese(8))
		var open := 0
		for liquid: int in [Blocks.WATER, Blocks.LAVA]:
			var i := g.data.find(liquid)
			while i >= 0:
				var c := Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ)
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, -1, 0)]:
					if g.get_cell(c + d) == Blocks.AIR:
						open += 1
				i = g.data.find(liquid, i + 1)
		check(open == 0, "seed %d: generated water and lava never face open air (%d)" % [seed_n, open])
		g.free()
	# a wall spring shoves anyone beside one of its four sides - never across a corner
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var wall := ARENA + Vector3i(0, 0, 0)
	m.world.set_block(wall, Blocks.WALL_SPRING)
	var beside := arena_rat(m, 0, "scout", Vector3(1.0, 0, 0))       # standing in the cell east of it
	var north := arena_rat(m, 1, "scout", Vector3(0.3, 0, -1.0))     # north of it, a little off-centre
	var corner := arena_rat(m, 1, "digger", Vector3(-1.0, 0, -1.0))  # diagonal
	var far := arena_rat(m, 0, "builder", Vector3(2.6, 0, 3.0))      # two blocks off
	m.step(DT)
	check(beside.vel.x > Config.WALL_SPRING_SPEED * 0.8 and absf(beside.vel.z) < 1.0, "standing beside a wall spring's side shoves you straight away (%s)" % str(beside.vel))
	check(north.vel.z < -Config.WALL_SPRING_SPEED * 0.8 and absf(north.vel.x) < 1.0, "each of the four sides pushes straight out of itself, either team (%s)" % str(north.vel))
	check(Vector3(corner.vel.x, 0, corner.vel.z).length() < 1.0, "a corner does nothing (%s)" % str(corner.vel))
	check(far.vel.length() < 1.0, "two blocks away is out of its reach")
	run(m, 1.5)
	check(beside.position.distance_to(Vector3(wall) + Vector3(0.5, 0, 0.5)) > 2.0, "and the shove carries you clear")
	end(m)
	# bots give up raiding a base its team has been guarding for a while
	m = new_match()
	m.scores = [0, 3]                       # blue is well behind: blue bots want to raid
	var raider := m.spawn_rat(0, "scout", true)
	if raider.id % 2 != 0:
		raider = m.spawn_rat(0, "scout", true)
	var brain: BotBrain = null
	for b in m.bots:
		if b.rat == raider:
			brain = b
	var guard := m.spawn_rat(1, "digger", false)
	guard.position = MapGenerator.spawn_point(1)
	run(m, 1.0)
	check(m.guard_t[1] > 0.9 and m.guard_t[1] < 1.2, "the match times how long red has stood guard at home (%.1f s)" % m.guard_t[1])
	brain._retarget()
	check(brain.mode == "raid", "a blue bot well behind goes raiding")
	m.guard_t[1] = Config.BOT_RAID_GUARDED + 1.0
	brain._retarget()
	check(brain.mode != "raid", "but not once red has guarded its base for %.0f s" % Config.BOT_RAID_GUARDED)
	guard.position = MapGenerator.spawn_point(0)
	m.step(DT)
	check(m.guard_t[1] == 0.0, "the clock resets when the guard leaves")
	end(m)
	# dig sparks scatter around the crosshair on the face being dug
	var view := MatchView.new()
	var aimer := PlayerController.new()
	view.ctl = aimer
	var cell := Vector3i(10, 20, 10)
	aimer.aim = {"cell": cell, "normal": Vector3i(0, 1, 0), "point": Vector3(10.5, 21.0, 10.5)}
	var spots: Array[Vector3] = []
	for k in 6:
		spots.append(view._spark_spot(Vector3(cell) + Vector3(0.5, 0.5, 0.5)))
	var on_face := true
	for p in spots:
		on_face = on_face and absf(p.y - 21.06) < 0.01 and Vector2(p.x - 10.5, p.z - 10.5).length() < 0.45
	check(on_face and spots[0] != spots[1], "dig sparks scatter around the crosshair on the face (%s)" % str(spots[0]))
	aimer.free()
	view.free()
	# the new bits of art and sound are there; the old POW is gone
	check(FxSheets.SHEETS.has("dizzy") and not FxSheets.SHEETS.has("pow") and FileAccess.file_exists("res://assets/sfx/alarm.wav"), "bonks show dizzy stars; the raid alarm is the new chime")


func test_crumb_trail() -> void:
	## Everyone carrying cheese leaves crumbs on the ground to follow.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var crumbs: Array[Vector3] = []
	m.fx.connect(func(kind: String, p: Vector3, _d: Variant) -> void:
		if kind == "crumb":
			crumbs.append(p))
	var r := arena_rat(m, 0, "digger", Vector3(-7, 0, 0))
	run(m, 0.3)
	r.wish = Vector3(1, 0, 0)
	run(m, 2.0)
	check(crumbs.is_empty(), "no cheese, no crumbs")
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, 0.5)
	r.carried = 1
	run(m, 3.0)
	var travelled := r.position.x - (ARENA.x - 6.5)
	check(crumbs.size() >= int(travelled / Config.CRUMB_EVERY) - 1 and crumbs.size() >= 3, "a carrier drops a trail (%d crumbs over %.1f blocks)" % [crumbs.size(), travelled])
	var spaced := true
	for i in range(1, crumbs.size()):
		if crumbs[i].distance_to(crumbs[i - 1]) < Config.CRUMB_EVERY - 0.01:
			spaced = false
	check(spaced, "one crumb every %.1f blocks" % Config.CRUMB_EVERY)
	check(not crumbs.is_empty() and absf(crumbs[0].y - float(ARENA.y)) < 0.05, "on the ground")
	# none in mid-air: a jump holds the count until we land
	crumbs.clear()
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, 2.5)
	r.vel = Vector3.ZERO
	run(m, 0.2)
	crumbs.clear()
	var airborne := 0
	for i in 60:
		r.jump_pressed = r.on_floor
		var n := crumbs.size()
		m.step(DT)
		if crumbs.size() > n and not m.world.solid_point(crumbs[-1] - Vector3(0, 0.12, 0)):
			airborne += 1
	check(airborne == 0, "never in mid-air")
	# the view lays them out and they fade away
	var trail := CrumbTrail.new()
	add_child(trail)
	trail.add(Vector3(ARENA))
	trail.add(Vector3(ARENA) + Vector3(1.4, 0, 0))
	check(trail.count() == 2, "the view draws each crumb")
	trail._process(Config.CRUMB_TIME - 1.0)
	check(trail.count() == 2, "they lie there for %.0f s..." % Config.CRUMB_TIME)
	trail._process(1.5)
	check(trail.count() == 0, "...then they're gone")
	trail.queue_free()
	end(m)


func windup_wall(m: Match, x: int, height: int) -> void:
	for dz in range(-8, 9):
		for dy in height:
			m.world.set_block(ARENA + Vector3i(x, dy, dz), Blocks.STONE)


func test_windup_decoy() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var blue := arena_rat(m, 0, "digger")
	var red := arena_rat(m, 1, "scout", Vector3(0, 0, 6))
	blue.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	blue.scrap = 20
	check(m.try_buy(blue, "windup") == "" and int(blue.gadgets.get("windup", 0)) == 1 and blue.scrap == 6, "a Wind-up Decoy costs 14 scrap")
	m.set_equipped(blue, "windup")
	check(m.try_place_gadget(blue, ARENA, "windup") != "", "it isn't placed like a block")
	blue.position = Vector3(ARENA) + Vector3(-6.5, 0, 0.5)
	blue.yaw = PI * 0.5
	run(m, 0.2)
	windup_wall(m, -3, 1)    # a step to hop up
	windup_wall(m, 3, 3)     # a wall to turn at
	kinds.clear()
	check(m.try_use_equipped(blue, {}, Vector3(1, 0, 0), false) == "" and m.windup.walkers.size() == 1, "Q sets it down")
	check(kinds.has("windup") and int(blue.gadgets.get("windup", 0)) == 0, "single use")
	var w: WindupSystem.Walker = m.windup.walkers[0]
	var b := w.body
	check(w.team == 0 and b.carried == 1 and b.display_name == blue.display_name and b.class_id == blue.class_id,
		"it wears its owner's colours, class and name, and holds a cheese")
	check(not m.rats.has(b), "it's no rat: it never scores, raids or takes a seat")
	var start := b.position
	run(m, 1.0)
	check(b.position.x - start.x > 1.5 and absf(b.position.z - start.z) < 0.2, "it marches the way it was set down (%.1f blocks)" % (b.position.x - start.x))
	var top := b.position.y
	var t := 0.0
	while t < 4.0 and b.position.x < ARENA.x - 1.0:
		m.step(DT)
		t += DT
		top = maxf(top, b.position.y)
	check(top >= float(ARENA.y) + 1.0 and b.position.x > ARENA.x - 1.0, "it hops up a step (%.1f)" % (top - ARENA.y))
	t = 0.0
	while t < 5.0 and absf(w.dir.z) < 0.5:
		m.step(DT)
		t += DT
	var turned_at := b.position
	run(m, 0.6)
	check(absf(w.dir.z) > 0.5 and absf(b.position.z - turned_at.z) > 0.6 and b.position.x < ARENA.x + 3.0,
		"it turns at a wall and keeps going (%.1f s)" % t)
	check(kinds.has("crumb"), "it drops crumbs like a real carrier")
	# your own team's bonks pass through it; the other team's set it off
	blue.position = b.position + Vector3(0.8, 0, 0)
	blue.bonk_cd = 0.0
	check(not m.windup.try_bonk(blue, w) and m.windup.walkers.size() == 1, "its own team can't set it off")
	red.position = b.position + Vector3(-0.8, 0, 0)
	red.bonk_cd = 0.0
	red.stun = 0.0
	blue.vel = Vector3.ZERO
	kinds.clear()
	var at := b.position
	check(m.windup.try_bonk(red, w) and m.windup.walkers.is_empty(), "an enemy bonk sets it off")
	check(kinds.has("boom") and red.vel.length() > 5.0, "like TNT: the bonker is blown away")
	var holes := 0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if m.world.get_cell(Vector3i(floori(at.x) + dx, ARENA.y - 1, floori(at.z) + dz)) == Blocks.AIR:
				holes += 1
	check(holes >= 3, "and the floor around it (%d holes)" % holes)
	# left alone it goes off by itself, with a warning first
	m.free_mode = true
	blue.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	blue.throw_cd = 0.0
	run(m, 0.2)
	kinds.clear()
	m.try_use_equipped(blue, {}, Vector3(0, 0, 1), false)
	var walker: WindupSystem.Walker = m.windup.walkers[0]
	run(m, Config.WINDUP_FUSE - 2.0)
	check(m.windup.walkers.has(walker) and not kinds.has("boom"), "it marches for %.0f s..." % Config.WINDUP_FUSE)
	run(m, 2.5)
	check(not m.windup.walkers.has(walker) and kinds.has("windup_warn") and kinds.has("boom"), "...warns, then goes off by itself")
	# other blasts set it off: chains
	for x in [-5.5, -3.5]:
		var c := m.windup.spawn(0, blue.id, "digger", "x", Vector3(ARENA) + Vector3(x, 0, 6.5), Vector3(0, 0, -1))
		c.fuse = 99.0
	m.blast(Vector3(ARENA) + Vector3(-7.5, 0.5, 6.5), Config.TNT_RADIUS, Config.TNT_POWER)
	run(m, 0.6)
	check(m.windup.walkers.is_empty(), "a blast sets off the wind-ups next to it, one after the other")
	# lava finishes it
	m.world.set_block(ARENA + Vector3i(5, 0, -7), Blocks.LAVA)
	var hot := m.windup.spawn(1, red.id, "scout", "y", Vector3(ARENA) + Vector3(5.5, 0, -5.5), Vector3(0, 0, -1))
	hot.fuse = 99.0
	run(m, 1.5)
	check(m.windup.walkers.is_empty(), "lava sets it off")
	end(m)


func test_bots_chase_windups() -> void:
	## Bots can't tell a Wind-up Decoy from a carrier: they chase it and bonk it.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var bot := m.spawn_rat(1, "digger", true)
	bot.position = Vector3(ARENA) + Vector3(5.5, 0, 0.5)
	bot.gear = "jetpack"
	bot.scrap = 40
	var blue := arena_rat(m, 0, "digger", Vector3(-7, 0, -7))
	var brain: BotBrain = null
	for b in m.bots:
		if b.rat == bot:
			brain = b
	var w := m.windup.spawn(0, blue.id, "digger", blue.display_name, Vector3(ARENA) + Vector3(-1.5, 0, 0.5), Vector3(0, 0, 1))
	w.fuse = 99.0
	check(brain._pick_carrier() != null, "a bot takes it for a carrier")
	var own := m.windup.spawn(1, bot.id, "digger", "z", Vector3(ARENA) + Vector3(2.5, 0, -5.5), Vector3(1, 0, 0))
	own.fuse = 99.0
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var t := 0.0
	while t < 8.0 and m.windup.walkers.has(w):
		m.step(DT)
		t += DT
	check(not m.windup.walkers.has(w) and kinds.has("boom"), "and runs after it and bonks it: boom (%.1f s)" % t)
	check(m.windup.walkers.has(own) or own.body.position.y < float(ARENA.y) - 1.0, "but leaves its own team's alone")
	# a real carrier gets chased too
	m.windup.remove(own)
	var red_bot := bot
	red_bot.position = Vector3(ARENA) + Vector3(5.5, 0, 0.5)
	blue.position = Vector3(ARENA) + Vector3(-0.5, 0, 0.5)
	blue.carried = 1
	red_bot.bonk_cd = 0.0
	run(m, 0.1)
	brain._retarget()
	check(brain.mode == "chase", "a bot chases an enemy hauling cheese nearby")
	end(m)


func test_windup_replica() -> void:
	## Online players get each wind-up in the snapshot: same look, same name.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var blue := arena_rat(m, 0, "builder")
	blue.display_name = "Pip"
	var w := m.windup.spawn(0, blue.id, blue.class_id, blue.display_name, Vector3(ARENA) + Vector3(0.5, 0, 0.5), Vector3(1, 0, 0))
	run(m, 0.5)
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	var spawned: Array[Rat] = []
	rep.windup_spawned.connect(func(b: Rat) -> void: spawned.append(b))
	rep.windup.apply(m.windup.snapshot())
	check(rep.windup.walkers.size() == 1 and spawned.size() == 1, "it arrives on a player's game (and gets a sprite)")
	var c: WindupSystem.Walker = rep.windup.walkers[0]
	check(c.uid == w.uid and c.team == 0 and c.body.display_name == "Pip" and c.body.class_id == "builder" and c.body.carried == 1,
		"with its owner's name, class and colours, and a cheese")
	check(rep.rats.is_empty(), "and not as a rat")
	rep.windup.glide(1.0)
	check(c.body.position.distance_to(w.body.position) < 0.3, "it glides to where the server has it")
	run(m, 0.5)
	rep.windup.apply(m.windup.snapshot())
	for i in 30:
		rep.windup.glide(DT)
	check(c.body.position.distance_to(w.body.position) < 0.35, "and follows it as it marches")
	m.windup.explode(w)
	rep.windup.apply(m.windup.snapshot())
	check(rep.windup.walkers.is_empty(), "gone when it goes off")
	# an online player's Q and bonk go through the server's checks
	var red := arena_rat(m, 1, "scout", Vector3(-4, 0, -4))
	red.position = Vector3(ARENA) + Vector3(-3.5, 0, -3.5)
	blue.position = Vector3(ARENA) + Vector3(3.5, 0, 3.5)
	m.free_mode = true
	m.set_equipped(blue, "windup")
	run(m, 0.3)
	var ns := NetServer.new()
	ns.m = m
	ns.seats[7] = blue
	ns.seats[8] = red
	blue.net_peer = 7
	red.net_peer = 8
	ns.on_act(7, "try_use_equipped", [{}, Vector3(-1, 0, -1), false, Vector3.ZERO])
	check(m.windup.walkers.size() == 1 and m.windup.walkers[0].team == 0, "a player's Q sets one marching on the server")
	var uid := m.windup.walkers[0].uid
	ns.on_act(8, "bonk_windup", [uid + 999])
	ns.on_act(8, "bonk_windup", ["junk"])
	check(m.windup.walkers.size() == 1, "a bonk at nothing (or junk) does nothing")
	ns.on_act(8, "bonk_windup", [uid])
	check(m.windup.walkers.size() == 1, "too far away to bonk")
	red.position = m.windup.walkers[0].body.position + Vector3(1.0, 0, 0)
	red.bonk_cd = 0.0
	ns.on_act(8, "bonk_windup", [uid])
	check(m.windup.walkers.is_empty(), "a remote enemy's bonk sets it off")
	ns.free()
	blue.net_peer = 0
	red.net_peer = 0
	remove_child(rep)
	rep.free()
	end(m)


func test_rat_views() -> void:
	## You can tell which way a rat faces: front, side (mirrored) or back.
	var away := Vector3(0, 0, -1)          # the rat faces -z...
	check(RatSprite.pick_view(away, Vector3(0, 0, -1), "side") == "front", "facing the camera: front view")
	check(RatSprite.pick_view(away, Vector3(0, 0, 1), "side") == "back", "facing away: back view")
	check(RatSprite.pick_view(away, Vector3(1, 0, 0), "front") == "side", "side on: side view")
	var edge := Vector3(sin(deg_to_rad(54.0)), 0, -cos(deg_to_rad(54.0)))
	check(RatSprite.pick_view(away, edge, "front") == "front" and RatSprite.pick_view(away, edge, "side") == "side",
		"near the boundary it keeps the view it has (no flicker)")
	for cls: String in ["digger", "scout", "builder", "saboteur"]:
		for v: String in ["front", "back"]:
			var ok := ResourceLoader.exists(RatSprite.sheet_path(cls, v))
			for anim: String in ["idle", "run", "jump"]:
				for f in int(RatSprite.FRAMES[anim]):
					ok = ok and RatSprite._frame(cls, 1, anim, f, v) != null
			check(ok, "%s has a %s view for idle, run and jump" % [cls, v])
	check(RatSprite._frame("digger", 0, "dig", 0, "front") == null and RatSprite._frame("digger", 0, "dig", 0) != null,
		"an empty cell falls back to the side view (digging shows the side)")
	check(RatSprite.sheet_path("maestro", "back") == RatSprite.sheet_path("builder", "back"), "the Maestro wears the Builder's art")
	# in a scene: the sprite follows the camera
	var m := new_match()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var r := arena_rat(m, 0, "digger")
	var sprite := RatSprite.new()
	sprite.rat = r
	r.add_child(sprite)
	cam.global_position = r.position + Vector3(0, 1.0, -5.0)
	cam.look_at(r.position + Vector3(0, 0.5, 0))
	r.yaw = 0.0                            # facing -z, toward the camera
	sprite._process(0.02)
	check(sprite.view == "front" and sprite.texture != null and not sprite.flip_h, "a rat looking at you shows its face")
	r.yaw = PI
	sprite._process(0.02)
	check(sprite.view == "back", "turned away it shows its back")
	r.yaw = PI / 2.0                       # facing -x
	sprite._process(0.02)
	var left := Vector3(-1, 0, 0).dot(cam.global_transform.basis.x) < 0.0
	check(sprite.view == "side" and sprite.flip_h == left, "side on it shows its side, mirrored to the way it faces")
	sprite._process(0.3)                   # (let any card flip finish)
	r.yaw = -PI / 2.0
	sprite._process(0.06)
	check(sprite.scale.x < 0.8, "turning round, the cut-out flips over like a card (edge-on part way)")
	sprite._process(0.3)
	check(sprite.view == "side" and sprite.flip_h != left and is_equal_approx(sprite.scale.x, 1.0), "and the other way round")
	r.yaw = 0.0
	r.play_action("dig", 0.3)
	sprite._process(0.02)
	check(sprite.view == "front" and sprite.shown_path == RatSprite.sheet_path("digger"),
		"digging toward you: the side art (no front dig drawn)")
	cam.queue_free()
	end(m)


func stand_on(m: Match, r: Rat, cell: Vector3i, seconds: float) -> void:
	r.position = Vector3(cell) + Vector3(0.5, 0.0, 0.5)
	r.vel = Vector3.ZERO
	run(m, seconds)


func test_teleporters() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	var said: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		kinds.append(kind))
	m.notice.connect(func(_id: int, text: String) -> void:   # (a refusal is a hand note for that rat only)
		said.append(text))
	var eng := arena_rat(m, 0, "builder")
	var mate := arena_rat(m, 0, "scout", Vector3(0, 0, 3))
	var foe := arena_rat(m, 1, "digger", Vector3(0, 0, -3))
	eng.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	eng.scrap = 40
	check(m.try_buy(eng, "teleporter") == "" and int(eng.gadgets.get("teleporter", 0)) == 2 and eng.scrap == 24, "a Teleporter Set is two pads for 16 scrap")
	check(m.try_buy(eng, "teleporter") != "" and eng.scrap == 24, "one set per rat")
	m.set_equipped(eng, "teleporter")
	check(m.tele_next(eng) == "entrance", "the first pad is the entrance")
	eng.position = Vector3(ARENA) + Vector3(-4.5, 0, 0.5)
	run(m, 0.2)
	var a := ARENA + Vector3i(-3, 0, 0)
	var b := ARENA + Vector3i(5, 0, 5)
	check(m.try_use_equipped(eng, {"cell": a + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false) == "",
		"Q puts down the entrance")
	check(Blocks.is_tele_in(m.world.get_cell(a)) and m.tele_next(eng) == "exit" and kinds.has("tele_place"), "...and the next one is the exit")
	check(m.try_place_gadget(eng, ARENA + Vector3i(-4, 3, 2), "teleporter") != "", "a pad needs a floor")
	eng.position = Vector3(b) + Vector3(-1.5, 0, 0.5)
	run(m, 0.2)
	check(m.try_use_equipped(eng, {"cell": b + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false) == ""
		and m.world.get_cell(b) == Blocks.TELE_OUT_BLUE and int(eng.gadgets["teleporter"]) == 0, "then the exit")
	m._give_gadget(eng, "teleporter", 1)
	check(m.try_place_gadget(eng, b + Vector3i(-2, 0, -2), "teleporter") != "" and m.world.get_cell(b + Vector3i(-2, 0, -2)) == Blocks.AIR,
		"no third pad: one set per rat")
	eng.gadgets["teleporter"] = 0
	check(not m.world.solid_point(Vector3(a) + Vector3(0.5, 0.5, 0.5)), "you walk onto a pad, not into it")
	# a teammate standing on the entrance is sent to the exit
	kinds.clear()
	stand_on(m, mate, a, 0.2)
	check(mate.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.2, "not at once: you stand on it a moment")
	run(m, Config.TELE_WAIT)
	check(mate.printing > Config.TELE_PRINT and mate.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.2 and kinds.has("tele_go"),
		"then it takes you in: held on the glass while you fold up (%.2f s left)" % mate.printing)
	mate.wish = Vector3(1, 0, 0)
	run(m, Config.TELE_FOLD)
	check(mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3 and kinds.has("tele_arrive") and mate.printing > 0.0,
		"a teammate on the entrance comes out at the exit, still being printed")
	run(m, Config.TELE_PRINT)
	check(mate.printing == 0.0 and mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3, "then free to go")
	run(m, 1.0)
	check(mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3, "one way: the exit sends nobody back")
	# it recharges
	var ready_pad := func() -> bool:
		for p: Array in m.tele_pads():
			if p[0] == a:
				return bool(p[3])
		return false
	check(not ready_pad.call(), "the entrance recharges after a trip")
	stand_on(m, mate, a, Config.TELE_WAIT + 0.5)
	check(mate.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.3, "and sends nobody while it does")
	run(m, Config.TELE_CHARGE + Config.TELE_FOLD + Config.TELE_PRINT)
	check(not ready_pad.call() and mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3, "once charged it sends whoever waits on it")
	# the owner uses it too; the other team can't
	stand_on(m, foe, a, Config.TELE_CHARGE + 1.0)
	check(foe.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.3, "the other team can't use it")
	foe.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	# no cheese through teleporters
	said.clear()
	mate.carried = 1
	stand_on(m, mate, a, 1.5)
	check(mate.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.3 and mate.carried == 1, "cheese can't go through")
	check(said.size() == 1 and said[0].contains("cheese"), "you're told why, once (%s)" % str(said))
	mate.carried = 0
	mate.position = Vector3(ARENA) + Vector3(6.5, 0, -6.5)
	run(m, 0.1)
	stand_on(m, mate, a, Config.TELE_WAIT + 0.2 + Config.TELE_FOLD + Config.TELE_PRINT)
	check(mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3, "without it, off you go")
	# a blocked exit
	m.world.set_block(b + Vector3i(0, 1, 0), Blocks.STONE)
	m.world.set_block(b + Vector3i(0, 0, 0), Blocks.AIR)
	check(not m.tele_out.has(eng.id) and m.tele_next(eng) == "exit", "a pad dug or built over is gone from the set")
	# the owner digs a pad back into the pack; anyone else just breaks it
	eng.position = Vector3(a) + Vector3(-1.5, 0, 0.5)
	eng.dig_cd = 0.0
	run(m, 0.1)
	m.try_dig(eng, a)
	check(m.world.get_cell(a) == Blocks.AIR and int(eng.gadgets["teleporter"]) == 1 and not m.tele_in.has(eng.id), "your own pad digs straight back into your pack")
	m.world.set_block(b + Vector3i(0, 1, 0), Blocks.AIR)
	eng.position = Vector3(a) + Vector3(-1.5, 0, 0.5)
	run(m, 0.1)
	m.try_place_gadget(eng, a, "teleporter")
	m._give_gadget(eng, "teleporter", 1)
	eng.position = Vector3(b) + Vector3(-1.5, 0, 0.5)
	run(m, 0.1)
	m.try_place_gadget(eng, b, "teleporter")
	check(m.tele_in.get(eng.id) == a and m.tele_out.get(eng.id) == b, "and goes down again")
	foe.position = Vector3(b) + Vector3(0, 0, -1.5) + Vector3(0.5, 0, 0.5)
	var hits := 0
	while m.world.get_cell(b) == Blocks.TELE_OUT_BLUE and hits < 40:
		foe.dig_cd = 0.0
		m.try_dig(foe, b)
		hits += 1
	check(m.world.get_cell(b) == Blocks.AIR and hits == Config.GIZMO_HITS_ENEMY and int(foe.gadgets.get("teleporter", 0)) == 0,
		"the other team needs %d hits to break one, and gets nothing (%d)" % [Config.GIZMO_HITS_ENEMY, hits])
	said.clear()
	stand_on(m, mate, a, Config.TELE_CHARGE + 1.0)
	check(mate.position.distance_to(Vector3(a) + Vector3(0.5, 0, 0.5)) < 0.3 and said.has("No exit yet"), "no exit, no trip")
	# a lost pad: buying tops the set up, at half price
	eng.gadgets["teleporter"] = 0
	eng.position = MapGenerator.spawn_point(0)
	eng.scrap = 20
	run(m, 0.2)
	check(m.try_buy(eng, "teleporter") == "" and int(eng.gadgets["teleporter"]) == 1 and eng.scrap == 12, "a broken pad is replaced for half the set's price")
	# online: the server moves a remote player (and so corrects their game), and sends the pads
	eng.position = Vector3(b) + Vector3(-1.5, 0, 0.5)
	run(m, 0.1)
	m.try_place_gadget(eng, b, "teleporter")
	mate.position = Vector3(ARENA) + Vector3(6.5, 0, -6.5)     # (step off: it told us "no exit" last time)
	run(m, Config.TELE_CHARGE)
	mate.net_peer = 9
	mate.position = Vector3(a) + Vector3(0.5, 0, 0.5)
	mate.vel = Vector3.ZERO
	var moved := false
	for i in int((Config.TELE_WAIT + 0.3 + Config.TELE_FOLD) / DT):
		m.step(DT)
		if mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3:
			moved = mate.net_dirty or Match.net_state(mate) != mate.net_pre
			break
		if mate.printing <= 0.0:
			mate.position = Vector3(a) + Vector3(0.5, 0, 0.5)   # (their game keeps them standing there)
	check(moved and mate.position.distance_to(Vector3(b) + Vector3(0.5, 0, 0.5)) < 0.3, "a remote player is sent too, and told so")
	run(m, Config.TELE_PRINT + 0.1)
	check(mate.printing == 0.0, "and let go on the server once it's printed out")
	mate.net_peer = 0
	var ns := NetServer.new()
	ns.m = m
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var pads: Array = snap.get("tp", [])
	check(pads.size() == 2, "the pads go out in a snapshot when they change")
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	rep.tele_net = pads
	check(rep.tele_pads().size() == 2 and rep.tele_next(eng) == "", "a player's game knows them (and that the set is out)")
	remove_child(rep)
	rep.free()
	end(m)


func test_impulse_grenade() -> void:
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: kinds.append(kind))
	var me := arena_rat(m, 0, "scout")
	me.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	me.scrap = 20
	check(m.try_buy(me, "impulse") == "" and int(me.gadgets.get("impulse", 0)) == 2 and me.scrap == 12, "two Impulse Grenades for 8 scrap")
	m.set_equipped(me, "impulse")
	check(m.try_place_gadget(me, ARENA, "impulse") != "", "it's thrown, not placed")
	# a wall to throw at, with things around it
	for dz in range(-3, 4):
		for dy in 4:
			m.world.set_block(ARENA + Vector3i(4, dy, dz), Blocks.STONE)
	me.position = Vector3(ARENA) + Vector3(-1.5, 0, 0.5)
	me.yaw = -PI / 2.0
	var near := arena_rat(m, 1, "digger", Vector3(2.0, 0, 1.5))
	var far := arena_rat(m, 1, "builder", Vector3(-7, 0, -7))
	near.carried = 1
	var cheese := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(2.5, 0.1, -1.5), Vector3.ZERO)
	var stick := m.dynamite.spawn(Vector3(ARENA) + Vector3(2.5, 0.2, -0.5), Vector3.ZERO, me.id, 9.0)
	var w := m.windup.spawn(0, me.id, "scout", "x", Vector3(ARENA) + Vector3(2.5, 0, 2.5), Vector3(0, 0, 1))
	w.fuse = 99.0
	run(m, 0.3)
	var before := m.world.data.duplicate()
	var dmg := m.world.damage.size()
	m.world.set_block(ARENA + Vector3i(3, 0, -3), Blocks.TNT)
	m.tnt[ARENA + Vector3i(3, 0, -3)] = {"owner": -1, "fuse": -1.0}
	before = m.world.data.duplicate()
	kinds.clear()
	check(m.try_use_equipped(me, {}, Vector3(1, 0, 0), false) == "" and int(me.gadgets["impulse"]) == 1, "Q throws one")
	var g: DynamiteSystem.Stick = null
	for s2 in m.dynamite.sticks:
		if s2.impulse:
			g = s2
	var t := 0.0
	while t < 1.0 and g != null and not g.stuck:
		m.step(DT)
		t += DT
	check(g != null and g.stuck and g.pos.x > ARENA.x + 3.4 and g.pos.x < ARENA.x + 4.01 and kinds.has("impulse_stick"),
		"it sticks to the wall it hits (%.2f s)" % t)
	var at := g.pos
	run(m, 0.2)
	check(m.dynamite.sticks.has(g) and g.pos == at, "and stays put...")
	var cheese_at := cheese.pos
	var stick_at := stick.pos
	run(m, Config.IMPULSE_FUSE)
	check(not m.dynamite.sticks.has(g) and kinds.has("impulse") and not kinds.has("boom"), "...then promptly bursts")
	var away := Vector3(near.position.x - at.x, 0, near.position.z - at.z).normalized()
	var flat := Vector3(near.vel.x, 0, near.vel.z)
	check(flat.length() > 2.5 and flat.normalized().dot(away) > 0.8 and near.knock > 0.0,
		"a rat near it is thrown away from it (%.1f, %s)" % [flat.length(), str(near.vel)])
	check(near.carried == 1, "and keeps its cheese")
	check(far.vel.length() < 0.5, "nobody far away feels it")
	run(m, 0.15)
	check(cheese.pos.distance_to(at) > cheese_at.distance_to(at) + 0.3, "loose cheese is pushed away")
	check(stick.pos.distance_to(at) > stick_at.distance_to(at) + 0.3, "and dynamite")
	check(w.body.position.distance_to(at) > Vector3(ARENA + Vector3i(2, 0, 2)).distance_to(at), "and wind-ups")
	check(m.world.data == before and m.world.damage.size() == dmg and not kinds.has("break") and float(m.tnt[ARENA + Vector3i(3, 0, -3)]["fuse"]) < 0.0,
		"it damages nothing: no blocks, no cracks, no TNT lit")
	# dropped at your feet it launches you
	m.dynamite.sticks.clear()
	near.position = Vector3(ARENA) + Vector3(-6.5, 0, 6.5)
	me.position = Vector3(ARENA) + Vector3(-1.5, 0, 0.5)
	me.vel = Vector3.ZERO
	me.knock = 0.0
	me.throw_cd = 0.0
	run(m, 0.3)
	var y0 := me.position.y
	check(m.try_use_equipped(me, {}, Vector3(1, 0, 0), true) == "", "Ctrl+Q drops it at your feet")
	var top := y0
	for i in int(2.0 / DT):
		m.step(DT)
		top = maxf(top, me.position.y)
	check(top > y0 + 3.0 and top < y0 + 8.0, "...and it launches you (%.1f blocks up)" % (top - y0))
	print("    self-launch height %.1f" % (top - y0))
	# thrown at a rat it sticks to them
	m.free_mode = true
	me.position = Vector3(ARENA) + Vector3(-4.5, 0, -4.5)
	near.position = Vector3(ARENA) + Vector3(-1.5, 0, -4.5)
	near.vel = Vector3.ZERO
	me.throw_cd = 0.0
	run(m, 0.5)
	m.try_use_equipped(me, {}, Vector3(1, 0.05, 0), false)
	var stuck_to: Rat = null
	for i in 40:
		m.step(DT)
		for s3 in m.dynamite.sticks:
			if s3.stuck:
				stuck_to = s3.stuck_to
	check(stuck_to == near, "thrown at a rat, it sticks to the rat")
	# online players see it in flight and stuck
	me.throw_cd = 0.0
	m.try_use_equipped(me, {}, Vector3(0, 0, 1), false)
	var ns := NetServer.new()
	ns.m = m
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var ok := false
	for e: Array in snap.get("st", []):
		ok = ok or (e.size() > 6 and bool(e[5]))
	check(ok, "the snapshot says which sticks are impulse grenades")
	end(m)


func test_impulse_springs_belts() -> void:
	## Springs, wall springs and conveyors move an Impulse Grenade on instead
	## of letting it stick, the way they move Mobile TNT.
	var m := new_match()
	flat_arena(m, ARENA, 10)
	# a spring: dropped on it, the grenade is thrown up rather than sticking
	m.world.set_block(ARENA + Vector3i(-6, -1, -6), Blocks.SPRING)
	var g := m.dynamite.spawn(Vector3(ARENA) + Vector3(-5.5, 1.5, -5.5), Vector3.ZERO, -1, Config.IMPULSE_FLIGHT)
	g.impulse = true
	var top := 0.0
	for i in int(0.8 / DT):
		m.step(DT)
		top = maxf(top, g.pos.y - ARENA.y)
	check(top > 2.0, "a spring throws it up instead of it sticking (top %.1f blocks)" % top)
	# a conveyor: it rides the belt to the end, drops off and sticks there
	m.dynamite.sticks.clear()
	for i in 5:
		m.world.set_block(ARENA + Vector3i(i, 0, 3), Blocks.CONV_XP)
	m.world.set_block(ARENA + Vector3i(5, -1, 3), Blocks.AIR)
	m.world.set_block(ARENA + Vector3i(5, -2, 3), Blocks.STONE)
	var b := m.dynamite.spawn(Vector3(ARENA) + Vector3(0.5, 0.6, 3.5), Vector3.ZERO, -1, Config.IMPULSE_FLIGHT)
	b.impulse = true
	var t := 0.0
	while t < Config.IMPULSE_FLIGHT and not b.stuck:
		m.step(DT)
		t += DT
	check(b.stuck and b.pos.x > ARENA.x + 4.5, "a conveyor carries it along until it drops off the end (x %.1f, %.2f s)" % [b.pos.x - ARENA.x, t])
	check(absf(b.pos.z - (ARENA.z + 3.5)) < 0.2, "straight along the belt")
	# a wall spring: thrown at one it comes back out
	m.dynamite.sticks.clear()
	for dy in 4:
		m.world.set_block(ARENA + Vector3i(4, dy, -3), Blocks.WALL_SPRING)
	var w := m.dynamite.spawn(Vector3(ARENA) + Vector3(1.5, 2.2, -2.5), Vector3(8, 1, 0), -1, Config.IMPULSE_FLIGHT)
	w.impulse = true
	var back := false
	for i in int(0.6 / DT):
		m.step(DT)
		back = back or w.vel.x < -5.0
	check(back, "a wall spring throws it back out")
	end(m)


func test_credits_and_licences() -> void:
	## The game must show Godot's licence and every third-party notice it ships with.
	var t := Credits.text()
	check(t.contains("Godot Engine") and t.contains(Engine.get_license_text().substr(0, 60)), "Godot's MIT licence text is in the credits")
	for name: String in ["FreeType", "ENet", "mbed"]:
		check(t.contains(name), "the %s notice is in the credits" % name)
	check(t.contains("pixelfx") and t.contains("Permission is hereby granted"), "pixelfx's MIT licence is in the credits")
	check(not t.contains("licence file missing"), "the pixelfx licence file is packed with the game")
	check(t.contains(String(ProjectSettings.get_setting("application/config/version"))), "and the game version")


func test_display_and_audio_settings() -> void:
	## Music and sound effects have their own buses and sliders; display
	## settings apply without a window (headless) and are stored like the rest.
	var keep := {}
	for k: String in ["sfx_volume", "music_volume", "max_fps", "render_scale"]:
		keep[k] = Config.get_value(k)
	Config.apply_audio()
	check(AudioServer.get_bus_index("Music") > 0 and AudioServer.get_bus_index("SFX") > 0, "Music and SFX buses exist")
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("SFX")) == &"Master", "and feed the master bus")
	Config.set_value("sfx_volume", 0.25)
	Config.set_value("music_volume", 0.0)
	Config.apply_audio()
	var sfx := AudioServer.get_bus_index("SFX")
	check(absf(AudioServer.get_bus_volume_db(sfx) - linear_to_db(0.25)) < 0.01, "the SFX slider sets the SFX bus")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music at zero mutes the music bus")
	var sfx_players := 0
	var music_players := 0
	for c in Sfx.get_children():
		if c is AudioStreamPlayer:
			if (c as AudioStreamPlayer).bus == &"SFX":
				sfx_players += 1
			elif (c as AudioStreamPlayer).bus == &"Music":
				music_players += 1
	check(sfx_players >= 8 and music_players == 1, "sound effects and music play on their own buses")
	Config.set_value("max_fps", 60)
	Config.set_value("render_scale", 0.7)
	Config.apply_display()
	check(Engine.max_fps == 60 and absf(get_tree().root.scaling_3d_scale - 0.7) < 0.01, "frame cap and 3D resolution apply")
	check(not Config.display_supported(), "(headless: no window to change, and nothing breaks)")
	var panel := SettingsPanel.new()
	add_child(panel)
	var texts: Array[String] = []
	var stack: Array[Node] = [panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label:
			texts.append((n as Label).text)
		stack.append_array(n.get_children())
	check(texts.has("Effects volume") and texts.has("Frame rate limit") and texts.has("Display"),
		"the settings panel has the display and audio rows")
	panel.queue_free()
	var sound := SettingsPanel.new()
	sound.section = "sound"
	add_child(sound)
	check(sound.sliders.has("sfx_volume") and sound.sliders.has("music_volume") and not sound.sliders.has("fov")
		and not sound.sliders.has("mouse_sensitivity"), "one section alone: the pause menu's Sound page has only sound")
	sound.queue_free()
	for k: String in keep:
		Config.set_value(k, keep[k])
	Config.apply_audio()
	Config.apply_display()


func _mesh_vertex_count(w: VoxelWorld, k: Vector3i) -> int:
	var mi: MeshInstance3D = w._chunks.get(k)
	if mi == null or mi.mesh == null:
		return -1
	var n := 0
	for i in mi.mesh.get_surface_count():
		n += (mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


func test_threaded_remesh() -> void:
	## Digging re-meshes on worker threads: the main thread only starts the
	## job and installs the result, and edits made meanwhile are not lost.
	var w := VoxelWorld.new()
	add_child(w)
	MapGenerator.generate(w, 4242, 3)
	var cell := Vector3i(40, 30, 40)
	var k := Vector3i(cell.x / VoxelWorld.CHUNK, cell.y / VoxelWorld.CHUNK, cell.z / VoxelWorld.CHUNK)
	w._dirty.clear()
	w._rebuild_chunk(k)
	var before := _mesh_vertex_count(w, k)
	w.set_block(cell, Blocks.AIR)
	check(w._dirty.has(k), "an edit marks its chunk dirty")
	var t0 := Time.get_ticks_usec()
	w._process(0.016)
	var start_us := Time.get_ticks_usec() - t0
	check(w._job >= 0 and not w._dirty.has(k), "the chunk goes to a worker")
	# carve another block in the same chunk while the first job runs
	var cell2 := cell + Vector3i(1, 0, 0)
	w.set_block(cell2, Blocks.AIR)
	check(w._dirty.has(k), "an edit during the job marks the chunk dirty again")
	var frames := 0
	var worst_us := start_us
	while w.remesh_busy() and frames < 600:
		OS.delay_msec(1)
		var t1 := Time.get_ticks_usec()
		w._process(0.016)
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t1)
		frames += 1
	check(not w.remesh_busy(), "the new meshes arrive (%d frames)" % frames)
	var expect := 0
	for surf: Array in ChunkMesher.build_arrays(w, k):
		expect += (surf[0] as PackedVector3Array).size()
	var got := _mesh_vertex_count(w, k)
	check(got == expect and got != before, "the final mesh includes both edits (%d -> %d vertices)" % [before, got])
	check(worst_us < 8000, "the main thread never meshes: worst frame %.2f ms" % (worst_us / 1000.0))
	print("    remesh: start %.2f ms, worst frame %.2f ms, %d frames" % [start_us / 1000.0, worst_us / 1000.0, frames])
	remove_child(w)
	w.free()


func test_merged_terrain_faces() -> void:
	## Plain block faces are merged into big quads: the same surface area,
	## far fewer triangles, each tagged for terrain.gdshader.
	var w := VoxelWorld.new()
	w.visual = false
	add_child(w)
	var k := Vector3i(2, 1, 2)
	var o := k * VoxelWorld.CHUNK
	for x in 16:
		for z in 16:
			for y in 6:
				var id := Blocks.STONE if y < 3 else Blocks.DIRT
				if y == 5:
					id = Blocks.GRASS
				w.set_raw(o.x + x, o.y + y, o.z + z, id)
	w.set_raw(o.x + 4, o.y + 6, o.z + 4, Blocks.CHEESE)
	w.set_raw(o.x + 9, o.y + 6, o.z + 9, Blocks.OBSIDIAN)
	w.set_raw(o.x + 12, o.y + 6, o.z + 3, Blocks.STONE)
	# count every exposed face of every block, the old way
	var faces := 0
	for x in 16:
		for y in 16:
			for z in 16:
				var c := o + Vector3i(x, y, z)
				var id := w.get_cell(c)
				if id == Blocks.AIR:
					continue
				for f in 6:
					var n := c + Vector3i(ChunkMesher.NX[f], ChunkMesher.NY[f], ChunkMesher.NZ[f])
					if n.y < 0 or not VoxelWorld.in_bounds(n):
						continue
					if Blocks.OPAQUE[w.get_cell(n)] == 0:
						faces += 1
	var area := 0.0
	var tris := 0
	var modes := {}
	for surf: Array in ChunkMesher.build_arrays(w, k):
		if int(surf[3]) != -1:
			continue
		var v: PackedVector3Array = surf[0]
		var uv: PackedVector2Array = surf[2]
		check(uv.size() == v.size(), "every opaque vertex carries a shading tag")
		for i in range(0, v.size(), 3):
			if uv[i].x < 0.5:
				continue
			tris += 1
			area += (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length() * 0.5
			modes[int(uv[i].x)] = true
	check(absf(area - float(faces)) < 0.01, "merged quads cover exactly the exposed faces (%.0f vs %d)" % [area, faces])
	check(tris * 4 < faces * 2, "with far fewer triangles (%d instead of %d)" % [tris, faces * 2])
	check(modes.has(ChunkMesher.PAPER_CARDBOARD) and modes.has(ChunkMesher.PAPER_GRASS) and modes.has(ChunkMesher.PAPER_CHEESE)
		and modes.has(ChunkMesher.PAPER_STONE) and modes.has(ChunkMesher.PAPER_CARDSTOCK),
		"dirt, grass, cheese, stone and obsidian each get their own paper material (%s)" % str(modes.keys()))
	remove_child(w)
	w.free()


func test_safe_saves_and_exit() -> void:
	## Saves go to a temporary file first and are swapped in whole.
	var path := "user://test_atomic.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("a", "b", 42)
	check(Config.write_atomic(path, func(tmp: String) -> int: return cfg.save(tmp)) == OK, "an atomic write succeeds")
	var back := ConfigFile.new()
	check(back.load(path) == OK and int(back.get_value("a", "b", 0)) == 42, "and the file reads back")
	check(not FileAccess.file_exists(path + ".tmp"), "with no temporary file left behind")
	# a failing writer leaves the old file untouched
	check(Config.write_atomic(path, func(_tmp: String) -> int: return ERR_CANT_CREATE) != OK, "a failed write reports an error")
	back = ConfigFile.new()
	check(back.load(path) == OK and int(back.get_value("a", "b", 0)) == 42, "and the old file survives it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# maps too
	var m := new_match()
	var map_path := "user://maps/test_atomic.bwmap"
	check(m.world.save_to(map_path), "a map saves")
	check(VoxelWorld.file_ok(map_path) and not FileAccess.file_exists(map_path + ".tmp"), "whole, with no temporary file left")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(map_path))
	end(m)
	# the shared caches can be emptied at exit and fill again on demand
	check(Icons.tex("cheese") != null, "icons load")
	RatSprite.clear_caches()
	Icons.clear_cache()
	FxSprite.clear_cache()
	BlockTextures.clear_cache()
	UiKit.clear_cache()
	check(Icons.tex("cheese") != null and RatSprite._frame("digger", 0, "idle", 0) != null and UiKit.theme() != null,
		"after clearing, everything loads again")


func test_tutorial() -> void:
	## Learn to Play: each step ticks off when the player has really done it.
	var keep := bool(Config.get_value("tutorial_done"))
	var m := new_match({"goal": 2, "seed": 4242, "moon_cheese": false})
	var me := m.spawn_rat(0, "digger", false)
	m.spawn_rat(1, "scout", true)
	run(m, 0.3)
	var guide := TutorialGuide.new()
	guide.m = m
	guide.rat = me
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = me
	add_child(ctl)
	guide.ctl = ctl
	add_child(guide)
	guide.setup()
	m.fx.connect(guide.on_fx)
	check(m.bots.is_empty() and guide.dummy != null and guide.dummy.team == 1, "nobody else plays; the other rat is the practice rat")
	check(m.world.get_cell(guide.cheese_cell) == Blocks.CHEESE, "a cheese is buried for the lesson")
	check(Blocks.SOLID[m.world.get_cell(guide.cheese_cell + Vector3i(0, 1, 0))] == 1, "under one block of ground")
	var zone := MapGenerator.base_zone(0)
	var belt_ok := guide.belt.size() == TutorialGuide.BELT_LEN
	for c: Vector3i in guide.belt:
		belt_ok = belt_ok and Blocks.is_conveyor(m.world.get_cell(c)) and Blocks.SOLID[m.world.get_cell(c - Vector3i(0, 1, 0))] == 1
	check(belt_ok and zone.has_point(Vector3(guide.belt[0]) + Vector3(0.5, 0.2, 0.5)) and not zone.has_point(Vector3(guide.belt_start()) + Vector3(0.5, 0.2, 0.5)),
		"a starter conveyor line runs from outside the base into it")
	var gap := guide.moon_cell()
	check(m.world.get_cell(gap) == Blocks.AIR and Blocks.SOLID[m.world.get_cell(gap - Vector3i(0, 1, 0))] == 1,
		"just past its far end, a bare levelled cell is left for the last belt")
	check(TutorialGuide.STEPS.size() == 10 and TutorialGuide.STEPS[9] == "express", "ten steps, the last one Cheese Express")
	check(guide.step == 0 and guide.text_for(0).contains(Inputs.key_name("move_forward")), "step 1 names your own keys")
	# 1 move
	guide.poll()
	check(guide.step == 0, "nothing ticks off by itself")
	me.position += Vector3(3.5, 0, 0)
	guide.poll()
	check(guide.step == 1, "walking ticks off step 1")
	# 2 workshop: buy a Spring
	me.position = MapGenerator.spawn_point(0)
	run(m, 0.2)
	check(m.try_buy(me, "ladder") == "", "buy ladders at base")
	guide.poll()
	check(guide.step == 1, "ladders aren't the lesson")
	check(m.try_buy(me, "spring") == "", "buy a Spring at base (the guide gave enough scrap)")
	guide.poll()
	check(guide.step == 2, "buying the Spring ticks off step 2")
	# 3 the Gizmos pocket
	ctl._auto_fill()
	guide.poll()
	check(guide.step == 2 and guide.text_for(2).contains("pocket 4") and guide.text_for(2).contains(Inputs.key_name("pocket_4")),
		"step 3 asks for the Gizmos pocket (pocket 4, its key named)")
	check(ctl.pocket_items(3).has("spring"), "the Spring sorted itself into the Gizmos pocket")
	ctl.pick_pocket(3)
	if ctl.current() != "spring":
		ctl.flip(1)
	guide.poll()
	check(guide.step == 3, "the Spring in hand ticks off step 3")
	# 4 deploy it
	me.gadgets["spring"] = int(me.gadgets["spring"]) - 1
	guide.poll()
	check(guide.step == 4, "putting the Spring down ticks off step 4")
	# 5 dig: three blocks next to the base, for real
	var front := MapGenerator.approach_point(0)
	me.position = Vector3(floorf(front.x) + 0.5, m.world.surface_y(floori(front.x), floori(front.z)), floorf(front.z) + 0.5)
	me.vel = Vector3.ZERO
	run(m, 0.3)
	var dug := 0
	for dz in [1, -1, 2, -2, 3]:
		var cell := Vector3i(floori(me.position.x) + 1, floori(me.position.y) - 1, floori(me.position.z) + dz)
		for hit in 12:
			if Blocks.SOLID[m.world.get_cell(cell)] == 0:
				break
			me.dig_cd = 0.0
			m.try_dig(me, cell)
		if Blocks.SOLID[m.world.get_cell(cell)] == 0:
			dug += 1
	guide.poll()
	check(dug >= 3 and guide.step == 5, "digging 3 blocks ticks off step 5 (%d dug)" % dug)
	# 6 the Chisel in slot 9
	ctl.pick_pocket(0)
	guide.poll()
	check(guide.step == 5 and guide.text_for(5).contains(Inputs.key_name("pocket_3")) and guide.text_for(5).contains(Inputs.key_name("pocket_flip_next")),
		"step 6 names the Blocks pocket and the flip keys")
	ctl.pick_pocket(2)
	for i in 10:
		if ctl.current() == "chisel":
			break
		ctl.flip(1)
	guide.poll()
	check(guide.step == 6, "the Chisel in hand: step 6 done")
	check(guide.text_for(6).contains(Inputs.key_name("pocket_1")), "the bonk step names the Tools pocket's key")
	check(m.markers.size() == 1 and String(m.markers[0]["text"]) == "Practice Rat", "the practice rat is marked")
	# 5 bonk the practice rat
	me.position = guide.dummy.position + Vector3(1.2, 0, 0)
	me.bonk_cd = 0.0
	me.stun = 0.0
	run(m, 0.05)
	m.try_bonk(me, guide.dummy)
	guide.poll()
	check(guide.step == 7, "bonking it ticks off step 7")
	# 6 pick up the cheese
	check(m.markers.size() == 1 and String(m.markers[0]["text"]) == "Cheese here", "the cheese is marked")
	m.world.set_block(guide.cheese_cell, Blocks.AIR)
	m.spawn_pickup("cheese", me.position + Vector3(0, 0.2, 0), Vector3.ZERO)
	run(m, 0.5)
	guide.poll()
	check(me.carried > 0 and guide.step == 8, "picking it up ticks off step 8")
	# dropping it sends you back for it
	m.drop_cheese(me)
	guide.poll()
	check(guide.step == 7 and me.carried == 0, "drop it and the guide sends you back for it")
	run(m, 2.5)
	me.vel = Vector3.ZERO
	var picked := false
	for p in m.pickups:
		if p.kind == "cheese":
			me.position = p.pos
			picked = true
	run(m, 0.5)
	guide.poll()
	check(picked and me.carried > 0 and guide.step == 8, "pick it up again")
	# 9 bank it
	var done := [false]
	guide.finished.connect(func() -> void: done[0] = true)
	me.position = MapGenerator.spawn_point(0)
	me.vel = Vector3.ZERO
	run(m, 0.5)
	guide.poll()
	check(m.scores[0] == 1 and not m.over and guide.step == 9 and not done[0], "banking it ticks off step 9 (the match goes on)")
	# 10 Cheese Express: a Moon Cheese lands past the belt; paws can't hold it; the player lays a free Conveyor under it
	var moon: Match.Pickup = guide.express_cheese
	check(moon != null and moon.kind == MoonCheese.SIDE and moon.moon_idle < 0.0 and m.markers.size() == 1
		and String(m.markers[0]["text"]) == "Lay a Conveyor here", "a Moon Cheese (that never fades) waits by the marked cell")
	check(int(me.gadgets.get("conveyor", 0)) >= 1 and guide.text_for(9).contains("too hot") and guide.text_for(9).contains(Inputs.key_name("place")),
		"you get a free Conveyor and the note says how to lay it")
	run(m, 1.0)
	me.position = moon.pos
	me.vel = Vector3.ZERO
	run(m, 0.5)
	guide.poll()
	check(me.carried == 0 and m.pickups.has(moon) and m.scores[0] == 1 and guide.step == 9, "walking into it doesn't pick it up")
	me.position = Vector3(gap) + Vector3(0.5, 0, 0.5) + Vector3(guide.moon_cell() - guide.belt[0]).sign() * 2.0
	me.vel = Vector3.ZERO
	# laid facing away from the base: the tutorial turns it round
	var away := Vector3(guide.moon_cell() - guide.belt[0]).sign()
	check(rube_place(m, me, "conveyor", gap - Vector3i(0, 1, 0), away) == "" and Blocks.is_conveyor(m.world.get_cell(gap)), "lay the Conveyor under it")
	guide.poll()
	check(m.world.get_cell(gap) == guide.belt_id(), "laid the wrong way round, it's turned toward the base")
	me.position = MapGenerator.approach_point(0) + Vector3(6, 0, 6)   # (out of the way)
	var rode := false
	for i in 600:
		m.step(DT)
		if moon.express:
			rode = true
		if m.scores[0] >= 2:
			break
	guide.poll()
	check(rode and m.scores[0] >= 2 and m.over and done[0], "it rides the belt as Cheese Express, banks itself, wins and finishes the tutorial")
	check(bool(Config.get_value("tutorial_done")), "and it's remembered")
	Config.set_value("tutorial_done", keep)
	Config.save()
	guide.queue_free()
	remove_child(ctl)
	ctl.free()
	end(m)


func _pad_button(button: int, pressed := true) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = button
	e.pressed = pressed
	return e


func _feed(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _pad_axis(axis: int, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = value
	return e


func _ac_arena() -> Array:
	## [match, rat, AntiCheat, clock] in the test arena with open sky above.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			for dy in range(6, 28):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var r := arena_rat(m, 0, "digger")
	for i in 30:
		r.step(DT)
	var ac := AntiCheat.new()
	ac.log_violations = false
	var clock := [100000]
	ac.reset(7, r, clock[0])
	return [m, r, ac, clock]


func _ac_play(r: Rat, ac: AntiCheat, clock: Array, seconds: float, each: Callable) -> Array:
	## Runs the real rat physics and reports its position 30 times a second,
	## as a player's game does. Returns whatever the checks objected to.
	var bad: Array = []
	for i in int(seconds / DT):
		each.call(i)
		r.step(DT)
		r.jump_pressed = false
		r.gear_pressed = false
		if i % 2 == 1:
			clock[0] += 33
			var v := ac.check_move(7, r, r.position, clock[0])
			if v != "":
				bad.append("%.2f s: %s" % [i * DT, v])
	return bad


func test_anti_cheat_honest_play() -> void:
	## The movement checks never object to anything the real physics does.
	var ctx := _ac_arena()
	var m: Match = ctx[0]
	var r: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	check(r.on_floor, "the test rat stands on the arena floor")
	var floor_y := r.position.y
	# walk, jump, double jump at the top
	var bad := _ac_play(r, ac, clock, 2.0, func(i: int) -> void:
		r.wish = Vector3(1, 0, 0) if i < 40 else Vector3.ZERO
		r.jump_pressed = i == 0 or i == 20)
	check(bad.is_empty(), "a jump and a double jump pass %s" % str(bad))
	# a ledge: up onto a 2-high block and off the far side
	var ledge := ARENA + Vector3i(-3, 0, 0)
	m.world.set_block(ledge, Blocks.STONE)
	m.world.set_block(ledge + Vector3i(0, 1, 0), Blocks.STONE)
	r.position = Vector3(ledge) + Vector3(0.5, 2.0, 0.5)
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 1.5, func(_i: int) -> void: r.wish = Vector3(0, 0, 1))
	check(bad.is_empty() and r.position.y < floor_y + 0.1, "walking off a ledge and falling passes %s" % str(bad))
	# a corner: walk diagonally into a pillar and slide round it
	var pillar := ARENA + Vector3i(2, 0, 2)
	for dy in 3:
		m.world.set_block(pillar + Vector3i(0, dy, 0), Blocks.STONE)
	r.position = Vector3(pillar) + Vector3(-0.8, 0, -0.8)
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 1.5, func(_i: int) -> void: r.wish = Vector3(1, 0, 1).normalized())
	check(bad.is_empty(), "sliding round a corner is not walking through it %s" % str(bad))
	# a spring: fall onto it, bounce, double jump at the top of the bounce
	var spring := ARENA + Vector3i(-2, -1, -3)
	m.world.set_block(spring, Blocks.SPRING)
	r.position = Vector3(spring) + Vector3(0.5, 4.0, 0.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3.ZERO
	ac.reset(7, r, clock[0])
	var top := [0.0]
	bad = _ac_play(r, ac, clock, 3.0, func(i: int) -> void:
		top[0] = maxf(top[0], r.position.y - floor_y)
		r.jump_pressed = i > 20 and r.vel.y < 0.3 and r.vel.y > -0.3)
	check(top[0] > 4.0, "the spring bounced the rat (%.1f blocks up)" % top[0])
	check(bad.is_empty(), "spring bounces pass %s" % str(bad))
	# a jetpack burn after a jump, then the fall
	m.world.set_block(spring, Blocks.STONE)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.vel = Vector3.ZERO
	for i in 10:
		r.step(DT)
	r.gear = "jetpack"
	r.gear_cd = 0.0
	ac.reset(7, r, clock[0])
	top[0] = 0.0
	bad = _ac_play(r, ac, clock, 4.5, func(i: int) -> void:
		top[0] = maxf(top[0], r.position.y - floor_y)
		r.jump_pressed = i == 0
		r.gear_pressed = i == 12)
	check(top[0] > 9.0, "the jetpack carried the rat up (%.1f blocks)" % top[0])
	check(bad.is_empty(), "a jetpack flight passes %s" % str(bad))
	r.gear = ""
	# swimming up a flooded shaft, and climbing a ladder
	var shaft := ARENA + Vector3i(4, 0, -4)
	for dy in 5:
		m.world.set_block(shaft + Vector3i(0, dy, 0), Blocks.WATER)
		m.world.set_block(shaft + Vector3i(1, dy, 0), Blocks.LADDER)
	r.position = Vector3(shaft) + Vector3(0.5, 0, 0.5)
	r.vel = Vector3.ZERO
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 2.0, func(_i: int) -> void:
		r.jump_held = true
		r.wish = Vector3.ZERO)
	check(bad.is_empty(), "swimming up passes %s" % str(bad))
	r.position = Vector3(shaft) + Vector3(1.5, 0, 0.5)
	r.vel = Vector3.ZERO
	ac.reset(7, r, clock[0])
	var y0 := r.position.y
	bad = _ac_play(r, ac, clock, 1.5, func(_i: int) -> void: r.jump_held = true)
	r.jump_held = false
	check(r.position.y > y0 + 3.0 and bad.is_empty(), "climbing a ladder passes (%.1f up) %s" % [r.position.y - y0, str(bad)])
	# thrown by the server (an impulse grenade): as high as that throw goes
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.vel = Vector3(4, Config.IMPULSE_MAX_UP, 0)
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 2.0, func(_i: int) -> void: r.wish = Vector3.ZERO)
	check(bad.is_empty(), "a server-side throw passes %s" % str(bad))
	end(m)


func test_anti_cheat_speed_budget() -> void:
	## Sideways speed: honest sprinting and dashing pass; a forged report
	## stream at twice the fastest run is caught, unless a spring, belt or a
	## push from the server is what made the rat fast.
	var ctx := _ac_arena()
	var m: Match = ctx[0]
	var r: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	var home := r.position
	clock[0] += 5000   # (past the grace a spawn gives)
	r.stamina = r.max_stamina()
	var bad := _ac_play(r, ac, clock, 6.0, func(i: int) -> void:
		var a := i * DT * 2.5
		r.wish = Vector3(cos(a), 0, sin(a))
		r.sprint_held = true
		r.dash_pressed = i % 45 == 0)
	check(bad.is_empty(), "sprinting and dashing in circles passes %s" % str(bad))
	# a speed hack: reports moving at twice the fastest sprint, on plain ground
	r.position = home
	r.vel = Vector3.ZERO
	r.wish = Vector3.ZERO
	r.sprint_held = false
	ac.reset(7, r, clock[0])
	clock[0] += 5000
	var fast := AntiCheat.run_cap(r) * 2.0
	var pos := r.position
	var why := ""
	var t := 0.0
	while why == "" and t < 4.0:
		clock[0] += 33
		t += 0.033
		pos += Vector3(fast * 0.033, 0, 0) if int(t * 2.0) % 2 == 0 else Vector3(-fast * 0.033, 0, 0)
		why = ac.check_move(7, r, pos, clock[0])
	check(why.begins_with("ran faster"), "twice the fastest sprint is caught (%s after %.1f s)" % [why, t])
	check(t < 3.0, "within a few seconds (%.1f s)" % t)
	# wearing a Paper Airplane or a jetpack is no licence to speed along the ground
	for gear: String in ["glider", "jetpack"]:
		r.position = home
		r.vel = Vector3.ZERO
		_ac_play(r, ac, clock, 1.0, func(_i: int) -> void: r.wish = Vector3.ZERO)   # (settle onto the floor)
		r.gear = gear
		ac.reset(7, r, clock[0])
		clock[0] += 5000
		pos = r.position
		why = ""
		t = 0.0
		while why == "" and t < 4.0:
			clock[0] += 33
			t += 0.033
			# (short dashes to and fro, so it stays over the arena floor)
			pos += Vector3(fast * 0.033, 0, 0) if int(t * 10.0) % 2 == 0 else Vector3(-fast * 0.033, 0, 0)
			why = ac.check_move(7, r, pos, clock[0])
		check(why.begins_with("ran faster"), "a speed hack with a %s on is still caught on the ground (%s)" % [gear, why])
	r.gear = ""
	# the same speed right after the server pushed the rat (a bonk, a sneeze): let go
	r.position = home
	ac.reset(7, r, clock[0])
	pos = r.position
	why = ""
	for i in 60:
		clock[0] += 33
		pos += Vector3(fast * 0.033, 0, 0) if i < 30 else Vector3(-fast * 0.033, 0, 0)
		why = ac.check_move(7, r, pos, clock[0])
		if why != "":
			break
	check(why == "", "a server push opens a grace (%s)" % why)
	# ...and on a conveyor belt
	clock[0] += 5000
	ac.check_move(7, r, pos, clock[0])
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			m.world.set_block(Vector3i(floori(pos.x) + dx, floori(pos.y) - 1, floori(pos.z) + dz), Blocks.CONV_XP)
	why = ""
	for i in 40:
		clock[0] += 33
		pos += Vector3(fast * 0.033, 0, 0) if i < 20 else Vector3(-fast * 0.033, 0, 0)
		why = ac.check_move(7, r, pos, clock[0])
		if why != "":
			break
	check(why == "", "riding a conveyor is not a speed hack (%s)" % why)


func test_anti_cheat_catches_cheats() -> void:
	## Forged movement and floods, as a modified game would send them.
	var ctx := _ac_arena()
	var m: Match = ctx[0]
	var r: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	var floor_y := r.position.y
	var start := r.position
	# a 2-thick wall right in front
	for dz in range(-2, 3):
		for dy in 3:
			for dx in [1, 2]:
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)
	var report := func(pos: Vector3, ms: int = 33) -> String:
		clock[0] += ms
		return ac.check_move(7, r, pos, clock[0])
	# noclip: one report from in front of the wall to behind it
	var v: String = report.call(start + Vector3(3.0, 0, 0), 300)
	check(v.begins_with("moved through"), "stepping through a wall is caught (%s)" % v)
	check(ac.good_position(7, r).distance_to(start) < 0.01, "and the rat goes back to where it was legally")
	ac.reset(7, r, clock[0])   # (the server's correction)
	# noclip, slowly: standing inside the wall
	v = report.call(start + Vector3(1.0, 0, 0))
	check(v == "", "a moment inside a block is let go (someone may just have built there)")
	var x := 1.0
	while v == "" and x < 3.0:
		x += 0.15   # walking pace
		v = report.call(start + Vector3(x, 0, 0))
	# a lagging game gets half a second inside before that alone counts; walking out of the far side is
	# then the tunnel check's catch - either way it never gets through
	check((v.begins_with("inside solid") or v.begins_with("moved through")) and x < 3.0,
		"staying inside it is caught before getting through (%s, at +%.2f)" % [v, x])
	check(ac.good_position(7, r).x < start.x + 0.9, "and goes back to this side of the wall (%s)" % ac.good_position(7, r))
	ac.reset(7, r, clock[0])
	# fly hack: rising steadily from the floor
	var flew := ""
	for i in 40:
		flew = report.call(start + Vector3(0, 0.3 * (i + 1), 0))
		if flew != "":
			check(0.3 * (i + 1) < AntiCheat.JUMP_RISE + AntiCheat.RISE_SLACK + 0.5, "caught by %.1f blocks up" % (0.3 * (i + 1)))
			break
	check(flew.contains("higher than"), "flying up is caught (%s)" % flew)
	ac.reset(7, r, clock[0])
	# hover hack: a hop, then hanging there
	var hung := ""
	var t := 0
	while t < 4000 and hung == "":
		t += 33
		hung = report.call(start + Vector3(0, 1.2, 0))
	check(hung.contains("higher than") and t < 2600, "hanging in the air is caught (after %.1f s)" % (t / 1000.0))
	ac.reset(7, r, clock[0])
	# a jetpack's climb without a jetpack
	r.gear = ""
	var jet := ""
	for i in 40:
		jet = report.call(start + Vector3(0, Config.JETPACK_LIFT * 0.033 * (i + 1), 0))
		if jet != "":
			break
	check(jet != "", "a jetpack climb without the jetpack is caught")
	ac.reset(7, r, clock[0])
	# Free Build flyers may fly
	var flyer := m.spawn_rat(0, "maestro", false)
	flyer.position = start
	ac.reset(8, flyer, clock[0])
	var fly_ok := true
	for i in 40:
		clock[0] += 33
		fly_ok = fly_ok and ac.check_move(8, flyer, start + Vector3(0, 0.3 * (i + 1), 0), clock[0]) == ""
	check(fly_ok, "a class that flies may fly")
	# strikes add up, fade, and (on a public server) remove the player
	ac.kick_out = true
	var removed := false
	var n := 0
	while not removed and n < 20:
		n += 1
		removed = ac.strike(7, "test", 1.0, clock[0])
	check(removed and n == 8 or (removed and n == 7), "a player is removed after %d strikes (%d)" % [int(AntiCheat.STRIKE_LIMIT), n])
	var before := ac.strikes(7)
	ac.strike(7, "test", 0.0, clock[0] + 60000)
	check(absf(ac.strikes(7) - (before - 2.0)) < 0.01, "strikes fade: one per %d s (%.1f -> %.1f)" % [int(AntiCheat.STRIKE_FADE), before, ac.strikes(7)])
	# rate limits: a burst is fine, a flood is dropped
	var passed := 0
	for i in 200:
		passed += 1 if ac.allow(9, "act", 5000) else 0
	check(passed == 60, "a burst of 60 requests goes through, the rest of a flood is dropped (%d of 200)" % passed)
	passed = 0
	for i in 100:
		passed += 1 if ac.allow(9, "act", 6000) else 0
	check(passed == 30, "then 30 a second (%d)" % passed)
	check(ac.strikes(9) >= 2.0, "a flood costs strikes (%.1f)" % ac.strikes(9))
	# through the real server entry points
	var ns := NetServer.new()
	ns.m = m
	var me := arena_rat(m, 1, "scout")
	for i in 30:
		me.step(DT)
	me.net_peer = 11
	ns.seats[11] = me
	ns.ac.log_violations = false
	ns.ac.reset(11, me)
	me.net_pre = Match.net_state(me)
	var here := me.position
	var kick0 := me.net_kick
	ns._last_input[11] = Time.get_ticks_msec() - 400
	ns.on_input(11, {"k": me.net_kick, "p": here + Vector3(3.0, 0, 0), "v": Vector3.ZERO, "y": 0.0, "f": 1, "s": me.stamina})
	check(me.position.distance_to(here) < 0.01 and me.net_kick == kick0 + 1, "a forged move through a wall is refused and the player corrected")
	check(ns.ac.strikes(11) >= 1.0, "and costs a strike")
	me.stamina = 20.0
	me.net_pre = Match.net_state(me)
	ns._last_input[11] = Time.get_ticks_msec() - 100
	ns.on_input(11, {"k": me.net_kick, "p": me.position, "v": Vector3.ZERO, "y": 0.0, "f": 1, "s": 100.0})
	check(me.stamina < 24.0, "stamina claimed back faster than it refills is refused (%.1f)" % me.stamina)
	var acts := 0
	for i in 300:
		var d0 := int(ns.ac._peers[11]["dropped"])
		ns.on_act(11, "set_equipped", ["nothing"])
		acts += 1 if int(ns.ac._peers[11]["dropped"]) == d0 else 0
	check(acts <= 62, "a flood of requests is cut to the burst allowance (%d of 300 run)" % acts)
	ns.free()
	end(m)


func test_sixteen_a_side() -> void:
	## 16v16 on a dedicated server: compact snapshots, names sent only when
	## they change, sixteen spawn spots per base, and the player caps.
	var m := new_match({"team_size": 1})
	var i0 := m.rats.size()
	while m.rats.size() < 32:
		m.spawn_rat(m.rats.size() % 2, ClassDefs.ORDER[m.rats.size() % 4], true)
	check(m.rats.size() == 32 and i0 <= 2, "32 rats in one match")
	# every rat starts on its own spot inside its base
	for team in 2:
		var spots := {}
		var inside := true
		var zone := MapGenerator.base_zone(team)
		for slot in 16:
			var p := MapGenerator.spawn_point(team, slot)
			spots[Vector2(snappedf(p.x, 0.01), snappedf(p.z, 0.01))] = true
			inside = inside and zone.grow(-0.4).has_point(Vector3(p.x, zone.get_center().y, p.z))
		check(spots.size() == 16 and inside, "team %d has 16 separate spawn spots, all well inside the base (%d)" % [team, spots.size()])
	# the binary rat records come back as sent (within their precision)
	var r: Rat = m.rats[3]
	r.position = Vector3(127.3, 70.25, 0.4)
	r.vel = Vector3(-37.5, 22.0, 0.01)
	r.yaw = -0.5
	r.anim_action = "build"
	r.anim_action_t = 0.62
	r.carried = 3
	r.stun = 1.5
	r.knock = 0.3
	r.operating = 123456
	r.on_ladder = true
	r.set_class("maestro", false)
	var back := NetCodec.decode_rats(NetCodec.encode_rats(m.rats), {r.id: "Squeaky"})
	check(back.size() == 32, "all 32 records decode")
	var e: Array = back[3]
	check(int(e[0]) == r.id and int(e[1]) == r.team and String(e[2]) == "maestro" and String(e[3]) == "Squeaky", "id, team, class and name")
	check((e[5] as Vector3).distance_to(r.position) < 0.01 and (e[6] as Vector3).distance_to(r.vel) < 0.01, "position and velocity (%s %s)" % [e[5], e[6]])
	check(absf(wrapf(float(e[7]) - r.yaw, -PI, PI)) < 0.001, "facing")
	check(String(e[8]) == "build" and absf(float(e[9]) - 0.62) < 0.03 and int(e[10]) == 3, "animation and carried cheese")
	check(absf(float(e[11]) - 1.5) < 0.03 and absf(float(e[12]) - 0.3) < 0.03 and int(e[13]) == 123456, "stun, knockback and machine")
	check((int(e[4]) & 2) != 0 and (int(e[4]) & 16) != 0, "flags (on a ladder, a bot)")
	check(NetCodec.decode_rats(PackedByteArray([1, 2, 3]), {}).is_empty(), "a malformed record list decodes to nothing")
	# every class there is has a place on the wire (a class missing from the
	# codec's list would silently arrive as a Digger)
	for cls: String in ClassDefs.CLASSES.keys():
		check(NetCodec.CLASSES.has(cls), "the wire format knows the class '%s'" % cls)
	# snapshot size, and names only when they change
	var ns := NetServer.new()
	ns.m = m
	var first := ns._snapshot()
	check(first.has("ro") and (first["ro"] as Dictionary).size() == 32, "the first snapshots carry everyone's name")
	for i in 25:
		ns._snapshot()
	var quiet := ns._snapshot()
	var size := var_to_bytes(quiet).size()
	check(not quiet.has("ro"), "names stay home while nobody changes")
	check(size < 1400, "a 32-rat snapshot is small (%d bytes; it was about 4900)" % size)
	for k: String in ["mk", "mc", "sh", "st", "wd", "tp", "em", "lt", "bl"]:
		check(not quiet.has(k), "an empty or idle '%s' stays off the wire" % k)
	m.bell_cd[1] = 4.0
	m.markers.append({"pos": Vector3.ZERO, "text": "x", "team": 0, "ttl": 1.0})
	var busy := ns._snapshot()
	check(busy.has("bl") and busy.has("mk"), "a resting bell and a marker go out")
	check(not NetServer.team_only(quiet, 1).has("mk"), "the team filter adds no empty marker list")
	m.bell_cd[1] = 0.0
	m.markers.clear()
	m.rats[5].display_name = "Newcomer"
	var changed := ns._snapshot()
	check(changed.has("ro") and String(changed["ro"][m.rats[5].id]) == "Newcomer", "a new name goes out straight away")
	var with_names := 0
	for i in 40:
		with_names += 1 if ns._snapshot().has("ro") else 0
	check(with_names >= 20 and with_names <= 23, "and for a second after, then once a second (%d of 40)" % with_names)
	# caps
	check(Net.MAX_CLIENTS == 31 and Net.HOST_MAX_CLIENTS == 15 and NetServer.MAX_RATS == 32, "caps: 31 players on a dedicated server, 15 joining a hosted game")
	ns.max_players = 2
	ns.seats[101] = m.rats[1]
	ns.seats[102] = m.rats[2]
	ns.on_hello(103, {"name": "Late", "team": 0, "class": "digger"})
	check(not ns.seats.has(103), "a full server seats nobody else")
	ns.seats.clear()
	ns.free()
	end(m)


func test_server_list() -> void:
	## servers.json entries, their status pages and what the list shows.
	var json := JSON.stringify({"servers": [
		{"name": "EU One", "region": "EU", "url": "wss://play.example.org/eu1"},
		{"name": "Old UDP", "address": "203.0.113.10", "port": 24565},
		{"name": "Own status", "url": "ws://198.51.100.7:9000", "status": "https://status.example.org/x"},
		{"name": "Broken", "port": 5},
		"junk",
		{"address": "2001:db8::5", "port": 24570}]})
	var list := ServerList.parse(json)
	check(list.size() == 4, "good entries are kept, broken ones dropped (%d)" % list.size())
	if list.size() == 4:
		check(list[0]["join"] == "wss://play.example.org/eu1" and list[0]["ws"] and list[0]["status"] == "https://play.example.org/eu1/status",
			"a wss:// server; its status behind the same proxy (%s)" % list[0]["status"])
		check(list[1]["join"] == "203.0.113.10:24565" and not list[1]["ws"] and list[1]["status"] == "http://203.0.113.10:24566/status",
			"an ENet server; status on the next TCP port (%s)" % list[1]["status"])
		check(list[2]["status"] == "https://status.example.org/x", "a status page the list names itself wins")
		check(list[3]["name"] == "Server" and list[3]["status"] == "http://[2001:db8::5]:24571/status", "no name, IPv6 (%s)" % list[3]["status"])
	check(ServerList.parse("").is_empty() and ServerList.parse("{\"servers\": 3}").is_empty(), "an unreadable list is empty, not an error")
	check(ServerList.status_url_for("ws://10.0.0.2:24565/") == "http://10.0.0.2:24566/status", "ws:// status sits on the next port")
	var st := {"players": 12, "max_players": 31, "mode": "race", "score": [3, 1], "goal": 10, "protocol": Net.PROTOCOL, "version": "x"}
	check(ServerList.describe(st) == "12/31 players  -  Cheese Race 3-1 (to 10)", "a status line (%s)" % ServerList.describe(st))
	check(ServerList.describe({"players": 0, "max_players": 31, "mode": "free"}).ends_with("Free Build"), "Free Build servers say so")
	var ws_entry := {"ws": true}
	check(ServerList.why_not(ws_entry, st) == "", "a joinable server")
	st["players"] = 31
	check(ServerList.why_not(ws_entry, st) == "Full", "a full one")
	st["protocol"] = Net.PROTOCOL + 1
	st["version"] = "9.9"
	check(ServerList.why_not(ws_entry, st) == "Needs version 9.9", "another version")
	check(ServerList.why_not({"ws": false}, null) == ("" if Net.enet_available() else "Desktop only"), "UDP servers are for desktop builds")
	check(ServerList.ping_ms(90.0, "https://a/status") == 30 and ServerList.ping_ms(40.0, "http://a/status") == 20, "ping from the fetch time")
	check(ServerList.list_url().begins_with("http") or OS.get_environment("BW_SERVER_LIST") != "", "the list comes from the web by default")


func test_cheat_code() -> void:
	## Up Up Down Down Left Right Left Right B A in the playground: only the
	## host's works, and the match it starts gives everyone infinite resources.
	var code := CheatCode.new()
	var t := 10.0
	var got := 0
	for tok: String in CheatCode.CODE:
		t += 0.2
		got = code.feed(tok, t)
	check(got == 10, "the full code is recognised")
	check(code.feed("u", t + 0.2) == 1, "and then it starts over")
	code = CheatCode.new()
	for tok: String in ["u", "u", "d", "d", "l", "r", "l", "r"]:
		t += 0.2
		got = code.feed(tok, t)
	check(got == 8 and code.feed("", t) == 0, "other keys in between don't count, or break it")
	check(code.feed("b", t + 3.0) == 0, "a long pause starts it over")
	code = CheatCode.new()
	for tok: String in ["u", "u", "u", "d", "d", "l", "r", "l", "r", "b", "a"]:
		t += 0.2
		got = code.feed(tok, t)
	check(got == 10, "an extra Up at the start is forgiven")
	var up := InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	var w := InputEventKey.new()
	w.keycode = KEY_W
	w.pressed = true
	check(CheatCode.token(up) == "u" and CheatCode.token(pad_b) == "b" and CheatCode.token(w) == "", "arrow keys and the D-pad, B and A")
	# the host's playground
	var lobby := new_match(Match.lobby_settings({"team": 0, "class": "digger"}))
	var host_rat := lobby.spawn_rat(0, "digger", false)
	var toasts: Array = []
	lobby.toast.connect(func(text: String, _team: int) -> void: toasts.append(text))
	check(lobby.lobby and not lobby.infinite_next, "the playground starts with the cheat off")
	check(lobby.cheat_infinite(host_rat) == "" and lobby.infinite_next and bool(lobby.settings["infinite"]), "the host's code turns it on")
	check(toasts.size() == 1 and String(toasts[0]).begins_with("CHEAT CODE"), "and everyone is told (%s)" % str(toasts))
	check(Match.lobby_settings({"infinite": true})["infinite"] == true, "the next playground remembers it")
	lobby.cheat_infinite(host_rat)
	check(not lobby.infinite_next and toasts.size() == 2, "typed again, it's off")
	end(lobby)
	var guest := Match.new()
	guest.auto_step = false
	add_child(guest)
	guest.setup(Match.lobby_settings({"team": 1}), false, true)
	var guest_rat := guest.spawn_rat(1, "scout", false)
	check(guest.cheat_infinite(guest_rat).begins_with("Nice try") and not guest.infinite_next, "a guest's code does nothing (but gets a reply)")
	remove_child(guest)
	guest.free()
	# the match it starts
	var m := new_match({"infinite": true})
	check(m.infinite and m.unlimited() and not m.free_mode and not m.world.cheese_cells.is_empty(), "an infinite match is still a Cheese Race (cheese and all)")
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "digger")
	var bot := arena_rat(m, 1, "scout", Vector3(3, 0, 3))
	r.mats["dirt"] = 0
	var cell := ARENA + Vector3i(2, 0, 0)
	check(m.try_place_mat(r, cell, "dirt") == "" and m.world.get_cell(cell) == Blocks.DIRT and int(r.mats["dirt"]) == 0, "blocks without digging any")
	r.gadgets["spring"] = 0
	r.equipped = "spring"
	check(m.try_use_equipped(r, {"cell": ARENA + Vector3i(-2, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(-1, 0, 0), false) == "", "gadgets without owning any")
	r.gadgets["dynamite"] = 0
	check(m.dynamite.try_throw(r, Vector3(1, 0.3, 0), false, "dynamite") == "" and int(r.gadgets["dynamite"]) == 0, "Mobile TNT without any sticks")
	bot.mats["stone"] = 0
	check(m.try_place_mat(bot, ARENA + Vector3i(3, 0, 1), "stone") == "", "and it's the same for everyone, the other team too")
	var scrap := r.scrap
	r.position = MapGenerator.spawn_point(0)
	check(m.try_buy(r, "spring") == "" and r.scrap == scrap, "the workshop costs nothing")
	m.world.set_block(cell + Vector3i(0, 1, 0), Blocks.DIRT)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.dig_cd = 0.0
	m.try_dig(r, cell + Vector3i(0, 1, 0))
	check(m.world.get_cell(cell + Vector3i(0, 1, 0)) == Blocks.DIRT, "but digging is as hard as ever (dirt takes two hits)")
	end(m)
	var normal := new_match()
	check(not normal.unlimited(), "a normal match isn't infinite")
	end(normal)


func test_audio_buses() -> void:
	## The Music and SFX buses come from the project's bus layout, not from
	## code at run time: in a browser, buses added at run time get wired into a
	## loop through Master and the browser silences everything (the web build
	## was mute). tools/web_smoke.js listens for the music in a real browser.
	var path := String(ProjectSettings.get_setting("audio/buses/default_bus_layout", "res://default_bus_layout.tres"))
	var layout: Resource = load(path) if ResourceLoader.exists(path) else null
	check(layout is AudioBusLayout, "the project has a bus layout (%s)" % path)
	if layout is AudioBusLayout:
		check(layout.get("bus/1/name") == &"Music" and layout.get("bus/1/send") == &"Master", "Music is in it, sending to Master")
		check(layout.get("bus/2/name") == &"SFX" and layout.get("bus/2/send") == &"Master", "SFX is in it, sending to Master")
	check(AudioServer.bus_count == 3 and AudioServer.get_bus_index("Music") == 1 and AudioServer.get_bus_index("SFX") == 2,
		"and the game runs with exactly those three buses (%d)" % AudioServer.bus_count)


func test_wrecking_ball_smashes_through() -> void:
	## The ball goes through what's in its way instead of bouncing off it:
	## one swing smashes several blocks, and it can't get stuck in terrain.
	var setup := siege_setup("crane")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	m.siege.aim(r, -PI / 2.0, 0.0)
	m.siege.release(r)
	var wall: Array[Vector3i] = []
	for dx in [4, 5]:
		for dy in [0, 1]:
			wall.append(ARENA + Vector3i(dx, dy, 0))
	for c in wall:
		m.world.set_block(c, Blocks.DIRT)
	mc.theta = 0.0
	mc.omega = 3.4   # a full swing, outward through the wall
	var furthest := -99.0
	var turned_in_wall := false
	var last_x := SiegeSystem.ball_pos(mc).x
	for i in 60:
		m.step(DT)
		var x := SiegeSystem.ball_pos(mc).x
		if x < last_x - 0.001 and x < ARENA.x + 5.0:
			turned_in_wall = true
		if mc.omega <= 0.0:
			break
		furthest = maxf(furthest, x)
		last_x = x
	var broken := 0
	for c in wall:
		broken += 1 if m.world.get_cell(c) == Blocks.AIR else 0
	check(broken >= 3, "one swing smashes through several blocks (%d of 4 broken)" % broken)
	check(not turned_in_wall and furthest > ARENA.x + 5.0, "without bouncing back off the first (reached x %.1f)" % (furthest - ARENA.x))
	end(m)
	# a ball hanging inside a block still swings
	setup = siege_setup("crane")
	m = setup[0]
	r = setup[1]
	mc = setup[2]
	m.siege.aim(r, -PI / 2.0, 0.0)
	var rest := SiegeSystem.ball_pos(mc)
	var inside := Vector3i(floori(rest.x), floori(rest.y), floori(rest.z))
	m.world.set_block(inside, Blocks.STONE)
	m.world.set_block(inside + Vector3i(1, 0, 0), Blocks.STONE)
	var top := 0.0
	var t := 0.0
	while t < 6.0:
		m.siege.fire(r)
		m.step(DT)
		t += DT
		top = maxf(top, absf(mc.omega) * SiegeSystem.CRANE_CABLE)
	check(top > 4.0, "pumping a ball that hangs inside rock still gets it swinging (%.1f blocks/s)" % top)
	check(m.world.get_cell(inside + Vector3i(1, 0, 0)) != Blocks.STONE or int(m.world.damage.get(inside + Vector3i(1, 0, 0), 0)) > 0,
		"and it chews into the rock around it")
	end(m)


func test_workshop_categories() -> void:
	## The Workshop and the Pack share one category list: the HUD's pockets
	## (Tools, Blocks, Gizmos) plus Gear, each item's taken from its pocket.
	var items := ClassDefs.shop_in_order()
	var mm_only := ClassDefs.SHOP.filter(func(it: Dictionary) -> bool: return bool(it.get("menagerie", false))).size()
	check(items.size() == ClassDefs.SHOP.size() - mm_only, "every item is still for sale (%d)" % items.size())
	check(ClassDefs.shop_in_order(true).size() == ClassDefs.SHOP.size() and mm_only == 3 + ClassDefs.UPGRADES.size(),
		"the Mechanical Menagerie adds its three sentries and the tool upgrades to the workshop")
	check(ClassDefs.SHOP_CATS == ["tools", "blocks", "gizmos", "gear", "upgrades", "sandbox"], "the categories: Tools, Blocks, Gizmos, Gear, Upgrades (and Free Build's Sandbox)")
	var seen: Array[String] = []
	for item: Dictionary in items:
		var cat := ClassDefs.category(String(item["id"]))
		if seen.is_empty() or seen[-1] != cat:
			seen.append(cat)
	check(seen == ["blocks", "gizmos", "gear"], "each category once, in order (%s)" % str(seen))
	check(not ClassDefs.SHOP.any(func(it: Dictionary) -> bool: return it.has("cat")), "the shop table has no categories of its own")
	for item: Dictionary in ClassDefs.SHOP:
		var id := String(item["id"])
		if item["kind"] == "gear":
			check(ClassDefs.category(id) == "gear", "%s (gear) is under Gear" % item["name"])
		elif item["kind"] == "upgrade":
			check(ClassDefs.category(id) == "upgrades", "%s (an upgrade) is under Upgrades" % item["name"])
		else:
			check(ClassDefs.category(id) == PlayerController.role_of(id) and PlayerController.pocket_of(id) >= 0,
				"%s is under its pocket, %s" % [item["name"], ClassDefs.category(id)])
	for id: String in ["wallspring", "impulse", "teleporter", "ladder", "spring", "trap", "tnt", "dynamite", "sticky", "pitfall", "decoy", "windup", "squeaker", "stash", "cannon"]:
		check(ClassDefs.category(id) == "gizmos", "%s is a Gizmo" % id)
	for id: String in ["ice", "teamblock", "gate"]:
		check(ClassDefs.category(id) == "blocks", "%s is under Blocks" % id)
	# the chips: Tools hides where no tool is sold
	check(Hud.shop_pages(items) == ["all", "blocks", "gizmos", "gear"], "no tool or upgrade for sale: no Tools or Upgrades chip (%s)" % str(Hud.shop_pages(items)))
	check(Hud.shop_pages(items + [{"id": "wrench"}]) == ["all", "tools", "blocks", "gizmos", "gear"], "a mode selling a tool shows Tools first")
	check(Hud.shop_pages(ClassDefs.shop_in_order(true)).has("upgrades"), "the Menagerie, which sells tool upgrades, shows Upgrades")
	check(Hud.PACK_CATS == ["tools", "blocks", "gizmos"], "the Pack's chips: the same, less Gear")
	for c: String in Hud.PACK_CATS:
		check(ClassDefs.CAT_NAMES[c] == PlayerController.POCKET_NAME[c], "the %s chip is named like its pocket" % c)
	# where a bought thing goes
	check(PlayerController.destination("spring") == "-> [%s] Gizmos" % Inputs.key_name("pocket_4"), "the badge: %s" % PlayerController.destination("spring"))
	check(PlayerController.destination("ice") == "-> [%s] Blocks" % Inputs.key_name("pocket_3"), "the badge: %s" % PlayerController.destination("ice"))
	check(PlayerController.destination("jetpack") == "-> [%s] Gear" % Inputs.key_name("gear"), "the badge: %s" % PlayerController.destination("jetpack"))
	check(Inputs.key_name("pocket_4") != "4" or PlayerController.destination("spring") == "-> [4] Gizmos", "with the default keys: -> [4] Gizmos")


func test_squeak_pings_and_emotes() -> void:
	## Squeak Ping: a tap pings by priority (enemy in sight, trap, cheese,
	## raided base, escort, go), one pin per player, three in five seconds
	## then hoarse; Escort / Defend call a teammate bot. Emotes mid-match:
	## cancelled by movement, paws full = Cheer / Taunt only, a bonk mid-emote
	## flies x EMOTE_BONK_KNOCK. The wheel picks slices clockwise from the top.
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "digger", Vector3(0, 0, 0))
	var mate := arena_rat(m, 0, "scout", Vector3(-4, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, -6))
	run(m, 0.3)
	var eye := a.eye()
	# an enemy in front: Enemy Spotted, riding over them
	var q := m.pings.quick(a, eye, (foe.center() - eye).normalized())
	check(q["kind"] == "enemy" and int(q["follow"]) == foe.id, "a visible enemy on the crosshair: Enemy Spotted (%s)" % q["kind"])
	check(m.pings.send(a, q["kind"], q["pos"], q["follow"]) == "", "it goes up")
	var pins := m.markers.filter(func(mk: Dictionary) -> bool: return mk.has("ping"))
	check(pins.size() == 1 and int(pins[0]["owner"]) == a.id and float(pins[0]["ttl"]) == Config.PING_ENEMY_TIME, "one pin, %.0f s" % Config.PING_ENEMY_TIME)
	foe.position += Vector3(2, 0, 0)
	run(m, 0.2)
	pins = m.markers.filter(func(mk: Dictionary) -> bool: return mk.has("ping"))
	check(pins.size() == 1 and Vector3(pins[0]["pos"]).distance_to(foe.center() + Vector3(0, 1.4, 0)) < 0.3, "it tracks the enemy")
	# the floor: Dig / Go; with cheese, Need escort over yourself
	foe.position = Vector3(ARENA) + Vector3(8, 0, 8)
	var down := Vector3(0, -1, -1).normalized()
	check(m.pings.quick(a, eye, down)["kind"] == "go", "empty floor: Dig / Go here")
	a.carried = 1
	var esc := m.pings.quick(a, eye, down)
	check(esc["kind"] == "escort" and int(esc["follow"]) == a.id, "cheese in paw: Need escort")
	# an enemy trap on the floor
	var trap_cell := ARENA + Vector3i(0, 0, -2)
	m.world.set_block(trap_cell, ClassDefs.gadget_block("trap", 1, Vector3(0, 0, -1)))
	var to_trap := (Vector3(trap_cell) + Vector3(0.5, 0.25, 0.5) - eye).normalized()
	var tq := m.pings.quick(a, eye, to_trap)
	check(tq["kind"] == "trap", "an enemy trap: Trap! Watch out! (%s, hit %s)" % [tq["kind"], str(m.world.raycast(eye, to_trap, 64.0))])
	a.carried = 0
	# one pin a player: a new ping replaces it
	run(m, 0.2)
	m.pings.send(a, "go", eye + Vector3(0, 0, -4))
	pins = m.markers.filter(func(mk: Dictionary) -> bool: return mk.has("ping") and int(mk["owner"]) == a.id)
	check(pins.size() == 1 and pins[0]["ping"] == "go", "a new ping replaces your last pin")
	check(not pins[0].has("team") or int(pins[0]["team"]) == 0, "your team's")
	# anti-spam: 3 in 5 s, the 4th makes you hoarse
	var m2 := new_match()
	flat_arena(m2, ARENA, 9)
	var p := arena_rat(m2, 0, "digger")
	var said := []
	for i in Config.PING_MAX_BURST + 1:
		said.append(m2.pings.send(p, "go", p.eye() + Vector3(0, 0, -3)))
	check(said[0] == "" and said[Config.PING_MAX_BURST - 1] == "" and String(said[Config.PING_MAX_BURST]).begins_with("Too hoarse"), "three pings, then hoarse (%s)" % str(said))
	check(m2.pings.hoarse(p) and m2.pings.send(p, "go", p.eye()) != "", "hoarse for a while")
	run(m2, Config.PING_COOLDOWN_S + 0.1)
	check(not m2.pings.hoarse(p) and m2.pings.send(p, "go", p.eye()) == "", "then it passes (%.0f s)" % Config.PING_COOLDOWN_S)
	check(m2.pings.send(p, "squeak", p.eye()) == "" and m2.markers.filter(func(mk: Dictionary) -> bool: return mk.get("ping", "") == "squeak").is_empty(), "Squeak! is a salute, not a pin")
	run(m2, Config.PING_PIN_TIME + 0.2)
	check(m2.markers.filter(func(mk: Dictionary) -> bool: return mk.has("ping")).is_empty(), "pins fade after %.0f s" % Config.PING_PIN_TIME)
	end(m2)
	# bot hooks: Escort -> the nearest free teammate bot follows; Defend -> one heads home
	m.make_bot(mate)
	var bot: BotBrain = null
	for b in m.bots:
		if b.rat == mate:
			bot = b
	check(bot != null, "the teammate is a bot")
	if bot != null:
		run(m, Config.PING_WINDOW_S + 0.1)
		mate.carried = 0   # (a bot with cheese in paw takes it home instead)
		var sent := m.pings.send(a, "escort", a.center(), a.id)
		check(sent == "", "Escort sent (%s)" % sent)
		check(bot.errand == "escort" and bot.errand_rat == a.id and is_equal_approx(bot.errand_t, Config.BOT_ESCORT_TIME), "Escort: a teammate bot comes along for %.0f s (errand=%s t=%.1f carried=%d team=%d bots=%d)" % [Config.BOT_ESCORT_TIME, bot.errand, bot.errand_t, mate.carried, mate.team, m.bots.size()])
		bot._retarget()
		check(bot.mode == "defend" and bot.target.distance_to(a.position) < 4.0, "and stays close behind you")
		bot.errand_t = 0.0
		mate.carried = 0
		run(m, Config.PING_WINDOW_S + 0.1)
		mate.carried = 0
		m.pings.send(a, "defend", MapGenerator.base_center(0))
		check(bot.errand == "home", "Defend: a bot heads home")
		bot._retarget()
		check(bot.target.distance_to(MapGenerator.base_center(0)) < 7.0, "to the vault")
	# emotes mid-match
	a.stun = 0.0
	a.knock = 0.0
	check(m.emote(a, "dance") and a.emote_t > 0.0, "an emote mid-match")
	a.wish = Vector3(1, 0, 0)
	m.step(DT)
	check(a.emote_t == 0.0, "moving cancels it at once")
	a.wish = Vector3.ZERO
	a.carried = 1
	check(not m.emote(a, "dance") and m.emote(a, "cheer"), "paws full: only Cheer and Taunt")
	a.carried = 0
	a.emote_t = 0.0
	run(m, 0.5)
	var bonker := arena_rat(m, 1, "digger", Vector3(1.0, 0, 0))
	bonker.yaw = PI * 0.5
	run(m, 0.1)
	a.vel = Vector3.ZERO
	m.emote(a, "taunt")
	bonker.bonk_cd = 0.0
	check(m.try_bonk(bonker, a), "bonked mid-taunt")
	var fly := Vector2(a.vel.x, a.vel.z).length()
	a.emote_t = 0.0
	a.vel = Vector3.ZERO
	a.knock = 0.0
	bonker.bonk_cd = 0.0
	bonker.stun = 0.0
	m.try_bonk(bonker, a)
	var plain := Vector2(a.vel.x, a.vel.z).length()
	check(absf(fly / maxf(plain, 0.01) - Config.EMOTE_BONK_KNOCK) < 0.05, "knocked x%.2f further (%.2f vs %.2f)" % [Config.EMOTE_BONK_KNOCK, fly, plain])
	a.operating = 5
	check(not m.emote(a, "cheer"), "not while piloting a machine")
	a.operating = -1
	# the wheel: clockwise from the top, a dead zone in the middle
	check(CommsInput.slice_at(Vector2(0, -1), 6) == 0 and CommsInput.slice_at(Vector2(1, -0.2), 6) == 1
		and CommsInput.slice_at(Vector2(0, 1), 6) == 3 and CommsInput.slice_at(Vector2(-1, 0.3), 6) == 4, "slices go clockwise from the top")
	check(CommsInput.slice_at(Vector2(0.1, 0.1), 6) == -1, "inside the dead zone: nothing")
	check(Pings.WHEEL == ["build", "raid", "stash", "squeak", "defend", "escort"], "the six ping slices")
	check(PingView.pop_scale(0.0) == 0.0 and PingView.pop_scale(PingView.POP_S) > 1.0 and PingView.pop_scale(1.0) == 1.0, "pins pop in on a spring")
	var fake := FakeRemote.new()
	m.remote = fake
	m.pings.send(a, "build", eye)
	check(fake.acts.size() == 1 and fake.acts[0][0] == "ping" and fake.acts[0][1][0] == "build", "a player's ping goes to the server")
	m.remote = null
	end(m)


func test_ribbons() -> void:
	## Silly Ribbons: counted by the authority over the match, then one each,
	## by priority, to the top qualifier without a ribbon yet.
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "digger")
	var b := arena_rat(m, 0, "scout", Vector3(2, 0, 0))
	var c := arena_rat(m, 1, "builder", Vector3(-2, 0, 0))
	m.count(a, "squished", 3)
	m.count(b, "squished", 2)
	m.count(b, "cannon", 2)
	m.count(c, "air_mail", 2)   # (under 3: no Air Mail)
	m.count(c, "road", 12)
	var got := Ribbons.award(m.rats)
	check(got.get(a.id) == "pancake", "the most squished: PANCAKE")
	check(got.get(b.id) == "fodder", "one ribbon each: the runner-up gets the next it qualifies for")
	check(got.get(c.id) == "roadcrew" and not got.values().has("airmail"), "thresholds hold (ROAD CREW, no AIR MAIL)")
	m.count(a, "tunnel", 70)
	a.stats["banked"] = 1
	check(not Ribbons.qualifies("tunnel", a), "TUNNEL VISION needs nothing banked")
	check(Ribbons.LIST.size() == 11 and Ribbons.LIST[0][0] == "engineer" and Ribbons.LIST[1][0] == "pancake" and Ribbons.LIST[10][0] == "tunnel", "eleven ribbons, in priority order")
	check(Ribbons.blurb("pancake", a) == "Squished by the cat 3 times", "a line under each")
	# counted live
	var before := float(a.rib.get("air_s", 0.0))
	a.position.y += 4.0
	a.on_floor = false
	m.step(DT)
	check(float(a.rib.get("air_s", 0.0)) > before, "seconds in the air count")
	a.carried = 2
	m.drop_carried(a, 2, 0.5)
	check(float(a.rib.get("dropped", 0.0)) == 1.0, "dropping the cheese counts (once a drop)")
	# awarded when the match is won, and sent to players
	m.scores[0] = m.goal - 1
	a.carried = 0
	m.scores[0] = m.goal
	m._check_win(0)
	check(m.over and not m.ribbons.is_empty(), "handed out when the match ends")
	var packed := m.ribbons_packed()
	var copy := new_match()
	for r in m.rats:
		copy.spawn_rat(r.team, r.class_id, false, r.id)
	copy.apply_ribbons(packed)
	check(copy.ribbons == m.ribbons and Ribbons.blurb(String(copy.ribbons[a.id]), copy.rat_by_id(a.id)) == Ribbons.blurb(String(m.ribbons[a.id]), a), "players get the ribbons and their lines")
	end(copy)
	end(m)


func test_paper_stocks() -> void:
	## Paper Stocks: printed on the edges of the hat only - the hat's ink
	## outline and team colour stay as drawn, its middle keeps its colour,
	## the rat is untouched; unlocks by lifetime totals.
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(1, 11):
		for x in range(1, 11):
			img.set_pixel(x, y, Color(0.75, 0.65, 0.55))   # the hat's felt
	for i in range(1, 11):
		for e: Vector2i in [Vector2i(i, 1), Vector2i(i, 10), Vector2i(1, i), Vector2i(10, i)]:
			img.set_pixel(e.x, e.y, Color(0.05, 0.04, 0.03))   # its ink outline
	img.set_pixel(3, 2, Color(0.85, 0.2, 0.75))   # team magenta, on the edge
	var out := PaperStocks.edge(img, "blueprint", RatSprite.KEY_HUE_MIN, RatSprite.KEY_HUE_MAX, 2)
	check(out.get_pixel(3, 2).is_equal_approx(img.get_pixel(3, 2)), "the team colour stays")
	check(out.get_pixel(1, 5).is_equal_approx(img.get_pixel(1, 5)), "so does the ink outline")
	check(out.get_pixel(2, 5).r < img.get_pixel(2, 5).r - 0.3 and out.get_pixel(2, 5).b > out.get_pixel(2, 5).r, "the hat's edge takes the print (blueprint blue)")
	check(out.get_pixel(6, 6).is_equal_approx(img.get_pixel(6, 6)), "the middle of the hat keeps its own colour")
	check(PaperStocks.edge(img, "", 0.76, 0.9) == img, "plain kraft: the hat as drawn")
	check(Hats.trimmed("party", "") == Hats.image("party") and Hats.trimmed("party", "polka") != Hats.image("party"), "a stock trims the hat it's worn with")
	check(PaperStocks.LIST.size() == 9 and PaperStocks.UNLOCK.size() == 8, "eight stocks to unlock, plus plain")
	var path := Career.path
	Career.reset_for_tests(path)
	check(not PaperStocks.is_unlocked("corrugated") and PaperStocks.is_unlocked(""), "locked until earned")
	check(PaperStocks.requirement("goldfoil") == "500 cheese + 500 scrap" and PaperStocks.requirement("blueprint") == "500 blocks placed", "what each needs")
	var r := Rat.new()
	r.stats = {"placed": 600, "banked": 0}
	for i in 5:
		Career.record(r, false)
	check(PaperStocks.is_unlocked("corrugated") and PaperStocks.is_unlocked("blueprint"), "5 matches and 500 placed unlock theirs")
	Config.set_value("paper_stock", "goldfoil")
	check(PaperStocks.worn() == "", "a locked stock isn't worn")
	Config.set_value("paper_stock", "corrugated")
	check(PaperStocks.worn() == "corrugated", "an unlocked one is")
	Config.set_value("paper_stock", "")
	r.free()
	Career.reset_for_tests(path)
	# the decoy wears it too
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "saboteur")
	a.stock = "polka"
	a.hat = "tophat"
	var w := m.windup.spawn(0, a.id, a.class_id, a.display_name, a.position, Vector3(0, 0, -1))
	check(w.body.stock == "polka" and w.body.hat == "tophat", "a Wind-up Decoy wears its owner's hat and stock")
	check(m.windup.snapshot()[0].size() >= 10 and m.windup.snapshot()[0][9] == "polka", "online too")
	end(m)


func test_jit_hints_and_stamina_arc() -> void:
	## Just-in-time hints show only at their moment, count a use only while
	## they're up, retire for good after HINT_RETIRE_USES (kept in
	## career.cfg). The stamina arc hides when full and comes back when spent.
	var path := Career.path
	Career.reset_for_tests(path)
	var j := JitHints.new()
	check(not JitHints.retired(JitHints.WORKSHOP) and j.want(JitHints.WORKSHOP, true, 0.1), "a hint shows at its moment")
	check(not j.want(JitHints.WORKSHOP, false, 0.1) and not j.showing.has(JitHints.WORKSHOP), "and only then")
	j.used(JitHints.WORKSHOP)
	check(Career.hint_uses(JitHints.WORKSHOP) == 0, "doing it while the hint isn't up doesn't count")
	for i in Config.HINT_RETIRE_USES:
		j.want(JitHints.WORKSHOP, true, 0.1)
		j.used(JitHints.WORKSHOP)
	check(JitHints.retired(JitHints.WORKSHOP) and not j.want(JitHints.WORKSHOP, true, 0.1), "retired after %d uses" % Config.HINT_RETIRE_USES)
	check(not JitHints.retired(JitHints.PASS), "each hint retires on its own")
	Career._cfg = null   # (read back from the file)
	check(Career.hint_uses(JitHints.WORKSHOP) == Config.HINT_RETIRE_USES, "kept in career.cfg (hints_seen)")
	check(j.gear_changed("glider", 0.1), "new gear: the callout")
	check(not j.gear_changed("glider", JitHints.GEAR_CALLOUT_S), "for %.0f s" % JitHints.GEAR_CALLOUT_S)
	check(j.gear_changed("shield", 0.1), "and again for the next gear put on")
	Career.reset_for_tests(path)
	check(Hud.RECOMMENDED.size() == 4 and Hud.RECOMMENDED["scout"] == ["spring", "jetpack", "trap"]
		and Hud.RECOMMENDED["saboteur"] == ["dynamite", "windup", "impulse"], "a Recommended strip for each class")
	for cls: String in Hud.RECOMMENDED:
		for id: String in Hud.RECOMMENDED[cls]:
			check(not ClassDefs.shop_item(id).is_empty(), "%s's %s is sold" % [cls, id])
	check(Hud.first_sentence("Hold Space while falling to glide. Cheese makes dives steeper.") == "Hold Space while falling to glide.", "the footer's one sentence")
	check(Hud.first_sentence("Folded from a map. Tab opens it. More text.") == "Folded from a map. Tab opens it.", "a short flavour line keeps the next one")
	var arc := StaminaBar.new()
	arc.update(100.0, 100.0, false, 1.0)
	check(arc.alpha == 0.0, "full stamina: the bar is hidden")
	arc.update(60.0, 100.0, false, 0.1)
	check(arc.alpha == 1.0 and absf(arc.frac - 0.6) < 0.001, "spent: in at once, 60%")
	arc.update(100.0, 100.0, false, Config.STAMINA_FADE_S * 0.5)
	check(arc.alpha > 0.4 and arc.alpha < 0.6, "full again: fading over %.1f s (%.2f)" % [Config.STAMINA_FADE_S, arc.alpha])
	arc.update(100.0, 100.0, false, Config.STAMINA_FADE_S)
	check(arc.alpha == 0.0, "gone")
	arc.update(30.0, 100.0, true, 0.1)
	check(arc.boost, "pink on a mushroom boost")
	arc.free()


func test_bulldozer_turns() -> void:
	## A / D turn the bulldozer a quarter at a time; looking around doesn't.
	var setup := siege_setup("dozer")
	var m: Match = setup[0]
	var r: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	check(SiegeSystem.facing(mc) == Vector3i(1, 0, 0), "placed facing the way its owner looked (+X)")
	m.siege.aim(r, 0.0, 0.0)
	check(SiegeSystem.facing(mc) == Vector3i(1, 0, 0), "looking around doesn't turn it")
	m.siege.turn(r, 1)
	check(SiegeSystem.facing(mc) == Vector3i(0, 0, 1), "a right turn: +X becomes +Z")
	m.siege.turn(r, 1)
	m.siege.turn(r, 1)
	check(SiegeSystem.facing(mc) == Vector3i(0, 0, -1), "two more: facing -Z")
	m.siege.turn(r, -1)
	check(SiegeSystem.facing(mc) == Vector3i(-1, 0, 0), "a left turn: -Z becomes -X")
	# rams the way it now faces
	var old_ahead := ARENA + SiegeSystem.facing(mc)
	m.siege.turn(r, -1)
	var ahead := ARENA + SiegeSystem.facing(mc)
	check(SiegeSystem.facing(mc) == Vector3i(0, 0, 1), "another left: +Z")
	m.world.set_block(ahead, Blocks.DIRT)
	m.world.set_block(old_ahead, Blocks.DIRT)
	m.siege.fire(r)
	check(m.world.get_cell(ahead) == Blocks.AIR or m.world.damage.has(ahead), "the blade hits what's in front after turning")
	check(m.world.get_cell(old_ahead) == Blocks.DIRT and not m.world.damage.has(old_ahead), "and not where it used to face")
	# the pilot's A / D, through the real controls
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	ctl.yaw = mc.yaw   # (taking the controls lines the view up behind the machine)
	var before := SiegeSystem.facing(mc)
	Input.action_press("move_right")
	ctl._physics_process(DT)
	Input.action_release("move_right")
	ctl._physics_process(DT)
	check(SiegeSystem.facing(mc) != before, "D at the controls turns it (%s -> %s)" % [str(before), str(SiegeSystem.facing(mc))])
	var fwd := Vector3(-sin(ctl.yaw), 0, -cos(ctl.yaw))
	check(Vector3(SiegeSystem.facing(mc)).dot(fwd) > 0.9, "and the view swings round behind the blade")
	remove_child(ctl)
	ctl.free()
	# a player online asks the server
	var ns := NetServer.new()
	ns.m = m
	ns.seats[12] = r
	ns.ac.log_violations = false
	before = SiegeSystem.facing(mc)
	ns.on_act(12, "turn_machine", [-1])
	check(SiegeSystem.facing(mc) != before, "online, the server turns it on request")
	ns.on_act(12, "turn_machine", ["left"])
	ns.free()
	# other machines still aim with the view
	end(m)
	setup = siege_setup("cannon")
	m = setup[0]
	r = setup[1]
	mc = setup[2]
	m.siege.aim(r, 1.0, 0.3)
	check(absf(mc.yaw - 1.0) < 0.001, "a cannon still turns with the view")
	end(m)


class HeldCatcher:
	## Stands in for a NetClient: records what Net hands over.
	var got: Array = []
	func on_events(p: Variant) -> void: got.append(["events", p])
	func on_kick(p: Variant) -> void: got.append(["kick", p])
	func on_private(p: Variant) -> void: got.append(["private", p])
	func on_notice(p: Variant) -> void: got.append(["notice", p])


func test_held_until_ready() -> void:
	## What the server sends after a welcome (block changes, corrections,
	## inventory) is held until the new session is up, then handed over in
	## order. Before, it was lost while the map downloaded, or went to the
	## previous round's session: players' maps missed changes, and a lost
	## correction made the server ignore their movement.
	Net.close()
	Net._s_welcome({"rat": 1, "ws": 41, "parts": 1, "bytes": 10})
	Net._s_events(var_to_bytes({"b": PackedInt32Array([1, 2, 3, 4]), "n": 1}))
	Net._s_kick({"k": 77})
	Net._s_snap(var_to_bytes({"t": 1.0}))
	Net._s_private({"scrap": 9})
	Net._s_events(var_to_bytes({"n": 2}))
	Net._s_notice("Too far")
	check(Net._held.size() == 5, "everything after the welcome is held, except snapshots (the welcome has its own) (%d)" % Net._held.size())
	var c := HeldCatcher.new()
	Net.release_held(c)
	var kinds: Array = []
	for g: Array in c.got:
		kinds.append(g[0])
	check(kinds == ["events", "kick", "private", "events", "notice"], "handed to the new session in the order it came (%s)" % str(kinds))
	check(int(c.got[1][1]["k"]) == 77 and int(c.got[3][1]["n"]) == 2, "with what it said")
	Net._s_events(var_to_bytes({"n": 3}))
	check(Net._held.is_empty() and c.got.size() == 5, "after that, nothing is held")
	Net._s_welcome({"rat": 1, "ws": 42, "parts": 1, "bytes": 10})
	Net._s_kick({"k": 78})
	Net.close()
	check(Net._held.is_empty() and not Net._holding, "leaving drops anything still held")


func test_unstick_nearest() -> void:
	## A block appearing inside a rat (someone built there) moves it to the
	## nearest free spot, not up through whatever is above to open sky.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	# a one-block-high tunnel along X under 12 blocks of rock
	for dx in range(-4, 5):
		for dz in range(-2, 3):
			for dy in range(0, 12):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)
	for dx in range(-4, 5):
		m.world.set_block(ARENA + Vector3i(dx, 0, 0), Blocks.AIR)
	var r := arena_rat(m, 0, "digger")
	check(not r.blocked(), "the rat fits in the tunnel")
	m.world.set_block(ARENA, Blocks.DIRT)   # built right where it stands
	r.unstick()
	check(not r.blocked() and absf(r.position.y - ARENA.y) < 0.01 and absf(r.position.x - (ARENA.x + 0.5)) <= 1.3,
		"in a tunnel it steps aside along the tunnel (now at %s)" % str(r.position - Vector3(ARENA)))
	# out in the open: up onto the new block
	var o := ARENA + Vector3i(0, 12, 0)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(0, 4):
				m.world.set_block(o + Vector3i(dx, dy, dz), Blocks.AIR)
	r.position = Vector3(o) + Vector3(0.5, 0, 0.5)
	m.world.set_block(o, Blocks.DIRT)
	r.unstick()
	var moved := r.position.distance_to(Vector3(o) + Vector3(0.5, 0, 0.5))
	check(not r.blocked() and moved <= 1.01, "in the open it steps just out of the block, aside or onto it (%.2f blocks)" % moved)
	# boxed in completely: the old way out, straight up to the first free spot
	r.position = Vector3(ARENA) + Vector3(2.5, 0, 0.5)
	for dx in range(-4, 5):
		m.world.set_block(ARENA + Vector3i(dx, 0, 0), Blocks.STONE)
	r.unstick()
	check(not r.blocked() and r.position.y >= ARENA.y + 12.0, "sealed in rock, it still gets out (up to y+%.0f)" % (r.position.y - ARENA.y))
	# on a server: a player's game stepping out the same way is legal; anywhere else is not
	for dx in range(-4, 5):
		m.world.set_block(ARENA + Vector3i(dx, 0, 0), Blocks.AIR)
	var ns := NetServer.new()
	ns.m = m
	ns.ac.log_violations = false
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.vel = Vector3.ZERO
	r.net_peer = 12
	ns.seats[12] = r
	ns.ac.reset(12, r)
	r.net_pre = Match.net_state(r)
	m.world.set_block(ARENA, Blocks.DIRT)   # built where the server last had it
	var inside := r.position
	r.unstick()
	var out := r.position
	r.position = inside
	var kick0 := r.net_kick
	ns._last_input[12] = Time.get_ticks_msec() - 50
	ns.on_input(12, {"k": r.net_kick, "p": out, "v": Vector3.ZERO, "y": 0.0, "f": 1, "s": r.stamina})
	check(r.net_kick == kick0 and r.position.distance_to(out) < 0.01 and ns.ac.strikes(12) == 0.0,
		"its game stepping it out to the server's own way out is accepted, no strike (%.1f)" % ns.ac.strikes(12))
	r.position = inside   # (buried again)
	r.net_pre = Match.net_state(r)
	ns._last_input[12] = Time.get_ticks_msec() - 50
	ns.on_input(12, {"k": r.net_kick, "p": inside + Vector3(0, 12.0, 0), "v": Vector3.ZERO, "y": 0.0, "f": 1, "s": r.stamina})
	check(r.net_kick == kick0 + 1 and not r.blocked() and r.position.y < ARENA.y + 2.0,
		"but popping up through the rock to open sky is refused: put back in the tunnel (at y+%.1f)" % (r.position.y - ARENA.y))
	ns.free()
	end(m)


func test_map_in_parts() -> void:
	## Joining: the map follows the welcome in parts, is put back together,
	## and parts from an older welcome (a new round started) are ignored.
	var world := {"d": PackedByteArray(), "m": {}, "g": {}}
	var big := PackedByteArray()
	big.resize(130000)
	for i in big.size():
		big[i] = (i * 7) % 251
	world["d"] = big
	var bytes := var_to_bytes(world)
	var parts: Array[PackedByteArray] = []
	for at in range(0, bytes.size(), Net.WORLD_PART):
		parts.append(bytes.slice(at, at + Net.WORLD_PART))
	check(parts.size() == 3, "a 130 KB map goes in 3 parts (%d)" % parts.size())
	var got: Array = []
	var on_join := func(info: Dictionary) -> void: got.append(info)
	Net.joined.connect(on_join)
	Net._s_welcome({"rat": 4, "ws": 7, "parts": parts.size(), "bytes": bytes.size()})
	check(got.is_empty() and Net.join_progress() == 0.0, "the welcome alone doesn't start the game")
	Net._s_world(7, 0, parts[0])
	Net._s_world(6, 1, PackedByteArray([1, 2, 3]))   # left over from the previous round
	Net._s_world(7, 2, parts[2])                      # out of order: ignored
	check(got.is_empty() and is_equal_approx(Net.join_progress(), 1.0 / 3.0), "stray and out-of-order parts are ignored")
	Net._s_world(7, 1, parts[1])
	Net._s_world(7, 2, parts[2])
	check(got.size() == 1 and int(got[0]["rat"]) == 4, "the last part starts the game")
	check(got.size() == 1 and got[0]["world"] is Dictionary and (got[0]["world"]["d"] as PackedByteArray) == big, "with the map exactly as sent")
	check(got.size() == 1 and not got[0].has("parts"), "and no joining bookkeeping left in the welcome")
	check(Net.join_progress() < 0.0, "nothing more to wait for")
	# a lying welcome is refused
	Net._s_welcome({"ws": 8, "parts": 1, "bytes": Net.WORLD_MAX + 1})
	check(Net.join_progress() < 0.0, "a welcome promising a huge map is refused")
	# a damaged map: the client gives up cleanly
	var failed: Array = []
	var on_fail := func(r: String) -> void: failed.append(r)
	Net.join_failed.connect(on_fail)
	Net._s_welcome({"ws": 9, "parts": 1, "bytes": 100})
	Net._s_world(9, 0, PackedByteArray([1, 2, 3]))
	check(got.size() == 1 and failed.size() == 1, "a damaged map fails the join instead of starting")
	Net.join_failed.disconnect(on_fail)
	Net.joined.disconnect(on_join)
	# addresses
	check(Net.is_ws_url("wss://bw.example.org/play") and Net.is_ws_url(" WS://1.2.3.4:9000") and not Net.is_ws_url("1.2.3.4:24565"),
		"ws:// and wss:// addresses are recognised")
	Net.close()
	check(Net.ws_url_for("bw.example.org", 24565) == "wss://bw.example.org:24565" and Net.ws_url_for("127.0.0.1", 9) == "ws://127.0.0.1:9"
		and Net.ws_url_for("2001:db8::1", 9) == "wss://[2001:db8::1]:9", "a bare address becomes wss:// (ws:// to this machine) where only WebSocket exists")


func test_gamepad_input() -> void:
	## Everything you do in a match has a controller button, prompts name the
	## controller's buttons once you use it, and the sticks drive the rat.
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "look_left", "look_right", "look_up", "look_down",
			"jump", "dash", "descend", "interact", "tool_config", "dig", "place", "pocket_next", "pocket_prev",
			"quick_ability_1", "quick_ability_2", "pocket_flip_prev", "pocket_flip_next", "comms_ping", "drop_cheese", "camera_toggle", "pause", "workshop"]:
		var has_pad := false
		for e in InputMap.action_get_events(action):
			has_pad = has_pad or e is InputEventJoypadButton or e is InputEventJoypadMotion
		check(has_pad, "%s is on the controller" % action)
	var ok_a := false
	var ok_b := false
	for e in InputMap.action_get_events("ui_accept"):
		ok_a = ok_a or (e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A)
	for e in InputMap.action_get_events("ui_cancel"):
		ok_b = ok_b or (e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_B)
	check(ok_a and ok_b, "menus: A confirms, B goes back")
	# prompts follow whatever was touched last (the "Automatic" setting)
	var was_pad := Inputs.using_pad
	var was_icons: Variant = Config.get_value("prompt_icons")
	Config.set_value("prompt_icons", "auto")
	Inputs.set_controller_prompts(false)
	Inputs.release_prompts()
	var modes: Array[String] = []
	var on_mode := func(mode: String) -> void: modes.append(mode)
	Inputs.input_glyph_mode_changed.connect(on_mode)
	Inputs._input(_pad_button(JOY_BUTTON_A))
	check(Inputs.using_pad and Inputs.key_name("jump") == "A" and Inputs.key_name("dig") == "RT", "a controller button swaps every prompt to its buttons")
	check(modes == ["xbox"] and Inputs.glyph_mode() == "xbox", "and says so: input_glyph_mode_changed(\"xbox\") (%s)" % str(modes))
	Inputs._input(_pad_button(JOY_BUTTON_A, false))
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.physical_keycode = KEY_W
	key.pressed = true
	Inputs._input(key)
	check(not Inputs.using_pad and Inputs.key_name("jump") == OS.get_keycode_string(KEY_SPACE) and modes.back() == "kbm", "a key swaps them back to keys")
	Inputs._input(_pad_axis(JOY_AXIS_LEFT_X, 0.1))
	check(not Inputs.using_pad, "a stick barely off centre (drift) doesn't")
	Inputs._input(_pad_axis(JOY_AXIS_LEFT_X, 0.6))
	check(Inputs.using_pad, "a stick pushed past the deadzone does")
	Inputs._input(_pad_axis(JOY_AXIS_LEFT_X, 0.0))
	Config.set_value("prompt_icons", "keyboard")
	Inputs.apply_prompt_setting()
	Inputs._input(_pad_button(JOY_BUTTON_A))
	check(not Inputs.using_pad, "Button prompts: Always keyboard keys stays on keys")
	Inputs._input(_pad_button(JOY_BUTTON_A, false))
	Inputs.input_glyph_mode_changed.disconnect(on_mode)
	Config.set_value("prompt_icons", was_icons)
	Inputs.set_controller_prompts(was_pad)
	# the sticks drive a real rat
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "digger")
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	ctl.yaw = 0.0
	_feed(_pad_axis(JOY_AXIS_LEFT_Y, -1.0))
	ctl._physics_process(DT)
	check(r.wish.dot(Vector3(0, 0, -1)) > 0.9, "left stick forward walks forward (%s)" % str(r.wish))
	_feed(_pad_axis(JOY_AXIS_LEFT_Y, 0.0))
	_feed(_pad_axis(JOY_AXIS_LEFT_X, 0.5))
	ctl._physics_process(DT)
	check(r.wish.length() > 0.2 and r.wish.length() < 0.8 and r.wish.x > 0.0, "half a tilt walks slower (%.2f)" % r.wish.length())
	_feed(_pad_axis(JOY_AXIS_LEFT_X, 0.0))
	_feed(_pad_axis(JOY_AXIS_RIGHT_X, 1.0))
	ctl._process(0.5)
	check(ctl.yaw < -0.5, "right stick turns the camera (%.2f)" % ctl.yaw)
	_feed(_pad_axis(JOY_AXIS_RIGHT_X, 0.0))
	var y0 := ctl.yaw
	ctl._process(0.5)
	check(ctl.yaw == y0, "and stops when let go")
	# B: dash on the ground, climb down on a ladder
	r.dash_pressed = false
	r.on_ladder = true
	ctl._unhandled_input(_pad_button(JOY_BUTTON_B))
	check(not r.dash_pressed, "on a ladder B climbs down instead of dashing")
	r.on_ladder = false
	ctl._unhandled_input(_pad_button(JOY_BUTTON_B))
	check(r.dash_pressed, "on the ground B dashes")
	# the pockets on a controller: LB / RB step through the four, the D-pad flips and fires
	ctl.default_layout()
	ctl.pick_pocket(0)
	ctl._unhandled_input(_pad_button(JOY_BUTTON_RIGHT_SHOULDER))
	check(ctl.sel == 1, "RB: the next pocket")
	ctl._unhandled_input(_pad_button(JOY_BUTTON_LEFT_SHOULDER))
	ctl._unhandled_input(_pad_button(JOY_BUTTON_LEFT_SHOULDER))
	check(ctl.sel == 3, "LB past pocket 1 wraps round to pocket 4")
	ctl._unhandled_input(_pad_button(JOY_BUTTON_RIGHT_SHOULDER))
	check(ctl.sel == 0, "RB past pocket 4 wraps round to pocket 1")
	r.mats["stone"] = 5
	ctl.pick_pocket(2)
	var held := ctl.current()
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_RIGHT))
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_RIGHT, false))
	check(ctl.sel == 2 and ctl.current() != held and ctl.pocket_items(2).has(ctl.current()), "D-pad Right flips the pocket to its next item (%s -> %s)" % [held, ctl.current()])
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_LEFT))
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_LEFT, false))
	check(ctl.current() == held, "D-pad Left flips it back")
	var scout := arena_rat(m, 0, "scout", Vector3(2, 0, 0))
	ctl.rat = scout
	scout.ability_cd[1] = 0.0
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_DOWN))
	ctl._unhandled_input(_pad_button(JOY_BUTTON_DPAD_DOWN, false))
	check(float(scout.ability_cd[1]) > 0.0 and ctl.sel == 2, "D-pad Down fires Class Ability 2 (the Scout's Beacon) without changing the hand")
	ctl.rat = r
	# X: a machine only claims it when the crosshair is right on one, within reach
	r.gear = "shield"
	ctl.aim = {}
	check(ctl.pad_x_uses_gear(), "X with nothing aimed at: the gear")
	var near := Vector3i(floori(r.position.x), floori(r.position.y), floori(r.position.z) - 2)
	ctl.aim = {"id": Blocks.CANNON, "cell": near}
	check(not ctl.pad_x_uses_gear(), "X with the crosshair on a cannon 2 blocks off: the cannon")
	ctl.aim = {"id": Blocks.CANNON, "cell": near + Vector3i(0, 0, -6)}
	check(ctl.pad_x_uses_gear(), "a cannon past %.1f blocks: still the gear" % Config.X_MACHINE_REACH)
	ctl.aim = {}
	r.gear = ""
	# a blueprint is turned from the C menu
	var bp := Blueprint.new()
	bp.size = Vector3i(3, 1, 1)
	for x in 3:
		bp.cells.append({"o": Vector3i(x, 0, 0), "id": Blocks.STONE, "mask": null})
	ctl.blueprint = bp
	ctl.blueprint_turn("rotate")
	check(ctl.blueprint.size == Vector3i(1, 1, 3), "the C menu turns a blueprint")
	remove_child(ctl)
	ctl.free()
	end(m)


func test_results_stats_and_emotes() -> void:
	## The results screen's tallies: what each rat did over the match, counted
	## by the authority; emotes once it's over; and what each screen offers.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var a := arena_rat(m, 0, "digger")
	var b := arena_rat(m, 1, "scout", Vector3(1.0, 0, 0))
	# digging: blocks broken, cheese mined, scrap earned
	var dirt := ARENA + Vector3i(0, 0, -2)
	m.world.set_block(dirt, Blocks.DIRT)
	var cheese := ARENA + Vector3i(-1, 0, -2)
	m.world.set_block(cheese, Blocks.CHEESE)
	var scrap := ARENA + Vector3i(1, 0, -2)
	m.world.set_block(scrap, Blocks.SCRAP)
	var scrap0 := a.scrap
	for c: Vector3i in [dirt, cheese, scrap]:
		var n := 0
		while m.world.get_cell(c) != Blocks.AIR and n < 40:
			a.dig_cd = 0.0
			m.try_dig(a, c)
			n += 1
	check(int(a.stats.get("blocks", 0)) >= 3, "blocks broken counted (%d)" % int(a.stats.get("blocks", 0)))
	check(int(a.stats.get("mined", 0)) == 1, "cheese mined counted")
	check(int(a.stats.get("scrap", 0)) > 0 and int(a.stats["scrap"]) == a.scrap - scrap0, "scrap earned counted (%d)" % int(a.stats.get("scrap", 0)))
	# bonks: one landed, one taken; the dropped cheese picked up by the other team is stolen
	b.carried = 1
	a.bonk_cd = 0.0
	check(m.try_bonk(a, b), "bonk")
	check(int(a.stats.get("bonks", 0)) == 1 and int(b.stats.get("bonked", 0)) == 1, "bonks landed and times bonked")
	check(m.pickups.size() >= 1 and m.pickups[-1].from_team == 1, "the dropped cheese remembers whose it was")
	var p: Match.Pickup = m.pickups[-1]
	p.lock_t = 0.0
	p.pos = a.center()
	p.vel = Vector3.ZERO
	var before := a.carried
	m._step_pickups(DT)
	check(a.carried == before + 1 and int(a.stats.get("stolen", 0)) == 1, "picking up the other team's dropped cheese is a steal")
	# your own team's dropped cheese is not
	var mate := arena_rat(m, 0, "builder", Vector3(-1.0, 0, 0))
	var own := m.spawn_pickup("cheese", mate.center(), Vector3.ZERO)
	own.from_team = 0
	m._step_pickups(DT)
	check(mate.carried == 1 and int(mate.stats.get("stolen", 0)) == 0, "a teammate's dropped cheese isn't stolen")
	# a vault raid is a steal too
	m.scores[1] = 2
	var thief := arena_rat(m, 0, "scout")
	thief.position = MapGenerator.spawn_point(1)
	for r in m.rats:
		if r.team == 1:
			r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)   # no defender home
	for i in int(Config.RAID_TIME / DT) + 5:
		m._check_raid(thief, DT)
	check(int(thief.stats.get("stolen", 0)) == 1, "a vault raid counts as stolen")
	# banking
	a.carried = 2
	m._deposit(a)
	check(int(a.stats.get("banked", 0)) == 2, "cheese banked counted")
	# traps and TNT
	a.gadgets = {"trap": 2, "tnt": 1, "ladder": 1}
	check(m.try_place_gadget(a, ARENA + Vector3i(0, 0, 2), "trap") == "", "place a trap")
	check(m.try_place_gadget(a, ARENA + Vector3i(0, 0, 3), "ladder") == "", "place a ladder")
	check(int(a.stats.get("traps", 0)) == 1, "traps placed (ladders aren't traps)")
	var t := ARENA + Vector3i(3, 0, 3)
	check(m.try_place_gadget(a, t, "tnt") == "", "place TNT")
	m.light_tnt(t, 0.05)
	for i in 10:
		m._step_tnt(DT)
	check(int(a.stats.get("tnt", 0)) == 1, "TNT set off counted for the rat who placed it")
	# the network form
	var packed := m.stats_packed()
	var copy := new_match()
	for r in m.rats:
		copy.spawn_rat(r.team, r.class_id, true, r.id)
	copy.apply_stats(packed)
	var same := true
	for r in m.rats:
		for k: String in Match.STATS:
			same = same and int(copy.rat_by_id(r.id).stats.get(k, 0)) == int(r.stats.get(k, 0))
	check(same, "the tallies survive the trip to a player's game")
	end(copy)
	# emotes: mid-match too (UX Phase 3; see test_squeak_pings_and_emotes), only real ones
	a.stun = 0.0
	a.knock = 0.0
	a.carried = 0
	check(m.emote(a, "cheer") and a.emote_t > 0.0, "emotes mid-match")
	m.emote(a, "stop")
	check(a.emote_t == 0.0, "and \"stop\" ends one early")
	m.over = true
	m.winner = 0
	check(not m.emote(a, "moonwalk"), "only the known emotes")
	check(m.emote(a, "cheer") and a.emote == "cheer" and a.emote_t > 0.0, "W: cheer")
	check(not m.emote(a, "cheer"), "held down, it plays to the end rather than restarting")
	check(m.emote(a, "flop") and a.emote == "flop", "another emote cuts in")
	var fake := FakeRemote.new()
	m.remote = fake
	m.emote(a, "dance")
	check(fake.acts.size() == 1 and fake.acts[0] == ["emote", ["dance"]], "a player's emote goes to the server")
	m.remote = null
	# bots join in
	m.make_bot(b)
	var bot_emoted := false
	for i in 600:
		m.step(DT)
		if b.emote_t > 0.0:
			bot_emoted = true
			break
	check(bot_emoted, "bots emote on the results screen (%s)" % b.emote)
	# input -> emote
	var ev := InputEventAction.new()
	ev.pressed = true
	var want := {"move_forward": "cheer", "move_left": "dance", "move_right": "taunt", "move_back": "flop", "jump": "flip", "dig": ""}
	var all_ok := true
	for action: String in want:
		ev.action = action
		all_ok = all_ok and ResultsScreen.emote_for(ev) == want[action]
	check(all_ok, "W A D S and Space pick the five emotes; other keys don't")
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	var pad_y := InputEventJoypadButton.new()
	pad_y.button_index = JOY_BUTTON_Y
	pad_y.pressed = true
	check(ResultsScreen.emote_for(pad_a) == "" and ResultsScreen.emote_for(pad_y) == "flip", "on a gamepad A presses buttons and Y flips")
	# leaders, MVP and who gets which buttons
	check(ResultsScreen.mvp(m.rats, 0) == a, "the MVP is the winners' standout")
	check(int(ResultsScreen.leaders(m.rats)["banked"]) == 2, "the top value per tally is picked out")
	var rs := ResultsScreen.new()
	rs.m = m
	rs.me = a
	add_child(rs)
	check(rs.host_role() == "offline" and rs.first_button().text.begins_with("Play again"), "offline: Play again")
	rs.free()
	m.networked = true
	rs = ResultsScreen.new()
	rs.m = m
	rs.me = a
	add_child(rs)
	var texts := []
	for btn in rs.find_children("*", "Button", true, false):
		texts.append((btn as Button).text)
	check(rs.host_role() == "host" and texts.has("Next game (new map)") and texts.has("Back to the lobby"), "the host: Next game, Back to the lobby (%s)" % str(texts))
	rs.free()
	m.replica = true
	m.next_in = 7.2
	rs = ResultsScreen.new()
	rs.m = m
	rs.me = a
	add_child(rs)
	check(rs.host_role() == "client" and rs.status_text() == "Next round in 8 s" and rs.first_button().text.begins_with("Leave"),
		"a player on someone's server: the countdown and Leave (%s)" % rs.status_text())
	m.next_in = -1.0
	check(rs.status_text().contains("Waiting for the host"), "on a friend's game: waiting for the host")
	rs.free()
	m.replica = false
	m.networked = false
	# the playground counts nothing
	var lob := new_match({"mode": "lobby"})
	var l1 := lob.spawn_rat(0, "digger", false)
	lob.tally(l1, "bonks")
	check(l1.stats.is_empty(), "the lobby playground keeps no tallies")
	end(lob)
	end(m)


class FakeRemote:
	var acts := []
	func act(method: String, args: Array) -> String:
		acts.append([method, args])
		return ""


func test_smooth_graphics() -> void:
	## The Graphics levels: Smooth is the default; Smooth and Potato swap the
	## terrain and model shaders for the cheap ones (live); the terrain mesh
	## carries real, outward normals (what keeps shadows free of acne).
	var m := new_match({"team_size": 1})
	var k := Vector3i(0, MapGenerator.GROUND / VoxelWorld.CHUNK, 0)
	var surfaces := ChunkMesher.build_arrays(m.world, k)
	var ok := not surfaces.is_empty()
	var ups := 0
	for surf: Array in surfaces:
		ok = ok and surf.size() > 4 and (surf[4] as PackedVector3Array).size() == (surf[0] as PackedVector3Array).size()
		for n: Vector3 in surf[4]:
			ok = ok and is_equal_approx(n.length(), 1.0) and (absf(n.x) == 1.0 or absf(n.y) == 1.0 or absf(n.z) == 1.0)
			if n.y > 0.99:
				ups += 1
	check(ok and ups > 0, "chunk meshes carry one axis-aligned unit normal per vertex (%d facing up)" % ups)
	var top := PackedVector3Array()
	var cols := PackedColorArray()
	ChunkMesher._face(top, cols, Vector3.ZERO, Vector3.ONE, 2, Color.WHITE)
	check(ChunkMesher.face_normals(top)[0].is_equal_approx(Vector3.UP), "a top face's normal points up (outward)")
	var was: Variant = Config.get_value("graphics")
	check(String(Config.DEFAULTS["graphics"]) == "lite", "Papercraft Lite is the default Graphics level")
	Config.set_value("graphics", "medium")
	check(Graphics.look() == "smooth" and Graphics.profile()["eye_lights"] == 4, "Smooth: the cheap shaders")
	m.world.set_look("smooth")
	PaperKit.set_look("smooth")
	var card := PaperKit.mat(Color(0.3, 0.5, 0.7))
	check(m.world.terrain_material().shader == VoxelWorld.SMOOTH_SHADER and card.shader.code.contains("Smooth craft material"),
		"the terrain and the models use the smooth shaders")
	m.world.set_look("lite")
	PaperKit.set_look("lite")
	check(m.world.terrain_material().shader == VoxelWorld.LITE_SHADER and card.shader.code.contains("Papercraft Lite craft material")
		and m.world.terrain_material().get_shader_parameter("atlas") is Texture2DArray
		and (card.get_shader_parameter("atlas") as Texture2DArray).get_layers() == 28,
		"Papercraft Lite: the baked paper atlas (28 layers) on the terrain and the models")
	m.world.set_look("paper")
	PaperKit.set_look("paper")
	check(m.world.terrain_material().shader == VoxelWorld.TERRAIN_SHADER and card.shader.code.contains("Craft-table material"),
		"and switch back to the papercraft ones live (Papercraft)")
	Config.set_value("graphics", "low")
	check(Graphics.smooth() and int(Graphics.profile()["eye_lights"]) == 0 and not bool(Graphics.profile()["props"]),
		"Potato: smooth, no eye lights, no paper flowers")
	# corner shading and dug faces are baked into the mesh (UV2)
	var shaded := 0
	for surf: Array in ChunkMesher.build_arrays(m.world, k):
		if surf.size() > 5:
			for t: Vector2 in surf[5]:
				if t.x < 0.99:
					shaded += 1
	check(shaded > 0, "inside corners get baked corner shading (%d vertices)" % shaded)
	Config.set_value("graphics", was)
	PaperKit.set_look(Graphics.look())


func test_career_and_hat_unlocks() -> void:
	## Lifetime totals add up over finished matches (in their own file), and
	## hats unlock as the cheese and scrap add up.
	Career.reset_for_tests("user://test_career.cfg")
	check(Career.total("cheese") == 0 and Career.total("games") == 0, "a fresh career starts at zero")
	check(Hats.is_unlocked("") and Hats.is_unlocked("party") and not Hats.is_unlocked("tophat") and not Hats.is_unlocked("crown"),
		"the party hat is free; the rest are locked")
	var before: Variant = Config.get_value("hat")
	Config.set_value("hat", "crown")
	check(Hats.worn() == "", "a locked hat isn't worn even if it was picked")
	var r := Rat.new()
	r.stats = {"banked": 30, "scrap": 30, "machines": 4, "bonks": 2}
	var fresh := Career.record(r, true)
	check(Career.total("cheese") == 30 and Career.total("scrap") == 30 and Career.total("games") == 1 and Career.total("wins") == 1
		and Career.total("machines") == 4, "a finished match adds to the totals")
	check(fresh.has("tophat") and fresh.has("flower") and not fresh.has("chef"), "and unlocks the hats it reached (%s)" % [fresh])
	check(is_equal_approx(Hats.progress("chef"), 0.5) and Hats.requirement("wizard") == "400 cheese + 400 scrap", "progress and requirements read right")
	r.stats = {"banked": 0, "scrap": 0}
	Career.record(r, false)
	Career.reset_for_tests("user://test_career.cfg")   # (reload from the file)
	Career._cfg = null
	check(Career.total("games") == 0, "test totals are wiped on reset")
	r.stats = {"banked": 1000, "scrap": 1000}
	Career.record(r, false)
	Career._cfg = null   # (as if the game restarted)
	check(Career.total("cheese") == 1000 and Hats.is_unlocked("crown"), "totals persist across restarts; the crown at 1000 of each")
	Config.set_value("hat", "crown")
	check(Hats.worn() == "crown", "an unlocked hat is worn")
	Config.set_value("hat", before)
	r.free()
	Career.reset_for_tests("user://test_career.cfg")


func test_menagerie_decoys_bonks_pump_crumbs() -> void:
	## Decoys pull machines off course (a Cheese Decoy dazes, a Wind-up Decoy
	## blows up on them); a bonk shoves a machine back; one pump fewer to
	## burst; a machine carrying cheese leaves crumbs.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var r := m.spawn_rat(0, "scout", false)
	r.position = MapGenerator.base_center(0) + Vector3(0, 40, 0)
	var home := MapGenerator.base_center(0)
	var at := Vector3(home.x + 30, 0, home.z + 4)
	at.y = m.world.surface_y(int(at.x), int(at.z))
	var h := mm.spawn("hound", mm.nests.keys()[0])
	check(is_equal_approx(h.pumps_needed(), 2.0 + ceilf(40.0 / 25.0)), "one pump fewer to burst a Hound (%d)" % int(h.pumps_needed()))
	h.position = at
	h.unstick()
	# a Cheese Decoy nearby: it goes for it, bites in and is dazed
	var cell := Vector3i(int(at.x) + 6, int(at.y), int(at.z))
	while m.world.get_cell(cell) != Blocks.AIR:
		cell.y += 1
	m.world.set_block(cell, Blocks.DECOY_BLUE)
	check(m.decoys.has(cell), "a decoy on the map")
	var dazed := false
	for i in int(8.0 / DT):
		m.step(DT)
		if h.stun > 1.0 and not m.decoys.has(cell):
			dazed = true
			break
	check(dazed and m.world.get_cell(cell) == Blocks.AIR, "a machine goes for a Cheese Decoy, bites in and is left dazed")
	# a bonk shoves it back
	h.stun = 0.0
	r.position = h.position + Vector3(-1.0, 0, 0)
	r.bonk_cd = 0.0
	r.mm_grace = 0.0
	check(mm.bonk_auto(r, h) and h.vel.x > 3.0 and h.knock > 0.0, "a bonk shoves a machine back (%.1f)" % h.vel.x)
	check(not mm.bonk_auto(r, h), "with the bonk cooldown in between")
	# ...stuns it (it stands still), dents it and knocks its cheese loose
	var hp0 := h.hp
	var loose0 := m.pickups.filter(func(p: Match.Pickup) -> bool: return p.kind == "cheese").size()
	h.stun = 0.0
	h.cheese = 1
	h.vault_cheese = 1
	h.carrying = true
	r.position = h.position + Vector3(-1.0, 0, 0)
	r.bonk_cd = 0.0
	check(mm.bonk_auto(r, h), "bonk a machine carrying cheese")
	check(h.stun >= Config.MM_BONK_STUN - 0.01, "the bonk stuns it (%.1f s)" % h.stun)
	check(is_equal_approx(h.hp, hp0 - Config.MM_BONK_DAMAGE), "and does a little damage (%.0f -> %.0f)" % [hp0, h.hp])
	var loose := m.pickups.filter(func(p: Match.Pickup) -> bool: return p.kind == "cheese" and p.vault)
	check(h.cheese == 0 and not h.carrying and loose.size() == loose0 + 1, "its cheese drops (still the vault's)")
	var snap: Array = mm.snapshot()["a"]
	check(float((snap.filter(func(e: Array) -> bool: return int(e[0]) == h.uid)[0] as Array)[9]) > 0.5, "the daze travels to players' games")
	for i in int(0.6 / DT):
		m.step(DT)
	check(Vector2(h.wish.x, h.wish.z).length() < 0.01 and h.stun > 0.0, "dazed, it doesn't move on its own")
	for i in int(1.0 / DT):
		m.step(DT)
	check(h.stun <= 0.0, "and comes round after %.1f s" % Config.MM_BONK_STUN)
	for p: Match.Pickup in loose:
		m.pickups.erase(p)   # (out of the way of the crumb check)
	# a machine carrying cheese drops crumbs on its way
	var crumbs := [0]
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "crumb":
			crumbs[0] += 1)
	for i in int(1.0 / DT):
		m.step(DT)
	h.cheese = 1
	h.carrying = true
	for i in int(4.0 / DT):
		m.step(DT)
	check(crumbs[0] >= 2, "a machine carrying cheese leaves a crumb trail (%d crumbs)" % crumbs[0])
	h.cheese = 0
	h.carrying = false
	# a Wind-up Decoy: it chases it and the decoy goes off among them
	var w := m.windup.spawn(0, r.id, "scout", "Decoy", h.position + Vector3(3, 0.5, 0), Vector3(1, 0, 0))
	var gone := false
	for i in int(6.0 / DT):
		m.step(DT)
		if not m.windup.walkers.has(w):
			gone = true
			break
	check(gone and (not is_instance_valid(h) or not mm.autos.has(h) or h.hp < h.max_hp), "a machine catches a Wind-up Decoy - and it blows up on it")


func test_hats() -> void:
	## Hats: every one loads, sits on the head in every frame of every view,
	## takes the team colour, and is the player's own online.
	for id: String in Hats.LIST:
		check(id == "" or Hats.image(id) != null, "hat art for %s" % (id if id != "" else "(none)"))
	check(Hats.clean("crown") == "crown" and Hats.clean("jetpack") == "" and Hats.clean(42) == "", "only known hats are worn")
	RatSprite.clear_caches()
	var plain := RatSprite._frame("digger", 0, "idle", 0, "front")
	var crowned := RatSprite._frame("digger", 0, "idle", 0, "front", "crown")
	check(plain != null and crowned != null and plain.get_height() == RatSprite.CELL_H and plain.get_width() == RatSprite.CELL,
		"frames have room above for a hat (%d x %d)" % [plain.get_width() if plain else 0, plain.get_height() if plain else 0])
	var a := (plain as AtlasTexture).atlas.get_image().get_region(Rect2i((plain as AtlasTexture).region))
	var b := (crowned as AtlasTexture).atlas.get_image().get_region(Rect2i((crowned as AtlasTexture).region))
	var top_a := a.get_used_rect().position.y
	var top_b := b.get_used_rect().position.y
	check(top_a >= Hats.ROOM - 1 and top_b < top_a, "the crown sits on top of the head (top row %d -> %d)" % [top_a, top_b])
	# on every drawn frame: the hat is there, above the head, inside the frame
	var sheet := (load(RatSprite.sheet_path("scout", "side")) as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	var anchors := Hats.anchors_of(sheet, RatSprite.CELL)
	var inside := true
	for at: Vector2i in anchors:
		var p: Vector2i = anchors[at]
		inside = inside and p.x >= 4 and p.x < RatSprite.CELL - 4 and p.y + Hats.ROOM >= (Hats.image("wizard").get_height() - Hats.SINK)
	check(anchors.size() >= 20 and inside, "every scout frame has a head to put a hat on, with room for the tallest hat (%d frames)" % anchors.size())
	# team colours: the party hat's magenta stripes go blue or red
	var blue := (Hats.icon("party", 0) as Texture2D).get_image()
	var red := (Hats.icon("party", 1) as Texture2D).get_image()
	var stripe := Vector2i(5, 6) * Hats.SCALE
	check(blue.get_pixelv(stripe).b > blue.get_pixelv(stripe).r and red.get_pixelv(stripe).r > red.get_pixelv(stripe).b,
		"a hat's magenta takes the team colour")
	# a match: you wear yours; bots their own; online the server takes it from your hello
	var m := new_match({"team_size": 1})
	var ns := NetServer.new()
	ns.m = m
	add_child(ns)
	m.spawn_rat(1, "scout", true)            # (the seat the player takes)
	var bot := m.spawn_rat(1, "scout", true)
	ns.on_hello(55, {"name": "Hatter", "team": 1, "class": "scout", "hat": "tophat"})
	var me: Rat = ns.seats.get(55)
	check(me != null and me.hat == "tophat", "a joining player's hat comes with them")
	ns.on_hello(56, {"name": "Sneaky", "team": 0, "class": "digger", "hat": "../../secret"})
	var other: Rat = ns.seats.get(56)
	check(other != null and other.hat == "", "an unknown hat from a client is ignored")
	var snap := ns._snapshot(true)
	check((snap.get("ha", {}) as Dictionary).get(me.id, "") == "tophat", "the server tells everyone who wears what")
	var copy := new_match({"team_size": 1})
	var nc := NetClient.new(copy, {"rat": -99, "snap": snap, "world": m.world.snapshot(), "private": {}})
	add_child(nc)
	nc.on_snap(snap)
	var seen := copy.rat_by_id(me.id)
	check(seen != null and seen.hat == "tophat" and copy.rat_by_id(bot.id) != null and copy.rat_by_id(bot.id).hat == "",
		"a player's game puts it on the right rat (the seat Sneaky took has no hat)")
	remove_child(nc)
	nc.free()
	end(copy)
	# the wind-up decoy wears its owner's hat
	me.gadgets["windup"] = 1
	me.equipped = "windup"
	var why := m.windup.try_place(me, Vector3(1, 0, 0))
	check(why == "" and m.windup.walkers.size() == 1 and m.windup.walkers[0].body.hat == "tophat",
		"a Wind-up Decoy wears its owner's hat (%s)" % why)
	ns.on_peer_left(55)
	check(me.is_bot and me.hat == m.bot_hat(me) and me.hat != "", "a bot taking over the seat wears its own hat, not the player's")
	ns.free()
	end(m)


func test_scrap_race() -> void:
	## Scrap Race: the score is scrap carried home and banked; cheese banked
	## raises your own team's scrap value; unbanked scrap is knocked loose by
	## bonks and lost to spending.
	var m := new_match({"mode": "scrap", "goal": 40})
	flat_arena(m, ARENA, 6)
	check(m.scrap_race and not m.free_mode and m.goal == 40, "a Scrap Race to 40")
	check(Match.cheese_needed({"mode": "scrap", "goal": 40}) == MapGenerator.min_cheese(Config.SCRAP_CHEESE_REF * 2),
		"the map still holds plenty of cheese (it's the multiplier)")
	check(m.scrap_cells.size() > 500, "the bots know where the scrap is (%d blocks)" % m.scrap_cells.size())
	var a := arena_rat(m, 0, "digger")
	var b := arena_rat(m, 1, "scout", Vector3(1.0, 0, 0))
	check(is_equal_approx(m.multiplier(0), 1.0) and is_equal_approx(m.multiplier(1), 1.0), "everyone starts at x1")
	# banked cheese raises only that team's scrap value; it isn't the score
	a.carried = 4
	m._deposit(a)
	check(m.vault[0] == 4 and m.scores[0] == 0, "cheese goes into the vault, not the score")
	check(is_equal_approx(m.multiplier(0), 1.0 + 4.0 / Config.SCRAP_CHEESE_REF * Config.GROWTH_BONUS) and is_equal_approx(m.multiplier(1), 1.0),
		"and raises our scrap value only (x%.2f vs x%.2f)" % [m.multiplier(0), m.multiplier(1)])
	# mining scrap: worth our value, carried until banked
	var cell := ARENA + Vector3i(0, 0, -2)
	m.world.set_block(cell, Blocks.SCRAP)
	var s0 := a.scrap
	var n := 0
	while m.world.get_cell(cell) != Blocks.AIR and n < 40:
		a.dig_cd = 0.0
		m.try_dig(a, cell)
		n += 1
	var gain := roundi(Config.BASE_SCRAP_PER_BLOCK * m.multiplier(0))
	check(a.scrap == s0 + gain and a.scrap_held == gain, "a scrap block is worth our value (+%d), carried, not banked" % gain)
	check(not m.scrap_cells.has(cell), "and the bots forget the mined block")
	# a bonk knocks half of it loose; anyone can grab it
	a.scrap_held = 10
	a.scrap = maxi(a.scrap, 10)
	var before := a.scrap
	b.bonk_cd = 0.0
	check(m.try_bonk(b, a), "bonk")
	check(a.scrap_held == 5 and a.scrap == before - 5, "a bonk knocks half the unbanked scrap loose (held 10 -> %d)" % a.scrap_held)
	var loose: Match.Pickup = null
	for p in m.pickups:
		if p.kind == "scrap":
			loose = p
	check(loose != null and int(loose.mats["scrap"]) == 5, "as a pickup of 5 scrap")
	loose.lock_t = 0.0
	loose.pos = b.center()
	loose.vel = Vector3.ZERO
	var bs := b.scrap
	m._step_pickups(DT)
	check(b.scrap == bs + 5 and b.scrap_held == 5, "the other team grabs it: theirs to bank now")
	# spending unbanked scrap: that part never counts
	a.scrap = 3
	m.step(DT)
	check(a.scrap_held == 3, "spend it before banking and it's gone from the haul (%d)" % a.scrap_held)
	# home: it's banked, and it stays yours to spend
	a.scrap = 30
	a.scrap_held = 30
	a.position = MapGenerator.spawn_point(0)
	m._check_rat_hazards(a, DT)
	check(m.scores[0] == 30 and a.scrap_held == 0 and a.scrap == 30 and int(a.stats.get("scrapbank", 0)) == 30,
		"home: 30 scrap banked for the team, still in our pocket to spend")
	check(not m.over, "not there yet (30 / 40)")
	a.scrap = 50
	a.scrap_held = 12
	m._check_rat_hazards(a, DT)
	check(m.over and m.winner == 0 and m.scores[0] == 42, "banking past the goal wins (%d)" % m.scores[0])
	# raids still steal cheese: the other team's scrap value
	var m2 := new_match({"mode": "scrap", "goal": 500})
	m2.vault[1] = 2
	var thief := m2.spawn_rat(0, "scout", false)
	thief.position = MapGenerator.spawn_point(1)
	for i in int(Config.RAID_TIME / DT) + 5:
		m2._check_raid(thief, DT)
	check(m2.vault[1] == 1 and thief.carried == 1 and m2.scores == [0, 0], "a raid steals a cheese (their scrap value), not scrap")
	# bots: miners go for scrap anywhere and haul it home; one in three fetches cheese
	thief.position = MapGenerator.spawn_point(0)   # (out of their vault: nothing to defend)
	var miner: Rat = null
	var runner: Rat = null
	while miner == null or runner == null:
		var r := m2.spawn_rat(1, "digger", true)
		var brain: BotBrain = m2.bots[-1]
		if brain.cheese_runner() and runner == null:
			runner = r
		elif not brain.cheese_runner() and miner == null:
			miner = r
	var mb: BotBrain = null
	for br in m2.bots:
		if br.rat == miner:
			mb = br
	mb._retarget()
	check(mb.mode == "scrap" and m2.world.get_cell(mb.target_cell) == Blocks.SCRAP, "a miner bot heads for scrap (%s)" % mb.mode)
	miner.scrap = 40
	miner.scrap_held = Config.BOT_SCRAP_HAUL
	mb._retarget()
	check(mb.mode == "home", "with %d scrap on it, it heads home to bank" % Config.BOT_SCRAP_HAUL)
	# on the wire, and on screen
	var ns := NetServer.new()
	ns.m = m2
	var snap := ns._snapshot(true)
	check(snap.get("va") == [0, 1], "players get the vaults (%s)" % str(snap.get("va")))
	check(int(ns._private(miner).get("sh", -1)) == Config.BOT_SCRAP_HAUL, "and their own unbanked scrap")
	ns.free()
	var st := {"players": 3, "max_players": 31, "mode": "scrap", "score": [120, 90], "goal": 300}
	check(ServerList.describe(st) == "3/31 players  -  Scrap Race 120-90 (to 300)", "the server list says so (%s)" % ServerList.describe(st))
	m.networked = false
	var rs := ResultsScreen.new()
	rs.m = m
	rs.me = a
	add_child(rs)
	var shows := false
	for l in rs.find_children("*", "Label", true, false):
		shows = shows or (l as Label).text == "Scrap banked"
	check(shows, "the results screen tallies scrap banked")
	rs.free()
	var race := new_match()
	race.over = true
	race.winner = 0
	var r0 := race.spawn_rat(0, "digger", false)
	rs = ResultsScreen.new()
	rs.m = race
	rs.me = r0
	add_child(rs)
	shows = false
	for l in rs.find_children("*", "Label", true, false):
		shows = shows or (l as Label).text == "Scrap banked"
	check(not shows, "but not in a Cheese Race")
	rs.free()
	end(race)
	end(m2)
	end(m)


func test_bots_finish_a_scrap_race() -> void:
	## 2v2 bots, a Scrap Race to the default goal: they mine, haul it home
	## and bank it, fetch some cheese, and someone wins in reasonable time.
	var m := new_match({"mode": "scrap", "goal": Config.SCRAP_GOAL, "seed": 7})
	for team in 2:
		m.spawn_rat(team, "digger", true)
		m.spawn_rat(team, "scout", true)
	var limit := 15.0 * 60.0
	var dt := 1.0 / 30.0
	var first_bank := -1.0
	while not m.over and m.time < limit:
		m.step(dt)
		if first_bank < 0.0 and m.scores[0] + m.scores[1] > 0:
			first_bank = m.time
	print("    scrap bots: over=%s winner=%d score=%d-%d vault=%d-%d x%.2f/x%.2f sim_time=%.0fs first_bank=%.0fs" % [
		m.over, m.winner, m.scores[0], m.scores[1], m.vault[0], m.vault[1], m.multiplier(0), m.multiplier(1), m.time, first_bank])
	check(first_bank > 0.0, "bots mine scrap and bank it")
	check(m.vault[0] + m.vault[1] > 0, "and still bank some cheese for the multiplier")
	check(m.over, "a bots-only Scrap Race to %d finishes within 15 simulated minutes" % Config.SCRAP_GOAL)
	for r in m.rats:
		check(not r.blocked(), "bot %d is not embedded in terrain" % r.id)
	end(m)


func test_meteor_shower() -> void:
	## The Meteor Shower match option: warned, then a crater, everyone in it
	## bonked, scrap left behind; only when it's switched on.
	check(Mutators.clean(["meteors", "nonsense", "meteors"]) == ["meteors"] and Mutators.clean(PackedStringArray(["meteors"])) == ["meteors"]
		and Mutators.clean(null).is_empty(), "only known options, once each")
	var plain := new_match({"goal": 50})
	plain.spawn_rat(0, "digger", true)
	for i in int(60.0 / DT):
		plain.step(DT)
	check(plain.meteors.strikes == 0 and plain.meteors.list.is_empty(), "no meteors unless the option is on")
	end(plain)
	var m := new_match({"goal": 50, "mutators": ["meteors"]})
	check(m.has_mutator("meteors") and m.meteors.enabled(), "switched on from the settings")
	flat_arena(m, ARENA, 7)
	# a solid floor 3 deep to dig a crater in
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			for dy in range(-4, -1):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.DIRT)
	var victim := arena_rat(m, 1, "scout", Vector3(1.0, 0, 0))
	victim.carried = 1
	var far := arena_rat(m, 0, "digger", Vector3(6.0, 0, 6.0))
	var target := Vector3(ARENA) + Vector3(0.5, 0.0, 0.5)
	m.meteors.next_in = 999.0
	var mt := m.meteors.launch(target)
	check(mt != null and m.meteors.list.size() == 1, "a meteor on its way")
	var warned := false
	for mk in m.markers:
		warned = warned or String(mk["text"]) == "METEOR!"
	check(not warned and mt.pos().y > target.y + 30.0, "no HUD marker (the red ring warns) while it is still high up (%.0f blocks)" % (mt.pos().y - target.y))
	var t := 0.0
	while not m.meteors.list.is_empty() and t < 10.0:
		m.step(DT)
		t += DT
	check(m.meteors.strikes == 1 and absf(t - Config.METEOR_WARN) < 0.2, "it strikes after the warning (%.1f s)" % t)
	var holes := 0
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if m.world.get_cell(ARENA + Vector3i(dx, -1, dz)) == Blocks.AIR:
				holes += 1
	check(holes >= 12, "a crater where it hit (%d of the 25 floor blocks under it gone)" % holes)
	check(victim.knock > 0.0 and victim.carried == 0 and int(victim.stats.get("bonked", 0)) == 1, "the rat under it is bonked: knocked flying, its cheese dropped")
	check(far.knock == 0.0, "a rat outside the zone is fine")
	var scrap := 0
	for dx in range(-1, 3):
		for dy in range(-5, 1):
			for dz in range(-1, 2):
				scrap += 1 if m.world.get_cell(ARENA + Vector3i(dx, dy, dz)) == Blocks.SCRAP else 0
	check(scrap == Config.METEOR_SCRAP, "the meteorite leaves %d scrap in the crater (%d)" % [Config.METEOR_SCRAP, scrap])
	# on its own: first after METEOR_FIRST, then every so often, never on a base
	var m2 := new_match({"goal": 50, "mutators": ["meteors"]})
	var launched: Array[Vector3] = []
	m2.fx.connect(func(kind: String, pos: Vector3, _d: Variant) -> void:
		if kind == "meteor_warn":
			launched.append(pos))
	var first := -1.0
	while m2.time < Config.METEOR_FIRST + Config.METEOR_GAP_MAX * 2.0 + Config.METEOR_WARN:
		m2.step(DT)
		if first < 0.0 and not launched.is_empty():
			first = m2.time
	check(absf(first - Config.METEOR_FIRST) < 0.1 and launched.size() >= 3, "the first after %.0f s, then more (%d in %.0f s)" % [first, launched.size(), m2.time])
	var clear := true
	for p in launched:
		for team in 2:
			clear = clear and not MapGenerator.base_zone(team).grow(Config.METEOR_RADIUS + 1.0).has_point(Vector3(p.x, MapGenerator.GROUND + 1.0, p.z))
	check(clear, "never on a base")
	# bots run out of the ring
	var bot := m2.spawn_rat(0, "digger", true)
	var brain: BotBrain = m2.bots[-1]
	bot.position = MapGenerator.spawn_point(0) + Vector3(20, 0, 20)
	bot.position.y = m2.meteors.surface(floori(bot.position.x), floori(bot.position.z))
	var ring := m2.meteors.launch(bot.position + Vector3(1.0, 0, 0))
	brain.think(DT)
	check(ring != null and bot.wish.x < -0.5, "a bot in the ring runs out of it (%s)" % str(bot.wish))
	# online: the meteors go in the snapshot, and keep falling between them
	var ns := NetServer.new()
	ns.m = m2
	var snap := ns._snapshot(true)
	ns.free()
	var copy := new_match({"goal": 50, "mutators": ["meteors"]})
	copy.replica = true
	copy.meteors.apply(snap.get("mt"))
	check(copy.meteors.list.size() == m2.meteors.list.size() and copy.meteors.list.size() > 0, "a player's game gets the falling meteors")
	var y0 := copy.meteors.list[0].pos().y
	copy.step(0.5)
	check(copy.meteors.list[0].pos().y < y0, "and they keep falling between snapshots")
	end(copy)
	check(ServerList.describe({"players": 1, "max_players": 31, "mode": "race", "score": [0, 0], "goal": 10, "mutators": ["meteors"]})
		== "1/31 players  -  Cheese Race 0-0 (to 10)  +  Meteor Shower", "the server list shows the options")
	var free := new_match({"mode": "free", "mutators": ["meteors"]})
	check(not free.meteors.enabled(), "Free Build has no meteors")
	end(free)
	end(m2)
	end(m)


func count_blocks(m: Match, id: int, y := -1) -> int:
	var n := 0
	for x in VoxelWorld.SX:
		for z in VoxelWorld.SZ:
			if y >= 0:
				n += 1 if m.world.get_cell(Vector3i(x, y, z)) == id else 0
			else:
				for yy in VoxelWorld.SY:
					n += 1 if m.world.get_cell(Vector3i(x, yy, z)) == id else 0
	return n


func test_lava_freeze_fungus() -> void:
	## Lava Rise, Flash Freeze and Fungal Outbreak.
	check(Mutators.clean(["fungal", "lava_rise", "flash_freeze", "meteors"]) == ["meteors", "lava_rise", "flash_freeze", "fungal"], "four extras")
	# --- Lava Rise: the schedule, and a layer creeping in ---
	var m := new_match({"goal": 50, "mutators": ["lava_rise"]})
	var x := m.extras
	check(x.lava_target(59.0) == 0, "no lava for the first minute")
	m.time = 60.0
	x.step(DT)
	var fl := x.lava_floor
	check(fl >= 1 and fl < 10 and x.lava_target(60.0) == fl and x.lava_target(72.0) == fl + 1 and x.lava_target(120.0) == fl + 5,
		"then from the lowest open air (y %d), 5 blocks a minute, a layer at a time" % fl)
	check(x.lava_target(99999.0) == Config.LAVA_RISE_MAX and Config.LAVA_RISE_MAX == MapGenerator.GROUND - 2,
		"and it stops at the layer just under the bases (y %d)" % Config.LAVA_RISE_MAX)
	var air0 := x._lava_queue.size() + count_blocks(m, Blocks.LAVA, fl) - count_blocks(new_match_cached(), Blocks.LAVA, fl)
	var ticks := 0
	while ticks < int(12.0 / DT):
		x.step(DT)
		ticks += 1
	var air1 := 0
	for xx in VoxelWorld.SX:
		for zz in VoxelWorld.SZ:
			var c := Vector3i(xx, fl, zz)
			air1 += 1 if m.world.get_cell(c) == Blocks.AIR and not MapGenerator.in_any_base(c, 1.0) else 0
	check(x.lava_level == fl and air0 > 500 and air1 == 0, "over 12 s the bottom layer fills with lava (%d open cells -> %d)" % [air0, air1])
	check(count_blocks(m, Blocks.LAVA, fl + 1) == count_blocks(new_match_cached(), Blocks.LAVA, fl + 1), "the next layer hasn't started yet")
	# rock under the lava line can still be tunnelled: nothing refills it
	var rock := Vector3i(-1, -1, -1)
	for xx in range(8, VoxelWorld.SX - 8):
		for zz in range(8, VoxelWorld.SZ - 8):
			var c := Vector3i(xx, fl, zz)
			if rock.x >= 0 or m.world.get_cell(c) != Blocks.STONE:
				continue
			var near_lava := false
			for n: Vector3i in LiquidFlow.AROUND:
				near_lava = near_lava or m.world.get_cell(c + n) == Blocks.LAVA
			if not near_lava:
				rock = c
	m.world.set_block(rock, Blocks.AIR)
	for i in int(2.0 / DT):
		x.step(DT)
		m.lava.step(DT)
	check(rock.x >= 0 and m.world.get_cell(rock) == Blocks.AIR, "a tunnel dug through the rock under the lava stays open")
	# but break into the lava and it pours in, as lava always does
	m.world.set_block(rock + Vector3i(1, 0, 0), Blocks.STONE)    # a wall...
	m.world.set_block(rock + Vector3i(2, 0, 0), Blocks.LAVA)     # ...with lava behind it
	for i in int(1.0 / DT):
		m.lava.step(DT)
	m.world.set_block(rock + Vector3i(1, 0, 0), Blocks.AIR)      # dig through
	for i in int(2.0 / DT):
		m.lava.step(DT)
	check(m.world.get_cell(rock + Vector3i(1, 0, 0)) == Blocks.LAVA, "dig into the lava and it flows in, as lava always does")
	check(m.lava.flowed < 50, "the rising layers don't use up the lava's flow budget (%d flowed)" % m.lava.flowed)
	end(m)
	# --- Flash Freeze ---
	var f := new_match({"goal": 50, "mutators": ["flash_freeze"]})
	var water0 := count_blocks(f, Blocks.WATER)
	var ice0 := count_blocks(f, Blocks.ICE)
	var toasts: Array[String] = []
	f.toast.connect(func(t: String, _team: int) -> void: toasts.append(t))
	f.time = Config.FREEZE_AT - Config.FREEZE_WARN + 0.1
	f.extras.step(DT)
	check(toasts.size() == 1 and toasts[0].contains("cold snap") and not f.extras.frozen, "a warning first")
	f.time = Config.FREEZE_AT
	for i in 60:
		f.extras.step(DT)
	check(water0 > 100 and count_blocks(f, Blocks.WATER) == 0 and count_blocks(f, Blocks.ICE) == ice0 + water0,
		"then every water block turns to ice (%d)" % water0)
	end(f)
	# --- Fungal Outbreak ---
	var g := new_match({"goal": 50, "mutators": ["fungal"]})
	flat_arena(g, ARENA, 6)
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			for dy in range(0, 14):
				g.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var under := arena_rat(g, 0, "scout", Vector3(2.0, 0, 0))   # (where a cap might reach: never entombed)
	g.extras._fungus_next = 999.0
	check(g.extras.grow_mushroom(ARENA), "a mushroom starts growing")
	check(g.world.get_cell(ARENA) == Blocks.AIR, "it grows, rather than appearing at once")
	for i in int((Config.FUNGUS_GROW + 0.3) / DT):
		g.extras.step(DT)
	var stem := 0
	while g.world.get_cell(ARENA + Vector3i(0, stem, 0)) == Blocks.SHROOM_STEM:
		stem += 1
	var cap := 0
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			cap += 1 if g.world.get_cell(ARENA + Vector3i(dx, stem, dz)) == Blocks.SHROOM_CAP else 0
	check(stem >= Config.FUNGUS_HEIGHT_MIN and stem <= Config.FUNGUS_HEIGHT_MAX and cap >= 13,
		"a giant mushroom: a %d-block stem and a %d-block cap to stand on" % [stem, cap])
	check(not under.blocked(), "nobody is grown into it")
	end(g)
	var g2 := new_match({"goal": 50, "mutators": ["fungal"]})
	var caps0 := count_blocks(g2, Blocks.SHROOM_CAP)
	g2.spawn_rat(0, "digger", true)
	while g2.time < Config.FUNGUS_FIRST + Config.FUNGUS_GROW + 0.5:
		g2.step(DT)
	check(g2.extras.mushrooms == 1 and count_blocks(g2, Blocks.SHROOM_CAP) > caps0 + 10, "on its own: the first one %.0f s in" % Config.FUNGUS_FIRST)
	end(g2)
	end_cached()


var _cached: Match = null


# ------------------------------------------------------------------ Clothespin Zip-Line

const ZIP_A := ARENA + Vector3i(-6, 0, 0)    # the post the Start Anchor is pinned to...
const ZIP_B := ARENA + Vector3i(14, 0, 0)    # ...and the End Anchor's


func zip_yard(m: Match) -> void:
	## A long flat yard with a post at each end (and one too far away).
	for dx: int in [0, 12, 24]:
		flat_arena(m, ARENA + Vector3i(dx, 0, 0), 8)
	for post: Vector3i in [ZIP_A, ZIP_B, ARENA + Vector3i(26, 0, 0)]:
		for dy in 5:
			m.world.set_block(post + Vector3i(0, dy, 0), Blocks.STONE)


func zip_click(m: Match, r: Rat, aimed: Vector3i, normal: Vector3i) -> String:
	## One click with the Clothesline, standing next to the face.
	r.position = Vector3(aimed + normal * 2) + Vector3(0.5, 0.0, 0.5)
	r.position.y = float(ARENA.y)
	r.vel = Vector3.ZERO
	r.equipped = "zipline"
	return m.try_use_equipped(r, {"cell": aimed, "normal": normal, "id": m.world.get_cell(aimed)}, Vector3.FORWARD, false)


func zip_line(m: Match, r: Rat) -> ZiplineSystem.Line:
	## The standard test line: 18 blocks, dropping two (downhill from start to end).
	r.gadgets["zipline"] = int(r.gadgets.get("zipline", 0)) + 1
	var a := zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0))
	var b := zip_click(m, r, ZIP_B + Vector3i(0, 1, 0), Vector3i(-1, 0, 0))
	check(a == "" and b == "", "the test line goes up (%s / %s)" % [a, b])
	for line: ZiplineSystem.Line in m.zip.lines.values():
		if line.owner == r.id:
			return line
	return null


func test_sandbox_free_build() -> void:
	## Free Build's Sandbox: a Workshop category of its own (only there) with
	## the machines, the blocks a rat can't normally place, loose cheese and
	## scrap, a cat's paw, a meteor, the carved props and the Menagerie tools.
	## The Sandbox Stamp puts down whatever was taken; nothing of it works in
	## any other mode.
	var m := new_match({"mode": "free", "seed": 7})
	check(m.menagerie.sandbox and m.menagerie.live() and not m.menagerie.on, "Free Build runs machines without being a Menagerie match")
	var r := m.spawn_rat(0, "maestro", false)
	var gy := m.world.surface_y(44, 64)
	r.position = Vector3(44.5, gy + 1, 62.5)
	r.flying = true
	var up := Vector3i(0, 1, 0)
	var look := Vector3(0, 0, 1)
	# one list for the Workshop: a Sandbox tab in Free Build only
	var items: Array = ClassDefs.shop_in_order(false, true)
	var ids: Array = items.map(func(it: Dictionary) -> String: return String(it["id"]))
	check(Hud.shop_pages(items).has("sandbox"), "the Workshop has a Sandbox tab in Free Build")
	check(not Hud.shop_pages(ClassDefs.shop_in_order(false)).has("sandbox") and not Hud.shop_pages(ClassDefs.shop_in_order(true)).has("sandbox"),
		"and in no other mode")
	check(ids.has("sb_mob_hound") and ids.has("sb_mob_iron_tom") and ids.has("sb_block_lava") and ids.has("sb_block_nest") and ids.has("scrap_sentry"),
		"it lists the machines, special blocks and nests; the sentries are for sale too")
	var bad: Array = Sandbox.items().filter(func(it: Dictionary) -> bool:
		return Icons.tex(String(it["id"])) == null or String(it["name"]) == "" or ClassDefs.describe(String(it["id"])).contains("{") \
			or ClassDefs.category(String(it["id"])) != "sandbox")
	check(bad.is_empty() and Sandbox.items().size() >= MenagerieSystem.ROSTER.size() + Sandbox.BLOCKS.size(),
		"every Sandbox item has an icon, a name, filled-in text and the Sandbox category (%d bad)" % bad.size())
	# machines
	m.set_equipped(r, "sb_mob_hound")
	check(r.equipped == "sb_mob_hound", "the Stamp's item is what the server uses")
	check(m.try_use_equipped(r, {"cell": Vector3i(44, gy, 64), "normal": up}, look, false) == "" and m.menagerie.autos.size() == 1,
		"a click spawns a Hound where you aim")
	var hound: Automaton = m.menagerie.autos[0]
	check(hound.kind == "hound" and hound.position.distance_to(Vector3(44.5, gy + 1, 64.5)) < 1.5, "it stands on the aimed block")
	r.flying = false
	r.position = Vector3(44.5, gy + 1, 60.5)
	var far := hound.position.distance_to(r.position)
	run(m, 3.0)
	check(m.menagerie.autos.has(hound) and (hound.position.distance_to(r.position) < far - 0.5 or r.stun > 0.0 or m.menagerie.downed.has(r.id)),
		"with no vault to raid it comes for the rat")
	r.flying = true
	r.position = Vector3(44.5, gy + 1, 62.5)
	m.set_equipped(r, "sb_mob_clamper")
	var before := m.menagerie.autos.size()
	check(m.try_use_equipped(r, {"cell": Vector3i(45, gy, 64), "normal": up}, look, false) == "" and m.menagerie.autos.size() == before + 3,
		"Clampers come three at a time")
	# the wrench and the Pump Gun
	check(m.try_buy(r, "sb_tool_wrench") == "" and m.try_buy(r, "sb_tool_pumpgun") == "" and int(r.gadgets.get("wrench", 0)) == 1
		and int(r.gadgets.get("pumpgun", 0)) == 1, "the Menagerie's two tools are free to take")
	m.set_equipped(r, "sb_clear")
	check(m.try_use_equipped(r, {}, look, false) == "" and m.menagerie.autos.is_empty(), "Clear Machines puts every machine away")
	# special blocks
	var at := Vector3i(40, m.world.surface_y(40, 64), 64)
	r.position = Vector3(40.5, at.y + 1, 62.5)
	for pair: Array in [["sb_block_brick", Blocks.BRICK], ["sb_block_bedrock", Blocks.BEDROCK], ["sb_block_redblock", Blocks.TEAM_RED]]:
		m.set_equipped(r, String(pair[0]))
		at += up
		check(m.try_use_equipped(r, {"cell": at - up, "normal": up}, look, false) == "" and m.world.get_cell(at) == int(pair[1]),
			"%s goes down" % String(Sandbox.item(String(pair[0]))["name"]))
	# a nest keeps sending machines
	var nat := Vector3i(48, m.world.surface_y(48, 66) + 1, 66)
	r.position = Vector3(48.5, nat.y, 64.5)
	m.set_equipped(r, "sb_block_nest")
	check(m.try_use_equipped(r, {"cell": nat - up, "normal": up}, look, false) == "" and m.world.get_cell(nat) == Blocks.SPAWNER
		and m.menagerie.nests.size() == 1, "a Machine Nest is a real nest")
	run(m, Config.SANDBOX_NEST_EVERY * 2.0 + 1.0)
	check(m.menagerie.autos.size() >= 1 and m.menagerie.autos.size() <= 3, "it sends a machine every %d s (%d out)" % [int(Config.SANDBOX_NEST_EVERY), m.menagerie.autos.size()])
	check(not m.over, "and nothing ends the match")
	m.world.set_block(nat, Blocks.AIR)
	m.menagerie.clear_machines()
	run(m, 0.2)
	check(m.menagerie.nests.is_empty(), "dug out, the nest is gone")
	# loose things
	var pat := Vector3i(40, m.world.surface_y(40, 70), 70)
	r.position = Vector3(40.5, pat.y + 1, 68.5)
	var n0 := m.pickups.size()
	for id: String in ["sb_drop_cheese", "sb_drop_scrap", "sb_drop_moon", "sb_drop_bigmoon"]:
		m.set_equipped(r, id)
		check(m.try_use_equipped(r, {"cell": pat, "normal": up}, look, false) == "", "%s drops" % String(Sandbox.item(id)["name"]))
	check(m.pickups.size() == n0 + 4, "four things lie there")
	var moon: Match.Pickup = m.pickups[m.pickups.size() - 2]
	run(m, 1.0)
	check(m.pickups.has(moon) and moon.kind == MoonCheese.SIDE and moon.moon_idle < 0.0, "a Sandbox Moon Cheese never fades")
	moon.pos = Vector3(-20, 10, 64)
	run(m, 0.3)
	check(m.pickups.has(moon) and moon.pos.x > 0.0, "knocked off the map, it falls back in")
	# the cat and the sky, on call
	m.set_equipped(r, "sb_event_cat")
	check(m.try_use_equipped(r, {"cell": pat, "normal": up}, look, false) == "" and m.cats.list.size() == 1, "a cat's paw is on its way")
	m.set_equipped(r, "sb_event_meteor")
	check(m.try_use_equipped(r, {"cell": pat, "normal": up}, look, false) == "" and m.meteors.list.size() == 1, "and a meteor")
	r.position = Vector3(20.5, 50, 100.5)
	run(m, 14.0)
	check(m.cats.list.is_empty() and m.meteors.list.is_empty(), "both land, though neither mutator is on")
	# a carved prop
	var prop_at := Vector3i(36, m.world.surface_y(36, 80), 80)
	r.position = Vector3(36.5, prop_at.y + 1, 77.5)
	m.set_equipped(r, "sb_prop_cheese_king_statue")
	check(m.try_use_equipped(r, {"cell": prop_at, "normal": up}, look, false) == "", "a carved prop stamps down")
	var rot := Sandbox.prop_rot(look)
	var origin := Sandbox.prop_origin("cheese_king_statue", prop_at + up, rot)
	var cs := MicroProps.cells("cheese_king_statue", rot)
	var wrong := 0
	for off: Vector3i in cs:
		if m.world.get_cell(origin + off) != int(cs[off][0]):
			wrong += 1
	check(wrong == 0 and cs.size() > 3, "every block of it is there (%d wrong of %d)" % [wrong, cs.size()])
	# the player's side: the Stamp lives in the Tools pocket
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	check(not ctl.has_entry("sandbox"), "no Stamp before something is taken")
	ctl.sandbox_pick = "sb_mob_rhino"
	ctl.hold("sandbox")
	check(ctl.current() == "sandbox" and ctl.pocket_items(0).has("sandbox") and r.equipped == "sb_mob_rhino", "taking an item puts the Stamp in hand, in Tools")
	check(ctl.item_name("sandbox") == String(MenagerieSystem.ROSTER["rhino"]["name"]) and ctl.trigger_verbs()[1] == "Spawn", "it is named for what it holds")
	ctl.sandbox_pick = "sb_block_water"
	ctl.hold("sandbox")
	check(ctl.hold_repeat_kind("place") == "place" and r.equipped == "sb_block_water", "a held button keeps placing blocks")
	check(PawProps.make("sandbox", 0, Color.RED) != null, "the Stamp shows in the paw")
	ctl.queue_free()
	# nowhere else
	var race := new_match({"seed": 7})
	var o := race.spawn_rat(0, "digger", false)
	o.position = r.position
	check(not race.menagerie.sandbox and not race.menagerie.live(), "a race has no Sandbox")
	race.set_equipped(o, "sb_mob_hound")
	check(o.equipped != "sb_mob_hound" and race.try_buy(o, "sb_tool_wrench") != "" and int(o.gadgets.get("wrench", 0)) == 0, "its items can't be taken there")
	check(Sandbox.use(race, o, "sb_mob_hound", {"cell": prop_at, "normal": up}, look) != "" and race.menagerie.autos.is_empty(), "or used")


func test_zipline_placing() -> void:
	## Two clicks: the Start Anchor on a block face, then the End Anchor, with
	## range, slope and line-of-sight rules; a lone first pin can be put away.
	var m := new_match()
	zip_yard(m)
	var r := arena_rat(m, 0, "scout")
	var fx: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind.begins_with("zip_"):
			fx.append(kind))
	check(zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0)) == "Out of Clotheslines", "none in the pack: refused")
	r.gadgets["zipline"] = 2
	check(zip_click(m, r, ZIP_A + Vector3i(3, 3, 0), Vector3i(1, 0, 0)) != "", "a pin needs a solid block to stick in")
	check(m.zip.pending.is_empty(), "nothing was started")
	var from := ZIP_A + Vector3i(1, 3, 0)
	check(zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0)) == "", "click 1 sticks the Start Anchor in the face aimed at")
	check(m.world.get_cell(from) == Blocks.ZIP_ANCHOR and m.zip.pending.has(r.id) and fx == ["zip_pin"], "the pin is in the cell in front of the face, waiting for its far end")
	check(int(r.gadgets["zipline"]) == 2 and m.zip.lines.is_empty(), "nothing is spent until the line is up")
	check(Blocks.SOLID[Blocks.ZIP_ANCHOR] == 0 and Blocks.TARGETABLE[Blocks.ZIP_ANCHOR] == 1, "rats pass a pin; a dig can hit it")
	# the rules for the far end (the preview asks the same question)
	check(ZiplineSystem.check(m.world, from, from + Vector3i(2, 0, 0)).begins_with("Too short"), "too short")
	check(ZiplineSystem.check(m.world, from, from + Vector3i(4, 4, 0)).begins_with("Too steep"), "too steep uphill for the spool")
	check(ZiplineSystem.check(m.world, from, from + Vector3i(1, -6, 0)).begins_with("Too steep"), "nearly straight down")
	check(ZiplineSystem.check(m.world, from, from + Vector3i(8, 2, 0)) == "", "a gentle rise is fine: the spool pulls it")
	check(zip_click(m, r, ARENA + Vector3i(26, 3, 0), Vector3i(-1, 0, 0)).begins_with("Too far"), "over %d blocks: out of range" % int(Config.ZIP_MAX_SPAN))
	for dy in 6:
		m.world.set_block(ARENA + Vector3i(4, dy, 0), Blocks.STONE)
	check(zip_click(m, r, ZIP_B + Vector3i(0, 1, 0), Vector3i(-1, 0, 0)).begins_with("Twine is blocked"), "terrain between the pins: blocked")
	check(m.zip.lines.is_empty() and m.zip.pending.has(r.id) and m.world.get_cell(ZIP_B + Vector3i(-1, 1, 0)) == Blocks.AIR, "a refused far end changes nothing")
	for dy in 6:
		m.world.set_block(ARENA + Vector3i(4, dy, 0), Blocks.AIR)
	# putting the lone pin away: cancel, clicking it again, leaving it too long
	m.zip.cancel(r)
	check(m.world.get_cell(from) == Blocks.AIR and m.zip.pending.is_empty(), "cancel takes the first pin back")
	zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0))
	r.position = Vector3(from) + Vector3(1.5, -2.0, 0.5)
	check(m.try_use_equipped(r, {"cell": from, "normal": Vector3i(1, 0, 0), "id": Blocks.ZIP_ANCHOR}, Vector3.FORWARD, false) == "Clothesline put away"
		and m.zip.pending.is_empty() and m.world.get_cell(from) == Blocks.AIR, "clicking the first pin again puts the line away")
	zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0))
	m.zip.pending[r.id]["t"] = 0.1
	run(m, 0.3)
	check(m.zip.pending.is_empty() and m.world.get_cell(from) == Blocks.AIR and int(r.gadgets["zipline"]) == 2, "a first pin left alone is taken back, nothing spent")
	# click 2
	fx.clear()
	zip_click(m, r, ZIP_A + Vector3i(0, 3, 0), Vector3i(1, 0, 0))
	check(zip_click(m, r, ZIP_B + Vector3i(0, 1, 0), Vector3i(-1, 0, 0)) == "", "click 2 plants the End Anchor")
	check(m.zip.lines.size() == 1 and m.zip.pending.is_empty() and int(r.gadgets["zipline"]) == 1 and fx == ["zip_pin", "zip_twang"], "the line is up, one Clothesline spent (%s)" % str(fx))
	var line: ZiplineSystem.Line = m.zip.lines.values()[0]
	check(line.a_cell == from and line.b_cell == ZIP_B + Vector3i(-1, 1, 0) and line.team == 0 and line.owner == r.id, "it runs from the first pin to the second")
	check(m.world.get_cell(line.b_cell) == Blocks.ZIP_ANCHOR and line.pull() > 0.0, "downhill from start to end")
	# your own pin dug up: the whole line comes back
	r.position = Vector3(line.a_cell) + Vector3(1.5, -2.0, 0.5)
	r.dig_cd = 0.0
	check(m.try_dig(r, line.a_cell) and m.zip.lines.is_empty() and int(r.gadgets["zipline"]) == 2, "digging your own pin puts the line back in your pack")
	check(m.world.get_cell(from) == Blocks.AIR and m.world.get_cell(ZIP_B + Vector3i(-1, 1, 0)) == Blocks.AIR, "both pins are gone")
	check(ClassDefs.GADGETS.has("zipline") and PlayerController.GIZMOS.has("zipline") and ClassDefs.gadget_block("zipline", 0, Vector3.ZERO) == Blocks.ZIP_ANCHOR
		and IconSheet.IDS.has("zipline"), "the Clothesline is a Gizmos-pocket item with an icon")
	end(m)


func test_zipline_cheese() -> void:
	## Cheese is pinched at the Start Anchor or mid-span, hangs under the
	## twine, speeds up downhill, keeps its spacing, is handed on at the End
	## Anchor, counts as one Express gizmo and resets a moon cheese's timer.
	var m := new_match()
	zip_yard(m)
	var r := arena_rat(m, 0, "scout")
	var line := zip_line(m, r)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 6.5)   # (out of the way)
	var fx: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind.begins_with("zip_"):
			fx.append(kind))
	var p := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	m.step(DT)
	check(p.zip == line.id and line.riders.size() == 1 and fx == ["zip_catch"], "cheese that meets the Start Anchor is pinched by a clothespin")
	check(p.express and p.express_n == 1 and p.express_team == 0 and p.express_rat == r.id, "the line is a Cheese Express gizmo, its builder's delivery")
	var q := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	m.step(DT)
	check(q.zip == -1, "the next piece waits: the pin ahead is still too close")
	run(m, 0.4)
	q.pos = line.a() + Vector3(0.4, -0.3, 0)   # (it fell; here it comes again, with room now)
	q.vel = Vector3.ZERO
	run(m, 0.6)
	var rd := line.riders[0] if line.riders[0].pick == p.uid else line.riders[1]
	check(rd.v > Config.ZIP_SPOOL_SPEED + 0.5 and rd.v <= Config.ZIP_MAX_SPEED, "downhill it picks up speed (%.1f)" % rd.v)
	var under := line.point(rd.s) - Vector3(0, Config.ZIP_HANG, 0)
	check(absf(p.pos.y - under.y) < 0.01 and Vector2(p.pos.x - under.x, p.pos.z - under.z).length() <= Config.ZIP_SWAY * 1.7 and p.pos.x > line.a().x + 5.0,
		"it hangs under the twine, swinging a little, well along the line")
	check(q.zip == line.id and line.riders.size() == 2, "the second piece is on the line now")
	var gap := 99.0
	for i in 60:
		m.step(DT)
		if line.riders.size() == 2:
			gap = minf(gap, absf(line.riders[0].s - line.riders[1].s))
	check(gap >= Config.ZIP_SPACING - 0.01, "two pins keep %.0f blocks apart (%.2f)" % [Config.ZIP_SPACING, gap])
	fx.clear()
	var steps := 0
	while p.zip >= 0 and steps < 400:
		m.step(DT)
		steps += 1
	check(p.zip == -1 and fx.has("zip_release") and p.pos.distance_to(line.b()) < 1.2, "the End Anchor's stopper pops the pin open")
	check(p.vel.x > 0.3 and p.vel.x <= Config.ZIP_HANDOFF + 0.01 and absf(p.vel.z) < 0.01 and p.express_n == 1, "handed on with a little forward speed, still one gizmo")
	run(m, 2.0)
	check(q.zip == -1 and p.zip == -1 and p.pos.y < float(ARENA.y) + 1.3, "both pieces end up on the floor by the far post, not back on the line")
	# mid-span: launched up into the twine (a spring, a cannon)
	var mid := line.point(9.0)
	var t := m.spawn_pickup("cheese", mid - Vector3(0, 1.5, 0), Vector3(0, 9.0, 0))
	run(m, 0.3)
	check(t.zip == line.id, "cheese thrown up into the twine is caught mid-span")
	var trd: ZiplineSystem.Rider = null
	for x in line.riders:
		if x.pick == t.uid:
			trd = x
	check(trd != null and trd.s > 8.0 and trd.s < 12.0, "where it met the line")
	# counterplay: a teammate leaves it, an enemy jumping into it snatches it
	var mate := arena_rat(m, 0, "scout")
	mate.position = t.pos - Vector3(0, 0.45, 0)
	mate.zip_until = 99999.0
	m.step(DT)
	check(t.zip == line.id and mate.carried == 0, "its own team leaves the delivery on its pin")
	mate.position = Vector3(ARENA) + Vector3(2.5, 0, 6.5)
	var foe := arena_rat(m, 1, "scout")
	foe.zip_until = 99999.0
	foe.position = t.pos - Vector3(0, 0.45, 0)
	fx.clear()
	m.step(DT)
	check(t.zip == -1 and foe.carried == 1 and not m.pickups.has(t) and fx.has("zip_knock"), "an enemy who jumps into it snatches it off the pin")
	foe.position = Vector3(ARENA) + Vector3(4.5, 0, 6.5)
	# a blast or a shot knocks it off; so do Grapple Gloves
	var k := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	run(m, 0.5)
	check(k.zip == line.id, "another piece on the line")
	k.vel += Vector3(0, 5.0, 4.0)
	m.step(DT)
	check(k.zip == -1 and k.vel.z > 3.0, "a shove (a blast, a shot) knocks it off, going where it was sent")
	var g := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	run(m, 0.5)
	g.yank = true
	g.relay_to = foe.id
	m.step(DT)
	check(g.zip == -1, "Grapple Gloves pull it off the pin")
	m.pickups.erase(g)
	m.pickups.erase(k)
	foe.carried = 0
	# Celestial Moon Cheese: only gizmos move it, and this is one
	for kind: String in [MoonCheese.SIDE, MoonCheese.BIG]:
		var mc := m.spawn_pickup(kind, line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
		mc.moon_idle = 4.0
		run(m, 0.6)
		check(mc.zip == line.id and mc.express and mc.moon_idle < 0.0, "%s rides the line: Express State, its 30 s timer cancelled" % kind)
		foe.position = mc.pos - Vector3(0, 0.45, 0)
		m.step(DT)
		check(mc.zip == -1 and m.pickups.has(mc) and foe.carried == 0, "an enemy knocks %s off the pin but can't hold it" % kind)
		foe.position = Vector3(ARENA) + Vector3(4.5, 0, 6.5)
		m.pickups.erase(mc)
	# where the Express isn't running (Free Build), the catch still restarts the 30 s
	m.free_mode = true
	var idle := m.spawn_pickup(MoonCheese.SIDE, line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	idle.moon_idle = 4.0
	m.step(DT)
	check(idle.zip == line.id and not idle.express and idle.moon_idle > Config.MOON_IDLE - 0.5, "a catch restarts the moon cheese's untouched timer (%.1f)" % idle.moon_idle)
	idle.moon_idle = 4.0
	var n := 0
	while idle.zip >= 0 and n < 400:
		m.step(DT)
		n += 1
	check(idle.zip == -1 and idle.moon_idle > Config.MOON_IDLE - 0.5, "so does the handoff at the End Anchor (%.1f)" % idle.moon_idle)
	end(m)


func test_zipline_rats() -> void:
	## Rats hook on at the Start Anchor or by jumping into the twine, let go
	## with Jump keeping their speed, keep their spacing; breaking an anchor
	## (or the block it is pinned to) drops everything with its momentum.
	var m := new_match()
	zip_yard(m)
	var r := arena_rat(m, 0, "scout")
	var line := zip_line(m, r)
	var fx: Array[String] = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind.begins_with("zip_"):
			fx.append(kind))
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 6.5)
	check(m.zip.start_near(r) == null and m.zip.try_board(r) != "" and r.zip == -1, "Interact far from the first pin: nothing to hook on to")
	r.position = line.a() + Vector3(0.8, -1.6, 0)
	check(m.zip.start_near(r) == line and m.zip.try_board(r) == "" and r.zip == line.id and fx == ["zip_catch"], "Interact at the Start Anchor hooks on")
	var mate := arena_rat(m, 0, "scout")
	mate.position = line.a() + Vector3(0.8, -1.6, 0.4)
	check(m.zip.try_board(mate) != "" and mate.zip == -1, "the next rat waits for the pin ahead to move on")
	run(m, 0.5)
	var rd := m.zip.rider_of(r)
	check(rd != null and rd.s > 2.5 and absf(r.position.y - (line.point(rd.s).y - Config.ZIP_RAT_HANG)) < 0.001 and r.vel.x > Config.ZIP_SPOOL_SPEED * 0.9,
		"the rat hangs under its pin and slides along")
	mate.position = line.a() + Vector3(0.8, -1.6, 0.4)
	mate.vel = Vector3.ZERO
	check(m.zip.try_board(mate) == "" and mate.zip == line.id, "now there is room for a second rider")
	run(m, 0.4)
	check(m.zip.rider_of(r).s - m.zip.rider_of(mate).s >= Config.ZIP_SPACING - 0.01, "riders keep their distance")
	# Jump lets go, keeping the speed along the line; then double jump, then a Ground Slam
	var v := m.zip.rider_of(r).v
	r.stamina = 100.0
	r.jump_pressed = true
	fx.clear()
	m.step(DT)
	check(r.zip == -1 and fx.has("zip_release") and r.vel.x > v * 0.9 and r.vel.y > 1.5 and r.jumps_left == 1, "Jump lets go with the forward speed and a little hop (%.1f of %.1f)" % [r.vel.x, v])
	r.jump_pressed = true
	m.step(DT)
	check(r.double_jumped and r.zip == -1, "a second press is a double jump (not straight back on the line)")
	r.jump_pressed = true
	m.step(DT)
	check(r.slamming, "and a third is a Ground Slam")
	# jumping into the twine mid-span
	run(m, 1.5)
	r.slamming = false
	r.zip_until = 0.0
	r.position = line.point(7.0) - Vector3(0, Rat.HEIGHT + 0.3, 0)
	r.vel = Vector3(0, 4.0, 0)
	r.on_floor = false
	run(m, 0.15)
	check(r.zip == line.id and m.zip.rider_of(r) != null and m.zip.rider_of(r).s > 6.0, "a rat that jumps into the twine grabs a pin there")
	# a bonk knocks a rider off
	r.stun = 1.0
	m.step(DT)
	check(r.zip == -1, "a stunned rider falls off")
	r.stun = 0.0
	# the end of the line
	var n := 0
	while mate.zip >= 0 and n < 600:
		m.step(DT)
		n += 1
	check(mate.zip == -1 and mate.position.distance_to(line.b()) < 3.0, "the End Anchor lets the rider go")
	# break an anchor: the line is gone, everything on it keeps its momentum
	run(m, 1.2)
	r.zip_until = 0.0
	r.position = line.a() + Vector3(0.8, -1.6, 0)
	check(m.zip.try_board(r) == "", "back on at the start")
	run(m, 0.4)
	var p := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	run(m, 0.3)
	check(p.zip == line.id and r.zip == line.id, "a rat and a cheese on the line")
	fx.clear()
	m.world.set_block(line.b_cell, Blocks.AIR)
	check(m.zip.lines.is_empty() and r.zip == -1 and p.zip == -1 and fx.has("zip_snap"), "breaking an anchor snaps the line and lets everything go")
	check(r.vel.x >= Config.ZIP_SPOOL_SPEED - 0.01 and p.vel.x >= Config.ZIP_SPOOL_SPEED - 0.01, "they keep the speed they had (%.1f, %.1f)" % [r.vel.x, p.vel.x])
	check(m.world.get_cell(line.a_cell) == Blocks.AIR and m.world.get_cell(line.b_cell) == Blocks.AIR, "the other pin goes with it")
	run(m, 1.0)
	# the block a pin is stuck in: gone, and so is the line
	r.zip_until = 0.0
	var again := zip_line(m, r)
	check(again != null and m.zip.lines.size() == 1, "a new line")
	m.world.set_block(ZIP_A + Vector3i(0, 3, 0), Blocks.AIR)
	check(m.zip.lines.is_empty() and again != null and m.world.get_cell(again.a_cell) == Blocks.AIR and m.world.get_cell(again.b_cell) == Blocks.AIR, "destroying the block an anchor is pinned to destroys the line")
	end(m)


func test_zipline_rules_hold() -> void:
	## A rider's rules hold for the whole ride, not only at the first pin: a
	## respawn or a trip home takes the rat off its line; nobody rides while
	## printing, in a barrel or with the Giant Wheel; a block built across the
	## twine stops riders there (the line stays); a reloaded map lets every
	## rider go; and a rat keeps only so many lines up.
	var m := new_match()
	zip_yard(m)
	var r := arena_rat(m, 0, "scout")
	var line := zip_line(m, r)
	var board := func(mm: Match, who: Rat, on: ZiplineSystem.Line) -> void:
		who.zip_until = 0.0
		who.stun = 0.0
		who.position = on.a() + Vector3(0.8, -1.6, 0)
		who.vel = Vector3.ZERO
		mm.zip.try_board(who)
	board.call(m, r, line)
	run(m, 0.3)
	check(r.zip == line.id, "(riding)")
	m.respawn(r)
	var home := r.position
	run(m, 0.3)
	check(r.zip == -1 and line.riders.is_empty() and r.position.distance_to(home) < 2.5, "a respawn takes the rat off its line (and it stays home: %.1f away)" % r.position.distance_to(home))
	board.call(m, r, line)
	run(m, 0.3)
	m.send_home(r)
	run(m, 0.3)
	check(r.zip == -1 and line.riders.is_empty() and r.position.distance_to(home) < 2.5, "so does being sent home")
	# no boarding mid-print, no climbing into a cannon from a pin
	r.zip_until = 0.0
	r.position = line.point(7.0) - Vector3(0, Rat.HEIGHT + 0.3, 0)
	r.vel = Vector3(0, 4.0, 0)
	r.on_floor = false
	r.printing = 0.5
	m.zip._catch_rats()
	check(r.zip == -1, "a rat still coming out of a printer grabs no pin")
	r.printing = 0.0
	board.call(m, r, line)
	check(r.zip == line.id and m.siege.try_climb_in(r, Vector3i.ZERO).contains("clothesline") and r.in_barrel < 0, "a rider can't climb into a cannon")
	# a block built across the twine: riders are let go in front of it, the line stays
	var wall := Vector3i(line.point(9.0).floor())
	m.world.set_block(wall, Blocks.STONE)
	check(m.zip.lines.has(line.id), "a block across the twine does not snap the line")
	var n := 0
	while r.zip >= 0 and n < 600:
		m.step(DT)
		n += 1
	check(r.zip == -1 and r.position.x < float(wall.x) and not m.world.solid_point(r.center()), "the rider is let go in front of it (x %.1f, wall at %d)" % [r.position.x, wall.x])
	var p := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	n = 0
	var rode := false
	while n < 600 and (p.zip >= 0 or not rode):
		m.step(DT)
		rode = rode or p.zip >= 0
		n += 1
	check(rode and p.zip == -1 and p.pos.x < float(wall.x) and not m.world.solid_point(p.pos), "and so is cheese (x %.1f)" % p.pos.x)
	m.pickups.erase(p)
	m.world.set_block(wall, Blocks.AIR)
	run(m, 1.2)
	board.call(m, r, line)
	n = 0
	while r.zip >= 0 and n < 600:
		m.step(DT)
		n += 1
	check(r.position.distance_to(line.b()) < 3.0, "with the block dug out the line runs to its end again")
	# a reloaded map: the lines are gone, and nobody is left hanging
	run(m, 1.2)
	board.call(m, r, line)
	run(m, 0.4)
	var q := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	run(m, 0.3)
	check(r.zip == line.id and q.zip == line.id, "(a rat and a cheese riding)")
	m.zip.clear_orphans()
	check(m.zip.lines.is_empty() and r.zip == -1 and q.zip == -1, "clearing the lines lets every rider go")
	# only so many lines up per rat
	r.gadgets["zipline"] = 9
	var faces := [[Vector3i(0, 0, 1), 1], [Vector3i(0, 0, 1), 2], [Vector3i(0, 0, 1), 3], [Vector3i(0, 0, -1), 2], [Vector3i(0, 0, -1), 3]]
	var said := ""
	for f: Array in faces:
		said = zip_click(m, r, ZIP_A + Vector3i(0, int(f[1]), 0), f[0])
		if said != "":
			break
		said = zip_click(m, r, ZIP_B + Vector3i(0, int(f[1]), 0), f[0])
		if said != "":
			break
	check(m.zip.lines.size() == Config.ZIP_MAX_LINES and said.contains("%d" % Config.ZIP_MAX_LINES) and not m.zip.pending.has(r.id),
		"a rat keeps %d lines up at most (%d up; \"%s\")" % [Config.ZIP_MAX_LINES, m.zip.lines.size(), said])
	end(m)
	# Capture the Cheese: the Giant Wheel is too heavy for a pin, however you got on
	var c := ctc_match()
	zip_yard(c)
	var cr := arena_rat(c, 0, "scout")
	var cl := zip_line(c, cr)
	board.call(c, cr, cl)
	run(c, 0.2)
	check(cr.zip == cl.id, "(riding in Capture the Cheese)")
	c.capture.grab(c.capture.wheels[1], cr)
	c.step(DT)
	check(cr.zip == -1 and c.capture.carrying(cr), "a rider who takes the Giant Wheel drops off the line with it")
	end(c)


func test_zipline_sync() -> void:
	## Online: lines, riders and lone first pins travel in the snapshot; a
	## replica slides its pins between snapshots and rides its own rat.
	var m := new_match()
	zip_yard(m)
	var r := arena_rat(m, 0, "scout")
	var line := zip_line(m, r)
	r.gadgets["zipline"] = 1
	zip_click(m, r, ZIP_B + Vector3i(0, 3, 0), Vector3i(0, 0, 1))
	r.zip_until = 0.0
	r.position = line.a() + Vector3(0.8, -1.6, 0)
	m.zip.try_board(r)
	run(m, 0.4)
	var p := m.spawn_pickup("cheese", line.a() + Vector3(0.4, -0.3, 0), Vector3.ZERO)
	run(m, 0.2)
	check(p.zip == line.id and r.zip == line.id, "a rat and a cheese ride the server's line")
	var wire: Variant = bytes_to_var(var_to_bytes(m.zip.snapshot()))
	var c := new_match()
	c.replica = true
	var cr := c.spawn_rat(0, "scout", false)
	cr.id = r.id
	cr.net_local = true
	cr.zip = line.id   # (our own rat's line comes with the server's kick)
	c.zip.apply(wire)
	var cl: ZiplineSystem.Line = c.zip.lines.get(line.id)
	check(cl != null and cl.a_cell == line.a_cell and cl.b_cell == line.b_cell and cl.a_n == line.a_n and cl.team == 0 and cl.owner == r.id, "the line arrives as it is")
	check(cl != null and cl.riders.size() == 2 and c.zip.pending.has(r.id) and Vector3i(c.zip.pending[r.id]["cell"]) == ZIP_B + Vector3i(0, 3, 1), "with its riders, and the lone first pin")
	var rd := c.zip.rider_of(cr)
	var s0 := rd.s if rd != null else -1.0
	c.zip.glide(0.1)
	c.zip.pin(cr)
	check(rd != null and absf(rd.s - s0 - rd.v * 0.1) < 0.001 and absf(cr.position.x - cl.point(rd.s).x) < 0.001, "between snapshots the replica keeps its pins sliding and its own rat under one")
	cr.jumps_left = 0
	cr.slamming = true
	c.zip.told(cr, -1)
	check(cr.zip == -1 and cr.jumps_left == 1 and not cr.slamming, "told by the server it has let go, our rat has its double jump back (as on the host)")
	c.zip.told(cr, line.id)
	check(cr.zip == line.id, "(and told it is on again)")
	c.zip.apply(null)
	check(c.zip.lines.is_empty() and c.zip.pending.is_empty(), "no lines in a snapshot: none here either")
	end(c)
	end(m)


func new_match_cached() -> Match:
	## (an untouched copy of the default test map, for comparisons)
	if _cached == null:
		_cached = new_match({"goal": 50})
	return _cached


func end_cached() -> void:
	if _cached != null:
		end(_cached)
		_cached = null


func jump_height(m: Match) -> float:
	## How high a rat gets from a standing jump on the arena floor.
	var r := arena_rat(m, 0, "digger")
	for i in 20:
		r.step(DT)
	var y0 := r.position.y
	r.jump_pressed = true
	var top := y0
	for i in 400:
		r.step(DT)
		r.jump_pressed = false
		top = maxf(top, r.position.y)
	m.remove_rat(r)
	return top - y0


func test_modifiers() -> void:
	## The Modifiers drop-down: rule changes for the whole match.
	check(Mutators.MODIFIERS.size() == 11 and Mutators.LIST.size() == Mutators.EXTRAS.size() + 11 and Mutators.MODIFIERS.has("setup_phase"),
		"eleven modifiers (Setup Phase, Underdog, Cheese Rush and Abandoned Gizmos included), in their own list")
	var plain := new_match()
	flat_arena(plain, ARENA, 6)
	var base_jump := jump_height(plain)
	# Low Gravity
	var lg := new_match({"mutators": ["low_gravity"]})
	flat_arena(lg, ARENA, 6)
	var lg_jump := jump_height(lg)
	check(is_equal_approx(lg.gravity(), Config.LOW_GRAVITY) and lg_jump > base_jump * 2.0,
		"Low Gravity: jumps go much higher (%.1f vs %.1f blocks)" % [lg_jump, base_jump])
	# ...and the server's anti-cheat knows it: an honest low-gravity jump is fine
	var r := arena_rat(lg, 0, "scout")
	for i in 20:
		r.step(DT)
	var ac := AntiCheat.new()
	ac.log_violations = false
	var clock := 10000
	ac.reset(5, r, clock)
	r.jump_pressed = true
	var bad := ""
	for i in 300:
		r.step(DT)
		r.jump_pressed = false
		if i % 2 == 0:
			clock += 33
			var v := ac.check_move(5, r, r.position, clock)
			if v != "" and bad == "":
				bad = v
	check(bad == "", "and an honest low-gravity jump passes the server's checks (%s)" % bad)
	# Super Springs
	var ss := new_match({"mutators": ["super_springs"]})
	flat_arena(ss, ARENA, 6)
	ss.world.set_block(ARENA + Vector3i(0, -1, 0), Blocks.SPRING)
	var sr := arena_rat(ss, 0, "digger")
	sr.position.y += 2.0
	var launch := 0.0
	for i in 120:
		sr.step(DT)
		if sr.landed_on_spring:
			launch = sr.vel.y
			break
	check(absf(launch - Rat.SPRING_SPEED * Config.SUPER_SPRING) < 0.01,
		"Super Springs: launched at %.1f (the spring's own bounce, x Super Springs)" % launch)
	# TNT Madness
	var tm := new_match({"mutators": ["tnt_madness"]})
	var tr := tm.spawn_rat(0, "digger", false)
	check(tm.price(tr, "tnt") == maxi(1, roundi(ClassDefs.price(tr.cls, "tnt", false) * Config.TNT_MADNESS_PRICE))
		and tm.price(tr, "tnt") < ClassDefs.price(tr.cls, "tnt", false) and tm.price(tr, "jetpack") == ClassDefs.price(tr.cls, "jetpack", false),
		"TNT Madness: TNT costs %d instead of %d; the rest as usual" % [tm.price(tr, "tnt"), ClassDefs.price(tr.cls, "tnt", false)])
	# Class Roulette
	var cr := new_match({"mutators": ["class_roulette"]})
	var classes := {}
	for i in 4:
		var rr := cr.spawn_rat(i % 2, ClassDefs.ORDER[i], true)
		classes[rr.id] = rr.class_id
	cr.extras.roulette()
	var changed := 0
	for rr in cr.rats:
		changed += 1 if rr.class_id != classes[rr.id] and ClassDefs.ORDER.has(rr.class_id) else 0
	check(changed == 4, "Class Roulette: everyone becomes a different class (%d of 4)" % changed)
	cr.time = 0.0
	cr.extras._roulette_next = 0.5
	for i in 40:
		cr.extras.step(DT)
	check(cr.extras.roulettes == 2, "and it spins on its own")
	# Scrap Rush
	var sc := new_match({"mutators": ["scrap_rush"]})
	flat_arena(sc, ARENA, 6)
	var miner := arena_rat(sc, 0, "digger")
	var cell := ARENA + Vector3i(0, 0, -2)
	sc.world.set_block(cell, Blocks.SCRAP)
	var s0 := miner.scrap
	for i in 40:
		miner.dig_cd = 0.0
		sc.try_dig(miner, cell)
		if sc.world.get_cell(cell) == Blocks.AIR:
			break
	check(miner.scrap - s0 == Config.BASE_SCRAP_PER_BLOCK * Config.SCRAP_RUSH, "Scrap Rush: a scrap block is worth %d" % (miner.scrap - s0))
	# Fragile World
	var fw := new_match({"mutators": ["fragile_world"]})
	check(fw.hits_for(null, Vector3i.ZERO, Blocks.OBSIDIAN) == 1 and fw.hits_for(null, Vector3i.ZERO, Blocks.STONE) == 1
		and fw.hits_for(null, Vector3i.ZERO, Blocks.BEDROCK) == int(Blocks.HITS[Blocks.BEDROCK]),
		"Fragile World: everything breaks in one hit (bedrock and bases still don't)")
	# Cheese Rain
	var rain := new_match({"mutators": ["cheese_rain"]})
	var n := rain.extras.rain_cheese()
	check(n >= 1 and rain.pickups.size() == n and rain.pickups[0].pos.y > VoxelWorld.SY - 4, "Cheese Rain: %d cheese appear high in the sky" % n)
	for i in int(8.0 / DT):
		rain._step_pickups(DT)
	var landed := true
	for p in rain.pickups:
		landed = landed and p.vel.length() < 0.01 and p.pos.y < VoxelWorld.SY - 10
	check(landed, "and fall to the ground")
	for mm in [plain, lg, ss, tm, cr, sc, fw, rain]:
		end(mm)


func test_cat_attack() -> void:
	## Cat Attack: a paw's shadow over a rat in the open, then a slam that
	## squishes everyone under it - cheese dropped on the spot, home after a
	## moment - and breaks nothing.
	check(Mutators.EXTRAS.has("cat_attack"), "Cat Attack is one of the Extras")
	var m := new_match({"goal": 50, "mutators": ["cat_attack"]})
	check(m.cats.enabled(), "switched on from the settings")
	flat_arena(m, ARENA, 6)
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			for y in range(ARENA.y, VoxelWorld.SY):
				m.world.set_block(Vector3i(ARENA.x + dx, y, ARENA.z + dz), Blocks.AIR)   # open sky over the arena
	var a := arena_rat(m, 0, "digger")
	a.carried = 2
	var near := arena_rat(m, 1, "scout", Vector3(1.2, 0, 0))
	var far := arena_rat(m, 1, "builder", Vector3(5.5, 0, 0))
	for i in 10:
		for r in [a, near, far]:
			r.step(DT)
	check(m.cats.open_sky(a.position) and m.cats.pick_target() != null, "a rat in the open can be picked")
	var blocks_before := count_blocks(m, Blocks.STONE)
	var spot := a.position
	m.cats.next_in = 999.0
	var paw := m.cats.swipe(spot)
	check(paw != null and paw.height() > 20.0, "the paw starts high above, its shadow on the ground")
	var marked := false
	for mk in m.markers:
		marked = marked or String(mk["text"]) == "CAT!"
	check(not marked, "no CAT! HUD marker: the shadow is the warning")
	var t := 0.0
	while not paw.slammed and t < 10.0:
		m.cats.step(DT)
		t += DT
	check(absf(t - Config.CAT_WARN) < 0.1, "it slams after %.1f s" % t)
	check(a.carried == 0 and m.cats.is_squished(a) and a.stun > 0.0, "the rat under it is squished: flattened, its cheese dropped")
	var dropped := 0
	for pk in m.pickups:
		dropped += 1 if pk.kind == "cheese" and pk.pos.distance_to(spot) < 2.0 else 0
	check(dropped == 2, "the cheese stays where it was squished (%d)" % dropped)
	check(m.cats.is_squished(near), "so is a rat right beside it")
	check(not m.cats.is_squished(far), "but not one out of reach")
	check(count_blocks(m, Blocks.STONE) == blocks_before, "the paw breaks nothing")
	for i in int((Config.CAT_SQUISH + 0.2) / DT):
		m.cats.step(DT)
	check(a.position.distance_to(MapGenerator.spawn_point(0, a.id % 16)) < 2.0 and not m.cats.is_squished(a), "then it's back at its base")
	# under a roof, or at home: safe
	var roof := arena_rat(m, 0, "scout", Vector3(-3.0, 0, -3.0))
	m.world.set_block(Vector3i(roof.position) + Vector3i(0, 4, 0), Blocks.STONE)
	check(not m.cats.open_sky(roof.position), "a rat under cover can't be picked")
	var home := m.spawn_rat(1, "digger", true)
	check(m.in_base(home) and m.cats.pick_target() != home, "nor one at its base")
	# bots run out from under the shadow
	var bot := m.spawn_rat(0, "scout", true)
	var brain: BotBrain = m.bots[-1]
	bot.position = far.position + Vector3(0, 0, -2.0)
	var p2 := m.cats.swipe(bot.position + Vector3(0.5, 0, 0))
	brain.think(DT)
	check(p2 != null and bot.wish.x < -0.3, "a bot runs out from under it (%s)" % str(bot.wish))
	# online: the paws go in the snapshot
	var ns := NetServer.new()
	ns.m = m
	var snap := ns._snapshot(true)
	ns.free()
	check(snap.get("ca") is Array and (snap["ca"] as Array).size() == m.cats.list.size(), "players' games get the paws")
	# on its own
	var m2 := new_match({"goal": 50, "mutators": ["cat_attack"]})
	var r2 := m2.spawn_rat(0, "digger", true)
	r2.position = MapGenerator.spawn_point(0) + Vector3(25, 0, 25)
	r2.position.y = m2.meteors.surface(floori(r2.position.x), floori(r2.position.z))
	m2.time = 0.0
	m2.cats.next_in = 0.1
	for i in 30:
		m2.cats.step(DT)
	check(m2.cats.swipes == 1, "it swipes on its own when the time comes")
	end(m2)
	end(m)


func test_gloves_grab_hazards() -> void:
	## Grapple Gloves also take lit Mobile TNT and Wind-up Decoys (fuses keep
	## burning) and throw them back, and yank loose cheese into your arms.
	var m := new_match()
	flat_arena(m, ARENA, 9)
	var a := arena_rat(m, 0, "digger")
	var foe := arena_rat(m, 1, "scout", Vector3(0, 0, -8.0))
	a.gear = "gloves"
	a.yaw = 0.0   # (facing -Z)
	run(m, 0.2)
	# an enemy's lit stick lands at our feet: catch it...
	var stick := m.dynamite.spawn(a.center() + Vector3(0, 0, -1.2), Vector3.ZERO, foe.id, 2.0)
	check(m.grapple.try_grab(a) == "" and a.held_obj == "tnt" and stick.held_by == a.id, "the gloves catch a lit stick of TNT")
	check(a.hands_full() and a.holding < 0, "hands full, no teammate in them")
	run(m, 0.5)
	check(stick.pos.distance_to(GrappleSystem.hold_point(a)) < 0.5, "it rides overhead")
	check(stick.fuse < 1.6, "and its fuse keeps burning (%.2f s left)" % stick.fuse)
	# ...and whip it back
	check(m.grapple.throw_held(a, Vector3(0, 0.2, -1).normalized(), 0.6) == "", "throw it back")
	check(a.held_obj == "" and stick.held_by == -1 and stick.owner == a.id and stick.vel.z < -10.0, "it flies off, the thrower's now (%s)" % stick.vel)
	run(m, 0.3)
	check(stick.pos.z < a.position.z - 4.0, "well away from us")
	run(m, 2.0)
	check(not m.dynamite.sticks.has(stick), "and goes off over there")
	# a wind-up: grab it, carry it, throw it the other way
	a.gear_cd = 0.0
	a.stun = 0.0
	a.knock = 0.0
	a.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	a.vel = Vector3.ZERO
	run(m, 0.3)
	var w := m.windup.spawn(1, foe.id, "scout", "Decoy", a.position + Vector3(0, 0, -1.3), Vector3(0, 0, 1))
	check(m.grapple.try_grab(a) == "" and a.held_obj == "windup" and w.held_by == a.id, "the gloves pick up a Wind-up Decoy")
	var fuse := w.fuse
	run(m, 0.5)
	check(w.body.position.distance_to(GrappleSystem.hold_point(a)) < 0.5 and w.fuse < fuse - 0.4, "it rides overhead, still ticking")
	m.grapple.throw_held(a, Vector3(0, 0, -1), 0.5)
	check(w.held_by == -1 and a.held_obj == "" and w.dir.z < -0.9, "thrown: it marches on the way it flew")
	m.windup.remove(w)
	# a carrier who gets bonked drops what it holds
	a.gear_cd = 0.0
	var s2 := m.dynamite.spawn(a.center() + Vector3(0, 0, -1.0), Vector3.ZERO, foe.id, 5.0)
	check(m.grapple.try_grab(a) == "" and s2.held_by == a.id, "grab another")
	a.stun = 1.0
	m.step(DT)
	check(s2.held_by == -1 and a.held_obj == "", "stunned: it drops")
	m.dynamite.sticks.erase(s2)
	a.stun = 0.0
	# loose cheese up on a ledge: yanked into our arms
	run(m, 0.5)
	a.gear_cd = 0.0
	a.carried = 0
	for dx in range(-1, 2):
		m.world.set_block(ARENA + Vector3i(dx, 1, -4), Blocks.STONE)
	var pk := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 2.2, -3.5), Vector3.ZERO)
	pk.from_team = 1
	run(m, 0.5)
	check(m.grapple.try_grab(a) == "" and pk.relay_to == a.id and pk.yank, "the gloves yank loose cheese off a ledge")
	for i in 90:
		m.step(DT)
		if a.carried > 0:
			break
	check(a.carried == 1 and not m.pickups.has(pk), "it flies into our arms")
	check(a.relay_t == 0.0, "(a yank is no Relay Boost)")
	check(a.gear_cd > 0.0 and a.gear_cd <= Config.GRAB_YANK_COOLDOWN, "a short recharge after a yank")
	# behind a wall: no yank
	a.gear_cd = 0.0
	var hid := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.3, 4.5), Vector3.ZERO)
	for dx in range(-2, 3):
		for dy in 4:
			m.world.set_block(ARENA + Vector3i(dx, dy, 3), Blocks.STONE)
	a.yaw = PI
	run(m, 0.3)
	check(m.grapple.try_grab(a) != "" and hid.relay_to == -1, "nothing is yanked through a wall")
	# online: what the gloves hold goes in the player's private data
	a.gear_cd = 0.0
	a.yaw = 0.0
	var s3 := m.dynamite.spawn(a.center() + Vector3(0, 0, -1.0), Vector3.ZERO, foe.id, 5.0)
	m.grapple.try_grab(a)
	var ns := NetServer.new()
	ns.m = m
	var ho: Array = ns._private(a)["ho"]
	check(ho[0] == "tnt" and int(ho[1]) == s3.uid, "players' games are told what their gloves hold")
	ns.free()
	end(m)


func _glide_from(m: Match, r: Rat, height: float, each := Callable()) -> Vector2:
	## Drop `r` from `height` above the gallery floor facing +X; returns
	## [blocks travelled along X, seconds in the air].
	r.position = Vector3(ARENA) + Vector3(0.5, height, 0.5)
	r.vel = Vector3.ZERO
	r.on_floor = false
	r.yaw = -PI / 2.0
	var t := 0.0
	while t < 12.0:
		if each.is_valid():
			each.call()
		r.step(DT)
		t += DT
		if r.on_floor:
			break
	return Vector2(r.position.x - (float(ARENA.x) + 0.5), t)


func test_paper_airplane() -> void:
	## Paper Airplane gear: two states, switched with the gear key. Open, every
	## fall glides; closed, a fall is a fall. Cheese makes the glide steeper,
	## Low Gravity longer.
	var m := new_match()
	flat_arena(m, ARENA, 4)
	for dx in range(-3, 60):
		for dz in range(-3, 4):
			m.world.set_block(ARENA + Vector3i(dx, -1, dz), Blocks.STONE)
			for dy in 13:
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var r := arena_rat(m, 0, "digger")
	r.scrap = 40
	check(ClassDefs.shop_item("glider").get("kind") == "gear" and ClassDefs.GEAR.has("glider"), "the Paper Airplane is gear in the workshop")
	check(int(ClassDefs.shop_item("glider")["cost"]) >= 10 and int(ClassDefs.shop_item("glider")["cost"]) <= 12, "for 10-12 scrap")
	r.position = Vector3(m.spawn_point(0, 0))
	if m.can_shop(r):
		check(m.try_buy(r, "glider") == "" and r.gear == "glider", "bought and worn")
	r.gear = "glider"
	r.step(DT)
	check(not r.glider_open, "it starts closed")
	# closed: an ordinary fall, jump held or not
	var plain := _glide_from(m, r, 10.0)
	check(plain.x < 0.5 and not r.gliding, "closed: an ordinary fall (%.1f blocks)" % plain.x)
	r.jump_held = true
	var held := _glide_from(m, r, 10.0)
	r.jump_held = false
	check(held.x < 0.5, "closed, holding jump changes nothing (%.1f blocks)" % held.x)
	# the gear key opens it
	r.gear_pressed = true
	r.step(DT)
	check(r.glider_open, "the gear key opens it")
	var worst := [0.0]
	var empty := _glide_from(m, r, 10.0, func() -> void: worst[0] = minf(worst[0], r.vel.y))
	check(worst[0] >= -r.glide_sink() - 0.01, "never sinks faster than %.1f blocks/s (%.2f)" % [r.glide_sink(), worst[0]])
	check(empty.x > 20.0 and empty.y > 3.0, "open: every fall glides, no button held - %.1f blocks in %.1f s" % [empty.x, empty.y])
	r.down_held = true
	var down := _glide_from(m, r, 10.0)
	r.down_held = false
	check(down.x > 20.0, "open stays open: no third, folded state (%.1f blocks)" % down.x)
	r.carried = 1
	var loaded := _glide_from(m, r, 10.0)
	check(loaded.x < empty.x * 0.6 and loaded.y < empty.y * 0.6, "with cheese the glide is much steeper (%.1f vs %.1f blocks)" % [loaded.x, empty.x])
	r.carried = 0
	# Low Gravity sends it further
	r.gravity_scale = 0.5
	var floaty := _glide_from(m, r, 10.0)
	r.gravity_scale = 1.0
	check(floaty.x > empty.x * 1.4 or floaty.x > 55.0, "Low Gravity glides further (%.1f blocks)" % floaty.x)
	# a launch (spring, cannon) keeps its speed and bleeds it off slowly
	var fast := _glide_from(m, r, 6.0, func() -> void:
		if r.position.y > float(ARENA.y) + 5.9:
			r.vel = Vector3(25.0, 0.0, 0.0))
	check(fast.x > 30.0, "a fast launch carries a glide much further (%.1f blocks from 6 high)" % fast.x)
	# it steers toward where you look
	_glide_from(m, r, 6.0, func() -> void: r.yaw = PI)   # (looking +Z)
	check(r.position.z > float(ARENA.z) + 2.0, "a glide banks toward the view (%.1f)" % (r.position.z - ARENA.z))
	# online: the open state and the glide both travel in the snapshot
	var dec0: Array = NetCodec.decode_rats(NetCodec.encode_rats([r]), {})
	check((int(dec0[0][4]) & 128) != 0, "open travels in the snapshot, so others see the plane held up")
	r.position = Vector3(ARENA) + Vector3(0.5, 10.0, 0.5)
	r.vel = Vector3.ZERO
	r.on_floor = false
	for i in 20:
		r.step(DT)
	check(r.gliding, "gliding")
	var dec: Array = NetCodec.decode_rats(NetCodec.encode_rats([r]), {})
	check((int(dec[0][4]) & 64) != 0, "the wings go out in the snapshot")
	# the gear key closes it again; taking other gear closes it too
	r.gear_pressed = true
	r.step(DT)
	check(not r.glider_open and not r.gliding, "the gear key closes it: a fall again")
	r.glider_open = true
	r.gear = "jetpack"
	r.step(DT)
	check(not r.glider_open, "other gear: the airplane is put away closed")
	r.gear = "glider"
	end(m)
	var ctx := _ac_arena()
	var am: Match = ctx[0]
	var ar: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	ar.gear = "glider"
	ar.position = Vector3(ARENA) + Vector3(0.5, 22.0, 0.5)
	ar.vel = Vector3.ZERO
	ac.reset(7, ar, clock[0])
	ar.glider_open = true
	var bad := _ac_play(ar, ac, clock, 8.0, func(_i: int) -> void:
		ar.yaw += Config.GLIDER_TURN * DT)   # (circling down inside the open column)
	check(bad.is_empty() and ar.position.y < float(ARENA.y) + 6.0, "a long glide down passes the anti-cheat %s (ended %.1f up)" % [str(bad), ar.position.y - ARENA.y])
	end(am)


func test_grapple_gloves() -> void:
	## Rat Grapple Gloves: grab a teammate (never an enemy), carry them
	## slower, charge-throw them, and they can wriggle free.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var a := arena_rat(m, 0, "digger")
	var mate := arena_rat(m, 0, "scout", Vector3(0, 0, -1.0))
	var foe := arena_rat(m, 1, "scout", Vector3(1.0, 0, 0))
	for i in 10:
		for r in [a, mate, foe]:
			r.step(DT)
	check(ClassDefs.shop_item("gloves").get("kind") == "gear" and ClassDefs.GEAR.has("gloves"), "the gloves are gear in the workshop")
	check(m.grapple.try_grab(a) != "" and a.holding < 0, "no gloves, no grab")
	a.gear = "gloves"
	mate.position = Vector3(ARENA) + Vector3(0.5, 0, -6.0)
	check(m.grapple.try_grab(a).contains("enemies") and a.holding < 0 and foe.held_by < 0, "an enemy can't be grabbed")
	mate.position = a.position + Vector3(0, 0, -1.0)
	mate.carried = 2
	var walk := a.move_speed()
	check(m.grapple.try_grab(a) == "" and a.holding == mate.id and mate.held_by == a.id, "J grabs the teammate in reach")
	check(a.move_speed() < walk * 0.85, "the carrier walks slower (%.1f vs %.1f)" % [a.move_speed(), walk])
	a.wish = Vector3(1, 0, 0)
	for i in 30:
		m.step(DT)
	a.wish = Vector3.ZERO
	check(mate.position.distance_to(GrappleSystem.hold_point(a)) < 0.3 and mate.carried == 2, "they ride overhead, still holding their cheese")
	# the arc preview, then the throw
	var arc := GrappleSystem.predict(m.world, a, Vector3(0, 0, -1), 1.0, 16)
	check(arc.size() >= 4 and arc[-1].distance_to(a.position) > 4.0, "charging shows the arc they'll fly (%d points, landing %.1f blocks away)" % [arc.size(), arc[-1].distance_to(a.position)])
	m.grapple.throw_held(a, Vector3(0, 0, -1), 1.0)
	check(a.holding < 0 and mate.held_by < 0 and mate.vel.length() > Config.THROW_MAX_SPEED * 0.9, "a full charge throws them hard (%.1f)" % mate.vel.length())
	var weak := GrappleSystem.throw_velocity(Vector3(0, 0, -1), 0.0).length()
	check(weak < GrappleSystem.throw_velocity(Vector3(0, 0, -1), 1.0).length() * 0.6, "a tap is a gentle toss")
	for i in 120:
		m.step(DT)
	# a cooldown after letting go, then grab again; three quick jumps break free
	mate.position = a.position + Vector3(0, 0, -1.0)
	mate.vel = Vector3.ZERO
	var said := m.grapple.try_grab(a)
	check(said.contains("recharging") and a.holding < 0, "after a throw the gloves need a moment (%s)" % said)
	var ns0 := NetServer.new()
	ns0.m = m
	check(absf(float(ns0._private(a)["gc"]) - a.gear_cd) < 0.01 and a.gear_cd > 0.0, "players' games are told the gloves' cooldown")
	ns0.free()
	run(m, Config.GRAB_COOLDOWN)
	mate.position = a.position + Vector3(0, 0, -1.0)
	mate.vel = Vector3.ZERO
	check(m.grapple.try_grab(a) == "", "%.0f s later: grab again" % Config.GRAB_COOLDOWN)
	for i in 3:
		mate.jump_pressed = true
		m.step(0.1)
	check(mate.held_by < 0 and a.holding < 0, "three quick jumps break free")
	# slow jumps don't
	a.gear_cd = 0.0
	mate.position = a.position + Vector3(0, 0, -1.0)
	m.grapple.try_grab(a)
	for i in 3:
		mate.jump_pressed = true
		m.step(0.6)
	check(mate.held_by == a.id, "but slow ones don't")
	# a carrier who gets bonked drops them
	foe.bonk_cd = 0.0
	foe.position = a.position + Vector3(1.0, 0, 0)
	m.try_bonk(foe, a)
	m.step(DT)
	check(mate.held_by < 0 and a.holding < 0, "a bonked carrier drops them")
	# a carried bot wriggles free on its own
	var bot := m.spawn_rat(0, "builder", true)
	bot.position = a.position + Vector3(0, 0, -1.0)
	a.gear_cd = 0.0
	m.grapple.try_grab(a)
	var t := 0.0
	while bot.held_by >= 0 and t < 10.0:
		m.step(DT)
		t += DT
	check(bot.held_by < 0 and t <= Config.BOT_BREAK_FREE + 0.2, "a carried bot wriggles free after %.1f s" % t)
	# online: carrying and being carried go in the player's private data
	var ns := NetServer.new()
	ns.m = m
	mate.position = a.position + Vector3(0, 0, -1.0)
	a.gear_cd = 0.0
	m.grapple.try_grab(a)
	check(int(ns._private(a)["hd"]) == mate.id and int(ns._private(mate)["hb"]) == a.id, "players' games are told who carries whom")
	ns.free()
	end(m)


func test_bot_names_and_hats() -> void:
	## Bots get a cheesy name from the list (no two alike in a match) and a
	## random hat; both follow the match seed.
	var m := new_match({"team_size": 8})
	for i in 16:
		m.spawn_rat(i % 2, "digger", true)
	var names := {}
	var hats := {}
	var bots := 0
	for r in m.rats:
		if r.is_bot:
			bots += 1
			names[r.display_name] = true
			hats[r.hat] = true
			check(Match.BOT_NAMES.has(r.display_name) and Hats.LIST.has(r.hat) and r.hat != "", "%s wears a %s" % [r.display_name, Hats.NAMES.get(r.hat, "?")])
	check(bots >= 8 and names.size() == bots, "%d bots, %d different names" % [bots, names.size()])
	check(hats.size() >= 3, "the hats vary (%d kinds)" % hats.size())
	check(Match.BOT_NAMES.size() >= 108 and Match.BOT_NAMES.has("Gandalf the Whey") and Match.BOT_NAMES.has("Nacho Business"), "the cheese names are on the list")
	var again := new_match({"team_size": 8})
	for i in 16:
		again.spawn_rat(i % 2, "digger", true)
	var same := true
	for k in mini(m.rats.size(), again.rats.size()):
		same = same and m.rats[k].display_name == again.rats[k].display_name and m.rats[k].hat == again.rats[k].hat
	check(same, "the same seed gives the same names and hats")
	end(again)
	end(m)


func test_setup_phase() -> void:
	## The Setup Phase modifier: a wall down the middle for 75 s, 20 scrap
	## each, no cheese, Scouts through 30 s in, then a buzzer and normal rules.
	var plain := new_match({"goal": 50})
	var cheese0 := plain.world.cheese_cells.size()
	end(plain)
	var m := new_match({"goal": 50, "mutators": ["setup_phase"]})
	var s := m.setup_phase
	var x0 := SetupPhase.x0()
	check(s.active and is_equal_approx(s.left, Config.SETUP_TIME), "the match opens in setup (%.0f s)" % s.left)
	var wall_ok := true
	for y in [1, 10, MapGenerator.GROUND, VoxelWorld.SY - 1]:
		for z in [0, 40, VoxelWorld.SZ - 1]:
			for x in [x0, x0 + 1]:
				wall_ok = wall_ok and m.world.get_cell(Vector3i(x, y, z)) == Blocks.SETUP_WALL
	check(wall_ok, "a gray wall two blocks thick from the bedrock to the sky, edge to edge")
	check(m.world.cheese_cells.is_empty() and cheese0 > 0, "no cheese during setup (%d waiting)" % cheese0)
	# nobody through, under or over it
	var d := m.spawn_rat(0, "digger", false)
	# the setup scrap: every rat, once, as spending money (never banked)
	var paid := d.scrap
	s.kit(d)
	check(paid >= Config.SETUP_STIPEND and d.scrap == paid and d.scrap_held == 0, "a rat gets %d setup scrap, once, not counted as banked (%d)" % [Config.SETUP_STIPEND, paid])
	check(Config.SETUP_TIME <= 75.0 and Config.SETUP_SCOUT_AT <= 30.0, "setup lasts %.0f s, Scouts cross at %.0f s" % [Config.SETUP_TIME, Config.SETUP_SCOUT_AT])
	var at_wall := Vector3(x0 + 0.5, MapGenerator.GROUND + 2.0, 40.5)
	check(d.blocked_at(at_wall) and d.blocked_at(Vector3(x0 + 0.5, VoxelWorld.SY + 6.0, 40.5)), "a rat can't stand in it, even above the top of the world")
	d.position = Vector3(x0 - 0.5, MapGenerator.GROUND + 1.0, 40.5)
	d.dig_cd = 0.0
	m.try_dig(d, Vector3i(x0, MapGenerator.GROUND + 1, 40))
	m.blast(Vector3(x0 - 0.5, MapGenerator.GROUND + 1.0, 40.5), 3.0, 20.0)
	check(m.world.get_cell(Vector3i(x0, MapGenerator.GROUND + 1, 40)) == Blocks.SETUP_WALL, "it can't be dug or blasted")
	# Scouts through from 1:00
	var scout := m.spawn_rat(1, "scout", false)
	m.step(DT)
	check(not scout.wall_pass and scout.blocked_at(at_wall), "a Scout can't cross before 1:00")
	s.left = Config.SETUP_TIME - Config.SETUP_SCOUT_AT - 0.1
	m.step(DT)
	check(scout.wall_pass and not scout.blocked_at(at_wall) and not d.wall_pass, "from 1:00 a Scout walks through (and only Scouts)")
	# an enemy Scout on our side: the alarm (once), no attacking, its traps marked
	var kinds: Array = []
	m.fx.connect(func(k: String, _p: Vector3, data: Variant) -> void: kinds.append([k, data]))
	flat_arena(m, ARENA, 6)   # (ARENA is on Blue's half)
	check(SetupPhase.side(Vector3(ARENA)) == 0, "the test arena is on Blue's side")
	scout.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	d.position = Vector3(ARENA) + Vector3(1.5, 0, 0.5)
	m.step(DT)
	m.step(DT)
	var alarms := kinds.filter(func(e: Array) -> bool: return e[0] == "scout_alarm")
	check(alarms.size() == 1 and int(alarms[0][1]) == 0, "the defending team's alarm goes off once")
	scout.bonk_cd = 0.0
	check(not m.try_bonk(scout, d), "a Scout can't attack during setup")
	scout.gadgets["trap"] = 3
	var trap_cell := ARENA + Vector3i(-2, 0, 0)
	check(m.try_place_gadget(scout, trap_cell, "trap") == "", "but can lay traps on the enemy side")
	var marked := false
	for mk in m.markers:
		marked = marked or (String(mk["text"]) == "Trap!" and int(mk["team"]) == 0)
	check(marked, "and the defenders see them marked")
	# a defender bonks the Scout: it drops everything and goes home
	scout.mats["stone"] = 4
	var piles := m.pickups.size()
	d.bonk_cd = 0.0
	check(m.try_bonk(d, scout), "a defender can bonk the enemy Scout")
	check(scout.position.distance_to(MapGenerator.spawn_point(1, scout.id % 16)) < 2.0 and scout.gadgets.is_empty() and int(scout.mats["stone"]) == 0,
		"it's sent home without its inventory")
	var pile: Match.Pickup = m.pickups[-1] if m.pickups.size() > piles else null
	check(pile != null and pile.kind == "stash" and int(pile.mats.get("g:trap", 0)) == 2 and int(pile.mats.get("stone", 0)) == 4,
		"which falls where it was caught, gadgets and all")
	# teleporters can't carry anyone across during setup
	check(not s.teleport_ok(Vector3i(10, 30, 10), Vector3i(VoxelWorld.SX - 10, 30, 10)) and s.teleport_ok(Vector3i(10, 30, 10), Vector3i(20, 30, 30)),
		"no teleporting across the wall during setup")
	# the last ten seconds, then the buzzer, the wall goes and the cheese comes
	kinds.clear()
	s.left = 10.5
	var t := 0.0
	while s.active and t < 15.0:
		m.step(DT)
		t += DT
	var ticks := kinds.filter(func(e: Array) -> bool: return e[0] == "setup_tick").size()
	check(ticks == Config.SETUP_COUNTDOWN and kinds.any(func(e: Array) -> bool: return e[0] == "setup_end"), "a tick for each of the last %d seconds, then the buzzer (%d ticks)" % [Config.SETUP_COUNTDOWN, ticks])
	var wall_left := 0
	for y in [1, 10, MapGenerator.GROUND, VoxelWorld.SY - 1]:
		for z in [0, 40, VoxelWorld.SZ - 1]:
			wall_left += 1 if m.world.get_cell(Vector3i(x0, y, z)) == Blocks.SETUP_WALL else 0
	check(wall_left == 0 and m.world.barrier_x == -1 and not d.blocked_at(Vector3(x0 + 0.5, VoxelWorld.SY + 6.0, 40.5)), "the wall is gone")
	check(m.world.cheese_cells.size() == cheese0, "and the cheese is out (%d of %d)" % [m.world.cheese_cells.size(), cheese0])
	check(is_equal_approx(m.play_time(), maxf(0.0, m.time - Config.SETUP_TIME)), "the extras' clocks start after setup")
	end(m)
	# bots build on their own side; online, players get the time left
	var b := new_match({"goal": 50, "mutators": ["setup_phase"], "team_size": 2})
	for team in 2:
		b.spawn_rat(team, "digger", true)
		b.spawn_rat(team, "builder", true)
	check(int(b.rats[0].gadgets.get("highway", 0)) >= 1, "bots get a building kit")
	var roads0 := count_blocks(b, Blocks.HIGHWAY) + count_blocks(b, Blocks.CONV_XP) + count_blocks(b, Blocks.CONV_XN) + count_blocks(b, Blocks.CONV_ZP) + count_blocks(b, Blocks.CONV_ZN)
	for i in int(30.0 / (1.0 / 30.0)):
		b.step(1.0 / 30.0)
	var roads1 := count_blocks(b, Blocks.HIGHWAY) + count_blocks(b, Blocks.CONV_XP) + count_blocks(b, Blocks.CONV_XN) + count_blocks(b, Blocks.CONV_ZP) + count_blocks(b, Blocks.CONV_ZN)
	check(roads1 >= roads0 + 8, "bots lay highways and conveyors during setup (%d -> %d)" % [roads0, roads1])
	var crossed := false
	for r in b.rats:
		crossed = crossed or SetupPhase.side(r.position) != r.team
	check(not crossed, "and stay on their own side")
	var ns := NetServer.new()
	ns.m = b
	check(ns._snapshot(true).get("su") is float, "players' games get the time left")
	ns.free()
	end(b)


func test_additive_momentum() -> void:
	## Springs, conveyors, highways and dashes add to a rat's speed instead of
	## replacing it; extra speed bleeds off gradually; nothing clips through walls.
	var m := new_match()
	flat_arena(m, ARENA, 7)
	var r := arena_rat(m, 0, "scout")
	for i in 20:
		r.step(DT)
	# a dash on top of a run is faster than a dash from standing
	r.wish = Vector3(1, 0, 0)
	for i in 30:
		r.step(DT)
	var run := Vector2(r.vel.x, r.vel.z).length()
	r.dash_pressed = true
	r.stamina = 100.0
	r.dash_cd = 0.0
	r.step(DT)
	var dashed := Vector2(r.vel.x, r.vel.z).length()
	check(dashed > Rat.DASH_SPEED + run * Config.DASH_KEEP * 0.9, "a dash adds to your running speed (%.1f, running %.1f)" % [dashed, run])
	# ...but it's a burst, not a glide: back to running pace in about half a second
	var back := 0.0
	while Vector2(r.vel.x, r.vel.z).length() > run + 0.6 and back < 3.0:
		r.step(DT)
		back += DT
	check(back < 0.8, "a dash's extra speed is gone in %.2f s" % back)
	# springs: always the same bounce, so a chain of them follows its chalk path
	check(is_equal_approx(Rat.spring_launch(), Rat.SPRING_SPEED) and is_equal_approx(Rat.spring_launch(Config.SUPER_SPRING), Rat.SPRING_SPEED * Config.SUPER_SPRING),
		"a spring's bounce is fixed (%.1f, x Super Springs %.1f)" % [Rat.spring_launch(), Rat.spring_launch(Config.SUPER_SPRING)])
	# extra speed glides off instead of stopping dead; normal walking still stops promptly
	r.position = Vector3(ARENA) + Vector3(-5.5, 0, 0.5)
	r.vel = Vector3(20.0, 0, 0)
	r.wish = Vector3.ZERO
	r.on_floor = true
	r.step(DT)
	check(Vector2(r.vel.x, r.vel.z).length() > 15.0, "a fast rat keeps most of its speed for a moment")
	# a conveyor's speed adds to walking
	m.world.set_block(ARENA + Vector3i(0, 0, 3), Blocks.CONV_XP)
	m.world.set_block(ARENA + Vector3i(1, 0, 3), Blocks.CONV_XP)
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 3.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3(1, 0, 0)
	for i in 20:
		r.step(DT)
	check(r.vel.x > r.move_speed() * 0.9 + Config.CONVEYOR_SPEED * 0.8, "walking along a conveyor adds its speed (%.1f)" % r.vel.x)
	# the fastest rat still can't pass through a wall
	for y in range(0, 3):
		for z in range(-3, 4):
			m.world.set_block(ARENA + Vector3i(4, y, z), Blocks.STONE)
	r.position = Vector3(ARENA) + Vector3(2.5, 0, 0.5)
	r.vel = Vector3(500.0, 0, 0)
	r.wish = Vector3(1, 0, 0)
	for i in 10:
		r.step(DT)
	check(r.position.x < ARENA.x + 4.0 and Vector2(r.vel.x, r.vel.z).length() <= Config.MAX_RUN_SPEED + 0.01, "a rat at any speed stops at the wall (x %.2f)" % (r.position.x - ARENA.x))
	end(m)


func test_review_fixes_setup_gloves() -> void:
	## Fixes from the code review of the Setup Phase, gloves, cat and momentum.
	var plain := new_match({"goal": 50})
	var cheese0 := plain.world.cheese_cells.size()
	end(plain)
	var m := new_match({"goal": 50, "mutators": ["setup_phase"]})
	var x0 := SetupPhase.x0()
	var holes := 0
	for y in range(1, VoxelWorld.SY):
		for z in VoxelWorld.SZ:
			for x in [x0, x0 + 1]:
				holes += 0 if m.world.get_cell(Vector3i(x, y, z)) == Blocks.SETUP_WALL else 1
	check(holes == 0, "the wall has no diggable holes where cheese was (%d)" % holes)
	# a Scout crossing at 1:05 passes the server's checks
	var scout := m.spawn_rat(1, "scout", false)
	m.setup_phase.left = Config.SETUP_TIME - Config.SETUP_SCOUT_AT - 5.0
	m.step(DT)
	var ac := AntiCheat.new()
	ac.log_violations = false
	var y := float(MapGenerator.GROUND + 2)
	scout.position = Vector3(x0 + 2.6, y, 40.5)
	ac.reset(3, scout, 1000)
	var bad := ac.check_move(3, scout, Vector3(x0 - 0.6, y, 40.5), 1200)
	check(bad == "" or not bad.begins_with("moved through"), "a Scout walking through the wall isn't 'tunnelling' to the server (%s)" % bad)
	# no carrying a non-Scout teammate through it
	var builder := m.spawn_rat(1, "builder", false)
	scout.gear = "gloves"
	scout.position = Vector3(x0 + 3.5, y, 40.5)
	builder.position = Vector3(x0 + 3.5, y, 41.3)
	check(m.grapple.try_grab(scout) == "" and builder.held_by == scout.id, "a Scout can pick up a Builder on its own side")
	scout.position = Vector3(x0 + 1.0, y, 40.5)   # walks into the wall
	m.grapple.step(DT)
	check(builder.held_by < 0 and SetupPhase.side(builder.position) == 1 and not builder.blocked_at(builder.position),
		"but can't carry it into the wall: the Builder is left on its own side")
	# a carrier who leaves lets go
	scout.position = Vector3(x0 + 3.5, y, 40.5)
	builder.position = Vector3(x0 + 3.5, y, 41.3)
	m.grapple.try_grab(scout)
	m.remove_rat(scout)
	m.grapple.step(DT)
	check(builder.held_by < 0, "if the carrier leaves the match, the carried rat is free")
	# every cheese comes back, even one whose hiding place was dug out and built over
	var spot: Vector3i = m.setup_phase._cheese[0]
	m.world.set_block(spot, Blocks.LADDER)
	m.setup_phase.left = 0.05
	for i in 10:
		m.step(DT)
	check(not m.setup_phase.active and m.world.get_cell(spot) == Blocks.CHEESE and m.world.cheese_cells.size() == cheese0,
		"every cheese comes back when setup ends (%d of %d)" % [m.world.cheese_cells.size(), cheese0])
	end(m)
	# the cat doesn't squish rats at home or under cover
	var c := new_match({"goal": 50, "mutators": ["cat_attack"]})
	var home := c.spawn_rat(0, "digger", false)
	var near := MapGenerator.base_zone(0)
	var out := Vector3(near.end.x + 1.0, 0, near.position.z + 2.0)
	out.y = c.meteors.surface(floori(out.x), floori(out.z))
	home.position = Vector3(near.end.x - 0.6, MapGenerator.GROUND, out.z)
	var paw := c.cats.swipe(out)
	paw.t = paw.time
	paw.slammed = true
	c.cats.slam(paw)
	check(c.in_base(home) and not c.cats.is_squished(home), "a rat in its own base is safe from the paw")
	end(c)
	# the server's speed limit covers a Super Springs launch while running
	var r := Rat.new()
	r.spring_scale = Config.SUPER_SPRING
	check(NetServer.max_speed(r) > Config.SPRING_MAX_UP * Config.SUPER_SPRING, "the server allows a Super Springs launch (%.0f b/s)" % NetServer.max_speed(r))
	r.free()


func test_chisel_during_remesh() -> void:
	## Carving a fresh block while the terrain is being remeshed in the
	## background: the remesh works from its own copy and never finds a
	## carved block without its shape (it used to error out).
	var m := new_match()
	var w := m.world
	var snap := w._frozen_copy()
	var cell := Vector3i(92, 26, 50)
	w.set_block(cell, Blocks.STONE)
	w.set_micro(cell, Vector3i(3, 3, 3), false)   # carved after the copy was made
	check(w.has_micro(cell) and not snap.has_micro(cell), "the remesh's copy doesn't see carving done after it")
	var arrays := ChunkMesher.build_arrays(snap, Vector3i(cell.x / 16, cell.y / 16, cell.z / 16))
	check(arrays is Array, "meshing that chunk from the copy works")
	var mask_before: PackedByteArray = w.micro[cell]
	var snap2 := w._frozen_copy()
	w.set_micro(cell, Vector3i(2, 3, 3), false)
	check((snap2.micro[cell] as PackedByteArray)[2 + 7 * (3 + 7 * 3)] == 1 and mask_before[2 + 7 * (3 + 7 * 3)] == 1,
		"carving more of a block gives it a new mask; a copy made before keeps the old shape")
	# a missing mask draws as a whole block instead of failing
	snap2.micro.erase(cell)
	check(ChunkMesher.build_arrays(snap2, Vector3i(cell.x / 16, cell.y / 16, cell.z / 16)) is Array, "even a missing mask can't break meshing")
	snap.free()
	snap2.free()
	end(m)


# ------------------------------------------------------------------ Mechanical Menagerie

func mm_match(extra: Dictionary = {}) -> Match:
	var s := {"mode": "menagerie", "mm_day_len": 6.0, "mm_night_len": 8.0, "mm_days": 3}
	s.merge(extra, true)
	return new_match(s)


func test_menagerie_mode() -> void:
	## One colony team, a stocked vault, tools in hand, nests out on the map;
	## day turns to night, nests send machines, sunrise winds them down.
	var m := mm_match()
	var a := m.spawn_rat(0, "digger", false)
	var b := m.spawn_rat(1, "scout", true)
	check(a.team == 0 and b.team == 0, "everyone joins the one colony team")
	check(m.scores[0] == Config.MM_START_CHEESE, "the vault starts with %d cheese" % Config.MM_START_CHEESE)
	check(int(a.gadgets.get("wrench", 0)) == 1 and int(a.gadgets.get("pumpgun", 0)) == 1 and a.equipped == "pumpgun",
		"every rat carries the Tinker Wrench and the Pump Gun")
	check(m.menagerie.nests.size() == Config.MM_SPAWNERS, "%d automaton nests out on the map" % Config.MM_SPAWNERS)
	for c: Vector3i in m.menagerie.nests:
		check(m.world.get_cell(c) == Blocks.SPAWNER and not MapGenerator.in_any_base(c, 3.0), "a nest is a block, away from the colony")
		check(int(Blocks.HITS[Blocks.SPAWNER]) == Config.MM_SPAWNER_HITS and Config.MM_SPAWNER_HITS == 42 and m.hits_for(a, c, Blocks.SPAWNER) == 42,
			"a nest takes %d dig hits to wreck (three times the 14 it used to)" % Config.MM_SPAWNER_HITS)
		var hits0 := 0
		var dug := 0
		while dug < 41 and hits0 < 400:
			a.dig_cd = 0.0
			a.position = Vector3(c) + Vector3(0.5, 0.0, 2.2)
			if m.damage_block(a, c, 1):
				break
			dug += 1
			hits0 += 1
		check(m.world.get_cell(c) == Blocks.SPAWNER and int(m.world.damage.get(c, 0)) == 41, "41 hits in it still stands, cracked (%d)" % int(m.world.damage.get(c, 0)))
		check(m.damage_block(a, c, 1) and m.world.get_cell(c) != Blocks.SPAWNER, "the 42nd wrecks it")
		m.world.set_block(c, Blocks.SPAWNER)   # (put it back for the rest of the test)
		break
	check(not m.menagerie.night and m.menagerie.autos.is_empty(), "day 1: quiet")
	run(m, 6.5)
	check(m.menagerie.night, "then night falls")
	run(m, 5.0)
	check(m.menagerie.autos.size() > 0, "the nests send automatons at night (%d)" % m.menagerie.autos.size())
	run(m, 4.0)
	var winding := m.menagerie.autos.all(func(a: Automaton) -> bool: return a.state == "winddown")
	check(not m.menagerie.night and m.menagerie.day == 2 and winding, "at sunrise the machines wind down (eyes flickering out): day 2")
	run(m, Config.MM_WINDDOWN + 0.2)
	check(m.menagerie.autos.is_empty(), "and then they're gone")
	check(m.menagerie.night_length(2) > m.menagerie.night_length(1) and m.menagerie.night_length(3) > m.menagerie.night_length(2),
		"every night lasts longer than the one before")
	check(m.menagerie.nests.size() == Config.MM_SPAWNERS + 1, "and a new nest appears")
	var before := m.scores[0]
	a.carried = 3
	a.position = MapGenerator.spawn_point(0)
	m._check_rat_hazards(a, 0.1)
	check(m.scores[0] == before + 3 and not m.over, "cheese brought home fills the vault, and never 'wins' (%d -> %d)" % [before, m.scores[0]])
	end(m)


func test_menagerie_nav_and_hound() -> void:
	## The flow field leads to the vault over the terrain; a Hound hunts down
	## a nearby rat and bites.
	var m := mm_match()
	var mm := m.menagerie
	for i in 400:
		mm.nav.step(0.1)
		if mm.nav.ready:
			break
	check(mm.nav.ready, "the flow field toward the vault gets built")
	var far := Vector3i(60, 0, 60)
	far.y = m.world.surface_y(far.x, far.z)
	var d := mm.nav.at(far)
	check(d > 20, "a spot in the middle of the island is %d steps from the vault" % d)
	var nxt: Variant = mm.nav.downhill(far)
	check(nxt != null and mm.nav.at(nxt) < d, "and walking downhill on the field gets closer")
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	r.scrap = 0
	var fox := mm.spawn("cheese_fox", ARENA)
	fox.position = Vector3(ARENA) + Vector3(5.5, 0, 0.5) * Vector3(-1, 1, 1)
	for i in int(1.0 / DT):
		r.wish = Vector3.ZERO
		r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
		m.step(DT)
	check(fox.position.distance_to(r.position) > 3.0, "a rat with nothing worth stealing is left alone (the vault comes first)")
	mm._remove(fox, false)
	mm._bury()
	var h := mm.spawn("hound", ARENA)
	r.carried = 1
	h.position = Vector3(ARENA) + Vector3(5.5, 0, 0.5) * Vector3(-1, 1, 1)
	var knocked := false
	for i in int(4.0 / DT):
		r.wish = Vector3.ZERO
		r.vel = Vector3.ZERO
		r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
		m.menagerie.recent_hits.clear()   # (held in place: never sent home)
		knocked = knocked or r.carried == 0
		for pk in m.pickups.duplicate():
			if pk.kind == "cheese":
				m.pickups.erase(pk)   # (the knocked-loose cheese: out of the way, so the Hound stays on the rat)
		m.step(DT)
	var gap := Vector2(h.position.x - r.position.x, h.position.z - r.position.z).length()
	check(gap < 2.0, "a rat carrying cheese gets run down")
	check(gap > Rat.RADIUS + h.body_r, "but the Hound stops at arm's length, not inside the rat (%.2f)" % gap)
	check(knocked, "and knocks its cheese loose")
	end(m)


func test_menagerie_tool_upgrades() -> void:
	## Workshop upgrades for the colony's tools, 3 tiers each, kept per rat:
	## Pump Speed (faster pumps that swell more), Burst Blast (a wider,
	## harder burst), Wrench Swing (the machines round your target get hit
	## and thrown back too, and every whack hits harder).
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "digger")
	r.cls = r.cls.duplicate()
	r.cls["remote_shop"] = true   # (shop from anywhere for the test)
	r.scrap = 1000
	check(PlayerController.shop_category("pump_speed") == "upgrades" and PlayerController.destination("wrench_swing").contains("Tinker Wrench"),
		"upgrades sit on the Upgrades tab and say which tool they upgrade")
	var paid: Array[int] = []
	for i in 3:
		var before := r.scrap
		check(m.try_buy(r, "pump_speed") == "", "Pump Speed tier %d bought" % (i + 1))
		paid.append(before - r.scrap)
	check(paid == [25, 50, 90] and r.up("pump_speed") == 3, "tiers cost 25, 50 and 90 scrap (%s)" % str(paid))
	check(m.buy_quote(r, "pump_speed").why != "" and m.try_buy(r, "pump_speed") != "" and r.up("pump_speed") == 3, "no fourth tier")
	var race := new_match()
	var other := race.rats[0] if not race.rats.is_empty() else arena_rat(race, 0, "digger")
	other.position = MapGenerator.spawn_point(0)
	other.scrap = 500
	check(race.try_buy(other, "pump_speed") != "" and other.up("pump_speed") == 0, "only sold in the Mechanical Menagerie")
	end(race)
	# Pump Speed 3: quicker pumps, each swelling it more
	var look := Vector3(0, 0, -1)
	var f := mm.spawn("hound", ARENA)
	f.position = r.position + Vector3(0, 0, -5)
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, (f.center() - r.eye()).normalized())
	check(is_equal_approx(float(mm.tool_cd[r.id]), Config.MM_UP_PUMP_CD[3]) and is_equal_approx(f.pumps, Config.MM_UP_PUMP_GAIN[3]),
		"Pump Speed 3: %.2f s between pumps, %.1f a pump" % [float(mm.tool_cd[r.id]), f.pumps])
	mm._remove(f, false)
	mm.tethers.erase(r.id)
	# Burst Blast 3: a machine 5.5 blocks from the burst is still hit (tier 0 reaches 3.6)
	r.upgrades["pump_blast"] = 3
	var popped := mm.spawn("hound", ARENA)
	popped.position = r.position + Vector3(0, 0, -5)
	var far := mm.spawn("rhino", ARENA)
	far.position = popped.position + Vector3(5.5, 0, 0)
	var far_hp := far.hp
	mm.burst(popped, r)
	check(far.hp < far_hp - 20.0, "Burst Blast 3 reaches 5.5 blocks (%.0f -> %.0f hp)" % [far_hp, far.hp])
	r.upgrades["pump_blast"] = 0
	var p2 := mm.spawn("hound", ARENA)
	p2.position = r.position + Vector3(0, 0, -5)
	var far2 := mm.spawn("rhino", ARENA)
	far2.position = p2.position + Vector3(5.5, 0, 0)
	var far2_hp := far2.hp
	mm.burst(p2, r)
	check(is_equal_approx(far2.hp, far2_hp), "without it, that far is safe")
	for a in mm.autos.duplicate():
		mm._remove(a, false)
	mm._bury()
	# Wrench Swing 3: the machine next to your target is hit and thrown back too
	r.upgrades["wrench_swing"] = 3
	var target := mm.spawn("rhino", ARENA)
	target.position = r.position + Vector3(0, 0, -1.4)
	var beside := mm.spawn("rhino", ARENA)
	beside.position = target.position + Vector3(1.8, 0, 0)
	var t_hp := target.hp
	var b_hp := beside.hp
	mm.tool_cd[r.id] = 0.0
	r.stun = 0.0
	mm.use_wrench(r, look)
	check(t_hp - target.hp > Config.MM_WRENCH_DAMAGE + 10.0, "Wrench Swing 3 hits harder (%.0f damage)" % (t_hp - target.hp))
	check(beside.hp < b_hp and beside.vel.length() > 6.0, "and the machine beside it is hit and thrown back (%.0f damage)" % (b_hp - beside.hp))
	end(m)


func test_admin_tools() -> void:
	## The admin panel's powers (AdminTools): offline you're the admin; online
	## only the host, players the host promotes, or who log in with the
	## server's password - and the server checks every request itself.
	var m := new_match({"goal": 8})
	var me := m.spawn_rat(0, "digger", false)
	var red := m.spawn_rat(1, "digger", true)
	m.spawn_rat(0, "scout", true)
	check(AdminTools.is_admin(m, me), "offline: you are the admin")
	check(AdminTools.run(m, me, "nonsense") == "Unknown admin action.", "unknown actions are refused")
	check(AdminTools.run(m, me, "kick", red.id).contains("bot"), "bots can't be kicked")
	red.carried = 1
	check(AdminTools.run(m, me, "team", red.id) == "" and red.team == 0 and red.carried == 0,
		"Team moves a rat to the other side (dropping its cheese)")
	check(m.in_base(red), "and sends it to its new base")
	AdminTools.run(m, me, "team", red.id)
	check(red.team == 1, "and back again")
	check(AdminTools.run(m, me, "home", red.id).begins_with("Sent"), "Home sends a rat to base")
	check(AdminTools.run(m, me, "end").contains("level") and not m.over, "End match needs a team ahead")
	check(AdminTools.run(m, me, "bots") == "" and m.bots_paused, "Pause the bots")
	var bot := m.bots[0].rat
	run(m, 0.5)
	check(bot.wish == Vector3.ZERO, "paused bots stand still")
	AdminTools.run(m, me, "bots")
	check(not m.bots_paused, "and wake them again")
	check(AdminTools.clean_say("hi\nthere  ") == "hi there", "messages are one tidy line")
	check(AdminTools.clean_say("x".repeat(500)).length() == AdminTools.SAY_MAX, "and kept short")
	m.scores[0] = 3
	check(AdminTools.run(m, me, "end") == "" and m.over and m.winner == 0, "End match: the team ahead wins")
	m.free()
	# online: the server checks the player's rights itself
	var h := new_match({"goal": 8})
	var host := h.spawn_rat(0, "digger", false)
	var guest := h.spawn_rat(1, "digger", true)
	h.spawn_rat(1, "scout", true)
	h.make_player(guest, 5, "Guest")
	var ns := NetServer.new()
	ns.m = h
	ns.seats[5] = guest
	h.scores[1] = 2
	check(not AdminTools.is_admin(h, guest), "a joining player is not an admin")
	ns.on_act(5, "admin", ["end", -1, ""])
	check(not h.over, "so the server refuses their End match")
	ns.on_act(5, "admin", ["bots", 7, 7])
	check(not h.bots_paused, "and junk arguments are ignored")
	check(AdminTools.run(h, host, "grant", guest.id) == "Guest is now an admin." and Net.admins.has(5), "the host makes them an admin")
	check(bool(ns._private(guest)["ad"]), "which their game is told")
	ns.on_act(5, "admin", ["bots", -1, ""])
	check(h.bots_paused, "now the server does what they ask")
	check(AdminTools.run(h, guest, "grant", host.id).contains("Only the host"), "but only the host hands out admin")
	check(AdminTools.run(h, guest, "kick", host.id).contains("host"), "and nobody kicks the host")
	AdminTools.run(h, host, "grant", guest.id)
	check(not Net.admins.has(5), "the host can take it back")
	Net.admin_password = "cheddar"
	check(AdminTools.run(h, guest, "login", -1, "brie") == "Wrong admin password." and not Net.admins.has(5), "a wrong password is refused")
	check(AdminTools.run(h, guest, "login", -1, "cheddar") == "" and Net.admins.has(5), "the server's password makes you an admin")
	check(AdminTools.run(h, host, "login", -1, "x").contains("already"), "the host never needs one")
	Net.admin_password = ""
	Net.admins.clear()
	Net._admin_fails.clear()
	ns.free()
	h.free()


func test_spectator_cam() -> void:
	## The spectator camera never moves your rat; following other teams and the
	## free camera are for offline games, the host and admins only.
	var m := new_match({"goal": 8})
	var me := m.spawn_rat(0, "digger", false)
	m.spawn_rat(0, "scout", true)
	m.spawn_rat(1, "digger", true)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = me
	add_child(ctl)
	check(ctl.can_free_cam(), "offline: free camera allowed")
	check(ctl.cycle_spectate().begins_with("Following") and ctl.spec.mode == "follow", "F6: follow a rat")
	check(ctl.cycle_spectate() == "Free camera" and ctl.spec.mode == "free", "again: the free camera")
	var start := me.position
	Input.action_press("move_forward")
	for i in 10:
		ctl._physics_process(DT)
		m.step(DT)
	check(me.wish == Vector3.ZERO and me.position.distance_to(start) < 0.3, "your rat stands still meanwhile")
	Input.action_release("move_forward")
	ctl.spec.pos = Vector3(10, 30, 10)
	ctl.spec.fly(1.0, 0.0, 0.0, Vector2(0, -1), 0.0, false)
	check(is_equal_approx(ctl.spec.pos.z, 10.0 - ctl.spec.speed()), "the free camera flies where you look")
	ctl.spec.fly(1000.0, 0.0, 0.0, Vector2(0, -1), 0.0, true)
	check(ctl.spec.pos.z >= -SpectatorCam.MARGIN, "but not off into nowhere")
	check(ctl.cycle_spectate() == "Back to your rat" and not ctl.spec.active(), "again: back to your rat")
	# a client without admin rights: teammates only, no free camera
	m.replica = true
	check(not ctl.can_free_cam(), "online, not an admin: no free camera")
	check(ctl.spectate("free").begins_with("Free camera is for"), "asking for it says why")
	ctl.spectate("follow")
	check(ctl.spec.followed(m) != null and ctl.spec.followed(m).team == me.team, "and you follow your own team")
	var enemy: Rat = null
	for r in m.rats:
		if r.team != me.team:
			enemy = r
	check(ctl.follow(enemy.id).contains("own team"), "not the other one")
	me.is_admin = true
	check(ctl.follow(enemy.id).begins_with("Following"), "an admin may follow anyone")
	me.is_admin = false
	m.replica = false
	ctl.spectate("")
	# knocked out in the Menagerie: watch a teammate until you're back
	m.menagerie.on = true
	m.menagerie.downed[me.id] = 5.0
	ctl._auto_spectate()
	check(ctl.spec.mode == "follow" and ctl.spec.auto, "knocked out: watching a teammate")
	m.menagerie.downed.erase(me.id)
	ctl._auto_spectate()
	check(not ctl.spec.active(), "and back to your rat when you return")
	m.menagerie.on = false
	ctl.free()
	m.free()


func test_music_hurry() -> void:
	## Match point: the music speeds up once a team is within 3 cheese of the
	## goal (Cheese Race) or the last 10% of it (Scrap Race), not before.
	var m := new_match({"goal": 8})
	check(not m.match_point(), "no hurry at 0-0")
	m.scores[0] = 4
	check(not m.match_point(), "nor at 4 of 8")
	m.scores[1] = 5
	check(m.match_point(), "5 of 8 (3 to go): the music hurries")
	m.over = true
	check(not m.match_point(), "not once the match is over")
	m.free()
	var r := new_match({"mode": "scrap", "goal": 300})
	r.scores[0] = 260
	check(not r.match_point(), "Scrap Race: 260 of 300 is not yet match point")
	r.scores[0] = 270
	check(r.match_point(), "Scrap Race: 270 of 300 is")
	r.free()
	Sfx.hurry(true, true)
	check(is_equal_approx(Sfx._music.pitch_scale, Config.HURRY_PITCH), "Sfx plays the music faster")
	Sfx.game_music()
	check(is_equal_approx(Sfx._music.pitch_scale, 1.0) and not Sfx.hurrying, "and a new match starts at normal speed")
	Sfx.title_theme()


func test_paw_props() -> void:
	## Whatever is in hand shows as a papercraft prop in the first-person right
	## paw: every pocket entry has one (the Pump Gun and wrench have their own
	## two-handed models), cubes take the block's colour, the TNT fizzes, and
	## the view model swaps the prop when the hand changes.
	for p: String in PlayerController.POCKET_ORDER:
		for it: String in PlayerController.POCKET_ORDER[p]:
			var prop := PawProps.make(it, 0, Color.RED)
			if it == "pumpgun" or it == "wrench":
				check(prop == null, "%s: its own model, no paw prop" % it)
				continue
			check(prop != null and prop.get_child_count() > 0, "%s has a paw prop (%s)" % [it, PawProps.kind_of(it)])
			if prop != null:
				prop.free()
	check(PawProps.kind_of("bonk") == "mallet" and PawProps.kind_of("dirt") == "cube" and PawProps.kind_of("spring") == "spring"
		and PawProps.kind_of("dynamite") == "tnt", "Bonk a mallet, dirt a cube, a spring a coil, Mobile TNT a fizzing stick")
	var kinds := {}
	for it: String in PlayerController.GIZMOS:
		var k := PawProps.kind_of(it)
		check(k != "gadget" and not kinds.has(k), "%s has a prop of its own (%s)" % [it, k])
		kinds[k] = true
	check(PawProps.colour_of("stone", 0, Color.RED) == Blocks.DEFS[Blocks.STONE][2] and PawProps.colour_of("teamblock", 1, Color.RED) == UiKit.team_ink(1),
		"a cube takes its block's colour (team blocks the team's)")
	# gear: a real object each (shown in the left paw while worn), no generic box
	for g: String in ClassDefs.GEAR:
		var gk := PawProps.kind_of(g)
		check(gk != "gadget" and not kinds.has(gk), "gear %s has a prop of its own (%s)" % [g, gk])
		kinds[gk] = true
		var gp := PawProps.make(g, 1, Color.WHITE)
		var parts := 0 if gp == null else gp.find_children("*", "MeshInstance3D", true, false).size()
		check(parts >= 8, "gear %s builds a crafted model (%d parts)" % [g, parts])
		if gp != null:
			gp.free()
	# the gear's use pop: wind-up dip, snap past rest, settle back to rest
	check(ViewModel.gear_pop(0.12) < 0.0 and ViewModel.gear_pop(0.45) > 0.9 and absf(ViewModel.gear_pop(0.99)) < 0.05
		and ViewModel.gear_pop(0.0) == 0.0 and ViewModel.gear_pop(1.0) == 0.0, "gear use pop: anticipation, snap, settle")
	var tnt := PawProps.make("dynamite", 0, Color.RED)
	check(PawProps.spark(tnt) != null, "the Mobile TNT stick has a fizzing spark")
	tnt.free()
	var m := new_match()
	var r := m.spawn_rat(0, "digger", false)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	var vm := ViewModel.new()
	vm.ctl = ctl
	add_child(vm)
	vm.set_process(false)   # (only the prop logic here, no frames)
	ctl.hand = "spring"
	vm._update_prop(r, "")
	check(vm._prop != null and vm._prop.get_parent() == vm._paws[1] and vm._prop_kind() == "spring", "the spring rides in the right paw")
	var was := vm._prop
	ctl.hand = "bonk"
	vm._update_prop(r, "")
	check(vm._prop != was and vm._prop_kind() == "mallet" and vm._equip > 0.0, "switching to Bonk swaps in the mallet, with a dip")
	vm._update_prop(r, "wrench")
	check(vm._prop == null, "the Menagerie wrench: its own model, the paw prop goes")
	vm.free()
	ctl.free()
	end(m)


func test_gloves_throw_machines() -> void:
	## In the Menagerie the Grapple Gloves pick up a machine (never a boss):
	## its cheese falls loose, it can't fight while held, it wriggles free
	## after GRAB_MOB_FREE s, and thrown it lands hurt and bowls over the
	## machines round where it lands.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "digger")
	r.gear = "gloves"
	r.yaw = 0.0   # (facing -Z)
	run(m, 0.2)
	var boss := mm.spawn("iron_tom", ARENA)
	boss.position = r.position + Vector3(0, 0, -1.6)
	check(m.grapple.try_grab(r) != "" and r.held_obj == "" and boss.held_by < 0, "a boss is too big to pick up")
	mm._remove(boss, false)
	mm._bury()
	var h := mm.spawn("hound", ARENA)
	h.position = r.position + Vector3(0, 0, -1.4)
	h.cheese = 1
	h.carrying = true
	var loose := m.pickups.size()
	check(m.grapple.try_grab(r) == "" and r.held_obj == "mob" and h.held_by == r.id, "the gloves pick up a Hound")
	check(h.cheese == 0 and m.pickups.size() == loose + 1, "and the cheese it carried falls loose")
	run(m, 0.5)
	check(h.position.distance_to(GrappleSystem.hold_point(r)) < 0.6 and h.stun > 0.0, "it rides overhead, dazed (it can't bite)")
	# thrown into a pack: it lands hurt, the others are hit and bowled over
	var pack: Array[Automaton] = []
	for i in 2:
		var o := mm.spawn("rhino", ARENA)
		o.position = r.position + Vector3(-0.6 + 1.2 * i, 0, -6.0)
		o.stun = 10.0   # (standing still for the test)
		pack.append(o)
	var hp0 := h.hp
	var pack_hp := [pack[0].hp, pack[1].hp]
	check(m.grapple.throw_held(r, Vector3(0, 0.35, -1).normalized(), 0.35) == "" and r.held_obj == "" and h.held_by < 0 and h.thrown_by == r.id, "throw it")
	var t := 0.0
	while h.thrown_by >= 0 and t < 3.5 and mm.autos.has(h):
		run(m, 0.1)
		t += 0.1
	check(not mm.autos.has(h) or h.hp <= hp0 - Config.GRAB_MOB_DMG + 0.1, "it lands hurt (%.0f -> %.0f hp)" % [hp0, h.hp if mm.autos.has(h) else 0.0])
	var bowled := 0
	for i in 2:
		if pack[i].hp < float(pack_hp[i]) - 1.0:
			bowled += 1
	check(bowled >= 1, "and hits the machines it lands among (%d of 2)" % bowled)
	for a in mm.autos.duplicate():
		mm._remove(a, false)
	mm._bury()
	# held too long, a machine wriggles free
	r.gear_cd = 0.0
	r.stun = 0.0
	r.knock = 0.0
	var c := mm.spawn("clock_rat", ARENA)
	c.position = r.position + Vector3(0, 0, -1.4)
	check(m.grapple.try_grab(r) == "" and c.held_by == r.id, "pick up a Clockwork Rat")
	run(m, Config.GRAB_MOB_FREE + 0.3)
	check(c.held_by < 0 and r.held_obj == "", "after %.0f s it wriggles free" % Config.GRAB_MOB_FREE)
	end(m)


func test_menagerie_wrench_and_pump() -> void:
	## The wrench whacks automatons into scrap; the Pump Gun holds one still
	## and pumps it until it bursts. Bosses can't be held.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	var h := mm.spawn("hound", ARENA)
	h.position = r.position + Vector3(0, 0, -1.4)
	var look := Vector3(0, 0, -1)
	var hits := 0
	while mm.autos.has(h) and hits < 10:
		mm.tool_cd[r.id] = 0.0
		h.position = r.position + Vector3(0, 0, -1.4)
		mm.use_wrench(r, look)
		hits += 1
	check(not mm.autos.has(h), "the Tinker Wrench scraps a Hound (%d whacks)" % hits)
	var loot := m.pickups.filter(func(p: Match.Pickup) -> bool: return p.kind == "scrap")
	check(loot.size() > 0, "it drops scrap")
	var f := mm.spawn("pouncer", ARENA)
	f.position = r.position + Vector3(0, 0, -5)
	mm.tool_cd[r.id] = 0.0
	check(mm.use_pump(r, (f.center() - r.eye()).normalized()) == "" and mm.tethers.get(r.id) == f.uid, "the Pump Gun's nozzle latches on")
	check(f.pumped() and f.move_speed() < Config.BASE_SPEED * float(f.def["speed"]) * 0.5, "and slows it right down (not a dead stop)")
	var presses := 1
	while mm.autos.has(f) and presses < 20:
		mm.tool_cd[r.id] = 0.0
		mm.use_pump(r, (f.center() - r.eye()).normalized())
		presses += 1
	check(not mm.autos.has(f), "pumping bursts it into scrap (%d pumps)" % presses)
	var t := mm.spawn("hound", ARENA)
	t.position = r.position + Vector3(0, 0, -4)
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, (t.center() - r.eye()).normalized())
	mm.use_pump(r, (t.center() - r.eye()).normalized())
	run(m, Config.MM_PUMP_HOLD + Config.MM_PUMP_DECAY * 3.0)
	check(t.pumps <= 0.0 and not t.pumped() and not mm.tethers.has(r.id), "stop pumping and it deflates and breaks free")
	mm._remove(t, false)
	mm._bury()
	var boss := mm.spawn("iron_tom", ARENA)
	boss.position = r.position + Vector3(0, 0, -5)
	mm.tool_cd[r.id] = 0.0
	mm.tethers.erase(r.id)
	r.stun = 0.0
	mm.use_pump(r, (boss.center() - r.eye()).normalized())
	check(boss.pumps > 0.0 and not boss.pumped(), "Iron Tom can be pumped but not slowed")
	end(m)


func test_menagerie_vault_raids() -> void:
	## A machine that reaches the vault grabs one cheese (no machine holds
	## more) and lugs it - slower - to a nest; scrapped on the way it drops it; only cheese delivered to a
	## nest is stolen for good. The first night's protection keeps the last
	## cheese, and the game is lost when the vault is empty with nothing left
	## to win back.
	var m := mm_match()
	var mm := m.menagerie
	var nest: Vector3i = mm.nests.keys()[0]
	var h := mm.spawn("hound", nest)
	h.position = MapGenerator.spawn_point(0)
	run(m, MenagerieSystem.GRAB_TIME + 0.2)
	check(h.cheese == 1 and m.scores[0] == Config.MM_START_CHEESE - 1, "a Hound at the vault grabs one cheese")
	check(mm.in_transit() == 1, "and it counts as being carried off")
	var empty := mm.spawn("hound", nest)
	check(h.move_speed() < empty.move_speed() * 0.75, "it is slower with the cheese (%.2f vs %.2f)" % [h.move_speed(), empty.move_speed()])
	mm._remove(empty, false)
	var spare := m.spawn_pickup("cheese", h.center(), Vector3.ZERO)
	m.step(DT)
	check(h.cheese == 1 and m.pickups.has(spare), "and can't pick up a second one")
	m.pickups.erase(spare)
	mm.damage_auto(h, 999.0, null)
	var loose := m.pickups.filter(func(p: Match.Pickup) -> bool: return p.kind == "cheese").size()
	check(loose == 1, "scrapped on the way home, it drops it")
	var fox := mm.spawn("cheese_fox", nest)
	fox.position = MapGenerator.spawn_point(0)
	run(m, MenagerieSystem.GRAB_TIME)
	check(fox.cheese == 1, "a Cheese Fox grabs one too, faster")
	var fox2 := mm.spawn("cheese_fox", nest)
	check(fox.move_speed() > fox2.move_speed() * 0.8 and fox.move_speed() < fox2.move_speed(), "and is the least slowed by it")
	mm._remove(fox2, false)
	var before := m.scores[0]
	fox.position = Vector3(nest) + Vector3(0.5, 1.05, 0.5)
	m.step(DT)
	check(fox.cheese == 0 and m.scores[0] == before and mm.in_transit() == 0, "back at its nest, the cheese is gone for good (and the fox goes back for more)")
	m.scores[0] = 1
	for pk in m.pickups.duplicate():
		if pk.kind == "cheese":
			m.pickups.erase(pk)   # (the dropped cheese is picked up by passing machines now: clear it away)
	var t := mm.spawn("hound", nest)
	t.position = MapGenerator.spawn_point(0)
	run(m, MenagerieSystem.GRAB_TIME + 0.2)
	check(m.scores[0] == 1 and t.cheese == 0 and not m.over, "the first night's protection keeps the last cheese")
	mm.nights_done = Config.MM_GRACE_DAYS
	t.position = MapGenerator.spawn_point(0)
	run(m, MenagerieSystem.GRAB_TIME + 0.2)
	m.step(DT)
	check(m.scores[0] == 0 and t.cheese == 1 and m.over and m.winner == 1, "after that the vault can be emptied - and an empty vault is game over at once")
	end(m)


func test_menagerie_sentries() -> void:
	## Sentries shoot or glue machines in range; the wrench repairs and
	## upgrades them with the colony's scrap; Staplejaw Tigers wreck them; an
	## Inkling blinds them.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	var cell := ARENA + Vector3i(0, 0, -3)
	m.world.set_block(cell, Blocks.SENTRY_SCRAP)
	check(mm.sentries.has(cell), "placing a Scrap Sentry registers it")
	var h := mm.spawn("hound", ARENA)
	h.position = Vector3(cell) + Vector3(5.5, 0, 0.5)
	var hp0 := h.hp
	for i in int(1.5 / DT):
		h.wish = Vector3.ZERO
		mm.step(DT)
	check(h.hp < hp0 or not mm.autos.has(h), "it shoots machines in range")
	var s: MenagerieSystem.Sentry = mm.sentries[cell]
	if is_instance_valid(h) and mm.autos.has(h):
		mm._remove(h, false)
	r.position = Vector3(cell) + Vector3(0.5, 0, 2.2)
	r.scrap = 0
	m.team_bank[0]["scrap"] = 200
	mm.tool_cd[r.id] = 0.0
	r.stun = 0.0
	check(mm.use_wrench(r, (Vector3(cell) + Vector3(0.5, 0.5, 0.5) - r.eye()).normalized()) == "" and s.tier == 2,
		"the wrench upgrades it to twin barrels, paid from the colony pool")
	check(int(m.team_bank[0]["scrap"]) == 200 - int(Config.MM_UPGRADE[1]), "(the colony pool paid %d)" % Config.MM_UPGRADE[1])
	var claw := mm.spawn("staplejaw", ARENA)
	claw.position = Vector3(cell) + Vector3(1.6, 0, 0.5)
	for i in 6:
		claw.attack_cd = 0.0
		mm._hit_sentry(claw, s)
	check(s.hp <= 0.0, "a Staplejaw Tiger wrecks it")
	mm._remove(claw, false)
	mm.tool_cd[r.id] = 0.0
	r.stun = 0.0
	mm.use_wrench(r, (Vector3(cell) + Vector3(0.5, 0.5, 0.5) - r.eye()).normalized())
	check(s.hp > 0.0, "and the wrench fixes it (1 scrap a whack)")
	var glue := cell + Vector3i(3, 0, 0)
	m.world.set_block(glue, Blocks.SENTRY_GLUE)
	var t := mm.spawn("hound", ARENA)
	t.position = Vector3(glue) + Vector3(0.5, 0, 5.5)
	mm.sentries[cell].jammed = 99.0
	for i in int(1.8 / DT):
		t.wish = Vector3.ZERO
		mm.step(DT)
	check(t.glued > 0.0, "a Glue Sentry slows a machine down")
	var ink := mm.spawn("inkling", ARENA)
	ink.position = Vector3(glue) + Vector3(4.5, 0, 0.5)
	ink.skill_cd = 0.0
	mm._abilities(ink, null, DT)
	check(mm.sentries[glue].jammed >= Config.MM_INK_BLIND - 0.01 and ink.skill_cd > 0.0, "an Inkling's ink blinds a sentry for a while")
	var jam0: float = mm.sentries[glue].jammed
	ink.skill_cd = 0.0
	mm._abilities(ink, null, DT)
	check(mm.sentries[glue].jammed <= jam0, "(and it doesn't waste ink on one already blind)")
	end(m)


func test_menagerie_mites_and_endings() -> void:
	## Clampers latch on and slow a rat until it dashes; surviving the set
	## number of nights wins; endless never ends that way.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout")
	var speed := r.move_speed()
	for i in 3:
		var mite := mm.spawn("clamper", ARENA)
		mite.position = r.position + Vector3(0.3, 0, 0)
		mm._attack_rat(mite, r)
	check(r.mites == 3 and r.move_speed() < speed * 0.75, "Clampers latch on, each one slowing the rat")
	r.dash_t = 0.2
	mm.step(DT)
	check(r.mites == 0, "a dash shakes them all off")
	mm.nights_done = 2
	mm.night = true
	mm.phase_t = 0.01
	mm.step(DT)
	check(m.over and m.winner == 0, "surviving the last night wins the game")
	var e := mm_match({"mm_days": 0})
	e.menagerie.nights_done = 30
	e.menagerie.night = true
	e.menagerie.phase_t = 0.01
	e.menagerie.step(DT)
	check(not e.over and e.menagerie.day == 2, "endless mode just keeps going")
	end(e)
	end(m)


func test_menagerie_wrecked_nests_stay() -> void:
	## A wrecked nest stays wrecked (nothing rebuilds it; the Tinker Spider is
	## gone from the roster), and no new nest is put back on the same spot.
	var m := mm_match()
	var mm := m.menagerie
	check(not MenagerieSystem.ROSTER.has("tinker_spider") and not MenagerieSystem.CATEGORY.has("tinker_spider"), "there is no Tinker Spider")
	var nest: Vector3i = mm.nests.keys()[0]
	m.world.set_block(nest, Blocks.AIR)
	check(not mm.nests.has(nest) and mm.wrecked.has(nest), "a wrecked nest is remembered")
	for i in int(10.0 / DT):
		mm.step(DT)
	check(m.world.get_cell(nest) != Blocks.SPAWNER and not mm.nests.has(nest), "nothing rebuilds it")
	end(m)


func test_menagerie_cavern_fields() -> void:
	## The Cavern Fields: an open field round the colony, nests deep in caves
	## under the ridge, and every nest's machines can walk out to the vault.
	var m := mm_match()
	var mm := m.menagerie
	check(mm.cavern() and mm.cave_slots.size() >= 6 * 3, "the Menagerie builds The Cavern Fields with nest slots in the caves (%d)" % mm.cave_slots.size())
	var home := MapGenerator.base_center(0)
	check(m.world.get_cell(Vector3i(home.x, MapGenerator.GROUND - 1, home.z)) == Blocks.BASE_BLUE, "the colony's base is there")
	var flat := 0
	for i in 40:
		var x := int(home.x) + 20 + i
		var z := int(home.z) + 20 + i / 2
		if absi(m.world.surface_y(x, z) - MapGenerator.GROUND) <= 3:
			flat += 1
	check(flat >= 30, "the field between is open and gently rolling (%d of 40 spots near ground level)" % flat)
	var covered := 0
	for c: Vector3i in mm.nests:
		check(mm.cave_slots.has(c), "the starting nests are in the caves")
		for y in range(c.y + 1, VoxelWorld.SY):
			if Blocks.SOLID[m.world.get_cell(Vector3i(c.x, y, c.z))] == 1:
				covered += 1
				break
	check(covered == mm.nests.size(), "under the rock: every nest has cave roof over it")
	for i in 600:
		mm.nav.step(0.1)
		if mm.nav.ready:
			break
	var reach := 0
	for c: Vector3i in mm.nests:
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if mm.nav.at(c + d) >= 0:
				reach += 1
				break
	check(reach == mm.nests.size(), "machines from every nest can walk out to the vault (%d of %d)" % [reach, mm.nests.size()])
	var isle := mm_match({"mm_map": "island"})
	check(not isle.menagerie.cavern() and isle.menagerie.cave_slots.is_empty(), "the island is still there to pick")
	end(isle)
	end(m)


func test_menagerie_carriers_go_home() -> void:
	## A machine that grabbed cheese runs it all the way back to a nest at a
	## good clip, drops it there, then comes back for more. A missed wrench
	## swing or pump costs a second.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var nest: Vector3i = mm.nests.keys()[0]
	var h := mm.spawn("hound", nest)
	h.position = MapGenerator.spawn_point(0)
	run(m, MenagerieSystem.GRAB_TIME + 0.2)
	check(h.cheese == 1, "it grabs cheese at the vault")
	var start := h.position
	var to_nest0 := Vector2(h.position.x - nest.x, h.position.z - nest.z).length()
	var delivered := false
	for i in int(90.0 / DT):
		m.step(DT)
		if not mm.autos.has(h):
			break
		if h.cheese == 0:
			delivered = true
			break
	check(start.distance_to(h.position) > 10.0, "it doesn't stand still with the cheese (moved %.0f blocks)" % start.distance_to(h.position))
	check(delivered, "it carries it all the way to a nest (%.0f blocks away) and drops it off" % to_nest0)
	check(mm.autos.has(h) and m.scores[0] == Config.MM_START_CHEESE - 1, "and is still about: the cheese is gone, the machine isn't")
	var far := h.position
	for i in int(6.0 / DT):
		m.step(DT)
	var home := MapGenerator.base_center(0)
	check(Vector2(h.position.x - home.x, h.position.z - home.z).length() < Vector2(far.x - home.x, far.z - home.z).length(),
		"then it heads back toward the vault for more")
	var r := m.spawn_rat(0, "digger", false)
	mm.tool_cd[r.id] = 0.0
	mm.use_wrench(r, Vector3(0, 1, 0))
	check(float(mm.tool_cd[r.id]) >= Config.MM_MISS_CD - 0.01, "a wrench swing at nothing: a second before the next")
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, Vector3(0, 1, 0))
	check(float(mm.tool_cd[r.id]) >= Config.MM_MISS_CD - 0.01, "and a Pump Gun shot at nothing too")
	end(m)


func test_menagerie_rules_v2() -> void:
	## Dark from dusk to dawn; tougher machines every night; dearer, slower
	## sentries; theft goes on with a rat standing on the vault; a knocked-out
	## rat is out for 10 s and then protected for 3; three hits in 30 s send a
	## rat home; a machine in a pit digs its way out.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0, "mm_night_len": 900.0})
	var mm := m.menagerie
	# night stays dark once it falls
	mm.phase_t = 0.01
	mm.step(DT)
	check(mm.night and mm.night_amount() > 0.99, "dusk turns straight into a dark night (%.2f)" % mm.night_amount())
	mm.phase_t = 300.0
	check(mm.night_amount() > 0.99, "and it stays dark mid-night")
	mm.phase_t = 3.0
	check(mm.night_amount() < 0.6, "lightening only at dawn")
	# toughness
	mm.day = 1
	check(is_equal_approx(mm.hp_mult(), Config.MM_HP_MULT) and Config.MM_HP_MULT < 1.0,
		"machines start at their roster hp x %.2f (a little under the table)" % Config.MM_HP_MULT)
	mm.day = 3
	check(is_equal_approx(mm.hp_mult(), Config.MM_HP_MULT * 1.08), "a little tougher every night (4%)")
	mm.day = 40
	check(is_equal_approx(mm.hp_mult(), Config.MM_HP_MULT * 1.4), "up to +40%: nights get harder by their mix, not by hp")
	mm.day = 1
	# prices and fire rate
	var price := 0
	for it: Dictionary in ClassDefs.SHOP:
		if it["id"] == "scrap_sentry":
			price = int(it["cost"])
	check(price == 50 and Config.MM_UPGRADE[1] == 75 and Config.MM_UPGRADE[2] == 150, "sentries: 50, then 75 and 150 to upgrade")
	check(is_equal_approx(float(MenagerieSystem.SCRAP_TIERS[0]["rate"]), 0.55), "and fire at half the old rate")
	# a rat standing on the vault doesn't stop a theft
	for a in mm.autos.duplicate():
		mm._remove(a, false)
	mm._bury()
	var r := m.spawn_rat(0, "digger", false)
	var h := mm.spawn("hound", mm.nests.keys()[0])
	h.position = MapGenerator.spawn_point(0)
	h.unstick()
	r.position = h.position + Vector3(0.8, 0, 0)
	r.unstick()
	var before := m.scores[0]
	for i in int(1.5 / DT):
		r.wish = Vector3.ZERO
		m.step(DT)
		if h.cheese > 0:
			break
	check(h.cheese > 0 and m.scores[0] < before, "a machine steals from the vault with a rat standing right there")
	mm._remove(h, false)
	mm._bury()
	# four knocks in 10 s: back to base for 10 s, then 3 s protected
	r.mm_grace = 0.0
	mm.recent_hits.clear()
	for k in Config.MM_HITS_HOME:
		r.mm_immune = 0.0
		r.mm_evade = 0.0
		mm.hit_rat(r, r.position + Vector3(1, 0, 0), "hound")
	check(mm.downed.has(r.id) and is_equal_approx(float(mm.downed[r.id]), 10.0), "four knocks: back to base, out for 10 s")
	run(m, 9.5)
	check(mm.downed.has(r.id), "still out at 9.5 s")
	run(m, 0.7)
	check(not mm.downed.has(r.id) and r.mm_grace > 2.0, "back at the colony, protected")
	r.mm_immune = 0.0
	check(not mm.hit_rat(r, r.position + Vector3(1, 0, 0), "hound") and r.mm_hits == 0, "the machines can't touch it while protected")
	mm.tool_cd[r.id] = 0.0
	check(mm.use_wrench(r, Vector3.FORWARD) != "", "and it can't fight either")
	run(m, 3.2)
	check(r.mm_grace <= 0.0, "protection wears off after 3 s")
	var home := MapGenerator.base_center(0)
	r.position = MapGenerator.base_center(0) + Vector3(0, 40, 0)   # (out of the way: a breaker would come for it)
	# dug in: a machine at the bottom of a sealed stone pit digs its way out toward the vault
	var p := Vector3i(home.x + 26, 0, home.z)
	var top := m.world.surface_y(p.x, p.z)
	for y in range(top - 5, top + 1):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var hole := absi(dx) <= 0 and absi(dz) <= 0 and y > top - 5
				m.world.set_block(Vector3i(p.x + dx, y, p.z + dz), Blocks.AIR if hole else Blocks.STONE)
	var hd := mm.spawn("hound", mm.nests.keys()[0])
	hd.position = Vector3(p.x + 0.5, top - 4, p.z + 0.5)
	hd.unstick()
	for i in int(10.0 / DT):
		m.step(DT)
	check(m.world.get_cell(Vector3i(p.x + 1, top - 4, p.z)) == Blocks.STONE and m.world.get_cell(Vector3i(p.x - 1, top - 4, p.z)) == Blocks.STONE,
		"a follower (Hound) can't chew through stone: only breachers can")
	mm._remove(hd, false)
	mm._bury()
	var d := mm.spawn("staplejaw", mm.nests.keys()[0])
	d.position = Vector3(p.x + 0.5, top - 4, p.z + 0.5)
	d.unstick()
	var d0 := Vector2(d.position.x - home.x, d.position.z - home.z).length()
	for i in int(40.0 / DT):
		m.step(DT)
		if not mm.autos.has(d) or d.position.y >= top + 0.9:
			break
	check(mm.autos.has(d) and (d.position.y >= top + 0.9 or Vector2(d.position.x - home.x, d.position.z - home.z).length() < d0 - 4.0),
		"a breacher (Staplejaw Tiger) stuck in a pit digs its way out (y %.1f of %d)" % [d.position.y, top + 1])
	# the results screen speaks of rats, not teams
	for w: int in [0, 1]:
		m.winner = w
		var rs := ResultsScreen.new()
		rs.m = m
		rs.me = r
		add_child(rs)
		var texts := []
		for l in rs.find_children("*", "Label", true, false):
			texts.append((l as Label).text)
		var want := "RATS WIN!" if w == 0 else "THE BURROW HAS FALLEN - RATS LOSE"
		check(want in texts and not texts.any(func(t: String) -> bool: return t.contains("TEAM WINS")), "results: %s" % want)
		rs.free()
	end(m)


func test_paper_props_dig() -> void:
	## Paper flowers sit on grass and vanish when it is dug or built over;
	## digging the block under one and then its own cell must not touch the
	## freed card (it was a crash: "invalid previously freed instance").
	var m := new_match()
	var props := PaperProps.new()
	props.world = m.world
	add_child(props)
	props._scatter()
	var cells: Array = props._decor.keys()
	check(cells.size() > 0, "flowers and tufts are scattered on the grass (%d cells)" % cells.size())
	var under: Vector3i = Vector3i.ZERO
	for c: Vector3i in cells:
		if m.world.get_cell(c) == Blocks.GRASS:
			under = c
			break
	check(props._decor[under][0][0] is MultiMesh, "a flower card is an instance in a batch")
	check(props._flower_mms.size() <= 7, "the flowers and tufts draw in one batch per texture (%d)" % props._flower_mms.size())
	m.world.set_block(under + Vector3i.UP, Blocks.DIRT)
	m.world.set_block(under, Blocks.AIR)
	check(not props._decor.has(under) and not props._decor.has(under + Vector3i.UP), "dug out from under, the flower goes, and its other cell is cleared safely")   # (the headless renderer keeps no instance transforms to read back)

	props.queue_free()
	end(m)


func test_paper_gadgets() -> void:
	## On the papercraft set every gadget block has a craft material of its
	## own, and code-built models share cached paper materials.
	for id: int in [Blocks.LADDER, Blocks.SPRING, Blocks.TRAP_BLUE, Blocks.GATE_RED, Blocks.PIT_BLUE, Blocks.TELE_IN_BLUE,
			Blocks.SPAWNER, Blocks.SENTRY_SCRAP, Blocks.STASH_RED, Blocks.BUBBLE]:
		check(ChunkMesher.paper_code(id) != ChunkMesher.PAPER_PAPER, "%s is made of a craft material" % Blocks.DEFS[id][0])
	var a := PaperKit.mat(Color(0.7, 0.72, 0.76))
	check(a == PaperKit.mat(Color(0.7, 0.72, 0.76)) and a.shader != null, "paper materials are cached and built")
	check(PaperKit.mat(Color(0.4, 0.75, 1.0, 0.85)).shader != a.shader, "see-through paper uses the cellophane variant")
	var w := ToolModels.wrench()
	var mi := w.get_child(0).get_child(0) as MeshInstance3D
	check(mi.material_override is ShaderMaterial, "the tools are paper and foil, not flat colour")
	w.free()


func test_menagerie_pump_and_clock_rat() -> void:
	## The Pump Gun is about pressure: a machine pumped full bursts whatever
	## its hp, and the burst hits the machines round it; Iron Tom loses a
	## quarter of his hp each time and shrinks back. Machines wait a second
	## between attacks. The Clockwork Rat winds up visibly, then builds dirt
	## steps and bridges (a hit during the wind-up stops it).
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var r := m.spawn_rat(0, "digger", false)
	var home := MapGenerator.base_center(0)
	var at := Vector3(home.x + 20, 0, home.z)
	at.y = m.world.surface_y(int(at.x), int(at.z))
	r.position = at
	r.unstick()
	var t := mm.spawn("rhino", mm.nests.keys()[0])
	t.position = at + Vector3(0, 0, -4)
	t.unstick()
	t.stun = 999.0
	var near := mm.spawn("hound", mm.nests.keys()[0])
	near.position = t.position + Vector3(1.2, 0, 0)
	near.unstick()
	near.stun = 999.0
	var look := (t.center() - r.eye()).normalized()
	var need := int(t.pumps_needed())
	var hp0 := t.hp
	for i in need - 1:
		mm.tool_cd[r.id] = 0.0
		r.stun = 0.0
		mm.use_pump(r, look)
	check(mm.autos.has(t) and t.hp == hp0 and t.pumps == need - 1, "pumping inflates without chipping hp (%d of %d pumps)" % [int(t.pumps), need])
	var near_hp := near.hp
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, look)
	mm._bury()
	check(not is_instance_valid(t) or not mm.autos.has(t), "pumped full, a Stampede Rhino (150 hp) bursts whatever its hp")
	var near_gone := not is_instance_valid(near) or not mm.autos.has(near)
	check(near_gone or near.hp < near_hp, "and the burst hits the machine packed next to it")
	if not near_gone:
		mm._remove(near, false)
	mm._bury()
	var boss := mm.spawn("iron_tom", mm.nests.keys()[0])
	boss.position = at + Vector3(0, 0, -5)
	boss.unstick()
	boss.stun = 999.0
	look = (boss.center() - r.eye()).normalized()
	for i in int(boss.pumps_needed()):
		mm.tool_cd[r.id] = 0.0
		r.stun = 0.0
		mm.use_pump(r, look)
	check(mm.autos.has(boss) and absf(boss.hp - boss.max_hp * (1.0 - Config.MM_PUMP_BOSS)) < 1.0 and boss.deflate_t > 0.0,
		"Iron Tom blown up full loses a quarter of his hp and shrinks back (%d pumps)" % int(boss.pumps_needed()))
	run(m, Config.MM_PUMP_DEFLATE + 0.2)
	check(boss.pumps <= 0.0, "back to his own size, ready for more")
	mm._remove(boss, false)
	mm._bury()
	# a second between attacks
	var h := mm.spawn("hound", mm.nests.keys()[0])
	h.position = r.position + Vector3(0.9, 0, 0)
	mm._attack_rat(h, r)
	check(h.attack_cd >= 1.0, "machines wait a second between attacks (%.2f)" % h.attack_cd)
	mm._remove(h, false)
	mm._bury()
	# the Clockwork Rat
	check(MenagerieSystem.ROSTER.has("clock_rat") and MenagerieSystem.CATEGORY["clock_rat"] == "breacher"
		and int(MenagerieSystem.ROSTER["clock_rat"].get("carry", 2)) > 0, "the Clockwork Rat is a breacher that steals cheese too")
	r.position = home + Vector3(0, 40, 0)
	var cr := mm.spawn("clock_rat", mm.nests.keys()[0])
	var p := Vector3i(int(home.x) + 24, 0, int(home.z) + 6)
	var gy := m.world.surface_y(p.x, p.z)
	for dx in range(-1, 4):
		for dz in range(-2, 3):
			for y in range(gy - 3, gy + 4):
				m.world.set_block(Vector3i(p.x + dx, y, p.z + dz), Blocks.AIR if y >= gy else Blocks.STONE)
	cr.position = Vector3(p.x + 0.5, gy, p.z + 0.5)
	cr.unstick()
	cr.on_floor = true
	for y in range(gy - 3, gy):
		m.world.set_block(Vector3i(p.x + 1, y, p.z), Blocks.AIR)
	var gap := Vector3i(p.x + 1, gy - 1, p.z)
	check(mm._build_dirt(cr, Vector3.RIGHT, false, 0.0) and cr.state == "windup" and m.world.get_cell(gap) == Blocks.AIR,
		"at a gap it stops and winds up first (nothing built yet)")
	mm.damage_auto(cr, 1.0, r)
	mm._build_dirt(cr, Vector3.RIGHT, false, 1.0)
	check(m.world.get_cell(gap) == Blocks.AIR, "a hit during the wind-up stops the build")
	cr.build_cd = 0.0
	mm._build_dirt(cr, Vector3.RIGHT, false, 0.0)
	mm._build_dirt(cr, Vector3.RIGHT, false, Config.MM_RAT_WINDUP + 0.05)
	check(m.world.get_cell(gap) == Blocks.DIRT, "left alone, it bridges the gap with dirt")
	# a wall too tall to hop: wind up, jump, fill in under itself
	cr.build_cd = 0.0
	cr.stuck_t = 1.0
	cr.on_floor = true
	for y in range(gy, gy + 3):
		m.world.set_block(Vector3i(p.x + 1, y, p.z), Blocks.STONE)
	mm._build_dirt(cr, Vector3.RIGHT, true, 0.0)
	mm._build_dirt(cr, Vector3.RIGHT, true, Config.MM_RAT_WINDUP + 0.05)
	check(cr.vel.y > 0.0 and cr.pillar == Vector3i(p.x, gy, p.z), "boxed in, it winds up and jumps to build up")
	cr.position.y = gy + 1.2
	mm._build_dirt(cr, Vector3.RIGHT, true, 0.1)
	check(m.world.get_cell(Vector3i(p.x, gy, p.z)) == Blocks.DIRT, "and fills in under itself with dirt")
	check(not mm._buildable(Vector3i(MapGenerator.spawn_point(0).floor())), "never builds in the colony")
	end(m)


func test_menagerie_raids_v3() -> void:
	## Longer days with a ready vote; raids made of followers, specialists and
	## breachers by the night's mix; each nest sends its own share (wreck one,
	## its share never comes; wreck all, a peaceful night); bigger colonies
	## get bigger raids; carrying cheese is easier in this mode.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0, "mm_night_len": 600.0})
	var mm := m.menagerie
	check(is_equal_approx(Config.MM_DAY, 180.0) and Config.MM_START_SCRAP == 50 and Config.MM_START_CHEESE == 12,
		"3-minute days, 50 scrap and 12 cheese to start")
	var a := m.spawn_rat(0, "digger", false)
	var b := m.spawn_rat(0, "scout", false)
	var bot := m.spawn_rat(0, "builder", true)
	mm.vote_ready(a)
	check(mm.ready_votes.has(a.id) and mm.phase_t > 800.0, "one ready vote out of two players: the day goes on")
	mm.vote_ready(b)
	check(mm.phase_t <= Config.MM_READY_DUSK, "everyone ready (bots don't need asking): dusk falls")
	run(m, Config.MM_READY_DUSK + 0.1)
	check(mm.night and mm.ready_votes.is_empty(), "night: the votes are cleared")
	var share: int = (mm.queue[mm.queue.keys()[0]] as Array).size() if not mm.queue.is_empty() else 0
	check(share > 0 and absi(mm.wave_left - share * mm.nests.size()) < mm.nests.size() and mm.wave_left == mm.raid_total(mm.nests.size()),
		"each nest has its own (near-equal) share of the raid (%d each)" % share)
	var c: Vector3i = mm.queue.keys()[0]
	var left := mm.wave_left
	m.world.set_block(c, Blocks.AIR)
	mm.step(DT)
	check(not mm.queue.has(c) and mm.wave_left <= left - share + 1, "wreck a nest at night and the rest of its share never comes")
	# the mix
	var night1 := mm.category_mix(1)
	var night10 := mm.category_mix(10)
	check(is_equal_approx(night1.x, 0.73) and is_equal_approx(night1.z, 0.05) and is_equal_approx(night10.z, 0.2),
		"night 1 is mostly followers, about 5% breachers; by night 10 a fifth are breachers")
	check(is_equal_approx(mm.category_mix(4).z, 0.11), "and in between it blends (night 4: 11% breachers)")
	mm.day = 1
	mm.raid_phase = "frenzy"
	mm.theme = ""
	var breachers := 0
	for i in 200:
		if MenagerieSystem.CATEGORY[mm.pick_kind()] == "breacher":
			breachers += 1
	check(breachers < 30, "hardly any breachers on night 1 (%d of 200)" % breachers)
	mm.day = 10
	breachers = 0
	for i in 400:
		if MenagerieSystem.CATEGORY[mm.pick_kind()] == "breacher":
			breachers += 1
	check(breachers > 40 and breachers < 130, "about a fifth breachers on night 10 (%d of 400)" % breachers)
	mm.theme = "clamp_swarm"
	var mites := 0
	for i in 200:
		if mm.pick_kind() == "clamper":
			mites += 1
	check(mites > 80, "a themed night: half the raid from the theme (%d of 200 Clampers)" % mites)
	mm.theme = ""
	# colony size
	mm.day = 1
	var three := mm.raid_size()
	m.rats.erase(bot)
	m.rats.erase(b)
	check(three > mm.raid_size() * 1.15 and three < mm.raid_size() * 1.3, "a bigger colony faces a somewhat bigger raid (%.0f vs %.0f)" % [three, mm.raid_size()])
	m.rats.append(b)
	m.rats.append(bot)
	# a peaceful night with no nests
	for n: Vector3i in mm.nests.keys():
		m.world.set_block(n, Blocks.AIR)
	mm.night = false
	mm.phase_t = 0.01
	mm.step(DT)
	check(mm.night and mm.wave_left == 0 and mm.queue.is_empty(), "every nest wrecked: a peaceful night")
	# carrying is easier in this mode
	a.carried = 1
	var walk := a.move_speed()
	a.carried = 0
	check(absf(walk / a.move_speed() - minf(1.0, Config.CARRY_SPEED[1] * Config.MM_CARRY_EASE)) < 0.02, "carrying cheese is less of a slowdown here")
	end(m)
	var race := new_match()
	check(is_equal_approx(Rat.carry_ease, 1.0), "(but not in the other modes)")
	end(race)


func test_menagerie_loose_cheese_and_heat() -> void:
	## Machines grab loose cheese off the ground and run it to a nest; they go
	## round spots where lots of them died lately (a fading death heat map);
	## they're a fifth slower; rats start with dirt and stone to build with.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var r := m.spawn_rat(0, "scout", false)
	check(int(r.mats["dirt"]) >= Config.MM_START_DIRT and int(r.mats["stone"]) >= Config.MM_START_STONE, "rats start with 50 dirt and 20 stone")
	r.position = MapGenerator.base_center(0) + Vector3(0, 40, 0)
	var h := mm.spawn("hound", mm.nests.keys()[0])
	check(is_equal_approx(h.move_speed(), Config.BASE_SPEED * 1.05 * Config.MM_AUTO_SPEED) and Config.MM_AUTO_SPEED <= 0.7, "machines move at %.0f%% of their roster speed (%.2f)" % [Config.MM_AUTO_SPEED * 100.0, h.move_speed()])
	# loose cheese
	var home := MapGenerator.base_center(0)
	var at := Vector3(home.x + 30, 0, home.z + 4)
	at.y = m.world.surface_y(int(at.x), int(at.z))
	h.position = at
	h.unstick()
	var pk := m.spawn_pickup("cheese", at + Vector3(4.0, 0.4, 0), Vector3.ZERO)
	for i in int(6.0 / DT):
		m.step(DT)
		if h.cheese > 0:
			break
	check(h.cheese == 1 and not m.pickups.has(pk), "a machine picks up loose cheese off the ground")
	var nest: Vector3i = mm._home_nest(h)
	var d0 := Vector2(h.position.x - nest.x, h.position.z - nest.z).length()
	for i in int(5.0 / DT):
		m.step(DT)
	check(Vector2(h.position.x - nest.x, h.position.z - nest.z).length() < d0 - 2.0, "and runs it off to a nest")
	mm._remove(h, false)
	mm._bury()
	# the heat map: a death warms its spot for MM_HEAT_WINDOW (30 s), then it's gone
	var spot := Vector3(home.x + 20, 0, home.z + 20)
	mm._add_heat(spot)
	check(mm.heat_at(spot) >= Config.MM_HEAT_AVOID, "one death heats up the spot (%.1f)" % mm.heat_at(spot))
	for k in int(25.0 / 0.5):
		mm._step_heat(0.5)
	check(mm.heat_at(spot) >= Config.MM_HEAT_AVOID, "25 s on, it is still avoided (%.2f)" % mm.heat_at(spot))
	for k in int(6.0 / 0.5):
		mm._step_heat(0.5)
	check(mm.heat_at(spot) == 0.0 and mm._deaths.is_empty(), "30 s on, it's forgotten")
	# a machine on its way to the vault with a fresh death ahead of it goes round
	for i in int(30.0 / DT):
		m.step(DT)
		if mm.nav.ready:
			break
	var w := mm.spawn("hound", mm.nests.keys()[0])
	var start := Vector3(home.x + 40, 0, home.z + 40)
	start.y = m.world.surface_y(int(start.x), int(start.z))
	w.position = start
	w.unstick()
	var c: Variant = Vector3i(w.position.floor())
	var ahead := Vector3.ZERO
	for i in 8:
		var nx: Variant = mm.nav.downhill(c as Vector3i)
		if nx == null:
			break
		c = nx
		ahead = Vector3(c as Vector3i) + Vector3(0.5, 0, 0.5)
	mm._add_heat(ahead)
	w.reroute_t = 0.0
	mm._reroute(w, mm.nav, Vector3i(w.position.floor()), DT)
	var off := Vector2(w.detour_goal.x - ahead.x, w.detour_goal.z - ahead.z).length()
	check(w.detour_goal_t > 0.0 and mm.heat_at(w.detour_goal) < Config.MM_HEAT_AVOID and off > 5.0
		and mm.nav.at(Vector3i(w.detour_goal.floor())) >= 0,
		"a death on its route: it picks a way round, on the field (%.0f blocks off to the side)" % off)
	# ...and walks it: round the spot, and on towards the vault
	var route0 := mm.nav.at(Vector3i(w.position.floor()))
	var closest := 1e9
	var route_best := route0
	for i in int(20.0 / DT):
		m.step(DT)
		if not mm.autos.has(w):
			break
		closest = minf(closest, Vector2(w.position.x - ahead.x, w.position.z - ahead.z).length())
		var dn := mm.nav.at(Vector3i(floori(w.position.x), floori(w.position.y + 0.05), floori(w.position.z)))
		if dn >= 0:
			route_best = mini(route_best, dn)
	check(closest > 2.0, "it keeps clear of where the machine died (%.1f blocks at the closest)" % closest)
	check(route_best < route0 - 15, "and still gets on towards the vault (route %d -> %d)" % [route0, route_best])
	end(m)


func test_menagerie_kill_credit_and_bots() -> void:
	## Every machine scrapped counts, for the colony and for whoever did it:
	## their wrench or pump, their sentries, traps, TNT and siege machines.
	## The results card shows it. Bots never break what players built.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var r := m.spawn_rat(0, "builder", false)
	var home := MapGenerator.base_center(0)
	var at := Vector3(home.x + 24, 0, home.z)
	at.y = m.world.surface_y(int(at.x), int(at.z))
	r.position = at
	r.unstick()
	var nest: Vector3i = mm.nests.keys()[0]
	var k0 := mm.killed
	# the wrench
	var a := mm.spawn("hound", nest)
	a.position = at + Vector3(0, 0, -1.2)
	a.stun = 999.0
	a.hp = 1.0
	mm.tool_cd[r.id] = 0.0
	r.stun = 0.0
	mm.use_wrench(r, (a.center() - r.eye()).normalized())
	check(int(r.stats.get("machines", 0)) == 1 and mm.killed == k0 + 1, "a wrench kill is the rat's (and the colony's)")
	# its sentry
	var cell := Vector3i(at.floor()) + Vector3i(3, 0, 3)
	m.world.set_block(cell, Blocks.AIR)
	m.world.set_block(cell + Vector3i.DOWN, Blocks.STONE)
	r.gadgets["scrap_sentry"] = 1
	r.position = Vector3(cell) + Vector3(0.5, 0, 2.5)
	check(m.try_place_gadget(r, cell, "scrap_sentry") == "" and mm.sentries.has(cell) and mm.sentries[cell].owner == r.id, "a sentry knows who built it")
	var b := mm.spawn("hound", nest)
	b.position = Vector3(cell) + Vector3(0.5, 0, -3.0)
	b.stun = 999.0
	b.hp = 1.0
	mm.sentries[cell].cd = 0.0
	for i in 20:
		mm._step_sentries(DT)
		if not mm.autos.has(b):
			break
	mm._bury()
	check(int(r.stats.get("machines", 0)) == 2, "its sentry's kill is the builder's")
	# TNT
	var c := mm.spawn("hound", nest)
	c.position = at + Vector3(6, 0, 6)
	c.hp = 1.0
	m.blast(c.center(), 2.0, 2.0, r.id)
	mm._bury()
	check(int(r.stats.get("machines", 0)) == 3, "a blast's kills are its owner's")
	# lava or a fall finishing off one the rat hurt
	var d := mm.spawn("hound", nest)
	d.position = at + Vector3(-6, 0, 6)
	d.stun = 999.0
	mm.damage_auto(d, 1.0, r)
	mm.damage_auto(d, 999.0, null)
	mm._bury()
	check(int(r.stats.get("machines", 0)) == 4, "finished off by lava after the rat hurt it: still the rat's")
	# a Scrap Cannon ball
	var e := mm.spawn("hound", nest)
	e.position = at + Vector3(-6, 3, -6)
	e.stun = 999.0
	e.hp = 1.0
	var shot := SiegeSystem.Shot.new()
	shot.owner = r.id
	shot.team = 0
	shot.pos = e.center() + Vector3(0, 0, 1.0)
	shot.vel = Vector3(0, 0, -20.0)
	m.siege._fly(shot, 0.1)
	mm._bury()
	check(int(r.stats.get("machines", 0)) == 5, "a cannonball's kill is the gunner's")
	# the results card
	var rs := ResultsScreen.new()
	rs.m = m
	rs.me = r
	m.winner = 0
	add_child(rs)
	var texts: Array = []
	for l in rs.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	check("Machines scrapped" in texts, "the results card shows each rat's machines scrapped")
	rs.free()
	# bots leave player-built blocks alone
	var bot := m.spawn_rat(0, "digger", true)
	var wall := Vector3i(at.floor()) + Vector3i(-3, 0, -3)
	m.world.set_block(wall, Blocks.AIR)
	r.position = Vector3(wall) + Vector3(0.5, 0, 2.5)
	check(m.try_place_mat(r, wall, "dirt") == "" and m.built_by_team(wall) == 0, "a player's block is marked as theirs")
	bot.position = Vector3(wall) + Vector3(0.5, 0, 1.6)
	bot.dig_cd = 0.0
	bot.stun = 0.0
	check(not m.try_dig(bot, wall) and m.world.get_cell(wall) == Blocks.DIRT, "a bot won't dig a block a teammate built")
	var natural := wall + Vector3i.DOWN + Vector3i(0, 0, 1)
	bot.dig_cd = 0.0
	check(m.built_by_team(natural) == -1 and m.try_dig(bot, natural), "but digs the map's own ground as before")
	r.dig_cd = 0.0
	check(m.try_dig(r, wall), "(players can still dig their own blocks)")
	end(m)
	var race := new_match()
	var rr := race.spawn_rat(0, "digger", false)
	var rs2 := ResultsScreen.new()
	rs2.m = race
	rs2.me = rr
	add_child(rs2)
	var t2: Array = []
	for l in rs2.find_children("*", "Label", true, false):
		t2.append((l as Label).text)
	check(not ("Machines scrapped" in t2), "(no machines row outside the Menagerie)")
	rs2.free()
	end(race)


func test_menagerie_bots_tinker() -> void:
	## Colony bots keep the colony's sentries up: a wrecked or damaged one is
	## repaired out of the bot's own scrap, and one in full repair upgraded,
	## paid like a player's (own scrap first, then the pool) but never
	## drawing the shared pool below BOT_MM_POOL_KEEP. At the workshop they buy
	## their own tool upgrades, lowest tier first, from their own pocket, and
	## they mine toward the next tier's price.
	var m := mm_match({"mm_day_len": 900.0})
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var bot := m.spawn_rat(0, "digger", true)
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	bot.unstick()
	var brain: BotBrain = null
	for b: BotBrain in m.bots:
		if b.rat == bot:
			brain = b
	check(brain != null, "the bot has a brain")
	var cell := ARENA + Vector3i(0, 0, -4)
	m.world.set_block(cell, Blocks.SENTRY_SCRAP)
	var s: MenagerieSystem.Sentry = mm.sentries[cell]
	s.hp = 0.0
	bot.scrap = 30
	m.team_bank[0]["scrap"] = 300
	var whacks := ceili(Config.MM_SENTRY_HP / Config.MM_REPAIR)
	var repaired_with := -1
	var pool_at_repair := -1
	for i in int(10.0 / DT):
		m.step(DT)
		if repaired_with < 0 and s.hp >= Config.MM_SENTRY_HP - 0.5:
			repaired_with = bot.scrap
			pool_at_repair = int(m.team_bank[0]["scrap"])
	check(repaired_with >= 0, "a wrecked sentry sends the bot over, and it is repaired to full (mode %s, %.0f hp)" % [brain.mode, s.hp])
	check(repaired_with == 30 - whacks and pool_at_repair == 300, "repairs cost the bot 1 scrap a whack from its own pocket, nothing from the pool (%d left)" % repaired_with)
	check(s.tier == 3, "then, with the pool stocked, it upgrades it to tier %d" % s.tier)
	var pool := int(m.team_bank[0]["scrap"])
	var paid: int = Config.MM_UPGRADE[1] + Config.MM_UPGRADE[2]
	check(bot.scrap == 0 and pool == 300 - (paid - repaired_with), "own scrap first, the pool topped up the rest (pool %d)" % pool)
	check(pool >= Config.BOT_MM_POOL_KEEP, "the pool is never drawn below %d" % Config.BOT_MM_POOL_KEEP)
	# a second sentry: the pool has only a little over its reserve, so the bot leaves it
	var cell2 := ARENA + Vector3i(3, 0, -4)
	m.world.set_block(cell2, Blocks.SENTRY_GLUE)
	var s2: MenagerieSystem.Sentry = mm.sentries[cell2]
	m.team_bank[0]["scrap"] = Config.BOT_MM_POOL_KEEP + 20
	bot.scrap = 0
	check(not brain._needs_tinker(s2), "an upgrade that would draw the pool below %d is not for a bot to buy" % Config.BOT_MM_POOL_KEEP)
	run(m, 3.0)
	check(s2.tier == 1 and int(m.team_bank[0]["scrap"]) == Config.BOT_MM_POOL_KEEP + 20 and brain.mode != "tinker",
		"it leaves that sentry alone and gets on with its day (mode %s)" % brain.mode)
	s2.hp = 50.0
	bot.scrap = 0
	check(not brain._needs_tinker(s2), "(with no scrap of its own it can't repair either; it holds %d)" % bot.scrap)
	bot.scrap = 5
	check(brain._needs_tinker(s2), "a single scrap is enough to start a repair")
	# its own tools, at the workshop
	bot.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	bot.unstick()
	bot.cls = bot.cls.duplicate()
	bot.cls["remote_shop"] = true
	s2.hp = Config.MM_SENTRY_HP
	bot.gear = "jetpack"   # (bots buy a jetpack first; this one has one)
	bot.scrap = 60
	for i in 6:
		brain.think(DT)
	check(bot.up("wrench_swing") == 1 and bot.up("pump_speed") == 1 and bot.up("pump_blast") == 0,
		"60 scrap: Wrench Swing 1 and Pump Speed 1, each tier %d, keeping %d back (%d, %d, %d; %d left)" % [Config.MM_UP_COST[0], Config.BOT_MM_RESERVE, bot.up("wrench_swing"), bot.up("pump_speed"), bot.up("pump_blast"), bot.scrap])
	check(bot.scrap == 60 - 2 * Config.MM_UP_COST[0], "paid from its own pocket (%d left)" % bot.scrap)
	check(int(m.team_bank[0]["scrap"]) == Config.BOT_MM_POOL_KEEP + 20, "(the pool untouched)")
	bot.upgrades = {"wrench_swing": 2, "pump_speed": 2, "pump_blast": 2}
	check(brain._next_upgrade() == "wrench_swing" and brain._scrap_enough() == Config.MM_UP_COST[2] + Config.BOT_MM_RESERVE,
		"it keeps mining until it can afford the next tier (%d)" % brain._scrap_enough())
	bot.upgrades = {"wrench_swing": 3, "pump_speed": 3, "pump_blast": 3}
	check(brain._next_upgrade() == "" and brain._scrap_enough() == BotBrain.SCRAP_ENOUGH, "all bought: back to the usual appetite")
	end(m)


func test_remap_all() -> void:
	## Settings -> Controls / Controller: "Remap all" walks through every key
	## (or controller button) in turn, showing which one and what it's on now;
	## a key another action had is swapped over; Skip, Exit and Reset to default.
	Inputs.reset_keys()
	Inputs.reset_pad()
	var jump_key := Inputs.key_of("jump")
	check(Inputs.rebind_swap("move_forward", jump_key) == String(Inputs.KEYS["jump"][1]) and Inputs.key_of("jump") == KEY_W,
		"a taken key swaps: the other action gets the old one")
	Inputs.reset_keys()
	check(Inputs.key_of("move_forward") == KEY_W and Inputs.key_of("jump") == KEY_SPACE, "Reset to default puts every key back")
	var pad_kept := false
	for ev in InputMap.action_get_events("jump"):
		pad_kept = pad_kept or ev is InputEventJoypadButton
	check(pad_kept, "changing a key leaves that action's controller button alone")
	var sw := Inputs.rebind_pad("jump", ["b", JOY_BUTTON_X])
	check(Inputs.pad_spec("jump") == ["b", JOY_BUTTON_X] and Inputs.pad_spec("interact") == ["b", JOY_BUTTON_A] and sw != "",
		"controller buttons can be remapped too, swapping as well")
	Inputs.rebind_pad("dash", ["b", JOY_BUTTON_Y])
	check(Inputs.pad_spec("descend") == ["b", JOY_BUTTON_Y], "(climb down follows dash)")
	var ev_ok := false
	for ev in InputMap.action_get_events("jump"):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_X:
			ev_ok = true
	check(ev_ok, "and the game's input map follows")
	Inputs.reset_pad()
	check(Inputs.pad_spec("jump") == ["b", JOY_BUTTON_A], "Reset buttons to default")
	# the walkthrough
	var sp := SettingsPanel.new()
	sp.section = "controls"
	add_child(sp)
	sp.start_remap_all(false)
	check(sp.waiting_for_key() and sp._seq[0] == "move_forward" and sp._seq_text.text.contains("Move forward") and sp._seq_text.text.contains("W"),
		"it starts at the first key, saying which and what it's on now")
	check(sp._key_buttons["move_forward"].modulate != Color.WHITE, "and that key lights up in the list")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_UP
	k.pressed = true
	sp._seq_input(k)
	check(Inputs.key_of("move_forward") == KEY_UP and sp._seq_i == 1, "press a key: mapped, on to the next")
	sp._seq_skip()
	check(sp._seq_i == 2 and Inputs.key_of("move_back") == KEY_S, "Skip keeps the current one")
	sp._seq_reset()
	check(Inputs.key_of("move_forward") == KEY_W and sp._seq_i == 0, "Reset to default (from the walkthrough) puts them all back")
	sp._seq_exit()
	check(not sp.waiting_for_key() and not sp._seq_layer.visible, "Exit stops")
	sp.free()
	var pp := SettingsPanel.new()
	pp.section = "controller"
	add_child(pp)
	pp.start_remap_all(true)
	check(pp._seq[0] == "jump" and pp._seq_text.text.contains("now on"), "the controller walkthrough starts at Jump")
	var bp := InputEventJoypadButton.new()
	bp.button_index = JOY_BUTTON_Y
	bp.pressed = true
	pp._seq_input(bp)
	var br := InputEventJoypadButton.new()
	br.button_index = JOY_BUTTON_Y
	br.pressed = false
	pp._seq_input(br)
	check(Inputs.pad_spec("jump") == ["b", JOY_BUTTON_Y] and pp._seq_i == 1, "press a button: mapped, on to the next")
	var tr := InputEventJoypadMotion.new()
	tr.axis = JOY_AXIS_TRIGGER_LEFT
	tr.axis_value = 1.0
	pp._seq_input(tr)
	check(Inputs.pad_spec("dash") == ["a", JOY_AXIS_TRIGGER_LEFT, 1], "a trigger works too")
	pp._seq_exit()
	pp.free()
	Inputs.reset_pad()
	Inputs.reset_keys()


func test_menagerie_knockback_combat() -> void:
	## Rats have no hp here. A machine's hit knocks them about (each machine its
	## own way), staggers them and knocks one cheese loose; four knocks in a
	## rolling 10 s sends a rat back to base, dropping the rest. A moment's
	## immunity after each hit, and a dash or double jump dodges. Mites don't
	## count. Machines go after rats with cheese, rats that hit them, rats
	## wrecking a nest, rats in their way; Hounds and Pouncers hunt anyone.
	var m := mm_match({"mm_days": 5, "mm_day_len": 900.0})
	var mm := m.menagerie
	var r := m.spawn_rat(0, "digger", false)
	check(r.get("hp") == null, "rats have no hp in this mode")
	var home := MapGenerator.base_center(0)
	var at := Vector3(home.x + 26, 0, home.z + 10)
	at.y = m.world.surface_y(int(at.x), int(at.z))
	var place := func() -> void:
		r.position = at
		r.vel = Vector3.ZERO
		r.stun = 0.0
		r.slow = 0.0
		r.mm_immune = 0.0
		r.mm_evade = 0.0
		r.unstick()
	place.call()
	r.carried = 3
	var loose0 := m.pickups.size()
	check(mm.hit_rat(r, at + Vector3(1, 0, 0), "hound") and r.carried == 2 and m.pickups.size() == loose0 + 1 and r.mm_hits == 1,
		"a hit knocks one cheese loose")
	check(not mm.hit_rat(r, at + Vector3(1, 0, 0), "hound") and r.mm_hits == 1, "and for a moment no other hit lands (no stun-locks)")
	r.mm_immune = 0.0
	mm.on_motion(r, "dash")
	check(r.mm_evade > 0.0 and not mm.hit_rat(r, at + Vector3(1, 0, 0), "hound"), "a dash (or double jump) dodges")
	# each machine knocks you about its own way
	var kicks := {}
	for kind: String in ["hound", "pouncer", "rhino", "staplejaw", "inkling", "iron_tom"]:
		place.call()
		mm.recent_hits.clear()
		mm.hit_rat(r, at + Vector3(1, 0, 0), kind)
		kicks[kind] = [Vector2(r.vel.x, r.vel.z).length(), r.vel.y, r.stun, r.slow]
	check(kicks["pouncer"][0] > kicks["hound"][0] * 1.5, "a Pouncer knocks you much further than a Hound")
	check(kicks["rhino"][0] > kicks["hound"][0] * 1.5 and kicks["rhino"][1] > kicks["hound"][1] * 1.5, "a Stampede Rhino bowls you away")
	check(kicks["staplejaw"][2] > kicks["hound"][2], "a Staplejaw's chomp holds you a moment longer")
	check(kicks["inkling"][3] > 0.0, "an Inkling's splash of ink leaves you slow")
	check(kicks["iron_tom"][0] > kicks["pouncer"][0], "and Iron Tom's slam is the biggest of all")
	# mites slow you but don't count
	place.call()
	mm.recent_hits.clear()
	r.mm_hits = 0
	var mite := mm.spawn("clamper", mm.nests.keys()[0])
	mm._attack_rat(mite, r)
	check(r.mites == 1 and r.mm_hits == 0, "a Clamper latches on, but doesn't count as a knock")
	r.mites = 0
	# four in 10 s: back to base, dropping the rest
	place.call()
	mm.recent_hits.clear()
	r.carried = 3
	for k in Config.MM_HITS_HOME:
		r.mm_immune = 0.0
		mm.hit_rat(r, at + Vector3(1, 0, 0), "hound")
	check(mm.downed.has(r.id) and r.carried == 0, "the fourth knock in 10 s sends it back to base, dropping the rest of its cheese")
	run(m, Config.MM_RESPAWN + 0.2)
	check(not mm.downed.has(r.id) and r.mm_hits == 0, "back again with a clean slate")
	run(m, Config.MM_GRACE + 0.1)
	place.call()
	mm.recent_hits.clear()
	for k in 3:
		r.mm_immune = 0.0
		mm.hit_rat(r, at + Vector3(1, 0, 0), "hound")
	m.time += Config.MM_HIT_WINDOW + 0.5
	mm._step_rats(DT)
	check(r.mm_hits == 0, "knocks drop off after 10 s (the window rolls)")
	# who they go after
	place.call()
	r.carried = 0
	var claw := mm.spawn("staplejaw", mm.nests.keys()[0])
	claw.position = at + Vector3(3, 0, 0)
	var hound := mm.spawn("hound", mm.nests.keys()[0])
	hound.position = at + Vector3(-3, 0, 0)
	check(mm._pick_target(claw) == null, "most machines leave a rat minding its own business alone")
	check(mm._pick_target(hound) == r, "Hounds hunt any rat")
	r.carried = 1
	check(mm._pick_target(claw) == r, "a rat carrying cheese is a target for everyone")
	r.carried = 0
	claw.provoked_by = r.id
	claw.provoked_t = m.time
	check(mm._pick_target(claw) == r, "hit a machine and it hits back")
	claw.provoked_by = -1
	var nest: Vector3i = mm.nests.keys()[0]
	var guard := mm.spawn("rhino", nest)
	guard.position = Vector3(nest) + Vector3(4.5, 0, 0.5)
	r.position = Vector3(nest) + Vector3(1.5, 0, 0.5)
	r.dig_cd = 0.0
	m.try_dig(r, nest)
	check(mm._pick_target(guard) == r, "dig at a nest and the machines round it defend it")
	# sight: a machine only notices a rat a few blocks off, and keeps after one a little further
	r.position = at
	r.carried = 1
	claw.target_rat = -1
	claw.position = at + Vector3(Config.MM_SIGHT + 1.0, 0, 0)
	check(mm._pick_target(claw) == null, "a cheese carrier %.0f blocks off goes unnoticed" % (Config.MM_SIGHT + 1.0))
	claw.position = at + Vector3(Config.MM_SIGHT - 1.0, 0, 0)
	check(mm._pick_target(claw) == r, "...but not %.0f blocks off" % (Config.MM_SIGHT - 1.0))
	claw.target_rat = r.id
	claw.position = at + Vector3(Config.MM_SIGHT_KEEP - 1.0, 0, 0)
	check(mm._pick_target(claw) == r, "once after it, the machine keeps chasing to %.0f blocks" % (Config.MM_SIGHT_KEEP - 1.0))
	claw.position = at + Vector3(Config.MM_SIGHT_KEEP + 1.0, 0, 0)
	check(mm._pick_target(claw) == null, "and loses it beyond that")
	r.carried = 0
	hound.target_rat = -1
	hound.position = at + Vector3(Config.MM_SIGHT * 1.4 + 1.0, 0, 0)
	check(mm._pick_target(hound) == null, "even a Hound doesn't see a rat across the field")
	end(m)


func _key(code: int, pressed := true) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.keycode = code
	k.pressed = pressed
	return k


func test_smart_pockets() -> void:
	## The 4 Smart Pockets: everything sorts itself into 1 Tools, 3 Blocks
	## (with the block tools) and 4 Gizmos, and 2 Favorites mirrors the
	## starred things; 1-4 / the wheel / LB RB pick a pocket (wrapping);
	## Q / E (or the pocket's number again) flip inside it; new things are
	## auto-equipped into an empty pocket; T / X fire the abilities; Tab the gear.
	var keep := _stars_fresh()
	var m := new_match()
	var r := arena_rat(m, 0, "builder")
	flat_arena(m, ARENA, 6)
	r.gadgets.clear()
	r.gadgets["trap"] = 2
	r.gadgets["spring"] = 0
	r.gear = ""
	r.mats["dirt"] = 5
	r.mats["stone"] = 0
	r.mats["ice"] = 2
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	check(PlayerController.POCKETS == ["tools", "favorites", "blocks", "gizmos"], "the pockets: 1 Tools, 2 Favorites, 3 Blocks, 4 Gizmos")
	check(ctl.sel == 2 and ctl.current() == "dirt" and ctl.cat == "blocks", "a fresh kit: the Blocks pocket in hand, dirt (%s)" % ctl.current())
	check(ctl.pocket_item(0) == "bonk" and ctl.pocket_item(1) == "" and ctl.pocket_item(3) == "trap",
		"Bonk in Tools, no starred thing owned yet, the trap in Gizmos (%s)" % str([ctl.pocket_item(0), ctl.pocket_item(1), ctl.pocket_item(3)]))
	check(ctl.pocket_items(2) == ["dirt", "ice", "paint", "chisel", "pantograph", "paintbrush"],
		"the Blocks pocket: the blocks you have (stone used up left out), then the block tools (%s)" % str(ctl.pocket_items(2)))
	check(ctl.pocket_items(0) == ["bonk"], "Tools: Bonk (%s)" % str(ctl.pocket_items(0)))
	for it: String in ["dirt", "stone", "ice", "obsidian", "teamblock", "gate", "paint", "chisel", "pantograph", "paintbrush"]:
		check(PlayerController.role_of(it) == "blocks", "%s sorts into Blocks" % it)
	for it: String in ["spring", "ladder", "teleporter", "impulse", "trap", "tnt", "dynamite", "decoy", "windup", "stash", "cannon", "dozer", "scrap_sentry", "glue_sentry",
			"paperweight", "whiteout", "stapler_sentry"]:
		check(PlayerController.role_of(it) == "gizmos", "%s sorts into Gizmos" % it)
	for it: String in ["bonk", "wrench", "pumpgun"]:
		check(PlayerController.role_of(it) == "tools", "%s sorts into Tools" % it)
	for it: String in ClassDefs.SHOP.map(func(x: Dictionary) -> String: return String(x["id"])):
		if ClassDefs.UPGRADES.has(it):
			check(PlayerController.pocket_of(it) < 0, "%s: an upgrade, never in a pocket" % it)
			continue
		check(ClassDefs.GEAR.has(it) != (PlayerController.pocket_of(it) >= 0), "%s: a pocket of its own, or gear" % it)
	check(PlayerController.pocket_of("jetpack") == -1 and PlayerController.pocket_of("ability_1") == -1 and PlayerController.pocket_of("scrap") == -1,
		"gear, abilities and scrap are off the pockets")
	check(not PlayerController.can_star("jetpack") and not PlayerController.can_star("scrap") and PlayerController.can_star("bonk"),
		"gear and scrap can't be starred; a pocket's things can")
	check(not Inputs.KEYS.has("weapon") and not Inputs.KEYS.has("item_9"), "no R and no slots 5-9 any more")
	# 1-4 and the wheel: pockets, wrapping
	ctl._unhandled_input(_key(KEY_4))
	check(ctl.sel == 3 and ctl.current() == "trap" and r.equipped == "trap", "4: the Gizmos pocket, the trap equipped")
	check(ctl.trigger_verbs() == ["Dig", "Deploy"], "and the triggers read Dig / Deploy (%s)" % str(ctl.trigger_verbs()))
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	ctl._unhandled_input(wheel)
	check(ctl.sel == 0, "the wheel past 4 comes to 1")
	ctl._unhandled_input(wheel)
	check(ctl.sel == 1, "the wheel: the next pocket")
	ctl.cycle_pocket(-1)
	ctl.cycle_pocket(-1)
	check(ctl.sel == 3, "and before 1 comes 4")
	ctl._unhandled_input(_key(KEY_2))
	check(ctl.sel == 1 and ctl.current() == "" and ctl._lmb_digs(), "an empty Favorites pocket in hand: the left mouse digs")
	# Q / E, and the pocket's own number again, flip inside the pocket
	ctl._unhandled_input(_key(KEY_3))
	ctl._unhandled_input(_key(KEY_E))
	check(ctl.sel == 2 and ctl.current() == "ice" and ctl.picks[2] == "ice", "E: the next block (ice)")
	ctl._unhandled_input(_key(KEY_Q))
	check(ctl.current() == "dirt", "Q: back to dirt")
	ctl._unhandled_input(_key(KEY_Q))
	check(ctl.current() == "paintbrush", "Q again wraps round to the last block tool (the Colour Brush)")
	ctl._unhandled_input(_key(KEY_3))
	check(ctl.sel == 2 and ctl.current() == "dirt", "pressing 3 again flips on (to dirt)")
	ctl._unhandled_input(_key(KEY_4))
	ctl._unhandled_input(_key(KEY_E))
	check(ctl.current() == "trap" and ctl.flip_neighbor(1) == "", "one trap and no other gizmo: nothing to flip to")
	# a used-up item flips to the next by itself, and comes back
	ctl._unhandled_input(_key(KEY_3))
	r.mats["dirt"] = 0
	check(ctl.current() == "ice" and ctl.picks[2] == "dirt", "dirt used up: the pocket shows ice, still keeping dirt as its pick")
	r.mats["dirt"] = 3
	check(ctl.current() == "dirt", "dirt again: back to dirt")
	# Tools: Bonk swings
	ctl._unhandled_input(_key(KEY_1))
	check(ctl.current() == "bonk" and ctl.cat == "bonk" and ctl.tool == PlayerController.Tool.DIG, "1: Bonk in hand")
	var guard := arena_rat(m, 1, "builder")
	guard.position = r.position + Vector3(1.0, 0, 0)
	r.dig_cd = 0.0
	check(ctl._lmb_digs(), "the left mouse swings it")
	ctl._swing()
	check(r.dig_cd > 0.0, "and a swing bonks (cooldown %.2f)" % r.dig_cd)
	guard.position = Vector3(ARENA) + Vector3(-5, 0, -5)
	check(ctl.set_pick("pantograph") == "" and ctl.sel == 2 and ctl.tool == PlayerController.Tool.PANTOGRAPH, "the Pantograph is in the Blocks pocket")
	# T / X: the abilities, straight away, the hand untouched
	ctl.aim = {"cell": ARENA + Vector3i(2, -1, 0), "normal": Vector3i(0, 1, 0), "point": Vector3(ARENA) + Vector3(2.5, 0, 0.5)}
	r.ability_cd[0] = 0.0
	ctl._unhandled_input(_key(KEY_T))
	ctl._unhandled_input(_key(KEY_T, false))
	check(float(r.ability_cd[0]) > 0.0 and ctl.current() == "pantograph", "T fires the class ability (the hand is untouched)")
	ctl.aim = {}
	# worn gear has its own badge: Tab (X) uses it, and it's never in a pocket
	r.gear = "jetpack"
	check(ctl.set_pick("jetpack").contains("badge") and ctl.current() == "pantograph", "gear can't go in a pocket, and Manage Pockets says why")
	ctl.set_pick("dirt")
	ctl._unhandled_input(_key(KEY_TAB))
	ctl._unhandled_input(_key(KEY_TAB, false))
	check(r.gear_pressed and ctl.current() == "dirt" and ctl.hand == "", "Tab fires the jetpack; dirt stays in hand")
	r.gear_pressed = false
	ctl.aim = {}
	ctl._unhandled_input(_pad_button(JOY_BUTTON_X))
	ctl._unhandled_input(_pad_button(JOY_BUTTON_X, false))
	check(r.gear_pressed and ctl.pad_x_uses_gear(), "X on a controller uses it too, with no machine aimed at")
	r.gear_pressed = false
	r.gear = ""
	check(not ctl.pad_x_uses_gear(), "with no gear X keeps its old jobs (the Ready vote)")
	# the Grapple Gloves: Tab takes them in hand, the right mouse grabs and throws, Tab again puts them away
	r.gear = "gloves"
	ctl._unhandled_input(_key(KEY_TAB))
	ctl._unhandled_input(_key(KEY_TAB, false))
	check(ctl.hand == "gloves" and ctl.current() == "gloves" and ctl.trigger_verbs()[1] == "Grab / throw", "Tab takes the gloves in hand")
	ctl._secondary()
	check(ctl._gear_key == "place", "and the right mouse uses them")
	ctl.cancel_holds()
	ctl._unhandled_input(_key(KEY_TAB))
	ctl._unhandled_input(_key(KEY_TAB, false))
	check(ctl.hand == "" and ctl.current() == "dirt", "Tab again puts them away (dirt back in hand)")
	ctl._unhandled_input(_key(KEY_TAB))
	ctl._unhandled_input(_key(KEY_2))
	check(ctl.hand == "" and ctl.sel == 1, "a pocket key puts the gloves away too")
	r.gear = ""
	# auto-equip: something new goes in its home pocket; a starred thing shows in Favorites too
	r.gadgets["spring"] = 1
	check(ctl.place_new("spring") == 3 and ctl.pocket_item(3) == "trap", "a Spring bought goes in Gizmos, behind the trap")
	check(ctl.is_starred("spring") and ctl.pocket_items(1) == ["spring"] and ctl.current() == "spring",
		"the Builder starts with the Spring starred: it's in Favorites too, in hand (%s)" % str(ctl.pocket_items(1)))
	r.gadgets["ladder"] = 3
	ctl._auto_t = 0.0
	ctl._process(0.01)
	check(ctl.pocket_items(3) == ["ladder", "spring", "trap"] and ctl.pocket_item(3) == "trap", "a ladder joins Gizmos, the trap stays its item (%s)" % str(ctl.pocket_items(3)))
	check(ctl.pocket_items(1) == ["spring"], "an unstarred ladder stays out of Favorites")
	r.gadgets["tnt"] = 2
	ctl._auto_t = 0.0
	ctl._process(0.01)
	check(ctl.pocket_item(3) == "trap" and ctl.pocket_items(3).has("tnt"), "TNT joins Gizmos behind the trap")
	# right mouse deploys a trap; the paintbrush paints
	ctl.pick_pocket(3)
	ctl.aim = {"cell": ARENA + Vector3i(-2, -1, -2), "normal": Vector3i(0, 1, 0), "point": Vector3(ARENA) + Vector3(-1.5, 0, -1.5)}
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	ctl._secondary()
	check(m.world.get_cell(ARENA + Vector3i(-2, 0, -2)) != Blocks.AIR and int(r.gadgets["trap"]) == 1, "right mouse places the trap")
	ctl.select("blocks", "paintbrush")
	check(ctl.tool == PlayerController.Tool.BRUSH and ctl.sel == 2 and not ctl._lmb_digs(), "the paintbrush (Blocks) paints instead of digging")
	var wall := ARENA + Vector3i(0, 0, 2)
	m.world.set_block(wall, Blocks.DIRT)
	r.dig_cd = 0.0
	ctl.selected_color = 3
	ctl.aim = {"cell": wall, "normal": Vector3i(0, 0, -1), "point": Vector3(wall) + Vector3(0.5, 0.5, 0)}
	ctl._primary_press()
	check(m.world.get_cell(wall) == Blocks.PAINT_0 + 3, "left click paints the block")
	ctl.selected_color = 0
	ctl._secondary()
	check(ctl.selected_color == 3, "right click picks its colour up")
	ctl.select("blocks", "dirt")
	check(ctl._lmb_digs() and ctl.sel == 2, "with blocks in hand left click digs")
	# the last trap used: the pocket flips to the first gizmo left by itself
	r.gadgets["trap"] = 0
	check(ctl.pocket_item(3) == "ladder", "the traps used up: the pocket shows the ladder (%s)" % ctl.pocket_item(3))
	# the Menagerie kit: the Wrench is the Tools pocket's item
	r.gadgets["wrench"] = 1
	r.gadgets["pumpgun"] = 1
	ctl.default_layout()
	check(ctl.pocket_item(0) == "wrench" and ctl.pocket_items(0) == ["bonk", "wrench", "pumpgun"], "an owned Wrench seeds the Tools pocket, Bonk and the Pump Gun beside it")
	ctl.pick_pocket(0)
	check(ctl.current() == "wrench" and r.equipped == "wrench" and ctl.trigger_verbs()[1] == "Repair / upgrade", "the Wrench in hand (RMB: repair / upgrade)")
	ctl.flip(1)
	check(ctl.current() == "pumpgun" and r.equipped == "pumpgun", "E: the Pump Gun")
	ctl.pick_pocket(2)
	check(r.equipped == "", "and the Menagerie tools are put away with another pocket")
	remove_child(ctl)
	ctl.free()
	end(m)
	_stars_restore(keep)


func _stars_fresh() -> String:
	## A career file of its own, so stars start at each class's defaults.
	var keep := Career.path
	Career.reset_for_tests("user://test_stars.cfg")
	return keep


func _stars_restore(keep: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_stars.cfg"))
	Career.path = keep
	Career._cfg = null


func test_favorite_stars() -> void:
	## Favorites (pocket 2): starred things show there as well as in their own
	## pocket; stars are saved per class; every class starts with some it can
	## use; the first gizmo bought with Favorites empty is starred for you.
	var keep := _stars_fresh()
	check(Career.stars("digger", ["x"]) == ["x"], "nothing saved: the defaults")
	var m := new_match()
	var r := arena_rat(m, 0, "digger")
	flat_arena(m, ARENA, 6)
	# every class starts with stars it can use
	for cls: String in ClassDefs.CLASSES:
		check(PlayerController.DEFAULT_STARS.has(cls), "%s has default stars" % cls)
		var other := arena_rat(m, 0, cls, Vector3(3, 0, 0))
		var c2 := PlayerController.new()
		c2.m = m
		c2.rat = other
		add_child(c2)
		check(not c2.pocket_items(1).is_empty(), "a new %s's Favorites pocket isn't empty (%s)" % [cls, str(c2.pocket_items(1))])
		remove_child(c2)
		c2.free()
	r.gadgets = {"dynamite": 2}
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	check(ctl.stars == ["dynamite", "ladder", "chisel"], "the Digger's stars: Dynamite, Ladder, Chisel (%s)" % str(ctl.stars))
	check(ctl.pocket_items(1) == ["dynamite", "chisel"], "Favorites: the starred things owned (no ladder yet) (%s)" % str(ctl.pocket_items(1)))
	check(ctl.pocket_items(3).has("dynamite") and ctl.pocket_items(2).has("chisel"), "and they stay in their own pockets too")
	ctl.pick_pocket(1)
	check(ctl.current() == "dynamite", "pocket 2: the first favourite")
	ctl.flip(1)
	check(ctl.sel == 1 and ctl.current() == "chisel" and ctl.tool == PlayerController.Tool.CHISEL, "E flips Favorites to the Chisel")
	check(ctl.set_pick("dynamite") == "" and ctl.sel == 1 and ctl.picks[1] == "dynamite", "Manage Pockets with Favorites in hand: a starred pick goes in Favorites")
	ctl.flip(1)
	# star / unstar
	check(not ctl.is_starred("ice") and ctl.toggle_star("ice") and ctl.is_starred("ice"), "starring Ice")
	check(not ctl.pocket_items(1).has("ice"), "none owned: not in Favorites yet")
	r.mats["ice"] = 2
	check(ctl.pocket_items(1).has("ice") and ctl.pocket_items(2).has("ice"), "some Ice: in Favorites and in Blocks")
	check(not ctl.set_star("jetpack", true) and not ctl.set_star("scrap", true) and not ctl.is_starred("jetpack"), "gear and scrap can't be starred")
	check(Career.stars("digger") == ctl.stars, "stars are saved for the class")
	var cfg := ConfigFile.new()
	check(cfg.load("user://test_stars.cfg") == OK and Array(cfg.get_value("favorites", "digger", [])).has("ice"), "in the career file, under favorites")
	check(Career.stars("scout", ["spring"]) == ["spring"], "another class keeps its own")
	# unstarring Favorites' own item: the pocket shows the next favourite
	check(ctl.current() == "chisel" and not ctl.toggle_star("chisel"), "unstarring the Chisel in hand")
	check(ctl.sel == 1 and ctl.picks[1] == "" and ctl.current() != "chisel" and ctl.pocket_items(1).has(ctl.current()),
		"Favorites shows the next starred thing (%s)" % ctl.current())
	check(ctl.pocket_items(2).has("chisel"), "the Chisel is still in Blocks")
	ctl.default_layout()
	check(not ctl.is_starred("chisel") and ctl.is_starred("ice"), "the stars come back as they were left (%s)" % str(ctl.stars))
	# a class change: that class's stars
	r.class_id = "scout"
	r.cls = ClassDefs.CLASSES["scout"]
	ctl.revalidate()
	check(ctl.stars == ["spring", "trap", "bonk"] and ctl.pocket_items(1) == ["bonk"], "a class change: the Scout's stars (only Bonk owned) (%s)" % str(ctl.pocket_items(1)))
	# Favorites emptied: the first gizmo bought is starred for you, once
	for it: String in ctl.stars.duplicate():
		ctl.set_star(it, false)
	check(ctl.pocket_items(1).is_empty() and ctl.pocket_item(1) == "", "everything unstarred: Favorites is empty")
	r.mats["stone"] = 4
	ctl.place_new("stone", true)
	check(not ctl.is_starred("stone"), "a block bought isn't starred")
	r.gadgets["windup"] = 1
	ctl.place_new("windup")
	check(not ctl.is_starred("windup"), "nor a gizmo picked up")
	r.gadgets["decoy"] = 1
	ctl.place_new("decoy", true)
	check(ctl.is_starred("decoy") and ctl.pocket_item(1) == "decoy" and ctl.pocket_item(3) != "", "the first gizmo bought: starred into Favorites")
	ctl.set_star("decoy", false)
	r.gadgets["trap"] = 1
	ctl.place_new("trap", true)
	check(not ctl.is_starred("trap"), "only once a match")
	remove_child(ctl)
	ctl.free()
	end(m)
	_stars_restore(keep)


func test_saved_loadouts() -> void:
	## Each pocket's item and the pocket in hand are saved per class and mode;
	## an older loadout (the old four pockets or the nine-slot bar) moves each
	## item to its new home pocket; a class change gets that class's own.
	var keep := _stars_fresh()
	var path := "user://test_loadouts.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	PlayerController.loadout_path = path
	PlayerController.loadouts_on = true
	var m := new_match()
	var r := arena_rat(m, 0, "builder")
	flat_arena(m, ARENA, 6)
	r.gadgets = {"trap": 2, "spring": 1, "ladder": 2}
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	check(ctl.pocket_item(3) == "ladder", "a fresh kit: the first gizmo (%s)" % ctl.pocket_item(3))
	ctl.pick_pocket(3)
	ctl.flip(1)   # (flips are saved)
	ctl.pick_pocket(0)
	var cfg := ConfigFile.new()
	check(cfg.load(path) == OK and cfg.has_section_key("loadouts", "builder_race"), "the loadout is saved for this class and mode")
	var saved := cfg.get_value("loadouts", "builder_race") as Dictionary
	check(Array(saved.get("picks", []))[3] == "spring" and int(saved.get("v", 0)) == PlayerController.LOADOUT_VERSION, "with each pocket's item and its version")
	ctl.default_layout()
	check(ctl.pocket_item(3) == "spring" and ctl.sel == 0, "and comes back as it was left (%s, pocket %d)" % [str(ctl.picks), ctl.sel + 1])
	# the old four pockets (1 Blocks, 2 Mobility, 3 Traps & Defense, 4 Tools): each item to its new home, the first winning
	cfg.set_value("loadouts", "builder_race", {"picks": ["stone", "spring", "trap", "chisel"], "sel": 3})
	cfg.save(path)
	ctl.default_layout()
	check(ctl.picks[2] == "stone" and ctl.picks[3] == "spring" and ctl.picks[0] == "bonk" and ctl.sel == 2,
		"an old four-pocket loadout: stone to Blocks, the Spring to Gizmos, Blocks in hand (%s)" % str(ctl.picks))
	# an older nine-slot loadout
	cfg.set_value("loadouts", "builder_race", {"bar": ["stone", "dirt", "trap", "spring", "", "", "chisel", "", ""], "weapon": "bonk", "sel": 6})
	cfg.save(path)
	ctl.default_layout()
	check(ctl.picks[2] == "stone" and ctl.picks[3] == "trap" and ctl.sel == 2,
		"an old bar: stone in Blocks, the trap in Gizmos (%s)" % str(ctl.picks))
	cfg.set_value("loadouts", "builder_race", {"picks": ["spring", "dirt", "", ""], "sel": 9, "v": 2})
	cfg.save(path)
	ctl.default_layout()
	check(ctl.picks[0] == "bonk" and ctl.picks[1] != "dirt" and ctl.sel == 3, "an item saved in the wrong pocket (or unstarred in Favorites) is ignored; the pocket number is kept in range")
	cfg.set_value("loadouts", "builder_race", {"picks": ["", "spring", "", ""], "sel": 1, "v": 2})
	cfg.save(path)
	ctl.default_layout()
	check(ctl.picks[1] == "spring" and ctl.sel == 1 and ctl.current() == "spring", "a starred item saved in Favorites comes back there")
	r.class_id = "scout"
	r.cls = ClassDefs.CLASSES["scout"]
	ctl.revalidate()
	check(ctl._layout_class == "scout" and ctl.sel == 2, "a class change: the Scout's own kit")
	PlayerController.loadouts_on = false
	PlayerController.loadout_path = "user://loadouts.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	remove_child(ctl)
	ctl.free()
	end(m)
	_stars_restore(keep)


# ================================================================== themed arenas (map dropdown)

var _arenas: Array[String] = []   # the arenas the all-arena tests run over (empty: the handmade ones)


func _arena_ids() -> Array[String]:
	if OS.get_environment("BW_ARENA") != "":      # (one arena: BW_ARENA=<id>)
		var only: Array[String] = [OS.get_environment("BW_ARENA")]
		return only
	return _arenas if not _arenas.is_empty() else Arenas.core_ids()


func _arena_world(id: String, map_seed := 4242, mm := false, routes := false) -> Array:
	var w := VoxelWorld.new()
	w.visual = false
	var built := Arenas.generate(w, id, map_seed, MapGenerator.min_cheese(8), mm, routes)
	return [w, built]


func test_arenas_fair_and_connected() -> void:
	var sx := VoxelWorld.SX
	var sz := VoxelWorld.SZ
	check(Arenas.core_ids().size() == 18, "sixteen themed arenas, the Showroom and the Prop Gallery (besides the map pack)")
	for id: String in _arena_ids():
		var made := _arena_world(id)
		var w: VoxelWorld = made[0]
		Arenas.clear_cache()   # (built afresh, not copied)
		var again: VoxelWorld = _arena_world(id)[0]
		var other: VoxelWorld = _arena_world(id, 99)[0]
		check(w.data == again.data, "%s: the same seed builds the same arena" % id)
		check(w.data != other.data, "%s: another seed shuffles the details" % id)
		var mismatches := 0
		for y in VoxelWorld.SY:
			for z in sz:
				for x in sx / 2:
					if Blocks.rotate180(w.get_block(x, y, z)) != w.get_block(sx - 1 - x, y, sz - 1 - z):
						mismatches += 1
		check(mismatches == 0, "%s: red's half is blue's half turned round (%d mismatches)" % [id, mismatches])
		for rid: int in [Blocks.CHEESE, Blocks.SCRAP, Blocks.DIRT, Blocks.STONE, Blocks.LAVA, Blocks.WATER]:
			var half := Arenas._count_half(w, rid)
			check(half * 2 == w.data.count(rid), "%s: %s split evenly (%d of %d)" % [id, Blocks.block_name(rid), half, w.data.count(rid)])
		check(Arenas._count_half(w, Blocks.CHEESE) >= (MapGenerator.min_cheese(8) + 1) / 2, "%s: enough cheese for the match" % id)
		check(Arenas._count_half(w, Blocks.SCRAP) >= Arenas.MIN_SCRAP_HALF, "%s: enough scrap for a Scrap Race" % id)
		var door0 := Arenas._settle(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var door1 := Arenas._settle(w, Vector3i(MapGenerator.approach_point(1).floor()))
		var both := Arenas.routes_home(w, door0)
		check(door1.y > 0 and both[Arenas._idx(door1)] > 0, "%s: a rat walks from base to base and back (no digging, no double jumps)" % id)
		var ceiling := 0
		for x in sx:
			for z in sz:
				if Blocks.SOLID[w.get_block(x, VoxelWorld.SY - 1, z)] == 1:
					ceiling += 1
		check(ceiling < 80, "%s: nothing is cut off by the top of the world (%d blocks at the ceiling)" % [id, ceiling])
		w.free()
		again.free()
		other.free()


func test_microvoxel_prop_library() -> void:
	## The prebuilt chisel-art props: the six signature pieces, every piece
	## small enough for the Pantograph (9 x 9 x 9) whichever way it is turned,
	## each stamping genuine carved blocks.
	check(MicroProps.SIGNATURE.size() == 6, "six signature props")
	check(MicroProps.CYBER.size() == 4, "four cyber props")
	for id: String in MicroProps.SIGNATURE + MicroProps.CYBER:
		check(MicroProps.LIST.has(id), "%s is in the library" % id)
	var shown := MapGenerator.LOBBY_GALLERY.map(func(e: Array) -> String: return String(e[0]))
	for id: String in MicroProps.SIGNATURE + MicroProps.CYBER:
		check(shown.has(id), "the lobby gallery shows %s" % id)
	for id: String in MicroProps.LIST:
		for rot in 4:
			var size := MicroProps.size_of(id, rot)
			check(size.x <= 9 and size.y <= 9 and size.z <= 9, "%s (turned %d): %s fits the Pantograph" % [id, rot, size])
		var w := VoxelWorld.new()
		w.visual = false
		var cells := MicroProps.stamp(w, id, Vector3i(20, 40, 20))
		var carved := 0
		for c: Vector3i in cells:
			if w.micro.has(c):
				carved += 1
		check(not cells.is_empty() and carved >= 1, "%s: stamps %d blocks, %d of them carved" % [id, cells.size(), carved])
		w.free()


func test_arena_microvoxel_props() -> void:
	## Every arena dresses its half with 8 to 12 carved props (the copy gives
	## the other half the same), each within the Pantograph's 9 x 9 x 9, and
	## the carving turns round exactly: block (x, y, z) to (127 - x, y,
	## 127 - z), microvoxel (mx, my, mz) to (6 - mx, my, 6 - mz).
	const M := Blocks.MICRO
	for id: String in _arena_ids():
		var made := _arena_world(id)
		var w: VoxelWorld = made[0]
		var props: Array = made[1]["props"]
		check(props.size() >= 8 and props.size() <= 12, "%s: %d carved props in a half" % [id, props.size()])
		var big := 0
		for pr: Array in props:
			var size: Vector3i = pr[2]
			if size.x > 9 or size.y > 9 or size.z > 9:
				big += 1
		check(big == 0, "%s: every prop fits the Pantograph" % id)
		var carved := 0
		var bad := 0
		for c: Vector3i in w.micro:
			if c.x >= VoxelWorld.SX / 2:
				continue
			carved += 1
			var t := Vector3i(VoxelWorld.SX - 1 - c.x, c.y, VoxelWorld.SZ - 1 - c.z)
			if not w.micro.has(t) or Blocks.rotate180(w.get_cell(c)) != w.get_cell(t):
				bad += 1
				continue
			var a: PackedByteArray = w.micro[c]
			var b: PackedByteArray = w.micro[t]
			for my in M:
				for mz in M:
					for mx in M:
						if a[mx + M * (mz + M * my)] != b[(M - 1 - mx) + M * ((M - 1 - mz) + M * my)]:
							bad += 1
		check(carved >= 8, "%s: %d carved blocks in a half" % [id, carved])
		check(bad == 0, "%s: the carvings turn round exactly (%d mismatches)" % [id, bad])
		w.free()


func test_arena_cave_networks() -> void:
	## Under every arena: 14 to 16 cave networks a half on three tiers (upper
	## crawlspaces, mid caverns, the deep tier), at least three of the five
	## biomes, a level conveyor artery, 4 or 5 marked ladder shafts (the
	## Volcanic Ocean joins its undersea tunnels instead); all five biomes
	## turn up across the arenas.
	var all_biomes := {}
	for id: String in _arena_ids():
		var made := _arena_world(id)
		var w: VoxelWorld = made[0]
		var built: Dictionary = made[1]
		var nets: Array = built["caves"]
		var tiers := {}
		var biomes := {}
		for n: Array in nets:
			tiers[n[0]] = true
			if String(n[1]) != "":
				biomes[n[1]] = true
				all_biomes[n[1]] = true
		check(nets.size() >= 14 and nets.size() <= 16, "%s: %d cave networks a half" % [id, nets.size()])
		check(tiers.has("upper") and tiers.has("mid") and tiers.has("deep"), "%s: caves on three tiers (%s)" % [id, tiers.keys()])
		check(biomes.size() >= 3, "%s: %d cave biomes (%s)" % [id, biomes.size(), biomes.keys()])
		check((built["arteries"] as Array).size() >= 1, "%s: a level conveyor artery" % id)
		var shafts := int(built["shafts"])
		check(shafts >= 4 and shafts <= 5 or id == "ocean", "%s: %d ladder shafts down" % [id, shafts])
		w.free()
	check(all_biomes.size() == 5, "all five cave biomes turn up (%s)" % [all_biomes.keys()])


func test_arena_moon_pads() -> void:
	## The Celestial Moon Cheese's landing spots on every arena: the centre pad
	## is open to the sky and a rat walks to it from the base; 3 or 4 side pads
	## a half, each a level 3 x 3 with open sky over it, the other half's the
	## same turned round. (Built the way a match builds it, with the bots'
	## walking field, which keeps only the pads a rat can reach.)
	for id: String in _arena_ids():
		var made := _arena_world(id, 4242, false, true)
		var w: VoxelWorld = made[0]
		var built: Dictionary = made[1]
		var door := Arenas._settle(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var field := Arenas.routes_home(w, door)
		var c: Vector3i = built["centre_pad"]
		var sky := c.y > 0
		for y in range(maxi(c.y, 1), VoxelWorld.SY):
			if w.get_block(c.x, y, c.z) != Blocks.AIR:
				sky = false
		check(sky and Blocks.SOLID[w.get_block(c.x, c.y - 1, c.z)] == 1, "%s: the centre pad %s is open to the sky" % [id, c])
		check(c.y > 0 and field[Arenas._idx(c)] > 0, "%s: a rat walks to the centre pad" % id)
		var pads: Array = built.get("moon_pads", [])
		check(pads.size() >= 3 and pads.size() <= 4, "%s: %d side pads a half" % [id, pads.size()])
		var open := 0
		var mirrored := 0
		for p: Vector3i in pads:
			var ok := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if Blocks.SOLID[w.get_block(p.x + dx, p.y - 1, p.z + dz)] == 0:
						ok = false
					for y in range(p.y, VoxelWorld.SY):
						if w.get_block(p.x + dx, y, p.z + dz) != Blocks.AIR:
							ok = false
			if ok:
				open += 1
			var t := Vector3i(VoxelWorld.SX - 1 - p.x, p.y, VoxelWorld.SZ - 1 - p.z)
			if w.get_block(t.x, t.y, t.z) == Blocks.AIR and Blocks.SOLID[w.get_block(t.x, t.y - 1, t.z)] == 1 and field[Arenas._idx(p)] > 0:
				mirrored += 1
		check(open == pads.size(), "%s: every side pad is level with open sky (%d of %d)" % [id, open, pads.size()])
		check(mirrored == pads.size(), "%s: each side pad has its twin across the middle, and a rat walks to it" % id)
		w.free()


func test_arenas_rat_secrets() -> void:
	## The rats' world on every arena: loose dirt on a floor always leads to
	## something (a hollow within a few blocks' digging), in both halves; every
	## den and secret spot can be walked to from the base and back (a
	## settlement may be reached only down its dirt-plugged chimney); each
	## team gets the same; and the ways to the caves and the middle are there.
	var plugged := ["cache", "supplies", "hideout", "shortcut", "run", "chimney"]
	for id: String in _arena_ids():
		var made := _arena_world(id)
		var w: VoxelWorld = made[0]
		var secrets: Array = made[1]["secrets"]
		var both := Arenas.routes_home(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var kinds := {}
		var bad_dig: Array = []
		var bad_walk: Array = []
		var halves := [0, 0]
		for sec: Array in secrets:
			var c: Vector3i = sec[1]
			kinds[sec[0]] = int(kinds.get(sec[0], 0)) + 1
			halves[0 if c.x < MapGenerator.HALF else 1] += 1
			if plugged.has(sec[0]):
				var cost := Arenas.dig_to_hollow(w, c)
				if cost < 0 or cost > 7:
					bad_dig.append([sec[0], c, cost])
				var patch := false   # (and the sign is there: loose dirt on the floor, or the plug itself)
				for dz in range(-4, 5):
					for dx in range(-4, 5):
						for dy in range(-2, 0):
							patch = patch or w.get_block(c.x + dx, c.y + dy, c.z + dz) == Blocks.DIRT
				if not patch:
					bad_dig.append([sec[0], c, "no dirt"])
			if c.x < MapGenerator.HALF:
				var home := Arenas._settle(w, c)
				var chimney := false
				for o: Array in secrets:
					chimney = chimney or (o[0] == "chimney" and Vector2(o[1].x - c.x, o[1].z - c.z).length() < 12.0)
				if not ((home.y >= 0 and both[Arenas._idx(home)] > 0) or (sec[0] == "settlement" and chimney)):
					bad_walk.append([sec[0], c])
		check(bad_dig.is_empty(), "%s: every dirt-marked secret leads somewhere within a few blocks' digging (%s)" % [id, bad_dig])
		check(bad_walk.is_empty(), "%s: every den and secret can be walked to and back (%s)" % [id, bad_walk])
		check(halves[0] == halves[1] and halves[0] >= 8, "%s: both teams get the same secrets, plenty of them (%s)" % [id, halves])
		check(int(kinds.get("den", 0)) >= 4 and int(kinds.get("hideout", 0)) >= 2 and int(kinds.get("escape", 0)) == 2 and int(kinds.get("supplies", 0)) == 2,
				"%s: dens, hideouts, an escape tunnel and emergency supplies for each team (%s)" % [id, kinds])
		if id != "ocean":   # (the open sea leaves little floor to dig from)
			check(int(kinds.get("run", 0)) == 2 and int(kinds.get("shortcut", 0)) >= 2 and int(kinds.get("cache", 0)) >= 4,
					"%s: a smugglers' run each, shortcuts to the caves, caches (%s)" % [id, kinds])
		w.free()


func test_arenas_riches_and_caves() -> void:
	## Cheese and scrap spread through the whole half, much of it where you can
	## see it; caves under most of the map with ladder shafts down; obsidian,
	## small mushrooms and a themed stash on every arena.
	var half := MapGenerator.HALF
	for id: String in _arena_ids():
		var w: VoxelWorld = _arena_world(id)[0]
		var sectors := {Blocks.CHEESE: {}, Blocks.SCRAP: {}}
		var count := {Blocks.CHEESE: 0, Blocks.SCRAP: 0, Blocks.OBSIDIAN: 0, Blocks.SHROOM_CAP: 0}
		var showing := 0
		var caves := 0
		for x in half:
			for z in VoxelWorld.SZ:
				for y in VoxelWorld.SY:
					var id2 := w.get_block(x, y, z)
					if count.has(id2):
						count[id2] += 1
					if sectors.has(id2):
						sectors[id2][Vector2i(x / 16, z / 16)] = true
					if id2 == Blocks.CHEESE:
						for d: Vector3i in Arenas.DIRS:
							if Blocks.SOLID[w.get_block(x + d.x, y + d.y, z + d.z)] == 0:
								showing += 1
								break
		for sx in 4:
			for sz in 8:
				var open := 0
				for y in range(3, MapGenerator.GROUND - 8):
					for z in range(sz * 16, sz * 16 + 16):
						for x in range(sx * 16, sx * 16 + 16):
							if Blocks.SOLID[w.get_block(x, y, z)] == 0:
								open += 1
				if open > 60:
					caves += 1
		check(sectors[Blocks.CHEESE].size() >= 24, "%s: cheese in %d of 32 sectors" % [id, sectors[Blocks.CHEESE].size()])
		check(sectors[Blocks.SCRAP].size() >= 24, "%s: scrap in %d of 32 sectors" % [id, sectors[Blocks.SCRAP].size()])
		check(showing * 3 >= count[Blocks.CHEESE], "%s: %d of %d cheese show" % [id, showing, count[Blocks.CHEESE]])
		check(caves >= 22, "%s: caves under %d of 32 sectors" % [id, caves])
		var door := Arenas._settle(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var there_and_back := Arenas.routes_home(w, door)
		var in_caves := 0
		for i in there_and_back.size():
			if there_and_back[i] > 0 and i / (VoxelWorld.SX * VoxelWorld.SZ) < MapGenerator.GROUND - 9:
				in_caves += 1
		check(in_caves >= 1000, "%s: %d spots in the caves you can walk down to from the base and back" % [id, in_caves])
		check(count[Blocks.OBSIDIAN] >= 40, "%s: %d obsidian" % [id, count[Blocks.OBSIDIAN]])
		check(count[Blocks.SHROOM_CAP] >= 20, "%s: small mushrooms (%d cap blocks)" % [id, count[Blocks.SHROOM_CAP]])
		w.free()


func test_crystal_glow_tracks_crystals() -> void:
	## The crystal lights know every glow crystal on the map, and keep up as
	## crystals are mined or placed.
	var m := new_match({"arena": "mushroom", "seed": 4242})
	var glow := CrystalGlow.new()
	glow.m = m
	add_child(glow)
	var on_map := m.world.data.count(Blocks.GLOW)
	check(on_map > 20 and glow.crystal_count() == on_map, "the crystal lights find all %d glow crystals (%d)" % [on_map, glow.crystal_count()])
	var spot := Vector3i(40, MapGenerator.GROUND + 20, 70)
	m.world.set_block(spot, Blocks.GLOW)
	check(glow.crystal_count() == on_map + 1, "a new crystal gets counted")
	m.world.set_block(spot, Blocks.AIR)
	check(glow.crystal_count() == on_map, "a mined crystal is dropped")
	glow.queue_free()


func test_arenas_menagerie_both_bases() -> void:
	## The colony takes team 0's base (the arena is the same turned round, so
	## the other corner would play the same): nests round the far one, each
	## with a walking route to the vault (out to the far base's door and on
	## from there) - built from the bots' own walking field (routes on) or
	## without it, the same nests either way.
	for id: String in _arena_ids():
		var plain: VoxelWorld = _arena_world(id, 4242, false)[0]
		var plain_data := plain.data.duplicate()
		plain.free()
		for flip in [0, 1]:
			var made := _arena_world(id, 4242, true, flip == 1)
			var w: VoxelWorld = made[0]
			var nests: Array = made[1]["nests"]
			check(w.data == plain_data, "%s/%d: the Menagerie's arena is the same map (no turning round)" % [id, flip])
			if flip == 1:
				var other := _arena_world(id, 4242, true, false)
				check(other[1]["nests"] == nests, "%s: the same nests with or without the bots' walking field" % id)
				(other[0] as VoxelWorld).free()
			check(nests.size() == Arenas.NEST_SLOTS, "%s/%d: %d nest sites" % [id, flip, nests.size()])
			var far_door := Arenas._settle(w, Vector3i(MapGenerator.approach_point(1).floor()))
			var vault_door := Arenas._settle(w, Vector3i(MapGenerator.approach_point(0).floor()))
			var back := Arenas.routes_home(w, far_door)
			check(back[Arenas._idx(vault_door)] > 0, "%s/%d: the far base and the vault are linked on foot" % [id, flip])
			var ok := 0
			var far := MapGenerator.base_center(1)
			for c: Vector3i in nests:
				var d := Vector2(c.x - far.x, c.z - far.z).length()
				if back[Arenas._idx(c)] > 0 and d >= Arenas.NEST_MIN and d <= Arenas.NEST_MAX and not MapGenerator.in_any_base(c, 3.0):
					ok += 1
			check(ok == nests.size(), "%s/%d: every nest is round the far base with a route to the vault (%d/%d)" % [id, flip, ok, nests.size()])
			w.free()
	# the dropdown's arena reaches the Menagerie's nests
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup({"mode": "menagerie", "seed": 4242, "arena": "garden"}, false)
	check(m.menagerie.cave_slots.size() == Arenas.NEST_SLOTS, "a Menagerie match on an arena gets its nest sites (%d)" % m.menagerie.cave_slots.size())
	end(m)


func test_arenas_carriers_get_home() -> void:
	## The real controller (a bot) carrying cheese from the enemy's door to its
	## own base, on every arena; and the rats start on their bases' floors.
	for id: String in _arena_ids():
		var m := new_match({"arena": id, "seed": 4242})
		var home := m.spawn_rat(0, "scout", false)
		run(m, 0.5)
		check(home.on_floor and m.in_base(home), "%s: a rat spawns on its base floor (%s, floor %s, base %s)" % [id, home.position, home.on_floor, m.in_base(home)])
		var bot := m.spawn_rat(0, "scout", true)
		bot.position = MapGenerator.approach_point(1) + Vector3(-2, 0, -2)
		bot.carried = 1
		var start := m.scores[0]
		var respawns := [0]
		m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
			if kind == "respawn":
				respawns[0] += 1)
		var t := 0.0
		while t < 120.0 and m.scores[0] == start:
			m.step(1.0 / 30.0)
			t += 1.0 / 30.0
		print("    %s: carried home in %.0f s" % [id, t])
		check(m.scores[0] > start and respawns[0] == 0, "%s: a bot carries cheese from the enemy's door home (%.0f s, %d respawns, at %s)" % [id, t, respawns[0], str(bot.position.floor())])
		end(m)


func _evict_bonk(m: Match, guard: Rat, thief: Rat) -> bool:
	## One defender bonk on an intruder put back in the middle of the base.
	var mid := MapGenerator.base_center(0)
	thief.position = Vector3(mid.x + 1.0, MapGenerator.GROUND, mid.z)
	thief.vel = Vector3.ZERO
	thief.stun = 0.0 if thief.evict_t <= 0.0 else thief.stun
	guard.position = Vector3(mid.x, MapGenerator.GROUND, mid.z)
	guard.bonk_cd = 0.0
	guard.stun = 0.0
	return m.try_bonk(guard, thief)


func test_base_eviction() -> void:
	## Base Defense Bonk Eviction: four defender bonks on an intruder inside
	## your base throw it out (dazed first, then home, empty-pawed); a rat
	## holding cheese is never sent home with it; the count is forgotten a few
	## seconds after it leaves; bonks outside the base don't count.
	var m := new_match({"seed": 4242})
	var guard := m.spawn_rat(0, "scout", false)
	var thief := m.spawn_rat(1, "scout", false)
	var own := MapGenerator.base_center(1)
	for i in 3:
		check(_evict_bonk(m, guard, thief), "bonk %d lands" % (i + 1))
		check(thief.evict_hits == i + 1 and thief.evict_t == 0.0, "bonk %d: the count is %d (%d)" % [i + 1, i + 1, thief.evict_hits])
	# the fourth, carrying cheese: the cheese is knocked loose, the count waits at 3
	thief.carried = 1
	var loose := m.pickups.size()
	_evict_bonk(m, guard, thief)
	check(thief.evict_hits == Config.EVICT_BONKS - 1 and thief.evict_t == 0.0, "holding cheese: not evicted, the count waits at 3 (%d)" % thief.evict_hits)
	check(thief.carried == 0 and m.pickups.size() == loose + 1, "the cheese was knocked loose (%d carried, %d loose)" % [thief.carried, m.pickups.size() - loose])
	# empty-pawed now: one more does it
	_evict_bonk(m, guard, thief)
	check(thief.evict_hits == Config.EVICT_BONKS and thief.evict_t > 0.0 and thief.stun > 0.0, "the next empty-pawed bonk evicts: dazed (hits %d, daze %.1f, stun %.1f)" % [thief.evict_hits, thief.evict_t, thief.stun])
	var poofs := [0]
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "respawn":
			poofs[0] += 1)
	run(m, Config.EVICT_DAZE - 0.3)
	check(thief.evict_t > 0.0 and thief.stun > 0.0 and thief.position.distance_to(own) > 30.0, "still lying dazed near the base it raided (no instant trip home)")
	check(not _evict_bonk(m, guard, thief) or thief.evict_hits == Config.EVICT_BONKS, "bonking a dazed rat changes nothing")
	run(m, 0.6)
	check(thief.evict_t == 0.0 and thief.evict_hits == 0 and m.in_base(thief), "then it is back at its own base, the count cleared (at %s)" % thief.position)
	check(poofs[0] >= 2, "with a respawn poof where it lay and where it lands (%d)" % poofs[0])
	# the count is forgotten a few seconds after the intruder leaves
	_evict_bonk(m, guard, thief)
	_evict_bonk(m, guard, thief)
	check(thief.evict_hits == 2, "two fresh bonks (%d)" % thief.evict_hits)
	thief.position = Vector3(40, MapGenerator.GROUND + 20, 40)
	thief.stun = 0.0
	run(m, Config.EVICT_RESET * 0.5)
	thief.position = Vector3(40, MapGenerator.GROUND + 20, 40)
	check(thief.evict_hits == 2, "half the reset time outside: still counted")
	run(m, Config.EVICT_RESET * 0.5 + 0.2)
	check(thief.evict_hits == 0, "a few seconds outside the base: forgotten (%d)" % thief.evict_hits)
	# a bonk outside the base is just a bonk
	thief.position = Vector3(40, MapGenerator.GROUND + 20, 40)
	guard.position = thief.position + Vector3(1, 0, 0)
	guard.bonk_cd = 0.0
	thief.stun = 0.0
	check(m.try_bonk(guard, thief) and thief.evict_hits == 0, "a bonk away from the base doesn't count")
	# an intruder bonking a defender in the defender's base: nothing either
	var mid := MapGenerator.base_center(0)
	thief.position = Vector3(mid.x + 1.0, MapGenerator.GROUND, mid.z)
	guard.position = Vector3(mid.x, MapGenerator.GROUND, mid.z)
	thief.bonk_cd = 0.0
	thief.stun = 0.0
	guard.stun = 0.0
	m.try_bonk(thief, guard)
	check(guard.evict_hits == 0, "a defender bonked at home is not an intruder")
	end(m)
	# Scrap Race: unbanked scrap is dropped before the rat is thrown out
	var s := new_match({"seed": 4242, "mode": "scrap"})
	check(s.scrap_race, "a Scrap Race match")
	var g2 := s.spawn_rat(0, "scout", false)
	var t2 := s.spawn_rat(1, "scout", false)
	t2.evict_hits = Config.EVICT_BONKS - 1
	t2.scrap = 9
	t2.scrap_held = 9
	_evict_bonk(s, g2, t2)
	check(t2.evict_t > 0.0 and t2.scrap_held == 0, "Scrap Race: evicted with its unbanked scrap left behind (%d held)" % t2.scrap_held)
	end(s)
	# the pips over the intruder, and the count on the wire
	# the intruder's own HUD: the ID card's knock marks (the Menagerie's) count them
	var hm := new_match({"seed": 4242})
	var me := hm.spawn_rat(1, "scout", false)
	var hud := Hud.new()
	hud.m = hm
	hud.rat = me
	check(hud.knock_marks() == 0, "no count: no marks filled")
	me.evict_hits = 2
	check(hud.knock_marks() == 2, "two base-defense bonks: two of the card's knock marks (%d)" % hud.knock_marks())
	me.mm_hits = 3
	check(hud.knock_marks() == 2, "(machine hits are the Menagerie's own count)")
	hud.free()
	end(hm)
	var mm := new_match({"seed": 4242, "mode": "menagerie"})
	var colonist := mm.spawn_rat(0, "scout", false)
	var hud2 := Hud.new()
	hud2.m = mm
	hud2.rat = colonist
	colonist.mm_hits = 3
	check(mm.menagerie.on and hud2.knock_marks() == 3, "the Menagerie still shows its machine hits there")
	hud2.free()
	end(mm)
	check(RatSprite.pip_texture(2) != RatSprite.pip_texture(3) and RatSprite.pip_texture(1).get_width() == Config.EVICT_BONKS * 12 + 2, "a pip strip for each count")
	check(Net.PROTOCOL >= 38, "the protocol was bumped for the new snapshot field")


func test_starter_island_lines() -> void:
	## Starter Island's pre-built gizmo lines each carry a real loose cheese
	## home with nobody touching it, for both teams (the map is a half turn of
	## itself), and the springs in the crevice lift a rat out.
	var f := MapGenerator.GROUND
	var lines := {
		"Mine Launcher + Home Express": Vector3(63.5, f - 6.5, 57.5),
		"Bridge Hop": Vector3(56.5, f + 0.6, 63.5),
		"Fan Lift": Vector3(62.5, f - 5.5, 68.5),
	}
	for team in 2:
		for title: String in lines:
			var m := new_match({"arena": "starter_island", "seed": 4242})
			var from: Vector3 = lines[title]
			if team == 1:
				from = Vector3(128.0 - from.x, from.y, 128.0 - from.z)
			var p := m.spawn_pickup("cheese", from, Vector3.ZERO)
			var start := m.scores[team]
			var t := 0.0
			var trace := ""
			while t < 90.0 and m.scores[team] == start:
				m.step(DT)
				t += DT
				if int(roundf(t / DT)) % 180 == 0:
					trace += " %s" % str(p.pos.snapped(Vector3.ONE * 0.1))
			check(m.scores[team] > start, "team %d, %s: the cheese banks itself (%.0f s;%s)" % [team, title, t, trace])
			end(m)
	var m2 := new_match({"arena": "starter_island", "seed": 4242})
	var rat := m2.spawn_rat(0, "scout", false)
	rat.position = Vector3(63.0, f - 8.0, 54.5)
	rat.vel = Vector3.ZERO
	var top := 0.0
	for i in 600:               # (just holding "toward the wall": spring, step, spring, rim)
		rat.wish = Vector3(-1, 0, 0) if rat.position.x > 56.0 else Vector3.ZERO
		m2.step(DT)
		top = maxf(top, rat.position.y)
	check(rat.position.y >= f - 0.1 and rat.position.x < 58.0, "the two springs lift a rat from the crevice floor to the rim (at %s, top %.1f)" % [rat.position, top])
	end(m2)


func test_pack_props() -> void:
	## The map pack's carved props: ten for each pack arena, every one known
	## to the chisel-art library (so arenas, the Sandbox and the Pantograph
	## take them), small enough for the Pantograph whichever way it turns,
	## stamping real carved blocks; no id clashes with the hand-sculpted ones.
	var arenas := PackProps.arenas()
	check(not arenas.is_empty(), "the pack has arenas with props (%d)" % arenas.size())
	for a: String in arenas:
		var set := PackProps.set_of(a)
		check(set.size() == 10, "%s: ten props (%d)" % [a, set.size()])
		check(Arenas.has(a), "%s is in the arena list" % a)
	var sandbox := Sandbox.items().map(func(it: Dictionary) -> String: return String(it["id"]))
	for id: String in PackProps.ids():
		check(not MicroProps.LIST.has(id), "%s: its own id" % id)
		check(MicroProps.has(id) and MicroProps.title(id) == PackProps.title(id), "%s: the library knows it" % id)
		check(sandbox.has(Sandbox.PREFIX + "prop_" + id), "%s: Free Build's Sandbox can stamp it" % id)
		for rot in 4:
			var size := MicroProps.size_of(id, rot)
			check(size.x <= 9 and size.y <= 9 and size.z <= 9, "%s (turned %d) fits the Pantograph" % [id, rot])
		var cv := PackProps.sculpt(id)
		var filled := cv.v.size() - cv.v.count(0)
		check(filled * 20 >= cv.v.size(), "%s: a solid piece, not a wisp (%d of %d microvoxels)" % [id, filled, cv.v.size()])
		var w := VoxelWorld.new()
		w.visual = false
		var cells := MicroProps.stamp(w, id, Vector3i(20, 40, 20), 1)
		var carved := 0
		for c: Vector3i in cells:
			if w.micro.has(c):
				carved += 1
		check(not cells.is_empty() and carved >= 1, "%s: stamps %d blocks, %d carved" % [id, cells.size(), carved])
		w.free()


func test_pack_arenas() -> void:
	## Every map pack arena passes everything the handmade ones do (fair and
	## mirrored, carved props turning round exactly, caves, Moon Cheese pads,
	## secrets, riches, the Menagerie's nests, bots carrying cheese home),
	## dresses each half with its own props, and plays with its own rules.
	## (BW_PACK=id,id runs just those.)
	var only := OS.get_environment("BW_PACK")
	_arenas = Arenas.pack_ids()
	if only != "":
		_arenas.assign(Array(only.split(",")).filter(func(id: String) -> bool: return Arenas.is_pack(id)))
	check(not _arenas.is_empty(), "map pack arenas to check (%s)" % [_arenas])
	for id: String in _arenas:
		var made := _arena_world(id)
		var own := 0
		for pr: Array in made[1]["props"]:
			if PackProps.set_of(id).has(String(pr[0])):
				own += 1
		check(own >= PackArena.SET_STAMPED, "%s: %d of its own props in a half" % [id, own])
		# big objects are hollow: rooms with cheese or scrap, their doors reached on foot
		var w: VoxelWorld = made[0]
		var hs: Array = made[1]["hollows"]
		var both := Arenas.routes_home(w, Vector3i(MapGenerator.approach_point(0).floor()))
		var bad: Array = []
		for h: Array in hs:
			var a: Vector3i = h[0]
			var b: Vector3i = h[1]
			var loot := 0
			for y in range(a.y, b.y + 1):
				for z in range(a.z, b.z + 1):
					for x in range(a.x, b.x + 1):
						var c := w.get_block(x, y, z)
						loot += 1 if c == Blocks.CHEESE or c == Blocks.SCRAP else 0
			var home := Arenas._settle(w, h[3])
			if loot == 0 or home.y < 0 or both[Arenas._idx(home)] == 0:
				bad.append([h[3], loot])
		check(hs.size() >= 3 and bad.is_empty(), "%s: %d hollow objects with something inside, each door reachable (%s)" % [id, hs.size(), bad])
		w.free()
	test_arenas_fair_and_connected()
	test_arena_microvoxel_props()
	test_arena_cave_networks()
	test_arena_moon_pads()
	test_arenas_rat_secrets()
	test_arenas_riches_and_caves()
	test_arenas_menagerie_both_bases()
	test_arenas_carriers_get_home()
	_arenas.clear()
	var m := new_match({"arena": "inside_house_cat_attack", "seed": 4242})
	check(m.mutators.has("cat_attack"), "the Living Room always plays with Cat Attack (%s)" % [m.mutators])
	end(m)


func test_review_fixes_menagerie() -> void:
	## Fixes from the code review: one ending per match; recovered vault cheese
	## isn't lost; the population cap holds for groups and shaken-off mites; a
	## wrecked nest's raid is called off; nests pay exactly; tethers only ever
	## clear their own ends; the wrench can't reach through walls; a manual
	## respawn can't cut a knockout short; the machines go with the match.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	var wins: Array = []
	m.won.connect(func(t: int) -> void: wins.append(t))
	# the last sunrise and the last cheese reaching a nest in the same tick: the colony won
	mm.nights_done = 2
	mm.night = true
	mm.phase_t = 0.001
	m.scores[0] = 0
	var nest: Vector3i = mm.nests.keys()[0]
	var thief := mm.spawn("hound", nest)
	thief.position = Vector3(nest) + Vector3(0.5, 1, 0.5)
	thief.cheese = 1
	thief.vault_cheese = 1
	mm.step(DT)
	check(m.over and m.winner == 0 and wins == [0], "the last sunrise wins it, once, even with the last cheese at a nest that tick (%s)" % [wins])
	end(m)
	# the vault at 0 is game over at once, even with its last cheese still out on a machine
	m = mm_match()
	mm = m.menagerie
	flat_arena(m, ARENA, 8)
	r = arena_rat(m, 0, "digger")
	mm.nights_done = Config.MM_GRACE_DAYS
	m.scores[0] = 1
	mm.step(DT)
	check(not m.over, "one cheese left: still going")
	m.scores[0] = 0
	var h := mm.spawn("hound", ARENA)
	h.position = r.position + Vector3(4, 0, 0)
	h.cheese = 1
	h.vault_cheese = 1
	mm.step(DT)
	check(m.over and m.winner == 1, "the vault at 0: the colony falls, even with the cheese still on a machine")
	end(m)
	# but not on the first night: the protected last cheese can't be taken
	m = mm_match()
	mm = m.menagerie
	flat_arena(m, ARENA, 8)
	r = arena_rat(m, 0, "digger")
	mm.nights_done = 0
	m.scores[0] = 0
	mm.step(DT)
	check(not m.over, "before the first night is over the colony can't fall")
	end(m)
	# the population cap
	m = mm_match()
	mm = m.menagerie
	flat_arena(m, ARENA, 8)
	r = arena_rat(m, 0, "digger")
	while mm.autos.size() < Config.MM_MAX_ALIVE - 1:
		mm.spawn("hound", ARENA)
	mm.night = true
	mm.night_len_now = 100.0
	mm.phase_t = 1.0
	var c0: Vector3i = mm.nests.keys()[0]
	mm.queue = {c0: [0.0]}
	mm.wave_left = 1
	mm._step_nests(DT)
	check(mm.autos.size() <= Config.MM_MAX_ALIVE, "a group spawning with one slot free stops at the cap (%d)" % mm.autos.size())
	r.mites = 3
	mm.shake_mites(r)
	check(r.mites == 0 and mm.autos.size() <= Config.MM_MAX_ALIVE, "shaking off mites at the cap frees the rat without passing it (%d)" % mm.autos.size())
	end(m)
	# a wrecked nest's share of the raid is called off; the payout is exact
	m = mm_match()
	mm = m.menagerie
	var n0: Vector3i = mm.nests.keys()[0]
	mm.queue = {n0: [1.0, 2.0, 3.0]}
	mm.wave_left = 3
	var before := m.pickups.size()
	m.world.set_block(n0, Blocks.AIR)
	check(not mm.queue.has(n0) and mm.wave_left == 0, "a wrecked nest's raid is called off at once")
	var paid := 0
	var fresh := true
	for i in range(before, m.pickups.size()):
		paid += int(m.pickups[i].mats.get("scrap", 0))
		fresh = fresh and m.pickups[i].earned
	check(paid == Config.MM_SPAWNER_SCRAP, "a wrecked nest pays exactly %d scrap (%d)" % [Config.MM_SPAWNER_SCRAP, paid])
	check(fresh, "nest scrap is fresh loot (it counts as scrap earned)")
	end(m)
	# tethers, the wrench and walls, knockouts
	m = mm_match()
	mm = m.menagerie
	flat_arena(m, ARENA, 8)
	r = arena_rat(m, 0, "digger")
	var a1 := mm.spawn("pouncer", ARENA)
	a1.position = r.position + Vector3(0, 0, -4)
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, (a1.center() - r.eye()).normalized(), true)
	check(mm.tethers.get(r.id) == a1.uid and mm.holder(a1) == r.id, "hooked onto the first machine")
	mm._send_home(r, r.position)
	check(not mm.tethers.has(r.id) and mm.holder(a1) < 0, "knocked out: both ends of the tether let go")
	mm.downed.erase(r.id)
	r.stun = 0.0
	r.mm_grace = 0.0
	var a2 := mm.spawn("pouncer", ARENA)
	a2.position = r.position + Vector3(3, 0, -3)
	mm.tool_cd[r.id] = 0.0
	mm.use_pump(r, (a2.center() - r.eye()).normalized(), true)
	mm._remove(a1, true)
	mm._bury()
	check(mm.tethers.get(r.id) == a2.uid and mm.holder(a2) == r.id, "scrapping the first machine leaves the tether on the second alone")
	mm._remove(a2, false)
	mm._bury()
	var walled := mm.spawn("hound", ARENA)
	walled.position = r.position + Vector3(0, 0, -2.4)
	for dx in range(-2, 3):
		for dy in range(0, 3):
			m.world.set_block(Vector3i(floori(r.position.x) + dx, ARENA.y + dy, floori(r.position.z) - 1), Blocks.STONE)
	var hp0 := walled.hp
	mm.tool_cd[r.id] = 0.0
	mm.use_wrench(r, Vector3(0, 0, -1))
	check(walled.hp == hp0, "the wrench can't hit a machine through a stone wall")
	mm._send_home(r, r.position)
	var downed_t := float(mm.downed[r.id])
	m.respawn(r)
	check(mm.downed.has(r.id) and r.stun > 0.0, "a manual respawn while knocked out does nothing (the return comes when due)")
	check(is_equal_approx(float(mm.downed[r.id]), downed_t), "and the countdown carries on as it was")
	var snap: Dictionary = mm.snapshot()
	check(float((snap["rm"] as Dictionary)[r.id][1]) > 1.0, "the snapshot carries the seconds left knocked out, not just a flag")
	# the machines go with the match
	var ids: Array = []
	for a in mm.autos:
		ids.append(a.get_instance_id())
	check(ids.size() > 0, "there are machines about (%d)" % ids.size())
	end(m)
	var alive := 0
	for id: int in ids:
		if is_instance_id_valid(id):
			alive += 1
	check(alive == 0, "freeing the match frees every machine body (%d left)" % alive)



func test_review_fixes_world() -> void:
	## Fixes from the code review: a whole block sent over a carving clears
	## it; painted microvoxels are solid; a one-microvoxel sheet blocks sight
	## at any depth; an imported map's nests and sentries count; a quick-load
	## brings back pads, charges, bubbles and a machine's highway; a base stamp
	## leaves no stale carving; a built map with no ground still gets cheese;
	## a late joiner learns what dug cells first held.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var w := m.world
	var c := ARENA + Vector3i(2, 1, 0)
	w.set_mask(c, Blocks.STONE, mask_layers(2))
	w.set_shape(c, Blocks.STONE, null)
	check(w.get_cell(c) == Blocks.STONE and not w.has_micro(c), "a whole block sent over a carving of the same stone fills it back in")
	w.set_mask(c, Blocks.STONE, mask_layers(2))
	var full := PackedByteArray()
	full.resize(Blocks.MICRO_COUNT)
	full.fill(1)
	w.set_mask(c, Blocks.STONE, full)
	check(not w.has_micro(c), "and so does a full mask")
	# painted microvoxels (values 2+) are solid to points and rays
	var painted := mask_layers(1)
	for i in painted.size():
		if painted[i] != 0:
			painted[i] = 2
	w.set_mask(c, Blocks.STONE, painted)
	check(w.solid_point(Vector3(c) + Vector3(0.5, 0.07, 0.5)) and not w.solid_point(Vector3(c) + Vector3(0.5, 0.5, 0.5)),
		"a painted microvoxel is solid; the carved-out space above it isn't")
	var hit := w.raycast_micro(Vector3(c) + Vector3(0.5, 2.5, 0.5), Vector3.DOWN, 6.0)
	check(not hit.is_empty() and hit["cell"] == c and (hit["micro"] as Vector3i).y == 0, "a ray down stops on the painted layer (%s)" % [hit])
	w.set_block(c, Blocks.AIR)
	# a one-microvoxel-thick stone sheet, at each of the seven depths
	var wall := ARENA + Vector3i(0, 1, 3)
	var blocked := 0
	for k in 7:
		var sheet := PackedByteArray()
		sheet.resize(Blocks.MICRO_COUNT)
		for y in 7:
			for x in 7:
				sheet[x + 7 * (k + 7 * y)] = 1
		w.set_mask(wall, Blocks.STONE, sheet)
		if not w.line_of_sight(Vector3(wall) + Vector3(0.5, 0.5, -2.5), Vector3(wall) + Vector3(0.53, 0.47, 3.5)):
			blocked += 1
	check(blocked == 7, "a thin carved sheet blocks sight wherever it sits in the block (%d of 7)" % blocked)
	w.set_mask(wall, Blocks.STONE, mask_layers(1))
	check(w.line_of_sight(Vector3(wall) + Vector3(0.5, 0.8, -2.5), Vector3(wall) + Vector3(0.5, 0.8, 3.5)), "but a block carved down to a floor doesn't")
	# a late joiner learns what each changed cell held when the match began
	var dug := ARENA + Vector3i(0, -1, -2)
	var di := dug.x + VoxelWorld.SX * (dug.z + VoxelWorld.SZ * dug.y)
	var fresh := Vector3i(100, 20, 100)   # (a cell the test arena never touched)
	var was := w.get_cell(fresh)
	w.set_block(dug, Blocks.AIR)
	w.set_block(fresh, Blocks.GLOW if was != Blocks.GLOW else Blocks.AIR)
	var fi := fresh.x + VoxelWorld.SX * (fresh.z + VoxelWorld.SZ * fresh.y)
	var w2 := VoxelWorld.new()
	check(w2.apply_snapshot(w.snapshot()) and w2.edited == w.edited and w2.edited.has(di) and int(w2.edited.get(fi, -1)) == was,
		"the world snapshot carries what dug cells first held")
	w2.free()
	end(m)
	# a Free Build save: nests, a sentry, pads, a charge, a bubble, a machine on a highway, a carving in a base
	var fb := new_match({"mode": "free", "seed": 5})
	var r := fb.spawn_rat(0, "maestro", false)
	var g := MapGenerator.GROUND
	var nest := Vector3i(60, g + 4, 50)
	var sentry := Vector3i(66, g + 4, 50)
	var tin := Vector3i(54, g + 4, 56)
	var tout := Vector3i(58, g + 4, 56)
	var charge := Vector3i(62, g + 4, 56)
	var bubble := Vector3i(64, g + 6, 56)
	var gun := Vector3i(70, g + 5, 56)
	var based := Vector3i(MapGenerator.BASE_MIN + 1, g - 1, MapGenerator.BASE_MIN + 1)
	for cell: Vector3i in [nest, sentry, tin, tout, charge, gun]:
		fb.world.set_block(cell + Vector3i.DOWN, Blocks.STONE)
	fb.world.set_block(nest, Blocks.SPAWNER)
	fb.world.set_block(sentry, Blocks.SENTRY_SCRAP)
	fb.world.set_block(tin, Blocks.TELE_IN_BLUE)
	fb.world.set_block(tout, Blocks.TELE_OUT_BLUE)
	fb.tele_in[r.id] = tin
	fb.tele_out[r.id] = tout
	fb.tele_owner[tin] = r.id
	fb.tele_owner[tout] = r.id
	fb.world.set_block(charge, Blocks.TNT)
	fb.world.set_block(bubble, Blocks.BUBBLE)
	fb.world.set_block(gun, Blocks.CANNON)
	fb.siege.add_fixed(gun, Blocks.CANNON, 0.0).under = Blocks.HIGHWAY
	fb.world.set_mask(based, fb.world.get_cell(based), mask_layers(2))
	var path := VoxelWorld.MAPS_DIR + "/test_review.bwmap"
	check(fb.world.save_to(path, fb.save_extra()), "saved with its pads and machines")
	# wreck the live state, then quick-load
	fb.world.set_block(tin, Blocks.AIR)
	fb.world.set_block(charge, Blocks.AIR)
	fb.world.set_block(gun, Blocks.AIR)
	fb.bubbles.clear()
	check(not fb.load_saved("user://test_maps/nope.bwmap") and not fb.tnt.has(charge) and fb.world.get_cell(tin) == Blocks.AIR,
		"a missing save changes nothing")
	check(fb.load_saved(path), "quick-load")
	check(fb.tele_in.get(r.id) == tin and fb.tele_out.get(r.id) == tout and fb.tele_owner.get(tin) == r.id and fb.tele_owner.get(tout) == r.id,
		"the teleporter pair comes back, still paired and still its owner's")
	check(fb.tnt.has(charge) and float(fb.tnt[charge]["fuse"]) < 0.0, "the charge is known again, unlit")
	check(fb.bubbles.has(bubble) and float(fb.bubbles[bubble]) > 0.0, "the bubble will still pop")
	check(fb.siege.machines.has(gun) and (fb.siege.machines[gun] as SiegeSystem.Machine).under == Blocks.HIGHWAY, "the cannon still remembers the highway it is parked on")
	end(fb)
	# imported into the Menagerie: its nest and sentry are the colony's problem; starting nests top up
	var mmm := mm_match({"map_file": path, "seed": 6})
	var mm := mmm.menagerie
	check(mm.nests.has(nest), "an imported map's nest is a live nest")
	check(mm.sentries.has(sentry) and (mm.sentries[sentry] as MenagerieSystem.Sentry).kind == "scrap", "and its sentry a working sentry")
	check(mm.nests.size() >= Config.MM_SPAWNERS, "the starting nests are topped up to %d (%d)" % [Config.MM_SPAWNERS, mm.nests.size()])
	end(mmm)
	# imported as a race: the base stamp leaves no stale carving, and the world still goes out whole
	var race := new_match({"goal": 10, "map_file": path, "seed": 6})
	check(not race.world.has_micro(based) and not race.world.has_micro(MapGenerator.rot_cell(based)), "a carving inside a base goes when the base is stamped back")
	var w3 := VoxelWorld.new()
	check(w3.apply_snapshot(race.world.snapshot()), "and the world snapshot a joiner gets is valid")
	w3.free()
	end(race)
	# a built map with no natural ground at all: one timber floor
	var bare := new_match({"mode": "free", "seed": 5})
	bare.world.data.fill(Blocks.AIR)
	bare.world.micro.clear()
	bare.world.gates.clear()
	for x in VoxelWorld.SX:
		for z in VoxelWorld.SZ:
			bare.world.set_raw(x, 20, z, Blocks.WOOD)
	bare.world.reindex()
	check(bare.world.save_to(path, {}), "a timber-floor map saves")
	end(bare)
	var wood := new_match({"goal": 10, "map_file": path, "seed": 6})
	check(wood.world.cheese_cells.size() >= MapGenerator.min_cheese(10), "it still gets its cheese, set on the floor (%d)" % wood.world.cheese_cells.size())
	var halves := [0, 0]
	for cc: Vector3i in wood.world.cheese_cells:
		halves[0 if cc.x < VoxelWorld.SX / 2 else 1] += 1
	check(halves[0] == halves[1], "in matching pairs (%d / %d)" % halves)
	end(wood)
	DirAccess.remove_absolute(path)



func test_review_fixes_workshop() -> void:
	## Fixes from the code review: a ground stash gives only what fits and
	## leaves the rest for the next rat; the workshop sells only what fits, at
	## the price it shows; teleporter pads are paid from the colony pool like
	## anything else; a dialog cancels a held toolbelt key; merged machine
	## bodies keep their face normals.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout")
	var q := arena_rat(m, 0, "digger", Vector3(0, 0, 2))
	var stashes: Array = []   # (an Array: a lambda gets its own copy of a plain int)
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "pickup_stash":
			stashes.append(1))
	run(m, 0.3)
	r.mats["dirt"] = 99
	r.mats["stone"] = 0
	r.gadgets["ladder"] = Config.STACK_MAX
	q.mats["dirt"] = 90
	q.gadgets.erase("ladder")
	var bag := m.spawn_pickup("stash", r.center(), Vector3.ZERO)
	bag.mats = {"dirt": 5, "stone": 3, "g:ladder": 2}
	q.position = r.position + Vector3(0, 0, 0.3)   # both within reach of it, in the same tick
	m.step(DT)
	check(int(r.mats["stone"]) == 3 and int(r.mats["dirt"]) == 99 and int(r.gadgets["ladder"]) == Config.STACK_MAX,
		"a full pack takes only what fits (the stone)")
	check(int(q.mats["dirt"]) == 95 and int(q.gadgets.get("ladder", 0)) == 2 and not m.pickups.has(bag),
		"the rest goes to the next rat that same tick, then the bag is gone")
	check(stashes.size() == 2, "each rat that got something gets the pickup effect (%d)" % stashes.size())
	q.position = r.position + Vector3(4, 0, 0)
	var full := m.spawn_pickup("stash", r.center(), Vector3.ZERO)
	full.mats = {"dirt": 4}
	stashes.clear()
	run(m, 0.2)
	check(m.pickups.has(full) and int(full.mats["dirt"]) == 4 and stashes.is_empty(), "a bag nothing fits into stays where it is, untouched, with no effect")
	m.pickups.erase(full)
	# the workshop: only what fits, at its share of the price
	r.position = MapGenerator.spawn_point(0)
	run(m, 0.2)
	check(m.can_shop(r), "at the workshop")
	r.scrap = 100
	r.gadgets["ladder"] = Config.STACK_MAX - 1
	var quote := m.buy_quote(r, "ladder")
	var share := ceili(m.price(r, "ladder") / 3.0)
	check(quote.qty == 1 and quote.cost == share, "one ladder of room: the quote is 1 ladder for %d scrap (%s)" % [share, quote])
	check(m.try_buy(r, "ladder") == "" and int(r.gadgets["ladder"]) == Config.STACK_MAX and r.scrap == 100 - share, "and that is what's charged (%d)" % r.scrap)
	var s0 := r.scrap
	check(m.try_buy(r, "ladder") != "" and r.scrap == s0, "no room at all: refused, nothing charged")
	r.mats["ice"] = 95
	check(m.try_buy(r, "ice") == "" and int(r.mats["ice"]) == 99 and r.scrap == s0 - m.price(r, "ice"), "exactly room for the bundle: the full bundle at the full price")
	r.mats["ice"] = 98
	s0 = r.scrap
	var ice := m.buy_quote(r, "ice")
	check(m.try_buy(r, "ice") == "" and int(r.mats["ice"]) == 99 and r.scrap == s0 - ice.cost and ice.cost < m.price(r, "ice") + 1,
		"one ice of room: one ice, charged as quoted (%d)" % ice.cost)
	s0 = r.scrap
	check(m.try_buy(r, "ice") != "" and r.scrap == s0, "a full stack of ice: refused, nothing charged")
	# held gear doesn't survive a dialog
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	r.gear = "gloves"
	ctl.default_layout()
	ctl.use_gear()
	ctl._secondary()
	check(PlayerController.pocket_of("gloves") == -1 and ctl.hand == "gloves" and ctl._gear_key == "place", "(the gloves in no pocket, in hand, held on the right mouse)")
	ctl.cancel_holds()
	check(ctl._gear_key == "", "a dialog opening over held gear lets go of it")
	remove_child(ctl)
	ctl.free()
	end(m)
	# the Menagerie: teleporter pads paid from the colony pool, priced as quoted
	var mm := mm_match()
	var b := mm.spawn_rat(0, "builder", false)
	b.position = MapGenerator.spawn_point(0)
	run(mm, 0.3)
	b.scrap = 0
	mm.team_bank[0]["scrap"] = 1000
	var set_price := mm.price(b, "teleporter")
	check(mm.try_buy(b, "teleporter") == "" and int(b.gadgets.get("teleporter", 0)) == 2 and int(mm.team_bank[0]["scrap"]) == 1000 - set_price,
		"no pocket scrap, a full colony pool: the set is paid from the pool")
	b.gadgets["teleporter"] = 1
	var pad := mm.buy_quote(b, "teleporter")
	check(pad.qty == 1 and pad.cost == set_price / 2, "one pad missing: quoted at half the set (%s)" % [pad])
	var bank0 := int(mm.team_bank[0]["scrap"])
	check(mm.try_buy(b, "teleporter") == "" and int(b.gadgets["teleporter"]) == 2 and int(mm.team_bank[0]["scrap"]) == bank0 - pad.cost,
		"and charged exactly that")
	b.gadgets["teleporter"] = 0
	mm.team_bank[0]["scrap"] = set_price - 1
	check(mm.try_buy(b, "teleporter").begins_with("Need") and int(b.gadgets.get("teleporter", 0)) == 0 and int(mm.team_bank[0]["scrap"]) == set_price - 1,
		"not enough even with the pool: refused, nothing charged")
	b.scrap = 3
	check(mm.menagerie.available(b) == set_price + 2, "spendable is your pocket plus the colony pool")
	end(mm)
	# merged machine bodies keep their normals, turned with each part
	var view := MenagerieView.new()
	var body := Node3D.new()
	for k in 3:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.4, 0.2 + 0.1 * k, 0.3)
		part.mesh = box
		part.material_override = PaperKit.mat(Color(0.7, 0.4, 0.2), PaperKit.AUTO, true, 2.5)
		part.position = Vector3(0.5 * k, 0, 0)
		if k == 2:
			part.rotation = Vector3(0, PI / 4.0, 0)
		body.add_child(part)
	view._merge_boxes(body)
	var merged := body.get_node_or_null("Merged") as MeshInstance3D
	check(merged != null, "the boxes are merged into one mesh")
	if merged != null:
		var arrays := merged.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
		check(normals is PackedVector3Array and (normals as PackedVector3Array).size() == verts.size(), "with a normal for every vertex")
		var turned := false
		var unit := true
		if normals is PackedVector3Array:
			for n: Vector3 in normals:
				unit = unit and absf(n.length() - 1.0) < 0.01
				turned = turned or (absf(n.y) < 0.01 and absf(absf(n.x) - absf(n.z)) < 0.01 and absf(n.x) > 0.5)
		check(unit and turned, "unit length, and the turned part's sides face 45 degrees round")
	body.free()
	view.free()


func test_menagerie_night_budget() -> void:
	## A big night stays cheap: the machines think in thirds (20 Hz) while
	## their bodies still move every tick, Hound packs are counted together,
	## glue pools only look in nearby grid cells, sentries and machine parts
	## merge into a few meshes, and every eye halo and contact blob is drawn
	## by one shared MultiMesh.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var hounds: Array[Automaton] = []
	for i in Config.MM_THINK_STAGGER_MIN + 2:
		var a := mm.spawn("hound", ARENA)
		a.position = Vector3(ARENA) + Vector3(-6.5 + (i % 6) * 2.0, 0.0, -6.5 + (i / 6) * 4.0)
		a.attack_cd = 5.0
		hounds.append(a)
	mm.step(DT)
	var thought := 0
	for a in hounds:
		if a.attack_cd < 5.0:
			thought += 1
			check(is_equal_approx(a.attack_cd, 5.0 - DT * Config.MM_THINK_EVERY), "a machine that thinks catches up the ticks it skipped")
	check(thought > 0 and thought <= ceili(hounds.size() / float(Config.MM_THINK_EVERY)) + 1,
		"a big night: only about a third of the machines think each tick (%d of %d)" % [thought, hounds.size()])
	for k in Config.MM_THINK_EVERY - 1:
		mm.step(DT)
	var all_did := true
	for a in hounds:
		all_did = all_did and is_equal_approx(a.attack_cd, 5.0 - DT * Config.MM_THINK_EVERY)
	check(all_did, "and every machine has thought once every %d ticks" % Config.MM_THINK_EVERY)
	# Hound packs: counted for every Hound together
	for a in hounds:
		a.position = Vector3(ARENA) + Vector3(40, 0, 40)   # (far away)
	hounds[0].position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	hounds[1].position = Vector3(ARENA) + Vector3(2.5, 0, 0.5)
	hounds[2].position = Vector3(ARENA) + Vector3(0.5, 0, 3.5)
	mm._count_packs()
	check(hounds[0].pack == 2 and hounds[1].pack == 2 and hounds[2].pack == 2, "three Hounds close together each count two pack-mates")
	check(hounds[5].pack == hounds.size() - 4, "the far-off pack counts its own (%d)" % hounds[5].pack)
	# glue pools: the bucket grid still finds every machine in the circle, and only those
	for a in hounds:
		a.glued = 0.0
	mm.glue_pools = [[Vector3(ARENA) + Vector3(0.5, 0, 0.5), 2.4, 5.0]]
	mm._step_autos(DT)
	check(hounds[0].glued > 0.0 and hounds[1].glued > 0.0, "a glue pool sticks the machines inside it, across grid cells")
	check(hounds[2].glued == 0.0 and hounds[5].glued == 0.0, "and not the ones outside it")
	mm.glue_pools = []
	# merged parts: boxes and cylinders, each in their own surface
	var view := MenagerieView.new()
	view.m = m
	var body := Node3D.new()
	view._box(body, Vector3(0.4, 0.2, 0.3), Vector3.ZERO, Color(0.7, 0.4, 0.2))
	view._box(body, Vector3(0.2, 0.2, 0.2), Vector3(0.4, 0, 0), Color(0.5, 0.5, 0.5))
	view._cyl(body, 0.1, 0.4, Vector3(0, 0.3, 0), Color(0.6, 0.6, 0.66))
	view._cyl(body, 0.1, 0.4, Vector3(0, -0.3, 0), Color(0.6, 0.6, 0.66), Vector3(PI / 2, 0, 0))
	view._merge_boxes(body)
	var merged := body.get_node_or_null("Merged") as MeshInstance3D
	check(body.get_child_count() == 1 and merged != null and merged.mesh.get_surface_count() == 2,
		"two boxes and two cylinders become one mesh with two surfaces")
	if merged != null and merged.mesh.get_surface_count() == 2:
		var rim0: Variant = (merged.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("rim")
		var rim1: Variant = (merged.mesh.surface_get_material(1) as ShaderMaterial).get_shader_parameter("rim")
		check(float(rim0) == 1.0 and float(rim1) == 0.0, "the boxes keep their cut card edges, the cylinders don't (%s, %s)" % [rim0, rim1])
	body.free()
	# sentries: a handful of meshes, only the crate base casts a shadow
	for kind in ["scrap", "glue", "stapler"]:
		for tier in [1, 3]:
			var s := MenagerieSystem.Sentry.new()
			s.kind = kind
			s.tier = tier
			var root := view._sentry_model(s)
			var geo := root.find_children("*", "GeometryInstance3D", true, false)
			var shadows := 0
			for g in geo:
				if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadows += 1
			check(geo.size() <= 5 and shadows == 1, "a tier %d %s sentry: %d meshes, %d casting a shadow" % [tier, kind, geo.size(), shadows])
			root.free()
	view.free()
	# halos and blobs: one MultiMesh each, filled from the models
	var v2 := MenagerieView.new()
	v2.m = m
	add_child(v2)
	var model := Node3D.new()
	v2.add_child(model)
	var cam3 := get_viewport().get_camera_3d()
	if cam3 != null:   # (an earlier test's camera may still be current: stand in front of it)
		model.global_position = cam3.global_position + Vector3(0, 0, -3)
	model.set_meta("blob_r", 0.5)
	var eyes: Array = []
	for sx in [-1.0, 1.0]:
		var e := v2._box(model, Vector3(0.05, 0.05, 0.02), Vector3(sx * 0.07, 0.5, -0.1), MenagerieView.EYE)
		check(e.get_child_count() == 0 and e.has_meta("halo_r"), "an eye has no halo of its own")
		eyes.append(e)
	model.set_meta("eyes", eyes)
	v2._models[999] = model
	v2._batch_glows()
	var want_blobs := not bool(Graphics.profile().get("blobs", false))
	check(v2.glows_drawn.x == 2 and v2.glows_drawn.y == (1 if want_blobs else 0),
		"two eye halos and %d blob drawn by the shared MultiMeshes (%s)" % [1 if want_blobs else 0, v2.glows_drawn])
	eyes[0].visible = false
	v2._batch_glows()
	check(v2.glows_drawn.x == 1, "an eye that has gone out loses its halo")
	v2._models.clear()
	remove_child(v2)
	v2.free()
	end(m)


func test_menagerie_traps_hit_machines() -> void:
	## Every trap that catches a rat of the other team catches a machine too:
	## mouse traps snap, sticky traps slow, pitfalls drop, Squeaker Pads
	## squeak, wall springs bat back and Impulse Grenades shove.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "saboteur", Vector3(-6, 0, -6))
	var at := func(dx: int, dz: int) -> Automaton:
		var a := mm.spawn("hound", ARENA)
		a.position = Vector3(ARENA) + Vector3(dx + 0.5, 0.0, dz + 0.5)
		a.vel = Vector3.ZERO
		return a
	# mouse trap
	var a1: Automaton = at.call(2, 0)
	var t1 := ARENA + Vector3i(2, 0, 0)
	m.world.set_block(t1, Blocks.TRAP_BLUE)
	m.trap_placer[t1] = r.id
	var hp1 := a1.hp
	m.step(DT)
	check(a1.stun > 0.0 and a1.hp < hp1 and m.world.get_cell(t1) == Blocks.AIR, "a mouse trap snaps shut on a machine (hp %.0f -> %.0f)" % [hp1, a1.hp])
	mm._remove(a1, false)
	# sticky trap
	var a2: Automaton = at.call(-2, 0)
	var t2 := ARENA + Vector3i(-2, 0, 0)
	m.world.set_block(t2, Blocks.STICKY_BLUE)
	var free_speed := a2.move_speed()
	m.step(DT)
	check(a2.slow > 0.0 and a2.move_speed() < free_speed * 0.75, "a sticky trap slows a machine (%.2f -> %.2f)" % [free_speed, a2.move_speed()])
	mm._remove(a2, false)
	m.world.set_block(t2, Blocks.AIR)
	# pitfall
	var a3: Automaton = at.call(0, 3)
	var hole := ARENA + Vector3i(0, -1, 3)
	m.world.set_block(hole + Vector3i.DOWN, Blocks.AIR)
	m.world.set_block(hole + Vector3i(0, -2, 0), Blocks.AIR)
	m.world.set_block(hole + Vector3i(0, -3, 0), Blocks.STONE)
	m.world.set_block(hole, Blocks.PIT_BLUE)
	check(mm.nav.standable(hole.x, hole.y + 1, hole.z) and not mm.nav.standable(hole.x, hole.y, hole.z),
		"to a machine's route a pitfall looks like floor (so it walks straight onto it)")
	a3.stun = 1.0   # (held still over it)
	run(m, 0.6)
	check(a3.position.y < float(ARENA.y) - 1.5, "a pitfall drops a machine through (y %.1f)" % (a3.position.y - ARENA.y))
	mm._remove(a3, false)
	# squeaker pad
	var a4: Automaton = at.call(0, -3)
	var t4 := ARENA + Vector3i(0, 0, -3)
	m.world.set_block(t4, Blocks.SQUEAK_BLUE)
	var squeaked := [0]
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		if kind == "squeak":
			squeaked[0] += 1)
	a4.stun = 1.0
	m.step(DT)
	check(squeaked[0] == 1 and int(m.squeaks.get(t4, 0)) == Config.SQUEAKER_USES - 1, "a Squeaker Pad squeaks when a machine steps on it")
	mm._remove(a4, false)
	m.world.set_block(t4, Blocks.AIR)
	# wall spring
	var a5: Automaton = at.call(5, 5)
	m.world.set_block(ARENA + Vector3i(6, 0, 5), Blocks.WALL_SPRING)
	m.world.set_block(ARENA + Vector3i(6, 1, 5), Blocks.WALL_SPRING)
	a5.position = Vector3(ARENA) + Vector3(5.6, 0, 5.5)
	a5.vel = Vector3(6, 0, 0)
	a5.stun = 1.0
	m.step(DT)
	m.step(DT)
	check(a5.vel.x < 0.0, "a wall spring bats a machine back (vx %.1f)" % a5.vel.x)
	mm._remove(a5, false)
	# impulse grenade
	var a6: Automaton = at.call(-5, 5)
	var p0 := a6.position
	m.impulse_blast(a6.center() + Vector3(1.0, 0, 0))
	check(a6.vel.x < -2.0 and a6.vel.y > 0.0, "an Impulse Grenade shoves a machine away (vel %s)" % [a6.vel])
	run(m, 0.3)
	check(a6.position.x < p0.x - 0.5, "and it goes")
	end(m)


func test_menagerie_raid_curve() -> void:
	## The raid grows night by night, but the nest that turns up every dawn
	## adds a little to it rather than a whole share of its own: night 4
	## (seven nests, one rat) is about 36 machines, not about 140.
	var m := mm_match()
	var mm := m.menagerie
	m.spawn_rat(0, "digger", false)
	var totals: Array[int] = []
	for night in range(1, 6):
		mm.day = night
		var nests := Config.MM_SPAWNERS + night - 1
		var sum := 0
		for i in nests:
			sum += mm.nest_share(nests, i)
		check(sum == mm.raid_total(nests), "night %d: the nests' shares add up to the raid" % night)
		totals.append(sum)
	check(totals[0] >= 24 and totals[0] <= 28, "night 1, %d nests: about 26 machines (%d)" % [Config.MM_SPAWNERS, totals[0]])
	check(totals[3] >= 32 and totals[3] <= 40, "night 4, %d nests: about 36, not 144 (%d)" % [Config.MM_SPAWNERS + 3, totals[3]])
	var rising := true
	for i in range(1, totals.size()):
		rising = rising and totals[i] > totals[i - 1]
	check(rising, "still more every night %s" % [totals])
	mm.day = 2
	check(mm.raid_total(2) < mm.raid_total(3), "wrecking a nest still shrinks the raid (%d vs %d)" % [mm.raid_total(2), mm.raid_total(3)])
	end(m)


func test_menagerie_new_roster() -> void:
	## The Mechanical Menagerie roster: Followers most, Specialists next, a few
	## Breachers (more each night); the Staplejaw bites chunks out of walls
	## after a wind-up a hit can stop, the Stampede Rhino smashes weak builds,
	## the Shredder chews what the colony built and spits debris, Clampers come
	## off with a double jump, Iron Tom calls up Hounds, and the two
	## bosses take turns.
	var m := mm_match()
	var mm := m.menagerie
	mm.theme = ""
	for k: String in MenagerieSystem.ROSTER:
		check(MenagerieSystem.CATEGORY.has(k) and MenagerieView.LOOK.has(k), "%s has a category and a look" % k)
	var count := func(day: int) -> Dictionary:
		mm.day = day
		var n := {"follower": 0, "specialist": 0, "breacher": 0}
		for i in 2000:
			n[MenagerieSystem.CATEGORY[mm.pick_kind()]] += 1
		return n
	var n1: Dictionary = count.call(1)
	check(n1["follower"] > n1["specialist"] * 2 and n1["specialist"] > n1["breacher"] * 2,
		"night 1: mostly Followers, then Specialists, then Breachers (%s)" % n1)
	check(n1["breacher"] > 40 and n1["breacher"] < 180, "about 5%% Breachers on night 1 (%d of 2000)" % n1["breacher"])
	var n10: Dictionary = count.call(10)
	check(n10["breacher"] > n1["breacher"] * 2.5, "and a good many more by night 10 (%d of 2000)" % n10["breacher"])
	var bosses := []
	for d in [3, 6, 9, 12]:
		mm.day = d
		bosses.append(mm.boss_kind())
	check(bosses == ["iron_tom", "shredder", "iron_tom", "shredder"], "Iron Tom and The Shredder take turns (%s)" % [bosses])
	mm.day = 1
	flat_arena(m, ARENA, 6)
	# the Staplejaw Tiger: wind-up, then a bite out of the wall
	var wall := ARENA + Vector3i(0, 0, -1)
	for dx in [-2, -1, 0, 1, 2]:
		for dy in [0, 1, 2]:
			m.world.set_block(wall + Vector3i(dx, dy, 0), Blocks.STONE)
	var t := mm.spawn("staplejaw", ARENA)
	t.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	t.stuck_t = 0.5
	t.skill_cd = 0.0
	var fwd := Vector3(0, 0, -1)
	check(mm._staple(t, fwd, DT) and t.state == "windup", "a Staplejaw up against a wall winds up first")
	check(m.world.get_cell(wall) == Blocks.STONE, "(nothing bitten yet)")
	mm.damage_auto(t, 1.0, null)
	check(t.bite_t <= 0.0 and t.skill_cd > 0.0 and not mm._staple(t, fwd, DT), "a hit in the wind-up stops the bite")
	t.skill_cd = 0.0
	mm._staple(t, fwd, DT)
	for i in int((Config.MM_BITE_WINDUP + 0.2) / DT):
		if not mm._staple(t, fwd, DT):
			break
	var gone := 0
	for dx in [-1, 0, 1]:
		for dy in [0, 1]:
			if m.world.get_cell(wall + Vector3i(dx, dy, 0)) == Blocks.AIR:
				gone += 1
	check(gone == 4 and t.state == "bite", "then it tears a chunk two wide, two high out of stone (%d cells)" % gone)
	mm._remove(t, false)
	# the Stampede Rhino: a charge smashes weak builds
	var dirt := ARENA + Vector3i(3, 0, 2)
	m.world.set_block(dirt, Blocks.DIRT)
	var rh := mm.spawn("rhino", ARENA)
	rh.position = Vector3(dirt) + Vector3(0.5, 0, 1.6)
	rh.state = "charge"
	rh.state_t = 1.0
	rh.wish = Vector3(0, 0, -1)
	for i in 20:
		mm._abilities(rh, null, DT)
	check(m.world.get_cell(dirt) == Blocks.AIR, "a charging Rhino smashes through dirt")
	mm._remove(rh, false)
	# The Shredder: chews what the colony built (not the map) and spits debris
	var sh := mm.spawn("shredder", ARENA, true)
	sh.position = Vector3(ARENA) + Vector3(-3.5, 0, 3.5)
	sh.yaw = 0.0   # (facing -z)
	var built := Vector3i(sh.position.floor()) + Vector3i(0, 0, -1)
	m.world.set_block(built, Blocks.DIRT)
	m.placed_team[built] = 0
	var ground := built + Vector3i(0, 1, 0)
	m.world.set_block(ground, Blocks.DIRT)
	var r := arena_rat(m, 0, "scout", Vector3(0, 0, 3))
	r.mm_immune = 0.0
	r.mm_evade = 0.0
	sh.skill_cd = 0.0
	sh.stuck_t = 0.0
	sh.shred_t = 0.0
	mm._shred(sh, DT)
	check(m.world.get_cell(built) == Blocks.AIR and m.world.get_cell(ground) == Blocks.DIRT,
		"The Shredder chews a block the colony built, but leaves the map's own ground alone")
	check(r.mm_hits > 0 and sh.skill_cd > 0.0, "and spits the debris at a rat in sight")
	mm._remove(sh, false)
	# Clampers come off with a double jump too
	r.mm_hits = 0
	var cl := mm.spawn("clamper", ARENA)
	cl.position = r.position + Vector3(0.3, 0, 0)
	mm._attack_rat(cl, r)
	check(r.mites == 1, "a Clamper latches on")
	mm.on_motion(r, "double_jump")
	check(r.mites == 0, "a double jump shakes it off")
	# Iron Tom calls up his Hounds
	var tom := mm.spawn("iron_tom", ARENA, true)
	tom.position = Vector3(ARENA) + Vector3(3.5, 0, -3.5)
	var hounds0 := 0
	for a: Automaton in mm.autos:
		if a.kind == "hound":
			hounds0 += 1
	for i in 300:
		tom.state_t = 0.0
		mm._abilities(tom, null, 0.5)
	var hounds := 0
	for a: Automaton in mm.autos:
		if a.kind == "hound":
			hounds += 1
	check(hounds > hounds0, "Iron Tom calls up Hounds (%d)" % hounds)
	end(m)


func test_menagerie_vault_empty_hunt() -> void:
	## With the vault empty there is nothing to steal: every machine goes for
	## the colony's rats instead (not just the hunters).
	var m := mm_match()
	var mm := m.menagerie
	var r := m.spawn_rat(0, "digger", false)
	r.mm_grace = 0.0
	run(m, 0.2)
	var nest: Vector3i = mm.nests.keys()[0]
	var fox := mm.spawn("cheese_fox", nest)
	fox.position = r.position + Vector3(20, 0, 0)
	check(not mm.vault_empty() and mm._pick_target(fox) == null, "a Cheese Fox leaves a rat minding its own business alone while there's cheese to steal")
	mm.nights_done = Config.MM_GRACE_DAYS
	m.scores[0] = 0
	check(mm.vault_empty() and mm._pick_target(fox) == r, "with the vault empty it goes for the rat")
	var ink := mm.spawn("inkling", nest)
	ink.position = r.position + Vector3(0, 0, 30)
	check(mm._pick_target(ink) == r, "every kind of machine does, from further off")
	mm.nights_done = 0
	m.scores[0] = 1
	check(mm.vault_empty(), "(the first night's last protected cheese counts as empty: it can't be taken)")
	end(m)


func test_menagerie_spread_and_flanks() -> void:
	## The nests are spread round the colony, and the machines come in from
	## several sides: most make for one of the approach gates first, then go
	## in from there.
	var m := mm_match({"mm_day_len": 900.0})
	var mm := m.menagerie
	var home := MapGenerator.base_center(0)
	check(mm.nests.size() == Config.MM_SPAWNERS and Config.MM_SPAWNERS >= 4, "%d nests to start" % mm.nests.size())
	var gap := TAU
	var keys: Array = mm.nests.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Vector3i = keys[i]
			var b: Vector3i = keys[j]
			gap = minf(gap, absf(angle_difference(Vector2(a.x - home.x, a.z - home.z).angle(), Vector2(b.x - home.x, b.z - home.z).angle())))
	check(gap > deg_to_rad(8.0), "spread round the colony: at least %.0f degrees apart as seen from the vault" % rad_to_deg(gap))
	check(mm.gates.size() == 3, "three approach gates (%d)" % mm.gates.size())
	var angs: Array[float] = []
	for g: Vector3i in mm.gates:
		angs.append(Vector2(g.x - home.x, g.z - home.z).angle())
		check(Vector2(g.x - home.x, g.z - home.z).length() > 14.0, "a gate well out from the vault (%s)" % str(g))
	check(absf(angle_difference(angs[0], angs[2])) > deg_to_rad(50.0), "on different sides")
	# send one machine from the same nest to each gate (and one straight in)
	var nest: Vector3i = keys[0]
	var runners: Array[Automaton] = []
	for f in 4:
		var h := mm.spawn("hound", nest)
		h.flank = f - 1
		runners.append(h)
	var reached := [false, false, false]
	var entry: Array = [null, null, null, null]
	for i in int(150.0 / DT):
		m.step(DT)
		for k in 4:
			var h := runners[k]
			if not mm.autos.has(h):
				continue
			h.hp = h.max_hp
			if k > 0 and h.position.distance_to(Vector3(mm.gates[k - 1])) < 5.5:
				reached[k - 1] = true
			if entry[k] == null and Vector2(h.position.x - home.x, h.position.z - home.z).length() < 14.0:
				entry[k] = Vector2(h.position.x - home.x, h.position.z - home.z).angle()
		if entry.count(null) == 0:
			break
	check(mm.approach[0].ready and mm.approach[2].ready, "the gates' flow fields are built")
	check(reached == [true, true, true], "each flanker goes by its gate first (%s)" % str(reached))
	check(entry.count(null) == 0, "and all of them get to the vault (%s)" % str(entry))
	if entry.count(null) == 0:
		var spread := 0.0
		for a: float in entry:
			for b: float in entry:
				spread = maxf(spread, absf(angle_difference(a, b)))
		check(spread > deg_to_rad(35.0), "they come in from different sides (%.0f degrees apart)" % rad_to_deg(spread))
	end(m)


func test_paper_office_theme() -> void:
	## The one global theme: set in the project, saved from UiKit.build_theme()
	## (re-run tools/make_paper_theme.tscn after changing it), ink on paper.
	check(String(ProjectSettings.get_setting("gui/theme/custom", "")) == UiKit.THEME_FILE, "the paper theme is the project's global theme")
	var saved := load(UiKit.THEME_FILE) as Theme
	check(saved != null, "paper_office_theme.tres loads")
	if saved == null:
		return
	var built := UiKit.build_theme()
	var diffs: Array[String] = []
	for t: String in built.get_type_list():
		for n: String in built.get_color_list(t):
			if not saved.has_color(n, t) or not saved.get_color(n, t).is_equal_approx(built.get_color(n, t)):
				diffs.append("%s/%s colour" % [t, n])
		for n: String in built.get_constant_list(t):
			if not saved.has_constant(n, t) or saved.get_constant(n, t) != built.get_constant(n, t):
				diffs.append("%s/%s constant" % [t, n])
		for n: String in built.get_font_size_list(t):
			if not saved.has_font_size(n, t) or saved.get_font_size(n, t) != built.get_font_size(n, t):
				diffs.append("%s/%s font size" % [t, n])
		for n: String in built.get_stylebox_list(t):
			var a := built.get_stylebox(n, t)
			var b := saved.get_stylebox(n, t) if saved.has_stylebox(n, t) else null
			if b == null or a.get_class() != b.get_class():
				diffs.append("%s/%s stylebox" % [t, n])
			elif a is StyleBoxTexture and (a as StyleBoxTexture).texture.resource_path != (b as StyleBoxTexture).texture.resource_path:
				diffs.append("%s/%s texture" % [t, n])
	check(diffs.is_empty(), "the saved theme matches UiKit.build_theme() (differs: %s)" % ", ".join(diffs.slice(0, 8)))
	check(saved.get_color("font_color", "Label").is_equal_approx(UiKit.INK) and saved.get_color("font_color", "Button").is_equal_approx(UiKit.INK),
		"text is dark ink")
	var btn := saved.get_stylebox("normal", "Button")
	check(btn is StyleBoxTexture and (btn as StyleBoxTexture).texture.resource_path.begins_with(UiKit.PAPER_DIR), "buttons are paper cards (%s)" % btn)
	check(saved.get_stylebox("panel", "PanelContainer") is StyleBoxTexture, "panels are paper")
	# no dark-brown slabs: every flat box the theme uses is light (or see-through)
	var dark: Array[String] = []
	for t: String in saved.get_type_list():
		for n: String in saved.get_stylebox_list(t):
			var sb := saved.get_stylebox(n, t)
			if n.begins_with("grabber"):
				continue   # (a scroll bar's thumb is a dark kraft strip on purpose)
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).draw_center and (sb as StyleBoxFlat).bg_color.a > 0.3 and (sb as StyleBoxFlat).bg_color.get_luminance() < 0.25:
				dark.append("%s/%s" % [t, n])
	check(dark.is_empty(), "no dark panels in the theme (%s)" % ", ".join(dark))


# ------------------------------------------------------------------ Cheese Express

func test_express_math() -> void:
	## Bonus scrap: net straight-line distance x unique-gizmo multiplier, clamped.
	check(is_equal_approx(CheeseExpress.mult(1), 1.5) and is_equal_approx(CheeseExpress.mult(2), 2.0)
		and is_equal_approx(CheeseExpress.mult(4), 3.0), "1 gizmo 1.5x, 2 gizmos 2.0x, 4 gizmos 3.0x")
	check(is_equal_approx(CheeseExpress.mult(8), 5.0) and is_equal_approx(CheeseExpress.mult(30), 5.0), "capped at 5.0x")
	check(CheeseExpress.bonus(48.0, 4) == 18, "48 blocks x 4 gizmos: 6 x 3.0 = 18 (%d)" % CheeseExpress.bonus(48.0, 4))
	check(CheeseExpress.bonus(0.0, 1) == Config.EXPRESS_MIN, "a short hop still pays the minimum")
	check(CheeseExpress.bonus(5000.0, 20) == Config.EXPRESS_MAX, "and a huge one the maximum")
	check(CheeseExpress.bonus(80.0, 1) == 15, "80 blocks, one spring: 10 x 1.5 = 15")
	check(CheeseExpress.callout(1, 30, 6, false) == "EXPRESS DELIVERY! +6 SCRAP", "1-2 gizmos: EXPRESS DELIVERY")
	check(CheeseExpress.callout(3, 48, 15, false) == "TRICK SHOT! (48m × 2.5) +15 SCRAP", "3-4: TRICK SHOT with the sum (%s)" % CheeseExpress.callout(3, 48, 15, false))
	check(CheeseExpress.callout(5, 60, 26, false).begins_with("RUBE GOLDBERG! (60m × 3.5)"), "5+: RUBE GOLDBERG")
	check(CheeseExpress.callout(5, 60, 26, true) == "PIPELINE HIJACKED! +26 SCRAP", "the other team's delivery: hijacked")
	check(CheeseExpress.tag(48, 4) == "48m × 4", "the combo tag")
	check(Ribbons.title("engineer") == "CHEESE ENGINEER", "a ribbon for it")


func test_express_gizmos() -> void:
	## The first mobility gizmo starts Express State; each gizmo counts once
	## (bouncing between the same two springs earns nothing), a conveyor run
	## counts once, and springs, wall springs, conveyors, grenades and cannons
	## all start it.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var a := Vector3(ARENA) + Vector3(0.5, 0.3, 0.5)
	var p := m.spawn_pickup("cheese", a, Vector3.ZERO)
	p.from_team = 1
	p.from_rat = 77
	var fx_n: Array[int] = []
	m.fx.connect(func(kind: String, _p: Vector3, d: Variant) -> void:
		if kind == "express":
			fx_n.append(int(d)))
	CheeseExpress.touch(m, p, Vector3i(1, 2, 3), 0)
	check(p.express and p.express_start == a and p.express_n == 1, "the first gizmo starts Express State where it is")
	check(p.express_team == 1 and p.express_rat == 77, "it is the thrower's delivery (not the gizmo builder's)")
	CheeseExpress.touch(m, p, Vector3i(1, 2, 3), 0)
	CheeseExpress.touch(m, p, Vector3i(4, 2, 3), 0)
	for i in 10:
		CheeseExpress.touch(m, p, Vector3i(1, 2, 3), 0)
		CheeseExpress.touch(m, p, Vector3i(4, 2, 3), 0)
	check(p.express_n == 2 and fx_n == [1, 2], "two springs bounced between ten times: still 2 (%d)" % p.express_n)
	for x in 6:
		CheeseExpress.touch_belt(m, p, Vector3i(10 + x, 5, 5))
	check(p.express_n == 3, "a run of six conveyor cells is one gizmo")
	CheeseExpress.touch_belt(m, p, Vector3i(10, 5, 20))
	check(p.express_n == 4, "a separate belt is another")
	# nobody threw this one: the first gizmo's builder owns the delivery
	var q := m.spawn_pickup("cheese", a, Vector3.ZERO)
	CheeseExpress.touch(m, q, "c9", 0, 5)
	check(q.express_team == 0 and q.express_rat == 5, "a cheese nobody threw: the gizmo builder's team")
	# real gizmos in play
	var b := arena_rat(m, 0, "builder", Vector3(3, 0, -3))
	b.gadgets["spring"] = 1
	var sc := ARENA + Vector3i(3, 0, 0)
	check(m.try_place_gadget(b, sc, "spring") == "", "a spring")
	check(m.gizmo_team.get(sc) == 0, "remembers who built it")
	var s := m.spawn_pickup("cheese", Vector3(sc) + Vector3(0.5, 2.0, 0.5), Vector3.ZERO)
	run(m, 0.7)
	check(s.express and s.express_gizmos.has(sc) and s.express_team == 0, "a cheese dropping onto a spring goes Express (%s %s)" % [s.express_gizmos.keys(), s.express_team])
	var w := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-3.5, 0.2, 0.5), Vector3(-6, 0, 0))
	m.world.set_block(ARENA + Vector3i(-5, 0, 0), Blocks.WALL_SPRING)
	run(m, 0.3)
	check(w.express and w.express_gizmos.has(ARENA + Vector3i(-5, 0, 0)), "a wall spring batting it back does too")
	m.world.set_block(ARENA + Vector3i(0, 0, 4), Blocks.CONV_XP)
	var c := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.2, 4.5), Vector3.ZERO)
	run(m, 0.2)
	check(c.express and c.express_n == 1, "riding a conveyor does too")
	var g := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.2, -4.5), Vector3.ZERO)
	m.impulse_blast(g.pos + Vector3(1.0, 0, 0), b.id, "i42")
	check(g.express and g.express_gizmos.has("i42") and g.express_team == 0 and g.express_rat == b.id, "an Impulse Grenade's shove does too (the thrower's)")
	check(g.vel.x < -1.0, "and it is shoved away")
	end(m)
	# a cannon fires loose cheese sitting in its barrel, free
	var setup := siege_setup("cannon")
	var cm: Match = setup[0]
	var gunner: Rat = setup[1]
	var mc: SiegeSystem.Machine = setup[2]
	cm.siege.aim(gunner, -PI / 2.0, 0.35)
	var k := cm.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	run(cm, 0.3)
	check(cm.siege.barrel_cheese(mc).has(k), "a cheese on the cannon sits in the barrel")
	gunner.scrap = 0
	var shots := cm.siege.shots.size()
	check(cm.siege.fire(gunner) == "", "fire")
	check(cm.siege.shots.size() == shots and k.vel.length() > Config.EXPRESS_CANNON_SPEED * 0.9, "out flies the cheese, not a ball (%s)" % k.vel)
	check(k.express and k.express_gizmos.has("c%d" % mc.uid) and k.express_team == 0, "a cannon starts Express State too")
	end(cm)


func test_express_bank_and_hijack() -> void:
	## An express cheese that reaches a base banks itself at once: the point,
	## bonus scrap for that team's pool, a ribbon for the engineer and the
	## callout. The other team's base takes it as a hijack.
	var m := new_match({"goal": 8})
	flat_arena(m, ARENA)
	var me := arena_rat(m, 0, "builder")   # (out of the way, not standing on the cheese at home)
	var notes: Array[String] = []
	m.toast.connect(func(t: String, _team: int) -> void: notes.append(t))
	var home := CheeseExpress.base_spot(0) + Vector3(0, 1.0, 0)
	var p := m.spawn_pickup("cheese", home, Vector3.ZERO)
	p.from_team = 0
	p.from_rat = me.id
	CheeseExpress.touch(m, p, Vector3i(1, 1, 1))
	p.express_start = home + Vector3(48, 0, 0)   # (it came 48 blocks...)
	CheeseExpress.touch(m, p, Vector3i(2, 1, 1))
	CheeseExpress.touch(m, p, Vector3i(3, 1, 1))
	CheeseExpress.touch(m, p, Vector3i(4, 1, 1))   # (...by way of 4 gizmos)
	var before := int(m.team_bank[0]["scrap"])
	m.step(DT)
	var want := CheeseExpress.bonus(p.express_start.distance_to(CheeseExpress.base_spot(0)), 4)
	check(not m.pickups.has(p) and m.scores[0] == 1, "it banks itself for Blue")
	check(int(m.team_bank[0]["scrap"]) == before + want and want == 18, "+%d scrap in Blue's pool (%d)" % [want, int(m.team_bank[0]["scrap"])])
	check(m.express_scrap[0] == want, "the team's Express total")
	check(is_equal_approx(float(me.rib.get("engineer", 0.0)), float(want)) and int(me.stats.get("banked", 0)) == 1, "the engineer gets the credit")
	check(notes.size() > 0 and notes[-1] == "TRICK SHOT! (48m × 3.0) +18 SCRAP", "the callout (%s)" % (notes[-1] if notes.size() > 0 else ""))
	# loose cheese that is not in Express State just sits in a base
	var plain := m.spawn_pickup("cheese", home, Vector3.ZERO)
	run(m, 0.3)
	check(m.pickups.has(plain) and m.scores[0] == 1, "ordinary loose cheese in a base stays put")
	# Blue's delivery into Red's base: hijacked
	var foe := CheeseExpress.base_spot(1) + Vector3(0, 1.0, 0)
	var h := m.spawn_pickup("cheese", foe, Vector3.ZERO)
	h.from_team = 0
	h.from_rat = me.id
	CheeseExpress.touch(m, h, Vector3i(9, 9, 9))
	var red_before := int(m.team_bank[1]["scrap"])
	var my_rib := float(me.rib.get("engineer", 0.0))
	m.step(DT)
	check(m.scores[1] == 1 and not m.pickups.has(h), "it banks for Red")
	check(int(m.team_bank[1]["scrap"]) > red_before, "Red's pool gets the bonus")
	check(notes[-1].begins_with("PIPELINE HIJACKED! +"), "PIPELINE HIJACKED (%s)" % notes[-1])
	check(is_equal_approx(float(me.rib.get("engineer", 0.0)), my_rib), "no engineer credit for feeding the enemy")
	# the last point wins the match
	m.scores[0] = 7
	var w := m.spawn_pickup("cheese", home, Vector3.ZERO)
	CheeseExpress.touch(m, w, "c1", 0)
	m.step(DT)
	check(m.over and m.winner == 0, "an Express delivery can win the match")
	check(Ribbons.award(m.rats).get(me.id, "") == "engineer", "CHEESE ENGINEER on the results screen")
	end(m)
	# Scrap Race: the cheese raises the vault; the bonus still goes to the pool
	var sr := new_match({"mode": "scrap", "goal": 300})
	var sp := sr.spawn_pickup("cheese", CheeseExpress.base_spot(1) + Vector3(0, 1.0, 0), Vector3.ZERO)
	CheeseExpress.touch(sr, sp, "c1", 1)
	sr.step(DT)
	check(sr.vault[1] == 1 and sr.scores[1] == 0 and int(sr.team_bank[1]["scrap"]) >= Config.EXPRESS_MIN, "Scrap Race: into the vault, bonus to the pool")
	end(sr)


func test_express_reset_and_sync() -> void:
	## A rat picking it up (or yanking it with the gloves) ends the streak; the
	## glow and combo tag reach the other players in the snapshot.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout")
	run(m, 0.2)
	var p := m.spawn_pickup("cheese", r.center(), Vector3.ZERO)
	CheeseExpress.touch(m, p, Vector3i(1, 1, 1))
	check(p.express, "express")
	m.step(DT)
	check(not m.pickups.has(p) and r.carried == 1, "a rat picks it up: in the paws, streak over")
	check(m.drop_cheese(r, {}, Vector3(0, 0, -1)), "tossed again")
	var again: Match.Pickup = m.pickups[-1]
	check(not again.express and again.from_rat == r.id, "a fresh start: not express until it meets a gizmo")
	var y := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.2, 3.5), Vector3.ZERO)
	CheeseExpress.touch(m, y, Vector3i(2, 2, 2))
	var _yank := m.grapple._grab_thing(r, y)
	check(not y.express and y.express_n == 0 and y.express_gizmos.is_empty(), "yanked by Grapple Gloves: streak over")
	CheeseExpress.touch(m, y, Vector3i(3, 3, 3))
	check(not y.express, "and a yank in flight can't start one")
	# the snapshot carries the glow and the tag
	var z := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-3.5, 0.2, 0.5), Vector3.ZERO)
	CheeseExpress.touch(m, z, Vector3i(4, 4, 4))
	CheeseExpress.touch(m, z, Vector3i(5, 4, 4))
	z.express_start = z.pos + Vector3(30, 0, 0)
	m.step(DT)
	var ns := NetServer.new()
	ns.m = m
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	var nc := NetClient.new(rep, {"rat": -99, "snap": snap, "world": m.world.snapshot(), "private": {}})
	var seen: Match.Pickup = null
	for q in rep.pickups:
		if q.uid == z.uid:
			seen = q
	check(seen != null and seen.express and seen.express_n == 2 and seen.express_dist == 30, "a player's game sees it glowing: 30m × 2")
	var plain := false
	for q in rep.pickups:
		if q.uid == again.uid:
			plain = not q.express
	check(plain, "and the ordinary ones plain")
	nc.free()
	# a replica never runs the rules itself
	var rq := rep.pickups[0]
	var n0 := rq.express_n
	CheeseExpress.touch(rep, rq, Vector3i(6, 6, 6))
	check(rq.express_n == n0 and rq.express_gizmos.is_empty(), "the rules only run on the authority")
	remove_child(rep)
	rep.free()
	end(m)



# ================================================================== Capture the Cheese

func ctc_match(extra: Dictionary = {}) -> Match:
	var s := {"mode": CaptureSystem.MODE, "goal": 3}
	s.merge(extra, true)
	return new_match(s)


func test_ctc_setup() -> void:
	## The mode: two wheels on their pedestals, no loose cheese anywhere, no
	## vault to raid, and the one name everything shares.
	var m := ctc_match()
	check(m.capture.on and m.mode_name() == "capture_the_cheese", "Capture the Cheese is on (%s)" % m.mode_name())
	check(m.world.cheese_cells.is_empty(), "no cheese on the map (%d)" % m.world.cheese_cells.size())
	check(Match.cheese_needed({"mode": CaptureSystem.MODE, "goal": 3}) == 0, "the map needs no cheese")
	check(m.capture.wheels.size() == 2, "two wheels")
	for t in 2:
		var w: CaptureSystem.Wheel = m.capture.wheels[t]
		check(w.team == t and w.state == CaptureSystem.HOME and w.pos == CaptureSystem.home_spot(t), "team %d's wheel waits on its pedestal" % t)
		check(m.cheese_in_vault(t) == 0, "nothing for a vault raid")
	check(ServerList.describe({"players": 2, "max_players": 8, "mode": "capture_the_cheese", "score": [1, 0], "goal": 3}).contains("Capture the Cheese 1-0 (to 3)"),
		"the server list names it")
	var other := new_match()
	check(not other.capture.on and other.capture.wheels.is_empty(), "off in a Cheese Race")
	end(other)
	end(m)


func test_ctc_grab_and_team_haul() -> void:
	## Touching the enemy wheel hoists it (and tells everyone); the carrier
	## runs at 45% alone, 65 / 80 / 92% with 1 / 2 / 3+ teammates close by.
	check(is_equal_approx(CaptureSystem.haul_speed(1), 0.45) and is_equal_approx(CaptureSystem.haul_speed(2), 0.65)
		and is_equal_approx(CaptureSystem.haul_speed(3), 0.80) and is_equal_approx(CaptureSystem.haul_speed(4), 0.92)
		and is_equal_approx(CaptureSystem.haul_speed(7), 0.92), "the Team Haul table")
	var m := ctc_match()
	var notes: Array[String] = []
	m.toast.connect(func(t: String, _team: int) -> void: notes.append(t))
	var thief := m.spawn_rat(0, "digger", false)
	thief.position = CaptureSystem.home_spot(1) - Vector3(0, 1.3, 0)   # (Blue, on Red's pedestal)
	var free := thief.move_speed()
	m.step(DT)
	var w: CaptureSystem.Wheel = m.capture.wheels[1]
	check(w.state == CaptureSystem.CARRIED and w.carrier == thief.id and m.capture.carrying(thief), "Blue hoisted Red's wheel")
	check(notes.has("Blue took Red's wheel!"), "the sticky-note alert (%s)" % ", ".join(notes))
	check(w.paws == 1 and is_equal_approx(thief.move_speed(), free * 0.45), "alone: 45%% speed (%.2f of %.2f)" % [thief.move_speed(), free])
	# a Red rat touching its own wheel on Blue's head does nothing; Red's home wheel stays put for Red
	var mates: Array[Rat] = []
	for i in 4:
		var mate := m.spawn_rat(0, "digger", false)
		mate.position = thief.position + Vector3(1.0 + i * 0.5, 0, 0)
		mates.append(mate)
	mates[3].position = thief.position + Vector3(Config.CTC_HAUL_RADIUS + 1.5, 0, 0)   # (too far to help)
	m.step(DT)
	check(w.paws == 4 and w.helpers.size() == 3, "three teammates close by: x4 PAWS (%d)" % w.paws)
	check(is_equal_approx(thief.move_speed(), free * 0.92), "92%% speed (%.2f)" % thief.move_speed())
	mates[2].position = thief.position + Vector3(10, 0, 0)
	m.step(DT)
	check(w.paws == 3 and is_equal_approx(thief.move_speed(), free * 0.80), "one walks off: x3, 80%%")
	mates[1].stun = 1.0
	m.step(DT)
	check(w.paws == 2 and is_equal_approx(thief.move_speed(), free * 0.65), "a stunned helper doesn't count: x2, 65%%")
	# a wheel carrier can't take a teleporter, and its dash is weak
	check(m.capture.wheel_of(mates[0]) == null, "only the carrier has it")
	end(m)


func test_ctc_setup_phase_blocks_grab() -> void:
	var m := ctc_match({"mutators": ["setup_phase"]})
	check(m.setup_phase.active, "the setup phase is on")
	var thief := m.spawn_rat(0, "scout", false)
	thief.position = CaptureSystem.home_spot(1) - Vector3(0, 1.3, 0)
	m.step(DT)
	check(m.capture.wheels[1].state == CaptureSystem.HOME, "no stealing before the setup phase ends")
	end(m)


func test_ctc_heavy_shove() -> void:
	## G (or hold L3) with the wheel: a short heavy roll 5-6 blocks forward,
	## and the shover can't catch it straight back.
	var m := ctc_match()
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "digger")
	m.step(DT)
	var w: CaptureSystem.Wheel = m.capture.wheels[1]
	m.capture.grab(w, r)
	r.yaw = -PI * 0.5   # (facing +x)
	var start := r.position
	check(m.drop_cheese(r, {}, Vector3(1, 0, 0)), "G shoves the wheel")
	check(w.state == CaptureSystem.LOOSE and w.shoved and not m.capture.carrying(r) and r.haul == 0.0, "it's rolling, not carried")
	r.position += Vector3(0, 0, -3)   # (step aside so we don't block it)
	run(m, 2.5)
	var dist := Vector2(w.pos.x - start.x, w.pos.z - start.z).length()
	check(dist >= 5.0 and dist <= 6.5, "it rolled %.2f blocks (5-6)" % dist)
	check(w.vel.length() < 0.1 and w.state == CaptureSystem.LOOSE, "and came to rest")
	# a teammate it rolls into catches it
	m.capture.grab(w, r)
	r.position = start
	var mate := arena_rat(m, 0, "digger", Vector3(5.5, 0, 0))
	m.drop_cheese(r, {}, Vector3(1, 0, 0))
	run(m, 1.5)
	check(w.state == CaptureSystem.CARRIED and w.carrier == mate.id, "shoved into a teammate's paws")
	end(m)


func test_hits_knock_cheese_loose() -> void:
	## Every hit that damages or bonks a carrier knocks one cheese loose (and a
	## Giant Wheel in Capture the Cheese): an enemy bonk, a mouse trap, a Cheese
	## Decoy's stink, a Scrap Cannon ball's splash.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var blue := arena_rat(m, 0, "digger")
	var red := arena_rat(m, 1, "digger", Vector3(1.2, 0, 0))
	m.step(DT)
	red.carried = 2
	blue.bonk_cd = 0.0
	check(m.try_bonk(blue, red) and red.carried == 1, "an enemy bonk knocks one cheese loose (%d left)" % red.carried)
	# the Cheese Decoy's stink
	red.position = Vector3(ARENA) + Vector3(0.5, 0, 3.5)
	red.stun = 0.0
	red.knock = 0.0
	red.vel = Vector3.ZERO
	m._give_gadget(blue, "decoy", 1)
	blue.position = Vector3(ARENA) + Vector3(-2.5, 0, 0.5)
	var spot := ARENA + Vector3i(0, 0, 5)
	check(m.try_place_gadget(blue, spot, "decoy") == "", "a decoy is set")
	red.carried = 2
	red.dig_cd = 0.0
	m.try_dig(red, spot)
	check(red.stun > 0.0 and red.carried == 1, "digging into an enemy Cheese Decoy knocks a cheese loose (%d left)" % red.carried)
	# a cannonball's splash (not a direct hit)
	red.stun = 0.0
	red.knock = 0.0
	red.carried = 2
	red.position = Vector3(ARENA) + Vector3(3.5, 0, 0.5)
	var shot := SiegeSystem.Shot.new()
	shot.pos = Vector3(ARENA) + Vector3(5.5, -0.5, 0.5)   # the floor beside red
	shot.owner = blue.id
	shot.team = 0
	m.siege._impact(shot)
	check(red.carried == 1 and red.knock > 0.0, "a cannonball's splash bonks a cheese loose (%d left)" % red.carried)
	end(m)
	# Capture the Cheese: the splash knocks the wheel loose too
	var c := ctc_match()
	flat_arena(c, ARENA, 8)
	var b := arena_rat(c, 0, "digger")
	var thief := arena_rat(c, 1, "digger", Vector3(3.0, 0, 0))
	c.step(DT)
	var w: CaptureSystem.Wheel = c.capture.wheels[0]
	c.capture.grab(w, thief)
	var ball := SiegeSystem.Shot.new()
	ball.pos = thief.position + Vector3(1.5, -0.5, 0)
	ball.owner = b.id
	ball.team = 0
	c.siege._impact(ball)
	check(w.state == CaptureSystem.LOOSE, "...and in Capture the Cheese it knocks the Giant Wheel loose")
	end(c)


# ------------------------------------------------------------------ Celestial Moon Cheese

func moon_match(extra: Dictionary = {}) -> Match:
	var s := {"moon_cheese": true, "goal": 20}
	s.merge(extra, true)
	return new_match(s)


func test_loading_surface_first() -> void:
	## Behind the loading screen the map's surface round the middle - what the
	## diorama camera sees - is meshed and placed first; the buried chunks
	## (caves, the ground under the hills) and the far corners follow.
	var m := Match.new()
	m.auto_step = false
	add_child(m)
	m.setup({"mode": "race", "seed": 4242, "goal": 3, "moon_cheese": false}, true)
	var w := m.world
	var centre := GameSession.diorama_focus(w)
	var span := w.surface_spans()
	check(span.size() == (VoxelWorld.SX / VoxelWorld.CHUNK) * (VoxelWorld.SZ / VoxelWorld.CHUNK), "every chunk column has its seen-from-above heights")
	w.start_prebuild(centre, LoadingScreen.VIEW_RADIUS)
	var front := int(w.pre_stats.get("front", 0))
	var all := int(w.pre_stats.get("chunks", 0))
	check(front > 8 and front * 2 < all, "the diorama's view is a small first group (%d of %d chunks)" % [front, all])
	var ok_seen := true
	var ok_near := true
	var last := -1.0
	var ok_order := true
	for i in front:
		var k: Vector3i = w._pre_keys[i]
		var lo_hi: Vector2i = span[Vector2i(k.x, k.z)]
		ok_seen = ok_seen and (k.y + 1) * VoxelWorld.CHUNK > lo_hi.x and k.y * VoxelWorld.CHUNK <= lo_hi.y
		var mid := (Vector3(k) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CHUNK
		var flat := Vector2(mid.x - centre.x, mid.z - centre.z).length()
		ok_near = ok_near and flat <= LoadingScreen.VIEW_RADIUS + VoxelWorld.CHUNK
		ok_order = ok_order and flat >= last - 0.01
		last = flat
	check(ok_seen, "every chunk in it holds ground that can be seen from above")
	check(ok_near and ok_order, "all of it within the camera's view, the middle first")
	var deep := w._pre_keys.find(Vector3i(3, 0, 3))
	var top := w._pre_keys.find(Vector3i(3, int(centre.y) / VoxelWorld.CHUNK, 3))
	check(deep >= front and top >= 0 and top < front, "the bedrock under the middle waits; the ground at the middle goes first (%d, %d)" % [top, deep])
	check(not w.prebuild_ready_near(centre, LoadingScreen.READY_RADIUS), "nothing is ready at the start")
	var ready_at := -1.0
	var guard := 0
	while w.prebuild_progress < 1.0 and guard < 4000:
		await get_tree().process_frame
		guard += 1
		if ready_at < 0.0 and w.prebuild_ready_near(centre, LoadingScreen.READY_RADIUS):
			ready_at = w.prebuild_progress
	check(ready_at >= 0.0 and ready_at < 0.6, "the diorama can go live with well under two thirds of the map placed (%.0f%%)" % (ready_at * 100.0))
	check(w.prebuild_progress >= 1.0 and int(w.pre_stats.get("front_ms", -1)) >= 0 and int(w.pre_stats.get("front_ms", -1)) <= int(w.pre_stats.get("placed", -1)), "then the rest of the map comes in behind it")
	check(LoadingScreen.MIN_LIVE >= 1.0 and LoadingScreen.MIN_LIVE <= 4.0, "the live diorama gets a short guaranteed showing (%.1f s)" % LoadingScreen.MIN_LIVE)
	m.queue_free()


func test_loading_diorama() -> void:
	## The loading screen: the tilt-shift follows the Graphics level, the card
	## names the map, the middle of the screen stays clear, the world goes live
	## through a narrow camera looking down at the landmark, and nothing of it
	## is left once it hands the screen back to the player's camera.
	var was := String(Config.get_value("graphics"))
	var want := {"high": 9, "lite": 5, "medium": 5, "low": 0}
	for g: String in want:
		Config.set_value("graphics", g)
		check(LoadingScreen.taps() == int(want[g]), "%s: a %d-tap tilt-shift blur" % [g, want[g]])
	Config.set_value("graphics", was)
	# the map is built in stages the card can show
	var w := VoxelWorld.new()
	w.visual = false
	MapGenerator._cache.clear()
	MapGenerator.generate(w, 4242)
	check(MapGenerator.build_stage == 2 and MapGenerator.STAGES.size() == 3, "a generated map goes through building, caves and mirroring")
	var focus := GameSession.diorama_focus(w)
	check(focus.x == 64.0 and focus.z == 64.0 and focus.y >= 8.0 and focus.y <= 58.0, "the diorama looks at the middle of the map (%s)" % focus)
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(w)
	var player_cam := Camera3D.new()
	holder.add_child(player_cam)
	player_cam.position = Vector3(12, 40, 12)
	player_cam.make_current()
	var cover := LoadingScreen.new()
	add_child(cover)
	cover.setup({"mode": "race", "seed": 77, "arena": "rat_metropolis"})
	check((cover.find_child("Title", true, false) as Label).text == "Rat Metropolis", "the card names the arena")
	check((cover.find_child("Sub", true, false) as Label).text.contains("Seed 77") and (cover.find_child("Sub", true, false) as Label).text.contains("Cheese Race"), "with its seed and mode")
	cover.setup({"mode": "scrap", "seed": 5})
	check((cover.find_child("Title", true, false) as Label).text == "Random Burrows" and cover.find_child("GraphPaper", true, false) != null, "a generated map: graph paper first")
	cover.setup({"mode": "race", "seed": 5, "net": "client"})
	check(cover.stage == "Syncing...", "a player joining online sees the map syncing")
	# the corners only: the card bottom left, the note bottom right, the middle clear
	var view := Vector2(1280, 720)
	var card: Control = cover.find_child("Card", true, false)
	var note: Control = cover.find_child("Note", true, false)
	var card_r := Rect2(Vector2(card.offset_left, view.y + card.offset_top), Vector2(card.offset_right - card.offset_left, card.offset_bottom - card.offset_top))
	var note_r := Rect2(Vector2(view.x + note.offset_left, view.y + note.offset_top), Vector2(note.offset_right - note.offset_left, note.offset_bottom - note.offset_top))
	var middle := Rect2(view * 0.3, view * 0.4)
	check(card.anchor_left == 0.0 and card.anchor_top == 1.0 and note.anchor_left == 1.0 and note.anchor_top == 1.0, "the card hangs bottom left, the note bottom right")
	check(not card_r.intersects(middle) and not note_r.intersects(middle), "the middle of the screen stays clear")
	check(absf(note.rotation_degrees) > 1.0, "the sticky note is a little tilted")
	check(cover.find_child("TiltShift", true, false) != null, "the tilt-shift is over the picture")
	# live: once the middle of the map is meshed (all of it, here)
	cover.show_world(w, player_cam, focus)
	for i in LoadingScreen.WARM_FRAMES + 1:
		cover._process(0.016)
	check(cover.is_live(), "the world goes live once the middle is in")
	var dio: Camera3D = cover.find_child("DioramaCamera", true, false)
	check(dio != null and is_equal_approx(dio.fov, 26.0), "through a narrow 26-degree camera")
	if dio != null:
		var down := rad_to_deg(asin(-(-dio.global_transform.basis.z).y))
		check(absf(down - 40.0) < 3.0, "looking about 40 degrees down (%.1f)" % down)
		var flat := Vector2(dio.global_position.x - 64.0, dio.global_position.z - 64.0)
		check(flat.length() > 20.0 and absf(dio.global_position.y - focus.y) > 20.0, "from well above and off to the side of the landmark")
		check(dio.get_viewport() != get_viewport() and dio.get_viewport().world_3d == get_viewport().world_3d, "in a view of its own, of the same world")
		check(get_viewport().get_camera_3d() == player_cam, "the game behind keeps the player's camera")
		check(get_viewport().disable_3d, "while the diorama shows, the hidden game view draws no 3D")
	var lifted := [false]
	cover.lifted.connect(func() -> void: lifted[0] = true)
	cover._done()
	check(lifted[0], "lifting it says so")
	check(get_viewport().get_camera_3d() == player_cam and not get_viewport().disable_3d, "the game's own view has the screen back")
	check(dio == null or dio.get_parent().is_queued_for_deletion(), "the diorama's view goes")
	check(cover.is_queued_for_deletion() and not (cover.find_child("TiltShift", true, false) as CanvasItem).visible, "and so does the tilt-shift")
	check(LoadingScreen.preview_path("garden").begins_with("user://previews/garden-"), "an arena's picture is kept per game version")
	cover.free()
	holder.free()


func test_moon_spots() -> void:
	## (a) The Main Celestial Cheese always lands dead centre, on the generated
	## map and every themed arena; (b) the side spots change with the seed but
	## are always each other's 180-degree twin, on open ground, out of the bases.
	var mid := MoonCheese.center_xz()
	check(mid.is_equal_approx(Vector2(63.5, 63.5)), "the centre is the middle of one voxel column, (63.5, 63.5)")
	var maps: Array = [{}]
	for a: Array in Arenas.LIST:
		maps.append({"arena": a[0]})
	for extra: Dictionary in maps:
		var m := moon_match(extra)
		var name := String(extra.get("arena", "generated"))
		check(m.moon.on and m.moon.spots.size() == 3, "%s: three drop spots" % name)
		var c: Vector3 = m.moon.spots[0]
		check(is_equal_approx(c.x, mid.x) and is_equal_approx(c.y, MoonCheese.pad_y(m.world, mid.x, mid.y)) and is_equal_approx(c.z, mid.y),
			"%s: the centre spot is dead centre (%.1f, %.1f, %.1f)" % [name, c.x, c.y, c.z])
		var p := m.moon.drop(0)
		run(m, 4.0)
		check(m.pickups.has(p) and Vector2(p.pos.x, p.pos.z).distance_to(mid) < 0.6 and absf(p.pos.y - c.y) < 1.2,
			"%s: it falls and lands there (%.1f, %.1f, %.1f)" % [name, p.pos.x, p.pos.y, p.pos.z])
		var a: Vector3 = m.moon.spots[1]
		var b: Vector3 = m.moon.spots[2]
		check(b.is_equal_approx(MapGenerator.rot_point(a)) and a.x < MapGenerator.HALF, "%s: the side spots mirror each other" % name)
		check(floori(b.x) == 127 - floori(a.x) and floori(b.z) == 127 - floori(a.z), "%s: ...block for block (127 - x, 127 - z)" % name)
		for s: Vector3 in [c, a, b]:
			check(is_equal_approx(fposmod(s.x, 1.0), 0.5) and is_equal_approx(fposmod(s.z, 1.0), 0.5),
				"%s: spot (%.2f, %.2f) is snapped to the centre of one block" % [name, s.x, s.z])
		for s: Vector3 in [a, b]:
			var cell := Vector3i(floori(s.x), floori(s.y), floori(s.z))
			check(MoonCheese._standable(m.world, cell) and not MapGenerator.in_any_base(cell, 3.0), "%s: side spot %v is open ground, not a base" % [name, cell])
		end(m)
	# the side spots change with the seed
	var seen := {}
	for sd in [11, 222, 3333, 44444]:
		var m := moon_match({"seed": sd})
		seen[Vector2i(floori(m.moon.spots[1].x), floori(m.moon.spots[1].z))] = true
		end(m)
	check(seen.size() >= 3, "different seeds, different side spots (%d of 4)" % seen.size())
	# off where it doesn't belong
	for extra: Dictionary in [{"mode": "free"}, {"mode": CaptureSystem.MODE}, {"moon_cheese": false}]:
		var off := moon_match(extra)
		check(not off.moon.on, "no Moon Cheese with %s" % str(extra))
		end(off)
	check(MoonCheese.enabled({"mode": "scrap"}) and MoonCheese.enabled({"mode": "race"}) and not MoonCheese.enabled({"mode": "menagerie"}),
		"on by default in Cheese Race and Scrap Race, never in the Menagerie")


func test_moon_drops_on_time() -> void:
	## The ring shows 3 s ahead, the first drop lands 45 s in, then every 60 s;
	## a spot whose moon cheese is still about gets no second one.
	var m := moon_match()
	var notes: Array[String] = []
	var kinds: Array[String] = []
	m.toast.connect(func(t: String, _team: int) -> void: notes.append(t))
	m.fx.connect(func(k: String, _p: Vector3, _d: Variant) -> void: kinds.append(k))
	run(m, Config.MOON_FIRST - Config.MOON_WARN - 0.5)
	check(moons(m) == 0 and not kinds.has("moon_inbound"), "nothing before %.0f s" % (Config.MOON_FIRST - Config.MOON_WARN))
	run(m, 1.0)
	check(kinds.has("moon_inbound") and notes.has("CELESTIAL MOON CHEESE INBOUND!") and moons(m) == 0, "the warning first: ring and sticky note")
	run(m, Config.MOON_WARN)
	check(moons(m) == 3 and kinds.has("moon_fall"), "then three fall: the centre and one each side (%d)" % moons(m))
	var big := 0
	for p in m.pickups:
		if p.kind == MoonCheese.BIG:
			big += 1
	check(big == 1, "one of them is the big Celestial Cheese")
	for p in m.pickups:
		if MoonCheese.is_moon(p.kind):
			CheeseExpress.touch(m, p, "keep%d" % p.uid)   # (a gizmo has them, so they don't crumble away)
	run(m, Config.MOON_EVERY)
	check(moons(m) == 3, "a minute later: still one a spot, never two (%d)" % moons(m))
	# take the centre one away: the next drop refills only that spot
	for p in m.pickups.duplicate():
		if p.kind == MoonCheese.BIG:
			m.pickups.erase(p)
	run(m, Config.MOON_EVERY)
	check(moons(m) == 3 and m.moon.active_on(0), "the empty spot is refilled (%d)" % moons(m))
	end(m)
	# after a Setup Phase: 30 s after it ends
	var sp := moon_match({"mutators": ["setup_phase"]})
	run(sp, Config.SETUP_TIME + Config.MOON_AFTER_SETUP - 1.0)
	check(moons(sp) == 0, "with a Setup Phase, nothing until 30 s after it")
	run(sp, 1.5)
	check(moons(sp) == 3, "...then the drop (%d)" % moons(sp))
	end(sp)


func moons(m: Match) -> int:
	var n := 0
	for p in m.pickups:
		if MoonCheese.is_moon(p.kind):
			n += 1
	return n


func test_moon_paws_and_gizmos() -> void:
	## (c) Paws, Grapple Gloves and the Magnet can't take it - walking into it
	## only puffs steam - but springs, conveyors, Impulse Grenades, TNT and
	## cannons all move it, and the first of them starts Cheese Express.
	var m := moon_match()
	flat_arena(m, ARENA, 8)
	var kinds: Array[String] = []
	m.fx.connect(func(k: String, _p: Vector3, _d: Variant) -> void: kinds.append(k))
	var r := arena_rat(m, 0, "builder")
	m.step(DT)
	var p := m.spawn_pickup(MoonCheese.SIDE, r.position + Vector3(0, 0.3, 0), Vector3.ZERO)
	p.moon_spot = 1
	run(m, 0.5)
	check(m.pickups.has(p) and r.carried == 0 and kinds.has("moon_hot"), "walking into it: no pickup, just HOT! steam")
	check(m.grapple._nearest_thing(r, Vector3(0, 0, -1)) != p, "Grapple Gloves can't grab it")
	r.gear = "magnet"
	r.gear_pressed = true
	m.step(DT)
	check(not p.yank and p.relay_to < 0, "the Magnet doesn't pull it")
	r.position += Vector3(0, 0, 6)
	# a spring under it
	var spot := ARENA + Vector3i(-4, 0, -4)
	p.pos = Vector3(spot) + Vector3(0.5, 0.5, 0.5)
	p.vel = Vector3.ZERO
	m.world.set_block(spot + Vector3i.DOWN, Blocks.SPRING)
	var launched := false
	for i in int(0.6 / DT):
		m.step(DT)
		launched = launched or p.vel.y > 5.0
	check(launched and p.express and p.express_n == 1, "a spring launches it and starts Cheese Express (%s, %d)" % [str(p.express), p.express_n])
	m.world.set_block(spot + Vector3i.DOWN, Blocks.STONE)
	run(m, 2.0)
	# a conveyor
	var belt := ARENA + Vector3i(3, 0, -4)
	m.world.set_block(belt, Blocks.CONV_XP)
	p.pos = Vector3(belt) + Vector3(0.5, 0.15 + Blocks.BELT_H, 0.5)
	p.vel = Vector3.ZERO
	var x0 := p.pos.x
	run(m, 0.5)
	check(absf(p.pos.x - x0) + absf(p.pos.z - (belt.z + 0.5)) > 0.3 and p.express_n == 2, "a conveyor carries it (+1 gizmo, %d)" % p.express_n)
	m.world.set_block(belt, Blocks.AIR)
	# an Impulse Grenade
	p.vel = Vector3.ZERO
	m.impulse_blast(p.pos + Vector3(1, 0, 0), r.id, "i77")
	check(p.vel.x < -1.0 and p.express_n == 3, "an Impulse Grenade shoves it (+1)")
	run(m, 1.5)
	# a TNT blast: thrown, never destroyed
	p.vel = Vector3.ZERO
	m.blast(p.pos + Vector3(0, -0.5, 1.0), 2.0, 1.0, r.id)
	check(m.pickups.has(p) and p.vel.y > 3.0 and p.express_n == 4, "a TNT blast launches it without destroying it (+1)")
	run(m, 2.0)
	# a cannon barrel holds it like loose cheese
	check(CheeseExpress.expressable(p), "a cannon barrel will fire it (it rides the Express)")
	end(m)


func test_cheese_belt_magnet() -> void:
	## Cheese (Moon or plain) lying within a block of a conveyor drifts onto it
	## and rides it; further off, past the belt's far end, behind a wall, or
	## scrap: no pull.
	var m := moon_match()
	flat_arena(m, ARENA, 10)
	arena_rat(m, 0, "builder", Vector3(0, 0, 8))
	m.step(DT)
	var rest := func(kind: String, at: Vector3i) -> Match.Pickup:
		var q := m.spawn_pickup(kind, Vector3(at) + Vector3(0.5, 0.15, 0.5), Vector3.ZERO)
		q.moon_spot = 1
		return q
	var row := ARENA + Vector3i(-6, 0, -4)
	for i in 4:
		m.world.set_block(row + Vector3i(i, 0, 0), Blocks.CONV_XP)
	# beside the belt (half a block from its edge): onto it, then carried along +x
	var p: Match.Pickup = rest.call(MoonCheese.SIDE, row + Vector3i(1, 0, 1))
	var rode := false
	for i in int(1.5 / DT):
		m.step(DT)
		rode = rode or m.world.belt_under(p.pos - Vector3(0, 0.15, 0)).y >= 0
	check(rode, "a Moon Cheese next to a conveyor snaps onto it")
	check(p.pos.x > float(row.x) + 3.0 and p.express, "...and the belt carries it on (x %.1f, express %s)" % [p.pos.x - row.x, p.express])
	m.pickups.erase(p)
	# two blocks off (1.5 from the edge): left alone
	p = rest.call(MoonCheese.SIDE, row + Vector3i(1, 0, 2))
	var start := p.pos
	for i in int(1.0 / DT):
		m.step(DT)
	check(p.pos.distance_to(start) < 0.05, "a Moon Cheese two blocks away stays put (moved %.2f)" % p.pos.distance_to(start))
	m.pickups.erase(p)
	# just past the belt's far end: not pulled back onto it
	p = rest.call(MoonCheese.SIDE, row + Vector3i(4, 0, 0))
	start = p.pos
	for i in int(1.0 / DT):
		m.step(DT)
	check(p.pos.x >= start.x - 0.01, "one that rolled off the end is not pulled back (dx %.2f)" % (p.pos.x - start.x))
	m.pickups.erase(p)
	# just before the belt's start, in line: a gap in a line stays a gap
	p = rest.call(MoonCheese.SIDE, row + Vector3i(-1, 0, 0))
	start = p.pos
	for i in int(1.0 / DT):
		m.step(DT)
	check(p.pos.distance_to(start) < 0.05, "not pulled across a gap onto a belt's start (moved %.2f)" % p.pos.distance_to(start))
	m.pickups.erase(p)
	# a wall between it and the belt: no pull through the wall
	m.world.set_block(row + Vector3i(2, 0, -1), Blocks.STONE)
	p = rest.call(MoonCheese.SIDE, row + Vector3i(2, 0, -2))
	start = p.pos
	for i in int(1.0 / DT):
		m.step(DT)
	check(p.pos.distance_to(start) < 0.05, "a wall in between: no pull (moved %.2f)" % p.pos.distance_to(start))
	m.pickups.erase(p)
	# plain cheese and the big Celestial one beside the belt: pulled on too
	for kind in ["cheese", MoonCheese.BIG]:
		p = rest.call(kind, row + Vector3i(1, 0, 1))
		rode = false
		for i in int(1.5 / DT):
			m.step(DT)
			rode = rode or m.world.belt_under(p.pos - Vector3(0, 0.15, 0)).y >= 0
		check(rode and p.pos.x > float(row.x) + 3.0, "%s beside the belt snaps on and rides it (x %.1f)" % [kind, p.pos.x - row.x])
		m.pickups.erase(p)
	# scrap beside the belt: no magnet (cheese only)
	p = rest.call("scrap", row + Vector3i(1, 0, 1))
	start = p.pos
	for i in int(1.0 / DT):
		m.step(DT)
	check(p.pos.distance_to(start) < 0.05, "scrap is not pulled (moved %.2f)" % p.pos.distance_to(start))
	end(m)


func test_moon_springs_belts_ice() -> void:
	## Moon Cheese bounces off springs and wall springs and rides conveyors
	## with real momentum; ice barely slows loose cheese or rats.
	var m := moon_match()
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "builder", Vector3(0, 0, 8))
	m.step(DT)
	var rest := func(at: Vector3i) -> Match.Pickup:
		var q := m.spawn_pickup(MoonCheese.SIDE, Vector3(at) + Vector3(0.5, 0.15, 0.5), Vector3.ZERO)
		q.moon_spot = 1
		return q
	# lying beside a wall spring: shoved straight away, with a hop
	var ws := ARENA + Vector3i(-6, 0, -6)
	m.world.set_block(ws, Blocks.WALL_SPRING)
	var p: Match.Pickup = rest.call(ws + Vector3i(1, 0, 0))
	m.step(DT)
	check(p.vel.x > Config.WALL_SPRING_SPEED * 0.9 and p.vel.y > 3.0 and p.express, "a wall spring beside it bats it away (%.1f, %.1f)" % [p.vel.x, p.vel.y])
	m.pickups.erase(p)
	# flying into a wall spring: the same kick as lying beside it (throws are fixed)
	p = rest.call(ws + Vector3i(3, 0, 0))
	p.pos.y += 0.4
	p.vel = Vector3(-8.0, 3.0, 0)   # (thrown through the air: on the ground cheese stops where it lands)
	var back := 0.0
	for i in int(0.5 / DT):
		m.step(DT)
		back = maxf(back, p.vel.x)
	check(absf(back - Config.WALL_SPRING_SPEED) < 0.01, "thrown at a wall spring it is batted back with the spring's own kick, no harder (%.1f)" % back)
	m.pickups.erase(p)
	m.world.set_block(ws, Blocks.AIR)
	# a spring under it
	var sp := ARENA + Vector3i(-6, -1, 2)
	m.world.set_block(sp, Blocks.SPRING)
	p = rest.call(sp + Vector3i.UP)
	var up := 0.0
	for i in int(0.4 / DT):
		m.step(DT)
		up = maxf(up, p.vel.y)
	check(up > 10.0, "a spring under it launches it (%.1f up)" % up)
	m.pickups.erase(p)
	m.world.set_block(sp, Blocks.STONE)
	# two belt tiles, then ice: it keeps the belt's speed and slides on
	var z := -2
	m.world.set_block(ARENA + Vector3i(-8, 0, z), Blocks.CONV_XP)
	m.world.set_block(ARENA + Vector3i(-7, 0, z), Blocks.CONV_XP)
	for i in range(-6, 6):
		m.world.set_block(ARENA + Vector3i(i, -1, z), Blocks.ICE)
	p = rest.call(ARENA + Vector3i(-8, 0, z))
	var on_belt := false
	for i in int(0.6 / DT):
		m.step(DT)
		on_belt = on_belt or p.vel.x > Config.CONVEYOR_SPEED * 0.9
	check(on_belt, "a belt brings it up to belt speed (%.1f)" % p.vel.x)
	run(m, 2.0)
	check(p.pos.x > ARENA.x - 1.0 and p.vel.x > Config.CONVEYOR_SPEED * 0.75, "off the belt onto ice it slides on, still fast (x %.1f, %.1f)" % [p.pos.x - ARENA.x, p.vel.x])
	m.pickups.erase(p)
	# the same belt onto stone: it stops within a block of the end
	z = 5
	m.world.set_block(ARENA + Vector3i(-8, 0, z), Blocks.CONV_XP)
	m.world.set_block(ARENA + Vector3i(-7, 0, z), Blocks.CONV_XP)
	p = rest.call(ARENA + Vector3i(-8, 0, z))
	run(m, 3.0)
	check(p.pos.x < ARENA.x - 5.0 and absf(p.vel.x) < 0.1, "onto stone it stops near the belt's end (x %.1f)" % (p.pos.x - ARENA.x))
	m.pickups.erase(p)
	# ice keeps nearly all of a slide
	p = rest.call(ARENA + Vector3i(-6, 0, -2))
	p.vel = Vector3(6.0, 0, 0)
	run(m, 1.0)
	check(p.vel.x > 6.0 - Config.ICE_GLIDE - 0.1, "a slide on ice loses little speed in a second (%.2f of 6)" % p.vel.x)
	m.pickups.erase(p)
	# a rat sliding on ice
	for i in range(-8, 10):
		for dz in range(-1, 2):
			m.world.set_block(ARENA + Vector3i(i, -1, -6 + dz), Blocks.ICE)
	r.position = Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	r.vel = Vector3.ZERO
	r.wish = Vector3(1, 0, 0)
	run(m, 2.0)
	var v0 := r.vel.x
	r.wish = Vector3.ZERO
	run(m, 1.0)
	check(v0 > 4.0 and r.vel.x > v0 * 0.7, "a rat that lets go on ice glides on (%.1f -> %.1f)" % [v0, r.vel.x])
	r.position = Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	r.vel = Vector3(14.0, 0, 0)
	m.step(DT)
	run(m, 0.5)
	check(r.vel.x > 12.0, "a fast slide on ice keeps nearly all its speed (%.1f of 14)" % r.vel.x)
	# the same rules for the Celestial Moon Cheese and ordinary loose cheese
	r.position = Vector3(ARENA) + Vector3(8.5, 0, 8.5)
	r.vel = Vector3.ZERO
	m.world.set_block(ws, Blocks.WALL_SPRING)
	m.world.set_block(sp, Blocks.SPRING)
	for kind in [MoonCheese.BIG, "cheese"]:
		var q := m.spawn_pickup(kind, Vector3(ws + Vector3i(1, 0, 0)) + Vector3(0.5, 0.15, 0.5), Vector3.ZERO)
		m.step(DT)
		check(q.vel.x > Config.WALL_SPRING_SPEED * 0.9 and q.vel.y > 3.0, "%s: a wall spring beside it bats it away (%.1f)" % [kind, q.vel.x])
		m.pickups.erase(q)
		q = m.spawn_pickup(kind, Vector3(ws + Vector3i(3, 0, 0)) + Vector3(0.5, 0.55, 0.5), Vector3(-8.0, 3.0, 0))
		var b := 0.0
		for i in int(0.5 / DT):
			m.step(DT)
			b = maxf(b, q.vel.x)
		check(absf(b - Config.WALL_SPRING_SPEED) < 0.01, "%s: thrown at a wall spring it is batted back with the spring's own kick (%.1f)" % [kind, b])
		m.pickups.erase(q)
		q = m.spawn_pickup(kind, Vector3(sp + Vector3i.UP) + Vector3(0.5, 0.15, 0.5), Vector3.ZERO)
		var u := 0.0
		for i in int(0.4 / DT):
			m.step(DT)
			u = maxf(u, q.vel.y)
		check(u > 10.0, "%s: a spring under it launches it (%.1f up)" % [kind, u])
		m.pickups.erase(q)
		q = m.spawn_pickup(kind, Vector3(ARENA + Vector3i(-8, 0, -2)) + Vector3(0.5, 0.15, 0.5), Vector3.ZERO)
		run(m, 2.6)
		check(q.pos.x > ARENA.x - 1.0 and q.vel.x > Config.CONVEYOR_SPEED * 0.75, "%s: off a belt onto ice it slides on (x %.1f, %.1f)" % [kind, q.pos.x - ARENA.x, q.vel.x])
		m.pickups.erase(q)
	end(m)


func test_moon_lava_and_bounds() -> void:
	## (d) Lava throws it straight back out; knocked off the map it falls
	## again at its own spot.
	var m := moon_match()
	flat_arena(m, ARENA, 8)
	var pool := ARENA + Vector3i(0, -1, 0)
	m.world.set_block(pool, Blocks.LAVA)
	var p := m.spawn_pickup(MoonCheese.SIDE, Vector3(pool) + Vector3(0.5, 2.5, 0.5), Vector3(0, -6, 0))
	p.moon_spot = 2
	var bounced := false
	for i in int(1.5 / DT):
		m.step(DT)
		if p.vel.y > 5.0:
			bounced = true
	check(bounced and m.pickups.has(p), "lava throws it back out")
	run(m, 3.0)
	check(m.world.block_at(p.pos) != Blocks.LAVA, "and it doesn't stay in the lava")
	p.express = true
	p.pos = Vector3(-3, 20, 40)
	m.step(DT)
	var spot: Vector3 = m.moon.spots[2]
	check(Vector2(p.pos.x, p.pos.z).distance_to(Vector2(spot.x, spot.z)) < 0.5 and p.pos.y > spot.y and not p.express,
		"off the map: it drops again at its own spot, the streak reset")
	end(m)


func test_moon_banking() -> void:
	## (e) The Celestial Cheese banks for 2 points and twice the Express bonus;
	## a side one for 1 point and 1.5x; a side one from the other team's half
	## is a hijack. Scrap Race: vault cheese instead of points.
	var m := moon_match()
	var notes: Array[String] = []
	m.toast.connect(func(t: String, _team: int) -> void: notes.append(t))
	var home := CheeseExpress.base_spot(0) + Vector3(0, 1.0, 0)
	var big := m.spawn_pickup(MoonCheese.BIG, home, Vector3.ZERO)
	big.moon_spot = 0
	CheeseExpress.touch(m, big, Vector3i(1, 1, 1))
	big.express_start = home + Vector3(48, 0, 0)
	CheeseExpress.touch(m, big, Vector3i(2, 1, 1))
	var plain := CheeseExpress.bonus(48.0, 2)
	var before := int(m.team_bank[0]["scrap"])
	m.step(DT)
	check(not m.pickups.has(big) and m.scores[0] == 2, "the Celestial Cheese banks for 2 points (%d)" % m.scores[0])
	var got := int(m.team_bank[0]["scrap"]) - before
	check(got == roundi(plain * Config.MOON_BIG_MULT), "...and 2x the Express bonus (%d = %d x 2)" % [got, plain])
	check(notes.has("CELESTIAL MOON CHEESE! +2 PTS • +%d SCRAP" % got), "the callout (%s)" % (notes[-1] if notes.size() > 0 else ""))
	# a side one from Blue's own half
	var side := m.spawn_pickup(MoonCheese.SIDE, home, Vector3.ZERO)
	side.moon_spot = 1
	CheeseExpress.touch(m, side, Vector3i(5, 1, 1))
	side.express_start = home + Vector3(48, 0, 0)
	before = int(m.team_bank[0]["scrap"])
	m.step(DT)
	got = int(m.team_bank[0]["scrap"]) - before
	check(m.scores[0] == 3 and got == roundi(CheeseExpress.bonus(48.0, 1) * Config.MOON_SIDE_MULT), "a Side Moon Cheese: 1 point and 1.5x (%d)" % got)
	check(notes[-1] == "MOON CHEESE BANKED! +1 PT • +%d SCRAP" % got, "its callout (%s)" % notes[-1])
	# Red's side one, banked by Blue: hijacked
	var stolen := m.spawn_pickup(MoonCheese.SIDE, home, Vector3.ZERO)
	stolen.moon_spot = 2
	CheeseExpress.touch(m, stolen, Vector3i(6, 1, 1))
	m.step(DT)
	check(m.scores[0] == 4 and notes[-1].begins_with("MOON CHEESE HIJACKED! +1 PT"), "from Red's half: HIJACKED (%s)" % notes[-1])
	# a moon cheese that never met a gizmo can't be in a base (nothing moved it) - but if it is, it just sits
	var idle := m.spawn_pickup(MoonCheese.SIDE, home, Vector3.ZERO)
	idle.moon_spot = 1
	run(m, 0.3)
	check(m.pickups.has(idle) and m.scores[0] == 4, "not in Express State: it doesn't bank")
	end(m)
	# Scrap Race: vault cheese
	var sr := moon_match({"mode": "scrap"})
	var p := sr.spawn_pickup(MoonCheese.BIG, home, Vector3.ZERO)
	p.moon_spot = 0
	CheeseExpress.touch(sr, p, Vector3i(1, 1, 1))
	sr.step(DT)
	check(sr.vault[0] == 2, "Scrap Race: +2 vault cheese (%d)" % sr.vault[0])
	end(sr)
	# online: the moon cheese, its kind and its Express tag reach the other players
	var net := moon_match()
	var mc := net.moon.drop(1)
	CheeseExpress.touch(net, mc, Vector3i(4, 4, 4))
	mc.express_start = mc.pos + Vector3(20, 0, 0)
	net.step(DT)
	var ns := NetServer.new()
	ns.m = net
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 20, "moon_cheese": true}, false, true)
	var nc := NetClient.new(rep, {"rat": -99, "snap": snap, "world": net.world.snapshot(), "private": {}})
	var seen: Match.Pickup = null
	for q in rep.pickups:
		if q.uid == mc.uid:
			seen = q
	check(seen != null and seen.kind == MoonCheese.SIDE and seen.express and seen.express_n == 1, "a player's game sees the moon cheese, glowing in Express")
	check(rep.moon.spots.is_empty(), "a replica never picks drop spots or drops anything itself")
	rep.step(DT)
	check(rep.pickups.size() == net.pickups.size(), "and doesn't move or bank it either")
	nc.free()
	end(rep)
	end(net)


func test_moon_idle_fade() -> void:
	## A moon cheese no gizmo touches crumbles away 30 s after landing (and
	## fades calmly for the last 5, no blinking); the first gizmo cancels that for good. The
	## timer reaches the other players.
	var m := moon_match()
	var faded := []
	m.fx.connect(func(k: String, _p: Vector3, _d: Variant) -> void:
		if k == "moon_fade":
			faded.append(k))
	var p := m.moon.drop(1)
	var fall: float = m.moon.drop_from[1] / Config.MOON_FALL_SPEED
	check(is_equal_approx(p.moon_idle, Config.MOON_IDLE + fall), "it gets 30 s from the moment it lands (%.1f)" % p.moon_idle)
	run(m, fall + Config.MOON_IDLE - Config.MOON_FADE + 0.5)
	check(m.pickups.has(p) and p.moon_idle > 0.0 and p.moon_idle < Config.MOON_FADE, "in its last 5 s it is still there, fading calmly (%.1f left)" % p.moon_idle)
	# a calm, steady fade: it only ever dims (never blinks back), and its look keeps it shown
	var prev := 2.0
	var steady := true
	for i in 20:
		run(m, 0.2)
		var f := MatchView.moon_fade(p)
		steady = steady and f <= prev + 0.0001 and f >= 0.0
		prev = f
	check(steady and prev < 0.3, "it fades steadily, never flashing back (%.2f left of its glow)" % prev)
	run(m, 1.0)
	check(not m.pickups.has(p) and faded.size() == 1, "untouched, it crumbles away")
	# a gizmo saves it
	var q := m.moon.drop(2)
	run(m, fall + 20.0)
	CheeseExpress.touch(m, q, Vector3i(9, 9, 9))
	run(m, 0.1)
	check(q.express and q.moon_idle < 0.0, "the first gizmo puts it in Express and cancels the timer")
	run(m, Config.MOON_STALL - 2.0)
	check(m.pickups.has(q) and q.moon_idle > 0.0, "stuck where no gizmo moves it, it starts to fade near the end of its %d s stall time" % int(Config.MOON_STALL))
	CheeseExpress.touch(m, q, Vector3i(8, 9, 9))
	run(m, 0.1)
	check(m.pickups.has(q) and q.moon_idle < 0.0, "a new gizmo starts the stall clock again")
	run(m, Config.MOON_STALL - 2.0)
	check(m.pickups.has(q), "so an Express route keeps it as long as something is moving it")
	# knocked off the map: a fresh start, timer and all
	m.moon.redrop(q)
	check(not q.express and q.moon_idle > Config.MOON_IDLE, "out of bounds it drops again with a fresh 30 s")
	# stranded for good: it crumbles and frees its drop spot
	run(m, m.moon.drop_from[2] / Config.MOON_FALL_SPEED + 2.0)
	CheeseExpress.touch(m, q, Vector3i(7, 9, 9))
	run(m, Config.MOON_STALL + 1.0)
	check(not m.pickups.has(q) and faded.size() >= 2, "a stranded Express cheese crumbles after %d s, freeing its spot" % int(Config.MOON_STALL))
	check(not m.moon.active_on(2), "so the next cheese can fall there")
	# the timer reaches a player's game
	var r := m.moon.drop(0)
	run(m, 3.0)
	var ns := NetServer.new()
	ns.m = m
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 20, "moon_cheese": true}, false, true)
	var nc := NetClient.new(rep, {"rat": -99, "snap": snap, "world": m.world.snapshot(), "private": {}})
	var seen: Match.Pickup = null
	for e in rep.pickups:
		if e.uid == r.uid:
			seen = e
	check(seen != null and absf(seen.moon_idle - r.moon_idle) < 0.11, "a player's game knows how long it has left (%.1f)" % (seen.moon_idle if seen else -9.0))
	nc.free()
	end(rep)
	end(m)


func test_moon_extras_toggle() -> void:
	## The Rulez rule is on by default; off, nothing drops all match.
	check(bool(Rulez.defaults()["moon_cheese"]), "Moon Cheese is on by default")
	check(MoonCheese.enabled({"mode": "race"}) and MoonCheese.enabled({"mode": "scrap"}), "on by default in Cheese Race and Scrap Race")
	var off := moon_match({"moon_cheese": false})
	var kinds: Array[String] = []
	off.fx.connect(func(k: String, _p: Vector3, _d: Variant) -> void: kinds.append(k))
	run(off, Config.MOON_FIRST + Config.MOON_EVERY * 2.0)
	check(not off.moon.on and moons(off) == 0 and not kinds.has("moon_inbound") and not kinds.has("moon_fall"),
		"unticked: no rings, no drops, no moon cheese (%d)" % moons(off))
	end(off)
	var sc := moon_match({"mode": "scrap"})
	run(sc, Config.MOON_FIRST + 0.5)
	check(moons(sc) == 3, "Scrap Race gets them too (%d)" % moons(sc))
	end(sc)
	# the dedicated server: --no-moon, or --mutators no_moon
	for opts: Dictionary in [{}, {"no-moon": true}, {"mutators": "meteors,no_moon"}]:
		var ds := DedicatedServer.new()
		ds.options = opts
		var st: Dictionary = ds._settings()
		var on := bool(Rulez.from_settings(st)["moon_cheese"])
		check(on == opts.is_empty() and MoonCheese.enabled(st) == on, "server options %s: Moon Cheese %s" % [str(opts), str(on)])
		ds.free()


func test_ctc_impulse_knocks_and_lava() -> void:
	## An enemy Impulse Grenade only knocks a wheel carrier about: each one adds
	## to their knock counter (Knocks n/4, inside 10 s) and the fourth shakes the
	## wheel loose. Their own team's grenades never count; old knocks expire.
	## Lava: the first touch bounces the carrier out still holding the wheel,
	## the second spills it.
	var m := ctc_match()
	flat_arena(m, ARENA, 8)
	var foe := arena_rat(m, 0, "digger", Vector3(0, 0, 6))
	var mate := arena_rat(m, 1, "digger", Vector3(0, 0, -6))
	var thief := arena_rat(m, 1, "digger")
	m.step(DT)
	var w: CaptureSystem.Wheel = m.capture.wheels[0]
	m.capture.grab(w, thief)
	m.impulse_blast(thief.center() + Vector3(1, 0, 0), mate.id, "i1")
	check(thief.mm_hits == 0 and w.state == CaptureSystem.CARRIED, "a teammate's grenade doesn't count")
	for i in 3:
		m.impulse_blast(thief.center() + Vector3(1, 0, 0), foe.id, "f%d" % i)
	check(thief.mm_hits == 3 and w.state == CaptureSystem.CARRIED, "three enemy grenades: Knocks 3/4, still carrying")
	run(m, Config.CTC_KNOCK_WINDOW + 0.2)
	check(thief.mm_hits == 0 and w.state == CaptureSystem.CARRIED, "the knocks wear off after %d s" % int(Config.CTC_KNOCK_WINDOW))
	for i in Config.CTC_KNOCKS_DROP:
		m.impulse_blast(thief.center() + Vector3(1, 0, 0), foe.id, "g%d" % i)
	check(w.state == CaptureSystem.LOOSE and thief.mm_hits == 0, "the fourth knock shakes the wheel loose (state %d, knocks %d)" % [w.state, thief.mm_hits])
	# lava: second touch only
	m.capture._return_home(w, null)
	run(m, 0.1)
	thief.stun = 0.0
	thief.knock = 0.0
	thief.lava_strikes = 0
	thief.lava_grace = 0.0
	m.capture.grab(w, thief)
	m._lava_touch(thief)
	check(w.state == CaptureSystem.CARRIED, "the first lava touch bounces the carrier out, wheel and all")
	thief.lava_grace = 0.0
	m._lava_touch(thief)
	check(w.state == CaptureSystem.LOOSE, "the second touch spills it")
	end(m)


func test_ctc_paperweight_drops_wheel() -> void:
	## A Paperweight squish is a heavy hit: a Red rat hauling Blue's wheel under
	## a Blue paperweight is flattened and the wheel rolls loose.
	var m := ctc_match()
	flat_arena(m, ARENA, 6)
	var a := arena_rat(m, 0, "builder")
	var cell := ARENA + Vector3i(0, 4, 0)
	m.world.set_block(cell + Vector3i.UP, Blocks.STONE)
	a.gadgets["paperweight"] = 1
	a.position = Vector3(ARENA) + Vector3(0.5, 0, 2.5)
	check(m.try_place_gadget(a, cell, "paperweight") == "", "a paperweight hangs over the route")
	a.position = Vector3(ARENA) + Vector3(0.5, 0, 5.5)
	var e := arena_rat(m, 1, "scout", Vector3(0, 0, -3))
	m.step(DT)
	var w: CaptureSystem.Wheel = m.capture.wheels[0]
	m.capture.grab(w, e)
	check(w.state == CaptureSystem.CARRIED and w.carrier == e.id, "Red hauls Blue's wheel")
	for i in int(2.0 / DT):
		e.wish = Vector3(0, 0, 1) if e.stun <= 0.0 else Vector3.ZERO
		m.step(DT)
		if w.state != CaptureSystem.CARRIED:
			break
	check(e.stun > 0.0, "the carrier was squished")
	check(w.state == CaptureSystem.LOOSE and w.lock_id == e.id, "...and the wheel rolled loose, out of their paws for 2 s")
	end(m)


func test_ctc_drop_and_return() -> void:
	## A bonk knocks the wheel loose (2 s lockout for the carrier); a defender
	## touching it snaps it home at once; left alone it rolls home after 20 s.
	var m := ctc_match()
	flat_arena(m, ARENA, 8)
	var thief := arena_rat(m, 0, "digger")
	var foe := arena_rat(m, 1, "digger", Vector3(1.0, 0, 0))
	foe.position.z += 6.0
	m.step(DT)
	var w: CaptureSystem.Wheel = m.capture.wheels[1]
	m.capture.grab(w, thief)
	foe.position = thief.position + Vector3(1.0, 0, 0)
	foe.bonk_cd = 0.0
	m.try_bonk(foe, thief)
	check(w.state == CaptureSystem.LOOSE and thief.haul == 0.0, "the bonk knocked it loose")
	check(w.lock_id == thief.id and is_equal_approx(w.lock_t, Config.CTC_DROP_LOCK), "2 s before the carrier can take it back")
	foe.position = thief.position + Vector3(0, 0, 7)   # (out of reach for now)
	thief.stun = 0.0
	thief.knock = 0.0
	thief.position = w.pos - Vector3(0, 0.6, 0)
	run(m, 0.5)
	check(w.state == CaptureSystem.LOOSE, "the carrier can't snatch it straight back")
	# a Red defender touching it: home at once
	foe.stun = 0.0
	foe.knock = 0.0
	thief.position += Vector3(0, 0, -6)
	foe.position = w.pos - Vector3(0, 0.6, 0)
	m.step(DT)
	check(w.state == CaptureSystem.HOME and w.pos == CaptureSystem.home_spot(1), "Red's touch snapped it home")
	check(int(foe.stats.get("returns", 0)) == 1, "a return for the results screen")
	# dropped and left alone: home by itself after 20 s
	m.capture.grab(w, thief)
	thief.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	foe.position = thief.position + Vector3(0, 0, 7)
	m.step(DT)
	m.capture.drop(thief)
	thief.position += Vector3(0, 0, -7)
	run(m, Config.CTC_RETURN_TIME - 1.0)
	check(w.state == CaptureSystem.LOOSE, "still out after 19 s")
	run(m, 1.5)
	check(w.state == CaptureSystem.HOME, "home after 20 s untouched")
	# lava, traps and the cat paw knock it loose too; a respawn leaves it behind
	m.capture.grab(w, thief)
	m.respawn(thief)
	check(w.state == CaptureSystem.LOOSE, "a respawn drops it")
	end(m)


func test_ctc_scoring() -> void:
	## Score by bringing the enemy wheel onto your pedestal while your own
	## wheel is home; the captured wheel goes back on its own pedestal.
	var m := ctc_match({"goal": 2})
	var blue := m.spawn_rat(0, "digger", false)
	var red := m.spawn_rat(1, "digger", false)
	red.position = m.spawn_point(1, 3) + Vector3(0, 0, 3)
	blue.position = Vector3(VoxelWorld.SX * 0.5, 30, VoxelWorld.SZ * 0.5)
	m.step(DT)
	var theirs: CaptureSystem.Wheel = m.capture.wheels[1]
	var ours: CaptureSystem.Wheel = m.capture.wheels[0]
	m.capture.grab(theirs, blue)
	m.capture.grab(ours, red)   # (Red has ours)
	red.position = Vector3(VoxelWorld.SX * 0.5, 30, VoxelWorld.SZ * 0.5 + 6)
	blue.position = m.spawn_point(0, 0)
	m.step(DT)
	check(m.in_base(blue, 0) and m.scores[0] == 0 and theirs.state == CaptureSystem.CARRIED, "no score while our own wheel is away")
	# our wheel comes home (a Blue touch after Red drops it)
	m.capture.drop(red)
	var guard := m.spawn_rat(0, "digger", false)
	guard.position = ours.pos - Vector3(0, 0.6, 0)
	run(m, 0.1)
	check(ours.state == CaptureSystem.HOME, "our wheel is home again")
	guard.position = Vector3(VoxelWorld.SX * 0.5, 30, 3)
	m.step(DT)
	check(m.scores[0] == 1 and int(blue.stats.get("captures", 0)) == 1, "a capture (%d)" % m.scores[0])
	check(theirs.state == CaptureSystem.HOME and theirs.pos == CaptureSystem.home_spot(1) and not m.capture.carrying(blue), "their wheel is back on its own pedestal")
	check(not m.over, "not over at 1 of 2")
	# the second capture wins
	blue.position = Vector3(VoxelWorld.SX * 0.5, 30, VoxelWorld.SZ * 0.5)
	m.step(DT)
	m.capture.grab(theirs, blue)
	blue.position = m.spawn_point(0, 1)
	m.step(DT)
	check(m.over and m.winner == 0 and m.scores[0] == 2, "first to 2 wins")
	end(m)


func test_ctc_stalemate() -> void:
	## Both wheels held away from home for 45 s: both get the spotlight for
	## good, and carriers have no dash stamina.
	var m := ctc_match()
	flat_arena(m, ARENA, 8)
	var blue := arena_rat(m, 0, "digger")
	var red := arena_rat(m, 1, "digger", Vector3(0, 0, 6))
	m.step(DT)
	m.capture.grab(m.capture.wheels[1], blue)
	run(m, 2.0)
	check(m.capture.stalemate_t == 0.0, "one wheel out: no stalemate clock")
	m.capture.grab(m.capture.wheels[0], red)
	run(m, Config.CTC_STALEMATE - 1.0)
	check(not m.capture.spotlight and blue.stamina > 0.0, "not yet at 44 s")
	run(m, 1.5)
	check(m.capture.spotlight, "the spotlight is on after 45 s")
	check(blue.haul_tired and red.haul_tired and blue.stamina < Config.DASH_CARRY_COST and red.stamina < Config.DASH_CARRY_COST,
		"carriers can't dash (stamina %.1f / %.1f)" % [blue.stamina, red.stamina])
	m.capture.drop(blue)
	blue.position += Vector3(0, 0, -6)   # (walks off and leaves it)
	run(m, Config.CTC_RETURN_TIME + 1.0)
	check(m.capture.wheels[1].state == CaptureSystem.HOME and m.capture.spotlight, "the spotlight stays on for good")
	check(not blue.haul_tired, "a rat without a wheel is not tired")
	end(m)


func test_ctc_net_sync() -> void:
	## The wheels travel in the snapshot, and a carrier's own game learns its
	## haul speed from the private packet.
	var m := ctc_match()
	flat_arena(m, ARENA, 6)
	var blue := arena_rat(m, 0, "digger")
	var mate := arena_rat(m, 0, "digger", Vector3(1, 0, 0))
	m.step(DT)
	m.capture.grab(m.capture.wheels[1], blue)
	m.step(DT)
	var data := m.capture.snapshot()
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": CaptureSystem.MODE, "seed": 4242, "goal": 3}, false, true)
	for r in m.rats:
		var c := rep.spawn_rat(r.team, r.class_id, false, r.id)
		c.position = r.position
	rep.capture.apply(data)
	var rw: CaptureSystem.Wheel = rep.capture.wheels[1]
	check(rw.state == CaptureSystem.CARRIED and rw.carrier == blue.id and rw.paws == 2 and rw.helpers == [mate.id], "the replica sees the haul (x%d)" % rw.paws)
	check(rep.capture.carrying(rep.rat_by_id(blue.id)), "and who is carrying")
	check(rep.mode_name() == "capture_the_cheese", "the replica is in the mode too")
	var srv := NetServer.new()
	srv.m = m
	var priv: Dictionary = srv._private(blue)
	check(priv.has("hl") and is_equal_approx(float(priv["hl"][0]), 0.65), "the private packet carries the haul speed")
	srv.free()
	remove_child(rep)
	rep.free()
	end(m)


func test_ctc_bots_play() -> void:
	## Bots-only: offense takes the enemy wheel, escorts haul it home, and a
	## capture is scored.
	var m := ctc_match({"goal": 1, "seed": 7})
	for team in 2:
		m.spawn_rat(team, "digger", true)
		m.spawn_rat(team, "scout", true)
	var dt := 1.0 / 30.0
	var grabbed := -1.0
	var escorted := false
	while not m.over and m.time < 8.0 * 60.0:
		m.step(dt)
		for w in m.capture.wheels:
			if w.state == CaptureSystem.CARRIED:
				if grabbed < 0.0:
					grabbed = m.time
				if w.paws >= 2:
					escorted = true
	print("    ctc bots: over=%s winner=%d score=%d-%d first grab=%.0fs escorted=%s t=%.0fs" % [m.over, m.winner, m.scores[0], m.scores[1], grabbed, escorted, m.time])
	check(grabbed >= 0.0, "a bot took the enemy wheel")
	check(escorted, "teammates escorted a carrier (Team Haul)")
	check(m.over and m.scores[m.winner] == 1, "a bots-only match ends with a capture within 8 minutes")
	end(m)


func chalk_settle(cp: ChalkPaths, seconds := 8.0) -> float:
	## Step the chalk until its routes are up to date (or `seconds` pass);
	## returns the longest single step in ms (frame-time check).
	var worst := 0.0
	for i in int(seconds / DT):
		var t0 := Time.get_ticks_usec()
		cp.step(DT)
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		if i > 30 and not cp.pending():
			break
	return worst


func test_menagerie_chalk_paths() -> void:
	## Chalk pathing: by day, one route a nest to the vault, traced on the
	## machines' own flow field; redone (debounced) when blocks change; gold
	## over traps and pitfalls, red with a breach block when sealed; nothing
	## at night; cheap when nothing changes.
	var m := mm_match({"mm_day_len": 30.0})
	var a := m.spawn_rat(0, "builder", false)
	var mm := m.menagerie
	var cp := ChalkPaths.new(m)
	check(not cp.active and cp.routes.is_empty(), "before the first step: nothing")
	var worst := chalk_settle(cp)
	check(cp.active, "day: the chalk is active")
	check(cp.routes.size() == mm.nests.size() and mm.nests.size() > 0, "one route a nest (%d / %d)" % [cp.routes.size(), mm.nests.size()])
	var home := MapGenerator.base_center(0)
	var zone := MapGenerator.base_zone(0)
	for n: Vector3i in mm.nests:
		var r: ChalkPaths.Route = cp.routes.get(n)
		check(r != null and r.nest == n and r.cells.size() >= 2 and r.flags.size() == r.cells.size(), "nest %s has a flagged route" % n)
		if r == null or r.cells.is_empty():
			continue
		check((Vector3(r.cells[0]) - Vector3(n)).length() < 3.0, "the route starts at the nest")
		var last := r.cells[-1]
		check(not r.sealed, "an untouched map: no nest is sealed")
		check(zone.has_point(Vector3(last) + Vector3(0.5, 0.5, 0.5)) or (Vector3(last) - home).length() < 4.0, "...and ends on the vault platform (%s)" % last)
		var ok := true
		for i in range(1, r.cells.size()):
			var d := r.cells[i] - r.cells[i - 1]
			if absi(d.x) + absi(d.z) != 1 or d.y > 1 or d.y < -3:
				ok = false
			if not cp.field.standable(r.cells[i].x, r.cells[i].y, r.cells[i].z):
				ok = false
		check(ok, "every step is one the machines can take, onto standable floor (%d cells)" % r.cells.size())
	check(worst < 12.0, "no step took long while building (worst %.2f ms)" % worst)
	print("    chalk: worst step while building the day's routes %.2f ms" % worst)
	# idle: nothing to do
	var idle := 0
	for i in 60:
		cp.step(DT)
		idle += cp.work
	check(idle == 0 and not cp.pending(), "nothing changed: no work at all")
	# a block change is debounced: the routes are redone 0.4 s after the last one
	var v0 := cp.version
	var n0: Vector3i = mm.nests.keys()[0]
	var r0: ChalkPaths.Route = cp.routes[n0]
	var mid := r0.cells[r0.cells.size() / 2]
	m.world.set_block(mid, Blocks.STONE)   # (a block in the way, where a machine would stand)
	for i in 12:   # 0.2 s, more changes
		cp.step(DT)
		m.world.set_block(mid + Vector3i(0, 1 + i, 0), Blocks.STONE)
	check(cp.pending() and cp.version == v0, "0.2 s in, still waiting: the routes are the old ones")
	for i in 20:   # another 0.33 s
		cp.step(DT)
	check(cp.pending() and cp.version == v0, "changes kept coming until 0.2 s ago: still waiting")
	chalk_settle(cp)
	check(cp.version > v0, "quiet for 0.4 s: redone")
	var r1: ChalkPaths.Route = cp.routes[n0]
	check(not r1.cells.has(mid), "the new route goes round the block (%s)" % mid)
	# traps and pitfalls on the route turn gold (the machines don't avoid them)
	var r1_mid := r1.cells[r1.cells.size() / 2]
	m.world.set_block(r1_mid, Blocks.TRAP_BLUE)
	var r1_q := r1.cells[r1.cells.size() / 4]
	m.world.set_block(r1_q + Vector3i.DOWN, Blocks.PIT_BLUE)
	chalk_settle(cp)
	var r2: ChalkPaths.Route = cp.routes[n0]
	var ti := r2.cells.find(r1_mid)
	var pi := r2.cells.find(r1_q)
	check(ti >= 0 and (r2.flag(ti) & ChalkPaths.F_TRAP) != 0, "a trap on the route: the chalk crosses it, gold")
	check(pi >= 0 and (r2.flag(pi) & ChalkPaths.F_TRAP) != 0, "a pitfall under the route: walked over, gold")
	check(not r2.sealed, "...and the route is still open")
	# seal the colony in: a wall of the player's blocks all round the vault platform
	a.team = 0
	var wall: Array[Vector3i] = []
	var x0 := int(zone.position.x) - 2
	var x1 := int(zone.end.x) + 1
	var z0 := int(zone.position.z) - 2
	var z1 := int(zone.end.z) + 1
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			if x == x0 or x == x1 or z == z0 or z == z1:
				for y in range(MapGenerator.GROUND - 8, MapGenerator.GROUND + 6):
					var c := Vector3i(x, y, z)
					if m.world.get_cell(c) != Blocks.SPAWNER:
						m.world.set_block(c, Blocks.TEAM_BLUE)
						m.placed_team[c] = 0
						wall.append(c)
	chalk_settle(cp, 12.0)
	var sealed := 0
	var breaches_on_wall := 0
	for n: Vector3i in mm.nests:
		var r: ChalkPaths.Route = cp.routes.get(n)
		if r == null:
			continue
		if r.sealed:
			sealed += 1
			if wall.has(r.breach):
				breaches_on_wall += 1
			var red := 0
			for i in r.flags.size():
				if r.flag(i) & ChalkPaths.F_SEALED:
					red += 1
			check(red > 0, "a sealed route has red chalk (%d cells)" % red)
	check(sealed == cp.routes.size() and sealed > 0, "walled in: every route is sealed (%d / %d)" % [sealed, cp.routes.size()])
	check(breaches_on_wall == sealed, "every breach X sits on one of the colony's wall blocks (%d / %d)" % [breaches_on_wall, sealed])
	# dusk: the chalk goes; dawn: it is back
	mm._dusk()
	cp.step(DT)
	check(not cp.active and cp.routes.is_empty(), "night: no chalk")
	for i in 60:
		cp.step(DT)
	check(cp.work == 0, "...and nothing is computed by night")
	mm._dawn()
	chalk_settle(cp, 12.0)
	check(cp.active and cp.routes.size() == mm.nests.size(), "dawn: the routes are back (%d / %d)" % [cp.routes.size(), mm.nests.size()])
	# spamming blocks by day never spikes a frame: the field is sliced, one nest traced a step
	worst = 0.0
	var spot := Vector3(n0) + (home - Vector3(n0)) * 0.5
	for i in 240:
		var c := Vector3i(int(spot.x) + (i % 7) - 3, MapGenerator.GROUND + (i % 3), int(spot.z) + ((i / 7) % 7) - 3)
		if i % 2 == 0:
			m.world.set_block(c, Blocks.STONE)
		else:
			m.world.set_block(c, Blocks.AIR)
		var t0 := Time.get_ticks_usec()
		cp.step(DT)
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
	check(worst < 12.0, "spamming blocks: worst step %.2f ms" % worst)
	var spam_worst := worst
	worst = chalk_settle(cp, 12.0)
	check(worst < 12.0 and not cp.pending(), "...and it settles after (worst %.2f ms)" % worst)
	print("    chalk: worst step while spamming blocks %.2f ms, settling %.2f ms" % [spam_worst, worst])
	# the chalk is drawn depth-tested only: no see-through ghost pass, so a
	# route underground never shows on top of a mountain
	var cv := ChalkView.new(cp)
	add_child(cv)
	cv._rebuild()
	var cmesh := cv._mi.mesh
	check(cmesh != null and cmesh.get_surface_count() == 1, "the chalk is one mesh, one surface (no ghost copy)")
	var chalk_sh := load("res://assets/shaders/chalk.gdshader") as Shader
	check(chalk_sh != null and not chalk_sh.code.contains("depth_test_disabled") and not ResourceLoader.exists("res://assets/shaders/chalk_ghost.gdshader"),
		"the chalk shader is depth-tested and the ghost shader is gone")
	if cmesh != null:
		var mat := cmesh.surface_get_material(0) as ShaderMaterial
		check(mat != null and mat.shader == chalk_sh, "lines, drop arrows and red X's all use the depth-tested chalk")
	remove_child(cv)
	cv.free()
	cp.close()
	end(m)


func test_paperweight_trap() -> void:
	## A paperweight hangs under a ceiling block (its own team walks under it);
	## an enemy rat under it brings it down - up to 4 blocks - and is squished
	## flat: stunned 1.5 s, one cheese dropped; it rests, then winds back up
	## over 10 s. In the Menagerie a machine under it takes a hit and is
	## stunned. Snapshots carry the moving weights.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var a := arena_rat(m, 0, "builder")
	var cell := ARENA + Vector3i(0, 4, 0)             # the hanging cell, under a ceiling block
	m.world.set_block(cell + Vector3i.UP, Blocks.STONE)
	a.gadgets["paperweight"] = 2
	a.position = Vector3(ARENA) + Vector3(0.5, 0, 2.5)
	check(m.try_place_gadget(a, ARENA + Vector3i(2, 0, 0), "paperweight") != "", "no ceiling: nowhere to hang it")
	check(m.try_place_gadget(a, cell, "paperweight") == "" and m.world.get_cell(cell) == Blocks.PAPERWEIGHT_BLUE, "hung under the ceiling, in team colours")
	check(m.paperweights.list.has(cell) and int(a.gadgets["paperweight"]) == 1, "registered; one left in the pocket")
	var w: PaperweightSystem.Weight = m.paperweights.list[cell]
	check(w.owner == a.id and w.team == 0 and w.state == PaperweightSystem.ARMED, "it knows who hung it, and waits")
	check(not Blocks.SOLID[Blocks.PAPERWEIGHT_BLUE] and m.hits_for(a, cell, Blocks.PAPERWEIGHT_BLUE) == Config.TRAP_HITS_OWN,
		"nobody collides with the hanging cell; a placed trap to dig")
	# its own team underneath: nothing
	a.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	run(m, 0.5)
	check(w.state == PaperweightSystem.ARMED and a.stun <= 0.0, "a teammate under it: it stays up")
	# an enemy carrying cheese walks under
	var e := arena_rat(m, 1, "scout", Vector3(0, 0, -3))
	e.carried = 1
	e.wish = Vector3(0, 0, 1)
	var dropped := false
	var squished_at := -1.0
	for i in int(2.0 / DT):
		e.wish = Vector3(0, 0, 1) if e.stun <= 0.0 else Vector3.ZERO
		m.step(DT)
		if e.stun > 0.0 and squished_at < 0.0:
			squished_at = i * DT
		if e.carried == 0:
			dropped = true
	check(squished_at >= 0.0, "an enemy under it brings it down and is squished (at %.2f s)" % squished_at)
	check(dropped and e.carried == 0, "...and drops a cheese")
	e.position = Vector3(ARENA) + Vector3(0.5, 0, 4.5)   # (it limps off; a stunned rat's wish is cleared, so move it by hand)
	check(w.fall_to >= 3.5 and w.fall_to <= 4.0, "it fell to the floor, 4 blocks down (%.1f)" % w.fall_to)
	check(w.state == PaperweightSystem.REST or w.state == PaperweightSystem.WIND, "it lies on the floor, or is winding up (%d)" % w.state)
	run(m, Config.PAPERWEIGHT_REST + 0.2)
	check(w.state == PaperweightSystem.WIND and w.drop > 3.0, "after a brief rest it winds back up (drop %.2f)" % w.drop)
	var mid_drop := w.drop
	run(m, 5.0)
	check(w.state == PaperweightSystem.WIND and w.drop < mid_drop and w.drop > 0.5, "half way up after 5 s (drop %.2f)" % w.drop)
	run(m, 5.5)
	check(w.state == PaperweightSystem.ARMED and w.drop == 0.0, "10 s later it is back at the ceiling, armed")
	# the snapshot carries only the moving ones
	e.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	e.stun = 0.0
	run(m, 0.3)
	var snap := m.paperweights.snapshot()
	check(w.state == PaperweightSystem.DROP or w.state == PaperweightSystem.REST, "again: a second enemy visit brings it down")
	check(snap.size() == 1 and snap[0][0] == cell, "the snapshot names the moving weight")
	var m2 := new_match()
	m2.replica = true
	m2.world.set_block(cell + Vector3i.UP, Blocks.STONE)
	m2.world.set_block(cell, Blocks.PAPERWEIGHT_BLUE)
	m2.paperweights.apply(snap)
	var w2: PaperweightSystem.Weight = m2.paperweights.list[cell]
	check(w2.state == w.state and absf(w2.drop - w.drop) < 0.02, "a replica takes the weight's state and drop from the snapshot")
	m2.paperweights.apply([])
	check(w2.state == PaperweightSystem.ARMED and w2.drop == 0.0, "...and an empty one means every weight is armed")
	end(m2)
	# dug up: gone
	m.world.set_block(cell, Blocks.AIR)
	check(not m.paperweights.list.has(cell), "dug up (or blown up): the trap is gone")
	end(m)
	# a machine under it in the Menagerie
	var mm_m := mm_match({"mm_day_len": 900.0})
	flat_arena(mm_m, ARENA, 6)
	var b := arena_rat(mm_m, 0, "builder")
	mm_m.world.set_block(cell + Vector3i.UP, Blocks.STONE)
	b.gadgets["paperweight"] = 1
	b.position = Vector3(ARENA) + Vector3(0.5, 0, 2.5)
	check(mm_m.try_place_gadget(b, cell, "paperweight") == "", "hung in the colony")
	b.position = Vector3(ARENA) + Vector3(4.5, 0, 0.5)
	var h := mm_m.menagerie.spawn("staplejaw", ARENA)   # (80 hp: it survives the 40 a weight does; a hound would not)
	h.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var hp0 := h.hp
	h.stun = 0.4          # (it pauses under the weight long enough for the drop; a squish stuns far longer)
	var max_stun := 0.0
	for i in int(1.5 / DT):
		mm_m.step(DT)
		max_stun = maxf(max_stun, h.stun)
	check(max_stun >= Config.PAPERWEIGHT_STUN - 0.1 and h.hp <= hp0 - Config.PAPERWEIGHT_DMG + 0.01,
		"a machine under it is squished: stunned %.1f s and hurt (%.0f -> %.0f)" % [max_stun, hp0, h.hp])
	check(h.last_by == b.id, "...and the kill would be the trapper's")
	# a frail machine dies under it
	run(mm_m, Config.PAPERWEIGHT_REST + Config.PAPERWEIGHT_WIND + 0.5)
	mm_m.menagerie._remove(h, false)
	var hound := mm_m.menagerie.spawn("hound", ARENA)
	hound.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	hound.stun = 0.4
	var kills0 := int(b.stats.get("machines", 0))
	run(mm_m, 1.0)
	check(not is_instance_valid(hound) or hound.hp <= 0.0, "a hound (40 hp) is flattened for good")
	check(int(b.stats.get("machines", 0)) == kills0 + 1, "...and the trapper gets the kill")
	end(mm_m)


func test_whiteout_canister() -> void:
	## A White-Out bottle is thrown like a grenade and bursts on the first
	## thing it hits: every cracked block and Team Gate in the 3x3x3 patch is
	## as new, a battered sentry gets 60 hp back. It is never placed.
	var m := mm_match({"mm_day_len": 900.0})
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "builder")
	r.gadgets["whiteout"] = 2
	var wall := ARENA + Vector3i(0, 0, -4)
	for dx in range(-1, 2):
		for dy in 3:
			m.world.set_block(wall + Vector3i(dx, dy, 0), Blocks.STONE)
	check(m.try_place_gadget(r, ARENA + Vector3i(1, 0, 0), "whiteout") != "", "a bottle is thrown, not placed")
	# crack the wall, a gate and a sentry
	var cracked: Array[Vector3i] = []
	for dx in range(-1, 2):
		var c := wall + Vector3i(dx, 1, 0)
		r.position = Vector3(c) + Vector3(0.5, -1.0, 2.0)
		m.damage_block(r, c, 1)
		cracked.append(c)
	check(cracked.all(func(c: Vector3i) -> bool: return m.world.damage.has(c)), "three stone blocks cracked")
	var far := wall + Vector3i(0, 0, -3)   # (out of the splash)
	m.world.set_block(far, Blocks.STONE)
	m.damage_block(r, far, 1)
	var gate := wall + Vector3i(-1, 0, 1)   # (just in front of the wall, left)
	m.world.set_block(gate, Blocks.GATE_BLUE)
	m.hit_gate(gate, 1)
	check(m.gate_damage.has(gate), "the gate is cracked")
	var sc := wall + Vector3i(1, 0, 1)      # (in front, right)
	m.world.set_block(sc, Blocks.SENTRY_SCRAP)
	var st: MenagerieSystem.Sentry = m.menagerie.sentries[sc]
	st.hp = 10.0
	# throw it at the wall
	r.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	r.yaw = 0.0
	var look := (Vector3(wall) + Vector3(0.5, 1.5, 0.5) - r.eye()).normalized()
	check(m.dynamite.try_throw(r, look, false, "whiteout") == "" and int(r.gadgets["whiteout"]) == 1, "thrown: one bottle left")
	var s := m.dynamite.sticks[-1]
	check(s.whiteout and not s.impulse, "a white-out bottle in the air")
	var burst := false
	for i in int(2.0 / DT):
		m.step(DT)
		if not m.dynamite.sticks.has(s):
			burst = true
			break
	check(burst, "it bursts on the wall")
	check(cracked.all(func(c: Vector3i) -> bool: return not m.world.damage.has(c)), "the cracked blocks round the splash are as new")
	check(m.world.damage.has(far), "a block outside the 3x3x3 patch is still cracked")
	check(not m.gate_damage.has(gate), "the gate is mended")
	check(is_equal_approx(st.hp, 10.0 + Config.WHITEOUT_SENTRY_REPAIR), "the sentry got %d hp back (%.0f)" % [int(Config.WHITEOUT_SENTRY_REPAIR), st.hp])
	check(int(r.stats.get("repairs", 0)) >= 5, "the repairs are counted (%d)" % int(r.stats.get("repairs", 0)))
	# the wire: a bottle is told apart from a grenade
	var packed := [s.uid, s.pos, s.vel, s.fuse, s.resting, s.impulse, s.stuck, s.whiteout]
	check(bool(packed[7]), "the snapshot carries the bottle flag")
	end(m)


func test_crumple_overlay() -> void:
	## Damaged blocks wear a crumpled-paper overlay (CrumpleView): one
	## instance per damaged cell, its depth the damage ratio, cleared when
	## the block changes or a White-Out splash repairs it.
	var m := new_match()
	flat_arena(m, ARENA, 4)
	var view := CrumpleView.new(m)
	add_child(view)
	var c := ARENA + Vector3i(0, -1, 0)
	view.set_ratio(c, 0.5)
	view.set_ratio(c + Vector3i(1, 0, 0), 0.9)
	view.rebuild()
	check(view.cells.size() == 2 and view.multimesh.visible_instance_count == 2 and view.visible, "two damaged cells, two crumpled skins")
	check(view.multimesh.use_custom_data and is_equal_approx(float(view.cells[c]), 0.5), "each skin carries its cell's damage ratio")
	var seeds_ok := true
	for i in view.multimesh.visible_instance_count:
		var cd := view.multimesh.get_instance_custom_data(i)
		seeds_ok = seeds_ok and cd.g >= 0.0 and cd.g <= 1.0
	check(seeds_ok, "and a seed between 0 and 1 (large seeds streak the pattern)")
	var w0 := view.writes
	view.set_ratio(c, 0.75)
	check(view.cells.size() == 2 and is_equal_approx(float(view.cells[c]), 0.75) and view.writes == w0 + 1,
		"more damage deepens the folds, no new skin: one write, not a rebuild")
	# a TNT blast's worth of damaged cells, then one more hit: only that cell is written
	var blast: Array[Vector3i] = []
	for i in 80:
		blast.append(ARENA + Vector3i(-4 + i % 9, -3 - i / 27, -4 + (i / 9) % 3))
		view.set_ratio(blast[-1], 0.3)
	check(view.multimesh.visible_instance_count == 82 and view.multimesh.instance_count >= 82, "the overlay grows to fit a blast (%d slots)" % view.multimesh.instance_count)
	w0 = view.writes
	view.set_ratio(blast[40], 0.6)
	check(view.writes == w0 + 1, "a hit after a blast writes one slot, not %d" % view.cells.size())
	w0 = view.writes
	view.erase(blast[10])
	check(view.writes <= w0 + 1 and view.multimesh.visible_instance_count == 81, "clearing one cell moves the last into its slot (swap-remove)")
	var slots_ok := true
	for i in view._order.size():
		slots_ok = slots_ok and int(view._slot[view._order[i]]) == i and view.cells.has(view._order[i])
	check(slots_ok and view._order.size() == view.cells.size(), "every damaged cell still owns exactly one slot")
	for b in blast:
		view.erase(b)
	check(view.cells.size() == 2 and view.multimesh.visible_instance_count == 2, "and the blast's cells clear cleanly")
	var whole := view.cell_box(c)
	check(whole.position == Vector3.ZERO and whole.size == Vector3.ONE, "a plain block's skin covers the whole block")
	var carved := c + Vector3i(1, 0, 0)
	for y in Blocks.MICRO:
		for z in Blocks.MICRO:
			for x in range(4, Blocks.MICRO):
				m.world.set_micro(carved, Vector3i(x, y, z), false)
	var cb := view.cell_box(carved)
	check(is_equal_approx(cb.size.x, 4.0 / 7.0) and is_equal_approx(cb.size.y, 1.0) and cb.position.x == 0.0,
		"a carved block's skin hugs what's left of it (%s)" % str(cb))
	check(view.cells.has(carved), "carving a crumpled block keeps (and refits) its skin")
	var sh := load("res://assets/shaders/crumple.gdshader") as Shader
	check(sh != null and sh.code.contains("onorm = NORMAL") and not sh.code.contains("TIME"),
		"the crumple pattern is pinned to the block's own faces and never animates")
	var sheets := (view.material_override as ShaderMaterial).get_shader_parameter("sheets") as Texture2D
	check(sheets != null and sheets.get_width() == 256 and sh.code.contains("blend_mix") and not sh.code.contains("blend_mul") and sh.code.contains("ALPHA") and sh.code.contains("dot(st, w)"),
		"the skin shades the block with the four crumpled-paper sheets (256 px, packed R..A, picked by damage)")
	m.world.set_block(c, Blocks.AIR)
	view.rebuild()
	check(view.cells.size() == 1 and not view.cells.has(c), "the block broke: its skin is gone")
	view.clear_around(c)
	view.rebuild()
	check(view.cells.is_empty() and not view.visible, "a White-Out splash clears the patch")
	# the effect path: the "hit" effect feeds it through MatchView
	var mv := MatchView.new()
	mv.m = m
	add_child(mv)
	var r := arena_rat(m, 0, "digger")
	var d := ARENA + Vector3i(2, -1, 0)
	r.position = Vector3(d) + Vector3(0.5, 1.0, 1.5)
	m.damage_block(r, d, 1)
	check(mv.crumple.cells.has(d), "a dig hit crumples the block in the view")
	remove_child(mv)
	mv.free()
	remove_child(view)
	view.free()
	end(m)


func test_stapler_sentry() -> void:
	## The Stapler Sentry (Menagerie): staples pin lightweight machines to
	## the spot for 1.5 s (stunned, a staple drawn over them) and hurt them a
	## little; heavy machines only take the hit. The wrench upgrades it like
	## the others; the pin travels in snapshots.
	var m := mm_match({"mm_day_len": 900.0})
	var mm := m.menagerie
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "builder")
	var cell := ARENA + Vector3i(0, 0, -3)
	r.gadgets["stapler_sentry"] = 1
	r.position = Vector3(cell) + Vector3(0.5, 0, 2.2)
	check(m.try_place_gadget(r, cell, "stapler_sentry") == "" and m.world.get_cell(cell) == Blocks.SENTRY_STAPLER, "placed from the Gizmos pocket")
	check(mm.sentries.has(cell) and mm.sentries[cell].kind == "stapler" and mm.sentries[cell].owner == r.id, "registered as a stapler, the placer's")
	var s: MenagerieSystem.Sentry = mm.sentries[cell]
	var h := mm.spawn("hound", ARENA)
	h.position = Vector3(cell) + Vector3(4.5, 0, 0.5)
	var hp0 := h.hp
	var pinned_at := -1.0
	for i in int(2.0 / DT):
		h.wish = Vector3(1, 0, 0)
		mm.step(DT)
		if h.pinned > 0.0 and pinned_at < 0.0:
			pinned_at = i * DT
			break
	check(pinned_at >= 0.0 and h.stun > 0.0 and h.pinned <= 1.5, "a Hound in range is stapled to the spot (at %.2f s, %.2f s left)" % [pinned_at, h.pinned])
	check(h.hp < hp0, "...and hurt a little (%.0f -> %.0f)" % [hp0, h.hp])
	var at := h.position
	for i in int(1.0 / DT):
		h.wish = Vector3(1, 0, 0)
		mm.step(DT)
	check(h.position.distance_to(at) < 0.3, "pinned: it goes nowhere for the time")
	check(h.is_light() and not mm.spawn("rhino", ARENA).is_light(), "Hounds are light, a Rhino is not")
	var snap := mm.snapshot()
	var entry: Array = snap["a"][0]
	check(entry.size() > 10 and float(entry[10]) >= 0.0, "the snapshot carries the pin")
	for a: Automaton in mm.autos.duplicate():
		mm._remove(a, false)
	var rh := mm.spawn("rhino", ARENA)
	rh.position = Vector3(cell) + Vector3(4.5, 0, 0.5)
	hp0 = rh.hp
	s.cd = 0.0
	for i in int(2.0 / DT):
		rh.wish = Vector3.ZERO
		mm.step(DT)
	check(rh.hp < hp0 and rh.pinned <= 0.0, "a Rhino is hit but never pinned")
	mm._remove(rh, false)
	# the wrench: repair and upgrade
	s.hp = 40.0
	r.scrap = 5
	mm.tool_cd[r.id] = 0.0
	var look := (Vector3(cell) + Vector3(0.5, 0.5, 0.5) - r.eye()).normalized()
	check(mm.use_wrench(r, look, true) == "" and s.hp == 40.0 + Config.MM_REPAIR and r.scrap == 4, "the wrench repairs it (1 scrap)")
	s.hp = Config.MM_SENTRY_HP
	m.team_bank[0]["scrap"] = 300
	mm.tool_cd[r.id] = 0.0
	check(mm.use_wrench(r, look, true) == "" and s.tier == 2, "...and upgrades it to twin staples")
	check(int(MenagerieSystem.STAPLE_TIERS[1]["targets"]) == 2 and int(MenagerieSystem.STAPLE_TIERS[2]["targets"]) == 3
		and float(MenagerieSystem.STAPLE_TIERS[2]["pin"]) == 2.0, "tier 2 staples two machines, tier 3 three for 2 s")
	# twin staples: two hounds pinned at once
	var h1 := mm.spawn("hound", ARENA)
	var h2 := mm.spawn("hound", ARENA)
	h1.position = Vector3(cell) + Vector3(3.5, 0, 0.5)
	h2.position = Vector3(cell) + Vector3(-3.5, 0, 0.5)
	s.cd = 0.0
	for i in int(0.5 / DT):
		h1.wish = Vector3.ZERO
		h2.wish = Vector3.ZERO
		mm.step(DT)
	check(h1.pinned > 0.0 and h2.pinned > 0.0, "twin staples pin two machines at once")
	check(ClassDefs.shop_item("stapler_sentry").get("menagerie", false) and ClassDefs.category("stapler_sentry") == "gizmos", "sold in the Menagerie workshop, under Gizmos")
	end(m)


func test_magnet_gear() -> void:
	## The Magnet (gear): press it and every loose scrap and dropped cheese
	## within 6 blocks flies to you (and is picked up on arrival); machines
	## near you are tugged toward you; then it recharges for 5 s.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "scout")
	r.gear = "magnet"
	check(ClassDefs.GEAR.has("magnet") and ClassDefs.shop_item("magnet")["kind"] == "gear" and PlayerController.pocket_of("magnet") < 0,
		"the Magnet is gear: no pocket")
	var cheese := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(4.5, 0.5, 0.5), Vector3.ZERO)
	var scrap := m.spawn_pickup("scrap", Vector3(ARENA) + Vector3(0.5, 0.5, -4.5), Vector3.ZERO)
	scrap.mats = {"scrap": 3}
	var far := m.spawn_pickup("scrap", Vector3(ARENA) + Vector3(7.5, 0.5, 0.5), Vector3.ZERO)
	far.mats = {"scrap": 1}
	var far_at := far.pos
	var scrap0 := r.scrap
	run(m, 0.3)
	check(m.pickups.size() == 3 and r.carried == 0 and r.scrap == scrap0, "three things on the ground, out of reach")
	r.gear_pressed = true
	m.step(DT)
	check(r.magnet_t > 0.0 and r.gear_cd > Config.MAGNET_COOLDOWN, "a press starts the pull and the recharge")
	run(m, 1.2)
	check(r.carried == 1 and r.scrap == scrap0 + 3, "the cheese and the scrap flew to the rat and were picked up (%d cheese, +%d scrap)" % [r.carried, r.scrap - scrap0])
	check(m.pickups.size() == 1 and m.pickups[0] == far and far.pos.distance_to(far_at) < 0.5, "the scrap 7 blocks off never moved")
	r.gear_pressed = true
	m.step(DT)
	check(r.magnet_t == 0.0, "pressed again while recharging: nothing")
	# a machine is tugged toward the rat
	end(m)
	var mm_m := mm_match({"mm_day_len": 900.0})
	flat_arena(mm_m, ARENA, 8)
	var b := arena_rat(mm_m, 0, "scout")
	b.gear = "magnet"
	var h := mm_m.menagerie.spawn("hound", ARENA)
	h.position = Vector3(ARENA) + Vector3(4.5, 0, 0.5)
	h.vel = Vector3.ZERO
	b.gear_pressed = true
	mm_m.step(DT)
	check(h.vel.x < -3.0 and h.knock > 0.0, "a machine 4 blocks off is tugged toward the rat, off balance (vx %.1f)" % h.vel.x)
	var boss := mm_m.menagerie.spawn("iron_tom", ARENA, true)
	boss.position = Vector3(ARENA) + Vector3(-4.5, 0, 0.5)
	boss.vel = Vector3.ZERO
	b.gear_cd = 0.0
	b.gear_pressed = true
	mm_m.step(DT)
	check(boss.vel.x > 1.0 and boss.vel.x < 5.0, "a boss is tugged half as hard (vx %.1f)" % boss.vel.x)
	end(mm_m)


func test_ground_slam_splash() -> void:
	## Ground Slam in the Menagerie: the landing hurts and shoves machines
	## round the rat (full damage at the centre, half at the rim); machines
	## farther away are untouched, and a double jump alone splashes nothing.
	var m := mm_match()
	var mm := m.menagerie
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "digger")
	r.mm_grace = 0.0
	run(m, 0.4)
	var near := mm.spawn("hound", ARENA)
	near.position = r.position + Vector3(1.5, 0, 0)
	var far := mm.spawn("hound", ARENA)
	far.position = r.position + Vector3(0, 0, -6)
	var hp0 := [near.hp, far.hp]
	var x0 := near.position.x
	m.ground_pound(r, Vector3i(floori(r.position.x), floori(r.position.y - 0.1), floori(r.position.z)))
	check(near.hp < hp0[0] and hp0[0] - near.hp >= Config.SLAM_DAMAGE * 0.5 - 0.01, "a slam hurts the machine beside you (%.0f -> %.0f)" % [hp0[0], near.hp])
	check(near.vel.x > 0.5, "and shoves it away (%.1f)" % near.vel.x)
	check(is_equal_approx(far.hp, hp0[1]), "a machine 6 blocks off is untouched")
	run(m, 0.3)
	check(near.position.x > x0, "it slides off from the landing")
	end(m)


func test_notification_cleanup() -> void:
	## The clutter cleanup: personal notes go to one rat, team-only markers
	## and toasts are filtered by the server, enemy pins stop at line of
	## sight, setup trap markers go at GO, the wheel hint is said once per
	## visit home, and the calm visuals never oscillate fast.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var a := arena_rat(m, 0, "digger")
	var b := arena_rat(m, 1, "digger", Vector3(4, 0, 0))
	var notes: Array = []
	m.notice.connect(func(id: int, text: String) -> void: notes.append([id, text]))
	m.tell(a, "hello")
	check(notes.size() == 1 and int(notes[0][0]) == a.id, "a personal note is for one rat")
	# the server keeps team-only markers out of the other team's snapshot
	var snap := {"mk": [{"team": 0, "text": "x"}, {"team": 1, "text": "y"}, {"team": -1, "text": "z"}]}
	var t0 := NetServer.team_only(snap, 0)
	check((t0["mk"] as Array).size() == 2 and (snap["mk"] as Array).size() == 3, "team 0 gets its own and everyone's markers, not team 1's")
	# Enemy Spotted follows only while someone on the team can see it
	m.markers.append({"pos": b.center(), "text": "Enemy Spotted!", "team": 0, "ttl": 9.0, "ping": "enemy", "owner": a.id, "follow": b.id})
	m.pings.step(DT)
	check(int(m.markers[-1]["follow"]) == b.id and m.pings.seen_by_team(b, 0), "in plain sight: the pin rides the enemy")
	for y in range(0, 4):
		for z in range(-3, 4):
			m.world.set_block(ARENA + Vector3i(2, y, z), Blocks.STONE)
	m.pings.step(DT)
	check(not m.pings.seen_by_team(b, 0) and int(m.markers[-1]["follow"]) == -1, "behind a wall: the pin stays where it was last seen")
	# no CAT! / METEOR! HUD markers
	m.meteors.next_in = 999.0
	m.meteors.launch(Vector3(ARENA) + Vector3(0.5, 0, 0.5))
	check(m.markers.filter(func(mk: Dictionary) -> bool: return String(mk["text"]) in ["CAT!", "METEOR!"]).is_empty(), "no hazard edge markers")
	end(m)
	# setup trap markers go with the wall
	var s := new_match({"mutators": ["setup_phase"]})
	s.markers.append({"pos": Vector3.ZERO, "text": "Trap!", "team": 0, "ttl": 9999.0, "cell": Vector3i.ZERO})
	s.setup_phase.finish()
	check(s.markers.filter(func(mk: Dictionary) -> bool: return String(mk["text"]) == "Trap!").is_empty(), "GO clears the scouts' Trap! markers")
	end(s)
	# Capture the Cheese: "your own wheel has to be home" once per visit
	var c := ctc_match()
	var said := [0]
	c.toast.connect(func(t: String, _team: int) -> void:
		if t.begins_with("Your own wheel has to be home"):
			said[0] += 1)
	var thief := c.spawn_rat(0, "digger", false)
	thief.position = CaptureSystem.home_spot(1) - Vector3(0, 1.3, 0)
	c.step(DT)
	check(c.capture.carrying(thief), "Blue hoisted Red's wheel")
	check(c.markers.filter(func(mk: Dictionary) -> bool: return String(mk["text"]) == "WHEEL TAKEN!").is_empty(), "no WHEEL TAKEN! marker")
	var own: CaptureSystem.Wheel = c.capture.wheels[0]
	own.state = CaptureSystem.LOOSE
	own.pos = Vector3(30, 40, 100)   # (well away from where the thief steps out: touching it would send it home)
	for i in 3:
		thief.position = MapGenerator.spawn_point(0)
		for k in 60:
			own.loose_t = 0.0
			c.step(DT)
		check(said[0] == i + 1, "visit %d home: told once (%d)" % [i + 1, said[0]])
		thief.position = Vector3(64, MapGenerator.GROUND + 1, 64)
		c.step(DT)
		check(c.capture.carrying(thief) and not c.in_base(thief, 0), "out of base, still carrying (%s, hinted %s)" % [str(c.capture.carrying(thief)), str(c.capture._hinted)])
	end(c)
	# calm visuals: the hit squash eases out and can't restart fast
	check(is_equal_approx(MenagerieView.hit_squash(0.0), 1.0) and MenagerieView.hit_squash(MenagerieView.HIT_SQUASH) == 0.0
		and MenagerieView.hit_squash(0.1) > MenagerieView.hit_squash(0.2), "a hit squash eases out smoothly")
	check(1.0 / MenagerieView.HIT_SQUASH_GAP <= 0.8, "a volley squashes a machine at most 0.8 times a second")
	check(MatchView.moon_icon_scale(40.0) / 40.0 < MatchView.moon_icon_scale(5.0) / 5.0 and MatchView.moon_icon_scale(40.0) > MatchView.moon_icon_scale(5.0),
		"the moon icon grows a little with distance but reads smaller far away")
	check(MatchView.moon_icon(true) != MatchView.moon_icon(false) and MatchView.moon_icon(true).get_width() == MatchView.MOON_ICON_PX, "two distinct moon icons")
	check(MatchView.FLOAT_RANGE <= 28.0, "floating words never show beyond 28 blocks")


func test_perf_levels() -> void:
	## The Graphics levels' budgets (docs/PERF_AUDIT.md): Potato's quarter
	## bursts, no trails, 0.75 3D scale, 85-block view with fog, no real
	## shadows, blob shadows, 2 chunk meshes a frame; the sound cooldown and
	## voice cap; the cheaper crumb loop, crystal re-sort and place queue.
	var was: Variant = Config.get_value("graphics")
	var scale_was: Variant = Config.get_value("render_scale")
	Config.set_value("render_scale", 1.0)
	for level: String in ["high", "lite", "medium"]:
		Config.set_value("graphics", level)
		check(Graphics.fx() == 1.0 and Graphics.trails() and Graphics.render_scale() == 1.0 and Graphics.far() > 300.0
			and not bool(Graphics.profile()["blobs"]), "%s: every burst bit, trails, full 3D resolution, the long view" % level)
	Config.set_value("graphics", "low")
	check(Graphics.fx_amount(40) == 10 and Graphics.fx_amount(2) == 1 and not Graphics.trails(), "Potato: a quarter of each burst, no trails")
	check(is_equal_approx(Graphics.render_scale(), 0.75), "Potato: 3D at 75%% (%.2f)" % Graphics.render_scale())
	Config.set_value("render_scale", 0.6)
	check(is_equal_approx(Graphics.render_scale(), 0.6), "a lower slider still wins")
	Config.set_value("render_scale", 1.0)
	check(Graphics.far() <= 85.0 and int(Graphics.profile()["remesh_place"]) <= 2, "Potato: an 85-block view, 2 chunk meshes a frame")
	var e := Environment.new()
	Graphics.apply_fog(e)
	check(e.fog_mode == Environment.FOG_MODE_DEPTH and e.fog_depth_end <= Graphics.far() and e.fog_depth_begin < e.fog_depth_end,
		"Potato: depth fog closes in before the far plane (%d-%d)" % [e.fog_depth_begin, e.fog_depth_end])
	var sun := DirectionalLight3D.new()
	Graphics.apply_sun(sun)
	check(not sun.shadow_enabled, "Potato: the sun casts no shadows at all")
	Config.set_value("graphics", "high")
	Graphics.apply_sun(sun)
	Graphics.apply_fog(e)
	check(sun.shadow_enabled and e.fog_mode == Environment.FOG_MODE_EXPONENTIAL, "and back on Papercraft, live")
	sun.free()
	# blob shadows: one MultiMesh, only on Potato, under each rat on the ground
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var r := arena_rat(m, 0, "digger")
	run(m, 0.5)
	var blobs := BlobShadows.new()
	blobs.m = m
	m.add_child(blobs)
	blobs._process(0.016)
	check(not blobs.visible and blobs.multimesh.visible_instance_count == 0, "no blob shadows on Papercraft")
	Config.set_value("graphics", "low")
	blobs.apply()
	blobs._process(0.016)
	check(blobs.visible and blobs.multimesh.visible_instance_count >= 1 and blobs.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Potato: a blob shadow under the rat (%d)" % blobs.multimesh.visible_instance_count)
	var under := blobs.placed[0]
	check(absf(under.x - r.position.x) < 0.01 and absf(under.y - (floorf(r.position.y + 0.05) + BlobShadows.LIFT)) < 0.05,
		"on the floor right under its feet (%s vs rat %s)" % [under, r.position])
	r.position.y += 10.0
	blobs._process(0.016)
	check(blobs.multimesh.visible_instance_count == 0, "and gone when it is far off the ground")
	Config.set_value("graphics", "high")
	blobs.apply()
	# sounds: one copy of the same sound per 50 ms, at most 3 at once
	var stream := AudioStreamWAV.new()
	var now := 100000
	Sfx._last_at.erase("perf_test")
	check(Sfx.allowed("perf_test", stream, now), "a new sound plays")
	Sfx._last_at["perf_test"] = now
	check(not Sfx.allowed("perf_test", stream, now + 20), "the same sound 20 ms later is dropped")
	check(Sfx.allowed("perf_test", stream, now + 60), "60 ms later it plays again")
	check(Sfx.COOLDOWN >= 0.04 and Sfx.COOLDOWN <= 0.06 and Sfx.VOICES >= 2 and Sfx.VOICES <= 3, "cooldown %.2f s, %d voices" % [Sfx.COOLDOWN, Sfx.VOICES])
	Sfx._last_at.erase("perf_test")
	# crumbs: the fade loop walks from the oldest and stops at the first fresh one
	var trail := CrumbTrail.new()
	add_child(trail)
	for i in 5:
		trail.add(Vector3(i, 40, 0))
	trail._process(Config.CRUMB_TIME + 0.1)
	check(trail.count() == 0 and trail._tail == 5, "old crumbs go, and the loop's start moves past them")
	trail.add(Vector3(0, 40, 0))
	trail._process(0.1)
	check(trail.count() == 1 and trail._tail == 5, "a fresh crumb stays")
	trail.queue_free()
	# crystal glow: ordinary digging doesn't force a re-sort every frame
	var glow := CrystalGlow.new()
	glow.m = m
	add_child(glow)
	glow._wait = 0.15
	glow._on_block_changed(Vector3i(ARENA) + Vector3i(2, 0, 2), Blocks.DIRT, Blocks.AIR)
	check(is_equal_approx(glow._wait, 0.15), "digging dirt leaves the light pool's timer alone")
	glow._on_block_changed(Vector3i(ARENA) + Vector3i(2, 0, 2), Blocks.AIR, Blocks.GLOW)
	check(glow._wait == 0.0 and glow.crystal_count() >= 1, "a new crystal re-picks the lights at once")
	for l in glow.get_children():
		if l is OmniLight3D:
			check(not (l as OmniLight3D).shadow_enabled and (l as OmniLight3D).distance_fade_enabled, "crystal lights: no shadows, distance fade")
			break
	glow.queue_free()
	# the place queue: finished meshes go in a few a frame, and a sync rebuild drops a queued older one
	var k := Vector3i(ARENA) / VoxelWorld.CHUNK
	m.world._place_queue = [[k, []], [k + Vector3i(1, 0, 0), []], [k + Vector3i(0, 0, 1), []]]
	m.world._drain_places(2)
	check(m.world._place_queue.size() == 1 and m.world.remesh_busy(), "2 a frame: one still waiting, so the world is still busy")
	m.world._place_queue = [[k, []]]
	m.world._rebuild_chunk(k)
	check(m.world._place_queue.is_empty(), "a chunk rebuilt now drops its older queued mesh")
	end(m)
	Config.set_value("graphics", was)
	Config.set_value("render_scale", scale_was)


func test_rats_drawn_between_ticks() -> void:
	## Physics runs at 60 Hz, the screen often faster: a rat moved by this
	## game's ticks is drawn between where the last two ticks left it, so it
	## glides instead of stepping (gameplay still uses position).
	var r := Rat.new()
	r.prev_pos = Vector3(0, 0, 0)
	r.position = Vector3(0.2, 0, 0)
	r.smooth_draw = true
	var d := r.draw_pos()
	check(d.x >= 0.0 and d.x <= 0.2 and is_zero_approx(d.y) and is_zero_approx(d.z), "a ticked rat is drawn between its last two ticks")
	r.position = Vector3(5, 0, 0)
	check(r.draw_pos() == r.position, "a jump of more than 3 blocks (respawn, teleporter) is drawn at once, not slid")
	r.position = Vector3(0.2, 0, 0)
	r.smooth_draw = false
	check(r.draw_pos() == r.position, "a rat moved by network packets is drawn where it is")
	r.smooth_draw = true
	Rat.interpolate = false
	check(r.draw_pos() == r.position, "smoothing can be switched off (to measure it)")
	Rat.interpolate = true
	r.free()
	var m := new_match()
	flat_arena(m, ARENA, 10)
	var a := arena_rat(m, 0, "digger", Vector3(-8, 0, 0))
	a.net_peer = 3   # (another computer's rat, on the server)
	run(m, 0.1)
	check(not a.smooth_draw, "on the server, a remote player's rat isn't smoothed (its packets move it)")
	var b := arena_rat(m, 0, "scout", Vector3(-4, 0, 0))
	b.wish = Vector3(1, 0, 0)
	run(m, 0.3)
	var before := b.position
	m._tick(1.0 / 60.0)
	check(b.smooth_draw and b.prev_pos == before and b.position != before, "each tick keeps where the last one left the rat")
	m.queue_free()


func test_rat_sheets_off_thread() -> void:
	## A rat sheet first needed mid-match is made on a worker thread (made on
	## the spot, it stalls a frame for 50-150 ms); the result is the same.
	RatSprite.clear_caches()
	RatSprite.build_async = false
	var sync_tex := RatSprite.sheet_texture("scout", 1, "front", "viking", "")
	var want := sync_tex.get_image().get_data()
	RatSprite.clear_caches()
	RatSprite.build_async = true
	var first := RatSprite.sheet_soon("scout", 1, "front", "viking", "")
	check(first == null, "the first ask returns at once with nothing (no stall)")
	check(RatSprite._frame("scout", 1, "idle", 0, "front", "viking", "", true) == null
		and not RatSprite._cache.has("scout:1:idle:0:front:viking:"), "a frame of a sheet still being made isn't cached as empty")
	var got: Texture2D = null
	var t0 := Time.get_ticks_msec()
	while got == null and Time.get_ticks_msec() - t0 < 10000:
		OS.delay_msec(5)
		got = RatSprite.sheet_soon("scout", 1, "front", "viking", "")
	check(got != null, "the worker finishes the sheet")
	check(got != null and got.get_image().get_data() == want, "and it's the same sheet as one made on the spot")
	check(RatSprite._frame("scout", 1, "idle", 0, "front", "viking", "", true) != null, "then its frames are there")
	# asking for it the old way while a worker is on it waits rather than making it twice
	RatSprite.clear_caches()
	RatSprite.sheet_soon("scout", 0, "side", "crown", "")
	check(RatSprite.sheet_texture("scout", 0, "side", "crown", "") != null and RatSprite._baking.is_empty(), "a sheet asked for on the spot while baking waits for the bake")
	RatSprite.build_async = false


func test_terrain_baked_neighbours() -> void:
	## The terrain shaders read nothing from the block grid: what a face needs to
	## know about its neighbours is baked into the mesh (no texture re-upload
	## when a block is dug - the old 0.12 s stutter).
	var w := VoxelWorld.new()
	for x in range(3, 6):
		w.set_raw(x, 3, 3, Blocks.STONE)        # a row of three stones
	w.set_raw(10, 3, 10, Blocks.WATER)         # a puddle walled on three sides, open to +x
	w.set_raw(9, 3, 10, Blocks.STONE)
	w.set_raw(10, 3, 9, Blocks.STONE)
	w.set_raw(10, 3, 11, Blocks.STONE)
	w.set_raw(10, 2, 10, Blocks.STONE)
	var edges := {}
	var bank := -1
	for surf: Array in ChunkMesher.build_arrays(w, Vector3i.ZERO):
		var v: PackedVector3Array = surf[0]
		if int(surf[3]) == -1:
			var uv2: PackedVector2Array = surf[5]
			for i in range(0, v.size(), 3):
				var lo := v[i].min(v[i + 1]).min(v[i + 2])
				var hi := v[i].max(v[i + 1]).max(v[i + 2])
				if is_equal_approx(lo.y, 4.0) and is_equal_approx(hi.y, 4.0) and is_equal_approx(lo.z, 3.0) and lo.x >= 3.0 and lo.x < 6.0:
					edges[int(lo.x)] = int(round(uv2[i].y))   # (a top face of one of the stones)
		elif int(surf[3]) == -2:
			var uv: PackedVector2Array = surf[2]
			for i in uv.size():
				if int(uv[i].x) == ChunkMesher.PAPER_WATER:
					bank = int(round(uv[i].y))
	# top face: bit 1 open to -x, 2 open to +x, 4 open to -z, 8 open to +z; UV2.y = dug + 2 x bits
	check(edges.get(3, -1) == 2 * (1 | 4 | 8), "the first stone's top knows its -x, -z and +z sides are open (%s)" % edges)
	check(edges.get(4, -1) == 2 * (4 | 8), "the middle one only its -z and +z sides (no line between the stones)")
	check(edges.get(5, -1) == 2 * (2 | 4 | 8), "the last its +x, -z and +z sides")
	check(bank == (2 | 4 | 8), "water knows its bank sides (-x, +z, -z), not the open +x (%d)" % bank)
	check(not ("_vox_now" in w) and not ("_vox_dirty" in w), "the world keeps no block-grid textures to upload")
	var sh: String = (load("res://assets/shaders/terrain.gdshader") as Shader).code
	var ws: String = (load("res://assets/shaders/paper_water.gdshader") as Shader).code
	check(not ("sampler2DArray" in sh) and not ("sampler2DArray" in ws), "neither shader samples a block grid")
	check(not ("STEPS" in sh), "the cut-cardboard corrugation is one parallax step, not a ray march")
	w.free()


func test_rat_cards_shared() -> void:
	## World rats are cut from one shared sheet per class; team colour, Paper
	## Stock and hat are applied by the card's shader (no sheet per team x hat).
	var m := new_match()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var a := arena_rat(m, 0, "scout")
	var b := arena_rat(m, 1, "scout")
	a.hat = "viking"
	b.hat = ""
	var sa := RatSprite.new()
	sa.rat = a
	a.add_child(sa)
	var sb := RatSprite.new()
	sb.rat = b
	b.add_child(sb)
	for r: Rat in [a, b]:
		r.yaw = PI / 2.0
	cam.global_position = a.position + Vector3(5, 1, 0)
	cam.look_at(a.position)
	sa._process(0.02)
	sb._process(0.02)
	check(sa.texture != null and sa.texture == sb.texture, "two scouts on different teams share one sheet")
	var mat_a: ShaderMaterial = sa.material_override
	var mat_b: ShaderMaterial = sb.material_override
	check(mat_a != null and mat_b != null and float(mat_a.get_shader_parameter("team_hue")) != float(mat_b.get_shader_parameter("team_hue")),
		"their team colour is a shader setting")
	var ra: Vector4 = mat_a.get_shader_parameter("hat_rect")
	var rb: Vector4 = mat_b.get_shader_parameter("hat_rect")
	check(ra.z > 0.0 and ra.w > 0.0 and ra.y >= 0.0 and ra.x + ra.z <= RatSprite.CELL, "the hat is a small layer drawn on the head (%s)" % ra)
	check(rb.z == 0.0, "no hat, no layer")
	var before := RatSprite._cards.size()
	a.hat = "crown"
	sa._process(0.02)
	check(RatSprite._cards.size() == before, "changing hat makes no new sheet")
	cam.queue_free()
	end(m)


func test_frame_recorder() -> void:
	## F4: frame times to a log file - hitches listed with what ran in them.
	var m := new_match()
	var rec := FrameRecorder.new()
	rec.m = m
	rec.settings = {"mode": "race", "seed": 4242}
	add_child(rec)
	rec.start()
	check(rec.recording and Prof.on, "recording turns the section timer on")
	for i in 130:
		OS.delay_msec(2)
		rec._process(0.002)
	m.fx.emit("break", Vector3.ZERO, null)
	Prof.frame["m.bots"] = 31000   # (as if the bots took 31 ms this frame)
	OS.delay_msec(45)
	rec._process(0.045)
	for i in 20:
		OS.delay_msec(2)
		rec._process(0.002)
	var path := rec.stop()
	check(not rec.recording and not Prof.on, "stopping turns it off")
	check(path != "" and FileAccess.file_exists(path), "and writes a log file (%s)" % path)
	var text := FileAccess.get_file_as_string(path)
	check("== Summary" in text and "graphics card" in text and "== Every second" in text, "with a summary, the computer's details and a line a second")
	check("hitches          1 " in text, "the one slow frame is counted as a hitch")
	var hitch := ""
	for line in text.split("\n"):
		if " ms  gpu " in line:
			hitch = line
	check("m.bots 31.0" in hitch and "break" in hitch, "listed with what ran in it and that frame's events (%s)" % hitch)
	check(rec.stop() == "", "stopping again does nothing")
	DirAccess.remove_absolute(path)
	rec.queue_free()
	m.queue_free()


func test_render_budget() -> void:
	## Keep-the-look, cut-the-cost (docs/PERF_AUDIT.md section 11): bursts in
	## one frame and cell merge and reuse a fixed ring of emitters; buried
	## chunks cast no sun shadow; terrain stops drawing at 165 blocks while
	## the camera still reaches the backdrop; the backdrop trees are batched.
	var view := MatchView.new()
	for i in 6:
		view._chip_mats.append(StandardMaterial3D.new())
	for i in 12:                                     # a TNT blast breaking a dozen blocks side by side
		view._burst_one(Vector3(20.2 + 0.1 * i, 30.5, 20.4), Color.SADDLE_BROWN, 14, 6.0, 1.0, 1)
	check(view._burst_pending.size() == 1, "a dozen bursts of one kind in one cell merge into one (%d)" % view._burst_pending.size())
	check(int(view._burst_pending.values()[0][3]) <= MatchView.BURST_MAX, "and the merged burst throws at most %d scraps" % MatchView.BURST_MAX)
	view._flush_bursts()
	for i in 40:                                     # forty far-apart bursts
		view._burst_one(Vector3(4.0 * i, 30.5, 8.0), Color.GRAY, 10, 6.0, 1.0, 0)
	view._flush_bursts()
	check(view._burst_pool.size() == MatchView.BURST_POOL, "forty bursts reuse a ring of %d emitters (%d made)" % [MatchView.BURST_POOL, view._burst_pool.size()])
	view.free()
	var m := new_match()
	var w := m.world
	var deep := Vector3i(2, 0, 2)                    # bedrock-deep under the middle of the map
	check(w.lidded(deep), "a buried chunk casts no sun shadow")
	check(not w.lidded(Vector3i(2, VoxelWorld.SY / VoxelWorld.CHUNK - 1, 2)), "the top chunk does")
	end(m)
	var keep: String = Config.get_value("graphics")
	Config.set_value("graphics", "high")
	check(Graphics.terrain_far() == 165.0 and Graphics.far() >= 178.0, "Papercraft: terrain to 165 blocks, the camera past the backdrop rings (%.0f / %.0f)" % [Graphics.terrain_far(), Graphics.far()])
	check(int(Graphics.profile()["shadow_map"]) == 2048 and float(Graphics.profile()["shadow_dist"]) == 48.0, "Papercraft sun shadows: 2048 map, 48 blocks")
	Config.set_value("graphics", keep)
	var back := PaperBackdrop.new()
	add_child(back)
	var batches := 0
	var sprites := 0
	for c in back.get_children():
		if c is MultiMeshInstance3D:
			batches += 1
		elif c is Sprite3D:
			sprites += 1
	check(batches <= 4 and sprites == 0, "the backdrop's %d trees draw in %d batches" % [PaperBackdrop.TREES, batches])
	back.queue_free()



func test_setup_cheese_and_scrap() -> void:
	## Game Setup's "Cheese in the ground" tick box and Starting scrap slider:
	## a Moon-Cheese-only game has no cheese blocks; every rat (bots too)
	## starts with the chosen scrap, in every mode.
	var m := new_match({"moon_cheese": true})
	check(m.world.cheese_cells.size() > 0 and m.map_cheese(), "by default the ground holds cheese (%d)" % m.world.cheese_cells.size())
	add_rats(m)
	check(m.rats.size() == 3 and m.rats.all(func(r: Rat) -> bool: return r.scrap == Config.START_SCRAP),
		"and every rat starts with %d scrap (%s)" % [Config.START_SCRAP, str(m.rats.map(func(r: Rat) -> int: return r.scrap))])
	end(m)
	m = new_match({"moon_cheese": true, "map_cheese": false, "start_scrap": 40})
	add_rats(m)
	check(m.world.cheese_cells.is_empty() and not m.map_cheese() and m.moon.on, "unticked: no cheese in the ground, Moon Cheese still falls")
	check(m.rats.all(func(r: Rat) -> bool: return r.scrap == 40), "everyone starts with the chosen 40 scrap, bots too")
	var late := m.spawn_rat(1, "digger", true)
	check(late.scrap == 40, "a rat that joins later too")
	# the bots carry on without ground cheese (nothing to dig for: they go for scrap)
	for i in 300:
		m.step(1.0 / 30.0)
	check(not m.over and m.world.cheese_cells.is_empty(), "bots play on in a Moon-Cheese-only race")
	end(m)
	m = new_match({"moon_cheese": false, "map_cheese": false})
	check(m.world.cheese_cells.size() > 0 and m.map_cheese(), "with Moon Cheese off too, the ground cheese stays (there has to be some cheese)")
	end(m)
	m = new_match({"mode": "scrap", "goal": 300, "moon_cheese": true, "map_cheese": false, "start_scrap": 0})
	add_rats(m)
	check(m.world.cheese_cells.is_empty() and m.rats.all(func(r: Rat) -> bool: return r.scrap == 0), "Scrap Race: no ground cheese, and 0 starting scrap works")
	end(m)
	m = mm_match()
	add_rats(m)
	check(m.rats.all(func(r: Rat) -> bool: return r.scrap == Config.MM_START_SCRAP), "the Menagerie still starts at %d by default" % Config.MM_START_SCRAP)
	end(m)
	m = mm_match({"start_scrap": 10})
	add_rats(m)
	check(m.rats.all(func(r: Rat) -> bool: return r.scrap == 10), "and at the chosen 10 when set (lower than usual)")
	end(m)
	m = new_match({"mode": CaptureSystem.MODE, "goal": 3, "start_scrap": 75})
	add_rats(m)
	check(m.rats.all(func(r: Rat) -> bool: return r.scrap == 75), "Capture the Cheese uses it too")
	end(m)
	check(Config.start_scrap_default("race") == Config.START_SCRAP and Config.start_scrap_default("menagerie") == Config.MM_START_SCRAP,
		"each mode's usual amount is where the slider starts")


func add_rats(m: Match) -> void:
	## A player and a bot on one team, a bot on the other (the Menagerie: all one colony).
	var other := 0 if m.menagerie.on else 1
	m.spawn_rat(0, "digger", false)
	m.spawn_rat(0, "scout", true)
	m.spawn_rat(other, "builder", true)


func test_hold_to_repeat() -> void:
	## Holding a mouse button (or trigger) keeps the item in hand working at
	## its own pace: placing blocks, chisel adds, the Pump Gun and the wrench.
	var m := new_match()
	add_rats(m)
	var me: Rat = m.rats[0]
	flat_arena(m, ARENA)
	me.position = Vector3(ARENA) + Vector3(0.5, 0.05, 0.5)
	me.mats["dirt"] = 20
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = me
	ctl.tool = PlayerController.Tool.DIG
	ctl.cat = "blocks"
	ctl.selected_mat = ClassDefs.MATS.find("dirt")
	check(ctl.hold_repeat_kind("place") == "place" and ctl.hold_repeat_kind("dig") == "",
		"holding right places blocks; holding left with blocks out does nothing extra (left already digs)")
	ctl.cat = "gadgets"
	check(ctl.hold_repeat_kind("place") == "", "gizmos stay one per click")
	ctl.cat = "blocks"
	ctl.tool = PlayerController.Tool.CHISEL
	check(ctl.hold_repeat_kind("place") == "chisel" and is_equal_approx(ctl.hold_repeat_every("chisel"), 1.0 / Config.CHISEL_RATE),
		"holding right with the chisel adds bits at the chisel's own rate")
	ctl.tool = PlayerController.Tool.DIG
	# hold right for 2 s, aiming at the floor two blocks ahead: one block now and then, never faster than the cooldown
	var was := int(me.mats["dirt"])
	var placed := 0
	var was_pad := Inputs.using_pad
	Inputs.using_pad = true
	Input.action_press("place")
	for i in 120:
		var cell := ARENA + Vector3i(2, -1 + placed, 0)
		ctl.aim = {"cell": cell, "normal": Vector3i(0, 1, 0)}
		ctl._hold_repeat(1.0 / 60.0)
		run(m, 1.0 / 60.0)
		placed = was - int(me.mats["dirt"])
	Input.action_release("place")
	ctl._hold_repeat(1.0 / 60.0)
	Inputs.using_pad = was_pad
	check(placed >= 6 and placed <= 9, "about one block every %.2f s after a short hold (%d placed in 2 s)" % [Config.HOLD_PLACE_EVERY, placed])
	check(m.world.get_cell(ARENA + Vector3i(2, 0, 0)) != Blocks.AIR, "and they really went in, one on top of the next")
	# a refusal stops the repeating until the button is let go
	me.mats["dirt"] = 0
	me.mats["stone"] = 0
	var said := []
	ctl.notice.connect(func(t: String) -> void: said.append(t))
	Inputs.using_pad = true
	Input.action_press("place")
	for i in 90:
		ctl.aim = {"cell": ARENA + Vector3i(-2, -1, 0), "normal": Vector3i(0, 1, 0)}
		ctl._hold_repeat(1.0 / 60.0)
	Input.action_release("place")
	ctl._hold_repeat(1.0 / 60.0)
	Inputs.using_pad = was_pad
	check(said.size() == 1, "out of dirt: said once, not again and again (%d)" % said.size())
	ctl.free()
	end(m)
	# the Pump Gun and the wrench repeat while left is held
	var mm := new_match({"mode": "menagerie"})
	add_rats(mm)
	var r: Rat = mm.rats[0]
	var c2 := PlayerController.new()
	c2.m = mm
	c2.rat = r
	c2.tool = PlayerController.Tool.DIG
	check(is_equal_approx(c2.hold_repeat_every("pump"), float(Config.MM_UP_PUMP_CD[0]) + 0.02),
		"holding left pumps the Pump Gun, a hair slower than its cooldown")
	r.upgrades["pump_speed"] = 3
	check(is_equal_approx(c2.hold_repeat_every("pump"), float(Config.MM_UP_PUMP_CD[3]) + 0.02), "faster with Pump Speed upgrades")
	check(is_equal_approx(c2.hold_repeat_every("fix"), Config.MM_WRENCH_CD + 0.02), "the wrench repeats at its own swing rate")
	c2.free()
	end(mm)


func test_showroom() -> void:
	## The Showroom: one of every block, gizmo, tool, gear piece, carved prop
	## and Menagerie machine, each where exhibits() says and again, turned
	## round, in the other team's half; what a map can't hold in blocks (the
	## siege machines, the teleporter pair) is registered; the labels and
	## models are built.
	var Show := preload("res://scripts/world/arenas/showroom.gd")
	var m := new_match({"arena": "showroom", "seed": 4242})
	var w := m.world
	var ex: Array = Show.exhibits()
	var shown := {}
	for e: Dictionary in ex:
		shown[str(e["id"])] = String(e["t"])
	var want: Array = []
	want.append_array(PlayerController.GIZMOS)
	want.append_array(PlayerController.TOOLS)
	want.append_array(["chisel", "pantograph", "paintbrush"])
	want.append_array(ClassDefs.GEAR.keys())
	want.append_array(MenagerieSystem.ROSTER.keys())
	want.append_array(MicroProps.SIGNATURE)
	want.append_array(MicroProps.CYBER)
	var missing: Array = want.filter(func(id: String) -> bool: return not shown.has(id) and id != "gate" and id != "teamblock" and id != "sandbox")
	check(missing.is_empty(), "every gizmo, tool, gear piece, carved prop and machine is on show (missing: %s)" % [missing])
	var bad: Array = []
	for e: Dictionary in ex:
		var c: Vector3i = e["at"]
		match String(e["t"]):
			"block":
				var id := int(e["id"])
				var cell := c if id == Blocks.WATER or id == Blocks.LAVA else c + Vector3i(0, 1, 0)
				if w.get_cell(cell) != id or w.get_cell(Show.turned_cell(cell)) != Blocks.rotate180(id):
					bad.append(e["name"])
			"gizmo":
				var block := int(Show.BLOCK_OF.get(e["id"], -1))
				var here := block < 0
				var there := block < 0
				for dy in range(0, 5):
					for dz in range(-1, 2):
						for dx in range(-1, 2):
							var cell := c + Vector3i(dx, dy, dz)
							here = here or w.get_cell(cell) == block
							there = there or w.get_cell(Show.turned_cell(cell)) == Blocks.rotate180(block)
				if not here or not there:
					bad.append(e["name"])
			"model", "gear", "mob":
				if Blocks.SOLID[w.get_cell(c)] != 1 or w.get_cell(c + Vector3i(0, 1, 0)) != Blocks.AIR:
					bad.append(e["name"])
			"prop":
				var size := MicroProps.size_of(String(e["id"]), 0)
				var some := false
				for dy in size.y:
					for dz in size.z:
						for dx in size.x:
							some = some or w.get_cell(c + Vector3i(dx, dy, dz)) != Blocks.AIR
				if not some:
					bad.append(e["name"])
	check(bad.is_empty(), "each exhibit stands where the list says, in both halves (%s)" % [bad])
	check(w.get_cell(Vector3i(Show.X0 + 11, MapGenerator.GROUND + 2, 22)) != Blocks.AIR and w.get_cell(Vector3i(Show.X0, MapGenerator.GROUND, 22)) != Blocks.AIR,
		"the paint wall is twelve colours wide and three high")
	# what the blocks alone can't say
	var teams := [0, 0]
	for cell: Vector3i in m.siege.machines:
		teams[(m.siege.machines[cell] as SiegeSystem.Machine).team] += 1
	check(teams == [3, 3], "a cannon, a crane and a bulldozer for each team (%s)" % [teams])
	var fixed: Dictionary = Show.fixtures()
	var pad: Dictionary = (fixed["teleporters"] as Array)[0]
	check(m.tele_owner.has(pad["in"]) and m.tele_owner.has(pad["out"]) and m.tele_owner.size() == 4, "both teleporter pairs are registered (%d pads)" % m.tele_owner.size())
	var r := m.spawn_rat(0, "scout", false)
	stand_on(m, r, pad["in"], Config.TELE_WAIT + 0.2 + Config.TELE_FOLD + Config.TELE_PRINT)
	check(r.position.distance_to(Vector3(pad["out"] as Vector3i) + Vector3(0.5, 0, 0.5)) < 2.0, "the teleporter exhibit works: in at the entrance, out at the exit (%s)" % [r.position])
	# the Clothesline: one live line a side, and a rat hooked on at the start post rides it to the far end
	var zteams: Array = []
	for line: ZiplineSystem.Line in m.zip.lines.values():
		zteams.append(line.team)
	zteams.sort()
	check(zteams == [0, 1], "a Clothesline pinned up for each team (%s)" % [zteams])
	var zl: Array = (fixed["lines"] as Array)[0]
	var zr := m.spawn_rat(0, "scout", false)
	zr.position = Vector3(zl[0] as Vector3i) + Vector3(-0.5, -1.0, 0.5)   # (on the boarding platform)
	zr.vel = Vector3.ZERO
	check(m.zip.start_near(zr) != null, "the boarding platform is within reach of the start pin")
	m.zip.try_board(zr)
	check(zr.zip >= 0, "Interact on the platform hooks a rat onto the line")
	var zt := 0.0
	while zr.zip >= 0 and zt < 8.0:
		m.step(0.05)
		zt += 0.05
	check(zr.zip < 0 and zr.position.distance_to(Vector3(zl[2] as Vector3i) + Vector3(0.5, 0, 0.5)) < 3.5, "and is let go at the end post (%s after %.1f s)" % [zr.position, zt])
	# the labels and the models that aren't blocks
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var view := MatchView.new()
	view.m = m
	view._showroom()
	var hall := view.get_node("Showroom")
	var labels := hall.find_children("*", "Label3D", true, false).size()
	var models := ex.filter(func(e: Dictionary) -> bool: return e["t"] in ["model", "gear", "mob"]).size()
	check(labels == ex.size() * 2, "a label over every exhibit on both sides (%d for %d)" % [labels, ex.size()])
	check(hall.get_child_count() == (ex.size() + models) * 2, "and a model for every tool, gear piece and machine (%d)" % (hall.get_child_count() - labels))
	view.free()
	var stray := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans
	check(stray == 0, "the hall is freed with its view: no stray nodes left behind (%d)" % stray)
	end(m)


func test_printer_teleporter() -> void:
	## The teleporter is a little office printer: a scanner entrance, a printer
	## exit, an LED each; a trip folds the rat's card in and prints it out;
	## cheese jams it.
	# the model fits its block, low enough to walk onto, in all four facings
	var fits := true
	for exit: bool in [false, true]:
		for f in 4:
			for bx: Array in PrinterModel.boxes(exit, f):
				var a: Vector3 = bx[0]
				var b: Vector3 = bx[1]
				fits = fits and a.x >= -0.001 and a.z >= -0.001 and b.x <= 1.001 and b.z <= 1.001 and a.y >= 0.0 and b.y <= 0.65 \
					and a.x <= b.x and a.y <= b.y and a.z <= b.z
	check(fits, "every printer part stays inside its block and below 0.65 high, turned any way")
	var faces := {}
	for x in 4:
		faces[PrinterModel.facing(Vector3i(x, 0, 0))] = true
	check(faces.size() >= 3, "printers in a row face different ways")
	check(PrinterModel.front(0).is_equal_approx(Vector3(0, 0, -1)) and PrinterModel.front(1).length() > 0.99, "a printer knows which way its tray faces")
	# a set placed, a trip, a jam
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var events: Array = []
	m.fx.connect(func(kind: String, _p: Vector3, d: Variant) -> void:
		if kind.begins_with("tele"):
			events.append([kind, d]))
	var eng := arena_rat(m, 0, "builder")
	var mate := arena_rat(m, 0, "scout", Vector3(0, 0, 3))
	eng.position = MapGenerator.spawn_point(0)
	run(m, 0.3)
	eng.scrap = 40
	m.try_buy(eng, "teleporter")
	m.set_equipped(eng, "teleporter")
	var a := ARENA + Vector3i(-3, 0, 0)
	var b := ARENA + Vector3i(5, 0, 5)
	eng.position = Vector3(ARENA) + Vector3(-4.5, 0, 0.5)
	run(m, 0.2)
	m.try_use_equipped(eng, {"cell": a + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false)
	eng.position = Vector3(b) + Vector3(-1.5, 0, 0.5)
	run(m, 0.2)
	m.try_use_equipped(eng, {"cell": b + Vector3i(0, -1, 0), "normal": Vector3i(0, 1, 0)}, Vector3(1, 0, 0), false)
	var view := TeleporterView.new()
	view.m = m
	add_child(view)
	view._process(0.2)
	check(view.led_state(a) == "ready" and view.led_state(b) == "exit", "a charged entrance's LED is cyan, the exit's warm (%s, %s)" % [view.led_state(a), view.led_state(b)])
	stand_on(m, mate, a, Config.TELE_WAIT + 0.1 + Config.TELE_FOLD + Config.TELE_PRINT)
	var go: Array = []
	var arrive: Array = []
	for e: Array in events:
		if e[0] == "tele_go":
			go = e[1]
		elif e[0] == "tele_arrive":
			arrive = e[1]
	check(go.size() == 3 and int(go[1]) == mate.id and go[2] == a and arrive.size() == 3 and arrive[2] == b,
		"the trip names the rat and both printers (%s / %s)" % [str(go), str(arrive)])
	view._process(0.2)
	check(view.led_state(a) == "idle", "the entrance's LED dims while it recharges")
	var sprite := RatSprite.new()
	sprite.rat = mate
	mate.add_child(sprite)
	sprite.texture = PlaceholderTexture2D.new()
	view.fold(a, sprite)
	view.print_out(b)
	check(view.busy() == 2 and sprite.folding(), "the card folds, a scan bar waits its turn, a sheet slides out (%d)" % view.busy())
	for i in int((Config.TELE_FOLD + 0.2) / (1.0 / 60.0)):
		view._process(1.0 / 60.0)
	check(view.busy() == 0, "all done once the fold is: nothing left behind")
	# the fold: a hop, the card turns into a sheet, three origami creases in
	# turn, gone into the slot
	var hop := RatSprite.fold_scale(Config.TELE_FOLD * 0.07)
	var gone := RatSprite.fold_scale(Config.TELE_FOLD)
	check(hop.y > 1.05 and gone.x < 0.1 and gone.y < 0.01 and gone.z < -0.2,
		"the card hops up, then slips down into the slot (%s %s)" % [hop, gone])
	check(RatSprite.fold_sheet(0.0) < 0.01 and RatSprite.fold_sheet(Config.TELE_FOLD * 0.14) > 0.99,
		"it turns into a printed sheet before the first crease")
	var a1 := RatSprite.fold_angles(Config.TELE_FOLD * 0.36)
	var a2 := RatSprite.fold_angles(Config.TELE_FOLD * 0.55)
	var a3 := RatSprite.fold_angles(Config.TELE_FOLD * 0.7)
	check(is_equal_approx(a1.x, PI) and a1.y < 0.01 and is_equal_approx(a2.y, PI) and a2.z < 0.01 and is_equal_approx(a3.z, PI),
		"three creases, one after another: top down, left over, bottom up (%s %s %s)" % [a1, a2, a3])
	var steps := 0
	var last := RatSprite.fold_angles(0.0)
	for i in 50:
		var f := RatSprite.fold_angles(Config.TELE_FOLD * i / 49.0)
		if f.x + f.y + f.z > last.x + last.y + last.z + 0.05:
			steps += 1
		last = f
	check(steps >= 12, "each flap swings over across many frames, not all at once (%d)" % steps)
	check(sprite.origami_lines().x > sprite.origami_lines().z, "the bottom crease is below the middle one")
	# the print-out: hidden in the tray, the packet hops up and opens in
	# reverse, the paper falls away, the rat springs past full size and settles
	var first := RatSprite.unfold_scale(0.0)
	var packet := RatSprite.unfold_angles(Config.TELE_PRINT * 0.33)
	var opened := RatSprite.unfold_angles(Config.TELE_PRINT * RatSprite.UNFOLD_OPEN)
	var mid := RatSprite.unfold_angles(Config.TELE_PRINT * 0.5)
	check(is_equal_approx(packet.x, PI) and is_equal_approx(packet.z, PI) and opened.length() < 0.01 and mid.z < 0.01 and mid.x > 3.0,
		"it comes out a folded packet and opens bottom first, top last (%s %s)" % [packet, mid])
	check(RatSprite.unfold_sheet(Config.TELE_PRINT * 0.5) > 0.99 and RatSprite.unfold_sheet(Config.TELE_PRINT * RatSprite.UNFOLD_OPEN) < 0.01,
		"the paper round the rat falls away once it is open")
	var biggest := 0.0
	var t := 0.0
	while t < Config.TELE_PRINT:
		biggest = maxf(biggest, RatSprite.unfold_scale(t).y)
		t += 1.0 / 60.0
	var end_s := RatSprite.unfold_scale(Config.TELE_PRINT)
	check(first.x < 0.01 and biggest > 1.08 and absf(end_s.x - 1.0) < 0.02 and absf(end_s.y - 1.0) < 0.02 and absf(end_s.z) < 0.01,
		"the rat comes out of the tray folded, springs past full size, and ends exactly full size (%.2f, %s)" % [biggest, end_s])
	# the sprite really folds a copy of the card
	sprite.fold()
	sprite._paper(Config.TELE_FOLD * 0.5, true)
	check(sprite._origami != null and sprite._origami.visible and sprite.scale.x < 0.01,
		"mid-fold the folding copy shows and the flat card hides")
	sprite._paper(Config.TELE_FOLD * 0.6, true)
	check(not sprite._origami.visible, "folded away: the copy goes too")
	sprite.unfold()
	sprite._paper(Config.TELE_PRINT * 0.5, true)
	check(sprite._origami.visible, "printing out: the packet opens")
	sprite._paper(Config.TELE_PRINT * 0.4, true)
	check(not sprite._origami.visible and sprite.scale.x > 0.5, "open: the flat card is back")
	# ...and the copy takes the hop and the slip into the slot with it
	var card_y := sprite.position.y
	sprite.fold()
	sprite._paper(Config.TELE_FOLD * 0.9, true)
	check(sprite._sink < -0.1 and absf(sprite._origami.global_position.y - sprite.global_position.y) < 0.01,
		"slipping into the slot, the folding copy sinks with the card (sink %.2f, copy %.2f off)" % [sprite._sink, sprite._origami.global_position.y - sprite.global_position.y])
	sprite.position.y = card_y
	sprite._paper(Config.TELE_FOLD * 0.2, true)
	sprite.unfold()
	sprite._paper(Config.TELE_PRINT + 0.1, true)
	sprite.position.y = card_y
	check(Config.TELE_FOLD + Config.TELE_PRINT >= 1.2, "a trip takes a little while (%.1f s)" % (Config.TELE_FOLD + Config.TELE_PRINT))
	# cheese jams the printer
	events.clear()
	mate.carried = 1
	m.tele_charge.clear()
	stand_on(m, mate, a, 0.5)
	var jam: Variant = null
	for e: Array in events:
		if e[0] == "tele_no":
			jam = e[1]
	check(jam is Array and String(jam[0]) == "jam" and int(jam[1]) == mate.id and mate.carried == 1, "cheese in the printer: a paper jam, and the cheese stays")
	view.jam(a)
	view._process(0.2)
	check(view.led_state(a) == "jam", "the LED goes red")
	for i in int((TeleporterView.JAM_TIME + 0.3) / 0.1):
		view._process(0.1)
	check(view.led_state(a) == "ready", "and calms back to cyan after a while")
	check(TeleporterView.JAM_HZ < 1.0, "the red pulse is slow (no strobe)")
	var warm := TeleporterView.warmup_models()
	check(warm.size() == 6, "its materials are warmed up while loading")
	for n: Node in warm:
		n.free()
	view.free()
	end(m)


func test_gizmo_juice_calm() -> void:
	## The juice keeps to docs/STYLE_GUIDE.md section 4: a spring's pop-up pad
	## stays on its spring (and only a floor spring has one), and laying belts
	## quickly never re-lights a belt cell more than once a second.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var mv := MatchView.new()
	mv.m = m
	add_child(mv)
	var j: GizmoJuice = mv.juice
	var sc := ARENA + Vector3i(2, 0, 0)
	m.world.set_block(sc, Blocks.SPRING)
	var shown := func() -> Array:
		var out: Array = []
		for e: Array in j._springs:
			if (e[0] as MeshInstance3D).visible:
				out.append(e[0])
		return out
	j.on_fx("spring", Vector3(sc) + Vector3(0.5, 1.0, 0.5), null)
	var lo := INF
	var hi := -INF
	var seen := 0
	for i in int(GizmoJuice.SPRING_TIME * 144.0) - 2:
		j._process(1.0 / 144.0)
		var pads: Array = shown.call()
		seen = maxi(seen, pads.size())
		for pad: MeshInstance3D in pads:
			lo = minf(lo, pad.position.y)
			hi = maxf(hi, pad.position.y)
	check(seen == 1 and lo > float(sc.y) + 0.92 - 0.12 and hi < float(sc.y) + 0.92 + 0.18,
		"the pad pops on its spring and stays there (%d shown, y %.2f to %.2f above the spring's floor)" % [seen, lo - sc.y, hi - sc.y])
	j._process(GizmoJuice.SPRING_TIME)
	check((shown.call() as Array).is_empty(), "and is put away after the pop")
	j.on_fx("spring", Vector3(ARENA) + Vector3(-3.5, 1.4, 0.5), null)   # (a wall spring, a wheel bounce: no floor spring here)
	j._process(0.05)
	check((shown.call() as Array).is_empty(), "a bounce with no floor spring under it shows no pad")
	# belts laid one after another, each feeding the line
	var line: Array = []
	for i in 6:
		line.append(ARENA + Vector3i(-2 + i, 0, 4))
	var lit := func(cell: Vector3i) -> int:
		var n := 0
		for r: Array in j._ripples:
			if Vector3i(r[0] as Vector3) == cell:
				n += 1
		return n
	j.on_fx("belt_snap", Vector3(line[2]), line.slice(2))
	check(lit.call(line[5]) == 1, "a snapped belt lights its line")
	var relit := 0
	for k in 2:
		j._process(Config.HOLD_PLACE_EVERY)
		j.on_fx("belt_snap", Vector3(line[1 - k]), line.slice(1 - k))
		relit = maxi(relit, lit.call(line[5]))
	check(relit <= 1 and lit.call(line[0]) == 1, "the next belts light themselves, not the whole line again (the far cell is lit %d times)" % relit)
	j._process(GizmoJuice.RIPPLE_GAP + 0.1)
	j.on_fx("belt_snap", Vector3(line[2]), line.slice(2))
	check(lit.call(line[5]) == 1, "a second later the line may ripple again")
	# urgency is size, never speed: a wind-up key's two-winged bow shows the same shape every half turn
	var fastest := 0.0
	for i in 41:
		fastest = maxf(fastest, WindKeyView.spin_speed(Config.WINDUP_FUSE * (1.0 - i / 40.0), Config.WINDUP_FUSE))
	check(fastest <= PI + 0.001 and WindKeyView.SPIN_MAX <= PI + 0.001, "a wind-up key never turns faster than half a turn a second (%.1f rad/s)" % fastest)
	check(is_equal_approx(WindKeyView.key_scale(Config.WINDUP_FUSE, Config.WINDUP_FUSE), 1.0) and WindKeyView.key_scale(0.0, Config.WINDUP_FUSE) >= 1.4,
		"it grows instead as the fuse runs down (to %.1fx)" % WindKeyView.key_scale(0.0, Config.WINDUP_FUSE))
	# the Team Stash heaps: found by a sweep one layer at a time, never one big scan
	var me := arena_rat(m, 0, "scout")
	mv.listener = me
	var stash := ARENA + Vector3i(3, 0, -3)
	m.world.set_block(stash, Blocks.STASH_BLUE)
	var most := 0
	for i in 40:
		j._stash_t = 0.0
		j._stash_fill(0.016)
		most = maxi(most, j.stash_looked)
	var layer := (GizmoJuice.STASH_SCAN * 2 + 1) * (GizmoJuice.STASH_SCAN * 2 + 1)
	check(most > 0 and most <= layer, "the stash sweep looks at one layer at a time (%d cells at most, a layer is %d)" % [most, layer])
	check(j._stash_cells.has(stash), "and still finds the stash beside you")
	m.world.set_block(stash, Blocks.AIR)
	for i in 40:
		j._stash_t = 0.0
		j._stash_fill(0.016)
	check(not j._stash_cells.has(stash), "a stash dug up loses its heap on the next sweep")
	# a clothesline far from the camera is not drawn
	var za := Vector3(10, 20, 10)
	var zb := Vector3(40, 20, 10)
	check(ZiplineView.in_view(za, zb, Vector3(25, 20, 30)) and ZiplineView.in_view(za, zb, Vector3(-20, 20, 10)), "a clothesline near the camera (anywhere along it) is drawn")
	check(not ZiplineView.in_view(za, zb, Vector3(25, 20, 10 + ZiplineView.DRAW_FAR + 5.0)) and not ZiplineView.in_view(za, zb, Vector3(-ZiplineView.DRAW_FAR - 5.0, 20, 10)),
		"one further than %d blocks away is not" % int(ZiplineView.DRAW_FAR))
	mv.free()
	end(m)


func test_gizmo_style() -> void:
	## The craft-drawer gizmos (docs/STYLE_GUIDE.md): every model stays in (or
	## on) its block, made of tagged craft parts; conveyors snap onto a line;
	## the juice maths (spring squash, Express scale) behave.
	for id: int in [Blocks.SPRING, Blocks.WALL_SPRING, Blocks.TNT, Blocks.HIGHWAY, Blocks.TRAP_BLUE, Blocks.TRAP_RED,
			Blocks.SQUEAK_BLUE, Blocks.SQUEAK_RED, Blocks.STICKY_BLUE, Blocks.STASH_RED, Blocks.SPAWNER]:
		var bxs := GizmoModels.boxes(id)
		var ok := GizmoModels.has(id) and bxs.size() >= 3
		for bx: Array in bxs:
			var a: Vector3 = bx[0]
			var b: Vector3 = bx[1]
			ok = ok and a.x <= b.x and a.y <= b.y and a.z <= b.z and a.x >= -0.06 and a.z >= -0.06 and b.x <= 1.06 and b.z <= 1.06 \
				and a.y >= 0.0 and b.y <= 1.3 and bx[2] is Color and bx[3] is int
		check(ok, "%s: a craft model of %d tagged parts, inside its block" % [Blocks.DEFS[id][0], bxs.size()])
	check(GizmoModels.accent(Blocks.TRAP_RED) != GizmoModels.accent(Blocks.TRAP_BLUE), "the team shows as an accent")
	check(not GizmoModels.has(Blocks.DIRT) and not GizmoModels.has(Blocks.LADDER), "terrain and ladders keep their own looks")
	# spring: dips first (anticipation), stretches up (pop), settles back to rest
	var dip := GizmoJuice.spring_squash(0.12)
	var pop := GizmoJuice.spring_squash(0.2)
	var rest := GizmoJuice.spring_squash(1.0)
	check(dip.x < 0.0 and dip.y < 1.0, "a spring's pad dips and squashes first")
	check(pop.x > 0.05 and pop.y > 1.1, "then it stretches up")
	check(absf(rest.x) < 0.03 and absf(rest.y - 1.0) < 0.06, "and wobbles back to rest")
	check(is_equal_approx(GizmoJuice.scale_pitch(1), 1.0) and is_equal_approx(GizmoJuice.scale_pitch(3), pow(2.0, 4.0 / 12.0))
		and GizmoJuice.scale_pitch(5) > GizmoJuice.scale_pitch(4) and GizmoJuice.scale_pitch(99) <= 2.6, "the Express marimba climbs a major scale")
	check(GizmoJuice.stash_level(0) == 0 and GizmoJuice.stash_level(1) == 1 and GizmoJuice.stash_level(GizmoJuice.STASH_MID) == 2
		and GizmoJuice.stash_level(GizmoJuice.STASH_FULL) == 3, "the Team Stash heap goes empty, LOW, MID, FULL")
	check(WindKeyView.key_scale(Config.WINDUP_FUSE, Config.WINDUP_FUSE) < WindKeyView.key_scale(5.0, Config.WINDUP_FUSE)
		and WindKeyView.key_scale(5.0, Config.WINDUP_FUSE) < WindKeyView.key_scale(0.0, Config.WINDUP_FUSE), "a Wind-up Decoy's key grows as its fuse runs down")
	# a bot rat wears the brass key in its back; a player does not
	var kr := Rat.new()
	kr.is_bot = true
	kr.yaw = 0.0
	var key := WindKeyView.new()
	key.follow = kr
	add_child(key)
	key._process(0.1)
	check(key.visible and key.position.z > 0.1 and absf(key.position.x) < 0.01, "a bot's key shows, in the middle of its back")
	kr.is_bot = false
	key._process(0.1)
	check(not key.visible, "a player has no key")
	key.queue_free()
	kr.free()
	# conveyors snap onto the line they are laid onto
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var a := ARENA
	m.world.set_block(a, Blocks.CONV_XP)
	m.world.set_block(a + Vector3i(1, 0, 0), Blocks.CONV_XP)
	var next := a + Vector3i(2, 0, 0)
	check(m.snap_conveyor(next, Vector3(-1, 0, 0)) == Vector3(1, 0, 0), "laid facing back into a belt, a conveyor carries on its way")
	check(m.snap_conveyor(next, Vector3(0, 0, 1)) == Vector3(0, 0, 1), "laid sideways it makes a clean turn")
	check(m.snap_conveyor(a - Vector3i(1, 0, 0), Vector3(1, 0, 0)) == Vector3(1, 0, 0), "laid behind a belt it feeds it")
	var lone := a + Vector3i(0, 0, 4)
	m.world.set_block(lone + Vector3i(1, 0, 0), Blocks.CONV_XN)
	check(m.snap_conveyor(lone, Vector3(1, 0, 0)) == Vector3(-1, 0, 0), "laid head-on into a belt's end, it runs the same way")
	m.world.set_block(next, Blocks.CONV_ZP)
	var line := m.belt_line(a)
	check(line.size() == 3 and line[0] == a and line[2] == next, "the line runs from the first belt through the turn")
	m.world.set_block(next, Blocks.CONV_XN)   # a loop back: the line stops rather than going round for ever
	check(m.belt_line(a).size() <= 3, "a belt line that loops back on itself ends")
	end(m)


# ------------------------------------------------------------------ the transport gizmos (RubeSystem)

func rube_fx(m: Match) -> Array:
	## Every effect the match emits from now on, by name.
	var seen: Array = []
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void:
		seen.append(kind))
	return seen


func rube_ledge(m: Match) -> Vector3i:
	## A pillar three blocks high in the middle of the arena, with a shelf
	## running back from its top (toward -X). Returns the cell on top of the
	## pillar: where a gizmo facing +X looks out over the drop.
	for dy in 3:
		m.world.set_block(ARENA + Vector3i(0, dy, 0), Blocks.STONE)
	for dx in range(-6, 0):
		m.world.set_block(ARENA + Vector3i(dx, 2, 0), Blocks.STONE)
	return ARENA + Vector3i(0, 3, 0)


func rube_place(m: Match, r: Rat, kind: String, on: Vector3i, edge: Vector3) -> String:
	## Place `kind` on top of the block `on`, aimed at the edge toward `edge`.
	r.gadgets[kind] = int(r.gadgets.get(kind, 0)) + 1
	r.equipped = kind
	return m.try_use_equipped(r, {"cell": on, "normal": Vector3i(0, 1, 0), "point": Vector3(on) + Vector3(0.5, 1.0, 0.5) + edge * 0.4},
		Vector3(0, -0.5, -1).normalized(), false, edge)


func test_desk_fan() -> void:
	## The Desk Fan: a stream of air 7 blocks long that solid ground cuts
	## short. It carries loose cheese along its middle line (across a gap, up a
	## shaft, into the next fan), pushes rats, and lifts or speeds up a Paper
	## Airplane. An Express gizmo; it starts a Moon Cheese's timer over.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout")
	var seen := rube_fx(m)
	check(ClassDefs.GADGETS.has("fan") and PlayerController.GIZMOS.has("fan") and not ClassDefs.shop_item("fan").is_empty(), "the Desk Fan is in the Workshop and the Gizmos pocket")
	check(Blocks.COUNT <= 256, "block ids still fit a byte (%d)" % Blocks.COUNT)
	# placing: toward the bright edge of a floor square; the middle of the square blows straight up; a wall face blows out from it
	var look := Vector3(0, -0.5, -1).normalized()
	var floor_cell := ARENA + Vector3i(0, -1, 2)
	var spot := floor_cell + Vector3i(0, 1, 0)
	for pair: Array in [[Vector3(1, 0, 0), Blocks.FAN_XP], [Vector3(-1, 0, 0), Blocks.FAN_XN], [Vector3(0, 0, 1), Blocks.FAN_ZP], [Vector3(0, 0, -1), Blocks.FAN_ZN]]:
		m.world.set_block(spot, Blocks.AIR)
		check(rube_place(m, r, "fan", floor_cell, pair[0]) == "" and m.world.get_cell(spot) == int(pair[1]), "a fan blows toward the chosen edge %s" % str(pair[0]))
		check(Vector3(Blocks.rube_dir(int(pair[1]))) == pair[0] and Vector3(Blocks.rube_dir(Blocks.rotate180(int(pair[1])))) == -(pair[0] as Vector3), "and its block knows that direction (and turns with the map)")
	m.world.set_block(spot, Blocks.AIR)
	r.gadgets["fan"] = 3
	check(m.try_use_equipped(r, {"cell": floor_cell, "normal": Vector3i(0, 1, 0), "point": Vector3(floor_cell) + Vector3(0.5, 1.0, 0.55)}, look, false, Vector3(1, 0, 0)) == ""
		and m.world.get_cell(spot) == Blocks.FAN_UP, "aimed at the middle of a floor square, it blows straight up")
	check(int(m.gizmo_team.get(spot, -1)) == 0 and m.rube.fans.has(spot), "it is its team's contraption, and the match knows it is there")
	m.world.set_block(spot, Blocks.AIR)
	check(not m.rube.fans.has(spot) and m.rube.winds.is_empty(), "dug up, its stream is gone")
	m.world.set_block(spot + Vector3i(-1, 0, 0), Blocks.STONE)
	check(m.try_use_equipped(r, {"cell": spot + Vector3i(-1, 0, 0), "normal": Vector3i(1, 0, 0)}, look, false, Vector3.ZERO) == ""
		and m.world.get_cell(spot) == Blocks.FAN_XP, "on a wall it blows out from the wall")
	m.world.set_block(spot, Blocks.AIR)
	m.world.set_block(spot + Vector3i(-1, 0, 0), Blocks.AIR)
	r.position = Vector3(ARENA) + Vector3(10.5, 0, 10.5)   # (out of the way)
	# the stream: 7 blocks of open air, cut short by solid ground
	var f := ARENA + Vector3i(-6, 2, 0)
	m.world.set_block(f + Vector3i(0, -1, 0), Blocks.STONE)
	m.world.set_block(f + Vector3i(0, -2, 0), Blocks.STONE)
	m.world.set_block(f, Blocks.FAN_XP)
	check(is_equal_approx(m.rube.reach(f), Config.FAN_LEN + 0.5), "in the open the stream reaches %d blocks (%.1f)" % [Config.FAN_LEN, m.rube.reach(f)])
	m.world.set_block(f + Vector3i(4, 0, 0), Blocks.STONE)
	run(m, 0.3)
	check(is_equal_approx(m.rube.reach(f), 3.5), "a block in the way cuts it short (%.1f)" % m.rube.reach(f))
	check(RubeSystem.wind_at(m.rube.winds, Vector3(f) + Vector3(2.5, 0.5, 0.5)) == Vector3(1, 0, 0)
		and RubeSystem.wind_at(m.rube.winds, Vector3(f) + Vector3(5.5, 0.5, 0.5)) == Vector3.ZERO, "there is wind before the block and none behind it")
	m.world.set_block(f + Vector3i(1, 0, 0), Blocks.STONE)
	run(m, 0.3)
	check(m.rube.reach(f) == 0.0, "boxed in, it moves no air at all")
	m.world.set_block(f + Vector3i(1, 0, 0), Blocks.AIR)
	m.world.set_block(f + Vector3i(4, 0, 0), Blocks.AIR)
	run(m, 0.3)
	check(is_equal_approx(m.rube.reach(f), Config.FAN_LEN + 0.5), "cleared, it reaches all the way again")
	# loose cheese: taken up to speed, drawn to the middle line, no falling in the stream (two and a half blocks up here)
	var c := m.spawn_pickup("cheese", Vector3(f) + Vector3(1.5, 0.5, 1.1), Vector3.ZERO)
	run(m, 0.5)
	check(absf(c.vel.x - Config.FAN_CARRY) < 0.5, "cheese in the stream is carried at a steady speed (%.1f)" % c.vel.x)
	check(absf(c.pos.y - (f.y + 0.5)) < 0.25 and absf(c.pos.z - (f.z + 0.5)) < 0.35, "it hovers along the middle of the stream (y %.2f, %.2f off line)" % [c.pos.y - f.y, c.pos.z - f.z - 0.5])
	check(c.express and c.express_n == 1 and seen.has("fan_boost"), "that is an Express gizmo touch, with the whoosh")
	run(m, 1.6)
	check(c.pos.x > f.x + 7.5 and c.pos.y < f.y, "past the end of the stream it flies on and falls (x +%.1f)" % (c.pos.x - f.x))
	check(c.express_n == 1, "one fan counts once however long the cheese is in it")
	m.pickups.erase(c)
	# Moon Cheese rides it too, and its untouched timer starts over
	var moon := m.spawn_pickup("moon_big", Vector3(f) + Vector3(1.5, 0.5, 0.5), Vector3.ZERO)
	moon.moon_idle = 3.0
	run(m, 0.2)
	check(moon.vel.x > 1.0 and (moon.moon_idle < 0.0 or moon.moon_idle > Config.MOON_IDLE - 1.0), "Moon Cheese is carried, and its 30 s timer starts over (%.1f)" % moon.moon_idle)
	m.pickups.erase(moon)
	# up a shaft, then into a second fan across the top
	var u := ARENA + Vector3i(6, 0, 5)
	m.world.set_block(u, Blocks.FAN_UP)
	var c2 := m.spawn_pickup("cheese", Vector3(u) + Vector3(0.5, 1.2, 0.5), Vector3.ZERO)
	run(m, 2.0)
	check(c2.pos.y > u.y + 3.5, "an upward fan lifts cheese up a shaft and holds it there (%.1f blocks up)" % (c2.pos.y - u.y))
	m.world.set_block(u + Vector3i(-1, 3, 0), Blocks.FAN_XP)
	c2.pos = Vector3(u) + Vector3(0.5, 1.2, 0.5)
	c2.vel = Vector3.ZERO
	run(m, 2.5)
	check(c2.pos.x > u.x + 4.0 and c2.express_n == 2, "a second fan across the shaft takes it from the first (x +%.1f, %d gizmos)" % [c2.pos.x - u.x, c2.express_n])
	m.pickups.erase(c2)
	m.world.set_block(u + Vector3i(-1, 3, 0), Blocks.AIR)
	# rats: a steady push along a level stream, on the ground and in the air
	var g := ARENA + Vector3i(-6, 0, -4)
	m.world.set_block(g, Blocks.FAN_XP)
	var a := arena_rat(m, 1, "scout", Vector3(-3, 0, -4))
	a.wish = Vector3.ZERO
	var x0 := a.position.x
	run(m, 1.0)
	check(a.position.x - x0 > 2.5, "a rat standing in the stream is pushed along it (%.1f blocks in a second)" % (a.position.x - x0))
	var b := arena_rat(m, 1, "scout", Vector3(8, 0, 8))
	b.wish = Vector3(-1, 0, 0)
	a.position = Vector3(ARENA) + Vector3(-1.5, 0, -3.5)
	a.vel = Vector3.ZERO
	a.wish = Vector3(-1, 0, 0)
	var ax := a.position.x
	var bx := b.position.x
	run(m, 0.8)
	var into := ax - a.position.x
	var free := bx - b.position.x
	check(free > 2.0 and into < free * 0.5, "walking into the wind is slow going (%.1f blocks against %.1f)" % [into, free])
	a.wish = Vector3.ZERO
	b.wish = Vector3.ZERO
	a.position = Vector3(ARENA) + Vector3(-3.5, 0.3, -3.5)
	a.vel = Vector3(0, 3, 0)
	a.on_floor = false
	var blown := 0.0
	for i in 12:
		m.step(DT)
		if not a.on_floor:
			blown = maxf(blown, a.vel.x)
	check(blown > 1.5, "a rat in the air is pushed too (%.1f)" % blown)
	# an upward stream: an open Paper Airplane rides it up; anyone else falls softly through it
	a.gear = "glider"
	a.glider_open = true
	a.position = Vector3(u) + Vector3(0.5, 2.0, 0.5)
	a.vel = Vector3(0, -1, 0)
	a.on_floor = false
	var ac := AntiCheat.new()
	ac.log_violations = false
	var clock := [100000]
	ac.reset(7, a, clock[0])
	var y0 := a.position.y
	var bad: Array = []
	for i in 24:
		m.step(DT)
		if i % 2 == 1:
			clock[0] += 33
			var v := ac.check_move(7, a, a.position, clock[0])
			if v != "":
				bad.append(v)
	check(a.position.y - y0 > 1.5 and a.vel.y > 4.0, "an open Paper Airplane rides an upward stream up (%.1f blocks, %.1f/s)" % [a.position.y - y0, a.vel.y])
	check(bad.is_empty(), "and the server's movement checks allow it (%s)" % str(bad))
	b.position = Vector3(u) + Vector3(0.5, 4.0, 0.5)
	b.vel = Vector3.ZERO
	b.on_floor = false
	a.gear = ""
	a.glider_open = false
	a.position = Vector3(ARENA) + Vector3(10.5, 4.0, -8.5)
	a.vel = Vector3.ZERO
	a.on_floor = false
	var by := b.position.y
	var ay := a.position.y
	run(m, 0.35)
	check(b.position.y > by and ay > a.position.y, "a rat without one is carried up it, as a cheese is (%.2f up; %.2f down outside it)" % [b.position.y - by, ay - a.position.y])
	b.wish = Vector3(1, 0, 0)
	run(m, 1.0)
	b.wish = Vector3.ZERO
	check(RubeSystem.wind_at(b.winds, b.center()) == Vector3.ZERO, "and steering sideways walks it out of the stream (%.1f off its middle)" % absf(b.position.x - u.x - 0.5))
	# a level stream speeds a glide up
	a.gear = "glider"
	a.glider_open = true
	a.yaw = -PI / 2.0   # (facing +X)
	a.position = Vector3(f) + Vector3(1.5, 0.45, 0.5)
	a.vel = Vector3(Config.GLIDER_SPEED, -1.0, 0)
	a.on_floor = false
	seen.clear()
	var fastest := 0.0
	for i in 18:
		m.step(DT)
		fastest = maxf(fastest, a.vel.x)
	check(fastest > Config.GLIDER_SPEED + 3.0 and fastest <= Config.FAN_GLIDE_MAX + 0.1, "a level stream blows a gliding rat along faster (%.1f against %.1f)" % [fastest, Config.GLIDER_SPEED])
	check(seen.count("fan_boost") == 1, "with one whoosh as it sails in (%d)" % seen.count("fan_boost"))
	# the model and the preview
	var boxes := GizmoModels.boxes(Blocks.FAN_XP)
	var inside := boxes.size() > 6 and GizmoModels.has(Blocks.FAN_UP) and GizmoModels.boxes(Blocks.FAN_ZN).size() == boxes.size()
	for bxs: Array in boxes + GizmoModels.boxes(Blocks.FAN_UP):
		var lo: Vector3 = bxs[0]
		var hi: Vector3 = bxs[1]
		inside = inside and minf(lo.x, minf(lo.y, lo.z)) >= -0.001 and maxf(hi.x, maxf(hi.y, hi.z)) <= 1.001
	check(inside, "the fan's model is built of craft boxes inside its block (%d)" % boxes.size())
	check(not ClassDefs.shop_item("fan").is_empty() and IconSheet.IDS.has("fan") and PawProps.KIND.has("fan"), "it has an icon and shows in the paw")
	end(m)


func test_scissor_grabber() -> void:
	## The Scissor Grabber: cheese that enters the two blocks in front of it -
	## however fast, wherever in the zone - is taken, stopped dead, folded back
	## over the base and set down on the block behind. Cheese only.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 3, 0))
	var seen := rube_fx(m)
	var g := rube_ledge(m)
	var rear := g + Vector3i(-1, 0, 0)
	check(ClassDefs.GADGETS.has("grabber") and PlayerController.GIZMOS.has("grabber") and not ClassDefs.shop_item("grabber").is_empty(), "the Scissor Grabber is in the Workshop and the Gizmos pocket")
	check(rube_place(m, r, "grabber", g + Vector3i(0, -1, 0), Vector3(1, 0, 0)) == "" and m.world.get_cell(g) == Blocks.GRAB_XP, "placed on a ledge, it faces out over the drop")
	check(m.rube.grabbers.has(g) and int(m.gizmo_team.get(g, -1)) == 0, "the match knows it, and whose it is")
	check(RubeSystem.drop_cell(m.world, g, Vector3i(1, 0, 0)) == rear, "it sets cheese down on the block behind it")
	var zone := RubeSystem.zone_box(g, Vector3i(1, 0, 0))
	check(zone.has_point(Vector3(g) + Vector3(2.5, 0.5, 0.5)) and not zone.has_point(Vector3(g) + Vector3(3.6, 0.5, 0.5)) and not zone.has_point(Vector3(g) + Vector3(-0.5, 0.5, 0.5)),
		"its sensor zone is the two blocks in front")
	r.position = Vector3(ARENA) + Vector3(10.5, 0, 10.5)
	# cheese shot up past it by a spring below, fast and off to one side
	var spring := ARENA + Vector3i(2, -1, 0)
	m.world.set_block(spring, Blocks.SPRING)
	m.gizmo_team[spring] = 0
	var c := m.spawn_pickup("cheese", Vector3(spring) + Vector3(0.2, 1.6, 0.25), Vector3(1.2, 0, 1.0))
	var speed_in := 0.0
	var caught_at := Vector3.ZERO
	for i in 60:
		var before := c.vel
		m.step(DT)
		if c.rig:
			speed_in = before.length()
			caught_at = c.pos
			break
	check(c.rig and speed_in > 5.0, "cheese flying up past it is caught, however fast (%.1f blocks/s)" % speed_in)
	check(absf(caught_at.z - (g.z + 0.5)) > 0.05 and caught_at.x > g.x + 1.0, "off the middle line too (%.2f to one side, %.1f out)" % [caught_at.z - g.z - 0.5, caught_at.x - g.x - 0.5])
	check(c.vel == Vector3.ZERO and seen.has("scissor_extend"), "its speed is gone the moment the claw has it")
	run(m, Config.CLAW_OUT + Config.CLAW_IN + 0.05)
	check(not c.rig and seen.has("scissor_clack") and seen.has("scissor_drop"), "the arm folds back and lets go")
	check(Vector3i(c.pos.floor()) == rear and Vector2(c.vel.x, c.vel.z).length() < 0.01 and absf(c.vel.y) < 1.5, "over the block behind it, with no sideways speed left (%s)" % str(c.pos - Vector3(g)))
	# a moment to re-arm, so one piece is never taken twice
	var hold := Vector3(g) + Vector3(2.0, 0.6, 0.5)
	var c2 := m.spawn_pickup("cheese", hold, Vector3.ZERO)
	run(m, 0.1)
	check(not c2.rig, "it needs a moment to arm again (%.1f s)" % Config.CLAW_COOLDOWN)
	check(Vector3i(c.pos.floor()) == rear, "the first piece stays where it was put")
	check(c.express and c.express_n == 2, "spring, then grabber: two Express gizmos (%d)" % c.express_n)
	m.pickups.erase(c)
	for i in int(Config.CLAW_COOLDOWN / DT) + 4:
		if not c2.rig:
			c2.pos = hold
			c2.vel = Vector3.ZERO
		m.step(DT)
	check(c2.rig, "then it takes the next piece")
	# broken while it holds cheese: the cheese falls free
	m.world.set_block(g, Blocks.AIR)
	check(not c2.rig and m.rube.grabbers.is_empty(), "broken mid-grab, it drops what it held")
	m.pickups.erase(c2)
	# onto a conveyor behind it: the hand-off of a vertical run to a level one
	m.world.set_block(g, Blocks.GRAB_XP)
	m.gizmo_team[g] = 0
	var belt := ClassDefs.gadget_block("conveyor", 0, Vector3(-1, 0, 0))
	for dx in range(-4, 0):
		m.world.set_block(g + Vector3i(dx, 0, 0), belt)
		m.gizmo_team[g + Vector3i(dx, 0, 0)] = 0
	var c3 := m.spawn_pickup("cheese", Vector3(spring) + Vector3(0.2, 1.6, 0.25), Vector3(1.2, 0, 1.0))
	run(m, 2.0)
	check(c3.pos.x < rear.x - 0.5 and c3.pos.y > g.y, "set down on a conveyor behind it, the cheese rides away (x %.1f)" % (c3.pos.x - g.x))
	check(c3.express_n == 3, "spring, grabber, belt: three gizmos (%d)" % c3.express_n)
	m.pickups.erase(c3)
	# Moon Cheese is cheese; its timer starts over
	run(m, Config.CLAW_COOLDOWN)
	var moon := m.spawn_pickup("moon", hold, Vector3.ZERO)
	moon.moon_idle = 3.0
	run(m, 0.1)
	check(moon.rig and (moon.moon_idle < 0.0 or moon.moon_idle > Config.MOON_IDLE - 1.0), "Moon Cheese is grabbed too, and its timer starts over (%.1f)" % moon.moon_idle)
	run(m, 1.0)
	m.pickups.erase(moon)
	# rats are none of its business
	var a := arena_rat(m, 1, "scout")
	seen.clear()
	a.position = Vector3(g) + Vector3(2.0, 0.2, 0.5)
	a.vel = Vector3(0, 3, 0)
	a.on_floor = false
	run(m, 0.25)
	check(not seen.has("scissor_extend") and absf(a.vel.x) < 0.01 and (m.rube.grabbers[g] as RubeSystem.Arm).phase == "", "a rat jumping through the zone is ignored")
	# nothing behind but a wall: it sets the cheese on top of that
	m.world.set_block(rear, Blocks.STONE)
	check(RubeSystem.drop_cell(m.world, g, Vector3i(1, 0, 0)) == rear + Vector3i(0, 1, 0), "a wall behind it: the cheese goes on top of the wall")
	var boxes := GizmoModels.boxes(Blocks.GRAB_XP)
	check(boxes.size() > 4 and GizmoModels.boxes(Blocks.GRAB_ZN).size() == boxes.size() and IconSheet.IDS.has("grabber") and PawProps.KIND.has("grabber"), "it has a model, an icon and a paw prop")
	end(m)


func test_sticky_hand() -> void:
	## The Sticky Hand: slaps onto cheese passing its front, reels it in and
	## flicks it back over the spool. Rats in the air get yanked the same way.
	## One target is left alone for 1.5 s after each grab.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 3, 0))
	var seen := rube_fx(m)
	var h := rube_ledge(m)
	check(ClassDefs.GADGETS.has("stickyhand") and PlayerController.GIZMOS.has("stickyhand") and not ClassDefs.shop_item("stickyhand").is_empty(), "the Sticky Hand is in the Workshop and the Gizmos pocket")
	check(rube_place(m, r, "stickyhand", h + Vector3i(0, -1, 0), Vector3(1, 0, 0)) == "" and m.world.get_cell(h) == Blocks.HAND_XP, "placed on a ledge, it faces out over the drop")
	check(m.rube.hands.has(h) and int(m.gizmo_team.get(h, -1)) == 0, "the match knows it, and whose it is")
	r.position = Vector3(ARENA) + Vector3(10.5, 0, 10.5)
	var arm: RubeSystem.Arm = m.rube.hands[h]
	# cheese falling past the ledge
	var c := m.spawn_pickup("cheese", Vector3(h) + Vector3(2.0, 2.6, 0.7), Vector3.ZERO)
	for i in 60:
		m.step(DT)
		if c.rig:
			break
	check(c.rig and seen.has("sticky_whip"), "cheese falling past is slapped onto")
	run(m, Config.HAND_WHIP + Config.HAND_REEL + 0.05)
	check(not c.rig and c.vel.x < -1.0 and c.vel.y > 0.0, "reeled in over the spool and flicked back (%s)" % str(c.vel))
	check(seen.has("sticky_schlack") and seen.has("sticky_reel") and seen.has("sticky_flick"), "with its slap, reel and flick")
	run(m, 1.0)
	check(c.pos.x < h.x and absf(c.pos.y - (h.y + 0.15)) < 0.1, "it lands on the ledge behind the spool (x %.1f)" % (c.pos.x - h.x))
	check(c.express and c.express_n == 1, "an Express gizmo touch")
	# the same piece is left alone for a moment; another one is not
	var hold := Vector3(h) + Vector3(2.0, 0.6, 0.5)
	seen.clear()
	for i in 24:
		c.pos = hold
		c.vel = Vector3.ZERO
		m.step(DT)
	check(not c.rig and not seen.has("sticky_whip"), "the piece it just threw is left alone (%.1f s)" % Config.HAND_TARGET_CD)
	var c2 := m.spawn_pickup("cheese", hold + Vector3(0, 0, 0.3), Vector3.ZERO)
	for i in 6:
		if not c.rig:
			c.pos = hold
			c.vel = Vector3.ZERO
		m.step(DT)
	check(c2.rig and not c.rig, "a different piece is taken straight away")
	run(m, 1.0)
	m.pickups.erase(c2)
	for i in 45:
		if not c.rig:
			c.pos = hold
			c.vel = Vector3.ZERO
		m.step(DT)
		if c.rig:
			break
	check(c.rig, "and the first again once its time is up")
	run(m, 1.0)
	m.pickups.erase(c)
	# Moon Cheese
	run(m, Config.HAND_REST)
	var moon := m.spawn_pickup("moon_big", hold, Vector3.ZERO)
	moon.moon_idle = 3.0
	run(m, 0.1)
	check(moon.rig and (moon.moon_idle < 0.0 or moon.moon_idle > Config.MOON_IDLE - 1.0), "Moon Cheese is reeled in too, and its timer starts over (%.1f)" % moon.moon_idle)
	run(m, 1.0)
	m.pickups.erase(moon)
	# a rat falling past: yanked sideways toward the spool - the other team's...
	var e := arena_rat(m, 1, "scout")
	seen.clear()
	e.position = Vector3(h) + Vector3(2.0, 0.6, 0.5)
	e.vel = Vector3(0, -3, 0)
	e.on_floor = false
	var x0 := e.position.x
	var pulled := 0.0
	for i in 12:
		m.step(DT)
		pulled = minf(pulled, e.vel.x)
	check(seen.count("sticky_whip") == 1 and pulled < -2.0 and e.knock > 0.0, "a rat falling past is yanked up and in toward the spool (%.1f blocks/s)" % pulled)
	run(m, 0.9)
	check(e.position.x < h.x + 1.0 and e.on_floor and e.position.y > h.y + 0.9, "and lands up on the ledge (%.1f blocks sideways, %.1f up)" % [x0 - e.position.x, e.position.y - h.y])
	# ...no stun-lock: the same rat is left alone for a moment
	seen.clear()
	for i in 18:
		e.position = Vector3(h) + Vector3(2.0, 0.6, 0.5)
		e.vel = Vector3.ZERO
		e.on_floor = false
		m.step(DT)
	check(not seen.has("sticky_whip"), "the same rat is not grabbed again straight away")
	for i in 60:
		e.position = Vector3(h) + Vector3(2.0, 0.6, 0.5)
		e.vel = Vector3.ZERO
		e.on_floor = false
		m.step(DT)
		if seen.has("sticky_whip"):
			break
	check(seen.has("sticky_whip") and m.time > 0.0, "but is once %.1f s have passed" % Config.HAND_TARGET_CD)
	e.position = Vector3(ARENA) + Vector3(-10.5, 0, 10.5)
	run(m, 0.6)
	# ...and its own team's (a hand up a shaft). A rat standing in front of it is left alone.
	m.world.set_block(h + Vector3i(2, -1, 0), Blocks.STONE)
	var t := arena_rat(m, 0, "scout")
	t.position = Vector3(h) + Vector3(2.5, 0, 0.5)
	t.vel = Vector3.ZERO
	seen.clear()
	run(m, 0.5)
	check(t.on_floor and not seen.has("sticky_whip"), "a rat standing in front of it is left alone")
	t.jump_pressed = true
	m.step(DT)
	t.jump_pressed = false
	run(m, 0.3)
	check(seen.has("sticky_whip") and t.vel.x < -2.0, "a teammate jumping past is yanked as well (%.1f)" % t.vel.x)
	# broken while it holds cheese
	run(m, 2.0)
	var c3 := m.spawn_pickup("cheese", hold, Vector3.ZERO)
	for i in 6:
		m.step(DT)
		if c3.rig:
			break
	m.world.set_block(h, Blocks.AIR)
	check(not c3.rig and m.rube.hands.is_empty(), "broken mid-grab, it drops what it held")
	var boxes := GizmoModels.boxes(Blocks.HAND_XP)
	check(boxes.size() > 3 and GizmoModels.boxes(Blocks.HAND_ZN).size() == boxes.size() and IconSheet.IDS.has("stickyhand") and PawProps.KIND.has("stickyhand"), "it has a model, an icon and a paw prop")
	end(m)


func test_rube_sync() -> void:
	## Online: the gizmos are blocks, so they arrive with the world; a player's
	## game finds them (the fans push its own rat there), runs none of the
	## arms itself, and hears every effect.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var f := ARENA + Vector3i(-6, 0, 0)
	m.world.set_block(f, Blocks.FAN_XP)
	var g := rube_ledge(m)
	m.world.set_block(g, Blocks.GRAB_XP)
	m.world.set_block(g + Vector3i(0, 0, 4), Blocks.STONE)
	m.world.set_block(g + Vector3i(0, 1, 4), Blocks.HAND_ZN)
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	run(m, 0.05)
	check(rep.world.apply_snapshot(m.world.snapshot()), "the world goes to a joining player")
	rep.rube.rescan()
	check(rep.rube.fans.has(f) and rep.rube.grabbers.has(g) and rep.rube.hands.has(g + Vector3i(0, 1, 4)), "their game finds every fan, grabber and sticky hand in it")
	check(is_equal_approx(rep.rube.reach(f), m.rube.reach(f)) and rep.rube.reach(f) > 3.0, "and measures the same streams (%.1f)" % rep.rube.reach(f))
	var mine := rep.spawn_rat(0, "scout", false)
	check(mine.winds == rep.rube.winds and not mine.winds.is_empty(), "their own rat feels the wind (its game predicts the push)")
	mine.position = Vector3(f) + Vector3(3.5, 0, 0.5)
	var x0 := mine.position.x
	for i in 30:
		mine.step(DT)
	check(mine.position.x - x0 > 1.0, "and is pushed along (%.1f blocks)" % (mine.position.x - x0))
	# a block change from the server: one placed later, one dug up
	var late := ARENA + Vector3i(4, 0, 4)
	rep.world.set_block(late, Blocks.FAN_UP)
	rep.world.set_block(f, Blocks.AIR)
	check(rep.rube.fans.has(late) and not rep.rube.fans.has(f), "gizmos placed and dug up later are picked up as the blocks change")
	# a replica never runs the arms: cheese in front of its grabber stays put
	var p := Match.Pickup.new()
	p.kind = "cheese"
	p.pos = Vector3(g) + Vector3(2.0, 0.6, 0.5)
	rep.pickups.append(p)
	rep.replica = true
	rep.rube.step(0.2)
	check(not p.rig and (rep.rube.grabbers[g] as RubeSystem.Arm).phase == "", "a player's game runs none of the arms itself")
	rep.pickups.clear()
	# every effect is one the players' games know how to show
	for kind: String in ["fan_boost", "scissor_extend", "scissor_clack", "scissor_drop", "sticky_whip", "sticky_schlack", "sticky_reel", "sticky_flick"]:
		check(RubeView.HOOKS.has(kind), "there is a sound hook for \"%s\"" % kind)
	check(RubeView.HOOKS.has("fan_idle_loop") and RubeView.HOOKS.has("rube_place"), "and for the fan's hum and for placing one")
	check(Net.PROTOCOL >= 22, "the network version is new (the block ids changed)")
	end(rep)
	end(m)


func test_rube_rules_hold() -> void:
	## Review fixes for the Desk Fan, the Scissor Grabber and the Sticky Hand:
	## cheese never goes up through a ceiling; a gate is a wall to them; an arm
	## with nowhere to set cheese down leaves it alone; cheese in an arm's grip
	## is nobody else's; a stalled Moon Cheese's fade shows (online too); and a
	## player's game measures the streams again when the ground changes.
	var m := new_match({"moon_cheese": true, "goal": 20})
	flat_arena(m, ARENA, 14)
	arena_rat(m, 0, "scout", Vector3(11, 0, 11))
	# thrown up under a ceiling, cheese stays under it
	var lid := ARENA + Vector3i(8, 3, -8)
	m.world.set_block(lid, Blocks.STONE)
	var c := m.spawn_pickup("cheese", Vector3(lid) + Vector3(0.5, -2.0, 0.5), Vector3(0, 12, 0))
	var top := 0.0
	for i in 90:
		m.step(DT)
		top = maxf(top, c.pos.y)
	check(top < float(lid.y) and c.pos.y < float(ARENA.y) + 0.5, "cheese thrown up at a ceiling drops back down (it got to %.2f under a lid at %d)" % [top, lid.y])
	# a fan blowing up under a ceiling holds it there
	var fu := ARENA + Vector3i(8, 0, -4)
	m.world.set_block(fu, Blocks.FAN_UP)
	m.world.set_block(fu + Vector3i(0, 4, 0), Blocks.STONE)
	run(m, 0.3)
	var c2 := m.spawn_pickup("cheese", Vector3(fu) + Vector3(0.5, 1.5, 0.5), Vector3.ZERO)
	top = 0.0
	for i in 180:
		m.step(DT)
		top = maxf(top, c2.pos.y)
	check(top < float(fu.y + 4), "a fan blowing up under a ceiling never pushes cheese through it (%.2f, ceiling at %d)" % [top, fu.y + 4])
	m.world.set_block(fu, Blocks.AIR)
	# a Sticky Hand with a block right over its spool has nowhere to reel cheese to
	var hp := ARENA + Vector3i(-8, 3, -8)
	for dy in 3:
		m.world.set_block(ARENA + Vector3i(-8, dy, -8), Blocks.STONE)
	m.world.set_block(hp, Blocks.HAND_XP)
	m.world.set_block(hp + Vector3i(0, 1, 0), Blocks.STONE)
	var c3 := m.spawn_pickup("cheese", Vector3(hp) + Vector3(2.0, 2.6, 0.5), Vector3.ZERO)
	top = 0.0
	var held := false
	for i in 150:
		m.step(DT)
		held = held or c3.rig
		if i > 100:
			top = maxf(top, c3.pos.y)
	check(not held and top < float(ARENA.y) + 0.5, "a Sticky Hand under a ceiling leaves cheese alone (it never ends up on top of the ceiling: %.2f)" % top)
	# a Scissor Grabber walled in behind and above has nowhere to set cheese down
	var gp := ARENA + Vector3i(-8, 3, 0)
	for dy in 3:
		m.world.set_block(ARENA + Vector3i(-8, dy, 0), Blocks.STONE)
	m.world.set_block(gp, Blocks.GRAB_XP)
	for cell: Vector3i in [gp + Vector3i(-1, 0, 0), gp + Vector3i(-1, 1, 0), gp + Vector3i(0, 1, 0)]:
		m.world.set_block(cell, Blocks.STONE)
	check(RubeSystem.drop_cell(m.world, gp, Vector3i(1, 0, 0)) == RubeSystem.NONE, "walled in behind and above, a grabber has nowhere to set cheese down")
	var c4 := m.spawn_pickup("cheese", Vector3(gp) + Vector3(2.0, 2.6, 0.5), Vector3.ZERO)
	held = false
	for i in 120:
		m.step(DT)
		held = held or c4.rig
	check(not held and c4.pos.y < float(ARENA.y) + 0.5, "so it lets the cheese fall past")
	m.world.set_block(gp + Vector3i(0, 1, 0), Blocks.AIR)
	check(RubeSystem.drop_cell(m.world, gp, Vector3i(1, 0, 0)) == gp + Vector3i(0, 1, 0), "with room on top of it, that is where the cheese goes")
	# a gate (even one holding a ladder) is a wall to a stream and to an arm
	var f := ARENA + Vector3i(-6, 0, 4)
	m.world.set_block(f, Blocks.FAN_XP)
	check(is_equal_approx(RubeSystem.reach_from(m.world, f, Vector3i(1, 0, 0)), float(Config.FAN_LEN) + 0.5), "an open stream runs its full length")
	var gate := f + Vector3i(3, 0, 0)
	m.world.set_block(gate, Blocks.LADDER)
	m.world.set_gate_layer(gate, 1)
	check(is_equal_approx(RubeSystem.reach_from(m.world, f, Vector3i(1, 0, 0)), 2.5), "a gate holding a ladder stops a fan's stream (%.1f)" % RubeSystem.reach_from(m.world, f, Vector3i(1, 0, 0)))
	var arm: RubeSystem.Arm = m.rube.grabbers[gp]
	var before := m.rube._in_zone(arm, Vector3(gp) + Vector3(2.0, 0.5, 0.5))
	m.world.set_block(gp + Vector3i(1, 0, 0), Blocks.LADDER)
	m.world.set_gate_layer(gp + Vector3i(1, 0, 0), 1)
	check(before and not m.rube._in_zone(arm, Vector3(gp) + Vector3(2.0, 0.5, 0.5)), "and an arm cannot reach through one")
	m.world.set_gate_layer(gp + Vector3i(1, 0, 0), -1)
	m.world.set_block(gp + Vector3i(1, 0, 0), Blocks.AIR)
	m.world.set_gate_layer(gate, -1)
	m.world.set_block(gate, Blocks.AIR)
	m.world.set_block(f, Blocks.AIR)
	# cheese in an arm's grip: a cannon does not fire it, a blast does not count as a gizmo
	var mc := SiegeSystem.Machine.new()
	mc.cell = ARENA + Vector3i(4, 0, -8)
	var loose := m.spawn_pickup("cheese", Vector3(mc.cell) + Vector3(0.5, 0.6, 0.5), Vector3.ZERO)
	check(m.siege.barrel_cheese(mc).has(loose), "loose cheese in a cannon's barrel is fired")
	loose.rig = true
	check(m.siege.barrel_cheese(mc).is_empty(), "cheese an arm is holding over the barrel is not")
	var mh := m.spawn_pickup(MoonCheese.SIDE, Vector3(mc.cell) + Vector3(3.5, 0.6, 0.5), Vector3.ZERO)
	mh.moon_spot = 1
	mh.rig = true
	m.blast(mh.pos + Vector3(1, 0, 0), 2.0, 0.0)
	m.impulse_blast(mh.pos + Vector3(1, 0, 0))
	check(not mh.express and mh.express_n == 0 and mh.vel == Vector3.ZERO, "a blast beside a held Moon Cheese is no Express gizmo (%d)" % mh.express_n)
	m.pickups.erase(loose)
	m.pickups.erase(mh)
	# a Moon Cheese stalled in a fan's stream still fades before it crumbles
	var f2 := ARENA + Vector3i(-6, 0, 8)
	m.world.set_block(f2, Blocks.FAN_XP)
	m.world.set_block(f2 + Vector3i(4, 0, 0), Blocks.STONE)
	m.world.set_block(f2 + Vector3i(4, 1, 0), Blocks.STONE)
	run(m, 0.3)
	var q := m.spawn_pickup(MoonCheese.SIDE, Vector3(f2) + Vector3(2.5, 0.5, 0.5), Vector3.ZERO)
	q.moon_spot = 1
	q.moon_idle = Config.MOON_IDLE
	run(m, 2.0)
	check(q.express and q.fan == f2 and m.pickups.has(q), "a Moon Cheese blown against a wall sits in the stream, in Express")
	q.moon_stall = Config.MOON_STALL - 3.0
	run(m, 0.5)
	check(q.moon_idle > 0.0 and q.moon_idle < Config.MOON_FADE, "stalled there, it fades in its last seconds (%.1f on its timer)" % q.moon_idle)
	# ...and a player's game is told
	var ns := NetServer.new()
	ns.m = m
	var snap: Dictionary = ns._snapshot()
	ns.free()
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup({"mode": "race", "seed": 4242, "goal": 20, "moon_cheese": true}, false, true)
	var nc := NetClient.new(rep, {"rat": -99, "snap": snap, "world": m.world.snapshot(), "private": {}})
	var seen: Match.Pickup = null
	for e in rep.pickups:
		if e.uid == q.uid:
			seen = e
	check(seen != null and seen.express and absf(seen.moon_idle - q.moon_idle) < 0.11, "a player's game sees an Express Moon Cheese fading (%.1f)" % (seen.moon_idle if seen else -9.0))
	var plain := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(5.5, 0.2, 5.5), Vector3.ZERO)
	CheeseExpress.touch(m, plain, Vector3i(9, 9, 9))
	var ns2 := NetServer.new()
	ns2.m = m
	nc.on_snap(ns2._snapshot())
	ns2.free()
	for e in rep.pickups:
		if e.uid == plain.uid:
			check(e.express and e.moon_idle < 0.0, "ordinary Express cheese has no fade timer there")
	# a player's game measures the streams again when the ground changes
	rep.replica = true
	rep.rube.rescan()
	check(is_equal_approx(rep.rube.reach(f2), 3.5), "a player's game measures the stream (%.1f)" % rep.rube.reach(f2))
	rep.world.set_block(f2 + Vector3i(2, 0, 0), Blocks.STONE)
	for i in 30:
		rep.step(DT)
	check(is_equal_approx(rep.rube.reach(f2), 1.5), "and measures it again when a block lands in it (%.1f)" % rep.rube.reach(f2))
	nc.free()
	end(rep)
	end(m)


func test_skid_ends_at_the_next_gizmo() -> void:
	## An Angle Spring's throw ends in a short skid. Once another gizmo takes
	## the cheese (or the rat) on, that throw is over: no skid braking after it.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	arena_rat(m, 0, "scout", Vector3(11, 0, 11))
	# two cheeses on two belts, side by side; one still carries an Angle Spring's skid
	for z: int in [0, 3]:
		for i in 4:
			m.world.set_block(ARENA + Vector3i(-8 + i, 0, z), Blocks.CONV_XP)
	var a := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-7.5, 0.3, 0.5), Vector3.ZERO)
	var b := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-7.5, 0.3, 3.5), Vector3.ZERO)
	b.skid = true
	run(m, 4.0)
	check(a.pos.x > float(ARENA.x) - 4.0, "a belt rolls cheese off its end, where it stops (cheese doesn't slide on ground) (%.1f past the belt)" % (a.pos.x - (ARENA.x - 4.0)))
	check(absf(a.pos.x - b.pos.x) < 0.1 and not b.skid, "cheese that came off an Angle Spring earlier rolls just as far (%.2f against %.2f)" % [b.pos.x - (ARENA.x - 4.0), a.pos.x - (ARENA.x - 4.0)])
	# every other gizmo ends the throw too
	var c := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(6.5, 0.3, -6.5), Vector3.ZERO)
	c.skid = true
	CheeseExpress.touch(m, c, Vector3i(9, 9, 9))
	check(not c.skid, "any gizmo that takes cheese on ends its skid")
	# the Angle Spring itself still gives one
	var sp := ARENA + Vector3i(6, 0, 6)
	m.world.set_block(sp, Blocks.ASPRING_XP)
	var d := m.spawn_pickup("cheese", Vector3(sp) + Vector3(0.5, 1.2, 0.5), Vector3.ZERO)
	var sprung := false
	for i in 60:
		m.step(DT)
		sprung = sprung or d.skid
	check(sprung, "an Angle Spring's own throw still skids short")
	# a rat thrown by one, then riding a Clothespin Zip-Line: the skid is over
	zip_yard(m)
	var r := arena_rat(m, 0, "scout", Vector3(-6, 6, 0))
	var line := zip_line(m, r)
	r.position = line.a() + Vector3(0.8, -1.6, 0)
	r.vel = Vector3.ZERO
	r.spring_skid = true
	check(m.zip.try_board(r) == "" and r.zip == line.id and not r.spring_skid, "boarding a Zip-Line ends a rat's skid")
	end(m)



func test_bots_ride_ziplines() -> void:
	## A bot plans a ride on its team's clothesline when it is the quick way
	## (never the other team's, never with the Giant Cheese Wheel): it walks to
	## the Start Anchor, hooks on, hangs on to the end and carries on from
	## where it comes down.
	var m := new_match()
	zip_yard(m)
	var builder := arena_rat(m, 0, "scout", Vector3(-1, 0, 4))
	var line := zip_line(m, builder)
	builder.position = Vector3(ARENA) + Vector3(0.5, 0, 6.5)
	# a step and a ledge up to the Start Anchor, so a rat can stand within reach of it
	m.world.set_block(ZIP_A + Vector3i(1, 0, 0), Blocks.STONE)
	m.world.set_block(ZIP_A + Vector3i(1, 1, 0), Blocks.STONE)
	m.world.set_block(ZIP_A + Vector3i(2, 0, 0), Blocks.STONE)
	# a lava moat across the whole yard under the twine: on foot there is no way over
	for dx in range(6, 9):
		for dz in range(-9, 10):
			m.world.set_block(ZIP_A + Vector3i(dx, -1, dz), Blocks.LAVA)
	var goal := AABB(Vector3(ZIP_B) + Vector3(-3, 0, -1), Vector3(3, 2, 3))
	var p := BotPath.new(m, 0)
	p.builds = false
	var r := p.find(Vector3i(ZIP_A) + Vector3i(4, 0, 0), goal, 8000)
	check(p.kinds.has("zip") and not r.is_empty() and goal.has_point(Vector3(r[-1]) + Vector3(0.5, 0.3, 0.5)),
		"a bot plans a ride on its team's clothesline (%s)" % str(p.kinds))
	var foe := BotPath.new(m, 1)
	foe.builds = false
	foe.find(Vector3i(ZIP_A) + Vector3i(4, 0, 0), goal, 8000)
	check(not foe.kinds.has("zip"), "but never on the other team's")
	p.heavy = true
	p.find(Vector3i(ZIP_A) + Vector3i(4, 0, 0), goal, 8000)
	check(not p.kinds.has("zip"), "and never with the Giant Cheese Wheel")
	p.heavy = false
	# a bot following that route rides it
	var bot := m.spawn_rat(0, "scout", true)
	bot.position = Vector3(ARENA) + Vector3(-1.5, 0, 0.5)
	bot.gear = "shield"
	var b := brain_of(m, bot)
	b.path = p.find(bot.feet_cell(), goal, 8000)
	b.path_kinds = p.kinds.duplicate()
	b.path_i = 0
	b.path_mode = b.mode
	b.retarget_t = 99.0
	var rode := false
	for i in int(10.0 / DT):
		m.step(DT)
		rode = rode or bot.zip == line.id
		b.retarget_t = 99.0
		if rode and bot.zip < 0 and bot.on_floor:
			break
	check(rode, "a bot following it hooks on")
	check(bot.zip < 0 and bot.position.x > float(ZIP_B.x) - 4.0, "rides to the end and comes down there (x %.1f, the End Anchor at %d)" % [bot.position.x, ZIP_B.x])
	end(m)


func test_bots_spare_teammates() -> void:
	## Bots never take their own team's players' work apart: not what a
	## teammate built, not the block it stands on or is fixed to, not a
	## clothesline pin or the block it is stuck in, not with a wide dig, not by
	## laying a spring into a teammate's floor. They don't fill a hole a
	## teammate dug on purpose unless they are stuck in it. Plain walls don't
	## guard the ground beside them, and the other team's bots get no such
	## courtesy.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var mate := arena_rat(m, 0, "builder", Vector3(0, 0, 0))
	mate.gadgets["trap"] = 2
	mate.mats["stone"] = 10
	var bot := m.spawn_rat(0, "digger", true)
	var b := brain_of(m, bot)
	var foe := m.spawn_rat(1, "digger", true)
	# the floor under a teammate's trap
	var trap_at := ARENA + Vector3i(2, 0, 2)
	check(m.try_place_gadget(mate, trap_at, "trap") == "", "a player sets a trap")
	var under := trap_at + Vector3i(0, -1, 0)
	check(m.bot_spares(trap_at, 0) and m.bot_spares(under, 0), "the trap and the floor under it are spared by their team's bots")
	check(not m.bot_spares(under, 1), "but not by the other team's")
	check(not b._diggable(under) and not b.planner.diggable(under), "the bot won't dig it, reactive or planned")
	bot.position = Vector3(trap_at) + Vector3(0.5, 0, -1.5)
	bot.dig_cd = 0.0
	check(not m.try_dig(bot, under) and m.world.get_cell(under) == Blocks.STONE, "and Match refuses if it tries")
	foe.position = bot.position
	foe.dig_cd = 0.0
	check(m.try_dig(foe, under), "while an enemy bot digs at it")
	# a plain wall guards the block it stands on, not the ground beside it
	var wall := ARENA + Vector3i(-4, 0, 0)
	mate.position = Vector3(wall) + Vector3(0.5, 0, 2.5)
	check(m.try_place_mat(mate, wall, "stone") == "", "a player builds a wall block")
	m.world.set_block(wall + Vector3i(-1, 0, 0), Blocks.DIRT)
	check(m.bot_spares(wall, 0) and m.bot_spares(wall + Vector3i(0, -1, 0), 0), "the wall and its footing are spared")
	check(not m.bot_spares(wall + Vector3i(-1, 0, 0), 0), "the dirt beside it is not")
	# a wide dig next to it leaves the wall alone
	bot.cls = bot.cls.duplicate()
	bot.cls["brush"] = 1
	bot.position = Vector3(wall) + Vector3(-1.5, 0, 1.5)
	bot.dig_cd = 0.0
	m.try_dig(bot, wall + Vector3i(-1, 0, 0))
	check(not m.world.damage.has(wall) and m.world.get_cell(wall) == Blocks.STONE, "a bot's wide dig never chews a teammate's wall")
	# no spring laid into a teammate's floor
	var floor_cell := ARENA + Vector3i(-2, -1, -4)
	m.placed_team[floor_cell] = 0
	bot.gadgets["spring"] = 1
	bot.position = Vector3(floor_cell) + Vector3(0.5, 1.0, 0.5)
	check(m.try_place_gadget(bot, floor_cell, "spring", Vector3(1, 0, 0), -1.0, true) != "" and m.world.get_cell(floor_cell) == Blocks.STONE,
		"a bot never lays a spring into a teammate's floor")
	check(not b.planner._layable(floor_cell), "and never plans to")
	# a hole a teammate dug
	var hole := ARENA + Vector3i(4, -1, -4)
	mate.position = Vector3(hole) + Vector3(0.5, 1.0, 1.5)
	for i in 10:
		mate.dig_cd = 0.0
		m.try_dig(mate, hole)
	check(m.world.get_cell(hole) == Blocks.AIR, "a player digs a hole")
	check(m.teammate_dug(hole, 0) and not m.teammate_dug(hole, 1), "it is their team's hole")
	b.stuck_count = 0
	check(not b._may_fill(hole) and b.planner._fill(hole) >= BotPath.FILL_COST, "their bots won't fill it, and routes price filling it high")
	b.stuck_count = 1
	check(b._may_fill(hole), "unless a bot is stuck in it")
	b.stuck_count = 0
	m.world.set_block(hole, Blocks.DIRT)
	check(not m.teammate_dug(hole, 0), "filled in, it is nobody's hole any more")
	end(m)
	# a player's clothesline pins, and the blocks they are stuck in
	m = new_match()
	zip_yard(m)
	var builder := arena_rat(m, 0, "scout", Vector3(-1, 0, 4))
	var line := zip_line(m, builder)
	for pin: Vector3i in [line.a_cell, line.b_cell]:
		check(m.built_by_team(pin) == 0 and m.bot_spares(pin, 0), "a player's clothesline pin is theirs")
	check(m.bot_spares(line.a_cell - line.a_n, 0) and m.bot_spares(line.b_cell - line.b_n, 0), "and so are the blocks the pins are stuck in")
	check(not m.bot_spares(line.a_cell - line.a_n, 1), "(the other team's bots may still cut it down)")
	end(m)


func _real_landing(m: Match, r: Rat, most := 300) -> Vector3:
	## Step the match until `r`, once thrown, is on the ground again: where it lands.
	var up := false
	for i in most:
		m.step(DT)
		if not r.on_floor:
			up = true
		elif up:
			return r.position
	return r.position


func test_same_gizmo_physics() -> void:
	## Contraptions are predictable: a rat (or bot) that lets itself be carried,
	## a dazed machine, a loose cheese and a Moon Cheese all meet a spring, an
	## Angle Spring, a belt, ice and a fan's stream the same way.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	for dx in range(-14, 15):
		for dz in range(-14, 15):
			for dy in range(1, 9):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var r := arena_rat(m, 0, "scout", Vector3(-12, 0, -12))
	m.menagerie.sandbox = true
	var au := m.menagerie.spawn("hound", ARENA + Vector3i(12, 0, -12), true)
	run(m, 0.3)
	check(au != null, "a machine to throw about")
	if au == null:
		end(m)
		return
	var park := func() -> void:
		r.position = Vector3(ARENA) + Vector3(-12.5, 0, -12.5)
		r.vel = Vector3.ZERO
		r.wish = Vector3.ZERO
		au.position = Vector3(ARENA) + Vector3(12.5, 0, -12.5)
		au.vel = Vector3.ZERO
		au.stun = 60.0   # (dazed: no steering of its own, so it is only carried)
	# where each one comes to rest after being dropped on `top` (or given `v`)
	var body_rest := func(b: Rat, at: Vector3, v: Vector3) -> Vector3:
		park.call()
		b.position = at
		b.vel = v
		b.on_floor = false
		var up := false
		for i in 300:
			m.step(DT)
			if b.vel.y > 1.0:
				up = true
			if up and b.on_floor and Vector3(b.vel.x, 0, b.vel.z).length() < 0.05:
				break
		var at_rest := b.position
		park.call()
		return at_rest
	var loose_rest := func(kind: String, at: Vector3, v: Vector3) -> Vector3:
		park.call()
		var c := m.spawn_pickup(kind, at, v)
		c.lock_id = r.id
		c.lock_t = 99.0
		var up := false
		for i in 300:
			m.step(DT)
			if c.vel.y > 1.0:
				up = true
			if up and absf(c.vel.y) < 0.01 and Vector3(c.vel.x, 0, c.vel.z).length() < 0.05:
				break
		var at_rest := c.pos
		m.pickups.erase(c)
		return at_rest
	var flat := func(a: Vector3, b: Vector3) -> float:
		return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	# an Angle Spring: all four come down in the same spot
	var pad := ARENA + Vector3i(-8, 0, 0)
	m.world.set_block(pad, Blocks.ASPRING_XP)
	var top := Vector3(pad) + Vector3(0.5, 1.05, 0.5)
	var rr: Vector3 = body_rest.call(r, top, Vector3(0, -1, 0))
	var ar: Vector3 = body_rest.call(au, top, Vector3(0, -1, 0))
	var cr: Vector3 = loose_rest.call("cheese", top + Vector3(0, 0.1, 0), Vector3(0, -1, 0))
	var mr: Vector3 = loose_rest.call(MoonCheese.SIDE, top + Vector3(0, 0.1, 0), Vector3(0, -1, 0))
	check(rr.x > pad.x + 4.0, "an Angle Spring throws a rat out its way (%.1f blocks)" % (rr.x - pad.x))
	# (rats and machines skid up to a block and a half after landing; cheese stops where it lands)
	check(flat.call(ar, rr) < 0.8 and flat.call(cr, rr) < 1.6 and flat.call(mr, rr) < 1.6 and cr.x <= rr.x + 0.1 and mr.x <= rr.x + 0.1,
		"a machine lands with it, a cheese and a Moon Cheese where it touched down (%.2f, %.2f, %.2f off)" % [flat.call(ar, rr), flat.call(cr, rr), flat.call(mr, rr)])
	m.world.set_block(pad, Blocks.AIR)
	# a plain spring: the same height of bounce
	var sp := ARENA + Vector3i(-2, 0, 6)
	m.world.set_block(sp, Blocks.SPRING)
	var peak := func(get_y: Callable) -> float:
		var hi := -1000.0
		for i in 90:
			m.step(DT)
			hi = maxf(hi, float(get_y.call()))
		return hi
	park.call()
	r.position = Vector3(sp) + Vector3(0.5, 1.6, 0.5)
	r.on_floor = false
	var rh: float = peak.call(func() -> float: return r.position.y)
	park.call()
	var c := m.spawn_pickup("cheese", Vector3(sp) + Vector3(0.5, 1.75, 0.5), Vector3.ZERO)
	c.lock_id = r.id
	c.lock_t = 99.0
	var ch: float = peak.call(func() -> float: return c.pos.y - 0.15)
	m.pickups.erase(c)
	check(rh > sp.y + 4.0 and absf(rh - ch) < 0.6, "a spring bounces a rat and a cheese the same height (%.1f and %.1f)" % [rh - sp.y, ch - sp.y])
	m.world.set_block(sp, Blocks.AIR)
	# ice: the same long glide
	var lane := 8
	for i in range(-12, 13):
		m.world.set_block(ARENA + Vector3i(i, -1, lane), Blocks.ICE)
	var glide_r: Vector3 = Vector3.ZERO
	park.call()
	r.position = Vector3(ARENA) + Vector3(-10.5, 0, lane + 0.5)
	r.vel = Vector3(5.0, 0, 0)
	run(m, 1.0)
	glide_r = r.vel
	park.call()
	c = m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-10.5, 0.15, lane + 0.5), Vector3(5.0, 0, 0))
	c.lock_id = r.id
	c.lock_t = 99.0
	run(m, 1.0)
	var glide_c := c.vel
	m.pickups.erase(c)
	park.call()
	au.position = Vector3(ARENA) + Vector3(-10.5, 0, lane + 0.5)
	au.vel = Vector3(5.0, 0, 0)
	run(m, 1.0)
	var glide_a := au.vel
	park.call()
	check(glide_r.x > 4.5 and absf(glide_r.x - glide_c.x) < 0.3 and absf(glide_a.x - glide_c.x) < 0.3,
		"ice: a rat, a machine and a cheese all glide on alike (%.2f, %.2f, %.2f of 5)" % [glide_r.x, glide_a.x, glide_c.x])
	# a belt: carried at the belt's speed
	var bz := -6
	for i in range(-4, 4):
		m.world.set_block(ARENA + Vector3i(i, 0, bz), Blocks.CONV_XP)
	park.call()
	r.position = Vector3(ARENA) + Vector3(-3.5, 1.0, bz + 0.5)
	run(m, 1.0)
	var belt_r := r.vel.x
	park.call()
	c = m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-3.5, 1.15, bz + 0.5), Vector3.ZERO)
	c.lock_id = r.id
	c.lock_t = 99.0
	run(m, 1.0)
	var belt_c := c.vel.x
	m.pickups.erase(c)
	check(absf(belt_r - Config.CONVEYOR_SPEED) < 0.3 and absf(belt_c - Config.CONVEYOR_SPEED) < 0.3,
		"a belt carries a rat and a cheese at its speed (%.2f and %.2f)" % [belt_r, belt_c])
	# a fan's stream: carried along it at the same speed
	var fz := 2
	m.world.set_block(ARENA + Vector3i(-1, 0, fz), Blocks.FAN_XP)
	park.call()
	r.position = Vector3(ARENA) + Vector3(0.5, 0, fz + 0.5)
	run(m, 0.4)
	var fan_r := r.vel.x
	park.call()
	au.position = Vector3(ARENA) + Vector3(0.5, 0, fz + 0.5)
	run(m, 0.4)
	var fan_a := au.vel.x
	park.call()
	c = m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.15, fz + 0.5), Vector3.ZERO)
	c.lock_id = r.id
	c.lock_t = 99.0
	run(m, 0.4)
	var fan_c := c.vel.x
	m.pickups.erase(c)
	check(absf(fan_r - Config.FAN_CARRY) < 0.6 and absf(fan_a - Config.FAN_CARRY) < 0.6 and absf(fan_c - Config.FAN_CARRY) < 0.6,
		"a fan's stream carries a rat, a machine and a cheese alike (%.2f, %.2f, %.2f)" % [fan_r, fan_a, fan_c])
	end(m)


func _chalk_corridor(m: Match) -> Vector3i:
	## A long flat stone lane of air along +X (room for a chain of throws).
	var at := ARENA + Vector3i(0, 0, 20)
	for dx in range(-3, 44):
		for dz in range(-3, 4):
			m.world.set_block(at + Vector3i(dx, -1, dz), Blocks.STONE)
			for dy in 8:
				m.world.set_block(at + Vector3i(dx, dy, dz), Blocks.AIR)
	return at


func _chalk_chain(m: Match, at: Vector3i, n: int) -> Array:
	## n Angle Springs facing +X, each one set where the chalk path of the one
	## before it lands. Returns [cells, the last path's landing point].
	var cells: Array[Vector3i] = [at]
	m.world.set_block(at, Blocks.ASPRING_XP)
	var land := Vector3.ZERO
	for k in n:
		var line: PackedVector3Array = GizmoArcs.path_for(m, cells[k], 0)["lines"][0]
		land = line[line.size() - 1]
		if k < n - 1:
			var c := Vector3i(floori(land.x), at.y, floori(land.z))
			cells.append(c)
			m.world.set_block(c, Blocks.ASPRING_XP)
	return [cells, land]


func test_gizmo_chain_follows_chalk() -> void:
	## A chain of springs built on the chalk: each Angle Spring stands where the
	## one before it lands. Whatever goes in - a cheese dropped on the first, a
	## cheese that arrives fast and off centre, a Moon Cheese, a rat - is thrown
	## along the chalk every time, so it reaches the third spring and lands
	## where the last arc ends. A plain Spring's bounce is the same height
	## however fast the thing came down.
	var m := new_match()
	var at := _chalk_corridor(m)
	var built := _chalk_chain(m, at, 3)
	var cells: Array = built[0]
	var land: Vector3 = built[1]
	check(cells.size() == 3 and (cells[1] as Vector3i).x - at.x >= 4, "three Angle Springs stand along the chalk (%s)" % str(cells))
	var top := Vector3(at) + Vector3(0.5, 1.15, 0.5)
	for case: Array in [["a cheese dropped on the first", "cheese", Vector3(0, 1.0, 0), Vector3.ZERO],
			["a cheese that comes in fast and off centre", "cheese", Vector3(-0.4, 0.05, 0.3), Vector3(9, 0, 0)],
			["a Moon Cheese", MoonCheese.SIDE, Vector3(0.2, 0.05, -0.2), Vector3(4, 0, 0)]]:
		var p := m.spawn_pickup(String(case[1]), top + (case[2] as Vector3), case[3] as Vector3)
		var hit := {}
		var rest := Vector3.ZERO
		for i in 900:
			m.step(DT)
			if not m.pickups.has(p):
				break
			for c: Vector3i in cells:
				if Vector3i(floori(p.pos.x), c.y, floori(p.pos.z)) == c and p.pos.y < c.y + 1.4:
					hit[c] = true
			if hit.size() == 3 and p.pos.x > (cells[2] as Vector3i).x + 1.5 and p.vel.y == 0.0:
				rest = p.pos   # (its first touch of the floor after the last throw; a short skid follows)
				break
		check(hit.size() == 3, "%s touches all three springs (%d)" % [case[0], hit.size()])
		check(Vector2(rest.x - land.x, rest.z - land.z).length() < 0.5, "...and lands where the last arc ends (%.2f blocks off)" % Vector2(rest.x - land.x, rest.z - land.z).length())
		m.pickups.erase(p)
	# a rat that doesn't steer rides the same chalk
	var r := arena_rat(m, 0, "scout")
	r.position = Vector3(at) + Vector3(0.3, 1.05, 0.7)
	r.vel = Vector3(6, 0, 0)
	r.wish = Vector3.ZERO
	var rhit := {}
	var first_floor := Vector3.ZERO
	for i in 900:
		m.step(DT)
		for c: Vector3i in cells:
			if r.feet_cell() == c + Vector3i(0, 1, 0) or r.feet_cell() == c:
				rhit[c] = true
		if rhit.size() == 3 and r.on_floor and not r.landed_on_spring and r.feet_cell().x > (cells[2] as Vector3i).x:
			first_floor = r.position
			break
	check(rhit.size() == 3, "a rat that doesn't steer is thrown from spring to spring (%d)" % rhit.size())
	check(Vector2(first_floor.x - land.x, first_floor.z - land.z).length() < 0.5, "...and lands where the last arc ends (%.2f blocks off)" % Vector2(first_floor.x - land.x, first_floor.z - land.z).length())
	# a plain Spring: the same bounce from a short drop and a long one
	var sp := at + Vector3i(2, 0, -2)
	m.world.set_block(sp, Blocks.SPRING)
	var tops: Array[float] = []
	for drop: float in [0.6, 5.0]:
		var q := m.spawn_pickup("cheese", Vector3(sp) + Vector3(0.5, 1.15 + drop, 0.5), Vector3.ZERO)
		var peak := 0.0
		var bounced := false
		for i in 300:
			m.step(DT)
			if q.vel.y > 1.0:
				bounced = true
			if bounced:
				peak = maxf(peak, q.pos.y - (sp.y + 1.0))
				if q.vel.y < 0.0:
					break
		tops.append(peak)
		m.pickups.erase(q)
	check(tops[0] > 1.5 and absf(tops[0] - tops[1]) < 0.3, "a plain Spring bounces a cheese the same height from a short drop and a long one (%.2f, %.2f)" % [tops[0], tops[1]])
	end(m)


func test_gizmo_arcs_match_physics() -> void:
	## The rainbow chalk paths (GizmoArcs) are the real thing: a hidden rat run
	## through the real movement code, so a real rat lands where the chalk does,
	## and a cheese where its dot is. Working out a path for a gizmo you haven't
	## placed yet leaves the world exactly as it was (no signal, no block).
	var m := new_match()
	flat_arena(m, ARENA, 14)
	for dx in range(-14, 15):   # (headroom for the throws)
		for dz in range(-14, 15):
			for dy in range(6, 9):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var r := arena_rat(m, 0, "scout", Vector3(-10, 0, -10))
	run(m, 0.3)
	# an Angle Spring: the rat's landing, and the cheese's (the same throw: they land together)
	var pad := ARENA + Vector3i(-8, 0, 3)
	m.world.set_block(pad, Blocks.ASPRING_XP)
	var t0 := Time.get_ticks_usec()
	var res := GizmoArcs.path_for(m, pad, 0)
	var cost := float(Time.get_ticks_usec() - t0) / 1000.0
	check(cost < 6.0, "one path takes %.2f ms to work out (one a frame)" % cost)
	check(not res.is_empty() and (res["lines"] as Array).size() == 1 and bool(res["end"]), "an Angle Spring has one path, ending in a landing")
	var line: PackedVector3Array = res["lines"][0]
	var land := line[line.size() - 1]
	check(land.x > pad.x + 5.0 and absf(land.z - (pad.z + 0.5)) < 0.3, "it runs out along the spring's way (%.1f blocks)" % (land.x - pad.x))
	r.position = Vector3(pad) + Vector3(0.5, 1.02, 0.5)
	r.vel = Vector3(0, -1, 0)
	r.wish = Vector3.ZERO   # (a rat that lets itself be thrown, as the chalk assumes)
	var real := _real_landing(m, r)
	check(Vector2(real.x, real.z).distance_to(Vector2(land.x, land.z)) < 0.75, "a real rat lands where the chalk says (%.2f off)" % Vector2(real.x, real.z).distance_to(Vector2(land.x, land.z)))
	r.wish = Vector3.ZERO
	r.position = Vector3(ARENA) + Vector3(-10.5, 0, -10.5)
	run(m, 0.3)
	check(res["cheese"] == null, "a cheese flies exactly as a rat does, so no separate dot is drawn")
	if true:
		var dot: Vector3 = land
		var c := m.spawn_pickup("cheese", Vector3(pad) + Vector3(0.5, 1.3, 0.5), Vector3.ZERO)
		c.lock_id = r.id
		c.lock_t = 99.0
		var rest := Vector3.ZERO
		var thrown := false
		for i in 240:
			m.step(DT)
			if c.vel.y > 1.0:
				thrown = true
			if thrown and absf(c.vel.y) < 0.01 and c.pos.y < pad.y + 0.6:
				rest = c.pos
				break
		check(thrown and Vector2(rest.x, rest.z).distance_to(Vector2(dot.x, dot.z)) < 0.75, "and a real cheese comes down where the rat does (%.2f off)" % Vector2(rest.x, rest.z).distance_to(Vector2(dot.x, dot.z)))
		m.pickups.erase(c)
	# a plain spring: straight up to the top of the bounce (about v^2 / 2g)
	var sp := ARENA + Vector3i(4, 0, -6)
	m.world.set_block(sp, Blocks.SPRING)
	var col: PackedVector3Array = GizmoArcs.path_for(m, sp, 0)["lines"][0]
	var rise := col[col.size() - 1].y - col[0].y
	var want := Rat.SPRING_SPEED * Rat.SPRING_SPEED / (2.0 * Rat.GRAVITY)
	check(col.size() == 2 and absf(rise - want) < 0.6 and absf(col[1].x - col[0].x) < 0.01, "a spring's column rises %.1f blocks (about %.1f)" % [rise, want])
	# a belt line: drawn along every belt, then off the end
	for i in 3:
		m.world.set_block(ARENA + Vector3i(-4 + i, 0, 8), Blocks.CONV_XP)
	var belt := GizmoArcs.path_for(m, ARENA + Vector3i(-4, 0, 8), 0)
	var bl: PackedVector3Array = belt["lines"][0]
	check(bl.size() > 3 and bl[0].x < ARENA.x - 3.0 and bl[bl.size() - 1].x > ARENA.x - 1.0, "a belt's path runs its length and on past its end")
	# a wall spring: one shove out of each open side
	var ws := ARENA + Vector3i(6, 0, 6)
	m.world.set_block(ws, Blocks.WALL_SPRING)
	m.world.set_block(ws + Vector3i(0, 0, 1), Blocks.STONE)
	var wres := GizmoArcs.path_for(m, ws, 0)
	check((wres["lines"] as Array).size() == 3, "a wall spring shoves out of its three open sides (%d)" % (wres["lines"] as Array).size())
	# a cannon: the ghost flies its real launch (the same _launch a gunner's shot makes)
	var cn := ARENA + Vector3i(-6, 0, -6)
	r.gadgets["cannon"] = 1
	r.position = Vector3(cn) + Vector3(-0.5, 0, 0.5)
	check(m.try_place_gadget(r, cn, "cannon") == "", "a cannon to aim")
	var mc: SiegeSystem.Machine = m.siege.machines.get(cn)
	mc.yaw = -PI / 2.0
	mc.pitch = 0.5
	var cres := GizmoArcs.cannon_path(m, mc, 0)
	var cl: PackedVector3Array = cres["lines"][0]
	var cland := cl[cl.size() - 1]
	var flyer := arena_rat(m, 0, "scout", Vector3(5, 0, -10))
	m.siege._launch(mc, flyer, r)
	flyer.wish = Vector3(1, 0, 0)
	var creal := _real_landing(m, flyer)
	check(Vector2(creal.x, creal.z).distance_to(Vector2(cland.x, cland.z)) < 0.75, "a rat fired from the cannon lands where its chalk does (%.2f off)" % Vector2(creal.x, creal.z).distance_to(Vector2(cland.x, cland.z)))
	# a preview of a gizmo not placed yet: the world is left exactly as it was
	var spot := ARENA + Vector3i(0, 0, -3)
	var before := m.world.data.duplicate()
	var changes := [0]
	var count := func(_c: Vector3i, _o: int, _n: int) -> void: changes[0] += 1
	m.world.block_changed.connect(count)
	var pv := GizmoArcs.preview(m, spot, Blocks.ASPRING_ZN, 0)
	m.world.block_changed.disconnect(count)
	var pl: PackedVector3Array = pv["lines"][0] if not pv.is_empty() else PackedVector3Array()
	check(pl.size() > 4 and pl[pl.size() - 1].z < spot.z - 4.0, "a preview shows the path the gizmo would have (toward -Z)")
	check(m.world.data == before and changes[0] == 0 and m.world.get_cell(spot) == Blocks.AIR, "and leaves the world untouched (no block, no signal)")
	check(GizmoArcs.path_for(m, ARENA + Vector3i(0, -1, 0), 0).is_empty() and GizmoArcs.preview(m, spot, Blocks.STONE, 0).is_empty(), "a block that moves nothing has no path")
	end(m)


func test_gizmo_paths_toggle() -> void:
	## R (or Back held on a controller) turns on the rainbow chalk paths for
	## every placed gizmo near you; off by default, remembered in Settings.
	## One path per belt LINE, kept until a block near it changes.
	check(not bool(Config.DEFAULTS["gizmo_paths"]), "the paths are off by default")
	check(InputMap.has_action("gizmo_paths") and Inputs.key_name("gizmo_paths") == "R", "on R")
	var keep := bool(Config.get_value("gizmo_paths"))
	var m := new_match()
	flat_arena(m, ARENA, 10)
	var cam := Camera3D.new()   # (the paths are drawn near the camera)
	add_child(cam)
	cam.global_position = Vector3(ARENA) + Vector3(0, 3, 0)
	cam.make_current()
	var v := GizmoArcView.new()
	v.m = m
	add_child(v)
	var s1 := ARENA + Vector3i(2, 0, 2)
	m.world.set_block(s1, Blocks.SPRING)
	m.world.set_block(ARENA + Vector3i(-2, 0, 2), Blocks.ASPRING_XN)
	for i in 3:
		m.world.set_block(ARENA + Vector3i(-3 + i, 0, -4), Blocks.CONV_XP)
	Config.set_value("gizmo_paths", false)
	for i in 3:
		v._process(DT)
	check(v.cells.is_empty() and v._placed.mesh == null, "off: nothing kept, nothing drawn")
	Config.set_value("gizmo_paths", true)
	for i in 4:
		v._process(DT)
	var ours: Array = [s1, ARENA + Vector3i(-2, 0, 2), ARENA + Vector3i(-3, 0, -4)]
	check(ours.all(func(c: Vector3i) -> bool: return v.cells.has(c)) and not v.cells.has(ARENA + Vector3i(-2, 0, -4)), "on: the springs and the belt line's first cell (not every belt in it)")
	check(ours.all(func(c: Vector3i) -> bool: return v.paths.has(c)) and v._placed.mesh != null and v._placed.visible, "each gets its path, drawn in one mesh")
	m.world.set_block(s1, Blocks.AIR)
	v._process(DT)
	check(not v.cells.has(s1) and not v.paths.has(s1), "a spring dug up takes its path with it")
	var ap := ARENA + Vector3i(-2, 0, 2)
	m.world.set_block(ap + Vector3i(-3, 1, 0), Blocks.STONE)   # (a wall in its flight)
	check(v._dirty.has(ap), "a block changed in a path's way makes it work that path out again")
	v._process(DT)
	check(not v._dirty.has(ap), "and it does")
	# the placing preview (bright, its own mesh), cleared when nothing's in hand
	GizmoArcView.preview = {"cell": ARENA + Vector3i(0, 0, 6), "block": Blocks.SPRING}
	v._process(DT)
	check(v._live.mesh != null, "a gizmo in hand shows its path before it's placed")
	# chalk stripes, as on the Menagerie's routes: dashes with gaps, drawn the same every time
	var line := PackedVector3Array([Vector3(0, 0, 0), Vector3(4.0, 0, 0)])
	var st := v._begin()
	v.strokes = 0
	v._ribbon(st, line, GizmoArcView.THIN, 1.0, 0.1)
	var drawn := st.commit_to_arrays()
	var verts: PackedVector3Array = drawn[Mesh.ARRAY_VERTEX]
	check(v.strokes == 5 and verts.size() == 5 * 2 * 6, "a 4-block path is 5 chalk dashes with gaps between (%d dashes)" % v.strokes)
	var inked := 0.0
	for k in range(0, verts.size(), 12):
		inked += verts[k + 2].x - verts[k].x   # (each dash's flat strip: its start and end corners)
	check(inked > 2.2 and inked < 3.0, "about %d%% chalk, the rest gap (%.2f of 4 blocks)" % [int(100.0 * GizmoArcView.DASH / (GizmoArcView.DASH + GizmoArcView.GAP)), inked])
	var st2 := v._begin()
	v._ribbon(st2, line, GizmoArcView.THIN, 1.0, 0.1)
	check(st2.commit_to_arrays()[Mesh.ARRAY_VERTEX] == verts, "the same path draws the same strokes every time (no shimmer when it's rebuilt)")
	var uv2: PackedVector2Array = drawn[Mesh.ARRAY_TEX_UV2]
	check(uv2[0].x < 0.15 and uv2[uv2.size() - 1].x > 0.85, "the rainbow runs from the gizmo to the landing (%.2f -> %.2f)" % [uv2[0].x, uv2[uv2.size() - 1].x])
	GizmoArcView.preview = {}
	v._process(DT)
	check(v._live.mesh == null, "and it goes when you put it away")
	Config.set_value("gizmo_paths", false)
	v._process(DT)
	check(not v._placed.visible and v.paths.is_empty(), "off again: hidden and let go")
	GizmoArcView.preview = {"cell": ARENA, "block": Blocks.SPRING}
	remove_child(v)
	v.free()
	check(GizmoArcView.preview.is_empty(), "the preview is cleared with the view")
	remove_child(cam)
	cam.free()
	Config.set_value("gizmo_paths", keep)
	end(m)


func test_hover_ghost() -> void:
	## With a gizmo in hand, the aim shows that gizmo's own model, see-through,
	## in the cell a right click would fill and turned the way it would face
	## (not a big box): swing the crosshair to another edge and it turns. It
	## goes red where it can't be built, and it is gone once a ghost is pinned
	## or another pocket is in hand. Nothing is built or spent by looking.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	var r := arena_rat(m, 0, "digger", Vector3(-3, 0, 0))
	r.gadgets["aspring"] = 3
	r.gadgets["conveyor"] = 3
	r.gadgets["ladder"] = 3
	r.gadgets["grabber"] = 2
	run(m, 0.3)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	ctl._auto_fill()
	var view := GizmoArcView.new()
	view.m = m
	add_child(view)
	var take := func(g: String) -> bool:
		ctl.pick_pocket(3)
		for i in 40:
			if ctl.current() == g:
				return true
			ctl.flip(1)
		return false
	var floor_cell := ARENA + Vector3i(0, -1, 0)
	var look := func(at: Vector3) -> void:
		ctl.aim = {"cell": floor_cell, "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(floor_cell) + at}
		ctl._update_tool_visuals()
	check(take.call("aspring"), "an Angle Spring in hand")
	look.call(Vector3(0.85, 1.0, 0.5))
	var h: Dictionary = GizmoArcView.hover
	check(not h.is_empty() and Vector3i(h["cell"]) == ARENA and int(h["block"]) == Blocks.ASPRING_XP and bool(h["ok"]),
		"aiming near the +X edge: a ghost Angle Spring in the cell above, facing +X")
	look.call(Vector3(0.5, 1.0, 0.85))
	check(int(GizmoArcView.hover["block"]) == Blocks.ASPRING_ZP, "swing to the +Z edge and it turns to +Z")
	look.call(Vector3(0.15, 1.0, 0.5))
	check(int(GizmoArcView.hover["block"]) == Blocks.ASPRING_XN, "the -X edge: -X")
	look.call(Vector3(0.5, 1.0, 0.15))
	check(int(GizmoArcView.hover["block"]) == Blocks.ASPRING_ZN, "the -Z edge: -Z")
	check(m.world.get_cell(ARENA) == Blocks.AIR and int(r.gadgets["aspring"]) == 3, "looking builds nothing and spends nothing")
	# the view draws the gizmo's own model there, not a block-sized box
	view._process(0.016)
	var mi := view._hover_gizmo
	check(mi.visible and mi.mesh == GizmoArcView.ghost_mesh(Blocks.ASPRING_ZN), "the view shows that gizmo's model")
	check(mi.position.is_equal_approx(Vector3(ARENA) + Vector3(0.5, 0.0, 0.5)), "in the cell it would fill")
	var mat := mi.material_override as StandardMaterial3D
	check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and absf(mat.albedo_color.a - Config.GHOST_HOVER_ALPHA) < 0.01
		and not mat.no_depth_test, "see-through, and hidden behind terrain in front of it")
	check(GizmoArcView.ghost_mesh(Blocks.ASPRING_XP).get_aabb() != GizmoArcView.ghost_mesh(Blocks.ASPRING_ZP).get_aabb()
		or GizmoArcView.ghost_mesh(Blocks.ASPRING_XP) != GizmoArcView.ghost_mesh(Blocks.ASPRING_ZP), "each facing has its own turned model")
	# a conveyor: a thin belt with an arrow, not a full block
	check(take.call("conveyor"), "a Conveyor in hand")
	look.call(Vector3(0.85, 1.0, 0.5))
	check(Blocks.is_conveyor(int(GizmoArcView.hover["block"])) and Blocks.conveyor_dir(int(GizmoArcView.hover["block"])) == Vector3(1, 0, 0),
		"a ghost belt running toward the bright edge")
	var belt := GizmoArcView.ghost_mesh(Blocks.CONV_XP).get_aabb()
	check(belt.size.y < 0.4 and belt.size.x > 0.9, "the belt ghost is a thin strip (%.2f high)" % belt.size.y)
	var bx := GizmoArcView.ghost_mesh(Blocks.CONV_XP).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var bz := GizmoArcView.ghost_mesh(Blocks.CONV_ZN).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(bx != bz, "and its arrow points the way it runs")
	# a ladder: rails and rungs; aimed at a ladder it joins the stack
	check(take.call("ladder"), "a Ladder in hand")
	look.call(Vector3(0.5, 1.0, 0.5))
	check(int(GizmoArcView.hover["block"]) == Blocks.LADDER and GizmoArcView.ghost_mesh(Blocks.LADDER).get_faces().size() > 36 * 3,
		"a ghost ladder with rails and rungs")
	m.world.set_block(ARENA, Blocks.LADDER)
	ctl.aim = {"cell": ARENA, "normal": Vector3i(-1, 0, 0), "id": Blocks.LADDER, "point": Vector3(ARENA) + Vector3(0.0, 0.8, 0.5)}
	ctl._update_tool_visuals()
	check(Vector3i(GizmoArcView.hover["cell"]) == ARENA + Vector3i(0, 1, 0), "aimed at a ladder's top half: the ghost sits on top of the stack")
	m.world.set_block(ARENA, Blocks.AIR)
	# sentries and siege machines: their own models, not a block-sized box
	var block_box := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	var seen: Array = []
	for id: int in [Blocks.SENTRY_SCRAP, Blocks.SENTRY_GLUE, Blocks.SENTRY_STAPLER, Blocks.CANNON, Blocks.CRANE, Blocks.DOZER, Blocks.PIT_BLUE]:
		var gm := GizmoArcView.ghost_mesh(id)
		var faces := gm.get_faces().size() / 3
		check(faces > 12 and not gm.get_aabb().is_equal_approx(block_box), "%s has a ghost model of its own (%d triangles)" % [Blocks.block_name(id), faces])
		var verts := gm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		check(not seen.has(verts), "(and it differs from the others)")
		seen.append(verts)
	check(GizmoArcView.ghost_mesh(Blocks.CRANE).get_aabb().size.y > 2.0, "the crane ghost stands as tall as its mast")
	var blue := GizmoArcView.ghost_mesh(Blocks.CANNON, 0).surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
	var red := GizmoArcView.ghost_mesh(Blocks.CANNON, 1).surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
	check(blue != red, "a siege machine's ghost wears your team's colour")
	# a machine's turning part (turret, jib, dozer body and blade) faces the way you look
	for id: int in [Blocks.CANNON, Blocks.CRANE, Blocks.DOZER]:
		check(GizmoArcView.ghost_top(id).get_faces().size() > 36, "%s: its turning part is a ghost of its own" % Blocks.block_name(id))
	r.gadgets["dozer"] = 1
	r.gadgets["cannon"] = 1
	if take.call("dozer"):
		ctl.yaw = 1.2
		look.call(Vector3(0.5, 1.0, 0.5))
		check(int(GizmoArcView.hover["block"]) == Blocks.DOZER and absf(float(GizmoArcView.hover["yaw"]) - PI / 2.0) < 0.001,
			"a ghost bulldozer squares up to the nearest grid side of your view")
		view._process(0.016)
		check(view._hover_top.visible and absf(view._hover_top.rotation.y - PI / 2.0) < 0.001
			and view._hover_top.position.is_equal_approx(Vector3(ARENA) + Vector3(0.5, 0.0, 0.5)), "and the view turns its body and blade that way")
		var sm := SiegeSystem.Machine.new()
		sm.yaw = float(GizmoArcView.hover["yaw"])
		var f := SiegeSystem.facing(sm)
		var blade_way: Vector3 = view._hover_top.basis * Vector3(0, 0, -1)
		check(blade_way.dot(Vector3(f)) > 0.99, "the ghost blade points where the built bulldozer's will")
	else:
		check(false, "a Bulldozer in hand")
	if take.call("cannon"):
		ctl.yaw = 0.7
		look.call(Vector3(0.5, 1.0, 0.5))
		view._process(0.016)
		check(absf(view._hover_top.rotation.y - 0.7) < 0.001 and view._hover_top.position.is_equal_approx(Vector3(ARENA) + Vector3(0.5, 0.46, 0.5)),
			"a ghost cannon's barrel follows your view, on its deck")
	else:
		check(false, "a Scrap Cannon in hand")
	ctl.yaw = 0.0
	check(take.call("aspring"), "back to the Angle Spring")
	look.call(Vector3(0.5, 1.0, 0.15))
	view._process(0.016)
	check(not view._hover_top.visible, "an ordinary gizmo has no turning part")
	check(GizmoArcView.ghost_mesh(Blocks.SPRING, 1) == GizmoArcView.ghost_mesh(Blocks.SPRING, 0), "(other gizmos share one mesh for both teams)")
	# where it can't be built it turns red: inside a base
	var base_cell := Vector3i(MapGenerator.base_zone(0).get_center())
	base_cell.y = int(MapGenerator.base_zone(0).position.y)
	check(take.call("aspring"), "the Angle Spring again")
	r.position = Vector3(base_cell) + Vector3(1.5, 0.0, 0.5)
	m.world.set_block(base_cell, Blocks.AIR)
	ctl.aim = {"cell": base_cell + Vector3i(0, -1, 0), "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(base_cell) + Vector3(0.85, 0.0, 0.5)}
	ctl._update_tool_visuals()
	check(not GizmoArcView.hover.is_empty() and not bool(GizmoArcView.hover["ok"]), "inside a base the ghost is marked as not buildable")
	view._process(0.016)
	check((mi.material_override as StandardMaterial3D).albedo_color.g < 0.7, "and drawn red")
	r.position = Vector3(ARENA) + Vector3(-2.5, 0, 0.5)
	# a grabber with nowhere to put cheese down
	check(take.call("grabber"), "a Scissor Grabber in hand")
	look.call(Vector3(0.85, 1.0, 0.5))
	check(Blocks.is_grabber(int(GizmoArcView.hover["block"])) and bool(GizmoArcView.hover["ok"]), "a ghost grabber, fine on open floor")
	check(RubeView.aim_preview.get("kind", "") == "grabber", "(its drop tile is still worked out)")
	# pinned: the pinned ghost takes over; another pocket: nothing
	check(take.call("aspring"), "the Angle Spring once more")
	look.call(Vector3(0.85, 1.0, 0.5))
	ctl._primary_press()
	ctl._update_tool_visuals()
	check(not ctl.pin.is_empty() and GizmoArcView.hover.is_empty(), "with a ghost pinned there is no second hover ghost")
	ctl.clear_pin()
	ctl.pick_pocket(0)
	look.call(Vector3(0.85, 1.0, 0.5))
	check(GizmoArcView.hover.is_empty(), "no gizmo in hand, no ghost")
	view._process(0.016)
	check(not mi.visible, "and the view hides it")
	GizmoArcView.hover = {}
	GizmoArcView.preview = {}
	RubeView.aim_preview = {}
	remove_child(view)
	view.free()
	remove_child(ctl)
	ctl.free()
	end(m)


func test_ghost_pin() -> void:
	## Left click with a mover gizmo in hand pins a see-through ghost where it
	## would go (nothing spent, nothing built); it stays put while you walk
	## round it, C turns it, right click builds it there (from a little
	## further than a normal place, checked by the server), and switching
	## items lets it go. A ghost cheese loops through it every 1.5 s.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	var r := arena_rat(m, 0, "digger", Vector3(-4, 0, 0))
	r.gadgets["aspring"] = 3
	run(m, 0.3)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	ctl._auto_fill()
	ctl.pick_pocket(3)
	for i in 8:
		if ctl.current() == "aspring":
			break
		ctl.flip(1)
	check(ctl.current() == "aspring" and ctl.pin_hand(), "an Angle Spring in hand pins")
	var floor_cell := ARENA + Vector3i(0, -1, 0)
	ctl.aim = {"cell": floor_cell, "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(floor_cell) + Vector3(0.8, 1.0, 0.5)}
	ctl.edge_dir = Vector3(1, 0, 0)
	check(not ctl._lmb_digs(), "left click doesn't dig with a mover gizmo in hand")
	var scrap := r.scrap
	ctl._primary_press()
	var cell := ARENA
	check(not ctl.pin.is_empty() and Vector3i(ctl.pin["cell"]) == cell and Vector3(ctl.pin["facing"]) == Vector3(1, 0, 0),
		"left click pins a ghost in the aimed cell, facing the bright edge")
	check(m.world.get_cell(cell) == Blocks.AIR and int(r.gadgets["aspring"]) == 3 and r.scrap == scrap, "pinning builds nothing and spends nothing")
	ctl._update_tool_visuals()
	check(bool(GizmoArcView.preview.get("pinned", false)) and Vector3i(GizmoArcView.preview["cell"]) == cell, "the chalk view draws the pinned ghost")
	check(ctl.tool_text.contains("Confirm") and ctl.tool_text.contains(Inputs.key_name("place")) and ctl.tool_text.contains(Inputs.key_name("tool_config")),
		"the card: confirm on place, move on dig, rotate on C")
	# turn it
	var before := int(ctl.pin["block"])
	ctl.turn_pin()
	check(Vector3(ctl.pin["facing"]) == Vector3(0, 0, 1) and int(ctl.pin["block"]) != before, "C turns it a quarter")
	ctl.turn_pin()
	ctl.turn_pin()
	ctl.turn_pin()
	check(Vector3(ctl.pin["facing"]) == Vector3(1, 0, 0), "four turns bring it back")
	# walk round it, look elsewhere: it stays; then build it from 7 blocks off
	r.position = Vector3(ARENA) + Vector3(7.5, 0, 0.5)
	ctl.aim = {"cell": ARENA + Vector3i(6, -1, 4), "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(ARENA) + Vector3(6.5, 0, 4.5)}
	ctl._update_tool_visuals()
	check(not ctl.pin.is_empty() and Vector3i(ctl.pin["cell"]) == cell, "it stays pinned while you walk round it")
	check(r.eye().distance_to(Vector3(cell) + Vector3(0.5, 0.5, 0.5)) > Config.DIG_REACH + 1.5, "(further off than a normal place reaches)")
	ctl._secondary()
	check(m.world.get_cell(cell) == Blocks.ASPRING_XP and int(r.gadgets["aspring"]) == 2, "right click builds it in the ghost's cell, its way")
	check(ctl.pin.is_empty(), "and the pin is spent")
	# the server's own reach for a pinned build
	r.position = Vector3(ARENA) + Vector3(-11.5, 0, 0.5)
	check(m.try_place_pinned(r, ARENA + Vector3i(0, 0, 3), Vector3(1, 0, 0)) != "", "too far off: refused by the server")
	check(m.try_place_pinned(r, ARENA + Vector3i(-9, 0, 0), Vector3(0, -1, 0)) != "", "a facing that can't be: refused")
	r.position = Vector3(ARENA) + Vector3(-4.5, 0, 0.5)
	# clicking the ghost again unpins; so does putting the gizmo away
	ctl.aim = {"cell": ARENA + Vector3i(-2, -1, 3), "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(ARENA) + Vector3(-1.5, 0, 3.5)}
	ctl._primary_press()
	check(not ctl.pin.is_empty(), "pin a second one")
	var first_pin: Vector3i = ctl.pin["cell"]
	ctl.yaw = PI   # (looking away from the ghost, so the aim ray misses its cell)
	ctl.aim = {"cell": ARENA + Vector3i(-6, -1, -3), "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(ARENA) + Vector3(-5.5, 0, -2.5)}
	check(not ctl._aims_at_pin(), "(an aim that misses the pinned ghost)")
	ctl._primary_press()
	check(not ctl.pin.is_empty() and Vector3i(ctl.pin["cell"]) != first_pin and Vector3i(ctl.pin["cell"]) == ARENA + Vector3i(-6, 0, -3),
		"clicking somewhere else while a ghost is pinned moves the ghost there")
	ctl.yaw = 0.0
	ctl.aim = {"cell": ARENA + Vector3i(-6, -1, -3), "normal": Vector3i.UP, "id": Blocks.STONE, "point": Vector3(ARENA) + Vector3(-5.5, 0, -2.5)}
	ctl._primary_press()
	check(ctl.pin.is_empty(), "left click on the pinned ghost lets it go")
	ctl._primary_press()
	ctl.pick_pocket(0)
	ctl._update_tool_visuals()
	check(ctl.pin.is_empty() and not bool(GizmoArcView.preview.get("pinned", false)), "another pocket lets the pin go")
	# an enemy rat in your face: left click still bonks
	ctl.pick_pocket(3)
	for i in 8:
		if ctl.current() == "aspring":
			break
		ctl.flip(1)
	var foe := arena_rat(m, 1, "scout", Vector3(-4, 0, -1.5))
	ctl.yaw = 0.0
	ctl.pitch = 0.0
	check(ctl._lmb_digs(), "with an enemy rat close in front, left click bonks as ever")
	foe.position += Vector3(0, 0, -20)
	# snapping onto a placed gizmo's landing
	var land: Dictionary = GizmoArcs.path_for(m, cell, 0)
	var line: PackedVector3Array = land["lines"][0]
	var end := line[line.size() - 1]
	var snap := GizmoArcs.snap_to_landing(m, end + Vector3(0.9, 0, 0.6), Config.GHOST_SNAP, 0)
	check(not snap.is_empty() and Vector3(snap["dir"]).x > 0.3 and (snap["incoming"] as PackedVector3Array).size() >= 2,
		"near a placed spring's landing, a pin snaps onto that tile, arriving its way")
	check(GizmoArcs.snap_to_landing(m, end + Vector3(0, 0, 4.0), Config.GHOST_SNAP, 0).is_empty(), "further off, no snap")
	# the view: ghost gizmo, path, looping cheese; gone when unpinned
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(ARENA) + Vector3(0, 4, 6)
	cam.make_current()
	var v := GizmoArcView.new()
	v.m = m
	add_child(v)
	GizmoArcView.preview = {"cell": ARENA + Vector3i(-6, 0, 4), "block": Blocks.ASPRING_ZP, "pinned": true, "incoming": PackedVector3Array()}
	v._process(DT)
	check(v._pin_gizmo.visible and v._pin_lines.mesh != null and v._live.mesh == null, "pinned: a see-through gizmo and its gold / blue path (not the rainbow preview)")
	check(v._pin_run.size() > 3 and v._pin_hit > 0.0 and v._pin_hit < 0.6, "the ghost cheese drops onto it, then flies out")
	var pumped := false
	for i in int(Config.GHOST_LOOP / DT) + 4:
		v._process(DT)
		pumped = pumped or v._pin_gizmo.scale.y < 0.95
	check(v.pin_loops >= 1 and pumped, "it loops every %.1f s and the gizmo squashes as the cheese lands" % Config.GHOST_LOOP)
	check((v._pin_lines.material_override as StandardMaterial3D).no_depth_test == false, "depth-tested: terrain hides it")
	GizmoArcView.preview = {}
	v._process(DT)
	check(not v._pin_gizmo.visible and not v._pin_cheese.visible and not v._pin_lines.visible, "unpinned: all of it goes")
	remove_child(v)
	v.free()
	remove_child(cam)
	cam.free()
	remove_child(ctl)
	ctl.free()
	end(m)


func test_setup_page_fits() -> void:
	## Every Game Setup / Host a Game page fits across the fixed menu board:
	## no row is wider than the room on it (a row too wide pushed the sliders
	## and the seed box off the right edge).
	var menu := MainMenu.new()
	add_child(menu)
	var style := menu.board.get_theme_stylebox("panel")
	var room := UiKit.MENU_SIZE - (style.get_minimum_size() if style != null else Vector2.ZERO)
	var keep_mode := menu._mode
	for shot: String in ["race", "scrap", CaptureSystem.MODE, "menagerie", "host_race", "host_" + CaptureSystem.MODE, "host_menagerie"]:
		menu._mode = shot.trim_prefix("host_")
		menu._hosting = shot.begins_with("host_")
		menu._setup_page()
		var widest := 0.0
		for c in menu._page.get_children():
			widest = maxf(widest, (c as Control).get_combined_minimum_size().x)
		check(widest <= room.x, "%s: every row fits across (widest %.0f, room %.0f)" % [shot, widest, room.x])
		# (the height needs a laid-out page, wrapped text has none headless: tests/dev/setup_fit_probe checks it)
	menu._mode = keep_mode
	menu._hosting = false
	remove_child(menu)
	menu.free()


func test_goal_hint_lines() -> void:
	## Nothing aimed at: the context card says what to do next, in every mode,
	## and it changes with what you carry. Nothing in Free Build.
	var m := new_match()
	var r := m.spawn_rat(0, "digger", false)
	var a := GoalHint.line(m, r)
	check(a.begins_with(GoalHint.PREFIX) and "cheese" in a, "Cheese Race, empty paws: dig cheese (%s)" % a)
	r.carried = 1
	var b := GoalHint.line(m, r)
	check(b != a and "home" in b, "carrying: take it home (%s)" % b)
	r.carried = r.capacity()
	check("full" in GoalHint.line(m, r), "paws full says so")
	end(m)
	var ms := new_match({"mode": "scrap", "goal": 40})
	var rs := ms.spawn_rat(0, "digger", false)
	check("scrap" in GoalHint.line(ms, rs), "Scrap Race: mine scrap")
	rs.scrap_held = 12
	check("bank" in GoalHint.line(ms, rs), "Scrap Race, scrap in hand: bank it")
	end(ms)
	var mc := new_match({"mode": CaptureSystem.MODE})
	var rc := mc.spawn_rat(0, "digger", false)
	check("steal" in GoalHint.line(mc, rc), "Capture the Cheese: steal their wheel")
	mc.capture.wheels[0].state = CaptureSystem.LOOSE
	check("dropped wheel" in GoalHint.line(mc, rc), "your wheel loose: touch it home")
	end(mc)
	var mm := new_match({"mode": "menagerie"})
	var rm := mm.spawn_rat(0, "digger", false)
	mm.menagerie.night = false
	var day := GoalHint.line(mm, rm)
	mm.menagerie.night = true
	var night := GoalHint.line(mm, rm)
	check("night" in day and "vault" in night and day != night, "Menagerie: build by day, defend by night")
	end(mm)
	var mf := new_match({"mode": "free"})
	check(GoalHint.line(mf, mf.spawn_rat(0, "digger", false)) == "", "Free Build: no goal line")
	end(mf)


func test_got_you_card() -> void:
	## Caught by something: that player alone gets a hand note naming it and
	## how to avoid it, at most one every GOT_YOU_GAP seconds. Bots get none.
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var me := m.spawn_rat(0, "digger", false)
	var foe := m.spawn_rat(1, "digger", true)
	var notes: Array = []
	var hits: Array = []
	m.notice.connect(func(id: int, text: String) -> void: notes.append([id, text]))
	m.fx.connect(func(kind: String, _p: Vector3, data: Variant) -> void:
		if kind == "hit_from":
			hits.append(data))
	me.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	foe.position = me.position + Vector3(0.8, 0, 0)
	check(m.try_bonk(foe, me), "the bonk lands")
	check(notes.size() == 1 and int(notes[0][0]) == me.id and foe.display_name in String(notes[0][1]), "the victim is told who got them")
	check(hits.size() == 1 and int(hits[0][0]) == me.id and Vector3(hits[0][1]).is_equal_approx(foe.position), "and where the hit came from")
	foe.bonk_cd = 0.0
	foe.position = me.position + Vector3(0.8, 0, 0)
	m.try_bonk(foe, me)
	check(notes.size() == 1, "a second hit straight after adds no second note")
	m.time += Config.GOT_YOU_GAP + 0.1
	me.position = Vector3(ARENA) + Vector3(2.5, 0, 2.5)
	m.world.set_block(Vector3i(me.position.floor()), Blocks.TRAP_RED)
	m._check_rat_hazards(me, DT)
	check(notes.size() == 2 and "Snap Trap" in String(notes[1][1]), "an enemy Snap Trap names itself")
	me.bonk_cd = 0.0
	foe.position = Vector3(ARENA) + Vector3(-2.5, 0, -2.5)
	me.position = foe.position + Vector3(0.8, 0, 0)
	m.try_bonk(me, foe)
	check(notes.size() == 2, "a bot that's bonked gets no note")
	end(m)


func test_hit_direction_side() -> void:
	## The paper tear goes on the edge of the screen the hit came from.
	var yaw := 0.0   # (facing -Z)
	check(Hud.hit_side(yaw, Vector3(0, 0, -3)) == 0, "ahead: top")
	check(Hud.hit_side(yaw, Vector3(3, 0, 0)) == 1, "right")
	check(Hud.hit_side(yaw, Vector3(0, 0, 3)) == 2, "behind: bottom")
	check(Hud.hit_side(yaw, Vector3(-3, 0, 0)) == 3, "left")
	check(Hud.hit_side(PI / 2.0, Vector3(0, 0, -3)) == 1, "turned left a quarter: what was ahead is now on the right")


func test_bank_juice_fx() -> void:
	## Banking: cheese chips hop into the vault; the last hit on a cheese block
	## pops it into the digger's paws (only near us).
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var mv := MatchView.new()
	mv.m = m
	add_child(mv)
	var r := arena_rat(m, 0, "digger")
	mv.listener = r
	var meshes := func() -> int:
		return mv.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.mesh is BoxMesh).size()
	var before: int = meshes.call()
	m.fx.emit("deposit", r.position, 0)
	var chips: int = meshes.call() - before
	check(chips == (MatchView.BANK_CHIPS if Graphics.trails() else 2), "a bank throws its chips into the vault (%d)" % chips)
	before = meshes.call()
	m.fx.emit("break", r.position + Vector3(1, 0, 0), Blocks.CHEESE)
	check(meshes.call() == before + 1, "the cheese you dig out hops to your paws")
	before = meshes.call()
	m.fx.emit("break", r.position + Vector3(30, 0, 0), Blocks.CHEESE)
	check(meshes.call() == before, "someone else's, far off, doesn't")
	remove_child(mv)
	mv.free()
	end(m)


func test_cam_feel() -> void:
	## Camera feedback (CamFeel): trauma adds up and drains, the shake drawn is
	## trauma squared times the player's Camera shake setting, a punch widens
	## the view and eases back, and Reduced motion or 0% switches it all off.
	## Also the dig / bonk press buffer and the in-match Diorama blur's rules.
	var keep_shake: float = Config.get_value("camera_shake")
	var keep_motion: bool = Config.get_value("reduced_motion")
	var keep_blur: bool = Config.get_value("diorama_blur")
	var keep_gfx: String = Config.get_value("graphics")
	Config.set_value("camera_shake", 1.0)
	Config.set_value("reduced_motion", false)
	var f := CamFeel.new()
	check(f.shake() == 0.0 and f.offset() == Vector3.ZERO and f.roll() == 0.0 and f.fov_add() == 0.0, "at rest the view is still")
	f.add(0.5)
	check(is_equal_approx(f.shake(), 0.25), "the shake drawn is trauma squared (%.3f)" % f.shake())
	f.add(0.3)
	f.add(5.0)
	check(is_equal_approx(f.trauma, 1.0), "trauma adds up and stops at 1")
	var far := 0.0
	var jump := 0.0
	var last := f.offset()
	for i in 20:
		f.step(1.0 / 240.0)
		var o := f.offset()
		far = maxf(far, o.length())
		jump = maxf(jump, o.distance_to(last))
		last = o
	check(far > 0.02 and far <= Config.SHAKE_OFFSET * 1.5 + 0.001, "it moves the camera, never past its reach (%.3f of %.2f)" % [far, Config.SHAKE_OFFSET])
	check(jump < far * 0.5, "smoothly: no jump from one frame to the next (%.3f)" % jump)
	var t := 0.0
	while f.trauma > 0.0 and t < 5.0:
		f.step(DT)
		t += DT
	check(absf(t - 1.0 / Config.SHAKE_DECAY) < 0.2 and f.offset() == Vector3.ZERO, "and drains away in %.2f s" % t)
	f.punch(6.0)
	f.punch(2.0)
	check(is_equal_approx(f.fov_add(), 6.0), "a punch widens the view (the biggest one counts)")
	f.step(0.1)
	var after := f.fov_add()
	f.step(0.1)
	check(after < 6.0 * 0.5 and f.fov_add() < after, "and eases back, fastest at first (%.2f, then %.2f)" % [after, f.fov_add()])
	for i in 120:
		f.step(DT)
	check(f.fov_add() == 0.0, "all the way")
	check(is_equal_approx(CamFeel.falloff(0.0, 10.0), 1.0) and is_equal_approx(CamFeel.falloff(5.0, 10.0), 0.5) and CamFeel.falloff(12.0, 10.0) == 0.0, "nearer effects count for more")
	f.feel("boom", 1.0)
	check(is_equal_approx(f.trauma, float(Config.FEEL["boom"][0])) and is_equal_approx(f.fov_kick, float(Config.FEEL["boom"][1])), "a blast on top of you: its full row of Config.FEEL")
	var g := CamFeel.new()
	g.feel("boom", 0.2)
	check(g.trauma > 0.0 and g.fov_kick == 0.0, "a far one shakes a little and doesn't punch")
	g.feel("no_such_effect")
	g.feel("boom", 0.0)
	check(is_equal_approx(g.trauma, float(Config.FEEL["boom"][0]) * 0.2), "an effect with no row, or out of reach, does nothing")
	for kind: String in ["boom", "cat_slam", "impact", "thud", "hit", "pound", "sneezed", "vault_save", "clip_snap"]:
		var row: Array = Config.FEEL.get(kind, [])
		check(row.size() == 2 and float(row[0]) >= 0.0 and float(row[0]) <= 1.0 and float(row[1]) >= 0.0 and float(row[1]) <= 8.0, "%s has a row within bounds" % kind)
	# the player's setting
	Config.set_value("camera_shake", 0.5)
	check(is_equal_approx(f.shake(), 0.5 * f.trauma * f.trauma) and is_equal_approx(f.fov_add(), 0.5 * f.fov_kick), "Camera shake 50%: half of everything")
	Config.set_value("camera_shake", 0.0)
	check(f.shake() == 0.0 and f.offset() == Vector3.ZERO and f.fov_add() == 0.0, "0%: none")
	Config.set_value("camera_shake", 9.0)
	check(is_equal_approx(CamFeel.amount(), Config.SHAKE_MAX_SETTING), "never more than the slider's top")
	Config.set_value("reduced_motion", true)
	check(CamFeel.amount() == 0.0 and f.offset() == Vector3.ZERO and f.fov_add() == 0.0, "Reduced motion switches it off")
	Config.set_value("reduced_motion", false)
	Config.set_value("camera_shake", 1.0)
	check(SettingsPanel.shown_value("camera_shake", 1.25) == "125%", "the slider reads as a percentage")
	# the screen of a player near a blast, and the press buffer
	var m := new_match()
	var r := m.spawn_rat(0, "digger", false)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)
	var base := ctl.cam.fov
	ctl._on_fx("boom", r.position + Vector3(1, 0, 0), 2.0)
	check(ctl.feel.trauma > 0.5 and ctl.feel.fov_kick > 0.0, "a blast beside you shakes and punches your view")
	ctl._on_fx("boom", r.position + Vector3(60, 0, 0), 2.0)
	var had := ctl.feel.trauma
	var still := r.vel
	ctl._on_fx("bonk", r.position + Vector3(30, 0, 0), null)
	check(is_equal_approx(ctl.feel.trauma, had), "a far blast and someone else's bonk add nothing")
	check(m.rats.has(r) and r.vel == still and not m.over, "none of it touches the rat or the match")
	check(is_equal_approx(ctl._fov, base), "your own field of view is kept to return to")
	check(Config.ACTION_BUFFER > 0.05 and Config.ACTION_BUFFER <= 0.2 and ctl._dig_buf == 0.0, "a dig / bonk press is held for %.0f ms" % (Config.ACTION_BUFFER * 1000.0))
	remove_child(ctl)
	ctl.free()
	end(m)
	# the in-match tilt-shift: off unless asked for, never on Potato
	Config.set_value("diorama_blur", false)
	Config.set_value("graphics", "high")
	check(not DioramaBlur.wanted(), "Diorama blur is off unless the player asks")
	Config.set_value("diorama_blur", true)
	check(DioramaBlur.wanted() and DioramaBlur.taps() == 9, "on Papercraft it runs its 9-tap pass")
	var blur := DioramaBlur.new()
	add_child(blur)
	var hud_layer := Hud.new()
	check(blur.layer < hud_layer.layer and blur.visible, "and sits under the HUD's layer, so the HUD stays sharp")
	hud_layer.free()
	Config.set_value("graphics", "low")
	blur._process(DT)
	check(not DioramaBlur.wanted() and not blur.visible, "Potato never draws it, even switched on")
	remove_child(blur)
	blur.free()
	Config.set_value("graphics", keep_gfx)
	Config.set_value("diorama_blur", keep_blur)
	Config.set_value("camera_shake", keep_shake)
	Config.set_value("reduced_motion", keep_motion)


func test_score_roll() -> void:
	## The scoreboard's numbers count up to a new score over Hud.ROLL_TIME,
	## whether it is +1 cheese or a +30 Scrap Race bank, and never overshoot.
	var m := new_match()
	var h := Hud.new()
	h.m = m
	h.roll_scores(DT)
	check(h.shown_score(0) == 0 and h.shown_score(1) == 0, "starts at the real scores")
	m.scores[0] = 1
	m.scores[1] = 30
	h.roll_scores(DT)
	check(h.shown_score(1) > 0 and h.shown_score(1) < 30, "a big jump rolls, not snaps (%d)" % h.shown_score(1))
	var t := DT
	var top := 0
	while t < Hud.ROLL_TIME * 0.5:
		h.roll_scores(DT)
		t += DT
		top = maxi(top, h.shown_score(1))
	check(h.shown_score(1) > 5 and h.shown_score(1) < 25, "halfway through it is about halfway (%d)" % h.shown_score(1))
	while t < Hud.ROLL_TIME + 0.05:
		h.roll_scores(DT)
		t += DT
		top = maxi(top, h.shown_score(1))
	check(h.shown_score(0) == 1 and h.shown_score(1) == 30 and top <= 30, "both land on the score in time, no overshoot")
	m.scores[1] = 26
	for i in 60:
		h.roll_scores(DT)
	check(h.shown_score(1) == 26, "a score that drops (a raided vault) rolls down too")
	h.free()
	end(m)


func test_delivery_streak() -> void:
	## STREAK_COUNT banks inside STREAK_WINDOW seconds: spending scrap (never
	## score), a hand note and a fanfare; then it starts counting again.
	var m := new_match({"goal": 50})
	var r := m.spawn_rat(0, "digger", false)
	var notes: Array = []
	var fxs: Array = []
	m.notice.connect(func(_id: int, text: String) -> void: notes.append(text))
	m.fx.connect(func(kind: String, _p: Vector3, _d: Variant) -> void: fxs.append(kind))
	var scrap0 := r.scrap
	for i in Config.STREAK_COUNT:
		r.carried = 1
		m._deposit(r)
		m.time += 5.0
	check(r.scrap == scrap0 + Config.STREAK_SCRAP and m.scores[0] == Config.STREAK_COUNT, "a streak pays scrap, and the score is only the cheese")
	check(notes.any(func(t: String) -> bool: return "STREAK" in t) and fxs.has("streak"), "with a note and a fanfare")
	r.carried = 1
	m._deposit(r)
	check(r.scrap == scrap0 + Config.STREAK_SCRAP, "the next bank starts a new count")
	m.time += Config.STREAK_WINDOW + 1.0
	r.carried = 1
	m._deposit(r)
	m.time += Config.STREAK_WINDOW + 1.0
	r.carried = 1
	m._deposit(r)
	check(r.scrap == scrap0 + Config.STREAK_SCRAP, "banks far apart are no streak")
	end(m)


func test_rumble_events() -> void:
	## The controller buzzes for things that happen to you, not to others.
	check(MatchView.rumble_for("hit_from", 9.0, true).z > 0.0 and MatchView.rumble_for("hit_from", 0.0, false) == Vector3.ZERO, "a hit buzzes only its victim")
	check(MatchView.rumble_for("squish", 0.0, true).y > MatchView.rumble_for("bonk", 0.5).y, "a squish buzzes harder than a bonk")
	check(MatchView.rumble_for("deposit", 0.5).z > 0.0 and MatchView.rumble_for("deposit", 6.0) == Vector3.ZERO, "your own bank thumps; a teammate's across the base doesn't")
	check(MatchView.rumble_for("trap", 0.5).z > 0.0 and MatchView.rumble_for("cheese_out", 1.0).z > 0.0, "traps and freeing a cheese buzz")
	check(MatchView.rumble_for("boom", 20.0) == Vector3.ZERO and MatchView.rumble_for("nothing", 0.0) == Vector3.ZERO, "far blasts and other events are silent")
	var keep := bool(Config.get_value("vibration"))
	Config.set_value("vibration", false)
	Inputs.rumble(1.0, 1.0, 0.1)   # (with Vibration off this must do nothing, and not fail)
	Config.set_value("vibration", keep)


func test_bots_walk_straight() -> void:
	## On a planned route over open ground a bot heads straight for the
	## furthest waypoint it can walk to in a line, instead of zig-zagging a
	## cell at a time along the grid, and gets there sooner. It never cuts a
	## corner across lava, an enemy trap, a gizmo pad or a wall.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	var bot := m.spawn_rat(0, "scout", true)
	bot.position = Vector3(ARENA) + Vector3(-5.5, 0, -5.5)
	bot.gear = "shield"
	var b := brain_of(m, bot)
	b.retarget_t = 99.0
	run(m, 0.3)
	var goal_cell := ARENA + Vector3i(5, 0, 5)
	var goal := AABB(Vector3(goal_cell), Vector3(1, 2, 1))
	var p := BotPath.new(m, 0)
	b.path = p.find(bot.feet_cell(), goal, 8000)
	b.path_kinds = p.kinds.duplicate()
	b.path_i = 0
	b.path_mode = b.mode
	b._straight_i = -1
	b.want_plan = false
	b.plan_cd = 99.0
	check(b.path.size() >= 20, "a long diagonal route on the grid (%d steps)" % b.path.size())
	var diagonal := false
	var furthest := 0
	var t := 0.0
	while t < 8.0:
		b.retarget_t = 99.0
		b.plan_cd = 99.0
		m.step(DT)
		t += DT
		diagonal = diagonal or (absf(bot.wish.x) > 0.4 and absf(bot.wish.z) > 0.4)
		furthest = maxi(furthest, b._straight_i)
		if goal.has_point(bot.position + Vector3(0, 0.3, 0)):
			break
	check(diagonal and furthest >= 6, "it walks the diagonal straight (looked %d waypoints ahead)" % furthest)
	check(goal.has_point(bot.position + Vector3(0, 0.3, 0)) and t < 4.0, "and gets there in %.1f s" % t)
	# what a straight run must not cross
	bot.position = Vector3(ARENA) + Vector3(-5.5, 0, 0.5)
	bot.vel = Vector3.ZERO
	var to := ARENA + Vector3i(3, 0, 0)
	check(b._clear_run(to), "open floor: clear")
	m.world.set_block(ARENA + Vector3i(-1, -1, 0), Blocks.LAVA)
	check(not b._clear_run(to), "not over lava")
	m.world.set_block(ARENA + Vector3i(-1, -1, 0), Blocks.STONE)
	m.world.set_block(ARENA + Vector3i(0, 0, 0), ClassDefs.gadget_block("trap", 1, Vector3.FORWARD))
	check(not b._clear_run(to), "not through an enemy trap")
	m.world.set_block(ARENA + Vector3i(0, 0, 0), Blocks.AIR)
	m.world.set_block(ARENA + Vector3i(1, -1, 0), Blocks.SPRING)
	check(not b._clear_run(to), "not over a spring")
	m.world.set_block(ARENA + Vector3i(1, -1, 0), Blocks.STONE)
	m.world.set_block(ARENA + Vector3i(2, 1, 0), Blocks.STONE)
	check(not b._clear_run(to), "not under a low ceiling or into a wall")
	end(m)


func test_juice_pass() -> void:
	## The client-side feel pieces of the juice pass. All looks only: none of
	## them reads or writes a rat, the match or the network.
	# a damped spring: one small overshoot, then rest
	var x := 0.28
	var v := 0.0
	var lowest := 0.0
	var rebound := 0.0
	var t := 0.0
	while t < 1.2:
		var s := Juice.spring(x, v, 0.0, Config.SQUASH_HZ, Config.SQUASH_DAMPING, DT)
		x = s.x
		v = s.y
		lowest = minf(lowest, x)
		if lowest < 0.0:
			rebound = maxf(rebound, x)
		t += DT
	check(lowest < -0.01 and lowest > -0.1, "a landing squash overshoots a little past rest (%.3f)" % lowest)
	check(rebound < 0.01 and absf(x) < 0.005 and absf(v) < 0.05, "once (the bounce after it is under 1%%: %.4f), and is at rest within 1.2 s" % rebound)
	var stiff := Juice.spring(0.28, 0.0, 0.0, Config.SQUASH_HZ, 1.0, 0.25)
	check(stiff.x >= -0.001 and stiff.x < 0.28, "with no bounce (Reduced motion) it never passes rest (%.3f)" % stiff.x)
	var slow := Juice.spring(0.28, 0.0, 0.0, Config.SQUASH_HZ, Config.SQUASH_DAMPING, 5.0)
	check(absf(slow.x) < 0.3 and absf(slow.y) < 20.0, "a five-second frame does not blow it up")
	# hitstop: 30-60 ms by weight, held on the card, let go on time
	var beats_ok := true
	for kind: String in Config.HITSTOP:
		var beat := Juice.hitstop_for(kind)
		if beat < 0.03 or beat > 0.06:
			beats_ok = false
	check(beats_ok and Config.HITSTOP_MAX <= 0.06, "every beat of hitstop is 30 to 60 ms")
	check(Juice.hitstop_for("pound") > Juice.hitstop_for("hit"), "a Ground Slam holds longer than a bonk")
	check(is_equal_approx(Juice.hitstop_for("no such effect"), Config.HIT_HITSTOP), "an unlisted effect gets the plain beat")
	Juice.clear()
	check(not Juice.frozen(1000), "nothing is frozen at rest")
	Juice.hitstop(0.05, 1000)
	Juice.hitstop(0.01, 1000)
	check(Juice.frozen(1049) and not Juice.frozen(1050), "a hit freezes the rat cards for its beat, then lets go (the longer hold wins)")
	Juice.hitstop(9.0, 2000)
	check(not Juice.frozen(2000 + roundi(Config.HITSTOP_MAX * 1000.0)), "and never for longer than %d ms, whatever asks" % roundi(Config.HITSTOP_MAX * 1000.0))
	Juice.clear()
	# a launch: a row of its own in the feel table
	var keep_shake: float = Config.get_value("camera_shake")
	var keep_motion: bool = Config.get_value("reduced_motion")
	Config.set_value("camera_shake", 1.0)
	Config.set_value("reduced_motion", false)
	var f := CamFeel.new()
	f.feel("launch")
	check(f.trauma > 0.0 and f.trauma < float(Config.FEEL["hit"][0]) and f.fov_add() > 0.0, "a spring launch: a small shake (less than a bonk) and a wider view")
	Config.set_value("reduced_motion", true)
	check(f.shake() == 0.0 and f.fov_add() == 0.0, "none of it with Reduced motion")
	Config.set_value("camera_shake", keep_shake)
	Config.set_value("reduced_motion", keep_motion)
	# the scrap pool: one node, fixed room, nothing made a burst
	var pool := ScrapPool.new(32)
	add_child(pool)
	pool.set_process(false)
	var buffer_size := pool.multimesh.buffer.size()
	check(pool.multimesh.instance_count == 32 and pool.get_child_count() == 0 and not pool.visible, "the pool: room for 32 bits in one MultiMesh, hidden while empty")
	check(pool.burst(ScrapPool.CONFETTI, Vector3(0, 5, 0), Color.RED, 10) == 10 and pool.live == 10 and pool.visible, "a burst throws its bits")
	pool.burst(ScrapPool.SCRAP, Vector3(0, 5, 0), Color.BLUE, 30)
	pool.burst(ScrapPool.DUST, Vector3(0, 5, 0), Color.WHITE, 500)
	check(pool.live == 32 and pool.get_child_count() == 0 and pool.multimesh.instance_count == 32 and pool.multimesh.buffer.size() == buffer_size,
		"a chain of bursts reuses the oldest bits: no node, no growth (%d live)" % pool.live)
	pool.step(DT)
	var o := pool.place(0)
	check(pool.drawn_size(0) > 0.01 and o.distance_to(Vector3(0, 5, 0)) > 0.0 and o.distance_to(Vector3(0, 5, 0)) < 1.0, "the bits move out from the burst")
	t = 0.0
	while t < 2.0:
		pool.step(DT)
		t += DT
	check(pool.live == 0 and not pool.visible and pool.drawn_size(0) == 0.0, "and are gone, with the pool hidden, when their time is up")
	pool.free()
	var keep_gfx: String = Config.get_value("graphics")
	Config.set_value("graphics", "low")
	var small := ScrapPool.new()
	check(small.capacity == ScrapPool.POTATO_CAPACITY and Graphics.fx_amount(12) == 3, "Potato: a quarter of the room and a quarter of each burst")
	small.free()
	Config.set_value("graphics", keep_gfx)


func test_jump_grace() -> void:
	## Forgiving jumps: a press just after running off an edge is still a
	## ground jump (coyote time), one later is the double jump; a press just
	## before landing jumps on landing (jump buffer), one far too early doesn't.
	var m := new_match()
	flat_arena(m, ARENA, 8)
	for dx in range(-8, 1):
		for dz in range(-2, 3):
			for dy in 2:
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)   # a two-block step to run off
	var r := arena_rat(m, 0, "digger", Vector3(-1.0, 2.0, 0))
	run(m, 0.3)
	check(r.on_floor, "standing on the step")
	for late: float in [0.05, 0.25]:
		r.position = Vector3(ARENA) + Vector3(0.2, 2.0, 0.5)
		r.vel = Vector3.ZERO
		r.stamina = r.max_stamina()
		run(m, 0.1)
		r.wish = Vector3(1, 0, 0)
		var left := 0.0
		var guard := 0
		while r.on_floor and guard < 60:
			m.step(DT)
			guard += 1
		while left < late:
			m.step(DT)
			left += DT
		check(not r.on_floor and r.position.y < float(ARENA.y) + 2.0, "off the edge and falling (%.2f s)" % late)
		r.jump_pressed = true
		m.step(DT)
		if late < Config.COYOTE_TIME:
			check(not r.double_jumped and r.vel.y > 0.0, "%.2f s after the edge: still a ground jump" % late)
		else:
			check(r.double_jumped, "%.2f s after the edge: the double jump instead" % late)
		r.wish = Vector3.ZERO
		run(m, 1.0)
	# the jump buffer: no double jump left, falling onto the floor
	for early: float in [0.08, 0.35]:
		r.position = Vector3(ARENA) + Vector3(-4.5, 5.0, 0.5)
		r.vel = Vector3.ZERO
		r.jumps_left = 0
		r._air_dj = false
		r.on_floor = false
		var t := 0.0
		# fall until we are `early` seconds above the step (y = ARENA.y + 1)
		var floor_y := float(ARENA.y) + 2.0
		var guard := 0
		while guard < 200:
			var v := -r.vel.y
			var h := r.position.y - floor_y
			var tt := (-v + sqrt(v * v + 2.0 * Rat.GRAVITY * h)) / Rat.GRAVITY
			if tt <= early:
				break
			m.step(DT)
			guard += 1
		r.jump_pressed = true
		m.step(DT)
		var jumped := false
		while t < 0.4:
			m.step(DT)
			t += DT
			if r.vel.y > 3.0:
				jumped = true
				break
		if early < Config.JUMP_BUFFER:
			check(jumped, "pressed %.2f s before landing: jumps on landing" % early)
		else:
			check(not jumped, "pressed %.2f s before landing: too early, no jump" % early)
		run(m, 0.6)
	end(m)


func test_mantle_ledges() -> void:
	## Jumping at a 2-block wall with jump held pulls the rat up onto it;
	## without holding jump, at a 3-block wall or under a low ceiling it
	## doesn't. The rise stays inside anti-cheat's jump allowance.
	var m := new_match()
	for case: String in ["held", "tapped", "tall", "ceiling"]:
		flat_arena(m, ARENA, 8)
		var high := 3 if case == "tall" else 2
		for dz in range(-3, 4):
			for dy in high:
				for dx in range(2, 7):
					m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.STONE)
		if case == "ceiling":
			m.world.set_block(ARENA + Vector3i(1, 2, 0), Blocks.STONE)
		var r := arena_rat(m, 0, "digger", Vector3(1.0, 0, 0))
		r.vel = Vector3.ZERO
		run(m, 0.3)
		var y0 := r.position.y
		r.wish = Vector3(1, 0, 0)
		r.jump_pressed = true
		var peak := y0
		var pulled := false
		for i in int(1.0 / DT):
			r.jump_held = case != "tapped"
			m.step(DT)
			peak = maxf(peak, r.position.y)
			pulled = pulled or r.mantled
		var top := float(ARENA.y) + 2.0
		if case == "held":
			check(pulled and r.on_floor and r.position.y >= top - 0.01 and r.position.x > float(ARENA.x) + 2.0,
				"jump held at a 2-block wall: up and onto it (y %.2f, x %.2f)" % [r.position.y, r.position.x])
			check(peak - y0 < AntiCheat.JUMP_RISE, "the pull-up stays inside the jump allowance (%.2f)" % (peak - y0))
		else:
			check(not pulled and r.position.y < top - 0.5, "%s: no pull-up (y %.2f)" % [case, r.position.y])
		r.wish = Vector3.ZERO
		r.jump_held = false
		m.remove_rat(r)
	end(m)


func test_starter_goals() -> void:
	## A new player's first matches offer three starter goals; doing them all
	## (in any of those matches) earns the Starter Rat sticker, once.
	var path := Career.path
	Career.reset_for_tests(path)
	check(Career.starter_offered() and not Career.has_sticker(), "offered to a new player")
	check(Career.starter_line().begins_with("Starter goals (0 of 3)"), "none done yet: %s" % Career.starter_line())
	var r := Rat.new()
	r.stats = {"banked": 2, "placed": 5}
	var fresh := Career.record(r, false)
	check(not fresh.has("sticker:starter") and Career.starter_line().begins_with("Starter goals (2 of 3)"), "two done after a match")
	check(Career.starter_line().contains("[x] Bank a cheese") and Career.starter_line().contains("[ ] Bonk an enemy rat"), "ticks and boxes")
	r.stats = {"bonks": 1}
	fresh = Career.record(r, true)
	check(fresh.has("sticker:starter") and Career.has_sticker(), "the third earns the sticker")
	check(not Career.starter_offered(), "and the goals are no longer offered")
	fresh = Career.record(r, true)
	check(not fresh.has("sticker:starter"), "the sticker is awarded once")
	# missed in the first matches: no longer offered, no sticker
	Career.reset_for_tests(path)
	r.stats = {}
	for i in Career.STARTER_GAMES:
		Career.record(r, false)
	r.stats = {"banked": 1, "placed": 1, "bonks": 1}
	fresh = Career.record(r, false)
	check(not Career.starter_offered() and not Career.has_sticker() and not fresh.has("sticker:starter"), "after %d matches the goals stop" % Career.STARTER_GAMES)
	r.free()
	Career.reset_for_tests(path)


func test_underdog_bonus() -> void:
	## Underdog (a Modifier, off by default): a team 3 or more behind gets +1
	## scrap each every 10 s; a close score pays nobody.
	var off := new_match()
	check(not off.has_mutator("underdog") and not Mutators.MODIFIERS.is_empty() and Mutators.MODIFIERS.has("underdog"), "a Modifier, off unless chosen")
	end(off)
	var m := new_match({"mutators": ["underdog"]})
	flat_arena(m, ARENA, 8)
	var a := arena_rat(m, 0, "digger")
	var b := arena_rat(m, 1, "digger", Vector3(3, 0, 0))
	a.scrap = 0
	b.scrap = 0
	m.scores = [0, 2]
	check(m.extras.pay_underdog() == -1 and a.scrap == 0, "2 behind: no bonus")
	m.scores = [0, 3]
	check(m.extras.pay_underdog() == 0 and a.scrap == Config.UNDERDOG_SCRAP and b.scrap == 0, "3 behind: the team behind gets +%d each" % Config.UNDERDOG_SCRAP)
	var s0 := a.scrap
	run(m, Config.UNDERDOG_EVERY + 0.2)
	check(a.scrap >= s0 + Config.UNDERDOG_SCRAP and b.scrap == 0, "paid every %d s while behind (%d)" % [int(Config.UNDERDOG_EVERY), a.scrap])
	m.scores = [5, 1]
	check(m.extras.underdog_team() == 1, "the other way round: the other team")
	end(m)


func test_cheese_rush() -> void:
	## Cheese Rush (a Modifier, off by default): twice a match, for 30 s, every
	## cheese banked counts double.
	var m := new_match({"mutators": ["cheese_rush"], "goal": 50})
	flat_arena(m, ARENA, 8)
	var r := arena_rat(m, 0, "digger")
	r.carried = 1
	m._deposit(r)
	check(m.scores[0] == 1, "before the rush a cheese counts once")
	m.time = Config.RUSH_AT[0]
	run(m, 0.1)
	check(m.extras.rush_on() and m.extras.rushes == 1, "the first rush starts on time")
	r.carried = 2
	m._deposit(r)
	check(m.scores[0] == 5, "during it 2 cheese count as 4 (%d)" % m.scores[0])
	run(m, Config.RUSH_TIME + 0.2)
	check(not m.extras.rush_on(), "it ends after %d s" % int(Config.RUSH_TIME))
	r.carried = 1
	m._deposit(r)
	check(m.scores[0] == 6, "and banking counts once again")
	m.time = Config.RUSH_AT[1]
	run(m, 0.1)
	check(m.extras.rushes == 2 and m.extras.rush_on(), "a second rush later")
	end(m)
	var off := new_match()
	off.time = Config.RUSH_AT[0]
	run(off, 0.1)
	check(not off.extras.rush_on(), "no rush unless the Modifier is on")
	end(off)


func test_best_delivery_recorded() -> void:
	## The server keeps the match's best Cheese Express delivery (most bonus
	## scrap) with a sampled trail; it survives the trip to a client, junk is
	## refused, and the Results card sketches it.
	var m := new_match({"goal": 20})
	flat_arena(m, ARENA)
	var me := arena_rat(m, 0, "builder")
	check(m.best_delivery.is_empty(), "nothing before a delivery")
	var home := CheeseExpress.base_spot(0) + Vector3(0, 1.0, 0)
	var start := home + Vector3(40, 0, 20)
	var p := m.spawn_pickup("cheese", start, Vector3.ZERO)
	p.from_team = 0
	p.from_rat = me.id
	for k in 4:
		CheeseExpress.touch(m, p, Vector3i(k, 1, 1))
	for k in 12:   # (its run home, a step at a time)
		p.pos = start.lerp(home, float(k + 1) / 13.0)
		CheeseExpress.watch(p, CheeseExpress.PATH_EVERY + 0.01)
	p.pos = home
	var scrap := CheeseExpress.bank(m, p, 0)
	var bd := m.best_delivery
	check(not bd.is_empty() and int(bd["scrap"]) == scrap and int(bd["gizmos"]) == 4 and int(bd["team"]) == 0, "recorded: %s" % str(bd.get("scrap")))
	check(String(bd["who"]) == me.display_name, "with who sent it")
	var path: PackedVector2Array = bd["path"]
	check(path.size() >= 10 and path[0].distance_to(Vector2(start.x, start.z)) < 0.01 and path[path.size() - 1].distance_to(Vector2(home.x, home.z)) < 0.01,
		"and its trail from start to base (%d points)" % path.size())
	# a smaller delivery does not replace it
	var q := m.spawn_pickup("cheese", home + Vector3(4, 0, 0), Vector3.ZERO)
	q.from_team = 0
	CheeseExpress.touch(m, q, Vector3i(9, 1, 1))
	q.pos = home
	CheeseExpress.bank(m, q, 0)
	check(int(m.best_delivery["scrap"]) == scrap, "a smaller one doesn't replace it")
	# a long run keeps at most PATH_MAX points
	var long := m.spawn_pickup("cheese", start, Vector3.ZERO)
	CheeseExpress.touch(m, long, Vector3i(20, 1, 1))
	for k in 200:
		long.pos = start + Vector3(float(k) * 0.5, 0, 0)
		CheeseExpress.watch(long, CheeseExpress.PATH_EVERY + 0.01)
	check(long.express_path.size() <= CheeseExpress.PATH_MAX, "a long trail is thinned (%d points)" % long.express_path.size())
	CheeseExpress.clear(long)
	check(long.express_path.is_empty(), "picked up: the trail is gone")
	# the wire: a client takes a good one and refuses junk
	var c := new_match()
	c.apply_best_delivery(bytes_to_var(var_to_bytes(bd)))
	check(int(c.best_delivery.get("scrap", -1)) == scrap and (c.best_delivery["path"] as PackedVector2Array).size() == path.size(), "a client gets it with the ending")
	c.apply_best_delivery({"team": 0, "scrap": "lots", "gizmos": 1, "dist": 3, "path": path})
	check(c.best_delivery.is_empty(), "a malformed one is refused")
	var huge := PackedVector2Array()
	huge.resize(500)
	c.apply_best_delivery({"team": 0, "scrap": 1, "gizmos": 1, "dist": 3, "path": huge})
	check(c.best_delivery.is_empty(), "so is an oversized trail")
	# the Results card
	var card := ResultsScreen.best_card(bd)
	var sketch: DeliverySketch = card.find_children("*", "DeliverySketch", true, false)[0]
	check(sketch.path.size() == path.size(), "the card sketches the trail")
	var a := DeliverySketch.to_local_point(Vector2(0, 0), Vector2(200, 150))
	var b := DeliverySketch.to_local_point(Vector2(VoxelWorld.SX, VoxelWorld.SZ), Vector2(200, 150))
	check(a == Vector2(DeliverySketch.PAD, DeliverySketch.PAD) and b == Vector2(200 - DeliverySketch.PAD, 150 - DeliverySketch.PAD), "the map fits the sketch")
	check(ResultsScreen.best_line(bd).contains("4 gizmos") and ResultsScreen.best_line(bd).contains("+%d\u00a0scrap" % scrap), ResultsScreen.best_line(bd))
	card.free()
	end(c)
	end(m)


func test_scout_midair_catch() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var s := arena_rat(m, 0, "scout")
	run(m, 0.2)
	# a cheese resting on the floor: no boost
	s.stamina = 40.0
	m.spawn_pickup("cheese", s.center() + Vector3(0.3, -0.5, 0), Vector3.ZERO)
	run(m, 0.3)
	check(s.carried == 1 and s.catch_t == 0.0, "a ground pickup gives no Midair Catch Boost")
	# a cheese falling past the Scout's head: the boost
	s.carried = 0
	s.stamina = 40.0
	var base := s.move_speed()
	var p := m.spawn_pickup("cheese", s.center() + Vector3(0, 0.6, 0), Vector3(0, -2.0, 0))
	check(m.pickup_airborne(p), "a cheese in the air reads as airborne")
	run(m, 0.1)
	check(s.carried == 1 and s.catch_t > 2.0, "a midair catch starts the boost")
	check(is_equal_approx(s.stamina, 40.0 + Config.SCOUT_CATCH_STAMINA) or s.stamina > 69.0, "a midair catch gives stamina")
	var boosted := s.move_speed()
	var keep := s.catch_t
	s.catch_t = 0.0
	base = s.move_speed()   # (the same load of cheese, no boost)
	s.catch_t = keep
	check(boosted > base * 1.2, "a midair catch speeds the Scout up (%.2f vs %.2f)" % [boosted, base])
	# with a Relay Boost too, the bigger one counts (no stacking)
	s.relay_t = 1.0
	var both := s.move_speed()
	s.catch_t = 0.0
	check(is_equal_approx(both, s.move_speed()), "Relay Boost and Midair Catch Boost don't stack")
	# full stamina stays full
	s.carried = 0
	s.stamina = s.max_stamina()
	m.spawn_pickup("cheese", s.center() + Vector3(0, 0.6, 0), Vector3(0, -2.0, 0))
	run(m, 0.1)
	check(s.stamina <= s.max_stamina(), "stamina is clamped to the full bar")
	# other classes get nothing
	var d := arena_rat(m, 0, "digger", Vector3(3, 0, 0))
	run(m, 0.2)
	m.spawn_pickup("cheese", d.center() + Vector3(0, 0.6, 0), Vector3(0, -2.0, 0))
	run(m, 0.1)
	check(d.carried == 1 and d.catch_t == 0.0, "only Scouts get the Midair Catch Boost")
	end(m)


func test_saboteur_prices_and_free_tnt() -> void:
	var m := new_match()
	flat_arena(m, ARENA)
	var s := arena_rat(m, 0, "saboteur")
	var dg := arena_rat(m, 0, "digger", Vector3(2, 0, 0))
	check(m.price(s, "tnt") == 5 and m.price(s, "impulse") == 5 and m.price(s, "trap") == 3, "Saboteur pays 5 / 5 / 3")
	check(m.price(dg, "tnt") == 8 and m.price(dg, "impulse") == 8 and m.price(dg, "trap") == 5, "other classes pay full price")
	var mad := new_match({"mutators": ["tnt_madness"]})
	var s2 := mad.spawn_rat(0, "saboteur", false)
	var d2 := mad.spawn_rat(0, "digger", false)
	check(mad.price(s2, "tnt") == 1 and mad.price(d2, "tnt") == 2, "TNT Madness quarters the class price too (min 1)")
	check(mad.price(s2, "impulse") == 5, "TNT Madness leaves grenades alone")
	end(mad)
	# the free Mobile TNT (X)
	run(m, 0.2)
	s.gadgets["dynamite"] = 0
	check(String(s.cls["abilities"][1][0]) == "free_tnt", "Saboteur's second ability is the free Mobile TNT")
	var before := m.dynamite.sticks.size()
	check(m.use_ability(s, 1, {}, Vector3(0, 0.3, -1)) == "", "free Mobile TNT throws with none in the pack")
	check(m.dynamite.sticks.size() == before + 1 and int(s.gadgets.get("dynamite", 0)) == 0, "a stick flies and the pack is untouched")
	check(is_equal_approx(s.stamina, s.max_stamina() - Config.SABOTEUR_TNT_STAMINA), "it costs stamina")
	check(m.use_ability(s, 1, {}, Vector3(0, 0.3, -1)).ends_with("recharging"), "then it recharges")
	run(m, Config.SABOTEUR_TNT_CD + 0.2)
	s.stamina = s.max_stamina()
	# the global cap on sticks in the air
	while m.dynamite.sticks.size() < Config.DYNAMITE_MAX_ACTIVE:
		m.dynamite.spawn(Vector3(ARENA) + Vector3(0, 3, 0), Vector3.ZERO, -1)
	check(m.use_ability(s, 1, {}, Vector3(0, 0.3, -1)) != "", "the free throw respects the airborne cap")
	check(float(s.ability_cd[1]) == 0.0, "a refused throw doesn't start the cooldown")
	end(m)


func test_abandoned_lines_work() -> void:
	## Every Abandoned Gizmos recipe, finished with its missing pieces, carries a
	## cheese dropped at its start all the way through: past its last piece (or
	## thrown off it), on an Express run with a gizmo for every piece it rode.
	## Unfinished, the same cheese stops at the first gap.
	for i in AbandonedGizmos.RECIPES.size():
		for dir: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 0, -1)]:
			for finished: bool in [true, false]:
				var r: Dictionary = AbandonedGizmos.RECIPES[i]
				var m := new_match()
				flat_arena(m, ARENA, 14)
				var n := int(r["len"])
				var start := ARENA - dir * 3
				var line: Array = []
				for k in n:
					line.append(start + dir * k)
				for e: Array in AbandonedGizmos.pieces(r, line, dir, finished):
					m.world.set_block(e[0], int(e[1]))
				var drop := Vector3(start + dir * int(r["start"])) + Vector3(0.5, 0.4, 0.5)
				var p := m.spawn_pickup("cheese", drop, Vector3.ZERO)
				var far := -INF
				var high := 0.0
				for t in 300:   # (5 s)
					run(m, DT)
					if not m.pickups.has(p):
						break
					far = maxf(far, (p.pos - Vector3(start) - Vector3(0.5, 0, 0.5)).dot(Vector3(dir)))
					high = maxf(high, p.pos.y - start.y)
				var through := far > float(n) - 0.6
				if finished:
					check(through and p.express, "%s (%s), finished: the cheese goes all the way (%.1f of %d, %.1f up, express %s)" % [r["name"], dir, far, n, high, p.express])
				else:
					check(not through, "%s (%s), unfinished: the cheese stops at the gap (%.1f of %d)" % [r["name"], dir, far, n])
				end(m)


func test_abandoned_gizmos() -> void:
	## The Abandoned Gizmos modifier: 2-4 half-finished gizmo lines per half,
	## seeded, turned 180 degrees onto the other half, on open plain ground
	## (never a base, liquid or drop pad, never closing a path), each with a gap
	## to fill. Nobody's: either team uses them, no hijack, tape claims one.
	## Cheese Race and Scrap Race only.
	check(Mutators.MODIFIERS.has(AbandonedGizmos.ID) and Mutators.NAMES.has(AbandonedGizmos.ID)
		and String(Mutators.BLURBS[AbandonedGizmos.ID]).begins_with("Pre-built, half-finished gizmo lines"), "a Modifier with its name and blurb")
	var sets: Array = []
	for sd: int in [4242, 77, 913]:
		var m := new_match({"seed": sd, "mutators": [AbandonedGizmos.ID], "moon_cheese": true})
		check(m.abandoned_on() and m.abandoned_lines >= AbandonedGizmos.PER_HALF_MIN and m.abandoned_lines <= AbandonedGizmos.PER_HALF_MAX,
			"seed %d: %d lines on each half" % [sd, m.abandoned_lines])
		var bad := []
		var half := 0
		for c: Vector3i in m.abandoned:
			var id := m.world.get_cell(c)
			var o := MapGenerator.rot_cell(c)
			if not m.abandoned.has(o) or m.world.get_cell(o) != Blocks.rotate180(id):
				bad.append("not mirrored %s" % c)
			if not Blocks.tapeable(id) or m.gizmo_team.has(c) or m.tape_team(c) != -1:
				bad.append("not a neutral gizmo %s" % c)
			for t in 2:
				var b := MapGenerator.base_center(t)
				if Vector2(c.x + 0.5, c.z + 0.5).distance_to(Vector2(b.x, b.z)) < AbandonedGizmos.BASE_CLEAR:
					bad.append("by a base %s" % c)
			if not AbandonedGizmos.ground_ok(m.world.get_cell(c - Vector3i(0, 1, 0))):
				bad.append("not on plain ground %s" % c)
			for s: Vector3 in m.moon.spots:
				if Vector2(c.x + 0.5, c.z + 0.5).distance_to(Vector2(s.x, s.z)) < AbandonedGizmos.PAD_CLEAR:
					bad.append("on a drop pad %s" % c)
			if c.x < MapGenerator.HALF:
				half += 1
		for g: Vector3i in m.abandoned_gaps:
			if m.world.get_cell(g) != Blocks.AIR or not AbandonedGizmos._walkable(m.world, g):
				bad.append("gap not open %s" % g)
		check(bad.is_empty() and half * 2 == m.abandoned.size() and not m.abandoned_gaps.is_empty(),
			"seed %d: %d gizmos, mirrored, neutral, on plain ground, clear of bases and pads, with %d gaps to fill %s" % [sd, m.abandoned.size(), m.abandoned_gaps.size(), str(bad.slice(0, 4))])
		var key := m.abandoned.keys()
		key.sort()
		sets.append(key)
		if sd == 4242:
			# a cheese set on an abandoned belt starts an Express run that's nobody's (no hijack whoever banks it)
			var belt := Vector3i(-1, -1, -1)
			for c: Vector3i in m.abandoned:
				if Blocks.is_conveyor(m.world.get_cell(c)):
					belt = c
					break
			if belt.x >= 0:
				var p := m.spawn_pickup("cheese", Vector3(belt) + Vector3(0.5, 0.3, 0.5), Vector3.ZERO)
				for i in 30:
					m.step(DT)
				check(p.express and p.express_team == -1, "a cheese on an abandoned belt rides it into Express, nobody's run")
			# the snapshot round trip
			var copy := new_match()
			copy.abandoned_apply(m.abandoned_packed())
			check(copy.abandoned.size() == m.abandoned.size() and copy.reinforced_ver > 0, "clients get the abandoned gizmos from the snapshot")
			end(copy)
			# taping one claims it for your team
			var c0: Vector3i = m.abandoned.keys()[0]
			var r := m.spawn_rat(1, "builder", false)
			r.position = Vector3(c0) + Vector3(1.5, 0.0, 0.5)
			r.gadgets["tape"] = 1
			check(m.apply_tape(r, c0) == "" and not m.abandoned.has(c0) and int(m.gizmo_team.get(c0, -1)) == 1, "taping an abandoned gizmo makes it that team's")
			check(not BotPath.new(m, 0).diggable(m.abandoned.keys()[0]), "bots leave abandoned gizmos for players to finish")
		end(m)
	check(sets[0] != sets[1] and sets[1] != sets[2], "each seed lays different lines")
	for mode: String in ["free", "lobby"]:
		var f := new_match({"mode": mode, "mutators": [AbandonedGizmos.ID]})
		check(not f.abandoned_on() and f.abandoned.is_empty(), "nothing in %s" % mode)
		end(f)
	var scrap := new_match({"mode": "scrap", "mutators": [AbandonedGizmos.ID]})
	check(scrap.abandoned_on() and not scrap.abandoned.is_empty(), "a Scrap Race gets them too")
	end(scrap)


func test_gizmo_durability_and_refund() -> void:
	## A team's transport gizmo takes the other team GIZMO_HITS_ENEMY (12)
	## digs, 24 taped; its own team the usual hit or two. A bare one still
	## goes in any blast; a taped one outlasts one Mobile TNT. When the other
	## side breaks it (a rat, their blast, a machine) its builder gets its
	## whole price back; never when its own team does.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var mate := arena_rat(m, 0, "scout", Vector3(-1, 0, 1))
	var foe := arena_rat(m, 1, "scout", Vector3(-2, 0, 0))
	var notes: Array = []
	m.notice.connect(func(id: int, text: String) -> void: notes.append([id, text]))
	var seen := rube_fx(m)
	var cell := ARENA + Vector3i(1, 0, 0)
	var put := func() -> void:
		rube_place(m, r, "spring", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	var digs := func(who: Rat) -> int:
		var n := 0
		who.position = Vector3(cell) + Vector3(-1.0, 0, 0.5)
		while m.world.get_cell(cell) != Blocks.AIR and n < 60:
			who.dig_cd = 0.0
			m.try_dig(who, cell)
			n += 1
		return n
	put.call()
	var id := m.world.get_cell(cell)
	var base := int(Blocks.HITS[id])
	var price := Match.gizmo_price(id)
	var item := ClassDefs.shop_item("spring")
	check(id == Blocks.SPRING and price == maxi(1, roundi(float(item["cost"]) / float(item["qty"]))) and price > 0, "a spring, worth %d scrap" % price)
	check(Config.GIZMO_HITS_ENEMY == 12 and m.hits_for(foe, cell, id) == 12 and m.hits_for(r, cell, id) == base and m.hits_for(mate, cell, id) == base and base <= 2,
		"12 digs for the other team, %d for its own" % base)
	check(m.hits_for(null, cell, id) == base, "a bare gizmo still goes in a blast")
	# the other team digs it out: 12 digs, the builder is refunded, the note and the till
	r.scrap = 0
	foe.scrap = 0
	var foe_had := int(foe.gadgets.get("spring", 0))
	var n := int(digs.call(foe))
	check(n == 12 and m.world.get_cell(cell) == Blocks.AIR, "an enemy rat needs 12 digs (%d)" % n)
	check(int(foe.gadgets.get("spring", 0)) == foe_had, "the breaker does not also pocket the gizmo (one payout a break)")
	check(r.scrap == price and foe.scrap == 0 and seen.has("refund"), "its builder gets the whole price back (%d of %d)" % [r.scrap, price])
	check(notes.any(func(e: Array) -> bool: return int(e[0]) == r.id and String(e[1]) == "+%d SCRAP REFUNDED (GIZMO BROKEN)" % price),
		"and is told so, on their own hand note: %s" % str(notes))
	check(not m.gizmo_owner.has(cell) and not m.gizmo_team.has(cell), "the broken gizmo is forgotten")
	# its own team takes it back: no refund (no farming)
	for who: Rat in [r, mate]:
		put.call()
		r.scrap = 0
		who.gadgets.erase("spring")
		var own_n := int(digs.call(who))
		check(own_n == base and r.scrap == 0 and int(who.gadgets.get("spring", 0)) == 1, "%s digs it up in %d: the spring back, no scrap" % ["its builder" if who == r else "a teammate", own_n])
	# its own team's blast: no refund; the other team's, or a machine's: refund
	put.call()
	r.scrap = 0
	m.blast(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, mate.id, {}, true)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == 0, "blown up by its own team: nothing back")
	flat_arena(m, ARENA, 14)
	put.call()
	m.blast(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, foe.id, {}, true)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == price and m.hit_team == -1, "blown up by the other team: refunded (%d)" % r.scrap)
	flat_arena(m, ARENA, 14)
	put.call()
	r.scrap = 0
	m.damage_block(null, cell, 6, true)   # (a Menagerie machine's bite)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == price, "chewed up by a machine: refunded")
	# taped: 24 digs, and it outlasts one Mobile TNT (not two)
	put.call()
	r.gadgets["tape"] = 1
	check(m.apply_tape(r, cell) == "" and m.hits_for(foe, cell, id) == 24 and m.hits_for(r, cell, id) == base, "taped: 24 digs for the other team, its own as before")
	m.blast(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, foe.id, {}, true)
	check(m.world.get_cell(cell) == Blocks.SPRING and m.reinforced.has(cell), "a taped gizmo outlasts one Mobile TNT")
	r.scrap = 0
	m.blast(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.DYNAMITE_RADIUS, Config.DYNAMITE_POWER, foe.id, {}, true)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == price, "a second one breaks it (and its builder is refunded)")
	flat_arena(m, ARENA, 14)
	put.call()
	r.gadgets["tape"] = 1
	m.apply_tape(r, cell)
	n = int(digs.call(foe))
	check(n == 24, "an enemy rat digs a taped one out in 24 (%d)" % n)
	# nobody's gizmo (built into the map): the block's own hits, no refund
	m.world.set_block(cell, Blocks.SPRING)
	r.scrap = 0
	check(m.hits_for(foe, cell, Blocks.SPRING) == base and int(digs.call(foe)) == base and r.scrap == 0, "nobody's spring: the usual hits, nobody refunded")
	# Free Build: nothing to refund
	var fb := new_match({"mode": "free"})
	flat_arena(fb, ARENA, 8)
	var b0 := arena_rat(fb, 0, "scout", Vector3(-1, 0, 0))
	var b1 := arena_rat(fb, 1, "scout", Vector3(-2, 0, 0))
	rube_place(fb, b0, "spring", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	var before := b0.scrap
	fb.damage_block(b1, cell, 99)
	check(fb.world.get_cell(cell) == Blocks.AIR and b0.scrap == before, "Free Build (everything is free): no refund")
	end(fb)
	end(m)


func test_siege_vs_gizmos() -> void:
	## The Scrap Cannon, Wrecking Crane and Bulldozer hit a team's gizmo far
	## harder than terrain: a cannonball 12 (a bare gizmo in one, a taped one
	## in two), a crane swing 12-16, a blade 8 a pulse.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(-3, 0, 0))
	var cell := ARENA + Vector3i(2, 0, 0)
	var stone := ARENA + Vector3i(2, 0, 3)
	m.world.set_block(stone, Blocks.STONE)
	var put := func(taped: bool) -> void:
		flat_arena(m, ARENA, 14)
		m.world.set_block(stone, Blocks.STONE)
		rube_place(m, r, "spring", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0))
		if taped:
			r.gadgets["tape"] = 1
			m.apply_tape(r, cell)
	put.call(false)
	check(Config.CANNON_GIZMO_HIT == 12 and Config.CRANE_GIZMO_HIT == 12 and Config.CRANE_GIZMO_HIT_MAX == 16 and Config.DOZER_GIZMO_HIT == 8, "the tunables: 12, 12-16, 8")
	check(m.gizmo_hit(cell, Config.CANNON_HIT, Config.CANNON_GIZMO_HIT) == 12 and m.gizmo_hit(stone, Config.CANNON_HIT, Config.CANNON_GIZMO_HIT) == Config.CANNON_HIT,
		"the bonus is for a team's gizmo only: stone takes the usual %d" % Config.CANNON_HIT)
	# a cannonball: straight on it
	var shot := func(at: Vector3i) -> void:
		var s := SiegeSystem.Shot.new()
		s.pos = Vector3(at) + Vector3(0.5, 0.5, 0.5)
		s.owner = foe.id
		s.team = foe.team
		m.siege._impact(s)
	r.scrap = 0
	shot.call(cell)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == Match.gizmo_price(Blocks.SPRING), "one cannonball breaks a bare gizmo (and its builder is refunded)")
	put.call(false)
	shot.call(cell + Vector3i(1, 0, 1))   # (beside it: the splash)
	check(m.world.get_cell(cell) == Blocks.AIR, "so does one landing beside it (the splash)")
	put.call(true)
	shot.call(cell)
	check(m.world.get_cell(cell) == Blocks.SPRING, "a taped gizmo takes one cannonball...")
	shot.call(cell)
	check(m.world.get_cell(cell) == Blocks.AIR, "...and goes with the second")
	# the blade: 8 a pulse
	put.call(false)
	check(not m.damage_block(foe, cell, m.gizmo_hit(cell, Config.DOZER_HIT, Config.DOZER_GIZMO_HIT), true), "a bare gizmo outlasts one pulse of the blade")
	check(m.damage_block(foe, cell, m.gizmo_hit(cell, Config.DOZER_HIT, Config.DOZER_GIZMO_HIT), true), "the second pulse breaks it")
	put.call(true)
	var pulses := 0
	while m.world.get_cell(cell) != Blocks.AIR and pulses < 9:
		m.damage_block(foe, cell, m.gizmo_hit(cell, Config.DOZER_HIT, Config.DOZER_GIZMO_HIT), true)
		pulses += 1
	check(pulses == 3, "a taped one takes three pulses (%d)" % pulses)
	# the ball: 12 breaks a bare one, a taped one takes two swings
	put.call(false)
	check(m.damage_block(foe, cell, m.gizmo_hit(cell, SiegeSystem.ball_power(Blocks.SPRING), Config.CRANE_GIZMO_HIT), true), "a wrecking-ball swing breaks a bare gizmo")
	put.call(true)
	check(not m.damage_block(foe, cell, m.gizmo_hit(cell, SiegeSystem.ball_power(Blocks.SPRING), Config.CRANE_GIZMO_HIT_MAX), true) \
		and m.damage_block(foe, cell, m.gizmo_hit(cell, SiegeSystem.ball_power(Blocks.SPRING), Config.CRANE_GIZMO_HIT), true), "a taped one takes two")
	# its own team's machines: no bonus needed, and no refund
	put.call(false)
	r.scrap = 0
	m.damage_block(r, cell, m.gizmo_hit(cell, Config.DOZER_HIT, Config.DOZER_GIZMO_HIT), true)
	check(m.world.get_cell(cell) == Blocks.AIR and r.scrap == 0, "your own blade through your own gizmo: no refund")
	end(m)


func test_grape_jam_jar() -> void:
	## The Grape Jam Jar: 2 for 6 scrap, thrown like White-Out. Where it
	## shatters, the other team's gizmos within 2 blocks do nothing for 10 s
	## (they are not hurt); one bonk from their own team wipes one clean. The
	## other team's rats there get sticky paws for 4 s; the jammed team gets a
	## pin and a callout, rate-limited.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))       # (the builder)
	var mate := arena_rat(m, 0, "scout", Vector3(8, 0, 6))     # (far from the splash)
	var foe := arena_rat(m, 1, "scout", Vector3(-4, 0, 0))     # (the thrower)
	var foe2 := arena_rat(m, 1, "scout", Vector3(1, 0, 1))     # (the thrower's teammate, in the splash)
	var it := ClassDefs.shop_item("jam")
	check(int(it.get("cost", 0)) == 6 and int(it.get("qty", 0)) == 2 and ClassDefs.GADGETS.has("jam") and PlayerController.GIZMOS.has("jam") and Config.STACK_MAX == 10,
		"Grape Jam Jar x2 for 6 scrap, in the Gizmos pocket, 10 to a stack")
	check(IconSheet.IDS.has("jam") and PawProps.make("jam", 0, Color.RED) != null, "it has an icon and a jar to hold")
	foe.gadgets["jam"] = 2
	check(m.try_place_gadget(foe, ARENA + Vector3i(1, 0, 0), "jam") != "", "a jar is thrown, not placed")
	var cell := ARENA + Vector3i(1, 0, 0)
	var theirs := ARENA + Vector3i(2, 0, 1)    # (the thrower's own team's spring, in the splash)
	var far := ARENA + Vector3i(6, 0, 0)       # (out of it)
	rube_place(m, r, "spring", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	foe2.position = Vector3(theirs) + Vector3(0.5, 0, 1.6)
	rube_place(m, foe2, "spring", theirs + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	r.position = Vector3(far) + Vector3(-1.0, 0, 0.5)
	rube_place(m, r, "spring", far + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	check(m.world.get_cell(cell) == Blocks.SPRING and m.world.get_cell(theirs) == Blocks.SPRING and m.world.get_cell(far) == Blocks.SPRING, "three springs")
	var toasts: Array = []
	m.toast.connect(func(text: String, team: int) -> void: toasts.append([text, team]))
	var seen := rube_fx(m)
	# throw it at the spring
	foe.position = Vector3(ARENA) + Vector3(-3.5, 0, 0.5)
	foe.yaw = -PI * 0.5
	r.position = Vector3(cell) + Vector3(0.5, 0, 1.6)
	foe2.position = Vector3(cell) + Vector3(0.5, 0, -1.4)
	var look := (Vector3(cell) + Vector3(0.5, 0.6, 0.5) - foe.eye()).normalized()
	check(m.dynamite.try_throw(foe, look, false, "jam") == "" and int(foe.gadgets["jam"]) == 1, "thrown: one jar left")
	var s := m.dynamite.sticks[-1]
	check(s.jam and s.whiteout and not s.impulse, "a jam jar in the air (a bottle, like White-Out)")
	for i in int(2.0 / DT):
		m.step(DT)
		if m.dynamite.sticks.is_empty():
			break
	check(m.dynamite.sticks.is_empty() and seen.has("jam_splat"), "it shatters on the first thing it hits")
	check(m.world.jam.has(cell) and not m.world.jam.has(theirs) and not m.world.jam.has(far), "the other team's gizmo in the splash is jammed; the thrower's own team's and the far one are not")
	check(m.world.get_cell(cell) == Blocks.SPRING and not m.world.damage.has(cell), "it is not hurt")
	check(is_equal_approx(r.jam_t, Config.JAM_PAWS_TIME) or r.jam_t > Config.JAM_PAWS_TIME - 0.1, "the other team's rat in the splash has sticky paws (%.2f)" % r.jam_t)
	check(foe2.jam_t == 0.0 and foe.jam_t == 0.0 and mate.jam_t == 0.0, "not the thrower's team, nor a rat out of the splash")
	var slow := r.move_speed()
	r.jam_t = 0.0
	check(is_equal_approx(slow, r.move_speed() * Config.JAM_PAWS_SPEED) and is_equal_approx(Config.JAM_PAWS_SPEED, 0.7), "sticky paws: 30%% slower (%.2f of %.2f)" % [slow, r.move_speed()])
	r.jam_t = Config.JAM_PAWS_TIME
	# the alert: a pin for the jammed team, one callout
	var pins := m.markers.filter(func(mk: Dictionary) -> bool: return String(mk.get("ping", "")) == "jam")
	check(pins.size() == 1 and int(pins[0]["team"]) == 0 and is_equal_approx(float(pins[0]["ttl"]), Config.JAM_PING) or (pins.size() == 1 and float(pins[0]["ttl"]) > Config.JAM_PING - 0.2),
		"a pin over the jammed gizmo, for its team, %d s" % int(Config.JAM_PING))
	check(toasts.any(func(e: Array) -> bool: return String(e[0]) == "YOUR SPRING WAS JAMMED!" and int(e[1]) == 0) and seen.has("jam_alert"),
		"and the callout, to that team only: %s" % str(toasts))
	check(NetServer.fx_for_team([["jam_alert", Vector3.ZERO, 0], ["boom", Vector3.ZERO, 1.0]], 1).size() == 1 and NetServer.fx_for_team([["jam_alert", Vector3.ZERO, 0]], 0).size() == 1,
		"the alert sound is sent to that team alone")
	m.jam_splash(Vector3(cell) + Vector3(0.5, 1.0, 0.5), foe.id)
	check(m.markers.filter(func(mk: Dictionary) -> bool: return String(mk.get("ping", "")) == "jam").size() == 1 and toasts.size() == 1,
		"a second jar on the same spot at once raises no second alert")
	# jammed: cheese and rats are not bounced
	var p := m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	var top := 0.0
	for i in int(1.5 / DT):
		m.step(DT)
		top = maxf(top, p.pos.y)
	check(top < cell.y + 1.7 and absf(p.vel.y) < 0.5 and m.pickups.has(p), "cheese on a jammed spring just lies there (top %.2f)" % (top - cell.y))
	m.pickups.erase(p)
	mate.position = Vector3(cell) + Vector3(0.5, 1.3, 0.5)
	mate.vel = Vector3.ZERO
	var rat_top := 0.0
	for i in int(1.0 / DT):
		m.step(DT)
		rat_top = maxf(rat_top, mate.position.y)
	check(rat_top < cell.y + 1.4 and mate.on_floor, "a rat stands on it")
	# the snapshot and the view
	var copy := new_match()
	copy.jam_apply(m.jam_packed())
	check(copy.world.jam.has(cell) and copy.world.live(cell) == Blocks.STONE and copy.jam_ver > 0, "a client gets the jam from the snapshot")
	end(copy)
	var tv := TapeView.new()
	tv.m = m
	add_child(tv)
	tv._process(0.05)
	check(tv._mm.multimesh.visible_instance_count == TapeView.PER_JAM, "the jelly is drawn: one batch of %d boxes on the jammed gizmo" % TapeView.PER_JAM)
	tv.queue_free()
	# an enemy's dig does not wipe it; one bonk from its own team does
	foe.position = Vector3(cell) + Vector3(-1.0, 0, 0.5)
	foe.dig_cd = 0.0
	m.try_dig(foe, cell)
	check(m.world.jam.has(cell) and int(m.world.damage.get(cell, 0)) == 1, "an enemy's dig is a dig: still jammed")
	m.world.damage.erase(cell)
	mate.position = Vector3(cell) + Vector3(-1.0, 0, 0.5)
	mate.dig_cd = 0.0
	check(m.try_dig(mate, cell) and not m.world.jam.has(cell) and m.world.get_cell(cell) == Blocks.SPRING and not m.world.damage.has(cell) and seen.has("jam_wipe"),
		"one bonk from its own team wipes it clean (the gizmo is not hurt)")
	mate.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	r.position = Vector3(ARENA) + Vector3(9.5, 0, 6.5)
	foe.position = Vector3(ARENA) + Vector3(-8.5, 0, 6.5)
	foe2.position = Vector3(ARENA) + Vector3(-9.5, 0, 6.5)
	p = m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	top = 0.0
	for i in int(1.5 / DT):
		m.step(DT)
		top = maxf(top, p.pos.y)
	check(top > cell.y + 3.0, "and it bounces cheese again (top %.2f)" % (top - cell.y))
	# left alone, it peels off after JAM_TIME
	run(m, Config.JAM_PING_GAP)
	m.jam_splash(Vector3(cell) + Vector3(0.5, 1.0, 0.5), foe.id)
	check(m.world.jam.has(cell) and toasts.size() == 2, "jammed again (and, the gap over, called out again)")
	run(m, Config.JAM_TIME - 0.5)
	check(m.world.jam.has(cell), "still jammed just before %d s" % int(Config.JAM_TIME))
	run(m, 0.7)
	check(not m.world.jam.has(cell) and seen.has("jam_peel"), "it peels off by itself after %d s; the sticky paws are long gone" % int(Config.JAM_TIME))
	# a broken gizmo takes its jam with it
	m.jam_splash(Vector3(cell) + Vector3(0.5, 1.0, 0.5), foe.id)
	m.damage_block(foe, cell, 99)
	check(not m.world.jam.has(cell), "break the gizmo and the jam goes with it")
	end(m)
	# belts, fans and arms hold still; a printer pad jams
	var m2 := new_match()
	flat_arena(m2, ARENA, 14)
	var a := arena_rat(m2, 0, "scout", Vector3(-1, 0, 0))
	var b := arena_rat(m2, 1, "scout", Vector3(-6, 0, 4))
	var belt := ARENA + Vector3i(2, 0, 0)
	rube_place(m2, a, "conveyor", belt + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	var fan := ARENA + Vector3i(0, 0, 4)
	rube_place(m2, a, "fan", fan + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	check(Blocks.is_conveyor(m2.world.get_cell(belt)) and Blocks.is_fan(m2.world.get_cell(fan)) and not m2.rube.winds.is_empty(), "a belt and a fan")
	m2.jam_splash(Vector3(belt) + Vector3(0.5, 0.3, 0.5), b.id)
	m2.jam_splash(Vector3(fan) + Vector3(0.5, 0.5, 0.5), b.id)
	check(m2.world.jam.has(belt) and m2.world.jam.has(fan) and m2.rube.winds.is_empty(), "jammed: the fan's stream stops at once")
	var c2 := m2.spawn_pickup("cheese", Vector3(belt) + Vector3(0.5, 0.4, 0.5), Vector3.ZERO)
	run(m2, 1.0)
	check(Vector2(c2.pos.x - (belt.x + 0.5), c2.pos.z - (belt.z + 0.5)).length() < 0.3, "cheese on a jammed belt goes nowhere")
	a.position = Vector3(belt) + Vector3(0.5, Blocks.BELT_H + 0.01, 0.5)
	a.vel = Vector3.ZERO
	run(m2, 0.6)
	check(Vector2(a.position.x - (belt.x + 0.5), a.position.z - (belt.z + 0.5)).length() < 0.3, "nor does a rat")
	a.position = Vector3(ARENA) + Vector3(-7.5, 0, -6.5)
	run(m2, Config.JAM_TIME)
	check(not m2.rube.winds.is_empty() and not m2.world.jam.has(belt), "ten seconds on, the fan blows and the belt runs again")
	c2 = m2.spawn_pickup("cheese", Vector3(belt) + Vector3(0.5, 0.4, 0.5), Vector3.ZERO)
	run(m2, 1.0)
	check(Vector2(c2.pos.x - (belt.x + 0.5), c2.pos.z - (belt.z + 0.5)).length() > 0.5, "the cheese is carried off")
	end(m2)
	# Menagerie: a splashed breacher loses its wall-chewing wind-up
	var mm_m := mm_match({"mm_day_len": 900.0})
	flat_arena(mm_m, ARENA, 6)
	var thrower := arena_rat(mm_m, 0, "builder", Vector3(-3, 0, 0))
	var rhino := mm_m.menagerie.spawn("rhino", ARENA)
	var hound := mm_m.menagerie.spawn("hound", ARENA)
	rhino.stuck_t = 0.4
	hound.stuck_t = 0.4
	mm_m.jam_splash(rhino.center(), thrower.id)
	check(rhino.stuck_t == 0.0 and rhino.attack_cd >= Config.JAM_BREACH_PAUSE and hound.stuck_t > 0.0, "a breacher in the splash starts its wall-chewing wind-up again (a follower does not chew walls: untouched)")
	end(mm_m)


func test_reinforcing_tape() -> void:
	## Reinforcing Tape: 4 strips for 4 scrap, in the Gizmos pocket. Wrapped
	## round your own (or nobody's) gizmo, enemies need TAPE_ENEMY_MULT x the
	## hits and blasts / machines TAPE_BLAST_MULT x; your team digs it as before.
	## Once per gizmo; it goes with the gizmo; it is in the snapshot; enemy
	## bots plan round it.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var foe := arena_rat(m, 1, "scout", Vector3(-2, 0, 0))
	var seen := rube_fx(m)
	var it := ClassDefs.shop_item("tape")
	check(ClassDefs.GADGETS.has("tape") and PlayerController.GIZMOS.has("tape") and int(it.get("cost", 0)) == 4 and int(it.get("qty", 0)) == 4,
		"Reinforcing Tape is in the Workshop (4 for 4 scrap) and the Gizmos pocket")
	var cell := ARENA + Vector3i(1, 0, 0)
	check(rube_place(m, r, "spring", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0)) == "" and m.world.get_cell(cell) == Blocks.SPRING, "a spring to tape")
	var id := m.world.get_cell(cell)
	var base_foe := m.hits_for(foe, cell, id)
	var base_own := m.hits_for(r, cell, id)
	var base_blast := m.hits_for(null, cell, id)
	r.gadgets["tape"] = 2
	check(m.apply_tape(r, ARENA + Vector3i(1, -1, 0)) != "", "tape only goes round a gizmo (not the floor)")
	check(m.apply_tape(foe, cell) != "", "an enemy can't tape it (theirs is the other team's)")
	var why := m.apply_tape(r, cell)
	check(why == "" and m.reinforced.has(cell) and int(r.gadgets.get("tape", 0)) == 1 and seen.has("tape_apply"), "taped (%s), one strip used, the tape fx played" % why)
	check(m.apply_tape(r, cell) != "" and int(r.gadgets.get("tape", 0)) == 1, "not twice on the same gizmo")
	check(m.hits_for(foe, cell, id) == ceili(base_foe * Config.TAPE_ENEMY_MULT) and m.hits_for(foe, cell, id) > base_foe,
		"an enemy rat needs %d hits (was %d)" % [m.hits_for(foe, cell, id), base_foe])
	check(m.hits_for(r, cell, id) == base_own, "your own team digs it as before (%d)" % base_own)
	check(m.hits_for(null, cell, id) == maxi(Config.GIZMO_TAPED_BLAST, ceili(base_blast * Config.TAPE_BLAST_MULT)) and m.hits_for(null, cell, id) > base_blast,
		"blasts and machines need more (%d, was %d)" % [m.hits_for(null, cell, id), base_blast])
	check(not BotPath.new(m, 1).diggable(cell), "an enemy bot plans round a taped gizmo")
	# the snapshot round trip
	var packed := m.reinforced_packed()
	var ver := m.reinforced_ver
	var copy := new_match()
	copy.reinforced_apply(packed)
	check(copy.reinforced.has(cell) and int(copy.reinforced[cell]) == 0 and copy.reinforced_ver > 0, "a client gets the tape from the snapshot")
	copy.reinforced_apply(packed)
	var v2 := copy.reinforced_ver
	copy.reinforced_apply(packed)
	check(copy.reinforced_ver == v2, "an unchanged snapshot doesn't redraw it")
	end(copy)
	# the view draws it: one set of strips per taped gizmo
	var tv := TapeView.new()
	tv.m = m
	add_child(tv)
	tv._process(0.05)
	check(tv._mm.multimesh.visible_instance_count == TapeView.PER and tv._mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"drawn as %d batched strips, no shadow" % TapeView.PER)
	var belt := cell + Vector3i(0, 0, 3)
	m.world.set_block(belt, Blocks.CONV_XP)
	m.reinforced[belt] = 0
	m.reinforced_ver += 1
	tv._process(0.05)
	var top := -INF
	for i in tv._mm.multimesh.visible_instance_count:
		var o := tv._mm.multimesh.get_instance_transform(i).origin
		if absf(o.x - belt.x - 0.5) < 0.7 and absf(o.z - belt.z - 0.5) < 0.7:
			top = maxf(top, o.y - belt.y)
	check(tv._mm.multimesh.visible_instance_count == 2 * TapeView.PER and top < Blocks.BELT_H + 0.05,
		"a taped thin belt's tape hugs it (%.2f high)" % top)
	m.reinforced.erase(belt)
	m.world.set_block(belt, Blocks.AIR)
	tv.queue_free()
	# a neutral gizmo (nobody's) becomes yours when you tape it
	var free_cell := ARENA + Vector3i(0, 0, 2)
	m.world.set_block(free_cell, Blocks.SPRING)
	m.gizmo_team.erase(free_cell)
	check(m.apply_tape(r, free_cell) == "" and int(m.gizmo_team.get(free_cell, -1)) == 0, "taping nobody's gizmo makes it your team's")
	# the tape goes with the gizmo
	m.world.set_block(cell, Blocks.AIR)
	check(not m.reinforced.has(cell) and m.reinforced_ver > ver, "the tape goes when the gizmo does")
	end(m)


func test_catapult_juice() -> void:
	## How the Binder-Clip Catapult reads to a player: what it holds squashes in
	## its jaws as it winds up; the player it throws gets a CLIP_HITSTOP freeze
	## (nobody else does); its plinth wears the builder's team colour as a band
	## of tape (a nobody's catapult has none), and clients learn whose it is.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var cell := ARENA + Vector3i(2, 0, 0)
	check(rube_place(m, r, "catapult", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0)) == "", "a catapult placed")
	r.position = Vector3(cell) + Vector3(-3.5, 0, 0.5)
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = r
	add_child(ctl)                              # (its camera is the current one, beside the catapult)
	ctl.cam.global_position = Vector3(cell) + Vector3(-2, 2, 0)
	var rv := RubeView.new()
	rv.m = m
	add_child(rv)
	m.fx.connect(func(kind: String, pos: Vector3, data: Variant) -> void:
		if RubeView.HOOKS.has(kind):
			rv.on_fx(kind, pos, data))
	rv._process(0.016)
	var banded := rv._n
	m.gizmo_team.erase(cell)
	rv._process(0.016)
	check(banded - rv._n == 4, "the builder's team colour: four strips of tape round the plinth (%d)" % (banded - rv._n))
	m.gizmo_team[cell] = 1
	var packed := m.catapult_teams_packed()
	m.gizmo_team.erase(cell)
	m.catapult_teams_apply(packed)
	check(int(m.gizmo_team.get(cell, -1)) == 1, "whose it is reaches clients")
	m.gizmo_team[cell] = 0
	# a cheese in its jaws squashes as it winds up, and springs back once thrown
	check(rv.catapults_idle() and rv.clip_squeeze(RubeSystem.clip_seat(cell)) < 0.0, "nothing held: no squeeze")
	var p := m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.1, 0.5), Vector3.ZERO)
	run(m, 0.1)
	rv._process(0.1)
	var early := rv.clip_squeeze(p.pos)
	run(m, 0.7)
	rv._process(0.7)
	var late := rv.clip_squeeze(p.pos)
	check(early >= 0.0 and late > early + 0.3, "a held cheese is squeezed harder as it winds up (%.2f -> %.2f)" % [early, late])
	run(m, Config.CLIP_HOLD)
	rv._process(Config.CLIP_HOLD)
	check(rv.clip_squeeze(p.pos) < 0.0, "and let go once thrown")
	# the thrown player's screen holds still a beat; a throw of someone else doesn't
	ctl._on_fx_body("clip_snap", Vector3(cell), [cell, r.id + 100])
	check(ctl._hitstop == 0.0, "no hitstop when another rat is thrown")
	var at := ctl.cam.position
	ctl._on_fx_body("clip_snap", Vector3(cell), [cell, r.id])
	check(is_equal_approx(ctl._hitstop, Config.CLIP_HITSTOP) and ctl._hitstop_at == at, "the thrown player's camera freezes for %d ms" % int(Config.CLIP_HITSTOP * 1000.0))
	ctl.free()
	rv.free()
	end(m)


func test_binder_clip_catapult() -> void:
	## The Binder-Clip Catapult: catches the first cheese, Moon Cheese, rat,
	## Mobile TNT or small machine that lands on it, holds it CLIP_HOLD s, then
	## throws it high and steep toward its arrow. A held rat jumps out. An
	## Express gizmo; it starts a Moon Cheese's timer over; rests CLIP_RESET s.
	var m := new_match()
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var seen := rube_fx(m)
	var it := ClassDefs.shop_item("catapult")
	check(ClassDefs.GADGETS.has("catapult") and PlayerController.GIZMOS.has("catapult") and int(it.get("cost", 0)) == 10 and int(it.get("max", 0)) == 10,
		"the catapult is in the Workshop (10 scrap, up to 10) and the Gizmos pocket")
	var cell := ARENA + Vector3i(2, 0, 0)
	var why := rube_place(m, r, "catapult", cell + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	check(why == "" and m.world.get_cell(cell) == Blocks.CLIP_XP, "placed facing the bright edge (%s, %d)" % [why, m.world.get_cell(cell)])
	check(m.rube.catapults.has(cell) and int(m.gizmo_team.get(cell, -1)) == 0, "the match knows it, and whose it is")
	check(Blocks.SOLID[Blocks.CLIP_XP] == 1 and GizmoModels.has(Blocks.CLIP_XP) and not GizmoModels.boxes(Blocks.CLIP_ZN).is_empty(), "a solid block with a model")
	check(GizmoArcs.is_mover(Blocks.CLIP_XP) and GizmoArcs.has_preview("catapult"), "it has a chalk path")
	var path := GizmoArcs.path_for(m, cell)
	var line: PackedVector3Array = path["lines"][0] if not path.is_empty() else PackedVector3Array()
	var top := 0.0
	for p in line:
		top = maxf(top, p.y - cell.y)
	check(line.size() > 3 and top > 6.0 and line[line.size() - 1].x > cell.x + 1.5, "the path goes high and lands ahead (top %.1f)" % top)
	# a cheese dropped on it: held, then thrown steeply up and forward
	var c := m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.6, 0.5), Vector3.ZERO)
	for i in 30:
		m.step(DT)
		if c.rig:
			break
	check(c.rig and seen.has("clip_catch") and c.express and c.express_n == 1, "a cheese landing on it is caught (an Express touch)")
	run(m, Config.CLIP_HOLD - 0.2)
	check(c.rig and absf(c.pos.x - (cell.x + 0.5)) < 0.1 and not seen.has("clip_snap"), "and held in its jaws for %.1f s" % Config.CLIP_HOLD)
	run(m, 0.3)
	check(not c.rig and seen.has("clip_snap") and c.vel.y > Config.CLIP_UP * 0.8 and c.vel.x > 3.0, "then SNAP: thrown high and steep (%s)" % str(c.vel))
	var peak := 0.0
	for i in 120:
		m.step(DT)
		peak = maxf(peak, c.pos.y - cell.y)
	check(peak > 6.0, "it clears a wall (peak %.1f blocks up)" % peak)
	m.pickups.erase(c)
	# it rests before catching again
	seen.clear()
	var arm: RubeSystem.Arm = m.rube.catapults[cell]
	var ready := arm.phase == ""
	var c2 := m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.1, 0.5), Vector3.ZERO)
	run(m, 0.1)
	check(ready and c2.rig, "ready again after its %.1f s rest" % Config.CLIP_RESET)
	run(m, Config.CLIP_HOLD + 0.2)
	m.pickups.erase(c2)
	var c3 := m.spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 1.1, 0.5), Vector3.ZERO)
	run(m, 0.1)
	check(not c3.rig and arm.phase == "settle", "but not while it settles")
	m.pickups.erase(c3)
	run(m, Config.CLIP_RESET + 0.1)
	# Moon Cheese: caught, and its timer starts over
	var moon := m.spawn_pickup("moon_big", Vector3(cell) + Vector3(0.5, 1.1, 0.5), Vector3.ZERO)
	moon.moon_idle = 3.0
	run(m, 0.1)
	check(moon.rig and (moon.moon_idle < 0.0 or moon.moon_idle > Config.MOON_IDLE - 1.0), "Moon Cheese is caught too, and its timer starts over (%.1f)" % moon.moon_idle)
	run(m, Config.CLIP_HOLD + 0.1)
	check(not moon.rig and moon.vel.y > 10.0, "and thrown")
	m.pickups.erase(moon)
	run(m, Config.CLIP_RESET + 0.1)
	# a rat: held (input ignored), then thrown; or it jumps out
	r.position = Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	r.vel = Vector3.ZERO
	run(m, 0.1)
	check(r.clip_t > 0.0 and arm.rat == r.id, "a rat stepping on is caught")
	run(m, 0.5)
	check(r.position.distance_to(RubeSystem.clip_seat(cell)) < 0.05, "and held in the jaws")
	run(m, Config.CLIP_HOLD)
	check(r.clip_t <= 0.0 and (r.vel.y > 5.0 or r.position.y > cell.y + 3.0), "then thrown (%.1f up)" % (r.position.y - cell.y))
	run(m, 3.0)
	r.position = Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	r.vel = Vector3.ZERO
	r.on_floor = true
	run(m, 0.1)
	check(r.clip_t > 0.0, "caught again")
	m.clip_off(r)
	run(m, 0.2)
	check(r.clip_t <= 0.0 and arm.rat < 0 and arm.phase == "settle" and seen.has("clip_free"), "Jump breaks a rat free; the handles fold back")
	r.position = Vector3(cell) + Vector3(-3.5, 0, 0.5)
	run(m, Config.CLIP_RESET + 0.5)
	# lit Mobile TNT
	var s := m.dynamite.spawn(Vector3(cell) + Vector3(0.5, 1.1, 0.5), Vector3.ZERO, r.id, 5.0)
	run(m, 0.1)
	check(s.clip and arm.stick == s, "lit Mobile TNT is caught")
	run(m, Config.CLIP_HOLD + 0.1)
	check(not s.clip and s.vel.y > 10.0, "and lobbed")
	m.dynamite.sticks.erase(s)
	run(m, Config.CLIP_RESET + 0.1)
	# a small machine (bosses are too big)
	m.menagerie.sandbox = true
	var au := m.menagerie.spawn("hound", cell + Vector3i(4, 0, 4), true)
	check(au != null and not au.is_boss(), "a small machine")
	if au != null:
		au.position = Vector3(cell) + Vector3(0.5, 1.0, 0.5)
		au.vel = Vector3.ZERO
		run(m, 0.1)
		check(arm.auto == au, "a small machine is caught")
		run(m, Config.CLIP_HOLD + 0.1)
		check(arm.auto == null and au.position.y > cell.y + 1.5, "and thrown (%.1f up)" % (au.position.y - cell.y))
	# breaking it lets go of whatever it held
	end(m)



func test_vault_bell() -> void:
	## Each base has a Vault Alarm Bell at the mirrored corner. With nobody
	## about a ring is a harmless ding; with an enemy near the base it marks
	## the intruders for the team, gives defenders Home Turf and rests 10 s.
	var m := new_match()
	var a := Match.bell_pos(0)
	var b := Match.bell_pos(1)
	check(is_equal_approx(a.x, VoxelWorld.SX - b.x) and is_equal_approx(a.z, VoxelWorld.SZ - b.z) and a.y == b.y, "the two bells mirror each other")
	check(MapGenerator.base_zone(0).has_point(a + Vector3(0, 0.5, 0)) and MapGenerator.base_zone(1).has_point(b + Vector3(0, 0.5, 0)), "each bell stands on its base")
	check(m.bells_on(), "bells stand in Cheese Race")
	var seen := rube_fx(m)
	var d := m.spawn_rat(0, "digger", false)
	d.position = a + Vector3(1.0, 0, 0)
	var far := m.spawn_rat(1, "scout", false)
	far.position = Vector3(VoxelWorld.SX * 0.5, MapGenerator.GROUND + 8, VoxelWorld.SZ * 0.5)
	check(m.bell_in_reach(d), "a defender beside the bell can reach it")
	# the context card names it when you look at it
	var ctl := PlayerController.new()
	ctl.m = m
	ctl.rat = d
	add_child(ctl)
	var look := Match.bell_pos(0) + Vector3(0, 0.3, 0) - d.eye()
	ctl.yaw = atan2(-look.x, -look.z)
	ctl.pitch = asin(clampf(look.normalized().y, -1.0, 1.0))
	ctl.aim = {}
	var h := Hud.new()
	h.m = m
	h.rat = d
	h.ctl = ctl
	var pill := h.action_pill()
	check(ctl.bell_ahead() and pill.size() == 3 and String(pill[1]) == "Ring the bell", "looking at it: the card says Ring the bell (%s)" % str(pill))
	ctl.yaw += PI
	check(not ctl.bell_ahead() and (h.action_pill().is_empty() or String(h.action_pill()[1]) != "Ring the bell"), "looking away: it doesn't")
	ctl.yaw -= PI
	check(m.ring_bell(d) == "" and seen.has("bell_ding") and not seen.has("bell_alarm"), "no enemy near: a ding")
	check(m.bell_cd[0] == 0.0 and d.turf_t == 0.0 and m.markers.is_empty(), "a ding costs nothing and gives nothing")
	# an enemy walks into the base
	var e := m.spawn_rat(1, "scout", false)
	e.position = Match.base_centre(0) + Vector3(0, 0, 3)
	d.bonk_cd = 0.0
	check(m.ring_bell(d) == "" and seen.has("bell_alarm"), "an enemy near: the alarm")
	check(is_equal_approx(m.bell_cd[0], Config.BELL_COOLDOWN) and m.bell_cd[1] == 0.0, "only this base's bell rests")
	check(is_equal_approx(d.turf_t, Config.BELL_TURF_TIME), "the defender gets Home Turf")
	var marked := 0
	for mk in m.markers:
		if String(mk.get("text", "")) == "INTRUDER!" and int(mk.get("team", -1)) == 0:
			marked += 1
	check(marked == 1, "the intruder is marked for the defenders only (%d), not the far enemy" % marked)
	# again at once: a ding and a recharge note, nothing more
	d.bonk_cd = 0.0
	d.turf_t = 0.0
	pill = h.action_pill()
	check(pill.size() == 3 and String(pill[1]).begins_with("Bell resting"), "resting with an intruder about: the card says so (%s)" % str(pill))
	check(m.ring_bell(d).begins_with("Bell recharging") and d.turf_t == 0.0, "a resting bell only dings")
	for i in int((Config.BELL_COOLDOWN + 0.2) / DT):
		m.step(DT)
	check(m.bell_cd[0] == 0.0, "the bell rests %.0f s" % Config.BELL_COOLDOWN)
	# out of reach, and the other team's bell
	d.position = a + Vector3(6, 0, 0)
	check(not m.bell_in_reach(d), "too far to ring")
	h.free()
	ctl.queue_free()
	var m2 := new_match({"mode": "menagerie"})
	check(not m2.bells_on(), "no bells in the Menagerie")
	m2.queue_free()
	m.queue_free()


func test_vault_save() -> void:
	## Bonk an enemy who is mid-heist in your base: they fly twice as far,
	## the raid starts over, your team's pool gets +2 scrap. A normal bonk
	## elsewhere is unchanged. Neither the launch nor Home Turf strikes.
	var m := new_match()
	var d := m.spawn_rat(0, "digger", false)
	var e := m.spawn_rat(1, "scout", false)
	var c := Match.base_centre(0)
	e.position = c
	d.position = c + Vector3(-1.0, 0, 0)
	check(m.in_base(e, 0), "the raider stands in the defenders' base")
	e.raid_t = 1.5
	var scrap := int(m.team_bank[0]["scrap"])
	var seen := rube_fx(m)
	check(m.try_bonk(d, e), "the bonk lands")
	var h := Vector2(e.vel.x, e.vel.z).length()
	check(e.raid_t == 0.0 and seen.has("vault_save"), "the raid starts over (a Vault Save)")
	check(int(m.team_bank[0]["scrap"]) == scrap + Config.SAVE_SCRAP, "+%d scrap to the team pool" % Config.SAVE_SCRAP)
	# a plain bonk, the same way, for comparison
	var e2 := m.spawn_rat(1, "scout", false)
	var d2 := m.spawn_rat(0, "digger", false)
	e2.position = Vector3(VoxelWorld.SX * 0.5, MapGenerator.GROUND + 6, VoxelWorld.SZ * 0.5)
	d2.position = e2.position + Vector3(-1.0, 0, 0)
	m.try_bonk(d2, e2)
	var h2 := Vector2(e2.vel.x, e2.vel.z).length()
	check(h > h2 * 1.8 and e.vel.y > e2.vel.y * 1.2, "twice as far, and higher (%.1f vs %.1f)" % [h, h2])
	check(not m.in_base(e2, 0) or e2.raid_t == 0.0, "a bonk outside a raid gives nothing extra")
	m.queue_free()
	# anti-cheat: the launch and Home Turf pass
	var ctx := _ac_arena()
	var r: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	r.turf_t = 2.0
	var bad := _ac_play(r, ac, clock, 1.5, func(i: int) -> void:
		r.wish = Vector3(1, 0, 0) if i < 30 else Vector3(-1, 0, 0))
	check(bad.is_empty(), "Home Turf running passes %s" % str(bad))
	r.vel = Vector3(7.0 * Config.SAVE_KNOCK, 5.0 * Config.SAVE_POP, 0)
	r.knock = 0.4
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 1.5, func(_i: int) -> void:
		r.wish = Vector3.ZERO)
	check(bad.is_empty(), "a Vault Save launch passes %s" % str(bad))
	(ctx[0] as Match).queue_free()


func test_paper_blizzard() -> void:
	## Paper Shredder Blizzard: an Extra; Paper Snow settles one deep on open
	## ground (on top of belts and traps, never on a base or a liquid), breaks
	## in one hit, and a stray paperclip in it is +1 scrap.
	check(Mutators.EXTRAS.has("blizzard") and Mutators.NAMES.has("blizzard") and Mutators.BLURBS.has("blizzard"), "an Extra with a name and a blurb")
	check(Mutators.clean(["blizzard", "dog_sniff"]).size() == 2, "both new Extras survive the settings check")
	var free := new_match({"mode": "free", "mutators": ["blizzard"]})
	check(not free.office.on("blizzard"), "ignored in Free Build")
	free.queue_free()
	var m := new_match({"mutators": ["blizzard"]})
	check(m.office.on("blizzard"), "on in Cheese Race")
	check(Blocks.DEFS[Blocks.PAPER_SNOW][1] == 1 and Blocks.drop(Blocks.PAPER_SNOW) == "", "Paper Snow: one hit, nothing to build with")
	flat_arena(m, ARENA, 6)
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			for dy in range(6, VoxelWorld.SY - ARENA.y - 1):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var belt := ARENA + Vector3i(1, 0, 0)
	m.world.set_block(belt, Blocks.CONV_XP)
	var c := m.office.snow_cell(belt.x, belt.z)
	check(c == belt + Vector3i(0, 1, 0), "over a belt it settles on top, the belt stays (%s)" % str(c))
	var open := m.office.snow_cell(ARENA.x - 2, ARENA.z)
	check(open == ARENA + Vector3i(-2, 0, 0), "on bare ground: the air cell on top")
	m.world.set_block(ARENA + Vector3i(-3, -1, 0), Blocks.WATER)
	check(m.office.snow_cell(ARENA.x - 3, ARENA.z).x < 0, "never on water")
	var b := MapGenerator.base_zone(0)
	check(m.office.snow_cell(int(b.position.x) + 3, int(b.position.z) + 3).x < 0, "never on a base")
	var laid := m.office.lay_snow()
	var bad := 0
	for cell: Vector3i in m.office.snow:
		var under := m.world.get_cell(cell + Vector3i(0, -1, 0))
		if under == Blocks.PAPER_SNOW or under == Blocks.BASE_BLUE or under == Blocks.BASE_RED or under == Blocks.WATER or under == Blocks.LAVA:
			bad += 1
	check(laid > 50 and bad == 0 and m.office.snow.size() <= Config.BLIZZARD_MAX, "a pass lays %d, never stacked or on bases and liquids" % laid)
	check(m.world.get_cell(belt) == Blocks.CONV_XP, "the belt is still there")
	# a real pass is spread over ticks: no single tick lays more than PER_TICK drifts
	for cell: Vector3i in m.office.snow.keys():
		m.world.set_block(cell, Blocks.AIR)
	m.office.snow.clear()
	m.office.start_blizzard()
	var ticks := 0
	var most := 0
	var before := 0
	for i in int((Config.BLIZZARD_WARN + 5.0) / DT):
		m.office.step(DT)
		var now := m.office.snow.size()
		if now > before:
			ticks += 1
			most = maxi(most, now - before)
		before = now
	check(ticks >= 3 and most <= Config.BLIZZARD_PER_TICK * 4, "the snow settles over %d ticks, at most %d blocks a tick" % [ticks, most])
	check(before > 50 and before <= Config.BLIZZARD_PER_PASS and not m.office.settling(), "the whole pass lands (%d)" % before)
	m.world.set_block(belt + Vector3i(0, 1, 0), Blocks.PAPER_SNOW)
	var r := arena_rat(m, 0, "digger", Vector3(-1, 0, 0))
	r.position = Vector3(belt) + Vector3(-1.5, 0, 0.5)
	r.scrap = 0
	var clips := 0
	for i in 200:
		var cell := ARENA + Vector3i(-4, 3, -4)
		m.world.set_block(cell, Blocks.PAPER_SNOW)
		if m.office.paperclip(r, cell):
			clips += 1
	check(clips > 15 and clips < 60 and r.scrap == clips, "paperclips about %d%% of the time, +1 scrap each (%d/200)" % [int(Config.PAPERCLIP_CHANCE * 100), clips])
	m.queue_free()


func test_dog_sniff() -> void:
	## Dog Sniff: warn -> inhale -> sneeze -> settle. Things in the open are
	## pulled in and then blown out; under cover is safe. No anti-cheat strikes.
	check(Mutators.EXTRAS.has("dog_sniff") and Mutators.BLURBS.has("dog_sniff"), "an Extra with a blurb")
	var m := new_match({"mutators": ["dog_sniff"]})
	check(m.office.on("dog_sniff"), "on in Cheese Race")
	flat_arena(m, ARENA, 12)
	for dx in range(-12, 13):
		for dz in range(-12, 13):
			for dy in range(6, VoxelWorld.SY - ARENA.y - 1):
				m.world.set_block(ARENA + Vector3i(dx, dy, dz), Blocks.AIR)
	var seen := rube_fx(m)
	var spot := Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	var out := arena_rat(m, 1, "scout", Vector3(6, 0, 0))
	var hid := arena_rat(m, 1, "scout", Vector3(-6, 0, 0))
	var roof := Vector3i(floori(hid.position.x), ARENA.y + 3, floori(hid.position.z))
	m.world.set_block(roof, Blocks.STONE)
	var cheese := m.spawn_pickup("cheese", spot + Vector3(0, 0.3, 5), Vector3.ZERO)
	for i in 20:
		m.step(DT)
	m.office.sniff(spot)
	check(m.office.phase == OfficeEvents.WARN and seen.has("sniff_warn"), "the warning first")
	var d0 := Vector2(out.position.x - spot.x, out.position.z - spot.z).length()
	var t := 0.0
	var pulled_in := false
	while m.office.phase == OfficeEvents.WARN or m.office.phase == OfficeEvents.INHALE:
		m.step(DT)
		t += DT
		if m.office.phase == OfficeEvents.INHALE and Vector2(out.position.x - spot.x, out.position.z - spot.z).length() < d0 - 1.0:
			pulled_in = true
		if t > 10.0:
			break
	check(absf(t - (Config.SNIFF_WARN + Config.SNIFF_INHALE)) < 0.2, "warn %.1f s then inhale %.1f s (%.2f)" % [Config.SNIFF_WARN, Config.SNIFF_INHALE, t])
	check(pulled_in, "a rat in the open is pulled toward the nose")
	check(seen.has("sneeze") and m.office.phase == OfficeEvents.SETTLE, "then ACHOO")
	var hv := Vector2(out.vel.x, out.vel.z).length()
	check(hv > Config.SNEEZE_SPEED * 0.7 and hv <= Config.MAX_RUN_SPEED, "the sneeze throws the rat out (%.1f), under the speed cap" % hv)
	check(Vector2(cheese.vel.x, cheese.vel.z).length() > 5.0 or Vector2(cheese.pos.x - spot.x, cheese.pos.z - spot.z).length() > 5.0, "loose cheese is sneezed out too")
	check(Vector2(hid.vel.x, hid.vel.z).length() < 1.0, "a rat under cover is left alone")
	for i in int((Config.SNIFF_SETTLE + 0.2) / DT):
		m.step(DT)
	check(m.office.phase == OfficeEvents.IDLE, "the nose goes away")
	check(m.office.snapshot().is_empty(), "nothing to send once it is gone")
	m.queue_free()
	# anti-cheat: the tugs and the sneeze pass
	var ctx := _ac_arena()
	var am: Match = ctx[0]
	var r: Rat = ctx[1]
	var ac: AntiCheat = ctx[2]
	var clock: Array = ctx[3]
	am.office.nose = r.position + Vector3(6, 0, 0)
	var bad := _ac_play(r, ac, clock, 2.5, func(i: int) -> void:
		if i % 8 == 0:
			var pull := (am.office.nose - r.position) * Vector3(1, 0, 1)
			r.vel = (Vector3(r.vel.x, 0, r.vel.z) + pull.normalized() * Config.SNIFF_PULL).limit_length(Config.SNIFF_PULL_MAX) + Vector3(0, maxf(r.vel.y, Config.SNIFF_LIFT), 0))
	check(bad.is_empty(), "sniff tugs pass %s" % str(bad))
	r.vel = Vector3(Config.SNEEZE_SPEED, Config.SNEEZE_POP, 0)
	r.knock = 0.4
	ac.reset(7, r, clock[0])
	bad = _ac_play(r, ac, clock, 1.5, func(_i: int) -> void:
		r.wish = Vector3.ZERO)
	check(bad.is_empty(), "a sneeze launch passes %s" % str(bad))
	am.queue_free()


func test_drop_in_placement() -> void:
	## The living diorama (docs/STYLE_GUIDE.md 4a, 4b). Hand-made effects step at
	## Config.VFX_STEP_FPS; a placed block is in the world the instant it is
	## placed, and only its drawing drops in (three beats, under 0.25 s); a
	## Builder patch drops as one piece with one THOCK; Reduced motion turns
	## the drop off and keeps the sound.
	check(is_equal_approx(SteppedTime.snap(0.09, 12.0), 1.0 / 12.0) and is_equal_approx(SteppedTime.snap(0.25, 12.0), 3.0 / 12.0),
		"the stepped clock holds each pose for 1/12 s")
	check(is_equal_approx(SteppedTime.snap(0.09, 0.0), 0.09), "VFX_STEP_FPS 0: smooth")
	var p := CPUParticles3D.new()
	SteppedTime.particles(p, 12.0)
	check(p.fixed_fps == 12 and not p.fract_delta, "a stepped particle effect simulates at 12 fps")
	SteppedTime.particles(p, 0.0)
	check(p.fixed_fps == 0 and p.fract_delta, "and runs smooth again at 0")
	p.free()
	check(DropInView.duration() < 0.25, "the drop is over in under 0.25 s (%.2f)" % DropInView.duration())
	check(is_equal_approx(float(DropInView.pose(0.0)[0]), Config.DROP_LIFT), "it starts %.2f blocks above its cell" % Config.DROP_LIFT)
	var pop: Array = DropInView.pose(Config.DROP_FALL + 0.01)
	var sq: Vector3 = pop[1]
	check(float(pop[0]) == 0.0 and is_equal_approx(sq.y, Config.DROP_SQUASH.y) and is_equal_approx(sq.x, Config.DROP_SQUASH.x), "it lands squashed (%s)" % str(sq))
	var rest: Array = DropInView.pose(DropInView.duration())
	check(float(rest[0]) == 0.0 and rest[1] == Vector3.ONE, "and settles to its own shape")
	var m := new_match()
	flat_arena(m, ARENA)
	var w := m.world
	w.set_process(false)   # (no meshes in a test: only the hold bookkeeping)
	w.visual = true
	var view := MatchView.new()
	view.m = m
	for i in 6:
		view._chip_mats.append(StandardMaterial3D.new())
	var drops := DropInView.new()
	drops.view = view
	add_child(drops)
	var got: Array = []
	m.fx.connect(func(kind: String, pos: Vector3, data: Variant) -> void:
		if kind == "place":
			got.append(drops.on_place(pos, int(data))))
	var r := arena_rat(m, 0, "builder")
	r.mats["dirt"] = 5
	run(m, 0.2)
	w._recent.clear()   # (in a real frame only this placement's cells are new)
	var cell := ARENA + Vector3i(2, 0, 0)
	check(m.try_place_mat(r, cell, "dirt") == "" and w.get_cell(cell) == Blocks.DIRT, "the block is in the world the instant it is placed (the drop is only drawn)")
	check(got == ["drop"] and drops.busy() == 1, "and a stand-in drops into its cell (%s)" % str(got))
	check(w.chunk_waiting(cell), "its chunk waits to remesh while the stand-in drops")
	drops._process(Config.DROP_FALL + 0.005)
	check(drops.thocks == 1, "it THOCKs once on landing")
	OS.delay_msec(int(DropInView.duration() * 1000.0) + 30)
	w._dirty.clear()
	drops._process(0.3)
	check(not w.chunk_waiting(cell) and drops.busy() == 0, "then the real mesh takes over and the stand-in goes back to the pool")
	# a Builder patch: nine stone blocks, one drop, one THOCK
	got.clear()
	w._recent.clear()
	var aim := {"cell": ARENA + Vector3i(-3, -1, 0), "normal": Vector3i(0, 1, 0)}
	check(m.use_ability(r, 0, aim) == "", "patch")
	check(got == ["drop"] and drops.busy() == 1 and (drops._live[0][2] as Array).size() == 9, "a 3x3 patch drops as one piece (%s, %d cells)" % [str(got), (drops._live[0][2] as Array).size() if drops.busy() > 0 else 0])
	drops._process(Config.DROP_FALL + 0.005)
	check(drops.thocks == 2, "with one THOCK (%d)" % drops.thocks)
	drops._process(1.0)
	# Settings > Reduced motion: no drop, the sound stays
	var was: Variant = Config.get_value("reduced_motion")
	Config.set_value("reduced_motion", true)
	got.clear()
	w._recent.clear()
	var still := ARENA + Vector3i(0, 0, 2)
	check(m.try_place_mat(r, still, "dirt") == "" and w.get_cell(still) == Blocks.DIRT, "with Reduced motion the block is placed as ever")
	check(got == ["still"] and drops.busy() == 0 and drops.thocks == 3, "and just appears, with its THOCK (%s)" % str(got))
	Config.set_value("reduced_motion", was)
	drops.queue_free()
	view.free()
	end(m)


func test_paper_towel_elbow() -> void:
	## The Paper-Towel Elbow: a thin floor piece that sends whatever rolls on
	## from any side out the way it faces, keeping its speed (a belt's at
	## least). Rats riding it are steered the same way. Bought, placed on a
	## floor, an Express gizmo, can't be stacked on another strip.
	var m := new_match()
	flat_arena(m, ARENA, 10)
	for dx in range(-10, 11):   # (an ice floor: cheese glides in and out at its own speed, as in a real contraption)
		for dz in range(-10, 11):
			m.world.set_block(ARENA + Vector3i(dx, -1, dz), Blocks.ICE)
	var r := arena_rat(m, 0, "scout", Vector3(-4, 0, -4))
	var seen := rube_fx(m)
	check(ClassDefs.GADGETS.has("elbow") and PlayerController.GIZMOS.has("elbow") and not ClassDefs.shop_item("elbow").is_empty(), "the Elbow is in the Workshop and the Gizmos pocket")
	var floor := ARENA + Vector3i(0, -1, 0)
	check(rube_place(m, r, "elbow", floor, Vector3(1, 0, 0)) == "" and m.world.get_cell(ARENA) == Blocks.ELBOW_XP, "placed on a floor, it faces the bright edge")
	check(rube_place(m, r, "elbow", ARENA, Vector3(1, 0, 0)) == "Space is occupied", "no strip on top of a strip")
	check(int(m.gizmo_team.get(ARENA, -1)) == 0, "it is the team's contraption")
	# cheese rolling in from the +Z side at a good clip comes out +X just as fast
	var c := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.15, 3.5), Vector3(0, 0, -7.0))
	var turned := false
	for i in 60:
		m.step(DT)
		if c.vel.x > 3.0:
			turned = true
			break
	check(turned and seen.has("elbow_turn"), "cheese coming in from the side is turned out (%s)" % str(c.vel))
	check(Vector2(c.vel.x, c.vel.z).length() > 6.0 and absf(c.vel.z) < 0.01, "at the same speed, straight out (%s)" % str(c.vel))
	check(c.express and c.express_n == 1, "an Express gizmo touch")
	# slow cheese leaves at belt speed
	m.pickups.erase(c)
	var s := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-1.2, 0.15, 0.5), Vector3(1.5, 0, 0))
	run(m, 1.6)
	check(s.vel.x >= Config.CONVEYOR_SPEED - 0.3 or s.pos.x > ARENA.x + 1.5, "slow cheese leaves at a belt's speed at least (%s)" % str(s.vel))
	m.pickups.erase(s)
	# a rat standing on it is carried out the same way
	r.position = Vector3(ARENA) + Vector3(0.5, Blocks.BELT_H, 0.5)
	r.vel = Vector3.ZERO
	var x0 := r.position.x
	run(m, 0.25)
	check(r.position.x > x0 + 0.15 and r.vel.x > 1.0, "a rat on it is carried out (+%.2f, %s)" % [r.position.x - x0, str(r.vel)])
	# it needs a floor
	r.position = Vector3(ARENA) + Vector3(3.5, 0, 2.5)
	r.gadgets["elbow"] = 1
	r.equipped = "elbow"
	check(m.try_place_gadget(r, ARENA + Vector3i(4, 1, 0), "elbow", Vector3(1, 0, 0)).find("floor") >= 0, "it needs a floor to lie on")
	end(m)


func test_pinwheel_splits() -> void:
	## The Pinwheel: a conveyor that runs across the way it was placed.
	## Whatever lands on it (cheese, Moon Cheese, rats, machines) is carried
	## at belt speed to the left of that way, the next one to the right, then
	## left again - one feed becomes two lanes. One choice a visit.
	var m := new_match()
	flat_arena(m, ARENA, 10)
	var r := arena_rat(m, 0, "scout", Vector3(-1, 0, 0))
	var seen := rube_fx(m)
	check(ClassDefs.GADGETS.has("pinwheel") and PlayerController.GIZMOS.has("pinwheel"), "the Pinwheel is in the Workshop and the Gizmos pocket")
	check(rube_place(m, r, "pinwheel", ARENA + Vector3i(0, -1, 0), Vector3(1, 0, 0)) == "" and m.world.get_cell(ARENA) == Blocks.PINWHEEL, "placed on a floor, facing +X")
	check(m.rube.pinwheels.has(ARENA) and Blocks.is_strip(Blocks.PINWHEEL_ZN) and GizmoArcs.is_mover(Blocks.PINWHEEL), "the match knows it; it is a thin strip with a chalk path")
	# every facing: left is to the left of the way it faces
	for e: Array in [[Vector3(1, 0, 0), Blocks.PINWHEEL, Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Blocks.PINWHEEL_XN, Vector3(0, 0, 1)],
			[Vector3(0, 0, 1), Blocks.PINWHEEL_ZP, Vector3(1, 0, 0)], [Vector3(0, 0, -1), Blocks.PINWHEEL_ZN, Vector3(-1, 0, 0)]]:
		check(Blocks.pinwheel_block(e[0]) == int(e[1]) and Blocks.pinwheel_dir(int(e[1])) == e[0] and Blocks.pinwheel_way(int(e[1]), false) == e[2]
			and Blocks.pinwheel_way(int(e[1]), true) == -(e[2] as Vector3) and int(Blocks.HITS[int(e[1])]) == int(Blocks.HITS[Blocks.PINWHEEL])
			and Blocks.drop(int(e[1])) == "item:pinwheel", "facing %s: left is %s, right the other way" % [str(e[0]), str(e[2])])
	r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
	# cheese fed in by a belt along the way it faces: left (-Z), right (+Z), left
	# (a belt, since cheese doesn't roll along bare ground)
	m.world.set_block(ARENA + Vector3i(-1, 0, 0), Blocks.CONV_XP)
	var sides: Array = []
	for n in 3:
		var c := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-0.4, 0.3, 0.5), Vector3(3.0, 0, 0))
		run(m, 1.2)
		var dz := c.pos.z - (ARENA.z + 0.5)
		check(absf(dz) > 0.5 and absf(c.pos.x - (ARENA.x + 0.5)) < 0.6, "cheese %d is carried out of a side (where it stops: cheese doesn't slide on ground) (%.2f across, %.2f along)" % [n + 1, dz, c.pos.x - (ARENA.x + 0.5)])
		sides.append(signf(dz))
		m.pickups.erase(c)
	check(sides == [-1.0, 1.0, -1.0], "left of the way it faces, then right, then left (%s)" % str(sides))
	check(seen.has("pinwheel_spin"), "with a spin")
	# cheese dropped still onto it is carried too, at belt speed (it is a conveyor)
	var still := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.6, 0.5), Vector3.ZERO)
	var fastest := 0.0
	for i in int(0.5 / DT):
		m.step(DT)
		fastest = maxf(fastest, absf(still.vel.z))
	check(is_equal_approx(fastest, Config.CONVEYOR_SPEED) and absf(still.vel.x) < 0.05 and signf(still.pos.z - (ARENA.z + 0.5)) == 1.0, "cheese dropped on it rides off to the right at belt speed (%.2f)" % fastest)
	m.pickups.erase(still)
	# Moon Cheese the same
	var moon := m.spawn_pickup(MoonCheese.SIDE, Vector3(ARENA) + Vector3(0.5, 0.6, 0.5), Vector3.ZERO)
	run(m, 0.8)
	check(moon.pos.z - (ARENA.z + 0.5) < -0.5, "a Moon Cheese is carried off to the left, stopping just past the side (%.2f)" % (moon.pos.z - (ARENA.z + 0.5)))
	m.pickups.erase(moon)
	# a rat landing on it is carried like on a belt: right, then (a new visit) left
	var rides: Array = []
	for n in 2:
		r.position = Vector3(ARENA) + Vector3(0.5, Blocks.BELT_H + 0.3, 0.5)
		r.vel = Vector3.ZERO
		run(m, 0.55)
		rides.append(signf(r.position.z - (ARENA.z + 0.5)))
		check(absf(r.position.z - (ARENA.z + 0.5)) > 0.5 and absf(r.position.x - (ARENA.x + 0.5)) < 0.1, "a rat that lands on it is carried off sideways (%.2f)" % (r.position.z - (ARENA.z + 0.5)))
		r.position = Vector3(ARENA) + Vector3(-6.5, 0, -6.5)
		run(m, 0.1)
	check(rides == [1.0, -1.0], "rats take turns too (%s)" % str(rides))
	# a chalk-path ghost never uses up a turn; the path shows both lanes
	var flip := bool(m.world.wheel_flip.get(ARENA, false))
	var path := GizmoArcs.path_for(m, ARENA, 0)
	check((path.get("lines", []) as Array).size() == 2 and bool(m.world.wheel_flip.get(ARENA, false)) == flip, "its chalk path shows both lanes and uses up no turn")
	# a Menagerie machine is carried as well (it moves as a rat does)
	var mm_m := mm_match({"mm_day_len": 900.0})
	flat_arena(mm_m, ARENA, 8)
	var b := arena_rat(mm_m, 0, "builder", Vector3(-1, 0, 0))
	rube_place(mm_m, b, "pinwheel", ARENA + Vector3i(0, -1, 0), Vector3(0, 0, 1))
	check(mm_m.world.get_cell(ARENA) == Blocks.PINWHEEL_ZP, "placed facing +Z")
	b.position = Vector3(ARENA) + Vector3(0.5, 0, 6.5)
	var bot := Automaton.new()
	check(bot is Rat, "a machine is a rat to gizmos")
	bot.free()
	b.position = Vector3(ARENA) + Vector3(0.5, Blocks.BELT_H + 0.2, 0.5)
	b.vel = Vector3.ZERO
	run(mm_m, 0.55)
	check(b.position.x - (ARENA.x + 0.5) > 0.5, "facing +Z, the first visitor goes left: +X (%.2f)" % (b.position.x - (ARENA.x + 0.5)))
	# broken, it forgets whose turn it was
	mm_m.world.set_block(ARENA, Blocks.AIR)
	check(not mm_m.world.wheel_flip.has(ARENA) and not mm_m.rube.pinwheels.has(ARENA), "dug up, it is forgotten")
	end(mm_m)
	end(m)


func test_long_sticky_hand() -> void:
	## The Long Sticky Hand: reaches up to 5 blocks in any direction (with a
	## clear line) to take cheese and sets it down just in front of itself
	## moving the way it faces. Cheese only: it ignores rats. Not through
	## walls, not beyond its reach, and never from its own front lane.
	var m := new_match()
	flat_arena(m, ARENA, 12)
	var r := arena_rat(m, 0, "scout", Vector3(-2, 0, -2))
	var seen := rube_fx(m)
	check(ClassDefs.GADGETS.has("longhand") and PlayerController.GIZMOS.has("longhand") and not ClassDefs.shop_item("longhand").is_empty(), "the Long Sticky Hand is in the Workshop and the Gizmos pocket")
	var why := rube_place(m, r, "longhand", ARENA + Vector3i(0, -1, 0), Vector3(1, 0, 0))
	check(why == "" and m.world.get_cell(ARENA) == Blocks.LHAND_XP, "placed facing the bright edge (%s, block %d)" % [why, m.world.get_cell(ARENA)])
	check(m.rube.longhands.has(ARENA), "the match knows it")
	r.position = Vector3(ARENA) + Vector3(-9.5, 0, -9.5)   # (out of its reach)
	# cheese 4 blocks behind it: taken, set down in front, moving forward
	var c := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-3.5, 0.15, 0.5), Vector3.ZERO)
	for i in 30:
		m.step(DT)
		if c.rig:
			break
	check(c.rig and seen.has("long_whip"), "cheese 4 blocks behind it is taken")
	run(m, Config.LONG_HAND_WHIP + Config.LONG_HAND_REEL + 0.1)
	check(not c.rig and seen.has("long_put") and c.vel.x > 2.0, "set down in front, moving the way it faces (%s)" % str(c.vel))
	run(m, 1.0)
	check(c.pos.x > ARENA.x + 1.0, "and it rolls on away from the hand (x +%.1f)" % (c.pos.x - ARENA.x))
	check(c.express and c.express_n >= 1, "an Express gizmo touch")
	m.pickups.erase(c)
	# beside it, 3 blocks off to the side
	run(m, Config.LONG_HAND_REST + 0.1)
	var c2 := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.15, 3.5), Vector3.ZERO)
	run(m, 0.3)
	check(c2.rig, "cheese beside it is taken too")
	run(m, 1.5)
	m.pickups.erase(c2)
	# too far, or behind a wall: left alone
	run(m, Config.LONG_HAND_REST + 0.1)
	var far := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(-6.5, 0.15, 0.5), Vector3.ZERO)
	for dy in 3:
		m.world.set_block(ARENA + Vector3i(0, dy, -2), Blocks.STONE)
	var walled := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(0.5, 0.15, -3.5), Vector3.ZERO)
	run(m, 0.6)
	check(not far.rig and not walled.rig, "nothing beyond 5 blocks, nothing behind a wall")
	m.pickups.erase(far)
	m.pickups.erase(walled)
	# its own front lane is left alone (what it just set down rolls away)
	var lane := m.spawn_pickup("cheese", Vector3(ARENA) + Vector3(3.5, 0.15, 0.5), Vector3.ZERO)
	run(m, 0.6)
	check(not lane.rig, "cheese in its own front lane is not taken back")
	m.pickups.erase(lane)
	# cheese only: rats of either team, on the ground or in the air, are left alone
	run(m, Config.LONG_HAND_REST + 0.1)
	seen.clear()
	var e := arena_rat(m, 1, "scout")
	e.position = Vector3(ARENA) + Vector3(-2.5, 0, 0.5)
	e.vel = Vector3.ZERO
	var mate := arena_rat(m, 0, "scout")
	mate.position = Vector3(ARENA) + Vector3(0.5, 2.0, 2.5)
	mate.vel = Vector3.ZERO
	mate.on_floor = false
	run(m, 0.6)
	check(not seen.has("long_whip") and e.knock <= 0.0 and mate.knock <= 0.0, "it never grabs a rat, enemy or teammate, grounded or in the air")
	end(m)


# ------------------------------------------------------------------ Rulez

func rulez_tmp_dir(tag: String) -> String:
	var dir := "user://rulez_test_%s_%d" % [tag, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func rulez_rm_dir(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d != null:
		for f: String in d.get_files():
			d.remove(f)
	DirAccess.remove_absolute(dir)


func test_rulez_model() -> void:
	## One dictionary of rules: every rule has a default (standard Burrow
	## Wars), only what differs is saved, anything unknown or wrong is dropped,
	## and the old Extras / Modifiers settings map onto it.
	var d := Rulez.defaults()
	var all_ids := Rulez.ids()
	check(d.size() == Rulez.DEFS.size() and all_ids.size() == d.size() and not Rulez.is_modified(d) and Rulez.overrides(d).is_empty() and Rulez.mutators(d).is_empty(),
		"%d rules, every one with a default: nothing modified, no old options on" % d.size())
	check(int(d["start_scrap"]) == Config.START_SCRAP and d["scrap_mult"] == 1.0 and d["price_pct"] == 100 and d["free_gizmos"] == false and d["free_gizmo_cap"] == 15
		and d["gizmo_hits"] == Config.GIZMO_HITS_ENEMY and d["gizmo_unbreakable"] == false and d["refund_pct"] == 100 and d["jam_mode"] == "standard" and d["jam_time"] == int(Config.JAM_TIME)
		and d["jam_spread"] == 3 and d["jam_flip_time"] == 15 and d["gravity"] == 1.0 and d["spring_power"] == 1.0 and d["jump_power"] == 1.0 and d["run_speed"] == 1.0 and d["dig_speed"] == 1.0
		and d["carry_pct"] == 100 and d["knockback"] == 1.0 and d["block_toughness"] == 100 and d["fragile_world"] == false and d["map_cheese"] == true and d["moon_cheese"] == true
		and int(d["moon_interval"]) == int(Config.MOON_EVERY) and int(d["setup_phase"]) == 0 and d["setup_scrap"] == Config.SETUP_STIPEND and d["roulette_every"] == int(Config.ROULETTE_EVERY)
		and d["event_gap"] == 1.0 and Config.RULEZ_VERSION == 2, "the defaults are standard Burrow Wars")
	# sliders: every one has its ends and step in Config.RULEZ_RANGE, the usual value on a step, and room both ways
	var sliders := 0
	for def: Dictionary in Rulez.DEFS:
		if String(def["kind"]) != "range":
			continue
		sliders += 1
		var id := String(def["id"])
		var sp := Rulez.span(id)
		check(Config.RULEZ_RANGE.has(id) and float(sp[0]) < float(sp[1]) and float(sp[2]) > 0.0 and float(def["def"]) >= float(sp[0]) and float(def["def"]) <= float(sp[1])
			and Rulez.eq(Rulez.valid(id, sp[0]), sp[0]) and Rulez.eq(Rulez.valid(id, sp[1]), sp[1]) and Rulez.eq(Rulez.valid(id, float(sp[1]) + 1000.0), sp[1])
			and Rulez.eq(Rulez.valid(id, float(sp[0]) - 1000.0), sp[0]) and (typeof(Rulez.valid(id, 1.0)) == TYPE_INT) == Rulez.whole(id),
			"%s slides %s to %s by %s, and anything outside stops at its ends" % [id, str(sp[0]), str(sp[1]), str(sp[2])])
	check(sliders == Config.RULEZ_RANGE.size() and sliders >= 20, "%d slider rules, each with a range" % sliders)
	check(Rulez.eq(Rulez.valid("gravity", 0.44), 0.4) and Rulez.eq(Rulez.valid("gravity", 0.46), 0.5) and Rulez.valid("price_pct", 52.4) == 50 and Rulez.valid("price_pct", 53) == 55
		and Rulez.eq(Rulez.valid("scrap_mult", 2.6), 2.5) and Rulez.valid("gravity", "low") == null and Rulez.valid("gravity", NAN) == null and Rulez.valid("gravity", true) == null,
		"a slider's value lands on its nearest step; words and not-numbers are refused")
	check(Rulez.number_text("gravity", 0.4) == "0.4x" and Rulez.number_text("setup_phase", 0) == "Off" and Rulez.number_text("setup_phase", 45) == "45 s" and Rulez.number_text("price_pct", 25) == "25%"
		and Rulez.number_text("carry_pct", 0) == "None" and Rulez.number_text("refund_pct", 0) == "Off" and Rulez.number_text("gizmo_hits", 24) == "24 hits" and Rulez.number_text("scrap_mult", 3.0) == "3x",
		"values read as the screen words them (%s, %s)" % [Rulez.number_text("gravity", 0.4), Rulez.number_text("scrap_mult", 3.0)])
	var starts := Rulez.start_only()
	check(starts.has("start_scrap") and starts.has("map_cheese") and starts.has("moon_cheese") and starts.has("setup_phase") and starts.has("setup_scrap") and starts.has("abandoned_gizmos")
		and not starts.has("gravity") and not starts.has("price_pct") and not starts.has("meteors"), "the rules that only count at a match's start: %s" % ", ".join(starts))
	# presets saved by the first Rulez version (fixed levels by name) still load
	var v1 := Rulez.clean({"workshop_sale": "clearance", "gizmo_durability": "tough", "gizmo_refund": false, "gravity": "heavy", "spring_power": "strong", "carry": "light",
		"knockback": "slapstick", "terrain": "paper", "event_freq": "chaos", "scrap_mult": 2})
	check(v1["price_pct"] == 25 and v1["gizmo_hits"] == 24 and v1["refund_pct"] == 0 and Rulez.eq(v1["gravity"], 1.3) and Rulez.eq(v1["spring_power"], 1.5) and v1["carry_pct"] == 50
		and Rulez.eq(v1["knockback"], 2.0) and v1["block_toughness"] == 50 and Rulez.eq(v1["event_gap"], 0.6) and Rulez.eq(v1["scrap_mult"], 2.0) and Rulez.overrides(v1).size() == 10,
		"a first-version preset maps onto today's sliders: %s" % str(Rulez.overrides(v1)))
	var v1b := Rulez.clean({"workshop_sale": "free", "gizmo_durability": "indestructible", "terrain": "fragile", "carry": "none", "gizmo_refund": true, "gravity": "normal"})
	check(v1b["free_gizmos"] == true and v1b["gizmo_unbreakable"] == true and v1b["fragile_world"] == true and v1b["carry_pct"] == 0 and Rulez.overrides(v1b).size() == 4,
		"(Free Gizmos, Indestructible, Fragile World and no carry slowdown too)")
	for tab: String in Rulez.TABS:
		check(tab == "presets" or not Rulez.ids(tab).is_empty(), "tab %s has rules" % tab)
	for def: Dictionary in Rulez.DEFS:
		check(Rulez.valid(String(def["id"]), def["def"]) == def["def"] and String(def["blurb"]) != "" and Rulez.TABS.has(String(def["tab"])), "%s: a valid default, a blurb, a tab" % def["id"])
	# cleaning: unknown ids and bad values go, JSON numbers are fine
	var c := Rulez.clean({"workshop_sale": "half", "nonsense": 9, "gravity": "sideways", "scrap_mult": 3.0, "start_scrap": 5000, "gizmo_refund": "yes", 7: true, "setup_phase": 45.0})
	check(c.size() == d.size() and c["price_pct"] == 50 and not c.has("nonsense") and not c.has("workshop_sale") and c["gravity"] == 1.0 and c["scrap_mult"] == 3.0 and typeof(c["scrap_mult"]) == TYPE_FLOAT
		and int(c["start_scrap"]) == Config.START_SCRAP_MAX and Config.START_SCRAP_MAX == 500 and c["refund_pct"] == 100 and c["setup_phase"] == 45 and typeof(c["setup_phase"]) == TYPE_INT, "clean keeps what is valid and drops the rest: %s" % str(Rulez.overrides(c)))
	check(Rulez.clean(null) == d and Rulez.clean([1, 2]) == d and Rulez.clean("x") == d, "anything that isn't a dictionary is the defaults")
	check(Rulez.clean({"map_cheese": false, "moon_cheese": false})["moon_cheese"] == true, "no cheese at all is never allowed: Moon Cheese comes back")
	# delta: only what differs
	var over := Rulez.overrides(c)
	check(over.size() == 4 and over.has("price_pct") and over.has("scrap_mult") and over.has("start_scrap") and over.has("setup_phase") and Rulez.is_modified(c),
		"overrides hold only what differs (%s)" % str(over))
	check(Rulez.clean(over) == c and Rulez.same(c, over), "and they rebuild the whole thing")
	# JSON round trip
	var text := Rulez.to_json("My Rules", "a note", c)
	var raw: Dictionary = JSON.parse_string(text)
	var keys: Array = raw.keys()
	keys.sort()
	check(keys == ["description", "name", "overrides", "version"] and (raw["overrides"] as Dictionary).size() == 4 and int(raw["version"]) == Config.RULEZ_VERSION,
		"a preset file is { name, description, version, overrides } and nothing else")
	var back := Rulez.from_json(text)
	check(back["name"] == "My Rules" and back["description"] == "a note" and Rulez.clean(back["overrides"]) == c, "it reads back as it was written")
	var later := Rulez.from_json('{"name": "Old", "overrides": {"gravity": "low", "a_rule_from_the_future": 4, "spring_power": 99}}')
	check(later["name"] == "Old" and later["overrides"] == {"gravity": 0.4, "spring_power": 6.0} and later["description"] == "" and int(later["version"]) == 1,
		"missing keys get defaults, unknown ones are dropped, a number off the end of its slider stops there (%s)" % str(later))
	check(Rulez.from_json("not json {{{").is_empty() and Rulez.from_json("[1,2,3]").is_empty() and Rulez.from_json('{"name": "x"}').is_empty() and Rulez.from_json('{"overrides": {}}').is_empty(),
		"a file that isn't a preset is nothing")
	# files
	var dir := rulez_tmp_dir("model")
	check(Rulez.sanitize("../../Evil Name!!") == "evil_name" and Rulez.sanitize("  ") == "preset" and Rulez.sanitize("A-b_c 9") == "a_b_c_9" and not Rulez.sanitize("x/y\\z:..").contains("/"),
		"file names are letters, digits and underscores (%s)" % Rulez.sanitize("../../Evil Name!!"))
	check(Rulez.save_preset("My Rules", "a note", c, dir) == "" and Rulez.preset_exists("my rules", dir) and FileAccess.file_exists(dir.path_join("my_rules.json")), "saved under its sanitized name")
	check(Rulez.save_preset("", "", c, dir) != "" and Rulez.save_preset("Jam Factory", "", c, dir) != "" and Rulez.save_preset("standard burrow", "", c, dir) != "",
		"no name, or an official preset's name, is refused")
	var f := FileAccess.open(dir.path_join("broken.json"), FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	f = FileAccess.open(dir.path_join("notes.txt"), FileAccess.WRITE)
	f.store_string("hello")
	f.close()
	var found := Rulez.load_presets(dir)
	check(found.size() == 1 and found[0]["name"] == "My Rules" and Rulez.clean(found[0]["overrides"]) == c, "loading skips the broken file and the stray one (%d found)" % found.size())
	check(Rulez.save_preset("My Rules", "changed", d, dir) == "" and Rulez.load_presets(dir).size() == 1 and (Rulez.load_presets(dir)[0]["overrides"] as Dictionary).is_empty(),
		"saving the same name again replaces the file")
	check(Rulez.preset_name(c, [{"name": "Mine", "overrides": over}]) == "Mine" and Rulez.badge(c) == "MODIFIED" and Rulez.badge(d) == "Standard Burrow",
		"the badge is the preset's name, or MODIFIED")
	check(Rulez.delete_preset("My Rules", dir) and Rulez.load_presets(dir).is_empty() and not Rulez.delete_preset("My Rules", dir), "and it can be deleted")
	check(Rulez.load_presets("user://no_such_rulez_folder").is_empty(), "no folder yet: no presets, no fuss")
	rulez_rm_dir(dir)
	# the old settings
	var old := Rulez.from_settings({"mutators": ["low_gravity", "scrap_rush", "setup_phase", "fragile_world", "meteors"], "moon_cheese": false, "start_scrap": 40})
	check(Rulez.eq(old["gravity"], Config.LOW_GRAVITY) and Rulez.eq(old["scrap_mult"], Config.SCRAP_RUSH) and int(old["setup_phase"]) == int(Config.SETUP_TIME) and old["fragile_world"] == true
		and old["meteors"] == true and old["moon_cheese"] == false and old["map_cheese"] == true and int(old["start_scrap"]) == 40, "the old Extras, Modifiers and ticks map onto rules")
	for id: String in Mutators.LIST:
		check(Rulez.mutators(Rulez.with_mutators(d, [id])) == [id], "%s maps to a rule and back" % id)
	var both := Rulez.from_settings({"mutators": ["low_gravity"], "rulez": {"gravity": "heavy", "junk": 1, "knockback": "slapstick"}})
	check(Rulez.eq(both["gravity"], 1.3) and Rulez.eq(both["knockback"], 2.0) and not both.has("junk"), "\"rulez\" goes on top of the old keys")
	check(Rulez.summary(d) == "Standard rules" and Rulez.summary(c, 2).ends_with("+2 more") and Rulez.changes(old).has("No Celestial Moon Cheese") and Rulez.changes(c).has("Workshop Prices: 50%"),
		"a readable summary: %s" % Rulez.summary(c, 2))
	# Free Build and the lobby ignore the Rulez
	var loud := {"gravity": 0.2, "spring_power": 6.0, "fragile_world": true, "price_pct": 10, "run_speed": 2.0, "meteors": true}
	var fb := new_match({"mode": "free", "rulez": loud})
	check(fb.rulez == d and fb.gravity() == 1.0 and fb.spring_scale() == 1.0 and fb.mutators.is_empty(), "Free Build plays the defaults whatever the Rulez say")
	end(fb)
	var lob := new_match({"mode": "lobby", "rulez": loud})
	check(lob.rulez == d and lob.gravity() == 1.0 and not lob.has_mutator("meteors"), "so does the lobby")
	end(lob)
	# remembered between sessions (and the first time, from the old keys)
	var keep := {}
	for k: String in ["rulez", "rulez_saved", "mutators", "moon_cheese", "map_cheese"]:
		keep[k] = Config.get_value(k)
	Config.set_value("rulez_saved", false)
	Config.set_value("mutators", ["cat_attack", "super_springs"])
	Config.set_value("moon_cheese", true)
	Config.set_value("map_cheese", true)
	var first := Rulez.remembered()
	check(first["cat_attack"] == true and Rulez.eq(first["spring_power"], Config.SUPER_SPRING_HEIGHT) and Rulez.overrides(first).size() == 2, "the first time, the old Extras and Modifiers are carried over")
	Rulez.remember(c)
	check(Rulez.remembered() == c and bool(Config.get_value("rulez_saved")) and Config.get_value("rulez") == over, "the last choice is remembered as its overrides")
	for k: String in keep:
		Config.set_value(k, keep[k])


func test_rulez_presets() -> void:
	## The six official presets: each applies cleanly and a match plays by it.
	var names: Array[String] = []
	for p: Dictionary in Rulez.OFFICIAL:
		names.append(String(p["name"]))
		var full := Rulez.clean(p["overrides"])
		var took := true
		for k: String in p["overrides"]:
			took = took and Rulez.eq(full[k], p["overrides"][k])
		check(took and Rulez.preset_name(full) == String(p["name"]) and String(p["description"]) != "" and Rulez.find_official(String(p["name"])) == p and Rulez.find_official(String(p["id"])) == p,
			"%s: every value applies, and the rules are recognised as it" % p["name"])
	check(names == ["Standard Burrow", "Jam Factory", "Express Engineers", "Paper-Thin Siege", "Kitchen Chaos", "Clearance Bin"], "the six presets: %s" % ", ".join(names))
	check(Rulez.official("standard")["overrides"].is_empty(), "Standard Burrow changes nothing")
	# Jam Factory
	var jf := new_match({"rulez": Rulez.official("jam_factory")["overrides"]})
	flat_arena(jf, ARENA, 8)
	var jr := arena_rat(jf, 0, "scout")
	var jfoe := arena_rat(jf, 1, "scout", Vector3(3, 0, 0))
	rube_place(jf, jr, "spring", ARENA + Vector3i(1, -1, 0), Vector3(1, 0, 0))
	var jcell := ARENA + Vector3i(1, 0, 0)
	check(jf.free_gizmos() and jf.price(jr, "spring") == 0 and jf.price(jr, "conveyor") == 0 and jf.price(jr, "catapult") == 0 and jf.price(jr, "jam") == Config.JAM_CHEAP_PRICE and Config.JAM_CHEAP_PRICE == 2
		and jf.price(jr, "tnt") == int(ClassDefs.shop_item("tnt")["cost"]), "Jam Factory: gizmos are free, Grape Jam is 2 scrap, the rest costs what it did")
	check(jf.world.get_cell(jcell) == Blocks.SPRING and jf.hits_for(jfoe, jcell, Blocks.SPRING) == 0 and jf.hits_for(null, jcell, Blocks.SPRING) == 0 and jf.hits_for(jr, jcell, Blocks.SPRING) > 0,
		"its gizmos can't be broken by the other team or a blast; their builder still takes them back")
	check(not jf.damage_block(jfoe, jcell, 999) and jf.world.get_cell(jcell) == Blocks.SPRING, "(a huge hit does nothing)")
	check(jf.rulez["jam_mode"] == "flip" and jf.moon.on, "Jelly Flip jam, Moon Cheese on")
	end(jf)
	# Express Engineers
	var ee := new_match({"rulez": Rulez.official("express_engineers")["overrides"]})
	var er := ee.spawn_rat(0, "scout", false)
	check(not ee.map_cheese() and ee.world.cheese_cells.is_empty() and ee.moon.on and is_equal_approx(ee.moon_every(), 45.0) and ee.abandoned_on()
		and ee.price(er, "conveyor") == 3 and ee.price(er, "spring") == 3, "Express Engineers: no cheese in the ground, Moon Cheese every 45 s, abandoned lines, half price")
	end(ee)
	# Paper-Thin Siege
	var ps := new_match({"rulez": Rulez.official("paper_thin_siege")["overrides"]})
	flat_arena(ps, ARENA, 6)
	var pr := arena_rat(ps, 0, "scout")
	var wall := ARENA + Vector3i(2, 0, 0)
	ps.world.set_block(wall, Blocks.STONE)
	var plain_hits := int(Blocks.HITS[Blocks.STONE])
	check(plain_hits > 1 and ps.hits_for(pr, wall, Blocks.STONE) == ceili(plain_hits * 0.5) and ps.hits_for(null, wall, Blocks.STONE) == ceili(plain_hits * 0.5),
		"Paper-Thin Siege: stone takes %d hits instead of %d" % [ceili(plain_hits * 0.5), plain_hits])
	check(ps.hits_for(pr, ARENA + Vector3i(0, -40, 0), Blocks.BEDROCK) == int(Blocks.HITS[Blocks.BEDROCK]), "(bedrock is still bedrock)")
	check(ps.has_mutator("tnt_madness") and ps.price(pr, "tnt") == 1 and ps.setup_phase.enabled() and is_equal_approx(ps.setup_time(), 75.0) and ps.price(pr, "spring") == 3,
		"TNT Madness on top of half price (TNT: %d), a 75 s Setup Phase" % ps.price(pr, "tnt"))
	end(ps)
	# Kitchen Chaos
	var kc := new_match({"rulez": Rulez.official("kitchen_chaos")["overrides"]})
	check(is_equal_approx(kc.gravity(), 0.4) and is_equal_approx(kc.spring_scale(), Config.SUPER_SPRING) and is_equal_approx(kc.knockback(), 2.0) and is_equal_approx(kc.launch_power(), 2.0)
		and kc.has_mutator("cat_attack") and kc.has_mutator("dog_sniff") and kc.has_mutator("blizzard") and kc.has_mutator("low_gravity") and kc.has_mutator("super_springs")
		and is_equal_approx(kc.event_gap(), 0.6), "Kitchen Chaos: low gravity, super springs, 2x knockback, the cat, the dog and the shredder on Chaos")
	end(kc)
	# Clearance Bin
	var cb := new_match({"rulez": Rulez.official("clearance_bin")["overrides"]})
	var cr := cb.spawn_rat(0, "scout", false)
	check(cr.scrap == 50 and cb.start_scrap() == 50 and Rulez.eq(cb.rulez["scrap_mult"], 3.0) and cb.has_mutator("scrap_rush") and cb.price(cr, "spring") == maxi(1, roundi(6 * 0.25))
		and cb.price(cr, "cannon") == roundi(26 * 0.25) and cb.price(cr, "jetpack") == roundi(14 * 0.25), "Clearance Bin: 50 scrap to start, 3x scrap, everything at a quarter (spring %d)" % cb.price(cr, "spring"))
	end(cb)
	# Standard: the mode's own starting scrap, the usual prices
	var st := new_match()
	var sr := st.spawn_rat(0, "scout", false)
	check(sr.scrap == Config.START_SCRAP and st.price(sr, "spring") == 6 and is_equal_approx(st.launch_power(), 1.0) and is_equal_approx(st.event_gap(), 1.0)
		and is_equal_approx(st.moon_every(), Config.MOON_EVERY), "Standard Burrow is the game as it was")
	end(st)
	var mm := mm_match()
	var mr := mm.spawn_rat(0, "scout", false)
	check(mr.scrap == Config.MM_START_SCRAP, "(the Menagerie keeps its own standard starting scrap: %d)" % mr.scrap)
	end(mm)
	# the dedicated server's --rulez takes a preset by name
	check(Rulez.find_official("Kitchen Chaos")["id"] == "kitchen_chaos" and Rulez.find_official("kitchen-chaos")["id"] == "kitchen_chaos" and Rulez.find_official("nope").is_empty(), "presets are found by name or id")
	var srv := DedicatedServer.rulez_from_options({"rulez": "Clearance Bin", "mutators": "meteors,low_gravity", "no-moon": true, "start-scrap": "80"})
	check(srv["price_pct"] == 25 and Rulez.eq(srv["scrap_mult"], 3.0) and srv["meteors"] == true and Rulez.eq(srv["gravity"], Config.LOW_GRAVITY) and srv["moon_cheese"] == false and int(srv["start_scrap"]) == 80,
		"a server's --rulez preset, with its other flags on top")
	check(DedicatedServer.rulez_from_options({}) == Rulez.defaults() and Rulez.preset_name(DedicatedServer.rulez_from_options({"rulez": "jam_factory"})) == "Jam Factory", "no flags: Standard Burrow")


func test_rulez_free_gizmo_cap() -> void:
	## The Free Gizmos rule: cheese-moving gizmos cost nothing and each rat
	## keeps 15 standing (the Free Gizmo Limit rule): placing a 16th pops its
	## oldest. And the price, refund and durability sliders.
	var m := new_match({"rulez": {"free_gizmos": true}})
	flat_arena(m, ARENA, 14)
	var r := arena_rat(m, 0, "builder")   # (Builders shop anywhere)
	var mate := arena_rat(m, 0, "builder", Vector3(0, 0, 6))
	run(m, 0.3)
	r.scrap = 0
	check(Config.FREE_GIZMO_CAP == 15 and m.free_gizmos() and m.buy_quote(r, "conveyor").cost == 0 and m.try_buy(r, "conveyor") == "" and int(r.gadgets.get("conveyor", 0)) == 3 and r.scrap == 0,
		"a pack of conveyors for nothing")
	check(m.price(r, "tnt") > 0 and m.price(r, "jetpack") > 0 and m.price(r, "trap") > 0, "TNT, gear and traps still cost scrap")
	var seen := rube_fx(m)
	var cells: Array[Vector3i] = []
	for i in Config.FREE_GIZMO_CAP:
		var on := ARENA + Vector3i(i - 7, -1, 2)
		r.position = Vector3(on) + Vector3(0.5, 1.0, -0.8)
		check(rube_place(m, r, "spring", on, Vector3(1, 0, 0)) == "", "spring %d placed" % (i + 1))
		cells.append(on + Vector3i(0, 1, 0))
	var standing := 0
	for c: Vector3i in cells:
		standing += 1 if m.world.get_cell(c) == Blocks.SPRING else 0
	check(standing == Config.FREE_GIZMO_CAP and m.free_standing(r) == Config.FREE_GIZMO_CAP and not seen.has("gizmo_pop"), "%d stand" % standing)
	mate.position = Vector3(ARENA) + Vector3(0.5, 0, 6.5)
	var mate_on := ARENA + Vector3i(0, -1, 8)
	rube_place(m, mate, "spring", mate_on, Vector3(1, 0, 0))
	var held := int(r.gadgets.get("spring", 0))
	var on16 := ARENA + Vector3i(0, -1, 4)
	r.position = Vector3(on16) + Vector3(0.5, 1.0, -0.8)
	check(rube_place(m, r, "spring", on16, Vector3(1, 0, 0)) == "" and m.world.get_cell(on16 + Vector3i(0, 1, 0)) == Blocks.SPRING, "a 16th goes down")
	check(m.world.get_cell(cells[0]) == Blocks.AIR and m.free_standing(r) == Config.FREE_GIZMO_CAP and seen.has("gizmo_pop"), "and the oldest pops: still %d" % m.free_standing(r))
	check(m.world.get_cell(cells[1]) == Blocks.SPRING and m.world.get_cell(cells[14]) == Blocks.SPRING, "(the second oldest and the newest are untouched)")
	check(int(r.gadgets.get("spring", 0)) == held and r.scrap == 0 and not m.gizmo_owner.has(cells[0]), "nothing is handed back for it (%d springs in the pocket, was %d; %d scrap)" % [int(r.gadgets.get("spring", 0)), held, r.scrap])
	check(m.world.get_cell(mate_on + Vector3i(0, 1, 0)) == Blocks.SPRING and m.free_standing(mate) == 1, "the cap is each rat's own: a teammate's spring stays")
	# one of them broken by hand leaves room again
	m.world.set_block(cells[5], Blocks.AIR)
	var on17 := ARENA + Vector3i(2, -1, 4)
	r.position = Vector3(on17) + Vector3(0.5, 1.0, -0.8)
	rube_place(m, r, "spring", on17, Vector3(1, 0, 0))
	check(m.world.get_cell(cells[1]) == Blocks.SPRING and m.free_standing(r) == Config.FREE_GIZMO_CAP, "a gizmo that is gone no longer counts")
	# a free gizmo is worth no refund
	var foe := arena_rat(m, 1, "scout", Vector3(1, 0, 3))
	check(m.refund_price(Blocks.SPRING) == 0 and m._refund_due(foe, cells[1], Blocks.SPRING).is_empty(), "broken by the other team, a free gizmo refunds nothing")
	end(m)
	# the usual sale: no cap
	var n := new_match()
	flat_arena(n, ARENA, 14)
	var nr := arena_rat(n, 0, "builder")
	for i in Config.FREE_GIZMO_CAP + 1:
		var on := ARENA + Vector3i(i - 7, -1, 2)
		nr.position = Vector3(on) + Vector3(0.5, 1.0, -0.8)
		rube_place(n, nr, "spring", on, Vector3(1, 0, 0))
	check(not n.free_gizmos() and n.world.get_cell(ARENA + Vector3i(-7, 0, 2)) == Blocks.SPRING and n.free_fifo.is_empty(), "at the usual prices nothing is capped")
	# and the other sale levels, the refund toggle and the durability levels
	var foe2 := arena_rat(n, 1, "scout", Vector3(-6, 0, 1))
	var gz := ARENA + Vector3i(-7, 0, 2)
	check(n.hits_for(foe2, gz, Blocks.SPRING) == Config.GIZMO_HITS_ENEMY and not n._refund_due(foe2, gz, Blocks.SPRING).is_empty(), "standard: 12 hits, refunded")
	end(n)
	var half := new_match({"rulez": {"price_pct": 50, "refund_pct": 0, "gizmo_hits": 24}})
	flat_arena(half, ARENA, 8)
	var hr := arena_rat(half, 0, "builder")
	var hf := arena_rat(half, 1, "scout", Vector3(2, 0, 1))
	rube_place(half, hr, "spring", ARENA + Vector3i(1, -1, 0), Vector3(1, 0, 0))
	var hc := ARENA + Vector3i(1, 0, 0)
	check(half.price(hr, "spring") == 3 and half.refund_price(Blocks.SPRING) == 3 and half._refund_due(hf, hc, Blocks.SPRING).is_empty(), "Half-Off: 3 scrap; with the refund off nothing comes back")
	check(half.hits_for(hf, hc, Blocks.SPRING) == 24, "Gizmo Durability 24: 24 hits for the other team")
	half.reinforced[hc] = 0
	check(half.hits_for(hf, hc, Blocks.SPRING) == 48, "(48 taped)")
	end(half)
	var frag := new_match({"rulez": {"gizmo_hits": 1}})
	flat_arena(frag, ARENA, 8)
	var fr := arena_rat(frag, 0, "builder")
	var ff := arena_rat(frag, 1, "scout", Vector3(2, 0, 1))
	rube_place(frag, fr, "spring", ARENA + Vector3i(1, -1, 0), Vector3(1, 0, 0))
	check(frag.hits_for(ff, ARENA + Vector3i(1, 0, 0), Blocks.SPRING) == 1 and frag.hits_for(null, ARENA + Vector3i(1, 0, 0), Blocks.SPRING) == 1, "Fragile: one hit")
	check(frag.damage_block(ff, ARENA + Vector3i(1, 0, 0), 1) and fr.scrap == Config.START_SCRAP + 6, "and it still refunds its price (%d)" % fr.scrap)
	end(frag)
	# the sliders past the old levels: a smaller limit, dearer prices, a bigger refund, tougher gizmos
	var wide := new_match({"rulez": {"free_gizmos": true, "free_gizmo_cap": 5}})
	flat_arena(wide, ARENA, 14)
	var wr := arena_rat(wide, 0, "builder")
	var wcells: Array[Vector3i] = []
	for i in 6:
		var on := ARENA + Vector3i(i - 3, -1, 2)
		wr.position = Vector3(on) + Vector3(0.5, 1.0, -0.8)
		rube_place(wide, wr, "spring", on, Vector3(1, 0, 0))
		wcells.append(on + Vector3i(0, 1, 0))
	check(wide.free_gizmo_cap() == 5 and wide.free_standing(wr) == 5 and wide.world.get_cell(wcells[0]) == Blocks.AIR and wide.world.get_cell(wcells[5]) == Blocks.SPRING,
		"Free Gizmo Limit 5: the 6th pops the 1st")
	end(wide)
	var dear := new_match({"rulez": {"price_pct": 300, "refund_pct": 200, "gizmo_hits": 100}})
	flat_arena(dear, ARENA, 8)
	var dr := arena_rat(dear, 0, "builder")
	var df := arena_rat(dear, 1, "scout", Vector3(2, 0, 1))
	check(dear.price(dr, "spring") == 18 and dear.price(dr, "cannon") == 78, "Workshop Prices 300%%: a spring is 18, a cannon %d" % dear.price(dr, "cannon"))
	rube_place(dear, dr, "spring", ARENA + Vector3i(1, -1, 0), Vector3(1, 0, 0))
	var dc := ARENA + Vector3i(1, 0, 0)
	var due := dear._refund_due(df, dc, Blocks.SPRING)
	check(dear.hits_for(df, dc, Blocks.SPRING) == 100 and not due.is_empty(), "Gizmo Durability 100: a hundred hits")
	var d_before := dr.scrap
	dear.damage_block(df, dc, 999)
	check(dr.scrap == d_before + 36, "Refund 200%%: broken by the other team it pays back twice its price (%d)" % (dr.scrap - d_before))
	end(dear)
	var cheap := new_match({"rulez": {"price_pct": 10, "scrap_mult": 0.25}})
	var chr := cheap.spawn_rat(0, "scout", false)
	check(cheap.price(chr, "spring") == 1 and cheap.price(chr, "cannon") == 3, "Workshop Prices 10%%: never under 1 scrap (spring %d, cannon %d)" % [cheap.price(chr, "spring"), cheap.price(chr, "cannon")])
	end(cheap)


func rulez_belt(m: Match, r: Rat, n: int) -> Array[Vector3i]:
	## A row of `n` conveyors along +X from the arena middle, built by `r`.
	var out: Array[Vector3i] = []
	for i in n:
		var on := ARENA + Vector3i(i, -1, 0)
		r.position = Vector3(on) + Vector3(0.5, 1.0, -1.2)
		rube_place(m, r, "conveyor", on, Vector3(1, 0, 0))
		out.append(on + Vector3i(0, 1, 0))
	return out


func test_rulez_jam_modes() -> void:
	## The Grape Jam Mode rule: Contagious creeps on to 3 more joined gizmos,
	## Permanent Clog stays until it is cleaned, Jelly Flip runs a belt
	## backwards for 15 s.
	var splash_at := Vector3(ARENA) + Vector3(0.5, 0.5, 0.5)
	# Contagious
	var c := new_match({"rulez": {"jam_mode": "contagious"}})
	flat_arena(c, ARENA, 12)
	var cr := arena_rat(c, 0, "builder")
	var cf := arena_rat(c, 1, "scout", Vector3(-6, 0, 4))
	var belt := rulez_belt(c, cr, 8)
	check(Blocks.is_conveyor(c.world.get_cell(belt[0])) and Blocks.is_conveyor(c.world.get_cell(belt[7])), "a belt of 8")
	cr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	c.jam_splash(splash_at, cf.id)
	var jammed := 0
	for cell: Vector3i in belt:
		jammed += 1 if c.world.jam.has(cell) else 0
	check(Config.JAM_SPREAD == 3 and c.world.jam.has(belt[2]) and not c.world.jam.has(belt[6]) and jammed == 3 + Config.JAM_SPREAD,
		"the splash reaches 3 and the jam creeps on to 3 more joined to them (%d jammed)" % jammed)
	check(c.world.jam.has(belt[5]) and c.world.live(belt[5]) == Blocks.STONE and c.world.flip.is_empty(), "the far ones are gummed up like the rest")
	run(c, Config.JAM_TIME + 0.3)
	check(c.world.jam.is_empty(), "and it all peels off after %d s" % int(Config.JAM_TIME))
	end(c)
	# standard, for the difference
	var s := new_match()
	flat_arena(s, ARENA, 12)
	var sr := arena_rat(s, 0, "builder")
	var sf := arena_rat(s, 1, "scout", Vector3(-6, 0, 4))
	var sbelt := rulez_belt(s, sr, 8)
	sr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	s.jam_splash(splash_at, sf.id)
	check(s.world.jam.size() == 3 and not s.world.jam.has(sbelt[3]), "(the standard jam stops where the splash does)")
	end(s)
	# Permanent Clog
	var p := new_match({"rulez": {"jam_mode": "permanent"}})
	flat_arena(p, ARENA, 12)
	var pr := arena_rat(p, 0, "builder")
	var pf := arena_rat(p, 1, "scout", Vector3(-6, 0, 4))
	var pbelt := rulez_belt(p, pr, 4)
	pr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	p.jam_splash(splash_at, pf.id)
	run(p, Config.JAM_TIME * 2.0 + 1.0)
	check(p.world.jam.size() == 3 and p.world.live(pbelt[0]) == Blocks.STONE, "a Permanent Clog is still there after %d s" % int(Config.JAM_TIME * 2.0))
	p.wipe_jam(pbelt[0])
	check(not p.world.jam.has(pbelt[0]) and p.world.jam.has(pbelt[1]) and Blocks.is_conveyor(p.world.live(pbelt[0])), "a teammate's bonk cleans one")
	var seen := rube_fx(p)
	p.whiteout_splash(Vector3(pbelt[1]) + Vector3(0.5, 0.5, 0.5), pr.id)
	check(p.world.jam.is_empty() and seen.has("jam_wipe"), "and White-Out cleans what it reaches")
	var packed := p.jam_packed()
	check(packed.is_empty(), "(nothing left to send)")
	end(p)
	# Jelly Flip
	var f := new_match({"rulez": {"jam_mode": "flip"}})
	flat_arena(f, ARENA, 12)
	var fr := arena_rat(f, 0, "builder")
	var ff := arena_rat(f, 1, "scout", Vector3(-6, 0, 4))
	var fbelt := rulez_belt(f, fr, 3)
	var spring_on := ARENA + Vector3i(0, -1, 1)
	fr.position = Vector3(spring_on) + Vector3(0.5, 1.0, 1.6)
	rube_place(f, fr, "spring", spring_on, Vector3(1, 0, 0))
	var spring := spring_on + Vector3i(0, 1, 0)
	fr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	var was := f.world.get_cell(fbelt[1])
	check(Blocks.conveyor_dir(was).x > 0.5 and Blocks.flipped(was) != was and Blocks.conveyor_dir(Blocks.flipped(was)).x < -0.5 and Blocks.flipped(Blocks.SPRING) == Blocks.SPRING
		and Blocks.flipped(Blocks.PINWHEEL) == Blocks.PINWHEEL_XN and Blocks.flipped(Blocks.ELBOW_ZP) == Blocks.ELBOW_ZN and Blocks.flipped(Blocks.ASPRING_XP) == Blocks.ASPRING_XN
		and Blocks.flipped(Blocks.FAN_XP) == Blocks.FAN_XP, "belts, elbows, angle springs and pinwheels have a way round; a spring or a fan has none")
	f.jam_splash(splash_at, ff.id)
	check(f.world.flip.has(fbelt[0]) and f.world.flip.has(fbelt[1]) and f.world.get_cell(fbelt[1]) == was and f.world.live(fbelt[1]) == Blocks.flipped(was),
		"a flipped belt is the same block, running the other way")
	check(f.world.jam.has(spring) and not f.world.flip.has(spring) and f.world.live(spring) == Blocks.STONE, "a spring has no other way to face: it is jammed as usual")
	var cheese := f.spawn_pickup("cheese", Vector3(fbelt[1]) + Vector3(0.5, 1.2, 0.5), Vector3.ZERO)
	cheese.lock_t = 99.0
	var x0 := cheese.pos.x
	run(f, 0.8)
	check(cheese.pos.x < x0 - 0.3, "cheese on it rides backwards (%.2f blocks)" % (cheese.pos.x - x0))
	f.pickups.erase(cheese)
	var rider := arena_rat(f, 0, "scout")
	rider.position = Vector3(fbelt[1]) + Vector3(0.5, 1.0, 0.5)
	rider.vel = Vector3.ZERO
	var rx := rider.position.x
	run(f, 0.5)
	check(rider.position.x < rx - 0.2, "so does a rat (%.2f blocks)" % (rider.position.x - rx))
	f.remove_rat(rider)
	# the snapshot carries which jams are flips
	var copy := new_match()
	copy.world.set_block(fbelt[1], was)
	copy.jam_apply(bytes_to_var(var_to_bytes(f.jam_packed())))
	check(copy.world.flip.has(fbelt[1]) and copy.world.live(fbelt[1]) == Blocks.flipped(was) and copy.world.jam.has(spring) and not copy.world.flip.has(spring), "a client gets the flip with the jam")
	copy.jam_apply(PackedInt32Array())
	check(copy.world.jam.is_empty() and copy.world.flip.is_empty(), "(and its end)")
	end(copy)
	run(f, Config.JAM_TIME - 1.0)
	check(not f.world.jam.has(spring) and f.world.flip.has(fbelt[1]), "the spring's jam peels at %d s; the flip goes on" % int(Config.JAM_TIME))
	run(f, Config.JAM_FLIP_TIME - Config.JAM_TIME + 0.5)
	check(f.world.jam.is_empty() and f.world.flip.is_empty() and f.world.live(fbelt[1]) == was and is_equal_approx(Config.JAM_FLIP_TIME, 15.0), "after 15 s the belt runs its own way again")
	f.jam_splash(splash_at, ff.id)
	f.wipe_jam(fbelt[0])
	check(not f.world.flip.has(fbelt[0]) and f.world.live(fbelt[0]) == f.world.get_cell(fbelt[0]), "a bonk from its own team turns it back at once")
	f._break(null, fbelt[1], was)
	check(not f.world.flip.has(fbelt[1]) and not f.world.jam.has(fbelt[1]), "and a broken one leaves nothing behind")
	end(f)


func test_rulez_physics_anticheat() -> void:
	## The Movement & Physics rules, and the server's anti-cheat with them:
	## a 2x bonk under low gravity and a super spring are honest moves.
	var m := new_match({"rulez": {"gravity": 0.4, "spring_power": 3.0, "knockback": 2.0, "carry_pct": 0}})
	flat_arena(m, ARENA, 14)
	var a := arena_rat(m, 0, "scout", Vector3(-1.2, 0, 0))
	var b := arena_rat(m, 1, "scout")
	run(m, 0.4)
	check(is_equal_approx(b.gravity_scale, Config.LOW_GRAVITY) and is_equal_approx(b.spring_scale, Config.SUPER_SPRING) and is_equal_approx(b.carry_scale, 0.0), "every rat gets the match's physics")
	a.yaw = -PI * 0.5
	check(m.try_bonk(a, b), "a bonk lands")
	var flat := Vector2(b.vel.x, b.vel.z).length()
	check(is_equal_approx(flat, Config.BONK_PUSH * 2.0) and is_equal_approx(b.vel.y, Config.BONK_POP * 2.0), "2x Slapstick: twice the shove and the pop (%.1f, %.1f)" % [flat, b.vel.y])
	var ac := AntiCheat.new()
	ac.log_violations = false
	var clock := [20000]
	ac.reset(9, b, clock[0])
	var bad := ""
	var far := b.position
	for i in 420:
		m.step(DT)
		if i % 2 == 0:
			clock[0] += 33
			var v := ac.check_move(9, b, b.position, clock[0])
			if v != "" and bad == "":
				bad = v
	check(bad == "" and (b.position - far).length() > 6.0, "the server accepts the whole flight, no strikes (%s; it flew %.1f blocks)" % [bad, (b.position - far).length()])
	# a super spring under low gravity
	var pad := ARENA + Vector3i(4, -1, 4)
	m.world.set_block(pad + Vector3i(0, 1, 0), Blocks.SPRING)
	b.position = Vector3(pad) + Vector3(0.5, 2.6, 0.5)
	b.vel = Vector3.ZERO
	b.knock = 0.0
	ac.reset(9, b, clock[0])
	bad = ""
	var top := b.position.y
	for i in 900:
		m.step(DT)
		top = maxf(top, b.position.y)
		if i % 2 == 0:
			clock[0] += 33
			var v := ac.check_move(9, b, b.position, clock[0])
			if v != "" and bad == "":
				bad = v
	check(bad == "" and top - pad.y > 20.0, "a super spring in low gravity is honest too (%s; %.0f blocks up)" % [bad, top - pad.y])
	# a blast is scaled the same way
	b.position = Vector3(ARENA) + Vector3(0.5, 0, 0.5)
	b.vel = Vector3.ZERO
	m.blast(Vector3(ARENA) + Vector3(-1.5, 0.5, 0.5), 2.0, 0)
	check(b.vel.length() > 9.0 * 1.6, "a blast throws twice as hard too (%.1f)" % b.vel.length())
	# Carry Slowdown
	b.carried = 2
	var none := b.move_speed()
	b.carried = 0
	check(is_equal_approx(none, b.move_speed()), "Carry Slowdown None: cheese costs no speed")
	end(m)
	var speeds := {}
	for pct: int in [200, 150, 100, 50, 0]:
		var cm := new_match({"rulez": {"carry_pct": pct}})
		var cr := cm.spawn_rat(0, "scout", false)
		cr.carried = 1
		speeds[pct] = cr.move_speed()
		cr.carried = 0
		speeds["empty"] = cr.move_speed()
		end(cm)
	check(float(speeds[200]) < float(speeds[150]) and float(speeds[150]) < float(speeds[100]) and float(speeds[100]) < float(speeds[50]) and float(speeds[50]) < float(speeds[0])
		and is_equal_approx(float(speeds[0]), float(speeds["empty"])) and is_equal_approx(float(speeds[100]), float(speeds["empty"]) * float(Config.CARRY_SPEED[1]))
		and float(speeds[200]) >= float(speeds["empty"]) * Config.CARRY_SPEED_MIN, "Carry Slowdown 200%% < 150%% < 100%% (the usual) < 50%% < none (%s)" % str(speeds))
	# Gravity and Spring Power levels
	var plain := new_match()
	flat_arena(plain, ARENA, 6)
	var base_jump := jump_height(plain)
	end(plain)
	var heavy := new_match({"rulez": {"gravity": 1.3, "spring_power": 1.5}})
	flat_arena(heavy, ARENA, 6)
	var heavy_jump := jump_height(heavy)
	check(is_equal_approx(heavy.gravity(), 1.3) and heavy_jump < base_jump * 0.9 and is_equal_approx(heavy.spring_scale() * heavy.spring_scale(), 1.5) and not heavy.has_mutator("low_gravity") and not heavy.has_mutator("super_springs"),
		"Heavy gravity: lower jumps (%.2f vs %.2f); 1.5x springs throw 1.5 times as high" % [heavy_jump, base_jump])
	var hr := arena_rat(heavy, 0, "scout")
	for i in 20:
		hr.step(DT)
	var hac := AntiCheat.new()
	hac.log_violations = false
	var t := 30000
	hac.reset(4, hr, t)
	hr.jump_pressed = true
	bad = ""
	for i in 200:
		hr.step(DT)
		hr.jump_pressed = false
		if i % 2 == 0:
			t += 33
			var v := hac.check_move(4, hr, hr.position, t)
			if v != "" and bad == "":
				bad = v
	check(bad == "", "and a heavy jump passes the server's checks (%s)" % bad)
	end(heavy)
	# the timers
	var tm := new_match({"mode": "race", "rulez": {"setup_phase": 45, "moon_interval": 30, "event_gap": 1.5, "moon_cheese": true}})
	check(tm.setup_phase.enabled() and is_equal_approx(tm.setup_phase.left, 45.0) and is_equal_approx(tm.setup_scout_at(), 18.0) and is_equal_approx(tm.moon_every(), 30.0) and is_equal_approx(tm.event_gap(), 1.5),
		"a 45 s Setup Phase (Scouts cross at 18 s), Moon Cheese every 30 s, events 1.5x apart")
	end(tm)


func test_rulez_sync() -> void:
	## Online: the host's rules reach every player whole (in the welcome's
	## settings), and in the lobby everyone sees what is about to be played,
	## also when the host changes it there.
	var rules := {"gravity": 0.4, "knockback": 1.5, "price_pct": 25, "jam_mode": "contagious", "dog_sniff": true, "start_scrap": 30}
	var host := new_match({"rulez": rules, "team_size": 1})
	var wire: Dictionary = bytes_to_var(var_to_bytes(host.settings))
	(wire["rulez"] as Dictionary)["made_up_rule"] = "anything"
	(wire["rulez"] as Dictionary)["spring_power"] = "all of it"
	var guest := Match.new()
	guest.auto_step = false
	add_child(guest)
	guest.setup(wire, false, true)
	check(guest.rulez == host.rulez and guest.mutators == host.mutators and Rulez.overrides(guest.rulez).size() == rules.size() + 1, "a player's game has the host's rules, every one (junk on the wire is dropped): %s / %s / %s / %s" % [str(Rulez.overrides(guest.rulez)), str(Rulez.overrides(host.rulez)), str(guest.mutators), str(host.mutators)])
	var hr := host.spawn_rat(0, "scout", false)
	var gr := guest.spawn_rat(0, "scout", false)
	check(is_equal_approx(gr.gravity_scale, hr.gravity_scale) and is_equal_approx(gr.gravity_scale, Config.LOW_GRAVITY) and guest.price(gr, "spring") == host.price(hr, "spring")
		and is_equal_approx(guest.knockback(), 1.5), "so its own rat moves, and its workshop prices, by them")
	end(guest)
	end(host)
	# the lobby
	var next := {"mode": "scrap", "rulez": Rulez.official("jam_factory")["overrides"], "team": 0, "class": "digger"}
	var ls := Match.lobby_settings(next)
	check(ls["next_mode"] == "scrap" and Rulez.clean(ls["next_rulez"]) == Rulez.clean(next["rulez"]), "the lobby's settings carry the next match's mode and Rulez")
	var lobby := new_match(ls)
	check(lobby.lobby and lobby.rulez == Rulez.defaults() and lobby.next_name == "Jam Factory" and lobby.next_mode == "scrap" and lobby.next_rulez_text().begins_with("RULEZ: Jam Factory")
		and lobby.next_rulez_text().contains("Free Gizmos"), "the playground itself plays the defaults, and says what comes next: %s" % lobby.next_rulez_text())
	var ns := NetServer.new()
	ns.m = lobby
	var snap: Dictionary = ns._snapshot()
	check(snap.has("rz") and Rulez.clean(snap["rz"][0]) == Rulez.clean(next["rulez"]) and snap["rz"][1] == "scrap", "it goes out in the snapshot")
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	rep.setup(bytes_to_var(var_to_bytes(lobby.settings)), false, true)
	check(rep.next_name == "Jam Factory" and rep.next_rulez == lobby.next_rulez, "a guest who joins has it from the welcome")
	for i in 40:
		snap = ns._snapshot()
	check(not snap.has("rz"), "(unchanged, it is not sent over and over)")
	# the host changes the Rulez in the lobby
	lobby.set_next_rulez(Rulez.clean({"gravity": 0.4, "meteors": true}))
	snap = ns._snapshot()
	check(snap.has("rz") and lobby.next_name == "" and lobby.next_rulez_text().begins_with("RULEZ: Custom") and lobby.settings["next_rulez"] == lobby.next_rulez, "a change goes out at once: %s" % lobby.next_rulez_text())
	var nc := NetClient.new(rep, {"rat": -99, "snap": bytes_to_var(var_to_bytes(snap)), "world": lobby.world.snapshot(), "private": {}})
	check(rep.next_rulez == {"gravity": 0.4, "meteors": true} and rep.next_rulez_text() == lobby.next_rulez_text(), "and every guest's banner follows: %s" % rep.next_rulez_text())
	rep.set_next_rulez({"gravity": "upside down", "hax": true})
	check(rep.next_rulez.is_empty(), "(nonsense from the wire is just the defaults)")
	check(nc != null, "(client built)")
	ns.free()
	end(rep)
	end(lobby)
	check(Net.PROTOCOL >= 37, "the wire version moved on (%d)" % Net.PROTOCOL)


func rulez_fly(m: Match, r: Rat, ac: AntiCheat, clock: Array, steps: int, each: Callable = Callable()) -> String:
	## Step the match `steps` times, reporting the rat's position to the
	## server's movement checks as a player's game would. Returns the first
	## thing the checks object to ("" = an honest flight).
	var bad := ""
	for i in steps:
		if each.is_valid():
			each.call(i)
		m.step(DT)
		if i % 2 == 0:
			clock[0] += 33
			var v := ac.check_move(9, r, r.position, clock[0])
			if v != "" and bad == "":
				bad = v
	return bad


func test_rulez_wide_rules() -> void:
	## The rules that came with the sliders (jump height, run speed, dig
	## speed, the jam's times and spread, setup scrap, the roulette's gap, how
	## tough blocks are), and the server's movement checks at both ends of
	## the physics sliders.
	var plain := new_match()
	flat_arena(plain, ARENA, 6)
	var base_jump := jump_height(plain)
	var pr := arena_rat(plain, 0, "scout")
	var base_speed := pr.move_speed()
	var base_dig := pr.dig_interval()
	var stone_hits := int(Blocks.HITS[Blocks.STONE])
	end(plain)
	var m := new_match({"rulez": {"jump_power": 2.0, "run_speed": 2.0, "dig_speed": 4.0, "block_toughness": 500}})
	flat_arena(m, ARENA, 14)
	var high := jump_height(m)
	var r := arena_rat(m, 0, "scout")
	check(high > base_jump * 1.85 and high < base_jump * 2.15, "Jump Height 2x: twice as high (%.2f vs %.2f blocks)" % [high, base_jump])
	check(is_equal_approx(r.move_speed(), base_speed * 2.0) and is_equal_approx(r.dig_interval(), base_dig / 4.0), "Run Speed 2x and Dig Speed 4x: %.1f blocks/s, a swing every %.3f s" % [r.move_speed(), r.dig_interval()])
	var wall := ARENA + Vector3i(3, 0, 3)
	m.world.set_block(wall, Blocks.STONE)
	check(m.hits_for(r, wall, Blocks.STONE) == stone_hits * 5 and m.hits_for(null, wall, Blocks.STONE) == stone_hits * 5, "Terrain Durability 500%%: stone takes %d hits" % (stone_hits * 5))
	m.world.set_block(wall, Blocks.AIR)
	# sprinting and jumping at twice the speed and height is an honest move
	run(m, 0.4)
	var ac := AntiCheat.new()
	ac.log_violations = false
	var clock := [50000]
	ac.reset(9, r, clock[0])
	r.sprint_held = true
	var x0 := r.position.x
	var far := [0.0]
	var bad := rulez_fly(m, r, ac, clock, 240, func(i: int) -> void:
		r.wish = Vector3(1, 0, 0) if (i / 30) % 2 == 0 else Vector3(-1, 0, 0)
		r.jump_pressed = i % 20 == 0 or i % 20 == 8   # (a jump, then the double jump)
		far[0] = maxf(far[0], absf(r.position.x - x0)))
	check(bad == "" and far[0] > 4.0, "sprinting and double-jumping at 2x passes the server's checks (%s; %.1f blocks out)" % [bad, far[0]])
	end(m)
	var soft := new_match({"rulez": {"block_toughness": 10, "dig_speed": 0.5}})
	var sr := soft.spawn_rat(0, "scout", false)
	check(soft.hits_for(sr, Vector3i(5, 5, 5), Blocks.STONE) == maxi(1, ceili(stone_hits * 0.1)) and is_equal_approx(sr.dig_interval(), base_dig * 2.0),
		"Terrain Durability 10%%: stone takes %d; Dig Speed 0.5x: half as many swings" % soft.hits_for(sr, Vector3i(5, 5, 5), Blocks.STONE))
	end(soft)
	# the floatiest the sliders go: every throw at once
	var f := new_match({"rulez": {"gravity": 0.2, "spring_power": 6.0, "jump_power": 3.0, "knockback": 4.0, "run_speed": 2.0}})
	flat_arena(f, ARENA, 14)
	var a := arena_rat(f, 0, "scout", Vector3(-1.2, 0, 0))
	var b := arena_rat(f, 1, "scout")
	run(f, 0.4)
	a.yaw = -PI * 0.5
	check(f.try_bonk(a, b) and is_equal_approx(Vector2(b.vel.x, b.vel.z).length(), Config.BONK_PUSH * 4.0), "Knockback 4x: four times the shove")
	clock[0] += 5000
	ac.reset(9, b, clock[0])
	bad = rulez_fly(f, b, ac, clock, 900)
	check(bad == "", "a 4x bonk at 0.2x gravity is honest all the way down (%s)" % bad)
	var pad := ARENA + Vector3i(4, -1, 4)
	f.world.set_block(pad + Vector3i(0, 1, 0), Blocks.SPRING)
	b.position = Vector3(pad) + Vector3(0.5, 2.6, 0.5)
	b.vel = Vector3.ZERO
	b.knock = 0.0
	ac.reset(9, b, clock[0])
	var top := [b.position.y]
	bad = rulez_fly(f, b, ac, clock, 1500, func(_i: int) -> void: top[0] = maxf(top[0], b.position.y))
	check(bad == "" and top[0] - pad.y > 30.0, "a 6x spring at 0.2x gravity too (%s; %.0f blocks up)" % [bad, top[0] - pad.y])
	b.position = Vector3(ARENA) + Vector3(0.5, 0.1, 0.5)
	b.vel = Vector3.ZERO
	run(f, 0.5)
	ac.reset(9, b, clock[0])
	bad = rulez_fly(f, b, ac, clock, 600, func(i: int) -> void: b.jump_pressed = i == 2 or i == 40)
	check(bad == "", "and a 3x jump with its double jump (%s)" % bad)
	end(f)
	# the heaviest: a jump still clears a block, and the checks agree
	var h := new_match({"rulez": {"gravity": 2.5, "jump_power": 0.75, "run_speed": 0.5, "knockback": 0.25}})
	flat_arena(h, ARENA, 8)
	var low := jump_height(h)
	var hr := arena_rat(h, 0, "scout")
	run(h, 0.4)
	check(low >= 1.0 and low < base_jump and is_equal_approx(hr.gravity_scale, 2.5) and is_equal_approx(hr.move_speed(), base_speed * 0.5),
		"Gravity 2.5x with the lowest jump: a rat still hops a block (%.2f blocks), at half speed" % low)
	ac.reset(9, hr, clock[0])
	bad = rulez_fly(h, hr, ac, clock, 240, func(i: int) -> void:
		hr.wish = Vector3(1, 0, 0) if (i / 40) % 2 == 0 else Vector3(-1, 0, 0)
		hr.jump_pressed = i % 30 == 0)
	check(bad == "", "heavy and slow passes the checks (%s)" % bad)
	end(h)
	# Grape Jam: its time and how far Contagious creeps
	var j := new_match({"rulez": {"jam_mode": "contagious", "jam_time": 30, "jam_spread": 6}})
	flat_arena(j, ARENA, 14)
	var jr := arena_rat(j, 0, "builder")
	var jf := arena_rat(j, 1, "scout", Vector3(-6, 0, 4))
	var belt := rulez_belt(j, jr, 12)
	jr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	j.jam_splash(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), jf.id)
	var jammed := 0
	for cell: Vector3i in belt:
		jammed += 1 if j.world.jam.has(cell) else 0
	check(jammed == 3 + 6 and is_equal_approx(j.jam_time(), 30.0), "Contagious Jam Spread 6: the splash's 3 and 6 more (%d jammed)" % jammed)
	run(j, Config.JAM_TIME + 2.0)
	check(j.world.jam.size() == jammed, "Grape Jam Time 30 s: still stuck after the usual %d s" % int(Config.JAM_TIME))
	run(j, 30.0 - Config.JAM_TIME - 1.5)
	check(j.world.jam.is_empty(), "and clean at 30 s")
	end(j)
	var fl := new_match({"rulez": {"jam_mode": "flip", "jam_flip_time": 5}})
	flat_arena(fl, ARENA, 12)
	var fr := arena_rat(fl, 0, "builder")
	var ff := arena_rat(fl, 1, "scout", Vector3(-6, 0, 4))
	rulez_belt(fl, fr, 3)
	fr.position = Vector3(ARENA) + Vector3(8.5, 0, 6.5)
	fl.jam_splash(Vector3(ARENA) + Vector3(0.5, 0.5, 0.5), ff.id)
	check(not fl.world.flip.is_empty(), "Jelly Flip turns the belt round")
	run(fl, 5.5)
	check(fl.world.flip.is_empty(), "Jelly Flip Time 5 s: it runs its own way again after 5")
	end(fl)
	# the Setup Phase's scrap and the roulette's gap
	var su := new_match({"rulez": {"setup_phase": 30, "setup_scrap": 100, "class_roulette": true, "roulette_every": 30, "moon_interval": 10, "event_gap": 0.2}})
	var sur := su.spawn_rat(0, "scout", false)
	run(su, 0.2)
	check(su.setup_phase.enabled() and is_equal_approx(su.setup_time(), 30.0) and su.setup_scrap() == 100 and sur.scrap == Config.START_SCRAP + 100,
		"a 30 s Setup Phase that hands out 100 scrap (%d in the pocket)" % sur.scrap)
	check(is_equal_approx(su.roulette_every(), 30.0) and is_equal_approx(su.moon_every(), 10.0) and is_equal_approx(su.event_gap(), 0.2), "Class Roulette every 30 s, Moon Cheese every 10 s, events 5 times as often")
	end(su)


func rulez_net_match(extra := {}) -> Array:
	## A hosted match with the host's rat, a guest on peer 5 and its server:
	## [match, host rat, guest rat, NetServer].
	var h := new_match(extra)
	var host := h.spawn_rat(0, "digger", false)
	var guest := h.spawn_rat(1, "digger", true)
	h.make_player(guest, 5, "Guest")
	var ns := NetServer.new()
	ns.m = h
	ns.seats[5] = guest
	return [h, host, guest, ns]


func test_rulez_live_change() -> void:
	## The game's owner changes the Rulez while a match runs (the admin
	## panel): only the owner may, most rules count at once for everyone, and
	## the ones that only count at a match's start wait for the next match.
	var had_pw := Net.admin_password
	var set := rulez_net_match({"rulez": {"start_scrap": 30, "setup_phase": 0}})
	var h: Match = set[0]
	var host: Rat = set[1]
	var guest: Rat = set[2]
	var ns: NetServer = set[3]
	var told: Array = []
	var toasts: Array = []
	h.rulez_changed.connect(func(over: Dictionary) -> void: told.append(over))
	h.toast.connect(func(text: String, _team: int) -> void: toasts.append(text))
	check(AdminTools.OPS.has("rulez") and AdminTools.is_owner(h, host) and AdminTools.can_set_rulez(h, host) and not AdminTools.is_owner(h, guest) and not AdminTools.is_owner(h, null),
		"the host owns the game; a joining player doesn't")
	var want := {"gravity": 0.5, "price_pct": 200, "knockback": 3.0, "run_speed": 1.5, "meteors": true, "start_scrap": 80, "setup_phase": 60, "map_cheese": false}
	var json := JSON.stringify(want)
	# a plain player, and an admin the host made one, are refused by the server
	ns.on_act(5, "admin", ["rulez", -1, json])
	check(Rulez.overrides(h.rulez).has("start_scrap") and not Rulez.overrides(h.rulez).has("gravity") and told.is_empty(), "a player's request changes nothing")
	AdminTools.run(h, host, "grant", guest.id)
	check(AdminTools.is_admin(h, guest) and not AdminTools.is_owner(h, guest) and not bool(ns._private(guest)["ow"]) and bool(ns._private(guest)["ad"]), "an admin the host made is not an owner")
	check(AdminTools.run(h, guest, "rulez", -1, json).contains("owner"), "and is told only the owner changes the Rulez")
	ns.on_act(5, "admin", ["rulez", -1, json])
	check(is_equal_approx(h.gravity(), 1.0) and told.is_empty(), "(the server refuses it too)")
	# nonsense
	check(AdminTools.run(h, host, "rulez", -1, "not json {{") != "" and AdminTools.run(h, host, "rulez", -1, "[1, 2]") != "" and AdminTools.run(h, host, "rulez", -1, "x".repeat(AdminTools.RULEZ_MAX + 1)) != ""
		and told.is_empty(), "rules that can't be read are refused")
	# the owner
	var price_before := h.price(host, "spring")
	var scrap_before := host.scrap
	var cheese_before := h.world.cheese_cells.size()
	var answer := AdminTools.run(h, host, "rulez", -1, json)
	check(answer.contains("next") and told.size() == 1, "the owner's change goes through, with a word about the rules that wait (%s)" % answer)
	check(is_equal_approx(h.gravity(), 0.5) and is_equal_approx(host.gravity_scale, 0.5) and is_equal_approx(guest.gravity_scale, 0.5) and is_equal_approx(h.knockback(), 3.0)
		and is_equal_approx(host.speed_scale, 1.5) and h.price(host, "spring") == price_before * 2 and h.has_mutator("meteors"),
		"gravity, knockback, run speed, prices and the meteors change at once, for every rat")
	check(h.rulez["start_scrap"] == 30 and h.rulez["setup_phase"] == 0 and h.rulez["map_cheese"] == true and host.scrap == scrap_before and h.world.cheese_cells.size() == cheese_before
		and not h.setup_phase.enabled(), "starting scrap, the Setup Phase and the ground cheese stay as this match began")
	check(h.next_rulez.get("start_scrap") == 80 and h.next_rulez.get("setup_phase") == 60 and h.next_rulez.get("map_cheese") == false and Rulez.eq(h.next_rulez.get("gravity"), 0.5)
		and told[0] == h.next_rulez, "and the next match gets all of it: %s" % str(h.next_rulez))
	check(toasts.size() == 1 and String(toasts[0]).begins_with("RULEZ changed:") and String(toasts[0]).contains("more"), "everyone is told what changed: %s" % (str(toasts[0]) if not toasts.is_empty() else ""))
	check(AdminTools.run(h, host, "rulez", -1, json).contains("already") and told.size() == 1, "the same rules again change nothing")
	# a player's game follows in the next snapshot, and one who joins later is built with them
	var snap: Dictionary = ns._snapshot()
	check(snap.has("rl") and not snap.has("rz") and Rulez.clean(snap["rl"][0]) == h.rulez and snap["rl"][1] == h.next_rulez, "the rules go out in the snapshot")
	var rep := Match.new()
	rep.auto_step = false
	add_child(rep)
	var first := {"mode": "race", "seed": 4242, "goal": 3, "rulez": {"start_scrap": 30, "moon_cheese": false}}
	rep.setup(first, false, true)
	var mine := rep.spawn_rat(1, "digger", false)
	var nc := NetClient.new(rep, {"rat": -99, "snap": bytes_to_var(var_to_bytes(snap)), "world": h.world.snapshot(), "private": {}})
	nc.on_snap(bytes_to_var(var_to_bytes(snap)))
	check(rep.rulez == h.rulez and rep.next_rulez == h.next_rulez and is_equal_approx(mine.gravity_scale, 0.5) and is_equal_approx(mine.speed_scale, 1.5) and rep.price(mine, "spring") == h.price(host, "spring"),
		"a player's game takes them: its own rat falls, runs and shops by the new rules")
	nc.on_snap({"rl": [{"gravity": "sideways", "hax": 1, "run_speed": 999}, {}]})
	check(is_equal_approx(rep.gravity(), 1.0) and is_equal_approx(mine.speed_scale, 2.0), "(what comes off the wire is cleaned: nonsense is dropped, numbers stop at the slider's end)")
	end(rep)
	var late := Match.new()
	late.auto_step = false
	add_child(late)
	late.setup(bytes_to_var(var_to_bytes(h.settings)), false, true)
	check(late.rulez == h.rulez and late.next_rulez == h.next_rulez, "a player who joins afterwards is built with the changed rules")
	end(late)
	for i in 40:
		snap = ns._snapshot()
	check(not snap.has("rl"), "(unchanged, they are not sent over and over)")
	# only start-of-match rules changed: nothing moves now, and it says so
	want["start_scrap"] = 200
	answer = AdminTools.run(h, host, "rulez", -1, JSON.stringify(want))
	check(answer.contains("next") and told.size() == 2 and h.rulez["start_scrap"] == 30 and h.next_rulez["start_scrap"] == 200 and String(toasts[-1]).contains("next match"), "a rule that only counts at the start is kept for the next match (%s)" % answer)
	# the next match starts with everything the owner chose
	var again := new_match({"rulez": told[-1]})
	var ar := again.spawn_rat(0, "scout", false)
	check(again.start_scrap() == 200 and ar.scrap >= 200 and again.setup_phase.enabled() and is_equal_approx(again.setup_time(), 60.0) and is_equal_approx(again.gravity(), 0.5) and again.world.cheese_cells.is_empty(),
		"the next match: 200 scrap, a 60 s Setup Phase, no cheese in the ground, the same gravity")
	end(again)
	# a dedicated server: whoever gives the server's own password is its owner
	Net.admin_password = "cheddar"
	Net.admins.erase(5)
	check(AdminTools.run(h, guest, "login", -1, "cheddar") == "" and Net.owners.has(5) and AdminTools.is_owner(h, guest) and bool(ns._private(guest)["ow"]), "the server's password makes an owner")
	ns.on_act(5, "admin", ["rulez", -1, JSON.stringify({"gravity": 2.0})])
	check(is_equal_approx(h.gravity(), 2.0) and h.next_rulez == {"gravity": 2.0}, "whose Rulez the server takes")
	var gone := Match.new()
	gone.auto_step = false
	add_child(gone)
	gone.setup({"mode": "race", "seed": 4242, "goal": 3}, false, true)
	var gr := gone.spawn_rat(0, "digger", false)
	check(not AdminTools.is_owner(gone, gr) and not AdminTools.can_set_rulez(gone, gr), "in a player's own game: not an owner until the server says so")
	gr.is_owner = true
	check(AdminTools.is_owner(gone, gr) and AdminTools.can_set_rulez(gone, gr), "(then the Rulez button is offered)")
	end(gone)
	Net.admin_password = had_pw
	Net.admins.clear()
	Net.owners.clear()
	Net._admin_fails.clear()
	ns.free()
	end(h)
	# the lobby: the owner sets the match about to start
	var lob := new_match(Match.lobby_settings({"mode": "race", "rulez": {}, "team": 0, "class": "digger"}))
	var lr := lob.spawn_rat(0, "digger", false)
	var heard: Array = []
	lob.rulez_changed.connect(func(over: Dictionary) -> void: heard.append(over))
	check(AdminTools.can_set_rulez(lob, lr) and AdminTools.run(lob, lr, "rulez", -1, JSON.stringify(Rulez.official("clearance_bin")["overrides"])) == "" and lob.next_name == "Clearance Bin"
		and heard.size() == 1 and lob.rulez == Rulez.defaults(), "in the lobby the owner's Rulez are the next match's (the playground keeps the defaults)")
	end(lob)
	# Free Build and the tutorial have no Rulez to change
	var fb := new_match({"mode": "free"})
	var fbr := fb.spawn_rat(0, "digger", false)
	check(not fb.rulez_live() and not AdminTools.can_set_rulez(fb, fbr) and AdminTools.run(fb, fbr, "rulez", -1, "{}").contains("no Rulez") and fb.set_rulez({"gravity": 0.2}).is_empty() and is_equal_approx(fb.gravity(), 1.0),
		"Free Build has none to change")
	end(fb)
	# the screens: the admin panel offers it to the owner only, and the folder tags what waits
	var m := new_match({"rulez": {"gravity": 0.4}})
	var me := m.spawn_rat(0, "digger", false)
	var hud := Hud.new()
	hud.m = m
	hud.rat = me
	var body := VBoxContainer.new()
	AdminPanel._match(body, hud)
	check(body.find_child("AdminRulez", true, false) is Button and (body.find_child("RulezNow", true, false) as Label).text.contains("Gravity"), "the admin panel has a Rulez button for the owner, and says what is being played")
	body.free()
	m.replica = true
	me.is_admin = true
	body = VBoxContainer.new()
	AdminPanel._match(body, hud)
	check(body.find_child("AdminRulez", true, false) == null and body.find_child("RulezNow", true, false) != null, "an admin who isn't the owner sees the rules but no button")
	body.free()
	m.replica = false
	hud.free()
	var panel := RulezPanel.new()
	panel.presets_dir = rulez_tmp_dir("live")
	panel.rulez = Rulez.clean(m.next_rulez)
	panel.live = true
	add_child(panel)
	var tagged: Array[String] = []
	for tab: String in ["gizmos", "movement", "world", "extras"]:
		panel.show_tab(tab)
		for id: String in Rulez.ids(tab):
			if panel._body.find_child("Rule_" + id, true, false).find_child("NextMatch", true, false) != null:
				tagged.append(id)
	tagged.sort()
	var starts := Rulez.start_only()
	starts.sort()
	check(tagged == starts and (panel.find_child("About", true, false) as Label).text.contains("NEXT MATCH"), "opened mid-match, the folder tags the rules that wait: %s" % ", ".join(tagged))
	rulez_rm_dir(panel.presets_dir)
	remove_child(panel)
	panel.free()
	end(m)


func test_rulez_panel() -> void:
	## The Rulez screen: five tabs, a row for every rule, presets that apply,
	## save and delete, and the MODIFIED badge. Game Setup opens it from one
	## button where the Extras and Modifiers drop-downs were.
	var dir := rulez_tmp_dir("panel")
	var panel := RulezPanel.new()
	panel.presets_dir = dir
	panel.rulez = Rulez.defaults()
	add_child(panel)
	var done: Array = []
	panel.closed.connect(func(r: Dictionary) -> void: done.append(r))
	check(panel.tab == "presets" and panel._tabs.size() == 5 and RulezPanel.WIDTH <= 1200.0 and RulezPanel.HEIGHT <= UiKit.MENU_SIZE.y, "five tabs, Presets first, inside a 1280x720 screen")
	check(panel._badge.text == "Standard Burrow" and panel.find_child("Apply", true, false) != null and panel.find_child("Save", true, false) != null and panel.find_child("Reset", true, false) != null
		and panel.find_child("Delete", true, false) == null, "the Presets page: Apply, Save Current as Preset..., Reset to Standard (no Delete on an official preset)")
	var listed := 0
	for p: Dictionary in Rulez.OFFICIAL:
		listed += 1 if panel.find_child("Preset_" + ("official:" + String(p["id"])).validate_node_name(), true, false) != null else 0
	check(listed == 6, "the six official presets are listed")
	for tab: String in Rulez.TABS:
		if tab == "presets":
			continue
		panel.show_tab(tab)
		var rows := 0
		for id: String in Rulez.ids(tab):
			var row := panel._body.find_child("Rule_" + id, true, false)
			rows += 1 if row != null and row.find_child("Pick", true, false) != null else 0
		check(panel.tab == tab and rows == Rulez.ids(tab).size() and (panel._tabs[tab] as Button).button_pressed, "%s: a row with a control for each of its %d rules" % [tab, rows])
	# dark ink on light paper
	var light_text := 0
	for l: Node in panel.find_children("*", "Label", true, false):
		var col := (l as Label).get_theme_color("font_color")
		light_text += 1 if col.get_luminance() > 0.6 else 0
	check(light_text == 0, "no light-on-dark text (%d light labels)" % light_text)
	# changing a rule
	panel.show_tab("gizmos")
	var strip := panel._body.find_child("Rule_jam_mode", true, false).find_child("Pick", true, false)
	var flip_btn: Button = null
	for b in strip.get_children():
		if (b as Button).get_meta("value") == "flip":
			flip_btn = b
	check(strip.get_child_count() == 4 and flip_btn != null, "Grape Jam Mode offers its four kinds")
	flip_btn.pressed.emit()
	check(panel.rulez["jam_mode"] == "flip" and panel._badge.text == "MODIFIED" and Rulez.is_modified(panel.rulez), "picking one changes the rule and the badge says MODIFIED")
	var scrap_row := panel._body.find_child("Rule_start_scrap", true, false)
	var slide := scrap_row.find_child("Pick", true, false) as HSlider
	slide.value = 120
	check(int(panel.rulez["start_scrap"]) == 120 and is_equal_approx(slide.max_value, float(Config.START_SCRAP_MAX)) and is_equal_approx(slide.min_value, 0.0)
		and (scrap_row.find_child("Value", true, false) as Label).text == "120", "Starting Scrap is a 0-500 slider that says its value")
	var price_row := panel._body.find_child("Rule_price_pct", true, false)
	var price := price_row.find_child("Pick", true, false) as HSlider
	var price_text := price_row.find_child("Value", true, false) as Label
	check(is_equal_approx(price.min_value, 10.0) and is_equal_approx(price.max_value, 300.0) and is_equal_approx(price.step, 5.0) and price_text.text == "100% (standard)", "Workshop Prices slides 10%% to 300%%: %s" % price_text.text)
	(price_row.find_child("Less", true, false) as Button).pressed.emit()
	(price_row.find_child("Less", true, false) as Button).pressed.emit()
	check(panel.rulez["price_pct"] == 90 and price_text.text == "90%" and is_equal_approx(price.value, 90.0), "- steps it down one step at a time (%s)" % price_text.text)
	(price_row.find_child("More", true, false) as Button).pressed.emit()
	check(panel.rulez["price_pct"] == 95, "+ steps it up")
	check(price.focus_mode == Control.FOCUS_ALL and (price_row.find_child("Less", true, false) as Button).focus_mode == Control.FOCUS_NONE, "a controller lands on the slider itself (left / right step it)")
	panel.show_tab("movement")
	var grav_row := panel._body.find_child("Rule_gravity", true, false)
	var grav := grav_row.find_child("Pick", true, false) as HSlider
	grav.value = 0.2
	check(Rulez.eq(panel.rulez["gravity"], 0.2) and is_equal_approx(grav.min_value, 0.2) and is_equal_approx(grav.max_value, 2.5) and (grav_row.find_child("Value", true, false) as Label).text == "0.2x",
		"Gravity slides in tenths from 0.2x to 2.5x")
	grav.value = 2.5
	check(Rulez.eq(panel.rulez["gravity"], 2.5) and typeof(panel.rulez["gravity"]) == TYPE_FLOAT, "(and up to the top)")
	grav.value = 1.0
	check(panel._body.find_child("NextMatch", true, false) == null, "from Game Setup no rule is tagged NEXT MATCH")
	panel.show_tab("world")
	(panel._body.find_child("Rule_map_cheese", true, false).find_child("Pick", true, false) as CheckBox).button_pressed = false
	check(panel.rulez["map_cheese"] == false and panel.rulez["moon_cheese"] == true, "Cheese in Ground off: a Moon-Cheese-only game")
	(panel._body.find_child("Rule_moon_cheese", true, false).find_child("Pick", true, false) as CheckBox).button_pressed = false
	check(panel.rulez["moon_cheese"] == false and panel.rulez["map_cheese"] == true
		and (panel._body.find_child("Rule_map_cheese", true, false).find_child("Pick", true, false) as CheckBox).button_pressed, "Moon Cheese off as well: the ground cheese ticks itself back on")
	# the bumpers and Q / E switch tabs, X / R resets
	var rb := InputEventJoypadButton.new()
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	panel._input(rb)
	check(panel.tab == "extras", "RB goes to the next tab")
	panel._input(rb)
	check(panel.tab == "presets", "and round to the first")
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	lb.pressed = true
	panel._input(lb)
	check(panel.tab == "extras", "LB goes back")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	panel._input(key)
	check(panel.tab == "presets", "E does what RB does")
	# presets: apply, save (with a second press to overwrite), delete (with a second press)
	panel.apply_preset("official:kitchen_chaos")
	check(panel.rulez == Rulez.clean(Rulez.official("kitchen_chaos")["overrides"]) and panel._badge.text == "Kitchen Chaos", "Apply Preset sets every rule; the badge is its name")
	panel.set_rule("event_gap", 1.5)
	check(panel._badge.text == "MODIFIED", "one tweak and it is MODIFIED again")
	check(panel.save_preset("", "") != "" and Rulez.load_presets(dir).is_empty(), "a preset needs a name")
	panel.save_preset("Calm Kitchen", "less shouting")
	var saved := Rulez.load_presets(dir)
	check(saved.size() == 1 and saved[0]["name"] == "Calm Kitchen" and saved[0]["description"] == "less shouting" and Rulez.clean(saved[0]["overrides"]) == panel.rulez
		and panel._badge.text == "Calm Kitchen" and panel.find_child("Delete", true, false) != null, "Save Current as Preset writes it; it is listed, with a Delete button")
	panel.set_rule("gravity", 1.3)
	panel.save_preset("calm kitchen", "")
	check(Rulez.eq(Rulez.clean(Rulez.load_presets(dir)[0]["overrides"])["gravity"], 0.4) and panel._note_text.contains("already saved"), "the same name asks before it replaces the file")
	panel.save_preset("calm kitchen", "")
	check(Rulez.load_presets(dir).size() == 1 and Rulez.eq(Rulez.clean(Rulez.load_presets(dir)[0]["overrides"])["gravity"], 1.3), "saving again replaces it")
	var custom_name := String(Rulez.load_presets(dir)[0]["name"])
	panel.delete_preset(custom_name)
	check(Rulez.load_presets(dir).size() == 1, "Delete asks first")
	panel.delete_preset(custom_name)
	check(Rulez.load_presets(dir).is_empty() and panel.find_child("Delete", true, false) == null, "and deletes on the second press")
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	panel._input(x)
	check(not Rulez.is_modified(panel.rulez) and panel._badge.text == "Standard Burrow", "X resets to Standard")
	panel.set_rule("knockback", 4.0)
	panel.close()
	check(done.size() == 1 and Rulez.eq(done[0]["knockback"], 4.0) and done[0].size() == Rulez.DEFS.size(), "Done hands the whole rule set back")
	remove_child(panel)
	panel.free()
	rulez_rm_dir(dir)
	# Game Setup: one Rulez button where Extras and Modifiers were
	var keep_rulez: Variant = Config.get_value("rulez")
	var keep_saved: Variant = Config.get_value("rulez_saved")
	var menu := MainMenu.new()
	add_child(menu)
	for mode: String in ["race", "menagerie"]:
		menu._mode = mode
		menu._rulez = Rulez.clean({"free_gizmos": true})
		menu._setup_page()
		var btn := menu._page.find_child("RulezButton", true, false) as Button
		var word := menu._page.find_child("RulezBadge", true, false)
		var words: Array[String] = []
		for l: Node in menu._page.find_children("*", "Label", true, false):
			words.append((l as Label).text)
		check(btn != null and word != null and (word.find_child("Word", true, false) as Label).text == "MODIFIED" and words.has("Rulez") and not words.has("Extras") and not words.has("Modifiers")
			and menu._page.find_children("*", "MenuButton", true, false).is_empty() and menu._page.find_child("StartScrap", true, false) == null,
			"%s setup: a Rulez button with a MODIFIED badge; no Extras or Modifiers drop-downs" % mode)
	menu._rulez = Rulez.clean(Rulez.official("jam_factory")["overrides"])
	menu._mode = "race"
	menu._setup_page()
	check((menu._page.find_child("RulezBadge", true, false).find_child("Word", true, false) as Label).text == "Jam Factory", "the badge names an official preset")
	menu.open_rulez()
	check(menu._rulez_panel != null and not menu.board.visible and menu._rulez_panel.rulez == menu._rulez, "the button opens the Rulez screen over the page")
	menu._rulez_panel.set_rule("gravity", 0.4)
	menu._rulez_panel.close()
	check(menu._rulez_panel == null and menu.board.visible and Rulez.eq(menu._rulez["gravity"], 0.4) and menu._page.find_child("RulezButton", true, false) != null
		and Config.get_value("rulez") == Rulez.overrides(menu._rulez), "Done brings the page back with the new rules, remembered")
	var started: Array = []
	menu.start_requested.connect(func(s: Dictionary) -> void: started.append(s))
	menu._start_race()
	check(started.size() == 1 and started[0]["rulez"] == Rulez.overrides(menu._rulez) and not started[0].has("mutators") and not started[0].has("moon_cheese"),
		"the match starts with \"rulez\": only what differs from standard")
	remove_child(menu)
	menu.free()
	Config.set_value("rulez", keep_rulez)
	Config.set_value("rulez_saved", keep_saved)



func test_papercraft_air_and_flowers() -> void:
	## The tech-audit papercraft pass (docs/TECH_AUDIT.md). All looks only:
	## nothing here reads or writes a rat's state, the match or the network.
	# the flowers and tufts sway and are brushed aside by the nearest rats
	var tex: Texture2D = load("res://assets/props/flower_0.png")
	var sm := PaperProps.sway_material(tex)
	check(sm.shader != null and sm.shader.resource_path.ends_with("paper_flower.gdshader"), "flowers and tufts draw with the swaying card shader")
	check(PaperProps.sway_material(tex) == sm, "one material per flower texture, shared by its whole batch")
	check(is_equal_approx(float(sm.get_shader_parameter("step_fps")), Config.VFX_STEP_FPS), "the breeze moves on the stepped clock")
	var batch := PaperProps.card_batch(tex, true, true, 3, true)
	check(batch.material_override == sm and batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a flower batch is one swaying draw with no shadow")
	var tree_card := PaperProps.card_batch(tex, false, false, 2)
	check(tree_card.material_override is StandardMaterial3D, "backdrop cards stay still")
	batch.free()
	tree_card.free()
	var rats: Array = []
	for i in 12:
		var n := Node3D.new()
		n.position = Vector3(float(i) * 2.0, 0, 0)
		rats.append(n)
	var hidden := Node3D.new()
	hidden.visible = false
	rats.append(hidden)
	var p := PaperProps.pushers_for(rats, Vector3.ZERO)
	check(p.size() == PaperProps.PUSHERS, "always %d pusher slots" % PaperProps.PUSHERS)
	check(p[0] == Vector4(0, 0, 0, 1) and p[1] == Vector4(2, 0, 0, 1), "nearest rats first, feet and an in-use flag")
	var used := 0
	for v: Vector4 in p:
		used += int(v.w)
	check(used == PaperProps.PUSHERS, "no more rats than slots")
	var far := PaperProps.pushers_for(rats, Vector3(500, 0, 0))
	check(far[0].w == 0.0, "rats far from the camera bend nothing")
	check(PaperProps.pushers_for([], Vector3.ZERO)[0] == Vector4.ZERO, "no rats: every slot empty")
	for n: Node3D in rats:
		n.free()
	# paper motes: none on Potato, none with Reduced motion or the switch off
	var keep_g: Variant = Config.get_value("graphics")
	var keep_rm: Variant = Config.get_value("reduced_motion")
	Config.set_value("reduced_motion", false)
	for level: String in Graphics.PROFILES:
		Config.set_value("graphics", level)
		var want := PaperMotes.wanted()
		check((want == 0) == (level == "low"), "%s: %d paper motes" % [level, want])
	Config.set_value("graphics", "high")
	var motes := PaperMotes.new()
	check(motes.visible and motes.multimesh != null and motes.multimesh.instance_count == Graphics.motes(), "the motes fill one MultiMesh")
	check(motes.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "motes cast no shadow")
	var seeds_ok := true
	for i in motes.multimesh.instance_count:
		var o := motes.multimesh.get_instance_transform(i).origin
		if o.x < 0.0 or o.x > 1.0 or o.y < 0.0 or o.y > 1.0 or o.z < 0.0 or o.z > 1.0:
			seeds_ok = false
	check(seeds_ok, "each mote's origin is only its seed (0-1): the shader places it round the camera")
	Config.set_value("reduced_motion", true)
	motes.apply()
	check(not motes.visible and motes.multimesh == null, "Reduced motion hides the motes")
	Config.set_value("reduced_motion", false)
	VisualSwitches.set_on("motes", false)
	motes.apply()
	check(not motes.visible, "so does the motes visual switch")
	VisualSwitches.set_on("motes", true)
	motes.apply()
	check(motes.visible, "and they come back")
	motes.free()
	Config.set_value("graphics", keep_g)
	Config.set_value("reduced_motion", keep_rm)
	# comic bursts and TNT smoke come from small pools: a chain reaction allocates nothing
	var m := new_match()
	flat_arena(m, ARENA, 6)
	var mv := MatchView.new()
	mv.m = m
	add_child(mv)
	mv.listener = arena_rat(m, 0, "digger")
	var at := mv.listener.position
	var count := func(cls: String) -> int:
		return mv.get_children().filter(func(n: Node) -> bool: return n.is_class(cls)).size()
	var sprites_before: int = count.call("Sprite3D")
	var smoke_before: int = count.call("CPUParticles3D")
	for i in 30:
		mv.comic_burst(at, 2.0)
		mv._smoke(at, 1.0)
	check(count.call("Sprite3D") - sprites_before <= MatchView.COMIC_POOL, "30 comic bursts reuse at most %d sprites" % MatchView.COMIC_POOL)
	check(count.call("CPUParticles3D") - smoke_before <= MatchView.SMOKE_POOL, "30 smoke puffs reuse at most %d emitters" % MatchView.SMOKE_POOL)
	remove_child(mv)
	mv.free()
	end(m)
	# round two: inked cut edges on Lite and Smooth, warmer shade, breathing rat cards
	for path: String in ["res://assets/shaders/terrain_lite.gdshader", "res://assets/shaders/terrain_smooth.gdshader"]:
		var names: Array = (load(path) as Shader).get_shader_uniform_list().map(func(u: Dictionary) -> String: return String(u["name"]))
		check(names.has("ink") and names.has("ink_width"), "%s draws the inked cut edge" % path.get_file())
	var sun := DirectionalLight3D.new()
	var keep_g2: Variant = Config.get_value("graphics")
	Config.set_value("graphics", "high")
	Graphics.apply_sun(sun)
	check(is_equal_approx(sun.shadow_opacity, Graphics.SHADOW_OPACITY) and Graphics.SHADOW_OPACITY < 0.86, "sun shadows are a little softer, so the warm shade shows")
	Config.set_value("graphics", "low")
	Graphics.apply_sun(sun)
	check(sun.shadow_opacity == 0.0, "and still off on Potato")
	Config.set_value("graphics", keep_g2)
	sun.free()
	var keep_rm2: Variant = Config.get_value("reduced_motion")
	Config.set_value("reduced_motion", false)
	check(RatSprite.breathe_amount() > 0.0 and RatSprite.breathe_amount() <= 0.03, "rat cards breathe, gently")
	Config.set_value("reduced_motion", true)
	check(RatSprite.breathe_amount() == 0.0, "not with Reduced motion")
	Config.set_value("reduced_motion", keep_rm2)
	# round three: paw-pat footsteps (sound only, reads rats, never writes them)
	var fm := new_match()
	flat_arena(fm, ARENA, 8)
	var me := arena_rat(fm, 0, "digger")
	var near_rat := arena_rat(fm, 1, "digger", Vector3(2, 0, 0))
	var far_rat := arena_rat(fm, 1, "digger", Vector3(6, 0, 0))
	var third := arena_rat(fm, 0, "digger", Vector3(4, 0, 0))
	var fs := Footsteps.new()
	var under := func(_p: Vector3) -> int: return Blocks.GRASS
	var rats4: Array = [me, near_rat, far_rat, third]
	for r: Rat in rats4:
		r.on_floor = true
	fs.step(rats4, me, 1.0 / 60.0, under)   # (first sight: remembers where everyone is)
	var heard: Array = []
	var steppers := {}
	for i in 60:   # one second at 6 blocks a second
		for r: Rat in rats4:
			r.position.x += 0.1
		var now_steps := fs.step(rats4, me, 1.0 / 60.0, under)
		for st: Array in now_steps:
			steppers[roundi(float(st[1].x) - me.position.x)] = true   # (0: you, 2, 4 or 6 blocks ahead: the others)
		heard.append_array(now_steps)
	var mine := heard.filter(func(st: Array) -> bool: return st[1].distance_to(me.position) < 0.5 or is_equal_approx(float(st[2]), Footsteps.OWN_GAIN))
	check(mine.size() >= 5 and mine.size() <= 8, "walking 6 blocks makes a step every %.1f blocks (%d)" % [Footsteps.STRIDE, mine.size()])
	check(heard.all(func(st: Array) -> bool: return String(st[0]).begins_with("step_soft_")), "grass is a soft pat")
	check(steppers.size() == 1 + Footsteps.OTHERS and not steppers.has(6), "only you and the %d nearest others step (%d)" % [Footsteps.OTHERS, steppers.size()])
	check(is_equal_approx(float(mine[0][2]), Footsteps.OWN_GAIN), "your own paws are quiet")
	var quiet := 0
	for i in 60:
		heard = fs.step(rats4, me, 1.0 / 60.0, under)   # (standing still)
		quiet += heard.size()
	check(quiet == 0, "standing still makes no steps")
	me.on_floor = false
	var air := 0
	for i in 30:
		me.position.x += 0.1
		air += fs.step([me], me, 1.0 / 60.0, under).size()
	check(air == 0, "nor does running through the air")
	me.on_floor = true
	me.position.x += 20.0
	check(fs.step([me], me, 1.0 / 60.0, under).is_empty(), "nor a teleport")
	check(Footsteps.surface(Blocks.STONE) == "hard" and Footsteps.surface(Blocks.BASE_BLUE) == "hard" and Footsteps.surface(Blocks.DIRT) == "soft", "stone and bases tap, dirt pats")
	for kind: String in ["soft", "hard"]:
		for n in Footsteps.VARIANTS:
			check(ResourceLoader.exists("res://assets/sfx/step_%s_%d.wav" % [kind, n + 1]), "step_%s_%d is there" % [kind, n + 1])
	for r: Rat in rats4:
		check(r.on_floor or r == me, "footsteps never change a rat")
	end(fm)
	# every pressed button clicks like a flicked index card
	var b := Button.new()
	add_child(b)
	check(b.pressed.is_connected(Sfx._ui_click), "a new button clicks when pressed")
	var quiet_b := Button.new()
	quiet_b.set_meta("no_click", true)
	add_child(quiet_b)
	check(not quiet_b.pressed.is_connected(Sfx._ui_click), "unless it asks not to")
	check(ResourceLoader.exists("res://assets/sfx/ui_click.wav"), "ui_click is there")
	b.free()
	quiet_b.free()

