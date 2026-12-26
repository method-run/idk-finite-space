extends SceneTree
## Checks the Steam connection against a fake Steam: lobbies, machine numbers, direct links between joiners, and
## machines that leave. Then a host and two joiners play over it. The fake keeps each user's callbacks until that user
## calls run_callbacks(), as Steam does, and holds a user's first messages to another until that one accepts.
## Run from the repository root: npm test

var _failures := 0
var _now := 0.0


## Steam for every user in the test: the lobbies, and the messages between users.
class FakeSteamWorld:
	var users := {}
	var lobbies := {}
	var next_lobby := 9000000000000000001


## One user's Steam, with GodotSteam's names for what SteamConnection uses.
class FakeSteam extends Object:
	signal lobby_created(connect: int, lobby_id: int)
	signal lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int)
	signal lobby_chat_update(lobby_id: int, changed_id: int, making_change_id: int, chat_state: int)
	signal lobby_data_update(success: bool, lobby_id: int, member_id: int)
	signal network_messages_session_request(remote_steam_id: int)
	signal network_messages_session_failed(reason: int, remote_steam_id: int, connection_state: int, debug_message: String)
	## The player accepted an invite to a friend's lobby, or chose Join game in the friends list.
	signal join_requested(lobby_id: int, steam_id: int)

	var world: FakeSteamWorld
	var id := 0
	var _callbacks: Array[Callable] = []
	var _inbox: Array[Dictionary] = []
	## Users whose messages this user accepts, and messages held until it does.
	var _accepted := {}
	var _held := {}
	var _asked := {}
	var sent := 0
	## The lobbies whose invite list Steam showed.
	var invites_shown: Array[int] = []
	## Each rectangle that Steam's floating keyboard was asked to stay clear of, and how many times it closed.
	var keyboards_shown: Array[Rect2i] = []
	var keyboards_closed := 0

	func showFloatingGamepadTextInput(_mode: int, x: int, y: int, width: int, height: int) -> bool:
		keyboards_shown.append(Rect2i(x, y, width, height))
		return true

	func dismissFloatingGamepadTextInput() -> bool:
		keyboards_closed += 1
		return true

	func _init(steam_world: FakeSteamWorld, steam_id: int) -> void:
		world = steam_world
		id = steam_id
		world.users[id] = self

	func activateGameOverlayInviteDialog(lobby_id: int) -> void:
		invites_shown.append(lobby_id)

	func get_current_steam_id() -> int:
		return id

	func run_callbacks() -> void:
		var due := _callbacks
		_callbacks = []
		for each in due:
			each.call()

	func later(work: Callable) -> void:
		_callbacks.append(work)

	func createLobby(_kind: int, _most: int) -> void:
		var lobby_id: int = world.next_lobby
		world.next_lobby += 1
		world.lobbies[lobby_id] = {"owner": id, "members": [id], "data": {}}
		later(func() -> void: lobby_created.emit(1, lobby_id))

	func joinLobby(lobby_id: int) -> void:
		if not world.lobbies.has(lobby_id):
			later(func() -> void: lobby_joined.emit(lobby_id, 0, false, 2))
			return
		var lobby: Dictionary = world.lobbies[lobby_id]
		lobby["members"].append(id)
		later(func() -> void: lobby_joined.emit(lobby_id, 0, false, 1))
		for member: int in lobby["members"]:
			if member != id:
				var other: FakeSteam = world.users[member]
				other.later(func() -> void: other.lobby_chat_update.emit(lobby_id, id, id, 1))

	func leaveLobby(lobby_id: int) -> void:
		var lobby: Dictionary = world.lobbies.get(lobby_id, {})
		if lobby.is_empty() or not id in lobby["members"]:
			return
		lobby["members"].erase(id)
		for member: int in lobby["members"]:
			var other: FakeSteam = world.users[member]
			other.later(func() -> void: other.lobby_chat_update.emit(lobby_id, id, id, 2))

	# Every other user in the test is a friend, named "Friend" and the end of their id. A friend in a lobby plays
	# this game in it. A user in no lobby plays nothing.
	func getFriendCount(_flags: int) -> int:
		return world.users.size() - 1

	func getFriendByIndex(index: int, _flags: int) -> int:
		var others: Array = world.users.keys().filter(func(user: int) -> bool: return user != id)
		return others[index] if index < others.size() else 0

	func getFriendPersonaName(friend: int) -> String:
		return "Friend %d" % (friend % 100)

	func getFriendGamePlayed(friend: int) -> Dictionary:
		for lobby_id: int in world.lobbies:
			if friend in world.lobbies[lobby_id]["members"]:
				return {"id": SteamApp.APP_ID, "lobby": lobby_id}
		return {}

	func getLobbyOwner(lobby_id: int) -> int:
		return world.lobbies[lobby_id]["owner"]

	func setLobbyJoinable(_lobby_id: int, _joinable: bool) -> bool:
		return true

	func setLobbyData(lobby_id: int, key: String, value: String) -> bool:
		var lobby: Dictionary = world.lobbies[lobby_id]
		if lobby["owner"] != id:
			return false
		lobby["data"][key] = value
		for member: int in lobby["members"]:
			var other: FakeSteam = world.users[member]
			other.later(func() -> void: other.lobby_data_update.emit(true, lobby_id, lobby_id))
		return true

	func getLobbyData(lobby_id: int, key: String) -> String:
		return world.lobbies[lobby_id]["data"].get(key, "")

	func sendMessageToUser(to: int, data: PackedByteArray, _flags: int, channel: int) -> int:
		var other: FakeSteam = world.users.get(to)
		if other == null:
			return 3
		sent += 1
		var message := {"payload": data, "identity": id, "channel": channel, "size": data.size()}
		if other._accepted.has(id):
			other._inbox.append(message)
		else:
			if not other._held.has(id):
				other._held[id] = []
			other._held[id].append(message)
			if not other._asked.has(id):
				other._asked[id] = true
				var from := id
				other.later(func() -> void: other.network_messages_session_request.emit(from))
		return 1

	func acceptSessionWithUser(remote: int) -> bool:
		_accepted[remote] = true
		_inbox.append_array(_held.get(remote, []))
		_held.erase(remote)
		return true

	func closeSessionWithUser(remote: int) -> bool:
		_accepted.erase(remote)
		_asked.erase(remote)
		return true

	func receiveMessagesOnChannel(channel: int, most: int) -> Array:
		var taken: Array = []
		while not _inbox.is_empty() and taken.size() < most:
			var message: Dictionary = _inbox.pop_front()
			if message["channel"] == channel:
				taken.append(message)
		return taken


func _init() -> void:
	_test_numbers_and_direct_links()
	_test_machines_that_leave()
	_test_a_lobby_that_fails()
	_test_machines_play_over_steam()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A host and joiners, each with its own fake Steam, linked once Steam made and joined the lobby.
func _linked(joiners: int) -> Array[SteamConnection]:
	var world := FakeSteamWorld.new()
	var steams: Array[FakeSteam] = []
	for i in joiners + 1:
		steams.append(FakeSteam.new(world, 76561198000000000 + i * 7))
	var links: Array[SteamConnection] = [SteamConnection.host(steams[0], "1.0 test")]
	_pump(links, 3)
	for i in joiners:
		links.append(SteamConnection.join(steams[i + 1], links[0].lobby))
		_pump(links, 3)
	return links


func _pump(links: Array[SteamConnection], times: int) -> Array:
	var got := []
	got.resize(links.size())
	for i in links.size():
		got[i] = []
	for time in times:
		for i in links.size():
			for message in links[i].receive():
				got[i].append([message.from, message.bytes])
	return got


func _steam_of(link: SteamConnection) -> FakeSteam:
	return link._steam


func _test_numbers_and_direct_links() -> void:
	var links := _linked(2)
	_check(links.all(func(link: SteamConnection) -> bool: return link.state == SteamConnection.State.LINKED), "the host and both joiners link")
	_check(links.map(func(link: SteamConnection) -> int: return link.machine()) == [0, 1, 2], "the host is machine 0, and the joiners get 1 and 2 in the order they join")
	_check(links[0].lobby != 0 and links.all(func(link: SteamConnection) -> bool: return link.lobby == links[0].lobby), "every machine is in the host's lobby")
	_check(_steam_of(links[0]).getLobbyData(links[0].lobby, SteamConnection.BUILD_KEY) == "1.0 test", "the lobby shows the host's build")
	# A joiner sends to the other joiner. It goes straight there, not through the host.
	var host_sent := _steam_of(links[0]).sent
	links[1].send(2, PackedByteArray([7, 8]))
	var got := _pump(links, 3)
	_check(got[2] == [[1, PackedByteArray([7, 8])]] and got[0].is_empty(), "a joiner's message reaches the other joiner, from machine 1 (%s)" % [got])
	_check(_steam_of(links[0]).sent == host_sent, "the host passes nothing on")
	links[0].send(Connection.EVERYONE, PackedByteArray([9]))
	got = _pump(links, 3)
	_check(got[1] == [[0, PackedByteArray([9])]] and got[2] == [[0, PackedByteArray([9])]] and got[0].is_empty(), "the host's message to everyone reaches every joiner, and not the host")
	# A Steam user who is not in the game can not talk to it.
	var stranger := FakeSteam.new(_steam_of(links[0]).world, 76561198999999999)
	stranger.sendMessageToUser(_steam_of(links[0]).id, PackedByteArray([1]), 0, 0)
	got = _pump(links, 3)
	_check(got[0].is_empty() and not _steam_of(links[0])._accepted.has(stranger.id), "the host refuses the session of a Steam user who is not in the lobby, and drops their message")
	stranger.free()
	_close(links)


func _test_machines_that_leave() -> void:
	var links := _linked(2)
	var gone := _steam_of(links[1])
	links[1].close()
	var got := _pump(links, 3)
	_check([1, PackedByteArray()] in got[0] and [1, PackedByteArray()] in got[2], "when a joiner leaves, the host and the other joiner hear that its link closed (%s)" % [got])
	# A new joiner takes the free number.
	var steam := FakeSteam.new(_steam_of(links[0]).world, 76561198000000099)
	links[1] = SteamConnection.join(steam, links[0].lobby)
	_pump(links, 3)
	_check(links[1].machine() == 1, "a new joiner takes the number that was free (%d)" % links[1].machine())
	links[0].close()
	got = _pump(links, 3)
	_check([0, PackedByteArray()] in got[1] and [0, PackedByteArray()] in got[2], "when the host leaves, every joiner hears that the host's link closed")
	_close(links)
	gone.free()


func _test_a_lobby_that_fails() -> void:
	var world := FakeSteamWorld.new()
	var steam := FakeSteam.new(world, 76561198000000123)
	var link := SteamConnection.join(steam, 12345)
	link.receive()
	_check(link.state == SteamConnection.State.FAILED and link.machine() == SteamConnection.NOT_KNOWN, "joining a lobby that is gone fails")
	link.close()
	steam.free()


## A host and two joiners play over Steam, through the machines, as over ENet.
func _test_machines_play_over_steam() -> void:
	var links := _linked(2)
	_now = 0.0
	var host := Machine.host(root, links[0], AheadPilot.new(), 0.0)
	var joiners: Array[Machine] = [Machine.join(root, links[1], AheadPilot.new()), Machine.join(root, links[2], AheadPilot.new())]
	var machines: Array[Machine] = [host, joiners[0], joiners[1]]
	while _now < 2000.0:
		_now += 1000.0 / 60.0
		for machine in machines:
			machine.tick(_now)
	_check(joiners.all(func(joiner: Machine) -> bool: return joiner.is_playing() and joiner.picture_step > 0), "both joiners play, with pictures from the host")
	_check(host.game.players.size() == 3 and joiners.map(func(joiner: Machine) -> int: return joiner.player_number) == [1, 2], "the host's game has the 3 players")
	for machine in machines:
		machine.leave()
	_close(links)


class AheadPilot extends Pilot:
	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3.FORWARD
		return command


func _close(links: Array[SteamConnection]) -> void:
	var steams := {}
	for link in links:
		steams[link._steam] = true
		link.close()
	for steam: Object in steams:
		steam.free()
