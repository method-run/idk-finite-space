class_name Station
## A simple space station: a ring, a hub at its centre, and spokes that join them. Ships can fly through the ring,
## between the spokes. The ring's axis is the station's z axis.

## The radius of the ring, to the middle of its tube, in metres.
const RING_RADIUS := 30.0
## The radius of the ring's tube, in metres.
const TUBE_RADIUS := 4.0
## The hub's radius, and its half length along the axis, in metres.
const HUB_RADIUS := 7.0
const HUB_HALF_LENGTH := 8.0
## The spokes' radius, in metres.
const SPOKE_RADIUS := 1.5
const SPOKES := 4
## How many pieces make each round part.
const AROUND := 48
const ACROSS := 12


## Makes the station's mesh.
static func make() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_ring(tool)
	_add_tube(tool, Vector3(0.0, 0.0, -HUB_HALF_LENGTH), Vector3(0.0, 0.0, HUB_HALF_LENGTH), HUB_RADIUS, true)
	for n in SPOKES:
		var angle := TAU * n / SPOKES
		var out := Vector3(cos(angle), sin(angle), 0.0)
		_add_tube(tool, out * (HUB_RADIUS - 0.5), out * (RING_RADIUS - TUBE_RADIUS + 0.5), SPOKE_RADIUS, false)
	return tool.commit()


static func _add_ring(tool: SurfaceTool) -> void:
	for a in AROUND:
		for b in ACROSS:
			var corners: Array[Vector2] = [Vector2(a, b), Vector2(a + 1, b), Vector2(a + 1, b + 1), Vector2(a, b + 1)]
			var places: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for corner in corners:
				var around := TAU * corner.x / AROUND
				var across := TAU * corner.y / ACROSS
				var out := Vector3(cos(around), sin(around), 0.0)
				var normal := out * cos(across) + Vector3.BACK * sin(across)
				places.append(out * RING_RADIUS + normal * TUBE_RADIUS)
				normals.append(normal)
			_add_quad(tool, places, normals)


## A tube from a to b, with flat caps on its ends if capped.
static func _add_tube(tool: SurfaceTool, a: Vector3, b: Vector3, radius: float, capped: bool) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	for n in ACROSS * 2:
		var around: Array[Vector3] = []
		for m in [n, n + 1]:
			var angle := TAU * float(m) / (ACROSS * 2)
			around.append(side * cos(angle) + other * sin(angle))
		_add_quad(tool, [a + around[0] * radius, b + around[0] * radius, b + around[1] * radius, a + around[1] * radius],
				[around[0], around[0], around[1], around[1]])
		if capped:
			_add_triangle(tool, [b, b + around[1] * radius, b + around[0] * radius], axis)
			_add_triangle(tool, [a, a + around[0] * radius, a + around[1] * radius], -axis)


## Adds four corners as two triangles, turned so that their front faces the way the normals point.
static func _add_quad(tool: SurfaceTool, places: Array, normals: Array) -> void:
	for triangle in [[0, 1, 2], [0, 2, 3]]:
		var points: Array[Vector3] = [places[triangle[0]], places[triangle[1]], places[triangle[2]]]
		var normal: Vector3 = normals[triangle[0]] + normals[triangle[1]] + normals[triangle[2]]
		var order: Array = triangle
		if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0:
			order = [triangle[0], triangle[2], triangle[1]]
		for i in order:
			tool.set_normal(normals[i])
			tool.add_vertex(places[i])


static func _add_triangle(tool: SurfaceTool, points: Array, normal: Vector3) -> void:
	var order := [0, 1, 2]
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0:
		order = [0, 2, 1]
	for i in order:
		tool.set_normal(normal)
		tool.add_vertex(points[i])
