extends SceneTree
## Checks the Strip, the top-down level that is one long, narrow strip, shown as diagonal bands: its place in the list,
## its shape, the side edges, the screen's loop from one band to the next, the sticks, the view, and the portals.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## The controller that the tests push.
const PAD := 3

var _failures := 0
var _world: World
var _started := false


func _init() -> void:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == "Strip":
			Levels.current = i
	Setup.bots = 0
	Setup.drones = 1
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks start on the first frame.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_test_the_strip_is_the_last_level()
	_test_the_shape_of_the_strip()
	_test_players_start_along_the_strip()
	_test_the_side_edges_loop()
	_test_the_screen_loops_onto_the_next_band()
	_test_the_view_shows_bands_and_void()
	_test_the_sticks_move_in_screen_ways()
	_test_a_ship_goes_through_a_portal()
	_test_a_portal_stops_shots()
	_test_rocks_sit_on_the_side_edge()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _steps(count: int) -> void:
	for i in count:
		_world.game.step(STEP)


func _player() -> Ship:
	return _world.game.players[0]


func _pilot() -> TwinStickPilot:
	return _player().pilot as TwinStickPilot


## Puts a ship still at a place, facing a way.
func _park(ship: Ship, at: Vector3, facing: Vector3) -> void:
	ship.position = at
	ship.basis = Basis.looking_at(facing, Vector3.UP)
	ship.velocity = Vector3.ZERO
	ship.turn_rate = Vector3.ZERO
	ship.power = 1.0


## Pushes a stick of the test's controller, as Godot sees it.
func _push(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = PAD
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _let_go() -> void:
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_push(axis, 0.0)


## Holds the drone still, out of the way of the ships.
func _park_the_drone() -> void:
	for drone: Drone in _world.game.drones():
		drone.wander = 0.0
		drone.home = Vector3(Strip.length() * 0.4, 0.0, 0.0)
		drone.position = drone.home


func _strand_of(ship: Ship) -> Ribbons.Strand:
	var found: Ribbons.Strand = null
	for strand in _world.game.ribbons.strands:
		if strand.ship == ship:
			found = strand
	return found


func _test_the_strip_is_the_last_level() -> void:
	_check(Levels.current == 4 and Levels.current == Levels.ALL.size() - 1 and Levels.is_top_down() and Strip.active(),
			"the Strip is the last level, after the Arena, so that the other levels keep their numbers online")
	_check(World.online_refusal() == "This level is local only", "online play refuses the Strip, as it does the Arena")
	Levels.current = 3
	_check(not Strip.active(), "the Arena is not a strip")
	Levels.current = 4


func _test_the_shape_of_the_strip() -> void:
	_check(Space.planar and is_equal_approx(Space.size.x, Strip.length()) and Space.size.z == Strip.WIDTH,
			"the strip is one plane, %.1f m long and %.0f m wide, that loops both ways" % [Space.size.x, Space.size.z])
	_check(is_equal_approx(Levels.level()["size"].x, Strip.length()) or absf(Levels.level()["size"].x - Strip.length()) < 0.001,
			"the level's own length matches the strip's way across the screen")
	var screen_way := Strip.to_screen(Vector3(Strip.length(), 0.0, 0.0))
	_check(screen_way.distance_to(Vector2(Strip.SCREEN.x, Strip.SCREEN.y * 2.0)) < 0.01,
			"the strip runs one screen across and two screens down, so that its end meets its start: %s" % screen_way)
	var degrees := rad_to_deg(Strip.angle())
	_check(degrees > 40.0 and degrees < 55.0, "the bands run diagonally, down and to the right: %.1f°" % degrees)
	var void_width := Strip.band_spacing() - Strip.WIDTH
	_check(void_width > 15.0 and void_width < Strip.WIDTH / 2.0,
			"there is void between the bands, less than half as wide as a band: %.1f m" % void_width)


func _test_players_start_along_the_strip() -> void:
	var first := Strip.start_of(0)
	var second := Strip.start_of(1)
	_check(absf(Space.offset(first, second).x) > Strip.length() * 0.49, "players 1 and 2 start half the strip apart")
	var places: Array[float] = []
	for i in 4:
		places.append(Strip.start_of(i).x)
	places.sort()
	var even := true
	for i in 3:
		even = even and absf(places[i + 1] - places[i] - Strip.length() / 4.0) < 0.01
	_check(even, "4 players start a quarter of the strip apart: %s" % [places])
	for start: Vector3 in [first, second]:
		_check(not _world.game.portals.covers(start), "no player starts in a portal")


func _test_the_side_edges_loop() -> void:
	_park_the_drone()
	var ship := _player()
	_park(ship, Vector3(-20.0, 0.0, Strip.WIDTH / 2.0 - 0.5), Vector3.RIGHT)
	ship.velocity = Vector3(0.0, 0.0, 30.0)
	_steps(3)
	_check(ship.position.z < -Strip.WIDTH / 2.0 + 2.0 and absf(ship.position.x + 20.0) < 0.5,
			"a ship that leaves the strip's side edge comes back at the other side edge, at the same place along it: %s" % ship.position)
	_park(ship, Vector3(-20.0, 0.0, 0.0), Vector3.RIGHT)
	_steps(1)


## A ship that leaves the right edge of the screen comes back at the left edge, on the next band down. The screen's
## loop is a step of one screen across, and on the strip that step is a way along it and across it, to another band.
func _test_the_screen_loops_onto_the_next_band() -> void:
	var view := _world._top_down as StripView
	# A point on the middle line of the strip, and the point a little further along it.
	var here := Vector3(30.0, 0.0, 0.0)
	var on := Vector3(31.0, 0.0, 0.0)
	var same := view.on_view(here).distance_to(view.on_view(Vector3(here.x + Strip.length(), 0.0, 0.0)))
	_check(same < 0.5, "the strip's end meets its start on the screen")
	# Along the strip, the screen's own loop: a point at the right edge of the screen shows again at the left edge.
	var right_edge := Vector2(Strip.SCREEN.x / 2.0, 0.0)
	var past := Vector2(-Strip.SCREEN.x / 2.0 + 1.0, 0.0)
	var a: Variant = view.strip_point_at(view._middle + right_edge * view._scale)
	var b: Variant = view.strip_point_at(view._middle + (right_edge + Vector2(1.0, 0.0) - Vector2(Strip.SCREEN.x, 0.0)) * view._scale)
	_check(a != null and b != null and Space.offset(a, b).distance_to(Strip.from_screen(Vector2(1.0, 0.0))) < 0.05,
			"the left edge of the screen goes on from its right edge, on the next band: %s, %s" % [a, b])
	var top: Variant = view.strip_point_at(view._middle + Vector2(0.0, Strip.SCREEN.y / 2.0 - 0.5) * view._scale)
	var bottom: Variant = view.strip_point_at(view._middle + Vector2(0.0, -Strip.SCREEN.y / 2.0 + 0.5) * view._scale)
	_check(top == null or (bottom != null and Space.offset(top, bottom).distance_to(Strip.from_screen(Vector2(0.0, 1.0))) < 0.05),
			"the top edge of the screen goes on from its bottom edge")
	_check(past.x < 0.0 and view.screen_offset(here, on).distance_to(Strip.to_screen(on - here) * view._scale) < 0.01,
			"a short way on the strip shows as the same way on the screen, turned")


func _test_the_view_shows_bands_and_void() -> void:
	var view := _world._top_down as StripView
	_check(view != null and view._viewport.disable_3d and view.camera.get_viewport() == view._strip_viewport,
			"the Strip has one shared view, which draws the strip into its own picture and lays it down as bands")
	var shown := view._viewport.get_visible_rect().size
	var copies := Strip.copies_in(shown / view._scale)
	_check(copies.size() >= 2, "the screen shows the strip as more than one band: %d" % copies.size())
	var void_point := view._middle + Vector2.DOWN.rotated(Strip.angle()) * (Strip.band_spacing() / 2.0) * view._scale
	_check(view.strip_point_at(void_point) == null, "between two bands is void, which is not on the strip")
	var on_strip := Vector3(12.0, 0.0, 5.0)
	var found: Variant = view.strip_point_at(view.on_view(on_strip))
	_check(found != null and Space.offset(found, on_strip).length() < 0.05, "a point on the strip shows where the view says")
	var expected := Vector2i((Vector2(Strip.length(), Strip.WIDTH) + Vector2.ONE * 2.0 * StripView.MARGIN) * view._scale
			* Screens.pixel_scale(view) * StripView.OVERSAMPLE)
	_check(view._strip_viewport.size == expected, "the strip's picture is as sharp as the screen: %s" % view._strip_viewport.size)


func _test_the_sticks_move_in_screen_ways() -> void:
	var ship := _player()
	_pilot().device = PAD
	_park(ship, Vector3(-40.0, 0.0, 0.0), Vector3.RIGHT)
	_push(JOY_AXIS_LEFT_X, 1.0)
	_steps(60)
	var on_screen := Strip.to_screen(ship.velocity).normalized()
	_check(on_screen.dot(Vector2.RIGHT) > 0.99, "the left stick moves the ship to the right of the screen: %s" % on_screen)
	_push(JOY_AXIS_LEFT_X, 0.0)
	_push(JOY_AXIS_RIGHT_Y, -0.5)
	_steps(30)
	var facing := Strip.to_screen(ship.forward()).normalized()
	_check(facing.dot(Vector2.UP) > 0.99, "the right stick turns the ship to face the top of the screen: %s" % facing)
	_let_go()
	_steps(60)
	_pilot().device = -1


func _test_a_ship_goes_through_a_portal() -> void:
	var game := _world.game
	var pair: Dictionary = game.portals.pairs[0]
	var ship := _player()
	_park(ship, Space.wrap(pair["a"] + Vector3(-25.0, 0.0, 0.0)), Vector3.RIGHT)
	_pilot().device = PAD
	# The left stick pushes along the strip, toward the portal, on the afterburner.
	var toward := Strip.to_screen(Vector3.RIGHT)
	_push(JOY_AXIS_LEFT_X, toward.x)
	_push(JOY_AXIS_LEFT_Y, toward.y)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	var before: Ribbons.Strand = null
	var came_out := false
	for i in 90:
		_steps(1)
		if Space.offset(pair["a"], ship.position).length() < 15.0 and before == null:
			before = _strand_of(ship)
		if Space.offset(pair["b"], ship.position).length() < 10.0:
			came_out = true
			break
	var from_b := Space.offset(pair["b"], ship.position)
	_check(came_out and from_b.x > Portals.RADIUS, "a ship that flies into a portal comes out past the other portal of its pair: %s" % from_b)
	var heading := Vector2(ship.velocity.x, ship.velocity.z).normalized()
	_check(heading.dot(Vector2.RIGHT) > 0.99 and ship.velocity.length() > 25.0, "it keeps its speed and heading: %s" % ship.velocity)
	_check(before != null and before.stopped >= 0.0 and _strand_of(ship) != before, "the ship's tail is cut at the portal")
	_steps(20)
	_check(Space.offset(pair["b"], ship.position).length() > Portals.RADIUS, "a ship that has just come out does not go straight back")
	_let_go()
	_park(ship, Vector3(-40.0, 0.0, 0.0), Vector3.RIGHT)
	_steps(30)
	_pilot().device = -1


func _test_a_portal_stops_shots() -> void:
	var game := _world.game
	var portal: Vector3 = game.portals.pairs[1]["a"]
	var hit: Dictionary = game.portals.first_hit(Space.wrap(portal + Vector3(-15.0, 0.0, 0.0)), Vector3.RIGHT, 50.0)
	_check(not hit.is_empty() and absf(float(hit["distance"]) - (15.0 - Portals.RADIUS)) < 0.01 and hit["stops"],
			"a line meets a portal at the edge of its black middle")
	_check(game.portals.first_hit(Space.wrap(portal + Vector3(-15.0, 0.0, Portals.RADIUS + 0.5)), Vector3.RIGHT, 50.0).is_empty(),
			"a line that passes beside a portal goes on")
	var shooter := _player()
	_park(shooter, Space.wrap(portal + Vector3(-15.0, 0.0, 0.0)), Vector3.RIGHT)
	var bolt_count := game.bolts.bolts.size()
	game.bolts.fire(shooter, shooter.position)
	_check(game.bolts.bolts.size() == bolt_count + 1, "the ship fires a shot at the portal")
	var shot: Bolts.Bolt = game.bolts.bolts[-1]
	_steps(30)
	_check(not shot in game.bolts.bolts and shot.travelled < 15.0, "the shot stops at the portal: %.1f m" % shot.travelled)


## The Strip has a few rocks, on its side edge. They are clear of the players' starts, the portals, and the drone's
## home, and a rock on the side edge stops shots at both sides of the strip.
func _test_rocks_sit_on_the_side_edge() -> void:
	var game := _world.game
	var structures := game.structures
	var rocks: Array = Levels.level().get("rocks", [])
	_check(rocks.size() == 4 and structures.count == rocks.size(), "the Strip has 4 rocks: %d" % structures.count)
	for n in 4:
		_check(structures.is_clear(Strip.start_of(n), 15.0), "player %d starts 15 m or more from every rock" % (n + 1))
	for pair: Dictionary in game.portals.pairs:
		for middle: Vector3 in [pair["a"], pair["b"]]:
			_check(structures.is_clear(middle, Portals.RADIUS + 8.0), "a portal is 8 m or more from every rock: %s" % middle)
	for drone in game.drones():
		_check(structures.is_clear(drone.home, drone.radius + 1.0), "the drone's home is clear of the rocks")
	var rock: Vector3 = rocks[0][0]
	var up := structures.first_hit(Vector3(rock.x, 0.0, 0.0), Vector3.FORWARD, Strip.WIDTH)
	var down := structures.first_hit(Vector3(rock.x, 0.0, 0.0), Vector3.BACK, Strip.WIDTH)
	_check(up < Strip.WIDTH / 2.0 and down < Strip.WIDTH / 2.0, "a rock on the side edge stops shots at both sides: %.1f m, %.1f m" % [up, down])
