class_name Strip
extends RefCounted
## The shape of a strip level, such as the Strip: a top-down level that is one long, narrow strip, which the screen shows
## as diagonal bands. See StripView.
##
## The game plays on the strip itself, as in the Arena: x runs along the strip and z across it, and both loop. A ship
## that leaves the strip's side edge comes back at the opposite side edge, at the same place along it. The strip's far
## end joins its start.
##
## The screen shows the strip turned, so that it runs down and to the right. The screen loops at its own edges too: a
## ship that leaves the right edge of the screen comes back at the left edge, on the next band down, and a ship that
## leaves the bottom edge comes back at the top, on the next band to the right. So the screen shows the strip as bands,
## with void between them, and the whole strip shows at once. The strip's length is the way across the screen's own loop:
## WIDTHS screens across and HEIGHTS screens down. So its far end meets its start on the screen too.
##
## Screen ways here are in metres, with +x to the right and +y down. Plane ways are Vector3, on x and z.

## The screen's own loop, in metres: how much of the plane fits on one screen. It is 16:9, a little more than the
## Arena's 160 by 90, so that each band is 30 m wide and the void between bands is wider still. See StripView.
const SCREEN := Vector2(184.0, 103.5)
## How many screen widths and screen heights the strip crosses from its start to its end.
const WIDTHS := 1
const HEIGHTS := 2
## How wide the strip is, in metres: room for 4 or 5 ships side by side.
const WIDTH := 30.0


## True in a strip level.
static func active() -> bool:
	return Levels.level().get("strip", false)


## How long the strip is, in metres: the length of its way across the screen's loop.
static func length() -> float:
	return way_on_screen().length()


## The strip's way across the screen from its start to its end, in metres.
static func way_on_screen() -> Vector2:
	return Vector2(SCREEN.x * WIDTHS, SCREEN.y * HEIGHTS)


## The angle of the bands, in radians, down from the screen's +x.
static func angle() -> float:
	return way_on_screen().angle()


## How far apart the bands are on the screen, from the middle of one to the middle of the next, in metres. The strip
## covers the screen's loop once, so the bands share the screen's area.
static func band_spacing() -> float:
	return SCREEN.x * SCREEN.y / length()


## Where a point of the plane shows on the screen, in metres from the middle of the screen, before the screen's loop.
static func to_screen(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z).rotated(angle())


## A way on the screen as a way on the plane. The sticks and the mouse give ways on the screen.
static func from_screen(way: Vector2) -> Vector3:
	var on_plane := way.rotated(-angle())
	return Vector3(on_plane.x, 0.0, on_plane.y)


## A way on the screen, in metres, brought into the screen's loop: the shortest way to a copy, as the players see it.
static func nearest_on_screen(way: Vector2) -> Vector2:
	return Vector2(way.x - SCREEN.x * roundf(way.x / SCREEN.x), way.y - SCREEN.y * roundf(way.y / SCREEN.y))


## The steps on the screen, in metres, to each copy of the strip that shows in a box around the middle of the screen,
## of this size in metres. Each copy is one band. The steps are the screen's loop: SCREEN.x across and SCREEN.y down.
static func copies_in(box: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	# A copy shows when its band comes near the box. The band is the strip's length, so steps that far out still count.
	var reach := box / 2.0 + Vector2.ONE * (length() / 2.0 + WIDTH)
	var across := ceili(reach.x / SCREEN.x)
	var down := ceili(reach.y / SCREEN.y)
	var half_box := box / 2.0
	for i in range(-across, across + 1):
		for j in range(-down, down + 1):
			var step := Vector2(i * SCREEN.x, j * SCREEN.y)
			if _band_meets_box(step, half_box):
				out.append(step)
	return out


## True when one copy of the strip, moved by step on the screen, comes into the box: a rectangle of this half size,
## around the middle of the screen.
static func _band_meets_box(step: Vector2, half_box: Vector2) -> bool:
	var along := Vector2.RIGHT.rotated(angle())
	var across := Vector2.DOWN.rotated(angle())
	var half_length := length() / 2.0
	var half_width := WIDTH / 2.0
	# The band is a rectangle. It meets the box unless a line between them keeps them apart: the box's two axes or the
	# band's two axes.
	var corners: Array[Vector2] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			corners.append(step + along * half_length * a + across * half_width * b)
	var low := corners[0]
	var high := corners[0]
	for corner in corners:
		low = low.min(corner)
		high = high.max(corner)
	if high.x < -half_box.x or low.x > half_box.x or high.y < -half_box.y or low.y > half_box.y:
		return false
	for axis: Vector2 in [along, across]:
		var reach := absf(axis.dot(Vector2(half_box.x, 0.0))) + absf(axis.dot(Vector2(0.0, half_box.y)))
		var own := half_length if axis == along else half_width
		if absf(axis.dot(step)) > reach + own:
			return false
	return true


## Where player number starts: along the middle of the strip, a quarter of its length apart. Players 1 and 2 start
## half the strip apart.
static func start_of(number: int) -> Vector3:
	var slot: int = [0, 2, 1, 3][number % 4]
	return Vector3(-length() / 2.0 + length() / 8.0 + slot * length() / 4.0, 0.0, 0.0)
