extends SceneTree
## Checks Host online and Join online on the start screen, over the fake Steam of the Steam connection's test, and in a
## build without Steam, by address over ENet on this computer. A host by address asks a fake router to open the port,
## so that no test asks a real router. One Godot holds one start screen, so the other machine
## is a lobby link alone, with a lobby of its own. Each machine has its own players' seats, so the test gives Seat.all
## each machine's own seats while that machine works, as if each had its own memory. The test moves the clock itself.
## Run from the repository root: npm test

const SteamTest := preload("res://tests/test_steam_connection.gd")
const PortTest := preload("res://tests/test_port_opener.gd")
const StunTest := preload("res://tests/test_stun_check.gd")
## Words of Steam that a build without Steam must not show.
const STEAM_WORDS: Array[String] = ["steam", "friends' games"]
## The ports that the start screen finds the games on this network on, in place of the game's own, so that the test
## hears no real game, and announces to no real network.
const FIND_PORTS: Array[int] = [41993, 41994]

var _failures := 0
var _frame := 0
var _now := 0.0
var _screen: SubViewport
var _intro: Intro
var _world: SteamTest.FakeSteamWorld
var _screen_steam: SteamTest.FakeSteam
var _other_steam: SteamTest.FakeSteam
## The fake router of the start screen.
var _router: PortTest.FakeGateway
## Each machine's own seats: "screen" for the start screen's machine, and the other machine's link.
var _seats := {}


func _init() -> void:
	Seat.all.clear()
	Lobby.current = null
	_check_address_field()
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	root.add_child(_screen)
	_open_screen()


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 3:
		_check_hosting()
		_open_screen()
	elif _frame == 6:
		_check_joining()
		_open_screen(false)
	elif _frame == 9:
		_check_without_steam()
		_check_network()
		_check_stun()
		_check_router()
		_screen.queue_free()
		_screen_steam.free()
		_other_steam.free()
		Seat.all.clear()
		Lobby.current = null
		LobbyLink.current = null
		Levels.current = 0
		print("%d failed" % _failures if _failures > 0 else "all passed")
		quit(1 if _failures > 0 else 0)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A new start screen with one player, on a fake Steam of its own, and the other machine's fake Steam. With steam
## false, the screen is of a build without Steam.
func _open_screen(steam := true) -> void:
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
	_intro.steam_in_build = steam
	_intro.start_steam = func() -> Object: return _screen_steam
	_router = PortTest.FakeGateway.new()
	_intro.router = _router
	# No test asks a real STUN server. _check_stun() gives one of its own.
	_intro.stun_servers = []
	_intro.find_network_games = func() -> NetworkGames.Finder: return NetworkGames.Finder.new("127.0.0.1", FIND_PORTS)
	_intro.announce_game = func(port: int) -> NetworkGames.Announcer: return NetworkGames.Announcer.new(port, ["127.0.0.1"], FIND_PORTS)
	_intro.finder_clock = func() -> float: return _now
	_screen.add_child(_intro)
	_seats["screen"] = Seat.all.duplicate()


## A lobby on its own machine, with one player.
func _other_lobby() -> Lobby:
	Seat.all.clear()
	var lobby := Lobby.new()
	lobby.join_here(7)
	return lobby


## Runs the start screen's link and the other link, once a frame, until the time. Over ENet, each frame also waits
## wait_msec, so that the messages between the machines have time to arrive.
func _run(other: LobbyLink, until_msec: float, wait_msec := 0) -> void:
	while _now < until_msec:
		_now += 1000.0 / 60.0
		if wait_msec > 0:
			OS.delay_msec(wait_msec)
		Seat.all.assign(_seats["screen"])
		if _intro.link != null:
			_intro.link.clock = func() -> float: return _now
		_intro._poll_link()
		_seats["screen"] = Seat.all.duplicate()
		if other != null and other.state != LobbyLink.State.ENDED:
			Seat.all.assign(_seats[other])
			other.poll()
			_seats[other] = Seat.all.duplicate()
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
	SteamApp.error = "Steam did not start. Is Steam running, with a player logged in?\n(details)"
	_check(_intro.online_view()["host_lines"][0] == "Steam did not start. Is Steam running, with a player logged in?",
			"and says why Steam did not start (%s)" % _intro.online_view()["host_lines"][0])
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
	_intro._looked = false
	_intro.act(first.id, "join", 0)
	var view := _intro.online_view()
	_check(_intro.friend_games.is_empty() and view["join_button"] == "Type an address" \
			and view["join_lines"] == ["No Steam friend hosts a game now.", "Or join a game by its address."],
			"with no friend's game, Join online says so, and offers the typed address (%s)" % str(view))

	# A player with a controller types on Steam's floating keyboard, beside Join online.
	_intro.lobby.set_choice(first.id, "device", 0)
	_intro._focus[first.id] = "join"
	_intro.act(first.id, "join", 0)
	var card: Rect2 = _intro._board.layout["join"]
	_check(_intro.is_typing() and _screen_steam.keyboards_shown == [Rect2i(card)],
			"A opens the address, and Steam's keyboard, clear of Join online (%s)" % str(_screen_steam.keyboards_shown))
	_type("10.0.0.2")
	_check(_intro.address.text == "10.0.0.2", "the keyboard types into the address")
	_key(KEY_ESCAPE)
	_check(not _intro.is_typing() and _screen_steam.keyboards_closed == 1, "Esc stops the typing, and closes Steam's keyboard")
	_intro.lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD)
	_intro.act(first.id, "join", 0)
	_check(_intro.is_typing() and _screen_steam.keyboards_shown.size() == 1, "the keyboard's player gets no Steam keyboard")
	_intro.stop_typing()
	_intro.address.text = ""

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


## The address that a player types: its characters, its port, and when it is complete.
func _check_address_field() -> void:
	var field := AddressField.new()
	_check(field.add("192.168.1.20") and field.address() == "192.168.1.20" and field.port() == EnetConnection.PORT,
			"an address with no port joins on the game's port")
	field.text = ""
	field.add("My-PC.local:5000")
	_check(field.address() == "my-pc.local" and field.port() == 5000 and field.is_complete(),
			"a name becomes small letters, and a port follows the colon (%s, %d)" % [field.address(), field.port()])
	field.text = ""
	_check(field.add(" 10 .0.0.7\n") and field.text == "10.0.0.7", "an address leaves out spaces and other characters")
	_check(field.delete() and field.text == "10.0.0." and not AddressField.new().delete(), "a delete takes the last character")
	for text: String in [":5000", "host:0", "host:65536", "host:", "a:1:2"]:
		field.text = text
		_check(not field.is_complete(), "\"%s\" is not an address to join" % text)
	field.text = ""
	field.add("1".repeat(AddressField.MOST + 5))
	_check(field.text.length() == AddressField.MOST, "an address has at most %d characters" % AddressField.MOST)


## A build without Steam: the online cards say nothing of Steam. Host online hosts on this computer's address, and Join
## online takes a typed address and joins the host there, over ENet on this computer.
func _check_without_steam() -> void:
	_now = 0.0
	var lobby := _intro.lobby
	var first := lobby.players[0]
	var view := _intro.online_view()
	_check(_steam_words(view).is_empty() and view["join_button"] == "Type an address",
			"without Steam, the online cards say nothing of Steam, and Join online asks for an address (%s)" % str(view))

	var asked := [false]
	_intro.start_steam = func() -> Object:
		asked[0] = true
		return _screen_steam
	_intro.act(first.id, "host", 0)
	_check(_intro.link != null and _intro.link.connection is EnetConnection and not asked[0],
			"without Steam, Host online hosts on this network, and never starts Steam")
	view = _intro.online_view()
	_check(view["host_lines"][0] == "Friends on this network join at:" and _steam_words(view).is_empty(),
			"and shows where to join, with no word of Steam (%s)" % str(view["host_lines"]))
	_intro.act(first.id, "host", 0)
	_check(_intro.link == null, "and stops")

	# The keyboard is player 1's, so its letters move them, until Join online takes the keys.
	lobby.set_choice(first.id, "device", LobbyPlayer.KEYBOARD)
	_intro._focus[first.id] = "join"
	_intro.act(first.id, "join", 0)
	_check(_intro.is_typing() and _intro.online_view()["join_button"] == "_", "A on Join online opens the address for typing")
	# W, A, S, and D are the menu's keys, and V without Ctrl or Cmd is only a letter.
	_type("wasd-dev.local")
	_check(_intro.address.text == "wasd-dev.local" and _intro.focus_of(first.id) == "join" and lobby.players.size() == 1,
			"each key types into the address, the menu's letters too, and moves no one (%s)" % _intro.address.text)
	for i in "wasd-dev.local".length():
		_key(KEY_BACKSPACE)
	_type("127.0.0.1:99999")
	_key(KEY_ENTER)
	var why: String = _intro.online_view()["join_lines"][0]
	_check(_intro.link == null and _intro.is_typing() and why == "The port after the colon must be a number from 1 to 65535.",
			"Enter does not join an address with a wrong port, and says why (%s)" % why)
	_key(KEY_ESCAPE)
	_check(not _intro.is_typing() and _intro.online_view()["join_button"] == "127.0.0.1:99999", "Esc stops the typing, and keeps the address")
	_intro.act(first.id, "join", 0)
	_key(KEY_DOWN)
	_check(not _intro.is_typing() and _intro.focus_of(first.id) != "join", "down stops the typing, and moves as always")

	var port := _free_port()
	var host := LobbyLink.host(_other_lobby(), port, "127.0.0.1")
	host.clock = func() -> float: return _now
	_seats[host] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	_intro._focus[first.id] = "join"
	_intro.act(first.id, "join", 0)
	for i in 5:
		_key(KEY_BACKSPACE)
	_type(str(port))
	_key(KEY_ENTER)
	_check(_intro.link != null and not _intro.link.is_host and _intro.link.connection is EnetConnection and not _intro.is_typing(),
			"Enter joins the host at the address")
	_run(host, 3000.0, 2)
	_check(lobby.players.size() == 2 and host.lobby.players.size() == 2, "the host's lobby and the screen's have both players")
	_check(_intro.online_view()["join_lines"][0] == "In the game at 127.0.0.1:%d. The host starts the match." % port,
			"Join online says whose game this is (%s)" % str(_intro.online_view()["join_lines"]))
	_intro.act(first.id, "join", 0)
	_check(_intro.link == null and lobby.players.size() == 1, "A leaves the game, and the host's player goes")
	host.close()

	# No game listens there now, so the join gets no answer, and ends.
	_intro.act(first.id, "join", 0)
	_key(KEY_ENTER)
	_check(_intro.link != null and _intro.link.state == LobbyLink.State.LINKING, "a join of an address with no game waits")
	_intro._joined_at -= Intro.ANSWER_TIME
	_intro._poll_link()
	_check(_intro.link == null and _intro.online_view()["join_lines"] == ["No game answered at 127.0.0.1:%d." % port],
			"and ends after a while, and says so (%s)" % str(_intro.online_view()["join_lines"]))


## Join online lists a game that a host on this network announces, before the typed address, and joins it. A host by
## address announces its game, until it stops.
func _check_network() -> void:
	_now = 0.0
	var lobby := _intro.lobby
	var first := lobby.players[0]
	_intro.stop_typing()
	_intro.address.text = ""
	_intro._focus[first.id] = "join"
	var port := _free_port()
	var host := LobbyLink.host(_other_lobby(), port, "127.0.0.1")
	host.clock = func() -> float: return _now
	host.announcer = NetworkGames.Announcer.new(port, ["127.0.0.1"], FIND_PORTS)
	_seats[host] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	_intro._fail("", "")
	_hear_announcements(host)
	var view := _intro.online_view()
	_check(view["join_pick"] == "Game at 127.0.0.1" and view["join_button"] == "Join" \
			and view["join_lines"] == ["1 game. On this network, 1 of 4 players."],
			"Join online picks the game that a host on this network announces (%s)" % str(view))
	_intro.act(first.id, "join", 1)
	view = _intro.online_view()
	_check(view["join_pick"] == "" and view["join_button"] == "Type an address" \
			and view["join_lines"].has("Left and right pick a game."),
			"right picks the typed address, after the games (%s)" % str(view))
	_intro.steam_in_build = true
	var picks := _intro.join_picks()
	_check(picks.size() == 1 and picks[0]["kind"] == "network", "a Steam build lists the games on this network too, with no address")
	_intro.steam_in_build = false
	_intro.act(first.id, "join", 1)
	_intro.act(first.id, "join", 0)
	_check(_intro.link != null and not _intro.link.is_host and _intro.link.connection is EnetConnection and not _intro.is_typing(),
			"A joins the game on this network")
	_run(host, _now + 3000.0, 2)
	_intro._find_network_games()
	_check(lobby.players.size() == 2 and _intro._finder == null \
			and _intro.online_view()["join_lines"][0] == "In the game at 127.0.0.1:%d. The host starts the match." % port,
			"and is in the host's lobby, and stops listening for games (%s)" % str(_intro.online_view()["join_lines"]))
	_intro.act(first.id, "join", 0)
	host.close()

	_check(not _intro.lists_game and _intro.online_view()["host_pick"] == "Not listed on this network",
			"Host online does not list the game on this network until a player turns it on")
	_intro.act(first.id, "host", 0)
	var finder := NetworkGames.Finder.new("127.0.0.1", FIND_PORTS)
	_intro.link.poll()
	OS.delay_msec(30)
	finder.poll(_now)
	_check(_intro.link != null and _intro.link.announcer == null and finder.games.is_empty(),
			"so a host by address announces nothing, and shows its addresses (%s)" % str(_intro.online_view()["host_lines"]))
	_intro.act(first.id, "host", 1)
	_intro.link.poll()
	OS.delay_msec(30)
	finder.poll(_now)
	_check(_intro.lists_game and _intro.online_view()["host_pick"] == "Listed on this network" and finder.games.size() == 1 \
			and finder.games[0]["port"] == _intro.host_port, "right lists it, and another machine hears it at once (%s)" % str(finder.games))
	var announcer := _intro.link.announcer
	_intro.act(first.id, "host", -1)
	_check(not _intro.lists_game and _intro.link.announcer == null and not announcer._udp.is_bound(), "left stops the list")
	_intro.act(first.id, "host", 1)
	announcer = _intro.link.announcer
	_intro.act(first.id, "host", 0)
	_check(_intro.link == null and not announcer._udp.is_bound(), "Stop hosting stops the announcing")
	_intro.act(first.id, "host", 0)
	_check(_intro.link.announcer != null, "the next host lists the game, since the player turned it on")
	_intro.act(first.id, "host", 0)
	_intro.act(first.id, "host", -1)
	_intro.steam_in_build = true
	_check(_intro.online_view()["host_pick"] == "" and not _intro._turn_list(true),
			"a Steam build shows no list switch until it hosts by address")
	_intro.steam_in_build = false
	finder.close()
	_intro._focus[first.id] = "host"
	_intro._stop_finding()


## Lets the host announce, and the start screen listen, a few times.
func _hear_announcements(host: LobbyLink) -> void:
	for i in 5:
		host.poll()
		OS.delay_msec(20)
		_intro._find_network_games()
		_now += 1100.0


## A host by address asks the router to open the port, and the card says how that went, under the addresses for this
## network, which stay in every case. When hosting ends, the router closes the port that it opened. The first host
## listens on the game's port, and the others on a free one, so that the card shows that port too.
func _check_router() -> void:
	var first := _intro.lobby.players[0]
	var opens := PortTest.FakeGateway.new()
	_check(_host_with(opens) == ["Friends on the internet join at:", "203.0.113.5"],
			"a router that opens the port gives the address for friends on the internet (%s)" % str(_internet_lines()))
	_check(opens.opened == [41960] and opens.closed.is_empty(), "the router opens the game's port while the host hosts")
	_intro.act(first.id, "host", 0)
	_check(opens.closed == [41960], "Stop hosting closes the port")

	var port := _free_port()
	_intro.host_port = port
	var forward := "For the internet, forward UDP port %d to this computer." % port
	var refuses := PortTest.FakeGateway.new()
	refuses.opens = false
	_check(_host_with(refuses) == ["The router kept the port shut.", forward],
			"a router that refuses: the card says how to open the port by hand (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	var no_ports := PortTest.FakeGateway.new()
	no_ports.found = false
	_check(_host_with(no_ports) == ["The router kept the port shut.", forward],
			"a router that can not open ports: the same (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	_check(refuses.closed.is_empty() and no_ports.closed.is_empty(), "a router that opened nothing closes nothing")

	var shared := PortTest.FakeGateway.new()
	shared.address = "100.64.12.34"
	var lines := _host_with(shared)
	_check(lines == ["Friends on the internet can not join: a provider or a second router shares this address.",
			"Another friend can host instead."] and _steam_words(_intro.online_view()).is_empty(),
			"a router whose address is shared: friends on the internet can not join, and the card says no word of Steam (%s)" \
			% str(lines))
	_intro.steam_in_build = true
	_check(_internet_lines().back() == "Play over Steam instead.",
			"a Steam build that hosts by address says to play over Steam instead (%s)" % str(_internet_lines()))
	_intro.steam_in_build = false
	_intro.act(first.id, "host", 0)
	_check(shared.closed == [port], "Stop hosting closes the port that it opened, even there")

	var silent := PortTest.FakeGateway.new()
	silent.found = false
	silent.answers = false
	_check(_host_with(silent) == ["Could not check the router.", forward],
			"no router answers: the card says that the game could not check it (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	var quiet := PortTest.FakeGateway.new()
	quiet.address = "0.0.0.0"
	_check(_host_with(quiet) == ["The router opened the port, but did not give its address."],
			"a router that opens the port, but has no address on the internet, says so (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)

	# The router thinks for a while. The screen goes on, and so does Stop hosting.
	var slow := PortTest.FakeGateway.new()
	slow.wait_msec = 300
	_intro.router = slow
	var start := Time.get_ticks_msec()
	_intro.act(first.id, "host", 0)
	_check(Time.get_ticks_msec() - start < 100 and _internet_lines() == ["Checking the router…"],
			"while the router thinks, the screen goes on, and the card says that it checks the router (%s)" % str(_internet_lines()))
	start = Time.get_ticks_msec()
	_intro.act(first.id, "host", 0)
	_check(_intro.link == null and Time.get_ticks_msec() - start < 100 and slow.closed.is_empty(),
			"Stop hosting does not wait for the router either")
	start = Time.get_ticks_msec()
	while slow.closed != [port] and Time.get_ticks_msec() - start < 1000:
		OS.delay_msec(5)
		_intro._close_ports()
	_check(slow.opened == [port] and slow.closed == [port], "once the router answers, it closes the port that it opened")

	# The port stays open through the match, and closes when the match ends.
	var match_router := PortTest.FakeGateway.new()
	_check(_host_with(match_router) == ["Friends on the internet join at:", "203.0.113.5:%d" % port],
			"on another port than the game's, the address for the internet has the port (%s)" % str(_internet_lines()))
	var started := _intro.link
	_intro.begin()
	_check(_intro.link == null and started.state == LobbyLink.State.STARTED and started.port_opener != null
			and match_router.closed.is_empty(), "when the match starts, the port stays open")
	started.end_match()
	started.connection.close()
	_check(match_router.closed == [port], "when the match ends, the router closes the port")

	_intro.asks_router = false
	var unasked := PortTest.FakeGateway.new()
	_intro.router = unasked
	_intro.act(first.id, "host", 0)
	_check(_intro.link != null and _intro.link.port_opener == null and unasked.opened.is_empty()
			and _intro.online_view()["host_lines"].size() == 3, "with upnp=off, Host online asks no router, and the card says nothing of one")
	_intro.act(first.id, "host", 0)
	_intro.asks_router = true

	# The game quits while the screen hosts: the router closes the port.
	var last := PortTest.FakeGateway.new()
	_host_with(last)
	var hosting := _intro.link
	_screen.remove_child(_intro)
	_check(last.closed == [port], "when the game quits while it hosts, the router closes the port")
	if hosting != null:
		hosting.close()
	_intro.free()
	_intro = null


## A host by address asks a STUN server for its address on the internet, and the card puts it with the router's
## answer. The test's own STUN server answers with the address that each check gives.
func _check_stun() -> void:
	var first := _intro.lobby.players[0]
	_intro.host_port = EnetConnection.PORT
	var server := PacketPeerUDP.new()
	var port := 0
	for i in 20:
		port = randi_range(42000, 48000)
		if server.bind(port, "127.0.0.1") == OK:
			break
	_intro.stun_servers = [["127.0.0.1", port]]
	var forward := "Forward UDP port 41960 to this computer. Then friends join at:"
	# Hosting alone asks no STUN server: the player chooses to.
	_host_with(PortTest.FakeGateway.new())
	OS.delay_msec(30)
	var view := _intro.online_view()
	_check(_intro._stun == null and server.get_available_packet_count() == 0 and view["join_button"] == "Check from the internet" \
			and str(view["join_lines"][0]).begins_with("Sends this computer's address to Cloudflare or Google"),
			"a host by address asks no STUN server, and Join online offers the check, and says what it sends (%s)" % str(view))
	_intro.act(first.id, "join", 0)
	_check(_intro.online_view()["join_lines"] == ["Checking…"] and _internet_lines() == ["Checking the internet…"],
			"Check from the internet asks, and both cards say so")
	_intro.act(first.id, "host", 0)
	_check(_host_with_stun(PortTest.FakeGateway.new(), server, "203.0.113.5") == ["Friends on the internet join at:", "203.0.113.5"],
			"the router and the internet give the same address: friends join at it (%s)" % str(_internet_lines()))
	_check(_intro.online_view()["join_button"] == "Check again", "then Join online can check again")
	_intro.act(first.id, "host", 0)
	var lines := _host_with_stun(PortTest.FakeGateway.new(), server, "198.51.100.9")
	_check(lines.size() == 2 and str(lines[0]).begins_with("Friends on the internet can not join"),
			"the internet sees another address than the router's: a second router or a provider shares it (%s)" % str(lines))
	_intro.act(first.id, "host", 0)
	var refuses := PortTest.FakeGateway.new()
	refuses.opens = false
	_check(_host_with_stun(refuses, server, "198.51.100.9") == ["The router kept the port shut.", forward, "198.51.100.9"],
			"a router that refuses: the card says to forward the port, and the address that friends then join at (%s)" \
			% str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	var silent := PortTest.FakeGateway.new()
	silent.found = false
	silent.answers = false
	_check(_host_with_stun(silent, server, "198.51.100.9") == ["Could not check the router.", forward, "198.51.100.9"],
			"no router answers: the same, so that a player who can forward the port knows the address (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	_intro.stun_servers = [["127.0.0.1", port + 1]]
	_check(_host_with_stun(PortTest.FakeGateway.new(), null, "") == ["Friends on the internet join at:", "203.0.113.5"],
			"no STUN server answers: the router's address alone (%s)" % str(_internet_lines()))
	_intro.act(first.id, "host", 0)
	_check(_intro._stun == null, "Stop hosting ends the check")
	server.close()
	_intro.stun_servers = []


## Hosts with the router, and lets the test's STUN server answer that the host's address is seen, until both answer.
func _host_with_stun(router: PortTest.FakeGateway, server: PacketPeerUDP, seen: String) -> Array:
	_intro.router = router
	_intro.act(_intro.lobby.players[0].id, "host", 0)
	_intro.act(_intro.lobby.players[0].id, "join", 0)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < StunCheck.WAIT_MSEC + 500:
		while server != null and server.get_available_packet_count() > 0:
			var asked := server.get_packet()
			server.set_dest_address(server.get_packet_ip(), server.get_packet_port())
			server.put_packet(StunTest.answer(asked.slice(8, 20), seen, true))
		var lines := _internet_lines()
		if lines != ["Checking the router…"] and lines != ["Checking the internet…"]:
			return lines
		OS.delay_msec(5)
	return _internet_lines()


## Hosts with the router, and waits for it to answer, up to a second. Returns the card's lines about the internet.
func _host_with(router: PortTest.FakeGateway) -> Array:
	_intro.router = router
	_intro.act(_intro.lobby.players[0].id, "host", 0)
	if _intro.link == null or _intro.link.port_opener == null:
		return ["(no host that asks the router)"]
	var start := Time.get_ticks_msec()
	while not _intro.link.port_opener.poll() and Time.get_ticks_msec() - start < 1000:
		OS.delay_msec(5)
	return _internet_lines()


## The lines of Host online about the internet: those after the addresses for this network and the players. The
## lines for this network are there in every case.
func _internet_lines() -> Array:
	var lines: Array = _intro.online_view()["host_lines"]
	var at := lines.find("Friends on this network join at:")
	if at < 0 or lines.size() < at + 3 or not str(lines[at + 2]).begins_with("Players: "):
		return ["(no lines for this network and the players)"] + lines
	return lines.slice(at + 3)


## The words of Steam in the online cards.
func _steam_words(view: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in view:
		var words := str(view[key]).to_lower()
		for word in STEAM_WORDS:
			if word in words:
				out.append(word)
	return out


## Types words on the keyboard, one key each.
func _type(words: String) -> void:
	for character in words:
		var key := InputEventKey.new()
		key.pressed = true
		key.physical_keycode = OS.find_keycode_from_string(character.to_upper())
		key.unicode = character.unicode_at(0)
		_intro._unhandled_input(key)


func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = code
	_intro._unhandled_input(key)


## A port that a host can listen on. Another program can hold any one port, so it tries a few.
func _free_port() -> int:
	var random := RandomNumberGenerator.new()
	random.randomize()
	for i in 20:
		var port := random.randi_range(42000, 48000)
		var host := EnetConnection.listen(port, "127.0.0.1")
		if host != null:
			host.close()
			return port
	return 0


## Runs a function as one machine, with its own seats.
func _as(link: LobbyLink, work: Callable) -> Variant:
	Seat.all.assign(_seats[link])
	var result: Variant = work.call()
	_seats[link] = Seat.all.duplicate()
	Seat.all.assign(_seats["screen"])
	return result
