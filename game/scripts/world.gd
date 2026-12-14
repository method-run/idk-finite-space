class_name World
extends Node3D
## The test range: the player's ship, a bot, target drones, dust, and the grid of the noodle.
## Each step, every pilot gives a command, every body moves, every ship fires, and every bolt flies.

const DUST_COUNT := 3000
const OPEN_DUST_REACH := 250.0
## Where bolts leave the ship, in the ship's own directions.
const MUZZLE := Vector3(0.0, -0.5, -1.5)
## How far a shot goes in a noodle, in short lengths.
const SHOT_REACH := 2.5
## Seconds to change between the curved view and the flat view.
const CURVE_CHANGE_TIME := 0.8
## How big a bot's ship is, compared with the player's ship.
const BOT_SIZE := 2.5
const GRID_COLOUR := Color(0.2, 1.0, 0.4)
## Each wall is drawn twice, once by each copy of the noodle that it touches.
const GRID_STRENGTH := 0.18
## The distance between the rings of the grid, along the noodle.
const GRID_RING_SPACING := 25.0
## The length of one piece of a grid line along the noodle. Short pieces bend smoothly.
const GRID_PIECE := 10.0
## How many lines run along each wall of the noodle.
const GRID_LINES_PER_WALL := 4
## The layer of things that only the outside view shows.
const OUTSIDE_ONLY_LAYER := 2

var bodies: Array[Body] = []
var ships: Array[Ship] = []
var player: Ship

var _bolts := Bolts.new()
var _minimap: Minimap
## 1 is the curved view, 0 is the flat view. It moves toward _curve_target.
var _curve := 1.0
var _curve_target := 1.0
var _hud := Hud.new()
var _images := Images.new()
var _player_images: Images.Entry
var _cockpit_camera := Camera3D.new()
var _outside_camera := Camera3D.new()
var _grid_material: ShaderMaterial
var _drones_destroyed := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	Controls.register()
	var level := Levels.level()
	Space.size = level["size"]
	RenderingServer.global_shader_parameter_set("noodle_size", Space.size)
	RenderingServer.global_shader_parameter_set("noodle_curve", _curve)
	_random.seed = 1
	add_child(_images)
	add_child(_bolts)
	_images.add(_bolts.drawing)
	_bolts.body_destroyed.connect(_on_body_destroyed)
	_add_light()
	_add_dust()
	if Levels.is_noodle():
		_add_grid()
	else:
		_add_markers()

	# Start off the centre line, where the grid lines of every copy of the noodle line up.
	var player_start := Vector3(7.0, 0.0, -11.0) if Levels.is_noodle() else Vector3.ZERO
	player = _add_ship(player_start, Color(0.3, 0.7, 1.0), Color(0.4, 1.0, 0.5), PlayerPilot.new())
	_add_cameras()

	var bot_pilot := BotPilot.new()
	bot_pilot.target = player
	var bot_start := Vector3(0.0, 90.0, 10.0) if Levels.is_noodle() else Vector3(30.0, 10.0, -80.0)
	var bot := _add_ship(bot_start, Color(1.0, 0.25, 0.3), Color(1.0, 0.3, 0.3), bot_pilot, BOT_SIZE)
	bot.max_speed = 18.0
	bot.max_turn_rate = 1.2
	bot.damage_per_second = 0.05

	for i in level["drones"]:
		var drone := Drone.new()
		drone.position = _random_drone_position()
		_add_body(drone)

	add_child(_hud)
	if Levels.is_noodle():
		_minimap = Minimap.new(Space.size)
		_hud.add_minimap(_minimap)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_level"):
		Levels.next()
		get_tree().reload_current_scene()
	elif event.is_action_pressed("outside_view"):
		_use_outside_view(_cockpit_camera.current)
	elif event.is_action_pressed("curve_view") and Levels.is_noodle():
		_curve_target = 0.0 if _curve_target > 0.5 else 1.0


func _physics_process(delta: float) -> void:
	for ship in ships:
		ship.command = ship.pilot.read(ship)
	for body in bodies:
		body.step(delta)
		body.position = Space.wrap(body.position)
	for ship in ships:
		_fire(ship, delta)
	_bolts.step(delta, bodies)

	_curve = move_toward(_curve, _curve_target, delta / CURVE_CHANGE_TIME)
	RenderingServer.global_shader_parameter_set("noodle_curve", _curve)
	RenderingServer.global_shader_parameter_set("noodle_player", player.position)
	_images.update(player.position)
	if _outside_camera.current:
		_place_outside_camera()
	if _minimap != null:
		_minimap.show_ships(ships, player)
	_hud.show_status(player, _drones_destroyed, _where_text())


## While the pilot holds fire, the ship fires a bolt each time it has reloaded.
func _fire(ship: Ship, delta: float) -> void:
	ship.reload = maxf(ship.reload - delta, 0.0)
	if not (ship.alive and ship.command.fire) or ship.reload > 0.0:
		return
	_bolts.fire(ship, ship.position + ship.basis * MUZZLE * ship.size)
	ship.reload = 1.0 / ship.fire_rate


func _on_body_destroyed(shooter: Ship, body: Body) -> void:
	if shooter == player and body is Drone:
		_drones_destroyed += 1


func _add_ship(at: Vector3, colour: Color, shot_colour: Color, pilot: Pilot, size := 1.0) -> Ship:
	var ship := Ship.new()
	ship.size = size
	ship.position = at
	ship.colour = colour
	ship.shot_colour = shot_colour
	ship.pilot = pilot
	if Levels.is_noodle():
		# A shot reaches two and a half short lengths, where its strength is gone. See Space.shot_strength().
		ship.shot_range = Space.short_size() * SHOT_REACH
		# Face along the noodle, with the middle of the hoop above.
		ship.basis = Basis.looking_at(Vector3.UP, Vector3.LEFT)
	ship.add_child(pilot)
	var is_player := pilot is PlayerPilot
	_add_body(ship, is_player)
	ships.append(ship)
	return ship


func _add_body(body: Body, is_player := false) -> void:
	add_child(body)
	bodies.append(body)
	if is_player:
		_player_images = _images.add(body, true)
		_add_beacon(body)  # after the copies, so that only the real ship has a beacon
	else:
		_images.add(body)


## A big light around the player's ship, so that the outside view can show where the player is.
func _add_beacon(ship: Ship) -> void:
	var beacon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	var size := 6.0 if Levels.is_noodle() else 3.0
	ball.radius = size
	ball.height = size * 2.0
	beacon.mesh = ball
	beacon.material_override = Looks.glow(Color(0.3, 0.7, 1.0), 0.8)
	beacon.layers = 1 << (OUTSIDE_ONLY_LAYER - 1)
	ship.add_child(beacon)


func _add_cameras() -> void:
	_cockpit_camera.fov = 90.0
	_cockpit_camera.far = 4000.0
	_cockpit_camera.cull_mask = 1
	player.add_child(_cockpit_camera)
	_cockpit_camera.current = true

	_outside_camera.fov = 60.0
	_outside_camera.far = 40000.0
	_outside_camera.cull_mask = 1 | (1 << (OUTSIDE_ONLY_LAYER - 1))
	add_child(_outside_camera)


func _use_outside_view(outside: bool) -> void:
	_player_images.hide_nearest = not outside
	_images.only_nearest = outside
	if _grid_material != null:
		_grid_material.set_shader_parameter("strength", GRID_STRENGTH * (3.0 if outside else 1.0))
	if outside:
		_place_outside_camera()
		_outside_camera.current = true
	else:
		_cockpit_camera.current = true


## In a noodle, the outside view looks at the whole hoop from above and to one side.
## In open space, it follows behind the player's ship.
func _place_outside_camera() -> void:
	if Levels.is_noodle() and _curve > 0.5:
		var hoop_radius := Space.size.y / TAU
		var hoop_centre := player.position + Vector3(-hoop_radius, 0.0, 0.0)
		_outside_camera.position = hoop_centre + Vector3(hoop_radius * 0.6, -hoop_radius * 1.6, hoop_radius * 1.9)
		_outside_camera.look_at(hoop_centre, Vector3.RIGHT)
	else:
		var back := 160.0 if Levels.is_noodle() else 60.0
		_outside_camera.position = player.position - player.forward() * back + player.basis.y * back / 4.0
		_outside_camera.look_at(player.position, player.basis.y)


func _where_text() -> String:
	var view := "outside" if _outside_camera.current else "cockpit"
	if Levels.is_noodle():
		view += ", curved" if _curve_target > 0.5 else ", flat"
	var text := "%s    View: %s" % [Levels.level()["name"], view]
	if Levels.is_noodle():
		var around := fposmod(player.position.y, Space.size.y) / Space.size.y
		text += "    Around the hoop: %d%%" % roundi(around * 100.0)
	return text


func _add_light() -> void:
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.01, 0.01, 0.03)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.5, 0.55, 0.7)
	sky.ambient_light_energy = 0.6
	var world_environment := WorldEnvironment.new()
	world_environment.environment = sky
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	add_child(sun)


## Small fixed specks, so that the player can see their own motion.
func _add_dust() -> void:
	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.2

	var specks := MultiMesh.new()
	specks.transform_format = MultiMesh.TRANSFORM_3D
	specks.mesh = speck
	specks.instance_count = DUST_COUNT
	for i in DUST_COUNT:
		var at := _random_point(OPEN_DUST_REACH)
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))

	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	dust.material_override = Looks.glow(Color(0.6, 0.65, 0.75))
	add_child(dust)
	_images.add(dust)


## The faint green outline of the noodle: lines along the four walls, and a ring around the noodle every few metres.
func _add_grid() -> void:
	var half := Space.size / 2.0
	var lines := PackedVector3Array()

	# Lines along the noodle. The corners are on two walls, so they are drawn once.
	for i in GRID_LINES_PER_WALL:
		var across := float(i) / GRID_LINES_PER_WALL
		var x := -half.x + across * Space.size.x
		var z := -half.z + across * Space.size.z
		_add_long_line(lines, -half.x, z)
		_add_long_line(lines, half.x, -z)
		_add_long_line(lines, -x, -half.z)
		_add_long_line(lines, x, half.z)

	# Rings around the noodle, half a spacing from the start, so that the player does not start inside one.
	var corners := [
		Vector3(-half.x, 0.0, -half.z), Vector3(half.x, 0.0, -half.z),
		Vector3(half.x, 0.0, half.z), Vector3(-half.x, 0.0, half.z)]
	var y := GRID_RING_SPACING / 2.0
	while y < Space.size.y:
		for i in corners.size():
			var lift := Vector3(0.0, y, 0.0)
			lines.append_array([corners[i] + lift, corners[(i + 1) % corners.size()] + lift])
		y += GRID_RING_SPACING

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)

	var grid := MeshInstance3D.new()
	grid.mesh = mesh
	_grid_material = Looks.glow(GRID_COLOUR, GRID_STRENGTH)
	grid.material_override = _grid_material
	add_child(grid)
	_images.add(grid)


## One line along the whole noodle, in short pieces so that it bends smoothly.
func _add_long_line(lines: PackedVector3Array, x: float, z: float) -> void:
	var y := 0.0
	while y < Space.size.y:
		lines.append_array([Vector3(x, y, z), Vector3(x, minf(y + GRID_PIECE, Space.size.y), z)])
		y += GRID_PIECE


## One big block far out on each axis: red for x, green for y, blue for z. The dark block is the minus side.
## Only open space has these. In a noodle, the grid shows where you are.
func _add_markers() -> void:
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var colours := [Color.RED, Color.GREEN, Color(0.2, 0.4, 1.0)]
	for i in axes.size():
		for side: float in [1.0, -1.0]:
			var block := MeshInstance3D.new()
			var block_mesh := BoxMesh.new()
			block_mesh.size = Vector3.ONE * 12.0
			block.mesh = block_mesh
			block.material_override = Looks.solid(colours[i] if side > 0.0 else colours[i].darkened(0.6))
			block.position = axes[i] * side * 200.0
			add_child(block)
			_images.add(block)


func _random_drone_position() -> Vector3:
	if Levels.is_noodle():
		return _random_point(0.0)
	return _random_direction() * _random.randf_range(30.0, 120.0)


## A random point in the noodle. In open space, a random point in a box that reaches open_reach each way.
func _random_point(open_reach: float) -> Vector3:
	var point := Vector3.ZERO
	for axis in 3:
		var half := Space.size[axis] / 2.0 if Space.loops(axis) else open_reach
		point[axis] = _random.randf_range(-half, half)
	return point


func _random_direction() -> Vector3:
	var direction := Vector3(_random.randfn(), _random.randfn(), _random.randfn())
	return direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
