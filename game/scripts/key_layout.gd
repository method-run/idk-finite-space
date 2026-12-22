class_name KeyLayout
extends RefCounted
## One player's keyboard and mouse layout: which keys and mouse buttons do which action, and which action pair each
## way of the mouse and the wheel drives.
##
## An input is a number: a key is its physical key code, so that a layout works on every keyboard by place, and a
## mouse button is its button number, negative. Each action can have more than one input: the left mouse button and
## F both fire. A new input for an action replaces all of its inputs. An input that another action had goes to that
## action in a swap, as on the controller: see PadLayout.rebind().
##
## The mouse and the wheel drive action pairs of PadLayout.GROUPS, such as look left / right. Moving the mouse right,
## down, or the wheel down or right, does the second action of the pair: turn right, or pitch down.
##
## Esc opens the menu, F1 changes the controller layout, and F2 the level. Those are fixed: see Controls.
##
## The layout is saved by player number, so that it comes back next time.

## The ways of the mouse and the wheel.
const AXES: Array[String] = ["mouse_x", "mouse_y", "wheel_y", "wheel_x"]
const AXIS_NAMES := {"mouse_x": "Mouse left / right", "mouse_y": "Mouse up / down", "wheel_y": "Wheel up / down", "wheel_x": "Wheel left / right"}
const DEFAULT_KEYS := {
	"forward": [KEY_W], "back": [KEY_S], "slide_left": [KEY_A], "slide_right": [KEY_D],
	"slide_up": [KEY_SPACE], "slide_down": [KEY_SHIFT],
	"turn_left": [KEY_LEFT], "turn_right": [KEY_RIGHT], "pitch_up": [KEY_UP], "pitch_down": [KEY_DOWN],
	"roll_left": [KEY_Q], "roll_right": [KEY_E],
	"hue_left": [KEY_Z], "hue_right": [KEY_X],
	"fire": [-MOUSE_BUTTON_LEFT, KEY_F], "afterburner": [-MOUSE_BUTTON_RIGHT, KEY_CTRL], "next_view": [KEY_C],
	"lock": [KEY_T, -MOUSE_BUTTON_MIDDLE],
}
const DEFAULT_AXES := {"mouse_x": "look_x", "mouse_y": "look_y", "wheel_y": "", "wheel_x": ""}
## Keys that the player cannot choose, since they are fixed.
const FIXED: Array[int] = [KEY_ESCAPE, KEY_F1, KEY_F2]
## How long one notch of the wheel does its action at full strength, in reads of the pilot: 0.1 seconds.
const WHEEL_READS := 6.0

## For each action, its inputs.
var keys := {}
## For each of AXES, the group it drives, or "" for none.
var axes := {}


func _init() -> void:
	restore()


## Goes back to the default layout.
func restore() -> void:
	keys = DEFAULT_KEYS.duplicate(true)
	axes = DEFAULT_AXES.duplicate()


func is_changed() -> bool:
	return keys != DEFAULT_KEYS or axes != DEFAULT_AXES


## Every action that a key can do, in the order of PadLayout.GROUPS.
static func actions() -> Array[String]:
	var out: Array[String] = []
	for group: String in PadLayout.GROUPS:
		out.append_array(PadLayout.GROUPS[group]["actions"])
	return out


## The groups that the mouse and the wheel can drive: every pair.
static func pair_groups() -> Array[String]:
	var out: Array[String] = []
	for group: String in PadLayout.GROUPS:
		if PadLayout.GROUPS[group]["actions"].size() == 2:
			out.append(group)
	return out


## The name of an action, for the player: "Strafe left" from the group "Strafe left / right".
static func action_name(action: String) -> String:
	for group: String in PadLayout.GROUPS:
		var at: int = PadLayout.GROUPS[group]["actions"].find(action)
		if at < 0:
			continue
		var name: String = PadLayout.GROUPS[group]["name"]
		if not name.contains(" / "):
			return name
		var halves := name.split(" / ")
		if at == 0:
			return halves[0]
		# "Strafe left / right" gives "Strafe right", and "Forward / back" gives "Back".
		var words := halves[0].split(" ")
		return halves[1].capitalize() if words.size() == 1 else " ".join(words.slice(0, words.size() - 1)) + " " + halves[1]
	return action


## The input that an event presses: a key that goes down, or a mouse button other than the wheel. Returns 0 for
## any other event.
static func input_of(event: InputEvent) -> int:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if event is InputEventMouseButton and event.pressed and not _is_wheel(event.button_index):
		return -event.button_index
	return 0


static func _is_wheel(button: MouseButton) -> bool:
	return button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]


## The name of an input: "W", "Space", "Left click".
static func input_name(input: int) -> String:
	if input >= 0:
		return OS.get_keycode_string(input)
	match -input:
		MOUSE_BUTTON_LEFT: return "Left click"
		MOUSE_BUTTON_RIGHT: return "Right click"
		MOUSE_BUTTON_MIDDLE: return "Middle click"
	return "Mouse %d" % -input


## Gives an action one new input, in place of all its inputs. The action that had the input takes this action's
## first old input, in a swap. Returns the actions that changed in the swap.
func rebind(action: String, input: int) -> Array[String]:
	var old: Array = keys.get(action, [])
	var changed: Array[String] = []
	for other: String in keys:
		if other != action and input in keys[other]:
			var theirs: Array = keys[other].duplicate()
			var free: Array = old.filter(func(key: int) -> bool: return key != input and not _is_used(key, action))
			if free.is_empty():
				theirs.erase(input)
			else:
				theirs[theirs.find(input)] = free[0]
			keys[other] = theirs
			changed.append(other)
	keys[action] = [input]
	return changed


func _is_used(key: int, besides: String) -> bool:
	for other: String in keys:
		if other != besides and key in keys[other]:
			return true
	return false


## Sets the group that a way of the mouse or wheel drives. Another way that drove that group takes this way's old
## group, in a swap. Returns that other way, or "".
func set_axis(axis: String, group: String) -> String:
	var old: String = axes[axis]
	for other: String in axes:
		if other != axis and group != "" and axes[other] == group:
			axes[other] = old
			axes[axis] = group
			return other
	axes[axis] = group
	return ""


## The next group for a way of the mouse or wheel, in direction 1 or -1, through every pair and none.
func step_axis(axis: String, direction: int) -> String:
	var choices: Array[String] = [""]
	choices.append_array(pair_groups())
	return set_axis(axis, choices[posmod(choices.find(axes[axis]) + direction, choices.size())])


## How strongly the player does an action on the keyboard and mouse buttons: 0 or 1.
func strength(action: String) -> float:
	for input: int in keys.get(action, []):
		if input >= 0 and Input.is_physical_key_pressed(input):
			return 1.0
		if input < 0 and Input.is_mouse_button_pressed(-input):
			return 1.0
	return 0.0


## True when an event is a fresh press of one of an action's inputs.
func pressed(event: InputEvent, action: String) -> bool:
	var input := input_of(event)
	return input != 0 and input in keys.get(action, [])


## How strongly the mouse and wheel do each action, from how far the mouse moved and the wheel turned. moved is
## already scaled, so that 1 is full strength. Returns action names with their strength, above 0.
func analog(moved: Vector2, wheel: Vector2) -> Dictionary:
	var out := {}
	var values := {"mouse_x": moved.x, "mouse_y": moved.y, "wheel_y": wheel.y, "wheel_x": wheel.x}
	for axis: String in AXES:
		var group: String = axes.get(axis, "")
		if group == "" or is_zero_approx(values[axis]):
			continue
		var pair: Array = PadLayout.GROUPS[group]["actions"]
		var action: String = pair[1] if values[axis] > 0.0 else pair[0]
		out[action] = out.get(action, 0.0) + absf(values[axis])
	return out


## The controls, one action a line, for the help.
func help() -> String:
	var lines: Array[String] = ["Keyboard:"]
	for action in actions():
		lines.append("  %s: %s" % [action_name(action), names_of(action)])
	for axis: String in AXES:
		if axes[axis] != "":
			lines.append("  %s: %s" % [AXIS_NAMES[axis], PadLayout.GROUPS[axes[axis]]["name"]])
	return "\n".join(lines)


## An action's inputs, by name, as in "Left click, F".
func names_of(action: String) -> String:
	var names: Array[String] = []
	for input: int in keys.get(action, []):
		names.append(input_name(input))
	return ", ".join(names) if not names.is_empty() else "Not set"


## The layout saved for a player number, or the default when none is saved.
static func saved_for(player: int) -> KeyLayout:
	var layout := KeyLayout.new()
	var config := ConfigFile.new()
	var section := "keyboard_player_%d" % player
	if PadLayout.file == "" or config.load(PadLayout.file) != OK or not config.has_section(section):
		return layout
	var saved_keys: Variant = config.get_value(section, "keys", {})
	if saved_keys is Dictionary:
		for action: String in saved_keys:
			if action in actions() and saved_keys[action] is Array and saved_keys[action].all(func(input: Variant) -> bool: return input is int):
				layout.keys[action] = saved_keys[action]
	var saved_axes: Variant = config.get_value(section, "axes", {})
	if saved_axes is Dictionary:
		for axis: String in saved_axes:
			if axis in AXES and (saved_axes[axis] == "" or saved_axes[axis] in pair_groups()):
				layout.axes[axis] = saved_axes[axis]
	return layout


func save(player: int) -> void:
	if PadLayout.file == "":
		return
	var config := ConfigFile.new()
	config.load(PadLayout.file)
	var section := "keyboard_player_%d" % player
	config.set_value(section, "keys", keys)
	config.set_value(section, "axes", axes)
	config.save(PadLayout.file)
