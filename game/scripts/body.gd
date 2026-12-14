class_name Body
extends Node3D
## Anything that a beam can hit: a ship or a target drone.
## A body is a ball for hits. Its shape on screen can be anything.

var radius := 1.5
var colour := Color.ORANGE
var respawn_delay := 2.0

var health := 1.0
var alive := true
## Where the body starts, and where it comes back after it is destroyed.
var home := Vector3.ZERO
## 1.0 when a beam hits the body, then it fades to 0.0.
var hit_glow := 0.0

var _respawn_in := 0.0
var _material := Looks.solid(Color.WHITE)


func _ready() -> void:
	home = position
	_material.set_shader_parameter("albedo", colour)
	_build_shape(_material)
	_show_glow()


## Returns true when this damage destroys the body.
func take_damage(amount: float) -> bool:
	if not alive:
		return false
	hit_glow = 1.0
	health -= amount
	if health > 0.0:
		return false
	alive = false
	visible = false
	_respawn_in = respawn_delay
	return true


func step(delta: float) -> void:
	hit_glow = move_toward(hit_glow, 0.0, delta * 4.0)
	_show_glow()
	if alive:
		_move(delta)
		return
	_respawn_in -= delta
	if _respawn_in <= 0.0:
		_respawn()


func _respawn() -> void:
	position = home
	health = 1.0
	alive = true
	visible = true


func _show_glow() -> void:
	_material.set_shader_parameter("emission", colour.lerp(Color.WHITE, hit_glow))
	_material.set_shader_parameter("emission_energy", 0.2 + 2.0 * hit_glow)


func _build_shape(_shape_material: Material) -> void:
	pass


func _move(_delta: float) -> void:
	pass
