class_name WellView
extends TopDownView
## The one view of the Gravity well, which every player shares: the whole disc, from straight above, with a little room
## past its wall. See GravityWell.
##
## The black hole's 3D picture traces bent light from a camera with perspective, so it does not work from straight
## above. This view draws the hole flat, with the same sizes and colours: the black shadow, 2.6 times as wide as the
## black sphere, a thin bright ring of light at its edge, and the accretion disk around it. The disk is as bright as it
## burns. See well_hole.gdshader.
##
## The wall at the disc's edge is a bright line in the shimmer of the 3D ball's wall. The floor's grid and specks stop
## at the wall, and past it the view is black.
##
## When a ship goes through the wormhole, a ring in its colour closes into the hole, and another opens where it comes
## out. Its image shrinks into the hole too, as in 3D, but from above it is small. While a player's ship is past the
## point of no return, a ring in their colour shows where they will come out. Each player's aim dot follows the bend of
## their shot around the hole, and stops where the shot ends.

## How far below the plane the hole and the wall's glow are, in metres: under the ships, their ribbons, and shots.
const GLOW_DEPTH := 0.3
## How far the wall's glow reaches inside the disc and outside it, in metres.
const WALL_GLOW_IN := 8.0
const WALL_GLOW_OUT := 4.0
## The specks under the disc: about as many for each square metre as under the Arena.
const DISC_SPECKS := 150
## How long the rings of a pass through the wormhole show, in seconds. The ring at the hole closes from the shadow's
## edge. The ring where the ship comes out opens from EXIT_FROM to EXIT_TO metres.
const PASS_TIME := 0.8
const EXIT_FROM := 2.0
const EXIT_TO := 9.0
## The radius of the ring where a player past the point of no return will come out, in metres.
const PREVIEW_RADIUS := 4.0
## The aim dot follows the shot's path in steps. Each step turns the path by at most AIM_TURN radians, and is from
## AIM_STEP_LEAST to AIM_STEP_MOST metres long.
const AIM_TURN := 0.05
const AIM_STEP_LEAST := 0.5
const AIM_STEP_MOST := 10.0
## The order in which see-through things draw: the floor first, then the hole, then the rest, at 0. So the hole hides
## the floor under it, and ribbons and shots show over the hole.
const FLOOR_ORDER := -2
const HOLE_ORDER := -1


## The rings of the passes through the wormhole, and where players past the point of no return will come out.
class PassRings:
	extends Control

	## Each ring: where its middle shows, its radius and width, in pixels, and its colour.
	var rings := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for ring in rings:
			draw_arc(ring[0], ring[1], 0.0, TAU, 48, ring[3], ring[2], true)


## The bodies that shots can hit, for the aim dots.
var _bodies: Array[Body]
var _rings := PassRings.new()
## The ships that went through the wormhole lately: where each came out, its colour, and the seconds since.
var _passes := []


func _init(game: Game) -> void:
	super(game.ribbons.drawing)
	_bodies = game.bodies
	game.passing_wormhole.connect(_on_passing_wormhole)
	_marks.add_child(_rings)
	_marks.move_child(_rings, 0)


## Moves the marks as TopDownView does. Then each player's aim dot moves to where their bent shot ends, and the rings
## of the passes through the wormhole close, open, and fade.
func update(players: Array[Ship], reach_of: Callable, delta: float) -> void:
	super(players, reach_of, delta)
	for ship in players:
		if _dots.has(ship) and ship.alive:
			_dots[ship].position = on_view(shot_end(ship, _bodies))
	_show_rings(players, delta)


## Where a ship's shot ends, as a bolt flies: it follows the bend around the hole, and stops on the first body that it
## hits, at the wall, or in the black sphere, up to the ship's shot range. See Bolts.
static func shot_end(ship: Ship, bodies: Array[Body]) -> Vector3:
	var at := ship.position
	var way := TopDown.flat(ship.forward()).normalized()
	var left := ship.shot_range
	while left > 0.0:
		var step := minf(clampf(AIM_TURN / maxf(Bolts.bend_at(at), 0.0001), AIM_STEP_LEAST, AIM_STEP_MOST), left)
		way = Bolts.bent(at, way, step)
		var hit := Space.first_hit_near_line(at, way, step, bodies, ship)
		var stop := minf(hit.distance, minf(_crossing(at, way, Space.ball_radius, false), _crossing(at, way, Space.hole_radius, true)))
		if stop < step:
			return at + way * stop
		at += way * step
		left -= step
	return at


## How far along a way from a point it crosses the circle of this radius around the hole: going in, or going out.
## INF when it does not.
static func _crossing(from: Vector3, way: Vector3, radius: float, going_in: bool) -> float:
	var along := from.dot(way)
	var gap := along * along - from.length_squared() + radius * radius
	if gap < 0.0:
		return INF
	var distance := -along - sqrt(gap) if going_in else -along + sqrt(gap)
	return distance if distance >= 0.0 else INF


## A ship goes through the wormhole. The wormhole puts it where it comes out in this same step. See Wormhole.
func _on_passing_wormhole(ship: Ship) -> void:
	_passes.append([Wormhole.exit_of(ship), ship.colour, 0.0])


func _show_rings(players: Array[Ship], delta: float) -> void:
	var metre := on_view(Vector3.RIGHT).x - on_view(Vector3.ZERO).x
	var shadow := BlackHole.RADIUS * BlackHole.DISK_INNER
	_rings.rings.clear()
	for pass_ring in _passes:
		pass_ring[2] += delta
		var age: float = pass_ring[2] / PASS_TIME
		var colour := Color(pass_ring[1], 1.0 - age)
		_rings.rings.append([on_view(Vector3.ZERO), shadow * (1.0 - sqrt(age)) * metre, 3.0, colour])
		_rings.rings.append([on_view(pass_ring[0]), lerpf(EXIT_FROM, EXIT_TO, sqrt(age)) * metre, 3.0, colour])
	_passes = _passes.filter(func(pass_ring: Array) -> bool: return pass_ring[2] < PASS_TIME)
	for ship in players:
		var distance := ship.position.length()
		var shows := BlackHole.past_no_return(distance, ship.acceleration) if ship.alive else 0.0
		if shows <= 0.0 or distance < 0.001:
			continue
		# As in 3D: where the ship would come out if it fell straight in from here, on the hole's far side.
		var exit := -ship.position / distance * maxf(Space.ball_radius - Wormhole.EXIT_INSIDE, 0.0)
		_rings.rings.append([on_view(exit), PREVIEW_RADIUS * metre, 2.0, Color(ship.colour, shows)])
	_rings.queue_redraw()


func _shown_size() -> Vector2:
	return Vector2.ONE * GravityWell.shown_width()


## The floor under the disc: a faint grid and specks, which stop at the wall. Then the wall's line, and the hole.
func _add_floor() -> void:
	var radius := Space.ball_radius
	var lines := PackedVector3Array()
	var across := -floorf((radius - 0.01) / GRID_SPACING) * GRID_SPACING
	while across < radius:
		var half := sqrt(radius * radius - across * across)
		lines.append_array([Vector3(across, -FLOOR_DEPTH, -half), Vector3(across, -FLOOR_DEPTH, half)])
		lines.append_array([Vector3(-half, -FLOOR_DEPTH, across), Vector3(half, -FLOOR_DEPTH, across)])
		across += GRID_SPACING
	var colours := PackedColorArray()
	colours.resize(lines.size())
	colours.fill(GRID_COLOUR)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	arrays[Mesh.ARRAY_COLOR] = colours
	var grid := ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	_add_mesh(grid, _floor_material())

	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.3
	var specks := MultiMesh.new()
	specks.transform_format = MultiMesh.TRANSFORM_3D
	specks.use_colors = true
	specks.mesh = speck
	specks.instance_count = DISC_SPECKS
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in DISC_SPECKS:
		var at := GravityWell.random_point(random, 0.0, radius - 1.0)
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3.DOWN * SPECK_DEPTH))
		specks.set_instance_color(i, Color(0.6, 0.65, 0.75, random.randf_range(0.2, 0.7)))
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	dust.material_override = _floor_material()
	dust.layers = Images.layer_of(VIEWER)
	add_child(dust)

	var wall := ShaderMaterial.new()
	wall.shader = preload("res://shaders/well_wall.gdshader")
	wall.set_shader_parameter("wall_radius", radius)
	wall.render_priority = HOLE_ORDER
	_add_mesh(_ring_mesh(radius - WALL_GLOW_IN, radius + WALL_GLOW_OUT), wall)

	var hole := ShaderMaterial.new()
	hole.shader = preload("res://shaders/well_hole.gdshader")
	hole.set_shader_parameter("radius", BlackHole.RADIUS)
	hole.set_shader_parameter("shadow", BlackHole.DISK_INNER)
	hole.set_shader_parameter("inner", BlackHole.DISK_INNER)
	hole.set_shader_parameter("outer", BlackHole.PLANAR_DISK_OUTER)
	hole.render_priority = HOLE_ORDER
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * BlackHole.RADIUS * (BlackHole.PLANAR_DISK_OUTER + 0.5) * 2.0
	_add_mesh(plane, hole)


func _floor_material() -> StandardMaterial3D:
	var material := _flat_material()
	material.render_priority = FLOOR_ORDER
	return material


## A flat ring on the plane, from one radius to another, GLOW_DEPTH under it.
static func _ring_mesh(from: float, to: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var pieces := 256
	for i in pieces + 1:
		var angle := TAU * i / pieces
		var way := Vector3(cos(angle), 0.0, sin(angle))
		points.append_array([way * from + Vector3.DOWN * GLOW_DEPTH, way * to + Vector3.DOWN * GLOW_DEPTH])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh


## Adds a mesh that only this view draws. A PlaneMesh lies GLOW_DEPTH under the plane.
func _add_mesh(mesh: Mesh, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.layers = Images.layer_of(VIEWER)
	if mesh is PlaneMesh:
		instance.position = Vector3.DOWN * GLOW_DEPTH
	add_child(instance)
