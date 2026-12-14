class_name Space
extends RefCounted
## The shape of space. Code asks Space for distances and beam hits, and does not calculate them itself.
## Space is open for now. Looping space changes only this file.


class Hit:
	var body: Body
	var distance := 0.0


## The way from one point to another.
static func offset(from: Vector3, to: Vector3) -> Vector3:
	return to - from


## The first body that a straight beam hits. When the beam hits nothing, body is null and distance is max_range.
static func first_hit(origin: Vector3, direction: Vector3, max_range: float, bodies: Array[Body], shooter: Body) -> Hit:
	var hit := Hit.new()
	hit.distance = max_range
	for body in bodies:
		if body == shooter or not body.alive:
			continue
		var to_body := offset(origin, body.position)
		var along_beam := to_body.dot(direction)
		if along_beam <= 0.0:
			continue
		var miss_squared := to_body.length_squared() - along_beam * along_beam
		var radius_squared := body.radius * body.radius
		if miss_squared > radius_squared:
			continue
		var distance := maxf(along_beam - sqrt(radius_squared - miss_squared), 0.0)
		if distance < hit.distance:
			hit.body = body
			hit.distance = distance
	return hit
