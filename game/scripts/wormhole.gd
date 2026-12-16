class_name Wormhole
extends RefCounted
## The wormhole at the centre of the black hole. A ship that falls into the black sphere comes out near the wall, on
## the side it was heading for, heading back toward the hole. Say it falls in heading east: it comes out at the east
## edge, heading west.
##
## The level that it comes out into is the mirror image of the one it left. The game keeps one world, so the ship's
## motion and its facing are mirrored, across the plane through the centre that its heading crosses, and the
## player's picture and left and right controls flip to match. See Ship.mirrored.

## How far inside the wall a ship comes out, in metres.
const EXIT_INSIDE := 15.0


static func pass_through(ship: Ship) -> void:
	var moving := ship.velocity + ship.fall
	var way := moving.normalized() if moving.length() > 0.1 else ship.forward()
	ship.position = way * maxf(Space.ball_radius - EXIT_INSIDE, 0.0)
	ship.velocity = _reflect(ship.velocity, way)
	ship.fall = Vector3.ZERO
	# A mirror turns a right-handed ship into a left-handed one. The ship's right side flips back, so that its basis
	# stays right-handed, and the player's picture flips instead.
	var facing := ship.basis
	ship.basis = Basis(-_reflect(facing.x, way), _reflect(facing.y, way), _reflect(facing.z, way)).orthonormalized()
	ship.turn_rate = Vector3(ship.turn_rate.x, -ship.turn_rate.y, -ship.turn_rate.z)
	ship.mirrored = not ship.mirrored


## A direction, mirrored across the plane whose normal is way.
static func _reflect(direction: Vector3, way: Vector3) -> Vector3:
	return direction - way * 2.0 * direction.dot(way)
