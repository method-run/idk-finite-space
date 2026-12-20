class_name PadDiagram
extends Control
## A picture of a player's controller layout: an abstract controller, with a label for each group of actions,
## and lines from each label to its buttons.
##
## Everything is drawn in outline, in a rainbow shimmer that slides across the screen, as the grid's does: see
## pad_rainbow.gdshader. The body is a dome: a round top, sides that widen a little, and a flat bottom. The triggers
## are tall bumps on its top, and the bumpers are flatter bumps in front of them, further out. The D-pad and the face
## buttons sit high on the left and right, and the sticks sit below them, nearer the middle. Back and Start are
## small pills between them. A triangle in each button points its way. The back paddles are not drawn, and neither
## are their lines or icons: few controllers have them.
##
## The labels are in sections: Movement on the left, Actions and View on the right, and the menu buttons, which are
## the same for everyone, under the controller. Each label has a small picture of its action before its name, and
## under the name, small icons of its buttons in action order, so that the player sees which button of a pair does
## what. Icons have no letters for the face buttons, which have other letters on each controller.
##
## Each line runs as a trace on a circuit board does: level out of its label, at 45 degrees in the gap beside the
## controller, then level into its button. A line to a button on the far half runs along a lane over the top of the
## controller, or along its bottom, and then at 45 degrees into the button, so that it does not cross the near half's
## buttons.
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

## The sections of labels, in order down each side. Every group is in one.
const SECTIONS := [
	{"name": "Movement", "right": false, "groups": ["strafe_x", "strafe_y", "look_x", "look_y", "roll", "move", "afterburner"]},
	{"name": "Actions", "right": true, "groups": ["fire", "hue"]},
	{"name": "View", "right": true, "groups": ["view"]},
]
## The menu buttons, which are the same for every player: [name, button]. "back_button" and "start_button" are the
## small pills in the middle of the controller.
const MENU_BUTTONS := [["Next layout", "back_button"], ["Confirm", "bottom"], ["Back", "right"], ["Menu", "start_button"]]

## The body's round top is the upper half of an ellipse, in units of PadLayout.INPUTS. Below it, the sides widen to
## SIDE_BOTTOM and round off into a flat bottom at BODY_BOTTOM.
const DOME_CENTRE := Vector2(0.0, 0.4)
const DOME_RADII := Vector2(5.0, 3.3)
const SIDE_BOTTOM := Vector2(5.25, 2.0)
const BODY_BOTTOM := 3.0
## The right trigger and bumper, as [first angle, last angle, height]: angles in degrees around the dome's ellipse,
## and the height of the bump above the dome's edge, in units. The left ones mirror them.
const TRIGGER := [-79.0, -55.0, 0.8]
const BUMPER := [-65.0, -33.0, 0.45]
## Where each cluster's middle is drawn.
const MIDDLES := {
	"dpad": Vector2(-2.6, -0.4), "face": Vector2(2.6, -0.4), "left_stick": Vector2(-1.45, 1.75), "right_stick": Vector2(1.45, 1.75),
}
## The picture's top and bottom, in units, and the room under the controller for the menu buttons.
const TOP := -3.5
const BOTTOM := 3.1
const MENU_ROOM := 1.7
const DPAD_RADIUS := 1.05
const FACE_RADIUS := 1.1
const STICK_RADIUS := 0.95
## How far a face button, a D-pad arrow, and a stick arrow are from the middle of their cluster.
const FACE_OUT := 0.67
const DPAD_OUT := 0.57
const STICK_OUT := 0.78
const FACE_BUTTON := 0.29
## Back and Start: where the right one is, and its size.
const PILL := Vector2(0.85, -1.75)
const PILL_SIZE := Vector2(0.62, 0.34)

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
	if input.begins_with("paddle"):
		return "P" + input.trim_prefix("paddle")
	if input.begins_with("ls_") or input.begins_with("rs_"):
		return "%s %s" % [input.left(2).to_upper(), input.substr(3)]
	if input == "l3" or input == "r3":
		return "%sS click" % input.left(1).to_upper()
	return Controls.input_name(input, for_kind)


## How wide each column of labels is, in pixels.
func label_width() -> float:
	return size.x * 0.22


## How big the controller is drawn: pixels for one unit of PadLayout.INPUTS.
func unit() -> float:
	return minf((size.x - 2.0 * (label_width() + GAP)) / 11.2, size.y / (BOTTOM - TOP + MENU_ROOM))


## Where an input is drawn, and where its line ends.
func point_of(input: String) -> Vector2:
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	match cluster:
		"shoulders":
			var left := at.x < 0.0
			if input.ends_with("b"):
				return _to_screen(_mirrored([_on_dome(lerpf(BUMPER[0], BUMPER[1], 0.6), BUMPER[2] / 2.0)], left)[0])
			var angle := -67.0
			var low := _bump_height(BUMPER, angle)
			return _to_screen(_mirrored([_on_dome(angle, (low + _bump_height(TRIGGER, angle)) / 2.0)], left)[0])
	var out := {"face": FACE_OUT, "dpad": DPAD_OUT}.get(cluster, STICK_OUT) as float
	return _to_screen(_middle_of(cluster) + way_in_cluster(input) * out)


## True for an input that the picture draws: every one but the back paddles.
static func is_drawn(input: String) -> bool:
	return PadLayout.INPUTS[input]["cluster"] != "paddles"


## The way an input points from the middle of its cluster: up for D-pad up and the top face button, or zero for a
## stick's click.
static func way_in_cluster(input: String) -> Vector2:
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var away: Vector2 = PadLayout.INPUTS[input]["at"] - PadLayout._middle_of(cluster)
	return away.normalized() if away.length() > 0.01 else Vector2.ZERO


## The middle of a cluster as drawn, in units.
static func _middle_of(cluster: String) -> Vector2:
	return MIDDLES.get(cluster, Vector2.ZERO)


## A point on the dome's edge, at an angle in degrees around its ellipse, moved out from the edge by height units.
static func _on_dome(degrees: float, height := 0.0) -> Vector2:
	var angle := deg_to_rad(degrees)
	var edge := DOME_CENTRE + Vector2(cos(angle) * DOME_RADII.x, sin(angle) * DOME_RADII.y)
	var normal := Vector2(cos(angle) / DOME_RADII.x, sin(angle) / DOME_RADII.y).normalized()
	return edge + normal * height


## How high a bump is above the dome's edge at an angle: zero outside it, and steep at its ends, so that its corners
## are round.
static func _bump_height(bump: Array, degrees: float) -> float:
	var t: float = (degrees - bump[0]) / (bump[1] - bump[0])
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return bump[2] * pow(sin(PI * t), 0.3)


## A bump as a closed shape, in units: its top, then back along what it sits on. The trigger sits on the bumper where
## they meet, so its fill does not cover the bumper.
static func _bump_shape(bump: Array) -> PackedVector2Array:
	var top := PackedVector2Array()
	var base := PackedVector2Array()
	var steps := 24
	for step in steps + 1:
		var angle: float = lerpf(bump[0], bump[1], float(step) / steps)
		var under := _bump_height(BUMPER, angle) if bump == TRIGGER else 0.0
		top.append(_on_dome(angle, maxf(_bump_height(bump, angle), under)))
		base.append(_on_dome(angle, under))
	base.reverse()
	top.append_array(base)
	return top


func _to_screen(at: Vector2) -> Vector2:
	var middle := (TOP + BOTTOM + MENU_ROOM) / 2.0
	return Vector2(size.x / 2.0, size.y / 2.0 - middle * unit()) + at * unit()


## The font sizes of a label's name line and its buttons line. They shrink so that the longest column fits.
func font_sizes() -> Vector2i:
	var big := clampi(roundi(unit() * 0.42), 10, 18)
	while big > 8 and _column_height(big) > size.y:
		big -= 1
	return Vector2i(big, maxi(big - 3, 7))


## How tall a label is, for a name size, with its row of icons.
static func _label_height(big: int) -> float:
	return big + 4.0 + maxi(big - 3, 7) + 5.0


static func _header_height(big: int) -> float:
	return big + 10.0


## How tall the tallest column of labels is, for a name size.
func _column_height(big: int) -> float:
	var tallest := 0.0
	for right: bool in [false, true]:
		var height := 0.0
		for section: Dictionary in SECTIONS:
			if section["right"] == right:
				height += _header_height(big) + LABEL_GAP + section["groups"].size() * (_label_height(big) + LABEL_GAP)
		tallest = maxf(tallest, height)
	return tallest


## Where the section headers go: a list of {name, rect}.
func headers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _column_layout():
		if entry.has("header"):
			out.append({"name": entry["header"], "rect": entry["rect"]})
	return out


## Where the labels go: a list of {group, inputs, rect, right}, with right true for the right-hand column. Each
## group has one label, in its section, with lines to all its buttons.
func labels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _column_layout():
		if entry.has("group"):
			var group: String = entry["group"]
			var inputs: Array = []
			for binding: Array in pad.groups.get(group, []):
				for input: String in binding:
					if is_drawn(input) and not input in inputs:
						inputs.append(input)
			out.append({"group": group, "inputs": inputs, "rect": entry["rect"], "right": entry["right"]})
	return out


## The headers and labels of both columns, top to bottom: each {header, rect} or {group, rect, right}. Each column is
## in the middle of the picture, from top to bottom.
func _column_layout() -> Array[Dictionary]:
	var big := font_sizes().x
	var width := label_width()
	var out: Array[Dictionary] = []
	for right: bool in [false, true]:
		var x := size.x - width if right else 0.0
		var height := 0.0
		for section: Dictionary in SECTIONS:
			if section["right"] == right:
				height += _header_height(big) + LABEL_GAP + section["groups"].size() * (_label_height(big) + LABEL_GAP)
		var y := maxf((size.y - height) / 2.0, 0.0)
		for section: Dictionary in SECTIONS:
			if section["right"] != right:
				continue
			out.append({"header": section["name"], "rect": Rect2(x, y, width, _header_height(big))})
			y += _header_height(big) + LABEL_GAP
			for group: String in section["groups"]:
				out.append({"group": group, "rect": Rect2(x, y, width, _label_height(big)), "right": right})
				y += _label_height(big) + LABEL_GAP
	return out


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var font := get_theme_default_font()
	var sizes := font_sizes()
	for label in labels():
		var group: String = label["group"]
		var start := _line_start(label)
		for ends: Array in _line_ends(group, label["inputs"]):
			var hub := _hub_of(ends)
			_draw_line_to(start, hub, label["right"], group == lit)
			for input: String in ends:
				if point_of(input) != hub:
					draw_line(hub, point_of(input), GOLD if group == lit else LINE, 2.0 if group == lit else 1.2, true)
	_draw_controller()
	if lit != "":
		for binding: Array in pad.groups.get(lit, []):
			for input: String in binding:
				_fill_input(input)
	for header in headers():
		_draw_header(header["name"], header["rect"])
	for label in labels():
		var group: String = label["group"]
		var colour := _label_colour(group)
		var rect: Rect2 = label["rect"]
		var glyph := float(sizes.x)
		_draw_glyph(group, rect.position + Vector2(glyph / 2.0, sizes.x * 0.55), glyph, colour)
		draw_string(font, rect.position + Vector2(glyph + 5.0, sizes.x), PadLayout.GROUPS[group]["name"], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - glyph - 5.0, sizes.x, colour)
		var icons_top := rect.position.y + sizes.x + 4.0
		if pad.groups.get(group, []).is_empty():
			draw_string(font, Vector2(rect.position.x + glyph + 5.0, icons_top + sizes.y), "Not set", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, sizes.y, NOT_SET)
		else:
			_draw_icons(group, rect, icons_top, colour)
	_draw_menu_buttons()
	if pressed != "":
		draw_arc(point_of(pressed), 0.5 * unit(), 0.0, TAU, 32, Color.WHITE, 3.0, true)
	for input in ringed:
		var ring := Color(1.0, 1.0, 1.0, 0.4 + 0.6 * pulse)
		draw_arc(point_of(input), (0.46 + 0.1 * pulse) * unit(), 0.0, TAU, 32, ring, 2.0, true)


## A section's header: its name in a box.
func _draw_header(name: String, rect: Rect2) -> void:
	var font := get_theme_default_font()
	var big := font_sizes().x
	var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var box := Rect2(rect.position + Vector2(0.0, 1.0), Vector2(width + 12.0, rect.size.y - 2.0))
	_outline(_rounded_rect(box, 3.0), RAINBOW)
	draw_string(font, box.position + Vector2(6.0, (box.size.y + big * 0.7) / 2.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, RAINBOW)


## The menu buttons under the controller, under a header: each name, with its button's icon under it.
func _draw_menu_buttons() -> void:
	var font := get_theme_default_font()
	var sizes := font_sizes()
	var top := _to_screen(Vector2(0.0, BOTTOM)).y + 4.0
	var header_width := font.get_string_size("Menu buttons", HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x).x + 12.0
	_draw_header("Menu buttons", Rect2(size.x / 2.0 - header_width / 2.0, top, header_width, _header_height(sizes.x)))
	top += _header_height(sizes.x) + 2.0
	var span := 9.0 * unit()
	var icon := sizes.y + 5.0
	for i in MENU_BUTTONS.size():
		var name: String = MENU_BUTTONS[i][0]
		var button: String = MENU_BUTTONS[i][1]
		var x := size.x / 2.0 - span / 2.0 + span * (i + 0.5) / MENU_BUTTONS.size()
		var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.y).x
		draw_string(font, Vector2(x - width / 2.0, top + sizes.y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.y, NAMES)
		var centre := Vector2(x, top + sizes.y + 4.0 + icon / 2.0)
		if button.ends_with("_button"):
			_draw_pill_icon(button, centre, icon, RAINBOW)
		else:
			draw_icon(button, centre, icon, RAINBOW)


## Where a label's lines start: level with its name. On the left, just after the name; on the right, just before
## the label.
func _line_start(label: Dictionary) -> Vector2:
	var rect: Rect2 = label["rect"]
	var sizes := font_sizes()
	var y := rect.position.y + sizes.x * 0.6
	if label["right"]:
		return Vector2(rect.position.x - GAP, y)
	var name: String = PadLayout.GROUPS[label["group"]]["name"]
	var width := get_theme_default_font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x).x
	return Vector2(minf(rect.position.x + sizes.x + 5.0 + width + GAP, rect.end.x), y)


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


## The points of a line from a label to a button. See the top of this file.
func trace(start: Vector2, end: Vector2, right: bool) -> PackedVector2Array:
	var u := unit()
	var toward := -1.0 if right else 1.0
	var middle := _to_screen(Vector2.ZERO)
	var gap_end := middle.x - toward * (SIDE_BOTTOM.x + 0.25) * u
	var far := (end.x - middle.x) * toward > 0.3 * u
	var lane := end.y
	if far:
		lane = _to_screen(Vector2(0.0, TOP - 0.1 if end.y < _to_screen(Vector2(0.0, 0.7)).y else BODY_BOTTOM - 0.14)).y
	var bend_x := gap_end - toward * absf(lane - start.y)
	if (bend_x - start.x) * toward < 0.0:
		bend_x = start.x
	var out := PackedVector2Array([start, Vector2(bend_x, start.y), Vector2(gap_end, lane)])
	if far:
		out.append(Vector2(end.x - toward * absf(end.y - lane), lane))
	out.append(end)
	return out


## A line from a label to a button, faint white, or gold for the lit group.
func _draw_line_to(start: Vector2, end: Vector2, right: bool, is_lit: bool) -> void:
	draw_polyline(trace(start, end, right), GOLD if is_lit else LINE, 2.0 if is_lit else 1.2, true)


## A small picture of what a group does, size pixels high, centred on centre. Strafing is a square with arrows,
## looking an eye with arrows, rolling a round arrow, forward and back a double arrow, the afterburner two chevrons,
## firing three bolts, colour two rings, and the view an eye in a frame.
func _draw_glyph(group: String, centre: Vector2, size_px: float, colour: Color) -> void:
	var r := size_px / 2.0
	match group:
		"strafe_x", "strafe_y":
			var way := Vector2.RIGHT if group == "strafe_x" else Vector2.DOWN
			_outline(_rounded_rect(Rect2(centre - Vector2(r, r) * 0.32, Vector2(r, r) * 0.64), r * 0.1), colour)
			_outline(_triangle(centre + way * r * 0.72, way, r * 0.26), colour)
			_outline(_triangle(centre - way * r * 0.72, -way, r * 0.26), colour)
		"look_x", "look_y":
			var way := Vector2.RIGHT if group == "look_x" else Vector2.DOWN
			draw_arc(centre, r * 0.36, 0.0, TAU, 16, colour, 1.2, true)
			draw_circle(centre, r * 0.1, colour)
			_outline(_triangle(centre + way * r * 0.76, way, r * 0.24), colour)
			_outline(_triangle(centre - way * r * 0.76, -way, r * 0.24), colour)
		"roll":
			draw_arc(centre, r * 0.7, deg_to_rad(-60.0), deg_to_rad(220.0), 20, colour, 1.3, true)
			var tip := centre + Vector2.from_angle(deg_to_rad(-60.0)) * r * 0.7
			_outline(_triangle(tip, Vector2.from_angle(deg_to_rad(-150.0)), r * 0.3), colour)
		"move":
			draw_line(centre + Vector2(0.0, -r * 0.55), centre + Vector2(0.0, r * 0.55), colour, 1.3, true)
			_outline(_triangle(centre + Vector2(0.0, -r * 0.7), Vector2.UP, r * 0.3), colour)
			_outline(_triangle(centre + Vector2(0.0, r * 0.7), Vector2.DOWN, r * 0.3), colour)
		"afterburner":
			for dx in [-0.35, 0.25]:
				draw_polyline(PackedVector2Array([centre + Vector2(dx - 0.25, -0.6) * r, centre + Vector2(dx + 0.25, 0.0) * r, centre + Vector2(dx - 0.25, 0.6) * r]), colour, 1.4, true)
		"fire":
			for i in 3:
				var x := (-0.85 + i * 0.62) * r
				draw_line(centre + Vector2(x, 0.0), centre + Vector2(x + 0.38 * r, 0.0), colour, 1.6, true)
		"hue":
			draw_arc(centre + Vector2(-r * 0.25, 0.0), r * 0.5, 0.0, TAU, 18, colour, 1.2, true)
			draw_arc(centre + Vector2(r * 0.25, 0.0), r * 0.5, 0.0, TAU, 18, colour, 1.2, true)
		"view":
			_outline(_rounded_rect(Rect2(centre - Vector2(r * 0.9, r * 0.65), Vector2(r * 1.8, r * 1.3)), r * 0.2), colour)
			draw_arc(centre, r * 0.28, 0.0, TAU, 14, colour, 1.2, true)


## The icons of a group's buttons, in action order: "/" between the two of a pair, "," between bindings.
func _draw_icons(group: String, rect: Rect2, top: float, colour: Color) -> void:
	var font := get_theme_default_font()
	var small := font_sizes().y
	var icon := small + 5.0
	var parts: Array = []
	var bindings: Array = pad.groups[group].filter(func(binding: Array) -> bool: return binding.all(is_drawn))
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
	var x := rect.position.x + font_sizes().x + 5.0
	for i in parts.size():
		var part: String = parts[i]
		if part.contains(" "):
			draw_string(font, Vector2(x, top + icon * 0.8), part, HORIZONTAL_ALIGNMENT_LEFT, -1, small, NAMES)
		else:
			draw_icon(part, Vector2(x + widths[i] / 2.0, top + icon / 2.0), icon, colour)
		x += widths[i]


## How wide an input's icon is, for its height. A trigger has its letter beside it, and a bumper is wide.
static func _icon_width(input: String) -> float:
	if input in ["lt", "rt"]:
		return 1.75
	if input in ["lb", "rb"]:
		return 1.6
	return 1.15


## A small picture of one input, size pixels high, centred on centre. A D-pad direction is a triangle in a rounded
## square, and a face button a triangle in a circle. A bumper is a bump like the controller's edge, and a trigger is a
## trigger seen from the side, with L or R. A stick direction is a circle with L or R and a triangle at its edge, and
## a stick click a circle with L or R in three rings.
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
				var bump := _mirrored(Array(_bump_shape(BUMPER)), at.x < 0.0)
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


## The controller in outline: the body, the triggers and bumpers, the D-pad, the face buttons, the sticks, Back and
## Start.
func _draw_controller() -> void:
	var u := unit()
	_outline(_on_screen(_smoothed(_body(), 3)), RAINBOW)
	for left in [false, true]:
		_outline(_on_screen(_mirrored(Array(_bump_shape(TRIGGER)), left)), RAINBOW)
		_outline(_on_screen(_mirrored(Array(_bump_shape(BUMPER)), left)), RAINBOW)
	for stick in ["left_stick", "right_stick"]:
		var middle := _to_screen(_middle_of(stick))
		draw_arc(middle, STICK_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
		draw_arc(middle, 0.45 * u, 0.0, TAU, 32, RAINBOW, 1.6, true)
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_outline(_stick_arrow(middle, way), RAINBOW)
	var dpad := _to_screen(_middle_of("dpad"))
	draw_arc(dpad, DPAD_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	_outline(_cross(dpad), RAINBOW)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_outline(_triangle(dpad + way * DPAD_OUT * u, way, 0.17 * u), RAINBOW)
	var face := _to_screen(_middle_of("face"))
	draw_arc(face, FACE_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_arc(face + way * FACE_OUT * u, FACE_BUTTON * u, 0.0, TAU, 28, RAINBOW, 1.4, true)
		_outline(_triangle(face + way * FACE_OUT * u, way, 0.14 * u), RAINBOW)
	# Back and Start, which are the same for everyone.
	for side in [-1.0, 1.0]:
		var centre := _to_screen(Vector2(PILL.x * side, PILL.y))
		var half := PILL_SIZE * u / 2.0
		_outline(_rounded_rect(Rect2(centre - half, half * 2.0), half.y), RAINBOW)


## A small picture of Back or Start, for the menu buttons: a pill, with two squares for Back and three lines for Start.
func _draw_pill_icon(button: String, centre: Vector2, size_px: float, colour: Color) -> void:
	var half := Vector2(size_px * 0.62, size_px * 0.36)
	_outline(_rounded_rect(Rect2(centre - half, half * 2.0), half.y), colour)
	var r := size_px / 2.0
	if button == "back_button":
		for dx in [-0.12, 0.12]:
			_outline(_rounded_rect(Rect2(centre + Vector2(dx - 0.16, -0.2 + dx) * r, Vector2(0.32, 0.32) * r), 1.0), colour)
	else:
		for dy in [-0.2, 0.0, 0.2]:
			draw_line(centre + Vector2(-0.3, dy) * r, centre + Vector2(0.3, dy) * r, colour, 1.0, true)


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
			var shape := _bump_shape(BUMPER) if input.ends_with("b") else _bump_shape(TRIGGER)
			draw_colored_polygon(_on_screen(_mirrored(Array(shape), at.x < 0.0)), fill)
		"left_stick", "right_stick":
			if way == Vector2.ZERO:
				draw_circle(_to_screen(middle), 0.45 * u, fill)
			else:
				draw_colored_polygon(_stick_arrow(_to_screen(middle), way), fill)
		"face":
			draw_circle(point_of(input), FACE_BUTTON * u, fill)
		"dpad":
			var side := way.orthogonal() * 0.25
			var reach := 0.84
			draw_colored_polygon(_on_screen([middle + way * 0.25 - side, middle + way * 0.25 + side, middle + way * reach + side, middle + way * reach - side]), fill)


## The dome's outline: the top half of its ellipse, then down the right side, along the flat bottom, and up the left
## side. Its corners are rounded off when it is drawn.
func _body() -> Array:
	var out: Array = []
	for step in 61:
		out.append(_on_dome(lerpf(-180.0, 0.0, step / 60.0)))
	var bottom_corner := Vector2(SIDE_BOTTOM.x - 0.4, BODY_BOTTOM)
	out.append_array([SIDE_BOTTOM, Vector2(SIDE_BOTTOM.x - 0.05, BODY_BOTTOM - 0.4), bottom_corner])
	out.append_array([Vector2(-bottom_corner.x, BODY_BOTTOM), Vector2(-SIDE_BOTTOM.x + 0.05, BODY_BOTTOM - 0.4), Vector2(-SIDE_BOTTOM.x, SIDE_BOTTOM.y)])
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


## The outline of a stick's arrow, near the edge of its ring.
func _stick_arrow(middle: Vector2, way: Vector2) -> PackedVector2Array:
	var u := unit()
	return _triangle(middle + way * STICK_OUT * u, way, 0.15 * u)


## The D-pad's cross, as a closed outline.
func _cross(middle: Vector2) -> PackedVector2Array:
	var u := unit()
	var w := 0.25
	var reach := 0.84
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
