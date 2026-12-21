class_name PlayerMenu
extends CanvasLayer
## One player's menu, over their own part of the screen. The game pauses while half or more of the players, or player 1, have it open.
##
## The D-pad or arrow keys move up and down, and left and right change a setting.
## A or Enter chooses. B, Backspace, Start, or Esc closes the menu. The world does what the player chooses.
##
## A on the controller layout opens the page where the player sees and changes their controls: see ControlsPage.
## B goes back to the list.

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

var _shade := ColorRect.new()
var _title := Label.new()
var _labels: Array[Label] = []
var _help := Label.new()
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
		column.add_child(label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10.0
	column.add_child(gap)
	_help.add_theme_font_size_override("font_size", 13)
	_help.add_theme_color_override("font_color", NOT_SELECTED)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_help)
	_build_layout_page()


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
	_show_list()
	_show_selection()


func close() -> void:
	is_open = false
	visible = false


## Sets the title, the text of each item (keyed by the names in ITEMS), and the controls help.
func show_items(title: String, texts: Dictionary, help: String) -> void:
	_title.text = title
	for i in ITEMS.size():
		_labels[i].text = texts.get(ITEMS[i], ITEMS[i])
	_help.text = help
	_show_selection()


## True for a press that does something in the menu, and so clicks.
func _is_menu_press(event: InputEvent, item: String) -> bool:
	for action in ["menu", "menu_back", "menu_up", "menu_down", "menu_accept"]:
		if event.is_action_pressed(action):
			return true
	return item in SETTINGS and (event.is_action_pressed("menu_left") or event.is_action_pressed("menu_right"))


## Handles one input from this menu's player. Returns true when the menu used it.
func handle(event: InputEvent) -> bool:
	if not is_open:
		return false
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


func _show_selection() -> void:
	for i in _labels.size():
		var label := _labels[i]
		var text := label.text.trim_prefix("> ").trim_prefix("  ")
		label.text = ("> " if i == selected else "  ") + text
		label.add_theme_color_override("font_color", SELECTED if i == selected else NOT_SELECTED)
	# The title shows with the first item, and the help with the last.
	var shown: Control = _title if selected == 0 else (_help if selected == _labels.size() - 1 else _labels[selected])
	_scroll.ensure_control_visible.call_deferred(shown)
