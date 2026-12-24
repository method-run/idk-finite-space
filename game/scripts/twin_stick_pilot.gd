class_name TwinStickPilot
extends PlayerPilot
## A player's controls in a top-down level: two sticks, the same for every player. They do not change the player's 3D
## layout. See TopDown.
## - Left stick: move. The ship speeds up toward the stick's way, up to its top speed. When the stick is let go, the
##   engines brake, and the ship stops in under a second.
## - Right stick: aim. The ship turns to face the stick's way. Pushed far, the stick fires too. A smaller push only
##   aims, so that the player can turn their shield without firing, as firing borrows the shield's power.
## - The player's own fire, afterburner, and colour buttons work as in 3D. RT fires and LT burns the afterburner too,
##   when the player's layout does not use them for fire, the afterburner, or colour.
## - Keyboard and mouse: WASD moves, as the left stick. The arrow keys aim and fire, as the right stick pushed far. Or
##   the ship faces the mouse pointer, and the left mouse button fires. Shift or Space burns the afterburner. The
##   player's own keys for fire, afterburner, and colour work too.
## The afterburner pushes the ship the way its nose points. So while it burns, the ship turns to the way that it moves,
## and its ribbon or cube tail trails behind it.
##
## In Snake, the ship always flies forward, and either stick steers it: the ship turns to the way of the stick that is
## pushed further. So a player can steer with the hand that they like, and a stick that rests never bends the turn.
## WASD and the arrow keys steer too, and so does the mouse, from when it moves. The afterburner works as above. Fire
## and colour do nothing. See Snake.

## A push of the right stick past this fires. A smaller push only aims.
const FIRE_FROM := 0.75
## The keys that move the ship, by their place on the keyboard: the same places on every keyboard.
const MOVE_KEYS := {KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK, KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT}
## The keys that aim and fire, as the right stick pushed far.
const AIM_KEYS := {KEY_UP: Vector3.FORWARD, KEY_DOWN: Vector3.BACK, KEY_LEFT: Vector3.LEFT, KEY_RIGHT: Vector3.RIGHT}
## The keys that burn the afterburner.
const BOOST_KEYS: Array[Key] = [KEY_SHIFT, KEY_SPACE]
## The actions that may use a trigger. When none does, the trigger fires or burns. See _free_trigger().
const TRIGGER_ACTIONS: Array[String] = ["fire", "afterburner", "hue_left", "hue_right"]

## Where the mouse pointer is on the plane: a Callable that gives a Vector3, or null when the pointer is off the view.
## TopDownView gives it.
var mouse_point := Callable()
## The way from a point on the plane to the mouse pointer, as the players see it: a Callable that takes the point and
## gives a way on the plane, or null when the pointer is off the view. When it is set, the ship aims with it, not with
## mouse_point. TopDownView gives it.
var mouse_way := Callable()
## True while the mouse aims: from when it moves until the right stick or the arrow keys aim.
var _aim_with_mouse := false


func _init(for_seat: Seat = null) -> void:
	super(for_seat)


## The mouse aims: it moves the pointer, and the ship faces the pointer. In a top-down level the game does not take the
## pointer, as it does in 3D.
func _unhandled_input(event: InputEvent) -> void:
	if with_keyboard and not menu_open and event is InputEventMouseMotion:
		_aim_with_mouse = true


func read(ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	if menu_open or ship == null:
		return command
	var keys: KeyLayout = seat.keys if with_keyboard else null
	var move := _on_plane((_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y) + _keys_way(MOVE_KEYS)).limit_length(1.0))
	var aim := _on_plane((_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y) + _keys_way(AIM_KEYS)).limit_length(1.0))
	if Snake.active():
		return _steer_snake(ship, command, move, aim, keys)
	var stick_fires := aim.length() >= FIRE_FROM
	if aim.length() > 0.0:
		_aim_with_mouse = false
	else:
		aim = _mouse_way(ship)
	var mouse_fires := with_keyboard and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	command.fire = stick_fires or mouse_fires or _strength("fire", keys) > 0.0 or _free_trigger(JOY_AXIS_TRIGGER_RIGHT) > 0.0
	command.boost = _boosts(keys)
	command.hue = _strength("hue_right", keys) - _strength("hue_left", keys)
	# The afterburner pushes the ship the way its nose points, so while it can burn, the ship faces the way that it
	# moves. An afterburner out of power can not burn, so the right stick aims then.
	var facing := aim
	if command.boost and not ship.exhausted:
		facing = move
	command.turn.y = TopDown.turn_toward(ship, facing)
	command.thrust = TopDown.thrust_along(ship, move) if move.length() > 0.0 else TopDown.brake(ship)
	return command


## In Snake: the ship turns to the way of the stick that is pushed further, left or right, with WASD as the left stick
## and the arrow keys as the right one. With neither, it turns to the mouse pointer, once the mouse moves, or it flies
## straight on. It always flies forward. Game holds every command to that: see Snake.hold_to_rules().
func _steer_snake(ship: Ship, command: ShipCommand, left: Vector3, right: Vector3, keys: KeyLayout) -> ShipCommand:
	var way := left if left.length() >= right.length() else right
	if way.length() > 0.0:
		_aim_with_mouse = false
	else:
		way = _mouse_way(ship)
	command.boost = _boosts(keys)
	command.turn.y = TopDown.turn_toward(ship, way)
	command.thrust = Vector3.FORWARD
	return command


## The way from the ship to the mouse pointer, while the mouse aims, or zero.
func _mouse_way(ship: Ship) -> Vector3:
	if not _aim_with_mouse:
		return Vector3.ZERO
	if mouse_way.is_valid():
		var way: Variant = mouse_way.call(ship.position)
		return TopDown.flat(way as Vector3) if way != null else Vector3.ZERO
	if mouse_point.is_valid():
		var pointer: Variant = mouse_point.call()
		# The way on the screen, not across an edge: the ship points at the pointer as the player sees them.
		return TopDown.flat((pointer as Vector3) - ship.position) if pointer != null else Vector3.ZERO
	return Vector3.ZERO


## True while the player holds the afterburner: their own afterburner input, the left trigger when their layout leaves
## it free, Shift, or Space.
func _boosts(keys: KeyLayout) -> bool:
	return _strength("afterburner", keys) > 0.0 or _free_trigger(JOY_AXIS_TRIGGER_LEFT) > 0.0 or _boost_key()


## The controls, for the player's menu.
static func help(seat: Seat) -> String:
	if Snake.active():
		return _snake_help(seat)
	var lines: Array[String] = []
	if seat.device >= 0:
		lines.append("Controller: left stick moves. Right stick aims, and fires when pushed far. Fire: {rt}, %s. Afterburner: {lt}, %s. Colour: %s." % [
				_pad_names(seat, "fire"), _pad_names(seat, "afterburner"), _pad_names(seat, "hue")])
	if seat.with_keyboard and seat.keys != null:
		lines.append("Keyboard: WASD moves. The arrow keys aim and fire, or the mouse aims. Fire: left button, %s. Afterburner: Shift, Space, %s. Colour: %s / %s." % [
				seat.keys.names_of("fire"), seat.keys.names_of("afterburner"), seat.keys.names_of("hue_left"),
				seat.keys.names_of("hue_right")])
	return "\n".join(lines)


## The controls in Snake, for the player's menu.
static func _snake_help(seat: Seat) -> String:
	var lines: Array[String] = ["Snake: you always fly forward. Your afterburner speeds you up and lays your tail. Any tail destroys a ship that touches it."]
	if seat.device >= 0:
		lines.append("Controller: either stick steers. Afterburner: {lt}, %s." % _pad_names(seat, "afterburner"))
	if seat.with_keyboard and seat.keys != null:
		lines.append("Keyboard: WASD, the arrow keys, or the mouse steers. Afterburner: Shift, Space, %s." % seat.keys.names_of("afterburner"))
	return "\n".join(lines)


## The inputs of a group in the player's controller layout, as words with icons, such as "{rb}, {lb}". See
## PadLayout.word_of().
static func _pad_names(seat: Seat, group: String) -> String:
	var names: Array[String] = []
	for binding: Array in seat.pad.groups.get(group, []):
		names.append(" / ".join(binding.map(func(input: String) -> String: return PadLayout.word_of(input, seat.controller_kind()))))
	return ", ".join(names) if not names.is_empty() else "none"


## How strongly the player does an action, on their controller and their keyboard, from 0 to 1.
func _strength(action: String, keys: KeyLayout) -> float:
	return Controls.strength(action, pad, device, keys)


## A way on the screen as a way on the plane. In a strip level the screen shows the plane turned. See Strip.
static func _on_plane(screen_way: Vector3) -> Vector3:
	if not Strip.active():
		return screen_way
	return Strip.from_screen(Vector2(screen_way.x, screen_way.z))


## A stick's push as a way on the screen: right is +x and up is -z. In the Arena, that is the way on the plane too. Its length is how far past the dead
## zone the stick is pushed, from 0 to 1.
func _stick(x_axis: JoyAxis, y_axis: JoyAxis) -> Vector3:
	if device < 0:
		return Vector3.ZERO
	var push := Vector2(Input.get_joy_axis(device, x_axis), Input.get_joy_axis(device, y_axis))
	var amount := clampf(inverse_lerp(Controls.STICK_DEADZONE, 1.0, push.length()), 0.0, 1.0)
	if amount <= 0.0:
		return Vector3.ZERO
	push = push.normalized() * amount
	return Vector3(push.x, 0.0, push.y)


## The way on the screen that the keyboard player holds with these keys: WASD or the arrow keys.
func _keys_way(keys: Dictionary) -> Vector3:
	var way := Vector3.ZERO
	if not with_keyboard:
		return way
	for key: Key in keys:
		if Input.is_physical_key_pressed(key):
			way += keys[key]
	return way.normalized()


func _boost_key() -> bool:
	if not with_keyboard:
		return false
	for key in BOOST_KEYS:
		if Input.is_physical_key_pressed(key):
			return true
	return false


## How far a trigger is pulled, from 0 to 1, when the player's layout leaves it free in a top-down level: in the 3D
## layouts, only forward and back may use it then, and a top-down level has neither. 0 when the layout uses it.
func _free_trigger(axis: JoyAxis) -> float:
	if device < 0:
		return 0.0
	for action in TRIGGER_ACTIONS:
		for input in pad.events_of(action):
			if input is InputEventJoypadMotion and input.axis == axis:
				return 0.0
	return Controls.axis_strength(Input.get_joy_axis(device, axis), 1.0)
