class_name ShipKinds
## The kinds of ship that a player can fly. Each kind has a name, a model, and a ribbon shape. To add a kind, add an
## entry here, its model's parts in parts(), and a way to build its model in Ship._build_shape().
##
## - name: what the start screen calls it.
## - tail: "cubes" for a cube tail, a trail of glowing cubes, in place of the ribbon. See CubeTail. Not given for a ribbon.
## - ribbon_blades: the shape of its afterburner's ribbon. See Ship.ribbon_blades.
## - ribbon_reach: how long each blade of the ribbon is at the ship, for a ship of size 1.
## - ribbon_origins: where each blade starts, away from the spine. Not given when every blade starts at the spine.

const WEDGE := "wedge"
const TRI_HUMP := "tri_hump"
const CUBES := "cubes"
const TETRA := "tetra"
## The kinds that players choose from, in the order that the start screen goes through them. The wedge is not one:
## it stays in the code as a plain placeholder, for tests and for when another kind has a problem.
const ORDER: Array[String] = [TRI_HUMP, CUBES]
## The kind that a new player has.
const PLAYER_DEFAULT := TRI_HUMP
## The kind that every bot flies: a plain four-sided shape, like a four-sided die, so that bots look apart from players.
const BOT := TETRA
## The kind of a ship that nobody chose, such as a ship that a test makes: the wedge.
const DEFAULT := WEDGE

const ALL := {
	WEDGE: {
		"name": "Wedge",
		"ribbon_blades": Ribbons.FLAT,
		"ribbon_reach": Ribbons.WINGSPAN / 2.0,
	},
	TRI_HUMP: {
		"name": "Tri-hump",
		# One blade along each hump.
		"ribbon_blades": ShipModel.HUMP_ANGLES,
		"ribbon_reach": ShipModel.HUMP_REACH,
	},
	TETRA: {
		"name": "Tetra",
		# One blade to each corner of the back face.
		"ribbon_blades": [90.0, 210.0, 330.0],
		"ribbon_reach": TETRA_EDGE / sqrt(3.0),
	},
	CUBES: {
		"name": "Cubes",
		# Its ribbon would be two upright bands, one along each side of the big block. The cube tail takes its place.
		"ribbon_blades": CubesModel.RIBBON_BLADES,
		"ribbon_origins": CubesModel.RIBBON_ORIGINS,
		"ribbon_reach": CubesModel.RIBBON_REACH,
		# A trail of glowing cubes in place of the ribbon.
		"tail": CubeTail.KIND,
	},
}


static func name_of(kind: String) -> String:
	return ALL.get(kind, ALL[DEFAULT])["name"]


## The kind before or after another, in ORDER, going round.
static func step(kind: String, direction: int) -> String:
	return ORDER[posmod(ORDER.find(kind) + direction, ORDER.size())]


## The parts of a kind's model, for a ship of a size: each [mesh, transform, is_glass]. The ship builds its model from
## them, and so does the picture of the ship on the start screen.
static func parts(kind: String, size := 1.0) -> Array:
	match kind:
		TRI_HUMP:
			return ShipModel.parts(size)
		CUBES:
			return CubesModel.parts(size)
		TETRA:
			return tetra_parts(size)
	return wedge_parts(size)


## The parts of a kind's far model, as parts() gives them. The copies of a ship that are far from the camera show
## the far model in place of the model, as it costs less to draw. Empty when the kind has no far model: the wedge and
## the tetra cost little as they are. See Images.
static func far_parts(kind: String, size := 1.0) -> Array:
	match kind:
		TRI_HUMP:
			return ShipModel.far_parts(size)
		CUBES:
			return CubesModel.far_parts(size)
	return []


## The length of each edge of the bots' four-sided shape, at size 1.
const TETRA_EDGE := 2.6


## The bots' shape: a regular four-sided shape, with one point forward and a flat triangle at the back. Its middle is
## the ship's centre. Each face is flat.
static func tetra_parts(size: float) -> Array:
	var height := TETRA_EDGE * sqrt(2.0 / 3.0) * size
	var across := TETRA_EDGE / sqrt(3.0) * size
	# Forward is -z. The middle of the shape is a quarter of its height above the back face.
	var tip := Vector3(0.0, 0.0, -height * 0.75)
	var corners: Array[Vector3] = []
	for angle: float in [90.0, 210.0, 330.0]:
		corners.append(Vector3(cos(deg_to_rad(angle)) * across, sin(deg_to_rad(angle)) * across, height * 0.25))
	var faces := [[tip, corners[0], corners[1]], [tip, corners[1], corners[2]], [tip, corners[2], corners[0]], [corners[0], corners[2], corners[1]]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in faces:
		var a: Vector3 = face[0]
		var b: Vector3 = face[1]
		var c: Vector3 = face[2]
		var normal := (b - a).cross(c - a).normalized()
		# Each face looks out, away from the middle: its corners go clockwise, seen from outside.
		if normal.dot(a + b + c) > 0.0:
			var swap := b
			b = c
			c = swap
		else:
			normal = -normal
		# The ships' shader has no lighting, so each face gets its own shade, lighter where it faces up and forward.
		var shade := 0.45 + 0.55 * clampf(normal.dot(Vector3(0.35, 0.8, -0.5).normalized()) * 0.5 + 0.5, 0.0, 1.0)
		for point in [a, c, b]:
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal(normal)
			tool.add_vertex(point)
	return [[tool.commit(), Transform3D.IDENTITY, false]]


## The wedge: a hull with its tip forward, and a flat wing.
static func wedge_parts(size: float) -> Array:
	var hull := PrismMesh.new()
	hull.size = Vector3(1.2, 3.0, 0.6) * size
	var wings := BoxMesh.new()
	wings.size = Vector3(3.6, 0.12, 1.0) * size
	return [
		[hull, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), false],
		[wings, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.8 * size)), false],
	]
