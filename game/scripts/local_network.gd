class_name LocalNetwork
extends RefCounted
## Machines inside one Godot, for tests: a message arrives at once, in order. Put a Lag on a machine's connection to
## make the messages late, shaken, or lost.

var _inboxes: Array[Array] = []
## True to act as Steam: each machine links to every other. The messages travel the same way either way.
var direct := false


## Adds a machine, and returns its connection. The first machine is the host.
func join() -> Connection:
	_inboxes.append([])
	return LocalConnection.new(self, _inboxes.size() - 1)


func _deliver(from: int, to: int, bytes: PackedByteArray) -> void:
	for machine in _inboxes.size():
		if machine != from and (to == Connection.EVERYONE or to == machine):
			_inboxes[machine].append(Connection.Message.new(from, bytes))


func _take(machine: int) -> Array[Connection.Message]:
	var arrived: Array[Connection.Message] = []
	arrived.assign(_inboxes[machine])
	_inboxes[machine].clear()
	return arrived


## One machine's connection to the network.
class LocalConnection extends Connection:
	var _network: LocalNetwork
	var _machine := 0

	func _init(network: LocalNetwork, number: int) -> void:
		_network = network
		_machine = number

	func machine() -> int:
		return _machine

	func send(to: int, bytes: PackedByteArray) -> void:
		_network._deliver(_machine, to, bytes)

	func receive() -> Array[Connection.Message]:
		return _network._take(_machine)

	func links_every_machine() -> bool:
		return _network.direct
