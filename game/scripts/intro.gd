class_name Intro
extends Control
## The first screen. Player 1 picks a test level, players join and choose their colours, and Start begins.
##
## Player 1 has the keyboard, and the first controller that is used. Player 1 moves up and down the list,
## and left and right change the level or their colour. Another controller presses A to join,
## left and right to change its colour, and B to leave. Start, or Begin in the list, starts the match.
## Credits shows Godot's licence notice and the licences of the libraries inside Godot.

const ROWS: Array[String] = ["level", "colour", "begin", "credits", "quit"]
const SELECTED := Color(1.0, 1.0, 1.0)
const NOT_SELECTED := Color(0.65, 0.68, 0.75)
## How far one press scrolls the credits, in pixels.
const CREDITS_SCROLL := 120

var _row := 0
var _rows: Array[Label] = []
var _cards: Array[Label] = []
var _swatches: Array[ColorRect] = []
var _credits := PanelContainer.new()
var _credits_scroll := ScrollContainer.new()


func _ready() -> void:
	Controls.register()
	Seat.ensure_first()
	if Benchmark.wanted():
		Benchmark.start.call_deferred(get_tree())
		return
	_build()
	_show()


func _unhandled_input(event: InputEvent) -> void:
	var seat := _seat_of_event(event)
	if seat == null:
		return
	get_viewport().set_input_as_handled()
	_click(event)
	if _credits.visible:
		_handle_credits(event)
	elif seat == Seat.all[0]:
		_handle_first(event)
	else:
		_handle_other(event, seat)
	_show()


## The seat that an input belongs to. A controller that has no seat yet goes to player 1 if they have none,
## or joins with A. Returns null when the input belongs to no one.
func _seat_of_event(event: InputEvent) -> Seat:
	if event is InputEventKey or event is InputEventMouseButton:
		return Seat.all[0] if event.is_pressed() else null
	if not event is InputEventJoypadButton or not event.pressed:
		return null
	var seat := Seat.of_device(event.device)
	if seat != null:
		return seat
	if Seat.all[0].device < 0:
		Seat.all[0].device = event.device
		return Seat.all[0]
	if event.button_index == JOY_BUTTON_A:
		Seat.join(event.device)
		Sounds.play("join")
		_show()
	return null


func _handle_first(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and event is InputEventJoypadButton:
		_begin()
	elif event.is_action_pressed("menu_up"):
		_row = posmod(_row - 1, ROWS.size())
	elif event.is_action_pressed("menu_down"):
		_row = posmod(_row + 1, ROWS.size())
	elif event.is_action_pressed("menu_left"):
		_change(ROWS[_row], -1)
	elif event.is_action_pressed("menu_right"):
		_change(ROWS[_row], 1)
	elif event.is_action_pressed("menu_accept"):
		match ROWS[_row]:
			"level", "colour":
				_change(ROWS[_row], 1)
			"begin":
				_begin()
			"credits":
				_credits.visible = true
				_credits_scroll.scroll_vertical = 0
			"quit":
				get_tree().quit()


func _handle_other(event: InputEvent, seat: Seat) -> void:
	if event.is_action_pressed("menu"):
		_begin()
	elif event.is_action_pressed("menu_left"):
		seat.colour = Seat.next_free_colour(seat.colour, -1)
	elif event.is_action_pressed("menu_right"):
		seat.colour = Seat.next_free_colour(seat.colour, 1)
	elif event.is_action_pressed("menu_back"):
		Seat.all.erase(seat)


func _handle_credits(event: InputEvent) -> void:
	if event.is_action_pressed("menu_up"):
		_credits_scroll.scroll_vertical -= CREDITS_SCROLL
	elif event.is_action_pressed("menu_down"):
		_credits_scroll.scroll_vertical += CREDITS_SCROLL
	elif event.is_action_pressed("menu_back") or event.is_action_pressed("menu") or event.is_action_pressed("menu_accept"):
		_credits.visible = false


func _change(row: String, direction: int) -> void:
	match row:
		"level":
			Levels.current = posmod(Levels.current + direction, Levels.ALL.size())
		"colour":
			Seat.all[0].colour = Seat.next_free_colour(Seat.all[0].colour, direction)


## Clicks for a press that does something on this screen. Begin plays its own sound.
func _click(event: InputEvent) -> void:
	var begins := event.is_action_pressed("menu") and not event is InputEventKey
	begins = begins or (event.is_action_pressed("menu_accept") and ROWS[_row] == "begin" and not _credits.visible)
	if begins:
		return
	for action in ["menu", "menu_back", "menu_up", "menu_down", "menu_left", "menu_right", "menu_accept"]:
		if event.is_action_pressed(action):
			Sounds.play("click")
			return


func _begin() -> void:
	Sounds.play("begin")
	Seat.reset_scores()
	get_tree().change_scene_to_file("res://world.tscn")


func _show() -> void:
	var texts := {
		"level": "Level:  <  %s  >" % Levels.level()["name"],
		"colour": "Your colour:  <  %s  >" % Palette.NAMES[Seat.all[0].colour],
		"begin": "Begin",
		"credits": "Credits and licences",
		"quit": "Quit the game",
	}
	for i in ROWS.size():
		_rows[i].text = ("> " if i == _row else "  ") + texts[ROWS[i]]
		_rows[i].add_theme_color_override("font_color", SELECTED if i == _row else NOT_SELECTED)
	for i in Screens.MOST_PLAYERS:
		if i < Seat.all.size():
			var seat := Seat.all[i]
			var plays_with: Array[String] = []
			if seat.with_keyboard:
				plays_with.append("Keyboard")
			if seat.device >= 0:
				plays_with.append(Input.get_joy_name(seat.device))
			var how := "  < > colour, B leaves" if i > 0 else ""
			_cards[i].text = "Player %d\n%s\n%s%s" % [i + 1, Palette.NAMES[seat.colour], " + ".join(plays_with), how]
			_swatches[i].color = seat.colour_value()
		else:
			_cards[i].text = "Player %d\nPress A on a controller to join" % (i + 1)
			_swatches[i].color = Color(0.2, 0.2, 0.25)


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.03)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 48)
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	var title := Label.new()
	title.text = "FINITE SPACE"
	title.add_theme_font_size_override("font_size", 48)
	column.add_child(title)
	var note := Label.new()
	note.text = "Early test build. Fly in looping space, alone or with up to 4 players on one screen."
	note.add_theme_color_override("font_color", NOT_SELECTED)
	column.add_child(note)

	for row in ROWS:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 24)
		_rows.append(label)
		column.add_child(label)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	column.add_child(cards)
	for i in Screens.MOST_PLAYERS:
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 260.0
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(260.0, 8.0)
		card.add_child(swatch)
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(label)
		cards.add_child(card)
		_swatches.append(swatch)
		_cards.append(label)

	var help := Label.new()
	help.text = "Player 1: D-pad or arrows to move and change, A or Enter to choose. Anyone: Start to begin."
	help.add_theme_color_override("font_color", NOT_SELECTED)
	column.add_child(help)

	_build_credits()


func _build_credits() -> void:
	_credits.visible = false
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.03, 0.03, 0.06)
	background.set_content_margin_all(16.0)
	_credits.add_theme_stylebox_override("panel", background)
	_credits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 32)
	add_child(_credits)
	_credits_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_credits.add_child(_credits_scroll)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 13)
	text.text = credits_text()
	_credits_scroll.add_child(text)


## The credits: the game's own licences, Godot's licence notice, and the licences of the libraries inside Godot.
## Godot's licence asks every game made with it to include its notice. Godot gives the text itself.
static func credits_text() -> String:
	var lines: Array[String] = [
		"Finite Space. Copyright (C) 2026 Pixelbandito and contributors.",
		"The code is under the GNU Affero General Public License, version 3 or later.",
		"The art and other assets are under Creative Commons Attribution-ShareAlike 4.0.",
		"See LICENSING.md, LICENSE, and LICENSE-ASSETS.txt with the source code.",
		"",
		"This game uses Godot Engine, available under the following license:",
		"",
		Engine.get_license_text(),
		"",
		"Godot Engine includes these libraries, under these licenses:",
		"",
	]
	for component: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in component["parts"]:
			lines.append("%s: %s. %s" % [component["name"], part["license"], " ".join(part["copyright"])])
	lines.append("")
	lines.append("The full texts of those licenses:")
	var licenses := Engine.get_license_info()
	for name: String in licenses:
		lines.append("")
		lines.append(name)
		lines.append(licenses[name])
	lines.append("")
	lines.append("B or Esc to close. Up and down to scroll.")
	return "\n".join(lines)
