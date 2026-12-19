class_name PlayerPilot
extends Pilot
## Reads one player's controller, and for the first player the keyboard and mouse too. See controls.gd for the layouts.

## The player: their controller, keyboard, colour, and layout.
var seat: Seat
## The player's controller, or -1 when they have none yet.
var device: int:
	get:
		return seat.device
	set(value):
		seat.device = value
## The first player also flies with the keyboard and mouse.
var with_keyboard: bool:
	get:
		return seat.with_keyboard
var pad: PadLayout:
	get:
		return seat.pad
## While the player's menu is open, the ship stops and does not fire.
var menu_open := false
## How far one pixel of mouse movement pushes the turn command.
var mouse_sensitivity := 0.08

var _mouse_moved := Vector2.ZERO


func _init(for_seat: Seat = null) -> void:
	seat = for_seat if for_seat != null else Seat.new()


func _unhandled_input(event: InputEvent) -> void:
	if not with_keyboard or menu_open:
		return
	var mouse_is_captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_is_captured:
		_mouse_moved += event.relative
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Goes to the next or previous starter layout, and saves it for the player's kind of controller.
func next_layout(direction := 1) -> void:
	seat.pad.step_preset(direction)
	seat.save_pad()


func read(ship: Ship) -> ShipCommand:
	if menu_open:
		_mouse_moved = Vector2.ZERO
		return ShipCommand.new()
	var command := command_from(func(action: String) -> float:
		return Controls.strength(action, pad, device, with_keyboard), pad.invert_y, pad.invert_x)
	var up := -_mouse_moved.y * mouse_sensitivity * (-1.0 if pad.invert_y else 1.0)
	var right := _mouse_moved.x * mouse_sensitivity * (-1.0 if pad.invert_x else 1.0)
	command.turn.x = clampf(command.turn.x + up, -1.0, 1.0)
	command.turn.y = clampf(command.turn.y - right, -1.0, 1.0)
	_mouse_moved = Vector2.ZERO
	if ship != null and ship.mirrored:
		mirror(command)
	return command


## Swaps left and right in a command, for a player who sees the world in a mirror: slides, turns, and rolls.
## Up, down, forward, back, and pitch stay.
static func mirror(command: ShipCommand) -> void:
	command.thrust.x = -command.thrust.x
	command.turn.y = -command.turn.y
	command.turn.z = -command.turn.z


## The ship command from how strongly each action is done: strength(action) is 0 to 1. invert_y and invert_x
## turn the look the other way, up and down or left and right.
static func command_from(strength: Callable, invert_y := false, invert_x := false) -> ShipCommand:
	var axis := func(negative: String, positive: String) -> float:
		return strength.call(positive) - strength.call(negative)
	var command := ShipCommand.new()
	command.thrust = Vector3(axis.call("slide_left", "slide_right"), axis.call("slide_down", "slide_up"), axis.call("forward", "back"))

	var right: float = axis.call("turn_left", "turn_right")
	var up: float = axis.call("pitch_down", "pitch_up")
	var roll_right: float = axis.call("roll_left", "roll_right")
	if invert_y:
		up = -up
	if invert_x:
		right = -right
	command.turn = Vector3(clampf(up, -1.0, 1.0), clampf(-right, -1.0, 1.0), clampf(-roll_right, -1.0, 1.0))
	command.fire = strength.call("fire") > 0.0
	command.boost = strength.call("afterburner") > 0.0
	command.hue = strength.call("hue_right") - strength.call("hue_left")
	return command
