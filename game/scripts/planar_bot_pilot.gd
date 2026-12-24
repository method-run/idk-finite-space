class_name PlanarBotPilot
extends BotPilot
## A bot in a top-down level. It flies as a player does there: it moves and aims apart, and it turns only left and
## right, so it never leaves the plane. See TopDown.
##
## It turns to the nearest target, and fires when its nose points at it. It keeps its distance, and it circles the
## target all the time, so that it is harder to hit. A skilled bot burns the afterburner to close in on a far target,
## and its ribbon trails behind it. Its colour follows BotPilot's rules: it attacks and defends with its colour.
##
## In a level with a black hole, such as the Gravity well, the bot keeps out of the hole's accretion disk, which burns.
## It looks a moment ahead, with the hole's pull, and when it would come near the disk, it moves out and around it. It
## does not burn the afterburner toward a target past the hole, and it does not fire a shot that passes near the hole,
## as the hole bends such a shot away. See GravityWell.

## The distance that the bot keeps from its target, in metres. The level is one screen, so the bot keeps closer than in
## 3D.
const PLANE_DISTANCE := 25.0
## The bot burns the afterburner to close in on a target further than this many times its distance.
const PLANE_BURN_FROM := 1.8
## How hard the bot circles its target, as a share of its top speed.
const CIRCLE := 0.6
## How far ahead the bot looks for the hole, in seconds.
const HOLE_LOOK_AHEAD := 1.0
## The bot fires only when its shot passes at least this far from the hole, in metres. A shot that passes nearer
## bends a long way, or falls in.
const SHOT_CLEAR := 20.0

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
		if ship.alive:
			# With nothing to fight, the bot stops, out of the hole's disk.
			var away := _clear_of_hole(ship, Vector3.ZERO)
			command.thrust = TopDown.brake(ship) if away == Vector3.ZERO else TopDown.thrust_along(ship, away)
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
			and ship.power > 1.0 - skill * 0.7 and not _hole_between(ship.position, target.position, GravityWell.CLEAR)
	if command.boost:
		way = toward
	command.thrust = TopDown.thrust_along(ship, _clear_of_hole(ship, way))

	command.fire = facing >= aim_to_fire and distance <= ship.shot_range \
			and not _hole_between(ship.position, ship.position + ship.forward() * distance, SHOT_CLEAR)
	command.hue = steer_hue(ship.hue, want_hue(ship, command.fire))
	return command


## True when the straight way from one point to another passes nearer the hole than clear, in metres. False in a
## level with no hole.
static func _hole_between(from: Vector3, to: Vector3, clear: float) -> bool:
	return Space.hole_strength > 0.0 and GravityWell.nearest_to_hole(from, to) < clear


## The way to move, with no part of it toward the hole's disk when the bot would come near the disk in
## HOLE_LOOK_AHEAD seconds. The nearer it would come, the more it moves out instead, and against its fall: only thrust
## against the fall takes the fall away. By the disk's edge, it moves only out.
static func _clear_of_hole(ship: Ship, way: Vector3) -> Vector3:
	if Space.hole_strength <= 0.0:
		return way
	var at := TopDown.flat(ship.position)
	var falling := TopDown.flat(ship.fall)
	var ahead := at + TopDown.flat(ship.velocity) * HOLE_LOOK_AHEAD + falling * HOLE_LOOK_AHEAD \
			+ TopDown.flat(Space.pull(at)) * 0.5 * HOLE_LOOK_AHEAD * HOLE_LOOK_AHEAD
	var nearest := GravityWell.nearest_to_hole(at, ahead)
	if nearest >= GravityWell.CLEAR or at.length() < 0.001:
		return way
	var out := at.normalized()
	way -= out * minf(way.dot(out), 0.0)
	var escape := (out - falling / maxf(falling.length(), 1.0)).normalized()
	var disk_edge := BlackHole.RADIUS * BlackHole.PLANAR_DISK_OUTER
	return way.lerp(escape, clampf((GravityWell.CLEAR - nearest) / (GravityWell.CLEAR - disk_edge), 0.0, 1.0))
