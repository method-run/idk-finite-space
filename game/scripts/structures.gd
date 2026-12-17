class_name Structures
extends Node
## Solid structures in a level: asteroids now, and temples and stations later. Ships and drones slide along them,
## and bolts stop on them.
##
## The shapes live in their own physics space, which only this class uses. The game still moves everything itself:
## it asks this space only where a move meets a wall. So the game runs the same without any views.
##
## drawing holds the pictures of the structures, in the curved view's materials. The world draws it in every view.

## The pictures of the structures. The world draws this in every view, with its copies in the neighbour noodles.
var drawing := Node3D.new()
## How many structures there are.
var count := 0
## Each solid's centre and the radius of a ball around it, as xyz and w. Tools use them to find structures.
var balls: Array[Vector4] = []

var _space := RID()
var _bodies: Array[RID] = []
var _shapes: Array[RID] = []
## A ball the size of the body that moves, for the sweeps. Its radius changes for each body.
var _ball := RID()


func _init() -> void:
	_space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_space, true)
	_ball = PhysicsServer3D.sphere_shape_create()
	add_child(drawing)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for body in _bodies:
		PhysicsServer3D.free_rid(body)
	for shape in _shapes:
		PhysicsServer3D.free_rid(shape)
	PhysicsServer3D.free_rid(_ball)
	PhysicsServer3D.free_rid(_space)


## Adds a structure: a mesh to draw, and the points of its solid hull, at a place.
func add(mesh: Mesh, hull: PackedVector3Array, place: Transform3D, material: Material) -> void:
	add_picture(mesh, material, place)
	add_solid(hull, place)


## Adds a picture to draw, with no solid shape. Many structures can share one picture: each picture is drawn in
## every view and every neighbour noodle, so fewer pictures draw much faster.
func add_picture(mesh: Mesh, material: Material, place := Transform3D.IDENTITY) -> void:
	var picture := MeshInstance3D.new()
	picture.mesh = mesh
	picture.material_override = material
	picture.transform = place
	drawing.add_child(picture)


## Adds a solid shape, with no picture: the points of its hull, at a place.
func add_solid(hull: PackedVector3Array, place: Transform3D) -> void:
	var shape := PhysicsServer3D.convex_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, hull)
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body, shape)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, place)
	PhysicsServer3D.body_set_space(body, _space)
	_shapes.append(shape)
	_bodies.append(body)
	var reach := 0.0
	for point in hull:
		reach = maxf(reach, point.length())
	balls.append(Vector4(place.origin.x, place.origin.y, place.origin.z, reach))
	count += 1


## How far along a line the first structure is, up to max_range. INF when the line meets none.
func first_hit(origin: Vector3, direction: Vector3, max_range: float) -> float:
	if count == 0:
		return INF
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * max_range)
	var hit := _state().intersect_ray(query)
	if hit.is_empty():
		return INF
	return origin.distance_to(hit["position"])


## Moves a body that went from before to its position now, so that it does not go into a structure. It stops at
## the structure, slides along it for the rest of the move, and loses the speed that took it into the structure.
## Returns true when the body touched a structure.
func hold_out(body: Body, before: Vector3) -> float:
	if count == 0 or not body.alive:
		return 0.0
	var touched := false
	var hardest := 0.0
	var start := before
	var move := Space.offset(before, body.position)
	# Two tries: up to the first wall, then along it. A corner can need the second.
	for i in 2:
		if move.length_squared() < 0.000001:
			break
		var safe := _sweep(start, move, body.radius)
		if safe >= 1.0:
			start += move
			move = Vector3.ZERO
			break
		touched = true
		start += move * safe
		var normal := _normal_at(start + move * minf(safe + 0.02, 1.0), body.radius, move)
		move = (move * (1.0 - safe)).slide(normal)
		hardest = maxf(hardest, _lose_speed_into(body, normal))
	start += move
	if touched:
		body.position = Space.wrap(start)
	return hardest


## True when a ball of this radius at point touches no structure.
func is_clear(point: Vector3, radius: float) -> bool:
	if count == 0:
		return true
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, point)
	return _state().intersect_shape(query, 1).is_empty()


## The share of the move, from 0 to 1, that a ball of this radius can make from start before it meets a structure.
func _sweep(start: Vector3, move: Vector3, radius: float) -> float:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = move
	var result := _state().cast_motion(query)
	return result[0]


## The way out of the structure that a ball of this radius touches near point. If it finds none, the way back.
func _normal_at(point: Vector3, radius: float, move: Vector3) -> Vector3:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, point)
	var info := _state().get_rest_info(query)
	if info.is_empty():
		return -move.normalized()
	# The way out faces against the move, whichever way the physics space gives it.
	var normal: Vector3 = info["normal"]
	return -normal if normal.dot(move) > 0.0 else normal


## Returns the speed the body lost: how fast it was going straight into the surface.
static func _lose_speed_into(body: Body, normal: Vector3) -> float:
	if not body is Ship:
		return 0.0
	var ship := body as Ship
	var into := -minf((ship.velocity + ship.fall).dot(normal), 0.0)
	ship.velocity -= normal * minf(ship.velocity.dot(normal), 0.0)
	ship.fall -= normal * minf(ship.fall.dot(normal), 0.0)
	return into


func _state() -> PhysicsDirectSpaceState3D:
	return PhysicsServer3D.space_get_direct_state(_space)
