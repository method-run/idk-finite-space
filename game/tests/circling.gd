class_name Circling
extends RefCounted
## Two ships that circle each other, as players do when they meet: the test and the screenshot tool use it.
##
## The ships fly around a shared centre, on opposite sides of it, DISTANCE apart: about where a 3 m ship takes up
## a tenth of the view. Both fly forward along the circle. Over a lap, each turns its nose toward the other and
## away again, as when trying to line up a shot, so the other ship drifts onto the screen and off it.

## How far apart the ships are, in metres.
const DISTANCE := 18.0
## How long one lap takes, in seconds.
const LAP_TIME := 4.0
## The most that a ship turns its nose toward the other, in degrees. At 0 the other ship is straight to its side,
## off the screen. At 90 it is straight ahead.
const MOST_AIM := 90.0


## Places both ships at a point of the lap, from 0 to 1, around centre. plane is the basis of the circle: it
## lies in plane's x and z axes, and the ships' up is plane's y.
static func place(first: Ship, second: Ship, centre: Vector3, plane: Basis, lap: float) -> void:
	var angle := TAU * lap
	var out := plane * Vector3(cos(angle), 0.0, sin(angle))
	var along := plane * Vector3(-sin(angle), 0.0, cos(angle))
	var aim := deg_to_rad(MOST_AIM * (0.5 + 0.5 * sin(2.0 * angle)))
	var speed := PI * DISTANCE / LAP_TIME
	_fly(first, centre + out * DISTANCE / 2.0, along, -out, aim, plane.y, speed)
	_fly(second, centre - out * DISTANCE / 2.0, -along, out, aim, plane.y, speed)


static func _fly(ship: Ship, at: Vector3, along: Vector3, toward_other: Vector3, aim: float, up: Vector3, speed: float) -> void:
	ship.position = at
	ship.basis = Basis.looking_at(along * cos(aim) + toward_other * sin(aim), up)
	ship.velocity = along * speed
