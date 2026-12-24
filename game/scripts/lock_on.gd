class_name LockOn
extends RefCounted
## One player's lock on a target: a ship or a drone that their nose follows. See PlayerPilot.
##
## The lock button picks the target nearest to the line that the player's shots fly, within range and within
## PICK_ANGLE of the nose. Shots fly straight in the game, and the curved view bends the shots' line and every target
## the same way, so the target nearest the line in the game is also the one nearest the line on screen.
##
## While the lock holds, the lock turns the nose toward the target, no faster than the ship can turn. The player still
## rolls, moves, and fires. The lock ends when:
## - the player presses lock again while the target is still the nearest to the line. When another target is nearer,
##   the lock goes to it instead;
## - the target burns its afterburner;
## - the target leaves the player's view. The view says so: see seen(). Without a view, the target must stay within
##   KEEP_ANGLE of the nose;
## - the target is destroyed or leaves the game.
##
## In a level that loops, such as the Noodleverse, the lock follows the copy of the target that it locked on, as the
## shots' aim marks do. When the target gets further than half a loop away, its nearest copy is on the other side of
## the ship, but the lock keeps the copy that it had. See way_from().

## How far from the nose the lock picks a target, in radians: 30 degrees.
const PICK_ANGLE := PI / 6.0
## Without a view, how far from the nose a target can go before the lock ends, in radians: 60 degrees.
const KEEP_ANGLE := PI / 3.0
## Near the target, the nose turns at most this many radians a second for each radian it is off, so that it settles
## on the target and does not swing past it.
const SETTLE := 8.0
## Each step, the nose slows down a little before it needs to, so that it does not swing past the target.
const BRAKE_MARGIN := 0.85

## The body that the nose follows, or null. A new target, or the same one again, starts from its nearest copy.
var target: Body = null:
	set(value):
		target = value
		_followed = null
## The way from the ship to the copy of the target that the lock follows, at the last check or steer.
var way := Vector3.ZERO
## The target that way leads to. When the target changes, the lock follows its nearest copy.
var _followed: Body = null
## True while the lock button was held at the last read, to find each new press.
var _held := false


## Takes the lock button's state at one read: a new press picks a target, changes it, or ends the lock.
func press(held: bool, ship: Ship) -> void:
	var pressed := held and not _held
	_held = held
	if not pressed or ship == null or not ship.alive:
		return
	var best := pick(ship, Game.of(ship))
	target = null if best == null or best == target else best


## The target nearest to the line of ship's shots: in range, within PICK_ANGLE of the nose, and not behind a wall.
## Returns null when there is none.
static func pick(ship: Ship, game: Game) -> Body:
	if game == null:
		return null
	var best: Body = null
	var best_angle := PICK_ANGLE
	for body in game.bodies:
		if not can_target(ship, body):
			continue
		var way := Space.offset(ship.position, body.position)
		if way.length() > ship.shot_range:
			continue
		var angle := ship.forward().angle_to(way)
		if angle >= best_angle:
			continue
		if game.structures != null and not game.structures.is_open_between(ship.position, ship.position + way, 0.0):
			continue
		best = body
		best_angle = angle
	return best


## True when ship can lock on body: another ship or a drone, in the game and not destroyed.
static func can_target(ship: Ship, body: Body) -> bool:
	return body != ship and is_instance_valid(body) and body.alive and not body.retired and (body is Ship or body is Drone)


## The way from a point to the copy of the target that the lock follows: the copy nearest to where it was. In a level
## that does not loop, it is the way to the target.
func way_from(from: Vector3) -> Vector3:
	if target == null:
		return Vector3.ZERO
	if _followed != target:
		return Space.offset(from, target.position)
	return way + Space.offset(from + way, target.position)


## Ends the lock when its target is gone, burns its afterburner, or, with no view to say, is far from the nose.
func check(ship: Ship) -> void:
	if target == null:
		return
	if ship == null or not ship.alive or not can_target(ship, target):
		target = null
	elif target is Ship and (target as Ship).boosting:
		target = null
	elif ship.forward().angle_to(_follow(ship)) > KEEP_ANGLE:
		target = null


## Moves way on to the ship's place now, and returns it.
func _follow(ship: Ship) -> Vector3:
	way = way_from(ship.position)
	_followed = target
	return way


## The player's view says whether the target is on their screen. When it is not, the lock ends.
func seen(on_screen: bool) -> void:
	if not on_screen:
		target = null


## Turns the nose toward the target: it sets the pitch and the turn of the command, and keeps the roll. The turn
## rate that it asks for lets the ship slow down in time, at its own turn acceleration, so it stops on the target.
func steer(ship: Ship, command: ShipCommand) -> void:
	if target == null:
		return
	var local := ship.basis.inverse() * _follow(ship)
	if local.length_squared() < 0.0001:
		return
	# The nose is -z. Turn left (+y) for a target on the left (-x), and pitch up (+x) for a target above (+y).
	var yaw_off := atan2(-local.x, -local.z)
	var pitch_off := atan2(local.y, Vector2(local.x, local.z).length())
	command.turn.x = _rate_for(pitch_off, ship) / ship.max_turn_rate
	command.turn.y = _rate_for(yaw_off, ship) / ship.max_turn_rate


## The turn rate that closes an angle off, in radians: as fast as the ship can turn, but slow enough to stop on time.
static func _rate_for(off: float, ship: Ship) -> float:
	var stop_in_time := sqrt(2.0 * ship.turn_acceleration * absf(off)) * BRAKE_MARGIN
	var rate := minf(minf(stop_in_time, SETTLE * absf(off)), ship.max_turn_rate)
	return clampf(signf(off) * rate, -ship.max_turn_rate, ship.max_turn_rate)
