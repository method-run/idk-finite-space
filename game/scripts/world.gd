class_name World
extends Node3D
## The test range: the player's ship, a bot, target drones, and dust.
## Each step, every pilot gives a command, every body moves, and every beam fires.

const DRONE_COUNT := 8
const DUST_COUNT := 4000
const DUST_REACH := 250.0
## Where the beam leaves the ship, in the ship's own directions.
const MUZZLE := Vector3(0.0, -0.5, -1.5)

var bodies: Array[Body] = []
var ships: Array[Ship] = []
var player: Ship

var _beams := {}
var _hud := Hud.new()
var _drones_destroyed := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	Controls.register()
	_random.seed = 1
	_add_light()
	_add_dust()
	_add_markers()

	player = _add_ship(Vector3.ZERO, Color(0.3, 0.7, 1.0), PlayerPilot.new())
	var camera := Camera3D.new()
	camera.fov = 90.0
	camera.far = 2000.0
	player.add_child(camera)

	var bot_pilot := BotPilot.new()
	bot_pilot.target = player
	var bot := _add_ship(Vector3(30.0, 10.0, -80.0), Color(1.0, 0.25, 0.3), bot_pilot)
	bot.max_speed = 18.0
	bot.max_turn_rate = 1.2
	bot.beam_damage_per_second = 0.05
	bot.beam_colour = Color(1.0, 0.3, 0.3)
	_beams[bot].material_override.albedo_color = bot.beam_colour

	for i in DRONE_COUNT:
		var drone := Drone.new()
		drone.position = _random_direction() * _random.randf_range(30.0, 120.0)
		_add_body(drone)

	add_child(_hud)


func _physics_process(delta: float) -> void:
	for ship in ships:
		ship.command = ship.pilot.read(ship)
	for body in bodies:
		body.step(delta)
	for ship in ships:
		_fire_beam(ship, delta)
	_hud.show_status(player, _drones_destroyed)


func _fire_beam(ship: Ship, delta: float) -> void:
	var beam: Beam = _beams[ship]
	if not (ship.alive and ship.command.fire):
		beam.visible = false
		return
	var hit := Space.first_hit(ship.position, ship.forward(), ship.beam_range, bodies, ship)
	if hit.body != null:
		var destroyed := hit.body.take_damage(ship.beam_damage_per_second * delta)
		if destroyed and ship == player and hit.body is Drone:
			_drones_destroyed += 1
	beam.show_between(ship.position + ship.basis * MUZZLE, ship.position + ship.forward() * hit.distance)


func _add_ship(at: Vector3, colour: Color, pilot: Pilot) -> Ship:
	var ship := Ship.new()
	ship.position = at
	ship.colour = colour
	ship.pilot = pilot
	ship.first_person = pilot is PlayerPilot
	ship.add_child(pilot)
	_add_body(ship)
	ships.append(ship)
	var beam := Beam.new(ship.beam_colour)
	add_child(beam)
	_beams[ship] = beam
	return ship


func _add_body(body: Body) -> void:
	add_child(body)
	bodies.append(body)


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
	var speck_material := StandardMaterial3D.new()
	speck_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck_material.albedo_color = Color(0.6, 0.65, 0.75)
	speck.material = speck_material

	var specks := MultiMesh.new()
	specks.transform_format = MultiMesh.TRANSFORM_3D
	specks.mesh = speck
	specks.instance_count = DUST_COUNT
	for i in DUST_COUNT:
		var at := Vector3(
			_random.randf_range(-DUST_REACH, DUST_REACH),
			_random.randf_range(-DUST_REACH, DUST_REACH),
			_random.randf_range(-DUST_REACH, DUST_REACH))
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))

	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	add_child(dust)


## One big block far out on each axis: red for x, green for y, blue for z. The dark block is the minus side.
func _add_markers() -> void:
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var colours := [Color.RED, Color.GREEN, Color(0.2, 0.4, 1.0)]
	for i in axes.size():
		for side: float in [1.0, -1.0]:
			var block := MeshInstance3D.new()
			var block_mesh := BoxMesh.new()
			block_mesh.size = Vector3.ONE * 12.0
			block.mesh = block_mesh
			var block_material := StandardMaterial3D.new()
			block_material.albedo_color = colours[i] if side > 0.0 else colours[i].darkened(0.6)
			block.material_override = block_material
			block.position = axes[i] * side * 200.0
			add_child(block)


func _random_direction() -> Vector3:
	var direction := Vector3(_random.randfn(), _random.randfn(), _random.randfn())
	return direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
