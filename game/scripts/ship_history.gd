class_name ShipHistory
extends RefCounted
## The last quarter second of one ship: the command of each step, and the ship's state after each step.
##
## Online, a machine steps a ship again from the host's newest picture, with the commands that it knows. The host
## checks a hit at the step that the shooter saw. Both need the last few steps of each ship. See ShipState.

## How many steps the history keeps: a quarter second, at 60 steps a second.
const STEPS := 15
## The room holds one more state than STEPS, so that each of the STEPS commands has the state that it steps from.
const ROOM := STEPS + 1

## The step number of the newest step kept, or -1 before the first.
var newest := -1
## Each step's number, command, and state, by step number modulo ROOM. The history fills the same commands and
## states again, so that it makes no new ones each step. A number of -1 marks an empty place.
var _numbers := PackedInt32Array()
var _commands: Array[ShipCommand] = []
var _states: Array[ShipState] = []


func _init() -> void:
	_numbers.resize(ROOM)
	_numbers.fill(-1)
	for i in ROOM:
		_commands.append(ShipCommand.new())
		_states.append(ShipState.new())


## Keeps what happened in step number: the ship's command in that step, and its state after it. Steps come in order.
func record(number: int, ship: Ship) -> void:
	var slot := number % ROOM
	newest = number
	_numbers[slot] = number
	_commands[slot].take(ship.command)
	_states[slot].take(ship)


## The step number of the oldest state kept, or -1 when none is kept.
func oldest() -> int:
	for number in range(maxi(newest - STEPS, 0), newest + 1):
		if _numbers[number % ROOM] == number:
			return number
	return -1


## The command of step number, or null when the history does not keep it. Copy it to keep it longer than a step.
func command_at(number: int) -> ShipCommand:
	return _commands[number % ROOM] if _holds(number) else null


## The ship's state after step number, or null when the history does not keep it. Copy it to keep it, or to step it.
func state_at(number: int) -> ShipState:
	return _states[number % ROOM] if _holds(number) else null


func _holds(number: int) -> bool:
	return number >= maxi(newest - STEPS, 0) and number <= newest and _numbers[number % ROOM] == number
