class_name ControlsPage
extends VBoxContainer
## A player's controls page, in their menu and on the start screen: the Controller tab (PadEditor), and for a
## keyboard player, the Keyboard tab (KeyEditor). Tab, or LB and RB, switch tabs. A player with no controller yet
## starts on the Keyboard tab.

## The player changed their layout on either tab.
signal changed

var seat: Seat
var _tabs := Label.new()
var _pad := PadEditor.new()
var _keys := KeyEditor.new()


func _init() -> void:
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.add_theme_font_size_override("font_size", 14)
	add_child(_tabs)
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


static func _is_tab_switch(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_TAB
	return event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func show_layout() -> void:
	_tabs.visible = _has_keys()
	if _has_keys():
		var pad_tab := "[ Controller ]" if not _on_keys() else "Controller"
		var keys_tab := "[ Keyboard and mouse ]" if _on_keys() else "Keyboard and mouse"
		_tabs.text = "%s      %s      (Tab, LB, or RB switches)" % [pad_tab, keys_tab]
	_pad.show_layout()
	_keys.show_layout()
