extends SceneTree
## Cuts the hollow out of the tri-hump ship's hull with CSG, and saves the hull in ShipModel.HULL_FILE. It does the same
## for the far model's hull, which has fewer faces, and saves it in ShipModel.FAR_HULL_FILE. Run it after a change to
## the hull's shape:
##   sh scripts/godot.sh --headless --path game -s tools/ship_model_bake.gd
##
## The outside of the hull and the hollow's face are shaded smooth each on their own, so that the edge between them
## stays sharp.

## Each hull to cut: the file, the hull before the cut, and the ball that cuts the hollow: its radius, and how many
## faces it has round it and from top to bottom. on_face is how far a point on the hollow's face can be from the
## hollow's sphere, in metres. The ball's faces are flat, so they are inside the sphere between their corners, the more
## so with fewer faces. So the far hull's ball is a little bigger than the sphere, to cut as much as the sphere does.
var _cuts: Array[Dictionary] = [
	{"file": ShipModel.HULL_FILE, "hull": ShipModel.solid_hull(), "radius": ShipModel.HOLLOW_RADIUS, "segments": 96,
		"rings": 48, "on_face": 0.01},
	{"file": ShipModel.FAR_HULL_FILE, "hull": ShipModel.solid_hull(ShipModel.FAR_LENGTH_STEPS, ShipModel.FAR_ROUND_STEPS),
		"radius": ShipModel.HOLLOW_RADIUS * 2.0 / (1.0 + cos(PI / ShipModel.FAR_HOLLOW_SEGMENTS)),
		"segments": ShipModel.FAR_HOLLOW_SEGMENTS, "rings": ShipModel.FAR_HOLLOW_RINGS,
		"on_face": 0.01 + ShipModel.HOLLOW_RADIUS * (1.0 - cos(PI / ShipModel.FAR_HOLLOW_SEGMENTS))},
]
var _frames := 0


func _init() -> void:
	for cut in _cuts:
		var shape := CSGMesh3D.new()
		shape.mesh = cut["hull"]
		var hollow := CSGSphere3D.new()
		hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
		hollow.radius = cut["radius"]
		hollow.radial_segments = cut["segments"]
		hollow.rings = cut["rings"]
		hollow.position = ShipModel.HOLLOW_CENTRE
		shape.add_child(hollow)
		root.add_child(shape)
		cut["shape"] = shape


func _process(_delta: float) -> bool:
	# CSG cuts in the frame after the shapes join the scene.
	_frames += 1
	if _frames < 3:
		return false
	for cut in _cuts:
		_save(cut["file"], cut["shape"], cut["on_face"])
	return true


## Saves the hull that shape cut, in file. A point within on_face of the hollow's ball is on the hollow's face.
func _save(file: String, shape: CSGMesh3D, on_face: float) -> void:
	var baked := shape.bake_static_mesh()
	if baked == null or baked.get_surface_count() == 0:
		push_error("The cut made no mesh.")
		return
	var points: PackedVector3Array = []
	for surface in baked.get_surface_count():
		var arrays := baked.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var corners: Variant = arrays[Mesh.ARRAY_INDEX]
		if corners == null:
			points.append_array(vertices)
		else:
			for i: int in corners:
				points.append(vertices[i])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, points.size(), 3):
		var on_hollow := true
		for k in 3:
			on_hollow = on_hollow and absf(points[i + k].distance_to(ShipModel.HOLLOW_CENTRE) - ShipModel.HOLLOW_RADIUS) < on_face
		tool.set_smooth_group(2 if on_hollow else 1)
		for k in 3:
			tool.add_vertex(points[i + k])
	tool.generate_normals()
	tool.index()
	var hull := tool.commit()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file.get_base_dir()))
	var result := ResourceSaver.save(hull, file)
	print("saved %s: %d triangles, %s" % [file, points.size() / 3, error_string(result)])
