extends SceneTree
## Checks machines that play online, in one Godot without a window: a host and joiners, with the lag tool between
## them. The test moves the clock itself, so it runs faster than real time and gives the same result each time.
## Run from the repository root: npm test

var _failures := 0
var _started := false
## The true time now, in milliseconds. Every lag tool in a test reads it.
var _now := 0.0
## How far each machine's own clock is from the true time, in milliseconds, and how much faster it runs: 0.001 is
## 0.1 % faster. Real clocks are about 0.005 % apart. Real machines' clocks start at different times, and run at slightly different speeds.
var _offsets: Array[float] = []
var _drifts: Array[float] = []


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
	_test_every_machine_shows_the_same_step()
	_test_the_host_clock_follows_the_quickest_answer()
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
	var since_join := ceili((2000.0 - joiner.started_msec) / Machine.STEP_MSEC)
	_check(joiner.steps_made <= since_join + 1, "the joiner's game makes only the steps since it joined (%d, %d since it joined)"
			% [joiner.steps_made, since_join])
	_check(absi(joiner.game.step_number - host.game.step_number) <= 1,
			"the joiner's game starts at the host's step, and keeps up (%d steps, the host's %d)"
			% [joiner.game.step_number, host.game.step_number])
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


## Every machine shows the same step at the same moment, at 0 to 150 ms of lag, with shake and lost messages. The
## joiners' own clocks start at other times, and run 0.1 % faster or slower. Each joiner measures its lag. Its copy of the
## host's clock never goes back, and never runs more than 2 % fast or slow, past its own clock's error.
func _test_every_machine_shows_the_same_step() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(3, lag, shake, 1.0, false, [0.0, 123456.7, -98765.4], [0.0, 0.001, -0.001])
		_run(machines, 1500.0)
		var worst_step := 0
		var worst_error := 0.0
		var backward := false
		var fastest := 0.0
		var slowest := INF
		var last: Array[float] = [0.0, -INF, -INF]
		for i in 8000:
			_now += 1.0
			for number in machines.size():
				var machine := machines[number]
				machine.tick(_local(number))
				if number == 0:
					continue
				var shown := machine.host_time(_local(number))
				worst_error = maxf(worst_error, absf(shown - machines[0].host_time(_local(0))))
				worst_step = maxi(worst_step, absi(machine.step_now - machines[0].step_now))
				if last[number] > -INF:
					var speed := shown - last[number]
					backward = backward or speed < 0.0
					fastest = maxf(fastest, speed)
					slowest = minf(slowest, speed)
				last[number] = shown
		_check(machines[1].is_playing() and machines[2].is_playing(), "at %d ms of lag, both joiners join" % lag)
		_check(worst_step <= 1, "at %d ms of lag, every machine shows the same step, give or take one (%d at worst)"
				% [lag, worst_step])
		# Within half a step, so that every machine shows the same step for nearly all of it.
		_check(worst_error <= Machine.STEP_MSEC / 2.0, "at %d ms of lag, the joiners' clocks are within half a step of the host's (%.2f ms at worst)"
				% [lag, worst_error])
		_check(not backward, "at %d ms of lag, the joiners' clocks never go back" % lag)
		_check(fastest <= 1.0 + 0.001 + HostClock.MOST_SPEED_CHANGE + 0.0001 and slowest >= 1.0 - 0.001 - HostClock.MOST_SPEED_CHANGE - 0.0001,
				"at %d ms of lag, the joiners' clocks change speed by 2 %% at most, and do not jump (%.4f to %.4f ms a ms)"
				% [lag, slowest, fastest])
		for number in [1, 2]:
			var measured: float = machines[number].clock.lag_msec / (1.0 + _drifts[number])
			_check(absf(measured - lag) <= 2.0 * shake + 2.0, "at %d ms of lag, joiner %d measures its lag (%.1f ms)"
					% [lag, number, measured])
		_leave(machines)


## The clock follows the answer with the shortest time there and back, because shake only makes a message slower.
## The first answer sets the clock at once. After that, it moves 2 % faster or slower at most, and jumps only for an
## error of more than half a second.
func _test_the_host_clock_follows_the_quickest_answer() -> void:
	var clock := HostClock.new()
	_check(not clock.is_set(), "a new host clock is not set")
	# The host's clock is 1000 ms ahead. Each answer is 40 ms there and back, plus a delay on the way back.
	clock.add_answer(0.0, 1020.0 + 30.0, 70.0)
	_check(clock.is_set() and absf(clock.host_time(70.0) - (70.0 + 1000.0 + 15.0)) < 0.001,
			"the first answer sets the clock at once, from the middle of the trip (%.2f)" % clock.host_time(70.0))
	# A quicker answer says that the host is only 1000 ms ahead. In 70 ms, the clock may move 2 % of that: 1.4 ms.
	clock.add_answer(100.0, 1120.0, 140.0)
	_check(absf(clock.host_time(140.0) - (1140.0 + 15.0 - 1.4)) < 0.001,
			"a quicker answer moves the clock by 2 %% of the time that passed, and no more (%.2f)" % clock.host_time(140.0))
	_check(absf(clock.host_time(1140.0) - 2140.0) < 0.001,
			"the clock moves to the quicker answer over time (%.2f)" % clock.host_time(1140.0))
	clock.add_answer(1200.0, 2400.0 + 500.0, 1400.0)
	_check(absf(clock.host_time(1400.0) - 2400.0) < 0.001, "a slower answer does not move the clock (%.2f)" % clock.host_time(1400.0))
	_check(absf(clock.lag_msec - 70.0) < 0.001, "the lag is the middle of the times there and back (%.1f)" % clock.lag_msec)
	var jumped := HostClock.new()
	jumped.add_answer(0.0, 1000.0, 0.0)
	for i in HostClock.ANSWERS:
		jumped.add_answer(100.0 + i, 3100.0 + i, 100.0 + i)
	_check(absf(jumped.host_time(200.0) - 3200.0) < 0.001, "an error of 2 s makes the clock jump (%.2f)" % jumped.host_time(200.0))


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
		PackedByteArray([Machine.Kind.HELLO, Machine.VERSION]),
		_sized([Machine.Kind.HELLO, Machine.VERSION + 1], Machine.HELLO_SIZE),
		_sized([Machine.Kind.HELLO, Machine.VERSION, 0, 0, 0, 0, 0, 0, 0xf0, 0x7f], Machine.HELLO_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 1, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 200, 1, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 3, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 1, 9], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WHAT_TIME], Machine.WHAT_TIME_SIZE),
		_sized([Machine.Kind.TIME], Machine.TIME_SIZE),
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
	# A welcome from the host itself, but with a player number out of range, or with a time from the future, does not
	# start the joiner either.
	network._deliver(Connection.HOST, 1, _sized([Machine.Kind.WELCOME, 0, 5, 2], Machine.WELCOME_SIZE))
	var future := _sized([Machine.Kind.WELCOME, 0, 1, 2], Machine.WELCOME_SIZE)
	future.encode_double(4, 500.0)
	network._deliver(Connection.HOST, 1, future)
	var old := _sized([Machine.Kind.WELCOME, 0, 1, 2], Machine.WELCOME_SIZE)
	old.encode_double(4, 100.0 - Machine.OLDEST_ANSWER_MSEC - 1.0)
	network._deliver(Connection.HOST, 1, old)
	joiner._read_messages(100.0)
	_check(not joiner.is_playing(), "a joiner does not start for a welcome that does not make sense")
	_check(not joiner.clock.is_set(), "a welcome that does not make sense does not set the joiner's clock")
	_leave([host, joiner])


## Starts a host and joiners, and moves the true time on to until_msec. See _start_play().
func _play(count: int, lag: float, shake: float, lost: float, until_msec: float, ahead := false) -> Array[Machine]:
	var machines := _start_play(count, lag, shake, lost, ahead)
	_run(machines, until_msec)
	return machines


## Starts a host and joiners on one local network, each joiner with a lag tool with its own seed. Each machine's own
## clock is offsets[number] from the true time, and runs drifts[number] faster. Returns the host, then the joiners.
func _start_play(count: int, lag: float, shake: float, lost: float, ahead := false, offsets: Array[float] = [],
		drifts: Array[float] = []) -> Array[Machine]:
	_now = 0.0
	_offsets.assign(offsets)
	_drifts.assign(drifts)
	_offsets.resize(count)
	_drifts.resize(count)
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var machines: Array[Machine] = []
	machines.append(Machine.host(root, network.join(), AheadPilot.new() if ahead else Pilot.new(), _local(0)))
	for number in range(1, count):
		var link := Lag.new(network.join(), lag, shake, lost)
		link.clock = clock
		link.random.seed = number
		machines.append(Machine.join(root, link, AheadPilot.new() if ahead else Pilot.new()))
	return machines


## Moves the true time on to until_msec, 1 ms at a time. Each machine ticks with its own clock.
func _run(machines: Array[Machine], until_msec: float) -> void:
	while _now < until_msec:
		_now += 1.0
		for number in machines.size():
			machines[number].tick(_local(number))


## A machine's own time, by its own clock, at the true time now.
func _local(number: int) -> float:
	return _now * (1.0 + _drifts[number]) + _offsets[number]


## Bytes that start with these, filled with zeros to size.
func _sized(start: Array, size: int) -> PackedByteArray:
	var bytes := PackedByteArray(start)
	bytes.resize(size)
	return bytes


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
