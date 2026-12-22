class_name StartDraw
extends RefCounted
## The look of the start screen, and how its parts are drawn: outlines with round corners, choices with arrows, and
## buttons. Each function draws on the CanvasItem that it is given, inside that item's _draw().
##
## Lines and words that have no colour of their own are drawn in RAINBOW, the marker colour. The item's material,
## shimmer(), turns them into the rainbow that slides across the screen, as on the controller picture: see
## pad_rainbow.gdshader. What a player is on is GOLD.

const RAINBOW := Color(1.0, 0.0, 1.0)
## The same, faint, for the parts of a card that are coming soon.
const FAINT_RAINBOW := Color(1.0, 0.0, 1.0, 0.35)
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
## The arrows that say left and right change a choice: how wide each is, and the gap to the value, in font sizes.
const ARROW := 0.42
const ARROW_GAP := 0.45


## The material that turns RAINBOW into the sliding rainbow.
static func shimmer() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/pad_rainbow.gdshader")
	return material


## The points around a rect with round corners, clockwise from the top left, closed.
static func rounded_rect(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var out := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(r, r), PI], [Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5],
		[rect.end - Vector2(r, r), 0.0], [Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5],
	]
	for corner: Array in corners:
		for step in 7:
			var angle: float = corner[1] + step * PI / 12.0
			out.append(corner[0] + Vector2(cos(angle), sin(angle)) * r)
	out.append(out[0])
	return out


static func outline(item: CanvasItem, rect: Rect2, colour: Color, width := 1.6, radius := ROUND) -> void:
	item.draw_polyline(rounded_rect(rect, radius), colour, width, true)


static func fill(item: CanvasItem, rect: Rect2, colour: Color, radius := ROUND) -> void:
	var points := rounded_rect(rect, radius)
	points.remove_at(points.size() - 1)
	item.draw_colored_polygon(points, colour)


static func text_width(item: CanvasItem, text: String, size: int) -> float:
	return font(item).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func font(item: CanvasItem) -> Font:
	return item.get_theme_default_font() if item is Control else ThemeDB.fallback_font


## Draws text with its left end at x and its middle at y.
static func text(item: CanvasItem, at: Vector2, words: String, size: int, colour: Color) -> void:
	var f := font(item)
	var middle := (f.get_ascent(size) - f.get_descent(size)) / 2.0
	item.draw_string(f, Vector2(at.x, at.y + middle), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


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
