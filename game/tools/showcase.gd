extends SceneTree
## Records short clips of a ship from a neutral camera, for art direction: the ship, its shield in front and at the
## back, its laser fire, and its ribbon. The camera is not any player's: there is no HUD, and the view is flat.
## The bot is the ship on show, and it flies a script. The one player is only there to hold the camera.
##
## Run from the repository root, with Godot's movie writer:
##   sh scripts/godot.sh --path game --write-movie <file.avi> --fixed-fps 30 -s tools/showcase.gd -- <clip>
## clip:
## - side: a camera at a fixed place, beside the ship. The ship turns slowly with its shield up, fires bursts, then
##   burns across the picture, and its ribbon fades.
## - tracking: a camera that keeps beside the ship and a little above it. The ship flies on, fires bursts, then
##   burns while it rolls, and lays a helix.
## - rear: a camera that keeps behind the ship and above it, to see the shield at the back while it burns.

const SECONDS := {"side": 9.0, "tracking": 9.0, "rear": 7.0}
const FOV := 50.0


class ScriptPilot:
	extends Pilot

	var steer: Callable

	func read(ship: Ship) -> ShipCommand:
		return steer.call(ship)


var _clip := "side"
var _world: World
var _subject: Ship
var _holder: Ship
var _start := Vector3.ZERO
var _start_basis := Basis()
var _time := 0.0
var _started := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_clip = args[0] if args.size() > 0 else "side"
	root.size = Vector2i(1280, 720)
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


func _process(delta: float) -> bool:
	if not _started:
		_set_up()
		_started = true
	_time += delta
	_hold_camera()
	return _time >= SECONDS[_clip]


func _set_up() -> void:
	if _world.game.players.is_empty():
		_world.add_player(Seat.join(-1), Pilot.new())
	_holder = _world.game.players[0]
	for ship in _world.game.ships:
		if not ship in _world.game.players:
			_subject = ship
	_start = _holder.position
	# The ship flies along the long axis. Along a short one, which loops every 80 m, a full burn meets the tip of
	# its own ribbon as it ends.
	_start_basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
	_subject.position = _start
	_subject.basis = _start_basis
	_subject.velocity = Vector3.ZERO
	# The ship on show wears the first player's colours, not the bot's grey.
	_subject.set_colour(_holder.colour)
	_subject.set_hue(_holder.hue)
	var pilot := ScriptPilot.new()
	pilot.steer = _steer
	_subject.pilot = pilot
	_subject.add_child(pilot)
	_holder.pilot = Pilot.new()
	_holder.add_child(_holder.pilot)
	# The drones go halfway around the hoop, out of the picture.
	for body in _world.game.bodies:
		if body is Drone:
			body.home = _start + Vector3(0.0, Space.size.y / 2.0, 0.0)
			body.position = body.home
	var view: PlayerView = _world.views[0]
	view.curve_target = 0.0
	view.curve = 0.0
	# The clip ignores keys and the mouse, so that a key pressed in its window, such as Esc, does not open the menu.
	_world.set_process_unhandled_input(false)
	_world.set_process_input(false)


## What the ship on show does, second by second.
func _steer(_ship: Ship) -> ShipCommand:
	var command := ShipCommand.new()
	var t := _time
	var bursts := fmod(t, 0.6) < 0.35
	match _clip:
		"side":
			if t < 1.0:
				command.turn = Vector3(0.0, 0.25, 0.0)  # turns slowly one way, then back, shield up
			elif t < 2.0:
				command.turn = Vector3(0.0, -0.25, 0.0)
			elif t < 4.0:
				command.fire = bursts
			elif t < 4.6:
				pass  # lets go: the shield comes back
			elif t < 6.4:
				command.boost = true
				command.thrust = Vector3(0.0, 0.0, -1.0)
		"tracking":
			command.thrust = Vector3(0.0, 0.0, -0.5)
			if t > 1.0 and t < 3.4:
				command.fire = bursts
			elif t > 4.0 and t < 6.4:
				command.boost = true
				command.thrust = Vector3(0.0, 0.0, -1.0)
				command.turn = Vector3(0.0, 0.0, 0.6)  # rolls: a helix
		"rear":
			command.thrust = Vector3(0.0, 0.0, -0.5)
			if t > 1.0 and t < 3.5:
				command.boost = true
				command.thrust = Vector3(0.0, 0.0, -1.0)
	return command


## Puts the camera where the clip wants it. The holder's ship goes there too, so that the picture centres on it.
func _hold_camera() -> void:
	var view: PlayerView = _world.views[0]
	view.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if view.menu.is_open:
		view.menu.close()
	_world._minimap_panel.visible = false
	var place: Vector3
	var target: Vector3
	var up := _start_basis.y  # the ship's up at the start, so that it flies across the picture
	match _clip:
		"side":
			# Beside where the ship starts, looking a little ahead of it, so the burn crosses the picture.
			target = _start + _start_basis * Vector3(0.0, 0.0, -10.0)
			place = target + _start_basis * Vector3(30.0, 4.0, 0.0)
		"tracking":
			target = _subject.position + _start_basis * Vector3(0.0, 0.0, -2.0)
			place = _subject.position + _start_basis * Vector3(20.0, 5.0, 4.0)
		"rear":
			target = _subject.position + _start_basis * Vector3(0.0, 0.0, -3.0)
			place = _subject.position + _start_basis * Vector3(8.0, 7.0, 22.0)
	_holder.position = Space.wrap(place)
	_holder.velocity = _subject.velocity if _clip != "side" else Vector3.ZERO
	_holder.basis = Basis.looking_at(target - place, up)
	_holder.health = 1.0
	_holder.visible = false  # the camera's ship, and its copies, are not in the picture
	view._cockpit_camera.transform = Transform3D(_holder.basis, _holder.position)
	view._cockpit_camera.fov = FOV
	RenderingServer.global_shader_parameter_set("noodle_player_%d" % view.viewer, _holder.position)
