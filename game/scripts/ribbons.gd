class_name Ribbons
extends Node3D
## The ribbons of light that ships leave behind them while their afterburner burns, as light cycles leave walls.
## A ribbon has a shape across it, which its ship gives: blades that run out from its spine, each at an angle around
## the ship's long axis (see Ship.ribbon_blades). The first ship's ribbon is flat, in the plane of its wings: two
## blades, out to the left and to the right. The tri-hump ship's has three blades, one along each hump. A blade can
## also start away from the spine, at its origin (see Ship.ribbon_origins). Each blade leaves the ship as long as the
## ship's ribbon reach, and fans out to twice that.
## When the afterburner stops, the ribbon fades away from its tip toward the ship, as fast as it was laid down.
## Each part of a ribbon has the colour of the ship's energy when it was laid. Colours follow Energy's rule:
## - A ship's hull goes through a ribbon, and takes damage. Its own too.
## - A ship's shield is held back by a ribbon, by the share that its colour blocks: a ribbon of the shield's
##   colour is a wall, and the shield keeps the hull off it; one of the opposite colour lets it through; others
##   bog it down, and the hull takes the share of damage that is not blocked.
## - A ribbon blocks the share of a bolt that its colour blocks. The rest of the bolt goes on.
## - A faded ribbon does all of this less. Ribbons push drones aside.
## A kind of ship can leave a cube tail in place of a ribbon: a trail of glowing cubes. The cubes ship does. Its strand
## is laid as any other, and follows the same rules, but CubeTail draws it and finds its hits. See CubeTail. In a
## top-down level, a cube tail is a band on the plane, as a ribbon is, so this finds its hits there.
## In Snake, tails have rules of their own: see deadly, longest, and tail_colour.

## A ribbon destroyed a ship. The ribbon's ship counts as the shooter, but in Snake, a ship's own tail is no one's kill.
signal body_destroyed(shooter: Ship, body: Body)
## A ship crashed into a ribbon.
signal ship_crashed(owner: Ship, ship: Ship)

## How often a ribbon gets a new point, in seconds.
const LAY_EVERY := 0.05
## A ship's wingspan, for a ship of size 1. See Ship._build().
const WINGSPAN := 3.6
## The flat ribbon's blades: out to the ship's right, and to its left. See Ship.ribbon_blades.
const FLAT: Array[float] = [0.0, 180.0]
## How long a part of a ribbon takes to fan out to twice the wingspan, in seconds.
const FAN_TIME := 1.0
## How far behind the ship's centre a ribbon leaves it, for a ship of size 1: at the rim of the shield at the back,
## which is about as wide as the wings. So the ribbon flows out of the shield.
const TAIL := 1.0
## Bands of light flow along a ribbon, away from the ship, as they flow across the shield into it. A band comes
## every BAND_TIME seconds of ribbon, and moves BAND_SPEED seconds of ribbon each second.
const BAND_TIME := 0.3
const BAND_SPEED := 1.5
## After the afterburner stops, the ribbon stays whole this long, then fades from its tip. Each part fades over
## this time, so the eroding end is soft.
const FADE_TIME := 0.4
## A shield held back by this share, or more, meets a wall: the ship can not pass.
const WALL := 0.99
## The damage that going through an opaque ribbon does to a ship's hull. Full health is 1.
const CRASH_DAMAGE := 0.5
## How hard a ribbon bogs down a shield that it holds back: the speed into the ribbon falls by this much a second,
## times the share that it holds back.
const BOG := 6.0
## A ship does not crash into the part of its own ribbon that it laid in this many seconds before now, or, once
## the afterburner has stopped, before it stopped: the ship is still on that part when it lets go.
const OWN_SAFE_TIME := 0.4
## A crash counts once, until the ship has been clear of that ribbon this long.
const CRASH_AGAIN_AFTER := 0.3
## How thick a ribbon looks, so that it shows when it is seen edge on. Each long edge has a strip this wide
## that stands across the ribbon. It is only for the picture: crashes use the flat ribbon.
const THICKNESS := 0.6
## Online, the newest point of a ribbon is a little behind its ship at now, and the last piece runs on to the ship. A
## piece longer than this, in metres, is a jump, as through the wormhole, and is not drawn.
const LONGEST_RUN_ON := 40.0
## Parts fainter than this do nothing.
const FAINTEST := 0.05
## Points are checked in groups of this many: a group far from a body is skipped.
const GROUP := 8
## How far past the bounds of a strand, or of a piece of it, a body is still near it, in metres. See _group_bounds().
const NEAR_MARGIN := 1.0


class Strand:
	var ship: Ship
	## The middle of the ribbon at each point. The points run on from the first without wrapping, so that the
	## ribbon is drawn in one piece; the neighbour noodles draw its copies.
	var points: Array[Vector3] = []
	## The way of the ship's wings at each point, and its up.
	var sides: Array[Vector3] = []
	var ups: Array[Vector3] = []
	## The blades of the ribbon, as angles in degrees around the ship's long axis, from its right toward its up.
	var blades: Array[float] = []
	## Where each blade starts, for a ship of size 1: how far to the ship's right, and how far up, from the spine.
	## Empty when every blade starts at the spine.
	var origins: Array[Vector2] = []
	## How long each blade is at the ship, for a ship of size 1.
	var reach := WINGSPAN / 2.0
	## When each point was laid.
	var laid: Array[float] = []
	## When the first point was laid. It stays when that point fades out.
	var started := 0.0
	## When the afterburner stopped. INF while it burns.
	var stopped := INF
	## The hue of each point, the ship's when it was laid.
	var hues: Array[float] = []
	## Online: the strand's number in the host's game, and the number of its last point, counted from its first point
	## ever. Faded points leave the front, so the first point that is left can have any number.
	var serial := 0
	var last_index := -1


var strands: Array[Strand] = []
## Draws every ribbon. Images draws copies of it in the neighbour noodles.
var drawing := MeshInstance3D.new()
## The cubes of the strands that are cube tails. Its own drawing draws them.
var cube_tails := CubeTail.new(self)
## The time now, in seconds since the ribbons started.
var time := 0.0
## In Snake, a tail destroys any ship that touches it, at once, shield or not. The tail's ship gets the kill, but a ship
## that touches its own tail is no one's kill. See Snake.
var deadly := false
## How much of its burn a tail keeps while its ship burns on, in seconds. Past that, the far end of the tail fades as
## the ship lays more, as fast as it lays it, so the tail follows the ship as a snake's does. INF: a tail keeps all of
## its burn until the burn stops, as in Classic. See Snake.TAIL_TIME.
var longest := INF
## The one colour of every tail, as in Snake, or a colour with no alpha, when each part of a tail has the colour of the
## energy that laid it. Only the picture uses it: a part's hue still sets what it blocks.
var tail_colour := Color(0.0, 0.0, 0.0, 0.0)

var _mesh := ArrayMesh.new()
## The strand each ship is laying now, by ship.
var _laying := {}
var _since_laid := {}
## When each ship last touched each strand, by "ship id:strand id".
var _touched := {}
## Online, on a joiner: the host's game lays every ribbon, and decides every crash. This only fades and draws the
## points that the host sends. See take_strand().
var follows_host := false
## The world draws the ribbons once each frame, with redraw(): online, after it puts each ship at now; offline, after
## the frame's steps. step() then does not draw them.
var drawn_by_caller := false
## Online, the strand that a joiner keeps for each of the host's strands, by its serial.
var _by_serial := {}
var _next_serial := 0
## Each strand's _group_bounds(), by strand. Every body and every bolt tests the same groups of points, so step()
## finds them once, after the strands change. See _bounds_of().
var _bounds := {}
## How long after a strand stops the host still sends it, in seconds, so that a lost message does not lose its end.
const SEND_AFTER_STOP := 1.0
## How many of a strand's newest points each message carries. A message goes each LAY_EVERY, so a lost message does
## not lose a point.
const POINTS_PER_MESSAGE := 4


func _init() -> void:
	drawing.mesh = _mesh
	drawing.material_override = Looks.glow(Color.WHITE, 0.45)
	add_child(drawing)
	add_child(cube_tails)


## Lays, fades, and draws the ribbons, and crashes bodies into them.
func step(delta: float, ships: Array[Ship], bodies: Array[Body]) -> void:
	time += delta
	if not follows_host:
		for ship in ships:
			_lay(ship, delta)
	_fade()
	cube_tails.sync()
	_bounds.clear()
	for strand in strands:
		# In a top-down level, a cube tail is a band, as a ribbon is, so it has bounds too.
		if Space.planar or not cube_tails.owns(strand):
			_bounds[strand] = _group_bounds(strand)
	if not follows_host:
		for body in bodies:
			if body.alive:
				_crash(body, delta)
	if not drawn_by_caller:
		_draw()


## Draws the ribbons now. The world calls it once each frame. Online, it calls it once it has put each ship at now, so
## that each laying ribbon runs on to its ship as the players see it.
func redraw() -> void:
	_draw()


## Online, on the host: the strands that a message should carry: each strand that a ship lays now, or that stopped
## less than SEND_AFTER_STOP ago.
func strands_to_send() -> Array[Strand]:
	var sending: Array[Strand] = []
	for strand in strands:
		if strand.stopped == INF or time - strand.stopped < SEND_AFTER_STOP:
			sending.append(strand)
	return sending


## Online, on a joiner: takes a strand from the host's game, laid by ship: when it started and stopped, its blades
## and reach, and some of its newest points. Each point is [index, point, side, up, laid, hue]. It adds the points
## after the last one that it has, and skips the rest. A strand that it does not have yet starts with the first of
## them.
func take_strand(ship: Ship, serial: int, started: float, stopped: float, blades: Array[float], reach: float,
		points: Array) -> void:
	_bounds.clear()
	var strand: Strand = _by_serial.get(serial)
	if strand == null:
		if stopped != INF and time - stopped > FADE_TIME + SEND_AFTER_STOP:
			return
		strand = Strand.new()
		strand.ship = ship
		strand.serial = serial
		strand.started = started
		strand.blades = blades
		strand.reach = reach
		# The host does not send the origins. They come from the ship's kind, which the joiner knows.
		strand.origins = ship.ribbon_origins.duplicate()
		strands.append(strand)
		_by_serial[serial] = strand
	for each: Array in points:
		if each[0] <= strand.last_index:
			continue
		strand.last_index = each[0]
		strand.points.append(each[1] if strand.points.is_empty() else strand.points[-1] + Space.offset(strand.points[-1], each[1]))
		strand.sides.append(each[2])
		strand.ups.append(each[3])
		strand.laid.append(each[4])
		strand.hues.append(each[5])
	strand.stopped = stopped
	if stopped == INF:
		_laying[ship] = strand
	elif _laying.get(ship) == strand:
		_laying.erase(ship)


## Ends the ribbon that a ship lays now, as when it jumps through the wormhole. If the afterburner still burns, the
## ship starts a new ribbon where it is, so that no ribbon crosses the gap.
func cut(ship: Ship) -> void:
	var strand: Strand = _laying.get(ship)
	if strand != null:
		strand.stopped = time
		_laying.erase(ship)


## Takes away a ship's ribbons, when the ship leaves the game.
func forget(ship: Ship) -> void:
	strands = strands.filter(func(strand: Strand) -> bool: return strand.ship != ship)
	_laying.erase(ship)
	_bounds.clear()


## How bright a point of a strand is now, from 0 to 1.
func brightness(strand: Strand, index: int) -> float:
	var gone_at := INF if strand.stopped == INF else strand.stopped + FADE_TIME + (strand.laid[index] - strand.started)
	if longest < INF:
		gone_at = minf(gone_at, strand.laid[index] + longest + FADE_TIME)
	if gone_at == INF:
		return 1.0
	return clampf((gone_at - time) / FADE_TIME, 0.0, 1.0)


## The colour of a tail's part of a hue, in the picture: the energy's colour, or the one colour of every tail.
func colour_of(hue: float) -> Color:
	return tail_colour if tail_colour.a > 0.0 else Energy.colour(hue)


## In a top-down level: true when a ball touches a tail. The part of ship's own tail that it laid just now does not
## count, as for a crash, and nor do parts too faint to crash into.
func touches(centre: Vector3, radius: float, ship: Ship = null) -> bool:
	for strand in strands:
		if not _touch_on_plane(strand, centre, radius, strand.ship == ship).is_empty():
			return true
	return false


## In a top-down level: how far a point is from the nearest tail, up to reach, in metres. Nearly 0 in a tail.
func room_at(point: Vector3, reach: float) -> float:
	var room := reach
	for strand in strands:
		var touch := _touch_on_plane(strand, point, room, false)
		if not touch.is_empty():
			room = minf(room, (touch[0] as Vector3).length())
	return room


## How long each blade of a strand is at a point now: half the width of a flat ribbon.
func half_width(strand: Strand, index: int) -> float:
	var fanned := clampf((time - strand.laid[index]) / FAN_TIME, 0.0, 1.0)
	return strand.reach * strand.ship.size * (1.0 + fanned)


## The way a blade runs out from the spine of a strand at a point.
static func blade_way(strand: Strand, index: int, blade: int) -> Vector3:
	var angle := deg_to_rad(strand.blades[blade])
	return strand.sides[index] * cos(angle) + strand.ups[index] * sin(angle)


## Where a blade of a strand starts at a point, from the spine: zero when it starts at the spine.
static func blade_origin(strand: Strand, index: int, blade: int) -> Vector3:
	if blade >= strand.origins.size():
		return Vector3.ZERO
	var origin := strand.origins[blade] * strand.ship.size
	return strand.sides[index] * origin.x + strand.ups[index] * origin.y


## Where a line first meets a ribbon, other than the strands in passed: a dictionary with the distance along
## the line, the strand, its hue there, and how bright it is. Empty when it meets none.
func first_hit(origin: Vector3, direction: Vector3, max_range: float, passed: Array = []) -> Dictionary:
	# In a top-down level, a ribbon is a band on the plane, and so is a cube tail. See _meets_band().
	var on_plane := Space.planar
	var hit := {} if on_plane else cube_tails.first_hit(origin, direction, max_range, passed)
	var nearest: float = hit.get("distance", INF)
	var end := direction * max_range
	for strand in strands:
		if strand in passed or (cube_tails.owns(strand) and not on_plane):
			continue
		var bounds := _bounds_of(strand)
		if not _near_strand(bounds, origin, max_range):
			continue
		for start in range(0, strand.points.size() - 1, GROUP):
			if not _near_group(bounds, start, origin, max_range):
				continue
			for i in range(start, mini(start + GROUP, strand.points.size() - 1)):
				if not _near_piece(strand, bounds, i, origin, max_range):
					continue
				if (brightness(strand, i) + brightness(strand, i + 1)) / 2.0 < FAINTEST:
					continue
				if on_plane:
					var meets := _meets_band(strand, i, origin, direction, max_range)
					if meets < nearest:
						nearest = meets
						hit = {"distance": nearest, "strand": strand, "hue": strand.hues[i],
								"brightness": (brightness(strand, i) + brightness(strand, i + 1)) / 2.0}
					continue
				for blade in strand.blades.size():
					var corners := _corners(strand, i, origin, blade)
					for triangle in [[0, 1, 2], [2, 1, 3]]:
						var meets: Variant = Geometry3D.segment_intersects_triangle(Vector3.ZERO, end, corners[triangle[0]], corners[triangle[1]], corners[triangle[2]])
						if meets != null and (meets as Vector3).length() < nearest:
							nearest = (meets as Vector3).length()
							var bright := (brightness(strand, i) + brightness(strand, i + 1)) / 2.0
							hit = {"distance": nearest, "strand": strand, "hue": strand.hues[i], "brightness": bright}
	return hit


func _lay(ship: Ship, delta: float) -> void:
	var burning := ship.alive and ship.boosting
	var strand: Strand = _laying.get(ship)
	if not burning:
		if strand != null:
			strand.stopped = time
			_laying.erase(ship)
		return
	if strand == null:
		strand = Strand.new()
		strand.ship = ship
		strand.started = time
		strand.blades = ship.ribbon_blades.duplicate()
		strand.origins = ship.ribbon_origins.duplicate()
		strand.reach = ship.ribbon_reach
		strand.serial = _next_serial
		_next_serial = (_next_serial + 1) % 65536
		strands.append(strand)
		_laying[ship] = strand
		_since_laid[ship] = LAY_EVERY
	_since_laid[ship] += delta
	if _since_laid[ship] < LAY_EVERY:
		return
	_since_laid[ship] = 0.0
	var tail := ship.position + ship.basis.z * TAIL * ship.size
	if strand.points.is_empty():
		strand.points.append(tail)
	else:
		var last := strand.points[-1]
		strand.points.append(last + Space.offset(last, tail))
	strand.sides.append(ship.basis.x)
	strand.ups.append(ship.basis.y)
	strand.laid.append(time)
	strand.hues.append(ship.hue)
	strand.last_index += 1


## Takes away the points that have faded out, and the strands that have none left.
func _fade() -> void:
	var left: Array[Strand] = []
	for strand in strands:
		while strand.points.size() > 1 and brightness(strand, 0) <= 0.0 and brightness(strand, 1) <= 0.0:
			strand.points.pop_front()
			strand.sides.pop_front()
			strand.ups.pop_front()
			strand.laid.pop_front()
			strand.hues.pop_front()
		var gone := strand.stopped != INF and (strand.points.size() < 2 or brightness(strand, strand.points.size() - 1) <= 0.0)
		if not gone:
			left.append(strand)
		elif follows_host and time - strand.stopped < SEND_AFTER_STOP + FADE_TIME:
			# The host still sends it for a while. Keep it, faded, so that a late message does not start it again.
			left.append(strand)
		elif follows_host:
			_by_serial.erase(strand.serial)
	strands = left


## The four corners of one blade's part of a strand, from point i to i + 1, from a point near it, in its nearest
## copy: the near spine, the near edge, the far spine, and the far edge.
func _corners(strand: Strand, i: int, from: Vector3, blade: int) -> Array[Vector3]:
	var near := Space.offset(from, strand.points[i]) + blade_origin(strand, i, blade)
	var far := near - blade_origin(strand, i, blade) + (strand.points[i + 1] - strand.points[i]) + blade_origin(strand, i + 1, blade)
	var near_edge := blade_way(strand, i, blade) * half_width(strand, i)
	var far_edge := blade_way(strand, i + 1, blade) * half_width(strand, i + 1)
	return [near, near + near_edge, far, far + far_edge]


## A strand's _group_bounds(): the ones found last, while the strand has as many points as then and its ship has the
## same size, or new ones. The points change only in step(), which finds the bounds again after it changes them, and
## in take_strand() and forget(), which drop them.
func _bounds_of(strand: Strand) -> Array:
	var bounds: Array = _bounds.get(strand, [])
	if bounds.is_empty() or bounds[4] != strand.points.size() or bounds[5] != strand.ship.size:
		bounds = _group_bounds(strand)
		_bounds[strand] = bounds
	return bounds


## The bounds of a strand, with its blades. A touch or a hit skips the parts of the strand that they put out of reach.
## - A ball around each group of points: the middle point of each group, and how far the group reaches from it. See
##   _near_group().
## - A box around the whole strand: its middle, and how far it reaches from there along each axis. A strand is long and
##   thin, so a box leaves out much more than a ball. See _near_strand().
## - The strand's count of points and its ship's size, which _bounds_of() checks.
## - A ball around each piece of the strand, from point i to point i + 1: the way from point i to the middle of the
##   piece, and how far the piece reaches from its middle. See _near_piece().
## The margins cover rounding. A cube tail's band on the plane can reach further across than its blades. So its bounds
## cover that too.
func _group_bounds(strand: Strand) -> Array:
	var middles := PackedVector3Array()
	var reaches := PackedFloat64Array()
	var farthest_origin := 0.0
	for origin in strand.origins:
		farthest_origin = maxf(farthest_origin, origin.length())
	var widest := (2.0 * strand.reach + farthest_origin) * strand.ship.size
	if cube_tails.owns(strand):
		widest = maxf(widest, CubeTail.reach_across(strand.ship.size))
	for start in range(0, strand.points.size() - 1, GROUP):
		var last := mini(start + GROUP, strand.points.size() - 1)
		var middle := strand.points[(start + last) / 2]
		var spread := 0.0
		for i in range(start, last + 1):
			spread = maxf(spread, (strand.points[i] - middle).length())
		middles.append(middle)
		reaches.append(spread + widest)
	var low := strand.points[0] if not strand.points.is_empty() else Vector3.ZERO
	var high := low
	for point in strand.points:
		low = low.min(point)
		high = high.max(point)
	var box_reach := (high - low) / 2.0 + Vector3.ONE * (widest + NEAR_MARGIN)
	var to_piece_middles := PackedVector3Array()
	var piece_reaches := PackedFloat64Array()
	for i in strand.points.size() - 1:
		var half_way := (strand.points[i + 1] - strand.points[i]) / 2.0
		to_piece_middles.append(half_way)
		piece_reaches.append(half_way.length() + widest + NEAR_MARGIN)
	return [middles, reaches, (low + high) / 2.0, box_reach, strand.points.size(), strand.ship.size, to_piece_middles,
			piece_reaches]


## True when the group of points that starts at start may be within reach of a point. bounds are the strand's, from
## _group_bounds().
static func _near_group(bounds: Array, start: int, point: Vector3, reach: float) -> bool:
	var group := start / GROUP
	return Space.offset(bounds[0][group], point).length() <= bounds[1][group] + reach


## False when no part of a strand is within reach of a point, so that the strand is skipped at once. bounds are the
## strand's, from _group_bounds(). In a looping space, the copy of the point nearest to the box's middle is the copy
## nearest to the box, along each axis.
static func _near_strand(bounds: Array, point: Vector3, reach: float) -> bool:
	var out_of_box: Vector3 = Space.offset(bounds[2], point).abs() - bounds[3]
	return out_of_box.max(Vector3.ZERO).length() <= reach


## True when piece i of a strand, from point i to point i + 1, with its blades, may be within reach of a point. Only
## then do a touch and a hit test the piece's corners, which cost much more. The piece is in the copy that _corners()
## takes: the copy of point i nearest to the point. In a top-down level, the touches and the hits are on the plane,
## so this measures on the plane too. bounds are the strand's, from _group_bounds().
static func _near_piece(strand: Strand, bounds: Array, i: int, point: Vector3, reach: float) -> bool:
	var to_middle: Vector3 = Space.offset(point, strand.points[i]) + bounds[6][i]
	if Space.planar:
		to_middle.y = 0.0
	return to_middle.length() <= bounds[7][i] + reach


## Crashes a body into each ribbon it touches, at the nearest point of that ribbon.
func _crash(body: Body, delta: float) -> void:
	for strand in strands:
		var touch := _touch(strand, body.position, body.radius, strand.ship == body)
		if not touch.is_empty():
			_strike(body, strand, touch[0], touch[1], touch[2], touch[3], delta)
			if not body.alive:
				return


## Online: holds back a ship's saved state where it touches a ribbon, as the game holds back the ship, but hurts it
## not. ship is the state's ship, which gives its own ribbon. See ShipState.step().
func hold_back(state: ShipState, ship: Ship, delta: float) -> void:
	for strand in strands:
		var touch := _touch(strand, state.position, state.radius, strand.ship == ship)
		if touch.is_empty():
			continue
		var away := _away(touch[0], touch[1])
		push_back(state, state.radius, touch[0], away, hold(state, touch[0], touch[3], touch[2]), delta)


## Where a ball touches a strand: the way to the nearest point of the strand, the strand's face there, how bright
## it is, and its hue. Empty when the ball does not touch it. own skips the part that the ship laid just now.
func _touch(strand: Strand, centre: Vector3, radius: float, own: bool) -> Array:
	# In a top-down level, a cube tail is a band on the plane, as a ribbon is.
	if Space.planar:
		return _touch_on_plane(strand, centre, radius, own)
	if cube_tails.owns(strand):
		return cube_tails.touch(strand, centre, radius, own)
	var bounds := _bounds_of(strand)
	if not _near_strand(bounds, centre, radius):
		return []
	var nearest := Vector3.INF
	var facing := Vector3.ZERO
	var nearest_bright := 0.0
	var nearest_hue := 0.0
	for start in range(0, strand.points.size() - 1, GROUP):
		if not _near_group(bounds, start, centre, radius):
			continue
		for i in range(start, mini(start + GROUP, strand.points.size() - 1)):
			if own and minf(time, strand.stopped) - strand.laid[i] < OWN_SAFE_TIME:
				continue
			if not _near_piece(strand, bounds, i, centre, radius):
				continue
			var bright := (brightness(strand, i) + brightness(strand, i + 1)) / 2.0
			if bright < FAINTEST:
				continue
			for blade in strand.blades.size():
				var corners := _corners(strand, i, centre, blade)
				for triangle in [[0, 1, 2], [2, 1, 3]]:
					var closest := _closest_on_triangle(Vector3.ZERO, corners[triangle[0]], corners[triangle[1]], corners[triangle[2]])
					if closest.length() < radius and closest.length() < nearest.length():
						nearest = closest
						facing = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
						nearest_bright = bright
						nearest_hue = strand.hues[i]
	if nearest == Vector3.INF:
		return []
	return [nearest, facing, nearest_bright, nearest_hue]


## In a top-down level, where a ball touches a strand, as _touch() gives it. The ball and the ribbon are on one plane,
## so seen from above, a strand is a band along its spine, as wide as its blades reach across. A cube tail is a band
## as wide as its cubes reach across. The ball touches it when its edge reaches the band. The way out is along the
## plane, away from the spine, so that a ribbon that is a wall stops a ship that flies into it, from either side.
func _touch_on_plane(strand: Strand, centre: Vector3, radius: float, own: bool) -> Array:
	var bounds := _bounds_of(strand)
	if not _near_strand(bounds, centre, radius):
		return []
	var nearest_gap := INF
	var out := Vector3.ZERO
	var nearest_bright := 0.0
	var nearest_hue := 0.0
	for start in range(0, strand.points.size() - 1, GROUP):
		if not _near_group(bounds, start, centre, radius):
			continue
		for i in range(start, mini(start + GROUP, strand.points.size() - 1)):
			if own and minf(time, strand.stopped) - strand.laid[i] < OWN_SAFE_TIME:
				continue
			if not _near_piece(strand, bounds, i, centre, radius):
				continue
			var bright := (brightness(strand, i) + brightness(strand, i + 1)) / 2.0
			if bright < FAINTEST:
				continue
			# The spine from point i to i + 1, from the ball's centre, and the point of it nearest to the centre.
			var near := TopDown.flat(Space.offset(centre, strand.points[i]))
			var spine := TopDown.flat(strand.points[i + 1] - strand.points[i])
			var share := clampf(-near.dot(spine) / spine.length_squared(), 0.0, 1.0) if spine.length_squared() > 0.000001 else 0.0
			var to_spine := near + spine * share
			var gap := to_spine.length() - lerpf(_band_width(strand, i), _band_width(strand, i + 1), share)
			if gap >= radius or gap >= nearest_gap:
				continue
			nearest_gap = gap
			if to_spine.length() > 0.001:
				out = -to_spine.normalized()
			else:
				out = spine.cross(Vector3.UP).normalized() if spine.length() > 0.001 else Vector3.RIGHT
			nearest_bright = bright
			nearest_hue = strand.hues[i]
	if nearest_gap == INF:
		return []
	return [-out * maxf(nearest_gap, 0.001), out, nearest_bright, nearest_hue]


## In a top-down level, how far along a line it meets the band of a strand from point i to i + 1, seen from above: 0
## when the line starts in the band, and INF when it misses. The line and the band are on one plane.
func _meets_band(strand: Strand, i: int, origin: Vector3, direction: Vector3, max_range: float) -> float:
	var near := Space.offset(origin, strand.points[i])
	var far := near + (strand.points[i + 1] - strand.points[i])
	var near_side := _across(strand, i) * _band_width(strand, i)
	var far_side := _across(strand, i + 1) * _band_width(strand, i + 1)
	var corners := PackedVector2Array()
	for corner: Vector3 in [near - near_side, near + near_side, far + far_side, far - far_side]:
		corners.append(Vector2(corner.x, corner.z))
	if Geometry2D.is_point_in_polygon(Vector2.ZERO, corners):
		return 0.0
	var end := Vector2(direction.x, direction.z) * max_range
	var meets := INF
	for k in corners.size():
		var crossing: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, end, corners[k], corners[(k + 1) % corners.size()])
		if crossing != null:
			meets = minf(meets, (crossing as Vector2).length())
	return meets


## How far a strand reaches each side of its spine at a point, seen from above: the furthest that any blade reaches
## across, from where it starts. A cube tail reaches as far as its cubes. See CubeTail.reach_across().
func _band_width(strand: Strand, index: int) -> float:
	if cube_tails.owns(strand):
		return CubeTail.reach_across(strand.ship.size)
	var reach := half_width(strand, index)
	var widest := 0.0
	for blade in strand.blades.size():
		var start := strand.origins[blade].x * strand.ship.size if blade < strand.origins.size() else 0.0
		var end := start + cos(deg_to_rad(strand.blades[blade])) * reach
		widest = maxf(widest, maxf(absf(start), absf(end)))
	return widest


## The way across a strand at a point, along the plane: the ship's right when it laid the point.
static func _across(strand: Strand, index: int) -> Vector3:
	var across := TopDown.flat(strand.sides[index])
	return across.normalized() if across.length() > 0.001 else Vector3.RIGHT


## The way out of a ribbon, from a ball that touches it: away from the ribbon's face, on the ball's side.
static func _away(to_ribbon: Vector3, facing: Vector3) -> Vector3:
	if to_ribbon.length() < 0.001:
		return facing
	return -facing if facing.dot(to_ribbon) > 0.0 else facing


## Holds back a ship, or a ship's saved state, that touches a ribbon or a hue wall, by the share held. A wall pushes
## it back out and takes its speed into the ribbon. Less than a wall bogs it down. Returns true when it meets a wall.
static func push_back(mover: Object, radius: float, to_ribbon: Vector3, away: Vector3, held: float, delta: float) -> bool:
	var into: float = mover.velocity.dot(-away)
	if held >= WALL:
		mover.position = Space.wrap(mover.position + away * (radius - to_ribbon.length()))
		if into > 0.0:
			mover.velocity += away * into
		return true
	if held > 0.0 and into > 0.0:
		mover.velocity += away * into * (1.0 - exp(-BOG * held * delta))
	return false


## The share by which a ribbon of a hue and brightness holds back a ship's shield, where it touches the ribbon.
## No shield there, no hold.
static func hold(ship: Object, to_ribbon: Vector3, ribbon_hue: float, bright: float) -> float:
	if not ship.shield_blocks(to_ribbon):
		return 0.0
	return Energy.block(ship.hue, ribbon_hue) * bright


## A body touches a ribbon. to_ribbon is the way from the body to the nearest point of the ribbon, and facing is
## the ribbon's face there.
func _strike(body: Body, strand: Strand, to_ribbon: Vector3, facing: Vector3, bright: float, ribbon_hue: float, delta: float) -> void:
	var away := _away(to_ribbon, facing)
	var key := "%d:%d" % [body.get_instance_id(), strand.get_instance_id()]
	var first_touch: bool = time - _touched.get(key, -INF) > CRASH_AGAIN_AFTER
	_touched[key] = time
	if not body is Ship:
		# A drone is pushed aside, out of the ribbon.
		var push := away * (body.radius - to_ribbon.length())
		body.home += push
		body.position = Space.wrap(body.position + push)
		return
	var ship := body as Ship
	ship.note_threat(ribbon_hue)
	var held := hold(ship, to_ribbon, ribbon_hue, bright)
	# A wall: the ship is pushed back out, loses its speed into the ribbon, and is not hurt. Less: the shield bogs
	# down in the ribbon, but goes through.
	if push_back(ship, ship.radius, to_ribbon, away, held, delta):
		if first_touch:
			ship_crashed.emit(strand.ship, ship)
		return
	if not first_touch:
		return
	ship_crashed.emit(strand.ship, ship)
	if deadly:
		if ship.take_damage(INF):
			body_destroyed.emit(null if strand.ship == ship else strand.ship, ship)
		return
	if ship.take_damage(CRASH_DAMAGE * bright * (1.0 - held)):
		body_destroyed.emit(strand.ship, ship)


## The point of a triangle nearest to p. From Ericson, Real-Time Collision Detection, 5.1.5.
static func _closest_on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var denominator := 1.0 / (va + vb + vc)
	return a + ab * (vb * denominator) + ac * (vc * denominator)


## Builds the mesh of every ribbon again. Each point's colour is the ribbon's colour times how bright it is, and
## bands of light flow along it, away from the ship. A ribbon that is being laid runs on to the ship's tail.
func _draw() -> void:
	_mesh.clear_surfaces()
	cube_tails.draw()
	var triangles := PackedVector3Array()
	var colours := PackedColorArray()
	for strand in strands:
		if cube_tails.owns(strand):
			continue
		var centres := PackedVector3Array(strand.points)
		var sides := PackedVector3Array(strand.sides)
		var ups := PackedVector3Array(strand.ups)
		var halves := PackedFloat64Array()
		var shades := PackedColorArray()
		for i in strand.points.size():
			halves.append(half_width(strand, i))
			shades.append(colour_of(strand.hues[i]) * brightness(strand, i) * _band(strand.laid[i]))
		if _laying.get(strand.ship) == strand and not centres.is_empty():
			var ship := strand.ship
			var tail := ship.position + ship.basis.z * TAIL * ship.size
			var run_on := Space.offset(centres[-1], tail)
			if run_on.length() <= LONGEST_RUN_ON:
				centres.append(centres[-1] + run_on)
				sides.append(ship.basis.x)
				ups.append(ship.basis.y)
				halves.append(strand.reach * ship.size)
				shades.append(colour_of(ship.hue) * _band(time))
		var pieces := centres.size() - 1
		if pieces < 1:
			continue
		# The mesh grows once for each strand, and each piece fills its part. This is much faster than to add each
		# corner on its own, because the ribbons are drawn again each frame.
		var at := triangles.size()
		triangles.resize(at + strand.blades.size() * pieces * PIECE_CORNERS)
		colours.resize(triangles.size())
		for blade in strand.blades.size():
			var cosine := cos(deg_to_rad(strand.blades[blade]))
			var sine := sin(deg_to_rad(strand.blades[blade]))
			var origin := strand.origins[blade] * strand.ship.size if blade < strand.origins.size() else Vector2.ZERO
			# Where the blade starts at each point, and the way from there to its edge. Two pieces meet at each point,
			# and both use these.
			var starts := PackedVector3Array()
			var edges := PackedVector3Array()
			starts.resize(centres.size())
			edges.resize(centres.size())
			for i in centres.size():
				starts[i] = centres[i] + sides[i] * origin.x + ups[i] * origin.y
				edges[i] = (sides[i] * cosine + ups[i] * sine) * halves[i]
			for i in pieces:
				_draw_piece(triangles, colours, at, starts[i], edges[i], shades[i], starts[i + 1], edges[i + 1], shades[i + 1])
				at += PIECE_CORNERS
	if triangles.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = triangles
	arrays[Mesh.ARRAY_COLOR] = colours
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## How bright the band of light is on the part of a ribbon laid at a time.
func _band(laid: float) -> float:
	return 0.75 + 0.25 * sin(TAU * (laid + BAND_SPEED * time) / BAND_TIME)


## The corners of the triangles of one piece of one blade: two triangles for the flat piece, and two for the strip
## along its edge.
const PIECE_CORNERS := 12


## One piece of one blade of a ribbon, from a near spine point and edge to a far one: the flat piece, and a strip
## along its outer edge, across it, so that it shows when it is seen edge on. It fills PIECE_CORNERS corners of the
## mesh, from at.
static func _draw_piece(triangles: PackedVector3Array, colours: PackedColorArray, at: int, near: Vector3, near_edge: Vector3, near_shade: Color, far: Vector3, far_edge: Vector3, far_shade: Color) -> void:
	var near_out := near + near_edge
	var far_out := far + far_edge
	triangles[at] = near
	triangles[at + 1] = near_out
	triangles[at + 2] = far
	triangles[at + 3] = far
	triangles[at + 4] = near_out
	triangles[at + 5] = far_out
	var across := (near_out - near).cross(far - near).normalized() * THICKNESS / 2.0
	triangles[at + 6] = near_out - across
	triangles[at + 7] = near_out + across
	triangles[at + 8] = far_out - across
	triangles[at + 9] = far_out - across
	triangles[at + 10] = near_out + across
	triangles[at + 11] = far_out + across
	# The corners at the near end take the near shade, and the corners at the far end the far shade.
	colours[at] = near_shade
	colours[at + 1] = near_shade
	colours[at + 2] = far_shade
	colours[at + 3] = far_shade
	colours[at + 4] = near_shade
	colours[at + 5] = far_shade
	colours[at + 6] = near_shade
	colours[at + 7] = near_shade
	colours[at + 8] = far_shade
	colours[at + 9] = far_shade
	colours[at + 10] = near_shade
	colours[at + 11] = far_shade
