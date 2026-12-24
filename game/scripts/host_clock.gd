class_name HostClock
extends RefCounted
## A joiner's copy of the host's clock. Every machine counts the steps of the game by the host's clock, so every
## machine shows the same step at the same moment.
##
## The joiner asks the host the time, and sends its own time with each question. The host answers with that time and
## its own. So each answer gives the time there and back, and what the host's clock showed about halfway through it.
##
## Shake on the internet only makes a message slower. So the answer with the shortest time there and back is the most
## exact, and the clock follows it, from the last few answers. Of two answers as quick, it follows the newer one,
## because the two machines' clocks drift apart a little over time.
##
## Once the clock is set, it does not jump. It runs a little faster or slower until it agrees with the host, and it
## never goes back. Only an error of more than JUMP_MSEC, such as after a long stall, makes it jump.

## How many of the newest answers the clock keeps.
const ANSWERS := 8
## How much faster or slower than real time the clock can run while it catches up: 0.02 is 2 %.
const MOST_SPEED_CHANGE := 0.02
## An error larger than this, in milliseconds, makes the clock jump.
const JUMP_MSEC := 500.0

## The time there and back to the host, in milliseconds: the middle of the last few answers. Zero before the first.
var lag_msec := 0.0
## The longest time there and back of the last few answers, in milliseconds. The host's game runs far enough behind
## now for half of it.
var longest_trip_msec := 0.0
## The time there and back that the network took, in milliseconds: the middle of the last few answers, without the
## frames that each message waited for on both machines. A machine reads its messages once a frame, so slow frames make
## a trip longer, but not the network slower. The slow checks use this time.
var network_trip_msec := 0.0

## The host's time minus this machine's time, as the clock shows it, and as the best answer says it is.
var _shown := 0.0
var _wanted := 0.0
var _set := false
## The time on this machine when the clock last moved.
var _moved_at := 0.0
## The last few answers, oldest first: the time there and back, and the error that each one gives.
var _trips: Array[float] = []
var _differences: Array[float] = []
var _network_trips: Array[float] = []


## True once the first answer has arrived.
func is_set() -> bool:
	return _set


## Adds an answer from the host. asked_at is this machine's time when it asked, host_time the host's time when it
## answered, and now this machine's time when the answer arrived. waited is the length of the frames in which the
## question and the answer could wait to be read, on both machines. The first answer sets the clock at once.
func add_answer(asked_at: float, host_time: float, now: float, waited := 0.0) -> void:
	var trip := maxf(now - asked_at, 0.0)
	_trips.append(trip)
	_differences.append(host_time + trip / 2.0 - now)
	_network_trips.append(maxf(trip - waited, 0.0))
	if _trips.size() > ANSWERS:
		_trips.pop_front()
		_differences.pop_front()
		_network_trips.pop_front()
	var network := _network_trips.duplicate()
	network.sort()
	network_trip_msec = network[network.size() / 2]
	var best := 0
	for i in _trips.size():
		if _trips[i] <= _trips[best]:
			best = i
	_wanted = _differences[best]
	var sorted := _trips.duplicate()
	sorted.sort()
	lag_msec = sorted[sorted.size() / 2]
	longest_trip_msec = sorted.back()
	if not _set:
		_set = true
		_shown = _wanted
		_moved_at = now


## The host's time, in milliseconds, at this machine's time now. Call it with times that do not go back.
func host_time(now: float) -> float:
	var passed := maxf(now - _moved_at, 0.0)
	_moved_at = maxf(now, _moved_at)
	var error := _wanted - _shown
	if absf(error) > JUMP_MSEC:
		_shown = _wanted
	else:
		var most := passed * MOST_SPEED_CHANGE
		_shown += clampf(error, -most, most)
	return now + _shown
