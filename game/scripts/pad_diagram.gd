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
## The room between labels, and the extra room above each section's header but the first, for each pixel of the
## name size. They shrink with the names, so that small pictures still fit.
const LABEL_GAP := 0.45
const SECTION_GAP := 0.65
## The marker colour: what the picture draws in it takes the rainbow shimmer.
const RAINBOW := Color(1.0, 0.0, 1.0)
const GOLD := Color(1.0, 0.82, 0.3)
const LINE := Color(1.0, 1.0, 1.0, 0.22)
const NAMES := Color(0.65, 0.68, 0.75)
const NOT_SET := Color(1.0, 0.45, 0.4)
## How see-through the fill of the chosen group's buttons is.
const FILL_ALPHA := 0.35

## The sections of labels, in order down each side. Every group is in one. "invert_y" and "invert_x" are not groups:
## they are the switches that turn look round, each a small label with a box that is ticked when it is on, under the
## look label that it goes with. See TOGGLES.
const SECTIONS := [
	{"name": "Movement", "right": false, "groups": ["strafe_x", "strafe_y", "look_x", "invert_x", "look_y", "invert_y", "roll", "move", "afterburner"]},
	{"name": "Actions", "right": true, "groups": ["fire", "lock", "hue"]},
	{"name": "View", "right": true, "groups": ["view"]},
]
## The switches among the labels, and their names.
const TOGGLES := {"invert_y": "Invert", "invert_x": "Invert"}
## The button under the controller that puts the starter layout back. The player comes to it last.
const RESTORE := "restore"
## The menu buttons, which are the same for every player: [name, button]. "back_button" and "start_button" are the
## small pills in the middle of the controller: Select and Start.
const MENU_BUTTONS := [["Next layout", "back_button"], ["Confirm", "bottom"], ["Back", "right"], ["Menu", "start_button"]]
## The menu buttons on the start screen. There, Select moves to the next place, as down does, and Start chooses, as A
## does. See Intro.handle().
const START_SCREEN_MENU_BUTTONS := [["Next", "back_button"], ["Confirm", "bottom"], ["Back", "right"], ["Confirm", "start_button"]]

## The body's outline: the right half's corners, from the top middle round to the bottom middle, each as (x, y,
## radius) in units of PadLayout.INPUTS. Each corner is rounded off with its radius. The left half mirrors the right.
const BODY_CORNERS: Array[Vector3] = [Vector3(0.0, -2.95, 7.0), Vector3(2.75, -2.62, 1.7), Vector3(5.4, 1.8, 0.6), Vector3(4.42, 3.08, 0.6)]
## The right bumper: a band along the body's edge, from BUMPER_FROM_X along the top to BUMPER_TO_Y down the side,
## BUMPER_DEPTH thick. The left one mirrors it.
const BUMPER_FROM_X := 0.95
const BUMPER_TO_Y := -1.3
const BUMPER_DEPTH := 0.42
## How round the bumper's two outer corners are, in units.
const BUMPER_ROUND := 0.2
## The right trigger's corners, as (x, y, radius): a flat top and an upright outer side. It stands behind the bumper,
## so only the part outside the bumper and the body shows.
const TRIGGER_CORNERS: Array[Vector3] = [Vector3(1.8, -3.22, 0.1), Vector3(3.3, -3.22, 0.3), Vector3(3.3, -1.7, 0.1), Vector3(2.4, -2.4, 0.0)]
## Where each cluster's middle is drawn. The D-pad, the face buttons, and the sticks are the same size, and the
## gaps between the D-pad and the left stick, between the sticks, and between the right stick and the face buttons
## are about the same, so lines thread between them cleanly.
const MIDDLES := {
	"dpad": Vector2(-2.45, -0.66), "face": Vector2(2.45, -0.66), "left_stick": Vector2(-1.4, 1.9), "right_stick": Vector2(1.4, 1.9),
}
## The picture's top and bottom, in units, and the gaps under the controller: over and under the menu buttons.
const TOP := -3.5
const BOTTOM := 3.2
const MENU_ROOM := 0.8
## The room over the controller, in units, for lines that run over the bumpers and triggers.
const TOP_ROOM := 0.3
const DPAD_RADIUS := 0.95
const FACE_RADIUS := 0.95
const STICK_RADIUS := 0.95
## The radius of a stick's inner ring.
const STICK_INNER := 0.45
## How far a face button, a D-pad arrow, and a stick arrow are from the middle of their cluster. A stick's arrows
## are halfway between its two rings.
const FACE_OUT := 0.58
const DPAD_OUT := 0.5
const STICK_OUT := (STICK_RADIUS + STICK_INNER) / 2.0
const FACE_BUTTON := 0.25
## The D-pad's cross: how far each arm reaches from the middle, and half its width.
const CROSS_REACH := 0.76
const CROSS_HALF := 0.23
## How far each filled triangle reaches from its middle to its tip, on a D-pad arrow, a face button, and a stick.
const DPAD_ARROW := 0.12
const FACE_ARROW := 0.1
const STICK_ARROW := 0.1
## Back and Start: where the right one is, and its size.
const PILL := Vector2(0.82, -1.6)
const PILL_SIZE := Vector2(0.62, 0.34)
## The cells of the grid that the lines are laid out on, in units. See PadRoutes.
const ROUTE_CELL := 0.17
## Where a line crosses one in front of it: how far it stops short of that line on each side, and how far its cap
## reaches each way along that line, in pixels.
const CROSS_GAP := 4.0
const CAP := 3.0
## True to lay out the lines from ways out of the controller that are worked out once, with short joins to the
## labels: see PadEgress. False to lay out each line in full with PadRoutes, each time the layout changes.
const EGRESS := true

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
## The menu buttons that the picture names: MENU_BUTTONS in a game, or START_SCREEN_MENU_BUTTONS on the start screen.
var menu_buttons: Array = MENU_BUTTONS:
	set(value):
		menu_buttons = value
		queue_redraw()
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


## How wide a column of labels is: its widest header or name, or the widest row of icons, in pixels.
func _block_width(right: bool) -> float:
	var font := get_theme_default_font()
	var big := font_sizes().x
	var widest := 0.0
	for section: Dictionary in SECTIONS:
		if section["right"] != right:
			continue
		widest = maxf(widest, font.get_string_size(section["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 12.0)
		for group: String in section["groups"]:
			if not TOGGLES.has(group):
				widest = maxf(widest, font.get_string_size(name_of(group), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x)
	# Room for the widest row of icons any layout can have: two pairs. The width does not depend on the layout, so
	# that the labels and the controller stay where they are when the player changes a button.
	var icon := font_sizes().y + 5.0
	var small := font_sizes().y
	var signs := font.get_string_size(" / ", HORIZONTAL_ALIGNMENT_LEFT, -1, small).x * 2.0 + font.get_string_size(", ", HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	widest = maxf(widest, icon * 4.0 * 1.3 + signs)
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
	var across := (size.x - 2.0 * (label_width() + GAP)) / 11.2
	# The names under the controller do not shrink as much as it does, so their room is in pixels. The names are no
	# bigger than for a unit worked out without them.
	var rough := size.y / (BOTTOM - TOP + TOP_ROOM + MENU_ROOM + 1.6)
	var down := (size.y - _below_pixels(_name_size(rough))) / (BOTTOM - TOP + TOP_ROOM + MENU_ROOM)
	return maxf(minf(across, down), 1.0)


## How tall the names and icons under the controller are, in pixels, for a name size: the menu buttons' header, their
## names and icons, and Restore defaults. The gaps between them are in MENU_ROOM.
static func _below_pixels(big: int) -> float:
	var small := maxi(big - 3, 7)
	return _header_height(big) + 2.0 + small + 4.0 + small + 5.0 + _header_height(big) + 2.0


## The name size for a unit, before it shrinks to fit the labels.
static func _name_size(unit_px: float) -> int:
	return clampi(roundi(unit_px * 0.42), 10, 18)


## Where an input is drawn, and where its line ends.
func point_of(input: String) -> Vector2:
	return _to_screen(spot_of(input))


## Where an input is drawn, and where its line ends, in units.
static func spot_of(input: String) -> Vector2:
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	match cluster:
		"shoulders":
			var left := at.x < 0.0
			if input.ends_with("b"):
				var band := bumper_shape(left)
				var middle := band.size() / 4
				return (band[middle] + band[band.size() - 1 - middle]) / 2.0
			return trigger_point(left)
	var out := {"face": FACE_OUT, "dpad": DPAD_OUT}.get(cluster, STICK_OUT) as float
	return _middle_of(cluster) + way_in_cluster(input) * out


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
		var band := PackedVector2Array(inner)
		band.append_array(_round_end(outer, inner[-1], inner[0], BUMPER_ROUND))
		_shapes[key] = _mirrored_points(band, left)
	return _shapes[key]


## A bumper's outer edge, with both its corners rounded by radius. The band comes to the edge's first point from
## before_first, and leaves its last point toward after_last.
static func _round_end(edge: PackedVector2Array, before_first: Vector2, after_last: Vector2, radius: float) -> PackedVector2Array:
	var first := edge[0]
	var last := edge[edge.size() - 1]
	var keep := PackedVector2Array()
	for p in edge:
		if p.distance_to(first) > radius and p.distance_to(last) > radius:
			keep.append(p)
	if keep.size() < 2:
		return edge
	var out := _corner_curve(first, first + (before_first - first).normalized() * radius, keep[0])
	out.append_array(keep)
	out.append_array(_corner_curve(last, keep[keep.size() - 1], last + (after_last - last).normalized() * radius))
	return out


## The points of a curve round a corner, from a point before it to a point after it.
static func _corner_curve(corner: Vector2, before: Vector2, after: Vector2, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		out.append(before.lerp(corner, t).lerp(corner.lerp(after, t), t))
	return out


## Where a trigger's line ends, in units: the middle of the part of the trigger that shows above the bumper. The
## part that shows down the side, under the bumper, is too thin for a line.
static func trigger_point(left: bool) -> Vector2:
	var key := "trigger point %s" % left
	if not _shapes.has(key):
		var below := PackedVector2Array([Vector2(-9.0, -2.7), Vector2(9.0, -2.7), Vector2(9.0, 9.0), Vector2(-9.0, 9.0)])
		var top := PackedVector2Array()
		for piece in Geometry2D.clip_polygons(trigger_shape(left), below):
			if absf(_area(piece)) > absf(_area(top)):
				top = piece
		_shapes[key] = PackedVector2Array([_centroid(top if top.size() > 2 else trigger_shape(left))])
	return _shapes[key][0]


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
	var u := unit()
	var tall := (BOTTOM - TOP + TOP_ROOM + MENU_ROOM) * u + _below_pixels(font_sizes().x)
	var top := (size.y - tall) / 2.0 + TOP_ROOM * u
	return Vector2(size.x / 2.0, top - TOP * u) + at * u


## The font sizes of a label's name line and its buttons line. They shrink so that the longest column fits.
func font_sizes() -> Vector2i:
	var big := _name_size(unit())
	while big > 8 and _column_height(big) > size.y:
		big -= 1
	return Vector2i(big, maxi(big - 3, 7))


## How tall a label is, for a name size: with its row of icons, or for a switch, one small line.
static func _label_height(big: int, toggle := false) -> float:
	return maxi(big - 3, 7) + 4.0 if toggle else big + 4.0 + maxi(big - 3, 7) + 5.0


## How tall a section's labels are, with the gaps after them.
static func _section_height(section: Dictionary, big: int) -> float:
	var total := 0.0
	for group: String in section["groups"]:
		total += _label_height(big, TOGGLES.has(group)) + LABEL_GAP * big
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
				height += (SECTION_GAP * big if height > 0.0 else 0.0) + _header_height(big) + LABEL_GAP * big + _section_height(section, big)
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
				height += (SECTION_GAP * big if height > 0.0 else 0.0) + _header_height(big) + LABEL_GAP * big + _section_height(section, big)
		var y := maxf((size.y - height) / 2.0, 0.0)
		var first := true
		for section: Dictionary in SECTIONS:
			if section["right"] != right:
				continue
			if not first:
				y += SECTION_GAP * big
			first = false
			out.append({"header": section["name"], "rect": Rect2(x, y, width, _header_height(big))})
			y += _header_height(big) + LABEL_GAP * big
			for group: String in section["groups"]:
				var tall := _label_height(big, TOGGLES.has(group))
				out.append({"group": group, "rect": Rect2(x, y, width, tall), "right": right})
				y += tall + LABEL_GAP * big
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
		draw_string(font, rect.position + Vector2(0.0, sizes.x), name_of(group), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, sizes.x, colour)
		var icons_top := rect.position.y + sizes.x + 4.0
		if pad.groups.get(group, []).is_empty():
			draw_string(font, Vector2(rect.position.x, icons_top + sizes.y), "Not set", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, sizes.y, NOT_SET)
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


## A switch's label: a small box, ticked when the switch is on, and a small name, set in under its look label.
func _draw_toggle(toggle: String, rect: Rect2) -> void:
	var font := get_theme_default_font()
	var sizes := font_sizes()
	var colour := _label_colour(toggle)
	var small := float(sizes.y)
	var on: bool = pad.invert_y if toggle == "invert_y" else pad.invert_x
	# The switch sits under its look label, set in a little.
	var indent := small * 0.8
	var box := Rect2(rect.position + Vector2(indent, small * 0.1), Vector2.ONE * small * 0.8)
	_outline(_rounded_rect(box, small * 0.12), colour)
	if on:
		var c := box.get_center()
		var r := box.size.x / 2.0
		draw_polyline(PackedVector2Array([c + Vector2(-0.55, 0.0) * r, c + Vector2(-0.15, 0.45) * r, c + Vector2(0.6, -0.5) * r]), colour, 1.6, true)
	draw_string(font, rect.position + Vector2(indent + small + 3.0, small * 0.85), name_of(toggle), HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.y, colour)


## The button that restores the starter layout: in the middle, under the menu buttons, with a gap.
func _draw_restore() -> void:
	var font := get_theme_default_font()
	var big := font_sizes().x
	var rect := restore_rect()
	var colour := _label_colour(RESTORE)
	_outline(_rounded_rect(rect, 3.0), colour)
	draw_string(font, rect.position + Vector2(6.0, (rect.size.y + big * 0.7) / 2.0), "Restore defaults", HORIZONTAL_ALIGNMENT_LEFT, -1, big, colour)


## Where Restore defaults goes.
func restore_rect() -> Rect2:
	var big := font_sizes().x
	var width := get_theme_default_font().get_string_size("Restore defaults", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 12.0
	var top := minf(_menu_bottom() + 0.45 * unit(), size.y - _header_height(big) - 2.0)
	return Rect2(size.x / 2.0 - width / 2.0, top, width, _header_height(big))


## What a cursor can point at in the picture, for MenuCursor: each label, each switch, and Restore defaults, in the
## canvas's coordinates.
func targets() -> Array:
	var out: Array = []
	if pad == null or size.x < 10.0 or size.y < 10.0:
		return out
	var to_canvas := get_global_transform()
	for entry: Dictionary in labels() + toggles():
		out.append(MenuCursor.target(entry["group"], to_canvas * (entry["rect"] as Rect2)))
	out.append(MenuCursor.target(RESTORE, to_canvas * restore_rect()))
	return out


## The top of the menu buttons' header: a little way under the controller.
func _menu_top() -> float:
	return _to_screen(Vector2(0.0, BOTTOM)).y + 0.35 * unit()


## The bottom of the menu buttons' row of icons.
func _menu_bottom() -> float:
	var sizes := font_sizes()
	return _menu_top() + _header_height(sizes.x) + 2.0 + sizes.y + 4.0 + sizes.y + 5.0


## The menu buttons under the controller, under a header: each name, with its button's icon under it.
func _draw_menu_buttons() -> void:
	var font := get_theme_default_font()
	var sizes := font_sizes()
	var top := _menu_top()
	var header_width := font.get_string_size("Menu buttons", HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x).x + 12.0
	_draw_header("Menu buttons", Rect2(size.x / 2.0 - header_width / 2.0, top, header_width, _header_height(sizes.x)))
	top += _header_height(sizes.x) + 2.0
	var span := 9.0 * unit()
	var icon := sizes.y + 5.0
	for i in menu_buttons.size():
		var name: String = menu_buttons[i][0]
		var button: String = menu_buttons[i][1]
		var x := size.x / 2.0 - span / 2.0 + span * (i + 0.5) / menu_buttons.size()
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
	return Vector2(minf(rect.position.x + width + GAP, rect.end.x), y)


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


## What the lines are laid out from: see _egress_plan() and _route_plan().
func _plan() -> Dictionary:
	return _egress_plan() if EGRESS else _route_plan()


## What PadEgress lays out the lines from: the controller's scene in units, where the units are on the screen, and for
## each label in order, front first, where its line starts, its box, and the buttons its lines go to.
func _egress_plan() -> Dictionary:
	var order := labels()
	order.sort_custom(_in_front)
	var items: Array = []
	for label: Dictionary in order:
		items.append({
			"group": label["group"], "start": _line_start(label), "rect": label["rect"], "right": label["right"],
			"targets": _line_ends(label["group"], label["right"]),
		})
	return {"egress": true, "scene": egress_scene(), "origin": _to_screen(Vector2.ZERO), "unit": unit(), "labels": items}


## What PadRoutes lays out the lines from: the grid, with the buttons marked, and for each label in order, front first,
## where its line starts and the buttons it goes to.
func _route_plan() -> Dictionary:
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
	if plan.has("egress"):
		return PadEgress.lay_out(plan)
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
			lines[0] = PadRoutes._without_turn_backs(first)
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
	var shapes := obstacles()
	for button: Array in shapes["buttons"]:
		grid.add_button(_on_screen(button[0]), button[1])
	grid.add_edge(_on_screen(body_outline()))
	for area: Array in shapes["areas"]:
		grid.add_cluster(_on_screen(area[0]), area[1])


## What the lines keep clear of, in units, a little bigger than it is drawn: {buttons, areas}. Each of buttons is
## [shape, input], with Back and Start as buttons too, and each of areas is [shape, cluster]: the round of a cluster.
## The shapes are worked out once.
static func obstacles() -> Dictionary:
	if _shapes.has("obstacles"):
		return _shapes["obstacles"]
	var margin := 0.1
	var buttons: Array = []
	for input: String in PadLayout.INPUTS:
		if not is_drawn(input):
			continue
		var cluster: String = PadLayout.INPUTS[input]["cluster"]
		var at := spot_of(input)
		var way := way_in_cluster(input)
		match cluster:
			"shoulders":
				var left: bool = PadLayout.INPUTS[input]["at"].x < 0.0
				var shape := bumper_shape(left) if input.ends_with("b") else trigger_shape(left)
				for grown in Geometry2D.offset_polygon(shape, margin):
					buttons.append([grown, input])
			"face":
				buttons.append([_circle(at, FACE_BUTTON + margin), input])
			"dpad":
				var middle := _middle_of(cluster)
				var side := way.orthogonal() * (0.25 + margin)
				var near := middle + way * CROSS_HALF
				var far := middle + way * (CROSS_REACH + margin)
				buttons.append([PackedVector2Array([near - side, near + side, far + side, far - side]), input])
			_:
				buttons.append([_circle(at, (0.45 if way == Vector2.ZERO else 0.17 + margin) + margin), input])
	for side in [-1.0, 1.0]:
		buttons.append([_circle(Vector2(PILL.x * side, PILL.y), PILL_SIZE.x / 2.0 + margin), "back_button" if side < 0.0 else "start_button"])
	var areas: Array = []
	for cluster: String in MIDDLES:
		var radius: float = {"dpad": DPAD_RADIUS, "face": FACE_RADIUS}.get(cluster, STICK_RADIUS)
		areas.append([_circle(MIDDLES[cluster], radius + margin), cluster])
	_shapes["obstacles"] = {"buttons": buttons, "areas": areas}
	return _shapes["obstacles"]


## What PadEgress lays out its ways out round, in units: {points, clusters, buttons, areas, edge}. points and clusters
## give each drawn input's place and cluster, buttons and areas are as obstacles() gives them, and edge is the body's
## outline.
static func egress_scene() -> Dictionary:
	var points := {}
	var clusters := {}
	for input: String in PadLayout.INPUTS:
		if is_drawn(input):
			points[input] = spot_of(input)
			clusters[input] = PadLayout.INPUTS[input]["cluster"]
	var shapes := obstacles()
	return {"points": points, "clusters": clusters, "buttons": shapes["buttons"], "areas": shapes["areas"], "edge": body_outline()}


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


## The parts of a group's row of icons, left before right, each [part, width in pixels]: an input, or "/" between the
## two of a pair, or "," between bindings.
func _icon_parts(group: String) -> Array:
	var font := get_theme_default_font()
	var small := font_sizes().y
	var icon := small + 5.0
	var parts: Array = []
	var bindings: Array = pad.groups.get(group, []).filter(func(binding: Array) -> bool: return binding.all(is_drawn))
	# Left before right: in each pair, and among single buttons.
	if bindings.all(func(binding: Array) -> bool: return binding.size() == 1):
		bindings.sort_custom(func(a: Array, b: Array) -> bool: return _left_of(a[0], b[0]))
	else:
		bindings = bindings.map(func(binding: Array) -> Array:
			var sorted := binding.duplicate()
			sorted.sort_custom(_left_of)
			return sorted)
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
	var x := rect.position.x
	for entry: Array in _icon_parts(group):
		var part: String = entry[0]
		var width: float = entry[1]
		if part.contains(" "):
			draw_string(font, Vector2(x, top + icon * 0.8), part, HORIZONTAL_ALIGNMENT_LEFT, -1, small, NAMES)
		else:
			draw_icon(part, Vector2(x + width / 2.0, top + icon / 2.0), icon, colour)
		x += width


## True when input a is on the left of input b on the controller, by more than a little.
static func _left_of(a: String, b: String) -> bool:
	return PadLayout.INPUTS[a]["at"].x < PadLayout.INPUTS[b]["at"].x - 0.01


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
	draw_icon_on(get_canvas_item(), input, centre, size_px, colour, get_theme_default_font())


## Draws an input's icon, as draw_icon() does, on any canvas item: words name a controller's buttons with these icons,
## and not with letters, since the letters differ from controller to controller. "back_button" and "start_button" are
## the bullets of Back and Start. A paddle has no icon. See IconText.
static func draw_icon_on(item: RID, input: String, centre: Vector2, size_px: float, colour: Color, font: Font) -> void:
	var r := size_px / 2.0
	if input == "back_button" or input == "start_button":
		_outline_on(item, _bullet(centre, Vector2(size_px * 0.6, size_px * 0.36), -1.0 if input == "back_button" else 1.0), colour)
		return
	if not PadLayout.INPUTS.has(input) or not is_drawn(input):
		return
	var cluster: String = PadLayout.INPUTS[input]["cluster"]
	var at: Vector2 = PadLayout.INPUTS[input]["at"]
	var side := "L" if at.x < 0.0 else "R"
	var way := way_in_cluster(input)
	match cluster:
		"dpad":
			_outline_on(item, _rounded_rect(Rect2(centre - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), r * 0.35), colour)
			_fill_on(item, _triangle(centre, way, r * 0.34), colour)
		"face":
			_ring_on(item, centre, r * 0.88, colour, 1.3)
			_fill_on(item, _triangle(centre, way, r * 0.34), colour)
		"shoulders":
			var shape := bumper_shape(at.x < 0.0) if input.ends_with("b") else trigger_shape(at.x < 0.0)
			_outline_on(item, _fit_into(Array(shape), Rect2(centre - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8)), colour)
		"left_stick", "right_stick":
			if way == Vector2.ZERO:
				for ring in 2:
					_ring_on(item, centre, r * (0.62 + 0.26 * ring), colour, 1.0)
				_letter_on(item, font, side, centre, r, colour)
			else:
				_ring_on(item, centre, r * 0.62, colour, 1.3)
				_letter_on(item, font, side, centre, r, colour)
				_fill_on(item, _triangle(centre + way * r * 0.82, way, r * 0.16), colour)


## How wide an input's icon is, for its height: see draw_icon_on().
static func icon_width(input: String) -> float:
	if input == "back_button" or input == "start_button":
		return 1.3
	return _icon_width(input)


static func _letter_on(item: RID, font: Font, letter: String, centre: Vector2, r: float, colour: Color) -> void:
	var px := maxi(roundi(r * 0.95), 7)
	var width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	font.draw_string(item, centre + Vector2(-width / 2.0, px * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## A circle's outline, as CanvasItem.draw_arc() draws it.
static func _ring_on(item: RID, centre: Vector2, radius: float, colour: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * i / 23.0
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([colour]), width, true)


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
		draw_arc(middle, STICK_INNER * u, 0.0, TAU, 32, RAINBOW, 1.6, true)
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_fill(_stick_arrow(middle, way), RAINBOW)
	var dpad := _to_screen(_middle_of("dpad"))
	draw_arc(dpad, DPAD_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	_outline(_cross(dpad), RAINBOW)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_fill(_triangle(dpad + way * DPAD_OUT * u, way, DPAD_ARROW * u), RAINBOW)
	var face := _to_screen(_middle_of("face"))
	draw_arc(face, FACE_RADIUS * u, 0.0, TAU, 40, RAINBOW, 1.6, true)
	for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_arc(face + way * FACE_OUT * u, FACE_BUTTON * u, 0.0, TAU, 28, RAINBOW, 1.4, true)
		_fill(_triangle(face + way * FACE_OUT * u, way, FACE_ARROW * u), RAINBOW)
	# Back and Start, which are the same for everyone: bullets that point left and right.
	for side in [-1.0, 1.0]:
		var centre := _to_screen(Vector2(PILL.x * side, PILL.y))
		_outline(_bullet(centre, PILL_SIZE * u / 2.0, side), RAINBOW)


## A small picture of Back or Start, for the menu buttons: a bullet that points left for Back and right for Start.
func _draw_pill_icon(button: String, centre: Vector2, size_px: float, colour: Color) -> void:
	draw_icon_on(get_canvas_item(), button, centre, size_px, colour, get_theme_default_font())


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
				draw_circle(_to_screen(middle), STICK_INNER * u, fill)
			else:
				# The arrow itself is filled, so a disc round it shows that it is lit.
				draw_circle(point_of(input), STICK_ARROW * 2.2 * u, fill)
		"face":
			draw_circle(point_of(input), FACE_BUTTON * u, fill)
		"dpad":
			var side := way.orthogonal() * CROSS_HALF
			draw_colored_polygon(_on_screen([middle + way * CROSS_HALF - side, middle + way * CROSS_HALF + side, middle + way * CROSS_REACH + side, middle + way * CROSS_REACH - side]), fill)


## A stick's arrow, halfway between its two rings.
func _stick_arrow(middle: Vector2, way: Vector2) -> PackedVector2Array:
	var u := unit()
	return _triangle(middle + way * STICK_OUT * u, way, STICK_ARROW * u)


## The D-pad's cross, as a closed outline.
func _cross(middle: Vector2) -> PackedVector2Array:
	var u := unit()
	var w := CROSS_HALF
	var reach := CROSS_REACH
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


## Draws a filled shape, with a thin edge so that small shapes keep smooth sides.
func _fill(points: PackedVector2Array, colour: Color) -> void:
	_fill_on(get_canvas_item(), points, colour)


## Draws a shape's outline. A closed shape joins its last point to its first.
func _outline(points: PackedVector2Array, colour: Color, closed := true) -> void:
	_outline_on(get_canvas_item(), points, colour, closed)


static func _fill_on(item: RID, points: PackedVector2Array, colour: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([colour]))
	_outline_on(item, points.duplicate(), colour)


static func _outline_on(item: RID, points: PackedVector2Array, colour: Color, closed := true) -> void:
	if closed and points.size() > 0:
		points.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([colour]), 1.6, true)
