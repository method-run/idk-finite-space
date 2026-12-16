class_name DiverPilot
extends BotPilot
## A test pilot for the black hole level: it dives into the hole again and again, at different angles and speeds,
## so that players can watch a ship fall, stretch, and go through. Start the game with "divers" to use it.
##
## It climbs to a random point 45 to 75 m out, then dives at the hole: aimed from dead centre to 6 m off, at
## 40% to full speed, and on the afterburner one dive in three. It climbs again after it goes through, swings past,
## or is destroyed.

enum Stage { CLIMB, DIVE }

const NEAREST_START := 45.0
const FURTHEST_START := 75.0
## How far off the centre a dive can aim, in metres. Most dives fall in.
const MOST_MISS := 6.0
## A dive that gets this far from the hole again, after it passed its nearest point, has swung past.
const SWUNG_PAST := 70.0

var stage := Stage.CLIMB
## Where the diver climbs to, or where it aims its dive.
var goal := Vector3.ZERO
var speed := 1.0
var burn := false
var _was_mirrored := false
var _closest := INF
var _started := false


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if not ship.alive:
		_started = false
		return command
	if not _started:
		_started = true
		_start_climb()
	var distance := ship.position.length()
	if stage == Stage.CLIMB and ship.position.distance_to(goal) < 10.0:
		_start_dive()
	elif stage == Stage.DIVE:
		_closest = minf(_closest, distance)
		var went_through := ship.mirrored != _was_mirrored
		var swung_past := distance > SWUNG_PAST and _closest < SWUNG_PAST - 20.0
		if went_through or swung_past:
			_was_mirrored = ship.mirrored
			_start_climb()
	_was_mirrored = ship.mirrored
	_steer(ship, command)
	if stage == Stage.DIVE:
		command.thrust.z = -speed
		command.boost = burn
	return command


func _start_climb() -> void:
	stage = Stage.CLIMB
	var way := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	goal = way * randf_range(NEAREST_START, FURTHEST_START)


func _start_dive() -> void:
	stage = Stage.DIVE
	_closest = INF
	var off := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	off -= goal.normalized() * off.dot(goal.normalized())
	goal = off.normalized() * randf_range(0.0, MOST_MISS) if off.length() > 0.001 else Vector3.ZERO
	speed = randf_range(0.4, 1.0)
	burn = randf() < 1.0 / 3.0


## Turns toward the goal. While it climbs, it thrusts once it points the right way.
func _steer(ship: Ship, command: ShipCommand) -> void:
	var to_goal: Vector3 = ship.basis.inverse() * (goal - ship.position)
	if to_goal.length() < 0.001:
		return
	var aim := to_goal.normalized()
	command.turn.x = clampf(aim.y * 3.0, -1.0, 1.0)
	command.turn.y = clampf(-aim.x * 3.0, -1.0, 1.0)
	if aim.z > 0.0:
		command.turn.y = -1.0 if aim.x >= 0.0 else 1.0
	if stage == Stage.CLIMB and aim.z < -0.8:
		command.thrust.z = -1.0
