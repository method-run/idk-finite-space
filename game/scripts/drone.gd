class_name Drone
extends Body
## A target. It drifts slowly around its home and does not shoot.
##
## Its colour sweeps slowly around the colour wheel. When a ship comes near, it ticks like a Geiger counter, faster
## the nearer the ship. When a ship comes too near, it dings, goes silent for a moment, and bursts. It bursts too
## when shots destroy it, which takes only a few: it pops like a balloon. A burst throws shards of its last colour.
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
## The shards of a burst: how many, how fast they fly, how far they go, and the damage each does to a ship at
## full strength. Their strength falls to nothing over their reach.
const SHARDS := 60
const SHARD_SPEED := 50.0
const SHARD_REACH := 25.0
const SHARD_DAMAGE := 0.15

var wander := 6.0
## The colour of the drone: a hue on the colour wheel, from 0 to 1.
var hue := 0.0
## How fast the hue sweeps: 1 one way, -1 the other.
var hue_way := 1.0
## How fast a ship's bump moves the drone, in metres a second. It slows down over time.
var drift := Vector3.ZERO
var _age := 0.0
var _until_tick := 0.0
## Seconds until the drone bursts, after it dings. INF when it has not dinged.
var _fuse := INF


func _init() -> void:
	radius = 4.0
	respawn_delay = 4.0
	hue = randf()
	hue_way = 1.0 if randf() < 0.5 else -1.0
	_age = randf() * 100.0
	colour = Energy.colour(hue)


## A drone's mass, for bumps: as big as it is, by volume, as a ship's.
func mass() -> float:
	return pow(radius, 3.0)


func _move(delta: float) -> void:
	_age += delta
	home = Space.wrap(home + drift * delta)
	drift *= exp(-DRIFT_DAMPING * delta)
	position = home + wander * Vector3(cos(_age * 0.5), sin(_age * 0.35), sin(_age * 0.5))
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


func _build_shape(shape_material: Material) -> void:
	var ball := MeshInstance3D.new()
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = radius
	ball_mesh.height = radius * 2.0
	ball.mesh = ball_mesh
	ball.material_override = shape_material
	add_child(ball)
