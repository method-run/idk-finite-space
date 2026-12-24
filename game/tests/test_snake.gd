extends SceneTree
## Checks Snake (see Snake) in the running game without a window, in the Arena: the setting, and that it is grey in a
## 3D level; that no ship fires; one tail colour that no one can change; that every ship always flies forward; that
## both sticks steer, and the keyboard and the mouse; the afterburner's speed and its long power; that a tail is laid
## only while the afterburner burns; that a tail destroys a ship that touches it, and the kill goes to the tail's ship;
## that a ship's own new tail is safe; no shield, and what hurts in Classic destroys; no drones; that bots live a fair
## time; and that Classic is unchanged.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## The controller that the tests push.
const PAD := 3
## A lane across the Arena that no rock is near: the rocks are at z = 0 and z = 45.
const LANE_Z := 22.5

var _failures := 0
var _world: World
var _started := false
## Every ship destroyed while the tests run, with who got the kill: [shooter, body].
var _destroyed: Array = []
var _shots := 0


## Asks for everything that Snake does not allow: to fire, to turn its colour, and to fly backward. It steers by turn,
## and burns while burn is true.
class Greedy:
	extends Pilot

	var burn := false
	var turn := 0.0

	func read(_ship: Ship) -> ShipCommand:
		var command := ShipCommand.new()
		command.boost = burn
		command.turn.y = turn
		command.fire = true
		command.hue = 1.0
		command.thrust = Vector3.BACK
		return command


func _init() -> void:
	Levels.current = _level_named("Arena")
	# The tests add the bots that they need. Setup asks for a drone, but Snake has none.
	Setup.bots = 0
	Setup.drones = 2
	Setup.snake = true
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks start on the first frame.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var game := _world.game
	game.body_destroyed.connect(func(shooter: Ship, body: Body) -> void: _destroyed.append([shooter, body]))
	game.fired.connect(func(_ship: Ship) -> void: _shots += 1)
	_test_the_setting_in_the_menu()
	_test_no_drones()
	_test_no_shield()
	_test_always_flying_forward()
	_test_no_firing_and_one_locked_colour()
	_test_both_sticks_steer()
	_test_the_keyboard_and_the_mouse_steer()
	_test_the_afterburner_is_fast_and_long()
	_test_a_tail_only_while_burning()
	_test_a_tail_destroys_and_gives_the_kill()
	_test_a_cube_tail_destroys_too()
	_test_the_own_new_tail_is_safe()
	_test_a_rock_deflects()
	_test_a_ship_comes_back_clear_of_tails()
	_test_bots_live_a_fair_time()
	_check(_shots == 0, "no ship fires in Snake: %d shots" % _shots)
	_test_the_setting_on_the_start_screen()
	_test_the_disk_does_no_harm()
	_test_3d_levels_play_classic()
	_test_classic_is_unchanged()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


static func _level_named(level_name: String) -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == level_name:
			return i
	return -1


func _steps(count: int) -> void:
	for i in count:
		_world.game.step(STEP)


func _player() -> Ship:
	return _world.game.players[0]


func _pilot() -> TwinStickPilot:
	return _player().pilot as TwinStickPilot


## Puts a ship at a place, facing a way, at cruise speed, with full power, and alive.
func _park(ship: Ship, at: Vector3, facing: Vector3) -> void:
	_revive(ship)
	ship.position = at
	ship.basis = Basis.looking_at(facing, Vector3.UP)
	ship.velocity = facing.normalized() * Snake.CRUISE_SPEED
	ship.turn_rate = Vector3.ZERO
	ship.power = 1.0
	ship.exhausted = false


## Brings a destroyed ship back at once.
func _revive(ship: Ship) -> void:
	if not ship.alive:
		ship.come_back()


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


## The strand that a ship lays now, or its last one, or null.
func _strand_of(ship: Ship) -> Ribbons.Strand:
	var found: Ribbons.Strand = null
	for strand in _world.game.ribbons.strands:
		if strand.ship == ship:
			found = strand
	return found


## Takes away every tail, so that the next test starts clear.
func _clear_tails() -> void:
	for ship in _world.game.ships:
		_world.game.ribbons.forget(ship)


## A ship that is no player's and no bot's, with a pilot that the test sets.
func _add_other(at: Vector3, facing: Vector3, kind := ShipKinds.DEFAULT) -> Ship:
	var game := _world.game
	var other := game._add_ship(at, Color.CYAN, 0.5, Greedy.new(), 1.0, kind)
	ShipStats.for_player().apply(other)
	_park(other, at, facing)
	return other


func _remove(ship: Ship) -> void:
	var game := _world.game
	game.ribbons.forget(ship)
	game.ships.erase(ship)
	game.bodies.erase(ship)
	ship.queue_free()


func _test_the_setting_in_the_menu() -> void:
	_check(Snake.active() and Levels.is_top_down(), "Snake is on in the Arena")
	_check(Snake.mode_name(true) == "Snake" and Snake.mode_name(false) == "Classic", "the modes are Classic and Snake")
	var view: PlayerView = _world.views[0]
	_world._show_menu_items(view)
	var card := view.menu._card
	_check("mode" in PlayerMenu.SHARED_ITEMS and PauseCard.LABELS["mode"] == "MODE" and card.values.get("mode") == "Snake",
			"the menu's frame for everyone shows Mode: Snake")
	_check(not "mode" in card.locked and "mode" in card.shared_rows, "in a top-down level, Mode can change")
	# Left and right pick the other mode. The game goes on in the mode in play until the player presses A.
	_world._on_menu_chosen("mode", 1, view)
	_check(view.menu.picked_mode == 0 and card.values.get("mode") == "Classic" and Setup.snake and "mode" in card.goes,
			"right picks Classic, and the row says what to press to start again in it")
	_world._on_menu_chosen("mode", -1, view)
	_check(view.menu.picked_mode == 1 and card.values.get("mode") == "Snake" and not "mode" in card.goes,
			"left picks Snake again, the mode in play, so there is nothing to press")
	view.menu.open()
	_check(view.menu.picked_mode == -1, "the menu forgets the pick when it opens again")
	view.menu.close()
	# In a 3D level, Mode is grey, and the game plays Classic.
	var arena := Levels.current
	Levels.current = 0
	_world._show_menu_items(view)
	_check("mode" in card.locked and not Snake.active(), "in a 3D level, Mode is grey, and Snake is off")
	Levels.current = arena
	_world._show_menu_items(view)
	_check(not "mode" in card.locked, "back in the Arena, Mode can change again")


func _test_no_drones() -> void:
	var game := _world.game
	_check(Setup.drones > 0 and Setup.drone_count(5, 1) == 0 and game.drones().filter(func(drone: Drone) -> bool: return drone.alive).is_empty(),
			"Snake has no drones, though the setting asks for %d" % Setup.drones)
	var view: PlayerView = _world.views[0]
	_world._show_menu_items(view)
	_check("drones" in view.menu._card.locked and view.menu._card.values.get("drones") == "None in Snake",
			"in Snake, Drones is grey, and says None in Snake")


func _test_no_shield() -> void:
	var ship := _player()
	_park(ship, Vector3(-40.0, 0.0, LANE_Z), Vector3.RIGHT)
	_steps(10)
	_check(not ship.has_shield and ship.shield == 0.0 and not ship.shield_blocks(Vector3.FORWARD) and not ship.shield_blocks(Vector3.BACK),
			"a ship in Snake has no shield")
	var hold := Ribbons.hold(ship, Vector3.RIGHT, ship.hue, 1.0)
	_check(hold == 0.0, "so no tail holds it back: it goes in")


func _test_always_flying_forward() -> void:
	var ship := _player()
	_pilot().device = PAD
	_let_go()
	_park(ship, Vector3(-60.0, 0.0, LANE_Z), Vector3.RIGHT)
	ship.velocity = Vector3.ZERO
	_steps(60)
	var speed := ship.velocity.length()
	_check(absf(speed - Snake.CRUISE_SPEED) < 0.5 and ship.velocity.normalized().dot(ship.forward()) > 0.999,
			"with no input, the ship flies forward at cruise speed: %.1f m/s" % speed)
	_check(ship.command.thrust == Vector3.FORWARD, "its thrust is always forward")
	# A pilot that asks to fly backward still flies forward.
	var other := _add_other(Vector3(-60.0, 0.0, -LANE_Z), Vector3.RIGHT)
	other.velocity = Vector3.ZERO
	_steps(60)
	_check(other.velocity.dot(Vector3.RIGHT) > Snake.CRUISE_SPEED - 0.5, "a pilot that asks to fly back flies forward: %s" % other.velocity)
	_remove(other)


func _test_no_firing_and_one_locked_colour() -> void:
	var game := _world.game
	var ship := _player()
	var hue := ship.hue
	_park(ship, Vector3(-60.0, 0.0, LANE_Z), Vector3.RIGHT)
	# The right stick pushed far, and the right trigger: in Classic each fires.
	_push(JOY_AXIS_RIGHT_X, 1.0)
	_push(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_hold(KEY_ENTER, true)
	_steps(30)
	_check(not ship.command.fire and game.bolts.bolts.is_empty(), "the right stick, the right trigger, and the fire input do not fire")
	_hold(KEY_ENTER, false)
	_let_go()
	var other := _add_other(Vector3(-60.0, 0.0, -LANE_Z), Vector3.RIGHT)
	var other_hue := other.hue
	_steps(30)
	_check(game.bolts.bolts.is_empty() and other.hue == other_hue and ship.hue == hue,
			"a pilot that asks to fire and to turn its colour does neither")
	# Two ships of other colours lay tails of one colour.
	(other.pilot as Greedy).burn = true
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_steps(30)
	var mine := _strand_of(ship)
	var theirs := _strand_of(other)
	var ribbons := game.ribbons
	_check(mine != null and theirs != null and mine.hues[0] != theirs.hues[0], "the two ships lay tails, each of its own hue")
	if mine != null and theirs != null:
		_check(ribbons.colour_of(mine.hues[0]) == Snake.TAIL_COLOUR and ribbons.colour_of(theirs.hues[0]) == Snake.TAIL_COLOUR,
				"every tail has the one colour of Snake")
	_let_go()
	_remove(other)
	_steps(30)
	_clear_tails()


func _test_both_sticks_steer() -> void:
	var ship := _player()
	_pilot().device = PAD
	_park(ship, Vector3(-60.0, 0.0, LANE_Z), Vector3.RIGHT)
	_push(JOY_AXIS_LEFT_Y, -1.0)
	_steps(40)
	_check(ship.forward().dot(Vector3.FORWARD) > 0.99, "the left stick steers: up the screen")
	_let_go()
	_push(JOY_AXIS_RIGHT_X, 1.0)
	_steps(40)
	_check(ship.forward().dot(Vector3.RIGHT) > 0.99, "the right stick steers too: right")
	_check(ship.velocity.length() > Snake.CRUISE_SPEED - 1.0, "and the ship keeps its speed through the turns")
	# Both sticks: the ship turns to the way of the one that is pushed further.
	_push(JOY_AXIS_RIGHT_X, 0.0)
	_push(JOY_AXIS_RIGHT_Y, 0.5)
	_push(JOY_AXIS_LEFT_Y, -1.0)
	_steps(40)
	_check(ship.forward().dot(Vector3.FORWARD) > 0.99, "with both sticks, the one pushed further steers")
	_let_go()
	_steps(40)
	_check(ship.forward().dot(Vector3.FORWARD) > 0.99, "with neither, the ship flies straight on")
	# A half turn takes about TURN_RATE: not at once.
	_push(JOY_AXIS_LEFT_Y, 1.0)
	_steps(30)
	var turned := ship.forward().angle_to(Vector3.FORWARD)
	_check(turned > 1.0 and turned < PI - 0.3, "a half turn takes time: %.2f radians after half a second" % turned)
	_steps(60)
	_check(ship.forward().dot(Vector3.BACK) > 0.99, "and it is done in under 1.5 seconds")
	_let_go()


func _test_the_keyboard_and_the_mouse_steer() -> void:
	var ship := _player()
	var pilot := _pilot()
	pilot.device = -1
	_park(ship, Vector3(-60.0, 0.0, LANE_Z), Vector3.RIGHT)
	_hold(KEY_W, true)
	_steps(40)
	_hold(KEY_W, false)
	_check(ship.forward().dot(Vector3.FORWARD) > 0.99, "W steers up the screen")
	_hold(KEY_RIGHT, true)
	_steps(40)
	_hold(KEY_RIGHT, false)
	_check(ship.forward().dot(Vector3.RIGHT) > 0.99, "the right arrow key steers right")
	pilot.mouse_way = func(_from: Vector3) -> Vector3: return Vector3(0.0, 0.0, 30.0)
	Input.parse_input_event(InputEventMouseMotion.new())
	Input.flush_buffered_events()
	_steps(60)
	_check(ship.forward().dot(Vector3.BACK) > 0.99, "after the mouse moves, the ship turns to the mouse pointer")
	_hold(KEY_A, true)
	_steps(40)
	_hold(KEY_A, false)
	_check(ship.forward().dot(Vector3.LEFT) > 0.99, "a key steers again, past the mouse")
	_hold(KEY_SHIFT, true)
	_steps(2)
	_hold(KEY_SHIFT, false)
	_check(ship.command.boost and ship.boosting, "Shift burns the afterburner, at once")
	pilot.mouse_way = _world._top_down.way_to_mouse
	pilot.device = PAD
	_steps(10)
	_clear_tails()


func _test_the_afterburner_is_fast_and_long() -> void:
	var ship := _player()
	_park(ship, Vector3(-75.0, 0.0, LANE_Z), Vector3.RIGHT)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_steps(1)
	_check(ship.boosting, "LT lights the afterburner at once, as there is no shield to move")
	_steps(119)
	var speed := ship.velocity.length()
	_check(ship.alive and absf(speed - Snake.BURN_SPEED) < 1.0, "the afterburner speeds the ship up: %.1f m/s" % speed)
	# Two seconds of a full burn: in Classic, a burn lasts 3.75 seconds.
	var used := 1.0 - ship.power
	var full_burn := 2.0 / used if used > 0.0 else INF
	_check(full_burn > 14.0 and full_burn < 16.0, "a full afterburner burns %.1f seconds, 4 times as long as in Classic" % full_burn)
	_let_go()
	var power := ship.power
	_steps(150)
	_check(ship.power >= minf(power + 0.1, 1.0), "the power comes back while the afterburner rests: %.2f to %.2f" % [power, ship.power])
	_steps(30)
	_clear_tails()


func _test_a_tail_only_while_burning() -> void:
	var ship := _player()
	_clear_tails()
	_park(ship, Vector3(-75.0, 0.0, LANE_Z), Vector3.RIGHT)
	_steps(60)
	_check(_strand_of(ship) == null, "a ship that does not burn lays no tail")
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_steps(60)
	var strand := _strand_of(ship)
	_check(strand != null and strand.stopped == INF and strand.points.size() > 10, "a ship that burns lays its tail")
	_let_go()
	_steps(5)
	var count := strand.points.size() if strand != null else 0
	_steps(30)
	_check(strand != null and strand.stopped < INF and strand.points.size() <= count, "when the afterburner stops, the tail stops")
	_clear_tails()


## Player 1 lays a tail across the lane, and another ship flies into it.
func _test_a_tail_destroys_and_gives_the_kill() -> void:
	var game := _world.game
	var ship := _player()
	var seat := game.seat_of(ship)
	var kills := seat.kills
	_park(ship, Vector3(-75.0, 0.0, LANE_Z), Vector3.RIGHT)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_steps(90)
	_let_go()
	var other := _add_other(Vector3(-30.0, 0.0, LANE_Z - 12.0), Vector3.BACK)
	_destroyed.clear()
	_steps(45)
	_check(not other.alive, "a ship that flies into a tail is destroyed")
	_check(_destroyed.size() == 1 and _destroyed[0][0] == ship and _destroyed[0][1] == other and seat.kills == kills + 1,
			"the tail's ship gets the kill: %s" % [_destroyed])
	_remove(other)
	_clear_tails()


## A cubes ship lays a cube tail across the lane, and player 1 flies into it.
func _test_a_cube_tail_destroys_too() -> void:
	var game := _world.game
	var ship := _player()
	var cubes := _add_other(Vector3(-75.0, 0.0, LANE_Z), Vector3.RIGHT, ShipKinds.CUBES)
	(cubes.pilot as Greedy).burn = true
	_park(ship, Vector3(-75.0, 0.0, -LANE_Z), Vector3.RIGHT)
	_steps(90)
	(cubes.pilot as Greedy).burn = false
	_check(game.ribbons.cube_tails.owns(_strand_of(cubes)), "the cubes ship lays a cube tail")
	_check(game.ribbons.colour_of(cubes.hue) == Snake.TAIL_COLOUR, "in the one colour of Snake")
	_park(ship, Vector3(-30.0, 0.0, LANE_Z + 12.0), Vector3.FORWARD)
	_destroyed.clear()
	_steps(45)
	_check(not ship.alive and _destroyed.size() == 1 and _destroyed[0][0] == cubes,
			"a cube tail destroys a ship that flies into it, and its ship gets the kill")
	_remove(cubes)
	_clear_tails()
	_revive(ship)


## Player 1 burns straight on, so its newest tail is right behind it. Then it flies into the older part.
func _test_the_own_new_tail_is_safe() -> void:
	var game := _world.game
	var ship := _player()
	var seat := game.seat_of(ship)
	_park(ship, Vector3(-75.0, 0.0, LANE_Z), Vector3.RIGHT)
	_push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_destroyed.clear()
	_steps(120)
	_check(ship.alive and _destroyed.is_empty(), "a ship that burns straight on is safe from its own new tail")
	# A tight turn while it burns: the ship comes round beside its tail, and not into it.
	_push(JOY_AXIS_LEFT_Y, 1.0)
	_steps(25)
	_check(ship.alive, "a turn while it burns does not touch its own new tail")
	_let_go()
	_steps(30)
	var kills := seat.kills
	_park(ship, Vector3(-30.0, 0.0, LANE_Z + 12.0), Vector3.FORWARD)
	_destroyed.clear()
	_steps(45)
	_check(not ship.alive and _destroyed.size() == 1 and _destroyed[0][0] == null and seat.kills == kills,
			"its own older tail destroys it, and that is no one's kill: %s" % [_destroyed])
	_clear_tails()
	_revive(ship)


func _test_a_rock_deflects() -> void:
	var ship := _player()
	# The rock in the middle of the Arena: 6 m across its centre. At cruise speed, a ship hits it faster than is safe in
	# Classic.
	_park(ship, Vector3(-20.0, 0.0, 0.0), Vector3.RIGHT)
	_destroyed.clear()
	_steps(45)
	_check(ship.alive and _destroyed.is_empty(), "a ship that hits a rock is not destroyed")
	_check(ship.forward().x < -0.5 and ship.velocity.x < 0.0,
			"the rock deflects it: it flies and faces back the way it came: facing %s, moving %s" % [ship.forward(), ship.velocity])
	_revive(ship)


## A ship comes back at a place clear of every tail, and faces the way with the most room.
func _test_a_ship_comes_back_clear_of_tails() -> void:
	var game := _world.game
	var ship := _player()
	var others: Array[Ship] = []
	# Three tails across the Arena.
	for z: float in [-30.0, 10.0, 35.0]:
		var other := _add_other(Vector3(-75.0, 0.0, z), Vector3.RIGHT)
		(other.pilot as Greedy).burn = true
		others.append(other)
	_park(ship, Vector3(-75.0, 0.0, -10.0), Vector3.RIGHT)
	_steps(120)
	var worst := INF
	var least_room := INF
	for i in 10:
		var place := game.respawn_place(ship)
		worst = minf(worst, game.ribbons.room_at(place, Game.SNAKE_TAIL_CLEAR))
		least_room = minf(least_room, Snake.room_ahead(game, ship, place, ship.forward(), 30.0))
	_check(worst >= 10.0, "a ship comes back clear of the tails: %.1f m at the least" % worst)
	_check(least_room >= 20.0, "and faces a way with room: %.1f m at the least" % least_room)
	for other in others:
		_remove(other)
	_clear_tails()


## Bots play for a minute. They lay tails, cut each other off, and live a fair time.
func _test_bots_live_a_fair_time() -> void:
	var game := _world.game
	var ship := _player()
	# Player 1 is out of the way: they are not destroyed, and they lay no tail.
	ship.retire(true)
	game.set_difficulty(2)
	game.set_bots_fight(true)
	game.set_bot_count(3)
	_check(game.bots.size() == 3 and game.bots.all(func(bot: Ship) -> bool: return bot.pilot is SnakeBotPilot),
			"bots in Snake fly with their own brain")
	_check(game.bots.all(func(bot: Ship) -> bool: return not bot.has_shield and bot.max_speed == Snake.CRUISE_SPEED),
			"and with the numbers of Snake")
	_destroyed.clear()
	var burned := 0
	var started := Time.get_ticks_msec()
	var seconds := 60
	for i in seconds * 60:
		game.step(STEP)
		for bot in game.bots:
			if bot.boosting:
				burned += 1
	var took := (Time.get_ticks_msec() - started) / 1000.0
	var deaths := _destroyed.filter(func(each: Array) -> bool: return each[1] in game.bots).size()
	var kills := _destroyed.filter(func(each: Array) -> bool: return each[1] in game.bots and each[0] != null).size()
	var life := seconds * game.bots.size() / maxf(deaths, 1.0)
	print("bots: %d deaths in %d s, a life of %.1f s on average, %d of them kills, burned %.0f%% of the time, %.1f s to run" % [
			deaths, seconds, life, kills, 100.0 * burned / (seconds * 60.0 * game.bots.size()), took])
	_check(life >= 15.0, "bots live %.1f seconds on average, at least 15" % life)
	_check(burned > 0, "bots burn their afterburners")
	game.set_bot_count(0)
	ship.retire(false)
	_clear_tails()


func _test_the_setting_on_the_start_screen() -> void:
	Seat.all.clear()
	var lobby := Lobby.new()
	var here := lobby.join_here(LobbyPlayer.KEYBOARD)
	Setup.snake = false
	lobby.take_setup()
	_check(not lobby.snake, "the start screen starts in Classic")
	_check("snake" in StartFocus.places(lobby, here.id), "the start screen has a place for Classic or Snake")
	_check(lobby.set_shared(here.id, "snake", true) and lobby.snake, "a player picks Snake")
	_check(not lobby.set_shared(here.id, "snake", "yes") and lobby.snake, "only true or false")
	var data := lobby.to_dict()
	_check(Lobby.from_dict(JSON.parse_string(JSON.stringify(data))).snake, "Snake goes to plain data and back")
	lobby.start_match(RandomNumberGenerator.new())
	_check(Setup.snake, "the match starts in Snake")


func _test_the_disk_does_no_harm() -> void:
	Levels.current = _level_named("Gravity well")
	var well := Game.new()
	root.add_child(well)
	well.set_up_level()
	var ship := well._add_ship(Vector3(30.0, 0.0, 0.0), Color.CYAN, 0.5, Greedy.new())
	ShipStats.for_player().apply(ship)
	var destroyed := []
	well.body_destroyed.connect(func(shooter: Ship, body: Body) -> void: destroyed.append([shooter, body]))
	well._burn_in_disk(ship, STEP * 60.0)
	_check(ship.alive and ship.health == 1.0 and destroyed.is_empty(), "in the Gravity well, the hole's disk does not burn a ship")
	well.queue_free()


func _test_3d_levels_play_classic() -> void:
	Setup.snake = true
	Levels.current = 0
	_check(not Snake.active(), "in a 3D level, Snake is off, even when it is picked")
	var noodle := Game.new()
	root.add_child(noodle)
	noodle.set_up_level()
	var ship := Ship.new()
	ShipStats.for_player().apply(ship)
	_check(ship.has_shield and ship.max_speed == 45.0 and ship.power_burn_time == 3.75, "a ship in a 3D level flies as in Classic")
	_check(not noodle.ribbons.deadly and noodle.ribbons.longest == INF, "and ribbons are as in Classic")
	_check(Setup.drone_count(5, 1) > 0, "and it has drones")
	ship.free()
	noodle.queue_free()


func _test_classic_is_unchanged() -> void:
	Setup.snake = false
	Levels.current = _level_named("Arena")
	_check(not Snake.active(), "Classic is Classic in the Arena")
	var ship := Ship.new()
	ShipStats.for_player().apply(ship)
	_check(ship.has_shield and ship.max_speed == 45.0 and ship.max_turn_rate == 12.5 and ship.power_burn_time == 3.75,
			"a ship in Classic flies as before")
	ship.free()
	var ribbons := Ribbons.new()
	_check(not ribbons.deadly and ribbons.longest == INF and ribbons.colour_of(0.3) == Energy.colour(0.3),
			"ribbons in Classic are as before, each in its ship's colour")
	ribbons.free()
	var seat := Seat.new()
	seat.device = PAD
	_check("left stick moves" in TwinStickPilot.help(seat), "the controls in Classic are as before")
	_check(Setup.drone_count(5, 1) > 0, "Classic has drones")
