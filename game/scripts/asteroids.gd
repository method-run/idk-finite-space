class_name Asteroids
extends RefCounted
## Makes lumpy rocks, and scatters a field of them in a level. See Structures.

## The rock's colour: a dark warm grey, so that ships and bolts stand out against it.
const ROCK := Color(0.32, 0.29, 0.27)
## The smallest and largest rock, in metres of radius.
const SMALLEST := 4.0
const LARGEST := 14.0
## How much a rock's surface rises and falls, as a share of its radius.
const LUMPS := 0.28
## How many pieces the rock's surface is cut into, around and from top to bottom. Pieces must stay small, so that
## the rock bends smoothly in the curved view.
const AROUND := 20
const DOWN := 10
## How far a rock keeps from a noodle's looping edges, in metres, past its own radius. Collision does not yet reach
## across an edge, so a rock near one could be flown through from the other side.
const EDGE_CLEARANCE := 6.0
## How far a rock keeps from where the players start, in metres.
const START_CLEARANCE := 40.0


## Scatters count rocks in the noodle, clear of the looping edges, of each other, and of the given places.
static func scatter(structures: Structures, count: int, random: RandomNumberGenerator, keep_clear: Array[Vector3]) -> void:
	var placed: Array[Vector4] = []  # xyz is the centre, w the radius
	# All the rocks share one mesh, so that each view draws them all at once.
	var field := SurfaceTool.new()
	field.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var radius := lerpf(SMALLEST, LARGEST, pow(random.randf(), 1.6))
		var room := Space.size / 2.0 - Vector3.ONE * (radius + EDGE_CLEARANCE)
		if room.x <= 0.0 or room.z <= 0.0:
			continue
		var centre := Vector3(random.randf_range(-room.x, room.x), random.randf_range(-room.y, room.y), random.randf_range(-room.z, room.z))
		if _crowded(centre, radius, placed, keep_clear):
			continue
		placed.append(Vector4(centre.x, centre.y, centre.z, radius))
		var rock := make(radius, random)
		var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU))
		var place := Transform3D(turn, centre)
		field.append_from(rock["mesh"], 0, place)
		structures.add_solid(rock["hull"], place)
	if not placed.is_empty():
		structures.add_picture(field.commit(), Looks.solid(ROCK))


static func _crowded(centre: Vector3, radius: float, placed: Array[Vector4], keep_clear: Array[Vector3]) -> bool:
	for other in placed:
		if Space.offset(centre, Vector3(other.x, other.y, other.z)).length() < radius + other.w + 8.0:
			return true
	for point in keep_clear:
		if Space.offset(centre, point).length() < radius + START_CLEARANCE:
			return true
	return false


## Puts a rock of about this radius at each centre. The rocks share one mesh, as in scatter().
static func place(structures: Structures, centres: Array[Vector3], radius: float, random: RandomNumberGenerator) -> void:
	var field := SurfaceTool.new()
	field.begin(Mesh.PRIMITIVE_TRIANGLES)
	for centre in centres:
		var rock := make(radius, random)
		var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU))
		var where := Transform3D(turn, centre)
		field.append_from(rock["mesh"], 0, where)
		structures.add_solid(rock["hull"], where)
	if not centres.is_empty():
		structures.add_picture(field.commit(), Looks.solid(ROCK))


## A lumpy rock of about this radius: a mesh to draw, and the points of its hull for collision.
## Returns {"mesh": ArrayMesh, "hull": PackedVector3Array}.
static func make(radius: float, random: RandomNumberGenerator) -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 1.3
	noise.fractal_octaves = 3
	var stretch := Vector3(random.randf_range(0.75, 1.25), random.randf_range(0.65, 1.0), random.randf_range(0.75, 1.25))

	var points: Array[Vector3] = []
	for row in DOWN + 1:
		var down := PI * row / DOWN
		for column in AROUND + 1:
			var around := TAU * column / AROUND
			var way := Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around))
			var lump := 1.0 + LUMPS * noise.get_noise_3dv(way * 1.5)
			points.append(way * stretch * radius * lump)

	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in DOWN:
		for column in AROUND:
			var a := row * (AROUND + 1) + column
			var b := a + AROUND + 1
			for index in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_vertex(points[index])
	tool.generate_normals()
	var mesh := tool.commit()

	var hull := PackedVector3Array()
	for point in points:
		hull.append(point)
	return {"mesh": mesh, "hull": hull}
