class_name BallWall
extends RefCounted
## The wall of a ball level: lines in the grid's shimmer, on a black wall. The lines follow a tetrahedron, as on the
## Trionda ball. Each of its 6 edges is a seam, a band of lines that bends into an S, so the 4 panels twist one way.
## The wall looks the same after 12 turns, but not in a mirror. See docs/prototypes/sphere-wall.html.

## How far each seam bends into its S.
const TWIST := 0.24
## How many lines are in a seam.
const LINES := 9
## The space between the lines of a seam at its widest, in radians.
const SPACING := 0.22
## How many pieces each line is made of. More pieces bend more smoothly.
const PIECES := 64
## How bright the lines are, as the grid's strength.
const STRENGTH := 0.5
## The tetrahedron's corners.
const CORNERS := [Vector3(1, 1, 1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1)]


## The lines of the wall, on a ball of this radius around the centre.
static func mesh(radius: float) -> ArrayMesh:
	var lines := PackedVector3Array()
	for i in CORNERS.size():
		for j in range(i + 1, CORNERS.size()):
			_add_seam(lines, CORNERS[i].normalized(), CORNERS[j].normalized(), radius)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	var wall := ArrayMesh.new()
	wall.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return wall


## A seam from corner a to corner b. The S looks the same after a half turn about the edge's middle, so the ball keeps
## its turns, but its mirror image bends the other way.
static func _add_seam(lines: PackedVector3Array, a: Vector3, b: Vector3, radius: float) -> void:
	var across := a.cross(b).normalized()
	var angle := a.angle_to(b)
	for line in LINES:
		var off := (line - (LINES - 1) / 2.0) * SPACING
		var previous := Vector3.ZERO
		for i in PIECES + 1:
			var t := float(i) / PIECES
			var along := (a * sin((1.0 - t) * angle) + b * sin(t * angle)) / sin(angle)
			var bend := TWIST * 0.45 * sin(TAU * t) * angle + off * sin(PI * t)
			var point := (along + across * bend).normalized() * radius
			if i > 0:
				lines.append_array([previous, point])
			previous = point
