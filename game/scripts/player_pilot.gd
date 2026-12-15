class_name PlayerPilot
extends Pilot
## Reads one player's controller, and for the first player the keyboard and mouse too. See controls.gd for the layouts.

## The player's controller, or -1 when they have none yet.
var device := -1
## The first player also flies with the keyboard and mouse.
var with_keyboard := false
var layout := Controls.layout
var invert_pitch := false
## How far one pixel of mouse movement pushes the turn command.
var mouse_sensitivity := 0.08

var _mouse_moved := Vector2.ZERO


func _init(for_device := -1, keyboard := false) -> void:
	device = for_device
	with_keyboard = keyboard


func _unhandled_input(event: InputEvent) -> void:
	if not with_keyboard:
		return
	var mouse_is_captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_is_captured:
		_mouse_moved += event.relative
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func next_layout() -> void:
	layout = (layout + 1) % Controls.Layout.size() as Controls.Layout


func read(_ship: Ship) -> ShipCommand:
	var command := command_from(func(action: String) -> float:
		return Controls.strength(action, layout, device, with_keyboard), invert_pitch)
	var up := -_mouse_moved.y * mouse_sensitivity
	command.turn.x = clampf(command.turn.x + up, -1.0, 1.0)
	command.turn.y = clampf(command.turn.y - _mouse_moved.x * mouse_sensitivity, -1.0, 1.0)
	_mouse_moved = Vector2.ZERO
	return command


## The ship command from how strongly each action is done: strength(action) is 0 to 1.
static func command_from(strength: Callable, invert := false) -> ShipCommand:
	var axis := func(negative: String, positive: String) -> float:
		return strength.call(positive) - strength.call(negative)
	var command := ShipCommand.new()
	command.thrust = Vector3(axis.call("slide_left", "slide_right"), axis.call("slide_down", "slide_up"), axis.call("forward", "back"))
	# In the shooter layout, the left trigger turns forward and back into up and down.
	if strength.call("slide_modifier") > 0.0:
		command.thrust.y = clampf(command.thrust.y - command.thrust.z, -1.0, 1.0)
		command.thrust.z = 0.0

	var right: float = axis.call("turn_left", "turn_right")
	var up: float = axis.call("pitch_down", "pitch_up")
	var roll_right: float = axis.call("roll_left", "roll_right")
	if invert:
		up = -up
	command.turn = Vector3(clampf(up, -1.0, 1.0), clampf(-right, -1.0, 1.0), clampf(-roll_right, -1.0, 1.0))
	command.fire = strength.call("fire") > 0.0
	return command
