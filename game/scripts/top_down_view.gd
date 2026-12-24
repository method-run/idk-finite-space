class_name TopDownView
extends SubViewportContainer
## The one view of a top-down level, which every player shares: a camera straight above the level shows all of it at
## once. Each player's HUD and menu show over it, in their own part of the screen: see PlayerView.share_screen().
##
## The camera is orthographic: it shows the plane flat, at one scale everywhere. So a ship near an edge and its copy
## past the opposite edge line up exactly, and the mouse pointer points at the same place on the plane everywhere. A
## perspective camera shows almost the same picture, as everything is on one plane, but the tops of the ships come
## out a little bigger near the middle than near the edges. "top-down-perspective" on the command line uses one, to
## compare.
##
## What is near one edge also shows past the opposite edge, through Images, as the copies of the noodle show in the 3D
## levels. Beside each player's ship, the view draws their number, and the dot where their shot ends. It draws no power
## ring: from above, each ship's shield shows its power. See Ship.shield_from_above. Under what a player hits, the
## view shows its health for a moment, for every player to see. See HitBars.

## The view uses the first player's layers and shader values. In a top-down level, each player's own view draws no 3D
## picture, so nothing else uses them. See PlayerView.share_screen().
const VIEWER := 0
## How high the camera is above the plane, in metres.
const HEIGHT := 150.0
## How many copies of the level a ribbon reaches on each side. A strand is laid where its ship flies, with no jump at
## the edges, so a long one runs on past the next copy: an afterburner that burns all its power lays 340 m.
const RIBBON_REACH := 4
## The grid on the floor: a line every this many metres, and how far below the plane it is.
const GRID_SPACING := 10.0
const FLOOR_DEPTH := 6.0
const GRID_COLOUR := Color(0.55, 0.65, 0.85, 0.05)
## The lines on the level's edges, where everything loops, are brighter.
const EDGE_COLOUR := Color(0.55, 0.65, 0.85, 0.22)
## Faint specks far below the plane, as the dust of the 3D levels.
const SPECKS := 600
const SPECK_DEPTH := 40.0
## How far a player's number is from their ship's middle, in metres, for a ship of size 1: up and to the right, just
## outside its shield.
const NUMBER_REACH := 3.4


## The dot where a player's shot ends, in the colour of their shots, as in the power ring of the 3D levels. See Reticle.
class AimDot:
	extends Control

	var colour := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(Vector2.ZERO, Reticle.DOT_RADIUS, colour, true, -1.0, true)


var images := Images.new(VIEWER)
var camera := Camera3D.new()
## True when the camera is a perspective camera. See the top of this file.
var perspective := "top-down-perspective" in OS.get_cmdline_user_args()
## The health bars under what the players hit lately. See note_hit().
var hit_bars := HitBars.new()
var _viewport := SubViewport.new()
var _marks := CanvasLayer.new()
## Each player's number and aim dot, by their ship.
var _numbers := {}
var _dots := {}
## The ribbons' drawing, whose copies reach further. See RIBBON_REACH.
var _ribbon_drawing: Node3D


func _init(ribbon_drawing: Node3D) -> void:
	_ribbon_drawing = ribbon_drawing
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport)
	add_child(images)
	camera.cull_mask = Images.layer_of(VIEWER)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if perspective else Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1.0
	camera.far = HEIGHT + SPECK_DEPTH + 20.0
	# Straight down, with the level's -z at the top of the screen and its +x on the right.
	camera.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0.0, HEIGHT, 0.0))
	_viewport.add_child(camera)
	camera.current = true
	_viewport.add_child(_marks)
	_marks.add_child(hit_bars)
	_add_floor()
	# The colours of moving things do not shift: the camera is far above, and shift is about motion toward the viewer.
	RenderingServer.global_shader_parameter_set("noodle_light_speed", 0.0)


func _enter_tree() -> void:
	# The pointer aims, so it is a cross, and the game never takes it. See TwinStickPilot.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## Puts the view in a rect of the screen, and fits the whole level in it. A screen that is wider or taller than the
## level shows the copies past its edges.
func place(rect: Rect2) -> void:
	Screens.place_sharp(self, _viewport, rect)
	var shown := _shown_size()
	var wider := rect.size.y <= 0.0 or rect.size.x / rect.size.y >= shown.x / shown.y
	camera.keep_aspect = Camera3D.KEEP_HEIGHT if wider else Camera3D.KEEP_WIDTH
	var span := shown.y if wider else shown.x
	camera.size = span
	camera.fov = rad_to_deg(2.0 * atan(span / 2.0 / HEIGHT))


## How wide and how deep the part of the plane that the view must show is, in metres: the whole level.
func _shown_size() -> Vector2:
	return Vector2(Space.size.x, Space.size.z)


## Lets this view's camera hear 3D sound, with one player. The camera faces down, with +x on its right, so a sound on
## the right of the screen comes from the right.
func hear_in_3d(on: bool) -> void:
	_viewport.audio_listener_enable_3d = on


## Starts to draw copies of source: the copies just past each edge. The ribbons' copies reach further.
func draw(source: Node3D) -> void:
	images.add(source, false, 0.0, RIBBON_REACH if source == _ribbon_drawing else 1)


## Stops drawing source, and its player's marks.
func forget(source: Node3D) -> void:
	images.forget(source)
	for marks: Dictionary in [_numbers, _dots]:
		if marks.has(source):
			marks[source].queue_free()
			marks.erase(source)


## A player hit body: its health shows under it for a moment, for every player to see.
func note_hit(body: Body) -> void:
	hit_bars.note_hit(body)


## Moves the copies to where their sources are now, each player's marks to their ship, and the health bars under what
## the players hit. reach_of gives how far a ship's shot flies before it stops on something. delta is the time since
## the view last showed the game, in seconds.
func update(players: Array[Ship], reach_of: Callable, delta: float) -> void:
	RenderingServer.global_shader_parameter_set("noodle_player_%d" % VIEWER, Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("noodle_curve_%d" % VIEWER, 0.0)
	RenderingServer.global_shader_parameter_set("noodle_outside_%d" % VIEWER, 1.0)
	RenderingServer.global_shader_parameter_set("noodle_velocity_%d" % VIEWER, Vector3.ZERO)
	images.update(Vector3.ZERO)
	for ship: Ship in _numbers.keys():
		if not ship in players:
			forget(ship)
	for i in players.size():
		_show_marks(players[i], i, reach_of)
	hit_bars.show_bars(delta, _bar_place)


## The point on the plane under the mouse pointer, or null when the pointer is not over this view.
func point_under_mouse() -> Variant:
	if not is_inside_tree():
		return null
	var at := get_viewport().get_mouse_position() - get_global_rect().position
	var on_view := at * Vector2(_viewport.get_visible_rect().size) / (size * scale)
	if not Rect2(Vector2.ZERO, _viewport.get_visible_rect().size).has_point(on_view):
		return null
	return point_on_plane(on_view)


## The point on the plane that shows at a point of this view.
func point_on_plane(on_view: Vector2) -> Vector3:
	var from := camera.project_ray_origin(on_view)
	var way := camera.project_ray_normal(on_view)
	if absf(way.y) < 0.0001:
		return TopDown.flat(from)
	return TopDown.flat(from - way * (from.y / way.y))


## Where a point on the plane shows in this view.
func on_view(point: Vector3) -> Vector2:
	return camera.unproject_position(point)


## How many pixels of this view a metre of the plane takes.
func pixels_per_metre() -> float:
	return (on_view(Vector3.RIGHT * 10.0).x - on_view(Vector3.ZERO).x) / 10.0


## The way on this view from where one point of the plane shows to where another shows, in pixels.
func screen_offset(from: Vector3, to: Vector3) -> Vector2:
	return on_view(to) - on_view(from)


## The way from a point on the plane to the mouse pointer, as the players see it, or null when the pointer is not over
## this view. See TwinStickPilot.mouse_way.
func way_to_mouse(from: Vector3) -> Variant:
	var pointer: Variant = point_under_mouse()
	if pointer == null:
		return null
	return (pointer as Vector3) - from


## A player's number beside their ship, so that each player knows their ship, and the dot where their shot ends.
func _show_marks(ship: Ship, number: int, reach_of: Callable) -> void:
	if not _numbers.has(ship):
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.add_child(label)
		_numbers[ship] = label
		var dot := AimDot.new()
		_marks.add_child(dot)
		_dots[ship] = dot
	var label: Label = _numbers[ship]
	var dot: AimDot = _dots[ship]
	label.visible = ship.alive
	# In Snake, no ship shoots, so no dot shows where a shot ends.
	dot.visible = ship.alive and not Snake.active()
	if not ship.alive:
		return
	var at := on_view(ship.position)
	# The shot can cross an edge, so its end shows where the shot is then: past the opposite edge.
	var end := Space.wrap(ship.position + ship.forward() * float(reach_of.call(ship)))
	dot.position = at + screen_offset(ship.position, end)
	dot.colour = ship.shot_colour
	dot.queue_redraw()
	var reach := NUMBER_REACH * ship.size * pixels_per_metre()
	label.text = str(number + 1)
	label.add_theme_color_override("font_color", ship.colour)
	label.position = at + Vector2(reach * 0.75, -reach * 0.75 - 18.0)


## Where the health bar of a body goes: just under the body. Near the bottom of the view, it goes just over the body,
## so that it stays on the screen.
func _bar_place(body: Body) -> Variant:
	var at := on_view(body.position)
	var reach := body.radius * pixels_per_metre()
	var under := at.y + reach + HitBars.DROP
	if under + HitBars.SIZE.y > _viewport.get_visible_rect().size.y:
		under = at.y - reach - HitBars.DROP - HitBars.SIZE.y
	return Vector2(at.x, under)


## The floor far below the plane: a faint grid, with brighter lines on the edges of the level, and specks. It covers
## the copies of the level around it too, for a screen that is wider or taller than the level.
func _add_floor() -> void:
	var lines := PackedVector3Array()
	var colours := PackedColorArray()
	var half := Space.size / 2.0
	var x := -half.x * 3.0
	while x <= half.x * 3.0 + 0.01:
		var edge := absf(absf(x) - half.x) < 0.01
		lines.append_array([Vector3(x, -FLOOR_DEPTH, -half.z * 3.0), Vector3(x, -FLOOR_DEPTH, half.z * 3.0)])
		colours.append_array([EDGE_COLOUR if edge else GRID_COLOUR, EDGE_COLOUR if edge else GRID_COLOUR])
		x += GRID_SPACING
	var z := -half.z * 3.0
	while z <= half.z * 3.0 + 0.01:
		var edge := absf(absf(z) - half.z) < 0.01
		lines.append_array([Vector3(-half.x * 3.0, -FLOOR_DEPTH, z), Vector3(half.x * 3.0, -FLOOR_DEPTH, z)])
		colours.append_array([EDGE_COLOUR if edge else GRID_COLOUR, EDGE_COLOUR if edge else GRID_COLOUR])
		z += GRID_SPACING
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var grid := MeshInstance3D.new()
	grid.mesh = mesh
	grid.material_override = _flat_material()
	grid.layers = Images.layer_of(VIEWER)
	add_child(grid)

	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.3
	var specks := MultiMesh.new()
	specks.transform_format = MultiMesh.TRANSFORM_3D
	specks.use_colors = true
	specks.mesh = speck
	specks.instance_count = SPECKS
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in SPECKS:
		var at := Vector3(random.randf_range(-1.5, 1.5) * Space.size.x, -SPECK_DEPTH, random.randf_range(-1.5, 1.5) * Space.size.z)
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		specks.set_instance_color(i, Color(0.6, 0.65, 0.75, random.randf_range(0.2, 0.7)))
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	dust.material_override = _flat_material()
	dust.layers = Images.layer_of(VIEWER)
	add_child(dust)


## An unlit, see-through material that takes its colour from the mesh.
static func _flat_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
