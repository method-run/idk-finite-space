class_name ShipState
extends RefCounted
## What a ship's flight needs from one step to the next: where it is, how it moves, its afterburner, and its shield.
## A machine saves a ship's state, and steps it again with the commands it knows, without the ship and without
## drawing. So a machine can show another ship at now, from the host's newest picture. See step().
##
## The ship steps itself through this class too, so a saved state that steps with the same commands ends where the
## ship ends. Only what the step does not know can make them differ: a hit, a bump from a drone, or damage.
##
## Damage, kills, and coming back are not here. The host's game decides them.

var position := Vector3.ZERO
var basis := Basis.IDENTITY
## The speed that the ship's engines give it. See Ship.velocity.
var velocity := Vector3.ZERO
## The speed that the black hole's pull gives it. See Ship.fall.
var fall := Vector3.ZERO
var turn_rate := Vector3.ZERO
var mirrored := false
var alive := true
## The ship's ball for hits and for structures. It shrinks near the black hole. See Ship.show_motion().
var radius := 2.0
var hue := 0.0
var power := 1.0
var boosting := false
var spooling := false
var exhausted := false
## Seconds since the afterburner last burned. The power refills after a delay.
var since_boost := 0.0
## The shield's charge, and the angles of its front and back edges from the nose. See Ship.update_shield().
var shield := 1.0
## The share of the power that the bolts in flight borrow. The step keeps it as it is. See Ship.laser_share.
var laser_share := 0.0
var shield_front := 0.0
var shield_back := Ship.SHIELD_ANGLE
## The velocity that the ship slows to while it coasts, how much it takes away the hole's pull, and how fast it turns.
## Near a big rock, the ship rides along with the rock. Game.set_frame() sets them before each step. See Ship.frame.
var frame := Vector3.ZERO
var frame_hold := 0.0
var frame_spin := Vector3.ZERO
## True when the ship keeps its speed while it coasts. See Setup.real_inertia.
var inertia := false
## The seconds until the laser can fire again.
var reload := 0.0


## How many bytes a state takes in a picture: 6 vectors and a basis as 32-bit floats, 9 numbers as 32-bit floats, the
## reload as a 64-bit float, and a byte of flags. The vectors and the basis are 32-bit floats in the game too, so they
## arrive exactly. The other numbers lose a little, and the next picture corrects it. The reload arrives exactly,
## because a little less of it would make the ship fire a step early.
const PACKED_SIZE := 6 * 12 + 36 + 9 * 4 + 8 + 1
const _FLOATS_SIZE := 6 * 12 + 36 + 9 * 4
const _VECTORS: Array[StringName] = [&"position", &"velocity", &"fall", &"turn_rate", &"frame", &"frame_spin"]
const _NUMBERS: Array[StringName] = [&"radius", &"hue", &"power", &"since_boost", &"shield", &"laser_share",
		&"shield_front", &"shield_back", &"frame_hold"]
const _FLAGS: Array[StringName] = [&"mirrored", &"alive", &"boosting", &"spooling", &"exhausted", &"inertia"]


## The state of a ship now.
static func of(ship: Ship) -> ShipState:
	var state := ShipState.new()
	state.take(ship)
	return state


## Takes the state of a ship now, in place of this state's own.
func take(ship: Ship) -> void:
	position = ship.position
	basis = ship.basis
	velocity = ship.velocity
	fall = ship.fall
	turn_rate = ship.turn_rate
	mirrored = ship.mirrored
	alive = ship.alive
	radius = ship.radius
	hue = ship.hue
	power = ship.power
	boosting = ship.boosting
	spooling = ship.spooling
	exhausted = ship.exhausted
	since_boost = ship.since_boost
	shield = ship.shield
	laser_share = ship.laser_share
	shield_front = ship.shield_front
	shield_back = ship.shield_back
	frame = ship.frame
	frame_hold = ship.frame_hold
	frame_spin = ship.frame_spin
	inertia = ship.inertia
	reload = ship.reload


## Gives this state to a ship. alive and radius stay the ship's own: damage and Ship.show_motion() set them.
func put(ship: Ship) -> void:
	ship.transform = Transform3D(basis, position)
	ship.velocity = velocity
	ship.fall = fall
	ship.turn_rate = turn_rate
	ship.mirrored = mirrored
	if hue != ship.hue:
		ship.set_hue(hue)
	ship.power = power
	ship.boosting = boosting
	ship.spooling = spooling
	ship.exhausted = exhausted
	ship.since_boost = since_boost
	ship.shield = shield
	ship.shield_front = shield_front
	ship.shield_back = shield_back
	ship.reload = reload


func copy() -> ShipState:
	var state := ShipState.new()
	state.take_state(self)
	return state


## Takes another state, in place of this state's own.
func take_state(other: ShipState) -> void:
	position = other.position
	basis = other.basis
	velocity = other.velocity
	fall = other.fall
	turn_rate = other.turn_rate
	mirrored = other.mirrored
	alive = other.alive
	radius = other.radius
	hue = other.hue
	power = other.power
	boosting = other.boosting
	spooling = other.spooling
	exhausted = other.exhausted
	since_boost = other.since_boost
	shield = other.shield
	laser_share = other.laser_share
	shield_front = other.shield_front
	shield_back = other.shield_back
	frame = other.frame
	frame_hold = other.frame_hold
	frame_spin = other.frame_spin
	inertia = other.inertia
	reload = other.reload


## Writes the state into bytes, at the byte at.
func pack_into(bytes: PackedByteArray, at: int) -> void:
	var place := at
	for name in _VECTORS:
		place = _pack_vector(bytes, place, get(name))
	for column in 3:
		place = _pack_vector(bytes, place, basis[column])
	for name in _NUMBERS:
		bytes.encode_float(place, get(name))
		place += 4
	bytes.encode_double(place, reload)
	place += 8
	var flags := 0
	for i in _FLAGS.size():
		if get(_FLAGS[i]):
			flags |= 1 << i
	bytes[place] = flags


## Reads the state from bytes, at the byte at. Returns false, and keeps the state as it was, when the bytes do not
## make a state: a number that is not finite, or a flag that no state has.
func unpack_from(bytes: PackedByteArray, at: int) -> bool:
	if at + PACKED_SIZE > bytes.size() or bytes[at + PACKED_SIZE - 1] >> _FLAGS.size() != 0:
		return false
	for place in range(at, at + _FLOATS_SIZE, 4):
		if not is_finite(bytes.decode_float(place)):
			return false
	if not is_finite(bytes.decode_double(at + _FLOATS_SIZE)):
		return false
	var place := at
	for name in _VECTORS:
		set(name, _vector(bytes, place))
		place += 12
	for column in 3:
		basis[column] = _vector(bytes, place)
		place += 12
	for name in _NUMBERS:
		set(name, bytes.decode_float(place))
		place += 4
	reload = bytes.decode_double(place)
	place += 8
	for i in _FLAGS.size():
		set(_FLAGS[i], bytes[place] & (1 << i) != 0)
	return true


static func _pack_vector(bytes: PackedByteArray, at: int, vector: Vector3) -> int:
	for i in 3:
		bytes.encode_float(at + i * 4, vector[i])
	return at + 12


static func _vector(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(bytes.decode_float(at), bytes.decode_float(at + 4), bytes.decode_float(at + 8))


func forward() -> Vector3:
	return -basis.z


## Steps the ship one step, as Game.step() does: structures that moved into it push it out, then it moves, loops around
## the edges of space, slides along structures, stays in the ball, passes through the black hole's wormhole, and passes
## through the wormholes of a level inside rock, when interior gives them. Then ribbons and hue walls hold it back, as
## they hold back the game's ships after every ship has moved, but they do not hurt it. ship gives the numbers: its
## top speed, its turn rate, and so on. It does not change. A dead ship does not move.
## The bolts in flight keep the share of the power that they borrow, as when the ship fires as many bolts as expire.
## So the shield's charge follows the power, as Ship.update_shield() does. The picture from the host corrects it.
func step(command: ShipCommand, ship: Ship, delta: float, structures: Structures, interior: Interior = null,
		ribbons: Ribbons = null, hue_walls: HueWalls = null) -> void:
	if not alive:
		return
	if structures != null:
		structures.push_out(self)
		Game.set_frame(self, structures)
	var before := position
	move(command, ship, delta)
	position = Space.wrap(position)
	if structures != null:
		structures.hold_out(self, before)
	Game.hold_in_ball(self)
	if Space.in_hole(position):
		Wormhole.pass_through(self)
	if interior != null:
		interior.pass_through(self)
	radius = Ship.radius_at(ship.full_radius(), position)
	shield = clampf(power - laser_share, 0.0, 1.0)
	if ribbons != null:
		ribbons.hold_back(self, ship, delta)
	if hue_walls != null:
		hue_walls.hold_back(self, delta)


## True when the shield covers the ship from a direction, as Ship.shield_blocks() says.
func shield_blocks(from_direction: Vector3) -> bool:
	if shield < 0.01 or shield_back - shield_front < 0.01:
		return false
	var from_nose := minf(from_direction.normalized().angle_to(forward()), PI)
	return from_nose >= shield_front and from_nose <= shield_back


## The laser after one step, as Game._fire() does: the reload runs down, and the ship fires when its pilot asks, the
## reload has run out, and the ship has the power. Returns true when it fires. ship gives the fire rate and the range.
func fires(command: ShipCommand, ship: Ship, delta: float) -> bool:
	reload = maxf(reload - delta, 0.0)
	if not (alive and command.fire) or reload > 0.0 or ship.shot_range * power < 1.0:
		return false
	reload = 1.0 / ship.fire_rate
	return true


## The point where a bolt leaves the ship. ship gives its size.
func muzzle(ship: Ship) -> Vector3:
	return position + basis * Ship.MUZZLE * ship.size


## Moves the ship for one step, from a command: the afterburner, the shield's edges, the colour, the pull of the
## hole, the speed, and the turn. ship gives the numbers. Ship._move() calls this.
func move(command: ShipCommand, ship: Ship, delta: float) -> void:
	_burn(command, ship, delta)
	_flow_shield(delta)
	if command.hue != 0.0:
		hue = fposmod(hue + command.hue * delta / Energy.SWEEP_TIME, 1.0)
	if inertia:
		_move_with_inertia(command, ship, delta)
	else:
		fall += Space.pull(position) * delta * (1.0 - frame_hold)
		# The frame falls with the ship, so it takes the ship's own fall away as the ship comes to rest in it.
		fall = fall.move_toward(Vector3.ZERO, ship.coast_slowing * frame_hold * delta)
		if boosting:
			var wanted_boost := frame + basis * Vector3(command.thrust.x * ship.max_speed, command.thrust.y * ship.max_speed,
					-ship.max_speed * ship.boost_speed)
			velocity = velocity.move_toward(wanted_boost, _thrust_against_fall(wanted_boost, ship.boost_acceleration * delta))
		elif command.thrust.length() < 0.01:
			velocity = velocity.move_toward(frame, ship.coast_slowing * delta)
		else:
			var wanted_velocity: Vector3 = frame + basis * (command.thrust * ship.max_speed)
			velocity = velocity.move_toward(wanted_velocity, _thrust_against_fall(wanted_velocity, ship.acceleration * delta))
	position += (velocity + fall) * delta

	var spin := frame_spin.length() * delta
	if spin > 0.0:
		var frame_turn := Basis(frame_spin.normalized(), spin)
		basis = frame_turn * basis
		velocity = frame + frame_turn * (velocity - frame)
	turn_rate = turn_rate.move_toward(command.turn * ship.max_turn_rate, ship.turn_acceleration * delta)
	var turned: Basis = basis \
		* Basis(Vector3.RIGHT, turn_rate.x * delta) \
		* Basis(Vector3.UP, turn_rate.y * delta) \
		* Basis(Vector3.BACK, turn_rate.z * delta)
	basis = turned.orthonormalized()


## With real inertia, the ship keeps all its speed, and the hole's pull adds to it. Thrust adds speed in its own
## direction, but only up to top speed in that direction: the afterburner's top speed while it burns.
func _move_with_inertia(command: ShipCommand, ship: Ship, delta: float) -> void:
	velocity += fall + Space.pull(position) * delta
	fall = Vector3.ZERO
	var wanted: Vector3 = basis * (command.thrust * ship.max_speed)
	var push := ship.acceleration
	if boosting:
		wanted = basis * Vector3(command.thrust.x * ship.max_speed, command.thrust.y * ship.max_speed,
				-ship.max_speed * ship.boost_speed)
		push = ship.boost_acceleration
	if wanted.length() < 0.01:
		return
	var way := wanted.normalized()
	var room := wanted.length() - velocity.dot(way)
	velocity += way * clampf(room, 0.0, push * delta)


## Thrust toward wanted first takes away the part of the fall that goes against it. Returns the change in speed
## that is left for the ship's own velocity.
func _thrust_against_fall(wanted: Vector3, change: float) -> float:
	if fall == Vector3.ZERO or wanted.length() < 0.01:
		return change
	var way := wanted.normalized()
	var against := -fall.dot(way)
	if against <= 0.0:
		return change
	var used := minf(against, change)
	fall += way * used
	return change - used


## Burns or refills the afterburner's power. The burn starts once the shield is all the way back, or at once for a
## ship that has no shield, and goes on as long as the pilot wants it.
func _burn(command: ShipCommand, ship: Ship, delta: float) -> void:
	var was_boosting := boosting
	if exhausted and power >= ship.power_after_empty:
		exhausted = false
	var wanted := command.boost and alive and not exhausted and power > 0.0
	boosting = wanted and (was_boosting or not ship.has_shield or _shield_at_back())
	spooling = wanted and not boosting
	if boosting:
		power = maxf(power - delta / ship.power_burn_time, 0.0)
		since_boost = 0.0
		if power <= 0.0:
			exhausted = true
	else:
		since_boost += delta
		if since_boost >= ship.power_refill_delay:
			power = minf(power + delta / ship.power_refill_time, 1.0)


## True when the shield is all the way at the back.
func _shield_at_back() -> bool:
	return shield_back >= PI - 0.001 and shield_front >= PI - Ship.SHIELD_ANGLE * shield - 0.001


## Moves the shield's edges toward where they belong. The edge that leads moves faster than the one that follows.
func _flow_shield(delta: float) -> void:
	var reach := Ship.SHIELD_ANGLE * shield
	var back := boosting or spooling
	var wanted_front := PI - reach if back else 0.0
	var wanted_back := PI if back else reach
	var aft := wanted_back > shield_back or wanted_front > shield_front
	var lead := Ship.SHIELD_AFT_LEAD_SPEED if back else Ship.SHIELD_LEAD_SPEED
	var follow := Ship.SHIELD_AFT_FOLLOW_SPEED if back else Ship.SHIELD_FOLLOW_SPEED
	shield_back = move_toward(shield_back, wanted_back, (lead if aft else follow) * delta)
	shield_front = move_toward(shield_front, wanted_front, (follow if aft else lead) * delta)
