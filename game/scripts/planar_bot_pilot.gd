class_name PlanarBotPilot
extends BotPilot
## A bot in a top-down level. It flies as a player does there: it moves and aims apart, and it turns only left and
## right, so it never leaves the plane. See TopDown.
##
## It turns to the nearest target, and fires when its nose points at it. It keeps its distance, and it circles the
## target all the time, so that it is harder to hit. A skilled bot burns the afterburner to close in on a far target,
## and its ribbon trails behind it. Its colour follows BotPilot's rules: it attacks and defends with its colour.

## The distance that the bot keeps from its target, in metres. The level is one screen, so the bot keeps closer than in
## 3D.
const PLANE_DISTANCE := 25.0
## The bot burns the afterburner to close in on a target further than this many times its distance.
const PLANE_BURN_FROM := 1.8
## How hard the bot circles its target, as a share of its top speed.
const CIRCLE := 0.6

## Which way the bot circles: 1 to the left, -1 to the right. Every other bot circles the other way, so that they do not
## all circle alike.
var _circle_way := 1.0
## How many of these bots have been made.
static var _made := 0


func _init() -> void:
	keep_distance = PLANE_DISTANCE
	_circle_way = 1.0 if _made % 2 == 0 else -1.0
	_made += 1


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if not targets.is_empty():
		target = _nearest(ship)
	if target == null or not target.alive or not ship.alive:
		command.thrust = TopDown.brake(ship) if ship.alive else Vector3.ZERO
		return command

	_wander += 1.0 / 60.0
	var to_target := TopDown.flat(Space.offset(ship.position, target.position))
	var distance := to_target.length()
	if distance < 0.001:
		return command
	var toward := to_target / distance
	# The aim wanders a little to each side, in runs, as BotPilot's does.
	var miss := lerpf(WORST_AIM, BEST_AIM, skill)
	var off := (sin(_wander * 1.3) + sin(_wander * 3.1) * 0.5) / 1.5 * miss
	command.turn.y = TopDown.turn_toward(ship, toward.rotated(Vector3.UP, off))

	# Around the target all the time, and in or out to keep the distance.
	var way := toward.cross(Vector3.UP) * CIRCLE * _circle_way
	if distance > keep_distance * 1.5:
		way += toward
	elif distance < keep_distance * 0.5:
		way -= toward
	var facing := TopDown.flat(ship.forward()).normalized().dot(toward)
	# A skilled bot burns the afterburner to close in, while it has power to spare. The afterburner pushes it the way
	# that its nose points, which is at the target.
	command.boost = skill > 0.0 and distance > keep_distance * PLANE_BURN_FROM and facing > 0.9 \
			and ship.power > 1.0 - skill * 0.7
	if command.boost:
		way = toward
	command.thrust = TopDown.thrust_along(ship, way)

	command.fire = facing >= aim_to_fire and distance <= ship.shot_range
	command.hue = steer_hue(ship.hue, want_hue(ship, command.fire))
	return command
