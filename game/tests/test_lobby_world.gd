extends SceneTree
## Checks the hand-off from the online start screen to the match: when a host's lobby link starts, the host's world
## and the joiner's world play the match online, over the link's own connection, with no command-line words.
## Run from the repository root: npm test

## How long the worlds may take to link and start, in milliseconds.
const WAIT_MSEC := 4000

var _failures := 0
var _links: Array[LobbyLink] = []
var _host: World
var _joiner: World
var _started := 0
var _phase := 0
var _frames := 0


func _init() -> void:
	Seat.all.clear()
	Levels.current = 0
	var network := LocalNetwork.new()
	var host_lobby := Lobby.new()
	host_lobby.join_here(1)
	var host_seats := Seat.all.duplicate()
	Seat.all.clear()
	var joiner_lobby := Lobby.new()
	joiner_lobby.join_here(2)
	var joiner_seats := Seat.all.duplicate()
	_links = [LobbyLink.new(host_lobby, network.join(), true), LobbyLink.new(joiner_lobby, network.join(), false)]
	var seats := [host_seats, joiner_seats]
	# The links talk until the joiner is in the host's lobby. Each machine has its own seats while it works.
	for i in 60:
		for side in 2:
			Seat.all.assign(seats[side])
			_links[side].poll()
			seats[side] = Seat.all.duplicate()
	_check(_links[1].state == LobbyLink.State.IN_LOBBY, "the joiner joins the host's lobby")
	Seat.all.assign(seats[0])
	_links[0].start(RandomNumberGenerator.new())
	for i in 10:
		Seat.all.assign(seats[1])
		_links[1].poll()
		seats[1] = Seat.all.duplicate()
	_check(_links[0].state == LobbyLink.State.STARTED and _links[1].state == LobbyLink.State.STARTED, "the host's start starts both links")
	# Both worlds share one Godot, so they share Seat.all. Each machine has one player, so one seat serves both.
	Seat.all.assign(seats[0])
	_host = _world(_links[0])
	_joiner = _world(_links[1])
	_started = Time.get_ticks_msec()


func _world(link: LobbyLink) -> World:
	var world: World = load("res://world.tscn").instantiate()
	# No words: only the lobby link makes this world play online.
	world.online_words = PackedStringArray()
	world.lobby_link = link
	root.add_child(world)
	return world


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _process(_delta: float) -> bool:
	_frames += 1
	match _phase:
		0:
			if _host.machine != null and _joiner.machine != null and _host._online_ready and _joiner._online_ready \
					and _host.game.players.size() == 2:
				_check_playing()
				_host.queue_free()
				_joiner.queue_free()
				_phase = 1
				_frames = 0
			elif Time.get_ticks_msec() - _started > WAIT_MSEC:
				_check(_host.machine != null and _joiner.machine != null, "both worlds play online from the lobby links")
				_check(false, "the joiner's world joins the host's world within %d ms" % WAIT_MSEC)
				_host.queue_free()
				_joiner.queue_free()
				_phase = 1
		1:
			if _frames >= 3:
				_check(_links.all(func(link: LobbyLink) -> bool: return link.state == LobbyLink.State.ENDED), "when the match ends, each world ends its lobby link")
				_check(_links.all(func(link: LobbyLink) -> bool: return link.lobby.players.size() == 1 and link.lobby.players[0].on_this_machine and link.lobby.online == "" and not link.lobby.shared_by_host), "then each lobby has only its own machine's player, and is not online")
				_finish()
	return false


func _check_playing() -> void:
	_check(_host.machine.is_host() and not _joiner.machine.is_host(), "the host's link makes a host, and the joiner's link makes a joiner")
	_check(_host.machine.connection == _links[0].connection and _joiner.machine.connection == _links[1].connection, "each world plays over its lobby link's connection")
	_check(_joiner.game.players.size() == 2 and _joiner.machine.player_number == 1, "the joiner's game has both players, and the joiner is player 2")


func _finish() -> void:
	Seat.all.clear()
	Seat.ensure_first()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
