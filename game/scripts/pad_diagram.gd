class_name PadDiagram
extends Control
## A picture of a player's controller layout: an idealised controller, with a label for each group of actions,
## and lines from each label to its buttons.
##
## The labels stand in two columns, left and right of the controller. A group's label goes on the side of its first
## button. Each label gives the group's name, and its buttons by the names that the player's kind of controller uses,
## in the same order: "Forward / back" over "RT / LT" means RT is forward.
##
## The back paddles sit under the controller, as if seen through it.

## How far the labels are from each other, and from the controller, in pixels.
const GAP := 6.0
## Each group's colour, for its label, its lines, and its buttons.
const SATURATION := 0.5
const BODY := Color(0.17, 0.18, 0.23)
const PART := Color(0.3, 0.32, 0.38)
const NAMES := Color(0.65, 0.68, 0.75)

var pad := PadLayout.new():
	set(value):
		pad = value
		queue_redraw()
## The kind of controller, for the button names: see Controls.BUTTON_NAMES.
var kind := "xbox":
	set(value):
		kind = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Each group's colour.
static func colour_of(group: String) -> Color:
	var at := PadLayout.GROUPS.keys().find(group)
	return Color.from_hsv(float(at) / PadLayout.GROUPS.size(), SATURATION, 1.0)


## The short name of an input on a kind of controller, to fit in a label: "RT", "LS up", "D-pad left", "P1".
static func short_name(input: String, for_kind: String) -> String:
	if input.begins_with("ls_") or input.begins_with("rs_"):
		return "%s %s" % [input.left(2).to_upper(), input.substr(3)]
	if input == "l3" or input == "r3":
		return "%sS click" % input.left(1).to_upper()
	if input.begins_with("paddle"):
		return "P" + input.trim_prefix("paddle")
	return Controls.input_name(input, for_kind)


## How big the controller is drawn: pixels for one unit of PadLayout.INPUTS.
func unit() -> float:
	var label_width := size.x * 0.27
	return minf((size.x - 2.0 * (label_width + GAP)) / 10.0, size.y / 10.4)


## Where an input is drawn.
func point_of(input: String) -> Vector2:
	var middle := Vector2(size.x / 2.0, size.y / 2.0 - 1.4 * unit())
	return middle + PadLayout.INPUTS[input]["at"] * unit()


## The font sizes of a label's name line and its buttons line.
func font_sizes() -> Vector2i:
	var big := clampi(roundi(unit() * 0.42), 10, 18)
	return Vector2i(big, maxi(big - 3, 9))


## Where each group's label goes: a list of {group, rect, right}, with right true for the right-hand column.
## Labels in a column are in the order of their first button from top to bottom, as near that button as they fit.
func labels() -> Array[Dictionary]:
	var sizes := font_sizes()
	var height := sizes.x + sizes.y + 6.0
	var width := size.x * 0.27
	var columns := {false: [], true: []}
	for group: String in PadLayout.GROUPS:
		var bindings: Array = pad.groups.get(group, [])
		if bindings.is_empty():
			continue
		var first := point_of(bindings[0][0])
		columns[first.x >= size.x / 2.0].append({"group": group, "y": first.y})
	var out: Array[Dictionary] = []
	for right: bool in [false, true]:
		var column: Array = columns[right]
		column.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["y"] < b["y"])
		# Down from the top, each label as near its button as the one above lets it. Then up from the bottom, so
		# that none goes off the bottom.
		var tops: Array[float] = []
		var lowest := 0.0
		for entry: Dictionary in column:
			var top := maxf(entry["y"] - height / 2.0, lowest)
			tops.append(top)
			lowest = top + height + GAP
		var highest := size.y
		for i in range(column.size() - 1, -1, -1):
			tops[i] = maxf(minf(tops[i], highest - height), 0.0)
			highest = tops[i] - GAP
		for i in column.size():
			var x := size.x - width if right else 0.0
			out.append({"group": column[i]["group"], "rect": Rect2(x, tops[i], width, height), "right": right})
	return out


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	_draw_controller()
	var font := get_theme_default_font()
	var sizes := font_sizes()
	for label in labels():
		var group: String = label["group"]
		var colour := colour_of(group)
		var rect: Rect2 = label["rect"]
		var right: bool = label["right"]
		var align := HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT
		var start := Vector2(rect.position.x - GAP / 2.0 if right else rect.end.x + GAP / 2.0, rect.get_center().y)
		for binding: Array in pad.groups[group]:
			for input: String in binding:
				_draw_line_to(start, point_of(input), colour)
		draw_string(font, rect.position + Vector2(0.0, sizes.x), PadLayout.GROUPS[group]["name"], align, rect.size.x, sizes.x, colour)
		draw_string(font, rect.position + Vector2(0.0, sizes.x + sizes.y + 3.0), _button_names(group), align, rect.size.x, sizes.y, NAMES)
	for group: String in pad.groups:
		for binding: Array in pad.groups[group]:
			for input: String in binding:
				_draw_input(input, colour_of(group))


## The buttons of a group, in action order, as in "RT / LT, RB".
func _button_names(group: String) -> String:
	var names: Array[String] = []
	for binding: Array in pad.groups[group]:
		names.append(" / ".join(binding.map(func(input: String) -> String: return short_name(input, kind))))
	return ", ".join(names)


## A line from a label to a button: across to beside the controller first, then on to the button, so that lines
## do not run along each other's labels.
func _draw_line_to(start: Vector2, end: Vector2, colour: Color) -> void:
	var line := colour
	line.a = 0.55
	var bend := Vector2(lerpf(start.x, end.x, 0.35), start.y)
	draw_polyline(PackedVector2Array([start, bend, end]), line, 1.5, true)
	draw_circle(end, 2.5, colour)


## The controller, with every input in its place, before the labels' buttons are coloured in.
func _draw_controller() -> void:
	var u := unit()
	var middle := point_of("l3").lerp(point_of("top").lerp(point_of("bottom"), 0.5), 0.5)
	# The body: a middle part and two grips.
	draw_rect(Rect2(middle + Vector2(-3.4, -1.6) * u, Vector2(6.8, 5.0) * u), BODY)
	for side in [-1.0, 1.0]:
		draw_circle(middle + Vector2(3.1 * side, 0.4) * u, 2.15 * u, BODY)
		draw_circle(middle + Vector2(2.9 * side, 2.6) * u, 1.6 * u, BODY)
	# Back and Start, which are the same for everyone.
	for side in [-1.0, 1.0]:
		draw_circle(middle + Vector2(0.8 * side, -0.7) * u, 0.22 * u, PART)
	for input: String in PadLayout.INPUTS:
		_draw_input(input, PART)
	# The paddles are on the back.
	var font := get_theme_default_font()
	var paddles := point_of("paddle1").lerp(point_of("paddle4"), 0.5)
	draw_string(font, paddles + Vector2(-3.0 * u, 0.15 * u), "Back", HORIZONTAL_ALIGNMENT_RIGHT, 1.0 * u, font_sizes().y, NAMES)


func _draw_input(input: String, colour: Color) -> void:
	var u := unit()
	var at := point_of(input)
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	match cluster:
		"shoulders":
			var wide := Vector2(1.8, 0.62) if input.ends_with("t") else Vector2(2.2, 0.5)
			draw_rect(Rect2(at - wide * u / 2.0, wide * u), colour)
		"left_stick", "right_stick":
			if input.ends_with("3"):
				if colour == PART:
					draw_circle(at, 1.05 * u, BODY.lightened(0.08))
				draw_circle(at, 0.55 * u, colour)
			else:
				var middle := point_of("l3" if cluster == "left_stick" else "r3")
				var way := (at - middle).normalized()
				var side := way.orthogonal()
				var tip := middle + way * 0.98 * u
				var base := middle + way * 0.7 * u
				draw_colored_polygon(PackedVector2Array([tip, base + side * 0.22 * u, base - side * 0.22 * u]), colour)
		"face":
			draw_circle(at, 0.4 * u, colour)
		"dpad":
			draw_rect(Rect2(at - Vector2(0.5, 0.5) * u, Vector2(1.0, 1.0) * u), colour)
			if colour == PART:
				var middle := point_of("dpad_up").lerp(point_of("dpad_down"), 0.5)
				draw_rect(Rect2(middle - Vector2(0.5, 0.5) * u, Vector2(1.0, 1.0) * u), PART)
		"paddles":
			draw_rect(Rect2(at - Vector2(0.6, 0.22) * u, Vector2(1.2, 0.44) * u), colour)
