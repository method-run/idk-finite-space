class_name PadEgress
extends RefCounted
## The lines of the controller picture, in two parts: a way out of the controller from a button, and a short join
## from the way out to the label.
##
## Each button has a few ways out to each side: to the port column on the left of the controller, and to the port
## column on the right. Each ends level at its port column, at a different height: one is the best way out, and the
## others aim at the heights in AIMS. The ways out are laid out once, in units of PadLayout.INPUTS, and kept: the
## buttons never move, so the picture only scales them. See ways_out().
##
## The ways out follow the rules of PadRoutes. Each runs level, upright, or at 45 degrees, and turns by 45 degrees at
## a time. It leaves its button straight for a short way, toward its side when it can, and goes round the other
## buttons. Away from the button and the port, it runs at 45 degrees more than level or upright. Each way out is laid
## out for its button alone. The controller has room for only a few lines to cross it, so the ways out of all the
## buttons cannot keep clear of each other. Only the lines that show must.
##
## When the layout changes, the lines that show take their ways out front first, in the order of their labels. Each
## takes the way out whose port is nearest its label's height, of those that keep clear of the lines in front of it
## and end near enough that height for a join at 45 degrees. When none does, its way out is laid out again, round the
## lines in front of it and toward its label. A map of what it costs to get to each port column guides every search,
## so a search is short. See lay_out().
##
## Then each line gets a join: level out of the port, at 45 degrees, and level into the label. Where one 45-degree run
## is too short, the join runs upright between two. The joins of a side are laid out front first, and cross each other
## on straight parts.

## The eight ways a line can run, clockwise from right. Way i and way i + 4 are opposite.
const WAYS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]
const RIGHT := 0
const LEFT := 4
## The turns a line can make in one step, and the cells beside a cell.
const TURNS: Array[int] = [0, 1, -1]
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## The size of the grid's cells, in units: about PadDiagram.ROUTE_CELL. The columns at the two edges are the port
## columns.
const CELL := 0.17
## How far the port columns are from the controller's middle, in units: just outside the body's widest point.
const PORT_X := 5.6
## The top and the bottom of the grid, in units. The top is 0.3 units over PadDiagram.TOP, as the grid of PadRoutes
## is: a line from a trigger to the far side has no other way over the bumpers. The bottom is PadDiagram.BOTTOM.
const TOP := -3.8
const BOTTOM := 3.2
## How many cells a way out runs straight out of its button.
const STUB := 3
## What a stub costs for each 45 degrees between its way and the way to its side.
const STUB_TURN: Array[float] = [0.0, 1.5, 5.0]
## What a step of a way out costs, on top of its length in cells: for a bend, and for each level or upright cell away
## from the ends. Bends cost a lot, so that a way out has a few long parts, not many short ones.
const BEND := 8.0
const LEVEL := 0.6
## How many cells from the button and from the port a way out runs level or upright at no extra cost.
const NEAR := 3
## What a step costs for meeting a line in front: crossing it on a straight part, or a clash. A clash is running
## along it or beside it, or crossing it at a bend.
const CROSS := 4.0
const CLASH := 100.0
## What a way out costs for each cell that its port is too far from the height it aims at.
const AIM := 2.0
## The heights, in units, that the ways out of each button aim their ports at, besides the best way out. A line takes
## the way out whose port is nearest its label's height. A way out may end AIM_REACH from its aim at no cost.
const AIMS: Array[float] = [-3.0, -1.8, -0.6, 0.6, 1.8, 3.0]
const AIM_REACH := 0.6
## How much the search trusts its guess of the cost still to go. Over 1, it finds a good way fast, if not the best.
const GREED := 1.3
## How far a join runs level out of its label, in units.
const LABEL_LEVEL := 0.5
## What a join costs: for each pixel of its upright run, for each crossing, for each pixel that its 45-degree run is
## from its label, and for running beside another join or crossing one at a bend.
const JOIN_UPRIGHT := 1.0
const JOIN_CROSS := 40.0
const JOIN_SHIFT := 0.05
const JOIN_CLASH := 1000.0
## How far off its label's height a join may end, in pixels, so that it runs level all the way.
const SNAP := 6.0
## How far from a bend a crossing must be, in pixels, so that its gap is on a straight part.
const BEND_CLEAR := 8.0

## The ways out, worked out once: see ways_out().
static var _done := {}
static var _lock := Mutex.new()

var cell := CELL
## The middle of the top left cell, in units.
var origin := Vector2.ZERO
var columns := 0
var rows := 0
## For each cell: the button over it, as an index into _names, or -1, and the cluster round it, or -1.
var _button := PackedInt32Array()
var _area := PackedInt32Array()
## For each cell: the ways that the body's edge runs through it, as bits, one for each way modulo 4.
var _edge := PackedByteArray()
var _names: Array[String] = []
## The ways out, by number: each {input, right, point, cluster, toward, goal}. _ids gives each one's number by key.
var _outs: Array[Dictionary] = []
var _ids := {}
## For each port column, left then right: the map of what it costs to get there from each cell and way. See
## _distances(). The search uses it as its guess of the cost still to go.
var _far: Array[PackedFloat32Array] = []
## For each cell, as bits, one for each way out: the lines through it, and the ones that bend in it. For each cell and
## way modulo 4: the lines that run through it that way.
var _any := PackedInt64Array()
var _bend := PackedInt64Array()
var _along := PackedInt64Array()


## The ways out, laid out on the first call and kept: {ways, seconds, planner}. ways gives, by key, the ways out of a
## button to a side, each as cells of the grid from the button to its port: see key() and _search(). scene is what
## PadDiagram.egress_scene() gives.
static func ways_out(scene: Dictionary) -> Dictionary:
	_lock.lock()
	if _done.is_empty():
		var started := Time.get_ticks_usec()
		var planner := PadEgress.new(scene)
		_done = planner._lay_all()
		_done["planner"] = planner
		_done["seconds"] = (Time.get_ticks_usec() - started) / 1000000.0
	_lock.unlock()
	return _done


## Forgets the ways out, so that the next call to ways_out() lays them out again: for timing.
static func forget() -> void:
	_lock.lock()
	_done = {}
	_lock.unlock()


## The key of a button's way out to one side.
static func key(input: String, right: bool) -> String:
	return "%s %s" % [input, "right" if right else "left"]


## A grid round the controller, with its buttons, clusters, and edge marked from a scene. With no scene, an empty
## grid, for a copy: see _fresh().
func _init(scene := {}) -> void:
	if scene.is_empty():
		return
	columns = roundi(2.0 * PORT_X / CELL) + 1
	cell = 2.0 * PORT_X / (columns - 1)
	rows = int((BOTTOM - TOP) / cell)
	origin = Vector2(-PORT_X, TOP + cell / 2.0)
	_button.resize(columns * rows)
	_button.fill(-1)
	_area.resize(columns * rows)
	_area.fill(-1)
	_edge.resize(columns * rows)
	for button: Array in scene["buttons"]:
		_mark(_button, button[0], _index_of(button[1]))
	for area: Array in scene["areas"]:
		_mark(_area, area[0], _index_of(area[1]))
	_add_edge(scene["edge"])
	var points: Dictionary = scene["points"]
	for right: bool in [false, true]:
		for input: String in points:
			_ids[key(input, right)] = _outs.size()
			_outs.append({
				"input": input, "right": right, "point": points[input], "cluster": scene["clusters"][input],
				"toward": RIGHT if right else LEFT, "goal": columns - 1 if right else 0,
			})
	_clear()


## An empty copy of this grid, with the same buttons, clusters, edge, ways out, and map, but no lines on it.
func _fresh() -> PadEgress:
	var out := PadEgress.new()
	out.cell = cell
	out.origin = origin
	out.columns = columns
	out.rows = rows
	out._button = _button
	out._area = _area
	out._edge = _edge
	out._names = _names
	out._outs = _outs
	out._ids = _ids
	out._far = _far
	out._clear()
	return out


func _clear() -> void:
	_any = PackedInt64Array()
	_any.resize(columns * rows)
	_bend = PackedInt64Array()
	_bend.resize(columns * rows)
	_along = PackedInt64Array()
	_along.resize(columns * rows * 4)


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


## Marks the body's edge, which lines may cross but not run along.
func _add_edge(points: PackedVector2Array) -> void:
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var way := wrapi(roundi((b - a).angle() / (PI / 4.0)), 0, 8)
		var steps := maxi(int(a.distance_to(b) / (cell / 2.0)), 1)
		for k in steps:
			var at := _cell_of(a.lerp(b, float(k) / steps))
			if _inside(at):
				_edge[at.y * columns + at.x] |= 1 << (way % 4)


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i(((point - origin) / cell).round())


func _centre(at: Vector2i) -> Vector2:
	return origin + Vector2(at) * cell


func _inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < columns and at.y < rows


## Lays out the map of each port column, then the ways out of each button to each side, alone: the best one, and one
## for each height in AIMS. Ways out that end at the same port are kept once.
func _lay_all() -> Dictionary:
	_far = [_distances(0, LEFT), _distances(columns - 1, RIGHT)]
	var ways := {}
	for id in _outs.size():
		var name := key(_outs[id]["input"], _outs[id]["right"])
		var found: Array = []
		var ports := {}
		for aim: float in [NAN] + AIMS:
			var cells := _search(id, 0, aim, AIM_REACH)
			if not cells.is_empty() and not ports.has(cells[-1][0]):
				ports[cells[-1][0]] = true
				found.append(cells)
		if found.is_empty():
			push_warning("no way out for " + name)
		ways[name] = found
	return {"ways": ways}


## For each cell and way, the least cost from a line in that cell, running that way, to the port column goal: its
## length in cells and its bends, round the buttons and the clusters, by the rules of _open(). INF where no line can
## be. It is worked out back from the port column, one step at a time.
func _distances(goal: int, toward: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(columns * rows * 8)
	out.fill(INF)
	var heap := _Heap.new()
	for y in rows:
		if _open(Vector2i(goal, y), toward, -1, -1, goal, toward):
			var state := (y * columns + goal) * 8 + toward
			out[state] = 0.0
			heap.push(0.0, state)
	while not heap.is_empty():
		var top := heap.pop()
		var state: int = top[1]
		if top[0] > out[state]:
			continue
		var here := state / 8
		var way := state % 8
		var before := Vector2i(here % columns, here / columns) - WAYS[way]
		for turn in TURNS:
			# The way the line runs into the cell before, so that it turns by turn into this one.
			var before_way := posmod(way - turn, 8)
			if not _open(before, before_way, -1, -1, goal, toward):
				continue
			var cost := out[state] + _length(way) + (BEND if turn != 0 else 0.0)
			var before_state := (before.y * columns + before.x) * 8 + before_way
			if cost < out[before_state]:
				out[before_state] = cost
				heap.push(cost, before_state)
	return out


## The search's guess of the cost still to go from a line in a cell, running a way: its cost on the map, or on its
## own button or in its own cluster, where the map has none, the columns still to cross. With an aim, the line must
## also climb to within reach of the aim's height, or pay more than a cell for each cell that it does not, so the
## guess is at least that climb.
func _guess(far: PackedFloat32Array, at: Vector2i, way: int, goal: int, aim: float, reach: float) -> float:
	var known := far[(at.y * columns + at.x) * 8 + way]
	if known == INF:
		known = float(absi(at.x - goal))
	if is_nan(aim):
		return known
	return maxf(known, (absf(origin.y + at.y * cell - aim) - reach) / cell)


## The cells of the best way out, from its button to its port. Each is [cell, way], where way is the way the line runs
## into it. Empty when there is no way. taken is the lines in front to keep clear of, as bits. With an aim, in units,
## the way out also costs AIM for each cell that its port is more than reach from the aim's height.
func _search(id: int, taken: int, aim := NAN, reach := 0.0) -> Array:
	var way_out := _outs[id]
	var input := _names.find(way_out["input"])
	var area := _names.find(way_out["cluster"])
	var toward: int = way_out["toward"]
	var goal: int = way_out["goal"]
	var far := _far[0 if goal == 0 else 1]
	var from := _cell_of(way_out["point"])
	var count := columns * rows * 8
	var best := PackedFloat32Array()
	best.resize(count)
	best.fill(INF)
	var back := PackedInt32Array()
	back.resize(count)
	back.fill(-1)
	var done := PackedByteArray()
	done.resize(count)
	var heap := _Heap.new()
	# The stubs: straight out of the button, each way that does not point away from the side.
	for way in 8:
		var turn := absi(posmod(way - toward + 4, 8) - 4)
		if turn >= STUB_TURN.size():
			continue
		var cost := STUB_TURN[turn]
		var at := from
		var previous := -1
		var ok := true
		for step in STUB:
			var next := at + WAYS[way]
			if not _open(next, way, input, area, goal, toward):
				ok = false
				break
			cost += _length(way) + _meeting(at, next, way, false, taken)
			var state := (next.y * columns + next.x) * 8 + way
			if cost < best[state]:
				best[state] = cost
				back[state] = previous
			previous = state
			at = next
		if ok:
			heap.push(cost + GREED * _guess(far, at, way, goal, aim, reach), previous)
	var found := -1
	while not heap.is_empty():
		var state: int = heap.pop()[1]
		# A finished way out, with the cost of its port's height in its place in the queue.
		if state < 0:
			found = -state - 1
			break
		if done[state]:
			continue
		done[state] = 1
		var cost := best[state]
		var here := state / 8
		var at := Vector2i(here % columns, here / columns)
		var way := state % 8
		if at.x == goal and way == toward:
			found = state
			break
		for turn in TURNS:
			var next_way := posmod(way + turn, 8)
			var next := at + WAYS[next_way]
			if not _open(next, next_way, input, area, goal, toward):
				continue
			var next_cost: float = cost + _length(next_way) + (BEND if turn != 0 else 0.0)
			next_cost += _meeting(at, next, next_way, turn != 0, taken) + _shape_cost(next, next_way, from, goal)
			var next_state := (next.y * columns + next.x) * 8 + next_way
			if next_cost < best[next_state]:
				best[next_state] = next_cost
				back[next_state] = state
				if next.x == goal and next_way == toward and not is_nan(aim):
					var off := maxf(absf(_centre(next).y - aim) - reach, 0.0) / cell
					heap.push(next_cost + AIM * off, -next_state - 1)
				else:
					heap.push(next_cost + GREED * _guess(far, next, next_way, goal, aim, reach), next_state)
	if found == -1:
		return []
	var out: Array = []
	var state := found
	while state != -1:
		out.append([Vector2i((state / 8) % columns, (state / 8) / columns), state % 8])
		state = back[state]
	out.reverse()
	# The button's own cell, before the stub.
	out.push_front([from, out[0][1]])
	return out


## The cells of a line from a button to a label's first line, which it joins as near the buttons as it can: [cell,
## way] from the button's cell to a cell of the first line. Empty when there is none. It leaves its button straight,
## toward its side, and meets the first line across a straight part of it, not along it and not at a bend. It keeps
## clear of the lines in taken.
func _search_to(id: int, trunk: Array, taken: int) -> Array:
	var way_out := _outs[id]
	var input := _names.find(way_out["input"])
	var area := _names.find(way_out["cluster"])
	var toward: int = way_out["toward"]
	var from := _cell_of(way_out["point"])
	# The first line's cells, each with the way it runs there, or -1 at its bends and its ends.
	var goal := {}
	for i in trunk.size():
		var bent: bool = i == 0 or i == trunk.size() - 1 or trunk[i + 1][1] != trunk[i][1] or trunk[i][1] != trunk[i - 1][1]
		goal[trunk[i][0]] = -1 if bent else trunk[i][1]
	var count := columns * rows * 8
	var best := PackedFloat32Array()
	best.resize(count)
	best.fill(INF)
	var back := PackedInt32Array()
	back.resize(count)
	back.fill(-1)
	var heap := _Heap.new()
	for way in 8:
		var turn := absi(posmod(way - toward + 4, 8) - 4)
		if turn >= STUB_TURN.size():
			continue
		var cost := STUB_TURN[turn]
		var at := from
		var previous := -1
		var ok := true
		for step in STUB:
			var next := at + WAYS[way]
			if goal.has(next) or not _open(next, way, input, area, -2, toward):
				ok = false
				break
			cost += _length(way) + _meeting(at, next, way, false, taken)
			var state := (next.y * columns + next.x) * 8 + way
			if cost < best[state]:
				best[state] = cost
				back[state] = previous
			previous = state
			at = next
		if ok:
			heap.push(cost + _to_trunk(at, goal), previous)
	var found := -1
	var done := PackedByteArray()
	done.resize(count)
	while not heap.is_empty():
		var state: int = heap.pop()[1]
		if done[state]:
			continue
		done[state] = 1
		var here := state / 8
		var at := Vector2i(here % columns, here / columns)
		if goal.has(at):
			found = state
			break
		var way := state % 8
		for turn in TURNS:
			var next_way := posmod(way + turn, 8)
			var next := at + WAYS[next_way]
			var meets := goal.has(next)
			if meets:
				var there: int = goal[next]
				if there == -1 or there % 4 == next_way % 4 or turn != 0:
					continue
			elif not _open(next, next_way, input, area, -2, toward):
				continue
			var next_cost: float = best[state] + _length(next_way) + (BEND if turn != 0 else 0.0)
			if not meets:
				next_cost += _meeting(at, next, next_way, turn != 0, taken)
				if next_way % 2 == 0 and maxi(absi(next.x - from.x), absi(next.y - from.y)) > NEAR:
					next_cost += LEVEL
			var next_state := (next.y * columns + next.x) * 8 + next_way
			if next_cost < best[next_state]:
				best[next_state] = next_cost
				back[next_state] = state
				heap.push(next_cost + _to_trunk(next, goal), next_state)
	if found == -1:
		return []
	var out: Array = []
	var state := found
	while state != -1:
		out.append([Vector2i((state / 8) % columns, (state / 8) / columns), state % 8])
		state = back[state]
	out.reverse()
	out.push_front([from, out[0][1]])
	return out


## The fewest steps from a cell to the nearest cell of a first line, with a 45-degree step as long as it is.
static func _to_trunk(at: Vector2i, goal: Dictionary) -> float:
	var nearest := INF
	for cell: Vector2i in goal:
		var d := (cell - at).abs()
		nearest = minf(nearest, maxi(d.x, d.y) + 0.4142 * mini(d.x, d.y))
	return nearest


## A branch's cells as points in units: from its button to where its last part meets the first line, trunk.
func _branch_points(cells: Array, button: Vector2, trunk: PackedVector2Array) -> PackedVector2Array:
	var parts: Array = []
	for i in range(1, cells.size()):
		var way: int = cells[i][1]
		if parts.is_empty() or parts[-1][1] != way:
			parts.append([_centre(cells[i - 1][0]), way])
	parts[0][0] = button
	var out := PackedVector2Array([button])
	for i in range(1, parts.size()):
		out.append(_crossing(parts[i - 1], parts[i]))
	var from := out[-1]
	var end := _centre(cells[-1][0])
	var reach := from + Vector2(WAYS[parts[-1][1]]).normalized() * (from.distance_to(end) + 2.0 * cell)
	for k in trunk.size() - 1:
		var meets: Variant = Geometry2D.segment_intersects_segment(from, reach, trunk[k], trunk[k + 1])
		if meets != null:
			end = meets
			break
	out.append(end)
	return out


## True when a way out can step into a cell: it is on the grid, no other button is over it, it is in no cluster but the
## button's own, the body's edge does not run that way through it, and it is in a port column only as the end of the
## way out, running level into its own port.
func _open(at: Vector2i, way: int, input: int, area: int, goal: int, toward: int) -> bool:
	if not _inside(at):
		return false
	if at.x == 0 or at.x == columns - 1:
		if at.x != goal or way != toward:
			return false
	var here := at.y * columns + at.x
	if _edge[here] & (1 << (way % 4)):
		return false
	var button := _button[here]
	var around := _area[here]
	return (button == -1 or button == input) and (around == -1 or around == area)


## What a step costs for its shape: a level or an upright step costs more away from the button and the port, so that
## the middle of a way out runs at 45 degrees.
func _shape_cost(at: Vector2i, way: int, from: Vector2i, goal: int) -> float:
	if way % 2 == 1:
		return 0.0
	if maxi(absi(at.x - from.x), absi(at.y - from.y)) <= NEAR or absi(at.x - goal) <= NEAR:
		return 0.0
	return LEVEL


## What a step costs for meeting the lines in front, of those in taken: from cell from into cell to, along way, with a
## bend in from when bends. A crossing on a straight part costs CROSS. A clash costs CLASH: running along a line or in
## a cell beside it the same way, so that lines keep more than a cell apart, or crossing one at a bend.
func _meeting(from: Vector2i, to: Vector2i, way: int, bends: bool, taken: int) -> float:
	if taken == 0:
		return 0.0
	var axis := way % 4
	var here := to.y * columns + to.x
	var hit := 0
	var cost := 0.0
	var met := _any[here] & taken
	if met:
		hit |= _along[here * 4 + axis] & taken
		var crossing := met & ~_along[here * 4 + axis]
		hit |= crossing & _bend[here]
		if crossing & ~_bend[here]:
			cost += CROSS
	# A bend is not on another line.
	if bends:
		hit |= _any[from.y * columns + from.x] & taken
	# A step at 45 degrees can cross a line at 45 degrees the other way between cells.
	if way % 2 == 1:
		var side_a := from.y * columns + to.x
		var side_b := to.y * columns + from.x
		var other_axis := (way + 2) % 4
		var x := _along[side_a * 4 + other_axis] & _along[side_b * 4 + other_axis] & taken
		if x:
			if bends:
				hit |= x
			hit |= x & (_bend[side_a] | _bend[side_b])
			if x & ~hit:
				cost += CROSS
	for side in SIDES:
		var next := to + side
		if _inside(next):
			hit |= _along[(next.y * columns + next.x) * 4 + axis] & taken
	if hit:
		cost += CLASH
	return cost


## Of a button's ways out, the one whose port is nearest the aim's height, of those that keep clear of the lines in
## taken and end within reach of the aim. Empty when none does.
func _pick(ways: Array, taken: int, aim: float, reach: float) -> Array:
	var best: Array = []
	var best_off := INF
	for cells: Array in ways:
		var off := absf(_centre(cells[-1][0]).y - aim)
		if off <= reach + 0.01 and off < best_off and _clear_of(cells, taken):
			best = cells
			best_off = off
	return best


## True when a line of cells keeps clear of the lines in taken: it crosses them only on straight parts.
func _clear_of(cells: Array, taken: int) -> bool:
	if taken == 0:
		return true
	for i in range(1, cells.size()):
		if _meeting(cells[i - 1][0], cells[i][0], cells[i][1], cells[i][1] != cells[i - 1][1], taken) >= CLASH:
			return false
	return true


## Marks a line's cells as taken, for the lines after it. A bend's cell holds both of its ways.
func _claim(id: int, cells: Array) -> void:
	var bit := 1 << id
	for i in cells.size():
		var at: Vector2i = cells[i][0]
		var way: int = cells[i][1]
		var here := at.y * columns + at.x
		_any[here] |= bit
		_along[here * 4 + way % 4] |= bit
		if i + 1 < cells.size() and cells[i + 1][1] != way:
			_along[here * 4 + cells[i + 1][1] % 4] |= bit
			_bend[here] |= bit


static func _length(way: int) -> float:
	return 1.4142 if way % 2 == 1 else 1.0


## A way out's cells as points in units: a point at each bend. Its first part runs through the button's point. It
## ends at its port column, on the line of its last part, which is level: when the way out has one part, that is the
## button's height, not the middle of the last cell.
func _points(cells: Array, button: Vector2) -> PackedVector2Array:
	# Each straight part, as [point on it, way].
	var parts: Array = []
	for i in range(1, cells.size()):
		var way: int = cells[i][1]
		if parts.is_empty() or parts[-1][1] != way:
			parts.append([_centre(cells[i - 1][0]), way])
	parts[0][0] = button
	var out := PackedVector2Array([button])
	for i in range(1, parts.size()):
		out.append(_crossing(parts[i - 1], parts[i]))
	out.append(Vector2(_centre(cells[-1][0]).x, parts[-1][0].y))
	return out


## Where two straight parts meet.
static func _crossing(a: Array, b: Array) -> Vector2:
	var u := Vector2(WAYS[a[1]])
	var v := Vector2(WAYS[b[1]])
	var across := u.cross(v)
	if absf(across) < 0.0001:
		return b[0]
	var t: float = (b[0] - a[0]).cross(v) / across
	return a[0] + u * t


## Lays out the lines of a plan: {routes: {group: [lines]}, order: groups front first, repaired: ways out laid out
## again}. Each line runs from a button along its way out to its port, then along a join to its label. The plan gives
## the labels front first, each {group, start, rect, right, targets}, with start and rect in pixels and targets the
## buttons that its lines go to; the scene, as PadDiagram.egress_scene() gives it; and origin and unit, which put
## units on the screen. See PadDiagram._egress_plan().
static func lay_out(plan: Dictionary) -> Dictionary:
	var out := {"routes": {}, "order": [], "repaired": []}
	var done := ways_out(plan["scene"])
	var planner: PadEgress = done["planner"]
	var board := planner._fresh()
	var labels: Array = plan["labels"]
	var origin: Vector2 = plan["origin"]
	var unit: float = plan["unit"]
	# The ways out of the lines that show, front first, and for each side, the joins to lay out.
	var taken := 0
	var items: Array = [[], []]
	# The lines from a label's other buttons to its first line, each [label, line].
	var branches: Array = []
	for i in labels.size():
		var label: Dictionary = labels[i]
		var right: bool = label["right"]
		var start: Vector2 = label["start"]
		# The label's height, and how far a join can climb at 45 degrees between the port column and the label.
		var aim := (start.y - origin.y) / unit
		var reach := maxf(absf(start.x - origin.x) / unit - PORT_X - LABEL_LEVEL, 0.0)
		# The label's first line, in units and as cells, which the lines to its other buttons join.
		var trunk := PackedVector2Array()
		var trunk_cells: Array = []
		for input: String in label["targets"]:
			var name := key(input, right)
			var id: int = planner._ids[name]
			if not trunk_cells.is_empty():
				var branch := board._search_to(id, trunk_cells, taken)
				if not branch.is_empty():
					board._claim(id, branch)
					taken |= 1 << id
					var line := PackedVector2Array()
					for p in board._branch_points(branch, planner._outs[id]["point"], trunk):
						line.append(origin + p * unit)
					branches.append([i, line])
					continue
			var cells := board._pick(done["ways"][name], taken, aim, reach)
			if cells.is_empty():
				cells = board._search(id, taken, aim, reach)
				out["repaired"].append(name)
			if cells.is_empty():
				continue
			board._claim(id, cells)
			taken |= 1 << id
			var way := PackedVector2Array()
			var points := board._points(cells, planner._outs[id]["point"])
			for p in points:
				way.append(origin + p * unit)
			if trunk_cells.is_empty():
				trunk_cells = cells
				trunk = points
			items[int(right)].append({"label": i, "way": way, "start": start})
	var lines := {}
	for right: bool in [false, true]:
		var side: Array = items[int(right)]
		var boxes: Array = []
		for i in labels.size():
			if labels[i]["right"] == right:
				boxes.append({"label": i, "start": labels[i]["start"], "rect": labels[i]["rect"]})
		var joins := _joins(side, boxes, right, unit)
		for k in side.size():
			var i: int = side[k]["label"]
			if not lines.has(i):
				lines[i] = []
			lines[i].append(_joined(side[k]["way"], joins[k]))
	for branch: Array in branches:
		if not lines.has(branch[0]):
			lines[branch[0]] = []
		lines[branch[0]].append(branch[1])
	for i in labels.size():
		var group: String = labels[i]["group"]
		var found: Array[PackedVector2Array] = []
		found.assign(lines.get(i, []))
		out["routes"][group] = found
		out["order"].append(group)
	return out


## A way out and its join as one line, from the button to the label, without points that do not bend it.
static func _joined(way: PackedVector2Array, join: PackedVector2Array) -> PackedVector2Array:
	var all := way.duplicate()
	for i in range(1, join.size()):
		all.append(join[i])
	var out := PackedVector2Array()
	for p in all:
		if not out.is_empty() and out[-1].distance_to(p) < 0.01:
			continue
		if out.size() >= 2 and absf((out[-1] - out[-2]).cross(p - out[-1])) < 0.01 and (out[-1] - out[-2]).dot(p - out[-1]) > 0.0:
			out[-1] = p
			continue
		out.append(p)
	return out


## The joins of one side, front first: for each item, a line from the end of its way out to its label's start, in
## pixels. Each item is {label, way, start}, and boxes gives every label of the side as {label, start, rect}. Each join
## takes the cheapest of its shapes, against the joins before it: see _shapes() and _join_cost().
static func _joins(items: Array, boxes: Array, right: bool, unit: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	# The right side is worked out as the left side's mirror image.
	var flip := Vector2(-1.0 if right else 1.0, 1.0)
	var spacing := 2.0 * CELL * unit
	var placed: Array[PackedVector2Array] = []
	for item: Dictionary in items:
		var port: Vector2 = item["way"][-1] * flip
		var start: Vector2 = item["start"] * flip
		var low := _lowest(item["label"], boxes, port, start, flip, unit)
		var best := PackedVector2Array([port, start])
		var best_cost := INF
		for shape: Array in _shapes(port, start, low, spacing):
			var cost: float = shape[1] + _join_cost(shape[0], placed, spacing)
			if cost < best_cost:
				best_cost = cost
				best = shape[0]
		placed.append(best)
		var back := PackedVector2Array()
		for p in best:
			back.append(p * flip)
		out.append(back)
	return out


## Where a join's 45-degree run can start nearest its label, in the left side's frame: a short way out of the label,
## and past the names of the other labels at the heights that the run goes through.
static func _lowest(label: int, boxes: Array, port: Vector2, start: Vector2, flip: Vector2, unit: float) -> float:
	var low := start.x + minf(LABEL_LEVEL * unit, maxf((port.x - start.x) / 3.0, 0.0))
	var top := minf(start.y, port.y)
	var bottom := maxf(start.y, port.y)
	for box: Dictionary in boxes:
		var rect: Rect2 = box["rect"]
		if box["label"] != label and rect.end.y > top and rect.position.y < bottom:
			low = maxf(low, (box["start"] * flip).x)
	return minf(low, port.x)


## The shapes a join can take, each [points, cost], in the left side's frame, where the label is left of the port.
## Each runs level out of the port, at 45 degrees, and level into the label. Its 45-degree run lies between low and
## the port. When one run is too short to reach the label's height, the join runs upright between two runs at 45
## degrees, as long as they fit.
static func _shapes(port: Vector2, start: Vector2, low: float, spacing: float) -> Array:
	var out: Array = []
	var rise := absf(start.y - port.y)
	var way := signf(start.y - port.y)
	# A join only a few pixels off its label's height runs level: a step that small looks fussy.
	if rise < SNAP:
		out.append([PackedVector2Array([port, Vector2(start.x, port.y)]), 0.0])
		return out
	var high := port.x
	low = minf(low, high)
	var step := spacing / 2.0
	# One run at 45 degrees, from (x + rise, port.y) to (x, start.y).
	var x := low
	while x + rise <= high + 0.01:
		out.append([PackedVector2Array([port, Vector2(x + rise, port.y), Vector2(x, start.y), start]), (x - low) * JOIN_SHIFT])
		x += step
	# Two runs at 45 degrees, each k long, with an upright run between them at x.
	x = low + minf(spacing, (high - low) / 2.0)
	while x <= high - minf(spacing, (high - low) / 2.0) + 0.01:
		var k := minf(minf(rise / 2.0, x - low), high - x)
		if k < rise / 2.0 - 0.5:
			var points := PackedVector2Array([
				port, Vector2(x + k, port.y), Vector2(x, port.y + way * k), Vector2(x, start.y - way * k), Vector2(x - k, start.y), start,
			])
			out.append([points, (rise - 2.0 * k) * JOIN_UPRIGHT + (x - low) * JOIN_SHIFT])
		x += step
	if out.is_empty():
		# Almost no room: the two runs at 45 degrees as long as the room lets them be.
		var middle := (low + high) / 2.0
		var k := maxf((high - low) / 2.0, 0.5)
		out.append([PackedVector2Array([
			port, Vector2(middle + k, port.y), Vector2(middle, port.y + way * k), Vector2(middle, start.y - way * k), Vector2(middle - k, start.y), start,
		]), rise * JOIN_UPRIGHT * 4.0])
	return out


## What a join's points cost against the joins before it: each crossing costs JOIN_CROSS, and a crossing at a bend,
## or a run beside another join closer than spacing, costs JOIN_CLASH.
static func _join_cost(points: PackedVector2Array, placed: Array[PackedVector2Array], spacing: float) -> float:
	var cost := 0.0
	for other in placed:
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var u := (b - a) / length
			for j in other.size() - 1:
				var c := other[j]
				var d := other[j + 1]
				if c.distance_to(d) < 0.01:
					continue
				if absf(u.cross((d - c).normalized())) < 0.01:
					# Side by side: closer than spacing, along a shared stretch, is a clash.
					if absf((c - a).cross(u)) < spacing - 0.5:
						var t0 := (c - a).dot(u)
						var t1 := (d - a).dot(u)
						if maxf(t0, t1) > 0.5 and minf(t0, t1) < length - 0.5:
							cost += JOIN_CLASH
					continue
				var meets: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
				if meets == null:
					continue
				cost += JOIN_CROSS
				if _near_bend(meets, points) or _near_bend(meets, other):
					cost += JOIN_CLASH
	return cost


## True when a point is near a bend of a line: a point of the line where it changes way, or its port, when the line
## leaves its port at 45 degrees.
static func _near_bend(at: Vector2, line: PackedVector2Array) -> bool:
	for i in line.size() - 1:
		if i == 0 and absf(line[1].y - line[0].y) < 0.01:
			continue
		if at.distance_to(line[i]) < BEND_CLEAR:
			return true
	return false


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
