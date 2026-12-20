extends SceneTree
## Renders the tri-hump ship (ShipModel) alone, on black, from several sides, and saves a picture of each.
##
## Run from the repository root:
##   sh scripts/godot.sh --path game -s tools/ship_model_shots.gd -- <folder> [transparent]
## With "transparent", the pictures are 1920 by 1080, with no background, for drawing over.

const VIEWS := {
	"chase": Vector3(-1.2, 1.4, 4.2),
	"front": Vector3(0.0, 0.0, -6.0),
	"back": Vector3(0.0, 0.0, 6.0),
	"side": Vector3(6.0, 0.0, 0.0),
	"top": Vector3(0.0, 6.0, 0.01),
	"three_quarter_front": Vector3(3.2, 2.0, -4.2),
}

var _folder := ""
var _camera := Camera3D.new()
var _names: Array = VIEWS.keys()
var _frame := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if args.size() > 0 else "user://"
	var transparent := args.size() > 1 and args[1] == "transparent"
	root.size = Vector2i(1920, 1080) if transparent else Vector2i(1280, 720)
	root.transparent_bg = transparent
	var world := Node3D.new()
	root.add_child(world)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.02, 0.04)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.38, 0.5)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = environment
	world.add_child(surroundings)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	world.add_child(light)
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.36, 0.5, 0.85)
	hull.roughness = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.95, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.8, 1.0)
	glass.emission_energy_multiplier = 0.6
	for part: Array in ShipModel.parts(1.0):
		var shape := MeshInstance3D.new()
		shape.mesh = part[0]
		shape.transform = part[1]
		shape.material_override = glass if part[2] else hull
		world.add_child(shape)
	_camera.fov = 40.0
	world.add_child(_camera)


func _process(_delta: float) -> bool:
	# Each view gets a few frames, so that the picture is drawn before it is saved.
	var view := _frame / 4
	if view >= _names.size():
		return true
	var at: Vector3 = VIEWS[_names[view]]
	_camera.position = at
	_camera.look_at(Vector3(0.0, 0.0, -0.3), Vector3.UP if absf(at.normalized().y) < 0.99 else Vector3.FORWARD)
	if _frame % 4 == 3:
		var file := _folder.path_join("ship-model-%s.png" % _names[view])
		root.get_texture().get_image().save_png(file)
		print("saved %s" % file)
	_frame += 1
	return false
