extends SceneTree
## Checks the controller layouts and the button names without a window.
## Run from the repository root: npm test

var _failures := 0


func _init() -> void:
	_test_six_axes_layout()
	_test_shooter_layout()
	_test_the_left_trigger_slides_up_in_the_shooter_layout()
	_test_controller_kinds()
	_test_help_uses_the_names_of_the_controller()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _does(input: InputEvent, action: String) -> bool:
	return InputMap.event_is_action(input, action, true)


func _stick(axis: JoyAxis, value: float) -> InputEvent:
	var input := InputEventJoypadMotion.new()
	input.axis = axis
	input.axis_value = value
	return input


func _button(button: JoyButton) -> InputEvent:
	var input := InputEventJoypadButton.new()
	input.button_index = button
	input.pressed = true
	return input


func _test_six_axes_layout() -> void:
	Controls.use_layout(Controls.Layout.SIX_AXES)
	_check(_does(_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0), "forward"), "six axes: the right trigger moves forward")
	_check(_does(_stick(JOY_AXIS_TRIGGER_LEFT, 1.0), "back"), "six axes: the left trigger moves back")
	_check(_does(_stick(JOY_AXIS_LEFT_Y, -1.0), "slide_up"), "six axes: left stick up slides up")
	_check(_does(_stick(JOY_AXIS_LEFT_X, -1.0), "slide_left"), "six axes: left stick left slides left")
	_check(_does(_stick(JOY_AXIS_RIGHT_X, 1.0), "turn_right"), "six axes: the right stick turns")
	_check(_does(_button(JOY_BUTTON_DPAD_LEFT), "roll_left"), "six axes: D-pad left rolls left")
	_check(_does(_button(JOY_BUTTON_DPAD_RIGHT), "roll_right"), "six axes: D-pad right rolls right")
	_check(_does(_button(JOY_BUTTON_RIGHT_SHOULDER), "fire"), "six axes: the right bumper fires")
	_check(_does(_button(JOY_BUTTON_LEFT_SHOULDER), "fire"), "six axes: the left bumper fires, until there is a second weapon")
	_check(not _does(_button(JOY_BUTTON_LEFT_SHOULDER), "roll_left"), "six axes: the bumpers do not roll")
	_check(not _does(_button(JOY_BUTTON_A), "fire"), "six axes: the bottom face button is free")
	_check(_does(_button(JOY_BUTTON_DPAD_UP), "curve_view"), "D-pad up changes between the curved and flat views")
	_check(not _does(_button(JOY_BUTTON_RIGHT_STICK), "curve_view"), "a right stick click does not change the view")
	_check(not _does(_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0), "fire"), "six axes: the right trigger does not fire")


func _test_shooter_layout() -> void:
	Controls.use_layout(Controls.Layout.SHOOTER)
	_check(_does(_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0), "fire"), "shooter: the right trigger fires")
	_check(_does(_stick(JOY_AXIS_LEFT_Y, -1.0), "forward"), "shooter: left stick up moves forward")
	_check(_does(_stick(JOY_AXIS_TRIGGER_LEFT, 1.0), "slide_modifier"), "shooter: the left trigger is the slide modifier")
	_check(not _does(_stick(JOY_AXIS_TRIGGER_RIGHT, 1.0), "forward"), "shooter: the right trigger does not move forward")
	_check(_does(_button(JOY_BUTTON_LEFT_SHOULDER), "roll_left"), "shooter: the left bumper rolls left")
	Controls.next_layout()
	_check(Controls.layout == Controls.Layout.SIX_AXES, "the next layout after the last one is the first one")


func _test_the_left_trigger_slides_up_in_the_shooter_layout() -> void:
	Controls.use_layout(Controls.Layout.SHOOTER)
	var pilot := PlayerPilot.new()
	Input.action_press("forward")
	var command := pilot.read(null)
	_check(is_equal_approx(command.thrust.z, -1.0), "left stick up without the trigger moves forward")
	Input.action_press("slide_modifier")
	command = pilot.read(null)
	_check(is_equal_approx(command.thrust.y, 1.0) and is_zero_approx(command.thrust.z), "left stick up with the trigger held slides up")
	Input.action_release("forward")
	Input.action_release("slide_modifier")
	pilot.free()


func _test_controller_kinds() -> void:
	_check(Controls.controller_kind("Xbox Wireless Controller") == "xbox", "an Xbox controller is an Xbox controller")
	_check(Controls.controller_kind("DualSense Wireless Controller") == "playstation", "a DualSense is a PlayStation controller")
	_check(Controls.controller_kind("PS5 Controller") == "playstation", "a PS5 controller is a PlayStation controller")
	_check(Controls.controller_kind("PS4 Controller") == "playstation", "a PS4 controller is a PlayStation controller")
	_check(Controls.controller_kind("Nintendo Switch Pro Controller") == "nintendo", "a Switch Pro is a Nintendo controller")
	_check(Controls.controller_kind("Steam Deck") == "steam_deck", "a Steam Deck is a Steam Deck")
	_check(Controls.controller_kind("8BitDo Ultimate") == "xbox", "an unknown controller gets Xbox names")


func _test_help_uses_the_names_of_the_controller() -> void:
	Controls.use_layout(Controls.Layout.SIX_AXES)
	var help := Controls.controller_help("playstation")
	_check(help.contains("R2 forward") and help.contains("R1 fires") and help.contains("D-pad up"), "the help uses PlayStation names for a PlayStation controller")
	help = Controls.controller_help("xbox")
	_check(help.contains("RT forward") and help.contains("RB fires"), "the help uses Xbox names for an Xbox controller")
