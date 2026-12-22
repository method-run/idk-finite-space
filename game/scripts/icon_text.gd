class_name IconText
extends RichTextLabel
## Words with pictures of a controller's buttons in them, such as "{bottom} chooses". A name in braces is an input of
## PadLayout.INPUTS, or "back_button" or "start_button" for Back and Start. It shows as the input's icon from the
## controller diagram: a triangle in a circle that points to the button's place. The words never name a button by its
## letter, since the letters differ from controller to controller. See PadDiagram.draw_icon_on().
##
## The theme's "default_color" and "normal_font_size" set the colour and size of the words, and of the icons.


## One icon, as a picture in a line of words. It draws itself with the controller diagram's lines.
class Icon:
	extends Texture2D

	var input := ""
	var height := 16
	var colour := Color.WHITE
	var font: Font

	func _get_width() -> int:
		return ceili(height * PadDiagram.icon_width(input))

	func _get_height() -> int:
		return height

	func _draw(to_canvas_item: RID, pos: Vector2, modulate: Color, _transpose: bool) -> void:
		_draw_rect(to_canvas_item, Rect2(pos, get_size()), false, modulate, false)

	func _draw_rect(to_canvas_item: RID, rect: Rect2, _tile: bool, modulate: Color, _transpose: bool) -> void:
		PadDiagram.draw_icon_on(to_canvas_item, input, rect.get_center(), rect.size.y, colour * modulate, font)

	func _draw_rect_region(to_canvas_item: RID, rect: Rect2, _src_rect: Rect2, modulate: Color, _transpose: bool, _clip_uv: bool) -> void:
		_draw_rect(to_canvas_item, rect, false, modulate, false)


## The words that show, with each icon as its name in braces.
var words := ""
## True when each line stays one line, and the label's right edge cuts a long line. So the label never asks for more
## width than its box gives, also while the box has no width yet. Its height fits its lines.
var clip := false:
	set(value):
		clip = value
		fit_content = not value
		clip_contents = value
var _built := false


func _init() -> void:
	fit_content = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows words, with each name in braces as its icon.
func show_words(new_words: String) -> void:
	if new_words == words and _built:
		return
	words = new_words
	_built = true
	clear()
	var font_size := get_theme_font_size("normal_font_size")
	var colour := get_theme_color("default_color")
	for part in parts(words):
		if is_icon(part):
			var icon := Icon.new()
			icon.input = part.substr(1, part.length() - 2)
			icon.height = font_size + 4
			icon.colour = colour
			icon.font = get_theme_default_font()
			add_image(icon, 0, 0, Color.WHITE, INLINE_ALIGNMENT_CENTER)
		else:
			add_text(part)
	if clip:
		custom_minimum_size.y = (words.count("\n") + 1) * (font_size + 7)


## The parts of words, in order: runs of words, and names in braces.
static func parts(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var from := 0
	while from < text.length():
		var open := text.find("{", from)
		var close := text.find("}", open) if open >= 0 else -1
		if open < 0 or close < 0:
			out.append(text.substr(from))
			break
		if open > from:
			out.append(text.substr(from, open - from))
		out.append(text.substr(open, close - open + 1))
		from = close + 1
	return out


## True when a part of words is an icon's name in braces.
static func is_icon(part: String) -> bool:
	return part.length() > 2 and part.begins_with("{") and part.ends_with("}")
