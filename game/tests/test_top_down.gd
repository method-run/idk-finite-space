extends SceneTree
## Checks the top-down level, the Arena, in the running game without a window: that everything stays on the plane,
## the two sticks, the keyboard and mouse, the afterburner's tail, ribbons on the plane, things that cross an edge,
## bots, one shared view with each player's HUD and menu, the win rule, the refusal online, and that the 3D levels
## stay as they were.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## The controller that the tests push.
const PAD := 3

var _failures := 0
var _world: World
var _started := false
## How many times a body, a bolt, or a ship's turn left the plane during _steps().
var _off_plane := 0
## The most that a bot's afterburner burned during _steps(), and the shots and hits of bots.
var _bots_burned := false
var _bot_shots := 0
var _bot_hits := 0


func _init() -> void:
	for i in Levels.ALL.size():
		if Levels.ALL[i].get("top_down", false):
			Levels.current = i
	# The tests add the bots and the drone that they need.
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
	_test_the_arena_is_the_last_level()
	_test_online_refuses_the_arena()
	_test_one_shared_view()
	_test_the_left_stick_moves_and_the_right_stick_aims()
	_test_the_keyboard_moves_and_the_mouse_aims()
	_test_the_afterburner_lays_a_tail_on_the_plane()
	_test_things_wrap_at_the_edges()
	_test_bots_stay_on_the_plane_and_fight()
	_test_hud_and_menus_with_one_view()
	_test_the_win_rule_works()
	_check(_off_plane == 0, "no ship, drone, bolt, or shard ever leaves the plane (%d times)" % _off_plane)
	_test_3d_levels_are_unchanged()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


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
		for bot in game.bots:
			_bots_burned = _bots_burned or bot.boosting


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


## Pushes a stick or a trigger of the test's controller, as Godot sees it.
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


## Holds a key down, or lets it go, as Godot sees it.
func _hold(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Holds the drone still at a place, out of the way of the ships.
func _park_the_drone(at: Vector3) -> void:
	var drone: Drone = _world.game.drones()[0]
	drone.wander = 0.0
	drone.home = at
	drone.position = at


## The strand that a ship lays now, or null.
func _strand_of(ship: Ship) -> Ribbons.Strand:
	var found: Ribbons.Strand = null
	for strand in _world.game.ribbons.strands:
		if strand.ship == ship:
			found = strand
	return found


func _test_the_arena_is_the_last_level() -> void:
	_check(Levels.current == Levels.ALL.size() - 1 and Levels.level()["name"] == "Arena" and Levels.is_top_down(),
			"the Arena is the last level, so that the other levels keep their numbers online")
	var names := Levels.ALL.slice(0, 3).map(func(level: Dictionary) -> String: return level["name"])
	_check(names == ["Noodleverse", "Mine", "Black hole"], "the 3D levels keep their places: %s" % [names])
	_check(Space.planar and Space.size == Vector3(160.0, 0.0, 90.0), "the Arena is one plane, 160 m by 90 m, that loops on both axes")


## A command-line host starts in Levels.current, so the world refuses the Arena online itself.
func _test_online_refuses_the_arena() -> void:
	_check(World.online_refusal() == "This level is local only", "online play refuses the Arena")
	var refused: World = load("res://world.tscn").instantiate()
	refused.online_words = PackedStringArray(["host", "bind=127.0.0.1", "port=45917"])
	root.add_child(refused)
	_check(refused.machine == null and refused._online_note.text == "This level is local only",
			"a host on the command line in the Arena says that the level is local only, and does not host")
	root.remove_child(refused)
	refused.game.free()
	refused.free()


func _test_one_shared_view() -> void:
	var shared := _world._top_down
	_check(shared != null and shared.get_parent() == _world._screens and shared.get_index() == 0,
			"the Arena has one view that every player shares, under each player's HUD")
	_check(_world.views.size() == 1 and _world.views[0]._viewport.disable_3d, "the player's own view draws no 3D picture")
	_check(shared.camera.projection == Camera3D.PROJECTION_ORTHOGONAL and shared.camera.global_basis.z.dot(Vector3.UP) > 0.999,
			"the shared camera looks straight down, without perspective")
	# The screen without a window is square, so the level fills its width, and its copies show above and below it.
	var screen := Rect2(Vector2.ZERO, shared._viewport.get_visible_rect().size)
	var middle := shared.point_on_plane(screen.get_center())
	var corners := [Vector3(80.0, 0.0, 45.0), Vector3(-80.0, 0.0, -45.0)].map(func(corner: Vector3) -> Vector2: return shared.on_view(corner))
	var fits := absf(corners[0].x - screen.size.x) < 1.0 or absf(corners[0].y - screen.size.y) < 1.0
	_check(middle.length() < 0.5 and corners.all(func(at: Vector2) -> bool: return screen.grow(1.0).has_point(at)) and fits,
			"the screen shows the whole level, with its middle in the middle: %s, %s" % [middle, corners])
	_check(_pilot() != null, "a player in the Arena flies with two sticks")


func _test_the_left_stick_moves_and_the_right_stick_aims() -> void:
	_park_the_drone(Vector3(-70.0, 0.0, -40.0))
	var ship := _player()
	_pilot().device = PAD
	_park(ship, Vector3(-40.0, 0.0, 0.0), Vector3.RIGHT)
	_push(JOY_AXIS_LEFT_X, 1.0)
	_push(JOY_AXIS_RIGHT_Y, -0.5)
	_steps(60)
	_check(ship.velocity.x > 40.0 and absf(ship.velocity.z) < 2.0, "the left stick moves the ship to the right: %s" % ship.velocity)
	_check(ship.forward().dot(Vector3.FORWARD) > 0.99, "the right stick turns the ship to face the top of the screen, as it moves right")
	_check(not ship.command.fire, "a small push of the right stick aims, and does not fire")
	_push(JOY_AXIS_RIGHT_Y, -1.0)
	_steps(1)
	_check(ship.command.fire, "a far push of the right stick fires")
	_push(JOY_AXIS_RIGHT_Y, 0.0)
	_push(JOY_AXIS_RIGHT_X, -1.0)
	_steps(24)
	_check(ship.forward().dot(Vector3.LEFT) > 0.99, "the ship turns a quarter turn to the right stick in 0.4 seconds")
	_push(JOY_AXIS_RIGHT_X, 0.0)
	_push(JOY_AXIS_LEFT_X, 0.0)
	_steps(60)
	_check(ship.velocity.length() < 1.0, "when the left stick is let go, the ship stops within a second: %.1f m/s" % ship.velocity.length())
	_push(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_steps(1)
	_check(ship.command.fire, "RT fires, as the layout uses it only to move forward and back")
	_let_go()
	_steps(1)
	_pilot().device = -1


func _test_the_keyboard_moves_and_the_mouse_aims() -> void:
	var ship := _player()
	_park(ship, Vector3(0.0, 0.0, 20.0), Vector3.RIGHT)
	_hold(KEY_W, true)
	_steps(60)
	_hold(KEY_W, false)
	_check(ship.velocity.z < -40.0, "W moves the ship up the screen: %s" % ship.velocity)
	var pilot := _pilot()
	pilot.mouse_point = func() -> Vector3: return ship.position + Vector3(0.0, 0.0, 30.0)
	Input.parse_input_event(InputEventMouseMotion.new())
	Input.flush_buffered_events()
	_steps(30)
	_check(ship.forward().dot(Vector3.BACK) > 0.99, "after the mouse moves, the ship faces the mouse pointer")
	_hold(KEY_SHIFT, true)
	_steps(1)
	_hold(KEY_SHIFT, false)
	_check(ship.command.boost, "Shift burns the afterburner")
	pilot.mouse_point = _world._top_down.point_under_mouse
	_steps(60)


func _test_the_afterburner_lays_a_tail_on_the_plane() -> void:
	var ship := _player()
	var ribbons := _world.game.ribbons
	_pilot().device = PAD
	_park(ship, Vector3(-60.0, 0.0, 20.0), Vector3.FORWARD)
	_push(JOY_AXIS_LEFT_X, 1.0)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	# The right stick aims up the screen, but while the afterburner burns, the ship faces the way that it moves.
	_push(JOY_AXIS_RIGHT_Y, -0.5)
	_steps(75)
	var strand := _strand_of(ship)
	_check(ship.boosting and ship.velocity.x > ship.max_speed * 1.2, "LT burns the afterburner, toward the left stick: %s" % ship.velocity)
	_check(ship.forward().dot(Vector3.RIGHT) > 0.99, "while the afterburner burns, the ship faces the way that it moves")
	_check(strand != null and strand.points.size() > 10 and Array(strand.points).all(func(point: Vector3) -> bool: return absf(point.y) < 0.001),
			"the afterburner lays a tail, which lies on the plane")
	if strand == null:
		_let_go()
		return
	# A ribbon on the plane is a band: a ship beside it is pushed out along the plane, and a shot meets its edge.
	var i := strand.points.size() / 2
	var across := TopDown.flat(strand.sides[i]).normalized()
	var band := ribbons._band_width(strand, i)
	var touch := ribbons._touch(strand, Space.wrap(strand.points[i] + across * (band + 1.0)), 2.0, false)
	_check(not touch.is_empty() and absf(touch[1].y) < 0.001 and touch[1].dot(across) > 0.9,
			"a ship that touches a ribbon on the plane is pushed out along the plane, away from it")
	var hit := ribbons.first_hit(Space.wrap(strand.points[i] + across * 20.0), -across, 40.0, [])
	_check(hit.has("distance") and absf(hit["distance"] - (20.0 - band)) < 0.5,
			"a shot across a ribbon on the plane meets the ribbon's edge: %s" % [hit.get("distance")])
	_let_go()
	_steps(30)


func _test_things_wrap_at_the_edges() -> void:
	var game := _world.game
	var ship := _player()
	_park(ship, Vector3(79.5, 0.0, 0.0), Vector3.RIGHT)
	ship.velocity = Vector3(45.0, 0.0, 0.0)
	_steps(2)
	_check(ship.position.x < -78.0, "a ship that leaves the right edge comes back at the left edge: %s" % ship.position)

	_park(ship, Vector3(60.0, 0.0, 10.0), Vector3.RIGHT)
	_pilot().device = PAD
	_push(JOY_AXIS_RIGHT_X, 1.0)
	_steps(1)
	_push(JOY_AXIS_RIGHT_X, 0.0)
	_steps(20)
	var crossed := game.bolts.bolts.filter(func(bolt: Bolts.Bolt) -> bool: return bolt.shooter == ship and bolt.position.x < 0.0)
	_check(not crossed.is_empty(), "a shot that leaves the right edge flies on from the left edge")

	_park_the_drone(Vector3(77.0, 0.0, -30.0))
	_park(ship, Vector3(-40.0, 0.0, 30.0), Vector3.RIGHT)
	game.drones()[0].take_damage(INF)
	_steps(12)
	var shards := game.bolts.bolts.filter(func(bolt: Bolts.Bolt) -> bool: return bolt.shard)
	_check(shards.size() > 10 and shards.any(func(bolt: Bolts.Bolt) -> bool: return bolt.position.x < 0.0),
			"a drone that bursts near the right edge throws shards across it, along the plane")

	# A tail that crosses the edge goes on at the other side of the screen.
	_park(ship, Vector3(30.0, 0.0, -20.0), Vector3.RIGHT)
	_push(JOY_AXIS_LEFT_X, 1.0)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_steps(90)
	var strand := _strand_of(ship)
	var past := -1
	if strand != null:
		for i in strand.points.size():
			if strand.points[i].x > Space.size.x / 2.0 + 10.0:
				past = i
				break
	_check(past >= 0 and ship.position.x < 0.0, "the ship and its tail cross the right edge")
	if past >= 0:
		var across := TopDown.flat(strand.sides[past]).normalized()
		var beside := Space.wrap(strand.points[past] + across * (_world.game.ribbons._band_width(strand, past) + 1.0))
		_check(beside.x < 0.0 and not _world.game.ribbons._touch(strand, beside, 2.0, false).is_empty(),
				"past the edge, the tail touches a ship at the left of the screen")
	_let_go()
	_steps(30)
	_pilot().device = -1


func _test_bots_stay_on_the_plane_and_fight() -> void:
	var game := _world.game
	game.set_difficulty(Setup.DIFFICULTIES.size() - 1)
	game.set_bots_fight(true)
	game.set_bot_count(3)
	_check(game.bots.size() == 3 and game.bots.all(func(bot: Ship) -> bool: return bot.pilot is PlanarBotPilot),
			"bots in the Arena fly on the plane")
	game.fired.connect(func(ship: Ship) -> void:
		if ship in game.bots:
			_bot_shots += 1)
	game.body_hit.connect(func(shooter: Ship, _body: Body) -> void:
		if shooter in game.bots:
			_bot_hits += 1)
	_steps(1200)
	_check(_bot_shots > 20 and _bot_hits > 5, "bots turn to their targets, fire, and hit: %d shots, %d hits" % [_bot_shots, _bot_hits])
	_check(_bots_burned, "the hardest bots burn the afterburner")


func _test_hud_and_menus_with_one_view() -> void:
	var seat := Seat.join(7)
	_world.add_player(seat)
	var views := _world.views
	_check(views.size() == 2 and views.all(func(view: PlayerView) -> bool: return view._viewport.disable_3d),
			"a second player gets their own part of the screen for their HUD, with no 3D picture of their own")
	_check(_world.game.players[1].pilot is TwinStickPilot, "the second player flies with two sticks too")
	_check(views[1].hud._corner_preset == Screens.health_corner(2, _world.side_by_side, 1),
			"each player's health and kills are in their own corner")
	_world._draw_views(STEP)
	_check(views[1].hud.visible and not views[1].hud.reticle.visible, "the HUD shows its corner, and the power ring is in the shared view")
	_world._open_menu(views[1])
	_world._draw_views(STEP)
	_check(views[1].menu.is_open and not views[1].hud.visible, "player 2's menu opens in their part of the screen")
	_check(World.should_pause(_world.menus_open(), 2, false), "with 2 players, one open menu pauses the game, as in 3D")
	_check("left stick moves" in _world._help_text(seat), "the menu shows the two sticks")
	views[1].menu.close()
	_world._draw_views(STEP)
	_check(views[1].hud.visible, "when the menu closes, the HUD comes back")


func _test_the_win_rule_works() -> void:
	var game := _world.game
	Setup.win_rule = &"kills"
	Setup.win_count = 1
	game.match_state = Match.new()
	var won: Array[Ship] = []
	game.match_over.connect(func(winner: Ship) -> void: won.append(winner))
	game._on_body_destroyed(_player(), game.bots[0])
	_check(won == [_player()], "in the Arena, the first player to the kills of the win rule wins")
	Setup.win_rule = &"none"


func _test_3d_levels_are_unchanged() -> void:
	Levels.current = 0
	var noodle := Game.new()
	root.add_child(noodle)
	noodle.set_up_level()
	_check(not Space.planar and Space.wrap(Vector3(0.0, 5.0, 0.0)).y == 5.0, "in a 3D level, points keep their height")
	var ship := Ship.new()
	ShipStats.for_player().apply(ship)
	_check(ship.max_turn_rate == 2.5 and ship.turn_acceleration == 9.0, "in a 3D level, ships turn as before")
	_check(World.online_refusal() == "", "online play takes the 3D levels")
	_check(Space.shot_strength(Space.SHOT_RANGE * 0.8) < 0.5, "in a 3D level, shots still fade with distance")
	ship.free()
	noodle.queue_free()
