class_name HueWalls
extends Node3D
## Walls of light across the long axis of a noodle, for testing how ships and bolts meet energy of a colour. Each
## wall covers half of the noodle's width, and leaves the other half open: a vertical wall covers half of z, from
## floor to ceiling, and a horizontal wall covers half of x. A wall works as an opaque ribbon of its colour (see
## Ribbons):
## - A ship's shield is held back by the share that the wall's colour blocks. A wall of the shield's colour stops
##   it, and the shield keeps the hull off it.
## - A ship's hull goes through, bogged down, and takes the share of damage that the shield does not block.
## - The wall blocks the share of a bolt that its colour blocks. The rest of the bolt goes on.

## A wall hurt a ship. No one counts as its shooter.
signal body_destroyed(shooter: Ship, body: Body)

## How finely a wall is cut into squares to draw it, in metres, so that it bends smoothly in the curved view.
const CELL := 4.0
## How bright the sheet is, against the bright rims along its open edges, and how opaque.
const FILL := 0.45
const FILL_OPACITY := 1.0
## How wide the bright rim along each open edge is, in metres.
const RIM := 1.6


class Wall:
	## Where the wall crosses the long axis.
	var y := 0.0
	var hue := 0.0
	## The short axis along which the wall covers only part of the noodle: 0 (x) for a horizontal wall, 2 (z) for a
	## vertical one. Along the other short axis, it covers the whole noodle.
	var across := 2
	## The middle of the part that it covers, and half its width, along that axis.
	var middle := 0.0
	var half_width := 0.0

	## True when the wall covers a point across the noodle.
	func covers(x: float, z: float) -> bool:
		var at := x if across == 0 else z
		return absf(Space.offset(Vector3(middle, 0.0, 0.0), Vector3(at, 0.0, 0.0)).x) < half_width


var walls: Array[Wall] = []
var drawing := MeshInstance3D.new()
var _touched := {}
var _time := 0.0
## Online, on a joiner: the walls still hold back and bog down ships, but they hurt none. The host's game decides
## the damage, and the joiner shows it from the host's pictures. See Machine.
var follows_host := false


func _init() -> void:
	drawing.material_override = Looks.wall()
	add_child(drawing)


## Adds a wall where the noodle's long axis is at y, of a hue. It covers the part of the noodle within half_width of
## middle along the short axis across, and all of the other short axis.
func add(y: float, hue: float, across: int, middle: float, half_width: float) -> void:
	var wall := Wall.new()
	wall.y = y
	wall.hue = hue
	wall.across = across
	wall.middle = middle
	wall.half_width = half_width
	walls.append(wall)
	_build()


## Holds back and hurts the ships that touch a wall.
func step(delta: float, ships: Array[Ship]) -> void:
	_time += delta
	for ship in ships:
		if not ship.alive:
			continue
		for wall in walls:
			var to_wall := _to_wall(wall, ship.position, ship.radius)
			if to_wall != Vector3.INF:
				_strike(ship, wall, to_wall, delta)


## Online: holds back a ship's saved state where it touches a wall, as the game holds back the ship, but hurts it
## not. See ShipState.step().
func hold_back(state: ShipState, delta: float) -> void:
	for wall in walls:
		var to_wall := _to_wall(wall, state.position, state.radius)
		if to_wall != Vector3.INF:
			var away := _away(to_wall)
			Ribbons.push_back(state, state.radius, to_wall, away, _held(state, wall, to_wall, away), delta)


## The way from a ball to a wall, when the ball touches it. Vector3.INF when it does not.
func _to_wall(wall: Wall, centre: Vector3, radius: float) -> Vector3:
	var to_wall := Space.offset(centre, Vector3(centre.x, wall.y, centre.z)).y
	if absf(to_wall) >= radius or not wall.covers(centre.x, centre.z):
		return Vector3.INF
	return Vector3(0.0, to_wall, 0.0)


static func _away(to_wall: Vector3) -> Vector3:
	return Vector3.DOWN if to_wall.y > 0.0 else Vector3.UP


static func _held(ship: Object, wall: Wall, to_wall: Vector3, away: Vector3) -> float:
	return Ribbons.hold(ship, to_wall if to_wall.length() > 0.001 else -away, wall.hue, 1.0)


func _strike(ship: Ship, wall: Wall, to_wall: Vector3, delta: float) -> void:
	var away := _away(to_wall)
	ship.note_threat(wall.hue)
	var held := _held(ship, wall, to_wall, away)
	var key := "%d:%d" % [ship.get_instance_id(), walls.find(wall)]
	var first_touch: bool = _time - _touched.get(key, -INF) > Ribbons.CRASH_AGAIN_AFTER
	_touched[key] = _time
	if Ribbons.push_back(ship, ship.radius, to_wall, away, held, delta):
		return
	if first_touch and not follows_host and ship.take_damage(Ribbons.CRASH_DAMAGE * (1.0 - held)):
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
		if not wall.covers(at.x, at.z):
			continue
		hit = {"distance": distance, "strand": wall, "hue": wall.hue, "brightness": 1.0}
	return hit


## Builds the walls' picture: a sheet of each wall's colour, and a bright rim along each of its two open edges.
func _build() -> void:
	var points := PackedVector3Array()
	var shades := PackedColorArray()
	var half := Space.size / 2.0
	for wall in walls:
		var colour := Energy.colour(wall.hue)
		var along := 2 - wall.across  # the other short axis, which the wall covers whole
		var from := wall.middle - wall.half_width
		var to := wall.middle + wall.half_width
		# Where the strips across the wall start and end: a rim at each open edge, and sheet between.
		var cuts: Array[float] = [from, from + RIM]
		var u := from + RIM + CELL
		while u < to - RIM - 0.001:
			cuts.append(u)
			u += CELL
		cuts.append_array([to - RIM, to])
		for i in cuts.size() - 1:
			var shade := colour if i == 0 or i == cuts.size() - 2 else Color(colour * FILL, FILL_OPACITY)
			var v := -half[along]
			while v < half[along] - 0.001:
				var next_v := minf(v + CELL, half[along])
				_add_quad(points, shades, _point(wall, cuts[i], v), _point(wall, cuts[i + 1], v), _point(wall, cuts[i], next_v), _point(wall, cuts[i + 1], next_v), shade)
				v = next_v
	var mesh := ArrayMesh.new()
	if not points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = shades
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	drawing.mesh = mesh


## A point of a wall: u along the axis that it covers part of, and v along the one that it covers whole.
static func _point(wall: Wall, u: float, v: float) -> Vector3:
	return Vector3(u, wall.y, v) if wall.across == 0 else Vector3(v, wall.y, u)


func _add_quad(points: PackedVector3Array, shades: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: Color) -> void:
	for point in [a, b, c, c, b, d]:
		points.append(point)
		shades.append(shade)
