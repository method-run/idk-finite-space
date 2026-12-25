extends SceneTree
## Checks the port opener with fake routers, so that no test asks a real router. And checks which hosts ask. Other tests
## use FakeGateway too.
## Run from the repository root: npm test

var _failures := 0


## A router that answers as the test says, and counts what the opener asked it.
class FakeGateway:
	extends PortOpener.Gateway

	## found: a router answers, and it can open ports. answers: a router answers at all.
	var found := true
	var answers := true
	var opens := true
	var address := "203.0.113.5"
	var wait_msec := 0
	var opened := []
	var closed := []

	func discover() -> bool:
		OS.delay_msec(wait_msec)
		return found

	func answered() -> bool:
		return answers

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
	_test_a_router_that_no_one_reaches()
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


## A router behind another one, or behind an internet provider that shares one address among many homes, opens the
## port, but players on the internet can not reach its address.
func _test_a_router_that_no_one_reaches() -> void:
	var silent := FakeGateway.new()
	silent.found = false
	silent.answers = false
	var opener := PortOpener.new(41960, silent)
	opener.start()
	_check(_wait(opener) and opener.state == PortOpener.State.NO_ROUTER, "when no router answers at all, the opener says so")
	_check(opener.text().contains("no router answered") and opener.text().contains("Forward UDP port 41960"),
			"then the host sees how to open the port by hand (%s)" % opener.text())
	opener.close()
	_check(silent.closed.is_empty(), "with no router, the opener closes nothing")

	var shared := FakeGateway.new()
	shared.address = "100.64.12.34"
	var behind := PortOpener.new(41960, shared)
	behind.start()
	_check(_wait(behind) and behind.state == PortOpener.State.OPEN and behind.is_shared(),
			"a router whose address an internet provider shares opens the port, but no one on the internet reaches it")
	_check(not behind.text().contains("join=") and behind.text().contains("shares"),
			"so the host sees no address to join over the internet (%s)" % behind.text())
	behind.close()
	_check(shared.closed == [41960], "and the opener still closes the port at the end")

	var no_address := FakeGateway.new()
	no_address.address = "0.0.0.0"
	var quiet := PortOpener.new(41960, no_address)
	quiet.start()
	_check(_wait(quiet) and quiet.state == PortOpener.State.OPEN and quiet.external == "" and not quiet.is_shared(),
			"a router with no address on the internet gives none")
	quiet.close()

	for address: String in ["10.1.2.3", "172.16.0.1", "172.31.255.255", "192.168.1.1", "100.64.0.1", "100.127.255.255",
			"127.0.0.1", "169.254.3.4"]:
		_check(PortOpener.is_private(address), "%s is private" % address)
	for address: String in ["203.0.113.5", "172.15.0.1", "172.32.0.1", "100.63.255.255", "100.128.0.1", "8.8.8.8", "",
			"fe80::1", "10.1.2"]:
		_check(not PortOpener.is_private(address), "\"%s\" is not private" % address)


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
