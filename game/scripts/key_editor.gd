class_name KeyEditor
extends VBoxContainer
## The page where a keyboard player sees and changes their keys: the Keyboard tab of ControlsPage.
##
## A list gives each action with its keys and mouse buttons, then each way of the mouse and the wheel with the action
## pair it drives, then Restore defaults. Up and down move in the list.
##
## Enter on an action starts a change: the player presses the new key or mouse button. Esc cancels. Esc, F1, and F2
## are fixed, so they cannot be chosen. A key that another action had goes to that action in a swap: see
## KeyLayout.rebind(). Left and right, or Enter, change what a way of the mouse or wheel drives.
##
## The player's cursor points at the rows, and at the < and > of each way of the mouse and wheel: see targets() and
## MenuCursor.
##
## Every change is saved at once for the player's number.

## The layout changed: the owner shows it.
signal changed

const SELECTED := Color(1.0, 1.0, 1.0)
const NOT_SELECTED := Color(0.65, 0.68, 0.75)
const CHANGED := Color(1.0, 0.82, 0.3)
## How far a cursor's target for < or > reaches past the letter, in pixels.
const ARROW_PAD := 6.0

var seat: Seat
## What the player is on: an action, one of KeyLayout.AXES, or "restore".
var at := "forward"
var _picking := false
var _note := ""
## The actions that changed in the last swap, shown in gold.
var _swapped: Array[String] = []

var _title := Label.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _rows := {}
var _help := Label.new()


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 20)
	add_child(_title)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	for place in places():
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 14)
		_list.add_child(row)
		_rows[place] = row
	_help.add_theme_font_size_override("font_size", 13)
	_help.add_theme_color_override("font_color", NOT_SELECTED)
	_help.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_help.clip_text = true
	add_child(_help)


## The rows, in order: every action, every way of the mouse and wheel, and Restore defaults.
static func places() -> Array[String]:
	var out := KeyLayout.actions()
	out.append_array(KeyLayout.AXES)
	out.append("restore")
	return out


## Starts on the first row, with nothing being changed.
func open(for_seat: Seat) -> void:
	seat = for_seat
	at = places()[0]
	_picking = false
	_note = ""
	_swapped.clear()
	show_layout()


func is_picking() -> bool:
	return _picking


## Handles one input of this page's player. Returns true when the page used it. Esc, B, and Start are left to the
## owner, except while the player is choosing a key.
func handle(event: InputEvent) -> bool:
	if seat == null or seat.keys == null:
		return false
	if _picking:
		return _handle_picking(event)
	if event.is_action_pressed("menu_down"):
		_move(1)
	elif event.is_action_pressed("menu_up"):
		_move(-1)
	elif (event.is_action_pressed("menu_left") or event.is_action_pressed("menu_right")) and at in KeyLayout.AXES:
		_step_axis(-1 if event.is_action_pressed("menu_left") else 1)
	elif event.is_action_pressed("menu_accept"):
		_choose(1)
	else:
		return false
	Sounds.play("click")
	show_layout()
	return true


## Enter on a row: Restore defaults restores the keys, a way of the mouse or wheel steps what it drives that way (-1 or
## 1), and an action starts a change.
func _choose(way: int) -> void:
	if at == "restore":
		seat.keys.restore()
		_swapped.clear()
		_saved()
	elif at in KeyLayout.AXES:
		_step_axis(way)
	else:
		_picking = true
		_note = ""


## What a cursor can point at on this tab, for MenuCursor, in the canvas's coordinates: the words of each row that
## shows, and the < and > of each way of the mouse and wheel. The list draws only words, so the cursor finds a row only
## near its words.
func targets() -> Array:
	var out: Array = []
	if seat == null or seat.keys == null:
		return out
	var room := _scroll.get_global_rect()
	for place: String in _rows:
		var row: Label = _rows[place]
		var rect := MenuCursor.text_rect(row, 0, row.text.length(), 12.0).intersection(room)
		if not rect.has_area():
			continue
		if place in KeyLayout.AXES:
			var arrows := [[row.text.find("<"), -1], [row.text.rfind(">"), 1]]
			for arrow: Array in arrows:
				var zone := MenuCursor.text_rect(row, arrow[0], 1, ARROW_PAD).intersection(room)
				if zone.has_area():
					out.append(MenuCursor.target(place, zone, arrow[1]))
		out.append(MenuCursor.target(place, rect))
	return out


## A press of A, or a click, with the cursor on a row: see targets(). It does what Enter does there. The < and > of a
## way of the mouse or wheel step what it drives that way.
func press(target: Dictionary) -> void:
	if seat == null or seat.keys == null:
		return
	at = target["place"]
	var way: int = target["way"]
	_choose(way if way != 0 else 1)
	Sounds.play("click")
	show_layout()


## The list, which a cursor scrolls at its top and bottom edges.
func scroller() -> ScrollContainer:
	return _scroll


func _move(direction: int) -> void:
	var all := places()
	at = all[posmod(all.find(at) + direction, all.size())]
	_note = ""


func _step_axis(direction: int) -> void:
	var other := seat.keys.step_axis(at, direction)
	_swapped.clear()
	_note = "Swapped with %s." % KeyLayout.AXIS_NAMES[other] if other != "" else ""
	_saved()


## One input while the player chooses a new key: a key or a mouse button. Esc, or Back on a controller, cancels.
func _handle_picking(event: InputEvent) -> bool:
	var cancel: bool = event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE
	cancel = cancel or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK)
	if cancel:
		Sounds.play("click")
		_picking = false
		show_layout()
		return true
	var input := KeyLayout.input_of(event)
	if input == 0:
		return event is InputEventKey or event is InputEventMouseButton
	if input in KeyLayout.FIXED:
		_note = "%s is fixed. Choose another key." % KeyLayout.input_name(input)
	else:
		_swapped = seat.keys.rebind(at, input)
		_note = "Swapped with %s." % ", ".join(_swapped.map(func(action: String) -> String: return KeyLayout.action_name(action))) if not _swapped.is_empty() else ""
		_picking = false
		_saved()
	Sounds.play("click")
	show_layout()
	return true


func _saved() -> void:
	seat.save_keys()
	changed.emit()


## Shows the list, what the player is on, and what to press.
func show_layout() -> void:
	if seat == null or seat.keys == null:
		return
	var keys := seat.keys
	_title.text = "Keyboard and mouse%s" % (" (changed)" if keys.is_changed() else "")
	for place: String in _rows:
		var row: Label = _rows[place]
		var text := ""
		if place == "restore":
			text = "Restore defaults"
		elif place in KeyLayout.AXES:
			var group: String = keys.axes[place]
			text = "%s:  <  %s  >" % [KeyLayout.AXIS_NAMES[place], PadLayout.GROUPS[group]["name"] if group != "" else "nothing"]
		else:
			text = "%s:  %s" % [KeyLayout.action_name(place), "press a key or mouse button..." if _picking and place == at else keys.names_of(place)]
		row.text = ("> " if place == at else "  ") + text
		var colour := SELECTED if place == at else (CHANGED if place in _swapped else NOT_SELECTED)
		row.add_theme_color_override("font_color", colour)
	_scroll.ensure_control_visible.call_deferred(_rows[at])
	var lines: Array[String] = []
	if _note != "":
		lines.append(_note)
	if _picking:
		lines.append("Press the new key or mouse button for %s.   Esc cancels." % KeyLayout.action_name(at))
	elif at in KeyLayout.AXES:
		lines.append("< > or Enter: what %s drives.   Up and down: next." % KeyLayout.AXIS_NAMES[at].to_lower())
	else:
		lines.append("Enter changes it.   Up and down: next.")
	_help.text = "   ".join(lines)
