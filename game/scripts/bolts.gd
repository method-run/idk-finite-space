class_name Bolts
extends Node3D
## The shots in flight. While a pilot holds fire, the ship fires a stream of short bolts.
## Each bolt flies in a straight line at a fixed speed, crosses the edges of looping space,
## and gets weaker with the distance it travels (see Space.shot_strength()).
## Each bolt has the colour of its ship's energy. A shield blocks the share of it that its colour blocks (see
## Energy), and so does a ribbon, which lets the rest of the bolt go on.
## A drone that bursts throws shards: the triangles of its skin, which fly out, spin, and fade. Each hits as a weak
## bolt of the drone's colour that no ship fired.

signal body_destroyed(shooter: Ship, body: Body)
## A bolt hit a body, and did not destroy it, or did.
signal body_hit(shooter: Ship, body: Body)
## A ship's shield blocked some or all of a bolt.
signal shield_blocked(shooter: Ship, ship: Ship)
## A bolt with less than this share of its power left after a ribbon stops there.
const SPENT := 0.05
## How many sparks a sputtering laser throws each time it would fire.
const SPARKS := 3

const MOST_BOLTS := 512
## The length of one bolt, and its thickness.
const LENGTH := 4.0
const THICKNESS := 0.1
## A bolt can not hit the ship that fired it until it has flown this far, so that it does not hit the ship as it leaves.
## After that, it can: in a noodle, a bolt that goes round a short axis comes back and hits its own ship from behind.
const SAFE_DISTANCE := 10.0
## Bolts move like light: the black hole bends their path, but does not change their speed. The bend has two parts:
## this many times the pull on ships, as speed a bolt at Ship.SHOT_SPEED would turn by, and a ring of extra bend
## around the hole. As with light, the edge of the hole's shadow is where bolts circle it: a bolt aimed inside the
## shadow, within about 15.5 m of the centre, falls in. One that passes 15.5 to 19 m out swings round by 170 to
## 360 degrees. Past 30 m, a bolt bends only a little.
## The pull on ships was made 1.5 times stronger when ships got 1.5 times faster, so this is 3.6 / 1.5, which keeps
## the bend the same.
const PULL := 2.4
## The ring of extra bend: how far out its middle is, how wide it is, and its bend in radians a metre at the middle.
const RING_RADIUS := 11.0
const RING_WIDTH := 7.0
const RING_BEND := 0.06


class Bolt:
	var shooter: Ship
	## The number of the game's step at which the ship fired it, or -1.
	var fired_at := -1
	var position := Vector3.ZERO
	var direction := Vector3.FORWARD
	var travelled := 0.0
	var speed := 0.0
	var range := 0.0
	var damage := 0.0
	var colour := Color.WHITE
	var hue := 0.0
	## The share of the bolt that is left, after ribbons have blocked some of it.
	var power := 1.0
	## The ribbons that it has gone through, so that each takes its share once.
	var passed: Array = []
	## True for a drone's shard: it fades out over its own short range, and is drawn as a spinning triangle.
	var shard := false
	## A shard's triangle, from the canonical triangle (see _init()), and where its corner is from its middle.
	var piece := Basis()
	var piece_corner := Vector3.ZERO
	var spin_axis := Vector3.UP
	var spin_speed := 0.0
	## True for a sputtering laser's sparks: they hit nothing.
	var sparks := false

	## How strong the bolt is now, from 0 to 1, from how far it has gone.
	func strength(at_distance: float) -> float:
		if shard:
			return clampf(1.0 - at_distance / range, 0.0, 1.0) * power
		return Space.shot_strength(at_distance) * power


var bolts: Array[Bolt] = []
## Draws every bolt. Images draws copies of it in the neighbour noodles.
var drawing := MultiMeshInstance3D.new()

## Draws the shards.
var shard_drawing := MultiMeshInstance3D.new()
## Random numbers from Godot's own seed, for shards when no other random numbers are given.
var _godot_random := RandomNumberGenerator.new()

var _multimesh := MultiMesh.new()
var _shards := MultiMesh.new()


func _init() -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = THICKNESS
	bar.bottom_radius = THICKNESS
	bar.height = 1.0
	bar.radial_segments = 6
	bar.rings = 2
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.mesh = bar
	_multimesh.instance_count = MOST_BOLTS
	_multimesh.visible_instance_count = 0
	drawing.multimesh = _multimesh
	# Every ship fires at the same speed for now, so one speed for the shift is enough.
	drawing.material_override = Looks.bolts(1.5, Ship.SHOT_SPEED)
	add_child(drawing)
	# The canonical triangle, with corners at x, z, and the origin. A shard's piece basis maps it onto the shard.
	var triangle := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.RIGHT, Vector3.BACK, Vector3.ZERO])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	triangle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_shards.transform_format = MultiMesh.TRANSFORM_3D
	_shards.use_colors = true
	_shards.use_custom_data = true
	_shards.mesh = triangle
	_shards.instance_count = MOST_BOLTS
	_shards.visible_instance_count = 0
	shard_drawing.multimesh = _shards
	shard_drawing.material_override = Looks.bolts(1.2, 0.0)
	add_child(shard_drawing)


## Fires one bolt from a point, in the direction that the ship points, at the step number step.
func fire(ship: Ship, from: Vector3, step := -1) -> void:
	_fire(ship, from, ship.forward(), ship.laser_range(), ship.hue, step)


## Fires one bolt from a saved state of a ship, at the step number step. Returns the bolt, or null when there are too
## many bolts.
func fire_from_state(ship: Ship, state: ShipState, step: int) -> Bolt:
	return _fire(ship, state.muzzle(ship), state.forward(), ship.shot_range * state.power, state.hue, step)


func _fire(ship: Ship, from: Vector3, direction: Vector3, reach: float, hue: float, step: int) -> Bolt:
	if bolts.size() >= MOST_BOLTS:
		return null
	var bolt := Bolt.new()
	bolt.shooter = ship
	bolt.fired_at = step
	bolt.position = Space.wrap(from)
	bolt.direction = direction
	bolt.speed = ship.shot_speed
	bolt.range = reach
	bolt.damage = ship.damage_per_second / ship.fire_rate
	bolt.colour = Energy.colour(hue)
	bolt.hue = hue
	bolts.append(bolt)
	return bolt


## Throws a few sparks from a laser that sputters: tiny triangles of its colour that fly a little way ahead, spread
## out, and fade. They do no damage. velocity is the ship's, so that they leave with it. A bolt that stops on a
## structure throws them too. In a top-down level, they fly along the plane.
func sparks(from: Vector3, forward: Vector3, velocity: Vector3, hue: float) -> void:
	for i in SPARKS:
		if bolts.size() >= MOST_BOLTS:
			return
		var bolt := Bolt.new()
		bolt.shard = true
		bolt.position = Space.wrap(from)
		var spread := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.8
		var moving := velocity + (forward + spread).normalized() * randf_range(6.0, 14.0)
		if Space.planar:
			moving = TopDown.flat(moving)
		bolt.speed = moving.length()
		bolt.direction = moving / maxf(bolt.speed, 0.001)
		bolt.range = bolt.speed * randf_range(0.15, 0.35)
		bolt.damage = 0.0
		bolt.hue = hue
		bolt.colour = Energy.colour(hue).lightened(0.3)
		var size := randf_range(0.08, 0.16)
		bolt.piece = Basis(Vector3.RIGHT * size, Vector3.UP * 0.01, Vector3.BACK * size)
		bolt.piece_corner = Vector3(-size, 0.0, -size) / 3.0
		bolt.spin_axis = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		bolt.spin_speed = randf_range(10.0, 30.0)
		bolt.sparks = true
		bolts.append(bolt)


## Throws the shards of a burst: pieces is a list of triangles, each [a, b, c] from the middle of the burst, as
## Drone.pieces() gives them. Each flies out from the middle, spinning, at speed, to reach, doing damage at full
## strength. random, when given, picks each shard's spread and spin, in place of Godot's own random numbers. Online,
## the host's game gives its own, so that a test gives the same shards each time.
func spray(from: Vector3, hue: float, pieces: Array, speed: float, reach: float, damage: float,
		random: RandomNumberGenerator = null) -> void:
	if random == null:
		random = _godot_random
	for corners: Array in pieces:
		if bolts.size() >= MOST_BOLTS:
			return
		var a: Vector3 = corners[0]
		var b: Vector3 = corners[1]
		var c: Vector3 = corners[2]
		var middle := (a + b + c) / 3.0
		var bolt := Bolt.new()
		bolt.shard = true
		bolt.position = Space.wrap(from + middle)
		var out := middle.normalized() if middle.length() > 0.001 else Vector3.UP
		bolt.direction = (out + 0.15 * Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0),
				random.randf_range(-1.0, 1.0))).normalized()
		if Space.planar:
			# In a top-down level, the shards spray along the plane, each at full speed.
			var along := TopDown.flat(bolt.direction)
			var turn := random.randf() * TAU
			bolt.direction = along.normalized() if along.length() > 0.2 else Vector3(cos(turn), 0.0, sin(turn))
		bolt.piece = Basis(a - c, out * 0.1, b - c)
		bolt.piece_corner = c - middle
		bolt.spin_axis = Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0),
				random.randf_range(-1.0, 1.0)).normalized()
		bolt.spin_speed = random.randf_range(4.0, 12.0)
		bolt.speed = speed * random.randf_range(0.8, 1.2)
		bolt.range = reach
		bolt.damage = damage
		bolt.hue = hue
		bolt.colour = Energy.colour(hue)
		bolts.append(bolt)


## Takes away the bolts that ship fired, when the ship leaves the game.
func forget(ship: Ship) -> void:
	bolts = bolts.filter(func(bolt: Bolt) -> bool: return bolt.shard or bolt.shooter != ship)


## Ribbons, if given, stop bolts.
## barriers are things that block a share of a bolt by colour, as ribbons and hue walls: each has
## first_hit(origin, direction, max_range, passed). A hit with "stops" true ends the bolt whatever its colour, as a
## portal does.
## structures, if given, stop bolts, with a few sparks.
## shard_bodies, if given, are the bodies that a drone's shards can hit, in place of bodies. Online, a shard has no
## shooter's machine to claim its hits, so the host's game decides them, on ships too.
func step(delta: float, bodies: Array[Body], barriers: Array = [], structures: Structures = null,
		shard_bodies: Variant = null) -> void:
	var flying: Array[Bolt] = []
	for bolt in bolts:
		var targets: Array[Body] = bodies
		if shard_bodies != null and bolt.shard and not bolt.sparks:
			targets = shard_bodies
		if _step_bolt(bolt, delta, targets, barriers, structures):
			flying.append(bolt)
	bolts = flying
	_draw()


## Moves one bolt on by steps steps, without the others, and without hits on bodies: as a bolt that started steps
## steps ago. Takes the bolt away when it ends on a structure, or at its range.
func catch_up(bolt: Bolt, steps: int, delta: float, structures: Structures = null) -> void:
	var none: Array[Body] = []
	for i in steps:
		if not _step_bolt(bolt, delta, none, [], structures):
			bolts.erase(bolt)
			return


## Moves one bolt one step. Returns true when it flies on.
func _step_bolt(bolt: Bolt, delta: float, bodies: Array[Body], barriers: Array, structures: Structures) -> bool:
	_fall(bolt, delta)
	var move := minf(bolt.speed * delta, bolt.range - bolt.travelled)
	var ignore: Body = bolt.shooter if bolt.travelled < SAFE_DISTANCE else null
	if bolt.sparks:
		bolt.position = Space.wrap(bolt.position + bolt.direction * move)
		bolt.travelled += move
		return bolt.travelled < bolt.range and _stays(bolt)
	var wall := structures.first_hit(bolt.position, bolt.direction, move) if structures != null else INF
	var hit := Space.first_hit(bolt.position, bolt.direction, minf(move, wall), bodies, ignore)
	if wall < move and hit.body == null:
		# The bolt stops on a structure.
		sparks(Space.wrap(bolt.position + bolt.direction * wall), -bolt.direction, Vector3.ZERO, bolt.hue)
		return false
	for barrier: Object in barriers:
		var ribbon: Dictionary = barrier.first_hit(bolt.position, bolt.direction, hit.distance, bolt.passed)
		if ribbon.get("stops", false):
			# A portal stops the bolt, whatever its colour. See Portals.
			sparks(Space.wrap(bolt.position + bolt.direction * float(ribbon["distance"])), -bolt.direction, Vector3.ZERO, bolt.hue)
			return false
		while not ribbon.is_empty():
			# A ribbon or wall takes its share of the bolt. The rest goes on.
			bolt.power *= 1.0 - Energy.block(ribbon["hue"], bolt.hue) * ribbon["brightness"]
			bolt.passed.append(ribbon["strand"])
			if bolt.power < SPENT:
				break
			ribbon = barrier.first_hit(bolt.position, bolt.direction, hit.distance, bolt.passed)
	if bolt.power < SPENT:
		return false
	if hit.body != null:
		strike(bolt, hit.body, hit.distance)
		return false
	bolt.position = Space.wrap(bolt.position + bolt.direction * move)
	bolt.travelled += move
	return bolt.travelled < bolt.range and _stays(bolt)


## A bolt hits a body, at distance along its step: the body's shield blocks its share, and the body takes the rest
## as damage. The caller ends the bolt.
func strike(bolt: Bolt, body: Body, distance: float) -> void:
	var strength := bolt.strength(bolt.travelled + distance)
	if body is Ship:
		body.note_threat(bolt.hue)
	if body is Ship and body.shield_blocks(-bolt.direction):
		var blocked := Energy.block(body.hue, bolt.hue)
		strength *= 1.0 - blocked
		if blocked > 0.0:
			shield_blocked.emit(bolt.shooter, body)
	if strength > 0.001:
		body_hit.emit(bolt.shooter, body)
		if body.take_damage(bolt.damage * strength):
			body_destroyed.emit(bolt.shooter, body)


## Moves every bolt one step, as step() does, but against balls at places, not against bodies: the ships at now.
## A bolt can not hit the ball of its own shooter, owners[i], until it has flown SAFE_DISTANCE. A ball whose radius is
## 0 is not there. A bolt that hits a ball ends there. Returns each hit: the bolt and the number of the ball.
## barriers, as for step(), take their share of each bolt, so that a bolt at now loses to a ribbon or a hue wall
## what the host's game takes from it.
func step_against(delta: float, places: PackedVector3Array, radii: PackedFloat32Array, owners: Array[Ship],
		structures: Structures = null, barriers: Array = []) -> Array:
	var hits := []
	var flying: Array[Bolt] = []
	var none: Array[Body] = []
	for bolt in bolts:
		if bolt.sparks or bolt.shard:
			if _step_bolt(bolt, delta, none, [], structures):
				flying.append(bolt)
			continue
		_fall(bolt, delta)
		var move := minf(bolt.speed * delta, bolt.range - bolt.travelled)
		var wall := structures.first_hit(bolt.position, bolt.direction, move) if structures != null else INF
		var nearest := minf(move, wall)
		var ball := -1
		for i in places.size():
			if radii[i] <= 0.0 or (owners[i] == bolt.shooter and bolt.travelled < SAFE_DISTANCE):
				continue
			var distance := Space._ball_distance(Space.offset(bolt.position, places[i]), bolt.direction, radii[i])
			if distance < nearest:
				nearest = distance
				ball = i
		for barrier: Object in barriers:
			var ribbon: Dictionary = barrier.first_hit(bolt.position, bolt.direction, nearest, bolt.passed)
			while not ribbon.is_empty() and bolt.power >= SPENT:
				bolt.power *= 1.0 - Energy.block(ribbon["hue"], bolt.hue) * ribbon["brightness"]
				bolt.passed.append(ribbon["strand"])
				ribbon = barrier.first_hit(bolt.position, bolt.direction, nearest, bolt.passed)
		if bolt.power < SPENT:
			continue
		if ball >= 0:
			hits.append([bolt, ball])
			continue
		if wall < move:
			sparks(Space.wrap(bolt.position + bolt.direction * wall), -bolt.direction, Vector3.ZERO, bolt.hue)
			continue
		bolt.position = Space.wrap(bolt.position + bolt.direction * move)
		bolt.travelled += move
		if bolt.travelled < bolt.range and _stays(bolt):
			flying.append(bolt)
	bolts = flying
	_draw()
	return hits


## The black hole bends a bolt's path toward it, by the bend in PULL and the ring. The bolt keeps its speed.
func _fall(bolt: Bolt, delta: float) -> void:
	bolt.direction = bent(bolt.position, bolt.direction, bolt.speed * delta)


## The way of a shot at a point after the black hole bends it over length metres. The bend is the same at every
## speed, as for light. A top-down view follows it too, to show where a shot ends. See WellView.
static func bent(at: Vector3, direction: Vector3, length: float) -> Vector3:
	if Space.hole_strength <= 0.0:
		return direction
	var distance := at.length()
	if distance < 0.001:
		return direction
	var inward := -at / distance
	var across := inward - direction * inward.dot(direction)
	return (direction + across * bend_at(at) * length).normalized()


## How much the black hole bends a shot at a point, in radians a metre: the bend in PULL and the ring.
static func bend_at(at: Vector3) -> float:
	var ring := (at.length() - RING_RADIUS) / RING_WIDTH
	return PULL * Space.pull(at).length() / (Ship.SHOT_SPEED * Ship.SHOT_SPEED) + RING_BEND * exp(-ring * ring)


## A bolt that reaches the ball's wall or the black sphere is gone: bolts do not pass through the hole.
func _stays(bolt: Bolt) -> bool:
	return not Space.outside_ball(bolt.position) and not Space.in_hole(bolt.position)


## Puts each bolt in the drawing. The custom data carries its strength and how far it has travelled, for the shader.
func _draw() -> void:
	var count := 0
	var shards := 0
	for bolt in bolts:
		if bolt.shard:
			_draw_shard(bolt, shards)
			shards += 1
			continue
		var i := count
		count += 1
		var length := minf(LENGTH, bolt.travelled + 0.01)
		var along := bolt.direction * length
		var side := bolt.direction.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = bolt.direction.cross(Vector3.RIGHT)
		side = side.normalized()
		var basis := Basis(side, along, side.cross(bolt.direction))
		_multimesh.set_instance_transform(i, Transform3D(basis, bolt.position - along / 2.0))
		_multimesh.set_instance_color(i, bolt.colour)
		_multimesh.set_instance_custom_data(i, Color(bolt.strength(bolt.travelled), bolt.travelled, 0.0, 0.0))
	_multimesh.visible_instance_count = count
	if shards == 0:
		# One shard of no strength, drawn as black, which adds nothing: so the shards' shader is always ready, and
		# the first burst does not stall while it is made.
		_shards.set_instance_transform(0, Transform3D(Basis.IDENTITY * 0.01, Vector3.ZERO))
		_shards.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
		shards = 1
	_shards.visible_instance_count = shards


## Draws a shard as its triangle, turned by how long it has spun.
func _draw_shard(bolt: Bolt, i: int) -> void:
	var turn := Basis(bolt.spin_axis, bolt.spin_speed * bolt.travelled / maxf(bolt.speed, 0.001))
	_shards.set_instance_transform(i, Transform3D(turn * bolt.piece, bolt.position + turn * bolt.piece_corner))
	_shards.set_instance_color(i, bolt.colour)
	_shards.set_instance_custom_data(i, Color(bolt.strength(bolt.travelled), bolt.travelled, 0.0, 0.0))


## How many bolts each ship has in flight, by ship.
func in_flight() -> Dictionary:
	var counts := {}
	for bolt in bolts:
		if bolt.shard:
			continue
		counts[bolt.shooter] = counts.get(bolt.shooter, 0) + 1
	return counts
