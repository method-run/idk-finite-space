class_name Connection
extends RefCounted
## A machine's link to the other machines in an online game. It sends messages and receives them.
##
## The game talks only to a connection. It never knows how the messages travel: over Steam, over ENet, or inside one
## Godot for a test. So a new way to travel needs only a new kind of connection.
##
## A message is bytes. It can arrive late, out of order, or never, as on the internet. The game sends again what
## must arrive.

## Sends a message to every other machine.
const EVERYONE := -1
## The host is always machine 0.
const HOST := 0


## A message that arrived, and the machine that sent it.
class Message:
	var from := 0
	var bytes := PackedByteArray()

	func _init(sender := 0, data := PackedByteArray()) -> void:
		from = sender
		bytes = data


## This machine's number. The host is HOST.
func machine() -> int:
	return HOST


## Sends a message to one machine, or to EVERYONE.
func send(_to: int, _bytes: PackedByteArray) -> void:
	pass


## The messages that arrived since the last call, oldest first. A message with no bytes says that the link to its
## machine closed: that machine quit, or the way between the machines broke.
func receive() -> Array[Message]:
	return []


## True when this machine links to every other machine directly, as over Steam. Then a joiner sends its commands to
## every machine at once, and they do not wait for the host to pass them on. False when every message between joiners
## goes through the host, as over ENet.
func links_every_machine() -> bool:
	return false


## Breaks the links to the other machines. The connection sends and receives nothing after it.
func close() -> void:
	pass
