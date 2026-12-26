class_name Structures
extends Node
## Solid structures in a level: asteroids now, and temples and stations later. Ships and drones slide along them,
## and bolts stop on them.
##
## The shapes live in their own physics space, which only this class uses. The game still moves everything itself:
## it asks this space only where a move meets a wall. So the game runs the same without any views.
##
## drawing holds the pictures of the structures, in the curved view's materials. The world draws it in every view.
##
## A structure can sit across a looping edge of a noodle. Its solid then also has a copy on the far side of each edge
## that it comes near, so that a ball near that edge meets it there too. A ray that reaches an edge goes on from the
## far side. The pictures need no copies: the world already draws each view's neighbour noodles.
##
## Some structures move, such as the station that orbits the black hole. Each has its own picture in movers, so that
## the views can follow it. Before the bodies move, push_out() moves bodies out of the way of the structures.

## The pictures of the structures. The world draws this in every view, with its copies in the neighbour noodles.
var drawing := Node3D.new()
## How many structures there are.
var count := 0
## Each solid's centre and the radius of a ball around it, as xyz and w. Tools use them to find structures.
var balls: Array[Vector4] = []
## The pictures of the structures that move, one for each. The world draws each of them in every view.
var movers: Array[Node3D] = []

var _space := RID()
var _bodies: Array[RID] = []
var _shapes: Array[RID] = []
## A ball the size of the body that moves, for the sweeps. Its radius changes for each body.
var _ball := RID()
## The body and the velocity of each structure that moves, in the same order as movers.
var _mover_bodies: Array[RID] = []
var _mover_velocities: Array[Vector3] = []
## The radius of a ball around each structure that moves. Nothing new starts inside it.
var _mover_reaches: Array[float] = []
## True when a structure that does not move is made of faces. See add_faces().
var _has_faces := false
## A solid this near a looping edge also has a copy on the far side. It must cover the largest body's radius and the
## longest move in one step, so that a ball query near the edge meets the copy.
const EDGE_REACH := 12.0
## A ray goes on across at most this many edges. A shot's range crosses a thin noodle's edges a few times.
const MOST_EDGES := 16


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


## Adds a structure that does not move, made of a mesh's own faces: the picture and the solid. Unlike a hull, it can
## be hollow, with rooms and tunnels inside. Its faces are solid from both sides.
func add_faces(mesh: Mesh, material: Material) -> void:
	add_picture(mesh, material)
	_add_solid_faces(mesh.get_faces(), mesh.get_aabb())


## Adds a solid made of faces, with no picture. Its faces are solid from both sides.
func add_solid_faces(faces: PackedVector3Array) -> void:
	var bounds := AABB(faces[0], Vector3.ZERO)
	for point in faces:
		bounds = bounds.expand(point)
	_add_solid_faces(faces, bounds)


func _add_solid_faces(faces: PackedVector3Array, bounds: AABB) -> void:
	var shape := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, {"faces": faces, "backface_collision": true})
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body, shape)
	PhysicsServer3D.body_set_space(body, _space)
	_shapes.append(shape)
	_bodies.append(body)
	_has_faces = true
	var middle := bounds.get_center()
	_add_copies(shape, Transform3D.IDENTITY, middle, bounds.size.length() / 2.0)
	balls.append(Vector4(middle.x, middle.y, middle.z, bounds.size.length() / 2.0))
	count += 1


## True when a point is inside solid rock that is made of faces. A hull is solid all through, so is_clear() finds a
## point inside one, but faces are only a skin. So this counts the faces that a ray from the point crosses on its
## way out: an odd number means the point is inside. The rock must be closed all round, as an interior's is: the
## Mine's rock is a box, and the Pretzel's walls have a box of faces round them. See Pretzel.closing_box().
func is_inside_faces(point: Vector3) -> bool:
	if count == 0:
		return false
	var way := Vector3(0.36, 0.48, 0.8)
	var from := point
	var crossings := 0
	for i in 64:
		var query := PhysicsRayQueryParameters3D.create(from, point + way * 4000.0)
		query.hit_back_faces = true
		var hit := _state().intersect_ray(query)
		if hit.is_empty():
			break
		crossings += 1
		from = (hit["position"] as Vector3) + way * 0.01
	return crossings % 2 == 1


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
	_add_copies(shape, place, place.origin, reach)
	balls.append(Vector4(place.origin.x, place.origin.y, place.origin.z, reach))
	count += 1


## Adds a structure that moves: a mesh to draw, with a solid shape made from the mesh's own faces. The faces can
## have holes and tunnels, which a hull cannot. Without a material, it draws with the mesh's own materials.
## Returns its number, for move().
func add_mover(mesh: Mesh, material: Material = null) -> int:
	var node := Node3D.new()
	var picture := MeshInstance3D.new()
	picture.mesh = mesh
	picture.material_override = material
	node.add_child(picture)
	add_child(node)
	movers.append(node)
	var shape := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, {"faces": mesh.get_faces(), "backface_collision": true})
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body, shape)
	PhysicsServer3D.body_set_space(body, _space)
	_shapes.append(shape)
	_bodies.append(body)
	_mover_bodies.append(body)
	_mover_velocities.append(Vector3.ZERO)
	_mover_reaches.append(mesh.get_aabb().size.length() / 2.0)
	count += 1
	return movers.size() - 1


## How fast the structure that moves with this number goes.
func mover_velocity(number: int) -> Vector3:
	return _mover_velocities[number]


## Puts the structure that moves with this number at a place, going at this velocity.
func move(number: int, place: Transform3D, velocity: Vector3) -> void:
	movers[number].transform = place
	_mover_velocities[number] = velocity
	PhysicsServer3D.body_set_state(_mover_bodies[number], PhysicsServer3D.BODY_STATE_TRANSFORM, place)


## Moves a body out of any structure that moved into it, and gives it at least the structure's speed away from
## that structure. Call it before the body moves. A structure that moves is slow, so this does no damage.
## It also moves a body out of rock made of faces: in a hollow, such as the top of a dome, the faces all lean in,
## and a body that slides into it can be pushed a little into them each step.
## In a top-down level, it also moves a body out of a rock on the plane. A ship that slides along a rock's upright side
## can end a step a hair inside it. A sweep that starts inside a solid does not meet that solid, so the ship would then
## go on through the rock. See Asteroids.place_on_plane().
## The body is a Body or a ShipState.
func push_out(body: Object) -> void:
	if (movers.is_empty() and not _has_faces and not Space.planar) or not body.alive:
		return
	for i in 2:
		var info := _rest_info(body.position, body.radius)
		if info.is_empty():
			return
		var away: Vector3 = body.position - info["point"]
		var distance := away.length()
		if distance >= body.radius:
			return
		var normal: Vector3 = away / distance if distance > 0.001 else info["normal"]
		body.position += normal * (body.radius - distance + 0.01)
		if body is Ship or body is ShipState:
			var ship = body
			var closing: float = (ship.velocity - _velocity_of(info["rid"])).dot(normal)
			if closing < 0.0:
				ship.velocity -= normal * closing


## How far along a line the first structure is, up to max_range. INF when the line meets none. A line that reaches a
## looping edge goes on from the far side.
func first_hit(origin: Vector3, direction: Vector3, max_range: float) -> float:
	if count == 0:
		return INF
	return _ray(origin, direction, max_range)


## The way out of the surface that hold_out() last pushed a body out of hardest. Zero when it touched none.
var last_normal := Vector3.ZERO


## Moves a body that went from before to its position now, so that it does not go into a structure. It stops at
## the structure, slides along it for the rest of the move, and loses the speed that took it into the structure.
## Returns how fast the body went straight into the structure, or 0 when it touched none.
## body is a Body, or a ShipState that a machine steps by itself.
func hold_out(body: Object, before: Vector3) -> float:
	last_normal = Vector3.ZERO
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
		var info := _rest_info(start + move * minf(safe + 0.02, 1.0), body.radius)
		var normal := _normal_from(info, move)
		move = (move * (1.0 - safe)).slide(normal)
		var into := _lose_speed_into(body, normal, _velocity_of(info.get("rid", RID())))
		if into >= hardest:
			hardest = into
			last_normal = normal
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
	if not _state().intersect_shape(query, 1).is_empty():
		return false
	# A solid made of faces is hollow to the physics space, so a point deep inside a structure that moves is
	# checked by its distance.
	for i in movers.size():
		if point.distance_to(movers[i].position) < _mover_reaches[i] + radius:
			return false
	return true


## True when a ball of this radius goes from a to b without meeting a structure, near enough. It checks five lines:
## one down the middle, and four at the ball's edge. A sweep of the ball itself is exact, but many times slower.
func is_open_between(a: Vector3, b: Vector3, radius: float) -> bool:
	if count == 0:
		return true
	var along := b - a
	if along.length() < 0.001:
		return is_clear(a, radius)
	var side := along.cross(Vector3.UP if absf(along.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * radius
	var other := along.cross(side).normalized() * radius
	for offset in [Vector3.ZERO, side, -side, other, -other]:
		if _ray(a + offset, along.normalized(), along.length()) < INF:
			return false
	return true


## Adds copies of a solid's shape on the far side of each looping edge that the solid comes within EDGE_REACH of,
## and of each corner where two or three such edges meet. middle and reach give a ball around the solid.
func _add_copies(shape: RID, place: Transform3D, middle: Vector3, reach: float) -> void:
	var shifts: Array[Vector3] = [Vector3.ZERO]
	for axis in 3:
		if not Space.loops(axis) or absf(middle[axis]) + reach + EDGE_REACH < Space.size[axis] / 2.0:
			continue
		var shift := Vector3.ZERO
		shift[axis] = -signf(middle[axis]) * Space.size[axis] if middle[axis] != 0.0 else Space.size[axis]
		for i in shifts.size():
			shifts.append(shifts[i] + shift)
	for shift in shifts.slice(1):
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(body, shape)
		PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, place.translated(shift))
		PhysicsServer3D.body_set_space(body, _space)
		_bodies.append(body)


## How far along a ray the first structure is, up to length, or INF. The ray starts from origin in the noodle. When
## it reaches a looping edge, it goes on from the far side, so that it meets a structure there, or its copy.
func _ray(origin: Vector3, direction: Vector3, length: float) -> float:
	var from := Space.wrap(origin)
	var travelled := 0.0
	for i in MOST_EDGES:
		var piece := minf(length - travelled, _to_edge(from, direction))
		var hit := _state().intersect_ray(PhysicsRayQueryParameters3D.create(from, from + direction * piece))
		if not hit.is_empty():
			return travelled + from.distance_to(hit["position"])
		travelled += piece
		if travelled >= length:
			return INF
		# A small step past the edge, so that the next piece starts on the far side.
		from = Space.wrap(from + direction * (piece + 0.001))
		travelled += 0.001
	return INF


## How far a ray from a point in the noodle goes before it reaches a looping edge. INF when no axis loops.
static func _to_edge(from: Vector3, direction: Vector3) -> float:
	var nearest := INF
	for axis in 3:
		if not Space.loops(axis) or absf(direction[axis]) < 0.000001:
			continue
		var edge := signf(direction[axis]) * Space.size[axis] / 2.0
		nearest = minf(nearest, (edge - from[axis]) / direction[axis])
	return maxf(nearest, 0.0)


## The share of the move, from 0 to 1, that a ball of this radius can make from start before it meets a structure.
func _sweep(start: Vector3, move: Vector3, radius: float) -> float:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = move
	var result := _state().cast_motion(query)
	return result[0]


## What the physics space knows about the structure that a ball of this radius touches at point.
func _rest_info(point: Vector3, radius: float) -> Dictionary:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, point)
	return _state().get_rest_info(query)


## The way out of the structure that _rest_info() found, from a move that met it. If it found none, the way back.
func _normal_from(info: Dictionary, move: Vector3) -> Vector3:
	if info.is_empty():
		return -move.normalized()
	# The way out faces against the move, whichever way the physics space gives it.
	var normal: Vector3 = info["normal"]
	return -normal if normal.dot(move) > 0.0 else normal


## The velocity of the structure with this physics body. Zero for one that does not move.
func _velocity_of(body: RID) -> Vector3:
	var i := _mover_bodies.find(body)
	return _mover_velocities[i] if i >= 0 else Vector3.ZERO


## Returns the speed the body lost: how fast it was going straight into the surface, against the structure's own
## velocity. The body is a Ship or a ShipState.
static func _lose_speed_into(body: Object, normal: Vector3, structure_velocity := Vector3.ZERO) -> float:
	if not (body is Ship or body is ShipState):
		return 0.0
	var ship = body
	var into := -minf((ship.velocity + ship.fall - structure_velocity).dot(normal), 0.0)
	ship.velocity -= normal * minf((ship.velocity - structure_velocity).dot(normal), 0.0)
	ship.fall -= normal * minf(ship.fall.dot(normal), 0.0)
	return into


func _state() -> PhysicsDirectSpaceState3D:
	return PhysicsServer3D.space_get_direct_state(_space)
