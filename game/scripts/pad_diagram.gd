class_name PadDiagram
extends Control
## A picture of a player's controller layout: an abstract controller, with a label for each group of actions,
## and lines from each label to its buttons.
##
## Everything is drawn in outline, in a rainbow shimmer that slides across the screen, as the grid's does: see
## pad_rainbow.gdshader. The body has a round top, straight sides that slope out, snub bottom corners, and a flat
## bottom. Each bumper is a band along the body's edge at a top corner. Each trigger stands up behind its bumper, with
## a flat top and an upright outer side. The D-pad and the face buttons sit high on the left and right, and the
## sticks sit below them, nearer the middle. Back and Start are small bullets between them, pointing left and right. A
## triangle in each button points its way. The back paddles are not drawn, and neither are their lines or icons: few
## controllers have them.
##
## The labels are in sections: Movement on the left, Actions and View on the right, and the menu buttons, which are
## the same for everyone, under the controller. Each label has a small picture of its action before its name, and
## under the name, small icons of its buttons in action order, so that the player sees which button of a pair does
## what. Icons have no letters for the face buttons, which have other letters on each controller.
##
## Each line runs as a trace on a circuit board does: see PadRoutes. The lines are in front of each other in the
## order of their labels, top to bottom, then left to right. Where a line crosses one in front of it, it stops a few
## pixels short on each side, with a short cap across its end, so that crossing lines never touch.
##
## While a player changes buttons, the chosen group's label and lines are gold and in front, and its buttons are
## filled. The buttons that would finish a pair have rings, and the groups that changed in a swap flash.

## How far the labels are from each other, and from the controller, in pixels.
const GAP := 6.0
## The least room between a column of labels and the edge of the picture, in pixels.
const EDGE := 14.0
## The least room between a column of labels and the controller, for the lines, in units.
const LINE_ROOM := 1.6
## How far the controller reaches out from its middle, each way, in units.
const HALF_WIDTH := 5.45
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

## The sections of labels, in order down each side. Every group is in one. "invert_y" and "invert_x" are not groups:
## they are the switches that turn look round, each a label with a box that is ticked when it is on. See TOGGLES.
const SECTIONS := [
	{"name": "Movement", "right": false, "groups": ["strafe_x", "strafe_y", "look_x", "look_y", "invert_y", "invert_x", "roll", "move", "afterburner"]},
	{"name": "Actions", "right": true, "groups": ["fire", "hue"]},
	{"name": "View", "right": true, "groups": ["view"]},
]
## The switches among the labels, and their names.
const TOGGLES := {"invert_y": "Invert look up / down", "invert_x": "Invert look left / right"}
## The button under the controller that puts the starter layout back. The player comes to it last.
const RESTORE := "restore"
## The menu buttons, which are the same for every player: [name, button]. "back_button" and "start_button" are the
## small pills in the middle of the controller.
const MENU_BUTTONS := [["Next layout", "back_button"], ["Confirm", "bottom"], ["Back", "right"], ["Menu", "start_button"]]

## The body's outline: the right half's corners, from the top middle round to the bottom middle, each as (x, y,
## radius) in units of PadLayout.INPUTS. Each corner is rounded off with its radius. The left half mirrors the right.
const BODY_CORNERS: Array[Vector3] = [Vector3(0.0, -2.95, 7.0), Vector3(2.75, -2.62, 1.7), Vector3(5.4, 1.8, 0.3), Vector3(4.42, 3.08, 0.3)]
## The right bumper: a band along the body's edge, from BUMPER_FROM_X along the top to BUMPER_TO_Y down the side,
## BUMPER_DEPTH thick. The left one mirrors it.
const BUMPER_FROM_X := 1.25
const BUMPER_TO_Y := -0.5
const BUMPER_DEPTH := 0.42
## The right trigger's corners, as (x, y, radius): a flat top and an upright outer side. It stands behind the bumper,
## so only the part outside the bumper and the body shows.
const TRIGGER_CORNERS: Array[Vector3] = [Vector3(1.8, -3.22, 0.1), Vector3(3.7, -3.22, 0.3), Vector3(3.7, -1.2, 0.1), Vector3(2.4, -2.4, 0.0)]
## Where each cluster's middle is drawn.
const MIDDLES := {
	"dpad": Vector2(-2.6, -0.4), "face": Vector2(2.6, -0.4), "left_stick": Vector2(-1.45, 1.65), "right_stick": Vector2(1.45, 1.65),
}
## The picture's top and bottom, in units, and the room under the controller for the menu buttons.
const TOP := -3.5
const BOTTOM := 3.2
const MENU_ROOM := 2.4
const DPAD_RADIUS := 1.05
const FACE_RADIUS := 1.1
const STICK_RADIUS := 0.95
## How far a face button, a D-pad arrow, and a stick arrow are from the middle of their cluster.
const FACE_OUT := 0.67
const DPAD_OUT := 0.57
const STICK_OUT := 0.78
const FACE_BUTTON := 0.29
## Back and Start: where the right one is, and its size.
const PILL := Vector2(0.82, -1.6)
const PILL_SIZE := Vector2(0.62, 0.34)
## The cells of the grid that the lines are laid out on, in units. See PadRoutes.
const ROUTE_CELL := 0.17
## Where a line crosses one in front of it: how far it stops short of that line on each side, and how far its cap
## reaches each way along that line, in pixels.
const CROSS_GAP := 4.0
const CAP := 3.0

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
## The lines, laid out for a size and layout: {group: [lines]}, each line from a button to its label or to the
## label's line, in pixels. _route_order lists the groups front first. See routes().
var _routes := {}
var _route_order: Array[String] = []
var _routes_key := ""
## Lines laid out before, by layout key, so that a picture that opens again, or another player's picture of the same
## layout, does not lay them out again.
static var _laid_out := {}
## The task that lays out the lines in the background, or -1.
var _task := -1
## The body, bumper, and trigger outlines, in units, worked out once.
static var _shapes := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var shimmer := ShaderMaterial.new()
	shimmer.shader = preload("res://shaders/pad_rainbow.gdshader")
	material = shimmer


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## The short name of an input on a kind of controller, to fit in a label: "RT", "LS up", "D-pad left", "P1".
static func short_name(input: String, for_kind: String) -> String:
	if input.begins_with("paddle"):
		return "P" + input.trim_prefix("paddle")
	if input.begins_with("ls_") or input.begins_with("rs_"):
		return "%s %s" % [input.left(2).to_upper(), input.substr(3)]
	if input == "l3" or input == "r3":
		return "%sS click" % input.left(1).to_upper()
	return Controls.input_name(input, for_kind)


## How much width the picture keeps for each column of labels, in pixels: the controller gets the rest.
func label_width() -> float:
	return size.x * 0.22


## The name on a label: a group's, or a switch's.
static func name_of(place: String) -> String:
	return TOGGLES[place] if TOGGLES.has(place) else PadLayout.GROUPS[place]["name"]


## Every place on the picture, in the order that the player goes through them: the left column, top to bottom, then
## the right column, then the button that restores the starter layout.
static func places() -> Array[String]:
	var out: Array[String] = []
	for right: bool in [false, true]:
		for section: Dictionary in SECTIONS:
			if section["right"] == right:
				out.append_array(section["groups"])
	out.append(RESTORE)
	return out


## How wide a column of labels is: its widest header, name, or row of icons, in pixels.
func _block_width(right: bool) -> float:
	var font := get_theme_default_font()
	var big := font_sizes().x
	var widest := 0.0
	for section: Dictionary in SECTIONS:
		if section["right"] != right:
			continue
		widest = maxf(widest, font.get_string_size(section["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 12.0)
		for group: String in section["groups"]:
			var name := font.get_string_size(name_of(group), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			var icons := 0.0
			for part: Array in _icon_parts(group):
				icons += part[1]
			widest = maxf(widest, big + 5.0 + maxf(name, icons))
	return ceilf(widest)


## Where the left and right columns of labels start, in pixels. Each column is in the middle of the room between the
## controller and its edge of the picture. Then both move out from the controller by the same amount, so that they
## are as far from it as each other, with room for the lines, but never nearer the edge than EDGE.
func _block_x() -> Vector2:
	var u := unit()
	var near_left := size.x / 2.0 - HALF_WIDTH * u
	var near_right := size.x / 2.0 + HALF_WIDTH * u
	var left_width := _block_width(false)
	var right_width := _block_width(true)
	var gap := maxf(maxf((near_left - left_width) / 2.0, (size.x - near_right - right_width) / 2.0), LINE_ROOM * u)
	gap = minf(gap, minf(near_left - left_width - EDGE, size.x - EDGE - right_width - near_right))
	gap = maxf(gap, 0.0)
	return Vector2(near_left - gap - left_width, near_right + gap)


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
				var band := bumper_shape(left)
				var middle := band.size() / 4
				return _to_screen((band[middle] + band[band.size() - 1 - middle]) / 2.0)
			return _to_screen(_centroid(trigger_shape(left)))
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


## The body's outline, in units: a closed curve, with a point every 0.05 units, from the top middle, clockwise.
static func body_outline() -> PackedVector2Array:
	if not _shapes.has("body"):
		var corners: Array[Vector3] = BODY_CORNERS.duplicate()
		for i in range(BODY_CORNERS.size() - 1, -1, -1):
			if BODY_CORNERS[i].x > 0.0:
				corners.append(Vector3(-BODY_CORNERS[i].x, BODY_CORNERS[i].y, BODY_CORNERS[i].z))
		_shapes["body"] = _resampled(_rounded(corners), 0.05)
	return _shapes["body"]


## A bumper, in units: a band along the body's edge, as a closed outline.
static func bumper_shape(left: bool) -> PackedVector2Array:
	var key := "bumper %s" % left
	if not _shapes.has(key):
		var body := body_outline()
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for i in body.size():
			var p := body[i]
			if p.x >= BUMPER_FROM_X and p.y <= BUMPER_TO_Y:
				var along := body[(i + 2) % body.size()] - body[i - 2]
				inner.append(p)
				outer.append(p + Vector2(along.y, -along.x).normalized() * BUMPER_DEPTH)
		outer.reverse()
		inner.append_array(outer)
		_shapes[key] = _mirrored_points(inner, left)
	return _shapes[key]


## The part of a trigger that shows, in units: what is outside the bumper and the body, as a closed outline.
static func trigger_shape(left: bool) -> PackedVector2Array:
	var key := "trigger %s" % left
	if not _shapes.has(key):
		var shown := _rounded(TRIGGER_CORNERS)
		for cover in [bumper_shape(false), body_outline()]:
			var largest := PackedVector2Array()
			for piece in Geometry2D.clip_polygons(shown, cover):
				if absf(_area(piece)) > absf(_area(largest)):
					largest = piece
			shown = largest
		_shapes[key] = _mirrored_points(shown, left)
	return _shapes[key]


## A closed polygon, with each corner (x, y, radius) rounded off with its radius.
static func _rounded(corners: Array[Vector3], steps := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := corners.size()
	for i in count:
		var before := Vector2(corners[i - 1].x, corners[i - 1].y)
		var at := Vector2(corners[i].x, corners[i].y)
		var after := Vector2(corners[(i + 1) % count].x, corners[(i + 1) % count].y)
		var to_before := (before - at).normalized()
		var to_after := (after - at).normalized()
		var angle := acos(clampf(to_before.dot(to_after), -1.0, 1.0))
		if corners[i].z <= 0.0 or angle > PI - 0.001:
			out.append(at)
			continue
		var reach := minf(corners[i].z / tan(angle / 2.0), minf(at.distance_to(before), at.distance_to(after)) / 2.0)
		var radius := reach * tan(angle / 2.0)
		var middle := at + (to_before + to_after).normalized() * radius / sin(angle / 2.0)
		var start := at + to_before * reach
		var end := at + to_after * reach
		var from_angle := (start - middle).angle()
		var turn := wrapf((end - middle).angle() - from_angle, -PI, PI)
		for step in steps + 1:
			out.append(middle + Vector2.from_angle(from_angle + turn * step / steps) * radius)
	return out


## A closed curve with its points about step apart.
static func _resampled(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var pieces := maxi(int(a.distance_to(b) / step), 1)
		for k in pieces:
			out.append(a.lerp(b, float(k) / pieces))
	return out


## The area of a polygon, positive or negative by the way round it goes.
static func _area(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in points.size():
		total += points[i].cross(points[(i + 1) % points.size()])
	return total / 2.0


static func _centroid(points: PackedVector2Array) -> Vector2:
	var area := _area(points)
	if absf(area) < 0.0001:
		return points[0]
	var total := Vector2.ZERO
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		total += (a + b) * a.cross(b)
	return total / (6.0 * area)


static func _mirrored_points(points: PackedVector2Array, left: bool) -> PackedVector2Array:
	if not left:
		return points
	var out := PackedVector2Array()
	for p in points:
		out.append(Vector2(-p.x, p.y))
	return out


## Back or Start: a bullet, round at the end that points along way, 1 for right and -1 for left.
static func _bullet(centre: Vector2, half: Vector2, way: float) -> PackedVector2Array:
	var round_end := centre.x + half.x * way
	var flat_end := centre.x - half.x * way
	var corners: Array[Vector3] = [
		Vector3(round_end, centre.y - half.y, half.y), Vector3(round_end, centre.y + half.y, half.y),
		Vector3(flat_end, centre.y + half.y, half.y * 0.3), Vector3(flat_end, centre.y - half.y, half.y * 0.3),
	]
	return _rounded(corners)


func _to_screen(at: Vector2) -> Vector2:
	var middle := (TOP + BOTTOM + MENU_ROOM) / 2.0
	return Vector2(size.x / 2.0, size.y / 2.0 - middle * unit()) + at * unit()


## The font sizes of a label's name line and its buttons line. They shrink so that the longest column fits.
func font_sizes() -> Vector2i:
	var big := clampi(roundi(unit() * 0.42), 10, 18)
	while big > 8 and _column_height(big) > size.y:
		big -= 1
	return Vector2i(big, maxi(big - 3, 7))


## How tall a label is, for a name size: with its row of icons, or for a switch, without.
static func _label_height(big: int, toggle := false) -> float:
	return big + 6.0 if toggle else big + 4.0 + maxi(big - 3, 7) + 5.0


## How tall a section's labels are, with the gaps after them.
static func _section_height(section: Dictionary, big: int) -> float:
	var total := 0.0
	for group: String in section["groups"]:
		total += _label_height(big, TOGGLES.has(group)) + LABEL_GAP
	return total


static func _header_height(big: int) -> float:
	return big + 10.0


## How tall the tallest column of labels is, for a name size.
func _column_height(big: int) -> float:
	var tallest := 0.0
	for right: bool in [false, true]:
		var height := 0.0
		for section: Dictionary in SECTIONS:
			if section["right"] == right:
				height += _header_height(big) + LABEL_GAP + _section_height(section, big)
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
		if entry.has("group") and not TOGGLES.has(entry["group"]):
			var group: String = entry["group"]
			var inputs: Array = []
			for binding: Array in pad.groups.get(group, []):
				for input: String in binding:
					if is_drawn(input) and not input in inputs:
						inputs.append(input)
			out.append({"group": group, "inputs": inputs, "rect": entry["rect"], "right": entry["right"]})
	return out


## Where the switches go: a list of {group, rect}, with group the switch's name in TOGGLES.
func toggles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in _column_layout():
		if entry.has("group") and TOGGLES.has(entry["group"]):
			out.append(entry)
	return out


## The headers and labels of both columns, top to bottom: each {header, rect} or {group, rect, right}. Each column is
## in the middle of the picture, from top to bottom, and across as _block_x() places it.
func _column_layout() -> Array[Dictionary]:
	var big := font_sizes().x
	var block_x := _block_x()
	var out: Array[Dictionary] = []
	for right: bool in [false, true]:
		var width := _block_width(right)
		var x := block_x.y if right else block_x.x
		var height := 0.0
		for section: Dictionary in SECTIONS:
			if section["right"] == right:
				height += _header_height(big) + LABEL_GAP + _section_height(section, big)
		var y := maxf((size.y - height) / 2.0, 0.0)
		for section: Dictionary in SECTIONS:
			if section["right"] != right:
				continue
			out.append({"header": section["name"], "rect": Rect2(x, y, width, _header_height(big))})
			y += _header_height(big) + LABEL_GAP
			for group: String in section["groups"]:
				var tall := _label_height(big, TOGGLES.has(group))
				out.append({"group": group, "rect": Rect2(x, y, width, tall), "right": right})
				y += tall + LABEL_GAP
	return out


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var font := get_theme_default_font()
	var sizes := font_sizes()
	_draw_lines()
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
		draw_string(font, rect.position + Vector2(glyph + 5.0, sizes.x), name_of(group), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - glyph - 5.0, sizes.x, colour)
		var icons_top := rect.position.y + sizes.x + 4.0
		if pad.groups.get(group, []).is_empty():
			draw_string(font, Vector2(rect.position.x + glyph + 5.0, icons_top + sizes.y), "Not set", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, sizes.y, NOT_SET)
		else:
			_draw_icons(group, rect, icons_top, colour)
	for toggle in toggles():
		_draw_toggle(toggle["group"], toggle["rect"])
	_draw_menu_buttons()
	_draw_restore()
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


## A switch's label: a box, ticked when the switch is on, and its name. It has no row of icons, so it is shorter.
func _draw_toggle(toggle: String, rect: Rect2) -> void:
	var font := get_theme_default_font()
	var sizes := font_sizes()
	var colour := _label_colour(toggle)
	var glyph := float(sizes.x)
	var on: bool = pad.invert_y if toggle == "invert_y" else pad.invert_x
	var box := Rect2(rect.position + Vector2(glyph * 0.12, sizes.x * 0.55 - glyph * 0.38), Vector2.ONE * glyph * 0.76)
	_outline(_rounded_rect(box, glyph * 0.12), colour)
	if on:
		var c := box.get_center()
		var r := box.size.x / 2.0
		draw_polyline(PackedVector2Array([c + Vector2(-0.55, 0.0) * r, c + Vector2(-0.15, 0.45) * r, c + Vector2(0.6, -0.5) * r]), colour, 1.6, true)
	draw_string(font, rect.position + Vector2(glyph + 5.0, sizes.x), name_of(toggle), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - glyph - 5.0, sizes.x, colour)


## The button that restores the starter layout: in the middle, at the bottom of the picture.
func _draw_restore() -> void:
	var font := get_theme_default_font()
	var big := font_sizes().x
	var name := "Restore defaults"
	var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 12.0
	var rect := Rect2(size.x / 2.0 - width / 2.0, size.y - _header_height(big) - 2.0, width, _header_height(big))
	var colour := _label_colour(RESTORE)
	_outline(_rounded_rect(rect, 3.0), colour)
	draw_string(font, rect.position + Vector2(6.0, (rect.size.y + big * 0.7) / 2.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, colour)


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


## The lines: {group: [lines]}, in pixels. When the size or the layout changes, new lines are laid out in the
## background, and the picture keeps its old lines until they are ready. See lay_out().
func routes() -> Dictionary:
	var key := _layout_key()
	if key != _routes_key and _laid_out.has(key):
		_finish(key, _laid_out[key])
	if key != _routes_key and _task == -1:
		var plan := _plan()
		_task = WorkerThreadPool.add_task(func() -> void:
			var done := lay_out(plan)
			_finish.call_deferred(key, done))
	return _routes


## Lays out the lines now, and keeps them: for tests and screenshots.
func routes_now() -> Dictionary:
	_finish(_layout_key(), lay_out(_plan()))
	return _routes


func _layout_key() -> String:
	return "%s %s" % [size, pad.groups]


func _finish(key: String, done: Dictionary) -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_routes_key = key
	if _laid_out.size() > 32:
		_laid_out.clear()
	_laid_out[key] = done
	_routes = done["routes"]
	_route_order.assign(done["order"])
	queue_redraw()


## What the lines are laid out from: the grid, with the buttons marked, and for each label in order, front first,
## where its line starts and the buttons it goes to.
func _plan() -> Dictionary:
	var block_x := _block_x()
	var left_edge := block_x.x + _block_width(false) + GAP
	var top := maxf(_to_screen(Vector2(0.0, TOP)).y - 0.3 * unit(), 0.0)
	var bounds := Rect2(left_edge, top, block_x.y - GAP - left_edge, _to_screen(Vector2(0.0, BOTTOM)).y - top)
	var plan := {"grid": null, "labels": []}
	if bounds.size.x < 10.0 or bounds.size.y < 10.0:
		return plan
	var grid := PadRoutes.new(bounds, ROUTE_CELL * unit())
	_add_obstacles(grid)
	plan["grid"] = grid
	var order := labels()
	order.sort_custom(_in_front)
	for label: Dictionary in order:
		var right: bool = label["right"]
		var inputs := _line_ends(label["group"], right)
		var ends: Array = []
		for input: String in inputs:
			ends.append({"input": input, "cluster": PadLayout.INPUTS[input]["cluster"], "point": point_of(input)})
		var start := _line_start(label)
		plan["labels"].append({
			"group": label["group"], "start": start, "ends": ends,
			"edge": Vector2(bounds.end.x if right else bounds.position.x, start.y),
			"toward": PadRoutes.RIGHT if right else PadRoutes.LEFT,
		})
	return plan


## The buttons that a label's lines go to: for each binding, the button nearest the label's side, as a pair's
## buttons sit next to each other. The first has the line to the label, and the others join it.
func _line_ends(group: String, right: bool) -> Array:
	var out: Array = []
	for binding: Array in pad.groups.get(group, []):
		var nearest := ""
		for input: String in binding:
			if is_drawn(input) and (nearest == "" or (point_of(input).x > point_of(nearest).x) == right):
				nearest = input
		if nearest != "" and not nearest in out:
			out.append(nearest)
	out.sort_custom(func(a: String, b: String) -> bool: return (point_of(a).x > point_of(b).x) == right)
	return out


## Lays out the lines of a plan: {routes: {group: [lines]}, order: groups front first}. Each label's lines are laid
## out in the order of the labels, top to bottom, then left to right, so that the first is in front.
static func lay_out(plan: Dictionary) -> Dictionary:
	var out := {"routes": {}, "order": []}
	var grid: PadRoutes = plan["grid"]
	if grid == null:
		return out
	for i in plan["labels"].size():
		var label: Dictionary = plan["labels"][i]
		var lines := grid.lay(i, label["edge"], label["toward"], label["ends"])
		# The first line runs on, level, to where it leaves the label.
		if not lines.is_empty() and lines[0][-1].distance_to(label["start"]) > 0.5:
			var first := lines[0]
			first.append(label["start"])
			lines[0] = first
		out["routes"][label["group"]] = lines
		out["order"].append(label["group"])
	return out


## True when label a's lines go in front of label b's: a higher label, or the left one of two at one height.
static func _in_front(a: Dictionary, b: Dictionary) -> bool:
	var a_top: float = a["rect"].position.y
	var b_top: float = b["rect"].position.y
	if absf(a_top - b_top) > 0.5:
		return a_top < b_top
	return not a["right"] and b["right"]


## Marks the buttons and clusters on the grid that the lines are laid out on, a little bigger than they are drawn, so
## that lines keep clear of them.
func _add_obstacles(grid: PadRoutes) -> void:
	var u := unit()
	var margin := 0.1
	for input: String in PadLayout.INPUTS:
		if not is_drawn(input):
			continue
		var cluster: String = PadLayout.INPUTS[input]["cluster"]
		var at := point_of(input)
		var way := way_in_cluster(input)
		match cluster:
			"shoulders":
				var left: bool = PadLayout.INPUTS[input]["at"].x < 0.0
				var shape := bumper_shape(left) if input.ends_with("b") else trigger_shape(left)
				for grown in Geometry2D.offset_polygon(_on_screen(shape), margin * u):
					grid.add_button(grown, input)
			"face":
				grid.add_button(_circle(at, (FACE_BUTTON + margin) * u), input)
			"dpad":
				var middle := _to_screen(_middle_of(cluster))
				var side := way.orthogonal() * (0.25 + margin) * u
				grid.add_button(PackedVector2Array([middle + way * 0.25 * u - side, middle + way * 0.25 * u + side, middle + way * (0.84 + margin) * u + side, middle + way * (0.84 + margin) * u - side]), input)
			_:
				grid.add_button(_circle(at, (0.45 if way == Vector2.ZERO else 0.17 + margin) * u + margin * u), input)
	for side in [-1.0, 1.0]:
		var centre := _to_screen(Vector2(PILL.x * side, PILL.y))
		grid.add_button(_circle(centre, (PILL_SIZE.x / 2.0 + margin) * u), "back_button" if side < 0.0 else "start_button")
	grid.add_edge(_on_screen(body_outline()))
	for cluster: String in MIDDLES:
		var radius: float = {"dpad": DPAD_RADIUS, "face": FACE_RADIUS}.get(cluster, STICK_RADIUS)
		grid.add_cluster(_circle(_to_screen(MIDDLES[cluster]), (radius + margin) * u), cluster)


static func _circle(centre: Vector2, radius: float, steps := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for step in steps:
		out.append(centre + Vector2.from_angle(TAU * step / steps) * radius)
	return out


## A label's colour: gold while its group is lit, flashing gold after a swap, and the rainbow otherwise.
func _label_colour(group: String) -> Color:
	if group == lit:
		return GOLD
	if group in flashing:
		return GOLD if pulse > 0.5 else Color.WHITE
	return RAINBOW


## Draws the lines, back first: the lit group's lines are in front of all the others. Where a line crosses one in
## front of it, it stops short on each side, with a cap.
func _draw_lines() -> void:
	var all := routes()
	if all.is_empty():
		return
	var order: Array[String] = _route_order.duplicate()
	if lit in order:
		order.erase(lit)
		order.push_front(lit)
	for i in range(order.size() - 1, -1, -1):
		var group := order[i]
		var in_front: Array[PackedVector2Array] = []
		for j in i:
			in_front.append_array(all.get(order[j], []))
		var colour := GOLD if group == lit else LINE
		var width := 2.0 if group == lit else 1.2
		for line: PackedVector2Array in all.get(group, []):
			_draw_trace(_trimmed(line, _button_reach(line[0])), in_front, colour, width)


## How far a line starts from the middle of its button: at the button's edge.
func _button_reach(at: Vector2) -> float:
	var u := unit()
	for input: String in PadLayout.INPUTS:
		if is_drawn(input) and point_of(input).distance_to(at) < 0.5:
			var cluster: String = PadLayout.INPUTS[input]["cluster"]
			if cluster == "face":
				return FACE_BUTTON * u
			if cluster == "dpad":
				return 0.22 * u
			if cluster.ends_with("stick"):
				return (0.45 if way_in_cluster(input) == Vector2.ZERO else 0.15) * u
	return 0.0


## A line with its first length pixels taken off.
static func _trimmed(line: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := line.duplicate()
	while length > 0.0 and out.size() > 1:
		var part := out[0].distance_to(out[1])
		if part > length:
			out[0] = out[0].move_toward(out[1], length)
			break
		length -= part
		out.remove_at(0)
	return out


## Draws one line, with gaps and caps where it crosses the lines in front of it.
func _draw_trace(line: PackedVector2Array, in_front: Array[PackedVector2Array], colour: Color, width: float) -> void:
	var run := PackedVector2Array()
	if line.size() > 0:
		run.append(line[0])
	for s in line.size() - 1:
		var a := line[s]
		var b := line[s + 1]
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var way := (b - a) / length
		# Each crossing, as [distance along this part, the way of the line in front].
		var cuts: Array = []
		for front in in_front:
			for k in front.size() - 1:
				var meets: Variant = Geometry2D.segment_intersects_segment(a, b, front[k], front[k + 1])
				if meets != null:
					cuts.append([a.distance_to(meets), (front[k + 1] - front[k]).normalized()])
		cuts.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var from := 0.0
		for crossing: Array in cuts:
			var cut: float = crossing[0]
			# The cap lies along the line in front, so the two ends look like they pass under it.
			var cap: Vector2 = crossing[1] * CAP
			# How far to stop short along this part, so that the gap is CROSS_GAP from the line in front.
			var gap := CROSS_GAP / maxf(absf(way.cross(crossing[1])), 0.3)
			var stop := cut - gap
			if stop > from:
				if run.is_empty():
					run.append(a + way * from)
				run.append(a + way * stop)
				draw_polyline(run, colour, width, true)
				draw_line(a + way * stop - cap, a + way * stop + cap, colour, width, true)
			run = PackedVector2Array()
			from = maxf(from, cut + gap)
			if from < length:
				var resume := a + way * from
				draw_line(resume - cap, resume + cap, colour, width, true)
				run.append(resume)
		if from < length:
			if run.is_empty():
				run.append(a + way * from)
			run.append(b)
	if run.size() > 1:
		draw_polyline(run, colour, width, true)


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


## The parts of a group's row of icons, in action order, each [part, width in pixels]: an input, or "/" between the
## two of a pair, or "," between bindings.
func _icon_parts(group: String) -> Array:
	var font := get_theme_default_font()
	var small := font_sizes().y
	var icon := small + 5.0
	var parts: Array = []
	var bindings: Array = pad.groups.get(group, []).filter(func(binding: Array) -> bool: return binding.all(is_drawn))
	for b in bindings.size():
		if b > 0:
			parts.append(", ")
		for i in bindings[b].size():
			if i > 0:
				parts.append(" / ")
			parts.append(bindings[b][i])
	return parts.map(func(part: String) -> Array:
		var width := font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x if part.contains(" ") else icon * _icon_width(part)
		return [part, width])


## The icons of a group's buttons, in action order: "/" between the two of a pair, "," between bindings.
func _draw_icons(group: String, rect: Rect2, top: float, colour: Color) -> void:
	var font := get_theme_default_font()
	var small := font_sizes().y
	var icon := small + 5.0
	var x := rect.position.x + font_sizes().x + 5.0
	for entry: Array in _icon_parts(group):
		var part: String = entry[0]
		var width: float = entry[1]
		if part.contains(" "):
			draw_string(font, Vector2(x, top + icon * 0.8), part, HORIZONTAL_ALIGNMENT_LEFT, -1, small, NAMES)
		else:
			draw_icon(part, Vector2(x + width / 2.0, top + icon / 2.0), icon, colour)
		x += width


## How wide an input's icon is, for its height.
static func _icon_width(input: String) -> float:
	if input in ["lb", "rb"]:
		return 1.2
	return 1.15


## A small picture of one input, size pixels high, centred on centre. A D-pad direction is a triangle in a rounded
## square, and a face button a triangle in a circle. A bumper and a trigger have their shapes in the picture of the
## controller. A stick direction is a circle with L or R and a triangle at its edge, and a stick click a circle with L
## or R in two rings.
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
			var shape := bumper_shape(at.x < 0.0) if input.ends_with("b") else trigger_shape(at.x < 0.0)
			_outline(_fit_into(Array(shape), Rect2(centre - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8)), colour)
		"left_stick", "right_stick":
			if way == Vector2.ZERO:
				for ring in 2:
					draw_arc(centre, r * (0.62 + 0.26 * ring), 0.0, TAU, 24, colour, 1.0, true)
				_letter(side, centre, r, colour)
			else:
				draw_arc(centre, r * 0.62, 0.0, TAU, 24, colour, 1.3, true)
				_letter(side, centre, r, colour)
				_outline(_triangle(centre + way * r * 0.86, way, r * 0.2), colour)


func _letter(letter: String, centre: Vector2, r: float, colour: Color) -> void:
	var font := get_theme_default_font()
	var px := maxi(roundi(r * 0.95), 7)
	var width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, centre + Vector2(-width / 2.0, px * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## The controller in outline: the body, the triggers and bumpers, the D-pad, the face buttons, the sticks, Back and
## Start.
func _draw_controller() -> void:
	var u := unit()
	_outline(_on_screen(body_outline()), RAINBOW)
	for left in [false, true]:
		_outline(_on_screen(trigger_shape(left)), RAINBOW)
		_outline(_on_screen(bumper_shape(left)), RAINBOW)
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
	# Back and Start, which are the same for everyone: bullets that point left and right.
	for side in [-1.0, 1.0]:
		var centre := _to_screen(Vector2(PILL.x * side, PILL.y))
		_outline(_bullet(centre, PILL_SIZE * u / 2.0, side), RAINBOW)


## A small picture of Back or Start, for the menu buttons: a bullet that points left for Back and right for Start.
func _draw_pill_icon(button: String, centre: Vector2, size_px: float, colour: Color) -> void:
	_outline(_bullet(centre, Vector2(size_px * 0.6, size_px * 0.36), -1.0 if button == "back_button" else 1.0), colour)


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
			var shape := bumper_shape(at.x < 0.0) if input.ends_with("b") else trigger_shape(at.x < 0.0)
			draw_colored_polygon(_on_screen(shape), fill)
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
func _on_screen(points: Variant) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(_to_screen(p))
	return out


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
