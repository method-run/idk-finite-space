class_name CreditsPage
extends Control
## The Credits & licences page of the start screen: who made the game, its licences, and Godot's licence notice, in a
## page that scrolls, with Back under it. Any player scrolls it with up and down. A, B, Esc, or Start closes it.
##
## A player's cursor points at Back, and A, Start, or a click there closes the page. Over the text, they do nothing,
## and the cursor scrolls the text at its top and bottom edges. See MenuCursor.

## How far one press scrolls, in pixels.
const SCROLL := 120

var _scroll := ScrollContainer.new()
var _text := Label.new()
var _back := Rect2()


func _init() -> void:
	material = StartDraw.shimmer()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scroll)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 14)
	_text.add_theme_color_override("font_color", StartDraw.VALUE)
	_scroll.add_child(_text)
	resized.connect(_arrange)


## Opens the page at its top.
func open(words: String) -> void:
	_text.text = words
	visible = true
	_arrange()
	_scroll.scroll_vertical = 0


## Handles one input of any player. Returns true when the page closes.
func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("menu_up"):
		_scroll.scroll_vertical -= SCROLL
	elif event.is_action_pressed("menu_down"):
		_scroll.scroll_vertical += SCROLL
	elif event.is_action_pressed("menu_back") or event.is_action_pressed("menu") or event.is_action_pressed("menu_accept"):
		visible = false
		return true
	return false


func close() -> void:
	visible = false


## What a cursor can point at, for MenuCursor, in the canvas's coordinates: Back.
func targets() -> Array:
	return [MenuCursor.target("back", get_global_transform() * _back)]


## The text, which a cursor scrolls at its top and bottom edges.
func scroller() -> ScrollContainer:
	return _scroll


func _arrange() -> void:
	var frame := Rect2(Vector2(StartLayout.MARGIN, StartLayout.MARGIN), size - Vector2.ONE * StartLayout.MARGIN * 2.0)
	_back = Rect2(frame.get_center().x - 90.0, frame.end.y - 58.0, 180.0, 40.0)
	_scroll.position = frame.position + Vector2(24.0, 64.0)
	_scroll.size = Vector2(frame.size.x - 48.0, _back.position.y - 16.0 - _scroll.position.y)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), StartDraw.BACKGROUND)
	var frame := Rect2(Vector2(StartLayout.MARGIN, StartLayout.MARGIN), size - Vector2.ONE * StartLayout.MARGIN * 2.0)
	StartDraw.outline(self, frame, StartDraw.RAINBOW, 1.6, 12.0)
	StartDraw.text(self, frame.position + Vector2(24.0, 34.0), "Credits & licences", 24, StartDraw.RAINBOW)
	StartDraw.right(self, frame.position + Vector2(frame.size.x - 24.0, 34.0), "Up and down scroll", 14, StartDraw.NOTE)
	StartDraw.fill(self, _back, Color(StartDraw.GOLD, 0.12))
	StartDraw.button(self, _back, "Back", 18, StartDraw.GOLD, 2.2)
