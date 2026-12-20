class_name Intro
extends Control
## The first screen. Player 1 picks a test level, players join and choose their colours, and Start begins.
##
## Player 1 has the keyboard, and the first controller that is used. Player 1 moves up and down the list,
## and left and right change the level, their colour, their ship, or their controller layout. Another controller
## presses A to join, left and right to change its colour, up and down to change its ship, and B to leave. Start, or Begin in the list, starts the match.
## Credits shows Godot's licence notice and the licences of the libraries inside Godot.
##
## A player who joins sees their controller layout first, on a page where they can change it: see ControlsPage. B says
## they are ready. Player 1 opens theirs with A on the controller layout row, and another player with A on their card.

const ROWS: Array[String] = ["level", "colour", "ship", "controller", "begin", "credits", "quit"]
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
## The players who are looking at the picture of their controller layout, and the panels that show it.
var _reviewing: Array[Seat] = []
var _panels: Array[Dictionary] = []
## Behind the panels when more than one player looks, with a note in each quarter of a player who does not.
var _backdrop := ColorRect.new()
var _waiting: Array[Label] = []


func _ready() -> void:
	Controls.register()
	Seat.ensure_first()
	if Benchmark.wanted():
		Benchmark.start.call_deferred(get_tree())
		return
	if Online.wanted():
		get_tree().change_scene_to_file.call_deferred("res://world.tscn")
		return
	_build()
	_show()


func _unhandled_input(event: InputEvent) -> void:
	var seat := _seat_of_event(event)
	if seat == null:
		return
	get_viewport().set_input_as_handled()
	if not seat in _reviewing:
		_click(event)
	if seat in _reviewing:
		_handle_review(event, seat)
	elif _credits.visible:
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
	if event is InputEventJoypadMotion:
		# A stick or trigger counts only for a player who is choosing a new button for their layout.
		var picking := Seat.of_device(event.device)
		return picking if picking in _reviewing and _editor_of(picking).is_picking() else null
	if not event is InputEventJoypadButton or not event.pressed:
		return null
	var seat := Seat.of_device(event.device)
	if seat != null:
		return seat
	if Seat.all[0].device < 0:
		Seat.all[0].device = event.device
		return Seat.all[0]
	if event.button_index == JOY_BUTTON_A:
		var joined := Seat.join(event.device)
		if joined != null:
			Sounds.play("join")
			_review(joined)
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
			"level", "colour", "ship":
				_change(ROWS[_row], 1)
			"controller":
				_review(Seat.all[0])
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
	elif event.is_action_pressed("menu_up"):
		seat.ship_kind = ShipKinds.step(seat.ship_kind, -1)
	elif event.is_action_pressed("menu_down"):
		seat.ship_kind = ShipKinds.step(seat.ship_kind, 1)
	elif event.is_action_pressed("menu_accept"):
		_review(seat)
	elif event.is_action_pressed("menu_back"):
		Seat.all.erase(seat)


## One input from a player who is on their layout page. The page takes what it uses. Then Start begins, and B
## or Esc says the player is ready.
func _handle_review(event: InputEvent, seat: Seat) -> void:
	if _editor_of(seat).handle(event):
		return
	if event.is_action_pressed("menu") and not event is InputEventKey:
		_begin()
	elif event.is_action_pressed("menu_back") or event.is_action_pressed("menu"):
		Sounds.play("click")
		_reviewing.erase(seat)


## Opens a player's layout page, from its first group.
func _review(seat: Seat) -> void:
	_reviewing.append(seat)
	_editor_of(seat).open(seat)


## The layout page of a player, opened for them if it showed someone else.
func _editor_of(seat: Seat) -> ControlsPage:
	var editor: ControlsPage = _panels[Seat.all.find(seat)]["editor"]
	if editor.seat != seat:
		editor.open(seat)
	return editor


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
		"ship":
			Seat.all[0].ship_kind = ShipKinds.step(Seat.all[0].ship_kind, direction)
		"controller":
			Seat.all[0].pad.step_preset(direction)
			Seat.all[0].save_pad()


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
		"ship": "Your ship:  <  %s  >" % ShipKinds.name_of(Seat.all[0].ship_kind),
		"controller": "Your controller layout:  <  %s  >   (A to see it)" % Seat.all[0].pad.preset,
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
			var how := "  Ready.  < > colour, up / down ship, A controls, B leaves" if i > 0 else ""
			if seat in _reviewing:
				how = "  Looking at the controls"
			_cards[i].text = "Player %d\n%s, %s\n%s%s" % [i + 1, Palette.NAMES[seat.colour], ShipKinds.name_of(seat.ship_kind), " + ".join(plays_with), how]
			_swatches[i].color = seat.colour_value()
		else:
			_cards[i].text = "Player %d\nPress A on a controller to join" % (i + 1)
			_swatches[i].color = Color(0.2, 0.2, 0.25)
	_show_panels()


## Shows the picture of the controller layout of each player who is looking at it. One player has the whole screen.
## With more, each has their own quarter, as in the game, and the other quarters say who is ready.
func _show_panels() -> void:
	_reviewing.assign(_reviewing.filter(func(seat: Seat) -> bool: return seat in Seat.all))
	var whole := get_viewport_rect().size
	var quarters := Screens.rects(Screens.MOST_PLAYERS, true, whole)
	_backdrop.visible = _reviewing.size() > 1
	for i in _panels.size():
		var panel: Dictionary = _panels[i]
		var box: PanelContainer = panel["box"]
		var seat: Seat = Seat.all[i] if i < Seat.all.size() else null
		box.visible = seat in _reviewing
		var waiting: Label = _waiting[i]
		waiting.visible = _backdrop.visible and not box.visible
		waiting.position = quarters[i].position + Vector2(24.0, 24.0)
		waiting.text = "Player %d\n%s" % [i + 1, "Ready" if seat != null else "Press A on a controller to join"]
		if not box.visible:
			continue
		var rect := Rect2(Vector2.ZERO, whole) if _reviewing.size() == 1 else quarters[i]
		box.position = rect.position
		box.size = rect.size
		var number := i + 1
		panel["swatch"].color = seat.colour_value()
		panel["title"].text = "Player %d.   B: %s.   Start begins." % [number, "back" if number == 1 else "ready"]
		_editor_of(seat).show_layout()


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
	_build_panels()


func _build_panels() -> void:
	_backdrop.color = Color(0.01, 0.01, 0.03)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	add_child(_backdrop)
	for i in Screens.MOST_PLAYERS:
		var waiting := Label.new()
		waiting.add_theme_font_size_override("font_size", 20)
		waiting.add_theme_color_override("font_color", NOT_SELECTED)
		_backdrop.add_child(waiting)
		_waiting.append(waiting)
	for i in Screens.MOST_PLAYERS:
		var box := PanelContainer.new()
		box.visible = false
		var background := StyleBoxFlat.new()
		background.bg_color = Color(0.03, 0.03, 0.06)
		background.set_content_margin_all(14.0)
		box.add_theme_stylebox_override("panel", background)
		add_child(box)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		box.add_child(column)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size.y = 6.0
		column.add_child(swatch)
		var title := Label.new()
		title.add_theme_color_override("font_color", NOT_SELECTED)
		column.add_child(title)
		var editor := ControlsPage.new()
		editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(editor)
		_panels.append({"box": box, "swatch": swatch, "title": title, "editor": editor})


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
