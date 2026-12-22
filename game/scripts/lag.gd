class_name Lag
extends Connection
## The lag tool. It wraps a machine's connection, and makes its messages late, shaken, or lost, as on the internet.
## So two windows on one machine, two machines on a LAN, and the tests can all play as if over the internet.
##
## The tool holds each message that this machine sends, and each message that it receives, for half of the lag. So
## lag=100 on one machine adds 100 ms to the time that a message takes there and back. Shake moves each message's
## delay by up to its amount, either way, so messages can arrive out of order. Each message is lost by chance.
##
## The game must call receive() each step: the tool sends what is due, and starts the delay of each message that
## came in, then.
##
## The tool reads the time from its clock. A test gives it a clock that the test moves, so the test runs faster than
## real time and gives the same result each time.

## The time there and back that the tool adds, in milliseconds.
var lag_msec := 0.0
## How far each message's delay can move from half of lag_msec, either way, in milliseconds.
var shake_msec := 0.0
## How many messages in 100 the tool loses.
var lost_in_100 := 0.0
## The time now, in milliseconds.
var clock: Callable = func() -> float: return Time.get_ticks_usec() / 1000.0
## The tool's own random numbers, so that a test can give it a seed.
var random := RandomNumberGenerator.new()

var _inner: Connection
## The messages that wait to go out, and to come in, each with the time it is due, in order of that time.
var _outgoing: Array[Held] = []
var _incoming: Array[Held] = []


class Held:
	var due := 0.0
	var to := 0
	var message: Connection.Message


func _init(inner: Connection, lag := 0.0, shake := 0.0, lost := 0.0) -> void:
	_inner = inner
	lag_msec = lag
	shake_msec = shake
	lost_in_100 = lost


## Wraps inner in a lag tool when the command line asks for one, as with lag=100 shake=10 lost=1. Otherwise returns
## inner as it is.
static func from_command_line(inner: Connection) -> Connection:
	var settings := read_command_line(OS.get_cmdline_user_args())
	if settings.is_empty():
		return inner
	return Lag.new(inner, settings.get("lag", 0.0), settings.get("shake", 0.0), settings.get("lost", 0.0))


## The lag tool's settings in a list of command-line words: lag, shake, and lost, each as a number. Empty when the list
## asks for none.
static func read_command_line(words: PackedStringArray) -> Dictionary:
	var settings := {}
	for word in words:
		for setting in ["lag", "shake", "lost"]:
			if word.begins_with(setting + "=") and word.get_slice("=", 1).is_valid_float():
				settings[setting] = maxf(word.get_slice("=", 1).to_float(), 0.0)
	return settings


func machine() -> int:
	return _inner.machine()


func links_every_machine() -> bool:
	return _inner.links_every_machine()


func send(to: int, bytes: PackedByteArray) -> void:
	if _lose():
		return
	var held := Held.new()
	held.due = clock.call() + _delay()
	held.to = to
	held.message = Connection.Message.new(machine(), bytes)
	_hold(_outgoing, held)
	_send_due()


func receive() -> Array[Connection.Message]:
	_send_due()
	var now: float = clock.call()
	for message in _inner.receive():
		if _lose():
			continue
		var held := Held.new()
		held.due = now + _delay()
		held.message = message
		_hold(_incoming, held)
	var arrived: Array[Connection.Message] = []
	while not _incoming.is_empty() and _incoming[0].due <= now:
		arrived.append(_incoming.pop_front().message)
	return arrived


func close() -> void:
	_outgoing.clear()
	_incoming.clear()
	_inner.close()


## How many messages wait in the tool, either way.
func waiting() -> int:
	return _outgoing.size() + _incoming.size()


func _send_due() -> void:
	var now: float = clock.call()
	while not _outgoing.is_empty() and _outgoing[0].due <= now:
		var held: Held = _outgoing.pop_front()
		_inner.send(held.to, held.message.bytes)


## Half of the lag, moved by the shake. Never less than 0.
func _delay() -> float:
	return maxf(lag_msec / 2.0 + random.randf_range(-shake_msec, shake_msec), 0.0)


func _lose() -> bool:
	return lost_in_100 > 0.0 and random.randf() * 100.0 < lost_in_100


## Puts a message in a list, after every message that is due at the same time or sooner.
func _hold(list: Array[Held], held: Held) -> void:
	var at := list.bsearch_custom(held, func(a: Held, b: Held) -> bool: return a.due <= b.due)
	list.insert(at, held)
