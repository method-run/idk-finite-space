class_name DevicePresses
extends RefCounted
## Which inputs count as a press on the start screen, and from which device. A press says which device a player
## wants: a press on a device that no player has joins a player, or gives the device to a player who waits for one.
## See Intro.
##
## A press is a button or key that goes down, a click, a stick pushed far, or a trigger pulled far. Small moves do not
## count: stick drift, a trigger that rests half pressed, the mouse moving, the wheel, and Shift, Ctrl, Alt, and the
## other keys that only change keys. See press_of().
##
## Steam Input can show one controller as two devices, so one press can come from both. So a press on a free
## controller waits GHOST_FRAMES frames before it counts. When the same press comes from another device in that time,
## or came a few frames before, the press counts once: only the first device gets it. A press that a player's own
## device made too does not count at all. So a ghost device can not join a player. See hold() and step().
##
## A test feeds it events, and steps it one frame at a time.

## How many frames a press on a free controller waits for the same press from another device. Steam Input sends both
## in the same frame, or a frame or two apart.
const GHOST_FRAMES := 4
## How far a stick must go from the middle to count as a press: well past the dead zone.
const STICK_PRESS := 0.6
## How far a trigger must be pulled to count as a press. Some triggers rest half pressed.
const TRIGGER_PRESS := 0.8
## Keys that only change other keys. Alone, they are no press, so a keyboard shortcut does not join a player.
const MODIFIER_KEYS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]

## The frames that step() counted.
var frame := 0
## The controllers whose last press came with the same press from another device. They look like ghosts, so the start
## screen does not count them as free controllers.
var ghosts := {}
## The presses of the last frames on controllers, each [device, input, frame, order, owned]. owned is true for a
## press on a player's own controller.
var _recent: Array = []
## The presses on free controllers that wait, each as in _recent.
var _held: Array = []
## For each controller and axis, the way that the stick or trigger is past its press now: 1, -1, or 0. A stick or a
## trigger counts once each time it goes past.
var _past := {}
## The number of the next press, so that the first of two presses in the same frame is known.
var _order := 0


## The device of an event: LobbyPlayer.KEYBOARD for a key or the mouse, the controller's number, or -1 for none.
static func device_of(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouse:
		return LobbyPlayer.KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	return -1


## The press that an event makes, such as "button 0", "axis 1 -", or "key" for a key or a click, or "" when it is no
## press. It keeps the way of each stick and trigger, so give it every event of a controller, once.
func press_of(event: InputEvent) -> String:
	if event is InputEventKey or event is InputEventMouseButton:
		return "key" if is_key_press(event) else ""
	if event is InputEventJoypadButton:
		return "button %d" % event.button_index if event.pressed else ""
	if event is InputEventJoypadMotion:
		var trigger: bool = event.axis == JOY_AXIS_TRIGGER_LEFT or event.axis == JOY_AXIS_TRIGGER_RIGHT
		var way := 0
		if trigger and event.axis_value >= TRIGGER_PRESS:
			way = 1
		elif not trigger and absf(event.axis_value) >= STICK_PRESS:
			way = 1 if event.axis_value > 0.0 else -1
		var key := "%d %d" % [event.device, event.axis]
		var before: int = _past.get(key, 0)
		_past[key] = way
		if way == 0 or way == before:
			return ""
		return "axis %d %s" % [event.axis, "+" if way > 0 else "-"]
	return ""


## True for a press of a key or a mouse button, but not of a key that only changes other keys, a key that repeats
## while it is held, or the wheel.
static func is_key_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and not event.keycode in MODIFIER_KEYS and not event.physical_keycode in MODIFIER_KEYS
	if event is InputEventMouseButton:
		var wheel: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
		return event.pressed and not wheel
	return false


## Notes a press on a player's own controller, so that the same press from a ghost device does not count.
func note(device: int, input: String) -> void:
	_recent.append([device, input, frame, _next_order(), true])


## Holds a press on a free controller, until step() lets it go. A controller that already has a press waiting keeps
## that one.
func hold(device: int, input: String) -> void:
	var press := [device, input, frame, _next_order(), false]
	_recent.append(press)
	if not _held.any(func(other: Array) -> bool: return other[0] == device):
		_held.append(press)


## Once a frame: the free controllers whose press waited GHOST_FRAMES frames and is no ghost's, in the order that
## their presses came.
func step() -> Array[int]:
	frame += 1
	var out: Array[int] = []
	for press: Array in _held.duplicate():
		if frame - press[2] < GHOST_FRAMES:
			continue
		_held.erase(press)
		if _is_ghost(press):
			ghosts[press[0]] = true
		else:
			ghosts.erase(press[0])
			out.append(press[0])
	_recent = _recent.filter(func(press: Array) -> bool: return frame - press[2] <= GHOST_FRAMES * 2)
	return out


## True while a press of this controller waits.
func is_holding(device: int) -> bool:
	return _held.any(func(press: Array) -> bool: return press[0] == device)


## True when the same press came from another device within GHOST_FRAMES frames: from a player's own device, or from
## a free device before this one.
func _is_ghost(press: Array) -> bool:
	for other: Array in _recent:
		if other[0] == press[0] or other[1] != press[1] or absi(other[2] - press[2]) > GHOST_FRAMES:
			continue
		if other[4] or other[3] < press[3]:
			return true
	return false


func _next_order() -> int:
	_order += 1
	return _order
