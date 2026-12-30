class_name PlayerController
extends Node3D
## Human input -> rat intent + requests to the Match authority.
## Owns the camera (first / third person with terrain collision), the tool
## mode (dig / chisel / pantograph), the siege-machine control mode, and the
## team-coloured highlight on whatever the crosshair targets.

signal notice(text: String)
signal config_requested          # C: the tool's settings (paint colour, blueprint turns)

enum Tool { DIG, CHISEL, PANTOGRAPH, BRUSH }

## The 4 Smart Pockets: 1 Tools, 2 Favorites, 3 Blocks, 4 Gizmos. Everything
## the rat owns sorts itself into its home pocket - Tools (Bonk, the Wrench,
## the Pump Gun), Blocks (every placeable block and the block-editing tools)
## or Gizmos (mobility, traps, decoys, TNT, stashes, machines, sentries) -
## and anything starred is mirrored into pocket 2, Favorites, as well (it
## stays in its home pocket too). 1-4 (or the wheel, LB / RB, wrapping) pick
## a pocket; pressing the picked pocket's number again, or Q / E (D-pad Left
## / Right), flips to the previous / next thing owned in it. Something new
## (bought, picked up) goes in its home pocket by itself, and becomes the
## pocket's item when the pocket was empty; a pocket whose item runs out
## shows the next one it has. Stars are kept per class in the career file
## (Career.stars); a class with none saved starts with DEFAULT_STARS. The
## class abilities are off the pockets: T (D-pad Up) and X (D-pad Down) fire
## them. Worn gear has its own badge: Tab (X on a controller) uses it.
const POCKETS := ["tools", "favorites", "blocks", "gizmos"]
const FAV := 1                     # the Favorites pocket
const POCKET_NAME := {"tools": "Tools", "favorites": "Favorites", "blocks": "Blocks", "gizmos": "Gizmos"}
const POCKET_HINT := {"tools": "Bonk, the Tinker Wrench and the Pump Gun",
	"favorites": "anything you've starred (it stays in its own pocket too)",
	"blocks": "dirt, stone, ice, obsidian, team blocks and gates, painted blocks, the Chisel, Pantograph and Colour Brush",
	"gizmos": "mobility, traps, decoys, team stashes, siege machines and sentries, then the consumables (TNT, grenades, jam, White-Out, wind-ups)"}
const TOOLS := ["bonk", "wrench", "pumpgun", "sandbox"]   # ("sandbox": Free Build's Sandbox Stamp, holding sandbox_pick)
const BLOCKS := ["dirt", "stone", "ice", "obsidian", "crystal", "teamblock", "gate", "paint", "chisel", "pantograph", "paintbrush"]
const GIZMOS := ["ladder", "spring", "aspring", "highway", "conveyor", "wallspring", "fan", "grabber", "stickyhand", "catapult", "longhand", "elbow", "pinwheel", "tape", "teleporter", "zipline",
	"trap", "sticky", "pitfall", "paperweight", "squeaker", "decoy",
	"stash", "cannon", "crane", "dozer", "scrap_sentry", "glue_sentry", "stapler_sentry",
	"tnt", "dynamite", "impulse", "jam", "whiteout", "windup"]
## The Gizmos pocket's use-up-and-gone things (thrown, lit, wound up): the
## Workshop and the Pack file them under their own Consumables tab. They still
## ride in pocket 4, together at the end of its flip order.
const CONSUMABLES := ["tnt", "dynamite", "impulse", "jam", "whiteout", "windup"]
const POCKET_ORDER := {"tools": TOOLS, "blocks": BLOCKS, "gizmos": GIZMOS}
## Each class's starting stars (until the player changes them): what it
## starts with or buys first, and one thing it always has, so Favorites is
## never empty for a new player.
const DEFAULT_STARS := {
	"digger": ["dynamite", "ladder", "chisel"],
	"scout": ["spring", "trap", "bonk"],
	"builder": ["teamblock", "gate", "spring"],
	"saboteur": ["tnt", "dynamite", "trap"],
	"maestro": ["chisel", "pantograph", "paintbrush"],
}
const LOADOUT_VERSION := 2          # 2: Tools / Favorites / Blocks / Gizmos
static var loadout_path := "user://loadouts.cfg"   # (tests point it elsewhere)
static var loadouts_on := true     # (the test runners switch saved loadouts off)
const BRUSH_REACH := 6.0
const PUNCH_TIME := 0.04
var picks: Array[String] = ["", "", "", ""]   # each pocket's chosen item ("" = the first it has)
var sel := 0                       # the pocket in hand (0-3)
var sandbox_pick := ""             # Free Build: the Sandbox item on the Stamp ("" = none taken yet)
var hand := ""                     # the Grapple Gloves, taken in hand by the gear key ("" = the pocket's item)
var cat := ""                      # what kind of entry is in hand: blocks, gadgets, equipment, bonk ("" empty)
var _gear_key := ""                # the action holding hold-to-use gear down ("place": the right mouse / LT)
var _auto_seen: Dictionary = {}    # entries already sorted into a pocket once (see _auto_fill)
var _auto_t := 0.0
var save_loadout := true           # (off in the tutorial and the lobby)
var _layout_class := ""            # the class the pockets were set up for (a class change loads that class's)
var flipped_t := -10.0             # when Q / E last flipped (the HUD's flip tabs flash)
var stars: Array[String] = []      # this class's starred entries, in the order starred (Favorites)
var _auto_starred := false         # this match already auto-starred a gizmo (see place_new)
var stars_changed := 0             # bumped on every star change (the HUD redraws its stars)

var m: Match
var rat: Rat
var cam: Camera3D
var yaw := 0.0
var pitch := -0.25
var first_person := true          # the default view; V switches to third person and back
var cam_dist := 4.0
var _far_set := -1.0                       # the Settings distance last taken up
var selected_mat := 0            # 0..3 = stash materials, 4 = painted block
var _applied := ""              # the entry _apply last put into effect (a pocket that flips by itself is re-applied)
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
var _lay_dir := Vector3.ZERO   # hold-to-lay: the way the first belt of this hold runs (the rest of the line keeps it)
## The pinned ghost gizmo (left click with a mover gizmo in hand): client-side
## only, nothing is placed until right click. {"gadget", "cell", "facing",
## "block", "incoming" (the last stretch of a path it snapped onto, or empty)}.
var pin: Dictionary = {}

var _highlight: Node3D
var _edges: Array[MeshInstance3D] = []   # +X, -X, +Y, -Y in the square's own plane
var _edge_weak: StandardMaterial3D
var _edge_strong: StandardMaterial3D
var _select_box: MeshInstance3D
var _use_box: MeshInstance3D       # a soft gold box round something the interact key works on
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _ghost_for: Blueprint
var feel := CamFeel.new()   # screen shake (trauma) and the field-of-view punch: this screen only
var _fov := 80.0            # the player's own field of view (Settings); a punch adds to it for a moment
var _dig_buf := 0.0         # a dig / bonk press is kept this long, so a tap just before the swing is ready still lands (Config.ACTION_BUFFER)
var _hitstop := 0.0                 # a Binder-Clip Catapult just threw you: the camera holds still this long
var _hitstop_at := Vector3.ZERO
var _dug_cell := Vector3i(-1, -1, -1)   # the block our last dig hit, and when (its breaking gets a beat of hitstop)
var _dug_ms := 0
var _punch := 0.0          # a TNT blast nearby: a 40 ms camera punch (docs/STYLE_GUIDE.md: heavy impacts)
var comms: CommsInput              # Squeak Ping and emotes (taps, hold-for-wheel)
var _adopt_view := false   # asked to operate a machine online: face where it faces once the host says we're on
var spec := SpectatorCam.new()     # the spectator camera (F6): follow another rat, look out of its eyes, or fly freely
var _spec_hid: Node3D              # the followed rat's sprite, hidden while the camera is in its eyes


func _ready() -> void:
	process_physics_priority = -10   # write intent before Match steps the rats
	comms = CommsInput.new(self)
	cam = Camera3D.new()
	cam.near = 0.08
	cam.far = Graphics.far()   # (340: the papercraft backdrop rings stand up to 178 from the middle; Potato 85 with fog)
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
	_use_box = MeshInstance3D.new()
	_use_box.mesh = BoxMesh.new()
	_use_box.material_override = _clear_mat(Color(1.0, 0.82, 0.3, 0.2))
	_use_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_use_box.scale = Vector3.ONE * 1.08
	_use_box.visible = false
	add_child(_use_box)
	_ghost = MeshInstance3D.new()
	_ghost_mat = _clear_mat(Color(0.5, 1.0, 0.5, 0.35))
	_ghost.material_override = _ghost_mat
	_ghost.visible = false
	add_child(_ghost)
	default_layout()
	_apply()
	m.fx.connect(_on_fx)
	m.own_motion.connect(_on_own_motion)


static func _clear_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


func _on_fx(kind: String, pos: Vector3, data: Variant) -> void:
	var pt := Prof.t()   # (dev stutter hunt)
	_on_fx_body(kind, pos, data)
	Prof.lap("fx.ctl." + kind if Prof.on else "", pt)


func _on_own_motion(rat_id: int, kind: String) -> void:
	## Online: our own rat's movement effects, the step they happen. The
	## server's echo of a spring arrives about a round trip later, when the rat
	## is already blocks past it and the kick's gate no longer passes.
	if rat != null and rat_id == rat.id and kind == "spring" and rat.vel.y > 4.0:
		_launch_kick()


func _launch_kick() -> void:
	feel.feel("launch")   # (a spring throws us: a little shake, and the view widens with the speed)
	feel.punch(float(Config.FEEL["launch"][1]) * clampf(rat.vel.length() / Config.LAUNCH_FAST, 1.0, 2.0))


func _on_fx_body(kind: String, pos: Vector3, data: Variant) -> void:
	if kind == "boom":
		var d := pos.distance_to(rat.position)
		feel.feel("boom", CamFeel.falloff(d, float(data) * 6.0))
		if d < float(data) * 4.0:
			_punch = PUNCH_TIME
	elif kind == "cat_slam":
		feel.feel("cat_slam", CamFeel.falloff(pos.distance_to(rat.position), 14.0))
	elif kind == "impact" or kind == "thud":
		feel.feel(kind, CamFeel.falloff(pos.distance_to(rat.position), 10.0))
	elif kind == "sneezed" and int(data) == rat.id:
		_hitstop = Config.SNEEZE_HITSTOP   # (ACHOO: a beat of freeze, then you fly)
		_hitstop_at = cam.position
		Juice.hitstop(_hitstop)   # (the rat cards hold for the same beat)
		_punch = PUNCH_TIME
		feel.feel("sneezed")
	elif kind == "vault_save" and int(data) == rat.id:
		_hitstop = Config.SAVE_HITSTOP   # (your Vault Save: a beat of freeze and a punch)
		_hitstop_at = cam.position
		Juice.hitstop(_hitstop)   # (the rat cards hold for the same beat)
		_punch = PUNCH_TIME
		feel.feel("vault_save")
	elif kind == "clip_snap" and data is Array and (data as Array).size() > 1 and int(data[1]) == rat.id:
		_hitstop = Config.CLIP_HITSTOP   # (the SNAP: your view freezes a beat, then you fly)
		_hitstop_at = cam.position
		Juice.hitstop(_hitstop)   # (the rat cards hold for the same beat)
		feel.feel("clip_snap")
	elif kind == "spring" and not m.replica and rat.landed_on_spring and rat.vel.y > 4.0 and pos.distance_to(rat.position) < 1.2:
		_launch_kick()   # (offline or hosting: the effect comes the same step; online, _on_own_motion)
	elif hit_beat_for(kind, pos, rat, _dug_cell, Time.get_ticks_msec() - _dug_ms):
		_hitstop = Juice.hitstop_for(kind)   # (our bonk, a bonk on us, the hit that breaks our block; our Ground Slam holds longer)
		_hitstop_at = cam.position
		Juice.hitstop(_hitstop)   # (the rat cards hold for the same beat)
		_punch = PUNCH_TIME
		feel.feel("pound" if kind == "pound" else "hit")
	elif (kind == "deposit" or kind == "streak") and pos.distance_to(rat.position) < 1.5:
		_punch = PUNCH_TIME   # (you banked: a tiny camera punch, the same 40 ms as a blast)


static func hit_beat_for(kind: String, pos: Vector3, who: Rat, dug: Vector3i, dug_ago_ms: int) -> bool:
	## Does this effect earn `who`'s screen a beat of hitstop and a camera punch
	## (docs/STYLE_GUIDE.md, three-beat juice)? A bonk that lands on us or that
	## we just dealt, our own Ground Slam landing, and the hit that breaks the
	## block we are digging. Other players' hits near us do not.
	match kind:
		"bonk":
			var d := pos.distance_to(who.position)
			if d < 1.0:
				return true   # (it landed on us)
			return d < Config.BONK_RANGE + 1.5 and who.bonk_cd > Config.BONK_COOLDOWN - 0.4   # (we swung a moment ago)
		"pound":
			return pos.distance_to(who.position) < 0.6
		"break":
			return dug_ago_ms < 400 and Vector3i(roundi(pos.x), roundi(pos.y), roundi(pos.z)) == dug
	return false


func apply_settings() -> void:
	_fov = float(Config.get_value("fov"))
	cam.fov = _fov
	var far := float(Config.get_value("camera_distance"))
	if far != _far_set:   # (another setting changed: Alt + wheel's zoom stays)
		_far_set = far
		cam_dist = far


func forward() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func barrel_target(at: Dictionary) -> SiegeSystem.Machine:
	## The cannon under the crosshair that F would climb into: one of ours
	## (any, in the lobby) with a teammate already at its controls.
	if at.is_empty() or int(at.get("id", -1)) != Blocks.CANNON:
		return null
	var mc: SiegeSystem.Machine = m.siege.machines.get(at["cell"])
	if mc == null or mc.operator == -1 or mc.operator == rat.id:
		return null
	if mc.team != rat.team and not m.lobby:
		return null
	return mc


func machine() -> SiegeSystem.Machine:
	return m.siege.by_uid(rat.operating) if rat.operating != -1 else null


func _unhandled_input(event: InputEvent) -> void:
	if ui_open or m.over:
		return
	if event is InputEventJoypadMotion:
		return   # sticks are read every frame, a trigger's pull comes as one press (Inputs._pull)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and comms.wheel != "":
		comms.mouse((event as InputEventMouseMotion).relative)   # a wheel is open: the mouse picks a slice
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := float(Config.get_value("mouse_sensitivity"))
		yaw -= mm.relative.x * sens
		var dy := mm.relative.y * sens
		pitch = clampf(pitch + (dy if bool(Config.get_value("invert_y")) else -dy), -1.5, 1.5)
		return
	if event.is_action_pressed("spectate"):
		say_ping(cycle_spectate())
		return
	if spec.active():
		_spectate_event(event)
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
				cycle_pocket(wheel)                                  # wheel: the next pocket, wrapping
			return
	if _comms_event(event):
		return
	if event.is_action_pressed("gear"):
		if rat.operating == -1:
			use_gear()
		return
	if event.is_action_pressed("interact"):
		if event is InputEventJoypadButton and pad_x_uses_gear():
			use_gear()
		else:
			_interact()
		return
	if rat.operating != -1:
		return   # at the controls: only aim, fire (polled) and leave
	if rat.printing > 0.0:
		return   # going through a printer: just look around
	if rat.in_barrel != -1:
		if event.is_action_pressed("jump"):
			rat.jump_pressed = true   # (climbs out)
		return   # in a cannon's barrel: look around, wait to be fired, or climb out
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	# 1-4: that pocket (again: flip it)
	for n in POCKETS.size():
		if event.is_action_pressed("pocket_%d" % (n + 1)):
			pick_pocket(n)
			return
	if event.is_action_pressed("jump"):
		rat.jump_pressed = true
	elif event.is_action_pressed("dash"):
		# on a gamepad B also climbs down: on a ladder, in water or flying it doesn't dash
		if not (pad and (rat.on_ladder or rat.in_water or rat.flying)):
			rat.dash_pressed = true
	elif event.is_action_pressed("pocket_next"):
		cycle_pocket(1)
	elif event.is_action_pressed("pocket_prev"):
		cycle_pocket(-1)
	elif event.is_action_pressed("pocket_flip_prev"):
		flip(-1)
	elif event.is_action_pressed("pocket_flip_next"):
		flip(1)
	elif event.is_action_pressed("quick_ability_1"):
		_say(m.use_ability(rat, 0, aim, forward()))
	elif event.is_action_pressed("camera_toggle"):
		first_person = not first_person
	elif event.is_action_pressed("dig"):
		_dig_buf = Config.ACTION_BUFFER
		_primary_press()
	elif event.is_action_pressed("place"):
		_held_it = current()   # (this hold is for this item only: the press may use up the last one)
		_secondary()
	elif event.is_action_released("place"):
		if _gear_key == "place":
			_gear_key = ""
		_secondary_release()
	elif event.is_action_pressed("tool_config") and pin_turnable():
		turn_pin()
	elif event.is_action_pressed("tool_config") and not (pad and not tool_settings_in_hand()):
		config_requested.emit()   # (on a controller Y is also the ping: it's the settings only with paint or the pantograph out)
	elif event.is_action_pressed("quick_ability_2"):
		_say(m.use_ability(rat, 1, aim, forward()))
	elif event is InputEventJoypadButton and event.is_action_released("drop_cheese"):
		if _l3_down >= 0.0:
			_l3_down = -1.0
			if not auto_sprint():
				pad_sprint = not pad_sprint   # a tap: sprint on / off (with Auto-Sprint off)
	elif event is InputEventJoypadButton and event.is_action_pressed("drop_cheese"):
		_l3_down = Time.get_ticks_msec() / 1000.0   # (held long enough, _process drops a cheese)
	elif event.is_action_pressed("drop_cheese"):
		_drop_one()
	elif event.is_action_pressed("sprint") and not pad and not auto_sprint() and not sprint_hold():
		pad_sprint = not pad_sprint   # (Auto-Sprint off, Sprint key set to Toggle: Caps Lock toggles sprinting)
	elif event.is_action_pressed("respawn"):
		if Input.is_key_pressed(KEY_CTRL):
			if m.menagerie.downed.has(rat.id):
				_say("Knocked out: you're already on your way back to the colony.")
			else:
				m.respawn(rat)
				_say("Back at base. Your cheese and materials stayed behind.")
	elif event.is_action_pressed("fly"):
		if bool(rat.cls["fly"]) or DebugTools.can(m, rat):
			rat.flying = not rat.flying
			_say(flight_note())


# ---------------------------------------------------------------- spectator camera

func flight_note() -> String:
	return "Flight ON - %s up, %s down" % [Inputs.key_name("jump"), Inputs.key_name("descend")] if rat.flying else "Flight off"


func can_free_cam() -> bool:
	## Free camera (and following anyone): offline, the host, or an admin.
	## A client without admin rights may only follow teammates.
	return not m.replica or rat.is_admin


func spectate(which: String) -> String:
	## "" back to your rat, "follow" another rat (over its shoulder), "eyes"
	## (first person, out of its eyes), "free" fly. Returns what to say.
	spec.auto = false
	if which == "":
		if spec.active():
			spec.mode = ""
			return "Back to your rat"
		return ""
	if which == "free" and not can_free_cam():
		return "Free camera is for offline games, the host and admins (online it would show you the whole map)."
	cancel_holds()
	if which == "follow" or which == "eyes":
		var keep := spec.watching() and spec.followed(m) != null
		if not keep and spec.step_target(m, rat, can_free_cam(), 1) == null:
			return "Nobody to follow"
		spec.mode = which
		spec.fresh_eyes()
		return _watch_line(spec.followed(m))
	spec.pos = cam.global_position if cam != null else rat.position + Vector3(0, 2, 0)
	spec.mode = "free"
	return "Free camera"


func follow(rat_id: int) -> String:
	## Watch one rat (the admin panel's Follow). Not a teammate: free camera rules.
	var r := m.rat_by_id(rat_id)
	if r == null or r == rat:
		return "Nobody to follow"
	if r.team != rat.team and not can_free_cam():
		return "You can only follow your own team."
	cancel_holds()
	spec.auto = false
	spec.target = rat_id
	if not spec.watching():
		spec.mode = "follow"
	spec.fresh_eyes()
	return _watch_line(r)


func _watch_line(r: Rat) -> String:
	if r == null:
		return "Nobody to follow"
	return ("Eyes of %s" if spec.mode == "eyes" else "Following %s") % r.display_name


func swap_watch_view() -> String:
	## V (R3) while watching a rat: over its shoulder <-> out of its eyes.
	## Keeps `spec.auto` (knocked out, you're still brought back by yourself).
	if not spec.watching():
		return ""
	spec.mode = "follow" if spec.mode == "eyes" else "eyes"
	spec.fresh_eyes()
	return _watch_line(spec.followed(m))


func cycle_spectate() -> String:
	## F6: your rat -> follow -> first person (its eyes) -> free camera (if
	## allowed) -> your rat.
	match spec.mode:
		"":
			return spectate("follow")
		"follow":
			return spectate("eyes")
		"eyes":
			return spectate("free") if can_free_cam() else spectate("")
	return spectate("")


func _spectate_event(event: InputEvent) -> void:
	## Input while spectating: look around, pick who to follow, free camera speed.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := float(Config.get_value("mouse_sensitivity"))
		yaw -= mm.relative.x * sens
		var dy := mm.relative.y * sens
		pitch = clampf(pitch + (dy if bool(Config.get_value("invert_y")) else -dy), -1.5, 1.5)
		return
	if event is InputEventMouseButton and event.is_pressed() and spec.mode == "free":
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			spec.change_speed(1)
			say_ping("Camera speed %d" % int(spec.speed()))
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			spec.change_speed(-1)
			say_ping("Camera speed %d" % int(spec.speed()))
			return
	if spec.watching() and event.is_action_pressed("camera_toggle"):
		say_ping(swap_watch_view())
		return
	if spec.watching():
		var step := 0
		var clicks := not event is InputEventJoypadButton   # (a controller steps with the bumpers, as the line on screen says)
		if (clicks and event.is_action_pressed("dig")) or event.is_action_pressed("pocket_next"):
			step = 1
		elif (clicks and event.is_action_pressed("place")) or event.is_action_pressed("pocket_prev"):
			step = -1
		if step != 0:
			var r := spec.step_target(m, rat, can_free_cam(), step)
			if r != null:
				say_ping(_watch_line(r))


func _auto_spectate() -> void:
	## Knocked out in the Menagerie: watch a teammate until you're back.
	var down := m.menagerie.live() and m.menagerie.downed.has(rat.id)
	if down and not spec.active():
		if spec.step_target(m, rat, can_free_cam(), 1) != null:
			spec.mode = "follow"
			spec.auto = true
	elif not down and spec.auto:
		spec.mode = ""
		spec.auto = false
	if spec.mode == "free" and not can_free_cam():
		spec.mode = ""   # (admin rights taken away)


func _spectate_camera(delta: float) -> void:
	aim = {}
	_update_tool_visuals()
	var sprite := rat.sprite as Node3D
	if sprite != null:
		sprite.visible = true   # (your own rat, standing where you left it)
	if spec.mode == "free":
		var input := Vector2.ZERO
		var up := 0.0
		if not ui_open:
			input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			up = (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if Input.is_action_pressed("descend") else 0.0)
		var fast := (Input.is_action_pressed("dash") and not Inputs.pad_active) or Input.is_action_pressed("drop_cheese")   # (Shift / L3: B is down on a pad)
		spec.fly(delta, yaw, pitch, input, up, fast)
		cam.position = spec.pos
		cam.rotation = Vector3(pitch, yaw, 0)
		return
	var r := spec.followed(m)
	if r == null or not is_instance_valid(r) or (r.team != rat.team and not can_free_cam()):   # (moved to the other team, or no longer an admin)
		r = spec.step_target(m, rat, can_free_cam(), 1)
		if r == null:
			spec.mode = ""
			return
	if spec.mode == "eyes":
		# first person: out of its eyes (its sprite hidden, or it fills the view)
		_spec_show(r.sprite as Node3D)
		cam.position = r.draw_pos() + Vector3(0, SpectatorCam.EYES_HEIGHT, 0)
		var a := spec.eyes_angles(delta, r.yaw, pitch, yaw)
		cam.rotation = Vector3(a.x, a.y, 0)
		return
	var pivot := r.draw_pos() + Vector3(0, 0.9, 0)
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var back := (-fwd * cos(pitch) + Vector3(0, -sin(pitch), 0) + Vector3(0, 0.15, 0)).normalized()
	var dist := _spec_room(pivot, back)
	if dist < 1.2:
		# no room for the orbit: chase it from behind, down the tunnel it came along
		var chase := (Vector3(sin(r.yaw), 0, cos(r.yaw)) + Vector3(0, 0.25, 0)).normalized()
		var d2 := _spec_room(pivot, chase)
		if d2 > dist:
			back = chase
			dist = d2
	if dist < 1.2:
		# no room behind (a tunnel): look out of its eyes instead
		_spec_show(r.sprite as Node3D)
		cam.position = r.draw_pos() + Vector3(0, 0.72, 0)
		cam.rotation = Vector3(-0.12, r.yaw, 0)   # (where it faces; the mouse turns the orbit, not its head)
		return
	cam.position = pivot + back * dist
	cam.look_at(pivot, Vector3.UP)


func _spec_room(pivot: Vector3, dir: Vector3) -> float:
	## How far the follow camera can sit from the rat that way (up to FOLLOW_DIST).
	var hit := m.world.raycast(pivot, dir, SpectatorCam.FOLLOW_DIST + 0.3, true)
	return SpectatorCam.FOLLOW_DIST if hit.is_empty() else float(hit["dist"]) - 0.3


func _spec_show(hide: Node3D) -> void:
	## Puts back the sprite last hidden for an eyes view, and hides `hide`.
	if _spec_hid != null and is_instance_valid(_spec_hid) and _spec_hid != hide:
		_spec_hid.visible = true
	_spec_hid = hide
	if hide != null:
		hide.visible = false


func _comms_event(event: InputEvent) -> bool:
	## Squeak Ping / emote keys, and RB flipping an open wheel. True when used.
	var pad := event is InputEventJoypadButton
	if comms.wheel != "" and event.is_action_pressed("pocket_next"):
		comms.flip()
		return true
	for a: String in ["comms_ping", "emote_wheel"]:
		if a == "comms_ping" and pad and (tool_settings_in_hand() or pin_turnable()):
			continue   # (Y with paint or the pantograph out: their settings)
		if event.is_action_pressed(a):
			comms.press(a)
			return true
		if event.is_action_released(a):
			comms.release(a)
			return true
	return false


func eye_point() -> Vector3:
	return rat.position + Vector3(0, 0.72, 0)


func say_ping(text: String) -> void:
	if text != "":
		_say(text)


func _cancel_emote(input: Vector2) -> void:
	## Any real input ends an emote at once: a stick push, a jump, a dash, a trigger.
	if rat.emote_t <= 0.0:
		return
	if input.length() > Config.EMOTE_CANCEL_STICK or rat.jump_pressed or rat.dash_pressed \
			or Input.is_action_pressed("dig") or Input.is_action_pressed("place"):
		_stick_spent = 0.0
		m.emote(rat, "stop")


# ---------------------------------------------------------------- the pockets

static func kind_of(it: String) -> String:
	## What sort of entry it is: blocks (and the building tools), gadgets,
	## equipment (the Menagerie tools and gear), abilities, bonk, resources.
	if it == "":
		return ""
	if ClassDefs.MATS.has(it) or it in ["paint", "paintbrush", "chisel", "pantograph"]:
		return "blocks"
	if it.begins_with("ability_"):
		return "abilities"
	if it == "bonk":
		return "bonk"
	if it == Sandbox.HAND:
		return "sandbox"
	if it == "wrench" or it == "pumpgun" or ClassDefs.GEAR.has(it):
		return "equipment"
	if it == "cheese" or it == "scrap":
		return "resources"
	return "gadgets"


static func role_of(it: String) -> String:
	## An entry's home pocket: "tools", "blocks" or "gizmos" ("" = none: gear,
	## abilities, cheese, scrap). Never "favorites": a star only mirrors.
	for p: String in POCKET_ORDER:
		if (POCKET_ORDER[p] as Array).has(it):
			return p
	return ""


static func pocket_of(it: String) -> int:
	## The home pocket (0, 2 or 3) entry it sorts into, -1 for none.
	return POCKETS.find(role_of(it))


static func can_star(it: String) -> bool:
	## Anything that lives in a pocket can be starred (never gear, abilities, cheese, scrap).
	return role_of(it) != ""


static func shop_category(id: String) -> String:
	## The one category list the Pack and the Workshop share: the item's home
	## pocket ("tools", "blocks", "gizmos"), "consumables" (CONSUMABLES, which
	## live in the Gizmos pocket), or "gear" ("" = none of them).
	## Free Build's Sandbox items have a category of their own.
	if Sandbox.is_entry(id):
		return Sandbox.CATEGORY
	if CONSUMABLES.has(id):
		return "consumables"
	if ClassDefs.GEAR.has(id):
		return "gear"
	if ClassDefs.UPGRADES.has(id):
		return "upgrades"   # (the Workshop's own Upgrades tab)
	return role_of(id)


static func destination(id: String) -> String:
	## Where a bought item lands, for the badge beside Buy: "-> [4] Gizmos",
	## "-> [3] Blocks", "-> [Tab] Gear".
	if ClassDefs.GEAR.has(id):
		return "-> [%s] Gear" % Inputs.key_name("gear")
	if ClassDefs.UPGRADES.has(id):
		return "-> upgrades your %s" % ClassDefs.UPGRADES[id]
	var p := pocket_of(id)
	if p < 0:
		return ""
	return "-> [%s] %s" % [Inputs.key_name("pocket_%d" % (p + 1)), POCKET_NAME[POCKETS[p]]]


# -------- stars: Favorites (pocket 2)

func is_starred(it: String) -> bool:
	return stars.has(it)


func load_stars() -> void:
	## This class's stars: saved in the career file, else its defaults.
	stars.clear()
	for it: Variant in Career.stars(rat.class_id, DEFAULT_STARS.get(rat.class_id, [])):
		if can_star(String(it)) and not stars.has(String(it)):
			stars.append(String(it))
	stars_changed += 1


func set_star(it: String, on: bool) -> bool:
	## Stars (or unstars) it; saved per class. false = it can't be starred.
	if not can_star(it):
		return false
	if on == stars.has(it):
		return true
	if on:
		stars.append(it)
	else:
		stars.erase(it)
	if picks[FAV] == it and not on:
		picks[FAV] = ""
	Career.set_stars(rat.class_id, stars)
	stars_changed += 1
	if sel == FAV:
		_apply()
	return true


func toggle_star(it: String) -> bool:
	## The star button / right click / Y: flips it; true = starred now.
	set_star(it, not stars.has(it))
	return stars.has(it)


func pack_sections() -> Array:
	## Everything this rat has, pocket by pocket: [title, [entries]], then
	## what's off the pockets (the gear worn, the class abilities, cheese and
	## scrap).
	var out: Array = []
	for p: String in POCKETS:
		if p == "favorites":   # (a starred entry shows in its own pocket, with its star)
			continue
		var held: Array = pocket_items(POCKETS.find(p))
		if p == "gizmos":   # (the consumables get their own row, still pocket 4)
			out.append([POCKET_NAME[p], held.filter(func(it: String) -> bool: return not CONSUMABLES.has(it))])
			out.append(["Consumables", held.filter(func(it: String) -> bool: return CONSUMABLES.has(it))])
		else:
			out.append([POCKET_NAME[p], held])
	var abilities: Array = []
	for k in (rat.cls["abilities"] as Array).size():
		abilities.append("ability_%d" % (k + 1))
	var other: Array = ([rat.gear] if rat.gear != "" else []) + abilities + ["cheese", "scrap"]
	out.append(["Gear, abilities and resources", other])
	return out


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
		"": return false
		"sandbox": return m.menagerie.sandbox and sandbox_pick != ""
		"gadgets": return m.unlimited() or int(rat.gadgets.get(it, 0)) > 0
		"equipment": return it == rat.gear or int(rat.gadgets.get(it, 0)) > 0
		"abilities": return int(it.substr(8)) - 1 < (rat.cls["abilities"] as Array).size()
	return true


func pocket_items(p: int) -> Array:
	## What pocket p holds right now, in flip order: everything of its kind
	## this rat has some of.
	var out: Array = []
	if p < 0 or p >= POCKETS.size():
		return out
	var order: Array = stars if p == FAV else POCKET_ORDER[POCKETS[p]]
	for it: String in order:
		if has_entry(it) and can_star(it):
			out.append(it)
	return out


func pocket_item(p: int) -> String:
	## Pocket p's item: its pick while there's some of it, else the first
	## thing it holds (a used-up item flips to the next by itself and comes
	## back when there's more), "" when the pocket is empty.
	if p < 0 or p >= POCKETS.size():
		return ""
	if picks[p] != "" and has_entry(picks[p]) and (p != FAV or stars.has(picks[p])):
		return picks[p]
	var list := pocket_items(p)
	return String(list[0]) if not list.is_empty() else ""


func current() -> String:
	## The entry in hand: the gloves when taken up, else the picked pocket's item.
	if hand != "":
		return hand
	return pocket_item(sel)


func item_name(it: String) -> String:
	if it == "crystal":
		return "Glow Crystal"
	if ClassDefs.MATS.has(it):
		return it.capitalize()
	match it:
		"": return "Empty"
		"paint": return "Painted block (%s)" % Blocks.PALETTE_NAMES[selected_color]
		"chisel": return "Chisel"
		"pantograph": return "Pantograph"
		"paintbrush": return "Colour Brush (%s)" % Blocks.PALETTE_NAMES[selected_color]
		"bonk": return "Bonk"
		"sandbox": return String(Sandbox.item(sandbox_pick).get("name", "Sandbox Stamp"))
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
	## A name that fits a pocket card.
	match it:
		"paint": return "Painted"
		"paintbrush": return "Brush"
		"scrap_sentry": return "Scrap Sentry"
		"glue_sentry": return "Glue Sentry"
		"stapler_sentry": return "Stapler"
		"wrench": return "Wrench"
		"teamblock": return "Team"
		"crystal": return "Crystal"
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
	## A fresh kit: in Tools the Wrench in the Menagerie (everyone carries one
	## in every mode, one flip from Bonk, but elsewhere Bonk comes first) or Bonk, the first
	## favourite, Dirt in Blocks and the first gizmo owned; the Blocks pocket
	## in hand. A saved loadout for this class and mode wins.
	load_stars()
	_auto_starred = false
	picks = ["wrench" if int(rat.gadgets.get("wrench", 0)) > 0 and m.menagerie.on else "bonk", "", "dirt", ""]
	for p in [FAV, 3]:
		var list := pocket_items(p)
		picks[p] = String(list[0]) if not list.is_empty() else ""
	sel = 2
	hand = ""
	_auto_seen.clear()
	for it: String in pack_entries():
		if has_entry(it):
			_auto_seen[it] = true   # (only what's new from here on is auto-equipped)
	_layout_class = rat.class_id
	_load_layout()


func _loadout_key() -> String:
	return "%s_%s" % [rat.class_id, mode_key()]


func _load_layout() -> void:
	## A saved loadout for this class and mode: each pocket's pick (only an
	## item of that pocket's kind) and the pocket in hand. An older nine-slot
	## loadout gives each pocket the first thing it had of that kind.
	if not loadouts_on or not save_loadout:
		return
	var cfg := ConfigFile.new()
	if cfg.load(loadout_path) != OK or not cfg.has_section_key("loadouts", _loadout_key()):
		return
	var data: Variant = cfg.get_value("loadouts", _loadout_key())
	if not data is Dictionary:
		return
	var d := data as Dictionary
	var saved: Array = d.get("picks", [])
	if int(d.get("v", 1)) < LOADOUT_VERSION:
		# an older layout (four pockets of other kinds, or the nine-slot bar):
		# each thing it had goes to its home pocket, the first one winning
		var old: Array = saved if not saved.is_empty() else d.get("bar", [])
		saved = ["", "", "", ""]
		for it: Variant in old:
			var p := pocket_of(String(it)) if it != null else -1
			if p >= 0 and String(saved[p]) == "":
				saved[p] = String(it)
		for p in saved.size():
			if String(saved[p]) != "":
				picks[p] = String(saved[p])
		return   # (the pocket in hand stays Blocks: the old number meant another pocket)
	for p in mini(saved.size(), POCKETS.size()):
		var it := String(saved[p]) if saved[p] != null else ""
		if it != "" and (pocket_of(it) == p or p == FAV and stars.has(it)):
			picks[p] = it
	sel = clampi(int(d.get("sel", 2)), 0, POCKETS.size() - 1)


func _save_layout() -> void:
	if not loadouts_on or not save_loadout:
		return
	var cfg := ConfigFile.new()
	cfg.load(loadout_path)
	cfg.set_value("loadouts", _loadout_key(), {"picks": Array(picks), "sel": sel, "v": LOADOUT_VERSION})
	Config.write_atomic(loadout_path, func(tmp: String) -> int: return cfg.save(tmp))


func revalidate() -> void:
	## After a respawn, a rejoin or a class change: a new class gets its own
	## loadout; gloves taken off leave the hand.
	if rat.class_id != _layout_class:
		default_layout()
		_apply()
		return
	if hand != "" and not has_entry(hand):
		hand = ""
		_apply()


# -------- choosing: pockets, flips, new things

func pick_pocket(p: int) -> void:
	## 1-4: that pocket in hand; the pocket already in hand flips to its next item.
	if p < 0 or p >= POCKETS.size():
		return
	if p == sel and hand == "":
		if pocket_items(p).size() > 1:
			flip(1)
		return
	sel = p
	hand = ""
	_flick(false)
	_apply()
	_held_it = current()   # (your own switch: a button held through it goes on with the new thing)
	_save_layout()   # (no hand note: the "X IN HAND" label shows it)


func cycle_pocket(step: int) -> void:
	## The wheel (LB / RB): the next pocket, wrapping 4 <-> 1.
	sel = posmod(sel + step, POCKETS.size())
	hand = ""
	_flick(false)
	_apply()
	_held_it = current()   # (your own switch: a button held through it goes on with the new thing)
	_save_layout()


const FLICK_NOTE := [0.89, 1.0, 1.12, 1.26]   # each pocket's index card, left to right: four steps up a scale, so you can hear where you are
const FLICK_FLIP := 1.06          # a flip inside the pocket, a touch higher than arriving in it
const FLICK_DB := -13.0
const FLICK_FAST := 0.14          # s: closer together than this (a spun wheel) they get up to FLICK_HUSH quieter
const FLICK_HUSH := 6.0
var flicks := 0                   # flicks asked for (tests)
var _flick_t := -10.0


static func flick_note(p: int, flip_item: bool, gap: float) -> Array:
	## [pitch, volume in dB] of the card flick for pocket p, `gap` seconds after the last one.
	var pitch := float(FLICK_NOTE[clampi(p, 0, FLICK_NOTE.size() - 1)]) * (FLICK_FLIP if flip_item else 1.0)
	return [pitch, FLICK_DB - FLICK_HUSH * (1.0 - clampf(gap / FLICK_FAST, 0.0, 1.0)) - (2.0 if flip_item else 0.0)]


func _flick(flip_item: bool) -> void:
	## A pocket changed (or its item flipped): an index card flicked.
	var now := Time.get_ticks_msec() / 1000.0
	var n := flick_note(sel, flip_item, now - _flick_t)
	_flick_t = now
	flicks += 1
	Sfx.play("pocket_flick", float(n[1]), float(n[0]), 0.02)


func _pocket_say(p: int) -> String:
	var it := pocket_item(p)
	if it == "" and p == FAV:
		return "Favorites pocket - empty: star things in the Pack (%s) or the Workshop" % Inputs.key_name("inventory")
	return item_name(it) if it != "" else "%s pocket - empty" % POCKET_NAME[POCKETS[p]]


func flip_neighbor(step: int, p := -1) -> String:
	## What Q (step -1) or E (+1) would flip pocket p (the one in hand) to ("" = nothing else in it).
	if p < 0:
		p = sel
	var list := pocket_items(p)
	if list.size() < 2:
		return ""
	var at := list.find(pocket_item(p))
	return String(list[posmod(at + step, list.size())])


func flip(step: int) -> void:
	## Q / E: the pocket in hand flips to the previous / next thing it holds.
	var from_hand := hand != ""
	if from_hand:
		hand = ""   # (from the gloves: back to the pocket first)
	var nx := flip_neighbor(step)
	if nx == "":
		if from_hand:
			_flick(false)
		var only := pocket_item(sel)
		_say(("Only %s in your %s pocket" % [item_name(only), POCKET_NAME[POCKETS[sel]]]) if only != ""
			else "Your %s pocket is empty" % POCKET_NAME[POCKETS[sel]])
		_apply()
		return
	picks[sel] = nx
	_auto_seen[nx] = true
	flipped_t = Time.get_ticks_msec() / 1000.0
	_flick(true)
	_apply()
	_held_it = current()
	_save_layout()


func set_pick(it: String, take := true) -> String:
	## (the Pack) it becomes its pocket's item; take: and that pocket goes in
	## hand. With Favorites in hand, a starred entry becomes Favorites' item
	## instead. "" back = done, else why not.
	var p := FAV if sel == FAV and hand == "" and stars.has(it) else pocket_of(it)
	if p < 0:
		if it == "scrap":
			return "Scrap is spent at the Workshop - it isn't carried in a pocket"
		if ClassDefs.GEAR.has(it):
			return "Gear has its own badge: %s uses it" % Inputs.key_name("gear")
		if it.begins_with("ability_"):
			return "Abilities fire from %s and %s" % [Inputs.key_name("quick_ability_1"), Inputs.key_name("quick_ability_2")]
		return "%s isn't carried in a pocket" % item_name(it)
	picks[p] = it
	_auto_seen[it] = true
	if take:
		sel = p
		hand = ""
	_apply()
	_save_layout()
	return ""


func place_new(it: String, bought := false) -> int:
	## Something just bought or picked up goes in its home pocket (the pocket
	## number, 0-3; -1: it doesn't go in a pocket). When the pocket had
	## nothing else, it becomes the pocket's item. bought: the first gizmo
	## bought in a match while Favorites is empty is starred, so pocket 2
	## always has something in it.
	var p := pocket_of(it)
	_auto_seen[it] = true
	if p < 0:
		return -1
	if bought and not _auto_starred and role_of(it) == "gizmos" and pocket_items(FAV).filter(func(x: String) -> bool: return x != it).is_empty():
		_auto_starred = true
		set_star(it, true)
		picks[FAV] = it
		if sel == FAV:
			_apply()
	var others := pocket_items(p)
	others.erase(it)
	if picks[p] == "" or others.is_empty() or not has_entry(picks[p]) and not others.has(picks[p]):
		picks[p] = it
		_save_layout()
	if p == sel:
		_apply()
	return p


func _auto_fill() -> void:
	## Something new (a gadget bought or picked up, a kit refilled) is
	## sorted into its pocket once (see place_new).
	for p in POCKETS.size():
		if p == FAV:
			continue   # (a starred entry is sorted into its home pocket)
		for it: String in pocket_items(p):
			if not _auto_seen.has(it):
				place_new(it)


func use_gear() -> void:
	## Tab (X on a controller): the gear badge. Gear with a job of its own does
	## it now (Jetpack, Shield, Bubble Shoes, Mushroom Bag, Paper Airplane);
	## the Grapple Gloves are taken in hand instead, so the right mouse (LT)
	## grabs and throws - and Tab again puts them away.
	if rat.gear == "gloves":
		if hand == "gloves" and rat.hands_full():
			_say("Your gloves are full - hold %s to throw first" % Inputs.key_name("place"))
		elif hand == "gloves":
			hand = ""
			_apply()
			_say("Grapple Gloves put away")
		else:
			hold("gloves")
			_tip("Gloves in hand: %s grabs a teammate, lit TNT or loose cheese - hold to throw" % Inputs.key_name("place"))
		return
	_gear_press()


func pad_x_uses_gear() -> bool:
	## X on a controller is both "use a machine" and the gear button. A
	## machine or cannon only claims it when the crosshair is right on it,
	## within reach (or you're already at its controls); otherwise it's the
	## gear (without gear it still votes Ready in the Menagerie).
	if rat.operating != -1 or rat.in_barrel != -1 or rat.gear == "":
		return false   # (in a cannon's barrel X climbs out)
	return not aimed_machine()


func aimed_machine() -> bool:
	## Whether the crosshair is right on a machine or cannon within reach.
	if aim.is_empty() or not Blocks.is_machine(int(aim["id"])):
		return false
	var cell: Vector3i = aim["cell"]
	return rat.eye().distance_to(Vector3(cell) + Vector3(0.5, 0.5, 0.5)) <= Config.X_MACHINE_REACH + 0.5


static func auto_sprint() -> bool:
	return bool(Config.get_value("auto_sprint"))


## The Sprint key's mode (Settings > Controls): false = a press toggles sprint (the default),
## true = sprint only while the key is held. L3 on a controller always toggles (a hold drops cheese).
static func sprint_hold() -> bool:
	return String(Config.get_value("sprint_mode")) == "hold"


func tool_settings_in_hand() -> bool:
	## Paint (blocks, the brush, the chisel) or the pantograph in hand: C / Y opens their settings.
	return current() in ["paint", "paintbrush", "chisel", "pantograph"]


func select(c: String, it := "") -> void:
	## Take an entry in hand: it (or the first of kind c this rat has) - its
	## pocket picked, with it as the pocket's item.
	if it == "" or kind_of(it) != c:
		var list := items(c)
		if list.is_empty():
			_say({"gadgets": "No gadgets yet - buy some at the workshop (%s)" % Inputs.key_name("workshop"),
				"equipment": "No gear yet - the workshop sells a Jetpack, a shield and more"}.get(c, "Nothing here yet"))
			return
		it = String(list[0])
	hold(it)


func hold(it: String) -> void:
	## it in hand: a pocket item picks its pocket (Favorites stays in hand when
	## it's starred there); the gloves are held over it.
	var p := FAV if sel == FAV and hand == "" and stars.has(it) else pocket_of(it)
	if p >= 0:
		picks[p] = it
		sel = p
		hand = ""
	else:
		hand = it
	_apply()


func _apply() -> void:
	## Puts the entry in hand into effect: the dig / chisel / pantograph /
	## brush mode, the material, and the rat's equipped gadget (what the
	## server uses).
	var it := current()
	_applied = it
	var was := tool
	tool = Tool.DIG
	cat = kind_of(it)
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
		"sandbox":
			if rat.equipped != sandbox_pick:
				m.set_equipped(rat, sandbox_pick)   # (the Stamp: the server puts down what it holds)
	if it != "wrench" and it != "pumpgun" and (rat.equipped == "wrench" or rat.equipped == "pumpgun"):
		m.set_equipped(rat, "")   # (put the Menagerie tools away)
	if was == Tool.PANTOGRAPH and tool != Tool.PANTOGRAPH:
		corner_set = false
	if it != "zipline" and m.zip.pending.has(rat.id):
		m.zip.cancel(rat)   # (a Clothesline's lone first pin: put away with the line)


func cancel_holds() -> void:
	## Gameplay lost focus (a dialog opened, the window was left): a release
	## made there never reaches us, so no held gear may outlive it.
	if _gear_key != "":
		_gear_key = ""
		_secondary_release()
	comms.let_go()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_holds()


func _machine_ahead(reach: float) -> bool:
	## A machine close in front (the wrench whacks it rather than digging).
	if not m.menagerie.live():
		return false
	var fwd := forward()
	for a in m.menagerie.autos:
		var to := a.center() - rat.eye()
		if to.length() - a.body_r < reach and to.normalized().dot(fwd) > 0.45 and m.in_view(rat, a):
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
			var no := m.can_place_at(rat, cell, Blocks.STONE)
			if no != "":
				return no
			if painting():
				if not m.unlimited() and m.paint_material(rat) == "":
					return "Need 1 dirt or stone"
				return "%s  Place painted block" % key
			var mat := String(ClassDefs.MATS[selected_mat])
			if not m.unlimited() and int(rat.mats.get(mat, 0)) <= 0:
				return "Need 1 %s" % mat
			return "%s  Place %s" % [key, mat]
		"gadgets":
			var it := current()
			if not has_entry(it):
				if not m.can_shop(rat):
					return "None left - buy more at your base"
				return "None left - buy more (%s)" % Inputs.key_name("workshop")
			if it == "teleporter" and m.tele_next(rat) == "":
				return "Both pads are out"
			if it == "zipline":
				return zip_hint()
			if it == "teleporter":
				var cell := _place_cell()
				var no := m.can_place_at(rat, cell, Blocks.TELE_IN_BLUE)
				if no != "":
					return no
				if Blocks.SOLID[m.world.get_cell(cell + Vector3i.DOWN)] == 0:
					return "A teleporter needs a floor to stand on"
			if pin.is_empty() and it == rat.equipped:
				# the hover ghost is red: say why now, not after the click
				var c := _place_candidate(true, false)
				if not c.is_empty():
					var why := gizmo_why(c)
					if why != "":
						return why
			return "%s  %s %s" % [key, trigger_verbs()[1], short_name(it)]
		"sandbox":
			return "%s  %s %s" % [key, Sandbox.verb(sandbox_pick), short_name(current())]
		"equipment":
			if current() == "wrench" and wrench_turns():
				var cell := Vector3i(aim["cell"])
				var whose := m.tape_team(cell)
				if whose >= 0 and whose != rat.team:
					return "That's the other team's gizmo"
				if m.world.layered_gate(cell) >= 0:
					return "It's inside a gate"
				if m.mapg.is_whole(cell) or m.mapg.neutral_cells.has(cell):   # (a joined player's game knows the neutral ones)
					return "It's bolted to the map"
				if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
					return "Too far"
				return "%s  Turn it a quarter" % key
	return ""


func zip_hint() -> String:
	## The Clothesline in hand: what the next click does (and why the far end
	## can't go where the crosshair is). ZiplineView draws the same answer.
	var key := Inputs.key_name("place")
	var start: Variant = m.zip.pending.get(rat.id)
	if start != null and Vector3i(aim["cell"]) == Vector3i(start["cell"]):
		return "%s  Put the line away" % key
	var why := zip_why()
	if why != "":
		return why
	return "%s  Pin the start" % key if start == null else "%s  Pin the far end" % key


func zip_why() -> String:
	## Why the next clothesline pin can't go where the crosshair is ("" when it
	## can): what ZiplineSystem.try_place would say.
	if m.world.get_cell(Vector3i(aim["cell"])) == Blocks.SETUP_WALL:
		return "The Setup wall comes down: pin it to something else"
	if Blocks.SOLID[m.world.get_cell(Vector3i(aim["cell"]))] == 0:
		return "A clothesline pin needs a solid block to stick in"
	var most := Config.ZIP_MAX_LINES_FREE if m.unlimited() else Config.ZIP_MAX_LINES
	if m.zip.lines_of(rat.id) >= most:
		return "You have %d clotheslines up: take one back first" % most
	var why := m.can_place_at(rat, _place_cell(), Blocks.ZIP_ANCHOR)
	var start: Variant = m.zip.pending.get(rat.id)
	if why == "" and start != null:
		why = ZiplineSystem.check(m.world, start["cell"], _place_cell())
	return why


func trigger_verbs() -> Array:
	## What the two triggers do with the hand as it is: [primary, secondary]
	## (LMB / RT, RMB / LT), shown above the bar.
	var it := current()
	match tool:
		Tool.CHISEL: return ["Carve", "Add"]
		Tool.PANTOGRAPH: return ["Mark corner", "Paste" if blueprint != null else "Paste (copy first)"]
		Tool.BRUSH: return ["Paint", "Sample"]
	match cat:
		"blocks": return ["Dig", "Paint" if painting() else "Place"]
		"gadgets": return ["Dig", "Throw" if it in ["impulse", "dynamite", "whiteout", "jam"] else "Deploy"]
		"abilities": return ["Use", "Use other"]
		"bonk": return ["Bonk", "-"]
		"sandbox": return ["Dig", Sandbox.verb(sandbox_pick)]
		"resources": return ["Dig", "Drop one" if it == "cheese" else "-"]
		"equipment":
			if it == "wrench":
				if wrench_turns():
					return ["Hit" if m.menagerie.live() else "Dig", "Turn gizmo"]
				return ["Hit", "Repair / upgrade"] if m.menagerie.live() else ["Dig", "Turn a gizmo"]
			if it == "pumpgun":
				return ["Pump", "Attach / detach"]
			return ["Dig", "Grab / throw" if it == "gloves" else "Use gear"]
	return ["Dig", "-"]


func _lmb_digs() -> bool:
	## Whether a held left button digs / bonks with this item (it does,
	## unless the item has its own left-hand action).
	var it := current()
	if tool != Tool.DIG:
		return false
	if cat == "abilities" or it == "pumpgun":
		return false
	if pin_hand():
		return _foe_ahead() or aims_gizmo()   # (left click pins a ghost; it still bonks a rat in your face, and hits a placed gizmo: yours come back)
	if it == "wrench":
		return not _machine_ahead(Config.MM_WRENCH_REACH + 0.4)
	return true


func _primary_press() -> void:
	## Left click (RT): the item's own left-hand action, if it has one (digging is held, below).
	var it := current()
	if pin_hand() and not _foe_ahead() and not aims_gizmo():
		_pin_press()
	elif tool == Tool.PANTOGRAPH:
		_pantograph_click()
	elif tool == Tool.BRUSH:
		_brush_paint()
	elif cat == "abilities" and it != "":
		_say(m.use_ability(rat, int(it.substr(8)) - 1, aim, forward()))
	elif it == "wrench" and m.menagerie.live() and _machine_ahead(Config.MM_WRENCH_REACH + 0.4):
		rat.play_action("attack", 0.3)    # (the swing shows at once, online too)
		_say(m.try_use_equipped(rat, aim, forward(), false, edge_dir))
	elif it == "pumpgun" and m.menagerie.live():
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
		# Grapple Gloves: press to grab a teammate (or a live hazard, or yank
		# loose cheese); with something held, hold to charge a throw
		if rat.hands_full():
			rat.grab_charge = 0.0
		elif rat.gear_cd > 0.0:
			_say("Grapple Gloves recharging (%.0f s)" % ceilf(rat.gear_cd))
		else:
			_say(m.grapple.try_grab(rat))
	elif rat.gear != "" and (rat.held_by >= 0 or rat.in_barrel >= 0 or rat.zip >= 0 or rat.clip_t > 0.0 or rat.printing > 0.0):
		_say("Can't do that right now")
	elif rat.gear == "glider":
		rat.gear_pressed = true   # (open <-> closed)
		var key := Inputs.key_name("gear")
		_tip("Paper Airplane CLOSED - you fall normally (%s opens it)" % key if rat.glider_open
			else "Paper Airplane OPEN - every fall is a glide (%s closes it)" % key,
			"Paper Airplane closed" if rat.glider_open else "Paper Airplane open")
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
		if rat.hands_full():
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


func usable(at: Dictionary) -> bool:
	## Does the interact key do something with this block? (one of your team's
	## siege machines, to operate it or climb into its barrel)
	if at.is_empty() or not Blocks.is_machine(int(at["id"])):
		return false
	var mc: Variant = m.siege.machines.get(Vector3i(at["cell"]))
	return mc != null and ((mc as SiegeSystem.Machine).team == rat.team or m.lobby)


func _interact() -> void:
	if rat.operating != -1:
		m.siege.release(rat)
		_say("You step away from the controls")
		return
	if rat.in_barrel != -1:
		_say(m.siege.climb_out(rat))
		return
	var cannon := barrel_target(aim)
	if cannon != null:
		# a teammate is at this cannon's controls: climb into the barrel instead
		var gunner := m.rat_by_id(cannon.operator)
		var why := m.siege.try_climb_in(rat, aim["cell"])
		if why == "":
			why = "In the barrel! Wait for %s to fire you  -  %s climbs out" % [
				gunner.display_name if gunner != null else "the gunner", Inputs.key_name("interact")]
		_say(why)
		return
	if rat.zip != -1:
		m.zip.dismount(rat)   # (riding a Clothesline: let go)
		return
	if (aim.is_empty() or not Blocks.is_machine(int(aim["id"]))) and m.zip.start_near(rat) != null:
		_say(m.zip.try_board(rat))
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
				_tip("At the controls: %s turns it, %s drives the blade, %s leaves" % [
					"Left stick" if Inputs.using_pad else "%s / %s" % [Inputs.key_name("move_left"), Inputs.key_name("move_right")],
					Inputs.key_name("dig"), Inputs.key_name("interact")], "At the controls")
			else:
				_tip("At the controls: %s aims, %s works it, %s leaves" % [
					"right stick" if Inputs.using_pad else "mouse", Inputs.key_name("dig"), Inputs.key_name("interact")], "At the controls")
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
				"gadgets", "sandbox":
					if not pin.is_empty() and pin_hand():
						var why := m.try_place_pinned(rat, pin["cell"], pin["facing"])
						_say(why)
						if why == "":
							clear_pin()
					else:
						_say(m.try_use_equipped(rat, aim, forward(), Input.is_action_pressed("descend"), edge_dir))
				"resources":
					if it == "cheese":
						_drop_one()
				"":
					_say("An empty slot - open your Pack (%s) to fill it" % Inputs.key_name("inventory"))
				"abilities":
					if it != "":
						_say(m.use_ability(rat, 1 if int(it.substr(8)) == 1 else 0, aim, forward()))   # (the other one)
				"equipment":
					if it == "wrench" or it == "pumpgun":
						if it == "wrench":
							rat.play_action("build" if wrench_turns() else "attack", 0.3)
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
			if corner_set:
				corner_set = false   # (half-way through marking a new copy: that, not a paste nobody sees coming)
				_say("Corner cleared")
			elif blueprint == null:
				_say("Copy something first: %s on two corners" % Inputs.key_name("dig"))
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
		if _saying:
			_said = true   # (a held button stops repeating after a refusal - "no dirt left" - instead of saying it again and again)


func _tip(text: String, short := "") -> void:
	## How-to notes (Settings > Quick tips): the full text with tips on,
	## `short` (or nothing) with them off. Feedback - "not enough scrap",
	## "recharging" - goes through _say and always shows.
	_say(text if bool(Config.get_value("quick_tips")) else short)


func _physics_process(delta: float) -> void:
	var pt := Prof.t()
	_physics_body(delta)
	Prof.lap("p.controller", pt)


func _physics_body(delta: float) -> void:
	if ui_open or m.over:
		rat.wish = Vector3.ZERO
		rat.jump_held = false
		rat.down_held = false
		rat.sprint_held = false
		return
	if spec.active():
		rat.wish = Vector3.ZERO   # (spectating: your rat stands still)
		rat.jump_held = false
		rat.down_held = false
		rat.sprint_held = false
		pad_sprint = false
		return
	_dig_buf = maxf(0.0, _dig_buf - delta)
	var firing := (Input.is_action_pressed("dig") or _dig_buf > 0.0) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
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
		if not firing:
			_fire_said = false
		else:
			var why := m.siege.fire(rat)
			if why != "" and why != "wait" and not _fire_said:
				_fire_said = true
				_say(why)
		return
	if rat.in_barrel != -1 or rat.printing > 0.0:
		rat.wish = Vector3.ZERO
		rat.jump_held = false
		rat.down_held = false
		rat.sprint_held = false
		pad_sprint = false
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if comms.wheel != "" and Inputs.pad_active:
		input = Vector2.ZERO   # (the left stick is picking a slice)
		_stick_spent = 0.4 if comms.wheel == "emote" else 0.0
	elif _stick_spent > 0.0:
		# (still tilted after picking an emote: that isn't walking off)
		if not Inputs.pad_active or input.length() <= Config.EMOTE_CANCEL_STICK:
			_stick_spent = 0.0
		else:
			input = Vector2.ZERO
			if rat.emote_t <= 0.0:
				_stick_spent -= delta
	_cancel_emote(input)
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := Vector3(cos(yaw), 0, -sin(yaw))
	rat.wish = f * -input.y + r * input.x
	rat.yaw = yaw
	rat.jump_held = Input.is_action_pressed("jump")
	rat.down_held = Input.is_action_pressed("descend")
	# sprint: Auto-Sprint (off by default; Settings) runs whenever you push forward with
	# empty paws; with it off, Caps Lock (L3 on a controller) toggles it,
	# until you stop moving or run out of stamina - or, with the Sprint key set to Hold,
	# Caps Lock sprints only while it's held down
	if pad_sprint and (input.length() < 0.2 or rat.winded):
		pad_sprint = false
	if auto_sprint():
		rat.sprint_held = input.y < -0.5 and rat.carried == 0
	else:
		rat.sprint_held = pad_sprint or (sprint_hold() and Input.is_action_pressed("sprint") and input.length() >= 0.2)
	_hold_repeat(delta)
	if not firing:
		return
	if _lmb_digs() and rat.dig_cd <= 0.0:
		_dig_buf = 0.0   # (the buffered tap is spent)
		_swing()
	elif tool == Tool.CHISEL and rat.chisel_cd <= 0.0 and not aim.is_empty():
		_say(m.try_chisel_remove(rat, aim["cell"], aim["micro"]))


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


# ---- hold to repeat: keep a button (or trigger) down and the item in hand keeps
# working at its own pace. Digging and chiselling already repeat (above); these
# are the click actions that now repeat too. Throwing, placing gizmos, gear,
# abilities and the pantograph stay one per click.
var _held := {"dig": 0.0, "place": 0.0}    # seconds each button has been held
var _next := {"dig": 0.0, "place": 0.0}    # when it next repeats (seconds held)
var _held_it := ""                         # what was in hand when place was pressed
var _said := false                         # a repeat said something (a refusal): stop until let go


func hold_repeat_kind(action: String) -> String:
	## What holding this button repeats with the item in hand ("" = nothing).
	var it := current()
	if action == "dig":
		if tool == Tool.DIG and it == "pumpgun" and m.menagerie.live():
			return "pump"
		if tool == Tool.DIG and it == "wrench" and m.menagerie.live() and not _lmb_digs():
			return "whack"
		return ""
	match tool:
		Tool.DIG:
			if cat == "blocks" or (cat == "sandbox" and Sandbox.repeats(sandbox_pick)):
				return "place"
			if cat == "gadgets" and it == "conveyor" and it == rat.equipped and pin.is_empty():
				return "belt"   # (hold and sweep the view along the floor: a belt line)
			if cat == "equipment" and it == "wrench" and m.menagerie.live() and not wrench_turns():
				return "fix"   # (not on a gizmo: one turn per click, held it would spin)
		Tool.CHISEL:
			return "chisel"
	return ""


func hold_repeat_every(kind: String) -> float:
	## Seconds between repeats: the tool's own cooldown (a hair over), so a
	## held button is never slower than clicking and never spams the server.
	match kind:
		"pump":
			return float(Config.MM_UP_PUMP_CD[rat.up("pump_speed")]) + 0.02
		"whack", "fix":
			return Config.MM_WRENCH_CD + 0.02
		"chisel":
			return 1.0 / Config.CHISEL_RATE
		"belt":
			return Config.HOLD_BELT_EVERY
	return Config.HOLD_PLACE_EVERY


func _hold_repeat(dt: float) -> void:
	var live := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Inputs.pad_active
	for action: String in ["dig", "place"]:
		if not live or not Input.is_action_pressed(action):
			_held[action] = 0.0
			if action == "dig":
				swings = 0
			if action == "place":
				_said = false
				_lay_dir = Vector3.ZERO
				_held_it = current()
			continue
		var kind := hold_repeat_kind(action)
		var was := float(_held[action])
		_held[action] = was + dt
		if was == 0.0:
			_next[action] = Config.HOLD_REPEAT_DELAY   # (the press itself acted; repeats start after a short hold)
			if action == "dig":
				_said = false
				swings = 0
			else:
				_laid.clear()
				_lay_dir = Vector3.ZERO
				if not aim.is_empty() and (kind == "belt" or kind == "place"):
					_laid[Vector3i(aim["cell"]) + Vector3i(aim["normal"])] = Time.get_ticks_msec()   # (the press laid this one)
					_lay_dir = edge_dir   # (and the line keeps its way)
			continue
		if action == "place" and current() != _held_it:
			continue   # (ran out, and the pocket moved on to the next thing: not without a new press)
		if kind == "" or _said or float(_held[action]) < float(_next[action]):
			continue
		_next[action] = float(_held[action]) + hold_repeat_every(kind)
		_saying = true
		if action == "dig":
			_primary_press()
		elif kind == "belt":
			_lay_belt()
		elif kind == "place" and cat == "blocks" and m.remote != null and not aim.is_empty():
			# (online the last block shows a moment later: not into the same cell again)
			var there := Vector3i(aim["cell"]) + Vector3i(aim["normal"])
			if Time.get_ticks_msec() - int(_laid.get(there, -9999)) > LAID_WAIT:
				_laid[there] = Time.get_ticks_msec()
				_secondary()
		else:
			_secondary()
		_saying = false


const LAID_WAIT := 500   # ms a block just sent isn't sent again (then it's tried afresh: it may have been refused)
var swings := 0        # swings since dig was pressed (0: the next one is a fresh press)
var _stick_spent := 0.0   # (pad) s the left stick, still tilted from picking an emote, doesn't walk
var _fire_said := false   # (one word a hold about a machine that won't fire)
var _saying := false   # (inside a repeat: a message stops the repeating)
var _laid: Dictionary = {}   # hold-to-lay: cells this hold already sent a belt to (online, the world shows it a moment later)


func _lay_belt() -> void:
	## Hold place with a Conveyor in hand: one more belt wherever the crosshair
	## is on open floor, all running the way the first one of this hold does
	## (_lay_dir: _update_tool_visuals keeps the bright edge on it), so
	## sweeping the view along the ground lays a line (each new belt joins the
	## one before it: Match.snap_conveyor). Belts already there, walls and
	## cells this hold has done are skipped without a word; running out stops it.
	if not has_entry("conveyor"):
		_say("Out of Conveyors")
		return
	var c := _place_candidate(true, false)
	if c.is_empty() or _laid.has(Vector3i(c["cell"])) or gizmo_why(c) != "":
		return
	_laid[Vector3i(c["cell"])] = Time.get_ticks_msec()
	_say(m.try_use_equipped(rat, aim, forward(), false, edge_dir))


func bell_ahead() -> bool:
	## Your base's Vault Alarm Bell is in reach, in front of you, and nearer
	## than the block you aim at: a bonk rings it (and the context card says so).
	if not m.bell_in_reach(rat):
		return false
	var tb := Match.bell_pos(rat.team) + Vector3(0, 0.3, 0) - rat.eye()
	if tb.normalized().dot(forward()) <= 0.55:
		return false
	return aim.is_empty() or tb.length() < rat.eye().distance_to(Vector3(aim["cell"] as Vector3i) + Vector3(0.5, 0.5, 0.5))


func map_ahead() -> Dictionary:
	## The map's lever or Gizmo Anchor in front of you, in reach and nearer
	## than the block you aim at (MapGizmos.target): a bonk pulls or rebuilds it.
	if not m.mapg.active():
		return {}
	var nearer := INF if aim.is_empty() else rat.eye().distance_to(Vector3(aim["cell"] as Vector3i) + Vector3(0.5, 0.5, 0.5)) + 0.4
	var mt := m.mapg.target(rat, forward(), nearer)
	if not mt.is_empty() and mt["kind"] == "anchor" and not aim.is_empty() and aim["cell"] == mt["cell"]:
		var there := m.world.get_cell(mt["cell"])
		if there != Blocks.AIR and there != int(mt["block"]):
			return {}   # (something else stands in its place, and that's what you aim at: dig it)
	return mt


func _swing() -> void:
	var fresh := swings == 0
	swings += 1
	# An enemy rat in front of us takes priority over terrain: bonk!
	var fwd := forward()
	var best: Rat = null
	var best_d := Config.BONK_RANGE
	for other in m.rats:
		if other == rat or (other.team == rat.team and not m.lobby):   # (in the playground everyone's fair game)
			continue
		var to := other.center() - rat.eye()
		var d := to.length()
		if d < best_d and to.normalized().dot(fwd) > 0.55 and m.in_view(rat, other):
			best_d = d
			best = other
	# ...or what looks like one: a Wind-up Decoy of theirs, closer still, goes off
	var decoy: WindupSystem.Walker = null
	for w in m.windup.walkers:
		if w.team == rat.team and not m.lobby:
			continue
		var to := w.body.center() - rat.eye()
		var d := to.length()
		if d < best_d and to.normalized().dot(fwd) > 0.55 and m.in_view(rat, w.body):
			best_d = d
			decoy = w
	# ...or a machine (Mechanical Menagerie): shoved back
	var machine: Automaton = null
	if m.menagerie.live():
		for a in m.menagerie.autos:
			var to := a.center() - rat.eye()
			var d := to.length() - a.body_r
			if d < best_d and to.normalized().dot(fwd) > 0.55 and m.in_view(rat, a):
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
	# ...or your own base's desk bell, in front of you and in reach
	if rat.bonk_cd <= 0.0 and bell_ahead():
		var why := m.ring_bell(rat)
		if why != "":
			notice.emit(why)
		return
	# ...or one of the map's levers or Gizmo Anchors
	if rat.bonk_cd <= 0.0:
		var mt := map_ahead()
		# (an anchor only on a fresh press: held, the button is digging)
		if not mt.is_empty() and (fresh or String(mt["kind"]) != "anchor"):
			var why := m.mapg.use(rat, int(mt["id"]))
			if why != "":
				notice.emit(why)
			return
	if not aim.is_empty():
		m.try_dig(rat, aim["cell"])
		_dug_cell = aim["cell"]
		_dug_ms = Time.get_ticks_msec()
	else:
		rat.dig_cd = rat.dig_interval()
		rat.play_action("dig", 0.25)


func _process(delta: float) -> void:
	var pt := Prof.t()   # (dev stutter hunt: tests/dev/stutter_hunt)
	_process_body(delta)
	Prof.lap("v.controller", pt)


func _process_body(delta: float) -> void:
	if rat == null:
		return
	if ui_open or m.over:
		comms.close()
	else:
		comms.step(delta)
		if comms.wheel == "":
			_stick_look(delta)
	_auto_t -= delta
	if _auto_t <= 0.0:
		_auto_t = 0.5
		_auto_fill()
		revalidate()   # (a class change, a respawn, a used-up off-bar entry)
	if current() != _applied:
		_apply()   # (an item ran out or came back: the hand follows what the pocket shows)
	if _l3_down >= 0.0 and Time.get_ticks_msec() / 1000.0 - _l3_down >= Config.INPUT_CHEESE_HOLD_S:
		_l3_down = -1.0   # L3 held: drop a cheese (and the release won't toggle sprint)
		if not ui_open and not m.over:
			_drop_one()
	if rat.grab_charge >= 0.0:
		# a Grapple Gloves throw charging while the gear is held
		if not rat.hands_full():
			rat.grab_charge = -1.0
		elif not Input.is_action_pressed(_gear_key if _gear_key != "" else "place") and not ui_open:
			var charge := rat.grab_charge   # (the release went to a menu or got lost: throw now)
			rat.grab_charge = -1.0
			_say(m.grapple.throw_held(rat, forward(), charge))
		else:
			rat.grab_charge = minf(1.0, rat.grab_charge + delta / Config.THROW_CHARGE_TIME)
	_auto_spectate()
	_spec_show(null)
	if spec.active():
		_spectate_camera(delta)
		return
	var fwd := forward()
	var pivot := rat.draw_pos() + Vector3(0, 0.72, 0)   # (between ticks: no judder above 60 Hz)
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
	if _punch > 0.0:
		_punch = maxf(0.0, _punch - delta)
		cam.position += cam.basis.z * 0.14 * minf(1.0, CamFeel.amount()) * (_punch / PUNCH_TIME)   # knocked back a hair, then straight back
	feel.step(delta)
	if _hitstop > 0.0 and CamFeel.amount() <= 0.0:
		_hitstop = 0.0   # (Camera shake 0% or Reduced motion: no freeze and snap either)
	if _hitstop > 0.0:
		_hitstop = maxf(0.0, _hitstop - delta)
		cam.position = _hitstop_at   # (the freeze comes first; the shake starts as it lets go)
	else:
		cam.position += cam.basis * feel.offset()
		cam.rotation.z = feel.roll()
	cam.fov = clampf(_fov + feel.fov_add(), 1.0, 170.0)
	var sprite := rat.sprite as Node3D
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
	# (the look starts level with the rat: in third person a ladder or team
	# wall behind it, which the camera sees through, isn't what you aim at)
	var from := cam.position + fwd * maxf(0.0, (eye - cam.position).dot(fwd))
	var in_cell := Vector3i(from.floor())
	if in_cell != Vector3i(eye.floor()) and Blocks.TARGETABLE[m.world.get_cell(in_cell)] == 1:
		from = cam.position   # (up against a wall: that spot is already inside it)
	var look := m.world.raycast_micro(from, fwd, 60.0)
	var point := from + fwd * 30.0
	if not look.is_empty():
		point = from + fwd * (float(look["dist"]) + 0.02)
	var dir := point - eye
	if dir.length() > 0.05:
		var hit := m.world.raycast_micro(eye, dir, Sandbox.reach(sandbox_pick) if tool == Tool.DIG and cat == "sandbox" else Config.DIG_REACH)
		if not hit.is_empty():
			aim = hit
			aim["point"] = eye + dir.normalized() * float(hit["dist"])


func _update_tool_visuals() -> void:
	tool_text = ""
	edge_dir = Vector3.ZERO
	RubeView.aim_preview = {}
	GizmoArcView.preview = {}
	GizmoArcView.hover = {}
	GizmoArcView.building = not ui_open and pin_hand()   # (the paths of the gizmos round you show while you build)
	_highlight.visible = false
	_select_box.visible = false
	_use_box.visible = false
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
	_check_pin()
	if tool == Tool.PANTOGRAPH:
		_update_pantograph()
	elif tool == Tool.BRUSH:
		tool_text = "Paintbrush (%s)  -  %s paint, %s pick up a colour, %s colours" % [Blocks.PALETTE_NAMES[selected_color],
			Inputs.key_name("dig"), Inputs.key_name("place"), Inputs.key_name("tool_config")]
	elif tool == Tool.CHISEL:
		if painting():
			tool_text = "Chisel  -  %s carve, %s add %s paint  (made from dirt, else stone)" % [
				Inputs.key_name("dig"), Inputs.key_name("place"), Blocks.PALETTE_NAMES[selected_color]]
		else:
			var mat := String(ClassDefs.MATS[selected_mat])
			tool_text = "Chisel  -  %s carve, %s add %s  (%.2f blocks of it spare)" % [Inputs.key_name("dig"), Inputs.key_name("place"), mat, float(m._micro_available(rat, mat)) / 343.0]
	if not pin.is_empty():
		tool_text = _pin_text()
	elif pin_hand():
		tool_text = "%s Pin ghost preview   %s Place" % [_k("dig"), _k("place")]
	if aim.is_empty():
		return
	if usable(aim):
		_use_box.visible = true
		_use_box.position = Vector3(Vector3i(aim["cell"])) + Vector3(0.5, 0.5, 0.5)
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
	if n.y > 0.5 and tool == Tool.DIG and cat == "gadgets" and _lay_dir != Vector3.ZERO and current() == "conveyor":
		# holding place with a Conveyor: the line keeps the way its first belt
		# runs (the bright edge shows it), wherever the crosshair sweeps
		var want := _lay_dir
		var best := -2.0
		for i in 4:
			var d: Vector3 = _highlight.transform.basis * [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN][i]
			if d.normalized().dot(want) > best:
				best = d.normalized().dot(want)
				strong = i
	for i in 4:
		_edges[i].material_override = _edge_strong if i == strong else _edge_weak
	var world_dir: Vector3 = _highlight.transform.basis * [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN][strong]
	edge_dir = world_dir.normalized() if absf(world_dir.normalized().y) < 0.5 else Vector3.ZERO
	if not pin.is_empty():
		return   # (the pinned ghost has the card and the chalk)
	_hover_ghost()
	_base_ghost()
	var held := tool == Tool.DIG and cat == "gadgets" and current() == rat.equipped   # (another pocket in hand: the last gizmo keeps quiet)
	if held and GizmoArcs.has_preview(rat.equipped):
		_preview_path()
	if held and rat.equipped == "conveyor" and edge_dir != Vector3.ZERO:
		tool_text = "Conveyor will run toward the bright edge   [%s]" % Inputs.key_name("place")
	elif held and rat.equipped == "aspring" and edge_dir != Vector3.ZERO:
		tool_text = "Angle Spring will launch toward the bright edge   [%s]" % Inputs.key_name("place")
	elif held and rat.equipped == "tape":
		var tt := m.tape_team(Vector3i(aim["cell"]))
		if m.reinforced.has(Vector3i(aim["cell"])):
			tool_text = "Already taped"
		elif tt == -2:
			tool_text = "Aim at a gizmo to tape it"
		elif tt >= 0 and tt != rat.team:
			tool_text = "That's the other team's gizmo"
		else:
			tool_text = "Tape it: enemies need %dx the hits   [%s]" % [int(Config.TAPE_ENEMY_MULT), Inputs.key_name("place")]
	elif held and RubeSystem.KINDS.has(rat.equipped):
		# a Desk Fan, Scissor Grabber or Sticky Hand: show what it would do from here
		var face := RubeSystem.facing(rat.equipped, aim, edge_dir, forward())
		RubeView.aim_preview = {"kind": rat.equipped, "cell": Vector3i(aim["cell"]) + Vector3i(aim["normal"]), "dir": Vector3i(face)}
		var way := "straight up" if face.y > 0.5 else ("out from the wall" if absf(n.y) < 0.5 else "toward the bright edge")
		match rat.equipped:
			"fan":
				tool_text = "Fan will blow %s%s   [%s]" % [way, "  (aim at the middle to blow up)" if n.y > 0.5 and face.y < 0.5 else "", Inputs.key_name("place")]
			"grabber":
				tool_text = "Grabber will reach %s and drop cheese behind it   [%s]" % [way, Inputs.key_name("place")]
			"catapult":
				tool_text = "Catapult will throw high toward the bright edge   [%s]" % Inputs.key_name("place")
			"longhand":
				tool_text = "Long Sticky Hand will set things down %s   [%s]" % [way, Inputs.key_name("place")]
			_:
				tool_text = "Sticky Hand will strike %s   [%s]" % [way, Inputs.key_name("place")]
	if pin_hand() and aims_gizmo():
		# (online a client only knows whose some gizmos are: then it can't say which)
		var whose := m.tape_team(Vector3i(aim["cell"]))
		var verb := "Take it back" if whose == rat.team else ("Hit this gizmo" if whose >= 0 else "Hit it (yours come back)")
		tool_text = "%s %s" % [_k("dig"), verb]
	elif pin_hand() and GizmoArcView.chain_home == rat.team and rat.team >= 0:
		tool_text += "   -   this line gets cheese home!"


func wrench_turns() -> bool:
	## The Tinker Wrench in hand, aimed at a gizmo that points a way: its
	## right click turns it a quarter (Match.turn_gizmo).
	return tool == Tool.DIG and current() == "wrench" and not aim.is_empty() \
		and Match.gizmo_way(m.world.get_cell(Vector3i(aim["cell"]))) != Vector3.ZERO


func aims_gizmo() -> bool:
	## The crosshair is on a placed gizmo (a spring, belt, launcher, arm, pin
	## or printer pad). With a moving gizmo in hand, left click hits it rather
	## than pinning a ghost: your own team's comes back to you in a hit or two.
	return not aim.is_empty() and Blocks.tapeable(m.world.get_cell(Vector3i(aim["cell"])))


func _preview_path() -> void:
	## The gizmo in hand, as Match.try_use_equipped would place it here: its
	## rainbow chalk path (GizmoArcView), drawn before you click.
	var c := _place_candidate()
	if not c.is_empty():
		GizmoArcView.preview = {"cell": c["cell"], "block": c["block"]}


static var _base_mesh: ArrayMesh


func _base_ghost() -> void:
	## The level editor's bases on the Sandbox Stamp: the whole base,
	## see-through, where a click would put it, and which way it opens.
	if tool != Tool.DIG or cat != "sandbox" or String(Sandbox.item(sandbox_pick).get("do", "")) != "base":
		return
	var team := int(Sandbox.item(sandbox_pick)["arg"])
	var at := LevelEditor.base_at(Vector3i(aim["cell"]) + Vector3i(aim["normal"]))
	var why := LevelEditor.base_why(team, at)
	if _base_mesh == null:
		_base_mesh = _make_base_mesh()
	_ghost_for = null
	_ghost.mesh = _base_mesh
	_ghost.visible = true
	_ghost.position = Vector3(at)
	_ghost_mat.albedo_color = Color(UiKit.TEAM_TAG[team], 0.4) if why == "" else Color(1.0, 0.3, 0.25, 0.4)
	tool_text = "It opens the way you look" if why == "" else why


static func _make_base_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := float(MapGenerator.BASE_SIZE)
	ChunkMesher._box(v, c, Vector3(0, 0.01, 0), Vector3(n, 0.08, n), Color.WHITE)
	for x: float in [0.0, n - 1.0]:
		for z: float in [0.0, n - 1.0]:
			ChunkMesher._box(v, c, Vector3(x, 0.08, z), Vector3(x + 1.0, 4.0, z + 1.0), Color.WHITE)
	for z: float in [0.0, n - 1.0]:
		ChunkMesher._box(v, c, Vector3(0, 4, z), Vector3(n, 5, z + 1.0), Color.WHITE)
		ChunkMesher._box(v, c, Vector3(z, 4, 1), Vector3(z + 1.0, 5, n - 1.0), Color.WHITE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _hover_ghost() -> void:
	## The gizmo in hand, see-through, in the cell a right click would fill
	## and turned the way it would face: swing the crosshair round the edges
	## of a block and it turns with the bright edge. Red when it can't go there.
	if tool != Tool.DIG or cat != "gadgets" or current() != rat.equipped:
		return
	var c := _place_candidate(true, false)
	if c.is_empty():
		return
	var g := rat.equipped
	var cell: Vector3i = c["cell"]
	var block := int(c["block"])
	var into := bool(c.get("into_gate", false))
	var ok := gizmo_why(c) == ""
	var lift := 1.0 - Blocks.BELT_H - 0.05 if into and g == "conveyor" else 0.0
	# (a siege machine faces the way you look when you build it; a bulldozer a grid side: SiegeSystem)
	var face := snappedf(yaw, PI / 2.0) if block == Blocks.DOZER else yaw
	GizmoArcView.hover = {"cell": cell, "block": block, "ok": ok, "lift": lift, "yaw": face}


func gizmo_why(c: Dictionary) -> String:
	## Why the gizmo in hand can't be built at this candidate (_place_candidate),
	## in the words the server would use, or "" when it can. The hover ghost is
	## red exactly when this says something, and the context card says it.
	var g := rat.equipped
	var cell: Vector3i = c["cell"]
	var block := int(c["block"])
	var into := bool(c.get("into_gate", false))
	var why := m.can_place_at(rat, cell, block, 14.0 if c.has("stack") else -1.0, into)
	if why != "":
		return why
	var below := Blocks.SOLID[m.world.get_cell(cell + Vector3i.DOWN)]
	if block == Blocks.HIGHWAY and below == 0:
		return "A highway needs a floor to lie on"
	if (g == "elbow" or g == "pinwheel") and below == 0:
		return "%s needs a floor to lie on" % ClassDefs.GADGET_NAME[g]
	if g in ["trap", "sticky", "squeaker"] and m.road_under(cell):
		return "Traps don't work over a road: put it beside"
	if Blocks.is_paperweight(block) and Blocks.SOLID[m.world.get_cell(cell + Vector3i.UP)] == 0:
		return "A paperweight hangs from a ceiling: aim at the underside of a block"
	if RubeSystem.KINDS.has(g) and g != "fan":
		# a grabber with nowhere to drop, a sticky hand under a ceiling: it would catch nothing
		var dir := Vector3i(Vector3(c["facing"]))
		if g == "grabber" and RubeSystem.drop_cell(m.world, cell, dir) == RubeSystem.NONE:
			return "No room behind it to drop cheese"
		if g == "stickyhand" and RubeSystem.walled(m.world, cell + Vector3i.UP):
			return "A ceiling right above: it would catch nothing"
	return ""


func _open_cell(cell: Vector3i, dry: bool) -> bool:
	## Room for a gizmo: air, and (not pinned) water or lava, which it replaces.
	var id := m.world.get_cell(cell)
	return id == Blocks.AIR or (not dry and (id == Blocks.WATER or id == Blocks.LAVA))


func _place_candidate(gate_ok := true, movers_only := true) -> Dictionary:
	## Where and which way the gizmo in hand would go at the aim, as
	## Match.try_use_equipped would place it: {"cell", "facing", "block"}, or
	## {} when it can't go there. `movers_only`: just the gizmos with a chalk
	## path (the pinned ghost); off, any gizmo that is built as a block.
	if aim.is_empty():
		return {}
	var g := rat.equipped
	var aimed := Vector3i(aim["cell"])
	var normal := Vector3i(aim["normal"])
	var aimed_id := m.world.get_cell(aimed)
	var cell := aimed + normal
	var into_gate := false
	if not movers_only and g == "ladder" and aimed_id == Blocks.LADDER:
		# aimed at a ladder: it joins that stack, above its top or below its foot
		var up := normal.y >= 0
		if aim.has("point"):
			up = float(Vector3(aim["point"]).y) - float(aimed.y) >= 0.5
		var step := Vector3i(0, 1 if up else -1, 0)
		cell = aimed
		var guard := 0
		while m.world.get_cell(cell) == Blocks.LADDER and guard < VoxelWorld.SY:
			cell += step
			guard += 1
		if not VoxelWorld.in_bounds(cell) or not _open_cell(cell, movers_only):
			return {}
		return {"cell": cell, "facing": Vector3.ZERO, "block": Blocks.LADDER, "stack": true}
	if Blocks.is_gate(aimed_id) and Blocks.gate_team(aimed_id) == rat.team and ClassDefs.GATE_GADGETS.has(g) \
			and not (g == "highway" and normal.y == 1):
		if not gate_ok:
			return {}
		cell = aimed   # (it goes inside your own gate)
		into_gate = true
	elif not _open_cell(cell, movers_only) or (Match.STRIPS.has(g) and Blocks.is_strip(aimed_id) and normal.y == 1):
		return {}
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	if absf(edge_dir.x) + absf(edge_dir.z) > 0.5:
		facing = Vector3(edge_dir.x, 0, edge_dir.z)
	if RubeSystem.KINDS.has(g):
		facing = RubeSystem.facing(g, aim, edge_dir, forward())
	elif g == "conveyor":
		facing = m.snap_conveyor(cell, facing)
	facing = _axis(facing)
	var block := ClassDefs.gadget_block(g, rat.team, facing)
	if movers_only and not GizmoArcs.is_mover(block):
		return {}
	if block == Blocks.AIR or block == Blocks.ZIP_ANCHOR:
		return {}   # (thrown, set down or strung: nothing is built as a block here)
	return {"cell": cell, "facing": facing, "block": block, "into_gate": into_gate}


static func _axis(v: Vector3) -> Vector3:
	## The nearest of the six axis directions (a facing is always one).
	if v.y > 0.5 and absf(v.y) >= absf(v.x) and absf(v.y) >= absf(v.z):
		return Vector3.UP
	if absf(v.x) >= absf(v.z):
		return Vector3(1 if v.x >= 0.0 else -1, 0, 0)
	return Vector3(0, 0, 1 if v.z >= 0.0 else -1)


# ---- pinned ghost previews: left click pins a see-through gizmo where it
# would go, you walk round to watch its looping ghost run, right click builds
# it there. Client-side only: nothing reaches the server until the build.

func pin_hand() -> bool:
	## A mover gizmo in hand (the ones with a chalk path): left click pins.
	return tool == Tool.DIG and cat == "gadgets" and GizmoArcs.has_preview(current()) and current() == rat.equipped


func pin_turnable() -> bool:
	## C / Y turns the pinned ghost (gizmos whose way matters).
	return not pin.is_empty() and pin_hand() and not (String(pin["gadget"]) in ["spring", "wallspring"])


func clear_pin() -> void:
	pin = {}


func _foe_ahead() -> bool:
	## An enemy rat (or a machine) close in front: left click bonks it, not pins.
	var fwd := forward()
	for other in m.rats:
		if other == rat or (other.team == rat.team and not m.lobby):
			continue
		var to := other.center() - rat.eye()
		if to.length() < Config.BONK_RANGE and to.normalized().dot(fwd) > 0.55 and m.in_view(rat, other):
			return true
	return m.menagerie.live() and _machine_ahead(Config.BONK_RANGE)


func _pin_press() -> void:
	var c := _place_candidate(false)
	if not pin.is_empty() and (c.is_empty() or Vector3i(c["cell"]) == Vector3i(pin["cell"]) or _aims_at_pin()):
		clear_pin()   # (clicking the pinned ghost, or the sky, unpins it)
		Sfx.play("tick", -6.0, 0.8)
		return
	if c.is_empty():
		_say("Aim at an open face to pin a ghost")
		return
	var snap := GizmoArcs.snap_to_landing(m, Vector3(aim.get("point", Vector3(Vector3i(aim["cell"])) + Vector3(0.5, 1, 0.5))),
		Config.GHOST_SNAP, rat.team)
	var incoming := PackedVector3Array()
	if not snap.is_empty() and m.world.get_cell(snap["cell"]) == Blocks.AIR:
		c["cell"] = snap["cell"]
		var way: Vector3 = snap["dir"]
		if pin_turns(rat.equipped) and absf(way.x) + absf(way.z) > 0.1:
			c["facing"] = _axis(Vector3(way.x, 0, way.z))
			if rat.equipped == "conveyor":
				c["facing"] = m.snap_conveyor(c["cell"], c["facing"])
		c["block"] = ClassDefs.gadget_block(rat.equipped, rat.team, c["facing"])
		incoming = snap["incoming"]
	pin = {"gadget": rat.equipped, "cell": Vector3i(c["cell"]), "facing": Vector3(c["facing"]),
		"block": int(c["block"]), "incoming": incoming}
	Sfx.play("tick", -4.0)


static func pin_turns(g: String) -> bool:
	return not (g in ["spring", "wallspring"])


func _aims_at_pin() -> bool:
	## Does the crosshair ray pass through the pinned ghost's cell (it is air,
	## so the aim ray goes straight through it)?
	var box := AABB(Vector3(Vector3i(pin["cell"])), Vector3.ONE)
	var eye := rat.eye()
	var far := eye + forward() * (Config.DIG_REACH + 2.0)
	return box.intersects_segment(eye, far) != null   # (the hit point, or null: not a bool)


func turn_pin() -> void:
	## A quarter turn (clockwise from above); a fan pointing up tips over.
	var f: Vector3 = pin["facing"]
	f = Vector3(-f.z, 0, f.x) if absf(f.y) < 0.5 else Vector3(1, 0, 0)
	if pin["gadget"] == "conveyor":
		f = m.snap_conveyor(pin["cell"], f)
	pin["facing"] = f
	pin["block"] = ClassDefs.gadget_block(pin["gadget"], rat.team, f)
	Sfx.play("tick", -4.0)


func _check_pin() -> void:
	## Every frame: drop a pin that can't stand any more (another item in
	## hand, its cell filled, walked far off), else hand it to the chalk view.
	if pin.is_empty():
		return
	var c: Vector3i = pin["cell"]
	if not pin_hand() or current() != String(pin["gadget"]) or m.world.get_cell(c) != Blocks.AIR \
			or rat.eye().distance_to(Vector3(c) + Vector3(0.5, 0.5, 0.5)) > Config.GHOST_KEEP:
		clear_pin()
		return
	GizmoArcView.preview = {"cell": c, "block": int(pin["block"]), "pinned": true, "incoming": pin["incoming"]}


func _pin_text() -> String:
	var far := rat.eye().distance_to(Vector3(Vector3i(pin["cell"])) + Vector3(0.5, 0.5, 0.5)) > Config.GHOST_PIN_REACH
	var based := m.base_guarded(Vector3i(pin["cell"]), 0.0 if Blocks.is_strip(int(pin["block"])) else 0.5)
	var s := "%s %s   %s Move / unpin" % [_k("place"), "Too far: walk closer" if far else ("Bases are protected" if based else "Confirm & place ghost"), _k("dig")]
	if pin_turnable():
		s += "   %s Rotate" % _k("tool_config")
	if GizmoArcView.chain_home == rat.team and rat.team >= 0:
		s += "   -   this line gets cheese home!"
	return s


static func _k(action: String) -> String:
	return "[%s]" % Inputs.key_name(action)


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
		tool_text = "Pantograph  -  %s on the first corner of what you want to copy" % Inputs.key_name("dig")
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
					if mask[mx + Blocks.MICRO * (mz + Blocks.MICRO * my)] != 0:
						var mn := o + Vector3(mx, my, mz) * s
						ChunkMesher._box(v, c, mn, mn + Vector3.ONE * s, Color.WHITE)
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
