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
## The fastest a ship comes out, in metres a second: as fast as the afterburner.
const EXIT_FASTEST := 90.0


## Takes a ship through: a Ship, or a ShipState that a machine steps by itself.
static func pass_through(ship: Object) -> void:
	var moving: Vector3 = ship.velocity + ship.fall
	var way: Vector3 = moving.normalized() if moving.length() > 0.1 else ship.forward()
	ship.position = way * maxf(Space.ball_radius - EXIT_INSIDE, 0.0)
	# The ship keeps its speed, the speed from gravity too, up to EXIT_FASTEST. It all becomes the ship's own speed,
	# which its brakes slow, so that gravity does not throw it straight back in.
	ship.velocity = reflect(ship.velocity + ship.fall, way).limit_length(EXIT_FASTEST)
	ship.fall = Vector3.ZERO
	# A mirror turns a right-handed ship into a left-handed one. The ship's right side flips back, so that its basis
	# stays right-handed, and the player's picture flips instead.
	var facing: Basis = ship.basis
	ship.basis = Basis(-reflect(facing.x, way), reflect(facing.y, way), reflect(facing.z, way)).orthonormalized()
	ship.turn_rate = Vector3(ship.turn_rate.x, -ship.turn_rate.y, -ship.turn_rate.z)
	ship.mirrored = not ship.mirrored


## A direction, mirrored across the plane whose normal is way.
static func reflect(direction: Vector3, way: Vector3) -> Vector3:
	return direction - way * 2.0 * direction.dot(way)
