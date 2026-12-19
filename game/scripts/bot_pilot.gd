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
##
## Inside rock, a bot that can not see its target follows the level's paths to it: through rooms, tunnels, and
## wormholes. See Paths.

var target: Body
## When this is not empty, the bot picks its target from these each step: the nearest one that is alive, other than
## its own ship.
var targets: Array[Ship] = []
var keep_distance := 40.0
## The bot fires when its aim is this close to the target. 1.0 is exact.
var aim_to_fire := 0.995
## How skilled the bot is, from 0 to 1. See Setup.skill(). Skill makes it sweep its colour faster, aim better, and use
## the afterburner. Its ship's speed, turning, damage, and size come from skill too: see World.
var skill := 0.0
## How fast the bot sweeps its colour, as a share of a player's sweep: at the least skill, and at the most.
const LEAST_SWEEP := 0.5
## How far off the bot's aim wanders, in radians: at the least skill, and at the most. Even the best bot misses some.
const WORST_AIM := 0.06
const BEST_AIM := 0.015
## The bot burns the afterburner to close in on a target further than this many times keep_distance.
const BURN_FROM := 2.5

## The bot's aim wanders slowly, so that its misses come in runs, as a person's do.
var _wander := 0.0
## Below this health, the bot defends even while it fires.
const LOW_HEALTH := 0.4
## How often a bot inside rock looks for its way again, in seconds.
const PLAN_EVERY := 0.25
## A bot on a path flies ahead when its nose is this close to the next point. 1.0 is exact.
const FLY_WHEN_FACING := 0.8

## The level inside rock, or null. A bot in one follows its paths. See Interior.paths.
var interior: Interior
## The point the bot flies to next, on its way to its target. Its target itself when it sees it.
var _way_point := Vector3.ZERO
var _until_plan := 0.0
var _last_place := Vector3.ZERO
var _sees := false


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if not targets.is_empty():
		target = _nearest(ship)
	if target == null or not target.alive or not ship.alive:
		return command

	_wander += 1.0 / 60.0
	if interior != null and interior.paths != null and not _sees_target(ship):
		return _follow_path(ship, command)

	# Where the target is, in the ship's own directions.
	var to_target: Vector3 = ship.basis.inverse() * Space.offset(ship.position, target.position)
	var distance := to_target.length()
	if distance < 0.001:
		return command
	var miss := lerpf(WORST_AIM, BEST_AIM, skill)
	var off := Vector3(sin(_wander * 1.3) + sin(_wander * 3.1) * 0.5, cos(_wander * 1.7) + sin(_wander * 2.3) * 0.5, 0.0) / 1.5
	var aim := (to_target / distance + off * miss).normalized()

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
	# A skilled bot burns the afterburner to close in, while it has power to spare.
	command.boost = skill > 0.0 and distance > keep_distance * BURN_FROM and -aim.z > 0.9 and ship.power > 1.0 - skill * 0.7

	command.fire = -aim.z >= aim_to_fire and distance <= ship.shot_range
	command.hue = steer_hue(ship.hue, want_hue(ship, command.fire))
	return command


## True when the bot sees its target, inside rock. It looks again every PLAN_EVERY, and at once after it goes
## through a wormhole.
func _sees_target(ship: Ship) -> bool:
	_until_plan -= 1.0 / 60.0
	var jumped := ship.position.distance_to(_last_place) > 20.0
	_last_place = ship.position
	if _until_plan <= 0.0 or jumped:
		_until_plan = PLAN_EVERY
		_way_point = interior.paths.next_point(ship.position, target.position)
		_sees = _way_point == target.position
	return _sees


## Flies to the next point on the way to the target: turns to it, and goes ahead when the nose points near it.
func _follow_path(ship: Ship, command: ShipCommand) -> ShipCommand:
	var to_point: Vector3 = ship.basis.inverse() * (_way_point - ship.position)
	if to_point.length() < 0.001:
		return command
	var aim := to_point.normalized()
	command.turn.x = clampf(aim.y * 3.0, -1.0, 1.0)
	command.turn.y = clampf(-aim.x * 3.0, -1.0, 1.0)
	if aim.z > 0.0:
		command.turn.y = -1.0 if aim.x >= 0.0 else 1.0
	command.thrust.z = -1.0 if -aim.z >= FLY_WHEN_FACING else 0.0
	command.hue = steer_hue(ship.hue, want_hue(ship, false))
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
func steer_hue(from: float, to: float) -> float:
	var apart := fposmod(to - from + 0.5, 1.0) - 0.5
	var sweep := lerpf(LEAST_SWEEP, 1.0, skill)
	return clampf(apart * 40.0, -sweep, sweep)


func _nearest(ship: Ship) -> Ship:
	var nearest: Ship = null
	var nearest_distance := INF
	for candidate in targets:
		var distance := Space.offset(ship.position, candidate.position).length()
		if candidate != ship and candidate.alive and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
