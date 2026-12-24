extends SceneTree
## Checks the Gravity well, the Black hole level on one plane, in the running game without a window: its place in the
## list and the refusal online, the hole's pull, a slingshot around the hole, the wall at the disc's edge, the wormhole,
## the burning disk, bots that keep out of the disk, the shared view of the whole disc, the aim dot that follows a
## shot's bend, and that the 3D black hole level stays as it was.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
const NAME := "Gravity well"

var _failures := 0
var _world: World
var _started := false
## How many times a body, a bolt, or a ship's turn left the plane during _steps().
var _off_plane := 0


## Burns the afterburner, with the left stick along the ship's way, as a player does to slingshot around the hole.
class SlingPilot:
	extends Pilot

	func read(ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		var moving := TopDown.flat(ship.velocity + ship.fall)
		var way := moving.normalized() if moving.length() > 1.0 else ship.forward()
		command.turn.y = TopDown.turn_toward(ship, way)
		command.thrust = TopDown.thrust_along(ship, way)
		command.boost = true
		return command


## Pushes the left stick one way, and nothing else.
class StickPilot:
	extends Pilot

	var way := Vector3.ZERO

	func read(ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.thrust = TopDown.thrust_along(ship, way) if way != Vector3.ZERO else TopDown.brake(ship)
		return command


func _init() -> void:
	Levels.current = _level_named(NAME)
	# The tests add the bots that they need.
	Setup.bots = 0
	Setup.drones = 5
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks start on the first frame.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_test_the_level_keeps_the_others_in_place()
	_test_online_refuses_the_level()
	_test_players_start_around_the_hole()
	_test_the_view_shows_the_whole_disc()
	_test_the_hole_pulls()
	_test_a_slingshot_bends_the_way_and_adds_speed()
	_test_the_wall_stops_ships_and_shots()
	_test_the_hole_sends_a_ship_to_the_wall()
	_test_the_disk_burns()
	_test_the_aim_dot_follows_the_bend()
	_test_bots_keep_out_of_the_disk()
	_check(_off_plane == 0, "no ship, drone, bolt, or shard ever leaves the plane (%d times)" % _off_plane)
	_test_the_3d_black_hole_is_unchanged()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


static func _level_named(name: String) -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == name:
			return i
	return -1


## Moves the game on, and checks after each step that everything is on the plane.
func _steps(count: int) -> void:
	var game := _world.game
	for i in count:
		game.step(STEP)
		for body in game.bodies:
			if absf(body.position.y) > 0.0001:
				_off_plane += 1
			if body is Ship and (absf(body.velocity.y) > 0.0001 or body.basis.y.dot(Vector3.UP) < 0.9999):
				_off_plane += 1
		for bolt in game.bolts.bolts:
			if absf(bolt.position.y) > 0.0001 or absf(bolt.direction.y) > 0.0001:
				_off_plane += 1


func _player() -> Ship:
	return _world.game.players[0]


## Gives the first player a pilot of the test's own.
func _fly_with(pilot: Pilot) -> Ship:
	var ship := _player()
	if ship.pilot != null:
		ship.pilot.queue_free()
	ship.pilot = pilot
	ship.add_child(pilot)
	return ship


## Puts a ship still at a place, facing a way, with full health and power.
func _park(ship: Ship, at: Vector3, facing: Vector3) -> void:
	ship.position = at
	ship.basis = Basis.looking_at(facing, Vector3.UP)
	ship.velocity = Vector3.ZERO
	ship.fall = Vector3.ZERO
	ship.turn_rate = Vector3.ZERO
	ship.power = 1.0
	ship.health = 1.0


## Holds every drone still near the wall, out of the way of the ships.
func _park_the_drones() -> void:
	var drones := _world.game.drones()
	for i in drones.size():
		var drone: Drone = drones[i]
		drone.wander = 0.0
		drone.home = Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5) / drones.size()) * (Space.ball_radius - 10.0)
		drone.position = drone.home


func _test_the_level_keeps_the_others_in_place() -> void:
	_check(Levels.current >= 4, "the Gravity well comes after the other levels, so that they keep their numbers online")
	var names := Levels.ALL.slice(0, 4).map(func(level: Dictionary) -> String: return level["name"])
	_check(names == ["Noodleverse", "Mine", "Black hole", "Arena"], "the levels before it keep their places: %s" % [names])
	var level := Levels.level()
	_check(Levels.is_top_down() and Levels.has_black_hole() and GravityWell.active() and not level.get("orbiters", false),
			"it is a top-down level with the black hole, and no rocks orbit the hole")
	_check(Space.planar and Space.size == Vector3.ZERO and Space.ball_radius == 90.0,
			"it is one plane: a disc 90 m in radius, with a wall at its edge, that does not loop")
	_check(_world.game.structures.movers.is_empty(), "nothing orbits the hole")


## A command-line host starts in Levels.current, so the world refuses the level online itself.
func _test_online_refuses_the_level() -> void:
	_check(World.online_refusal() == "This level is local only", "online play refuses the Gravity well")
	var refused: World = load("res://world.tscn").instantiate()
	refused.online_words = PackedStringArray(["host", "bind=127.0.0.1", "port=45919"])
	root.add_child(refused)
	_check(refused.machine == null and refused._online_note.text == "This level is local only",
			"a host on the command line in the Gravity well says that the level is local only, and does not host")
	root.remove_child(refused)
	refused.game.free()
	refused.free()


## Players start spread around the hole, as in 3D, each facing it. Drones keep clear of where players start.
func _test_players_start_around_the_hole() -> void:
	var starts: Array[Vector3] = []
	for number in 4:
		starts.append(TopDown.start_of(number))
	_check(starts.all(func(start: Vector3) -> bool: return absf(start.length() - 72.0) < 0.01 and start.y == 0.0),
			"players start 72 m from the hole, on the plane")
	_check(starts[0].dot(starts[1]) < 0.0 and starts[0].x < 0.0 and starts[0].z < 0.0,
			"player 1 starts at the top left, and player 2 across the hole from them")
	var ship := _player()
	_check(ship.position.distance_to(starts[0]) < 1.0 and ship.forward().dot(-starts[0].normalized()) > 0.99,
			"player 1 starts at their place, facing the hole")
	_check(ship.shot_range == 190.0, "a shot flies 190 m, a little more than the disc is wide: %.0f m" % ship.shot_range)
	var near := _world.game.drones().filter(func(drone: Drone) -> bool: return not GravityWell.clear_of_starts(drone.home, 20.0))
	_check(_world.game.drones().size() == 5 and near.is_empty(), "the 5 drones keep clear of where players start")
	var in_disk := _world.game.drones().filter(func(drone: Drone) -> bool: return drone.home.length() < GravityWell.CLEAR)
	_check(in_disk.is_empty(), "no drone floats in the hole's disk")


func _test_the_view_shows_the_whole_disc() -> void:
	var shared := _world._top_down
	_check(shared is WellView and shared.get_parent() == _world._screens, "the Gravity well has one view of its own, which every player shares")
	_check(shared.camera.projection == Camera3D.PROJECTION_ORTHOGONAL and shared.camera.global_basis.z.dot(Vector3.UP) > 0.999,
			"the shared camera looks straight down, without perspective")
	# The screen without a window is square, so the disc fills it.
	var screen := Rect2(Vector2.ZERO, shared._viewport.get_visible_rect().size)
	var middle := shared.point_on_plane(screen.get_center())
	var edges := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK].map(
			func(way: Vector3) -> Vector2: return shared.on_view(way * Space.ball_radius))
	_check(middle.length() < 0.5 and edges.all(func(at: Vector2) -> bool: return screen.has_point(at)),
			"the screen shows the whole disc, with the hole in the middle: %s" % [edges])
	var wall_pixels := (edges[0] as Vector2).x - (edges[1] as Vector2).x
	_check(wall_pixels > screen.size.x * 0.9, "the disc fills the screen, with a little room past the wall: %.0f of %.0f pixels" % [wall_pixels, screen.size.x])
	_check(_world._black_hole == null, "the 3D hole's picture, which needs perspective, is not drawn")
	var shaders := shared.get_children().filter(func(node: Node) -> bool:
		return node is MeshInstance3D and node.material_override is ShaderMaterial).map(
		func(node: MeshInstance3D) -> String: return node.material_override.shader.resource_path.get_file())
	_check("well_hole.gdshader" in shaders and "well_wall.gdshader" in shaders, "the view draws the hole flat, and the wall: %s" % [shaders])
	_check(_world._grid_material == null, "the 3D ball's wall is not drawn")


## The same pull as the 3D level: a ship that holds still falls toward the hole.
func _test_the_hole_pulls() -> void:
	_check(Space.hole_strength == BlackHole.PULL and Space.hole_radius == BlackHole.RADIUS, "the hole pulls as hard as in 3D")
	var pull := Space.pull(Vector3(30.0, 0.0, 0.0))
	_check(absf(pull.x + BlackHole.PULL / 900.0) < 0.01 and pull.y == 0.0, "30 m out, the pull is %.1f m/s² toward the hole" % -pull.x)
	_park_the_drones()
	var ship := _fly_with(StickPilot.new())
	_park(ship, Vector3(-60.0, 0.0, 0.0), Vector3.FORWARD)
	_steps(60)
	_check(ship.fall.x > 4.0 and ship.position.x > -60.0 and ship.velocity.length() < 1.0,
			"a ship that brakes still falls toward the hole: it falls at %.1f m/s" % ship.fall.x)


## A player burns the afterburner toward a point beside the hole, and steers along their way. The pull bends the way
## around the hole, and adds speed. Without the hole, the same flight goes straight.
func _test_a_slingshot_bends_the_way_and_adds_speed() -> void:
	var ship := _fly_with(SlingPilot.new())
	# 75 m out, toward a point beside the hole.
	var start := Vector3(-75.0, 0.0, 0.0)
	var aim := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(45.0))
	var bend := _sling(ship, start, aim)
	_check(bend["turned"] > 75.0 and bend["turned"] < 180.0,
			"the hole bends the slingshot's way by %.0f degrees in 2 seconds, around the hole" % bend["turned"])
	_check(bend["nearest"] > 35.0, "the slingshot stays outside the hot part of the disk: %.0f m from the hole" % bend["nearest"])
	_check(bend["fastest"] > ship.max_speed * ship.boost_speed + 5.0,
			"the hole adds speed: %.0f m/s, more than the afterburner's %.0f m/s" % [bend["fastest"], ship.max_speed * ship.boost_speed])
	_check(not bend["fell_in"] and ship.alive, "the ship does not fall in")
	# Without the hole, the ship meets the wall after about a second and a half.
	Space.hole_strength = 0.0
	var straight := _sling(ship, start, aim, 60)
	Space.hole_strength = BlackHole.PULL
	_check(straight["turned"] < 5.0, "without the hole, the same flight goes straight: it turns %.0f degrees" % straight["turned"])


## Flies a ship from a place, along a way, for steps steps: 2 seconds if not given. First the ship holds still there
## until its afterburner burns, so that each flight starts the same. Returns how far its way turned, in degrees, how
## near the hole it came, its fastest speed, and whether it fell in.
func _sling(ship: Ship, start: Vector3, way: Vector3, steps := 120) -> Dictionary:
	ship.boosting = false
	ship.exhausted = false
	for i in 30:
		_park(ship, start, way)
		_steps(1)
	_check(ship.boosting, "the afterburner burns before the flight")
	_park(ship, start, way)
	var fell_in := [false]
	var on_pass := func(passing: Ship) -> void: fell_in[0] = fell_in[0] or passing == ship
	_world.game.passing_wormhole.connect(on_pass)
	var nearest := INF
	var fastest := 0.0
	for i in steps:
		_steps(1)
		ship.health = 1.0
		nearest = minf(nearest, ship.position.length())
		fastest = maxf(fastest, (ship.velocity + ship.fall).length())
	_world.game.passing_wormhole.disconnect(on_pass)
	var moving := TopDown.flat(ship.velocity + ship.fall)
	return {"turned": rad_to_deg(way.angle_to(moving)), "nearest": nearest, "fastest": fastest, "fell_in": fell_in[0]}


## The disc's edge is a wall, as the 3D ball's is: nothing passes it, and nothing loops to the other side.
func _test_the_wall_stops_ships_and_shots() -> void:
	var pilot := StickPilot.new()
	var ship := _fly_with(pilot)
	_park(ship, Vector3(0.0, 0.0, -70.0), Vector3.FORWARD)
	pilot.way = Vector3.FORWARD
	_steps(90)
	var reach := Space.ball_radius - ship.radius
	_check(ship.position.length() <= reach + 0.01 and ship.position.z < -reach + 1.0,
			"a ship that flies at the wall stops there: %.1f m from the hole" % ship.position.length())
	_check(ship.velocity.dot(Vector3.FORWARD) < 0.5, "it loses the speed that takes it out: %.1f m/s" % ship.velocity.dot(Vector3.FORWARD))
	pilot.way = Vector3.ZERO
	var bolts := _world.game.bolts
	bolts.bolts.clear()
	_park(ship, Vector3(0.0, 0.0, -60.0), Vector3.FORWARD)
	bolts.fire(ship, ship.position)
	var furthest := 0.0
	for i in 30:
		_steps(1)
		for bolt in bolts.bolts:
			if bolt.shooter == ship:
				furthest = maxf(furthest, bolt.position.length())
	_check(furthest > 80.0 and furthest <= Space.ball_radius and not bolts.bolts.any(func(bolt: Bolts.Bolt) -> bool: return bolt.shooter == ship),
			"a shot at the wall stops there: the furthest it got was %.1f m from the hole" % furthest)


## The black sphere is the 3D level's wormhole. The ship comes out near the wall on the side it was heading for, and
## heads back toward the hole. Its pilot's controls and the shared picture do not flip. It comes out no faster than a
## player's top speed, so that its brakes stop it before the hole's disk.
func _test_the_hole_sends_a_ship_to_the_wall() -> void:
	var pilot := StickPilot.new()
	var ship := _fly_with(pilot)
	_park(ship, Vector3(-25.0, 0.0, 0.0), Vector3.RIGHT)
	pilot.way = Vector3.RIGHT
	var passes: Array[Vector3] = []
	var on_pass := func(passing: Ship) -> void:
		if passing == ship:
			passes.append(Wormhole.exit_of(passing))
	_world.game.passing_wormhole.connect(on_pass)
	var came_out := Vector3.ZERO
	var speed := 0.0
	for i in 60:
		_steps(1)
		ship.health = 1.0
		if passes.size() == 1 and came_out == Vector3.ZERO:
			came_out = ship.position
			speed = ship.velocity.length()
			pilot.way = Vector3.ZERO
	_world.game.passing_wormhole.disconnect(on_pass)
	_check(passes.size() == 1 and ship.alive, "a ship that flies into the black sphere goes through the wormhole, and lives")
	_check(came_out.x > Space.ball_radius - Wormhole.EXIT_INSIDE - 5.0 and absf(came_out.z) < 3.0,
			"it comes out near the wall, on the side that it was heading for: at %s" % came_out)
	_check(not passes.is_empty() and passes[0].distance_to(came_out) < 3.0, "the view's ring opens where it comes out")
	_check(ship.forward().x < -0.9 and (ship.velocity + ship.fall).x < 0.0, "it faces and moves back toward the hole")
	_check(speed > 30.0 and speed <= Wormhole.EXIT_FASTEST_ON_PLANE + 0.01, "it comes out at %.0f m/s, no faster than a player's top speed" % speed)
	_check(not ship.mirrored, "the shared picture can not flip, so the ship's picture and controls do not flip")
	_world._draw_views(STEP)
	var rings: Array = (_world._top_down as WellView)._rings.rings
	_check(rings.size() >= 2, "a ring closes at the hole and another opens at the wall")
	var nearest := INF
	for i in 90:
		_steps(1)
		nearest = minf(nearest, ship.position.length())
	_check(nearest > BlackHole.RADIUS * BlackHole.disk_outer(), "its brakes stop it before the hole's disk: it comes %.0f m from the hole" % nearest)


## Every ship is on the accretion disk's plane, so a ship in the disk burns, as in 3D, and one that stays there burns
## up. Outside it, nothing burns.
func _test_the_disk_burns() -> void:
	var ship := _fly_with(StickPilot.new())
	# The disk ends 31 m out, nearer than in 3D, where it ends 42 m out.
	for place: Array in [[20.0, true], [35.0, false], [50.0, false]]:
		_park(ship, Vector3(place[0], 0.0, 0.0), Vector3.FORWARD)
		_world.game.step(STEP * 10.0)
		var burned := ship.health < 1.0
		_check(burned == place[1], "%.0f m from the hole, a ship %s: health %.2f" % [place[0], "burns" if place[1] else "does not burn", ship.health])
		ship.health = 1.0
	# The hole's danger: a ship that stays near the inside of the disk burns up in a second or two. It counts as no
	# kill. It comes back clear of the disk.
	var shooters := []
	var on_destroyed := func(shooter: Ship, body: Body) -> void:
		if body == ship:
			shooters.append(shooter)
	_world.game.body_destroyed.connect(on_destroyed)
	var kills := _world.game.seat_of(ship).kills
	var held := 0
	while ship.alive and held < 180:
		ship.position = Vector3(0.0, 0.0, 17.0)
		ship.velocity = Vector3.ZERO
		ship.fall = Vector3.ZERO
		_steps(1)
		held += 1
	_world.game.body_destroyed.disconnect(on_destroyed)
	_check(not ship.alive and held <= 120, "a ship held 17 m from the hole burns up in %.1f seconds" % (held * STEP))
	_check(shooters == [null] and _world.game.seat_of(ship).kills == kills, "the burn counts as no kill")
	var back := _world.game.respawn_place(ship)
	_check(back.length() >= GravityWell.CLEAR and back.length() <= Space.ball_radius, "it comes back clear of the disk: %.0f m from the hole" % back.length())
	ship.come_back()
	_park(ship, Vector3(0.0, 0.0, 70.0), Vector3.FORWARD)


## The aim dot shows where the shot ends: it follows the bend around the hole, and stops at the wall.
func _test_the_aim_dot_follows_the_bend() -> void:
	var shared := _world._top_down as WellView
	var ship := _fly_with(StickPilot.new())
	var bodies: Array[Body] = []
	# Past the hole, 25 m to its side: the shot bends toward the hole.
	_park(ship, Vector3(-70.0, 0.0, -25.0), Vector3.RIGHT)
	var end := WellView.shot_end(ship, bodies)
	_check(end.length() <= Space.ball_radius + 0.01 and end.z > -20.0,
			"a shot that passes the hole bends toward it, and ends at the wall: at %s" % end)
	_park(ship, Vector3(-70.0, 0.0, 0.0), Vector3.RIGHT)
	end = WellView.shot_end(ship, bodies)
	_check(end.length() < Space.hole_radius + 0.5, "a shot at the hole ends in the black sphere: at %s" % end)
	_park(ship, Vector3(0.0, 0.0, -70.0), Vector3.FORWARD)
	end = WellView.shot_end(ship, bodies)
	_check(absf(end.length() - Space.ball_radius) < 0.5, "a shot at the wall ends at the wall: at %s" % end)
	_world._draw_views(STEP)
	var dot: TopDownView.AimDot = shared._dots.get(ship)
	_check(dot != null and dot.position.distance_to(shared.on_view(WellView.shot_end(ship, _world.game.bodies))) < 1.0,
			"player 1's aim dot shows where their shot ends")


## Bots that fight everyone, at every difficulty, keep out of the hole's disk, and fight.
func _test_bots_keep_out_of_the_disk() -> void:
	var game := _world.game
	var ship := _fly_with(StickPilot.new())
	_park(ship, Vector3(0.0, 0.0, 70.0), Vector3.FORWARD)
	game.set_bots_fight(true)
	game.set_bot_count(4)
	_check(game.bots.all(func(bot: Ship) -> bool: return bot.pilot is PlanarBotPilot), "bots in the Gravity well fly on the plane")
	_check(game.bots.all(func(bot: Ship) -> bool: return bot.position.length() >= GravityWell.CLEAR - 0.01),
			"bots start out of the hole's disk")
	var passes := [0]
	game.passing_wormhole.connect(func(passing: Ship) -> void:
		if passing in game.bots:
			passes[0] += 1)
	var shots := [0]
	game.fired.connect(func(firing: Ship) -> void:
		if firing in game.bots:
			shots[0] += 1)
	var in_disk := 0
	var nearest := INF
	# A minute of play, with the bots at the easiest and the hardest difficulty.
	for difficulty in [0, Setup.DIFFICULTIES.size() - 1]:
		game.set_difficulty(difficulty)
		for i in 1800:
			_steps(1)
			# The player keeps still, out of the disk, so that the bots fight each other and the player there.
			ship.position = Vector3(0.0, 0.0, 70.0)
			ship.velocity = Vector3.ZERO
			ship.fall = Vector3.ZERO
			for bot in game.bots:
				if bot.alive:
					nearest = minf(nearest, bot.position.length())
					if bot.position.length() < BlackHole.RADIUS * BlackHole.disk_outer():
						in_disk += 1
	_check(passes[0] == 0, "no bot falls into the hole in a minute of play (%d times)" % passes[0])
	_check(in_disk < 60, "bots spend little time in the disk: %d bot steps, the nearest %.0f m from the hole" % [in_disk, nearest])
	_check(shots[0] > 20, "the bots fight: %d shots" % shots[0])
	game.set_bot_count(0)


## The 3D black hole level keeps its rules: a ball with orbiting rocks, and the mirror after a pass, at the same speed.
## The benchmark still runs in it.
func _test_the_3d_black_hole_is_unchanged() -> void:
	var black_hole: Dictionary = Levels.ALL[_level_named("Black hole")]
	_check(black_hole["ball_radius"] == 250.0 and black_hole.get("orbiters", false) and not black_hole.get("top_down", false),
			"the Black hole level is still a 3D ball, 250 m in radius, with rocks that orbit the hole")
	Space.planar = false
	Space.ball_radius = 250.0
	var state := ShipState.new()
	state.position = Vector3(5.0, 0.0, 0.0)
	state.velocity = Vector3(100.0, 0.0, 0.0)
	Wormhole.pass_through(state)
	_check(state.mirrored and state.position.x > 200.0 and absf(state.velocity.length() - Wormhole.EXIT_FASTEST) < 0.01,
			"in 3D, a ship still comes out mirrored, at up to %.0f m/s" % Wormhole.EXIT_FASTEST)
	_check(Benchmark.level() == _level_named("Black hole"), "the benchmark still runs in the 3D black hole level")
