class_name KnownCommands
extends RefCounted
## The commands of one player's ship that this machine knows, by step number.
##
## Online, each machine sends its player's commands to every other machine. A command can come late, come twice, or
## come after a newer one. So this keeps each command by its step number, for the last second.

## How many steps it keeps: about a second, at 60 steps a second.
const ROOM := 64

## The newest step number that it knows a command of, or -1 before the first.
var newest := -1
## The oldest step number that it ever got a command of, or -1 before the first. Before it, the player had no command
## to send, as before a joiner's game starts.
var first := -1
## Each step's number and command, by step number modulo ROOM. It fills the same commands again, so that it makes no new
## ones each step. A number of -1 marks an empty place.
var _numbers := PackedInt32Array()
var _commands: Array[ShipCommand] = []


func _init() -> void:
	_numbers.resize(ROOM)
	_numbers.fill(-1)
	for i in ROOM:
		_commands.append(ShipCommand.new())


## Keeps the command of step number. It ignores a step older than the room holds.
func put(number: int, command: ShipCommand) -> void:
	if number < 0 or number <= newest - ROOM:
		return
	var slot := number % ROOM
	_numbers[slot] = number
	_commands[slot].take(command)
	newest = maxi(newest, number)
	if first < 0 or number < first:
		first = number


## The command of step number, or null when this machine does not know it. Copy it to keep it longer than a step.
func at(number: int) -> ShipCommand:
	if number < 0 or number > newest or number <= newest - ROOM or _numbers[number % ROOM] != number:
		return null
	return _commands[number % ROOM]


## The newest step number from which this machine knows every command back to step from, or from - 1 when it does not
## know the command of step from.
func known_up_to(from: int) -> int:
	var number := from
	while at(number) != null:
		number += 1
	return number - 1
