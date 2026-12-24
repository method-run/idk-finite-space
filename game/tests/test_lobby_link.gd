extends SceneTree
## Checks the online start screen: a host's lobby and a joiner's, linked by LobbyLink over the test's own network,
## through the lag tool. The test moves the clock itself.
## One Godot holds both machines, but each machine has its own players' seats. So the test gives Seat.all each
## machine's own seats while that machine works, as if each had its own memory.
## Run from the repository root: npm test

## The fake Steam of the Steam connection's test.
const SteamTest := preload("res://tests/test_steam_connection.gd")

var _failures := 0
var _now := 0.0
## Each machine's own seats, by link.
var _seats := {}


func _init() -> void:
	_test_a_joiner_joins_the_host_lobby()
	_test_a_refused_change_comes_back_corrected()
	_test_the_host_starts_every_machine()
	_test_a_joiner_that_leaves_and_a_host_that_leaves()
	_test_another_build_and_a_slow_joiner()
	_test_slow_frames_do_not_look_slow()
	_test_a_new_slow_link_does_not_look_slow()
	_test_start_screens_link_over_steam()
	Seat.all.clear()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A lobby on its own machine, with players, each with a seat.
func _lobby(players: int) -> Array:
	Seat.all.clear()
	var lobby := Lobby.new()
	for i in players:
		lobby.join_here(i + 1)
	return [lobby, Seat.all.duplicate()]


func _linked(network: LocalNetwork, lag: float, seed: int) -> Connection:
	var link := Lag.new(network.join(), lag, 5.0, 0.0)
	link.clock = func() -> float: return _now
	link.random.seed = seed
	return link


## A host lobby with host_players, and a joiner lobby with joiner_players, linked at lag ms.
func _pair(host_players: int, joiner_players: int, lag := 50.0) -> Array[LobbyLink]:
	_now = 0.0
	var network := LocalNetwork.new()
	var host_side := _lobby(host_players)
	var host := LobbyLink.new(host_side[0], network.join(), true)
	_seats[host] = host_side[1]
	var joiner_side := _lobby(joiner_players)
	var joiner := LobbyLink.new(joiner_side[0], _linked(network, lag, 1), false)
	_seats[joiner] = joiner_side[1]
	var links: Array[LobbyLink] = [host, joiner]
	for link in links:
		link.clock = func() -> float: return _now
	return links


## Polls each link once a frame until the time, each with its own seats.
func _run(links: Array[LobbyLink], until_msec: float) -> void:
	while _now < until_msec:
		_now += 1000.0 / 60.0
		for link in links:
			Seat.all.assign(_seats[link])
			link.poll()
			_seats[link] = Seat.all.duplicate()


## Runs a function as one machine, with its own seats.
func _as(link: LobbyLink, work: Callable) -> Variant:
	Seat.all.assign(_seats[link])
	var result: Variant = work.call()
	_seats[link] = Seat.all.duplicate()
	return result


func _test_a_joiner_joins_the_host_lobby() -> void:
	var links := _pair(1, 2)
	var host := links[0]
	var joiner := links[1]
	_check(joiner.state == LobbyLink.State.LINKING, "a joiner links first")
	_run(links, 1000.0)
	_check(joiner.state == LobbyLink.State.IN_LOBBY, "the joiner joins the host's lobby")
	_check(host.lobby.players.size() == 3 and joiner.lobby.players.size() == 3, "both lobbies have the 3 players (%d, %d)" % [host.lobby.players.size(), joiner.lobby.players.size()])
	var ids := host.lobby.players.map(func(player: LobbyPlayer) -> int: return player.id)
	var joiner_ids := joiner.lobby.players.map(func(player: LobbyPlayer) -> int: return player.id)
	_check(ids == joiner_ids, "the joiner takes the host's ids (%s, %s)" % [ids, joiner_ids])
	var own := joiner.lobby.players.filter(func(player: LobbyPlayer) -> bool: return player.on_this_machine)
	_check(own.size() == 2 and own.all(func(player: LobbyPlayer) -> bool: return player.machine_number == joiner.connection.machine()), "on the joiner, its own 2 players are on this machine")
	var remote := host.lobby.players.filter(func(player: LobbyPlayer) -> bool: return not player.on_this_machine)
	_check(remote.size() == 2 and remote[0].machine == "Machine 1", "on the host, the joiner's players are on Machine 1")
	var hues := {}
	for player in host.lobby.players:
		hues[player.hue] = true
	_check(hues.size() == 3, "no two players share a colour")
	_check(_as(joiner, func() -> bool: return not joiner.lobby.can_change_shared(own[0].id)), "a joiner can not change the settings for everyone")
	# A joiner's player changes their ship and votes. The host's lobby, and then the joiner's, show it.
	_as(joiner, func() -> void:
		joiner.lobby.set_choice(own[0].id, "ship_kind", ShipKinds.CUBES)
		joiner.lobby.vote(own[0].id, 2))
	_run(links, _now + 600.0)
	var on_host := host.lobby.find(own[0].id)
	_check(on_host.ship_kind == ShipKinds.CUBES and on_host.level_vote == 2, "the host's lobby takes a joiner's choice and vote")
	_as(joiner, func() -> void: joiner.lobby.set_ready(own[0].id, true))
	_run(links, _now + 600.0)
	_check(host.lobby.find(own[0].id).ready, "the host's lobby takes a joiner's ready")
	# The host changes the settings for everyone. The joiner's lobby shows it.
	_as(host, func() -> void: host.lobby.set_shared(host.lobby.players[0].id, "rule", "kills"))
	_run(links, _now + 600.0)
	_check(joiner.lobby.rule == "kills", "the joiner's lobby shows the host's settings")
	_close(links)


func _test_a_refused_change_comes_back_corrected() -> void:
	var links := _pair(1, 1)
	var host := links[0]
	var joiner := links[1]
	_run(links, 1000.0)
	var mine: LobbyPlayer = joiner.lobby.players.filter(func(player: LobbyPlayer) -> bool: return player.on_this_machine)[0]
	var host_hue := host.lobby.players[0].hue
	# The joiner's lobby does not know yet: it takes the host's colour as it is free there for a moment. The host refuses.
	mine.hue = host_hue
	joiner.lobby.changed.emit()
	_run(links, _now + 800.0)
	_check(host.lobby.find(mine.id).hue != host_hue, "the host refuses a colour that another player has")
	_check(joiner.lobby.find(mine.id).hue == host.lobby.find(mine.id).hue, "the joiner's lobby comes back to the host's colour")
	_close(links)


func _test_the_host_starts_every_machine() -> void:
	var links := _pair(1, 1)
	var host := links[0]
	var joiner := links[1]
	_run(links, 1000.0)
	var starts := [0, 0]
	host.started.connect(func() -> void: starts[0] += 1)
	joiner.started.connect(func() -> void: starts[1] += 1)
	var level: int = _as(host, func() -> int: return host.start(RandomNumberGenerator.new()))
	_run(links, _now + 600.0)
	_check(host.state == LobbyLink.State.STARTED and joiner.state == LobbyLink.State.STARTED and starts == [1, 1], "the host's start starts every machine once (%s)" % [starts])
	_check(level >= 0 and Levels.current == level, "every machine takes the host's level")
	_check(_seats[joiner].size() == 1, "the joiner's world gets its own player's seat")
	Levels.current = 0
	_close(links)


func _test_a_joiner_that_leaves_and_a_host_that_leaves() -> void:
	var links := _pair(1, 1)
	var host := links[0]
	var joiner := links[1]
	_run(links, 1000.0)
	joiner.connection.close()
	_run([host] as Array[LobbyLink], _now + LobbyLink.QUIET_MSEC + 200.0)
	_check(host.lobby.players.size() == 1, "the host drops a joiner that goes quiet, and its players go")
	links = _pair(1, 1)
	host = links[0]
	joiner = links[1]
	_run(links, 1000.0)
	_run([joiner] as Array[LobbyLink], _now + LobbyLink.QUIET_MSEC + 200.0)
	_check(joiner.state == LobbyLink.State.ENDED and joiner.error_text != "", "a joiner whose host goes quiet ends, and says why (%s)" % joiner.error_text)
	_check(joiner.lobby.players.size() == 1 and joiner.lobby.players[0].on_this_machine and joiner.lobby.online == "", "then its own player stays, as on one machine")
	_close(links)


func _test_another_build_and_a_slow_joiner() -> void:
	var links := _pair(1, 1)
	links[1].build = "0.0.1 other"
	_run(links, 1000.0)
	_check(links[1].state == LobbyLink.State.ENDED and links[1].error_text.contains(links[0].build), "a joiner of another build ends, and shows the host's build (%s)" % links[1].error_text)
	_check(links[0].lobby.players.size() == 1, "the host adds no player of another build")
	_close(links)
	links = _pair(1, 1, 300.0)
	_run(links, 8000.0)
	_check(links[1].state == LobbyLink.State.ENDED and links[1].error_text.contains("slow"), "the host refuses a joiner at 300 ms (%s)" % links[1].error_text)
	_close(links)
	links = _pair(1, 1, 180.0)
	_run(links, 6000.0)
	var mine := links[1].lobby.players.filter(func(player: LobbyPlayer) -> bool: return player.on_this_machine)
	_check(links[1].state == LobbyLink.State.IN_LOBBY and not mine.is_empty() and links[1].slow(mine[0].id) and links[0].slow(mine[0].id) and not links[0].slow(links[0].lobby.players[0].id), "a joiner at 180 ms stays, and every machine marks it slow")
	_close(links)


## Both start screens draw slowly, at 11 frames a second, on a quick network. Each message waits for a frame on each
## machine, but no player looks slow, and the host does not refuse the joiner.
func _test_slow_frames_do_not_look_slow() -> void:
	var links := _pair(1, 1, 20.0)
	var frame := 90.0
	var marked := false
	while _now < 6000.0:
		_now += frame
		for link in links:
			Seat.all.assign(_seats[link])
			link.poll()
			_seats[link] = Seat.all.duplicate()
		var mine := links[1].lobby.players.filter(func(player: LobbyPlayer) -> bool: return player.on_this_machine)
		if not mine.is_empty():
			marked = marked or links[0].slow(mine[0].id) or links[1].slow(mine[0].id)
	_check(links[1].state == LobbyLink.State.IN_LOBBY and not marked,
			"with slow frames and a quick network, the joiner stays and does not look slow (%s)" % links[1].error_text)
	_close(links)


## Over Steam, a new link is slow while Steam finds a way between the machines. Here the first 2 seconds take 300 ms
## there and back, and then 10 ms. The joiner stays, and never looks slow.
func _test_a_new_slow_link_does_not_look_slow() -> void:
	var links := _pair(1, 1, 300.0)
	var lagged: Lag = links[1].connection
	var marked := false
	while _now < 6000.0:
		_now += 1000.0 / 60.0
		lagged.lag_msec = 300.0 if _now < 2000.0 else 10.0
		for link in links:
			Seat.all.assign(_seats[link])
			link.poll()
			_seats[link] = Seat.all.duplicate()
		var mine := links[1].lobby.players.filter(func(player: LobbyPlayer) -> bool: return player.on_this_machine)
		if not mine.is_empty():
			marked = marked or links[0].slow(mine[0].id) or links[1].slow(mine[0].id)
	_check(links[1].state == LobbyLink.State.IN_LOBBY and not marked,
			"a link that is slow for its first 2 seconds stays, and does not look slow (%s)" % links[1].error_text)
	_close(links)


## A host makes a Steam lobby. A joiner joins it by its number, and the two start screens link as over ENet: the joiner
## sees the host's player, and the host starts both. A joiner of a lobby that does not exist ends, and says why.
func _test_start_screens_link_over_steam() -> void:
	_now = 0.0
	var world := SteamTest.FakeSteamWorld.new()
	var host_steam := SteamTest.FakeSteam.new(world, 76561198000000001)
	var joiner_steam := SteamTest.FakeSteam.new(world, 76561198000000008)
	var host_side := _lobby(1)
	var host := LobbyLink.host_steam(host_side[0], host_steam)
	_seats[host] = host_side[1]
	host.clock = func() -> float: return _now
	_check(host.steam_lobby() == 0, "a Steam host has no lobby number until Steam makes the lobby")
	_run([host] as Array[LobbyLink], 200.0)
	_check(host.steam_lobby() != 0 and host.state == LobbyLink.State.IN_LOBBY, "then the Steam host has the lobby's number")
	var joiner_side := _lobby(1)
	var joiner := LobbyLink.join_steam(joiner_side[0], host.steam_lobby(), joiner_steam)
	_seats[joiner] = joiner_side[1]
	joiner.clock = func() -> float: return _now
	var links: Array[LobbyLink] = [host, joiner]
	_run(links, 1500.0)
	_check(joiner.state == LobbyLink.State.IN_LOBBY and host.lobby.players.size() == 2 and joiner.lobby.players.size() == 2,
			"a joiner over Steam joins the host's lobby (%s, %d, %d)" % [joiner.state, host.lobby.players.size(), joiner.lobby.players.size()])
	var level: int = _as(host, func() -> int: return host.start(RandomNumberGenerator.new()))
	_run(links, _now + 600.0)
	_check(host.state == LobbyLink.State.STARTED and joiner.state == LobbyLink.State.STARTED and level >= 0,
			"the Steam host starts the joiner too")
	_check(joiner.connection.machine() == 1 and joiner.connection.links_every_machine(), "the match takes a Steam link, with the joiner as machine 1")
	Levels.current = 0
	_close(links)
	var lost_side := _lobby(1)
	var lost := LobbyLink.join_steam(lost_side[0], 12345, joiner_steam)
	_seats[lost] = lost_side[1]
	lost.clock = func() -> float: return _now
	_run([lost] as Array[LobbyLink], _now + 300.0)
	_check(lost.state == LobbyLink.State.ENDED and lost.error_text.contains("Steam"), "a joiner of a Steam lobby that does not exist ends, and says why (%s)" % lost.error_text)
	_check(lost.lobby.players.size() == 1 and lost.lobby.online == "", "then its own player stays, as on one machine")
	_close([lost] as Array[LobbyLink])
	_check(LobbyLink.host_steam(_lobby(1)[0], null) == null and LobbyLink.join_steam(_lobby(1)[0], 1, null) == null,
			"with no Steam, a Steam host or joiner does not start")
	LobbyLink.current = null
	host_steam.free()
	joiner_steam.free()


func _close(links: Array[LobbyLink]) -> void:
	for link in links:
		link.close()
		_seats.erase(link)
