extends SceneTree
## Checks the ENet connection: machines link over this computer's own address, 127.0.0.1, so no other computer and no
## firewall question takes part. The messages travel in real time, so each check waits up to WAIT_MSEC.
## Run from the repository root: npm test

## How long a check waits for messages to arrive, in milliseconds.
const WAIT_MSEC := 2000.0

var _failures := 0
var _port := 0
## The messages that each connection has received, by connection.
var _inbox := {}


func _init() -> void:
	_port = _free_port()
	_check(_port > 0, "a host can listen on a port of 127.0.0.1")
	if _port > 0:
		_test_machine_numbers_and_messages()
		_test_the_fifth_machine_gets_no_number()
		_test_a_joiner_that_leaves_frees_its_number()
		_test_a_bad_packet_changes_nothing()
		_test_a_joiner_that_finds_no_host()
		_test_a_host_and_a_joiner_play()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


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


func _host() -> EnetConnection:
	var host := EnetConnection.listen(_port, "127.0.0.1")
	_inbox[host] = []
	return host


func _joiner() -> EnetConnection:
	var joiner := EnetConnection.join("127.0.0.1", _port)
	_inbox[joiner] = []
	return joiner


## Reads every connection, and keeps what arrives, until done() is true or WAIT_MSEC pass. Returns done().
func _wait(links: Array, done: Callable) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < WAIT_MSEC:
		for link: EnetConnection in links:
			_inbox[link].append_array(link.receive())
		if done.call():
			return true
		OS.delay_msec(1)
	return done.call()


## Reads every connection for a while, to give messages that should not come the time to come.
func _settle(links: Array) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 100:
		for link: EnetConnection in links:
			_inbox[link].append_array(link.receive())
		OS.delay_msec(1)


## The messages that a connection has received, as [from, first byte] pairs. Clears them.
func _took(link: EnetConnection) -> Array:
	var took := []
	for message: Connection.Message in _inbox[link]:
		took.append([message.from, message.bytes[0] if message.bytes.size() > 0 else -1])
	_inbox[link] = []
	return took


func _close(links: Array) -> void:
	for link: EnetConnection in links:
		link.close()
		_inbox.erase(link)


func _test_machine_numbers_and_messages() -> void:
	var host := _host()
	var first := _joiner()
	var links := [host, first]
	_wait(links, first.is_linked)
	var second := _joiner()
	links.append(second)
	_wait(links, second.is_linked)
	_check(host.machine() == Connection.HOST, "the host is machine 0")
	_check(first.machine() == 1 and second.machine() == 2, "the joiners are machines 1 and 2, in the order that they link (%d, %d)" % [first.machine(), second.machine()])
	_check(host.joiners() == 2, "the host has 2 joiners")

	first.send(Connection.HOST, PackedByteArray([10, 11, 12]))
	_wait(links, func() -> bool: return _inbox[host].size() >= 1)
	_settle(links)
	_check(_inbox[host].size() == 1 and _inbox[host][0].bytes == PackedByteArray([10, 11, 12]), "a joiner's message to the host arrives whole")
	_check(_took(host) == [[1, 10]] and _took(second).is_empty() and _took(first).is_empty(), "a joiner's message to the host reaches only the host, and says which joiner sent it")

	first.send(Connection.EVERYONE, PackedByteArray([20]))
	_wait(links, func() -> bool: return _inbox[host].size() >= 1 and _inbox[second].size() >= 1)
	_settle(links)
	_check(_took(host) == [[1, 20]] and _took(second) == [[1, 20]] and _took(first).is_empty(), "a joiner's message to everyone reaches the host and the other joiner, through the host, and not the joiner itself")

	first.send(2, PackedByteArray([30]))
	_wait(links, func() -> bool: return _inbox[second].size() >= 1)
	_settle(links)
	_check(_took(second) == [[1, 30]] and _took(host).is_empty() and _took(first).is_empty(), "a joiner's message to another joiner reaches only that joiner, and says which joiner sent it")

	host.send(2, PackedByteArray([40]))
	host.send(Connection.EVERYONE, PackedByteArray([41]))
	_wait(links, func() -> bool: return _inbox[first].size() >= 1 and _inbox[second].size() >= 2)
	_settle(links)
	var at_second := _took(second)
	at_second.sort()
	_check(_took(first) == [[0, 41]] and at_second == [[0, 40], [0, 41]] and _took(host).is_empty(), "the host's messages reach the machines that they are for, and say that the host sent them")
	_close(links)


func _test_the_fifth_machine_gets_no_number() -> void:
	var host := _host()
	var links := [host]
	for i in Screens.MOST_PLAYERS:
		links.append(_joiner())
	_wait(links, func() -> bool: return host.joiners() >= Screens.MOST_PLAYERS - 1)
	_settle(links)
	var numbers := []
	for joiner: EnetConnection in links.slice(1):
		if joiner.is_linked():
			numbers.append(joiner.machine())
	numbers.sort()
	_check(numbers == [1, 2, 3], "3 joiners get machine numbers 1, 2, and 3, and the fourth joiner gets none (%s)" % str(numbers))
	_close(links)


func _test_a_joiner_that_leaves_frees_its_number() -> void:
	var host := _host()
	var first := _joiner()
	var links := [host, first]
	_wait(links, first.is_linked)
	var second := _joiner()
	links.append(second)
	_wait(links, second.is_linked)
	_close([first])
	links.erase(first)
	_check(not first.is_linked(), "a joiner that closes its connection is not linked")
	_wait(links, func() -> bool: return host.joiners() == 1)
	_check(host.joiners() == 1, "the host lets go of a joiner that leaves")
	_check(_took(host) == [[1, -1]], "the host hears that the joiner left, as a message with no bytes from it")
	var third := _joiner()
	links.append(third)
	_wait(links, third.is_linked)
	_check(third.machine() == 1, "a new joiner takes the number that a joiner left (%d)" % third.machine())
	_close([host])
	links.erase(host)
	_wait(links, func() -> bool: return not second.is_linked() and not third.is_linked())
	_check(not second.is_linked() and not third.is_linked(), "the joiners know when the host goes away")
	_check(_took(second) == [[0, -1]] and _took(third) == [[0, -1]], "each joiner hears that the host left, as a message with no bytes from it")
	_close(links)


## A joiner can send any bytes. The host ignores an empty message and a message for a machine that can not be.
func _test_a_bad_packet_changes_nothing() -> void:
	var host := _host()
	var joiner := _joiner()
	var links := [host, joiner]
	_wait(links, joiner.is_linked)
	var raw: ENetPacketPeer = joiner._host
	raw.send(0, PackedByteArray(), ENetPacketPeer.FLAG_UNSEQUENCED)
	raw.send(0, PackedByteArray([7, 1]), ENetPacketPeer.FLAG_UNSEQUENCED)
	raw.send(0, PackedByteArray([200, 1]), ENetPacketPeer.FLAG_UNSEQUENCED)
	raw.send(1, PackedByteArray([0, 1]), ENetPacketPeer.FLAG_RELIABLE)
	joiner.send(Connection.HOST, PackedByteArray([50]))
	_wait(links, func() -> bool: return _inbox[host].size() >= 1)
	_settle(links)
	_check(_took(host) == [[1, 50]], "the host ignores bad messages from a joiner, and still takes its good ones")
	_check(host.joiners() == 1 and joiner.is_linked(), "bad messages break no link")
	_close(links)


func _test_a_joiner_that_finds_no_host() -> void:
	var joiner := _joiner()
	_wait([joiner], func() -> bool: return false)
	_check(not joiner.is_linked() and joiner.receive().is_empty(), "a joiner with no host to reach gets no number and no messages")
	joiner.send(Connection.HOST, PackedByteArray([1]))
	_close([joiner])
	_check(EnetConnection.join("not an address", _port) == null, "a joiner with a wrong address does not start")


## A host and a joiner play over ENet, in real time, for a second: the joiner joins, and each machine knows the other
## player's commands.
func _test_a_host_and_a_joiner_play() -> void:
	var host_link := _host()
	var joiner_link := _joiner()
	var host := Machine.host(root, host_link, Pilot.new(), Time.get_ticks_usec() / 1000.0)
	var joiner := Machine.join(root, joiner_link, Pilot.new())
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 1000 + WAIT_MSEC:
		var now_msec := Time.get_ticks_usec() / 1000.0
		host.tick(now_msec)
		joiner.tick(now_msec)
		if joiner.is_playing() and joiner.picture_step > 60 and host.commands.size() == 2 \
				and host.commands[1].at(host.step_now - 2) != null:
			break
		OS.delay_msec(1)
	_check(joiner.is_playing() and joiner.player_number == 1, "the joiner joins as player 1")
	_check(joiner.is_playing() and joiner.picture_step > 60, "the joiner gets pictures of the host's game")
	_check(host.commands.size() == 2 and host.commands[1].at(host.step_now - 2) != null, "the host gets the joiner's commands")
	_check(joiner.is_playing() and absi(joiner.step_now - host.step_now) <= 1, "both machines show the same step (%d, %d)" % [host.step_now, joiner.step_now if joiner.is_playing() else -1])
	host.leave()
	joiner.leave()
	_close([host_link, joiner_link])
