class_name FallImage
extends Node3D
## The image of a ship that lingers at the black sphere after the ship goes through the wormhole. Seen from outside,
## a falling ship never quite crosses the black sphere: its image slows, reddens, and fades there. So for a moment
## after the ship has gone, others see its stretched image shrink into the hole and fade.

## How long the image lingers, in seconds.
const LINGER := 1.0

var _material := Looks.solid(Color.WHITE)
var _age := LINGER


## Copies the ship's hull and wings, in its colour, and its far model. The world draws it in every view, and its copies
## far from the camera show the far model, as the ship's do.
func _init(ship: Ship) -> void:
	_material.set_shader_parameter("albedo", ship.colour)
	for part in ship.body_parts + ship.far_parts:
		var copy := part.duplicate() as MeshInstance3D
		copy.material_override = _material
		add_child(copy)
	visible = false


## Starts the image where the ship is now, as it touches the black sphere.
func start(ship: Ship) -> void:
	transform = ship.transform
	_age = 0.0
	visible = true
	_material.set_shader_parameter("albedo", ship.colour)
	_material.set_shader_parameter("fall", 1.0)
	_material.set_shader_parameter("fall_centre", ship.position)
	_material.set_shader_parameter("fall_length", 0.0)
	_material.set_shader_parameter("fall_reach", ship.radius)
	_show()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age >= LINGER:
		visible = false
		return
	_show()


func _show() -> void:
	_material.set_shader_parameter("fall_fade", _age / LINGER)
