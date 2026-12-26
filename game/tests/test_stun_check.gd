extends SceneTree
## Checks the STUN check: its request, how it reads an answer, and a whole check against a STUN server of this test's
## own, on this computer, so that no test asks a real server. The test moves the check's clock itself.
## Run from the repository root: npm test

var _failures := 0
var _now := 0.0


func _init() -> void:
	_check_messages()
	_check_server_answers()
	_check_next_server()
	_check_no_answer()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _check_messages() -> void:
	var id := PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
	var asked := StunCheck.request(id)
	_check(asked.size() == 20 and asked.slice(0, 8) == PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]) \
			and asked.slice(8) == id, "a request is a binding request with the fixed number and the id (%s)" % str(asked))
	_check(StunCheck.read_answer(answer(id, "203.0.113.5", true), id) == "203.0.113.5", "an answer gives the address")
	_check(StunCheck.read_answer(answer(id, "198.51.100.7", false), id) == "198.51.100.7",
			"an answer of an old server, with a plain address, gives it too")
	var other := PackedByteArray([9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9])
	_check(StunCheck.read_answer(answer(other, "203.0.113.5", true), id) == "", "an answer to another request is not taken")
	_check(StunCheck.read_answer(asked, id) == "", "a request is no answer")
	_check(StunCheck.read_answer(PackedByteArray([1, 1, 0]), id) == "", "a short message is no answer")
	var cut := answer(id, "203.0.113.5", true)
	cut.resize(26)
	_check(StunCheck.read_answer(cut, id) == "", "a cut answer gives nothing")


## A server on this computer answers, and the check takes the address that it saw.
func _check_server_answers() -> void:
	var server := PacketPeerUDP.new()
	var port := _bind(server)
	var check := _new_check([["127.0.0.1", port]])
	_run(check, server, 1000.0)
	_check(check.state == StunCheck.State.FOUND and check.address == "127.0.0.1",
			"a server's answer gives this computer's address (%s)" % check.address)
	server.close()


## The first server does not answer, so the check asks the next one.
func _check_next_server() -> void:
	var silent := PacketPeerUDP.new()
	var silent_port := _bind(silent)
	var server := PacketPeerUDP.new()
	var port := _bind(server)
	var check := _new_check([["127.0.0.1", silent_port], ["127.0.0.1", port]])
	_run(check, server, StunCheck.WAIT_MSEC * 2.0)
	_check(silent.get_available_packet_count() > 1, "the check asks the first server again while it waits")
	_check(check.state == StunCheck.State.FOUND and check.address == "127.0.0.1", "then the next server answers")
	silent.close()
	server.close()


func _check_no_answer() -> void:
	var silent := PacketPeerUDP.new()
	var silent_port := _bind(silent)
	var check := _new_check([["127.0.0.1", silent_port], ["127.0.0.1", silent_port]])
	_run(check, null, StunCheck.WAIT_MSEC * 3.0)
	_check(check.state == StunCheck.State.NO_ANSWER and check.address == "", "with no answer, the check ends without an address")
	silent.close()


func _new_check(servers: Array) -> StunCheck:
	_now = 0.0
	var check := StunCheck.new(servers)
	check.clock = func() -> float: return _now
	check.start()
	return check


## Polls the check, and lets the server answer each request, until the check is done or the time comes.
func _run(check: StunCheck, server: PacketPeerUDP, until_msec: float) -> void:
	while _now < until_msec and not check.poll():
		OS.delay_msec(5)
		_now += 50.0
		while server != null and server.get_available_packet_count() > 0:
			var asked := server.get_packet()
			server.set_dest_address(server.get_packet_ip(), server.get_packet_port())
			server.put_packet(answer(asked.slice(8, 20), server.get_packet_ip(), true))


## A STUN answer to the request with this id, which says that it came from the address.
static func answer(id: PackedByteArray, address: String, xor: bool) -> PackedByteArray:
	var parts := address.split(".")
	var number := 0
	for part in parts:
		number = (number << 8) | part.to_int()
	if xor:
		number ^= StunCheck.MAGIC
	var bytes := PackedByteArray([0x01, 0x01, 0, 12, 0x21, 0x12, 0xA4, 0x42])
	bytes.append_array(id)
	var kind := StunCheck.XOR_MAPPED_ADDRESS if xor else StunCheck.MAPPED_ADDRESS
	bytes.append_array([kind >> 8, kind & 0xFF, 0, 8, 0, 1, 0x12, 0x34])
	bytes.append_array([(number >> 24) & 0xFF, (number >> 16) & 0xFF, (number >> 8) & 0xFF, number & 0xFF])
	return bytes


## Binds the socket to a free port of this computer. Returns the port.
func _bind(udp: PacketPeerUDP) -> int:
	for i in 20:
		var port := randi_range(42000, 48000)
		if udp.bind(port, "127.0.0.1") == OK:
			return port
	return 0
