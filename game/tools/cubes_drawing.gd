extends SceneTree
## Saves line drawings of the cubes ship as an SVG: the front, the left side, the top, and a view from the front left
## and above. Faces that look away are left out, and nearer faces cover farther ones, so hidden lines do not show.
##
## It also saves the model as an OBJ file next to the SVG, for other 3D programs: the hull, with its shades as vertex
## colours, and the glowing parts, as two objects.
##
## sh scripts/godot.sh --headless --path game -s tools/cubes_drawing.gd -- <file.svg>

const VIEW := 260.0
const SCALE := 55.0


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "cubes.svg"
	var mesh: ArrayMesh = CubesModel.parts(1.0)[0][0]
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var shades: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	# Each face of a box is two triangles, one after the other.
	var quads: Array = []
	for t in range(0, index.size(), 6):
		var corners: Array[Vector3] = []
		for k in 6:
			var p := points[index[t + k]]
			if not corners.any(func(c: Vector3) -> bool: return c.distance_to(p) < 0.0001):
				corners.append(p)
		var normal := (points[index[t + 1]] - points[index[t]]).cross(points[index[t + 2]] - points[index[t]]).normalized()
		quads.append({"corners": corners, "normal": -normal, "shade": shades[index[t]].r})
	var views := [
		["Front", Basis.IDENTITY],
		["Left side", Basis(Vector3.UP, PI / 2.0)],
		["Top", Basis(Vector3.RIGHT, PI / 2.0)],
		["Front left, above", Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.45)],
	]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">\n' % [VIEW * 2, VIEW * 2, VIEW * 2, VIEW * 2]
	svg += '<rect width="100%" height="100%" fill="#0b0b10"/>\n'
	for v in views.size():
		var origin := Vector2((v % 2) * VIEW + VIEW / 2.0, (v / 2) * VIEW + VIEW / 2.0 + 10.0)
		svg += '<text x="%d" y="%d" fill="#9aa" font-family="sans-serif" font-size="13">%s</text>\n' % [(v % 2) * VIEW + 10, (v / 2) * VIEW + 18, views[v][0]]
		svg += _view(quads, views[v][1], origin)
	svg += "</svg>\n"
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(svg)
	print("saved ", out)
	var obj_path := out.get_basename() + ".obj"
	FileAccess.open(obj_path, FileAccess.WRITE).store_string(_obj(CubesModel.parts(1.0)))
	print("saved ", obj_path)
	quit()


## One view: the camera looks along -z of the turned ship. Faces are drawn far to near.
func _view(quads: Array, turn: Basis, origin: Vector2) -> String:
	var turned: Array = []
	var inverse := turn.inverse()
	for quad: Dictionary in quads:
		var normal: Vector3 = inverse * quad["normal"]
		if normal.z > -0.001:
			continue
		var flat := PackedVector2Array()
		var depth := 0.0
		for c: Vector3 in quad["corners"]:
			var p := inverse * c
			# The camera looks at the ship from in front, so the ship's left is on the right.
			flat.append(origin + Vector2(-p.x, -p.y) * SCALE)
			depth += p.z
		turned.append({"flat": _ordered(flat), "depth": depth / quad["corners"].size(), "shade": quad["shade"]})
	turned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["depth"] > b["depth"])
	var out := ""
	for quad: Dictionary in turned:
		var parts: Array[String] = []
		for p: Vector2 in quad["flat"]:
			parts.append("%.1f,%.1f" % [p.x, p.y])
		var grey := int(lerpf(30.0, 70.0, quad["shade"]))
		out += '<polygon points="%s" fill="rgb(%d,%d,%d)" stroke="#f2f2f2" stroke-width="0.8" stroke-linejoin="round"/>\n' % [" ".join(parts), grey, grey, grey + 6]
	return out


## The corners of a face in order round its middle.
func _ordered(flat: PackedVector2Array) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for p in flat:
		middle += p
	middle /= flat.size()
	var list := Array(flat)
	list.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - middle).angle() < (b - middle).angle())
	return PackedVector2Array(list)


## The model's parts as an OBJ file, one object for each part. Each vertex has its shade as a colour after its place.
func _obj(parts: Array) -> String:
	var out := "# The cubes ship, at size 1, in metres. Forward is -z.\n"
	var base := 1
	var names := ["hull", "glow"]
	for p in parts.size():
		var mesh: ArrayMesh = parts[p][0]
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null:
			colours = arrays[Mesh.ARRAY_COLOR]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		out += "o %s\n" % names[p]
		for i in points.size():
			var c := colours[i] if i < colours.size() else Color.WHITE
			out += "v %.4f %.4f %.4f %.3f %.3f %.3f\n" % [points[i].x, points[i].y, points[i].z, c.r, c.g, c.b]
		for n in normals:
			out += "vn %.4f %.4f %.4f\n" % [n.x, n.y, n.z]
		# Godot winds the front of a triangle clockwise, and OBJ counterclockwise.
		for t in range(0, index.size(), 3):
			var a := index[t] + base
			var b := index[t + 2] + base
			var c := index[t + 1] + base
			out += "f %d//%d %d//%d %d//%d\n" % [a, a, b, b, c, c]
		base += points.size()
	return out
