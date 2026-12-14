class_name Images
extends Node3D
## Draws copies of things in the neighbour copies of the noodle, across the short axes.
##
## The long axis needs no copies: the bend shader closes it into a hoop, so one copy goes all the way round.
## Each source keeps its own meshes but does not draw them. This node draws every copy instead,
## and puts the copies around the player each frame.

## How many copies of the noodle to draw on each side, along each short axis.
var reach := 2
## Draw only the copy of each thing that is nearest to the player. The outside view uses this to show one noodle.
var only_nearest := false

var _entries: Array[Entry] = []


class Entry:
	var source: Node3D
	## Do not draw the copy that is nearest to the player. The player's own ship uses this in the cockpit.
	var hide_nearest := false
	var copies: Array[Node3D] = []
	var steps: Array[Vector3] = []


## Starts to draw copies of the meshes of source and its children.
func add(source: Node3D, hide_nearest := false) -> Entry:
	var entry := Entry.new()
	entry.source = source
	entry.hide_nearest = hide_nearest
	var geometries := _geometries(source)
	for step in _steps():
		var copy := Node3D.new()
		for geometry in geometries:
			copy.add_child(_copy_of(geometry, source))
		add_child(copy)
		entry.copies.append(copy)
		entry.steps.append(step)
	for geometry in geometries:
		geometry.layers = 0  # the source does not draw itself
	_entries.append(entry)
	return entry


func update(player_position: Vector3) -> void:
	for entry in _entries:
		var source_transform := entry.source.global_transform
		var near_origin := player_position + Space.offset(player_position, source_transform.origin)
		var source_is_visible := entry.source.is_visible_in_tree()
		for i in entry.copies.size():
			var copy := entry.copies[i]
			var step := entry.steps[i]
			var is_nearest := step == Vector3.ZERO
			if is_nearest:
				copy.visible = source_is_visible and not entry.hide_nearest
			else:
				copy.visible = source_is_visible and not only_nearest
			copy.transform = Transform3D(source_transform.basis, near_origin + step)


func _steps() -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var x_reach := reach if Space.loops(0) else 0
	var z_reach := reach if Space.loops(2) else 0
	for x in range(-x_reach, x_reach + 1):
		for z in range(-z_reach, z_reach + 1):
			steps.append(Vector3(x * Space.size.x, 0.0, z * Space.size.z))
	return steps


func _geometries(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	if node is GeometryInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_geometries(child))
	return found


func _copy_of(geometry: GeometryInstance3D, source: Node3D) -> GeometryInstance3D:
	var copy: GeometryInstance3D
	if geometry is MultiMeshInstance3D:
		copy = MultiMeshInstance3D.new()
		copy.multimesh = geometry.multimesh
	else:
		copy = MeshInstance3D.new()
		copy.mesh = geometry.mesh
	copy.material_override = geometry.material_override
	copy.layers = geometry.layers
	copy.cast_shadow = geometry.cast_shadow
	# The bend moves meshes far from where Godot thinks they are, so Godot must never skip one as off screen.
	copy.extra_cull_margin = 16384.0
	copy.transform = source.global_transform.affine_inverse() * geometry.global_transform
	return copy
