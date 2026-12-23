class_name PadEditor
extends VBoxContainer
## The page where a player sees their controller layout and changes it. The pause menu and the start screen show it.
##
## Up and down, or Select (the Back button), go through the labels on the picture: the left column top to bottom,
## then the right column, then Restore defaults at the bottom. The left column has the two switches that turn look
## round, under the look labels. A turns a switch on or off. Left and right change the starter layout.
##
## A on a group starts a change. The player presses the new button. For a pair, they press one button of the new
## pair. When only one button finishes the pair the way the group needs, the pair is done. Otherwise the picture
## rings the buttons that would finish it, and waits for one. Back cancels. A button that another group had goes to
## that group in a swap, and the picture flashes the groups that changed. See PadLayout.rebind(). A stick or trigger
## that is pushed when the change starts counts only after it comes back: so the stick that pointed the cursor at a
## label does not take the group by mistake.
##
## The player's cursor points at the labels, the switches, and Restore defaults, and at the < and > of the starter
## layout: see targets() and MenuCursor.
##
## Every change is saved at once for the player's kind of controller.

## The layout changed: the owner shows the new layout name.
signal changed

const NOT_SELECTED := Color(0.65, 0.68, 0.75)
## How long the groups that changed in a swap flash, in seconds.
const FLASH_TIME := 1.6
## The sticks and triggers that a change watches.
const AXES: Array[int] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
## How far a cursor's target for < or > reaches past the letter, in pixels.
const ARROW_PAD := 8.0

var seat: Seat
## What the player is on: a group of PadLayout.GROUPS, a switch of PadDiagram.TOGGLES, or PadDiagram.RESTORE.
var at := "move"
## While the player is choosing a new button: the first button they pressed, or "" before they press one.
var _picking := false
var _first := ""
## The sticks and triggers that were pushed past half when the change started. Each counts only after it comes back.
var _held: Array[int] = []
var _flash_left := 0.0
var _time := 0.0
var _note := ""

var _title := Label.new()
var _diagram := PadDiagram.new()
## What to press. It names a controller's buttons with their icons: see IconText.
var _help := IconText.new()


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 20)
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


## Starts on the first group, with nothing being changed.
func open(for_seat: Seat) -> void:
	seat = for_seat
	at = places()[0]
	_cancel()
	_flash_left = 0.0
	show_layout()


## True while the player is choosing a new button.
func is_picking() -> bool:
	return _picking


## Names the menu buttons under the picture: see PadDiagram.menu_buttons.
func use_menu_buttons(buttons: Array) -> void:
	_diagram.menu_buttons = buttons


## The places that up and down go through, in order. See PadDiagram.places().
func places() -> Array[String]:
	return PadDiagram.places()


## Handles one input of this page's player. Returns true when the page used it. B, Start, and Esc are left to the
## owner, except while the player is choosing a button.
func handle(event: InputEvent) -> bool:
	if _picking:
		return _handle_picking(event)
	if _is_back_button(event) or event.is_action_pressed("menu_down"):
		_move(1)
	elif event.is_action_pressed("menu_up"):
		_move(-1)
	elif event.is_action_pressed("menu_left") or event.is_action_pressed("menu_right"):
		seat.pad.step_preset(-1 if event.is_action_pressed("menu_left") else 1)
		_saved()
	elif event.is_action_pressed("menu_accept"):
		_choose()
	else:
		return false
	Sounds.play("click")
	show_layout()
	return true


func _move(direction: int) -> void:
	var all := places()
	at = all[posmod(all.find(at) + direction, all.size())]
	_note = ""


func _choose() -> void:
	match at:
		"invert_y":
			seat.pad.invert_y = not seat.pad.invert_y
			_saved()
		"invert_x":
			seat.pad.invert_x = not seat.pad.invert_x
			_saved()
		"restore":
			seat.pad.restore()
			_saved()
		_:
			if seat.device < 0:
				_note = "Changing buttons needs a controller."
			else:
				_picking = true
				_first = ""
				_note = ""
				_held = _axes_held()


## The sticks and triggers of the player's controller that are pushed past half now.
func _axes_held() -> Array[int]:
	var out: Array[int] = []
	for axis in AXES:
		if absf(Input.get_joy_axis(seat.device, axis)) > 0.5:
			out.append(axis)
	return out


## One input while the player chooses a new button. Back cancels. Other buttons, sticks, and triggers are the
## player's choice.
func _handle_picking(event: InputEvent) -> bool:
	if _is_back_button(event) or (event is InputEventKey and (event.is_action_pressed("menu_back") or event.is_action_pressed("menu"))):
		Sounds.play("click")
		_cancel()
		show_layout()
		return true
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return event is InputEventKey
	if event is InputEventJoypadMotion and event.axis in _held:
		# A stick that was pushed when the change started counts after it comes back.
		if absf(event.axis_value) <= 0.5:
			_held.erase(event.axis)
		return true
	var input := PadLayout.input_of(event)
	# The back paddles are not in the picture, so a player cannot choose them here.
	if input == "" or input == _first or not PadDiagram.is_drawn(input):
		return true
	Sounds.play("click")
	_take(input)
	show_layout()
	return true


## The player pressed a button for the group they are on.
func _take(input: String) -> void:
	if PadLayout.GROUPS[at]["way"] == PadLayout.Way.SINGLE:
		_finish([input])
		return
	if _first == "":
		var partners := PadLayout.partners_of(at, input)
		var straight: Array = partners[0]
		var diagonal: Array = partners[1]
		if straight.size() == 1:
			_finish(PadLayout.in_order(at, input, straight[0]))
		elif straight.is_empty() and diagonal.size() == 1:
			_finish(PadLayout.in_order(at, input, diagonal[0]))
		elif straight.is_empty() and diagonal.is_empty():
			_note = "That button does not make a pair for %s. Try another button." % PadLayout.GROUPS[at]["name"]
		else:
			_first = input
			_note = ""
	elif input in _ringed():
		_finish(PadLayout.in_order(at, _first, input))


func _finish(binding: Array) -> void:
	var swapped := seat.pad.rebind(at, binding)
	_diagram.flashing.assign(swapped)
	_flash_left = FLASH_TIME if not swapped.is_empty() else 0.0
	_note = "Swapped with %s." % ", ".join(swapped.map(func(group: String) -> String: return PadLayout.GROUPS[group]["name"])) if not swapped.is_empty() else ""
	_picking = false
	_first = ""
	_saved()


func _cancel() -> void:
	_picking = false
	_first = ""
	_note = ""
	_held.clear()


## What a cursor can point at on this tab, for MenuCursor, in the canvas's coordinates: the < and > of the starter
## layout, and its name between them, and each label, switch, and Restore defaults in the picture. The starter layout
## is "preset". It is not a place that up and down go through, so a cursor over it leaves the player where they are.
func targets() -> Array:
	var out: Array = []
	if seat == null:
		return out
	var left := _title.text.find("<")
	var right := _title.text.rfind(">")
	out.append(MenuCursor.target("preset", MenuCursor.text_rect(_title, left, 1, ARROW_PAD), -1))
	out.append(MenuCursor.target("preset", MenuCursor.text_rect(_title, right, 1, ARROW_PAD), 1))
	out.append(MenuCursor.target("preset", MenuCursor.text_rect(_title, left, right - left + 1, 0.0)))
	out.append_array(_diagram.targets())
	return out


## A press of A, or a click, with the cursor on a target: see targets(). < and > step the starter layout, and its name
## steps it on. On a label, a switch, or Restore defaults, it does what A does there.
func press(target: Dictionary) -> void:
	if target["place"] == "preset":
		var way: int = target["way"]
		seat.pad.step_preset(way if way != 0 else 1)
		_saved()
	else:
		at = target["place"]
		_choose()
	Sounds.play("click")
	show_layout()


## The buttons that would finish the pair that the player started.
func _ringed() -> Array[String]:
	var out: Array[String] = []
	if _first != "":
		var partners := PadLayout.partners_of(at, _first)
		out.assign((partners[0] + partners[1]).filter(PadDiagram.is_drawn))
	return out


func _saved() -> void:
	seat.save_pad()
	changed.emit()


static func _is_back_button(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _flash_left == 0.0:
		_diagram.flashing.clear()
	if _picking or not _diagram.flashing.is_empty():
		_diagram.pulse = 0.5 + 0.5 * sin(_time * TAU * 1.5)
		_diagram.queue_redraw()


## Shows the layout, what the player is on, and what to press.
func show_layout() -> void:
	if seat == null:
		return
	var pad := seat.pad
	_diagram.pad = pad
	_diagram.kind = seat.controller_kind()
	_diagram.lit = at
	_diagram.ringed = _ringed()
	_diagram.pressed = _first
	_diagram.queue_redraw()
	_title.text = "Controller layout:  <  %s%s  >" % [pad.preset, " (changed)" if pad.is_changed() else ""]
	_help.show_words(_help_text())


## What to press, on as few lines as fit the page: see StartDraw.lines_that_fit().
func _help_text() -> String:
	var parts: Array[String] = []
	var name: String = PadLayout.GROUPS[at]["name"] if PadLayout.GROUPS.has(at) else ""
	if _picking:
		var way: PadLayout.Way = PadLayout.GROUPS[at]["way"]
		if way == PadLayout.Way.SINGLE:
			parts.append("Press the new button for %s." % name)
		elif _first != "":
			parts.append("Now press one of the ringed buttons to finish the pair.")
		elif way == PadLayout.Way.ANY:
			parts.append("Press the new button for %s." % name.get_slice(" / ", 0))
		else:
			parts.append("Press either button of the new pair for %s." % name)
		parts.append("{back_button} cancels.")
	else:
		var what := "{bottom} changes %s." % name if name != "" else "{bottom} chooses."
		if at == "invert_y" or at == "invert_x":
			what = "{bottom} turns inverted look %s %s." % ["up / down" if at == "invert_y" else "left / right", "off" if (seat.pad.invert_y if at == "invert_y" else seat.pad.invert_x) else "on"]
		parts.append_array([what, "Up, down, or {back_button}: next.", "< > changes the starter layout."])
	var help := StartDraw.lines_that_fit(self, parts, size.x, _help.get_theme_font_size("normal_font_size"))
	return _note + "\n" + help if _note != "" else help


## The words of the help, with each icon as its name in braces. See IconText.
func help_words() -> String:
	return _help.words
