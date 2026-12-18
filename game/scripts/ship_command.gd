class_name ShipCommand
extends RefCounted
## What a pilot asks a ship to do in one step.

## Each axis is -1 to 1, in the ship's own directions: x is right, y is up, z is back.
var thrust := Vector3.ZERO
## Each axis is -1 to 1: x pitches the nose up, y turns left, z rolls left.
var turn := Vector3.ZERO
var fire := false
## True while the pilot holds the afterburner.
var boost := false
## -1 to 1: sweeps the colour of the ship's energy around the colour wheel, back or on.
var hue := 0.0



## Takes the values of another command, in place of this command's own.
func take(other: ShipCommand) -> void:
	thrust = other.thrust
	turn = other.turn
	fire = other.fire
	boost = other.boost
	hue = other.hue


## How many bytes a command takes in a message.
const PACKED_SIZE := 8
## A message carries each axis and the hue as a whole number from -STEPS to STEPS.
const STEPS := 127
const _FIRE := 1
const _BOOST := 2


## Rounds each axis and the hue to the steps that a message carries, so that this command is the same on every
## machine. A machine that plays online rounds its own player's command before its ship uses it. So its ship flies
## with the same command as the copies of that ship on the other machines.
func round_for_message() -> void:
	thrust = Vector3(_rounded(thrust.x), _rounded(thrust.y), _rounded(thrust.z))
	turn = Vector3(_rounded(turn.x), _rounded(turn.y), _rounded(turn.z))
	hue = _rounded(hue)


## Writes the command into bytes, at the byte at. Round the command first, or the message changes it.
func pack_into(bytes: PackedByteArray, at: int) -> void:
	for i in 3:
		bytes.encode_s8(at + i, _whole(thrust[i]))
		bytes.encode_s8(at + 3 + i, _whole(turn[i]))
	bytes.encode_s8(at + 6, _whole(hue))
	bytes[at + 7] = (_FIRE if fire else 0) | (_BOOST if boost else 0)


## Reads the command from bytes, at the byte at. Returns false, and keeps the command as it was, when the bytes do not
## make a command.
func unpack_from(bytes: PackedByteArray, at: int) -> bool:
	if at + PACKED_SIZE > bytes.size() or bytes[at + 7] & ~(_FIRE | _BOOST) != 0:
		return false
	for i in 7:
		if bytes.decode_s8(at + i) < -STEPS:
			return false
	for i in 3:
		thrust[i] = bytes.decode_s8(at + i) / float(STEPS)
		turn[i] = bytes.decode_s8(at + 3 + i) / float(STEPS)
	hue = bytes.decode_s8(at + 6) / float(STEPS)
	fire = bytes[at + 7] & _FIRE != 0
	boost = bytes[at + 7] & _BOOST != 0
	return true


## True when both commands ask the same.
func equals(other: ShipCommand) -> bool:
	return thrust == other.thrust and turn == other.turn and fire == other.fire and boost == other.boost \
			and hue == other.hue


static func _whole(value: float) -> int:
	return roundi(clampf(value, -1.0, 1.0) * STEPS)


static func _rounded(value: float) -> float:
	return _whole(value) / float(STEPS)
