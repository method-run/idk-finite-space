class_name Space
extends RefCounted
## The shape of space. Code asks Space for distances, edges, and shot hits, and does not calculate them itself.
##
## Space is flat. An axis with a size loops: when a body leaves on one side, it comes back on the opposite side.
## The picture bends the long axis into a hoop (see shaders/noodle_bend.gdshaderinc), but the math here stays flat.


class Hit:
	var body: Body
	var distance := 0.0


## The size of each axis. 0 means the axis is open and does not loop.
static var size := Vector3.ZERO
## In a ball level, the radius of the ball, around the centre. Nothing can leave it. 0 in other levels.
static var ball_radius := 0.0
## In a black hole level, how hard the hole pulls: the pull in m/s² at 1 m. 0 in other levels. See pull().
static var hole_strength := 0.0
## In a black hole level, the radius of the black sphere.
static var hole_radius := 0.0
## The pull stops growing this close to the centre, so that it stays finite.
const CLOSEST_PULL := 1.0
## True in a top-down level: space is one flat plane, at height 0, and wrap() puts every point on it. See TopDown.
static var planar := false

## How far a shot goes in a noodle, in metres. It is the same in every noodle, because it is part of how the game plays.
const SHOT_RANGE := 200.0
## A shot's strength fades over this length, as things fade over one short length: see fade().
## At SHOT_RANGE, two and a half of these, the strength is gone.
const SHOT_FADE_LENGTH := SHOT_RANGE / 2.5
## Ships, drones, bolts, and dust are full up to DRAW_FROM metres away, fade, and are not drawn past DRAW_TO.
## What you can not hit does not need to be drawn. The shader has the same values: see World.
const DRAW_FROM := SHOT_RANGE
const DRAW_TO := 300.0
## The grid fades between these distances, measured in the bent picture, so that the whole hoop stays visible.
const GRID_DRAW_FROM := 400.0
const GRID_DRAW_TO := 800.0
## The game's own "speed of light", in metres a second, for the blue and red shift. A speed of this much toward
## or away from a player gives the full shift. A ship at full speed, 45 m a second, gives a clear shift,
## and a bolt, at 160 m a second, the full shift.
const LIGHT_SPEED := 60.0


static func loops(axis: int) -> bool:
	return size[axis] > 0.0


## The shortest way from one point to another. In a looping axis, this can cross the edge.
static func offset(from: Vector3, to: Vector3) -> Vector3:
	var way := to - from
	for axis in 3:
		if loops(axis):
			way[axis] -= size[axis] * roundf(way[axis] / size[axis])
	return way


## Moves a point that is past an edge to the opposite side. Each looping axis runs from -size/2 to size/2.
## In a top-down level, it also puts the point on the plane.
static func wrap(point: Vector3) -> Vector3:
	for axis in 3:
		if loops(axis):
			point[axis] -= size[axis] * floorf((point[axis] + size[axis] / 2.0) / size[axis])
	if planar:
		point.y = 0.0
	return point


## True if a point is further from the centre than the ball's wall, less margin. Always false outside a ball level.
static func outside_ball(point: Vector3, margin := 0.0) -> bool:
	return ball_radius > 0.0 and point.length() > ball_radius - margin


## Moves a point that is past the ball's wall, less margin, back onto it. Other points stay where they are.
static func into_ball(point: Vector3, margin := 0.0) -> Vector3:
	if not outside_ball(point, margin):
		return point
	return point.normalized() * (ball_radius - margin)


## The pull toward the centre, in m/s², at a point: it falls off with the square of the distance, as real gravity
## does. Zero when the level has no black hole.
static func pull(point: Vector3) -> Vector3:
	if hole_strength <= 0.0:
		return Vector3.ZERO
	var distance := maxf(point.length(), CLOSEST_PULL)
	return -point / maxf(point.length(), 0.001) * hole_strength / (distance * distance)


## True if a point is inside the black hole's black sphere. Always false when the level has no black hole.
static func in_hole(point: Vector3) -> bool:
	return hole_strength > 0.0 and point.length() < hole_radius


## The size of the shortest looping axis, or 0 in open space.
static func short_size() -> float:
	if not (loops(0) and loops(2)):
		return 0.0
	return minf(size.x, size.z)


## How strong something is at a distance, in short lengths of the noodle.
## Full to half a length, 40% at one length, 12% at two, and nothing from two and a half.
## The same curve is noodle_fade() in game/shaders/noodle_bend.gdshaderinc. Change both together.
static func fade(short_lengths: float) -> float:
	if short_lengths <= 0.5:
		return 1.0
	if short_lengths <= 1.0:
		return lerpf(1.0, 0.4, (short_lengths - 0.5) / 0.5)
	if short_lengths <= 2.0:
		return lerpf(0.4, 0.12, short_lengths - 1.0)
	return maxf(lerpf(0.12, 0.0, (short_lengths - 2.0) / 0.5), 0.0)


## How strong a shot is after it travels a distance. In open space a shot does not get weaker.
## A ship one copy of the noodle away is about as strong a target as it is visible.
## In a top-down level, every player sees the whole level at once, so a shot does not get weaker there either.
static func shot_strength(distance: float) -> float:
	if short_size() <= 0.0 or planar:
		return 1.0
	return fade(distance / SHOT_FADE_LENGTH)


## The ways to step to a copy of space within reach: back, none, or on, along each looping axis.
static func copy_steps(reach: float) -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var counts := Vector3i.ZERO
	for axis in 3:
		if loops(axis):
			counts[axis] = ceili(reach / size[axis])
	for x in range(-counts.x, counts.x + 1):
		for y in range(-counts.y, counts.y + 1):
			for z in range(-counts.z, counts.z + 1):
				steps.append(Vector3(x * size.x, y * size.y, z * size.z))
	return steps


## The first body that a straight line hits: a ray. Each bolt asks this for the short step that it moves.
## When the line hits nothing, body is null and distance is max_range.
## The line can cross edges, so it can hit a body on the opposite side of the noodle, or a copy further out.
## The line never hits ignore. Pass null to let it hit every body.
## A bolt's step is short, so it checks only the nearest copy of each body. See _only_nearest().
static func first_hit(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body], ignore: Body) -> Hit:
	var hit := Hit.new()
	hit.distance = max_range
	var steps: Array[Vector3] = []
	var shortest := shortest_loop()
	for body in bodies:
		if body == ignore or not body.alive:
			continue
		var nearest := offset(origin, body.position)
		if _only_nearest(max_range, body.radius, shortest):
			var distance := _ball_distance(nearest, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
			continue
		if steps.is_empty():
			steps = copy_steps(max_range)
		for step in steps:
			var distance := _ball_distance(nearest + step, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
	return hit


## How far past the box around a line first_hit_near_line() still looks for copies, in metres. Rounding then never
## leaves out a copy that first_hit() would hit.
const NEAR_LINE_MARGIN := 1.0


## The first body that a long line hits, as the aim's line: the same hit as first_hit(), bit for bit, but faster.
## For a long line, first_hit() tests every copy of each body within reach of the line's start: 147 copies of each
## body for a shot in the noodle. A copy can be hit only when its centre is within its radius of the line, so this
## tests only the copies in the box around the line, often none and seldom more than 9. It tests them in the same
## order as first_hit(), with the same sums, so it finds the same body at the same distance.
static func first_hit_near_line(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body], ignore: Body) -> Hit:
	var hit := Hit.new()
	hit.distance = max_range
	var shortest := shortest_loop()
	# The axes that loop, the long axis first: along it, most bodies are out of the box, so the test of the box ends
	# there.
	var axes: Array[int] = []
	for axis in [1, 0, 2]:
		if loops(axis):
			axes.append(axis)
	# first_hit() tests no copy further out than these, so neither does this.
	var most := Vector3i.ZERO
	for axis in axes:
		most[axis] = ceili(max_range / size[axis])
	var first := Vector3i.ZERO
	var last := Vector3i.ZERO
	for body in bodies:
		if body == ignore or not body.alive:
			continue
		var nearest := offset(origin, body.position)
		if _only_nearest(max_range, body.radius, shortest):
			var distance := _ball_distance(nearest, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
			continue
		# A copy that the line hits has its centre within radius of the line, and less than max_range + radius along
		# it. So on each axis, its centre is in the box around that part of the line, grown by radius.
		var reach := max_range + body.radius
		var grow := body.radius + NEAR_LINE_MARGIN
		var missed := false
		for axis in axes:
			var end := direction[axis] * reach
			first[axis] = maxi(ceili((minf(end, 0.0) - grow - nearest[axis]) / size[axis]), -most[axis])
			last[axis] = mini(floori((maxf(end, 0.0) + grow - nearest[axis]) / size[axis]), most[axis])
			if first[axis] > last[axis]:
				missed = true
				break
		if missed:
			continue
		for x in range(first.x, last.x + 1):
			for y in range(first.y, last.y + 1):
				for z in range(first.z, last.z + 1):
					var distance := _ball_distance(nearest + Vector3(x * size.x, y * size.y, z * size.z), direction, body.radius)
					if distance < hit.distance:
						hit.body = body
						hit.distance = distance
	return hit


## The size of the shortest axis that loops. INF when no axis loops.
static func shortest_loop() -> float:
	var shortest := INF
	for axis in 3:
		if loops(axis):
			shortest = minf(shortest, size[axis])
	return shortest


## True when a line of this length can hit only the nearest copy of a ball of this radius. A copy that the line hits
## is within length + radius of its start. Two copies of a ball are at least the shortest loop apart. So when twice
## that reach is less than the shortest loop, only one copy is in reach, and it is the nearest.
static func _only_nearest(length: float, radius: float, shortest: float) -> bool:
	return 2.0 * (length + radius) < shortest


## How far along the line it meets a ball. INF when it misses.
static func _ball_distance(to_ball: Vector3, direction: Vector3, radius: float) -> float:
	var along_line := to_ball.dot(direction)
	if along_line <= 0.0:
		return INF
	var miss_squared := to_ball.length_squared() - along_line * along_line
	var radius_squared := radius * radius
	if miss_squared > radius_squared:
		return INF
	return maxf(along_line - sqrt(radius_squared - miss_squared), 0.0)


## Where a point shows in the bent picture of a player at centre, with the curve of their view.
## The same bend as noodle_bend() in shaders/noodle_bend.gdshaderinc: change both together.
## The point is taken in its copy nearest to centre.
static func bend(point: Vector3, centre: Vector3, curve: float) -> Vector3:
	return bend_way(offset(centre, point), centre, curve)


## Where a point shows in the bent picture of a player at centre, when it is the way d from them. Unlike bend(), the
## point stays in the copy that d reaches, even past half a loop: the aim marks of a long shot stay ahead of the ship.
static func bend_way(d: Vector3, centre: Vector3, curve: float) -> Vector3:
	if size.y <= 0.0 or curve < 0.001:
		return centre + d
	var radius := size.y / (TAU * curve)
	var angle := d.y / radius
	var from_centre := radius + d.x
	return centre + Vector3(from_centre * cos(angle) - radius, from_centre * sin(angle), d.z)


## The blue and red shift of a point that moves at velocity, seen from a viewer at viewer_position that moves at
## viewer_velocity: -1 is the full blue shift (coming closer fast), 1 the full red shift (going away fast), 0 none.
## The same as noodle_shift() in shaders/noodle_bend.gdshaderinc: change both together.
static func shift(point: Vector3, velocity: Vector3, viewer_position: Vector3, viewer_velocity: Vector3) -> float:
	var d := offset(viewer_position, point)
	if d.length() < 0.01:
		return 0.0
	return clampf((velocity - viewer_velocity).dot(d.normalized()) / LIGHT_SPEED, -1.0, 1.0)
