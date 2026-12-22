class_name MenuCursor
extends Control
## One player's cursor in a menu: a small ring in their colour. The player's left stick moves it. The mouse moves the
## cursor of the player who has the keyboard. See docs/controls.md, "The menu cursor".
##
## Each player is in one of two modes. In cycling mode, the D-pad and Select go from place to place, as they always
## did, and the cursor hides. A push of the left stick past its dead zone shows the cursor: cursor mode. The cursor
## shows over the place that the player is on, and moves from there. The place under it becomes the player's place,
## so it is gold, and A acts on it. A press of the D-pad or Select hides the cursor again, and the press moves on from
## the place that the cursor was on last. The cursor shows again at the next push of the stick, after the stick comes
## back to the middle. See is_cycling().
##
## Each menu gives the cursor its targets: a list of {place, rect, way}, with each rect in the canvas's coordinates.
## way is 0 for a place itself, and -1 or 1 for the left or right arrow of a value. Over a target, the cursor is lit.
## Over anything else, such as another player's card, it is dim, and A does nothing there. The menu keeps the cursor in
## its own part of the screen: see area.
##
## The cursor moves in the menu's units. The game stretches them with the window, as it stretches every word and line
## of the menus. So the cursor crosses a menu in the same time in a window of any size.

## How fast the cursor moves at a full push, and at a push just past the dead zone, in units a second. Between them,
## the speed grows with the square of the push, so a small push gives fine control.
const FASTEST := 1100.0
const SLOWEST := 60.0
## How fast the speed builds up while the stick is pushed, in units a second, each second. So a short push moves the
## cursor a short way, and a long push crosses the screen in about a second.
const ACCELERATION := 3000.0
## How big the ring is, in units.
const RADIUS := 9.0
## A list scrolls while the cursor is this close to its top or bottom edge, in units, at up to SCROLL_SPEED units a
## second.
const EDGE := 28.0
const SCROLL_SPEED := 480.0

## The player's colour.
var colour := Color.WHITE:
	set(value):
		if value != colour:
			colour = value
			queue_redraw()
## Where the cursor points, in the canvas's coordinates.
var point := Vector2.ZERO
## True in cursor mode, while the cursor shows.
var shown := false
## The target under the cursor at the last look, or {} for none. See hover().
var hovered := {}
## Where the cursor stays, in the canvas's coordinates: a player's card while they customize, for one. With no area,
## the cursor stays in its own rect, which is the menu's.
var area := Rect2():
	set(value):
		if value != area:
			area = value
			if shown:
				_put(point)

## How fast the cursor moves now, in units a second.
var _speed := 0.0
## True while the cursor waits for the stick to come back to the middle: see wait_for_centre().
var _waiting := false
## True once the cursor has a point of its own. Before that, it first shows over the player's place, or in the middle.
var _placed := false
## The part of a unit that a list still has to scroll: see scroll_edges().
var _scroll_left := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## A target for the cursor: a place of a menu, its rect in the canvas's coordinates, and way: 0 for the place itself,
## or -1 or 1 for its left or right arrow.
static func target(place: String, rect: Rect2, way := 0) -> Dictionary:
	return {"place": place, "rect": rect, "way": way}


## The left stick of a controller. A player with no controller has none.
static func stick_of(device: int) -> Vector2:
	if device < 0:
		return Vector2.ZERO
	return Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))


## How far a stick is pushed past the dead zone, from 0 to 1. The dead zone is the game's own: see Controls.
static func push_of(stick: Vector2) -> float:
	return clampf(inverse_lerp(Controls.STICK_DEADZONE, 1.0, stick.length()), 0.0, 1.0)


## The speed that a push builds up to, in units a second.
static func top_speed(push: float) -> float:
	return lerpf(SLOWEST, FASTEST, push * push) if push > 0.0 else 0.0


## True for a press that cycles: the D-pad or Select on a controller, or an arrow key, W, A, S, D, or Tab on the
## keyboard. It hides the cursor, and then it does what it always did.
static func is_cycling(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_BACK]
	if not event is InputEventKey or not event.pressed or event.echo:
		return false
	if event.physical_keycode == KEY_TAB:
		return true
	for action: String in ["menu_up", "menu_down", "menu_left", "menu_right"]:
		if event.is_action_pressed(action):
			return true
	return false


## True for a press of A: the bottom face button, which is Cross on PlayStation, and B on Nintendo.
static func is_press(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A


## True for a click of the left mouse button.
static func is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


## The target at a point, or {}. An arrow comes first, since it is inside its value's place.
static func target_at(targets: Array, at: Vector2) -> Dictionary:
	var whole := {}
	for each: Dictionary in targets:
		var rect: Rect2 = each["rect"]
		if not rect.has_point(at):
			continue
		if each["way"] != 0:
			return each
		if whole.is_empty():
			whole = each
	return whole


## The rect of some of a label's letters, count of them from index, in the canvas's coordinates, with pad more on the
## left and the right. It finds an arrow in a line of words, such as "<  Default  >". The label has one line, aligned
## left.
static func text_rect(label: Label, index: int, count: int, pad: float) -> Rect2:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var rect := label.get_global_rect()
	var from := font.get_string_size(label.text.left(index), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var width := font.get_string_size(label.text.substr(index, count), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return Rect2(rect.position.x + from - pad, rect.position.y, width + pad * 2.0, rect.size.y)


## One frame of the cursor: the stick moves it, and shows it, and then the cursor finds the target under it. targets
## gives the menu's targets. place is the place that the player is on, where the cursor first shows. Returns the
## target under the cursor, or {} while it hides or is over nothing.
func update(stick: Vector2, delta: float, targets: Callable, place: String) -> Dictionary:
	var push := push_of(stick)
	if push <= 0.0:
		_speed = 0.0
		_waiting = false
	elif not _waiting:
		if not shown:
			appear(targets.call(), place)
		_speed = minf(_speed + ACCELERATION * delta, top_speed(push))
		_put(point + stick.normalized() * _speed * delta)
	if not shown:
		return {}
	return hover(targets.call())


## Shows the cursor over the place that the player is on. It stays where it was, if that is over the place. Else it
## goes to the middle of the place.
func appear(targets: Array, place: String) -> void:
	shown = true
	if not _placed or target_at(targets, point).get("place", "") != place:
		for each: Dictionary in targets:
			if each["place"] == place and each["way"] == 0:
				point = (each["rect"] as Rect2).get_center()
				_placed = true
				break
	if not _placed:
		point = _room().get_center()
		_placed = true
	_put(point)


## The mouse: the cursor shows, and points where the mouse is.
func point_at(where: Vector2) -> void:
	shown = true
	_placed = true
	_put(where)


## Cycling mode: the cursor hides. It shows again at the next push of the stick, after the stick comes back to the
## middle, so a stick that is still pushed does not show it at once.
func disappear() -> void:
	shown = false
	hovered = {}
	wait_for_centre()
	queue_redraw()


## While a player chooses a new button or key, the stick is theirs to choose. So the cursor does not move, and after
## the choice it waits until the stick comes back to the middle.
func wait_for_centre() -> void:
	_waiting = true
	_speed = 0.0


## The target under the cursor, from a list of targets, or {}. Over a target, the cursor is lit, and dim otherwise.
func hover(targets: Array) -> Dictionary:
	var found := target_at(targets, point) if shown else {}
	if found != hovered:
		hovered = found
		queue_redraw()
	return found


## A list that scrolls, under the cursor: while the cursor is near its top or bottom edge, the list scrolls that way.
## So the cursor reaches every row, as up and down do.
func scroll_edges(list: ScrollContainer, delta: float) -> void:
	if not shown or list == null or not list.is_visible_in_tree():
		_scroll_left = 0.0
		return
	var rect := list.get_global_rect()
	var way := 0.0
	if point.x >= rect.position.x and point.x <= rect.end.x:
		if point.y < rect.position.y + EDGE:
			way = -clampf((rect.position.y + EDGE - point.y) / EDGE, 0.0, 1.0)
		elif point.y > rect.end.y - EDGE:
			way = clampf((point.y - rect.end.y + EDGE) / EDGE, 0.0, 1.0)
	if way == 0.0:
		_scroll_left = 0.0
		return
	_scroll_left += way * SCROLL_SPEED * delta
	var whole := int(_scroll_left)
	_scroll_left -= whole
	list.scroll_vertical += whole


## Where the cursor may go: its area, or its own rect.
func _room() -> Rect2:
	return area if area.has_area() else get_global_rect()


## Moves the cursor to a point, kept inside its room.
func _put(where: Vector2) -> void:
	var room := _room()
	point = where.clamp(room.position, room.end) if room.has_area() else where
	queue_redraw()


## A ring in the player's colour, with a dark rim so that it shows on any colour. Over a target, the ring is lit, with
## a dot in the middle, or over an arrow, a small arrow that says which way A steps the value. Over nothing, it is dim.
func _draw() -> void:
	if not shown:
		return
	var at := get_global_transform().affine_inverse() * point
	var lit := not hovered.is_empty()
	var strength := 1.0 if lit else 0.45
	draw_arc(at, RADIUS, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.55 * strength), 5.0, true)
	draw_arc(at, RADIUS, 0.0, TAU, 32, Color(colour, strength), 2.4 if lit else 1.6, true)
	if not lit:
		return
	var middle := colour.lerp(Color.WHITE, 0.35)
	var way: int = hovered["way"]
	if way == 0:
		draw_circle(at, 2.6, middle, true, -1.0, true)
	else:
		StartDraw.arrow(self, at, way, 7.0, middle)
