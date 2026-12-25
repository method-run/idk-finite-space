extends SceneTree
## Checks an online game as the players see it: a host's world and a joiner's world, in one Godot, linked over ENet
## on 127.0.0.1. It also checks the command-line words for an online game.
## Run from the repository root: npm test

## How long the worlds may take to link and start, in milliseconds.
const WAIT_MSEC := 4000

var _failures := 0
var _host: World
var _joiner: World
var _split: World
var _started := 0
var _phase := 0
var _frames := 0
var _bots_before := 0
var _level_before := 0
var _loads := 0


## Flies forward and turns, so that the host's game, which runs behind now, has each ship in another place than now.
class AheadPilot extends Pilot:
	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3.FORWARD
		command.turn = Vector3(0.0, 0.5, 0.0)
		return command


func _init() -> void:
	_test_the_words()
	Seat.all.clear()
	Seat.ensure_first()
	var port := _free_port()
	_check(port > 0, "a host can listen on a port of 127.0.0.1")
	if port == 0:
		_finish()
		return
	# The host listens only on 127.0.0.1, so that the computer's firewall does not ask about the test.
	_host = _world(["host", "bind=127.0.0.1", "port=%d" % port, "delay=1"])
	_joiner = _world(["join=127.0.0.1", "port=%d" % port])
	_started = Time.get_ticks_msec()


func _world(words: Array) -> World:
	var world: World = load("res://world.tscn").instantiate()
	world.online_words = PackedStringArray(words)
	world.load_again = _load_again.bind(world)
	root.add_child(world)
	return world


## Loads a world again with the same words, as the scene tree does for the next level.
func _load_again(world: World) -> void:
	var again := _world(Array(world.online_words))
	if world == _host:
		_host = again
	elif world == _joiner:
		_joiner = again
	_loads += 1
	world.queue_free()


func _check_next_level() -> void:
	var next := (_level_before + 1) % Levels.ALL.size()
	_check(_loads == 2, "the host's world and the joiner's world each load the next level (%d)" % _loads)
	_check(Levels.current == next and _host.machine.is_host() and not _joiner.machine.is_host(), "both worlds play the next level, and the host still hosts")
	_check(_joiner.machine.connection.machine() == 1, "the joiner keeps its connection")
	_check(_host.game.seat_of(_host.game.players[1]).kills == 4, "the joiner's player keeps their kills")


func _free_port() -> int:
	var random := RandomNumberGenerator.new()
	random.randomize()
	for i in 20:
		var port := random.randi_range(42000, 48000)
		var probe := EnetConnection.listen(port, "127.0.0.1")
		if probe != null:
			probe.close()
			return port
	return 0


func _process(_delta: float) -> bool:
	_frames += 1
	match _phase:
		0:
			if _host.machine != null and _joiner.machine != null and _host._online_ready and _joiner._online_ready \
					and _host.game.players.size() == 2:
				_phase = 1
				_frames = 0
				_check(_joiner._view_pilot(_joiner.views[0]) == _joiner.machine.player_pilot(), "the player's controls are the machine's pilot, not the ship's")
				for world in [_host, _joiner]:
					world.machine._pilot = AheadPilot.new()
			elif Time.get_ticks_msec() - _started > WAIT_MSEC:
				_check(false, "the joiner's world joins the host's world within %d ms" % WAIT_MSEC)
				_phase = 3
		1:
			# Some frames of play, so that pictures and commands flow both ways.
			if _frames >= 30:
				_check_playing()
				# The host's player chooses the next level. Every world loads it, over the same connections.
				_level_before = Levels.current
				_host.game.seat_of(_host.game.players[1]).kills = 4
				_host._next_level()
				_phase = 7
				_frames = 0
		7:
			if _host.machine != null and _joiner.machine != null and _host._online_ready and _joiner._online_ready \
					and _host.game.players.size() == 2 and _joiner.machine.is_playing() and _frames >= 30:
				_check_next_level()
				_phase = 2
				_frames = 0
			elif _frames > 600:
				_check(false, "both worlds go to the next level")
				_phase = 2
				_frames = 0
		2:
			# The host quits. The joiner's screen says so.
			if _frames == 1:
				_host.queue_free()
			elif _joiner._end_shown or _frames > 120:
				_check(_joiner._end_shown and _joiner.machine.ended == Machine.Ended.HOST_LEFT, "when the host quits, the joiner's screen says that the host left")
				_joiner.queue_free()
				_phase = 6
				_frames = 0
		6:
			if _frames >= 3:
				_phase = 3
		3:
			# A host whose machine has 2 players, with split screen.
			var port := _free_port()
			_split = _world(["host", "bind=127.0.0.1", "port=%d" % port, "players=2"])
			_phase = 4
			_frames = 0
		4:
			if _split._online_ready and _frames >= 3:
				_check_split_screen()
				_split.queue_free()
				_phase = 5
				_frames = 0
			elif _frames > 600:
				_check(false, "a host with 2 players starts")
				_phase = 5
		5:
			if _frames >= 3:
				_finish()
	return false


func _check_playing() -> void:
	var host := _host.machine
	var joiner := _joiner.machine
	_check(host.is_host() and not joiner.is_host(), "one world hosts, and the other joins")
	_check(host.thrust_delay == 1 and joiner.thrust_delay == 1, "the host's delay=1 sets the thrust delay on every machine")
	_check(_joiner.game.players.size() == 2 and joiner.player_number == 1, "the joiner's game has both players, and the joiner is player 2")
	_check(_host.views.size() == 1 and _joiner.views.size() == 1, "each world has one view: its own player's")
	_check(_host.views[0].ship == host.ship and _joiner.views[0].ship == joiner.ship and joiner.ship == _joiner.game.players[1], "each view follows its own player's ship")
	var host_ship := _host.game.players[0]
	_check(host_ship.transform.origin.distance_to(_host._true_places[0].origin) > 0.1, "the host's game runs behind now, so the host draws its ship ahead of its place in the game (%.2f m)" % host_ship.transform.origin.distance_to(_host._true_places[0].origin))
	for world in [_host, _joiner]:
		var machine: Machine = world.machine
		var drawn := true
		for i in world.game.players.size():
			drawn = drawn and world.game.players[i].transform.is_equal_approx(machine.now.drawn(i))
		_check(drawn, "between frames, the %s's world puts each ship where the machine draws it at now" % ("host" if machine.is_host() else "joiner"))
		_check(machine.now_bolts.is_inside_tree(), "the world draws the bolts at now")
		var its_world := _host if machine.is_host() else _joiner
		_check(not its_world.game.bolts.drawing.is_visible_in_tree(),
				"the %s's world does not draw its game's own bolts too, which run behind now on the host" % ("host" if machine.is_host() else "joiner"))
	_check(joiner.picture_step > 0, "the joiner gets pictures of the host's game")
	_check(not _host._host_note.visible and _host._host_note.text.contains("Build") and _host._port_opener == null, "a host on this computer alone asks no router, and hides its addresses once a player joins")
	_check(not _host.views[0].hud._slow.visible and not _joiner.views[0].hud._slow.visible and _host.views[0].hud._slow.get_parent() != null, "with no lag, no screen shows the slow connection mark")
	# The host's game deals the joiner's hit on the host's ship. The host has a view only for its own player.
	_host.game.body_hit.emit(_host.game.players[1], _host.game.players[0])
	_check(_host.views[0].hud.hit_bars._hits.is_empty(), "the host's world does not show the joiner's hit on the host's screen")
	joiner.hit_claimed.emit(joiner.player_number, 0)
	_check(_joiner.views[0].hud.hit_bars._hits.has(_joiner.game.players[0]), "the joiner's screen shows its own hit at once")
	_bots_before = Setup.bots
	_joiner._on_menu_chosen("bots", 1, _joiner.views[0])
	_check(Setup.bots == _bots_before, "online, a menu item that would change only this machine's game does nothing")
	var drones := _host.game.drones()
	var drawn_ahead := false
	var moved := false
	for i in drones.size():
		if drones[i].alive and not drones[i].retired:
			drawn_ahead = drones[i].transform.origin.is_equal_approx(drones[i].ahead(host.behind * Machine.STEP_MSEC / 1000.0).origin)
			moved = drones[i].transform.origin.distance_to(_host._true_drone_places[i].origin) > 0.001
			break
	_check(drawn_ahead and moved, "the host draws each drone ahead of its place in the game, at now")
	_check(_joiner.game.drones().size() == drones.size() and drones.size() > 0, "the joiner's world has the host's drones")
	# The ship's mirror at now: as if the host's ship had passed the wormhole at now, and not yet in the host's game.
	_host._put_ships_back()
	host.now.states[0].mirrored = true
	_host._draw_ships_at_now()
	_check(host_ship.mirrored, "the host's world draws its ship's mirror at now, so the view flips as the ship passes the wormhole")
	_host._put_ships_back()
	_check(not host_ship.mirrored, "before the game steps, the ship's mirror goes back to the game's")
	host.now.states[0].mirrored = false
	_host._draw_ships_at_now()
	_host._put_ships_back()
	_check(_host._true_drone_places.is_empty(), "before the game steps, each drone goes back to its place in the game")
	var true_place := _joiner._true_places[1] if _joiner._true_places.size() > 1 else Transform3D()
	_joiner._put_ships_back()
	_check(_joiner.game.players[1].transform == true_place, "before the game steps, each ship goes back to its place in the game")
	# The settings are the host's. One Godot holds both worlds, so they share Setup.
	var drones_before := Setup.drones
	_joiner._on_menu_chosen("drones", 1, _joiner.views[0])
	_check(Setup.drones == drones_before, "online, a joiner's menu does not change the drones")
	_host._on_menu_chosen("drones", 1, _host.views[0])
	_check(Setup.drones == drones_before + 1, "online, the host's menu changes the drones")
	_host._on_menu_chosen("drones", -1, _host.views[0])


## A machine with 2 players shows a view for each, and each view reads its own player's controls. The first controller
## that is pressed goes to player 1, who has none, and the next to player 2.
func _check_split_screen() -> void:
	var machine := _split.machine
	_check(machine.players == PackedInt32Array([0, 1]) and _split.game.players.size() == 2, "players=2 gives the host's machine players 1 and 2")
	_check(_split.views.size() == 2 and _split.views[0].ship == machine.ships[0] and _split.views[1].ship == machine.ships[1], "the world shows a view for each of the machine's players")
	var first := _split._view_pilot(_split.views[0])
	var second := _split._view_pilot(_split.views[1])
	_check(first != null and second != null and first != second and second == machine.pilot_of(machine.ships[1]), "each view reads its own player's controls")
	for device in [4, 5]:
		var press := InputEventJoypadButton.new()
		press.device = device
		press.button_index = JOY_BUTTON_A
		press.pressed = true
		_split._player_of_event(press)
	_check(first != null and second != null and first.device == 4 and second.device == 5, "the first controller pressed goes to player 1, and the next to player 2")


func _test_the_words() -> void:
	_check(Online.players(PackedStringArray(["players=2"])) == 2 and Online.players(PackedStringArray()) == 1 and Online.players(PackedStringArray(["players=9"])) == Screens.MOST_PLAYERS, "players=N sets how many players this machine has, up to 4")
	_check(not Online.wanted(PackedStringArray(["bots=2"])), "no online game without host or join")
	_check(Online.wanted(PackedStringArray(["host"])) and Online.hosting(PackedStringArray(["host"])), "host asks to host")
	var join := PackedStringArray(["join=192.168.1.20", "port=5000", "delay=9"])
	_check(Online.wanted(join) and not Online.hosting(join) and Online.address(join) == "192.168.1.20", "join=ADDRESS asks to join that address")
	_check(Online.port(join) == 5000 and Online.port(PackedStringArray(["port=x"])) == EnetConnection.PORT and Online.port(PackedStringArray(["port=70000"])) == EnetConnection.PORT, "port=N sets the port, and a bad port keeps the usual one")
	_check(Online.bind_address(join) == "*" and Online.bind_address(PackedStringArray(["bind=127.0.0.1"])) == "127.0.0.1", "a host listens on every network, unless bind=ADDRESS asks for one")
	_check(Online.thrust_delay(join) == Machine.MOST_THRUST_DELAY and Online.thrust_delay(PackedStringArray()) == Machine.THRUST_DELAY, "delay=N sets the thrust delay, no longer than the longest")
	var steam_host := PackedStringArray(["host", "steam"])
	var steam_join := PackedStringArray(["join=steam:109775241021355620"])
	_check(Online.over_steam(steam_host) and Online.hosting(steam_host) and not Online.over_steam(PackedStringArray(["host"])), "host steam asks to host over Steam, and host alone over ENet")
	_check(not Online.upnp_wanted(steam_host) and Online.upnp_wanted(PackedStringArray(["host"])), "a host over Steam asks no router to open a port")
	_check(Online.over_steam(steam_join) and Online.steam_lobby(steam_join) == 109775241021355620 and Online.steam_lobby(join) == 0, "join=steam:LOBBY asks to join that Steam lobby")
	var launched := PackedStringArray(["/game", "+connect_lobby", "109775241021355620", "--", "players=2"])
	_check(Online.invited_lobby(launched) == 109775241021355620 and Online.invited_lobby(PackedStringArray(["/game"])) == 0,
			"a game that Steam starts to join a friend knows the friend's lobby")
	_check(not Online.wanted(Online.command_line(launched, PackedStringArray(["players=2"]))),
			"and opens the start screen, which joins the lobby, not a match")
	_check(Online.command_line(PackedStringArray(["/game"]), PackedStringArray(["host"])) == PackedStringArray(["host"]), "with no Steam lobby, the command line stays as it is")
	_check(Online.failure_text(join).contains("192.168.1.20") and Online.failure_text(PackedStringArray(["host", "port=5000"])).contains("5000"), "a failed link says why")
	var lagged := Online.link(PackedStringArray(["join=127.0.0.1", "port=1", "lag=100"]))
	_check(lagged is Lag, "lag=100 puts the lag tool on the connection")
	if lagged != null:
		lagged.close()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _finish() -> void:
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
