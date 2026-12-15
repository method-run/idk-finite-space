class_name Controls
extends RefCounted
## The controller, keyboard, and mouse controls.
##
## Godot reads every controller by button position, not by button name.
## So one layout works on Xbox, PlayStation, Nintendo, Steam Deck, and generic controllers.
## Only the names on screen change: "A" on Xbox is "Cross" on PlayStation.
##
## Each player has their own controller and their own layout. strength() reads one controller,
## so that each controller drives only its own ship. Godot's input actions, from register(),
## match every controller: the world uses them for button presses, and then asks which controller pressed.

enum Layout {
	## Every axis on its own input. Sticks slide and turn, triggers move forward and back, the left and right
	## face buttons roll, and the bumpers fire.
	SIX_AXES,
	## Like a first-person shooter. The right trigger fires.
	## Hold the left trigger, and the left stick slides up and down instead of forward and back.
	SHOOTER,
}

const LAYOUT_NAMES := {
	Layout.SIX_AXES: "Six axes",
	Layout.SHOOTER: "Shooter",
}

const STICK_DEADZONE := 0.22

## The names of the buttons on each kind of controller.
const BUTTON_NAMES := {
	"xbox": {"bottom": "A", "left": "X", "right": "B", "left_bumper": "LB", "right_bumper": "RB", "left_trigger": "LT", "right_trigger": "RT", "back": "View", "start": "Menu", "top": "Y"},
	"playstation": {"bottom": "Cross", "left": "Square", "right": "Circle", "left_bumper": "L1", "right_bumper": "R1", "left_trigger": "L2", "right_trigger": "R2", "back": "Create", "start": "Options", "top": "Triangle"},
	"nintendo": {"bottom": "B", "left": "Y", "right": "A", "left_bumper": "L", "right_bumper": "R", "left_trigger": "ZL", "right_trigger": "ZR", "back": "Minus", "start": "Plus", "top": "X"},
	"steam_deck": {"bottom": "A", "left": "X", "right": "B", "left_bumper": "L1", "right_bumper": "R1", "left_trigger": "L2", "right_trigger": "R2", "back": "View", "start": "Menu", "top": "Y"},
}

const ACTIONS := [
	"forward", "back", "slide_left", "slide_right", "slide_up", "slide_down",
	"turn_left", "turn_right", "pitch_up", "pitch_down", "roll_left", "roll_right",
	"slide_modifier", "fire", "afterburner", "hue_left", "hue_right", "next_layout", "next_level", "outside_view", "curve_view",
	# The menus. "menu" opens and closes each player's menu.
	"menu", "menu_up", "menu_down", "menu_left", "menu_right", "menu_accept", "menu_back",
]

## The layout that new players start with.
static var layout := Layout.SIX_AXES

## The bindings being built, while _add_keyboard_and_mouse() or _add_controller() runs.
static var _building := {}
static var _controller_bindings := {}
static var _keyboard_bindings := {}


static func register() -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, STICK_DEADZONE)
	for bindings: Dictionary in [keyboard_bindings(), controller_bindings(layout)]:
		for action: String in bindings:
			for input: InputEvent in bindings[action]:
				input.device = -1  # any controller
				InputMap.action_add_event(action, input)


## For each action, the controller inputs that do it in the chosen layout.
static func controller_bindings(chosen: Layout) -> Dictionary:
	if not _controller_bindings.has(chosen):
		_building = {}
		_add_controller(chosen)
		_controller_bindings[chosen] = _building
	return _controller_bindings[chosen]


## For each action, the keys and mouse buttons that do it.
static func keyboard_bindings() -> Dictionary:
	if _keyboard_bindings.is_empty():
		_building = {}
		_add_keyboard_and_mouse()
		_keyboard_bindings = _building
	return _keyboard_bindings


## How strongly one player does an action, from 0 to 1: on their own controller (device, or -1 for none)
## in their own layout, and on the keyboard and mouse if with_keyboard is true.
static func strength(action: String, chosen: Layout, device: int, with_keyboard: bool) -> float:
	var strongest := 0.0
	if device >= 0:
		for input: InputEvent in controller_bindings(chosen).get(action, []):
			if input is InputEventJoypadButton:
				if Input.is_joy_button_pressed(device, input.button_index):
					strongest = 1.0
			elif input is InputEventJoypadMotion:
				strongest = maxf(strongest, axis_strength(Input.get_joy_axis(device, input.axis), input.axis_value))
	if with_keyboard:
		for input: InputEvent in keyboard_bindings().get(action, []):
			if input is InputEventKey and Input.is_physical_key_pressed(input.physical_keycode):
				strongest = 1.0
			elif input is InputEventMouseButton and Input.is_mouse_button_pressed(input.button_index):
				strongest = 1.0
	return strongest


## How strongly a stick or trigger at value pushes toward direction (-1 or 1), from 0 to 1, after the dead zone.
static func axis_strength(value: float, direction: float) -> float:
	return clampf(inverse_lerp(STICK_DEADZONE, 1.0, value * signf(direction)), 0.0, 1.0)


static func next_layout() -> void:
	use_layout((layout + 1) % Layout.size())


static func use_layout(new_layout: Layout) -> void:
	layout = new_layout
	register()


static func _add_keyboard_and_mouse() -> void:
	_add("forward", _key(KEY_W))
	_add("back", _key(KEY_S))
	_add("slide_left", _key(KEY_A))
	_add("slide_right", _key(KEY_D))
	_add("slide_up", _key(KEY_SPACE))
	_add("slide_down", _key(KEY_SHIFT))
	_add("turn_left", _key(KEY_LEFT))
	_add("turn_right", _key(KEY_RIGHT))
	_add("pitch_up", _key(KEY_UP))
	_add("pitch_down", _key(KEY_DOWN))
	_add("roll_left", _key(KEY_Q))
	_add("roll_right", _key(KEY_E))
	_add("fire", _mouse(MOUSE_BUTTON_LEFT))
	_add("fire", _key(KEY_F))
	_add("afterburner", _mouse(MOUSE_BUTTON_RIGHT))
	_add("afterburner", _key(KEY_CTRL))
	_add("hue_left", _key(KEY_Z))
	_add("hue_right", _key(KEY_X))
	_add("next_layout", _key(KEY_F1))
	_add("next_level", _key(KEY_F2))
	_add("outside_view", _key(KEY_TAB))
	_add("curve_view", _key(KEY_C))
	_add("menu", _key(KEY_ESCAPE))
	_add("menu_up", _key(KEY_UP))
	_add("menu_up", _key(KEY_W))
	_add("menu_down", _key(KEY_DOWN))
	_add("menu_down", _key(KEY_S))
	_add("menu_left", _key(KEY_LEFT))
	_add("menu_left", _key(KEY_A))
	_add("menu_right", _key(KEY_RIGHT))
	_add("menu_right", _key(KEY_D))
	_add("menu_accept", _key(KEY_ENTER))
	_add("menu_accept", _key(KEY_KP_ENTER))
	_add("menu_accept", _key(KEY_SPACE))
	_add("menu_back", _key(KEY_BACKSPACE))


static func _add_controller(chosen: Layout) -> void:
	# The same in every layout.
	_add("turn_left", _stick(JOY_AXIS_RIGHT_X, -1.0))
	_add("turn_right", _stick(JOY_AXIS_RIGHT_X, 1.0))
	_add("pitch_up", _stick(JOY_AXIS_RIGHT_Y, -1.0))
	_add("pitch_down", _stick(JOY_AXIS_RIGHT_Y, 1.0))
	# The left and right face buttons roll, by position: X and B on Xbox, Square and Circle on PlayStation.
	_add("roll_left", _button(JOY_BUTTON_X))
	_add("roll_right", _button(JOY_BUTTON_B))
	_add("slide_left", _stick(JOY_AXIS_LEFT_X, -1.0))
	_add("slide_right", _stick(JOY_AXIS_LEFT_X, 1.0))
	# The back buttons on Xbox Elite, DualSense Edge, and similar controllers.
	_add("fire", _button(JOY_BUTTON_PADDLE1))
	_add("fire", _button(JOY_BUTTON_PADDLE2))
	_add("next_layout", _button(JOY_BUTTON_BACK))
	# Click the left stick, as to sprint in many shooters.
	_add("afterburner", _button(JOY_BUTTON_LEFT_STICK))
	_add("outside_view", _button(JOY_BUTTON_Y))
	_add("curve_view", _button(JOY_BUTTON_DPAD_UP))
	# D-pad left and right sweep the colour of the ship's energy around the colour wheel.
	_add("hue_left", _button(JOY_BUTTON_DPAD_LEFT))
	_add("hue_right", _button(JOY_BUTTON_DPAD_RIGHT))
	# The menus. While a player's menu is open, the D-pad moves in it, and does not fly the ship.
	_add("menu", _button(JOY_BUTTON_START))
	_add("menu_up", _button(JOY_BUTTON_DPAD_UP))
	_add("menu_down", _button(JOY_BUTTON_DPAD_DOWN))
	_add("menu_left", _button(JOY_BUTTON_DPAD_LEFT))
	_add("menu_right", _button(JOY_BUTTON_DPAD_RIGHT))
	_add("menu_accept", _button(JOY_BUTTON_A))
	_add("menu_back", _button(JOY_BUTTON_B))

	match chosen:
		Layout.SIX_AXES:
			_add("slide_up", _stick(JOY_AXIS_LEFT_Y, -1.0))
			_add("slide_down", _stick(JOY_AXIS_LEFT_Y, 1.0))
			_add("forward", _stick(JOY_AXIS_TRIGGER_RIGHT, 1.0))
			_add("back", _stick(JOY_AXIS_TRIGGER_LEFT, 1.0))
			# The right bumper is the primary weapon. The left bumper is for a secondary weapon; until there is one, it fires the primary.
			_add("fire", _button(JOY_BUTTON_RIGHT_SHOULDER))
			_add("fire", _button(JOY_BUTTON_LEFT_SHOULDER))
		Layout.SHOOTER:
			_add("roll_left", _button(JOY_BUTTON_LEFT_SHOULDER))
			_add("roll_right", _button(JOY_BUTTON_RIGHT_SHOULDER))
			_add("fire", _button(JOY_BUTTON_A))
			_add("forward", _stick(JOY_AXIS_LEFT_Y, -1.0))
			_add("back", _stick(JOY_AXIS_LEFT_Y, 1.0))
			_add("slide_modifier", _stick(JOY_AXIS_TRIGGER_LEFT, 1.0))
			_add("fire", _stick(JOY_AXIS_TRIGGER_RIGHT, 1.0))


## The kind of controller, from the name that the controller reports.
## Returns one of the keys of BUTTON_NAMES. A controller of an unknown kind gets Xbox names.
static func controller_kind(controller_name: String) -> String:
	var lower := controller_name.to_lower()
	if lower.contains("steam deck"):
		return "steam_deck"
	for word in ["ps3", "ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"]:
		if lower.contains(word):
			return "playstation"
	for word in ["nintendo", "switch", "joy-con"]:
		if lower.contains(word):
			return "nintendo"
	return "xbox"


## The kind of the first connected controller, or "" when no controller is connected.
static func connected_kind() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return ""
	return controller_kind(Input.get_joy_name(pads[0]))


## The controls of a layout, with the button names of the given kind of controller.
static func controller_help(kind: String, chosen: Layout = layout) -> String:
	var n: Dictionary = BUTTON_NAMES.get(kind, BUTTON_NAMES["xbox"])
	var lines: Array[String] = ["Layout: %s (%s changes it)" % [LAYOUT_NAMES[chosen], n["back"]]]
	match chosen:
		Layout.SIX_AXES:
			lines.append("  left stick slides, right stick turns")
			lines.append("  %s forward, %s back, %s and %s roll" % [n["right_trigger"], n["left_trigger"], n["left"], n["right"]])
			lines.append("  %s fires, %s fires (later: second weapon)" % [n["right_bumper"], n["left_bumper"]])
		Layout.SHOOTER:
			lines.append("  left stick moves, right stick turns, %s fires" % n["right_trigger"])
			lines.append("  hold %s and the left stick slides up and down" % n["left_trigger"])
			lines.append("  %s %s or %s %s roll" % [n["left_bumper"], n["right_bumper"], n["left"], n["right"]])
	lines.append("  click the left stick for the afterburner")
	lines.append("  D-pad left and right change the colour of your energy")
	lines.append("  %s outside view, D-pad up curved or flat, %s menu" % [n["top"], n["start"]])
	return "\n".join(lines)


static func _add(action: String, input: InputEvent) -> void:
	if not _building.has(action):
		_building[action] = []
	_building[action].append(input)


static func _key(key: Key) -> InputEvent:
	var input := InputEventKey.new()
	input.physical_keycode = key
	return input


static func _button(button: JoyButton) -> InputEvent:
	var input := InputEventJoypadButton.new()
	input.button_index = button
	return input


static func _stick(axis: JoyAxis, direction: float) -> InputEvent:
	var input := InputEventJoypadMotion.new()
	input.axis = axis
	input.axis_value = direction
	return input


static func _mouse(button: MouseButton) -> InputEvent:
	var input := InputEventMouseButton.new()
	input.button_index = button
	return input
