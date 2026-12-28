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
## How many times one step's move can meet a structure and slide on. A curved wall of small flat faces can meet a
## ship a few times in one step.
const TRIES := 4
## A ship that meets a structure at up to this angle keeps all its speed, turned along the surface: it skims. One that
## meets it at HARD_ANGLE or more loses the speed that took it in. Between the two, it keeps a share of that speed.
## The angles are in radians: 20 and 45 degrees.
const SKIM_ANGLE := PI / 9.0
const HARD_ANGLE := PI / 4.0
## How much larger than a body the ball is that finds where the body touches a structure, in metres. A sweep stops
## the body just short of the structure, so a ball of the body's own size can miss it. If that ball finds nothing, a
## ball NEAR larger looks again from where the body stopped.
const TOUCH := 0.02
const NEAR := 0.1
## How far a body stays off a surface that it slides along, in metres. A body that rests right on a surface meets it at
## once when it moves along it, and goes nowhere.
const SKIN := 0.01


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
	var shape := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, {"faces": mesh.get_faces(), "backface_collision": true})
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body, shape)
	PhysicsServer3D.body_set_space(body, _space)
	_shapes.append(shape)
	_bodies.append(body)
	_has_faces = true
	var bounds := mesh.get_aabb()
	var middle := bounds.get_center()
	_add_copies(shape, Transform3D.IDENTITY, middle, bounds.size.length() / 2.0)
	balls.append(Vector4(middle.x, middle.y, middle.z, bounds.size.length() / 2.0))
	count += 1


## True when a point is inside solid rock that is made of faces. A hull is solid all through, so is_clear() finds a
## point inside one, but faces are only a skin. So this counts the faces that a ray from the point crosses on its
## way out: an odd number means the point is inside. The rock must be closed all round, as an interior's is.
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
## the structure and slides along it for the rest of the move. A ship that meets it at a shallow angle keeps its speed,
## turned along the surface; a hard hit takes the speed that took it in. See _lose_speed_into().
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
	# Up to the first wall, then along it, and on along the next. A curved wall of flat faces, or a corner, can meet a
	# body more than once in one step.
	for i in TRIES:
		if move.length_squared() < 0.000001:
			break
		var shares := _sweep(start, move, body.radius)
		if shares[0] >= 1.0:
			start += move
			move = Vector3.ZERO
			break
		touched = true
		# Where the sweep first meets the structure, the ball touches it. The way out runs from that touch to the
		# ball's centre.
		var centre := start + move * shares[1]
		var info := _rest_info(centre, body.radius + TOUCH)
		start += move * shares[0]
		if info.is_empty():
			centre = start
			info = _rest_info(centre, body.radius + NEAR)
		if info.is_empty():
			# The sweep met nothing that is really there: the rest of the move goes on.
			move *= 1.0 - shares[0]
			continue
		var normal := _way_out(info, centre, move)
		start += normal * SKIN
		move = (move * (1.0 - shares[0])).slide(normal)
		var into := _lose_speed_into(body, normal, _velocity_of(info["rid"]))
		if into >= hardest:
			hardest = into
			last_normal = normal
	if move.length_squared() >= 0.000001:
		# A move that is left after the last try goes on only as far as it is clear.
		start += move * _sweep(start, move, body.radius)[0]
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


## How far along the move, from 0 to 1, a ball of this radius goes from start before it meets a structure: the
## share it can safely make, and the share at which it touches. Both are 1 when it meets none.
func _sweep(start: Vector3, move: Vector3, radius: float) -> PackedFloat32Array:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = move
	return _state().cast_motion(query)


## What the physics space knows about the structure that a ball of this radius touches at point.
func _rest_info(point: Vector3, radius: float) -> Dictionary:
	PhysicsServer3D.shape_set_data(_ball, radius)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape_rid = _ball
	query.transform = Transform3D(Basis.IDENTITY, point)
	return _state().get_rest_info(query)


## The way out of the structure that _rest_info() found for a ball at centre, from a move that met it: from where
## the ball touches the structure to its centre. That is exact for a ball, on a face, an edge, or a corner.
func _way_out(info: Dictionary, centre: Vector3, move: Vector3) -> Vector3:
	var away: Vector3 = centre - info["point"]
	if away.length() > 0.001:
		return away.normalized()
	# The way out faces against the move, whichever way the physics space gives it.
	var normal: Vector3 = info["normal"]
	return -normal if normal.dot(move) > 0.0 else normal


## The velocity of the structure with this physics body. Zero for one that does not move.
func _velocity_of(body: RID) -> Vector3:
	var i := _mover_bodies.find(body)
	return _mover_velocities[i] if i >= 0 else Vector3.ZERO


## A ship that meets a surface stops going into it. At a shallow angle, up to SKIM_ANGLE, it keeps all its speed,
## turned along the surface, so that it skims along a wall without a stutter. A hard hit, at HARD_ANGLE or more, takes
## the speed that took it in. Both are against the structure's own velocity.
## Returns how fast the ship was going straight into the surface. The body is a Ship or a ShipState.
static func _lose_speed_into(body: Object, normal: Vector3, structure_velocity := Vector3.ZERO) -> float:
	if not (body is Ship or body is ShipState):
		return 0.0
	var ship = body
	var into := -minf((ship.velocity + ship.fall - structure_velocity).dot(normal), 0.0)
	var relative: Vector3 = ship.velocity - structure_velocity
	var closing := relative.dot(normal)
	if closing < 0.0:
		var along := relative - normal * closing
		var speed := relative.length()
		# The angle at which the ship meets the surface: 0 along it, a right angle head on.
		var angle := asin(minf(-closing / speed, 1.0))
		var keep := 1.0 - smoothstep(SKIM_ANGLE, HARD_ANGLE, angle)
		if along.length() > 0.001:
			along = along.normalized() * lerpf(along.length(), speed, keep)
		ship.velocity = structure_velocity + along
	ship.fall -= normal * minf(ship.fall.dot(normal), 0.0)
	return into


func _state() -> PhysicsDirectSpaceState3D:
	return PhysicsServer3D.space_get_direct_state(_space)
