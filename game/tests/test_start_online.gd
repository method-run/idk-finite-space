extends SceneTree
## Checks Host online and Join online on the start screen, over the fake Steam of the Steam connection's test. One
## Godot holds one start screen, so the other machine is a lobby link alone, with a lobby of its own. Each machine has
## its own players' seats, so the test gives Seat.all each machine's own seats while that machine works, as if each had
## its own memory. The test moves the clock itself.
## Run from the repository root: npm test

const SteamTest := preload("res://tests/test_steam_connection.gd")
## The ports for the games on this network, of this test alone, and the port of the other machine's host.
const FIND_PORTS: Array[int] = [41993, 41994]
const HOST_PORT := 41982

var _failures := 0
var _now := 0.0
var _screen: SubViewport
var _intro: Intro
var _world: SteamTest.FakeSteamWorld
var _screen_steam: SteamTest.FakeSteam
var _other_steam: SteamTest.FakeSteam
## Each machine's own seats: "screen" for the start screen's machine, and the other machine's link.
var _seats := {}


func _init() -> void:
	Seat.all.clear()
	Lobby.current = null
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	root.add_child(_screen)
	_open_screen()
	_main()


## Each check waits a few frames first, so that the start screen is ready.
func _main() -> void:
	await _frames(3)
	await _check_hosting()
	_open_screen()
	await _frames(3)
	_check_joining()
	_open_screen()
	await _frames(3)
	await _check_network()
	_screen.queue_free()
	_screen_steam.free()
	_other_steam.free()
	Seat.all.clear()
	Lobby.current = null
	LobbyLink.current = null
	Levels.current = 0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A new start screen with one player, on a fake Steam of its own, and the other machine's fake Steam.
func _open_screen() -> void:
	if _intro != null:
		_intro.queue_free()
		_screen_steam.free()
		_other_steam.free()
	Seat.all.clear()
	Lobby.current = null
	_world = SteamTest.FakeSteamWorld.new()
	_screen_steam = SteamTest.FakeSteam.new(_world, 76561198000000001)
	_other_steam = SteamTest.FakeSteam.new(_world, 76561198000000008)
	_intro = load("res://intro.tscn").instantiate()
	_intro.opens_world = false
	_intro.start_steam = func() -> Object: return _screen_steam
	_intro.find_network_games = func() -> NetworkGames.Finder: return NetworkGames.Finder.new("127.0.0.1", FIND_PORTS)
	_intro.announce_game = func(port: int) -> NetworkGames.Announcer: return NetworkGames.Announcer.new(port, ["127.0.0.1"], FIND_PORTS)
	_intro.opens_ports = false
	_intro.finder_clock = func() -> float: return _now
	_screen.add_child(_intro)
	_seats["screen"] = Seat.all.duplicate()


## A lobby on its own machine, with one player.
func _other_lobby() -> Lobby:
	Seat.all.clear()
	var lobby := Lobby.new()
	lobby.join_here(7)
	return lobby


## Runs the start screen's link and the other link, once a frame, until the time.
func _run(other: LobbyLink, until_msec: float) -> void:
	while _now < until_msec:
		_now += 1000.0 / 60.0
		Seat.all.assign(_seats["screen"])
		if _intro.link != null:
			_intro.link.clock = func() -> float: return _now
		_intro._poll_link()
		_seats["screen"] = Seat.all.duplicate()
		if other != null and other.state != LobbyLink.State.ENDED:
			Seat.all.assign(_seats[other])
			other.poll()
			_seats[other] = Seat.all.duplicate()
		if _intro._finder != null and _intro._finder.poll(_now):
			_intro._find_games()
	Seat.all.assign(_seats["screen"])


func _check_hosting() -> void:
	_now = 0.0
	var first := _intro.lobby.players[0]
	_check(_intro.online_view()["host_button"] == "Host", "Host online starts with a Host button")
	_intro.act(first.id, "host", 0)
	_check(_intro.link != null and _intro.link.is_host and _intro.link.connection is SteamConnection, "A on Host online hosts over Steam")
	_check(_intro.online_view()["host_button"] == "Stop hosting", "then its button stops hosting")
	_run(null, 300.0)
	_check(_intro.link.steam_lobby() != 0, "Steam makes the host's lobby")
	_check(_intro.online_view()["join_button"] == "Invite friends", "while hosting over Steam, Join online invites friends")
	_intro.act(first.id, "join", 0)
	_check(_screen_steam.invites_shown == [_intro.link.steam_lobby()], "and A shows Steam's invite list for the lobby")

	var other := LobbyLink.join_steam(_other_lobby(), _intro.link.steam_lobby(), _other_steam)
	other.clock = func() -> float: return _now
	_seats[other] = Seat.all.duplicate()
	_run(other, 2000.0)
	_check(_intro.lobby.players.size() == 2 and not _intro.lobby.players[1].on_this_machine,
			"a friend joins, and their player's card shows on the host's screen (%d)" % _intro.lobby.players.size())
	_intro.refresh()
	_check("Players: 2 of 4" in _intro.online_view()["host_lines"], "Host online counts the players (%s)" % str(_intro.online_view()["host_lines"]))

	Seat.all.assign(_seats["screen"])
	_intro.act(first.id, "host", 0)
	_check(_intro.link == null and _intro.lobby.players.size() == 1 and _intro.lobby.online == "",
			"Stop hosting ends the link, and the friend's player goes")
	_run(other, _now + 1000.0)
	_check(other.state == LobbyLink.State.ENDED, "the friend's link ends too (%s)" % other.state)

	# With no Steam, the host hosts on this network.
	_intro.start_steam = func() -> Object: return null
	_intro._steam = null
	_intro.act(first.id, "host", 0)
	_check(_intro.link != null and _intro.link.connection is EnetConnection, "with no Steam, Host online hosts on this network")
	_check(_intro.link.announcer != null and _intro.link.port_opener == null,
			"and announces the game on this network, and a test asks no router")
	var finder := NetworkGames.Finder.new("127.0.0.1", FIND_PORTS)
	_run(null, _now + 100.0)
	await process_frame
	finder.poll(0.0)
	_check(finder.games.size() == 1 and finder.games[0]["port"] == EnetConnection.PORT and finder.games[0]["players"] == 1,
			"another machine on this network hears the game (%s)" % str(finder.games))
	finder.close()
	SteamApp.error = "Steam did not start. Is Steam running, with a player logged in?\n(details)"
	# A build without Steam does not speak of Steam.
	var first_line := "Steam did not start. Is Steam running, with a player logged in?" if SteamApp.in_build() \
			else "Join online finds this game on this network."
	_check(_intro.online_view()["host_lines"][0] == first_line,
			"and says why Steam did not start, or, without Steam, how players find it (%s)" % _intro.online_view()["host_lines"][0])
	SteamApp.error = ""
	_intro.act(first.id, "host", 0)
	_check(_intro.link == null, "and stops")


func _check_joining() -> void:
	_now = 0.0
	var first := _intro.lobby.players[0]
	_check(StartFocus.places(_intro.lobby, first.id).has("join"), "a player can reach Join online")
	var host := LobbyLink.host_steam(_other_lobby(), _other_steam)
	host.clock = func() -> float: return _now
	_seats[host] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	_run(host, 300.0)

	_intro.act(first.id, "join", 0)
	_check(_intro.friend_games.size() == 1 and _intro.online_view()["join_pick"] == "Friend 8's game" and _intro.online_view()["join_button"] == "Join",
			"A on Join online finds the friend's game (%s)" % str(_intro.online_view()))
	_check(_intro.link == null, "finding a game joins nothing yet")
	_intro.act(first.id, "join", 0)
	_check(_intro.link != null and not _intro.link.is_host, "A again joins the friend's game")
	_run(host, 2000.0)
	_check(_intro.lobby.players.size() == 2 and host.lobby.players.size() == 2, "the friend's lobby and the screen's have both players")
	_check(_intro.online_view()["join_button"] == "Leave" and "In Friend 8's game" in _intro.online_view()["join_lines"][0],
			"Join online says whose game this is, and can leave it (%s)" % str(_intro.online_view()["join_lines"]))
	var places := StartFocus.places(_intro.lobby, first.id)
	_check(places.has("join") and not places.has("host") and not places.has("hazards"),
			"a joiner's player has Join online, but not the host's settings")
	for player in _intro.lobby.players:
		player.ready = true
	_check(not _intro.can_start(), "a joiner's Start does not start the match")

	var level: int = _as(host, func() -> int: return host.start(RandomNumberGenerator.new()))
	_run(host, _now + 600.0)
	_check(level >= 0 and _intro.opened_world and _intro.link == null, "when the host starts, the joiner's world opens")
	_check(LobbyLink.current != null and LobbyLink.current.state == LobbyLink.State.STARTED and not LobbyLink.current.is_host,
			"and the world takes the joiner's link")
	# The match owns the connections, and closes them when it ends.
	LobbyLink.current.connection.close()
	host.connection.close()
	LobbyLink.current = null

	# The friend's lobby is gone: the screen says that Steam could not join it.
	_intro.opened_world = false
	_intro._finding = false
	_intro.act(first.id, "join", 0)
	var view := _intro.online_view()
	_check(_intro.friend_games.is_empty() and _intro.join_games.size() == 1 and view["join_pick"] == "Address: _"
			and "No game on this network or of a Steam friend now." in view["join_lines"][0],
			"with no game, Join online says so, and offers a typed address (%s)" % str(view))

	# A friend invites the player. They accept in Steam, and the start screen joins the friend's lobby.
	host = LobbyLink.host_steam(_other_lobby(), _other_steam)
	host.clock = func() -> float: return _now
	_seats[host] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	_run(host, _now + 300.0)
	_screen_steam.join_requested.emit(host.steam_lobby(), _other_steam.id)
	_check(_intro.link != null and not _intro.link.is_host and _intro.link.connection is SteamConnection,
			"accepting a friend's invite joins their lobby")
	_run(host, _now + 2000.0)
	_check(_intro.lobby.players.size() == 2 and "In your friend's game" in _intro.online_view()["join_lines"][0],
			"and the player is in the friend's game (%s)" % str(_intro.online_view()["join_lines"]))
	_intro.act(first.id, "join", 0)
	host.close()


## Join online finds a game on this network, and joins it, and joins a typed address.
func _check_network() -> void:
	_now = 0.0
	var first := _intro.lobby.players[0]
	_intro.start_steam = func() -> Object: return null
	Seat.all.clear()
	var host_lobby := _other_lobby()
	var host := LobbyLink.host(host_lobby, HOST_PORT, "127.0.0.1")
	host.announcer = NetworkGames.Announcer.new(HOST_PORT, ["127.0.0.1"], FIND_PORTS)
	host.clock = func() -> float: return _now
	_seats[host] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])

	_intro.act(first.id, "join", 0)
	_run(host, 1100.0)
	await process_frame
	_run(host, 1200.0)
	var view := _intro.online_view()
	_check(_intro.join_games.size() == 2 and _intro.join_games[0]["kind"] == "network" and view["join_pick"] == "Game at 127.0.0.1"
			and view["join_button"] == "Join" and "1 of 4 players" in view["join_lines"][0],
			"Join online lists the game on this network (%s)" % str(view))
	_intro.act(first.id, "join", 0)
	_check(_intro.link != null and _intro.link.connection is EnetConnection and _intro._finder == null,
			"A joins it, and stops listening for games")
	await _run_linked(host, _now + 2000.0)
	_check(_intro.lobby.players.size() == 2 and host.lobby.players.size() == 2, "the host's lobby and the screen's have both players")
	_check("In the game at 127.0.0.1" in _intro.online_view()["join_lines"][0], "Join online says which game this is")
	_intro.act(first.id, "join", 0)
	_run(host, _now + 500.0)

	# A typed address. The player with the keyboard types on Join online.
	_intro.act(first.id, "join", 0)
	_intro.act(first.id, "join", -1)
	_check(_intro.online_view()["join_pick"] == "Address: _", "left from the first game picks the typed address")
	_intro.lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD)
	_intro._focus[first.id] = "join"
	_type("127.0.0.x1:")
	_check(_intro.typed_address == "127.0.0.1:", "digits, dots, and a colon type, and other keys do not (%s)" % _intro.typed_address)
	_intro.act(first.id, "join", 0)
	_check(_intro.link == null and "127.0.0.1: is not an address" in _intro.online_view()["join_lines"][0],
			"a wrong address joins nothing, and says so (%s)" % str(_intro.online_view()["join_lines"]))
	_press_key(KEY_BACKSPACE)
	_check(_intro.typed_address == "127.0.0.1", "backspace takes a character away")
	_type(":%d" % HOST_PORT)
	_intro.act(first.id, "join", 0)
	_check(_intro.link != null and not _intro.link.is_host, "A joins the typed address")
	await _run_linked(host, _now + 2000.0)
	_check(_intro.lobby.players.size() == 2, "the typed address's host takes the player")
	_intro.act(first.id, "join", 0)
	host.close()


## Runs both links, with real frames between, since ENet sends on its own.
func _run_linked(host: LobbyLink, until_msec: float) -> void:
	while _now < until_msec:
		_run(host, _now + 100.0)
		await process_frame


func _type(words: String) -> void:
	for each in words:
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = each.unicode_at(0)
		_intro._type_address(_intro.lobby.players[0], key)


func _press_key(code: Key) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	_intro._type_address(_intro.lobby.players[0], key)


## Runs a function as one machine, with its own seats.
func _as(link: LobbyLink, work: Callable) -> Variant:
	Seat.all.assign(_seats[link])
	var result: Variant = work.call()
	_seats[link] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	return result
