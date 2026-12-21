class_name PadRoutes
extends RefCounted
## The lines from the labels of the controller picture to their buttons, laid out as traces on a circuit board.
##
## - Each line runs only level, upright, or at 45 degrees, and turns by 45 degrees at a time, never straight from
##   level to upright.
## - It leaves its button straight for a short way, toward its label's side when it can, and goes round the other
##   buttons.
## - The buttons of one label join as near to the buttons as they can, and one line runs on to the label.
## - The lines are laid out one at a time, front first. Each keeps off the lines before it: it runs beside them, not
##   along them, and crosses them on a straight part, not at a bend.
##
## The lines are found on a grid of cells, by a search that weighs each step: see _search().

## The eight ways a line can run, clockwise from right. Way i and way i + 4 are opposite.
const WAYS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]
const RIGHT := 0
const LEFT := 4
## What each step costs: its length in cells, more for a bend, and much more to run along another line.
const BEND := 10.0
const ALONG := 60.0
const CROSS := 3.0
const CROSS_AT_BEND := 30.0
## How much the search trusts its guess of the cost still to go. Over 1, it finds a good line fast, if not the best.
const GREED := 2.0
## For running in the cell next to another line: lines keep a cell apart where they can.
const BESIDE := 8.0
## What a level or upright step costs on top of its length, away from the ends: lines run at 45 degrees where they
## can, and level or upright only near their buttons and labels.
const LEVEL := 0.6
## How near an end, in cells, a line may run level or upright at no extra cost.
const ENDS := 3
## How many cells a line runs straight out of its button.
const STUB := 3
## What a stub costs for each step of its way from the way to its label, out of 4.
const STUB_TURN := 1.5
## What a join costs for each cell of the line between it and the buttons: joins are near the buttons.
const JOIN_FAR := 0.6

var cell := 8.0
var origin := Vector2.ZERO
var columns := 0
var rows := 0
## For each cell: the button over it, as an index into _names, or -1, and the cluster round it, or -1.
var _button := PackedInt32Array()
var _cluster := PackedInt32Array()
var _names: Array[String] = []
## For each cell that a line goes through: a list of [owner, axis, bend], with axis the way modulo 4.
var _lines := {}
## For each cell: 1 when a line goes through it. A quick look before _lines.
var _taken := PackedByteArray()


## A grid over bounds, in pixels, with cells cell_px wide.
func _init(bounds: Rect2, cell_px: float) -> void:
	cell = cell_px
	origin = bounds.position + Vector2.ONE * cell / 2.0
	columns = maxi(int(bounds.size.x / cell), 1)
	rows = maxi(int(bounds.size.y / cell), 1)
	_button.resize(columns * rows)
	_button.fill(-1)
	_cluster.resize(columns * rows)
	_cluster.fill(-1)
	_taken.resize(columns * rows)


## Marks a button: lines to other buttons keep out of it. Its shape is a closed outline in pixels.
func add_button(shape: PackedVector2Array, input: String) -> void:
	_mark(_button, shape, _index_of(input))


## Marks a cluster, such as the D-pad's round: only lines to its own buttons go in.
func add_cluster(shape: PackedVector2Array, cluster: String) -> void:
	_mark(_cluster, shape, _index_of(cluster))


## Marks an outline, such as the body's edge, that lines may cross but not run along. Its points are in pixels.
func add_edge(points: PackedVector2Array) -> void:
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var way := wrapi(roundi((b - a).angle() / (PI / 4.0)), 0, 8)
		var steps := maxi(int(a.distance_to(b) / (cell / 2.0)), 1)
		for k in steps:
			var at := _cell_of(a.lerp(b, float(k) / steps))
			if not _inside(at):
				continue
			var key := at.y * columns + at.x
			if not _lines.has(key):
				_lines[key] = []
				_taken[key] = 1
			if not _lines[key].any(func(line: Array) -> bool: return line[0] == -1):
				_lines[key].append([-1, way % 4, false])


func _index_of(name: String) -> int:
	if not name in _names:
		_names.append(name)
	return _names.find(name)


func _mark(cells: PackedInt32Array, shape: PackedVector2Array, value: int) -> void:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	var low := _cell_of(box.position)
	var high := _cell_of(box.end)
	for y in range(maxi(low.y, 0), mini(high.y + 1, rows)):
		for x in range(maxi(low.x, 0), mini(high.x + 1, columns)):
			if Geometry2D.is_point_in_polygon(_centre(Vector2i(x, y)), shape):
				cells[y * columns + x] = value


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i(((point - origin) / cell).round())


func _centre(at: Vector2i) -> Vector2:
	return origin + Vector2(at) * cell


func _inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < columns and at.y < rows


## Lays out one label's lines. start is where its line leaves the label, on the edge of the grid, and toward is the
## way that the line runs into the label: LEFT for a label on the left. ends lists its buttons, each
## {input, cluster, point}, in pixels, nearest the label first. Returns one line for each button that it finds a way
## to, each from the button to the label or to the line of an earlier button, as points in pixels.
func lay(owner: int, start: Vector2, toward: int, ends: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	## The cells of this label's lines, each with how far along its line from the buttons it is, in cells.
	var tree := {}
	var tree_lines: Array[PackedVector2Array] = []
	for end: Dictionary in ends:
		var cells := _search(owner, end, start, toward, tree)
		if cells.is_empty():
			continue
		var points := _points(cells, end["point"], start if tree.is_empty() else Vector2.INF, tree_lines)
		for i in cells.size():
			var at: Vector2i = cells[i][0]
			var key := at.y * columns + at.x
			if not tree.has(key):
				tree[key] = {"far": float(i), "axis": int(cells[i][1]) % 4}
		_claim(owner, cells)
		tree_lines.append(points)
		out.append(points)
	return out


## Marks a line's cells as taken, for the lines after it.
func _claim(owner: int, cells: Array) -> void:
	for i in cells.size():
		var at: Vector2i = cells[i][0]
		var way: int = cells[i][1]
		var bend: bool = i > 0 and cells[i - 1][1] != way
		var key := at.y * columns + at.x
		if not _lines.has(key):
			_lines[key] = []
			_taken[key] = 1
		_lines[key].append([owner, way % 4, bend])


## True when a cell is free for a line to a button: no other button is over it, and it is in no cluster but the
## button's own.
func _free(at: Vector2i, input: int, cluster: int) -> bool:
	var key := at.y * columns + at.x
	var button := _button[key]
	var area := _cluster[key]
	return (button == -1 or button == input) and (area == -1 or area == cluster)


## What a step costs for meeting other lines: into cell to, along way, from cell from.
func _meeting(owner: int, from: Vector2i, to: Vector2i, way: int, bends: bool) -> float:
	var cost := 0.0
	var key := to.y * columns + to.x
	var axis := way % 4
	if _taken[key] == 1:
		for line: Array in _lines[key]:
			if line[0] == owner:
				continue
			if line[1] == axis:
				cost += ALONG
			else:
				cost += CROSS_AT_BEND if line[2] or bends else CROSS
	# A step at 45 degrees can cross a line at 45 degrees the other way between cells.
	if way % 2 == 1:
		var key_a := from.y * columns + to.x
		var key_b := to.y * columns + from.x
		if _taken[key_a] == 1 and _taken[key_b] == 1:
			for line: Array in _lines[key_a]:
				if line[0] != owner and line[1] == (way + 2) % 4:
					for other: Array in _lines[key_b]:
						if other[0] == line[0]:
							cost += CROSS_AT_BEND if line[2] or other[2] else CROSS
							break
	# Beside another line that runs the same way: in any cell round this one but ahead and behind.
	for turn in [1, 2, 3, 5, 6, 7]:
		var next: Vector2i = to + WAYS[(way + turn) % 8]
		if _inside(next):
			var next_key := next.y * columns + next.x
			if _taken[next_key] == 1:
				for line: Array in _lines[next_key]:
					if line[0] != owner and line[1] == axis:
						cost += BESIDE
	return cost


## The cells of the best line from a button to the label, or to the label's earlier lines in tree. Each is
## [cell, way], where way is the way the line runs into it. Empty when there is no way.
func _search(owner: int, end: Dictionary, start: Vector2, toward: int, tree: Dictionary) -> Array:
	var input := _names.find(end["input"])
	var cluster := _names.find(end["cluster"])
	var from := _cell_of(end["point"])
	var goal := _cell_of(start).clamp(Vector2i.ZERO, Vector2i(columns - 1, rows - 1))
	var joining := not tree.is_empty()
	# For a join, the search heads for the cells of the earlier lines nearest the buttons.
	var aims: Array[Vector2i] = []
	for key: int in tree:
		if tree[key]["far"] < 24.0:
			aims.append(Vector2i(key % columns, key / columns))
	var count := columns * rows * 8
	var best := PackedFloat32Array()
	best.resize(count)
	best.fill(INF)
	var back := PackedInt32Array()
	back.resize(count)
	back.fill(-1)
	var heap := _Heap.new()
	# The stubs: straight out of the button, each way.
	for way in 8:
		var turn := absi(posmod(way - toward + 4, 8) - 4)
		var cost := turn * STUB_TURN
		var at := from
		var previous := -1
		var ok := _inside(at)
		for step in STUB:
			at += WAYS[way]
			if not _inside(at) or not _free(at, input, cluster):
				ok = false
				break
			cost += _length(way) + _meeting(owner, at - WAYS[way], at, way, false)
			var state := (at.y * columns + at.x) * 8 + way
			if cost < best[state]:
				best[state] = cost
				back[state] = previous
			previous = state
		if ok:
			heap.push(cost + GREED * (_nearest(at, aims) if joining else _guess(at, goal)), previous)
	var found := -1
	var found_cost := INF

	while not heap.is_empty():
		var top := heap.pop()
		var state: int = top[1]
		var cost := best[state]
		if top[0] >= found_cost:
			break
		var key := state / 8
		var at := Vector2i(key % columns, key / columns)
		var way := state % 8
		if joining:
			if tree.has(key) and absi(tree[key]["axis"] - way % 4) != 2:
				var total: float = cost + JOIN_FAR * tree[key]["far"]
				if total < found_cost:
					found_cost = total
					found = state
				continue
		elif at == goal and way == toward:
			found = state
			break
		for turn in [0, 1, -1]:
			var next_way := posmod(way + turn, 8)
			var next := at + WAYS[next_way]
			if not _inside(next) or not _free(next, input, cluster):
				continue
			var next_cost: float = cost + _length(next_way) + (BEND if turn != 0 else 0.0)
			if next_way % 2 == 0 and _guess(next, from) > ENDS and (joining or _guess(next, goal) > ENDS):
				next_cost += LEVEL
			next_cost += _meeting(owner, at, next, next_way, turn != 0)
			var next_state := (next.y * columns + next.x) * 8 + next_way
			if next_cost < best[next_state]:
				best[next_state] = next_cost
				back[next_state] = state
				heap.push(next_cost + GREED * (_nearest(next, aims) if joining else _guess(next, goal)), next_state)
	if found == -1:
		return []
	var out: Array = []
	var state := found
	while state != -1:
		out.append([Vector2i((state / 8) % columns, (state / 8) / columns), state % 8])
		state = back[state]
	out.reverse()
	# The button's own cell, before the stub.
	out.push_front([from, out[0][1] if not out.is_empty() else 0])
	return out


static func _length(way: int) -> float:
	return 1.4142 if way % 2 == 1 else 1.0


## The shortest a line could be from a cell to the nearest of some others, in cells.
static func _nearest(at: Vector2i, aims: Array[Vector2i]) -> float:
	var out := INF
	for aim in aims:
		out = minf(out, _guess(at, aim))
	return out if out != INF else 0.0


## The shortest a line could be from a cell to another, in cells: a lower bound on its cost.
static func _guess(a: Vector2i, b: Vector2i) -> float:
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	return maxi(dx, dy) + 0.4142 * mini(dx, dy)


## A line's cells as points in pixels: a point at each bend. Its first part runs through the button's point, and its
## last part through the label's point, if there is one, or meets an earlier line.
func _points(cells: Array, button: Vector2, label: Vector2, earlier: Array[PackedVector2Array]) -> PackedVector2Array:
	# Each straight part, as [point on it, way].
	var parts: Array = []
	for i in range(1, cells.size()):
		var way: int = cells[i][1]
		if parts.is_empty() or parts[-1][1] != way:
			parts.append([_centre(cells[i - 1][0]), way])
	if parts.is_empty():
		return PackedVector2Array([button, label if label != Vector2.INF else button])
	parts[0][0] = button
	var last_cell := _centre(cells[-1][0])
	var end := last_cell
	if label != Vector2.INF:
		if parts.size() > 1:
			parts[-1][0] = label
		end = label
	else:
		end = _meet(parts[-1], last_cell, earlier)
	var out := PackedVector2Array([button])
	for i in range(1, parts.size()):
		out.append(_crossing(parts[i - 1], parts[i]))
	out.append(end)
	return _without_turn_backs(out)


## A line with no point where it turns back on itself: such a point is dropped, and the line runs on straight. It
## happens where a label starts short of the grid's edge, so the last cell is past the label.
static func _without_turn_backs(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([line[0]])
	for i in range(1, line.size()):
		if out.size() >= 2 and i < line.size():
			var before := out[-1] - out[-2]
			var after := line[i] - out[-1]
			if before.length() > 0.001 and after.length() > 0.001 and before.normalized().dot(after.normalized()) < -0.99:
				out.remove_at(out.size() - 1)
		out.append(line[i])
	return out


## Where two straight parts meet.
func _crossing(a: Array, b: Array) -> Vector2:
	var u := Vector2(WAYS[a[1]])
	var v := Vector2(WAYS[b[1]])
	var across := u.cross(v)
	if absf(across) < 0.0001:
		return b[0]
	var t: float = (b[0] - a[0]).cross(v) / across
	return a[0] + u * t


## Where a last part meets an earlier line, near a cell.
func _meet(part: Array, near: Vector2, earlier: Array[PackedVector2Array]) -> Vector2:
	var best := near
	var nearest := INF
	var way := Vector2(WAYS[part[1]]).normalized()
	for line in earlier:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var on := Geometry2D.get_closest_point_to_segment(near, a, b)
			if on.distance_to(near) >= nearest:
				continue
			nearest = on.distance_to(near)
			best = on
			var meets: Variant = Geometry2D.line_intersects_line(part[0], way, a, (b - a).normalized())
			if meets != null and (meets as Vector2).distance_to(on) < cell * 1.5:
				best = Geometry2D.get_closest_point_to_segment(meets, a, b)
	return best


## A queue that gives back its lowest entry first: entries are [cost, state].
class _Heap:
	var _costs := PackedFloat32Array()
	var _states := PackedInt32Array()

	func is_empty() -> bool:
		return _costs.is_empty()

	func push(cost: float, state: int) -> void:
		_costs.append(cost)
		_states.append(state)
		var i := _costs.size() - 1
		while i > 0:
			var up := (i - 1) / 2
			if _costs[up] <= _costs[i]:
				break
			_swap(i, up)
			i = up

	func pop() -> Array:
		var out := [_costs[0], _states[0]]
		var last := _costs.size() - 1
		_swap(0, last)
		_costs.resize(last)
		_states.resize(last)
		var i := 0
		while true:
			var low := i
			for child in [2 * i + 1, 2 * i + 2]:
				if child < last and _costs[child] < _costs[low]:
					low = child
			if low == i:
				break
			_swap(i, low)
			i = low
		return out

	func _swap(a: int, b: int) -> void:
		var cost := _costs[a]
		_costs[a] = _costs[b]
		_costs[b] = cost
		var state := _states[a]
		_states[a] = _states[b]
		_states[b] = state
