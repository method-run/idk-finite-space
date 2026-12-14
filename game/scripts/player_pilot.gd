class_name PlayerPilot
extends Pilot
## Reads the controller, the keyboard, and the mouse. See controls.gd for the layouts.

var invert_pitch := false
## How far one pixel of mouse movement pushes the turn command.
var mouse_sensitivity := 0.08

var _mouse_moved := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	var mouse_is_captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_is_captured:
		_mouse_moved += event.relative
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("next_layout"):
		Controls.next_layout()


func read(_ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	command.thrust = Vector3(
		Input.get_axis("slide_left", "slide_right"),
		Input.get_axis("slide_down", "slide_up"),
		Input.get_axis("forward", "back"))
	# In the shooter layout, the left trigger turns forward and back into up and down.
	if Input.is_action_pressed("slide_modifier"):
		command.thrust.y = clampf(command.thrust.y - command.thrust.z, -1.0, 1.0)
		command.thrust.z = 0.0

	var right: float = Input.get_axis("turn_left", "turn_right")
	var up: float = Input.get_axis("pitch_down", "pitch_up")
	var roll_right: float = Input.get_axis("roll_left", "roll_right")
	if invert_pitch:
		up = -up
	right += _mouse_moved.x * mouse_sensitivity
	up -= _mouse_moved.y * mouse_sensitivity
	_mouse_moved = Vector2.ZERO

	command.turn = Vector3(
		clampf(up, -1.0, 1.0),
		clampf(-right, -1.0, 1.0),
		clampf(-roll_right, -1.0, 1.0))
	command.fire = Input.is_action_pressed("fire")
	return command
