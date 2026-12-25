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
## The thrust delay of the host that _start_play() starts.
var _thrust_delay := Machine.THRUST_DELAY
## How long the test waits for the Mine's rock to bake, in milliseconds.
const BAKE_WAIT_MSEC := 20000
## A host and a joiner that wait for the Mine's rock to bake.
var _rock_machines: Array[Machine] = []
var _waited_since := 0
const STEP := Machine.STEP_MSEC
## The most that a machine may draw another ship from where the host's game puts it, in metres, by lag in ms: at
## most, and on average. The pilots change every part of their command each step, and the thrust delay is 2 steps.
## The test measures 0.0002, 0.006, and 0.033 m on average at 50, 100, and 150 ms. With no thrust delay, it measures
## 0.005, 0.026, and 0.082 m. With no thrust delay and an empty command in place of each guess, 0.034, 0.123, and
## 0.282 m.
const OTHER_SHIP_ERROR := {0.0: 0.001, 50.0: 0.05, 100.0: 0.25, 150.0: 1.0}
const OTHER_SHIP_AVERAGE_ERROR := {0.0: 0.001, 50.0: 0.003, 100.0: 0.015, 150.0: 0.07}


## A pilot that flies straight ahead at full thrust.
## A pilot that notes how the ship's mirror stands each time the machine reads it, against the mirror at now, and
## swaps its controls as a player's pilot does.
class MirrorPilot extends Pilot:
	var machine: Machine
	var reads := 0
	var behind_now := 0
	var mirrored_reads := 0

	func read(ship: Ship) -> ShipCommand:
		reads += 1
		if ship.mirrored != machine.now.states[machine.player_number].mirrored:
			behind_now += 1
		if ship.mirrored:
			mirrored_reads += 1
		var command := ShipCommand.new()
		command.turn = Vector3(0.0, 0.5, 0.0)
		if ship.mirrored:
			PlayerPilot.mirror(command)
		return command


## A pilot that burns its afterburner while burn is true, and turns, so that its ship lays a curved ribbon.
class BurnPilot extends Pilot:
	var burn := true

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3.FORWARD
		command.boost = burn
		command.turn = Vector3(0.0, 0.6, 0.0)
		return command


class AheadPilot extends Pilot:
	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = Vector3.FORWARD
		return command


## A pilot that changes every part of its command each step, by amounts that a message must round.
class WanderPilot extends Pilot:
	var _count := 0
	var _start := 0.0

	func _init(start: float) -> void:
		_start = start

	func read(_ship: Ship) -> ShipCommand:
		_count += 1
		var t := _start + _count * 0.13
		var command := ShipCommand.new()
		command.thrust = Vector3(sin(t), cos(t * 0.7), -absf(sin(t * 0.3)))
		command.turn = Vector3(sin(t * 1.3) * 0.5, cos(t * 0.9) * 0.3, sin(t * 0.5) * 0.2)
		command.fire = _count % 7 < 3
		command.boost = _count % 50 < 10
		command.hue = sin(t * 0.2)
		return command


## A pilot like WanderPilot that never fires, so that no ship hits another.
class CalmWanderPilot extends WanderPilot:
	func read(ship: Ship) -> ShipCommand:
		var command := super.read(ship)
		command.fire = false
		return command


## A pilot that slides sideways, rolls, and boosts, on a pattern. Each player's ship starts at its own place, so the
## ships with this pilot do not meet in the test's few seconds. It does not fire, so that no bolt hits another ship:
## each machine's game would see a different hit.
##
## It waits half a second before it moves. The host's game hears a joiner's first commands only after the host's game
## has made those steps, because the host does not know the joiner's lag yet. See the plan, "The host's game runs
## behind now".
class FormationPilot extends Pilot:
	var _count := 0

	func read(_ship: Ship) -> ShipCommand:
		_count += 1
		var command := ShipCommand.new()
		if _count <= 30:
			return command
		var t := _count * 0.05
		command.thrust = Vector3(0.6 + 0.4 * sin(t), 0.0, 0.0)
		command.turn = Vector3(0.0, 0.0, sin(t * 0.7) * 0.3)
		command.boost = _count % 120 < 30
		command.hue = 0.3
		return command


## The machines play in the Mine. Godot bakes the Mine's rock once a game is in the tree, so the rock is there only from
## the second frame. The checks of the messages run in the first frame, so their ships fly without the rock. The check
## of the rock on each machine waits for it.
##
## The physics space of the structures answers questions only once the tree runs, so the checks start on the first
## frame.
func _process(_delta: float) -> bool:
	if _started:
		return _check_rock_when_baked()
	_started = true
	Levels.current = _level_named("Mine")
	# No drones, but in the drone tests. See below.
	Setup.drones = 0
	_test_a_joiner_joins_through_the_lag_tool()
	_test_lost_messages_ask_again_and_add_one_player()
	_test_a_joiner_joins_when_the_first_messages_wait_for_the_link()
	_test_every_machine_waits_to_get_ready()
	_test_long_frames_at_the_start_do_not_look_slow()
	_test_slow_frames_do_not_make_the_network_look_slow()
	_test_each_machine_steps_its_own_game()
	_test_every_machine_shows_the_same_step()
	_test_the_host_clock_follows_the_quickest_answer()
	_test_the_host_takes_up_to_four_players()
	_test_a_machine_ignores_bad_messages()
	_test_a_command_fits_in_a_message()
	_test_a_machine_keeps_commands_in_any_order()
	_test_every_machine_gets_every_command()
	_test_joiners_that_link_directly_get_commands_sooner()
	_test_commands_come_only_from_their_player()
	_test_a_ship_state_fits_in_a_picture()
	_test_the_host_game_flies_each_ship_as_its_player_does()
	_test_lost_messages_make_few_guesses()
	_test_a_joiner_ignores_bad_pictures()
	_test_every_machine_draws_every_ship_at_now()
	_test_a_correction_blends_and_a_long_move_jumps()
	_test_drawing_four_ships_at_now_is_quick()
	_test_thrust_waits_and_aim_does_not()
	_test_every_machine_has_the_host_thrust_delay()
	_test_a_ship_thrusts_after_the_thrust_delay()
	_test_every_machine_flies_every_bolt_at_now()
	_test_hits_count_as_the_shooter_sees_them()
	_test_the_lock_aims_from_the_ships_at_now()
	_test_the_host_refuses_bad_hits()
	_test_circling_ships_see_each_other_near_their_true_places()
	_test_a_joiner_takes_health_and_deaths_from_the_host()
	# Drones bump ships, and their messages take the lag tool's random draws. Only the drone tests have drones, so that
	# the others measure what they were made for.
	Setup.drones = -1
	_test_every_machine_moves_each_drone_the_same_way()
	_test_a_joiner_takes_drone_deaths_and_dings_from_the_host()
	_test_the_host_retires_the_same_drones_on_every_machine()
	_test_shards_hurt_ships_in_the_host_game()
	Setup.drones = 0
	_test_every_machine_has_the_host_ribbons()
	_test_a_bolt_at_now_loses_to_a_ribbon()
	_test_the_controls_flip_as_the_ship_passes_the_wormhole_at_now()
	_test_a_ribbon_does_not_run_on_across_a_jump()
	_test_a_joiner_draws_its_ship_held_back_by_a_hue_wall()
	_test_a_machine_with_two_players()
	_test_four_machines_know_every_player()
	_test_the_game_pauses_on_every_machine()
	_test_machines_leave_and_are_dropped()
	_test_a_joiner_hears_that_the_host_left()
	_test_every_machine_knows_who_is_slow()
	_test_the_host_refuses_another_build()
	_test_every_machine_seats_each_player_as_they_chose()
	_test_every_machine_shows_the_host_match()
	_test_the_lives_rule_online()
	_test_a_player_changes_colour_and_handicap_in_the_menu()
	_test_every_machine_goes_to_the_next_level()
	_rock_machines = _play(2, 0.0, 0.0, 0.0, 1000.0)
	_waited_since = Time.get_ticks_msec()
	return false


## Checks the rock on each machine once both have baked it, and then ends the test.
func _check_rock_when_baked() -> bool:
	var host: Machine = _rock_machines[0]
	var joiner: Machine = _rock_machines[1]
	var baked := joiner.is_playing() and host.game._interior_baked and joiner.game._interior_baked
	if not baked and Time.get_ticks_msec() - _waited_since < BAKE_WAIT_MSEC:
		return false
	_check(baked, "the Mine's rock bakes on both machines")
	if baked:
		_test_each_machine_has_its_own_rock(host, joiner)
	_leave(_rock_machines)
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


## A connection that holds what this machine sends until the time ready_at, as Steam does while it sets up a link.
class SettingUp extends Connection:
	var ready_at := 0.0
	var clock: Callable
	var _inner: Connection
	var _held: Array = []

	func _init(inner: Connection, ready_msec: float, time: Callable) -> void:
		_inner = inner
		ready_at = ready_msec
		clock = time

	func machine() -> int:
		return _inner.machine()

	func links_every_machine() -> bool:
		return _inner.links_every_machine()

	func send(to: int, bytes: PackedByteArray) -> void:
		_held.append([to, bytes])
		if clock.call() >= ready_at:
			for each: Array in _held:
				_inner.send(each[0], each[1])
			_held.clear()

	func receive() -> Array[Connection.Message]:
		return _inner.receive()

	func close() -> void:
		_inner.close()


## The joiner's messages wait 1 s for the link, as the first messages do over Steam. The first welcomes then answer
## old hellos, and look slow. The joiner waits for the welcome of a newer hello, and the host does not refuse it.
func _test_a_joiner_joins_when_the_first_messages_wait_for_the_link() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), Pilot.new(), 0.0)
	var link := Lag.new(SettingUp.new(network.join(), 1000.0, func() -> float: return _now), 20.0, 0.0, 0.0)
	link.clock = func() -> float: return _now
	var joiner := Machine.join(root, link, Pilot.new())
	var machines: Array[Machine] = [host, joiner]
	_run_on(machines, 4000.0)
	_check(joiner.is_playing() and joiner.ended == Machine.Ended.NONE,
			"a joiner whose first messages wait 1 s for the link joins, and the host does not refuse it (%d)" % joiner.ended)
	_check(joiner.clock.longest_trip_msec < Machine.SLOW_TRIP_MSEC,
			"its longest time there and back leaves out the wait for the link (%.0f ms)" % joiner.clock.longest_trip_msec)
	_check(host.game.players.size() == 2, "the host has 2 players (%d)" % host.game.players.size())
	_leave(machines)


## At the start of a level, the game stands still at step 0 until every machine draws steadily. The host waits for a
## joiner that joins meanwhile, and for one it expects, but not past Machine.GETTING_READY_MSEC.
func _test_every_machine_waits_to_get_ready() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), Pilot.new(), 0.0)
	var joiner_link := network.join()
	host.wait_until_ready([joiner_link.machine()], 0.0)
	var joiner := Machine.join(root, joiner_link, AheadPilot.new())
	var machines: Array[Machine] = [host, joiner]
	host.settled = true
	_run_on(machines, 3000.0)
	_check(joiner.is_playing() and host.step_now == 0 and joiner.step_now == 0 and host.game.step_number <= 0,
			"while the joiner is not ready, the game stands still at step 0 (%d, %d)" % [host.step_now, joiner.step_now])
	_check(host.is_getting_ready() and joiner.is_getting_ready() and joiner.is_paused(),
			"and both machines show that they get ready")
	joiner.settled = true
	_run_on(machines, 4000.0)
	_check(not host.is_getting_ready() and not joiner.is_getting_ready(), "when the joiner is ready, the wait ends")
	_check(host.step_now > 30 and joiner.step_now > 30 and joiner.ended == Machine.Ended.NONE,
			"and the game goes on (%d, %d)" % [host.step_now, joiner.step_now])
	_leave(machines)

	# A machine that the host expects, but that never comes, holds the game only until the wait's time is over.
	_now = 0.0
	network = LocalNetwork.new()
	host = Machine.host(root, network.join(), Pilot.new(), 0.0)
	host.wait_until_ready([5], 0.0)
	host.settled = true
	machines = [host]
	_run_on(machines, Machine.GETTING_READY_MSEC - 100.0)
	_check(host.step_now == 0 and host.is_getting_ready(), "the host waits for a machine that it expects")
	_run_on(machines, Machine.GETTING_READY_MSEC + 1000.0)
	_check(not host.is_getting_ready() and host.step_now > 30, "but only for %.0f s" % (Machine.GETTING_READY_MSEC / 1000.0))
	_leave(machines)


## As a match starts, each machine builds the level and draws its first frames, which can take hundreds of ms each.
## A message that arrives during a long frame waits for the next frame, so its time there and back looks long. Those
## times say nothing about the connection, so the host does not refuse a joiner for them. First the joiner's frames
## are long for 1.5 s after it starts, then the host's.
func _test_long_frames_at_the_start_do_not_look_slow() -> void:
	for slow_machine in [1, 0]:
		_now = 0.0
		var network := LocalNetwork.new()
		var host := Machine.host(root, network.join(), Pilot.new(), 0.0)
		# No lag tool: it sends a machine's messages only when that machine reads its own, so a long frame would hold
		# them. ENet and Steam send at once.
		var joiner := Machine.join(root, network.join(), Pilot.new())
		var machines: Array[Machine] = [host, joiner]
		var hitch_from := INF
		var last_tick := [0.0, 0.0]
		while _now < 5000.0:
			_now += 1.0
			if hitch_from == INF and joiner.is_playing():
				hitch_from = _now
			for number in 2:
				var hitching: bool = number == slow_machine and _now >= hitch_from and _now < hitch_from + 1500.0
				if not hitching or _now - float(last_tick[number]) >= 300.0:
					machines[number].tick(_now)
					last_tick[number] = _now
		var who := "joiner" if slow_machine == 1 else "host"
		_check(joiner.is_playing() and joiner.ended == Machine.Ended.NONE,
				"with long frames on the %s as the match starts, the host does not refuse the joiner (%d)" % [who, joiner.ended])
		_check(joiner.clock.longest_trip_msec < Machine.SLOW_TRIP_MSEC,
				"and the joiner's longest time there and back leaves out the long frames (%.0f ms)" % joiner.clock.longest_trip_msec)
		_leave(machines)


## Both machines draw slowly, with frames just shorter than Machine.LONG_FRAME_MSEC, for the whole game. A message
## waits for a frame on each machine, so each time there and back is long. But the network is quick, so the host does
## not refuse the joiner, and no player looks slow.
func _test_slow_frames_do_not_make_the_network_look_slow() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), Pilot.new(), 0.0)
	var joiner := Machine.join(root, network.join(), Pilot.new())
	var machines: Array[Machine] = [host, joiner]
	var frame := Machine.LONG_FRAME_MSEC - 10.0
	var longest := 0.0
	var marked := false
	while _now < 8000.0:
		_now += 1.0
		if fmod(_now, frame) == 0.0:
			host.tick(_now)
		if fmod(_now, frame - 7.0) == 0.0:
			joiner.tick(_now)
		longest = maxf(longest, joiner.clock.longest_trip_msec)
		if joiner.is_playing() and host.game.players.size() > 1:
			marked = marked or host.is_slow(1)
	_check(longest >= Machine.SLOW_MARK_MSEC, "with slow frames, the times there and back are long (%.0f ms)" % longest)
	_check(joiner.is_playing() and joiner.ended == Machine.Ended.NONE,
			"with slow frames and a quick network, the host does not refuse the joiner (%d)" % joiner.ended)
	_check(not marked, "and the joiner's player never looks slow")
	_check(joiner.clock.network_trip_msec < Machine.SLOW_MARK_MSEC,
			"the network's time there and back leaves out the frames (%.0f ms)" % joiner.clock.network_trip_msec)
	_leave(machines)


## Each machine steps 60 times a second. The host's game runs behind now, and the joiner's game runs at now. Every ship
## flies on every machine, with its player's commands.
func _test_each_machine_steps_its_own_game() -> void:
	var machines := _play(2, 100.0, 10.0, 1.0, 2000.0, true)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	if not joiner.is_playing():
		_check(false, "the joiner joins, so that its game steps")
		_leave(machines)
		return
	_check(absi(host.step_now - 120) <= 1, "the host steps 60 times a second (%d steps in 2 s)" % host.step_now)
	_check(host.game.step_number == host.step_now - host.behind and host.behind > Machine.HOST_EXTRA_STEPS,
			"the host's game runs %d steps behind now (%d, now %d)" % [host.behind, host.game.step_number, host.step_now])
	var since_join := ceili((2000.0 - joiner.started_msec) / Machine.STEP_MSEC)
	_check(joiner.steps_made <= since_join + 1, "the joiner's game makes only the steps since it joined (%d, %d since it joined)"
			% [joiner.steps_made, since_join])
	_check(absi(joiner.step_now - host.step_now) <= 1 and joiner.game.step_number == joiner.step_now,
			"the joiner starts at the host's step, keeps up, and runs its game at now (%d steps, the host's %d)"
			% [joiner.game.step_number, host.step_now])
	_check(_moved(host, 0) and _moved(host, 1) and _moved(joiner, 0) and _moved(joiner, 1),
			"every ship flies on every machine, with its player's commands")
	_leave(machines)


## Each machine's game has its own rock, in its own physics space, and both are the same.
func _test_each_machine_has_its_own_rock(host: Machine, joiner: Machine) -> void:
	_check(host.game.structures != joiner.game.structures and host.game.structures.count > 0
			and host.game.structures.count == joiner.game.structures.count, "each machine has its own rock, and both are the same")
	for spawn in host.game.interior.spawns:
		var ahead := -spawn.basis.z
		var on_host := host.game.structures.first_hit(spawn.origin, ahead, 1000.0)
		var on_joiner := joiner.game.structures.first_hit(spawn.origin, ahead, 1000.0)
		_check(on_host < INF and absf(on_host - on_joiner) < 0.001,
				"a line from a start meets the same wall on both machines (%.3f m, %.3f m)" % [on_host, on_joiner])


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
		# A hello that brings no player.
		_sized([Machine.Kind.HELLO, Machine.VERSION], Machine.HELLO_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 1, 1, 255, 255, 255, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 200, 1, 1, 255, 255, 255, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 1, 3, 255, 255, 255, 2], Machine.WELCOME_SIZE),
		_sized([Machine.Kind.WELCOME, 0, 1, 1, 255, 255, 255, 9], Machine.WELCOME_SIZE),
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
	# A welcome from the host itself, but with a player number out of range, a time from the future, or a thrust delay
	# that is too long, does not start the joiner either.
	network._deliver(Connection.HOST, 1, _sized([Machine.Kind.WELCOME, 0, 1, 5, 255, 255, 255, 2], Machine.WELCOME_SIZE))
	var future := _sized([Machine.Kind.WELCOME, 0, 1, 1, 255, 255, 255, 2], Machine.WELCOME_SIZE)
	future.encode_double(9, 500.0)
	network._deliver(Connection.HOST, 1, future)
	var old := _sized([Machine.Kind.WELCOME, 0, 1, 1, 255, 255, 255, 2], Machine.WELCOME_SIZE)
	old.encode_double(9, 100.0 - Machine.OLDEST_ANSWER_MSEC - 1.0)
	network._deliver(Connection.HOST, 1, old)
	var slow := _sized([Machine.Kind.WELCOME, 0, 1, 1, 255, 255, 255, 2, Machine.MOST_THRUST_DELAY + 1], Machine.WELCOME_SIZE)
	slow.encode_double(9, 90.0)
	network._deliver(Connection.HOST, 1, slow)
	# A welcome for 2 players, to a joiner that brings 1.
	var two := _sized([Machine.Kind.WELCOME, 0, 2, 1, 2, 255, 255, 3], Machine.WELCOME_SIZE)
	two.encode_double(9, 90.0)
	network._deliver(Connection.HOST, 1, two)
	joiner._read_messages(100.0)
	_check(not joiner.is_playing(), "a joiner does not start for a welcome that does not make sense")
	_check(not joiner.clock.is_set(), "a welcome that does not make sense does not set the joiner's clock")
	_leave([host, joiner])


## Starts a host and joiners, and moves the true time on to until_msec. See _start_play().
## A command rounds to steps of 1/127, and packs into 8 bytes and back without a change. So a ship flies with the same
## command on every machine.
func _test_a_command_fits_in_a_message() -> void:
	var command := ShipCommand.new()
	command.thrust = Vector3(0.1234, -1.5, 0.5)
	command.turn = Vector3(-0.333, 1.0, 0.0001)
	command.hue = 0.77
	command.fire = true
	var rounded := ShipCommand.new()
	rounded.take(command)
	rounded.round_for_message()
	_check(not rounded.equals(command), "rounding changes a command that a message can not carry")
	_check(rounded.thrust.y == -1.0, "rounding keeps each axis from -1 to 1")
	var again := ShipCommand.new()
	again.take(rounded)
	again.round_for_message()
	_check(again.equals(rounded), "a rounded command does not change when it is rounded again")
	var bytes := PackedByteArray()
	bytes.resize(2 + ShipCommand.PACKED_SIZE)
	rounded.pack_into(bytes, 2)
	var read := ShipCommand.new()
	_check(read.unpack_from(bytes, 2) and read.equals(rounded), "a rounded command packs and unpacks without a change")
	rounded.fire = false
	rounded.boost = true
	rounded.pack_into(bytes, 2)
	_check(read.unpack_from(bytes, 2) and read.equals(rounded), "the afterburner packs and unpacks")
	var kept := ShipCommand.new()
	kept.take(read)
	for broken in [[9, 4], [3, 0x80]]:
		var bad := bytes.duplicate()
		bad[broken[0]] = broken[1]
		_check(not read.unpack_from(bad, 2) and read.equals(kept), "bytes that make no command change nothing (%s)" % [broken])
	_check(not read.unpack_from(bytes, 3), "a command must fit in the message")


## A machine keeps each command by its step number, however late, twice, or out of order it comes, for a second.
func _test_a_machine_keeps_commands_in_any_order() -> void:
	var known := KnownCommands.new()
	var command := ShipCommand.new()
	for number in [5, 3, 5, 4, 7]:
		command.hue = number / 100.0
		known.put(number, command)
	_check(known.newest == 7, "the newest known step is 7 (%d)" % known.newest)
	_check(known.at(4) != null and known.at(4).hue == 0.04, "a late command is kept by its step")
	_check(known.at(6) == null and known.at(8) == null and known.at(2) == null, "an unknown step has no command")
	_check(known.known_up_to(3) == 5, "every command is known from step 3 to step 5 (%d)" % known.known_up_to(3))
	known.put(7 + KnownCommands.ROOM, command)
	_check(known.at(7) == null, "a step older than the room holds is forgotten")
	known.put(5, command)
	_check(known.at(5) == null, "a command older than the room holds is not kept")


## Every machine gets every command of every other player, through lag, shake, and lost messages. The commands it gets
## are the ones that each player's ship flew with. So no step loses a command, and no command changes.
func _test_every_machine_gets_every_command() -> void:
	# Checks the commands of a step this many steps after it: long enough for a message at the most lag.
	const LATE := 20
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(3, lag, shake, 10.0, false, [], [], true)
		# What each player's machine sent, by player and step. The ship flies with its thrust a few steps later.
		var flown: Array[Dictionary] = [{}, {}, {}]
		var checked := 0
		var wrong := 0
		var most_late := 0
		var most_late_host := 0
		while _now < 4000.0:
			_now += 1.0
			for number in machines.size():
				machines[number].tick(_local(number))
			for machine in machines:
				if not machine.is_playing():
					continue
				var sent := machine.commands[machine.player_number]
				for number in range(maxi(sent.newest - 3, 0), sent.newest + 1):
					if sent.at(number) != null and not flown[machine.player_number].has(number):
						var copy := ShipCommand.new()
						copy.take(sent.at(number))
						flown[machine.player_number][number] = copy
			if fmod(_now, STEP) >= 1.0 or _now < 1500.0:
				continue
			for machine in machines:
				# A joiner does not know the players who joined after it, for now. The host and the last joiner know them all.
				for player in machine.commands.size():
					if player == machine.player_number:
						continue
					var number := machine.step_now - LATE
					var known := machine.commands[player].at(number)
					checked += 1
					if known == null or not (flown[player][number] as ShipCommand).equals(known):
						wrong += 1
					var late := machine.step_now - machine.commands[player].newest
					if machine.is_host():
						most_late_host = maxi(most_late_host, _waits_for(machine, player, LATE))
					else:
						most_late = maxi(most_late, late)
		_check(checked > 700 and wrong == 0, "at %d ms of lag, every machine gets every command, %d steps late (%d of %d wrong)"
				% [lag, LATE, wrong, checked])
		# The host's game must run this many steps behind now to have every joiner's command: half the lag and the shake,
		# rounded up to steps, and 2 more for lost messages and the clocks.
		var behind := ceili((lag / 2.0 + shake) / STEP) + 2
		if lag > 0.0:
			_check(most_late_host < behind, "at %d ms of lag, the host has every command %d steps behind now (waits for %d)"
					% [lag, behind, most_late_host])
		_leave(machines)


## When every machine links to every other, as over Steam, a joiner sends its commands to every machine, and the host
## does not pass them on. So the other joiner gets them sooner: the host's own lag no longer adds. Every command still
## arrives. Each machine has 100 ms of lag, the host too.
func _test_joiners_that_link_directly_get_commands_sooner() -> void:
	var late: Array[float] = []
	var right: Array[bool] = []
	for direct in [false, true]:
		_now = 0.0
		var network := LocalNetwork.new()
		network.direct = direct
		var host := Machine.host(root, _lagged(network, 100.0, 21), CalmWanderPilot.new(0.0), 0.0)
		var first := Machine.join(root, _lagged(network, 100.0, 22), CalmWanderPilot.new(10.0))
		var second := Machine.join(root, _lagged(network, 100.0, 23), CalmWanderPilot.new(20.0))
		var machines: Array[Machine] = [host, first, second]
		_run_on(machines, 2000.0)
		var total := 0
		var count := 0
		var wrong := 0
		while _now < 5000.0:
			_now += 1.0
			for machine in machines:
				machine.tick(_now)
			if fmod(_now, STEP) >= 1.0:
				continue
			var player := first.player_number
			total += second.step_now - second.commands[player].newest
			count += 1
			var number := second.step_now - 20
			var sent := first.commands[player].at(number)
			var known := second.commands[player].at(number)
			if sent == null or known == null or not sent.equals(known):
				wrong += 1
		late.append(float(total) / count)
		right.append(count > 100 and wrong == 0)
		if direct:
			# The first joiner sends commands in the host's player's name, straight to the second joiner.
			var fake := ShipCommand.new()
			fake.thrust = Vector3.BACK
			var step := second.step_now + 1
			second._on_commands(first.connection.machine(), _commands(0, step, [fake] as Array[ShipCommand]))
			var known := second.commands[0].at(step)
			_check(known == null or not known.equals(fake), "a joiner refuses commands for a player from another player's machine")
			second._on_commands(first.connection.machine(), _commands(first.player_number, step, [fake] as Array[ShipCommand]))
			known = second.commands[first.player_number].at(step)
			_check(known != null and known.equals(fake), "a joiner takes a player's commands straight from that player's machine")
		_leave(machines)
	_check(right[0] and right[1], "a joiner gets every command of another joiner, through the host and straight (%s)" % [right])
	_check(late[1] < late[0] - 2.0, "a joiner gets another joiner's commands sooner straight from it than through the host (%.1f steps late, not %.1f)" % [late[1], late[0]])


## A machine keeps a player's commands only from that player's machine, through the host. It ignores its own player's
## commands, commands of a step far after its now, and a message with one broken command.
func _test_commands_come_only_from_their_player() -> void:
	var machines := _play(3, 0.0, 0.0, 0.0, 1000.0)
	var host: Machine = machines[0]
	var first: Machine = machines[1]
	var second: Machine = machines[2]
	var number := host.step_now
	var command := ShipCommand.new()
	command.thrust = Vector3.FORWARD
	# The first joiner claims to be the second joiner, and the host ignores it. The host also ignores a step far ahead.
	first.connection.send(Connection.HOST, _commands(2, number, [command]))
	first.connection.send(Connection.HOST, _commands(1, number + Machine.AHEAD_STEPS + 5, [command]))
	# A message with a broken command, from the right machine.
	var broken := _commands(1, number + 1, [command, command])
	broken[Machine.COMMANDS_HEAD + 7] = 0xff
	first.connection.send(Connection.HOST, broken)
	# Bad sizes and counts.
	first.connection.send(Connection.HOST, _commands(1, number + 2, []))
	var short := _commands(1, number + 3, [command])
	short.resize(short.size() - 1)
	first.connection.send(Connection.HOST, short)
	var nine: Array[ShipCommand] = []
	for i in Machine.REPEATS + 1:
		nine.append(command)
	first.connection.send(Connection.HOST, _commands(1, number + 4, nine))
	# A joiner sends straight to another joiner. A joiner claims to be the host's player.
	first.connection.send(second.connection.machine(), _commands(1, number + 5, [command]))
	first.connection.send(Connection.HOST, _commands(0, number + 6, [command]))
	host._read_messages(_now)
	second._read_messages(_now)
	_check(_known(host, 2, command) == 0, "the host ignores commands from another player's machine")
	_check(_known(host, 1, command) == 0, "the host ignores commands far ahead, broken, or of a wrong size")
	_check(_known(second, 1, command) == 0, "a joiner ignores commands that do not come through the host")
	_check(_known(host, 0, command) == 0 and _known(second, 0, command) == 0,
			"no machine takes commands for the host's player from a joiner")
	# A good message passes. The host keeps it, and passes it to the other joiner.
	first.connection.send(Connection.HOST, _commands(1, number + 1, [command, command]))
	host._read_messages(_now)
	second._read_messages(_now)
	_check(_known(host, 1, command) == 2, "the host keeps both commands of a good message")
	_check(_known(second, 1, command) == 2, "the host passes a good message on to the other joiner")
	_leave(machines)


## How many steps before now the oldest command of player is that machine does not know yet, looking back up to back
## steps. 0 when it knows them all, up to the step before now.
func _waits_for(machine: Machine, player: int, back: int) -> int:
	for steps in range(back, 0, -1):
		if machine.commands[player].at(machine.step_now - steps) == null:
			return steps
	return 0


## A ship's state packs into a picture and back. Its place, facing, and speeds arrive exactly, because they are 32-bit
## floats in the game too.
func _test_a_ship_state_fits_in_a_picture() -> void:
	var state := ShipState.new()
	state.position = Vector3(123.456, -7.0, 0.001)
	state.basis = Basis(Vector3(0.3, 1.0, -0.2).normalized(), 0.7)
	state.velocity = Vector3(1.5, -2.25, 40.1)
	state.fall = Vector3(0.0, -3.3, 0.0)
	state.turn_rate = Vector3(0.1, 0.2, 0.3)
	state.frame = Vector3(4.0, 5.0, 6.0)
	state.frame_spin = Vector3(0.0, 0.5, 0.0)
	state.mirrored = true
	state.boosting = true
	state.inertia = true
	state.power = 0.4321
	state.since_boost = 12.75
	state.shield_back = 2.1
	var bytes := PackedByteArray()
	bytes.resize(3 + ShipState.PACKED_SIZE)
	state.pack_into(bytes, 3)
	var read := ShipState.new()
	_check(read.unpack_from(bytes, 3), "a packed state unpacks")
	_check(read.position == state.position and read.basis == state.basis and read.velocity == state.velocity
			and read.fall == state.fall and read.turn_rate == state.turn_rate and read.frame == state.frame
			and read.frame_spin == state.frame_spin, "a state's vectors and facing arrive exactly")
	_check(read.mirrored and read.boosting and read.inertia and read.alive and not read.spooling and not read.exhausted,
			"a state's flags arrive")
	_check(absf(read.power - state.power) < 0.000001 and read.since_boost == state.since_boost
			and absf(read.shield_back - state.shield_back) < 0.000001, "a state's numbers arrive, to a 32-bit float")
	var kept := read.copy()
	var not_a_number := bytes.duplicate()
	not_a_number.encode_float(3 + 4, NAN)
	var bad_flag := bytes.duplicate()
	bad_flag[3 + ShipState.PACKED_SIZE - 1] = 0x80
	for bad in [not_a_number, bad_flag]:
		_check(not read.unpack_from(bad, 3) and read.position == kept.position and read.power == kept.power,
				"bytes that make no state change nothing")
	_check(not read.unpack_from(bytes, 4), "a state must fit in the message")


## The host's game runs behind now, far enough to have each joiner's command before it needs it. So it flies each
## joiner's ship exactly as the joiner's own machine does. Each joiner gets a picture of each step, and the picture
## matches the host's game.
func _test_the_host_game_flies_each_ship_as_its_player_does() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(3, lag, shake, 0.0, false, [], [], false, true)
		var host: Machine = machines[0]
		# Each joiner's own ship after each step, by player and step, from its own machine.
		var own: Array[Dictionary] = [{}, {}, {}]
		var compared := 0
		var different := 0
		var pictures := 0
		var wrong_pictures := 0
		var most_old := 0
		var behind_range := Vector2i(1000, 0)
		var seen_step: Array[int] = [-1, -1, -1]
		var guesses_at_start := -1
		while _now < 4000.0:
			_now += 1.0
			for number in machines.size():
				machines[number].tick(_local(number))
			for joiner: Machine in machines.slice(1):
				if not joiner.is_playing():
					continue
				var history := joiner.ship.history
				if history.state_at(history.newest) != null:
					own[joiner.player_number][history.newest] = history.state_at(history.newest).copy()
				if joiner.picture_step != seen_step[joiner.player_number]:
					seen_step[joiner.player_number] = joiner.picture_step
					pictures += 1
					if not _picture_matches(joiner, host):
						wrong_pictures += 1
					if _now > 1500.0:
						most_old = maxi(most_old, joiner.step_now - joiner.picture_step)
			if _now < 1500.0:
				continue
			if guesses_at_start < 0:
				guesses_at_start = _guesses(host)
			behind_range = Vector2i(mini(behind_range.x, host.behind), maxi(behind_range.y, host.behind))
			for player in range(1, machines.size()):
				var on_host := host.game.players[player].history
				var number := on_host.newest
				if own[player].has(number):
					compared += 1
					if not _same_flight(own[player][number], on_host.state_at(number)):
						different += 1
		var guesses := _guesses(host) - guesses_at_start
		var fewest := Machine.HOST_EXTRA_STEPS + ceili(lag / 2.0 / STEP)
		# A message waits up to a millisecond for each machine to read it.
		var most := Machine.HOST_EXTRA_STEPS + ceili((lag / 2.0 + shake + 1.0) / STEP)
		_check(behind_range.x >= fewest and behind_range.y <= most,
				"at %d ms of lag, the host's game runs %d to %d steps behind now (%d to %d)"
				% [lag, fewest, most, behind_range.x, behind_range.y])
		_check(guesses == 0, "at %d ms of lag, the host's game has every command when it needs it (%d guesses)"
				% [lag, guesses])
		_check(compared > 300 and different == 0,
				"at %d ms of lag, the host's game flies each joiner's ship exactly as the joiner's machine does (%d of %d differ)"
				% [lag, different, compared])
		_check(pictures > 300 and wrong_pictures == 0, "at %d ms of lag, every picture matches the host's game (%d of %d wrong)"
				% [lag, wrong_pictures, pictures])
		var oldest := most + ceili((lag / 2.0 + shake) / STEP) + 1
		_check(most_old <= oldest, "at %d ms of lag, a joiner's newest picture is at most %d steps old (%d)"
				% [lag, oldest, most_old])
		_leave(machines)


## With 10 lost messages in 100, the host's game must guess a few commands. A lost message delays the commands that it
## carries until the next one, and the host's 2 extra steps cover most of that.
func _test_lost_messages_make_few_guesses() -> void:
	var machines := _start_play(3, 150.0, 10.0, 10.0, false, [], [], false, true)
	_run(machines, 4000.0)
	var host: Machine = machines[0]
	var guesses := _guesses(host)
	var steps := 2 * host.game.step_number
	_check(guesses * 100 < steps, "with 10 lost messages in 100, the host's game guesses under 1 command in 100 (%d of %d)"
			% [guesses, steps])
	_check(machines[1].picture_step > host.game.step_number - 30, "pictures still arrive")
	_leave(machines)


## A joiner keeps a picture only from the host, whole, and newer than the one it has.
func _test_a_joiner_ignores_bad_pictures() -> void:
	var machines := _play(3, 0.0, 0.0, 0.0, 1000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[2]
	var first: Machine = machines[1]
	_run(machines, 1100.0)
	var good := _picture(host, host.game.step_number + 1)
	good.encode_float(Machine.PICTURE_HEAD, 999.0)
	var kept := joiner.picture_step
	var from_joiner := good.duplicate()
	first.connection.send(joiner.connection.machine(), from_joiner)
	var broken := good.duplicate()
	broken.encode_float(Machine.PICTURE_HEAD + ShipState.PACKED_SIZE, INF)
	var short := good.slice(0, good.size() - 1)
	var empty := _picture(host, host.game.step_number + 2)
	empty.resize(Machine.PICTURE_HEAD)
	empty[5] = 0
	var future := _picture(host, joiner.step_now + Machine.AHEAD_STEPS + 1)
	var old := _picture(host, kept)
	old.encode_float(Machine.PICTURE_HEAD, 999.0)
	for bad in [broken, short, empty, future, old]:
		host.connection.send(joiner.connection.machine(), bad)
	joiner._read_messages(_now)
	_check(joiner.picture_step == kept and joiner.picture[0].position.x != 999.0,
			"a joiner ignores a picture that is broken, too old, far ahead, or not from the host")
	host.connection.send(joiner.connection.machine(), good)
	joiner._read_messages(_now)
	_check(joiner.picture_step == host.game.step_number + 1 and joiner.picture[0].position.x == 999.0,
			"a joiner keeps a good picture")
	_leave(machines)


## How many commands the host's game has guessed, of all the joiners.
func _guesses(host: Machine) -> int:
	var guesses := 0
	for player in range(1, host.game.players.size()):
		guesses += (host.game.players[player].pilot as Machine.ReplayPilot).guesses
	return guesses


## True when a joiner's newest picture matches the host's game at that step. The step is still in the host's history.
func _picture_matches(joiner: Machine, host: Machine) -> bool:
	for player in joiner.picture.size():
		var state := host.game.players[player].history.state_at(joiner.picture_step)
		if state == null or not _same_flight(joiner.picture[player], state):
			return false
		if joiner.picture_health[player] != host.game.players[player].health:
			return false
	return true


## True when two states of a ship fly the same: the same place, facing, and speeds exactly, and the same power and
## colour to a 32-bit float. A ship's time since its afterburner last burned is not compared: the host adds a joiner's
## ship to its game a little before the joiner does.
func _same_flight(a: ShipState, b: ShipState) -> bool:
	return a.position == b.position and a.basis == b.basis and a.velocity == b.velocity and a.turn_rate == b.turn_rate \
			and absf(a.power - b.power) < 0.000001 and absf(a.hue - b.hue) < 0.000001 and a.alive == b.alive


## A picture of the host's game, as the host sends it, with the step number number.
func _picture(host: Machine, number: int) -> PackedByteArray:
	var count := host.game.players.size()
	var bytes := PackedByteArray([Machine.Kind.PICTURE])
	bytes.resize(Machine.PICTURE_HEAD + count * Machine.PICTURE_SHIP_SIZE)
	bytes.encode_u32(1, number)
	bytes[5] = count
	for i in count:
		var at := Machine.PICTURE_HEAD + i * Machine.PICTURE_SHIP_SIZE
		ShipState.of(host.game.players[i]).pack_into(bytes, at)
		bytes.encode_float(at + ShipState.PACKED_SIZE, 1.0)
	return bytes


## A COMMANDS message of player, with its newest step newest, and these commands from the newest back.
func _commands(player: int, newest: int, list: Array[ShipCommand]) -> PackedByteArray:
	var bytes := PackedByteArray([Machine.Kind.COMMANDS, player])
	bytes.resize(Machine.COMMANDS_HEAD + list.size() * ShipCommand.PACKED_SIZE)
	bytes.encode_u32(2, newest)
	bytes[6] = list.size()
	for i in list.size():
		list[i].pack_into(bytes, Machine.COMMANDS_HEAD + i * ShipCommand.PACKED_SIZE)
	return bytes


## How many of player's commands that machine keeps that equal command.
func _known(machine: Machine, player: int, command: ShipCommand) -> int:
	var known := machine.commands[player]
	var count := 0
	for number in range(maxi(known.newest - KnownCommands.ROOM + 1, 0), known.newest + 1):
		if known.at(number) != null and known.at(number).equals(command):
			count += 1
	return count


func _play(count: int, lag: float, shake: float, lost: float, until_msec: float, ahead := false) -> Array[Machine]:
	var machines := _start_play(count, lag, shake, lost, ahead)
	_run(machines, until_msec)
	return machines


## Starts a host and joiners on one local network, each joiner with a lag tool with its own seed. Each machine's own
## clock is offsets[number] from the true time, and runs drifts[number] faster. Returns the host, then the joiners.
func _start_play(count: int, lag: float, shake: float, lost: float, ahead := false, offsets: Array[float] = [],
		drifts: Array[float] = [], wander := false, formation := false) -> Array[Machine]:
	_now = 0.0
	_offsets.assign(offsets)
	_drifts.assign(drifts)
	_offsets.resize(count)
	_drifts.resize(count)
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var machines: Array[Machine] = []
	machines.append(Machine.host(root, network.join(), _pilot(0, ahead, wander, formation), _local(0), _thrust_delay))
	for number in range(1, count):
		var link := Lag.new(network.join(), lag, shake, lost)
		link.clock = clock
		link.random.seed = number
		machines.append(Machine.join(root, link, _pilot(number, ahead, wander, formation)))
	return machines


func _pilot(number: int, ahead: bool, wander: bool, formation := false) -> Pilot:
	if formation:
		return FormationPilot.new()
	if wander:
		return WanderPilot.new(number * 10.0)
	return AheadPilot.new() if ahead else Pilot.new()


## Every machine draws every ship at now, near where the host's game puts it when the host's game reaches that step.
## The pilots change their commands each step, so the guesses are a little wrong. A machine knows all of its own
## player's commands, so it draws its own ship where the host's game puts it, and does not correct it.
func _test_every_machine_draws_every_ship_at_now() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(3, lag, shake, 0.0)
		for number in machines.size():
			machines[number]._pilot = CalmWanderPilot.new(number * 10.0)
		var host: Machine = machines[0]
		# Each machine's ships at now, by machine, then by step: each player's place.
		var drawn: Array[Dictionary] = [{}, {}, {}]
		# Each player's place in the host's game, by step.
		var truth := {}
		var cleared := false
		while _now < 4000.0:
			_now += 1.0
			for number in machines.size():
				machines[number].tick(_local(number))
			if _now < 1500.0:
				continue
			if not cleared:
				cleared = true
				for machine in machines:
					machine.now.clear_corrections()
			for number in machines.size():
				var machine := machines[number]
				var places := PackedVector3Array()
				for state in machine.now.states:
					places.append(state.position)
				drawn[number][machine.now.step] = places
			var places := PackedVector3Array()
			for ship in host.game.players:
				places.append(ship.position)
			truth[host.game.step_number] = places
		var own_worst := 0.0
		var other_worst := 0.0
		var other_sum := 0.0
		var others := 0
		for number in machines.size():
			for number_step: int in drawn[number]:
				if not truth.has(number_step):
					continue
				var known := mini(truth[number_step].size(), drawn[number][number_step].size())
				for player in known:
					var error := Space.offset(truth[number_step][player], drawn[number][number_step][player]).length()
					if player == number:
						own_worst = maxf(own_worst, error)
					else:
						other_worst = maxf(other_worst, error)
						other_sum += error
						others += 1
		var own_correction := 0.0
		var jumps := 0
		for number in machines.size():
			own_correction = maxf(own_correction, machines[number].now.largest_correction[number])
			for count in machines[number].now.jumps:
				jumps += count
		print("  at %d ms: own ship %.4f m off at most, other ships %.4f m off on average and %.3f m at most" %
				[lag, own_worst, other_sum / maxi(others, 1), other_worst])
		_check(others > 600, "at %d ms of lag, the test compares many ships (%d)" % [lag, others])
		_check(own_worst < 0.01, "at %d ms of lag, each machine draws its own ship within 1 cm of the host's game (%.4f m)"
				% [lag, own_worst])
		_check(own_correction < 0.01, "at %d ms of lag, no machine corrects its own ship by 1 cm or more (%.4f m)"
				% [lag, own_correction])
		_check(other_worst < OTHER_SHIP_ERROR[lag], "at %d ms of lag, each machine draws the other ships within %.2f m of the host's game (%.3f m)"
				% [lag, OTHER_SHIP_ERROR[lag], other_worst])
		var average := other_sum / maxi(others, 1)
		_check(average < OTHER_SHIP_AVERAGE_ERROR[lag], "at %d ms of lag, each machine draws the other ships within %.2f m of the host's game on average (%.3f m)"
				% [lag, OTHER_SHIP_AVERAGE_ERROR[lag], average])
		_check(jumps == 0, "at %d ms of lag, no ship jumps (%d jumps)" % [lag, jumps])
		_leave(machines)


## A machine moves a corrected ship only a little at once: it blends the correction over a tenth of a second. A move
## longer than NowShips.JUMP_DISTANCE jumps at once. The blend goes the short way across the edge of looping space.
func _test_a_correction_blends_and_a_long_move_jumps() -> void:
	var size := Space.size
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var ships := NowShips.new()
	var commands: Array[KnownCommands] = [KnownCommands.new()]
	var state := ShipState.new()
	state.position = Vector3(39.8, 0.0, 0.0)
	var states: Array[ShipState] = [state]
	ships.update(10, states, 10, commands, null)
	# A correction of 0.4 m that crosses the edge of space: the short way, not 79.6 m.
	state.position = Vector3(-39.8, 0.0, 0.0)
	ships.update(10, states, 10, commands, null)
	var at := ships.drawn(0).origin
	_check(Space.offset(Vector3(39.8, 0.0, 0.0), at).length() < 0.001,
			"a corrected ship is drawn where it was, at first (%s)" % at)
	_check(ships.jumps[0] == 0 and absf(ships.largest_correction[0] - 0.4) < 0.001,
			"a correction across the edge of space goes the short way (%.3f m)" % ships.largest_correction[0])
	for i in 6:
		ships.fade(1.0 / 60.0)
	_check(ships.drawn_offset(0) <= 0.4 * 0.051, "after a tenth of a second, 5 %% of the correction is left (%.4f m)"
			% ships.drawn_offset(0))
	_check(ships.drawn_offset(0) > 0.0, "the correction blends, and does not end at once")
	state.basis = Basis(Vector3.UP, 0.2)
	ships.update(10, states, 10, commands, null)
	_check(ships.drawn(0).basis.is_equal_approx(Basis.IDENTITY), "a corrected turn is drawn as it was, at first")
	for i in 30:
		ships.fade(1.0 / 60.0)
	_check(ships.drawn(0).basis.is_equal_approx(state.basis), "a corrected turn blends away")
	state.position = Vector3(0.0, 300.0, 0.0)
	ships.update(10, states, 10, commands, null)
	_check(ships.jumps[0] == 1 and ships.drawn(0).origin.is_equal_approx(state.position),
			"a ship that moves 300 m jumps, and does not blend")
	Space.size = size


## Drawing 4 ships at now, 12 steps from the picture, takes about 0.6 ms on an Apple M1. The plan wants under 1 ms on a
## Steam Deck, which a test here can not measure. Other work on the computer slows the test, so it fails only at 3 ms.
func _test_drawing_four_ships_at_now_is_quick() -> void:
	var machines := _start_play(4, 0.0, 0.0, 0.0, false, [], [], true)
	_run(machines, 1000.0)
	var host: Machine = machines[0]
	var states: Array[ShipState] = []
	for ship in host.game.players:
		states.append(ShipState.of(ship))
	var ships := NowShips.new()
	var from := host.game.step_number
	var best := INF
	for i in 20:
		ships.step = -1
		var started := Time.get_ticks_usec()
		ships.update(from, states, from + 12, host.commands, host.game)
		best = minf(best, Time.get_ticks_usec() - started)
	print("  4 ships, 12 steps each: %d µs" % best)
	_check(best < 3000.0, "4 ships at now, 12 steps each, take under 3 ms (%d µs)" % best)
	_leave(machines)


## A ship's turn, fire, and colour come from the command of the step. Its thrust and afterburner come from the
## command of 2 steps before. A missing part is the newest command that the machine knows.
func _test_thrust_waits_and_aim_does_not() -> void:
	var known := KnownCommands.new()
	for number in range(1, 6):
		var command := ShipCommand.new()
		command.thrust = Vector3(number / 10.0, 0.0, 0.0)
		command.turn = Vector3(number / 10.0, 0.0, 0.0)
		command.boost = number == 3
		known.put(number, command)
	var acted := ShipCommand.new()
	var guessed := known.acted(5, 2, acted)
	_check(not guessed and is_equal_approx(acted.turn.x, 0.5) and is_equal_approx(acted.thrust.x, 0.3) and acted.boost,
			"at step 5, the ship turns as its command of step 5 asks, and thrusts as step 3 asks (%s)" % [acted.thrust])
	guessed = known.acted(6, 2, acted)
	_check(guessed and is_equal_approx(acted.turn.x, 0.5) and is_equal_approx(acted.thrust.x, 0.4) and not acted.boost,
			"at step 6, the ship guesses its turn from step 5, and knows its thrust from step 4")
	known.acted(8, 2, acted)
	_check(is_equal_approx(acted.thrust.x, 0.5), "at step 8, the ship guesses its thrust from step 5, the newest")
	known.acted(5, 0, acted)
	_check(is_equal_approx(acted.thrust.x, 0.5), "with no thrust delay, the ship thrusts as the step asks")
	var before := ShipCommand.new()
	before.thrust = Vector3.ONE
	known.acted(2, 2, before)
	_check(before.thrust == Vector3.ONE and is_equal_approx(before.turn.x, 0.2),
			"before the player's first command, the ship keeps its thrust")


## The host tells each joiner its thrust delay, so every player has the same.
func _test_every_machine_has_the_host_thrust_delay() -> void:
	for delay in [0, 3]:
		_thrust_delay = delay
		var machines := _play(2, 50.0, 0.0, 0.0, 500.0)
		_check(machines[0].thrust_delay == delay and machines[1].thrust_delay == delay,
				"with a thrust delay of %d steps, both machines use it (%d and %d)"
				% [delay, machines[0].thrust_delay, machines[1].thrust_delay])
		_leave(machines)
	_thrust_delay = Machine.THRUST_DELAY


## A pilot that does nothing, and then turns and thrusts from the same step on.
class StartPilot extends Pilot:
	var _count := 0

	func read(_ship: Ship) -> ShipCommand:
		_count += 1
		var command := ShipCommand.new()
		if _count >= 30:
			command.thrust = Vector3.FORWARD
			command.turn = Vector3.UP
		return command


## A pilot asks to turn and thrust at the same step. On each machine, the ship turns at once, and thrusts after the
## thrust delay.
func _test_a_ship_thrusts_after_the_thrust_delay() -> void:
	for delay in [0, 2, 3]:
		_thrust_delay = delay
		var machines := _start_play(2, 50.0, 0.0, 0.0)
		for machine in machines:
			machine._pilot = StartPilot.new()
		var turned: Array[int] = [-1, -1]
		var moved: Array[int] = [-1, -1]
		var start: Array[Transform3D] = [Transform3D(), Transform3D()]
		while _now < 1500.0:
			_now += 1.0
			for number in machines.size():
				var machine := machines[number]
				var was := machine.now.step
				machine.tick(_local(number))
				if not machine.is_playing() or machine.now.step == was or machine.now.states.size() < 2:
					continue
				var state := machine.now.states[number]
				if was < 0 or start[number] == Transform3D():
					start[number] = Transform3D(state.basis, state.position)
					continue
				if turned[number] < 0 and not state.basis.is_equal_approx(start[number].basis):
					turned[number] = machine.now.step
				if moved[number] < 0 and not state.position.is_equal_approx(start[number].origin):
					moved[number] = machine.now.step
		for number in 2:
			_check(turned[number] > 0 and moved[number] - turned[number] == delay,
					"with a thrust delay of %d steps, machine %d's ship moves %d steps after it turns (%d)"
					% [delay, number + 1, delay, moved[number] - turned[number]])
		_leave(machines)
	_thrust_delay = Machine.THRUST_DELAY


## Every machine flies every bolt at now. Each bolt is where the host's game has it, when the host's game reaches that
## step. A machine starts its own player's bolts at once, and another player's bolts when their fire command arrives.
func _test_every_machine_flies_every_bolt_at_now() -> void:
	for case in [[0.0, 0.0], [50.0, 0.0], [100.0, 0.0], [150.0, 0.0], [150.0, 10.0]]:
		var lag: float = case[0]
		var lost: float = case[1]
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(3, lag, shake, lost, false, [], [], true)
		var host: Machine = machines[0]
		# Each bolt's place, by machine, then by its player and step, then by the step of now.
		var drawn: Array[Dictionary] = [{}, {}, {}]
		# Each bolt's place in the host's game, by its player and step, then by the step of the host's game.
		var truth := {}
		var seen := -1
		# How often a machine drew two bolts of one ship that it fired less than one reload apart.
		var doubled := 0
		while _now < 4000.0:
			_now += 1.0
			for number in machines.size():
				machines[number].tick(_local(number))
				doubled += _doubled_bolts(machines[number])
			if _now < 1500.0:
				continue
			for number in machines.size():
				var machine := machines[number]
				for bolt in machine.now_bolts.bolts:
					var key := _bolt_key(machine, bolt)
					if not drawn[number].has(key):
						drawn[number][key] = {}
					drawn[number][key][machine.step_now] = bolt.position
			if host.game.step_number == seen:
				continue
			seen = host.game.step_number
			for bolt in host.game.bolts.bolts:
				if bolt.fired_at < 0:
					continue
				var key := _bolt_key(host, bolt)
				if not truth.has(key):
					truth[key] = {}
				truth[key][seen] = bolt.position
		var compared := 0
		var worst := 0.0
		var own_worst := 0.0
		var missing := 0
		var expected := 0
		for number in machines.size():
			var machine := machines[number]
			for key: Vector2i in truth:
				if key.x >= machine.game.players.size():
					continue
				var first_step: int = truth[key].keys().min()
				# The test looks only at bolts that started after it began to look, and while there was time to see them.
				if first_step != key.y or key.y > seen - 60:
					continue
				expected += 1
				if not drawn[number].has(key):
					missing += 1
					continue
				for at: int in truth[key]:
					if drawn[number][key].has(at):
						var error := Space.offset(truth[key][at], drawn[number][key][at]).length()
						compared += 1
						if key.x == number:
							own_worst = maxf(own_worst, error)
						else:
							worst = maxf(worst, error)
		var late := 0.0
		for machine in machines:
			late = maxf(late, float(machine.bolt_lateness) / maxi(machine.bolt_count, 1))
		print("  at %d ms and %d lost in 100: %d bolts, %d missing, own bolts %.4f m off, others %.4f m off at most, %.3f steps late on average"
				% [lag, lost, expected, missing, own_worst, worst, late])
		_check(expected > 50 and compared > 1000, "at %d ms of lag, the test compares many bolts (%d bolts, %d places)"
				% [lag, expected, compared])
		_check(missing == 0, "at %d ms of lag, every machine flies every bolt (%d of %d missing)" % [lag, missing, expected])
		_check(doubled == 0, "at %d ms of lag, no machine draws one shot as two bolts (%d times)" % [lag, doubled])
		_check(own_worst < 0.001, "at %d ms of lag, each machine flies its own bolts where the host's game does (%.4f m)"
				% [lag, own_worst])
		_check(worst < 0.01, "at %d ms of lag, each machine flies the other ships' bolts where the host's game does (%.4f m)"
				% [lag, worst])
		_leave(machines)


## How many pairs of bolts a machine draws of one ship, fired less than one reload apart: one shot drawn twice.
func _doubled_bolts(machine: Machine) -> int:
	var count := 0
	var bolts := machine.now_bolts.bolts
	for i in bolts.size():
		for j in range(i + 1, bolts.size()):
			if bolts[i].shooter == bolts[j].shooter and absf(bolts[i].fired_at - bolts[j].fired_at) \
					< 1000.0 / bolts[i].shooter.fire_rate / Machine.STEP_MSEC:
				count += 1
	return count


## A bolt's player and the step at which it was fired.
func _bolt_key(machine: Machine, bolt: Bolts.Bolt) -> Vector2i:
	return Vector2i(machine.game.players.find(bolt.shooter), bolt.fired_at)


## A pilot that turns its ship toward another player's ship, as its machine draws them at now, and fires when it
## points at it. It keeps 15 to 30 m away.
class AimPilot extends Pilot:
	var machine: Machine
	var target := 0

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		var states := machine.now.states
		if states.size() <= maxi(target, machine.player_number):
			return command
		var own := states[machine.player_number]
		var to_target := own.basis.inverse() * Space.offset(own.position, machine.now.drawn(target).origin)
		var distance := to_target.length()
		var ahead := -to_target.z
		command.turn = Vector3(clampf(atan2(to_target.y, ahead) * 3.0, -1.0, 1.0),
				clampf(atan2(-to_target.x, ahead) * 3.0, -1.0, 1.0), 0.0)
		command.thrust = Vector3(0.0, 0.0, -1.0 if distance > 30.0 else (0.5 if distance < 15.0 else 0.0))
		command.fire = ahead > 0.0 and Vector2(to_target.x, to_target.y).length() < own.radius
		return command


## A pilot that locks on the ship of player target, and steers as PlayerPilot does: see LockOn.
class LockPilot extends Pilot:
	var target := 0
	var lock := LockOn.new()

	func read(ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		var game := Game.of(ship)
		if game != null and target < game.players.size():
			lock.target = game.players[target]
		lock.steer(ship, command)
		return command


## The lock turns a player's nose onto the target as the player sees both ships: at now. A host's game runs behind now,
## by half the longest time there and back, and further while a link is slow: up to MOST_BEHIND steps. The lock does not
## aim from there: from 12 steps behind, it swung the nose back and forth over the target, and never stopped on it. A
## joiner's game does not take the host's pictures, so its copy of the target goes astray, and the lock does not aim at
## that copy either. Both ships hold still.
func _test_the_lock_aims_from_the_ships_at_now() -> void:
	# Each case: the lag each way, in milliseconds, the player that locks, and how far behind the host's game is held,
	# or -1 to leave it to the host.
	for case: Array in [[0.0, 0, -1], [0.0, 1, -1], [100.0, 0, -1], [100.0, 1, -1], [150.0, 0, -1], [150.0, 1, -1],
			[0.0, 0, 20]]:
		var lag: float = case[0]
		var locker_number: int = case[1]
		var held_behind: int = case[2]
		var machines := _start_play(2, lag, 0.0, 0.0)
		var host: Machine = machines[0]
		var locker: Machine = machines[locker_number]
		var pilot := LockPilot.new()
		pilot.target = 1 - locker_number
		locker._pilot = pilot
		var widest := 0.0
		while _now < 8000.0:
			_now += 1.0
			if held_behind >= 0:
				host.behind = held_behind
			for number in machines.size():
				machines[number].tick(_local(number))
			if _now < 6000.0 or locker.now.states.size() < 2:
				continue
			var own := locker.now.drawn(locker_number)
			var way := Space.offset(own.origin, locker.now.drawn(1 - locker_number).origin)
			widest = maxf(widest, rad_to_deg((-own.basis.z).angle_to(way)))
		var who := "host" if locker_number == 0 else "joiner"
		var setting := "with %.0f ms lag each way" % lag if held_behind < 0 else "with its game %d steps behind" % held_behind
		_check(locker.ended == Machine.Ended.NONE and locker.step_now > 450, "%s, the game plays on" % setting)
		_check(widest < 0.5, "%s, the %s's lock holds its nose on the target, as the %s sees it: %.2f degrees off at most"
				% [setting, who, who, widest])


## A pilot like CalmWanderPilot, at a third of its thrust: a target that the test's simple aim can hit often.
class SlowWanderPilot extends CalmWanderPilot:
	func read(ship: Ship) -> ShipCommand:
		var command := super.read(ship)
		command.thrust *= 0.3
		command.boost = false
		return command


## A shooter's machine claims each hit that it sees, and the host's game counts nearly all of them. The target wanders,
## so the shooter's machine guesses where it is. The host's game deals damage only for the hits that it counts.
func _test_hits_count_as_the_shooter_sees_them() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(2, lag, shake, 0.0)
		var host: Machine = machines[0]
		var joiner: Machine = machines[1]
		# The joiner shoots at the host's ship, which wanders.
		var aim := AimPilot.new()
		aim.machine = joiner
		joiner._pilot = aim
		host._pilot = SlowWanderPilot.new(3.0)
		_run(machines, 600.0)
		# Puts the joiner's ship behind the host's, facing it, in the host's game. Every machine takes it from the pictures.
		var wanderer := host.game.players[0]
		# The target lives through every hit, so that the test can count them all.
		wanderer.toughness = 1000.0
		var room := host.game.structures.first_hit(wanderer.position, wanderer.basis.z, 60.0)
		var shooter := host.game.players[1]
		shooter.position = wanderer.position + wanderer.basis.z * clampf(room - 5.0, 8.0, 25.0)
		shooter.basis = wanderer.basis
		var damage := [0]
		host.game.bolts.body_hit.connect(func(_by: Ship, body: Body) -> void:
			if body is Ship:
				damage[0] += 1)
		_run(machines, 6600.0)
		var claimed := joiner.hits_claimed
		var counted := host.hits_counted
		var refused := host.hits_refused
		print("  at %d ms: %d hits claimed, %d counted, %d refused, %d dealt damage"
				% [lag, claimed, counted, refused, damage[0]])
		_check(claimed > 20, "at %d ms of lag, the shooter claims many hits (%d)" % [lag, claimed])
		_check(counted + refused <= claimed and counted + refused >= claimed - 3,
				"at %d ms of lag, the host checks each claim (%d of %d)" % [lag, counted + refused, claimed])
		var most := 0.01 if lag <= 100.0 else 0.02
		_check(refused <= most * claimed, "at %d ms of lag, the host refuses at most %d %% of the hits (%d of %d)"
				% [lag, roundi(most * 100.0), refused, claimed])
		_check(damage[0] <= counted, "at %d ms of lag, the host's game deals damage only for hits that it counts (%d, %d)"
				% [lag, damage[0], counted])
		_leave(machines)


## The host refuses a hit from the wrong machine, a hit by a bolt that it does not have, and a hit by a bolt that
## passes far from the ship. In its own game, a bolt passes through a ship that no one claims.
func _test_the_host_refuses_bad_hits() -> void:
	var machines := _play(3, 0.0, 0.0, 0.0, 600.0)
	var host: Machine = machines[0]
	var first: Machine = machines[1]
	var second: Machine = machines[2]
	var number := host.step_now
	var wrong := _hit(2, number - 5, 0, number)
	first.connection.send(Connection.HOST, wrong)
	host._read_messages(_now)
	_check(host._claims.is_empty(), "the host ignores a hit that does not come from the shooter's machine")
	# A hit by a bolt that the host's game never fired.
	second.connection.send(Connection.HOST, _hit(2, number - 5, 0, number))
	# A bolt that the host's game fired, far from the ship that it claims to hit.
	var far := host.game.players[1]
	host.game.bolts.fire(far, far.position + Vector3(0.0, 0.0, -300.0), number - 3)
	first.connection.send(Connection.HOST, _hit(1, number - 3, 0, number))
	host._read_messages(_now)
	_check(host._claims.size() == 2, "the host keeps two claims to check (%d)" % host._claims.size())
	# The shooter's machine sends each hit twice. The host keeps one claim for each bolt.
	first.connection.send(Connection.HOST, _hit(1, number - 3, 0, number))
	host._read_messages(_now)
	_check(host._claims.size() == 2, "the host ignores a second message about the same hit (%d)" % host._claims.size())
	var refused := host.hits_refused
	_run(machines, 1200.0)
	_check(host.hits_refused - refused == 2 and host.hits_counted == 0,
			"the host refuses a hit by a bolt that it does not have, and one that passes far from the ship")
	# A bolt straight through the host's ship, with no claim: the ship takes no damage.
	var target := host.game.players[0]
	var health := target.health
	var straight := host.game.players[2]
	host.game.bolts.fire(straight, target.position + target.basis.z * 3.0, host.game.step_number)
	host.game.bolts.bolts.back().direction = -target.basis.z
	# The opposite colour, so that no shield blocks it.
	host.game.bolts.bolts.back().hue = fposmod(target.hue + 0.5, 1.0)
	host.game.step(STEP / 1000.0)
	host.game.step(STEP / 1000.0)
	_check(target.health == health, "in the host's game, a bolt passes through a ship that no one claims")
	_leave(machines)


## A pilot that circles another player's ship, as players do when they meet: it points its nose at that ship, as its
## machine draws it, slides sideways, and keeps Circling.DISTANCE away. Two ships with this pilot orbit each other.
class CirclePilot extends Pilot:
	var machine: Machine
	var other := 0
	## How hard the pilot slides sideways: a lap takes about 4 s.
	const SLIDE := 0.25
	## The direction to the other ship at the last step, in space, and its step.
	var _last := Vector3.ZERO
	var _last_step := -1

	func read(ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		var states := machine.now.states
		if states.size() <= maxi(other, machine.player_number):
			return command
		var own := states[machine.player_number]
		var line := Space.offset(own.position, machine.now.drawn(other).origin)
		# It turns as fast as the other ship moves across its view, and closes the rest of the angle.
		var line_turn := Vector3.ZERO
		if _last_step == machine.now.step - 1:
			line_turn = own.basis.inverse() * (_last.cross(line.normalized()) * 1000.0 / Machine.STEP_MSEC)
		_last = line.normalized()
		_last_step = machine.now.step
		var to_other := own.basis.inverse() * line
		var ahead := -to_other.z
		var close := Vector3(atan2(to_other.y, ahead), atan2(-to_other.x, ahead), 0.0) * 6.0
		command.turn = ((line_turn + close) / ship.max_turn_rate).clampf(-1.0, 1.0)
		command.turn.z = 0.0
		command.thrust = Vector3(SLIDE, 0.0, -clampf((to_other.length() - Circling.DISTANCE) / 6.0, -1.0, 1.0))
		return command


## Two ships circle each other Circling.DISTANCE apart for a full lap, as players do when they meet. Each machine
## draws the other ship, as its screen shows it, near its place in the host's game at every step. The plan asks for
## 0.1 m at 150 ms of lag.
func _test_circling_ships_see_each_other_near_their_true_places() -> void:
	for lag in [0.0, 50.0, 100.0, 150.0]:
		var shake := 10.0 if lag > 0.0 else 0.0
		var machines := _start_play(2, lag, shake, 0.0)
		var host: Machine = machines[0]
		for number in machines.size():
			var pilot := CirclePilot.new()
			pilot.machine = machines[number]
			pilot.other = 1 - number
			machines[number]._pilot = pilot
		_run(machines, 600.0)
		# Puts the joiner's ship Circling.DISTANCE in front of the host's, facing it, in the host's game.
		var first := host.game.players[0]
		var second := host.game.players[1]
		second.position = first.position - first.basis.z * Circling.DISTANCE
		second.basis = first.basis.rotated(first.basis.y, PI)
		second.velocity = Vector3.ZERO
		first.velocity = Vector3.ZERO
		_run(machines, 2000.0)
		for machine in machines:
			machine.now.clear_corrections()
		# Each machine's other ship as its screen draws it, by machine, then by step; each ship's true place by step.
		var drawn: Array[Dictionary] = [{}, {}]
		var truth := {}
		var turned := 0.0
		var last_line := Space.offset(first.position, second.position)
		var nearest := INF
		var farthest := 0.0
		while turned < TAU and _now < 12000.0:
			_now += 1.0
			for number in machines.size():
				machines[number].tick(_local(number))
			for number in machines.size():
				var machine := machines[number]
				if machine.now.states.size() == 2:
					drawn[number][machine.now.step] = machine.now.drawn(1 - number).origin
			if not truth.has(host.game.step_number):
				truth[host.game.step_number] = PackedVector3Array([first.position, second.position])
				var line := Space.offset(first.position, second.position)
				turned += last_line.angle_to(line)
				last_line = line
				nearest = minf(nearest, line.length())
				farthest = maxf(farthest, line.length())
		var worst := 0.0
		var sum := 0.0
		var count := 0
		for number in machines.size():
			for step: int in drawn[number]:
				if truth.has(step):
					var error := Space.offset(truth[step][1 - number], drawn[number][step]).length()
					worst = maxf(worst, error)
					sum += error
					count += 1
		print("  circling at %d ms: a lap in %.1f s, %.1f to %.1f m apart. The other ship is drawn %.4f m off on average, %.3f m at most"
				% [lag, (_now - 2000.0) / 1000.0, nearest, farthest, sum / maxi(count, 1), worst])
		_check(turned >= TAU, "at %d ms of lag, the ships circle each other for a full lap" % lag)
		_check(nearest > Circling.DISTANCE - 4.0 and farthest < Circling.DISTANCE + 4.0,
				"at %d ms of lag, the ships stay about %d m apart (%.1f to %.1f m)"
				% [lag, Circling.DISTANCE, nearest, farthest])
		_check(count > 300, "at %d ms of lag, the test compares many steps (%d)" % [lag, count])
		_check(worst <= 0.1, "at %d ms of lag, each machine draws the other ship within 0.1 m of its true place (%.3f m)"
				% [lag, worst])
		_leave(machines)


## A HIT message.
func _hit(shooter: int, fired: int, target: int, number: int) -> PackedByteArray:
	var bytes := PackedByteArray([Machine.Kind.HIT, shooter])
	bytes.resize(Machine.HIT_SIZE)
	bytes.encode_u32(2, fired)
	bytes[6] = target
	bytes.encode_u32(7, number)
	return bytes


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
	if machine.game.interior != null:
		var spawns := machine.game.interior.spawns
		start = spawns[number % spawns.size()].origin
	elif Levels.is_noodle():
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


## The host's game decides each ship's health, and when it dies and comes back. A joiner shows what the host's pictures
## say, and its own game never brings a ship back by itself.
func _test_a_joiner_takes_health_and_deaths_from_the_host() -> void:
	var machines := _play(2, 100.0, 10.0, 0.0, 1000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	var on_host := host.game.players[1]
	var on_joiner := joiner.game.players[1]
	var deaths := [0]
	joiner.game.body_destroyed.connect(func(_shooter: Ship, body: Body) -> void:
		if body == on_joiner:
			deaths[0] += 1)
	var claimed := []
	joiner.hit_claimed.connect(func(_shooter: int, target: int) -> void: claimed.append(target))

	on_host.take_damage(0.3 * on_host.toughness)
	_run(machines, _now + 400.0)
	_check(is_equal_approx(on_joiner.health, on_host.health) and on_joiner.health < 0.8, "the joiner shows the health of the host's game (%.2f, %.2f)" % [on_joiner.health, on_host.health])
	_check(on_joiner.hit_glow > 0.0 or on_joiner.health < 1.0, "a ship that loses health on the joiner glows")

	# A shorter wait on the joiner would bring the ship back early, if the joiner's own game could.
	on_joiner.respawn_delay = 0.5
	on_host.take_damage(10.0 * on_host.toughness)
	_run(machines, _now + 400.0)
	_check(not on_joiner.alive and not on_joiner.visible, "a ship that dies in the host's game dies on the joiner")
	_check(deaths[0] == 1, "the joiner's game says once that the ship died, for its sound (%d)" % deaths[0])
	_run(machines, _now + on_host.respawn_delay * 1000.0 - 600.0)
	_check(not on_joiner.alive, "the joiner does not bring the ship back before the host does")
	_run(machines, _now + 800.0)
	_check(on_host.alive and on_joiner.alive and on_joiner.visible and is_equal_approx(on_joiner.health, 1.0), "the ship comes back on the joiner when it comes back in the host's game, with all its health")
	_check(deaths[0] == 1, "the ship died once")

	joiner._claim(joiner.player_number, joiner.step_now, 0, joiner.step_now)
	_check(claimed == [0], "the joiner says when its player hits a ship, so that its screen shows the hit at once")

	# The host's game counts the kills and the drones. A joiner's game counts none, and shows the host's.
	host.game.seat_of(host.game.players[0]).kills = 3
	host.game.seat_of(host.game.players[0]).drones = 5
	host.game.seat_of(host.game.players[1]).kills = -1
	_run(machines, _now + 400.0)
	var first := joiner.game.seat_of(joiner.game.players[0])
	var second := joiner.game.seat_of(joiner.game.players[1])
	_check(first.kills == 3 and first.drones == 5 and second.kills == -1, "the joiner shows the kills and drones of the host's game (%d, %d, %d)" % [first.kills, first.drones, second.kills])
	_leave(machines)


## The host's game moves the drones, and a joiner's game moves them the same way, from the host's states. Each machine
## has every drone at the same place at the same step. The host's game runs behind now, and the host draws each drone
## ahead to now.
func _test_every_machine_moves_each_drone_the_same_way() -> void:
	var machines := _play(2, 100.0, 10.0, 1.0, 1000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	var host_drones := host.game.drones()
	_check(host_drones.size() > 0, "the host's game has drones online (%d)" % host_drones.size())
	_check(joiner.game.drones().size() == host_drones.size(), "the joiner has as many drones as the host (%d, %d)" % [joiner.game.drones().size(), host_drones.size()])
	_check(joiner.game.follows_host and not host.game.follows_host, "only a joiner's game follows the host's")
	_check(joiner.game._bodies_for_bolts().is_empty(), "a joiner's bolts hit no drone: the host's game decides")
	var at_joiner := {}
	var ahead_at_host := {}
	var worst := 0.0
	var worst_ahead := 0.0
	var compared := 0
	var host_step := host.game.step_number
	var joiner_step := joiner.game.step_number
	var until := _now + 2000.0
	while _now < until:
		_now += 1.0
		for number in machines.size():
			machines[number].tick(_local(number))
		if joiner.game.step_number != joiner_step:
			joiner_step = joiner.game.step_number
			at_joiner[joiner_step] = _drone_places(joiner.game)
		if host.game.step_number != host_step:
			host_step = host.game.step_number
			var places := _drone_places(host.game)
			var ahead := PackedVector3Array()
			for drone in host_drones:
				ahead.append(drone.ahead(host.behind * Machine.STEP_MSEC / 1000.0).origin)
			ahead_at_host[host_step + host.behind] = ahead
			if at_joiner.has(host_step):
				compared += 1
				for i in places.size():
					if _moves(host_drones[i]):
						worst = maxf(worst, Space.offset(places[i], at_joiner[host_step][i]).length())
			if ahead_at_host.has(host_step):
				for i in places.size():
					if _moves(host_drones[i]):
						worst_ahead = maxf(worst_ahead, Space.offset(places[i], ahead_at_host[host_step][i]).length())
	_check(compared > 60, "the test compares many steps (%d)" % compared)
	_check(worst < 0.01, "at 100 ms of lag, every drone is at the same place on the joiner as in the host's game, at the same step (%.4f m at worst)" % worst)
	_check(worst_ahead < 0.01, "the host draws each drone where it will be at now (%.4f m at worst)" % worst_ahead)
	_leave(machines)


## True for a drone that moves: alive, and not retired. The others stay still, and are not drawn.
func _moves(drone: Drone) -> bool:
	return drone.alive and not drone.retired


func _drone_places(game: Game) -> PackedVector3Array:
	var places := PackedVector3Array()
	for drone in game.drones():
		places.append(drone.position)
	return places


## Only the host's game makes a drone ding, burst, and come back. A joiner shows each, once.
func _test_a_joiner_takes_drone_deaths_and_dings_from_the_host() -> void:
	var machines := _play(2, 100.0, 10.0, 0.0, 1000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	# A drone that is alive and far from every ship, so that no ship makes it ding.
	var index := 0
	for i in host.game.drones().size():
		var drone := host.game.drones()[i]
		var far := true
		for ship in host.game.players:
			far = far and Space.offset(drone.position, ship.position).length() > Drone.TICK_REACH + 20.0
		if _moves(drone) and far:
			index = i
			break
	var on_host := host.game.drones()[index]
	var on_joiner := joiner.game.drones()[index]
	_check(_moves(on_host), "the test finds a drone that is alive")
	var bursts := [0]
	var dings := [0]
	on_joiner.burst.connect(func(_drone: Drone) -> void: bursts[0] += 1)
	on_joiner.dinged.connect(func(_drone: Drone) -> void: dings[0] += 1)

	on_host.take_damage(0.1)
	_run(machines, _now + 300.0)
	_check(is_equal_approx(on_joiner.health, on_host.health) and on_joiner.health < 1.0, "a drone's health on the joiner follows the host's game (%.2f, %.2f)" % [on_joiner.health, on_host.health])

	on_host._fuse = Drone.FUSE
	_run(machines, _now + 200.0)
	_check(on_joiner.is_lit() and dings[0] == 1, "a drone that dings in the host's game dings once on the joiner (%d)" % dings[0])
	_run(machines, _now + 600.0)
	_check(not on_host.alive and not on_joiner.alive and not on_joiner.visible, "a drone that bursts in the host's game bursts on the joiner")
	_check(bursts[0] == 1, "the drone bursts once on the joiner, with its sound and shards (%d)" % bursts[0])
	# A shorter wait on the joiner would bring the drone back early, if the joiner's own game could.
	on_joiner.respawn_delay = 0.5
	_run(machines, _now + on_host.respawn_delay * 1000.0 - 1200.0)
	_check(not on_joiner.alive, "the joiner does not bring the drone back before the host does")
	_run(machines, _now + 1400.0)
	_check(on_host.alive and on_joiner.alive and on_joiner.visible, "the drone comes back on the joiner when it comes back in the host's game")
	_check(Space.offset(on_host.ahead(host.behind * Machine.STEP_MSEC / 1000.0).origin, on_joiner.position).length() < 0.5, "it comes back at the host's place for it")
	_check(bursts[0] == 1, "the drone burst once")
	_leave(machines)


## Each player who joins means fewer drones. The host's game retires them, and every machine retires the same ones.
func _test_the_host_retires_the_same_drones_on_every_machine() -> void:
	var machines := _play(3, 50.0, 10.0, 0.0, 2000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	var host_retired := []
	var joiner_retired := []
	for drone in host.game.drones():
		host_retired.append(drone.retired)
	for drone in joiner.game.drones():
		joiner_retired.append(drone.retired)
	_check(host.game.players.size() == 3 and true in host_retired and false in host_retired, "with 3 players, the host has retired some drones, not all")
	_check(joiner_retired == host_retired, "the joiner retires the same drones as the host (%s, %s)" % [str(joiner_retired), str(host_retired)])
	_leave(machines)


## A drone's shards hurt ships. No shooter's machine claims their hits, so the host's game decides them, and every
## machine shows the damage. A joiner's own game deals none.
func _test_shards_hurt_ships_in_the_host_game() -> void:
	var machines := _play(2, 100.0, 10.0, 0.0, 1000.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	var target := host.game.players[1]
	var on_joiner := joiner.game.players[1]
	var drone: Drone
	for each in host.game.drones():
		if _moves(each):
			drone = each
			break
	_check(joiner.game._bodies_for_shards().is_empty(), "a joiner's shards hit nothing: the host's game decides")
	_check(target in host.game._bodies_for_shards(), "the host's shards can hit ships")
	# The drone moves to 6 m from the joiner's ship, on every machine: nearly touching it. It dings, and bursts, and
	# its shards can not miss the ship.
	drone.home = Space.wrap(target.position + Vector3(6.0, 0.0, 0.0) - drone._sway(drone._age))
	_run(machines, _now + 1500.0)
	_check(not drone.alive, "the drone dings and bursts beside the ship")
	_check(target.health < 1.0, "the shards of a drone that bursts beside a ship hurt it in the host's game (%.2f)" % target.health)
	_check(is_equal_approx(on_joiner.health, target.health), "the joiner shows the damage from the host's game (%.2f, %.2f)" % [on_joiner.health, target.health])
	_check(not joiner.game.drones()[host.game.drones().find(drone)].alive, "the drone burst on the joiner too")
	_leave(machines)


## The host's game lays each ribbon, and a joiner has the same points, with the same times and colours. A joiner lays
## no ribbon of its own, and fades each ribbon as the host does. 1 message in 100 is lost.
func _test_every_machine_has_the_host_ribbons() -> void:
	var machines := _start_play(2, 100.0, 10.0, 1.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	_run(machines, 600.0)
	var host_pilot := BurnPilot.new()
	var joiner_pilot := BurnPilot.new()
	host._pilot = host_pilot
	joiner._pilot = joiner_pilot
	_run(machines, _now + 1500.0)
	_check(joiner.game.ribbons.follows_host and not host.game.ribbons.follows_host, "only a joiner's ribbons follow the host's")
	var host_strands := host.game.ribbons.strands
	var joiner_strands := joiner.game.ribbons.strands
	_check(host_strands.size() == 2 and joiner_strands.size() == 2, "each machine has one ribbon for each burning ship (%d, %d)" % [host_strands.size(), joiner_strands.size()])
	var compared := 0
	var worst := 0.0
	var same_times := true
	for strand in joiner_strands:
		var on_host: Ribbons.Strand
		for each in host_strands:
			if each.serial == strand.serial:
				on_host = each
		if on_host == null:
			_check(false, "each of the joiner's ribbons is one of the host's")
			continue
		_check(strand.ship == joiner.game.players[host.game.players.find(on_host.ship)], "a ribbon on the joiner belongs to the same player")
		for i in strand.points.size():
			var index := strand.last_index - (strand.points.size() - 1 - i)
			var host_i := on_host.points.size() - 1 - (on_host.last_index - index)
			if host_i < 0 or host_i >= on_host.points.size():
				continue
			compared += 1
			worst = maxf(worst, Space.offset(strand.points[i], on_host.points[host_i]).length())
			same_times = same_times and is_equal_approx(strand.laid[i], on_host.laid[host_i]) and is_equal_approx(strand.hues[i], on_host.hues[host_i])
	_check(compared > 30, "the test compares many points (%d)" % compared)
	_check(worst < 0.001, "each point of a ribbon on the joiner is where the host's game laid it (%.4f m at worst)" % worst)
	_check(same_times, "each point has the time and the colour of the host's")
	host_pilot.burn = false
	joiner_pilot.burn = false
	_run(machines, _now + 600.0)
	var stopped := true
	for strand in joiner_strands:
		stopped = stopped and strand.stopped != INF
	_check(stopped, "a ribbon stops on the joiner when it stops in the host's game")
	_run(machines, _now + 3000.0)
	_check(host.game.ribbons.strands.is_empty(), "the ribbons fade in the host's game")
	var bright := 0.0
	for strand in joiner.game.ribbons.strands:
		for i in strand.points.size():
			bright = maxf(bright, joiner.game.ribbons.brightness(strand, i))
	_check(bright == 0.0, "the ribbons fade on the joiner too")
	_leave(machines)


## A ribbon takes its share of a bolt at now, as of the game's bolts: a ribbon of the bolt's colour stops it, so the
## bolt does not hit a ship behind it.
func _test_a_bolt_at_now_loses_to_a_ribbon() -> void:
	var ribbons := Ribbons.new()
	var strand := Ribbons.Strand.new()
	strand.ship = Ship.new()
	strand.blades = Ribbons.FLAT.duplicate()
	for z: float in [-5.0, 5.0]:
		strand.points.append(Vector3(0.0, 10.0, z))
		strand.sides.append(Vector3.RIGHT)
		strand.ups.append(Vector3.UP)
		strand.laid.append(0.0)
		strand.hues.append(0.3)
	ribbons.strands.append(strand)
	var results := []
	for barriers: Array in [[], [ribbons]]:
		var bolts := Bolts.new()
		var shooter := Ship.new()
		shooter.hue = 0.3
		var bolt := bolts._fire(shooter, Vector3.ZERO, Vector3.UP, 100.0, 0.3, 0)
		bolt.travelled = Bolts.SAFE_DISTANCE
		var hits := []
		for i in 20:
			hits.append_array(bolts.step_against(1.0 / 60.0, PackedVector3Array([Vector3(0.0, 20.0, 0.0)]),
					PackedFloat32Array([1.5]), [null] as Array[Ship], null, barriers))
		results.append(hits.size())
		bolts.free()
		shooter.free()
	_check(results[0] == 1, "with no ribbon, a bolt at now hits the ship")
	_check(results[1] == 0, "a ribbon of the bolt's colour stops a bolt at now before the ship behind it")
	strand.ship.free()
	ribbons.free()



## In the black hole level, the host's own ship falls into the hole and passes the wormhole. The host's game runs a few
## steps behind now, but the controls swap left and right by the ship's mirror at now, as the player sees it.
func _test_the_controls_flip_as_the_ship_passes_the_wormhole_at_now() -> void:
	Levels.current = _level_named("Black hole")
	var machines := _start_play(2, 100.0, 10.0, 0.0)
	var host: Machine = machines[0]
	_run(machines, 600.0)
	var pilot := MirrorPilot.new()
	pilot.machine = host
	host._pilot = pilot
	var ship := host.game.players[0]
	ship.position = Vector3(0.0, 0.0, 30.0)
	ship.velocity = Vector3(0.0, 0.0, -30.0)
	_run(machines, _now + 2500.0)
	_check(host.behind > 0, "the host's game runs behind now (%d steps)" % host.behind)
	_check(pilot.mirrored_reads > 0, "the host's ship passes the wormhole, so the test covers a pass")
	_check(pilot.behind_now == 0, "each time the machine reads the controls, the ship's mirror is the mirror at now (%d reads behind)" % pilot.behind_now)
	_check(not host.game.players[0].mirrored or host.now.states[0].mirrored, "the game's ship keeps its own mirror between reads")
	_leave(machines)
	Levels.current = _level_named("Mine")


## Online, the last piece of a ribbon runs on to its ship at now. When the ship jumps far, as through the wormhole,
## the piece would cross the level, so it is not drawn.
func _test_a_ribbon_does_not_run_on_across_a_jump() -> void:
	var ribbons := Ribbons.new()
	root.add_child(ribbons)
	var ship := Ship.new()
	ship.boosting = true
	var ships: Array[Ship] = [ship]
	var none: Array[Body] = []
	for i in 10:
		ship.position = Vector3(0.0, 0.0, -i * 2.0)
		ribbons.step(1.0 / 60.0 * 3.0, ships, none)
	var near := ribbons.drawing.mesh.get_aabb().size.length()
	ship.position = Vector3(25.0, 0.0, -18.0)
	ribbons.redraw()
	var after_short := ribbons.drawing.mesh.get_aabb().size.length()
	ship.position = Vector3(0.0, 200.0, 0.0)
	ribbons.redraw()
	var after_jump := ribbons.drawing.mesh.get_aabb().size.length()
	_check(after_short > near + 10.0, "a ribbon runs on to its ship 25 m to the side")
	_check(after_jump < near + 5.0, "a ribbon does not run on to its ship after a jump of 200 m (%.0f m across)" % after_jump)
	ship.free()
	ribbons.free()


## In the Noodleverse, the joiner's ship coasts into a hue wall of its colour. The joiner draws its ship at now held back
## by the wall, as the host's game will hold it back, so the picture from the host corrects it only a little.
func _test_a_joiner_draws_its_ship_held_back_by_a_hue_wall() -> void:
	Levels.current = _level_named("Noodleverse")
	var machines := _start_play(2, 100.0, 10.0, 0.0)
	var host: Machine = machines[0]
	var joiner: Machine = machines[1]
	_run(machines, 600.0)
	joiner._pilot = Pilot.new()
	var wall: HueWalls.Wall = host.game.hue_walls.walls[0]
	var ship := host.game.players[1]
	ship.position = Vector3(0.0, wall.y - 15.0, 0.0)
	ship.velocity = Vector3.UP * 25.0
	ship.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
	ship.set_hue(wall.hue)
	ship.update_shield()
	_run(machines, _now + 300.0)
	joiner.now.clear_corrections()
	_run(machines, _now + 1500.0)
	_check(ship.position.y < wall.y, "the wall holds back the joiner's ship in the host's game, so the test covers it")
	_check(joiner.now.states[1].position.y < wall.y, "the joiner draws its ship held back by the wall")
	_check(joiner.now.largest_correction[1] < 0.5, "the host's picture corrects the joiner's ship only a little at the wall (%.2f m)" % joiner.now.largest_correction[1])
	_leave(machines)
	Levels.current = _level_named("Mine")


## A host with 2 players and a joiner with 2 players fly in one game of 4, at 100 ms of lag. Each machine's players
## get the numbers that follow its first. Each machine sends each of its players' commands, so it draws its own ships
## where the host's game puts them, and the other machine's ships near there. A third machine whose player does not fit
## is not welcomed. A joiner can claim a hit for each of its own players, and for no other.
func _test_a_machine_with_two_players() -> void:
	_now = 0.0
	_offsets.assign([0.0, 0.0, 0.0])
	_drifts.assign([0.0, 0.0, 0.0])
	var clock := func() -> float: return _now
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), [CalmWanderPilot.new(0.0), CalmWanderPilot.new(10.0)] as Array[Pilot], 0.0)
	var link := Lag.new(network.join(), 100.0, 10.0, 0.0)
	link.clock = clock
	link.random.seed = 1
	var joiner := Machine.join(root, link, [CalmWanderPilot.new(20.0), CalmWanderPilot.new(30.0)] as Array[Pilot])
	var late_link := Lag.new(network.join(), 100.0, 10.0, 0.0)
	late_link.clock = clock
	var late := Machine.join(root, late_link, Pilot.new())
	var machines: Array[Machine] = [host, joiner]
	_run(machines, 1500.0)
	_check(host.players == PackedInt32Array([0, 1]) and joiner.players == PackedInt32Array([2, 3]), "the host's players are 1 and 2, and the joiner's are 3 and 4 (%s, %s)" % [host.players, joiner.players])
	_check(host.game.players.size() == 4 and joiner.game.players.size() == 4, "each game has 4 players")
	_check(joiner.ships == ([joiner.game.players[2], joiner.game.players[3]] as Array[Ship]), "the joiner's ships are its own players' ships")
	machines.append(late)
	_run(machines, 2500.0)
	_check(not late.is_playing() and host.game.players.size() == 4, "the host does not welcome a fifth player")
	_check(host._players_of_machine.size() == 1, "the host gives the third machine no player")
	machines.erase(late)
	for machine in machines:
		machine.now.clear_corrections()
	var own_worst := 0.0
	var other_worst := 0.0
	var compared := 0
	var truth := {}
	var drawn: Array[Dictionary] = [{}, {}]
	while _now < 5000.0:
		_now += 1.0
		for number in machines.size():
			machines[number].tick(_now)
		for number in machines.size():
			var places := PackedVector3Array()
			for state in machines[number].now.states:
				places.append(state.position)
			drawn[number][machines[number].now.step] = places
		var places := PackedVector3Array()
		for ship in host.game.players:
			places.append(ship.position)
		truth[host.game.step_number] = places
	for number in machines.size():
		for at: int in drawn[number]:
			if not truth.has(at):
				continue
			for player in 4:
				var error := Space.offset(truth[at][player], drawn[number][at][player]).length()
				compared += 1
				if player in machines[number].players:
					own_worst = maxf(own_worst, error)
				else:
					other_worst = maxf(other_worst, error)
	_check(compared > 1000, "the test compares many ships (%d)" % compared)
	_check(own_worst < 0.01, "each machine draws both of its own ships within 1 cm of the host's game (%.4f m)" % own_worst)
	_check(other_worst < OTHER_SHIP_ERROR[100.0], "each machine draws the other machine's ships near the host's game (%.3f m)" % other_worst)
	var own_correction := 0.0
	for number in machines.size():
		for player in machines[number].players:
			own_correction = maxf(own_correction, machines[number].now.largest_correction[player])
	_check(own_correction < 0.01, "no machine corrects its own ships (%.4f m)" % own_correction)
	# Claims: the joiner's second player may claim a hit. A claim for the host's player from the joiner is not heard.
	var fired := joiner.step_now
	joiner._claim(3, joiner.step_now, 0, joiner.step_now)
	joiner._claim(2, joiner.step_now, 1, joiner.step_now)
	joiner._send_hits_again()
	var forged := PackedByteArray([Machine.Kind.HIT, 0])
	forged.resize(Machine.HIT_SIZE)
	forged.encode_u32(2, joiner.step_now)
	forged[6] = 2
	forged.encode_u32(7, joiner.step_now)
	link.send(Connection.HOST, forged)
	_run(machines, _now + 400.0)
	# The host notes each claim that it hears, by the step of the shot and the shooter.
	var shooters := []
	for key: int in host._heard_hits:
		if key / Screens.MOST_PLAYERS == fired:
			shooters.append(key % Screens.MOST_PLAYERS)
	shooters.sort()
	_check(shooters == [2, 3], "the host hears a claim for each of the joiner's players, and none for another machine's player (%s)" % [shooters])
	_leave([host, joiner, late])


## 4 machines with a player each, at 100 ms of lag. The first joiner joins before the others, so its welcome has only
## 2 players. Each joiner learns of the players who joined after it from the host's pictures. Then each machine has
## every player, gets their commands through the host, and draws every ship near the host's game.
func _test_four_machines_know_every_player() -> void:
	var machines := _start_play(4, 100.0, 10.0, 0.0)
	for number in machines.size():
		machines[number]._pilot = CalmWanderPilot.new(number * 10.0)
	var host: Machine = machines[0]
	# The second and third joiners wait, so that the first starts with fewer players.
	var first: Array[Machine] = [machines[0], machines[1]]
	_run(first, 800.0)
	var welcomed_with := machines[1].game.players.size() if machines[1].is_playing() else 0
	_run(machines, 3000.0)
	_check(welcomed_with == 2, "the first joiner starts with 2 players, so the test covers players who join later (%d)" % welcomed_with)
	var everyone := true
	for machine in machines:
		everyone = everyone and machine.is_playing() and machine.game.players.size() == 4
	_check(everyone, "every machine has all 4 players")
	for machine in machines:
		machine.now.clear_corrections()
	var worst := 0.0
	var compared := 0
	var truth := {}
	var drawn: Array[Dictionary] = [{}, {}, {}, {}]
	while _now < 6000.0:
		_now += 1.0
		for number in machines.size():
			machines[number].tick(_local(number))
		for number in machines.size():
			var places := PackedVector3Array()
			for state in machines[number].now.states:
				places.append(state.position)
			drawn[number][machines[number].now.step] = places
		var places := PackedVector3Array()
		for ship in host.game.players:
			places.append(ship.position)
		truth[host.game.step_number] = places
	for number in machines.size():
		for at: int in drawn[number]:
			if not truth.has(at) or drawn[number][at].size() < 4:
				continue
			for player in 4:
				if player == number:
					continue
				worst = maxf(worst, Space.offset(truth[at][player], drawn[number][at][player]).length())
				compared += 1
	_check(compared > 2000, "the test compares many ships (%d)" % compared)
	_check(worst < OTHER_SHIP_ERROR[100.0], "each machine draws every other ship near the host's game, the players who joined after it too (%.3f m)" % worst)
	_leave(machines)


## 3 machines at 100 ms of lag. One joiner's menu does not pause the game. Two of three do: every machine stops at the
## same step, and its ships stand still. When they close, every machine goes on from that step at the same time, and no
## step is skipped. The host's player 1 pauses the game alone. A machine that joins after the pauses counts the same
## steps as the others.
func _test_the_game_pauses_on_every_machine() -> void:
	var four := _start_play(4, 100.0, 10.0, 0.0)
	var late: Machine = four[3]
	var machines: Array[Machine] = four.slice(0, 3)
	for number in machines.size():
		machines[number]._pilot = CalmWanderPilot.new(number * 10.0)
	var host: Machine = machines[0]
	_run(machines, 1500.0)
	var closed: Array[bool] = [false]
	var opened: Array[bool] = [true]
	machines[1].set_menus(opened)
	var before := host.step_now
	_run(machines, _now + 600.0)
	var paused := false
	for machine in machines:
		paused = paused or machine.is_paused()
	_check(not paused and host.step_now > before + 30, "one menu of three players does not pause the game")
	machines[2].set_menus(opened)
	_run(machines, _now + 800.0)
	var steps := []
	var all_paused := true
	for machine in machines:
		steps.append(machine.step_now)
		all_paused = all_paused and machine.is_paused()
	_check(all_paused, "two menus of three pause the game on every machine")
	var counts := machines.map(func(machine: Machine) -> Array: return [machine.menus_open(), machine.players_playing()])
	_check(counts.all(func(each: Array) -> bool: return each == [2, 3]), "every machine counts 2 menus open of 3 players (%s)" % [counts])
	_check(steps[0] == steps[1] and steps[1] == steps[2], "every machine stops at the same step (%s)" % [steps])
	var places := []
	for machine in machines:
		places.append(machine.now.drawn(0).origin)
	var game_step := host.game.step_number
	_run(machines, _now + 1000.0)
	var still := host.game.step_number == game_step
	for number in machines.size():
		still = still and machines[number].now.drawn(0).origin.is_equal_approx(places[number]) and machines[number].step_now == steps[number]
	_check(still, "while the game pauses, no machine steps, and every ship stands still")
	var made := host.steps_made
	machines[1].set_menus(closed)
	machines[2].set_menus(closed)
	_run(machines, _now + 600.0)
	var running := true
	steps.clear()
	for machine in machines:
		running = running and not machine.is_paused()
		steps.append(machine.step_now)
	_check(running, "when the menus close, the game goes on on every machine")
	_check(absi(steps[0] - steps[1]) <= 1 and absi(steps[1] - steps[2]) <= 1, "every machine goes on at the same step (%s)" % [steps])
	# The game went on from the pause step, so the host made only the steps since it went on.
	_check(host.steps_made - made < 40, "no machine skips the paused time (%d steps in 600 ms)" % (host.steps_made - made))
	host.set_menus(opened)
	_run(machines, _now + 800.0)
	all_paused = true
	for machine in machines:
		all_paused = all_paused and machine.is_paused()
	_check(all_paused, "the host's player 1 pauses the game alone")
	host.set_menus(closed)
	_run(machines, _now + 600.0)
	_check(not machines[2].is_paused(), "the game goes on when the host's player 1 closes their menu")
	machines.append(late)
	_run(machines, _now + 1500.0)
	_check(late.is_playing() and absi(late.step_now - host.step_now) <= 1, "a machine that joins after the pauses counts the same steps (%d, %d)" % [late.step_now, host.step_now])
	_leave(machines)


## A machine linked to network through the lag tool, with lag ms of lag, on the test's clock.
func _lagged(network: LocalNetwork, lag: float, seed: int) -> Lag:
	var link := Lag.new(network.join(), lag, 10.0, 0.0)
	link.clock = func() -> float: return _now
	link.random.seed = seed
	return link


## At 100 ms of lag: a joiner that quits says so, and the host takes its player out at once. A joiner that goes quiet
## is dropped after 5 s. The next machine takes a free number, and its ship comes back. A machine at 300 ms is refused.
## A joiner that becomes too slow is dropped after 10 s. A joiner whose host goes quiet stops.
func _test_machines_leave_and_are_dropped() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), CalmWanderPilot.new(0.0), 0.0)
	var first_link := _lagged(network, 100.0, 1)
	var first := Machine.join(root, first_link, CalmWanderPilot.new(10.0))
	var second_link := _lagged(network, 100.0, 2)
	var second := Machine.join(root, second_link, CalmWanderPilot.new(20.0))
	var machines: Array[Machine] = [host, first, second]
	_run_on(machines, 1500.0)
	_check(host.game.players.size() == 3 and second.game.players.size() == 3, "3 machines play")

	first.leave()
	machines.erase(first)
	# The lag tool still sends the machine's last message.
	_run_on(machines, _now + 600.0, [first_link])
	_check(host.game.players[1].gone and host._free_players == PackedInt32Array([1]), "a joiner that quits leaves the host's game at once, and its number is free")
	_check(second.game.players[1].gone and not second.game.players[1].visible, "the other joiner sees that its player left")
	_check(host.game.players.size() == 3, "the host keeps the place of a player who left")
	_check(host.players_playing() == 2 and second.players_playing() == 2, "a player who left does not count as playing")
	# One menu of the 2 players who play is half, so it pauses the game.
	second.set_menus([true] as Array[bool])
	_run_on(machines, _now + 800.0)
	_check(host.is_paused() and second.is_paused(), "one menu of the 2 players who play pauses the game")
	second.set_menus([false] as Array[bool])
	_run_on(machines, _now + 600.0)

	var third := Machine.join(root, _lagged(network, 100.0, 3), CalmWanderPilot.new(30.0))
	machines.append(third)
	_run_on(machines, _now + 1000.0)
	_check(third.is_playing() and third.player_number == 1 and host._free_players.is_empty(), "the next machine takes the free number (%d)" % third.player_number)
	_check(not host.game.players[1].gone and host.game.players[1].alive, "the ship of the new player comes back in the host's game")
	_check(not second.game.players[1].gone and second.game.players[1].alive, "the other joiner sees the new player's ship come back")

	var slow := Machine.join(root, _lagged(network, 300.0, 4), Pilot.new())
	machines.append(slow)
	_run_on(machines, _now + 3000.0)
	_check(slow.ended == Machine.Ended.REFUSED, "the host refuses a machine at 300 ms of lag (%d)" % slow.ended)
	_check(host.game.players.size() == 4 and host.game.players[3].gone and host._free_players == PackedInt32Array([3]), "a refused machine's player leaves at once")
	machines.erase(slow)

	second_link.lag_msec = 300.0
	_run_on(machines, _now + 8000.0)
	_check(second.ended == Machine.Ended.NONE, "a joiner that is too slow for less than 10 s stays")
	_run_on(machines, _now + 4000.0)
	_check(second.ended == Machine.Ended.TOO_SLOW, "the host drops a joiner that stays too slow for 10 s (%d)" % second.ended)
	_check(host.game.players[2].gone, "its player leaves")
	machines.erase(second)

	# third goes quiet: it stops ticking.
	machines.erase(third)
	_run_on(machines, _now + 4000.0)
	_check(not host.game.players[1].gone, "the host waits up to 5 s for a quiet machine")
	_run_on(machines, _now + 1500.0)
	_check(host.game.players[1].gone, "the host drops a machine that is quiet for 5 s")
	# The host goes quiet for third, which ticks again.
	_run_on([third] as Array[Machine], _now + 5500.0)
	_check(third.ended == Machine.Ended.LOST or third.ended == Machine.Ended.NONE, "a dropped joiner stops")
	_check(third.ended == Machine.Ended.LOST, "a joiner that hears nothing from the host for 5 s stops (%d)" % third.ended)
	_leave([host, first, second, third, slow])


## A host that quits says so, and its joiner stops at once.
func _test_a_joiner_hears_that_the_host_left() -> void:
	var machines := _play(2, 100.0, 10.0, 0.0, 1000.0)
	machines[0].leave()
	_run_on([machines[1]] as Array[Machine], _now + 400.0)
	_check(machines[1].ended == Machine.Ended.HOST_LEFT, "a joiner hears that the host left (%d)" % machines[1].ended)
	_leave(machines)


## Ticks only these machines, each by the test's clock, until the time.
func _run_on(machines: Array[Machine], until_msec: float, links: Array[Lag] = []) -> void:
	while _now < until_msec:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
		for link in links:
			link.receive()


## The host goes to the next level. Each joiner hears it, and joins the host's next machine over the same connection,
## as a world does when it loads the next level. One joiner loses the first message: the host sends it again, because
## that joiner still sends commands of the level before. Each joiner's players keep their kills and drones.
func _test_every_machine_goes_to_the_next_level() -> void:
	_now = 0.0
	var start := _level_named("Mine")
	Levels.current = start
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), CalmWanderPilot.new(0.0), 0.0)
	var links: Array[Lag] = [_lagged(network, 50.0, 7), _lagged(network, 50.0, 8)]
	var joiners: Array[Machine] = [Machine.join(root, links[0], CalmWanderPilot.new(10.0)), Machine.join(root, links[1], CalmWanderPilot.new(20.0))]
	_run_on([host, joiners[0], joiners[1]] as Array[Machine], 2000.0)
	_check(joiners.all(func(joiner: Machine) -> bool: return joiner.is_playing()), "both joiners play the first level")
	for i in 2:
		var seat := host.game.seat_of(host.game.players[joiners[i].player_number])
		seat.kills = 3 + i
		seat.drones = 5 + i
	var heard := [0, 0]
	for i in 2:
		joiners[i].next_level_asked.connect(func(level: int) -> void: heard[i] = level + 1 if heard[i] == 0 or i == 0 else heard[i] + 100)
	var next := (start + 1) % Levels.ALL.size()
	var carried := host.next_level(next)
	_check(carried.get("joiners", {}).size() == 2, "the host carries both joiners to its next machine")
	# The host's world frees its game and makes a new machine on the same connection. It sends no leave.
	host.ended = Machine.Ended.LEFT
	host.leave()
	Levels.current = next
	var next_host := Machine.host(root, host.connection, CalmWanderPilot.new(0.0), _now)
	next_host.took_over(carried)
	var machines: Array[Machine] = [next_host, joiners[0], joiners[1]]
	var moved := [false, false]
	var until := _now + 4000.0
	while _now < until:
		_now += 1.0
		for machine in machines:
			machine.tick(_now)
		for link in links:
			link.receive()
		for i in 2:
			# The second joiner does as if it lost the first message: it goes only when it hears it again.
			var goes: bool = heard[0] != 0 if i == 0 else heard[1] > 100
			if goes and not moved[i]:
				moved[i] = true
				joiners[i].ended = Machine.Ended.LEFT
				joiners[i].leave()
				joiners[i] = Machine.join(root, links[i], CalmWanderPilot.new(10.0 + 10.0 * i))
				machines[1 + i] = joiners[i]
	_check(heard[0] == next + 1, "the first joiner hears the next level (%d)" % (heard[0] - 1))
	_check(moved[1], "the host asks again a joiner that lost the message, while it sends commands of the level before")
	_check(next_host.game.players.size() == 3 and joiners.all(func(joiner: Machine) -> bool: return joiner.is_playing()), "both joiners join the host's next level (%d players)" % next_host.game.players.size())
	_check(Levels.current == next, "every machine plays the next level")
	for i in 2:
		var number := joiners[i].player_number
		var on_host := next_host.game.seat_of(next_host.game.players[number])
		var on_joiner := joiners[i].game.seat_of(joiners[i].game.players[number])
		_check(on_host.kills == 3 + i and on_host.drones == 5 + i, "the host's next level keeps joiner %d's kills and drones (%d, %d)" % [i + 1, on_host.kills, on_host.drones])
		_check(on_joiner.kills == 3 + i and on_joiner.drones == 5 + i, "joiner %d shows its own kills and drones from the host (%d, %d)" % [i + 1, on_joiner.kills, on_joiner.drones])
	_leave([next_host, joiners[0], joiners[1]])
	Levels.current = start


## A joiner at 200 ms of lag is slow, and every machine knows it. The host and a joiner at 50 ms are not. When the
## slow joiner's lag falls, the mark goes.
func _test_every_machine_knows_who_is_slow() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), CalmWanderPilot.new(0.0), 0.0)
	var slow_link := _lagged(network, 200.0, 5)
	var slow := Machine.join(root, slow_link, CalmWanderPilot.new(10.0))
	var quick := Machine.join(root, _lagged(network, 50.0, 6), CalmWanderPilot.new(20.0))
	var machines: Array[Machine] = [host, slow, quick]
	_run_on(machines, 3000.0)
	var seen := []
	var wanted := [false, false, false]
	wanted[slow.player_number] = true
	for machine in machines:
		seen.append([machine.is_slow(0), machine.is_slow(1), machine.is_slow(2)])
	_check(seen.all(func(each: Array) -> bool: return each == wanted), "every machine knows that the player at 200 ms is slow, and that the others are not (%s)" % [seen])
	_check(slow.ended == Machine.Ended.NONE, "a slow player under 250 ms stays")
	slow_link.lag_msec = 50.0
	_run_on(machines, _now + 3000.0)
	var number := slow.player_number
	_check(not host.is_slow(number) and not slow.is_slow(number) and not quick.is_slow(number), "when the lag falls, the player is no longer slow")
	_leave(machines)


## A joiner of another build hears the host's build, and stops. The host adds no player for it. A hello of an older
## message version gets the same answer. A joiner of the same build joins.
func _test_the_host_refuses_another_build() -> void:
	_check(Build.id().begins_with(str(ProjectSettings.get_setting("application/config/version"))) and Build.id().length() > 6, "the game knows its build (%s)" % Build.id())
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), CalmWanderPilot.new(0.0), 0.0)
	var other := Machine.join(root, _lagged(network, 50.0, 7), Pilot.new())
	other.build = "0.0.1 other"
	var machines: Array[Machine] = [host, other]
	_run_on(machines, 1000.0)
	_check(other.ended == Machine.Ended.WRONG_BUILD and other.host_build == host.build and not other.is_playing(), "a joiner of another build stops, and knows the host's build (%s)" % other.host_build)
	_check(host.game.players.size() == 1, "the host adds no player for a joiner of another build")
	var old := Machine.join(root, network.join(), Pilot.new())
	var hello := PackedByteArray([Machine.Kind.HELLO, Machine.VERSION - 1])
	hello.resize(Machine.HELLO_SIZE)
	hello.encode_double(2, _now)
	hello[10] = 1
	hello.append_array(host.build.to_utf8_buffer())
	old.connection.send(Connection.HOST, hello)
	machines.append(old)
	_run_on([host] as Array[Machine], _now + 50.0)
	var answers := old.connection.receive().filter(func(message: Connection.Message) -> bool: return message.bytes[0] == Machine.Kind.WRONG_BUILD)
	_check(answers.size() == 1 and host.game.players.size() == 1, "the host refuses a hello of an older message version, with the same build")
	var same := Machine.join(root, _lagged(network, 50.0, 8), Pilot.new())
	machines.append(same)
	_run_on([host, same] as Array[Machine], _now + 1000.0)
	_check(same.is_playing() and same.ended == Machine.Ended.NONE, "a joiner of the same build joins")
	_leave(machines)


## A pilot with a seat, as a player's pilot from the start screen has.
class SeatedPilot extends CalmWanderPilot:
	var seat: Seat

	func _init(start: float, colour: int, kind: String, handicap: int) -> void:
		super(start)
		seat = Seat.new(-1, false, colour)
		seat.ship_kind = kind
		seat.handicap = handicap


## A player changes their colour and handicap in the menu, during the game. The host settles it, and every machine
## shows it. A colour that another player has becomes the next free one, and the player's own seat follows. The
## joiner's link loses its first ask and some messages after, so it asks again.
func _test_a_player_changes_colour_and_handicap_in_the_menu() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), SeatedPilot.new(0.0, 0, ShipKinds.DEFAULT, 0), 0.0)
	var lossy := Lag.new(network.join(), 50.0, 10.0, 30.0)
	lossy.clock = func() -> float: return _now
	lossy.random.seed = 12
	var first := Machine.join(root, lossy, SeatedPilot.new(10.0, 1, ShipKinds.DEFAULT, 0))
	var second := Machine.join(root, _lagged(network, 50.0, 13), SeatedPilot.new(20.0, 3, ShipKinds.DEFAULT, 0))
	var machines: Array[Machine] = [host, first, second]
	_run_on(machines, 2500.0)
	_check(machines.all(func(machine: Machine) -> bool: return machine.is_playing()), "the three machines play")
	var number := first.player_number
	var own: Seat = first._pilots[0].seat
	# The first joiner's player asks for the second joiner's colour, and a handicap of 2.
	own.colour = 3
	own.handicap = 2
	first.change_seat(0)
	# The link loses every message for a moment, so the first ask is lost.
	var lost_before := lossy.lost_in_100
	lossy.lost_in_100 = 100.0
	_run_on(machines, _now + 300.0)
	lossy.lost_in_100 = lost_before
	_run_on(machines, _now + 2000.0)
	var seen := machines.map(func(machine: Machine) -> Array: return [machine._seats[number][0], machine._seats[number][2], machine.game.seat_of(machine.game.players[number]).colour])
	_check(seen.all(func(each: Array) -> bool: return each == [4, 2, 4]), "every machine shows the next free colour and the new handicap (%s)" % [seen])
	_check(own.colour == 4 and own.handicap == 2, "the player's own seat follows the colour that the host settled (%d)" % own.colour)
	_check(first.next_free_colour(0, -1) == 2 and first.next_free_colour(0, 1) == 5, "the menu's next colour skips the colours of every player in the game")
	# The host's own player changes colour. Every joiner shows it.
	host._pilots[0].seat.colour = 5
	host.change_seat(0)
	_run_on(machines, _now + 1000.0)
	_check(machines.all(func(machine: Machine) -> bool: return machine._seats[0][0] == 5), "every machine shows the host's player's new colour")
	_leave(machines)


## Each player flies the ship, colour, and handicap that they chose, on every machine. Two players who chose one colour
## get two: the host's player keeps it, and the joiner gets the next free one. A new player in the place of one who
## left gets a new ship of their own kind on every machine.
func _test_every_machine_seats_each_player_as_they_chose() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := Machine.host(root, network.join(), SeatedPilot.new(0.0, 2, ShipKinds.CUBES, 1), 0.0)
	var first_link := _lagged(network, 50.0, 9)
	var first := Machine.join(root, first_link, SeatedPilot.new(10.0, 2, ShipKinds.TRI_HUMP, 3))
	var other := Machine.join(root, _lagged(network, 50.0, 10), CalmWanderPilot.new(20.0))
	var machines: Array[Machine] = [host, first, other]
	_run_on(machines, 1500.0)
	var number := first.player_number
	var seen := []
	for machine in machines:
		var players := machine.game.players
		seen.append([players[0].kind, players[0].colour == Palette.COLOURS[2], players[number].kind,
				players[number].colour == Palette.COLOURS[3], machine.game.seat_of(players[number]).handicap])
	_check(seen.all(func(each: Array) -> bool: return each == [ShipKinds.CUBES, true, ShipKinds.TRI_HUMP, true, 3]), "every machine has each player's kind, colour, and handicap, and the joiner who chose the host's colour gets the next (%s)" % [seen])
	var colours := {}
	for ship in host.game.players:
		colours[ship.colour] = true
	_check(colours.size() == 3, "no two players share a colour")

	first.leave()
	machines.erase(first)
	_run_on(machines, _now + 600.0, [first_link])
	var old := other.game.players[number]
	var late := Machine.join(root, _lagged(network, 50.0, 11), SeatedPilot.new(30.0, 0, ShipKinds.CUBES, 0))
	machines.append(late)
	_run_on(machines, _now + 1500.0)
	_check(late.player_number == number, "the new player takes the free number")
	var kinds := machines.map(func(machine: Machine) -> String: return machine.game.players[number].kind)
	_check(kinds.all(func(kind: String) -> bool: return kind == ShipKinds.CUBES), "every machine gives the new player a ship of their own kind (%s)" % [kinds])
	_check(not is_instance_valid(old) or old.is_queued_for_deletion() or not old.is_inside_tree(), "the left player's ship goes")
	_check(other.game.players[number].alive and other.game.players[number].visible and not other.game.players[number].gone, "the new player's ship shows on another joiner")
	_check(late.ship == late.game.players[number] and late.ships[0] == late.ship, "the new player's machine flies the new ship")
	_leave(machines)


## The host's game destroys a ship, as a bolt would, and counts it.
func _destroy(host: Machine, shooter: int, target: int) -> void:
	var ship := host.game.players[target]
	if ship.take_damage(1000.0):
		host.game._on_body_destroyed(host.game.players[shooter], ship)


## A match of first to 1 kill. The host's game ends it, and every joiner's game ends it too, once, with the same winner.
## A destroyed ship's countdown shows on a joiner, as the host counts it.
func _test_every_machine_shows_the_host_match() -> void:
	Setup.win_rule = &"kills"
	Setup.win_count = 2
	var machines := _play(3, 100.0, 10.0, 0.0, 1500.0)
	var host: Machine = machines[0]
	var watcher: Machine = machines[2]
	var overs := [0]
	watcher.game.match_over.connect(func(_winner: Ship) -> void: overs[0] += 1)
	_destroy(host, 0, 1)
	_run(machines, _now + 600.0)
	var back_in := watcher.game.players[1].respawn_in()
	_check(back_in > 0.0 and back_in < INF, "a joiner shows the host's countdown for a destroyed ship, not out of lives (%.2f)" % back_in)
	_check(watcher.game.match_state.kills(watcher.game.players[0]) == 1 and watcher.game.match_state.status(watcher.game.players[0]) == "First to 2: 1", "every machine counts the host's kills toward the win")
	_check(not watcher.game.match_state.over, "the match goes on until the count")
	_destroy(host, 0, 2)
	# Long enough for the host to send the match again.
	_run(machines, _now + 1500.0)
	_check(host.game.match_state.over and host.game.match_state.winner == host.game.players[0], "the host's game ends the match")
	var ended := machines.all(func(machine: Machine) -> bool: return machine.game.match_state.over and machine.game.match_state.winner == machine.game.players[0])
	_check(ended and overs[0] == 1, "every joiner's game ends the match once, with the host's winner (%d)" % overs[0])
	_leave(machines)
	Setup.win_rule = &"none"
	Setup.win_count = 10


## A match of 1 life each. A ship that is out stays out on every machine, and the pictures go on. When a player leaves,
## the last ship that flies wins.
func _test_the_lives_rule_online() -> void:
	Setup.win_rule = &"lives"
	Setup.win_count = 1
	var machines := _play(3, 100.0, 10.0, 0.0, 1500.0)
	var host: Machine = machines[0]
	var out: Machine = machines[1]
	_destroy(host, 0, 1)
	var step := out.picture_step
	_run(machines, _now + 800.0)
	_check(out.picture_step > step + 30, "pictures go on when a ship is out (%d, %d)" % [step, out.picture_step])
	_check(machines.all(func(machine: Machine) -> bool: return machine.game.players[1].respawn_in() == INF and machine.game.match_state.status(machine.game.players[1]) == "Out"), "every machine shows that the ship is out")
	_check(not host.game.match_state.over, "two ships still fly")
	machines[2].leave()
	# The lag tool still sends the machine's last message.
	_run_on([host, out] as Array[Machine], _now + 800.0, [machines[2].connection as Lag])
	_check(host.game.match_state.over and host.game.match_state.winner == host.game.players[0], "when a player leaves, the last ship that flies wins")
	_check(out.game.match_state.over and out.game.match_state.winner == out.game.players[0], "a joiner whose ship is out sees who won")
	_leave(machines)
	Setup.win_rule = &"none"
	Setup.win_count = 10
