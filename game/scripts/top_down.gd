class_name TopDown
extends RefCounted
## The rules of a top-down level, such as the Arena. The level is one flat plane, and every player sees all of it from
## straight above, on one shared screen: see TopDownView. Its two axes loop at the edges of the screen, as in Asteroids:
## a ship, a shot, a shard, or a ribbon that leaves one edge comes back at the opposite edge. A disc, such as the
## Gravity well, does not loop: a wall stops everything at its edge. See GravityWell.
##
## Everything stays on the plane. Space.wrap() puts every point on it, and hold_on_plane() keeps each ship level, with
## its top toward the camera. Ships turn only left and right. A player flies with two sticks: see TwinStickPilot. Bots
## fly on the plane too: see PlanarBotPilot. The ships, shields, health, and damage are the ones of the 3D levels.

## Ships turn this many times faster than in the 3D levels. A player aims by turning the ship, so the ship must face
## the right stick's way almost at once: a half turn takes about a third of a second.
const TURN_FASTER := 5.0
## How fast a ship's turn picks up: it reaches its top turn rate in 1 / TURN_PICKUP of a second.
const TURN_PICKUP := 15.0
## A turn slows down this much sooner than it must, so that the ship stops on its aim and does not swing past it.
const STOP_MARGIN := 0.85
## Near its aim, a ship turns at this many times its angle off the aim, in radians a second, so that it settles.
const SETTLE := 20.0
## How far a shot flies, in metres: a little more than the longest way between two ships, across the edges.
const SHOT_RANGE := 100.0
## Below this speed, in metres a second, a ship that brakes stops braking and comes to rest.
const STILL_SPEED := 1.0
## The thrust that brakes: small and against the motion, so that the engines slow the ship at their full acceleration.
const BRAKE_THRUST := 0.02
## Where the players start, as parts of the level's width and depth: one near each corner. Players 1 and 2 start in
## opposite corners.
const STARTS: Array[Vector2] = [Vector2(-0.3, -0.3), Vector2(0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3)]


## Gives a ship the turns of a top-down level. ShipStats.apply() calls it after it sets the top turn rate.
static func fit_turns(ship: Ship) -> void:
	ship.max_turn_rate *= TURN_FASTER
	ship.turn_acceleration = ship.max_turn_rate * TURN_PICKUP


## Where player number starts. In a disc, around the hole: see GravityWell.
static func start_of(number: int) -> Vector3:
	if Space.ball_radius > 0.0:
		return GravityWell.start_of(number)
	var part := STARTS[number % STARTS.size()]
	return Vector3(part.x * Space.size.x, 0.0, part.y * Space.size.z)


## How far a shot flies, in metres: SHOT_RANGE, or in a disc, a little more than the disc is wide. So in each, a shot
## reaches every other ship.
static func shot_range() -> float:
	return GravityWell.shot_range() if Space.ball_radius > 0.0 else SHOT_RANGE


## A way without its height: along the plane. Zero for a way straight up or down.
static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


## Keeps a ship on the plane: no speed up or down, and level, with its top toward the camera.
static func hold_on_plane(ship: Ship) -> void:
	ship.velocity.y = 0.0
	ship.fall.y = 0.0
	if ship.basis.y.dot(Vector3.UP) > 0.9999:
		return
	var forward := flat(ship.forward())
	if forward.length() < 0.001:
		forward = flat(ship.basis.y)
	ship.basis = Basis.looking_at(forward.normalized() if forward.length() > 0.001 else Vector3.FORWARD, Vector3.UP)
	ship.turn_rate = Vector3(0.0, ship.turn_rate.y, 0.0)


## The turn command, from -1 to 1, that turns a ship to face a way on the plane as fast as it can, and stops it there.
## Positive turns left. The turn slows in time to stop on the way, from the ship's top turn rate and how fast its turn
## picks up.
static func turn_toward(ship: Ship, way: Vector3) -> float:
	var forward := flat(ship.forward())
	var wanted := flat(way)
	if forward.length() < 0.001 or wanted.length() < 0.001:
		return 0.0
	var off := forward.signed_angle_to(wanted, Vector3.UP)
	var top := maxf(ship.max_turn_rate, 0.001)
	var rate := minf(top, sqrt(2.0 * ship.turn_acceleration * absf(off)) * STOP_MARGIN)
	rate = minf(rate, absf(off) * SETTLE)
	return clampf(signf(off) * rate / top, -1.0, 1.0)


## The thrust command, in the ship's own directions, that moves a ship along a way on the plane. The way's length,
## up to 1, is how hard: the ship speeds up toward that share of its top speed.
static func thrust_along(ship: Ship, way: Vector3) -> Vector3:
	var thrust := ship.basis.inverse() * flat(way).limit_length(1.0)
	thrust.y = 0.0
	return thrust


## The thrust command that stops a ship as fast as its engines can: against its motion. Zero once the ship is almost
## still, so that it then comes to rest.
static func brake(ship: Ship) -> Vector3:
	var motion := flat(ship.velocity)
	if motion.length() < STILL_SPEED:
		return Vector3.ZERO
	return thrust_along(ship, -motion.normalized() * BRAKE_THRUST)
