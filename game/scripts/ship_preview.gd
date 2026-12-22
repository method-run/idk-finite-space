class_name ShipPreview
extends SubViewportContainer
## A picture of a player's ship on their start screen card: the kind that they chose, in their colour, turning slowly.
##
## The ship is in a small world of its own, with its own light, so the picture does not depend on a level. Its parts
## come from ShipKinds.parts(), as the ship's do. The background is clear, so the card shows behind it.

## How fast the ship turns, in radians a second, and how far it tips toward the camera.
const TURN_SPEED := 0.45
const TIP := 0.32
## How much of the picture the ship fills, at most, across or up. Its near side looks a little bigger than this.
const FILL := 0.82

var _viewport := SubViewport.new()
## The pivot turns. The model sits in it, with the middle of the model at the pivot.
var _pivot := Node3D.new()
var _model := Node3D.new()
var _camera := Camera3D.new()
var _hull := StandardMaterial3D.new()
var _glass := StandardMaterial3D.new()
var _kind := ""
var _turn := 0.6
## How far the model reaches from the axis that it turns on, and how tall it is.
var _reach := 1.0
var _height := 1.0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.47, 0.55)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = environment
	_viewport.add_child(surroundings)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
	_viewport.add_child(light)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(20.0, -140.0, 0.0)
	fill_light.light_energy = 0.35
	_viewport.add_child(fill_light)
	_viewport.add_child(_pivot)
	_pivot.add_child(_model)
	_camera.fov = 30.0
	_viewport.add_child(_camera)
	_hull.roughness = 0.45
	_glass.emission_enabled = true
	_glass.emission_energy_multiplier = 0.7


## Shows a kind of ship in a colour. It builds the model again only when the kind changes.
func show_ship(kind: String, colour: Color) -> void:
	_hull.albedo_color = colour
	_glass.albedo_color = colour.lerp(Color.WHITE, 0.5)
	_glass.emission = colour.lerp(Color.WHITE, 0.3)
	if kind == _kind:
		return
	_kind = kind
	for child in _model.get_children():
		child.queue_free()
	var bounds := AABB()
	var first := true
	for part: Array in ShipKinds.parts(kind):
		var shape := MeshInstance3D.new()
		shape.mesh = part[0]
		shape.transform = part[1]
		shape.material_override = _glass if part[2] else _hull
		_model.add_child(shape)
		var box: AABB = part[1] * (part[0] as Mesh).get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	_model.position = -bounds.get_center()
	var half := bounds.size / 2.0
	_reach = Vector2(half.x, half.z).length()
	_height = bounds.size.y


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_turn += delta * TURN_SPEED
	_pivot.basis = Basis(Vector3.UP, _turn)
	_place_camera()


## Stands the camera back far enough that the ship fits as it turns, across and up, for the shape of the picture.
func _place_camera() -> void:
	var aspect := size.x / maxf(size.y, 1.0)
	var up := tan(deg_to_rad(_camera.fov) / 2.0)
	var across := up * aspect
	# Seen from a little above, the ship is as tall as its height and some of its depth.
	var tall := (_height * cos(TIP) + 2.0 * _reach * sin(TIP)) / 2.0
	var distance := maxf(tall / up, _reach / across) / FILL
	_camera.position = Vector3(0.0, sin(TIP), cos(TIP)) * distance
	_camera.basis = Basis.looking_at(-_camera.position, Vector3.UP)
