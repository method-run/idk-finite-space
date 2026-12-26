class_name StunCheck
extends RefCounted
## Online, on a host by address: asks a STUN server on the internet which address this computer's messages come from.
## That is the address that friends on the internet join at. See Intro, whose Host online shows it.
##
## The question is one small UDP message, with no name in it. The server sees this computer's address on the internet,
## as every server on the internet does. The check asks one server, then the next one when the first does not answer.
##
## The check does not prove that the game's port is open: a STUN server answers to another port of this computer. With
## the router's answer, it shows when an internet provider or a second router shares the address. See PortOpener.

## ASKING: no server has answered yet. FOUND: a server gave the address. NO_ANSWER: no server answered in time.
enum State { ASKING, FOUND, NO_ANSWER }

## The STUN servers, in order: [name, port]. Both are free, and are there for programs such as games.
const SERVERS: Array = [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302]]
## How long the check waits for each server, and how often it asks again while it waits, in milliseconds.
const WAIT_MSEC := 2000.0
const ASK_AGAIN_MSEC := 500.0
## A STUN message: its kinds, the fixed number that each message carries, and the kinds of address in an answer.
const BINDING_REQUEST := 0x0001
const BINDING_ANSWER := 0x0101
const MAGIC := 0x2112A442
const MAPPED_ADDRESS := 0x0001
const XOR_MAPPED_ADDRESS := 0x0020

var state := State.ASKING
## This computer's address on the internet, once a server gave it.
var address := ""
## The time in milliseconds. A test gives its own clock.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1000.0

var _servers: Array
var _server := -1
var _udp := PacketPeerUDP.new()
var _id := PackedByteArray()
var _resolving := -1
var _server_address := ""
var _started_msec := 0.0
var _asked_msec := -INF


## servers: [name or address, port] each. A test gives a STUN server of its own, on this computer.
func _init(servers: Array = SERVERS) -> void:
	_servers = servers


## Starts the check. Call poll() each frame until it is done.
func start() -> void:
	if _udp.bind(0) != OK:
		state = State.NO_ANSWER
		return
	_next_server()


## Takes the answer, and asks again or asks the next server. Returns true when the check is done.
func poll() -> bool:
	if state != State.ASKING:
		return true
	var now: float = clock.call()
	if _resolving >= 0:
		match IP.get_resolve_item_status(_resolving):
			IP.RESOLVER_STATUS_DONE:
				_server_address = IP.get_resolve_item_address(_resolving)
				IP.erase_resolve_item(_resolving)
				_resolving = -1
			IP.RESOLVER_STATUS_WAITING:
				if now - _started_msec >= WAIT_MSEC:
					_next_server()
				return false
			_:
				IP.erase_resolve_item(_resolving)
				_resolving = -1
				_next_server()
				return state != State.ASKING
	while _udp.get_available_packet_count() > 0:
		var bytes := _udp.get_packet()
		if _udp.get_packet_ip() != _server_address:
			continue
		var found := read_answer(bytes, _id)
		if found != "":
			address = found
			state = State.FOUND
			close()
			return true
	if now - _started_msec >= WAIT_MSEC:
		_next_server()
		return state != State.ASKING
	if now - _asked_msec >= ASK_AGAIN_MSEC:
		_asked_msec = now
		_udp.set_dest_address(_server_address, _servers[_server][1])
		_udp.put_packet(request(_id))
	return false


func close() -> void:
	_udp.close()
	if _resolving >= 0:
		IP.erase_resolve_item(_resolving)
		_resolving = -1


func _next_server() -> void:
	_server += 1
	if _server >= _servers.size():
		state = State.NO_ANSWER
		close()
		return
	_started_msec = clock.call()
	_asked_msec = -INF
	_id = PackedByteArray()
	for i in 12:
		_id.append(randi() % 256)
	var name: String = _servers[_server][0]
	if name.is_valid_ip_address():
		_server_address = name
	else:
		_server_address = ""
		_resolving = IP.resolve_hostname_queue_item(name, IP.TYPE_IPV4)


## A STUN binding request with this id of 12 bytes.
static func request(id: PackedByteArray) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_u16(0, _big(BINDING_REQUEST, 2))
	bytes.encode_u16(2, 0)
	bytes.encode_u32(4, _big(MAGIC, 4))
	bytes.append_array(id)
	return bytes


## The IPv4 address in a STUN answer to the request with this id, or "" when the bytes are not such an answer.
static func read_answer(bytes: PackedByteArray, id: PackedByteArray) -> String:
	if bytes.size() < 20 or _read(bytes, 0, 2) != BINDING_ANSWER or _read(bytes, 4, 4) != MAGIC or bytes.slice(8, 20) != id:
		return ""
	var end := mini(bytes.size(), 20 + _read(bytes, 2, 2))
	var at := 20
	var plain := ""
	while at + 4 <= end:
		var kind := _read(bytes, at, 2)
		var size := _read(bytes, at + 2, 2)
		var value := at + 4
		# An address: a byte of nothing, the family (1 for IPv4), the port, and the address.
		if (kind == XOR_MAPPED_ADDRESS or kind == MAPPED_ADDRESS) and size >= 8 and value + 8 <= end and bytes[value + 1] == 1:
			var number := _read(bytes, value + 4, 4)
			if kind == XOR_MAPPED_ADDRESS:
				return _ipv4(number ^ MAGIC)
			plain = _ipv4(number)
		at = value + size + (4 - size % 4) % 4
	return plain


## Reads a number of size bytes, the biggest byte first, as the network sends it.
static func _read(bytes: PackedByteArray, at: int, size: int) -> int:
	var number := 0
	for i in size:
		number = (number << 8) | bytes[at + i]
	return number


## A number of size bytes with its bytes turned around, so that encode_u16() and encode_u32() write the biggest first.
static func _big(number: int, size: int) -> int:
	var turned := 0
	for i in size:
		turned = (turned << 8) | ((number >> (8 * i)) & 0xFF)
	return turned


static func _ipv4(number: int) -> String:
	return "%d.%d.%d.%d" % [(number >> 24) & 0xFF, (number >> 16) & 0xFF, (number >> 8) & 0xFF, number & 0xFF]
