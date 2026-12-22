class_name PlayerMenu
extends CanvasLayer
## One player's menu, over their own part of the screen. The game pauses while half or more of the players, or player 1, have it open.
##
## The D-pad or arrow keys move up and down, and left and right change a setting.
## A or Enter chooses. B, Backspace, Start, or Esc closes the menu. The world does what the player chooses. The words on
## the screen name a controller's buttons with their icons, not with these letters: see help_line() and IconText.
##
## A on the controller layout opens the page where the player sees and changes their controls: see ControlsPage.
## B goes back to the list.
##
## The player's left stick moves their cursor, a ring in their colour, and for the keyboard player, the mouse moves it
## too. The cursor stays in the player's own part of the screen. The item under it is the one that the player is on,
## and A or a click chooses it. While the cursor shows, the setting that the player is on has < and > at its ends: a
## press on one steps the setting that way. The D-pad, Select, and the arrow keys hide the cursor. Start still closes
## the menu. See MenuCursor.

## The player chose item. direction is -1 or 1 for left or right on a setting, and 0 for A or Enter.
signal chosen(item: String, direction: int)
## The player changed their layout on the layout page.
signal layout_changed

## The items, in order. The world gives each one its text: see show_items().
const ITEMS: Array[String] = ["resume", "split", "colour", "layout", "invert_y", "invert_x", "handicap", "bots", "difficulty", "bots_fight", "drones", "win", "next_level", "quit"]
## Items that left and right change.
const SETTINGS: Array[String] = ["split", "colour", "layout", "invert_y", "invert_x", "handicap", "bots", "difficulty", "bots_fight", "drones", "win"]
const SELECTED := Color(1.0, 1.0, 1.0)
const NOT_SELECTED := Color(0.65, 0.68, 0.75)

var is_open := false
var selected := 0
## Where this menu's part of the screen starts, in the screen's layout: see PlayerView.place(). The mouse's position
## comes in the whole screen's units, and the menu's start at this point.
var screen_position := Vector2.ZERO

var _shade := ColorRect.new()
var _title := Label.new()
var _labels: Array[Label] = []
## The words of each item, without the mark of the item that the player is on.
var _texts: Array[String] = []
## The controls help. It names a controller's buttons with their icons: see IconText.
var _help := IconText.new()
var _cursor := MenuCursor.new()
## True when the item that the player is on shows < and > for the cursor: see _show_selection().
var _arrows := false
## The menu scrolls when it is taller than the player's part of the screen, as with 4 players.
var _scroll := ScrollContainer.new()
## The page where the player sees and changes their controller layout.
var _editor := ControlsPage.new()
## The player whose menu this is, for the layout page.
var _seat: Seat


func _init() -> void:
	layer = 5
	visible = false
	_shade.color = Color(0.0, 0.0, 0.05, 0.72)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(_scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	_scroll.add_child(column)
	_title.add_theme_font_size_override("font_size", 22)
	column.add_child(_title)
	for item in ITEMS:
		var label := Label.new()
		_labels.append(label)
		_texts.append(item)
		column.add_child(label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10.0
	column.add_child(gap)
	_help.add_theme_font_size_override("normal_font_size", 13)
	_help.add_theme_color_override("default_color", NOT_SELECTED)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_help)
	_build_layout_page()
	# The cursor fills the menu's part of the screen, and stays in it.
	add_child(_cursor)


func _build_layout_page() -> void:
	_editor.visible = false
	_editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	_editor.changed.connect(func() -> void: layout_changed.emit())
	_shade.add_child(_editor)


## True while the layout page is open.
func is_showing_layout() -> bool:
	return _editor.visible


## Opens the layout page, in place of the list.
func show_layout() -> void:
	_editor.open(_seat if _seat != null else Seat.new())
	_editor.visible = true
	_scroll.visible = false


func _show_list() -> void:
	_editor.visible = false
	_scroll.visible = true


## Sets the player whose layout the layout page shows.
func set_seat(seat: Seat) -> void:
	_seat = seat
	if _editor.visible:
		_editor.show_layout()


func open() -> void:
	Sounds.play("click")
	is_open = true
	visible = true
	selected = 0
	_cursor.disappear()
	_show_list()
	_show_selection()


func close() -> void:
	is_open = false
	visible = false
	_cursor.disappear()


## Sets the title, the text of each item (keyed by the names in ITEMS), and the controls help. The help names a
## controller's buttons as names in braces, such as {bottom}: see IconText.
func show_items(title: String, texts: Dictionary, help: String) -> void:
	_title.text = title
	for i in ITEMS.size():
		_texts[i] = texts.get(ITEMS[i], ITEMS[i])
	_help.show_words(help)
	_show_selection()


## The words of the controls help, with each icon as its name in braces.
func help_words() -> String:
	return _help.words


## How to use the menu, for a player's own device: the keyboard and mouse, or a controller, with the icons of its
## buttons.
static func help_line(seat: Seat) -> String:
	if seat.with_keyboard:
		return "In this menu: the arrow keys move and change, the mouse points, Enter chooses, and Esc closes."
	return "In this menu: the D-pad moves and changes, the left stick points, {bottom} chooses, and {right} closes."


## The player's cursor. See MenuCursor.
func cursor() -> MenuCursor:
	return _cursor


## Where the player is: an item of the list, or a place of the layout page.
func place() -> String:
	return _editor.place() if is_showing_layout() else ITEMS[selected]


## True while the player chooses a new button or key on the layout page. Then the cursor waits.
func is_picking() -> bool:
	return is_showing_layout() and _editor.is_picking()


## Once a frame, while the menu is open: the player's left stick moves their cursor, and the player goes to the item
## under it. See MenuCursor.
func _process(delta: float) -> void:
	if not is_open:
		return
	if _seat != null:
		_cursor.colour = _seat.colour_value()
	if is_picking():
		_cursor.wait_for_centre()
		return
	var stick := MenuCursor.stick_of(_seat.device if _seat != null else -1)
	_hover(_cursor.update(stick, delta, targets, place()))
	_cursor.scroll_edges(_editor.scroller() if is_showing_layout() else _scroll, delta)
	if _cursor.shown != _arrows:
		_show_selection(false)


## What the cursor can point at, in the menu's coordinates: the words of each item of the list that shows, with the <
## and > of the setting that the player is on. The list draws only words, so the cursor finds an item only near its
## words. On the layout page, the page's targets: see ControlsPage.targets().
func targets() -> Array:
	if is_showing_layout():
		return _editor.targets()
	var out: Array = []
	var room := _scroll.get_global_rect()
	for i in ITEMS.size():
		var label := _labels[i]
		var rect := MenuCursor.text_rect(label, 0, label.text.length(), 16.0).intersection(room)
		if not rect.has_area():
			continue
		if i == selected and _arrows and ITEMS[i] in SETTINGS:
			for arrow: Array in [[0, -1], [label.text.length() - 1, 1]]:
				var zone := MenuCursor.text_rect(label, arrow[0], 1, 8.0).intersection(room)
				if zone.has_area():
					out.append(MenuCursor.target(ITEMS[i], zone, arrow[1]))
		out.append(MenuCursor.target(ITEMS[i], rect))
	return out


## The cursor is over a target, or over nothing ({}). Over an item, the player is on it. Over nothing, they stay.
func _hover(target: Dictionary) -> void:
	var where: String = target.get("place", "")
	if where == "":
		return
	if is_showing_layout():
		if where in _editor.places() and _editor.place() != where:
			_editor.go_to(where)
			Sounds.play("click")
	elif ITEMS.find(where) != selected:
		selected = ITEMS.find(where)
		Sounds.play("click")
		# The item is under the cursor, so it shows: the list does not scroll to it.
		_show_selection(false)


## The cursor's part of an input. A press that cycles, such as the D-pad or Select, hides the cursor, and then does
## what it always did. A, or a click, chooses the target under the cursor: see _press(). Returns true when the cursor
## used the input.
func _cursor_event(event: InputEvent) -> bool:
	if MenuCursor.is_cycling(event):
		_cursor.disappear()
		_show_selection(false)
		return false
	if MenuCursor.is_click(event):
		_cursor.point_at(event.position - screen_position)
		_hover(_cursor.hover(targets()))
	elif not (_cursor.shown and MenuCursor.is_press(event)):
		return false
	_press(_cursor.hovered)
	return true


## A, or a click, with the cursor: it chooses the target under the cursor. On a setting, < and > step it that way, and
## the rest of the item does what A does. On the layout page, see ControlsPage.press(). Over nothing, it does nothing.
func _press(target: Dictionary) -> void:
	if target.is_empty():
		return
	if is_showing_layout():
		_editor.press(target)
		return
	Sounds.play("click")
	selected = ITEMS.find(target["place"])
	_show_selection(false)
	chosen.emit(ITEMS[selected], target["way"])


## True for a press that does something in the menu, and so clicks.
func _is_menu_press(event: InputEvent, item: String) -> bool:
	for action in ["menu", "menu_back", "menu_up", "menu_down", "menu_accept"]:
		if event.is_action_pressed(action):
			return true
	return item in SETTINGS and (event.is_action_pressed("menu_left") or event.is_action_pressed("menu_right"))


## Handles one input from this menu's player. Returns true when the menu used it. The mouse's position is in the whole
## screen's units: see screen_position.
func handle(event: InputEvent) -> bool:
	if not is_open:
		return false
	if event is InputEventMouseMotion:
		if not is_picking():
			_cursor.point_at(event.position - screen_position)
		return true
	if not is_picking() and _cursor_event(event):
		return true
	var item := ITEMS[selected]
	if is_showing_layout():
		return _handle_layout_page(event)
	if _is_menu_press(event, item):
		Sounds.play("click")
	if event.is_action_pressed("menu") or event.is_action_pressed("menu_back"):
		close()
	elif event.is_action_pressed("menu_up"):
		selected = posmod(selected - 1, ITEMS.size())
		_show_selection()
	elif event.is_action_pressed("menu_down"):
		selected = posmod(selected + 1, ITEMS.size())
		_show_selection()
	elif event.is_action_pressed("menu_left") and item in SETTINGS:
		chosen.emit(item, -1)
	elif event.is_action_pressed("menu_right") and item in SETTINGS:
		chosen.emit(item, 1)
	elif event.is_action_pressed("menu_accept"):
		chosen.emit(item, 0)
	else:
		# The menu still takes every other press of this player, so that it does not fly the ship.
		return event is InputEventJoypadButton or event is InputEventKey
	return true


## Handles one input on the layout page. Start closes the menu, and B goes back to the list.
func _handle_layout_page(event: InputEvent) -> bool:
	if _editor.handle(event):
		return true
	if event.is_action_pressed("menu"):
		Sounds.play("click")
		close()
	elif event.is_action_pressed("menu_back"):
		Sounds.play("click")
		_show_list()
	else:
		return event is InputEventJoypadButton or event is InputEventKey
	return true


## Marks the item that the player is on: "> " before it, or while the cursor shows and the item is a setting, "< "
## before it and "  >" after it. With scroll, the list scrolls to show it.
func _show_selection(scroll := true) -> void:
	_arrows = _cursor.shown
	for i in _labels.size():
		var label := _labels[i]
		if i != selected:
			label.text = "  " + _texts[i]
		elif _arrows and ITEMS[i] in SETTINGS:
			label.text = "< %s  >" % _texts[i]
		else:
			label.text = "> " + _texts[i]
		label.add_theme_color_override("font_color", SELECTED if i == selected else NOT_SELECTED)
	if not scroll:
		return
	# The title shows with the first item, and the help with the last.
	var shown: Control = _title if selected == 0 else (_help if selected == _labels.size() - 1 else _labels[selected])
	_scroll.ensure_control_visible.call_deferred(shown)
