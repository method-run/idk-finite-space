class_name Ship
extends Body
## A ship that moves and turns freely in every direction.
## The ship does not use Godot physics. This code moves it, one step at a time.

## The afterburner starts to burn.
signal afterburner_lit
## How fast every ship's bolts fly, in metres a second.
const SHOT_SPEED := 160.0

var max_speed := 45.0
## How fast the ship reaches the speed that the pilot asks for, in metres a second, each second.
## Lower is more momentum: the ship takes longer to speed up and to change direction.
var acceleration := 60.0
## How fast the ship slows down while it coasts, with no thrust, in metres a second, each second.
## It is much lower than acceleration, so that the ship drifts for a moment after the pilot lets go.
var coast_slowing := 15.0
## The afterburner: while the pilot holds it, the ship pushes forward up to this many times its top speed.
## It burns power. When the pilot lets go, the ship's momentum carries the extra speed for a moment.
var boost_speed := 2.0
var boost_acceleration := 135.0
## The ship's power that the afterburner has not spent, from 0 to 1. A full burn spends it in power_burn_time
## seconds. It refills in power_refill_time seconds, from power_refill_delay seconds after the afterburner stops.
var power := 1.0
var power_burn_time := 3.75
var power_refill_time := 4.0
var power_refill_delay := 0.75
## After the bar runs empty, the afterburner cannot burn again until the bar is this full.
var power_after_empty := 0.25
## True while the afterburner burns.
var boosting := false
## True while the pilot wants the afterburner, and the shield is still on its way to the back. The burn starts
## only once the shield is all the way back. Meanwhile the ship rumbles.
var spooling := false
## How hard the ship rumbles, from 0 to 1.
var rumble := 0.0
## The colour of the ship's energy, its bolts, shield, flame, and ribbon: a hue on the colour wheel, from 0 to 1.
## The pilot sweeps it. See Energy.
var hue := 0.0
## How hard the laser sputters, from 0 to 1: 1 while the pilot fires with almost no power, then it fades. The
## muzzle glows softly, and throws sparks. See Game._fire().
var sputter := 0.0
## The colour of the last bolt, shard, ribbon, or wall that struck the ship, and how fresh that is: 1 when it
## struck, falling to 0 over THREAT_MEMORY seconds. Bots defend against it.
var threat_hue := 0.0
var threat := 0.0
const THREAT_MEMORY := 3.0
## Where bolts leave the ship, for a ship of size 1.
const MUZZLE := Vector3(0.0, -0.5, -1.5)
## The laser sputters while its range is below this, in metres: it is not going anywhere.
const SPUTTER_RANGE := 30.0
## How fast the sputter's glow fades after the pilot lets go of fire, in seconds.
const SPUTTER_FADE := 0.3
## True from when the bar runs empty until it is full enough to burn again.
var exhausted := false
## How bright the afterburner's flame is, from 0 to 1. It follows boosting, with a short fade.
var flame := 0.0
var _since_boost := 0.0
var _flame_material: ShaderMaterial
var _sputter_material: ShaderMaterial

## The shield: a field of light on a shell around the ship. At rest it covers the front third of the ship. While
## the afterburner burns, it flows to the back, and when the burn stops it flows forward again.
## It blocks all damage that strikes the part of the shell it covers. The ship has one pool of power. The
## afterburner spends it, and the bolts in flight borrow it until they expire. The shield is the power that is
## neither spent nor borrowed. As it drains, it shrinks: it reaches SHIELD_ANGLE times its charge from the nose,
## or from the tail.
## The field is measured by its angle from the nose: 0 is the nose, and PI the tail. It has a front edge and a
## back edge. When it flows, the leading edge moves first and the other follows, so it stretches along the ship's
## sides, then gathers again. Bands of light flow across it: toward the nose while the ship fires, into the laser,
## and toward the tail while it burns, into the ribbon.
const SHIELD_ANGLE := deg_to_rad(60.0)
## How far from the ship's centre the shell of the shield is, for a ship of size 1.
const SHIELD_RADIUS := 2.0
## How many of this ship's bolts are in flight. The world counts them each step.
var bolts_in_flight := 0
## The shield's charge, from 0 to 1.
var shield := 1.0
## The share of the full power that the bolts in flight borrow, from 0 to 1.
var laser_share := 0.0
var _shield_shape := MeshInstance3D.new()
var _shield_mesh := ArrayMesh.new()
var _shield_material: ShaderMaterial
## How fast the shield's leading edge and its following edge move when it flows, in radians a second: toward
## the back, more slowly, as the afterburner spools up, and toward the front.
const SHIELD_AFT_LEAD_SPEED := PI / 0.3
const SHIELD_AFT_FOLLOW_SPEED := PI / 0.45
const SHIELD_LEAD_SPEED := PI / 0.2
const SHIELD_FOLLOW_SPEED := PI / 0.35
## The bands of light on the shield: how many to a radian, and how fast they flow, in radians a second.
const SHIELD_BANDS := 2.2
const SHIELD_FLOW_SPEED := 9.0
## The angles of the shield's front and back edges, from the nose.
var shield_front := 0.0
var shield_back := SHIELD_ANGLE
var _shield_flow := 0.0
## Radians per second.
var max_turn_rate := 2.5
var turn_acceleration := 9.0
## How far a shot goes.
var shot_range := 300.0
## Bolts per second while the pilot holds fire.
var fire_rate := 10.0
## Metres per second.
var shot_speed := SHOT_SPEED
## The damage that a full second of fire does at full strength. 1.0 destroys a body.
var damage_per_second := 1.0
## Damage to the ship is divided by this. See ShipStats.
var toughness := 1.0
## The colour of the ship's energy now. set_hue() sets it.
var shot_colour := Energy.colour(0.0)
## Seconds until the ship can fire its next bolt.
var reload := 0.0

var pilot: Pilot
var command := ShipCommand.new()
## The speed that the ship's engines give it. The ship moves at velocity plus fall.
var velocity := Vector3.ZERO
## The speed that the black hole's gravity gives the ship. The ship's brakes do not take it away: only thrust
## against it does. So a ship that coasts keeps falling.
var fall := Vector3.ZERO
## The velocity that the ship slows to while it coasts, and that its thrust adds to. Zero, except in the black hole
## level with some of Setup's ways to coast. The game sets it each step. See Game._set_frame().
var frame := Vector3.ZERO
## How much the frame takes away the hole's pull, from 0 to 1: a ship that moves with a rock, or with an orbit, falls
## with it, so it feels no pull of its own.
var frame_hold := 0.0
## How fast the frame turns: its axis, as long as its turn rate in radians a second. The ship turns with it, so that
## it keeps its facing to a rock that turns as it orbits. Zero, except with Setup.ROCKS_CARRY.
var frame_spin := Vector3.ZERO
## True when the ship keeps its speed while it coasts. See Setup.REAL_INERTIA.
var inertia := false
## True after an odd number of passes through the wormhole. The world stays the same, but the player sees it in a
## mirror, left to right, and their left and right controls swap. See PlayerView and PlayerPilot.
var mirrored := false
## The fall last shown, so that a ship far from the hole does not set it every step.
var _shown_fall := 0.0
## The hull and the wings, for the image that lingers after a fall. See FallImage.
var body_parts: Array[MeshInstance3D] = []
## The ship's radius before it shrinks in a fall.
var _full_radius := 2.0
## How big a ship is at the black sphere. The shaders have the same: FALL_SMALLEST.
const STRETCH_SMALLEST := 0.25
## How fast the ship turns around its own x, y, and z axes.
var turn_rate := Vector3.ZERO


## How big the ship is. 1 is the player's ship. Set it before the ship enters the world.
var size := 1.0
## The material of the big light that shows a player's ship in the outside view, or null.
var beacon_material: ShaderMaterial


func _init() -> void:
	radius = 2.0


func _ready() -> void:
	radius = 2.0 * size
	_full_radius = radius
	super()


func forward() -> Vector3:
	return -basis.z


func _move(delta: float) -> void:
	_burn(delta)
	_flow_shield(delta)
	if command.hue != 0.0:
		set_hue(hue + command.hue * delta / Energy.SWEEP_TIME)
	threat = move_toward(threat, 0.0, delta / THREAT_MEMORY)
	sputter = move_toward(sputter, 0.0, delta / SPUTTER_FADE)
	if _sputter_material != null:
		_sputter_material.set_shader_parameter("strength", sputter * randf_range(0.35, 0.6))
	if inertia:
		_move_with_inertia(delta)
	else:
		fall += Space.pull(position) * delta * (1.0 - frame_hold)
		# The frame falls with the ship, so it takes the ship's own fall away as the ship comes to rest in it.
		fall = fall.move_toward(Vector3.ZERO, coast_slowing * frame_hold * delta)
		if boosting:
			var wanted_boost := frame + basis * Vector3(command.thrust.x * max_speed, command.thrust.y * max_speed, -max_speed * boost_speed)
			velocity = velocity.move_toward(wanted_boost, _thrust_against_fall(wanted_boost, boost_acceleration * delta))
		elif command.thrust.length() < 0.01:
			velocity = velocity.move_toward(frame, coast_slowing * delta)
		else:
			var wanted_velocity: Vector3 = frame + basis * (command.thrust * max_speed)
			velocity = velocity.move_toward(wanted_velocity, _thrust_against_fall(wanted_velocity, acceleration * delta))
	position += (velocity + fall) * delta

	var spin := frame_spin.length() * delta
	if spin > 0.0:
		var frame_turn := Basis(frame_spin.normalized(), spin)
		basis = frame_turn * basis
		velocity = frame + frame_turn * (velocity - frame)
	turn_rate = turn_rate.move_toward(command.turn * max_turn_rate, turn_acceleration * delta)
	var turned: Basis = basis \
		* Basis(Vector3.RIGHT, turn_rate.x * delta) \
		* Basis(Vector3.UP, turn_rate.y * delta) \
		* Basis(Vector3.BACK, turn_rate.z * delta)
	basis = turned.orthonormalized()


## With real inertia, the ship keeps all its speed, and the hole's pull adds to it. Thrust adds speed in its own
## direction, but only up to top speed in that direction: the afterburner's top speed while it burns.
func _move_with_inertia(delta: float) -> void:
	velocity += fall + Space.pull(position) * delta
	fall = Vector3.ZERO
	var wanted: Vector3 = basis * (command.thrust * max_speed)
	var push := acceleration
	if boosting:
		wanted = basis * Vector3(command.thrust.x * max_speed, command.thrust.y * max_speed, -max_speed * boost_speed)
		push = boost_acceleration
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


## Burns or refills the afterburner's power, and lights the flame.
func _burn(delta: float) -> void:
	var was_boosting := boosting
	if exhausted and power >= power_after_empty:
		exhausted = false
	var wanted := command.boost and alive and not exhausted and power > 0.0
	# The burn starts once the shield is all the way back, and goes on as long as the pilot wants it.
	boosting = wanted and (was_boosting or _shield_at_back())
	spooling = wanted and not boosting
	rumble = 1.0 if spooling else move_toward(rumble, 0.0, delta * 8.0)
	_material.set_shader_parameter("rumble", rumble)
	if boosting:
		power = maxf(power - delta / power_burn_time, 0.0)
		_since_boost = 0.0
		if power <= 0.0:
			exhausted = true
	else:
		_since_boost += delta
		if _since_boost >= power_refill_delay:
			power = minf(power + delta / power_refill_time, 1.0)
	if boosting and not was_boosting:
		afterburner_lit.emit()
	flame = move_toward(flame, 1.0 if boosting else 0.0, delta * 6.0)
	if _flame_material != null:
		_flame_material.set_shader_parameter("strength", flame * randf_range(1.2, 1.8))
		_flame_material.set_shader_parameter("velocity", velocity)


## Notes that energy of a hue struck the ship.
func note_threat(of_hue: float) -> void:
	threat_hue = of_hue
	threat = 1.0


## Changes the colour of the ship's energy: its shots, its shield, and its flame.
func set_hue(new_hue: float) -> void:
	hue = fposmod(new_hue, 1.0)
	shot_colour = Energy.colour(hue)
	if _flame_material != null:
		_flame_material.set_shader_parameter("colour", shot_colour)
	if _shield_material != null:
		_shield_material.set_shader_parameter("colour", shot_colour)
	if _sputter_material != null:
		_sputter_material.set_shader_parameter("colour", shot_colour)


## How far the laser reaches now: its full range times the power not spent. Borrowed power does not count, so
## holding fire never shortens it. With no power, the laser does not fire.
func laser_range() -> float:
	return shot_range * power


## How many bolts are in flight when the laser fires without a stop: its full power.
func full_laser_in_flight() -> float:
	return fire_rate * shot_range / shot_speed


## Works out the shield's charge: the power less what the bolts in flight borrow, and draws it.
## Holding fire takes it to nothing at any power, as the laser reaches only as far as the power allows.
## The shield flows between the front and the back as the ship steps.
func update_shield() -> void:
	laser_share = clampf(bolts_in_flight / full_laser_in_flight(), 0.0, 1.0)
	shield = clampf(power - laser_share, 0.0, 1.0) if alive else 0.0
	_draw_shield()


## True when the shield is all the way at the back.
func _shield_at_back() -> bool:
	return shield_back >= PI - 0.001 and shield_front >= PI - shield_angle() - 0.001


## The shield's reach now, from the nose or the tail, in radians.
func shield_angle() -> float:
	return SHIELD_ANGLE * shield


## True when the shield blocks damage that comes from from_direction: the way from the ship toward where it
## comes from.
func shield_blocks(from_direction: Vector3) -> bool:
	if shield < 0.01 or shield_back - shield_front < 0.01:
		return false
	# Vectors are single precision, so straight behind can come out a hair over PI, past the shield's back edge.
	var from_nose := minf(from_direction.normalized().angle_to(forward()), PI)
	return from_nose >= shield_front and from_nose <= shield_back


## Moves the shield's edges toward where they belong. The edge that leads moves faster than the one that follows.
## The bands flow toward the tail while the afterburner burns, toward the nose while the ship fires, and slowly
## at rest.
func _flow_shield(delta: float) -> void:
	var reach := shield_angle()
	var back := boosting or spooling
	var wanted_front := PI - reach if back else 0.0
	var wanted_back := PI if back else reach
	var aft := wanted_back > shield_back or wanted_front > shield_front
	var lead := SHIELD_AFT_LEAD_SPEED if back else SHIELD_LEAD_SPEED
	var follow := SHIELD_AFT_FOLLOW_SPEED if back else SHIELD_FOLLOW_SPEED
	shield_back = move_toward(shield_back, wanted_back, (lead if aft else follow) * delta)
	shield_front = move_toward(shield_front, wanted_front, (follow if aft else lead) * delta)
	var flow := 0.15
	if boosting or spooling:
		flow = 1.0
	elif command.fire:
		flow = -1.0
	_shield_flow += flow * SHIELD_FLOW_SPEED * delta


## Builds the shield's shell again, each step, as it flows. The mesh is shared with the ship's copies, so they
## all change with it. The rim of the field is bright, its middle faint, and bands of light flow across it.
func _draw_shield() -> void:
	_shield_mesh.clear_surfaces()
	var width := shield_back - shield_front
	if width < 0.02 or not alive:
		return
	if _shield_corners.is_empty():
		_make_shield_tables()
	var points := PackedVector3Array()
	var shades := PackedColorArray()
	points.resize((SHIELD_RINGS + 1) * SHIELD_SEGMENTS)
	shades.resize(points.size())
	# The bands show strongly while the field pours into the laser or the ribbon, and faintly at rest.
	var flowing := 0.3 if boosting or spooling or command.fire else 0.08
	var reach := SHIELD_RADIUS * size
	var at := 0
	for ring in SHIELD_RINGS + 1:
		var along := float(ring) / SHIELD_RINGS
		var theta := shield_front + width * along
		# An edge at the nose or the tail is no edge: the field closes there.
		var front_rim := 0.0 if shield_front < 0.02 else pow(1.0 - along, 4.0)
		var back_rim := 0.0 if shield_back > PI - 0.02 else pow(along, 4.0)
		var band := 0.5 + 0.5 * sin(theta * SHIELD_BANDS * TAU - _shield_flow)
		var shade := clampf(0.02 + 0.98 * maxf(front_rim, back_rim) + flowing * band, 0.0, 1.0)
		var colour := Color(shade, shade, shade)
		var across := sin(theta) * reach
		var back := -cos(theta) * reach
		for segment in SHIELD_SEGMENTS:
			var round_point := _shield_round[segment]
			points[at] = Vector3(round_point.x * across, round_point.y * across, back)
			shades[at] = colour
			at += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_INDEX] = _shield_corners
	_shield_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## The shield's shell is SHIELD_RINGS + 1 rings of SHIELD_SEGMENTS points. These tables do not change: the points
## around one ring, and the corners of the shell's triangles. Every ship shares them.
const SHIELD_RINGS := 12
const SHIELD_SEGMENTS := 24
static var _shield_round := PackedVector2Array()
static var _shield_corners := PackedInt32Array()


static func _make_shield_tables() -> void:
	for segment in SHIELD_SEGMENTS:
		var phi := TAU * segment / SHIELD_SEGMENTS
		_shield_round.append(Vector2(cos(phi), sin(phi)))
	for ring in SHIELD_RINGS:
		for segment in SHIELD_SEGMENTS:
			var a := ring * SHIELD_SEGMENTS + segment
			var b := ring * SHIELD_SEGMENTS + (segment + 1) % SHIELD_SEGMENTS
			_shield_corners.append_array([a, a + SHIELD_SEGMENTS, b, b, a + SHIELD_SEGMENTS, b + SHIELD_SEGMENTS])


## Tells the shaders how far the ship has fallen into the black hole, so that others see it stretch into a cone that
## points at the hole, and shrink. See noodle_fall_stretch() in the shaders.
func show_motion() -> void:
	super()
	var fall_amount := 0.0
	if Space.hole_strength > 0.0 and alive:
		fall_amount = BlackHole.stretch_at(position.length())
	if fall_amount == _shown_fall and fall_amount == 0.0:
		return
	_shown_fall = fall_amount
	# The ship's ball for hits shrinks with its picture. The cone's tip is only a picture, and cannot be hit.
	radius = _full_radius * lerpf(1.0, STRETCH_SMALLEST, fall_amount)
	var cone := fall_amount * maxf(position.length() - BlackHole.RADIUS, 0.0) * 0.8
	for material: ShaderMaterial in [_material, _flame_material, _sputter_material, _shield_material, beacon_material]:
		if material != null:
			material.set_shader_parameter("fall", fall_amount)
			material.set_shader_parameter("fall_centre", position)
			material.set_shader_parameter("fall_length", cone)
			material.set_shader_parameter("fall_reach", radius)


## A tougher ship takes less from each hit. See ShipStats.
func take_damage(amount: float) -> bool:
	return super(amount / maxf(toughness, 0.01))


func _respawn() -> void:
	super()
	velocity = Vector3.ZERO
	fall = Vector3.ZERO
	mirrored = false
	turn_rate = Vector3.ZERO
	power = 1.0
	boosting = false
	exhausted = false
	flame = 0.0


func _build_shape(shape_material: Material) -> void:
	var hull := MeshInstance3D.new()
	var hull_mesh := PrismMesh.new()
	hull_mesh.size = Vector3(1.2, 3.0, 0.6) * size
	hull.mesh = hull_mesh
	hull.rotation.x = -PI / 2.0  # point the tip forward
	hull.material_override = shape_material
	add_child(hull)
	body_parts.append(hull)

	var wings := MeshInstance3D.new()
	var wings_mesh := BoxMesh.new()
	wings_mesh.size = Vector3(3.6, 0.12, 1.0) * size
	wings.mesh = wings_mesh
	wings.position.z = 0.8 * size
	wings.material_override = shape_material
	add_child(wings)
	body_parts.append(wings)

	# The afterburner's flame: a cone behind the ship that glows while it burns. Its material is shared with the
	# ship's copies, so they all burn together.
	var flame_shape := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.4 * size
	cone.height = 2.6 * size
	flame_shape.mesh = cone
	flame_shape.rotation.x = PI / 2.0  # point the tip back
	flame_shape.position.z = (1.3 + 1.3) * size
	_flame_material = Looks.glow(shot_colour, 0.0)
	flame_shape.material_override = _flame_material
	add_child(flame_shape)

	# The laser's sputter: a soft glow at the muzzle, while the pilot fires with almost no power.
	var sputter_shape := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.6 * size
	ball.height = 1.2 * size
	ball.radial_segments = 12
	ball.rings = 6
	sputter_shape.mesh = ball
	sputter_shape.position = MUZZLE * size
	_sputter_material = Looks.glow(shot_colour, 0.0)
	sputter_shape.material_override = _sputter_material
	add_child(sputter_shape)

	# The shield's shell. Its mesh is built by _draw_shield(), in the ship's own space.
	_shield_shape.mesh = _shield_mesh
	_shield_material = Looks.glow(shot_colour, 0.3)
	_shield_shape.material_override = _shield_material
	add_child(_shield_shape)
	_draw_shield()
