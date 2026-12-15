class_name Reticle
extends Control
## The power ring around the crosshair. The ship has one pool of power. The ring shows where it is, clockwise
## from the top:
## - spent by the afterburner: the empty part, faint grey, or red while the afterburner is out of power;
## - borrowed by the bolts in flight: the colour of the ship's shots, dim;
## - left for the shield: the colour of the ship's shots.
## As power goes, the empty part grows clockwise from the top.

const RADIUS := 24.0
const WIDTH := 3.0
const EMPTY := Color(0.65, 0.68, 0.75, 0.22)
const EXHAUSTED := Color(1.0, 0.3, 0.25, 0.45)
const BORROWED_DIM := 0.35

## From 0 to 1.
var power := 1.0
var laser_share := 0.0
var shield := 1.0
## The colour of the ship's shots: the shield's colour.
var shield_colour := Color.WHITE
## True while the afterburner is out of power and cannot burn again yet.
var exhausted := false
## How hard the laser sputters, from 0 to 1. See Ship.sputter. The middle of the ring glows softly, and flickers.
var sputter := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)


func show_ship(ship: Ship) -> void:
	power = ship.power
	laser_share = ship.laser_share
	shield = ship.shield
	shield_colour = ship.shot_colour
	exhausted = ship.exhausted
	sputter = ship.sputter
	queue_redraw()


func _draw() -> void:
	if sputter > 0.0:
		# A soft glow: rings that fade out from the middle.
		for i in 6:
			var reach := RADIUS * (0.25 + 0.15 * i)
			var glow := Color(shield_colour, sputter * randf_range(0.04, 0.08))
			draw_circle(Vector2.ZERO, reach, glow, true, -1.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 64, EXHAUSTED if exhausted else EMPTY, WIDTH, true)
	var borrowed := minf(laser_share, power)
	var dim := Color(shield_colour, shield_colour.a * BORROWED_DIM)
	# The ring ends at the top, after a full turn. The shield is the last part, and the borrowed part is before it.
	_part(1.0 - shield - borrowed, 1.0 - shield, dim)
	_part(1.0 - shield, 1.0, shield_colour)


## Draws the part of the ring from one share of a turn to another, clockwise from the top.
func _part(from: float, to: float, colour: Color) -> void:
	if to - from <= 0.005:
		return
	var top := -PI / 2.0  # on screen, angles go clockwise
	draw_arc(Vector2.ZERO, RADIUS, top + from * TAU, top + to * TAU, maxi(4, int(64 * (to - from))), colour, WIDTH, true)
