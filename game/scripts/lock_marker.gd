class_name LockMarker
extends Control
## The mark around a player's locked target: a triangle of three lines with a gap in the middle of each side, in the
## colour of the player's shots. It points up, and it grows with the target on screen. See LockOn and Hud.show_lock().

## The smallest distance from the middle to a corner, in pixels.
const LEAST_RADIUS := 14.0
## How much bigger than the target the triangle is: a corner is this many times the target's radius on screen out.
const AROUND := 1.3
## The largest distance from the middle to a corner, in pixels, so that a near target's mark stays small.
const MOST_RADIUS := 48.0
## How much of each side is a gap, in the middle.
const GAP := 0.34
const WIDTH := 2.0

## From the middle to a corner, in pixels.
var radius := LEAST_RADIUS
var colour := Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _draw() -> void:
	var corners: Array[Vector2] = []
	for i in 3:
		var angle := -PI / 2.0 + i * TAU / 3.0
		corners.append(Vector2(cos(angle), sin(angle)) * radius)
	for i in 3:
		var a := corners[i]
		var b := corners[(i + 1) % 3]
		var middle := a.lerp(b, 0.5)
		var half_gap := (b - a) * GAP / 2.0
		draw_line(a, middle - half_gap, colour, WIDTH, true)
		draw_line(middle + half_gap, b, colour, WIDTH, true)
