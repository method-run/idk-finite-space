class_name GettingReady
extends RefCounted
## At the start of each level, the game stands still behind a "Getting ready" screen until the frames are steady.
##
## Godot compiles each shader the first time that it draws it, and the first frames of a level draw everything for the
## first time. Without a cache, as on a player's first run, single frames take up to 2 s for the first few seconds. A
## player who flies then feels the game jump. So the level shows, but nothing moves, until STEADY_FRAMES frames in a
## row each take less than STEADY_MSEC, or LONGEST_MSEC passes.
##
## Online, every machine waits: see Machine.wait_until_ready().

## How many steady frames in a row the level needs.
const STEADY_FRAMES := 30
## A steady frame takes less than this, in milliseconds: two frames at 60 frames a second.
const STEADY_MSEC := 34.0
## The longest wait, in milliseconds, so that a slow computer still plays.
const LONGEST_MSEC := 10000.0

## True once the frames are steady, or the wait is over.
var ready := false
var _started_msec := 0.0
var _last_msec := 0.0
var _steady := 0


func _init(now_msec: float) -> void:
	_started_msec = now_msec
	_last_msec = now_msec


## Counts a frame that starts at now_msec. Returns true once the level is ready.
func frame(now_msec: float) -> bool:
	if ready:
		return true
	_steady = _steady + 1 if now_msec - _last_msec < STEADY_MSEC else 0
	_last_msec = now_msec
	ready = _steady >= STEADY_FRAMES or now_msec - _started_msec >= LONGEST_MSEC
	return ready
