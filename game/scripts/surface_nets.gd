class_name SurfaceNets
extends RefCounted
## Finds the surface of a solid that code shapes as a field, and makes a mesh of it: surface nets.
##
## The field says how far each point is outside the solid, about, in metres: negative inside it. The surface is where
## the field crosses zero. There is one point in each small cube that the surface passes through: the middle of the
## places where the surface crosses the cube's edges. Each edge that the surface crosses joins the points of the four
## cubes around it. The big rocks and the Pretzel use this. See BigRock and Pretzel.
##
## The field's samples come in blocks, so that a big field can leave out the blocks that the surface does not pass
## through. A block is size small cubes along each side, so it has size + 1 samples along each side: its last samples
## are also the first samples of the next block. The key of a block is its place: the block at (1, 0, 0) starts size
## small cubes along x from the field's corner. A block's samples go along x first, then y, then z.


## The surface where the field crosses zero, as mesh arrays: its points, normals, and triangles. blocks holds the
## samples of each block by its place, as a Vector3i. cell is the size of a small cube, in metres, and corner is where
## the block at (0, 0, 0) starts. The front of each triangle faces out of the solid.
static func surface(blocks: Dictionary, size: int, cell: float, corner: Vector3) -> Array:
	var side := size + 1
	var corner_steps: Array[Vector3i] = []
	for n in 8:
		corner_steps.append(Vector3i(n & 1, (n >> 1) & 1, (n >> 2) & 1))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	# For each block, the index of the point in each of its small cubes, or -1.
	var index_of := {}
	for place: Vector3i in blocks:
		var field: PackedFloat32Array = blocks[place]
		var indices := PackedInt32Array()
		indices.resize(size * size * size)
		indices.fill(-1)
		# One point in each cube that the surface passes through: the middle of the places where it crosses the edges.
		for k in size:
			for j in size:
				for i in size:
					var values: Array[float] = []
					var inside := 0
					for step in corner_steps:
						var value := field[((k + step.z) * side + j + step.y) * side + i + step.x]
						values.append(value)
						if value < 0.0:
							inside += 1
					if inside == 0 or inside == 8:
						continue
					var sum := Vector3.ZERO
					var crossings := 0
					for a in 8:
						for axis in 3:
							var b := a | (1 << axis)
							if b == a or (values[a] < 0.0) == (values[b] < 0.0):
								continue
							var t := values[a] / (values[a] - values[b])
							sum += Vector3(corner_steps[a]).lerp(Vector3(corner_steps[b]), t)
							crossings += 1
					var gradient := Vector3(
						values[1] + values[3] + values[5] + values[7] - values[0] - values[2] - values[4] - values[6],
						values[2] + values[3] + values[6] + values[7] - values[0] - values[1] - values[4] - values[5],
						values[4] + values[5] + values[6] + values[7] - values[0] - values[1] - values[2] - values[3])
					indices[(k * size + j) * size + i] = points.size()
					points.append(corner + (Vector3(place * size + Vector3i(i, j, k)) + sum / crossings) * cell)
					normals.append(gradient.normalized())
		index_of[place] = indices
	# Each edge that the surface crosses joins the points of the four cubes around it. Each block takes the edges that
	# start at its own samples: all but its last along each side, which belong to the next block.
	var triangles := PackedInt32Array()
	for place: Vector3i in blocks:
		var field: PackedFloat32Array = blocks[place]
		for k in size:
			for j in size:
				for i in size:
					var here := field[(k * side + j) * side + i]
					for axis in 3:
						var step := Vector3i.ZERO
						step[axis] = 1
						var there := field[((k + step.z) * side + j + step.y) * side + i + step.x]
						if (here < 0.0) == (there < 0.0):
							continue
						var u := Vector3i.ZERO
						var v := Vector3i.ZERO
						u[(axis + 1) % 3] = 1
						v[(axis + 2) % 3] = 1
						var base := Vector3i(i, j, k)
						var quad: Array[int] = []
						for cube: Vector3i in [base - u - v, base - v, base, base - u]:
							quad.append(_point_of(index_of, place, cube, size))
						if quad.has(-1):
							continue
						# The corners go round the edge anticlockwise, seen from its far end. Godot draws the side where
						# they go clockwise, so the front must face the end of the edge that is outside the solid. The
						# grid decides this, not the normals, which can point the wrong way at a sharp rim.
						if here < 0.0:
							quad.reverse()
						# Split the quad along the diagonal that folds it less, so that neither triangle turns its back.
						if fold(points, normals, quad[0], quad[1], quad[2], quad[3]) \
								> fold(points, normals, quad[1], quad[2], quad[3], quad[0]):
							quad = [quad[1], quad[2], quad[3], quad[0]]
						triangles.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	return arrays


## The index of the point in a small cube, or -1. cube is the cube's place in the block at place, and can be just
## outside it: then the cube is in the next block.
static func _point_of(index_of: Dictionary, place: Vector3i, cube: Vector3i, size: int) -> int:
	var block := place
	for axis in 3:
		if cube[axis] < 0:
			block[axis] -= 1
			cube[axis] += size
		elif cube[axis] >= size:
			block[axis] += 1
			cube[axis] -= size
	var indices: Variant = index_of.get(block)
	if indices == null:
		return -1
	return (indices as PackedInt32Array)[(cube.z * size + cube.y) * size + cube.x]


## The larger of a and b, with a rounded join of width k instead of a sharp edge. Where one is larger by k or more, it
## is that one, exactly.
static func smooth_max(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 - 0.5 * (b - a) / k, 0.0, 1.0)
	if h >= 1.0:
		return a
	if h <= 0.0:
		return b
	return lerpf(b, a, h) + k * h * (1.0 - h)


## How badly the quad a, b, c, d folds when split along a to c: the most that either triangle faces away from its
## corners' normals. Above 0, a triangle shows its back.
static func fold(points: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int, d: int) -> float:
	var worst := -INF
	for triangle in [[a, b, c], [a, c, d]]:
		var p0 := points[triangle[0]]
		# Godot's front is clockwise, so this cross product points out of the front.
		var front := (points[triangle[2]] - p0).cross(points[triangle[1]] - p0).normalized()
		var outward := (normals[triangle[0]] + normals[triangle[1]] + normals[triangle[2]]).normalized()
		worst = maxf(worst, -front.dot(outward))
	return worst
