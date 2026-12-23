class_name Asteroids
extends RefCounted
## Makes lumpy rocks, and places them in a level. See Structures.

## The rock's colour: a dark warm grey, so that ships and bolts stand out against it.
const ROCK := Color(0.32, 0.29, 0.27)
## How much a rock's surface rises and falls, as a share of its radius.
const LUMPS := 0.28
## How many pieces the rock's surface is cut into, around and from top to bottom. Pieces must stay small, so that
## the rock bends smoothly in the curved view.
const AROUND := 20
const DOWN := 10


## Puts a rock of about this radius at each centre. The rocks share one mesh, so that each view draws them all at once.
static func place(structures: Structures, centres: Array[Vector3], radius: float, random: RandomNumberGenerator) -> void:
	var rocks := []
	for centre in centres:
		rocks.append([centre, radius])
	_place(structures, rocks, random, false)


## Puts rocks on the plane of a top-down level. Each rock is [place, radius], with its middle on the plane. Seen from
## straight above, a rock shows its outline. So its solid is that outline, stood up straight: see upright(). A ship
## then slides along a rock and stays on the plane, and a shot stops where the rock shows.
static func place_on_plane(structures: Structures, rocks: Array, random: RandomNumberGenerator) -> void:
	_place(structures, rocks, random, true)


## Puts each rock, [centre, radius], at its centre, turned at random. The rocks share one mesh, so that each view draws
## them all at once. With upright_solids true, each solid is the rock's outline from above, stood up straight.
static func _place(structures: Structures, rocks: Array, random: RandomNumberGenerator, upright_solids: bool) -> void:
	var field := SurfaceTool.new()
	field.begin(Mesh.PRIMITIVE_TRIANGLES)
	for each: Array in rocks:
		var rock := make(each[1], random)
		var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU))
		var where := Transform3D(turn, each[0])
		field.append_from(rock["mesh"], 0, where)
		if upright_solids:
			structures.add_solid(upright(rock["hull"], turn), Transform3D(Basis.IDENTITY, each[0]))
		else:
			structures.add_solid(rock["hull"], where)
	if not rocks.is_empty():
		structures.add_picture(field.commit(), Looks.solid(ROCK))


## The points of a solid that is a hull's outline seen from straight above, stood up straight: each point of the hull,
## turned, at the hull's lowest height and at its highest. Every side of that solid is upright.
static func upright(hull: PackedVector3Array, turn: Basis) -> PackedVector3Array:
	var turned := PackedVector3Array()
	var lowest := INF
	var highest := -INF
	for point in hull:
		var at := turn * point
		turned.append(at)
		lowest = minf(lowest, at.y)
		highest = maxf(highest, at.y)
	var points := PackedVector3Array()
	for at in turned:
		points.append(Vector3(at.x, lowest, at.z))
		points.append(Vector3(at.x, highest, at.z))
	return points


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
