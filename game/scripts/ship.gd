class_name Ship
extends Body
## A ship that moves and turns freely in every direction.
## The ship does not use Godot physics. This code moves it, one step at a time.

## How fast every ship's bolts fly, in metres a second.
const SHOT_SPEED := 160.0

var max_speed := 30.0
## How fast the ship reaches the speed that the pilot asks for, in metres a second, each second.
## Lower is more momentum: the ship takes longer to speed up and to change direction.
var acceleration := 40.0
## How fast the ship slows down while it coasts, with no thrust, in metres a second, each second.
## It is much lower than acceleration, so that the ship drifts for a moment after the pilot lets go.
var coast_slowing := 10.0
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
	if command.thrust.length() < 0.01:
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


func _respawn() -> void:
	super()
	velocity = Vector3.ZERO
	turn_rate = Vector3.ZERO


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
