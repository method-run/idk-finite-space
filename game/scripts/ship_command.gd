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
