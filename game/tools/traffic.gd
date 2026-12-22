extends SceneTree
## Measures the online traffic: 4 players on 4 machines in the Noodleverse, with drones, ribbons, and firing, at 50 ms
## of lag, for SECONDS of play. Run from the repository root:
##   sh scripts/godot.sh --headless --path game -s tools/traffic.gd
## It prints what the host and one joiner send and receive each second, by kind of message. The messages' bytes leave
## out what UDP and ENet add to each message: about PACKET_BYTES. The total with it is the line's last number.

const FRAME_MSEC := 1000.0 / 60.0
const SECONDS := 20.0
## What IPv4, UDP, and ENet add to each message, in bytes: 20 + 8 for IPv4 and UDP, about 10 for ENet's header and
## its command, and 1 for the connection's own byte. Over Steam's relays it is about the same.
const PACKET_BYTES := 39

var _now := 0.0
var _started := false


## A connection that counts what passes through it.
class CountingConnection:
	extends Connection

	var sent := {}
	var sent_bytes := {}
	## How many machines a message to everyone reaches from this machine. Over ENet, the host sends one copy to each
	## joiner, and relays a joiner's message to everyone to each other joiner.
	var everyone_copies := 1
	var to_everyone := {}
	var to_everyone_bytes := {}
	var received := {}
	var received_bytes := {}
	var _inner: Connection

	func _init(inner: Connection) -> void:
		_inner = inner

	func machine() -> int:
		return _inner.machine()

	func send(to: int, bytes: PackedByteArray) -> void:
		_count(sent, sent_bytes, bytes, everyone_copies if to == Connection.EVERYONE else 1)
		if to == Connection.EVERYONE:
			_count(to_everyone, to_everyone_bytes, bytes, 1)
		_inner.send(to, bytes)

	func receive() -> Array[Connection.Message]:
		var messages := _inner.receive()
		for message in messages:
			_count(received, received_bytes, message.bytes, 1)
		return messages

	func close() -> void:
		_inner.close()

	func reset() -> void:
		for each in [sent, sent_bytes, received, received_bytes, to_everyone, to_everyone_bytes]:
			each.clear()

	func _count(counts: Dictionary, bytes_by_kind: Dictionary, bytes: PackedByteArray, times: int) -> void:
		var kind: String = Machine.Kind.find_key(int(bytes[0])) if not bytes.is_empty() else "CLOSED"
		if kind == null:
			kind = str(bytes[0])
		counts[kind] = counts.get(kind, 0) + times
		bytes_by_kind[kind] = bytes_by_kind.get(kind, 0) + bytes.size() * times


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


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	Levels.current = 0
	var counters: Array[CountingConnection] = []
	var network := LocalNetwork.new()
	var clock := func() -> float: return _now
	var machines: Array[Machine] = []
	counters.append(CountingConnection.new(network.join()))
	machines.append(Machine.host(root, counters[0], WanderPilot.new(0.0), 0.0))
	counters[0].everyone_copies = 3
	for number in range(1, 4):
		var link := Lag.new(network.join(), 50.0, 10.0, 0.0)
		link.clock = clock
		link.random.seed = number
		counters.append(CountingConnection.new(link))
		machines.append(Machine.join(root, counters[number], WanderPilot.new(number * 10.0)))
	_run(machines, 3000.0)
	for counter in counters:
		counter.reset()
	_run(machines, _now + SECONDS * 1000.0)
	var host: Machine = machines[0]
	print("4 machines, 4 ships, %d drones, %d ribbons, at 50 ms of lag, for %d s:" % [host.game.drones().size(),
			host.game.ribbons.strands.size(), SECONDS])
	_print("Host sends", counters[0].sent, counters[0].sent_bytes, 1)
	# Over ENet, the host passes each joiner's message to everyone on to the 2 other joiners.
	var relayed := {}
	var relayed_bytes := {}
	for number in range(1, 4):
		for kind: String in counters[number].to_everyone:
			relayed[kind] = relayed.get(kind, 0) + counters[number].to_everyone[kind] * 2
			relayed_bytes[kind] = relayed_bytes.get(kind, 0) + counters[number].to_everyone_bytes[kind] * 2
	if not relayed.is_empty():
		_print("Host relays, over ENet", relayed, relayed_bytes, 1)
	_print("Host receives", counters[0].received, counters[0].received_bytes, 1)
	_print("Joiner sends", counters[1].sent, counters[1].sent_bytes, 1)
	_print("Joiner receives", counters[1].received, counters[1].received_bytes, 1)
	for machine in machines:
		machine.leave()
	quit(0)
	return true


## Prints one way's traffic each second, by kind of message. copies is how many machines each message goes to: the
## host sends each message to each joiner.
func _print(what: String, counts: Dictionary, bytes: Dictionary, copies: int) -> void:
	var total_messages := 0.0
	var total_bytes := 0.0
	var kinds := counts.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return bytes[a] > bytes[b])
	var parts: Array[String] = []
	for kind: String in kinds:
		var messages: float = counts[kind] * copies / SECONDS
		var each_bytes: float = bytes[kind] * copies / SECONDS
		total_messages += messages
		total_bytes += each_bytes
		parts.append("%s %.0f/s %.1f KB/s" % [kind, messages, each_bytes / 1000.0])
	print("%s: %.0f messages/s, %.1f KB/s of messages, %.1f KB/s with UDP and ENet" % [what, total_messages,
			total_bytes / 1000.0, (total_bytes + total_messages * PACKET_BYTES) / 1000.0])
	print("    " + ", ".join(parts))


func _run(machines: Array[Machine], until_msec: float) -> void:
	while _now < until_msec:
		_now += FRAME_MSEC
		for machine in machines:
			machine.tick(_now)
