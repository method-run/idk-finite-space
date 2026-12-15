class_name HueWalls
extends Node3D
## Walls of light across the long axis of a noodle, with round holes, for testing how ships and bolts meet energy
## of a colour. A wall works as an opaque ribbon of its colour (see Ribbons):
## - A ship's shield is held back by the share that the wall's colour blocks. A wall of the shield's colour stops
##   it, and the shield keeps the hull off it.
## - A ship's hull goes through, bogged down, and takes the share of damage that the shield does not block.
## - The wall blocks the share of a bolt that its colour blocks. The rest of the bolt goes on.

## A wall hurt a ship. No one counts as its shooter.
signal body_destroyed(shooter: Ship, body: Body)

## How big a hole is: wide enough for many ships side by side. Two holes this big fit in a wall of the
## Noodle, 80 m across, with 16 m of wall between them.
const HOLE_RADIUS := 20.0
## How finely a wall is cut into squares to draw it, in metres.
const CELL := 1.0
## How bright the sheet is, against the rims of its holes, and how opaque: it hides most of what is behind it.
const FILL := 0.45
const FILL_OPACITY := 0.9
## How wide the bright rim around a hole is, in metres, and how many pieces make its circle.
const RIM := 1.6
const RIM_SEGMENTS := 48


class Wall:
	## Where the wall crosses the long axis.
	var y := 0.0
	var hue := 0.0
	## The middle of each hole, across the noodle: x and z.
	var holes: Array[Vector2] = []

	## True when a point across the noodle is in a hole.
	func in_hole(x: float, z: float) -> bool:
		for hole in holes:
			if Space.offset(Vector3(hole.x, 0.0, hole.y), Vector3(x, 0.0, z)).length() < HOLE_RADIUS:
				return true
		return false


var walls: Array[Wall] = []
var drawing := MeshInstance3D.new()
var _touched := {}
var _time := 0.0


func _init() -> void:
	drawing.material_override = Looks.wall()
	add_child(drawing)


## Adds a wall where the noodle's long axis is at y, of a hue, with holes at points across the noodle.
func add(y: float, hue: float, holes: Array[Vector2]) -> void:
	var wall := Wall.new()
	wall.y = y
	wall.hue = hue
	wall.holes = holes
	walls.append(wall)
	_build()


## Holds back and hurts the ships that touch a wall.
func step(delta: float, ships: Array[Ship]) -> void:
	_time += delta
	for ship in ships:
		if not ship.alive:
			continue
		for wall in walls:
			var to_wall := Space.offset(ship.position, Vector3(ship.position.x, wall.y, ship.position.z)).y
			if absf(to_wall) >= ship.radius or wall.in_hole(ship.position.x, ship.position.z):
				continue
			_strike(ship, wall, Vector3(0.0, to_wall, 0.0), delta)


func _strike(ship: Ship, wall: Wall, to_wall: Vector3, delta: float) -> void:
	var away := Vector3.DOWN if to_wall.y > 0.0 else Vector3.UP
	ship.note_threat(wall.hue)
	var held := Ribbons.hold(ship, to_wall if to_wall.length() > 0.001 else -away, wall.hue, 1.0)
	var into := ship.velocity.dot(-away)
	var key := "%d:%d" % [ship.get_instance_id(), walls.find(wall)]
	var first_touch: bool = _time - _touched.get(key, -INF) > Ribbons.CRASH_AGAIN_AFTER
	_touched[key] = _time
	if held >= Ribbons.WALL:
		ship.position = Space.wrap(ship.position + away * (ship.radius - to_wall.length()))
		if into > 0.0:
			ship.velocity += away * into
		return
	if held > 0.0 and into > 0.0:
		ship.velocity += away * into * (1.0 - exp(-Ribbons.BOG * held * delta))
	if first_touch and ship.take_damage(Ribbons.CRASH_DAMAGE * (1.0 - held)):
		body_destroyed.emit(null, ship)


## Where a line first meets a wall, other than the walls in passed, within max_range: a dictionary with the
## distance, the wall, and its hue. Empty when it meets none.
func first_hit(origin: Vector3, direction: Vector3, max_range: float, passed: Array = []) -> Dictionary:
	var hit := {}
	if absf(direction.y) < 0.0001:
		return hit
	for wall in walls:
		if wall in passed:
			continue
		var gap := Space.offset(origin, Vector3(origin.x, wall.y, origin.z)).y
		var distance := gap / direction.y
		if distance < 0.0 or distance > max_range or (not hit.is_empty() and distance >= hit["distance"]):
			continue
		var at := Space.wrap(origin + direction * distance)
		if wall.in_hole(at.x, at.z):
			continue
		hit = {"distance": distance, "strand": wall, "hue": wall.hue, "brightness": 1.0}
	return hit


## Builds the walls' picture: a dim sheet of each wall's colour, and a bright round rim around each hole, so that
## the holes show. The rim covers the sheet's stepped edge.
func _build() -> void:
	var points := PackedVector3Array()
	var shades := PackedColorArray()
	var half := Space.size / 2.0
	for wall in walls:
		var colour := Energy.colour(wall.hue)
		var x := -half.x
		while x < half.x - 0.001:
			var z := -half.z
			while z < half.z - 0.001:
				var a := Vector3(x, wall.y, z)
				var b := Vector3(x + CELL, wall.y, z)
				var c := Vector3(x, wall.y, z + CELL)
				var d := Vector3(x + CELL, wall.y, z + CELL)
				# The squares stay back from the rim, so that their steps do not show over it. A ring of the
				# sheet's colour fills the gap.
				var open := false
				for corner: Vector3 in [a, b, c, d]:
					open = open or _near_hole(wall, corner, HOLE_RADIUS + RIM)
				if not open:
					_add_quad(points, shades, a, b, c, d, Color(colour * FILL, FILL_OPACITY))
				z += CELL
			x += CELL
		for hole in wall.holes:
			var centre := Vector3(hole.x, wall.y, hole.y)
			for i in RIM_SEGMENTS:
				var from := TAU * i / RIM_SEGMENTS
				var to := TAU * (i + 1) / RIM_SEGMENTS
				var inner_from := centre + HOLE_RADIUS * Vector3(cos(from), 0.0, sin(from))
				var inner_to := centre + HOLE_RADIUS * Vector3(cos(to), 0.0, sin(to))
				var outer_from := centre + (HOLE_RADIUS + RIM) * Vector3(cos(from), 0.0, sin(from))
				var outer_to := centre + (HOLE_RADIUS + RIM) * Vector3(cos(to), 0.0, sin(to))
				_add_quad(points, shades, inner_from, inner_to, outer_from, outer_to, colour)
				var apron := HOLE_RADIUS + RIM + CELL * 1.5
				var apron_from := centre + apron * Vector3(cos(from), 0.0, sin(from))
				var apron_to := centre + apron * Vector3(cos(to), 0.0, sin(to))
				_add_quad(points, shades, outer_from, outer_to, apron_from, apron_to, Color(colour * FILL, FILL_OPACITY))
	var mesh := ArrayMesh.new()
	if not points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = shades
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	drawing.mesh = mesh


## True when a point of a wall is within reach of the middle of one of its holes.
func _near_hole(wall: Wall, point: Vector3, reach: float) -> bool:
	for hole in wall.holes:
		if Space.offset(Vector3(hole.x, 0.0, hole.y), Vector3(point.x, 0.0, point.z)).length() < reach:
			return true
	return false


func _add_quad(points: PackedVector3Array, shades: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: Color) -> void:
	for point in [a, b, c, c, b, d]:
		points.append(point)
		shades.append(shade)
