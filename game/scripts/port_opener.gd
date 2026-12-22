class_name PortOpener
extends RefCounted
## Online: asks the host's router to open the game's port, with UPnP, so that players on the internet can join by the
## host's address. Many home routers do it. When the router does not, the host must forward the port by hand.
##
## The router can take seconds to answer, so the opener asks on its own thread, and the game goes on. Call poll() each
## frame until it is done, and close() when the game ends, to close the port again.

enum State { ASKING, OPEN, FAILED }

## The router, as the opener sees it. UpnpGateway asks the real one. A test gives a fake one.
class Gateway:
	extends RefCounted

	## Finds the router. True when it found one that can open ports.
	func discover() -> bool:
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

	func discover() -> bool:
		if _upnp.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS:
			return false
		return _upnp.get_gateway() != null and _upnp.get_gateway().is_valid_gateway()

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


## What the host's screen says about the internet.
func text() -> String:
	match state:
		State.OPEN:
			var where := external if external != "" else "this router's internet address"
			return "Over the internet: join=%s (the router opened port %d)" % [where, port]
		State.FAILED:
			return "Over the internet: the router did not open port %d. Forward UDP port %d to this computer." \
					% [port, port]
	return "Over the internet: asking the router to open port %d ..." % port


## On the opener's thread: finds the router, opens the port, and asks the router's address.
func _ask() -> Array:
	if not _gateway.discover() or not _gateway.open(port):
		return [State.FAILED, ""]
	return [State.OPEN, _gateway.external_address()]
