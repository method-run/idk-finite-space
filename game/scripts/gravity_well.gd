class_name GravityWell
extends RefCounted
## The rules of the Gravity well: the Black hole level on one plane. The level is a disc, with the black hole at its
## middle and a wall at its edge. Every player sees all of it from straight above, on one shared screen. See WellView.
##
## The hole is the Black hole level's own: the same pull, the same black sphere, and the same accretion disk. See
## BlackHole. Here everything is on the disk's plane, so a ship that flies through the disk burns, as a ship in the
## disk's plane does in 3D. A ship that touches the black sphere goes through the wormhole. It comes out near the wall
## on the side that it was heading for, and heads back toward the hole. See Wormhole.
## Nothing leaves the disc: the wall stops it, as the ball's wall does in 3D. See Game.hold_in_ball().
##
## To slingshot, a player burns the afterburner past the hole, a little outside its disk, and steers along their way.
## The pull bends the way around the hole, and adds speed. Bots keep out of the disk: see PlanarBotPilot.

## Players start this share of the way from the hole to the wall. There, the hole pulls a ship that holds still into
## its disk in about 4 seconds.
const START_SHARE := 0.8
## Ships that come back, drones, and bots keep at least this far from the hole, in metres. The accretion disk reaches
## 42 m, and its outer part burns little.
const CLEAR := 50.0
## Drones keep at least this far from where players start, in metres, so that no player starts in a drone.
const START_CLEAR := 20.0
## How far past the wall the view shows, in metres, so that the wall's line is not on the edge of the screen.
const VIEW_MARGIN := 4.0
## A shot flies this much further than the disc is wide, in metres. So it reaches every other ship, as in the Arena.
const SHOT_PAST_WIDTH := 10.0


## True in a top-down level that is a disc: the Gravity well.
static func active() -> bool:
	return Levels.is_top_down() and Levels.ball_radius() > 0.0


## Where player number starts: around the hole, on a diagonal toward the corner where they start in the Arena. So
## players 1 and 2 start on opposite sides of the hole, and each player's corner of the screen is the one nearest their
## ship. Each player faces the hole, as in 3D. See Game._add_player_ship().
static func start_of(number: int) -> Vector3:
	var part := TopDown.STARTS[number % TopDown.STARTS.size()]
	return Vector3(part.x, 0.0, part.y).normalized() * Space.ball_radius * START_SHARE


## True when a point is at least clear, in metres, from every place where a player starts.
static func clear_of_starts(point: Vector3, clear: float) -> bool:
	for number in TopDown.STARTS.size():
		if point.distance_to(start_of(number)) < clear:
			return false
	return true


## A random point on the disc, at least clear from the hole and at most reach from it. Each part of that ring is as
## likely as any other part of the same size.
static func random_point(random: RandomNumberGenerator, clear: float, reach: float) -> Vector3:
	var inner := minf(clear, reach)
	var distance := sqrt(random.randf_range(inner * inner, reach * reach))
	var angle := random.randf() * TAU
	return Vector3(cos(angle), 0.0, sin(angle)) * distance


## How far a shot flies, in metres.
static func shot_range() -> float:
	return Space.ball_radius * 2.0 + SHOT_PAST_WIDTH


## How wide the view must be to show the whole disc, in metres.
static func shown_width() -> float:
	return (Space.ball_radius + VIEW_MARGIN) * 2.0


## How near the hole the straight way from one point to another passes, in metres.
static func nearest_to_hole(from: Vector3, to: Vector3) -> float:
	var start := TopDown.flat(from)
	var way := TopDown.flat(to) - start
	var along := clampf(-start.dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
	return (start + way * along).length()
