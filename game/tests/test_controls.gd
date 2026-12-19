extends SceneTree
## Checks the controller layouts and the button names without a window.
## Run from the repository root: npm test

var _failures := 0


func _init() -> void:
	Controls.register()
	_test_every_bound_action_is_registered()
	_test_the_fixed_buttons()
	_test_the_default_layout()
	_test_the_stick_moves_layout()
	_test_the_no_bumpers_layout()
	_test_every_starter_layout_fits_its_groups()
	_test_which_pairs_fit()
	_test_the_layouts_go_round()
	_test_inverted_look()
	_test_a_layout_is_saved_for_its_kind_of_controller()
	_test_the_dead_zone()
	_test_a_pilot_without_a_controller_does_nothing()
	_test_controller_kinds()
	_test_help_uses_the_names_of_the_controller()
	_test_the_diagram_labels_fit()
	_test_the_diagram_names_buttons_in_short()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## True when, in a layout, the input with this name does the action.
func _does(pad: PadLayout, input: String, action: String) -> bool:
	var wanted := PadLayout.event_of(input)
	for event in pad.events_of(action):
		if event.is_match(wanted, true):
			return true
	return false


func _button(button: JoyButton) -> InputEvent:
	var input := InputEventJoypadButton.new()
	input.button_index = button
	input.pressed = true
	return input


func _test_the_fixed_buttons() -> void:
	_check(InputMap.event_is_action(_button(JOY_BUTTON_START), "menu", true), "Start opens the menu")
	_check(InputMap.event_is_action(_button(JOY_BUTTON_BACK), "next_layout", true), "Back changes the layout")
	_check(InputMap.event_is_action(_button(JOY_BUTTON_A), "menu_accept", true), "A chooses in menus")
	_check(not InputMap.event_is_action(_button(JOY_BUTTON_RIGHT_SHOULDER), "fire", true),
		"a controller's fire button is the player's own, not in Godot's actions")


func _test_the_default_layout() -> void:
	var pad := PadLayout.new("Default")
	_check(_does(pad, "rt", "forward") and _does(pad, "lt", "back"), "default: the triggers move forward and back")
	_check(_does(pad, "ls_up", "slide_up") and _does(pad, "ls_left", "slide_left"), "default: the left stick strafes")
	_check(_does(pad, "rs_right", "turn_right") and _does(pad, "rs_up", "pitch_up"), "default: the right stick looks")
	_check(_does(pad, "left", "roll_left") and _does(pad, "right", "roll_right"), "default: the left and right face buttons roll")
	_check(_does(pad, "rb", "fire") and _does(pad, "lb", "fire"), "default: the bumpers fire")
	_check(not _does(pad, "bottom", "fire"), "default: the bottom face button is free")
	_check(_does(pad, "l3", "afterburner"), "default: a left stick click burns the afterburner")
	_check(_does(pad, "dpad_left", "hue_left") and _does(pad, "dpad_right", "hue_right"), "default: the D-pad changes the colour")
	_check(_does(pad, "dpad_up", "next_view"), "default: D-pad up changes the view")


func _test_the_stick_moves_layout() -> void:
	var pad := PadLayout.new("Stick moves")
	_check(_does(pad, "ls_up", "forward") and _does(pad, "ls_down", "back"), "stick moves: the left stick moves forward and back")
	_check(_does(pad, "ls_left", "slide_left"), "stick moves: the left stick strafes left and right")
	_check(_does(pad, "top", "slide_up") and _does(pad, "bottom", "slide_down"), "stick moves: the top and bottom face buttons strafe up and down")
	_check(_does(pad, "rs_left", "turn_left") and _does(pad, "rs_down", "pitch_down"), "stick moves: the right stick looks every way")
	_check(not _does(pad, "rt", "forward"), "stick moves: the triggers do not move")


func _test_the_no_bumpers_layout() -> void:
	var pad := PadLayout.new("No bumpers")
	_check(_does(pad, "rt", "fire") and _does(pad, "lt", "fire"), "no bumpers: the triggers fire")
	_check(_does(pad, "bottom", "forward") and _does(pad, "right", "back"), "no bumpers: the bottom face button moves forward, the right one back")
	for action in ["fire", "forward", "back", "roll_left", "roll_right", "afterburner", "next_view", "hue_left", "hue_right"]:
		_check(not _does(pad, "lb", action) and not _does(pad, "rb", action), "no bumpers: the bumpers do not do %s" % action)


func _test_every_starter_layout_fits_its_groups() -> void:
	for name: String in PadLayout.PRESETS:
		var preset: Dictionary = PadLayout.PRESETS[name]
		for group: String in PadLayout.GROUPS:
			_check(preset.has(group) and not preset[group].is_empty(), "%s binds %s" % [name, group])
			for binding: Array in preset.get(group, []):
				_check(PadLayout.fits(group, binding), "in %s, %s fits %s" % [name, binding, group])
	_check(PadLayout.PRESET_ORDER.size() == PadLayout.PRESETS.size(), "every starter layout is in the order")


func _test_which_pairs_fit() -> void:
	_check(PadLayout.way_of("lt", "rt") == PadLayout.Way.ACROSS, "the triggers are a pair across")
	_check(PadLayout.way_of("lb", "lt") == PadLayout.Way.UP_DOWN, "a bumper and the trigger above it are a pair up and down")
	_check(PadLayout.way_of("lb", "rt") == PadLayout.Way.SINGLE, "a bumper and the other side's trigger are not a pair")
	_check(PadLayout.way_of("bottom", "right") == PadLayout.Way.ANY, "the bottom and right face buttons are a diagonal pair")
	_check(PadLayout.way_of("dpad_up", "rs_up") == PadLayout.Way.SINGLE, "inputs in two clusters are not a pair")
	_check(PadLayout.way_of("ls_up", "l3") == PadLayout.Way.SINGLE, "a stick's click does not pair with its directions")
	_check(PadLayout.fits("move", ["rt", "lt"]) and PadLayout.fits("move", ["dpad_up", "dpad_down"]), "forward and back take a pair either way")
	_check(PadLayout.fits("hue", ["top", "bottom"]) and PadLayout.fits("hue", ["left", "right"]), "colour takes a pair either way")
	_check(not PadLayout.fits("look_y", ["rs_left", "rs_right"]), "look up and down does not take a pair across")
	_check(not PadLayout.fits("strafe_x", ["ls_up", "ls_down"]), "strafe left and right does not take a pair up and down")
	_check(PadLayout.fits("roll", ["left", "top"]), "a diagonal pair fits a group that needs a pair across")
	_check(not PadLayout.fits("fire", ["rb", "lb"]) and PadLayout.fits("fire", ["rb"]), "fire takes one input")


func _test_the_layouts_go_round() -> void:
	var pad := PadLayout.new()
	pad.invert_y = true
	for i in PadLayout.PRESET_ORDER.size():
		pad.step_preset(1)
	_check(pad.preset == "Default", "the next layout after the last one is the first one")
	pad.step_preset(-1)
	_check(pad.preset == PadLayout.PRESET_ORDER[-1], "the layout before the first one is the last one")
	_check(pad.invert_y, "inverted look stays when the layout changes")


func _test_inverted_look() -> void:
	var held := {"pitch_up": 1.0, "turn_right": 1.0}
	var strength := func(action: String) -> float: return held.get(action, 0.0)
	var plain := PlayerPilot.command_from(strength)
	var inverted := PlayerPilot.command_from(strength, true, true)
	_check(plain.turn.x > 0.0 and inverted.turn.x < 0.0, "inverted look up and down turns the nose the other way")
	_check(plain.turn.y < 0.0 and inverted.turn.y > 0.0, "inverted look left and right turns the other way")


func _test_a_layout_is_saved_for_its_kind_of_controller() -> void:
	var before := PadLayout.file
	PadLayout.file = "user://test_controls.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PadLayout.file))
	_check(PadLayout.saved_for("playstation").preset == "Default", "with nothing saved, a controller starts with the default layout")
	var pad := PadLayout.new("No bumpers")
	pad.invert_x = true
	pad.bind("view", [["r3"]])
	pad.save("playstation")
	var back := PadLayout.saved_for("playstation")
	_check(back.preset == "No bumpers" and back.invert_x and not back.invert_y, "a saved layout comes back, with its inverted look")
	_check(back.groups["view"] == [["r3"]], "a changed binding comes back")
	_check(PadLayout.saved_for("xbox").preset == "Default", "a layout is saved for one kind of controller only")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PadLayout.file))
	PadLayout.file = before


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
	var pad := PadLayout.new("Default")
	var help := pad.help("playstation")
	_check(help.contains("Forward / back: R2 / L2") and help.contains("Fire: R1, L1"), "the help uses PlayStation names for a PlayStation controller")
	_check(help.contains("Roll left / right: Square / Circle"), "the help names the PlayStation face buttons that roll")
	help = pad.help("xbox")
	_check(help.contains("RT / LT") and help.contains("Change view: D-pad up"), "the help uses Xbox names for an Xbox controller")
	_check(PadLayout.new("Stick moves").help("xbox").contains("Forward / back: left stick up / left stick down"), "the help names stick directions")


func _test_every_bound_action_is_registered() -> void:
	var bound: Array = Controls.keyboard_bindings().keys()
	bound.append_array(Controls.controller_bindings().keys())
	for group: String in PadLayout.GROUPS:
		bound.append_array(PadLayout.GROUPS[group]["actions"])
	for action: String in bound:
		_check(action in Controls.ACTIONS, "the action %s is registered" % action)


## In the picture of a layout, every group has a label, the labels stay inside the picture and do not overlap,
## and every button is inside the picture: at full screen, and in a quarter or a half of it.
func _test_the_diagram_labels_fit() -> void:
	for name: String in PadLayout.PRESET_ORDER:
		for size: Vector2 in [Vector2(1252, 600), Vector2(612, 260), Vector2(612, 620), Vector2(1252, 260)]:
			var diagram := PadDiagram.new()
			diagram.size = size
			diagram.pad = PadLayout.new(name)
			var labels := diagram.labels()
			var where := "%s at %s" % [name, size]
			_check(labels.size() == PadLayout.GROUPS.size(), "%s: every group has a label" % where)
			var whole := Rect2(Vector2.ZERO, size)
			for label: Dictionary in labels:
				_check(whole.encloses(label["rect"]), "%s: the %s label is inside the picture" % [where, label["group"]])
				for other: Dictionary in labels:
					if other != label:
						_check(not label["rect"].intersects(other["rect"]), "%s: the %s and %s labels do not overlap" % [where, label["group"], other["group"]])
			for input: String in PadLayout.INPUTS:
				_check(whole.has_point(diagram.point_of(input)), "%s: %s is inside the picture" % [where, input])
			diagram.free()


func _test_the_diagram_names_buttons_in_short() -> void:
	_check(PadDiagram.short_name("rt", "xbox") == "RT", "the picture names the right trigger RT on Xbox")
	_check(PadDiagram.short_name("rt", "playstation") == "R2", "and R2 on PlayStation")
	_check(PadDiagram.short_name("ls_up", "xbox") == "LS up", "the picture names left stick up LS up")
	_check(PadDiagram.short_name("r3", "xbox") == "RS click", "the picture names a right stick click RS click")
	_check(PadDiagram.short_name("paddle2", "xbox") == "P2", "the picture names back paddle 2 P2")
