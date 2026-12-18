extends SceneTree
## Checks the connection between machines in one Godot, and the lag tool, without a window.
## Run from the repository root: npm test

var _failures := 0
## The time now for the lag tools, in milliseconds. The tests move it.
var _now := 0.0


func _init() -> void:
	_test_a_local_network_delivers_at_once()
	_test_no_lag_delivers_at_once()
	_test_lag_delays_each_way_by_half()
	_test_shake_spreads_the_delays()
	_test_lost_messages()
	_test_the_same_seed_gives_the_same_result()
	_test_the_command_line()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _bytes(number: int) -> PackedByteArray:
	return var_to_bytes(number)


func _number(message: Connection.Message) -> int:
	return bytes_to_var(message.bytes)


func _lagged(inner: Connection, lag: float, shake: float, lost: float, seed: int) -> Lag:
	var tool := Lag.new(inner, lag, shake, lost)
	tool.clock = func() -> float: return _now
	tool.random.seed = seed
	return tool


func _test_a_local_network_delivers_at_once() -> void:
	var network := LocalNetwork.new()
	var host := network.join()
	var first := network.join()
	var second := network.join()
	_check(host.machine() == Connection.HOST and first.machine() == 1 and second.machine() == 2, "the machines are numbered in the order they join, from the host")
	host.send(1, _bytes(10))
	host.send(1, _bytes(11))
	first.send(Connection.EVERYONE, _bytes(20))
	var at_first := first.receive()
	_check(at_first.size() == 2 and _number(at_first[0]) == 10 and _number(at_first[1]) == 11, "a message to one machine arrives there at once, in order")
	_check(at_first[0].from == Connection.HOST, "a message says which machine sent it")
	var at_host := host.receive()
	var at_second := second.receive()
	_check(at_host.size() == 1 and _number(at_host[0]) == 20 and at_host[0].from == 1, "a message to everyone reaches the host")
	_check(at_second.size() == 1 and _number(at_second[0]) == 20, "a message to everyone reaches each other machine, and a message to one machine reaches only it")
	_check(first.receive().is_empty(), "a machine does not receive its own message to everyone, nor a message twice")


func _test_no_lag_delivers_at_once() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := network.join()
	var joiner := _lagged(network.join(), 0.0, 0.0, 0.0, 1)
	joiner.send(Connection.HOST, _bytes(1))
	host.send(1, _bytes(2))
	_check(host.receive().size() == 1, "with no lag, a message goes out at once")
	_check(joiner.receive().size() == 1, "with no lag, a message comes in at once")


## lag=100 on one machine: a message takes 50 ms each way, so 100 ms there and back.
func _test_lag_delays_each_way_by_half() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := network.join()
	var joiner := _lagged(network.join(), 100.0, 0.0, 0.0, 1)
	joiner.send(Connection.HOST, _bytes(1))
	_now = 49.0
	joiner.receive()
	_check(host.receive().is_empty(), "a message from a lagged machine has not left after 49 ms")
	_now = 50.0
	joiner.receive()
	var at_host := host.receive()
	_check(at_host.size() == 1 and _number(at_host[0]) == 1, "a message from a lagged machine leaves after 50 ms")
	host.send(1, _bytes(2))
	var early := 0
	# The game asks for messages each step. Here the test asks each millisecond.
	for ms in range(50, 100):
		_now = float(ms)
		early += joiner.receive().size()
	_check(early == 0, "the answer has not come back 99 ms after the first message left")
	_now = 100.0
	var at_joiner := joiner.receive()
	_check(at_joiner.size() == 1 and _number(at_joiner[0]) == 2, "the answer comes back 100 ms after the first message left")


func _test_shake_spreads_the_delays() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := network.join()
	var joiner := _lagged(network.join(), 100.0, 10.0, 0.0, 2)
	var sent := {}
	var earliest := INF
	var latest := 0.0
	var out_of_order := 0
	var last := -1
	var count := 0
	# One message each step of the game, for 10 s. The test moves the clock 1 ms at a time.
	for ms in 10100:
		_now = float(ms)
		if ms < 10000 and ms % 17 == 0:
			sent[count] = _now
			joiner.send(Connection.HOST, _bytes(count))
			count += 1
		joiner.receive()
		for message in host.receive():
			var number := _number(message)
			var delay: float = _now - sent[number]
			earliest = minf(earliest, delay)
			latest = maxf(latest, delay)
			if number < last:
				out_of_order += 1
			last = maxi(last, number)
	_check(earliest >= 40.0 and latest <= 60.0, "with shake=10, each delay is 50 ms, give or take 10 ms (%.0f to %.0f ms)" % [earliest, latest])
	_check(earliest < 42.0 and latest > 58.0, "with shake=10, the delays spread across the whole range (%.0f to %.0f ms)" % [earliest, latest])
	_check(out_of_order > 0, "with shake, some messages arrive out of order (%d did)" % out_of_order)
	_check(joiner.waiting() == 0, "every message leaves the tool in the end")


func _test_lost_messages() -> void:
	_now = 0.0
	var network := LocalNetwork.new()
	var host := network.join()
	var joiner := _lagged(network.join(), 0.0, 0.0, 1.0, 3)
	for i in 20000:
		joiner.send(Connection.HOST, _bytes(i))
	var arrived := host.receive().size()
	var lost := 20000 - arrived
	_check(lost > 140 and lost < 260, "with lost=1, about 1 message in 100 is lost on the way out (%d of 20000)" % lost)
	for i in 20000:
		host.send(1, _bytes(i))
	lost = 20000 - joiner.receive().size()
	_check(lost > 140 and lost < 260, "with lost=1, about 1 message in 100 is lost on the way in (%d of 20000)" % lost)


func _test_the_same_seed_gives_the_same_result() -> void:
	var runs: Array[Array] = []
	for run in 2:
		_now = 0.0
		var network := LocalNetwork.new()
		var host := network.join()
		var joiner := _lagged(network.join(), 100.0, 10.0, 5.0, 4)
		var arrivals: Array = []
		for ms in 2000:
			_now = float(ms)
			if ms % 17 == 0:
				joiner.send(Connection.HOST, _bytes(ms))
			joiner.receive()
			for message in host.receive():
				arrivals.append([ms, _number(message)])
		runs.append(arrivals)
	_check(runs[0] == runs[1], "the lag tool gives the same result each time with the same seed and clock")


func _test_the_command_line() -> void:
	var settings := Lag.read_command_line(PackedStringArray(["host", "lag=100", "shake=10", "lost=1.5"]))
	_check(settings == {"lag": 100.0, "shake": 10.0, "lost": 1.5}, "the command line sets the lag, the shake, and the lost messages")
	_check(Lag.read_command_line(PackedStringArray(["host", "bots=1"])).is_empty(), "with no lag on the command line, there is no lag tool")
	_check(Lag.read_command_line(PackedStringArray(["lag=fast"])).is_empty(), "a lag that is not a number is not used")
	var inner := LocalNetwork.new().join()
	_check(Lag.from_command_line(inner) == inner, "with no lag on the command line, the connection is used as it is")
