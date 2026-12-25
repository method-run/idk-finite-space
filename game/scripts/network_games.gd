class_name NetworkGames
extends RefCounted
## Online: finds the games on this network, for Join online, with no Steam. A host on this network announces its game
## once a second, to every machine on the network. Join online listens, and lists each game that it heard in the last
## few seconds.
##
## Only one program can listen on a port, so a machine listens on the first free one of PORTS. The host announces to
## all of them. So up to 4 copies of the game on one computer can each find the games.
##
## An announcement is JSON: {"game": GAME, "version": VERSION, "id": ..., "port": ..., "players": ..., "build": ...}.
## "id" is a random number of the host's, so a host that each network hears twice shows once. It is never a name.

## The ports that Join online listens on. The game's own port, 41960, is EnetConnection.PORT.
const PORTS: Array[int] = [41961, 41962, 41963, 41964]
const GAME := "finite-space"
const VERSION := 1
## How often a host announces, and how long after the last announcement its game leaves the list, in milliseconds.
const ANNOUNCE_MSEC := 1000.0
const GONE_MSEC := 3500.0
## Every machine on the network.
const EVERYONE := "255.255.255.255"
## The largest announcement that a finder reads, in bytes.
const MOST_BYTES := 512


## A host's announcer.
class Announcer:
	extends RefCounted

	## The port that the host listens on.
	var port := EnetConnection.PORT
	var _udp := PacketPeerUDP.new()
	var _to: PackedStringArray
	var _ports: Array[int]
	var _id := randi()
	var _sent_msec := -INF

	## to: the addresses to send to. By default, every machine on the network. A test gives this computer alone.
	func _init(host_port := EnetConnection.PORT, to := NetworkGames.broadcast_addresses(), ports := NetworkGames.PORTS) -> void:
		port = host_port
		_to = to
		_ports = ports
		_udp.set_broadcast_enabled(true)

	## Announces the game when it is due. Call it each frame while the host waits for players.
	func announce(now_msec: float, players: int, build: String) -> void:
		if now_msec - _sent_msec < NetworkGames.ANNOUNCE_MSEC:
			return
		_sent_msec = now_msec
		var bytes := JSON.stringify({"game": NetworkGames.GAME, "version": NetworkGames.VERSION, "id": _id, "port": port,
				"players": players, "build": build}).to_utf8_buffer()
		for address in _to:
			for each in _ports:
				# A network that does not let the packet through fails here. The other networks still get it.
				if _udp.set_dest_address(address, each) == OK:
					_udp.put_packet(bytes)

	func close() -> void:
		_udp.close()


## Join online's finder.
class Finder:
	extends RefCounted

	## The games heard, oldest first. Each is {"address", "port", "players", "build", "id", "heard"}: "heard" is when the
	## last announcement came, in milliseconds.
	var games: Array[Dictionary] = []
	## The port that this finder listens on, or 0 when every port of PORTS is taken.
	var port := 0
	var _udp := PacketPeerUDP.new()

	## bind: the address to listen on. By default, every network of this computer. A test gives this computer alone.
	func _init(bind := "*", ports := NetworkGames.PORTS) -> void:
		for each in ports:
			if _udp.bind(each, bind, NetworkGames.MOST_BYTES) == OK:
				port = each
				return

	## Reads the announcements, and drops the games that went quiet. Returns true when the list changed.
	func poll(now_msec: float) -> bool:
		var changed := false
		while port != 0 and _udp.get_available_packet_count() > 0:
			var bytes := _udp.get_packet()
			var address := _udp.get_packet_ip()
			changed = _take(NetworkGames.read(bytes), address, now_msec) or changed
		for game in games.duplicate():
			if now_msec - game["heard"] > NetworkGames.GONE_MSEC:
				games.erase(game)
				changed = true
		return changed

	func close() -> void:
		_udp.close()
		port = 0
		games.clear()

	func _take(announced: Dictionary, address: String, now_msec: float) -> bool:
		if announced.is_empty() or address == "":
			return false
		for game in games:
			if game["id"] == announced["id"]:
				var changed: bool = game["players"] != announced["players"] or game["build"] != announced["build"]
				game.merge(announced, true)
				game["heard"] = now_msec
				return changed
		var game := announced.duplicate()
		game["address"] = address
		game["heard"] = now_msec
		games.append(game)
		return true


## The announcement in bytes, or {} when they are not one: another program's packet, or another version's.
static func read(bytes: PackedByteArray) -> Dictionary:
	# A JSON of its own, so that another program's packet logs no error.
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK:
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {}
	var words: Dictionary = parsed
	if words.get("game") != GAME or words.get("version") != VERSION:
		return {}
	for key in ["id", "port", "players"]:
		if not (words.get(key) is float or words.get(key) is int):
			return {}
	var port := int(words["port"])
	if port < 1 or port > 65535 or not words.get("build") is String:
		return {}
	return {"id": int(words["id"]), "port": port, "players": clampi(int(words["players"]), 0, Screens.MOST_PLAYERS),
			"build": (words["build"] as String).left(Build.MOST_BYTES)}


## Every machine on the network: the address for all networks, and the one for each of this computer's networks. Some
## computers send the first on one network only. The second takes the most usual size of a home network, 256
## addresses.
static func broadcast_addresses() -> PackedStringArray:
	var found := PackedStringArray([EVERYONE])
	for address in Online.local_addresses():
		var parts := address.split(".")
		found.append("%s.%s.%s.255" % [parts[0], parts[1], parts[2]])
	return found


## A typed address, such as "192.168.1.20" or "192.168.1.20:41970": [address, port]. The port is the game's own when
## none is typed. Returns [] when it is not an address.
static func parse_address(typed: String) -> Array:
	var words := typed.strip_edges()
	var port := EnetConnection.PORT
	if words.count(":") == 1:
		var port_words := words.get_slice(":", 1)
		if not port_words.is_valid_int() or int(port_words) < 1 or int(port_words) > 65535:
			return []
		port = int(port_words)
		words = words.get_slice(":", 0)
	if not words.is_valid_ip_address() or words.count(".") != 3:
		return []
	return [words, port]
