class_name StartCard
extends Control
## One player's card on the start screen. Its border, its tint, and all of its words are the player's colour. The row
## that the player is on is gold. See Intro.
##
## Its rows, top to bottom: the level that the player votes for, their ship, their colour, their device with Change
## device under it, their controller layout with Customize under it, their handicap, and Drop out. The device row only
## names the player's device: the keyboard and mouse, or their controller. Player 1 has no Drop out, so the start screen
## always has a player. Ready is a bar across the bottom of the card: it fills the card's width, a straight line splits
## it from the rows, and the card's round corners frame it. When the card has room, a picture of the player's ship turns
## in its right half, or under the rows.
##
## In place of the rows, the card says what to press while the player has no device yet, while they wait in Change
## device, and while their controller is disconnected. See message().
##
## A hint that names a button draws its icon, for a player on a controller: see StartDraw.icon_text().
##
## A card of a player on another machine shows the same rows, but no one here can change them: it has no arrows and no
## focus, and it has a small screen in its top corner, with the machine's name.
##
## Customize fills the card with the player's controls page (see ControlsPage), with Back and Confirm under it. The
## page's last place is Restore defaults. Changes show at once. Back puts the controls back as they were when the
## player opened the page, and Confirm keeps them.
##
## A compact card is a strip: the player's number, whether they are ready, and the row that they are on. A card is
## compact while the other card in its column customizes, in a grid of 3 or 4 players. See StartLayout.cards().

## The rows, top to bottom. Ready is the bar under them.
const ROWS: Array[String] = ["vote", "ship", "colour", "device", "change_device", "layout", "customize", "handicap", "drop_out"]
const LABELS := {
	"vote": "LEVEL", "ship": "SHIP", "colour": "COLOUR", "device": "DEVICE", "change_device": "Change device",
	"layout": "LAYOUT", "customize": "Customize", "handicap": "HANDICAP", "drop_out": "Drop out",
}
## The rows that do something when the player presses A or Enter on them, and have no value.
const ACTIONS: Array[String] = ["change_device", "customize", "drop_out"]
## A card at least this wide has the ship in its right half.
const WIDE := 560.0
## A narrow card shows the ship under its rows when that leaves at least this much height.
const LEAST_PREVIEW := 96.0
## The colour of the flag for a slow connection.
const SLOW := Color(1.0, 0.55, 0.25)
## How strong the tint of the player's colour is, over the screen's background.
const TINT := 0.15
## How round the card's corners are, in pixels.
const ROUND := 12.0
## The value that sets the size of the words in the rows: about as long as a value gets. So the size depends only on
## the card's room, and not on what the rows say, and a change of a value never changes it. A longer value, such as
## the full name of a controller, is cut short with an ellipsis.
const SIZING_VALUE := "Xbox Wireless Controller"

var lobby: Lobby
var player: LobbyPlayer
## The player's number, from 1.
var number := 1
## The place that the player is on, or "" for none.
var focus := ""
## True when the player's connection is slow. Online play sets it. The card keeps room for the flag all the time.
var slow := false
## True while the player customizes their controls.
var customizing := false
## True when the card is a strip. See StartLayout.cards().
var compact := false
## The largest size of the words in the rows. The start screen gives every card the same size: the largest that fits
## the room of every card. See SIZING_VALUE.
var font_limit := 20
## What the Drop out row says after one press, for a few seconds, or "".
var drop_note := ""
## True while the player waits in Change device for a press on a new device. See Intro.start_change_device().
var waiting := false
## True while the player's controller is disconnected. See Intro.is_disconnected().
var disconnected := false

var _preview := ShipPreview.new()
var _page := ControlsPage.new()
## While the player customizes: "" while they are on the page, or "back" or "confirm" on the bar under it.
var _bar := ""
## The controls as they were when the player opened Customize, for Back.
var _snapshot := {}
## Where the parts go. See _arrange(). The bar along the bottom of the card is the Ready bar, or Back and Confirm while
## the player customizes.
var _header := Rect2()
var _rows := {}
var _bar_rect := Rect2()
var _font := 16
var _label_width := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)
	_page.visible = false
	_page.use_menu_buttons(PadDiagram.START_SCREEN_MENU_BUTTONS)
	add_child(_page)
	resized.connect(refresh)


## The player's colour.
func colour() -> Color:
	return Palette.COLOURS[clampi(player.hue, 0, Palette.COLOURS.size() - 1)]


## True when no one here can change this card: the player is on another machine.
func is_read_only() -> bool:
	return not player.on_this_machine


## Shows the player's choices again.
func refresh() -> void:
	if player == null:
		return
	_arrange()
	_preview.show_ship(player.ship_kind, colour())
	if customizing:
		_page.show_layout()
	queue_redraw()


## The size of the words in the rows. See font_limit.
func font_size() -> int:
	return _font


## The card's border, just inside its edges.
func _edge() -> Rect2:
	return Rect2(Vector2.ONE, size - Vector2.ONE * 2.0)


## Works out where each part of the card goes, and how big its words are, for the size of the card.
func _arrange() -> void:
	var pad := clampf(minf(size.x, size.y) * 0.035, 8.0, 16.0)
	var inner := Rect2(Vector2.ONE * pad, size - Vector2.ONE * pad * 2.0)
	if compact:
		_header = inner
		_preview.visible = false
		_page.visible = false
		return
	var head := clampf(size.y * 0.085, 24.0, 40.0)
	var bar_height := clampf(size.y * 0.085, 26.0, 46.0)
	var gap := clampf(size.y * 0.02, 4.0, 10.0)
	_header = Rect2(inner.position, Vector2(inner.size.x, head))
	# The bar fills the bottom of the card, out to its border.
	var edge := _edge()
	_bar_rect = Rect2(edge.position.x, edge.end.y - bar_height, edge.size.x, bar_height)
	var bottom := _bar_rect.position.y - gap
	var body := Rect2(inner.position.x, _header.end.y + gap, inner.size.x, bottom - _header.end.y - gap)
	var wide := size.x >= WIDE
	var column := Rect2(body.position, Vector2(body.size.x * 0.56 if wide else body.size.x, body.size.y))
	var row_height := minf(body.size.y / ROWS.size(), 54.0 if wide else 34.0)
	_rows.clear()
	for i in ROWS.size():
		_rows[ROWS[i]] = Rect2(column.position.x, column.position.y + i * row_height, column.size.x, row_height)
	_font = clampi(int(row_height * 0.53), 11, font_limit)
	while _font > 11 and not _fits(column.size.x):
		_font -= 1
	var rows_height := row_height * ROWS.size()
	var picture := Rect2()
	if wide:
		picture = Rect2(body.position.x + body.size.x * 0.58, body.position.y, body.size.x * 0.42, body.size.y)
	elif body.size.y - rows_height >= LEAST_PREVIEW:
		picture = Rect2(body.position.x, body.position.y + rows_height + 4.0, body.size.x, body.size.y - rows_height - 4.0)
	_preview.visible = picture.has_area() and not customizing
	_preview.position = picture.position
	_preview.size = picture.size
	_page.visible = customizing
	_page.position = body.position
	_page.size = body.size


## True when every part of the card fits inside it: the rows above the bar, the labels and SIZING_VALUE across each
## row, and the bar inside the card. A strip and a card that customizes have no rows.
func fits() -> bool:
	if compact or customizing:
		return Rect2(Vector2.ZERO, size).encloses(_header)
	var last: Rect2 = _rows[ROWS[-1]]
	return last.end.y <= _bar_rect.position.y and Rect2(Vector2.ZERO, size).encloses(_bar_rect) and _fits(last.size.x)


## True when the labels and SIZING_VALUE fit across a width at the card's font size.
func _fits(width: float) -> bool:
	_label_width = 0.0
	for place in ROWS:
		if not place in ACTIONS:
			_label_width = maxf(_label_width, StartDraw.text_width(self, LABELS[place], _font))
	return _label_width + _font + StartDraw.choice_width(self, SIZING_VALUE, _font) <= width


## The text of a row's value.
func value_text(place: String) -> String:
	match place:
		"vote":
			return Levels.ALL[clampi(player.level_vote, 0, Levels.ALL.size() - 1)]["name"]
		"ship":
			return ShipKinds.name_of(player.ship_kind)
		"colour":
			return Palette.NAMES[clampi(player.hue, 0, Palette.NAMES.size() - 1)]
		"device":
			return device_text()
		"layout":
			var seat := lobby.seat_of(player.id) if lobby != null else null
			var changed := seat != null and seat.pad.preset == player.layout and seat.pad.is_changed()
			return player.layout + (", changed" if changed else "")
		"handicap":
			if player.handicap == 0:
				return "None"
			return "%s× health, firepower" % String.num(ShipStats.handicap_factor(player.handicap), 2)
	return ""


## The player's one device: the keyboard and mouse, or the name of their controller. Only Change device changes it.
func device_text() -> String:
	if player.keyboard or player.device == LobbyPlayer.KEYBOARD:
		return "Keyboard and mouse"
	if player.device < 0:
		return "None yet"
	var pad := Input.get_joy_name(player.device) if not is_read_only() else ""
	return pad if pad != "" else "Controller"


## True when left and right change this row's value. The device row only names the player's device.
func is_changeable(place: String) -> bool:
	return not (is_read_only() or place in ACTIONS or place == "device")


## What the card says in place of its rows, as [what to press, and a second line], or [] when it shows its rows: while
## the player has no device yet, while they wait in Change device, and while their controller is disconnected.
func message() -> Array[String]:
	if player == null or is_read_only():
		return []
	if waiting:
		var cancel := "To cancel, press any key." if player.keyboard else "To cancel, press any button on your controller."
		return ["Press any button on the new device", cancel]
	var keyboard_free := lobby == null or lobby.keyboard_player() == null
	if disconnected:
		return ["Controller disconnected", "Connect it again, or press any button on another controller%s." % (", or any key" if keyboard_free else "")]
	if player.device == -1:
		return ["Press any button to play", "on the %s that you want to play with." % ("controller or keyboard" if keyboard_free else "controller")]
	return []


func _draw() -> void:
	if player == null:
		return
	var hue := colour()
	var edge := _edge()
	StartDraw.fill(self, edge, Color(hue, TINT), ROUND)
	# The bar goes under the card's border, so that the border stays whole.
	if not compact and customizing:
		_draw_customize_bar(hue)
	elif not compact:
		_draw_ready(hue)
	StartDraw.outline(self, edge, hue, 2.0, ROUND)
	_draw_header(hue)
	if compact or customizing:
		return
	if not message().is_empty():
		_draw_message(hue)
		return
	for place in ROWS:
		_draw_row(place, _rows[place], hue)


## The sizes of the words in the header: the player's number, and the smaller words.
func _header_sizes() -> Vector2i:
	var size_of_name := clampi(int(_header.size.y * 0.6), 14, 24)
	if compact:
		size_of_name = clampi(int(_header.size.y * 0.5), 14, 18)
	return Vector2i(size_of_name, clampi(size_of_name - 6, 11, 15))


func _draw_header(hue: Color) -> void:
	var size_of_name := _header_sizes().x
	var middle := _header.get_center().y
	var small := _header_sizes().y
	var right := _header.end.x - 4.0
	if is_read_only():
		var mark := float(small) * 1.4
		StartDraw.machine_mark(self, Vector2(right - mark * 0.6, middle - 2.0), mark, hue)
		right -= mark * 1.3 + 6.0
	# The flag for a slow connection goes before the machine's name. Its room stays, so that the header does not
	# move when the connection slows.
	var flag := "Slow" if is_read_only() else ""
	var flag_width := StartDraw.text_width(self, flag, small) + 14.0 if flag != "" else 0.0
	if compact:
		right = _draw_compact_row(right, middle, small)
	var title := _header_title(right - flag_width - 12.0 - _header.position.x, size_of_name)
	var title_end := _header.position.x + 4.0 + StartDraw.text_width(self, title, size_of_name)
	StartDraw.text(self, Vector2(_header.position.x + 4.0, middle), title, size_of_name, hue)
	if is_read_only():
		var machine := player.machine if player.machine != "" else "Another machine"
		var room := right - flag_width - 12.0 - title_end - 12.0
		var words := machine
		while words.length() > 1 and StartDraw.text_width(self, words + "…", small) > room:
			words = words.left(-1)
		if words != machine:
			words += "…"
		StartDraw.right(self, Vector2(right, middle), words, small, hue)
		right -= StartDraw.text_width(self, words, small) + 12.0
	if slow and flag != "":
		var pill := Rect2(right - flag_width, middle - small * 0.75, flag_width, small * 1.5)
		StartDraw.fill(self, pill, Color(SLOW, 0.2), small * 0.75)
		StartDraw.outline(self, pill, SLOW, 1.4, small * 0.75)
		StartDraw.centred(self, pill.get_center(), flag, small, SLOW)


## The header's title, as long as it fits a width: the player's number, and what the card shows.
func _header_title(width: float, size: int) -> String:
	var title := "PLAYER %d" % number
	var options: Array[String] = [title]
	if customizing:
		options = [title + "  ·  CUSTOMIZE CONTROLS", title + "  ·  CUSTOMIZE", title]
	elif compact:
		options = [title + "  ·  " + ("READY" if player.ready else "NOT READY"), title]
	for option in options:
		if StartDraw.text_width(self, option, size) <= width:
			return option
	return title


## A compact card shows the row that the player is on, at the right of its header. Returns where the room to its
## left ends.
func _draw_compact_row(right: float, middle: float, small: int) -> float:
	if not focus in ROWS or focus in ACTIONS:
		return right
	var shown := _compact_value(right, middle, small)
	var size: int = shown[2]
	var width: float = shown[1]
	StartDraw.choice(self, shown[0], value_text(focus), size, StartDraw.GOLD, is_changeable(focus))
	right -= width + 10.0
	StartDraw.right(self, Vector2(right, middle), LABELS[focus], size, StartDraw.GOLD)
	return right - StartDraw.text_width(self, LABELS[focus], size) - 12.0


## Where a strip shows the value of the row that the player is on, with its right end at right: [its left end and
## middle, its width, the size of its words].
func _compact_value(right: float, middle: float, small: int) -> Array:
	var size := small + 1
	var value := value_text(focus)
	var width := StartDraw.choice_width(self, value, size) if is_changeable(focus) else StartDraw.text_width(self, value, size)
	return [Vector2(right - width, middle), width, size]


## The card's message, in place of its rows: what to press in gold, on one line, and under it more words in the
## player's colour.
func _draw_message(hue: Color) -> void:
	var lines := message()
	var first: Rect2 = _rows[ROWS[0]]
	var last: Rect2 = _rows[ROWS[-1]]
	var room := Rect2(first.position, Vector2(first.size.x, last.end.y - first.position.y))
	var font := StartDraw.font(self)
	var big := clampi(_font + 4, 14, 24)
	while big > _font and StartDraw.text_width(self, lines[0], big) > room.size.x - 16.0:
		big -= 1
	var band := Rect2(room.position.x, room.get_center().y - big * 2.2, room.size.x, big * 2.0)
	StartDraw.fill(self, band, Color(StartDraw.GOLD, 0.1), 8.0)
	StartDraw.centred(self, band.get_center(), lines[0], big, StartDraw.GOLD)
	var below := Vector2(room.position.x + 8.0, band.end.y + 8.0 + font.get_ascent(_font))
	draw_multiline_string(font, below, lines[1], HORIZONTAL_ALIGNMENT_CENTER, room.size.x - 16.0, _font, 3, hue)


func _draw_row(place: String, rect: Rect2, hue: Color) -> void:
	# Player 1 cannot drop out, and no one here can drop out a player on another machine, or open their controls.
	if (place == "drop_out" and (lobby == null or not lobby.can_drop_out(player.id))) or (place in ACTIONS and is_read_only()):
		return
	var on := focus == place
	var middle := rect.get_center().y
	if on:
		StartDraw.fill(self, rect.grow_individual(0.0, -1.0, 0.0, -1.0), Color(StartDraw.GOLD, 0.1), 6.0)
	var colour := StartDraw.GOLD if on else hue
	if place in ACTIONS:
		var indent := _font * 1.2
		StartDraw.text(self, Vector2(rect.position.x + indent, middle), "›", _font, colour)
		StartDraw.icon_text(self, Vector2(rect.position.x + indent + _font * 0.8, middle), _action_words(place, on), _font - 1, colour)
		return
	StartDraw.text(self, Vector2(rect.position.x + 6.0, middle), LABELS[place], _font, colour)
	StartDraw.choice(self, _value_at(place), _value_words(place), _font, colour, is_changeable(place))


## Where a row's value starts: its left end and middle.
func _value_at(place: String) -> Vector2:
	var rect: Rect2 = _rows[place]
	return Vector2(rect.position.x + 6.0 + _label_width + _font, rect.get_center().y)


## The words of a row's value, cut short to fit the row.
func _value_words(place: String) -> String:
	var rect: Rect2 = _rows[place]
	return _fit(value_text(place), rect.end.x - _value_at(place).x, is_changeable(place))


## What an action row says: its name, and when the player is on it, what to press. A button shows as its icon.
func _action_words(place: String, on: bool) -> String:
	if place == "drop_out" and drop_note != "":
		return drop_note
	if not on:
		return LABELS[place]
	return LABELS[place] + "   " + _choose_words() + (" twice" if place == "drop_out" else "")


## The press that chooses, for the player's device: Enter, or the icon of the controller's bottom face button.
func _choose_words() -> String:
	return "Enter" if player.keyboard else "{bottom}"


## The text, cut short with an ellipsis when it does not fit in a width with its arrows.
func _fit(words: String, width: float, arrows: bool) -> String:
	var extra := StartDraw.choice_width(self, "", _font) if arrows else 0.0
	if StartDraw.text_width(self, words, _font) + extra <= width:
		return words
	while words.length() > 1 and StartDraw.text_width(self, words + "…", _font) + extra > width:
		words = words.left(-1)
	return words + "…"


## The Ready bar. A straight line splits it from the rows. When the player is ready, it fills with their colour.
func _draw_ready(hue: Color) -> void:
	var on := focus == "ready"
	var words_size := clampi(int(_bar_rect.size.y * 0.5), 13, 22)
	if player.ready:
		StartDraw.fill(self, _bar_rect, hue, ROUND, StartDraw.BOTTOM_CORNERS)
	elif on:
		StartDraw.fill(self, _bar_rect, Color(StartDraw.GOLD, 0.12), ROUND, StartDraw.BOTTOM_CORNERS)
	if on and player.ready:
		StartDraw.outline(self, _bar_rect.grow(-4.0), StartDraw.GOLD, 2.0, ROUND - 4.0, StartDraw.BOTTOM_CORNERS)
	StartDraw.bar_lines(self, _bar_rect, StartDraw.GOLD if on else hue, false, 2.0 if on else 1.6)
	var words := "NOT READY"
	var colour := hue
	if player.ready:
		words = "READY"
		colour = StartDraw.BACKGROUND
	elif on and not is_read_only():
		words = "READY?   " + _choose_words()
		colour = StartDraw.GOLD
	var width := StartDraw.icon_text_width(self, words, words_size)
	StartDraw.icon_text(self, _bar_rect.get_center() - Vector2(width / 2.0, 0.0), words, words_size, colour)


## Back and Confirm, while the player customizes: one bar along the bottom of the card, split in two, where the Ready
## bar is at other times. The half that the player is on is gold.
func _draw_customize_bar(hue: Color) -> void:
	var words_size := clampi(int(_bar_rect.size.y * 0.45), 12, 20)
	var names := {"back": "Back", "confirm": "Confirm"}
	var halves := StartDraw.halves(_bar_rect)
	for i in halves.size():
		var place: String = names.keys()[i]
		var box: Rect2 = halves[i][0]
		var on := _bar == place
		if on:
			StartDraw.fill(self, box, Color(StartDraw.GOLD, 0.12), ROUND, halves[i][1])
		StartDraw.centred(self, box.get_center(), names[place], words_size, StartDraw.GOLD if on else hue)
	StartDraw.bar_lines(self, _bar_rect, StartDraw.GOLD if _bar != "" else hue, true, 2.0 if _bar != "" else 1.6)


## Opens Customize: the card shows the player's controls page.
func open_customize() -> void:
	var seat := lobby.seat_of(player.id)
	if seat == null:
		return
	_snapshot = seat.controls()
	customizing = true
	_bar = ""
	_page.open(seat)
	refresh()


## Closes Customize. With keep false, the controls go back to how they were when it opened.
func close_customize(keep: bool) -> void:
	var seat := lobby.seat_of(player.id)
	if seat != null and not keep:
		seat.use_controls(_snapshot)
	customizing = false
	_bar = ""
	refresh()


## True while the player chooses a new button or key on their controls page.
func is_picking() -> bool:
	return customizing and _page.is_picking()


## One input of the player while they customize. Returns "back" or "confirm" when they choose to leave, and "" when
## they stay. B or Esc goes to Back first, so that one press does not undo the changes. As on the rest of the start
## screen, Start chooses, as A does, and Select moves down. Tab switches the page's tabs here, so it does not move.
func handle_customize(event: InputEvent) -> String:
	if _page.is_picking():
		_page.handle(event)
		queue_redraw()
		return ""
	if StartFocus.is_start(event):
		event = _pressed("menu_accept")
	elif StartFocus.is_select(event) and not event is InputEventKey:
		event = _pressed("menu_down")
	var back := event.is_action_pressed("menu_back") or (event is InputEventKey and event.is_action_pressed("menu"))
	if _bar == "":
		if back:
			_bar = "back"
		elif event.is_action_pressed("menu_down") and _page.place() == _page.places()[-1]:
			_bar = "confirm"
		elif not _page.handle(event):
			return ""
		Sounds.play("click")
		queue_redraw()
		return ""
	if back:
		return "back"
	if event.is_action_pressed("menu_accept"):
		return _bar
	if event.is_action_pressed("menu_left"):
		_bar = "back"
	elif event.is_action_pressed("menu_right"):
		_bar = "confirm"
	elif event.is_action_pressed("menu_up"):
		_bar = ""
		_page.go_to(_page.places()[-1])
	elif event.is_action_pressed("menu_down"):
		_bar = ""
		_page.go_to(_page.places()[0])
	else:
		return ""
	Sounds.play("click")
	queue_redraw()
	return ""


## A press of a menu action, so that Start and Select can do what A and down do.
static func _pressed(action: String) -> InputEventAction:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	return press


## Where the player is while they customize: a place of the page, or "back" or "confirm" on the bar.
func customize_place() -> String:
	return _bar if _bar != "" else _page.place()


## What a cursor can point at on this card, for MenuCursor, in the canvas's coordinates: each row, the two arrows of
## each value, and the Ready bar. A strip has one target, the row that the player is on, with the arrows of its value.
## Over a strip, a player who is not on their card goes to its top row. While the player customizes, see
## customize_targets() instead. A card that no one here can change has none.
func targets() -> Array:
	var out: Array = []
	if player == null or is_read_only() or customizing or not message().is_empty():
		return out
	var to_canvas := get_global_transform()
	if compact:
		var place := focus if focus in StartFocus.CARD else "vote"
		if place == focus and focus in ROWS and is_changeable(focus):
			var shown := _compact_value(_header.end.x - 4.0, _header.get_center().y, _header_sizes().y)
			var arrows := StartDraw.arrow_rects(shown[0], shown[1], shown[2], _header.size.y)
			out.append(MenuCursor.target(place, to_canvas * arrows[0], -1))
			out.append(MenuCursor.target(place, to_canvas * arrows[1], 1))
		out.append(MenuCursor.target(place, to_canvas * _edge()))
		return out
	for place in ROWS:
		var rect: Rect2 = _rows[place]
		if is_changeable(place):
			var arrows := StartDraw.arrow_rects(_value_at(place), StartDraw.choice_width(self, _value_words(place), _font), _font, rect.size.y)
			out.append(MenuCursor.target(place, to_canvas * arrows[0], -1))
			out.append(MenuCursor.target(place, to_canvas * arrows[1], 1))
		out.append(MenuCursor.target(place, to_canvas * rect))
	out.append(MenuCursor.target("ready", to_canvas * _bar_rect))
	return out


## What a cursor can point at while the player customizes: the places of the page, and Back and Confirm on the bar.
func customize_targets() -> Array:
	var out := _page.targets()
	var to_canvas := get_global_transform()
	var halves := StartDraw.halves(_bar_rect)
	out.append(MenuCursor.target("back", to_canvas * (halves[0][0] as Rect2)))
	out.append(MenuCursor.target("confirm", to_canvas * (halves[1][0] as Rect2)))
	return out


## A cursor is over a place of Customize: a place of the page, or Back or Confirm on the bar. The player goes there.
## Returns true when that is a new place.
func hover_customize(place: String) -> bool:
	var before := customize_place()
	if place == "back" or place == "confirm":
		_bar = place
	elif place in _page.places():
		_bar = ""
		if _page.place() != place:
			_page.go_to(place)
	queue_redraw()
	return customize_place() != before


## A press of A, Start, or a click, on a target of Customize. Returns "back" or "confirm" when the player leaves, as
## handle_customize() does, and "" when they stay.
func press_customize(target: Dictionary) -> String:
	var place: String = target["place"]
	if place == "back" or place == "confirm":
		return place
	_page.press(target)
	queue_redraw()
	return ""


## The list that a cursor scrolls at its edges while the player customizes, or null.
func scroller() -> ScrollContainer:
	return _page.scroller() if customizing else null
