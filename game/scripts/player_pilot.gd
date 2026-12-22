class_name PlayerPilot
extends Pilot
## Reads one player's device: their controller, or the keyboard and mouse. See PadLayout and KeyLayout.

## The player: their controller, keyboard, colour, and layout.
var seat: Seat
## The player's controller, or -1 when they have none: a keyboard player, or a player who waits for their first press.
var device: int:
	get:
		return seat.device
	set(value):
		seat.device = value
## True when this player flies with the keyboard and mouse. Any player can, but only one at a time, and then they have
## no controller.
var with_keyboard: bool:
	get:
		return seat.with_keyboard
var pad: PadLayout:
	get:
		return seat.pad
## While the player's menu is open, the ship stops and does not fire.
var menu_open := false
## The player's lock on a target. See LockOn.
var lock := LockOn.new()
## How far one pixel of mouse movement pushes the turn command.
var mouse_sensitivity := 0.08

var _mouse_moved := Vector2.ZERO
## Wheel notches not yet used up, each worth KeyLayout.WHEEL_READS reads at full strength. Up and left are negative.
var _wheel := Vector2.ZERO


func _init(for_seat: Seat = null) -> void:
	seat = for_seat if for_seat != null else Seat.new()


func _unhandled_input(event: InputEvent) -> void:
	if not with_keyboard or menu_open:
		return
	var mouse_is_captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_is_captured:
		_mouse_moved += event.relative
	elif event is InputEventMouseButton and event.pressed and mouse_is_captured and KeyLayout._is_wheel(event.button_index):
		var notches := KeyLayout.WHEEL_READS * maxf(event.factor, 1.0)
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _wheel.y -= notches
			MOUSE_BUTTON_WHEEL_DOWN: _wheel.y += notches
			MOUSE_BUTTON_WHEEL_LEFT: _wheel.x -= notches
			MOUSE_BUTTON_WHEEL_RIGHT: _wheel.x += notches
	elif event is InputEventMouseButton and event.pressed and not KeyLayout._is_wheel(event.button_index):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Goes to the next or previous starter layout, and saves it for the player's kind of controller.
func next_layout(direction := 1) -> void:
	seat.pad.step_preset(direction)
	seat.save_pad()


func read(ship: Ship) -> ShipCommand:
	if menu_open:
		_mouse_moved = Vector2.ZERO
		_wheel = Vector2.ZERO
		return ShipCommand.new()
	var keys: KeyLayout = seat.keys if with_keyboard else null
	# The mouse and the wheel add to the actions that their keyboard layout gives them, such as turn right.
	var wheel_now := _wheel.clamp(-Vector2.ONE, Vector2.ONE)
	_wheel -= wheel_now
	var mouse: Dictionary = keys.analog(_mouse_moved * mouse_sensitivity, wheel_now) if keys != null else {}
	_mouse_moved = Vector2.ZERO
	var command := command_from(func(action: String) -> float:
		return minf(Controls.strength(action, pad, device, keys) + mouse.get(action, 0.0), 1.0), pad.invert_y, pad.invert_x)
	if ship != null and ship.mirrored:
		mirror(command)
	# The lock turns the nose in the game's own directions, so it comes after the mirror.
	lock.press(Controls.strength("lock", pad, device, keys) > 0.0, ship)
	if ship != null:
		lock.check(ship)
		lock.steer(ship, command)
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
