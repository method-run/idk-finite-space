class_name KeyDiagram
extends Control
## A picture of a keyboard player's keys, drawn as the picture of the controller is (PadDiagram), but with no picture
## of a keyboard. The labels stand in columns, in sections, and each section has its header in a box. Each label names a
## group of actions, such as Strafe left / right. Under the name, each key of each action is in a small box, as a key
## cap: "/" stands between the two actions of a pair, and "," between two keys of one action. A mouse button is a small
## mouse with that button filled, and an arrow key shows its arrow.
##
## The mouse and the wheel have a section of their own. Each way of them names the action pair that it drives, between
## two small arrows, as a value on the start screen does. The last section names the fixed keys, which no player can
## change. Restore defaults is under the columns.
##
## Everything is drawn in outline, in the rainbow that slides across the screen, as on the controller picture. The
## action that the player is on is gold, and so is the name of its label. While the player chooses a new key, its key
## caps pulse. The actions that changed in a swap flash.
##
## The words are as big as fits. Each column is as wide as its longest name, and the sections go in as many columns as
## keep the words biggest. No size depends on the keys that the player has: a key with a long name shrinks only its own
## row of key caps.

## The sections of labels, in order. Each label is a group of PadLayout.GROUPS, or a way of the mouse or the wheel, one
## of KeyLayout.AXES. The player goes through the labels in this order, and through the actions of a group in order.
const SECTIONS := [
	{"name": "Movement", "groups": ["move", "strafe_x", "strafe_y", "afterburner"]},
	{"name": "Look", "groups": ["look_x", "look_y", "roll"]},
	{"name": "Actions", "groups": ["fire", "lock", "hue"]},
	{"name": "View", "groups": ["view"]},
	{"name": "Mouse and wheel", "groups": ["mouse_x", "mouse_y", "wheel_y", "wheel_x"]},
	{"name": "Fixed keys", "groups": ["fixed_menu", "fixed_layout", "fixed_level"]},
]
## The keys that no player can change, each as [its name, its key]. See KeyLayout.FIXED. A player cannot go to them.
const FIXED_KEYS := {"fixed_menu": ["Menu", KEY_ESCAPE], "fixed_layout": ["Next layout", KEY_F1], "fixed_level": ["Next level", KEY_F2]}
## The place under the columns that puts the default keys back. The player comes to it last.
const RESTORE := "restore"
const RAINBOW := PadDiagram.RAINBOW
const GOLD := PadDiagram.GOLD
const NAMES := PadDiagram.NAMES
const NOT_SET := PadDiagram.NOT_SET
## The largest and the smallest size of the names, in pixels.
const MOST := 18
const LEAST := 8
## The least room between two columns, and between the columns and the edge, for each pixel of the name size.
const COLUMN_GAP := 1.4
## The value that sets the width of a label of the mouse or the wheel: the longest name of a pair.
const SIZING_VALUE := "Colour left / right"
## The arrow keys, and the way that each points.
const ARROW_KEYS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}

## The layout that the picture shows.
var keys := KeyLayout.new():
	set(value):
		keys = value
		queue_redraw()
## The place that is lit: an action, one of KeyLayout.AXES, RESTORE, or "" for none.
var lit := ""
## True while the player chooses a new key for the lit action. Its key caps pulse.
var picking := false
## Actions that flash, because they changed in a swap.
var flashing: Array[String] = []
## Goes from 0 to 1 and back, for the pulse and the flashing. The owner moves it on.
var pulse := 0.0
## Where everything goes, for the size that it was worked out for. See _arranged().
var _arrangement := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	material = StartDraw.shimmer()


## Every place, in the order that the player goes through them: the actions of each group and each way of the mouse and
## wheel, section by section, then Restore defaults.
static func places() -> Array[String]:
	var out: Array[String] = []
	for section: Dictionary in SECTIONS:
		for group: String in section["groups"]:
			out.append_array(places_of(group))
	out.append(RESTORE)
	return out


## The places on a label: the actions of a group, or one way of the mouse or wheel. A fixed key has none.
static func places_of(group: String) -> Array[String]:
	var out: Array[String] = []
	if is_axis(group):
		out.append(group)
	elif not is_fixed(group):
		out.assign(PadLayout.GROUPS[group]["actions"])
	return out


## True for a label of the mouse or the wheel.
static func is_axis(group: String) -> bool:
	return group in KeyLayout.AXES


## True for a label of a fixed key.
static func is_fixed(group: String) -> bool:
	return FIXED_KEYS.has(group)


## The name on a label.
static func name_of(group: String) -> String:
	if is_fixed(group):
		return FIXED_KEYS[group][0]
	return KeyLayout.AXIS_NAMES[group] if is_axis(group) else PadLayout.GROUPS[group]["name"]


## The size of the key caps and values, for a size of the names.
static func small_of(big: int) -> int:
	return maxi(big - 3, 7)


## How tall a key cap is, for the size of its words.
static func cap_height(small: int) -> float:
	return small + 6.0


static func _label_height(big: int) -> float:
	return big + 4.0 + cap_height(small_of(big))


static func _header_height(big: int) -> float:
	return big + 10.0


## How tall a column of sections is, with the gaps after its labels.
static func _column_height(column: Array, big: int) -> float:
	var height := 0.0
	for s: int in column:
		if height > 0.0:
			height += PadDiagram.SECTION_GAP * big
		height += _header_height(big) + PadDiagram.LABEL_GAP * big
		for group: String in SECTIONS[s]["groups"]:
			height += _label_height(big) + PadDiagram.LABEL_GAP * big
	return height


## How tall Restore defaults is, under the columns, with the gap over it.
static func _below_height(big: int) -> float:
	return PadDiagram.SECTION_GAP * big + _header_height(big)


func _font() -> Font:
	return get_theme_default_font()


func _width_of(words: String, font_size: int) -> float:
	return _font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## The name on a key cap: its key's name, or Esc for Escape, to keep the cap short.
static func cap_name(input: int) -> String:
	return "Esc" if input == KEY_ESCAPE else KeyLayout.input_name(input)


## True for the left, right, or middle mouse button, which show as a small mouse.
static func is_mouse_icon(input: int) -> bool:
	return input < 0 and -input >= MOUSE_BUTTON_LEFT and -input <= MOUSE_BUTTON_MIDDLE


## How wide a key cap is, for the size of its words. name is the name on the cap, when it is cut short.
func cap_width(input: int, small: int, name := "") -> float:
	var height := cap_height(small)
	if is_mouse_icon(input):
		return height * 0.8
	if ARROW_KEYS.has(input):
		return height
	return maxf(_width_of(name if name != "" else cap_name(input), small) + small * 0.9, height)


## How wide a column is: its widest header, name, row of key caps, or value. The row of key caps that sets the width
## is a pair of long keys, Shift / Space. A longer row shrinks to fit: see cap_row().
func _column_width(column: Array, big: int) -> float:
	var small := small_of(big)
	var sizing_row := cap_width(KEY_SHIFT, small) + _width_of(" / ", small) + cap_width(KEY_SPACE, small)
	var widest := 0.0
	for s: int in column:
		var section: Dictionary = SECTIONS[s]
		widest = maxf(widest, _width_of(section["name"], big) + 12.0)
		for group: String in section["groups"]:
			widest = maxf(widest, _width_of(name_of(group), big))
			widest = maxf(widest, StartDraw.choice_width(self, SIZING_VALUE, small) if is_axis(group) else sizing_row)
	return ceilf(widest)


## Where everything goes, worked out again when the size changes.
func _arranged() -> Dictionary:
	if _arrangement.get("size", Vector2(-1.0, -1.0)) != size:
		_arrangement = _arrange()
		_arrangement["size"] = size
	return _arrangement


## Finds the number of columns and the size of the names that make the words biggest, and places everything.
func _arrange() -> Dictionary:
	var best_split: Array = []
	var best_big := 0
	for count in range(2, SECTIONS.size() + 1):
		var split := _split(count)
		for big in range(MOST, LEAST - 1, -1):
			if _fits(split, big):
				# More columns win only with bigger words, so the picture stays together when it can.
				if big > best_big:
					best_big = big
					best_split = split
				break
	if best_split.is_empty():
		best_big = LEAST
		best_split = _split(SECTIONS.size())
	return _place(best_split, best_big)


## The sections in count columns, each a run of sections in order, so that the tallest column is as short as it can be.
static func _split(count: int) -> Array:
	var best: Array = []
	var shortest := INF
	for cuts: Array in _cuts(SECTIONS.size(), count):
		var columns: Array = []
		var from := 0
		for cut: int in cuts + [SECTIONS.size()]:
			columns.append(range(from, cut))
			from = cut
		var tallest := 0.0
		for column: Array in columns:
			tallest = maxf(tallest, _column_height(column, 14))
		if tallest < shortest:
			shortest = tallest
			best = columns
	return best


## Every way to cut a run of n things into count runs, each as the places where the runs after the first start.
static func _cuts(n: int, count: int, from := 1) -> Array:
	if count <= 1:
		return [[]]
	var out: Array = []
	for cut in range(from, n - count + 2):
		for rest: Array in _cuts(n, count - 1, cut + 1):
			out.append([cut] + rest)
	return out


## True when the columns and Restore defaults fit the picture at a size of the names.
func _fits(split: Array, big: int) -> bool:
	var width := COLUMN_GAP * big * (split.size() + 1)
	var tallest := 0.0
	for column: Array in split:
		width += _column_width(column, big)
		tallest = maxf(tallest, _column_height(column, big))
	return width <= size.x and tallest + _below_height(big) <= size.y


## Places the headers and the labels of each column, and Restore defaults under them. The columns are in the middle of
## the picture, with the room that is left between them, but not so much that they drift apart.
func _place(split: Array, big: int) -> Dictionary:
	var widths: Array[float] = []
	var total := 0.0
	var tallest := 0.0
	for column: Array in split:
		widths.append(_column_width(column, big))
		total += widths[-1]
		tallest = maxf(tallest, _column_height(column, big))
	var gap := clampf((size.x - total) / (split.size() + 1), COLUMN_GAP * big, big * 4.0)
	var x := (size.x - total - gap * (split.size() - 1)) / 2.0
	var top := maxf((size.y - tallest - _below_height(big)) / 2.0, 0.0)
	var entries: Array[Dictionary] = []
	for c in split.size():
		var y := top
		for s: int in split[c]:
			var section: Dictionary = SECTIONS[s]
			if y > top:
				y += PadDiagram.SECTION_GAP * big
			entries.append({"header": section["name"], "rect": Rect2(x, y, widths[c], _header_height(big))})
			y += _header_height(big) + PadDiagram.LABEL_GAP * big
			for group: String in section["groups"]:
				entries.append({"group": group, "rect": Rect2(x, y, widths[c], _label_height(big))})
				y += _label_height(big) + PadDiagram.LABEL_GAP * big
		x += widths[c] + gap
	return {"big": big, "entries": entries, "below": top + tallest + PadDiagram.SECTION_GAP * big}


## Where the labels go: a list of {group, rect}, in the order of the places.
func labels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _arranged()["entries"]:
		if entry.has("group"):
			out.append(entry)
	return out


## Where the section headers go: a list of {header, rect}.
func headers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _arranged()["entries"]:
		if entry.has("header"):
			out.append(entry)
	return out


## The size of the names, now.
func name_size() -> int:
	return _arranged()["big"]


## Where Restore defaults goes: in the middle, under the columns.
func restore_rect() -> Rect2:
	var big := name_size()
	var width := _width_of("Restore defaults", big) + 12.0
	var top: float = _arranged()["below"]
	return Rect2(size.x / 2.0 - width / 2.0, minf(top, size.y - _header_height(big)), width, _header_height(big))


## The parts of a label's row of key caps, left to right, each placed: {action, rect, size}, with input and name for a
## key cap, or text for "/", ",", or "Not set". The row shrinks to fit the label, when a key has a long name. When it
## is still too wide at the smallest size, the longest names are cut short.
func cap_row(group: String, rect: Rect2) -> Array:
	var big := name_size()
	var parts := _cap_parts(group)
	var small := small_of(big)
	while small > 6 and _row_width(parts, small) > rect.size.x:
		small -= 1
	_cut_names(parts, small, rect.size.x)
	var x := rect.position.x
	var top := rect.position.y + big + 4.0
	var out: Array = []
	for part: Dictionary in parts:
		var width := _part_width(part, small)
		var placed := part.duplicate()
		placed["rect"] = Rect2(x, top, width, cap_height(small))
		placed["size"] = small
		out.append(placed)
		x += width
	return out


## The parts of a group's row of key caps, in action order: each {action, input} or {action, text}. A fixed key's part
## has no action. A way of the mouse or wheel has no key caps: it has a value instead.
func _cap_parts(group: String) -> Array:
	var out: Array = []
	if is_axis(group):
		return out
	if is_fixed(group):
		out.append({"action": "", "input": FIXED_KEYS[group][1]})
		return out
	var actions: Array = PadLayout.GROUPS[group]["actions"]
	for i in actions.size():
		var action: String = actions[i]
		if i > 0:
			out.append({"action": "", "text": " / "})
		var inputs: Array = keys.keys.get(action, [])
		if inputs.is_empty():
			out.append({"action": action, "text": "Not set"})
		for j in inputs.size():
			if j > 0:
				out.append({"action": "", "text": ", "})
			out.append({"action": action, "input": inputs[j], "name": cap_name(inputs[j])})
	return out


## Cuts the longest names of the key caps short, a letter at a time, with an ellipsis, until the row fits a width.
func _cut_names(parts: Array, small: int, width: float) -> void:
	while _row_width(parts, small) > width:
		var longest := {}
		for part: Dictionary in parts:
			var cuttable: bool = part.has("name") and not is_mouse_icon(part["input"]) and not ARROW_KEYS.has(part["input"])
			if cuttable and part["name"].length() > 2 and (longest.is_empty() or part["name"].length() > longest["name"].length()):
				longest = part
		if longest.is_empty():
			return
		var name: String = longest["name"].trim_suffix("…")
		longest["name"] = name.left(-1) + "…"


func _part_width(part: Dictionary, small: int) -> float:
	if part.has("text"):
		return _width_of(part["text"], small)
	return cap_width(part["input"], small, part.get("name", "")) + 2.0


func _row_width(parts: Array, small: int) -> float:
	var width := 0.0
	for part: Dictionary in parts:
		width += _part_width(part, small)
	return width


## What a way of the mouse or wheel drives: the name of its pair, or Nothing.
func axis_value(axis: String) -> String:
	var group: String = keys.axes.get(axis, "")
	return PadLayout.GROUPS[group]["name"] if group != "" else "Nothing"


## Where the value of a way of the mouse or wheel starts: its left end and middle.
func _axis_at(rect: Rect2) -> Vector2:
	var big := name_size()
	return Vector2(rect.position.x, rect.position.y + big + 4.0 + cap_height(small_of(big)) / 2.0)


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var big := name_size()
	for entry: Dictionary in _arranged()["entries"]:
		if entry.has("header"):
			_draw_header(entry["header"], entry["rect"], big)
			continue
		var group: String = entry["group"]
		var rect: Rect2 = entry["rect"]
		draw_string(_font(), rect.position + Vector2(0.0, big), name_of(group), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, big, _label_colour(group))
		if is_axis(group):
			StartDraw.choice(self, _axis_at(rect), axis_value(group), small_of(big), _label_colour(group))
		else:
			_draw_caps(group, rect)
	var restore := restore_rect()
	var colour := GOLD if lit == RESTORE else RAINBOW
	StartDraw.outline(self, restore, colour, 1.6, 3.0)
	_centred(restore.get_center(), "Restore defaults", big, colour)


## A section's header: its name in a box, as on the controller picture.
func _draw_header(words: String, rect: Rect2, big: int) -> void:
	var box := Rect2(rect.position + Vector2(0.0, 1.0), Vector2(_width_of(words, big) + 12.0, rect.size.y - 2.0))
	StartDraw.outline(self, box, RAINBOW, 1.6, 3.0)
	draw_string(_font(), box.position + Vector2(6.0, (box.size.y + big * 0.7) / 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, RAINBOW)


## A label's row of key caps.
func _draw_caps(group: String, rect: Rect2) -> void:
	for part: Dictionary in cap_row(group, rect):
		var box: Rect2 = part["rect"]
		var small: int = part["size"]
		var action: String = part["action"]
		if part.has("input"):
			_draw_cap(part["input"], part.get("name", ""), box.grow_individual(-1.0, 0.0, -1.0, 0.0), small, _action_colour(action))
		elif action == "":
			_text(Vector2(box.position.x, box.get_center().y), part["text"], small, NAMES)
		else:
			_text(Vector2(box.position.x, box.get_center().y), part["text"], small, GOLD if action == lit else NOT_SET)


## One key cap: a box with the key's name, an arrow key's arrow, or a small mouse with its button filled. name is the
## name on the cap, when it is cut short.
func _draw_cap(input: int, name: String, box: Rect2, small: int, colour: Color) -> void:
	if is_mouse_icon(input):
		_draw_mouse(-input, box, colour)
		return
	StartDraw.outline(self, box, colour, 1.3, small * 0.3)
	if ARROW_KEYS.has(input):
		draw_colored_polygon(_triangle(box.get_center(), ARROW_KEYS[input], box.size.y * 0.24), colour)
	else:
		_centred(box.get_center(), name if name != "" else cap_name(input), small, colour)


## A small mouse, as tall as the box: a round body split into two buttons at the top, with one of them filled. The
## middle button is the wheel, between the two.
func _draw_mouse(button: int, box: Rect2, colour: Color) -> void:
	var height := box.size.y
	var body := Rect2(box.get_center() - Vector2(height * 0.33, height * 0.5), Vector2(height * 0.66, height))
	StartDraw.outline(self, body, colour, 1.3, body.size.x * 0.48)
	var split := body.position.y + body.size.y * 0.42
	var middle := body.get_center().x
	draw_line(Vector2(body.position.x, split), Vector2(body.end.x, split), colour, 1.1, true)
	draw_line(Vector2(middle, body.position.y), Vector2(middle, split), colour, 1.1, true)
	var inset := maxf(height * 0.09, 1.5)
	var top := body.position.y + inset * 1.2
	var tall := split - top - inset * 0.6
	match button:
		MOUSE_BUTTON_LEFT:
			StartDraw.fill(self, Rect2(body.position.x + inset, top, middle - body.position.x - inset * 1.6, tall), colour, inset)
		MOUSE_BUTTON_RIGHT:
			StartDraw.fill(self, Rect2(middle + inset * 0.6, top, body.end.x - middle - inset * 1.6, tall), colour, inset)
		MOUSE_BUTTON_MIDDLE:
			StartDraw.fill(self, Rect2(middle - inset * 0.8, top, inset * 1.6, tall * 0.8), colour, inset * 0.8)


## A label's colour: gold while the player is on one of its places, flashing after a swap, and the rainbow otherwise.
## A fixed key's name is grey, as the names of the menu buttons on the controller picture are.
func _label_colour(group: String) -> Color:
	if is_fixed(group):
		return NAMES
	var on_label := places_of(group)
	if lit in on_label:
		return GOLD
	for place in on_label:
		if place in flashing:
			return GOLD if pulse > 0.5 else Color.WHITE
	return RAINBOW


## The colour of an action's key caps: gold while the player is on it, and pulsing while they choose a new key for it.
func _action_colour(action: String) -> Color:
	if action == lit:
		return Color(GOLD, 0.35 + 0.65 * pulse) if picking else GOLD
	if action in flashing:
		return GOLD if pulse > 0.5 else Color.WHITE
	return RAINBOW


## Draws words with their left end at x and their middle at y.
func _text(at: Vector2, words: String, font_size: int, colour: Color) -> void:
	StartDraw.text(self, at, words, font_size, colour)


func _centred(at: Vector2, words: String, font_size: int, colour: Color) -> void:
	StartDraw.centred(self, at, words, font_size, colour)


## A small filled triangle that points along way, centred on centre, reach pixels from its centre to its tip.
static func _triangle(centre: Vector2, way: Vector2, reach: float) -> PackedVector2Array:
	var side := way.orthogonal()
	return PackedVector2Array([centre + way * reach, centre - way * reach * 0.6 + side * reach * 0.9, centre - way * reach * 0.6 - side * reach * 0.9])


## What a cursor can point at in the picture, for MenuCursor, in the canvas's coordinates. A label is its first action.
## For a pair, the part from the "/" on is the second action: in its name, and in its row of key caps. A way of the
## mouse or wheel is its label, with the < and > of its value. Restore defaults is its box.
func targets() -> Array:
	var out: Array = []
	if size.x < 10.0 or size.y < 10.0:
		return out
	var to_canvas := get_global_transform()
	var big := name_size()
	var small := small_of(big)
	for label: Dictionary in labels():
		var group: String = label["group"]
		var rect: Rect2 = label["rect"]
		if is_fixed(group):
			continue
		if is_axis(group):
			var at := _axis_at(rect)
			var arrows := StartDraw.arrow_rects(at, StartDraw.choice_width(self, axis_value(group), small), small, cap_height(small) + 4.0)
			out.append(MenuCursor.target(group, to_canvas * arrows[0], -1))
			out.append(MenuCursor.target(group, to_canvas * arrows[1], 1))
			out.append(MenuCursor.target(group, to_canvas * rect))
			continue
		var actions: Array = PadLayout.GROUPS[group]["actions"]
		if actions.size() > 1:
			var name := name_of(group)
			var name_height := big + 4.0
			var slash := rect.position.x + _width_of(name.get_slice(" / ", 0) + " ", big) + _width_of("/", big) / 2.0
			out.append(MenuCursor.target(actions[1], to_canvas * Rect2(slash, rect.position.y, rect.end.x - slash, name_height)))
			for part: Dictionary in cap_row(group, rect):
				if part.has("text") and part["text"] == " / ":
					var from: float = (part["rect"] as Rect2).get_center().x
					out.append(MenuCursor.target(actions[1], to_canvas * Rect2(from, rect.position.y + name_height, rect.end.x - from, rect.size.y - name_height)))
					break
		out.append(MenuCursor.target(actions[0], to_canvas * rect))
	out.append(MenuCursor.target(RESTORE, to_canvas * restore_rect()))
	return out
