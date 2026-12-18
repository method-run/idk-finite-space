class_name PlayerMenu
extends CanvasLayer
## One player's menu, over their own part of the screen. The game pauses while half or more of the players have it open.
##
## The D-pad or arrow keys move up and down, and left and right change a setting.
## A or Enter chooses. B, Backspace, Start, or Esc closes the menu. The world does what the player chooses.

## The player chose item. direction is -1 or 1 for left or right on a setting, and 0 for A or Enter.
signal chosen(item: String, direction: int)

## The items, in order. The world gives each one its text: see show_items().
const ITEMS: Array[String] = ["resume", "split", "colour", "layout", "handicap", "bots", "difficulty", "bots_fight", "drones", "orbit_feel", "next_level", "quit"]
## Items that left and right change.
const SETTINGS: Array[String] = ["split", "colour", "layout", "handicap", "bots", "difficulty", "bots_fight", "drones", "orbit_feel"]
const SELECTED := Color(1.0, 1.0, 1.0)
const NOT_SELECTED := Color(0.65, 0.68, 0.75)

var is_open := false
var selected := 0

var _shade := ColorRect.new()
var _title := Label.new()
var _labels: Array[Label] = []
var _help := Label.new()


func _init() -> void:
	layer = 5
	visible = false
	_shade.color = Color(0.0, 0.0, 0.05, 0.72)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	column.add_theme_constant_override("separation", 4)
	_shade.add_child(column)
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


func open() -> void:
	Sounds.play("click")
	is_open = true
	visible = true
	selected = 0
	_show_selection()


func close() -> void:
	is_open = false
	visible = false


## Sets the title, the text of each item (keyed by the names in ITEMS), and the controls help. An item with empty
## text is hidden, and the selection skips it.
func show_items(title: String, texts: Dictionary, help: String) -> void:
	_title.text = title
	for i in ITEMS.size():
		_labels[i].text = texts.get(ITEMS[i], ITEMS[i])
		_labels[i].visible = _labels[i].text != ""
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
	if _is_menu_press(event, item):
		Sounds.play("click")
	if event.is_action_pressed("menu") or event.is_action_pressed("menu_back"):
		close()
	elif event.is_action_pressed("menu_up"):
		_step_selection(-1)
	elif event.is_action_pressed("menu_down"):
		_step_selection(1)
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


## Moves the selection up or down, past hidden items.
func _step_selection(direction: int) -> void:
	for i in ITEMS.size():
		selected = posmod(selected + direction, ITEMS.size())
		if _labels[selected].visible:
			break
	_show_selection()


func _show_selection() -> void:
	for i in _labels.size():
		var label := _labels[i]
		var text := label.text.trim_prefix("> ").trim_prefix("  ")
		label.text = ("> " if i == selected else "  ") + text
		label.add_theme_color_override("font_color", SELECTED if i == selected else NOT_SELECTED)
