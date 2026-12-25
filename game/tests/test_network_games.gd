extends SceneTree
## Checks NetworkGames: a host's announcements, the finder's list, and typed addresses. The test sends on this
## computer alone, on ports of its own, so it never hears a real game on the network.
## Run from the repository root: npm test

const PORTS: Array[int] = [41991, 41992]

var _failures := 0


func _init() -> void:
	_check_reading()
	_check_addresses()
	await _check_finding()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _check_reading() -> void:
	var good := {"game": NetworkGames.GAME, "version": NetworkGames.VERSION, "id": 7, "port": 41960, "players": 2, "build": "0.3.0 x"}
	var read := NetworkGames.read(JSON.stringify(good).to_utf8_buffer())
	_check(read == {"id": 7, "port": 41960, "players": 2, "build": "0.3.0 x"}, "an announcement reads (%s)" % str(read))
	_check(NetworkGames.read("hello".to_utf8_buffer()).is_empty(), "another program's packet is no announcement")
	for key in ["game", "version", "id", "port", "players", "build"]:
		var bad := good.duplicate()
		bad.erase(key)
		_check(NetworkGames.read(JSON.stringify(bad).to_utf8_buffer()).is_empty(), "an announcement with no %s is none" % key)
	var other := good.duplicate()
	other["version"] = NetworkGames.VERSION + 1
	_check(NetworkGames.read(JSON.stringify(other).to_utf8_buffer()).is_empty(), "another version's announcement is none")
	other = good.duplicate()
	other["port"] = 70000
	_check(NetworkGames.read(JSON.stringify(other).to_utf8_buffer()).is_empty(), "an announcement with no real port is none")
	other = good.duplicate()
	other["players"] = 99
	_check(NetworkGames.read(JSON.stringify(other).to_utf8_buffer())["players"] == Screens.MOST_PLAYERS,
			"an announcement of too many players says the most")


func _check_addresses() -> void:
	_check(NetworkGames.parse_address("192.168.1.20") == ["192.168.1.20", EnetConnection.PORT], "an address takes the game's port")
	_check(NetworkGames.parse_address(" 10.0.0.5:41970 ") == ["10.0.0.5", 41970], "an address with a port")
	for bad in ["", "192.168.1", "192.168.1.300", "1.2.3.4:", "1.2.3.4:0", "1.2.3.4:99999", "1.2.3.4:5:6", "::1"]:
		_check(NetworkGames.parse_address(bad).is_empty(), "%s is no address" % bad)
	var everyone := NetworkGames.broadcast_addresses()
	_check(everyone[0] == NetworkGames.EVERYONE and everyone.size() == Online.local_addresses().size() + 1,
			"a host announces to every network (%s)" % str(everyone))


func _check_finding() -> void:
	var first := NetworkGames.Finder.new("127.0.0.1", PORTS)
	var second := NetworkGames.Finder.new("127.0.0.1", PORTS)
	var third := NetworkGames.Finder.new("127.0.0.1", PORTS)
	_check(first.port == PORTS[0] and second.port == PORTS[1], "two finders on one computer each take a port")
	_check(third.port == 0 and not third.poll(0.0), "a finder with no free port finds nothing")
	var host := NetworkGames.Announcer.new(41980, ["127.0.0.1"], PORTS)
	host.announce(0.0, 1, "build a")
	await process_frame
	_check(first.poll(0.0) and second.poll(0.0), "both finders hear the host")
	_check(first.games.size() == 1 and first.games[0]["address"] == "127.0.0.1" and first.games[0]["port"] == 41980
			and first.games[0]["players"] == 1 and first.games[0]["build"] == "build a", "the finder lists the game (%s)" % str(first.games))
	host.announce(500.0, 2, "build a")
	await process_frame
	_check(not first.poll(500.0) and first.games[0]["players"] == 1, "a host announces only once a second")
	host.announce(1000.0, 2, "build a")
	await process_frame
	_check(first.poll(1000.0) and first.games.size() == 1 and first.games[0]["players"] == 2,
			"a host heard again shows once, with its new count")
	var other := NetworkGames.Announcer.new(41981, ["127.0.0.1"], PORTS)
	other.announce(1000.0, 3, "build b")
	await process_frame
	first.poll(1100.0)
	_check(first.games.size() == 2, "a second host shows too")
	first.poll(1100.0 + NetworkGames.GONE_MSEC + 1.0)
	_check(first.games.is_empty(), "games that go quiet leave the list")
	host.close()
	other.close()
	first.close()
	second.close()
	third.close()
