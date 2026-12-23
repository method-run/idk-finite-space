class_name KeyEditor
extends VBoxContainer
## The page where a keyboard player sees and changes their keys: the keyboard page of their menu in a match, and the
## Keyboard tab of ControlsPage on the start screen. It looks as the controller page does (PadEditor): a title, a
## picture of the keys, and what to press under it. See KeyDiagram.
##
## Up and down go through the actions on the picture, label by label. A pair has two actions, such as Forward and Back.
## Then they go through each way of the mouse and the wheel, and last to Restore defaults.
##
## Enter on an action starts a change: the player presses the new key or mouse button. Its key caps pulse while they
## choose. Esc cancels. Esc, F1, and F2 are fixed, so they cannot be chosen. A key that another action had goes to that
## action in a swap, and the picture flashes the actions that changed: see KeyLayout.rebind(). Left and right, or
## Enter, change what a way of the mouse or wheel drives.
##
## The player's cursor points at each action, at the < and > of each way of the mouse and wheel, and at Restore
## defaults: see KeyDiagram.targets() and MenuCursor.
##
## Every change is saved at once for the player's number.

## The layout changed: the owner shows it.
signal changed

const NOT_SELECTED := Color(0.65, 0.68, 0.75)
## How long the actions that changed in a swap flash, in seconds, as on the controller page.
const FLASH_TIME := PadEditor.FLASH_TIME

var seat: Seat
## What the player is on: an action, one of KeyLayout.AXES, or "restore".
var at := "forward"
var _picking := false
var _note := ""
var _flash_left := 0.0
var _time := 0.0

var _title := Label.new()
var _diagram := KeyDiagram.new()
var _help := IconText.new()


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 20)
	_title.clip_text = true
	add_child(_title)
	_diagram.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_diagram)
	_help.add_theme_font_size_override("normal_font_size", 13)
	_help.add_theme_color_override("default_color", NOT_SELECTED)
	# The help does not wrap: a wrapping label in a box with no width yet asks for a huge height. Its parts go on as
	# few lines as fit the page's width instead: see _help_text().
	_help.clip = true
	add_child(_help)
	resized.connect(show_layout)


## Sets the size of the title's words. A short page has smaller words, so that the picture has more room.
func use_title_size(size_px: int) -> void:
	_title.add_theme_font_size_override("font_size", size_px)


## The places, in the order that up and down go through them. See KeyDiagram.places().
static func places() -> Array[String]:
	return KeyDiagram.places()


## Starts on the first action, with nothing being changed.
func open(for_seat: Seat) -> void:
	seat = for_seat
	at = places()[0]
	_picking = false
	_note = ""
	_flash_left = 0.0
	_diagram.flashing.clear()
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


## Enter on a place: Restore defaults restores the keys, a way of the mouse or wheel steps what it drives that way (-1
## or 1), and an action starts a change.
func _choose(way: int) -> void:
	if at == KeyDiagram.RESTORE:
		seat.keys.restore()
		_flash([])
		_note = ""
		_saved()
	elif at in KeyLayout.AXES:
		_step_axis(way)
	else:
		_picking = true
		_note = ""


## What a cursor can point at on this page, for MenuCursor, in the canvas's coordinates. See KeyDiagram.targets().
func targets() -> Array:
	if seat == null or seat.keys == null:
		return []
	return _diagram.targets()


## A press of A, or a click, with the cursor on a target: see targets(). It does what Enter does there. The < and > of
## a way of the mouse or wheel step what it drives that way.
func press(target: Dictionary) -> void:
	if seat == null or seat.keys == null:
		return
	at = target["place"]
	var way: int = target["way"]
	_choose(way if way != 0 else 1)
	Sounds.play("click")
	show_layout()


## The page has no list that scrolls: the picture fits its room. See MenuCursor.scroll_edges().
func scroller() -> ScrollContainer:
	return null


func _move(direction: int) -> void:
	var all := places()
	at = all[posmod(all.find(at) + direction, all.size())]
	_note = ""


func _step_axis(direction: int) -> void:
	var other := seat.keys.step_axis(at, direction)
	_flash([other] if other != "" else [])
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
		var swapped := seat.keys.rebind(at, input)
		_flash(swapped)
		_note = "Swapped with %s." % ", ".join(swapped.map(func(action: String) -> String: return KeyLayout.action_name(action))) if not swapped.is_empty() else ""
		_picking = false
		_saved()
	Sounds.play("click")
	show_layout()
	return true


## The places that changed in a swap flash for a moment.
func _flash(places_changed: Array) -> void:
	_diagram.flashing.assign(places_changed)
	_flash_left = FLASH_TIME if not places_changed.is_empty() else 0.0


func _saved() -> void:
	seat.save_keys()
	changed.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _flash_left == 0.0 and not _diagram.flashing.is_empty():
		_diagram.flashing.clear()
		_diagram.queue_redraw()
	if _picking or not _diagram.flashing.is_empty():
		_diagram.pulse = 0.5 + 0.5 * sin(_time * TAU * 1.5)
		_diagram.queue_redraw()


## Shows the keys, what the player is on, and what to press.
func show_layout() -> void:
	if seat == null or seat.keys == null:
		return
	_diagram.keys = seat.keys
	_diagram.lit = at
	_diagram.picking = _picking
	_diagram.queue_redraw()
	_title.text = "Keyboard and mouse%s" % ("  (changed)" if seat.keys.is_changed() else "")
	_help.show_words(_help_text())


## What to press, on as few lines as fit the page: see StartDraw.lines_that_fit().
func _help_text() -> String:
	var parts: Array[String] = []
	if _picking:
		parts.append_array(["Press the new key or mouse button for %s." % KeyLayout.action_name(at), "Esc cancels."])
	elif at in KeyLayout.AXES:
		parts.append_array(["Left, right, or Enter: what %s drives." % KeyLayout.AXIS_NAMES[at].to_lower(), "Up and down: next."])
	elif at == KeyDiagram.RESTORE:
		parts.append_array(["Enter puts back the default keys.", "Up and down: next."])
	else:
		parts.append_array(["Enter changes %s." % KeyLayout.action_name(at), "Up and down: next."])
	var help := StartDraw.lines_that_fit(self, parts, size.x, _help.get_theme_font_size("normal_font_size"))
	return _note + "\n" + help if _note != "" else help


## The words of the help.
func help_words() -> String:
	return _help.words
