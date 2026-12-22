class_name CubesModel
## The cubes ship: a big block with a deep slot cut into its front, and a smaller block that overlaps its lower left
## front corner, with a square hole cut into its front. Clusters of antennae and flat panels sprout from the top of the
## big block and from its left side. Seen from the front and a
## little to the side, it is the user's sketch.
##
## The slot goes in from the front, and is open to the left, so the front face is a C. The big block is made of four
## boxes around the slot, and the small block of five boxes round its hole, so the cutouts have real walls. The
## cutouts are clean: their walls are only a little darker, so they read as deep. The engine bay is a shallow cut in
## the back face, made of two wide boxes that overlap, nearly filled with half spheres of many sizes that glow in the
## ship's colour. The sides with nothing on them are plain.
##
## The clusters line up with the ship's axes, like machinery. Each grows from rows that run mostly front to back, along
## the way the ship flies, with a few short rows across. The antennae stand straight out of the hull, with lengths
## that differ a lot, and the longest stand well past every panel. Flat panels lie across them, in the plane of their
## row. Beams run along each row and across it, and cross at right angles. Every part lines up with the x, y and z
## axes, on a fine grid. The ends are ragged, so the clusters look as if they
## go on into finer and finer detail. A fixed seed places everything, so every cubes ship looks the same.
##
## All boxes go into one mesh, and all glowing parts into a second mesh, so the ship costs two draws. Vertex colours
## shade the body colour: white keeps it, and darker greys darken it. All sizes are for a ship of size 1, in metres.
## Forward is -z, as for every ship.
##
## A ship far away shows the far model: see far_parts(). It has the same blocks, cuts and shades, with no faces
## inside. Each row of a cluster is a few slabs, a coarse outline of its masts. The engine bay is a flat glowing
## face. So it costs about as much to draw as the wedge.

## The big block, from its lowest corner to its highest.
const BLOCK_MIN := Vector3(-1.1, -0.85, -1.0)
const BLOCK_MAX := Vector3(1.1, 0.85, 1.0)
## The slot in the big block's front, in two parts. It is open at the front and at the left. Its floor has a step:
## on the left, over the small block, the floor is higher, so the big block keeps a band over the small block; on the
## right, the floor is lower, so no edge of the slot lines up with the top of the small block.
const SLOT_MIN := Vector3(-1.1, -0.16, -1.0)
const SLOT_MAX := Vector3(0.6, 0.28, 0.0)
const STEP_MIN := Vector3(-0.3, -0.48, -1.0)
const STEP_MAX := Vector3(0.6, -0.16, 0.0)
## The small block, over the big block's lower left front corner.
const SMALL_MIN := Vector3(-1.6, -1.15, -1.3)
const SMALL_MAX := Vector3(-0.65, -0.32, -0.4)
## The engine bay: two wide, shallow boxes cut into the back face, which overlap. Half spheres of many sizes fill its
## floor, nearly packed, and glow in the ship's colour.
const BAY_A_MIN := Vector3(-0.85, -0.45, BLOCK_MAX.z - BAY_DEPTH)
const BAY_A_MAX := Vector3(0.45, 0.65, BLOCK_MAX.z + 0.001)
const BAY_B_MIN := Vector3(-0.35, -0.7, BLOCK_MAX.z - BAY_DEPTH)
const BAY_B_MAX := Vector3(0.85, 0.3, BLOCK_MAX.z + 0.001)
const BAY_DEPTH := 0.2
## The sizes of the half spheres, and the room between them.
const DOME_SMALLEST := 0.06
const DOME_LARGEST := 0.26
const DOME_GAP := 0.015
## How far behind the ship's middle the engines end: the bay's floor, where the flame starts.
const ENGINE_BACK := BLOCK_MAX.z - BAY_DEPTH
## The ribbon: two upright bands, one along each side of the big block. Each band is two blades, up and down,
## from the middle of its side, so that a band is as tall as the side at the ship, and fans out to twice that.
const RIBBON_BLADES: Array[float] = [90.0, 270.0, 90.0, 270.0]
const RIBBON_ORIGINS: Array[Vector2] = [Vector2(BLOCK_MAX.x, 0.0), Vector2(BLOCK_MAX.x, 0.0), Vector2(BLOCK_MIN.x, 0.0), Vector2(BLOCK_MIN.x, 0.0)]
const RIBBON_REACH := BLOCK_MAX.y
## The grid that the masts, beams and panels line up on, in metres.
const GRID := 0.02
## How high the rail is that each row of masts stands on.
const RAIL := 0.04
## The seed that places the antennae, beams and panels.
const SEED := 20261221
## The square hole in the small block's front: its half width, and how deep it goes.
const HOLE_HALF := 0.25
const HOLE_DEPTH := 0.65
## How dark the walls of the slot and the hole are, and their back walls, which get the least light.
const CUT_SHADE := 0.7
const CUT_BACK_SHADE := 0.5

static var _hull: ArrayMesh = null
static var _glass: ArrayMesh = null
static var _far_hull: ArrayMesh = null
static var _far_glass: ArrayMesh = null
## Each row of the clusters, as _add_row() builds it, for the far model: [start, along, out, length, feet, heights].
static var _rows: Array = []


## The parts of a ship of a size: [mesh, transform, is_glass], as ShipModel.parts() gives them.
static func parts(size: float) -> Array:
	if _hull == null:
		_build()
	var scaled := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	return [[_hull, scaled, false], [_glass, scaled, true]]


## The parts of the far model of a ship of a size, as parts() gives them.
static func far_parts(size: float) -> Array:
	if _far_hull == null:
		_build_far()
	var scaled := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	return [[_far_hull, scaled, false], [_far_glass, scaled, true]]


static func _build() -> void:
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_rows.clear()
	_add_block(hull)
	_add_small_block(hull)
	_add_domes(glass, rng)
	_add_clusters(hull, rng)
	# Corners that share a face share a vertex too.
	hull.index()
	glass.index()
	_hull = hull.commit()
	_glass = glass.commit()


## The big block, with the slot, the engine bay, and the small block's hole cut out of it. The small block's hole goes through the
## big block too, where the two overlap, so no corner of the big block shows in the hole.
static func _add_block(tool: SurfaceTool) -> void:
	_add_cut(tool, BLOCK_MIN, BLOCK_MAX, [[SLOT_MIN, SLOT_MAX], [STEP_MIN, STEP_MAX], _hole(), [BAY_A_MIN, BAY_A_MAX], [BAY_B_MIN, BAY_B_MAX]])


## The small block, with a square hole in its front, which goes most of the way through it.
static func _add_small_block(tool: SurfaceTool) -> void:
	_add_cut(tool, SMALL_MIN, SMALL_MAX, [_hole()])


## The small block's hole, as [lowest corner, highest corner].
static func _hole() -> Array:
	var middle := (SMALL_MIN + SMALL_MAX) / 2.0
	return [
		Vector3(middle.x - HOLE_HALF, middle.y - HOLE_HALF, SMALL_MIN.z - 0.001),
		Vector3(middle.x + HOLE_HALF, middle.y + HOLE_HALF, SMALL_MIN.z + HOLE_DEPTH),
	]


## A box with other boxes cut out of it: what is left is split into boxes. The faces that look into a cut are a little
## darker, and its back faces, which look forward, darker still. Two solids that meet in a cut give it the same faces,
## so they draw the same.
static func _add_cut(tool: SurfaceTool, low: Vector3, high: Vector3, cuts: Array) -> void:
	var pieces: Array = [[low, high]]
	for cut: Array in cuts:
		var next: Array = []
		for piece: Array in pieces:
			next.append_array(_minus(piece[0], piece[1], cut[0], cut[1]))
		pieces = next
	for piece: Array in pieces:
		var face_side := func(centre: Vector3, normal: Vector3) -> float:
			return _cut_shade(piece[0], piece[1], centre, normal, cuts)
		_span(tool, piece[0], piece[1], face_side)


## The shade of a face of a box, from its middle and the way it faces: darker when it is a wall of one of the cuts,
## that is, when it lies in the plane of the cut's face and covers some of it.
static func _cut_shade(low: Vector3, high: Vector3, centre: Vector3, normal: Vector3, cuts: Array) -> float:
	var axis := 0 if absf(normal.x) > 0.5 else (1 if absf(normal.y) > 0.5 else 2)
	for cut: Array in cuts:
		var cut_low: Vector3 = cut[0]
		var cut_high: Vector3 = cut[1]
		# The face looks into the cut: it lies on the cut's far wall, the one that faces the same way.
		var wall: float = cut_low[axis] if normal[axis] > 0.0 else cut_high[axis]
		if absf(centre[axis] - wall) > 0.001:
			continue
		var covers := true
		for other in 3:
			if other != axis and (minf(high[other], cut_high[other]) - maxf(low[other], cut_low[other]) < 0.002):
				covers = false
		if covers:
			return CUT_BACK_SHADE if normal.z < -0.5 else CUT_SHADE
	return 1.0


## What is left of a box when another box is cut out of it, as up to six boxes, each [lowest corner, highest corner].
static func _minus(low: Vector3, high: Vector3, cut_low: Vector3, cut_high: Vector3) -> Array:
	var a := cut_low.max(low)
	var b := cut_high.min(high)
	if a.x >= b.x or a.y >= b.y or a.z >= b.z:
		return [[low, high]]
	var out: Array = []
	# The slabs beside the cut, along x, then y, then z.
	if low.x < a.x:
		out.append([low, Vector3(a.x, high.y, high.z)])
	if b.x < high.x:
		out.append([Vector3(b.x, low.y, low.z), high])
	if low.y < a.y:
		out.append([Vector3(a.x, low.y, low.z), Vector3(b.x, a.y, high.z)])
	if b.y < high.y:
		out.append([Vector3(a.x, b.y, low.z), Vector3(b.x, high.y, high.z)])
	if low.z < a.z:
		out.append([Vector3(a.x, a.y, low.z), Vector3(b.x, b.y, a.z)])
	if b.z < high.z:
		out.append([Vector3(a.x, a.y, b.z), Vector3(b.x, b.y, high.z)])
	return out


## True when a point is in a box, or on its faces.
static func _in_box(point: Vector3, low: Vector3, high: Vector3) -> bool:
	var edge := Vector3.ONE * 0.001
	return AABB(low - edge, high - low + 2.0 * edge).has_point(point)


## The clusters of antennae: on the top, a long row front to back and a short row across it; on the left side, a long
## row front to back and a short row up and down.
static func _add_clusters(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var top := BLOCK_MAX.y
	var left := BLOCK_MIN.x
	# Each row: where it starts, the way it runs, how long it is, the way its antennae grow, how long the longest is,
	# and how many antennae it has.
	_add_row(tool, rng, Vector3(0.45, top, -0.85), Vector3.BACK, 1.6, Vector3.UP, 1.05, 22)
	_add_row(tool, rng, Vector3(0.75, top, -0.35), Vector3.BACK, 0.7, Vector3.UP, 0.6, 10)
	_add_row(tool, rng, Vector3(-0.15, top, 0.55), Vector3.RIGHT, 0.55, Vector3.UP, 0.5, 6)
	_add_row(tool, rng, Vector3(left, 0.6, -0.5), Vector3.BACK, 1.4, Vector3.LEFT, 0.85, 18)
	_add_row(tool, rng, Vector3(left, 0.2, 0.55), Vector3.UP, 0.5, Vector3.LEFT, 0.45, 5)


## One row of a cluster, like a rooftop of masts. Masts stand straight out of the hull along the row, with lengths
## that differ a lot, and some carry a thin whip that reaches past the rest. Short arms stick out of some masts, across
## the row, and carry tall narrow panels that hang along the mast. A few masts stand in pairs, as a ladder. Level
## beams join masts along the row, and short beams cross them. One or two big flat sheets, ribbed like solar panels,
## lie in the plane of the row, lower than the longest masts. Every part lines up with the axes.
static func _add_row(
		tool: SurfaceTool, rng: RandomNumberGenerator, start: Vector3, along: Vector3, length: float, out: Vector3,
		reach: float, count: int) -> void:
	var across := _across(along, out)
	# The low rail that the masts stand on.
	var rail := RAIL
	_box(tool, start + along * length / 2.0 + out * rail / 2.0, _half_of(along * length / 2.0 + out * rail / 2.0 + across * 0.06))
	var base := start + out * rail
	var feet: Array[Vector3] = []
	var heights: Array[float] = []
	for i in count:
		var foot := base + along * (length * (i + 0.5) / count + rng.randf_range(-0.35, 0.35) * length / count)
		foot += across * _snap(rng.randf_range(-0.06, 0.06))
		foot = start + along * _snap((foot - start).dot(along)) + across * (foot - start).dot(across) + out * rail
		# Many short masts, some middling, and a few long ones.
		var height := reach * (0.12 + 0.68 * pow(rng.randf(), 1.6))
		if rng.randf() < 0.18:
			height = reach * rng.randf_range(0.75, 0.85)
		# On the top, masts near the middle stand taller, on average, than masts near the front and back edges, and
		# nothing near the edges, whips too, reaches as far as the tallest in the middle.
		var cap := reach
		if out == Vector3.UP:
			var middle := 1.0 - pow(clampf(absf(foot.z) / BLOCK_MAX.z, 0.0, 1.0), 2.0)
			cap = reach * lerpf(0.45, 1.0, middle)
			height = minf(height * lerpf(0.45, 1.25, middle), cap)
		height = _snap(height)
		feet.append(foot)
		heights.append(height)
		var thick := lerpf(0.014, 0.034, height / reach)
		_rod(tool, foot, foot + out * height, thick, 0.95)
		# A thin whip on top of some masts, past every panel.
		if rng.randf() < 0.35:
			_rod(tool, foot + out * height, foot + out * minf(height + reach * rng.randf_range(0.1, 0.3), cap), thick * 0.4, 0.95)
		# Arms across the row, each with a tall narrow panel that hangs along the mast.
		if height > reach * 0.3 and rng.randf() < 0.55:
			for arm in rng.randi_range(1, 2):
				var at := foot + out * height * rng.randf_range(0.55, 0.95)
				var side := across * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.07, 0.13)
				_rod(tool, at, at + side, 0.012, 0.85)
				var tall := minf(reach * rng.randf_range(0.12, 0.22), height * 0.5)
				var panel := at + side + out * rng.randf_range(-0.3, 0.1) * tall
				_box(tool, panel, _half_of(out * tall / 2.0 + along * 0.025 + across * 0.016), Basis.IDENTITY, rng.randf_range(0.75, 0.95))
	_rows.append([start, along, out, length, feet, heights])
	# Ladders: a second rail beside some masts, with rungs between.
	for i in count:
		if heights[i] < reach * 0.35 or rng.randf() > 0.25:
			continue
		var gap := along * 0.07
		var top := heights[i] * rng.randf_range(0.5, 0.85)
		_rod(tool, feet[i] + gap, feet[i] + gap + out * top, 0.01, 0.85)
		var rung := 0.05
		while rung < top:
			_rod(tool, feet[i] + out * rung, feet[i] + gap + out * rung, 0.006, 0.8)
			rung += 0.045
	# Beams across the row, at the top of some masts and partway up others, so beams cross at right angles.
	for i in count:
		if heights[i] < reach * 0.25 or rng.randf() > 0.5:
			continue
		for k in rng.randi_range(1, 2):
			var at := feet[i] + out * _snap(heights[i] * rng.randf_range(0.4, 1.0))
			var half := across * _snap(rng.randf_range(0.06, 0.14))
			_rod(tool, at - half, at + half, 0.01, 0.85)
	# Level beams along the row, between masts that reach them.
	for i in maxi(count / 3, 1):
		var first := rng.randi_range(0, count - 3)
		var last := mini(first + rng.randi_range(2, 5), count - 1)
		var level := _snap(minf(heights[first], heights[last]) * rng.randf_range(0.3, 0.9))
		var side := across * (feet[first] - base).dot(across)
		_rod(tool, base + side + along * (feet[first] - base).dot(along) + out * level, base + side + along * (feet[last] - base).dot(along) + out * level, 0.012, 0.85)
	# Big flat sheets, ribbed, lower than the longest masts.
	for i in 1 + count / 9:
		var first := rng.randi_range(0, count - 3)
		var last := mini(first + rng.randi_range(3, 6), count - 1)
		var wide := (feet[last] - feet[first]).length() / 2.0 + rng.randf_range(0.05, 0.12)
		var tall := reach * rng.randf_range(0.25, 0.4)
		var middle := (feet[first] + feet[last]) / 2.0 + out * _snap(reach * rng.randf_range(0.25, 0.4)) + across * _snap(rng.randf_range(-0.15, 0.15))
		var sheet := Basis(along, out, across)
		_box(tool, middle, Vector3(wide, tall / 2.0, 0.006), Basis(sheet.x, sheet.y, sheet.z), rng.randf_range(0.3, 0.45))
		# Ribs across the sheet, as on a solar panel.
		var ribs := int(wide / 0.07)
		for r in ribs + 1:
			var x := -wide + 2.0 * wide * r / maxf(ribs, 1)
			var foot := middle + sheet.x * x - sheet.y * tall / 2.0 + sheet.z * 0.008
			_rod(tool, foot, foot + sheet.y * tall, 0.006, 0.8)
		_rod(tool, middle - sheet.x * wide + sheet.z * 0.008, middle + sheet.x * wide + sheet.z * 0.008, 0.008, 0.8)


## A length snapped to the grid that every part lines up on.
static func _snap(length: float) -> float:
	return snappedf(length, GRID)


## The far model's slabs: each stands for this much of a row of masts, in metres.
const FAR_SLAB := 0.5
## A slab is as tall as this share of the masts that it stands for. The tallest masts are too thin to show far away.
const FAR_TALL := 0.5
## Half a slab's thickness across its row: about as wide as the feet of the masts are spread.
const FAR_HALF_ACROSS := 0.06
## The shade of a slab. Far away, a row of masts is part masts and part the dark between them, so a slab is darker
## than a mast.
const FAR_SHADE := 0.7
## How far behind the bay's floor the far model's glow is, in metres: clear of the floor, so that the two do not
## flicker.
const FAR_GLOW_LIFT := 0.02


## The far model: the blocks with their cuts and the slabs, as one surface, and the bay's glow. The slabs come from
## the rows of the full model, so the full model is built first.
static func _build_far() -> void:
	if _hull == null:
		_build()
	var bay: Array = [[BAY_A_MIN, BAY_A_MAX], [BAY_B_MIN, BAY_B_MAX]]
	var solids: Array = [
		[BLOCK_MIN, BLOCK_MAX, 1.0, [[SLOT_MIN, SLOT_MAX], [STEP_MIN, STEP_MAX], _hole()] + bay],
		[SMALL_MIN, SMALL_MAX, 1.0, [_hole()]],
	]
	for row: Array in _rows:
		solids.append_array(_far_slabs(row))
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_surface(hull, solids)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_bay_glow(glass)
	hull.index()
	glass.index()
	_far_hull = hull.commit()
	_far_glass = glass.commit()


## The slabs of the far model for one row of masts, as solids for _add_surface(). Each slab stands on the hull, under
## a stretch of the row, and is as tall as most of the masts there.
static func _far_slabs(row: Array) -> Array:
	var start: Vector3 = row[0]
	var along: Vector3 = row[1]
	var out: Vector3 = row[2]
	var length: float = row[3]
	var feet: Array[Vector3] = row[4]
	var heights: Array[float] = row[5]
	var across := _across(along, out)
	var count := maxi(roundi(length / FAR_SLAB), 1)
	var slabs: Array = []
	for i in count:
		var from := length * i / count
		var to := length * (i + 1) / count
		var tall: Array[float] = []
		for k in feet.size():
			var at := (feet[k] - start).dot(along)
			if at >= from and (at < to or i == count - 1):
				tall.append(heights[k])
		if tall.is_empty():
			continue
		tall.sort()
		var height := RAIL + tall[mini(int(tall.size() * FAR_TALL), tall.size() - 1)]
		var a := start + along * from - across * FAR_HALF_ACROSS
		var b := start + along * to + out * height + across * FAR_HALF_ACROSS
		slabs.append([a.min(b), a.max(b), FAR_SHADE, []])
	return slabs


## The surface of solids: each is [lowest corner, highest corner, shade, cuts], a box less the boxes cut out of it.
## A grid splits space at every face of the boxes, and each cell of the grid is solid or empty. Each side of a solid
## cell that meets an empty one is part of the surface. A side that looks into a cut has the cut's shade, as in
## _add_cut(), and other sides the shade of their solid. Sides in one plane that face the same way, with the same
## shade, join into as few rectangles as they can. So, unlike _add_cut(), it leaves out the faces where boxes touch.
static func _add_surface(tool: SurfaceTool, solids: Array) -> void:
	var grid := Grid.new(solids)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sign_of: int in [-1, 1]:
			var normal := Vector3.ZERO
			normal[axis] = sign_of
			for plane in grid.cells[axis] + 1:
				# The shade of each side in this plane that faces this way, or 0 where there is none.
				var shades := PackedFloat32Array()
				shades.resize(grid.cells[u] * grid.cells[v])
				for b in grid.cells[v]:
					for a in grid.cells[u]:
						var inside := Vector3i.ZERO
						inside[axis] = plane - 1 if sign_of > 0 else plane
						inside[u] = a
						inside[v] = b
						var beside := inside
						beside[axis] += sign_of
						var solid := grid.owner_at(inside)
						if solid < 0 or grid.owner_at(beside) >= 0:
							continue
						var shade: float = solids[solid][2]
						if grid.cut_at(beside):
							shade = CUT_BACK_SHADE if normal.z < -0.5 else CUT_SHADE
						shades[a + grid.cells[u] * b] = shade
				for found: Array in _rectangles(shades, grid.cells[u], grid.cells[v]):
					var rectangle: Rect2i = found[0]
					var shade: float = found[1]
					var corners: Array[Vector3] = []
					for corner: Vector2i in [rectangle.position, Vector2i(rectangle.end.x, rectangle.position.y), rectangle.end,
							Vector2i(rectangle.position.x, rectangle.end.y)]:
						var point := Vector3.ZERO
						point[axis] = grid.lines[axis][plane]
						point[u] = grid.lines[u][corner.x]
						point[v] = grid.lines[v][corner.y]
						corners.append(point)
					tool.set_color(Color(shade, shade, shade))
					_triangle(tool, corners[0], corners[1], corners[2], normal)
					_triangle(tool, corners[0], corners[2], corners[3], normal)


## The sides of one plane, joined into rectangles: [rectangle of sides, shade] for each. shades holds a shade for each
## side, a row at a time, or 0 where there is none. A rectangle grows along a row as far as the same shade goes, then
## row by row while the next row has that shade all along it.
static func _rectangles(shades: PackedFloat32Array, width: int, height: int) -> Array:
	var found: Array = []
	for b in height:
		for a in width:
			var shade := shades[a + width * b]
			if shade <= 0.0:
				continue
			var a_end := a + 1
			while a_end < width and shades[a_end + width * b] == shade:
				a_end += 1
			var b_end := b + 1
			var grows := true
			while grows and b_end < height:
				for x in range(a, a_end):
					if shades[x + width * b_end] != shade:
						grows = false
						break
				if grows:
					b_end += 1
			for y in range(b, b_end):
				for x in range(a, a_end):
					shades[x + width * y] = 0.0
			found.append([Rect2i(a, b, a_end - a, b_end - b), shade])
	return found


## The grid that _add_surface() splits space into, at every face of its solids and their cuts.
class Grid:
	## Where space splits on each axis, from the lowest place to the highest.
	var lines: Array = [[], [], []]
	## How many cells there are along each axis.
	var cells := Vector3i.ZERO
	## For each cell, the solid that it is part of, or -1 when it is empty.
	var _owners := PackedInt32Array()
	## For each cell, 1 when it is in a cut.
	var _cuts := PackedByteArray()

	func _init(solids: Array) -> void:
		for solid: Array in solids:
			_split_at(solid[0], solid[1])
			for cut: Array in solid[3]:
				_split_at((cut[0] as Vector3).max(solid[0]), (cut[1] as Vector3).min(solid[1]))
		for axis in 3:
			var sorted: Array = lines[axis]
			sorted.sort()
			var kept: Array[float] = []
			# Places closer than a tenth of a millimetre are one place.
			for place: float in sorted:
				if kept.is_empty() or place - kept[-1] > 0.0001:
					kept.append(place)
			lines[axis] = kept
			cells[axis] = kept.size() - 1
		_owners.resize(cells.x * cells.y * cells.z)
		_owners.fill(-1)
		_cuts.resize(_owners.size())
		for s in solids.size():
			var solid: Array = solids[s]
			var cut_ranges: Array[AABB] = []
			for cut: Array in solid[3]:
				var range_of := _range_of((cut[0] as Vector3).max(solid[0]), (cut[1] as Vector3).min(solid[1]))
				cut_ranges.append(range_of)
				for at in _cells_in(range_of):
					_cuts[_index(at)] = 1
			for at in _cells_in(_range_of(solid[0], solid[1])):
				var middle := Vector3(at) + Vector3.ONE * 0.5
				if _owners[_index(at)] < 0 and not cut_ranges.any(func(cut: AABB) -> bool: return cut.has_point(middle)):
					_owners[_index(at)] = s

	## The solid that a cell is part of, or -1 for an empty cell or a place outside the grid.
	func owner_at(at: Vector3i) -> int:
		return _owners[_index(at)] if _has(at) else -1

	## True when a cell is in a cut.
	func cut_at(at: Vector3i) -> bool:
		return _has(at) and _cuts[_index(at)] == 1

	func _has(at: Vector3i) -> bool:
		return at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x < cells.x and at.y < cells.y and at.z < cells.z

	func _index(at: Vector3i) -> int:
		return at.x + cells.x * (at.y + cells.y * at.z)

	func _split_at(low: Vector3, high: Vector3) -> void:
		for axis in 3:
			lines[axis].append(low[axis])
			lines[axis].append(high[axis])

	## The cells that a box fills, as a box of cell numbers.
	func _range_of(low: Vector3, high: Vector3) -> AABB:
		var first := Vector3.ZERO
		var last := Vector3.ZERO
		for axis in 3:
			first[axis] = lines[axis].bsearch(low[axis] - 0.00005)
			last[axis] = lines[axis].bsearch(high[axis] - 0.00005)
		return AABB(first, last - first)

	func _cells_in(range_of: AABB) -> Array[Vector3i]:
		var found: Array[Vector3i] = []
		for k in range(int(range_of.position.z), int(range_of.end.z)):
			for j in range(int(range_of.position.y), int(range_of.end.y)):
				for i in range(int(range_of.position.x), int(range_of.end.x)):
					found.append(Vector3i(i, j, k))
		return found


## The far model's engines: a flat glow just behind the bay's floor, over the whole bay. The bay's two boxes overlap,
## and the glow adds up where it overlaps itself, so the glow is the first box and the parts of the second outside it.
static func _add_bay_glow(glass: SurfaceTool) -> void:
	var z := BLOCK_MAX.z - BAY_DEPTH + FAR_GLOW_LIFT
	for piece: Array in [[BAY_A_MIN, BAY_A_MAX]] + _minus(BAY_B_MIN, BAY_B_MAX, BAY_A_MIN, BAY_A_MAX):
		var low: Vector3 = piece[0]
		var high: Vector3 = piece[1]
		var a := Vector3(low.x, low.y, z)
		var b := Vector3(high.x, low.y, z)
		var c := Vector3(high.x, high.y, z)
		var d := Vector3(low.x, high.y, z)
		_triangle(glass, a, b, c, Vector3.BACK)
		_triangle(glass, a, c, d, Vector3.BACK)


## The engines: half spheres on the engine bay's floor, from the largest that fit down to small ones in the gaps,
## so that they nearly fill it. Each tries many places, and takes the first that is in the bay and clear of the others.
static func _add_domes(glass: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var placed: Array[Vector3] = []
	var floor_z := BLOCK_MAX.z - BAY_DEPTH
	for i in 300:
		var radius := lerpf(DOME_LARGEST, DOME_SMALLEST, pow(float(i) / 299.0, 0.5)) * rng.randf_range(0.8, 1.0)
		for attempt in 40:
			var at := Vector2(rng.randf_range(BAY_A_MIN.x, BAY_B_MAX.x), rng.randf_range(BAY_B_MIN.y, BAY_A_MAX.y))
			if not _in_bay(at, radius + DOME_GAP):
				continue
			var clear := true
			for other in placed:
				if at.distance_to(Vector2(other.x, other.y)) < radius + other.z + DOME_GAP:
					clear = false
					break
			if clear:
				placed.append(Vector3(at.x, at.y, radius))
				_dome(glass, Vector3(at.x, at.y, floor_z), radius)
				break


## True when a circle on the bay's floor is all in the bay: in one of its two boxes, or across where they overlap.
static func _in_bay(at: Vector2, radius: float) -> bool:
	for k in 16:
		var p := at + Vector2.from_angle(TAU * k / 16.0) * radius
		var in_a := p.x > BAY_A_MIN.x and p.x < BAY_A_MAX.x and p.y > BAY_A_MIN.y and p.y < BAY_A_MAX.y
		var in_b := p.x > BAY_B_MIN.x and p.x < BAY_B_MAX.x and p.y > BAY_B_MIN.y and p.y < BAY_B_MAX.y
		if not (in_a or in_b):
			return false
	return true


## A half sphere that sits on a floor that faces back, and bulges out back.
static func _dome(tool: SurfaceTool, base: Vector3, radius: float) -> void:
	# Small half spheres need fewer faces to look round.
	var rings := 4 if radius > 0.12 else 3
	var sides := 12 if radius > 0.12 else 8
	for r in rings:
		var a0 := PI / 2.0 * r / rings
		var a1 := PI / 2.0 * (r + 1) / rings
		for k in sides:
			var t0 := TAU * k / sides
			var t1 := TAU * (k + 1) / sides
			var p00 := _on_dome(a0, t0)
			var p01 := _on_dome(a0, t1)
			var p10 := _on_dome(a1, t0)
			var p11 := _on_dome(a1, t1)
			var middle := (p00 + p01 + p10 + p11).normalized()
			_triangle(tool, base + p00 * radius, base + p01 * radius, base + p11 * radius, middle)
			if r < rings - 1:
				_triangle(tool, base + p00 * radius, base + p11 * radius, base + p10 * radius, middle)


## A point on a half sphere of radius 1 that bulges toward +z: up from the rim by an angle, and round by another.
static func _on_dome(up: float, around: float) -> Vector3:
	return Vector3(cos(up) * cos(around), cos(up) * sin(around), sin(up))


## The way across a row: square to the way it runs and the way its antennae grow.
static func _across(along: Vector3, out: Vector3) -> Vector3:
	return along.cross(out).normalized()


## The half sizes of a box that lines up with the axes, from a sum of its half extents along each axis.
static func _half_of(extent: Vector3) -> Vector3:
	return extent.abs()


## A thin square rod from one point to another.
static func _rod(tool: SurfaceTool, from: Vector3, to: Vector3, thickness: float, shade := 1.0) -> void:
	var along := to - from
	var up := along.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up)).orthonormalized()
	_box(tool, (from + to) / 2.0, Vector3(thickness / 2.0, along.length() / 2.0, thickness / 2.0), basis, shade)


## A box from its lowest corner to its highest.
static func _span(tool: SurfaceTool, low: Vector3, high: Vector3, face_shade := Callable()) -> void:
	_box(tool, (low + high) / 2.0, (high - low) / 2.0, Basis.IDENTITY, 1.0, face_shade)


## A box with its middle, its half-sizes, its turn, and its shade. Each face is flat, so the edges stay sharp. When
## face_shade is given, it gives each face's shade too, from the face's middle and the way that it faces.
static func _box(
		tool: SurfaceTool, centre: Vector3, half: Vector3, basis := Basis.IDENTITY, shade := 1.0,
		face_shade := Callable()) -> void:
	for axis in 3:
		for sign_of: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign_of
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			var middle := normal * half[axis]
			var out := basis * normal
			var face_middle := centre + basis * middle
			var grey: float = shade * (face_shade.call(face_middle, out) if face_shade.is_valid() else 1.0)
			tool.set_color(Color(grey, grey, grey))
			var points: Array[Vector3] = []
			for corner: Vector3 in [middle - u - v, middle + u - v, middle + u + v, middle - u + v]:
				points.append(centre + basis * corner)
			_triangle(tool, points[0], points[1], points[2], out)
			_triangle(tool, points[0], points[2], points[3], out)


## Adds a triangle that faces out: Godot draws only the front of a triangle, which is the side it winds clockwise.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	for point: Vector3 in [a, b, c]:
		tool.set_normal(out.normalized())
		tool.add_vertex(point)
