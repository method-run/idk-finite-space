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
## In a top-down level, the fastest a ship comes out: a player's top speed. The disc is small, so a ship that comes out
## faster can not brake before the hole's disk, and falls back in.
const EXIT_FASTEST_ON_PLANE := 45.0


## Takes a ship through: a Ship, or a ShipState that a machine steps by itself.
## In a top-down level, every player sees the level from above, on one shared screen, so no player's picture can
## flip. The ship's motion and facing are mirrored, as in 3D, but its pilot's picture and controls stay as they were.
static func pass_through(ship: Object) -> void:
	var way := way_through(ship)
	ship.position = exit_of(ship)
	# The ship keeps its speed, the speed from gravity too, up to EXIT_FASTEST. It all becomes the ship's own speed,
	# which its brakes slow, so that gravity does not throw it straight back in.
	var fastest := EXIT_FASTEST_ON_PLANE if Space.planar else EXIT_FASTEST
	ship.velocity = reflect(ship.velocity + ship.fall, way).limit_length(fastest)
	ship.fall = Vector3.ZERO
	# A mirror turns a right-handed ship into a left-handed one. The ship's right side flips back, so that its basis
	# stays right-handed, and the player's picture flips instead.
	var facing: Basis = ship.basis
	ship.basis = Basis(-reflect(facing.x, way), reflect(facing.y, way), reflect(facing.z, way)).orthonormalized()
	ship.turn_rate = Vector3(ship.turn_rate.x, -ship.turn_rate.y, -ship.turn_rate.z)
	if not Space.planar:
		ship.mirrored = not ship.mirrored


## The way that a ship goes through, from the centre: the way it moves, or the way it faces when it is almost still.
## It comes out that way from the centre, near the wall.
static func way_through(ship: Object) -> Vector3:
	var moving: Vector3 = ship.velocity + ship.fall
	return moving.normalized() if moving.length() > 0.1 else ship.forward()


## Where a ship that goes through now comes out.
static func exit_of(ship: Object) -> Vector3:
	return way_through(ship) * maxf(Space.ball_radius - EXIT_INSIDE, 0.0)


## A direction, mirrored across the plane whose normal is way.
static func reflect(direction: Vector3, way: Vector3) -> Vector3:
	return direction - way * 2.0 * direction.dot(way)
