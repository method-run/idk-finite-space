class_name ShipModel
## The tri-hump ship: three humps around the ship's long axis, one up and two down to the sides, on a round core,
## so that seen from the front it is a round three-petal flower. The humps meet in a point at the nose, and each has
## a small cockpit bulge on its front.
##
## The hull stays fat to the back, then narrows to a tail point. A big ball is cut out of its back: the hollow. The
## humps reach out past the hollow's edge, so each one carries on as a horn that curls back around it, and tapers to
## a point. Between the humps, the hull is thinner, so the hollow cuts it away. The engines sit in the hollow's face,
## which looks back: one behind each hump, and one in the middle.
##
## The hollow is cut with Godot's CSG, which works only in a running scene. So tools/ship_model_bake.gd cuts it once
## and saves the hull in HULL_FILE, and the game loads that. Run the tool again after a change to the hull's shape.
##
## All sizes are for a ship of size 1, in metres. Forward is -z, as for every ship.

const HULL_FILE := "res://models/tri_hump_hull.res"
## The nose's point and the tail's point, along z.
const NOSE_Z := -1.9
const TAIL_Z := 1.6
## How far the humps reach from the axis, at their highest.
const HUMP_REACH := 1.2
## The hull's side profile, as reach = HUMP_REACH * sin(PI * t^PEAK_LATE)^FULLNESS, with t from 0 at the nose to 1 at
## the tail. A bigger PEAK_LATE puts the highest point further back, and a smaller FULLNESS keeps it fat for longer.
const PEAK_LATE := 1.7
const FULLNESS := 0.45
## How deep the valleys between the humps are, as a share of the humps' reach. Deep enough valleys make a big round
## core.
const VALLEY := 0.55
## How sharp the humps are: a bigger number makes narrower humps.
const SHARPNESS := 1.0
## The hollow: a ball just behind the middle of the back.
const HOLLOW_CENTRE := Vector3(0.0, 0.0, 0.95)
const HOLLOW_RADIUS := 0.9
## The engine behind each hump, and the one in the middle. Each sits in the hollow's face, with a share of it out.
const ENGINE_RADIUS := 0.29
const MIDDLE_ENGINE_RADIUS := 0.22
## The way from the hollow's middle to each hump's engine: out toward the hump, and forward.
const ENGINE_OUT := 0.75
const ENGINE_SINK := 0.08
## The cockpit bulge: where it is along the hull (0 at the nose, 1 at the tail), and its half-sizes across, out from
## the hump, and along it.
const COCKPIT_AT := 0.3
const COCKPIT_SIZE := Vector3(0.24, 0.15, 0.46)
## The ways of the humps from the axis, as angles in degrees around z: up, and down to each side.
const HUMP_ANGLES := [90.0, 210.0, 330.0]

const LENGTH_STEPS := 64
const ROUND_STEPS := 120

static var _hull: Mesh = null


## The parts of a ship of a size: [mesh, transform, is_glass]. Glass parts are the cockpits.
static func parts(size: float) -> Array:
	var out: Array = []
	out.append([hull(), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO), false])
	var engine := SphereMesh.new()
	engine.radius = ENGINE_RADIUS * size
	engine.height = 2.0 * ENGINE_RADIUS * size
	var middle := SphereMesh.new()
	middle.radius = MIDDLE_ENGINE_RADIUS * size
	middle.height = 2.0 * MIDDLE_ENGINE_RADIUS * size
	out.append([middle, Transform3D(Basis.IDENTITY, middle_engine_centre() * size), false])
	var cockpit := SphereMesh.new()
	cockpit.radius = 1.0
	cockpit.height = 2.0
	for degrees: float in HUMP_ANGLES:
		var way := hump_way(degrees)
		out.append([engine, Transform3D(Basis.IDENTITY, engine_centre(way) * size), false])
		out.append([cockpit, cockpit_transform(way, size), true])
	return out


## The hull with its hollow, from HULL_FILE, or without the hollow when the file is not there yet.
static func hull() -> Mesh:
	if _hull == null:
		_hull = load(HULL_FILE) if ResourceLoader.exists(HULL_FILE) else solid_hull()
	return _hull


## The way of a hump from the axis: a unit vector across z.
static func hump_way(degrees: float) -> Vector3:
	return Vector3(cos(deg_to_rad(degrees)), sin(deg_to_rad(degrees)), 0.0)


## How far the hull reaches from the axis along its length, at the top of a hump: t is 0 at the nose and 1 at the
## tail.
static func reach(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return HUMP_REACH * pow(sin(PI * pow(t, PEAK_LATE)), FULLNESS)


## Where the hull is along z, for t from 0 at the nose to 1 at the tail.
static func z_at(t: float) -> float:
	return lerpf(NOSE_Z, TAIL_Z, t)


## How far the hull reaches at an angle around z, as a share of a hump's top: round petals on a round core.
static func petal(angle: float) -> float:
	var nearest := 0.5 * (1.0 + cos(3.0 * (angle - deg_to_rad(90.0))))
	return VALLEY + (1.0 - VALLEY) * pow(nearest, SHARPNESS)


## The middle of the engine behind a hump: in the hollow's face, a little into the hollow.
static func engine_centre(way: Vector3) -> Vector3:
	var out := (way * ENGINE_OUT + Vector3(0.0, 0.0, -sqrt(1.0 - ENGINE_OUT * ENGINE_OUT))).normalized()
	return HOLLOW_CENTRE + out * (HOLLOW_RADIUS - ENGINE_SINK)


## The middle of the middle engine: on the axis, at the front of the hollow.
static func middle_engine_centre() -> Vector3:
	return HOLLOW_CENTRE + Vector3(0.0, 0.0, -(HOLLOW_RADIUS - ENGINE_SINK))


## Where the cockpit bulge is, turned to lie along the hump, and scaled to its size.
static func cockpit_transform(way: Vector3, size: float) -> Transform3D:
	var before := way * reach(COCKPIT_AT - 0.03) + Vector3(0.0, 0.0, z_at(COCKPIT_AT - 0.03))
	var after := way * reach(COCKPIT_AT + 0.03) + Vector3(0.0, 0.0, z_at(COCKPIT_AT + 0.03))
	var along := (after - before).normalized()
	var across := Vector3(-way.y, way.x, 0.0)
	var out := across.cross(along).normalized()
	if out.dot(way) < 0.0:
		out = -out
	var centre := way * reach(COCKPIT_AT) + Vector3(0.0, 0.0, z_at(COCKPIT_AT)) - out * 0.03
	var basis := Basis(across * COCKPIT_SIZE.x, out * COCKPIT_SIZE.y, along * COCKPIT_SIZE.z)
	return Transform3D(basis.scaled(Vector3.ONE * size), centre * size)


## The hull before the hollow is cut: a closed loft of the petal shape along z, from the nose's point to the tail's.
## CSG needs a closed shape, so neighbour triangles share their corners.
static func solid_hull() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in range(1, LENGTH_STEPS):
		var t := float(i) / LENGTH_STEPS
		var ring: Array[Vector3] = []
		for j in ROUND_STEPS:
			var angle := TAU * j / ROUND_STEPS
			var r := reach(t) * petal(angle)
			ring.append(Vector3(cos(angle) * r, sin(angle) * r, z_at(t)))
		rings.append(ring)
	var nose := Vector3(0.0, 0.0, NOSE_Z)
	var tail := Vector3(0.0, 0.0, TAIL_Z)
	for j in ROUND_STEPS:
		var k := (j + 1) % ROUND_STEPS
		_triangle(tool, nose, rings[0][j], rings[0][k], Vector3.FORWARD)
		_triangle(tool, tail, rings[-1][j], rings[-1][k], Vector3.BACK)
		for i in rings.size() - 1:
			var out: Vector3 = rings[i][j] - Vector3(0.0, 0.0, rings[i][j].z)
			_triangle(tool, rings[i][j], rings[i][k], rings[i + 1][k], out)
			_triangle(tool, rings[i][j], rings[i + 1][k], rings[i + 1][j], out)
	tool.index()
	tool.generate_normals()
	return tool.commit()


## Adds a triangle that faces out: Godot draws only the front of a triangle, which is the side it winds clockwise.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
