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
	_test_the_diagram_lines_run_like_traces()
	_test_the_diagram_names_buttons_in_short()
	_test_a_pair_is_put_in_order()
	_test_partners_of_a_button()
	_test_a_button_taken_from_another_group_swaps()
	_test_a_swap_that_does_not_fit_leaves_the_group_unset()
	_test_restore_defaults()
	_test_events_name_their_inputs()
	_test_changing_buttons_on_the_page()
	_test_the_default_keys()
	_test_keyboard_action_names()
	_test_a_key_taken_from_another_action_swaps()
	_test_the_mouse_drives_its_pair()
	_test_a_keyboard_layout_is_saved_for_its_player()
	_test_changing_keys_on_the_page()
	_test_the_key_picture_fits()
	_test_the_cursor_finds_each_key_place()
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


## The help names each input by its icon, as a name in braces that IconText draws, since the letters of buttons differ
## from controller to controller. A paddle has no icon, so it keeps its name on each kind of controller.
func _test_help_uses_the_names_of_the_controller() -> void:
	var pad := PadLayout.new("Default")
	var help := pad.help("playstation")
	_check(help.contains("Forward / back: {rt} / {lt}") and help.contains("Fire: {rb}, {lb}"), "the help names the triggers and the bumpers by their icons")
	_check(help.contains("Roll left / right: {left} / {right}") and help.contains("Change view: {dpad_up}"), "the help names the face buttons and the D-pad by their icons")
	_check(PadLayout.new("Stick moves").help("xbox").contains("Forward / back: {ls_up} / {ls_down}"), "the help names stick directions by their icons")
	_check(help.contains("back button 1") and pad.help("steam_deck").contains("back grip 1"), "a paddle has no icon, so the help names it for the kind of controller")
	_check(not help.contains("R2") and not help.contains("Square") and not pad.help("xbox").contains("RT"), "the help names no button by its letters")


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
			var labelled := {}
			for label: Dictionary in labels:
				labelled[label["group"]] = true
			_check(labelled.size() == PadLayout.GROUPS.size(), "%s: every group has a label" % where)
			var whole := Rect2(Vector2.ZERO, size)
			for label: Dictionary in labels:
				_check(whole.encloses(label["rect"]), "%s: the %s label is inside the picture" % [where, label["group"]])
				for other: Dictionary in labels:
					if other != label:
						_check(not label["rect"].intersects(other["rect"]), "%s: the %s and %s labels do not overlap" % [where, label["group"], other["group"]])
			for input: String in PadLayout.INPUTS:
				_check(whole.has_point(diagram.point_of(input)), "%s: %s is inside the picture" % [where, input])
			diagram.free()


## In the picture of each layout, each line runs as a trace on a circuit board: from one button of each binding, level,
## upright, or at 45 degrees, turning by 45 degrees at a time, and clear of the other buttons.
func _test_the_diagram_lines_run_like_traces() -> void:
	for name: String in PadLayout.PRESET_ORDER:
		var diagram := PadDiagram.new()
		diagram.size = Vector2(1252, 600)
		diagram.pad = PadLayout.new(name)
		var routes := diagram.routes_now()
		var u := diagram.unit()
		for label: Dictionary in diagram.labels():
			var group: String = label["group"]
			var lines: Array = routes.get(group, [])
			var starts: Array = lines.map(func(line: PackedVector2Array) -> Vector2: return line[0])
			# One line for each binding, to the button of a pair nearest the label.
			for input: String in diagram._line_ends(group, label["right"]):
				_check(starts.any(func(at: Vector2) -> bool: return at.distance_to(diagram.point_of(input)) < 1.0), "%s: a line goes to %s for %s" % [name, input, group])
			_check(lines.size() == diagram._line_ends(group, label["right"]).size(), "%s: %s has one line for each binding" % [name, group])
			var straight := true
			var gentle := true
			var clear := true
			for line: PackedVector2Array in lines:
				for i in line.size() - 1:
					var step := line[i + 1] - line[i]
					if step.length() < 1.0:
						continue
					if absf(step.x) > 1.0 and absf(step.y) > 1.0 and absf(absf(step.x) - absf(step.y)) > 1.0:
						straight = false
					if i > 0 and (line[i] - line[i - 1]).length() >= 1.0 and absf(step.angle_to(line[i] - line[i - 1])) > deg_to_rad(46.0):
						gentle = false
					for k in 10:
						var at := line[i].lerp(line[i + 1], k / 10.0)
						for input: String in PadLayout.INPUTS:
							if PadDiagram.is_drawn(input) and not input in label["inputs"] and at.distance_to(diagram.point_of(input)) < 0.2 * u:
								clear = false
			_check(straight, "%s: the lines of %s run level, upright, or at 45 degrees" % [name, group])
			_check(gentle, "%s: the lines of %s turn by 45 degrees at a time" % [name, group])
			_check(clear, "%s: the lines of %s keep clear of other buttons" % [name, group])
		diagram.free()


func _test_the_diagram_names_buttons_in_short() -> void:
	_check(PadDiagram.short_name("rt", "xbox") == "RT", "the picture names the right trigger RT on Xbox")
	_check(PadDiagram.short_name("rt", "playstation") == "R2", "and R2 on PlayStation")
	_check(PadDiagram.short_name("ls_up", "xbox") == "LS up", "the picture names left stick up LS up")
	_check(PadDiagram.short_name("r3", "xbox") == "RS click", "the picture names a right stick click RS click")
	_check(PadDiagram.short_name("paddle2", "xbox") == "P2", "the picture names back paddle 2 P2")


func _test_a_pair_is_put_in_order() -> void:
	_check(PadLayout.in_order("roll", "right", "left") == ["left", "right"], "across, the left button goes first")
	_check(PadLayout.in_order("look_y", "rs_down", "rs_up") == ["rs_up", "rs_down"], "up and down, the upper button goes first")
	_check(PadLayout.in_order("move", "lt", "rt") == ["lt", "rt"], "for forward and back, the first button pressed is forward")


func _test_partners_of_a_button() -> void:
	var partners := PadLayout.partners_of("strafe_y", "ls_up")
	_check(partners[0] == ["ls_down"], "left stick up pairs straight with left stick down for strafe up / down")
	_check("ls_left" in partners[1] and "ls_right" in partners[1], "and diagonally with left and right")
	_check(PadLayout.partners_of("move", "rt")[0].size() == 2, "the right trigger pairs straight with the left trigger and the right bumper")
	partners = PadLayout.partners_of("strafe_x", "l3")
	_check(partners[0].is_empty() and partners[1].is_empty(), "a stick click makes no pair")


func _test_a_button_taken_from_another_group_swaps() -> void:
	var pad := PadLayout.new("Default")
	var changed := pad.rebind("hue", ["dpad_up", "dpad_down"])
	_check(pad.groups["hue"] == [["dpad_up", "dpad_down"]], "colour takes D-pad up and down")
	_check(changed == ["view"], "change view loses D-pad up")
	_check(pad.groups["view"] == [["dpad_left"]], "change view takes colour's old D-pad left in a swap")
	_check(pad.is_changed(), "the layout shows as changed")
	pad = PadLayout.new("Default")
	changed = pad.rebind("afterburner", ["rb"])
	_check(pad.groups["afterburner"] == [["rb"]], "the afterburner takes RB")
	_check(["l3"] in pad.groups["fire"] and ["lb"] in pad.groups["fire"], "fire takes the left stick click in place of RB, and keeps LB")


func _test_a_swap_that_does_not_fit_leaves_the_group_unset() -> void:
	var pad := PadLayout.new("Default")
	var changed := pad.rebind("move", ["ls_up", "ls_down"])
	_check(changed == ["strafe_y"], "strafe up / down loses the left stick")
	_check(pad.groups["strafe_y"].is_empty(), "the triggers do not fit strafe up / down, so it is not set")
	var diagram := PadDiagram.new()
	diagram.size = Vector2(1252, 600)
	diagram.pad = pad
	_check(diagram.labels().any(func(label: Dictionary) -> bool: return label["group"] == "strafe_y"), "a group that is not set still has a label")
	diagram.free()


func _test_restore_defaults() -> void:
	var pad := PadLayout.new("Stick moves")
	pad.invert_y = true
	pad.rebind("fire", ["bottom"])
	pad.restore()
	_check(pad.groups == PadLayout.PRESETS["Stick moves"], "Restore defaults goes back to the starter layout")
	_check(pad.preset == "Stick moves" and pad.invert_y, "and keeps the starter layout's name and inverted look")
	_check(not pad.is_changed(), "the layout no longer shows as changed")


func _test_events_name_their_inputs() -> void:
	for input: String in PadLayout.INPUTS:
		var event := PadLayout.event_of(input)
		if event is InputEventJoypadButton:
			event.pressed = true
		_check(PadLayout.input_of(event) == input, "the event of %s names %s" % [input, input])
	_check(PadLayout.input_of(_motion(JOY_AXIS_LEFT_X, 0.3)) == "", "a stick pushed less than half names nothing")


func _motion(axis: JoyAxis, value: float) -> InputEvent:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _press(button: JoyButton) -> InputEvent:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


## On the layout page: A on a group, then the new buttons. Back cancels.
func _test_changing_buttons_on_the_page() -> void:
	var seat := Seat.new()
	seat.device = 0
	var editor := PadEditor.new()
	editor.open(seat)
	_check(editor.at == "strafe_x", "the page starts on the top left label")
	_check(PadDiagram.places().slice(2, 6) == ["look_x", "invert_x", "look_y", "invert_y"], "each switch that turns look round comes under its look label")
	_check(PadDiagram.places()[-1] == PadDiagram.RESTORE and PadDiagram.places().find("fire") > PadDiagram.places().find("afterburner"), "the left column comes first, then the right, then Restore defaults")
	editor.handle(_press(JOY_BUTTON_BACK))
	_check(editor.at == "strafe_y", "Select goes to the next label, as down does")
	editor.at = "move"
	editor.handle(_press(JOY_BUTTON_A))
	_check(editor.is_picking(), "A starts a change")
	editor.handle(_press(JOY_BUTTON_LEFT_SHOULDER))
	_check(editor.is_picking() and editor._ringed().size() == 2, "LB makes a pair with LT or RB, so the page waits and rings both")
	editor.handle(_press(JOY_BUTTON_RIGHT_SHOULDER))
	_check(not editor.is_picking() and seat.pad.groups["move"] == [["lb", "rb"]], "RB finishes the pair: LB forward, RB back")
	_check(["rt"] in seat.pad.groups["fire"] and ["lt"] in seat.pad.groups["fire"], "fire takes the triggers in the swap")
	editor.at = "strafe_x"
	editor.handle(_press(JOY_BUTTON_DPAD_DOWN))
	_check(editor.at == "strafe_y", "down goes to the next group")
	editor.handle(_press(JOY_BUTTON_A))
	editor.handle(_motion(JOY_AXIS_RIGHT_Y, 0.9))
	_check(not editor.is_picking() and seat.pad.groups["strafe_y"] == [["rs_up", "rs_down"]], "right stick down finishes strafe up / down at once")
	_check(seat.pad.groups["look_y"] == [["ls_up", "ls_down"]], "look up / down takes the left stick in the swap")
	editor.handle(_press(JOY_BUTTON_A))
	editor.handle(_press(JOY_BUTTON_BACK))
	_check(not editor.is_picking() and seat.pad.groups["strafe_y"] == [["rs_up", "rs_down"]], "Back cancels a change")
	editor.free()


func _key(key: Key) -> InputEvent:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event


func _test_the_default_keys() -> void:
	var keys := KeyLayout.new()
	_check(keys.pressed(_key(KEY_W), "forward"), "W moves forward")
	_check(keys.pressed(_key(KEY_C), "next_view"), "C changes the view")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_check(keys.pressed(click, "fire") and keys.pressed(_key(KEY_F), "fire"), "a left click and F fire")
	_check(keys.axes["mouse_x"] == "look_x" and keys.axes["mouse_y"] == "look_y", "the mouse looks")
	_check(not keys.is_changed(), "the default layout is not changed")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	_check(KeyLayout.input_of(wheel) == 0, "the wheel is not a key")
	for action in KeyLayout.actions():
		_check(not keys.keys.get(action, []).is_empty(), "%s has a key" % action)


func _test_keyboard_action_names() -> void:
	_check(KeyLayout.action_name("forward") == "Forward" and KeyLayout.action_name("back") == "Back", "forward and back are named")
	_check(KeyLayout.action_name("slide_right") == "Strafe right", "strafe right is named from its group")
	_check(KeyLayout.action_name("pitch_down") == "Look down", "look down is named from its group")
	_check(KeyLayout.action_name("next_view") == "Change view", "a single action takes its group's name")
	_check(KeyLayout.input_name(-MOUSE_BUTTON_RIGHT) == "Right click" and KeyLayout.input_name(KEY_SPACE) == "Space", "inputs are named")


func _test_a_key_taken_from_another_action_swaps() -> void:
	var keys := KeyLayout.new()
	var changed := keys.rebind("forward", KEY_S)
	_check(keys.keys["forward"] == [KEY_S], "forward takes S")
	_check(changed == ["back"] and keys.keys["back"] == [KEY_W], "back takes forward's old W in a swap")
	changed = keys.rebind("afterburner", -MOUSE_BUTTON_LEFT)
	_check(keys.keys["fire"] == [-MOUSE_BUTTON_RIGHT, KEY_F], "fire takes the right click in place of the left, and keeps F")
	_check(keys.is_changed(), "the layout shows as changed")
	_check(keys.set_axis("mouse_y", "look_x") == "mouse_x" and keys.axes["mouse_x"] == "look_y", "two ways of the mouse swap their pairs")
	keys.restore()
	_check(not keys.is_changed(), "Restore defaults goes back to the default keys")


func _test_the_mouse_drives_its_pair() -> void:
	var keys := KeyLayout.new()
	var moved := keys.analog(Vector2(0.5, -0.25), Vector2.ZERO)
	_check(is_equal_approx(moved.get("turn_right", 0.0), 0.5) and is_equal_approx(moved.get("pitch_up", 0.0), 0.25), "the mouse right and up turns right and pitches up")
	keys.set_axis("wheel_y", "move")
	moved = keys.analog(Vector2.ZERO, Vector2(0.0, -1.0))
	_check(moved.get("forward", 0.0) == 1.0, "the wheel up moves forward, once it drives forward / back")
	var seat := Seat.new(-1, true)
	seat.keys = keys
	var pilot := PlayerPilot.new(seat)
	pilot._mouse_moved = Vector2(100.0, 0.0)
	var command := pilot.read(null)
	_check(command.turn.y < 0.0, "a pilot turns right when the mouse moves right")


func _test_a_keyboard_layout_is_saved_for_its_player() -> void:
	var before := PadLayout.file
	PadLayout.file = "user://test_controls.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PadLayout.file))
	var keys := KeyLayout.new()
	keys.rebind("fire", KEY_G)
	keys.set_axis("wheel_y", "hue")
	keys.save(1)
	var back := KeyLayout.saved_for(1)
	_check(back.keys["fire"] == [KEY_G] and back.axes["wheel_y"] == "hue", "a saved keyboard layout comes back")
	_check(not KeyLayout.saved_for(2).is_changed(), "a keyboard layout is saved for one player only")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PadLayout.file))
	PadLayout.file = before


## On the Keyboard tab: Enter on an action, then the new key. Esc cancels, and a fixed key is refused.
func _test_changing_keys_on_the_page() -> void:
	var seat := Seat.new(-1, true)
	var page := ControlsPage.new()
	page.open(seat)
	_check(page._on_keys(), "a keyboard player with no controller starts on the Keyboard tab")
	var editor: KeyEditor = page._keys
	page.handle(_key(KEY_DOWN))
	_check(editor.at == "back", "down goes to the next action")
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.keycode = KEY_ENTER
	enter.pressed = true
	page.handle(enter)
	_check(page.is_picking(), "Enter starts a change")
	page.handle(_key(KEY_F1))
	_check(page.is_picking() and seat.keys.keys["back"] == [KEY_S], "F1 is fixed, so it is refused")
	page.handle(_key(KEY_K))
	_check(not page.is_picking() and seat.keys.keys["back"] == [KEY_K], "K becomes back")
	page.handle(enter)
	page.handle(_key(KEY_ESCAPE))
	_check(not page.is_picking() and seat.keys.keys["back"] == [KEY_K], "Esc cancels a change")
	var tab := _key(KEY_TAB)
	page.handle(tab)
	_check(not page._on_keys(), "Tab goes to the Controller tab")
	page.free()


## In the picture of a keyboard player's keys, every group, way of the mouse, and fixed key has a label. The labels, the
## section headers, and Restore defaults stay inside the picture and do not overlap, and each row of key caps stays
## inside its label: at full screen, in a half, and in the room that a page has in a quarter of the screen.
func _test_the_key_picture_fits() -> void:
	var keys := KeyLayout.new()
	# A long key name, so that its row of key caps has to shrink.
	keys.keys["slide_up"] = [KEY_PAGEDOWN, KEY_SPACE]
	for size: Vector2 in [Vector2(1252, 600), Vector2(612, 620), Vector2(1252, 260), Vector2(580, 400), Vector2(450, 250)]:
		var diagram := KeyDiagram.new()
		diagram.size = size
		diagram.keys = keys
		var where := "the key picture at %s" % size
		var whole := Rect2(Vector2.ZERO, size)
		var boxes: Array = []
		var labelled := {}
		for label: Dictionary in diagram.labels():
			labelled[label["group"]] = true
			boxes.append([label["group"], label["rect"]])
			var row: Array = diagram.cap_row(label["group"], label["rect"])
			for part: Dictionary in row:
				_check(label["rect"].grow(0.5).encloses(part["rect"]), "%s: the key caps of %s stay inside its label" % [where, label["group"]])
		for header: Dictionary in diagram.headers():
			boxes.append([header["header"], header["rect"]])
		boxes.append(["Restore defaults", diagram.restore_rect()])
		_check(labelled.size() == PadLayout.GROUPS.size() + KeyLayout.AXES.size() + KeyDiagram.FIXED_KEYS.size(), "%s: everything has a label" % where)
		for box: Array in boxes:
			_check(whole.encloses(box[1]), "%s: %s is inside the picture" % [where, box[0]])
			for other: Array in boxes:
				if other != box:
					_check(not box[1].intersects(other[1]), "%s: %s and %s do not overlap" % [where, box[0], other[0]])
		_check(diagram.name_size() >= 10 or size.y < 300.0, "%s: the names are big enough to read" % where)
		diagram.free()


## On the picture of the keys, the cursor finds every place: each action, each way of the mouse and wheel with the <
## and > of its value, and Restore defaults. On a pair's label, the part from the "/" on is the second action.
func _test_the_cursor_finds_each_key_place() -> void:
	var diagram := KeyDiagram.new()
	diagram.size = Vector2(900, 420)
	var targets := diagram.targets()
	var found := {}
	for target: Dictionary in targets:
		found["%s %d" % [target["place"], target["way"]]] = true
	for place in KeyDiagram.places():
		_check(found.has("%s 0" % place), "the cursor can point at %s on the key picture" % place)
	for axis: String in KeyLayout.AXES:
		_check(found.has("%s -1" % axis) and found.has("%s 1" % axis), "the cursor can point at the < and > of %s" % axis)
	var big := diagram.name_size()
	for label: Dictionary in diagram.labels():
		if label["group"] != "move":
			continue
		var rect: Rect2 = label["rect"]
		var on_name := rect.position.y + big * 0.5
		var on_caps: float = diagram.cap_row("move", rect)[0]["rect"].get_center().y
		var on_back := rect.position.x + diagram._width_of("Forward / ba", big)
		_check(MenuCursor.target_at(targets, Vector2(rect.position.x + 4.0, on_name)).get("place") == "forward", "the word Forward is forward")
		_check(MenuCursor.target_at(targets, Vector2(on_back, on_name)).get("place") == "back", "the word back is back")
		_check(MenuCursor.target_at(targets, Vector2(rect.position.x + 4.0, on_caps)).get("place") == "forward", "the key cap of forward is forward")
		var caps: Array = diagram.cap_row("move", rect)
		_check(MenuCursor.target_at(targets, (caps[-1]["rect"] as Rect2).get_center()).get("place") == "back", "the key cap of back is back")
	diagram.free()
