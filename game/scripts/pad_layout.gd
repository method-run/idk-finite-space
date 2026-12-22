class_name PadLayout
extends RefCounted
## One player's controller layout: which buttons and sticks do which action, and whether their look is inverted.
##
## Actions come in groups. A pair group has two actions that go together, such as forward and back, and takes two
## inputs. A single group has one action, such as fire, and takes one input. A group can have more than one binding:
## both bumpers fire.
##
## Each input has a place on an idealised controller, in INPUTS. Two inputs make a pair when they sit next to each
## other in one cluster, such as the D-pad, or across the controller, such as the two triggers. The pair is
## horizontal, vertical, or diagonal. Some groups need a horizontal pair, some a vertical one, and some take any
## pair. A diagonal pair fits any group. See fits().
##
## A player starts from one of the starter layouts in PRESETS. Their layout is saved for their kind of controller,
## so it comes back next time. See saved_for() and save().
##
## Start opens the menu, Back changes the layout, and the D-pad, A, and B move in menus. Those are fixed, so that no
## player can lose the menu. See Controls.

## The way a group's pair must lie on the controller.
enum Way { ANY, ACROSS, UP_DOWN, SINGLE }

## The groups of actions, in the order that a player goes through them. For a pair, the first action goes on the
## left or upper input, or for forward and back, either.
const GROUPS := {
	"move": {"name": "Forward / back", "actions": ["forward", "back"], "way": Way.ANY},
	"strafe_x": {"name": "Strafe left / right", "actions": ["slide_left", "slide_right"], "way": Way.ACROSS},
	"strafe_y": {"name": "Strafe up / down", "actions": ["slide_up", "slide_down"], "way": Way.UP_DOWN},
	"look_x": {"name": "Look left / right", "actions": ["turn_left", "turn_right"], "way": Way.ACROSS},
	"look_y": {"name": "Look up / down", "actions": ["pitch_up", "pitch_down"], "way": Way.UP_DOWN},
	"roll": {"name": "Roll left / right", "actions": ["roll_left", "roll_right"], "way": Way.ACROSS},
	"hue": {"name": "Colour left / right", "actions": ["hue_left", "hue_right"], "way": Way.ANY},
	"fire": {"name": "Fire", "actions": ["fire"], "way": Way.SINGLE},
	"lock": {"name": "Lock on", "actions": ["lock"], "way": Way.SINGLE},
	"afterburner": {"name": "Afterburner", "actions": ["afterburner"], "way": Way.SINGLE},
	"view": {"name": "Change view", "actions": ["next_view"], "way": Way.SINGLE},
}

## Each input that a player can bind: where it is on an idealised controller, seen from the front, with x to the
## right and y down, and the cluster it belongs to. Pairs are made in a cluster, or across the shoulders.
const INPUTS := {
	"lt": {"at": Vector2(-3, -3), "cluster": "shoulders"},
	"rt": {"at": Vector2(3, -3), "cluster": "shoulders"},
	"lb": {"at": Vector2(-3, -2), "cluster": "shoulders"},
	"rb": {"at": Vector2(3, -2), "cluster": "shoulders"},
	"ls_up": {"at": Vector2(-3, -1), "cluster": "left_stick"},
	"ls_down": {"at": Vector2(-3, 1), "cluster": "left_stick"},
	"ls_left": {"at": Vector2(-4, 0), "cluster": "left_stick"},
	"ls_right": {"at": Vector2(-2, 0), "cluster": "left_stick"},
	"l3": {"at": Vector2(-3, 0), "cluster": "left_stick"},
	"top": {"at": Vector2(3, -1), "cluster": "face"},
	"bottom": {"at": Vector2(3, 1), "cluster": "face"},
	"left": {"at": Vector2(2, 0), "cluster": "face"},
	"right": {"at": Vector2(4, 0), "cluster": "face"},
	"dpad_up": {"at": Vector2(-1.5, 1.5), "cluster": "dpad"},
	"dpad_down": {"at": Vector2(-1.5, 3.5), "cluster": "dpad"},
	"dpad_left": {"at": Vector2(-2.5, 2.5), "cluster": "dpad"},
	"dpad_right": {"at": Vector2(-0.5, 2.5), "cluster": "dpad"},
	"rs_up": {"at": Vector2(1.5, 1.5), "cluster": "right_stick"},
	"rs_down": {"at": Vector2(1.5, 3.5), "cluster": "right_stick"},
	"rs_left": {"at": Vector2(0.5, 2.5), "cluster": "right_stick"},
	"rs_right": {"at": Vector2(2.5, 2.5), "cluster": "right_stick"},
	"r3": {"at": Vector2(1.5, 2.5), "cluster": "right_stick"},
	"paddle1": {"at": Vector2(-1.5, 5), "cluster": "paddles"},
	"paddle2": {"at": Vector2(1.5, 5), "cluster": "paddles"},
	"paddle3": {"at": Vector2(-1.5, 6), "cluster": "paddles"},
	"paddle4": {"at": Vector2(1.5, 6), "cluster": "paddles"},
}

## The starter layouts, by name. Each gives each group its bindings: for a pair, two inputs; for a single, one.
const PRESETS := {
	"Default": {
		"move": [["rt", "lt"]],
		"strafe_x": [["ls_left", "ls_right"]],
		"strafe_y": [["ls_up", "ls_down"]],
		"look_x": [["rs_left", "rs_right"]],
		"look_y": [["rs_up", "rs_down"]],
		"roll": [["left", "right"]],
		"hue": [["dpad_left", "dpad_right"]],
		# The left bumper is for a second weapon. Until there is one, it fires the first. So do the back paddles.
		"fire": [["rb"], ["lb"], ["paddle1"], ["paddle2"]],
		"afterburner": [["l3"]],
		"lock": [["r3"]],
		"view": [["dpad_up"]],
	},
	"Stick moves": {
		"move": [["ls_up", "ls_down"]],
		"strafe_x": [["ls_left", "ls_right"]],
		"strafe_y": [["top", "bottom"]],
		"look_x": [["rs_left", "rs_right"]],
		"look_y": [["rs_up", "rs_down"]],
		"roll": [["left", "right"]],
		"hue": [["dpad_left", "dpad_right"]],
		"fire": [["rb"], ["lb"], ["paddle1"], ["paddle2"]],
		"afterburner": [["l3"]],
		"lock": [["r3"]],
		"view": [["dpad_up"]],
	},
	"No bumpers": {
		"move": [["bottom", "right"]],
		"strafe_x": [["ls_left", "ls_right"]],
		"strafe_y": [["ls_up", "ls_down"]],
		"look_x": [["rs_left", "rs_right"]],
		"look_y": [["rs_up", "rs_down"]],
		"roll": [["left", "top"]],
		"hue": [["dpad_left", "dpad_right"]],
		"fire": [["rt"], ["lt"], ["paddle1"], ["paddle2"]],
		"afterburner": [["l3"]],
		"lock": [["r3"]],
		"view": [["dpad_up"]],
	},
}
const PRESET_ORDER: Array[String] = ["Default", "Stick moves", "No bumpers"]

## Where layouts are saved. Without a window, as in tests, nothing is saved, so that tests do not read a player's
## layouts. A test can point it at a file of its own.
static var file := "" if DisplayServer.get_name() == "headless" else "user://controls.cfg"

## The starter layout this one came from. A layout that a player changed by hand is still named for it.
var preset := "Default"
## For each group, its bindings: see PRESETS. Change them with bind(), so that events_of() sees the change.
var groups := {}
var invert_x := false
var invert_y := false
## For an input that is a stick or a trigger, whether it was pushed past half at the last event. See pressed().
var _pushed := {}
## The input events of each action, worked out from groups when first asked for.
var _events := {}


func _init(from_preset := "Default") -> void:
	use_preset(from_preset)


func use_preset(name: String) -> void:
	preset = name
	groups = PRESETS[name].duplicate(true)
	_events.clear()


## Gives a group new bindings.
func bind(group: String, bindings: Array) -> void:
	groups[group] = bindings
	_events.clear()


## Goes to the next or the previous starter layout. Inverted look stays.
func step_preset(direction: int) -> void:
	var at := PRESET_ORDER.find(preset)
	use_preset(PRESET_ORDER[posmod(at + direction, PRESET_ORDER.size())])


## Goes back to the starter layout that this one came from. Inverted look stays.
func restore() -> void:
	use_preset(preset)


## True when the player changed buttons since they chose the starter layout.
func is_changed() -> bool:
	return groups != PRESETS[preset]


## Gives a group one new binding, in place of all its bindings. A button that another group had goes to that group
## in a swap: it takes this group's old buttons, where they fit. A binding of the other group that nothing fits is
## dropped. Returns the other groups that changed.
func rebind(group: String, binding: Array) -> Array[String]:
	var freed: Array[String] = []
	for old: Array in groups.get(group, []):
		for input: String in old:
			if not input in binding and not input in freed:
				freed.append(input)
	var changed: Array[String] = []
	for other: String in groups:
		if other == group:
			continue
		var kept: Array = []
		for old: Array in groups[other]:
			if not old.any(func(input: String) -> bool: return input in binding):
				kept.append(old)
				continue
			var swapped := _swap_into(other, old, binding, freed)
			if not swapped.is_empty():
				kept.append(swapped)
				for input: String in swapped:
					freed.erase(input)
			changed.append(other)
		groups[other] = kept
	groups[group] = [binding]
	_events.clear()
	return changed


## The binding old of a group, with each input that was taken swapped for one of the freed inputs, so that it still
## fits the group. Returns [] when no freed inputs fit.
static func _swap_into(group: String, old: Array, taken: Array, freed: Array[String]) -> Array:
	var places: Array[int] = []
	for i in old.size():
		if old[i] in taken:
			places.append(i)
	for first: String in freed:
		var tried := old.duplicate()
		tried[places[0]] = first
		if places.size() == 1:
			if fits(group, tried):
				return tried
			continue
		for second: String in freed:
			if second != first:
				tried[places[1]] = second
				if fits(group, tried):
					return tried
	return []


## The inputs that make a pair with first that fits a group. Straight pairs, across or up and down as the group
## needs, come first, then diagonal ones. Returns a list of two lists: [straight, diagonal].
static func partners_of(group: String, first: String) -> Array:
	var straight: Array[String] = []
	var diagonal: Array[String] = []
	for other: String in INPUTS:
		if fits(group, [first, other]) or fits(group, [other, first]):
			(diagonal if way_of(first, other) == Way.ANY else straight).append(other)
	return [straight, diagonal]


## A pair in the order of its group's actions. Across, the left input goes first, and up and down, the upper one.
## For a group that takes either, such as forward and back, the input pressed first goes first.
static func in_order(group: String, first: String, second: String) -> Array:
	var a: Vector2 = INPUTS[first]["at"]
	var b: Vector2 = INPUTS[second]["at"]
	match GROUPS[group]["way"]:
		Way.ACROSS:
			return [first, second] if a.x < b.x else [second, first]
		Way.UP_DOWN:
			return [first, second] if a.y < b.y else [second, first]
	return [first, second]


## The input that a controller event presses: a button that goes down, or a stick or trigger pushed past half.
## Returns "" for any other event.
static func input_of(event: InputEvent) -> String:
	for input: String in INPUTS:
		var bound := event_of(input)
		if event is InputEventJoypadButton and bound is InputEventJoypadButton:
			if event.pressed and event.button_index == bound.button_index:
				return input
		elif event is InputEventJoypadMotion and bound is InputEventJoypadMotion:
			if event.axis == bound.axis and event.axis_value * bound.axis_value > 0.5:
				return input
	return ""


## The input events of one action, for every binding of its group.
func events_of(action: String) -> Array[InputEvent]:
	if _events.has(action):
		return _events[action]
	var out: Array[InputEvent] = []
	for group: String in GROUPS:
		var at: int = GROUPS[group]["actions"].find(action)
		if at < 0:
			continue
		for binding: Array in groups.get(group, []):
			out.append(event_of(binding[at]))
	_events[action] = out
	return out


## How strongly the player does an action on their controller, from 0 to 1.
func strength(action: String, device: int) -> float:
	var strongest := 0.0
	for input in events_of(action):
		if input is InputEventJoypadButton:
			if Input.is_joy_button_pressed(device, input.button_index):
				strongest = 1.0
		elif input is InputEventJoypadMotion:
			strongest = maxf(strongest, Controls.axis_strength(Input.get_joy_axis(device, input.axis), input.axis_value))
	return strongest


## True when a controller event is a fresh press of an action: a button that goes down, or a stick or trigger
## that goes past half.
func pressed(event: InputEvent, action: String) -> bool:
	for input in events_of(action):
		if event is InputEventJoypadButton and input is InputEventJoypadButton:
			if event.button_index == input.button_index and event.pressed:
				return true
		elif event is InputEventJoypadMotion and input is InputEventJoypadMotion and event.axis == input.axis:
			var key := "%d,%d" % [input.axis, signf(input.axis_value)]
			var now: bool = event.axis_value * signf(input.axis_value) > 0.5
			var was: bool = _pushed.get(key, false)
			_pushed[key] = now
			if now and not was:
				return true
	return false


## The way two inputs lie on the controller, as a pair: ACROSS, UP_DOWN, ANY for a diagonal, or SINGLE when they do
## not make a pair. Inputs in one cluster make a pair when they are next to each other. Across the shoulders, the
## two triggers make a pair, and so do the two bumpers, and so do the bumper and trigger on one side.
static func way_of(first: String, second: String) -> Way:
	if first == second or not INPUTS.has(first) or not INPUTS.has(second):
		return Way.SINGLE
	var a: Dictionary = INPUTS[first]
	var b: Dictionary = INPUTS[second]
	if a["cluster"] != b["cluster"]:
		return Way.SINGLE
	var apart: Vector2 = b["at"] - a["at"]
	if a["cluster"] == "shoulders":
		if is_zero_approx(apart.y):
			return Way.ACROSS
		return Way.UP_DOWN if is_zero_approx(apart.x) else Way.SINGLE
	if INPUTS[first]["at"] == _middle_of(a["cluster"]) or INPUTS[second]["at"] == _middle_of(a["cluster"]):
		return Way.SINGLE  # a stick's click does not pair with its directions
	if is_zero_approx(apart.y):
		return Way.ACROSS
	if is_zero_approx(apart.x):
		return Way.UP_DOWN
	return Way.ANY if is_equal_approx(absf(apart.x), absf(apart.y)) else Way.SINGLE


static func _middle_of(cluster: String) -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for input: String in INPUTS:
		if INPUTS[input]["cluster"] == cluster:
			total += INPUTS[input]["at"]
			count += 1
	return total / count


## True when a binding fits its group: one input for a single, or a pair that lies the way the group needs.
static func fits(group: String, binding: Array) -> bool:
	var need: Way = GROUPS[group]["way"]
	if need == Way.SINGLE:
		return binding.size() == 1 and INPUTS.has(binding[0])
	if binding.size() != 2:
		return false
	var way := way_of(binding[0], binding[1])
	if way == Way.SINGLE:
		return false
	return need == Way.ANY or way == Way.ANY or way == need


## The input event for an input's name.
static func event_of(input: String) -> InputEvent:
	match input:
		"lt": return _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
		"rt": return _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		"lb": return _button(JOY_BUTTON_LEFT_SHOULDER)
		"rb": return _button(JOY_BUTTON_RIGHT_SHOULDER)
		"ls_up": return _axis(JOY_AXIS_LEFT_Y, -1.0)
		"ls_down": return _axis(JOY_AXIS_LEFT_Y, 1.0)
		"ls_left": return _axis(JOY_AXIS_LEFT_X, -1.0)
		"ls_right": return _axis(JOY_AXIS_LEFT_X, 1.0)
		"l3": return _button(JOY_BUTTON_LEFT_STICK)
		"rs_up": return _axis(JOY_AXIS_RIGHT_Y, -1.0)
		"rs_down": return _axis(JOY_AXIS_RIGHT_Y, 1.0)
		"rs_left": return _axis(JOY_AXIS_RIGHT_X, -1.0)
		"rs_right": return _axis(JOY_AXIS_RIGHT_X, 1.0)
		"r3": return _button(JOY_BUTTON_RIGHT_STICK)
		# Godot names the face buttons by their place on an Xbox controller.
		"top": return _button(JOY_BUTTON_Y)
		"bottom": return _button(JOY_BUTTON_A)
		"left": return _button(JOY_BUTTON_X)
		"right": return _button(JOY_BUTTON_B)
		"dpad_up": return _button(JOY_BUTTON_DPAD_UP)
		"dpad_down": return _button(JOY_BUTTON_DPAD_DOWN)
		"dpad_left": return _button(JOY_BUTTON_DPAD_LEFT)
		"dpad_right": return _button(JOY_BUTTON_DPAD_RIGHT)
		"paddle1": return _button(JOY_BUTTON_PADDLE1)
		"paddle2": return _button(JOY_BUTTON_PADDLE2)
		"paddle3": return _button(JOY_BUTTON_PADDLE3)
		"paddle4": return _button(JOY_BUTTON_PADDLE4)
	push_error("no input named " + input)
	return InputEventJoypadButton.new()


static func _axis(axis: JoyAxis, direction: float) -> InputEvent:
	var input := InputEventJoypadMotion.new()
	input.axis = axis
	input.axis_value = direction
	return input


static func _button(button: JoyButton) -> InputEvent:
	var input := InputEventJoypadButton.new()
	input.button_index = button
	return input


## The layout saved for a kind of controller, or the Default layout when none is saved.
static func saved_for(kind: String) -> PadLayout:
	var layout := PadLayout.new()
	var config := ConfigFile.new()
	if file == "" or config.load(file) != OK or not config.has_section(kind):
		return layout
	var name: String = config.get_value(kind, "preset", "Default")
	layout.use_preset(name if PRESETS.has(name) else "Default")
	var saved: Dictionary = config.get_value(kind, "groups", {})
	for group: String in saved:
		if GROUPS.has(group) and saved[group] is Array and saved[group].all(func(binding: Variant) -> bool: return binding is Array and fits(group, binding)):
			layout.bind(group, saved[group])
	layout.invert_x = config.get_value(kind, "invert_x", false)
	layout.invert_y = config.get_value(kind, "invert_y", false)
	return layout


## Saves the layout for a kind of controller, so that the next controller of that kind starts with it.
func save(kind: String) -> void:
	if file == "":
		return
	var config := ConfigFile.new()
	config.load(file)
	config.set_value(kind, "preset", preset)
	config.set_value(kind, "groups", groups)
	config.set_value(kind, "invert_x", invert_x)
	config.set_value(kind, "invert_y", invert_y)
	config.save(file)


## The controls, one group a line. Each input is a word of word_of().
func help(kind: String) -> String:
	var lines: Array[String] = ["Layout: %s" % preset]
	for group: String in GROUPS:
		var names: Array[String] = []
		for binding: Array in groups.get(group, []):
			names.append(" / ".join(binding.map(func(input: String) -> String: return word_of(input, kind))))
		lines.append("  %s: %s" % [GROUPS[group]["name"], ", ".join(names)])
	return "\n".join(lines)


## An input in words on the screen: its name in braces, such as {rb}, which IconText shows as the input's icon. The
## letters of buttons differ from controller to controller, so the words never use them. A paddle has no icon, so it
## has its name on a kind of controller, such as "back paddle 1".
static func word_of(input: String, kind: String) -> String:
	return "{%s}" % input if PadDiagram.is_drawn(input) else Controls.input_name(input, kind)
