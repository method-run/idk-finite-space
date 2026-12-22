class_name SteamConnection
extends Connection
## A connection over Steam: a Steam lobby finds the machines, and Steam's relays carry the messages. No player sees
## another's address, and no port needs to be open.
##
## The host makes a lobby for its friends. A joiner joins it from the friends list, from an invite, or by its number.
## Every machine in the lobby links to every other machine directly. So a message between two joiners does not go
## through the host, and their lags do not add.
##
## The host gives each machine its number, and keeps the list in the lobby's data, which Steam gives to every member.
## A machine's number is NOT_KNOWN until the list has it. A message from a Steam user who is not in the list is
## dropped.
##
## The connection talks to Steam through steam: GodotSteam's Steam singleton in the game, or a fake one in a test. It
## uses only these of its functions and signals: createLobby, joinLobby, leaveLobby, getLobbyOwner,
## getNumLobbyMembers, getLobbyMemberByIndex, setLobbyData, getLobbyData, setLobbyJoinable, sendMessageToUser,
## receiveMessagesOnChannel, acceptSessionWithUser, closeSessionWithUser, get_current_steam_id, run_callbacks; and
## lobby_created, lobby_joined, lobby_chat_update, lobby_data_update, network_messages_session_request,
## network_messages_session_failed.

## A machine's number before the host gives it one.
const NOT_KNOWN := 255
## The lobby's data key of the list of machines: each member's Steam ID, as text, and its machine number.
const MACHINES_KEY := "machines"
## The lobby's data key of the host's build, so that a joiner can see it before it joins.
const BUILD_KEY := "build"

## Steamworks values, which never change.
const _LOBBY_TYPE_FRIENDS_ONLY := 1
const _RESULT_OK := 1
const _ENTER_SUCCESS := 1
const _MEMBER_LEFT := 0x0002 | 0x0004 | 0x0008 | 0x0010
## Messages are not sent again, as the game expects. Steam starts a broken session again by itself.
const _SEND_FLAGS := 0 | 32
const _CHANNEL := 0
## The most messages that one receive() takes from Steam.
const _MOST_AT_ONCE := 256

enum State { STARTING, LINKED, FAILED, CLOSED }

var state := State.STARTING
## The lobby's Steam ID, once Steam made or joined it. Friends join it, and invites carry it.
var lobby := 0
var _steam: Object
var _hosting := false
var _me := 0
var _machine := NOT_KNOWN
## Each machine's Steam ID by its number, and each number by Steam ID.
var _id_of := {}
var _number_of := {}
var _arrived: Array[Connection.Message] = []


## Makes a lobby for the host's friends. The game is not linked until Steam made the lobby: see state.
static func host(steam: Object, build := Build.id()) -> SteamConnection:
	var link := SteamConnection.new(steam, true)
	link._build = build
	steam.createLobby(_LOBBY_TYPE_FRIENDS_ONLY, Screens.MOST_PLAYERS)
	return link


## Joins the lobby with that Steam ID: from an invite, or from the friends list.
static func join(steam: Object, lobby_id: int) -> SteamConnection:
	var link := SteamConnection.new(steam, false)
	steam.joinLobby(lobby_id)
	return link


var _build := ""


func _init(steam: Object, hosting: bool) -> void:
	_steam = steam
	_hosting = hosting
	_me = steam.get_current_steam_id()
	if hosting:
		_machine = Connection.HOST
		_set_number(_me, Connection.HOST)
	steam.lobby_created.connect(_on_lobby_created)
	steam.lobby_joined.connect(_on_lobby_joined)
	steam.lobby_chat_update.connect(_on_lobby_chat_update)
	steam.lobby_data_update.connect(_on_lobby_data_update)
	steam.network_messages_session_request.connect(_on_session_request)
	steam.network_messages_session_failed.connect(_on_session_failed)


func machine() -> int:
	return _machine


func links_every_machine() -> bool:
	return true


func send(to: int, bytes: PackedByteArray) -> void:
	if state != State.LINKED:
		return
	if to == Connection.EVERYONE:
		for number: int in _id_of:
			if number != _machine:
				_steam.sendMessageToUser(_id_of[number], bytes, _SEND_FLAGS, _CHANNEL)
	elif to != _machine and _id_of.has(to):
		_steam.sendMessageToUser(_id_of[to], bytes, _SEND_FLAGS, _CHANNEL)


func receive() -> Array[Connection.Message]:
	if state == State.CLOSED:
		return []
	_steam.run_callbacks()
	if state == State.LINKED:
		for each: Variant in _steam.receiveMessagesOnChannel(_CHANNEL, _MOST_AT_ONCE):
			if not each is Dictionary:
				continue
			var from: int = each.get("identity", 0)
			var bytes: Variant = each.get("payload")
			# An empty message would say that a link closed. Only Steam's lobby says that.
			if _number_of.has(from) and bytes is PackedByteArray and not bytes.is_empty():
				_arrived.append(Connection.Message.new(_number_of[from], bytes))
	var arrived := _arrived
	_arrived = []
	return arrived


func close() -> void:
	if state == State.CLOSED:
		return
	for number: int in _id_of:
		if number != _machine:
			_steam.closeSessionWithUser(_id_of[number])
	if lobby != 0:
		_steam.leaveLobby(lobby)
	state = State.CLOSED
	_id_of.clear()
	_number_of.clear()
	for each in [_steam.lobby_created, _steam.lobby_joined, _steam.lobby_chat_update, _steam.lobby_data_update,
			_steam.network_messages_session_request, _steam.network_messages_session_failed]:
		for link: Dictionary in each.get_connections():
			if link["callable"].get_object() == self:
				each.disconnect(link["callable"])


# --- Steam's lobby ---


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if not _hosting or state != State.STARTING:
		return
	if result != _RESULT_OK or lobby_id == 0:
		state = State.FAILED
		return
	lobby = lobby_id
	_steam.setLobbyJoinable(lobby, true)
	_steam.setLobbyData(lobby, BUILD_KEY, _build)
	_publish()
	state = State.LINKED


func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if _hosting or state != State.STARTING:
		return
	if response != _ENTER_SUCCESS:
		state = State.FAILED
		return
	lobby = lobby_id
	_set_number(_steam.getLobbyOwner(lobby), Connection.HOST)
	_read_list()
	state = State.LINKED


## A member came or went. The host gives a new member the lowest free number. A member who leaves closes their link.
func _on_lobby_chat_update(lobby_id: int, changed_id: int, _making_change_id: int, chat_state: int) -> void:
	if lobby_id != lobby or state != State.LINKED:
		return
	if chat_state & _MEMBER_LEFT:
		if _number_of.has(changed_id):
			var number: int = _number_of[changed_id]
			_forget(changed_id)
			_steam.closeSessionWithUser(changed_id)
			_arrived.append(Connection.Message.new(number, PackedByteArray()))
			if number == Connection.HOST:
				# Without its host, the game is over. Every other link closes too.
				for other: int in _id_of.keys():
					if other != _machine:
						_arrived.append(Connection.Message.new(other, PackedByteArray()))
				_id_of.clear()
				_number_of.clear()
		if _hosting:
			_publish()
	elif _hosting and not _number_of.has(changed_id):
		var free := 1
		while _id_of.has(free):
			free += 1
		if free < Screens.MOST_PLAYERS:
			_set_number(changed_id, free)
			_publish()


func _on_lobby_data_update(_success: Variant, lobby_id: int, member_id: int) -> void:
	if not _hosting and lobby_id == lobby and member_id == lobby and state == State.LINKED:
		_read_list()


## Steam asks whether another machine may talk to this one. Only a member of the game's list may.
func _on_session_request(remote_id: int) -> void:
	if state == State.LINKED and _number_of.has(remote_id):
		_steam.acceptSessionWithUser(remote_id)


func _on_session_failed(_reason: int, remote_id: int, _connection_state: int, _debug: String) -> void:
	# Steam starts a broken session again by itself. Only the lobby says that a machine left.
	pass


## On the host: writes the list of machines into the lobby's data.
func _publish() -> void:
	var list := {}
	for number: int in _id_of:
		list[str(_id_of[number])] = number
	_steam.setLobbyData(lobby, MACHINES_KEY, JSON.stringify(list))


## On a joiner: takes the host's list of machines. A machine that left the list has left the game.
func _read_list() -> void:
	var parsed: Variant = JSON.parse_string(_steam.getLobbyData(lobby, MACHINES_KEY))
	if not parsed is Dictionary:
		return
	var seen := {}
	for key: Variant in parsed:
		var id := str(key).to_int()
		var number: Variant = parsed[key]
		if not (number is float or number is int) or id == 0 or int(number) < 0 or int(number) >= Screens.MOST_PLAYERS:
			continue
		# Only the lobby's owner is the host.
		if int(number) == Connection.HOST and id != _id_of.get(Connection.HOST, 0):
			continue
		seen[id] = true
		if _number_of.get(id, -1) != int(number):
			_forget(id)
			_set_number(id, int(number))
	for id: int in _number_of.keys():
		if not seen.has(id) and _number_of[id] != Connection.HOST:
			var number: int = _number_of[id]
			_forget(id)
			if id != _me:
				_arrived.append(Connection.Message.new(number, PackedByteArray()))
	_machine = _number_of.get(_me, NOT_KNOWN)


func _set_number(id: int, number: int) -> void:
	if _id_of.has(number):
		_number_of.erase(_id_of[number])
	_id_of[number] = id
	_number_of[id] = number


func _forget(id: int) -> void:
	if _number_of.has(id):
		_id_of.erase(_number_of[id])
		_number_of.erase(id)
