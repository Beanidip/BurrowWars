class_name Match
extends Node3D
## The authority. Every rule that changes the world, a score, a wallet or an
## inventory goes through a try_* / use_* method here, which validates the
## request before applying it. Controllers (human or bot) only ever *ask*.
## This is the seam where a network layer plugs in later: clients would send
## these same requests to the host and receive the resulting signals.

signal layout_changed          # a base or a spawn point was moved (the level editor)
signal world_replaced          # the whole grid was swapped (a quick-load): views re-read it
signal score_changed
signal toast(text: String, team: int)          # team -1 = everyone
signal notice(rat_id: int, text: String)       # a note for one rat's player only (their hand note under the crosshair)
signal fx(kind: String, pos: Vector3, data: Variant)
signal own_motion(rat_id: int, kind: String)   # (a replica) its own rat's movement set off `kind` this step: felt at once, while the server's echo of the effect is a round trip away
signal won(team: int)
signal rulez_applied           # this match's rules changed while it runs (the owner, from the admin panel): on every game
signal rulez_changed(over: Dictionary)   # (authority) the owner set the rules: what the next match starts with (overrides)
signal rat_spawned(rat: Rat)
@warning_ignore("unused_signal")   # (WindupSystem emits it)
signal windup_spawned(body: Rat)   # a Wind-up Decoy's body, for a sprite

const Showroom := preload("res://scripts/world/arenas/showroom.gd")
const TEAM_NAMES := ["Blue", "Red"]
## What the results screen tallies for every rat, in the order it lists them.
const STATS := ["scrapbank", "machines", "captures", "returns", "banked", "mined", "stolen", "bonks", "bonked", "blocks", "tnt", "traps", "scrap", "placed", "saves"]
const HIDDEN_STATS := ["placed"]           # counted (career totals: Paper Stocks), not shown on the results screen
const SCRAP_RACE_ONLY := ["scrapbank"]   # tallies the results screen shows only in a Scrap Race
const MENAGERIE_ONLY := ["machines"]     # ...and only in the Mechanical Menagerie
const CAPTURE_ONLY := ["captures", "returns"]   # ...and only in Capture the Cheese
const NOT_IN_CAPTURE := ["banked", "mined", "stolen"]   # (Capture the Cheese has no loose cheese to bank, mine or steal)
const STAT_NAMES := {"scrapbank": "Scrap banked", "machines": "Machines scrapped", "captures": "Wheels captured", "returns": "Wheels returned", "banked": "Cheese banked", "mined": "Cheese mined", "stolen": "Cheese stolen", "bonks": "Bonks landed",
	"bonked": "Times bonked", "blocks": "Blocks broken", "tnt": "TNT set off", "traps": "Traps placed", "scrap": "Scrap earned", "placed": "Blocks placed", "saves": "Vault saves"}
const TRAP_GADGETS := ["trap", "sticky", "pitfall", "decoy", "squeaker", "paperweight"]   # (and the Wind-up Decoy)
## Emotes on the results screen: one per movement key, plus jump.
const EMOTES := ["cheer", "dance", "taunt", "flop", "flip"]
const EMOTE_TIME := 1.6
## Bot names: picked per match from its seed, never two alike in one match.
const BOT_NAMES := [
	"Nibbles", "Gouda", "Brie", "Scrabble", "Whiskers", "Cheddar", "Pip", "Rind", "The Necrohamster of Camembert", "Babybel-zebub",
	"Shreddie Mercury", "Clampbert Camembert", "Brieatrice Nibbles", "The Holey Terror", "Sonic the Wedgehog", "Mildred Sharp",
	"Wedge Underdoor", "The Uncultured Earl", "Ma Scarponé", "Wheyward Fern", "The Late Grate Uncle Cheddar", "Cheddrick Chive",
	"Carrie A. Wedge", "The Lone Grater", "Hallouise", "Marie Curdie", "Cheddard Crumb", "Grant Theft Cheddar", "Baron von Bluevein",
	"Wedge Sledgewick", "Gandalf the Whey", "Annette O’ Rennet", "Slip de Brie", "Pepperjack-in-the-Box", "Miss Rinda Count",
	"The Grate Escape Artist", "Edam Good Alibi", "Mortar & Pestilton", "Gorgon Zola", "String Cheese Slim", "Gouda Two-Shoes",
	"Count Snackula, Lord of Muensters", "Marjorie Extra Mature", "The Reverend Holey Swiss", "Mozzart", "Skip Rindstone",
	"Babybel Face Nelson", "Trapdoor Stilton", "Queso Closed", "Wheyward Son", "Chappell Roquefort", "Dame Brie of the Debris",
	"Professor Melting Point", "Solid Snack", "Mozzarella Fitzgerald", "Halloumi Zoomie", "Colby Coalnose", "Brie Rightback",
	"Don Provolone", "Curdwin Crumb", "Feta Fett", "The Notorious B.R.I.E.", "Brieoncé", "Douglas Diggins, the Cave-Aged",
	"Cheddar Vedder", "Albert Rindstein", "Jack Be Nimble, Jack Be Mild", "Havarti Halfamap", "Squeaky Curdis", "Herbert de Chèvre",
	"Rindtrip Rita", "Basil Doublecream", "Fontina Shortfuse", "Crumbleton Cobb", "Monterey Jack Sparrow", "Beryl Burrowbrie",
	"Penny Shorta-Wedge", "Edgar Allan Provolone", "Emmental Case, Tunnel Inspector", "Billy the Curd", "Ratchet Rind",
	"Penny Pinch o’ Parmesan", "Sir Cumference of Cheese Wheel", "Dusty Dry Jack", "Bobbin Bluevein", "Ricotilda", "Cheddagher the Wallbreaker",
	"Abra-Curd-Abra", "Brie Lowbridge", "Tinker Tilsit", "Ricotta Receipt", "Elminster of the Forgotten Rinds", "Tiamatilda Five-Cheese",
	"Count de Curds", "Petra Pecorino", "Halloumi, Is It Brie You’re Looking For?", "Doctor Rind & Shine", "Sticks McStringcheese",
	"Emmental Echo", "Portia Portion", "Chell, the Emmental Test Subject", "The Mandalorgonzolan", "Rivet Raclette",
	"Old Man Wheyther", "Wheyfinder Wren", "Chester Halfwheel", "Curdier by Trade", "Nacho Business",
]


class Pickup:
	var uid := 0
	var kind := "cheese"       # "cheese" | "stash" | "scrap" (Scrap Race: knocked-loose scrap, amount in mats["scrap"])
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var lock_id := -1          # rat that may not collect this yet
	var lock_t := 0.0
	var mats: Dictionary = {}
	var wet := false           # in water (for splashes going in and out)
	var from_team := -1        # cheese a rat dropped: its team (the other team picking it up stole it)
	var vault := false         # Menagerie: cheese out of the colony vault (still recoverable until it reaches a nest)
	var earned := false        # fresh loot (a wrecked nest or machine): counts as scrap earned for whoever collects it
	var relay_to := -1         # a relay pass: the teammate it was thrown to (it steers a little toward them)
	var relay_t := 0.0         # how long the pass has been in the air
	var yank := false          # pulled by Grapple Gloves: it flies to relay_to whatever the team (no Relay Boost)
	var from_rat := -1         # cheese a rat dropped or threw: that rat (Cheese Express credit)
	# Cheese Express (CheeseExpress): sent home by contraptions, nobody carrying it
	var express := false       # in Express State (glows; banks itself in a base)
	var express_start := Vector3.ZERO   # (authority) where it entered Express State
	var express_gizmos: Dictionary = {} # (authority) unique gizmos met: cell or id -> true
	var express_belts: Dictionary = {}  # (authority) conveyor cells ridden (a connected run counts once)
	var express_team := -1     # (authority) whose delivery it is: thrower's team, else the first gizmo's builder
	var express_rat := -1      # (authority) who gets the credit (ribbon)
	var express_n := 0         # unique gizmos so far (sent to clients)
	var express_dist := 0      # net blocks from where it started (sent to clients)
	var express_still := 0.0   # (authority) seconds it has sat still in Express State (CheeseExpress.watch)...
	var express_still_at := Vector3.ZERO   # ...measured from here...
	var express_still_n := 0   # ...and this many gizmos
	var express_path := PackedVector2Array()   # (authority) where it went, x/z, sampled (the Results "Best Delivery" sketch)
	var express_path_t := 0.0
	# Celestial Moon Cheese (MoonCheese): kind "moon_big" / "moon"; only gizmos move it
	var moon_spot := -1        # (authority) the drop spot it fell on (0 = the centre)
	var hot_until: Dictionary = {}   # (authority) rat id -> m.time its next "HOT!" puff may show
	var moon_idle := -1.0      # seconds until an untouched moon cheese crumbles (-1: never; sent to clients)
	var moon_stall := 0.0      # (authority) seconds an Express moon cheese has sat still (MOON_STALL)...
	var moon_stall_at := Vector3.ZERO   # ...measured from here...
	var moon_stall_n := 0      # ...and this many gizmos
	var wall_cd := 0.0         # (authority) a wall spring just shoved it: not again for a moment
	var skid := false          # (authority) thrown by an Angle Spring: brakes hard when it lands
	var coast := false         # (authority) rolling off a floor gizmo (belt, Elbow, Pinwheel) or a zip-line's end: it coasts on CHEESE_COAST_GRIP instead of stopping dead
	var wheel := Vector3i(-9999, 0, 0)   # (authority) the Pinwheel it is on (it picks a side once a visit)...
	var wheel_dir := Vector3.ZERO        # ...and the way that Pinwheel is carrying it
	# the transport gizmos (RubeSystem)
	var rig := false           # (authority) a Scissor Grabber or Sticky Hand holds it: no physics, nobody collects it
	var fan := Vector3i(-9999, 0, 0)   # (authority) the Desk Fan whose stream it is in
	# Clothespin Zip-Line (ZiplineSystem)
	var zip := -1              # (authority) id of the line whose clothespin it hangs on
	var zip_last := -1         # (authority) the line it last left...
	var zip_until := 0.0       # ...which may not catch it again before this match time


var world: VoxelWorld
var settings: Dictionary = {}
var free_mode := false
var infinite := false               # nobody runs out of anything: scrap, materials, gadgets (the lobby cheat code)
var perf := [0, 0, 0]               # step() timing for server health lines: [usec total, usec worst, steps]
var infinite_next := false          # (lobby) the host entered the code: the match it starts is infinite
var lobby := false                  # the playground everyone waits in before a hosted match
var mutators: Array[String] = []    # the old Extras / Modifiers ids the rules switch on (Rulez.mutators: what has_mutator answers)
var rulez: Dictionary = Rulez.defaults()   # this match's rules, every one (Rulez.DEFS); Free Build and the lobby play the defaults
var next_rulez: Dictionary = {}     # the rules the next match starts with (overrides): in the lobby, what everyone waiting is about to play; in a match, this match's own until the owner changes them
var next_name := ""                 # (lobby) ...and the preset they are ("" = none), and its mode
var next_mode := ""
var free_fifo: Dictionary = {}      # rat id -> Array[Vector3i]: the gizmos it has standing under "Free Gizmos", oldest first
var scrap_race := false             # Scrap Race: the score is banked scrap; cheese only raises a team's scrap value
var lobby_props: Dictionary = {}    # Vector3i -> true: playground fixtures nobody can break
var lobby_left := -1.0              # seconds until a server's lobby ends; -1 = when the host says
var _bull_cd: Dictionary = {}       # rat id -> seconds before it can score another bullseye
var goal := 8
var scores: Array[int] = [0, 0]   # what wins: cheese banked (Cheese Race) or scrap banked (Scrap Race)
var vault: Array[int] = [0, 0]     # Scrap Race: cheese in each team's vault (a Cheese Race keeps it in scores)
var scrap_cells: Dictionary = {}   # Scrap Race or Moon Cheese, authority: every scrap block (for the bots)
var rats: Array[Rat] = []
var rec: ReplayLog = null          # (authority) this match's replay log, while MatchRecorder records it
var edit_by := -1                   # (authority) the rat whose dig or blast is changing blocks right now, for the replay log
var bots: Array[BotBrain] = []
var home_field := PackedInt32Array()   # a themed arena: walking steps to team 0's door per cell (Arenas.routes_home; team 1 reads it turned round)
var out_field := PackedInt32Array()    # ...and the walk out from that door to each cell (Arenas.routes)
var pickups: Array[Pickup] = []
var markers: Array[Dictionary] = []
var bell_cd: Array[float] = [0.0, 0.0]   # each base's Vault Alarm Bell: seconds until it can raise an alarm again
var tnt: Dictionary = {}        # Vector3i -> {"owner": rat id, "fuse": seconds or -1}
var gate_damage: Dictionary = {}
var _route_alert_t: Dictionary = {}   # team -> match time its next "by your belt" alert may come
var trap_owner: Dictionary = {}      # Vector3i -> team that placed the trap there
var placed_team: Dictionary = {}     # Vector3i -> team of the player (not bot) who built the block there
var dug_team: Dictionary = {}        # Vector3i -> team of the player (not bot) whose paws dug the cell open
var gizmo_team: Dictionary = {}      # Vector3i -> team of the rat (player or bot) who built a spring / wall spring / conveyor there
var reinforced: Dictionary = {}      # Vector3i -> team whose Reinforcing Tape is round the gizmo there
var reinforced_ver := 0              # (bumped whenever `reinforced` changes, so TapeView redraws only then)
var gizmo_owner: Dictionary = {}     # Vector3i -> id of the rat who built the gizmo there (who is refunded when the other side breaks it)
var jam_ver := 0                     # (bumped whenever world.jam changes, so JamView redraws only then)
var hit_team := -1                   # (authority) the team behind the blast being worked out (-1: nobody's, or a Menagerie machine)
var _jam_alerts: Dictionary = {}     # "team:area" -> match time of the last "YOUR GIZMO WAS JAMMED" alert there
var abandoned: Dictionary = {}       # Vector3i -> true: a gizmo the Abandoned Gizmos modifier left out (nobody's yet)
var abandoned_gaps: Array = []       # (authority) the cells those lines are missing, for the tests and the docs
var abandoned_lines := 0             # (authority) how many lines on each half
var express_scrap: Array[int] = [0, 0]   # Cheese Express bonus scrap each team has earned this match
## The match's best Cheese Express delivery (most bonus scrap), for the Results
## card: {team, scrap, gizmos, dist, who, kind, path (x/z points)}. Sent with the ending.
var best_delivery: Dictionary = {}
var best_by_rat: Dictionary = {}  # rat id -> its own best, the same way (authority only; for its record)
var record_note := ""             # (Results) it beat your record on the title screen
var trap_placer: Dictionary = {}     # Vector3i -> rat id that placed the trap there (who gets the credit)
var stash_hits: Dictionary = {}      # Vector3i -> TNT blasts a team stash has taken
var bubbles: Dictionary = {}         # Vector3i -> seconds before that Bubble Shoes bubble pops
var squeaks: Dictionary = {}         # Vector3i -> squeaks a Squeaker Pad has left
var squeak_rest: Dictionary = {}     # Vector3i -> seconds before that pad can squeak again
var decoys: Dictionary = {}          # Vector3i -> team of a Cheese Decoy there (bots of the other team fall for them)
# Teleporters: each rat owns at most one entrance and one exit. One way, team only, no cheese.
var tele_in: Dictionary = {}         # rat id -> cell of its entrance
var tele_out: Dictionary = {}        # rat id -> cell of its exit
var tele_owner: Dictionary = {}      # pad cell -> rat id
var tele_charge: Dictionary = {}     # entrance cell -> seconds until it can send again
var tele_net: Array = []             # replica: the pads, as the server last sent them (see tele_pads)
var _tele_wait: Dictionary = {}      # rat id -> seconds stood on a ready entrance (-1: told why not, this visit)
var guard_t: Array[float] = [0.0, 0.0]   # seconds each team has had a rat standing in its own base, without a break
## Each team's shared pool (scrap and building materials), reached at any of
## the team's stashes or at base. It survives its stashes being blown up.
var team_bank: Array[Dictionary] = [{"scrap": 0, "dirt": 0, "stone": 0, "ice": 0, "obsidian": 0, "crystal": 0},
	{"scrap": 0, "dirt": 0, "stone": 0, "ice": 0, "obsidian": 0, "crystal": 0}]
var lava: LiquidFlow
var water: LiquidFlow
var over := false
var _banks := {}                   # (authority) rat id -> match times of its recent banks (the delivery streak)
var _got_t := {}                   # (authority) rat id -> match time of its last "what got you" note
var bots_paused := false            # the admin panel froze the bots (AdminTools "bots")
var debug_on := false               # (authority) the host entered the debug menu's code in this match (DebugTools)
var debug_safe := -1                # (authority) the debug menu: id of the rat nothing can hurt, -1 for none
var machines_paused := false        # (authority) the debug menu froze the Menagerie: machines, nests, sentries and its clock
var bot_holds := {}                # (authority) who the bots wait for before they start: "local" (this game's loading screen, GameSession), "net" (players still loading in, NetServer)
var winner := -1
var end_note := ""                  # why it ended, for the results screen ("An admin ended the match.", the Menagerie's last word)
var unlocked: Array[String] = []    # (this game only) hats / Paper Stocks the player unlocked this match, shown on the results screen
var night_note := ""                # (this game only, the Menagerie) your best night on this difficulty, on the results screen
var map_note := ""                  # (this game only) the saved map that was picked couldn't be played, and why: the HUD's first line
var starter_note := ""              # (this game only) a new player's starter goals so far, a line of its own on the results screen
var next_in := -1.0             # seconds until the server starts the next round (-1: when the host says)
var time := 0.0
var auto_step := true
var visual := true

# Networking (scripts/net). A client runs a *replica* Match: it draws the
# world and moves its own rat, but every request goes to the server through
# `remote`, and everything else arrives from the server.
var replica := false
var remote: Object = null       # NetClient on a replica, else null
var networked := false          # true on a server or a client (never pauses)

var dynamite: DynamiteSystem
var zip: ZiplineSystem              # the Clothespin Zip-Lines (scripts/match/ziplines.gd)
var paperweights: PaperweightSystem   # the Paperweight Ceiling Traps (scripts/match/paperweights.gd)
var rube: RubeSystem                  # the Desk Fans, Scissor Grabbers and Sticky Hands (scripts/match/rube.gd)
var windup: WindupSystem
var siege: SiegeSystem
var mapg: MapGizmos                 # the gizmos the arena came with: anchors, levers, neutral ones (scripts/match/map_gizmos.gd)
var meteors: MeteorSystem
var cats: CatSystem
var office: OfficeEvents   # the Paper Shredder Blizzard and Dog Sniff Extras
var grapple: GrappleSystem
var pings: Pings
var ribbons: Dictionary = {}         # rat id -> Ribbons id, awarded when the match ends
var setup_phase: SetupPhase
var extras: ExtrasSystem
var menagerie: MenagerieSystem      # Mechanical Menagerie (co-op PvE mode)
var capture: CaptureSystem
var moon: MoonCheese
var beats: MatchBeats        # lead changes, last trips, the winning cheese: said out loud

var _next_uid := 1
var _rng := RandomNumberGenerator.new()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and menagerie != null:
		menagerie.teardown()   # (the machine bodies live outside the tree)


func setup(match_settings: Dictionary, with_visuals := true, as_replica := false) -> void:
	settings = match_settings
	replica = as_replica
	visual = with_visuals
	lobby = settings.get("mode", "race") == "lobby"
	free_mode = settings.get("mode", "race") == "free" or lobby   # everything is free in the lobby too
	scrap_race = settings.get("mode", "race") == "scrap"
	# (Free Build and the lobby ignore the Rulez; Free Build's setup page picks only its gravity)
	rulez = (Rulez.defaults() if lobby else free_rulez(settings)) if free_mode else Rulez.from_settings(settings)
	rulez = arena_rules(rulez)
	mutators = Rulez.mutators(rulez)
	if lobby:
		set_next_rulez(settings.get("next_rulez", {}), String(settings.get("next_mode", "")))
	elif not free_mode:
		next_rulez = Rulez.overrides(Rulez.clean(settings["next_rulez"])) if settings.get("next_rulez") is Dictionary \
			else Rulez.overrides(Rulez.from_settings(settings))
		next_name = Rulez.preset_name(next_rulez)
	infinite = bool(settings.get("infinite", false)) and not lobby
	infinite_next = lobby and bool(settings.get("infinite", false))
	debug_on = bool(settings.get("debug", false)) and not replica   # (jumped here from the debug menu)
	goal = int(settings.get("goal", 8))
	var map_seed := int(settings.get("seed", 1))
	_rng.seed = map_seed * 7919 + 13
	world = VoxelWorld.new()
	world.visual = with_visuals
	world.name = "World"
	add_child(world)
	dynamite = DynamiteSystem.new(self)
	paperweights = PaperweightSystem.new(self)
	rube = RubeSystem.new(self)
	zip = ZiplineSystem.new(self)
	windup = WindupSystem.new(self)
	siege = SiegeSystem.new(self)
	mapg = MapGizmos.new(self)
	meteors = MeteorSystem.new(self)
	cats = CatSystem.new(self)
	office = OfficeEvents.new(self)
	grapple = GrappleSystem.new(self)
	pings = Pings.new(self)
	if not won.is_connected(_award_ribbons):
		won.connect(_award_ribbons)
	setup_phase = SetupPhase.new(self)
	extras = ExtrasSystem.new(self)
	menagerie = MenagerieSystem.new(self)
	capture = CaptureSystem.new(self)
	moon = MoonCheese.new(self)
	beats = MatchBeats.new(self)
	lava = LiquidFlow.lava(self)
	water = LiquidFlow.water(self)
	if not replica:   # a replica only mirrors the server's terrain changes
		world.block_changed.connect(lava.on_block_changed)
		world.block_changed.connect(water.on_block_changed)
		world.block_changed.connect(_on_block_changed)
		world.block_changed.connect(siege.on_block_changed)
		world.block_changed.connect(zip.on_block_changed)
		world.block_changed.connect(menagerie.on_block_changed)
	else:
		world.block_changed.connect(menagerie.on_remote_block)
	var need := cheese_needed(settings)
	var map_file := String(settings.get("map_file", ""))
	if not replica and not settings.has("editor"):
		LevelEditor.undo_what = ""   # (that was another map; back from a test match it's still this one)
	MapLayout.unpack(settings.get("layout") if replica else null)   # (the standard corners, till the map says otherwise)
	var arena_gizmos: Array = []   # (a themed arena's own gizmos, made live after index_world())
	var imported := false
	if map_file != "" and not replica and not lobby:
		imported = world.load_from(map_file)
		if imported:
			MapLayout.unpack(world.loaded_extra.get("layout"))
		if not imported:
			map_note = "%s, so this is a new one." % world.load_error
			Log.warn("could not load map %s; generating one instead" % map_file)
	if replica:
		pass   # an online player's world arrives whole from the server (NetClient)
	elif lobby:
		lobby_props = MapGenerator.lobby(world)
		for cell: Vector3i in MapGenerator.LOBBY_CANNONS:
			siege.add_fixed(cell, Blocks.CANNON, MapGenerator.lobby_yaw())
	elif imported:
		if not free_mode:   # (the bases go in where the map's layout has them)
			var placed := MapGenerator.prepare_imported(world, map_seed, need)
			if placed < need:
				Log.warn("imported map: only %d of the %d cheese needed found room" % [placed, need])
		siege.from_save(world.loaded_extra.get("machines", []))
	elif Arenas.has(String(settings.get("arena", ""))):
		# a themed arena (the map dropdown): in the Menagerie the colony gets one
		# of its two bases at random, and the nests are sited round the other
		# (and, but in Free Build, the bots' way home through its rooms, pipes, ladders and stairs)
		var built := Arenas.generate(world, String(settings["arena"]), map_seed, need, menagerie.on, not free_mode)
		if menagerie.on:
			menagerie.cave_slots.assign(built["nests"])
		home_field = built.get("routes", PackedInt32Array())
		out_field = built.get("routes_out", PackedInt32Array())
		moon.pads.assign(built.get("moon_pads", []))
		arena_gizmos = built.get("map_gizmos", [])
		if String(settings["arena"]) == Showroom.ID:
			_showroom_fixtures()
	elif menagerie.on and menagerie.cavern():
		menagerie.cave_slots = CavernFields.generate(world, map_seed)
	elif flat_plot(settings):
		MapGenerator.flat(world)   # (Free Build: an empty build plot)
	else:
		MapGenerator.generate(world, map_seed, need)
	if (capture.on or not map_cheese()) and not replica:
		_clear_cheese()   # (Capture the Cheese: the wheels are the only cheese there is; or a Moon-Cheese-only game)
	index_world()
	if String(settings.get("arena", "")) == Showroom.ID and Arenas.has(Showroom.ID) and not lobby and not imported:
		for e: Array in Showroom.fixtures()["lines"]:   # (after index_world(): it clears every loose pin a map brings)
			zip.add_fixed(e[0], e[1], e[2], e[3], int(e[4]), int(e[5]))
	if not arena_gizmos.is_empty() and not replica:
		mapg.setup(arena_gizmos)   # (after index_world() too: it clears the pins and pads a map brings)
	if not replica:
		_note_layout()
	if not replica:
		moon.prepare()   # (Celestial Moon Cheese: the drop spots, now the map exists)
	if abandoned_on() and not replica:
		_place_abandoned(map_seed)
	if setup_phase.enabled() and not replica:
		setup_phase.begin()
	if menagerie.on and not replica:
		menagerie.begin()   # (the wall goes up and the cheese waits, before anything is drawn)
	if not replica:
		world.mark_original()   # (the map as made: what dug faces are told apart from)
	MatchRecorder.begin(self)   # (the authority records the match for the Ant Farm replay; never a replica)
	Log.info("match setup: mode=%s seed=%d goal=%d cheese_on_map=%d" % [
		settings.get("mode", "race"), map_seed, goal, world.cheese_cells.size()])


func _showroom_fixtures() -> void:
	## The Showroom's exhibits that are more than a block: its siege machines
	## (each side's belong to that side's team) and its teleporter pair
	## (index_world() reads the pairs back from loaded_extra). Its two
	## Clotheslines are pinned on in setup(), after index_world().
	var fixed: Dictionary = Showroom.fixtures()
	for e: Array in fixed["machines"]:
		var mc := siege.add_fixed(e[0], int(e[1]), float(e[2]))
		mc.team = int(e[3])
	world.loaded_extra["teleporters"] = fixed["teleporters"]


func start_scrap() -> int:
	## Scrap each rat starts with: the setup page's choice, else the mode's usual amount.
	var mode := "menagerie" if menagerie.on else String(settings.get("mode", "race"))
	if free_mode or lobby:
		return Config.START_SCRAP
	var chosen := int(rulez["start_scrap"])
	return Config.start_scrap_default(mode) if chosen == Config.START_SCRAP else clampi(chosen, 0, Config.START_SCRAP_MAX)   # (standard: the mode's own amount)


func map_cheese() -> bool:
	## Cheese blocks in the ground (off: a Moon-Cheese-only game). Only Cheese
	## Race and Scrap Race offer the choice; never off without Moon Cheese.
	var mode := String(settings.get("mode", "race"))
	if mode != "race" and mode != "scrap":
		return true
	return bool(rulez["map_cheese"]) or not moon.on


func _clear_cheese() -> void:
	## Capture the Cheese, or "Cheese in the ground" unticked: no cheese blocks
	## on the map; every cheese block turns back to dirt.
	for c: Vector3i in world.cheese_cells.keys():
		world.set_block(c, Blocks.DIRT)


func index_world() -> void:
	## Everything kept beside the terrain, rebuilt from the terrain as it now
	## stands: at match start and after any whole-world load (an imported map,
	## a Free Build quick-load), which replaces the grid without a block-change
	## for each cell. Charges come back unlit, bubbles with a fresh lifetime.
	tnt.clear()
	for cell: Vector3i in find_blocks(Blocks.TNT):
		tnt[cell] = _tnt_entry(cell, -1)
	rube.rescan()
	scrap_cells.clear()
	if (scrap_race or moon.on) and not replica:
		for cell: Vector3i in find_blocks(Blocks.SCRAP):
			scrap_cells[cell] = true
	bubbles.clear()
	for cell: Vector3i in find_blocks(Blocks.BUBBLE):
		bubbles[cell] = Config.BUBBLE_TIME     # bubbles in a loaded map still pop
	decoys.clear()
	for id: int in [Blocks.DECOY_BLUE, Blocks.DECOY_RED]:
		for cell: Vector3i in find_blocks(id):
			decoys[cell] = Blocks.trap_team(id)
	_load_teleporters(world.loaded_extra.get("teleporters", []))
	paperweights.index_world()
	menagerie.index_world()
	if not replica:   # (an online player's come in the snapshots)
		MapExtra.restore_marks(self)
	zip.clear_orphans()
	if not replica:
		zip.from_save(world.loaded_extra.get("lines", []))
	for cell: Vector3i in find_blocks(Blocks.ZIP_ANCHOR):
		if not zip.has_pin(cell):
			world.set_block(cell, Blocks.AIR)   # (a pin that belongs to no line: a lone Start Anchor, or a map saved before lines were)
	if not replica:
		mapg.from_save(world.loaded_extra.get("mapg"))
		MapExtra.restore_levels(self)
	world_replaced.emit()


func save_extra() -> Dictionary:
	## What a saved map keeps beside the grid (MapExtra): machines, teleporter
	## pairs, Clotheslines, tape, cracks, whose gizmo is whose...
	return MapExtra.pack(self)


func load_saved(path: String) -> bool:
	## Free Build quick-load: the world and everything beside it, or nothing
	## at all if the file can't be read (live state is left as it was).
	if not world.load_from(path):
		return false
	MapLayout.unpack(world.loaded_extra.get("layout"))
	world_swapped()
	return true


func world_swapped() -> void:
	## (authority) The whole grid, `loaded_extra` and MapLayout are new (a map
	## loaded, or the level editor's big changes): everything beside it follows.
	world.mark_as_made()   # (or the last map's holes show on this one)
	water.reset()
	lava.reset()
	siege.from_save(world.loaded_extra.get("machines", []))
	index_world()
	note_layout()


func _note_layout() -> void:
	## The match settings carry the layout: to players who join, and to the replay.
	var now := MapLayout.pack()
	if not now.is_empty():
		settings["layout"] = now
	elif settings.has("layout"):
		settings.erase("layout")


func note_layout() -> void:
	_note_layout()
	layout_changed.emit()


func layout_apply(raw: Variant) -> void:
	## (a player's game) The host moved a base or a spawn point.
	if raw is Dictionary and raw != MapLayout.pack():
		MapLayout.unpack(raw)
		note_layout()


func _load_teleporters(list: Variant) -> void:
	## The pads as saved, each end checked against the grid (a pad with no
	## record - a map saved before pairs were - stays put but sends nowhere).
	tele_in.clear()
	tele_out.clear()
	tele_owner.clear()
	tele_charge.clear()
	_tele_wait.clear()
	if not (list is Array):
		return
	for e: Variant in list:
		if not (e is Dictionary) or not (e.get("owner") is int):
			continue
		var owner := int(e["owner"])
		_pad_ghost = mini(_pad_ghost, owner)
		var a: Variant = e.get("in")
		var b: Variant = e.get("out")
		if a is Vector3i and VoxelWorld.in_bounds(a) and Blocks.is_tele_in(world.get_cell(a)) and not tele_owner.has(a):
			tele_in[owner] = a
			tele_owner[a] = owner
			tele_charge[a] = 0.0
		if b is Vector3i and VoxelWorld.in_bounds(b) and Blocks.is_teleporter(world.get_cell(b)) and not Blocks.is_tele_in(world.get_cell(b)) and not tele_owner.has(b):
			tele_out[owner] = b
			tele_owner[b] = owner


func _on_block_changed(cell: Vector3i, _old: int, new_id: int) -> void:
	# a highway is only a surface layer: it goes when the block under it goes
	var above := cell + Vector3i(0, 1, 0)
	if Blocks.SOLID[new_id] == 0 and world.get_cell(above) == Blocks.HIGHWAY:
		world.set_block(above, Blocks.AIR)
	gate_damage.erase(cell)
	trap_owner.erase(cell)
	trap_placer.erase(cell)
	placed_team.erase(cell)   # (re-marked straight after when a player built it)
	if new_id != Blocks.AIR:
		dug_team.erase(cell)  # (filled in again: nobody's hole any more)
	gizmo_team.erase(cell)
	gizmo_owner.erase(cell)
	if world.jam.erase(cell):    # (so does any Grape Jam on it)
		world.flip.erase(cell)
		jam_ver += 1
	if reinforced.erase(cell):   # (the tape goes with the gizmo)
		reinforced_ver += 1
	if abandoned.erase(cell):
		reinforced_ver += 1   # (TapeView draws the weathered tape too)
	if tele_owner.has(cell):   # a teleporter pad dug up, blown up or built over
		var owner := int(tele_owner[cell])
		tele_owner.erase(cell)
		tele_charge.erase(cell)
		if tele_in.get(owner) == cell:
			tele_in.erase(owner)
		if tele_out.get(owner) == cell:
			tele_out.erase(owner)
	stash_hits.erase(cell)
	if not Blocks.is_squeaker(new_id):
		squeaks.erase(cell)          # a new pad in this cell starts with all its squeaks
		squeak_rest.erase(cell)
	if Blocks.is_decoy(new_id):
		decoys[cell] = Blocks.trap_team(new_id)
	else:
		decoys.erase(cell)
	if not tnt.is_empty() and new_id != Blocks.AIR and new_id != Blocks.WATER and new_id != Blocks.LAVA:
		_tnt_sees(cell)
	if not markers.is_empty():
		setup_phase.on_block_changed(cell)
	if scrap_race or moon.on:
		if new_id == Blocks.SCRAP:
			scrap_cells[cell] = true
		else:
			scrap_cells.erase(cell)


func find_blocks(id: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var i := world.data.find(id)
	while i >= 0:
		out.append(Vector3i(i % VoxelWorld.SX, i / (VoxelWorld.SX * VoxelWorld.SZ), (i / VoxelWorld.SX) % VoxelWorld.SZ))
		i = world.data.find(id, i + 1)
	return out


func spawn_rat(team: int, class_id: String, is_bot: bool, fixed_id := -1) -> Rat:
	if menagerie.on:
		team = 0   # Mechanical Menagerie: one colony, everyone together
	var rat := Rat.new()
	var new_id := fixed_id
	if new_id < 0:
		new_id = 1
		for r in rats:
			new_id = maxi(new_id, r.id + 1)
	rat.setup(world, new_id, team, class_id, is_bot)
	rat.winds = rube.winds   # (the Desk Fans' streams: the very list RubeSystem keeps)
	var slot := 0
	for r in rats:
		if r.team == team:
			slot += 1
	rat.position = spawn_point(team, slot)
	rat.yaw = spawn_yaw(team, slot)
	rat.display_name = bot_name(rat) if is_bot else "You"
	if is_bot:
		rat.hat = bot_hat(rat)
	rat.name = "Rat%d" % rat.id
	rat.scrap = start_scrap()
	rat.gadgets["wrench"] = 1   # (every rat carries the Tinker Wrench: it turns gizmos; in the Menagerie it fixes sentries too)
	if free_mode:
		rat.flying = not lobby and bool(settings.get("fly", false))   # (Free Build's "Start flying")
	rat.free_build = unlimited()
	if lobby:
		rat.gear = "jetpack"     # everyone flies in the playground
	add_child(rat)
	rats.append(rat)
	if is_bot and not replica:
		bots.append(BotBrain.new(self, rat, _rng.randi()))
	rat_spawned.emit(rat)
	setup_phase.kit(rat)
	menagerie.kit(rat)
	apply_modifiers(rat)
	return rat


func _bot_pick(rat: Rat, salt: int) -> int:
	## A number for this bot, the same every time for this match's seed and
	## seat (so a server, a replay and the tests all agree), different per seat.
	return absi(hash([int(settings.get("seed", 1)), rat.id, rat.team, salt]))


func bot_name(rat: Rat) -> String:
	## A cheesy name from BOT_NAMES that no other rat in the match has.
	var taken := {}
	for r in rats:
		if r != rat:
			taken[r.display_name] = true
	var start := _bot_pick(rat, 1) % BOT_NAMES.size()
	for k in BOT_NAMES.size():
		var n := String(BOT_NAMES[(start + k) % BOT_NAMES.size()])
		if not taken.has(n):
			return n
	return String(BOT_NAMES[start])


func bot_hat(rat: Rat) -> String:
	## A random hat (any of them, locked or not - bots don't unlock things).
	return String(Hats.LIST[1 + _bot_pick(rat, 2) % (Hats.LIST.size() - 1)])


func make_bot(rat: Rat) -> void:
	## A rat whose player left (or a fresh seat): a bot takes over.
	rat.is_bot = true
	rat.net_peer = 0
	rat.next_class = ""   # (a class the player had picked for later goes with them, not to whoever sits here next)
	rat.hat = bot_hat(rat)   # (the player's hat goes with them; the bot wears its own)
	rat.stock = ""
	menagerie.seat_changed(rat)
	rat.display_name = bot_name(rat)
	for b in bots:
		if b.rat == rat:
			return
	bots.append(BotBrain.new(self, rat, _rng.randi()))


func bots_held() -> bool:
	## The bots stand still: an admin paused them, or a player is still loading in.
	return bots_paused or not bot_holds.is_empty()


func make_player(rat: Rat, peer: int, player_name: String) -> void:
	## A networked player takes over a rat (normally one a bot was driving).
	for i in range(bots.size() - 1, -1, -1):
		if bots[i].rat == rat:
			bots.remove_at(i)
	rat.is_bot = false
	rat.net_peer = peer
	rat.display_name = player_name
	rat.career_base = rat.stats.duplicate()
	menagerie.seat_changed(rat)
	rat.wish = Vector3.ZERO
	rat.jump_held = false
	rat.down_held = false


func remove_rat(rat: Rat) -> void:
	siege.release(rat)
	release_grip(rat)
	capture.drop(rat)   # (Capture the Cheese: a carried wheel falls too)
	if rat.carried > 0:
		drop_carried(rat, rat.carried, 0.0)
	disown_pads(rat)
	zip.disown(rat)
	menagerie.forget(rat)   # (the next to join gets this rat's number: nothing of its comes with it)
	cats.forget(rat)
	for i in range(bots.size() - 1, -1, -1):
		if bots[i].rat == rat:
			bots.remove_at(i)
	rats.erase(rat)
	rat.queue_free()


func rat_by_id(rat_id: int) -> Rat:
	for r in rats:
		if r.id == rat_id:
			return r
	return null


func in_base(rat: Rat, team := -1) -> bool:
	var t := rat.team if team < 0 else team
	return MapGenerator.base_zone(t).grow(0.01).has_point(rat.position + Vector3(0, 0.3, 0))


func multiplier(team := -1) -> float:
	## The scrap value. Cheese Race: 1 + (combined banked cheese / goal) x
	## growth bonus, the same for everyone. Scrap Race: each team's own,
	## 1 + (its banked cheese / SCRAP_CHEESE_REF) x growth bonus (team -1:
	## the better of the two).
	var growth := float(settings.get("growth", Config.GROWTH_BONUS))
	if scrap_race:
		if team < 0:
			return maxf(multiplier(0), multiplier(1))
		return 1.0 + float(vault[clampi(team, 0, 1)]) / float(Config.SCRAP_CHEESE_REF) * growth
	return 1.0 + float(scores[0] + scores[1]) / float(maxi(goal, 1)) * growth


func has_mutator(id: String) -> bool:
	return mutators.has(id)


func loose_gravity() -> float:
	## How hard loose things fall: a rat's own gravity (Rat.GRAVITY, x the
	## Low Gravity modifier), so a cheese and a rat thrown alike land alike.
	return Rat.GRAVITY * gravity()


func spring_scale() -> float:
	## Springs' strength for loose things (the Super Springs modifier), as rats get it.
	## The Spring Power rule is how many times as HIGH a spring throws: speed x its square root.
	return sqrt(float(rulez["spring_power"]))


const FREE_GRAVITY := {"low": Config.LOW_GRAVITY, "normal": 1.0, "heavy": 1.3}   # Free Build's setup page: Gravity


static func flat_plot(s: Dictionary) -> bool:
	## Free Build on an empty, flat build plot (its setup page's World pick)
	## instead of a generated map, an arena or one of your own maps.
	return String(s.get("mode", "")) == "free" and bool(s.get("flat", false)) \
		and String(s.get("map_file", "")) == "" and not Arenas.has(String(s.get("arena", "")))


static func free_rulez(s: Dictionary) -> Dictionary:
	## Free Build plays the default rules, but for the gravity its setup page picked.
	var r := Rulez.defaults()
	r["gravity"] = float(FREE_GRAVITY.get(String(s.get("gravity", "normal")), 1.0))
	return r


func gravity() -> float:
	## The Gravity rule: everything falls slower or faster (rats, pickups, TNT, siege shots).
	return float(rulez["gravity"])


func knockback() -> float:
	## The Bonk & Blast Knockback rule: how hard a bonk, a blast or a
	## cannonball throws a rat (the server's own push, so anti-cheat allows it).
	return float(rulez["knockback"])


func event_gap() -> float:
	## The Time Between Events rule: the gaps between Extras x this.
	return float(rulez["event_gap"])


func setup_time() -> float:
	## The Setup Phase rule: how long the wall stands (0 = no Setup Phase).
	return float(int(rulez["setup_phase"]))


func setup_scout_at() -> float:
	return setup_time() * Config.SETUP_SCOUT_SHARE


func moon_every() -> float:
	return float(int(rulez["moon_interval"]))


func free_gizmos() -> bool:
	## The Free Gizmos rule: cheese-moving gizmos cost nothing, and each rat
	## keeps only free_gizmo_cap() of them standing.
	return bool(rulez["free_gizmos"])


func free_gizmo_cap() -> int:
	return int(rulez["free_gizmo_cap"])


func jam_time() -> float:
	return float(rulez["jam_time"])


func setup_scrap() -> int:
	## Scrap every rat is handed when a Setup Phase starts.
	return int(rulez["setup_scrap"])


func roulette_every() -> float:
	return float(rulez["roulette_every"])


func apply_modifiers(rat: Rat) -> void:
	## A rat's physics under this match's rules (every rat, on every game:
	## a player's own game moves its rat itself).
	rat.gravity_scale = gravity()
	rat.spring_scale = spring_scale()
	rat.carry_scale = float(rulez["carry_pct"]) / 100.0
	rat.jump_scale = sqrt(float(rulez["jump_power"]))   # (the rule is height: speed x its square root)
	rat.speed_scale = float(rulez["run_speed"])
	rat.dig_scale = float(rulez["dig_speed"])


## What "Free Gizmos" gives away: the gizmos that move cheese and rats.
const FREE_ITEMS := ["spring", "aspring", "wallspring", "conveyor", "highway", "elbow", "pinwheel", "fan", "grabber",
	"stickyhand", "longhand", "catapult", "zipline", "teleporter", "ladder"]


func match_cost(item_id: String, cost: int) -> int:
	## A price under this match's rules (the Workshop Sale, TNT Madness,
	## Cheap Grape Jam): what the workshop charges and what a refund pays.
	if cost <= 0 or unlimited():
		return cost
	if free_gizmos() and FREE_ITEMS.has(item_id):
		return 0
	if item_id == "jam" and bool(rulez["jam_cheap"]):
		cost = mini(cost, Config.JAM_CHEAP_PRICE)
	if has_mutator("tnt_madness") and (item_id == "tnt" or item_id == "dynamite"):
		cost = maxi(1, roundi(cost * Config.TNT_MADNESS_PRICE))
	return maxi(1, roundi(cost * float(rulez["price_pct"]) / 100.0))


func price(rat: Rat, item_id: String) -> int:
	## What an item costs this rat here (class discounts, TNT Madness).
	var cost := ClassDefs.price(rat.cls, item_id, unlimited())
	var item := ClassDefs.shop_item(item_id)
	if String(item.get("kind", "")) == "upgrade" and not unlimited():
		cost = int((item["tiers"] as Array)[mini(rat.up(item_id), ClassDefs.tiers_of(item_id) - 1)])   # (the next tier's price)
	return match_cost(item_id, cost)


func meteor_strike(at: Vector3) -> void:
	## A meteor lands at `at` (on top of the ground there): a crater through
	## the blast rule, everyone in reach bonked, and a meteorite of scrap.
	var origin := at - Vector3(0, 0.4, 0)   # (in the top block it lands on: a crater, not a scorch)
	fx.emit("meteor", origin, Config.METEOR_RADIUS)
	var caught: Array[Rat] = []
	for r in rats:
		if r.center().distance_to(origin) < Config.METEOR_RADIUS + 1.6:
			caught.append(r)
	blast(origin, Config.METEOR_RADIUS, Config.METEOR_POWER)   # (knocks rats flying, drops a cheese)
	for r in caught:
		r.vel *= 1.3   # a meteor hits harder than TNT
		tally(r, "bonked")
		fx.emit("bonk", r.position, null)
		if scrap_race and r.scrap_held > 0:
			drop_scrap(r, mini(r.scrap_held, maxi(Config.SCRAP_DROP_MIN, ceili(r.scrap_held * Config.SCRAP_BONK_SHARE))), 1.0)
	# the meteorite: scrap at the bottom of the crater
	var c := Vector3i(floori(at.x), floori(at.y), floori(at.z))
	var placed := 0
	for dy in range(-ceili(Config.METEOR_RADIUS), 1):
		var cell := c + Vector3i(0, dy, 0)
		if placed < Config.METEOR_SCRAP and VoxelWorld.in_bounds(cell) and world.get_cell(cell) == Blocks.AIR \
				and Blocks.SOLID[world.get_cell(cell + Vector3i(0, -1, 0))] != 0:
			world.set_block(cell, Blocks.SCRAP)
			placed += 1
			if placed < Config.METEOR_SCRAP:
				var side := cell + Vector3i(1, 0, 0)
				if world.get_cell(side) == Blocks.AIR and Blocks.SOLID[world.get_cell(side + Vector3i(0, -1, 0))] != 0:
					world.set_block(side, Blocks.SCRAP)
					placed += 1
	for r in caught:
		if r.blocked():
			r.unstick()   # (never inside the meteorite)


func cheese_in_vault(team: int) -> int:
	## Banked cheese a raid could take: the score in a Cheese Race, the vault
	## in a Scrap Race.
	if capture.on:
		return 0   # (Capture the Cheese: a vault raid has nothing to take; steal the wheel)
	return vault[team] if scrap_race else scores[team]


static func cheese_needed(s: Dictionary) -> int:
	## Cheese a generated map must hold for these settings.
	match String(s.get("mode", "race")):
		"free", "lobby":
			return 0
		"scrap":
			return MapGenerator.min_cheese(Config.SCRAP_CHEESE_REF * 2)
		CaptureSystem.MODE:
			return 0   # (no loose cheese: the Giant Cheese Wheels on the pedestals)
	return MapGenerator.min_cheese(int(s.get("goal", 8)))


# ---------------------------------------------------------------- stepping

func _physics_process(delta: float) -> void:
	if auto_step:
		step(delta)


func step(dt: float) -> void:
	## One tick of the match, timed for the server's health lines.
	var t0 := Time.get_ticks_usec()
	_tick(dt)
	if rec != null:
		rec.tick(self)   # (the replay: this tick's block edits in one batch, rat positions at 5 Hz)
	var us := Time.get_ticks_usec() - t0
	perf[0] += us
	perf[1] = maxi(perf[1], us)
	perf[2] += 1


func _simulate_rat(r: Rat, dt: float) -> void:
	## One rat's own move this tick - the same on the authority (bots, the
	## host, offline players) and in an online player's game (their own rat).
	## Only who plays the results differs: here, or the server for everyone.
	if over:
		r.wish = Vector3.ZERO
		r._clear_edges()
	if r.in_barrel >= 0 or r.printing > 0.0 or r.clip_t > 0.0 or r.zip >= 0 or r.held_by >= 0:
		r.gear_t = 0.0      # (a jetpack burst or a slam cut short is over, not kept for later)
		r.slamming = false
	if r.in_barrel >= 0:
		# in a cannon's barrel: still until a teammate fires it; jump climbs out
		var mc := siege.by_uid(r.in_barrel)
		if mc != null:
			siege.pin_passenger(mc, r)
		if r.jump_pressed and not over:
			siege.climb_out(r)
		r._clear_edges()
		r.wish = Vector3.ZERO
		if not replica:
			r.step_timers(dt)
			if r.magnet_t > 0.0:
				_magnet(r, dt)
				r.magnet_fired = false
		return
	if r.printing > 0.0:
		# going through a printer (teleporter): held still until printed out
		r._clear_edges()
		r.wish = Vector3.ZERO
		r.vel = Vector3.ZERO
		if replica:
			r.printing = maxf(0.0, r.printing - dt)   # (our own game counts down too; the server's word comes in a kick)
		else:
			r.step_timers(dt)
		return
	if r.clip_t > 0.0:
		# in a Binder-Clip Catapult's jaws: held still until it throws; Jump breaks free
		r.position = r.clip_at
		r.vel = Vector3.ZERO
		if r.jump_pressed and not over:
			clip_off(r)
		r._clear_edges()
		r.wish = Vector3.ZERO
		if replica:
			r.clip_t = maxf(0.0, r.clip_t - dt)   # (our own game counts down too; the throw comes in a kick)
		else:
			r.step_timers(dt)
		return
	if r.zip >= 0:
		# riding a Clothespin Zip-Line: the pin carries us; Jump lets go
		if replica:
			zip.pin(r)
		if r.jump_pressed and not over:
			zip.dismount(r)
		r._clear_edges()
		r.wish = Vector3.ZERO
		if not replica:
			r.step_timers(dt)
		return
	if r.held_by >= 0:
		# carried: jumping is for breaking free; an online player rides over the carrier
		if replica:
			var carrier := rat_by_id(r.held_by)
			if carrier != null:
				grapple.pin(r, carrier)
		if r.jump_pressed:
			grapple.note_jump(r, time)
		r._clear_edges()   # (a dash pressed up there doesn't wait for the throw)
		if not replica:
			r.step_timers(dt)   # (a replica's timers come from the server)
		return
	var was_slow := r.slow
	if r.bubbles_on:
		r.pool_scrap = menagerie.available(r) - r.scrap
	r.step(dt)
	if not replica:
		_note_snag(r, was_slow)
	if replica:
		if remote != null:   # the server plays these for everyone
			for kind: String in _motion_fx(r):
				remote.note_fx(kind)
				own_motion.emit(r.id, kind)   # (the camera kick can't wait for the echo: by then the rat is blocks past it)
			if r.pounded:
				remote.act("ground_pound", [r.pound_cell])
			if r.wants_bubble:
				remote.act("place_bubble", [r.bubble_cell])
		return
	for kind: String in _motion_fx(r):
		fx.emit(kind, r.position, null)
		menagerie.on_motion(r, kind)
	if r.magnet_t > 0.0:
		_magnet(r, dt)
	if r.wheel_spun != 0:
		fx.emit("pinwheel_spin", Vector3(r.wheel_cell) + Vector3(0.5, 0.5, 0.5), [r.wheel_cell, r.wheel_spun])   # (it stepped onto a Pinwheel)
		r.wheel_spun = 0
	if r.pounded:
		ground_pound(r, r.pound_cell)
	if r.wants_bubble:
		place_bubble(r, r.bubble_cell)


func _tick(dt: float) -> void:
	time += dt
	if not replica:
		_step_jam()
		mapg.step(dt)
		for t in 2:
			bell_cd[t] = maxf(0.0, bell_cd[t] - dt)
	for r in rats:   # (drawn between this tick and the last: Rat.draw_pos)
		r.prev_pos = r.position
		r.smooth_draw = r.net_local if replica else r.net_peer == 0
	if not replica:
		setup_phase.step(dt)
	var crossing := setup_phase.scouts_cross()
	for r in rats:
		r.wall_pass = crossing and r.class_id == "scout"
		if r.emote_t > 0.0 and not over and not replica and _emote_broken(r):
			r.emote_t = 0.0   # any real movement ends an emote at once
		r.emote_t = maxf(0.0, r.emote_t - dt)
		if r.emote_t > 0.0 and not over:
			count(r, "emote_s", dt)
		if not r.on_floor and r.operating < 0 and r.in_barrel < 0 and not over:
			count(r, "air_s", dt)
		if r.scrap_held > r.scrap and not replica:
			r.scrap_held = maxi(0, r.scrap)   # spent before it was banked: that part never counts
	if over and not replica:
		_bots_emote(dt)
	if replica:
		meteors.glide(dt)   # (the server's meteors keep falling between snapshots)
		cats.glide(dt)
		office.glide(dt)
		menagerie.glide(dt)
		zip.glide(dt)
		rube.step(dt)   # (only measures the fans' streams here: the ground may have changed)
	if replica:
		# Only our own rat is simulated here; the server sends the rest.
		for r in rats:
			if r.net_local:
				_simulate_rat(r, dt)
		return
	for r in rats:
		if r.net_peer != 0:
			# a remote player's own game moves this body; we keep its timers.
			# Changed since the server last agreed with their game? Then the
			# server did it between ticks (their respawn request, another
			# player's bonk): NetServer tells them.
			if not r.net_pre.is_empty() and net_state(r) != r.net_pre:
				r.net_dirty = true
			var was_slow := r.slow
			r.step_timers(dt)
			_note_snag(r, was_slow)
			if r.magnet_t > 0.0:   # (their Magnet: the press came in on the input flags)
				_magnet(r, dt)
				r.magnet_fired = false
			r.net_pre = net_state(r)
	if debug_safe >= 0:
		DebugTools.protect(self)
	var pt := Prof.t()
	var held := bots_held()
	if not over and not held:
		for b in bots:
			var bt := Prof.t()
			b.think(dt)
			Prof.peak("bot_worst", Prof.t() - bt)
	elif held:
		for b in bots:   # (frozen where they stand)
			b.rat.wish = Vector3.ZERO
			b.rat.jump_held = false
			b.rat.down_held = false
			b.rat.sprint_held = false
	pt = Prof.lap("m.bots", pt)
	for r in rats:
		if r.net_peer == 0:
			_simulate_rat(r, dt)   # (a remote player's own game moves theirs)
		_check_rat_hazards(r, dt)
		_tele_check(r, dt)
		_check_raid(r, dt)
		_check_eviction(r, dt)
		_check_next_class(r)
	pt = Prof.lap("m.rats", pt)
	if lobby:
		_lobby_step(dt)
	for t in 2:
		var guarded := false
		for r in rats:
			if r.team == t and in_base(r, t):
				guarded = true
				break
		guard_t[t] = guard_t[t] + dt if guarded else 0.0
	zip.step(dt)
	_step_bubbles(dt)
	for cell: Vector3i in tele_charge.keys():
		tele_charge[cell] = maxf(0.0, float(tele_charge[cell]) - dt)
	for cell: Vector3i in squeak_rest.keys():
		squeak_rest[cell] = maxf(0.0, float(squeak_rest[cell]) - dt)
	_step_pickups(dt)
	pt = Prof.lap("m.pickups", pt)
	_step_tnt(dt)
	dynamite.step(dt)
	paperweights.step(dt)
	rube.step(dt)
	windup.step(dt)
	pt = Prof.lap("m.tnt", pt)
	if not setup_phase.active:   # (the match's events wait for the setup phase to end)
		meteors.step(dt)
		cats.step(dt)
		office.step(dt)
	grapple.step(dt)
	extras.step(dt)
	_drop_crumbs()
	siege.step(dt)
	pt = Prof.lap("m.misc", pt)
	if not machines_paused:
		menagerie.step(dt)
	pt = Prof.lap("m.menagerie", pt)
	capture.step(dt)
	moon.step(dt)
	beats.step(dt)
	pt = Prof.lap("m.capture_moon", pt)
	lava.step(dt)
	water.step(dt)
	pt = Prof.lap("m.liquids", pt)
	pings.step(dt)
	Prof.lap("m.pings", pt)
	for i in range(markers.size() - 1, -1, -1):
		markers[i]["ttl"] = float(markers[i]["ttl"]) - dt
		if float(markers[i]["ttl"]) <= 0.0:
			markers.remove_at(i)


static func _motion_fx(r: Rat) -> Array[String]:
	## Effects a rat's own movement set off this step (springs, jetpack, dash,
	## jumps, hard landings). Online, a player's game reports these instead.
	var out: Array[String] = []
	if r.landed_on_spring:
		out.append("spring")
	if r.gear_fired:
		out.append("jetpack")
	if r.dashed:
		out.append("dash")
	if r.jumped:
		out.append("jump")
	if r.double_jumped:
		out.append("double_jump")
	if r.mantled:
		out.append("mantle")
	if r.landed_hard:
		out.append("land")
	if r.splashed_in:
		out.append("splash")
	if r.splashed_out:
		out.append("splash_out")
	if r.shield_raised:
		out.append("shield")
	if r.glide_opened:
		out.append("glide")
	return out


var _crumb_at: Dictionary = {}   # rat id (or -uid of a wind-up) -> where it last dropped a crumb


func _drop_crumbs() -> void:
	## Cheese crumbs: everyone carrying cheese leaves a trail on the ground,
	## one crumb every Config.CRUMB_EVERY blocks, that anyone can follow.
	## Wind-up Decoys and Menagerie machines carrying cheese leave one too.
	## (The view draws them; they're cosmetic.)
	for r in rats:
		_crumb(r.id, r, (r.carried > 0 or capture.carrying(r)) and not r.flying)
	for w in windup.walkers:
		_crumb(-w.uid, w.body, true)
	if menagerie.on:
		for a in menagerie.autos:   # (machines running off with cheese too: follow them to the nest)
			if a.cheese > 0 or _crumb_at.has(-1000000 - a.uid):
				_crumb(-1000000 - a.uid, a, a.cheese > 0 and a.hp > 0.0)


func _crumb(key: int, body: Rat, carrying: bool) -> void:
	if not carrying:
		_crumb_at.erase(key)
		return
	# only on dry ground: hold the count through jumps, falls and swims
	if body.in_water or not world.solid_point(body.position - Vector3(0, 0.12, 0)):
		return
	if not _crumb_at.has(key):
		_crumb_at[key] = body.position    # picked it up: the first crumb comes a few steps on
		return
	if body.position.distance_to(_crumb_at[key]) < Config.CRUMB_EVERY:
		return
	_crumb_at[key] = body.position
	fx.emit("crumb", body.position, null)


func eat_shroom(rat: Rat) -> String:
	## The Mushroom Bag (R): eat one for the mushroom boost.
	if remote != null:
		return remote.act("eat_shroom", [])
	if rat.gear != "shroombag":
		return "You need the Mushroom Bag"
	if rat.shrooms <= 0 and not unlimited():
		return "Your Mushroom Bag is empty - break mushroom blocks to fill it"
	if rat.gear_cd > cd_slack(rat):
		return "wait"
	if not unlimited():
		rat.shrooms -= 1
	rat.shroom_t = Config.SHROOM_BOOST_TIME
	rat.gear_cd = Config.SHROOM_EAT_CD
	fx.emit("shroom", rat.position, rat.id)
	return ""


func raise_shield(rat: Rat) -> bool:
	## Online, a player's game says it raised its shield: the authority checks
	## the gear and cooldown, then raises it here too (bonks are judged here).
	if rat.gear != "shield" or rat.gear_cd > cd_slack(rat) + 0.3:
		return false
	rat.shield_t = Config.SHIELD_TIME
	rat.gear_cd = Config.SHIELD_TIME + Config.SHIELD_COOLDOWN
	return true


static func net_state(r: Rat) -> Array:
	## The parts of a rat that its player's game simulates. When the authority
	## changes any of them (bonk, blast, respawn, trap...) the player is told.
	return [r.position, r.vel, r.stun, r.knock, r.slow, r.stamina, r.flying]


static func wire_aim(aim: Dictionary) -> Dictionary:
	## The parts of an aim a server needs (and NetServer._aim checks).
	var out := {}
	for k: String in ["cell", "normal", "point"]:
		if aim.has(k):
			out[k] = aim[k]
	return out


func cd_slack(r: Rat) -> float:
	## Network jitter allowance on short cooldowns for remote players.
	return 0.08 if r.net_peer != 0 else 0.0


func _note_snag(r: Rat, was_slow: float) -> void:
	if was_slow <= 0.0 and r.slow > 0.0 and Blocks.is_sticky(world.block_at(r.position + Vector3(0, 0.2, 0))):
		fx.emit("sticky_snag", r.position, r.id)   # (a wet splat: an enemy Sticky Trap has them)
		got_you(r, "Sticky Trap!", "glue slows you: jump or dash out of it")


func set_equipped(rat: Rat, gadget: String) -> void:
	if remote != null:
		rat.equipped = gadget
		remote.act("set_equipped", [gadget])
		return
	if gadget == "" or ClassDefs.GADGET_NAME.has(gadget) or (menagerie.sandbox and Sandbox.is_entry(gadget)):
		rat.equipped = gadget


func _lava_touch(r: Rat) -> void:
	## Lava: the first touch bounces you out. A second touch soon after
	## bounces you again, spills what you carry right there, and sends you home.
	siege.release(r)
	count(r, "osha")
	var away := Vector3(r.vel.x, 0, r.vel.z)
	away = -away.normalized() * 3.0 if away.length() > 0.2 else Vector3.ZERO
	r.vel = away + Vector3(0, 11.0, 0)
	r.knock = 0.35
	r.on_floor = false
	r.lava_grace = 0.8
	fx.emit("lava", r.position, null)
	if r.lava_strikes == 0:
		r.lava_strikes = 1
		r.lava_reset = 8.0
		tell(r, "Ouch! Touch the lava again and it's back to base.")
		return
	r.lava_strikes = 0
	drop_everything(r)
	r.lava_home = 0.7
	toast.emit("%s got a hot tail and dropped everything!" % r.display_name, r.team)


func _check_rat_hazards(r: Rat, dt: float) -> void:
	if over:
		return
	var here := world.block_at(r.position + Vector3(0, 0.2, 0))
	if r.lava_home >= 0.0:
		r.lava_home -= dt
		if r.lava_home < 0.0:
			respawn(r)
			return
	r.lava_grace = maxf(0.0, r.lava_grace - dt)
	r.lava_reset = maxf(0.0, r.lava_reset - dt)
	if r.lava_reset <= 0.0:
		r.lava_strikes = 0
	if here == Blocks.LAVA and not r.flying and r.lava_grace <= 0.0 and r.lava_home < 0.0 and not menagerie.downed.has(r.id):
		_lava_touch(r)
		return
	if r.position.y < -4.0:
		respawn(r)
		return
	if Blocks.is_squeaker(here) and not r.flying and Blocks.trap_team(here) != r.team:
		squeak(r, Vector3i(floori(r.position.x), floori(r.position.y + 0.2), floori(r.position.z)), here)
	if Blocks.is_trap(here) and not r.flying:
		var trap_team := 0 if here == Blocks.TRAP_BLUE else 1
		if trap_team != r.team:
			world.set_block(Vector3i(floori(r.position.x), floori(r.position.y + 0.2), floori(r.position.z)), Blocks.AIR)
			r.stun = 1.5
			r.vel = Vector3(0, 4.0, 0)
			knock_loose(r)
			fx.emit("trap", r.position, null)
			got_you(r, "Snap Trap!", "watch for the little lids, or dig them out")
	if r.carried > 0 and not free_mode and not capture.on and in_base(r):
		_deposit(r)
	if scrap_race and r.scrap_held > 0 and in_base(r) and not setup_phase.active:
		_bank_scrap(r)


func _check_eviction(r: Rat, dt: float) -> void:
	## Base Defense: an evicted rat lies dazed for EVICT_DAZE, then is back at
	## its own base; a count is forgotten EVICT_RESET s after the intruder
	## leaves the base it was bonked in.
	if replica or r is Automaton:
		return
	if r.evict_t > 0.0:
		r.evict_t -= dt
		r.stun = maxf(r.stun, r.evict_t)   # (down for the whole wait)
		if r.evict_t <= 0.0:
			r.evict_t = 0.0
			r.evict_hits = 0
			fx.emit("respawn", r.position, null)   # (a poof where it lay, and one where it lands)
			respawn(r)
		return
	if r.evict_hits <= 0:
		return
	if in_base(r, 1 - r.team):
		r.evict_away = 0.0
		return
	r.evict_away += dt
	if r.evict_away >= Config.EVICT_RESET:
		r.evict_hits = 0
		r.evict_away = 0.0


func evictable(target: Rat, by_team: int) -> bool:
	## Is this an intruder a defender's bonk counts against? An enemy rat
	## standing in the bonker's own base, in a real match.
	return not (lobby or free_mode or over or menagerie.on or setup_phase.active) and target.team != by_team \
			and target.evict_t <= 0.0 and in_base(target, by_team)


func _eviction_bonk(rat: Rat, target: Rat, had_loot: bool) -> void:
	## A defender's bonk on an intruder in its base: one more on the count.
	## The EVICT_BONKS-th throws an empty-pawed intruder out. A rat that was
	## holding cheese (or a Giant Wheel) is never sent home with it: that
	## bonk knocks the cheese loose and the count waits one short, so the
	## next empty-pawed bonk does it. Unbanked scrap is dropped first.
	target.evict_away = 0.0
	target.evict_hits = mini(target.evict_hits + 1, Config.EVICT_BONKS)
	if target.evict_hits < Config.EVICT_BONKS:
		return
	if had_loot or target.carried > 0 or capture.carrying(target):
		target.evict_hits = Config.EVICT_BONKS - 1
		return
	if scrap_race and target.scrap_held > 0:
		drop_scrap(target, target.scrap_held, Config.BONK_PICKUP_LOCK)
	target.evict_t = Config.EVICT_DAZE
	target.stun = maxf(target.stun, Config.EVICT_DAZE)
	target.raid_t = 0.0
	fx.emit("evicted", target.position, target.id)
	got_you(target, "Thrown out by %s!" % rat.display_name, "four bonks inside their base send you home: leave before the fourth")


func vault_contested(team: int) -> bool:
	## A defender of `team` stands awake in its own base: raids on its vault
	## are frozen (the raider's card says the vault is locked).
	for d in rats:
		if d.team == team and d.stun <= 0.0 and in_base(d, team):
			return true
	return false


func _check_raid(r: Rat, dt: float) -> void:
	## Vault raid: stand in the ENEMY base for RAID_TIME to lift one banked
	## cheese (their score drops, you carry it). Any defender standing in
	## their own base freezes the raid, and everyone is warned when it starts.
	## The cheese is moved, never created.
	var enemy := 1 - r.team
	if over or free_mode or cheese_in_vault(enemy) <= 0 or r.carried >= r.capacity() or r.stun > 0.0 or r.knock > 0.0 \
			or r.flying or not in_base(r, enemy):
		r.raid_t = 0.0
		return
	if vault_contested(enemy):
		return   # contested: progress is frozen while a defender is home
	if r.raid_t == 0.0:
		toast.emit("ALARM! %s is raiding the %s vault!" % [r.display_name, TEAM_NAMES[enemy]], -1)
		var zone := MapGenerator.base_zone(enemy)
		add_marker(zone.position + Vector3(zone.size.x * 0.5, 2.0, zone.size.z * 0.5), "RAID!", enemy, 8.0)
		fx.emit("alarm", r.position, enemy)
	r.raid_t += dt
	if r.raid_t >= Config.RAID_TIME:
		r.raid_t = 0.0
		if scrap_race:
			vault[enemy] -= 1
		else:
			scores[enemy] -= 1
		r.carried += 1
		tally(r, "stolen")
		score_changed.emit()
		fx.emit("pickup", r.position, r.team)
		fx.emit("vault_loss", MapGenerator.base_center(enemy), enemy)
		toast.emit("%s stole a cheese from the %s vault!" % [r.display_name, TEAM_NAMES[enemy]], -1)


func _deposit(r: Rat) -> void:
	var n := r.carried
	r.carried = 0
	r.vault_cheese = 0
	tally(r, "banked", n)
	if extras.rush_on():
		n *= 2   # (Cheese Rush: every cheese banked now counts twice)
	if scrap_race:
		vault[r.team] += n
	else:
		scores[r.team] += n
	score_changed.emit()
	fx.emit("deposit", r.position, r.team)
	_count_streak(r)
	if menagerie.on:
		toast.emit("%s brought %d cheese home to the vault (%d)." % [r.display_name, n, scores[0]], -1)
	else:
		toast.emit("%s banked %d cheese for %s!  (scrap x%.2f)" % [r.display_name, n, TEAM_NAMES[r.team], multiplier(r.team)], -1)
	_check_win(r.team)


func _count_streak(r: Rat) -> void:
	## A delivery streak: STREAK_COUNT banks inside STREAK_WINDOW seconds earn
	## STREAK_SCRAP spending scrap (never score), a fanfare and a hand note.
	if replica or lobby or free_mode or over:
		return
	var times: Array = _banks.get(r.id, [])
	times = times.filter(func(t: float) -> bool: return time - t <= Config.STREAK_WINDOW)
	times.append(time)
	if times.size() >= Config.STREAK_COUNT:
		times.clear()
		if not unlimited():
			r.scrap += Config.STREAK_SCRAP
		count(r, "streaks")
		fx.emit("streak", r.position, r.team)
		tell(r, "DELIVERY STREAK! %d banks in a row: +%d scrap" % [Config.STREAK_COUNT, Config.STREAK_SCRAP])
	_banks[r.id] = times


func _bank_scrap(r: Rat) -> void:
	## Scrap Race: home with scrap you mined - it counts for the team. (It
	## stays in your pocket to spend; spending it before you bank it means it
	## never counts.)
	var n := mini(r.scrap_held, r.scrap if not unlimited() else r.scrap_held)
	r.scrap_held = 0
	if n <= 0:
		return
	tally(r, "scrapbank", n)
	scores[r.team] += n
	score_changed.emit()
	fx.emit("deposit_scrap", r.position, r.team)
	if n >= 10:
		toast.emit("%s banked %d scrap for %s!" % [r.display_name, n, TEAM_NAMES[r.team]], -1)
	_check_win(r.team)


func match_point() -> bool:
	## The last trip: a team is one good haul from winning, so the music hurries
	## up (MatchBeats.last_trip). Not in the Menagerie, the lobby or a free match.
	return beats.last_trip(0) or beats.last_trip(1)


static func points_to_show(points: int, to_goal: int, mode: String) -> int:
	## A score as every screen shows it. The last bank can bring in more than was
	## needed (3 cheese when 1 short), and "9" in a race to 8 reads as a mistake,
	## so the goal is the most a race shows. The real score is never touched.
	return mini(points, to_goal) if to_goal > 0 and mode in ["race", "scrap", "capture_the_cheese"] else points


func shown_points(team: int) -> int:
	return scores[team] if free_mode or menagerie.on else points_to_show(scores[team], goal, "race")


func _check_win(team: int) -> void:
	if menagerie.on:
		return   # (the Menagerie is won by surviving the nights: MenagerieSystem)
	if scores[team] >= goal and not over:
		over = true
		winner = team
		won.emit(team)
		Log.info("match won by %s at t=%.1fs, score %d-%d" % [TEAM_NAMES[team], time, scores[0], scores[1]])


# ---------------------------------------------------------------- digging

func _mark_placed(rat: Rat, cell: Vector3i) -> void:
	## A player built here: their team's bots leave it alone.
	if rec != null and rat != null:
		rec.claim(cell, rat.id)
	if rat != null and not rat.is_bot:
		placed_team[cell] = rat.team


func built_by_team(cell: Vector3i) -> int:
	## The team whose player built the block here, or -1 (the map's own, or a bot's).
	return int(placed_team.get(cell, -1))


const _SIX: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


func bot_spares(cell: Vector3i, team: int) -> bool:
	## Whether a bot on `team` must leave the block in `cell` alone - never
	## break it, dig it out or build a gizmo over it - so players never find
	## their own bots taking their work apart. That is: anything a teammate
	## player built; the block anything of theirs rests on (the floor under
	## their trap, belt, highway or wall); the block their wall-mounted gizmo,
	## clothesline pin or paperweight hangs from; and the team's machines and
	## sentries. The one rule BotBrain, BotPath and try_dig all keep.
	if built_by_team(cell) == team:
		return true
	if not placed_team.is_empty():
		for d: Vector3i in _SIX:
			var n := cell + d
			if built_by_team(n) != team:
				continue
			if d.y == 1:
				return true   # (something of theirs stands on it)
			var nid := world.get_cell(n)
			if Blocks.mat_of(nid) == "" and not Blocks.is_paint(nid):
				return true   # (a gizmo of theirs is fixed to it)
	var mc: Variant = siege.machines.get(cell)
	if mc != null and int(mc.team) == team:
		return true
	return menagerie.on and team == 0 and menagerie.sentries.has(cell)


func teammate_dug(cell: Vector3i, team: int) -> bool:
	## A hole a player on `team` dug on purpose (their shaft, moat or tunnel):
	## their bots don't fill it in unless they are stuck in it.
	return int(dug_team.get(cell, -1)) == team


func _note_dug(rat: Rat, cell: Vector3i) -> void:
	if rat != null and not rat.is_bot and world.get_cell(cell) == Blocks.AIR:
		dug_team[cell] = rat.team


func try_dig(rat: Rat, cell: Vector3i) -> bool:
	if over or rat.stun > 0.0 or rat.dig_cd > cd_slack(rat):
		return false
	if remote != null:
		rat.dig_cd = rat.dig_interval()
		rat.play_action("dig", 0.28)
		remote.act("try_dig", [cell])
		return true
	if not VoxelWorld.in_bounds(cell):
		return false
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
		return false
	var id := world.get_cell(cell)
	if Blocks.TARGETABLE[id] == 0:
		return false
	if rat.net_peer != 0 and not sees_cell(rat.eye(), cell):
		return false   # (an online player's dig: the block has to be in view, not behind a wall)
	if rat.is_bot and bot_spares(cell, rat.team):
		return false   # (bots never break what their own team's players built, or what holds it up)
	rat.dig_cd = rat.dig_interval()
	rat.play_action("dig", 0.28)
	if world.jam.has(cell) and tape_team(cell) == rat.team:
		wipe_jam(cell)   # (one bonk from its own team wipes the Grape Jam off: the gizmo is not hurt)
		return true
	if lobby and lobby_props.has(cell):
		fx.emit("clang", Vector3(cell), id)   # part of the playground
		return false
	var layer := world.layered_gate(cell)
	if layer >= 0 and layer != rat.team:
		fx.emit("clang", Vector3(cell), id)   # the gadget is behind the other team's gate
		return false
	if id == Blocks.TNT:
		light_tnt(cell, 2.0)
		return true
	if _take_back(rat, cell, id):
		return true
	if Blocks.is_gate(id):
		if Blocks.gate_team(id) == rat.team:
			world.set_block(cell, Blocks.AIR)
			_give_gadget(rat, "gate", 1)
			fx.emit("break", Vector3(cell), id)
			return true
		fx.emit("clang", Vector3(cell), id)
		return false
	if Blocks.is_team_block(id) and not Blocks.solid_for(id, rat.team):
		fx.emit("clang", Vector3(cell), id)   # the other team's block: untouchable
		return false
	if Blocks.is_machine(id):
		var why := siege.try_pickup(rat, cell)
		if why != "":
			tell(rat, why)   # (the digger's own hand note, not the whole team's)
			fx.emit("clang", Vector3(cell), id)
			return false
		return true
	if Blocks.HITS[id] == 0:
		fx.emit("clang", Vector3(cell), id)
		return false
	var power := 99 if free_mode else 1
	if damage_block(rat, cell, power):
		_note_dug(rat, cell)
	_brush(rat, cell, int(rat.cls["brush"]), power)
	return true


const SEE_SPOTS: Array[Vector2] = [Vector2.ZERO, Vector2(0.36, 0.36), Vector2(-0.36, 0.36), Vector2(0.36, -0.36), Vector2(-0.36, -0.36)]


func sees_cell(eye: Vector3, cell: Vector3i) -> bool:
	## Can a rat with its eye here see any face of this block? The server asks
	## before an online player's dig lands, so a changed game cannot dig
	## through walls. Five spots on each face turned toward the eye are tried
	## (a block half behind a pillar still counts); glass, water, gadgets and
	## chiselled holes do not hide it (VoxelWorld.line_of_sight). An eye inside
	## the block's own cell (a ladder, a trap, a belt underfoot) always sees it.
	var mid := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	var to_eye := eye - mid
	if absf(to_eye.x) <= 0.5 and absf(to_eye.y) <= 0.5 and absf(to_eye.z) <= 0.5:
		return true
	for axis in 3:
		if absf(to_eye[axis]) <= 0.5:
			continue   # (this pair of faces is edge-on to the eye)
		var n := Vector3.ZERO
		n[axis] = signf(to_eye[axis])
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis + 1) % 3] = 1.0
		v[(axis + 2) % 3] = 1.0
		var cover := world.get_cell(cell + Vector3i(n))
		if Blocks.OPAQUE[cover] == 1 and not world.has_micro(cell + Vector3i(n)):
			continue   # (this face is buried under another block)
		for s: Vector2 in SEE_SPOTS:
			if world.line_of_sight(eye, mid + n * 0.52 + u * s.x + v * s.y):
				return true
	return false


func _brush(rat: Rat, cell: Vector3i, brush: int, power: int) -> void:
	## Wide dig around a cell. Only chews natural terrain (never gadgets or
	## cheese) and never the floor under the digger unless they aim downward.
	var feet_y := rat.feet_cell().y
	for dx in range(-brush, brush + 1):
		for dy in range(-brush, brush + 1):
			for dz in range(-brush, brush + 1):
				if dx == 0 and dy == 0 and dz == 0:
					continue
				var c := cell + Vector3i(dx, dy, dz)
				if c.y < feet_y and cell.y >= feet_y:
					continue
				var nid := world.get_cell(c)
				if nid == Blocks.DIRT or nid == Blocks.GRASS or nid == Blocks.STONE or nid == Blocks.LEAVES:
					if rat.is_bot and bot_spares(c, rat.team):
						continue   # (a bot's wide dig never chews a teammate's wall)
					if damage_block(rat, c, power):
						_note_dug(rat, c)


func damage_block(rat: Rat, cell: Vector3i, power: int, quiet := false) -> bool:
	## Shared excavation rule for paws, blasts, cannonballs, cranes and blades.
	## Returns true when the block broke.
	var id := world.get_cell(cell)
	var hits := hits_for(rat, cell, id)
	if hits <= 0 or power <= 0 or not VoxelWorld.in_bounds(cell):
		return false
	if id == Blocks.SPAWNER and rat != null:
		menagerie.nest_hit(rat, cell)   # (the machines round it come to defend it)
	if lobby and lobby_props.has(cell):
		return false   # the playground's fixtures stay put
	var layer := world.layered_gate(cell)
	if layer >= 0 and (rat == null or rat.team != layer):
		return false   # only the gate's own team can take a gadget out of it
	var total := int(world.damage.get(cell, 0)) + power
	if total < hits:
		world.damage[cell] = total
		if not quiet:
			fx.emit("hit", Vector3(cell), {"id": id, "ratio": float(total) / float(hits)})
		return false
	var refund := _refund_due(rat, cell, id)   # (worked out first: breaking it forgets whose it was)
	# (one payout a break: when the builder is refunded, the breaker does not
	# also pocket the gizmo, or two players could mint scrap between them)
	_break(rat, cell, id, quiet, not refund.is_empty())
	if not refund.is_empty():
		var builder: Rat = refund[0]
		builder.scrap += int(refund[1])
		fx.emit("refund", Vector3(cell) + Vector3(0.5, 0.5, 0.5), builder.id)
		tell(builder, "+%d SCRAP REFUNDED (GIZMO BROKEN)" % int(refund[1]))
	return true


static func gizmo_item(id: int) -> String:
	## The Workshop item a gizmo block is ("" when it is no gizmo).
	if not Blocks.tapeable(id):
		return ""
	if Blocks.is_teleporter(id):
		return "teleporter"
	if id == Blocks.ZIP_ANCHOR:
		return "zipline"
	var drop := Blocks.drop(id)
	return drop.substr(5) if drop.begins_with("item:") else ""


static func gizmo_price(id: int) -> int:
	## What one of that gizmo costs at the Workshop (a pack's price shared out, at least 1).
	var item := ClassDefs.shop_item(gizmo_item(id))
	if item.is_empty():
		return 0
	return maxi(1, roundi(float(item["cost"]) / float(maxi(1, int(item.get("qty", 1))))))


func _free_cap(rat: Rat, cell: Vector3i) -> void:
	## "Free Gizmos": this rat just stood a free gizmo in `cell`. It keeps
	## FREE_GIZMO_CAP of them; one more and its oldest pops (gone, nothing
	## handed back), so a 16-a-side match stays light.
	var mine: Array = free_fifo.get(rat.id, [])
	var kept: Array = []
	for e: Array in mine:
		var c: Vector3i = e[0]
		if c != cell and world.get_cell(c) == int(e[1]) and int(gizmo_owner.get(c, rat.id)) == rat.id:
			kept.append(e)   # (still standing, still this rat's)
	kept.append([cell, world.get_cell(cell)])
	while kept.size() > free_gizmo_cap():
		var old: Array = kept.pop_front()
		var c: Vector3i = old[0]
		fx.emit("gizmo_pop", Vector3(c) + Vector3(0.5, 0.5, 0.5), int(old[1]))
		_break(null, c, int(old[1]))
	free_fifo[rat.id] = kept


func free_standing(rat: Rat) -> int:
	## How many free gizmos this rat has standing (the HUD and tests).
	var n := 0
	for e: Array in free_fifo.get(rat.id, []):
		if world.get_cell(e[0]) == int(e[1]):
			n += 1
	return n


func refund_price(id: int) -> int:
	## What one of that gizmo cost in THIS match (the Workshop Sale and the
	## other price rules applied; 0 when it was free): what a refund pays.
	var item_id := gizmo_item(id)
	var item := ClassDefs.shop_item(item_id)
	if item.is_empty():
		return 0
	var pack := match_cost(item_id, int(item["cost"]))
	return 0 if pack <= 0 else maxi(1, roundi(float(pack) / float(maxi(1, int(item.get("qty", 1))))))


func gizmo_builder(cell: Vector3i) -> Rat:
	## The rat who built the gizmo in `cell` (null: nobody still in the match).
	var id := world.get_cell(cell)
	if id == Blocks.ZIP_ANCHOR:
		return rat_by_id(zip.owner_of(cell))
	if Blocks.is_teleporter(id):
		return rat_by_id(int(tele_owner.get(cell, -1)))
	return rat_by_id(int(gizmo_owner.get(cell, -1)))


func _refund_due(rat: Rat, cell: Vector3i, id: int) -> Array:
	## [builder, scrap] when this break earns the gizmo's builder its price
	## back: a team's gizmo broken by the other side (an enemy rat or bot,
	## their blast or siege machine, a Menagerie machine). Never its own
	## team's doing (they get the gizmo itself back), so it can't be farmed.
	if unlimited() or lobby or over or int(rulez["refund_pct"]) <= 0:
		return []
	if id == Blocks.ZIP_ANCHOR and not zip.has_pin(cell):
		return []   # (a lone first pin: the line is paid for with its second)
	var side := tape_team(cell)
	if side < 0 or side == (rat.team if rat != null else hit_team):
		return []
	var builder := gizmo_builder(cell)
	var price := roundi(refund_price(id) * Config.GIZMO_REFUND * float(rulez["refund_pct"]) / 100.0)
	if builder == null or builder.team != side or price <= 0:
		return []
	return [builder, price]


func gizmo_hit(cell: Vector3i, power: int, vs_gizmo: int) -> int:
	## A siege machine's dig hits on `cell`: a team's gizmo takes `vs_gizmo`
	## (the Scrap Cannon, Wrecking Crane and Bulldozer are what you bring to a
	## line of 12- and 24-hit gizmos), anything else the usual `power`.
	return maxi(power, vs_gizmo) if tape_team(cell) >= 0 else power


func _steer_pass(p: Pickup, dt: float) -> void:
	## A relay pass in the air bends a little toward its catcher (a light
	## magnetic pull: a moving teammate is still caught, a bad throw still misses).
	var mate := rat_by_id(p.relay_to)
	if mate == null or (mate.team != p.from_team and not p.yank):
		p.relay_to = -1
		return
	var to := mate.center() - p.pos
	var flat := Vector2(to.x, to.z)
	var hv := Vector2(p.vel.x, p.vel.z)
	if flat.length() < 0.2:
		return
	var want := flat.normalized() * maxf(hv.length(), 3.0)
	hv = hv.lerp(want, clampf(Config.RELAY_ASSIST * dt, 0.0, 1.0))
	p.vel.x = hv.x
	p.vel.z = hv.y
	if to.y > 0.5 and p.vel.y < 0.0 and flat.length() < 3.0:
		p.vel.y += Config.RELAY_ASSIST * 2.0 * dt   # (a catcher up on a spring: it floats up to meet them)


func _pickup_wall_springs(p: Pickup) -> void:
	## A wall spring shoves a loose pickup lying or passing beside one of its
	## four side faces with the very kick it gives rats (Rat.wall_kick):
	## straight out of that face, plus a hop, keeping little of its motion
	## along the face, so a kick off the end of a belt lands in one lane.
	if p.wall_cd > 0.0:
		return
	var c := Vector3i(p.pos.floor())
	for side: Vector3i in Blocks.SIDES:
		var w := c + side
		if world.live(w) != Blocks.WALL_SPRING:
			continue
		p.vel = Rat.wall_kick(Vector3(-side.x, 0, -side.z))   # straight out of the face it is beside
		p.wall_cd = 0.5
		p.skid = false
		fx.emit("spring", p.pos, null)
		CheeseExpress.touch(self, p, w, int(gizmo_team.get(w, -1)))
		return


func _strip_turn(p: Pickup, cell: Vector3i, id: int) -> void:
	## Loose cheese crossing a Paper-Towel Elbow. When it reaches the middle of
	## the square it is turned, keeping its speed (at least a belt's), and
	## sent out the way the elbow faces. Before the middle it rolls on freely.
	var hv := Vector2(p.vel.x, p.vel.z)
	var mid := Vector2(cell.x + 0.5, cell.z + 0.5)
	var rel := Vector2(p.pos.x, p.pos.z) - mid
	var speed := hv.length()
	if speed > 0.3 and rel.dot(hv / speed) < -0.05:
		return   # (not at the middle yet)
	var team := int(gizmo_team.get(cell, -1))
	if Blocks.is_elbow(id):
		var out := Blocks.elbow_dir(id)
		var o2 := Vector2(out.x, out.z)
		var s := maxf(speed, Config.CONVEYOR_SPEED)
		if hv.dot(o2) < s - 0.01:
			fx.emit("elbow_turn", p.pos, out)
		p.vel.x = out.x * s
		p.vel.z = out.z * s
		p.coast = true   # (out of the tube's mouth it rolls on a little: the corner costs no momentum)
		if absf(out.x) > 0.5:
			p.pos.z = cell.z + 0.5   # (centred in the tube's mouth)
		else:
			p.pos.x = cell.x + 0.5
		CheeseExpress.touch(self, p, cell, team)
		return


func _pinwheel_carry(p: Pickup, cell: Vector3i, id: int, dt: float) -> void:
	## Loose cheese on a Pinwheel: a conveyor that runs across the way it
	## faces. The cheese is carried to the left of that, the next one to the
	## right, then left again (one choice a visit), so one feed splits into
	## two lanes. The very carry a rat gets (Rat._wheel_way).
	if p.wheel != cell:
		p.wheel = cell
		var right := bool(world.wheel_flip.get(cell, false))
		world.wheel_flip[cell] = not right
		p.wheel_dir = Blocks.pinwheel_way(id, right)
		fx.emit("pinwheel_spin", Vector3(cell) + Vector3(0.5, 0.5, 0.5), [cell, 1 if right else -1])
		CheeseExpress.touch(self, p, cell, int(gizmo_team.get(cell, -1)))
	var belt := p.wheel_dir * Config.CONVEYOR_SPEED
	p.coast = true   # (carried off its side, it rolls on a little, like off a belt's end)
	var hv := Vector2(p.vel.x, p.vel.z).move_toward(Vector2(belt.x, belt.z), Config.CONVEYOR_GRIP * dt)
	p.vel.x = hv.x
	p.vel.z = hv.y


func _belt_magnet(p: Pickup, dt: float) -> bool:
	## Loose cheese (plain or Moon) resting or rolling slowly within CHEESE_BELT_REACH of a
	## conveyor belt in its own layer drifts sideways onto the nearest one, so a
	## belt laid beside it (not exactly under it) still takes it. Only from the
	## belt's sides: never across a gap off either end (a gap in a line is the
	## player's to fill), never through a wall, never while it flies.
	## True while it is pulling.
	if (p.kind != "cheese" and not MoonCheese.is_moon(p.kind)) or p.vel.y > 0.5:
		return false
	var hv := Vector2(p.vel.x, p.vel.z)
	if hv.length() > Config.CONVEYOR_SPEED + 0.5:
		return false   # (thrown or launched: it goes where it was sent)
	var foot := Vector3(p.pos.x, p.pos.y - 0.15, p.pos.z)
	if world.belt_under(foot).y >= 0:
		return false   # (already on a belt: the belt moves it)
	if not world.solid_point(foot - Vector3(0, 0.1, 0)):
		return false   # (falling: only something lying on the ground is pulled)
	var layer := floori(foot.y + 0.02)
	var best := Vector3i(-1, -1, -1)
	var best_d := INF
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			var c := Vector3i(floori(p.pos.x) + dx, layer, floori(p.pos.z) + dz)
			if not world.is_belt(c) or not Blocks.is_conveyor(world.live(c)):
				continue   # (no belt there, or one gummed up with Grape Jam)
			var near := Vector2(clampf(p.pos.x, c.x, c.x + 1.0), clampf(p.pos.z, c.z, c.z + 1.0))
			var d := near.distance_to(Vector2(p.pos.x, p.pos.z))
			if d > Config.CHEESE_BELT_REACH or d >= best_d:
				continue
			var dir := Blocks.conveyor_dir(world.get_cell(c))
			var rel := Vector2(p.pos.x - (c.x + 0.5), p.pos.z - (c.z + 0.5))
			if absf(rel.dot(Vector2(dir.x, dir.z))) > 0.5:
				continue   # (only from the side: off either end it is a gap in a line, which a player fills)
			if world.solid_point(Vector3((p.pos.x + c.x + 0.5) * 0.5, p.pos.y, (p.pos.z + c.z + 0.5) * 0.5)):
				continue   # (a wall between them)
			best = c
			best_d = d
	if best.y < 0:
		return false
	var to := Vector2(best.x + 0.5 - p.pos.x, best.z + 0.5 - p.pos.z)
	var want := to.normalized() * minf(Config.CHEESE_BELT_PULL, maxf(to.length() * 6.0, 1.0))
	hv = hv.move_toward(want, Config.CHEESE_BELT_ACCEL * dt)
	p.vel.x = hv.x
	p.vel.z = hv.y
	return true


func _onto_spring(p: Pickup, hit: Vector3) -> float:
	## A loose pickup rolling along the ground into the side of a spring, an
	## Angle Spring or a Binder-Clip Catapult goes up onto it, the way a rat
	## steps up onto one, keeping its speed; standing on it, it bounces next step
	## (see the pickup loop), or the catapult's jaws catch it (so a belt can feed one).
	## The height it goes up to, or -1 when `hit` is no such gizmo.
	var c := Vector3i(hit.floor())
	var id := world.live(c)
	if (id != Blocks.SPRING and not Blocks.is_angle_spring(id) and not Blocks.is_catapult(id)) or p.vel.y > 0.5 or c.y != floori(p.pos.y - 0.1):
		return -1.0
	if world.solid_point(Vector3(hit.x, c.y + 1.2, hit.z)):
		return -1.0   # (something on top of it: it's just a wall)
	return c.y + 1.15


func hits_for(rat: Rat, cell: Vector3i, id: int) -> int:
	## Dig hits a block takes from this rat (null = a blast or machine). Placed
	## traps are quick for their own team to clear and tough for everyone else.
	## Reinforcing Tape multiplies them for everyone but its own team.
	var hits := int(Blocks.HITS[id])
	var fragile := bool(rulez["fragile_world"])
	var tough := float(rulez["block_toughness"]) / 100.0
	if fragile and hits > 0:
		hits = 1   # Fragile World: everything breaks in one hit (bases and bedrock still don't)
	elif Blocks.is_placed_trap(id) or Blocks.is_teleporter(id):
		var owner := int(trap_owner.get(cell, Blocks.tele_team(id) if Blocks.is_teleporter(id) else Blocks.trap_team(id)))
		hits = Config.TRAP_HITS_OWN if rat != null and owner >= 0 and rat.team == owner else Config.TRAP_HITS_ENEMY
	elif hits > 0 and not is_equal_approx(tough, 1.0):
		hits = maxi(1, ceili(hits * tough - 0.001))   # the Terrain Durability rule (50% is Paper-Thin Walls)
	# a team's gizmo: its own team takes it back with the usual hit or two;
	# the other team needs the Gizmo Durability rule's hits (12), twice that
	# taped, or can't break it at all (Indestructible Gizmos: blasts and
	# machines can't either). Fragile World folds gizmos in one hit unless
	# one of those two rules was changed.
	var enemy_hits := int(rulez["gizmo_hits"])
	var unbreakable := bool(rulez["gizmo_unbreakable"])
	var own_rule := unbreakable or enemy_hits != Config.GIZMO_HITS_ENEMY
	var side := tape_team(cell) if hits > 0 and (not fragile or own_rule) else -2
	if side >= 0:
		var taped := reinforced.has(cell)
		if rat != null and rat.team == side:
			return 1 if fragile else hits
		if unbreakable:
			return 0
		if rat != null:
			return ceili(enemy_hits * (Config.TAPE_ENEMY_MULT if taped else 1.0))
		# Blasts and Menagerie machines break a bare one as they always did
		# (tape makes it outlast one Mobile TNT), in step with the rule: half
		# the hits for the other team means half for a blast, and so on.
		var share := float(enemy_hits) / float(Config.GIZMO_HITS_ENEMY)
		if taped:
			hits = maxi(Config.GIZMO_TAPED_BLAST, ceili(hits * Config.TAPE_BLAST_MULT))
		return maxi(1, ceili(hits * share - 0.001)) if not is_equal_approx(share, 1.0) else hits
	if hits > 0 and reinforced.has(cell) and (rat == null or rat.team != int(reinforced[cell])):
		hits = ceili(hits * (Config.TAPE_BLAST_MULT if rat == null else Config.TAPE_ENEMY_MULT))
	return hits


func _break(rat: Rat, cell: Vector3i, id: int, quiet := false, refunded := false) -> void:
	# A carved block is only worth the microvoxels still in it; paint dabs in
	# it were paid in dirt and come back as dirt.
	var carved := world.micro_count(cell) if world.has_micro(cell) else -1
	var dabs := 0
	if carved >= 0:
		var mk: PackedByteArray = world.micro[cell]
		dabs = mk.size() - mk.count(0) - mk.count(1)
	var was_by := edit_by
	if rat != null:
		edit_by = rat.id   # (the replay tints the tunnel by who dug it)
	world.set_block(cell, Blocks.AIR)
	edit_by = was_by
	tnt.erase(cell)
	if not quiet:
		fx.emit("break", Vector3(cell), id)
	var drop := Blocks.drop(id)
	tally(rat, "blocks")
	if rat != null and int(rat.stats.get("banked", 0)) == 0:
		count(rat, "tunnel")
	if drop == "cheese":
		spawn_pickup("cheese", Vector3(cell) + Vector3(0.5, 0.3, 0.5), Vector3(0, 2.5, 0))
		tally(rat, "mined")
	elif rat == null:
		return
	if id == Blocks.PAPER_SNOW:
		office.paperclip(rat, cell)   # (a stray paperclip in the paper snow: +1 scrap, now and then)
	if id == Blocks.SHROOM_CAP or id == Blocks.SHROOM_STEM:
		if rat.gear == "shroombag":
			# wearing the Mushroom Bag: it goes in the bag, to eat later
			if rat.shrooms < Config.SHROOM_BAG_MAX:
				rat.shrooms += 1
				fx.emit("pickup", rat.position, "shroom")
		else:
			# mushrooms: a burst of speed and quick stamina for a few seconds
			if rat.shroom_t <= 0.0:
				fx.emit("shroom", rat.position, rat.id)
			rat.shroom_t = Config.SHROOM_BOOST_TIME
	if drop == "scrap":
		var gain := roundi(Config.BASE_SCRAP_PER_BLOCK * multiplier(rat.team))
		gain = maxi(1, roundi(gain * float(rulez["scrap_mult"])))   # (the Scrap Multiplier rule; 3x was Scrap Rush)
		rat.scrap += gain
		if scrap_race:
			rat.scrap_held += gain   # carried until you get it home
		tally(rat, "scrap", gain)
		fx.emit("scrap", Vector3(cell), gain)
	elif drop.begins_with("mat:"):
		var m := drop.substr(4)
		if carved >= 0:
			_refund_micro(rat, m, carved - dabs)
			if dabs > 0:
				_refund_micro(rat, "dirt", dabs)
		else:
			rat.mats[m] = mini(int(rat.mats[m]) + 1, 99)
	elif drop.begins_with("item:") and not refunded:
		_give_gadget(rat, drop.substr(5), 1)


func _give_gadget(rat: Rat, gadget: String, n: int) -> void:
	var have := int(rat.gadgets.get(gadget, 0))
	if have + n > Config.STACK_MAX and not unlimited():
		tell(rat, "Pack full: %s x%d" % [String(ClassDefs.GADGET_NAME.get(gadget, gadget)), Config.STACK_MAX])
	rat.gadgets[gadget] = mini(have + n, Config.STACK_MAX)
	if rat.equipped == "":
		rat.equipped = gadget


# ---------------------------------------------------------------- placing

func base_guarded(cell: Vector3i, margin := 0.5) -> bool:
	## MapGenerator.in_any_base, where there are bases: the flat build plot has
	## none.
	return MapGenerator.in_any_base(cell, margin) and not (free_mode and not has_bases())


func has_bases() -> bool:
	return world.get_cell(MapLayout.base[0] + Vector3i.DOWN) == Blocks.BASE_BLUE


func can_place_at(rat: Rat, cell: Vector3i, block: int, reach := -1.0, replace := false) -> String:
	## Returns "" when legal, otherwise a short human-readable reason.
	## `replace` is for gadgets laid INTO an existing floor block.
	if over:
		return "Match is over"
	if rat.stun > 0.0:
		return "Can't do that right now"
	if not VoxelWorld.in_bounds(cell) or cell.y < 1:
		return "Out of bounds"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > (reach if reach > 0.0 else Config.DIG_REACH + 1.5):
		return "Too far"
	if lobby and lobby_props.has(cell):
		return "That's part of the playground"
	var cur := world.get_cell(cell)
	if not replace and cur != Blocks.AIR and cur != Blocks.WATER and cur != Blocks.LAVA:
		return "Space is occupied"
	# (the ring of cells round a base is protected too, so nobody walls one
	# shut; a belt, Elbow or Pinwheel lies flat and walls nothing, so it may
	# go right up to the edge and hand its cheese straight in)
	if base_guarded(cell, 0.0 if Blocks.is_strip(block) else 0.5):
		return "Bases are protected"
	if replace:
		return ""
	for r in rats:
		if Blocks.solid_for(block, r.team) and r.overlaps_cell(cell):
			return "A rat is in the way"
	return ""


func try_place_mat(rat: Rat, cell: Vector3i, mat: String) -> String:
	if remote != null:
		if ClassDefs.MAT_BLOCK.has(mat) and (unlimited() or int(rat.mats.get(mat, 0)) > 0) and can_place_at(rat, cell, ClassDefs.MAT_BLOCK[mat]) == "":
			rat.play_action("build", 0.3)   # (your own paws move at once)
		return remote.act("try_place_mat", [cell, mat])
	if not ClassDefs.MAT_BLOCK.has(mat):
		return "Unknown material"
	if not unlimited() and int(rat.mats.get(mat, 0)) <= 0:
		return "No %s left - dig some first" % mat
	var block: int = ClassDefs.MAT_BLOCK[mat]
	var why := can_place_at(rat, cell, block)
	if why != "":
		return why
	if not unlimited():
		rat.mats[mat] = int(rat.mats[mat]) - 1
	world.set_block(cell, block)
	_mark_placed(rat, cell)
	rat.play_action("build", 0.3)
	tally(rat, "placed")
	fx.emit("place", Vector3(cell), block)
	return ""


func try_place_paint(rat: Rat, cell: Vector3i, color: int) -> String:
	## A full block in one of the palette colours (glass included). Painted
	## blocks are dyed dirt: each costs one dirt, or one stone when you have no
	## dirt, and digging one gives a dirt back.
	if remote != null:
		if (unlimited() or paint_material(rat) != "") and can_place_at(rat, cell, Blocks.PAINT_0) == "":
			rat.play_action("build", 0.3)
		return remote.act("try_place_paint", [cell, color])
	if color < 0 or color >= Blocks.PALETTE_SIZE:
		return "Unknown colour"
	var pay := paint_material(rat)
	if not unlimited() and pay == "":
		return "Painted blocks are made from dirt or stone - dig some first"
	var block := Blocks.PAINT_0 + color
	var why := can_place_at(rat, cell, block)
	if why != "":
		return why
	if not unlimited():
		rat.mats[pay] = int(rat.mats[pay]) - 1
	world.set_block(cell, block)
	_mark_placed(rat, cell)
	rat.play_action("build", 0.3)
	tally(rat, "placed")
	fx.emit("place", Vector3(cell), block)
	return ""


func try_paint_block(rat: Rat, cell: Vector3i, color: int) -> String:
	## Left click with the Paint slot: dye the block you hit. Dirt and grass
	## become a painted block (same toughness, still gives a dirt back);
	## painted blocks and glass just change colour. Free, at dig speed.
	if over or rat.stun > 0.0 or rat.dig_cd > cd_slack(rat):
		return "wait"
	if lobby and lobby_props.has(cell):
		return "That's part of the playground"
	if remote != null:
		rat.dig_cd = 1.0 / Config.DIG_RATE
		rat.play_action("build", 0.25)
		return remote.act("try_paint_block", [cell, color])
	if color < 0 or color >= Blocks.PALETTE_SIZE:
		return "Unknown colour"
	if not VoxelWorld.in_bounds(cell) or (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
		return "Too far"
	var id := world.get_cell(cell)
	if not paintable(cell):
		return "Only dirt, painted blocks and glow crystals take paint" if not world.has_micro(cell) else "Carved blocks keep their own colours - use the chisel to add paint"
	if base_guarded(cell, 0.5):
		return "Bases are protected"
	if world.layered_gate(cell) >= 0:
		return "That is inside a gate"
	rat.dig_cd = 1.0 / Config.DIG_RATE
	var block := Blocks.crystal_for(color) if Blocks.is_crystal(id) else Blocks.PAINT_0 + color
	if block == id:
		return ""
	world.set_block(cell, block)
	_mark_placed(rat, cell)
	rat.play_action("build", 0.25)
	fx.emit("place", Vector3(cell), block)
	return ""


func paintable(cell: Vector3i) -> bool:
	## Left-click paint only recolours dirt-strength blocks (dirt, grass and
	## painted blocks), so it can never make a block weaker or stronger, and
	## dyes glow crystals (a crystal stays a crystal, in the nearest colour).
	var id := world.get_cell(cell)
	return (id == Blocks.DIRT or id == Blocks.GRASS or Blocks.is_paint(id) or Blocks.is_crystal(id)) and not world.has_micro(cell)


func paint_material(rat: Rat, micro := 0) -> String:
	## What a painted block (or `micro` painted microvoxels) is paid with:
	## dirt first, stone when out of dirt. "" when the rat has neither.
	if micro > 0:
		if _micro_available(rat, "dirt") >= micro:
			return "dirt"
		return "stone" if _micro_available(rat, "stone") >= micro else ""
	if int(rat.mats.get("dirt", 0)) > 0:
		return "dirt"
	return "stone" if int(rat.mats.get("stone", 0)) > 0 else ""


func hit_gate(cell: Vector3i, amount: int) -> void:
	## Gates have their own toughness: Config.GATE_HP wrecking-ball hits, or two TNT blasts.
	gate_damage[cell] = int(gate_damage.get(cell, 0)) + amount
	if int(gate_damage[cell]) < Config.GATE_HP:
		var gid := world.get_cell(cell)
		fx.emit("hit", Vector3(cell), {"id": gid if Blocks.is_gate(gid) else (Blocks.GATE_BLUE if world.gate_at(cell) == 0 else Blocks.GATE_RED),
			"ratio": float(gate_damage[cell]) / float(Config.GATE_HP)})   # cracks show how close it is to breaking
	if int(gate_damage[cell]) >= Config.GATE_HP:
		gate_damage.erase(cell)
		var id := world.get_cell(cell)
		world.set_gate_layer(cell, -1)   # a broken gate takes whatever it held with it
		world.set_block(cell, Blocks.AIR)
		fx.emit("break", Vector3(cell), id)


static func _flat(v: Vector3) -> Vector3i:
	## The nearest of the four flat directions.
	if absf(v.x) >= absf(v.z):
		return Vector3i(1 if v.x >= 0.0 else -1, 0, 0)
	return Vector3i(0, 0, 1 if v.z >= 0.0 else -1)


func _belt_feeder(cell: Vector3i) -> Vector3i:
	## The way a neighbouring conveyor runs into `cell` (zero if none does).
	for h: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var id := world.get_cell(cell - h)
		if Blocks.is_conveyor(id) and Vector3i(Blocks.conveyor_dir(id)) == h:
			return h
	return Vector3i.ZERO


func snap_conveyor(cell: Vector3i, facing: Vector3) -> Vector3:
	## A new conveyor joins the line it is laid onto: if a belt already runs
	## into this cell, the new one never points straight back at it (it
	## carries on that way; a sideways one makes a clean 90° turn); laid
	## head-on into the end of a belt that runs toward it, it turns to run
	## the same way as that belt.
	var f := _flat(facing)
	var feed := _belt_feeder(cell)
	if feed != Vector3i.ZERO and f == -feed:
		return Vector3(feed)
	var ahead := world.get_cell(cell + f)
	if feed == Vector3i.ZERO and Blocks.is_conveyor(ahead) and Vector3i(Blocks.conveyor_dir(ahead)) == -f:
		return Vector3(-f)
	return Vector3(f)


func belt_line(cell: Vector3i, most := 16) -> Array:
	## The conveyor cells from `cell` on, in the order things ride them.
	var out: Array = []
	var c := cell
	while out.size() < most and Blocks.is_conveyor(world.get_cell(c)) and not out.has(c):
		out.append(c)
		c += Vector3i(Blocks.conveyor_dir(world.get_cell(c)))
	return out


## Thin floor strips (Blocks.is_strip): one can't be laid on top of another.
const STRIPS := ["conveyor", "elbow", "pinwheel"]


func road_under(cell: Vector3i) -> bool:
	## A belt or highway right below: rats on it run with their feet in ITS
	## cell, under whatever lies on top.
	var id := world.get_cell(cell + Vector3i.DOWN)
	return Blocks.is_strip(id) or id == Blocks.HIGHWAY


func try_place_gadget(rat: Rat, cell: Vector3i, gadget: String = "", dir := Vector3.ZERO, reach := -1.0, replace := false,
		into_gate := false) -> String:
	## `dir` (optional) is the direction a conveyor should run; default is the
	## rat's facing. `replace` lays the gadget into the block at `cell`;
	## `into_gate` puts it inside your own team gate at `cell`.
	var g := gadget if gadget != "" else rat.equipped
	if g == "" or not ClassDefs.GADGET_NAME.has(g):
		return "Nothing equipped - buy gadgets at the workshop (B)"
	if g == "dynamite" or g == "impulse" or g == "whiteout" or g == "jam":
		return "%s is thrown, not placed" % ClassDefs.GADGET_NAME[g]
	if g == "windup":
		return "A Wind-up Decoy is set down with Q"
	if g == "teleporter":
		return _place_teleporter(rat, cell, reach)
	if g == "zipline":
		return "A Clothesline is pinned to a block face: aim at one"
	if g == "wrench":
		return "Aim at a gizmo to turn it"
	if g == "pumpgun":
		return "The %s is a tool: Q uses it" % ClassDefs.GADGET_NAME[g]
	if not unlimited() and int(rat.gadgets.get(g, 0)) <= 0:
		return "Out of %s" % ClassDefs.GADGET_NAME[g]
	var facing := Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	if absf(dir.x) + absf(dir.z) > 0.5:
		facing = Vector3(dir.x, 0, dir.z)
	elif g == "fan" and dir.y > 0.5:
		facing = Vector3.UP   # (a fan on the middle of a floor square blows straight up)
	if g == "conveyor":
		facing = snap_conveyor(cell, facing)
	var block := ClassDefs.gadget_block(g, rat.team, facing)
	var old := world.get_cell(cell)
	if block == Blocks.HIGHWAY and Blocks.SOLID[world.get_cell(cell + Vector3i(0, -1, 0))] == 0:
		return "A highway needs a floor to lie on"
	if (g == "elbow" or g == "pinwheel") and Blocks.SOLID[world.get_cell(cell + Vector3i(0, -1, 0))] == 0:
		return "%s needs a floor to lie on" % ClassDefs.GADGET_NAME[g]
	if g in ["trap", "sticky", "squeaker"] and road_under(cell):
		return "Traps don't work over a road: put it beside"
	if Blocks.is_paperweight(block) and Blocks.SOLID[world.get_cell(cell + Vector3i(0, 1, 0))] == 0:
		return "A paperweight hangs from a ceiling: aim at the underside of a block"
	if replace and not _is_floor_material(cell):
		return "Can't lay that into %s" % Blocks.block_name(old)
	if replace and rat.is_bot and bot_spares(cell, rat.team):
		return "A teammate built that"   # (a bot never lays a spring into a teammate's floor)
	if into_gate:
		if not Blocks.is_gate(old) or Blocks.gate_team(old) != rat.team:
			return "Gadgets only go inside your own team's gate"
		if not ClassDefs.GATE_GADGETS.has(g):
			return "%s can't go inside a gate" % ClassDefs.GADGET_NAME[g]
	var why := can_place_at(rat, cell, block, reach, replace or into_gate)
	if why != "":
		return why
	if not unlimited():
		rat.gadgets[g] = int(rat.gadgets[g]) - 1
		if replace:   # the floor block you swapped out goes into your stash, as if dug
			var mat := Blocks.mat_of(old)
			rat.mats[mat] = mini(int(rat.mats[mat]) + 1, 99)
	if into_gate:
		world.set_gate_layer(cell, rat.team)
	world.set_block(cell, block)
	_mark_placed(rat, cell)
	if block == Blocks.TNT:
		tnt[cell] = _tnt_entry(cell, rat.id)
	elif Blocks.is_placed_trap(block):
		trap_owner[cell] = rat.team
		trap_placer[cell] = rat.id
	if menagerie.sentries.has(cell):
		menagerie.sentries[cell].owner = rat.id   # (its kills are this rat's)
	paperweights.set_owner(cell, rat.id)
	if g == "spring" or g == "highway" or g == "conveyor":
		count(rat, "road")
	if g == "spring" or g == "aspring" or g == "conveyor" or g == "wallspring" or g == "elbow" or g == "pinwheel" or RubeSystem.KINDS.has(g):
		gizmo_team[cell] = rat.team   # (Cheese Express: whose contraption it is)
		gizmo_owner[cell] = rat.id    # (and who is refunded if the other side breaks it)
	if free_gizmos() and FREE_ITEMS.has(g) and not unlimited():
		_free_cap(rat, cell)
	if g == "conveyor":
		var line := belt_line(cell)
		if line.size() > 1 or _belt_feeder(cell) != Vector3i.ZERO:
			fx.emit("belt_snap", Vector3(cell), line)   # (a THWIP and a gold ripple down the line)
	if TRAP_GADGETS.has(g):
		tally(rat, "traps")
		setup_phase.on_trap_placed(rat, cell)
	elif Blocks.is_machine(block):
		siege.register(cell, block, rat)
	_route_alert(rat, cell, g)
	rat.play_action("build", 0.3)
	tally(rat, "placed")
	fx.emit("place", Vector3(cell), block)
	if RubeSystem.KINDS.has(g):
		fx.emit("rube_place", Vector3(cell) + Vector3(0.5, 0.5, 0.5), g)
	return ""


func try_use_equipped(rat: Rat, aim: Dictionary, look: Vector3, gentle: bool, dir := Vector3.ZERO) -> String:
	## The Q key: throw Mobile TNT, or place the equipped gadget at the aim.
	if remote != null:
		if ClassDefs.GADGET_NAME.has(rat.equipped) and (unlimited() or int(rat.gadgets.get(rat.equipped, 0)) > 0):
			if rat.equipped in ["dynamite", "impulse", "whiteout", "jam"]:
				if rat.throw_cd <= 0.0:
					rat.throw_cd = 0.5
					rat.play_action("use", 0.3)
			elif rat.equipped == "windup":
				rat.play_action("build", 0.3)
			elif not aim.is_empty() and rat.equipped != "wrench" and rat.equipped != "pumpgun":
				var way := dir if dir != Vector3.ZERO else Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
				var at := world.get_cell(Vector3i(aim["cell"]))
				if rat.equipped == "tape" or (Blocks.is_gate(at) and Blocks.gate_team(at) == rat.team) or can_place_at(rat, Vector3i(aim["cell"]) + Vector3i(aim["normal"]), ClassDefs.gadget_block(rat.equipped, rat.team, way)) == "":
					rat.play_action("build", 0.3)
		return remote.act("try_use_equipped", [wire_aim(aim), look, gentle, dir])
	var why := _use_equipped(rat, aim, look, gentle, dir)
	if why == "" and rec != null:
		rec.gear(rat, String(rat.equipped))
	return why


func _use_equipped(rat: Rat, aim: Dictionary, look: Vector3, gentle: bool, dir: Vector3) -> String:
	if Sandbox.is_entry(rat.equipped):
		return Sandbox.use(self, rat, rat.equipped, aim, look)   # (Free Build's Sandbox Stamp)
	if rat.equipped == "wrench" and gentle and not aim.is_empty() and gizmo_way(world.get_cell(Vector3i(aim["cell"]))) != Vector3.ZERO:
		return turn_gizmo(rat, Vector3i(aim["cell"]))   # (right click on a gizmo that points a way: turn it)
	if rat.equipped == "wrench" and menagerie.live():
		return menagerie.use_wrench(rat, look, gentle)   # (gentle: right click - repair / upgrade only)
	if rat.equipped == "pumpgun" and menagerie.live():
		return menagerie.use_pump(rat, look, gentle)     # (gentle: right click - hook on / let go)
	if rat.equipped == "dynamite" or rat.equipped == "impulse" or rat.equipped == "whiteout" or rat.equipped == "jam":
		return dynamite.try_throw(rat, look, gentle, rat.equipped)
	if rat.equipped == "windup":
		var why := windup.try_place(rat, look)
		if why == "":
			tally(rat, "traps")
		return why
	if aim.is_empty():
		return "Aim at a surface to place a gadget"
	var aimed := Vector3i(aim["cell"])
	var normal := Vector3i(aim["normal"])
	var g := rat.equipped
	if g == "zipline":
		return zip.try_place(rat, aimed, normal)
	if g == "tape":
		return apply_tape(rat, aimed)
	# Ladder aimed at a ladder: extend that stack, upward from its top half,
	# downward from its bottom half.
	if g == "ladder" and world.get_cell(aimed) == Blocks.LADDER:
		var up := normal.y >= 0
		if aim.has("point"):
			up = float(Vector3(aim["point"]).y) - float(aimed.y) >= 0.5
		var step := Vector3i(0, 1 if up else -1, 0)
		var cell := aimed
		var guard := 0
		while world.get_cell(cell) == Blocks.LADDER and guard < VoxelWorld.SY:
			cell += step
			guard += 1
		var why := try_place_gadget(rat, cell, g, Vector3.ZERO, 14.0)
		if why == "Space is occupied":
			return "The ladder stack is blocked %s" % ("above" if up else "below")
		return why
	# Your own team gate can hold a ladder, spring, conveyor, wall spring or
	# highway. (A highway aimed at the top of a gate lies on top of it.)
	var aimed_id := world.get_cell(aimed)
	if Blocks.is_gate(aimed_id) and Blocks.gate_team(aimed_id) == rat.team and ClassDefs.GATE_GADGETS.has(g) \
			and not (g == "highway" and normal.y == 1):
		return try_place_gadget(rat, aimed, g, dir, -1.0, false, true)
	# A conveyor is a thin belt that lies ON the face you point at, like a
	# highway (it used to be a full block laid into the floor). Pointing at a
	# belt with one in hand never stacks another above it.
	if STRIPS.has(g) and Blocks.is_strip(aimed_id) and normal.y == 1:
		return "Space is occupied"
	if RubeSystem.KINDS.has(g):
		# a Desk Fan, Scissor Grabber or Sticky Hand faces out from a wall, or
		# toward the bright edge of a floor square (a fan on its middle blows up)
		return try_place_gadget(rat, aimed + normal, g, RubeSystem.facing(g, aim, dir, look))
	return try_place_gadget(rat, aimed + normal, g, dir)


static func gizmo_way(id: int) -> Vector3:
	## The way a gizmo that points somewhere faces (a belt, Angle Spring, Elbow,
	## Pinwheel, fan, grabber, sticky hand, catapult or Long Sticky Hand);
	## ZERO for anything else. The Tinker Wrench turns these.
	if Blocks.is_conveyor(id):
		return Blocks.conveyor_dir(id)
	if Blocks.is_angle_spring(id):
		return Blocks.angle_spring_dir(id)
	if Blocks.is_elbow(id):
		return Blocks.elbow_dir(id)
	if Blocks.is_pinwheel(id):
		return Blocks.pinwheel_dir(id)
	if Blocks.is_rube(id):
		return Vector3(Blocks.rube_dir(id))
	return Vector3.ZERO


static func turned_block(id: int) -> int:
	## The same gizmo a quarter turn clockwise from above (a fan blowing
	## straight up tips over to blow +X). AIR for a block that doesn't turn.
	var f := gizmo_way(id)
	if f == Vector3.ZERO:
		return Blocks.AIR
	f = Vector3(1, 0, 0) if f.y > 0.5 else Vector3(-f.z, 0, f.x)
	if Blocks.is_conveyor(id):
		return ClassDefs.gadget_block("conveyor", 0, f)
	if Blocks.is_angle_spring(id):
		return ClassDefs.gadget_block("aspring", 0, f)
	if Blocks.is_elbow(id):
		return Blocks.elbow_block(f)
	if Blocks.is_pinwheel(id):
		return Blocks.pinwheel_block(f)
	return Blocks.rube_block(Blocks.rube_kind(id), f)


func swap_gizmo(cell: Vector3i, to: int) -> void:
	## The gizmo there turned into its turned-round self: same owner, tape, jam and damage.
	var id := world.get_cell(cell)
	# (setting the block forgets whose it was, its tape and its jam: keep them)
	var keep := {"pt": placed_team.get(cell), "gt": gizmo_team.get(cell), "go": gizmo_owner.get(cell),
		"tape": reinforced.get(cell), "old": abandoned.get(cell), "jam": world.jam.get(cell), "flip": world.flip.get(cell),
		"dmg": world.damage.get(cell)}
	world.set_block(cell, to)
	for list: Array in free_fifo.values():   # (Free Gizmos: it keeps its place in its rat's limit)
		for e: Array in list:
			if e[0] == cell and int(e[1]) == id:
				e[1] = to
	if keep["dmg"] != null:
		world.damage[cell] = keep["dmg"]
	if keep["pt"] != null:
		placed_team[cell] = keep["pt"]
	if keep["gt"] != null:
		gizmo_team[cell] = keep["gt"]
	if keep["go"] != null:
		gizmo_owner[cell] = keep["go"]
	if keep["tape"] != null or keep["old"] != null:
		if keep["tape"] != null:
			reinforced[cell] = keep["tape"]
		if keep["old"] != null:
			abandoned[cell] = keep["old"]
		reinforced_ver += 1
	if keep["jam"] != null:
		world.jam[cell] = keep["jam"]
		if keep["flip"] != null:
			world.flip[cell] = keep["flip"]
		jam_ver += 1


func turn_gizmo(rat: Rat, cell: Vector3i) -> String:
	## The Tinker Wrench's right click on a gizmo that points a way: a quarter
	## turn clockwise from above, in place. Your own team's, or nobody's; it
	## keeps whose it is, its tape, its jam and its damage.
	if over or rat.stun > 0.0:
		return ""
	if not VoxelWorld.in_bounds(cell):
		return "Aim at a gizmo to turn it"
	var id := world.get_cell(cell)
	var to := turned_block(id)
	if to == Blocks.AIR:
		return "The wrench turns belts, launchers, fans, arms, Elbows and Pinwheels"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
		return "Too far"
	var side := tape_team(cell)
	if side >= 0 and side != rat.team:
		return "That's the other team's gizmo"
	if world.layered_gate(cell) >= 0:
		return "It's inside a gate"
	if mapg.is_whole(cell):
		return "It's bolted to the map"
	if lobby and lobby_props.has(cell):
		return "That's part of the playground"
	if rat.dig_cd > cd_slack(rat):
		return "wait"
	rat.dig_cd = rat.dig_interval()
	swap_gizmo(cell, to)
	rat.play_action("build", 0.25)
	fx.emit("place", Vector3(cell), to)
	if Blocks.is_conveyor(to):
		var line := belt_line(cell)
		if line.size() > 1 or _belt_feeder(cell) != Vector3i.ZERO:
			fx.emit("belt_snap", Vector3(cell), line)   # (it joins a line now: the THWIP)
	return ""


func try_place_pinned(rat: Rat, cell: Vector3i, facing: Vector3) -> String:
	## Right click with a pinned ghost: build the mover gizmo in hand in the
	## ghost's own cell, facing its way. The player may have walked round to
	## watch it, so the reach is longer (Config.GHOST_PIN_REACH); every other
	## rule is try_place_gadget's.
	if remote != null:
		rat.play_action("build", 0.3)
		return remote.act("try_place_pinned", [cell, facing])
	var g := rat.equipped
	if not GizmoArcs.has_preview(g):
		return "Pin a ghost with a spring, belt, fan, grabber, hand or catapult in hand"
	if not facing.is_finite() or not VoxelWorld.in_bounds(cell):
		return "Can't build there"
	var f := facing.round()
	if absf(f.x) + absf(f.y) + absf(f.z) != 1.0 or f.y < 0.0 or (f.y > 0.0 and g != "fan"):
		return "Can't face that way"
	if world.get_cell(cell) != Blocks.AIR:
		return "Space is occupied"
	return try_place_gadget(rat, cell, g, f, Config.GHOST_PIN_REACH)


func tape_team(cell: Vector3i) -> int:
	## Whose gizmo this is, for Reinforcing Tape: a team, -1 for nobody's (an
	## Abandoned Gizmo, or one built into the map), -2 for no gizmo at all.
	var id := world.get_cell(cell)
	if not Blocks.tapeable(id):
		return -2
	if Blocks.is_teleporter(id):
		return Blocks.tele_team(id)
	if gizmo_team.has(cell):
		return int(gizmo_team[cell])
	if id == Blocks.ZIP_ANCHOR:
		return zip.team_of(cell)
	return -1


func apply_tape(rat: Rat, cell: Vector3i) -> String:
	## Reinforcing Tape round the gizmo in `cell`: your team's, or nobody's
	## (which makes it your team's to keep). Once per gizmo.
	if not unlimited() and int(rat.gadgets.get("tape", 0)) <= 0:
		return "Out of Reinforcing Tape"
	if rat.stun > 0.0:
		return "Can't do that right now"
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
		return "Too far"
	var t := tape_team(cell)
	if t == -2:
		return "Tape goes round a gizmo: a spring, belt, fan, grabber, sticky hand, catapult, clothesline pin or teleporter"
	if t >= 0 and t != rat.team:
		return "That's the other team's gizmo"
	if reinforced.has(cell):
		return "Already taped"
	reinforced[cell] = rat.team
	abandoned.erase(cell)   # (taped: it's that team's now, no longer abandoned)
	reinforced_ver += 1
	world.damage.erase(cell)   # (the tape holds the cracks together)
	if t < 0:
		gizmo_team[cell] = rat.team
	if not unlimited():
		rat.gadgets["tape"] = int(rat.gadgets["tape"]) - 1
		if int(rat.gadgets["tape"]) <= 0:
			rat.gadgets.erase("tape")
	rat.play_action("build", 0.3)
	fx.emit("tape_apply", Vector3(cell), rat.team)
	return ""


func abandoned_on() -> bool:
	## The Abandoned Gizmos modifier: a Cheese Race or Scrap Race only.
	var mode := String(settings.get("mode", "race"))
	return has_mutator(AbandonedGizmos.ID) and (mode == "race" or mode == "scrap") and not free_mode and not lobby \
		and not capture.on and not menagerie.on


func _place_abandoned(map_seed: int) -> void:
	## (authority, setup) The half-finished gizmo lines, on both halves.
	var pads: Array = []
	for s: Vector3 in moon.spots:
		pads.append(s)
		pads.append(MapGenerator.rot_point(s))
	pads.append(Vector3(MoonCheese.center_xz().x, 0, MoonCheese.center_xz().y))
	abandoned.clear()
	abandoned_gaps.clear()
	var lines := AbandonedGizmos.plan(world, map_seed, pads)
	abandoned_lines = lines.size()
	for line: Dictionary in lines:
		for half: Dictionary in [line, AbandonedGizmos.mirror(line)]:
			for e: Array in half["cells"]:
				world.set_block(e[0], int(e[1]))
				gizmo_team.erase(e[0])   # (nobody's: either team may use or finish it)
				abandoned[e[0]] = true
			abandoned_gaps.append_array(half["gaps"])
	reinforced_ver += 1


func abandoned_packed() -> PackedInt32Array:
	var out := PackedInt32Array()
	for c: Vector3i in abandoned:
		out.append_array([c.x, c.y, c.z])
	return out


func abandoned_apply(packed: Variant) -> void:
	## (client) The abandoned gizmos still standing, as the server has them.
	var now: Dictionary = {}
	if packed is PackedInt32Array or packed is Array:
		var a: Array = Array(packed)
		for i in range(0, a.size() - 2, 3):
			now[Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))] = true
	if now != abandoned:
		abandoned = now
		reinforced_ver += 1


func catapult_teams_packed() -> PackedInt32Array:
	## Whose each Binder-Clip Catapult is (x, y, z, team, ...): its tape band.
	var out := PackedInt32Array()
	for c: Vector3i in rube.catapults:
		if gizmo_team.has(c):
			out.append_array([c.x, c.y, c.z, int(gizmo_team[c])])
	return out


func catapult_teams_apply(packed: Variant) -> void:
	## (client) The catapults' teams, as the server has them.
	if not (packed is PackedInt32Array or packed is Array):
		return
	for c: Vector3i in rube.catapults:
		gizmo_team.erase(c)
	var a: Array = Array(packed)
	for i in range(0, a.size() - 3, 4):
		gizmo_team[Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))] = int(a[i + 3])


func reinforced_packed() -> PackedInt32Array:
	## Every taped gizmo, for the snapshot: x, y, z, team, ...
	var out := PackedInt32Array()
	for c: Vector3i in reinforced:
		out.append_array([c.x, c.y, c.z, int(reinforced[c])])
	return out


func reinforced_apply(packed: Variant) -> void:
	## (client) The taped gizmos as the server has them.
	var now: Dictionary = {}
	if packed is PackedInt32Array or packed is Array:
		var a: Array = Array(packed)
		for i in range(0, a.size() - 3, 4):
			now[Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))] = int(a[i + 3])
	if now != reinforced:
		reinforced = now
		reinforced_ver += 1


func _route_alert(rat: Rat, cell: Vector3i, g: String) -> void:
	## An enemy gizmo put down right beside a team's conveyor belt (a wall
	## spring there sends every passing cheese off the route): that team hears
	## about it, at most once every ROUTE_ALERT_EVERY s.
	for n: Vector3i in Blocks.SIDES + [Vector3i.UP, Vector3i.DOWN]:
		var other := int(gizmo_team.get(cell + n, -1))
		if other < 0 or other == rat.team or not Blocks.is_conveyor(world.get_cell(cell + n)):
			continue
		if time < float(_route_alert_t.get(other, -99.0)):
			return
		_route_alert_t[other] = time + Config.ROUTE_ALERT_EVERY
		toast.emit("%s put a %s by your belt!" % [rat.display_name, ClassDefs.GADGET_NAME.get(g, g)], other)
		fx.emit("route_alert", Vector3(cell), other)
		return


var _pad_ghost := -20000   # owner numbers no rat has (the map's own printers: MapGizmos.OWNER_BASE)


func disown_pads(r: Rat) -> void:
	## Whoever takes this rat's number (or this rat, on its new team) starts
	## with no printers out. The ones standing go on working for their team.
	if not tele_in.has(r.id) and not tele_out.has(r.id):
		return
	_pad_ghost -= 1
	for side: Dictionary in [tele_in, tele_out]:
		if side.has(r.id):
			var c: Vector3i = side[r.id]
			side.erase(r.id)
			side[_pad_ghost] = c
			tele_owner[c] = _pad_ghost


func _place_teleporter(rat: Rat, cell: Vector3i, reach := -1.0) -> String:
	## Your first pad is the entrance, the second the exit. One set per rat.
	if not unlimited() and int(rat.gadgets.get("teleporter", 0)) <= 0:
		return "Out of Teleporters"
	var exit := tele_in.has(rat.id)
	if exit and tele_out.has(rat.id):
		return "You already have a set of teleporters - dig one up to move it"
	if Blocks.SOLID[world.get_cell(cell + Vector3i(0, -1, 0))] == 0:
		return "A teleporter needs a floor to stand on"
	var block := (Blocks.TELE_OUT_BLUE if rat.team == 0 else Blocks.TELE_OUT_RED) if exit \
		else (Blocks.TELE_IN_BLUE if rat.team == 0 else Blocks.TELE_IN_RED)
	var why := can_place_at(rat, cell, block, reach)
	if why != "":
		return why
	if not unlimited():
		rat.gadgets["teleporter"] = int(rat.gadgets["teleporter"]) - 1
	world.set_block(cell, block)
	_mark_placed(rat, cell)
	tele_owner[cell] = rat.id
	if exit:
		tele_out[rat.id] = cell
	else:
		tele_in[rat.id] = cell
		tele_charge[cell] = 0.0
	trap_owner[cell] = rat.team
	rat.play_action("build", 0.3)
	fx.emit("tele_place", Vector3(cell), "Exit" if exit else "Entrance")
	return ""


func tele_next(rat: Rat) -> String:
	## Which pad Q puts down next: "entrance", "exit" or "" (a full set is out).
	var placed_in := false
	var placed_out := false
	for p: Array in tele_pads():
		if int(p[4]) == rat.id:
			placed_in = placed_in or not bool(p[1])
			placed_out = placed_out or bool(p[1])
	if not placed_in:
		return "entrance"
	return "exit" if not placed_out else ""


func tele_pads() -> Array:
	## Every teleporter pad: [cell, is_exit, team, ready, owner id]. Online
	## players get this list in each snapshot (for the view and the HUD).
	if replica:
		return tele_net
	var out: Array = []
	for cell: Vector3i in tele_owner:
		var id := world.get_cell(cell)
		out.append([cell, not Blocks.is_tele_in(id), Blocks.tele_team(id), float(tele_charge.get(cell, 0.0)) <= 0.0,
			int(tele_owner[cell])])
	return out


func _tele_check(r: Rat, dt: float) -> void:
	## Stand still on a charged entrance of your team for Config.TELE_WAIT s
	## and you're sent to its owner's exit. One way; cheese can't come along.
	## The trip takes a moment: folded into the scanner (TELE_FOLD), then
	## printed out of the exit (TELE_PRINT), held still for both.
	if r.printing > 0.0:
		_tele_trip(r, dt)
		return
	var cell := Vector3i(floori(r.position.x), floori(r.position.y + 0.2), floori(r.position.z))
	var id := world.get_cell(cell)
	if over or r.flying or r.held_by >= 0 or not Blocks.is_tele_in(id) or Blocks.tele_team(id) != r.team or not tele_owner.has(cell):
		_tele_wait.erase(r.id)
		return
	var wait := float(_tele_wait.get(r.id, 0.0))
	if wait < 0.0:
		return            # already told why not, until they step off
	var exit: Variant = tele_out.get(int(tele_owner[cell]))
	var spot := Vector3(cell) + Vector3(0.5, 0.3, 0.5)
	var why := ""
	if exit == null:
		why = "No exit yet"
	elif not setup_phase.teleport_ok(cell, exit):
		why = "Not across the wall during setup!"
	elif r.carried > 0 or (r.holding >= 0 and rat_by_id(r.holding) != null and rat_by_id(r.holding).carried > 0):
		why = "PAPER JAM! No cheese in the printer!"
	elif capture.carrying(r):
		why = "PAPER JAM! No Giant Cheese Wheels in the printer!"
	elif world.jam.has(cell) or (exit is Vector3i and world.jam.has(exit)):
		why = "PAPER JAM! Grape jam in the printer: bonk it clean!"
	elif mapg.scrambled_left(int(tele_owner[cell])) > 0.0:
		why = "SCRAMBLED! Someone pulled the lever (%d s)" % ceili(mapg.scrambled_left(int(tele_owner[cell])))
	if why != "":
		_tele_wait[r.id] = -1.0
		fx.emit("tele_no", spot, ["jam", r.id] if why.begins_with("PAPER JAM") else null)   # (cheese: the printer jams)
		tell(r, why)
		return
	if float(tele_charge.get(cell, 0.0)) > 0.0:
		return            # still recharging: wait on it
	wait += dt
	_tele_wait[r.id] = wait
	if wait < Config.TELE_WAIT:
		return
	var to := Vector3(exit) + Vector3(0.5, 0.02, 0.5)
	if r.blocked_at(to):
		_tele_wait[r.id] = -1.0
		fx.emit("tele_no", spot, null)
		tell(r, "The exit is blocked")
		return
	siege.release(r)
	r.position = Vector3(cell.x + 0.5, r.position.y, cell.z + 0.5)   # (onto the middle of the glass)
	r.vel = Vector3.ZERO
	r.knock = 0.0
	r.printing = Config.TELE_FOLD + Config.TELE_PRINT
	r.print_from = cell
	r.print_exit = Vector3i(exit)
	r.net_dirty = true
	tele_charge[cell] = Config.TELE_CHARGE
	_tele_wait[r.id] = -1.0          # step off and back on for the next trip
	fx.emit("tele_go", r.position, [r.team, r.id, cell])   # (the view folds that rat's card into the printer)
	if mapg.style_of(int(tele_owner[cell])) == "beaker":
		fx.emit("beaker_pop", spot, null)   # (a map's beaker pair: bubble and pop)


func _tele_trip(r: Rat, dt: float) -> void:
	## A rat on its way through a printer: still while it folds into the
	## scanner, then moved to the exit and still while it's printed out.
	var before := r.printing
	r.printing = maxf(0.0, r.printing - dt)
	r.vel = Vector3.ZERO
	if before > Config.TELE_PRINT and r.printing <= Config.TELE_PRINT:
		var to := Vector3(r.print_exit) + Vector3(0.5, 0.02, 0.5)
		var out := r.print_exit
		var mate := rat_by_id(r.holding) if r.holding >= 0 else null
		if r.carried > 0 or capture.carrying(r) or (mate != null and mate.carried > 0):
			out = r.print_from     # caught one while folding up: back out of the scanner with it
			tell(r, "PAPER JAM! No cheese in the printer!")
		elif not tele_owner.has(r.print_exit) or r.blocked_at(to):
			out = r.print_from     # the exit was dug up or filled in meanwhile: back out of the scanner
			tell(r, "The exit is blocked")
		else:
			r.position = to
			r.on_floor = false
		r.net_dirty = true
		fx.emit("tele_arrive", r.position, [r.team, r.id, out])
		if mapg.style_of(int(tele_owner.get(out, 0))) == "beaker":
			fx.emit("beaker_pop", r.position, null)
	if r.printing <= 0.0:
		r.net_dirty = true         # (free to move: its player's game is told)


func _is_floor_material(cell: Vector3i) -> bool:
	var id := world.get_cell(cell)
	return (id == Blocks.DIRT or id == Blocks.GRASS or id == Blocks.STONE or id == Blocks.BRICK \
		or id == Blocks.ICE) and not world.has_micro(cell)


# ---------------------------------------------------------------- chisel

func _micro_available(rat: Rat, mat: String) -> int:
	return int(rat.micro_bank.get(mat, 0)) + int(rat.mats.get(mat, 0)) * Blocks.MICRO_COUNT


func _pay_micro(rat: Rat, mat: String, n: int) -> bool:
	## Spend n microvoxels of a material, breaking whole blocks into the
	## rat's spare-change bank as needed. All or nothing.
	if unlimited():
		return true
	if _micro_available(rat, mat) < n:
		return false
	var bank := int(rat.micro_bank.get(mat, 0)) - n
	while bank < 0:
		bank += Blocks.MICRO_COUNT
		rat.mats[mat] = int(rat.mats[mat]) - 1
	rat.micro_bank[mat] = bank
	return true


func _refund_micro(rat: Rat, mat: String, n: int) -> void:
	## Exactly reverses _pay_micro, so carve / refill / re-dig loops are
	## zero-sum: 343 spare microvoxels become one block again.
	if unlimited():
		return
	var bank := int(rat.micro_bank.get(mat, 0)) + n
	while bank >= Blocks.MICRO_COUNT and int(rat.mats[mat]) < 99:
		bank -= Blocks.MICRO_COUNT
		rat.mats[mat] = int(rat.mats[mat]) + 1
	rat.micro_bank[mat] = mini(bank, Blocks.MICRO_COUNT * 2)


func _chisel_gate(rat: Rat, cell: Vector3i, mv: Vector3i) -> String:
	if over or rat.stun > 0.0:
		return "Can't chisel right now"
	if rat.chisel_cd > cd_slack(rat):
		return "wait"
	if not VoxelWorld.in_bounds(cell) or mv.x < 0 or mv.y < 0 or mv.z < 0 or mv.x >= Blocks.MICRO or mv.y >= Blocks.MICRO or mv.z >= Blocks.MICRO:
		return "Out of bounds"
	if lobby and lobby_props.has(cell):
		return "That's part of the playground"
	var p := Vector3(cell) + (Vector3(mv) + Vector3(0.5, 0.5, 0.5)) / float(Blocks.MICRO)
	if p.distance_to(rat.eye()) > Config.DIG_REACH + 0.6:
		return "Too far"
	return ""


func chisel_stamina() -> float:
	## What carving one microvoxel costs (nothing in Free Build and the like).
	return 0.0 if unlimited() else Config.CHISEL_STAMINA


func try_chisel_remove(rat: Rat, cell: Vector3i, mv: Vector3i) -> String:
	var why := _chisel_gate(rat, cell, mv)
	if why != "":
		return why
	# carving tires you out: a remote player's stamina on the server can lag a
	# carve or two behind its own game, hence the slack
	var slack := Config.CHISEL_STAMINA * 2.0 if rat.net_peer != 0 else 0.0
	if rat.stamina + slack < chisel_stamina():
		rat.chisel_cd = Config.CHISEL_TIRED_PAUSE
		return "Too tired to chisel - let your stamina refill"
	var id := world.get_cell(cell)
	if not Blocks.CHISELABLE.has(id):
		return "%s can't be chiseled" % Blocks.block_name(id)
	if not world.micro_at(cell, mv):
		return "Nothing there to carve"
	if remote != null:
		rat.chisel_cd = 1.0 / Config.CHISEL_RATE
		rat.stamina = maxf(0.0, rat.stamina - chisel_stamina())
		rat.play_action("build", 0.2)
		return remote.act("try_chisel_remove", [cell, mv])
	rat.chisel_cd = 1.0 / Config.CHISEL_RATE
	rat.stamina = maxf(0.0, rat.stamina - chisel_stamina())
	# a dab of paint was paid in dirt, so it comes back as dirt
	var dab := world.has_micro(cell) and int((world.micro[cell] as PackedByteArray)[mv.x + Blocks.MICRO * (mv.z + Blocks.MICRO * mv.y)]) > 1
	world.set_micro(cell, mv, false)
	_refund_micro(rat, "dirt" if dab else Blocks.mat_of(id), 1)
	rat.play_action("build", 0.2)
	fx.emit("chip", Vector3(cell) + Vector3(mv) / float(Blocks.MICRO), id)
	return ""


func try_chisel_add(rat: Rat, cell: Vector3i, mv: Vector3i, mat: String, color := -1) -> String:
	## `color` >= 0 adds a painted microvoxel in that palette colour.
	var why := _chisel_gate(rat, cell, mv)
	if why != "":
		return why
	if remote != null:
		rat.chisel_cd = 1.0 / Config.CHISEL_RATE
		rat.play_action("build", 0.2)
		return remote.act("try_chisel_add", [cell, mv, mat, color])
	var id := world.get_cell(cell)
	var block := id
	var value := 1
	if color >= Blocks.PALETTE_SIZE:
		return "Unknown colour"
	if color >= Blocks.PALETTE_SOLID:
		return "Glass comes in whole blocks only - place it with the Paint slot"
	if color >= 0 and id != Blocks.AIR and id != Blocks.PAINT_0 + color:
		value = 2 + color      # a dab of colour on a block of another material
	if id == Blocks.AIR:
		if color >= 0:
			block = Blocks.PAINT_0 + color
		elif not ClassDefs.MAT_BLOCK.has(mat):
			return "Pick a material (1-5) first"
		else:
			block = ClassDefs.MAT_BLOCK[mat]
			if not Blocks.CHISELABLE.has(block):
				return "%s comes in whole blocks only" % Blocks.block_name(block)
		if base_guarded(cell, 0.5):
			return "Bases are protected"
	elif not Blocks.CHISELABLE.has(id):
		return "Can't add to %s" % Blocks.block_name(id)
	elif world.micro_at(cell, mv):
		return "That spot is already filled"
	var s := 1.0 / float(Blocks.MICRO)
	var mn := Vector3(cell) + Vector3(mv) * s
	for r in rats:
		if mn.x + s > r.position.x - Rat.RADIUS and mn.x < r.position.x + Rat.RADIUS \
				and mn.z + s > r.position.z - Rat.RADIUS and mn.z < r.position.z + Rat.RADIUS \
				and mn.y + s > r.position.y + 0.001 and mn.y < r.position.y + Rat.HEIGHT:
			return "A rat is in the way"
	var use_mat := Blocks.mat_of(block)
	if value > 1 or Blocks.is_paint(block):
		use_mat = "dirt" if unlimited() else paint_material(rat, 1)   # paint: dirt, else stone
		if use_mat == "":
			return "Paint is made from dirt or stone - dig some first"
	if not _pay_micro(rat, use_mat, 1):
		return "No %s left to chisel with" % use_mat
	rat.chisel_cd = 1.0 / Config.CHISEL_RATE
	world.set_micro(cell, mv, true, block, value)
	if id == Blocks.AIR:
		_mark_placed(rat, cell)   # (the first of a new block)
	rat.play_action("build", 0.2)
	fx.emit("chip", mn, block)
	return ""


# ---------------------------------------------------------------- pantograph

func copy_region(rat: Rat, a: Vector3i, b: Vector3i) -> Dictionary:
	## Returns {"error": String} or {"blueprint": Blueprint}.
	var limit := Config.PANTOGRAPH_MAX
	var span := (a - b).abs() + Vector3i.ONE
	if span.x > limit or span.y > limit or span.z > limit:
		return {"error": "Selection is %dx%dx%d - the limit is %d on a side" % [span.x, span.y, span.z, limit]}
	if not VoxelWorld.in_bounds(a) or not VoxelWorld.in_bounds(b):
		return {"error": "Selection leaves the map"}
	if Vector3(a).distance_to(rat.position) > 24.0 or Vector3(b).distance_to(rat.position) > 24.0:
		return {"error": "Selection is too far away"}
	var bp := Blueprint.capture(world, a, b)
	if bp.cells.is_empty():
		return {"error": "Nothing copyable in that box (only building materials can be copied)"}
	return {"blueprint": bp}


func paste_check(rat: Rat, bp: Blueprint, origin: Vector3i) -> String:
	var bad := bp.validate()
	if bad != "":
		return bad
	if over:
		return "Match is over"
	if rat.stun > 0.0:
		return "Can't do that right now"
	if (Vector3(origin) + Vector3(bp.size) * 0.5).distance_to(rat.position) > 16.0:
		return "Too far away to build that"
	for e in bp.cells:
		var c := origin + Vector3i(e["o"])
		if not VoxelWorld.in_bounds(c) or c.y < 1:
			return "Blueprint would leave the map"
		if world.get_cell(c) != Blocks.AIR:
			return "Something is in the way"
		if base_guarded(c, 0.5):
			return "Bases are protected"
		for r in rats:
			if r.overlaps_cell(c):
				return "A rat is in the way"
	if not unlimited():
		var need := bp.cost()
		for mat: String in need:
			if _micro_available(rat, mat) < int(need[mat]):
				return "Not enough %s: need %.1f blocks, have %.1f" % [mat, float(need[mat]) / 343.0, float(_micro_available(rat, mat)) / 343.0]
	return ""


func try_paste(rat: Rat, bp: Blueprint, origin: Vector3i) -> String:
	## All or nothing: validated in full, paid in full, then built in full.
	if remote != null:
		if paste_check(rat, bp, origin) == "":
			rat.play_action("build", 0.4)
		return remote.act("try_paste", [{"size": bp.size, "cells": bp.cells}, origin])
	var why := paste_check(rat, bp, origin)
	if why != "":
		return why
	var need := bp.cost()
	for mat: String in need:
		_pay_micro(rat, mat, int(need[mat]))
	for e in bp.cells:
		var c := origin + Vector3i(e["o"])
		if e["mask"] == null:
			world.set_block(c, int(e["id"]))
		else:
			world.set_mask(c, int(e["id"]), e["mask"])
		_mark_placed(rat, c)
	rat.play_action("build", 0.4)
	fx.emit("place", Vector3(origin), int(bp.cells[0]["id"]))
	return ""


# ---------------------------------------------------------------- cheese

static func is_cheese(kind: String) -> bool:
	## Loose cheese of any kind: plain, or a Moon Cheese (side or Celestial).
	return kind == "cheese" or MoonCheese.is_moon(kind)


func spawn_pickup(kind: String, pos: Vector3, vel: Vector3) -> Pickup:
	var p := Pickup.new()
	p.uid = _next_uid
	_next_uid += 1
	p.kind = kind
	p.pos = pos
	p.vel = vel
	pickups.append(p)
	return p


func take_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


func drop_carried(rat: Rat, how_many: int, lock_seconds: float) -> void:
	## Moves cheese from a rat into the world. Cheese is only ever *moved*,
	## never copied: carried decreases by exactly the number of pickups made.
	var n := mini(how_many, rat.carried)
	count(rat, "dropped", float(mini(n, 1)))
	for i in n:
		rat.carried -= 1
		var ang := _rng.randf() * TAU
		var p := spawn_pickup("cheese", rat.position + Vector3(0, 0.5, 0), Vector3(cos(ang) * 2.0, 4.5, sin(ang) * 2.0))
		p.lock_id = rat.id
		p.lock_t = lock_seconds
		p.from_team = rat.team
		p.from_rat = rat.id
		p.vault = rat.vault_cheese > 0
		rat.vault_cheese = maxi(rat.vault_cheese - 1, 0)


func knock_loose(r: Rat, lock_seconds := Config.BONK_PICKUP_LOCK) -> void:
	## A hit that damages or bonks a rat (an enemy bonk, a trap, a squish, a
	## cannonball, a blast...) knocks one cheese out of its paws, and in
	## Capture the Cheese the Giant Wheel too. One place, so every hit agrees.
	capture.drop(r)
	if r.carried > 0:
		drop_carried(r, 1, lock_seconds)


func drop_cheese(rat: Rat, aim: Dictionary = {}, look := Vector3.ZERO) -> bool:
	## G: put one cheese down where you are looking (the open cell in front of
	## the aimed face), or toss it forward when you are not aiming at anything
	## in reach. (Capture the Cheese, carrying a Giant Cheese Wheel: a Heavy Shove.)
	if capture.carrying(rat):
		return capture.shove(rat, look)
	if rat.carried <= 0:
		return false
	if remote != null:
		remote.act("drop_cheese", [wire_aim(aim), look])
		return true
	rat.carried -= 1
	var f := look if look.length() > 0.1 else Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	f = f.normalized()
	var spot := _put_down_at(rat, aim)
	var mate := pass_to(rat, aim, f)
	var pk: Pickup
	if spot != Vector3.INF and mate == null:
		pk = spawn_pickup("cheese", spot, Vector3.ZERO)
	else:
		if mate != null:
			# a relay pass: lobbed to land on them, steering a little on the way
			var from := rat.eye() + f * 0.4
			var lead := Vector3(mate.vel.x, 0.0, mate.vel.z) * relay_time(from, mate.center())   # (where they'll be)
			pk = spawn_pickup("cheese", from, relay_velocity(from, mate.center() + lead))
			pk.relay_to = mate.id
			count(rat, "air_mail")
			fx.emit("relay_toss", from, rat.team)
		else:
			pk = spawn_pickup("cheese", rat.eye() + f * 0.4, f * 5.0 + Vector3(0, 2.5, 0))
	pk.lock_id = rat.id
	pk.lock_t = 1.0
	pk.from_team = rat.team
	pk.from_rat = rat.id
	pk.vault = rat.vault_cheese > 0
	rat.vault_cheese = maxi(rat.vault_cheese - 1, 0)
	fx.emit("place", pk.pos - Vector3(0.5, 0.3, 0.5), Blocks.CHEESE)
	return true


func clip_off(r: Rat) -> void:
	## A rat in a Binder-Clip Catapult's jaws pressed Jump: out, with a hop.
	if r.clip_t <= 0.0:
		return
	r.clip_t = 0.0
	r.vel = Vector3(0, 5.0, 0)
	r.on_floor = false
	if remote != null:
		remote.act("clip_off", [])
		return
	r.net_dirty = true   # (the catapult lets go on its next step and folds its handles: "clip_free")


func pickup_airborne(p: Pickup) -> bool:
	## A loose pickup in the air (thrown, launched, falling): not resting on a
	## block, not floating, not pinned to a zip-line.
	if p.zip >= 0 or p.wet:
		return false
	if world.solid_point(p.pos - Vector3(0, 0.45, 0)):
		return false
	return world.belt_under(p.pos - Vector3(0, 0.15, 0)).y < 0   # (riding a thin belt is resting too)


func scout_catch(r: Rat, at: Vector3) -> void:
	## A Scout snatched a cheese out of the air: a burst of speed and stamina.
	r.catch_t = Config.SCOUT_CATCH_TIME
	r.stamina = minf(r.max_stamina(), r.stamina + Config.SCOUT_CATCH_STAMINA)
	fx.emit("scout_catch", at, r.team)
	tell(r, "Midair catch! Speed and stamina boost")


func _put_down_at(rat: Rat, aim: Dictionary) -> Vector3:
	## Where a cheese put down on the aimed face lands (INF: nowhere in reach).
	if aim.has("cell") and aim.has("normal"):
		var c := Vector3i(aim["cell"]) + Vector3i(aim["normal"])
		var p := Vector3(c) + Vector3(0.5, 0.3, 0.5)
		if p.distance_to(rat.eye()) <= Config.DIG_REACH + 1.0 and not world.solid_point(p) and world.get_cell(c) != Blocks.LAVA:
			return p
	return Vector3.INF


func pass_to(rat: Rat, aim: Dictionary, look: Vector3) -> Rat:
	## Who a cheese let go of now is passed to, or null. With a block in reach
	## it is put down there instead, unless you look right at the teammate (and
	## not at a gizmo to feed).
	var mate := relay_target(rat, look)
	if mate == null or _put_down_at(rat, aim) == Vector3.INF:
		return mate
	var at := world.get_cell(Vector3i(aim["cell"]))
	if Blocks.tapeable(at) or Blocks.is_machine(at) or not in_view(rat, mate):
		return null
	return mate if (mate.center() - rat.eye()).normalized().dot(look.normalized()) > Config.RELAY_SURE else null


func relay_target(rat: Rat, look: Vector3) -> Rat:
	## A cheese relay: the teammate a toss is meant for - in range, close to
	## where you look, with room for it (the nearest to your aim wins).
	var best: Rat = null
	var best_dot := Config.RELAY_CONE
	for r in rats:
		if r == rat or r.team != rat.team or r.carried >= r.capacity() or r.operating != -1 or r.in_barrel != -1:
			continue
		var to := r.center() - rat.eye()
		var d := to.length()
		if d < 1.2 or d > Config.RELAY_RANGE:
			continue
		var dot := to.normalized().dot(look.normalized())
		if dot > best_dot:
			best_dot = dot
			best = r
	return best


func relay_time(from: Vector3, to: Vector3) -> float:
	## How long a relay pass is in the air: quicker for a short one.
	return clampf(Vector2(to.x - from.x, to.z - from.z).length() / 11.0, 0.3, 1.2)


func relay_velocity(from: Vector3, to: Vector3) -> Vector3:
	## A lob from `from` that comes down on `to`.
	var t := relay_time(from, to)
	var g := loose_gravity()
	var v := (to - from) / t
	v.y += 0.5 * g * t
	return v


static func bell_pos(team: int) -> Vector3:
	## Where a base's Vault Alarm Bell stands (the floor under its middle):
	## the base platform's corner nearest the map's side wall, turned round
	## for the other team.
	const NEAR := 0.6
	const FAR := MapGenerator.BASE_SIZE - 0.6
	return Vector3(MapLayout.base[team]) + (Vector3(NEAR, 0, FAR) if team == 0 else Vector3(FAR, 0, NEAR))


static func base_centre(team: int) -> Vector3:
	var z := MapGenerator.base_zone(team)
	return z.position + Vector3(z.size.x * 0.5, 0.0, z.size.z * 0.5)


func bells_on() -> bool:
	## The bells stand in every mode but the Menagerie and Capture the Cheese
	## (no vault raids there). In the lobby and Free Build they only ding.
	return not menagerie.on and not capture.on


func bell_in_reach(rat: Rat) -> bool:
	return bells_on() and rat.center().distance_to(bell_pos(rat.team) + Vector3(0, 0.4, 0)) <= Config.BELL_REACH + (0.7 if rat.net_peer != 0 else 0.0)


func intruders(team: int) -> Array[Rat]:
	## Enemy rats near a base: what turns a ring into an alarm.
	var out: Array[Rat] = []
	var c := base_centre(team)
	for r in rats:
		if r.team != team and r.team >= 0 and r.team < 2 and Vector2(r.position.x - c.x, r.position.z - c.z).length() <= Config.BELL_ALARM_RANGE:
			out.append(r)
	return out


func ring_bell(rat: Rat) -> String:
	## Bonk your base's desk bell. Nobody about: a harmless ding. An enemy
	## near the base (a real match): the alarm - every intruder marked for
	## your team, Home Turf for the defenders near the base, the bell rests.
	if remote != null:
		rat.bonk_cd = Config.BONK_COOLDOWN
		rat.play_action("attack", 0.3)
		return remote.act("ring_bell", [])
	if over or rat.stun > 0.0 or not bell_in_reach(rat) or rat.bonk_cd > cd_slack(rat):
		return "Can't reach the bell"
	rat.bonk_cd = Config.BONK_COOLDOWN
	rat.play_action("attack", 0.3)
	var team := rat.team
	var bad: Array[Rat] = []
	if not (lobby or free_mode):
		bad = intruders(team)
	if bad.is_empty() or bell_cd[team] > 0.0:
		fx.emit("bell_ding", bell_pos(team), team)
		return "" if bad.is_empty() else "Bell recharging (%d s)" % ceili(bell_cd[team])
	bell_cd[team] = Config.BELL_COOLDOWN
	for r in bad:
		add_marker(r.position + Vector3(0, 1.6, 0), "INTRUDER!", team, Config.BELL_BEACON)
	var c := base_centre(team)
	for d in rats:
		if d.team == team and Vector2(d.position.x - c.x, d.position.z - c.z).length() <= Config.BELL_TURF_RANGE:
			d.turf_t = Config.BELL_TURF_TIME
	fx.emit("bell_alarm", bell_pos(team), team)
	toast.emit("%s rang the bell: intruder in the base!" % rat.display_name, team)
	return ""


func in_view(rat: Rat, target: Rat) -> bool:
	## No wall between them. (Any rat, decoy or machine: all of them are Rats.)
	return world.line_of_sight(rat.eye(), target.center()) or world.line_of_sight(rat.eye(), target.eye())


func try_bonk(rat: Rat, target: Rat) -> bool:
	if over or rat == target or target == null:
		return false
	if (rat.team == target.team and not lobby) or rat.bonk_cd > cd_slack(rat) or rat.stun > 0.0:
		return false
	if rat.center().distance_to(target.center()) > Config.BONK_RANGE + (0.7 if rat.net_peer != 0 else 0.0):
		return false
	if not in_view(rat, target):
		return false   # (no hitting through a wall)
	var setup_rule := setup_phase.bonk_rule(rat, target)
	if setup_rule == "no":
		return false   # Setup Phase: Scouts don't attack, and only an enemy Scout on your side can be bonked
	if remote != null:
		rat.bonk_cd = Config.BONK_COOLDOWN
		rat.dig_cd = 1.0 / Config.DIG_RATE
		rat.play_action("attack", 0.3)
		remote.act("try_bonk", [target.id])
		return true
	rat.bonk_cd = Config.BONK_COOLDOWN
	rat.dig_cd = 1.0 / Config.DIG_RATE
	rat.play_action("attack", 0.3)
	if setup_rule == "setup":
		setup_phase.catch_scout(rat, target)
		return true
	if target.shield_t > 0.0 or target.id == debug_safe:
		fx.emit("shield_block", target.position, null)   # it bounces off the Rat Knight Shield
		return true
	var dir := target.position - rat.position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(-sin(rat.yaw), 0, -cos(rat.yaw))
	if not lobby:
		tally(rat, "bonks")
		tally(target, "bonked")
		if rec != null:
			rec.bonk(rat, target)
	target.vel = (dir * Config.BONK_PUSH + Vector3(0, Config.BONK_POP, 0)) * launch_power()
	# a Vault Save: the raider caught mid-heist in your base flies twice as far
	var save := not lobby and not free_mode and target.raid_t > 0.0 and in_base(target, rat.team)
	if save:
		target.vel = Vector3(target.vel.x * Config.SAVE_KNOCK, target.vel.y * Config.SAVE_POP, target.vel.z * Config.SAVE_KNOCK)
		target.raid_t = 0.0
		team_bank[rat.team]["scrap"] = int(team_bank[rat.team]["scrap"]) + Config.SAVE_SCRAP
		tally(rat, "saves")
		fx.emit("vault_save", target.position, rat.id)
		toast.emit("VAULT SAVE! +%d SCRAP" % Config.SAVE_SCRAP, rat.team)
	if target.emote_t > 0.0 and not over:
		target.vel *= Config.EMOTE_BONK_KNOCK   # caught showing off
		target.emote_t = 0.0
	target.knock = 0.4
	target.on_floor = false
	var intruder := evictable(target, rat.team)   # (asked before the bonk throws it out of the base)
	var had_loot := target.carried > 0 or capture.carrying(target)
	knock_loose(target)
	if scrap_race and target.scrap_held > 0:
		var n := mini(target.scrap_held, maxi(Config.SCRAP_DROP_MIN, ceili(target.scrap_held * Config.SCRAP_BONK_SHARE)))
		drop_scrap(target, n, Config.BONK_PICKUP_LOCK)
	if intruder:
		_eviction_bonk(rat, target, had_loot)
	fx.emit("bonk", target.position, null)
	fx.emit("hit_from", target.position, [target.id, rat.position])
	got_you(target, "Bonked by %s!" % rat.display_name, "bonk first, or dash away when they close in")
	return true


# ---------------------------------------------------------------- results screen

func _award_ribbons(_team: int) -> void:
	## The match is over: hand out the ribbons (the authority; players' games
	## are sent them with the final results).
	if replica or lobby or free_mode:
		return
	ribbons = Ribbons.award(rats)


func ribbons_packed() -> Array:
	## [rat id, ribbon id, its count] for each ribbon given.
	var out: Array = []
	for id: int in ribbons:
		var r := rat_by_id(id)
		var e := Ribbons.info(String(ribbons[id]))
		if r != null and not e.is_empty():
			out.append([id, String(ribbons[id]), float(r.rib.get(String(e[1]), 0.0))])
	return out


func apply_best_delivery(v: Variant) -> void:
	## (client) The best delivery from the server's ending message, checked.
	best_delivery = {}
	if not (v is Dictionary):
		return
	var d: Dictionary = v
	var path: Variant = d.get("path")
	if not (path is PackedVector2Array) or (path as PackedVector2Array).size() < 2 \
			or (path as PackedVector2Array).size() > CheeseExpress.PATH_MAX + 2:
		return
	for k: String in ["team", "scrap", "gizmos", "dist"]:
		if not (d.get(k) is int):
			return
	best_delivery = {"team": clampi(int(d["team"]), 0, 1), "scrap": int(d["scrap"]), "gizmos": int(d["gizmos"]),
		"dist": int(d["dist"]), "who": String(d.get("who", "")).left(40), "kind": String(d.get("kind", "cheese")).left(16), "path": path}


func apply_ribbons(list: Variant) -> void:
	if not (list is Array):
		return
	ribbons = {}
	for e: Variant in list:
		if not (e is Array) or (e as Array).size() < 3 or not (e[0] is int) or not (e[1] is String):
			continue
		var r := rat_by_id(e[0])
		var info := Ribbons.info(e[1])
		if r == null or info.is_empty():
			continue
		ribbons[r.id] = String(e[1])
		r.rib[String(info[1])] = float(e[2])


func count(rat: Rat, key: String, n := 1.0) -> void:
	## A ribbon counter (Ribbons.LIST), counted by the authority during play.
	if rat == null or replica or lobby or over:
		return
	rat.rib[key] = float(rat.rib.get(key, 0.0)) + n
	if rec != null:
		rec.counted(rat, key, n)


func tally(rat: Rat, key: String, n := 1) -> void:
	## Count something for the results screen (the authority counts; clients
	## are sent the totals when the match ends).
	if rat == null or replica or lobby or n == 0:
		return
	rat.stats[key] = int(rat.stats.get(key, 0)) + n
	if rec != null:
		rec.stat(rat, key, n)


func stats_packed() -> PackedInt32Array:
	## Every rat's tallies, compact for the network: id, then STATS in order.
	var out := PackedInt32Array()
	for r in rats:
		out.append(r.id)
		for k: String in STATS:
			out.append(int(r.stats.get(k, 0)))
	return out


func apply_stats(p: PackedInt32Array) -> void:
	var w := STATS.size() + 1
	for i in range(0, p.size() - w + 1, w):
		var r := rat_by_id(p[i])
		if r == null:
			continue
		for j in STATS.size():
			r.stats[STATS[j]] = p[i + 1 + j]


func emote(rat: Rat, kind: String) -> bool:
	## An emote: on the results screen (the movement keys), in the lobby and
	## mid-match (H / Hold Y -> RB). Not while piloting a machine or curled up
	## in a cannon; with cheese in paw only Cheer and Taunt (paws are full).
	## "stop" ends one early. Any movement, a jump or a dash cancels it, and a
	## bonk mid-emote knocks the rat x EMOTE_BONK_KNOCK further.
	if rat == null:
		return false
	if kind == "stop":
		if remote != null and rat.emote_t > 0.0:
			remote.act("emote", [kind])
		rat.emote_t = 0.0
		return true
	if not emote_ok(rat, kind):
		return false
	if over and rat.emote == kind and rat.emote_t > 0.0:
		return false   # (held down: it plays to the end, then again)
	rat.emote = kind
	rat.emote_t = EMOTE_TIME
	if remote != null:
		remote.act("emote", [kind])
	return true


func emote_ok(rat: Rat, kind: String) -> bool:
	if not EMOTES.has(kind):
		return false
	if over:
		return true
	if rat.operating >= 0 or rat.in_barrel >= 0 or rat.stun > 0.0 or rat.knock > 0.0 or rat.flying:
		return false
	return rat.carried == 0 or kind == "cheer" or kind == "taunt"


func _emote_broken(r: Rat) -> bool:
	## Moving (beyond a nudge), jumping or dashing ends an emote.
	if r.jumped or r.dashed or r.operating >= 0 or r.in_barrel >= 0:
		return true
	if r.wish.length() > Config.EMOTE_CANCEL_STICK:
		return true
	return Vector2(r.vel.x, r.vel.z).length() > 2.5 and r.knock <= 0.0


func _bots_emote(dt: float) -> void:
	## Bots join in on the results screen: winners celebrate, losers mostly sulk.
	for r in rats:
		if not r.is_bot or r.emote_t > 0.0 or _rng.randf() > dt * 0.7:
			continue
		var pool := ["cheer", "dance", "flip", "taunt"] if r.team == winner else ["flop", "flop", "taunt", "dance"]
		emote(r, pool[_rng.randi() % pool.size()])


func respawn(rat: Rat) -> void:
	## Ctrl+K / hazards. Carried cheese and the material stash stay behind as
	## pickups (moved, not copied), then the rat returns to base empty-pawed.
	## Knocked out in the Menagerie, the rat is already on its way back: its
	## own return comes when it is due (one return, one protection).
	rat.gear_t = 0.0
	if remote != null:
		remote.act("respawn", [])
		return
	if menagerie.downed.has(rat.id):
		return
	if rec != null:
		rec.death(rat)   # (every trip back to base: lava, a fall, an eviction, Ctrl+K)
	rat.printing = 0.0   # (a trip through a printer ends here)
	rat.clip_t = 0.0     # (...and a stay in a catapult's jaws)
	zip.drop(rat)        # (...and a ride on a clothesline)
	siege.release(rat)
	release_grip(rat)
	drop_everything(rat)
	var slot := rat.id % 16
	rat.position = spawn_point(rat.team, slot)
	rat.vel = Vector3.ZERO
	rat.stun = 0.0
	rat.knock = 0.0
	rat.lava_home = -1.0
	rat.lava_strikes = 0
	rat.evict_t = 0.0    # (home already: no second trip for an eviction or a paw)
	rat.evict_hits = 0
	cats._squished.erase(rat.id)
	rat.unstick()
	fx.emit("respawn", rat.position, null)


func release_grip(rat: Rat) -> void:
	## Whoever this rat carries, or is carried by, lets go (Grapple Gloves).
	if rat.holding >= 0:
		grapple.drop(rat)
	if rat.held_obj != "":
		grapple.drop_obj(rat)
	if rat.held_by >= 0:
		var c := rat_by_id(rat.held_by)
		if c != null:
			grapple.drop(c)
		rat.held_by = -1


func send_home(rat: Rat) -> void:
	## Back to base, keeping everything (the Cat Attack: the cheese already
	## fell where the rat was squished).
	rat.printing = 0.0
	rat.clip_t = 0.0
	rat.evict_t = 0.0   # (not thrown out a second time once home)
	rat.evict_hits = 0
	rat.lava_home = -1.0
	zip.drop(rat)
	siege.release(rat)
	release_grip(rat)
	rat.position = spawn_point(rat.team, rat.id % 16)
	rat.vel = Vector3.ZERO
	rat.stun = 0.0
	rat.knock = 0.0
	rat.unstick()
	fx.emit("respawn", rat.position, null)


func unlimited() -> bool:
	## Nobody runs out of scrap, materials or gadgets: Free Build, the
	## playground, and a match started with the cheat code.
	return free_mode or infinite


func cheat_infinite(by: Rat) -> String:
	## The host typed the code in the playground: the match it starts gives
	## everyone infinite resources (typed again: a normal match). Returns what
	## to tell whoever typed it.
	if not lobby:
		return ""
	if replica or remote != null:
		return "Nice try - only the host knows that one."
	infinite_next = not infinite_next
	settings["infinite"] = infinite_next
	toast.emit("CHEAT CODE! The next match gives everyone infinite resources." if infinite_next
		else "Cheat code off: the next match is a normal one.", -1)
	fx.emit("cheat", by.position if by != null else Vector3.ZERO, 1 if infinite_next else 0)
	return ""


func mode_name() -> String:
	## The mode in the one vocabulary the status page, the server log and the
	## server list share (ServerList.MODES has the display names).
	if lobby:
		return "lobby"
	if free_mode:
		return "free"
	if menagerie.on:
		return "menagerie"
	if capture.on:
		return CaptureSystem.MODE
	return "scrap" if scrap_race else "race"


func rulez_live() -> bool:
	## Can the rules be changed while this match runs? (Free Build, the
	## tutorial and the lobby playground play the defaults whatever they are.)
	return not free_mode and not lobby and not bool(settings.get("tutorial", false))


func set_rulez(over: Variant) -> Array[String]:
	## (authority) The owner changed the rules while the match runs. Most take
	## effect at once, for everyone; the ones that only count when a match
	## starts (Rulez.start_only: the map's cheese, the Setup Phase, starting
	## scrap...) keep this match's value and wait for the next. Returns one
	## line per rule that changed now ("Gravity: 0.4x").
	var want := Rulez.clean(over)
	next_rulez = Rulez.overrides(want)
	next_name = Rulez.preset_name(next_rulez)
	settings["next_rulez"] = next_rulez
	if not rulez_live():
		return []
	var now := want.duplicate()
	for id: String in Rulez.start_only():
		now[id] = rulez[id]
	now = arena_rules(now)   # (an arena's own rules stay)
	var lines: Array[String] = []
	for d: Dictionary in Rulez.DEFS:
		var id := String(d["id"])
		if not Rulez.eq(now[id], rulez[id]):
			lines.append("%s: %s" % [d["name"], Rulez.label(id, now[id])])
	# a player who joins from here on builds the match from these
	for old: String in ["mutators", "moon_cheese", "map_cheese", "start_scrap"]:
		settings.erase(old)
	settings["rulez"] = Rulez.overrides(now)
	_use_rulez(now)
	return lines


func apply_rulez(over: Variant, next: Variant = null) -> void:
	## (a player's game) The server's rules as they are now.
	var now := Rulez.clean(over)
	if next is Dictionary:
		next_rulez = Rulez.overrides(Rulez.clean(next))
		next_name = Rulez.preset_name(next_rulez)
	if Rulez.same(now, rulez) or not rulez_live():
		return
	_use_rulez(now)


func _use_rulez(now: Dictionary) -> void:
	var gap := event_gap()
	rulez = now
	mutators = Rulez.mutators(rulez)
	for team in 2:
		remove_meta("bot_moon_plans_%d" % team)   # (gizmos throw differently now: bots work their routes out again)
	if not setup_phase.active:
		moon.next_drop = minf(moon.next_drop, time + moon_every())   # (a joined player's clock too)
	if not replica:
		# what is already counting down keeps to the new times
		var k := event_gap() / maxf(0.01, gap)
		meteors.next_in = rescale(meteors.next_in, k, Config.METEOR_GAP_MAX)
		cats.next_in = rescale(cats.next_in, k, Config.CAT_GAP_MAX)
		office.scale_gaps(k)
		extras.scale_gaps(k)
	for r in rats:
		apply_modifiers(r)
	rulez_applied.emit()


func rescale(left: float, k: float, longest: float) -> float:
	## Seconds left on an event's countdown when Time Between Events becomes k
	## times what it was: never more than the new longest gap, if it grows.
	return minf(left * k, maxf(left, longest * event_gap()))


func arena_rules(r: Dictionary) -> Dictionary:
	## Those rules with the arena's own on top.
	if lobby or not Arenas.has(String(settings.get("arena", ""))) or String(settings.get("map_file", "")) != "":
		return r
	return Rulez.with_mutators(r, Arenas.forced_mutators(String(settings["arena"])))


func set_next_rulez(over: Variant, mode := "") -> void:
	## (lobby) The rules of the match about to start, as the host has them
	## now: cleaned, and sent to everyone in the next snapshot.
	next_rulez = Rulez.overrides(Rulez.clean(over))
	next_name = Rulez.preset_name(next_rulez)
	if mode != "":
		next_mode = mode
	settings["next_rulez"] = next_rulez   # (a player joining later gets it in the welcome)
	settings["next_mode"] = next_mode


func next_rulez_text() -> String:
	## (lobby) One read-only line for everyone waiting: "RULEZ: Jam Factory - Workshop Sale: Free Gizmos, ...".
	var head := "RULEZ: " + (next_name if next_name != "" else "Custom")
	return head if next_rulez.is_empty() else "%s  -  %s" % [head, Rulez.summary(next_rulez, 4)]


static func lobby_settings(race: Dictionary) -> Dictionary:
	## The playground round in front of a match: same host, team and class,
	## and the cheat code's setting if the host had it on.
	var s := {"mode": "lobby", "seed": 1, "goal": 9999, "team": int(race.get("team", 0)), "class": String(race.get("class", "digger")),
		"team_size": 1, "server_name": String(race.get("server_name", "")), "infinite": bool(race.get("infinite", false)),
		"next_mode": String(race.get("mode", "race")), "next_rulez": Rulez.overrides(Rulez.from_settings(race))}   # (what everyone waiting is about to play)
	if race.has("net"):
		s["net"] = race["net"]
		s["port"] = int(race.get("port", Net.DEFAULT_PORT))
	return s


func _take_back(rat: Rat, cell: Vector3i, id: int) -> bool:
	## A swing at one of the things that don't break like a block: a Cheese
	## Decoy (anyone's), your own clothesline pin or printer pad.
	if Blocks.is_decoy(id):
		_dig_decoy(rat, cell, id)
		return true
	if id == Blocks.ZIP_ANCHOR and (zip.owner_of(cell) == rat.id or (zip.has_pin(cell) and zip.team_of(cell) == rat.team)):
		zip.take_back(rat, cell)   # your own team's pin: the line goes in your pack
		fx.emit("break", Vector3(cell), id)
		return true
	if Blocks.is_teleporter(id) and int(tele_owner.get(cell, -1)) == rat.id:
		world.set_block(cell, Blocks.AIR)    # your own pad: straight back into your pack
		_give_gadget(rat, "teleporter", 1)
		fx.emit("break", Vector3(cell), id)
		return true
	return false


func _dig_decoy(rat: Rat, cell: Vector3i, id: int) -> void:
	## Your own Cheese Decoy comes back into your pack; anyone else who digs
	## at it gets a face full of stink: dazed, and it's gone.
	var placer := rat_by_id(int(trap_placer.get(cell, -1)))
	world.set_block(cell, Blocks.AIR)
	if Blocks.trap_team(id) == rat.team:
		_give_gadget(rat, "decoy", 1)
		fx.emit("break", Vector3(cell), id)
		return
	rat.stun = maxf(rat.stun, Config.DECOY_STUN)
	knock_loose(rat)   # (the stink makes you drop what you carry)
	count(placer, "baited")
	rat.vel = Vector3(rat.vel.x * 0.2, 3.5, rat.vel.z * 0.2)
	fx.emit("decoy", Vector3(cell), null)
	got_you(rat, "Cheese Decoy!", "some of the cheese in enemy ground is fake")
	toast.emit("%s dug into your Cheese Decoy. Pee-yew!" % rat.display_name, Blocks.trap_team(id))   # (the decoy's own team only)


func squeak(r: Rat, cell: Vector3i, id: int) -> void:
	## An enemy on a Squeaker Pad (a rat, or a Menagerie machine): a squeak
	## everyone nearby hears, and a beacon for the pad's team. Spent after
	## Config.SQUEAKER_USES squeaks.
	if float(squeak_rest.get(cell, 0.0)) > 0.0:
		return
	var owner := Blocks.trap_team(id)
	var left := int(squeaks.get(cell, Config.SQUEAKER_USES)) - 1
	squeak_rest[cell] = Config.SQUEAKER_REST
	var spot := Vector3(cell) + Vector3(0.5, 0.2, 0.5)
	add_marker(spot, "SQUEAK! %s" % r.display_name, owner, Config.SQUEAKER_MARK)
	fx.emit("squeak", spot, owner)
	if left <= 0:
		squeaks.erase(cell)
		squeak_rest.erase(cell)
		world.set_block(cell, Blocks.AIR)
		fx.emit("poof", spot, null)
	else:
		squeaks[cell] = left


func place_bubble(rat: Rat, cell: Vector3i) -> bool:
	## Bubble Shoes: a bubble block right under the rat's feet, for scrap. Online
	## the player's game asks; the cell must really be under them.
	if rat.gear != "bubbles" or over or not VoxelWorld.in_bounds(cell) or world.get_cell(cell) != Blocks.AIR:
		return false
	var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	if absf(top.y - rat.position.y) > 0.6 or Vector2(top.x - rat.position.x, top.z - rat.position.z).length() > 1.2:
		return false
	if MapGenerator.in_any_base(cell) and not free_mode:
		return false
	if not unlimited():
		if menagerie.available(rat) < Config.BUBBLE_COST:
			return false
		_pay(rat, Config.BUBBLE_COST)
	world.set_block(cell, Blocks.BUBBLE)
	bubbles[cell] = Config.BUBBLE_TIME
	fx.emit("bubble", Vector3(cell), null)
	return true


func _step_bubbles(dt: float) -> void:
	for cell: Vector3i in bubbles.keys():
		var t := float(bubbles[cell]) - dt
		if t > 0.0:
			bubbles[cell] = t
			continue
		bubbles.erase(cell)
		if world.get_cell(cell) == Blocks.BUBBLE:
			world.set_block(cell, Blocks.AIR)
			fx.emit("pop", Vector3(cell), null)


func ground_pound(rat: Rat, cell: Vector3i) -> void:
	## A Ground Slam landed: one dig hit to the block underfoot, by the usual
	## dig rules (TNT lights; gates, team blocks, machines and stashes shrug
	## it off), and a splash that hurts and shoves Menagerie machines nearby.
	## Online the player's game reports it; the block must really be under
	## their feet.
	if over or rat.pound_cd > 0.0 or rat.stun > 0.0:
		return
	var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
	if absf(top.y - rat.position.y) > 0.6 or Vector2(top.x - rat.position.x, top.z - rat.position.z).length() > 1.0:
		return
	rat.pound_cd = Config.POUND_COOLDOWN
	fx.emit("pound", rat.position, null)
	if menagerie != null:
		menagerie.on_slam(rat.position, rat)
	var id := world.get_cell(cell)
	if lobby and lobby_props.has(cell):
		return
	if id == Blocks.TNT:
		light_tnt(cell, 2.0)
		return
	if Blocks.HITS[id] == 0 or Blocks.is_gate(id) or Blocks.is_team_block(id) or Blocks.is_machine(id) or Blocks.is_stash(id):
		return
	if world.layered_gate(cell) >= 0:
		return
	if _take_back(rat, cell, id):
		return   # (a Cheese Decoy goes off; your own pin or pad comes back)
	damage_block(rat, cell, 1)


func spawn_point(team: int, slot := 0) -> Vector3:
	if lobby:
		return MapGenerator.lobby_spawn(team, slot)
	var marks := open_spawns(team)
	if marks.is_empty():
		return MapGenerator.spawn_point(team, slot)
	var c: Vector3i = marks[slot % marks.size()][0]
	return Vector3(c.x + 0.5, c.y, c.z + 0.5)


func spawn_yaw(team: int, slot := 0) -> float:
	if lobby:
		return MapGenerator.lobby_yaw()
	var marks := open_spawns(team)
	return MapGenerator.spawn_yaw(team) if marks.is_empty() else float(marks[slot % marks.size()][1])


func open_spawns(team: int) -> Array:
	## The map's own spawn points for that team (the level editor), but for
	## any built over or dug out since. None: rats start in their base.
	return (MapLayout.spawns[team] as Array).filter(func(e: Array) -> bool: return spawn_open(e[0]))


func spawn_open(c: Vector3i) -> bool:
	var low := world.get_cell(c)
	var high := world.get_cell(c + Vector3i.UP)
	return Blocks.SOLID[low] == 0 and Blocks.SOLID[high] == 0 and low != Blocks.LAVA and high != Blocks.LAVA \
		and Blocks.SOLID[world.get_cell(c + Vector3i.DOWN)] != 0


func launch_power() -> float:
	## Knockback from bonks and cannonballs: a lot more in the playground.
	return Config.LOBBY_LAUNCH if lobby else knockback()


func _lobby_step(dt: float) -> void:
	## The bullseye: fling a rat (or fire a cannonball) into the gold centre.
	var face := Vector3(MapGenerator.LOBBY_BULL) + Vector3(0.0, 0.5, 0.5)
	for r in rats:
		var cd := maxf(0.0, float(_bull_cd.get(r.id, 0.0)) - dt)
		_bull_cd[r.id] = cd
		if cd <= 0.0 and r.center().distance_to(face) < 1.3:
			bullseye(r)


func bullseye(r: Rat) -> void:
	if r != null:
		_bull_cd[r.id] = 3.0
	fx.emit("bullseye", Vector3(MapGenerator.LOBBY_BULL) + Vector3(-0.5, 0.5, 0.5), null)
	toast.emit("BULLSEYE! %s" % (r.display_name if r != null else ""), r.team if r != null else -1)


func play_time() -> float:
	## Seconds of normal play so far (the Setup Phase doesn't count).
	return maxf(0.0, time - setup_time()) if setup_phase.enabled() else time


func drop_everything(rat: Rat, with_gadgets := false) -> void:
	## Carried cheese and the material stash fall where the rat stands, as
	## pickups (moved, never copied). `with_gadgets`: its gadgets go in the
	## stash too (a Scout caught during the Setup Phase).
	capture.drop(rat)   # (Capture the Cheese: a carried wheel falls too)
	if rat.carried > 0:
		drop_carried(rat, rat.carried, 1.0)
	if scrap_race and rat.scrap_held > 0:
		drop_scrap(rat, rat.scrap_held, 1.0)
	var any := false
	for m: String in rat.mats:
		if int(rat.mats[m]) > 0:
			any = true
	var kit := {}
	if with_gadgets:
		var wrench := int(rat.gadgets.get("wrench", 0))
		for g: String in rat.gadgets:
			if int(rat.gadgets[g]) > 0 and g != "wrench":
				kit["g:" + g] = int(rat.gadgets[g])
		rat.gadgets.clear()
		if wrench > 0:
			rat.gadgets["wrench"] = wrench   # (the Tinker Wrench is everyone's: it isn't dropped)
		if rat.equipped != "wrench" or wrench <= 0:
			rat.equipped = ""
	if (any or not kit.is_empty()) and not free_mode:
		var stash := spawn_pickup("stash", rat.position + Vector3(0, 0.4, 0), Vector3(0, 3.0, 0))
		stash.mats = rat.mats.duplicate()
		stash.mats.merge(kit)
		stash.lock_id = rat.id
		stash.lock_t = 1.0
		for m: String in rat.mats:
			rat.mats[m] = 0


func drop_scrap(rat: Rat, n: int, lock_seconds: float) -> void:
	## Scrap Race: unbanked scrap knocked loose, as one pickup anyone can grab
	## (moved, never copied: it leaves the rat's pocket).
	n = mini(n, mini(rat.scrap_held, rat.scrap))
	if n <= 0:
		return
	rat.scrap_held -= n
	rat.scrap -= n
	var ang := _rng.randf() * TAU
	var p := spawn_pickup("scrap", rat.position + Vector3(0, 0.5, 0), Vector3(cos(ang) * 2.0, 4.5, sin(ang) * 2.0))
	p.mats = {"scrap": n}
	p.lock_id = rat.id
	p.lock_t = lock_seconds
	p.from_team = rat.team


func _step_pickups(dt: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p := pickups[i]
		p.lock_t = maxf(0.0, p.lock_t - dt)
		p.wall_cd = maxf(0.0, p.wall_cd - dt)
		if p.express:
			CheeseExpress.watch(p, dt)
		if p.rig:
			continue   # (a Scissor Grabber or Sticky Hand has it: the arm moves it)
		# tiny point-physics: fall, rest on solids, ride conveyors, float out of lava
		var here := world.block_at(p.pos)
		var hung := p.zip >= 0   # on a Clothespin Zip-Line: ZiplineSystem moves it
		if MoonCheese.is_moon(p.kind):
			if here == Blocks.LAVA:
				moon.lava_bounce(p)   # (already piping hot: lava throws it back out)
				here = world.block_at(p.pos)
			elif moon.out_of_bounds(p):
				moon.redrop(p)
				continue
			if moon.idle_out(p, dt):
				pickups.remove_at(i)   # (no gizmo touched it in time: it crumbled away)
				continue
		if here == Blocks.LAVA and p.vel.y < -3.0:
			fx.emit("sizzle", p.pos, 0.5)     # it lands in lava and pops back up on top
		if here == Blocks.WATER and not p.wet and p.vel.y < -3.0:
			fx.emit("splash", p.pos, 0.5)
		elif here != Blocks.WATER and p.wet and p.vel.y > 3.0:
			fx.emit("splash_out", p.pos, 0.5)
		p.wet = here == Blocks.WATER
		if hung:
			pass
		elif here == Blocks.LAVA or world.solid_point(p.pos):
			p.pos.y = floorf(p.pos.y) + 1.15
			p.vel = Vector3.ZERO
		elif here == Blocks.WATER:
			# cheese floats: it drifts up and bobs just under the surface
			p.vel.y = move_toward(p.vel.y, 2.0, 25.0 * dt)
			p.vel.x = move_toward(p.vel.x, 0.0, 4.0 * dt)
			p.vel.z = move_toward(p.vel.z, 0.0, 4.0 * dt)
			var wp := p.pos + p.vel * dt
			if p.vel.y > 0.0 and world.block_at(wp + Vector3(0, 0.3, 0)) != Blocks.WATER:
				wp.y = p.pos.y
				p.vel.y = 0.0
			if world.solid_point(wp):
				wp = p.pos
				p.vel = Vector3.ZERO
			p.pos = wp
		else:
			if p.relay_to >= 0:
				_steer_pass(p, dt)
			_pickup_wall_springs(p)
			var magnet := _belt_magnet(p, dt)   # (cheese next to a belt drifts onto it)
			var blown := rube.blow(p, dt)
			if not blown:   # (a Desk Fan's stream carries it: no falling in there)
				p.vel.y = maxf(p.vel.y - loose_gravity() * dt, -Config.MAX_FALL_SPEED)   # (a rat's own gravity and fall cap: thrown alike, they land alike)
			if p.vel.y > 1.0:
				p.coast = false   # (thrown or sprung up: it stops where it lands, as before; rolling off a ledge keeps coasting)
			var np := p.pos + p.vel * dt
			if p.vel.y > 0.0 and world.solid_point(Vector3(p.pos.x, np.y, p.pos.z)):
				np.y = p.pos.y   # a ceiling stops it (inside the block, the "stuck" rule above would lift it out through the top)
				p.vel.y = 0.0
			var below := world.live_at(Vector3(p.pos.x, np.y - 0.15, p.pos.z))   # (a jammed gizmo is just a block)
			var belt_c := world.belt_under(Vector3(p.pos.x, np.y - 0.15, p.pos.z))   # (a belt lying in its own cell)
			if belt_c.y >= 0:
				below = world.live(belt_c)
			if Blocks.is_angle_spring(below) and p.vel.y <= 0.0:
				# an Angle Spring: up and out, the way it was aimed (the very throw a rat gets)
				p.vel = Rat.angle_launch(Blocks.angle_spring_dir(below), spring_scale())
				var ac := Vector3i(floori(p.pos.x), floori(np.y - 0.15), floori(p.pos.z))
				# thrown from the middle of the spring, where its chalk path starts
				p.pos.x = ac.x + 0.5
				p.pos.z = ac.z + 0.5
				np = p.pos
				fx.emit("spring", p.pos, null)
				CheeseExpress.touch(self, p, ac, int(gizmo_team.get(ac, -1)))
				p.skid = true   # (after the touch, which ends any earlier throw's skid)
			elif below == Blocks.SPRING and p.vel.y <= 0.0:
				p.vel.y = Rat.spring_launch(spring_scale())   # the very bounce a rat gets...
				if Vector2(p.vel.x, p.vel.z).length() < 1.5:
					var ang := _rng.randf() * TAU   # ...and nudge it sideways, so it hops off rather than bouncing forever
					p.vel.x = cos(ang) * 2.2
					p.vel.z = sin(ang) * 2.2
				var sc := Vector3i(floori(p.pos.x), floori(np.y - 0.15), floori(p.pos.z))   # (the spring, before np.y resets)
				np.y = p.pos.y
				fx.emit("spring", p.pos, null)
				CheeseExpress.touch(self, p, sc, int(gizmo_team.get(sc, -1)))
			elif (belt_c.y >= 0 or world.solid_point(Vector3(p.pos.x, np.y - 0.15, p.pos.z))) and p.vel.y <= 0.0:
				var under := belt_c if belt_c.y >= 0 else Vector3i(floori(p.pos.x), floori(np.y - 0.15), floori(p.pos.z))
				np.y = p.pos.y if world.has_micro(under) else world.top_of(under) + 0.15
				p.vel.y = 0.0
				if not Blocks.is_pinwheel(below):
					p.wheel = Vector3i(-9999, 0, 0)   # (off the Pinwheel: its next visit is a new one)
				if Blocks.is_elbow(below):
					_strip_turn(p, under, below)   # (a Paper-Towel Elbow steers it, keeping its speed)
				elif Blocks.is_pinwheel(below):
					_pinwheel_carry(p, under, below, dt)   # (a belt across the way it faces: left, then right)
				elif Blocks.is_conveyor(below):
					# a belt brings it up to the belt's speed: real momentum, kept
					# as it rolls off the end (a short coast, or a long way onto ice)
					p.coast = true
					var hv := Vector2(p.vel.x, p.vel.z)
					var belt := Blocks.conveyor_dir(below) * Config.CONVEYOR_SPEED
					hv = hv.move_toward(Vector2(belt.x, belt.z), Config.CONVEYOR_GRIP * dt)
					p.vel.x = hv.x
					p.vel.z = hv.y
					CheeseExpress.touch_belt(self, p, under, int(gizmo_team.get(under, -1)))
				else:
					var grip := Config.ICE_GLIDE if below == Blocks.ICE else Config.PICKUP_GRIP   # loose things slide across ice and off its end, as rats do
					if p.skid and below != Blocks.ICE:
						grip = maxf(grip, Config.ANGLE_SPRING_SKID)   # landing from an Angle Spring throw: a short skid, like rats
					if is_cheese(p.kind) and below != Blocks.ICE and not (p.yank and p.relay_to >= 0):
						# cheese (every kind) doesn't slide: it stops where it lands off a spring or a
						# throw (ice: it glides). Rolling off a floor gizmo it coasts a little, so a
						# belt, Elbow or Pinwheel can hand it across a one-block gap.
						grip = Config.CHEESE_COAST_GRIP if p.coast and not p.skid else INF
					if magnet or blown:
						grip = 0.0   # (drifting onto a belt, or carried along a fan's stream: they set its speed; Grapple Gloves' yank pulls it home too)
					var hv := Vector2(p.vel.x, p.vel.z).move_toward(Vector2.ZERO, grip * dt)
					p.vel.x = hv.x
					p.vel.z = hv.y
					if hv.length() < 0.05:
						p.skid = false
						p.coast = false
			var up := _onto_spring(p, Vector3(np.x, np.y, p.pos.z)) if world.solid_point(Vector3(np.x, np.y, p.pos.z)) else -1.0
			if up >= 0.0:
				np.y = up   # (rolled into a spring's side: up onto it, as a rat steps up; it bounces next step)
			elif world.solid_point(Vector3(np.x, np.y, p.pos.z)):
				if world.live_at(Vector3(np.x, np.y, p.pos.z)) == Blocks.WALL_SPRING:
					# wall springs bat it back, harder the faster it came in (the kick a rat gets)
					p.vel = Rat.wall_kick(Vector3(-signf(np.x - p.pos.x), 0, 0))
					p.wall_cd = 0.5
					p.skid = false
					fx.emit("spring", p.pos, null)
					var wx := Vector3i(Vector3(np.x, np.y, p.pos.z).floor())
					CheeseExpress.touch(self, p, wx, int(gizmo_team.get(wx, -1)))
				else:
					p.vel.x = 0.0
				np.x = p.pos.x
			up = _onto_spring(p, Vector3(np.x, np.y, np.z)) if world.solid_point(Vector3(np.x, np.y, np.z)) else -1.0
			if up >= 0.0:
				np.y = up
			elif world.solid_point(Vector3(np.x, np.y, np.z)):
				if world.live_at(Vector3(np.x, np.y, np.z)) == Blocks.WALL_SPRING:
					p.vel = Rat.wall_kick(Vector3(0, 0, -signf(np.z - p.pos.z)))
					p.wall_cd = 0.5
					p.skid = false
					fx.emit("spring", p.pos, null)
					var wz := Vector3i(Vector3(np.x, np.y, np.z).floor())
					CheeseExpress.touch(self, p, wz, int(gizmo_team.get(wz, -1)))
				else:
					p.vel.z = 0.0
				np.z = p.pos.z
			if not MoonCheese.is_moon(p.kind):   # (over the edge of the map, high up: it stays on this side. A Moon Cheese drops again)
				np.x = clampf(np.x, 0.1, VoxelWorld.SX - 0.1)
				np.z = clampf(np.z, 0.1, VoxelWorld.SZ - 0.1)
			p.pos = np
		if over:
			continue
		if p.express:
			p.express_dist = roundi(p.express_start.distance_to(p.pos))
			var home := CheeseExpress.bank_team(self, p)
			if home >= 0:
				pickups.remove_at(i)   # (moved into the vault, never copied)
				CheeseExpress.bank(self, p, home)
				continue
		if p.relay_to >= 0:
			p.relay_t += dt
			if p.relay_t > Config.RELAY_AIR:
				p.relay_to = -1   # (missed: ordinary loose cheese now)
				p.yank = false
		for r in rats:
			if r.stun > 0.0 or (p.lock_id == r.id and p.lock_t > 0.0):
				continue
			var pass_for_me := p.relay_to == r.id
			if r.center().distance_to(p.pos) > (Config.RELAY_CATCH if pass_for_me else 0.95):
				continue
			if p.zip >= 0:
				if not zip.enemy_of(p, r):
					continue   # its own team's delivery stays on its pin
				zip.snatch(p)  # an enemy jumped into it: off the pin (and into their paws, if they can hold it)
			if MoonCheese.is_moon(p.kind):
				moon.too_hot(p, r)   # paws can't hold it: a puff of steam, nothing else
				continue
			if p.kind == "cheese":
				if r.carried >= r.capacity():
					continue
				if r.is_bot and p.express and p.express_team == r.team and not CheeseExpress.stalled(p):
					continue   # (a bot never ends its own team's Express run by brushing past it; a stranded one it carries home)
				var midair := pickup_airborne(p)
				r.carried += 1
				if midair and r.class_id == "scout":
					scout_catch(r, p.pos)
				if pass_for_me and not p.yank:
					r.relay_t = Config.RELAY_BOOST_TIME   # a Relay Boost: off you go
					count(r, "air_mail")
					fx.emit("relay_catch", p.pos, r.team)
				if p.vault:
					r.vault_cheese += 1
				if p.from_team >= 0 and p.from_team != r.team:
					tally(r, "stolen")   # one the other team dropped (a bonk, a trap...)
				fx.emit("pickup", p.pos, r.team)
			elif p.kind == "scrap":
				var n := int(p.mats.get("scrap", 0))
				r.scrap += n
				if p.earned:
					tally(r, "scrap", n)   # (fresh loot only: scrap passed about isn't earned twice)
				if scrap_race:
					r.scrap_held += n   # someone's loose scrap: yours now, once you get it home
				fx.emit("pickup_scrap", p.pos, r.team)
			else:
				# only what fits moves; the rest stays on the ground for someone else
				var moved := 0
				for m: String in p.mats.keys():
					var n := int(p.mats[m])
					var take := 0
					if m.begins_with("g:"):
						var g := m.substr(2)   # (a caught Scout's gadgets)
						take = clampi(Config.STACK_MAX - int(r.gadgets.get(g, 0)), 0, n)
						if take > 0:
							_give_gadget(r, g, take)
					else:
						take = clampi(99 - int(r.mats.get(m, 0)), 0, n)
						if take > 0:
							r.mats[m] = int(r.mats.get(m, 0)) + take
					moved += take
					if take >= n:
						p.mats.erase(m)
					else:
						p.mats[m] = n - take
				if moved > 0:
					fx.emit("pickup_stash", p.pos, r.team)
				if not p.mats.is_empty():
					continue
			pickups.remove_at(i)
			break


# ---------------------------------------------------------------- TNT

func light_tnt(cell: Vector3i, fuse: float) -> void:
	if world.get_cell(cell) != Blocks.TNT:
		return
	var entry: Dictionary = tnt.get(cell, {"owner": -1, "fuse": -1.0})
	if float(entry["fuse"]) < 0.0 or float(entry["fuse"]) > fuse:
		entry["fuse"] = fuse
		if not entry.has("cells"):
			entry["cells"] = blast_cells(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS)
		tnt[cell] = entry
		fx.emit("fuse", Vector3(cell), fuse)


func _step_tnt(dt: float) -> void:
	for cell: Vector3i in tnt.keys():
		var entry: Dictionary = tnt[cell]
		if float(entry["fuse"]) < 0.0:
			continue
		entry["fuse"] = float(entry["fuse"]) - dt
		if float(entry["fuse"]) <= 0.0:
			_explode(cell)


func _explode(cell: Vector3i) -> void:
	var entry: Dictionary = tnt.get(cell, {})
	var owner := int(entry.get("owner", -1))
	tally(rat_by_id(owner), "tnt")
	tnt.erase(cell)
	world.set_block(cell, Blocks.AIR)
	blast(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS, Config.TNT_POWER, owner, entry.get("cells", {}))


static var _shapes: Dictionary = {}   # "radius:power:offset" -> [[Vector3i offset, falloff 0..1], ...]


static func blast_shape(radius: float, frac: Vector3) -> Array:
	## The cells a blast reaches and how hard, worked out once per kind of
	## blast (TNT is always centred in its block, so every TNT shares one):
	## [cell offset from the origin's block, 1 at the centre .. 0 at the edge].
	var key := "%.2f:%.2f,%.2f,%.2f" % [radius, frac.x, frac.y, frac.z]
	if _shapes.has(key):
		return _shapes[key]
	var out := []
	var ir := ceili(radius)
	for dx in range(-ir, ir + 1):
		for dy in range(-ir, ir + 1):
			for dz in range(-ir, ir + 1):
				var d := (Vector3(dx, dy, dz) + Vector3(0.5, 0.5, 0.5)).distance_to(frac)
				if d <= radius:
					out.append([Vector3i(dx, dy, dz), 1.0 - d / radius])
	if frac.is_equal_approx(Vector3(0.5, 0.5, 0.5)):
		_shapes[key] = out   # (cached: off-centre blasts - dynamite - vary too much to keep)
	return out


func blast_cells(origin: Vector3, radius: float) -> Dictionary:
	## What a blast at `origin` would hit right now: cell -> falloff for each
	## solid block in reach. TNT works this out when it is placed and keeps it
	## up to date (_tnt_sees), so the bang itself has less to do.
	var c0 := Vector3i(floori(origin.x), floori(origin.y), floori(origin.z))
	var out := {}
	for e: Array in blast_shape(radius, origin - Vector3(c0)):
		var c: Vector3i = c0 + (e[0] as Vector3i)
		if VoxelWorld.in_bounds(c):
			var id := world.get_cell(c)
			if id != Blocks.AIR and id != Blocks.WATER and id != Blocks.LAVA:
				out[c] = e[1]
	return out


func _tnt_sees(cell: Vector3i) -> void:
	## A block appeared: any TNT in reach adds it to what it will hit.
	for t: Vector3i in tnt:
		var entry: Dictionary = tnt[t]
		if not entry.has("cells"):
			continue
		var d := (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(Vector3(t) + Vector3(0.5, 0.5, 0.5))
		if d <= Config.TNT_RADIUS:
			(entry["cells"] as Dictionary)[cell] = 1.0 - d / Config.TNT_RADIUS


func _tnt_entry(cell: Vector3i, owner: int) -> Dictionary:
	## A placed TNT block: who placed it, its fuse (-1: not lit) and the
	## blocks it would blow up, worked out now.
	return {"owner": owner, "fuse": -1.0, "cells": blast_cells(Vector3(cell) + Vector3(0.5, 0.5, 0.5), Config.TNT_RADIUS)}


func across_the_wall(a: Vector3, b: Vector3) -> bool:
	## The Setup Phase wall stands between two points: nothing gets through.
	var mid := world.barrier_x + 1
	return world.barrier_x >= 0 and (a.x < mid) != (b.x < mid)


func blast(origin: Vector3, radius: float, power: float, by := -1, cells: Dictionary = {}, spare_team := false) -> void:
	## The one explosion rule, shared by stationary TNT and Mobile TNT.
	## `spare_team`: Team Blocks and team gates come through untouched (Mobile
	## TNT and Wind-up Decoys: only placed TNT breaks those).
	## Damage is `power` dig hits at the centre, fading to zero at `radius`,
	## and is applied through the normal durability table: dirt vanishes,
	## stone cracks at the edges, obsidian only chips. Never hurts a rat.
	## `cells`: blast_cells() worked out earlier (lit TNT); each is checked
	## again, since blocks may have changed since.
	fx.emit("boom", origin, radius)
	menagerie.on_blast(origin, radius, power, by)
	if cells.is_empty():
		cells = blast_cells(origin, radius)
	var bomber_rat := rat_by_id(by)
	hit_team = bomber_rat.team if bomber_rat != null else -1   # (whose blast: its own team's gizmos earn no refund)
	var was_by := edit_by
	edit_by = by
	for c: Vector3i in cells:
		if across_the_wall(origin, Vector3(c) + Vector3(0.5, 0.5, 0.5)):
			continue
		var falloff: float = cells[c]
		var id := world.get_cell(c)
		if id == Blocks.AIR or id == Blocks.WATER or id == Blocks.LAVA:
			continue   # (gone since it was worked out)
		if id == Blocks.TNT:
			light_tnt(c, 0.25)   # chain reaction
		elif Blocks.is_stash(id):
			hit_stash(c)
		elif spare_team and (world.gate_at(c) >= 0 or Blocks.is_team_block(id)):
			continue   # (Mobile TNT bounces off a team's walls)
		elif world.gate_at(c) >= 0:
			hit_gate(c, (Config.GATE_HP + 1) / 2)    # team gates: two blasts
		elif Blocks.is_team_block(id):
			if damage_block(null, c, maxi(1, int(power * falloff)), true):
				fx.emit("break", Vector3(c), id)   # team blocks: one blast, whoever's they are
		else:
			# breaking goes through set_block, which also discards any carving
			damage_block(null, c, int(power * falloff), true)
	hit_team = -1
	edit_by = was_by
	for r in rats:
		var rd := r.center() - origin
		if rd.length() < radius + 1.6 and not across_the_wall(origin, r.center()):
			var push := rd.normalized() if rd.length() > 0.05 else Vector3.UP
			r.vel = (push * 9.0 + Vector3(0, 6.5, 0)) * knockback()
			var bomber := rat_by_id(by)
			if bomber != null and bomber.team == r.team:
				count(bomber, "osha")   # your own blast, or your teammate in it
			r.knock = 0.5
			r.on_floor = false
			siege.release(r)
			knock_loose(r, 1.0)
	for p in pickups:
		var pd := p.pos - origin
		if pd.length() < radius + 1.0 and not across_the_wall(origin, p.pos) and not p.rig:   # (an arm holding it holds on)
			p.vel = pd.normalized() * 5.0 + Vector3(0, 5.0, 0)
			if MoonCheese.is_moon(p.kind):
				# a blast launches a moon cheese (it is never destroyed) and counts as a
				# gizmo: out along the ground (never down into it, even from a blast
				# above it) and up, hardest right next to the blast
				var flat := Vector3(pd.x, 0.0, pd.z)
				var k := lerpf(1.0, Config.MOON_BLAST_FAR, clampf(pd.length() / (radius + 1.0), 0.0, 1.0))
				p.vel = (flat.normalized() if flat.length() > 0.05 else Vector3.ZERO) * Config.MOON_BLAST_PUSH * k \
					+ Vector3(0, Config.MOON_BLAST_LIFT * lerpf(1.0, 0.75, 1.0 - k), 0)
				var blaster := rat_by_id(by)
				CheeseExpress.touch(self, p, "t%v" % origin.snapped(Vector3.ONE * 0.1), blaster.team if blaster != null else -1, by)
	dynamite.on_blast(origin, radius)
	windup.on_blast(origin, radius)


func _magnet(r: Rat, _dt: float) -> void:
	## The Magnet (gear): while it pulls, every loose scrap and dropped cheese
	## within MAGNET_RANGE flies straight to the rat (the usual pickup rule
	## collects it when it arrives), and on the press the machines near it
	## are tugged off balance toward it (a boss half as much).
	var c := r.center()
	if r.magnet_fired:
		fx.emit("magnet", r.position, r.id)
	for p in pickups:
		if p.kind != "cheese" and p.kind != "scrap":
			continue
		if p.lock_id == r.id and p.lock_t > 0.0:
			continue   # (your own dropped cheese: the lock holds)
		var to := c - p.pos
		var d := to.length()
		if d > Config.MAGNET_RANGE or d < 0.3:
			continue
		p.vel = to.normalized() * Config.MAGNET_PULL + Vector3(0, 1.5, 0)
		p.lock_t = 0.0
		if p.kind == "cheese":
			p.yank = true   # (it is coming to you: no Relay Boost)
			p.relay_to = r.id
	if r.magnet_fired and menagerie.live():
		for a in menagerie.autos:
			if a.held_by >= 0:
				continue
			var to := c - a.center()
			var d := to.length()
			if d > Config.MAGNET_RANGE or d < 0.8:
				continue
			var tug := Config.MAGNET_TUG * (0.5 if a.is_boss() else 1.0)
			a.vel = Vector3(to.x, 0, to.z).normalized() * tug + Vector3(0, 2.5, 0)
			a.knock = 0.3
			a.provoked_by = r.id
			a.provoked_t = time
			fx.emit("mm_whack", a.center(), a.kind)


func whiteout_splash(pos: Vector3, owner_id: int) -> void:
	## A White-Out canister bursts: every cracked block and Team Gate in the
	## 3x3x3 patch round it is as good as new, a battered sentry there gets
	## WHITEOUT_SENTRY_REPAIR hp back. Repairs only: it never builds.
	var centre := Vector3i(pos.floor())
	var fixed := 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				var c := centre + Vector3i(dx, dy, dz)
				if world.damage.has(c):
					world.damage.erase(c)
					fixed += 1
				if gate_damage.has(c):
					gate_damage.erase(c)
					fixed += 1
				if stash_hits.has(c):
					stash_hits.erase(c)
					fixed += 1
				if world.jam.has(c):
					wipe_jam(c)   # (White-Out cleans Grape Jam off, a Permanent Clog too)
					fixed += 1
				if menagerie.sentries.has(c):
					var st: MenagerieSystem.Sentry = menagerie.sentries[c]
					if st.hp < Config.MM_SENTRY_HP:
						st.hp = minf(Config.MM_SENTRY_HP, st.hp + Config.WHITEOUT_SENTRY_REPAIR)
						fixed += 1
						fx.emit("mm_repair", Vector3(c) + Vector3(0.5, 0.8, 0.5), null)
	fx.emit("whiteout", pos, fixed)
	tally(rat_by_id(owner_id), "repairs", fixed)


func jam_splash(pos: Vector3, owner_id: int) -> void:
	## A Grape Jam Jar shatters: every gizmo of another team within
	## JAM_RADIUS is gummed up for JAM_TIME (it stays whole, it just does not
	## act: world.jam), the other team's rats there get sticky paws, and a
	## Menagerie breacher there loses its wall-chewing wind-up. The jammed
	## team is told, once per area. It hurts nothing.
	var thrower := rat_by_id(owner_id)
	var team := thrower.team if thrower != null else -1
	var reach := Config.JAM_RADIUS
	var n := ceili(reach)
	var centre := Vector3i(pos.floor())
	var hit: Array[Vector3i] = []
	if not lobby:
		for dx in range(-n, n + 1):
			for dy in range(-n, n + 1):
				for dz in range(-n, n + 1):
					var c := centre + Vector3i(dx, dy, dz)
					if not VoxelWorld.in_bounds(c) or (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(pos) > reach + 0.5:
						continue
					var side := tape_team(c)
					if side < 0 or side == team:
						continue   # (no gizmo, nobody's, or the thrower's own team's)
					hit.append(c)
		var mode := String(rulez["jam_mode"])
		if mode == "contagious":
			hit = _jam_spread(hit)
		for c: Vector3i in hit:
			_jam(c, mode)
	if not hit.is_empty():
		jam_ver += 1
		_jam_alert(hit)
	for r in rats:
		if r.team != team and not r.flying and r.center().distance_to(pos) <= reach + 0.6:
			r.jam_t = Config.JAM_PAWS_TIME
			r.net_dirty = true
	menagerie.jam_splash(pos, reach)
	fx.emit("jam_splat", pos, hit.size())


func _jam(cell: Vector3i, mode: String) -> void:
	## Gum up the gizmo in `cell`, the way the Grape Jam Mode rule says:
	## stopped for JAM_TIME; stopped until it is cleaned ("permanent"); or,
	## for a belt, elbow, angle spring or pinwheel under "flip", running
	## backwards for JAM_FLIP_TIME (everything else just stops as usual).
	var id := world.get_cell(cell)
	world.flip.erase(cell)
	if mode == "flip" and Blocks.flipped(id) != id:
		world.jam[cell] = time + float(rulez["jam_flip_time"])
		world.flip[cell] = true
	elif mode == "permanent":
		world.jam[cell] = INF
	else:
		world.jam[cell] = time + jam_time()
	rube.jammed(cell)


func _jam_spread(hit: Array[Vector3i]) -> Array[Vector3i]:
	## "Contagious" jam: from the gizmos the splash reached, on to the
	## nearest JAM_SPREAD gizmos of the same team joined to them (touching,
	## face to face), nearest first.
	var out: Array[Vector3i] = hit.duplicate()
	var seen := {}
	for c: Vector3i in hit:
		seen[c] = true
	var edge: Array[Vector3i] = hit.duplicate()
	var extra := 0
	var most := int(rulez["jam_spread"])
	while not edge.is_empty() and extra < most:
		var c: Vector3i = edge.pop_front()
		var side := tape_team(c)
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			var n := c + d
			if extra >= most or seen.has(n) or not VoxelWorld.in_bounds(n) or tape_team(n) != side:
				continue
			seen[n] = true
			out.append(n)
			edge.append(n)
			extra += 1
	return out


func _jam_alert(cells: Array[Vector3i]) -> void:
	## The jammed team's alert: a marker over the gizmo and one callout, for
	## that team only, at most once per JAM_PING_GAP for an area.
	var called: Dictionary = {}
	for c: Vector3i in cells:
		var side := tape_team(c)
		var key := "%d:%v" % [side, c / Config.JAM_PING_AREA]
		if time - float(_jam_alerts.get(key, -999.0)) < Config.JAM_PING_GAP:
			continue
		_jam_alerts[key] = time
		# (a paper pin in the world, like a Squeak Ping: depth-tested, its team's eyes only)
		markers.append({"pos": Vector3(c) + Vector3(0.5, 1.3, 0.5), "text": String(Pings.TEXT["jam"]), "team": side,
			"ttl": Config.JAM_PING, "ping": "jam", "owner": -1, "follow": -1})
		fx.emit("jam_alert", Vector3(c) + Vector3(0.5, 0.5, 0.5), side)
		if not called.has(side):
			called[side] = true
			var item := gizmo_item(world.get_cell(c))
			toast.emit("YOUR %s WAS JAMMED!" % String(ClassDefs.GADGET_NAME.get(item, "gizmo")).to_upper(), side)


func wipe_jam(cell: Vector3i) -> void:
	if world.jam.erase(cell):
		world.flip.erase(cell)
		jam_ver += 1
		fx.emit("jam_wipe", Vector3(cell) + Vector3(0.5, 0.5, 0.5), null)


func _step_jam() -> void:
	## (authority) Grape Jam peels off when its time is up.
	if world.jam.is_empty():
		return
	for c: Vector3i in world.jam.keys():
		if time >= float(world.jam[c]):
			world.jam.erase(c)
			world.flip.erase(c)
			jam_ver += 1
			fx.emit("jam_peel", Vector3(c) + Vector3(0.5, 0.5, 0.5), null)


func jam_packed() -> PackedInt32Array:
	## Every jammed gizmo, for the snapshot: x, y, z, flipped (1 = a Jelly Flip), ...
	var out := PackedInt32Array()
	for c: Vector3i in world.jam:
		out.append_array([c.x, c.y, c.z, 1 if world.flip.has(c) else 0])
	return out


func jam_apply(packed: Variant) -> void:
	## (client) The jammed gizmos as the server has them.
	var now: Dictionary = {}
	var turned: Dictionary = {}
	if packed is PackedInt32Array or packed is Array:
		var a: Array = Array(packed)
		for i in range(0, a.size() - 3, 4):
			var c := Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))
			now[c] = 0.0
			if int(a[i + 3]) == 1:
				turned[c] = true
	if now.keys() != world.jam.keys() or turned.keys() != world.flip.keys():
		world.jam = now
		world.flip = turned
		jam_ver += 1


func impulse_blast(origin: Vector3, by := -1, key := "") -> void:
	## Impulse Grenade: it damages nothing at all (terrain, gadgets, TNT and
	## cheese are left alone). It only shoves: every rat near it, thrower and
	## teammates included, plus Menagerie machines, loose cheese, dynamite and wind-ups, is thrown
	## away from it, hardest right beside it. Carriers keep their cheese (a Giant
	## Wheel carrier takes a knock instead: CaptureSystem.impulse_knock).
	## `by` / `key`: the thrower and a unique id for this grenade (Cheese Express).
	fx.emit("impulse", origin, null)
	var radius := Config.IMPULSE_RADIUS
	for r in rats:
		if r.flying:
			continue
		var k := 0.0 if across_the_wall(origin, r.center()) else _impulse_k(r.center() - origin, radius)
		if k <= 0.0:
			continue
		if r.carried > 0:
			k *= Config.IMPULSE_CARRY
		r.vel = _impulse_dir(r.center() - origin) * Config.IMPULSE_PUSH * k + Vector3(0, Config.IMPULSE_LIFT * k, 0)
		r.vel.y = minf(r.vel.y, Config.IMPULSE_MAX_UP)
		r.knock = 0.45
		r.on_floor = false
		siege.release(r)
		var thrower := rat_by_id(by)
		capture.impulse_knock(r, thrower.team if thrower != null else -1)
	for p in pickups:
		var k := 0.0 if across_the_wall(origin, p.pos) else _impulse_k(p.pos - origin, radius)
		if k > 0.0 and not p.rig:
			p.vel = _impulse_dir(p.pos - origin) * 9.0 * k + Vector3(0, 5.0 * k, 0)
			var thrower := rat_by_id(by)
			CheeseExpress.touch(self, p, key if key != "" else "i%v" % origin, thrower.team if thrower != null else -1, by)
	for s in dynamite.sticks:
		var k := 0.0 if across_the_wall(origin, s.pos) else _impulse_k(s.pos - origin, radius)
		if k > 0.0 and not s.stuck:
			s.vel = _impulse_dir(s.pos - origin) * 11.0 * k + Vector3(0, 4.0 * k, 0)
			s.resting = false
	for w in windup.walkers:
		var k := 0.0 if across_the_wall(origin, w.body.center()) else _impulse_k(w.body.center() - origin, radius)
		if k > 0.0:
			w.body.vel = _impulse_dir(w.body.center() - origin) * 12.0 * k + Vector3(0, 6.0 * k, 0)
			w.body.knock = 0.45
			w.body.on_floor = false
	for a in menagerie.autos:
		var k := _impulse_k(a.center() - origin, radius)
		if k <= 0.0:
			continue
		k *= 0.25 if a.is_boss() else clampf(0.3 / maxf(a.body_r, 0.1), 0.45, 1.0)   # (big machines budge less, as with a bonk)
		a.vel = _impulse_dir(a.center() - origin) * Config.IMPULSE_PUSH * k + Vector3(0, Config.IMPULSE_LIFT * k, 0)
		a.vel.y = minf(a.vel.y, Config.IMPULSE_MAX_UP)
		a.knock = 0.45
		a.on_floor = false


static func _impulse_k(d: Vector3, radius: float) -> float:
	## Strength by distance: full right beside it, half at the edge, none past it.
	var dist := d.length()
	return 0.0 if dist > radius else 1.0 - 0.5 * dist / radius


static func _impulse_dir(d: Vector3) -> Vector3:
	return d.normalized() if d.length() > 0.05 else Vector3.UP


# ---------------------------------------------------------------- abilities

func use_ability(rat: Rat, slot: int, aim: Dictionary = {}, look := Vector3.ZERO) -> String:
	## Returns "" on success or a reason string for the HUD. look: where the
	## player looks (a throwing ability throws that way).
	if over or rat.stun > 0.0:
		return "Can't do that right now"
	if remote != null:
		var list: Array = rat.cls["abilities"]
		if slot >= 0 and slot < list.size() and float(rat.ability_cd[slot]) <= 0.0 and rat.stamina >= (0.0 if free_mode else float(list[slot][3])):
			rat.play_action("use", 0.4)
		return remote.act("use_ability", [slot, wire_aim(aim), look])
	var why := _use_ability(rat, slot, aim, look)
	if why == "" and rec != null and slot >= 0 and slot < (rat.cls["abilities"] as Array).size():
		rec.gear(rat, "ability:" + String((rat.cls["abilities"] as Array)[slot][1]))
	return why


func _use_ability(rat: Rat, slot: int, aim: Dictionary, look: Vector3) -> String:
	var list: Array = rat.cls["abilities"]
	if slot < 0 or slot >= list.size():
		return ""
	var ab: Array = list[slot]
	if float(rat.ability_cd[slot]) > 0.0:
		return "%s is recharging" % ab[1]
	var cost := 0.0 if free_mode else float(ab[3])
	if rat.stamina < cost:
		return "Not enough stamina"
	var err := ""
	match String(ab[0]):
		"superdig": err = _ab_superdig(rat, aim)
		"sniff": err = _ab_marker(rat, _nearest_cheese(rat.position, 30.0), "Cheese", "No cheese scent within 30 blocks")
		"beacon":
			add_marker(rat.position + Vector3(0, 1, 0), "Beacon", rat.team, 120.0)
		"patch": err = _ab_patch(rat, aim)
		"detonate": err = _ab_detonate(rat, aim)
		"free_tnt": err = dynamite.try_throw(rat, look_of(rat, aim, look), false, "dynamite", true)
	if err != "":
		return err
	rat.stamina -= cost
	rat.ability_cd[slot] = float(ab[2])
	rat.play_action("use", 0.4)
	fx.emit("ability", rat.position, ab[0])
	return ""


func look_of(rat: Rat, aim: Dictionary, look: Vector3) -> Vector3:
	## Where a rat is looking: the look it sent, else toward its aim point,
	## else straight ahead.
	if look.length() > 0.01:
		return look.normalized()
	if aim.has("point"):
		var d := Vector3(aim["point"]) - rat.eye()
		if d.length() > 0.01:
			return d.normalized()
	return Vector3(-sin(rat.yaw), 0.15, -cos(rat.yaw)).normalized()


func got_you(r: Rat, what: String, tip: String) -> void:
	## "What got you": a hand note for the player who was just caught, naming
	## what did it and how to avoid it next time. At most one every
	## GOT_YOU_GAP seconds, so a pile-up reads as one note.
	if r == null or r.is_bot or lobby or free_mode or over or r is Automaton:
		return
	if time - float(_got_t.get(r.id, -99.0)) < Config.GOT_YOU_GAP:
		return
	_got_t[r.id] = time
	tell(r, "%s  -  %s" % [what, tip])


func tell(r: Rat, text: String) -> void:
	## A personal message: only that rat's player sees it, as a hand note (the
	## server sends it to that seat alone; nobody else's sticky note gets it).
	if r != null and text != "":
		notice.emit(r.id, text)


func add_marker(pos: Vector3, text: String, team: int, ttl: float) -> void:
	markers.append({"pos": pos, "text": text, "team": team, "ttl": ttl})


func _ab_marker(rat: Rat, where: Variant, label: String, fail: String) -> String:
	if where == null:
		return fail
	add_marker(where, label, rat.team, 14.0)
	return ""


func _nearest_poi(from: Vector3, radius: float) -> Variant:
	var best: Variant = null
	var best_d := radius
	for p in world.points_of_interest:
		var d := p.distance_to(from)
		if d < best_d and d > 3.0:
			best_d = d
			best = p
	return best


func _nearest_cheese(from: Vector3, radius: float) -> Variant:
	var best: Variant = null
	var best_d := radius
	for c: Vector3i in world.cheese_cells:
		var p := Vector3(c) + Vector3(0.5, 0.5, 0.5)
		var d := p.distance_to(from)
		if d < best_d:
			best_d = d
			best = p
	for pk in pickups:
		if pk.kind == "cheese" and pk.pos.distance_to(from) < best_d:
			best_d = pk.pos.distance_to(from)
			best = pk.pos
	return best


func _ab_patch(rat: Rat, aim: Dictionary) -> String:
	if aim.is_empty():
		return "Aim at a surface to patch"
	var n := Vector3i(aim["normal"])
	var c := Vector3i(aim["cell"]) + n
	var placed := 0
	for a in range(-1, 2):
		for b in range(-1, 2):
			var off := Vector3i(a, b, 0)
			if n.x != 0:
				off = Vector3i(0, a, b)
			elif n.y != 0:
				off = Vector3i(a, 0, b)
			if can_place_at(rat, c + off, Blocks.STONE) == "":
				world.set_block(c + off, Blocks.STONE)   # (stone: a Builder's patch holds)
				_mark_placed(rat, c + off)
				placed += 1
	if placed == 0:
		return "Nothing to patch there"
	fx.emit("place", Vector3(c), Blocks.STONE)
	return ""


func _ab_superdig(rat: Rat, aim: Dictionary) -> String:
	## Digger: one heavy swing. Double damage on the aimed block plus the
	## 3x3x3 brush around it.
	if aim.is_empty():
		return "Aim at something to Super Dig"
	var cell := Vector3i(aim["cell"])
	if (Vector3(cell) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.eye()) > Config.DIG_REACH + 1.0:
		return "Too far"
	if rat.net_peer != 0 and not sees_cell(rat.eye(), cell):
		return "Too far"   # (an online player's swing: in view, not through a wall, as try_dig asks)
	var id := world.get_cell(cell)
	if Blocks.HITS[id] == 0 or id == Blocks.TNT or Blocks.is_gate(id) or Blocks.is_machine(id) or Blocks.is_team_block(id):
		return "Super Dig needs something diggable"
	rat.dig_cd = rat.dig_interval()
	rat.play_action("dig", 0.35)
	if not _take_back(rat, cell, id):
		if damage_block(rat, cell, 99 if free_mode else 2):
			_note_dug(rat, cell)
	_brush(rat, cell, 1, 99 if free_mode else 1)
	return ""


func _ab_detonate(rat: Rat, aim: Dictionary) -> String:
	var best := Vector3i.ZERO
	var best_d := 80.0
	var from := rat.position
	# Aiming at a TNT charge triggers the one nearest to the aim point.
	if not aim.is_empty():
		from = Vector3(Vector3i(aim["cell"]))
	for cell: Vector3i in tnt:
		var entry: Dictionary = tnt[cell]
		if int(entry["owner"]) != rat.id and not free_mode:
			continue
		var d := Vector3(cell).distance_to(from)
		if d < best_d:
			best_d = d
			best = cell
	if best_d >= 80.0:
		return "No TNT of yours within 80 blocks"
	light_tnt(best, 0.3)
	return ""


# ---------------------------------------------------------------- economy

func can_shop(rat: Rat) -> bool:
	return free_mode or bool(rat.cls["remote_shop"]) or in_base(rat)


# ---------------------------------------------------------------- team stash

func near_stash(rat: Rat) -> bool:
	## Standing within reach of one of your team's stashes.
	var f := rat.feet_cell()
	var r := ceili(Config.STASH_REACH)
	var own := Blocks.STASH_BLUE if rat.team == 0 else Blocks.STASH_RED
	for dy in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := f + Vector3i(dx, dy, dz)
				if world.get_cell(c) == own and (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(rat.center()) <= Config.STASH_REACH + 0.5:
					return true
	return false


func can_use_stash(rat: Rat) -> bool:
	return not free_mode and (in_base(rat) or near_stash(rat))


func stash_move(rat: Rat, key: String, amount: int) -> String:
	## Positive amount: put that much into the team pool. Negative: take it out.
	## Only scrap and building materials; cheese never goes in a stash.
	if remote != null:
		return remote.act("stash_move", [key, amount])
	if not Config.STASH_KEYS.has(key) or amount == 0:
		return "Stashes hold scrap, dirt, stone, ice, obsidian and crystal"
	if over:
		return "Match is over"
	if not can_use_stash(rat):
		return "Stand at your base or next to one of your team stashes"
	var bank: Dictionary = team_bank[rat.team]
	var have := rat.scrap if key == "scrap" else int(rat.mats.get(key, 0))
	var n := amount
	if n > 0:
		n = mini(n, have)
		if n <= 0:
			return "You have no %s to put in" % key
	else:
		n = -mini(-n, int(bank[key]))
		if key != "scrap":
			n = -mini(-n, 99 - have)
		if n >= 0:
			return "Nothing to take" if int(bank[key]) == 0 else "Your pack is full of %s" % key
	bank[key] = int(bank[key]) + n
	if key == "scrap":
		rat.scrap -= n
	else:
		rat.mats[key] = have - n
	fx.emit("buy", rat.position, "stash")
	return ""


func hit_stash(cell: Vector3i) -> void:
	## Only explosions hurt a stash; enough of them break it. The pool is kept.
	var id := world.get_cell(cell)
	stash_hits[cell] = int(stash_hits.get(cell, 0)) + 1
	if int(stash_hits[cell]) < Config.STASH_BLASTS:
		fx.emit("hit", Vector3(cell), {"id": id, "ratio": float(stash_hits[cell]) / float(Config.STASH_BLASTS)})
		return
	world.set_block(cell, Blocks.AIR)
	fx.emit("break", Vector3(cell), id)
	toast.emit("Your team stash was blown apart! (The team's pool is safe.)", Blocks.stash_team(id))   # (the owners only)


func try_buy(rat: Rat, item_id: String) -> String:
	if remote != null:
		return remote.act("try_buy", [item_id])
	var item := ClassDefs.shop_item(item_id)
	if item.is_empty():
		return "Unknown item"
	if over:
		return "Match is over"
	if not can_shop(rat):
		return "Return to your base to use the workshop"
	if item.has("menagerie") and bool(item["menagerie"]) != menagerie.on and not menagerie.sandbox:
		return "That's only sold in the Mechanical Menagerie"
	if item["kind"] == "sandbox":
		return Sandbox.take(self, rat, item_id)
	var q := buy_quote(rat, item_id)
	if q.why != "":
		return q.why
	var qty := q.qty
	_pay(rat, q.cost)
	if item["kind"] == "gear":
		release_grip(rat)      # (the gloves' own cooldown would land on the new piece)
		rat.gear = item_id     # one gear slot: a new piece replaces the old one
		rat.gear_cd = 0.0
		rat.shield_t = 0.0
		rat.bubbles_on = false
		if item_id == "shroombag":
			rat.shrooms = Config.SHROOM_BAG_START
	elif item["kind"] == "upgrade":
		rat.upgrades[item_id] = rat.up(item_id) + 1   # (one tier at a time; kept for the match)
	elif item["kind"] == "gadget":
		rat.gadgets[item_id] = int(rat.gadgets.get(item_id, 0)) + qty   # (the quote only sells what fits)
		if rat.equipped == "":
			rat.equipped = item_id
	else:
		rat.mats[item_id] = int(rat.mats.get(item_id, 0)) + qty
	fx.emit("buy", rat.position, item_id)
	return ""


class BuyQuote:
	## What the workshop would sell right now: `qty` units for `cost` scrap,
	## or a reason (`why`) it can't (the cost is still given).
	var qty := 0
	var cost := 0
	var why := ""

	func _init(q: int, c: int, w: String) -> void:
		qty = q
		cost = c
		why = w

	func _to_string() -> String:
		return "%d for %d%s" % [qty, cost, "" if why == "" else " (%s)" % why]


func buy_quote(rat: Rat, item_id: String) -> BuyQuote:
	## The one sum the workshop shows and checkout charges. Only what fits is sold - a bundle with room for part of it
	## sells that part, at its share of the price (rounded up); a Teleporter
	## Set tops you up to a full set the same way. "why" is set when it can't
	## be bought now (the cost is still given). Shared colony scrap counts.
	var item := ClassDefs.shop_item(item_id)
	if item.is_empty():
		return BuyQuote.new(0, 0, "Unknown item")
	var bundle := maxi(1, int(item["qty"]))
	var full := price(rat, item_id)
	var fit := bundle
	var why := ""
	if item["kind"] == "gear":
		if rat.gear == item_id:
			why = "You are already wearing the %s" % item["name"]
	elif item["kind"] == "upgrade":
		if rat.up(item_id) >= ClassDefs.tiers_of(item_id):
			why = ("You already have the %s" % item["name"]) if ClassDefs.tiers_of(item_id) == 1 \
				else "%s is fully upgraded (tier %d)" % [item["name"], ClassDefs.tiers_of(item_id)]
	elif item_id == "teleporter" and not free_mode:
		var out := 0
		for pad: Array in tele_pads():
			if int(pad[4]) == rat.id:
				out += 1
		fit = bundle - int(rat.gadgets.get("teleporter", 0)) - out
		if fit <= 0:
			why = "You already have a set of teleporters"
	elif item["kind"] == "sandbox":
		if not menagerie.sandbox:
			why = "The Sandbox is only open in Free Build"
	elif item["kind"] == "gadget":
		var cap := int(item.get("max", Config.STACK_MAX))
		fit = mini(bundle, cap - int(rat.gadgets.get(item_id, 0)))
		if fit <= 0:
			why = "Pack is full of %s (max %d)" % [ClassDefs.GADGET_NAME[item_id], cap]
	else:
		fit = mini(bundle, 99 - int(rat.mats.get(item_id, 0)))
		if fit <= 0:
			why = "Can't carry more %s" % item_id
	fit = maxi(fit, 0)
	var cost := full if fit <= 0 or fit >= bundle else ceili(float(full * fit) / float(bundle))
	if why == "" and menagerie.available(rat) < cost:
		why = "Need %d scrap (you have %d)" % [cost, menagerie.available(rat)]
	return BuyQuote.new(fit, cost, why)


func _pay(rat: Rat, cost: int) -> void:
	## Pay for something already checked affordable (the Menagerie's colony
	## shares its scrap: the pool tops up what you carry).
	if menagerie.on:
		menagerie.spend(rat, cost)
	else:
		rat.scrap -= cost


func try_change_class(rat: Rat, class_id: String) -> String:
	## At base the switch is now (15 s cooldown between changes). Away from base
	## the pick is queued in Rat.next_class and happens the next time the rat
	## is home, walking in or respawning (_check_next_class). Picking your own
	## class again cancels a queued switch.
	if remote != null:
		return remote.act("try_change_class", [class_id])
	if not ClassDefs.CLASSES.has(class_id):
		return "Unknown class"
	# Permission check: the creative class is only ever granted by the authority.
	if class_id == "maestro" and not free_mode:
		return "Chisel Maestro is only available in Free Build"
	if class_id == rat.class_id:
		rat.next_class = ""
		return ""
	if not free_mode and not in_base(rat):
		rat.next_class = class_id
		return ""
	if rat.class_cd > 0.0 and not free_mode:
		return "You can switch class again in %d s" % ceili(rat.class_cd)
	_switch_class(rat, class_id)
	return ""


func _switch_class(rat: Rat, class_id: String) -> void:
	rat.next_class = ""
	rat.class_cd = 15.0
	rat.set_class(class_id, true)
	rat.ability_cd = [2.0, 2.0]
	if rat.carried > rat.capacity():
		drop_carried(rat, rat.carried - rat.capacity(), 0.5)
	fx.emit("ability", rat.position, "class")


func _check_next_class(rat: Rat) -> void:
	## A class picked away from base takes over once the rat is home and the
	## cooldown has run out (a respawn puts it home, so that counts too).
	if rat.next_class != "" and not over and rat.class_cd <= 0.0 and in_base(rat):
		_switch_class(rat, rat.next_class)
