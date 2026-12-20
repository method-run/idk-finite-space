extends SceneTree
## Saves the tri-hump ship (ShipModel) as an OBJ file, for other 3D programs. Each part is its own object: the hull,
## the engines, the fins, and the cockpits. Units are metres, for a ship of size 1. Up is +y, and the nose points
## along -z.
##
## Run from the repository root:
##   sh scripts/godot.sh --headless --path game -s tools/ship_model_obj.gd -- <file.obj>


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() > 0 else "user://ship.obj"
	var lines: PackedStringArray = ["# The tri-hump ship of Finite Space. Metres; up is +y; the nose points along -z."]
	var first_vertex := 1
	var names := {}
	for part: Array in ShipModel.parts(1.0):
		var mesh: Mesh = part[0]
		var place: Transform3D = part[1]
		var kind := "cockpit" if part[2] else ("hull" if names.is_empty() else ("engine" if mesh is SphereMesh else "fin"))
		names[kind] = names.get(kind, 0) + 1
		lines.append("o %s_%d" % [kind, names[kind]])
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if corners.is_empty():
				corners.resize(points.size())
				for i in points.size():
					corners[i] = i
			for p in points:
				var at := place * p
				lines.append("v %.5f %.5f %.5f" % [at.x, at.y, at.z])
			# Godot's front faces wind clockwise; OBJ's wind counterclockwise, so each triangle is reversed.
			for i in range(0, corners.size(), 3):
				lines.append("f %d %d %d" % [first_vertex + corners[i], first_vertex + corners[i + 2], first_vertex + corners[i + 1]])
			first_vertex += points.size()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("saved %s" % path)
	quit()
