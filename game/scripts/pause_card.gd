class_name PauseCard
extends Control
## The picture of one player's menu in a match, over their own part of the screen. It looks as the start screen does.
## PlayerMenu says what it shows, and handles the player's presses.
##
## The player's own settings are on their card, as on the start screen (StartCard): its border, its tint, and its words
## are in the player's colour, and the row that the player is on is gold. A setting has its value between two small
## arrows. A row that does something, such as Customize controller, starts with "›". Resume is a bar across the bottom
## of the card, where Ready is on the start screen. Over the bar, small words say how to use the menu.
##
## The settings for everyone are in a frame of their own, in the rainbow, as on the start screen's side cards
## (StartBoard): For everyone. The frame is under the card, or beside it in a wide and short part of the screen. Each
## player's menu has its own frame, in the player's own part of the screen. So each player reaches it with their own
## cursor, and a menu that is open while the game goes on covers only its own player's part of the screen. Its last
## row, Level, picks a level by its name. Once the player picked another level, what to press to go there shows after
## the name while they are on the row. Its first row, Mode, works the same way. See PICKS.
##
## The words are as big as fits. The card and the frame keep clear of the minimap: see keep_clear.
##
## A page, such as the picture of the player's controller, fills a card of its own, as Customize does on the start
## screen. The page's title is the card's first row, and Back is a button at its right end. So the picture has all the
## rest of the card, also in a quarter of the screen. See page.

## The words before each setting's value. A row with no label here does something when the player chooses it.
const LABELS := {
	"colour": "COLOUR", "layout": "LAYOUT", "invert_y": "INVERT UP / DOWN", "invert_x": "INVERT LEFT / RIGHT",
	"handicap": "HANDICAP", "mode": "MODE", "bots": "BOTS", "difficulty": "DIFFICULTY", "bots_fight": "BOTS ATTACK",
	"drones": "DRONES", "win": "GAME LENGTH", "split": "SCREENS", "level": "LEVEL",
}
## The values that set how wide the card and the frame are: about as long as a value gets. So the size of the words
## depends on the room, and not on the values, and a change of a value never changes it. A longer value is cut short
## with an ellipsis.
const SIZING_VALUE := "1.25× health, firepower"
const SHARED_SIZING_VALUES: Array[String] = ["The level's own", "First to 20 kills"]
## The settings that pick a value first, and then go to it with A, such as Level, and Mode, which starts the level
## again. Their rows leave room for what to press after the value, and the longest name of a level sets the width of
## Level's row. See goes.
const PICKS: Array[String] = ["mode", "level"]
## The title of the frame of the settings for everyone.
const SHARED_TITLE := "FOR EVERYONE"
## The largest and the smallest size of the words in the rows.
const MOST := 20
const LEAST := 10
## How tall a row is, for each pixel of the size of its words.
const ROW := 1.85
## How strong the tint of the player's colour is, as on the start screen.
const TINT := StartCard.TINT
## How round the corners of the card, and of the frame, are.
const ROUND := StartCard.ROUND
const SHARED_ROUND := StartBoard.SIDE_ROUND
## The dark under the card and the frame, so that their words show over the game.
const UNDER := Color(0.01, 0.01, 0.03, 0.9)

## The player's number, from 1, and their colour.
var number := 1
var hue := Color.WHITE
## True when the player plays on the keyboard and mouse: a hint names Enter, and not the icon of a button.
var keyboard := false
## True while the game is paused. The card's title says so.
var paused := true
## The rows of the card, and of the frame for everyone, top to bottom: names of PlayerMenu.ITEMS.
var card_rows: Array[String] = []
var shared_rows: Array[String] = []
## The value of each setting, and the words of each row that does something, by item. Resume has the bar's words.
var values := {}
## The items that show, but that no one here can change: they are grey, with no arrows.
var locked: Array = []
## The item that the player is on, or "" for none.
var focus := ""
## The settings of PICKS where the player picked another value, so that A goes to it. While the player is on one, what
## to press shows after its value.
var goes: Array = []
## How to use the menu, in small words over the Resume bar. A name in braces is a button's icon: see IconText.
var help := ""
## The part of the player's screen that the menu keeps clear: where the minimap is, or an empty rect. See World.
var keep_clear := Rect2():
	set(value):
		if value != keep_clear:
			keep_clear = value
			refresh()
## The page that fills its own card, in place of the card and the frame: "" for none. page_control is the page itself,
## which the card places inside it.
var page := ""
var page_control: Control
## True while the player's cursor is over the Back button of a page.
var back_lit := false

## Where the parts go, and how big the words are. See _arrange().
var _font := 16
var _row_height := 30.0
var _card := Rect2()
var _shared := Rect2()
var _shared_columns := 1
var _header := Rect2()
var _bar := Rect2()
var _rows := {}
var _label_width := 0.0
var _shared_label_width := 0.0
var _help_lines: Array[String] = []
var _help_size := 13
var _help_top := 0.0
## What the parts were worked out for: see refresh().
var _arranged_for := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = StartDraw.shimmer()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(refresh)


## Works out where the parts go again, when anything that they depend on changed, and draws the card again.
func refresh() -> void:
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [size, keep_clear, card_rows, shared_rows, help, keyboard, page, _action_words_key(), values.get("resume", "")]
	if key != _arranged_for:
		_arranged_for = key
		if not _room().has_area():
			# The menu has no size yet.
			_card = Rect2()
			_shared = Rect2()
		elif page != "":
			_arrange_page()
		else:
			_arrange()
	queue_redraw()


func _action_words_key() -> String:
	var words: Array[String] = []
	for item in card_rows + shared_rows:
		if not LABELS.has(item):
			words.append(values.get(item, ""))
	return ",".join(words)


## The size of the words in the rows.
func font_size() -> int:
	return _font


## Where the card is, and the frame of the settings for everyone.
func card_rect() -> Rect2:
	return _card


func shared_rect() -> Rect2:
	return _shared


## The Resume bar across the bottom of the card, or the Back button of a page.
func bar_rect() -> Rect2:
	return _bar


## Where a row is, or an empty rect.
func row_rect(item: String) -> Rect2:
	return _rows.get(item, Rect2())


## How the frame for everyone is laid out: in one column, or two.
func shared_columns() -> int:
	return _shared_columns


## The room for the menu: the player's part of the screen, inside a margin. It is empty while the menu has no size.
func _room() -> Rect2:
	var margin := clampf(minf(size.x, size.y) * 0.025, 6.0, 16.0)
	if size.x <= margin * 2.0 or size.y <= margin * 2.0:
		return Rect2()
	return Rect2(Vector2.ZERO, size).grow(-margin)


## The part to keep clear, with a gap around it.
func _clear_of() -> Rect2:
	return keep_clear.grow(6.0) if keep_clear.has_area() else Rect2()


## True when a rect is in the room and clear of the minimap.
func _free(rect: Rect2, room: Rect2) -> bool:
	if not room.grow(0.5).encloses(rect):
		return false
	var clear := _clear_of()
	return not (clear.has_area() and clear.intersects(rect))


# --- The card and the frame ---------------------------------------------------------------------------------------


## The sizes of the parts of the card and the frame, for a size of the words.
func _measure(f: int) -> Dictionary:
	var row := roundf(f * ROW)
	var pad := roundf(clampf(f * 0.7, 8.0, 14.0))
	var head := roundf(clampf(f * 2.0, 24.0, 40.0))
	var bar := roundf(clampf(f * 2.2, 26.0, 44.0))
	var gap := roundf(clampf(f * 0.4, 4.0, 8.0))
	var label_width := _widest_label(card_rows, f)
	var shared_label_width := _widest_label(shared_rows, f)
	var inside := 0.0
	for item in card_rows:
		inside = maxf(inside, _row_width(item, f, label_width, SIZING_VALUE))
	inside = maxf(inside, StartDraw.text_width(self, "PLAYER %d" % number, _title_size(head)) + 8.0)
	inside = maxf(inside, StartDraw.icon_text_width(self, _bar_words(true), _bar_size(bar)) + 16.0)
	var column := StartDraw.text_width(self, SHARED_TITLE, f) + 8.0
	for item in shared_rows:
		for sizing in _sizing_values(item):
			column = maxf(column, _row_width(item, f, shared_label_width, sizing))
	return {
		"font": f, "row": row, "pad": pad, "head": head, "bar": bar, "gap": gap, "label_width": label_width,
		"shared_label_width": shared_label_width, "card_width": ceilf(inside + pad * 2.0 + 2.0), "column": ceilf(column),
		"help_size": clampi(f - 3, 10, 14),
	}


## The widest label of some rows, at a size of the words.
func _widest_label(rows: Array[String], f: int) -> float:
	var widest := 0.0
	for item in rows:
		if LABELS.has(item):
			widest = maxf(widest, StartDraw.text_width(self, LABELS[item], f))
	return widest


## How wide a row's words are: its label and a value as long as sizing, or what the row does with its hint. A row of
## PICKS has room for what to press after its value.
func _row_width(item: String, f: int, label_width: float, sizing: String) -> float:
	if LABELS.has(item):
		return 6.0 + label_width + f + StartDraw.choice_width(self, sizing, f) + _go_width(item, f) + 6.0
	return f * 2.0 + StartDraw.icon_text_width(self, _action_words(item, true), f - 1) + 6.0


## The values that set how wide a row of the frame for everyone is: the names of the levels for Level, and of the modes
## for Mode.
func _sizing_values(item: String) -> Array[String]:
	if item == "mode":
		return [Snake.mode_name(false), Snake.mode_name(true)]
	if item != "level":
		return SHARED_SIZING_VALUES
	var names: Array[String] = []
	for level: Dictionary in Levels.ALL:
		names.append(level["name"])
	return names


## The room for what to press after the value of a row of PICKS, at a size of the words. Other rows need none.
func _go_width(item: String, f: int) -> float:
	if not item in PICKS:
		return 0.0
	return f * 0.5 + StartDraw.icon_text_width(self, _choose_words(), f - 1)


## How tall the card is, at a width: the header, the rows, the help over the bar, and the bar.
func _card_height(sizes: Dictionary, width: float) -> float:
	var lines := _wrap(help, width - sizes["pad"] * 2.0, sizes["help_size"]).size()
	var help_height: float = lines * _help_line(sizes["help_size"]) + (sizes["gap"] if lines > 0 else 0.0)
	return 2.0 + sizes["pad"] + sizes["head"] + sizes["gap"] + card_rows.size() * sizes["row"] + sizes["gap"] + help_height + sizes["gap"] + sizes["bar"]


## How wide and tall the frame for everyone is, in a number of columns.
func _shared_size(sizes: Dictionary, columns: int) -> Vector2:
	if shared_rows.is_empty():
		return Vector2.ZERO
	var pad: float = sizes["pad"]
	var rows := ceili(shared_rows.size() / float(columns))
	var width: float = pad * 2.0 + columns * sizes["column"] + (columns - 1) * pad * 1.5
	return Vector2(width, _shared_title_height(sizes) + rows * sizes["row"] + pad * 0.8)


func _shared_title_height(sizes: Dictionary) -> float:
	return roundf(sizes["font"] * 2.3)


func _help_line(help_size: int) -> float:
	return roundf(help_size * 1.4)


## Works out where the card and the frame go, and how big the words are: the biggest words that fit the room, clear
## of the minimap. The card and the frame stand one over the other, or side by side. See _plans().
func _arrange() -> void:
	var room := _room()
	for f in range(MOST, LEAST - 1, -1):
		var sizes := _measure(f)
		for plan: Dictionary in _plans(sizes, room):
			if _free(plan["card"], room) and (shared_rows.is_empty() or _free(plan["shared"], room)):
				_use(sizes, plan)
				return
	# Nothing fits: the smallest words, one over the other, from the top left.
	var smallest := _measure(LEAST)
	var plan: Dictionary = _plans(smallest, Rect2(room.position, Vector2(1.0e6, 1.0e6)))[0]
	_use(smallest, plan)


## The ways to place the card and the frame at a size of the words, best first. Each is {card, shared, columns}.
##
## One over the other, the card and the frame are as wide as each other. The frame has two columns when that does not
## make the card much wider. They go in the middle of the room, or to one side of it, away from the minimap.
##
## Side by side, the card is on one side and the frame on the other. Their tops line up, or their bottoms. So the
## frame can sit over or under the minimap, beside the card, as it does in a quarter of the screen.
func _plans(sizes: Dictionary, room: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gap: float = sizes["gap"] * 2.0
	var counts: Array[int] = [1]
	if shared_rows.size() >= 4 and _shared_size(sizes, 2).x <= sizes["card_width"] * 1.15:
		counts = [2, 1]
	for columns in counts:
		var shared := _shared_size(sizes, columns)
		var width: float = maxf(sizes["card_width"], shared.x)
		var card_height := _card_height(sizes, width)
		var height: float = card_height + (gap + shared.y if shared.y > 0.0 else 0.0)
		for at in _spots(Vector2(width, height), room):
			out.append({
				"card": Rect2(at, Vector2(width, card_height)),
				"shared": Rect2(at + Vector2(0.0, card_height + gap), Vector2(width, shared.y)), "columns": columns,
			})
	if shared_rows.is_empty():
		return out
	for columns in [1, 2]:
		var shared := _shared_size(sizes, columns)
		var card := Vector2(sizes["card_width"], _card_height(sizes, sizes["card_width"]))
		var width: float = card.x + gap + shared.x
		var tallest := maxf(card.y, shared.y)
		for x: float in [room.get_center().x - width / 2.0, room.position.x, room.end.x - width]:
			for card_first: bool in [true, false]:
				var card_x := x if card_first else x + shared.x + gap
				var shared_x := x + card.x + gap if card_first else x
				# The tops line up, in the middle of the room or at its top, or the bottoms line up at its bottom.
				var tops: Array[Vector2] = [
					Vector2.ONE * roundf(room.get_center().y - tallest / 2.0), Vector2.ONE * room.position.y,
					Vector2(room.end.y - card.y, room.end.y - shared.y),
				]
				for top in tops:
					out.append({"card": Rect2(roundf(card_x), top.x, card.x, card.y), "shared": Rect2(roundf(shared_x), top.y, shared.x, shared.y), "columns": columns})
	return out


## Where a block of a size can go in the room, best first: in the middle, then at the top or the bottom, then at
## each side, then in each corner. Each is its top left corner.
static func _spots(block: Vector2, room: Rect2) -> Array[Vector2]:
	var middle := room.get_center() - block / 2.0
	var xs: Array[float] = [middle.x, room.position.x, room.end.x - block.x]
	var ys: Array[float] = [middle.y, room.position.y, room.end.y - block.y]
	var out: Array[Vector2] = []
	for pair: Array in [[0, 0], [0, 1], [0, 2], [1, 0], [2, 0], [1, 1], [2, 1], [1, 2], [2, 2]]:
		out.append(Vector2(xs[pair[0]], ys[pair[1]]).round())
	return out


## Places the parts of the card and the frame, for the plan that fits.
func _use(sizes: Dictionary, plan: Dictionary) -> void:
	_font = sizes["font"]
	_row_height = sizes["row"]
	_label_width = sizes["label_width"]
	_shared_label_width = sizes["shared_label_width"]
	_help_size = sizes["help_size"]
	_card = plan["card"]
	_shared = plan["shared"] if not shared_rows.is_empty() else Rect2()
	_shared_columns = plan["columns"]
	var pad: float = sizes["pad"]
	var gap: float = sizes["gap"]
	_header = Rect2(_card.position + Vector2(pad, pad), Vector2(_card.size.x - pad * 2.0, sizes["head"]))
	_bar = Rect2(_card.position.x + 1.0, _card.end.y - 1.0 - sizes["bar"], _card.size.x - 2.0, sizes["bar"])
	_rows.clear()
	var top := _header.end.y + gap
	for i in card_rows.size():
		_rows[card_rows[i]] = Rect2(_card.position.x + pad, top + i * _row_height, _card.size.x - pad * 2.0, _row_height)
	_help_lines = _wrap(help, _card.size.x - pad * 2.0, _help_size)
	_help_top = _bar.position.y - gap - _help_lines.size() * _help_line(_help_size)
	if _shared.has_area():
		var per_column := ceili(shared_rows.size() / float(_shared_columns))
		var column_gap := pad * 1.5
		var column_width := (_shared.size.x - pad * 2.0 - column_gap * (_shared_columns - 1)) / _shared_columns
		for i in shared_rows.size():
			var column := i / per_column
			var x := _shared.position.x + pad + column * (column_width + column_gap)
			var y := _shared.position.y + _shared_title_height(sizes) + (i % per_column) * _row_height
			_rows[shared_rows[i]] = Rect2(x, y, column_width, _row_height)


## Words cut into lines that fit a width, at a size. Each line of the words starts a new line. A button's icon counts
## as its width: see StartDraw.icon_text_width().
func _wrap(words: String, width: float, at_size: int) -> Array[String]:
	var out: Array[String] = []
	if words == "":
		return out
	for paragraph in words.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var longer := word if line == "" else line + " " + word
			if line != "" and StartDraw.icon_text_width(self, longer, at_size) > width:
				out.append(line)
				line = word
			else:
				line = longer
		out.append(line)
	return out


# --- A page -------------------------------------------------------------------------------------------------------


## Works out where the card of a page goes: the room clear of the minimap where a picture can be biggest. A picture
## is wider than it is tall, so a wide room wins over a tall room of the same size. The page fills the card. Its title
## is smaller on a short card, so that the picture has more room, and the Back button sits at the right end of it.
func _arrange_page() -> void:
	var room := _room()
	var clear := _clear_of()
	if clear.has_area() and clear.intersects(room):
		var best := Rect2()
		var best_score := 0.0
		for side in [
			Rect2(room.position, Vector2(clear.position.x - room.position.x, room.size.y)),
			Rect2(Vector2(clear.end.x, room.position.y), Vector2(room.end.x - clear.end.x, room.size.y)),
			Rect2(room.position, Vector2(room.size.x, clear.position.y - room.position.y)),
			Rect2(Vector2(room.position.x, clear.end.y), Vector2(room.size.x, room.end.y - clear.end.y)),
		]:
			var score := minf(side.size.x, side.size.y * 1.5)
			if side.size.x > 0.0 and side.size.y > 0.0 and score > best_score:
				best = side
				best_score = score
		if best.has_area():
			room = best
	_card = room
	_shared = Rect2()
	_rows.clear()
	_help_lines.clear()
	var pad := roundf(clampf(minf(room.size.x, room.size.y) * 0.03, 8.0, 14.0))
	var title_size := clampi(int(room.size.y * 0.045), 15, 20)
	var inside := Rect2(room.position + Vector2(pad, pad * 0.6), room.size - Vector2(pad * 2.0, pad * 1.2))
	_header = inside
	var back_size := clampi(title_size - 3, 12, 16)
	var back := Vector2(StartDraw.icon_text_width(self, _bar_words(true), back_size) + back_size * 1.6, roundf(back_size * 1.9))
	var title_height := roundf(title_size * 1.4)
	_bar = Rect2(Vector2(inside.end.x - back.x, inside.position.y + (title_height - back.y) / 2.0).round(), back)
	if page_control != null:
		page_control.position = inside.position
		page_control.size = inside.size
		if page_control.has_method("use_title_size"):
			page_control.call("use_title_size", title_size)


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	if not _card.has_area():
		return
	var edge := _card
	StartDraw.fill(self, edge, UNDER, ROUND)
	StartDraw.fill(self, edge, Color(hue, TINT), ROUND)
	if page != "":
		StartDraw.outline(self, edge, hue, 2.0, ROUND)
		_draw_back()
		return
	_draw_bar()
	StartDraw.outline(self, edge, hue, 2.0, ROUND)
	_draw_title()
	for item in card_rows:
		_draw_row(item, _rows[item], hue, _label_width)
	for i in _help_lines.size():
		var middle := _help_top + (i + 0.5) * _help_line(_help_size)
		StartDraw.icon_text(self, Vector2(_card.position.x + _rows_left_inset(), middle), _help_lines[i], _help_size, StartDraw.NOTE)
	if _shared.has_area():
		_draw_shared()


func _rows_left_inset() -> float:
	return _header.position.x - _card.position.x


func _title_size(head: float) -> int:
	return clampi(int(head * 0.6), 14, 24)


## The card's title: the player's number, and whether the game is paused. A title that does not fit is shorter.
func _draw_title() -> void:
	var at_size := _title_size(_header.size.y)
	var title := "PLAYER %d" % number
	var options: Array[String] = [title + "  ·  " + ("PAUSED" if paused else "NOT PAUSED"), title]
	for option in options:
		if StartDraw.text_width(self, option, at_size) <= _header.size.x - 8.0:
			title = option
			break
	StartDraw.text(self, Vector2(_header.position.x + 4.0, _header.get_center().y), title, at_size, hue)


## The Resume bar across the bottom of the card. A straight line splits it from the rows, and the card's round corners
## frame it. It is gold while the player is on it.
func _draw_bar() -> void:
	var on := focus == "resume"
	if on:
		StartDraw.fill(self, _bar, Color(StartDraw.GOLD, 0.12), ROUND, StartDraw.BOTTOM_CORNERS)
	StartDraw.bar_lines(self, _bar, StartDraw.GOLD if on else hue, false, 2.0 if on else 1.6)
	var words := _bar_words(on)
	var at_size := _bar_size(_bar.size.y)
	var width := StartDraw.icon_text_width(self, words, at_size)
	StartDraw.icon_text(self, _bar.get_center() - Vector2(width / 2.0, 0.0), words, at_size, StartDraw.GOLD if on else hue)


func _bar_size(height: float) -> int:
	return clampi(int(height * 0.48), 13, 22)


## The Back button of a page: its words in a box with round corners, with what to press. It is gold while the
## player's cursor is on it.
func _draw_back() -> void:
	var colour := StartDraw.GOLD if back_lit else hue
	if back_lit:
		StartDraw.fill(self, _bar, Color(StartDraw.GOLD, 0.12), 6.0)
	StartDraw.outline(self, _bar, colour, 2.0 if back_lit else 1.6, 6.0)
	var at_size := clampi(int(_bar.size.y / 1.9), 12, 16)
	var words := _bar_words(true)
	var width := StartDraw.icon_text_width(self, words, at_size)
	StartDraw.icon_text(self, _bar.get_center() - Vector2(width / 2.0, 0.0), words, at_size, colour)


## The words of the bar: what it does, and while the player is on it, what to press. A page's Back button always says
## what to press.
func _bar_words(on: bool) -> String:
	if page != "":
		return "BACK   " + ("Backspace" if keyboard else "{right}")
	var words: String = values.get("resume", "Resume").to_upper()
	return words + "   " + _choose_words() if on else words


## The press that chooses, for the player's device: Enter, or the icon of the controller's bottom face button.
func _choose_words() -> String:
	return "Enter" if keyboard else "{bottom}"


## A row: a setting's label and value, or what the row does. The row that the player is on is gold. A row that no one
## here can change is grey, with no arrows.
func _draw_row(item: String, rect: Rect2, colour: Color, label_width: float) -> void:
	var on := focus == item
	var lock := item in locked
	if on and not lock:
		StartDraw.fill(self, rect.grow_individual(0.0, -1.0, 0.0, -1.0), Color(StartDraw.GOLD, 0.1), 6.0)
	var shown := StartDraw.DIM if lock else (StartDraw.GOLD if on else colour)
	var middle := rect.get_center().y
	if not LABELS.has(item):
		var indent := _font * 1.2
		StartDraw.text(self, Vector2(rect.position.x + indent, middle), "›", _font, shown)
		StartDraw.icon_text(self, Vector2(rect.position.x + indent + _font * 0.8, middle), _action_words(item, on and not lock), _font - 1, shown)
		return
	StartDraw.text(self, Vector2(rect.position.x + 6.0, middle), LABELS[item], _font, shown)
	var at := _value_at(rect, label_width)
	var value := _fit(values.get(item, ""), _value_room(item, rect, at), not lock)
	StartDraw.choice(self, at, value, _font, shown, not lock)
	if on and not lock and item in goes:
		var after := at.x + StartDraw.choice_width(self, value, _font) + _font * 0.5
		StartDraw.icon_text(self, Vector2(after, middle), _choose_words(), _font - 1, shown)


## What a row that does something says: its words, and while the player is on it, what to press.
func _action_words(item: String, on: bool) -> String:
	var words: String = values.get(item, "")
	return words + "   " + _choose_words() if on else words


## Where a row's value starts: its left end and middle.
func _value_at(rect: Rect2, label_width: float) -> Vector2:
	return Vector2(rect.position.x + 6.0 + label_width + _font, rect.get_center().y)


## How wide a row's value and its arrows can be: to the row's end, less the room for what to press on a row of PICKS.
func _value_room(item: String, rect: Rect2, at: Vector2) -> float:
	return rect.end.x - 6.0 - at.x - _go_width(item, _font)


## The words, cut short with an ellipsis when they do not fit in a width with their arrows.
func _fit(words: String, width: float, arrows: bool) -> String:
	var extra := StartDraw.choice_width(self, "", _font) if arrows else 0.0
	if StartDraw.text_width(self, words, _font) + extra <= width:
		return words
	while words.length() > 1 and StartDraw.text_width(self, words + "…", _font) + extra > width:
		words = words.left(-1)
	return words + "…"


## The frame of the settings for everyone: a dark card with a border in the rainbow, its title, and its rows.
func _draw_shared() -> void:
	StartDraw.fill(self, _shared, UNDER, SHARED_ROUND)
	StartDraw.outline(self, _shared, StartDraw.RAINBOW, 1.6, SHARED_ROUND)
	var title_middle := _shared.position.y + _shared_title_height({"font": _font}) * 0.5
	StartDraw.text(self, Vector2(_shared.position.x + _rows_left_inset() + 6.0, title_middle), SHARED_TITLE, _font, StartDraw.RAINBOW)
	for item in shared_rows:
		_draw_row(item, _rows[item], StartDraw.RAINBOW, _shared_label_width)


# --- The cursor ---------------------------------------------------------------------------------------------------


## What a cursor can point at, for MenuCursor, in the canvas's coordinates: each row, the two arrows of each value, and
## the Resume bar. A row that no one here can change has none. A page has only its Back button here: the page gives
## the rest.
func targets() -> Array:
	var out: Array = []
	if not _card.has_area():
		return out
	var to_canvas := get_global_transform()
	if page != "":
		out.append(MenuCursor.target("back", to_canvas * _bar))
		return out
	for item in card_rows + shared_rows:
		if item in locked:
			continue
		var rect: Rect2 = _rows[item]
		if LABELS.has(item):
			var at := _value_at(rect, _label_width if item in card_rows else _shared_label_width)
			var value := _fit(values.get(item, ""), _value_room(item, rect, at), true)
			var arrows := StartDraw.arrow_rects(at, StartDraw.choice_width(self, value, _font), _font, rect.size.y)
			out.append(MenuCursor.target(item, to_canvas * arrows[0], -1))
			out.append(MenuCursor.target(item, to_canvas * arrows[1], 1))
		out.append(MenuCursor.target(item, to_canvas * rect))
	out.append(MenuCursor.target("resume", to_canvas * _bar))
	return out
