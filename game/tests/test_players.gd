extends SceneTree
## Checks joining, each controller's own player, and the number of drones, in the running game without a window.
## Run from the repository root: npm test

var _failures := 0
var _world: World


func _init() -> void:
	Levels.current = 0
	_world = load("res://world.tscn").instantiate()
	root.add_child(_world)


var _started := false


## The world is ready only once the tree runs, so the checks start on the first frame.
## Some checks wait a frame, so they run as one sequence.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	_check(root.get_node_or_null("Sound") is Sounds, "the sound player runs, so sounds go on across scenes")
	_test_the_first_player_takes_the_first_controller()
	_test_a_to_join()
	_test_each_controller_drives_its_own_player()
	_test_fewer_drones_as_players_join()
	_test_no_more_than_four_players()
	_test_the_bot_aims_at_the_nearest_player()
	_test_players_have_different_colours()
	_test_players_choose_their_ship()
	_test_far_models_cost_little_and_fit()
	_test_glows_have_far_meshes_and_hide()
	_test_the_menu_stops_the_ship()
	_test_the_menu_changes_the_split_for_everyone()
	await _test_the_menu_sets_bots_and_drones()
	await _test_the_menu_picks_a_level()
	_test_online_the_level_skips_local_levels()
	_test_half_the_menus_or_player_1_pause_the_game()
	_test_a_handicap_gives_health_and_firepower()
	_test_sounds_in_split_screen()
	_test_two_ships_circling_close()
	_test_shields_while_circling()
	_test_a_drone_shot_through_the_loop_explodes_behind()
	_test_a_drone_just_ahead_explodes_on_screen()
	_test_engine_auras_are_shallow()
	await _test_a_player_drops_out()
	_test_the_credits_have_the_godot_notice()
	_test_kills_count_ships()
	_test_a_hit_shows_only_on_the_shooter_screen()
	_test_a_ship_comes_back_away_from_others()
	print("%d failed" % _failures if _failures > 0 else "all passed")
	quit(1 if _failures > 0 else 0)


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
	return _world.game.players[number].pilot as PlayerPilot


## A game that starts without the start screen has player 1 with no device. Their first press decides it, as on the
## start screen: here, a controller.
func _test_the_first_player_takes_the_first_controller() -> void:
	_check(_world.game.players.size() == 1 and not _pilot(0).with_keyboard and _pilot(0).device == -1,
		"the game starts with one player, with no device yet")
	_press(5, JOY_BUTTON_X)
	_check(_world.game.players.size() == 1 and _pilot(0).device == 5, "the first controller that is used goes to the first player")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	_world._unhandled_input(key)
	_check(not _pilot(0).with_keyboard and _pilot(0).device == 5, "then a key does not give them the keyboard too: each player plays on one device")


func _test_a_to_join() -> void:
	_press(7, JOY_BUTTON_X)
	_check(_world.game.players.size() == 1, "a button other than A does not join")
	_press(7, JOY_BUTTON_A)
	_check(_world.game.players.size() == 2 and _pilot(1).device == 7 and not _pilot(1).with_keyboard,
		"A on a new controller joins as player 2, without the keyboard")
	_check(_world.views.size() == 2, "player 2 gets their own screen")
	_press(7, JOY_BUTTON_A)
	_check(_world.game.players.size() == 2, "A again on the same controller does not join twice")


func _test_each_controller_drives_its_own_player() -> void:
	_check(_world.player_of_device(5) == 0 and _world.player_of_device(7) == 1, "each controller belongs to one player")
	_press(7, JOY_BUTTON_DPAD_UP)
	_check(_world.views[1].tracking and not _world.views[0].tracking, "D-pad up on player 2's controller changes only player 2's view")
	for i in PlayerView.VIEWS.size() - 1:
		_press(7, JOY_BUTTON_DPAD_UP)
	_check(not _world.views[1].tracking and _world.views[1].curve_target == 1.0, "D-pad up four times comes back to the first view")
	_press(5, JOY_BUTTON_BACK)
	_check(_pilot(0).pad.preset != _pilot(1).pad.preset, "Back on player 1's controller changes only player 1's layout")


func _active_drones() -> int:
	return _world.game.bodies.filter(func(body: Body) -> bool: return body is Drone and not body.retired).size()


func _test_fewer_drones_as_players_join() -> void:
	var level_drones: int = Levels.level()["drones"]
	_check(_active_drones() == Game.drone_count(level_drones, 2), "with 2 players there are fewer drones")
	_check(Game.drone_count(16, 1) == 16 and Game.drone_count(16, 2) == 12 and Game.drone_count(16, 3) == 8 and Game.drone_count(16, 4) == 4,
		"each extra player takes away a quarter of the drones")


func _test_no_more_than_four_players() -> void:
	_press(8, JOY_BUTTON_A)
	_press(9, JOY_BUTTON_A)
	_press(10, JOY_BUTTON_A)
	_check(_world.game.players.size() == 4, "no more than 4 players can join")
	_check(_world.player_of_device(10) == -1, "the fifth controller has no player")
	_check(_active_drones() == Game.drone_count(Levels.level()["drones"], 4), "with 4 players there are a quarter of the drones")


func _test_the_bot_aims_at_the_nearest_player() -> void:
	var bot: Ship = null
	for ship in _world.game.ships:
		if ship.pilot is BotPilot:
			bot = ship
	var pilot := bot.pilot as BotPilot
	_world.game.players[2].position = bot.position + Vector3(0.0, 30.0, 0.0)
	pilot.read(bot)
	_check(pilot.target == _world.game.players[2], "the bot aims at the nearest player")


func _test_players_have_different_colours() -> void:
	var colours := {}
	for seat in Seat.all:
		colours[seat.colour] = true
	_check(colours.size() == Seat.all.size(), "every player has their own colour")
	_check(_world.game.players[1].colour == Palette.COLOURS[Seat.all[1].colour], "a ship has its player's colour")
	var first := Seat.all[0]
	var next := Seat.next_free_colour(first.colour, 1)
	_check(not Seat.all.any(func(seat: Seat) -> bool: return seat != first and seat.colour == next),
		"changing colour skips the colours that other players have")


func _test_the_menu_stops_the_ship() -> void:
	_press(7, JOY_BUTTON_START)
	_check(_world.views[1].menu.is_open and not _world.views[0].menu.is_open, "Start opens only that player's menu")
	_world._physics_process(1.0 / 60.0)
	_check(_pilot(1).menu_open, "while the menu is open, the pilot knows")
	_check(_pilot(1).read(_world.game.players[1]).thrust == Vector3.ZERO, "while the menu is open, the ship gets no thrust")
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


func _test_the_menu_sets_bots_and_drones() -> void:
	var ships_before: int = _world.game.ships.size()
	_world._on_menu_chosen("bots", 1, _world.views[1])
	_check(_world.game.bots.size() == 2 and Setup.bots == 2 and _world.game.ships.size() == ships_before + 1, "any player can add a bot")
	_world._on_menu_chosen("bots", -1, _world.views[1])
	_world._on_menu_chosen("bots", -1, _world.views[1])
	_check(_world.game.bots.is_empty() and Setup.bots == 0 and _world.game.ships.size() == ships_before - 1, "the bots can go down to none")
	await process_frame
	_check(_world.views.size() == _world.game.players.size(), "taking a bot out keeps every player's screen")
	_world._on_menu_chosen("bots", 1, _world.views[1])
	_check(_world.game.bots.size() == 1, "a bot comes back")

	var easiest: Ship = _world.game.bots[0]
	var easiest_stats := ShipStats.easiest_bot()
	_check(easiest.max_speed == easiest_stats.max_speed and easiest.damage_per_second == easiest_stats.damage_per_second
			and easiest.size == easiest_stats.size,
			"the easiest bot is big, slow, and weak")
	for i in Setup.DIFFICULTIES.size() - 1:
		_world._on_menu_chosen("difficulty", 1, _world.views[1])
	var hardest: Ship = _world.game.bots[0]
	var player: Ship = _world.game.players[0]
	_check(Setup.difficulty == Setup.DIFFICULTIES.size() - 1 and _world.game.bots.size() == 1, "any player can make the bots hardest")
	_check(is_equal_approx(hardest.max_speed, player.max_speed) and is_equal_approx(hardest.max_turn_rate, player.max_turn_rate)
			and is_equal_approx(hardest.damage_per_second, player.damage_per_second) and hardest.size == player.size,
			"the hardest bot's ship can do all that a player's can")
	_check((hardest.pilot as BotPilot).steer_hue(0.0, 0.4) == 1.0, "the hardest bot sweeps its colour as fast as a player")
	_world._on_menu_chosen("difficulty", 1, _world.views[1])
	_check(Setup.difficulty == 0, "after the hardest, the bots go back to the easiest")

	_world._on_menu_chosen("bots", 1, _world.views[1])
	var first_bot: Ship = _world.game.bots[0]
	var second_bot: Ship = _world.game.bots[1]
	second_bot.position = first_bot.position + Vector3(0.0, 0.0, 10.0)
	for ship in _world.game.players:
		ship.position = first_bot.position + Vector3(0.0, 0.0, 300.0)
	first_bot.pilot.read(first_bot)
	_check((first_bot.pilot as BotPilot).target in _world.game.players, "bots attack only players at first")
	_world._on_menu_chosen("bots_fight", 0, _world.views[1])
	first_bot.pilot.read(first_bot)
	_check(Setup.bots_fight and (first_bot.pilot as BotPilot).target == second_bot, "with bots fighting, a bot attacks the nearest bot")
	_world._on_menu_chosen("bots_fight", 0, _world.views[1])
	_world._on_menu_chosen("bots", -1, _world.views[1])

	_world._on_menu_chosen("drones", 1, _world.views[1])
	_check(Setup.drones == 0 and _active_drones() == 0, "after the level's own number, the drones go to none")
	for i in 20:
		_world._on_menu_chosen("drones", 1, _world.views[1])
	_check(Setup.drones == 20 and _active_drones() == 20, "a player can set more drones than the level has")
	for i in 21:
		_world._on_menu_chosen("drones", -1, _world.views[1])
	_check(Setup.drones == -1 and _active_drones() == Game.drone_count(Levels.level()["drones"], _world.game.players.size()),
			"back to the level's own number of drones")


## The menu's Level shows a level by its name, and starts on the level in play. Left and right pick another level, and
## nothing happens yet. A goes to the level that the player picked, by the way that F2 goes to the next level: the
## world loads again in it. A on the level in play picks the next one, so A alone never starts the level in play again.
func _test_the_menu_picks_a_level() -> void:
	var view: PlayerView = _world.views[1]
	var name_of := func(level: int) -> String: return Levels.ALL[level]["name"]
	var loads: Array[int] = []
	var load_before: Callable = _world.load_again
	_world.load_again = func() -> void: loads.append(Levels.current)
	_world._open_menu(view)
	_check(view.menu._values.get("level") == name_of.call(0) and "level" in view.menu._card.shared_rows, "the frame for everyone has Level, with the level in play")
	_world._on_menu_chosen("level", -1, view)
	var last := Levels.ALL.size() - 1
	_check(view.menu._values.get("level") == name_of.call(last) and loads.is_empty(), "< picks the last level, and goes nowhere yet")
	_check(view.menu._card.goes == ["level"], "once another level is picked, the row says what to press")
	_world._on_menu_chosen("level", 1, view)
	_check(view.menu._values.get("level") == name_of.call(0) and view.menu._card.goes.is_empty(), "> picks the level in play again")
	_world._on_menu_chosen("level", 0, view)
	_check(view.menu._values.get("level") == name_of.call(1) and loads.is_empty(), "A on the level in play picks the next level")
	_world._on_menu_chosen("level", 0, view)
	_check(loads.is_empty(), "the level changes only once the press is fully handled")
	await process_frame
	await process_frame
	_check(loads == [1] and Levels.current == 1, "A on the level that the player picked goes there")
	Levels.current = 0
	_world._next_level()
	_check(loads == [1, 1] and Levels.current == 1, "F2's next level goes by the same way")
	Levels.current = 0
	view.menu.close()
	_world._open_menu(view)
	_check(view.menu._values.get("level") == name_of.call(0), "the menu forgets the pick when it opens again")
	view.menu.close()
	_world.load_again = load_before


## Online, a top-down level is local only, so Level skips it, both ways. Top-down levels can sit side by side in the
## list, and Level skips all of them at once. On one machine, Level goes through every level.
func _test_online_the_level_skips_local_levels() -> void:
	var count := Levels.ALL.size()
	var first := -1
	for level in count:
		if first < 0 and Levels.ALL[level].get("top_down", false):
			first = level
	_check(first > 0, "a level is top-down, after a level that is not")
	# The run of top-down levels from the first one.
	var last := first
	while Levels.ALL[posmod(last + 1, count)].get("top_down", false):
		last = posmod(last + 1, count)
	var before := posmod(first - 1, count)
	var after := posmod(last + 1, count)
	_check(World.step_level(before, 1, false) == first, "on one machine, > goes to the top-down level")
	_check(World.step_level(before, 1, true) == after, "online, > skips every top-down level in a row")
	_check(World.step_level(after, -1, true) == before, "online, < skips them too")
	_check(World.online_refusal(first) != "" and World.online_refusal(last) != "" and World.online_refusal(0) == "",
			"online play refuses the top-down levels only")


func _test_a_handicap_gives_health_and_firepower() -> void:
	var view: PlayerView = _world.views[1]
	var ship: Ship = view.ship
	var seat := (ship.pilot as PlayerPilot).seat
	_check(seat.handicap == 0 and ship.toughness == 1.0 and ship.damage_per_second == 1.0, "players start with no handicap")
	for i in ShipStats.MOST_HANDICAP:
		_world._on_menu_chosen("handicap", 1, view)
	_check(seat.handicap == ShipStats.MOST_HANDICAP and ship.toughness == 2.0 and ship.damage_per_second == 2.0,
			"the most handicap gives twice the health and firepower")
	_check(_world.game.players[0].toughness == 1.0, "a handicap is for one player only")
	ship.health = 1.0
	ship.take_damage(0.5)
	_check(is_equal_approx(ship.health, 0.75), "a ship with twice the health loses half as much from a hit")
	ship.health = 1.0
	_world._on_menu_chosen("handicap", 1, view)
	_check(seat.handicap == 0 and ship.toughness == 1.0, "after the most, the handicap goes back to none")


func _test_half_the_menus_or_player_1_pause_the_game() -> void:
	_check(World.should_pause(1, 1, true) and not World.should_pause(0, 1, false), "with one player, the menu pauses the game")
	_check(not World.should_pause(1, 4, false) and World.should_pause(2, 4, false) and World.should_pause(2, 3, false)
			and not World.should_pause(1, 3, false), "with several players, the game pauses when half or more have the menu open")
	_check(World.should_pause(1, 4, true), "player 1's menu alone pauses the game")
	var count: int = _world.game.players.size()
	for i in ceili(count / 2.0):
		_world.views[count - 1 - i].menu.open()  # the last players, so that player 1 is not one of them
	var bot: Ship = _world.game.bots[0]
	bot.velocity = Vector3(10.0, 0.0, 0.0)
	var before := bot.position
	_world._physics_process(0.1)
	_check(_world.game.paused and bot.position == before, "while paused, the game stands still")
	var first: PlayerView = _world.views[0]
	_check(first.circling, "a player whose menu is closed can turn the camera around their ship")
	_world._open_menu(first)
	_world._on_menu_chosen("resume", 0, first)
	_check(_world.menus_open() == 0, "player 1's Resume closes every menu")
	_world._physics_process(0.1)
	_check(not _world.game.paused and bot.position != before and not first.circling, "when the menus close, the game goes on")
	_world.views[1].menu.open()
	_world.views[2].menu.open()
	_world._on_menu_chosen("resume", 0, _world.views[1])
	_check(_world.menus_open() == 1 and _world.views[2].menu.is_open, "another player's Resume closes only their own menu")
	_world.views[2].menu.close()


func _test_a_player_drops_out() -> void:
	var count: int = _world.game.players.size()
	var fourth: Ship = _world.game.players[3]
	_world._on_menu_chosen("quit", 0, _world.views[1])
	_check(_world.game.players.size() == count, "dropping out waits until the button press is fully handled")
	await process_frame  # Godot runs the waiting calls after this signal, so check on the frame after
	await process_frame
	_check(_world.game.players.size() == count - 1 and Seat.all.size() == count - 1, "Quit for player 2 drops them out")
	_check(_world.views.size() == count - 1, "their screen goes away")
	_check(_world.game.players[2] == fourth and _world.views[2].viewer == 2, "the players after them move up a number")
	_check(_world.player_of_device(7) == -1, "the controller of the player who dropped out has no player")
	_check(_active_drones() == Game.drone_count(Levels.level()["drones"], count - 1), "a drone comes back when a player drops out")


func _test_the_credits_have_the_godot_notice() -> void:
	var credits := Intro.credits_text()
	_check(credits.contains(Engine.get_license_text()), "the credits have Godot's licence notice")
	_check(credits.contains("FreeType"), "the credits have the licences of the libraries inside Godot")


func _test_kills_count_ships() -> void:
	var shooter: Ship = _world.game.players[0]
	var seat := Seat.all[0]
	seat.kills = 0
	seat.drones = 0
	var other: Ship = _world.game.players[1]
	var drone: Drone = _world.game.bodies.filter(func(body: Body) -> bool: return body is Drone)[0]
	_world.game._on_body_destroyed(shooter, other)
	_check(seat.kills == 1, "destroying another player is a kill")
	_world.game._on_body_destroyed(shooter, drone)
	_check(seat.kills == 1 and seat.drones == 1, "a drone counts on its own, not as a kill")
	_world.game._on_body_destroyed(shooter, shooter)
	_check(seat.kills == 0, "destroying yourself takes a kill away")
	var bot: Ship = _world.game.ships.filter(func(ship: Ship) -> bool: return ship.pilot is BotPilot)[0]
	_world.game._on_body_destroyed(shooter, bot)
	_check(seat.kills == 1, "destroying the bot is a kill")
	_world.game._on_body_destroyed(bot, shooter)
	_check(seat.kills == 1, "the bot's kills count for no player")


func _test_a_hit_shows_only_on_the_shooter_screen() -> void:
	var target: Ship = _world.game.players[1]
	_world._on_body_hit(_world.game.players[0], target)
	_check(_world.views[0].hud.hit_bars._hits.has(target), "the player who hit sees the target's health")
	_check(not _world.views[1].hud.hit_bars._hits.has(target), "the player who was hit does not see a bar under themselves")


func _test_a_ship_comes_back_away_from_others() -> void:
	var ship: Ship = _world.game.players[0]
	var place: Vector3 = _world.game.respawn_place(ship)
	var nearest := INF
	for other: Ship in _world.game.ships:
		if other != ship:
			nearest = minf(nearest, Space.offset(place, other.position).length())
	_check(nearest > 20.0, "a ship comes back at least 20 m from every other ship (%.0f m)" % nearest)
	_check(Space.wrap(place).is_equal_approx(place), "a ship comes back inside the level")


func _test_sounds_in_split_screen() -> void:
	var board := root.get_node("Sound") as Sounds
	Sounds.update_engines(_world.game.ships, _world.views, 1.0 / 60.0)
	_check(board._engines.size() == _world.game.ships.size(), "every ship has an engine sound")
	_check(not board._engines_in_3d, "in split screen, sounds are not 3D")
	var still: Ship = _world.game.players[0]
	_check(still.command.thrust == Vector3.ZERO and board._engines[still].volume_db <= -80.0, "an engine with no thrust is silent")
	var view: PlayerView = _world.views[1]
	var right_of_them := view.ship.position + view.camera().global_basis.x * 2.0
	var bang := Drone.new()
	Sounds.play_at("ship_explosion", right_of_them, Vector3.ZERO, _world.views, bang)
	_check(view.hud.aura.strength_of("ship_explosion %d" % bang.get_instance_id()) > 0.5, "an explosion next to a player glows on their screen")
	bang.free()
	Sounds.play_at("laser", view.ship.position, Vector3.ZERO, _world.views, view.ship)
	_check(view.hud.aura.strength_of("laser %d" % view.ship.get_instance_id()) == 0.0, "a player's own shots do not glow")


func _test_engine_auras_are_shallow() -> void:
	_check(Sounds.AURA_STRENGTHS["engine"] < Sounds.AURA_STRENGTHS["laser"] * 2.0, "an engine's blob is shallower than a ship that fires on")
	_check(Sounds.AURA_STRENGTHS["engine"] < Sounds.AURA_STRENGTHS["ship_explosion"], "an engine's blob is shallower than an explosion's")


## Two players circle each other at about 18 m, where a ship takes up a tenth of the view: the range where
## players meet (see Circling). At every step of a lap, the other ship's engine is heard, and its blob shows
## exactly when it is off the first player's screen. Turning alone makes the engine hum too.
func _test_two_ships_circling_close() -> void:
	const STEPS := 48
	var board := root.get_node("Sound") as Sounds
	var watcher: PlayerView = _world.views[0]
	var a := watcher.ship
	var b: Ship = _world.views[1].ship
	var plane := a.basis
	var centre := a.position
	for ship in _world.game.ships:
		if ship != a and ship != b:
			# Out of the way, halfway around the hoop: the short axes loop every 80 m, so only the long one is far.
			ship.position = centre + Vector3(0.0, Space.size.y / 2.0, 0.0)
	var key := "engine %d" % b.get_instance_id()
	var heard_every_step := true
	var glows_off_screen := true
	var dark_on_screen := true
	var on_screen_steps := 0
	var off_screen_steps := 0
	var sides := {}
	for ship in _world.game.ships:
		if ship != a and ship != b:
			_check(Space.offset(centre, ship.position).length() > Space.DRAW_TO, "circling, every other ship is out of hearing")
	for step in STEPS:
		Circling.place(a, b, centre, plane, float(step) / STEPS)
		a.command.thrust = Vector3(0.0, 0.0, -1.0)
		b.command.thrust = Vector3(0.0, 0.0, -1.0)
		for frame in 12:
			watcher.update(1.0 / 60.0)
			Sounds.update_engines(_world.game.ships, _world.views, 1.0 / 60.0)
			watcher.hud.aura._process(1.0 / 60.0)
		_check(absf(Space.offset(a.position, b.position).length() - Circling.DISTANCE) < 0.01, "the circling ships stay 18 m apart")
		heard_every_step = heard_every_step and board._engines[b].volume_db > -20.0
		var direction := Sounds.direction_on_screen(watcher, b.position)
		var shown := Aura.off_screen_share(direction, watcher.camera().fov, watcher.hud.aura.size.aspect())
		if shown >= 1.0:
			off_screen_steps += 1
			glows_off_screen = glows_off_screen and watcher.hud.aura.strength_of(key) > 0.1
			sides[signf(direction.x)] = true
		elif shown <= 0.0:
			on_screen_steps += 1
			dark_on_screen = dark_on_screen and not watcher.hud.aura.is_drawn(key)
	_check(on_screen_steps > 0 and off_screen_steps > 0, "circling, the other ship is on screen for part of the lap and off it for the rest")
	_check(sides.size() == 1, "circling one way, the other ship is always off the same side of the screen")
	_check(heard_every_step, "circling at 18 m, the other ship's engine is clearly heard all the way around")
	_check(glows_off_screen, "circling at 18 m, the other ship's engine glows whenever it is off screen")
	_check(dark_on_screen, "circling at 18 m, the other ship's engine does not glow while it is on screen")
	b.command.thrust = Vector3.ZERO
	b.command.turn = Vector3(0.0, 1.0, 0.0)
	_check(is_equal_approx(Sounds.engine_effort(b), Sounds.TURN_EFFORT), "turning alone makes the engine hum, softer than thrust")
	b.command.turn = Vector3.ZERO
	_check(Sounds.engine_effort(b) == 0.0, "an engine with no thrust and no turning is silent")


## A player floats just in front of a drone, facing away from it, and shoots the drone's next copy, one loop of
## the noodle ahead. The bolt flies through the loop and hits the drone, which is just behind the player.
## Its explosion is heard, and glows all around the player's screen.
func _test_a_drone_shot_through_the_loop_explodes_behind() -> void:
	var board := root.get_node("Sound") as Sounds
	var watcher: PlayerView = _world.views[0]
	var a := watcher.ship
	var drone: Drone = null
	for body in _world.game.bodies:
		if body is Drone and body.alive:
			drone = body
			break
	# Everything else goes halfway around the hoop, out of the way of the bolt.
	for body in _world.game.bodies:
		if body != a and body != drone:
			body.position = a.position + Vector3(0.0, Space.size.y / 2.0, 0.0)
			if body is Drone:
				body.home = body.position
	a.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)  # forward along the short x axis, which loops
	a.velocity = Vector3.ZERO
	drone.home = a.position - Vector3.RIGHT * 8.0
	drone.wander = 0.0
	drone.position = drone.home
	drone.health = 0.01
	board.played.clear()
	_world.game.bolts.fire(a, a.position + a.forward() * 3.0)
	for frame in 60:
		_world.game.bolts.step(1.0 / 60.0, _world.game.bodies)
		if not drone.alive:
			break
	_check(not drone.alive, "a bolt through the loop destroys the drone just behind the player")
	_check("drone_explosion" in board.played, "the drone's explosion is heard")
	watcher.update(1.0 / 60.0)
	watcher.hud.aura._process(1.0 / 60.0)
	var key := "drone_explosion %d" % drone.get_instance_id()
	_check(watcher.hud.aura.is_drawn(key), "the drone's explosion glows on the player's screen")
	var seen := Sounds.direction_on_screen(watcher, drone.position)
	_check(Aura.ring_share(seen) > 0.9, "the explosion just behind the player glows all around the screen")
	for frame in 30:
		watcher.hud.aura._process(1.0 / 60.0)
	_check(watcher.hud.aura.is_drawn(key) and Aura.brightness(watcher.hud.aura.strength_of(key)) > 0.5, "half a second later, the explosion still glows clearly")


## A player floats just behind a drone, facing it, and shoots at its next copy, one loop ahead. The bolt hits
## the drone itself first, just ahead: every copy is the same drone, so the far copy vanishes too. The explosion
## is heard. It is on screen, so it makes no glow. With one player, the sound plays in 3D.
func _test_a_drone_just_ahead_explodes_on_screen() -> void:
	var board := root.get_node("Sound") as Sounds
	var watcher: PlayerView = _world.views[0]
	var a := watcher.ship
	var drone: Drone = null
	for body in _world.game.bodies:
		if body is Drone and body.alive:
			drone = body
			break
	for body in _world.game.bodies:
		if body != a and body != drone:
			body.position = a.position + Vector3(0.0, Space.size.y / 2.0, 0.0)
			if body is Drone:
				body.home = body.position
	a.basis = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	drone.home = a.position + Vector3.RIGHT * 12.0
	drone.wander = 0.0
	drone.position = drone.home
	drone.health = 0.01
	board.played.clear()
	_world.game.bolts.fire(a, a.position + a.forward() * 3.0)
	for frame in 30:
		_world.game.bolts.step(1.0 / 60.0, _world.game.bodies)
		if not drone.alive:
			break
	_check(not drone.alive, "a bolt at the drone's next copy hits the drone itself, just ahead")
	_check("drone_explosion" in board.played, "the drone just ahead is heard exploding")
	watcher.update(1.0 / 60.0)
	watcher.hud.aura._process(1.0 / 60.0)
	_check(not watcher.hud.aura.is_drawn("drone_explosion %d" % drone.get_instance_id()), "an explosion on screen makes no glow")
	board.played.clear()
	Sounds.play_at("drone_explosion", drone.position, Vector3.ZERO, [watcher], drone)
	_check(board.played == ["drone_explosion"], "with one player, an explosion plays in 3D")


## Two players circle each other at 18 m, and the first fires all the time. The second does not fire, so its
## shield is up: bolts that strike it from in front are blocked, and bolts from its side hurt it.
## The first fires all the time, so it has no shield.
func _test_shields_while_circling() -> void:
	var a: Ship = _world.views[0].ship
	var b: Ship = _world.views[1].ship
	var plane := a.basis
	var centre := a.position
	for ship in _world.game.ships:
		if ship != a and ship != b:
			ship.position = centre + Vector3(0.0, Space.size.y / 2.0, 0.0)
	for body in _world.game.bodies:
		if body is Drone:
			body.home = centre + Vector3(0.0, Space.size.y / 2.0, 0.0)
			body.position = body.home
	var blocked := []
	var hurt := []
	var on_block := func(_shooter: Ship, ship: Ship) -> void: blocked.append(ship)
	var on_hit := func(_shooter: Ship, body: Body) -> void: hurt.append(body)
	_world.game.bolts.shield_blocked.connect(on_block)
	_world.game.bolts.body_hit.connect(on_hit)
	a.health = 1.0
	b.health = 1.0
	b.power = 1.0
	a.power = 1.0
	# The same colour, so the shield blocks all of a bolt: this test is about where the shield is.
	a.set_hue(b.hue)
	var blocked_in_front := true
	var hurt_from_side := true
	var blocks := 0
	var hits := 0
	for step in 240:
		Circling.place(a, b, centre, plane, step / 240.0)
		a.command = ShipCommand.new()
		a.command.fire = true
		b.command = ShipCommand.new()
		b.health = 1.0  # so that it is never destroyed in the test
		blocked.clear()
		hurt.clear()
		_world.game._fire(a, 1.0 / 60.0)
		_world.game.bolts.step(1.0 / 60.0, _world.game.bodies)
		var in_flight := _world.game.bolts.in_flight()
		for ship: Ship in [a, b]:
			ship.bolts_in_flight = in_flight.get(ship, 0)
			ship.update_shield()
		var toward_a := Space.offset(b.position, a.position).normalized()
		var off_nose := rad_to_deg(toward_a.angle_to(b.forward()))
		blocks += blocked.count(b)
		hits += hurt.count(b)
		if b in blocked:
			blocked_in_front = blocked_in_front and off_nose <= 60.0
		if b in hurt:
			hurt_from_side = hurt_from_side and off_nose > 0.9 * rad_to_deg(b.shield_angle())
	_world.game.bolts.shield_blocked.disconnect(on_block)
	_world.game.bolts.body_hit.disconnect(on_hit)
	_check(a.shield < 0.2, "a ship that fires all the time has almost no shield")
	print("  circling and firing: %d bolts blocked, %d hit" % [blocks, hits])
	_check(blocks > 0 and hits > 0, "circling and firing, some bolts are blocked and some hit")
	_check(blocked_in_front, "circling, the shield blocks only bolts from in front")
	_check(hurt_from_side, "circling, bolts that hurt come from outside the shield")


## Each player flies the kind of ship they chose. The tri-hump ship is the default, and each kind brings its own model
## and ribbon. Bots fly a plain four-sided shape. The wedge stays in the code as a placeholder that nobody chooses.
func _test_players_choose_their_ship() -> void:
	_check(Seat.new().ship_kind == ShipKinds.TRI_HUMP, "a new player flies the tri-hump ship")
	_check(ShipKinds.ORDER == [ShipKinds.TRI_HUMP, ShipKinds.CUBES], "the start screen shows the tri-hump ship, then the cubes ship, and not the wedge")
	_check(ShipKinds.step(ShipKinds.TRI_HUMP, 1) == ShipKinds.CUBES and ShipKinds.step(ShipKinds.CUBES, 1) == ShipKinds.TRI_HUMP, "the start screen goes round the kinds")
	for kind: String in ShipKinds.ORDER:
		_check(ShipKinds.name_of(kind) != "", "%s has a name" % kind)
	var wedge := Ship.new()
	root.add_child(wedge)
	_check(wedge.body_parts.size() == 2 and wedge.ribbon_blades == Ribbons.FLAT, "a ship that nobody chose is the wedge, with its hull and wings, and its flat ribbon")
	var tetra := Ship.new()
	tetra.kind = ShipKinds.BOT
	root.add_child(tetra)
	var faces := (tetra.body_parts[0].mesh as Mesh).get_faces()
	var tip := Vector3.ZERO
	for point in faces:
		if point.z < tip.z:
			tip = point
	_check(ShipKinds.BOT == ShipKinds.TETRA and faces.size() == 12, "a bot flies a four-sided shape")
	_check(absf(tip.x) < 0.001 and absf(tip.y) < 0.001 and tip.length() < tetra.radius, "its point is forward, on the ship's long axis, inside its ball")
	tetra.free()
	var tri := Ship.new()
	tri.kind = ShipKinds.TRI_HUMP
	root.add_child(tri)
	var blades: Array[float] = []
	blades.assign(ShipModel.HUMP_ANGLES)
	_check(tri.body_parts.size() == 8 and tri.ribbon_blades == blades, "the tri-hump ship has its hull, four engines, three cockpits, and a blade along each hump")
	var cubes := Ship.new()
	cubes.kind = ShipKinds.CUBES
	root.add_child(cubes)
	blades.assign(CubesModel.RIBBON_BLADES)
	var origins: Array[Vector2] = []
	origins.assign(CubesModel.RIBBON_ORIGINS)
	_check(cubes.body_parts.size() == 2 and cubes.ribbon_blades == blades and cubes.ribbon_origins == origins, "the cubes ship has one mesh for its body and one for its glow, and two bands, one along each side")
	var ball_box := AABB(-Vector3.ONE * cubes.radius, Vector3.ONE * 2.0 * cubes.radius)
	_check(CubesModel.BLOCK_MAX.length() < cubes.radius and ball_box.encloses(cubes.body_parts[0].mesh.get_aabb()), "the cubes ship's big block fits in its ball, and its antennae fit in the box around the ball")
	wedge.free()
	tri.free()
	cubes.free()


## The most triangles each kind's far model may have. The far model is for ships far away, and costs little to draw.
const FAR_TRIANGLES := {ShipKinds.TRI_HUMP: 1200, ShipKinds.CUBES: 300}


func _test_far_models_cost_little_and_fit() -> void:
	_check(ShipKinds.far_parts(ShipKinds.WEDGE).is_empty(), "the wedge has no far model: it costs little as it is")
	for kind: String in FAR_TRIANGLES:
		var ship := Ship.new()
		ship.kind = kind
		root.add_child(ship)
		var full_triangles := 0
		var full_box := AABB()
		for part in ship.body_parts:
			full_triangles += _triangles(part.mesh)
			full_box = full_box.merge(part.transform * part.mesh.get_aabb()) if full_box.has_volume() else part.transform * part.mesh.get_aabb()
		var far_triangles := 0
		var far_box := AABB()
		for part in ship.far_parts:
			far_triangles += _triangles(part.mesh)
			far_box = far_box.merge(part.transform * part.mesh.get_aabb()) if far_box.has_volume() else part.transform * part.mesh.get_aabb()
		_check(ship.far_parts.size() == 2, "%s's far model is one mesh for its body and one for its glow" % kind)
		_check(far_triangles <= FAR_TRIANGLES[kind] and far_triangles * 20 < full_triangles,
			"%s's far model has at most %d triangles, and fewer than a twentieth of the full model's: it has %d of %d" % [kind, FAR_TRIANGLES[kind], far_triangles, full_triangles])
		var ball_box := AABB(-Vector3.ONE * ship.radius, Vector3.ONE * 2.0 * ship.radius)
		_check(ball_box.encloses(far_box) and full_box.grow(0.01).encloses(far_box),
			"%s's far model fits in the box around its ball, and in the box around its full model" % kind)
		var models_ok := true
		for part in ship.body_parts:
			models_ok = models_ok and part.get_meta(Images.MODEL_META, 0) == Images.FULL
		for part in ship.far_parts:
			models_ok = models_ok and part.get_meta(Images.MODEL_META, 0) == Images.FAR
		var image := FallImage.new(ship)
		var image_models := {}
		for part in image.get_children():
			image_models[part.get_meta(Images.MODEL_META, 0)] = true
		_check(models_ok and image_models.has(Images.FULL) and image_models.has(Images.FAR),
			"%s's copies know each part's model, and so do the copies of its image after a fall" % kind)
		image.free()
		ship.free()


## Each glow of a ship, its flame, its sputter, and its shield, has a full mesh and a far mesh with at most half the
## faces, for the copies far from the camera. A glow that shows nothing is hidden, so that no copy draws it.
func _test_glows_have_far_meshes_and_hide() -> void:
	for kind: String in ShipKinds.ALL:
		var ship := Ship.new()
		ship.kind = kind
		root.add_child(ship)
		for glow: Array[MeshInstance3D] in [ship._flame_parts, ship._sputter_parts, ship._shield_parts]:
			var models_ok: bool = glow.size() == 2 and glow[0].get_meta(Images.MODEL_META, 0) == Images.FULL \
					and glow[1].get_meta(Images.MODEL_META, 0) == Images.FAR
			var hides: bool = glow.all(func(part: MeshInstance3D) -> bool: return part.get_meta(Images.HIDES_META, false))
			_check(models_ok and hides and _triangles(glow[1].mesh) * 2 <= _triangles(glow[0].mesh),
				"%s: each glow has a full mesh and a far mesh with at most half its faces, and both can hide" % kind)
		_check(_triangles(ship._far_shield_mesh) * 2 == _triangles(ship._shield_mesh),
			"%s: the far shield has as many rings as the full one, with half the points round each" % kind)
		ship.flame = 0.0
		ship.sputter = 0.0
		ship._process(0.0)
		var glows_off: bool = ship._flame_parts.all(func(part: MeshInstance3D) -> bool: return not part.visible) \
				and ship._sputter_parts.all(func(part: MeshInstance3D) -> bool: return not part.visible)
		ship.flame = 0.4
		ship.sputter = 0.2
		ship._process(0.0)
		var glows_on: bool = ship._flame_parts.all(func(part: MeshInstance3D) -> bool: return part.visible) \
				and ship._sputter_parts.all(func(part: MeshInstance3D) -> bool: return part.visible)
		_check(glows_off and glows_on, "%s: the flame and the sputter hide while they have no strength, and show while they have some" % kind)
		var shield_on: bool = ship._shield_parts.all(func(part: MeshInstance3D) -> bool: return part.visible)
		ship.shield_back = ship.shield_front
		ship._process(0.0)
		var shield_off: bool = ship._shield_parts.all(func(part: MeshInstance3D) -> bool: return not part.visible)
		_check(shield_on and shield_off, "%s: the shield shows while it covers part of the ship, and hides while it covers none" % kind)
		ship.free()


func _triangles(mesh: Mesh) -> int:
	var count := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var corners: Variant = arrays[Mesh.ARRAY_INDEX]
		count += (corners as PackedInt32Array).size() / 3 if corners != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return count
