class_name Station
## A space station, built like a real one: a long truss with large flat solar arrays at its ends, white modules
## that cross it at the centre, and two radiators. The gaps between the parts are wide, for ships to fly through
## and to hide behind. The truss runs along the station's x axis. Its z axis faces away from the hole.

## The truss's half length, and the half size of its square cross-section, in metres.
const TRUSS_HALF_LENGTH := 54.0
const TRUSS_HALF := 2.0
## The solar arrays: two at each end of the truss, side by side, each with a wing above and below it.
## Each wing's half width along the truss, its length out from the truss, and its half thickness, in metres.
const ARRAY_HALF_WIDTH := 6.0
const ARRAY_LENGTH := 28.0
const ARRAY_HALF_THICKNESS := 0.25
## Where along the truss the middle of each array is, in metres from the centre.
const ARRAY_PLACES := [34.0, 48.0]
## The modules: cylinders through the centre, along z and along y. Radius and half length, in metres.
const MODULE_RADIUS := 3.5
const MODULE_HALF_LENGTH := 20.0
const CROSS_MODULE_RADIUS := 3.0
const CROSS_MODULE_HALF_LENGTH := 12.0
## The radiators: flat white panels above and below the truss, near the centre.
const RADIATOR_PLACE := 14.0
const RADIATOR_HALF_WIDTH := 3.0
const RADIATOR_LENGTH := 16.0
## How many sides each cylinder has.
const SIDES := 24

const WHITE := Color(0.8, 0.8, 0.78)
const SOLAR := Color(0.1, 0.16, 0.36)


## Makes the station's mesh: one surface for the white parts and one for the solar arrays, each with its material.
static func make() -> ArrayMesh:
	var white := SurfaceTool.new()
	white.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(white, Vector3.ZERO, Vector3(TRUSS_HALF_LENGTH, TRUSS_HALF, TRUSS_HALF))
	_add_tube(white, Vector3(0.0, 0.0, -MODULE_HALF_LENGTH), Vector3(0.0, 0.0, MODULE_HALF_LENGTH), MODULE_RADIUS)
	_add_tube(white, Vector3(0.0, -CROSS_MODULE_HALF_LENGTH, 0.0), Vector3(0.0, CROSS_MODULE_HALF_LENGTH, 0.0),
			CROSS_MODULE_RADIUS)
	var solar := SurfaceTool.new()
	solar.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for up in [-1.0, 1.0]:
			# The radiators stand edge on to the hole, the solar arrays face it.
			var radiator_middle := Vector3(side * RADIATOR_PLACE, up * (TRUSS_HALF + RADIATOR_LENGTH / 2.0), 0.0)
			_add_box(white, radiator_middle, Vector3(RADIATOR_HALF_WIDTH, RADIATOR_LENGTH / 2.0, ARRAY_HALF_THICKNESS))
			for place: float in ARRAY_PLACES:
				var middle := Vector3(side * place, up * (TRUSS_HALF + 1.0 + ARRAY_LENGTH / 2.0), 0.0)
				_add_box(solar, middle, Vector3(ARRAY_HALF_WIDTH, ARRAY_LENGTH / 2.0, ARRAY_HALF_THICKNESS))
				# A thin mast from the truss along the wing's middle.
				_add_box(white, middle - Vector3(0.0, up * 0.5, 0.0), Vector3(0.3, ARRAY_LENGTH / 2.0 + 0.5, 0.4))
	var mesh := white.commit()
	solar.commit(mesh)
	mesh.surface_set_material(0, Looks.solid(WHITE))
	mesh.surface_set_material(1, Looks.solid(SOLAR))
	return mesh


static func _add_box(tool: SurfaceTool, middle: Vector3, half: Vector3) -> void:
	for axis in 3:
		for sign in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			var centre := middle + normal * half[axis]
			_add_quad(tool, [centre - u - v, centre + u - v, centre + u + v, centre - u + v], [normal, normal, normal, normal])


## A closed cylinder from a to b.
static func _add_tube(tool: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	for n in SIDES:
		var around: Array[Vector3] = []
		for m in [n, n + 1]:
			var angle := TAU * float(m) / SIDES
			around.append(side * cos(angle) + other * sin(angle))
		_add_quad(tool, [a + around[0] * radius, b + around[0] * radius, b + around[1] * radius, a + around[1] * radius],
				[around[0], around[0], around[1], around[1]])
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
