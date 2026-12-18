class_name Images
extends Node3D
## Draws copies of things in the neighbour copies of the noodle, across the short axes.
##
## The long axis needs no copies: the bend shader closes it into a hoop, so one copy goes all the way round.
## Each source keeps its own meshes but does not draw them. This node draws every copy instead,
## and puts the copies around the player each frame.
##
## The nearest copy is a plain copy of each mesh. The far copies of a mesh are one MultiMesh, so that they cost one
## draw call, not 24. Each of its instances holds its step to its own noodle in its custom data, and the shader adds
## the step. So the far copies move, turn, and change with the nearest copy, and need no work of their own each frame.
##
## Each player has their own Images, because each player's picture bends around their own ship.
## The copies are on that player's own layers, so only that player's cameras see them,
## and they tell the shader which player they are for. See game/shaders/noodle_bend.gdshaderinc.

## The layer of things that every view shows, before they are moved to a player's own layer.
const SHARED_LAYER := 1
## The layer of things that only the outside view shows, before they are moved to a player's own layer.
const OUTSIDE_ONLY_LAYER := 2
## Where the source's own layers are kept, after the first Images sets them to 0.
const LAYERS_META := &"noodle_layers"

## How many copies of the noodle to draw on each side, along each short axis.
var reach := 2
## Draw only the copy of each thing that is nearest to the player. The outside view uses this to show one noodle.
var only_nearest := false

var _entries: Array[Entry] = []
## The player that these copies are for, from 0 to 3.
var _viewer := 0


func _init(viewer := 0) -> void:
	_viewer = viewer


## The layer of everything that this player's cameras see.
static func layer_of(viewer: int) -> int:
	return 1 << (viewer * 2)


## The layer of the wormhole mouths in the Mine that this player's cameras see. Each player has their own, because
## each mouth shows each player their own picture of the other end. See PlayerView.see_mouths().
static func mouth_layer_of(viewer: int) -> int:
	return 1 << (12 + viewer)


## The layer of what only this player's outside view sees.
static func outside_layer_of(viewer: int) -> int:
	return 1 << (viewer * 2 + 1)


class Entry:
	var source: Node3D
	## Do not draw the copy that is nearest to the player. The player's own ship uses this in the cockpit.
	var hide_nearest := false
	## Do not draw the far copies when they are all further than this from the player, in metres. 0 draws every copy.
	## The shader fades each copy out before this distance. The outside view draws only the nearest copy.
	var draw_distance := 0.0
	## Every copy moves with this node, which stands where the nearest copy is.
	var holder := Node3D.new()
	## The nearest copy, and the far copies.
	var nearest := Node3D.new()
	var far := Node3D.new()
	## The steps from the nearest copy to each far copy, in the order of the far copies.
	var steps: Array[Vector3] = []
	## The longest step.
	var far_reach := 0.0
	## A mesh that is already a MultiMesh can not go in another MultiMesh. So each far copy of it is a node of its own,
	## and these are those nodes, in the order of steps, with the transform of each mesh in the source.
	var step_copies: Array[Node3D] = []
	var step_parts: Array[Transform3D] = []
	## Where the holder was put last, and how it was turned. They start as no transform at all, so that the first
	## update places every copy.
	var _last_transform := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	var _last_basis := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

	## Draws the copies where the source is now, around the player.
	func update(player_position: Vector3, only_nearest: bool) -> void:
		var source_transform := source.global_transform
		var near_origin := player_position + Space.offset(player_position, source_transform.origin)
		var source_is_visible := source.is_visible_in_tree()
		nearest.visible = source_is_visible and not hide_nearest
		far.visible = source_is_visible and not only_nearest and not steps.is_empty()
		if far.visible and draw_distance > 0.0:
			far.visible = near_origin.distance_to(player_position) - far_reach <= draw_distance
		var placed := Transform3D(source_transform.basis, near_origin)
		if placed == _last_transform:
			return
		holder.transform = placed
		_last_transform = placed
		if step_copies.is_empty() or placed.basis == _last_basis:
			return
		# Steps are along the noodle's axes, so a far copy that is a child of the turned holder turns them back.
		var back := placed.basis.inverse()
		for i in step_copies.size():
			step_copies[i].transform = Transform3D(Basis.IDENTITY, back * steps[i % steps.size()]) * step_parts[i]
		_last_basis = placed.basis


## Starts to draw copies of the meshes of source and its children.
## copy_reach is how many copies of the noodle to draw on each side; -1 uses reach.
func add(source: Node3D, hide_nearest := false, draw_distance := 0.0, copy_reach := -1) -> Entry:
	var entry := Entry.new()
	entry.source = source
	entry.hide_nearest = hide_nearest
	entry.draw_distance = draw_distance
	for step in _steps(reach if copy_reach < 0 else copy_reach):
		if step != Vector3.ZERO:
			entry.steps.append(step)
			entry.far_reach = maxf(entry.far_reach, step.length())
	add_child(entry.holder)
	entry.holder.add_child(entry.nearest)
	entry.holder.add_child(entry.far)
	for geometry in _geometries(source):
		var part := source.global_transform.affine_inverse() * geometry.global_transform
		entry.nearest.add_child(_copy_of(geometry, part))
		if entry.steps.is_empty():
			pass
		elif geometry is MultiMeshInstance3D:
			for step in entry.steps:
				var copy := _copy_of(geometry, part)
				entry.far.add_child(copy)
				entry.step_copies.append(copy)
				entry.step_parts.append(part)
		else:
			entry.far.add_child(_far_copies_of(geometry, part, entry.steps))
		geometry.set_meta(LAYERS_META, _source_layers(geometry))
		geometry.layers = 0  # the source does not draw itself
	entry.update(Vector3.ZERO, only_nearest)
	_entries.append(entry)
	return entry


## Stops drawing source, and frees its copies. Do it before source itself is freed.
func forget(source: Node3D) -> void:
	for entry in _entries:
		if entry.source == source:
			entry.holder.queue_free()
	_entries = _entries.filter(func(entry: Entry) -> bool: return entry.source != source)


func update(player_position: Vector3) -> void:
	for entry in _entries:
		entry.update(player_position, only_nearest)


## The steps to each copy of the noodle, from the furthest to the nearest. The far copies are drawn in this order,
## so that a nearer copy that is see-through shows over a further one.
func _steps(copy_reach: int) -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var x_reach := copy_reach if Space.loops(0) else 0
	var z_reach := copy_reach if Space.loops(2) else 0
	for x in range(-x_reach, x_reach + 1):
		for z in range(-z_reach, z_reach + 1):
			steps.append(Vector3(x * Space.size.x, 0.0, z * Space.size.z))
	steps.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length() > b.length())
	return steps


func _geometries(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	if node is GeometryInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_geometries(child))
	return found


## A copy of geometry, at part: where it is in its source.
func _copy_of(geometry: GeometryInstance3D, part: Transform3D) -> GeometryInstance3D:
	var copy: GeometryInstance3D
	if geometry is MultiMeshInstance3D:
		copy = MultiMeshInstance3D.new()
		copy.multimesh = geometry.multimesh
	else:
		copy = MeshInstance3D.new()
		copy.mesh = geometry.mesh
	_draw_like(copy, geometry)
	copy.transform = part
	return copy


## The far copies of the mesh of geometry, in one MultiMesh: one instance for each step. The custom data of each
## holds its step, and 1 in its alpha, which tells the shader to add the step. See noodle_copy_step() in
## game/shaders/noodle_bend.gdshaderinc.
func _far_copies_of(geometry: GeometryInstance3D, part: Transform3D, steps: Array[Vector3]) -> MultiMeshInstance3D:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_custom_data = true
	copies.mesh = geometry.mesh
	copies.instance_count = steps.size()
	for i in steps.size():
		copies.set_instance_transform(i, Transform3D.IDENTITY)
		copies.set_instance_custom_data(i, Color(steps[i].x, steps[i].y, steps[i].z, 1.0))
	var copy := MultiMeshInstance3D.new()
	copy.multimesh = copies
	_draw_like(copy, geometry)
	copy.transform = part
	return copy


## Gives copy the material of geometry, and puts it on this player's layers.
func _draw_like(copy: GeometryInstance3D, geometry: GeometryInstance3D) -> void:
	copy.material_override = geometry.material_override
	var layers := _source_layers(geometry)
	copy.layers = 0
	if layers & SHARED_LAYER:
		copy.layers |= layer_of(_viewer)
	if layers & OUTSIDE_ONLY_LAYER:
		copy.layers |= outside_layer_of(_viewer)
	copy.set_instance_shader_parameter("noodle_viewer", _viewer)
	copy.cast_shadow = geometry.cast_shadow
	# The bend moves meshes far from where Godot thinks they are, so Godot must never skip one as off screen.
	copy.extra_cull_margin = 16384.0


## The layers that the source drew on, before any Images took them away.
func _source_layers(geometry: GeometryInstance3D) -> int:
	return geometry.get_meta(LAYERS_META, geometry.layers)
