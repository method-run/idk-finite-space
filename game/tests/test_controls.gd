extends SceneTree
## Checks the controller layouts and the button names without a window.
## Run from the repository root: npm test

var _failures := 0


func _init() -> void:
	_test_every_bound_action_is_registered()
	_test_six_axes_layout()
	_test_shooter_layout()
	_test_the_left_trigger_slides_up_in_the_shooter_layout()
	_test_each_layout_has_its_own_bindings()
	_test_the_dead_zone()
	_test_a_pilot_without_a_controller_does_nothing()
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
	_check(_does(_button(JOY_BUTTON_X), "roll_left"), "six axes: the left face button rolls left")
	_check(_does(_button(JOY_BUTTON_B), "roll_right"), "six axes: the right face button rolls right")
	_check(not _does(_button(JOY_BUTTON_DPAD_LEFT), "roll_left") and not _does(_button(JOY_BUTTON_DPAD_RIGHT), "roll_right"), "the D-pad does not roll")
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
	var held := {"forward": 1.0}
	var strength := func(action: String) -> float: return held.get(action, 0.0)
	var command := PlayerPilot.command_from(strength)
	_check(is_equal_approx(command.thrust.z, -1.0), "left stick up without the trigger moves forward")
	held["slide_modifier"] = 1.0
	command = PlayerPilot.command_from(strength)
	_check(is_equal_approx(command.thrust.y, 1.0) and is_zero_approx(command.thrust.z), "left stick up with the trigger held slides up")


func _test_each_layout_has_its_own_bindings() -> void:
	var six: Array = Controls.controller_bindings(Controls.Layout.SIX_AXES)["fire"]
	var shooter: Array = Controls.controller_bindings(Controls.Layout.SHOOTER)["fire"]
	var fires_on_trigger := func(bindings: Array) -> bool:
		return bindings.any(func(input: InputEvent) -> bool:
			return input is InputEventJoypadMotion and input.axis == JOY_AXIS_TRIGGER_RIGHT)
	_check(not fires_on_trigger.call(six), "in six axes, the right trigger does not fire, whatever another player uses")
	_check(fires_on_trigger.call(shooter), "in the shooter layout, the right trigger fires")


func _test_the_dead_zone() -> void:
	_check(Controls.axis_strength(0.15, 1.0) == 0.0, "a small push inside the dead zone does nothing")
	_check(Controls.axis_strength(1.0, 1.0) == 1.0, "a full push is full strength")
	_check(Controls.axis_strength(-1.0, 1.0) == 0.0, "a push the other way does nothing")
	_check(Controls.axis_strength(-1.0, -1.0) == 1.0, "a full push toward the negative side is full strength")


func _test_a_pilot_without_a_controller_does_nothing() -> void:
	var pilot := PlayerPilot.new(Seat.new())
	var command := pilot.read(null)
	_check(command.thrust == Vector3.ZERO and command.turn == Vector3.ZERO and not command.fire,
		"a player with no controller and no keyboard does not move")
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
	_check(help.contains("Square and Circle roll"), "the help names the PlayStation face buttons that roll")
	help = Controls.controller_help("xbox")
	_check(help.contains("RT forward") and help.contains("RB fires"), "the help uses Xbox names for an Xbox controller")


func _test_every_bound_action_is_registered() -> void:
	var bound: Array = Controls.keyboard_bindings().keys()
	for chosen in Controls.Layout.values():
		bound.append_array(Controls.controller_bindings(chosen).keys())
	for action: String in bound:
		_check(action in Controls.ACTIONS, "the action %s is registered" % action)
