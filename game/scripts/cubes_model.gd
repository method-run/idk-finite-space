class_name CubesModel
## The cubes ship: a big block with a deep slot cut into its front, and a smaller block that overlaps its lower left
## front corner. A lattice of thin rods and panels stands on the top right of the big block. A spray of antennae and
## solar panels leans out back from its top left back corner. Machine panels cover its right side and its bottom.
## Seen from the front and a little to the side, it is the user's sketch.
##
## The slot goes in from the front, and is open to the left, so the front face is a C. The big block is made of
## four boxes around the slot, so the slot has real inner walls. The walls are darker, so the slot reads as deep. The
## small block has a diamond window on its front. Four square engines stand out of the back face. The window and the
## engines glow in the ship's colour.
##
## The rods, panels and antennae are a little out of line, so they look messy. A fixed seed places them, so every
## cubes ship looks the same, every time.
##
## All boxes go into one mesh, and all glowing parts into a second mesh, so the ship costs two draws. Vertex colours
## shade the body colour: white keeps it, and darker greys darken it. All sizes are for a ship of size 1, in metres.
## Forward is -z, as for every ship.

## The big block, from its lowest corner to its highest.
const BLOCK_MIN := Vector3(-1.1, -0.85, -1.0)
const BLOCK_MAX := Vector3(1.1, 0.85, 1.0)
## The slot in the big block's front. It is open at the front and at the left.
const SLOT_MIN := Vector3(-1.1, -0.32, -1.0)
const SLOT_MAX := Vector3(0.6, 0.28, 0.0)
## The small block, over the big block's lower left front corner.
const SMALL_MIN := Vector3(-1.6, -1.15, -1.3)
const SMALL_MAX := Vector3(-0.65, -0.32, -0.4)
## The engines: square nozzles that stand this far out of the back face, at these places across it.
const ENGINE_HALF := 0.22
const ENGINE_WALL := 0.05
const ENGINE_OUT := 0.16
const ENGINE_PLACES: Array[Vector2] = [Vector2(-0.5, 0.4), Vector2(0.5, 0.4), Vector2(-0.5, -0.4), Vector2(0.5, -0.4)]
## How far behind the ship's middle the engines end.
const ENGINE_BACK := BLOCK_MAX.z + ENGINE_OUT
## The ribbon's blades: out to the big block's four long edges, as an X.
const RIBBON_BLADES: Array[float] = [45.0, 135.0, 225.0, 315.0]
## How long each blade is at the ship: about as far as the big block's long edges are from the middle.
const RIBBON_REACH := 1.4
## The seed that places the rods and panels.
const SEED := 20261221
## How dark the slot's walls are, and its back wall, which gets the least light.
const SLOT_SHADE := 0.5
const SLOT_BACK_SHADE := 0.3
## How dark the insides of the engines and the window's backing are.
const DEEP_SHADE := 0.15

static var _hull: ArrayMesh = null
static var _glass: ArrayMesh = null


## The parts of a ship of a size: [mesh, transform, is_glass], as ShipModel.parts() gives them.
static func parts(size: float) -> Array:
	if _hull == null:
		_build()
	var scaled := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	return [[_hull, scaled, false], [_glass, scaled, true]]


static func _build() -> void:
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_add_block(hull)
	_add_slot_pipes(hull)
	_add_small_block(hull, glass)
	_add_engines(hull, glass)
	_add_lattice(hull, rng)
	_add_antennae(hull, rng)
	_add_machine_panels(hull, rng)
	# Corners that share a face share a vertex too.
	hull.index()
	glass.index()
	_hull = hull.commit()
	_glass = glass.commit()


## The big block: four boxes around the slot. One box is behind the slot, one above, one below, and one to its right.
## The faces that look into the slot are darker.
static func _add_block(tool: SurfaceTool) -> void:
	var slot_side := func(centre: Vector3, normal: Vector3) -> float:
		if not _in_slot(centre):
			return 1.0
		return SLOT_BACK_SHADE if normal.z < -0.5 else SLOT_SHADE
	_span(tool, Vector3(BLOCK_MIN.x, BLOCK_MIN.y, SLOT_MAX.z), BLOCK_MAX, slot_side)
	_span(tool, Vector3(BLOCK_MIN.x, SLOT_MAX.y, BLOCK_MIN.z), Vector3(BLOCK_MAX.x, BLOCK_MAX.y, SLOT_MAX.z), slot_side)
	_span(tool, BLOCK_MIN, Vector3(BLOCK_MAX.x, SLOT_MIN.y, SLOT_MAX.z), slot_side)
	_span(tool, Vector3(SLOT_MAX.x, SLOT_MIN.y, BLOCK_MIN.z), Vector3(BLOCK_MAX.x, SLOT_MAX.y, SLOT_MAX.z), slot_side)


## True when a point is in the slot, or on its walls.
static func _in_slot(point: Vector3) -> bool:
	var edge := Vector3.ONE * 0.001
	return AABB(SLOT_MIN - edge, SLOT_MAX - SLOT_MIN + 2.0 * edge).has_point(point)


## Pipes along the slot's back wall, so that the slot has something in it.
static func _add_slot_pipes(tool: SurfaceTool) -> void:
	# Each pipe is its height, and its half thickness.
	for pipe: Vector2 in [Vector2(0.15, 0.07), Vector2(-0.12, 0.05), Vector2(-0.22, 0.04)]:
		var from := Vector3(SLOT_MIN.x + 0.15, pipe.x, SLOT_MAX.z - pipe.y)
		var to := Vector3(SLOT_MAX.x, pipe.x, SLOT_MAX.z - pipe.y)
		_rod(tool, from, to, 2.0 * pipe.y, 0.55)


## The small block, with a raised square frame on its front. In the frame is a dark backing with a diamond window.
static func _add_small_block(tool: SurfaceTool, glass: SurfaceTool) -> void:
	_span(tool, SMALL_MIN, SMALL_MAX)
	var middle := Vector3((SMALL_MIN.x + SMALL_MAX.x) / 2.0, (SMALL_MIN.y + SMALL_MAX.y) / 2.0, SMALL_MIN.z)
	var frame := 0.26
	var bar := 0.05
	var out := 0.06
	for side in [-1.0, 1.0]:
		_box(tool, middle + Vector3(0.0, side * frame, -out / 2.0), Vector3(frame + bar, bar, out / 2.0))
		_box(tool, middle + Vector3(side * frame, 0.0, -out / 2.0), Vector3(bar, frame - bar, out / 2.0))
	_box(tool, middle + Vector3(0.0, 0.0, -0.005), Vector3(frame - bar, frame - bar, 0.005), Basis.IDENTITY, DEEP_SHADE)
	var diamond := Basis(Vector3.BACK, PI / 4.0)
	_box(glass, middle + Vector3(0.0, 0.0, -0.015), Vector3(0.13, 0.13, 0.005), diamond)


## The engines: square nozzles out of the back face. Each is open at the back, dark inside, and glows at its bottom.
static func _add_engines(tool: SurfaceTool, glass: SurfaceTool) -> void:
	var z := BLOCK_MAX.z + ENGINE_OUT / 2.0
	var inner := ENGINE_HALF - ENGINE_WALL
	for place: Vector2 in ENGINE_PLACES:
		var middle := Vector3(place.x, place.y, z)
		var inside := func(centre: Vector3, _normal: Vector3) -> float:
			return DEEP_SHADE if absf(centre.x - place.x) < inner + 0.001 and absf(centre.y - place.y) < inner + 0.001 else 1.0
		for side in [-1.0, 1.0]:
			var walls := Vector3(ENGINE_HALF, ENGINE_WALL / 2.0, ENGINE_OUT / 2.0)
			_box(tool, middle + Vector3(0.0, side * (inner + ENGINE_WALL / 2.0), 0.0), walls, Basis.IDENTITY, 1.0, inside)
			walls = Vector3(ENGINE_WALL / 2.0, inner, ENGINE_OUT / 2.0)
			_box(tool, middle + Vector3(side * (inner + ENGINE_WALL / 2.0), 0.0, 0.0), walls, Basis.IDENTITY, 1.0, inside)
		var floor_at := Vector3(place.x, place.y, BLOCK_MAX.z + 0.005)
		_box(tool, floor_at, Vector3(inner, inner, 0.005), Basis.IDENTITY, DEEP_SHADE)
		_box(glass, floor_at + Vector3(0.0, 0.0, 0.01), Vector3(inner - 0.03, inner - 0.03, 0.002))


## The lattice on the top right: a low base, upright rods in rough rows that lean a little, bars across the rows at
## a few heights, some loose bars, and small panels.
static func _add_lattice(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var top := BLOCK_MAX.y + 0.06
	_span(tool, Vector3(0.2, BLOCK_MAX.y, -0.9), Vector3(1.0, top, -0.15))
	var rows: Array = []
	for row in 3:
		var z := -0.8 + row * 0.27 + rng.randf_range(-0.04, 0.04)
		var feet: Array[Vector3] = []
		var heads: Array[Vector3] = []
		for i in 4:
			var foot := Vector3(0.32 + i * 0.2 + rng.randf_range(-0.05, 0.05), top, z + rng.randf_range(-0.04, 0.04))
			var lean := Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07))
			var head := foot + lean + Vector3.UP * rng.randf_range(0.45, 1.0)
			feet.append(foot)
			heads.append(head)
			_rod(tool, foot, head, rng.randf_range(0.022, 0.04), 0.9)
		rows.append([feet, heads])
		for level in 3:
			var height := 0.25 + level * 0.22
			for i in 3:
				if rng.randf() < 0.3:
					continue
				var at_a := feet[i].lerp(heads[i], (height + rng.randf_range(-0.05, 0.05)) / (heads[i].y - top))
				var at_b := feet[i + 1].lerp(heads[i + 1], (height + rng.randf_range(-0.05, 0.05)) / (heads[i + 1].y - top))
				if at_a.y < heads[i].y and at_b.y < heads[i + 1].y:
					_rod(tool, at_a, at_b, rng.randf_range(0.018, 0.03), 0.8)
	for i in 5:
		var a: Array = rows[rng.randi_range(0, 2)]
		var b: Array = rows[rng.randi_range(0, 2)]
		var ia := rng.randi_range(0, 3)
		var ib := rng.randi_range(0, 3)
		var at_a: Vector3 = a[0][ia].lerp(a[1][ia], rng.randf_range(0.3, 0.9))
		var at_b: Vector3 = b[0][ib].lerp(b[1][ib], rng.randf_range(0.3, 0.9))
		_rod(tool, at_a, at_b, rng.randf_range(0.018, 0.03), 0.8)
	for i in 5:
		var row: Array = rows[rng.randi_range(0, 2)]
		var rod := rng.randi_range(0, 3)
		var at: Vector3 = row[0][rod].lerp(row[1][rod], rng.randf_range(0.3, 0.8))
		var turn := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
		var half := Vector3(rng.randf_range(0.07, 0.13), rng.randf_range(0.05, 0.1), 0.008)
		_box(tool, at, half, turn, rng.randf_range(0.55, 0.85))


## The spray of antennae from the top left back corner: thin rods that lean out back, up and to the left, nearly
## side by side. Some carry a dark solar panel.
static func _add_antennae(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var corner := Vector3(BLOCK_MIN.x, BLOCK_MAX.y, BLOCK_MAX.z)
	_box(tool, corner + Vector3(0.15, 0.06, -0.3), Vector3(0.15, 0.06, 0.3))
	var way := Vector3(-0.55, 0.5, 0.67).normalized()
	for i in 11:
		var start := corner + Vector3(rng.randf_range(0.02, 0.25), 0.12, -0.55 + i * 0.05 + rng.randf_range(-0.02, 0.02))
		var lean := way.rotated(Vector3.UP, rng.randf_range(-0.1, 0.1)).rotated(Vector3.RIGHT, rng.randf_range(-0.08, 0.08))
		var end := start + lean * rng.randf_range(0.6, 1.25)
		_rod(tool, start, end, rng.randf_range(0.02, 0.035), 0.95)
		if i % 3 == 1:
			var at := start.lerp(end, rng.randf_range(0.4, 0.8))
			var across := lean.cross(Vector3.UP).normalized()
			var flat := Basis(across, lean, across.cross(lean)).orthonormalized()
			var half := Vector3(rng.randf_range(0.14, 0.22), rng.randf_range(0.08, 0.13), 0.006)
			_box(tool, at, half, flat, 0.35)


## Machine panels: low boxes of many sizes and shades on the right side and on the bottom.
static func _add_machine_panels(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var half := Vector3(rng.randf_range(0.015, 0.05), rng.randf_range(0.06, 0.2), rng.randf_range(0.06, 0.22))
		var centre := Vector3(BLOCK_MAX.x + half.x, rng.randf_range(-0.6, 0.6), rng.randf_range(-0.75, 0.75))
		_box(tool, centre, half, Basis.IDENTITY, rng.randf_range(0.6, 0.95))
	for i in 7:
		var half := Vector3(rng.randf_range(0.06, 0.22), rng.randf_range(0.015, 0.05), rng.randf_range(0.06, 0.2))
		var centre := Vector3(rng.randf_range(-0.5, 0.9), BLOCK_MIN.y - half.y, rng.randf_range(-0.2, 0.8))
		_box(tool, centre, half, Basis.IDENTITY, rng.randf_range(0.6, 0.95))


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
