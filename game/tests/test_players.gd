extends SceneTree
## Checks joining, each controller's own player, and the number of drones, in the running game without a window.
## Run from the repository root: npm test

var _failures := 0
var _world: World


func _init() -> void:
	Levels.current = 0
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


## The world is ready only once the tree runs, so the checks run on the first frame.
func _process(_delta: float) -> bool:
	_test_the_first_player_takes_the_first_controller()
	_test_a_to_join()
	_test_each_controller_drives_its_own_player()
	_test_fewer_drones_as_players_join()
	_test_no_more_than_four_players()
	_test_the_bot_aims_at_the_nearest_player()
	_test_players_have_different_colours()
	_test_the_menu_stops_the_ship()
	_test_the_menu_changes_the_split_for_everyone()
	_test_a_player_drops_out()
	_test_the_credits_have_the_godot_notice()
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


func _test_players_have_different_colours() -> void:
	var colours := {}
	for seat in Seat.all:
		colours[seat.colour] = true
	_check(colours.size() == Seat.all.size(), "every player has their own colour")
	_check(_world.players[1].colour == Palette.COLOURS[Seat.all[1].colour], "a ship has its player's colour")
	var first := Seat.all[0]
	var next := Seat.next_free_colour(first.colour, 1)
	_check(not Seat.all.any(func(seat: Seat) -> bool: return seat != first and seat.colour == next),
		"changing colour skips the colours that other players have")


func _test_the_menu_stops_the_ship() -> void:
	_press(7, JOY_BUTTON_START)
	_check(_world.views[1].menu.is_open and not _world.views[0].menu.is_open, "Start opens only that player's menu")
	_world._physics_process(1.0 / 60.0)
	_check(_pilot(1).menu_open, "while the menu is open, the pilot knows")
	_check(_pilot(1).read(_world.players[1]).thrust == Vector3.ZERO, "while the menu is open, the ship gets no thrust")
	var curve_before: float = _world.views[1].curve_target
	_press(7, JOY_BUTTON_DPAD_UP)
	_check(_world.views[1].curve_target == curve_before, "in the menu, D-pad up moves in the menu, and does not change the view")
	_press(7, JOY_BUTTON_B)
	_check(not _world.views[1].menu.is_open, "B closes the menu")


func _test_the_menu_changes_the_split_for_everyone() -> void:
	var before: bool = _world.side_by_side
	_world._on_menu_chosen("split", 1, _world.views[2])
	_check(_world.side_by_side != before and Seat.side_by_side != before, "any player can change the split, for everyone")
	_world._on_menu_chosen("split", 1, _world.views[2])


func _test_a_player_drops_out() -> void:
	var count: int = _world.players.size()
	var fourth: Ship = _world.players[3]
	_world._on_menu_chosen("quit", 0, _world.views[1])
	_check(_world.players.size() == count - 1 and Seat.all.size() == count - 1, "Quit for player 2 drops them out")
	_check(_world.views.size() == count - 1, "their screen goes away")
	_check(_world.players[2] == fourth and _world.views[2].viewer == 2, "the players after them move up a number")
	_check(_world.player_of_device(7) == -1, "the controller of the player who dropped out has no player")
	_check(_active_drones() == World.drone_count(Levels.level()["drones"], count - 1), "a drone comes back when a player drops out")


func _test_the_credits_have_the_godot_notice() -> void:
	var credits := Intro.credits_text()
	_check(credits.contains(Engine.get_license_text()), "the credits have Godot's licence notice")
	_check(credits.contains("FreeType"), "the credits have the licences of the libraries inside Godot")
