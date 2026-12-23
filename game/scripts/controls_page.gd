class_name ControlsPage
extends VBoxContainer
## A player's controls page, in their menu and on the start screen: the Controller tab (PadEditor), and for a
## keyboard player, the Keyboard tab (KeyEditor). Tab switches tabs. A keyboard player has no controller, so they start
## on the Keyboard tab.
##
## The player's cursor points at the names of the tabs, and at the places of the tab that shows: see targets() and
## MenuCursor. A press on a tab's name opens that tab.

## The player changed their layout on either tab.
signal changed

var seat: Seat
var _tabs := Label.new()
## How to switch tabs, on its own line under the tabs' names, so that the line of names fits a narrow card.
var _switch_hint := Label.new()
var _pad := PadEditor.new()
var _keys := KeyEditor.new()


func _init() -> void:
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.add_theme_font_size_override("font_size", 14)
	_tabs.clip_text = true
	add_child(_tabs)
	_switch_hint.text = "Tab switches tabs."
	_switch_hint.add_theme_font_size_override("font_size", 12)
	_switch_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	_switch_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_switch_hint)
	for page: Control in [_pad, _keys]:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.changed.connect(func() -> void: changed.emit())
		add_child(page)


func open(for_seat: Seat) -> void:
	seat = for_seat
	_pad.open(seat)
	_keys.open(seat)
	_show_tab(seat.device < 0 and _has_keys())


## Names the menu buttons under the picture of the controller: see PadDiagram.menu_buttons.
func use_menu_buttons(buttons: Array) -> void:
	_pad.use_menu_buttons(buttons)


func _has_keys() -> bool:
	return seat != null and seat.with_keyboard and seat.keys != null


## True while the player is choosing a new button or key.
func is_picking() -> bool:
	return _pad.is_picking() or _keys.is_picking()


func _on_keys() -> bool:
	return _keys.visible


## The places that up and down go through on the tab that shows, in order. The last is Restore defaults.
func places() -> Array[String]:
	return KeyEditor.places() if _on_keys() else _pad.places()


## The place that the player is on, on the tab that shows.
func place() -> String:
	return _keys.at if _on_keys() else _pad.at


## Puts the player on a place of the tab that shows.
func go_to(where: String) -> void:
	if _on_keys():
		_keys.at = where
	else:
		_pad.at = where
	show_layout()


func _show_tab(keys: bool) -> void:
	_keys.visible = keys
	_pad.visible = not keys
	show_layout()


## Handles one input of this page's player. Returns true when the page used it.
func handle(event: InputEvent) -> bool:
	if not is_picking() and _has_keys() and _is_tab_switch(event):
		Sounds.play("click")
		_show_tab(not _on_keys())
		return true
	return _keys.handle(event) if _on_keys() else _pad.handle(event)


## What a cursor can point at on this page, for MenuCursor, in the canvas's coordinates: the names of the tabs, and
## the targets of the tab that shows. The tabs' names are not places that up and down go through.
func targets() -> Array:
	var out: Array = []
	if _tabs.visible:
		for tab: Array in [["tab_pad", "Controller"], ["tab_keys", "Keyboard and mouse"]]:
			var name: String = tab[1]
			out.append(MenuCursor.target(tab[0], MenuCursor.text_rect(_tabs, _tabs.text.find(name), name.length(), 10.0)))
	out.append_array(_keys.targets() if _on_keys() else _pad.targets())
	return out


## A press of A, or a click, with the cursor on a target: see targets(). A tab's name opens the tab. On the tab that
## shows, see PadEditor.press() and KeyEditor.press().
func press(target: Dictionary) -> void:
	var place: String = target["place"]
	if place == "tab_pad" or place == "tab_keys":
		var keys := place == "tab_keys"
		if keys != _on_keys():
			Sounds.play("click")
			_show_tab(keys)
	elif _on_keys():
		_keys.press(target)
	else:
		_pad.press(target)


## The list that a cursor scrolls at its top and bottom edges, or null when the tab that shows has none.
func scroller() -> ScrollContainer:
	return _keys.scroller() if _on_keys() else null


static func _is_tab_switch(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_TAB
	return event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func show_layout() -> void:
	_tabs.visible = _has_keys()
	_switch_hint.visible = _has_keys()
	if _has_keys():
		var pad_tab := "[ Controller ]" if not _on_keys() else "Controller"
		var keys_tab := "[ Keyboard and mouse ]" if _on_keys() else "Keyboard and mouse"
		_tabs.text = "%s      %s" % [pad_tab, keys_tab]
	_pad.show_layout()
	_keys.show_layout()
