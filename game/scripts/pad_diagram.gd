class_name PadDiagram
extends Control
## A picture of a player's controller layout: an abstract controller, with a label for each group of actions,
## and lines from each label to its buttons.
##
## Everything is drawn in outline, in a rainbow shimmer that slides across the screen, as the grid's does: see
## pad_rainbow.gdshader. The body is a crescent with its horns down. The bumpers are wide, flat bumps on its top
## corners, and the triggers are deeper, narrower bumps behind them. The D-pad is a cross in a circle, and the face
## buttons are four circles in a circle. A triangle in each button points its way. The back paddles sit under the
## controller, as if seen through it.
##
## The labels stand in two columns, left and right of the controller. A group's label goes on the side of its first
## button. Under the group's name, small icons give its buttons in action order, so that the player sees which button
## of a pair does what. Icons have no letters for the face buttons, which have other letters on each controller.
##
## While a player changes buttons, the chosen group's label and lines are gold and its buttons are filled. The
## buttons that would finish a pair have rings, and the groups that changed in a swap flash.

## How far the labels are from each other, and from the controller, in pixels.
const GAP := 6.0
## How far apart labels are, one above the other, in pixels.
const LABEL_GAP := 4.0
## The marker colour: what the picture draws in it takes the rainbow shimmer.
const RAINBOW := Color(1.0, 0.0, 1.0)
const GOLD := Color(1.0, 0.82, 0.3)
const LINE := Color(1.0, 1.0, 1.0, 0.22)
const NAMES := Color(0.65, 0.68, 0.75)
const NOT_SET := Color(1.0, 0.45, 0.4)
## How see-through the fill of the chosen group's buttons is.
const FILL_ALPHA := 0.35

## The body is a crescent with its horns down: the band between an outer circle and an inner ellipse, in units of
## PadLayout.INPUTS, cut off at HORN_END with a round tip.
const OUTER_CENTRE := Vector2(0.0, 2.4)
const OUTER_RADIUS := 5.6
const INNER_CENTRE := Vector2(0.0, 5.3)
const INNER_RADII := Vector2(2.6, 3.0)
const HORN_END := 4.5
## The right bumper and trigger, as points around the outer circle: [angle in degrees, distance from its centre].
## They sit on the body's top corner, the trigger behind the bumper. The left ones mirror them.
const BUMPER := [[-79.0, OUTER_RADIUS], [-74.0, 6.15], [-52.0, 6.22], [-31.0, 6.15], [-26.0, OUTER_RADIUS]]
const TRIGGER := [[-60.0, 6.17], [-58.5, 6.9], [-52.0, 7.0], [-45.5, 6.9], [-44.0, 6.17]]
## How far from the outer circle's centre the top of a bumper is, where the trigger behind it starts.
const BUMPER_TOP := 6.17
## Where each cluster's middle is drawn, along the crescent. The paddles sit in its hollow.
const MIDDLES := {
	"left_stick": Vector2(-2.4, -0.6), "face": Vector2(2.4, -0.6), "dpad": Vector2(-3.5, 2.6), "right_stick": Vector2(3.5, 2.6),
}
## The back paddles, under the crescent, with a caption above them.
const PADDLES := {"paddle1": Vector2(-0.85, 5.9), "paddle2": Vector2(0.85, 5.9), "paddle3": Vector2(-0.85, 6.6), "paddle4": Vector2(0.85, 6.6)}
## The picture's top and bottom, in units.
const TOP := -3.75
const BOTTOM := 6.9
const DPAD_RADIUS := 1.25
const FACE_RADIUS := 1.4
const STICK_RADIUS := 1.0
## How far a face button, a D-pad arrow, and a stick arrow are from the middle of their cluster.
const FACE_OUT := 0.85
const DPAD_OUT := 0.68
const STICK_OUT := 0.84

var pad := PadLayout.new():
	set(value):
		pad = value
		queue_redraw()
## The kind of controller, for the button names: see Controls.BUTTON_NAMES.
var kind := "xbox":
	set(value):
		kind = value
		queue_redraw()
## The group that is lit, or "" for none.
var lit := "":
	set(value):
		lit = value
		queue_redraw()
## Buttons with a ring around them: the buttons that would finish a pair.
var ringed: Array[String] = []
## The button that the player pressed first, for a new pair, or "". It has a steady ring.
var pressed := ""
## Groups that flash, because they changed in a swap.
var flashing: Array[String] = []
## Goes from 0 to 1 and back, for the rings and the flashing. The owner moves it on.
var pulse := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var shimmer := ShaderMaterial.new()
	shimmer.shader = preload("res://shaders/pad_rainbow.gdshader")
	material = shimmer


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
	return minf((size.x - 2.0 * (label_width + GAP)) / 11.6, size.y / (BOTTOM - TOP))


## Where an input is drawn, and where its line ends.
func point_of(input: String) -> Vector2:
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	match cluster:
		"shoulders":
			var bump: Array = BUMPER if input.ends_with("b") else TRIGGER
			return _to_screen(_mirrored([_polar(-52.0, (bump[2][1] + bump[0][1]) / 2.0)], at.x < 0.0)[0])
		"paddles":
			return _to_screen(PADDLES[input])
	var out := {"face": FACE_OUT, "dpad": DPAD_OUT}.get(cluster, STICK_OUT) as float
	return _to_screen(_middle_of(cluster) + way_in_cluster(input) * out)


## The way an input points from the middle of its cluster: up for D-pad up and the top face button, or zero for a
## stick's click.
static func way_in_cluster(input: String) -> Vector2:
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var away: Vector2 = PadLayout.INPUTS[input]["at"] - PadLayout._middle_of(cluster)
	return away.normalized() if away.length() > 0.01 else Vector2.ZERO


## The middle of a cluster as drawn, in units.
static func _middle_of(cluster: String) -> Vector2:
	return MIDDLES.get(cluster, Vector2.ZERO)


## A point at an angle in degrees around the outer circle, at a distance from its centre.
static func _polar(degrees: float, distance: float) -> Vector2:
	return OUTER_CENTRE + Vector2.from_angle(deg_to_rad(degrees)) * distance


func _to_screen(at: Vector2) -> Vector2:
	return Vector2(size.x / 2.0, size.y / 2.0 - (TOP + BOTTOM) / 2.0 * unit()) + at * unit()


## The font sizes of a label's name line and its buttons line.
func font_sizes() -> Vector2i:
	var big := clampi(roundi(unit() * 0.42), 10, 18)
	return Vector2i(big, maxi(big - 3, 9))


## Where the labels go: a list of {group, inputs, rect, right}, with right true for the right-hand column. A label
## has lines only to buttons on its own side, so that no line crosses the controller: a group with buttons on both
## sides has a label on each. The back paddles get labels of their own, at the bottom. Labels in a column are in the
## order of their buttons from top to bottom, each as near its buttons as the others let it.
func labels() -> Array[Dictionary]:
	var sizes := font_sizes()
	var height := sizes.x + sizes.y + 6.0
	var width := size.x * 0.27
	var columns := {false: [], true: []}
	for group: String in PadLayout.GROUPS:
		var bindings: Array = pad.groups.get(group, [])
		if bindings.is_empty():
			# A group with no buttons keeps a label where the Default layout has its first button.
			var anchor := point_of(PadLayout.PRESETS["Default"][group][0][0])
			columns[anchor.x >= size.x / 2.0].append({"group": group, "inputs": [], "y": anchor.y})
			continue
		var parts := {}
		for binding: Array in bindings:
			for input: String in binding:
				var at := point_of(input)
				var key := [at.x >= size.x / 2.0, input.begins_with("paddle")]
				if not parts.has(key):
					parts[key] = []
				if not input in parts[key]:
					parts[key].append(input)
		for key: Array in parts:
			var total := 0.0
			for input: String in parts[key]:
				total += point_of(input).y
			columns[key[0]].append({"group": group, "inputs": parts[key], "y": total / parts[key].size()})
	var out: Array[Dictionary] = []
	for right: bool in [false, true]:
		var column: Array = columns[right]
		column.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["y"] < b["y"])
		# Down from the top, each label as near its buttons as the one above lets it. Then up from the bottom, so
		# that none goes off the bottom.
		var tops: Array[float] = []
		var lowest := 0.0
		for entry: Dictionary in column:
			var top := maxf(entry["y"] - height / 2.0, lowest)
			tops.append(top)
			lowest = top + height + LABEL_GAP
		var highest := size.y
		for i in range(column.size() - 1, -1, -1):
			tops[i] = maxf(minf(tops[i], highest - height), 0.0)
			highest = tops[i] - LABEL_GAP
		for i in column.size():
			var x := size.x - width if right else 0.0
			var entry: Dictionary = column[i]
			out.append({"group": entry["group"], "inputs": entry["inputs"], "rect": Rect2(x, tops[i], width, height), "right": right})
	return out


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var font := get_theme_default_font()
	var sizes := font_sizes()
	for label in labels():
		var group: String = label["group"]
		var rect: Rect2 = label["rect"]
		var right: bool = label["right"]
		var start := Vector2(rect.position.x - GAP / 2.0 if right else rect.end.x + GAP / 2.0, rect.get_center().y)
		for ends: Array in _line_ends(group, label["inputs"]):
			var hub := _hub_of(ends)
			_draw_line_to(start, hub, right, group == lit)
			for input: String in ends:
				if point_of(input) != hub:
					draw_line(hub, point_of(input), GOLD if group == lit else LINE, 2.0 if group == lit else 1.2, true)
	_draw_controller()
	if lit != "":
		for binding: Array in pad.groups.get(lit, []):
			for input: String in binding:
				_fill_input(input)
	for label in labels():
		var group: String = label["group"]
		var colour := _label_colour(group)
		var rect: Rect2 = label["rect"]
		var right: bool = label["right"]
		var align := HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(font, rect.position + Vector2(0.0, sizes.x), PadLayout.GROUPS[group]["name"], align, rect.size.x, sizes.x, colour)
		var icons_top := rect.position.y + sizes.x + 4.0
		if pad.groups.get(group, []).is_empty():
			draw_string(font, Vector2(rect.position.x, icons_top + sizes.y), "Not set", align, rect.size.x, sizes.y, NOT_SET)
		else:
			_draw_icons(group, rect, icons_top, right, colour)
	if pressed != "":
		draw_arc(point_of(pressed), 0.62 * unit(), 0.0, TAU, 32, Color.WHITE, 3.0, true)
	for input in ringed:
		var ring := Color(1.0, 1.0, 1.0, 0.4 + 0.6 * pulse)
		draw_arc(point_of(input), (0.58 + 0.12 * pulse) * unit(), 0.0, TAU, 32, ring, 2.0, true)


## What a label's lines go to: a list of lists of inputs. A pair in one cluster, such as two directions of a stick,
## is one line to the middle of the pair, which forks to both buttons, so that the lines of two pairs on one stick
## do not cross. Each other input has a line of its own.
func _line_ends(group: String, inputs: Array) -> Array:
	var out: Array = []
	var left := inputs.duplicate()
	for binding: Array in pad.groups.get(group, []):
		if binding.size() == 2 and binding[0] in left and binding[1] in left and PadLayout.INPUTS[binding[0]]["cluster"] == PadLayout.INPUTS[binding[1]]["cluster"] and PadLayout.INPUTS[binding[0]]["cluster"] != "shoulders":
			out.append(binding)
			left.erase(binding[0])
			left.erase(binding[1])
	for input: String in left:
		out.append([input])
	return out


## Where a line ends: at its one input, or in the middle of a pair.
func _hub_of(ends: Array) -> Vector2:
	var total := Vector2.ZERO
	for input: String in ends:
		total += point_of(input)
	return total / ends.size()


## A label's colour: gold while its group is lit, flashing gold after a swap, and the rainbow otherwise.
func _label_colour(group: String) -> Color:
	if group == lit:
		return GOLD
	if group in flashing:
		return GOLD if pulse > 0.5 else Color.WHITE
	return RAINBOW


## A line from a label to a button: straight across, level with the label, to just beside the controller, and then
## on to the button. Labels are in the order of their buttons, so the lines do not cross on the way. Faint white, or
## gold for the lit group.
func _draw_line_to(start: Vector2, end: Vector2, right: bool, is_lit: bool) -> void:
	var beside := _to_screen(Vector2((OUTER_RADIUS + 0.35) * (1.0 if right else -1.0), 0.0)).x
	var bend := Vector2(minf(beside, start.x) if not right else maxf(beside, start.x), start.y)
	if right:
		bend.x = minf(maxf(beside, end.x), start.x)
	else:
		bend.x = maxf(minf(beside, end.x), start.x)
	draw_polyline(PackedVector2Array([start, bend, end]), GOLD if is_lit else LINE, 2.0 if is_lit else 1.2, true)


## The icons of a group's buttons, in action order: "/" between the two of a pair, "," between bindings.
func _draw_icons(group: String, rect: Rect2, top: float, right: bool, colour: Color) -> void:
	var font := get_theme_default_font()
	var small := font_sizes().y
	var icon := small + 5.0
	var parts: Array = []
	var bindings: Array = pad.groups[group]
	for b in bindings.size():
		if b > 0:
			parts.append(", ")
		for i in bindings[b].size():
			if i > 0:
				parts.append(" / ")
			parts.append(bindings[b][i])
	var widths: Array[float] = []
	var total := 0.0
	for part: String in parts:
		var width := font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x if part.contains(" ") else icon * _icon_width(part)
		widths.append(width)
		total += width
	var x := rect.position.x if right else rect.end.x - total
	for i in parts.size():
		var part: String = parts[i]
		if part.contains(" "):
			draw_string(font, Vector2(x, top + icon * 0.8), part, HORIZONTAL_ALIGNMENT_LEFT, -1, small, NAMES)
		else:
			draw_icon(part, Vector2(x + widths[i] / 2.0, top + icon / 2.0), icon, colour)
		x += widths[i]


## How wide an input's icon is, for its height. A trigger has its letter beside it, and a bumper and a paddle are
## wide.
static func _icon_width(input: String) -> float:
	if input in ["lt", "rt"]:
		return 1.75
	if input in ["lb", "rb"] or input.begins_with("paddle"):
		return 1.6
	return 1.15


## A small picture of one input, size pixels high, centred on centre. A D-pad direction is a triangle in a rounded
## square, and a face button a triangle in a circle. A bumper is a bump like the controller's edge, and a trigger is a
## trigger seen from the side, with L or R. A stick direction is a circle with L or R and a triangle at its edge, and
## a stick click a circle with L or R in three rings. A paddle is a small bar with its number.
func draw_icon(input: String, centre: Vector2, size_px: float, colour: Color) -> void:
	var r := size_px / 2.0
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	var side := "L" if at.x < 0.0 else "R"
	var way := way_in_cluster(input)
	match cluster:
		"dpad":
			_outline(_rounded_rect(Rect2(centre - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), r * 0.35), colour)
			_outline(_triangle(centre, way, r * 0.42), colour)
		"face":
			draw_arc(centre, r * 0.88, 0.0, TAU, 24, colour, 1.3, true)
			_outline(_triangle(centre, way, r * 0.42), colour)
		"shoulders":
			if input.ends_with("b"):
				var bump := _mirrored(Array(_bump_shape(BUMPER, OUTER_RADIUS)), at.x < 0.0)
				_outline(_fit_into(bump, Rect2(centre - Vector2(r * 1.4, r * 0.6), Vector2(2.8 * r, r * 1.2)), true), colour)
			else:
				# The hook on the outside, and the letter on the inside, with space between.
				var outward := -1.0 if at.x < 0.0 else 1.0
				_draw_trigger_icon(centre + Vector2(0.5 * r * outward, 0.0), r, at.x < 0.0, colour)
				_letter(side, centre - Vector2(0.75 * r * outward, 0.0), r, colour)
		"left_stick", "right_stick":
			if way == Vector2.ZERO:
				for ring in 3:
					draw_arc(centre, r * (0.5 + 0.17 * (ring + 1)), 0.0, TAU, 24, colour, 1.0, true)
				_letter(side, centre, r, colour)
			else:
				draw_arc(centre, r * 0.62, 0.0, TAU, 24, colour, 1.3, true)
				_letter(side, centre, r, colour)
				_outline(_triangle(centre + way * r * 0.86, way, r * 0.2), colour)
		"paddles":
			_outline(_rounded_rect(Rect2(centre - Vector2(r * 1.4, r * 0.6), Vector2(2.8 * r, r * 1.2)), r * 0.45), colour)
			_letter(input.trim_prefix("paddle"), centre, r * 0.9, colour)


## A trigger seen from the side: a blade that hangs from its pivot and curls forward at its tip.
func _draw_trigger_icon(centre: Vector2, r: float, left: bool, colour: Color) -> void:
	var flip := -1.0 if left else 1.0
	var blade: Array[Vector2] = [Vector2(-0.2, -0.9), Vector2(0.25, -0.9), Vector2(0.22, -0.3), Vector2(0.02, 0.35), Vector2(-0.4, 0.85), Vector2(-0.3, 0.45), Vector2(-0.12, -0.05), Vector2(-0.2, -0.9)]
	var points := PackedVector2Array()
	for p in blade:
		points.append(centre + Vector2(p.x * flip, p.y) * r)
	_outline(points, colour)


func _letter(letter: String, centre: Vector2, r: float, colour: Color) -> void:
	var font := get_theme_default_font()
	var px := maxi(roundi(r * 0.95), 7)
	var width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, centre + Vector2(-width / 2.0, px * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## The controller in outline: the body, the bumpers and triggers, the sticks, the D-pad, the face buttons, Back and
## Start, and the paddles.
func _draw_controller() -> void:
	var u := unit()
	_outline(_on_screen(_smoothed(_body(), 3)), RAINBOW)
	for left in [false, true]:
		_outline(_spline(_on_screen(_mirrored(_bump_points(BUMPER), left)), false), RAINBOW, false)
		_outline(_spline(_on_screen(_mirrored(_bump_points(TRIGGER), left)), false), RAINBOW, false)
	for stick in ["left_stick", "right_stick"]:
		var middle := _to_screen(_middle_of(stick))
		draw_arc(middle, STICK_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
		draw_arc(middle, 0.48 * u, 0.0, TAU, 32, RAINBOW, 1.6, true)
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_outline(_stick_arrow(middle, way), RAINBOW)
	var dpad := _to_screen(_middle_of("dpad"))
	draw_arc(dpad, DPAD_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	_outline(_cross(dpad), RAINBOW)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_outline(_triangle(dpad + way * DPAD_OUT * u, way, 0.2 * u), RAINBOW)
	var face := _to_screen(_middle_of("face"))
	draw_arc(face, FACE_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_arc(face + way * FACE_OUT * u, 0.36 * u, 0.0, TAU, 28, RAINBOW, 1.4, true)
		_outline(_triangle(face + way * FACE_OUT * u, way, 0.17 * u), RAINBOW)
	# Back and Start, which are the same for everyone.
	for side in [-1.0, 1.0]:
		draw_arc(_to_screen(Vector2(0.75 * side, -1.9)), 0.2 * u, 0.0, TAU, 20, RAINBOW, 1.2, true)
	# The paddles are on the back.
	for input in ["paddle1", "paddle2", "paddle3", "paddle4"]:
		_outline(_rounded_rect(_paddle_rect(input), 0.18 * u), RAINBOW)
		_letter(input.trim_prefix("paddle"), point_of(input), 0.3 * u, RAINBOW)
	var font := get_theme_default_font()
	var caption := _to_screen(Vector2(0.0, PADDLES["paddle1"].y - 0.55))
	draw_string(font, caption - Vector2(2.0 * u, 0.0), "Back paddles", HORIZONTAL_ALIGNMENT_CENTER, 4.0 * u, font_sizes().y, NAMES)


## Fills an input of the lit group, in see-through rainbow.
func _fill_input(input: String) -> void:
	var u := unit()
	var fill := Color(RAINBOW, FILL_ALPHA)
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	var middle := _middle_of(cluster)
	var way := way_in_cluster(input)
	match cluster:
		"shoulders":
			var shape := _bump_shape(BUMPER, OUTER_RADIUS) if input.ends_with("b") else _bump_shape(TRIGGER, BUMPER_TOP)
			draw_colored_polygon(_on_screen(_mirrored(Array(shape), at.x < 0.0)), fill)
		"left_stick", "right_stick":
			if way == Vector2.ZERO:
				draw_circle(_to_screen(middle), 0.48 * u, fill)
			else:
				draw_colored_polygon(_stick_arrow(_to_screen(middle), way), fill)
		"face":
			draw_circle(point_of(input), 0.36 * u, fill)
		"dpad":
			var side := way.orthogonal() * 0.3
			draw_colored_polygon(_on_screen([middle + way * 0.3 - side, middle + way * 0.3 + side, middle + way + side, middle + way - side]), fill)
		"paddles":
			draw_rect(_paddle_rect(input), fill)


func _paddle_rect(input: String) -> Rect2:
	var u := unit()
	return Rect2(point_of(input) - Vector2(0.55, 0.24) * u, Vector2(1.1, 0.48) * u)


## The crescent's outline: the outer circle over the top, the right horn's tip, the inner ellipse back over the top,
## and the left horn's tip.
func _body() -> Array:
	var out: Array = []
	var outer_end := rad_to_deg(asin((HORN_END - OUTER_CENTRE.y) / OUTER_RADIUS))
	var inner_end := rad_to_deg(asin((HORN_END - INNER_CENTRE.y) / INNER_RADII.y))
	for step in 61:
		out.append(_polar(lerpf(180.0 - outer_end, 360.0 + outer_end, step / 60.0), OUTER_RADIUS))
	var right_outer: Vector2 = out[-1]
	var right_inner := INNER_CENTRE + Vector2(cos(deg_to_rad(inner_end)) * INNER_RADII.x, sin(deg_to_rad(inner_end)) * INNER_RADII.y)
	out.append_array(_tip(right_outer, right_inner))
	for step in 61:
		var angle := deg_to_rad(lerpf(inner_end, -180.0 - inner_end, step / 60.0))
		out.append(INNER_CENTRE + Vector2(cos(angle) * INNER_RADII.x, sin(angle) * INNER_RADII.y))
	out.append_array(_tip(Vector2(-right_inner.x, right_inner.y), Vector2(-right_outer.x, right_outer.y)))
	return out


## A horn's round tip, from one side of the band to the other, bulging downward.
static func _tip(from: Vector2, to: Vector2) -> Array:
	var out: Array = []
	var centre := (from + to) / 2.0
	var radius := from.distance_to(to) / 2.0
	var start := (from - centre).angle()
	var turn := PI if (to - from).x < 0.0 else -PI
	for step in range(1, 12):
		out.append(centre + Vector2.from_angle(start + turn * step / 12.0) * radius)
	return out


## A bump as a closed shape, in units: its curve, then back along the edge it sits on, at base from the outer circle's
## centre. A fill of it stops at that edge, and does not cut into what is under it.
static func _bump_shape(bump: Array, base: float) -> PackedVector2Array:
	var out := _spline(PackedVector2Array(_bump_points(bump)), false)
	var first: float = bump[0][0]
	var last: float = bump[-1][0]
	for step in range(1, 12):
		out.append(_polar(lerpf(last, first, step / 12.0), base))
	return out


## A closed curve, with its corners rounded off by Chaikin's method, once for each round.
static func _smoothed(points: Array, rounds: int) -> Array:
	var out := points
	for round in rounds:
		var next: Array = []
		for i in out.size():
			var a: Vector2 = out[i]
			var b: Vector2 = out[(i + 1) % out.size()]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		out = next
	return out


static func _bump_points(bump: Array) -> Array:
	return bump.map(func(p: Array) -> Vector2: return _polar(p[0], p[1]))


## The outline of a stick's arrow, from 0.7 to 0.98 of the way to its ring.
func _stick_arrow(middle: Vector2, way: Vector2) -> PackedVector2Array:
	var u := unit()
	return _triangle(middle + way * STICK_OUT * u, way, 0.17 * u)


## The D-pad's cross, as a closed outline.
func _cross(middle: Vector2) -> PackedVector2Array:
	var u := unit()
	var w := 0.3
	var reach := 1.0
	var corners: Array[Vector2] = [
		Vector2(-w, -reach), Vector2(w, -reach), Vector2(w, -w), Vector2(reach, -w), Vector2(reach, w), Vector2(w, w),
		Vector2(w, reach), Vector2(-w, reach), Vector2(-w, w), Vector2(-reach, w), Vector2(-reach, -w), Vector2(-w, -w),
	]
	var out := PackedVector2Array()
	for c in corners:
		out.append(middle + c * u)
	return out


## A triangle that points along way, centred on centre, reach pixels from its centre to its tip.
static func _triangle(centre: Vector2, way: Vector2, reach: float) -> PackedVector2Array:
	var side := way.orthogonal()
	return PackedVector2Array([centre + way * reach, centre - way * reach * 0.6 + side * reach * 0.9, centre - way * reach * 0.6 - side * reach * 0.9])


static func _rounded_rect(rect: Rect2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var centres := [rect.position + Vector2(rect.size.x - r, r), rect.end - Vector2(r, r), rect.position + Vector2(r, rect.size.y - r), rect.position + Vector2(r, r)]
	for corner in 4:
		for step in 5:
			var angle := -PI / 2.0 + (corner + step / 4.0) * PI / 2.0
			out.append(centres[corner] + Vector2(cos(angle), sin(angle)) * r)
	return out


## Points in units, on the screen.
func _on_screen(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(_to_screen(p))
	return out


static func _mirrored(points: Array, left: bool) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y) if left else p)


## Points scaled and moved to fill a box, keeping their shape's width to height.
## With stretch, the shape fills the box both ways, as a bumper's thin bump does to show in an icon.
static func _fit_into(points: Array, box: Rect2, stretch := false) -> PackedVector2Array:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		bounds = bounds.expand(p)
	var factor := box.size / Vector2(maxf(bounds.size.x, 0.001), maxf(bounds.size.y, 0.001))
	if not stretch:
		factor = Vector2.ONE * minf(factor.x, factor.y)
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(box.get_center() + (p - bounds.get_center()) * factor)
	return out


## A smooth curve through points, as a Catmull-Rom spline.
static func _spline(points: PackedVector2Array, closed: bool, steps := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := points.size()
	var segments := count if closed else count - 1
	for i in segments:
		var p0 := points[posmod(i - 1, count)] if closed or i > 0 else points[0]
		var p1 := points[i]
		var p2 := points[(i + 1) % count]
		var p3 := points[(i + 2) % count] if closed or i + 2 < count else points[count - 1]
		for step in steps:
			var t := float(step) / steps
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	if not closed:
		out.append(points[count - 1])
	return out


## Draws a shape's outline. A closed shape joins its last point to its first.
func _outline(points: PackedVector2Array, colour: Color, closed := true) -> void:
	if closed and points.size() > 0:
		points.append(points[0])
	draw_polyline(points, colour, 1.6, true)
