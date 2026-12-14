class_name BotPilot
extends Pilot
## A simple bot. It turns toward its target, keeps a distance, and fires when it points at the target.

var target: Body
var keep_distance := 40.0
## The bot fires when its aim is this close to the target. 1.0 is exact.
var aim_to_fire := 0.995


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if target == null or not target.alive or not ship.alive:
		return command

	# Where the target is, in the ship's own directions.
	var to_target: Vector3 = ship.basis.inverse() * Space.offset(ship.position, target.position)
	var distance := to_target.length()
	if distance < 0.001:
		return command
	var aim := to_target / distance

	command.turn.x = clampf(aim.y * 3.0, -1.0, 1.0)
	command.turn.y = clampf(-aim.x * 3.0, -1.0, 1.0)
	var target_is_behind := aim.z > 0.0
	if target_is_behind:
		command.turn.y = -1.0 if aim.x >= 0.0 else 1.0

	if distance > keep_distance * 1.5:
		command.thrust.z = -1.0
	elif distance < keep_distance * 0.5:
		command.thrust.z = 1.0
	command.thrust.x = 0.3  # circle the target slowly

	command.fire = -aim.z >= aim_to_fire and distance <= ship.shot_range
	return command
