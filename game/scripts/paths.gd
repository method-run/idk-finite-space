class_name Paths
extends RefCounted
## Ways through a level inside rock, for bots: points in the rooms and tunnels, and links between points that a ship
## can fly straight between. A bot goes through a wormhole when that is the short way. Each mouth is two points:
## one to fly into, which links only to the other mouth's point to come out of, at the cost of WORMHOLE metres. Nothing else links to the
## point to come out of, because a ship that flies to a mouth goes through it.
##
## A bot that can not see its target asks for the point to fly to next. See next_point().

## The points come from the level: a few in each room, and one every TUNNEL_STEP metres along each tunnel. See
## points_in() and Pretzel.path_points().
const TUNNEL_STEP := 20.0
## A link is clear for a ball of this radius, so that a ship on it keeps off the rock.
const CLEARANCE := 3.0
## Points further apart than this are not linked, in metres. Long links cost time to check and help little.
const LONGEST_LINK := 140.0
## A bot sees a point or its target when a ball of this radius goes clear from the bot to it.
const SIGHT := 1.0
## Going through a wormhole costs as much as flying this far, in metres. A ship comes out of a mouth in a way that
## depends on how it went in, so it may need to turn. And a bot goes through only when that saves a good way.
const WORMHOLE := 60.0
## How many of the nearest points that a bot or its target sees are tried, at most.
const NEAREST := 6
const MOST_TRIES := 16
## A bot this near a point has reached it, in metres, and flies on to the next.
const REACHED := 5.0

var points: Array[Vector3] = []
## For each point, the points it links to, and how far each is: [index, metres].
var _links: Array = []
## For each point, the points that link to it: the links the other way round.
var _links_in: Array = []
var _mouths: Array = []
## The index of the point to fly into each mouth, and of the point to come out of it, by the mouth's index.
var _into: PackedInt32Array = []
var _out_of: PackedInt32Array = []
var _structures: Structures
## The shortest way to each point from every point, by the point it ends at. Worked out when first asked for.
var _ways_to: Dictionary = {}


## Keeps the points that the level gives that are in the open, and links them.
func _init(found: Array[Vector3], mouths: Array, structures: Structures) -> void:
	_structures = structures
	_mouths = mouths
	for mouth: Interior.Mouth in mouths:
		_into.append(points.size())
		points.append(mouth.place.origin)
		_out_of.append(points.size())
		points.append(mouth.place.origin)
	for point in found:
		var open := structures.is_clear(point, CLEARANCE + 0.5) and not structures.is_inside_faces(point)
		if _is_new(point) and open:
			points.append(point)
	_link()


## The points of a level made of shapes, as the Mine is: its markers, and a few points inside each shape that carves.
static func points_in(carving: Node) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for child in carving.get_children():
		if child is Marker3D:
			found.append((child as Marker3D).position)
		elif child is CSGShape3D and (child as CSGShape3D).operation == CSGShape3D.OPERATION_SUBTRACTION:
			found.append_array(_points_in_shape(child))
	return found


## A few points inside a shape that carves: along a tunnel's middle, or around a room's centre.
static func _points_in_shape(shape: CSGShape3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var place := shape.transform
	if shape is CSGCylinder3D:
		var tube := shape as CSGCylinder3D
		var half := tube.height / 2.0 - minf(tube.radius, tube.height / 4.0)
		var steps := maxi(1, ceili(half * 2.0 / TUNNEL_STEP))
		for n in steps + 1:
			out.append(place * Vector3(0.0, lerpf(-half, half, float(n) / steps), 0.0))
		return out
	out.append(place.origin)
	var reach := Vector3.ZERO
	if shape is CSGBox3D:
		reach = (shape as CSGBox3D).size / 3.0
	elif shape is CSGSphere3D:
		reach = Vector3.ONE * (shape as CSGSphere3D).radius / 2.0
	if reach.length() < 12.0:
		return out
	for axis in 3:
		for side in [-1.0, 1.0]:
			var way := Vector3.ZERO
			way[axis] = side * reach[axis]
			out.append(place * way)
	return out


func _is_new(point: Vector3) -> bool:
	for other in points:
		if other.distance_to(point) < 4.0:
			return false
	return true


func _link() -> void:
	_links.resize(points.size())
	_links_in.resize(points.size())
	for i in points.size():
		_links[i] = []
		_links_in[i] = []
	for i in points.size():
		for j in range(i + 1, points.size()):
			var apart := points[i].distance_to(points[j])
			if apart <= LONGEST_LINK and is_open(points[i], points[j], CLEARANCE):
				if _may_link(i, j):
					_add_link(i, j, apart)
				if _may_link(j, i):
					_add_link(j, i, apart)
	# Into one mouth, and out of the other.
	for m in _mouths.size():
		if _mouths[m].other >= 0:
			_add_link(_into[m], _out_of[_mouths[m].other], WORMHOLE)


## A ship flies on from a mouth only after it comes out of it, and flies to a mouth only to go into it. A ship that
## comes out of a mouth goes on, away from it: not straight back in.
func _may_link(from: int, to: int) -> bool:
	return from not in _into and to not in _out_of and points[from] != points[to]


func _add_link(from: int, to: int, apart: float) -> void:
	_links[from].append([to, apart])
	_links_in[to].append([from, apart])


## True when a ball of this radius goes clear from a to b, and does not go into a wormhole's mouth on the way.
## A mouth at b is fine: that is where the ball is going.
func is_open(a: Vector3, b: Vector3, radius: float) -> bool:
	for mouth: Interior.Mouth in _mouths:
		var centre := mouth.place.origin
		if centre == a or centre == b:
			continue
		if Geometry3D.get_closest_point_to_segment(centre, a, b).distance_to(centre) < Interior.MOUTH_RADIUS + radius:
			return false
	return _structures.is_open_between(a, b, radius)


## The point a ship at from flies to next, on the shortest way to to. Returns to itself when the ship sees it, and
## from itself when there is no way.
func next_point(from: Vector3, to: Vector3) -> Vector3:
	if is_open(from, to, SIGHT):
		return to
	var ends := _seen_from(to, true)
	if ends.is_empty():
		return from
	# The point that the target sees and is nearest to it, and the shortest ways to there.
	var end: int = ends[0]
	var ways := _ways_to_point(end)
	# At a point, go on to the next point of the shortest way: its link is clear, though the ship may not see it.
	var reached := _reached(from)
	if reached >= 0 and reached != end and ways[reached] < INF:
		return points[_next_after(reached, ways)]
	var best := from
	var shortest := INF
	for start in _seen_from(from):
		var length: float = from.distance_to(points[start]) + ways[start]
		if length < shortest:
			shortest = length
			best = points[start]
	return best


## The point within REACHED of a place, or -1. Not a mouth's: a ship that reaches a mouth goes through it.
func _reached(place: Vector3) -> int:
	for i in points.size():
		if i not in _into and i not in _out_of and place.distance_to(points[i]) < REACHED:
			return i
	return -1


## The point that comes after this one on the shortest way, by how far each point is from the end.
func _next_after(point: int, ways: PackedFloat32Array) -> int:
	var best := point
	var shortest := INF
	for link: Array in _links[point]:
		var length: float = link[1] + ways[link[0]]
		if length < shortest:
			shortest = length
			best = link[0]
	return best


## The nearest points that can be seen from a place, nearest first. Leaves out the points to come out of a mouth:
## a ship gets there only through the wormhole. With for_target, leaves out the points to fly into a mouth too: a
## ship that flies there to meet its target goes through the wormhole instead.
func _seen_from(place: Vector3, for_target := false) -> Array[int]:
	var order: Array[int] = []
	for i in points.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return place.distance_squared_to(points[a]) < place.distance_squared_to(points[b]))
	var seen: Array[int] = []
	for n in mini(MOST_TRIES, order.size()):
		if order[n] in _out_of or (for_target and order[n] in _into):
			continue
		if is_open(place, points[order[n]], SIGHT):
			seen.append(order[n])
			if seen.size() == NEAREST:
				break
	return seen


## How far each point is from the end point, by the shortest way. INF where there is no way.
func _ways_to_point(end: int) -> PackedFloat32Array:
	if _ways_to.has(end):
		return _ways_to[end]
	var far := PackedFloat32Array()
	far.resize(points.size())
	far.fill(INF)
	far[end] = 0.0
	var done := PackedByteArray()
	done.resize(points.size())
	for n in points.size():
		var nearest := -1
		for i in points.size():
			if done[i] == 0 and far[i] < INF and (nearest < 0 or far[i] < far[nearest]):
				nearest = i
		if nearest < 0:
			break
		done[nearest] = 1
		# Go back along the links that end here.
		for link: Array in _links_in[nearest]:
			var from: int = link[0]
			var length: float = far[nearest] + link[1]
			if length < far[from]:
				far[from] = length
	_ways_to[end] = far
	return far


## True when a ship can get from one point to another, through the wormholes too. For tests.
func reaches(from: int, to: int) -> bool:
	return _ways_to_point(to)[from] < INF
