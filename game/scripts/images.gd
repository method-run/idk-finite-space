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
##
## A source can have two models: its full model, and a far model with less detail, which costs less to draw. Each
## copy near the camera shows the full model, and each copy past the switch distance shows the far model. The
## distance is the copy's distance from the camera in the picture that the player sees: after the bend, in the
## curved view. Godot's own visibility ranges and mesh LODs measure from the box around each mesh. That box does not
## know the bend, and the far copies of a mesh share one box, so they would change model all together. See
## choose_models().
##
## A part of a source can hide, such as a ship's flame while the afterburner does not burn. Then no copy draws it, so
## it costs nothing to draw. See HIDES_META.

## The layer of things that every view shows, before they are moved to a player's own layer.
const SHARED_LAYER := 1
## The layer of things that only the outside view shows, before they are moved to a player's own layer.
const OUTSIDE_ONLY_LAYER := 2
## Where the source's own layers are kept, after the first Images sets them to 0.
const LAYERS_META := &"noodle_layers"
## The model that a part of a source is part of: FULL or FAR. A part without it shows in every copy.
const MODEL_META := &"noodle_model"
const FULL := 1
const FAR := 2
## A copy shows the far model where detail of FAR_DETAIL metres is less than FAR_PIXELS pixels tall on screen: about
## 30 m away in a quarter of a 1280 by 720 screen. See far_from_for().
const FAR_DETAIL := 0.5
const FAR_PIXELS := 3.0
## A copy changes model only when it is this share past the switch distance, nearer or further. So a copy near the
## switch distance does not flicker between the models.
const FAR_MARGIN := 0.1
## A part with this meta can hide. Its copies show only while the part itself is visible: they follow it as soon as it
## shows or hides. A ship hides its flame while it does not burn, so that no copy draws the flame then. See
## Entry.show_hiding().
const HIDES_META := &"noodle_hides"

## How many copies of the noodle to draw on each side, along each short axis.
var reach := 2
## Draw only the copy of each thing that is nearest to the player. The outside view uses this to show one noodle.
var only_nearest := false
## Where the cameras that draw these copies are: the view's camera, and the cameras of a wormhole's picture while they
## draw. A copy shows the full model when it is near any of them. The view sets them each frame. With none, copies
## measure from the player.
var eyes: Array[Vector3] = []
## The curve of the view: 1 for the curved view, 0 for the flat view.
var curve := 0.0
## The switch distance, in metres: copies further than this from every camera show the far model. INF shows the full
## model in every copy. The view sets it each frame: see far_from_for().
var far_from := INF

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


## The copies of one model of a source: the nearest copy of each of its parts, and the far copies of each part.
class ModelCopies:
	var nearest: Array[GeometryInstance3D] = []
	var far: Array[MultiMeshInstance3D] = []

	## Shows the nearest copy of each part, or hides it. Shows the far copies of each part at these steps only, in
	## their order: the shader moves each instance by its step.
	func show_copies(nearest_shown: bool, steps: Array[Vector3]) -> void:
		for copy in nearest:
			copy.visible = nearest_shown
		for copies in far:
			copies.visible = not steps.is_empty()
			for i in steps.size():
				copies.multimesh.set_instance_custom_data(i, Color(steps[i].x, steps[i].y, steps[i].z, 1.0))
			copies.multimesh.visible_instance_count = steps.size()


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
	## The longest step, and the longest step across x.
	var far_reach := 0.0
	var far_reach_x := 0.0
	## A mesh that is already a MultiMesh can not go in another MultiMesh. So each far copy of it is a node of its own,
	## and these are those nodes, in the order of steps, with the transform of each mesh in the source.
	var step_copies: Array[Node3D] = []
	var step_parts: Array[Transform3D] = []
	## The copies of the source's full model and of its far model. A source with only one of them shows it in every
	## copy.
	var full_model := ModelCopies.new()
	var far_model := ModelCopies.new()
	## True while the nearest copy shows the far model.
	var nearest_is_far := false
	## For each far copy, in the order of steps: 1 while it shows the far model, 0 while it shows the full model, and 2
	## before the first choice.
	var far_copies_far := PackedByteArray()
	## True while every far copy shows the far model.
	var all_far_copies_far := false
	## The parts of the source that can hide, and the nodes that hold their copies: the holder of part i's nearest copy
	## is hiding_holders[2 * i], and the holder of its far copies is hiding_holders[2 * i + 1]. A holder shows only while
	## its part is visible, whatever model the copies in it show. See HIDES_META.
	var hiding_parts: Array[GeometryInstance3D] = []
	var hiding_holders: Array[Node3D] = []
	## Where the holder was put last, and how it was turned. They start as no transform at all, so that the first
	## update places every copy.
	var _last_transform := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	var _last_basis := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

	## True when the source has both models, so that its copies change model with their distance.
	func has_far_model() -> bool:
		return not full_model.nearest.is_empty() and not far_model.nearest.is_empty()

	## Shows the copies of the part that can hide, hiding_parts[i], while the part is visible. The part calls it as soon
	## as it shows or hides. So its copies follow it in the same frame, whatever changes it, before or after update().
	func show_hiding(i: int) -> void:
		for holder in [hiding_holders[2 * i], hiding_holders[2 * i + 1]]:
			if is_instance_valid(holder):
				holder.visible = hiding_parts[i].visible

	## Draws the copies where the source is now, around the player, each with the model that its distance from the
	## cameras gives. See Images.eyes, Images.curve, and Images.far_from.
	func update(player_position: Vector3, only_nearest: bool, eyes: Array[Vector3] = [], curve := 0.0, far_from := INF) -> void:
		var source_transform := source.global_transform
		var near_origin := player_position + Space.offset(player_position, source_transform.origin)
		var source_is_visible := source.is_visible_in_tree()
		nearest.visible = source_is_visible and not hide_nearest
		far.visible = source_is_visible and not only_nearest and not steps.is_empty()
		if far.visible and draw_distance > 0.0:
			far.visible = near_origin.distance_to(player_position) - far_reach <= draw_distance
		if has_far_model() and source_is_visible:
			choose_models(near_origin - player_position, player_position, eyes, curve, far_from)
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

	## Shows the full model or the far model in each copy: the nearest copy is the way offset from the player, and each
	## far copy a step further. A copy shows the far model when its middle, where the player sees it, is past far_from
	## from every camera. Where the player sees it is after the bend, so the switch is right in the curved view, the flat
	## view, and the tracking view, for every copy.
	func choose_models(offset: Vector3, player_position: Vector3, eyes: Array[Vector3], curve: float, far_from: float) -> void:
		var nearest_far := Images.shows_far(Images.seen_distance(offset, player_position, eyes, curve), far_from, nearest_is_far)
		var changed := nearest_far != nearest_is_far
		nearest_is_far = nearest_far
		if far.visible and _choose_far_copies(offset, player_position, eyes, curve, far_from):
			changed = true
		if not changed:
			return
		var full_steps: Array[Vector3] = []
		var far_steps: Array[Vector3] = []
		for i in far_copies_far.size():
			if far_copies_far[i] == 1:
				far_steps.append(steps[i])
			else:
				full_steps.append(steps[i])
		full_model.show_copies(not nearest_is_far, full_steps)
		far_model.show_copies(nearest_is_far, far_steps)

	## Chooses the model of each far copy, as choose_models() does. Returns true when a far copy changes model.
	func _choose_far_copies(offset: Vector3, player_position: Vector3, eyes: Array[Vector3], curve: float, far_from: float) -> bool:
		if far_copies_far.size() != steps.size():
			far_copies_far.resize(steps.size())
			far_copies_far.fill(2)
		# The bend never brings a copy nearer to the player than it is across the noodle, unless the copy is more than
		# the hoop's radius behind the player. So a far copy that is far enough across, from the camera furthest from
		# the player, shows the far model without more sums.
		var eye_reach := 0.0
		for eye in eyes:
			eye_reach = maxf(eye_reach, eye.distance_to(player_position))
		var surely_far := far_from * (1.0 + FAR_MARGIN) + eye_reach
		var radius := Space.size.y / (TAU * curve) if curve >= 0.001 and Space.size.y > 0.0 else INF
		# Each far copy is at least a step across from the nearest copy. In four views, all of them are far, every frame.
		var least_across := INF
		for axis in [0, 2]:
			if Space.loops(axis):
				least_across = minf(least_across, Space.size[axis] - absf(offset[axis]))
		if all_far_copies_far and offset.x - far_reach_x > -radius and least_across > surely_far:
			return false
		var changed := false
		var all_far := true
		for i in steps.size():
			var way := offset + steps[i]
			var is_far := way.x > -radius and Vector2(way.x, way.z).length() > surely_far
			if not is_far:
				is_far = Images.shows_far(Images.seen_distance(way, player_position, eyes, curve), far_from, far_copies_far[i] == 1)
			all_far = all_far and is_far
			if int(is_far) != far_copies_far[i]:
				far_copies_far[i] = int(is_far)
				changed = true
		all_far_copies_far = all_far
		return changed


## True when a copy at this distance from the cameras shows the far model. A copy keeps the model that it shows until it
## is FAR_MARGIN past the switch distance, so that it does not flicker between the models.
static func shows_far(distance: float, switch_distance: float, was_far: bool) -> bool:
	return distance > switch_distance * (1.0 - FAR_MARGIN if was_far else 1.0 + FAR_MARGIN)


## How far a point the way offset from the player is from the nearest camera, as the player sees it: after the bend.
## With no cameras, it is how far the point is from the player.
static func seen_distance(offset: Vector3, player_position: Vector3, eyes: Array[Vector3], curve: float) -> float:
	var seen := Space.bend_way(offset, player_position, curve)
	if eyes.is_empty():
		return seen.distance_to(player_position)
	var nearest := INF
	for eye in eyes:
		nearest = minf(nearest, seen.distance_to(eye))
	return nearest


## The switch distance for a view that is this many pixels tall, with a camera of this field of view, in degrees, from
## top to bottom. Past it, detail of FAR_DETAIL metres is less than FAR_PIXELS pixels tall.
static func far_from_for(view_height: float, fov: float) -> float:
	var pixels_a_metre_at_1m := view_height / (2.0 * tan(deg_to_rad(fov) / 2.0))
	return FAR_DETAIL * pixels_a_metre_at_1m / FAR_PIXELS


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
			entry.far_reach_x = maxf(entry.far_reach_x, absf(step.x))
	add_child(entry.holder)
	entry.holder.add_child(entry.nearest)
	entry.holder.add_child(entry.far)
	for geometry in _geometries(source):
		var part := source.global_transform.affine_inverse() * geometry.global_transform
		# The copies of a part that can hide go in holders of their own.
		var near_holder: Node3D = entry.nearest
		var far_holder: Node3D = entry.far
		if geometry.get_meta(HIDES_META, false):
			near_holder = Node3D.new()
			far_holder = Node3D.new()
			entry.nearest.add_child(near_holder)
			entry.far.add_child(far_holder)
			entry.hiding_parts.append(geometry)
			entry.hiding_holders.append_array([near_holder, far_holder])
			entry.show_hiding(entry.hiding_parts.size() - 1)
			geometry.visibility_changed.connect(entry.show_hiding.bind(entry.hiding_parts.size() - 1))
		var nearest_copy := _copy_of(geometry, part)
		near_holder.add_child(nearest_copy)
		var far_copies: MultiMeshInstance3D = null
		if entry.steps.is_empty():
			pass
		elif geometry is MultiMeshInstance3D:
			for step in entry.steps:
				var copy := _copy_of(geometry, part)
				far_holder.add_child(copy)
				entry.step_copies.append(copy)
				entry.step_parts.append(part)
		else:
			far_copies = _far_copies_of(geometry, part, entry.steps)
			far_holder.add_child(far_copies)
		# A MultiMesh, such as the bolts, has no far model.
		var model: int = geometry.get_meta(MODEL_META, 0) if not geometry is MultiMeshInstance3D else 0
		if model == FULL or model == FAR:
			var copies := entry.full_model if model == FULL else entry.far_model
			copies.nearest.append(nearest_copy)
			if far_copies != null:
				copies.far.append(far_copies)
		geometry.set_meta(LAYERS_META, _source_layers(geometry))
		geometry.layers = 0  # the source does not draw itself
	if entry.has_far_model():
		# Until the first choice, the nearest copy and the far copies show the full model.
		entry.far_model.show_copies(false, [])
	entry.update(Vector3.ZERO, only_nearest, eyes, curve, far_from)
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
		entry.update(player_position, only_nearest, eyes, curve, far_from)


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
