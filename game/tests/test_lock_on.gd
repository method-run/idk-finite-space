extends SceneTree
## Checks the lock on a target: which target the lock button picks, how the nose follows it, and when the lock ends.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	Space.size = Vector3.ZERO
	_test_the_lock_picks_the_target_nearest_the_line_of_fire()
	_test_the_lock_does_not_pick_out_of_range_or_far_from_the_nose()
	_test_the_nose_turns_to_the_target_no_faster_than_the_ship_turns()
	_test_the_nose_follows_a_moving_target()
	_test_a_second_press_ends_the_lock_or_changes_the_target()
	_test_the_afterburner_breaks_the_lock()
	_test_the_lock_ends_when_the_target_leaves_the_view()
	_test_the_lock_ends_when_the_target_is_destroyed()
	_test_the_lock_button_is_bound()
	_test_the_lock_follows_its_copy_across_the_loop()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A game with a player's ship at the origin, its nose along -z.
func _game() -> Game:
	var game := Game.new()
	root.add_child(game)
	return game


func _ship(game: Game, at := Vector3.ZERO) -> Ship:
	var ship := Ship.new()
	ship.position = at
	ship.shot_range = 300.0
	game.add_child(ship)
	game.bodies.append(ship)
	game.ships.append(ship)
	return ship


func _drone(game: Game, at: Vector3) -> Drone:
	var drone := Drone.new()
	drone.position = at
	game.add_child(drone)
	game.bodies.append(drone)
	return drone


## Flies the ship for count steps with the lock steering it, and returns the largest turn rate it reached.
func _fly(ship: Ship, lock: LockOn, count: int) -> float:
	var fastest := 0.0
	for i in count:
		var command := ShipCommand.new()
		lock.check(ship)
		lock.steer(ship, command)
		ship.command = command
		ship._move(STEP)
		fastest = maxf(fastest, Vector2(ship.turn_rate.x, ship.turn_rate.y).length())
	return fastest


func _off_nose(ship: Ship, body: Body) -> float:
	return rad_to_deg(ship.forward().angle_to(Space.offset(ship.position, body.position)))


func _test_the_lock_picks_the_target_nearest_the_line_of_fire() -> void:
	var game := _game()
	var ship := _ship(game)
	var off := _drone(game, Vector3(20.0, 0.0, -60.0))
	var near_line := _drone(game, Vector3(3.0, 2.0, -120.0))
	_check(LockOn.pick(ship, game) == near_line, "the lock picks the target nearest the line of fire, not the nearest one")
	var lock := LockOn.new()
	lock.press(true, ship)
	_check(lock.target == near_line, "pressing lock locks on that target")
	_check(off != null, "the other drone is there")
	game.free()


func _test_the_lock_does_not_pick_out_of_range_or_far_from_the_nose() -> void:
	var game := _game()
	var ship := _ship(game)
	_drone(game, Vector3(0.0, 0.0, -400.0))
	_drone(game, Vector3(60.0, 0.0, -40.0))
	_drone(game, Vector3(0.0, 0.0, 50.0))
	_check(LockOn.pick(ship, game) == null, "no target past the shots' range, far to the side, or behind")
	var lock := LockOn.new()
	lock.press(true, ship)
	_check(lock.target == null, "with no target in reach, the lock button does nothing")
	game.free()


func _test_the_nose_turns_to_the_target_no_faster_than_the_ship_turns() -> void:
	var game := _game()
	var ship := _ship(game)
	var drone := _drone(game, Vector3(-30.0, 25.0, -100.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	var start := _off_nose(ship, drone)
	var fastest := _fly(ship, lock, 6)
	_check(_off_nose(ship, drone) > 1.0, "after 0.1 s the nose is still on its way (%.1f degrees off, from %.1f)" % [_off_nose(ship, drone), start])
	_fly(ship, lock, 120)
	_check(_off_nose(ship, drone) < 0.5, "after 2 s the nose points at the target (%.2f degrees off)" % _off_nose(ship, drone))
	fastest = maxf(fastest, _fly(ship, lock, 60))
	_check(fastest <= ship.max_turn_rate * sqrt(2.0) + 0.001, "the nose never turns faster than the ship can")
	_check(Vector2(ship.turn_rate.x, ship.turn_rate.y).length() < 0.05, "it stops on the target, and does not swing past it")
	game.free()


func _test_the_nose_follows_a_moving_target() -> void:
	var game := _game()
	var ship := _ship(game)
	var target := _ship(game, Vector3(0.0, 0.0, -80.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	for i in 180:
		target.position += Vector3(10.0, 4.0, 0.0) * STEP
		_fly(ship, lock, 1)
	_check(lock.target == target and _off_nose(ship, target) < 1.0, "the nose follows a target that flies across (%.2f degrees off)" % _off_nose(ship, target))
	game.free()


func _test_a_second_press_ends_the_lock_or_changes_the_target() -> void:
	var game := _game()
	var ship := _ship(game)
	var first := _drone(game, Vector3(0.0, 0.0, -100.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	lock.press(true, ship)
	_check(lock.target == first, "holding the button is one press")
	lock.press(false, ship)
	var second := _drone(game, Vector3(0.0, 1.0, -50.0))
	first.position = Vector3(20.0, 0.0, -100.0)
	lock.press(true, ship)
	_check(lock.target == second, "a press when another target is nearer the line moves the lock to it")
	lock.press(false, ship)
	lock.press(true, ship)
	_check(lock.target == null, "a press when the target is still the nearest ends the lock")
	game.free()


func _test_the_afterburner_breaks_the_lock() -> void:
	var game := _game()
	var ship := _ship(game)
	var target := _ship(game, Vector3(0.0, 0.0, -80.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	target.boosting = true
	lock.check(ship)
	_check(lock.target == null, "the target's afterburner breaks the lock")
	game.free()


func _test_the_lock_ends_when_the_target_leaves_the_view() -> void:
	var game := _game()
	var ship := _ship(game)
	var drone := _drone(game, Vector3(0.0, 0.0, -80.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	lock.seen(true)
	_check(lock.target == drone, "the lock holds while the target is on screen")
	lock.seen(false)
	_check(lock.target == null, "the lock ends when the target leaves the screen")
	lock.press(false, ship)
	lock.press(true, ship)
	drone.position = Vector3(0.0, 0.0, 30.0)
	lock.check(ship)
	_check(lock.target == null, "with no view, the lock ends when the target goes far from the nose")
	game.free()


func _test_the_lock_ends_when_the_target_is_destroyed() -> void:
	var game := _game()
	var ship := _ship(game)
	var drone := _drone(game, Vector3(0.0, 0.0, -80.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	drone.alive = false
	lock.check(ship)
	_check(lock.target == null, "the lock ends when the target is destroyed")
	game.free()


## In a level that loops, such as the Noodleverse, the lock follows the copy of the target that it locked on, as the shots'
## aim marks do. When the target gets further than half a loop away, the nearest copy is the one behind the ship. The
## lock still holds the copy ahead, and the nose stays on it.
func _test_the_lock_follows_its_copy_across_the_loop() -> void:
	Space.size = Vector3(80.0, 1500.0, 80.0)
	var game := _game()
	var ship := _ship(game)
	ship.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	var drone := _drone(game, Vector3(30.0, 0.0, 0.0))
	var lock := LockOn.new()
	lock.press(true, ship)
	_check(lock.target == drone, "the lock picks the drone 30 m ahead, across the noodle")
	# The ship backs away, so the drone is 30 m to 60 m ahead. From 40 m on, its nearest copy is behind the ship.
	for i in 120:
		ship.position = Space.wrap(ship.position + Vector3.LEFT * 0.25)
		_fly(ship, lock, 1)
	var ahead := lock.way_from(ship.position)
	_check(lock.target == drone, "the lock holds when the drone is more than half a loop ahead")
	_check(is_equal_approx(ahead.x, 60.0) and ship.forward().x > 0.999,
			"it holds the copy ahead, 60 m away, and the nose stays on it: the way to it is %s" % ahead)
	game.free()
	Space.size = Vector3.ZERO


func _test_the_lock_button_is_bound() -> void:
	for preset: String in PadLayout.PRESET_ORDER:
		_check(PadLayout.new(preset).groups["lock"] == [["r3"]], "%s: the right stick click locks on" % preset)
	var keys := KeyLayout.new()
	_check(keys.keys["lock"].has(KEY_T) and keys.keys["lock"].has(-MOUSE_BUTTON_MIDDLE), "T and the middle mouse button lock on")
