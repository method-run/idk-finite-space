class_name StartDraw
extends RefCounted
## The look of the start screen, and how its parts are drawn: outlines with round corners, choices with arrows, and
## buttons. Each function draws on the CanvasItem that it is given, inside that item's _draw().
##
## The colours say what is whose. A player's card, and every word in it, is in the player's colour. What every player
## shares, outside the cards, is in RAINBOW, the marker colour: the item's material turns it into the rainbow that
## slides across the screen, as on the controller picture. See pad_rainbow.gdshader. What a player is on is GOLD.

const RAINBOW := Color(1.0, 0.0, 1.0)
## The same, faint, for the parts of a card that are coming soon.
const FAINT_RAINBOW := Color(1.0, 0.0, 1.0, 0.35)
## The cut-out colour, on the board only: what the board draws in it shows the screen behind the board, as the word
## Start does in its button. See start_board.gdshader.
const CUT_OUT := Color(0.0, 1.0, 0.0)
const GOLD := Color(1.0, 0.82, 0.3)
## Values that a player can change, when they are not on them.
const VALUE := Color(0.92, 0.94, 1.0)
## Notes and hints.
const NOTE := Color(0.65, 0.68, 0.75)
## What no one can use yet: a disabled Start, and the parts that are coming soon.
const DIM := Color(0.42, 0.44, 0.5)
const BACKGROUND := Color(0.01, 0.01, 0.03)
## How round the corners of cards and buttons are, in pixels.
const ROUND := 8.0
## Which corners of a rect are round, clockwise from the top left. A bar across the bottom of a card has round corners
## only at the bottom, where the card's own corners are. The halves of a bar that is split in two have one each.
const ALL_CORNERS: Array[bool] = [true, true, true, true]
const BOTTOM_CORNERS: Array[bool] = [false, false, true, true]
const BOTTOM_LEFT_CORNER: Array[bool] = [false, false, false, true]
const BOTTOM_RIGHT_CORNER: Array[bool] = [false, false, true, false]
## The arrows that say left and right change a choice: how wide each is, and the gap to the value, in font sizes.
const ARROW := 0.42
const ARROW_GAP := 0.45


## The material that turns RAINBOW into the sliding rainbow.
static func shimmer() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pad_rainbow.gdshader")
	return material


## The material of the board: the sliding rainbow, and the cut-out colour.
static func board_look() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/start_board.gdshader")
	return material


## The points around a rect with round corners, clockwise from the top left, closed. corners says which corners are
## round. The others are square.
static func rounded_rect(rect: Rect2, radius: float, corners: Array[bool] = ALL_CORNERS) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var out := PackedVector2Array()
	var places := [
		[rect.position, Vector2(r, r), PI], [Vector2(rect.end.x, rect.position.y), Vector2(-r, r), PI * 1.5],
		[rect.end, Vector2(-r, -r), 0.0], [Vector2(rect.position.x, rect.end.y), Vector2(r, -r), PI * 0.5],
	]
	for i in places.size():
		var corner: Vector2 = places[i][0]
		if not corners[i]:
			out.append(corner)
			continue
		for step in 7:
			var angle: float = places[i][2] + step * PI / 12.0
			out.append(corner + places[i][1] + Vector2(cos(angle), sin(angle)) * r)
	out.append(out[0])
	return out


static func outline(item: CanvasItem, rect: Rect2, colour: Color, width := 1.6, radius := ROUND, corners: Array[bool] = ALL_CORNERS) -> void:
	item.draw_polyline(rounded_rect(rect, radius, corners), colour, width, true)


static func fill(item: CanvasItem, rect: Rect2, colour: Color, radius := ROUND, corners: Array[bool] = ALL_CORNERS) -> void:
	var points := rounded_rect(rect, radius, corners)
	points.remove_at(points.size() - 1)
	item.draw_colored_polygon(points, colour)


## The two halves of a bar that is split in two, left and right, with the round corner of each: see bar_lines().
static func halves(bar: Rect2) -> Array:
	var half := Vector2(bar.size.x / 2.0, bar.size.y)
	return [[Rect2(bar.position, half), BOTTOM_LEFT_CORNER], [Rect2(bar.position + Vector2(half.x, 0.0), half), BOTTOM_RIGHT_CORNER]]


## The lines of a bar along the bottom of a card: one straight line along its top splits it from the card above, and
## for a bar that is split in two, one line splits its halves. The card's round corners frame the bar.
static func bar_lines(item: CanvasItem, bar: Rect2, colour: Color, split := false, width := 1.6) -> void:
	item.draw_line(bar.position, Vector2(bar.end.x, bar.position.y), colour, width, true)
	if split:
		item.draw_line(Vector2(bar.get_center().x, bar.position.y), Vector2(bar.get_center().x, bar.end.y), colour, width, true)


static func text_width(item: CanvasItem, text: String, size: int) -> float:
	return font(item).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func font(item: CanvasItem) -> Font:
	return item.get_theme_default_font() if item is Control else ThemeDB.fallback_font


## Draws text with its left end at x and its middle at y.
static func text(item: CanvasItem, at: Vector2, words: String, size: int, colour: Color) -> void:
	var f := font(item)
	var middle := (f.get_ascent(size) - f.get_descent(size)) / 2.0
	item.draw_string(f, Vector2(at.x, at.y + middle), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## Draws words with icons of a controller's buttons in them, such as "{bottom} twice", with their left end at x and
## their middle at y. Each name in braces shows as its icon: see IconText. Returns their width.
static func icon_text(item: CanvasItem, at: Vector2, words: String, size: int, colour: Color) -> float:
	var x := at.x
	for part in IconText.parts(words):
		if IconText.is_icon(part):
			var input := part.substr(1, part.length() - 2)
			var height := size + 4.0
			var width := height * PadDiagram.icon_width(input)
			PadDiagram.draw_icon_on(item.get_canvas_item(), input, Vector2(x + width / 2.0, at.y), height, colour, font(item))
			x += width
		else:
			text(item, Vector2(x, at.y), part, size, colour)
			x += text_width(item, part, size)
	return x - at.x


## How wide words with icons are: see icon_text().
static func icon_text_width(item: CanvasItem, words: String, size: int) -> float:
	var width := 0.0
	for part in IconText.parts(words):
		if IconText.is_icon(part):
			width += (size + 4.0) * PadDiagram.icon_width(part.substr(1, part.length() - 2))
		else:
			width += text_width(item, part, size)
	return width


## Parts of a help, such as "Up and down: next.", joined into as few lines as fit a width at a size, with gap between
## two parts on a line. A part that is too long has a line of its own. With no width yet, they are all on one line.
static func lines_that_fit(item: CanvasItem, parts: Array[String], width: float, size: int, gap := "   ") -> String:
	var lines: Array[String] = []
	for part in parts:
		var longer := part if lines.is_empty() else lines[-1] + gap + part
		if lines.is_empty():
			lines.append(part)
		elif width <= 0.0 or icon_text_width(item, longer, size) <= width:
			lines[-1] = longer
		else:
			lines.append(part)
	return "\n".join(lines)


## Draws text with its middle at a point.
static func centred(item: CanvasItem, at: Vector2, words: String, size: int, colour: Color) -> void:
	text(item, Vector2(at.x - text_width(item, words, size) / 2.0, at.y), words, size, colour)


## Draws text with its right end at x and its middle at y.
static func right(item: CanvasItem, at: Vector2, words: String, size: int, colour: Color) -> void:
	text(item, Vector2(at.x - text_width(item, words, size), at.y), words, size, colour)


## How wide a choice is: the value between its two arrows.
static func choice_width(item: CanvasItem, value: String, size: int) -> float:
	return text_width(item, value, size) + 2.0 * (ARROW + ARROW_GAP) * size


## Draws a value between two small arrows, which say that left and right change it, with its left end at x and its
## middle at y. With arrows false, the value stands alone, as on a card that no one here can change. Returns its width.
static func choice(item: CanvasItem, at: Vector2, value: String, size: int, colour: Color, arrows := true) -> float:
	if not arrows:
		text(item, at, value, size, colour)
		return text_width(item, value, size)
	var reach := ARROW * size
	var gap := ARROW_GAP * size
	arrow(item, Vector2(at.x + reach / 2.0, at.y), -1.0, reach, colour)
	text(item, Vector2(at.x + reach + gap, at.y), value, size, colour)
	var after := at.x + reach + gap + text_width(item, value, size) + gap
	arrow(item, Vector2(after + reach / 2.0, at.y), 1.0, reach, colour)
	return after + reach - at.x


## Where a cursor steps a choice that is drawn at a point with a width: [the left arrow's rect, the right arrow's
## rect], each height tall. Each takes its arrow, half the gap to the value, and a whole gap outside, so that a cursor
## finds it easily. See MenuCursor.
static func arrow_rects(at: Vector2, width: float, size: int, height: float) -> Array[Rect2]:
	var reach := ARROW * size
	var gap := ARROW_GAP * size
	var zone := reach + gap * 1.5
	var top := at.y - height / 2.0
	var out: Array[Rect2] = [Rect2(at.x - gap, top, zone, height), Rect2(at.x + width - reach - gap / 2.0, top, zone, height)]
	return out


## A small filled triangle that points left (way -1) or right (way 1), as wide as reach.
static func arrow(item: CanvasItem, centre: Vector2, way: float, reach: float, colour: Color) -> void:
	var half := reach / 2.0
	var points := PackedVector2Array([
		centre + Vector2(half * way, 0.0), centre + Vector2(-half * way, -half * 1.15), centre + Vector2(-half * way, half * 1.15)])
	item.draw_colored_polygon(points, colour)


## A button: its name in a box with round corners. Returns nothing: the rect is the button.
static func button(item: CanvasItem, rect: Rect2, name: String, size: int, colour: Color, width := 1.6) -> void:
	outline(item, rect, colour, width)
	centred(item, rect.get_center(), name, size, colour)


## A small screen, as the mark of a player on another machine.
static func machine_mark(item: CanvasItem, at: Vector2, size: float, colour: Color) -> void:
	var screen := Rect2(at - Vector2(size * 0.6, size * 0.5), Vector2(size * 1.2, size * 0.8))
	outline(item, screen, colour, 1.4, size * 0.12)
	item.draw_line(Vector2(at.x, screen.end.y), Vector2(at.x, screen.end.y + size * 0.2), colour, 1.4, true)
	item.draw_line(Vector2(at.x - size * 0.3, screen.end.y + size * 0.22), Vector2(at.x + size * 0.3, screen.end.y + size * 0.22), colour, 1.4, true)
