extends SceneTree
## Checks the port opener with fake routers, so that no test asks a real router. And checks which hosts ask.
## Run from the repository root: npm test

var _failures := 0


## A router that answers as the test says, and counts what the opener asked it.
class FakeGateway:
	extends PortOpener.Gateway

	var found := true
	var opens := true
	var address := "203.0.113.5"
	var wait_msec := 0
	var opened := []
	var closed := []

	func discover() -> bool:
		OS.delay_msec(wait_msec)
		return found

	func open(port: int) -> bool:
		if opens:
			opened.append(port)
		return opens

	func external_address() -> String:
		return address

	func close(port: int) -> void:
		closed.append(port)


func _init() -> void:
	_test_a_router_that_opens_the_port()
	_test_no_router_and_a_router_that_refuses()
	_test_the_game_goes_on_while_the_router_thinks()
	_test_which_hosts_ask()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## Waits for the opener's thread, up to a second.
func _wait(opener: PortOpener) -> bool:
	var start := Time.get_ticks_msec()
	while not opener.poll() and Time.get_ticks_msec() - start < 1000:
		OS.delay_msec(5)
	return opener.poll()


func _test_a_router_that_opens_the_port() -> void:
	var router := FakeGateway.new()
	var opener := PortOpener.new(41960, router)
	opener.start()
	_check(_wait(opener) and opener.state == PortOpener.State.OPEN and opener.external == "203.0.113.5", "a router that can opens the port, and gives its address")
	_check(router.opened == [41960], "the opener opens the game's port")
	_check(opener.text().contains("join=203.0.113.5"), "the host sees the address to give to players on the internet (%s)" % opener.text())
	opener.close()
	_check(router.closed == [41960], "at the end, the opener closes the port again")
	opener.close()
	_check(router.closed == [41960], "the opener closes the port only once")


func _test_no_router_and_a_router_that_refuses() -> void:
	var none := FakeGateway.new()
	none.found = false
	var opener := PortOpener.new(41960, none)
	opener.start()
	_check(_wait(opener) and opener.state == PortOpener.State.FAILED, "with no router that answers, the opener fails")
	_check(opener.text().contains("Forward UDP port 41960"), "then the host sees how to open the port by hand (%s)" % opener.text())
	opener.close()
	_check(none.closed.is_empty(), "an opener that opened nothing closes nothing")
	var refuses := FakeGateway.new()
	refuses.opens = false
	var refused := PortOpener.new(5000, refuses)
	refused.start()
	_check(_wait(refused) and refused.state == PortOpener.State.FAILED and refused.text().contains("port 5000"), "a router that refuses leaves the port shut, and the host sees which port")
	refused.close()


func _test_the_game_goes_on_while_the_router_thinks() -> void:
	var slow := FakeGateway.new()
	slow.wait_msec = 300
	var opener := PortOpener.new(41960, slow)
	var start := Time.get_ticks_msec()
	opener.start()
	var asking := not opener.poll()
	_check(asking and Time.get_ticks_msec() - start < 100 and opener.text().contains("asking"), "the game goes on while the router thinks")
	opener.close()
	_check(slow.closed == [41960], "an opener that closes while the router thinks waits for it, and closes the port")


func _test_which_hosts_ask() -> void:
	_check(Online.upnp_wanted(PackedStringArray(["host"])), "a host on every network asks the router")
	_check(not Online.upnp_wanted(PackedStringArray(["host", "upnp=off"])), "upnp=off asks no router")
	_check(not Online.upnp_wanted(PackedStringArray(["host", "bind=127.0.0.1"])), "a host on this computer alone asks no router")
	_check(not Online.upnp_wanted(PackedStringArray(["join=192.168.1.20"])), "a joiner asks no router")
	var all_ipv4 := Array(Online.local_addresses()).all(func(each: String) -> bool: return each.count(".") == 3 and not each.begins_with("127."))
	_check(all_ipv4, "the host's addresses for its network are IPv4, and not this computer alone (%s)" % Online.local_addresses())
