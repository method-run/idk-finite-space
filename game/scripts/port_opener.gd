class_name PortOpener
extends RefCounted
## Online: asks the host's router to open the game's port, with UPnP, so that players on the internet can join by the
## host's address. Many home routers do it. When the router does not, the host must forward the port by hand.
##
## The router can take seconds to answer, so the opener asks on its own thread, and the game goes on. Call poll() each
## frame until it is done, and close() when the game ends, to close the port again.
##
## The opener talks only to the router on this network. It sends nothing to the internet.

## ASKING: the router has not answered yet. OPEN: the router opened the port. FAILED: a router answered, but did not
## open the port. NO_ROUTER: no router answered in time, so the opener could not ask one.
enum State { ASKING, OPEN, FAILED, NO_ROUTER }

## The router, as the opener sees it. UpnpGateway asks the real one. A test gives a fake one.
class Gateway:
	extends RefCounted

	## Finds the router. True when it found one that can open ports.
	func discover() -> bool:
		return false

	## After discover(): true when a router answered, even one that can not open ports.
	func answered() -> bool:
		return false

	func open(_port: int) -> bool:
		return false

	## The router's address on the internet, or "".
	func external_address() -> String:
		return ""

	func close(_port: int) -> void:
		pass


## The real router, by UPnP.
class UpnpGateway:
	extends Gateway

	var _upnp := UPNP.new()
	var _answered := false

	## Waits up to 2 seconds for routers to answer.
	func discover() -> bool:
		var result := _upnp.discover(2000, 2, "InternetGatewayDevice")
		_answered = _upnp.get_device_count() > 0
		if result != UPNP.UPNP_RESULT_SUCCESS:
			return false
		return _upnp.get_gateway() != null and _upnp.get_gateway().is_valid_gateway()

	func answered() -> bool:
		return _answered

	func open(port: int) -> bool:
		return _upnp.add_port_mapping(port, port, "Finite Space", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS

	func external_address() -> String:
		return _upnp.query_external_address()

	func close(port: int) -> void:
		_upnp.delete_port_mapping(port, "UDP")


var port := 0
var state := State.ASKING
## The host's address on the internet, once the port is open.
var external := ""
var _gateway: Gateway
var _thread := Thread.new()


func _init(for_port: int, gateway: Gateway = null) -> void:
	port = for_port
	_gateway = gateway if gateway != null else UpnpGateway.new()


## Starts to ask the router, on the opener's own thread.
func start() -> void:
	_thread.start(_ask)


## True once the router answered, or did not. Then state says how it went.
func poll() -> bool:
	if state == State.ASKING and _thread.is_started() and not _thread.is_alive():
		var result: Array = _thread.wait_to_finish()
		state = result[0]
		external = result[1]
	return state != State.ASKING


## Closes the port again, if the opener opened it. It waits for the router's answer first.
func close() -> void:
	if _thread.is_started():
		poll()
		if state == State.ASKING:
			var result: Array = _thread.wait_to_finish()
			state = result[0]
	if state == State.OPEN:
		_gateway.close(port)
		state = State.FAILED


## True when the router opened the port, but its own address on the internet is private. Then an internet provider or
## a second router shares that address, and players on the internet can not join by it.
func is_shared() -> bool:
	return state == State.OPEN and is_private(external)


## True for an IPv4 address that players on the internet can not reach: a private network's (10.0.0.0/8, 172.16.0.0/12,
## 192.168.0.0/16), one that internet providers share (100.64.0.0/10), this computer's own (127.0.0.0/8), or a
## link-local one (169.254.0.0/16).
static func is_private(address: String) -> bool:
	var parts := address.split(".")
	if parts.size() != 4 or not Array(parts).all(func(part: String) -> bool: return part.is_valid_int()):
		return false
	var first := parts[0].to_int()
	var second := parts[1].to_int()
	return first == 10 or first == 127 or (first == 172 and second >= 16 and second <= 31) \
			or (first == 192 and second == 168) or (first == 100 and second >= 64 and second <= 127) \
			or (first == 169 and second == 254)


## What the host's screen says about the internet.
func text() -> String:
	match state:
		State.OPEN:
			if is_shared():
				return "Over the internet: no join. An internet provider or a second router shares the router's address, %s." \
						% external
			var where := external if external != "" else "this router's internet address"
			return "Over the internet: join=%s (the router opened port %d)" % [where, port]
		State.FAILED:
			return "Over the internet: the router did not open port %d. Forward UDP port %d to this computer." \
					% [port, port]
		State.NO_ROUTER:
			return "Over the internet: no router answered. Forward UDP port %d to this computer." % port
	return "Over the internet: asking the router to open port %d ..." % port


## On the opener's thread: finds the router, opens the port, and asks the router's address. A router that has no
## address on the internet gives 0.0.0.0.
func _ask() -> Array:
	if not _gateway.discover():
		return [State.FAILED if _gateway.answered() else State.NO_ROUTER, ""]
	if not _gateway.open(port):
		return [State.FAILED, ""]
	var address := _gateway.external_address()
	return [State.OPEN, "" if address == "0.0.0.0" else address]
