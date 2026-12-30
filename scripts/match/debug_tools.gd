class_name DebugTools
## The debug menu's powers (scripts/ui/debug_panel.gd draws it; F2).
##
## Who may use it: only the player whose game this is, on their own machine -
## you offline, or the host of an online game. Never a joined player, an admin
## or anyone on a dedicated server.
## Where: Free Build, always. In any other mode, once that player has entered
## the code (CheatCode: Up Up Down Down Left Right Left Right B A) in the match.
## Not in the playground (the same code means infinite resources there) or in
## Learn to Play.
##
## Everything here runs on the authority and there is no network request for
## any of it: a client has nothing to send. can() is the only gate, and every
## action checks it.
##
## A match the code was used in never counts for the host's career or records
## (GameSession reads Match.debug_on).

const REACH := 80.0                 # how far "where you look" goes, in blocks
const PACK_SCRAP := 500
const PACK_EACH := 20               # of every material and gizmo
const SPEEDS := [0.1, 0.25, 0.5, 1.0, 2.0, 4.0]   # (offline only: online, everyone shares one clock)
const MODES := [["race", "Cheese Race"], ["scrap", "Scrap Race"], [CaptureSystem.MODE, "Capture the Cheese"],
	["menagerie", "Menagerie"], ["free", "Free Build"]]
const MAP_NEW := "new"
const MAP_FLAT := "flat"            # (Free Build only)


static func is_host(m: Match, rat: Rat) -> bool:
	return m != null and rat != null and not m.replica and m.remote == null and not rat.is_bot and rat.net_peer == 0


static func allowed_here(m: Match) -> bool:
	return not m.lobby and not bool(m.settings.get("tutorial", false))


static func can(m: Match, rat: Rat) -> bool:
	return is_host(m, rat) and allowed_here(m) and (m.free_mode or m.debug_on)


static func why_not(m: Match, rat: Rat) -> String:
	## What to tell someone who can't open it ("" = they can).
	if can(m, rat):
		return ""
	if not is_host(m, rat):
		return "Only the host can open the debug menu."
	if not allowed_here(m):
		return "There's no debug menu here."
	return "Enter the code first to open the debug menu."


static func unlock(m: Match, rat: Rat) -> String:
	## The code was entered in a match. "" when the menu is open to them now.
	if can(m, rat):
		return ""
	if not is_host(m, rat):
		return "Nice try - only the host knows that one."
	if not allowed_here(m):
		return "There's no debug menu here."
	m.debug_on = true
	m.toast.emit("The host turned on the debug menu.", -1)
	m.fx.emit("cheat", rat.position, 1)
	Log.info("debug menu on (mode %s)" % m.mode_name())
	return ""


# ---------------------------------------------------------------- your rat

static func toggle_fly(m: Match, rat: Rat) -> void:
	if can(m, rat):
		rat.flying = not rat.flying


static func toggle_safe(m: Match, rat: Rat) -> void:
	if can(m, rat):
		m.debug_safe = -1 if m.debug_safe == rat.id else rat.id


static func protect(m: Match) -> void:
	## Every tick, before anyone moves: the rat nothing can hurt.
	var r := m.rat_by_id(m.debug_safe)
	if r == null or r.is_bot or r.net_peer != 0:
		m.debug_safe = -1
		return
	r.stun = 0.0
	r.knock = 0.0
	r.slow = 0.0
	r.evict_hits = 0
	r.lava_grace = 1.0
	r.mm_immune = maxf(r.mm_immune, 0.5)
	r.stamina = r.max_stamina()


static func fill_pack(m: Match, rat: Rat) -> String:
	if not can(m, rat):
		return why_not(m, rat)
	rat.scrap = maxi(rat.scrap, PACK_SCRAP)
	for mat: String in ClassDefs.MAT_BLOCK:
		rat.mats[mat] = maxi(int(rat.mats.get(mat, 0)), PACK_EACH)
	for g: String in ClassDefs.GADGET_NAME:
		if g == "pumpgun" and not m.menagerie.live():
			continue   # (it only works on machines)
		rat.gadgets[g] = maxi(int(rat.gadgets.get(g, 0)), 1 if g == "wrench" or g == "pumpgun" else PACK_EACH)
	return ""


static func aim(m: Match, from: Vector3, look: Vector3) -> Dictionary:
	return m.world.raycast(from, look, REACH)


static func teleport(m: Match, rat: Rat, at: Dictionary) -> String:
	## Onto the block you look at (or in front of it, for a wall).
	if not can(m, rat):
		return why_not(m, rat)
	if at.is_empty():
		return "Look at a block to go there."
	var cell := Vector3i(at["cell"]) + Vector3i(at["normal"])
	if not VoxelWorld.in_bounds(cell) or cell.y < 1:
		return "That's outside the map."
	m.siege.release(rat)
	m.zip.drop(rat)
	m.release_grip(rat)
	if rat.in_barrel >= 0:
		m.siege.climb_out(rat)
	rat.position = Vector3(cell.x + 0.5, cell.y + 0.05, cell.z + 0.5)
	rat.prev_pos = rat.position
	rat.vel = Vector3.ZERO
	rat.unstick()
	return ""


# ---------------------------------------------------------------- the match

static func spawn_items(m: Match) -> Array:
	## What the menu can put down: the Sandbox's loose things and events
	## everywhere, its machines where machines can live.
	return Sandbox.items().filter(func(it: Dictionary) -> bool:
		var act := String(it["do"])
		return act == "pickup" or act == "event" or ((act == "mob" or act == "clear") and m.menagerie.live()))


static func spawn(m: Match, rat: Rat, id: String, at: Dictionary, look: Vector3) -> String:
	if not can(m, rat):
		return why_not(m, rat)
	return Sandbox.use(m, rat, id, at, look, REACH + 2.0)


static func toggle_bots(m: Match, rat: Rat) -> void:
	if can(m, rat):
		m.bots_paused = not m.bots_paused


static func toggle_machines(m: Match, rat: Rat) -> void:
	## The Menagerie's machines, nests, sentries and its day / night clock.
	if can(m, rat):
		m.machines_paused = not m.machines_paused


static func skip_phase(m: Match, rat: Rat) -> String:
	## Menagerie: straight to dusk, or to dawn.
	if not can(m, rat):
		return why_not(m, rat)
	if not m.menagerie.on:
		return "Only the Menagerie has nights."
	m.machines_paused = false   # (or its clock would never get there)
	end_setup(m, rat)
	m.menagerie.phase_t = 0.0
	return ""


static func end_setup(m: Match, rat: Rat) -> void:
	if can(m, rat) and m.setup_phase.active:
		m.setup_phase.finish()


static func score_step(m: Match) -> int:
	return maxi(1, m.goal / 10) if m.scrap_race else 1


static func has_score(m: Match) -> bool:
	return not m.free_mode and not m.lobby


static func add_score(m: Match, rat: Rat, team: int, n: int) -> String:
	if not can(m, rat):
		return why_not(m, rat)
	if not has_score(m) or m.over:
		return "There's no score to change here."
	m.scores[team] = maxi(0, m.scores[team] + n)
	m.score_changed.emit()
	m._check_win(team)
	return ""


# ---------------------------------------------------------------- jumping to a map

static func maps(mode: String) -> Array:
	## [key, name] for each map the mode can be played on.
	var list: Array = [[MAP_NEW, "Cavern Fields" if mode == "menagerie" else "New map from seed"]]
	if mode == "free":
		list.append([MAP_FLAT, "Flat build plot"])
	for a: Array in Arenas.LIST:
		list.append([String(a[0]), String(a[1])])
	return list


static func map_now(m: Match) -> String:
	if Match.flat_plot(m.settings):
		return MAP_FLAT
	var arena := String(m.settings.get("arena", ""))
	return arena if Arenas.has(arena) else MAP_NEW


static func jump_settings(last: Dictionary, mode: String, map: String, map_seed: int, size: int) -> Dictionary:
	## The settings for the match to jump into: what you are playing now (its
	## rules, its server) with another mode and map, and the menu still open.
	var s := last.duplicate()
	for old: String in ["arena", "map_file", "flat", "lobby", "infinite", "tutorial", "next_rulez", "editor", "layout"]:   # (the last two: the level editor's, of the map you leave)
		s.erase(old)
	s["mode"] = mode
	s["seed"] = map_seed
	s["team_size"] = size
	s["debug"] = true
	match mode:
		"scrap": s["goal"] = int(Config.get_value("scrap_goal"))
		"free": s["goal"] = 9999
		CaptureSystem.MODE: s["goal"] = int(Config.get_value("ctc_goal"))
		_: s["goal"] = 8
	if mode == "menagerie" or mode == "free":
		s["team"] = 0
	if mode == "free":
		s["class"] = "maestro"
	elif not ClassDefs.ORDER.has(String(s.get("class", ""))):
		var picked := String(Config.get_value("last_class"))
		s["class"] = picked if ClassDefs.ORDER.has(picked) else "digger"
	if map == MAP_FLAT and mode == "free":
		s["flat"] = true
	elif Arenas.has(map):
		s["arena"] = map
	elif mode == "menagerie":
		s["mm_map"] = "cavern"
	return s


static func jump(m: Match, rat: Rat, mode: String, map: String, map_seed: int, size: int) -> Dictionary:
	## jump_settings() for this match as it stands: your class and team now,
	## and the rules as last changed. Empty if you may not.
	if not can(m, rat):
		return {}
	var now := m.settings.duplicate()
	now["class"] = rat.class_id
	now["team"] = rat.team
	if m.rulez_live():
		now["rulez"] = m.next_rulez.duplicate()
	return jump_settings(now, mode, map, map_seed, size)


static func facts(m: Match, rat: Rat, at: Dictionary) -> String:
	## One line to paste into a bug report.
	var p := rat.position
	var map := map_now(m)
	var line := "%s, %s, seed %d, at %.1f %.1f %.1f, %s" % [m.mode_name(), "saved map" if String(m.settings.get("map_file", "")) != "" else map,
		int(m.settings.get("seed", 1)), p.x, p.y, p.z, "%d:%02d in" % [int(m.time) / 60, int(m.time) % 60]]
	if not at.is_empty():
		var c := Vector3i(at["cell"])
		line += ", looking at %s (%d %d %d)" % [Blocks.block_name(int(at["id"])), c.x, c.y, c.z]
	return line
