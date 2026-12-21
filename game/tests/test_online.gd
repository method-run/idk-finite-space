extends SceneTree
## Checks the parts of online play without a window: a ship that steps from a saved state, and the steps that the
## game numbers and keeps.
## Run from the repository root: npm test

const STEP := 1.0 / 60.0
## A quarter second of steps: as far as a machine steps a ship from the host's newest picture.
const WINDOW := 15

## How long the test waits for the Mine's rock to bake, in milliseconds.
const BAKE_WAIT_MSEC := 20000

var _failures := 0
var _started := false
## Games in the Mine, for the checks that need its rock. Godot bakes the rock only once a game is in the tree, so the
## rock is there from the second frame.
var _mines: Array[Game] = []
var _waited_since := 0


## A pilot that gives commands from a seeded list, and keeps each command that it gave.
class ScriptedPilot extends Pilot:
	var given: Array[ShipCommand] = []
	var random := RandomNumberGenerator.new()
	## The chance in each step that the pilot changes its command.
	var change := 0.1
	## How hard the pilot turns, from 0 to 1.
	var turning := 0.4
	var _command := ShipCommand.new()

	func read(_ship: Ship) -> ShipCommand:
		if random.randf() < change:
			_command = ShipCommand.new()
			_command.thrust = Vector3(random.randf_range(-0.3, 0.3), random.randf_range(-0.3, 0.3), random.randf_range(-1.0, -0.2))
			_command.turn = Vector3(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * turning
			_command.boost = random.randf() < 0.3
			_command.hue = random.randf_range(-1.0, 1.0) if random.randf() < 0.2 else 0.0
		given.append(_command)
		return _command


## The physics space of the structures answers questions only once the tree runs, so the checks start on the first
## frame. The checks in the Mine wait until its rock is baked.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		for case in ["Black hole", "Orbiting rock", "Real inertia"]:
			_check_saved_ship(case, _new_game("Black hole", case == "Real inertia"))
		Setup.real_inertia = false
		_test_a_history_drops_skipped_steps()
		_test_a_joiner_game_deals_no_damage_of_its_own()
		_test_a_saved_ship_meets_ribbons_and_hue_walls()
		for i in 3:
			_mines.append(_new_game("Mine"))
		_waited_since = Time.get_ticks_msec()
		return false
	var baked := _mines.all(func(game: Game) -> bool: return game._interior_baked)
	if not baked and Time.get_ticks_msec() - _waited_since < BAKE_WAIT_MSEC:
		return false
	_check(baked, "the Mine's rock bakes")
	if baked:
		_check_saved_ship("Mine hall", _mines[0])
		_check_saved_ship("Mine wormhole", _mines[1])
		_test_the_game_numbers_its_steps_and_keeps_a_quarter_second(_mines[2])
	for game in _mines:
		if is_instance_valid(game):
			game.free()
	Levels.current = 0
	Space.hole_strength = 0.0
	Space.ball_radius = 0.0
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


## A machine steps a ship from a saved state with the ship's commands. Over a quarter second, the ship must end where
## the game's ship ends: through the hole's pull, the ball's wall, the black hole's wormhole, a rock that orbits the hole,
## real inertia, the Mine's walls, and the Mine's wormholes. A game's ship meets each one in its own case.
func _check_saved_ship(name: String, game: Game) -> void:
	if game.structures.movers.is_empty() and Levels.level().get("orbiters", false):
		# The game adds the orbiting rocks after the first frame. This test steps before any frame.
		game._add_orbiters()
	var pilot := ScriptedPilot.new()
	pilot.random.seed = 7
	if name == "Black hole" or name == "Real inertia":
		# Turn little, so that the ship dives into the hole that it faces.
		pilot.turning = 0.05
	var ship := game.add_player(Seat.new(), pilot)
	# A crash or the disk must not destroy the ship: a machine does not step damage.
	ship.toughness = 1.0e9
	if name == "Mine hall":
		# Start 15 m from a wall, facing it, so that the ship meets it and slides along it.
		var spawn := game.interior.spawns[0]
		var ahead := -spawn.basis.z
		var wall := game.structures.first_hit(spawn.origin, ahead, 500.0)
		ship.position = spawn.origin + ahead * maxf(wall - 15.0, 0.0)
		ship.basis = spawn.basis
	if name == "Mine wormhole":
		# Coast into the first mouth from 12 m away, at 30 m/s, from the room that it is in.
		pilot.change = 0.0
		var mouth: Interior.Mouth = game.interior.mouths[0]
		var way: Vector3 = mouth.place.basis * Vector3(-1.0, 0.0, 0.0)
		ship.position = mouth.place.origin - way * 12.0
		ship.velocity = way * 30.0
		ship.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK)
	if name == "Orbiting rock":
		# Wait just ahead of the rock, with no thrust, so that the rock comes to the ship and pushes it.
		pilot.change = 0.0
		var rock := game.structures.movers[0]
		var from := rock.position
		game._clock += 1.0
		game._move_orbiters()
		var ahead := (rock.position - from).normalized()
		game._clock -= 1.0
		game._move_orbiters()
		# A line through the middle can go down a tunnel, so try lines beside it too.
		var side := ahead.cross(Vector3.UP).normalized()
		var surface := INF
		var far := Vector3.ZERO
		for shift in [0.0, 10.0, -10.0, 20.0, -20.0]:
			far = rock.position + ahead * 200.0 + side * shift
			surface = game.structures.first_hit(far, -ahead, 200.0)
			if surface < INF:
				break
		ship.position = far - ahead * (surface - ship.radius - 2.0)
		ship.velocity = Vector3.ZERO
	var states: Array[ShipState] = [ShipState.of(ship)]
	# The game's clock after each step. The orbiting rocks follow it.
	var clocks: Array[float] = [game._clock]
	var touched := false
	var passed := false
	var steps := 120 if name == "Mine wormhole" else 900
	for n in steps:
		game.step(STEP)
		states.append(ShipState.of(ship))
		clocks.append(game._clock)
		if not game.structures.is_clear(ship.position, ship.radius + 0.1) and Space.offset(states[-2].position, ship.position).length() > 0.0:
			touched = true
		if states[-1].mirrored != states[-2].mirrored:
			passed = true
		if Space.offset(states[-2].position, ship.position).length() > Interior.MOUTH_RADIUS * 2.0:
			passed = true
	var worst := 0.0
	var worst_turn := 0.0
	var worst_speed := 0.0
	var worst_power := 0.0
	for start in range(0, states.size() - WINDOW, 5):
		var state := states[start].copy()
		for n in WINDOW:
			# Put the orbiting rocks back where they were in this step, as the game did before the ship moved.
			game._clock = clocks[start + n + 1]
			game._move_orbiters()
			state.step(pilot.given[start + n], ship, STEP, game.structures, game.interior)
		var truth := states[start + WINDOW]
		worst = maxf(worst, Space.offset(truth.position, state.position).length())
		worst_turn = maxf(worst_turn, (truth.basis.z - state.basis.z).length())
		worst_speed = maxf(worst_speed, (truth.velocity + truth.fall - state.velocity - state.fall).length())
		worst_power = maxf(worst_power, maxf(absf(truth.power - state.power), absf(truth.shield - state.shield)))
	_check(worst < 0.0001, "in the %s case, a saved ship steps to where the game steps it (%.6f m apart at worst)" % [name, worst])
	_check(worst_turn < 0.0001, "in the %s case, a saved ship turns as the game turns it (%.6f at worst)" % [name, worst_turn])
	_check(worst_speed < 0.0001, "in the %s case, a saved ship moves as fast as the game's (%.6f m/s apart at worst)" % [name, worst_speed])
	_check(worst_power < 0.0001, "in the %s case, a saved ship's power and shield follow the game's (%.6f apart at worst)" % [name, worst_power])
	if name == "Mine hall":
		_check(touched, "in the Mine, the ship slides along a wall, so the test covers structures that stand still")
	elif name == "Mine wormhole":
		_check(passed, "in the Mine, the ship passes through a wormhole, so the test covers the Mine's wormholes")
	elif name == "Orbiting rock":
		_check(touched, "in the Black hole level, an orbiting rock pushes the ship, so the test covers rocks that move")
	elif name == "Black hole":
		_check(passed, "in the Black hole level, the ship passes through the wormhole, so the test covers it")
	else:
		_check(ship.inertia, "with real inertia, the ship keeps its speed, so the test covers it")
	game.free()


## A game in a level, in the tree. real_inertia sets Setup.real_inertia for it.
func _new_game(level: String, real_inertia := false) -> Game:
	Levels.current = _level_named(level)
	Setup.real_inertia = real_inertia
	var game := Game.new()
	root.add_child(game)
	game.set_up_level()
	return game


## The game numbers each step, and each ship keeps the command and the state of its last quarter second of steps.
## A machine steps the oldest state with the commands, and ends at the newest.
func _test_the_game_numbers_its_steps_and_keeps_a_quarter_second(game: Game) -> void:
	var pilot := ScriptedPilot.new()
	pilot.random.seed = 9
	var ship := game.add_player(Seat.new(), pilot)
	ship.toughness = 1.0e9
	var states := {}
	for n in 40:
		game.step(STEP)
		states[game.step_number] = ShipState.of(ship)
	_check(game.step_number == 40, "the game numbers its steps from 1 (40 steps, number %d)" % game.step_number)
	game.paused = true
	for n in 5:
		game.step(STEP)
	_check(game.step_number == 40, "a paused game does not count its steps")
	_check(ship.history.newest == 40, "a paused game keeps no history")
	game.paused = false
	for n in 60:
		game.step(STEP)
		states[game.step_number] = ShipState.of(ship)
	var history := ship.history
	_check(history.newest == 100 and history.oldest() == 100 - ShipHistory.STEPS, "the history keeps the last quarter second of steps (%d to %d)" % [history.oldest(), history.newest])
	_check(history.state_at(history.oldest() - 1) == null and history.command_at(history.oldest() - 1) == null, "the history forgets older steps")
	_check(history.state_at(101) == null, "the history has nothing for a step that has not happened")
	var same := true
	for number in range(history.oldest(), history.newest + 1):
		var given := pilot.given[number - 1]
		var kept := history.command_at(number)
		if kept == null or kept.thrust != given.thrust or kept.turn != given.turn or kept.boost != given.boost or kept.hue != given.hue:
			same = false
		if not history.state_at(number).position.is_equal_approx(states[number].position):
			same = false
	_check(same, "the history keeps each step's command and the ship's state after it")
	var state := history.state_at(history.oldest()).copy()
	for number in range(history.oldest() + 1, history.newest + 1):
		state.step(history.command_at(number), ship, STEP, game.structures, game.interior)
	var apart := Space.offset(state.position, ship.position).length()
	_check(apart < 0.0001, "the oldest state, stepped with the history's commands, ends where the ship is (%.6f m apart)" % apart)
	game.free()


func _test_a_history_drops_skipped_steps() -> void:
	var history := ShipHistory.new()
	var ship := Ship.new()
	for number in range(1, 21):
		ship.position = Vector3(number, 0.0, 0.0)
		history.record(number, ship)
	history.record(23, ship)
	_check(history.state_at(21) == null and history.state_at(22) == null, "a history keeps nothing for skipped steps")
	_check(history.state_at(20) != null and history.state_at(20).position.x == 20.0, "a history keeps the steps before a skip")
	_check(history.oldest() == 23 - ShipHistory.STEPS, "a history's oldest step moves on after a skip (%d)" % history.oldest())
	history.record(60, ship)
	_check(history.oldest() == 60, "after a long skip, a history keeps only the newest step")
	_check(history.state_at(44) == null and history.state_at(28) == null, "after a long skip, a history forgets old steps, though nothing took their place")
	ship.free()


func _level_named(name: String) -> int:
	for i in Levels.ALL.size():
		if Levels.ALL[i]["name"] == name:
			return i
	return -1


## Online, a joiner's game deals no damage of its own: the host's game decides it. A ship of the opposite colour that
## goes through a hue wall, crashes into a structure, or flies through the disk is hurt only in a game that does not
## follow a host. A hue wall still holds back a ship of its colour in a joiner's game.
func _test_a_joiner_game_deals_no_damage_of_its_own() -> void:
	for follows in [false, true]:
		var game := _new_game("Noodleverse")
		game.follows_host = follows
		var wall: HueWalls.Wall = game.hue_walls.walls[0]
		var through := game.add_player(Seat.new(), Pilot.new())
		var held := game.add_player(Seat.new(), Pilot.new())
		through.set_hue(fposmod(wall.hue + 0.5, 1.0))
		held.set_hue(wall.hue)
		for ship: Ship in [through, held]:
			ship.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
			ship.update_shield()
		through.position = Vector3(0.0, wall.y - 3.0, 0.0)
		held.position = Vector3(10.0, wall.y - 3.0, 0.0)
		for i in 30:
			for ship: Ship in [through, held]:
				ship.velocity = Vector3.UP * 20.0
			game.step(STEP)
		var what := "a joiner's game" if follows else "a game on its own"
		_check(held.position.y < wall.y, "a hue wall of its colour holds back a ship in %s" % what)
		var walled := through.health
		var crashed := game.add_player(Seat.new(), Pilot.new())
		game._crash(crashed, 200.0)
		var burnt := game.add_player(Seat.new(), Pilot.new())
		Space.hole_strength = BlackHole.PULL
		burnt.position = Vector3(BlackHole.RADIUS * (BlackHole.DISK_INNER + BlackHole.DISK_OUTER) / 2.0, 0.0, 0.0)
		game._burn_in_disk(burnt, 0.5)
		Space.hole_strength = 0.0
		if follows:
			_check(walled == 1.0, "a hue wall hurts no ship in a joiner's game (health %.2f)" % walled)
			_check(crashed.health == 1.0 and crashed.alive, "a crash hurts no ship in a joiner's game")
			_check(burnt.health == 1.0, "the disk hurts no ship in a joiner's game")
		else:
			_check(walled < 1.0, "a hue wall hurts a ship of the opposite colour in a game on its own")
			_check(crashed.health < 1.0, "a hard crash hurts a ship in a game on its own")
			_check(burnt.health < 1.0, "the disk hurts a ship in a game on its own")
		game.free()
	Levels.current = 0


## A saved ship state, stepped on its own, meets ribbons and hue walls as the game's ship does: a wall of the ship's
## colour holds it back, and a wall of a near colour bogs it down. So a machine draws a ship at now where the host's
## game will put it, and a ship does not jump back after it meets a wall.
func _test_a_saved_ship_meets_ribbons_and_hue_walls() -> void:
	for case in ["hue wall", "ribbon"]:
		for apart: float in [0.0, 0.2]:
			var game := _new_game("Noodleverse")
			var wall: HueWalls.Wall = game.hue_walls.walls[0]
			var ship := game.add_player(Seat.new(), Pilot.new())
			ship.toughness = 1.0e9
			ship.set_hue(fposmod(wall.hue + apart, 1.0))
			ship.basis = Basis.looking_at(Vector3.UP, Vector3.BACK)
			ship.update_shield()
			var meets := wall.y
			if case == "hue wall":
				ship.position = Vector3(0.0, wall.y - 4.0, 0.0)
			else:
				# A still ribbon of the wall's colour, across the ship's path, laid long ago by a ship that is not in
				# the game. It is far from the hue walls.
				meets = wall.y - 100.0
				ship.position = Vector3(0.0, meets - 4.0, 0.0)
				var strand := Ribbons.Strand.new()
				strand.ship = Ship.new()
				strand.blades = Ribbons.FLAT.duplicate()
				for x: float in [-10.0, 10.0]:
					strand.points.append(Vector3(x, meets, 0.0))
					strand.sides.append(Vector3.BACK)
					strand.ups.append(Vector3.UP)
					strand.laid.append(-100.0)
					strand.hues.append(wall.hue)
				game.ribbons.strands.append(strand)
			ship.velocity = Vector3.UP * 20.0
			var state := ShipState.of(ship)
			var command := ShipCommand.new()
			for n in 40:
				game.step(STEP)
				state.step(command, ship, STEP, game.structures, game.interior, game.ribbons, game.hue_walls)
			var what := "a %s of %s" % [case, "the ship's colour" if apart == 0.0 else "a near colour"]
			if apart == 0.0:
				_check(ship.position.y < meets, "%s holds back the game's ship, so the test covers it" % what)
			else:
				_check(ship.position.y > meets and ship.velocity.y < 19.0, "%s bogs down the game's ship, so the test covers it (%.1f m/s)" % [what, ship.velocity.y])
			var off := Space.offset(ship.position, state.position).length()
			var speed_off := (ship.velocity - state.velocity).length()
			_check(off < 0.001 and speed_off < 0.001, "%s holds back a saved ship as it holds back the game's ship (%.3f m, %.3f m/s apart)" % [what, off, speed_off])
			_check(state.alive, "%s does not hurt a saved ship" % what)
			for strand in game.ribbons.strands:
				strand.ship.free()
			game.free()
	Levels.current = 0
