class_name BotPilot
extends Pilot
## A simple bot. It turns toward its target, keeps a distance, and fires when it points at the target.
##
## It sweeps its colour, more slowly than a player can, to attack or to defend:
## - To attack, it moves toward the colour opposite its target's, so that its bolts go through the target's shield.
## - To defend, it moves toward the colour of what last struck it, so that its shield blocks it.
## Firing borrows the shield's power, so a bot that fires has little shield to defend with. So it attacks while
## it fires, and while nothing has struck it lately. Otherwise it defends. When its health is low, it defends
## even while it fires.

var target: Body
## When this is not empty, the bot picks its target from these each step: the nearest one that is alive.
var targets: Array[Ship] = []
var keep_distance := 40.0
## The bot fires when its aim is this close to the target. 1.0 is exact.
var aim_to_fire := 0.995
## How fast the bot sweeps its colour, as a share of a player's sweep.
const SWEEP := 0.5
## Below this health, the bot defends even while it fires.
const LOW_HEALTH := 0.4


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if not targets.is_empty():
		target = _nearest(ship)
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
	command.hue = steer_hue(ship.hue, want_hue(ship, command.fire))
	return command


## The colour the bot wants now: to attack its target, or to defend against what struck it.
func want_hue(ship: Ship, firing: bool) -> float:
	var attack := fposmod(target.hue + 0.5, 1.0) if target is Ship else ship.hue
	if ship.threat <= 0.0:
		return attack
	if firing and ship.health >= LOW_HEALTH:
		return attack
	return ship.threat_hue


## The sweep command that moves a hue toward another, the short way around the wheel, and stops on it.
static func steer_hue(from: float, to: float) -> float:
	var apart := fposmod(to - from + 0.5, 1.0) - 0.5
	return clampf(apart * 40.0, -SWEEP, SWEEP)


func _nearest(ship: Ship) -> Ship:
	var nearest: Ship = null
	var nearest_distance := INF
	for candidate in targets:
		var distance := Space.offset(ship.position, candidate.position).length()
		if candidate.alive and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
