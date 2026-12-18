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


func copy() -> ShipState:
	var state := ShipState.new()
	for property in [&"position", &"basis", &"velocity", &"fall", &"turn_rate", &"mirrored", &"alive", &"radius", &"hue",
			&"power", &"boosting", &"spooling", &"exhausted", &"since_boost", &"shield", &"laser_share", &"shield_front",
			&"shield_back", &"frame", &"frame_hold", &"frame_spin", &"inertia"]:
		state.set(property, get(property))
	return state


func forward() -> Vector3:
	return -basis.z


## Steps the ship one step, as Game.step() does: structures that moved into it push it out, then it moves, loops around
## the edges of space, slides along structures, stays in the ball, passes through the black hole's wormhole, and passes
## through the wormholes of a level inside rock, when interior gives them. ship gives the numbers: its top speed, its
## turn rate, and so on. It does not change. A dead ship does not move.
## The bolts in flight keep the share of the power that they borrow, as when the ship fires as many bolts as expire.
## So the shield's charge follows the power, as Ship.update_shield() does. The picture from the host corrects it.
func step(command: ShipCommand, ship: Ship, delta: float, structures: Structures, interior: Interior = null) -> void:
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


## Burns or refills the afterburner's power. The burn starts once the shield is all the way back, and goes on as
## long as the pilot wants it.
func _burn(command: ShipCommand, ship: Ship, delta: float) -> void:
	var was_boosting := boosting
	if exhausted and power >= ship.power_after_empty:
		exhausted = false
	var wanted := command.boost and alive and not exhausted and power > 0.0
	boosting = wanted and (was_boosting or _shield_at_back())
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
