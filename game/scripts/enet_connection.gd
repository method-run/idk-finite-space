class_name EnetConnection
extends Connection
## A connection over ENet, for a LAN or a typed address. ENet sends each message over UDP, and a message can arrive
## late, out of order, or never, as the game expects.
##
## The host listens on a port. Each joiner links only to the host, so a message between two joiners goes through the
## host. Each message carries one byte before its own bytes:
## - From a joiner to the host: the machine that the message is for, or EVERYONE. The host knows which joiner sent it,
##   so a joiner can not say that it is another machine.
## - From the host to a joiner: the machine that sent the message. The host passes a joiner's message on to the other
##   joiners at once.
##
## The host gives each joiner its machine number when it links, in a message that ENet sends again until it arrives.
## A joiner's number is NOT_KNOWN until then.

## The port that a host listens on, unless the player asks for another.
const PORT := 41960
## A joiner's machine number before the host gives it one.
const NOT_KNOWN := 255
## The byte that means EVERYONE.
const _EVERYONE_BYTE := 255
## Game messages travel on channel 0, and are not sent again. The machine numbers travel on channel 1, and are.
const _GAME := 0
const _NUMBER := 1
const _CHANNELS := 2
## The most machines in a game: one for each player.
const _MOST_MACHINES := Screens.MOST_PLAYERS

var _enet := ENetConnection.new()
var _machine := NOT_KNOWN
## On a joiner: its link to the host.
var _host: ENetPacketPeer
## On the host: each joiner's link, by machine number.
var _peer_of_machine := {}
## On the host: each joiner's machine number, by link.
var _machine_of_peer := {}
var _arrived: Array[Connection.Message] = []
var _closed := false


## Starts a host that listens on port, at address. "*" listens on every network of this computer. Returns null when the
## port is not free.
static func listen(port := PORT, address := "*") -> EnetConnection:
	var link := EnetConnection.new()
	if link._enet.create_host_bound(address, port, _MOST_MACHINES - 1, _CHANNELS) != OK:
		return null
	link._machine = Connection.HOST
	return link


## Starts a joiner, and links it to the host at address and port. Returns null when the address is wrong. A joiner
## that can not reach the host never gets a machine number: see is_linked().
static func join(address: String, port := PORT) -> EnetConnection:
	var link := EnetConnection.new()
	if link._enet.create_host(1, _CHANNELS) != OK:
		return null
	link._host = link._enet.connect_to_host(address, port, _CHANNELS)
	if link._host == null:
		return null
	return link


func machine() -> int:
	return _machine


## True on the host. True on a joiner once the host has given it a machine number, and until the link breaks.
func is_linked() -> bool:
	return _machine != NOT_KNOWN


## How many joiners are linked to this host.
func joiners() -> int:
	return _peer_of_machine.size()


func send(to: int, bytes: PackedByteArray) -> void:
	if _closed:
		return
	if _machine == Connection.HOST:
		_send_from(Connection.HOST, to, bytes)
	elif _host != null and to != _machine:
		_host.send(_GAME, _with_byte(_EVERYONE_BYTE if to == Connection.EVERYONE else to, bytes),
				ENetPacketPeer.FLAG_UNSEQUENCED)
	_enet.flush()


func receive() -> Array[Connection.Message]:
	while not _closed:
		var event := _enet.service(0)
		var kind: int = event[0]
		if kind == ENetConnection.EVENT_NONE or kind == ENetConnection.EVENT_ERROR:
			break
		var peer: ENetPacketPeer = event[1]
		match kind:
			ENetConnection.EVENT_CONNECT:
				_on_linked(peer)
			ENetConnection.EVENT_DISCONNECT:
				_on_unlinked(peer)
			ENetConnection.EVENT_RECEIVE:
				_on_packet(peer, event[3], peer.get_packet())
	var arrived := _arrived
	_arrived = []
	return arrived


## Breaks every link, and stops listening.
func close() -> void:
	if _closed:
		return
	_closed = true
	for peer: ENetPacketPeer in _machine_of_peer.keys():
		peer.peer_disconnect_now()
	if _host != null:
		_host.peer_disconnect_now()
	_enet.destroy()
	_peer_of_machine.clear()
	_machine_of_peer.clear()
	_host = null
	if _machine != Connection.HOST:
		_machine = NOT_KNOWN


## On the host: passes a message to the machine to, or to every machine but from. The host's own messages arrive in
## _arrived.
func _send_from(from: int, to: int, bytes: PackedByteArray) -> void:
	var packet := _with_byte(from, bytes)
	for machine: int in _peer_of_machine.keys():
		if machine != from and (to == Connection.EVERYONE or to == machine):
			(_peer_of_machine[machine] as ENetPacketPeer).send(_GAME, packet, ENetPacketPeer.FLAG_UNSEQUENCED)
	if from != Connection.HOST and (to == Connection.EVERYONE or to == Connection.HOST):
		_arrived.append(Connection.Message.new(from, bytes))


func _on_linked(peer: ENetPacketPeer) -> void:
	if _machine != Connection.HOST:
		return
	var number := 1
	while _peer_of_machine.has(number):
		number += 1
	if number >= _MOST_MACHINES:
		peer.peer_disconnect_now()
		return
	_peer_of_machine[number] = peer
	_machine_of_peer[peer] = number
	peer.send(_NUMBER, PackedByteArray([number]), ENetPacketPeer.FLAG_RELIABLE)
	_enet.flush()


## A link closed. The game hears of it as a message with no bytes. ENet drops the messages that wait when a link
## closes at once, so the game can not count on a last message before it.
func _on_unlinked(peer: ENetPacketPeer) -> void:
	if _machine == Connection.HOST:
		if _machine_of_peer.has(peer):
			_arrived.append(Connection.Message.new(_machine_of_peer[peer], PackedByteArray()))
			_peer_of_machine.erase(_machine_of_peer[peer])
			_machine_of_peer.erase(peer)
	elif peer == _host:
		if _machine != NOT_KNOWN:
			_arrived.append(Connection.Message.new(Connection.HOST, PackedByteArray()))
		_host = null
		_machine = NOT_KNOWN


func _on_packet(peer: ENetPacketPeer, channel: int, packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	if _machine == Connection.HOST:
		if channel != _GAME or not _machine_of_peer.has(peer):
			return
		var to := int(packet[0])
		if to == _EVERYONE_BYTE:
			to = Connection.EVERYONE
		elif to >= _MOST_MACHINES:
			return
		_send_from(_machine_of_peer[peer], to, packet.slice(1))
		_enet.flush()
	elif peer == _host:
		if channel == _NUMBER and packet.size() == 1 and packet[0] > 0 and packet[0] < _MOST_MACHINES:
			_machine = packet[0]
		elif channel == _GAME and packet[0] < _MOST_MACHINES and is_linked():
			_arrived.append(Connection.Message.new(packet[0], packet.slice(1)))


static func _with_byte(first: int, bytes: PackedByteArray) -> PackedByteArray:
	var packet := PackedByteArray([first])
	packet.append_array(bytes)
	return packet
