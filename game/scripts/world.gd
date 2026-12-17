class_name World
extends Node3D
## The test range: the players' ships, a bot, target drones, dust, and the grid of the noodle.
## Each step, every pilot gives a command, every body moves, every ship fires, and every bolt flies.
## Each player has their own view, on their own part of the screen. See PlayerView and Screens.

const DUST_COUNT := 3000
const OPEN_DUST_REACH := 250.0
## Where bolts leave the ship, in the ship's own directions.
const MUZZLE := Ship.MUZZLE
## How far apart along the noodle a vertical hue wall and the horizontal one after it are, in metres.
const WALL_GAP := 100.0
## How big a bot's ship is, compared with the player's ship.
## The grid takes its colours from the shader: a rainbow at rest, and the blue and red shift in flight.
const GRID_COLOUR := Color.WHITE
## Each wall is drawn twice, once by each copy of the noodle that it touches.
const GRID_STRENGTH := 0.18
## The distance between the rings of the grid, along the noodle.
const GRID_RING_SPACING := 25.0
## The length of one piece of a grid line along the noodle. Short pieces bend smoothly.
const GRID_PIECE := 10.0
## How many lines run along each wall of the noodle.
const GRID_LINES_PER_WALL := 4
## Where the first player starts in a noodle: off the centre line, where the grid lines of every copy line up.
const NOODLE_START := Vector3(7.0, 0.0, -11.0)
## How far apart along the noodle the players start.
const START_SPACING := 60.0
## The size of the minimap when it is small.
const MINIMAP_SIZE := Vector2(300.0, 210.0)
## How far a stick must move to give the first player that controller.
const STICK_TO_TAKE := 0.5
## A body that moves further than this in one step has jumped, as when it comes back, and has no motion for the shift.
const MOST_MOTION := 500.0
## How far from the black hole the players start, each from another side, facing it.
const BLACK_HOLE_START_DISTANCE := 120.0
## How far above or below the accretion disk's plane the players start, seen from the hole.
const BLACK_HOLE_START_ABOVE := deg_to_rad(20.0)
## In a ball level, ships come back and drones and dust are placed no nearer the centre than this, away from the hole.
const BALL_CLEAR_CENTRE := 40.0
## How many random places a ship that comes back tries, to find the one furthest from the other ships.
const RESPAWN_TRIES := 24

var bodies: Array[Body] = []
var ships: Array[Ship] = []
## The players' ships, in player order.
var players: Array[Ship] = []
## Each player's view, in player order.
var views: Array[PlayerView] = []
## The first player. The keyboard and mouse fly this ship.
var player: Ship:
	get:
		return players[0]
## 2 players are side by side when this is true, and stacked when it is false. Any player can change it in their menu.
var side_by_side: bool:
	get:
		return Seat.side_by_side
	set(value):
		Seat.side_by_side = value

var _bolts := Bolts.new()
var _ribbons := Ribbons.new()
var _hue_walls := HueWalls.new()
var _minimap: Minimap
var _minimap_panel := ColorRect.new()
## Everything that every view draws copies of, with how it is drawn: [source, draw distance, copy reach].
var _drawn: Array = []
var _screens := Control.new()
var _grid_material: ShaderMaterial
var _drones: Array[Drone] = []
## The ships that bots fly. See Setup.bots.
var bots: Array[Ship] = []
## The level's own number of drones, before players join.
var _level_drones := 0
## The black hole at the centre, in a level that has one.
var _black_hole: BlackHole
## In the black hole level, each ship's image that lingers at the black sphere after it goes through, by ship.
var _fall_images := {}
var _random := RandomNumberGenerator.new()


func _exit_tree() -> void:
	Sounds.stop_engines()


func _ready() -> void:
	Controls.register()
	var level := Levels.level()
	Space.size = level["size"]
	Space.ball_radius = Levels.ball_radius()
	RenderingServer.global_shader_parameter_set("noodle_size", Space.size)
	RenderingServer.global_shader_parameter_set("noodle_draw_from", Space.DRAW_FROM)
	RenderingServer.global_shader_parameter_set("noodle_draw_to", Space.DRAW_TO)
	RenderingServer.global_shader_parameter_set("noodle_grid_draw_from", Space.GRID_DRAW_FROM)
	RenderingServer.global_shader_parameter_set("noodle_grid_draw_to", Space.GRID_DRAW_TO)
	RenderingServer.global_shader_parameter_set("noodle_light_speed", Space.LIGHT_SPEED)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_random.seed = 1
	_add_screens()
	add_child(_bolts)
	_draw(_bolts.drawing)
	# Shards fade within 25 m, so their copies reach only the nearest noodles: 9 copies, not 25.
	_draw(_bolts.shard_drawing, 0.0, 1)
	add_child(_ribbons)
	_draw(_ribbons.drawing)
	_ribbons.body_destroyed.connect(_on_body_destroyed)
	if Levels.is_noodle():
		_add_hue_walls()
	_bolts.body_destroyed.connect(_on_body_destroyed)
	_bolts.body_hit.connect(_on_body_hit)
	_add_light()
	_add_dust()
	if Levels.is_noodle():
		_add_grid()
	elif Space.ball_radius > 0.0:
		_add_ball_wall()
	else:
		_add_markers()

	Space.hole_strength = BlackHole.PULL if Levels.has_black_hole() else 0.0
	Space.hole_radius = BlackHole.RADIUS
	# The benchmark can leave the hole's picture out, to compare. See Benchmark. Gravity stays.
	# For play tests, flat-hole draws a black sphere with a faint rim and no bent light, so that bent bolts are easy to see.
	var args := OS.get_cmdline_user_args()
	if Levels.has_black_hole() and "flat-hole" in args:
		_add_flat_hole()
	elif Levels.has_black_hole() and not "no-hole" in args:
		_black_hole = BlackHole.new()
		_black_hole.ships = ships
		add_child(_black_hole)

	Seat.ensure_first()
	for seat in Seat.all:
		add_player(seat)
	Input.joy_connection_changed.connect(_on_controller_connection)

	Setup.read_command_line()
	_level_drones = level["drones"]
	for i in Setup.bots:
		_add_bot()
	_retire_drones()

	if Levels.is_noodle():
		_minimap = Minimap.new(Space.size)
		_minimap_panel.add_child(_minimap)
		_minimap.show_walls(_hue_walls.walls)
	_minimap_panel.visible = _minimap != null
	_arrange_screens()


## Adds the player of seat, with their own ship and their own part of the screen. A test can give another pilot.
## Returns the new ship, or null when there are already Screens.MOST_PLAYERS players.
func add_player(seat: Seat, pilot: Pilot = null) -> Ship:
	if players.size() >= Screens.MOST_PLAYERS:
		return null
	if pilot == null:
		pilot = PlayerPilot.new(seat)
	var number := players.size()
	var start := Vector3(0.0, number * START_SPACING, 0.0)
	if Levels.is_noodle():
		start += NOODLE_START
	elif Levels.has_black_hole():
		var angle := number * TAU / Screens.MOST_PLAYERS
		# Above or below the disk's plane, in turn, so that each player sees the disk as an oval, not edge on.
		var up := BLACK_HOLE_START_ABOVE * (1.0 if number % 2 == 0 else -1.0)
		start = Vector3(sin(angle) * cos(up), sin(up), cos(angle) * cos(up)) * BLACK_HOLE_START_DISTANCE
	var ship := _add_ship(start, seat.colour_value(), Energy.hue_of(seat.colour_value()), pilot)
	ShipStats.for_player().with_handicap(seat.handicap).apply(ship)
	if Levels.has_black_hole():
		ship.basis = Basis.looking_at(-start, Vector3.UP)
	players.append(ship)
	_add_view(number, ship)
	_arrange_screens()
	_retire_drones()
	return ship


## Takes a player out of the game: player 2, 3, or 4. The players after them move up a number,
## so each view is made again for its new number.
func drop_out(number: int) -> void:
	if number <= 0 or number >= players.size():
		return
	var ship := players[number]
	var seat := (ship.pilot as PlayerPilot).seat if ship.pilot is PlayerPilot else null
	Seat.all.erase(seat)
	players.remove_at(number)
	ships.erase(ship)
	bodies.erase(ship)
	_drawn = _drawn.filter(func(drawn: Array) -> bool: return drawn[0] != ship)
	_bolts.forget(ship)
	_ribbons.forget(ship)
	if _minimap != null:
		_minimap.forget(ship)
	ship.queue_free()
	_rebuild_views()
	_retire_drones()


## Player 1 ends the match for everyone, and the game goes back to the start screen. The players stay joined.
func end_match() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://intro.tscn")


func _add_view(number: int, ship: Ship) -> PlayerView:
	var view := PlayerView.new(number, ship)
	view.add_child(view.images)
	view.menu.chosen.connect(_on_menu_chosen.bind(view))
	views.append(view)
	if _black_hole != null:
		view.see_black_hole(_black_hole.effects_for_view())
	_screens.add_child(view)
	for drawn in _drawn:
		view.draw(drawn[0], drawn[1], drawn[2])
	return view


## Makes every view again, for the players as they are numbered now. Each player keeps their view.
func _rebuild_views() -> void:
	var curves := {}
	var tracking := {}
	for view in views:
		curves[view.ship] = view.curve_target
		tracking[view.ship] = view.tracking
		_screens.remove_child(view)
		view.queue_free()
	views.clear()
	for i in players.size():
		var view := _add_view(i, players[i])
		view.curve_target = curves.get(players[i], 1.0)
		view.curve = view.curve_target
		view.use_tracking(tracking.get(players[i], false))
	_arrange_screens()


## The player whose controller is device, or -1. The keyboard and mouse belong to the first player.
func player_of_device(device: int) -> int:
	for i in players.size():
		var pilot := players[i].pilot as PlayerPilot
		if pilot != null and pilot.device == device:
			return i
	return -1


## How many drones are in the game with this many players: each extra player takes away a quarter of the level's drones,
## unless a player set the number. See Setup.drone_count().
static func drone_count(level_drones: int, player_count: int) -> int:
	return Setup.drone_count(level_drones, player_count)


## Makes as many drones as the game needs now, and retires the rest. A retired drone flies off and stays away.
func _retire_drones() -> void:
	var keep := drone_count(_level_drones, players.size())
	while _drones.size() < keep:
		_add_drone()
	for i in _drones.size():
		_drones[i].retire(i >= keep)


func _add_drone() -> void:
	var drone := Drone.new()
	drone.position = _random_drone_position()
	drone.burst.connect(_on_drone_burst)
	drone.ticked.connect(func(d: Drone) -> void: Sounds.play_at("tick", d.position, d.motion, views, d))
	drone.dinged.connect(func(d: Drone) -> void: Sounds.play_at("ding", d.position, d.motion, views, d))
	_add_body(drone)
	_drones.append(drone)


## Adds a bot. The first starts at a fixed place, and the others at random places, away from other ships.
## For tests of the black hole, "divers" makes bots dive into the hole again and again. See DiverPilot.
func _add_bot() -> void:
	var diving := Levels.has_black_hole() and "divers" in OS.get_cmdline_user_args()
	var pilot := DiverPilot.new() if diving else BotPilot.new()
	pilot.targets = ships if Setup.bots_fight else players
	var skill := Setup.skill()
	pilot.skill = skill
	var stats := ShipStats.for_bot(skill)
	if diving:
		# A diver flies as fast as a player, to fall in at any speed.
		var player := ShipStats.for_player()
		stats.max_speed = player.max_speed
		stats.max_turn_rate = player.max_turn_rate
	var start := Vector3(0.0, 90.0, 10.0) if Levels.is_noodle() else Vector3(30.0, 10.0, -80.0)
	var bot := _add_ship(start, Palette.BOT, Palette.BOT_HUE, pilot, stats.size)
	stats.apply(bot)
	if not bots.is_empty():
		bot.position = respawn_place(bot)
	bots.append(bot)


## Takes the last bot out of the game.
func _remove_bot() -> void:
	if bots.is_empty():
		return
	var bot: Ship = bots.pop_back()
	ships.erase(bot)
	bodies.erase(bot)
	_drawn = _drawn.filter(func(drawn: Array) -> bool: return drawn[0] != bot)
	_bolts.forget(bot)
	_ribbons.forget(bot)
	if _minimap != null:
		_minimap.forget(bot)
	for view in views:
		view.images.forget(bot)
	if _fall_images.has(bot):
		var image: Node3D = _fall_images[bot]
		_drawn = _drawn.filter(func(drawn: Array) -> bool: return drawn[0] != image)
		for view in views:
			view.images.forget(image)
		image.queue_free()
		_fall_images.erase(bot)
	bot.queue_free()


## The player that an input comes from: the owner of the controller, or the first player for the keyboard and mouse.
## A controller that has no player yet goes to the first player, if they have none; or A makes it a new player.
## Returns -1 when the input belongs to no player.
func _player_of_event(event: InputEvent) -> int:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return 0
	var found := player_of_device(event.device)
	if found >= 0:
		return found
	var pressed: bool = event is InputEventJoypadButton and event.pressed
	var pushed: bool = event is InputEventJoypadMotion and absf(event.axis_value) > STICK_TO_TAKE
	var first := players[0].pilot as PlayerPilot
	if first != null and first.device < 0 and (pressed or pushed):
		first.device = event.device
		return 0
	if pressed and event.button_index == JOY_BUTTON_A and players.size() < Screens.MOST_PLAYERS:
		var seat := Seat.join(event.device)
		if seat != null:
			add_player(seat)
			Sounds.play("join")
			get_viewport().set_input_as_handled()  # the A that joins does not also do something in the game
		return -1
	return -1


## Puts each player's view and the minimap in their places on the screen.
func _arrange_screens() -> void:
	var whole := get_viewport().get_visible_rect().size
	var rects := Screens.rects(views.size(), side_by_side, whole)
	for i in views.size():
		views[i].position = rects[i].position
		views[i].size = rects[i].size
		views[i].hud.set_corner(Screens.health_corner(views.size(), side_by_side, i))
	for view in views:
		view.hear_in_3d(views.size() == 1)
	var place := Screens.minimap_rect(views.size(), side_by_side, whole, MINIMAP_SIZE)
	_minimap_panel.position = place.position
	_minimap_panel.size = place.size
	if _minimap != null:
		_minimap.size = place.size


## The layer that holds every player's view, and the layer above it for the minimap.
func _add_screens() -> void:
	var screens_layer := CanvasLayer.new()
	add_child(screens_layer)
	_screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screens_layer.add_child(_screens)
	var map_layer := CanvasLayer.new()
	map_layer.layer = 2
	add_child(map_layer)
	_minimap_panel.color = Color(0.0, 0.0, 0.0, 0.45)
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_layer.add_child(_minimap_panel)
	get_viewport().size_changed.connect(_arrange_screens)


## Starts to draw copies of source in every player's view, now and for players who join later.
## A copy further than draw_distance from the player is not drawn; 0 draws every copy.
## copy_reach is how many copies of the noodle to draw on each side; -1 draws the usual number.
func _draw(source: Node3D, draw_distance := 0.0, copy_reach := -1) -> void:
	_drawn.append([source, draw_distance, copy_reach])
	for view in views:
		view.draw(source, draw_distance, copy_reach)


func _unhandled_input(event: InputEvent) -> void:
	var number := _player_of_event(event)
	if number < 0:
		return
	var view := views[number]
	if view.menu.is_open:
		if view.menu.handle(event) and is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu"):
		_open_menu(view)
	elif event.is_action_pressed("next_level"):
		_next_level()
	elif event.is_action_pressed("next_view"):
		view.next_view()
	elif event.is_action_pressed("next_layout"):
		var pilot := view.ship.pilot as PlayerPilot
		if pilot != null:
			pilot.next_layout()


## The game stops while half or more of the players have their menu open. With one player, the menu stops it.
var paused := false


## How many players have their menu open.
func menus_open() -> int:
	return views.filter(func(view: PlayerView) -> bool: return view.menu.is_open).size()


## The game stops while half or more of the players have their menu open.
static func should_pause(open_menus: int, player_count: int) -> bool:
	return player_count > 0 and open_menus * 2 >= player_count


func _physics_process(delta: float) -> void:
	var was_paused := paused
	paused = should_pause(menus_open(), players.size())
	if paused and not was_paused:
		Sounds.stop_engines()
	if not paused:
		_step_game(delta)
	_show_views(delta)


## Moves the game on by delta seconds: ships, drones, bolts, ribbons, and sounds.
func _step_game(delta: float) -> void:
	for ship in ships:
		ship.command = ship.pilot.read(ship)
	for body in bodies:
		var before := body.position
		body.step(delta)
		body.position = Space.wrap(body.position)
		_hold_in_ball(body)
		_pass_through_hole(body)
		_burn_in_disk(body, delta)
		body.motion = Space.offset(before, body.position) / delta if body.alive else Vector3.ZERO
		if body.motion.length() > MOST_MOTION:
			body.motion = Vector3.ZERO
		body.show_motion()
	for drone in _drones:
		drone.sense(ships, delta)
		for ship in ships:
			Drone.bump(ship, drone)
	_ribbons.step(delta, ships, bodies)
	_hue_walls.step(delta, ships)
	for ship in ships:
		_fire(ship, delta)
	_bolts.step(delta, bodies, [_ribbons, _hue_walls])
	var in_flight := _bolts.in_flight()
	for ship in ships:
		ship.bolts_in_flight = in_flight.get(ship, 0)
		ship.update_shield()
	Sounds.update_engines(ships, views, delta)


func _show_views(delta: float) -> void:
	var open_menus := menus_open()
	for view in views:
		_circle_while_paused(view, delta)
		view.update(0.0 if paused else delta)
		view.hud.show_status(view.ship, _seat_of(view.ship), _pause_text(open_menus) + _where_text(view))
		view.hud.show_hit_bars(delta, view.camera(), view.ship.position, view.curve)
		view.hud.show_aim(view.camera(), view.ship, view.curve, not view.is_outside() and not view.circling, view.tracking)
		if view.circling:
			view.hud.reticle.visible = false
		var pilot := view.ship.pilot as PlayerPilot
		if pilot != null:
			pilot.menu_open = view.menu.is_open
		view.hud.visible = not view.menu.is_open
		if view.menu.is_open:
			_show_menu_items(view)
	if _minimap != null:
		_minimap.show_ships(ships, players)


## While the game is paused, a player whose menu is closed turns the camera around their ship with their sticks.
## When the game goes on, the camera goes back to their own view.
const CIRCLE_SPEED := 2.0


func _circle_while_paused(view: PlayerView, delta: float) -> void:
	var circling := paused and not view.menu.is_open
	if circling and not view.circling:
		view.circle_turn = Vector2.ZERO
	view.circling = circling
	if circling:
		var turn := view.ship.pilot.read(view.ship).turn
		view.circle_turn += Vector2(turn.x, turn.y) * CIRCLE_SPEED * delta
		view.circle_turn.x = clampf(view.circle_turn.x, -1.4, 1.4)


## A line for the HUD about the pause, when any player has their menu open.
func _pause_text(open_menus: int) -> String:
	if open_menus == 0:
		return ""
	if paused:
		return "Paused: %d of %d players have the menu open\n" % [open_menus, players.size()]
	var needed := ceili(players.size() / 2.0)
	return "Menus open: %d of %d. At %d, the game pauses\n" % [open_menus, players.size(), needed]


## Nothing can leave a ball level. A body that reaches the wall stops there, and a ship loses the speed that takes it
## outward, so it slides along the wall.
func _hold_in_ball(body: Body) -> void:
	if not Space.outside_ball(body.position, body.radius):
		return
	var outward := body.position.normalized()
	body.position = Space.into_ball(body.position, body.radius)
	if body is Ship:
		var ship := body as Ship
		ship.velocity -= outward * maxf(ship.velocity.dot(outward), 0.0)
		ship.fall -= outward * maxf(ship.fall.dot(outward), 0.0)
	elif body is Drone:
		body.home = Space.into_ball(body.home, body.radius)


## The flat hole's look: black, with a faint warm rim, so that it shows against the dark.
const FLAT_HOLE_SHADER := """
shader_type spatial;
render_mode unshaded;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 8.0);
	ALBEDO = vec3(1.0, 0.55, 0.2) * rim;
}
"""


## The flat disk's look: a faint glow where the disk burns, as hot as BlackHole.disk_heat() says, seen from both sides.
const FLAT_DISK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float radius;
uniform float inner;
uniform float outer;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float r = length(local.xz) / radius;
	float edge = smoothstep(inner, inner + 0.35, r) * (1.0 - smoothstep(outer - (outer - inner) * 0.45, outer, r));
	float t = clamp(1.0 - (r - inner) / (outer - inner), 0.0, 1.0);
	float heat = r < inner || r > outer ? 0.0 : edge * (0.35 + 1.4 * t * t) / 1.75;
	ALBEDO = vec3(1.0, 0.55, 0.22) * heat * 0.7;
}
"""


## A plain black sphere with a faint rim where the black hole is, and a flat disk, with no bent light. Only for play
## tests.
func _add_flat_hole() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = BlackHole.RADIUS
	sphere.height = BlackHole.RADIUS * 2.0
	var shader := Shader.new()
	shader.code = FLAT_HOLE_SHADER
	var black := ShaderMaterial.new()
	black.shader = shader
	sphere.material = black
	var hole := MeshInstance3D.new()
	hole.mesh = sphere
	add_child(hole)
	_draw(hole)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * BlackHole.RADIUS * BlackHole.DISK_OUTER * 2.0
	var disk_shader := Shader.new()
	disk_shader.code = FLAT_DISK_SHADER
	var glow := ShaderMaterial.new()
	glow.shader = disk_shader
	glow.set_shader_parameter("radius", BlackHole.RADIUS)
	glow.set_shader_parameter("inner", BlackHole.DISK_INNER)
	glow.set_shader_parameter("outer", BlackHole.DISK_OUTER)
	plane.material = glow
	var disk := MeshInstance3D.new()
	disk.mesh = plane
	add_child(disk)
	_draw(disk)


## A ship that reaches the black sphere goes through the wormhole at the centre. See Wormhole.
func _pass_through_hole(body: Body) -> void:
	if body is Ship and body.alive and Space.in_hole(body.position):
		_ribbons.cut(body)
		_fall_images[body].start(body)
		Wormhole.pass_through(body)


## A ship that touches the accretion disk burns, more near its inside edge. A ship that it destroys counts as no kill.
func _burn_in_disk(body: Body, delta: float) -> void:
	if not (body is Ship and body.alive and Space.hole_strength > 0.0):
		return
	var heat := BlackHole.disk_heat(body.position, body.radius)
	if heat > 0.0 and body.take_damage(BlackHole.DISK_BURN * heat * delta):
		_on_body_destroyed(null, body)


## While the pilot holds fire, the ship fires a bolt each time it has reloaded.
func _fire(ship: Ship, delta: float) -> void:
	ship.reload = maxf(ship.reload - delta, 0.0)
	if not (ship.alive and ship.command.fire) or ship.reload > 0.0:
		return
	if ship.laser_range() < Ship.SPUTTER_RANGE:
		# The laser sputters: it glows softly, and throws sparks, so that the pilot sees that it goes nowhere.
		ship.sputter = 1.0
		_bolts.sparks(ship.position + ship.basis * MUZZLE * ship.size, ship.forward(), ship.velocity, ship.hue)
	if ship.laser_range() < 1.0:
		return  # with no power, there is no laser
	_bolts.fire(ship, ship.position + ship.basis * MUZZLE * ship.size)
	Sounds.play_at("laser", ship.position, ship.velocity, views, ship)
	ship.reload = 1.0 / ship.fire_rate


## Counts kills: a ship that a player destroys is a kill for them, and destroying yourself takes one away.
## A drone counts on its own.
func _on_body_destroyed(shooter: Ship, body: Body) -> void:
	if body is Ship:
		Sounds.play_at("ship_explosion", body.position, body.motion, views, body)
	if not shooter in players:
		return
	var seat := _seat_of(shooter)
	if body is Drone:
		seat.drones += 1
	elif body == shooter:
		seat.kills -= 1
	elif body is Ship:
		seat.kills += 1


## A drone bursts: it throws shards of its colour, and sounds.
func _on_drone_burst(drone: Drone) -> void:
	Sounds.play_at("drone_explosion", drone.position, drone.motion, views, drone)
	_bolts.spray(drone.position, drone.hue, drone.pieces(), Drone.SHARD_SPEED, Drone.SHARD_REACH, Drone.SHARD_DAMAGE)


## Hue walls across the noodle, for testing how ships and bolts meet energy of a colour. Each covers the middle
## half of the noodle's width. A quarter of the way around the hoop each way there is a vertical wall, and
## WALL_GAP further on, a horizontal one of the same colour: red one way, and the opposite colour the other.
func _add_hue_walls() -> void:
	add_child(_hue_walls)
	_draw(_hue_walls.drawing)
	_hue_walls.body_destroyed.connect(_on_body_destroyed)
	for way in [1.0, -1.0]:
		var hue := 0.0 if way > 0.0 else 0.5
		var y: float = way * Space.size.y / 4.0
		_hue_walls.add(y, hue, 2, 0.0, Space.size.z / 4.0)
		_hue_walls.add(y + way * WALL_GAP, hue, 0, 0.0, Space.size.x / 4.0)


## Shows the health of what a player hit, on that player's screen.
func _on_body_hit(shooter: Ship, body: Body) -> void:
	var number := players.find(shooter)
	if number >= 0 and body != shooter:
		views[number].hud.note_hit(body)


## The seat of a player's ship. A ship that has none, such as a test's, gets a seat that belongs to no one.
func _seat_of(ship: Ship) -> Seat:
	var pilot := ship.pilot as PlayerPilot
	if pilot != null:
		return pilot.seat
	if not ship.has_meta(&"seat"):
		ship.set_meta(&"seat", Seat.new())
	return ship.get_meta(&"seat")


## A place for a ship that comes back: of a few random places in the level, the one furthest from the other ships.
func respawn_place(ship: Ship) -> Vector3:
	var best := ship.home
	var best_distance := -1.0
	for i in RESPAWN_TRIES:
		var place := _random_point(OPEN_DUST_REACH * 0.5)
		var nearest := INF
		for other in ships:
			if other != ship and other.alive:
				nearest = minf(nearest, Space.offset(place, other.position).length())
		if nearest > best_distance:
			best = place
			best_distance = nearest
	return best


func _open_menu(view: PlayerView) -> void:
	var pilot := view.ship.pilot as PlayerPilot
	if pilot != null and pilot.with_keyboard:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	view.menu.open()
	_show_menu_items(view)


func _show_menu_items(view: PlayerView) -> void:
	var pilot := view.ship.pilot as PlayerPilot
	var seat := pilot.seat if pilot != null else Seat.new()
	var texts := {
		"resume": "Resume",
		"split": "Two players: %s" % ("side by side" if side_by_side else "stacked"),
		"colour": "Colour: %s" % Palette.NAMES[seat.colour],
		"layout": "Controller layout: %s" % Controls.LAYOUT_NAMES[seat.layout],
		"handicap": _handicap_text(seat.handicap),
		"bots": "Bots: %d (for everyone)" % Setup.bots,
		"drones": "%s (for everyone)" % Setup.drones_text(),
		"difficulty": "Bots: %s (for everyone)" % Setup.DIFFICULTIES[Setup.difficulty],
		"bots_fight": "Bots attack: %s (for everyone)" % ("everyone, other bots too" if Setup.bots_fight else "players"),
		"next_level": "Next level (for everyone)",
		"quit": "End the match (back to the start screen)" if view.viewer == 0 else "Drop out",
	}
	view.menu.show_items("Player %d" % (view.viewer + 1), texts, _help_text(seat))


## The controls of one player: their own controller's buttons, and the keyboard for player 1.
func _help_text(seat: Seat) -> String:
	var lines: Array[String] = []
	if seat.device >= 0:
		lines.append(Controls.controller_help(Controls.controller_kind(Input.get_joy_name(seat.device)), seat.layout))
	if seat.with_keyboard:
		lines.append(Hud.KEYBOARD_HELP)
	lines.append("In this menu: D-pad or arrows to move and change, A or Enter to choose, B or Esc to close.")
	return "\n".join(lines)


func _on_menu_chosen(item: String, direction: int, view: PlayerView) -> void:
	var number := views.find(view)
	var pilot := view.ship.pilot as PlayerPilot
	match item:
		"resume":
			view.menu.close()
		"split":
			side_by_side = not side_by_side
			_arrange_screens()
		"colour":
			if pilot != null:
				pilot.seat.colour = Seat.next_free_colour(pilot.seat.colour, direction if direction != 0 else 1)
				_paint(view.ship, pilot.seat.colour_value())
		"layout":
			if pilot != null:
				pilot.next_layout()
		"handicap":
			if pilot != null:
				pilot.seat.handicap = posmod(pilot.seat.handicap + (direction if direction != 0 else 1), ShipStats.MOST_HANDICAP + 1)
				ShipStats.for_player().with_handicap(pilot.seat.handicap).apply(view.ship)
				_show_menu_items(view)
		"bots":
			var wanted := clampi(Setup.bots + (direction if direction != 0 else 1), 0, Setup.MOST_BOTS)
			Setup.bots = wanted
			while bots.size() < wanted:
				_add_bot()
			while bots.size() > wanted:
				_remove_bot()
			_show_all_menu_items()
		"difficulty":
			Setup.difficulty = posmod(Setup.difficulty + (direction if direction != 0 else 1), Setup.DIFFICULTIES.size())
			# The bots start again with their new ships.
			for i in bots.size():
				_remove_bot()
			for i in Setup.bots:
				_add_bot()
			_show_all_menu_items()
		"bots_fight":
			Setup.bots_fight = not Setup.bots_fight
			for bot in bots:
				(bot.pilot as BotPilot).targets = ships if Setup.bots_fight else players
			_show_all_menu_items()
		"drones":
			Setup.step_drones(direction if direction != 0 else 1)
			_retire_drones()
			_show_all_menu_items()
		"next_level":
			_next_level.call_deferred()  # after the button press is fully handled, as for "quit"
		"quit":
			# Wait until the button press is fully handled: ending the match frees the world, and dropping out frees
			# this menu, which are both still in use. Doing it at once crashed the game on the Steam Deck.
			if number == 0:
				end_match.call_deferred()
			else:
				drop_out.call_deferred(number)


func _handicap_text(steps: int) -> String:
	if steps == 0:
		return "Handicap: none"
	return "Handicap: %s times the health and firepower" % String.num(ShipStats.handicap_factor(steps), 2)


## Shows the new settings in every open menu, since some settings are for everyone.
func _show_all_menu_items() -> void:
	for view in views:
		if view.menu.is_open:
			_show_menu_items(view)


func _next_level() -> void:
	Levels.next()
	get_tree().reload_current_scene()


## Gives a ship a new colour: its body, its shots, and its beacon.
func _paint(ship: Ship, colour: Color) -> void:
	ship.set_colour(colour)
	ship.set_hue(Energy.hue_of(colour))
	if ship.beacon_material != null:
		ship.beacon_material.set_shader_parameter("colour", colour)


## When a player's controller is unplugged, their menu opens, so that their ship stops until they come back or quit.
func _on_controller_connection(device: int, connected: bool) -> void:
	var number := player_of_device(device)
	if connected or number < 0 or views[number].menu.is_open:
		return
	_open_menu(views[number])


func _add_ship(at: Vector3, colour: Color, hue: float, pilot: Pilot, size := 1.0) -> Ship:
	var ship := Ship.new()
	ship.size = size
	ship.position = at
	ship.colour = colour
	ship.set_hue(hue)
	ship.pilot = pilot
	if Levels.is_noodle():
		ship.shot_range = Space.SHOT_RANGE
		# Face along the noodle, with the middle of the hoop above.
		ship.basis = Basis.looking_at(Vector3.UP, Vector3.LEFT)
	ship.add_child(pilot)
	ship.respawn_place = respawn_place.bind(ship)
	ship.afterburner_lit.connect(func() -> void: Sounds.play_at("afterburner", ship.position, ship.velocity, views, ship))
	if not pilot is BotPilot:
		_add_beacon(ship)
	_add_body(ship)
	ships.append(ship)
	if Levels.has_black_hole():
		var image := FallImage.new(ship)
		add_child(image)
		_draw(image)
		_fall_images[ship] = image
	return ship


func _add_body(body: Body) -> void:
	add_child(body)
	bodies.append(body)
	# Past the draw distance the shader has faded the body out, so its copies there are not drawn at all.
	var draw_distance := Space.DRAW_TO + body.radius if Levels.is_noodle() else 0.0
	_draw(body, draw_distance)


## A big light around a player's ship, so that the outside view can show where the player is.
func _add_beacon(ship: Ship) -> void:
	var beacon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	var size := 6.0 if Levels.is_noodle() else 3.0
	ball.radius = size
	ball.height = size * 2.0
	beacon.mesh = ball
	ship.beacon_material = Looks.glow(ship.colour, 0.8)
	beacon.material_override = ship.beacon_material
	beacon.layers = Images.OUTSIDE_ONLY_LAYER
	ship.add_child(beacon)


func _use_outside_view(view: PlayerView, outside: bool) -> void:
	view.use_outside_view(outside)


func _where_text(view: PlayerView) -> String:
	var kind := "outside" if view.is_outside() else ("tracking" if view.tracking else "cockpit")
	if Levels.is_noodle():
		kind += ", curved" if view.curve_target > 0.5 else ", flat"
	var text := "%s    View: %s" % [Levels.level()["name"], kind]
	if Levels.is_noodle():
		var around := fposmod(view.ship.position.y, Space.size.y) / Space.size.y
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
		# In a ball level, dust fills the ball up to the black sphere, so that the bent light shows it.
		var at := _random_point(OPEN_DUST_REACH, BlackHole.RADIUS * 1.5)
		specks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))

	var dust := MultiMeshInstance3D.new()
	dust.multimesh = specks
	dust.material_override = Looks.glow(Color(0.6, 0.65, 0.75))
	add_child(dust)
	# The specks in the far copies of the noodle are tiny and dim, so dust draws only the nearest copies.
	_draw(dust, 0.0, 1)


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
	_grid_material.set_shader_parameter("is_grid", true)
	grid.material_override = _grid_material
	add_child(grid)
	_draw(grid)


## One line along the whole noodle, in short pieces so that it bends smoothly.
func _add_long_line(lines: PackedVector3Array, x: float, z: float) -> void:
	var y := 0.0
	while y < Space.size.y:
		lines.append_array([Vector3(x, y, z), Vector3(x, minf(y + GRID_PIECE, Space.size.y), z)])
		y += GRID_PIECE


## The wall of a ball level. See BallWall.
func _add_ball_wall() -> void:
	var wall := MeshInstance3D.new()
	wall.mesh = BallWall.mesh(Space.ball_radius)
	_grid_material = Looks.glow(GRID_COLOUR, BallWall.STRENGTH)
	_grid_material.set_shader_parameter("is_grid", true)
	_grid_material.set_shader_parameter("ball_radius", Space.ball_radius)
	wall.material_override = _grid_material
	add_child(wall)
	_draw(wall)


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
			_draw(block)


func _random_drone_position() -> Vector3:
	if Levels.is_noodle():
		return _random_point(0.0)
	return _random_direction() * _random.randf_range(30.0, 120.0)


## A random point in the noodle. In open space, a random point in a box that reaches open_reach each way.
## In a ball level, a random point in the ball, within open_reach of the centre and at least clear from it.
func _random_point(open_reach: float, clear := BALL_CLEAR_CENTRE) -> Vector3:
	if Space.ball_radius > 0.0:
		var reach := minf(open_reach, Space.ball_radius - 5.0)
		while true:
			var inside := Vector3(_random.randf_range(-reach, reach), _random.randf_range(-reach, reach), _random.randf_range(-reach, reach))
			if inside.length() <= reach and inside.length() >= clear:
				return inside
	var point := Vector3.ZERO
	for axis in 3:
		var half := Space.size[axis] / 2.0 if Space.loops(axis) else open_reach
		point[axis] = _random.randf_range(-half, half)
	return point


func _random_direction() -> Vector3:
	var direction := Vector3(_random.randfn(), _random.randfn(), _random.randfn())
	return direction.normalized() if direction.length() > 0.001 else Vector3.FORWARD
