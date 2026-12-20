class_name ShipModel
## The tri-hump ship: three humps around the ship's long axis, one up and two down to the sides, so that seen from
## the front it is a round three-petal flower. The humps meet in a point at the nose. Each hump has a small cockpit
## bulge on its front, an engine sphere behind it, and a tail fin that carries on its curve, wraps around its engine,
## and tapers to a point. A smaller engine sits in the middle of the back.
##
## All sizes are for a ship of size 1, in metres. Forward is -z, as for every ship.

## The nose's point, and the back of the humps, along z.
const NOSE_Z := -1.9
const BACK_Z := 0.75
## How far the humps reach from the axis, at their highest.
const HUMP_REACH := 1.25
## How deep the valleys between the humps are, as a share of the humps' reach.
const VALLEY := 0.42
## How sharp the humps are: a bigger number makes narrower humps.
const SHARPNESS := 1.6
## The engine behind each hump, and the one in the middle.
const ENGINE_RADIUS := 0.27
const MIDDLE_ENGINE_RADIUS := 0.24
## The cockpit bulge: where it is along the hump (0 at the nose, 1 at the back), and its half-sizes across, out from
## the hump, and along it.
const COCKPIT_AT := 0.36
const COCKPIT_SIZE := Vector3(0.17, 0.11, 0.34)
## The tail fin: how thick it is, how wide at its root, and how far around its engine it wraps, in degrees from
## where it leaves the hump.
const FIN_THICKNESS := 0.07
const FIN_ROOT_WIDTH := 0.34
const FIN_END_ANGLE := 105.0
## How far past the engine the fin's point reaches.
const FIN_REACH := 0.42
## The ways of the humps from the axis, as angles in degrees around z: up, and down to each side.
const HUMP_ANGLES := [90.0, 210.0, 330.0]

const LENGTH_STEPS := 32
const ROUND_STEPS := 96


## The parts of a ship of a size: [mesh, transform, is_glass]. Glass parts are the cockpits.
static func parts(size: float) -> Array:
	var out: Array = []
	out.append([_body(size), Transform3D.IDENTITY, false])
	var engine := SphereMesh.new()
	engine.radius = ENGINE_RADIUS * size
	engine.height = 2.0 * ENGINE_RADIUS * size
	var middle := SphereMesh.new()
	middle.radius = MIDDLE_ENGINE_RADIUS * size
	middle.height = 2.0 * MIDDLE_ENGINE_RADIUS * size
	out.append([middle, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BACK_Z + 0.12) * size), false])
	var cockpit := SphereMesh.new()
	cockpit.radius = 1.0
	cockpit.height = 2.0
	for degrees: float in HUMP_ANGLES:
		var way := hump_way(degrees)
		out.append([engine, Transform3D(Basis.IDENTITY, engine_centre(way) * size), false])
		out.append([_fin(way, size), Transform3D.IDENTITY, false])
		out.append([cockpit, cockpit_transform(way, size), true])
	return out


## The way of a hump from the axis: a unit vector across z.
static func hump_way(degrees: float) -> Vector3:
	return Vector3(cos(deg_to_rad(degrees)), sin(deg_to_rad(degrees)), 0.0)


## How far the hull reaches from the axis along its length, at the top of a hump: t is 0 at the nose and 1 at the
## back. It rises from the point, and rounds down at the back, where the engines are.
static func reach(t: float) -> float:
	return HUMP_REACH * pow(t, 0.55) * (1.0 - 0.55 * pow(t, 6.0))


## Where the hull is along z, for t from 0 at the nose to 1 at the back.
static func z_at(t: float) -> float:
	return lerpf(NOSE_Z, BACK_Z, t)


## How far the hull reaches at an angle around z, as a share of a hump's top: round petals with valleys between.
static func petal(angle: float) -> float:
	var nearest := 0.5 * (1.0 + cos(3.0 * (angle - deg_to_rad(90.0))))
	return VALLEY + (1.0 - VALLEY) * pow(nearest, SHARPNESS)


## The middle of the engine behind a hump.
static func engine_centre(way: Vector3) -> Vector3:
	return way * reach(1.0) * 0.85 + Vector3(0.0, 0.0, BACK_Z)


## Where the cockpit bulge is, turned to lie along the hump, and scaled to its size.
static func cockpit_transform(way: Vector3, size: float) -> Transform3D:
	var before := way * reach(COCKPIT_AT - 0.05) + Vector3(0.0, 0.0, z_at(COCKPIT_AT - 0.05))
	var after := way * reach(COCKPIT_AT + 0.05) + Vector3(0.0, 0.0, z_at(COCKPIT_AT + 0.05))
	var along := (after - before).normalized()
	var across := Vector3(-way.y, way.x, 0.0)
	var out := across.cross(along).normalized()
	if out.dot(way) < 0.0:
		out = -out
	var centre := way * reach(COCKPIT_AT) + Vector3(0.0, 0.0, z_at(COCKPIT_AT)) - out * 0.03
	var basis := Basis(across * COCKPIT_SIZE.x, out * COCKPIT_SIZE.y, along * COCKPIT_SIZE.z)
	return Transform3D(basis.scaled(Vector3.ONE * size), centre * size)


## The hull: a loft of the petal shape along z, from the nose's point to the back, closed by a cap at the back.
static func _body(size: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in LENGTH_STEPS + 1:
		var t := float(i) / LENGTH_STEPS
		var ring: Array[Vector3] = []
		for j in ROUND_STEPS:
			var angle := TAU * j / ROUND_STEPS
			var r := reach(t) * petal(angle)
			ring.append(Vector3(cos(angle) * r, sin(angle) * r, z_at(t)) * size)
		rings.append(ring)
	for i in LENGTH_STEPS:
		for j in ROUND_STEPS:
			var k := (j + 1) % ROUND_STEPS
			var out: Vector3 = rings[i][j] - Vector3(0.0, 0.0, rings[i][j].z)
			if i == 0:
				out = Vector3(0.0, 0.0, -1.0)
			_quad(tool, rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j], out)
	var back := Vector3(0.0, 0.0, BACK_Z + 0.05) * size
	for j in ROUND_STEPS:
		_triangle(tool, rings[LENGTH_STEPS][j], rings[LENGTH_STEPS][(j + 1) % ROUND_STEPS], back, Vector3.BACK)
	tool.generate_normals()
	return tool.commit()


## The tail fin of a hump: a flat crescent in the plane of the hump's way and z. Its outer edge carries on the hump's
## curve around the engine, and its inner edge keeps off the engine. It narrows to a point.
static func _fin(way: Vector3, size: float) -> ArrayMesh:
	var centre := engine_centre(way)
	# In the fin's plane: u is out along the way, from the engine's middle, and w is back along z.
	var root_t := 0.85
	var root := Vector2(reach(root_t) - reach(1.0) * 0.85, z_at(root_t) - BACK_Z)
	var start := root.angle()
	var outline: Array[Vector2] = []
	var inner: Array[Vector2] = []
	var steps := 28
	for i in steps + 1:
		var s := float(i) / steps
		var angle := lerpf(start, deg_to_rad(FIN_END_ANGLE), s)
		var outer_r := lerpf(root.length(), ENGINE_RADIUS + FIN_REACH, s * s)
		var width := FIN_ROOT_WIDTH * pow(1.0 - s, 0.8)
		var inner_r := maxf(outer_r - width, ENGINE_RADIUS + 0.03)
		outline.append(Vector2.from_angle(angle) * outer_r)
		inner.append(Vector2.from_angle(angle) * minf(inner_r, outer_r))
	inner.reverse()
	outline.append_array(inner.slice(1))
	var across := Vector3(-way.y, way.x, 0.0)
	var to_3d := func(p: Vector2, side: float) -> Vector3:
		return (centre + way * p.x + Vector3(0.0, 0.0, p.y) + across * side * FIN_THICKNESS / 2.0) * size
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat shading: the fin's faces and edges have sharp corners between them.
	tool.set_smooth_group(0xFFFFFFFF)
	var flat := PackedVector2Array(outline)
	var flat_middle := Vector2.ZERO
	for p in flat:
		flat_middle += p / flat.size()
	var caps := Geometry2D.triangulate_polygon(flat)
	for c in range(0, caps.size(), 3):
		var a: Vector2 = flat[caps[c]]
		var b: Vector2 = flat[caps[c + 1]]
		var d: Vector2 = flat[caps[c + 2]]
		_triangle(tool, to_3d.call(a, 1.0), to_3d.call(b, 1.0), to_3d.call(d, 1.0), across)
		_triangle(tool, to_3d.call(a, -1.0), to_3d.call(b, -1.0), to_3d.call(d, -1.0), -across)
	for i in flat.size():
		var a: Vector2 = flat[i]
		var b: Vector2 = flat[(i + 1) % flat.size()]
		var edge := b - a
		var side_out := way * edge.y - Vector3(0.0, 0.0, edge.x)
		if Vector2(edge.y, -edge.x).dot((a + b) / 2.0 - flat_middle) < 0.0:
			side_out = -side_out
		_quad(tool, to_3d.call(a, 1.0), to_3d.call(b, 1.0), to_3d.call(b, -1.0), to_3d.call(a, -1.0), side_out)
	tool.generate_normals()
	return tool.commit()


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_triangle(tool, a, b, c, out)
	_triangle(tool, a, c, d, out)


## Adds a triangle that faces out: Godot draws only the front of a triangle, which is the side it winds clockwise.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
