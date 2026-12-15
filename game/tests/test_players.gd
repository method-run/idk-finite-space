extends SceneTree
## Checks joining, each controller's own player, and the number of drones, in the running game without a window.
## Run from the repository root: npm test

var _failures := 0
var _world: World


func _init() -> void:
	Levels.current = 0
	_world = load("res://main.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks run on the first frame.
func _process(_delta: float) -> bool:
	_test_the_first_player_takes_the_first_controller()
	_test_a_to_join()
	_test_each_controller_drives_its_own_player()
	_test_fewer_drones_as_players_join()
	_test_no_more_than_four_players()
	_test_the_bot_aims_at_the_nearest_player()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: " + what)


func _press(device: int, button: JoyButton) -> void:
	var input := InputEventJoypadButton.new()
	input.device = device
	input.button_index = button
	input.pressed = true
	_world._unhandled_input(input)


func _pilot(number: int) -> PlayerPilot:
	return _world.players[number].pilot as PlayerPilot


func _test_the_first_player_takes_the_first_controller() -> void:
	_check(_world.players.size() == 1 and _pilot(0).with_keyboard and _pilot(0).device == -1,
		"the game starts with one player, on the keyboard, with no controller yet")
	_press(5, JOY_BUTTON_X)
	_check(_world.players.size() == 1 and _pilot(0).device == 5, "the first controller that is used goes to the first player")


func _test_a_to_join() -> void:
	_press(7, JOY_BUTTON_X)
	_check(_world.players.size() == 1, "a button other than A does not join")
	_press(7, JOY_BUTTON_A)
	_check(_world.players.size() == 2 and _pilot(1).device == 7 and not _pilot(1).with_keyboard,
		"A on a new controller joins as player 2, without the keyboard")
	_check(_world.views.size() == 2, "player 2 gets their own screen")
	_press(7, JOY_BUTTON_A)
	_check(_world.players.size() == 2, "A again on the same controller does not join twice")


func _test_each_controller_drives_its_own_player() -> void:
	_check(_world.player_of_device(5) == 0 and _world.player_of_device(7) == 1, "each controller belongs to one player")
	_press(7, JOY_BUTTON_Y)
	_check(_world.views[1].is_outside() and not _world.views[0].is_outside(), "Y on player 2's controller changes only player 2's view")
	_press(7, JOY_BUTTON_Y)
	_press(5, JOY_BUTTON_BACK)
	_check(_pilot(0).layout != _pilot(1).layout, "Back on player 1's controller changes only player 1's layout")


func _active_drones() -> int:
	return _world.bodies.filter(func(body: Body) -> bool: return body is Drone and not body.retired).size()


func _test_fewer_drones_as_players_join() -> void:
	var level_drones: int = Levels.level()["drones"]
	_check(_active_drones() == World.drone_count(level_drones, 2), "with 2 players there are fewer drones")
	_check(World.drone_count(16, 1) == 16 and World.drone_count(16, 2) == 12 and World.drone_count(16, 3) == 8 and World.drone_count(16, 4) == 4,
		"each extra player takes away a quarter of the drones")


func _test_no_more_than_four_players() -> void:
	_press(8, JOY_BUTTON_A)
	_press(9, JOY_BUTTON_A)
	_press(10, JOY_BUTTON_A)
	_check(_world.players.size() == 4, "no more than 4 players can join")
	_check(_world.player_of_device(10) == -1, "the fifth controller has no player")
	_check(_active_drones() == World.drone_count(Levels.level()["drones"], 4), "with 4 players there are a quarter of the drones")


func _test_the_bot_aims_at_the_nearest_player() -> void:
	var bot: Ship = null
	for ship in _world.ships:
		if ship.pilot is BotPilot:
			bot = ship
	var pilot := bot.pilot as BotPilot
	_world.players[2].position = bot.position + Vector3(0.0, 30.0, 0.0)
	pilot.read(bot)
	_check(pilot.target == _world.players[2], "the bot aims at the nearest player")
