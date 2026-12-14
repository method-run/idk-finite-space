class_name Controls
extends RefCounted
## The controller, keyboard, and mouse controls.
##
## Godot reads every controller by button position, not by button name.
## So one layout works on Xbox, PlayStation, Nintendo, Steam Deck, and generic controllers.
## Only the names on screen change: "A" on Xbox is "Cross" on PlayStation.

enum Layout {
	## Every axis on its own input. Sticks slide and turn, triggers move forward and back, the D-pad rolls,
	## and the bumpers fire, so both thumbs stay on the sticks.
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
	"xbox": {"bottom": "A", "left_bumper": "LB", "right_bumper": "RB", "left_trigger": "LT", "right_trigger": "RT", "back": "View", "start": "Menu", "top": "Y", "right_stick": "RS"},
	"playstation": {"bottom": "Cross", "left_bumper": "L1", "right_bumper": "R1", "left_trigger": "L2", "right_trigger": "R2", "back": "Create", "start": "Options", "top": "Triangle", "right_stick": "R3"},
	"nintendo": {"bottom": "B", "left_bumper": "L", "right_bumper": "R", "left_trigger": "ZL", "right_trigger": "ZR", "back": "Minus", "start": "Plus", "top": "X", "right_stick": "RS"},
	"steam_deck": {"bottom": "A", "left_bumper": "L1", "right_bumper": "R1", "left_trigger": "L2", "right_trigger": "R2", "back": "View", "start": "Menu", "top": "Y", "right_stick": "R3"},
}

const ACTIONS := [
	"forward", "back", "slide_left", "slide_right", "slide_up", "slide_down",
	"turn_left", "turn_right", "pitch_up", "pitch_down", "roll_left", "roll_right",
	"slide_modifier", "fire", "next_layout", "next_level", "outside_view", "curve_view", "release_mouse",
]

static var layout := Layout.SIX_AXES


static func register() -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, STICK_DEADZONE)
	_add_keyboard_and_mouse()
	_add_controller(layout)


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
	_add("next_layout", _key(KEY_F1))
	_add("next_level", _key(KEY_F2))
	_add("outside_view", _key(KEY_TAB))
	_add("curve_view", _key(KEY_C))
	_add("release_mouse", _key(KEY_ESCAPE))


static func _add_controller(chosen: Layout) -> void:
	# The same in every layout.
	_add("turn_left", _stick(JOY_AXIS_RIGHT_X, -1.0))
	_add("turn_right", _stick(JOY_AXIS_RIGHT_X, 1.0))
	_add("pitch_up", _stick(JOY_AXIS_RIGHT_Y, -1.0))
	_add("pitch_down", _stick(JOY_AXIS_RIGHT_Y, 1.0))
	_add("roll_left", _button(JOY_BUTTON_DPAD_LEFT))
	_add("roll_right", _button(JOY_BUTTON_DPAD_RIGHT))
	_add("slide_left", _stick(JOY_AXIS_LEFT_X, -1.0))
	_add("slide_right", _stick(JOY_AXIS_LEFT_X, 1.0))
	# The back buttons on Xbox Elite, DualSense Edge, and similar controllers.
	_add("fire", _button(JOY_BUTTON_PADDLE1))
	_add("fire", _button(JOY_BUTTON_PADDLE2))
	_add("next_layout", _button(JOY_BUTTON_BACK))
	_add("next_level", _button(JOY_BUTTON_START))
	_add("outside_view", _button(JOY_BUTTON_Y))
	_add("curve_view", _button(JOY_BUTTON_RIGHT_STICK))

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


## The controls of the current layout, with the button names of the given kind of controller.
static func controller_help(kind: String) -> String:
	var n: Dictionary = BUTTON_NAMES.get(kind, BUTTON_NAMES["xbox"])
	var lines: Array[String] = ["Layout: %s (%s changes it)" % [LAYOUT_NAMES[layout], n["back"]]]
	match layout:
		Layout.SIX_AXES:
			lines.append("  left stick slides, right stick turns")
			lines.append("  %s forward, %s back, D-pad left and right roll" % [n["right_trigger"], n["left_trigger"]])
			lines.append("  %s fires, %s fires (later: second weapon)" % [n["right_bumper"], n["left_bumper"]])
		Layout.SHOOTER:
			lines.append("  left stick moves, right stick turns, %s fires" % n["right_trigger"])
			lines.append("  hold %s and the left stick slides up and down" % n["left_trigger"])
			lines.append("  %s %s or D-pad left and right roll" % [n["left_bumper"], n["right_bumper"]])
	lines.append("  %s outside view, %s click curved or flat, %s next level" % [n["top"], n["right_stick"], n["start"]])
	return "\n".join(lines)


static func _add(action: String, input: InputEvent) -> void:
	input.device = -1  # any controller
	InputMap.action_add_event(action, input)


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
