extends Node
## Steam front door (autoload "SteamLink"): hosting for friends and invites.
##
## Every call into Steam is in this file. The game talks to Steam through the
## GodotSteam add-on (the "Steam" engine singleton and SteamMultiplayerPeer),
## which only the Steam desktop builds carry: a web, Android or plain desktop
## build has no add-on, `on` stays false, and nothing here does anything.
##
## What it does when Steam is up:
##  - a host's game opens a friends-only Steam lobby, so friends see "Join
##    Game" in their friends list and the host can send invites;
##  - an accepted invite (or a launch from one: `+connect_lobby <id>`) joins
##    that lobby, checks the game versions match, and hands the host's Steam
##    id to Net, which connects over Steam's own relay (no port forwarding).
##
## Steam is always reached by method NAME (`api.call`), never by a typed
## reference, so the project still parses where the add-on is missing, and
## tests can put a stand-in object in its place (`start(stand_in)`).

signal changed                            # Steam came up or went, or a lobby opened or closed
signal invite_accepted(lobby_id: int)     # the player accepted a friend's invite (or pressed Join Game)
signal lobby_ready(host_id: int)          # joiner: we're in the lobby; connect to this Steam id
signal lobby_failed(reason: String)       # a lobby could not be opened or joined

const LOBBY_FRIENDS_ONLY := 1             # Steam's ELobbyType: friends can see and join it
const FRIEND_FLAG_IMMEDIATE := 4          # Steam's EFriendFlags: people on the friends list
const RESULT_OK := 1                      # Steam's EResult / chat-room-enter "success"
const FRIENDS_MAX := 500                  # the most friends the in-game list reads
const LAUNCH_ARG := "+connect_lobby"      # Steam starts the game with this and a lobby id for an invite
## What the add-on must offer for hosting and invites to work.
const NEEDED := ["steamInitEx", "run_callbacks", "getSteamID", "getPersonaName", "createLobby", "joinLobby",
	"leaveLobby", "setLobbyData", "getLobbyData", "getLobbyOwner", "inviteUserToLobby"]
const NEEDED_SIGNALS := ["lobby_created", "lobby_joined", "join_requested"]
## SteamMultiplayerPeer's name for "which Steam account is this peer" has changed between versions.
const PEER_ID_NAMES := ["get_steam_id_for_peer_id", "get_steam64_from_peer_id", "get_steam_id_from_peer_id"]
const JOIN_WHY := {
	2: "That game has ended.",
	3: "You aren't allowed into that game.",
	4: "That game is full.",
	6: "You are banned from that game.",
}

var api: Object = null                    # the Steam singleton (or a test stand-in); null when Steam is off
var on := false                           # Steam is running and signed in
var present := false                      # this build carries the add-on (it may still be off: Steam not running)
var why := ""                             # why Steam is off, for the player
var steam_id := 0
var persona := ""                         # the player's Steam name, cleaned like any rat name
var lobby := 0                            # the Steam lobby we are in (0 = none)
var hosting := false                      # that lobby is ours
var problem := ""                         # host: why the lobby didn't open ("" once it has)
var peer_maker := Callable()              # tests: makes the multiplayer peer instead of SteamMultiplayerPeer
var _opening := false
var _joining := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # Steam's callbacks keep running while a host's game is paused
	if DedicatedServer.parse_args().has("server"):
		why = "A dedicated server doesn't use Steam."
		return
	start()


func _process(_delta: float) -> void:
	if on:
		api.call("run_callbacks")


# ---------------------------------------------------------------- start / stop

func start(stand_in: Object = null) -> bool:
	## Brings Steam up. Returns whether it worked; `why` says why not.
	stop()
	var steam := stand_in
	if steam == null:
		if not Engine.has_singleton("Steam"):
			why = "This build has no Steam add-on."
			return false
		steam = Engine.get_singleton("Steam")
	present = true
	for method: String in NEEDED:
		if not steam.has_method(method):
			return _off("The Steam add-on has no %s (a different GodotSteam version?)." % method)
	for sig: String in NEEDED_SIGNALS:
		if not steam.has_signal(sig):
			return _off("The Steam add-on has no %s signal (a different GodotSteam version?)." % sig)
	var res: Variant = steam.callv("steamInitEx", init_args(method_info(steam, "steamInitEx"), Config.STEAM_APP_ID))
	if not (res is Dictionary) or int((res as Dictionary).get("status", 1)) != 0:
		var said := String((res as Dictionary).get("verbal", "")) if res is Dictionary else ""
		return _off("Steam isn't running%s." % ("" if said == "" else " (%s)" % said))
	api = steam
	api.connect("lobby_created", _on_lobby_created)
	api.connect("lobby_joined", _on_lobby_joined)
	api.connect("join_requested", _on_join_requested)
	if api.has_method("initRelayNetworkAccess"):
		api.call("initRelayNetworkAccess")   # (warms up Steam's relay, so the first friend connects sooner)
	steam_id = int(api.call("getSteamID"))
	persona = Net.clean_name(api.call("getPersonaName"))
	on = true
	why = ""
	Log.info("steam: signed in as %s" % persona)
	changed.emit()
	return true


func stop() -> void:
	if api != null:
		leave()
		for pair: Array in [["lobby_created", _on_lobby_created], ["lobby_joined", _on_lobby_joined], ["join_requested", _on_join_requested]]:
			if api.is_connected(String(pair[0]), pair[1]):
				api.disconnect(String(pair[0]), pair[1])
	api = null
	on = false
	present = false
	why = ""
	steam_id = 0
	persona = ""
	lobby = 0
	hosting = false
	problem = ""
	_opening = false
	_joining = 0


func _off(reason: String) -> bool:
	why = reason
	Log.info("steam: off: %s" % reason)
	return false


static func method_info(obj: Object, method: String) -> Dictionary:
	## The entry for `method` in an object's method list ({} if it has none).
	for e: Dictionary in obj.get_method_list():
		if String(e.get("name", "")) == method:
			return e
	return {}


static func init_args(info: Dictionary, app_id: int) -> Array:
	## The arguments for steamInitEx, whose list has changed between GodotSteam
	## versions ((app id, embed callbacks) now; (retrieve stats, app id, embed
	## callbacks) before). The whole-number argument is the app id; every
	## switch is off: this file runs the callbacks itself and asks for no stats.
	var out: Array = []
	for a: Dictionary in info.get("args", []):
		match int(a.get("type", TYPE_NIL)):
			TYPE_INT:
				out.append(app_id)
			TYPE_BOOL:
				out.append(false)
			_:
				out.append(null)
	return out


# ---------------------------------------------------------------- lobbies

func open_lobby(seats: int) -> void:
	## Host: a friends-only lobby for this game. `changed` when it is open,
	## `lobby_failed` if Steam refuses.
	if not on:
		return
	leave()
	problem = ""
	_opening = true
	api.call("createLobby", LOBBY_FRIENDS_ONLY, maxi(seats, 2))


func join_lobby(id: int) -> void:
	## Joiner: enter a friend's lobby. `lobby_ready` with the host's Steam id
	## when it's safe to connect, `lobby_failed` otherwise.
	if not on:
		lobby_failed.emit(why if why != "" else "Steam isn't running.")
		return
	leave()
	_joining = id
	api.call("joinLobby", id)


func leave() -> void:
	## Out of whatever lobby we are in or entering.
	var was := lobby if lobby != 0 else _joining
	if was != 0 and api != null:
		api.call("leaveLobby", was)
	var had := lobby != 0
	lobby = 0
	hosting = false
	problem = ""
	_opening = false
	_joining = 0
	if had:
		changed.emit()


func _on_lobby_created(result: int, id: int) -> void:
	if not _opening:
		return
	_opening = false
	if result != RESULT_OK or id == 0:
		Log.info("steam: could not open a lobby (%d)" % result)
		problem = "Steam couldn't open a lobby (code %d), so friends can't be invited right now. Host again in a moment." % result
		lobby_failed.emit(problem)
		changed.emit()
		return
	lobby = id
	hosting = true
	api.call("setLobbyData", id, "v", str(Net.PROTOCOL))
	api.call("setLobbyData", id, "gv", Net.game_version())
	api.call("setLobbyData", id, "name", "%s's burrow" % persona)
	Log.info("steam: lobby %d open" % id)
	changed.emit()


func _on_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if id != _joining or id == 0:
		return   # (the host is told it "joined" its own new lobby too)
	_joining = 0
	if response != RESULT_OK:
		lobby_failed.emit(String(JOIN_WHY.get(response, "Steam couldn't join that game (code %d)." % response)))
		return
	var theirs := String(api.call("getLobbyData", id, "v"))
	if theirs != str(Net.PROTOCOL):
		var their_game := String(api.call("getLobbyData", id, "gv"))
		api.call("leaveLobby", id)
		lobby_failed.emit("That game runs a different version of Burrow Wars (theirs %s, yours %s). Update both and try again." % [
			their_game if their_game != "" else "unknown", Net.game_version()])
		return
	var host_id := int(api.call("getLobbyOwner", id))
	if host_id == 0 or host_id == steam_id:
		api.call("leaveLobby", id)
		lobby_failed.emit("That game has ended.")
		return
	lobby = id
	hosting = false
	Log.info("steam: joined lobby %d" % id)
	changed.emit()
	lobby_ready.emit(host_id)


func _on_join_requested(id: int, _friend: int) -> void:
	if id != 0 and id != lobby:
		invite_accepted.emit(id)


static func lobby_from_args(args: PackedStringArray) -> int:
	## The lobby a launch asked for ("+connect_lobby <id>"), or 0.
	var at := args.find(LAUNCH_ARG)
	if at < 0 or at + 1 >= args.size() or not args[at + 1].is_valid_int():
		return 0
	return maxi(args[at + 1].to_int(), 0)


func launch_lobby() -> int:
	## The lobby this run of the game was started for (an invite accepted
	## while the game was closed), or 0.
	if not on:
		return 0
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	return lobby_from_args(args)


# ---------------------------------------------------------------- invites

func can_invite() -> bool:
	return on and lobby != 0


func host_line() -> String:
	## What a Steam host is told when their game is up.
	if problem != "":
		return problem
	return "Friends can join through Steam: open the pause menu and press Invite friends."


func overlay_on() -> bool:
	## Can Steam's own overlay be drawn over the game? (The player can switch
	## it off in Steam, and some launch setups never have it.)
	return on and api.has_method("isOverlayEnabled") and api.has_method("activateGameOverlayInviteDialog") \
		and bool(api.call("isOverlayEnabled"))


func open_overlay_invite() -> bool:
	## Steam's own "invite friends" window, over the game.
	if not can_invite() or not overlay_on():
		return false
	api.call("activateGameOverlayInviteDialog", lobby)
	return true


func friends() -> Array[Dictionary]:
	## The friends list for the in-game invite page: {id, name, online},
	## people who are online first, then by name.
	var out: Array[Dictionary] = []
	if not on:
		return out
	for method: String in ["getFriendCount", "getFriendByIndex", "getFriendPersonaName", "getFriendPersonaState"]:
		if not api.has_method(method):
			return out
	var n := mini(int(api.call("getFriendCount", FRIEND_FLAG_IMMEDIATE)), FRIENDS_MAX)
	for i in n:
		var id := int(api.call("getFriendByIndex", i, FRIEND_FLAG_IMMEDIATE))
		if id == 0:
			continue
		var friend_name := String(api.call("getFriendPersonaName", id)).strip_edges()
		out.append({"id": id, "name": friend_name if friend_name != "" else "(no name)",
			"online": int(api.call("getFriendPersonaState", id)) != 0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["online"]) != bool(b["online"]):
			return bool(a["online"])
		return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0)
	return out


func invite_friend(id: int) -> bool:
	return can_invite() and bool(api.call("inviteUserToLobby", lobby, id))


# ---------------------------------------------------------------- the connection

func peer_ready() -> bool:
	## Can this build make a Steam connection at all?
	return on and (peer_maker.is_valid() or (ClassDB.class_exists("SteamMultiplayerPeer") and ClassDB.can_instantiate("SteamMultiplayerPeer")))


func _new_peer() -> MultiplayerPeer:
	if peer_maker.is_valid():
		return peer_maker.call() as MultiplayerPeer
	return ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer


static func peer_args(info: Dictionary, first: int) -> Array:
	## The arguments for SteamMultiplayerPeer.create_host / create_client,
	## whose lists have changed between versions. The first whole number is
	## `first` (create_client: the host's Steam id), later ones the virtual
	## port 0, and an options list is empty.
	var out: Array = []
	var used := false
	for a: Dictionary in info.get("args", []):
		match int(a.get("type", TYPE_NIL)):
			TYPE_INT:
				out.append(0 if used else first)
				used = true
			TYPE_ARRAY:
				out.append([])
			TYPE_BOOL:
				out.append(false)
			_:
				out.append(null)
	return out


func host_peer() -> Array:
	## [peer, ""] for a new Steam host connection, or [null, why not].
	return _peer("create_host", 0)


func client_peer(host_id: int) -> Array:
	## [peer, ""] for a connection to a host's Steam id, or [null, why not].
	return _peer("create_client", host_id)


func _peer(method: String, first: int) -> Array:
	if not on:
		return [null, why if why != "" else "Steam isn't running."]
	if not peer_ready():
		return [null, "This build's Steam add-on can't carry a game (no SteamMultiplayerPeer)."]
	var peer := _new_peer()
	if peer == null or not peer.has_method(method):
		return [null, "This build's Steam add-on can't carry a game (no %s)." % method]
	var err: Variant = peer.callv(method, peer_args(method_info(peer, method), first))
	if not (err is int) or int(err) != OK:
		return [null, "Steam couldn't open the connection (error %s)." % str(err)]
	return [peer, ""]


static func peer_steam_id(peer: MultiplayerPeer, id: int) -> int:
	## The Steam account behind a connected peer (0 if this add-on can't say).
	if peer == null:
		return 0
	for method: String in PEER_ID_NAMES:
		if peer.has_method(method):
			var got: Variant = peer.call(method, id)
			return int(got) if got is int else 0
	return 0
