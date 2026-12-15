class_name Drone
extends Body
## A target. It drifts slowly around its home and does not shoot.
##
## It is a d20, an icosahedron, that tumbles slowly. Its colour sweeps slowly around the colour wheel. When a ship comes near, it ticks like a Geiger counter, faster
## the nearer the ship. When a ship comes too near, it dings, goes silent for a moment, and bursts. It bursts too
## when shots destroy it, which takes only a few: it pops like a balloon. A burst breaks its skin into shards: each
## face splits into four triangles, which fly out and spin, in its last colour.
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
const TICK_REACH := 30.0
## The slowest and fastest ticks a second: at TICK_REACH, and at BURST_REACH.
const SLOWEST_TICKS := 1.5
const FASTEST_TICKS := 14.0
## A drone dings when a ship is this far from its surface, or nearer.
const BURST_REACH := 8.0
## After it dings, a drone is silent this long, then bursts, in seconds.
const FUSE := 0.5
## How fast a drone that a ship pushed slows down, each second.
const DRIFT_DAMPING := 0.4
## The shards of a burst: how fast they fly, how far they go, and the damage each does to a ship at full strength.
## Their strength falls to nothing over their reach. There are 80: four for each face.
const SHARD_SPEED := 50.0
const SHARD_REACH := 25.0
const SHARD_DAMAGE := 0.12
## How fast a drone tumbles, in turns a second.
const TUMBLE := 0.05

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


## A drone's mass, for bumps: as big as it is, by volume, as a ship's.
func mass() -> float:
	return pow(radius, 3.0)


func _move(delta: float) -> void:
	_age += delta
	home = Space.wrap(home + drift * delta)
	drift *= exp(-DRIFT_DAMPING * delta)
	position = home + wander * Vector3(cos(_age * 0.5), sin(_age * 0.35), sin(_age * 0.5))
	basis = basis.rotated(_tumble_axis, TAU * TUMBLE * delta).orthonormalized()
	hue = fposmod(hue + hue_way * delta / HUE_TIME, 1.0)
	set_colour(Energy.colour(hue))


func take_damage(amount: float) -> bool:
	if not super(amount * FRAGILE):
		return false
	_fuse = INF
	burst.emit(self)
	return true


## Ticks, dings, and bursts, as ships come near. Call it each step, after the drone moves.
func sense(ships: Array[Ship], delta: float) -> void:
	if not alive or retired:
		return
	if _fuse != INF:
		_fuse -= delta
		if _fuse <= 0.0:
			take_damage(INF)
		return
	var nearest := INF
	for ship in ships:
		if ship.alive:
			nearest = minf(nearest, Space.offset(position, ship.position).length() - radius - ship.radius)
	if nearest <= BURST_REACH:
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


## The triangles of the drone's skin as it is turned now, each [a, b, c] from its middle: each face of the d20
## split into four.
func pieces() -> Array:
	var out := []
	for face in faces(radius):
		var a: Vector3 = basis * face[0]
		var b: Vector3 = basis * face[1]
		var c: Vector3 = basis * face[2]
		var ab := (a + b) / 2.0
		var bc := (b + c) / 2.0
		var ca := (c + a) / 2.0
		out.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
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
