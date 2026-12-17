class_name Images
extends Node3D
## Draws copies of things in the neighbour copies of the noodle, across the short axes.
##
## The long axis needs no copies: the bend shader closes it into a hoop, so one copy goes all the way round.
## Each source keeps its own meshes but does not draw them. This node draws every copy instead,
## and puts the copies around the player each frame.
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


## The layer of what only this player's outside view sees.
static func outside_layer_of(viewer: int) -> int:
	return 1 << (viewer * 2 + 1)


class Entry:
	var source: Node3D
	## Do not draw the copy that is nearest to the player. The player's own ship uses this in the cockpit.
	var hide_nearest := false
	## Do not draw a copy that is further than this from the player, in metres. 0 draws every copy.
	## The shader fades it out before this distance. The outside view draws every copy.
	var draw_distance := 0.0
	var copies: Array[Node3D] = []
	var steps: Array[Vector3] = []


## Starts to draw copies of the meshes of source and its children.
## copy_reach is how many copies of the noodle to draw on each side; -1 uses reach.
func add(source: Node3D, hide_nearest := false, draw_distance := 0.0, copy_reach := -1) -> Entry:
	var entry := Entry.new()
	entry.source = source
	entry.hide_nearest = hide_nearest
	entry.draw_distance = draw_distance
	var geometries := _geometries(source)
	for step in _steps(reach if copy_reach < 0 else copy_reach):
		var copy := Node3D.new()
		for geometry in geometries:
			copy.add_child(_copy_of(geometry, source))
		add_child(copy)
		entry.copies.append(copy)
		entry.steps.append(step)
	for geometry in geometries:
		geometry.set_meta(LAYERS_META, _source_layers(geometry))
		geometry.layers = 0  # the source does not draw itself
	_entries.append(entry)
	return entry


## Stops drawing source, and frees its copies. Do it before source itself is freed.
func forget(source: Node3D) -> void:
	for entry in _entries:
		if entry.source == source:
			for copy in entry.copies:
				copy.queue_free()
	_entries = _entries.filter(func(entry: Entry) -> bool: return entry.source != source)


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
				if copy.visible and entry.draw_distance > 0.0:
					copy.visible = (near_origin + step).distance_to(player_position) <= entry.draw_distance
			copy.transform = Transform3D(source_transform.basis, near_origin + step)


func _steps(copy_reach: int) -> Array[Vector3]:
	var steps: Array[Vector3] = []
	var x_reach := copy_reach if Space.loops(0) else 0
	var z_reach := copy_reach if Space.loops(2) else 0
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
	copy.transform = source.global_transform.affine_inverse() * geometry.global_transform
	return copy


## The layers that the source drew on, before any Images took them away.
func _source_layers(geometry: GeometryInstance3D) -> int:
	return geometry.get_meta(LAYERS_META, geometry.layers)
