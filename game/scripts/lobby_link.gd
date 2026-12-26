class_name LobbyLink
extends RefCounted
## Online: links the start screens of every machine, before the match. The host's lobby is the truth. Each joiner sends
## its own players and what they choose, and the host sends the whole lobby back to every joiner. When the host
## starts the match, every machine starts it, and the world hands the same connection to Machine.
##
## The start screen keeps using Lobby as on one machine. A joiner's link sees each change of its own players through
## Lobby.changed, and sends it to the host. The host applies it with Lobby.apply_remote(), with every check of a change
## on its own machine, so a refused change, such as a colour that another player has, comes back corrected.
##
## The messages are rare and small, so they are JSON. Each one is sent again, AGAIN_MSEC later, so a lost one does not
## matter. Their kinds start at 100, so that they never look like Machine's.
##
## Call poll() each frame while the start screen shows.

signal state_changed
## Every machine starts the match. The world then makes the machine, with connection. See World._start_online().
signal started

enum State { LINKING, IN_LOBBY, STARTED, ENDED }
enum Kind { HELLO = 100, LOBBY = 101, PLAYERS = 102, START = 103, REFUSED = 104, PING = 105, PONG = 106 }

## The version of these messages. The build check covers it too, but the host can say why.
const VERSION := 1
const AGAIN_MSEC := 500.0
## How often a joiner measures its time there and back, in milliseconds.
const PING_MSEC := 250.0
## A machine that sends nothing for this long is gone, in milliseconds.
const QUIET_MSEC := 5000.0
## How long a joiner must be too slow before the host refuses it, in milliseconds.
const REFUSE_AFTER_MSEC := 2000.0
## How many times there and back a joiner keeps: 3 seconds of them. The middle one counts. Each leaves out the frames
## that the messages waited for, as in HostClock.network_trip_msec.
const TRIPS_KEPT := 12
## How long after its first ping a joiner keeps no time there and back, in milliseconds. Over Steam, the first messages
## of a new link wait while Steam finds a way between the machines, so they do not say how quick the link is.
const SETTLE_MSEC := 3000.0
## How long the host sends the start again, after it starts, so that a lost start does not leave a joiner behind.
const START_AGAIN_MSEC := 3000.0
## What a joiner sends about each of its players: the choices that matter on every machine. The controller, the
## keyboard, and the layout stay on the player's machine.
const SHARED_KEYS: Array[String] = ["ship_kind", "hue", "handicap"]

## The link of the start screen, while it lasts, and of the match that it starts.
static var current: LobbyLink

var lobby: Lobby
var connection: Connection
## On a host by address: asks the router to open the port, so that players on the internet can join. The start screen
## gives it. It lasts as long as the link, through the match, and the link closes the port when hosting ends. See
## PortOpener.
var port_opener: PortOpener
## On a host on this network: announces the game to Join online on the other machines of the network, until the match
## starts. Null over Steam, while the host's player has not turned it on, and in a test that gives none. See
## NetworkGames.
var announcer: NetworkGames.Announcer
var is_host := false
var state := State.LINKING
## Why the link ended, for the screen. Empty while it lasts.
var error_text := ""
## This machine's name, for the cards of its players on other machines. The start screen may set it. Empty gives
## "Host" or "Machine N". It is never the computer's or the user's own name, which other players should not see.
var name := ""
var build := Build.id()
## The time, in milliseconds. A test sets its own clock.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1000.0

## On the host: when each joiner last spoke, its name, its longest time there and back, and since when it is too slow.
var _heard := {}
var _names := {}
var _trip_of := {}
var _slow_since := {}
## On a joiner: when the host last spoke, and its times there and back.
var _heard_host := -INF
var _trips: Array[float] = []
var _ping_msec := -INF
var _first_ping_msec := -INF
## When this machine last polled, and the length of the frame before this poll, in milliseconds. A message that this
## poll reads waited at most that long.
var _polled_msec := -INF
var _frame_msec := 0.0
## Player ids whose connection is slow, as the host last said.
var _slow_ids: Array[int] = []
var _sent := ""
var _sent_msec := -INF
var _started_msec := -INF
var _level := 0


## Hosts on port: listens on every network of this computer, or on bind's. Returns null when it can not listen.
static func host(for_lobby: Lobby, port := EnetConnection.PORT, bind := "*") -> LobbyLink:
	var link := EnetConnection.listen(port, bind)
	if link == null:
		return null
	current = LobbyLink.new(for_lobby, link, true)
	return current


## Joins the host at address on port. Returns null when the address is not one.
static func join(for_lobby: Lobby, address: String, port := EnetConnection.PORT) -> LobbyLink:
	var link := EnetConnection.join(address, port)
	if link == null:
		return null
	current = LobbyLink.new(for_lobby, link, false)
	return current


## Hosts over Steam: makes a Steam lobby for the host's friends. They join it from the Steam friends list, or by its
## number: see steam_lobby(). Returns null when Steam does not start: then SteamApp.error says why.
static func host_steam(for_lobby: Lobby, steam: Object = SteamApp.steam()) -> LobbyLink:
	if steam == null:
		return null
	current = LobbyLink.new(for_lobby, SteamConnection.host(steam), true)
	return current


## Joins the host's Steam lobby with that number. Returns null when Steam does not start: then SteamApp.error says why.
static func join_steam(for_lobby: Lobby, lobby_id: int, steam: Object = SteamApp.steam()) -> LobbyLink:
	if steam == null:
		return null
	current = LobbyLink.new(for_lobby, SteamConnection.join(steam, lobby_id), false)
	return current


func _init(for_lobby: Lobby, link: Connection, hosting: bool) -> void:
	lobby = for_lobby
	connection = link
	is_host = hosting
	lobby.online = "host" if hosting else "join"
	lobby.shared_by_host = not hosting
	if hosting:
		state = State.IN_LOBBY
		for player in lobby.players:
			player.machine_number = Connection.HOST
			player.machine = name if name != "" else "Host"


## Reads and sends what is due. Call it each frame while the start screen shows.
func poll() -> void:
	if state == State.ENDED:
		return
	var now: float = clock.call()
	_frame_msec = now - _polled_msec if _polled_msec > -INF else 0.0
	_polled_msec = now
	if state == State.STARTED:
		# The host sends the start again for a while. The machine reads the messages from now on.
		if is_host and now - _started_msec < START_AGAIN_MSEC and now - _sent_msec >= AGAIN_MSEC / 5.0:
			_send_start(now)
		return
	for message in connection.receive():
		_read(message, now)
		if state == State.ENDED or state == State.STARTED:
			return
	var steam := connection as SteamConnection
	if steam != null and steam.state == SteamConnection.State.FAILED:
		_end("Steam could not make a lobby." if is_host else "Steam could not join that game. Did the host close it?")
		return
	if is_host:
		_check_joiners(now)
		_send_lobby(now, false)
		if announcer != null:
			announcer.announce(now, lobby.players.size(), build)
	else:
		if connection.machine() > 0 and now - _heard_host >= QUIET_MSEC and state == State.IN_LOBBY:
			_end("Lost the connection to the host.")
			return
		_send_ping(now)
		_send_players(now, false)


## Over Steam: the number of the Steam lobby, which friends can join by. 0 over ENet, and until Steam made the lobby.
func steam_lobby() -> int:
	var steam := connection as SteamConnection
	return steam.lobby if steam != null else 0


## On the host: starts the match on every machine. Returns the level. The start screen calls it when every player is
## ready.
func start(random: RandomNumberGenerator) -> int:
	if not is_host or state != State.IN_LOBBY:
		return -1
	_level = lobby.start_match(random)
	state = State.STARTED
	stop_announcing()
	_started_msec = clock.call()
	_send_start(_started_msec)
	state_changed.emit()
	started.emit()
	return _level


## True when a player's connection is slow: their machine's time there and back is Machine.SLOW_MARK_MSEC or more.
func slow(player_id: int) -> bool:
	return player_id in _slow_ids


## Leaves the lobby, and closes the connection. The players of other machines go. Not for a link that started a
## match: the machine owns it then.
func close() -> void:
	if state != State.STARTED:
		connection.close()
		_close_port()
		_back_to_this_machine()
	stop_announcing()
	state = State.ENDED
	if current == self:
		current = null


func _read(message: Connection.Message, now: float) -> void:
	var bytes := message.bytes
	if bytes.is_empty():
		_on_closed(message.from)
		return
	if is_host:
		if _heard.has(message.from):
			_heard[message.from] = now
	elif message.from == Connection.HOST:
		_heard_host = now
	match int(bytes[0]):
		Kind.HELLO:
			_on_hello(message.from, _json(bytes), now)
		Kind.LOBBY:
			_on_lobby(message.from, _json(bytes))
		Kind.PLAYERS:
			_on_players(message.from, _json(bytes))
		Kind.START:
			_on_start(message.from, _json(bytes))
		Kind.REFUSED:
			if not is_host and message.from == Connection.HOST:
				_end(str(_json(bytes).get("why", "The host refused this game.")))
		Kind.PING:
			if is_host and _heard.has(message.from) and bytes.size() == 9:
				var pong := bytes.slice(0, 9)
				pong[0] = Kind.PONG
				pong.resize(13)
				pong.encode_float(9, _frame_msec)
				connection.send(message.from, pong)
		Kind.PONG:
			_on_pong(message.from, bytes, now)
		Machine.Kind.WRONG_BUILD:
			if not is_host and message.from == Connection.HOST:
				var host_build := bytes.slice(1, 1 + Build.MOST_BYTES).get_string_from_utf8()
				_end("The host runs build %s.\nThis game runs build %s.\nTo play together, both need the same build." \
						% [host_build, build])


## A link closed: on the host, a joiner left, and its players go. On a joiner, the host left.
func _on_closed(from: int) -> void:
	if is_host:
		_drop(from)
	elif from == Connection.HOST:
		_end("The host left.")


## The online match ends. The machine closed the connection. The lobby is this machine's own again, for the start
## screen.
func end_match() -> void:
	state = State.ENDED
	_close_port()
	_back_to_this_machine()
	if current == self:
		current = null
	state_changed.emit()


func _end(why: String) -> void:
	error_text = why
	connection.close()
	_close_port()
	stop_announcing()
	state = State.ENDED
	if not is_host:
		_back_to_this_machine()
	state_changed.emit()


## The match starts, hosting ends, or the host's player turns the list off: the game stops announcing itself on this
## network.
func stop_announcing() -> void:
	if announcer != null:
		announcer.close()
		announcer = null


## Hosting ends: the port opener asks the router to close the port that it opened. See PortOpener.close().
func _close_port() -> void:
	if port_opener != null:
		port_opener.close()
		port_opener = null


## The players of other machines go. This machine's players stay, as on one machine.
func _back_to_this_machine() -> void:
	lobby.online = ""
	lobby.shared_by_host = false
	for player in lobby.players.duplicate():
		if not player.on_this_machine:
			lobby.remove_player(player.id)


# --- The host ---


## A joiner asks to join, with its build, its name, and its players. The host adds the players, if they fit.
func _on_hello(from: int, data: Dictionary, now: float) -> void:
	if not is_host or from == Connection.HOST:
		return
	if data.get("build") != build or data.get("version") != VERSION:
		var refusal := PackedByteArray([Machine.Kind.WRONG_BUILD])
		refusal.append_array(build.to_utf8_buffer())
		connection.send(from, refusal)
		return
	if _heard.has(from):
		_send_lobby(now, true)
		return
	var players: Array = data.get("players", []) if data.get("players") is Array else []
	if players.is_empty() or lobby.players.size() + players.size() > Screens.MOST_PLAYERS:
		_send(from, Kind.REFUSED, {"why": "The host's game is full."})
		return
	_heard[from] = now
	var asked_name := str(data.get("name", "")).strip_edges().left(32)
	_names[from] = asked_name if asked_name != "" else "Machine %d" % from
	for entry: Variant in players:
		if not entry is Dictionary:
			continue
		var player := LobbyPlayer.from_dict(entry)
		player.id = 0
		player.on_this_machine = false
		player.machine_number = from
		player.machine = _names[from]
		player.ready = false
		lobby.add_player(player)
	_send_lobby(now, true)


## A joiner sends its players. The host applies each change of theirs, with the checks of a change on its own machine.
func _on_players(from: int, data: Dictionary) -> void:
	if not is_host or not _heard.has(from):
		return
	if data.get("trip") is float or data.get("trip") is int:
		_trip_of[from] = float(data["trip"])
	var players: Array = data.get("players", []) if data.get("players") is Array else []
	for entry: Variant in players:
		if not entry is Dictionary or not (entry.get("id") is float or entry.get("id") is int):
			continue
		var player := lobby.find(int(entry["id"]))
		if player == null or player.machine_number != from:
			continue
		var sent := LobbyPlayer.from_dict(entry)
		for key in SHARED_KEYS:
			if sent.get(key) != player.get(key):
				lobby.apply_remote(player.id, "choice", key, sent.get(key))
		if sent.level_vote != player.level_vote:
			lobby.apply_remote(player.id, "vote", "", sent.level_vote)
		if sent.ready != player.ready:
			lobby.apply_remote(player.id, "ready", "", sent.ready)


## Drops a joiner that is quiet for too long, or too slow to join.
func _check_joiners(now: float) -> void:
	for machine: int in _heard.keys():
		if now - _heard[machine] >= QUIET_MSEC:
			_drop(machine)
			continue
		var trip: float = _trip_of.get(machine, 0.0)
		if trip >= Machine.SLOW_TRIP_MSEC:
			if not _slow_since.has(machine):
				_slow_since[machine] = now
			elif now - _slow_since[machine] >= REFUSE_AFTER_MSEC:
				_send(machine, Kind.REFUSED, {"why": "The connection is too slow to join."})
				_drop(machine)
		else:
			_slow_since.erase(machine)


func _drop(machine: int) -> void:
	if not _heard.has(machine):
		return
	for each in [_heard, _names, _trip_of, _slow_since]:
		each.erase(machine)
	lobby.remove_machine(machine)


## Sends the lobby to every joiner: at once when it changed or when now is true, and again now and then.
func _send_lobby(now: float, at_once: bool) -> void:
	if _heard.is_empty():
		return
	_slow_ids.clear()
	for player in lobby.players:
		if _trip_of.get(player.machine_number, 0.0) >= Machine.SLOW_MARK_MSEC:
			_slow_ids.append(player.id)
	var data := {"lobby": lobby.to_dict(), "slow": _slow_ids}
	var text := JSON.stringify(data)
	if not at_once and text == _sent and now - _sent_msec < AGAIN_MSEC:
		return
	_sent = text
	_sent_msec = now
	for machine: int in _heard:
		_send(machine, Kind.LOBBY, data)


func _send_start(now: float) -> void:
	_sent_msec = now
	for machine: int in _heard:
		_send(machine, Kind.START, {"level": _level})


# --- A joiner ---


## The host's lobby. This machine takes it, with its own players' ids from the host.
func _on_lobby(from: int, data: Dictionary) -> void:
	if is_host or from != Connection.HOST or not data.get("lobby") is Dictionary:
		return
	lobby.apply_dict(data["lobby"], connection.machine())
	_slow_ids.clear()
	for id: Variant in data.get("slow", []):
		if id is float or id is int:
			_slow_ids.append(int(id))
	if state == State.LINKING:
		state = State.IN_LOBBY
		state_changed.emit()


## The host starts the match. This machine starts it too.
func _on_start(from: int, data: Dictionary) -> void:
	if is_host or from != Connection.HOST or state != State.IN_LOBBY:
		return
	# The machine's welcome sets the level. The lobby sets the rest, as on the host.
	lobby.start_match(RandomNumberGenerator.new())
	if data.get("level") is float or data.get("level") is int:
		Levels.current = clampi(int(data["level"]), 0, Levels.ALL.size() - 1)
	state = State.STARTED
	state_changed.emit()
	started.emit()


## Before the host's lobby comes, a joiner asks to join with its players. After, it sends what they choose.
func _send_players(now: float, at_once: bool) -> void:
	if connection.machine() <= 0:
		return
	var players: Array = []
	for player in lobby.players:
		if player.on_this_machine:
			players.append(player.to_dict())
	var trip := 0.0
	if not _trips.is_empty():
		var sorted := _trips.duplicate()
		sorted.sort()
		trip = sorted[sorted.size() / 2]
	var data := {"players": players, "trip": trip}
	var kind := Kind.HELLO if state == State.LINKING else Kind.PLAYERS
	if kind == Kind.HELLO:
		data["build"] = build
		data["version"] = VERSION
		data["name"] = name
	var text := JSON.stringify(data)
	if not at_once and text == _sent and now - _sent_msec < AGAIN_MSEC:
		return
	_sent = text
	_sent_msec = now
	_send(Connection.HOST, kind, data)


func _send_ping(now: float) -> void:
	if connection.machine() <= 0 or now - _ping_msec < PING_MSEC:
		return
	_ping_msec = now
	if _first_ping_msec == -INF:
		_first_ping_msec = now
	var ping := PackedByteArray([Kind.PING])
	ping.resize(9)
	ping.encode_double(1, now)
	connection.send(Connection.HOST, ping)


func _on_pong(from: int, bytes: PackedByteArray, now: float) -> void:
	if is_host or from != Connection.HOST or bytes.size() != 13:
		return
	var asked := bytes.decode_double(1)
	var host_frame := bytes.decode_float(9)
	if not is_finite(asked) or asked > now or not is_finite(host_frame) or host_frame < 0.0:
		return
	if asked - _first_ping_msec < SETTLE_MSEC:
		return
	_trips.append(maxf(now - asked - host_frame - _frame_msec, 0.0))
	if _trips.size() > TRIPS_KEPT:
		_trips.remove_at(0)


# --- Messages ---


func _send(to: int, kind: Kind, data: Dictionary) -> void:
	var bytes := PackedByteArray([kind])
	bytes.append_array(JSON.stringify(data).to_utf8_buffer())
	connection.send(to, bytes)


static func _json(bytes: PackedByteArray) -> Dictionary:
	var parsed: Variant = JSON.parse_string(bytes.slice(1).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}
