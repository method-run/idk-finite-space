class_name BigRock
## A very large asteroid with two tunnels through it, big enough for ships to fly through.
##
## A hull cannot have holes, so code shapes this rock as a field: each point in space is inside the rock or outside
## it. The field is a lumpy ball, with a sleeve of rock round each tunnel added, and the tunnels taken away. make() then finds the surface where the field crosses
## zero, with surface nets: one point in each small cube that the surface passes through, joined to its neighbours.

## How much the lumps move the surface in or out, in metres.
const LUMPS := 6.0
## How many small cubes the field has along each side. More gives a smoother rock, but takes longer to make.
const CELLS := 40
## How far the field reaches from the centre, in metres. It must hold each rock with its lumps.
const REACH := 40.0
## How smoothly the tunnels' walls meet the rock's surface, in metres.
const BLEND := 6.0
## The least rock round a tunnel inside the rock, in metres. Where a tunnel bends near the surface, the rock swells
## out into a ridge over it, so that no wall is so thin that it breaks into shards.
const WALL := 4.0
## How many points along each tunnel's curve the field checks.
const TUNNEL_POINTS := 16

## Each kind of rock has:
## - radius: its radius before its lumps, in metres, from side to side.
## - tunnel_radius: the tunnels' radius, in metres. A ship is about 3 m across.
## - squash: how much shorter it is up and down, and front to back. 1 is not shorter.
## - tunnels: each tunnel is a curve that starts at its first point, ends at its last, and bends toward the points
##   between.
## The first rock's tunnels bend gently, so that a player can see light through each tunnel from its mouth.
const FIRST := {
	"radius": 28.0,
	"tunnel_radius": 7.0,
	"squash": Vector3(1.0, 1.25, 1.1),
	"tunnels": [
		[Vector3(-46.0, 6.0, -10.0), Vector3(0.0, -2.0, 2.0), Vector3(46.0, 3.0, -4.0)],
		[Vector3(-8.0, -46.0, -14.0), Vector3(6.0, 2.0, -12.0), Vector3(-2.0, 46.0, -8.0)],
	],
}
## The second rock's tunnels bend so far that no straight line goes through them, and they do not meet. This rock is
## a little bigger and rounder than the first, so that its tunnels have room to bend.
const SECOND := {
	"radius": 31.0,
	"tunnel_radius": 7.0,
	"squash": Vector3(1.0, 1.05, 1.05),
	"tunnels": [
		[Vector3(-46.0, -8.0, 12.0), Vector3(-12.0, -8.0, -32.0), Vector3(12.0, -8.0, -32.0), Vector3(46.0, -8.0, 12.0)],
		[Vector3(14.0, -46.0, 14.0), Vector3(-34.0, -12.0, 14.0), Vector3(-34.0, 12.0, 14.0), Vector3(14.0, 46.0, 14.0)],
	],
}


## Makes a rock of the kind given, with its lumps from seed_number. Returns its mesh, with normals that follow
## the field so that it looks smooth.
static func make(seed_number: int, kind: Dictionary = FIRST) -> ArrayMesh:
	return mesh_of(surface(seed_number, kind))


## A mesh from the arrays that surface() gives.
static func mesh_of(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The rock's surface as mesh arrays: its points, normals, and triangles. This is the slow part of make(), and it
## touches nothing outside itself, so it can run on another thread.
static func surface(seed_number: int, kind: Dictionary = FIRST) -> Array:
	var noise := lumps(seed_number)
	var tunnels := paths(kind, TUNNEL_POINTS)
	var size := CELLS + 1
	var cell := 2.0 * REACH / CELLS
	var field := PackedFloat32Array()
	field.resize(size * size * size)
	for k in size:
		for j in size:
			for i in size:
				var point := Vector3(i, j, k) * cell - Vector3.ONE * REACH
				field[(k * size + j) * size + i] = field_at(point, noise, tunnels, kind)
	return _surface(field, size, cell)


## The noise that shapes the rock's lumps.
static func lumps(seed_number: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_number
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	return noise


## How far point is outside the rock, about, in metres. Negative inside.
static func field_at(point: Vector3, noise: FastNoiseLite, tunnels: Array[PackedVector3Array], kind: Dictionary) -> float:
	var rock := _ball_at(point, noise, kind)
	if rock > WALL + 2.0 * BLEND:
		return rock
	var tunnel_radius: float = kind.tunnel_radius
	var distances: Array[float] = []
	for points in tunnels:
		var nearest := _nearest_on_line(point, points)
		var distance := point.distance_to(nearest)
		distances.append(distance)
		# The sleeve, only where the tunnel runs deep enough inside the ball, and not at its mouths.
		var depth := -_ball_at(nearest, noise, kind) - tunnel_radius
		var sleeve := distance - tunnel_radius - WALL + maxf(0.0, -depth) * 2.0
		rock = -_smooth_max(-rock, -sleeve, BLEND)
	for distance in distances:
		rock = _smooth_max(rock, tunnel_radius - distance, BLEND)
	return rock


## How far point is outside the lumpy ball, about, in metres, without the tunnels.
static func _ball_at(point: Vector3, noise: FastNoiseLite, kind: Dictionary) -> float:
	var squashed: Vector3 = point * kind.squash
	return squashed.length() - kind.radius + noise.get_noise_3dv(point) * LUMPS


## The points along each of a kind's tunnels.
static func paths(kind: Dictionary, count: int) -> Array[PackedVector3Array]:
	var all: Array[PackedVector3Array] = []
	for tunnel: Array in kind.tunnels:
		all.append(path(tunnel, count))
	return all


## count + 1 points along a tunnel's curve, from its first point to its last.
static func path(tunnel: Array, count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for n in count + 1:
		var t := float(n) / count
		var steps: Array = tunnel.duplicate()
		while steps.size() > 1:
			for m in steps.size() - 1:
				steps[m] = steps[m].lerp(steps[m + 1], t)
			steps.pop_back()
		points.append(steps[0])
	return points


## The point on a tunnel's curve nearest to point.
static func _nearest_on_line(point: Vector3, points: PackedVector3Array) -> Vector3:
	var best := points[0]
	for n in points.size() - 1:
		var a := points[n]
		var along := points[n + 1] - a
		var t := clampf((point - a).dot(along) / along.length_squared(), 0.0, 1.0)
		var on := a + along * t
		if point.distance_squared_to(on) < point.distance_squared_to(best):
			best = on
	return best


## The larger of a and b, with a rounded join of width k instead of a sharp edge.
static func _smooth_max(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 - 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


## How badly the quad a, b, c, d folds when split along a to c: the most that either triangle faces away from its
## corners' normals. Above 0, a triangle shows its back.
static func _fold(points: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int, d: int) -> float:
	var worst := -INF
	for triangle in [[a, b, c], [a, c, d]]:
		var p0 := points[triangle[0]]
		# Godot's front is clockwise, so this cross product points out of the front.
		var front := (points[triangle[2]] - p0).cross(points[triangle[1]] - p0).normalized()
		var outward := (normals[triangle[0]] + normals[triangle[1]] + normals[triangle[2]]).normalized()
		worst = maxf(worst, -front.dot(outward))
	return worst


## The surface where the field crosses zero, as mesh arrays.
static func _surface(field: PackedFloat32Array, size: int, cell: float) -> Array:
	var cells := size - 1
	var index_of := PackedInt32Array()
	index_of.resize(cells * cells * cells)
	index_of.fill(-1)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corner_steps: Array[Vector3i] = []
	for n in 8:
		corner_steps.append(Vector3i(n & 1, (n >> 1) & 1, (n >> 2) & 1))
	# One point in each cube that the surface passes through: the middle of the places where it crosses the edges.
	for k in cells:
		for j in cells:
			for i in cells:
				var values: Array[float] = []
				var inside := 0
				for step in corner_steps:
					var value := field[((k + step.z) * size + j + step.y) * size + i + step.x]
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
				index_of[(k * cells + j) * cells + i] = points.size()
				points.append((Vector3(i, j, k) + sum / crossings) * cell - Vector3.ONE * (cells * cell / 2.0))
				normals.append(gradient.normalized())
	# Each edge that the surface crosses joins the points of the four cubes around it.
	var indices := PackedInt32Array()
	for k in range(1, cells):
		for j in range(1, cells):
			for i in range(1, cells):
				var here := field[(k * size + j) * size + i]
				for axis in 3:
					var step := Vector3i.ZERO
					step[axis] = 1
					var there := field[((k + step.z) * size + j + step.y) * size + i + step.x]
					if (here < 0.0) == (there < 0.0):
						continue
					var u := Vector3i.ZERO
					var v := Vector3i.ZERO
					u[(axis + 1) % 3] = 1
					v[(axis + 2) % 3] = 1
					var base := Vector3i(i, j, k)
					var quad: Array[int] = []
					for c: Vector3i in [base - u - v, base - v, base, base - u]:
						quad.append(index_of[(c.z * cells + c.y) * cells + c.x])
					if quad.has(-1):
						continue
					# The corners go round the edge anticlockwise, seen from its far end. Godot draws the side where
					# they go clockwise, so the front must face the end of the edge that is outside the rock. The
					# grid decides this, not the normals, which can point the wrong way at a tunnel's sharp rim.
					if here < 0.0:
						quad.reverse()
					# Split the quad along the diagonal that folds it less, so that neither triangle turns its back.
					if _fold(points, normals, quad[0], quad[1], quad[2], quad[3]) \
							> _fold(points, normals, quad[1], quad[2], quad[3], quad[0]):
						quad = [quad[1], quad[2], quad[3], quad[0]]
					indices.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
