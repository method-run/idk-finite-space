class_name Ship
extends Body
## A ship that moves and turns freely in every direction.
## The ship does not use Godot physics. This code moves it, one step at a time.

## The afterburner starts to burn.
signal afterburner_lit
## How fast every ship's bolts fly, in metres a second.
const SHOT_SPEED := 160.0

var max_speed := 30.0
## How fast the ship reaches the speed that the pilot asks for, in metres a second, each second.
## Lower is more momentum: the ship takes longer to speed up and to change direction.
var acceleration := 40.0
## How fast the ship slows down while it coasts, with no thrust, in metres a second, each second.
## It is much lower than acceleration, so that the ship drifts for a moment after the pilot lets go.
var coast_slowing := 10.0
## The afterburner: while the pilot holds it, the ship pushes forward up to this many times its top speed.
## It burns stamina. When the pilot lets go, the ship's momentum carries the extra speed for a moment.
var boost_speed := 2.0
var boost_acceleration := 90.0
## Stamina, from 0 to 1. A full bar burns for stamina_burn_time seconds, and refills in stamina_refill_time
## seconds, from stamina_refill_delay seconds after the afterburner stops.
var stamina := 1.0
var stamina_burn_time := 2.5
var stamina_refill_time := 4.0
var stamina_refill_delay := 0.75
## After the bar runs empty, the afterburner cannot burn again until the bar is this full.
var stamina_after_empty := 0.25
## True while the afterburner burns.
var boosting := false
## True from when the bar runs empty until it is full enough to burn again.
var exhausted := false
## How bright the afterburner's flame is, from 0 to 1. It follows boosting, with a short fade.
var flame := 0.0
var _since_boost := 0.0
var _flame_material: ShaderMaterial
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
var shot_colour := Color(0.4, 1.0, 0.5)
## Seconds until the ship can fire its next bolt.
var reload := 0.0

var pilot: Pilot
var command := ShipCommand.new()
var velocity := Vector3.ZERO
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
	super()


func forward() -> Vector3:
	return -basis.z


func _move(delta: float) -> void:
	_burn(delta)
	if boosting:
		var wanted_boost := basis * Vector3(command.thrust.x * max_speed, command.thrust.y * max_speed, -max_speed * boost_speed)
		velocity = velocity.move_toward(wanted_boost, boost_acceleration * delta)
	elif command.thrust.length() < 0.01:
		velocity = velocity.move_toward(Vector3.ZERO, coast_slowing * delta)
	else:
		var wanted_velocity: Vector3 = basis * (command.thrust * max_speed)
		velocity = velocity.move_toward(wanted_velocity, acceleration * delta)
	position += velocity * delta

	turn_rate = turn_rate.move_toward(command.turn * max_turn_rate, turn_acceleration * delta)
	var turned: Basis = basis \
		* Basis(Vector3.RIGHT, turn_rate.x * delta) \
		* Basis(Vector3.UP, turn_rate.y * delta) \
		* Basis(Vector3.BACK, turn_rate.z * delta)
	basis = turned.orthonormalized()


## Burns or refills the afterburner's stamina, and lights the flame.
func _burn(delta: float) -> void:
	var was_boosting := boosting
	if exhausted and stamina >= stamina_after_empty:
		exhausted = false
	boosting = command.boost and alive and not exhausted and stamina > 0.0
	if boosting:
		stamina = maxf(stamina - delta / stamina_burn_time, 0.0)
		_since_boost = 0.0
		if stamina <= 0.0:
			exhausted = true
	else:
		_since_boost += delta
		if _since_boost >= stamina_refill_delay:
			stamina = minf(stamina + delta / stamina_refill_time, 1.0)
	if boosting and not was_boosting:
		afterburner_lit.emit()
	flame = move_toward(flame, 1.0 if boosting else 0.0, delta * 6.0)
	if _flame_material != null:
		_flame_material.set_shader_parameter("strength", flame * randf_range(1.2, 1.8))
		_flame_material.set_shader_parameter("velocity", velocity)


## Changes the ship's colour, and its flame's.
func set_colour(new_colour: Color) -> void:
	super(new_colour)
	if _flame_material != null:
		_flame_material.set_shader_parameter("colour", Palette.shots(new_colour))


func _respawn() -> void:
	super()
	velocity = Vector3.ZERO
	turn_rate = Vector3.ZERO
	stamina = 1.0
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

	var wings := MeshInstance3D.new()
	var wings_mesh := BoxMesh.new()
	wings_mesh.size = Vector3(3.6, 0.12, 1.0) * size
	wings.mesh = wings_mesh
	wings.position.z = 0.8 * size
	wings.material_override = shape_material
	add_child(wings)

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
	_flame_material = Looks.glow(Palette.shots(colour), 0.0)
	flame_shape.material_override = _flame_material
	add_child(flame_shape)
