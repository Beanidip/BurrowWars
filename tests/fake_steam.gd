extends RefCounted
## A stand-in for the GodotSteam "Steam" singleton, for tests/test_runner.gd
## (steam_friends): the same method and signal names SteamLink uses, answering
## at once and noting every call.

signal lobby_created(result: int, id: int)
signal lobby_joined(id: int, permissions: int, locked: bool, response: int)
signal join_requested(id: int, friend: int)

const ME := 7001

var running := true
var overlay := true
var calls: Array = []            # [method, args...] in order
var init_with: Array = []
var ticks := 0
var data: Dictionary = {}        # lobby -> {key: value}
var owners: Dictionary = {}      # lobby -> the Steam id that owns it
var next_lobby := 9001
var create_result := 1
var join_response := 1
var friend_list: Array = [[11, "Zed", 0], [12, "amy", 1], [13, "Bob", 3]]   # [id, name, persona state]


func steamInitEx(app_id: int, embed_callbacks: bool) -> Dictionary:
	init_with = [app_id, embed_callbacks]
	return {"status": 0 if running else 2, "verbal": "Steamworks active" if running else "no Steam client"}


func run_callbacks() -> void:
	ticks += 1


func getSteamID() -> int:
	return ME


func getPersonaName() -> String:
	return "Cheddar [Pro]"


func createLobby(kind: int, seats: int) -> void:
	calls.append(["createLobby", kind, seats])
	if create_result != 1:
		lobby_created.emit(create_result, 0)
		return
	var id := next_lobby
	next_lobby += 1
	owners[id] = ME
	data[id] = {}
	lobby_created.emit(1, id)
	lobby_joined.emit(id, 0, false, 1)   # (Steam tells a host it entered its own lobby, too)


func joinLobby(id: int) -> void:
	calls.append(["joinLobby", id])
	lobby_joined.emit(id, 0, false, join_response)


func leaveLobby(id: int) -> void:
	calls.append(["leaveLobby", id])


func setLobbyData(id: int, key: String, value: String) -> bool:
	if not data.has(id):
		data[id] = {}
	(data[id] as Dictionary)[key] = value
	return true


func getLobbyData(id: int, key: String) -> String:
	return String((data.get(id, {}) as Dictionary).get(key, ""))


func getLobbyOwner(id: int) -> int:
	return int(owners.get(id, 0))


func inviteUserToLobby(lobby: int, friend: int) -> bool:
	calls.append(["inviteUserToLobby", lobby, friend])
	return friend != 13   # (Bob can't be reached)


func isOverlayEnabled() -> bool:
	return overlay


func activateGameOverlayInviteDialog(lobby: int) -> void:
	calls.append(["activateGameOverlayInviteDialog", lobby])


func getFriendCount(_flags: int) -> int:
	return friend_list.size()


func getFriendByIndex(index: int, _flags: int) -> int:
	return int((friend_list[index] as Array)[0])


func getFriendPersonaName(id: int) -> String:
	for f: Array in friend_list:
		if int(f[0]) == id:
			return String(f[1])
	return ""


func getFriendPersonaState(id: int) -> int:
	for f: Array in friend_list:
		if int(f[0]) == id:
			return int(f[2])
	return 0


func count(method: String) -> int:
	var n := 0
	for c: Array in calls:
		if String(c[0]) == method:
			n += 1
	return n
