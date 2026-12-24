class_name PlayerMenu
extends CanvasLayer
## One player's menu, over their own part of the screen. The game pauses while half or more of the players, or player 1, have it open.
##
## The menu is the player's own card, as on the start screen, with the settings for everyone in a frame of their own:
## see PauseCard. It opens on Resume, the bar across the bottom of the card. Up and down go through the rows of the
## card, Resume, and the settings for everyone. Left and right change a setting. A or Enter chooses: on a setting, it
## steps the value on. On Level, left and right pick a level, and A goes to the level that the player picked: see
## picked_level. Mode works the same way, as a new mode starts the level again: see picked_mode. B, Backspace, Start,
## or Esc closes the menu. The world does what the player chooses. The words
## on the screen name a controller's buttons with their icons, not with letters: see help_line() and IconText.
##
## Customize controller opens the page where the player sees and changes their controller layout: see PadEditor. For
## a keyboard player, Customize keyboard opens the page of their keys: see KeyEditor. A page fills a card of its own.
## B, Backspace, or its Back button goes back to the menu, and Start or Esc closes the menu.
##
## The player's left stick moves their cursor, a ring in their colour, and for the keyboard player, the mouse moves it
## too. The cursor stays in the player's own part of the screen. The row under it is the one that the player is on, and
## A or a click chooses it. A press on one of the arrows of a setting steps it that way. The D-pad, Select, and the
## arrow keys hide the cursor. Start still closes the menu. See MenuCursor.

## The player chose item. direction is -1 or 1 for left or right on a setting, and 0 for A or Enter.
signal chosen(item: String, direction: int)
## The player changed their controls on a page.
signal layout_changed

## The rows of the player's card, top to bottom. Resume is the bar across its bottom.
const CARD_ITEMS: Array[String] = ["colour", "layout", "controller", "keyboard", "invert_y", "invert_x", "handicap", "quit"]
## The rows of the frame of the settings for everyone.
const SHARED_ITEMS: Array[String] = ["mode", "bots", "difficulty", "bots_fight", "drones", "win", "split", "level"]
## Every item, in the order that up and down go through them: the card's rows, Resume, then the settings for
## everyone. The world gives each item that shows its value or its words: see show_items().
const ITEMS: Array[String] = [
	"colour", "layout", "controller", "keyboard", "invert_y", "invert_x", "handicap", "quit", "resume",
	"mode", "bots", "difficulty", "bots_fight", "drones", "win", "split", "level",
]
## Items that left and right change.
const SETTINGS: Array[String] = [
	"split", "colour", "layout", "invert_y", "invert_x", "handicap", "mode", "bots", "difficulty", "bots_fight", "drones",
	"win", "level",
]
## The items that open a page: the controller page, and the keyboard page.
const PAGES: Array[String] = ["controller", "keyboard"]

var is_open := false
## The item that the player is on: its place in ITEMS.
var selected := 0
## Where this menu's part of the screen starts, in the screen's layout: see PlayerView.place(). The mouse's position
## comes in the whole screen's units, and the menu's start at this point.
var screen_position := Vector2.ZERO
## The level that the player picked on Level, by its place in Levels.ALL, or -1 for the level in play. A goes to it:
## see World. The menu forgets it when it opens again.
var picked_level := -1
## The mode that the player picked on Mode: 1 for Snake, 0 for Classic, or -1 for the mode in play. A starts the level
## again in it, as for Level. The menu forgets it when it opens again.
var picked_mode := -1
## Where the minimap is in this menu's part of the screen, or an empty rect. The menu keeps clear of it.
var keep_clear := Rect2():
	set(value):
		keep_clear = value
		_card.keep_clear = value

var _shade := ColorRect.new()
var _card := PauseCard.new()
## The pages: the player's controller layout, and their keys.
var _pad_page := PadEditor.new()
var _key_page := KeyEditor.new()
## The page that shows: "controller", "keyboard", or "" for the menu.
var _page := ""
var _cursor := MenuCursor.new()
## The player whose menu this is.
var _seat: Seat
## The words of each item, by its place in ITEMS: a setting's label and value, or what the item does. "" for an
## item that does not show.
var _texts: Array[String] = []
## The value or the words of each item that shows, and the items that no one here can change: see show_items().
var _values := {}
var _locked: Array = []
var _help_words := ""


func _init() -> void:
	layer = 5
	visible = false
	_shade.color = Color(0.0, 0.0, 0.05, 0.5)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	add_child(_card)
	for page: Control in [_pad_page, _key_page]:
		page.visible = false
		page.changed.connect(func() -> void: layout_changed.emit())
		_card.add_child(page)
	for item in ITEMS:
		_texts.append("")
	# The cursor fills the menu's part of the screen, and stays in it.
	add_child(_cursor)


## True while a page shows: the controller page or the keyboard page.
func is_showing_layout() -> bool:
	return _page != ""


## Opens the controller page, in place of the menu.
func show_layout() -> void:
	show_page("controller")


## Opens a page in place of the menu: "controller" or "keyboard". See PAGES. The page shows the player's controls.
func show_page(page: String) -> void:
	_page = page
	var seat := _seat if _seat != null else Seat.new()
	if page == "keyboard":
		_key_page.open(seat)
	else:
		_pad_page.open(seat)
	_pad_page.visible = page == "controller"
	_key_page.visible = page == "keyboard"
	_card.page = page
	_card.page_control = _key_page if page == "keyboard" else _pad_page
	_card.back_lit = false
	_card.refresh()


## Goes back from a page to the menu.
func _show_menu() -> void:
	_page = ""
	_pad_page.visible = false
	_key_page.visible = false
	_card.page = ""
	_card.page_control = null
	_card.back_lit = false
	_card.refresh()
	_show_focus()


## Sets the player whose menu this is. The card takes their colour, and a page shows their controls.
func set_seat(seat: Seat) -> void:
	_seat = seat
	_card.hue = seat.colour_value()
	_card.keyboard = seat.with_keyboard
	_card.refresh()
	if _page == "controller":
		_pad_page.show_layout()
	elif _page == "keyboard":
		_key_page.show_layout()


func open() -> void:
	Sounds.play("click")
	is_open = true
	visible = true
	selected = ITEMS.find("resume")
	picked_level = -1
	picked_mode = -1
	_cursor.disappear()
	_show_menu()


func close() -> void:
	is_open = false
	visible = false
	_cursor.disappear()


## Shows the player's number, and the value or the words of each item that shows, keyed by the names in ITEMS: a
## setting's value, or what the item does. An item that has no entry does not show. locked lists the items that show,
## but that no one here can change. paused says whether the game is paused. The help says how to use the menu. It names
## a controller's buttons as names in braces, such as {bottom}: see IconText.
func show_items(number: int, values: Dictionary, help: String, locked: Array = [], paused := true) -> void:
	_values = values
	_locked = locked
	_help_words = help
	for i in ITEMS.size():
		var item := ITEMS[i]
		var words: String = values.get(item, "")
		_texts[i] = "%s: %s" % [PauseCard.LABELS[item], words] if PauseCard.LABELS.has(item) and values.has(item) else words
	_card.number = number
	_card.paused = paused
	_card.values = values
	_card.locked = locked
	_card.help = help
	_card.card_rows = _shown(CARD_ITEMS)
	_card.shared_rows = _shown(SHARED_ITEMS)
	# Once the player picked another level or mode, A goes there, and the row says what to press.
	_card.goes = []
	if picked_level >= 0 and picked_level != Levels.current:
		_card.goes.append("level")
	if picked_mode >= 0 and (picked_mode == 1) != Setup.snake:
		_card.goes.append("mode")
	if not _is_reachable(ITEMS[selected]):
		selected = ITEMS.find("resume")
	_card.refresh()
	_show_focus()


## The items of a list that show.
func _shown(items: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for item in items:
		if _values.has(item):
			out.append(item)
	return out


## True when the player can go to an item: it shows, and someone here can change it.
func _is_reachable(item: String) -> bool:
	return _values.has(item) and not item in _locked


## The words of the controls help, with each icon as its name in braces.
func help_words() -> String:
	return _help_words


## How to use the menu, for a player's own device: the keyboard and mouse, or a controller, with the icons of its
## buttons.
static func help_line(seat: Seat) -> String:
	if seat.with_keyboard:
		return "In this menu: the arrow keys move and change, the mouse points, Enter chooses, and Esc closes."
	return "In this menu: the D-pad moves and changes, the left stick points, {bottom} chooses, and {right} closes."


## The player's cursor. See MenuCursor.
func cursor() -> MenuCursor:
	return _cursor


## Where the player is: an item of the menu, or a place of the page that shows.
func place() -> String:
	if _page == "keyboard":
		return _key_page.at
	if _page == "controller":
		return _pad_page.at
	return ITEMS[selected]


## True while the player chooses a new button or key on a page. Then the cursor waits.
func is_picking() -> bool:
	if _page == "keyboard":
		return _key_page.is_picking()
	return _page == "controller" and _pad_page.is_picking()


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
	var back_lit: bool = _page != "" and _cursor.hovered.get("place", "") == "back"
	if back_lit != _card.back_lit:
		_card.back_lit = back_lit
		_card.queue_redraw()


## What the cursor can point at, in the menu's coordinates: each row and each arrow of the menu, or on a page, the
## page's places and its Back button. See PauseCard.targets(), PadEditor.targets(), and KeyEditor.targets().
func targets() -> Array:
	var out := _card.targets()
	if _page == "keyboard":
		out.append_array(_key_page.targets())
	elif _page == "controller":
		out.append_array(_pad_page.targets())
	return out


## The cursor is over a target, or over nothing ({}). Over an item, the player is on it. Over nothing, they stay.
func _hover(target: Dictionary) -> void:
	var where: String = target.get("place", "")
	if where == "" or where == "back":
		return
	if _page != "":
		var places: Array[String] = KeyEditor.places() if _page == "keyboard" else _pad_page.places()
		if where in places and place() != where:
			_go_to(where)
			Sounds.play("click")
	elif ITEMS.has(where) and ITEMS.find(where) != selected:
		selected = ITEMS.find(where)
		Sounds.play("click")
		_show_focus()


## Puts the player on a place of the page that shows.
func _go_to(where: String) -> void:
	if _page == "keyboard":
		_key_page.at = where
		_key_page.show_layout()
	else:
		_pad_page.at = where
		_pad_page.show_layout()


## The cursor's part of an input. A press that cycles, such as the D-pad or Select, hides the cursor, and then does
## what it always did. A, or a click, chooses the target under the cursor: see _press(). Returns true when the cursor
## used the input.
func _cursor_event(event: InputEvent) -> bool:
	if MenuCursor.is_cycling(event):
		_cursor.disappear()
		return false
	if MenuCursor.is_click(event):
		_cursor.point_at(event.position - screen_position)
		_hover(_cursor.hover(targets()))
	elif not (_cursor.shown and MenuCursor.is_press(event)):
		return false
	_press(_cursor.hovered)
	return true


## A, or a click, with the cursor: it chooses the target under the cursor. On a setting, its arrows step it that way,
## and the rest of the row does what A does. On a page, Back goes back to the menu: for the rest, see
## PadEditor.press() and KeyEditor.press(). Over nothing, it does nothing.
func _press(target: Dictionary) -> void:
	if target.is_empty():
		return
	var where: String = target["place"]
	if _page != "":
		if where == "back":
			Sounds.play("click")
			_show_menu()
		elif _page == "keyboard":
			_key_page.press(target)
		else:
			_pad_page.press(target)
		return
	Sounds.play("click")
	selected = ITEMS.find(where)
	_show_focus()
	_choose(where, target["way"])


## The player chose an item: an item that opens a page opens it, and the world does the rest.
func _choose(item: String, direction: int) -> void:
	if item in PAGES:
		show_page(item)
	else:
		chosen.emit(item, direction)


## Moves the player to the next item that they can go to, up (-1) or down (1).
func _move(direction: int) -> void:
	var order: Array[String] = []
	for item in ITEMS:
		if _is_reachable(item):
			order.append(item)
	if order.is_empty():
		return
	var at := order.find(ITEMS[selected])
	var next := order[0] if at < 0 else order[posmod(at + direction, order.size())]
	selected = ITEMS.find(next)
	_show_focus()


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
	if _page != "":
		return _handle_page(event)
	var item := ITEMS[selected]
	if _is_menu_press(event, item):
		Sounds.play("click")
	if event.is_action_pressed("menu") or event.is_action_pressed("menu_back"):
		close()
	elif event.is_action_pressed("menu_up"):
		_move(-1)
	elif event.is_action_pressed("menu_down"):
		_move(1)
	elif event.is_action_pressed("menu_left") and item in SETTINGS:
		chosen.emit(item, -1)
	elif event.is_action_pressed("menu_right") and item in SETTINGS:
		chosen.emit(item, 1)
	elif event.is_action_pressed("menu_accept"):
		_choose(item, 0)
	else:
		# The menu still takes every other press of this player, so that it does not fly the ship.
		return event is InputEventJoypadButton or event is InputEventKey
	return true


## Handles one input on a page. Start or Esc closes the menu, and B or Backspace goes back to the menu.
func _handle_page(event: InputEvent) -> bool:
	var used: bool = _key_page.handle(event) if _page == "keyboard" else _pad_page.handle(event)
	if used:
		return true
	if event.is_action_pressed("menu"):
		Sounds.play("click")
		close()
	elif event.is_action_pressed("menu_back"):
		Sounds.play("click")
		_show_menu()
	else:
		return event is InputEventJoypadButton or event is InputEventKey
	return true


## Shows which item the player is on.
func _show_focus() -> void:
	_card.focus = "" if _page != "" else ITEMS[selected]
	_card.queue_redraw()
