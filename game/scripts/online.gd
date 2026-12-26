class_name Online
extends RefCounted
## The command line for an online game, until the start screen has Host and Join:
## - host: this machine hosts. It listens on port 41960, on every network of this computer.
## - join=ADDRESS: this machine joins the host at ADDRESS, such as 192.168.1.20 or localhost.
## - steam: with host, the host makes a Steam lobby for its friends, in place of listening on a port. See SteamConnection.
## - join=steam:LOBBY: this machine joins the Steam lobby with that number, which the host's screen shows.
##   Only a Steam build has Steam: see SteamApp.
## - port=N: listen or join on port N. The start screen's Host online listens on it too.
## - bind=ADDRESS: on the host, listen only on the network of this address, such as 127.0.0.1 for tests on one
##   computer.
## - delay=N: on the host, the thrust delay in steps, from 0 to Machine.MOST_THRUST_DELAY.
## - players=N: this machine has N players, from 1 to 4, with split screen. Each player takes the next device that is
##   pressed, in order: a controller, or the keyboard and mouse.
## - lag=, shake=, and lost=: add lag to this machine's messages. See Lag.
## - stun=off: the start screen's Host online asks no STUN server for its address on the internet. See StunCheck.
## - upnp=off: on the host, do not ask the router to open the port. The start screen's Host online asks no router
##   either. See PortOpener.
## With host or join, the game skips the start screen and starts the world at once.


## The words of the command line.
static func command_line(_all := OS.get_cmdline_args(), user := OS.get_cmdline_user_args()) -> PackedStringArray:
	return PackedStringArray(user)


## When a player accepts an invite, or joins a friend's game from Steam, while the game does not run, Steam starts the
## game with "+connect_lobby LOBBY" before Godot's own words. The start screen then joins that lobby. Returns 0 when
## Steam did not.
static func invited_lobby(all := OS.get_cmdline_args()) -> int:
	var at := Array(all).find("+connect_lobby")
	if at >= 0 and at + 1 < all.size() and str(all[at + 1]).is_valid_int():
		return int(all[at + 1])
	return 0


## True when the command line asks to host or to join.
static func wanted(words := command_line()) -> bool:
	return hosting(words) or not address(words).is_empty()


static func hosting(words := command_line()) -> bool:
	return "host" in words


## The host's address that the command line gives, or "".
static func address(words := command_line()) -> String:
	for word in words:
		if word.begins_with("join="):
			return word.trim_prefix("join=")
	return ""


## True when the command line asks to host or to join over Steam.
static func over_steam(words := command_line()) -> bool:
	return (hosting(words) and "steam" in words) or address(words).begins_with("steam:")


## The Steam lobby that the command line asks to join, or 0.
static func steam_lobby(words := command_line()) -> int:
	var text := address(words).trim_prefix("steam:")
	return text.to_int() if address(words).begins_with("steam:") and text.is_valid_int() else 0


## Why the command line's connection did not start, for the screen.
static func failure_text(words := command_line()) -> String:
	if over_steam(words):
		return SteamApp.error if SteamApp.error != "" else "Can not join the Steam lobby \"%s\"." % address(words).trim_prefix("steam:")
	if hosting(words):
		return "Can not listen on port %d. Is another game hosting?" % port(words)
	return "Can not join \"%s\"." % address(words)


static func port(words := command_line()) -> int:
	for word in words:
		if word.begins_with("port=") and word.trim_prefix("port=").is_valid_int():
			var number := word.trim_prefix("port=").to_int()
			if number > 0 and number < 65536:
				return number
	return EnetConnection.PORT


## The address that a host listens on: "*" for every network of this computer.
static func bind_address(words := command_line()) -> String:
	for word in words:
		if word.begins_with("bind=") and word.length() > 5:
			return word.trim_prefix("bind=")
	return "*"


## How many players this machine has.
static func players(words := command_line()) -> int:
	for word in words:
		if word.begins_with("players=") and word.trim_prefix("players=").is_valid_int():
			return clampi(word.trim_prefix("players=").to_int(), 1, Screens.MOST_PLAYERS)
	return 1


static func thrust_delay(words := command_line()) -> int:
	for word in words:
		if word.begins_with("delay=") and word.trim_prefix("delay=").is_valid_int():
			return clampi(word.trim_prefix("delay=").to_int(), 0, Machine.MOST_THRUST_DELAY)
	return Machine.THRUST_DELAY


## The connection that the command line asks for, with its lag tool. Null when it can not start: the port is not free,
## or the address is wrong.
## True when a host should ask its router to open the port: it hosts on every network, or on one that is not this
## computer alone, and the words do not say upnp=off.
static func upnp_wanted(words := command_line()) -> bool:
	var bind := bind_address(words)
	# Steam's relays need no open port.
	return hosting(words) and not over_steam(words) and not "upnp=off" in words and not bind.begins_with("127.") and bind != "localhost"


## This computer's addresses on its local networks, for players on the same network: IPv4, not this computer alone.
static func local_addresses() -> PackedStringArray:
	var found := PackedStringArray()
	for each in IP.get_local_addresses():
		if each.count(".") == 3 and not each.begins_with("127.") and not each.begins_with("169.254."):
			found.append(each)
	return found


static func link(words := command_line()) -> Connection:
	var inner: Connection
	if over_steam(words):
		var steam := SteamApp.steam()
		if steam == null:
			return null
		if hosting(words):
			inner = SteamConnection.host(steam)
		elif steam_lobby(words) != 0:
			inner = SteamConnection.join(steam, steam_lobby(words))
	elif hosting(words):
		inner = EnetConnection.listen(port(words), bind_address(words))
	else:
		inner = EnetConnection.join(address(words), port(words))
	if inner == null:
		return null
	var settings := Lag.read_command_line(words)
	if settings.is_empty():
		return inner
	return Lag.new(inner, settings.get("lag", 0.0), settings.get("shake", 0.0), settings.get("lost", 0.0))
