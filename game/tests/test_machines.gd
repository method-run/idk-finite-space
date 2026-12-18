extends SceneTree
## Checks machines that play online, in one Godot without a window: a host and joiners, with the lag tool between
## them. The test moves the clock itself, so it runs faster than real time and gives the same result each time.
## Run from the repository root: npm test

var _failures := 0
var _started := false
## The time now, in milliseconds. Every lag tool in a test reads it.
var _now := 0.0


## A pilot that flies straight ahead at full thrust.
class AheadPilot extends Pilot:
	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3.FORWARD
		return command


## The physics space of the structures answers questions only once the tree runs, so the checks start on the first
## frame.
func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	Levels.current = _level_named("Asteroids")
	_test_a_joiner_joins_through_the_lag_tool()
	_test_lost_messages_ask_again_and_add_one_player()
	_test_each_machine_steps_its_own_game()
	_test_the_host_takes_up_to_four_players()
	_test_a_machine_ignores_bad_messages()
	Levels.current = 0
	Space.hole_strength = 0.0
	Space.ball_radius = 0.0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A joiner asks to join, and the host welcomes it. The welcome takes the time there and back that the lag tool adds,
## give or take the shake and one step of the host's game.
func _test_a_joiner_joins_through_the_lag_tool() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _play(2, lag, shake, 0.0, 1000.0)
		var host: Machine = machines[0]
		var joiner: Machine = machines[1]
		_check(joiner.is_playing(), "at %d ms of lag, the joiner joins" % lag)
		if joiner.is_playing():
			var took := joiner.started_msec
			_check(took >= lag - 2.0 * shake and took <= lag + 2.0 * shake + Machine.STEP_MSEC + 2.0,
					"at %d ms of lag, the joiner joins after about %d ms (%.1f ms)" % [lag, lag, took])
			_check(joiner.player_number == 1, "at %d ms of lag, the joiner is player 2" % lag)
			_check(joiner.game.players.size() == 2 and host.game.players.size() == 2,
					"at %d ms of lag, both machines have 2 players" % lag)
			_check(joiner.ship == joiner.game.players[1] and host.ship == host.game.players[0],
					"at %d ms of lag, each machine's player flies their own ship" % lag)
		_leave(machines)


## With half the messages lost, the joiner asks again until the host welcomes it. The host adds only one player for
## it, however often it asks.
func _test_lost_messages_ask_again_and_add_one_player() -> void:
	var machines := _play(2, 100.0, 10.0, 50.0, 3000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	_check(joiner.is_playing(), "with half the messages lost, the joiner joins")
	_check(joiner.asks > 1, "with half the messages lost, the joiner asks again (%d asks)" % joiner.asks)
	_check(host.game.players.size() == 2, "with half the messages lost, the host adds one player for the joiner (%d)"
			% host.game.players.size())
	_leave(machines)


## Each machine steps its own game, 60 times a second. On each machine, only its own player's ship flies: the other
## ship has no commands yet. The two games build the same rocks, each in its own physics space.
func _test_each_machine_steps_its_own_game() -> void:
	var machines := _play(2, 100.0, 10.0, 1.0, 2000.0, true)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	if not joiner.is_playing():
		_check(false, "the joiner joins, so that its game steps")
		_leave(machines)
		return
	_check(absi(host.game.step_number - 120) <= 1, "the host's game steps 60 times a second (%d steps in 2 s)"
			% host.game.step_number)
	var expected := int((2000.0 - joiner.started_msec) / Machine.STEP_MSEC)
	_check(absi(joiner.game.step_number - expected) <= 1, "the joiner's game steps 60 times a second from its start (%d steps, %d expected)"
			% [joiner.game.step_number, expected])
	var start_0 := host.game.players[0].position.distance_to(joiner.game.players[0].position)
	_check(_moved(host, 0) and not _moved(host, 1), "on the host, only the host's player's ship flies")
	_check(_moved(joiner, 1) and not _moved(joiner, 0), "on the joiner, only the joiner's player's ship flies")
	_check(start_0 > 1.0, "the host's ship is in a different place on each machine, until the commands arrive")
	_check(host.game.structures.balls == joiner.game.structures.balls, "both machines build the same rocks")
	_check(host.game.structures != joiner.game.structures and not host.game.structures.balls.is_empty(),
			"each machine has its own rocks")
	var rock: Vector4 = host.game.structures.balls[0]
	var from := Vector3(rock.x, rock.y, rock.z) + Vector3.UP * (rock.w + 20.0)
	var on_host := host.game.structures.first_hit(from, Vector3.DOWN, rock.w + 40.0)
	var on_joiner := joiner.game.structures.first_hit(from, Vector3.DOWN, rock.w + 40.0)
	_check(on_host < INF and absf(on_host - on_joiner) < 0.001, "a line meets the same rock on both machines (%.3f m, %.3f m)"
			% [on_host, on_joiner])
	_leave(machines)


## Five machines ask to play at once. The host takes the first three joiners whose hellos arrive, as players 2, 3,
## and 4. The fourth joiner gets no welcome, because the game is full.
func _test_the_host_takes_up_to_four_players() -> void:
	var machines := _play(5, 100.0, 10.0, 1.0, 2000.0)
	var host: Machine = machines[0]
	_check(host.game.players.size() == 4, "the host takes 4 players (%d)" % host.game.players.size())
	var numbers := []
	for joiner: Machine in machines.slice(1):
		if joiner.is_playing():
			numbers.append(joiner.player_number)
	numbers.sort()
	_check(numbers == [1, 2, 3], "three joiners play, as player numbers 1, 2, and 3, and one does not (%s)" % str(numbers))
	_leave(machines)


## A message from another game, or one that is broken, changes nothing and stops nothing.
func _test_a_machine_ignores_bad_messages() -> void:
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), Pilot.new(), 0.0)
	var joiner := Machine.join(root, network.join(), Pilot.new())
	var stranger := network.join()
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var bad: Array[PackedByteArray] = [
		PackedByteArray(),
		PackedByteArray([Machine.Kind.HELLO]),
		PackedByteArray([Machine.Kind.HELLO, Machine.VERSION + 1]),
		PackedByteArray([Machine.Kind.WELCOME, 0, 1, 2]),
		PackedByteArray([Machine.Kind.WELCOME, 200, 1, 2]),
		PackedByteArray([Machine.Kind.WELCOME, 0, 3, 2]),
		PackedByteArray([Machine.Kind.WELCOME, 0, 1, 9]),
		PackedByteArray([99, 1, 2, 3]),
	]
	for i in 200:
		var noise := PackedByteArray()
		for j in random.randi_range(0, 8):
			noise.append(random.randi_range(0, 255))
		bad.append(noise)
	for bytes in bad:
		stranger.send(Connection.EVERYONE, bytes)
	# The joiner does not tick, so it has not asked to join, and every message to it is a stray one.
	host.tick(100.0)
	joiner._read_messages(100.0)
	_check(host.game.players.size() == 1, "the host adds no player for a bad message (%d players)" % host.game.players.size())
	_check(not joiner.is_playing(), "a joiner does not start for a welcome from a machine that is not the host")
	# A welcome from the host itself, but with a player number out of range, does not start the joiner either.
	network._deliver(Connection.HOST, 1, PackedByteArray([Machine.Kind.WELCOME, 0, 5, 2]))
	joiner._read_messages(100.0)
	_check(not joiner.is_playing(), "a joiner does not start for a welcome that does not make sense")
	_leave([host, joiner])


## Starts a host and joiners on one local network, each joiner with a lag tool, and moves the clock on to until_msec,
## 1 ms at a time. Each lag tool has its own seed. Returns the host, then the joiners.
func _play(count: int, lag: float, shake: float, lost: float, until_msec: float, ahead := false) -> Array[Machine]:
	_now = 0.0
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var machines: Array[Machine] = []
	machines.append(Machine.host(root, network.join(), AheadPilot.new() if ahead else Pilot.new(), _now))
	for number in range(1, count):
		var link := Lag.new(network.join(), lag, shake, lost)
		link.clock = clock
		link.random.seed = number
		machines.append(Machine.join(root, link, AheadPilot.new() if ahead else Pilot.new()))
	while _now < until_msec:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
	return machines


## True when a player's ship has moved more than a metre from where it started, on this machine.
func _moved(machine: Machine, number: int) -> bool:
	var ship := machine.game.players[number]
	var start := Vector3(0.0, number * Game.START_SPACING, 0.0)
	if Levels.is_noodle():
		start += Game.NOODLE_START
	return Space.offset(Space.wrap(start), ship.position).length() > 1.0


func _leave(machines: Array) -> void:
	for machine: Machine in machines:
		machine.leave()


func _level_named(name: String) -> int:
	for number in Levels.ALL.size():
		if Levels.ALL[number]["name"] == name:
			return number
	return 0
