extends SceneTree
## Cuts the hollow out of the tri-hump ship's hull with CSG, and saves the hull in ShipModel.HULL_FILE. Run it after a
## change to the hull's shape:
##   sh scripts/godot.sh --headless --path game -s tools/ship_model_bake.gd
##
## The outside of the hull and the hollow's face are shaded smooth each on their own, so that the edge between them
## stays sharp.

var _cut := CSGMesh3D.new()
var _frames := 0


func _init() -> void:
	_cut.mesh = ShipModel.solid_hull()
	var hollow := CSGSphere3D.new()
	hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	hollow.radius = ShipModel.HOLLOW_RADIUS
	hollow.radial_segments = 96
	hollow.rings = 48
	hollow.position = ShipModel.HOLLOW_CENTRE
	_cut.add_child(hollow)
	root.add_child(_cut)


func _process(_delta: float) -> bool:
	# CSG cuts in the frame after the shapes join the scene.
	_frames += 1
	if _frames < 3:
		return false
	var baked := _cut.bake_static_mesh()
	if baked == null or baked.get_surface_count() == 0:
		push_error("The cut made no mesh.")
		return true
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
			on_hollow = on_hollow and absf(points[i + k].distance_to(ShipModel.HOLLOW_CENTRE) - ShipModel.HOLLOW_RADIUS) < 0.01
		tool.set_smooth_group(2 if on_hollow else 1)
		for k in 3:
			tool.add_vertex(points[i + k])
	tool.generate_normals()
	tool.index()
	var hull := tool.commit()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ShipModel.HULL_FILE.get_base_dir()))
	var result := ResourceSaver.save(hull, ShipModel.HULL_FILE)
	print("saved %s: %d triangles, %s" % [ShipModel.HULL_FILE, points.size() / 3, error_string(result)])
	return true
