class_name PlayerController
extends Node3D
## Human input -> rat intent + requests to the Match authority.
## Owns the camera (first / third person with terrain collision), the tool
## mode (dig / chisel / pantograph), the siege-machine control mode, and the
## team-coloured highlight on whatever the crosshair targets.

signal notice(text: String)
signal config_requested          # C: the tool's settings (paint colour, blueprint turns)

enum Tool { DIG, CHISEL, PANTOGRAPH, BRUSH }

## The hotbar and the shortcut pad (the UI handoff). One bar of nine slots
## with fixed jobs: 1-2 building blocks, 3-4 mobility, 5-6 traps and
## defence, 7-8 weapons and tools, 9 Flex (anything). The mouse wheel (or LB
## / RB) steps one slot at a time, wrapping, and 1-9 pick a slot; selecting
## a slot only equips it. Beside the bar four shortcuts in a + (Q top, E
## left, R right, T bottom; the D-pad): Up and Right are global (the class's
## main ability, Bonk), Left and Down follow the item in hand (CONTEXT) -
## the other item of its pair, the Chisel, worn gear, the Wrench... The Pack
## (I) lists everything the rat has and assigns entries to both, the pad per
## category or for all categories at once.
const SLOTS := 9
const PAD_DIRS := ["up", "left", "right", "down"]
const PAD_ACTION := {"up": "shortcut_up", "left": "shortcut_left", "right": "shortcut_right", "down": "shortcut_down"}
const SLOT_ROLE := ["blocks", "blocks", "mobility", "mobility", "defense", "defense", "tools", "tools", "flex"]
const ROLE_NAME := {"blocks": "Blocks", "mobility": "Mobility", "defense": "Traps & defense", "tools": "Weapons & tools", "flex": "Flex"}
const ROLE_HINT := {"blocks": "dirt, stone, ice, obsidian, painted or team blocks", "mobility": "ladders, springs, highways, conveyors, wall springs, impulse grenades, teleporters",
	"defense": "traps, TNT, decoys, squeakers, gates, stashes, sentries", "tools": "the Wrench, Pump Gun, Pantograph, Colour Brush, Chisel and Bonk", "flex": "anything"}
const PAIRS := {"blocks": [0, 1], "mobility": [2, 3], "defense": [4, 5], "tools": [6, 7]}
const MOBILITY := ["ladder", "spring", "highway", "conveyor", "impulse", "wallspring", "teleporter"]
const DEFENSE := ["trap", "sticky", "pitfall", "tnt", "dynamite", "decoy", "windup", "squeaker", "gate", "stash", "scrap_sentry", "glue_sentry"]
const TOOLS := ["wrench", "pumpgun", "pantograph", "paintbrush", "chisel", "bonk"]
## Contextual shortcut actions (Left / Down): bound like an entry, resolved against the hand.
const ACTIONS := {"@other": "Other in pair", "@chisel": "Chisel", "@gear": "Use worn gear", "@wrench": "Wrench",
	"@build": "Last building slot", "@rotate": "Rotate copy", "@mirror": "Mirror copy", "@sample": "Sample colour", "@palette": "Palette"}
## The categories Left and Down are edited for ("all" overrides every one).
const SCOPES := ["all", "blocks", "mobility", "defense", "tools", "chisel", "pantograph", "paintbrush", "other"]
const SCOPE_NAME := {"all": "All categories", "blocks": "Blocks", "mobility": "Mobility", "defense": "Traps & defense", "tools": "Weapons & tools",
	"chisel": "Chisel", "pantograph": "Pantograph", "paintbrush": "Colour Brush", "other": "Other items"}
## What Left and Down do for each category of item in hand, until the player rebinds them.
const CONTEXT := {"blocks": ["@other", "@chisel"], "mobility": ["@gear", "@other"], "defense": ["@wrench", "@other"],
	"tools": ["@gear", "@other"], "chisel": ["@gear", "@build"], "pantograph": ["@rotate", "@mirror"],
	"paintbrush": ["@sample", "@palette"], "other": ["@gear", "@build"]}
static var loadout_path := "user://loadouts.cfg"   # (tests point it elsewhere)
static var loadouts_on := true     # (the test runners switch saved loadouts off)
const BRUSH_REACH := 6.0
var hotbar: Array[String] = []     # the nine slots ("" = empty; a used-up entry stays where it is)
var sel := 0                       # the hotbar slot selected (the last numbered slot while an off-bar tool is in hand)
var pad_global: Dictionary = {"up": "", "right": ""}   # Up and Right: the same in every category
var pad_over: Dictionary = {}      # scope -> {"left" / "down": entry or @action}: the player's own Left / Down bindings
var hand := ""                     # an entry in hand that isn't the selected slot (a shortcut took it up): "" = the slot's
var hand_from := ""                # which shortcut put it there (the HUD outlines that one)
var cat := ""                      # what kind of entry is in hand: blocks, gadgets, equipment, abilities, bonk, resources ("" empty)
var _gear_key := ""                # the action holding hold-to-use gear down (a shortcut, or "place")
var _auto_seen: Dictionary = {}    # entries already given a free slot once (see _auto_fill)
var _auto_t := 0.0
var _pair_last := {"blocks": 0, "mobility": 2, "defense": 4, "tools": 6}   # the last slot used in each pair
var save_loadout := true           # (off in the tutorial and the lobby)
var _layout_class := ""            # the class the bar was laid out for (a class change loads that class's)

var m: Match
var rat: Rat
var cam: Camera3D
var yaw := 0.0
var pitch := -0.25
var first_person := true          # the default view; V switches to third person and back
var cam_dist := 4.0
var selected_mat := 0            # 0..3 = stash materials, 4 = painted block
var pad_sprint := false           # gamepad: L3 tapped, sprinting until you stop or run dry
var _l3_down := -1.0              # gamepad: when L3 went down (a tap toggles sprint, a hold drops cheese)
var selected_color := 0          # palette index for painted blocks / chisel dabs
var tool := Tool.DIG
var ui_open := false
var aim: Dictionary = {}
var tool_text := ""            # one-line status for the HUD

# pantograph state (the clipboard is local; pasting is validated by Match)
var corner_set := false
var corner := Vector3i.ZERO
var blueprint: Blueprint
var paste_error := ""

var edge_dir := Vector3.ZERO   # world direction of the bright edge of the target square

var _highlight: Node3D
var _edges: Array[MeshInstance3D] = []   # +X, -X, +Y, -Y in the square's own plane
var _edge_weak: StandardMaterial3D
var _edge_strong: StandardMaterial3D
var _select_box: MeshInstance3D
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _ghost_for: Blueprint
var _shake := 0.0
var _adopt_view := false   # asked to operate a machine online: face where it faces once the host says we're on


func _ready() -> void:
	process_physics_priority = -10   # write intent before Match steps the rats
	cam = Camera3D.new()
	cam.near = 0.08
	cam.far = 340.0   # (the papercraft backdrop rings stand up to 178 from the middle)
	add_child(cam)
	cam.make_current()
	var vm := ViewModel.new()   # first-person paws and tools
	vm.ctl = self
	cam.add_child(vm)
	apply_settings()
	yaw = rat.yaw
	var tc: Color = UiKit.TEAM[rat.team]
	# Target square: a see-through outline in team colour. The edge nearest
	# the crosshair is drawn solid; that is the way a conveyor will run.
	_highlight = Node3D.new()
	_edge_weak = _clear_mat(Color(tc.r, tc.g, tc.b, 0.3))
	_edge_strong = _clear_mat(Color(minf(tc.r + 0.25, 1.0), minf(tc.g + 0.25, 1.0), minf(tc.b + 0.25, 1.0), 0.95))
	_edge_weak.no_depth_test = false
	for i in 4:
		var bar := MeshInstance3D.new()
		var quad := QuadMesh.new()
		var thick := 0.07
		quad.size = Vector2(thick, 1.0) if i < 2 else Vector2(1.0, thick)
		bar.mesh = quad
		var off := 0.5 - thick * 0.5
		bar.position = [Vector3(off, 0, 0), Vector3(-off, 0, 0), Vector3(0, off, 0), Vector3(0, -off, 0)][i]
		bar.material_override = _edge_weak
		_highlight.add_child(bar)
		_edges.append(bar)
	_highlight.visible = false
	add_child(_highlight)
	_select_box = MeshInstance3D.new()
	_select_box.mesh = BoxMesh.new()
	_select_box.material_override = _clear_mat(Color(tc.r, tc.g, tc.b, 0.22))
	_select_box.visible = false
	add_child(_select_box)
	_ghost = MeshInstance3D.new()
	_ghost_mat = _clear_mat(Color(0.5, 1.0, 0.5, 0.35))
	_ghost.material_override = _ghost_mat
	_ghost.visible = false
	add_child(_ghost)
	default_layout()
	_apply()
	m.fx.connect(_on_fx)


static func _clear_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	if kind == "boom":
		var d := pos.distance_to(rat.position)
		_shake = maxf(_shake, clampf(1.0 - d / (float(data) * 6.0), 0.0, 1.0) * 0.5)
	elif kind == "cat_slam":
		_shake = maxf(_shake, clampf(1.0 - pos.distance_to(rat.position) / 14.0, 0.0, 1.0) * 0.4)
	elif kind == "impact" or kind == "thud":
		_shake = maxf(_shake, clampf(1.0 - pos.distance_to(rat.position) / 10.0, 0.0, 1.0) * 0.15)


func apply_settings() -> void:
	cam.fov = float(Config.get_value("fov"))
	cam_dist = float(Config.get_value("camera_distance"))


func forward() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func machine() -> SiegeSystem.Machine:
	return m.siege.by_uid(rat.operating) if rat.operating != -1 else null


func _unhandled_input(event: InputEvent) -> void:
	if ui_open or m.over:
		return
	if event is InputEventJoypadMotion:
		return   # sticks are read every frame, triggers by their press (see _pad_triggers)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := float(Config.get_value("mouse_sensitivity"))
		yaw -= mm.relative.x * sens
		var dy := mm.relative.y * sens
		pitch = clampf(pitch + (dy if bool(Config.get_value("invert_y")) else -dy), -1.5, 1.5)
		return
	if event is InputEventMouseButton and event.is_pressed():
		var mb := event as InputEventMouseButton
		var wheel := 0
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			wheel = -1
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			wheel = 1
		if wheel != 0:
			if mb.alt_pressed or Input.is_key_pressed(KEY_ALT):
				cam_dist = clampf(cam_dist + 0.4 * wheel, 1.5, 8.0)   # Alt + wheel: camera distance
			elif rat.operating == -1:
				cycle_item(wheel)                                    # wheel: the whole bar, a slot at a time
			return
	if event.is_action_pressed("interact"):
		_interact()
		return
	if rat.operating != -1:
		return   # at the controls: only aim, fire (polled) and leave
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	# the shortcut pad: Q E R T (the D-pad) invoke what's on them
	for d: String in PAD_DIRS:
		if event.is_action_pressed(PAD_ACTION[d]):
			invoke_shortcut(d)
			return
		if event.is_action_released(PAD_ACTION[d]):
			if _gear_key == PAD_ACTION[d]:
				_gear_key = ""
				_secondary_release()
			return
	# 1-9: that hotbar slot
	for n in 9:
		if event.is_action_pressed("item_%d" % (n + 1)):
			pick_number(n + 1)
			return
	if event.is_action_pressed("jump"):
		rat.jump_pressed = true
	elif event.is_action_pressed("dash"):
		# on a gamepad B also climbs down: on a ladder, in water or flying it doesn't dash
		if not (pad and (rat.on_ladder or rat.in_water or rat.flying)):
			rat.dash_pressed = true
	elif event.is_action_pressed("next_item"):
		cycle_item(1)
	elif event.is_action_pressed("prev_item"):
		cycle_item(-1)
	elif event.is_action_pressed("camera_toggle"):
		first_person = not first_person
	elif event.is_action_pressed("dig"):
		_primary_press()
	elif event.is_action_pressed("place"):
		_secondary()
	elif event.is_action_released("place"):
		if _gear_key == "place":
			_gear_key = ""
		_secondary_release()
	elif event.is_action_pressed("tool_config"):
		config_requested.emit()
	elif event.is_action_pressed("quick_ability_1"):
		_say(m.use_ability(rat, 0, aim))
	elif event.is_action_pressed("quick_ability_2"):
		_say(m.use_ability(rat, 1, aim))
	elif event is InputEventJoypadButton and event.is_action_released("drop_cheese"):
		if _l3_down >= 0.0:
			_l3_down = -1.0
			pad_sprint = not pad_sprint   # a tap: sprint on / off
	elif event is InputEventJoypadButton and event.is_action_pressed("drop_cheese"):
		_l3_down = Time.get_ticks_msec() / 1000.0   # (held long enough, _process drops a cheese)
	elif event.is_action_pressed("drop_cheese"):
		_drop_one()
	elif event.is_action_pressed("respawn"):
		if Input.is_key_pressed(KEY_CTRL):
			if m.menagerie.downed.has(rat.id):
				_say("Knocked out: you're already on your way back to the colony.")
			else:
				m.respawn(rat)
				_say("Back at base. Your cheese and materials stayed behind.")
	elif event.is_action_pressed("fly"):
		if bool(rat.cls["fly"]):
			rat.flying = not rat.flying
			_say("Flight ON - Space up, Ctrl down" if rat.flying else "Flight off")


# ---------------------------------------------------------------- the hotbar and the pack

static func kind_of(it: String) -> String:
	## What sort of entry it is: blocks (and the building tools), gadgets,
	## equipment (the Menagerie tools and gear), abilities, bonk, resources,
	## or a contextual shortcut action ("action").
	if it == "":
		return ""
	if it.begins_with("@"):
		return "action"
	if ClassDefs.MATS.has(it) or it in ["paint", "paintbrush", "chisel", "pantograph"]:
		return "blocks"
	if it.begins_with("ability_"):
		return "abilities"
	if it == "bonk":
		return "bonk"
	if it == "wrench" or it == "pumpgun" or ClassDefs.GEAR.has(it):
		return "equipment"
	if it == "cheese" or it == "scrap":
		return "resources"
	return "gadgets"


static func role_of(it: String) -> String:
	## Which pair of hotbar slots an entry belongs in ("flex": only slot 9).
	if it == "" or it.begins_with("@"):
		return ""
	if ClassDefs.MATS.has(it) or it == "paint" or it == "teamblock":
		return "blocks"
	if MOBILITY.has(it):
		return "mobility"
	if DEFENSE.has(it):
		return "defense"
	if TOOLS.has(it):
		return "tools"
	return "flex"


static func fits(n: int, it: String) -> bool:
	## Whether entry it may go in hotbar slot n (0-based).
	if n < 0 or n >= SLOTS or it.begins_with("@") or it == "scrap":
		return false
	return it == "" or SLOT_ROLE[n] == "flex" or role_of(it) == SLOT_ROLE[n]


static func eligible_slots(it: String) -> Array:
	## The slots entry it may go in (0-based): its pair and Flex.
	var out: Array = []
	for n in SLOTS:
		if it != "" and fits(n, it):
			out.append(n)
	return out


func slot_reason(n: int, it: String) -> String:
	## Why entry it can't go in slot n ("" = it can).
	if fits(n, it):
		return ""
	if it == "scrap" or it.begins_with("@"):
		return "%s goes on a shortcut, not the hotbar" % item_name(it)
	var where: Array = eligible_slots(it).map(func(k: int) -> String: return str(k + 1))
	return "Slot %d is for %s (%s). %s goes in %s." % [n + 1, ROLE_NAME[SLOT_ROLE[n]], ROLE_HINT[SLOT_ROLE[n]],
		item_name(it), " or ".join(where) if where.size() <= 2 else ", ".join(where.slice(0, -1)) + " or " + where[-1]]


func pack_sections() -> Array:
	## The Pack, section by section: [title, [entries]]. Everything this rat
	## can use: its class's abilities, its weapons (Bonk too), the gear it
	## wears, the traps and gadgets it owns, every block, the building tools,
	## what it carries, and the shortcut actions Left and Down can take.
	var abilities: Array = []
	var list: Array = rat.cls["abilities"]
	for k in list.size():
		abilities.append("ability_%d" % (k + 1))
	var weapons: Array = ["bonk"]
	for g: String in ["wrench", "pumpgun"]:
		if int(rat.gadgets.get(g, 0)) > 0:
			weapons.append(g)
	var gear: Array = [rat.gear] if rat.gear != "" else []
	var gadgets: Array = []
	for g: String in ClassDefs.GADGETS:
		if g != "wrench" and g != "pumpgun" and (m.unlimited() or int(rat.gadgets.get(g, 0)) > 0):
			gadgets.append(g)
	var blocks: Array = ClassDefs.MATS.duplicate()
	blocks.append("paint")
	return [["Class abilities", abilities], ["Weapons", weapons], ["Gear", gear], ["Traps and gadgets", gadgets],
		["Blocks", blocks], ["Tools", ["chisel", "pantograph", "paintbrush"]], ["Resources", ["cheese", "scrap"]],
		["Shortcut actions", ACTIONS.keys()]]


func pack_entries() -> Array:
	var out: Array = []
	for s: Array in pack_sections():
		out.append_array(s[1])
	return out


func items(c: String) -> Array:
	## The entries of one kind this rat has right now (only what it can use).
	var out: Array = []
	for it: String in pack_entries():
		if kind_of(it) == c and has_entry(it):
			out.append(it)
	return out


func has_entry(it: String) -> bool:
	## Whether there's any of it to use (blocks and gadgets run out).
	if ClassDefs.MATS.has(it):
		return m.unlimited() or int(rat.mats.get(it, 0)) > 0
	match kind_of(it):
		"", "action": return false
		"gadgets": return m.unlimited() or int(rat.gadgets.get(it, 0)) > 0
		"equipment": return it == rat.gear or int(rat.gadgets.get(it, 0)) > 0
		"abilities": return int(it.substr(8)) - 1 < (rat.cls["abilities"] as Array).size()
	return true


func current() -> String:
	## The entry in hand: one a shortcut took up, else the selected slot's.
	if hand != "":
		return hand
	return hotbar[sel] if sel < hotbar.size() else ""


func item_name(it: String) -> String:
	if ClassDefs.MATS.has(it):
		return it.capitalize()
	if ACTIONS.has(it):
		return String(ACTIONS[it])
	match it:
		"": return "Empty"
		"paint": return "Painted block (%s)" % Blocks.PALETTE_NAMES[selected_color]
		"chisel": return "Chisel"
		"pantograph": return "Pantograph"
		"paintbrush": return "Colour Brush (%s)" % Blocks.PALETTE_NAMES[selected_color]
		"bonk": return "Bonk"
		"cheese": return "Cheese"
		"scrap": return "Scrap"
		"ability_1", "ability_2":
			var list: Array = rat.cls["abilities"]
			var k := int(it.substr(8)) - 1
			return String(list[k][1]) if k < list.size() else it
	if ClassDefs.GEAR.has(it):
		return String(ClassDefs.GEAR[it])
	return String(ClassDefs.GADGET_NAME.get(it, it))


func short_name(it: String) -> String:
	## A name that fits a slot or a pad arm.
	match it:
		"paint": return "Painted"
		"paintbrush": return "Brush"
		"scrap_sentry": return "Scrap Sentry"
		"glue_sentry": return "Glue Sentry"
		"wrench": return "Wrench"
	return item_name(it)


# -------- the layout: defaults, saved loadouts per class and mode

func mode_key() -> String:
	if m.free_mode:
		return "free"
	if m.lobby:
		return "lobby"
	if m.menagerie.on:
		return "menagerie"
	return "scrap" if m.scrap_race else "race"


func default_layout() -> void:
	## A fresh kit: dirt and stone in 1-2, the first two mobility gadgets
	## owned in 3-4, the first two traps in 5-6, the Wrench and Pump Gun (the
	## Menagerie) or the Pantograph and Colour Brush in 7-8, and in 9 the
	## class's second ability (Scout Beacon, Saboteur Plant TNT) or the
	## Chisel. Up: the class's main ability; Right: Bonk; Left and Down
	## follow the hand. A saved loadout for this class and mode wins.
	var bar: Array[String] = ["dirt", "stone", "", "", "", "", "", "", ""]
	for role: String in ["mobility", "defense"]:
		var k: int = PAIRS[role][0]
		for g: String in (MOBILITY if role == "mobility" else DEFENSE):
			if k <= PAIRS[role][1] and has_entry(g):
				bar[k] = g
				k += 1
	if int(rat.gadgets.get("wrench", 0)) > 0 or int(rat.gadgets.get("pumpgun", 0)) > 0:
		bar[6] = "wrench" if int(rat.gadgets.get("wrench", 0)) > 0 else ""
		bar[7] = "pumpgun" if int(rat.gadgets.get("pumpgun", 0)) > 0 else ""
	else:
		bar[6] = "pantograph"
		bar[7] = "paintbrush"
	var abilities: Array = rat.cls["abilities"]
	bar[8] = "ability_2" if abilities.size() > 1 and rat.class_id in ["scout", "saboteur"] else "chisel"
	hotbar = bar
	sel = 0
	pad_global = {"up": "ability_1" if abilities.size() > 0 else "", "right": "bonk"}
	pad_over = {"all": {"left": "@gear"}} if m.lobby else {}   # (the playground: the jetpack on Left, whatever is in hand)
	_pair_last = {"blocks": 0, "mobility": 2, "defense": 4, "tools": 6}
	hand = ""
	hand_from = ""
	_auto_seen.clear()
	for it: String in pack_entries():
		if has_entry(it):
			_auto_seen[it] = true   # (what the kit holds now is placed or in the Pack; only new things fill slots)
	_layout_class = rat.class_id
	_load_layout()


func _loadout_key() -> String:
	return "%s_%s" % [rat.class_id, mode_key()]


func _load_layout() -> void:
	## A saved loadout for this class and mode, checked as it comes in: legal
	## slots stay, anything else moves to a free compatible slot or stays in
	## the Pack; abilities the class lacks are dropped.
	if not loadouts_on or not save_loadout:
		return
	var cfg := ConfigFile.new()
	if cfg.load(loadout_path) != OK or not cfg.has_section_key("loadouts", _loadout_key()):
		return
	var data: Variant = cfg.get_value("loadouts", _loadout_key())
	if not data is Dictionary:
		return
	var bar: Array = (data as Dictionary).get("bar", [])
	var placed: Array[String] = ["", "", "", "", "", "", "", "", ""]
	var spill: Array[String] = []
	for n in mini(bar.size(), SLOTS):
		var it := String(bar[n])
		if it == "" or not _valid_entry(it):
			continue
		if fits(n, it):
			placed[n] = it
		else:
			spill.append(it)
	for it: String in spill:
		for n: int in eligible_slots(it):
			if placed[n] == "" and n != 8:
				placed[n] = it
				break
	hotbar = placed
	var g: Dictionary = (data as Dictionary).get("global", {})
	for d: String in ["up", "right"]:
		if g.has(d) and (String(g[d]) == "" or _valid_entry(String(g[d]))):
			pad_global[d] = String(g[d])
	pad_over = {}
	var over: Dictionary = (data as Dictionary).get("over", {})
	for sc: String in over:
		if SCOPES.has(sc) and over[sc] is Dictionary:
			for d: String in (over[sc] as Dictionary):
				var it := String(over[sc][d])
				if d in ["left", "down"] and _valid_entry(it):
					if not pad_over.has(sc):
						pad_over[sc] = {}
					pad_over[sc][d] = it
	sel = clampi(int((data as Dictionary).get("sel", 0)), 0, SLOTS - 1)
	for it: String in hotbar:
		_auto_seen[it] = true


func _valid_entry(it: String) -> bool:
	## An entry a loadout may name: an action, a known item, an ability this class has.
	if ACTIONS.has(it):
		return true
	if it.begins_with("ability_"):
		return int(it.substr(8)) - 1 < (rat.cls["abilities"] as Array).size()
	return role_of(it) != "" or it == "scrap"


func _save_layout() -> void:
	if not loadouts_on or not save_loadout:
		return
	var cfg := ConfigFile.new()
	cfg.load(loadout_path)
	cfg.set_value("loadouts", _loadout_key(), {"bar": Array(hotbar), "global": pad_global.duplicate(), "over": pad_over.duplicate(true), "sel": sel})
	Config.write_atomic(loadout_path, func(tmp: String) -> int: return cfg.save(tmp))


func revalidate() -> void:
	## After a respawn, a rejoin or a class change: a new class gets its own
	## loadout; abilities it lacks leave the bar and the pad; a hand that's
	## gone (gear taken off, an ability no longer there) goes back to the bar.
	if rat.class_id != _layout_class:
		default_layout()
		_apply()
		return
	for n in SLOTS:
		if hotbar[n].begins_with("ability_") and not has_entry(hotbar[n]):
			hotbar[n] = ""
	for d: String in ["up", "right"]:
		if String(pad_global[d]).begins_with("ability_") and not has_entry(String(pad_global[d])):
			pad_global[d] = ""
	if hand != "" and not has_entry(hand) and kind_of(hand) != "blocks":
		hand = ""
		hand_from = ""
		_apply()


# -------- assigning (the Pack)

func assign_slot(n: int, it: String) -> String:
	## The Pack: put entry it in hotbar slot n (0-based). It must fit the
	## slot's job ("" back = done, else why not, and nothing changes). If it
	## was in another slot the two swap when the old entry fits there;
	## otherwise the old one is replaced (it stays owned, in the Pack).
	if n < 0 or n >= SLOTS:
		return "No such slot"
	var why := slot_reason(n, it)
	if why != "":
		return why
	var was := hotbar.find(it) if it != "" else -1
	var old := hotbar[n]
	if was >= 0 and was != n:
		hotbar[was] = old if old != "" and fits(was, old) else ""
	hotbar[n] = it
	_auto_seen[it] = true
	if hand == it:
		hand = ""
		hand_from = ""
	_apply()
	_save_layout()
	return ""


func assign_pad(d: String, it: String, scope := "") -> void:
	## The Pack: put entry (or action) it on shortcut d. Up and Right are
	## global; Left and Down are bound for one category (scope, by default the
	## one in hand) or for "all" categories. "" clears the binding (back to
	## the default for Left / Down).
	if not PAD_ACTION.has(d):
		return
	if d == "up" or d == "right":
		pad_global[d] = it
	else:
		var sc := scope if scope != "" else held_scope()
		if not pad_over.has(sc):
			pad_over[sc] = {}
		var dflt: String = CONTEXT[sc][0 if d == "left" else 1] if CONTEXT.has(sc) else ""
		if it == "" or it == dflt:
			(pad_over[sc] as Dictionary).erase(d)
		else:
			pad_over[sc][d] = it
		if (pad_over[sc] as Dictionary).is_empty():
			pad_over.erase(sc)
	_auto_seen[it] = true
	if hand_from == d:
		hand = ""
		hand_from = ""
		_apply()
	_save_layout()


func place_new(it: String) -> int:
	## Something just bought or picked up: its slot if it's on the bar, else
	## the first empty slot of its pair (never Flex). -1: it's in the Pack.
	var at := hotbar.find(it)
	if at >= 0:
		return at
	var r := role_of(it)
	if PAIRS.has(r):
		for n: int in PAIRS[r]:
			if hotbar[n] == "":
				hotbar[n] = it
				_auto_seen[it] = true
				_save_layout()
				return n
	_auto_seen[it] = true
	return -1


func _auto_fill() -> void:
	## Something new (a gadget bought, a kit refilled) goes in the first
	## empty slot of its pair, once; Flex is left for the player's own picks.
	for it: String in pack_entries():
		if _auto_seen.has(it) or not has_entry(it) or not PAIRS.has(role_of(it)):
			continue
		place_new(it)


# -------- the pad: what each arm does with the hand as it is

func held_scope() -> String:
	## The category Left and Down follow: the tool in hand, else the job of
	## the item (an item in Flex takes its own; an empty slot keeps the
	## slot's job; anything without a pair is "other").
	var it := current()
	if it in ["chisel", "pantograph", "paintbrush"]:
		return it
	if it == "":
		return SLOT_ROLE[sel] if hand == "" and SLOT_ROLE[sel] != "flex" else "other"
	var r := role_of(it)
	return r if PAIRS.has(r) else "other"


func pad_binding(d: String) -> String:
	## What's bound to arm d right now: an entry, an @action, or "".
	if d == "up" or d == "right":
		return String(pad_global.get(d, ""))
	var all: Dictionary = pad_over.get("all", {})
	if all.has(d):
		return String(all[d])
	var sc := held_scope()
	var own: Dictionary = pad_over.get(sc, {})
	if own.has(d):
		return String(own[d])
	return String(CONTEXT[sc][0 if d == "left" else 1])


func scope_binding(d: String, sc: String) -> String:
	## What arm d is bound to when editing category sc in the Pack (Up and
	## Right: the global binding; "all" with no override: "" = follows the hand).
	if d == "up" or d == "right":
		return String(pad_global.get(d, ""))
	var own: Dictionary = pad_over.get(sc, {})
	if own.has(d):
		return String(own[d])
	return "" if sc == "all" or not CONTEXT.has(sc) else String(CONTEXT[sc][0 if d == "left" else 1])


func pad_scope(d: String) -> String:
	## Which binding arm d is using: "all" for Up / Right and all-category
	## overrides, else the category in hand.
	if d == "up" or d == "right" or (pad_over.get("all", {}) as Dictionary).has(d):
		return "all"
	return held_scope()


func _pair_target(role: String) -> int:
	## "The other one" of a pair: from inside the pair, the other slot; from
	## Flex or an off-bar tool, the last usable slot used, else the first.
	var pair: Array = PAIRS[role]
	if hand == "" and pair.has(sel):
		return pair[1] if sel == pair[0] else pair[0]
	var last: int = _pair_last.get(role, pair[0])
	if hotbar[last] != "":
		return last
	return pair[0] if hotbar[pair[0]] != "" else pair[1]


func pad_arm(d: String) -> Dictionary:
	## Arm d resolved against the hand: {do, it (the entry it acts on), slot,
	## verb (for the tile), ok, why}. do: slot, hold, ability, bonk, gear,
	## drop, scrap, rotate, mirror, sample, palette, none.
	return resolve(pad_binding(d))


func resolve(b: String) -> Dictionary:
	var r := {"do": "none", "it": b, "slot": -1, "verb": "", "ok": false, "why": ""}
	match b:
		"":
			r.why = "Nothing bound"
		"@other":
			var sc := held_scope()
			var role := sc if PAIRS.has(sc) else "blocks"
			var t := _pair_target(role)
			r.slot = t
			r.it = hotbar[t]
			r.do = "slot"
			r.ok = hotbar[t] != "" and not (hand == "" and sel == t)
			r.verb = short_name(hotbar[t]) if hotbar[t] != "" else "Slot %d" % (t + 1)
			r.why = "" if r.ok else ("Slot %d is empty" % (t + 1) if hotbar[t] == "" else "Already in hand")
		"@chisel":
			r = {"do": "hold", "it": "chisel", "slot": hotbar.find("chisel"), "verb": "Chisel", "ok": true, "why": ""}
		"@build":
			var t: int = _pair_last.get("blocks", 0)
			r = {"do": "slot", "it": hotbar[t], "slot": t, "verb": short_name(hotbar[t]) if hotbar[t] != "" else "Blocks",
				"ok": hotbar[t] != "", "why": "" if hotbar[t] != "" else "Slot %d is empty" % (t + 1)}
		"@wrench":
			if int(rat.gadgets.get("wrench", 0)) > 0:
				r = {"do": "hold", "it": "wrench", "slot": hotbar.find("wrench"), "verb": "Wrench", "ok": true, "why": ""}
			else:
				r = resolve("@gear")   # (no Wrench outside the Menagerie: worn gear instead)
		"@gear":
			if rat.gear != "":
				r = resolve(rat.gear)
			elif (rat.cls["abilities"] as Array).size() > 1:
				r = resolve("ability_2")   # (no gear: the second ability, then an empty arm)
			else:
				r.do = "gear"
				r.it = ""
				r.verb = "Gear"
				r.why = "No gear yet - the workshop sells a Jetpack"
		"@rotate", "@mirror":
			r.do = b.substr(1)
			r.it = "pantograph"
			r.verb = "Rotate" if b == "@rotate" else "Mirror"
			r.ok = blueprint != null
			r.why = "" if r.ok else "Copy something first"
		"@sample":
			r = {"do": "sample", "it": "paintbrush", "slot": -1, "verb": "Sample", "ok": true, "why": ""}
		"@palette":
			r = {"do": "palette", "it": "paint", "slot": -1, "verb": "Palette", "ok": true, "why": ""}
		_:
			r.slot = hotbar.find(b)
			match kind_of(b):
				"abilities":
					r.do = "ability"
					r.verb = item_name(b)
					r.ok = has_entry(b)
					var k := int(b.substr(8)) - 1
					if r.ok and k < rat.ability_cd.size() and float(rat.ability_cd[k]) > 0.0:
						r.why = "%.0f s" % ceilf(float(rat.ability_cd[k]))
				"bonk":
					r.do = "bonk"
					r.verb = "Bonk"
					r.ok = true
				"resources":
					r.do = "drop" if b == "cheese" else "scrap"
					r.verb = "Drop one" if b == "cheese" else "%d scrap" % rat.scrap
					r.ok = b != "cheese" or rat.carried > 0
					r.why = "" if r.ok else "No cheese carried"
				"equipment":
					if ClassDefs.GEAR.has(b):
						r.do = "gear"
						r.verb = String(ClassDefs.GEAR[b])
						r.ok = b == rat.gear
						r.why = "" if r.ok else "Not worn"
						if r.ok and rat.gear_cd > 0.0:
							r.why = "%.0f s" % ceilf(rat.gear_cd)
					else:
						r.do = "hold"
						r.verb = short_name(b)
						r.ok = has_entry(b)
						r.why = "" if r.ok else "Not owned"
				_:
					r.do = "hold"
					r.verb = short_name(b)
					r.ok = has_entry(b) or kind_of(b) == "blocks"
					r.why = "" if r.ok else "None left"
	return r


func select(c: String, it := "") -> void:
	## Take an entry in hand: it (or the first of kind c this rat has). On
	## the bar, its slot is selected; otherwise it's held without touching
	## the bar, until a slot is picked again.
	if it == "" or kind_of(it) != c:
		var list := items(c)
		if list.is_empty():
			_say({"gadgets": "No gadgets yet - buy some at the workshop (%s)" % Inputs.key_name("workshop"),
				"equipment": "No gear yet - the workshop sells a Jetpack, a shield and more",
				"abilities": "Your class has no abilities"}.get(c, "Nothing here yet"))
			return
		it = String(list[0])
	hold(it)


func hold(it: String, from := "") -> void:
	var at := hotbar.find(it)
	if at >= 0:
		sel = at
		hand = ""
		hand_from = ""
	else:
		hand = it
		hand_from = from
	_apply()


func cycle_item(step: int) -> void:
	## The wheel (or LB / RB): the next slot of the bar, wrapping 9 <-> 1
	## (from an off-bar tool, on from the last numbered slot).
	sel = posmod(sel + step, SLOTS)
	hand = ""
	hand_from = ""
	_apply()
	_say(item_name(current()))


func pick_number(n: int) -> void:
	## 1-9: that slot of the bar.
	if n < 1 or n > SLOTS:
		return
	sel = n - 1
	hand = ""
	hand_from = ""
	_apply()
	_say(item_name(current()))


func invoke_shortcut(d: String) -> void:
	## Q E R T (the D-pad): what's on that arm, its usual way - an ability
	## fires, gear is used (held, for hold-to-use gear), Bonk swings, cheese
	## drops; a pair partner, block, trap or tool is taken in hand. Up and
	## Right (abilities, Bonk) leave the hand as it was.
	var a := pad_arm(d)
	if not bool(a.ok) and String(a.do) != "ability":
		_say(_arm_reason(d, a))
		return
	match String(a.do):
		"slot":
			sel = int(a.slot)
			hand = ""
			hand_from = ""
			_apply()
			_say(item_name(current()))
		"hold":
			hold(String(a.it), d)
			_say(item_name(String(a.it)))
		"ability":
			_say(m.use_ability(rat, int(String(a.it).substr(8)) - 1, aim))
		"bonk":
			if rat.dig_cd <= 0.0:
				_swing()
		"gear":
			_gear_press()
			_gear_key = PAD_ACTION[d]
		"drop":
			_drop_one()
		"scrap":
			_say("%d scrap" % rat.scrap)
		"rotate":
			blueprint_turn("rotate")
			_say("Copy turned")
		"mirror":
			blueprint_turn("mirror")
			_say("Copy mirrored")
		"sample":
			_brush_sample()
		"palette":
			config_requested.emit()


func _arm_reason(d: String, a: Dictionary) -> String:
	if String(a.it) == "" and String(a.do) == "none":
		return "Nothing on %s - open your Pack (%s) to put something there" % [Inputs.key_name(PAD_ACTION[d]), Inputs.key_name("inventory")]
	return String(a.why)


func _apply() -> void:
	## Puts the entry in hand into effect: the dig / chisel / pantograph /
	## brush mode, the material, and the rat's equipped gadget (what the
	## server uses).
	var it := current()
	var was := tool
	tool = Tool.DIG
	cat = kind_of(it)
	if hand == "" and PAIRS.has(SLOT_ROLE[sel]):
		_pair_last[SLOT_ROLE[sel]] = sel   # (for "the other one" from Flex, and "back to building")
	match cat:
		"blocks":
			match it:
				"chisel": tool = Tool.CHISEL
				"pantograph": tool = Tool.PANTOGRAPH
				"paintbrush": tool = Tool.BRUSH
				_:
					selected_mat = ClassDefs.MATS.find(it) if ClassDefs.MATS.has(it) else ClassDefs.MATS.size()
		"gadgets":
			if rat.equipped != it and (m.unlimited() or int(rat.gadgets.get(it, 0)) > 0):
				m.set_equipped(rat, it)
		"equipment":
			if (it == "wrench" or it == "pumpgun") and rat.equipped != it:
				m.set_equipped(rat, it)
	if cat != "equipment" and (rat.equipped == "wrench" or rat.equipped == "pumpgun"):
		m.set_equipped(rat, "")   # (put the Menagerie tools away)
	if was == Tool.PANTOGRAPH and tool != Tool.PANTOGRAPH:
		corner_set = false


func cancel_holds() -> void:
	## Gameplay lost focus (a dialog opened, the window was left): a release
	## made there never reaches us, so no held gear may outlive it.
	if _gear_key != "" and _gear_key != "place":
		_gear_key = ""
		_secondary_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_holds()


func _machine_ahead(reach: float) -> bool:
	## A machine close in front (the wrench whacks it rather than digging).
	if not m.menagerie.on:
		return false
	var fwd := forward()
	for a in m.menagerie.autos:
		var to := a.center() - rat.eye()
		if to.length() - a.body_r < reach and to.normalized().dot(fwd) > 0.45:
			return true
	return false


func place_hint() -> String:
	## What the secondary trigger would do at the crosshair, or why it can't
	## ("Occupied", "Need 1 stone", "None left"); "" when there's nothing to say.
	if aim.is_empty() or ui_open or machine() != null:
		return ""
	var key := Inputs.key_name("place")
	if tool != Tool.DIG:
		return ""
	match cat:
		"blocks":
			var cell := _place_cell()
			if Blocks.SOLID[m.world.get_cell(cell)] != 0:
				return "Occupied"
			if painting():
				return "%s  Place painted block" % key
			var mat := String(ClassDefs.MATS[selected_mat])
			if not m.unlimited() and int(rat.mats.get(mat, 0)) <= 0:
				return "Need 1 %s" % mat
			return "%s  Place %s" % [key, mat]
		"gadgets":
			var it := current()
			if not has_entry(it):
				return "None left - buy more (%s)" % Inputs.key_name("workshop")
			if it == "teleporter" and m.tele_next(rat) == "":
				return "Both pads are out"
			return "%s  %s %s" % [key, trigger_verbs()[1], short_name(it)]
	return ""


func trigger_verbs() -> Array:
	## What the two triggers do with the hand as it is: [primary, secondary]
	## (LMB / RT, RMB / LT), shown above the bar.
	var it := current()
	match tool:
		Tool.CHISEL: return ["Dig", "Carve on"]
		Tool.PANTOGRAPH: return ["Mark corner", "Paste" if blueprint != null else "Paste (copy first)"]
		Tool.BRUSH: return ["Paint", "Sample"]
	match cat:
		"blocks": return ["Dig", "Paint" if painting() else "Place"]
		"gadgets": return ["Dig", "Throw" if it in ["impulse", "dynamite"] else "Deploy"]
		"abilities": return ["Use", "Use other"]
		"bonk": return ["Bonk", "-"]
		"resources": return ["Dig", "Drop one" if it == "cheese" else "-"]
		"equipment":
			if it == "wrench":
				return ["Hit", "Repair / upgrade"]
			if it == "pumpgun":
				return ["Pump", "Attach / detach"]
			return ["Dig", "Use gear"]
	return ["Dig", "-"]


func _lmb_digs() -> bool:
	## Whether a held left button digs / bonks with this item (it does,
	## unless the item has its own left-hand action).
	var it := current()
	if tool != Tool.DIG:
		return false
	if cat == "abilities" or it == "pumpgun":
		return false
	if it == "wrench":
		return not _machine_ahead(Config.MM_WRENCH_REACH + 0.4)
	return true


func _primary_press() -> void:
	## Left click (RT): the item's own left-hand action, if it has one (digging is held, below).
	var it := current()
	if tool == Tool.PANTOGRAPH:
		_pantograph_click()
	elif tool == Tool.BRUSH:
		_brush_paint()
	elif cat == "abilities" and it != "":
		_say(m.use_ability(rat, int(it.substr(8)) - 1, aim))
	elif it == "wrench" and m.menagerie.on and _machine_ahead(Config.MM_WRENCH_REACH + 0.4):
		rat.play_action("attack", 0.3)    # (the swing shows at once, online too)
		_say(m.try_use_equipped(rat, aim, forward(), false, edge_dir))
	elif it == "pumpgun" and m.menagerie.on:
		rat.play_action("use", 0.25)
		_say(m.try_use_equipped(rat, aim, forward(), false, edge_dir))


func _brush_paint() -> void:
	if aim.is_empty():
		_say("Aim at a block to paint it")
	elif not m.paintable(aim["cell"]):
		_say("That can't be painted")
	else:
		_say(m.try_paint_block(rat, aim["cell"], selected_color))


func _brush_sample() -> void:
	## Right click with the paintbrush: pick up the colour of a painted block.
	if aim.is_empty():
		return
	var id := m.world.get_cell(aim["cell"])
	if Blocks.is_paint(id):
		selected_color = id - Blocks.PAINT_0
		_say("Colour: %s" % Blocks.PALETTE_NAMES[selected_color])
	else:
		_say("Not a painted block - %s opens the colours" % Inputs.key_name("tool_config"))


func _gear_press() -> void:
	if rat.gear == "shroombag":
		_say(m.eat_shroom(rat))   # Mushroom Bag: eat one
	elif rat.gear == "gloves":
		# Grapple Gloves: press to grab a teammate; with one held, hold to charge
		if rat.holding >= 0:
			rat.grab_charge = 0.0
		elif rat.gear_cd > 0.0:
			_say("Grapple Gloves recharging (%.0f s)" % ceilf(rat.gear_cd))
		else:
			_say(m.grapple.try_grab(rat))
	elif rat.gear == "":
		_say("No gear yet - the workshop sells a Jetpack (Gear)")
	elif rat.gear_cd > 0.0:
		_say("%s recharging (%.0f s)" % [ClassDefs.GEAR.get(rat.gear, rat.gear), ceilf(rat.gear_cd)])
	else:
		rat.gear_pressed = true


func _secondary_release() -> void:
	if rat.grab_charge >= 0.0:
		var charge := rat.grab_charge
		rat.grab_charge = -1.0
		if rat.holding >= 0:
			_say(m.grapple.throw_held(rat, forward(), charge))


func blueprint_turn(how: String) -> void:
	## The pantograph's blueprint, from the C menu: "rotate", "mirror", "flip", "invert".
	if blueprint == null:
		_say("Copy something first")
		return
	match how:
		"rotate": blueprint = blueprint.rotated()
		"mirror": blueprint = blueprint.mirrored()
		"flip": blueprint = blueprint.flipped()
		"invert":
			var inv := blueprint.inverted()
			if inv.cells.is_empty():
				_say("Inverting that would leave nothing to build")
				return
			blueprint = inv
			_say("Blueprint inverted: now needs %s" % blueprint.cost_text())


func painting() -> bool:
	return selected_mat >= ClassDefs.MATS.size()


func _interact() -> void:
	if rat.operating != -1:
		m.siege.release(rat)
		_say("You step away from the controls")
		return
	if not aim.is_empty() and Blocks.is_machine(int(aim["id"])):
		var why := m.siege.try_operate(rat, aim["cell"])
		if why == "":
			# (online the host confirms a moment later: take up the machine's
			# facing on the first frame we are at its controls)
			var mc := machine()
			if mc != null:
				yaw = mc.yaw
				pitch = mc.pitch
			else:
				_adopt_view = true
			if (mc.kind if mc != null else int(aim["id"])) == Blocks.DOZER:
				_say("At the controls: %s / %s turn it, left mouse drives the blade, %s leaves" % [
					Inputs.key_name("move_left"), Inputs.key_name("move_right"), Inputs.key_name("interact")])
			else:
				_say("At the controls: mouse aims, left mouse works it, %s leaves" % Inputs.key_name("interact"))
		else:
			_say(why)
	elif m.menagerie.on and not m.menagerie.night:
		# Mechanical Menagerie, by day: vote to bring the night on early
		var why := m.menagerie.vote_ready(rat)
		if why != "":
			_say(why)
	else:
		_say("Look at one of your siege machines and press %s to operate it" % Inputs.key_name("interact"))


func _secondary() -> void:
	## Right click (LT): place, deploy, or the item's second action.
	var it := current()
	match tool:
		Tool.DIG:
			match cat:
				"blocks":
					if not aim.is_empty():
						if painting():
							_say(m.try_place_paint(rat, _place_cell(), selected_color))
						else:
							_say(m.try_place_mat(rat, _place_cell(), ClassDefs.MATS[selected_mat]))
				"gadgets":
					_say(m.try_use_equipped(rat, aim, forward(), Input.is_action_pressed("descend"), edge_dir))
				"resources":
					if it == "cheese":
						_drop_one()
				"":
					_say("An empty slot - open your Pack (%s) to fill it" % Inputs.key_name("inventory"))
				"abilities":
					if it != "":
						_say(m.use_ability(rat, 1 if int(it.substr(8)) == 1 else 0, aim))   # (the other one)
				"equipment":
					if it == "wrench" or it == "pumpgun":
						if it == "wrench":
							rat.play_action("attack", 0.3)
						_say(m.try_use_equipped(rat, aim, forward(), true, edge_dir))   # (repair / upgrade; attach / detach)
					else:
						_gear_press()
						_gear_key = "place"
		Tool.BRUSH:
			_brush_sample()
		Tool.CHISEL:
			if not aim.is_empty():
				var t := _micro_neighbor()
				if painting():
					_say(m.try_chisel_add(rat, t[0], t[1], "stone", selected_color))
				else:
					_say(m.try_chisel_add(rat, t[0], t[1], ClassDefs.MATS[selected_mat]))
		Tool.PANTOGRAPH:
			if blueprint == null:
				_say("Copy something first: left-click two corners")
			elif not aim.is_empty():
				var why := m.try_paste(rat, blueprint, paste_origin())
				_say(why if why != "" else "Structure built")


func _pantograph_click() -> void:
	if aim.is_empty():
		_say("Aim at a block to mark a corner")
		return
	if not corner_set:
		corner = aim["cell"]
		corner_set = true
		_say("First corner set. Click the opposite corner.")
		return
	corner_set = false
	var res := m.copy_region(rat, corner, aim["cell"])
	if res.has("error"):
		_say(res["error"])
		return
	blueprint = res["blueprint"]
	var note := "  (%d non-material blocks left out)" % blueprint.skipped if blueprint.skipped > 0 else ""
	_say("Copied %dx%dx%d: needs %s%s" % [blueprint.size.x, blueprint.size.y, blueprint.size.z, blueprint.cost_text(), note])


func paste_origin() -> Vector3i:
	## The blueprint sits on/against the aimed face, centred on the crosshair.
	var n := Vector3i(aim["normal"])
	var o := Vector3i(aim["cell"]) + n
	var s := blueprint.size
	o.x -= s.x / 2 if n.x == 0 else (s.x - 1 if n.x < 0 else 0)
	o.z -= s.z / 2 if n.z == 0 else (s.z - 1 if n.z < 0 else 0)
	if n.y < 0:
		o.y -= s.y - 1
	return o


func _micro_neighbor() -> Array:
	## [cell, micro] of the empty microvoxel touching the aimed face.
	var g := Vector3i(aim["cell"]) * Blocks.MICRO + Vector3i(aim["micro"]) + Vector3i(aim["normal"])
	var c := Vector3i(floori(g.x / float(Blocks.MICRO)), floori(g.y / float(Blocks.MICRO)), floori(g.z / float(Blocks.MICRO)))
	return [c, g - c * Blocks.MICRO]


func _place_cell() -> Vector3i:
	return Vector3i(aim["cell"]) + Vector3i(aim["normal"])


func _drop_one() -> void:
	if not m.drop_cheese(rat, aim, forward()):
		_say("You aren't carrying any cheese")


func _say(text: String) -> void:
	if text != "" and text != "wait":
		notice.emit(text)


func _physics_process(_delta: float) -> void:
	if ui_open or m.over:
		rat.wish = Vector3.ZERO
		rat.jump_held = false
		rat.down_held = false
		rat.sprint_held = false
		return
	_pad_triggers()
	var firing := Input.is_action_pressed("dig") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if rat.operating != -1:
		rat.wish = Vector3.ZERO
		rat.jump_held = false
		rat.down_held = false
		rat.sprint_held = false
		pad_sprint = false
		var mc := machine()
		if _adopt_view and mc != null:
			yaw = mc.yaw
			pitch = mc.pitch
			_adopt_view = false
		m.siege.aim(rat, yaw, pitch)
		if mc != null and mc.kind == Blocks.DOZER:
			# A / D (or the stick) turn the bulldozer a quarter, and the view swings round with it
			var step := (1 if Input.is_action_just_pressed("move_right") else 0) - (1 if Input.is_action_just_pressed("move_left") else 0)
			if step != 0:
				m.siege.turn(rat, step)
				yaw -= float(step) * PI / 2.0
		if firing:
			m.siege.fire(rat)
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := Vector3(cos(yaw), 0, -sin(yaw))
	rat.wish = f * -input.y + r * input.x
	rat.yaw = yaw
	rat.jump_held = Input.is_action_pressed("jump")
	rat.down_held = Input.is_action_pressed("descend")
	# sprint: hold the climb-down key (Ctrl) on the keyboard; on a gamepad L3
	# toggles it, until you stop moving or run out of stamina
	if pad_sprint and (input.length() < 0.2 or rat.winded):
		pad_sprint = false
	rat.sprint_held = pad_sprint or Input.is_physical_key_pressed(Inputs.key_of("descend") as Key)
	if not firing:
		return
	if _lmb_digs() and rat.dig_cd <= 0.0:
		_swing()
	elif tool == Tool.CHISEL and rat.chisel_cd <= 0.0 and not aim.is_empty():
		_say(m.try_chisel_remove(rat, aim["cell"], aim["micro"]))


var _lt_down := false
var _rt_down := false


func _pad_triggers() -> void:
	## A trigger pull acts once, like a mouse click (holding RT keeps digging,
	## through the "dig" action like a held mouse button).
	var lt := Input.get_joy_axis(Inputs.pad_device, JOY_AXIS_TRIGGER_LEFT) > 0.5
	var rt := Input.get_joy_axis(Inputs.pad_device, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	if lt and not _lt_down and rat.operating == -1:
		_secondary()
	if not lt and _lt_down and rat.operating == -1:
		_secondary_release()
	if rt and not _rt_down and rat.operating == -1:
		_primary_press()
	_lt_down = lt
	_rt_down = rt


func _stick_look(delta: float) -> void:
	## The right stick turns the camera; squared response for fine aiming.
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look == Vector2.ZERO:
		return
	var curve := look * look.length()
	var s := float(Config.get_value("stick_sensitivity"))
	yaw -= curve.x * s * delta
	var dy := curve.y * s * 0.75 * delta
	pitch = clampf(pitch + (dy if bool(Config.get_value("invert_y")) else -dy), -1.5, 1.5)


func _swing() -> void:
	# An enemy rat in front of us takes priority over terrain: bonk!
	var fwd := forward()
	var best: Rat = null
	var best_d := Config.BONK_RANGE
	for other in m.rats:
		if other.team == rat.team:
			continue
		var to := other.center() - rat.eye()
		var d := to.length()
		if d < best_d and to.normalized().dot(fwd) > 0.55:
			best_d = d
			best = other
	# ...or what looks like one: a Wind-up Decoy of theirs, closer still, goes off
	var decoy: WindupSystem.Walker = null
	for w in m.windup.walkers:
		if w.team == rat.team and not m.lobby:
			continue
		var to := w.body.center() - rat.eye()
		var d := to.length()
		if d < best_d and to.normalized().dot(fwd) > 0.55:
			best_d = d
			decoy = w
	# ...or a machine (Mechanical Menagerie): shoved back
	var machine: Automaton = null
	if m.menagerie.on:
		for a in m.menagerie.autos:
			var to := a.center() - rat.eye()
			var d := to.length() - a.body_r
			if d < best_d and to.normalized().dot(fwd) > 0.55:
				best_d = d
				machine = a
				best = null
				decoy = null
	if machine != null and rat.bonk_cd <= 0.0:
		if m.menagerie.bonk_auto(rat, machine):
			return
	if decoy != null and rat.bonk_cd <= 0.0:
		if m.windup.try_bonk(rat, decoy):
			return
	if best != null and rat.bonk_cd <= 0.0:
		if m.try_bonk(rat, best):
			return
	if not aim.is_empty():
		m.try_dig(rat, aim["cell"])
	else:
		rat.dig_cd = rat.dig_interval()
		rat.play_action("dig", 0.25)


func _process(delta: float) -> void:
	if rat == null:
		return
	if not ui_open and not m.over:
		_stick_look(delta)
	_auto_t -= delta
	if _auto_t <= 0.0:
		_auto_t = 0.5
		_auto_fill()
		revalidate()   # (a class change, a respawn, a used-up off-bar entry)
	if _l3_down >= 0.0 and Time.get_ticks_msec() / 1000.0 - _l3_down >= Config.PAD_HOLD_DROP:
		_l3_down = -1.0   # L3 held: drop a cheese (and the release won't toggle sprint)
		if not ui_open and not m.over:
			_drop_one()
	if rat.grab_charge >= 0.0:
		# a Grapple Gloves throw charging while R (gear) is held
		if rat.holding < 0:
			rat.grab_charge = -1.0
		elif not Input.is_action_pressed(_gear_key if _gear_key != "" else "place") and not ui_open:
			var charge := rat.grab_charge   # (the release went to a menu or got lost: throw now)
			rat.grab_charge = -1.0
			_say(m.grapple.throw_held(rat, forward(), charge))
		else:
			rat.grab_charge = minf(1.0, rat.grab_charge + delta / Config.THROW_CHARGE_TIME)
	var fwd := forward()
	var pivot := rat.position + Vector3(0, 0.72, 0)
	var dist := 0.0
	var mc := machine()
	cam.rotation = Vector3(pitch, yaw, 0)
	if mc != null:
		# siege control: always third person, orbiting the machine
		pivot = Vector3(mc.cell) + Vector3(0.5, 1.9, 0.5)
		dist = 5.5
		var mback := (-fwd + Vector3(0, 0.3, 0)).normalized()
		var mhit := m.world.raycast(pivot, mback, dist + 0.3, true)
		if not mhit.is_empty():
			dist = maxf(0.6, float(mhit["dist"]) - 0.3)
		cam.position = pivot + mback * dist
		cam.look_at(pivot + fwd * 6.0)
	elif not first_person:
		dist = cam_dist
		var back := (-fwd + Vector3(0, 0.18, 0)).normalized()
		var hit := m.world.raycast(pivot, back, dist + 0.3, true)
		if not hit.is_empty():
			dist = maxf(0.0, float(hit["dist"]) - 0.3)
		cam.position = pivot + back * dist
	else:
		cam.position = pivot
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.6)
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.25
	var sprite := rat.get_node_or_null("Sprite") as Node3D
	if sprite != null:
		sprite.visible = dist > 0.9
	_update_aim(rat.position + Vector3(0, 0.72, 0), fwd, mc != null)
	_update_tool_visuals()


func _update_aim(eye: Vector3, fwd: Vector3, operating: bool) -> void:
	# Find what the crosshair is over from the camera, then re-cast from the
	# rat's eye so reach is measured from the rat, not from the camera.
	aim = {}
	if operating:
		return
	var look := m.world.raycast_micro(cam.position, fwd, 60.0)
	var point := cam.position + fwd * 30.0
	if not look.is_empty():
		point = cam.position + fwd * (float(look["dist"]) + 0.02)
	var dir := point - eye
	if dir.length() > 0.05:
		var hit := m.world.raycast_micro(eye, dir, Config.DIG_REACH)
		if not hit.is_empty():
			aim = hit
			aim["point"] = eye + dir.normalized() * float(hit["dist"])


func _update_tool_visuals() -> void:
	tool_text = ""
	edge_dir = Vector3.ZERO
	_highlight.visible = false
	_select_box.visible = false
	_ghost.visible = false
	var mc := machine()
	if mc != null:
		var names := {Blocks.CANNON: "Scrap Cannon", Blocks.CRANE: "Wrecking Crane", Blocks.DOZER: "Bulldozer"}
		var turn := ""
		if mc.kind == Blocks.DOZER:
			turn = "   [%s / %s] turn" % ["Left stick" if Inputs.using_pad else Inputs.key_name("move_left"), "" if Inputs.using_pad else Inputs.key_name("move_right")]
			turn = turn.replace(" / ]", "]")
		tool_text = "%s  -  %s: %s%s   [%s] leave%s" % [names[mc.kind], Inputs.key_name("dig"),
			{Blocks.CANNON: "fire", Blocks.CRANE: "pump the swing", Blocks.DOZER: "ram the blade"}[mc.kind], turn,
			Inputs.key_name("interact"), "   (reloading %.1fs)" % mc.cd if mc.cd > 0.3 else ""]
		return
	if ui_open:
		return
	if tool == Tool.PANTOGRAPH:
		_update_pantograph()
	elif tool == Tool.BRUSH:
		tool_text = "Paintbrush (%s)  -  %s paint, %s pick up a colour, %s colours" % [Blocks.PALETTE_NAMES[selected_color],
			Inputs.key_name("dig"), Inputs.key_name("place"), Inputs.key_name("tool_config")]
	elif tool == Tool.CHISEL:
		if painting():
			tool_text = "Chisel  -  LMB carve, RMB add %s paint  (made from dirt, else stone)" % Blocks.PALETTE_NAMES[selected_color]
		else:
			var mat := String(ClassDefs.MATS[selected_mat])
			tool_text = "Chisel  -  LMB carve, RMB add %s  (%.2f blocks of it spare)" % [mat, float(m._micro_available(rat, mat)) / 343.0]
	if aim.is_empty():
		return
	# thin team-coloured square on the targeted face (microvoxel-sized for the chisel)
	var n := Vector3(Vector3i(aim["normal"]))
	var s := 1.0
	var center := Vector3(Vector3i(aim["cell"])) + Vector3(0.5, 0.5, 0.5)
	if tool == Tool.CHISEL:
		s = 1.0 / float(Blocks.MICRO)
		center = Vector3(Vector3i(aim["cell"])) + (Vector3(Vector3i(aim["micro"])) + Vector3(0.5, 0.5, 0.5)) * s
	_highlight.visible = tool != Tool.PANTOGRAPH or blueprint == null
	_highlight.scale = Vector3.ONE * s * 0.98
	_highlight.position = center + n * (s * 0.5 + 0.006)
	if n.x != 0.0:
		_highlight.rotation = Vector3(0, PI / 2.0, 0)
	elif n.y != 0.0:
		_highlight.rotation = Vector3(PI / 2.0, 0, 0)
	else:
		_highlight.rotation = Vector3.ZERO
	# which edge of the square is the crosshair nearest to?
	var local: Vector3 = _highlight.transform.affine_inverse() * Vector3(aim.get("point", _highlight.position))
	var strong := 0
	if absf(local.x) >= absf(local.y):
		strong = 0 if local.x >= 0.0 else 1
	else:
		strong = 2 if local.y >= 0.0 else 3
	for i in 4:
		_edges[i].material_override = _edge_strong if i == strong else _edge_weak
	var world_dir: Vector3 = _highlight.transform.basis * [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN][strong]
	edge_dir = world_dir.normalized() if absf(world_dir.normalized().y) < 0.5 else Vector3.ZERO
	if tool == Tool.DIG and rat.equipped == "conveyor" and edge_dir != Vector3.ZERO:
		tool_text = "Conveyor will run toward the bright edge   [%s]" % Inputs.key_name("place")


func _update_pantograph() -> void:
	if corner_set:
		var other: Vector3i = aim["cell"] if not aim.is_empty() else corner
		var lo := Vector3(mini(corner.x, other.x), mini(corner.y, other.y), mini(corner.z, other.z))
		var span := (corner - other).abs() + Vector3i.ONE
		_select_box.visible = true
		_select_box.position = lo + Vector3(span) * 0.5
		_select_box.scale = Vector3(span) + Vector3.ONE * 0.04
		tool_text = "Pantograph  -  selecting %dx%dx%d  (max %d). Click the opposite corner." % [span.x, span.y, span.z, Config.PANTOGRAPH_MAX]
		return
	if blueprint == null:
		tool_text = "Pantograph  -  left-click the first corner of what you want to copy"
		return
	tool_text = "Blueprint %dx%dx%d  needs %s  -  %s paste, %s turn / mirror / flip / invert, %s new copy" % [
		blueprint.size.x, blueprint.size.y, blueprint.size.z, blueprint.cost_text(), Inputs.key_name("place"),
		Inputs.key_name("tool_config"), Inputs.key_name("dig")]
	if aim.is_empty():
		return
	if _ghost_for != blueprint:
		_ghost_for = blueprint
		_ghost.mesh = _ghost_mesh(blueprint)
	var origin := paste_origin()
	paste_error = m.paste_check(rat, blueprint, origin)
	_ghost.visible = true
	_ghost.position = Vector3(origin)
	_ghost_mat.albedo_color = Color(0.45, 1.0, 0.5, 0.35) if paste_error == "" else Color(1.0, 0.3, 0.25, 0.4)
	if paste_error != "":
		tool_text = "Can't build here: " + paste_error


static func _ghost_mesh(bp: Blueprint) -> ArrayMesh:
	## Transparent preview: a box per block, or the carved shape itself.
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var s := 1.0 / float(Blocks.MICRO)
	var carved := 0
	for e in bp.cells:
		var o := Vector3(Vector3i(e["o"]))
		carved += 0 if e["mask"] == null else 1
		if e["mask"] == null or carved > 20:   # cap preview detail for huge carved blueprints
			ChunkMesher._box(v, c, o + Vector3.ONE * 0.02, o + Vector3.ONE * 0.98, Color.WHITE)
			continue
		var mask: PackedByteArray = e["mask"]
		for my in Blocks.MICRO:
			for mz in Blocks.MICRO:
				for mx in Blocks.MICRO:
					if mask[mx + Blocks.MICRO * (mz + Blocks.MICRO * my)] == 1:
						var mn := o + Vector3(mx, my, mz) * s
						ChunkMesher._box(v, c, mn, mn + Vector3.ONE * s, Color.WHITE)
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
