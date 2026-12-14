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
static func wrap(point: Vector3) -> Vector3:
	for axis in 3:
		if loops(axis):
			point[axis] -= size[axis] * floorf((point[axis] + size[axis] / 2.0) / size[axis])
	return point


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
static func shot_strength(distance: float) -> float:
	if short_size() <= 0.0:
		return 1.0
	return fade(distance / short_size())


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
static func first_hit(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body], ignore: Body) -> Hit:
	var hit := Hit.new()
	hit.distance = max_range
	var steps := copy_steps(max_range)
	for body in bodies:
		if body == ignore or not body.alive:
			continue
		var nearest := offset(origin, body.position)
		for step in steps:
			var distance := _ball_distance(nearest + step, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
	return hit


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
