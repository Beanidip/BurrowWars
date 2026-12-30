class_name Sandbox
## Free Build's Sandbox: the things a rat can't normally add to a map.
## Menagerie machines and their nests, terrain and hazard blocks, loose
## cheese and scrap, a cat's paw or a meteor on demand, the carved props,
## and the Menagerie's two tools.
##
## One list (items()) drives all of it: the Workshop's Sandbox tab, the
## Sandbox Stamp in the Tools pocket (PlayerController.sandbox_pick), and
## what the server does with a click (use()). An item is a Workshop item
## like any other ({"id", "name", "kind": "sandbox", "qty", "cost", "desc"})
## plus "do" (base, spawn, mob, block, pickup, event, prop, give, clear), "arg" and
## "verb" (the word on the trigger card).
##
## Only in Free Build (MenagerieSystem.sandbox): everywhere else use() and
## take() refuse, but for the host's debug menu (DebugTools.spawn). Tunables: Config.SANDBOX_*.

const PREFIX := "sb_"
const HAND := "sandbox"            # the Sandbox Stamp: the hand item that puts the picked entry down
const CATEGORY := "sandbox"

const BLOCKS := [                  # key, block, name, what it is
	["grass", Blocks.GRASS, "Grass", "Turf, as the surface of a map is made of."],
	["brick", Blocks.BRICK, "Brick", "Tough masonry, as arenas are built of."],
	["wood", Blocks.WOOD, "Wood", "Timber, as huts and furniture are built of."],
	["leaves", Blocks.LEAVES, "Leaves", "Soft foliage."],
	["bedrock", Blocks.BEDROCK, "Bedrock", "Nothing digs or blasts through it."],
	["scrapore", Blocks.SCRAP, "Scrap Vein", "Dig it for scrap."],
	["cheeseore", Blocks.CHEESE, "Cheese Block", "Dig it for a cheese."],
	["glow", Blocks.GLOW, "Glow Crystal", "A white crystal that lights a cave: dye it with the Colour Brush."],
	["shroomcap", Blocks.SHROOM_CAP, "Mushroom Cap", "The top of a giant mushroom."],
	["shroomstem", Blocks.SHROOM_STEM, "Mushroom Stem", "The stalk of a giant mushroom."],
	["water", Blocks.WATER, "Water", "A source block: it spreads and flows downhill."],
	["lava", Blocks.LAVA, "Lava", "A source block: it spreads, and burns."],
	["redblock", Blocks.TEAM_RED, "Red Team Block", "The other team's wall: solid for Red, thin air for Blue."],
	["redgate", Blocks.GATE_RED, "Red Team Gate", "The other team's gate: shut to you."],
	["nest", Blocks.SPAWNER, "Machine Nest", "Sends a Menagerie machine every %d seconds until it is dug out." % int(Config.SANDBOX_NEST_EVERY)],
]
const MOB_COLOR := {               # (the icons only: MenagerieView draws the machines)
	"hound": Color(0.62, 0.45, 0.3), "pouncer": Color(0.78, 0.6, 0.25), "cheese_fox": Color(0.9, 0.5, 0.2),
	"clamper": Color(0.2, 0.2, 0.24), "inkling": Color(0.38, 0.25, 0.6), "staplejaw": Color(0.75, 0.2, 0.2),
	"rhino": Color(0.45, 0.5, 0.58), "clock_rat": Color(0.72, 0.6, 0.3), "iron_tom": Color(0.35, 0.38, 0.45),
	"shredder": Color(0.25, 0.3, 0.3),
}
const ROLE_TEXT := {"hunter": "It hunts rats.", "thief": "It goes for cheese.", "disruptor": "It inks sentries and slows rats.",
	"breaker": "It breaks through what you build."}

static var _items: Array = []
static var _by_id: Dictionary = {}
static var _icons: Dictionary = {}


static func is_entry(id: String) -> bool:
	return id.begins_with(PREFIX)


static func items() -> Array:
	if _items.is_empty():
		_build()
	return _items


static func item(id: String) -> Dictionary:
	if _items.is_empty():
		_build()
	return _by_id.get(id, {})


static func verb(id: String) -> String:
	return String(item(id).get("verb", "Place"))


static func repeats(id: String) -> bool:
	## Whether holding the button keeps putting it down (blocks only).
	return String(item(id).get("do", "")) == "block"


static func reach(id: String) -> float:
	## How far off it can be put down: a base or a spawn point from a good way away.
	return Config.EDITOR_REACH if String(item(id).get("do", "")) in ["base", "spawn"] else Config.DIG_REACH


static func _add(id: String, name: String, act: String, arg: Variant, verb_word: String, desc: String) -> void:
	var it := {"id": PREFIX + id, "name": name, "kind": "sandbox", "qty": 1, "cost": 0, "desc": desc, "do": act, "arg": arg, "verb": verb_word}
	_items.append(it)
	_by_id[PREFIX + id] = it


static func _build() -> void:
	_items = []
	_by_id = {}
	for t in 2:   # (the level editor's pieces: LevelEditor)
		var who: String = Match.TEAM_NAMES[t]
		_add("base_" + who.to_lower(), who + " Base", "base", t, "Place",
			"%s's base, on the %s half of the map. {place} moves it here, its way out the way you look. On a map without bases, the other team's appears opposite." % [who, "west" if t == 0 else "east"])
		_add("spawn_" + who.to_lower(), who + " Spawn", "spawn", t, "Place",
			"Where %s's rats start and come back to, facing the way you look. {place} on it again takes it away. Without any, they start in their base." % who)
	for kind: String in MenagerieSystem.ROSTER:
		var def: Dictionary = MenagerieSystem.ROSTER[kind]
		var boss := bool(def.get("boss", false))
		var n := int(def.get("group", 1))
		_add("mob_" + kind, String(def["name"]) + (" x%d" % n if n > 1 else ""), "mob", kind, "Spawn",
			"%s %s {place} sets %s down where you aim. Fight it with the Tinker Wrench and the Pump Gun (both here), sentries, traps and blasts." % [
				"A Menagerie boss." if boss else "A Menagerie machine.", String(ROLE_TEXT.get(String(def["role"]), "")), "them" if n > 1 else "it"])
	_add("clear", "Clear Machines", "clear", "", "Clear", "Puts every machine away at once. {place} anywhere.")
	_add("tool_wrench", "Tinker Wrench", "give", "wrench", "Take", "The Tinker Wrench, in your Tools pocket: right click turns a gizmo; in the Menagerie it whacks machines and repairs and upgrades sentries.")
	_add("tool_pumpgun", "Pump Gun", "give", "pumpgun", "Take", "The Menagerie's Pump Gun, in your Tools pocket: pump a machine up until it bursts.")
	for b: Array in BLOCKS:
		_add("block_" + String(b[0]), String(b[2]), "block", int(b[1]), "Place", "%s {place} places one; hold it to keep placing." % String(b[3]))
	_add("drop_cheese", "Loose Cheese", "pickup", "cheese", "Drop", "A cheese on the ground, to carry or to send down a contraption. {place} drops one where you aim.")
	_add("drop_scrap", "Scrap Pile", "pickup", "scrap", "Drop", "%d scrap on the ground. {place} drops a pile where you aim." % Config.SANDBOX_SCRAP)
	_add("drop_moon", "Moon Cheese", "pickup", MoonCheese.SIDE, "Drop", "The hot cheese no paw can pick up: only gizmos move it. {place} drops one where you aim (it never fades here).")
	_add("drop_bigmoon", "Celestial Moon Cheese", "pickup", MoonCheese.BIG, "Drop", "The big centre Moon Cheese, worth two. {place} drops one where you aim.")
	_add("event_cat", "Cat's Paw", "event", "cat", "Call", "A cat's paw comes down where you aim, as in a Cat Attack. Stand clear.")
	_add("event_meteor", "Meteor", "event", "meteor", "Call", "A meteor strikes where you aim, as in a Meteor Shower: it leaves a crater.")
	for id: String in MicroProps.LIST.keys() + PackProps.ids():
		_add("prop_" + id, MicroProps.title(id), "prop", id, "Stamp",
			"A carved prop, %s blocks. {place} stamps it down in front of you, facing you; the Pantograph can copy it." % _size_text(MicroProps.size_of(id, 0)))


static func _size_text(s: Vector3i) -> String:
	return "%dx%dx%d" % [s.x, s.y, s.z]


# ---------------------------------------------------------------- the server's side

static func take(m: Match, rat: Rat, id: String) -> String:
	## (authority) A Sandbox item "bought" at the Workshop: the two tools go
	## in the pocket; anything else is simply what the Stamp now holds.
	if not m.menagerie.sandbox:
		return "The Sandbox is only open in Free Build"
	var it := item(id)
	if it.is_empty():
		return "Unknown item"
	if String(it["do"]) == "give":
		rat.gadgets[String(it["arg"])] = 1
	else:
		rat.equipped = id
	return ""


static func use(m: Match, rat: Rat, id: String, aim: Dictionary, look: Vector3, far := -1.0) -> String:
	## (authority) A click with the Sandbox Stamp: "" when done, else why not.
	## `far`: how far off it may go down (-1: the item's own reach()).
	if far < 0.0:
		far = reach(id) + 2.5
	if not m.menagerie.sandbox and not DebugTools.can(m, rat):
		return "The Sandbox is only open in Free Build"
	var it := item(id)
	if it.is_empty():
		return "Unknown item"
	if m.over:
		return "Match is over"
	var act := String(it["do"])
	if act == "clear":
		var n := m.menagerie.clear_machines()
		return "No machines to put away" if n == 0 else ""
	if act == "give":
		return take(m, rat, id)
	if aim.is_empty():
		return "Aim at a surface"
	var aimed := Vector3i(aim["cell"])
	var cell := aimed + Vector3i(aim["normal"])
	if not VoxelWorld.in_bounds(cell) or cell.y < 1:
		return "Out of bounds"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > far:
		return "Too far"
	match act:
		"base":
			return LevelEditor.place_base(m, int(it["arg"]), LevelEditor.base_at(cell), look)
		"spawn":
			return LevelEditor.place_spawn(m, int(it["arg"]), cell, look)
		"mob":
			return _mob(m, String(it["arg"]), cell)
		"block":
			var block := int(it["arg"])
			var why := m.can_place_at(rat, cell, block, far)
			if why != "":
				return why
			m.world.set_block(cell, block)
			rat.play_action("build", 0.3)
			m.fx.emit("place", Vector3(cell), block)
		"pickup":
			return _pickup(m, String(it["arg"]), cell)
		"event":
			var at := Vector3(cell.x + 0.5, cell.y, cell.z + 0.5)
			if String(it["arg"]) == "cat":
				if m.cats.list.size() >= 4:
					return "The cat is busy"
				m.cats.swipe(at)
			else:
				if m.meteors.list.size() >= 4:
					return "The sky is busy"
				m.meteors.launch(at)
		"prop":
			return _prop(m, rat, String(it["arg"]), cell, look)
	return ""


static func _mob(m: Match, kind: String, cell: Vector3i) -> String:
	if not m.menagerie.live():
		return "Machines only run in the Menagerie and in Free Build"
	if Blocks.SOLID[m.world.get_cell(cell)] != 0:
		return "No room there"
	var n := int(MenagerieSystem.ROSTER[kind].get("group", 1))
	for i in n:
		var feet := Vector3(cell.x + 0.5 + 0.25 * (i - (n - 1) * 0.5), cell.y, cell.z + 0.5)
		if m.menagerie.spawn_at(kind, feet) == null:
			return "That's the Sandbox's limit: %d machines at once (Clear Machines puts them away)" % Config.SANDBOX_MAX_MOBS if i == 0 else ""
	return ""


static func _pickup(m: Match, kind: String, cell: Vector3i) -> String:
	if Blocks.SOLID[m.world.get_cell(cell)] != 0:
		return "No room there"
	if m.pickups.size() >= Config.SANDBOX_MAX_PICKUPS:
		return "Enough lying about already - pick some up first"
	var p := m.spawn_pickup(kind, Vector3(cell.x + 0.5, cell.y + 0.4, cell.z + 0.5), Vector3(0, 2.0, 0))
	if kind == "scrap":
		p.mats = {"scrap": Config.SANDBOX_SCRAP}
	elif MoonCheese.is_moon(kind):
		p.moon_idle = -1.0   # (never fades: it is here to be played with)
	m.fx.emit("place", Vector3(cell), Blocks.CHEESE if kind != "scrap" else Blocks.SCRAP)
	return ""


static func prop_origin(id: String, cell: Vector3i, rot: int) -> Vector3i:
	## The prop's lowest corner when it is stamped at `cell`: its footprint centred there.
	var size := MicroProps.size_of(id, rot)
	return cell - Vector3i((size.x - 1) / 2, 0, (size.z - 1) / 2)


static func prop_rot(look: Vector3) -> int:
	## Quarter turns, so the prop faces the rat stamping it.
	return posmod(roundi(atan2(-look.x, -look.z) / (PI * 0.5)), 4)


static func _prop(m: Match, rat: Rat, id: String, cell: Vector3i, look: Vector3) -> String:
	if not MicroProps.has(id):
		return "Unknown prop"
	var rot := prop_rot(look)
	var origin := prop_origin(id, cell, rot)
	var cs := MicroProps.cells(id, rot)
	for off: Vector3i in cs:
		var c := origin + off
		if not VoxelWorld.in_bounds(c) or c.y < 1:
			return "No room there: it would stick out of the map"
		if m.base_guarded(c, 0.5):
			return "Bases are protected"
		for r in m.rats:
			if r.overlaps_cell(c):
				return "A rat is in the way"
	for off: Vector3i in cs:
		var c := origin + off
		var e: Array = cs[off]
		if e[1] == null:
			m.world.set_block(c, int(e[0]))
		else:
			m.world.set_mask(c, int(e[0]), e[1])
	rat.play_action("build", 0.4)
	m.fx.emit("place", Vector3(cell), Blocks.STONE)
	return ""


# ---------------------------------------------------------------- icons (drawn once, 16x16)

static func icon(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var t: Texture2D = null
	var it := item(id)
	if id == HAND or id == CATEGORY:
		t = _tex(_stamp_icon())
	elif not it.is_empty():
		match String(it["do"]):
			"mob": t = _tex(_mob_icon(MOB_COLOR.get(String(it["arg"]), Color(0.5, 0.5, 0.55)), bool(MenagerieSystem.ROSTER[it["arg"]].get("boss", false))))
			"block": t = _tex(_block_icon(int(it["arg"])))
			"base": t = _tex(_base_icon(UiKit.TEAM_TAG[int(it["arg"])]))
			"spawn": t = _tex(_flag_icon(UiKit.TEAM_TAG[int(it["arg"])]))
			"give": t = Icons.tex(String(it["arg"]))
			"clear": t = _tex(_clear_icon())
			"prop": t = Icons.tex("chisel")
			"pickup":
				match String(it["arg"]):
					"cheese": t = Icons.tex("cheese")
					"scrap": t = Icons.tex("scrap")
					_: t = _tex(_moon_icon(String(it["arg"]) == MoonCheese.BIG))
			"event": t = _tex(_paw_icon() if String(it["arg"]) == "cat" else _meteor_icon())
	_icons[id] = t
	return t


static func _tex(img: Image) -> Texture2D:
	return ImageTexture.create_from_image(img)


static func _blank() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


static func _disc(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	for y in 16:
		for x in 16:
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, col)


static func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1, 15) + 1):
		for x in range(maxi(x0, 0), mini(x1, 15) + 1):
			img.set_pixel(x, y, col)


static func _block_icon(block: int) -> Image:
	## A little cube face in the block's own colour: lit top-left, shaded bottom-right.
	var img := _blank()
	var col: Color = Blocks.COLOR[block]
	col.a = 1.0
	var ink := col.darkened(0.55)
	_rect(img, 2, 2, 13, 13, ink)
	_rect(img, 3, 3, 12, 12, col)
	_rect(img, 3, 3, 12, 3, col.lightened(0.3))
	_rect(img, 3, 3, 3, 12, col.lightened(0.18))
	_rect(img, 3, 12, 12, 12, col.darkened(0.25))
	_rect(img, 12, 3, 12, 12, col.darkened(0.18))
	match block:
		Blocks.SPAWNER:
			_disc(img, 8, 8.5, 2.6, 2.6, Color(0.1, 0.08, 0.12))
			_rect(img, 7, 7, 7, 7, Color(1.0, 0.45, 0.2))
			_rect(img, 9, 7, 9, 7, Color(1.0, 0.45, 0.2))
		Blocks.SCRAP, Blocks.CHEESE, Blocks.BRICK:
			for p: Vector2i in [Vector2i(5, 6), Vector2i(9, 5), Vector2i(7, 9), Vector2i(10, 10)]:
				_rect(img, p.x, p.y, p.x + 1, p.y, col.lightened(0.45) if block == Blocks.SCRAP else col.darkened(0.3))
		Blocks.GATE_RED:
			for x: int in [5, 8, 11]:
				_rect(img, x, 3, x, 12, ink)
	return img


static func _mob_icon(col: Color, boss: bool) -> Image:
	## A wind-up critter: body, legs, two lit eyes, a brass key on its back.
	var img := _blank()
	var ink := col.darkened(0.6)
	var brass := Color(0.86, 0.68, 0.25)
	var r := 5.6 if boss else 4.6
	_rect(img, 7, 1, 8, 4, brass)                      # the key's stem...
	_rect(img, 5, 1, 10, 2, brass)                     # ...and its bow
	_disc(img, 8, 9.5, r + 1.0, r * 0.82 + 1.0, ink)
	_disc(img, 8, 9.5, r, r * 0.82, col)
	_disc(img, 8, 8.2, r * 0.7, r * 0.35, col.lightened(0.2))
	for x: int in [4, 6, 9, 11]:
		_rect(img, x, 13, x, 15, ink)                  # legs
	var eye := Color(1.0, 0.35, 0.15) if boss else Color(1.0, 0.75, 0.25)
	_rect(img, 5, 9, 6, 10, eye)
	_rect(img, 9, 9, 10, 10, eye)
	return img


static func _moon_icon(big: bool) -> Image:
	var img := _blank()
	var r := 6.5 if big else 5.0
	_disc(img, 8, 8, r + 1.0, r + 1.0, Color(0.55, 0.36, 0.08))
	_disc(img, 8, 8, r, r, Color(1.0, 0.8, 0.3))
	_disc(img, 6.5, 6.5, 1.3, 1.3, Color(0.85, 0.6, 0.15))
	_disc(img, 10, 9.5, 1.6, 1.6, Color(0.85, 0.6, 0.15))
	_disc(img, 7, 10.5, 0.9, 0.9, Color(0.85, 0.6, 0.15))
	if big:
		_rect(img, 1, 2, 1, 2, Color(1, 1, 0.8))
		_rect(img, 14, 3, 14, 3, Color(1, 1, 0.8))
		_rect(img, 13, 13, 13, 13, Color(1, 1, 0.8))
	return img


static func _paw_icon() -> Image:
	var img := _blank()
	var fur := Color(0.9, 0.62, 0.35)
	var pad := Color(0.95, 0.55, 0.6)
	_disc(img, 8, 10.5, 5.2, 4.6, fur.darkened(0.5))
	_disc(img, 8, 10.5, 4.3, 3.8, fur)
	_disc(img, 8, 11, 2.4, 2.0, pad)
	for x: float in [3.5, 6.5, 9.5, 12.5]:
		_disc(img, x, 4.5 if x > 4.0 and x < 12.0 else 6.0, 1.9, 2.2, fur.darkened(0.5))
		_disc(img, x, 4.5 if x > 4.0 and x < 12.0 else 6.0, 1.2, 1.5, pad)
	return img


static func _meteor_icon() -> Image:
	var img := _blank()
	for i in 7:
		_rect(img, 12 - i, 2 + i, 14 - i, 3 + i, Color(1.0, 0.75 - i * 0.05, 0.2, 0.35 + i * 0.09))   # the trail
	_disc(img, 5.5, 10.5, 4.6, 4.6, Color(0.35, 0.16, 0.08))
	_disc(img, 5.5, 10.5, 3.7, 3.7, Color(0.95, 0.45, 0.15))
	_disc(img, 4.8, 9.8, 1.6, 1.6, Color(1.0, 0.8, 0.35))
	return img


static func _base_icon(col: Color) -> Image:
	## Four posts, a ring on top and the platform.
	var img := _blank()
	var ink := col.darkened(0.5)
	for x: int in [2, 12]:
		_rect(img, x, 3, x + 1, 13, ink)
	_rect(img, 1, 2, 14, 4, ink)
	_rect(img, 2, 3, 13, 3, col)
	_rect(img, 1, 11, 14, 14, ink)
	_rect(img, 2, 12, 13, 13, col)
	return img


static func _flag_icon(col: Color) -> Image:
	var img := _blank()
	var ink := col.darkened(0.5)
	_rect(img, 4, 1, 5, 14, Color(0.45, 0.3, 0.18))
	for i in 5:
		_rect(img, 6, 1 + i, 14 - 2 * i, 1 + i, col)
		_rect(img, 6, 9 - i, 14 - 2 * i, 9 - i, col)
	_rect(img, 2, 14, 8, 15, ink)
	return img


static func _clear_icon() -> Image:
	## A wind-up key with a line through it.
	var img := _mob_icon(Color(0.6, 0.6, 0.64), false)
	for i in 14:
		_rect(img, 1 + i, 14 - i, 2 + i, 14 - i, Color(0.85, 0.15, 0.12))
	return img


static func _stamp_icon() -> Image:
	## A rubber stamp: wooden handle, red pad.
	var img := _blank()
	var wood := Color(0.72, 0.52, 0.3)
	_disc(img, 8, 3.5, 3.4, 2.6, wood.darkened(0.5))
	_disc(img, 8, 3.5, 2.5, 1.8, wood)
	_rect(img, 6, 4, 9, 9, wood.darkened(0.5))
	_rect(img, 7, 4, 8, 9, wood)
	_rect(img, 2, 10, 13, 13, Color(0.35, 0.1, 0.1))
	_rect(img, 3, 10, 12, 12, Color(0.85, 0.2, 0.18))
	_rect(img, 3, 14, 12, 14, Color(0.55, 0.12, 0.12, 0.6))
	return img
