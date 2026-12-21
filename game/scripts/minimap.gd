class_name Minimap
extends SubViewportContainer
## A small map of the whole noodle, seen from outside as a hoop, with a dot for each ship, and a panel for each
## hue wall. In a level inside rock, the map shows the rooms and tunnels instead, with the wormholes' mouths.
##
## The map shows one copy of the noodle only. When a ship crosses a wall, its dot jumps to the opposite wall,
## because that is where the ship comes back in. Along the noodle, the dot goes round the hoop.
## The map has its own world, so the bend and the copies of the main view do not touch it.
## A noodle_size with no long axis makes a map for inside rock, which is empty until show_cave().

## The radius of the hoop on the map, in map units.
const HOOP_RADIUS := 10.0
## The size of the map on screen, in pixels.
const SIZE := Vector2i(300, 210)
const RING_SEGMENTS := 96
## The angle between the squares that show the walls of the noodle.
const WALL_STEP := PI / 12.0
const GRID_COLOUR := Color(0.2, 1.0, 0.4, 0.6)
## The colour of the rooms and tunnels on the map. Many faces on top of each other add up to a brighter colour.
const CAVE_COLOUR := Color(0.35, 0.8, 1.0, 0.3)
## How big the rooms and tunnels are on the map: the radius of a ball round them, in map units.
const CAVE_RADIUS := 13.0

var _noodle_size := Vector3.ZERO
## Map units for each metre across the noodle. The map keeps the true shape of the noodle.
var _scale := 1.0
var _viewport := SubViewport.new()
var _dots := {}
var _camera := Camera3D.new()
## Inside rock: the middle of the rooms and tunnels. The map is centred on it.
var _cave_middle := Vector3.ZERO
var _has_cave := false


## Puts the map in a rect of the screen's layout. See Screens.place_sharp().
func place(rect: Rect2) -> void:
	Screens.place_sharp(self, _viewport, Rect2(Vector2.ZERO, rect.size))


func _init(noodle_size: Vector3) -> void:
	_noodle_size = noodle_size
	if noodle_size.y > 0.0:
		_scale = HOOP_RADIUS / (noodle_size.y / TAU)
	stretch = true
	custom_minimum_size = SIZE
	size = SIZE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_camera.fov = 40.0
	_viewport.add_child(_camera)
	if noodle_size.y > 0.0:
		_viewport.add_child(_hoop_lines())
		# Above and to one side, as in the outside view, so that the player's ship starts at the top.
		var eye := Vector3(0.6, -1.6, 1.9) * HOOP_RADIUS * 1.45
		_camera.transform = Transform3D(Basis.IDENTITY, eye).looking_at(Vector3.ZERO, Vector3.RIGHT)


## Draws the rooms and tunnels of a level inside rock, faint, so that the faces of the rooms add up and show
## brighter than the tunnels. Each wormhole's mouth is a dot in its pair's colour. The map is seen from above
## and to one side, with up on the map as up in the level.
func show_cave(interior: Interior) -> void:
	var faces := interior.cave_faces
	if faces.is_empty():
		return
	var bounds := AABB(faces[0], Vector3.ZERO)
	for point in faces:
		bounds = bounds.expand(point)
	_cave_middle = bounds.get_center()
	_scale = CAVE_RADIUS / (bounds.size.length() / 2.0)
	var mapped := PackedVector3Array()
	for point in faces:
		mapped.append(map_point(point))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = mapped
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.no_depth_test = true
	look.albedo_color = CAVE_COLOUR
	var cave := MeshInstance3D.new()
	cave.mesh = mesh
	cave.material_override = look
	_viewport.add_child(cave)
	for mouth in interior.mouths:
		var dot := _dot(Interior.PAIR_COLOURS.get(mouth.pair, Color.WHITE), 0.35)
		dot.position = map_point(mouth.place.origin)
	var eye := Vector3(0.9, 1.3, 1.7).normalized() * CAVE_RADIUS * 2.1
	_camera.transform = Transform3D(Basis.IDENTITY, eye).looking_at(Vector3.ZERO, Vector3.UP)
	_has_cave = true


## True once the map shows the rooms and tunnels of a level inside rock.
func has_cave() -> bool:
	return _has_cave


## Puts the dot of each ship in its place. Players' dots are bigger. A ship that is destroyed has no dot.
func show_ships(ships: Array[Ship], players: Array[Ship]) -> void:
	for ship in ships:
		var dot: MeshInstance3D = _dots.get(ship)
		if dot == null:
			dot = _dot(ship.colour, 0.55 if ship in players else 0.4)
			_dots[ship] = dot
		dot.visible = ship.alive
		dot.position = map_point(ship.position)
		(dot.material_override as StandardMaterial3D).albedo_color = ship.colour.lightened(0.2)


## Draws the hue walls on the map: each as a flat panel of its colour, across the hoop where it is.
func show_walls(walls: Array[HueWalls.Wall]) -> void:
	for wall in walls:
		var along := 2 - wall.across
		var half := _noodle_size[along] / 2.0
		var corners: Array[Vector3] = []
		for u in [wall.middle - wall.half_width, wall.middle + wall.half_width]:
			for v in [-half, half]:
				corners.append(map_point(HueWalls._point(wall, u, v)))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([corners[0], corners[1], corners[2], corners[2], corners[1], corners[3]])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(Energy.colour(wall.hue), 0.75)
		var panel := MeshInstance3D.new()
		panel.mesh = mesh
		panel.material_override = look
		_viewport.add_child(panel)


## Takes away the dot of a ship that has left the game.
func forget(ship: Ship) -> void:
	var dot: MeshInstance3D = _dots.get(ship)
	if dot != null:
		dot.queue_free()
		_dots.erase(ship)


## Where a point of the noodle is on the map. The point must be inside the noodle: see Space.wrap().
## Inside rock, the map is the level made small.
func map_point(point: Vector3) -> Vector3:
	if _noodle_size.y <= 0.0:
		return (point - _cave_middle) * _scale
	var angle := point.y / _noodle_size.y * TAU
	var from_centre := HOOP_RADIUS + point.x * _scale
	return Vector3(from_centre * cos(angle), from_centre * sin(angle), point.z * _scale)


func _dot(colour: Color, radius: float) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = colour.lightened(0.2)
	look.no_depth_test = true  # a dot shows through the lines of the hoop
	look.render_priority = 1
	var dot := MeshInstance3D.new()
	dot.mesh = ball
	dot.material_override = look
	_viewport.add_child(dot)
	return dot


## The outline of the noodle: a circle along each of its four edges, and a square across it every few degrees.
func _hoop_lines() -> MeshInstance3D:
	var half := _noodle_size / 2.0
	var corners := [
		Vector2(-half.x, -half.z), Vector2(half.x, -half.z),
		Vector2(half.x, half.z), Vector2(-half.x, half.z)]
	var lines := PackedVector3Array()
	for corner: Vector2 in corners:
		for i in RING_SEGMENTS:
			var from_y := float(i) / RING_SEGMENTS * _noodle_size.y
			var to_y := float(i + 1) / RING_SEGMENTS * _noodle_size.y
			lines.append(map_point(Vector3(corner.x, from_y, corner.y)))
			lines.append(map_point(Vector3(corner.x, to_y, corner.y)))
	var angle := 0.0
	while angle < TAU - 0.001:
		var y := angle / TAU * _noodle_size.y
		for i in corners.size():
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % corners.size()]
			lines.append(map_point(Vector3(a.x, y, a.y)))
			lines.append(map_point(Vector3(b.x, y, b.y)))
		angle += WALL_STEP

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = GRID_COLOUR
	var hoop := MeshInstance3D.new()
	hoop.mesh = mesh
	hoop.material_override = look
	return hoop
