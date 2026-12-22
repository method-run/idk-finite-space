class_name FocusMotes
extends RefCounted
## The small motes of light that show which players are on a shared part of the start screen.
##
## A part that a player is on is gold. Every player on a shared part also has a mote of their own colour that circles
## its label, a player who is alone on it too. So each player can find their own place by their colour. The cards of
## the players have no motes: only their owner goes there.
##
## The mote goes round a circle in 3D, and the screen shows that circle flat: an ellipse that leans. Each player's
## circle has its own axis, picked at random, and its lean turns slowly, so the motes of two players do not run
## together. A mote behind the label is smaller and dimmer than a mote in front of it.

## How fast a mote goes round, and how fast its circle turns, in radians a second.
const ORBIT_SPEED := 2.4
const TURN_SPEED := 0.35
## How far the circle of a mote leans from the screen, at least and at most, in degrees. A circle that leans more
## looks like a line from the front.
const LEAST_LEAN := 30.0
const MOST_LEAN := 74.0
## How far the circle reaches out past the edges of the label, in pixels.
const REACH := Vector2(14.0, 10.0)
## The trail: how many earlier places of the mote it draws, and how far apart in time they are, in seconds.
const TRAIL := 6
const TRAIL_STEP := 0.025


## A new orbit for a mote, at random: how far its circle leans, which way the lean points, where the mote starts, and
## which way it goes round.
static func random_orbit(random: RandomNumberGenerator) -> Dictionary:
	return {
		"lean": deg_to_rad(random.randf_range(LEAST_LEAN, MOST_LEAN)),
		"turn": random.randf_range(0.0, TAU),
		"start": random.randf_range(0.0, TAU),
		"way": 1.0 if random.randf() < 0.5 else -1.0,
	}


## Where a mote on an orbit is at time t, around rect: [the point on the screen, its depth]. The depth goes from -1,
## behind the label, to 1, in front of it.
static func place(t: float, orbit: Dictionary, rect: Rect2) -> Array:
	var angle: float = orbit["start"] + t * ORBIT_SPEED * orbit["way"]
	var point := Vector3(cos(angle), sin(angle), 0.0)
	point = Basis(Vector3.RIGHT, orbit["lean"]) * point
	point = Basis(Vector3.BACK, orbit["turn"] + t * TURN_SPEED) * point
	var half := rect.size / 2.0 + REACH
	return [rect.get_center() + Vector2(point.x * half.x, point.y * half.y), point.z]


## Draws the parts of a mote that are behind the label (in_front false) or in front of it (in_front true), with its
## trail. Draw the parts behind first, then the label, then the parts in front.
static func draw(item: CanvasItem, t: float, orbit: Dictionary, rect: Rect2, colour: Color, in_front: bool) -> void:
	for back in range(TRAIL, -1, -1):
		var at := place(t - back * TRAIL_STEP, orbit, rect)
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
