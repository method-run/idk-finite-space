class_name Drone
extends Body
## A target. It drifts slowly around its home and does not shoot.
##
## It is a d20, an icosahedron, that tumbles slowly. Its colour sweeps slowly around the colour wheel. When a ship comes near, it ticks like a Geiger counter, faster
## the nearer the ship. When a ship comes too near, it dings, goes silent for a moment, and bursts. It bursts too
## when shots destroy it, which takes only a few: it pops like a balloon. A burst breaks it into its 20 faces,
## which fly out and spin, in its last colour.
##
## Ships bounce off drones. A drone is heavy, as heavy as it is big, so a ship moves it only a little.

## A drone burst. The world throws its shards.
signal burst(drone: Drone)
## A drone ticked, or dinged.
signal ticked(drone: Drone)
signal dinged(drone: Drone)

## How long the drone's colour takes to go once around the colour wheel, in seconds.
const HUE_TIME := 40.0
## Shots do this many times the damage to a drone that they do to a ship.
const FRAGILE := 5.0
## A drone starts to tick when a ship is this far from its surface, in metres.
const TICK_REACH := 60.0
## The slowest and fastest ticks a second: at TICK_REACH, and at BURST_REACH.
const SLOWEST_TICKS := 3.0
const FASTEST_TICKS := 14.0
## A drone dings when a ship is this far from its surface, or nearer.
const BURST_REACH := 8.0
## After it dings, a drone is silent this long, then bursts, in seconds.
const FUSE := 0.5
## How fast a drone that a ship pushed slows down, each second.
const DRIFT_DAMPING := 0.4
## The shards of a burst: how fast they fly, how far they go, and the damage each does to a ship at full strength.
## Their strength falls to nothing over their reach. There are 20, one for each face.
const SHARD_SPEED := 50.0
const SHARD_REACH := 25.0
const SHARD_DAMAGE := 0.3
## How fast a drone tumbles, in turns a second.
const TUMBLE := 0.05
## The size of a drone's state in a message, in bytes. See pack_into().
const PACKED_SIZE := 73

var wander := 6.0
## The colour of the drone: a hue on the colour wheel, from 0 to 1.
var hue := 0.0
## How fast the hue sweeps: 1 one way, -1 the other.
var hue_way := 1.0
## How fast a ship's bump moves the drone, in metres a second. It slows down over time.
var drift := Vector3.ZERO
var _age := 0.0
var _until_tick := 0.0
var _tumble_axis := Vector3.UP
## Seconds until the drone bursts, after it dings. INF when it has not dinged.
var _fuse := INF


func _init() -> void:
	radius = 4.0
	respawn_delay = 4.0
	hue = randf()
	hue_way = 1.0 if randf() < 0.5 else -1.0
	_age = randf() * 100.0
	_tumble_axis = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	colour = Energy.colour(hue)


## Gives the drone its colour, its age, and its tumble from random, in place of Godot's own random numbers. Online,
## the host's game uses its own random numbers, so that a test gives the same drones each time.
func pick_with(random: RandomNumberGenerator) -> void:
	hue = random.randf()
	hue_way = 1.0 if random.randf() < 0.5 else -1.0
	_age = random.randf() * 100.0
	_tumble_axis = Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)).normalized()
	colour = Energy.colour(hue)


## A drone's mass, for bumps: as big as it is, by volume, as a ship's.
func mass() -> float:
	return pow(radius, 3.0)


func _move(delta: float) -> void:
	_age += delta
	home = Space.wrap(home + drift * delta)
	drift *= exp(-DRIFT_DAMPING * delta)
	position = home + _sway(_age)
	basis = basis.rotated(_tumble_axis, TAU * TUMBLE * delta).orthonormalized()
	hue = fposmod(hue + hue_way * delta / HUE_TIME, 1.0)
	set_colour(Energy.colour(hue))


## How far the drone sways from its home at an age, in metres.
func _sway(age: float) -> Vector3:
	return wander * Vector3(cos(age * 0.5), sin(age * 0.35), sin(age * 0.5))


## Where the drone will be, and how it will be turned, seconds from now, when nothing bumps it. Online, the host's
## game runs behind now, and the host draws each drone at now with this.
func ahead(seconds: float) -> Transform3D:
	var drifted := drift * (1.0 - exp(-DRIFT_DAMPING * seconds)) / DRIFT_DAMPING
	var at := Space.wrap(home + drifted + _sway(_age + seconds))
	return Transform3D(basis.rotated(_tumble_axis, TAU * TUMBLE * seconds).orthonormalized(), at)


## Writes the drone's state into bytes at at, in PACKED_SIZE bytes: its home, drift, age, turn, tumble, colour,
## health, time to come back, fuse, and whether it is alive, retired, and which way its colour sweeps. With these,
## every machine moves the drone the same way.
func pack_into(bytes: PackedByteArray, at: int) -> void:
	_put_vector(bytes, at, home)
	_put_vector(bytes, at + 12, drift)
	bytes.encode_float(at + 24, _age)
	var turn := basis.get_rotation_quaternion()
	bytes.encode_float(at + 28, turn.x)
	bytes.encode_float(at + 32, turn.y)
	bytes.encode_float(at + 36, turn.z)
	bytes.encode_float(at + 40, turn.w)
	_put_vector(bytes, at + 44, _tumble_axis)
	bytes.encode_float(at + 56, hue)
	# A burst takes infinite damage, and a message carries only numbers.
	bytes.encode_float(at + 60, maxf(health, 0.0))
	bytes.encode_float(at + 64, respawn_in())
	bytes.encode_float(at + 68, _fuse if _fuse != INF else -1.0)
	bytes[at + 72] = (1 if alive else 0) | (2 if retired else 0) | (4 if hue_way > 0.0 else 0)


## True when bytes at at hold a drone's state that makes sense: every number is a number.
static func is_packed(bytes: PackedByteArray, at: int) -> bool:
	if at + PACKED_SIZE > bytes.size():
		return false
	for i in 18:
		if not is_finite(bytes.decode_float(at + i * 4)):
			return false
	var turn := Quaternion(bytes.decode_float(at + 28), bytes.decode_float(at + 32), bytes.decode_float(at + 36),
			bytes.decode_float(at + 40))
	return absf(turn.length() - 1.0) < 0.01 and _get_vector(bytes, at + 44).length() > 0.5


## Online, on a joiner: takes the drone's state from the host's game at a step, and moves it on steps steps of delta
## seconds, to this game's step. The host's game decides when it dies and comes back, as for Body.take_picture().
## A drone that starts to wait for its burst dings. Returns Body.DIED, Body.CAME_BACK, or 0. Check the bytes first
## with is_packed().
func take_packed(bytes: PackedByteArray, at: int, steps: int, delta: float) -> int:
	var flags := bytes[at + 72]
	var is_retired := flags & 2 != 0
	if is_retired != retired:
		retire(is_retired)
	if retired:
		return 0
	var is_alive := flags & 1 != 0
	var was_lit := is_lit()
	var result := take_picture(bytes.decode_float(at + 60), 0.0 if is_alive else maxf(bytes.decode_float(at + 64), 0.001))
	if not alive:
		return result
	home = _get_vector(bytes, at)
	drift = _get_vector(bytes, at + 12)
	_age = bytes.decode_float(at + 24)
	basis = Basis(Quaternion(bytes.decode_float(at + 28), bytes.decode_float(at + 32), bytes.decode_float(at + 36),
			bytes.decode_float(at + 40)).normalized())
	_tumble_axis = _get_vector(bytes, at + 44).normalized()
	hue = bytes.decode_float(at + 56)
	hue_way = 1.0 if flags & 4 != 0 else -1.0
	var fuse := bytes.decode_float(at + 68)
	_fuse = fuse if fuse >= 0.0 else INF
	position = Space.wrap(home + _sway(_age))
	for i in steps:
		_move(delta)
	position = Space.wrap(position)
	set_colour(Energy.colour(hue))
	if is_lit() and not was_lit:
		hit_glow = 1.0
		dinged.emit(self)
	return result


static func _put_vector(bytes: PackedByteArray, at: int, vector: Vector3) -> void:
	bytes.encode_float(at, vector.x)
	bytes.encode_float(at + 4, vector.y)
	bytes.encode_float(at + 8, vector.z)


static func _get_vector(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(bytes.decode_float(at), bytes.decode_float(at + 4), bytes.decode_float(at + 8))


func take_damage(amount: float) -> bool:
	if not super(amount * FRAGILE):
		return false
	_fuse = INF
	burst.emit(self)
	return true


## Ticks, dings, and bursts, as ships come near. Call it each step, after the drone moves.
## Online, on a joiner, decides is false: only the host's game makes a drone ding and burst, so the drone only ticks.
func sense(ships: Array[Ship], delta: float, decides := true) -> void:
	if not alive or retired:
		return
	if _fuse != INF:
		if decides:
			_fuse -= delta
			if _fuse <= 0.0:
				take_damage(INF)
		return
	var nearest := INF
	for ship in ships:
		if ship.alive:
			nearest = minf(nearest, Space.offset(position, ship.position).length() - radius - ship.radius)
	if nearest <= BURST_REACH:
		if not decides:
			return
		_fuse = FUSE
		hit_glow = 1.0
		dinged.emit(self)
		return
	if nearest > TICK_REACH:
		_until_tick = 0.0
		return
	_until_tick -= delta
	if _until_tick <= 0.0:
		var near := inverse_lerp(TICK_REACH, BURST_REACH, nearest)
		var rate := lerpf(SLOWEST_TICKS, FASTEST_TICKS, near * near)
		# A Geiger counter's ticks come at random, about rate a second.
		_until_tick = randf_range(0.5, 1.5) / rate
		ticked.emit(self)


## True while the drone has dinged, and waits to burst.
func is_lit() -> bool:
	return _fuse != INF


func _respawn() -> void:
	super()
	drift = Vector3.ZERO
	_fuse = INF


## Bounces a ship off a drone, when they touch. Both keep all their energy, so the ship is turned back as hard as
## it came in, and the drone takes a share of the push by how light it is.
static func bump(ship: Ship, drone: Drone) -> bool:
	if not (ship.alive and drone.alive) or drone.retired:
		return false
	var apart := Space.offset(drone.position, ship.position)
	var reach := drone.radius + ship.radius
	if apart.length() >= reach:
		return false
	var normal := apart.normalized() if apart.length() > 0.001 else Vector3.UP
	var ship_mass := pow(ship.radius, 3.0)
	var drone_mass := drone.mass()
	var closing := (ship.velocity - drone.drift).dot(normal)
	# Push them apart, the light one more.
	var overlap := reach - apart.length()
	ship.position = Space.wrap(ship.position + normal * overlap * drone_mass / (ship_mass + drone_mass))
	var drone_push := normal * overlap * ship_mass / (ship_mass + drone_mass)
	drone.home = Space.wrap(drone.home - drone_push)
	drone.position = Space.wrap(drone.position - drone_push)
	if closing >= 0.0:
		return true  # already moving apart
	var impulse := -2.0 * closing / (1.0 / ship_mass + 1.0 / drone_mass)
	ship.velocity += normal * impulse / ship_mass
	drone.drift -= normal * impulse / drone_mass
	return true


## The faces of the drone as it is turned now, each [a, b, c] from its middle.
func pieces() -> Array:
	var out := []
	for face in faces(radius):
		out.append([basis * face[0], basis * face[1], basis * face[2]])
	return out


## The 20 faces of a d20 of a radius, each [a, b, c], turned out.
static func faces(of_radius: float) -> Array:
	var golden := (1.0 + sqrt(5.0)) / 2.0
	var corners: Array[Vector3] = []
	for one in [-1.0, 1.0]:
		for other in [-golden, golden]:
			corners.append(Vector3(0.0, one, other))
			corners.append(Vector3(one, other, 0.0))
			corners.append(Vector3(other, 0.0, one))
	var out := []
	# Three corners make a face when each is one edge, 2, from the others.
	for i in corners.size():
		for j in range(i + 1, corners.size()):
			for k in range(j + 1, corners.size()):
				var a := corners[i]
				var b := corners[j]
				var c := corners[k]
				if absf(a.distance_to(b) - 2.0) > 0.01 or absf(b.distance_to(c) - 2.0) > 0.01 or absf(c.distance_to(a) - 2.0) > 0.01:
					continue
				if (b - a).cross(c - a).dot(a + b + c) < 0.0:
					var swap := b
					b = c
					c = swap
				var scale := of_radius / a.length()
				out.append([a * scale, b * scale, c * scale])
	return out


func _build_shape(shape_material: Material) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for face in faces(radius):
		var a: Vector3 = face[0]
		var b: Vector3 = face[1]
		var c: Vector3 = face[2]
		var normal := (b - a).cross(c - a).normalized()
		# Godot draws the side whose corners go clockwise as the front.
		for point in [a, c, b]:
			points.append(point)
			normals.append(normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var d20 := MeshInstance3D.new()
	d20.mesh = mesh
	d20.material_override = shape_material
	add_child(d20)
