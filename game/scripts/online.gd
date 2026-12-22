class_name Online
extends RefCounted
## The command line for an online game, until the start screen has Host and Join:
## - host: this machine hosts. It listens on port 41960, on every network of this computer.
## - join=ADDRESS: this machine joins the host at ADDRESS, such as 192.168.1.20 or localhost.
## - port=N: listen or join on port N.
## - bind=ADDRESS: on the host, listen only on the network of this address, such as 127.0.0.1 for tests on one
##   computer.
## - delay=N: on the host, the thrust delay in steps, from 0 to Machine.MOST_THRUST_DELAY.
## - players=N: this machine has N players, from 1 to 4, with split screen. Player 1 plays on the keyboard and mouse,
##   or the first controller that they press. Each other player takes the next controller that is pressed.
## - lag=, shake=, and lost=: add lag to this machine's messages. See Lag.
## - upnp=off: on the host, do not ask the router to open the port. See PortOpener.
## With host or join, the game skips the start screen and starts the world at once.


## True when the command line asks to host or to join.
static func wanted(words := OS.get_cmdline_user_args()) -> bool:
	return hosting(words) or not address(words).is_empty()


static func hosting(words := OS.get_cmdline_user_args()) -> bool:
	return "host" in words


## The host's address that the command line gives, or "".
static func address(words := OS.get_cmdline_user_args()) -> String:
	for word in words:
		if word.begins_with("join="):
			return word.trim_prefix("join=")
	return ""


static func port(words := OS.get_cmdline_user_args()) -> int:
	for word in words:
		if word.begins_with("port=") and word.trim_prefix("port=").is_valid_int():
			var number := word.trim_prefix("port=").to_int()
			if number > 0 and number < 65536:
				return number
	return EnetConnection.PORT


## The address that a host listens on: "*" for every network of this computer.
static func bind_address(words := OS.get_cmdline_user_args()) -> String:
	for word in words:
		if word.begins_with("bind=") and word.length() > 5:
			return word.trim_prefix("bind=")
	return "*"


## How many players this machine has.
static func players(words := OS.get_cmdline_user_args()) -> int:
	for word in words:
		if word.begins_with("players=") and word.trim_prefix("players=").is_valid_int():
			return clampi(word.trim_prefix("players=").to_int(), 1, Screens.MOST_PLAYERS)
	return 1


static func thrust_delay(words := OS.get_cmdline_user_args()) -> int:
	for word in words:
		if word.begins_with("delay=") and word.trim_prefix("delay=").is_valid_int():
			return clampi(word.trim_prefix("delay=").to_int(), 0, Machine.MOST_THRUST_DELAY)
	return Machine.THRUST_DELAY


## The connection that the command line asks for, with its lag tool. Null when it can not start: the port is not free,
## or the address is wrong.
## True when a host should ask its router to open the port: it hosts on every network, or on one that is not this
## computer alone, and the words do not say upnp=off.
static func upnp_wanted(words := OS.get_cmdline_user_args()) -> bool:
	var bind := bind_address(words)
	return hosting(words) and not "upnp=off" in words and not bind.begins_with("127.") and bind != "localhost"


## This computer's addresses on its local networks, for players on the same network: IPv4, not this computer alone.
static func local_addresses() -> PackedStringArray:
	var found := PackedStringArray()
	for each in IP.get_local_addresses():
		if each.count(".") == 3 and not each.begins_with("127.") and not each.begins_with("169.254."):
			found.append(each)
	return found


static func link(words := OS.get_cmdline_user_args()) -> Connection:
	var inner: Connection
	if hosting(words):
		inner = EnetConnection.listen(port(words), bind_address(words))
	else:
		inner = EnetConnection.join(address(words), port(words))
	if inner == null:
		return null
	var settings := Lag.read_command_line(words)
	if settings.is_empty():
		return inner
	return Lag.new(inner, settings.get("lag", 0.0), settings.get("shake", 0.0), settings.get("lost", 0.0))
