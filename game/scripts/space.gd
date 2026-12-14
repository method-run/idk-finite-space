class_name Space
extends RefCounted
## The shape of space. Code asks Space for distances, edges, and beam hits, and does not calculate them itself.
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


## The ways to step to a neighbour copy of space: one step back, none, or one step on along each looping axis.
static func neighbour_steps() -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var x_steps := [-1, 0, 1] if loops(0) else [0]
	var y_steps := [-1, 0, 1] if loops(1) else [0]
	var z_steps := [-1, 0, 1] if loops(2) else [0]
	for x in x_steps:
		for y in y_steps:
			for z in z_steps:
				steps.append(Vector3(x * size.x, y * size.y, z * size.z))
	return steps


## The first body that a straight beam hits. When the beam hits nothing, body is null and distance is max_range.
## The beam can cross edges, so it can hit a body on the opposite side of the noodle.
## This is correct while max_range is not more than the size of the shortest looping axis.
static func first_hit(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body], shooter: Body) -> Hit:
	var hit := Hit.new()
	hit.distance = max_range
	var steps := neighbour_steps()
	for body in bodies:
		if body == shooter or not body.alive:
			continue
		var nearest := offset(origin, body.position)
		for step in steps:
			var distance := _ball_distance(nearest + step, direction, body.radius)
			if distance < hit.distance:
				hit.body = body
				hit.distance = distance
	return hit


## How far along the beam it meets a ball. INF when it misses.
static func _ball_distance(to_ball: Vector3, direction: Vector3, radius: float) -> float:
	var along_beam := to_ball.dot(direction)
	if along_beam <= 0.0:
		return INF
	var miss_squared := to_ball.length_squared() - along_beam * along_beam
	var radius_squared := radius * radius
	if miss_squared > radius_squared:
		return INF
	return maxf(along_beam - sqrt(radius_squared - miss_squared), 0.0)
