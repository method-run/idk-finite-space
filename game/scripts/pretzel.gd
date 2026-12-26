class_name Pretzel
extends Node3D
## The Pretzel: a level inside rock. One closed ring of tunnel winds round a core as six petals, one toward each face
## of a rounded cube. Between each two petals, near the core, is an entrance room, with a short spoke into the core.
## Colours on the walls show the way. See docs/milestones/9-structures.md.
##
## The ring goes to the faces in this order: +x, +y, +z, -x, -y, -z, and back to +x. Each two faces in a row touch,
## so the ring weaves round the core and never crosses itself. Petal i leaves room i, runs out to its tip at its face,
## and comes back in to room i + 1. So room i is between petal i - 1 and petal i. Each petal is flat: a straight leg
## out of its first room, a round end through its tip, and a straight leg into its second room. The two legs meet at
## the middle of the room, which hides the corner.
##
## Code shapes the rock as a field: how far each point is outside the rock, about, in metres. The tunnels, the rooms,
## and the core are outside it. SurfaceNets finds the walls where the field crosses zero, only in the blocks that the
## walls pass through, as the rock is everywhere else. That takes several seconds, so tools/pretzel_bake.gd makes the
## walls ahead of time, and saves them in ROCK_FILE.
##
## This node is the level's scene. As it is made, it adds its markers, as the Mine's scene has: see Interior.
## - "spawn": where players start and come back, in the middle of each petal's first leg, facing its tip.
## - "open": open space for drones and dust, out to the marker's "reach", in each room and the core.
## - "powerup": where a power-up goes, at each petal's tip. Nothing uses it yet.
## - "black_hole": where the black hole goes, at the core's centre. Nothing uses it yet.

## The rock's walls, made ahead of time by tools/pretzel_bake.gd.
const ROCK_FILE := "res://levels/pretzel_rock.res"

## How far each petal's tip is from the core's centre, in metres. With the tunnel's radius, the level is about 400 m
## across each way, as the Mine is.
const TIP := 190.0
## How far each entrance room's centre is from the core's centre.
const ROOM_OUT := 80.0
## The radius of each petal's round end. A ship at top speed turns round a circle of 18 m, and on the afterburner
## 36 m, so it can take this bend fast.
const BULB := 50.0
## The radius of the ring's tunnel: 18 m across, room for six ships side by side, to fight in.
const TUNNEL := 9.0
## The radius of an entrance room.
const ROOM := 20.0
## The radius of a spoke: the big rocks' tunnels are as wide.
const SPOKE := 7.0
## The radius of the core.
const CORE := 30.0
## How round the joins are where rooms, spokes, and the core meet the tunnels, in metres.
const BLEND := 6.0
## The least rock between two tunnels that do not meet in a room or the core, in metres.
const WALL := 10.0
## The size of the field's small cubes, in metres. Smaller cubes make smoother walls, but more faces to draw.
const CELL := 2.0
## How many small cubes a block of the field has along each side. See SurfaceNets.
const BLOCK := 8

## The faces that the petals point to, in order round the ring.
const FACES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]
## The colour of each entrance room, its spoke, and the strip that leaves it: red, yellow, green, cyan, blue, and
## magenta. Each two rooms in a row are a sixth of the way round the colour wheel apart.
const COLOURS := [Color(0.95, 0.25, 0.2), Color(0.98, 0.8, 0.18), Color(0.28, 0.86, 0.32), Color(0.18, 0.78, 0.95),
	Color(0.36, 0.42, 1.0), Color(0.9, 0.32, 0.86)]
## The colour of the walls away from the strip, and of the core.
const DARK := Color(0.17, 0.17, 0.18)
## How much of its colour a room and a spoke show over the dark walls, from 0 to 1.
const ROOM_TINT := 0.6
## The strip covers the side of the tunnel that is furthest from the core: within this angle of the middle of that
## side, in degrees, with a soft edge of STRIP_EDGE degrees each way. So it is about 9 m wide.
const STRIP_ANGLE := 28.0
const STRIP_EDGE := 3.0
## How long the strip takes to change colour round each tip, in metres.
const TIP_BLEND := 40.0
## How soft the change of colour is where a room, a spoke, or the core meets a tunnel, in metres.
const COLOUR_BLEND := 1.5
## How much the walls light themselves, as a share of their own colour. There are no lamps in the Pretzel, so that
## each wall shows its own colour.
const SELF_LIGHT := 0.8
## Change this when the code that shapes or colours the walls changes, so that a test asks for a new bake.
const VERSION := 2

## The order in which players take the starts: every other petal first, so that 2 or 3 players start in petals that
## are not next to each other. Then the starts are 180 m apart, with rock between them.
const SPAWN_ORDER := [0, 2, 4, 1, 3, 5]
## How much room a drone needs round its home, in metres: it is 4 m in radius, and it sways up to 8.5 m from its home.
## The tunnels are too narrow for that, so the open places for drones and dust are in the rooms and the core only. A
## drone that sways into a wall grinds along it, which is slow to work out, and it can end up inside the rock.
const DRONE_ROOM := 13.0

static var _petals: Array[Petal] = []


## One petal: a straight leg out of its first room, a round end through its tip, and a straight leg into its second
## room, all in one plane.
class Petal:
	## The centres of the room that the petal leaves, and of the room that it comes back to.
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	## The centre of the round end. Its x axis points from the middle of the two rooms to the tip, and its y axis from
	## the first room toward the second. Angles round it are 0 at the tip.
	var centre := Vector3.ZERO
	var x_axis := Vector3.ZERO
	var y_axis := Vector3.ZERO
	var normal := Vector3.ZERO
	## The round end goes from -half_angle to half_angle round its centre, in radians. Its ends are where the legs
	## touch it.
	var half_angle := 0.0
	var touch_out := Vector3.ZERO
	var touch_in := Vector3.ZERO

	func _init(number: int) -> void:
		from = Pretzel.room_centre(number)
		to = Pretzel.room_centre(number + 1)
		var middle := (from + to) / 2.0
		var tip := Pretzel.tip(number)
		x_axis = (tip - middle).normalized()
		y_axis = (to - from).normalized()
		normal = x_axis.cross(y_axis)
		var across := middle.distance_to(tip) - Pretzel.BULB
		var half_base := from.distance_to(to) / 2.0
		centre = middle + x_axis * across
		# A leg is a straight line from its room that touches the circle of the round end, on the room's own side, so
		# that the legs do not cross.
		var toward_room := atan2(-half_base, -across)
		half_angle = -(toward_room + acos(Pretzel.BULB / Vector2(across, half_base).length()))
		touch_out = on_circle(-half_angle)
		touch_in = on_circle(half_angle)

	## The point of the round end's circle at this angle.
	func on_circle(angle: float) -> Vector3:
		return centre + (x_axis * cos(angle) + y_axis * sin(angle)) * Pretzel.BULB

	func leg_length() -> float:
		return from.distance_to(touch_out)

	func round_length() -> float:
		return 2.0 * half_angle * Pretzel.BULB

	func length() -> float:
		return 2.0 * leg_length() + round_length()

	## The point on the petal's middle line at s metres from its first room, and the way along the ring there.
	func at(s: float) -> Array[Vector3]:
		var leg := leg_length()
		if s < leg:
			return [from.lerp(touch_out, s / leg), (touch_out - from).normalized()]
		if s < leg + round_length():
			var angle := -half_angle + (s - leg) / Pretzel.BULB
			return [on_circle(angle), -x_axis * sin(angle) + y_axis * cos(angle)]
		var back := s - leg - round_length()
		return [touch_in.lerp(to, back / leg), (to - touch_in).normalized()]

	## The point on the petal's middle line nearest to point: [how far, s metres from the first room].
	func nearest(point: Vector3) -> Array[float]:
		var leg := leg_length()
		var share := Pretzel.share_along(point, from, touch_out)
		var best: Array[float] = [point.distance_to(from.lerp(touch_out, share)), leg * share]
		share = Pretzel.share_along(point, touch_in, to)
		var second := point.distance_to(touch_in.lerp(to, share))
		if second < best[0]:
			best = [second, leg + round_length() + leg * share]
		var q := point - centre
		var angle := atan2(q.dot(y_axis), q.dot(x_axis))
		if absf(angle) <= half_angle and point.distance_to(on_circle(angle)) < best[0]:
			best = [point.distance_to(on_circle(angle)), leg + (angle + half_angle) * Pretzel.BULB]
		return best


## The field, made ready to sample quickly: the parts of the ring, the rooms, the spokes, and the core.
class Field:
	var line_from := PackedVector3Array()
	var line_along := PackedVector3Array()
	var line_scale := PackedFloat32Array()
	var arc_centre := PackedVector3Array()
	var arc_x := PackedVector3Array()
	var arc_y := PackedVector3Array()
	var arc_normal := PackedVector3Array()
	var half_angle := 0.0
	## The rooms, then the core: their centres and radii.
	var ball_centre := PackedVector3Array()
	var ball_radius := PackedFloat32Array()
	## Each spoke runs from the core's centre to its room's centre.
	var spoke_to := PackedVector3Array()

	func _init() -> void:
		for petal in Pretzel.petals():
			for leg: Array in [[petal.from, petal.touch_out], [petal.touch_in, petal.to]]:
				line_from.append(leg[0])
				line_along.append(leg[1] - leg[0])
				line_scale.append(1.0 / (leg[1] - leg[0]).length_squared())
			arc_centre.append(petal.centre)
			arc_x.append(petal.x_axis)
			arc_y.append(petal.y_axis)
			arc_normal.append(petal.normal)
			half_angle = petal.half_angle
		for i in 6:
			ball_centre.append(Pretzel.room_centre(i))
			ball_radius.append(Pretzel.ROOM)
			spoke_to.append(Pretzel.room_centre(i))
		ball_centre.append(Vector3.ZERO)
		ball_radius.append(Pretzel.CORE)

	## How far point is outside the rock, about, in metres: the field.
	func value_at(point: Vector3) -> float:
		return _value(point, range(line_from.size()), range(arc_centre.size()), range(ball_centre.size()),
				range(spoke_to.size()), true)

	## The samples of the block at place, whose first corner is corner: empty when the walls do not pass through it.
	## Only the parts of the field that can matter in the block are sampled, which makes it fast.
	func block(place: Vector3i, corner: Vector3) -> PackedFloat32Array:
		var size := Pretzel.BLOCK
		var cell := Pretzel.CELL
		var start := corner + Vector3(place * size) * cell
		var middle := start + Vector3.ONE * size * cell / 2.0
		var half := sqrt(3.0) * size * cell / 2.0
		# Each part's own value: how far the point is inside the tunnel, room, spoke, or core. Each changes by at most
		# 1 m for each metre.
		var distances: Array[float] = []
		for n in line_from.size():
			distances.append(_line_distance(middle, n))
		for n in arc_centre.size():
			distances.append(_arc_reach(middle, n))
		var nearest: float = distances.min()
		var values: Array[float] = [Pretzel.TUNNEL - nearest]
		for n in ball_centre.size():
			values.append(ball_radius[n] - middle.distance_to(ball_centre[n]))
		for n in spoke_to.size():
			values.append(Pretzel.SPOKE - _spoke_distance(middle, n))
		# The field is at least the largest value, and the rounded joins add less than BLEND to it. So the walls,
		# where the field is 0, can be in the block only if the largest value at its middle is near 0.
		var most: float = values.max()
		if most > half or most < -half - Pretzel.BLEND:
			return PackedFloat32Array()
		# The parts of the ring that can be nearest somewhere in the block, and the rooms, spokes, and core that can
		# be within BLEND of the largest value somewhere in it.
		var least: float = most - 2.0 * half - Pretzel.BLEND
		var lines: Array[int] = []
		var arcs: Array[int] = []
		var balls: Array[int] = []
		var spokes: Array[int] = []
		var ring := values[0] >= least
		if ring:
			for n in line_from.size():
				if distances[n] <= nearest + 2.0 * half:
					lines.append(n)
			for n in arc_centre.size():
				if distances[line_from.size() + n] <= nearest + 2.0 * half:
					arcs.append(n)
		for n in ball_centre.size():
			if values[1 + n] >= least:
				balls.append(n)
		for n in spoke_to.size():
			if values[1 + ball_centre.size() + n] >= least:
				spokes.append(n)
		var side := size + 1
		var samples := PackedFloat32Array()
		samples.resize(side * side * side)
		for k in side:
			for j in side:
				for i in side:
					samples[(k * side + j) * side + i] = _value(start + Vector3(i, j, k) * cell, lines, arcs, balls,
							spokes, ring)
		return samples

	## The field at point from some of its parts. The largest value wins, and each other value within BLEND of it
	## rounds the join, as SurfaceNets.smooth_max() does for two. A value further below adds nothing, so leaving it
	## out gives exactly the same field.
	func _value(point: Vector3, lines: Array, arcs: Array, balls: Array, spokes: Array, ring: bool) -> float:
		var values: Array[float] = []
		if ring:
			var nearest := INF
			for n: int in lines:
				nearest = minf(nearest, _line_distance(point, n))
			for n: int in arcs:
				nearest = minf(nearest, _arc_distance(point, n))
			values.append(Pretzel.TUNNEL - nearest)
		for n: int in balls:
			values.append(ball_radius[n] - point.distance_to(ball_centre[n]))
		for n: int in spokes:
			values.append(Pretzel.SPOKE - _spoke_distance(point, n))
		var most: float = values.max()
		var value := most
		var found_most := false
		for each in values:
			if each == most and not found_most:
				found_most = true
				continue
			var near := 1.0 - (most - each) / Pretzel.BLEND
			if near > 0.0:
				value += Pretzel.BLEND / 4.0 * near * near
		return value

	func _line_distance(point: Vector3, n: int) -> float:
		var out := point - line_from[n]
		var along := line_along[n]
		return (out - along * clampf(out.dot(along) * line_scale[n], 0.0, 1.0)).length()

	## How far point is from the round end of petal n. INF when the nearest point of its circle is past the ends of
	## the round end: then a leg is as near, as each leg ends where the round end does.
	func _arc_distance(point: Vector3, n: int) -> float:
		var q := point - arc_centre[n]
		var x := q.dot(arc_x[n])
		var y := q.dot(arc_y[n])
		if absf(atan2(y, x)) > half_angle:
			return INF
		var z := q.dot(arc_normal[n])
		var out := sqrt(x * x + y * y) - Pretzel.BULB
		return sqrt(out * out + z * z)

	## How far point is from the round end of petal n, also past its ends.
	func _arc_reach(point: Vector3, n: int) -> float:
		var inside := _arc_distance(point, n)
		if inside < INF:
			return inside
		var petal: Petal = Pretzel.petals()[n]
		return minf(point.distance_to(petal.touch_out), point.distance_to(petal.touch_in))

	func _spoke_distance(point: Vector3, n: int) -> float:
		var along := spoke_to[n]
		return (point - along * clampf(point.dot(along) / along.length_squared(), 0.0, 1.0)).length()


func _init() -> void:
	name = "Pretzel"
	for n in SPAWN_ORDER.size():
		var petal: int = SPAWN_ORDER[n]
		var t := petal + petals()[petal].leg_length() / 2.0 / petal_length()
		_add_marker("Spawn%d" % n, facing_along(t), ["spawn"])
	for i in 6:
		var at_tip := facing_along(i + 0.5)
		at_tip.origin = tip(i)
		_add_marker("PowerUp%d" % i, at_tip, ["powerup"])
		_add_marker("Room%d" % i, Transform3D(Basis.IDENTITY, room_centre(i)), ["open"], ROOM - DRONE_ROOM)
	_add_marker("BlackHole", Transform3D.IDENTITY, ["black_hole"])
	_add_marker("Core", Transform3D.IDENTITY, ["open"], CORE - DRONE_ROOM)


func _add_marker(marker_name: String, place: Transform3D, groups: Array[String], reach := 0.0) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.transform = place
	for group in groups:
		marker.add_to_group(group)
	if reach > 0.0:
		marker.set_meta("reach", reach)
	add_child(marker)


## The petals, in order round the ring.
static func petals() -> Array[Petal]:
	if _petals.is_empty():
		for i in 6:
			_petals.append(Petal.new(i))
	return _petals


## How far point is from the middle line of spoke i, which runs from the core's centre to room i's centre.
static func to_spoke(point: Vector3, i: int) -> float:
	var room := room_centre(i)
	return point.distance_to(room * share_along(point, Vector3.ZERO, room))


## How far along the line from a to b the point of it nearest to point is, from 0 at a to 1 at b.
static func share_along(point: Vector3, a: Vector3, b: Vector3) -> float:
	return clampf((point - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)


## The centre of entrance room i, between petal i - 1 and petal i.
static func room_centre(i: int) -> Vector3:
	var before: Vector3 = FACES[posmod(i - 1, 6)]
	var after: Vector3 = FACES[posmod(i, 6)]
	return (before + after).normalized() * ROOM_OUT


## The tip of petal i: the point of the ring furthest from the core, at the middle of its face.
static func tip(i: int) -> Vector3:
	return FACES[posmod(i, 6)] * TIP


## How long each petal is along its middle line, in metres. All six are alike.
static func petal_length() -> float:
	return petals()[0].length()


## The point on the ring's middle line at t. t counts petals: room i is at t = i, and tip i at t = i + 0.5.
static func ring_point(t: float) -> Vector3:
	return _ring_at(t)[0]


## The way along the ring at t, toward the next room.
static func ring_way(t: float) -> Vector3:
	return _ring_at(t)[1]


static func _ring_at(t: float) -> Array[Vector3]:
	var wrapped := fposmod(t, 6.0)
	var i := mini(floori(wrapped), 5)
	return petals()[i].at((wrapped - i) * petal_length())


## The point nearest to point on the ring's middle line: [how far it is, its t].
static func ring_nearest(point: Vector3) -> Array[float]:
	var best: Array[float] = [INF, 0.0]
	for i in 6:
		var found := petals()[i].nearest(point)
		if found[0] < best[0]:
			best = [found[0], i + found[1] / petal_length()]
	return best


## A start for a ship at t along the ring: facing along the ring, with its top toward the strip.
static func facing_along(t: float) -> Transform3D:
	var at := ring_point(t)
	var way := ring_way(t)
	return Transform3D(Basis.looking_at(way, _away_from_core(at, way)), at)


## The way across the tunnel at a point of the ring's middle line that is furthest from the core: the side with the
## strip.
static func _away_from_core(at: Vector3, way: Vector3) -> Vector3:
	var out := at - way * at.dot(way)
	return out.normalized() if out.length() > 0.001 else way.cross(Vector3.UP).normalized()


## The colour of the strip at t along the ring: the colour of the room that it left, until the tip, and then the
## colour of the room ahead. Round the tip, it blends from one to the other.
static func ring_colour(t: float) -> Color:
	var wrapped := fposmod(t, 6.0)
	var i := floori(wrapped)
	var half_blend := TIP_BLEND / 2.0 / petal_length()
	var share := smoothstep(0.5 - half_blend, 0.5 + half_blend, wrapped - i)
	return (COLOURS[posmod(i, 6)] as Color).lerp(COLOURS[posmod(i + 1, 6)], share)


## The colour of the wall at a point on it. The strip runs along the tunnel's side furthest from the core. Each room
## and spoke shows its own colour. Where they meet a tunnel, or the core, the colours blend.
static func colour_at(point: Vector3) -> Color:
	var parts := wall_colour_parts(point)
	var colour: Color = parts[0] + (parts[1] as Color) * strip_share(parts[2])
	colour.a = 1.0
	return colour


## The colour of the wall at a point on it, in parts: [its colour without the strip, the colour that the strip adds
## to it, how near it faces straight away from the core]. The last is 1 for straight away, and 0 for straight toward
## it. The game draws the strip itself, for each pixel, so that its edges are sharp. See strip_share().
static func wall_colour_parts(point: Vector3) -> Array:
	var found := ring_nearest(point)
	var t := found[1]
	var on := ring_point(t)
	var way := ring_way(t)
	var across := (point - on) - way * (point - on).dot(way)
	var away := 1.0 - across.angle_to(_away_from_core(on, way)) / PI if across.length() > 0.001 else 0.5
	var colours: Array[Color] = [DARK]
	var values: Array[float] = [TUNNEL - found[0]]
	for i in 6:
		var tint := DARK.lerp(COLOURS[i], ROOM_TINT)
		colours.append_array([tint, tint])
		values.append(ROOM - point.distance_to(room_centre(i)))
		values.append(SPOKE - to_spoke(point, i))
	colours.append(DARK)
	values.append(CORE - point.length())
	# Each part's colour counts more the nearer the point is to that part's own wall.
	var most: float = values.max()
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	var weights := 0.0
	for n in values.size():
		var weight := exp((values[n] - most) / COLOUR_BLEND)
		sum += colours[n] * weight
		weights += weight
	var colour := sum / weights
	colour.a = 1.0
	# Only the tunnel's own share of the colour has the strip.
	var strip := (ring_colour(t) - DARK) * exp((values[0] - most) / COLOUR_BLEND) / weights
	strip.a = 0.0
	return [colour, strip, away]


## How much of the strip a point of the wall shows, from 0 to 1, by how near it faces straight away from the core.
## See wall_colour_parts().
static func strip_share(away: float) -> float:
	var edges := strip_edges()
	return smoothstep(edges.x, edges.y, away)


## Where the strip's edge starts and ends, as how near the wall faces straight away from the core.
static func strip_edges() -> Vector2:
	return Vector2(1.0 - (STRIP_ANGLE + STRIP_EDGE) / 180.0, 1.0 - (STRIP_ANGLE - STRIP_EDGE) / 180.0)


## Makes the rock's walls, with their colours. This takes several seconds, so tools/pretzel_bake.gd does it ahead of
## time. The walls keep the numbers they were made with: see layout_key().
## Each point has its colour without the strip, in linear light. Its custom value 0 has the colour that the strip
## adds there, in linear light too, and how near it faces straight away from the core. The game draws the strip from
## these: see Interior.
static func make_rock() -> ArrayMesh:
	var arrays := surface()
	var colours := PackedColorArray()
	var strips := PackedByteArray()
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var parts := wall_colour_parts(point)
		var colour: Color = parts[0]
		var strip: Color = parts[1]
		var added := (colour + strip).srgb_to_linear() - colour.srgb_to_linear()
		colours.append(colour.srgb_to_linear())
		for value: float in [added.r, added.g, added.b, parts[2]]:
			strips.append(clampi(roundi(value * 255.0), 0, 255))
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_CUSTOM0] = strips
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.set_meta("layout", layout_key())
	return mesh


## The rock's walls as mesh arrays: their points, normals, and triangles.
static func surface() -> Array:
	var field := Field.new()
	var reach := TIP + TUNNEL + 2.0 * CELL
	var count := ceili(2.0 * reach / (BLOCK * CELL))
	var corner := -Vector3.ONE * count * BLOCK * CELL / 2.0
	var blocks := {}
	for z in count:
		for y in count:
			for x in count:
				var samples := field.block(Vector3i(x, y, z), corner)
				if not samples.is_empty():
					blocks[Vector3i(x, y, z)] = samples
	return SurfaceNets.surface(blocks, BLOCK, CELL, corner)


## The numbers that shape and colour the walls. The saved walls keep the ones they were made with, so that a test can
## tell when they need to be made again. The strip's width is not one of them, as the game draws the strip itself.
static func layout_key() -> String:
	return str([VERSION, TIP, ROOM_OUT, BULB, TUNNEL, ROOM, SPOKE, CORE, BLEND, CELL, BLOCK, COLOURS, DARK, ROOM_TINT,
		TIP_BLEND, COLOUR_BLEND])


## The walls, as tools/pretzel_bake.gd saved them.
static func rock() -> ArrayMesh:
	return load(ROCK_FILE) as ArrayMesh


## The faces of a box far outside the tunnels. The walls are only the skin of the tunnels, rooms, and core, so this
## box closes the rock. Then a point in the rock has an odd number of faces between it and the outside, as in the
## Mine. See Structures.is_inside_faces().
static func closing_box() -> PackedVector3Array:
	var faces := PackedVector3Array()
	var half := TIP + 60.0
	for axis in 3:
		for side in [-1.0, 1.0]:
			var corners: Array[Vector3] = []
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := Vector3.ZERO
				point[axis] = side * half
				point[(axis + 1) % 3] = corner.x * half
				point[(axis + 2) % 3] = corner.y * half
				corners.append(point)
			faces.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	return faces


## Points for the bots' paths: along the middle of the ring and of each spoke, every Paths.TUNNEL_STEP metres, and
## the middles of the rooms and the core. See Paths.
static func path_points() -> Array[Vector3]:
	var points: Array[Vector3] = [Vector3.ZERO]
	var steps := ceili(6.0 * petal_length() / Paths.TUNNEL_STEP)
	for n in steps:
		points.append(ring_point(6.0 * n / steps))
	for i in 6:
		var room := room_centre(i)
		points.append(room)
		var spoke_steps := ceili((ROOM_OUT - CORE) / Paths.TUNNEL_STEP)
		for n in range(1, spoke_steps):
			points.append(room * lerpf(CORE / ROOM_OUT, 1.0, float(n) / spoke_steps))
	return points
