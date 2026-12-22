class_name FocusMotes
extends RefCounted
## The small motes of light that show where more than one player is on the start screen.
##
## The first player on a part of the screen lights it gold. Each other player on it has a mote of their own colour that
## circles the label. The mote goes round a circle in 3D, and the screen shows that circle flat: an ellipse that leans.
## Each player's circle leans its own way, and its lean turns slowly, so the motes of two players do not run together.
## A mote behind the label is smaller and dimmer than a mote in front of it.

## How fast a mote goes round, and how fast its circle turns, in radians a second.
const ORBIT_SPEED := 2.4
const TURN_SPEED := 0.35
## How far the circle reaches out past the edges of the label, in pixels.
const REACH := Vector2(14.0, 10.0)
## The trail: how many earlier places of the mote it draws, and how far apart in time they are, in seconds.
const TRAIL := 6
const TRAIL_STEP := 0.025


## Where the mote of a player is at time t, around rect: [the point on the screen, its depth]. The depth goes from
## -1, behind the label, to 1, in front of it. player is the player's number, from 1, which sets how the circle leans.
static func place(t: float, player: int, rect: Rect2) -> Array:
	# The golden angle spreads the players' circles far apart.
	var spread := float(player) * 2.39996
	var lean := deg_to_rad(52.0 + 22.0 * sin(spread * 1.7))
	var turn := spread + t * TURN_SPEED
	var way := 1.0 if player % 2 == 0 else -1.0
	var angle := spread * 1.3 + t * ORBIT_SPEED * way
	var point := Vector3(cos(angle), sin(angle), 0.0)
	point = Basis(Vector3.RIGHT, lean) * point
	point = Basis(Vector3.BACK, turn) * point
	var half := rect.size / 2.0 + REACH
	return [rect.get_center() + Vector2(point.x * half.x, point.y * half.y), point.z]


## Draws the parts of a player's mote that are behind the label (in_front false) or in front of it (in_front true), with
## its trail. Draw the parts behind first, then the label, then the parts in front.
static func draw(item: CanvasItem, t: float, player: int, rect: Rect2, colour: Color, in_front: bool) -> void:
	for back in range(TRAIL, -1, -1):
		var at := place(t - back * TRAIL_STEP, player, rect)
		var depth: float = at[1]
		if (depth >= 0.0) != in_front:
			continue
		var near := (depth + 1.0) / 2.0
		var fade := 1.0 - float(back) / (TRAIL + 1)
		var size := lerpf(2.0, 4.2, near) * fade
		var bright := lerpf(0.4, 1.0, near) * fade
		var point: Vector2 = at[0]
		item.draw_circle(point, size * 2.6, Color(colour, 0.16 * bright), true, -1.0, true)
		item.draw_circle(point, size * 1.5, Color(colour, 0.45 * bright), true, -1.0, true)
		item.draw_circle(point, size * 0.8, Color(colour.lerp(Color.WHITE, 0.6), bright), true, -1.0, true)
