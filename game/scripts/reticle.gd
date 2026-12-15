class_name Reticle
extends Control
## The rings around the crosshair: the shield outside, and the stamina inside.
## Each ring is always there as a faint grey circle. Over it, the charge shows in colour, and drains clockwise
## from the top.

const SHIELD_RADIUS := 26.0
const STAMINA_RADIUS := 19.0
const SHIELD_WIDTH := 3.0
const STAMINA_WIDTH := 2.0
const EMPTY := Color(0.65, 0.68, 0.75, 0.22)
const STAMINA_COLOUR := Color(0.8, 0.9, 1.0, 0.85)
const STAMINA_OUT := Color(1.0, 0.3, 0.25, 0.85)

## From 0 to 1.
var shield := 1.0
var stamina := 1.0
## The colour of the ship's shots: the shield's colour.
var shield_colour := Color.WHITE
## True while the afterburner is out of stamina and cannot burn again yet.
var exhausted := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)


func show_ship(ship: Ship) -> void:
	shield = ship.shield
	stamina = ship.stamina
	shield_colour = ship.shot_colour
	exhausted = ship.exhausted
	queue_redraw()


func _draw() -> void:
	_ring(SHIELD_RADIUS, SHIELD_WIDTH, shield, shield_colour)
	_ring(STAMINA_RADIUS, STAMINA_WIDTH, stamina, STAMINA_OUT if exhausted else STAMINA_COLOUR)


## A faint full circle, and over it the charge, from the top clockwise to where it ends. As the charge drains,
## the empty part grows clockwise from the top.
func _ring(radius: float, width: float, charge: float, colour: Color) -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, EMPTY, width, true)
	if charge <= 0.005:
		return
	var top := -PI / 2.0  # on screen, angles go clockwise
	draw_arc(Vector2.ZERO, radius, top + (1.0 - charge) * TAU, top + TAU, maxi(4, int(64 * charge)), colour, width, true)
