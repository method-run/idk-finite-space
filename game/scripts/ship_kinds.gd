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
## The kinds, in the order that the start screen goes through them.
const ORDER: Array[String] = [WEDGE, TRI_HUMP, CUBES]
## The kind that a new player has, and every bot.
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
	return wedge_parts(size)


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
