class_name CubeTail
extends Node3D
## The cube tail: a trail of small glowing cubes that a ship leaves while its afterburner burns, in place of a ribbon.
## The cubes ship has one. ShipKinds says which kinds do: see KIND.
##
## A cube tail is a ribbon in all but its shape. Ribbons lays its strand as for any ribbon: the points, the times, the
## colours, the fade, and online, what the host sends. This turns each strand of a ship with a cube tail into cubes,
## and Ribbons asks it for the hits on them. So the tail follows the ribbon's rules (see Ribbons):
## - A ship's hull goes through the cubes, and takes damage once, as at a ribbon.
## - A ship's shield is held back by the share that a cube's colour blocks. A cube of the shield's colour is a wall:
##   the shield keeps the hull off it.
## - A bolt that meets a cube loses the share that the cube's colour blocks, once for each strand, as at a ribbon.
##   Bolts that pass between the cubes go on whole.
## - Cubes push drones aside. A faded cube does all of this less. A ship does not crash into the cubes that it has
##   just laid.
## In a top-down level, a cube tail is a band on the plane, as a ribbon is there, as wide as the box that its cubes fill
## (see reach_across()). So it stops ships and shots by the same rules as a ribbon, and nothing gets through its gaps.
## Ribbons finds those touches and hits itself, from the strand. See Ribbons._touch_on_plane().
##
## Each piece of the strand, from one point to the next, gets its own cubes. They fill a box around the ship's way,
## the big block's shape made bigger (see FILL_MIN): each cube is in the box as it was at one moment of the piece, and
## lines up with the ship's axes at that moment. Cubes do not touch each other. Their sizes are from SMALLEST to
## LARGEST of the ship's size, and lean small. There are few cubes for so much space, so the tail has gaps: ships get
## through it sometimes, and bolts most of the time. The cubes of a new piece come over the steps until the next
## point, a share in each step, so that no one step lays them all.
##
## Online, a joiner gets the strand's points from the host, and makes the same cubes: random numbers from the strand's
## serial and each point's number place them. So the host sends nothing more for a cube tail.
##
## The cubes do not move, and the shader works out how bright each one is. Each tail has a number, and the shader keeps
## when each tail fades. So the game writes a cube into the drawing once when it is laid and once when it goes, and
## writes one number when a tail stops. All cubes are one MultiMesh, so each copy of the noodle draws them all at once.

## The value of "tail" in a kind of ShipKinds that gives that kind a cube tail. Other kinds lay ribbons.
const KIND := "cubes"
## The ship's size, for a ship of size 1, in metres: about the edge of the cubes ship's big block. Cube sizes are
## shares of it.
const SHIP_SPAN := 2.0
## The largest cube and the smallest cube, as shares of the ship's size.
const LARGEST := 0.5
const SMALLEST := 1.0 / 6.0
## Sizes lean small: a cube's size is a random number to this power, from SMALLEST to LARGEST.
const SIZE_LEAN := 1.6
## The space that the cubes fill, around the ship's middle, for a ship of size 1: a box along the ship's right, up,
## and back. It has the shape of the big block across the way, made bigger, so that its diagonal across is 7.2 m: as
## wide as the wedge's ribbon when it has fanned out, which is twice the wingspan. So it is 5.7 m wide and 4.4 m tall.
## Along the way, it is as deep as the block.
const FILL_MIN := Vector3(-2.85, -2.2, CubesModel.BLOCK_MIN.z)
const FILL_MAX := Vector3(2.85, 2.2, CubesModel.BLOCK_MAX.z)
## How many cubes the tail has for each metre that the ship flies, for a ship of size 1. A ship that crosses the tail
## gets through it about one time in seven, and a bolt nineteen times in twenty. A bigger ship has bigger cubes, and
## fewer of them to a metre, so its tail looks the same.
const PER_METRE := 0.4
## The least room between two cubes, in metres, for a ship of size 1.
const GAP := 0.08
## How many places a cube tries before it shrinks, and how many times it shrinks before it gives up.
const TRIES := 6
const SHRINKS := 2
const SHRINK := 0.75
## Ribbons lays a point every LAY_EVERY, which is 3 steps. Each step lays a third of the newest piece's cubes. A strand
## that has stopped lays no more points, so it lays the rest at once.
const SPREAD := 3
## The size of a cell of the grid that finds the cubes near a point, in metres. A loop's cells divide it evenly, so
## they are a little larger there.
const CELL := 4.0
## While a tail burns, its cubes do not fade. Until it stops, the shader takes this as its fade time, which does not
## come.
const NEVER := 1.0e9
## How many tails can have cubes at once. The shader keeps a fade time for each. See MOST_TAILS in the shader.
const MOST_TAILS := 128
## How many cubes the drawing has room for at first. It grows when it needs more.
const FIRST_ROOM := 16384
## How many numbers the drawing keeps for each cube: its place and turn, its colour, and its custom data.
const FLOATS_PER_CUBE := 20
## How far a cube's corners are from its middle, for each metre of half its edge.
const SQRT_3 := 1.7320508075688772
const SHADER := preload("res://shaders/noodle_cubes.gdshader")

## Draws every cube. Images draws copies of it in the neighbour noodles. See World.
var drawing := MultiMeshInstance3D.new()
## How many cubes the tails have for each metre: PER_METRE. Tests make it more, to check the rules where cubes crowd.
var per_metre := PER_METRE


## The cubes of one strand.
class Trail:
	var strand: Ribbons.Strand
	## The pieces of the strand that have cubes, oldest first. A piece runs from one point to the next. For each, when
	## its first point was laid, how long it is, and its cubes' slots in the drawing.
	var starts := PackedFloat64Array()
	var lengths := PackedFloat32Array()
	var pieces: Array[PackedInt32Array] = []
	## The number of the newest point that has its piece, counted from the strand's first point ever, and when it
	## was laid.
	var last_index := -1
	var last_laid := -INF
	## The strand's stop time, as its cubes last took it. INF while it burns.
	var stopped := INF
	## The tail's number in the shader, or -1 when it has none, and so no cubes.
	var number := -1
	## The cubes of the newest piece, largest first, and how many of them are laid. Each is -edge and the cube's
	## number. The piece's frames, and the number of its end point.
	var to_lay: Array[Vector2] = []
	var next_cube := 0
	var piece_a: Frame
	var piece_b: Frame
	var piece_index := -1


## A frame of the ship at one moment of a piece: where its strand point is, its axes, when, and its hue.
class Frame:
	var point := Vector3.ZERO
	var x := Vector3.RIGHT
	var y := Vector3.UP
	var z := Vector3.BACK
	var laid := 0.0
	var hue := 0.0

	## The frame between from and to, at a share of the way.
	static func between(from: Frame, to: Frame, share: float) -> Frame:
		var frame := Frame.new()
		frame.point = from.point.lerp(to.point, share)
		frame.x = from.x.lerp(to.x, share).normalized()
		var up := from.y.lerp(to.y, share)
		frame.y = (up - frame.x * frame.x.dot(up)).normalized()
		frame.z = frame.x.cross(frame.y)
		frame.laid = lerpf(from.laid, to.laid, share)
		frame.hue = from.hue if share < 0.5 else to.hue
		return frame


var _ribbons: Ribbons
var _cubes := MultiMesh.new()
var _material := ShaderMaterial.new()
## The trail of each strand that has cubes, by strand.
var _trails := {}
## For each tail number: when its cubes fade out, less when each was laid. NEVER while it burns. The shader keeps a
## copy. The numbers that no tail has.
var _tail_fades := PackedFloat32Array()
var _free_numbers := PackedInt32Array()
## Whether each strand has cubes, by strand.
var _has_cubes := {}
## Each cube, by its slot in the drawing: its middle, in its strand's copy of space; its axes; half its edge; when it
## was laid; its hue; its strand; and the key of its cell in the grid. A slot with no strand is free.
var _middle := PackedVector3Array()
var _x := PackedVector3Array()
var _y := PackedVector3Array()
var _z := PackedVector3Array()
var _half := PackedFloat32Array()
var _laid := PackedFloat64Array()
var _hue := PackedFloat32Array()
var _strand: Array = []
var _cell_key := PackedInt64Array()
## How many slots the drawing has, the slots that are free, how many slots the drawing draws, and how many cubes there
## are.
var _capacity := 0
var _free := PackedInt32Array()
var _used := 0
var _live := 0
## The grid: the slots of the cubes whose middles are in each cell, by the cell's key.
var _cells := {}
## The size of space that the grid was laid out for, how many cells each looping axis has (0 for an open axis), and
## how big a cell is along each axis.
var _grid_space := -Vector3.ONE
var _loops := Vector3i.ZERO
var _cell_size := Vector3.ONE * CELL
## The farthest that any cube reaches from its middle: half its diagonal.
var _widest := 0.0
## Changes whenever a cube comes or goes, so that a search that was kept is not used after.
var _version := 0
## The last search for cubes near a ball, by strand. The next search for the same ball uses it again.
var _near_centre := Vector3.INF
var _near_radius := -1.0
var _near_version := -1
var _near := {}
var _random := RandomNumberGenerator.new()


func _init(ribbons: Ribbons) -> void:
	_ribbons = ribbons
	_material.shader = SHADER
	_material.set_shader_parameter(&"fade_time", Ribbons.FADE_TIME)
	_tail_fades.resize(MOST_TAILS)
	_tail_fades.fill(NEVER)
	_material.set_shader_parameter(&"tail_fades", _tail_fades)
	for number in range(MOST_TAILS - 1, -1, -1):
		_free_numbers.append(number)
	_cubes.transform_format = MultiMesh.TRANSFORM_3D
	_cubes.use_colors = true
	_cubes.use_custom_data = true
	_cubes.mesh = _cube_mesh()
	_grow(FIRST_ROOM)
	drawing.multimesh = _cubes
	drawing.material_override = _material
	add_child(drawing)


## True when a ship lays a cube tail, and not a ribbon.
static func lays_cubes(ship: Ship) -> bool:
	return ShipKinds.ALL.get(ship.kind, {}).get("tail", "") == KIND


## How far the cubes of a ship of this size reach each side of the ship's way, in metres: to the side of the box that
## they fill. Seen from above, a cube tail is a band this far each side of its spine.
static func reach_across(size: float) -> float:
	return FILL_MAX.x * size


## True when a strand is a cube tail. Ribbons does not draw it, and asks this for its hits.
func owns(strand: Ribbons.Strand) -> bool:
	var known: Variant = _has_cubes.get(strand)
	if known == null:
		known = lays_cubes(strand.ship)
		_has_cubes[strand] = known
	return known


## How many cubes there are now.
func count() -> int:
	return _live


## The cubes of a strand, as their slots, oldest first. For tests.
func cubes_of(strand: Ribbons.Strand) -> PackedInt32Array:
	var slots := PackedInt32Array()
	var trail: Trail = _trails.get(strand)
	if trail != null:
		for piece in trail.pieces:
			slots.append_array(piece)
	return slots


## A cube by its slot, for tests: [its middle, its x, y, and z axes, half its edge, when it was laid, its hue].
func cube(slot: int) -> Array:
	return [_middle[slot], _x[slot], _y[slot], _z[slot], _half[slot], _laid[slot], _hue[slot]]


## Where the drawing puts a cube: its middle, in the copy of space that Space.wrap() gives, and its axes, as long as
## its edge.
func drawn(slot: int) -> Transform3D:
	var edge := _half[slot] * 2.0
	return Transform3D(Basis(_x[slot] * edge, _y[slot] * edge, _z[slot] * edge), Space.wrap(_middle[slot]))


## How bright a cube of a strand is now, from 0 to 1: the rule of Ribbons.brightness(), at the time it was laid.
func brightness(strand: Ribbons.Strand, slot: int) -> float:
	var gone_at := _gone_at(strand, slot)
	if gone_at == INF:
		return 1.0
	return clampf((gone_at - _ribbons.time) / Ribbons.FADE_TIME, 0.0, 1.0)


## Brings the cubes up to date with the strands: lays the cubes of each new piece, takes away the cubes of the pieces
## that faded out and of the strands that are gone, and starts the cubes of each strand that stopped fading. Ribbons
## calls it each step, after it lays and fades its strands.
func sync() -> void:
	_lay_out_grid()
	var kept := {}
	for strand in _ribbons.strands:
		kept[strand] = owns(strand)
	_has_cubes = kept
	for strand: Ribbons.Strand in _trails.keys():
		if not _has_cubes.has(strand):
			_drop(_trails[strand])
	var fades_changed := false
	for strand in _ribbons.strands:
		if not _has_cubes[strand]:
			continue
		var trail: Trail = _trails.get(strand)
		if trail == null:
			trail = Trail.new()
			trail.strand = strand
			_trails[strand] = trail
			_number(trail)
			trail.stopped = NAN  # so that its fade is written below
		_take_faded(trail)
		_lay(trail)
		if trail.stopped != strand.stopped:
			trail.stopped = strand.stopped
			if trail.number >= 0:
				var fade := NEVER if strand.stopped == INF else strand.stopped + Ribbons.FADE_TIME - strand.started
				if _ribbons.longest < INF:
					# A tail that keeps only its newest burn fades while it burns too. See Ribbons.longest.
					fade = minf(fade, _ribbons.longest + Ribbons.FADE_TIME)
				_tail_fades[trail.number] = fade
				fades_changed = true
	if fades_changed:
		_material.set_shader_parameter(&"tail_fades", _tail_fades)
	_cubes.visible_instance_count = maxi(_used, 1)


## Takes away a trail and all its cubes, and frees its number.
func _drop(trail: Trail) -> void:
	_clear_trail(trail)
	if trail.number >= 0:
		_free_numbers.append(trail.number)
		trail.number = -1
	_trails.erase(trail.strand)


## Gives a new trail a number. When every number is taken, the oldest tail loses its cubes and gives up its number.
## With MOST_TAILS numbers, that does not happen in play.
func _number(trail: Trail) -> void:
	if _free_numbers.is_empty():
		var oldest: Trail = null
		for other: Trail in _trails.values():
			if other.number >= 0 and (oldest == null or other.strand.started < oldest.strand.started):
				oldest = other
		_clear_trail(oldest)
		_free_numbers.append(oldest.number)
		oldest.number = -1
	trail.number = _free_numbers[_free_numbers.size() - 1]
	_free_numbers.resize(_free_numbers.size() - 1)


## Takes away all the cubes of a trail, and the cubes that it still had to lay.
func _clear_trail(trail: Trail) -> void:
	for piece in trail.pieces:
		for slot in piece:
			_take_cube(slot)
	trail.pieces.clear()
	trail.starts.clear()
	trail.lengths.clear()
	trail.to_lay.clear()
	trail.next_cube = 0


## Tells the shader the time, so that each cube fades and its band of light flows, as on a ribbon. Ribbons calls it
## each time it draws.
func draw() -> void:
	_material.set_shader_parameter(&"now", _ribbons.time)
	_material.set_shader_parameter(&"band_flow", fposmod(Ribbons.BAND_SPEED * _ribbons.time / Ribbons.BAND_TIME, 1.0))


## Where a ball touches the cubes of a strand, as Ribbons._touch() gives it for a ribbon: the way from the ball's
## centre to the cubes, the way out of them, how bright they are, and their hue. Empty when the ball touches none.
## own skips the cubes that the ship laid just now.
## A ball can touch many cubes at once. The way out pushes it out of them all, so the cubes are a wall to a shield of
## their colour, and not a heap of balls to slip between. The nearest cube gives the brightness and the hue.
func touch(strand: Ribbons.Strand, centre: Vector3, radius: float, own: bool) -> Array:
	if _live == 0:
		return []
	var near: Variant = _cubes_near(centre, radius).get(strand)
	if near == null:
		return []
	var safe_from := minf(_ribbons.time, strand.stopped) - Ribbons.OWN_SAFE_TIME
	var outs: Array[Vector3] = []
	var needs: Array[float] = []
	var nearest := INF
	var nearest_slot := -1
	for slot: int in near:
		if own and _laid[slot] > safe_from:
			continue
		if brightness(strand, slot) < Ribbons.FAINTEST:
			continue
		# The ball's centre, from the cube's middle, along the cube's axes.
		var d := Space.offset(_middle[slot], centre)
		var h := _half[slot]
		var along := Vector3(d.dot(_x[slot]), d.dot(_y[slot]), d.dot(_z[slot]))
		var inside := along.clamp(-Vector3.ONE * h, Vector3.ONE * h)
		var to_cube := _x[slot] * inside.x + _y[slot] * inside.y + _z[slot] * inside.z - d
		var distance := to_cube.length()
		if distance >= radius:
			continue
		if distance > 0.0001:
			outs.append(-to_cube / distance)
			needs.append(radius - distance)
		else:
			# The centre is in the cube: out through the nearest face.
			var depths := Vector3.ONE * h - along.abs()
			var axis := 0 if depths.x <= depths.y and depths.x <= depths.z else (1 if depths.y <= depths.z else 2)
			var ways: Array[Vector3] = [_x[slot], _y[slot], _z[slot]]
			outs.append(ways[axis] * (1.0 if along[axis] >= 0.0 else -1.0))
			needs.append(radius + depths[axis])
			distance = 0.0
		if distance < nearest:
			nearest = distance
			nearest_slot = slot
	if nearest_slot < 0:
		return []
	# The push that moves the ball clear of every cube: each pass adds what a cube still needs, along its way out.
	var push := Vector3.ZERO
	for one_pass in 3:
		for i in outs.size():
			var short := needs[i] - push.dot(outs[i])
			if short > 0.0:
				push += outs[i] * short
	var away := push.normalized() if push.length() > 0.0001 else outs[0]
	var to_cubes := -away * maxf(radius - push.length(), 0.001)
	return [to_cubes, away, brightness(strand, nearest_slot), _hue[nearest_slot]]


## Where a line first meets a cube, other than the cubes of the strands in passed, as Ribbons.first_hit() gives it:
## the distance along the line, the strand, the cube's hue, and how bright it is. Empty when it meets none.
func first_hit(origin: Vector3, direction: Vector3, max_range: float, passed: Array = []) -> Dictionary:
	var hit := {}
	if _live == 0:
		return hit
	var nearest := INF
	var walked := 0.0
	var margin := Vector3.ONE * _widest
	var found: Array = []
	# The line goes in pieces no longer than a cell, so that a long line looks only at the cells along it.
	while walked < max_range:
		var piece := minf(CELL, max_range - walked)
		var start := origin + direction * walked
		var end := start + direction * piece
		found.clear()
		_gather(start.min(end) - margin, start.max(end) + margin, found)
		for slot: int in found:
			var strand: Ribbons.Strand = _strand[slot]
			if strand in passed:
				continue
			var shine := brightness(strand, slot)
			if shine < Ribbons.FAINTEST:
				continue
			var distance := _meets(Space.offset(start, _middle[slot]) + direction * walked, direction, slot)
			if distance <= max_range and distance < nearest:
				nearest = distance
				hit = {"distance": distance, "strand": strand, "hue": _hue[slot], "brightness": shine}
		walked += piece
		if nearest <= walked:
			break
	return hit


## How far along a line from the origin it meets a cube whose middle is at middle from the origin. INF when it misses.
func _meets(middle: Vector3, direction: Vector3, slot: int) -> float:
	var h := _half[slot]
	# Most lines miss the ball around the cube's corners, which is quick to find.
	var along := middle.dot(direction)
	var corner := h * SQRT_3
	if along < -corner or (middle - direction * along).length_squared() > corner * corner:
		return INF
	var span := Vector2(-INF, INF)
	span = _slab(span, middle, direction, _x[slot], h)
	span = _slab(span, middle, direction, _y[slot], h)
	span = _slab(span, middle, direction, _z[slot], h)
	if span.x > span.y or span.y < 0.0:
		return INF
	return maxf(span.x, 0.0)


## Where a line is between the two faces of a cube across one of its axes: span, the part of the line from where it
## goes in to where it comes out so far, cut to the part between those faces. The cube's middle is at middle from the
## line's origin.
static func _slab(span: Vector2, middle: Vector3, direction: Vector3, axis: Vector3, h: float) -> Vector2:
	var from := -middle.dot(axis)
	var way := direction.dot(axis)
	if absf(way) < 0.000001:
		return span if absf(from) <= h else Vector2(INF, -INF)
	var a := (-h - from) / way
	var b := (h - from) / way
	return Vector2(maxf(span.x, minf(a, b)), minf(span.y, maxf(a, b)))


## The slots of the cubes that may touch a ball, by strand. The same ball again, with no cube come or gone, gives the
## same lists.
func _cubes_near(centre: Vector3, radius: float) -> Dictionary:
	if centre == _near_centre and radius == _near_radius and _version == _near_version:
		return _near
	_near_centre = centre
	_near_radius = radius
	_near_version = _version
	_near = {}
	var found: Array = []
	var reach := Vector3.ONE * (radius + _widest)
	_gather(centre - reach, centre + reach, found)
	for slot: int in found:
		var strand: Ribbons.Strand = _strand[slot]
		var slots: Variant = _near.get(strand)
		if slots == null:
			_near[strand] = [slot]
		else:
			(slots as Array).append(slot)
	return _near


## Starts a piece for each new point of a trail's strand, and lays the next share of the newest piece's cubes.
func _lay(trail: Trail) -> void:
	var strand := trail.strand
	var count := strand.points.size()
	# The new points: those laid after the newest point that has its piece.
	var first_new := count
	while first_new > 0 and strand.laid[first_new - 1] > trail.last_laid:
		first_new -= 1
	for i in range(first_new, count):
		# Points that come together are the newest ones, in order. A joiner can miss some before them.
		var index := strand.last_index - (count - 1 - i)
		if i > 0 and trail.number >= 0:
			var before := index - 1 if i > first_new or trail.last_index < 0 else trail.last_index
			var from := _frame(strand, i - 1)
			var to := _frame(strand, i)
			# A gap of missed points becomes as many pieces, along the straight way between.
			var steps := maxi(index - before, 1)
			for step in steps:
				var a := Frame.between(from, to, float(step) / steps)
				var b := Frame.between(from, to, float(step + 1) / steps)
				_lay_piece(trail, before + step + 1, a, b)
		trail.last_index = index
		trail.last_laid = strand.laid[i]
	# Once the strand stops, no new point comes, so the rest of the piece goes now.
	var rest := trail.to_lay.size() - trail.next_cube
	_lay_cubes(trail, ceili(float(trail.to_lay.size()) / SPREAD) if strand.stopped == INF else rest)


## The frame of a strand at one of its points.
func _frame(strand: Ribbons.Strand, i: int) -> Frame:
	var frame := Frame.new()
	frame.point = strand.points[i]
	frame.x = strand.sides[i]
	frame.y = strand.ups[i]
	frame.z = frame.x.cross(frame.y)
	frame.laid = strand.laid[i]
	frame.hue = strand.hues[i]
	return frame


## Starts the cubes of one piece, from frame a to frame b, whose end point has number index. The strand's serial and
## the number give the random numbers, so every machine lays the same cubes. The rest of the piece before is laid
## first, so that the pieces are laid in order.
##
## The cubes spread evenly along the piece: each has its own share of the way, and a random place in that share. Its
## place across the piece is random, in the box as it was there. The largest cubes go first. A cube that touches
## another tries again, and then shrinks.
func _lay_piece(trail: Trail, index: int, a: Frame, b: Frame) -> void:
	_lay_cubes(trail, trail.to_lay.size())
	var strand := trail.strand
	var size := strand.ship.size
	var length := a.point.distance_to(b.point)
	_random.seed = _seed(strand.serial, index, -1)
	var count := floori(per_metre * length / size + _random.randf())
	# The largest cubes go first: each is -edge and its number, and they sort by -edge, then by number.
	var order: Array[Vector2] = []
	for j in count:
		_random.seed = _seed(strand.serial, index, j)
		order.append(Vector2(-_edge(size), j))
	order.sort()
	trail.starts.append(a.laid)
	trail.lengths.append(length)
	trail.pieces.append(PackedInt32Array())
	trail.to_lay = order
	trail.next_cube = 0
	trail.piece_a = a
	trail.piece_b = b
	trail.piece_index = index


## Lays up to most of the cubes of a trail's newest piece that are still to be laid.
func _lay_cubes(trail: Trail, most: int) -> void:
	if trail.next_cube >= trail.to_lay.size() or most <= 0:
		return
	var strand := trail.strand
	var size := strand.ship.size
	var gap := GAP * size
	var count := trail.to_lay.size()
	var newest := trail.pieces.size() - 1
	var slots := trail.pieces[newest]
	var others := _recent_cubes(trail, newest, size)
	var end := mini(trail.next_cube + most, count)
	for k in range(trail.next_cube, end):
		var j := int(trail.to_lay[k].y)
		_random.seed = _seed(strand.serial, trail.piece_index, j)
		_edge(size)  # the same numbers as when the piece started, so the place comes next
		var edge := -trail.to_lay[k].x
		for shrink in SHRINKS + 1:
			var placed := _place(strand, trail.piece_a, trail.piece_b, (j + 0.0) / count, 1.0 / count, edge / 2.0, size,
					gap, slots, others)
			if placed >= 0:
				slots.append(placed)
				break
			edge = maxf(edge * SHRINK, SMALLEST * SHIP_SPAN * size)
	trail.pieces[newest] = slots
	trail.next_cube = end
	_version += 1


## A cube's edge, from the next random number, in metres.
func _edge(size: float) -> float:
	return lerpf(SMALLEST, LARGEST, pow(_random.randf(), SIZE_LEAN)) * SHIP_SPAN * size


## Tries places for a cube of half edge h in its share of a piece, from share_start for share_length. Returns its new
## slot, or -1 when every place touches another cube.
func _place(strand: Ribbons.Strand, a: Frame, b: Frame, share_start: float, share_length: float, h: float, size: float,
		gap: float, mine: PackedInt32Array, others: PackedInt32Array) -> int:
	var low := FILL_MIN * size + Vector3.ONE * h
	var high := FILL_MAX * size - Vector3.ONE * h
	for attempt in TRIES:
		# The ship's axes at a moment of the piece, as Frame.between() works them out.
		var share := share_start + share_length * _random.randf()
		var x := a.x.lerp(b.x, share).normalized()
		var up := a.y.lerp(b.y, share)
		var y := (up - x * x.dot(up)).normalized()
		var z := x.cross(y)
		var local := Vector3(_random.randf_range(low.x, high.x), _random.randf_range(low.y, high.y),
				_random.randf_range(low.z, high.z))
		# The strand's point is at the back of the ship, Ribbons.TAIL behind its middle.
		var middle := a.point.lerp(b.point, share) + x * local.x + y * local.y + z * (local.z - Ribbons.TAIL * size)
		if _clear(middle, x, y, z, h, gap, mine) and _clear(middle, x, y, z, h, gap, others):
			return _add_cube(strand, middle, x, y, z, h, lerpf(a.laid, b.laid, share), a.hue if share < 0.5 else b.hue)
	return -1


## The slots of the cubes of the pieces of a trail before its piece number newest that that piece's cubes can reach.
func _recent_cubes(trail: Trail, newest: int, size: float) -> PackedInt32Array:
	var slots := PackedInt32Array()
	var reach := (FILL_MAX.z - FILL_MIN.z + 2.0 * LARGEST * SHIP_SPAN + GAP) * size
	var walked := 0.0
	var i := newest - 1
	while i >= 0 and walked <= reach and newest - i <= 64:
		slots.append_array(trail.pieces[i])
		walked += trail.lengths[i]
		i -= 1
	return slots


## True when a cube at middle, with axes x, y, and z and half edge h, keeps at least gap from each cube in slots.
## Two boxes are apart when some axis of either box has a gap between them. This tries the six axes of their faces,
## and calls the boxes too close when none has the gap, which can be wrong only on the safe side.
func _clear(middle: Vector3, x: Vector3, y: Vector3, z: Vector3, h: float, gap: float, slots: PackedInt32Array) -> bool:
	for slot in slots:
		var d := middle - _middle[slot]
		var other := _half[slot]
		var apart := (h + other) * SQRT_3 + gap
		if d.length_squared() >= apart * apart:
			continue
		var ox := _x[slot]
		var oy := _y[slot]
		var oz := _z[slot]
		if _apart_along(x, d, h, other, ox, oy, oz, gap) or _apart_along(y, d, h, other, ox, oy, oz, gap) \
				or _apart_along(z, d, h, other, ox, oy, oz, gap) or _apart_along(ox, d, other, h, x, y, z, gap) \
				or _apart_along(oy, d, other, h, x, y, z, gap) or _apart_along(oz, d, other, h, x, y, z, gap):
			continue
		return false
	return true


## True when two boxes have at least gap between them along one axis of the first box. The first box has half edge
## h. The second has half edge other, and axes x, y, and z. d goes from one box's middle to the other's.
static func _apart_along(axis: Vector3, d: Vector3, h: float, other: float, x: Vector3, y: Vector3, z: Vector3,
		gap: float) -> bool:
	return absf(d.dot(axis)) >= h + other * (absf(axis.dot(x)) + absf(axis.dot(y)) + absf(axis.dot(z))) + gap


## Adds a cube, and returns its slot.
func _add_cube(strand: Ribbons.Strand, middle: Vector3, x: Vector3, y: Vector3, z: Vector3, h: float, laid: float,
		hue: float) -> int:
	var slot := _take_slot()
	_middle[slot] = middle
	_x[slot] = x
	_y[slot] = y
	_z[slot] = z
	_half[slot] = h
	_laid[slot] = laid
	_hue[slot] = hue
	_strand[slot] = strand
	_widest = maxf(_widest, h * SQRT_3)
	_put_in_grid(slot)
	_write(slot)
	return slot


## Takes away the cubes of the pieces whose first point has faded out and gone from the strand.
func _take_faded(trail: Trail) -> void:
	var strand := trail.strand
	var oldest := strand.laid[0] if not strand.laid.is_empty() else INF
	while not trail.pieces.is_empty() and trail.starts[0] < oldest:
		for slot in trail.pieces[0]:
			_take_cube(slot)
		trail.pieces.pop_front()
		trail.starts.remove_at(0)
		trail.lengths.remove_at(0)
	if trail.pieces.is_empty():
		trail.to_lay.clear()
		trail.next_cube = 0


## A free slot in the drawing, which grows when it is full.
func _take_slot() -> int:
	var slot := _used
	if not _free.is_empty():
		slot = _free[_free.size() - 1]
		_free.resize(_free.size() - 1)
	if slot >= _capacity:
		_grow(_capacity * 2)
	_used = maxi(_used, slot + 1)
	_live += 1
	return slot


## Takes a cube away: out of the grid and out of the drawing. Its slot is free.
func _take_cube(slot: int) -> void:
	var cell: Array = _cells.get(_cell_key[slot], [])
	cell.erase(slot)
	if cell.is_empty():
		_cells.erase(_cell_key[slot])
	_strand[slot] = null
	_cubes.set_instance_custom_data(slot, Color(-1.0, 0.0, 0.0, 0.0))
	_free.append(slot)
	_live -= 1
	_version += 1
	if _live == 0:
		_used = 0
		_free.clear()
	while _used > 0 and _strand[_used - 1] == null:
		_used -= 1


## Makes room for capacity cubes. A MultiMesh loses its cubes when it grows, so they go back in: all at once, when the
## renderer keeps them, or else one by one.
func _grow(capacity: int) -> void:
	var kept := _cubes.buffer if _used > 0 else PackedFloat32Array()
	_capacity = capacity
	_middle.resize(capacity)
	_x.resize(capacity)
	_y.resize(capacity)
	_z.resize(capacity)
	_half.resize(capacity)
	_laid.resize(capacity)
	_hue.resize(capacity)
	_strand.resize(capacity)
	_cell_key.resize(capacity)
	_cubes.instance_count = capacity
	if not kept.is_empty():
		kept.resize(capacity * FLOATS_PER_CUBE)
		_cubes.buffer = kept
	else:
		for slot in _used:
			if _strand[slot] != null:
				_write(slot)
	_cubes.visible_instance_count = maxi(_used, 1)


## Writes a cube into the drawing: its place, in the copy of space that Space.wrap() gives, its size, its colour, its
## tail's number, where its band of light is, and when it was laid. The shader works out its fade from the last three.
## The custom data's alpha stays 0: the cube is not a copy that Images steps. See noodle_copy_step() in
## game/shaders/noodle_bend.gdshaderinc.
func _write(slot: int) -> void:
	_cubes.set_instance_transform(slot, drawn(slot))
	_cubes.set_instance_color(slot, _ribbons.colour_of(_hue[slot]))
	var trail: Trail = _trails[_strand[slot]]
	var band := fposmod(_laid[slot] / Ribbons.BAND_TIME, 1.0)
	_cubes.set_instance_custom_data(slot, Color(trail.number, band, _laid[slot], 0.0))


## When a cube has faded out: the ribbon's rule, at the time that the cube was laid. INF while its strand burns, unless
## the tail keeps only its newest burn. See Ribbons.brightness().
func _gone_at(strand: Ribbons.Strand, slot: int) -> float:
	var gone_at := INF if strand.stopped == INF else strand.stopped + Ribbons.FADE_TIME + (_laid[slot] - strand.started)
	if _ribbons.longest < INF:
		gone_at = minf(gone_at, _laid[slot] + _ribbons.longest + Ribbons.FADE_TIME)
	return gone_at


## Lays out the grid for the size of space, and puts the cubes in it again when the size has changed.
func _lay_out_grid() -> void:
	if Space.size == _grid_space:
		return
	_grid_space = Space.size
	for axis in 3:
		_loops[axis] = maxi(floori(Space.size[axis] / CELL), 1) if Space.loops(axis) else 0
		_cell_size[axis] = Space.size[axis] / _loops[axis] if Space.loops(axis) else CELL
	_cells.clear()
	for slot in _used:
		if _strand[slot] != null:
			_put_in_grid(slot)


## Puts a cube in the cell of its middle.
func _put_in_grid(slot: int) -> void:
	if _grid_space != Space.size:
		_lay_out_grid()
	var point := Space.wrap(_middle[slot])
	var cell := Vector3i.ZERO
	for axis in 3:
		cell[axis] = _wrap_cell(floori((point[axis] + _shift(axis)) / _cell_size[axis]), axis)
	var key := _key(cell)
	_cell_key[slot] = key
	var found: Variant = _cells.get(key)
	if found == null:
		_cells[key] = [slot]
	else:
		(found as Array).append(slot)


## Adds the slots of the cubes whose cells meet a box, from low to high, in any copy of space, to found.
func _gather(low: Vector3, high: Vector3, found: Array) -> void:
	if _cells.is_empty():
		return
	var first := Vector3i.ZERO
	var count := Vector3i.ZERO
	for axis in 3:
		first[axis] = floori((low[axis] + _shift(axis)) / _cell_size[axis])
		count[axis] = floori((high[axis] + _shift(axis)) / _cell_size[axis]) - first[axis] + 1
		if _loops[axis] > 0:
			count[axis] = mini(count[axis], _loops[axis])
	for i in count.x:
		for j in count.y:
			for k in count.z:
				var cell := Vector3i(_wrap_cell(first.x + i, 0), _wrap_cell(first.y + j, 1), _wrap_cell(first.z + k, 2))
				var cubes: Variant = _cells.get(_key(cell))
				if cubes != null:
					found.append_array(cubes)


## How far the cells of an axis start from 0: a looping axis starts at its edge, so its cells divide it evenly.
func _shift(axis: int) -> float:
	return _grid_space[axis] / 2.0 if _loops[axis] > 0 else 0.0


## A cell's number along an axis, in the copy of space that Space.wrap() gives.
func _wrap_cell(cell: int, axis: int) -> int:
	return posmod(cell, _loops[axis]) if _loops[axis] > 0 else cell


## One number for a cell, from its numbers along each axis.
static func _key(cell: Vector3i) -> int:
	return (cell.x & 0x1FFFFF) | ((cell.y & 0x1FFFFF) << 21) | ((cell.z & 0x1FFFFF) << 42)


## The seed of the random numbers of one cube: from the strand's serial, the number of the point at the end of its
## piece, and the cube's number in the piece. -1 is for the piece itself. Every machine works out the same seed.
static func _seed(serial: int, index: int, cube_number: int) -> int:
	var mixed := (serial & 0xFFFF) * 0x9E3779B1 + index * 0x85EBCA77 + (cube_number + 1) * 0xC2B2AE3D
	mixed = (mixed ^ (mixed >> 29)) * 0x5851F42D4C957F2D
	return mixed ^ (mixed >> 32)


## One cube, from -0.5 to 0.5 on each axis: 8 corners and 12 triangles. Each corner keeps where it is on the cube in
## its UV and UV2, so that the shader knows how near each point is to an edge.
static func _cube_mesh() -> ArrayMesh:
	var corners := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in 8:
		var corner := Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1) - Vector3.ONE * 0.5
		corners.append(corner)
		uv.append(Vector2(corner.x, corner.y))
		uv2.append(Vector2(corner.z, 0.0))
	# Two triangles for each face: -x, +x, -y, +y, -z, +z. The shader draws both sides, so their winding does not matter.
	var triangles := PackedInt32Array([0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6,
			0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
