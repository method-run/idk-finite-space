class_name Reticle
extends Control
## The power ring. The ship has one pool of power. The ring shows where it is, clockwise
## from the top:
## - spent by the afterburner: the empty part, faint grey, or red while the afterburner is out of power;
## - borrowed by the bolts in flight: the colour of the ship's shots, dim;
## - left for the shield: the colour of the ship's shots.
## As power goes, the empty part grows clockwise from the top.
##
## A dot marks where a shot at full range ends, in the colour of the ship's shots. In the curved view, a thinner
## ring sits further out along the line that shots fly, so the player sees that line bend, and the dot is off
## centre. In the flat view, shots fly straight, so the power ring sits around the dot. See Hud.show_aim().

const RADIUS := 24.0
const WIDTH := 3.0
const EMPTY := Color(0.65, 0.68, 0.75, 0.22)
const EXHAUSTED := Color(1.0, 0.3, 0.25, 0.45)
const BORROWED_DIM := 0.35
## How far out the shot line's rings are, in metres from the ship, nearest first. The first is the power ring.
const AIM_DISTANCES: Array[float] = [15.0, 60.0]
## The radius of each of the shot line's rings, in pixels. They get smaller further out, as if seen in depth.
const AIM_RADII: Array[float] = [RADIUS, 14.0]
const AIM_WIDTH := 2.0
## How bright the further rings are, from 0 to 1.
const AIM_DIM := 0.7
## The radius of the dot where a shot ends, in pixels.
const DOT_RADIUS := 3.0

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
## Where the further rings are on screen, from the power ring, in pixels; or null for a ring that is behind
## the camera.
var aim_offsets: Array = []
## How much the further rings show, from 0 in the flat view to 1 in the curved view.
var aim_shown := 1.0
## Where a shot at full range ends on screen, from the power ring, in pixels; or null when it is behind the camera.
var dot_offset: Variant = null
## How big the rings are, as a part of their size in the cockpit. In the tracking view, the shot line runs away
## from the camera, so the rings come close together on screen, and they are smaller so that they do not overlap.
var ring_scale := 1.0
## How big the rings are in the tracking view.
const TRACKING_RING_SCALE := 0.6


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_ship(ship: Ship) -> void:
	power = ship.power
	laser_share = ship.laser_share
	shield = ship.shield
	shield_colour = ship.shot_colour
	exhausted = ship.exhausted
	sputter = ship.sputter
	queue_redraw()


func _draw() -> void:
	for i in aim_offsets.size():
		if aim_offsets[i] != null and aim_shown > 0.01:
			draw_arc(aim_offsets[i], AIM_RADII[i + 1] * ring_scale, 0.0, TAU, 48, Color(shield_colour, AIM_DIM * aim_shown), AIM_WIDTH, true)
	if dot_offset != null:
		draw_circle(dot_offset, DOT_RADIUS, shield_colour, true, -1.0, true)
	if sputter > 0.0:
		# A soft glow: rings that fade out from the middle.
		for i in 6:
			var reach := RADIUS * ring_scale * (0.25 + 0.15 * i)
			var glow := Color(shield_colour, sputter * randf_range(0.04, 0.08))
			draw_circle(Vector2.ZERO, reach, glow, true, -1.0, true)
	draw_arc(Vector2.ZERO, RADIUS * ring_scale, 0.0, TAU, 64, EXHAUSTED if exhausted else EMPTY, WIDTH, true)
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
	draw_arc(Vector2.ZERO, RADIUS * ring_scale, top + from * TAU, top + to * TAU, maxi(4, int(64 * (to - from))), colour, WIDTH, true)
